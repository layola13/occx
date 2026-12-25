(* Self-check for the appserver skeleton (OCCX-021/027 acceptance):
   feeds initialize + core-method JSON lines through the real
   dispatch and asserts response shapes, error codes/wording and
   method-table counts.  Run: dune exec occx/lib/appserver/codex_selftest.exe *)

module J = Codex_appserver.Codex_json
module R = Codex_appserver.Codex_rpc
module M = Codex_appserver.Codex_methods
module S = Codex_appserver.Codex_server
module Mcp = Codex_appserver.Codex_mcp
module Proc = Codex_appserver.Codex_processors
module Inv = Codex_appserver.Codex_inventory
module Surf = Codex_appserver.Codex_protocol_surface
module Mcp_client = Codex_appserver.Codex_mcp_client
module Transport = Codex_appserver.Codex_transport
module Store = Codex_appserver.Codex_thread_store
module Adapter = Codex_appserver.Codex_appserver_core_turn_adapter

(* Isolated CODEX_HOME: thread/turn persistence and the
   installation_id file must not touch the real home. *)
let test_home =
  let dir =
    Filename.concat (Filename.get_temp_dir_name ())
      (Printf.sprintf "occx-appserver-selftest-%d" (Unix.getpid ()))
  in
  (try Unix.mkdir dir 0o755 with Unix.Unix_error _ -> ());
  dir

let test_config = { S.default_config with codex_home = test_home }

let failures = ref 0
let checks = ref 0

let check name condition =
  incr checks;
  flush stdout;
  if condition then Printf.printf "ok - %s\n%!" name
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

  let session = S.create_session test_config in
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

  (* initialized notification -> remoteControl/status/changed *)
  (match feed session {|{"method":"initialized"}|} with
  | [ line ] ->
      check_eq "initialized remote status" "remoteControl/status/changed"
        (Option.value (J.string_field "method" (parse_exn line))
           ~default:"?")
  | _ -> check "initialized remote status single" false);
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

  (* account/login/start implemented: missing type -> invalid *)
  (match feed session {|{"id":5,"method":"account/login/start","params":{}}|} with
  | [ line ] ->
      let error = Option.get (J.find "error" (parse_exn line)) in
      check_eq "login missing type code" "-32600"
        (match J.find "code" error with Some (J.Number n) -> n | _ -> "?");
      check_eq "login missing type wording"
        "Invalid request: missing field `type`"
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

  (* deepening35 production: additionalContext name validation
     rejects turn/start before any turn is started (experimental
     session, since additionalContext is experimental-gated) *)
  (let session35 = S.create_session test_config in
   ignore
     (feed session35
        {|{"id":1,"method":"initialize","params":{"clientInfo":{"name":"selftest35","version":"0.1"},"capabilities":{"experimentalApi":true,"optOutNotificationMethods":["thread/started"]}}}|});
   ignore (feed session35 {|{"method":"initialized"}|});
   let thread35 =
     match
       feed session35
         {|{"id":2,"method":"thread/start","params":{"cwd":"/tmp"}}|}
     with
     | [ line ] ->
         let result = Option.get (J.find "result" (parse_exn line)) in
         let thread = Option.get (J.find "thread" result) in
         Option.value (J.string_field "id" thread) ~default:""
     | _ -> ""
   in
   check "deepening35 thread started" (thread35 <> "");
   (match
      feed session35
        (Printf.sprintf
           {|{"id":65,"method":"turn/start","params":{"threadId":"%s","input":[{"type":"text","text":"inspect tab"}],"additionalContext":{"custom_source":{"kind":"untrusted","value":"source value","name":"agent.browser"}}}}|}
           thread35)
    with
   | [ line ] ->
       let error = Option.get (J.find "error" (parse_exn line)) in
       check_eq "additionalContext bad name code" "-32600"
         (match J.find "code" error with
         | Some (J.Number n) -> n
         | _ -> "?");
       check_eq "additionalContext bad name wording"
         "additional context name must match [a-z][a-z0-9_]{0,63}"
         (Option.value (J.string_field "message" error) ~default:"?")
   | _ -> check "additionalContext rejection single" false);
   match
     feed session35
       (Printf.sprintf
          {|{"id":66,"method":"turn/start","params":{"threadId":"%s","input":[{"type":"text","text":"rejected input"}],"additionalContext":{"application":{"kind":"application","value":"rejected context","name":"browser"}}}}|}
          thread35)
   with
   | [ line ] ->
       let error = Option.get (J.find "error" (parse_exn line)) in
       check_eq "additionalContext application name wording"
         "additional context name is only supported for untrusted context"
         (Option.value (J.string_field "message" error) ~default:"?")
   | _ -> check "additionalContext application rejection single" false);

  (* deepening36 production: thread/sample/cancel takes requestId
     (string or integer), idempotent for unknown ids, empty result *)
  (let session36 = S.create_session test_config in
   ignore
     (feed session36
        {|{"id":1,"method":"initialize","params":{"clientInfo":{"name":"selftest36","version":"0.1"},"capabilities":{"experimentalApi":true}}}|});
   ignore (feed session36 {|{"method":"initialized"}|});
   let cancel params =
     feed session36
       (Printf.sprintf
          {|{"id":9,"method":"thread/sample/cancel","params":%s}|}
          params)
   in
   check "sample cancel integer requestId empty result"
     (match cancel {|{"requestId":7}|} with
      | [ line ] ->
          J.find "result" (parse_exn line) = Some (J.Object [])
      | _ -> false);
   check "sample cancel unknown string requestId idempotent"
     (match cancel {|{"requestId":"unknown"}|} with
      | [ line ] ->
          J.find "result" (parse_exn line) = Some (J.Object [])
      | _ -> false));

  (* turn/start -> turn/started notification + response *)
  let turn_id = ref "" in
  (match
     feed session
       (Printf.sprintf
          {|{"id":7,"method":"turn/start","params":{"threadId":"%s","input":[{"type":"text","text":"hi"}]}}|}
          !thread_id)
   with
  | warning :: response :: notifications ->
      (* unknown model slug: fallback-metadata warning precedes
         the turn/start response (turn_context.rs) *)
      check_eq "turn/start model warning" "warning"
        (Option.value (J.string_field "method" (parse_exn warning))
           ~default:"?");
      let result = Option.get (J.find "result" (parse_exn response)) in
      let turn = Option.get (J.find "turn" result) in
      turn_id := Option.value (J.string_field "id" turn) ~default:"";
      check_eq "turn status" "inProgress"
        (Option.value (J.string_field "status" turn) ~default:"?");
      check_eq "turn/start response itemsView" "notLoaded"
        (Option.value (J.string_field "itemsView" turn) ~default:"?");
      check "turn/start response startedAt null"
        (J.find "startedAt" turn = Some J.Null);
      check_eq "turn/start notification order"
        "thread/status/changed,turn/started,item/started,item/completed"
        (String.concat ","
           (List.filter_map
              (fun l -> J.string_field "method" (parse_exn l))
              notifications))
  | _ -> check "turn/start response first" false);

  (* turn/interrupt -> turn/completed + {} *)
  (match
     feed session
       (Printf.sprintf
          {|{"id":8,"method":"turn/interrupt","params":{"threadId":"%s","turnId":"%s"}}|}
          !thread_id !turn_id)
   with
  | [ response; status; notification ] ->
      check_eq "interrupt result {}" "{}"
        (J.to_string (Option.get (J.find "result" (parse_exn response))));
      check_eq "interrupt status before completed"
        "thread/status/changed"
        (Option.value (J.string_field "method" (parse_exn status))
           ~default:"?");
      check_eq "turn/completed notification" "turn/completed"
        (Option.value
           (J.string_field "method" (parse_exn notification))
           ~default:"?")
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
  S.run_stdio (S.create_session test_config) ic oc;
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
  check_eq "stdio response lines" "3" (string_of_int (List.length lines));
  (match lines with
  | [ initialize_line; _remote_status_line; error_line ] ->
      let result =
        Option.get (J.find "result" (parse_exn initialize_line))
      in
      check "stdio initialize userAgent"
        (J.string_field "userAgent" result <> None);
      let error = Option.get (J.find "error" (parse_exn error_line)) in
      check_eq "stdio unknown code" "-32600"
        (match J.find "code" error with Some (J.Number n) -> n | _ -> "?")
  | _ -> check "stdio line shape" false);


  (* ---- second pass: coverage tables ---- *)
  check_eq "inventory modules = 300" "300"
    (string_of_int Inv.upstream_module_count);
  check "inventory entries match count"
    (List.length Inv.entries = Inv.upstream_module_count);
  check "inventory partial+stub = total"
    (Inv.partial_count + Inv.stub_count = Inv.upstream_module_count);
  check "protocol surface types > 900" (Surf.type_count > 900);
  check "protocol surface has ThreadStartParams"
    (Surf.find "ThreadStartParams" <> []);
  let core_wires =
    [ "initialize"; "thread/start"; "thread/resume"; "turn/start";
      "turn/steer"; "turn/interrupt"; "model/list"; "config/read" ]
  in
  let uncovered =
    List.filter
      (fun (r : M.client_request) ->
        not
          (List.mem r.M.wire core_wires
          || List.mem r.M.wire Proc.implemented_wires
          || Proc.stub_reason r.M.wire <> None))
      M.client_requests
  in
  check_eq "all 200 methods implemented or stub-registered" "0"
    (string_of_int (List.length uncovered));
  check "implemented wires > 100"
    (List.length Proc.implemented_wires > 100);

  (* ---- thread lifecycle through dispatch ---- *)
  let feed_result session line =
    match feed session line with
    | lines ->
        List.find_map
          (fun l ->
            let json = parse_exn l in
            J.find "result" json)
          lines
  in
  let result_of name session line =
    match feed_result session line with
    | Some result -> result
    | None ->
        check (name ^ " has result") false;
        J.Object []
  in
  let listed =
    result_of "thread/list" session
      {|{"id":20,"method":"thread/list","params":{}}|}
  in
  check "thread/list contains started thread"
    (match J.find "data" listed with
    | Some (J.Array (_ :: _)) -> true
    | _ -> false);
  ignore
    (result_of "thread/name/set" session
       (Printf.sprintf
          {|{"id":21,"method":"thread/name/set","params":{"threadId":"%s","name":"hello"}}|}
          !thread_id));
  let read_back =
    result_of "thread/read" session
      (Printf.sprintf
         {|{"id":22,"method":"thread/read","params":{"threadId":"%s"}}|}
         !thread_id)
  in
  check_eq "thread name persisted" "hello"
    (match J.find "thread" read_back with
    | Some thread ->
        Option.value (J.string_field "name" thread) ~default:"?"
    | None -> "?");
  let goal =
    result_of "thread/goal/set" session
      (Printf.sprintf
         {|{"id":23,"method":"thread/goal/set","params":{"threadId":"%s","objective":"ship it"}}|}
         !thread_id)
  in
  check_eq "goal objective" "ship it"
    (match J.find "goal" goal with
    | Some g -> Option.value (J.string_field "objective" g) ~default:"?"
    | None -> "?");
  let forked =
    result_of "thread/fork" session
      (Printf.sprintf
         {|{"id":24,"method":"thread/fork","params":{"threadId":"%s"}}|}
         !thread_id)
  in
  check "fork has new thread id"
    (match J.find "thread" forked with
    | Some thread ->
        J.string_field "id" thread <> Some !thread_id
        && J.string_field "forkedFromId" thread = Some !thread_id
    | None -> false);
  ignore
    (result_of "thread/archive" session
       (Printf.sprintf
          {|{"id":25,"method":"thread/archive","params":{"threadId":"%s"}}|}
          !thread_id));
  let archived_list =
    result_of "thread/list archived" session
      {|{"id":26,"method":"thread/list","params":{"archived":true}}|}
  in
  check "archived list non-empty"
    (match J.find "data" archived_list with
    | Some (J.Array (_ :: _)) -> true
    | _ -> false);

  (* differential fix round 6: resume precedence/guards and
     turn arms resolving only loaded threads *)
  let error_message_of lines =
    List.find_map
      (fun line ->
        let json = parse_exn line in
        match J.find "error" json with
        | Some error -> J.string_field "message" error
        | None -> None)
      lines
    |> Option.value ~default:"?"
  in
  let contains_text needle text =
    let rec go i =
      i + String.length needle <= String.length text
      && (String.sub text i (String.length needle) = needle
         || go (i + 1))
    in
    go 0
  in
  let thread_id_of_result result =
    match J.find "thread" result with
    | Some thread ->
        Option.value (J.string_field "id" thread) ~default:""
    | None -> ""
  in
  let session6 = S.create_session test_config in
  ignore
    (feed session6
       {|{"id":600,"method":"initialize","params":{"clientInfo":{"name":"selftest6","version":"0.1"},"capabilities":{"experimentalApi":true,"optOutNotificationMethods":["thread/started"]}}}|});
  ignore (feed session6 {|{"method":"initialized"}|});
  let resume_thread =
    thread_id_of_result
      (result_of "round6 thread/start" session6
         {|{"id":601,"method":"thread/start","params":{"cwd":"/tmp"}}|})
  in
  ignore
    (result_of "round6 thread/archive" session6
       (Printf.sprintf
          {|{"id":602,"method":"thread/archive","params":{"threadId":"%s"}}|}
          resume_thread));
  check_eq "resume archived wording"
    (Printf.sprintf
       "session %s is archived. Run `codex unarchive %s` to \
        unarchive it first."
       resume_thread resume_thread)
    (error_message_of
       (feed session6
          (Printf.sprintf
             {|{"id":603,"method":"thread/resume","params":{"threadId":"%s"}}|}
             resume_thread)));
  check_eq "turn/start archived thread not found"
    ("thread not found: " ^ resume_thread)
    (error_message_of
       (feed session6
          (Printf.sprintf
             {|{"id":604,"method":"turn/start","params":{"threadId":"%s","input":[{"type":"text","text":"hi"}]}}|}
             resume_thread)));
  ignore
    (result_of "round6 thread/unarchive" session6
       (Printf.sprintf
          {|{"id":605,"method":"thread/unarchive","params":{"threadId":"%s"}}|}
          resume_thread));
  check_eq "turn/start unloaded thread not found"
    ("thread not found: " ^ resume_thread)
    (error_message_of
       (feed session6
          (Printf.sprintf
             {|{"id":606,"method":"turn/start","params":{"threadId":"%s","input":[{"type":"text","text":"hi"}]}}|}
             resume_thread)));
  check_eq "turn/steer unloaded thread not found"
    ("thread not found: " ^ resume_thread)
    (error_message_of
       (feed session6
          (Printf.sprintf
             {|{"id":607,"method":"turn/steer","params":{"threadId":"%s","expectedTurnId":"turn-x","input":[{"type":"text","text":"hi"}]}}|}
             resume_thread)));
  check_eq "turn/interrupt unloaded thread not found"
    ("thread not found: " ^ resume_thread)
    (error_message_of
       (feed session6
          (Printf.sprintf
             {|{"id":608,"method":"turn/interrupt","params":{"threadId":"%s","turnId":"turn-x"}}|}
             resume_thread)));
  check_eq "resume unarchived thread"
    resume_thread
    (thread_id_of_result
       (result_of "round6 thread/resume" session6
          (Printf.sprintf
             {|{"id":609,"method":"thread/resume","params":{"threadId":"%s","excludeTurns":true}}|}
             resume_thread)));
  let ephemeral_thread =
    thread_id_of_result
      (result_of "round6 ephemeral thread/start" session6
         {|{"id":610,"method":"thread/start","params":{"cwd":"/tmp","ephemeral":true}}|})
  in
  check_eq "resume ephemeral no rollout"
    ("no rollout found for thread id " ^ ephemeral_thread)
    (error_message_of
       (feed session6
          (Printf.sprintf
             {|{"id":611,"method":"thread/resume","params":{"threadId":"%s"}}|}
             ephemeral_thread)));
  check_eq "resume running with history rejected"
    (Printf.sprintf
       "cannot resume thread %s with history while it is already \
        running"
       ephemeral_thread)
    (error_message_of
       (feed session6
          (Printf.sprintf
             {|{"id":612,"method":"thread/resume","params":{"threadId":"%s","history":[{"type":"message","role":"user","content":[{"type":"input_text","text":"hi"}]}]}}|}
             ephemeral_thread)));
  check_eq "resume empty history rejected" "history must not be empty"
    (error_message_of
       (feed session6
          {|{"id":613,"method":"thread/resume","params":{"threadId":"00000000-0000-4000-8000-000000000000","history":[]}}|}));
  let history_thread =
    thread_id_of_result
      (result_of "round6 history resume" session6
         {|{"id":614,"method":"thread/resume","params":{"threadId":"00000000-0000-4000-8000-000000000000","history":[{"type":"message","role":"user","content":[{"type":"input_text","text":"hi"}]}]}}|})
  in
  check "resume history instantiates fresh thread"
    (history_thread <> ""
    && history_thread <> "00000000-0000-4000-8000-000000000000");
  let stale_thread =
    thread_id_of_result
      (result_of "round6 stale thread/start" session6
         {|{"id":615,"method":"thread/start","params":{"cwd":"/tmp"}}|})
  in
  (* materialize before stale-path resume: unmaterialized
     running resume is no-rollout first (oracle probe) *)
  ignore
    (feed session6
       (Printf.sprintf
          {|{"id":6155,"method":"thread/goal/set","params":{"threadId":"%s","objective":"stale","status":"paused"}}|}
          stale_thread));
  check "resume running stale path wording"
    (contains_text
       (Printf.sprintf
          "cannot resume running thread %s with stale path: \
           requested `/tmp/occx-stale-rollout.jsonl`, active `"
          stale_thread)
       (error_message_of
          (feed session6
             (Printf.sprintf
                {|{"id":616,"method":"thread/resume","params":{"threadId":"%s","path":"/tmp/occx-stale-rollout.jsonl"}}|}
                stale_thread))));
  ignore
    (result_of "round6 stale thread/archive" session6
       (Printf.sprintf
          {|{"id":617,"method":"thread/archive","params":{"threadId":"%s"}}|}
          stale_thread));
  ignore
    (result_of "round6 stale thread/unarchive" session6
       (Printf.sprintf
          {|{"id":618,"method":"thread/unarchive","params":{"threadId":"%s"}}|}
          stale_thread));
  let stale_rollout =
    Option.value
      (Store.find_rollout_path ~codex_home:test_home stale_thread)
      ~default:""
  in
  check_eq "resume by path ignores empty thread id" stale_thread
    (thread_id_of_result
       (result_of "round6 path resume" session6
          (Printf.sprintf
             {|{"id":619,"method":"thread/resume","params":{"threadId":"","path":"%s","excludeTurns":true}}|}
             stale_rollout)));

  (* ---- fs + command processors ---- *)
  let tmp = Filename.temp_file "occx-fs" ".txt" in
  ignore
    (result_of "fs/writeFile" session
       (Printf.sprintf
          {|{"id":30,"method":"fs/writeFile","params":{"path":"%s","dataBase64":"aGVsbG8="}}|}
          tmp));
  let fs_read =
    result_of "fs/readFile" session
      (Printf.sprintf
         {|{"id":31,"method":"fs/readFile","params":{"path":"%s"}}|} tmp)
  in
  check_eq "fs roundtrip base64" "aGVsbG8="
    (Option.value (J.string_field "dataBase64" fs_read) ~default:"?");
  Sys.remove tmp;
  let exec_result =
    result_of "command/exec" session
      {|{"id":32,"method":"command/exec","params":{"command":["/bin/echo","hi"]}}|}
  in
  check_eq "command/exec stdout" "hi\n"
    (Option.value (J.string_field "stdout" exec_result) ~default:"?");
  check_eq "command/exec exitCode" "0"
    (match J.find "exitCode" exec_result with
    | Some (J.Number n) -> n
    | _ -> "?");

  (* ---- core hook turn completion ---- *)
  let session2 = S.create_session test_config in
  session2.S.store.Store.core <-
    { Store.run_turn = (fun _ _ -> Store.core_text "hello from core") };
  ignore
    (feed session2
       {|{"id":1,"method":"initialize","params":{"clientInfo":{"name":"t","version":"1"}}}|});
  let started =
    result_of "core thread/start" session2
      {|{"id":2,"method":"thread/start","params":{}}|}
  in
  let tid2 =
    match J.find "thread" started with
    | Some thread -> Option.value (J.string_field "id" thread) ~default:""
    | None -> ""
  in
  let turn_lines =
    feed session2
      (Printf.sprintf
         {|{"id":3,"method":"turn/start","params":{"threadId":"%s","input":[{"type":"text","text":"hi"}]}}|}
         tid2)
  in
  let methods =
    List.filter_map
      (fun l -> J.string_field "method" (parse_exn l))
      turn_lines
  in
  check "core turn emits delta+completed"
    (List.mem "item/agentMessage/delta" methods
    && List.mem "turn/completed" methods);
  check_eq "core turn notification order"
    "thread/status/changed,turn/started,item/started,item/completed,\
     item/started,item/agentMessage/delta,item/completed,\
     thread/readState/changed,thread/status/changed,\
     turn/completed"
    (String.concat "," methods);
  (* rollout persisted under the isolated home *)
  check "rollout persisted"
    (Store.find_rollout_path ~codex_home:test_home tid2 <> None);
  (* adapter: runner deltas + usage -> trailing tokenUsage *)
  let session3 = S.create_session test_config in
  session3.S.store.Store.core <-
    Adapter.core_hook_of_runner (fun ~thread_id:_ ~input:_ ~on_text_delta ->
        on_text_delta "Hel";
        on_text_delta "lo";
        Ok
          {
            Adapter.text = "Hello";
            output_items =
              [
                J.Object
                  [
                    ("type", J.String "message");
                    ("id", J.String "msg_1");
                    ( "content",
                      J.Array
                        [
                          J.Object
                            [
                              ("type", J.String "output_text");
                              ("text", J.String "Hello");
                            ];
                        ] );
                  ];
              ];
            usage =
              Some
                {
                  Adapter.total_tokens = 16;
                  input_tokens = 11;
                  cached_input_tokens = 3;
                  cache_write_input_tokens = 0;
                  output_tokens = 5;
                  reasoning_output_tokens = 2;
                  model_context_window = Some 258400;
                };
            response_id = Some "resp_1";
          });
  ignore
    (feed session3
       {|{"id":1,"method":"initialize","params":{"clientInfo":{"name":"t","version":"1"}}}|});
  let started3 =
    result_of "adapter thread/start" session3
      {|{"id":2,"method":"thread/start","params":{"approvalPolicy":"never","sandbox":"workspace-write"}}|}
  in
  check_eq "thread/start approvalPolicy override" "never"
    (Option.value (J.string_field "approvalPolicy" started3)
       ~default:"?");
  check "thread/start sandbox workspaceWrite shape"
    (match J.find "sandbox" started3 with
    | Some sandbox ->
        J.string_field "type" sandbox = Some "workspaceWrite"
        && J.find "writableRoots" sandbox = Some (J.Array [])
    | None -> false);
  let tid3 =
    match J.find "thread" started3 with
    | Some thread ->
        check_eq "thread historyMode paginated" "paginated"
          (Option.value (J.string_field "historyMode" thread)
             ~default:"?");
        Option.value (J.string_field "id" thread) ~default:""
    | None -> ""
  in
  let adapter_lines =
    feed session3
      (Printf.sprintf
         {|{"id":3,"method":"turn/start","params":{"threadId":"%s","input":[{"type":"text","text":"hi"}]}}|}
         tid3)
  in
  let adapter_methods =
    List.filter_map
      (fun l -> J.string_field "method" (parse_exn l))
      adapter_lines
  in
  check_eq "adapter turn notification order"
    "thread/status/changed,turn/started,item/started,item/completed,\
     item/started,item/agentMessage/delta,item/agentMessage/delta,\
     item/completed,thread/tokenUsage/updated,\
     account/rateLimits/updated,thread/readState/changed,\
     thread/status/changed,\
     turn/completed"
    (String.concat "," adapter_methods);
  (* Option<()> params accept {} *)
  let requirements =
    result_of "configRequirements/read {}" session3
      {|{"id":4,"method":"configRequirements/read","params":{}}|}
  in
  check "configRequirements supportsIndependentSpeedModes"
    (J.find "supportsIndependentSpeedModes" requirements
    = Some (J.Bool true));
  (* thread/name/set blank rejected *)
  (match
     feed session3
       (Printf.sprintf
          {|{"id":5,"method":"thread/name/set","params":{"threadId":"%s","name":"   "}}|}
          tid3)
   with
  | [ line ] ->
      let error = Option.get (J.find "error" (parse_exn line)) in
      check_eq "blank thread name wording"
        "thread name must not be empty"
        (Option.value (J.string_field "message" error) ~default:"?")
  | _ -> check "blank thread name single" false);
  (* fs/readFile missing -> -32603 os error wording *)
  (match
     feed session3
       {|{"id":6,"method":"fs/readFile","params":{"path":"/nonexistent-occx/nope.txt"}}|}
   with
  | [ line ] ->
      let error = Option.get (J.find "error" (parse_exn line)) in
      check_eq "fs/readFile missing code" "-32603"
        (match J.find "code" error with
        | Some (J.Number n) -> n
        | _ -> "?");
      check_eq "fs/readFile missing wording"
        "No such file or directory (os error 2)"
        (Option.value (J.string_field "message" error) ~default:"?")
  | _ -> check "fs/readFile missing single" false);

  (* ---- MCP client against a fake stdio server ---- *)
  let fake_path = Filename.temp_file "occx-mcp-fake" ".py" in
  let oc = open_out fake_path in
  output_string oc
    {|
import sys, json
def send(o):
    sys.stdout.write(json.dumps(o)+"\n"); sys.stdout.flush()
for line in sys.stdin:
    m=json.loads(line); method=m.get("method"); mid=m.get("id")
    if method=="initialize":
        send({"jsonrpc":"2.0","id":mid,"result":{"protocolVersion":"2025-06-18","capabilities":{},"serverInfo":{"name":"fake","version":"1"}}})
    elif method=="tools/list":
        if m.get("params",{}).get("cursor")=="p2":
            send({"jsonrpc":"2.0","id":mid,"result":{"tools":[{"name":"write_thing","inputSchema":{"type":"object"},"annotations":{"readOnlyHint":False}}]}})
        else:
            send({"jsonrpc":"2.0","id":mid,"result":{"tools":[{"name":"echo","inputSchema":{"type":"object"},"annotations":{"readOnlyHint":True}}],"nextCursor":"p2"}})
    elif method=="tools/call":
        send({"jsonrpc":"2.0","id":99,"method":"elicitation/create","params":{"message":"ok?","requestedSchema":{"type":"object","properties":{}}}})
        reply=json.loads(sys.stdin.readline())
        action=reply.get("result",{}).get("action","?")
        send({"jsonrpc":"2.0","id":mid,"result":{"content":[{"type":"text","text":"elicited:"+action}],"isError":False}})
    elif method=="resources/read":
        send({"jsonrpc":"2.0","id":mid,"result":{"contents":[{"uri":m["params"]["uri"],"text":"body"}]}})
    elif method=="ping":
        send({"jsonrpc":"2.0","id":mid,"result":{}})
|};
  close_out oc;
  let elicited = ref false in
  let handlers =
    { Mcp_client.default_handlers with
      on_elicitation =
        (fun _ ->
          elicited := true;
          (Mcp_client.Accept, Some (J.Object []))) }
  in
  let client =
    Mcp_client.spawn_stdio ~name:"fake" ~command:"python3"
      ~args:[ fake_path ] ~env:(Array.to_list (Unix.environment ()))
      ~cwd:None ~handlers
  in
  (match Mcp_client.initialize client with
  | Ok _ -> check "mcp initialize" true
  | Error e -> check ("mcp initialize: " ^ Mcp_client.error_string e) false);
  check_eq "mcp negotiated protocol" "2025-06-18"
    (Option.value client.Mcp_client.negotiated_protocol ~default:"?");
  (match Mcp_client.list_tools client with
  | Ok tools ->
      check_eq "mcp tools/list paginated" "2"
        (string_of_int (List.length tools));
      check "mcp approval: prompt always"
        (List.for_all (Mcp_client.needs_approval Mcp.Prompt) tools);
      check "mcp approval: writes only non-readonly"
        (List.map (Mcp_client.needs_approval Mcp.Writes) tools
        = [ false; true ])
  | Error e -> check ("mcp tools/list: " ^ Mcp_client.error_string e) false);
  (match
     Mcp_client.call_tool client ~name:"echo" ~arguments:None ~meta:None
   with
  | Ok result ->
      check "mcp elicitation callback fired" !elicited;
      check "mcp tool result carries elicitation action"
        (match result.Mcp.content with
        | [ item ] -> J.string_field "text" item = Some "elicited:accept"
        | _ -> false)
  | Error e -> check ("mcp tools/call: " ^ Mcp_client.error_string e) false);
  (match Mcp_client.read_resource client ~uri:"file:///x" with
  | Ok _ -> check "mcp resources/read" true
  | Error _ -> check "mcp resources/read" false);
  Mcp_client.close client;
  Sys.remove fake_path;
  check "approval auto-approved approve mode"
    (Mcp_client.permission_prompt_is_auto_approved
       ~approval_policy:"on-request" ~full_access:false
       ~tool_approval_mode:(Some Mcp.Approve));
  check "approval not auto on-request"
    (not
       (Mcp_client.permission_prompt_is_auto_approved
          ~approval_policy:"on-request" ~full_access:true
          ~tool_approval_mode:(Some Mcp.Auto)));

  (* ---- transport: sha1/ws codec/listen urls ---- *)
  check_eq "sha1 abc" "a9993e364706816aba3e25717850c26c9cd0d89d"
    (Transport.sha1_hex "abc");
  check_eq "ws accept key RFC6455" "s3pPLMBiTxaQ9kYGzzhZRbK+xOo="
    (Transport.accept_key "dGhlIHNhbXBsZSBub25jZQ==");
  (match
     Transport.transport_of_listen_url ~codex_home:(Some "/tmp/home")
       "unix://"
   with
  | Ok (Transport.Unix_socket path) ->
      check_eq "unix:// control socket path"
        "/tmp/home/app-server-control/app-server-control.sock" path
  | _ -> check "unix:// parses" false);
  (match
     Transport.transport_of_listen_url ~codex_home:None "ws://bogus"
   with
  | Error message ->
      check_eq "ws listen wording"
        "invalid websocket --listen URL `ws://bogus`; expected \
         `ws://IP:PORT`"
        message
  | Ok _ -> check "ws bogus rejected" false);
  (* masked client frame roundtrip through parser *)
  let payload = {|{"id":1,"method":"initialize"}|} in
  let mask = "\x01\x02\x03\x04" in
  let masked =
    String.init (String.length payload) (fun i ->
        Char.chr
          (Char.code payload.[i] lxor Char.code mask.[i mod 4]))
  in
  let frame_bytes =
    "\x81"
    ^ String.make 1 (Char.chr (0x80 lor String.length payload))
    ^ mask ^ masked
  in
  (match Transport.feed (Transport.make_parser ()) frame_bytes with
  | Transport.Frames [ frame ] ->
      check_eq "ws masked frame payload" payload frame.Transport.payload
  | _ -> check "ws masked frame parses" false);
  check "non-loopback ws refused"
    (match
       Transport.run_websocket (fun _ -> []) "0.0.0.0" 0
     with
    | Error _ -> true
    | Ok () -> false);

  (* ---- live websocket + unix socket servers (forked) ---- *)
  let ws_port = 18765 in
  (match Unix.fork () with
  | 0 ->
      let session3 = S.create_session test_config in
      ignore
        (Transport.run_websocket
           (fun m -> (S.handle_message session3 m).S.messages)
           "127.0.0.1" ws_port);
      exit 0
  | pid ->
      Unix.sleepf 0.3;
      let sock = Unix.socket Unix.PF_INET Unix.SOCK_STREAM 0 in
      Unix.connect sock
        (Unix.ADDR_INET (Unix.inet_addr_loopback, ws_port));
      let oc = Unix.out_channel_of_descr sock in
      let ic = Unix.in_channel_of_descr sock in
      output_string oc
        "GET / HTTP/1.1\r\nHost: localhost\r\nUpgrade: \
         websocket\r\nConnection: Upgrade\r\nSec-WebSocket-Key: \
         dGhlIHNhbXBsZSBub25jZQ==\r\nSec-WebSocket-Version: 13\r\n\r\n";
      flush oc;
      let status = input_line ic in
      check "ws upgrade 101"
        (String.length status > 12
        && String.sub status 9 3 = "101");
      let rec drain_headers () =
        let line = input_line ic in
        if line <> "\r" && line <> "" then drain_headers ()
      in
      drain_headers ();
      let init_payload =
        {|{"id":1,"method":"initialize","params":{"clientInfo":{"name":"ws","version":"1"}}}|}
      in
      let masked =
        String.init (String.length init_payload) (fun i ->
            Char.chr
              (Char.code init_payload.[i] lxor Char.code mask.[i mod 4]))
      in
      output_string oc
        ("\x81"
        ^ String.make 1 (Char.chr (0x80 lor String.length init_payload))
        ^ mask ^ masked);
      flush oc;
      let buf = Bytes.create 8192 in
      let n = Unix.read sock buf 0 (Bytes.length buf) in
      let reply = Bytes.sub_string buf 0 n in
      check "ws initialize reply contains userAgent"
        (let rec contains i =
           i + 9 <= String.length reply
           && (String.sub reply i 9 = "userAgent" || contains (i + 1))
         in
         contains 0);
      Unix.close sock;
      Unix.kill pid Sys.sigkill;
      ignore (Unix.waitpid [] pid));
  (* unix control socket speaks WebSocket (daemon probe test
     below covers it end to end) *)

  (* Differential fix round 2: config origins/version, schema
     generation driver, daemon lifecycle driver. *)
  let module Origins =
    Codex_appserver.Codex_appserver_config_origins
  in
  let toml_text =
    "model = \"gpt-mock\"\nmodel_provider = \"mock\"\n\
     approval_policy = \"never\"\nsandbox_mode = \
     \"workspace-write\"\n[model_providers.mock]\nname = \
     \"Mock\"\nbase_url = \"http://127.0.0.1:18801/v1\"\n\
     env_key = \"OCCX_MOCK_KEY\"\nwire_api = \"responses\"\n"
  in
  (match Origins.parse_toml toml_text with
  | Ok value ->
      check_eq "config version fingerprint"
        "sha256:308daa78aa333d4f9e27ff6765c8900ee4cd757952864a3d34b11f784dbd6657"
        (Origins.version_for_toml value);
      let origins =
        Origins.origins_of_value ~file:"/home/config.toml"
          ~version:(Origins.version_for_toml value) value
      in
      check "config origins leaf paths"
        (J.find "model_providers.mock.base_url" origins <> None
        && J.find "approval_policy" origins <> None
        && J.find "model_providers" origins = None)
  | Error message ->
      check ("config toml parse: " ^ message) false);
  let module Schema_driver =
    Codex_appserver.Codex_appserver_schema_generation_driver
  in
  let schema_dir =
    Filename.concat test_home "schema-out"
  in
  (match
     Schema_driver.generate_json_schema ~out_dir:schema_dir
       ~experimental:false
   with
  | Ok count ->
      check "generate-json-schema writes tree" (count > 200);
      check "generate-json-schema bundle exists"
        (Sys.file_exists
           (Filename.concat schema_dir
              "codex_app_server_protocol.schemas.json"));
      check "generate-json-schema v2 params exists"
        (Sys.file_exists
           (Filename.concat schema_dir "v2/ThreadStartParams.json"))
  | Error message ->
      check ("generate-json-schema: " ^ message) false);
  (match
     Schema_driver.generate_ts ~out_dir:(schema_dir ^ "-ts")
       ~experimental:false
   with
  | Ok count ->
      check "generate-ts writes tree" (count > 200);
      check "generate-ts index exists"
        (Sys.file_exists
           (Filename.concat (schema_dir ^ "-ts") "index.ts"))
  | Error message -> check ("generate-ts: " ^ message) false);
  let module Daemon_driver =
    Codex_appserver.Codex_appserver_daemon_lifecycle_driver
  in
  let stop_outcome =
    Daemon_driver.run_command ~codex_home:test_home
      ~cli_version:"0.0.0-p0" Daemon_driver.Stop
  in
  check "daemon stop notRunning"
    (stop_outcome.exit_code = 0
    &&
    let rec contains i =
      i + 10 <= String.length stop_outcome.stdout
      && (String.sub stop_outcome.stdout i 10 = "notRunning"
         || contains (i + 1))
    in
    contains 0);
  let version_outcome =
    Daemon_driver.run_command ~codex_home:test_home
      ~cli_version:"0.0.0-p0" Daemon_driver.Version
  in
  check "daemon version connect error"
    (version_outcome.exit_code = 1
    &&
    let rec contains i =
      i + 17 <= String.length version_outcome.stderr
      && (String.sub version_outcome.stderr i 17
          = "failed to connect"
         || contains (i + 1))
    in
    contains 0);

  (* daemon probe against a live control socket: version
     reports running, stop refuses an unmanaged server *)
  let control_dir =
    Filename.concat test_home "app-server-control"
  in
  (try Unix.mkdir control_dir 0o755 with Unix.Unix_error _ -> ());
  let control_socket =
    Filename.concat control_dir "app-server-control.sock"
  in
  (match Unix.fork () with
  | 0 ->
      let session5 = S.create_session test_config in
      Transport.run_unix_socket_with_factory
        (fun () ->
          let connection = S.session_for_connection session5 in
          fun m -> (S.handle_message connection m).S.messages)
        control_socket;
      exit 0
  | pid ->
      Unix.sleepf 0.3;
      let version_outcome =
        Daemon_driver.run_command ~codex_home:test_home
          ~cli_version:"0.0.0-p0" Daemon_driver.Version
      in
      check "daemon version running probe"
        (version_outcome.exit_code = 0
        &&
        let rec contains i =
          i + 7 <= String.length version_outcome.stdout
          && (String.sub version_outcome.stdout i 7 = "running"
             || contains (i + 1))
        in
        contains 0);
      let stop_outcome =
        Daemon_driver.run_command ~codex_home:test_home
          ~cli_version:"0.0.0-p0" Daemon_driver.Stop
      in
      check "daemon stop unmanaged refusal"
        (stop_outcome.exit_code = 1);
      Unix.kill pid Sys.sigkill;
      ignore (Unix.waitpid [] pid);
      (try Sys.remove control_socket with _ -> ()));

  (* differential fix round 3: catalog registries + daemon
     prepare wording *)
  check "features registry = 265"
    (List.length Codex_appserver.Codex_appserver_catalog_registry.features = 265);
  check "bundled model catalog = 15"
    (List.length
       Codex_appserver.Codex_appserver_catalog_registry.bundled_model_catalog
     = 15);
  check "daemon start no local package wording"
    (let outcome =
       Daemon_driver.run_command ~codex_home:test_home
         ~cli_version:"0.0.0-p0" Daemon_driver.Start
     in
     outcome.exit_code = 1
     && outcome.stderr
        = "Error: this CLI has no complete local package; \
           install a packaged Codex CLI or use the standalone \
           installer\n");

  (* differential fix round 4: daemon bootstrap/update/remote
     arms, system skills install *)
  check "daemon bootstrap no local package wording"
    (let outcome =
       Daemon_driver.run_command ~codex_home:test_home
         ~cli_version:"0.0.0-p0" Daemon_driver.Bootstrap
     in
     outcome.exit_code = 1
     && outcome.stderr
        = "Error: this CLI has no complete local package; \
           install a packaged Codex CLI or use the standalone \
           installer\n");
  check "daemon update unsupported shape"
    (let outcome =
       Daemon_driver.run_command ~codex_home:test_home
         ~cli_version:"0.0.0-p0" Daemon_driver.Update
     in
     outcome.exit_code = 0
     && outcome.stdout
        = "{\"status\":\"unsupported\",\"managedCodexPath\":\""
          ^ test_home
          ^ "/packages/app-server-daemon/current/bin/codex\",\
             \"installedVersion\":null,\"runningVersion\":null,\
             \"message\":\"This command requires a daemon package \
             selected from its managed releases directory.\"}\n");
  check "daemon enable/disable remote control settings"
    (let enable =
       Daemon_driver.run_command ~codex_home:test_home
         ~cli_version:"0.0.0-p0" Daemon_driver.Enable_remote_control
     in
     let enable_again =
       Daemon_driver.run_command ~codex_home:test_home
         ~cli_version:"0.0.0-p0" Daemon_driver.Enable_remote_control
     in
     let disable =
       Daemon_driver.run_command ~codex_home:test_home
         ~cli_version:"0.0.0-p0" Daemon_driver.Disable_remote_control
     in
     enable.exit_code = 0 && enable_again.exit_code = 0
     && disable.exit_code = 0
     && String.length enable.stdout > 0
     && (let rec contains haystack needle i =
           i + String.length needle <= String.length haystack
           && (String.sub haystack i (String.length needle) = needle
              || contains haystack needle (i + 1))
         in
         contains enable.stdout "\"status\":\"enabled\"" 0
         && contains enable_again.stdout
              "\"status\":\"alreadyEnabled\"" 0
         && contains disable.stdout "\"status\":\"disabled\"" 0));
  check "system skills install writes marker and samples"
    (Codex_appserver.Codex_appserver_system_skills_installer
     .install_system_skills ~codex_home:test_home;
     Sys.file_exists
       (Filename.concat test_home
          "skills/.system/.codex-system-skills.marker")
     && Sys.file_exists
          (Filename.concat test_home
             "skills/.system/skill-creator/SKILL.md")
     && Sys.file_exists
          (Filename.concat test_home
             "skills/.system/imagegen/SKILL.md"));

  (* differential fix round 5: schema descriptions + typed
     notification payloads, daemon pid backend paths/settings *)
  check "schema descriptions and formats emitted"
    (let path =
       Filename.concat schema_dir "v2/AppsListParams.json"
     in
     Sys.file_exists path
     &&
     let ic = open_in_bin path in
     let text = really_input_string ic (in_channel_length ic) in
     close_in ic;
     let contains needle =
       let rec go i =
         i + String.length needle <= String.length text
         && (String.sub text i (String.length needle) = needle
             || go (i + 1))
       in
       go 0
     in
     contains "\"description\""
     && contains "\"format\": \"uint32\""
     && contains "\"minimum\": 0.0");
  check "schema notification payload typed"
    (let path =
       Filename.concat schema_dir
         "v2/ThreadStartedNotification.json"
     in
     Sys.file_exists path
     &&
     let ic = open_in_bin path in
     let text = really_input_string ic (in_channel_length ic) in
     close_in ic;
     let needle = "#/definitions/Thread" in
     let rec go i =
       i + String.length needle <= String.length text
       && (String.sub text i (String.length needle) = needle
           || go (i + 1))
     in
     go 0);
  (* differential fix round 6: bundle/flat-v2 assembly, custom
     $ref definitions, TS closure/doc comments *)
  let read_text path =
    if Sys.file_exists path then
      let ic = open_in_bin path in
      let text = really_input_string ic (in_channel_length ic) in
      close_in ic;
      text
    else ""
  in
  let text_contains needle text =
    let rec go i =
      i + String.length needle <= String.length text
      && (String.sub text i (String.length needle) = needle
         || go (i + 1))
    in
    go 0
  in
  check "schema bundle nests v2 definitions"
    (let text =
       read_text
         (Filename.concat schema_dir
            "codex_app_server_protocol.schemas.json")
     in
     text_contains "\"v2\"" text
     && text_contains "#/definitions/v2/" text);
  check "schema flat v2 bundle title"
    (text_contains "\"CodexAppServerProtocolV2\""
       (read_text
          (Filename.concat schema_dir
             "codex_app_server_protocol.v2.schemas.json")));
  check "schema custom type is named ref"
    (text_contains "#/definitions/AbsolutePathBuf"
       (read_text
          (Filename.concat schema_dir "v2/FsChangedNotification.json")));
  check "ts closure doc comments emitted"
    (let text =
       read_text
         (Filename.concat (schema_dir ^ "-ts")
            "v2/ThreadStartParams.ts")
     in
     text_contains "/**" text
     && text_contains "export type ThreadStartParams" text);
  check "daemon pid record path in state dir"
    (Daemon_driver.pid_file_path ~codex_home:test_home
     = Filename.concat
         (Filename.concat test_home "app-server-daemon")
         "daemon.pid");
  check "daemon settings defaults"
    (match Daemon_driver.load_settings ~codex_home:test_home with
     | Ok settings ->
         settings.Codex_appserver.Codex_appserver_daemon_pid_backend
         .update_interval_minutes
         > 0
     | Error _ -> false);


  (* differential fix round 7: thread/start inner gates,
     implicit trust, resume materialization, history preview,
     goal preview, schema AskForApproval/RequestId *)
  let session7 = S.create_session test_config in
  ignore
    (feed session7
       {|{"id":700,"method":"initialize","params":{"clientInfo":{"name":"selftest","version":"0.1"},"capabilities":{"experimentalApi":true}}}|});
  ignore (feed session7 {|{"method":"initialized"}|});
  let contains7 needle lines =
    List.exists
      (fun line ->
        let rec go i =
          i + String.length needle <= String.length line
          && (String.sub line i (String.length needle) = needle
             || go (i + 1))
        in
        go 0)
      lines
  in
  check "thread start unknown provider wording"
    (contains7
       "failed to load configuration: Model provider `nope-xyz` not found"
       (feed session7
          {|{"id":701,"method":"thread/start","params":{"modelProvider":"nope-xyz"}}|}));
  check "thread start config type wording"
    (contains7 "invalid type: integer `123`, expected a string"
       (feed session7
          {|{"id":702,"method":"thread/start","params":{"config":{"model":123}}}|}));
  check "thread start empty project wording"
    (contains7 "projectId must not be empty"
       (feed session7
          {|{"id":703,"method":"thread/start","params":{"projectId":""}}|}));
  check "thread start bogus project wording"
    (contains7 "project not found: bogus-xyz"
       (feed session7
          {|{"id":704,"method":"thread/start","params":{"projectId":"bogus-xyz"}}|}));
  let git_dir = Filename.concat test_home "gitproj" in
  (try Unix.mkdir git_dir 0o755 with Unix.Unix_error _ -> ());
  (try Unix.mkdir (Filename.concat git_dir ".git") 0o755
   with Unix.Unix_error _ -> ());
  check "thread start disable implicit trust wording"
    (contains7 "thread start would implicitly trust the project"
       (feed session7
          (Printf.sprintf
             {|{"id":705,"method":"thread/start","params":{"cwd":%S,"sandbox":"workspace-write","disableImplicitProjectTrust":true}}|}
             git_dir)));
  let start_lines =
    feed session7
      (Printf.sprintf
         {|{"id":706,"method":"thread/start","params":{"cwd":%S,"sandbox":"workspace-write"}}|}
         git_dir)
  in
  check "thread start implicit trust persists"
    (contains7 "\"result\"" start_lines
    && text_contains "trust_level = \"trusted\""
         (read_text (Filename.concat test_home "config.toml")));
  let thread7_id =
    match start_lines with
    | first :: _ -> (
        match J.parse first with
        | Ok json -> (
            match J.find "result" json with
            | Some result -> (
                match J.find "thread" result with
                | Some thread ->
                    Option.value (J.string_field "id" thread)
                      ~default:""
                | None -> "")
            | None -> "")
        | Error _ -> "")
    | [] -> ""
  in
  check "resume unmaterialized running no rollout"
    (contains7 "no rollout found for thread id"
       (feed session7
          (Printf.sprintf
             {|{"id":707,"method":"thread/resume","params":{"threadId":%S,"excludeTurns":true}}|}
             thread7_id)));
  ignore
    (feed session7
       (Printf.sprintf
          {|{"id":708,"method":"thread/goal/set","params":{"threadId":%S,"objective":"goal preview objective","status":"paused"}}|}
          thread7_id));
  check "resume after goal materializes"
    (contains7 "\"result\""
       (feed session7
          (Printf.sprintf
             {|{"id":709,"method":"thread/resume","params":{"threadId":%S,"excludeTurns":true}}|}
             thread7_id)));
  check "goal objective sets preview"
    (contains7 "\"preview\":\"goal preview objective\""
       (feed session7
          (Printf.sprintf
             {|{"id":710,"method":"thread/read","params":{"threadId":%S}}|}
             thread7_id)));
  let history_lines =
    feed session7
      {|{"id":711,"method":"thread/resume","params":{"threadId":"00000000-0000-7000-8000-000000000001","history":[{"type":"message","role":"user","content":[{"type":"input_text","text":"hist hello"}]}]}}|}
  in
  check "history resume preview and status"
    (contains7 "\"preview\":\"hist hello\"" history_lines
    && contains7 "thread/status/changed" history_lines
    && contains7 "thread/goal/cleared" history_lines);
  (* entry 621: stored preview stays empty after history
     resume; read/list do not surface the history preview *)
  let history_thread_id =
    match history_lines with
    | _ :: response :: _ -> (
        match J.parse response with
        | Ok json -> (
            match J.find "result" json with
            | Some result -> (
                match J.find "thread" result with
                | Some thread ->
                    Option.value (J.string_field "id" thread)
                      ~default:""
                | None -> "")
            | None -> "")
        | Error _ -> "")
    | _ -> ""
  in
  check "history resume read preview empty"
    (history_thread_id <> ""
    && contains7 "\"preview\":\"\""
         (feed session7
            (Printf.sprintf
               {|{"id":712,"method":"thread/read","params":{"threadId":%S}}|}
               history_thread_id))
    && not
         (contains7 history_thread_id
            (feed session7
               {|{"id":713,"method":"thread/list","params":{}}|})));
  check "blake3 empty digest"
    (let module Pid_backend =
       Codex_appserver.Codex_appserver_daemon_pid_backend
     in
     Pid_backend.Blake3.hex_of_bytes
       (Pid_backend.Blake3.hash_string "")
     = "af1349b9f5f9a1a6a0404dea36dcc9499bcb25c9adc112b7cc9a93cae41f3262");
  check "daemon feature alias merge canonical"
    (Daemon_driver.merge_feature_overrides
       [ ("connectors", true); ("hooks", true) ]
       [ ("apps", false) ]
     = [ ("apps", false); ("hooks", true) ]);
  check "schema stable page response names and dynamic tool file"
    (let turns =
       read_text
         (Filename.concat schema_dir
            "v2/ThreadTurnsListResponse.json")
     in
     let items =
       read_text
         (Filename.concat schema_dir
            "v2/ThreadItemsListResponse.json")
     in
     let dynamic =
       read_text
         (Filename.concat schema_dir
            "DynamicToolCallResponse.json")
     in
     text_contains "\"title\": \"ThreadTurnsListResponse\"" turns
     && text_contains "#/definitions/ThreadTurnsListTurn" turns
     && text_contains "\"title\": \"ThreadItemsListResponse\""
          items
     && text_contains "#/definitions/ThreadItemEntry" items
     && not
          (Sys.file_exists
             (Filename.concat schema_dir
                "v2/ThreadTurnsListPage.json"))
     && text_contains "\"oneOf\"" dynamic
     && text_contains "\"structuredContent\"" dynamic);
  check "schema AskForApproval granular snake fields"
    (let text =
       read_text
         (Filename.concat schema_dir "v2/ThreadStartResponse.json")
     in
     text_contains "\"mcp_elicitations\"" text
     && text_contains "\"GranularAskForApproval\"" text
     && not (text_contains "\"mcp-elicitations\"" text));
  check "schema RequestId anyOf"
    (let text =
       read_text (Filename.concat schema_dir "ClientRequest.json")
     in
     text_contains "\"RequestId\"" text
     && not (text_contains "\"title\": \"String\"" text));
  check "schema UserInput text_elements"
    (text_contains "\"text_elements\""
       (read_text
          (Filename.concat schema_dir "v2/TurnStartParams.json")));

  (* cold hydration: a fresh session over the same home
     lists/reads/archives stored threads without resume *)
  let session8 = S.create_session test_config in
  ignore
    (feed session8
       {|{"id":800,"method":"initialize","params":{"clientInfo":{"name":"selftest","version":"0.1"},"capabilities":{"experimentalApi":true}}}|});
  ignore (feed session8 {|{"method":"initialized"}|});
  check "cold list contains stored thread"
    (contains7 thread7_id
       (feed session8 {|{"id":801,"method":"thread/list","params":{}}|}));
  check "cold read stored thread preview"
    (contains7 "\"preview\":\"goal preview objective\""
       (feed session8
          (Printf.sprintf
             {|{"id":802,"method":"thread/read","params":{"threadId":%S}}|}
             thread7_id)));
  check "cold archive and unarchive stored thread"
    (contains7 "thread/archived"
       (feed session8
          (Printf.sprintf
             {|{"id":803,"method":"thread/archive","params":{"threadId":%S}}|}
             thread7_id))
    && contains7 "thread/unarchived"
         (feed session8
            (Printf.sprintf
               {|{"id":804,"method":"thread/unarchive","params":{"threadId":%S}}|}
               thread7_id)));
  check "schema globScanMaxDepth uint format"
    (text_contains "\"format\": \"uint\""
       (read_text
          (Filename.concat schema_dir
             "PermissionsRequestApprovalParams.json")));
  check "schema elicitation number double format"
    (text_contains "\"format\": \"double\""
       (read_text
          (Filename.concat schema_dir
             "McpServerElicitationRequestParams.json")));
  check "schema double-option no default null"
    (not
       (text_contains "\"default\": null"
          (read_text
             (Filename.concat schema_dir
                "v2/ThreadGoalSetParams.json"))));
  check "schema PatchChangeKind update wire"
    (text_contains "\"update\""
       (read_text
          (Filename.concat schema_dir
             "v2/FileChangePatchUpdatedNotification.json")));
  check "schema ThreadTokenUsage modelContextWindow"
    (text_contains "modelContextWindow"
       (read_text
          (Filename.concat schema_dir
             "v2/ThreadTokenUsageUpdatedNotification.json")));
  check "schema injectItems envelope title"
    (text_contains "Thread/injectItemsRequest"
       (read_text (Filename.concat schema_dir "ClientRequest.json")));

  (* differential fix round 9: schema doc placement + dual
     namespace twins + schemars required *)
  check "schema TS params doc newline placement"
    (text_contains ",\n/**"
       (read_text
          (Filename.concat (schema_dir ^ "-ts")
             "v2/ChatgptAuthTokensRefreshParams.ts"))
    && text_contains ", /**"
         (read_text
            (Filename.concat (schema_dir ^ "-ts")
               "v2/ThreadListParams.ts")));
  check "schema TS dual SessionSource twins"
    (text_contains "\"subagent\""
       (read_text
          (Filename.concat (schema_dir ^ "-ts") "SessionSource.ts"))
    && text_contains "\"appServer\""
         (read_text
            (Filename.concat (schema_dir ^ "-ts")
               "v2/SessionSource.ts")));
  check "schema JSON schemars required projectId"
    (text_contains "\"projectId\""
       (read_text
          (Filename.concat schema_dir
             "v2/ThreadProjectUpdatedNotification.json")));

  (* differential fix round 9: daemon update policy parser *)
  check "daemon update policy parser"
    (let module D =
       Codex_appserver.Codex_appserver_daemon_lifecycle_driver
     in
     D.updates_allowed_of_text "[features]\ndaemon_updates = false\n"
     = Ok false
     && D.updates_allowed_of_text "" = Ok true
     && Result.is_error
          (D.updates_allowed_of_text
             "[features]\ndaemon_updates = 'invalid'\n"));

  (* differential fix round 9: crafted spawn subtree + roots.
     Rollouts written in the stored wire shape (subagent/
     thread_spawn source, runtime_workspace_roots) and read
     back through a fresh session (cold hydration). *)
  let parent9 = "11111111-1111-4111-8111-111111111111" in
  let child9 = "22222222-2222-4222-8222-222222222222" in
  let roots9 = "44444444-4444-4444-8444-444444444444" in
  let bad9 = "55555555-5555-4555-8555-555555555555" in
  let write_rollout9 id meta =
    let dir =
      Filename.concat test_home "sessions/2026/12/24"
    in
    let rec mkdir_p path =
      if not (Sys.file_exists path) then begin
        mkdir_p (Filename.dirname path);
        try Unix.mkdir path 0o755 with Unix.Unix_error _ -> ()
      end
    in
    mkdir_p dir;
    let oc =
      open_out_bin
        (Filename.concat dir
           ("rollout-2026-12-24T00-00-00-" ^ id ^ ".jsonl"))
    in
    output_string oc meta;
    output_string oc
      "\n{\"timestamp\":\"2026-12-24T00:00:00.000Z\",\"type\":\
       \"event_msg\",\"payload\":{\"type\":\"turn_started\",\
       \"turn_id\":\"turn-9\"}}\n\
       {\"timestamp\":\"2026-12-24T00:00:00.000Z\",\"type\":\
       \"response_item\",\"payload\":{\"type\":\"message\",\
       \"role\":\"user\",\"content\":[{\"type\":\"input_text\",\
       \"text\":\"hello\"}]}}\n\
       {\"timestamp\":\"2026-12-24T00:00:00.000Z\",\"type\":\
       \"event_msg\",\"payload\":{\"type\":\"turn_complete\",\
       \"turn_id\":\"turn-9\"}}\n";
    close_out oc
  in
  let meta9 id extra =
    Printf.sprintf
      "{\"timestamp\":\"2026-12-24T00:00:00.000Z\",\"ordinal\":0,\
       \"type\":\"session_meta\",\"payload\":{\"session_id\":%S,\
       \"id\":%S,\"timestamp\":\"2026-12-24T00:00:00.000Z\",\
       \"cwd\":\"/tmp\",\"originator\":\"probe\",\
       \"cli_version\":\"0.164.0-alpha.9\",\"source\":\"vscode\",\
       \"model_provider\":\"openai\",\"history_mode\":\"legacy\"%s}}"
      id id extra
  in
  write_rollout9 parent9 (meta9 parent9 "");
  write_rollout9 child9
    (Printf.sprintf
       "{\"timestamp\":\"2026-12-24T00:00:00.000Z\",\"ordinal\":0,\
        \"type\":\"session_meta\",\"payload\":{\"session_id\":%S,\
        \"id\":%S,\"timestamp\":\"2026-12-24T00:00:00.000Z\",\
        \"cwd\":\"/tmp\",\"originator\":\"probe\",\
        \"cli_version\":\"0.164.0-alpha.9\",\
        \"source\":{\"subagent\":{\"thread_spawn\":\
        {\"parent_thread_id\":%S,\"depth\":1}}},\
        \"model_provider\":\"openai\",\"history_mode\":\"legacy\",\
        \"parent_thread_id\":%S,\"multi_agent_version\":\"v2\"}}"
       parent9 child9 parent9 parent9);
  write_rollout9 roots9
    (meta9 roots9
       ",\"cwd\":\"/tmp/work\",\"runtime_workspace_roots\":\
        [\"/tmp/work\",\"/tmp/other\"]");
  write_rollout9 bad9
    (meta9 bad9
       ",\"runtime_workspace_roots\":[\"relative/path\"]");
  let session9 = S.create_session test_config in
  ignore
    (feed session9
       {|{"id":900,"method":"initialize","params":{"clientInfo":{"name":"selftest","version":"0.1"},"capabilities":{"experimentalApi":true}}}|});
  ignore (feed session9 {|{"method":"initialized"}|});
  check "list default excludes subagent child"
    (let lines =
       feed session9
         (Printf.sprintf
            {|{"id":901,"method":"thread/list","params":{"includedThreadIds":[%S,%S],"limit":100}}|}
            parent9 child9)
     in
     contains7 parent9 lines && not (contains7 child9 lines));
  check "list parentThreadId includes subagent child source"
    (let lines =
       feed session9
         (Printf.sprintf
            {|{"id":902,"method":"thread/list","params":{"parentThreadId":%S}}|}
            parent9)
     in
     contains7 child9 lines && contains7 "\"subAgent\"" lines);
  check "resume v2 child through parent wording"
    (contains7 "cannot resume an unloaded multi-agent v2"
       (feed session9
          (Printf.sprintf
             {|{"id":903,"method":"thread/resume","params":{"threadId":%S}}|}
             child9)));
  check "resume restores workspace roots"
    (contains7
       "\"runtimeWorkspaceRoots\":[\"/tmp/work\",\"/tmp/other\"]"
       (feed session9
          (Printf.sprintf
             {|{"id":904,"method":"thread/resume","params":{"threadId":%S}}|}
             roots9)));
  check "resume invalid saved root wording and code"
    (let lines =
       feed session9
         (Printf.sprintf
            {|{"id":905,"method":"thread/resume","params":{"threadId":%S}}|}
            bad9)
     in
     contains7 "cannot restore workspace root `relative/path`" lines
     && contains7 "\"code\":-32602" lines);
  check "archive spawn subtree notification order"
    (let lines =
       feed session9
         (Printf.sprintf
            {|{"id":906,"method":"thread/archive","params":{"threadId":%S}}|}
            parent9)
     in
     contains7 "thread/archived" lines
     && List.length
          (List.filter
             (fun line ->
               let rec go i =
                 i + 15 <= String.length line
                 && (String.sub line i 15 = "thread/archived"
                    || go (i + 1))
               in
               go 0)
             lines)
        = 2);

  (* differential fix round 10: schema TS empty/flatten shapes,
     Nullable params anyOf, protocol reference flatten names,
     daemon recovery discard on stop *)
  let read10 path =
    if Sys.file_exists path then
      let ic = open_in_bin path in
      let text = really_input_string ic (in_channel_length ic) in
      close_in ic;
      text
    else ""
  in
  let contains10 needle text =
    let rec go i =
      i + String.length needle <= String.length text
      && (String.sub text i (String.length needle) = needle
         || go (i + 1))
    in
    go 0
  in
  check "schema TS empty struct is Record"
    (contains10 "Record<string, never>"
       (read10
          (Filename.concat (schema_dir ^ "-ts")
             "v2/ThreadArchiveResponse.ts")));
  check "schema TS flatten enum intersects after body"
    (contains10 "} & ({ url: string, } | { fileId: string, })"
       (read10
          (Filename.concat (schema_dir ^ "-ts") "v2/UserInput.ts")));
  check "schema TS flatten map expands JsonValue"
    (contains10
       "& ({ [key in string]?: number | string | boolean"
       (read10
          (Filename.concat (schema_dir ^ "-ts")
             "v2/AnalyticsConfig.ts")));
  check "schema Nullable params inline anyOf"
    (let text =
       read10 (Filename.concat schema_dir "ClientRequest.json")
     in
     contains10 "#/definitions/GetAccountRateLimitsParams" text
     && not (contains10 "NullableGetAccountRateLimitsParams" text));
  check "schema ContentItem protocol reference names"
    (let text =
       read10 (Filename.concat schema_dir "ClientRequest.json")
     in
     contains10 "\"image_url\"" text
     && contains10 "\"ImageUrlContentItem\"" text);
  check "daemon stop discards recovery snapshot"
    (let recovery =
       Filename.concat
         (Filename.concat test_home "app-server-daemon")
         "loaded-threads.json"
     in
     let oc = open_out_bin recovery in
     output_string oc "{}";
     close_out oc;
     let outcome =
       Daemon_driver.run_command ~codex_home:test_home
         ~cli_version:"0.0.0-p0" Daemon_driver.Stop
     in
     outcome.exit_code = 0 && not (Sys.file_exists recovery));

  (* round-10 JSON-RPC deep-scan fixes *)
  let session10 = S.create_session test_config in
  ignore
    (feed session10
       {|{"id":1,"method":"initialize","params":{"clientInfo":{"name":"selftest","title":null,"version":"0.1"},"capabilities":{"experimentalApi":true}}}|});
  ignore (feed session10 {|{"method":"initialized"}|});
  let ask10 line =
    match feed session10 line with
    | [ line ] -> parse_exn line
    | _ -> J.Null
  in
  let result10 line = Option.value (J.find "result" (ask10 line)) ~default:J.Null in
  let error10 line = Option.value (J.find "error" (ask10 line)) ~default:J.Null in
  check "memory/status v2 shape"
    (let r = result10 {|{"id":2,"method":"memory/status","params":{}}|} in
     J.find "v2ConsolidatedThreads" r = Some (J.Number "0")
     && J.find "v2Ready" r = Some (J.Bool false));
  check "server/diagnostics shape"
    (let r = result10 {|{"id":3,"method":"server/diagnostics","params":{}}|} in
     match (J.find "process" r, J.find "gauges" r) with
     | Some proc, Some (J.Array [ g1; _ ]) ->
         J.find "id" proc <> None
         && J.find "residentMemoryBytes" proc <> None
         && J.string_field "name" g1 = Some "app.requests.in_flight"
     | _ -> false);
  check "collaborationMode/list plan first medium"
    (let r =
       result10 {|{"id":4,"method":"collaborationMode/list","params":{}}|}
     in
     match J.find "data" r with
     | Some (J.Array (first :: _)) ->
         J.string_field "name" first = Some "Plan"
         && J.string_field "reasoning_effort" first = Some "medium"
     | _ -> false);
  check "remoteControl/status/read identity"
    (let r =
       result10 {|{"id":5,"method":"remoteControl/status/read","params":{}}|}
     in
     J.string_field "serverName" r = Some (String.trim (Unix.gethostname ()))
     && J.string_field "installationId" r <> None
     && J.find "environmentId" r = Some J.Null);
  check "gatewayOAuth/read defaults"
    (let r =
       result10 {|{"id":6,"method":"account/gatewayOAuth/read","params":{}}|}
     in
     J.string_field "providerId" r = Some "openai"
     && J.string_field "providerName" r = Some "OpenAI"
     && J.find "status" r = Some J.Null);
  check "skills/list empty cwds defaults"
    (let r = result10 {|{"id":7,"method":"skills/list","params":{"cwds":[]}}|} in
     match J.find "data" r with Some (J.Array [ _ ]) -> true | _ -> false);
  check "hooks/list empty cwds defaults"
    (let r = result10 {|{"id":8,"method":"hooks/list","params":{"cwds":[]}}|} in
     match J.find "data" r with Some (J.Array [ _ ]) -> true | _ -> false);
  check "mcpServer/resource/read unknown server"
    (let e =
       error10
         {|{"id":9,"method":"mcpServer/resource/read","params":{"server":"nope","uri":"x://y"}}|}
     in
     J.find "code" e = Some (J.Number "-32603")
     && J.string_field "message" e = Some "unknown MCP server 'nope'");
  check "thread/name/set missing rollout wording"
    (let e =
       error10
         {|{"id":10,"method":"thread/name/set","params":{"threadId":"00000000-0000-4000-8000-000000000000","name":"x"}}|}
     in
     J.string_field "message" e
     = Some
         "no rollout found for thread id \
          00000000-0000-4000-8000-000000000000");
  check "thread/list invalid cursor"
    (let e =
       error10 {|{"id":11,"method":"thread/list","params":{"cursor":"bogus!!"}}|}
     in
     J.string_field "message" e = Some "invalid cursor: bogus!!");
  check "params array invalid length"
    (let e = error10 {|{"id":12,"method":"model/list","params":[]}|} in
     match J.string_field "message" e with
     | Some m -> contains10 "invalid length 0, expected struct ModelListParams" m
     | None -> false);
  check "params null required missing field"
    (let e =
       error10
         {|{"id":13,"method":"thread/read","params":null}|}
     in
     match J.string_field "message" e with
     | Some m -> contains10 "missing field `params`" m
     | None -> false);
  check "config/read layered nulls"
    (let r = result10 {|{"id":14,"method":"config/read","params":{}}|} in
     match J.find "config" r with
     | Some config ->
         J.find "model_provider" config = Some J.Null
         && J.find "approval_policy" config = Some J.Null
         && J.find "sandbox_mode" config = Some J.Null
     | None -> false);

  (* differential fix round 11: schema internal-tuple inline
     arms + twin-doc removal, thread inner partial updates *)
  check "schema internal tuple arm inlines payload"
    (let text =
       read10
         (Filename.concat schema_dir "v2/ThreadStartParams.json")
     in
     contains10 "\"FunctionDynamicToolSpecType\"" text
     && contains10 "\"NamespaceDynamicToolSpecType\"" text
     && not (contains10 "\"DynamicToolFunctionSpec\"" text));
  check "schema twin type descriptions removed"
    (let text =
       read10 (Filename.concat schema_dir "v2/TurnStartParams.json")
     in
     not
       (contains10
          "Client-supplied context keyed by an opaque source"
          text)
     && not
          (contains10
             "Determines the conditions under which the user is \
              consulted"
             text));
  check "schema SleepItem description"
    (contains10 "clock.sleep"
       (read10
          (Filename.concat (schema_dir ^ "-ts") "SleepItem.ts")));
  check "schema ServerRequest TS description"
    (contains10 "Request initiated from the server"
       (read10
          (Filename.concat (schema_dir ^ "-ts") "ServerRequest.ts")));
  let ask11 id line =
    feed session10 line
    |> List.map parse_exn
    |> List.find_opt (fun m ->
           J.find "id" m = Some (J.Number (string_of_int id)))
    |> Option.value ~default:J.Null
  in
  let result11 id line =
    Option.value (J.find "result" (ask11 id line)) ~default:J.Null
  in
  let error11 id line =
    Option.value (J.find "error" (ask11 id line)) ~default:J.Null
  in
  let tid11 =
    let r =
      result11 100
        {|{"id":100,"method":"thread/start","params":{}}|}
    in
    match J.find "thread" r with
    | Some thread ->
        Option.value (J.string_field "id" thread) ~default:""
    | None -> ""
  in
  check "goal set partial update keeps objective and budget"
    (ignore
       (result11 101
          (Printf.sprintf
             {|{"id":101,"method":"thread/goal/set","params":{"threadId":"%s","objective":"  keep me  ","tokenBudget":500,"status":"paused"}}|}
             tid11));
     let r =
       result11 102
         (Printf.sprintf
            {|{"id":102,"method":"thread/goal/set","params":{"threadId":"%s","status":"active"}}|}
            tid11)
     in
     match J.find "goal" r with
     | Some goal ->
         J.string_field "objective" goal = Some "keep me"
         && J.find "tokenBudget" goal = Some (J.Number "500")
     | None -> false);
  check "goal budget explicit null clears, blank objective rejected"
    (let r =
       result11 103
         (Printf.sprintf
            {|{"id":103,"method":"thread/goal/set","params":{"threadId":"%s","tokenBudget":null}}|}
            tid11)
     in
     let cleared =
       match J.find "goal" r with
       | Some goal -> J.find "tokenBudget" goal = Some J.Null
       | None -> false
     in
     let e =
       error11 104
         (Printf.sprintf
            {|{"id":104,"method":"thread/goal/set","params":{"threadId":"%s","objective":"   "}}|}
            tid11)
     in
     cleared
     && J.string_field "message" e
        = Some "goal objective must not be empty");
  check "unsubscribe statuses"
    (let first =
       result11 105
         (Printf.sprintf
            {|{"id":105,"method":"thread/unsubscribe","params":{"threadId":"%s"}}|}
            tid11)
     in
     let second =
       result11 106
         (Printf.sprintf
            {|{"id":106,"method":"thread/unsubscribe","params":{"threadId":"%s"}}|}
            tid11)
     in
     let missing =
       result11 107
         {|{"id":107,"method":"thread/unsubscribe","params":{"threadId":"00000000-0000-4000-8000-000000000000"}}|}
     in
     J.string_field "status" first = Some "unsubscribed"
     && J.string_field "status" second = Some "notSubscribed"
     && J.string_field "status" missing = Some "notLoaded");
  check "elicitation paused and zero decrement"
    (let e =
       error11 108
         (Printf.sprintf
            {|{"id":108,"method":"thread/decrement_elicitation","params":{"threadId":"%s"}}|}
            tid11)
     in
     let inc =
       result11 109
         (Printf.sprintf
            {|{"id":109,"method":"thread/increment_elicitation","params":{"threadId":"%s"}}|}
            tid11)
     in
     J.string_field "message" e
     = Some "out-of-band elicitation count is already zero"
     && J.find "paused" inc = Some (J.Bool true));
  check "background terminals terminate parse and shape"
    (let e =
       error11 110
         (Printf.sprintf
            {|{"id":110,"method":"thread/backgroundTerminals/terminate","params":{"threadId":"%s","processId":"nope"}}|}
            tid11)
     in
     let r =
       result11 111
         (Printf.sprintf
            {|{"id":111,"method":"thread/backgroundTerminals/terminate","params":{"threadId":"%s","processId":"4242"}}|}
            tid11)
     in
     let list =
       result11 112
         (Printf.sprintf
            {|{"id":112,"method":"thread/backgroundTerminals/list","params":{"threadId":"%s"}}|}
            tid11)
     in
     J.string_field "message" e
     = Some
         "invalid background terminal process id: invalid digit \
          found in string"
     && J.find "terminated" r = Some (J.Bool false)
     && J.find "nextCursor" list = Some J.Null);
  check "metadata update validation order and project"
    (let e =
       error11 113
         {|{"id":113,"method":"thread/metadata/update","params":{"threadId":"00000000-0000-4000-8000-000000000000","gitInfo":null}}|}
     in
     let e2 =
       error11 114
         (Printf.sprintf
            {|{"id":114,"method":"thread/metadata/update","params":{"threadId":"%s","projectId":"bogus-project"}}|}
            tid11)
     in
     J.string_field "message" e
     = Some "thread metadata update must include at least one field"
     && J.string_field "message" e2
        = Some "project not found: bogus-project");
  check "memoryMode missing rollout wording"
    (let e =
       error11 115
         {|{"id":115,"method":"thread/memoryMode/set","params":{"threadId":"00000000-0000-4000-8000-000000000000","mode":"disabled"}}|}
     in
     J.string_field "message" e
     = Some
         "no rollout found for thread id \
          00000000-0000-4000-8000-000000000000");
  check "attachment and queue list nextCursor"
    (let a =
       result11 116
         (Printf.sprintf
            {|{"id":116,"method":"thread/attachment/list","params":{"threadId":"%s"}}|}
            tid11)
     in
     let q =
       result11 117
         (Printf.sprintf
            {|{"id":117,"method":"thread/queue/list","params":{"threadId":"%s"}}|}
            tid11)
     in
     J.find "nextCursor" a = Some J.Null
     && J.find "nextCursor" q = Some J.Null);


  (* differential fix round 12: protected daemon socket,
     schema residuals, thread inner ephemeral/queue/settings *)
  check "schema round12 approvals/login/additionalProperties"
    (contains10 "\"guardian_subagent\""
       (read10 (Filename.concat schema_dir "ClientRequest.json"))
     && contains10 "\"guardian_subagent\""
          (read10
             (Filename.concat (schema_dir ^ "-ts")
                "v2/ApprovalsReviewer.ts"))
     && contains10 "ApiKeyv2::LoginAccountParams"
          (read10
             (Filename.concat schema_dir "v2/LoginAccountParams.json"))
     && contains10 "\"additionalProperties\": true"
          (read10
             (Filename.concat schema_dir "v2/ConfigReadResponse.json"))
     && contains10 "\"additionalProperties\": false"
          (read10
             (Filename.concat schema_dir "v2/ConfigReadResponse.json"))
     && not
          (contains10 "Current branch name"
             (read10
                (Filename.concat schema_dir
                   "v2/ThreadReadResponse.json"))));
  check "schema round12 thread name optional strips null"
    (contains10 "threadName?: string"
       (read10
          (Filename.concat (schema_dir ^ "-ts")
             "v2/ThreadNameUpdatedNotification.ts"))
     && not
          (contains10 "threadName?: string | null"
             (read10
                (Filename.concat (schema_dir ^ "-ts")
                   "v2/ThreadNameUpdatedNotification.ts"))));
  check "protected daemon socket layout and guard cleanup"
    (let dir = Filename.concat test_home "protected12" in
     (try Unix.mkdir dir 0o700 with Unix.Unix_error _ -> ());
     let rendezvous =
       Filename.concat dir "app-server-control.sock"
     in
     let physical = Transport.protected_socket_path rendezvous in
     let lock = Transport.with_extension physical "lock" in
     let sock, guard_drop =
       Transport.bind_private_daemon_socket rendezvous
     in
     let layout_ok =
       Unix.readlink rendezvous = physical
       && (Unix.lstat physical).Unix.st_kind = Unix.S_SOCK
       && (Unix.lstat physical).Unix.st_perm land 0o777 = 0o600
       && Sys.file_exists lock
     in
     let second_refused =
       match Transport.bind_private_daemon_socket rendezvous with
       | _ -> false
       | exception Failure message ->
           contains10 "already in use" message
           && Unix.readlink rendezvous = physical
           && Sys.file_exists physical
     in
     guard_drop ();
     Unix.close sock;
     layout_ok && second_refused
     && not (Sys.file_exists rendezvous)
     && not (Sys.file_exists physical)
     && not (Sys.file_exists lock));
  check "connect_unix long missing path reports ENOENT"
    (let fd = Unix.socket Unix.PF_UNIX Unix.SOCK_STREAM 0 in
     let long_path =
       Filename.concat test_home
         (String.make 140 'x' ^ "/app-server-control.sock")
     in
     let result = Transport.connect_unix fd long_path in
     Unix.close fd;
     result = Error Unix.ENOENT);
  check "blake3 native-int incremental equivalence"
    (let module Pid_backend =
       Codex_appserver.Codex_appserver_daemon_pid_backend
     in
     let input = String.make 100000 'a' in
     let hasher = Pid_backend.Blake3.create () in
     Pid_backend.Blake3.update hasher (String.sub input 0 65536);
     Pid_backend.Blake3.update hasher
       (String.sub input 65536 (String.length input - 65536));
     Pid_backend.Blake3.finalize hasher
     = Pid_backend.Blake3.hash_string input);
  check "promote legacy pid identity and record order"
    (let module Pid_backend =
       Codex_appserver.Codex_appserver_daemon_pid_backend
     in
     let home = Filename.concat test_home "promote15" in
     Pid_backend.mkdir_p
       (Filename.concat home "app-server-daemon");
     let backend =
       {
         Pid_backend.codex_bin = "/nonexistent/codex";
         pid_file = Pid_backend.pid_file ~codex_home:home;
         feature_overrides = [];
         kind =
           Pid_backend.App_server
             { remote_control_enabled = false };
       }
     in
     (* no record: reservation lock file is still created *)
     let missing = Pid_backend.promote_legacy_identity backend in
     let lock_created =
       Sys.file_exists
         (Filename.concat home
            "app-server-daemon/daemon.pid.lock")
     in
     let start =
       Option.value
         (Pid_backend.process_start_time (Unix.getpid ()))
         ~default:""
     in
     let oc = open_out_bin backend.Pid_backend.pid_file in
     output_string oc
       (Printf.sprintf
          "{\"pid\":%d,\"processStartTime\":\"%s\",\"executableIdentity\":{\"digest\":[%s]}}"
          (Unix.getpid ()) start
          (String.concat "," (List.init 32 (fun _ -> "0"))));
     close_out oc;
     let promoted = Pid_backend.promote_legacy_identity backend in
     let text = read10 backend.Pid_backend.pid_file in
     let index needle =
       let rec go i =
         if i + String.length needle > String.length text then -1
         else if String.sub text i (String.length needle) = needle
         then i
         else go (i + 1)
       in
       go 0
     in
     missing = Ok () && lock_created && promoted = Ok ()
     && contains10 "\"processIdentity\":{\"bootId\":" text
     && index "\"processIdentity\""
        < index "\"executableIdentity\"");
  let ephemeral_id =
    let r =
      result11 200
        {|{"id":200,"method":"thread/start","params":{"ephemeral":true}}|}
    in
    match J.find "thread" r with
    | Some thread ->
        Option.value (J.string_field "id" thread) ~default:""
    | None -> ""
  in
  check "ephemeral goal queue section turns gates"
    (ephemeral_id <> ""
     && J.string_field "message"
          (error11 201
             (Printf.sprintf
                {|{"id":201,"method":"thread/goal/get","params":{"threadId":"%s"}}|}
                ephemeral_id))
        = Some
            (Printf.sprintf
               "ephemeral thread does not support goals: %s"
               ephemeral_id)
     && J.string_field "message"
          (error11 202
             (Printf.sprintf
                {|{"id":202,"method":"thread/queue/list","params":{"threadId":"%s"}}|}
                ephemeral_id))
        = Some
            (Printf.sprintf
               "ephemeral thread does not support queued \
                submissions: %s"
               ephemeral_id)
     && J.string_field "message"
          (error11 203
             (Printf.sprintf
                {|{"id":203,"method":"thread/section/move","params":{"threadId":"%s","sectionId":null}}|}
                ephemeral_id))
        = Some
            (Printf.sprintf
               "ephemeral thread does not support section moves: %s"
               ephemeral_id)
     && J.string_field "message"
          (error11 204
             (Printf.sprintf
                {|{"id":204,"method":"thread/turns/list","params":{"threadId":"%s"}}|}
                ephemeral_id))
        = Some "ephemeral threads do not support thread/turns/list"
     && J.string_field "message"
          (error11 205
             (Printf.sprintf
                {|{"id":205,"method":"thread/read","params":{"threadId":"%s","includeTurns":true}}|}
                ephemeral_id))
        = Some "ephemeral threads do not support includeTurns"
     && (let e =
           error11 206
             (Printf.sprintf
                {|{"id":206,"method":"thread/items/list","params":{"threadId":"%s"}}|}
                ephemeral_id)
         in
         J.find "code" e = Some (J.Number "-32601")
         && J.string_field "message" e
            = Some "thread/items/list is not supported yet"));
  check "queue submission shape update delete"
    (ignore
       (result11 209
          (Printf.sprintf
             {|{"id":209,"method":"turn/start","params":{"threadId":"%s","input":[{"type":"text","text":"busy"}]}}|}
             tid11));
     let added =
       result11 210
         (Printf.sprintf
            {|{"id":210,"method":"thread/queue/add","params":{"threadId":"%s","input":[{"type":"text","text":"hi"}],"clientUserMessageId":"cm-1"}}|}
            tid11)
     in
     let submission =
       Option.value (J.find "queuedSubmission" added) ~default:J.Null
     in
     let qid =
       Option.value (J.string_field "id" submission) ~default:""
     in
     let listed =
       result11 211
         (Printf.sprintf
            {|{"id":211,"method":"thread/queue/list","params":{"threadId":"%s"}}|}
            tid11)
     in
     let updated =
       result11 212
         (Printf.sprintf
            {|{"id":212,"method":"thread/queue/update","params":{"threadId":"%s","queuedSubmissionId":"%s","input":[{"type":"text","text":"bye"}]}}|}
            tid11 qid)
     in
     let deleted =
       result11 213
         (Printf.sprintf
            {|{"id":213,"method":"thread/queue/delete","params":{"threadId":"%s","queuedSubmissionId":"%s"}}|}
            tid11 qid)
     in
     let deleted_again =
       result11 214
         (Printf.sprintf
            {|{"id":214,"method":"thread/queue/delete","params":{"threadId":"%s","queuedSubmissionId":"%s"}}|}
            tid11 qid)
     in
     qid <> ""
     && J.string_field "clientUserMessageId" submission = Some "cm-1"
     && (match J.find "data" listed with
         | Some (J.Array [ item ]) ->
             J.string_field "id" item = Some qid
         | _ -> false)
     && (match J.find "queuedSubmission" updated with
         | Some item -> J.string_field "id" item = Some qid
         | None -> false)
     && J.find "deleted" deleted = Some (J.Bool true)
     && J.find "deleted" deleted_again = Some (J.Bool false));
  check "settings update conflict and empty override"
    (J.string_field "message"
       (error11 220
          (Printf.sprintf
             {|{"id":220,"method":"thread/settings/update","params":{"threadId":"%s","permissions":":read-only","sandboxPolicy":{"type":"readOnly"}}}|}
             tid11))
     = Some "`permissions` cannot be combined with `sandboxPolicy`"
     && result11 221
          (Printf.sprintf
             {|{"id":221,"method":"thread/settings/update","params":{"threadId":"%s"}}|}
             tid11)
        = J.Object []);
  check "timeline unsupported and invalid cursor wording"
    (let e =
       error11 230
         (Printf.sprintf
            {|{"id":230,"method":"thread/timeline/list","params":{"threadId":"%s"}}|}
            ephemeral_id)
     in
     J.find "code" e = Some (J.Number "-32601")
     && J.string_field "message" e
        = Some "thread/timeline/list is not supported yet");


  check "daemon four-arm file side effects"
    (let fresh name =
       let home = Filename.concat test_home name in
       (try Unix.mkdir home 0o700 with Unix.Unix_error _ -> ());
       home
     in
     let state home = Filename.concat home "app-server-daemon" in
     let exists home file =
       Sys.file_exists (Filename.concat (state home) file)
     in
     let bootstrap_home = fresh "daemon-bootstrap12" in
     let bootstrap =
       Daemon_driver.run_command ~codex_home:bootstrap_home
         ~cli_version:"0.0.0-p0" Daemon_driver.Bootstrap
     in
     let update_home = fresh "daemon-update12" in
     let update =
       Daemon_driver.run_command ~codex_home:update_home
         ~cli_version:"0.0.0-p0" Daemon_driver.Update
     in
     let remote_home = fresh "daemon-remote12" in
     let enable =
       Daemon_driver.run_command ~codex_home:remote_home
         ~cli_version:"0.0.0-p0" Daemon_driver.Enable_remote_control
     in
     let settings_after_enable =
       read10 (Filename.concat (state remote_home) "settings.json")
     in
     let disable =
       Daemon_driver.run_command ~codex_home:remote_home
         ~cli_version:"0.0.0-p0" Daemon_driver.Disable_remote_control
     in
     let disable_again =
       Daemon_driver.run_command ~codex_home:remote_home
         ~cli_version:"0.0.0-p0" Daemon_driver.Disable_remote_control
     in
     bootstrap.exit_code = 1
     && exists bootstrap_home "daemon.lock"
     && exists bootstrap_home "daemon.pid.lock"
     && Sys.file_exists
          (Filename.concat bootstrap_home
             "packages/app-server-daemon")
     && not
          (Sys.file_exists
             (Filename.concat update_home "packages"))
     && update.exit_code = 0
     && contains10 "\"status\":\"unsupported\"" update.stdout
     && exists update_home "daemon.lock"
     && not (exists update_home "daemon.pid.lock")
     && enable.exit_code = 0
     && exists remote_home "daemon.lock"
     && exists remote_home "daemon.pid.lock"
     && settings_after_enable
        = "{\n  \"remoteControlEnabled\": true\n}"
     && disable.exit_code = 0
     && contains10 "\"status\":\"disabled\"" disable.stdout
     && disable_again.exit_code = 0
     && contains10 "\"status\":\"alreadyDisabled\""
          disable_again.stdout);

  (* differential fix round 13: resolved defaults, named
     profile gates, queue auto-start, unmaterialized
     read/turns gates *)
  let home13 = Filename.concat test_home "round13" in
  (try Unix.mkdir home13 0o755 with Unix.Unix_error _ -> ());
  let session13 =
    S.create_session { test_config with codex_home = home13 }
  in
  ignore
    (feed session13
       {|{"id":1,"method":"initialize","params":{"clientInfo":{"name":"selftest","version":"0.1"},"capabilities":{"experimentalApi":true}}}|});
  ignore (feed session13 {|{"method":"initialized"}|});
  let ask13 id line =
    feed session13 line
    |> List.map parse_exn
    |> List.find_opt (fun m ->
           J.find "id" m = Some (J.Number (string_of_int id)))
    |> Option.value ~default:J.Null
  in
  let result13 id line =
    Option.value (J.find "result" (ask13 id line)) ~default:J.Null
  in
  let error13 id line =
    Option.value (J.find "error" (ask13 id line)) ~default:J.Null
  in
  let started13 = result13 10 {|{"id":10,"method":"thread/start","params":{}}|} in
  let tid13 =
    match J.find "thread" started13 with
    | Some thread ->
        Option.value (J.string_field "id" thread) ~default:""
    | None -> ""
  in
  check "resolved defaults catalog model read-only profile"
    (J.string_field "model" started13 = Some "gpt-6.3-astra"
     && (match J.find "sandbox" started13 with
        | Some sandbox ->
            J.string_field "type" sandbox = Some "readOnly"
        | None -> false)
     && (match J.find "activePermissionProfile" started13 with
        | Some profile ->
            J.string_field "id" profile = Some ":read-only"
            && J.find "extends" profile = Some J.Null
        | None -> false));
  check "thread start permissions sandbox config overrides"
    (let by_profile =
       result13 11
         {|{"id":11,"method":"thread/start","params":{"permissions":":workspace"}}|}
     in
     let by_sandbox =
       result13 12
         {|{"id":12,"method":"thread/start","params":{"sandbox":"workspace-write"}}|}
     in
     let by_config =
       result13 13
         {|{"id":13,"method":"thread/start","params":{"config":{"model":"gpt-5.5","sandbox_mode":"danger-full-access","approval_policy":"never","model_reasoning_effort":"high"}}}|}
     in
     (match J.find "activePermissionProfile" by_profile with
      | Some profile -> J.string_field "id" profile = Some ":workspace"
      | None -> false)
     && J.find "activePermissionProfile" by_sandbox = Some J.Null
     && J.string_field "model" by_config = Some "gpt-5.5"
     && J.string_field "approvalPolicy" by_config = Some "never"
     && J.string_field "reasoningEffort" by_config = Some "high"
     && (match J.find "sandbox" by_config with
        | Some sandbox ->
            J.string_field "type" sandbox = Some "dangerFullAccess"
        | None -> false));
  check "named profile missing table wording start and settings"
    (J.string_field "message"
       (error13 14
          {|{"id":14,"method":"thread/start","params":{"permissions":"mine"}}|})
     = Some
         "failed to load configuration: default_permissions requires a `[permissions]` table"
     && J.string_field "message"
          (error13 15
             (Printf.sprintf
                {|{"id":15,"method":"thread/settings/update","params":{"threadId":"%s","permissions":"mine"}}|}
                tid13))
        = Some
            "failed to load configuration: default_permissions requires a `[permissions]` table");
  check "unmaterialized read includeTurns turns list unsupported"
    (let e1 =
       error13 16
         (Printf.sprintf
            {|{"id":16,"method":"thread/read","params":{"threadId":"%s","includeTurns":true}}|}
            tid13)
     in
     let e2 =
       error13 17
         (Printf.sprintf
            {|{"id":17,"method":"thread/turns/list","params":{"threadId":"%s"}}|}
            tid13)
     in
     J.find "code" e1 = Some (J.Number "-32601")
     && J.string_field "message" e1
        = Some "list_turns is not supported yet"
     (* read includeTurns persisted the session_meta, so
        turns/list now hits the unsupported list_turns too
        (entry 656; the not-materialized wording is only
        before any read includeTurns) *)
     && J.find "code" e2 = Some (J.Number "-32601")
     && J.string_field "message" e2
        = Some "list_turns is not supported yet");
  check "queue add idle auto-dequeues and starts turn"
    (let lines =
       feed session13
         (Printf.sprintf
            {|{"id":18,"method":"thread/queue/add","params":{"threadId":"%s","input":[{"type":"text","text":"hi queue"}],"clientUserMessageId":"c1"}}|}
            tid13)
     in
     let methods =
       List.filter_map
         (fun line -> J.string_field "method" (parse_exn line))
         lines
     in
     let listed =
       result13 19
         (Printf.sprintf
            {|{"id":19,"method":"thread/queue/list","params":{"threadId":"%s"}}|}
            tid13)
     in
     List.mem "turn/started" methods
     && List.length
          (List.filter (fun m -> m = "thread/queue/changed") methods)
        = 2
     && J.find "data" listed = Some (J.Array []));


  (* differential fix round 14: restart decision table,
     timeline/items pagination + gates, update-loop worker
     manual socket + installer runner *)
  let module Worker =
    Codex_appserver.Codex_appserver_daemon_update_loop_worker
  in
  check "restart decision forced refresh table"
    (Daemon_driver.restart_decision Daemon_driver.Always None None
     = `Restart
     && Daemon_driver.restart_decision Daemon_driver.Always
          (Some "1") (Some "1")
        = `Restart
     && Daemon_driver.restart_decision
          Daemon_driver.If_version_changed None None
        = `Not_ready
     && Daemon_driver.restart_decision
          Daemon_driver.If_version_changed (Some "1") (Some "1")
        = `Already_current
     && Daemon_driver.restart_decision
          Daemon_driver.If_version_changed (Some "1") None
        = `Restart);
  check "timeline items missing thread unsupported gates"
    (let missing = "01900000-0000-7000-8000-000000000001" in
     let e1 =
       error13 30
         (Printf.sprintf
            {|{"id":30,"method":"thread/timeline/list","params":{"threadId":"%s"}}|}
            missing)
     in
     let e2 =
       error13 31
         (Printf.sprintf
            {|{"id":31,"method":"thread/items/list","params":{"threadId":"%s"}}|}
            missing)
     in
     let e3 =
       error13 32
         (Printf.sprintf
            {|{"id":32,"method":"thread/items/list","params":{"threadId":"%s","cursor":{"type":"item","itemId":"x"}}}|}
            tid13)
     in
     J.find "code" e1 = Some (J.Number "-32601")
     && J.string_field "message" e1
        = Some "thread/timeline/list is not supported yet"
     && J.find "code" e2 = Some (J.Number "-32601")
     && J.string_field "message" e2
        = Some "thread/items/list is not supported yet"
     && J.find "code" e3 = Some (J.Number "-32602")
     && J.string_field "message" e3
        = Some "turnId is required when cursor is an item anchor");
  check "timeline newest first cursor page turnCompleted"
    (let store14 = Store.create () in
     let thread14 =
       Store.create_thread store14 ~model:(Some "m")
         ~model_provider:"openai" ~cwd:"/tmp" ~ephemeral:false ()
     in
     let add_turn items =
       let turn = Store.start_turn store14 thread14 (J.Array []) in
       turn.Store.items <-
         List.map
           (fun item_id ->
             J.Object
               [
                 ("type", J.String "agentMessage");
                 ("id", J.String item_id);
                 ("text", J.String item_id);
               ])
           items;
       Store.finish_turn thread14 turn Store.Completed;
       turn
     in
     ignore (add_turn [ "i1"; "i2" ]);
     ignore (add_turn [ "i3" ]);
     ignore
       (Store.persist_thread ~codex_home:home13
          ~cli_version:"0.0.0-p0" ~originator:"selftest" thread14);
     match
       Store.timeline_page thread14 ~cursor:None ~limit:(Some 2)
     with
     | Error _ -> false
     | Ok (page1, cursor) -> (
         let types entries =
           List.filter_map (fun e -> J.string_field "type" e) entries
         in
         let positions entries =
           List.filter_map
             (fun e ->
               match J.find "position" e with
               | Some v -> J.as_int v
               | None -> None)
             entries
         in
         match cursor with
         | None -> false
         | Some cursor -> (
             match
               Store.timeline_page thread14 ~cursor:(Some cursor)
                 ~limit:(Some 50)
             with
             | Error _ -> false
             | Ok (page2, next) ->
                 List.length page1 = 2
                 && next = None
                 && positions page1
                    = List.sort (fun a b -> compare b a)
                        (positions page1)
                 && List.mem "turnCompleted" (types (page1 @ page2))
                 && List.mem "turnStarted" (types (page1 @ page2))
                 && (match (positions page1, positions page2) with
                    | _ :: last :: _, first :: _ -> first < last
                    | _ -> false)
                 && Store.timeline_page thread14
                      ~cursor:(Some "bogus") ~limit:None
                    = Error "invalid thread timeline cursor")));
  check "items list pagination anchor and desc"
    (let store14 = Store.create () in
     let thread14 =
       Store.create_thread store14 ~model:(Some "m")
         ~model_provider:"openai" ~cwd:"/tmp" ~ephemeral:false ()
     in
     let turn = Store.start_turn store14 thread14 (J.Array []) in
     turn.Store.items <-
       List.map
         (fun item_id ->
           J.Object
             [
               ("type", J.String "agentMessage");
               ("id", J.String item_id);
               ("text", J.String item_id);
             ])
         [ "a"; "b"; "c" ];
     Store.finish_turn thread14 turn Store.Completed;
     let ids page =
       List.filter_map
         (fun (_, item) -> J.string_field "id" item)
         page
     in
     match
       Store.items_page thread14 ~turn_id:None ~cursor:None
         ~limit:(Some 1) ~sort_direction:None
     with
     | Error _ -> false
     | Ok (page1, Some cursor, _) -> (
         match
           Store.items_page thread14 ~turn_id:None
             ~cursor:(Some (`Opaque cursor)) ~limit:(Some 50)
             ~sort_direction:None
         with
         | Error _ -> false
         | Ok (page2, None, _) -> (
             match
               Store.items_page thread14 ~turn_id:(Some turn.Store.id)
                 ~cursor:(Some (`Anchor "b")) ~limit:None
                 ~sort_direction:(Some "desc")
             with
             | Error _ -> false
             | Ok (anchored, _, _) ->
                 ids page1 = [ "a" ]
                 && ids page2 = [ "b"; "c" ]
                 && ids anchored = [ "a" ])
             | Ok _ -> false)
     | Ok _ -> false);
  check "update loop worker manual socket unsupported sigterm"
    (let home14 = Filename.concat test_home "round14-worker" in
     (try Unix.mkdir home14 0o700 with Unix.Unix_error _ -> ());
     match Unix.fork () with
     | 0 ->
         let outcome =
           Worker.run_pid_update_loop ~codex_home:home14
             ~cli_version:"0.0.0-p0" ~restore_release:None
             {
               Worker.http_get =
                 (fun _ -> Error "no network in selftest");
             }
         in
         exit outcome.Daemon_driver.exit_code
     | pid ->
         let socket =
           Codex_appserver.Codex_appserver_daemon_pid_backend
           .manual_update_socket_path ~codex_home:home14
         in
         let connect () =
           let fd = Unix.socket Unix.PF_UNIX Unix.SOCK_STREAM 0 in
           match Codex_appserver.Codex_transport.connect_unix fd socket with
           | Ok () -> Some fd
           | Error _ ->
               Unix.close fd;
               None
         in
         let deadline = Unix.gettimeofday () +. 10.0 in
         let rec wait_connect () =
           match connect () with
           | Some fd -> Some fd
           | None ->
               if Unix.gettimeofday () >= deadline then None
               else begin
                 Unix.sleepf 0.05;
                 wait_connect ()
               end
         in
         let exchange frame =
           match wait_connect () with
           | None -> ""
           | Some fd ->
               ignore
                 (Unix.write_substring fd frame 0
                    (String.length frame));
               Unix.setsockopt_float fd Unix.SO_RCVTIMEO 5.0;
               let buffer = Buffer.create 1024 in
               let chunk = Bytes.create 1024 in
               (try
                  let rec read_all () =
                    match Unix.read fd chunk 0 1024 with
                    | 0 -> ()
                    | read ->
                        Buffer.add_subbytes buffer chunk 0 read;
                        read_all ()
                  in
                  read_all ()
                with Unix.Unix_error _ -> ());
               Unix.close fd;
               Buffer.contents buffer
         in
         (* check? frame: accepted, no response body *)
         let check_response = exchange "check?\n" in
         let update_response = exchange "update\n" in
         Unix.kill pid Sys.sigterm;
         let _, status = Unix.waitpid [] pid in
         check_response = ""
         && contains10
              "{\"Ok\":{\"status\":\"unsupported\""
              update_response
         && status = Unix.WEXITED 0);
  check "installer script env tail and exit status"
    (match
       Worker.run_installer_script
         "echo \"guard=$CODEX_INSTALL_IF_LATEST \
          daemon=$CODEX_INSTALL_DAEMON_ONLY from=$CODEX_UPDATE_FROM_RELEASE\" \
          >&2; exit 3\n"
         ~mode:(`Update "1.2.3-x")
         ~package_root:
           (Filename.concat test_home
              "packages/app-server-daemon")
     with
    | Error message ->
        contains10 "guard=1 daemon=1 from=1.2.3-x" message
        && contains10 "exit status: 3" message
    | Ok _ -> false);

  (* differential fix round 16: read includeTurns persist
     state flip + stored model (entry 656) *)
  check "read includeTurns persist flips resume stored model null"
    (let started =
       result13 900 {|{"id":900,"method":"thread/start","params":{}}|}
     in
     let tid =
       match J.find "thread" started with
       | Some thread ->
           Option.value (J.string_field "id" thread) ~default:""
       | None -> ""
     in
     let ask id fmt =
       feed session13 (Printf.sprintf fmt tid)
       |> List.map parse_exn
       |> fun lines ->
       ( List.find_opt
           (fun m -> J.find "id" m = Some (J.Number (string_of_int id)))
           lines
         |> Option.value ~default:J.Null,
         List.filter_map (fun m -> J.string_field "method" m) lines )
     in
     let err_code msg =
       match J.find "error" msg with
       | Some e -> J.find "code" e
       | None -> None
     in
     let thread_model msg =
       match J.find "result" msg with
       | Some result -> (
           match J.find "thread" result with
           | Some thread -> J.find "model" thread
           | None -> None)
       | None -> None
     in
     let e1, _ =
       ask 901
         {|{"id":901,"method":"thread/read","params":{"threadId":"%s","includeTurns":true}}|}
     in
     let e2, notes2 =
       ask 902
         {|{"id":902,"method":"thread/resume","params":{"threadId":"%s","excludeTurns":true}}|}
     in
     let e3, notes3 =
       ask 903
         {|{"id":903,"method":"thread/resume","params":{"threadId":"%s"}}|}
     in
     let _archived, _ =
       ask 904
         {|{"id":904,"method":"thread/archive","params":{"threadId":"%s"}}|}
     in
     let read_archived, _ =
       ask 905
         {|{"id":905,"method":"thread/read","params":{"threadId":"%s"}}|}
     in
     let unarchived, _ =
       ask 906
         {|{"id":906,"method":"thread/unarchive","params":{"threadId":"%s"}}|}
     in
     let resumed, _ =
       ask 907
         {|{"id":907,"method":"thread/resume","params":{"threadId":"%s","excludeTurns":true}}|}
     in
     err_code e1 = Some (J.Number "-32601")
     && err_code e2 = Some (J.Number "-32601")
     && not (List.mem "deprecationNotice" notes2)
     && err_code e3 = Some (J.Number "-32601")
     && List.mem "deprecationNotice" notes3
     && thread_model read_archived = Some J.Null
     && thread_model unarchived = Some J.Null
     && (match thread_model resumed with
        | Some (J.String _) -> true
        | _ -> false));

  (* upstream unit-test surface, semantic pins (fix round 16
     redirect; see UNIT-TEST-SCAN.md).  Each check mirrors the
     assertion semantics of the named upstream test, not its
     harness. *)
  check
    "upstream initialize rejects invalid client name and retries"
    (let session_u = S.create_session test_config in
     let bad =
       feed session_u
         "{\"id\":1,\"method\":\"initialize\",\"params\":{\"clientInfo\":{\"name\":\"bad\\rname\",\"title\":\"Bad Client\",\"version\":\"0.1.0\"}}}"
       |> List.map parse_exn
     in
     let err =
       List.find_map (fun m -> J.find "error" m) bad
       |> Option.value ~default:J.Null
     in
     let retry =
       feed session_u
         {|{"id":2,"method":"initialize","params":{"clientInfo":{"name":"selftest","version":"0.1"}}}|}
       |> List.map parse_exn
     in
     J.find "code" err = Some (J.Number "-32600")
     && J.string_field "message" err
        = Some
            "Invalid clientInfo.name: 'bad\rname'. Must be a \
             valid HTTP header value."
     && List.exists (fun m -> J.find "result" m <> None) retry);
  check "upstream initialize opt-out filters thread started"
    (let session_u = S.create_session test_config in
     ignore
       (feed session_u
          {|{"id":1,"method":"initialize","params":{"clientInfo":{"name":"codex_vscode","version":"0.1.0"},"capabilities":{"experimentalApi":true,"optOutNotificationMethods":["thread/started"]}}}|});
     ignore (feed session_u {|{"method":"initialized"}|});
     let duplicate =
       feed session_u
         {|{"id":2,"method":"initialize","params":{"clientInfo":{"name":"other","version":"1"}}}|}
       |> List.map parse_exn
     in
     let started =
       feed session_u
         {|{"id":3,"method":"thread/start","params":{}}|}
       |> List.map parse_exn
     in
     List.exists
       (fun m ->
         match J.find "error" m with
         | Some e ->
             J.string_field "message" e
             = Some "Already initialized"
         | None -> false)
       duplicate
     && List.exists (fun m -> J.find "result" m <> None) started
     && not
          (List.exists
             (fun m ->
               J.string_field "method" m = Some "thread/started")
             started));
  check "upstream legacy read includeTurns unmaterialized wording"
    (let started =
       result13 910
         {|{"id":910,"method":"thread/start","params":{"historyMode":"legacy"}}|}
     in
     let tid =
       match J.find "thread" started with
       | Some thread ->
           Option.value (J.string_field "id" thread) ~default:""
       | None -> ""
     in
     let err =
       error13 911
         (Printf.sprintf
            {|{"id":911,"method":"thread/read","params":{"threadId":"%s","includeTurns":true}}|}
            tid)
     in
     let resume_err =
       error13 912
         (Printf.sprintf
            {|{"id":912,"method":"thread/resume","params":{"threadId":"%s"}}|}
            tid)
     in
     J.find "code" err = Some (J.Number "-32600")
     && J.string_field "message" err
        = Some
            (Printf.sprintf
               "thread %s is not materialized yet; includeTurns \
                is unavailable before first user message"
               tid)
     && J.string_field "message" resume_err
        = Some
            (Printf.sprintf "no rollout found for thread id %s"
               tid));
  check "upstream environment request validation start and turn"
    (let unknown =
       error13 920
         {|{"id":920,"method":"thread/start","params":{"environments":[{"environmentId":"missing","cwd":"/tmp"}]}}|}
     in
     let relative =
       error13 921
         {|{"id":921,"method":"thread/start","params":{"environments":[{"environmentId":"local","cwd":"relative"}]}}|}
     in
     let oversized =
       error13 922
         (Printf.sprintf
            {|{"id":922,"method":"thread/start","params":{"environments":[{"environmentId":"local","cwd":"/%s"}]}}|}
            (String.make 9000 'a'))
     in
     let duplicate =
       error13 923
         {|{"id":923,"method":"thread/start","params":{"environments":[{"environmentId":"local","cwd":"/tmp"},{"environmentId":"local","cwd":"/tmp"}]}}|}
     in
     let turn_err =
       error13 924
         (Printf.sprintf
            {|{"id":924,"method":"turn/start","params":{"threadId":"%s","input":[{"type":"text","text":"hi"}],"environments":[{"environmentId":"missing","cwd":"/tmp"}]}}|}
            tid13)
     in
     J.string_field "message" unknown
     = Some "unknown turn environment id `missing`"
     && J.string_field "message" relative
        = Some
            "invalid cwd for environment `local`: path \
             `relative` does not use absolute POSIX or Windows \
             path syntax"
     && J.string_field "message" oversized
        = Some
            "turn environment working directory exceeds the \
             maximum size"
     && J.string_field "message" duplicate
        = Some "duplicate turn environment id `local`"
     && J.string_field "message" turn_err
        = Some "unknown turn environment id `missing`");
  check "upstream thread list limit clamp and cursor anchor page"
    (let mk id objective =
       let started =
         result13 id
           (Printf.sprintf
              {|{"id":%d,"method":"thread/start","params":{}}|} id)
       in
       let tid =
         match J.find "thread" started with
         | Some thread ->
             Option.value (J.string_field "id" thread)
               ~default:""
         | None -> ""
       in
       ignore
         (result13 (id + 100)
            (Printf.sprintf
               {|{"id":%d,"method":"thread/goal/set","params":{"threadId":"%s","objective":"%s"}}|}
               (id + 100) tid objective));
       tid
     in
     let _a = mk 930 "listpin-alpha" in
     let _b = mk 931 "listpin-beta" in
     let _c = mk 932 "listpin-gamma" in
     let page1 =
       result13 940
         {|{"id":940,"method":"thread/list","params":{"limit":2,"searchTerm":"listpin-"}}|}
     in
     let data1 =
       match J.find "data" page1 with
       | Some (J.Array rows) -> rows
       | _ -> []
     in
     let cursor = J.string_field "nextCursor" page1 in
     let page2 =
       result13 941
         (Printf.sprintf
            {|{"id":941,"method":"thread/list","params":{"limit":2,"searchTerm":"listpin-","cursor":"%s"}}|}
            (Option.value cursor ~default:""))
     in
     let data2 =
       match J.find "data" page2 with
       | Some (J.Array rows) -> rows
       | _ -> []
     in
     let ids rows =
       List.filter_map (fun r -> J.string_field "id" r) rows
     in
     let clamped =
       result13 942
         {|{"id":942,"method":"thread/list","params":{"limit":0,"searchTerm":"listpin-"}}|}
     in
     let clamped_data =
       match J.find "data" clamped with
       | Some (J.Array rows) -> rows
       | _ -> []
     in
     List.length data1 = 2
     && cursor <> None
     && List.length data2 = 1
     && List.for_all
          (fun id -> not (List.mem id (ids data1)))
          (ids data2)
     && J.find "nextCursor" page2 = Some J.Null
     && List.length clamped_data = 1);
  check "upstream steer interrupt queue fork goal gates"
    (let started =
       result13 950
         {|{"id":950,"method":"thread/start","params":{"ephemeral":true}}|}
     in
     let tid =
       match J.find "thread" started with
       | Some thread ->
           Option.value (J.string_field "id" thread) ~default:""
       | None -> ""
     in
     let steer_err =
       error13 951
         (Printf.sprintf
            {|{"id":951,"method":"turn/steer","params":{"threadId":"%s","expectedTurnId":"turn-does-not-exist","input":[{"type":"text","text":"steer"}]}}|}
            tid)
     in
     let interrupt_err =
       error13 952
         (Printf.sprintf
            {|{"id":952,"method":"turn/interrupt","params":{"threadId":"%s","turnId":"turn-does-not-exist"}}|}
            tid)
     in
     let goal_err =
       error13 953
         (Printf.sprintf
            {|{"id":953,"method":"thread/goal/get","params":{"threadId":"%s"}}|}
            tid)
     in
     let fresh =
       result13 955
         {|{"id":955,"method":"thread/start","params":{}}|}
     in
     let fresh_tid =
       match J.find "thread" fresh with
       | Some thread ->
           Option.value (J.string_field "id" thread) ~default:""
       | None -> ""
     in
     let fork_err =
       error13 954
         (Printf.sprintf
            {|{"id":954,"method":"thread/fork","params":{"threadId":"%s"}}|}
            fresh_tid)
     in
     J.find "code" steer_err = Some (J.Number "-32600")
     && J.find "code" interrupt_err = Some (J.Number "-32600")
     && (match J.string_field "message" goal_err with
        | Some message ->
            String.length message >= 38
            && String.sub message 0 38
               = "ephemeral thread does not support goal"
        | None -> false)
     && (match J.string_field "message" fork_err with
        | Some message ->
            String.length message >= 21
            && String.sub message 0 21 = "no rollout found for "
        | None -> false));
  check "upstream dynamic tools validation rejects reserved dup"
    (let duplicate =
       error13 960
         {|{"id":960,"method":"thread/start","params":{"dynamicTools":[{"type":"namespace","name":"codex_app","description":"t","tools":[{"type":"function","name":"my_tool","description":"t","inputSchema":{"type":"object","properties":{}}},{"type":"function","name":"my_tool","description":"t","inputSchema":{"type":"object","properties":{}}}]}]}}|}
     in
     let reserved =
       error13 961
         {|{"id":961,"method":"thread/start","params":{"dynamicTools":[{"type":"function","name":"mcp__x","description":"t","inputSchema":{"type":"object","properties":{}}}]}}|}
     in
     let namespace =
       error13 962
         {|{"id":962,"method":"thread/start","params":{"dynamicTools":[{"type":"namespace","name":"functions","description":"t","tools":[{"type":"function","name":"f","description":"t","inputSchema":{"type":"object","properties":{}}}]}]}}|}
     in
     let schema =
       error13 963
         {|{"id":963,"method":"thread/start","params":{"dynamicTools":[{"type":"function","name":"my_tool","description":"t","inputSchema":{"type":"null"}}]}}|}
     in
     J.string_field "message" duplicate
     = Some "duplicate dynamic tool name in namespace codex_app: my_tool"
     && J.string_field "message" reserved
        = Some "dynamic tool name is reserved: mcp__x"
     && J.string_field "message" namespace
        = Some
            "dynamic tool namespace collides with a reserved \
             Responses API namespace: functions"
     && J.string_field "message" schema
        = Some
            "dynamic tool input schema is not supported for \
             my_tool: tool input schema must not be a singleton \
             null type");
  check "upstream queue requires experimental handshake"
    (let session_u = S.create_session test_config in
     ignore
       (feed session_u
          {|{"id":1,"method":"initialize","params":{"clientInfo":{"name":"queue-experimental-gate","version":"0.1.0"},"capabilities":{}}}|});
     ignore (feed session_u {|{"method":"initialized"}|});
     let started =
       feed session_u
         {|{"id":2,"method":"thread/start","params":{}}|}
       |> List.map parse_exn
       |> List.find_map (fun m -> J.find "result" m)
       |> Option.value ~default:J.Null
     in
     let tid =
       match J.find "thread" started with
       | Some thread ->
           Option.value (J.string_field "id" thread) ~default:""
       | None -> ""
     in
     let lines =
       feed session_u
         (Printf.sprintf
            {|{"id":3,"method":"thread/queue/list","params":{"threadId":"%s"}}|}
            tid)
       |> List.map parse_exn
     in
     List.exists
       (fun m ->
         match J.find "error" m with
         | Some e -> (
             match J.string_field "message" e with
             | Some message ->
                 let needle = "experimental" in
                 let rec contains i =
                   i + String.length needle
                   <= String.length message
                   && (String.sub message i
                         (String.length needle)
                       = needle
                      || contains (i + 1))
                 in
                 contains 0
             | None -> false)
         | None -> false)
       lines);
  (* deepening round: 38 small modules behavioral 1:1 *)
  (let module C =
     Codex_appserver.Codex_appserver_core_small_module_semantics
   in
   let module P =
     Codex_appserver.Codex_appserver_protocol_small_module_semantics
   in
   check_eq "deepening modules transcribed" "38"
     (string_of_int
        (List.length C.transcribed_modules
        + List.length P.transcribed_modules));
   check_eq "deepening upstream lines transcribed" "4244"
     (string_of_int
        (List.fold_left (fun a (_, n) -> a + n) 0 C.transcribed_modules
        + List.fold_left (fun a (_, n) -> a + n) 0 P.transcribed_modules));
   check "auth_mode identity + rejection"
     (C.auth_mode_to_api "bedrockAccessKeys" = Some "bedrockAccessKeys"
     && C.auth_mode_to_api "oauth" = None);
   check "server_draining_error shape"
     (J.string_field "message" (C.server_draining_error ())
      = Some "Server is draining; retry after reconnecting"
     && C.is_turn_transition_server_request_error
          (J.Object
             [
               ( "data",
                 J.Object [ ("reason", J.String "turnTransition") ] );
             ]));
   check "filters post-filter + subagent match"
     (C.compute_source_filters (Some [ "subAgentReview" ])
      = ([], Some [ "subAgentReview" ])
     && C.compute_source_filters None
        = (C.interactive_session_sources, None)
     && C.source_kind_matches "subAgent:review" [ "subAgentReview" ]
     && not (C.source_kind_matches "subAgent:review" [ "subAgentThreadSpawn" ]));
   check "connector install url slug"
     (C.connector_install_url ~base_url:"https://chatgpt.com/backend-api/"
        "Google Calendar" "calendar"
      = "https://chatgpt.com/apps/google-calendar/calendar"
     && C.connector_name_slug "!!!" = "app");
   check "dynamic tool remote image fallback"
     (match
        C.dynamic_tool_on_call_response
          (`Ok
             (J.Object
                [
                  ( "contentItems",
                    J.Array
                      [
                        J.Object
                          [
                            ("type", J.String "inputImage");
                            ("imageUrl", J.String "https://x/y.png");
                          ];
                      ] );
                ]))
      with
      | C.Submit v ->
          J.bool_field "success" v = Some false
      | C.Submit_nothing -> false);
   check "turn admission pause/admit/drain"
     (let a = C.turn_admission_new () in
      C.turn_admission_admit a = Ok ()
      && (match C.turn_admission_pause a with Error _ -> true | Ok () -> false)
      && (match C.turn_admission_admit a with Error _ -> true | Ok () -> false)
      &&
      (C.turn_admission_drop_permit a;
       C.turn_admission_drop_pause a;
       a.C.resumed_notifications = 1
       && C.turn_admission_admit a = Ok ()
       &&
       (C.turn_admission_begin_drain a;
        match C.turn_admission_admit a with
        | Error e ->
            J.string_field "message" e
            = Some "Server is draining; retry after reconnecting"
        | Ok () -> false)));
   check "rpc gate close drops, inflight finishes"
     (let g = C.connection_rpc_gate_new () in
      C.connection_rpc_gate_try_run g = Some 1
      &&
      (C.connection_rpc_gate_close g;
       C.connection_rpc_gate_try_run g = None
       && not (C.connection_rpc_gate_shutdown_complete g)
       &&
       (C.connection_rpc_gate_finish g;
        C.connection_rpc_gate_shutdown_complete g)));
   check "outbound broadcast gating + reserved slots"
     (let routing = C.connection_routing_new () in
      C.outbound_select routing ~audience:C.Broadcast ~notification:None
      = None
      && C.outbound_select routing ~audience:C.Targeted ~notification:None
         = Some false
      && C.outbound_reserved_slots (Some "item/mcpToolCall/progress")
         = Some 2
      && C.outbound_send_decision ~reserved_slots:(Some 2) ~capacity:2
           ~disconnect_on_full:false
         = C.Drop_reserved_full);
   check "mappers timeout saturation"
     (J.find "timeoutMs"
        (P.exec_one_off_to_command_exec_params
           (J.Object
              [
                ("command", J.Array [ J.String "ls" ]);
                ("timeoutMs", J.Number "99999999999999999999");
              ]))
      = Some (J.int 60_000));
   check "model provider error display arms"
     (P.model_provider_error_title
        (P.Model_provider_policy_conflict
           { model_provider = "a"; required_model_provider = "a" })
      = "Model provider blocked by policy"
     && String.length
          (P.model_provider_error_display
             (P.Model_provider_not_configured { model_provider = "x" }))
        > 50);
   check "pagination repeat cursor + caps"
     (let st = P.pagination_new () in
      P.pagination_begin_page ~method_:"tools/list" st = Ok None
      && P.pagination_accept_page ~method_:"tools/list" ~max_items:10 st
           [ 1; 2 ] (Some "c1")
         = Ok false
      && P.pagination_begin_page ~method_:"tools/list" st = Ok (Some "c1")
      &&
      (match
         P.pagination_accept_page ~method_:"tools/list" ~max_items:10 st
           [ 3 ] (Some "c1")
       with
       | Error msg -> msg = "tools/list returned a repeated pagination cursor"
       | Ok _ -> false));
   check "client extensions projection"
     (let selected =
        P.client_mcp_extensions
          [
            ("openai/elicitation", J.Object [ ("form", J.Bool true); ("userVerification", J.Bool true) ]);
            ("evil/ext", J.Object []);
          ]
          ~legacy_openai_form_elicitation:true
      in
      List.mem_assoc "openai/form" selected
      && not (List.mem_assoc "evil/ext" selected)
      &&
      (match List.assoc_opt "openai/elicitation" selected with
       | Some (J.Object fields) -> List.map fst fields = [ "form" ]
       | _ -> false));
   check "multi-agent v3 collapses, daybreak other defaults"
     (P.multi_agent_version_to_wire "v3" = Some "v2"
     && P.daybreak_availability_of_wire "future" = "default");
   check "stdio initialize name + watchdog once"
     (P.stdio_initialize_client_name
        (J.Object
           [
             ("method", J.String "initialize");
             ( "params",
               J.Object
                 [
                   ( "clientInfo",
                     J.Object [ ("name", J.String "probe") ] );
                 ] );
           ])
      = Some "probe"
     &&
     (let w = P.shutdown_watchdog_new () in
      P.shutdown_watchdog_arm w = `Arm_thread_exit_1_after_45s
      && P.shutdown_watchdog_arm w = `Already_armed)));

  (* deepening round 2: thread/turn/daemon/schema main paths *)
  (let module T =
     Codex_appserver.Codex_appserver_thread_processor_semantics
   in
   let module F =
     Codex_appserver.Codex_appserver_fs_unique_directory_semantics
   in
   let module S =
     Codex_appserver.Codex_appserver_protocol_shared_semantics
   in
   let module V =
     Codex_appserver.Codex_appserver_census_verdict_registry
   in
   let err_msg = function
     | Error e -> J.string_field "message" e
     | Ok _ -> None
   in
   check_eq "deepening2 modules transcribed" "20"
     (string_of_int
        (List.length T.transcribed_modules
        + List.length F.transcribed_modules
        + List.length S.transcribed_modules));
   check_eq "deepening2 upstream lines transcribed" "2797"
     (string_of_int
        (List.fold_left (fun a (_, n) -> a + n) 0 T.transcribed_modules
        + List.fold_left (fun a (_, n) -> a + n) 0 F.transcribed_modules
        + List.fold_left (fun a (_, n) -> a + n) 0 S.transcribed_modules));
   check "rollout compress local gate"
     (match
        T.rollout_compress ~is_local_thread_store:false ~codex_home:"/h"
      with
      | T.Rollout_compress_unsupported e ->
          J.string_field "message" e
          = Some "rollout/compress is not supported yet"
      | T.Spawn_compression_worker _ -> false)
   ;
   check "thread memory summary gating"
     (T.thread_memory_read_summary ~memory_tool_enabled:true
        ~use_memories:true ~file_contents:(Some "  \n")
      = None
     && T.thread_memory_read_summary ~memory_tool_enabled:false
          ~use_memories:true ~file_contents:(Some "x")
        = None
     && T.thread_memory_summary_path ~codex_home:"/h" ~version:"v2"
        = Some "/h/memories_v2/memory_summary.md");
   check "workspace switch refuses while threads remain"
     (let notifications, result =
        T.workspace_switch_unload
          {
            T.completed = [ "a"; "b" ];
            submit_failed = [];
            timed_out = [ "c" ];
            still_listed = [];
          }
      in
      List.length notifications = 2
      && err_msg result
         = Some "Some threads are still running; retry the workspace switch");
   check "git diff error wording"
     (err_msg (T.git_diff_to_remote ~cwd:"/repo" None)
      = Some "failed to compute git diff to remote for cwd: \"/repo\"");
   check "direct input v2 subagent gate"
     (not
        (T.can_accept_direct_input ~multi_agent_version:(Some "v3")
           ~session_source:"subAgent:threadSpawn")
     && T.can_accept_direct_input ~multi_agent_version:(Some "v1")
          ~session_source:"subAgent:threadSpawn"
     && T.can_accept_direct_input ~multi_agent_version:(Some "v2")
          ~session_source:"subAgent:review");
   check "memory status readiness and range"
     (let valid_summary =
        "v1\n## User Profile\n## User preferences\n## General Tips\n\
         ## What's in Memory\n"
      in
      T.is_valid_v2_summary valid_summary
      && (match
            T.memory_status
              {
                T.min_consolidated_threads = Some 0;
                state_db_available = true;
                v2_store_error = None;
                consolidated_count = Ok 99;
                summary = Some valid_summary;
                has_v1_workspace = Ok true;
              }
          with
          | Error e ->
              J.string_field "message" e
              = Some "minConsolidatedThreads must be between 1 and 4096"
          | Ok _ -> false)
      && (match
            T.memory_status
              {
                T.min_consolidated_threads = None;
                state_db_available = true;
                v2_store_error = None;
                consolidated_count = Ok 0;
                summary = None;
                has_v1_workspace = Ok false;
              }
          with
          | Ok v -> J.bool_field "v2Ready" v = Some true
          | Error _ -> false));
   check "resume permit sharing rules"
     (T.resume_permit_shared ~force_exclusive:false ~has_history:false
        ~has_path:false ~requested_id:"id-1" ~canonical_id:(Some "id-1")
     && not
          (T.resume_permit_shared ~force_exclusive:false ~has_history:true
             ~has_path:false ~requested_id:"id-1"
             ~canonical_id:(Some "id-1"))
     && not
          (T.source_kind_can_share ~session_source:"unknown"
             ~parent_thread_id:None)
     && T.source_can_share ~attached_to_thread_id:None
          ~session_source:"cli" ~parent_thread_id:None);
   check "environment headers and unknown id"
     (let _, _, headers, skills =
        T.environment_add_options ~exec_server_url:"wss://x"
          ~connect_timeout_ms:(Some 5) ~auth_bearer_token:(Some "tok")
          ~websocket_request_id:(Some "req") ~skills_required:None
      in
      headers
      = [ ("Authorization", "Bearer tok"); ("X-Request-ID", "req") ]
      && skills = []
      && err_msg
           (T.environment_info ~environment_id:"e1" ~known:false
              ~probe:(Ok ("sh", "/bin/sh", "/")))
         = Some "unknown environment id `e1`"
      && J.string_field "status"
           (T.environment_status ~environment_id:"e1" ~observed:None)
         = Some "unknown");
   check "thread spawn metadata merge"
     (let spawn =
        {
          T.parent_thread_id = "p";
          depth = 1;
          agent_path = None;
          agent_nickname = Some "old";
          agent_role = None;
        }
      in
      match
        T.with_thread_spawn_agent_metadata ~source:(Some spawn)
          ~agent_nickname:None ~agent_role:(Some "worker")
      with
      | Some merged ->
          merged.T.agent_nickname = Some "old"
          && merged.T.agent_role = Some "worker"
      | None -> false);
   check "thread enrichment status table"
     ((T.enrich_loaded_thread ~watched_status:(Some "notLoaded")
         ~is_thread_spawn:true ~agent_status:"running"
         ~current_status:"idle")
        .T.apply_view_settings
      = false
     && (T.enrich_loaded_thread ~watched_status:None
           ~is_thread_spawn:true ~agent_status:"errored"
           ~current_status:"idle")
          .T.status
        = "systemError"
     && (T.enrich_loaded_thread ~watched_status:(Some "active")
           ~is_thread_spawn:true ~agent_status:"completed"
           ~current_status:"idle")
          .T.status
        = "active"
     && (T.enrich_loaded_thread ~watched_status:None
           ~is_thread_spawn:true ~agent_status:"shutdown"
           ~current_status:"idle")
          .T.set_can_accept_direct_input
        = false);
   check "thread list probe order upgrade"
     (let state = T.thread_list_state_new () in
      match
        ( T.thread_list_acquire_shared state,
          T.thread_list_acquire_shared state )
      with
      | Some first, Some second ->
          T.thread_list_acquire_exclusive state = None
          && (match T.thread_list_upgrade state second with
              | Error _ -> true
              | Ok _ -> false)
          && (T.thread_list_release state 2;
              match T.thread_list_upgrade state first with
              | Ok permits ->
                  permits = 1024
                  && (T.thread_list_release state permits;
                      T.thread_list_upgrade_ready state second)
              | Error _ -> false)
      | _ -> false);
   check "fuzzy search cancellation and sessions"
     (let processor = T.search_processor_new () in
      let first =
        T.fuzzy_search_begin processor
          ~cancellation_token:(Some "tok")
      in
      let second =
        T.fuzzy_search_begin processor
          ~cancellation_token:(Some "tok")
      in
      List.mem first processor.T.cancelled
      && (T.fuzzy_search_finish processor
            ~cancellation_token:(Some "tok") ~generation:first;
          List.assoc_opt "tok" processor.T.pending = Some second)
      && err_msg (T.fuzzy_session_update processor ~session_id:"s1")
         = Some "fuzzy file search session not found: s1"
      && (match
            T.fuzzy_session_start processor ~session_id:"s1"
              ~start_result:(Ok ())
          with
          | Ok _ ->
              ignore (T.fuzzy_session_stop processor ~session_id:"s1");
              err_msg (T.fuzzy_session_update processor ~session_id:"s1")
              = Some "fuzzy file search session not found: s1"
          | Error _ -> false));
   check "persisted resume settings reconstruction"
     (let snapshot policy reviewer profile =
        {
          T.approval_policy = policy;
          approvals_reviewer = reviewer;
          requested_approvals_reviewer = None;
          active_permission_profile = None;
          permission_profile = profile;
        }
      in
      let owned =
        T.Settings_applied
          { owner = Some "me"; settings = snapshot "never" "user" "workspaceWrite" }
      in
      let legacy =
        T.Settings_applied
          { owner = None; settings = snapshot "onRequest" "autoReview" "readOnly" }
      in
      let foreign =
        T.Settings_applied
          { owner = Some "other"; settings = snapshot "untrusted" "user" "dangerFullAccess" }
      in
      (match
         T.persisted_resume_settings_from_history [ owned; legacy ]
           ~thread_id:"me"
       with
       | Some s -> s.T.prs_approval_policy = "onRequest"
       | None -> false)
      && (match
            T.persisted_resume_settings_from_history
              [ owned; foreign; legacy ] ~thread_id:"me"
          with
          | Some s -> s.T.prs_approval_policy = "never"
          | None -> false)
      && (match
            T.persisted_resume_settings_from_history [ legacy ]
              ~thread_id:"me"
          with
          | Some s ->
              s.T.prs_unnamed_permission_profile = Some "readOnly"
          | None -> false)
      && (match
            T.persisted_resume_settings_from_history
              [
                T.Settings_applied
                  {
                    owner = None;
                    settings = snapshot "never" "user" "dangerFullAccess";
                  };
              ]
              ~thread_id:"me"
          with
          | Some s -> s.T.prs_unnamed_permission_profile = None
          | None -> false));
   check "read state eligibility and attention"
     (T.read_state_eligible ~ephemeral:false ~session_source:"cli"
        ~thread_source:(Some "feature:agent_created_thread")
     && not
          (T.read_state_eligible ~ephemeral:false
             ~session_source:"subAgent:threadSpawn" ~thread_source:None)
     && T.read_state_attention_visible ~event:T.Turn_complete
          ~has_error:false
          ~final_text:(Some "done <decision>DONT_NOTIFY</decision>")
          ~goal_status:`Other
        = None
     && T.read_state_attention_visible ~event:T.Turn_complete
          ~has_error:true ~final_text:None ~goal_status:`Other
        = Some true
     && (match
           T.read_state_update_result
             (T.Conflict
                (T.read_state_to_api ~first_unread_turn:(Some "")
                   ~revision:"r2"))
         with
         | Error e -> (
             match J.find "data" e with
             | Some data ->
                 J.string_field "reason" data = Some "readStateConflict"
             | None -> false)
         | Ok _ -> false));
   check "token usage replay attribution"
     (let history =
        [
          T.User_message;
          T.Agent_message;
          T.Token_count;
          T.User_message;
        ]
      in
      let turns =
        [ { T.turn_id = "turn-1"; turn_status = "completed" } ]
      in
      T.latest_token_usage_turn_id_from_rollout history turns
      = Some "turn-1"
      && T.latest_token_usage_turn_id_from_rollout history
           [ { T.turn_id = "rebuilt-turn-id"; turn_status = "completed" } ]
         = Some "rebuilt-turn-id"
      && T.latest_token_usage_turn_id_from_rollout history [] = None
      && T.latest_token_usage_turn_id_from_rollout
           (history @ history)
           [
             { T.turn_id = "t1"; turn_status = "completed" };
             { T.turn_id = "t2"; turn_status = "completed" };
             { T.turn_id = "t3"; turn_status = "completed" };
           ]
         = Some "t3");
   check "thread section validation order"
     (T.thread_section_list_limit None = 25
     && T.thread_section_list_limit (Some 1000) = 100
     && err_msg
          (T.thread_section_update_validate ~name:"x"
             ~section_id:T.pinned_thread_section_id ~appearance:None)
        = Some "the built-in pinned section cannot be renamed"
     && err_msg
          (T.thread_section_create_validate ~name:"  " ~appearance:None)
        = Some "section name must not be empty"
     && err_msg
          (T.validate_thread_section_appearance
             ~icon:(Some (String.make 65 'i')) ~color:None)
        = Some "section appearance icon must not exceed 64 bytes");
   check "initialize decision gates"
     (let base =
        {
          T.already_initialized = false;
          client_name = "codex_chatgpt_ios_remote";
          client_version = "1.0";
          origin = "remoteControl";
          experimental_api = false;
          device_supported = false;
          explicit_gateway_oauth = false;
          required_human_approval = false;
          opt_out_notification_methods = [];
        }
      in
      (match T.initialize_decide base with
       | Ok d ->
           List.mem "mcpServer/startupStatus/updated"
             d.T.opt_out_notification_methods
           && d.T.mutates_global_identity
       | Error _ -> false)
      && (match
            T.initialize_decide
              { base with origin = "stdio"; client_name = "Codex Desktop" }
          with
          | Ok d -> d.T.opt_out_notification_methods = []
          | Error _ -> false)
      && (match
            T.initialize_decide
              {
                base with
                client_name = "codex_app_server_daemon";
                origin = "stdio";
              }
          with
          | Ok d -> not d.T.mutates_global_identity
          | Error _ -> false)
      && err_msg
           (T.initialize_decide { base with already_initialized = true })
         = Some "Already initialized");
   check "fs defaults and error mapping"
     (F.fs_create_directory_options None = (true, true)
     && F.fs_remove_options ~recursive:None ~force:(Some false)
        = (true, false, true)
     && J.string_field "message"
          (F.map_fs_error ~kind:"invalidInput" ~message:"bad")
        = Some "bad"
     && J.find "sizeBytes"
          (F.fs_metadata_response ~is_directory:true ~is_file:false
             ~is_symlink:false ~created_at_ms:None
             ~modified_at_ms:None ~size:42)
        = Some J.Null);
   check "unique directory validation and claim"
     ((match
         F.validate_unique_directory_input ~path:"/tmp/~literal"
           ~resolve_symlinks_through:None ~subdirectories:[]
       with
       | Ok ("/tmp", "~literal") -> true
       | _ -> false)
     && (match
           F.validate_unique_directory_input ~path:"relative/dir"
             ~resolve_symlinks_through:None ~subdirectories:[]
         with
         | Error (_, "expected an absolute path without parent traversal") ->
             true
         | _ -> false)
     && (match
           F.validate_unique_directory_input ~path:"/tmp/dir"
             ~resolve_symlinks_through:None
             ~subdirectories:[ "a"; "a" ]
         with
         | Error _ -> true
         | Ok _ -> false)
     && (let candidates =
           F.unique_directory_candidates ~base_name:"dir"
             ~uuids:[ "u1"; "u2"; "u3"; "u4"; "u5"; "u6" ]
         in
         List.length candidates = 105
         && List.nth candidates 100 = "dir-u1")
     && F.unique_directory_claim ~parent:"/tmp" ~base_name:"dir"
          ~uuids:[ "u1" ]
          ~attempt:(fun path ->
            if path = "/tmp/dir" || path = "/tmp/dir-2" then
              Error ("alreadyExists", "exists")
            else Ok ())
        = Ok "/tmp/dir-3"
     && not
          (F.unique_directory_children ~children:[ "a"; "b"; "c" ]
             ~attempt:(fun child -> child <> "b")));
   check "protocol shared wire shapes"
     (S.codex_error_info_of_core ~variant:"InvalidPrompt"
        ~http_status_code:None ~turn_kind:None
      = Some (J.String "other")
     && S.codex_error_info_of_core ~variant:"HttpConnectionFailed"
          ~http_status_code:(Some 503) ~turn_kind:None
        = Some
            (J.Object
               [
                 ( "httpConnectionFailed",
                   J.Object [ ("httpStatusCode", J.int 503) ] );
               ])
     && S.codex_error_info_of_core ~variant:"ActiveTurnNotSteerable"
          ~http_status_code:None ~turn_kind:(Some "Review")
        = Some
            (J.Object
               [
                 ( "activeTurnNotSteerable",
                   J.Object [ ("turnKind", J.String "review") ] );
               ])
     && S.codex_error_info_other_of_json (J.String "mystery")
        = Ok "other"
     && S.codex_error_info_other_of_json (J.int 3)
        = Error "expected an error string or object"
     && S.approvals_reviewer_of_wire "guardian_subagent"
        = Some "AutoReview"
     && S.approvals_reviewer_to_wire "AutoReview" = Some "auto_review"
     && S.ask_for_approval_of_wire
          (S.ask_for_approval_granular_to_wire ~sandbox_approval:true
             ~rules:false ~skill_approval:None
             ~request_permissions:(Some true) ~mcp_elicitations:false)
        = Some "Granular"
     && S.sandbox_mode_of_wire "workspace-write"
        = Some "WorkspaceWrite");
   check_eq "census verdicts registered" "3419"
     (string_of_int V.verdict_count);
   check "census verdict split"
     (V.consistent_count = 2225 && V.blocked_count = 1194
     && V.real_difference_count = 0);
   check "census verdict entries are census members"
     (let census =
        Codex_appserver.Codex_appserver_upstream_census.remaining_tests
      in
      List.for_all
        (fun (entry : V.verdict_entry) ->
          List.exists
            (fun (c : Codex_appserver
                        .Codex_appserver_upstream_census_types
                        .test_entry) ->
              c.file = entry.file && c.name = entry.name)
            census)
        V.entries));

  (* deepening round 3: search/attachment/goal/sample, mcp catalog/
     tool, transport/thread-data generic-note Partial modules *)
  (let module A =
     Codex_appserver.Codex_appserver_search_attachment_goal_sample_semantics
   in
   let module M =
     Codex_appserver.Codex_appserver_mcp_catalog_tool_semantics
   in
   let module W =
     Codex_appserver.Codex_appserver_transport_thread_data_semantics
   in
   let err_msg = function
     | Error e -> J.string_field "message" e
     | Ok _ -> None
   in
   check_eq "deepening3 modules transcribed" "18"
     (string_of_int
        (List.length A.transcribed_modules
        + List.length M.transcribed_modules
        + List.length W.transcribed_modules));
   check_eq "deepening3 upstream lines transcribed" "8648"
     (string_of_int
        (List.fold_left (fun a (_, n) -> a + n) 0 A.transcribed_modules
        + List.fold_left (fun a (_, n) -> a + n) 0 M.transcribed_modules
        + List.fold_left (fun a (_, n) -> a + n) 0 W.transcribed_modules));
   check "fuzzy threads, sort, stale snapshot, disconnect"
     (A.fuzzy_thread_count ~cores:64 = 12
     && A.fuzzy_thread_count ~cores:0 = 1
     && (let files =
           A.fuzzy_collect
             [
               { A.root = "/r"; path = "/r/b.txt"; match_type = "file";
                 score = 5; indices = [ 0 ] };
               { A.root = "/r"; path = "/r/a.txt"; match_type = "file";
                 score = 5; indices = [] };
               { A.root = "/r"; path = "/r/c"; match_type = "directory";
                 score = 9; indices = [] };
             ]
         in
         List.map (fun f -> J.string_field "path" f) files
         = [ Some "/r/c"; Some "/r/a.txt"; Some "/r/b.txt" ])
     && (let session = A.fuzzy_session_new () in
         A.fuzzy_session_update_query session "ab";
         A.fuzzy_session_snapshot session ~session_id:"s"
           ~snapshot_query:"a" []
         = None
         && A.fuzzy_session_snapshot session ~session_id:"s"
              ~snapshot_query:"ab" []
            <> None
         && (A.fuzzy_session_drop session;
             A.fuzzy_session_complete session ~session_id:"s" = None))
     && A.fuzzy_worker_decide ~cancel_flag:false ~disconnected:true
          ~search_result:(Ok [])
        = A.Fuzzy_empty_on_disconnect);
   check "attachment identity, caps, outcome notifications"
     (err_msg
        (A.validate_attachment_identity ~attachment_type:"  "
           ~identity_key:"k")
      = Some "attachmentType must not be empty"
     && err_msg
          (A.validate_attachment_identity ~attachment_type:"t"
             ~identity_key:(String.make 257 'k'))
        = Some "identityKey must not exceed 256 bytes"
     && err_msg (A.validate_attachment_payload_bytes (64 * 1024 + 1))
        = Some "attachment payload must not exceed 65536 bytes"
     && A.attachment_list_limit None = 25
     && A.attachment_list_limit (Some 1000) = 100
     && A.attachment_archive_filter (Some true) = "archived"
     && J.string_field "message"
          (A.unsupported_attachment_operation "thread/attachment/add")
        = Some
            "thread/attachment/add is not supported by the configured \
             thread store"
     && (let att =
           {
             A.att_id = "a1";
             att_thread_id = "t1";
             att_type = "note";
             att_identity_key = "k";
             att_payload = J.Object [];
             att_created_at = 1;
           }
         in
         let outcome, _, notification = A.attachment_add_outcome (`Created att) in
         outcome = "created" && notification <> None
         && (let outcome, _, notification =
               A.attachment_add_outcome (`Existing att)
             in
             outcome = "existing" && notification = None)
         && A.attachment_remove_notification `Not_removed = None));
   check "plugin search scope, rank, dedupe identity"
     (A.plugin_search_limit None = 16
     && A.plugin_search_limit (Some 5000) = 1000
     && A.plugin_remote_scope ~remote_enabled:false (Some "global") = None
     && A.plugin_remote_scope ~remote_enabled:false None
        = Some (Some "workspace")
     && A.plugin_remote_scope ~remote_enabled:true (Some "personal")
        = Some (Some "user")
     && A.plugin_remote_filtered ~sharing_enabled:false
          "workspace-shared-with-me"
     && A.marketplace_matches_search_scope "openai-curated" (Some "global")
     && not (A.marketplace_matches_search_scope "mine" (Some "global"))
     && A.marketplace_matches_search_scope "mine" (Some "personal")
     && not (A.marketplace_matches_search_scope "mine" (Some "workspace"))
     && A.normalize_search_text " Foo--Bar_Baz! " = "foo bar baz"
     && (let plugin =
           {
             A.plugin_id = "p@openai-curated";
             plugin_name = "foo";
             display_name = Some "Foo Bar";
             keywords = [ "baz" ];
             remote_plugin_id = None;
             share_remote_plugin_id = Some "remote-1";
             installed = true;
             local_version = None;
           }
         in
         A.plugin_search_match_rank plugin "foo bar" = Some 0
         && A.plugin_search_match_rank plugin "foo" = Some 1
         && A.plugin_search_match_rank plugin "baz" = Some 4
         && A.plugin_search_match_rank plugin "zzz" = None
         && A.plugin_local_identity ~marketplace_name:"openai-curated" plugin
            = "remote:remote-1"
         && A.plugin_matches_remote ~local_marketplace:"openai-curated"
              { plugin with share_remote_plugin_id = None }
              ~remote_marketplace:"openai-curated-remote"
              { plugin with plugin_id = "other" }));
   check "command exec validation order and decisions"
     (let base =
        {
          A.command = [ "ls" ];
          tty = false;
          has_size = false;
          output_bytes_cap = None;
          disable_output_cap = false;
          timeout_ms = None;
          disable_timeout = false;
          has_sandbox_policy = false;
          has_permission_profile = false;
        }
      in
      err_msg (A.validate_command_exec { base with command = [] })
      = Some "command must not be empty"
      && err_msg
           (A.validate_command_exec
              { base with has_sandbox_policy = true;
                has_permission_profile = true })
         = Some "`permissionProfile` cannot be combined with `sandboxPolicy`"
      && err_msg
           (A.validate_command_exec { base with has_size = true })
         = Some "command/exec size requires tty: true"
      && err_msg
           (A.validate_command_exec
              { base with disable_output_cap = true;
                output_bytes_cap = Some 1 })
         = Some
             "command/exec cannot set both outputBytesCap and \
              disableOutputCap"
      && err_msg
           (A.validate_command_exec
              { base with disable_timeout = true; timeout_ms = Some 1 })
         = Some "command/exec cannot set both timeoutMs and disableTimeout"
      && err_msg
           (A.validate_command_exec { base with timeout_ms = Some (-5) })
         = Some "command/exec timeoutMs must be non-negative, got -5"
      && (A.command_exec_decide { base with disable_output_cap = true }).A.cap
         = `No_cap
      && (A.command_exec_decide { base with disable_timeout = true })
           .A.expiration
         = `Cancellation
      && A.command_exec_env ~base:[ ("A", "1"); ("B", "2") ]
           ~overrides:[ ("A", None); ("C", Some "3"); ("SECRET", Some "x") ]
           ~is_non_inheritable:(fun n -> n = "SECRET")
         = [ ("C", "3"); ("B", "2") ]
      && err_msg (A.require_local_environment ~configured:false)
         = Some "local environment is not configured");
   check "goal and sample gates"
     (err_msg (A.goal_feature_gate ~enabled:false)
      = Some "goals feature is disabled"
     && A.goal_resulting_status ~requested:None ~existing:None = "active"
     && A.goal_needs_provider_check ~resulting_status:"active"
          ~thread_loaded:true
     && not
          (A.goal_needs_provider_check ~resulting_status:"paused"
             ~thread_loaded:true)
     && A.goal_pending_resume ~goals_enabled:true ~thread_has_db:false
          ~processor_has_db:true
        = (true, `Processor)
     && err_msg
          (A.sample_validate_request ~expected_turn_id:" " ~prompt:"x")
        = Some "thread/sample requires a nonblank expectedTurnId and prompt"
     && err_msg
          (A.sample_source_gate ~allow_in_progress_turn:false ~running:true
             ~ephemeral:false ~non_root_agent:false)
        = Some "sample source must be idle"
     && err_msg
          (A.sample_latest_turn_admission ~allow_in_progress_turn:false
             ~latest_is_expected:true ~latest_in_progress:true)
        = Some "sample source turn must be the latest finished turn"
     && A.sample_latest_turn_admission ~allow_in_progress_turn:true
          ~latest_is_expected:true ~latest_in_progress:true
        = Ok true
     && err_msg (A.sample_output_append ~current_bytes:65536 ~part_bytes:1)
        = Some "sample output exceeds limit");
   check "mcp tool filter, link id, name normalization"
     (let tool =
        {
          M.server_name = "srv";
          callable_namespace = "srv";
          callable_name = "do thing";
          raw_tool_name = "do_thing";
          connector_id = None;
          environment_id = None;
          meta =
            Some
              (J.Object
                 [
                   ( "_codex_apps",
                     J.Object [ ("requires_explicit_link_id", J.Bool true) ] );
                   ( "link_accounts",
                     J.Array
                       [ J.Object [ ("link_id", J.String "link-1") ] ] );
                 ]);
        }
      in
      M.tool_requires_explicit_link_id tool
      && M.tool_allows_resource_link tool (Some "link-1")
      && not (M.tool_allows_resource_link tool None)
      && M.tool_unavailable_to_model_error tool
         = "MCP tool `srv/do_thing` is not available to the model"
      && M.tool_filter_allows
           { M.enabled = Some [ "a" ]; disabled = [ "a" ] } "a"
         = false
      && (let normalized =
            M.normalize_tools_for_model [ tool; tool ]
              ~prefix_mcp_tool_names:true ~non_prefixed_servers:[]
          in
          List.length normalized = 1
          && (List.hd normalized).M.callable_namespace = "mcp__srv")
      && (let long =
            {
              tool with
              callable_namespace = String.make 100 'n';
              callable_name = String.make 100 't';
              raw_tool_name = "raw";
              meta = None;
            }
          in
          let normalized =
            M.normalize_tools_for_model [ long ]
              ~prefix_mcp_tool_names:false ~non_prefixed_servers:[]
          in
          let t = List.hd normalized in
          String.length t.M.callable_namespace
          + String.length t.M.callable_name
          + 2
          <= 128));
   check "client catalog revision and admission"
     (let catalog =
        M.client_catalog_new ~tools:[ "a"; "b" ]
          ~live_tools_version:(Some 1)
      in
      M.catalog_notifications_current catalog 0
      && M.client_catalog_adopt_live catalog ~version:1 ~tools:[ "x" ]
         = false
      && M.client_catalog_adopt_live catalog ~version:2 ~tools:[ "b"; "a" ]
      && catalog.M.revision = 1
      && M.catalog_call_admitted catalog ~expected_revision:0
           ~expected_tools:[ "a"; "b" ]
      && M.catalog_publish_explicit_refresh catalog ~tools:[ "c" ]
           ~valid:true
         = Some 2
      && not
           (M.catalog_call_admitted catalog ~expected_revision:0
              ~expected_tools:[ "a"; "b" ])
      && M.catalog_notification_refresh_decide catalog ~current:9 ~now:10
           ~retry_after:(Some 20)
         = M.Refresh_skip_cooldown);
   check "auth elicitation parse, plan, messages"
     (let meta =
        J.Object
          [
            ( "_codex_apps",
              J.Object
                [
                  ( "connector_auth_failure",
                    J.Object
                      [
                        ("is_auth_failure", J.Bool true);
                        ("auth_reason", J.String "reauthentication_required");
                        ("connector_id", J.String "connector_calendar");
                        ("link_id", J.String "link_123");
                        ("error_http_status_code", J.int 401);
                      ] );
                ] );
          ]
      in
      match
        M.connector_auth_failure_from_tool_result ~is_error:(Some true)
          ~meta:(Some meta) ~connector_id:(Some "connector_calendar")
          ~connector_name:(Some "Google Calendar")
          ~install_url:(Some "https://example.invalid/install")
      with
      | Some failure ->
          failure.M.link_id = Some "link_123"
          && failure.M.error_http_status_code = Some 401
          && M.auth_elicitation_message failure
             = "Reconnect Google Calendar on ChatGPT to restore access \
                for this request."
          && (let _, _, url, id =
                M.build_auth_elicitation ~call_id:"call_123" failure
              in
              url = "https://example.invalid/install"
              && id = "codex_apps_auth_call_123")
          && M.is_connector_auth_failure ~is_error:(Some true)
               ~meta:(Some meta) ~connector_id:(Some "connector_calendar")
          && not
               (M.is_connector_auth_failure ~is_error:(Some false)
                  ~meta:(Some meta)
                  ~connector_id:(Some "connector_calendar"))
          && M.connector_auth_failure_from_tool_result
               ~is_error:(Some true) ~meta:(Some meta)
               ~connector_id:(Some "connector_drive")
               ~connector_name:None ~install_url:(Some "u")
             = None
      | None -> false);
   check "tool catalog cache generations and eligibility"
     (let entry = M.catalog_cache_entry_new () in
      let gen1 = M.catalog_cache_begin_fetch entry in
      M.catalog_cache_publish entry ~generation:gen1 ~tools:[ "a" ]
        ~revision_current:(Some 0)
      && M.catalog_cache_has_tools entry ~before_stdio_discovery:false
           ~track_tool_list_changes:true
      && (let gen2 = M.catalog_cache_begin_fetch entry in
          M.catalog_cache_record_modern_discovery entry ~generation:gen2;
          not
            (M.catalog_cache_has_tools entry
               ~before_stdio_discovery:true
               ~track_tool_list_changes:true)
          && not
               (M.catalog_cache_publish entry ~generation:gen1
                  ~tools:[ "stale" ] ~revision_current:None))
      && (M.catalog_cache_disable entry;
          M.catalog_cache_current_or entry
            ~before_stdio_discovery:false ~track_tool_list_changes:false
            ~fallback:(Some [ "fallback" ])
          = None)
      && not
           (M.catalog_http_cacheable ~has_headers_helper:true
              ~has_oauth:false ~has_scopes:false ~has_oauth_resource:false
              ~chatgpt_auth:false ~explicit_authorization:true
              ~has_stored_oauth:false)
      && not
           (M.catalog_stdio_cacheable ~discover_local_stdio:false
              ~has_remote_env_var:true));
   check "mcp server identity and authorization rules"
     (M.has_explicit_http_authorization ~is_http:true
        ~bearer_token_env_var:None ~env_http_headers:None
        ~http_headers:(Some [ ("Authorization", "Bearer x") ])
     && not
          (M.has_explicit_http_authorization ~is_http:true
             ~bearer_token_env_var:(Some "TOKEN") ~env_http_headers:None
             ~http_headers:(Some [ ("Authorization", "Bearer x") ]))
     && M.can_discover_local_stdio ~server_name:"srv"
          ~is_local_environment:true ~has_runtime_auth_provider:false
          ~ema_auth:false ~stdio_mode_available:true
     && not
          (M.can_discover_local_stdio ~server_name:"codex_apps"
             ~is_local_environment:true ~has_runtime_auth_provider:false
             ~ema_auth:false ~stdio_mode_available:true)
     && M.referenced_env_vars_for_policy `Executor_only [ "TOKEN" ] = []
     && M.referenced_environment_variable_names
          ~transport:
            (`Http (Some "B_TOKEN", true, [ "A_TOKEN"; "B_TOKEN" ]))
        = [ "A_TOKEN"; "B_TOKEN" ]
     && M.tool_approval_mode ~per_tool:None ~default:None = "auto"
     && M.codex_apps_mime_is_catalog "mcp/skill"
     && M.event_notification_params ~params:None
          ~metadata_fields:[ ("k", J.int 1) ]
        = Some (J.Object [ ("_meta", J.Object [ ("k", J.int 1) ]) ]));
   check "transport listen url, enqueue, serialize fallback"
     (W.transport_from_listen_url ~codex_home:(Some "/home/u/.codex")
        ~cwd:"/work" "off"
      = Ok W.Off
     && W.transport_from_listen_url ~codex_home:(Some "/home/u/.codex")
          ~cwd:"/work" "unix://"
        = Ok
            (W.Unix_socket
               "/home/u/.codex/app-server-control/app-server-control.sock")
     && W.transport_from_listen_url ~codex_home:None ~cwd:"/work"
          "unix://rel.sock"
        = Ok (W.Unix_socket "/work/rel.sock")
     && W.transport_from_listen_url ~codex_home:None ~cwd:"/work"
          "ws://127.0.0.1:8765"
        = Ok (W.Web_socket "127.0.0.1:8765")
     && (match
           W.transport_from_listen_url ~codex_home:None ~cwd:"/work"
             "ws://localhost:8765"
         with
         | Error (`Invalid_websocket _) -> true
         | _ -> false)
     && W.transport_parse_error_display (`Unsupported "tcp://x")
        = "unsupported --listen URL `tcp://x`; expected `stdio://`, \
           `unix://`, `unix://PATH`, `ws://IP:PORT`, or `off`"
     && W.enqueue_decide ~queue:`Full ~is_request:true ~writer:`Full
        = W.Overload_dropped_writer_full
     && W.enqueue_decide ~queue:`Full ~is_request:false ~writer:`Closed
        = W.Wait_and_forward
     && J.string_field "message"
          (Option.value
             (J.find "error"
                (W.response_serialization_error (J.int 7) "bad path"))
             ~default:J.Null)
        = Some "failed to serialize response: bad path"
     && W.daemon_recovery_file_path "/h"
        = "/h/app-server-daemon/loaded-threads.json");
   check "websocket and unix control decisions"
     (W.websocket_origin_rejected ~has_origin:true
     && W.health_check_status "/readyz" = 200
     && W.websocket_compression_negotiated ~server_zstd:true
          ~header_value:(Some "zstd-stream-v1")
     && W.websocket_inbound_decide ~compressed:false (W.Ws_binary "x")
        = W.Ws_continue
     && (match
           W.websocket_inbound_decide ~compressed:true (W.Ws_text "x")
         with
         | W.Ws_break _ -> true
         | _ -> false)
     && W.control_socket_handshake ~path:"/daemon/shutdown"
          ~shutdown_managed:false ~server_zstd:false ~header_value:None
        = W.Daemon_shutdown_forbidden
     && W.daemon_shutdown_accepted ~pid:4242 ~first_frame:(Some "4242")
     && not
          (W.socket_parent_acceptable ~is_dir:true ~uid:1000 ~euid:1000
             ~mode:0o777)
     && W.socket_parent_acceptable ~is_dir:true ~uid:1000 ~euid:1000
          ~mode:0o755
     && W.verified_daemon_socket ~alias_points_to_protected:true
          ~dir_is_dir:true ~dir_uid:1000 ~euid:1000 ~dir_mode:0o700);
   check "thread data and turn wire conversions"
     (W.session_source_of_core "mcp" = "appServer"
     && W.session_source_to_core "appServer" = "mcp"
     && W.session_source_of_core "internal" = "unknown"
     && W.session_source_of_wire "mystery" = "unknown"
     && W.thread_history_mode_default = "legacy"
     && W.thread_source_to_string (`Feature "thread_sample")
        = "thread_sample"
     && W.thread_source_of_string "guardian_review" = `Guardian_review
     && W.turn_items_view_default = "full"
     && (let thread =
           W.thread_compat_defaults
             (J.Object [ ("id", J.String "t") ])
         in
         J.string_field "historyMode" thread = Some "legacy"
         && J.find "projectId" thread = Some J.Null)
     && W.turn_status_of_wire "inProgress" = Some "inProgress"
     && W.user_input_text_char_count (`Text "aé\240\159\152\128") = 3
     && W.media_reference_of_json
          (J.Object [ ("fileId", J.String "f1") ])
        = Some (`File "f1")
     && W.metadata_record_type_of_wire "steerInlineImage"
        = Some "steerInlineImage"
     && W.automation_delete_status_of_wire "not_found" = Some "not_found"
     && (let json =
           W.steer_inline_image_json ~image_ref:None ~detail:None
             ~content_index:1 ~client_id:(Some "c")
         in
         J.find "clientId" json = None)));


  (* deepening round 4: thread runtime/queue/catalog/process,
     mcp binding/catalog/elicitation, protocol event/mcp/config *)
  (let module T =
     Codex_appserver.Codex_appserver_thread_runtime_queue_catalog_semantics
   in
   let module B =
     Codex_appserver.Codex_appserver_mcp_binding_catalog_elicitation_semantics
   in
   let module P =
     Codex_appserver.Codex_appserver_protocol_event_mcp_config_semantics
   in
   let err_msg = function
     | Error e -> J.string_field "message" e
     | Ok _ -> None
   in
   check_eq "deepening4 modules transcribed" "14"
     (string_of_int
        (List.length T.transcribed_modules
        + List.length B.transcribed_modules
        + List.length P.transcribed_modules));
   check_eq "deepening4 upstream lines transcribed" "12436"
     (string_of_int
        (List.fold_left (fun a (_, n) -> a + n) 0 T.transcribed_modules
        + List.fold_left (fun a (_, n) -> a + n) 0 B.transcribed_modules
        + List.fold_left (fun a (_, n) -> a + n) 0 P.transcribed_modules));
   check "thread watch status machine and notifications"
     (let state = T.thread_watch_new () in
      T.watch_loaded_status state "missing" = T.Not_loaded
      && T.watch_upsert state ~emit_notification:false "t1" = None
      && T.watch_loaded_status state "t1" = T.Idle
      && T.watch_note_turn_started state "t1" = Some ("t1", T.Active [])
      && state.T.running_turn_count = 1
      && T.watch_note_turn_started state "t1" = None
      && state.T.running_turn_count = 1
      && (ignore (T.watch_note_pending_request state "t1" T.Permission_guard);
          ignore (T.watch_note_pending_request state "t1" T.User_input_guard);
          T.watch_loaded_status state "t1"
          = T.Active [ "waitingOnApproval"; "waitingOnUserInput" ])
      && (ignore (T.watch_note_guard_released state "t1" T.Permission_guard);
          T.watch_loaded_status state "t1" = T.Active [ "waitingOnUserInput" ])
      && (ignore (T.watch_clear_active state "t1");
          T.watch_loaded_status state "t1" = T.Idle
          && state.T.running_turn_count = 0)
      && (ignore (T.watch_note_system_error state "t1");
          T.watch_loaded_status state "t1" = T.System_error)
      && (ignore (T.watch_note_turn_started state "t1");
          T.watch_loaded_status state "t1" = T.Active [])
      && (ignore (T.watch_note_thread_shutdown state "t1");
          T.watch_loaded_status state "t1" = T.Not_loaded
          && T.watch_loaded_statuses state [ "t1"; "missing" ]
             = [ ("t1", T.Not_loaded) ])
      && T.resolve_thread_status T.Idle ~has_in_progress_turn:true
         = T.Active []
      && T.resolve_thread_status T.System_error ~has_in_progress_turn:true
         = T.System_error
      && T.resolve_thread_status T.Idle ~has_in_progress_turn:false = T.Idle
      && T.watch_remove state "t1" = None
      && T.watch_loaded_status state "t1" = T.Not_loaded);
   check "thread state subscriptions, settings, turn summaries"
     (let manager = T.thread_state_manager_new () in
      T.manager_connection_initialized manager 2 ~request_attestation:true;
      T.manager_connection_initialized manager 1 ~request_attestation:true;
      T.manager_try_add_connection manager "t1" 2
      && T.manager_try_add_connection manager "t1" 1
      && not (T.manager_try_add_connection manager "t1" 99)
      && T.manager_first_attestation_connection manager "t1" = Some 1
      && T.manager_has_subscribers manager "t1"
      && T.subscription_state_of [ []; [] ] = T.Observed
      && T.subscription_state_of [ [ "t1" ] ] = T.Owned
      && T.subscription_state_of [] = T.Unsubscribed
      && T.subscription_owners ~retention:`Inherit_from_ancestors
           ~thread_id:"child" ~ancestors:[ "a"; "b" ]
           ~ancestor_owned:(fun a -> a = "b")
         = [ "b" ]
      && T.manager_unsubscribe manager "t1" 1
      && not (T.manager_unsubscribe manager "t1" 1)
      && T.manager_remove_connection manager 2 = [ "t1" ]
      && (let state = T.listener_state_default () in
          let settings = J.Object [ ("model", J.String "m") ] in
          T.listener_note_thread_settings state settings
          && not (T.listener_note_thread_settings state settings)
          && T.listener_set state = (false, 1)
          && T.listener_set state = (true, 2)
          && (T.listener_track_event state ~event_turn_id:"turn1"
                (`Turn_started ("delegate", Some 7));
              state.T.forwarded_turn_id = Some "delegate"
              && T.observe_turn_started_parent state "delegate" = Some "turn1")
          && (T.listener_track_event state ~event_turn_id:"turn1"
                (`Agent_message_completed (Some "finalAnswer", true));
              (T.listener_take_turn_summary state "turn1")
                .T.has_last_agent_message)
          && (T.listener_track_event state ~event_turn_id:"turn1" `Turn_complete;
              state.T.last_terminal_turn_id = Some "turn1")
          && T.listener_clear state
          && state.T.last_started_turn_id = None)
      && T.completed_agent_message_retention ~history_mode:"paginated"
           ~has_rollout_path:true
         = "keepLatestText"
      && T.completed_agent_message_retention ~history_mode:"paginated"
           ~has_rollout_path:false
         = "keepAll"
      && T.finish_prompt_decide ~withdrawn_ready:true ~receiver_ready:true
         = `Withdrawn_none
      && T.remove_unowned_listener_allowed ~generation_matches:true
           ~entry_matches:true ~subscriber_state:T.Observed
           ~listener_shutdown:true ~subscriptions_empty:false
         = false);
   check "request serialization fifo, shared reads, discard closed"
     (let queues = T.serialization_queues_new () in
      let key, access =
        T.serialization_from_scope ~connection_id:3 (`Global_shared_read "cfg")
      in
      key = T.Global "cfg" && access = T.Shared_read
      && T.serialization_from_scope ~connection_id:3 (`Thread "t")
         = (T.Thread_key "t", T.Exclusive)
      && T.serialization_enqueue queues key
           { T.access = T.Shared_read; gate_closed = Some false; label = "r1" }
         = `Spawn_drain
      && T.serialization_enqueue queues key
           { T.access = T.Shared_read; gate_closed = Some false; label = "r2" }
         = `Notify_existing
      && T.serialization_enqueue queues key
           { T.access = T.Exclusive; gate_closed = Some true; label = "w" }
         = `Notify_existing
      && T.serialization_enqueue queues key
           { T.access = T.Shared_read; gate_closed = None; label = "r3" }
         = `Notify_existing
      && (match T.serialization_drain_batch queues key with
          | `Shared_batch batch ->
              List.map (fun r -> r.T.label) batch = [ "r1"; "r2" ]
          | _ -> false)
      && T.serialization_join_shared queues key = []
      && T.serialization_discard_closed queues = 1
      && (match T.serialization_drain_batch queues key with
          | `Shared_batch batch ->
              List.map (fun r -> r.T.label) batch = [ "r3" ]
          | _ -> false)
      && T.serialization_drain_batch queues key = `Queue_removed);
   check "thread queue pagination, gates and error mapping"
     (T.queue_list_page ~cursor:(Some "25") ~limit:(Some 500) ~item_count:0
      = Ok (25, 100, 0)
      && err_msg
           (T.queue_list_page ~cursor:(Some "x") ~limit:None ~item_count:0)
         = Some "invalid queue pagination cursor: invalid digit found in string"
      && T.queue_list_next_cursor ~offset:25 ~limit:100 ~fetched:101
         = Some "125"
      && T.queue_list_next_cursor ~offset:0 ~limit:25 ~fetched:25 = None
      && err_msg
           (T.queue_direct_input_allowed ~loaded:false ~can_accept:true
              ~source_is_thread_spawn:true)
         = Some T.direct_input_to_unloaded_subagent_error
      && err_msg
           (T.queue_direct_input_allowed ~loaded:true ~can_accept:false
              ~source_is_thread_spawn:true)
         = Some T.direct_input_to_multi_agent_v2_subagent_error
      && T.queue_direct_input_allowed ~loaded:true ~can_accept:true
           ~source_is_thread_spawn:true
         = Ok ()
      && err_msg (T.queue_start_outcome `Not_idle)
         = Some "thread already has an active or pending turn"
      && J.string_field "message"
           (match T.queue_start_outcome `Server_draining with
            | Error e -> e
            | Ok _ -> J.Null)
         = Some "Server is draining; retry after reconnecting"
      && T.queue_resolve_attachment_path ~cwd:"/work" ~path:"img.png"
         = Ok "/work/img.png"
      && err_msg (T.queue_resolve_attachment_path ~cwd:"rel" ~path:"img.png")
         = Some
             "local queued attachment path cannot be resolved against the \
              thread working directory"
      && J.string_field "message" (T.queue_error (`Input_too_large 1048577))
         = Some "Input exceeds the maximum length of 1048576 characters."
      && J.string_field "message"
           (T.queue_require_thread_error (`Archived "t9"))
         = Some
             "session t9 is archived. Run `codex unarchive t9` to unarchive \
              it first.");
   check "catalog pagination, hooks visibility, skills gates"
     (T.catalog_page ~noun:"models" ~total:30 ~limit:(Some 0) ~cursor:None
      = Ok (0, 1, Some "1")
      && T.catalog_page ~noun:"models" ~total:30 ~limit:None
           ~cursor:(Some "30")
         = Ok (30, 30, None)
      && err_msg
           (T.catalog_page ~noun:"feature flags" ~total:3 ~limit:None
              ~cursor:(Some "4"))
         = Some "cursor 4 exceeds total feature flags 3"
      && err_msg
           (T.catalog_page ~noun:"models" ~total:3 ~limit:None
              ~cursor:(Some "x"))
         = Some "invalid cursor: x"
      && T.catalog_page ~noun:"models" ~total:0 ~limit:None ~cursor:None
         = Ok (0, 0, None)
      && (let hooks =
            [
              { T.hook_key = "builtin"; hook_builtin = true;
                hook_plugin_id = Some "p"; hook_trust_status = "trusted";
                hook_source_path = "/p/hooks.json" };
              { T.hook_key = "pending"; hook_builtin = false;
                hook_plugin_id = Some "p"; hook_trust_status = "untrusted";
                hook_source_path = "/pending/hooks.json" };
              { T.hook_key = "kept"; hook_builtin = false;
                hook_plugin_id = Some "p"; hook_trust_status = "untrusted";
                hook_source_path = "/other/hooks.json" };
              { T.hook_key = "trusted"; hook_builtin = false;
                hook_plugin_id = Some "p"; hook_trust_status = "trusted";
                hook_source_path = "/pending/hooks.json" };
            ]
          in
          List.map (fun h -> h.T.hook_key)
            (T.hooks_visible
               ~pending_root:(fun _ -> Some "/pending") hooks)
          = [ "kept"; "trusted" ])
      && T.skill_enabled ~disabled_paths:[ "/a/SKILL.md" ] "/b/SKILL.md"
      && not (T.skill_enabled ~disabled_paths:[ "/a/SKILL.md" ] "/a/SKILL.md")
      && T.experimental_stage_api (`Experimental ("n", "d", "a"))
         = ("beta", Some "n", Some "d", Some "a")
      && err_msg (T.hooks_list_gate ~thread_id:(Some "t") ~cwds:[ "/x" ])
         = Some "specify either threadId or cwds"
      && err_msg (T.skills_config_write_edit ~path:None ~name:(Some "  "))
         = Some "skills/config/write requires exactly one of path or name"
      && T.skills_config_write_edit ~path:None ~name:(Some "s")
         = Ok (`By_name "s"));
   check "process exec validation, env, output cap"
     (let base =
        {
          T.command = [ "ls" ];
          process_handle = "h";
          tty = false;
          stream_stdin = false;
          stream_stdout_stderr = false;
          has_size = false;
          output_bytes_cap = None;
          timeout_ms = None;
        }
      in
      err_msg (T.process_spawn_validate ~local_configured:false base)
      = Some "local environment is not configured"
      && err_msg
           (T.process_spawn_validate ~local_configured:true
              { base with command = [] })
         = Some "command must not be empty"
      && err_msg
           (T.process_spawn_validate ~local_configured:true
              { base with has_size = true })
         = Some "process/spawn size requires tty: true"
      && err_msg
           (T.process_spawn_validate ~local_configured:true
              { base with timeout_ms = Some (Some (-1)) })
         = Some "process/spawn timeoutMs must be non-negative, got -1"
      && T.process_expiration (Some None) = `Cancellation
      && T.process_expiration None = `Default_timeout
      && T.process_output_cap None = Some 1048576
      && T.process_effective_streams { base with tty = true } = (true, true)
      && T.process_spawn_kind base = `Pipe_no_stdin
      && T.process_env ~base:[ ("A", "1"); ("B", "2") ]
           ~overrides:[ ("A", None); ("C", Some "3"); ("SECRET", Some "x") ]
           ~is_non_inheritable:(fun n -> n = "SECRET")
         = [ ("C", "3"); ("B", "2") ]
      && J.string_field "message" (T.no_active_process_error "h1")
         = Some "no active process for process handle \"h1\""
      && err_msg (T.terminal_size_from_protocol ~rows:0 ~cols:80)
         = Some "process size rows and cols must be greater than 0"
      && T.process_exit_code ~timed_out:true ~exit:(Some 3) = 124
      && T.process_exit_code ~timed_out:false ~exit:None = -1
      && (let capture = T.output_capture_new () in
          T.output_capture_chunk capture ~cap:(Some 4) ~stream_output:true
            "abcdef"
          = `Delta ("abcd", true)
          && T.output_capture_chunk capture ~cap:(Some 4)
               ~stream_output:true "more"
             = `Dropped_after_cap
          && not
               (T.output_incomplete ~drain_timed_out:true ~cap:(Some 4)
                  ~observed:4)
          && T.output_incomplete ~drain_timed_out:true ~cap:(Some 9)
               ~observed:4));
   check "mcp catalog precedence, veto, ema, materialization"
     (let registration ~name ~source ~precedence ~enabled =
        {
          B.reg_key =
            B.registration_key source
              ~credential_policy:B.Host_fallback_allowed
              ~environment_id:"local" ~name;
          reg_source = source;
          reg_environment_id = "local";
          reg_is_local_environment = true;
          reg_enabled = enabled;
          reg_disabled_reason = None;
          reg_auth = "oauth";
          reg_precedence = precedence;
          reg_credential_policy = B.Host_fallback_allowed;
          reg_has_request_auth_provider = false;
          reg_has_request_hook = false;
          reg_transport_id = "stdio";
        }
      in
      let attribution id =
        { B.plugin_id = id; display_name = id; agent_plugin = false;
          host_root = None }
      in
      let plugin =
        registration ~name:"srv"
          ~source:(B.Plugin_source (attribution "p1"))
          ~precedence:(`Plugin 0) ~enabled:true
      in
      let selected =
        registration ~name:"srv"
          ~source:(B.Selected_plugin_source (attribution "p2"))
          ~precedence:(`Selected_plugin 0) ~enabled:true
      in
      let config =
        registration ~name:"srv" ~source:B.Config_source
          ~precedence:`Config ~enabled:true
      in
      let catalog =
        B.catalog_build ~exposure:B.Legacy ~disabled_names:[]
          ~ema_allowed:(fun _ -> false)
          [ B.Register plugin; B.Register selected; B.Register config ]
      in
      (match B.catalog_server catalog (B.unscoped_key "srv") with
       | Some winner -> winner.B.reg_source = B.Config_source
       | None -> false)
      && B.catalog_resolve_server_key catalog ~name:"srv"
           ~environment_id:(Some "remote")
         = B.scoped_key "remote" "srv"
      && B.selected_plugin_credential_policy
           ~source_environment_id:"remote" ~is_http:true
         = B.Executor_only
      && B.selected_plugin_credential_policy
           ~source_environment_id:"local" ~is_http:true
         = B.Host_fallback_allowed
      && (let disabled_plugin =
            registration ~name:"vetoed"
              ~source:(B.Plugin_source (attribution "p3"))
              ~precedence:(`Plugin 0) ~enabled:false
          in
          let overlay =
            registration ~name:"vetoed" ~source:B.Config_source
              ~precedence:`Config ~enabled:true
          in
          let catalog =
            B.catalog_build ~exposure:B.Legacy ~disabled_names:[]
              ~ema_allowed:(fun _ -> false)
              [ B.Register disabled_plugin; B.Register overlay ]
          in
          (* config wins the same build, so the disabled plugin
             does not veto it; a disabled winner does persist *)
          (match B.catalog_server catalog (B.unscoped_key "vetoed") with
           | Some winner -> winner.B.reg_enabled
           | None -> false)
          && (let first =
                B.catalog_build ~exposure:B.Legacy ~disabled_names:[]
                  ~ema_allowed:(fun _ -> false)
                  [ B.Register
                      (registration ~name:"vetoed"
                         ~source:(B.Plugin_source (attribution "p3"))
                         ~precedence:(`Plugin 0) ~enabled:false) ]
              in
              List.mem "vetoed" first.B.disabled_server_names
              && (let second =
                    B.catalog_build ~exposure:B.Legacy
                      ~disabled_names:first.B.disabled_server_names
                      ~ema_allowed:(fun _ -> false)
                      [ B.Register
                          (registration ~name:"vetoed"
                             ~source:(B.Extension_source ("hosted", false))
                             ~precedence:(`Extension 0) ~enabled:true) ]
                  in
                  match B.catalog_server second (B.unscoped_key "vetoed") with
                  | Some winner -> not winner.B.reg_enabled
                  | None -> false)))
      && B.materialized_registration_decide ~known:false
           ~has_credentials:false ~transport_changed:false
         = `Panic_missing_registration
      && B.materialized_registration_decide ~known:true
           ~has_credentials:true ~transport_changed:true
         = `Disable
      && B.authority_allows ~authority:`Unavailable ~source:B.Config_source
           ~matches_requirement:true ~plugin_allowed:true
         = false
      && B.restricted_plugin_allowed ~servers_empty:true
           ~any_plugin_has_mcp_servers:false ~requirement_matches:true
         = false);
   check "mcp binding admission, timeout, result body"
     (B.prepare_call_admitted ~has_source:true ~has_tool:true
        ~model_visible:true ~has_client:true ~has_permission_source:true
      && not
           (B.prepare_call_admitted ~has_source:true ~has_tool:true
              ~model_visible:false ~has_client:true
              ~has_permission_source:true)
      && B.binding_resource_route ~has_client:true ~skips_templates:true
           ~templates:true
         = `Empty_templates
      && B.effective_tool_timeout ~server:(Some 30) ~requested:(Some 10)
         = Some 10
      && B.tool_call_timeout_shape ~effective:(Some 30)
           ~requested:None ~remaining:12
         = `Per_request (12, 30)
      && B.tool_call_timeout_shape ~effective:(Some 30)
           ~requested:(Some 30) ~remaining:0
         = `Timeout_error 30
      && B.permits_result_body ~is_host_owned_apps:true
           ~is_streamable_http:true ~has_bearer_env:false
           ~has_headers_helper:false ~session_auth:"chatgpt"
           ~server_auth:"chatgpt"
           ~header_names:[ "Originator"; "x-openai-product-sku" ]
           ~source_matches:true
      && not
           (B.permits_result_body ~is_host_owned_apps:true
              ~is_streamable_http:true ~has_bearer_env:false
              ~has_headers_helper:false ~session_auth:"chatgpt"
              ~server_auth:"chatgpt" ~header_names:[ "authorization" ]
              ~source_matches:true)
      && B.tool_is_model_visible None
      && not
           (B.tool_is_model_visible
              (Some
                 (J.Object
                    [
                      ( "ui",
                        J.Object
                          [ ("visibility", J.Array [ J.String "app" ]) ] );
                    ])))
      && B.tool_is_model_visible
           (Some
              (J.Object
                 [
                   ( "ui",
                     J.Object
                       [
                         ( "visibility",
                           J.Array [ J.String "app"; J.String "model" ] );
                       ] );
                 ])));
   check "elicitation policy, routing, strict review, router"
     (B.elicitation_policy ~request_kind:"form"
        ~meta:
          (Some
             (J.Object [ ("openai/preserveOnSteer", J.Bool true) ]))
        ~approval_kind:None ~scoped_environment:false
        ~is_host_owned_apps:true
      = "keepTurnOpenOnSteer"
      && B.elicitation_policy ~request_kind:"form"
           ~meta:
             (Some
                (J.Object [ ("openai/preserveOnSteer", J.Bool true) ]))
           ~approval_kind:(Some "mcp_tool_call") ~scoped_environment:false
           ~is_host_owned_apps:true
         = "blockToolResults"
      && B.elicitation_is_rejected_by_policy `Never
      && B.elicitation_is_rejected_by_policy (`Granular false)
      && not (B.elicitation_is_rejected_by_policy `On_request)
      && B.can_auto_accept_elicitation ~kind:"mcpForm"
           ~properties_empty:true
      && not
           (B.can_auto_accept_elicitation ~kind:"openaiForm"
              ~properties_empty:true)
      && B.strict_review_response_accepted ~action:"accept"
           ~content:(Some (J.Object [])) ~reviewer_meta:(Some "auto_review")
      && not
           (B.strict_review_response_accepted ~action:"accept"
              ~content:(Some (J.Object [ ("x", J.int 1) ]))
              ~reviewer_meta:(Some "auto_review"))
      && J.string_field "action" (B.strict_auto_review_decline ())
         = Some "decline"
      && B.elicitation_route ~kind:"form" ~user_verification_enabled:false
           ~approval_kind:(Some "tool_suggestion") ~has_authority:true
           ~has_permission_profile:true ~strict_meta:`Absent
           ~granular_allows:true ~has_reviewer:true ~auto_approved:false
           ~can_auto_accept:false ~surface_full_access:false
           ~policy_rejected:false
         = `Decline
      && B.elicitation_route ~kind:"userVerification"
           ~user_verification_enabled:false ~approval_kind:None
           ~has_authority:true ~has_permission_profile:true
           ~strict_meta:`Absent ~granular_allows:true ~has_reviewer:true
           ~auto_approved:true ~can_auto_accept:false
           ~surface_full_access:false ~policy_rejected:false
         = `Cancel_approval_unavailable
      && (let router = B.elicitation_router_new () in
          Hashtbl.replace router.B.pending ("srv", "id1") true;
          Hashtbl.replace router.B.pending ("srv", "id2") false;
          B.router_close router = [ ("srv", "id1") ]
          && Hashtbl.mem router.B.pending ("srv", "id2")
          && (B.router_delivery_finished router;
              router.B.phase = `Closed))
      && B.public_elicitation_request_id 7 = "codex-mcp-elicitation-7");
   check "mcp mod names, urls, trusted origins, auto approval"
     (B.sanitize_responses_api_tool_name "a-b.c/d" = "a_b_c_d"
      && B.sanitize_responses_api_tool_name "" = "_"
      && B.qualified_mcp_tool_name_prefix "My Server" = "mcp__My_Server__"
      && B.codex_apps_mcp_url_for_base_url "https://chatgpt.com/"
         = "https://chatgpt.com/backend-api/ps/mcp"
      && B.codex_apps_mcp_url_for_base_url "https://example.com/api/codex"
         = "https://example.com/api/codex/ps/mcp"
      && B.codex_apps_mcp_url_for_base_url "https://example.com"
         = "https://example.com/api/codex/ps/mcp"
      && B.is_trusted_chatgpt_mcp_server
           ~transport_url:(Some "https://chatgpt.com/backend-api/ps/mcp")
           ~chatgpt_base_url:"https://chatgpt.com"
      && not
           (B.is_trusted_chatgpt_mcp_server
              ~transport_url:(Some "https://evil.example/mcp")
              ~chatgpt_base_url:"https://chatgpt.com")
      && B.is_trusted_chatgpt_mcp_server
           ~transport_url:(Some "https://x.chatgpt-staging.com/mcp")
           ~chatgpt_base_url:"https://x.chatgpt-staging.com/backend-api"
      && B.effective_server_decide ~name:"srv" ~apps_enabled:true
           ~auth_uses_codex_backend:true
           ~has_request_auth_provider:false ~auth:"chatgpt"
           ~trusted_chatgpt:false
         = Some "oauth"
      && B.effective_server_decide ~name:"codex_apps" ~apps_enabled:false
           ~auth_uses_codex_backend:true
           ~has_request_auth_provider:false ~auth:"chatgpt"
           ~trusted_chatgpt:true
         = None
      && B.permission_prompt_auto_approved
           ~tool_approval_mode:(Some "approve") ~approval_policy:"onRequest"
           ~permission_profile:`Managed_restricted
      && B.permission_prompt_auto_approved ~tool_approval_mode:None
           ~approval_policy:"never" ~permission_profile:`Disabled
      && not
           (B.permission_prompt_auto_approved ~tool_approval_mode:None
              ~approval_policy:"never"
              ~permission_profile:`Managed_restricted)
      && B.server_permissions_kind ~enabled:true ~in_catalog:true
           ~is_host_owned_apps:false ~has_environment_sandbox:false
           ~is_local_environment:false ~is_selected_plugin:false
         = None
      && B.snapshot_auth_status ~current:"oauth" ~is_ema_configured:false
           ~authentication_failed:true
         = "notLoggedIn"
      && B.snapshot_auth_status ~current:"bearerToken"
           ~is_ema_configured:false ~authentication_failed:true
         = "bearerToken");
   check "protocol event mapping projections"
     ((P.event_projection (`Collab_resume_begin)).P.notification
      = "item/started"
      && (P.event_projection (`Collab_resume_end "errored")).P.status
         = Some "failed"
      && (P.event_projection (`Collab_spawn_end ("completed", false))).P.status
         = Some "failed"
      && (P.event_projection (`Collab_waiting_end [ "completed"; "notFound" ]))
           .P.status
         = Some "failed"
      && (P.event_projection (`Dynamic_tool_call_response false)).P.turn_id_source
         = "event"
      && (P.event_projection `Mcp_tool_call_progress).P.turn_id_source
         = "event"
      && (P.event_projection `Reasoning_content_delta).P.notification
         = "item/reasoning/summaryTextDelta"
      && P.item_started_agent_message_blanked ~is_agent_message:true
           ~has_content_format:true
      && P.exec_output_delta_lossy "a\255b" = "a\239\191\189b"
      && P.collab_prompt_model_effort `Spawn = (true, true, true));
   check "protocol v2 mcp and config wire shapes"
     (P.resource_read_target_link_id (J.Object [ ("linkId", J.Null) ])
      = Ok None
      && (match P.resource_read_target_link_id (J.Object []) with
          | Error _ -> true
          | Ok _ -> false)
      && P.elicitation_action_of_rmcp "somethingElse" = "cancel"
      && P.elicitation_primitive_kind
           (J.Object
              [ ("type", J.String "string");
                ("enum", J.Array [ J.String "a" ]) ])
         = Some "enum"
      && P.elicitation_primitive_kind
           (J.Object [ ("type", J.String "integer") ])
         = Some "number"
      && P.elicitation_enum_kind
           (J.Object
              [ ("type", J.String "array");
                ( "items",
                  J.Object
                    [ ("oneOf", J.Array []) ] ) ])
         = Some "titledMultiSelect"
      && P.elicitation_integer_number_json (J.Number "3.0") = J.Number "3"
      && P.elicitation_integer_number_json (J.Number "3.5") = J.Number "3.5"
      && P.config_layer_precedence (`User (Some "prof")) = 21
      && P.config_layer_compare `Packaged_defaults `Legacy_managed_toml_from_mdm
         < 0
      && P.forced_workspace_ids (J.String "ws") = Ok [ "ws" ]
      && P.requirements_allow_local (J.Object [])
      && not (P.requirements_allow_local (J.Object [ ("allowLocal", J.Bool false) ]))
      && P.default_enabled_field (J.Object []) "enabled"
      && P.hook_additional_context_limit_decide ~is_mcp_tool:true (Some 0)
         = `Warn_use 10000
      && P.hook_additional_context_limit_decide ~is_mcp_tool:false (Some 0)
         = `Use 0
      && P.request_header_debug ~name:"x" ~value:"secret"
         = "RequestHeader { name: \"x\", value: \"[REDACTED]\" }"
      && P.unicode_scalar_count "a\195\169\240\159\152\128" = 3
      && P.config_additional_keys
           (J.Object [ ("model", J.String "m"); ("custom", J.int 1) ])
         = [ "custom" ]));


  (* deepening round 5 (overall round 4): processor root/command/mcp,
     config service/processor, lib/in-process/thread-lifecycle *)
  (let module P =
     Codex_appserver.Codex_appserver_processor_root_command_mcp_semantics
   in
   let module C =
     Codex_appserver.Codex_appserver_config_service_processor_semantics
   in
   let module L =
     Codex_appserver.Codex_appserver_lib_in_process_lifecycle_semantics
   in
   let err_msg = function
     | Error e -> J.string_field "message" e
     | Ok _ -> None
   in
   check_eq "deepening5 modules transcribed" "8"
     (string_of_int
        (List.length P.transcribed_modules
        + List.length C.transcribed_modules
        + List.length L.transcribed_modules));
   check_eq "deepening5 upstream lines transcribed" "10572"
     (string_of_int
        (List.fold_left (fun a (_, n) -> a + n) 0 P.transcribed_modules
        + List.fold_left (fun a (_, n) -> a + n) 0 C.transcribed_modules
        + List.fold_left (fun a (_, n) -> a + n) 0 L.transcribed_modules));
   check "processor root registry, mobile client, view settings, cwd"
     (List.length P.processor_submodules = 47
      && List.mem "thread_lifecycle" P.processor_submodules
      && List.mem "McpRequestProcessor" P.processor_reexports
      && P.is_chatgpt_mobile_client "codex_chatgpt_ios_remote"
      && not (P.is_chatgpt_mobile_client "codex-tui")
      && (let thread =
            P.apply_thread_view_settings
              (J.Object
                 [ ("id", J.String "t1"); ("model", J.String "old") ])
              ~daybreak_enrolled:true ~model:"m2" ~reasoning_effort:None
              ~environments:[ "local" ]
          in
          J.string_field "model" thread = Some "m2"
          && J.bool_field "daybreakProgramPropagationEnrolled" thread
             = Some true
          && J.find "reasoningEffort" thread = Some J.Null
          && J.string_field "id" thread = Some "t1")
      && P.resolve_request_cwd ~windows:false
           ~current_dir:(Some "/work") (Some "sub")
         = Ok (Some "/work/sub")
      && P.resolve_request_cwd ~windows:false ~current_dir:None None
         = Ok None
      && err_msg
           (P.resolve_request_cwd ~windows:false ~current_dir:None
              (Some "rel"))
         <> None
      && P.resolve_runtime_workspace_roots [ "/a"; "/b"; "/a" ]
         = [ "/a"; "/b" ]);
   check "turn environment requests validation and dedupe"
     (P.resolve_turn_environment_requests
        ~validate:(fun _ -> Ok ()) None
      = Ok None
      && (match
            P.resolve_turn_environment_requests
              ~validate:(fun _ -> Ok ())
              (Some
                 [
                   {
                     P.environment_id = "local";
                     cwd = "/work";
                     runtime_workspace_roots =
                       Some [ "/work"; "/work"; "/other" ];
                   };
                   {
                     P.environment_id = "remote";
                     cwd = "C:\\work";
                     runtime_workspace_roots = None;
                   };
                 ])
          with
          | Ok (Some [ first; second ]) ->
              first.P.req_workspace_roots = [ "/work"; "/other" ]
              && second.P.req_workspace_roots = [ "C:\\work" ]
              && first.P.req_config = "fromThread"
          | _ -> false)
      && err_msg
           (P.resolve_turn_environment_requests
              ~validate:(fun _ -> Ok ())
              (Some
                 [
                   {
                     P.environment_id = "local";
                     cwd = "relative";
                     runtime_workspace_roots = None;
                   };
                 ]))
         = Some
             "invalid cwd for environment `local`: path `relative` does \
              not use absolute POSIX or Windows path syntax"
      && err_msg
           (P.resolve_turn_environment_requests
              ~validate:(fun _ -> Error (true, "unknown environment"))
              (Some
                 [
                   {
                     P.environment_id = "x";
                     cwd = "/w";
                     runtime_workspace_roots = None;
                   };
                 ]))
         = Some "unknown environment");
   check "command exec start gates, duplicate, windows sandbox"
     (let manager = P.command_exec_manager_new () in
      let base =
        {
          P.connection_id = 1;
          process_id = Some "p1";
          windows_sandbox = false;
          tty = false;
          stream_stdin = false;
          stream_stdout_stderr = false;
          output_bytes_cap = None;
          command_empty = false;
          cwd_error = None;
        }
      in
      err_msg
        (P.command_exec_start manager
           { base with process_id = None; tty = true })
      = Some
          "command/exec tty or streaming requires a client-supplied \
           processId"
      && (match P.command_exec_start manager base with
          | Ok
              (P.Start_spawn
                 {
                   spawn_kind;
                   notification_process_id;
                   _;
                 }) ->
              spawn_kind = "pipeNoStdin"
              && notification_process_id = Some "p1"
          | _ -> false)
      && err_msg (P.command_exec_start manager base)
         = Some "duplicate active command/exec process id: \"p1\""
      && err_msg
           (P.command_exec_start manager
              {
                base with
                process_id = Some "w1";
                windows_sandbox = true;
                stream_stdout_stderr = true;
                output_bytes_cap = Some P.default_output_bytes_cap;
              })
         = Some
             "streaming command/exec is not supported with windows \
              sandbox"
      && err_msg
           (P.command_exec_start manager
              {
                base with
                process_id = Some "w1";
                windows_sandbox = true;
                output_bytes_cap = Some 10;
              })
         = Some
             "custom outputBytesCap is not supported with windows \
              sandbox"
      && (match
            P.command_exec_start manager
              {
                base with
                process_id = Some "w1";
                windows_sandbox = true;
                output_bytes_cap = Some P.default_output_bytes_cap;
              }
          with
          | Ok (P.Start_windows_sandbox _) -> true
          | _ -> false)
      && err_msg
           (P.command_exec_write manager ~connection_id:1
              ~process_id:"w1" ~delta_base64:(Some "aGk=")
              ~close_stdin:false ~control_dropped:false
              ~response:(Some (Ok ())))
         = Some
             "command/exec/write, command/exec/terminate, and \
              command/exec/resize are not supported for windows \
              sandbox processes"
      && err_msg
           (P.command_exec_terminate manager ~connection_id:1
              ~process_id:"missing" ~control_dropped:false
              ~response:(Some (Ok ())))
         = Some "no active command/exec for process id \"missing\""
      && err_msg
           (P.command_exec_resize manager ~connection_id:1
              ~process_id:"missing" ~rows:0 ~cols:80
              ~control_dropped:false ~response:(Some (Ok ())))
         = Some "command/exec size rows and cols must be greater than 0"
      && P.command_exec_connection_closed manager 1
         = [ P.Client "p1" ]
      && err_msg
           (P.command_exec_terminate manager ~connection_id:1
              ~process_id:"p1" ~control_dropped:false
              ~response:(Some (Ok ())))
         = Some "no active command/exec for process id \"p1\"");
   check "command exec write validation, exit codes, output cap"
     (let manager = P.command_exec_manager_new () in
      err_msg
        (P.command_exec_write manager ~connection_id:1 ~process_id:"x"
           ~delta_base64:None ~close_stdin:false ~control_dropped:false
           ~response:(Some (Ok ())))
      = Some "command/exec/write requires deltaBase64 or closeStdin"
      && (match P.base64_decode "aGVsbG8=" with
          | Ok "hello" -> true
          | _ -> false)
      && P.base64_encode "hello" = "aGVsbG8="
      && (match P.base64_decode "!!!" with Error _ -> true | Ok _ -> false)
      && P.command_exec_exit_code ~expiration_outcome:(Some `Timed_out)
           ~exit_status:(Some 0)
         = 124
      && P.command_exec_exit_code ~expiration_outcome:(Some `Cancelled)
           ~exit_status:(Some 3)
         = 3
      && P.command_exec_exit_code ~expiration_outcome:None
           ~exit_status:None
         = -1
      && err_msg
           (P.handle_process_write ~stream_stdin:false ~delta:"x"
              ~close_stdin:false ~writer_closed:false)
         = Some "stdin streaming is not enabled for this command/exec"
      && (let acc = P.output_accumulator_new () in
          let notification, cap_reached =
            P.output_feed acc ~stream_output:true
              ~process_id:(Some "p") ~stream:"stdout"
              ~output_bytes_cap:(Some 3) "hello"
          in
          cap_reached
          && (match notification with
              | Some json ->
                  J.string_field "deltaBase64" json
                  = Some (P.base64_encode "hel")
                  && J.bool_field "capReached" json = Some true
              | None -> false)
          && P.output_finish acc = "")
      && (let acc = P.output_accumulator_new () in
          let _, _ =
            P.output_feed acc ~stream_output:false ~process_id:None
              ~stream:"stderr" ~output_bytes_cap:None "a\255b"
          in
          P.output_finish acc = "a\239\191\189b"));
   check "mcp oauth login gate order"
     (let base =
        {
          P.oauth_name = "srv";
          oauth_key = "srv";
          oauth_thread_id = Some "t";
          oauth_storage_error = None;
          oauth_server_found = true;
          oauth_agent_plugin = false;
          oauth_enterprise = false;
          oauth_xaa_enabled = false;
          oauth_server_enabled = true;
          oauth_ema_transport_error = None;
          oauth_client_registration_present = false;
          oauth_ema_scope_present = true;
          oauth_idp_present = true;
          oauth_ema_registration_present = true;
          oauth_http_resolve_error = None;
          oauth_streamable_http = true;
          oauth_scopes_present = false;
          oauth_server_scopes_present = false;
          oauth_callback_resolve_error = None;
          oauth_login_error = None;
        }
      in
      P.mcp_oauth_login_decide base = Ok ("legacy", `Legacy, true)
      && P.mcp_oauth_login_decide
           { base with oauth_scopes_present = true }
         = Ok ("legacy", `Legacy, false)
      && err_msg
           (P.mcp_oauth_login_decide
              { base with oauth_server_found = false })
         = Some "No MCP server named 'srv' found."
      && err_msg
           (P.mcp_oauth_login_decide
              { base with oauth_streamable_http = false })
         = Some "OAuth login is only supported for streamable HTTP servers."
      && err_msg
           (P.mcp_oauth_login_decide
              {
                base with
                oauth_enterprise = true;
                oauth_thread_id = None;
              })
         = Some "enterprise MCP login requires a connected thread"
      && err_msg
           (P.mcp_oauth_login_decide
              { base with oauth_enterprise = true })
         = Some
             "enterprise MCP authentication requires `[features].use_xaa \
              = true`"
      && P.mcp_oauth_login_decide
           {
             base with
             oauth_enterprise = true;
             oauth_xaa_enabled = true;
             oauth_agent_plugin = true;
           }
         = Ok ("agentPluginV1", `Enterprise, false)
      && P.mcp_oauth_completion ~enterprise:false (Ok ())
         = (true, None, true)
      && P.mcp_oauth_completion ~enterprise:true (Ok ())
         = (true, None, false));
   check "mcp status page, origin, resource read gates, tool meta"
     (P.mcp_status_page ~keys:[ "b"; "a"; "b"; "c" ] ~selected:None
        ~cursor:(Some "1") ~limit:(Some 1)
      = Ok ([ "b" ], Some "2")
      && err_msg
           (P.mcp_status_page ~keys:[ "a" ] ~selected:None
              ~cursor:(Some "x") ~limit:None)
         = Some "invalid cursor: x"
      && err_msg
           (P.mcp_status_page ~keys:[ "a" ] ~selected:None
              ~cursor:(Some "2") ~limit:None)
         = Some "cursor 2 exceeds total MCP servers 1"
      && P.mcp_http_origin "https://example.com:443/mcp"
         = Some "https://example.com"
      && P.mcp_http_origin "ftp://example.com/mcp" = None
      && P.mcp_status_detail None = "full"
      && err_msg
           (P.mcp_status_environment_gate ~thread_present:false
              ~server_name_present:false ~environment_present:true)
         = Some "environmentId requires serverName and threadId"
      && (let facts =
            {
              P.res_server = "codex_apps";
              res_origin_call_id = Some "call";
              res_environment_id = Some "env";
              res_meta = [];
              res_connector_id = None;
              res_target = None;
              res_thread_id = Some "t";
            }
          in
          err_msg (P.mcp_resource_read_decide facts)
          = Some
              "originCallId requires the unscoped codex_apps registration"
          && err_msg
               (P.mcp_resource_read_decide
                  {
                    facts with
                    res_environment_id = None;
                    res_meta = [ ("threadId", J.String "x") ];
                  })
             = Some "reserved resource read metadata key: threadId"
          && P.mcp_resource_read_decide
               { facts with res_environment_id = None }
             = Ok (`Thread, false, false, Some "call"))
      && P.with_mcp_tool_call_thread_id_meta
           (Some (J.Object [ ("a", J.int 1) ])) "t9"
         = Some
             (J.Object [ ("a", J.int 1); ("threadId", J.String "t9") ])
      && P.with_mcp_tool_call_thread_id_meta (Some (J.String "raw")) "t9"
         = Some (J.String "raw")
      && J.string_field "message"
           (P.mcp_operation_error (`Rmcp (-32000, "boom", None)))
         = Some "boom");
   check "config key paths, merge, clear, override metadata"
     (C.parse_key_path "a.\"b.c\".d" = Ok [ "a"; "b.c"; "d" ]
      && C.parse_key_path "sample@catalog" = Ok [ "sample@catalog" ]
      && C.parse_key_path "a..b"
         = Error "keyPath segments must not be empty"
      && C.parse_key_path "\"unterminated"
         = Error "unterminated quoted keyPath segment"
      && C.parse_key_path "  " = Error "keyPath must not be empty"
      && (match
            C.writable_key_path
              ~exact_requirement:(fun _ -> Some "model")
              "model"
          with
          | Error err ->
              C.config_manager_error_message err
              = "`model` is managed by requirements and cannot be changed"
              && C.config_manager_write_error_code err
                 = Some C.Config_requirement_readonly
          | Ok _ -> false)
      && (let root =
            J.Object
              [
                ( "features",
                  J.Object [ ("memories", J.Bool true) ] );
                ("model", J.String "m1");
              ]
          in
          (match
              C.apply_merge ~is_structured:(fun _ -> false)
                ~shell_env_switch:(fun _ _ _ -> false) root
                [ "features"; "memories" ]
                (Some (J.Object [ ("enabled", J.Bool false) ]))
                "upsert"
            with
           | Ok (merged, true) ->
               C.value_at_path merged [ "features"; "memories"; "enabled" ]
               = Some (J.Bool false)
           | _ -> false)
          && (match C.clear_path root [ "model" ] with
              | Ok (cleared, true) ->
                  C.value_at_path cleared [ "model" ] = None
              | _ -> false)
          && (match C.clear_path root [ "missing"; "deep" ] with
              | Ok (_, false) -> true
              | _ -> false))
      && C.override_message (`Project "/work/.codex")
         = "Overridden by project config: /work/.codex/config.toml"
      && C.override_metadata_decide ~user_value:(Some (J.int 1))
           ~effective_value:(Some (J.int 1))
           ~overriding_precedence:(Some 30) ~user_precedence:20
         = None
      && C.override_metadata_decide ~user_value:(Some (J.int 1))
           ~effective_value:(Some (J.int 2))
           ~overriding_precedence:(Some 30) ~user_precedence:20
         = Some ()
      && C.validate_config
           (J.Object [ ("approval_policy", J.String "untrusted") ])
         <> Ok ());
   check "config service gates and read transforms"
     (C.legacy_profile_gate ~segments:[ "profile" ] ~value_is_null:false
      <> Ok ()
      && C.legacy_profile_gate ~segments:[ "profile" ] ~value_is_null:true
         = Ok ()
      && C.network_proxy_null_preserves
           ~segments:[ "features"; "network_proxy" ] ~value_is_null:true
           ~broker_in_user:false ~broker_in_user_layer:false
           ~broker_in_effective:true
      && C.written_features_of_edit ~segments:[ "features" ]
           ~value:
             (Some
                (J.Object [ ("a", J.Bool true); ("b", J.Bool false) ]))
         = [ "a"; "b" ]
      && C.split_hook_trusted_hash "decl/content"
         = Some ("decl", "content")
      && C.split_hook_trusted_hash "plain" = None
      && (let config =
            C.config_read_effective_config
              (J.Object
                 [
                   ( "otel",
                     J.Object
                       [
                         ( "exporter",
                           J.Object
                             [
                               ( "otlp",
                                 J.Object
                                   [
                                     ( "headers",
                                       J.Object
                                         [
                                           ( "authorization",
                                             J.String "secret" );
                                         ] );
                                   ] );
                             ] );
                       ] );
                 ])
          in
          J.bool_field "allow_login_shell" config = Some true
          && C.value_at_path config
               [ "otel"; "exporter"; "otlp"; "headers"; "authorization" ]
             = Some (J.String "[redacted]"))
      && C.config_read_origins ~exclude_origins:(Some true) ~origins:[]
           ~apps_origins:[]
         = []
      && (match
            C.prepare_provider_edits ~required_provider:None
              ~provider_id:"p1" ~settings:[ ("base_url", Some "u") ]
          with
          | Ok edits ->
              List.map (fun (key, _, _) -> key) edits
              = [ "model_provider"; "model_providers.p1.base_url" ]
          | Error _ -> false)
      && (match
            C.prepare_provider_edits
              ~required_provider:(Some "other") ~provider_id:"p1"
              ~settings:[]
          with
          | Error err ->
              C.config_manager_write_error_code err
              = Some C.Config_requirement_readonly
          | Ok _ -> false));
   check "config processor reload, enablement, requirements mapping"
     (C.batch_write_reload_decide ~edit_key_paths:[ "model" ]
        ~reload_user_config:true
      = (false, false)
      && C.batch_write_reload_decide ~edit_key_paths:[]
           ~reload_user_config:true
         = (true, true)
      && C.batch_write_reload_decide ~edit_key_paths:[ "model"; "x" ]
           ~reload_user_config:false
         = (true, false)
      && List.length C.supported_experimental_feature_enablement = 19
      && (let kept, invalid =
            C.experimental_enablement_filter
              ~canonical_known:(fun key -> key <> "bogus")
              [ ("memories", true); ("bogus", true); ("unknown", true) ]
          in
          kept = [ ("memories", true) ]
          && invalid = [ "bogus"; "unknown" ])
      && C.experimental_enablement_decide ~enablement:[]
           ~changed:false ~migration_requested_on:false
           ~migration_was_enabled:false ~migration_now_enabled:false
         = `Short_circuit
      && (let state =
            {
              C.reload_generation = 1;
              reload_completed = false;
              guardian_refresh_pending = false;
            }
          in
          C.reload_begin state "unapplied" = (2, "all")
          && C.guardian_refresh_decide state "unapplied" = `Skip
          && C.guardian_refresh_decide state "all" = `Attempt
          && (C.guardian_refresh_outcome state (Error "x");
              state.C.guardian_refresh_pending)
          && (C.guardian_refresh_outcome state (Ok ());
              not state.C.guardian_refresh_pending))
      && C.reload_thread_attempt_decide ~attempt:3 ~promote_mcp:false
           `Stale
         = `Disable_ema
      && C.reload_thread_attempt_decide ~attempt:0 ~promote_mcp:false
           `Published
         = `Done
      && not
           (C.requirements_present ~has_requirements:false
              ~allowed_login_methods:[ "api"; "chatgpt" ])
      && C.requirements_present ~has_requirements:false
           ~allowed_login_methods:[ "api" ]
      && C.normalize_allowed_web_search_modes [ "live" ]
         = [ "live"; "disabled" ]
      && C.map_sandbox_mode_requirement "externalSandbox" = None
      && List.length C.hook_event_names = 14
      && J.string_field "message"
           (C.map_config_error
              (C.Write_error (C.Config_version_conflict, "stale")))
         = Some "stale");
   check "lib startup, shutdown state, warnings, sqlite recovery"
     (L.log_format_of_env_value (Some " JSON ") = "json"
      && L.log_format_of_env_value (Some "text") = "default"
      && L.runtime_options_default.L.plugin_startup_tasks = "start"
      && L.managed_daemon_active ~transport_is_unix_socket:true
           { L.runtime_options_default with managed_daemon = true }
      && not
           (L.managed_daemon_active ~transport_is_unix_socket:false
              { L.runtime_options_default with managed_daemon = true })
      && L.startup_config_decide ~is_untrusted_policy_error:true
           ~strict_config:false
         = `Fatal
      && L.graceful_signal_restart_enabled ~install_handler:true
           ~transport:"unixSocket"
      && not
           (L.graceful_signal_restart_enabled ~install_handler:true
              ~transport:"stdio")
      && (let state = L.shutdown_state_new () in
          L.shutdown_on_signal state "gracefulOnly" = `Begin_drain
          && L.shutdown_update state ~running_turns:2
               ~active_admissions:0
             = `Waiting_logged
          && L.shutdown_update state ~running_turns:2
               ~active_admissions:0
             = `Noop
          && L.shutdown_on_signal state "gracefulOnly"
             = `Already_requested
          && not state.L.shutdown_forced
          && L.shutdown_on_signal state "forceable"
             = `Already_requested
          && state.L.shutdown_forced
          && L.shutdown_update state ~running_turns:2
               ~active_admissions:1
             = `Finish)
      && (match
            L.project_config_warning [ ("/a/.codex", "untrusted") ]
          with
          | Some warning ->
              (match J.string_field "summary" warning with
               | Some summary ->
                   String.length summary > 50
                   && J.find "details" warning = Some J.Null
               | None -> false)
          | None -> false)
      && L.project_config_warning [] = None
      && L.sqlite_recovery_decide ~is_corruption:true
           ~already_attempted:false
         = `Backup_and_rebuild
      && L.sqlite_recovery_notice [] = None
      && L.analytics_rpc_transport "off" = "websocket");
   check "in-process delivery, routing, shutdown order"
     (L.default_in_process_channel_capacity = 128
      && L.channel_capacity_clamped 0 = 1
      && L.server_notification_requires_delivery
           ~client_name:"codex-tui" ~notification:"item/completed"
           ~item_payload:(Some "mcpToolCall") ~will_retry:None
           ~agent_delivery:None
      && not
           (L.server_notification_requires_delivery
              ~client_name:"other" ~notification:"item/completed"
              ~item_payload:(Some "mcpToolCall") ~will_retry:None
              ~agent_delivery:None)
      && L.server_notification_requires_delivery
           ~client_name:"codex_exec" ~notification:"error"
           ~item_payload:None ~will_retry:(Some false)
           ~agent_delivery:None
      && not
           (L.server_notification_requires_delivery
              ~client_name:"codex_exec" ~notification:"error"
              ~item_payload:None ~will_retry:(Some true)
              ~agent_delivery:None)
      && L.server_notification_requires_delivery ~client_name:"other"
           ~notification:"turn/completed" ~item_payload:None
           ~will_retry:None ~agent_delivery:None
      && L.mcp_progress_dropped
           ~notification:"item/mcpToolCall/progress" ~event_capacity:2
      && L.thread_permissions_roots ~workspace_roots:[ "/a"; "/b" ]
           ~profile_roots:[ "/b"; "/c" ]
         = [ "/a"; "/b"; "/c" ]
      && L.in_process_request_route ~duplicate_id:true
           ~processor_send:`Ok
         = `Reject_duplicate
      && L.in_process_request_route ~duplicate_id:false
           ~processor_send:`Full
         = `Answer_overloaded
      && L.in_process_notification_route `Full = `Drop_queue_full
      && L.in_process_outgoing_route ~kind:"notification"
           ~pending_match:false ~queue_state:`Full
           ~requires_delivery:true
         = `Park_pending_event
      && List.hd L.in_process_shutdown_steps = "dropPendingEvent"
      && L.statsig_surface "exec" = "exec"
      && L.in_process_thread_created_connections ~initialized:false
         = []);
   check "thread lifecycle unload, listener, resume merge"
     (L.unloading_policy ~is_active:false ~subscription:"observed"
        ~relay_only:false
      = Some "preserveSessionState"
      && L.unloading_policy ~is_active:false ~subscription:"observed"
           ~relay_only:true
         = None
      && L.unloading_policy ~is_active:true ~subscription:"unsubscribed"
           ~relay_only:false
         = None
      && L.unloading_deadline ~since:10 ~inactive_since:20 ~delay:5
         = 25
      && L.attach_created_decide ~pending_unload:false
           ~connection_count:0 ~uses_v2_runtime:false ~ephemeral:false
         = `Skip
      && L.attach_created_decide ~pending_unload:true
           ~connection_count:1 ~uses_v2_runtime:true ~ephemeral:false
         = `Wait_and_retry
      && L.listener_retention ~created:true ~is_v2_child:true
           ~ephemeral:false ~has_parent:true
         = "inheritFromAncestors"
      && L.eviction_outcome_decide `Busy = `Keep_listening
      && L.preserve_eviction_gate ~policy:"preserveSessionState"
           ~pending_responses:true ~mcp_guard_available:true
         = `Backoff
      && L.resume_items_view ~include_turns:false
           ~page_items_view:None
         = "notLoaded"
      && L.merge_turn_history [ ("a", 1); ("b", 2) ] ("a", 3)
         = [ ("b", 2); ("a", 3) ]
      && L.merge_active_turn_into_page ~sort_direction:"desc"
           [ ("a", 1) ] ("b", 2)
         = [ ("b", 2); ("a", 1) ]
      && L.merge_active_turn_into_page ~sort_direction:"asc"
           [ ("a", 1) ] ("b", 2)
         = [ ("a", 1); ("b", 2) ]
      && L.interrupt_stale_turns ~status:"idle"
           [ ("a", "inProgress"); ("b", "completed") ]
         = [ ("a", "interrupted"); ("b", "completed") ]
      && L.interrupt_stale_turns ~status:"active"
           [ ("a", "inProgress") ]
         = [ ("a", "inProgress") ]
      && L.chunks_of 2 [ 1; 2; 3; 4; 5 ] = [ [ 1; 2 ]; [ 3; 4 ]; [ 5 ] ]
      && err_msg
           (L.resume_final_gate ~pending_unload:true
              ~agent_shutdown:false ~connection_added:true
              ~thread_id:"t1")
         = Some
             "thread t1 is closing; retry thread/resume after the \
              thread is closed"));


  (* deepening round 6 (overall round 5): turn/message processors,
     outgoing message, mcp connection manager/rmcp client *)
  (let module T =
     Codex_appserver.Codex_appserver_turn_message_processor_semantics
   in
   let module O = Codex_appserver.Codex_appserver_outgoing_message_semantics in
   let module M =
     Codex_appserver.Codex_appserver_mcp_connection_rmcp_semantics
   in
   let err_msg = function
     | Error e -> J.string_field "message" e
     | Ok _ -> None
   in
   check_eq "deepening6 modules transcribed" "5"
     (string_of_int
        (List.length T.transcribed_modules
        + List.length O.transcribed_modules
        + List.length M.transcribed_modules));
   check_eq "deepening6 upstream lines transcribed" "10137"
     (string_of_int
        (List.fold_left (fun a (_, n) -> a + n) 0 T.transcribed_modules
        + List.fold_left (fun a (_, n) -> a + n) 0 O.transcribed_modules
        + List.fold_left (fun a (_, n) -> a + n) 0 M.transcribed_modules));
   check "turn image url and injected item validation"
     (T.is_remote_image_url "HTTPS://example.com/a.png"
      && not (T.is_remote_image_url "data:image/png;base64,AA")
      && err_msg
           (T.validate_user_input_image_urls
              [ T.Text_input "hi"; T.Inline_image "http://x/y" ])
         = Some T.remote_image_url_error
      && T.validate_user_input_image_urls [ T.Local_image "/tmp/a.png" ]
         = Ok ()
      && err_msg
           (T.validate_response_item_image_urls
              [
                T.Function_call_output_item
                  (Some [ T.Inline_image "https://x/y" ]);
              ])
         = Some T.remote_image_url_error
      && T.validate_response_item_image_urls [ T.Other_response_item ]
         = Ok ()
      && err_msg
           (T.parse_injected_items
              ~decode:(fun _ -> Error "bad shape")
              [ J.Null ])
         = Some "items[0] is not a valid response item: bad shape");
   check "turn input limit and tool output gates"
     (T.max_user_input_text_chars = 1048576
      && (match T.validate_v2_input_limit [ T.Text_input "abc" ] with
          | Ok () -> true
          | Error _ -> false)
      && J.string_field "message" (T.input_too_large_error 7)
         = Some
             "Input exceeds the maximum length of 1048576 characters."
      && err_msg
           (T.turn_start_tool_output_gate ~input_nonempty:true
              (Some
                 {
                   T.name = "n";
                   namespace = None;
                   kind = None;
                   output_is_text = true;
                   output_text_chars = 1;
                   retain = false;
                 }))
         = Some "`toolOutput` cannot be combined with nonempty `input`"
      && err_msg
           (T.turn_start_tool_output_gate ~input_nonempty:false
              (Some
                 {
                   T.name = "n";
                   namespace = None;
                   kind = Some "delegation";
                   output_is_text = false;
                   output_text_chars = 0;
                   retain = false;
                 }))
         = Some
             "`toolOutput.output` must be a string when `toolOutput.kind` \
              is `delegation` or `automation`");
   check "guardian, review target and settings gates"
     (T.guardian_review_gate ~listener_attached:true ~guardian_v3:true
        ~has_root_evidence:true
      = T.Guardian_rejected
          (Codex_appserver.Codex_appserver_core_small_module_semantics
           .invalid_request
             "Guardian V3 recorded review does not support rootEvidence")
      && T.guardian_review_gate ~listener_attached:false ~guardian_v3:false
           ~has_root_evidence:false
         = T.Guardian_connection_closed
      && (match
            T.review_request_from_target ~hint:(fun _ -> "hint")
              (T.Base_branch "  ")
          with
          | Error e ->
              J.string_field "message" e
              = Some "branch must not be empty"
          | Ok _ -> false)
      && (match
            T.review_request_from_target ~hint:(fun _ -> "hint")
              (T.Commit (" abc ", Some "  "))
          with
          | Ok (T.Commit ("abc", None), "hint") -> true
          | _ -> false)
      && err_msg
           (T.settings_combination_gate
              {
                T.method_name = "turn/start";
                has_disabled_plugin_ids = false;
                has_environment_override = false;
                has_approval_policy = false;
                has_approvals_reviewer = false;
                has_sandbox_policy = true;
                has_permissions = true;
                has_model = false;
                has_service_tier = false;
                has_effort = false;
                has_summary = false;
                has_collaboration_mode = false;
                has_personality = false;
              })
         = Some "`permissions` cannot be combined with `sandboxPolicy`");
   check "environment override decision table"
     (let explicit =
        T.build_environment_override ~cwd:None ~workspace_roots:None
          ~environment_requests:
            (Some
               [
                 {
                   T.environment_id = "remote";
                   cwd = Some "/r";
                   workspace_roots = [ "/r" ];
                 };
                 {
                   T.environment_id = "local";
                   cwd = Some "/l";
                   workspace_roots = [ "/l" ];
                 };
               ])
          ~thread_cwd:"/t" ~snapshot_cwd:"/s" ~snapshot_roots:None
          ~default_requests:(fun _ _ -> [])
      in
      explicit.T.legacy_fallback_cwd = Some "/l"
      && explicit.T.persisted_workspace_roots = None
      && T.replace_path_and_deduplicate [ "/a"; "/b"; "/a" ] "/a" "/c"
         = [ "/c"; "/b" ]);
   check "steer and interrupt decision tables"
     (J.string_field "message"
        (T.steer_not_submitted_error T.Steer_review_turn)
      = Some "cannot steer a review turn"
      && J.string_field "message"
           (T.steer_not_submitted_error
              (T.Steer_expected_mismatch ("a", "b")))
         = Some "expected active turn id `a` but found `b`"
      && T.interrupt_terminal_turn_id ~forwarded_turn_id:(Some "delegate")
           ~last_started_turn_id:(Some "outer")
           ~summary_turn_ids:[ "outer" ] ~last_terminal_turn_id:None
           "delegate"
         = Some "outer"
      && T.interrupt_terminal_turn_id ~forwarded_turn_id:None
           ~last_started_turn_id:None ~summary_turn_ids:[]
           ~last_terminal_turn_id:(Some "t1") "t1"
         = None
      && T.interrupt_decision ~listener_shutdown:false
           ~shutdown_drain_present:false ~listener_matches:true
           ~listener_active_turn_id:(Some "t1") ~turn_id:"t1"
           ~terminal_turn_id:(Some "t1") ~awaiting_review_delegate:false
           ~core_current_turn_id:(Some "t1") ~core_running:true
           ~pending_interrupt_ids:[]
         = T.Interrupt_submit);
   check "realtime existing call option order"
     (T.realtime_existing_call_unsupported
        ~include_startup_context:(Some true) ~has_prompt:true
        ~has_initial_items:true ~sideband_base_url:None ~call_id:None
        ~has_model:true ~has_delegation_ack_filler:true
      = Some "includeStartupContext"
      && T.realtime_existing_call_unsupported ~include_startup_context:None
           ~has_prompt:false ~has_initial_items:true
           ~sideband_base_url:(Some "wss://x")
           ~call_id:(Some "live_1") ~has_model:false
           ~has_delegation_ack_filler:false
         = None);
   check "message processor session and dispatch gates"
     (let session = T.connection_session_new "stdio" in
      not (T.session_initialized session)
      && err_msg
           (T.dispatch_gate ~initialized:false ~experimental_reason:None
              ~experimental_enabled:false)
         = Some "Not initialized"
      && (match
            T.session_initialize session
              {
                T.experimental_api = false;
                opt_out_methods = [ "account/gatewayOAuth/changed" ];
                app_server_client_name = "codex-tui";
                client_version = "1";
                request_attestation = true;
                client_mcp_extensions = [];
              }
          with
          | Ok () -> true
          | Error () -> false)
      && T.session_client_name session = Some "codex-tui"
      && err_msg (T.gateway_oauth_login_gate session)
         = Some
             "Gateway login requires account/gatewayOAuth/changed \
              notifications"
      && err_msg
           (T.reject_removed_permission_profile ~method_name:"turn/start"
              ~params:(J.Object [ ("permissionProfile", J.Null) ]))
         = Some
             "`permissionProfile` is no longer supported for `turn/start`; \
              use `permissions` with a named profile id instead"
      && T.turn_admission_class "TurnStart" = Some ("admit", true)
      && T.turn_admission_class "ThreadStart" = Some ("admit", false)
      && T.turn_admission_class "ModelList" = None
      && T.processor_for_request "TurnSteer" = Some "turn"
      && T.processor_for_request "ThreadPredictionRequest"
         = Some "methodNotFound"
      && List.length T.request_processor_table > 180);
   check "outgoing context registry and cancellation scopes"
     (let sender = O.sender_new () in
      let context =
        O.request_context_new ~connection_id:1 ~request_id:"7"
          ~method_name:"thread/search" ~span_trace:None
          ~parent_trace:(Some "parent")
      in
      not (O.register_request_context sender context)
      && O.request_trace_context sender 1 "7" = Some "parent"
      && O.search_cancellation_target sender ~streaming:true 1 "7" = None
      && Option.is_some
           (O.search_cancellation_target sender ~streaming:false 1 "7")
      && O.cancel_thread_sample_request sender 1 "7" = false
      && O.send_response sender ~connection_id:1 ~request_id:"7" = "main"
      && O.request_context_count sender = 0);
   check "outgoing human approval and verification ownership"
     (let sender = O.sender_new () in
      O.enable_human_approval_connection sender 2;
      O.enable_verification_connection sender 3;
      (match
         O.send_request_to_connections sender
           ~connection_ids:(Some [ 1; 2 ])
           ~method_name:"item/commandExecution/requestApproval"
           ~approval_kind:(Some "humanCommand") ~user_verification:false
           ~thread_id:(Some "t1") ~send_fails:false
       with
       | O.Request_sent (0, Some [ 2 ]) -> true
       | _ -> false)
      && O.take_connection_callback sender 1 0 = None
      && Option.is_some (O.take_connection_callback sender 2 0)
      && (match
            O.send_request_to_connections sender
              ~connection_ids:(Some [ 1 ])
              ~method_name:"item/commandExecution/requestApproval"
              ~approval_kind:(Some "humanCommand")
              ~user_verification:false ~thread_id:None ~send_fails:false
          with
          | O.Request_unsent 1 -> true
          | _ -> false)
      && (match
            O.send_request_to_connections sender
              ~connection_ids:(Some [ 1; 3 ])
              ~method_name:"mcpServer/elicitation/request"
              ~approval_kind:None ~user_verification:true
              ~thread_id:(Some "t1") ~send_fails:false
          with
          | O.Request_sent (2, Some [ 3 ]) -> true
          | _ -> false)
      && O.pending_requests_for_thread sender "t1" = []);
   check "outgoing pending order, cancel and notification plans"
     (let sender = O.sender_new () in
      let send thread =
        O.send_request_to_connections sender ~connection_ids:None
          ~method_name:"item/tool/requestUserInput" ~approval_kind:None
          ~user_verification:false ~thread_id:(Some thread)
          ~send_fails:false
      in
      ignore (send "t1");
      ignore (send "t2");
      ignore (send "t1");
      List.map
        (fun (r : O.server_request) -> r.O.id)
        (O.pending_requests_for_thread sender "t1")
      = [ 0; 2 ]
      && O.cancel_requests_for_thread sender "t1" ~has_error:true = 2
      && O.notify_client_error sender ~connection_id:9 ~id:1
           ~receiver_alive:true
         = O.Notified
      && O.notification_plan ~connection_ids:[] ~method_name:"thread/closed"
         = O.Notification_broadcast
      && O.notification_plan ~connection_ids:[ 1; 2 ]
           ~method_name:"item/mcpToolCall/progress"
         = O.Notification_targeted ([ 1; 2 ], true)
      && O.try_send_optional ~target_is_broadcast:false ~reserve_ok:true
           ~capacity_after:0
         = (false, false)
      && O.notification_wait_outcome ~queued:true ~write_completed:true);
   check "rmcp constants, backoff, discovery and initialize"
     (M.reconnect_backoff_secs 1 = 1
      && M.reconnect_backoff_secs 3 = 4
      && M.reconnect_backoff_secs 99 = 30
      && M.discovery_tags ~default_mode:"v20260728"
           ~transport:"streamableHttp"
         = [ ("protocol_flag_enabled", "true"); ("transport", "http") ]
      && M.discovery_tags ~default_mode:"legacy" ~transport:"stdio"
         = [ ("protocol_flag_enabled", "false"); ("transport", "stdio") ]
      && M.startup_duration_ms_for ~succeeded:false ~duration_ms:9 "ready"
         = None
      && M.startup_is_authentication_required
           (M.startup_outcome_of_error ~error:"Auth required: x"
              ~http_status:None ~transient_http:false
              ~authentication_required:false ~ema_source:false)
      && M.server_info_identity ~configured_name:"srv" ~advertised:None
         = ("srv", "")
      && M.server_info_identity ~configured_name:"srv"
           ~advertised:(Some ("real", "2"))
         = ("real", "2")
      && M.initialize_capabilities
           ~extensions:
             [
               (M.mcp_network_policy_meta_capability, J.Object []);
               ("example/ext", J.Object []);
               ("bad/ext", J.String "x");
             ]
         = ([ M.mcp_network_policy_meta_capability ], [ "example/ext" ])
      && M.strip_untrusted_connector_meta
           [ ("connector_id", J.String "c"); ("keep", J.int 1) ]
         = [ ("keep", J.int 1) ]);
   check "rmcp provenance, credentials and server name"
     (let tool =
        {
          M.name = "tool";
          connector_id = Some "c1";
          description = Some "Does things";
          plugin_display_names = [];
        }
      in
      M.add_plugin_provenance_to_tool tool [ "alpha"; "beta" ];
      tool.M.description
      = Some
          "Does things. This tool is part of plugins `alpha`, `beta`."
      && tool.M.plugin_display_names = [ "alpha"; "beta" ]
      && (match
            M.plugin_provenance_note
              [ String.make 2000 'x' ]
          with
          | Some "This tool is part of 1 plugin." -> true
          | _ -> false)
      && M.resolve_bearer_token ~server_name:"srv"
           ~env_var:(Some "TOKEN") ~executor_only:true ~env_value:None
         = M.Bearer_error
             "MCP server 'srv' requires executor-side environment \
              credential resolution; update the executor to a version \
              that supports it (host fallback is disabled)"
      && M.resolve_bearer_token ~server_name:"srv" ~env_var:None
           ~executor_only:true ~env_value:None
         = M.Bearer_none
      && M.validate_mcp_server_name "srv-1.example/x" = Ok ()
      && (match M.validate_mcp_server_name "bad name" with
          | Error _ -> true
          | Ok () -> false));
   check "mcp connection reuse, retry and catalog decisions"
     (M.retry_due ~has_reconnect:false ~has_ema:false ~cancelled:false
        ~retryable_failed:true ~retries:0 ~elapsed_secs:0
      && not
           (M.retry_due ~has_reconnect:false ~has_ema:false
              ~cancelled:false ~retryable_failed:true ~retries:3
              ~elapsed_secs:3)
      && M.accepts_cached_tools ~is_codex_apps:false ~readiness:"catalog"
           ~tools:[ (true, false) ] ~dormant:true
      && not
           (M.accepts_cached_tools ~is_codex_apps:false
              ~readiness:"connection" ~tools:[] ~dormant:false)
      && M.reusable_client_decision ~same_connection_config:true
           ~startup_complete:true ~client_ok:true ~client_closed:false
           ~identity_equal:true ~desired_credentials_known:true
           ~live_credentials_present:true ~credentials_match:true
         = false
      && M.defer_startup_decision ~policy:"deferCachedServers"
           ~can_defer_stdio:false ~has_previous:true
           ~selected_plugin:false ~has_current_cached_catalog:true
      && M.listed_catalog_source ~startup_complete:false ~has_cached:true
           ~client_ok:false ~is_codex_apps:false
         = "cached");
   check "mcp tool filter, call validation and timeout"
     (let filter =
        {
          M.enabled_tools = Some [ "a"; "b" ];
          disabled_tools = [ "b" ];
        }
      in
      M.filter_tool_names filter [ "a"; "b"; "c" ] = [ "a" ]
      && M.tool_filter_allows
           { M.enabled_tools = None; disabled_tools = [] } "anything"
      && (match
            M.resolve_tool_call_server ~server:"srv" ~tool:"a"
              ~environment_id:(Some "env1") ~scoped_found:true
              ~unscoped_found:false ~catalog_found:false
              ~actual_environment:"env2" ~tool_allowed:true
          with
          | Error
              "MCP server `srv` is running in environment `env2`, \
               expected `env1`" ->
              true
          | _ -> false)
      && M.effective_tool_timeout (Some 10) (Some 3) = Some 3
      && M.call_tool_client_action ~wait_for_server:false
           ~ready_client:false ~client_closed:false
         = "notConnected"
      && M.strip_host_owned_meta
           [ ("openai/entitlementContext", J.int 1); ("keep", J.int 2) ]
         = [ ("keep", J.int 2) ]);
   check "mcp make client gates and reconnect state"
     (M.make_client_gate ~server_name:"srv" ~executor_only:true
        ~local_environment:true ~transport:"streamableHttp"
        ~has_env_headers_or_helper:false ~has_hook:false
        ~environment_remote:false ~has_auth_provider:false
        ~authorized_transport:true ~auth_kind:"oauth"
        ~has_oauth_config:false ~has_runtime_auth:false
        ~has_ema_auth:false ~has_explicit_authorization:false
      = M.Make_rejected
          "executor-discovered MCP server 'srv' requires a remote HTTP \
           transport without host environment headers or helpers"
      && M.redirect_mode ~has_auth_provider:false ~has_hook:true
           ~is_agent_plugin:true
         = "disabled"
      && (let state = M.reconnect_state_new () in
          M.reconnect_decision state ~now:0 = M.Reconnect_start
          && not
               (M.reconnect_finish state ~now:10 ~succeeded:false
                  ~error:(Some "boom"))
          && M.reconnect_decision state ~now:10 = M.Reconnect_none
          && M.reconnect_decision state ~now:11 = M.Reconnect_start
          && M.reconnect_finish state ~now:11 ~succeeded:true ~error:None
          && state.M.consecutive_failures = 0)));

  (* deepening round 7 (overall round 6): protocol v2/item,
     v2/thread, bespoke event handling *)
  (let module I =
     Codex_appserver.Codex_appserver_protocol_v2_item_semantics
   in
   let module T =
     Codex_appserver.Codex_appserver_protocol_v2_thread_semantics
   in
   let module B =
     Codex_appserver.Codex_appserver_bespoke_event_handling_semantics
   in
   check_eq "deepening7 modules transcribed" "3"
     (string_of_int
        (List.length I.transcribed_modules
        + List.length T.transcribed_modules
        + List.length B.transcribed_modules));
   check_eq "deepening7 upstream lines transcribed" "8872"
     (string_of_int
        (List.fold_left (fun a (_, n) -> a + n) 0 I.transcribed_modules
        + List.fold_left (fun a (_, n) -> a + n) 0 T.transcribed_modules
        + List.fold_left (fun a (_, n) -> a + n) 0 B.transcribed_modules));
   check "item approval decisions fail closed"
     (I.command_decision_of_core_review "Approved" = Some "accept"
      && I.command_decision_of_core_review "ApprovedMcpPolicyAmendment"
         = Some "decline"
      && I.command_decision_of_core_review "TimedOut" = Some "decline"
      && I.command_decision_of_core_review "Abort" = Some "cancel"
      && I.command_decision_to_wire "decline" None = J.String "decline"
      && I.file_change_approval_decision_variants
         = [ "accept"; "acceptForSession"; "decline"; "cancel" ]);
   check "item command action and envelope rules"
     (I.join_cwd "/work" "src/main.rs" = "/work/src/main.rs"
      && I.join_cwd "/work" "/abs/x" = "/abs/x"
      && I.completed_at_ms_of_event 0 = None
      && I.completed_at_ms_of_event 42 = Some 42
      && (let d =
            I.image_saved_path_decision ~saved_path:(Some "rel/img.png")
              ~saved_path_uri:None ~is_native:true
          in
          d.I.saved_path = None
          && d.I.saved_path_display = Some "rel/img.png")
      && (let d =
            I.image_saved_path_decision ~saved_path:(Some "/abs/img.png")
              ~saved_path_uri:None ~is_native:true
          in
          d.I.saved_path = Some "/abs/img.png"));
   check "item payload variants and core conversion"
     (List.length I.thread_item_payload_variants = 19
      && I.thread_item_payload_fields "contextCompaction" = Some [ "id" ]
      && I.payload_id_source "webSearch" = Some "innerItem"
      && I.payload_id_source "plan" = Some "id"
      && (match I.core_item_conversion "CommandExecution" with
          | Some c -> c.I.variant = "commandExecution"
          | None -> false)
      && (match I.core_item_conversion "FileChange" with
          | Some c -> c.I.variant = "fileChange"
          | None -> false)
      && I.aggregated_output_of_core (Some "") = None
      && I.file_change_status_of_core None = "inProgress"
      && not (I.mcp_app_context_present None)
      && I.guardian_approval_review_status_variants
         = [ "inProgress"; "approved"; "denied"; "timedOut"; "aborted" ]
      && I.collab_agent_state_message "running" (Some "x") = None
      && I.collab_agent_state_message "errored" (Some "boom")
         = Some "boom");
   check "item dynamic tool result discrimination"
     (I.dynamic_tool_result_classify ~success:true
        ~content_items:(Some (J.Array [])) ~structured_content:None
        ~error_message:None
      = I.Result_content_items
      && I.dynamic_tool_result_classify ~success:false
           ~content_items:None ~structured_content:None
           ~error_message:(Some "no")
         = I.Result_error
      && (match
            I.dynamic_tool_result_classify ~success:true
              ~content_items:None ~structured_content:None
              ~error_message:(Some "no")
          with
          | I.Result_rejected msg ->
              msg = "a dynamic tool error requires success: false"
          | _ -> false)
      && (match
            I.dynamic_tool_result_classify_json
              (J.Object
                 [
                   ("success", J.Bool true);
                   ("contentItems", J.Array []);
                   ("structuredContent", J.Object []);
                 ])
          with
          | I.Result_rejected _ -> true
          | _ -> false)
      && I.user_input_is_blocking_of_wire None
      && I.dynamic_tool_call_params_fields
         = [
             "supportedResultFormat"; "threadId"; "turnId"; "callId";
             "namespace"; "tool"; "arguments";
           ]
      && I.strip_experimental_fields
           [ ("additionalPermissions", J.Object []); ("kind", J.String "command") ]
         = [ ("additionalPermissions", J.Null); ("kind", J.String "command") ]);
   check "thread params experimental and double option"
     (List.assoc_opt "approvalPolicy" T.thread_start_params_experimental
      = Some "nested"
      && List.assoc_opt "approvalPolicy" T.thread_resume_params_experimental
         = Some "nested"
      && List.assoc_opt "approvalPolicy" T.thread_fork_params_experimental
         = Some "nested"
      && T.double_option_of_json (J.Object []) "serviceTier" = T.Absent
      && T.double_option_of_json
           (J.Object [ ("serviceTier", J.Null) ]) "serviceTier"
         = T.Clear
      && T.path_of_wire (Some "") = None
      && T.bool_field_wire ~field:"excludeTurns" false = None
      && T.bool_field_wire ~field:"excludeTurns" true = Some (J.Bool true)
      && T.instruction_source_path_uris
           ~to_uri:(fun s -> if s = "bad" then None else Some s)
           [ "ok"; "bad"; "ok2" ]
         = [ "ok"; "ok2" ]);
   check "thread list, status and paging shapes"
     (T.cwd_filter_of_json (J.String "/a") = Some (T.Cwd_one "/a")
      && T.cwd_filter_of_json (J.Array [ J.String "/a"; J.String "/b" ])
         = Some (T.Cwd_many [ "/a"; "/b" ])
      && List.mem "vscode" T.thread_source_kind_variants
      && List.mem "sectionId" T.thread_list_params_fields
      && List.mem "useStateDbOnly" T.thread_list_params_fields
      && T.thread_status_variants
         = [
             ("notLoaded", []); ("idle", []); ("systemError", []);
             ("active", [ "activeFlags" ]);
           ]
      && T.items_list_cursor_of_json (J.String "opaque")
         = Some (T.Cursor_opaque "opaque")
      && T.items_list_cursor_of_json
           (J.Object
              [ ("type", J.String "item"); ("itemId", J.String "i1") ])
         = Some (T.Cursor_anchor_item "i1")
      && T.thread_item_times_of_entry ~item_started:(Some 1)
           ~item_completed:None ~entry_started:(Some 2)
           ~entry_completed:(Some 3) ~output_deferred:false
           ~turn_id:"t" ~item_id:"i"
         = Ok (Some 1, Some 3)
      && (match
            T.thread_item_times_of_entry ~item_started:None
              ~item_completed:None ~entry_started:None
              ~entry_completed:None ~output_deferred:true ~turn_id:"t"
              ~item_id:"i"
          with
          | Error msg ->
              msg = "output for item i in turn t is deferred"
          | Ok _ -> false)
      && T.required_nullable_of_json (J.Object []) "sectionId"
         = Error "missing field `sectionId`"
      && T.required_nullable_of_json
           (J.Object [ ("sectionId", J.Null) ]) "sectionId"
         = Ok None
      && T.thread_memory_mode_as_str "enabled" = Some "enabled");
   check "bespoke dispatch classification"
     (B.dispatch_of_event "TurnDiff" = B.Notify "TurnDiffUpdated"
      && B.dispatch_of_event "PlanUpdate" = B.Notify "TurnPlanUpdated"
      && B.dispatch_of_event "ExecCommandBegin" = B.Deprecated_noop
      && B.dispatch_of_event "ViewImageToolCall" = B.Noop
      && B.dispatch_of_event "ThreadGoalUpdated"
         = B.Notify_global "ThreadGoalUpdated"
      && B.dispatch_of_event "SomethingElse" = B.Noop
      && B.finishes_latest_turn ~event:"TurnComplete"
           ~last_started_turn_id:(Some "new") ~event_turn_id:"old"
         = false
      && B.finishes_latest_turn ~event:"TurnAborted"
           ~last_started_turn_id:None ~event_turn_id:"t"
      && B.turn_started_defaults
         = [
             ("items", "[]"); ("itemsView", "notLoaded");
             ("status", "inProgress");
           ]);
   check "bespoke guardian synthesis"
     (B.assessment_turn_id ~assessment_turn_id:"" ~event_turn_id:"ev"
      = "ev"
      && B.guardian_completion_status "Aborted" = Some "declined"
      && B.guardian_completion_status "TimedOut" = Some "failed"
      && B.guardian_completion_status "Approved" = None
      && B.strict_review_required ~status:"InProgress"
           ~review_reason:(Some "ElevatedRisk")
      && not
           (B.strict_review_required ~status:"Approved"
              ~review_reason:(Some "ElevatedRisk"))
      && B.guardian_start_decision ~assessment_starts_command:true
           ~has_pending_command:true ~already_in_progress:false
      && not
           (B.guardian_start_decision ~assessment_starts_command:true
              ~has_pending_command:true ~already_in_progress:true)
      && not (B.guardian_complete_decision ~in_progress_started_at_ms:None)
      && B.item_started_should_emit ~item_kind:"CommandExecution"
           ~already_in_progress:true
         = false
      && B.dynamic_tool_request_of_item_start "DynamicToolCall"
         = Some "structuredContent"
      && B.completed_watch_removal ("SubAgentActivity", "Interrupted")
         = Some "agentThreadId");
   check "bespoke turn completion and errors"
     (B.turn_complete_outcome ~has_last_error:true = ("failed", false)
      && B.turn_complete_outcome ~has_last_error:false
         = ("completed", true)
      && B.turn_completed_items_view ~has_last_agent_message:true
         = "summary"
      && B.token_count_notifications ~has_info:true ~has_rate_limits:true
         = [ "ThreadTokenUsageUpdated"; "AccountRateLimitsUpdated" ]
      && B.token_count_notifications ~has_info:false
           ~has_rate_limits:true
         = [ "AccountRateLimitsUpdated" ]
      && B.record_last_error_decision ~summary_present:true
      && not (B.error_notification_decision ~affects_turn_status:false)
      && B.pending_interrupts_answered
           ~pending:[ ("t1", "r1"); ("t2", "r2") ] ~event_turn_id:"t1"
         = [ "r1" ]);
   check "bespoke approval and elicitation responses"
     (B.file_change_review_decision "acceptForSession"
      = Some "approvedForSession"
      && B.file_change_op_of_decision "abort" = "CancelPatchApproval"
      && B.command_review_decision "decline"
         = Some "denied:rejected by user"
      && B.elicitation_action_of_result B.Client_turn_transition_error
         = "cancel"
      && B.elicitation_action_of_result B.Client_other_error = "decline"
      && B.elicitation_is_mcp_tool_approval ~request_kind:"Form"
           ~meta_approval_kind:(Some "mcp_tool_call")
      && B.stamp_cancellation_reason ~mcp_tool_approval:true
           ~interrupted:true ~action:"cancel"
      && B.user_input_answers_decision B.Client_turn_transition_error
         = `Abandon
      && B.user_input_answers_decision B.Client_other_error
         = `Empty_answers);
   check "bespoke permissions response decisions"
     (B.permissions_decision_of_result B.Client_turn_transition_error
        ~scope:"turn" ~strict_auto_review:None ~localize_ok:true
      = B.Permissions_abandon
      && B.permissions_decision_of_result B.Client_ok ~scope:"session"
           ~strict_auto_review:(Some true) ~localize_ok:true
         = B.Permissions_empty_grant
      && B.permissions_decision_of_result B.Client_ok ~scope:"session"
           ~strict_auto_review:(Some false) ~localize_ok:true
         = B.Permissions_grant ("session", false)
      && B.permissions_decision_of_result B.Client_ok ~scope:"turn"
           ~strict_auto_review:(Some true) ~localize_ok:true
         = B.Permissions_grant ("turn", true)
      && B.permissions_decision_of_result B.Client_ok ~scope:"turn"
           ~strict_auto_review:None ~localize_ok:false
         = B.Permissions_invalid_paths
      && B.exec_approval_params_blanked ~has_network_context:true
      && B.network_closed_channel_abandon ~channel_closed:true
           ~still_pending:false));

  (* deepening round 8: thread_processor + protocol common, the last
     generic-note Partial modules *)
  (let module P =
     Codex_appserver.Codex_appserver_thread_main_processor_semantics
   in
   let module C =
     Codex_appserver.Codex_appserver_protocol_common_semantics
   in
   check_eq "deepening8 modules transcribed" "2"
     (string_of_int
        (List.length P.transcribed_modules
        + List.length C.transcribed_modules));
   check_eq "deepening8 upstream lines transcribed" "12197"
     (string_of_int
        (List.fold_left (fun a (_, n) -> a + n) 0 P.transcribed_modules
        + List.fold_left (fun a (_, n) -> a + n) 0 C.transcribed_modules));
   check "common definition tables complete"
     (List.length C.client_request_defs = 200
      && List.length C.server_request_defs = 10
      && List.length C.server_notification_defs = 90
      && C.client_notification_defs = [ ("Initialized", "initialized", None) ]
      && (match C.client_request_by_wire "thread/start" with
          | Some d ->
              d.C.variant = "ThreadStart" && d.C.inspect_params
              && d.C.experimental_reason = None
          | None -> false)
      && (match C.server_request_by_wire "applyPatchApproval" with
          | Some d -> d.C.s_variant = "ApplyPatchApproval"
          | None -> false)
      && (match C.server_notification_by_wire "account/login/completed" with
          | Some d -> d.C.n_variant = "AccountLoginCompleted"
          | None -> false));
   check "common auth mode and experimental gates"
     (C.message_board_client_name = "codex_message_board"
      && C.auth_mode_of_wire "chatgptAuthTokens" = Some "ChatgptAuthTokens"
      && C.auth_mode_of_wire "apikey" = Some "ApiKey"
      && C.has_chatgpt_account "PersonalAccessToken"
      && not (C.has_chatgpt_account "AgentIdentity")
      && C.uses_codex_backend "Headers"
      && not (C.uses_codex_backend "BedrockApiKey")
      && List.mem "environment/add" C.experimental_client_wires
      && List.mem "thread/settings/updated"
           C.experimental_notification_wires
      && not (List.mem "thread/goal/updated" C.experimental_notification_wires)
      && List.length C.experimental_method_entries = 200);
   check "common serialization scope resolution"
     (let resolve wire ~field ~optional_field ~path =
        match C.client_request_by_wire wire with
        | Some d ->
            C.resolve_serialization_scope d ~field ~optional_field ~path
        | None -> C.Scope_none
      in
      resolve "thread/section/move" ~field:"t1" ~optional_field:None
        ~path:None
      = C.Thread "t1"
      && resolve "thread/resume" ~field:"" ~optional_field:None
           ~path:(Some "/tmp/r.jsonl")
         = C.Thread_path "/tmp/r.jsonl"
      && resolve "thread/resume" ~field:"" ~optional_field:None ~path:None
         = C.Thread ""
      && resolve "initialize" ~field:"" ~optional_field:None ~path:None
         = C.Scope_none
      && (match C.client_request_by_wire "config/value/write" with
          | Some d ->
              C.serialization_global_key d = Some "config"
              && not (C.has_generated_payload_from d)
          | None -> false));
   check "common jsonrpc conversion and envelope"
     (C.client_request_jsonrpc_object ~id:(J.int 1) ~method_:"thread/start"
        ~params:None
      = J.Object [ ("id", J.int 1); ("method", J.String "thread/start") ]
      && C.payload_into_client_response_variant "FsReadFileBytes"
         = Some "FsReadFile"
      && C.payload_into_client_response_variant "InterruptConversation" = None
      && C.server_response_method_of_json (J.Object []) = "<unknown>"
      && C.fuzzy_file_search_params_fields
         = [ "query"; "roots"; "cancellation_token" ]
      && C.envelope_emitted_at_ms_of_json
           (C.envelope_json
              ~notification_fields:[ ("method", J.String "error") ]
              ~emitted_at_ms:(Some 42))
         = Some 42
      && C.envelope_emitted_at_ms_of_json (J.Object []) = None);
   check "thread processor constants and page sizes"
     (P.thread_list_page_size None = 25
      && P.thread_list_page_size (Some 0) = 1
      && P.thread_list_page_size (Some 500) = 100
      && P.thread_turns_page_size None = 25
      && P.thread_items_page_size (Some 101) = 100
      && P.thread_search_occurrences_page_size None = 50
      && P.thread_search_occurrences_page_size (Some 999) = 250
      && List.length P.dispatch_table = 33
      && P.thread_read_deprecation ~include_turns:true
           ~history_mode:"paginated"
      && not
           (P.thread_read_deprecation ~include_turns:false
              ~history_mode:"paginated"));
   check "thread dynamic tool validation"
     (let tool name =
        { P.tool_name = name; defer_loading = false; input_schema_ok = true }
      in
      P.validate_dynamic_tools [ P.Function_tool (tool "ok_tool-1") ] = Ok ()
      && (match P.validate_dynamic_tools [ P.Function_tool (tool "mcp__x") ] with
          | Error "dynamic tool name is reserved: mcp__x" -> true
          | _ -> false)
      && (match
            P.validate_dynamic_tools
              [ P.Function_tool (tool "a"); P.Function_tool (tool "a") ]
          with
          | Error "duplicate dynamic tool name: a" -> true
          | _ -> false)
      && (match
            P.validate_dynamic_tools
              [
                P.Namespace_tool
                  {
                    namespace_name = "web";
                    namespace_description = "d";
                    namespace_tools = [ tool "a" ];
                  };
              ]
          with
          | Error msg ->
              msg
              = "dynamic tool namespace collides with a reserved Responses \
                 API namespace: web"
          | Ok () -> false)
      && (match
            P.validate_dynamic_tools
              [
                P.Function_tool
                  {
                    P.tool_name = "a";
                    defer_loading = true;
                    input_schema_ok = true;
                  };
              ]
          with
          | Error "deferred dynamic tool must include a namespace: a" -> true
          | _ -> false));
   check "thread resume mismatch and merge decisions"
     (let req =
        {
          P.model = Some "m2";
          model_provider = None;
          service_tier = None;
          cwd = None;
          approval_policy = None;
          approvals_reviewer = None;
          sandbox = Some "danger-full-access";
          permissions_present = true;
          personality = None;
          config_present = true;
          base_instructions_present = false;
          developer_instructions_present = false;
        }
      in
      let snap =
        {
          P.active_model = "m1";
          active_model_provider = "openai";
          active_service_tier = None;
          selected_service_tier = None;
          active_cwd = "/work";
          active_approval_policy = "on-request";
          active_approvals_reviewer = "user";
          active_sandbox_label = "external-sandbox";
          active_permission_profile = "prof";
          active_personality = None;
        }
      in
      P.collect_resume_override_mismatches req snap
      = [
          "model requested=m2 active=m1";
          "permissions override was provided and ignored while running; \
           active=prof";
          "config overrides were provided and ignored while running";
        ]
      && P.merge_persisted_resume_decision ~typesafe_provider:false
           ~request_keys:[ "model" ] ~has_model_override:true
         = (true, false)
      && P.apply_persisted_permission_decision
           ~has_permission_override:false
           ~request_keys:[ "sandbox_workspace_write.network_access" ]
         = (true, false)
      && P.has_model_resume_override ~typesafe_model:false
           ~typesafe_provider:false ~request_keys:[ "model_reasoning_effort" ]);
   check "thread list search and relation validation"
     (P.parse_thread_list_ids_gate ~kind:"included" 101
      = Error "includedThreadIds accepts at most 100 entries"
      && P.relation_filter_decision ~parent:true ~ancestor:true
           ~attached:false ~attached_supported:true ~include_attached:false
         = Error "parentThreadId and ancestorThreadId are mutually exclusive"
      && P.relation_filter_decision ~parent:false ~ancestor:false
           ~attached:false ~attached_supported:false ~include_attached:true
         = Ok P.Include_attached
      && P.default_sort_direction "sectionPosition" = "asc"
      && P.default_sort_direction "createdAt" = "desc"
      && P.backwards_cursor_section ~position:(Some 3) ~direction:"desc"
           ~thread_id:"t1"
         = Some "2|t1"
      && P.backwards_cursor_timestamp_ms ~timestamp_ms:100 ~direction:"asc"
         = 101
      && P.thread_search_term ~streaming:false "  hi " = Ok "hi"
      && P.thread_search_term ~streaming:false "  "
         = Error "thread/search requires a non-empty searchTerm");
   check "thread archive metadata section shell gates"
     (P.archive_order "root" [ "a"; "b"; "c" ] = [ "root"; "c"; "b"; "a" ]
      && P.archive_prepare_order [ "root"; "a"; "b" ] = [ "root"; "b"; "a" ]
      && P.elicitation_response 2 = (2, true)
      && P.normalize_thread_name "  " = Error "thread name must not be empty"
      && P.git_info_gate ~sha:None ~branch:None ~origin_url:None
         = Error "gitInfo must include at least one field"
      && P.metadata_project_update (Some "") = Some None
      && P.normalize_git_field ~name:"gitInfo.sha" (Some (Some " abc "))
         = Ok (Some (Some "abc"))
      && P.section_move_gate ~section_id:None ~before_thread_id_present:true
         = Error "beforeThreadId requires a non-null sectionId"
      && P.shell_command_gate "  " = Error "command must not be empty"
      && (match P.shell_timeout_gate (Some (-1)) with
          | Error msg ->
              msg
              = "thread/shellCommand timeoutMs must be non-negative, got -1"
          | Ok _ -> false)
      && P.thread_revert_gate ~ephemeral:true ~history_mode:"paginated"
         = Error "ephemeral threads do not support thread/revert");
   check "thread turns and terminals pagination"
     ((match
        P.paginate_thread_turns [ "t1"; "t2"; "t3" ] ~anchor:None
          ~limit:(Some 2) ~direction:"desc"
      with
      | Ok page ->
          page.P.page_turn_ids = [ "t3"; "t2" ]
          && page.P.next_cursor
             = Some "{\"turnId\":\"t2\",\"includeAnchor\":false}"
          && page.P.backwards_cursor
             = Some "{\"turnId\":\"t3\",\"includeAnchor\":true}"
      | Error _ -> false)
     && (match
           P.paginate_thread_turns [ "t1" ]
             ~anchor:(Some ("gone", false)) ~limit:None ~direction:"asc"
         with
         | Error "invalid cursor: anchor turn is no longer present" -> true
         | _ -> false)
     && P.paginate_background_terminals [ "1"; "5"; "9" ]
          ~cursor:(Some "5") ~limit:(Some 1)
        = Ok ([ "9" ], None)
     && P.normalize_turn_status ~thread_active:false
          ~turn_status:"inProgress"
        = "interrupted"
     && P.normalize_turn_status ~thread_active:true ~turn_status:"inProgress"
        = "inProgress");
   check "thread error mapping and stored defaults"
     (P.unsupported_thread_store_operation "projects"
      = ("method_not_found", "projects is not supported yet")
      && P.core_thread_write_error ~operation:"archive" "thread_not_found"
         = ("invalid_request", "thread not found: ")
      && P.not_materialized_error ~surface:"turns_list" "t1"
         = "thread t1 is not materialized yet; thread/turns/list is \
            unavailable before first user message"
      && P.model_provider_fallback ~stored:"" ~fallback:"openai" = "openai"
      && P.display_thread_title ~mode:"legacy" ~preview:"hi"
           ~stored:(Some "hi")
         = None
      && P.display_thread_title ~mode:"paginated" ~preview:"hi"
           ~stored:(Some "hi")
         = Some "hi"
      && P.defer_images_effective ~requested:true ~is_nfs:(Some true) = false
      && P.thread_items_read_gate 0
         = Error "itemIds must contain 1 to 100 IDs"
      && P.thread_start_gate ~isolated_dynamic_tools:false ~has_base:false
           ~has_developer:false ~paginated_requested:false
           ~supports_paginated:false ~sandbox_present:true
           ~permissions_present:true ~project_id:None
         = Error "`permissions` cannot be combined with `sandbox`"));


  (* deepening round 9: remote-control transport Partial modules +
     protocol v2 wire rules; census verdicts clear app-server-
     transport, app-server-client and protocol v2/tests.rs *)
  (let module R =
     Codex_appserver.Codex_appserver_remote_control_transport_semantics
   in
   let module W =
     Codex_appserver.Codex_appserver_protocol_v2_wire_semantics
   in
   check_eq "deepening9 modules transcribed" "12"
     (string_of_int (List.length R.transcribed_modules));
   check_eq "deepening9 upstream lines transcribed" "5616"
     (string_of_int
        (List.fold_left (fun a (_, n) -> a + n) 0 R.transcribed_modules));
   check "remote control url normalization"
     ((match
        R.normalize_remote_control_url "https://chatgpt.com/backend-api"
      with
      | Ok t ->
          t.R.websocket_url
          = "wss://chatgpt.com/backend-api/wham/remote/control/server"
          && t.R.enroll_url
             = "https://chatgpt.com/backend-api/wham/remote/control/server/enroll"
          && t.R.pair_status_url
             = "https://chatgpt.com/backend-api/wham/remote/control/server/pair/status"
      | Error _ -> false)
     && (match
           R.normalize_remote_control_url "http://localhost:8080/backend-api"
         with
         | Ok t ->
             t.R.websocket_url
             = "ws://localhost:8080/backend-api/wham/remote/control/server"
         | Error _ -> false)
     && (match R.normalize_remote_control_url "https://example.com/backend-api" with
         | Error (R.Invalid_input, msg) ->
             msg
             = "invalid remote control URL \
                `https://example.com/backend-api`; expected HTTPS URL for \
                chatgpt.com or chatgpt-staging.com, or HTTP/HTTPS URL for \
                localhost"
         | _ -> false)
     && (match
           R.normalize_remote_control_url "https://chatgpt.com.evil.com/x"
         with
         | Error _ -> true
         | Ok _ -> false));
   check "remote control desired state and enable transitions"
     (R.desired_from_persisted (Some true) = R.Enabled (Some true)
     && R.desired_from_persisted (Some false) = R.Disabled
     && R.desired_from_persisted None = R.Disabled
     && R.startup_desired_state R.Resolve_persisted = R.Unknown
     && R.startup_desired_state R.Enabled_ephemeral = R.Enabled None
     && R.resolve_persisted_decision ~policy:R.Disabled_by_requirements
          ~state:R.Unknown ~state_db_present:true
        = R.Resolve_managed_disabled
     && R.enable_transition ~policy:R.Allowed ~state_db_present:true
          ~auth_current:true ~state:(R.Enabled (Some true))
          ~persistence_preference:None ~connection_status:"disabled"
        = Ok (R.Enabled (Some true), false, Some "connecting")
     && R.enable_transition ~policy:R.Disabled_by_requirements
          ~state_db_present:true ~auth_current:true ~state:R.Unknown
          ~persistence_preference:None ~connection_status:"disabled"
        = Error R.Enable_disabled_by_requirements
     && R.status_with_connection ~status:"connected"
          ~environment_id:(Some "env") ~next_status:"disabled"
        = ("disabled", None, true));
   check "remote control segment reassembly"
     (let chunk id data =
        {
          R.client_id = "c1";
          stream_id = Some "s1";
          seq_id = Some 7;
          segment_id = id;
          segment_count = 2;
          message_size_bytes = 7;
          message_chunk_base64 = data;
        }
      in
      (* "{\"a\":1}" split as eyJhIjox + fQ== *)
      let assembly, obs = R.observe_chunk ~now:0 None (chunk 0 "eyJhIjox") in
      obs = R.Pending
      &&
      (let _, obs = R.observe_chunk ~now:1 assembly (chunk 1 "fQ==") in
       obs = R.Forward_message "{\"a\":1}")
      &&
      (let _, obs = R.observe_chunk ~now:1 assembly (chunk 0 "eyJhIjox") in
       obs = R.Dropped)
      && R.split_decision ~is_server_message:true
           ~envelope_size_bytes:200_000 ~message_size_bytes:200_000
           ~chunk_fits:(fun ~segment_count ~chunk_size:_ -> segment_count >= 2)
         = R.Split_chunks 2
      && R.split_decision ~is_server_message:true
           ~envelope_size_bytes:200_000
           ~message_size_bytes:(101 * 1024 * 1024)
           ~chunk_fits:(fun ~segment_count:_ ~chunk_size:_ -> true)
         = R.Split_drop
      && R.build_chunk_gate 1025
         = Error
             (R.Invalid_data, "remote-control segment count exceeds maximum"));
   check "remote control pairing clients and auth gates"
     (R.pairing_status_code_of_params ~pairing_code:None
        ~manual_pairing_code:(Some "ABCD")
      = Ok (R.Manual_pairing_code "ABCD")
     && (match
           R.pairing_status_code_of_params ~pairing_code:(Some "x")
             ~manual_pairing_code:(Some "y")
         with
         | Error (R.Invalid_input, _) -> true
         | _ -> false)
     && R.list_clients_gate ~environment_id:"env" ~limit:(Some 101)
        = Error
            ( R.Invalid_input,
              "remote control client list limit must be between 1 and 100" )
     && R.list_clients_query ~cursor:(Some "c") ~limit:(Some 10)
          ~order:(Some "Desc")
        = [ ("cursor", "c"); ("limit", "10"); ("order", "desc") ]
     && R.client_management_retry_decision ~status:401 ~recovered:true
     && not (R.client_management_retry_decision ~status:403 ~recovered:true)
     && R.pairing_gate ~policy:R.Allowed ~desired:R.Disabled
        = Error R.pairing_disabled_error
     && (match
           R.request_headers ~selected_account:"acct"
             ~provider_headers:
               [ ("ChatGPT-Account-ID", "old"); ("x-openai-fedramp", "true") ]
         with
         | Ok headers ->
             headers
             = [ ("x-openai-fedramp", "true"); ("ChatGPT-Account-ID", "acct") ]
         | Error _ -> false)
     && R.load_auth_gate ~has_auth:true ~is_api_key:true
          ~has_account_id:true
        = Error
            ( R.Permission_denied,
              "remote control requires ChatGPT authentication; API key \
               auth is not supported" ));
   check "remote control refresh retry and redaction"
     (R.server_token_refresh_requirement ~has_token:false
        ~expires_at:None ~next_refresh_at:None ~now:100
      = R.Refresh_required
     && R.server_token_refresh_requirement ~has_token:true
          ~expires_at:(Some 200) ~next_refresh_at:None ~now:100
        = R.Refresh_proactive
     && R.server_token_refresh_requirement ~has_token:true
          ~expires_at:(Some 10_000) ~next_refresh_at:None ~now:100
        = R.Refresh_not_needed
     && R.server_request_error_kind ~status:(Some 401) ~timed_out:true
        = R.Permission_denied
     && R.server_request_error_kind ~status:None ~timed_out:true
        = R.Timed_out
     && R.server_request_is_transient ~kind:R.Other ~status:(Some 429)
     && R.parse_retry_after_delta ~value:"0" ~received_at:100 = Some 100
     && R.retry_after_with_jitter ~retry_at:100 ~jitter_millis:99_000 = 130
     && R.refresh_deferral ~retry_at:None ~now:100 ~backoff_secs:99
        = (36, 136)
     && R.preview_response_body
          "{\"server_id\":\"s\",\"remote_control_token\":\"secret\"}"
        = "{\"server_id\":\"s\",\"remote_control_token\":\"<redacted>\"}"
     && R.preview_response_body "  " = "<empty>");
   check "remote control tracker and host device"
     (R.is_live_controller ~client_id:"client-1"
        ~disconnect_cancelled:false ~now:100 ~last_activity_at:0
     && not
          (R.is_live_controller ~client_id:"backend_1"
             ~disconnect_cancelled:false ~now:100 ~last_activity_at:0)
     && R.resolve_stream_id ~stream_id:None ~is_initialize:false
          ~is_ping:false ~legacy_stream:None
        = R.Drop_empty_stream
     && R.inbound_decision ~is_initialize:false ~is_legacy:false
          ~replacing_live:false ~seq_id:(Some 3)
          ~last_inbound_seq_id:(Some 3)
        = R.Inbound_drop_replay
     && R.tracker_event_decision ~event_type:"ping" ~known_client:false
        = R.Tracker_pong_unknown
     && R.host_device_kind_of_profile
          "{\"SPHardwareDataType\":[{\"machine_name\":\"Mac mini\"}]}"
        = Ok (Some "mac_mini")
     && R.host_device_kind_of_profile "{\"SPHardwareDataType\":[]}"
        = Ok None
     && (match R.host_device_kind_of_profile "not json" with
         | Error _ -> true
         | Ok _ -> false)
     && R.commit_admission ~tasks_closed:true
        = Error (R.Interrupted, "remote control is shutting down"));
   check "protocol v2 wire defaults and legacy rules"
     (W.glob_scan_max_depth_gate (Some 0)
      = Error "invalid value: integer `0`, expected a non-zero usize"
     && W.additional_fs_entries_of_legacy ~read:[ "/r" ] ~write:[ "/w" ]
        = [ ("/r", "read"); ("/w", "write") ]
     && W.sandbox_legacy_access_gate ~variant:"readOnly"
          ~access:(Some "restricted")
        = Error
            "readOnly.access is no longer supported; use permissionProfile \
             for restricted reads"
     && W.sandbox_legacy_access_gate ~variant:"readOnly"
          ~access:(Some "fullAccess")
        = Ok ()
     && W.plugin_availability_of_wire "enabled" = Some "available"
     && W.plugin_install_params_serialize
          [ ("pluginId", J.String "p"); ("forceRemoteSync", J.Bool true) ]
        = [ ("pluginId", J.String "p") ]
     && W.permissions_response_scope None = "turn"
     && W.realtime_append_text_role_default = "user"
     && W.turn_items_view_default = "full");
   check "protocol v2 omitted null value triples"
     (W.service_tier_triple [ ("serviceTier", J.Null) ] = W.Explicit_null
     && W.service_tier_triple [] = W.Omitted
     && W.turn_environments_decision [ ("environments", J.Array []) ]
        = `Empty_preserved
     && W.turn_environments_decision [ ("environments", J.Null) ] = `Default
     && W.thread_path_param "" = None
     && W.elicitation_schema_gate ~schema_present:false ~schema_valid:true
        = Error "elicitation form schema must not be null"
     && W.skills_extra_root_gate "relative"
         = Error "skills extra roots must be absolute paths"));


  (* deepening round 10: plugin/marketplace/apps Partial modules;
     census verdicts clear plugin, marketplace and app list/read/
     installed entries *)
  (let module P =
     Codex_appserver.Codex_appserver_plugin_marketplace_apps_semantics
   in
   check_eq "deepening10 modules transcribed" "13"
     (string_of_int (List.length P.transcribed_modules));
   check_eq "deepening10 upstream lines transcribed" "3856"
     (string_of_int
        (List.fold_left (fun a (_, n) -> a + n) 0 P.transcribed_modules));
   check "plugin wire spellings and defaults"
     (P.marketplace_kind_wire "WorkspaceDirectory"
      = Some "workspace-directory"
     && P.share_discoverability_wire "Listed" = Some "LISTED"
     && P.availability_of_wire "ENABLED" = Some "Available"
     && P.availability_wire "Available" = Some "AVAILABLE"
     && P.disabled_reason_of_wire "plan_not_eligible" = "PlanNotEligible"
     && P.disabled_reason_of_wire "future_reason" = "Unknown"
     && P.plugin_summary_availability [] = "AVAILABLE"
     && P.cap_default_prompt [ "a"; "b"; "c"; "d" ] = [ "a"; "b"; "c" ]
     && P.default_prompt_of_manifest (J.String "hi") = Some [ "hi" ]
     && P.plugin_source_fields "remote" = Some [ "type" ]
     && P.hook_additional_context_gate ~handler_type:"command" (Some 0)
        = Ok 0
     && (match
           P.hook_additional_context_gate ~handler_type:"prompt" (Some 0)
         with
         | Error _ -> true
         | Ok _ -> false));
   check "apps wire defaults and category"
     (P.app_info_defaults [] = (false, true, [])
     && P.app_tool_summary_defaults [] = (true, false)
     && P.app_category ~branding_category:(Some "  ")
          ~metadata_categories:(Some [ ""; " Tools " ])
        = Some "Tools"
     && P.app_category ~branding_category:(Some " Dev ")
          ~metadata_categories:(Some [ "Tools" ])
        = Some "Dev"
     && P.apps_list_params_serialize ~cursor:None ~limit:None
          ~thread_id:None ~force_refetch:false
        = [ ("cursor", J.Null); ("limit", J.Null); ("threadId", J.Null) ]);
   check "marketplace processor decisions"
     (P.marketplace_add_request ~source:"src" ~ref_name:None
          ~sparse_paths:None
        = ("src", None, [])
     && P.marketplace_upgrade_side_effects [] = []
     && List.length (P.marketplace_upgrade_side_effects [ "/root" ]) = 4
     && P.marketplace_upgrade_selection ~configured:[ "a"; "b" ]
          ~marketplace_name:None
        = Ok [ "a"; "b" ]
     && (match
           P.marketplace_upgrade_selection ~configured:[ "a" ]
             ~marketplace_name:(Some "nope")
         with
         | Error (P.Invalid_request, _) -> true
         | _ -> false)
     && P.plugin_reload_entry_point `Global = "load_non_project_config");
   check "plugin local context and reconcile gates"
     (P.config_load_concurrency = 5
     && P.catalog_config_source [] = `Non_project
     && P.marketplace_context_partition
          [ Ok "s1"; Error ("cwd", "e"); Ok "s2" ]
        = ([ "s1"; "s2" ], [ ("cwd", "e") ])
     && P.plugin_reconcile_gate ~plugins_enabled:true
          ~uses_codex_backend:false
        = `Default_response
     && P.plugin_reconcile_gate ~plugins_enabled:true
          ~uses_codex_backend:true
        = `Reconcile
     && P.plugin_reconcile_needs_hook_queue ~changed_has_hooks:false
          ~materialized:[ ("Workspace", Some "Listed") ]
     && not
          (P.plugin_reconcile_needs_hook_queue ~changed_has_hooks:false
             ~materialized:[ ("User", Some "Listed") ]));
   check "effective plugin change hook trust"
     (P.hook_trusted_hash_edit ~hook_key:"a\"b\\c" ~current_hash:"h"
      = ("hooks.state.\"a\\\"b\\\\c\".trusted_hash", "h", "Replace")
     && P.verified_hook_edits ~staged:[ ("k", "h") ] ~live:[ ("k", "x") ]
        = None
     && P.verified_hook_edits ~staged:[ ("k", "h") ] ~live:[ ("k", "h") ]
        = Some [ ("hooks.state.\"k\".trusted_hash", "h", "Replace") ]
     && List.length
          (P.workspace_listed_plugins ~current_account_id:"acct"
             [
               ("p@w", "Workspace", Some "Listed", Some "acct");
               ("q@w", "Workspace", Some "Unlisted", Some "acct");
               ("r@w", "Workspace", Some "Listed", Some "other");
             ])
        = 1
     && P.effective_change_plan ~hook_trust_only:true
          ~metadata_change_id:None ~materialized_count:0
        = []);
   check "plugin mcp launch validation"
     (P.launch_field_decision ~field:"command" ~already_set:true
        ~plugin_id:"p@m" ~server:"s"
      = Error
          "duplicate --plugin-mcp-launch-command for \"p@m\" and \"s\""
     && P.launch_field_decision ~field:"cwd" ~already_set:true
          ~plugin_id:"p@m" ~server:"s"
        = Ok `Overwrite
     && P.launch_server_name "" = Error "server name must be nonempty UTF-8"
     && (match P.launch_executable "relative/bin" with
         | Error _ -> true
         | Ok _ -> false)
     && P.launch_env_gate ~windows:true [ ("Path", "1"); ("PATH", "2") ]
        = Error "invalid launch environment"
     && P.launch_env_gate ~windows:false [ ("A", "1") ] = Ok [ ("A", "1") ]);
   check "plugin mcp declaration normalization"
     (P.plugin_mcp_declaration_shape
        [ ("mcpServers", J.Object [ ("mcpServers", J.Object []) ]) ]
      = `Wrapped [ ("mcpServers", J.Object []) ]
     && P.plugin_mcp_type_decision [ ("type", J.String "sse") ]
        = `Remove_with_warning "sse"
     && P.normalize_oauth_fields
          [ ("callbackUrl", J.str "camel"); ("callback_url", J.str "snake") ]
        = Some [ ("callback_url", J.str "snake") ]
     && P.plugin_mcp_host_cwd ~root:"/plug" [ ("cwd", J.str "sub") ]
        = Some "/plug/sub"
     && P.environment_cwd_decision ~root:"/plug"
          ~configured_cwd:(Some "../escape")
        = Error "cwd `../escape` must remain within plugin root `/plug`"
     && (match P.plugin_mcp_auth_gate "ema_auth" with
         | Error _ -> true
         | Ok () -> false)
     && P.bind_env_var ~is_local_environment:false ~name:"TOKEN"
          ~source:None
        = Ok ("TOKEN", Some "remote")
     && (match
           P.bind_env_var ~is_local_environment:true ~name:"TOKEN"
             ~source:(Some "remote")
         with
         | Error _ -> true
         | Ok _ -> false));
   check "agent plugin mcp normalization"
     (P.agent_plugin_schema_gate P.agent_plugin_mcp_schema_uri = Ok ()
     && (match P.agent_plugin_schema_gate "https://example.com/x" with
         | Error _ -> true
         | Ok () -> false)
     && P.agent_plugin_command_gate ~windows:true "C:bin\\tool"
        <> Ok ()
     && P.agent_plugin_command_gate ~windows:false "./bin/tool" = Ok ()
     && P.agent_plugin_command_gate ~windows:false "../tool" <> Ok ()
     && P.expand_agent_plugin_placeholders ~plugin_root:"/r/${PLUGIN_DATA}"
          ~plugin_data:"/d" "${PLUGIN_ROOT}/x"
        = "/r/${PLUGIN_DATA}/x"
     && P.parse_agent_plugin_cwd "${PLUGIN_DATA}/sub" = Some P.Cwd_data
     && P.parse_agent_plugin_cwd "./../escape" = Some P.Cwd_package
     && P.resolve_contained_host_path ~value:"./../escape" ~root:"/plug"
          ~allowed_root:"/plug"
        <> Ok "/escape"
     && P.agent_plugin_url_gate "http://example.com/mcp" <> Ok ()
     && P.agent_plugin_url_gate "http://localhost:8080/mcp" = Ok ()
     && P.agent_plugin_url_gate "https://user@example.com/mcp" <> Ok ()
     && P.agent_plugin_url_gate "https://example.com/mcp#frag" <> Ok ()
     && P.agent_plugin_http_headers
          [ ("Authorization", "x"); ("X-Custom", "y") ]
        = Some [ ("X-Custom", "y") ]
     && (match
           P.agent_plugin_reserved_env_gate ~windows:true [ "plugin_root" ]
         with
         | Error _ -> true
         | Ok () -> false));
   check "apps list read installed decisions"
     (P.apps_list_gate ~apps_enabled_for_auth:false = `Empty_response
     && P.apps_list_cursor (Some "x")
        = Error (P.Invalid_request, "invalid cursor: x")
     && P.paginate_apps ~total:5 ~start:2 ~limit:(Some 2)
        = Ok (2, 4, Some "4")
     && P.paginate_apps ~total:5 ~start:5 ~limit:None = Ok (5, 5, None)
     && not
          (P.should_send_app_list_updated ~any_accessible:false
             ~accessible_loaded:true ~all_loaded:false)
     && P.apps_list_retry_decision ~codex_apps_ready:false
          ~force_refetch:false
     && P.apps_read_ids_gate [ "a"; "b"; "a" ] = Ok [ "a"; "b" ]
     && (match
           P.apps_read_ids_gate (List.init 101 (fun i -> string_of_int i))
         with
         | Error (P.Invalid_params, _) -> true
         | _ -> false)
     && P.apps_installed_disposition ~force_refresh:true
          ~runtime_enabled:false ~outcome:`Pending
        = "skipped_apps_disabled"
     && P.installed_app_flags ~runtime_enabled:false ~enabled:true
          ~callable:true
        = (false, false));
   check "plugin guard tables"
     ((match
         P.plugin_exactly_one_source ~marketplace_path:None
           ~remote_marketplace_name:None ~method_name:"plugin/read"
       with
       | Error (P.Invalid_request, _) -> true
       | _ -> false)
     && (match P.plugin_list_cwds_gate [ "relative" ] with
         | Error (P.Invalid_request, _) -> true
         | _ -> false)
     && (match
           P.plugin_share_save_gate ~remote_plugin_id:None
             ~discoverability:(Some "LISTED") ~share_targets:None
         with
         | Error (P.Invalid_request, _) -> true
         | _ -> false)
     && (match P.plugin_share_targets_gate [ "workspace" ] with
         | Error (P.Invalid_request, _) -> true
         | _ -> false)
     && P.plugin_uninstall_route ~parses_as_plugin_id:false
          ~valid_remote_id:true
        = Ok `Remote
     && P.marketplace_error_kind "PluginNotAvailable" = P.Invalid_request
     && P.marketplace_error_kind "Io" = P.Internal_error));


  (* deepening round 11: account/auth/rate-limit Partial modules;
     census verdicts clear account, auth, rate-limit, workspace
     routing/switching, gateway/enterprise, bedrock and gcp entries *)
  (let module A =
     Codex_appserver.Codex_appserver_account_auth_rate_limit_semantics
   in
   check_eq "deepening11 modules transcribed" "18"
     (string_of_int (List.length A.transcribed_modules));
   check_eq "deepening11 upstream lines transcribed" "3437"
     (string_of_int
        (List.fold_left (fun a (_, n) -> a + n) 0 A.transcribed_modules));
   check "account login wire defaults and gates"
     (A.account_variant_fields "chatgpt"
      = Some [ "email"; "planType"; "workspaceName" ]
     && A.login_experimental_gate "chatgptAuthTokens"
        = Some (Some "account/login/start.chatgptAuthTokens")
     && A.login_experimental_gate "apiKey" = Some None
     && A.serialize_login_chatgpt ~streamlined:false
          ~hosted_success_page:false ~app_brand:None
        = [ ("type", J.String "chatgpt") ]
     && A.login_app_brand_default = "codex"
     && A.bedrock_provider_default = "amazonBedrock"
     && A.cancel_login_status_wire "NotFound" = Some "notFound"
     && A.routing_override_wire "NoConstraint" = Some "NO_CONSTRAINT"
     && A.routing_override_of_wire "us_cr" = Some "UsCr"
     && A.account_update_reason_of_wire "future" = "Unknown"
     && A.debug_redacted_fields "ChatgptAuthTokensRefreshResponse"
        = [ "access_token" ]
     && A.debug_shown_fields "GatewayOAuthPrompt" = [ "login_id" ]);
   check "rate limit wire and snapshot mapping"
     (A.rate_limits_params_serialize ~thread_id:None
          ~supports_luna_reserve:false ~exclude_reset_credit_details:false
        = []
     && A.reset_type_of_wire "future" = "Unknown"
     && A.reset_credit_status_of_wire "redeeming" = "Redeeming"
     && A.consume_outcome_wire "AlreadyRedeemed"
        = Some "alreadyRedeemed"
     && A.rate_limit_window_used_percent 42.5 = 43
     && A.rate_limit_window_used_percent (-42.5) = -43
     && A.rate_limits_bucket_key None = "codex"
     && A.rate_limits_legacy_index [ Some "other"; Some "codex" ] = 1
     && A.rate_limits_route ~has_thread:true ~thread_usage_url:false
          ~thread_first_party_auth:false ~latest_usage_url:true
        = `Unavailable
     && A.rate_limits_luna_route ~supports_luna_reserve:true
          ~is_chatgpt:true ~is_fedramp:false
     && not
          (A.rate_limits_identity_matches ~is_fedramp:false
             ~response_account_id:(Some "a") ~active_account_id:(Some "a")
             ~response_user_id:None ~active_user_id:(Some "u")));
   check "account notification owner gate"
     (A.account_notification_decision ~kind:`Login_completed
          ~success:true ~error:None ~owner_generation:1
          ~current_generation:2
      = A.Deliver_login_completed
          (false, Some "account changed before sign-in completed")
     && A.account_notification_decision ~kind:`Updated ~success:true
          ~error:None ~owner_generation:1 ~current_generation:2
        = A.Drop_updated
     && A.account_notification_decision ~kind:`Updated ~success:true
          ~error:None ~owner_generation:2 ~current_generation:2
        = A.Deliver_updated
     && A.account_notification_envelope None = `Broadcast);
   check "account switching policy"
     (let member id plan =
        { A.id; plan; is_deactivated = false; is_government = false;
          self_serve_business_switching = None;
          enable_account_switching = None }
      in
      A.allows_account_switching (member "a" (`Known "plus"))
      && not (A.allows_account_switching (member "a" `None))
      && A.allows_account_switching (member "a" (`Unknown_sku "k12"))
      && not (A.allows_account_switching (member "a" (`Unknown_sku "")))
      && A.check_account_switch_policy ~inventory_complete:false
           ~memberships:[ member "a" (`Known "plus") ]
           ~selected:(Some "a")
         = Error
             ( A.Invalid_request,
               "Your workspace does not allow adding or switching \
                accounts" )
      && A.selected_commercial_workspace
           ~memberships:[ member "a" (`Known "plus") ]
           ~selected:(Some "missing")
         = Error
             (A.Invalid_request, "The selected workspace is unavailable"));
   check "provider usage and reset credits"
     (A.usage_missing_spend ~gateway_enrolled:true ~provider_id:"gateway"
      = Error
          ( A.Invalid_request,
            "usage is unavailable for model provider `gateway`" )
     && A.usage_missing_spend ~gateway_enrolled:false ~provider_id:"x"
        = Error
            (A.Internal_error, "Gateway usage request failed (HTTP 404)")
     && A.reset_consume_guard ~idempotency_key:"" ~credit_id:None
          ~has_auth:true ~uses_codex_backend:true
        = Error (A.Invalid_request, "idempotencyKey must not be empty")
     && A.reset_consume_guard ~idempotency_key:"k" ~credit_id:None
          ~has_auth:true ~uses_codex_backend:false
        = Error
            ( A.Invalid_request,
              "chatgpt authentication required for rate limit reset \
               credits" )
     && A.reset_type_of_backend "codex_rate_limits" = "CodexRateLimits"
     && A.parse_rfc3339_seconds "1970-01-01T01:00:00+01:00" = Some 0
     && A.parse_rfc3339_seconds "2026-12-24T00:00:00Z"
        = Some 1798070400
     && A.reset_details_fallback (`Timeout) = None);
   check "security voice and nudge decisions"
     (A.security_setup_url "https://example.com/"
      = "https://example.com/wham/security-setup"
     && A.security_setup_precheck ~saved_is_chatgpt:true
          ~saved_is_fedramp:false ~active_is_chatgpt:true
          ~tokens_match:true ~has_account_id:true ~has_user_id:true
     && not
          (A.security_setup_recheck ~generation_matches:true
             ~active_is_chatgpt:true ~account_matches:true
             ~user_matches:true ~is_fedramp:true)
     && A.voice_settings_backend_url "https://example.com/backend-api/"
        = "https://example.com/backend-api"
     && A.nudge_outcome (`Status 429) = Ok "cooldown_active"
     && A.workspace_messages_feature_disabled (Some 404)
     && not (A.workspace_messages_feature_disabled (Some 500)));
   check "bedrock govcloud setup and auth"
     (A.bedrock_endpoint_region "bedrock-mantle.us-gov-west-1.api.aws"
      = Some "us-gov-west-1"
     && A.bedrock_endpoint_region
          "bedrock-runtime-fips.us-gov-east-1.amazonaws.com"
        = Some "us-gov-east-1"
     && A.bedrock_endpoint_region "bedrock-runtime.evil.example.com"
        = None
     && A.bedrock_endpoint_region "proxy.bedrock-runtime.us-east-1.amazonaws.com"
        = None
     && A.gov_cloud_should_warn ~is_gov_cloud:true
          ~allowed_login_methods:(Some [ "api" ]) ~network_enabled:true
          ~domain_permission:(Some "allow")
        = false
     && A.gov_cloud_should_warn ~is_gov_cloud:true
          ~allowed_login_methods:(Some [ "api"; "chatgpt" ])
          ~network_enabled:true ~domain_permission:(Some "allow")
     && A.bedrock_environment_credentials ~access_key_id:(Some " k ")
          ~secret_access_key:(Some "s") ~bearer_token:None
          ~region:(Some " us-east-1 ")
        = [ ("accessKeys", Some "us-east-1") ]
     && A.bedrock_provider_settings ~profile:None ~region:None
        = [ ("aws.profile", None) ]
     && A.bedrock_clear_decision ~has_paths:true ~attempt:0
          ~write_error_code:(Some "configVersionConflict")
        = `Reload_and_retry_once);
   check "gcp and organization messages"
     (A.gcp_provider_settings ~project_id:" p " ~location:None
          ~credential_file:None
      = [ ("base_url", None); ("project_id", Some "p");
          ("location", Some "global"); ("credential_file", None) ]
     && A.gcp_adc_decision ~is_object:true ~kind:(Some " service_account ")
        = Ok ()
     && (match A.gcp_adc_decision ~is_object:false ~kind:(Some "x") with
         | Error _ -> true
         | Ok () -> false)
     && A.gcp_refresh_error_decision ~default_gcloud:true
          ~transient_not_found:true ~cwd_is_dir:true
        = `Gcloud_not_installed
     && A.org_messages_invalid ~scope_id:"s"
          ~live_messages:[ ("a", "hi"); ("b", "yo") ]
     && A.org_messages_dismissed ~dismissal:(Some "a") ~live_ids:[ "b" ]
        = None
     && A.org_messages_retry_decision ~attempt:0 ~is_unauthorized:true
          ~reject_credentials:true
     && not
          (A.org_messages_retry_decision ~attempt:1 ~is_unauthorized:true
             ~reject_credentials:true));
   check "enterprise and gateway oauth state"
     (A.enterprise_completion_is_complete "Failed"
     && A.enterprise_cancel_decision ~login_id:(Some "x")
          ~active_id:(Some "y")
        = `Not_found
     && A.enterprise_configuration_current ~xaa_enabled:true
          ~store_disabled:false ~keyring_matches:true
          ~server_enabled:true ~registration_matches:true
     && A.gateway_provider_status
          [ A.Gw_failed "first"; A.Gw_started; A.Gw_failed "last" ]
        = Some A.Gw_started
     && A.gateway_provider_status [ A.Gw_failed "first"; A.Gw_succeeded ]
        = Some (A.Gw_failed "first")
     && A.gateway_provider_status [] = None
     && A.gateway_device_decision ~any_supports_device:true
          ~pending_supports:[ true; false ]
        = Error
            ( A.Invalid_request,
              "Use browser sign-in to authorize multiple gateway \
               credentials" )
     && A.gateway_read_supports_device ~session_supports:[ true ]
          ~pending_supports:[]
     && A.gateway_cancel_decision ~active_owner:(Some 1) ~owner:2
        = Error
            ( A.Invalid_request,
              "Gateway sign-in belongs to another connection" )
     && A.gateway_logout_reservations [ "a"; "b"; "a" ] = [ "a"; "b" ]);
   check "account login auth status guards"
     ((match
         A.provider_login_gate ~workload_identity:false
           ~external_chatgpt_active:false ~api_login_allowed:false
           ~provider:`Gcp
       with
       | Error (A.Invalid_request, _) -> true
       | _ -> false)
     && A.api_key_login_gate ~external_chatgpt_active:false
          ~api_login_allowed:false
        = Error
            ( A.Invalid_request,
              "API key login is disabled. Use ChatGPT login instead." )
     && A.device_code_start_error ~is_not_found:true ~message:"disabled"
        = (A.Invalid_request, "disabled")
     && A.cancel_login_decision ~enterprise_canceled:false
          ~chatgpt_found:false
        = "notFound"
     && A.refresh_token_outcome ~external_active:true ~requested:true
          ~failure:(Some `Permanent)
        = `Not_attempted_or_succeeded
     && A.auth_status_decision ~requires_openai_auth:false ~has_auth:true
          ~auth_mode:"chatgpt" ~token_hidden_kind:false
          ~include_token:true ~permanent_refresh_failure:false
          ~token:(Some "t")
        = (None, None, Some false)
     && A.auth_status_decision ~requires_openai_auth:true ~has_auth:true
          ~auth_mode:"apiKey" ~token_hidden_kind:false ~include_token:false
          ~permanent_refresh_failure:false ~token:(Some "t")
        = (Some "apiKey", None, Some true)
     && A.auth_status_decision ~requires_openai_auth:true ~has_auth:true
          ~auth_mode:"chatgpt" ~token_hidden_kind:true ~include_token:true
          ~permanent_refresh_failure:false ~token:(Some "t")
        = (Some "chatgpt", None, Some true)));

  (* deepening round 12: MCP connection/auth/resource and
     turn-metadata extractor/cache Partial modules; census
     verdicts clear MCP tool/resource/status, executor/selected
     capability, connection sharing, event stream, mcp refresh,
     turn metadata and codex-mcp unit entries in scope *)
  (let module M =
     Codex_appserver.Codex_appserver_mcp_connection_auth_semantics
   in
   let module T =
     Codex_appserver.Codex_appserver_turn_metadata_extractor_semantics
   in
   check_eq "deepening12 modules transcribed" "26"
     (string_of_int
        (List.length M.transcribed_modules
        + List.length T.transcribed_modules));
   check_eq "deepening12 upstream lines transcribed" "5879"
     (string_of_int
        (List.fold_left (fun a (_, n) -> a + n) 0 M.transcribed_modules
        + List.fold_left (fun a (_, n) -> a + n) 0 T.transcribed_modules));
   check "mcp connection pool sharing and lease decisions"
     (let key =
        {
          M.server_name = "s";
          identity = "i";
          account = "a";
          auth_manager_id = Some 1;
          owner_generation = 2;
          source_generation = 3;
          login_generation = 4;
          startup_timeout_ms = 1000;
          catalog_item_limit = 10;
        }
      in
      M.connection_key_equal key key
      && not
           (M.connection_key_equal key
              { key with owner_generation = 5 })
      && M.sharing_finish ~protocol_version:"2026-07-28"
           ~sharing_declined:false
         = (M.Negotiated, `Detach_callback)
      && M.sharing_finish ~protocol_version:"2025-06-18"
           ~sharing_declined:false
         = (M.Private, `Cancel_sharing_declined)
      && M.negotiation_elicitation ~callback_attached:false
         = `Cancel_empty
      && M.server_lease_visible M.Shared
      && not (M.server_lease_visible M.Owned)
      && M.acquire_decision ~slot_retired:true
           ~existing_joinable:true ~peeked_closed:false
         = M.Acquire_cancelled
      && M.connect_decision ~role:`Joiner ~outcome:`Ready
           ~client_sharing:M.Private
         = M.Connect_private_fallback
      && M.catalog_source `Joiner = `Relist_uncached
      && M.lease_release_decision ~owner_present:true
           ~is_last_owner:false ~has_server_lease:true
         = M.Release_server_lease
      && M.server_lease_release_steps ~opened_ok:false = []);
   check "mcp oauth scopes callback and auth status guards"
     (M.resolve_oauth_scopes ~explicit:None
        ~configured:(Some []) ~discovered:(Some [ "d" ])
      = ([], M.Configured)
     && M.resolve_oauth_scopes ~explicit:None ~configured:None
          ~discovered:(Some [])
        = ([], M.Empty)
     && M.should_retry_without_scopes ~source:M.Discovered
          ~provider_error:true
     && not
          (M.should_retry_without_scopes ~source:M.Configured
             ~provider_error:true)
     && M.oauth_callback_decision ~server_callback:(Some "cb")
          ~client_id:(Some "id") ~global_callback:(Some "g")
        = `Server "cb"
     && M.oauth_callback_decision ~server_callback:None
          ~client_id:(Some "  ") ~global_callback:(Some "g")
        = `Global (Some "g")
     && not
          (M.oauth_login_candidate ~transport:"streamableHttp"
             ~bearer_token_env_var:(Some "TOKEN"))
     && M.auth_status_entry ~has_request_auth_provider:true
          ~computed:(Ok M.Auth_oauth)
        = M.Auth_unsupported
     && M.oauth_discovery_timeout ~is_local_environment:true = "LOCAL");
   check "ema account source and recovery decisions"
     (let markers = M.ema_reject [] "reg" "rev1" in
      let markers = M.ema_reject markers "reg" "rev2" in
      List.length markers = 1
      && M.ema_requires_sign_in markers "reg" "rev2"
      && not (M.ema_requires_sign_in markers "other" "rev2")
      && M.ema_source_selection ~account_usable:true
           ~requires_sign_in:false ~has_provenance:true
           ~has_local_snapshot:false
         = Ok M.Account_source
      && M.ema_initial_step_up ~source:M.Account_source
           ~auth_required:true ~rejected:true
           ~has_local_snapshot:true
      && not
           (M.ema_initial_step_up ~source:M.Keyring_source
              ~auth_required:true ~rejected:true
              ~has_local_snapshot:true)
      && M.ema_acquire_decision ~attempt:0 ~idp_rejected:true
           ~reauth_required:false ~credential_changed:true
           ~revision_changed:false
         = M.Ema_retry_rotated
      && M.ema_acquire_decision ~attempt:1 ~idp_rejected:true
           ~reauth_required:false ~credential_changed:true
           ~revision_changed:false
         = M.Ema_unexpected_rotation
      && M.ema_storage_change ~was_disabled:true ~now_disabled:false
           ~ready:true ~has_local_grant:false
         = false
      && M.ema_connect_gate ~xaa_enabled:true
           ~catalog_source:"config" ~registration_equal:true
           ~has_registration:true
         = Ok ());
   check "resource origin bounds and read guards"
     (let origin =
        {
          M.call_id = "c";
          turn_id = Some "t";
          tool = "tool";
          connector_id = "conn";
          link_id = Some "link";
          uri = "https://example.com";
          ambiguous_account = false;
        }
      in
      M.origin_insert [] origin = [ origin ]
      && M.origin_checkpoint ~widgets:[] ~turns:[] ~current_turn_id:None
         = None
      && M.origin_ambiguous ~argument_link_id:(Some "other")
           ~link_id:(Some "link")
      && not (M.origin_link_scheme_ok "plugin")
      && M.resource_target_meta ~connector_id:"conn" ~link_id:None
         = [ ("connector_id", J.String "conn"); ("link_id", J.Null) ]
      && (match
            M.read_for_origin_guard ~uri_matches:true ~ambiguous:true
              ~tool_available:true ~connector_matches:true
              ~link_allowed:true ~policy_enabled:true
          with
          | Error _ -> true
          | Ok () -> false)
      && M.read_for_origin_routing ~link_id:None
         = `Legacy_selected_connector);
   check "trusted access gate and response mapping"
     (M.trusted_access_gate
        ~requested:(Some [ Some "cyber_trusted_access" ])
        ~plugin_id:(Some "p") ~arguments_empty:true
        ~default_environment:true ~origin_stdio:true ~read_only:true
        ~has_context:true
     && not
          (M.trusted_access_gate
             ~requested:(Some [ Some "cyber_trusted_access"; None ])
             ~plugin_id:(Some "p") ~arguments_empty:true
             ~default_environment:true ~origin_stdio:true
             ~read_only:true ~has_context:true)
     && M.trusted_response_status ~http_status:200 ~body_bytes:10
          ~cyber_programs:1 ~state:"active" ~grant_count:1
        = Some "granted"
     && M.trusted_response_status ~http_status:200 ~body_bytes:10
          ~cyber_programs:2 ~state:"active" ~grant_count:1
        = None
     && M.trusted_response_status ~http_status:200
          ~body_bytes:(1024 * 1024 + 1) ~cyber_programs:1
          ~state:"inactive" ~grant_count:0
        = None
     && M.trusted_grant_source "organization" = Some "current_account"
     && M.trusted_access_url "https://example.com/"
        = "https://example.com/accounts/verified_access");
   check "mcp resources file params and request auth"
     (M.skips_resource_templates ~server_known:true
        ~host_owned_apps:true
     && M.resource_read_context "s" "u"
        = "resources/read failed for `s` (u)"
     && M.declared_file_params
          (Some
             [
               ( "openai/fileParams",
                 J.Array [ J.String "f"; J.String ""; J.Number "1" ] );
             ])
        = [ "f" ]
     && (let root =
           [
             ( "properties",
               J.Object
                 [
                   ( "f",
                     J.Object
                       [
                         ("type", J.String "object");
                         ( "properties",
                           J.Object
                             [ ("mime_type", J.Object []) ] );
                         ("additionalProperties", J.Bool false);
                       ] );
                 ] );
           ]
         in
         M.supported_file_optional_fields root
           (match J.find "properties" (J.Object root) with
            | Some (J.Object props) -> Some props
            | _ -> None)
           [ "f" ]
         = [ ("f", [ "mime_type" ]) ])
     && (match
           M.rewrite_file_property
             (J.Object [ ("type", J.String "array") ])
         with
         | J.Object fields ->
             List.assoc_opt "type" fields = Some (J.String "array")
         | _ -> false)
     && M.request_auth_headers_decision
          ~captured_owner:(Ok "a") ~request_owner:"b"
        = Error "MCP request auth owner changed"
     && M.needs_owner_refresh ~captured:(Some "a") ~current:None);
   check "sandbox parent socket and event stream decisions"
     (M.sandbox_executable_gate ~default_environment:true
        ~local_environment:true ~transport:"stdio"
        ~exe_absolute_utf8:true ~supports_state:true
     && (match
           M.augment_sandbox_metadata
             (Some
                (J.Object
                   [ (M.sandbox_launcher_meta_key, J.String "stale") ]))
             (J.Object []) None
         with
         | Some (J.Object fields) ->
             List.mem_assoc M.sandbox_state_capability fields
             && List.mem_assoc M.sandbox_state_meta_capability fields
             && not (List.mem_assoc M.sandbox_launcher_meta_key fields)
         | _ -> false)
     && M.parent_binding_match
          [
            {
              M.plugin_id = "p";
              server_name = "s";
              binding_id = "1";
            };
            {
              M.plugin_id = "p";
              server_name = "s";
              binding_id = "1";
            };
          ]
          ~source_is_plugin:true ~transport_stdio:true ~has_env:true
          ~local_environment:true ~plugin_id:"p" ~server_name:"s"
          ~binding_id:(Some "1")
        = None
     && M.event_stream_reconnect_delay 3 = 4
     && M.event_stream_reconnect_decision ~ready_pending:false
          ~attempts:3
        = false
     && (match
           M.event_stream_start_guard ~server:"other"
             ~thread_id_error:None ~subscription_id:"x"
             ~duplicate:false ~active:0
         with
         | Error (M.Invalid_request _) -> true
         | _ -> false));
   check "turn metadata activity agents attachments images"
     (T.format_tag = 4096
     && T.extract_route ~item_id:"" ~kind:"mcpToolCall" = None
     && T.activity_reasoning [ ""; "x" ] = `Reasoning
     && T.activity_command [ `Read ("/a/.codex/skills/s/SKILL.md", "s") ]
        = `Decline
     && T.activity_command [ `Unknown ] = `Command
     && T.agent_preview "## My request:\nhello" = Some "hello"
     && T.agent_preview_deferred ~assignment:(Some "x") ~preview:None
     && T.attachment_decision ~kind:"audio" ~in_summary:false
          ~inline_rollout_or_data:false
        = T.Attach_decline
     && T.attachment_decision ~kind:"localImage" ~in_summary:true
          ~inline_rollout_or_data:false
        = T.Attach_record
     && T.has_panorama_prompt (Some "a 360 Panorama") = Some true
     && T.generated_image_file_id (`Inline) = None);
   check "turn metadata file edits native and pages"
     (T.file_patch_gate ~status:"completed" ~item_id:"i"
        ~change_count:1
     && T.file_edits_finish
          [
            [
              {
                T.path = "a";
                renamed_to = Some "b";
                added = None;
                removed = None;
              };
            ];
          ]
          [
            {
              T.path = "a";
              renamed_to = Some "b";
              added = Some 3;
              removed = Some 1;
            };
          ]
        = Some [ ("b", Some 3, Some 1) ]
     && T.native_dynamic_gate ~namespace:None
          ~tool:"finalize_environment"
     && T.native_created_task ~success:true ~kind:None
          ~host_id_present:false ~host_id:None
          ~thread_id:(Some " t ") ~client_thread_id:None
        = Some ("codex", Some "t", None, None)
     && T.native_automation_card ~mode:"view" ~result_is_null:true
          ~result_mode:None ~automation_id:"a"
          ~delete_status_is_string:false ~snapshot_valid:false
        = Some `Automation_view
     && T.pages_action_name "pages_read_page" = ("read_page", true)
     && T.page_activity "read_page" = Some "read"
     && T.page_edit_title_index
          ~results:(Some [ (0, Some "rejected"); (1, Some "applied") ])
          ~operations:[ "set_title"; "set_title" ]
        = Some (Some 1));
   check "turn metadata tool cards and mcp extractor"
     (T.is_drive_name "google-drive_search"
     && T.is_site ~server:"codex_apps" ~tool:"sites_create" ~uri:None
     && T.schedule_suggestion ~is_null:true ~title:None ~prompt:None
          ~schedule:None
        = Some None
     && T.mcp_collect_gate ~server:"s" ~tool:"t" ~status:"failed"
          ~has_result:false ~has_error:true
     && not
          (T.mcp_collect_gate ~server:"s" ~tool:"t"
             ~status:"inProgress" ~has_result:false ~has_error:false)
     && T.provider_credits_valid ~version:1 ~count:33 = false
     && T.mcp_resources_source ~status:"completed"
          ~declared_version:(Some 2)
        = `Decline
     && T.mcp_card_route ~requires_full_item:false
          ~site_schedule:false ~server:"s" ~tool:"t"
          ~pages_action:false ~is_site:true ~is_drive:true
        = `Decline
     && T.legacy_resource_kind "Notion Fetch" = Some "read"
     && T.figma_title (Some "File \"Plan\" created successfully.")
        = Some (Some "Plan")
     && T.web_url_ok ~scheme:"https" ~has_host:true ~username:""
          ~has_password:false);
   check "turn metadata cache reader worker decisions"
     (T.metadata_limit (Some 999) = 128
     && T.metadata_limit (Some 0) = 1
     && T.metadata_cursor_decision ~cursor_kind:`Turn
          ~turn_id_present:true ~same_thread:true ~same_turn:false
        = Error "invalid metadata cursor for this listing"
     && T.metadata_records_decision ~has_source:true
          ~has_unsupported:true ~row_count:0 ~limit:128
          ~has_anchor:true
        = `Unavailable
     && T.worker_change_admitted ~is_file_edits:true ~capacity:1
        = false
     && T.worker_change_admitted ~is_file_edits:false ~capacity:0
     && T.worker_continues ~next_byte:10 ~range_start:10
     && not (T.worker_continues ~next_byte:10 ~range_start:11)
     && T.worker_records_kept ~fact_count:2 ~item_id_len:257 = false
     && T.contains_sub "CREATE TABLE facts" T.cache_schema));

  (* deepening round 13: config/provider/startup/otel and
     feedback/external-agent-migration Partial modules; census
     verdicts clear config, provider, startup, otel, feedback
     and external-agent entries in scope *)
  (let module C =
     Codex_appserver.Codex_appserver_config_provider_startup_semantics
   in
   let module F =
     Codex_appserver.Codex_appserver_feedback_migration_semantics
   in
   check_eq "deepening13 modules transcribed" "21"
     (string_of_int
        (List.length C.transcribed_modules
        + List.length F.transcribed_modules));
   check_eq "deepening13 upstream lines transcribed" "5278"
     (string_of_int
        (List.fold_left (fun a (_, n) -> a + n) 0
           C.transcribed_modules
        + List.fold_left (fun a (_, n) -> a + n) 0
            F.transcribed_modules));
   check "config layer identity and otel header redaction"
     (C.config_layer_source_to_api (C.User ("f", Some "p"))
      = C.User ("f", Some "p")
     && C.redact_otel_exporter_headers
          (J.Object
             [
               ( "exporter",
                 J.Object
                   [
                     ( "otlpHttp",
                       J.Object
                         [
                           ( "headers",
                             J.Object
                               [ ("Authorization", J.String "s") ]
                           );
                           ("endpoint", J.String "https://x");
                         ] );
                   ] );
               ("other", J.String "keep");
             ])
        = J.Object
            [
              ( "exporter",
                J.Object
                  [
                    ( "otlpHttp",
                      J.Object
                        [
                          ( "headers",
                            J.Object
                              [
                                ( "Authorization",
                                  J.String "[redacted]" );
                              ] );
                          ("endpoint", J.String "https://x");
                        ] );
                  ] );
              ("other", J.String "keep");
            ]);
   check "config load error provider precedence and cloud data"
     (C.config_load_error ~message:"boom"
        [
          C.Cloud_bundle_error
            { code = "Auth"; detail = "d"; status_code = Some 401 };
          C.Provider_error ("provider bad", "{}");
        ]
      = (-32600, "provider bad", Some "{}")
     && (match
           C.config_load_error ~message:"boom"
             [
               C.Cloud_bundle_error
                 {
                   code = "Auth";
                   detail = "d";
                   status_code = Some 401;
                 };
             ]
         with
        | -32600, "failed to load configuration: boom", Some data ->
            C.contains_sub "\"action\":\"relogin\"" data
            && C.contains_sub "\"statusCode\":401" data
        | _ -> false));
   check "provider endpoint external auth and list decisions"
     (C.valid_endpoint "https://example.com/v1"
     && not (C.valid_endpoint "https://user@example.com/v1")
     && not (C.valid_endpoint "https://example.com/v1?x=1")
     && C.has_external_auth
          {
            C.base_url = Some "https://example.com?token=1";
            has_auth = false;
            has_gateway_oauth = false;
            has_aws = false;
            has_experimental_bearer_token = false;
            requires_openai_auth = None;
            nonempty_header_tables = [];
          }
     && C.provider_list_ids
          ~configured_ids:[ "ollama"; "zeta"; "lmstudio"; "alpha" ]
          ~allowed:(fun _ -> true)
        = [ "alpha"; "openai"; "zeta" ]
     && C.provider_default_id ~required:None ~effective:None
        = "openai"
     && C.can_change_default ~required_present:false ~writable:true
          ~selection_precedence:(Some 3) ~user_precedence:5
     && not
          (C.can_change_default ~required_present:false
             ~writable:true ~selection_precedence:(Some 7)
             ~user_precedence:5));
   check "provider summary supported fields and editability"
     (C.supported_fields ~id:"amazon-bedrock" ~is_builtin:true
        ~has_auth:true ~has_aws_credential_export:false
      = []
     && C.supported_fields ~id:"amazon-bedrock" ~is_builtin:true
          ~has_auth:false ~has_aws_credential_export:true
        = [ "aws.region" ]
     && C.supported_fields ~id:"custom" ~is_builtin:false
          ~has_auth:false ~has_aws_credential_export:false
        = [ "name"; "base_url"; "env_key" ]
     && not
          (C.field_is_writable ~writable:true
             ~allowlist_present:true ~id:"custom"
             ~requirements_defines:false
             ~higher_layer_defines:false)
     &&
     let name, rename, ext_auth, base, settings, can_edit =
       C.summarize_provider ~id:"amazon-bedrock" ~is_builtin:true
         ~builtin_name:(Some "Amazon Bedrock") ~config_name:None
         ~external_auth_config:false ~openai_base_url:None
         ~config_base_url:(Some "https://example.com")
         ~aws_profile:(Some "p") ~aws_region:None ~project_id:None
         ~location:None ~credential_file:None ~env_key:None
         ~field_writable:(fun _ -> true)
     in
     name = "Amazon Bedrock Mantle" && not rename && not ext_auth
     && base = Some "https://example.com"
     && settings = C.Settings_bedrock (Some "p", None) && can_edit);
   check "provider write validation allocation and key paths"
     (C.validate_custom_patch
        ~base_url:(Some (Some "https://example.com"))
        ~env_key:(Some (Some "1BAD")) ~existing_external_auth:false
        ~existing_name:None ~target_id:None
        ~patch_name:(Some "Mine")
      = Error C.Patch_bad_env_key
     && C.validate_custom_patch ~base_url:None ~env_key:None
          ~existing_external_auth:false ~existing_name:None
          ~target_id:None ~patch_name:(Some " OpenAI ")
        = Error C.Patch_reserved_name
     && C.allocate_custom_id ~name:"My Gateway!"
          ~is_taken:(fun id -> id = "my-gateway")
        = "my-gateway-2"
     && C.allocate_custom_id ~name:"!!!" ~is_taken:(fun _ -> false)
        = "custom"
     && C.patch_fields
          [ ("base_url", Some (Some " https://x ")); ("env_key", Some None); ("name", None) ]
        = [ ("base_url", Some "https://x"); ("env_key", None) ]
     && C.check_patch_fields
          ~fields:[ ("env_key", Some "") ]
          ~supported:[ "env_key" ] ~writable:(fun _ -> true)
        = C.Fields_empty_value
     && C.provider_edit_key_path ~provider_id:"a\"b" ~field:"name"
        = "model_providers.\"a\\\"b\".name"
     && C.provider_write_extra_fields ~is_builtin:false
          ~fields:[ ("base_url", Some "https://x") ]
          ~user_provider_present:false ~user_provider_has_name:false
          ~existing_name:None ~existing_present:false
        = [ ("wire_api", Some "responses") ]);
   check "credential remapping retention and validation scope"
     (C.path_has_providers_prefix
        [ "features"; "network_proxy"; "credentials"; "p1" ]
     && C.credential_persist_segments ~strategy_upsert:true
          ~representation_switch:true ~segments:[ "x" ]
        = [ "shell_environment_policy" ]
     && C.definitions_update ~deeper_than_providers:false
          ~update_present:false ~strategy_upsert:false
          ~value_present:true ~value_is_bool:true
        = C.Definitions_keep
     && C.definitions_update ~deeper_than_providers:false
          ~update_present:false ~strategy_upsert:false
          ~value_present:true ~value_is_bool:false
        = C.Definitions_clear
     && C.credential_restored_id ~strategy_upsert:true
          ~update_has_env:true ~definition_retained:true
          ~definition_differs_from_current:true
     && C.same_credential_source ~windows:true "Token" "token"
     && not (C.same_credential_source ~windows:false "Token" "token")
     && C.remapping_validation_needed ~user_reached:true
          ~still_in_user_config:true ~current_present:true
          ~changed:true ~old_parses:true ~old_valid:true
          ~receives_source:false
     && not
          (C.remapping_validation_needed ~user_reached:false
             ~still_in_user_config:true ~current_present:true
             ~changed:true ~old_parses:true ~old_valid:true
             ~receives_source:true));
   check "startup args sign-out and load failure decisions"
     (C.startup_args_valid ~sign_out:true ~oauth:false ~print:true
        ~client_info:true ~other_mode:false
     && not
          (C.startup_args_valid ~sign_out:true ~oauth:true
             ~print:true ~client_info:false ~other_mode:false)
     && C.startup_mode_decision ~oauth:true ~manager_ok:false
          ~read_ok:false
        = C.Startup_serve_oauth `Manager_error
     && C.startup_sign_out_guard ~sign_out:true
          ~workload_identity:true ~env_token_present:false
        <> Ok ()
     && C.startup_load_failure ~sign_out:true
          ~server_has_oauth:true ~action_relogin:true
          ~safe_to_auto_logout:(Some false)
        = C.Load_use_bootstrap
     && C.startup_load_failure ~sign_out:false
          ~server_has_oauth:false ~action_relogin:true
          ~safe_to_auto_logout:(Some false)
        = C.Load_confirm_saved_account_recovery
     && C.startup_load_failure ~sign_out:false
          ~server_has_oauth:true ~action_relogin:true
          ~safe_to_auto_logout:None
        = C.Load_credentials_unreadable
     && C.logout_cli_route ~active_is_chatgpt:false
        = `Single_account);
   check "startup oauth routing guards and cancel steps"
     (C.startup_oauth_route ~method_:"bogus" ~manager_ok:false
        ~active:false ~params_parse_ok:false
      = C.Oauth_unknown_method
     && C.startup_oauth_route
          ~method_:"configRequirements/read" ~manager_ok:true
          ~active:true ~params_parse_ok:true
        = C.Oauth_read_blocked_active
     && C.startup_login_guard ~target_is_config_server:true
          ~model_provider_present:false ~device_auth:true
          ~active:false ~session_present:true ~url_handoff:true
        = C.Login_device_auth
     && C.startup_login_guard ~target_is_config_server:true
          ~model_provider_present:false ~device_auth:false
          ~active:false ~session_present:false ~url_handoff:false
        = C.Login_not_configured
     && C.startup_cancel_steps ~active:true
        = [
            "cancel-attempt";
            "await-login";
            "reply-login";
            "reply-cancel";
          ]
     && C.startup_login_reply ~succeeded:false ~cancelled:true
        = Error
            ( -32600,
              "Configuration server sign-in was cancelled" ));
   check "otel reload loop decisions"
     (C.otel_layers ~provider_present:false
        ~logger_layer_present:false
      = [ "reloadable-logger"; "reloadable-tracing-bridge" ]
     && C.otel_reload_action C.Otel_auth_changed
        = `Reload_after_ms 50
     && C.otel_reload_effects C.Otel_reload_install_failed
        = [ "warn"; "keep-provider"; "keep-pending-gateway" ]
     && C.otel_metrics_effect ~next_has_metrics:false
          ~previous_has_metrics:true
        = Some "disable-global-recording");
   check "feedback admission tag trust and metadata scan"
     (F.feedback_admission ~save:false ~feedback_enabled:false
        ~save_path_absolute:true ~permit_available:true
        ~thread_id_valid:true
      = F.Feedback_disabled
     && F.feedback_admission ~save:true ~feedback_enabled:false
          ~save_path_absolute:true ~permit_available:true
          ~thread_id_valid:true
        = F.Feedback_admitted
     && F.feedback_admission ~save:false ~feedback_enabled:true
          ~save_path_absolute:true ~permit_available:false
          ~thread_id_valid:true
        = F.Feedback_overloaded
     && F.cot_removed_tag ~client_value:(Some "true")
          ~thread_value:None
        = None
     && F.apply_feedback_turn_metadata
          ~tags:
            [
              ("custom", "kept");
              ("prompt_hash", "client");
              ("prompt_version", "v1");
            ]
          ~metadata:
            (Some (Some ("m", Some "High"), Some "rollout-hash"))
        = [
            ("custom", "kept");
            ("model", "m");
            ("effort", "Some(High)");
            ("prompt_hash", "rollout-hash");
          ]
     && F.normalized_prompt "actual  developer\r\nprompt\t"
        = "actual developer prompt"
     &&
     let state =
       F.metadata_scan_step ~reported_turn:(Some "t1")
         { F.prompt_hash = None; turn = None }
         (`Turn_context (Some "t1", "m1", None))
     in
     let state =
       F.metadata_scan_step ~reported_turn:(Some "t1") state
         `File_too_large
     in
     state.turn = Some ("m1", None));
   check "feedback doctor tags and log collection decisions"
     (F.doctor_command_args ~workspace:"/gone"
      = [ "--cd"; "/gone"; "doctor"; "--json"; "--feedback" ]
     && F.doctor_outcome ~spawn_ok:true ~timed_out:true
          ~has_json_start:true ~json_valid:true
        = F.Doctor_skipped
     && List.assoc "doctor_fail_count"
          (F.doctor_report_tags ~overall_status:(Some "fail")
             ~checks:
               [
                 (Some "a", "ok");
                 (Some "b", "warning");
                 (Some "c", "fail");
                 (None, "fail");
               ])
        = "2"
     && F.legacy_logs_read ~log_dir_configured:false
          ~sqlite_logs_present:true
     && not
          (F.sqlite_logs_kept ~write_failure:true
             ~logs_present:true)
     && F.tool_cache_attachments ~tools_cache_is_file:true
          ~auth_present:true ~auth_uses_backend:false
          ~directory_cache_is_file:true
        = [ "codex-apps-tools-cache.json" ]);
   check "feedback history attachment and thread index bounds"
     (F.history_file_qualifies ~include_ancestors:false
        ~is_explicit:true ~filename:"rollout.jsonl.zst"
     && F.history_base_decision ~include_ancestors:true
          ~has_base:true ~source_home_is_home:false
          ~end_offset:10 ~already_known:false ~prefix_count:0
          ~parent_found:true ~parent_home_is_home:true
        = F.History_external_parent
     && F.snapshot_decision ~snapshot_present:false
          ~upload_paths_present:true
          ~remaining:(F.max_decoded_upload_bytes - 1)
        = F.Snapshot_deferred
     && F.snapshot_decision ~snapshot_present:false
          ~upload_paths_present:false ~remaining:0
        = F.Snapshot_failed
     && F.history_prefix_redundant ~prefix_id:(Some "id")
          ~snapshot_id:(Some "id") ~snapshot_len:100 ~prefix_end:50
          ~snapshot_is_rollout:true
     &&
     let selected, omitted, unlisted =
       F.feedback_thread_selection ~reported:"r"
         ~subtree:
           [ "a"; "b"; "c"; "d"; "e"; "f"; "g"; "h"; "i"; "r" ]
         ~failure_ids:[ "a" ]
     in
     List.length selected = 8 && List.hd selected = "r"
     && List.nth selected 1 = "a" && omitted <> [] && unlisted = 0);
   check "model request share gates and turn selection"
     (F.allows_direct_share ~feedback_enabled:true
        ~runtime_agent_instances:false ~first_party_auth_path:true
        ~supports_backend_routes:true ~gateway_oauth_present:false
        ~openai_api_url:true
        ~base_url_has_query_or_fragment:false
     && F.share_turn_ids
          ~history_newest_first:[ "u3"; "u2"; "sel"; "u1" ]
          ~selected:"sel" ~is_uuid:(fun _ -> true)
          ~selected_is_current:false
        = Some [ "u1"; "sel" ]
     && F.share_turn_ids ~history_newest_first:[ "u1" ]
          ~selected:"sel" ~is_uuid:(fun _ -> true)
          ~selected_is_current:false
        = None
     && F.share_root_turn ~turn_id:"t" ~root_turn_id:None
     && not
          (F.share_root_turn ~turn_id:"t"
             ~root_turn_id:(Some "other")));
   check "external migration protocol and processor decisions"
     (F.migration_item_type_wire F.Mig_agents_md = "AGENTS_MD"
     && F.migration_item_type_of_wire "SESSIONS"
        = Some F.Mig_sessions
     && F.completed_type_order
          [ F.Mig_memory; F.Mig_sessions; F.Mig_config; F.Mig_memory ]
        = [ F.Mig_config; F.Mig_sessions; F.Mig_memory ]
     && F.detect_session_limits ~max_age_days:None
          ~max_sessions:None
        = (30 * 24 * 60 * 60, 50)
     && F.memory_import_settings ~config_load_ok:false
          ~feature_enabled:true ~version:"V2"
        = (false, "V1")
     && F.import_guard ~has_memory_item:true ~include_memory:false
          ~memory_selection_empty:true
        = F.Import_memory_disabled
     && F.migration_needs_runtime_refresh [ F.Mig_sessions ]
        = false
     && F.migration_needs_runtime_refresh [ F.Mig_plugins ]
     && F.import_flow ~has_items:true ~pending_sessions:false
          ~pending_plugins:false
        = F.Import_sync_completion
     && F.session_validation ~resolved:`Missing
          ~already_selected:false
        = F.Session_undetected
     && not (F.sync_import_includes F.Mig_sessions)
     && F.connector_merge_key "GitHub" = "github"));

  (* deepening round 14: realtime/voice and user-verification
     Partial modules; census verdicts clear realtime, voice,
     audio and user-verification entries in scope *)
  (let module R =
     Codex_appserver.Codex_appserver_realtime_voice_semantics
   in
   let module U =
     Codex_appserver.Codex_appserver_user_verification_semantics
   in
   check_eq "deepening14 modules transcribed" "11"
     (string_of_int
        (List.length R.transcribed_modules
        + List.length U.transcribed_modules));
   check_eq "deepening14 upstream lines transcribed" "1763"
     (string_of_int
        (List.fold_left (fun a (_, n) -> a + n) 0
           R.transcribed_modules
        + List.fold_left (fun a (_, n) -> a + n) 0
            U.transcribed_modules));
   check "realtime item frame projection and wire tags"
     (R.realtime_item_live_projection (R.Frame ("user", "hi"))
      = R.Transcript_segment ("user", "hi")
     && R.realtime_item_from_persisted (R.Frame ("user", "hi"))
        = R.Frame ("user", "hi")
     && R.realtime_item_content_tag
          (R.Turn_input_accepted ("h", "t", "steer", [], "i", "x"))
        = "turnInputAccepted"
     && R.realtime_frame_channel_fields = [ "voice_transcript" ]
     && not (R.realtime_item_observed_at_serialized None)
     && R.realtime_bem_presentation_wire (`Inline_visualization 2)
        = ("inlineVisualization", [ ("index", 2) ]));
   check "realtime start defaults and transport wire"
     (R.realtime_start_required_fields
      = [ "threadId"; "outputModality" ]
     && not (R.realtime_start_prompt_serialized None)
     && R.realtime_start_prompt_serialized (Some None)
     && not (R.realtime_start_backend_reasoning_serialized false)
     && R.realtime_initial_items_admitted ~version:`V3 ~count:128
          ~estimated_tokens:8192
     && not
          (R.realtime_initial_items_admitted ~version:`V2 ~count:1
             ~estimated_tokens:1)
     && not (R.realtime_handoff_mode_applies `V1)
     && R.realtime_include_startup_context None
     && R.realtime_append_text_role_default = `User
     && R.realtime_transport_tag
          (R.Transport_existing_call ("live_1", false))
        = "existingCall"
     && not (R.realtime_observer_flag_serialized false)
     && List.length R.realtime_notification_fields = 11);
   check "voice backend trusted route and loopback gate"
     (R.is_voice_backend_url
        "https://chatgpt.com/backend-api/codex-voice/live"
     && not
          (R.is_voice_backend_url
             "https://chatgpt.com/backend-api/codex-voice/live/")
     && R.validate_voice_endpoint ~origin:R.Origin_websocket
          ~configured:(Some "http://localhost:9/live")
        = Error
            "Voice Backend requires a local app-server connection"
     && R.validate_voice_endpoint ~origin:R.Origin_stdio
          ~configured:None
        = Error "Voice Backend is not configured on this host"
     && R.validate_voice_endpoint ~origin:R.Origin_stdio
          ~configured:(Some "http://127.0.0.1:9/live")
        = Ok "http://127.0.0.1:9/live"
     && (match
           R.validate_voice_endpoint ~origin:R.Origin_stdio
             ~configured:(Some "http://user@localhost/live")
         with
         | Error _ -> true
         | Ok _ -> false)
     && (match
           R.validate_voice_endpoint ~origin:R.Origin_stdio
             ~configured:(Some "https://example.com/live")
         with
         | Error _ -> true
         | Ok _ -> false));
   check "voice backend live gateway derivation"
     (R.live_voice_endpoints
        ~chatgpt_base_url:"https://chatgpt.com/backend-api/"
        ~configured:None
      = Ok
          ( "https://chatgpt.com/realtime/v1",
            "https://chatgpt.com/backend-api/codex-voice/live" )
     && R.live_voice_endpoints
          ~chatgpt_base_url:"https://chatgpt.com"
          ~configured:(Some "http://localhost:9/live")
        = Error "Voice Backend requires a matching ChatGPT gateway"
     && R.cli_voice_gateway ~chatgpt_base_url:"https://chatgpt.com"
          ~configured:None
        = Some "https://chatgpt.com/realtime/v1"
     && R.live_voice_endpoints
          ~chatgpt_base_url:"http://localhost:1"
          ~configured:(Some "http://localhost:2/live")
        = Ok
            ("http://localhost:1/realtime/v1", "http://localhost:2/live")
     && (match
           R.live_voice_endpoints
             ~chatgpt_base_url:"http://localhost:1/root"
             ~configured:(Some "http://localhost:2/live")
         with
         | Error _ -> true
         | Ok _ -> false));
   check "voice observer admission order and version default"
     (R.voice_observer_endpoint ~origin:R.Origin_stdio
        ~chatgpt_base_url:"https://chatgpt.com"
        ~transport:(Some R.Transport_websocket) ~version:(Some `V1)
        ~configured:None
      = R.Observer_not_selected
     && R.voice_observer_endpoint ~origin:R.Origin_stdio
          ~chatgpt_base_url:"https://chatgpt.com"
          ~transport:
            (Some (R.Transport_existing_call ("live_1", true)))
          ~version:None ~configured:None
        = R.Observer_attached
            "https://chatgpt.com/backend-api/codex-voice/live"
     && R.voice_observer_endpoint ~origin:R.Origin_stdio
          ~chatgpt_base_url:"https://chatgpt.com"
          ~transport:
            (Some (R.Transport_existing_call ("live_1", true)))
          ~version:(Some `V2) ~configured:None
        = R.Observer_rejected "Voice Backend requires realtime v3"
     && R.voice_observer_endpoint ~origin:R.Origin_websocket
          ~chatgpt_base_url:"https://chatgpt.com"
          ~transport:
            (Some (R.Transport_existing_call ("preview", true)))
          ~version:(Some `V1) ~configured:None
        = R.Observer_rejected
            "Voice Backend requires a local app-server connection");
   check "audio transcription eligibility and deadline slots"
     (R.audio_transcripts_install ~feature_enabled:true
        ~already_installed:false
     && not
          (R.audio_transcripts_install ~feature_enabled:true
             ~already_installed:true)
     && R.audio_transcription_eligible ~guardian_approval:true
          ~guardian_audio_transcription:true
          ~first_party_auth_path:true
     && not
          (R.audio_transcription_eligible ~guardian_approval:false
             ~guardian_audio_transcription:true
             ~first_party_auth_path:true)
     && R.transcription_timeout_secs = 30
     && R.transcription_provider_of_connect
          R.Connect_no_chatgpt_auth
        = R.Provider_none
     && R.transcription_provider_of_connect R.Connect_timed_out
        = R.Provider_noop
     && R.transcribe_slots ~deadline:30
          [
            (0, R.Clip_transcribed "a");
            (1, R.Clip_backend_error);
            (2, R.Clip_transcribed "b");
          ]
        = [ Some "a"; None; Some "b" ]
     && R.transcribe_slots ~deadline:30
          [ (0, R.Clip_timed_out); (1, R.Clip_transcribed "b") ]
        = [ None; None ]
     && R.transcribe_slots ~deadline:30
          [ (30, R.Clip_transcribed "late") ]
        = [ None ]);
   check "realtime history list defaults and bounds"
     (R.realtime_list_limit None = 100
     && R.realtime_order_default = `Observed_at
     && R.realtime_entry_in_observed_range ~from_ms:(Some 10)
          ~to_ms:(Some 20) ~observed_at_ms:10
     && not
          (R.realtime_entry_in_observed_range ~from_ms:(Some 10)
             ~to_ms:(Some 20) ~observed_at_ms:20)
     && R.realtime_coverage_wire `Pending = "pending"
     && R.realtime_list_invalid_thread_id "bad"
        = "invalid thread id: bad"
     && not R.realtime_list_acquires_runtime);
   check "user verification wire categories and older servers"
     (U.verification_error_details_of_wire ~tag:"failed"
        ~reason:"providerError" ~extra_fields:[]
      = Some (U.Details_failed "providerError")
     && U.verification_error_details_of_wire ~tag:"failed"
          ~reason:"userCancelled" ~extra_fields:[]
        = None
     && U.verification_error_details_of_wire ~tag:"failed"
          ~reason:"timeout" ~extra_fields:[ "native" ]
        = None
     && U.verification_proof_debug = "UserVerificationProof { .. }"
     && not
          (U.verification_enroll_registration_ready ~algorithm:None
             ~public_key:(Some "k"))
     && U.verification_cancel_unknown_is_noop
     && not U.verification_cancel_rolls_back_completed);
   check "user verification challenge validation bounds"
     ((match
         U.validate_verification_verify ~challenge:"aGk" ~title:"T"
           ~description:""
       with
       | Ok req -> req.U.challenge_bytes = "hi"
       | Error _ -> false)
     && (match
           U.validate_verification_verify ~challenge:"aGk=" ~title:"T"
             ~description:""
         with
         | Error _ -> true
         | Ok _ -> false)
     && (match
           U.validate_verification_verify ~challenge:"" ~title:"T"
             ~description:""
         with
         | Error _ -> true
         | Ok _ -> false)
     && (match
           U.validate_verification_verify ~challenge:"aGk" ~title:""
             ~description:""
         with
         | Error _ -> true
         | Ok _ -> false)
     && U.decode_base64url_no_pad "-_" = Some "\xfb");
   check "user verification admission order and guard"
     (U.verification_admission ~origin:`Websocket
        ~operation:U.Op_verify ~params_valid:false
        ~has_identity:false ~platform_supported:false
      = U.Admit_network_blocked
     && U.verification_admission ~origin:`Websocket
          ~operation:U.Op_status ~params_valid:true
          ~has_identity:false ~platform_supported:true
        = U.Admit_status_unavailable
     && U.verification_admission ~origin:`Stdio
          ~operation:U.Op_enroll ~params_valid:true
          ~has_identity:true ~platform_supported:false
        = U.Admit_unavailable
     && U.verification_admission ~origin:`Stdio
          ~operation:U.Op_verify ~params_valid:false
          ~has_identity:true ~platform_supported:true
        = U.Admit_invalid_params
     && U.verification_guard_active ~connection_closed:false
          ~cancelled:false ~auth_revision:3 ~captured_revision:3
          ~identity:(Some "u") ~captured_identity:(Some "u")
     && not
          (U.verification_guard_active ~connection_closed:false
             ~cancelled:false ~auth_revision:4 ~captured_revision:3
             ~identity:(Some "u") ~captured_identity:(Some "u")));
   check "user verification worker and native error mapping"
     (U.verification_worker_permits = 1
     && U.verification_timeout_secs = 120
     && U.verification_error_code (U.Details_invalid_request "x")
        = -32602
     && U.verification_error_code (U.Details_failed "timeout")
        = -32603
     && U.native_verification_error_map
          (U.Native_cancelled "interrupted")
        = ( U.Details_cancelled "interrupted",
            "User verification was cancelled." )
     && U.verification_post_delivery_check ~result_ok:true
     && not (U.verification_post_delivery_check ~result_ok:false)
     && not U.verification_delete_revokes_server_registration);
   check "user verification ownership and elicitation response"
     (U.verification_disconnect_retains ~owner:(Some 1)
        ~disconnected:2
     && not
          (U.verification_disconnect_retains ~owner:(Some 1)
             ~disconnected:1)
     && U.verification_auth_change_retains ~owner:None
          ~entry_revision:(Some 1) ~current_revision:(Some 2)
     && not
          (U.verification_auth_change_retains ~owner:(Some 1)
             ~entry_revision:(Some 1) ~current_revision:(Some 2))
     && U.verification_identity ~user_id:(Some "u")
          ~account_id:None
        = None
     && (U.elicitation_response_decision
           U.Elicit_accept_valid_proof)
          .U.keep_content
     && (U.elicitation_response_decision
           (U.Elicit_decline (Some "userCancelled")))
          .U.meta_reason
        = Some "userCancelled"
     && (U.elicitation_response_decision
           (U.Elicit_client_error true))
          .U.meta_reason
        = Some "interrupted"
     && (U.elicitation_response_decision U.Elicit_channel_closed)
          .U.action
        = "cancel");
   check "user verification stable export filtering"
     (U.export_ts_arm_removed
        ~mode_discriminator:(Some "openai/userVerification")
     && not
          (U.export_ts_arm_removed
             ~mode_discriminator:(Some "form"))
     && U.export_filter_json
          (J.Array
             [
               J.Object
                 [
                   ( "properties",
                     J.Object
                       [
                         ( "mode",
                           J.Object
                             [
                               ( "enum",
                                 J.Array
                                   [
                                     J.String
                                       "openai/userVerification";
                                   ] );
                             ] );
                       ] );
                 ];
               J.Object [ ("keep", J.Bool true) ];
             ])
        = J.Array [ J.Object [ ("keep", J.Bool true) ] ]));

  (* deepening round 15: thread-history projection and
     catalog/filesystem Partial modules; census verdicts clear
     thread-history, projection, live, item-builder, common,
     schema, model-list, experimental-feature, fs, fs-watch,
     models-refresh, permission-profile and collaboration
     entries in scope *)
  (let module H =
     Codex_appserver.Codex_appserver_thread_history_projection_semantics
   in
   let module C =
     Codex_appserver.Codex_appserver_catalog_filesystem_request_semantics
   in
   check_eq "deepening15 modules transcribed" "12"
     (string_of_int
        (List.length H.transcribed_modules
        + List.length C.transcribed_modules));
   check_eq "deepening15 upstream lines transcribed" "1739"
     (string_of_int
        (List.fold_left (fun a (_, n) -> a + n) 0
           H.transcribed_modules
        + List.fold_left (fun a (_, n) -> a + n) 0
            C.transcribed_modules));
   check "history dispatch and legacy admission"
     (H.history_event_handled "turnComplete"
     && not (H.history_event_handled "tokenCount")
     && H.rollout_item_dispatch "turnContext" = `Ignored
     && H.response_item_rebuilds ~role:"user" ~is_hook_prompt:true
     && not
          (H.response_item_rebuilds ~role:"user"
             ~is_hook_prompt:false)
     && H.user_message_closes_current ~opened_explicitly:false
          ~saw_compaction:false ~items_empty:false
     && not
          (H.user_message_closes_current ~opened_explicitly:false
             ~saw_compaction:true ~items_empty:true)
     && H.reasoning_append_target ~last_item_kind:(Some "reasoning")
        = `Append_last
     && H.reasoning_append_target ~last_item_kind:(Some "agentMessage")
        = `New_item
     && H.materialized_lifecycle_upserts ~kind:"plan"
          ~plan_text_empty:false ~has_environment:false
     && not
          (H.materialized_lifecycle_upserts ~kind:"userMessage"
             ~plan_text_empty:false ~has_environment:true)
     && not
          (H.record_item_times_admitted ~kind:"agentMessage"
             ~turn_known:true)
     && H.canonical_completed_at_ms 0 = None);
   check "history status mapping and collab ends"
     (H.guardian_history_status "denied" = Some "declined"
     && H.guardian_history_status "approved" = None
     && H.collab_spawn_status ~agent_status:"completed"
          ~has_receiver:false
        = "failed"
     && H.collab_wait_status [ "completed"; "errored" ] = "failed"
     && H.collab_wait_end_ignored ~existing_tool:(Some "wait")
          ~existing_status:(Some "failed")
     && H.collab_wait_receivers [ "b"; "a" ] = [ "a"; "b" ]
     && H.review_entered_text None = "Review requested."
     && H.review_exited_text None
        = "Reviewer failed to output a response."
     && H.review_upsert_target ~turn_id:(Some "t")
          ~current_matches:false ~known_turn:false
        = `Open_named);
   check "history turn targeting rollback and finish"
     (H.abort_target ~abort_turn_id:(Some "old")
        ~current_id:(Some "active") ~current_generated:false
        ~finished_ids:[ "old" ]
      = H.Target_finished
     && H.abort_target ~abort_turn_id:(Some "other")
          ~current_id:(Some "active") ~current_generated:false
          ~finished_ids:[]
        = H.Target_none
     && H.complete_target ~complete_turn_id:"old"
          ~current_id:(Some "active") ~finished_ids:[ "old" ]
        = H.Target_finished
     && H.completed_turn_status ~has_error:true ~status:"inProgress"
        = "failed"
     && H.completed_turn_status ~has_error:false
          ~status:"interrupted"
        = "interrupted"
     && H.rollback_removed_ids ~turn_ids:[ "a"; "b"; "c" ]
          ~num_turns:2
        = [ "b"; "c" ]
     && H.rollback_removed_ids ~turn_ids:[ "a" ] ~num_turns:5
        = [ "a" ]
     && H.rollback_next_item_index ~remaining_item_count:4 = 5
     && H.finish_keeps_turn ~items_empty:true
          ~opened_explicitly:false ~saw_compaction:true
     && H.upsert_target ~turn_id:(Some "ghost") ~known_turn:false
        = `Dropped
     && H.scoped_turn_id "" = None);
   check "legacy user input reconstruction order"
     (H.user_text_included ~message:"  " ~has_text_elements:true
     && not (H.user_text_included ~message:"  " ~has_text_elements:false)
     && H.user_image_order ~complete_order:true
          ~order:[ `File; `Inline; `File ] ~inline_count:1
          ~file_count:2
        = [ H.File_image 0; H.Inline_image 0; H.File_image 1 ]
     && H.user_image_order ~complete_order:false ~order:[]
          ~inline_count:1 ~file_count:1
        = [ H.Inline_image 0; H.File_image 0 ]
     && H.user_audio_source ~complete_order:false
          ~has_references:true ~has_inline:true
        = `References
     && H.dynamic_content_kind "inputAudio" = Some "inputAudio");
   check "stateless rollout projection"
     (H.project_rollout_line ~item_kind:"eventMsg"
        ~event_kind:"turnStarted" ~has_error:false ~has_turn_id:true
      = H.Project_turn "inProgress"
     && H.project_rollout_line ~item_kind:"eventMsg"
          ~event_kind:"turnComplete" ~has_error:true ~has_turn_id:true
        = H.Project_turn "failed"
     && H.project_rollout_line ~item_kind:"eventMsg"
          ~event_kind:"turnAborted" ~has_error:false
          ~has_turn_id:false
        = H.Project_empty
     && H.project_rollout_line ~item_kind:"eventMsg"
          ~event_kind:"itemCompleted" ~has_error:false
          ~has_turn_id:true
        = H.Project_item
     && H.project_rollout_line ~item_kind:"turnContext"
          ~event_kind:"" ~has_error:false ~has_turn_id:false
        = H.Project_empty);
   check "summary view and delivered prompt envelopes"
     (let item id kind delivered =
        {
          H.summary_id = id;
          summary_kind = kind;
          summary_delivered_prompt = delivered;
        }
      in
      List.map
        (fun i -> i.H.summary_id)
        (H.project_summary_items `Summary
           [
             item "c" "contextCompaction" false;
             item "p" "functionCallOutput" true;
             item "u" "userMessage" false;
             item "a1" "agentMessage" false;
             item "a2" "agentMessage" false;
           ])
      = [ "p"; "a2" ]
     && H.project_summary_items `Not_loaded
          [ item "u" "userMessage" false ]
        = []
     && H.is_delivered_prompt ~kind_is_prompt:false ~has_kind:false
          ~namespace:(Some "agent") ~name:"automation_run"
          ~text:" run " ~is_steer:false
     && not
          (H.is_delivered_prompt ~kind_is_prompt:true ~has_kind:true
             ~namespace:None ~name:"x" ~text:"  " ~is_steer:false)
     && H.is_delivered_prompt ~kind_is_prompt:false ~has_kind:false
          ~namespace:(Some "codex_app") ~name:"send_message_to_thread"
          ~text:
            "<codex_delegation><source_thread_id>s</source_thread_id><input>i</input></codex_delegation>"
          ~is_steer:false);
   check "live projection retention eviction and caps"
     (H.live_snapshot_view ~in_progress_only:true ~requested:`Full
      = `Not_loaded
     && H.live_observe_effect "itemCompleted" = `Upsert_completed
     && H.live_error_fails ~will_retry:false ~turn_matches:true
     && H.live_replay_includes ~started_at_ms:(Some 1)
          ~completed_at_ms:None
     && H.live_eviction ~corrected:true
          ~previous_has_text_or_ui:true
        = `Keep_corrected
     && H.append_indexed_text [ "a" ] 2 "x" = [ "a"; ""; "x" ]
     && H.append_indexed_text [ "a" ] 1024 "x" = [ "a" ]
     && H.append_capped_command_output (Some "ab") "cd"
        = Some "abcd"
     &&
     (match
        H.append_capped_command_output None
          (String.make 20001 'x')
      with
     | Some s ->
         String.length s
         = String.length H.truncated_output_prefix + 20000
     | None -> false)
     && H.release_saved_mcp_result ~entry_turn_matches:true
          ~entry_completed:true ~live_completed:true
          ~results_equal:true);
   check "item builders guardian patch and display paths"
     (H.guardian_item_admitted ~action:"command"
        ~assessment_id:"sandbox-retry:1" ~has_target:true
      = false
     && H.guardian_item_admitted ~action:"writeStdin"
          ~assessment_id:"g" ~has_target:true
        = false
     && H.guardian_execve_argv ~program:"ls" ~argv:[ "ls"; "-l" ]
        = [ "ls"; "-l" ]
     && H.guardian_review_notification ~status:"denied" = `Completed
     && H.guardian_review_turn_id ~assessment_turn_id:""
          ~event_turn_id:"evt"
        = "evt"
     && H.diff_body ~diff:"@@\n\nMoved to: /tmp/new"
          ~move_path:(Some "/tmp/new")
        = "@@"
     && H.diff_body ~diff:"@@ tail" ~move_path:(Some "/tmp/new")
        = "@@ tail"
     && H.display_path_needs_quoting "a\"b"
     && H.rename_owner ~path_owner:None ~move_owner:(Some "remote")
        = Some "remote"
     && H.command_end_output "" = None);
   check "client response parts and schema canonicalization"
     (H.payload_into_client_response "interruptConversation" = None
     && H.payload_into_client_response "fsReadFileBytes"
        = Some "fs/readFile"
     && H.canonicalize_json
          (J.Array [ J.String "b"; J.String "a" ])
        = J.Array [ J.String "a"; J.String "b" ]
     && H.canonicalize_json
          (J.Array
             [
               J.Object [ ("$ref", J.String "#/definitions/B") ];
               J.Object [ ("$ref", J.String "#/definitions/A") ];
             ])
        = J.Array
            [
              J.Object [ ("$ref", J.String "#/definitions/A") ];
              J.Object [ ("$ref", J.String "#/definitions/B") ];
            ]
     && H.schema_experimental_of_env (Some "2")
        = Error
            "CODEX_APP_SERVER_SCHEMA_EXPERIMENTAL must be 0 or 1, \
             got \"2\""
     && H.normalize_ts_fixture
          (H.generated_ts_header ^ "a\r\nb\r")
        = "a\nb\n");
   check "rpc experimental and precomputed export rules"
     (C.jsonrpc_version = "2.0"
     && not C.jsonrpc_field_sent
     && C.request_id_display (C.Id_integer 7) = "7"
     && C.rpc_request_fields ~has_params:false ~has_trace:true
        = [ "id"; "method"; "trace" ]
     && C.experimental_required_message "thread/fork"
        = "thread/fork requires experimentalApi capability"
     && C.experimental_reason_of_list [ None; Some "x" ] = Some "x"
     && List.length C.v2_modules = C.v2_module_count
     && C.default_generate_ts_options.C.run_prettier
     && C.export_set_of_experimental true = `Experimental
     && C.validated_export_path "v2/Thread.ts"
        = Ok "v2/Thread.ts"
     && (match C.validated_export_path "../escape.ts" with
        | Error _ -> true
        | Ok _ -> false)
     && C.trim_trailing_line_whitespace "a  \nb\t" = "a\nb");
   check "catalog pagination shared rules"
     ((match C.model_page ~total:5 ~limit:(Some 2) ~cursor:None with
      | Ok page ->
          page.C.page_start = 0 && page.C.page_end = 2
          && page.C.next_cursor = Some "2"
      | Error _ -> false)
     && (match
           C.model_page ~total:5 ~limit:(Some 0)
             ~cursor:(Some "4")
         with
        | Ok page -> page.C.page_end = 5 && page.C.next_cursor = None
        | Error _ -> false)
     && C.model_page ~total:5 ~limit:None ~cursor:(Some "x")
        = Error "invalid cursor: x"
     && C.feature_page ~total:3 ~limit:None ~cursor:(Some "9")
        = Error "cursor 9 exceeds total feature flags 3"
     && (match C.model_page ~total:0 ~limit:None ~cursor:(Some "x") with
        | Ok page -> page.C.next_cursor = None
        | Error _ -> false));
   check "model catalog routing and refresh worker"
     (C.supported_models [ ("a", false); ("b", true) ]
        ~include_hidden:false
      = [ ("a", false) ]
     && C.use_catalog_order ~provider_id:"openai"
          ~supports_backend_routes:true ~has_catalog_url:false
          ~all_provider_origin:true
     && not
          (C.use_catalog_order ~provider_id:"custom"
             ~supports_backend_routes:true ~has_catalog_url:true
             ~all_provider_origin:true)
     && C.named_provider_route ~needs_reload:false
          ~active_provider_id:"openai" ~provider_id:"custom"
          ~reload_ok:true ~reloaded_provider_id:None
        = `Temporary_manager
     && C.catalog_needs_reload_after ~used_defaults:true
     && C.gateway_auth_failure ~definition_changed:true
          ~explicit_provider:false ~default_changed:false
          ~auth_error:"auth"
        = "Model provider settings changed. Restart Codex to apply \
           them, then retry fetching the model list"
     && C.models_refresh_interval_secs = 270
     && C.refresh_worker_step ~cancelled:false ~catalog_alive:true
        = `Refresh
     && not C.refresh_log_includes_error_detail);
   check "experimental feature list and enablement"
     (C.feature_stage_wire `Under_development = "underDevelopment"
     && C.feature_display_fields ~stage:`Stable = `Null
     && C.feature_included ~audience_allowed:true
          ~names:(Some [ "a" ]) ~name:"b"
        = false
     && C.compact_feature_row ~has_display:true = `Full
     && C.compact_feature_row ~has_display:false = `State_tuple
     && not (C.feature_states_serialized ~compact:true ~page_empty:true)
     && C.feature_list_thread_error (`Not_found "t")
        = "thread not found: t"
     &&
     (let kept, invalid =
        C.enablement_filter
          [ ("known", true); ("bogus", false) ]
          ~is_canonical:(fun k -> k = "known")
          ~is_supported:(fun _ -> true)
      in
      kept = [ ("known", true) ] && invalid = [ ("bogus", false) ])
     && C.enablement_noop []
     && C.enablement_reload_scope ~changed:false = `Unapplied
     && C.background_migration_starts ~requested:true
          ~already_enabled:false ~now_enabled:true);
   check "permission collaboration and fs wire defaults"
     (C.permission_profile_fields = [ "id"; "description"; "allowed" ]
     && C.collaboration_mask_fields
        = [ "name"; "mode"; "model"; "reasoning_effort" ]
     && C.collaboration_reasoning_serialized (Some None) = `Null
     && C.fs_create_directory_recursive None
     && C.fs_remove_defaults ~recursive:None ~force:(Some false)
        = (true, false)
     && not (C.fs_copy_recursive_serialized false)
     && C.fs_metadata_size ~is_file:false ~size:9 = None
     && C.fs_metadata_time None = 0
     && List.length C.fs_methods = 10);
   check "fs admission base64 and copy decisions"
     (C.fs_path_absolute "/tmp/x"
     && not (C.fs_path_absolute "tmp/x")
     && C.valid_base64 "aGk="
     && not (C.valid_base64 "aGk")
     && not (C.valid_base64 "aG!=")
     && C.fs_write_base64_error "bad"
        = "fs/writeFile requires valid base64 dataBase64: bad"
     && C.fs_error_kind `Invalid_input = `Invalid_request
     && C.fs_copy_admission ~source_kind:`Directory
          ~recursive:false ~into_descendant:false
        = `Reject_needs_recursive
     && C.fs_copy_admission ~source_kind:`Special ~recursive:true
          ~into_descendant:false
        = `Reject_special
     && C.fs_copy_child_action `Symlink = `Preserve_link
     && C.fs_copy_child_action `Special = `Ignore);
   check "fs watch registry scoping and debounce"
     (C.fs_changed_debounce_ms = 200
     &&
     (let key =
        { C.watch_connection = 1; C.watch_id = "watch-head" }
      in
      match C.watch_register [] key with
      | Error _ -> false
      | Ok keys ->
          C.watch_register keys key
          = Error "watchId already exists: watch-head"
          && C.watch_unregister keys
               { C.watch_connection = 2; C.watch_id = "watch-head" }
             = keys
          && C.watch_connection_closed
               (key
               :: [
                    {
                      C.watch_connection = 2;
                      C.watch_id = "watch-packed-refs";
                    };
                  ])
               1
             = [
                 {
                   C.watch_connection = 2;
                   C.watch_id = "watch-packed-refs";
                 };
               ])
     && C.watch_changed_paths ~root:"/repo" [ "b"; "a" ]
        = [ "/repo/a"; "/repo/b" ]
     && not (C.watch_notify [])
     && C.watch_missing_target_allowed
     && C.unwatch_waits_for_task));


  (* deepening round 16: turn-cost/sandbox/project and
     remote-control/bootstrap Partial modules; census verdicts
     clear turn-cost, windows-sandbox, project, remote-control,
     analytics, logging, code-mode-host, thread-resume-account,
     application-network and in-process entries in scope *)
  (let module T =
     Codex_appserver.Codex_appserver_turn_cost_sandbox_project_semantics
   in
   let module B =
     Codex_appserver.Codex_appserver_remote_control_bootstrap_semantics
   in
   check_eq "deepening16 modules transcribed" "15"
     (string_of_int
        (List.length T.transcribed_modules
        + List.length B.transcribed_modules));
   check_eq "deepening16 upstream lines transcribed" "2916"
     (string_of_int
        (List.fold_left (fun a (_, n) -> a + n) 0
           T.transcribed_modules
        + List.fold_left (fun a (_, n) -> a + n) 0
            B.transcribed_modules));
   check "turn cost spawn observe and probe gates"
     (T.turn_cost_spawn ~log_exporter_otlp:false
        ~metrics_exporter_otlp:true ~is_amazon_bedrock:false
     && not
          (T.turn_cost_spawn ~log_exporter_otlp:true
             ~metrics_exporter_otlp:false ~is_amazon_bedrock:true)
     && T.turn_cost_backend ~is_openai:false = `Model_provider
     && T.turn_cost_observe_admitted ~provider_matches:true
          ~backend_is_open_ai:true ~auth_kind:`Chatgpt
     && not
          (T.turn_cost_observe_admitted ~provider_matches:true
             ~backend_is_open_ai:true ~auth_kind:`Other)
     && T.turn_cost_observation_kind "turnAborted"
        = Some (`Finished true)
     && T.turn_cost_observation_kind "agentMessage" = None
     && T.turn_cost_probe_availability ~backend_is_open_ai:true
          (`Error_status (Some 403))
        = T.Awaiting_auth_change
     && T.turn_cost_probe_availability ~backend_is_open_ai:false
          (`Error_status (Some 403))
        = T.Retry_probe
     && T.turn_cost_probe_availability ~backend_is_open_ai:false
          (`Error_status (Some 404))
        = T.Disabled
     && T.turn_cost_probe_availability ~backend_is_open_ai:true
          `Ok_none
        = T.Awaiting_auth_change
     && T.turn_cost_ticker_action T.Retry_probe = `Reprobe
     && not (T.turn_cost_records_observation T.Disabled));
   check "turn cost record poll process and retry"
     (T.turn_cost_record_started ~tracked_count:4096
        ~already_tracked:false
      = `Ignore
     && T.turn_cost_record_response ~status:(Some T.Running)
          ~expected_count:4096
        = `Remove_turn
     && T.turn_cost_record_finished ~status:(Some T.Completed)
          ~interrupted:true
        = None
     && T.turn_cost_due_turns
          [ ("a", T.Completed, 10); ("b", T.Running, 0);
            ("c", T.Interrupted, 20) ]
          ~now:10
        = [ "a" ]
     && T.turn_cost_poll_outcome `Ok_none = `Leave_untouched
     && T.turn_cost_response_count ~responses_len:None
          ~event_count:(Some 3)
        = Some 3
     && T.turn_cost_process_decision ~priced:true ~has_total:true
          ~response_count:(Some 1) ~expected_count:2
        = `Retry
     && T.turn_cost_process_decision ~priced:true ~has_total:true
          ~response_count:(Some 2) ~expected_count:2
        = `Emit
     && T.turn_cost_retry ~attempt_count:4 = `Drop_turn
     && T.turn_cost_retry ~attempt_count:0 = `Retry_after 150
     && T.turn_cost_query_route ~backend_is_open_ai:false
          ~auth_kind:`Api_key ~gateway_openai_delivery:true
          ~requires_openai_auth:false
        = `No_query
     && T.turn_cost_query_route ~backend_is_open_ai:true
          ~auth_kind:`Chatgpt ~gateway_openai_delivery:false
          ~requires_openai_auth:false
        = `Chatgpt_costs);
   check "chatgpt turn cost visibility settlement and format"
     (T.chatgpt_cost_thread_key None = ""
     && T.chatgpt_visible_total_usd_micros ~converted:(Some 120L)
          ~native:T.chatgpt_legacy_native_usd_micros
        = Some 120L
     && T.chatgpt_visible_total_usd_micros ~converted:None
          ~native:(Some 0L)
        = None
     && T.chatgpt_visible_total_usd_micros ~converted:(Some (-1L))
          ~native:(Some 0L)
        = None
     && T.chatgpt_visible_total_usd_micros ~converted:(Some 0L)
          ~native:(Some 0L)
        = Some 0L
     && T.chatgpt_cost_admitted ~requested:true ~tracked:true
          ~visible_micros:(Some 5L)
          ~settled_ids:(Some [ "r1"; "r2" ]) ~expected_ids:[ "r1" ]
     && not
          (T.chatgpt_cost_admitted ~requested:true ~tracked:true
             ~visible_micros:(Some 5L)
             ~settled_ids:(Some [ "r1" ])
             ~expected_ids:[ "r1"; "r2" ])
     && not
          (T.chatgpt_cost_admitted ~requested:true ~tracked:true
             ~visible_micros:(Some 5L) ~settled_ids:(Some [])
             ~expected_ids:[])
     && T.chatgpt_cost_total_usd 1_234_567L = "1.234567"
     && T.chatgpt_cost_total_usd 0L = "0.000000");
   check "windows sandbox readiness mode and setup config"
     (T.windows_sandbox_readiness ~is_windows:false ~is_mxc:true
        ~level:`Elevated ~setup_complete:true
      = `Not_configured
     && T.windows_sandbox_readiness ~is_windows:true ~is_mxc:true
          ~level:`Disabled ~setup_complete:false
        = `Ready
     && T.windows_sandbox_readiness ~is_windows:true ~is_mxc:false
          ~level:`Restricted_token ~setup_complete:false
        = `Ready
     && T.windows_sandbox_readiness ~is_windows:true ~is_mxc:false
          ~level:`Elevated ~setup_complete:false
        = `Update_required
     && not
          (T.windows_sandbox_setup_mode_allowed
             ~allowed_modes:[ `Elevated ] ~requested:`Unelevated)
     && fst (T.windows_sandbox_setup_mode_error "x") = -32600
     && T.windows_sandbox_setup_config ~requested_cwd:None
          ~fallback_cwd:"/srv"
        = ("/srv", Some [])
     && T.windows_sandbox_setup_config
          ~requested_cwd:(Some "/work") ~fallback_cwd:"/srv"
        = ("/work", None)
     && T.windows_sandbox_readiness_async_refresh ~is_windows:true
          ~registered_core_requested:true ~is_mxc:false
          ~level_elevated:true ~workload_identity:false
     && T.windows_sandbox_completion ~mode:`Elevated
          ~result:(Error "boom")
        = (`Elevated, false, Some "boom"));
   check "windows sandbox service provisioning fallbacks"
     (T.windows_sandbox_service_provisioning ~mode_elevated:true
        ~registered_core_requested:false ~service_feature:true
        ~workload_identity:false
     && not
          (T.windows_sandbox_service_provisioning
             ~mode_elevated:true ~registered_core_requested:true
             ~service_feature:false ~workload_identity:true)
     && T.windows_sandbox_proxy_error_action
          ~registered_core_requested:false
        = `Warn_and_fall_back
     && (match
           T.windows_sandbox_proxy_error_action
             ~registered_core_requested:true
         with
        | `Fail _ -> true
        | `Warn_and_fall_back -> false)
     && T.windows_sandbox_disabled_profile_action
          ~registered_core_requested:false
        = `Skip_service
     && T.windows_sandbox_disabled_profile_action
          ~registered_core_requested:true
        = `Provision_via_service
     && (match
           T.windows_sandbox_unresolved_permissions_action
             ~registered_core_requested:true
         with
        | `Fail _ -> true
        | `Skip_service -> false));
   check "project list sort limit and validation"
     (T.project_list_sort ~sort_key:None
        ~sort_direction:(Some `Asc)
      = Error (-32602, "sortDirection requires sortKey")
     && T.project_list_sort ~sort_key:None ~sort_direction:None
        = Ok (`Position, `Asc)
     && T.project_list_sort ~sort_key:(Some `Recency_at)
          ~sort_direction:None
        = Ok (`Recency_at, `Desc)
     && T.project_list_limit None = 25
     && T.project_list_limit (Some 0) = 1
     && T.project_list_limit (Some 500) = 100
     && T.project_validate_name "  alpha " = Ok "alpha"
     && (match T.project_validate_name "  " with
        | Error (-32602, _) -> true
        | _ -> false)
     && (match
           T.project_validate_idempotency_key
             (String.make 513 'k')
         with
        | Error (-32602, _) -> true
        | _ -> false)
     && T.project_validate_thread_ids [ "a"; "a" ]
        = Error (-32602, "duplicate thread id: a"));
   check "project roots timestamps notifications and store errors"
     ((match
         T.project_validate_roots ~logical_paths:[ "/a"; "/b" ]
           ~resolved_paths:[ Some "/x"; Some "/x" ]
       with
      | Error (-32602, "duplicate resolved project root: /b") ->
          true
      | _ -> false)
     && T.project_timestamp_secs 1_999 = 1
     && T.project_recency_secs (-1) = -1
     && T.project_recency_secs 1_999 = 1
     && not (T.project_create_notifies ~created:false)
     && T.project_move_notifies `Moved
     && not (T.project_move_notifies `Unchanged)
     && T.project_store_error ~operation:"project/list"
          `Unsupported
        = (-32601, "project/list is unavailable without sqlite state")
     && T.project_store_error ~operation:"project/import"
          (`Internal "thread not found: t")
        = (-32602, "thread not found: t")
     && fst
          (T.project_store_error ~operation:"project/read"
             (`Internal "boom"))
        = -32603);
   check "remote control wire shapes and pairing validation"
     (B.remote_control_connection_status_wire `Connecting
      = "connecting"
     && B.remote_control_clients_list_order_wire `Desc = "desc"
     && B.remote_control_clients_revoke_response_fields = []
     && B.remote_control_ephemeral_skipped_when_false
     && B.remote_control_pairing_status_params
          ~pairing_code:(Some "p") ~manual_pairing_code:None
        = Ok ()
     && (match
           B.remote_control_pairing_status_params
             ~pairing_code:(Some "p")
             ~manual_pairing_code:(Some "m")
         with
        | Error (-32600, _) -> true
        | _ -> false)
     && (match
           B.remote_control_pairing_status_params
             ~pairing_code:None ~manual_pairing_code:None
         with
        | Error (-32600, _) -> true
        | _ -> false)
     && B.remote_control_unavailable_error
        = ( -32603,
            "remote control is unavailable for this app-server" ));
   check "remote control error mapping and persistence"
     (B.remote_control_enable_error (`Unavailable "no") = (-32600, "no")
     && B.remote_control_enable_error
          (`Authentication_changed "changed")
        = (-32603, "changed")
     && B.remote_control_update_error ~kind:`Permission_denied
          ~message:"denied"
        = (-32600, "denied")
     && B.remote_control_update_error ~kind:`Invalid_input
          ~message:"bad"
        = (-32603, "bad")
     && B.remote_control_pairing_error ~kind:`Invalid_input
          ~message:"bad"
        = (-32600, "bad")
     && B.remote_control_client_management_error ~kind:`Would_block
          ~message:"busy"
        = (-32600, "busy")
     && not (B.remote_control_persists_preference ~ephemeral:true)
     && B.remote_control_persists_preference ~ephemeral:false
     && B.remote_control_persist_lock_action `Would_block
        = `Skip_silently
     && B.remote_control_persist_read_action `Not_found
        = `Empty_object);
   check "analytics log warning and code mode host admission"
     (B.analytics_client_decision ~first_party_auth_path:true
        ~header_resolution:(Error "x")
      = `Disabled
     && B.analytics_client_decision ~first_party_auth_path:false
          ~header_resolution:(Error "x")
        = `Enabled_default_headers
     && B.log_write_warning_message ~feedback_enabled:false
        = B.log_write_warning_without_feedback
     && B.log_write_warning_attempt ~already_failed:false
          ~sender_alive:false
        = `Latch_without_send
     && B.log_write_warning_attempt ~already_failed:true
          ~sender_alive:true
        = `No_attempt
     && B.code_mode_host_transport None = `Local
     && B.code_mode_host_parse_url "https://host.example"
        = Ok "https://host.example"
     && B.code_mode_host_parse_url "http://127.0.0.1:9000/"
        = Ok "http://127.0.0.1:9000/"
     && B.code_mode_host_parse_url "ws://host.example"
        = Error B.code_mode_host_scheme_error
     && B.code_mode_host_parse_url "https://user:secret@host.example"
        = Error B.code_mode_host_credentials_error
     && B.code_mode_host_parse_url "https://host.example/path"
        = Error B.code_mode_host_path_query_error
     && B.code_mode_host_parse_url "https://host.example/#frag"
        = Error B.code_mode_host_fragment_error);
   check "thread resume account check gates"
     (B.thread_resume_account_check ~feature_enabled:false
        ~client_name:(Some "codex-tui") ~has_rollout_path:true
        ~creator_user_id:(Some "u1") ~creator_account_id:None
        ~auth_is_chatgpt:true ~auth_user_id:(Some "u2")
        ~auth_account_id:None
      = Ok ()
     && B.thread_resume_account_check ~feature_enabled:true
          ~client_name:(Some "third-party") ~has_rollout_path:true
          ~creator_user_id:(Some "u1") ~creator_account_id:None
          ~auth_is_chatgpt:true ~auth_user_id:(Some "u2")
          ~auth_account_id:None
        = Ok ()
     && B.thread_resume_account_check ~feature_enabled:true
          ~client_name:(Some "codex_exec") ~has_rollout_path:true
          ~creator_user_id:None ~creator_account_id:None
          ~auth_is_chatgpt:true ~auth_user_id:(Some "u2")
          ~auth_account_id:None
        = Ok ()
     && B.thread_resume_account_check ~feature_enabled:true
          ~client_name:(Some "codex-tui") ~has_rollout_path:true
          ~creator_user_id:(Some "u1") ~creator_account_id:None
          ~auth_is_chatgpt:false ~auth_user_id:None
          ~auth_account_id:None
        = Ok ()
     && B.thread_resume_account_check ~feature_enabled:true
          ~client_name:(Some "codex-tui") ~has_rollout_path:true
          ~creator_user_id:(Some "u1") ~creator_account_id:None
          ~auth_is_chatgpt:true ~auth_user_id:(Some "u1")
          ~auth_account_id:None
        = Ok ()
     && (match
           B.thread_resume_account_check ~feature_enabled:true
             ~client_name:(Some "codex_exec")
             ~has_rollout_path:true ~creator_user_id:None
             ~creator_account_id:(Some "a1")
             ~auth_is_chatgpt:true ~auth_user_id:None
             ~auth_account_id:(Some "a2")
         with
        | Error (-32600, _) -> true
        | _ -> false));
   check "application network policy decisions"
     (B.application_destination_policy
        (Some
           ( true,
             [ ("a.example", `Allow); ("b.example", `Deny);
               ("c.example", `Allow) ] ))
      = `Restricted [ "a.example"; "c.example" ]
     && B.application_destination_policy
          (Some (false, [ ("a.example", `Allow) ]))
        = `Unrestricted
     && B.application_destination_policy None = `Unrestricted
     && B.application_policy_load_check ~revision_current:true
          ~snapshot_identical:true
        = Ok ()
     && B.application_policy_load_check ~revision_current:true
          ~snapshot_identical:false
        = Error `Revoked
     && B.application_snapshot_reused ~existing_equals_next:true);
   check "embedded storage and bootstrap decisions"
     (B.embedded_storage_start_admission ~has_state_db:true
        ~has_log_db:false
      = Error B.embedded_storage_already_has_storage_error
     && B.embedded_storage_start_error ~kind:"Other"
          ~message:"boom" ~recovery_details:(Some "backup at x")
        = ("Other", "boom\nbackup at x")
     && B.embedded_storage_open_decision
          ~current_sqlite_matches:true
        = `Reuse_current
     && B.embedded_storage_destination_change ~had_destination:true
          ~destination_changed:true ~has_writer_slot:true
        = [ `Detach_writer; `Drop_writer_slot; `Warn_suspended ]
     && B.embedded_log_filter ~target:"codex_core"
          ~module_path:(Some "codex_core::x")
          ~writer_installed:true
     && not
          (B.embedded_log_filter ~target:"codex_tui::x"
             ~module_path:None ~writer_installed:true)
     && not
          (B.embedded_log_filter ~target:"codex_core"
             ~module_path:None ~writer_installed:false)
     && B.embedded_policy_refresh_publish ~published:false
        = Error `Revoked
     && B.embedded_configure_serving_manager
          ~enable_codex_api_key_env:false
        = `Reuse_policy_manager
     && not B.embedded_configure_bootstrap_api_key_env));

  (* deepening round 17: guardian review policy and
     daemon/startup/protocol Partial modules; census verdicts
     clear every guardian entry *)
  (let module G =
     Codex_appserver.Codex_appserver_guardian_review_policy_semantics
   in
   let module D =
     Codex_appserver
     .Codex_appserver_daemon_startup_protocol_semantics
   in
   check_eq "deepening17 modules transcribed" "35"
     (string_of_int
        (List.length G.transcribed_modules
        + List.length D.transcribed_modules));
   check_eq "deepening17 upstream lines transcribed" "2556"
     (string_of_int
        (List.fold_left (fun a (_, n) -> a + n) 0
           G.transcribed_modules
        + List.fold_left (fun a (_, n) -> a + n) 0
            D.transcribed_modules));
   check "guardian review mode and unscored defaults"
     (G.review_mode_default = G.Disabled
     && G.review_mode_of_wire "adaptive" = G.Adaptive
     && G.review_mode_of_wire "future_mode" = G.Unknown_mode
     && G.unscored_action_default = G.Invalidate_score
     && G.unscored_action_of_wire "age_score" = G.Age_score
     && G.unscored_action_of_wire "future" = G.Invalidate_score
     && G.unscored_score_effect G.Ignore = `Keep_score
     && G.unscored_score_effect G.Invalidate_score = `Drop_score);
   check "guardian policy scopes scoring and hardening"
     (let policy =
        {
          G.empty_policy with
          G.computer_use = Some G.Adaptive;
          G.other_tools = G.Adaptive;
        }
      in
      G.review_mode_of policy G.Computer_use = G.Adaptive
      && G.review_mode_of policy G.Shell = G.Disabled
      && G.review_mode_of policy G.Native_tool = G.Synchronous
      && G.scoring_enabled policy
      && G.allows_initial_cua_call policy
      &&
      let hardened = G.disable_scoring policy in
      hardened.G.computer_use = Some G.Synchronous
      && hardened.G.other_tools = G.Synchronous
      && not (G.scoring_enabled hardened));
   check "guardian scope classification"
     (G.scope_for_mcp_connector ~node_repl_backed:true
      = G.Computer_use
     && G.scope_for_mcp_connector ~node_repl_backed:false = G.Mcp
     && G.scope_for_tool ~name:"exec_command" ~namespace:None
          ~is_default_namespace:true ~node_repl_backed:false
        = Some G.Shell
     && G.scope_for_tool ~name:"apply_patch" ~namespace:None
          ~is_default_namespace:true ~node_repl_backed:false
        = Some G.File_changes
     && G.scope_for_tool ~name:"mcp__srv__tool" ~namespace:None
          ~is_default_namespace:true ~node_repl_backed:false
        = Some G.Mcp
     && G.scope_for_tool ~name:"request_permissions"
          ~namespace:(Some "permissions")
          ~is_default_namespace:false ~node_repl_backed:false
        = Some G.Permissions
     && G.scope_for_tool ~name:"spawn_agent" ~namespace:None
          ~is_default_namespace:true ~node_repl_backed:false
        = None
     && G.scope_for_multi_agent_tool ~name:"spawn_agent"
          ~namespace:None ~configured_namespace:None
          ~is_default_namespace:true
        = Some G.Native_tool
     && G.scope_for_approval_action `Network_access = G.Network);
   check "guardian legacy loader and catalog precedence"
     (let legacy =
        G.legacy_default_policy ~computer_use_only:true
          ~sandboxed_exec_commands:true
      in
      legacy.G.computer_use = Some G.Adaptive
      && legacy.G.shell = Some G.Synchronous
      && legacy.G.unscored = G.Ignore
      && legacy.G.initial_cua_call = Some true
      && legacy.G.sandboxed_exec_commands = Some false
      &&
      let all =
        G.legacy_default_policy ~computer_use_only:false
          ~sandboxed_exec_commands:true
      in
      all.G.shell = Some G.Adaptive && all.G.unscored = G.Age_score
      && all.G.sandboxed_exec_commands = Some true
      &&
      let resolved =
        G.resolve_policy ~catalog:None ~legacy_default:legacy
          ~scoring_disabled:true
          ~node_repl_auto_review_required:true
          ~disables_all_scoring:false ~auto_review_required:false
      in
      resolved.G.computer_use = Some G.Synchronous
      &&
      let catalog =
        G.resolve_policy ~catalog:(Some legacy)
          ~legacy_default:all ~scoring_disabled:true
          ~node_repl_auto_review_required:false
          ~disables_all_scoring:false ~auto_review_required:false
      in
      catalog.G.computer_use = Some G.Adaptive);
   check "guardian managed constraints and required model"
     (let legacy =
        G.legacy_default_policy ~computer_use_only:true
          ~sandboxed_exec_commands:false
      in
      let required =
        G.constrain_policy ~disables_all_scoring:false
          ~auto_review_required:true legacy
      in
      required.G.computer_use = Some G.Adaptive
      && required.G.shell = Some G.Synchronous
      && required.G.other_tools = G.Synchronous
      &&
      let disabled =
        G.constrain_policy ~disables_all_scoring:true
          ~auto_review_required:false legacy
      in
      disabled.G.computer_use = Some G.Synchronous
      && G.computer_use_review_required ~catalog:None
           ~node_repl_auto_review_required:true
      && not
           (G.computer_use_review_required
              ~catalog:(Some G.empty_policy)
              ~node_repl_auto_review_required:true));
   check "guardian adaptive score threshold and allowance"
     (G.action_decision ~mode:G.Adaptive
        ~score_basis_points:(Some 100) ~threshold_basis_points:7500
        ~authorization_current:true
        ~initial_allowance_available:false
      = `Allow_with_current_low_score
     && G.action_decision ~mode:G.Adaptive
          ~score_basis_points:(Some 7500)
          ~threshold_basis_points:7500 ~authorization_current:true
          ~initial_allowance_available:true
        = `Synchronous_review
     && G.action_decision ~mode:G.Adaptive
          ~score_basis_points:(Some 100)
          ~threshold_basis_points:7500 ~authorization_current:false
          ~initial_allowance_available:true
        = `Synchronous_review
     && G.action_decision ~mode:G.Adaptive ~score_basis_points:None
          ~threshold_basis_points:7500 ~authorization_current:false
          ~initial_allowance_available:true
        = `Allow_initial_cua_call
     && G.action_decision ~mode:G.Unknown_mode
          ~score_basis_points:(Some 0) ~threshold_basis_points:7500
          ~authorization_current:true
          ~initial_allowance_available:true
        = `Synchronous_review
     && G.action_decision ~mode:G.Disabled ~score_basis_points:None
          ~threshold_basis_points:7500 ~authorization_current:false
          ~initial_allowance_available:false
        = `No_guardian_review
     && not
          (G.initial_allowance_after ~allowance:true
             ~scope:G.Computer_use ~synchronous_call:true)
     && G.user_approval_skips_async ~reviewer_is_user:true
     && G.full_access_effective ~has_full_access:true
          ~require_guardian:true ~encrypted_mcp_call:false
     && not
          (G.full_access_effective ~has_full_access:true
             ~require_guardian:true ~encrypted_mcp_call:true));
   check "guardian authorization currency and sync forcing"
     (let auth =
        {
          G.permissions = "p";
          G.settings = "s";
          G.environments = [ "local" ];
          G.local_version = 1;
          G.review_context_revision = 2;
          G.root_version = Some 3;
          G.root_review_context_revision = Some 4;
          G.model_slug = Some "m";
          G.retained_context_complete = true;
        }
      in
      G.authorization_is_current auth auth
      && not
           (G.authorization_is_current auth
              { auth with G.local_version = 2 })
      &&
      let assessment =
        { G.requires_review = false; G.authorization = auth }
      in
      not
        (G.serving_requires_synchronous ~assessment
           ~permissions:(Some "p") ~current_authorization:auth
           ~mcp_owner_permissions:(Some "p"))
      && G.serving_requires_synchronous ~assessment
           ~permissions:(Some "other") ~current_authorization:auth
           ~mcp_owner_permissions:None
      && G.serving_requires_synchronous ~assessment
           ~permissions:(Some "p") ~current_authorization:auth
           ~mcp_owner_permissions:(Some "other")
      && G.require_guardian ~requested:false
           ~model_requires_review:true ~user_reviewer_forbidden:false
      && G.require_synchronous_review ~requested:false
           ~hook_rewrote_input:true ~attached_reviewer_present:false
      && G.final_decision ~cancelled:true (Some `Allow)
         = Some `Abort
      && G.final_decision ~cancelled:false None = None
      && not G.routing_cookie_serialized);
   check "guardian reviewer and policy text resolution"
     (G.resolve_reviewer ~requested:`User ~model_required:true
        ~requested_allowed:true ~requirements_value:`User
        ~result_allowed:(fun _ -> true)
      = Ok `Auto_review
     && G.resolve_reviewer ~requested:`User ~model_required:false
          ~requested_allowed:false ~requirements_value:`Auto_review
          ~result_allowed:(fun _ -> true)
        = Ok `Auto_review
     && (match
           G.resolve_reviewer ~requested:`User ~model_required:false
             ~requested_allowed:true ~requirements_value:`User
             ~result_allowed:(fun _ -> false)
         with
        | Error _ -> true
        | Ok _ -> false)
     && G.resolve_policy_text ~requirements_policy:(Some " req ")
          ~fallback_policy:(Some "fallback")
          ~requirements_extra:(Some " extra ")
        = (Some "req", Some "extra")
     && G.resolve_policy_text ~requirements_policy:None
          ~fallback_policy:(Some " fallback ")
          ~requirements_extra:(Some "  ")
        = (Some "fallback", None)
     && G.requires_trusted_template ~managed_policy_present:false
          ~extra_policy:(Some " x ")
     && not
          (G.allows_guardian_threshold
             ~origin_is_explicit_config:true ~catalog_pinned:false
             ~trusted_template_required:true ~managed_fallback:false)
     && G.fallback_layer_projection `Omitted = None
     && G.fallback_layer_projection (`Table (Some "p"))
        = Some (`Table (Some "p"))
     && G.snapshot_rejects_older ~published_revision:5
          ~incoming_revision:4);
   check "guardian v2 config history and analytics shapes"
     (G.async_classifier_mode_effective G.Snapshot = G.Conversation
     && G.async_history_projection_cap ~token_limit:1000
          ~reported_usage:500
        = 20500
     && G.checkpoint_debug ~item_count:3
        = "GuardianHistoryCheckpoint { items: 3 }"
     && not
          (G.guardian_history_checkpoint_present
             ~trusted_guardian_reviewer:true
             ~history_has_checkpoint:true)
     && G.guardian_root_history_version ~uses_v2_runtime:false
          ~thread_id:"t" ~reset_version:1
        = None
     && G.guardian_fork_history_order ~has_world_state:true
          ~has_reference_context:false
        = [ "compacted"; "world_state"; "token_count" ]
     && G.transcript_format_wire G.Line = "line"
     && not G.guardian_v2_event_carries_prompt
     && G.guardian_policy_fragment_role = "developer");
   check "tracing span and codex home metrics decisions"
     (D.transport_name `Unix_socket = "unix_socket"
     && D.transport_name `In_process = "in-process"
     && D.span_client_info ~initialize:(Some "init")
          ~session:(Some "session")
        = Some "init"
     && D.initialize_info_admitted ~method_name:"initialize"
          ~params_present:true ~params_parse:true
     && not
          (D.initialize_info_admitted ~method_name:"thread/start"
             ~params_present:true ~params_parse:true)
     && D.parent_context_source ~has_traceparent:true
          ~carrier_valid:false ~env_present:true
        = `Ignored_invalid_carrier
     && D.parent_context_source ~has_traceparent:false
          ~carrier_valid:false ~env_present:true
        = `Env_context
     && D.codex_home_root_action `Not_found = `Skip_zero
     && D.codex_home_root_action `Cancelled = `Abort_no_samples
     && D.codex_home_entry_action ~is_dir:false ~is_file:true
        = `Add_length
     && D.codex_home_compression_tag ~feature_enabled:true = "true"
     && List.length D.codex_home_size_boundaries = 7);
   check "daemon recovery snapshot and continuation gates"
     (D.daemon_recovery_handoff ~read_ok:false
        ~remove_result:`Removed
      = `Restore_empty
     && D.daemon_recovery_handoff ~read_ok:true
          ~remove_result:(`Other "denied")
        = `Fail_startup
     && D.daemon_snapshot_candidate ~ephemeral:false
          ~has_parent:false ~non_root_agent:false
          ~pending_unload:false ~loaded:true ~persist_ok:true
     && not
          (D.daemon_snapshot_candidate ~ephemeral:true
             ~has_parent:false ~non_root_agent:false
             ~pending_unload:false ~loaded:true ~persist_ok:true)
     && D.daemon_continuation_admitted ~thread_parses:true
          ~loaded:true ~has_rollout_path:true ~history_reads:true
          ~last_started_is_saved:true ~terminal_since_start:false
          ~has_previous_context:true
          ~single_local_from_thread_environment:true
          ~environment_matches_saved:true
          ~permission_profile_unchanged:true
     && not
          (D.daemon_continuation_admitted ~thread_parses:true
             ~loaded:true ~has_rollout_path:true ~history_reads:true
             ~last_started_is_saved:true ~terminal_since_start:true
             ~has_previous_context:true
             ~single_local_from_thread_environment:true
             ~environment_matches_saved:true
             ~permission_profile_unchanged:true)
     && D.daemon_continuation_outcome `Started = `Warn_resuming
     && D.daemon_continuation_outcome `Steered = `Unreachable);
   check "external auth image url and daemon limit decisions"
     (D.external_auth_refresh_timeout_secs = 10
     && D.external_auth_error (`Failed_code 401)
        = "auth refresh request failed: code=401"
     && D.external_auth_error `Invalid_response
        = "invalid auth refresh response"
     && D.is_remote_image_url "HTTPS://example.com/x.png"
     && not (D.is_remote_image_url "data:image/png;base64,AA==")
     && not (D.is_remote_image_url "file:///tmp/x.png")
     && D.nofile_target ~soft:1024 ~hard:1048576 = 4096
     && D.nofile_target ~soft:8192 ~hard:1048576 = 8192
     && not (D.nofile_needs_raise ~soft:4096 ~hard:4096));
   check "startup notify request error and goal decisions"
     (D.startup_db_error_message ~database_path:"/db"
        ~detail:"corrupt"
      = "failed to initialize sqlite local db at /db: corrupt"
     && D.startup_warning_thread_id = None
     && D.notification_media_rewritten `Item_completed
     && not (D.notification_media_rewritten `Other)
     && not (D.notification_content_retained `Input_image)
     && D.notification_content_retained `Local_image
     && not
          (D.notification_mcp_item_retained ~item_type:(Some "text")
             ~has_resource_blob:true)
     && D.notify_capture_args [ "out"; "payload" ]
        = Ok ("out", "payload")
     && D.notify_capture_args [ "out" ]
        = Error "expected payload as final argument"
     && D.notify_capture_temp_path "out" = "out.tmp"
     && D.environment_selection_error (`Invalid_request "bad env")
        = (-32600, "bad env")
     && fst (D.environment_selection_error (`Other "boom")) = -32603
     && D.fork_goal_inheritance ~goal_present:true
          ~objective_valid:false
        = `Skip_invalid_objective
     && D.goal_update_route ~loaded:false = `Rollout_append
     && D.goal_update_error (`Not_found "t1")
        = "thread not found: t1");
   check "protocol v2 application use-config diagnostics memory review"
     (D.application_domain_allowed ~enabled:true
        ~permission:(Some `Allow)
     && not
          (D.application_domain_allowed ~enabled:true
             ~permission:(Some `Deny))
     && D.use_config_policy ~entry:None ~default:(Some `Deny)
        = Some `Deny
     && D.server_diagnostics_params_fields = []
     && D.memory_summary_present ~enabled:true
          ~summary:(Some "  ")
        = None
     && D.memory_summary_present ~enabled:false
          ~summary:(Some "summary")
        = None
     && D.memory_status_ready ~consolidated:20
          ~min_consolidated:None
     && not
          (D.memory_status_ready ~consolidated:19
             ~min_consolidated:None)
     && D.review_delivery_admitted None
     && not (D.review_delivery_admitted (Some `Other))
     && D.review_target_wire (`Base_branch "main") = "baseBranch"
     && not (D.review_target_valid (`Custom "  "))
     && D.review_target_valid `Uncommitted_changes));

  (* deepening round 18: last backend/long-tail Partial modules
     (thread image/metadata, mcp/transport status); census
     verdicts clear every remaining entry *)
  (let module T =
     Codex_appserver.Codex_appserver_thread_image_metadata_semantics
   in
   let module X =
     Codex_appserver.Codex_appserver_mcp_transport_status_semantics
   in
   let module C = Codex_appserver.Codex_appserver_core_small_module_semantics in
   let module L =
     Codex_appserver.Codex_appserver_lib_in_process_lifecycle_semantics
   in
   let module E =
     Codex_appserver.Codex_appserver_permissions_history_account_semantics
     .Extensions
   in
   let module D =
     Codex_appserver.Codex_appserver_daemon_startup_protocol_semantics
   in
   check_eq "deepening18 modules transcribed" "27"
     (string_of_int
        (List.length T.transcribed_modules
        + List.length X.transcribed_modules));
   check_eq "deepening18 upstream lines transcribed" "3562"
     (string_of_int
        (List.fold_left (fun a (_, n) -> a + n) 0 T.transcribed_modules
        + List.fold_left (fun a (_, n) -> a + n) 0 X.transcribed_modules));
   check "thread image deferral attachment slots and source keys"
     (T.is_deferrable_image ~kind:`Inline_image
        ~is_rollout_reference:true ~body:None
     && T.is_deferrable_image ~kind:`Inline_image
          ~is_rollout_reference:false ~body:(Some "aGk=")
     && not
          (T.is_deferrable_image ~kind:`Inline_image
             ~is_rollout_reference:false ~body:(Some ""))
     && not
          (T.is_deferrable_image ~kind:`Local_image
             ~is_rollout_reference:true ~body:(Some "aGk="))
     && T.attachment_indices [ `Text; `Image; `Inline_image ]
        = [ (0, 0); (1, 0); (2, 1) ]
     && T.image_source_key ~client_id:(Some "c1") ~attachment_index:1
        = Some "c1:1"
     && T.image_source_key ~client_id:(Some "") ~attachment_index:0 = None
     && T.generated_body_present "aGk=" ~body:None
     && not (T.generated_body_present "data:x" ~body:None)
     && T.may_have_deferrable_image (`Image_generation_inline "aGk=")
     && not (T.may_have_deferrable_image (`Image_generation_inline ""))
     && not (T.may_have_deferrable_image `Other));
   check "thread image refs projection and read gates"
     (let r =
        T.make_image_ref ~turn_id:"t" ~item_id:"i" ~index:2
          ~is_rollout_reference:false ~rollout_dimensions:None
          ~body:(Some "aGk=") ~encoded_dimensions:(Some (4, 3))
          ~source_key:(Some "c1:1")
      in
      (match r with
       | Some r -> r.T.width = Some 4 && r.T.height = Some 3
       | None -> false)
      && T.make_image_ref ~turn_id:"t" ~item_id:"i" ~index:0
           ~is_rollout_reference:false ~rollout_dimensions:None ~body:None
           ~encoded_dimensions:None ~source_key:None
         = None
      && T.project_item_decision ~kind:`User_message ~any_deferrable:true
           ~ref_buildable:false
         = `Deferred_user_message
      && T.project_item_decision ~kind:`Image_generation_inline
           ~any_deferrable:false ~ref_buildable:false
         = `Plain_item
      && T.read_image_admitted ~kind:`User_message ~index:2
           ~key:(Some "c1:1") ~entry_source_key:(Some "c1:1")
           ~body_present:true
      && not
           (T.read_image_admitted ~kind:`User_message ~index:2
              ~key:(Some "c1:0") ~entry_source_key:(Some "c1:1")
              ~body_present:true)
      && T.read_image_admitted ~kind:`Image_generation_inline ~index:0
           ~key:None ~entry_source_key:None ~body_present:true
      && not
           (T.read_image_admitted ~kind:`Image_generation_inline ~index:1
              ~key:None ~entry_source_key:None ~body_present:true));
   check "turn metadata cache staging and patch budget"
     (T.turn_metadata_cache_file = "turn_metadata_1.sqlite"
     && T.published_position ~completion:None = -1
     && T.published_position ~completion:(Some (7, Some 3)) = 7
     && T.turn_cache_initialized ~user_version:2 ~format:2
     && not (T.turn_cache_initialized ~user_version:1 ~format:2)
     && T.turn_cache_first_batch ~count:5 ~items:3 ~patches:2
     && T.turn_cache_write_kind ~first_batch:false
        = `Update_private_only
     && T.patch_records_admitted ~completing:true ~has_patches:true
     && not (T.patch_records_admitted ~completing:false ~has_patches:true)
     && T.patch_budget_ok ~record_json_length:10 ~budget:9
     && not (T.patch_budget_ok ~record_json_length:11 ~budget:9)
     && not (T.fact_records_written "[]")
     && T.fact_records_written "null");
   check "thread delete receipts scope order and validation"
     (T.delete_receipt_failure_kind (`Unexpected_status 404) = "http_4xx"
     && T.delete_receipt_failure_kind (`Unexpected_status 503) = "http_5xx"
     && T.delete_receipt_failure_kind (`Unexpected_status 302)
        = "unexpected_status"
     && T.delete_receipt_failure_kind `Timeout = "timeout"
     && T.delete_order ~root:"r" [ "a"; "b" ] = [ "b"; "a"; "r" ]
     && T.merge_subtree_ids [ "r"; "a" ] [ "a"; "b" ] = [ "r"; "a"; "b" ]
     && T.saved_side_chat_admitted ~local_store:true
          ~attached_to_root:true ~forked_from_root:true
          ~tui_side_chat_source:true
     && not
          (T.saved_side_chat_admitted ~local_store:false
             ~attached_to_root:true ~forked_from_root:true
             ~tui_side_chat_source:true)
     && T.delete_request_scope ~chatgpt_auth:true ~fedramp:false
          ~base_url_is_default:true ~user_id:(Some "u")
          ~account_id:(Some "a")
        = Some ("u", "a")
     && T.delete_request_scope ~chatgpt_auth:true ~fedramp:true
          ~base_url_is_default:true ~user_id:(Some "u")
          ~account_id:(Some "a")
        = None
     && T.delete_base_url_is_default ~resolved:"https://x/"
          ~default:"https://x"
     && T.delete_receipt_outcome ~has_scope:true ~owned_threads:0
        = "skipped"
     && T.delete_receipt_outcome ~has_scope:true ~owned_threads:2
        = "acknowledged"
     && T.validate_root_delete ~loaded:false ~ephemeral:false
          ~store_found:false ~not_found_error:true ~has_descendants:true
          ~has_deletion_state:false ~has_owned_images:false
          ~thread_id:"r"
        = Ok ()
     && (match
           T.validate_root_delete ~loaded:true ~ephemeral:true
             ~store_found:false ~not_found_error:false
             ~has_descendants:false ~has_deletion_state:false
             ~has_owned_images:false ~thread_id:"r"
         with
         | Error (code, _) -> code = -32600
         | Ok () -> false)
     && T.thread_store_delete_error (`Thread_not_found "r")
        = (-32600, "thread not found: r"));
   check "thread resume redaction mirrors census entries"
     (T.should_redact_thread_resume_payloads
        (Some "codex_chatgpt_ios_remote")
     && T.should_redact_thread_resume_payloads
          (Some "codex_chatgpt_android_remote")
     && not (T.should_redact_thread_resume_payloads (Some "codex_cli"))
     && not (T.should_redact_thread_resume_payloads None)
     && T.resume_item_disposition `Mcp_tool_call = `Keep_redacted
     && T.resume_item_disposition `Image_generation = `Remove
     && T.resume_item_disposition `Other = `Keep
     && T.redact_mcp_arguments "secret" = "[redacted]"
     && T.redact_mcp_result (Some "secret")
        = Some [ ("text", "[redacted]") ]
     && T.redact_mcp_result None = None
     && T.redact_mcp_error_message (Some "secret") = Some "[redacted]");
   check "protocol v2 environment hook process wire shapes"
     (T.environment_status_wire `Ready = "ready"
     && T.environment_status_wire `Unknown = "unknown"
     && T.environment_status_error_included `Disconnected
     && not (T.environment_status_error_included `Ready)
     && not T.environment_status_starts_environment
     && T.environment_credential_admitted ~secure_transport:false
          ~loopback:true
     && List.length T.hook_event_names = 14
     && T.hook_execution_mode_default = "sync"
     && T.hook_source_default = "unknown"
     && List.length T.hook_sources = 11
     && T.process_spawn_admitted ~command_length:1 ~handle_active:false
          ~tty:false ~has_size:false
     && not
          (T.process_spawn_admitted ~command_length:0
             ~handle_active:false ~tty:false ~has_size:false)
     && not
          (T.process_spawn_admitted ~command_length:1
             ~handle_active:true ~tty:false ~has_size:false)
     && not
          (T.process_spawn_admitted ~command_length:1
             ~handle_active:false ~tty:false ~has_size:true)
     && T.process_effective_streaming ~tty:true ~stream_stdin:false
          ~stream_stdout_stderr:false
        = (true, true)
     && T.process_double_option `Null = `Disabled
     && T.process_exited_buffer ~streamed:true "out" = "");
   check "mcp auth apps naming and http wrappers"
     (X.auth_change_watcher_started ~has_changes:true
        ~capability_advertised:true
     && not
          (X.auth_change_watcher_started ~has_changes:true
             ~capability_advertised:false)
     && X.normalize_codex_apps_tool_title
          ~connector_name:(Some "Calendar") "Calendar_search"
        = "search"
     && X.normalize_codex_apps_tool_title ~connector_name:None "search"
        = "search"
     && X.sanitize_name "My App!" = "my_app"
     && X.sanitize_name "!!!" = "app"
     && X.normalize_codex_apps_callable_name ~tool_name:"calendar_search"
          ~connector_id:None ~connector_name:(Some "Calendar")
        = "_search"
     && X.normalize_codex_apps_callable_namespace ~server_name:"srv"
          ~connector_name:(Some "My App")
        = "srv__my_app"
     && X.executor_headers_after_attach
          [ ("Authorization", "old"); ("x-a", "1") ]
          ~env_var:"TOK"
        = [ ("x-a", "1", None); ("authorization", "Bearer ", Some "TOK") ]
     && X.docs_attribution_wrapped "https://developers.openai.com/mcp"
     && X.docs_attributed_url "https://developers.openai.com/mcp"
        = "https://developers.openai.com/mcp?source=codex"
     && X.docs_attributed_url "https://example.com/mcp"
        = "https://example.com/mcp"
     && X.sandbox_probe_args
        = [ "sandbox"; "--sandbox-state-json"; "{}"; "--help" ]
     && X.sandbox_probe_supported ~timed_out:false ~exit_success:true
     && not (X.sandbox_probe_supported ~timed_out:true ~exit_success:true));
   check "mcp server key tool meta required and status"
     (X.server_key_display (X.server_key_unscoped "srv") = "srv"
     && X.server_key_display
          (X.server_key_in_environment ~environment:"env1" "srv")
        = "srv (environment env1)"
     && X.tool_request_meta_applies ~server_matches:true
          ~tool_matches:true ~default_environment:true
          ~catalog_present:true ~local_environment:true
          ~source_matches:true ~transport_matches:true
     && X.tool_request_meta_insert ~meta_is_object:true
          ~key_present:true "k"
        = Error "MCP request metadata already contains k"
     && X.required_server_not_initialized_error "srv (environment e)"
        = "required MCP server `srv (environment e)` was not initialized"
     && X.required_servers_error [ ("a", "x"); ("b", "y") ]
        = "required MCP servers failed to initialize: a: x; b: y"
     && X.startup_outcome_error_message `Cancelled
        = "MCP startup cancelled"
     && X.connection_status_of ~dormant:true ~cancelled:false
          ~client_status:"connected"
        = "notStarted"
     && X.rmcp_connection_status ~cancelled:false
          ~reconnect_in_flight:true ~reconnect_outcome:None
          ~peeked_outcome:(Some `Ok) ~client_closed:false
        = "starting"
     && X.rmcp_connection_status ~cancelled:false
          ~reconnect_in_flight:false ~reconnect_outcome:None
          ~peeked_outcome:(Some `Auth_required) ~client_closed:false
        = "authenticationRequired"
     && X.rmcp_connection_status ~cancelled:true
          ~reconnect_in_flight:false ~reconnect_outcome:None
          ~peeked_outcome:(Some `Ok) ~client_closed:false
        = "cancelled"
     && X.has_failed_startup_for_retry
          [ (false, false, `Failed_not_auth) ]
     && not
          (X.has_failed_startup_for_retry
             [ (true, false, `Failed_not_auth) ])
     && X.has_reusable_status_catalog ~registered:true
          ~fixed_credentials:true ~status:"starting");
   check "daemon recovery shutdown and transport surface"
     (X.daemon_recovery_partition
        [ "t1"; "codex-interrupted-v1:{}"; "t2" ]
      = ([ "codex-interrupted-v1:{}" ], [ "t1"; "t2" ])
     && X.daemon_recovery_saved_entries ~loaded:[ "t1" ]
          ~interrupted_count:0 ~snapshot_json:"{}"
        = [ "t1" ]
     && X.daemon_interrupted_continues ~has_local_environment:true
     && not (X.daemon_interrupted_continues ~has_local_environment:false)
     && X.daemon_shutdown_request_consumed ~file_present:true
          ~contents:"4242" ~pid:4242 ~remove_outcome:`Removed
     && not
          (X.daemon_shutdown_request_consumed ~file_present:true
             ~contents:"9999" ~pid:4242 ~remove_outcome:`Removed)
     && not
          (X.daemon_shutdown_request_consumed ~file_present:false
             ~contents:"" ~pid:4242 ~remove_outcome:`Removed)
     && X.daemon_shutdown_file_env = "CODEX_DAEMON_SHUTDOWN_FILE"
     && List.length X.transport_lib_reexports = 40);
   check "mcp binding network startup managed runtime status"
     (X.binding_not_ready_error "srv"
      = "MCP server 'srv' was not ready for this step"
     && X.binding_collect_keeps (`Ok 1)
     && not (X.binding_collect_keeps (`Task_panic "x"))
     && X.network_policy_meta_inserted ~client_supports:true
          ~server_supports:true
     && not
          (X.network_policy_meta_inserted ~client_supports:true
             ~server_supports:false)
     && X.chatgpt_auth_provider_shared ~auth_is_chatgpt:true
          ~local_environment:true ~has_provider:true
     && not
          (X.chatgpt_auth_provider_shared ~auth_is_chatgpt:true
             ~local_environment:false ~has_provider:true)
     && X.share_codex_apps_tools_cache ~server_name:"codex_apps"
          ~uses_env_bearer_token:false
     && X.mcp_startup_failure_reason ~auth_required:true
          ~ema_auth_required:false ~auth_state:`OAuth
        = Some "reauthenticationRequired"
     && X.mcp_startup_failure_reason ~auth_required:false
          ~ema_auth_required:true ~auth_state:`OAuth
        = None
     && X.mcp_config_server_key "my-srv_1" = "my-srv_1"
     && X.mcp_config_server_key "my srv" = "\"my srv\""
     && X.mcp_init_error_kind
          ~is_github_http_without_token_or_headers:true
          ~auth_required:true ~error:""
        = `Github_oauth_guidance
     && X.mcp_init_error_kind
          ~is_github_http_without_token_or_headers:false
          ~auth_required:false ~error:"request timed out"
        = `Timeout_guidance
     && X.managed_lease_raced `Shared
     && not (X.managed_lease_raced `Private)
     && X.managed_catalog_source ~revision:0 ~has_cache_context:true
          ~cache_hit:true
        = `Shared_cache
     && X.runtime_status_snapshot_outcome ~configured:false
          ~registration_found:true ~expected_matches:true
          ~effective_server:true
        = `Error_not_configured
     && X.runtime_selection_server_kept ~is_codex_apps:true
          ~registration_unchanged:true
          ~permission_profile_unchanged:true ~reusable_catalog:true
          ~effective_server:true
        = false);
   check "census consistent pins filters and server request error"
     (C.compute_source_filters None
      = (C.interactive_session_sources, None)
     && C.compute_source_filters (Some [])
        = (C.interactive_session_sources, None)
     && C.compute_source_filters (Some [ "cli"; "vsCode" ])
        = ([ "cli"; "vscode" ], Some [ "cli"; "vsCode" ])
     && C.compute_source_filters (Some [ "subAgentReview" ])
        = ([], Some [ "subAgentReview" ])
     && C.source_kind_matches "subAgent:review" [ "subAgentReview" ]
     && not (C.source_kind_matches "subAgent:review" [ "subAgentThreadSpawn" ])
     && C.source_kind_matches "subAgent:threadSpawn"
          [ "subAgentThreadSpawn" ]
     && C.is_turn_transition_server_request_error
          (J.Object
             [
               ( "data",
                 J.Object [ ("reason", J.String "turnTransition") ] );
             ])
     && not
          (C.is_turn_transition_server_request_error
             (J.Object
                [ ("data", J.Object [ ("reason", J.String "other") ]) ])));
   check "census consistent pins gate extensions admission log review"
     ((let gate = C.connection_rpc_gate_new () in
      C.connection_rpc_gate_try_run gate = Some 1
      && C.connection_rpc_gate_try_run gate = Some 2
      && (C.connection_rpc_gate_close gate;
          C.connection_rpc_gate_try_run gate = None
          && not (C.connection_rpc_gate_shutdown_complete gate)
          && (C.connection_rpc_gate_finish gate;
              C.connection_rpc_gate_finish gate;
              C.connection_rpc_gate_shutdown_complete gate)))
     && E.warning_route ~thread_id_valid:false ~has_listener:true
          ~listener_open:true
        = E.Drop_invalid_thread_id
     && E.warning_route ~thread_id_valid:true ~has_listener:true
          ~listener_open:true
        = E.Listener_fifo
     && E.warning_route ~thread_id_valid:true ~has_listener:true
          ~listener_open:false
        = E.Wait_for_subscriber
     && E.emit_route ~event_kind:"thread_goal_updated" ~has_listener:true
          ~listener_open:true
        = E.Listener_fifo
     && String.length (E.truncate_warning (String.make 300 'a')) = 256
     && (let admission = C.turn_admission_new () in
         C.turn_admission_admit admission = Ok ()
         && (C.turn_admission_begin_drain admission;
             C.turn_admission_admit admission <> Ok ()))
     && L.log_format_of_env_value (Some " JSON ") = "json"
     && L.log_format_of_env_value (Some "text") = "default"
     && L.log_format_of_env_value None = "default"
     && not (D.review_target_valid (`Base_branch "  "))
     && not (D.review_target_valid (`Commit ""))
     && not (D.review_target_valid (`Custom " "))
     && D.is_remote_image_url "https://example.com/x.png"
     && not (D.is_remote_image_url "data:image/png;base64,aGk=")));


  (* deepening round 19: executable ThreadHistoryBuilder state
     machine + MCP catalog resolution (second-order precision on
     thread_history.rs / catalog.rs) *)
  (let module H =
     Codex_appserver.Codex_appserver_thread_history_builder_semantics
   in
   let module M =
     Codex_appserver.Codex_appserver_mcp_catalog_resolution_semantics
   in
   check_eq "deepening19 modules transcribed" "2"
     (string_of_int
        (List.length H.transcribed_modules
        + List.length M.transcribed_modules));
   check_eq "deepening19 upstream lines transcribed" "2930"
     (string_of_int
        (List.fold_left (fun a (_, n) -> a + n) 0 H.transcribed_modules
        + List.fold_left (fun a (_, n) -> a + n) 0 M.transcribed_modules));
   let user_payload message =
     {
       H.message;
       text_elements = [];
       client_id = None;
       image_order = [];
       images = None;
       image_details = [];
       file_ids = None;
       file_id_details = [];
       local_images = [];
       local_image_details = [];
       audio_order = [];
       audio = None;
       audio_references = None;
       local_audio = [];
       has_complete_image_order = false;
       has_complete_audio_order = false;
     }
   in
   check "history builder explicit turn ids moderation reasoning append"
     (let b = H.builder_new () in
      H.handle_turn_started b ~turn_id:"t1" ~root_turn_id:None
        ~client_turn_id:None ~started_at:(Some 10);
      H.handle_user_message b (user_payload "hi");
      H.handle_agent_message b ~message:"yo"
        ~moderation_item_id:(Some "mod-1") ~phase:None;
      H.handle_agent_reasoning b "think";
      H.handle_agent_reasoning_raw_content b "raw";
      H.handle_agent_message b ~message:"" ~moderation_item_id:None
        ~phase:None;
      H.handle_turn_complete b ~turn_id:"t1" ~error:None
        ~completed_at:(Some 20) ~duration_ms:(Some 5);
      match H.builder_finish b with
      | [ turn ] ->
          turn.H.metadata.H.status = "completed"
          && List.map (fun i -> i.H.payload.H.id) turn.H.items
             = [ "item-1"; "mod-1"; "item-3" ]
          && (List.nth turn.H.items 2).H.payload.H.summary = [ "think" ]
          && (List.nth turn.H.items 2).H.payload.H.content = [ "raw" ]
      | _ -> false);
   check "history builder implicit close compaction keep empty drop"
     (let b = H.builder_new () in
      H.handle_user_message b (user_payload "a");
      H.handle_user_message b (user_payload "b");
      List.length (H.builder_finish b) = 2
      && (let b = H.builder_new () in
          H.handle_compacted b;
          H.handle_user_message b (user_payload "a");
          match H.builder_finish b with
          | [ turn ] -> List.length turn.H.items = 1
          | _ -> false)
      && (let b = H.builder_new () in
          H.handle_compacted b;
          match H.builder_finish b with
          | [ turn ] -> turn.H.items = []
          | _ -> false)
      && (let b = H.builder_new () in
          H.handle_context_compacted b;
          match H.builder_finish b with
          | [ turn ] ->
              List.map (fun i -> i.H.payload.H.kind) turn.H.items
              = [ "contextCompaction" ]
          | _ -> false));
   check "history builder item times first wins idless unknown drop"
     (let b = H.builder_new () in
      H.handle_turn_started b ~turn_id:"t1" ~root_turn_id:None
        ~client_turn_id:None ~started_at:None;
      let cmd =
        H.make_item ~id:"cmd" ~kind:"commandExecution" ~status:"inProgress" ()
      in
      H.handle_exec_command_begin b ~turn_id:"nope" cmd ~started_at_ms:1;
      H.handle_exec_command_begin b ~turn_id:"t1" cmd ~started_at_ms:100;
      H.handle_exec_command_end b ~turn_id:"t1"
        { cmd with H.status = "completed" } ~completed_at_ms:200;
      H.handle_item_completed b ~turn_id:"t1" cmd
        ~started_at_ms:(Some 50) ~completed_at_ms:0 ~plan_text_empty:false
        ~has_environment_id:false;
      H.handle_guardian_assessment b ~turn_id:"t1" ~status:"approved"
        ~item:(Some (H.make_item ~id:"g1" ~kind:"commandExecution" ()))
        ~started_at_ms:1 ~completed_at_ms:(Some 2);
      H.handle_guardian_assessment b ~turn_id:"" ~status:"denied"
        ~item:(Some (H.make_item ~id:"g2" ~kind:"commandExecution" ()))
        ~started_at_ms:0 ~completed_at_ms:None;
      List.length b.H.warnings = 1
      &&
      match H.builder_finish b with
      | [ turn ] -> (
          match turn.H.items with
          | [ cmd_item; guardian ] ->
              cmd_item.H.started_at_ms = Some 100
              && cmd_item.H.completed_at_ms = Some 200
              && guardian.H.payload.H.status = "declined"
              && guardian.H.started_at_ms = None
          | _ -> false)
      | _ -> false);
   check "history builder abort complete targeting fallbacks"
     (let b = H.builder_new () in
      H.handle_turn_started b ~turn_id:"t1" ~root_turn_id:None
        ~client_turn_id:None ~started_at:None;
      H.handle_turn_complete b ~turn_id:"other" ~error:None
        ~completed_at:None ~duration_ms:None;
      let after_fallback =
        match H.turn_snapshot b "t1" with
        | Some turn -> turn.H.metadata.H.status = "completed"
        | None -> false
      in
      H.handle_turn_aborted b ~turn_id:(Some "t1") ~error:None
        ~completed_at:None ~duration_ms:None;
      let aborted_finished =
        match H.turn_snapshot b "t1" with
        | Some turn -> turn.H.metadata.H.status = "interrupted"
        | None -> false
      in
      H.handle_turn_started b ~turn_id:"t2" ~root_turn_id:None
        ~client_turn_id:None ~started_at:None;
      H.handle_turn_aborted b ~turn_id:(Some "nope") ~error:None
        ~completed_at:None ~duration_ms:None;
      after_fallback && aborted_finished
      && H.active_turn_id b = Some "t2"
      && H.active_turn_id_if_explicit b = Some "t2"
      && H.active_turn_position b = Some 1);
   check "history builder rollback reseed and change coalescing"
     (let b = H.builder_new () in
      List.iter
        (fun id ->
          H.handle_turn_started b ~turn_id:id ~root_turn_id:None
            ~client_turn_id:None ~started_at:None;
          H.handle_user_message b (user_payload id);
          H.handle_turn_complete b ~turn_id:id ~error:None
            ~completed_at:None ~duration_ms:None)
        [ "t1"; "t2"; "t3" ];
      let changes =
        H.collect_changes b (fun b -> H.handle_thread_rollback b ~num_turns:2)
      in
      changes.H.removed_turn_ids = [ "t2"; "t3" ]
      && b.H.next_item_index = 2
      && List.length (H.builder_finish b) = 1
      && (let acc = H.accumulator_new () in
          let item_change text =
            {
              H.change_turn_id = "t2";
              H.change_item =
                {
                  H.payload =
                    H.make_item ~id:"i1" ~kind:"agentMessage" ~text ();
                  H.started_at_ms = None;
                  H.completed_at_ms = None;
                };
            }
          in
          H.accumulator_push acc
            {
              H.empty_change_set with
              H.changed_items = [ item_change "old" ];
            };
          H.accumulator_push acc
            {
              H.changed_items = [ item_change "new" ];
              H.changed_turns = [];
              H.removed_turn_ids = [ "t2" ];
            };
          match (H.accumulator_finish acc).H.changed_items with
          | [ only ] -> only.H.change_item.H.payload.H.text = "new"
          | _ -> false));
   check "history builder item index threshold duplicates removal"
     (let index = H.item_index_new () in
      let items =
        List.fold_left
          (fun items i ->
            H.index_push index items
              (H.make_item
                 ~id:(if i = 0 || i = 5 then "dup" else Printf.sprintf "i%d" i)
                 ~kind:"agentMessage" ()))
          []
          (List.init 33 Fun.id)
      in
      H.index_position index items "dup" = Some 0
      && index.H.positions <> None
      && (let kept = H.index_remove index items "dup" in
          List.length kept = 31 && index.H.positions = None)
      && (let index = H.item_index_new () in
          let items, _ =
            H.index_upsert index []
              (H.make_item ~id:"a" ~kind:"plan" ~text:"v1" ())
          in
          let items, stored =
            H.index_upsert index items
              (H.make_item ~id:"a" ~kind:"plan" ~text:"v2" ())
          in
          List.length items = 1 && stored.H.text = "v2"));
   check "history builder user inputs ordering and fallbacks"
     (let payload =
        {
          (user_payload "  ") with
          H.text_elements = [ "el" ];
          H.image_order = [ "file"; "inline"; "file" ];
          H.images = Some [ "i1" ];
          H.file_ids = Some [ "f1"; "f2" ];
          H.local_images = [ "/tmp/x.png" ];
          H.audio = Some [ "au1" ];
          H.audio_references = Some [ "ref1" ];
          H.local_audio = [ "/tmp/a.wav" ];
          H.has_complete_image_order = true;
        }
      in
      H.build_user_inputs payload
      = [
          H.Text_input "  ";
          H.Image_input ("file:f1", None);
          H.Image_input ("inline:i1", None);
          H.Image_input ("file:f2", None);
          H.Local_image_input ("/tmp/x.png", None);
          H.Audio_input "ref1";
          H.Local_audio_input "/tmp/a.wav";
        ]
      && H.build_user_inputs (user_payload " ") = []
      && H.build_user_inputs
           {
             (user_payload "x") with
             H.image_order = [ "inline"; "inline"; "file" ];
             H.images = Some [ "i1" ];
             H.file_ids = Some [ "f1" ];
             H.has_complete_image_order = true;
           }
         = [
             H.Text_input "x";
             H.Image_input ("inline:i1", None);
             H.Image_input ("file:f1", None);
           ]);
   check "history builder materialized admission review creation collab wait"
     (let b = H.builder_new () in
      H.handle_entered_review_mode b ~turn_id:(Some "rev") ~item_id:None
        ~user_facing_hint:None;
      H.handle_exited_review_mode b ~turn_id:(Some "rev")
        ~item_id:(Some "exit") ~review_output:None;
      let review_ok =
        match H.builder_finish b with
        | [ turn ] ->
            List.map (fun i -> i.H.payload.H.text) turn.H.items
            = [ "Review requested."; H.review_fallback_message ]
        | _ -> false
      in
      let b = H.builder_new () in
      H.handle_collab_waiting_begin b ~call_id:"w" ~sender:"s"
        ~receivers:[ "b"; "a" ] ~started_at_ms:5;
      H.handle_collab_waiting_end b ~call_id:"w" ~sender:"s"
        ~statuses:[ ("b", "errored"); ("a", "completed") ]
        ~completed_at_ms:9;
      H.handle_collab_waiting_end b ~call_id:"w" ~sender:"s"
        ~statuses:[ ("a", "completed") ] ~completed_at_ms:10;
      review_ok
      && not
           (H.materialized_should_upsert ~kind:"plan" ~plan_text_empty:true
              ~has_environment_id:false)
      && H.materialized_should_upsert ~kind:"imageView" ~plan_text_empty:false
           ~has_environment_id:true
      && not
           (H.materialized_should_upsert ~kind:"agentMessage"
              ~plan_text_empty:false ~has_environment_id:false)
      &&
      match H.builder_finish b with
      | [ turn ] -> (
          match turn.H.items with
          | [ wait ] ->
              wait.H.payload.H.status = "failed"
              && wait.H.payload.H.content = [ "a"; "b" ]
              && wait.H.completed_at_ms = Some 9
          | _ -> false)
      | _ -> false);
   check "mcp catalog precedence tiers and key scoping"
     (let attribution = M.attribution_new "p1" "P1" in
      let env_config =
        { M.config_default with M.environment_id = "e1" }
      in
      let build_with registrations =
        let builder = M.builder_new () in
        M.set_exposure builder M.Environment_qualified;
        List.iter (M.register builder) registrations;
        M.build builder
      in
      let plugin0 =
        M.from_plugin "s" attribution 0 env_config
      in
      let plugin1 = M.from_plugin "s" attribution 1 env_config in
      let winner_source catalog =
        Option.map
          (fun s -> s.M.resolved_source)
          (M.server catalog (M.in_environment "e1" "s"))
      in
      winner_source (build_with [ plugin1; plugin0 ]) = Some (M.Plugin attribution)
      && (M.from_config "s" env_config).M.key = M.unscoped "s"
      && (M.from_executor_config "s" env_config).M.key
         = M.in_environment "e1" "s"
      && (M.from_selected_plugin "s" attribution 0
            ~source_environment_id:"e1"
            { env_config with M.transport_http = true })
           .M.credential_policy
         = M.Executor_only
      && (M.from_selected_plugin "s" attribution 0
            ~source_environment_id:"e1" env_config)
           .M.credential_policy
         = M.Host_fallback_allowed
      && M.compare_precedence (M.Extension_precedence 2)
           (M.Extension_precedence 1)
         > 0
      && M.compare_precedence (M.Plugin_precedence 0)
           (M.Plugin_precedence 1)
         > 0);
   check "mcp catalog legacy executor preservation and override"
     (let attribution = M.attribution_new "p1" "P1" in
      let cfg env = { M.config_default with M.environment_id = env } in
      let legacy registrations =
        let builder = M.builder_new () in
        List.iter (M.register builder) registrations;
        M.build builder
      in
      let plugin_e1 = M.from_plugin "s" attribution 0 (cfg "e1") in
      let executor_e1 = M.from_executor_config "s" (cfg "e1") in
      let executor_e2 = M.from_executor_config "s" (cfg "e2") in
      let source_of catalog =
        Option.map
          (fun s -> s.M.resolved_source)
          (M.server_by_name catalog "s")
      in
      source_of (legacy [ plugin_e1; executor_e2 ]) = Some (M.Plugin attribution)
      && source_of (legacy [ plugin_e1; executor_e1 ]) = Some M.Config
      && source_of (legacy [ executor_e1; executor_e2 ]) = Some M.Config
      && (let builder = M.builder_new () in
          M.set_exposure builder M.Environment_qualified;
          M.register builder plugin_e1;
          M.register builder (M.from_config "s" (cfg "local"));
          let catalog = M.build builder in
          M.server catalog (M.in_environment "e1" "s") = None
          && M.server catalog (M.unscoped "s") <> None));
   check "mcp catalog conflicts same tier outcome"
     (let attribution = M.attribution_new "p1" "P1" in
      let cfg = { M.config_default with M.environment_id = "e1" } in
      let builder = M.builder_new () in
      M.set_exposure builder M.Environment_qualified;
      M.register builder (M.from_plugin "s" attribution 1 cfg);
      M.register builder (M.from_plugin "s" attribution 0 cfg);
      M.register builder (M.from_config "s" M.config_default);
      let catalog = M.build builder in
      match catalog.M.catalog_conflicts with
      | [ conflict ] ->
          conflict.M.outcome = M.Register_action M.Config
          && List.length conflict.M.contenders = 2
      | _ -> false);
   check "mcp catalog disabled veto requirements and ema"
     (let builder = M.builder_new () in
      M.register builder
        (M.from_config "s"
           {
             M.config_default with
             M.enabled = false;
             M.disabled_reason = Some (M.Requirements "mdm");
           });
      let catalog = M.build builder in
      let rebuilt_builder = M.to_builder catalog in
      rebuilt_builder.M.actions <- [];
      M.register rebuilt_builder
        (M.from_extension "s" "ext" 0 M.config_default);
      let rebuilt = M.build rebuilt_builder in
      let extension_disabled =
        match M.server_by_name rebuilt "s" with
        | Some server ->
            (not server.M.resolved_config.M.enabled)
            && server.M.resolved_config.M.disabled_reason
               = Some (M.Requirements "mdm")
        | None -> false
      in
      let ema_builder = M.builder_new () in
      M.register ema_builder
        (M.from_plugin "ema" (M.attribution_new "p" "P") 0
           { M.config_default with M.auth_ema = true });
      let ema_catalog = M.build ema_builder in
      extension_disabled
      && catalog.M.catalog_requirements_disabled = [ ("s", "mdm") ]
      && (match M.server_by_name ema_catalog "ema" with
          | Some server -> not server.M.resolved_config.M.enabled
          | None -> false)
      && not (List.mem "ema" ema_catalog.M.catalog_disabled_names)
      && (let builder = M.builder_new () in
          M.enable_ema builder "idp";
          M.register builder
            (M.from_config "ema"
               {
                 M.config_default with
                 M.auth_ema = true;
                 M.ema_resolves = true;
               });
          match M.server_by_name (M.build builder) "ema" with
          | Some server -> server.M.resolved_config.M.enabled
          | None -> false));
   check "mcp catalog environment authority gating"
     (let attribution = M.attribution_new "p1" "P1" in
      let builder = M.builder_new () in
      M.register builder (M.from_plugin "plug" attribution 0 M.config_default);
      M.register builder
        (M.from_selected_plugin "sel" attribution 0
           ~source_environment_id:"local" M.config_default);
      M.register builder
        (M.from_hosted_apps "host" 0 M.config_default);
      let catalog =
        M.build_with_environment_authority builder (fun _ ->
            M.Selected_plugins_only)
      in
      let enabled name =
        Option.map
          (fun s -> s.M.resolved_config.M.enabled)
          (M.server_by_name catalog name)
      in
      enabled "plug" = Some false
      && enabled "sel" = Some true
      && enabled M.codex_apps_mcp_server_name = Some true
      && not
           (M.authority_allows
              (M.Restricted { M.servers = Some []; M.plugins = None })
              (M.from_plugin "x" attribution 0 M.config_default))
      && M.authority_allows
           (M.Restricted { M.servers = None; M.plugins = None })
           (M.from_config "x" M.config_default));
   check "mcp catalog legacy projection and materialized rebuild"
     (let attribution = M.attribution_new "p1" "P1" in
      let cfg env = { M.config_default with M.environment_id = env } in
      let builder = M.builder_new () in
      M.set_exposure builder M.Environment_qualified;
      M.register builder (M.from_plugin "s" attribution 0 (cfg "e1"));
      M.register builder (M.from_plugin "s" attribution 1 (cfg "e2"));
      let catalog = M.build builder in
      List.length catalog.M.servers = 2
      && List.length (M.configured_servers catalog) = 1
      && M.resolve_server_key catalog "s" (Some "e2")
         = M.in_environment "e2" "s"
      && (match
            M.with_materialized_servers catalog
              [ ("missing", M.config_default) ]
          with
          | Error message -> message = M.materialized_panic
          | Ok _ -> false)
      && (let builder = M.builder_new () in
          M.register builder
            (M.with_request_auth_provider
               (M.from_config "s" M.config_default)
               "auth");
          let catalog = M.build builder in
          match
            M.with_materialized_servers catalog
              [
                ( "s",
                  { M.config_default with M.transport = "http" } );
              ]
          with
          | Ok rebuilt -> (
              match M.server_by_name rebuilt "s" with
              | Some server ->
                  (not server.M.resolved_config.M.enabled)
                  && server.M.resolved_request_auth_provider = None
              | None -> false)
          | Error _ -> false)));


  (* deepening round 20: field-level payload serialization for the
     common.rs serialize_*/deserialize_* census entries *)
  (let module P =
     Codex_appserver
     .Codex_appserver_protocol_payload_serialization_semantics
   in
   let module J = Codex_appserver.Codex_json in
   let js json = J.to_string json in
   let id n = P.Integer n in
   check_eq "deepening20 modules transcribed" "1"
     (string_of_int (List.length P.transcribed_modules));
   check "payload conversation summary and initialize capabilities"
     (js
        (P.get_conversation_summary_request ~id:(id 42)
           ~conversation_id:"67e55044-10b1-426f-9247-bb680e5fe0c8")
      = {|{"method":"getConversationSummary","id":42,"params":{"conversationId":"67e55044-10b1-426f-9247-bb680e5fe0c8"}}|}
     && (let caps =
           {
             P.initialize_capabilities_default with
             P.experimental_api = true;
             request_attestation = true;
             mcp_server_openai_form_elicitation = true;
             opt_out_notification_methods =
               Some [ "thread/started"; "item/agentMessage/delta" ];
             extensions =
               Some
                 [
                   ( "io.modelcontextprotocol/ui",
                     J.obj
                       [
                         ( "mimeTypes",
                           J.Array [ J.str "text/html;profile=mcp-app" ] );
                       ] );
                 ];
           }
         in
         js
           (P.initialize_request ~id:(id 42)
              {
                P.client_info =
                  {
                    P.name = "codex_vscode";
                    title = Some "Codex VS Code Extension";
                    version = "0.1.0";
                  };
                capabilities = Some caps;
              })
         = {|{"method":"initialize","id":42,"params":{"clientInfo":{"name":"codex_vscode","title":"Codex VS Code Extension","version":"0.1.0"},"capabilities":{"experimentalApi":true,"requestAttestation":true,"mcpServerOpenaiFormElicitation":true,"optOutNotificationMethods":["thread/started","item/agentMessage/delta"],"extensions":{"io.modelcontextprotocol/ui":{"mimeTypes":["text/html;profile=mcp-app"]}}}}}|}
         && (match
               J.parse
                 {|{"experimentalApi":true,"requestAttestation":true,"mcpServerOpenaiFormElicitation":true,"optOutNotificationMethods":["thread/started","item/agentMessage/delta"],"extensions":{"io.modelcontextprotocol/ui":{"mimeTypes":["text/html;profile=mcp-app"]}}}|}
             with
            | Ok json -> P.initialize_capabilities_of_json json = caps
            | Error _ -> false)));
   check "payload server requests auth attestation elicitation"
     (js
        (P.chatgpt_auth_tokens_refresh_request ~id:(id 8)
           ~reason:"unauthorized" ~previous_account_id:(Some "org-123"))
      = {|{"method":"account/chatgptAuthTokens/refresh","id":8,"params":{"reason":"unauthorized","previousAccountId":"org-123"}}|}
     && js (P.attestation_generate_request ~id:(id 9))
        = {|{"method":"attestation/generate","id":9,"params":{}}|}
     && (match
           J.parse
             {|{"type":"object","properties":{"confirmed":{"type":"boolean"}},"required":["confirmed"]}|}
         with
        | Ok schema ->
            js
              (P.mcp_server_elicitation_request ~id:(id 9)
                 {
                   P.thread_id = "thr_123";
                   turn_id = Some "turn_123";
                   server_name = "codex_apps";
                   environment_id = None;
                   request =
                     P.Elicitation_form
                       {
                         meta =
                           Some
                             (J.obj
                                [
                                  ( "suggestion_id",
                                    J.str
                                      "request_plugin_install_install-github"
                                  );
                                ]);
                         message = "Allow this request?";
                         requested_schema = schema;
                       };
                 })
            = {|{"method":"mcpServer/elicitation/request","id":9,"params":{"threadId":"thr_123","turnId":"turn_123","serverName":"codex_apps","environmentId":null,"mode":"form","_meta":{"suggestion_id":"request_plugin_install_install-github"},"message":"Allow this request?","requestedSchema":{"type":"object","properties":{"confirmed":{"type":"boolean"}},"required":["confirmed"]}}}|}
        | Error _ -> false));
   check "payload account reads omit absent params"
     (js (P.account_rate_limits_request ~id:(id 1))
      = {|{"method":"account/rateLimits/read","id":1}|}
     && js (P.account_token_usage_request ~id:(id 1) ~thread_id:None)
        = {|{"method":"account/usage/read","id":1}|}
     && js
          (P.account_token_usage_request ~id:(id 1)
             ~thread_id:(Some "thread-123"))
        = {|{"method":"account/usage/read","id":1,"params":{"threadId":"thread-123"}}|}
     && js (P.workspace_messages_request ~id:(id 1))
        = {|{"method":"account/workspaceMessages/read","id":1}|}
     && js (P.config_requirements_read_request ~id:(id 1))
        = {|{"method":"configRequirements/read","id":1}|}
     && js (P.account_logout_request ~id:(id 5))
        = {|{"method":"account/logout","id":5}|}
     && js (P.get_account_request ~id:(id 6) ~refresh_token:false)
        = {|{"method":"account/read","id":6,"params":{}}|}
     && js (P.get_account_request ~id:(id 7) ~refresh_token:true)
        = {|{"method":"account/read","id":7,"params":{"refreshToken":true}}|});
   check "payload legacy token usage response defaults"
     (match
        J.parse
          {|{"summary":{"lifetimeTokens":null,"peakDailyTokens":null,"longestRunningTurnSec":null,"currentStreakDays":null,"longestStreakDays":null},"dailyUsageBuckets":null}|}
      with
     | Ok json ->
         let response = P.token_usage_response_of_json json in
         response.P.thread_usage = None
         && response.P.daily_usage_buckets = None
         && js (P.token_usage_response_json response)
            = {|{"summary":{"lifetimeTokens":null,"peakDailyTokens":null,"longestRunningTurnSec":null,"currentStreakDays":null,"longestStreakDays":null},"dailyUsageBuckets":null,"threadUsage":null}|}
     | Error _ -> false);
   check "payload account login variants"
     (js
        (P.login_account_request ~id:(id 2)
           (P.Login_api_key { api_key = "secret" }))
      = {|{"method":"account/login/start","id":2,"params":{"type":"apiKey","apiKey":"secret"}}|}
     && js
          (P.login_account_request ~id:(id 2)
             (P.Login_amazon_bedrock
                { api_key = "secret"; region = "us-west-2"; provider_id = None }))
        = {|{"method":"account/login/start","id":2,"params":{"type":"amazonBedrock","apiKey":"secret","region":"us-west-2","providerId":null}}|}
     && js
          (P.login_account_request ~id:(id 2)
             (P.Login_amazon_bedrock_access_keys
                {
                  access_key_id = "access-key-id";
                  secret_access_key = "secret-access-key";
                  session_token = Some "session-token";
                  region = "us-west-2";
                  provider_id = Some "amazon-bedrock-runtime";
                }))
        = {|{"method":"account/login/start","id":2,"params":{"type":"amazonBedrockAccessKeys","accessKeyId":"access-key-id","secretAccessKey":"secret-access-key","sessionToken":"session-token","region":"us-west-2","providerId":"amazon-bedrock-runtime"}}|}
     && js (P.login_account_response_json `Amazon_bedrock)
        = {|{"type":"amazonBedrock"}|}
     && js
          (P.login_account_request ~id:(id 3)
             (P.Login_chatgpt
                {
                  app_brand = None;
                  codex_streamlined_login = false;
                  use_hosted_login_success_page = false;
                }))
        = {|{"method":"account/login/start","id":3,"params":{"type":"chatgpt","appBrand":null}}|}
     && js
          (P.login_account_request ~id:(id 3)
             (P.Login_chatgpt
                {
                  app_brand = None;
                  codex_streamlined_login = true;
                  use_hosted_login_success_page = false;
                }))
        = {|{"method":"account/login/start","id":3,"params":{"type":"chatgpt","appBrand":null,"codexStreamlinedLogin":true}}|}
     && js
          (P.login_account_request ~id:(id 3)
             (P.Login_chatgpt
                {
                  app_brand = Some "chatgpt";
                  codex_streamlined_login = true;
                  use_hosted_login_success_page = true;
                }))
        = {|{"method":"account/login/start","id":3,"params":{"type":"chatgpt","appBrand":"chatgpt","codexStreamlinedLogin":true,"useHostedLoginSuccessPage":true}}|}
     && js (P.login_account_request ~id:(id 4) P.Login_chatgpt_device_code)
        = {|{"method":"account/login/start","id":4,"params":{"type":"chatgptDeviceCode"}}|}
     && js
          (P.login_account_request ~id:(id 6)
             (P.Login_chatgpt_auth_tokens
                {
                  access_token = "access-token";
                  chatgpt_account_id = "org-123";
                  chatgpt_plan_type = Some "business";
                }))
        = {|{"method":"account/login/start","id":6,"params":{"type":"chatgptAuthTokens","accessToken":"access-token","chatgptAccountId":"org-123","chatgptPlanType":"business"}}|});
   check "payload account camel case and legacy bedrock default"
     (js (P.account_json P.Account_api_key) = {|{"type":"apiKey"}|}
     && js
          (P.account_json
             (P.Account_chatgpt
                {
                  email = Some "user@example.com";
                  plan_type = "plus";
                  workspace_name = None;
                }))
        = {|{"type":"chatgpt","email":"user@example.com","planType":"plus","workspaceName":null}|}
     && js
          (P.account_json
             (P.Account_chatgpt
                { email = None; plan_type = "pro"; workspace_name = None }))
        = {|{"type":"chatgpt","email":null,"planType":"pro","workspaceName":null}|}
     && js
          (P.account_json
             (P.Account_amazon_bedrock
                { uses_codex_managed_credentials = true }))
        = {|{"type":"amazonBedrock","usesCodexManagedCredentials":true}|}
     && js
          (P.account_json
             (P.Account_amazon_bedrock
                { uses_codex_managed_credentials = false }))
        = {|{"type":"amazonBedrock","usesCodexManagedCredentials":false}|}
     && (match J.parse {|{"type":"amazonBedrock"}|} with
        | Ok json ->
            P.account_of_json json
            = Some
                (P.Account_amazon_bedrock
                   { uses_codex_managed_credentials = false })
        | Error _ -> false));
   check "payload catalog list and apps params"
     (js (P.model_list_request ~id:(id 6) P.model_list_params_default)
      = {|{"method":"model/list","id":6,"params":{"limit":null,"cursor":null,"includeHidden":null,"modelProvider":null}}|}
     && js (P.model_provider_capabilities_read_request ~id:(id 7))
        = {|{"method":"modelProvider/capabilities/read","id":7,"params":{}}|}
     && js (P.collaboration_mode_list_request ~id:(id 7))
        = {|{"method":"collaborationMode/list","id":7,"params":{}}|}
     && js (P.apps_list_request ~id:(id 8) P.apps_list_params_default)
        = {|{"method":"app/list","id":8,"params":{"cursor":null,"limit":null,"threadId":null}}|}
     && js
          (P.apps_installed_request ~id:(id 9) ~thread_id:None
             ~force_refresh:false)
        = {|{"method":"app/installed","id":9,"params":{"threadId":null}}|}
     && js
          (P.apps_installed_request ~id:(id 10)
             ~thread_id:(Some "thread-1") ~force_refresh:true)
        = {|{"method":"app/installed","id":10,"params":{"threadId":"thread-1","forceRefresh":true}}|}
     && js
          (P.apps_installed_response_json
             [
               {
                 P.id = "demo-app";
                 runtime_name = Some "Demo App";
                 enabled = false;
                 callable = false;
               };
             ])
        = {|{"apps":[{"id":"demo-app","runtimeName":"Demo App","enabled":false,"callable":false}]}|}
     && js
          (P.apps_read_request ~id:(id 9) ~app_ids:[ "app-a"; "app-b" ]
             ~thread_id:None ~include_tools:true)
        = {|{"method":"app/read","id":9,"params":{"appIds":["app-a","app-b"],"threadId":null,"includeTools":true}}|});
   check "payload environment add redacts debug token"
     (let params =
        {
          P.environment_id = "remote-a";
          exec_server_url = "ws://127.0.0.1:8765";
          connect_timeout_ms = Some 300000;
          auth_bearer_token = Some "private-executor-token";
          websocket_request_id = Some "caller-sample-id";
          skills = None;
        }
      in
      js (P.environment_add_request ~id:(id 9) params)
      = {|{"method":"environment/add","id":9,"params":{"environmentId":"remote-a","execServerUrl":"ws://127.0.0.1:8765","connectTimeoutMs":300000,"authBearerToken":"private-executor-token","websocketRequestId":"caller-sample-id","skills":null}}|}
      && (let debug = P.environment_add_debug params in
          not
            (let needle = "private-executor-token" in
             let rec contains i =
               i + String.length needle <= String.length debug
               && (String.sub debug i (String.length needle) = needle
                  || contains (i + 1))
             in
             contains 0)));
   check "payload fs and experimental feature params"
     (js (P.fs_get_metadata_request ~id:(id 10) ~path:"/tmp/example")
      = {|{"method":"fs/getMetadata","id":10,"params":{"path":"/tmp/example"}}|}
     && js
          (P.fs_watch_request ~id:(id 10) ~watch_id:"watch-git"
             ~path:"/tmp/repo/.git")
        = {|{"method":"fs/watch","id":10,"params":{"watchId":"watch-git","path":"/tmp/repo/.git"}}|}
     && js
          (P.experimental_feature_list_request ~id:(id 8)
             P.experimental_feature_list_params_default)
        = {|{"method":"experimentalFeature/list","id":8,"params":{"cursor":null,"limit":null,"threadId":null,"names":null,"compact":null}}|}
     && (match J.parse {|{"compact":null}|} with
        | Ok json ->
            P.experimental_feature_list_params_of_json json
            = P.experimental_feature_list_params_default
        | Error _ -> false)
     && js
          (P.experimental_feature_list_request ~id:(id 8)
             {
               P.experimental_feature_list_params_default with
               P.cursor = Some "3";
               limit = Some 2;
               thread_id = Some "00000000-0000-4000-8000-000000000001";
             })
        = {|{"method":"experimentalFeature/list","id":8,"params":{"cursor":"3","limit":2,"threadId":"00000000-0000-4000-8000-000000000001","names":null,"compact":null}}|});
   check "payload background terminals"
     (js
        (P.thread_background_terminals_clean_request ~id:(id 8)
           ~thread_id:"thr_123")
      = {|{"method":"thread/backgroundTerminals/clean","id":8,"params":{"threadId":"thr_123"}}|}
     && js
          (P.thread_background_terminals_list_request ~id:(id 8)
             ~thread_id:"thr_123" ~cursor:None ~limit:None)
        = {|{"method":"thread/backgroundTerminals/list","id":8,"params":{"threadId":"thr_123","cursor":null,"limit":null}}|}
     && js
          (P.thread_background_terminals_terminate_request ~id:(id 8)
             ~thread_id:"thr_123" ~process_id:"42")
        = {|{"method":"thread/backgroundTerminals/terminate","id":8,"params":{"threadId":"thr_123","processId":"42"}}|});
   check "payload realtime start full params"
     (let params =
        {
          (P.thread_realtime_start_params_default "thr_123") with
          P.client_managed_handoffs = Some true;
          delegation_ack_filler = Some false;
          flush_transcript_tail_on_session_end = Some true;
          codex_response_handoff_mode = Some "bemTags";
          codex_response_handoff_channel_prefixes =
            Some
              [
                ("analysis", [ "[THINKING]" ]);
                ("commentary", [ "[PROGRESS]"; "[UPDATE]" ]);
                ("final", [ "[DONE]" ]);
              ];
          model = Some "realtime-treatment-model";
          include_startup_context = Some false;
          initial_items =
            Some
              [
                { P.role = "developer"; text = "Remember this." };
                { P.role = "assistant"; text = "Understood." };
              ];
          realtime_start_instructions =
            Some "Use realtime output channels.";
          realtime_end_instructions =
            Some "Resume normal text responses.";
          prompt = Some (Some "You are on a call");
          realtime_session_id = Some "sess_456";
          voice_session_id = Some "voice_789";
          version = Some "v3";
        }
      in
      js (P.thread_realtime_start_request ~id:(id 9) params)
      = {|{"method":"thread/realtime/start","id":9,"params":{"threadId":"thr_123","clientManagedHandoffs":true,"delegationAckFiller":false,"flushTranscriptTailOnSessionEnd":true,"codexResponsesAsItems":null,"codexResponseItemPrefix":null,"codexResponseHandoffMode":"bemTags","codexResponseHandoffChannelPrefixes":{"analysis":["[THINKING]"],"commentary":["[PROGRESS]","[UPDATE]"],"final":["[DONE]"]},"model":"realtime-treatment-model","outputModality":"audio","includeStartupContext":false,"initialItems":[{"role":"developer","text":"Remember this."},{"role":"assistant","text":"Understood."}],"realtimeStartInstructions":"Use realtime output channels.","realtimeEndInstructions":"Resume normal text responses.","prompt":"You are on a call","realtimeSessionId":"sess_456","voiceSessionId":"voice_789","transport":null,"version":"v3"}}|});
   check "payload realtime start prompt tri-state"
     (let default_params = P.thread_realtime_start_params_default "thr_123" in
      js (P.thread_realtime_start_request ~id:(id 9) default_params)
      = {|{"method":"thread/realtime/start","id":9,"params":{"threadId":"thr_123","clientManagedHandoffs":null,"delegationAckFiller":null,"flushTranscriptTailOnSessionEnd":null,"codexResponsesAsItems":null,"codexResponseItemPrefix":null,"codexResponseHandoffMode":null,"codexResponseHandoffChannelPrefixes":null,"model":null,"outputModality":"audio","includeStartupContext":null,"initialItems":null,"realtimeStartInstructions":null,"realtimeEndInstructions":null,"realtimeSessionId":null,"voiceSessionId":null,"transport":null,"version":null}}|}
      && js
           (P.thread_realtime_start_request ~id:(id 9)
              { default_params with P.prompt = Some None })
         = {|{"method":"thread/realtime/start","id":9,"params":{"threadId":"thr_123","clientManagedHandoffs":null,"delegationAckFiller":null,"flushTranscriptTailOnSessionEnd":null,"codexResponsesAsItems":null,"codexResponseItemPrefix":null,"codexResponseHandoffMode":null,"codexResponseHandoffChannelPrefixes":null,"model":null,"outputModality":"audio","includeStartupContext":null,"initialItems":null,"realtimeStartInstructions":null,"realtimeEndInstructions":null,"prompt":null,"realtimeSessionId":null,"voiceSessionId":null,"transport":null,"version":null}}|}
      && (match
            J.parse
              {|{"threadId":"thr_123","codexResponseHandoffPrefix":"","outputModality":"audio","realtimeSessionId":null,"transport":null}|}
          with
         | Ok json -> P.thread_realtime_start_prompt_of_json json = None
         | Error _ -> false)
      && (match J.parse {|{"threadId":"thr_123","prompt":null}|} with
         | Ok json ->
             P.thread_realtime_start_prompt_of_json json = Some None
         | Error _ -> false));
   check "payload realtime append speech and notifications"
     (js
        (P.thread_realtime_append_speech_request ~id:(id 10)
           ~thread_id:"thr_123" ~text:"Short voice update")
      = {|{"method":"thread/realtime/appendSpeech","id":10,"params":{"threadId":"thr_123","text":"Short voice update"}}|}
     && js
          (P.thread_status_changed_notification ~thread_id:"thr_123"
             ~status:"idle")
        = {|{"method":"thread/status/changed","params":{"threadId":"thr_123","status":{"type":"idle"}}}|}
     && js
          (P.model_safety_buffering_updated_notification
             ~thread_id:"thr_123" ~turn_id:"turn_123"
             ~model:"current-model" ~use_cases:[ "cyber" ]
             ~reasons:[ "user_risk" ] ~show_buffering_ui:true
             ~faster_model:(Some "faster-model"))
        = {|{"method":"model/safetyBuffering/updated","params":{"threadId":"thr_123","turnId":"turn_123","model":"current-model","useCases":["cyber"],"reasons":["user_risk"],"showBufferingUi":true,"fasterModel":"faster-model"}}|}
     && js
          (P.thread_realtime_output_audio_delta_notification
             ~thread_id:"thr_123"
             ~audio:
               {
                 P.data = "AQID";
                 sample_rate = 24000;
                 num_channels = 1;
                 samples_per_channel = Some 512;
                 item_id = None;
               })
        = {|{"method":"thread/realtime/outputAudio/delta","params":{"threadId":"thr_123","audio":{"data":"AQID","sampleRate":24000,"numChannels":1,"samplesPerChannel":512,"itemId":null}}}|});
   check "payload thread start client response"
     (let thread =
        {
          P.id = "67e55044-10b1-426f-9247-bb680e5fe0c8";
          environments = None;
          extra = None;
          session_id = "67e55044-10b1-426f-9247-bb680e5fe0c7";
          forked_from_id = None;
          attached_to_thread_id = None;
          parent_thread_id = None;
          preview = "first prompt";
          ephemeral = true;
          section = None;
          section_entered_at = None;
          project_id = None;
          history_mode = "legacy";
          model_provider = "openai";
          model = None;
          reasoning_effort = None;
          created_at = 1;
          updated_at = 2;
          recency_at = Some 3;
          status = "idle";
          path = None;
          cwd = "/tmp";
          cli_version = "0.0.0";
          originator = None;
          source = "exec";
          can_accept_direct_input = None;
          thread_source = None;
          agent_nickname = None;
          agent_role = None;
          git_info = None;
          name = None;
          daybreak_enabled = None;
          daybreak_program_propagation_enrolled = None;
          turns = [];
        }
      in
      js
        (P.thread_start_client_response ~id:(id 7)
           {
             P.isolated_dynamic_tools = false;
             disabled_plugin_ids = [];
             thread;
             model = "gpt-5";
             model_provider = "openai";
             service_tier = None;
             cwd = "/tmp";
             runtime_workspace_roots = [];
             instruction_sources = [ "/tmp/AGENTS.md" ];
             approval_policy = "on-request";
             approvals_reviewer = "user";
             sandbox_type = "dangerFullAccess";
             active_permission_profile = None;
             reasoning_effort = None;
             multi_agent_mode = "explicitRequestOnly";
           })
      = {|{"method":"thread/start","id":7,"response":{"thread":{"id":"67e55044-10b1-426f-9247-bb680e5fe0c8","environments":null,"extra":null,"sessionId":"67e55044-10b1-426f-9247-bb680e5fe0c7","forkedFromId":null,"attachedToThreadId":null,"parentThreadId":null,"preview":"first prompt","ephemeral":true,"section":null,"sectionEnteredAt":null,"projectId":null,"historyMode":"legacy","modelProvider":"openai","model":null,"reasoningEffort":null,"createdAt":1,"updatedAt":2,"recencyAt":3,"status":{"type":"idle"},"path":null,"cwd":"/tmp","cliVersion":"0.0.0","originator":null,"source":"exec","canAcceptDirectInput":null,"threadSource":null,"agentNickname":null,"agentRole":null,"gitInfo":null,"name":null,"daybreakEnabled":null,"daybreakProgramPropagationEnrolled":null,"turns":[]},"model":"gpt-5","modelProvider":"openai","serviceTier":null,"disabledPluginIds":[],"cwd":"/tmp","runtimeWorkspaceRoots":[],"instructionSources":["/tmp/AGENTS.md"],"approvalPolicy":"on-request","approvalsReviewer":"user","sandbox":{"type":"dangerFullAccess"},"activePermissionProfile":null,"reasoningEffort":null,"multiAgentMode":"explicitRequestOnly"}}|}));


  (* deepening round 21: v2 core<->wire conversions + transport
     routing/delivery state machine *)
  (let module C =
     Codex_appserver.Codex_appserver_protocol_v2_core_conversion_semantics
   in
   let module J = Codex_appserver.Codex_json in
   let js json = J.to_string json in
   let parse text =
     match J.parse text with Ok json -> json | Error _ -> J.Null
   in
   check_eq "deepening21 conversion modules transcribed" "2"
     (string_of_int (List.length C.transcribed_modules));
   check "v2 experimental marking reasons"
     (C.ask_for_approval_experimental_reason
        (C.Granular
           {
             sandbox_approval = true;
             rules = false;
             skill_approval = false;
             request_permissions = false;
             mcp_elicitations = true;
           })
      = Some "askForApproval.granular"
     && C.ask_for_approval_experimental_reason C.On_request = None
     && C.config_experimental_reason ~approvals_reviewer:(Some "autoReview")
        = Some "config/read.approvalsReviewer"
     && C.config_experimental_reason ~approvals_reviewer:None = None);
   check "v2 foreign path uri native conversion"
     (List.for_all
        (fun (uri, native) ->
          match C.path_uri_parse uri with
          | Some parsed ->
              C.path_uri_to_native parsed = native
              && (C.native_to_path_uri native).C.uri = uri
          | None -> false)
        [
          ("file:///home/alice/repo", "/home/alice/repo");
          ( "file:///C:/Users/Alice%20Smith/repo",
            "C:\\Users\\Alice Smith\\repo" );
          ("file://server/share/repo", "\\\\server\\share\\repo");
        ]
     && C.path_uri_parse "https://example.com/x" = None
     && (match
           C.config_requirements_paths_of_json
             (parse
                {|{"requirements":{"sqliteHome":"file:///C:/Users/alice/.codex/state","logDir":"file:///C:/Users/alice/.codex/logs","modelCatalogJson":"file:///C:/Users/alice/.codex/models.json"}}|})
         with
        | Some paths ->
            Option.map C.path_uri_to_native paths.C.sqlite_home
            = Some "C:\\Users\\alice\\.codex\\state"
            && Option.map C.path_uri_to_native paths.C.log_dir
               = Some "C:\\Users\\alice\\.codex\\logs"
            && Option.map C.path_uri_to_native paths.C.model_catalog_json
               = Some "C:\\Users\\alice\\.codex\\models.json"
        | None -> false));
   check "v2 agent message file environment and voice item"
     ((match
         C.agent_message_file_environment_of_json
           (parse
              {|{"type":"agentMessage","id":"previous","text":"Older reply","fileEnvironment":{"environmentId":"remote","workspaceRoots":["/repo"]}}|})
       with
      | Some env ->
          env.C.environment_id = "remote" && env.C.cwd = None
          && env.C.workspace_roots = [ "/repo" ]
      | None -> false)
     && js
          (C.realtime_item_to_json
             (C.realtime_item_of_json
                (parse
                   {|{"id":"speech","realtimeSessionId":"voice","type":"transcriptSegment","role":"assistant","text":"hello"}|})))
        = {|{"id":"speech","realtimeSessionId":"voice","type":"transcriptSegment","role":"assistant","text":"hello"}|});
   check "v2 moderation display normalization"
     (List.for_all
        (fun (display, expected) ->
          js
            (C.moderation_of_core_json
               (parse
                  (Printf.sprintf
                     {|{"moderated":%s,"display":%s}|}
                     (if display = "null" then "false" else "true")
                     display)))
          = expected)
        [
          ( "null",
            {|{"moderated":false,"display":null,"promptWellbeingResults":null}|}
          );
          ( {|{"version":1,"mode":"show","trustedContacts":"check","annotation":{"kind":"wellbeingHelpline","subject":"prompt"},"additionalV1Field":true}|},
            {|{"moderated":true,"display":{"version":1,"mode":"show","trustedContacts":"check","annotation":{"kind":"wellbeingHelpline","subject":"prompt"}},"promptWellbeingResults":null}|}
          );
          ( {|{"version":1,"mode":"hide","replacement":{"kind":"wellbeingPromptHelpline"}}|},
            {|{"moderated":true,"display":{"version":1,"mode":"hide","replacement":{"kind":"wellbeingPromptHelpline"}},"promptWellbeingResults":null}|}
          );
          ( {|{"version":1,"mode":"block","reason":{"kind":"cyber","trustedAccess":false}}|},
            {|{"moderated":true,"display":{"version":1,"mode":"block","reason":{"kind":"cyber","trustedAccess":false}},"promptWellbeingResults":null}|}
          );
        ]);
   check "v2 dynamic tool native result variants"
     (List.for_all
        (fun wire ->
          let extended =
            match parse wire with
            | J.Object fields ->
                J.Object (fields @ [ ("_meta", parse {|{"client":"extension"}|}) ])
            | other -> other
          in
          match C.dynamic_tool_result_of_json extended with
          | Some result ->
              js (C.dynamic_tool_result_to_json result) = wire
              && List.exists
                   (fun required ->
                     List.sort String.compare required
                     = (match parse wire with
                        | J.Object fields ->
                            List.sort String.compare (List.map fst fields)
                        | _ -> []))
                   C.dynamic_tool_result_schema_required
          | None -> false)
        [
          {|{"success":true,"structuredContent":{"threads":[{"id":"x","text":"a"}]}}|};
          {|{"success":true,"structuredContent":[]}|};
          {|{"success":true,"structuredContent":{}}|};
          {|{"success":true,"structuredContent":null}|};
          {|{"success":false,"errorMessage":"History unavailable"}|};
          {|{"success":true,"contentItems":[]}|};
        ]);
   check "v2 guardian review action foreign paths"
     ((match
         C.guardian_action_of_json
           (parse
              {|{"type":"command","source":"shell","command":"Remove-Item C:\\workspace\\example.sqlite","cwd":"C:\\workspace"}|})
       with
      | Some action ->
          js (C.guardian_action_to_json action)
          = {|{"type":"command","source":"shell","command":"Remove-Item C:\\workspace\\example.sqlite","cwd":"C:\\workspace"}|}
      | None -> false)
     && List.for_all
          (fun (uri, native) ->
            match C.path_uri_parse uri with
            | Some cwd_uri ->
                let action =
                  C.guardian_write_stdin_of_core ~approval_id:"stdin-approval"
                    ~process_id:"42" ~stdin:"yes\n" ~cwd_uri
                in
                js (C.guardian_action_to_json action)
                = Printf.sprintf
                    {|{"type":"writeStdin","approvalId":"stdin-approval","processId":"42","stdin":"yes\n","cwd":%s}|}
                    (js (J.str native))
                && (match C.guardian_write_stdin_to_core_cwd action with
                   | Some back -> back.C.uri = uri
                   | None -> false)
            | None -> false)
          [
            ("file:///home/alice/repo", "/home/alice/repo");
            ( "file:///C:/Users/Alice%20Smith/repo",
              "C:\\Users\\Alice Smith\\repo" );
            ("file://server/share/repo", "\\\\server\\share\\repo");
          ]);
   check "v2 additional permissions localization and macos rejection"
     ((match
         C.permissions_request_of_json
           (parse
              {|{"permissions":{"network":null,"fileSystem":{"read":["relative/path"],"write":null}}}|})
       with
      | Ok permissions ->
          C.additional_permissions_to_core permissions = Error `Invalid_input
      | Error _ -> false)
     && (match
           C.permissions_request_of_json
             (parse
                {|{"permissions":{"network":null,"fileSystem":null,"macos":{"preferences":"read_only","automations":"none","launchServices":false,"accessibility":false,"calendar":false,"reminders":false,"contacts":"none"}}}|})
         with
        | Error message -> message = "unknown field `macos`"
        | Ok _ -> false)
     && (match
           C.granted_permissions_response_of_json
             (parse
                {|{"permissions":{"network":{"enabled":true},"fileSystem":{"read":["/tmp/read-only"],"write":["/tmp/read-write"]}}}|})
         with
        | Ok granted ->
            granted.C.network_enabled = Some true
            && granted.C.read = Some [ "/tmp/read-only" ]
            && granted.C.write = Some [ "/tmp/read-write" ]
            && C.additional_permissions_to_core granted = Ok granted
        | Error _ -> false));
   check "v2 user input media core conversion"
     (List.for_all
        (fun wire ->
          match C.user_input_of_json (parse wire) with
          | Some input ->
              js
                (C.user_input_to_json
                   (C.user_input_from_core (C.user_input_into_core input)))
              = wire
          | None -> false)
        [
          {|{"type":"audio","url":"data:audio/wav;base64,AAA"}|};
          {|{"type":"audio","fileId":"file_audio"}|};
          {|{"type":"image","fileId":"file_123","detail":"high"}|};
        ]
     && (match
           C.user_input_of_json
             (parse {|{"type":"audio","fileId":"file_audio","durationMs":1000}|})
         with
        | Some input ->
            js
              (C.user_input_to_json
                 (C.user_input_from_core (C.user_input_into_core input)))
            = {|{"type":"audio","fileId":"file_audio"}|}
        | None -> false)
     && C.user_input_into_core
          (C.Image_inline
             { url = "https://example.com/image.png"; detail = Some "original" })
        = C.Core_image_inline
            {
              image_url = "https://example.com/image.png";
              detail = Some "original";
            }
     && C.user_input_into_core
          (C.Local_image { path = "local/image.png"; detail = Some "original" })
        = C.Core_local_image
            { path = "local/image.png"; detail = Some "original" }
     && C.user_input_into_core
          (C.Audio_inline { url = "data:audio/wav;base64,AAA" })
        = C.Core_audio_inline { audio_url = "data:audio/wav;base64,AAA" }
     && C.user_input_into_core (C.Local_audio { path = "local/audio.mp3" })
        = C.Core_local_audio { path = "local/audio.mp3" }
     && C.user_input_from_core
          (C.Core_image_file { file_id = "file_123"; detail = Some "high" })
        = C.Image_file { file_id = "file_123"; detail = Some "high" });
   check "v2 elicitation schema primitives"
     (match
        C.elicitation_schema_of_json
          (parse
             {|{"$schema":"https://json-schema.org/draft/2020-12/schema","type":"object","properties":{"email":{"type":"string","title":"Email","description":"Work email address","format":"email","default":"dev@example.com"},"count":{"type":"integer","title":"Count","description":"How many items to create","minimum":1,"maximum":5,"default":3},"confirmed":{"type":"boolean","title":"Confirm","description":"Approve the pending action","default":true},"legacyChoice":{"type":"string","title":"Action","description":"Legacy titled enum form","enum":["allow","deny"],"enumNames":["Allow","Deny"],"default":"allow"}},"required":["email","confirmed"]}|})
      with
      | Some schema ->
          schema.C.schema_uri
          = Some "https://json-schema.org/draft/2020-12/schema"
          && schema.C.required = Some [ "email"; "confirmed" ]
          && List.map fst schema.C.properties
             = [ "confirmed"; "count"; "email"; "legacyChoice" ]
          && (match List.assoc_opt "email" schema.C.properties with
             | Some
                 (C.Prim_string
                    {
                      format = Some "email";
                      default = Some "dev@example.com";
                      min_length = None;
                      max_length = None;
                      _;
                    }) ->
                 true
             | _ -> false)
          && (match List.assoc_opt "count" schema.C.properties with
             | Some
                 (C.Prim_number
                    {
                      number_type = "integer";
                      minimum = Some 1;
                      maximum = Some 5;
                      default = Some 3;
                      _;
                    }) ->
                 true
             | _ -> false)
          && (match List.assoc_opt "legacyChoice" schema.C.properties with
             | Some
                 (C.Prim_legacy_enum
                    {
                      enum_values = [ "allow"; "deny" ];
                      enum_names = Some [ "Allow"; "Deny" ];
                      default = Some "allow";
                      _;
                    }) ->
                 true
             | _ -> false)
      | None -> false);
   check "v2 elicitation core request conversions"
     ((match
         C.elicitation_request_of_core ~mode:"form" ~meta:None
           ~message:"Allow this request?"
           ~requested_schema:
             (parse
                {|{"type":"object","properties":{"confirmed":{"type":"boolean"}},"required":["confirmed"]}|})
           ~url:"" ~elicitation_id:"" ~title:"" ~description:"" ~challenge:""
       with
      | Some
          (C.Elicitation_form
             { meta = None; message = "Allow this request?"; requested_schema }) ->
          requested_schema.C.required = Some [ "confirmed" ]
      | _ -> false)
     && (let schema =
           parse
             {|{"type":"object","properties":{"template":{"type":"openai/imagePicker","title":"Template","items":[{"id":"monthly-review","title":"Monthly review","image":"data:image/svg+xml;base64,PHN2Zz48L3N2Zz4="}]}},"required":["template"]}|}
         in
         match
           C.elicitation_request_of_core ~mode:"openai/form" ~meta:None
             ~message:"Choose a report" ~requested_schema:schema ~url:""
             ~elicitation_id:"" ~title:"" ~description:"" ~challenge:""
         with
         | Some
             (C.Elicitation_openai_form
                { message = "Choose a report"; requested_schema; _ }) ->
             requested_schema = schema
         | _ -> false)
     && (match
           C.elicitation_request_of_core ~mode:"url" ~meta:None
             ~message:"Finish sign-in" ~requested_schema:J.Null
             ~url:"https://example.com/complete"
             ~elicitation_id:"elicitation-123" ~title:"" ~description:""
             ~challenge:""
         with
        | Some
            (C.Elicitation_url
               {
                 message = "Finish sign-in";
                 url = "https://example.com/complete";
                 elicitation_id = "elicitation-123";
                 _;
               }) ->
            true
        | _ -> false)
     && List.for_all
          (fun meta ->
            match
              C.elicitation_request_of_core ~mode:"openai/userVerification"
                ~meta ~message:"" ~requested_schema:J.Null ~url:""
                ~elicitation_id:"" ~title:"Approve"
                ~description:"Review operation" ~challenge:"AQID"
            with
            | Some request -> (
                match C.user_verification_to_json request with
                | Some wire ->
                    C.user_verification_of_json wire = Some request
                    && J.find "_meta" wire
                       = Some (Option.value meta ~default:J.Null)
                | None -> false)
            | None -> false)
          [ None; Some (parse {|{"example/display":{"label":"Operation"}}|}) ]);
   check "v2 model access programs and cyber wire formats"
     (List.for_all
        (fun (core_availability, app_availability, normalized) ->
          let core =
            C.model_access_programs_of_core_json
              (parse
                 (Printf.sprintf
                    {|{"cyber":["standard","daybreak_blue","daybreak_red"],"daybreak_availability":%s}|}
                    core_availability))
          in
          let app =
            C.model_access_programs_of_app_json
              (parse
                 (Printf.sprintf
                    {|{"cyber":["standard","daybreakBlue","daybreakRed"],"daybreakAvailability":%s}|}
                    app_availability))
          in
          core = app
          && js (C.model_access_programs_to_app_json app)
             = Printf.sprintf
                 {|{"cyber":["standard","daybreakBlue","daybreakRed"],"daybreakAvailability":%s}|}
                 normalized)
        [
          ({|"available"|}, {|"available"|}, {|"available"|});
          ({|"enrollment_required"|}, {|"enrollmentRequired"|}, {|"enrollmentRequired"|});
          ({|"unavailable_for_model"|}, {|"unavailableForModel"|}, {|"unavailableForModel"|});
          ({|"default"|}, {|"default"|}, {|"default"|});
          ({|"future_status"|}, {|"futureStatus"|}, {|"default"|});
        ]
     && (let legacy_core =
           C.model_access_programs_of_core_json
             (parse {|{"cyber":["standard","daybreak_blue"]}|})
         in
         let legacy_app =
           C.model_access_programs_of_app_json
             (parse {|{"cyber":["standard","daybreakBlue"]}|})
         in
         legacy_core = legacy_app
         && js (C.model_access_programs_to_app_json legacy_app)
            = {|{"cyber":["standard","daybreakBlue"],"daybreakAvailability":"default"}|})
     && List.for_all
          (fun (app_value, core_value) ->
            C.turn_start_cyber_program ~app_value = (app_value, core_value))
          [
            ("standard", "standard");
            ("daybreakBlue", "daybreak_blue");
            ("daybreakRed", "daybreak_red");
          ]);
   check "v2 background terminals foreign cwd round trip"
     (List.for_all
        (fun (uri, native) ->
          match C.path_uri_parse uri with
          | Some cwd_uri ->
              let terminal =
                {
                  C.item_id = "item_123";
                  process_id = "42";
                  command = "run server";
                  cwd_uri;
                  os_pid = None;
                  cpu_percent = None;
                  rss_kb = None;
                }
              in
              let wire =
                C.background_terminals_list_response_json [ terminal ]
                  ~next_cursor:None
              in
              js wire
              = Printf.sprintf
                  {|{"data":[{"itemId":"item_123","processId":"42","command":"run server","cwd":%s,"osPid":null,"cpuPercent":null,"rssKb":null}],"nextCursor":null}|}
                  (js (J.str native))
              && (match C.background_terminals_list_response_of_json wire with
                  | Some [ back ] -> back.C.cwd_uri.C.uri = uri
                  | _ -> false)
          | None -> false)
        [
          ("file:///home/alice/repo", "/home/alice/repo");
          ( "file:///C:/Users/Alice%20Smith/repo",
            "C:\\Users\\Alice Smith\\repo" );
          ("file://server/share/repo", "\\\\server\\share\\repo");
        ]));
  (let module T =
     Codex_appserver.Codex_appserver_transport_routing_delivery_semantics
   in
   let module J = Codex_appserver.Codex_json in
   let notif method_ =
     T.notification_message method_
       (J.obj [ ("method", J.str method_); ("params", J.obj []) ])
   in
   let conn ~id ~capacity ~routing ~disconnect_on_full =
     T.connection_new ~id ~capacity ~routing ~disconnect_on_full
   in
   let ready ~experimental_api ~opted_out =
     T.routing_ready ~experimental_api ~opted_out
   in
   check_eq "deepening21 transport modules transcribed" "3"
     (string_of_int (List.length T.transcribed_modules));
   check "transport optional progress leaves room for required"
     (let connection =
        conn ~id:7 ~capacity:2
          ~routing:(ready ~experimental_api:true ~opted_out:[])
          ~disconnect_on_full:true
      in
      let outcomes =
        List.map
          (fun method_ ->
            T.route_to_connection [ connection ] ~id:7 (notif method_))
          [
            "item/mcpToolCall/progress";
            "thread/realtime/started";
            "thread/search/partial";
            "thread/realtime/started";
          ]
      in
      outcomes
      = [
          T.Routed T.Dropped_reserved;
          T.Routed T.Delivered;
          T.Routed T.Dropped_reserved;
          T.Routed T.Delivered;
        ]
      && not !(connection.T.disconnected)
      && T.queue_length connection = 2);
   check "transport targeted filter runs before disconnect"
     (List.for_all
        (fun (opt_out, expect_disconnect) ->
          let connection =
            conn ~id:7 ~capacity:1
              ~routing:
                (ready ~experimental_api:false ~opted_out:[ opt_out ])
              ~disconnect_on_full:true
          in
          connection.T.queue := [ notif "configWarning" ];
          let outcome =
            T.route_to_connection [ connection ] ~id:7
              (notif "configWarning")
          in
          !(connection.T.disconnected) = expect_disconnect
          && outcome
             = (if expect_disconnect then T.Routed T.Disconnected
                else T.Filtered))
        [ ("configWarning", false); ("other", true) ]);
   check "transport opt-out targeted delivery"
     (let muted =
        conn ~id:10 ~capacity:1
          ~routing:
            (ready ~experimental_api:true ~opted_out:[ "configWarning" ])
          ~disconnect_on_full:false
      in
      let open_ =
        conn ~id:11 ~capacity:1
          ~routing:(ready ~experimental_api:true ~opted_out:[])
          ~disconnect_on_full:false
      in
      T.route_to_connection [ muted ] ~id:10 (notif "configWarning")
      = T.Filtered
      && T.queue_length muted = 0
      && T.route_to_connection [ open_ ] ~id:11 (notif "configWarning")
         = T.Routed T.Delivered
      && T.queue_length open_ = 1);
   check "transport experimental gate and stable auth recovery"
     (List.for_all
        (fun routing ->
          let connection =
            conn ~id:12 ~capacity:4 ~routing ~disconnect_on_full:false
          in
          T.route_to_connection [ connection ] ~id:12
            (notif "thread/realtime/started")
          = T.Filtered
          && T.route_to_connection [ connection ] ~id:12
               (notif "modelProvider/authRecoveryStarted")
             = T.Routed T.Delivered
          && T.route_to_connection [ connection ] ~id:12
               (notif "modelProvider/authRecoveryCompleted")
             = T.Routed T.Delivered)
        [
          T.connection_routing_new ();
          ready ~experimental_api:false ~opted_out:[];
        ]
     &&
     let connection =
       conn ~id:13 ~capacity:1
         ~routing:(ready ~experimental_api:true ~opted_out:[])
         ~disconnect_on_full:false
     in
     T.route_to_connection [ connection ] ~id:13
       (notif "thread/realtime/started")
     = T.Routed T.Delivered);
   check "transport approval fields follow each recipient"
     (let approval =
        {
          T.kind = T.Approval_request;
          payload =
            J.obj
              [
                ("method", J.str "item/commandExecution/requestApproval");
                ( "params",
                  J.obj
                    [
                      ("threadId", J.str "thr_123");
                      ( "additionalPermissions",
                        J.obj
                          [
                            ("network", J.Null);
                            ( "fileSystem",
                              J.obj
                                [
                                  ( "read",
                                    J.Array [ J.str "/tmp/allowed" ] );
                                  ("write", J.Null);
                                ] );
                          ] );
                    ] );
              ];
        }
      in
      List.for_all
        (fun broadcast ->
          let stable =
            conn ~id:8 ~capacity:1
              ~routing:
                (ready ~experimental_api:false
                   ~opted_out:[ "item/commandExecution/requestApproval" ])
              ~disconnect_on_full:false
          in
          let experimental =
            conn ~id:9 ~capacity:1
              ~routing:(ready ~experimental_api:true ~opted_out:[])
              ~disconnect_on_full:false
          in
          (if broadcast then
             ignore (T.route_broadcast [ stable; experimental ] approval)
           else begin
             ignore
               (T.route_to_connection [ stable; experimental ] ~id:8 approval);
             ignore
               (T.route_to_connection [ stable; experimental ] ~id:9 approval)
           end);
          let params_of connection =
            match !(connection.T.queue) with
            | [ message ] -> J.find "params" message.T.payload
            | _ -> None
          in
          (match params_of stable with
           | Some params -> J.find "additionalPermissions" params = None
           | None -> false)
          &&
          match params_of experimental with
          | Some params ->
              J.find "additionalPermissions" params
              = Some
                  (J.obj
                     [
                       ("network", J.Null);
                       ( "fileSystem",
                         J.obj
                           [
                             ("read", J.Array [ J.str "/tmp/allowed" ]);
                             ("write", J.Null);
                           ] );
                     ])
          | None -> false)
        [ false; true ]);
   check "transport broadcast only reaches eligible connections"
     (List.for_all
        (fun eligible_count ->
          let ineligible =
            [
              conn ~id:0 ~capacity:1
                ~routing:(T.connection_routing_new ())
                ~disconnect_on_full:false;
              conn ~id:1 ~capacity:1
                ~routing:(ready ~experimental_api:false ~opted_out:[])
                ~disconnect_on_full:false;
              conn ~id:2 ~capacity:1
                ~routing:
                  (ready ~experimental_api:true
                     ~opted_out:[ "thread/realtime/started" ])
                ~disconnect_on_full:false;
            ]
          in
          let eligible =
            List.init eligible_count (fun index ->
                conn ~id:(3 + index) ~capacity:1
                  ~routing:(ready ~experimental_api:true ~opted_out:[])
                  ~disconnect_on_full:false)
          in
          let state =
            T.route_broadcast (ineligible @ eligible)
              (notif "thread/realtime/started")
          in
          List.for_all (fun c -> T.queue_length c = 0) ineligible
          && List.for_all (fun c -> T.queue_length c = 1) eligible
          && List.length state.T.outcomes = eligible_count
          && state.T.pending = [])
        [ 0; 1; 2 ]);
   check "transport broadcast snapshot excludes late joiner"
     (let routing_a = T.connection_routing_new () in
      let routing_b = T.connection_routing_new () in
      let token_a =
        T.routing_publish routing_a
          (T.delivery_policy_new ~experimental_api:true ~opted_out:[])
      in
      let token_b =
        T.routing_publish routing_b
          (T.delivery_policy_new ~experimental_api:true ~opted_out:[])
      in
      let first =
        conn ~id:1 ~capacity:1 ~routing:routing_a ~disconnect_on_full:false
      in
      let late =
        conn ~id:2 ~capacity:1 ~routing:routing_b ~disconnect_on_full:false
      in
      first.T.queue := [ notif "configWarning" ];
      Option.iter T.open_broadcasts token_a;
      let state =
        T.route_broadcast [ first; late ] (notif "thread/realtime/started")
      in
      Option.iter T.open_broadcasts token_b;
      ignore (T.drain_one first);
      let resumed = T.resume_broadcast state in
      resumed.T.pending = []
      && T.queue_length first = 1 && T.queue_length late = 0
      && T.drain_one first <> None
      &&
      let second =
        T.route_broadcast [ first; late ] (notif "thread/realtime/started")
      in
      second.T.pending = []
      && T.queue_length late = 1);
   check "transport broadcast disconnects slow connection only"
     (let fast =
        conn ~id:1 ~capacity:1
          ~routing:(ready ~experimental_api:true ~opted_out:[])
          ~disconnect_on_full:true
      in
      let slow =
        conn ~id:2 ~capacity:1
          ~routing:(ready ~experimental_api:true ~opted_out:[])
          ~disconnect_on_full:true
      in
      slow.T.queue := [ notif "configWarning" ];
      let state = T.route_broadcast [ fast; slow ] (notif "configWarning") in
      state.T.pending = []
      && !(slow.T.disconnected) && not !(fast.T.disconnected)
      && T.queue_length fast = 1 && T.queue_length slow = 1);
   check "transport stdio waits instead of disconnecting"
     (let connection =
        conn ~id:3 ~capacity:1
          ~routing:(ready ~experimental_api:true ~opted_out:[])
          ~disconnect_on_full:false
      in
      connection.T.queue := [ notif "configWarning" ];
      T.route_to_connection [ connection ] ~id:3 (notif "configWarning")
      = T.Routed T.Waiting
      && not !(connection.T.disconnected)
      && T.drain_one connection <> None
      && T.route_to_connection [ connection ] ~id:3 (notif "configWarning")
         = T.Routed T.Delivered
      && T.queue_length connection = 1);
   check "registration embedded opt-out and early broadcast"
     (T.registration_steps T.Embedded
      = [ T.Publish_policy; T.Open_broadcasts; T.Connection_registration ]
     && List.for_all
          (fun opt_out ->
            let routing = T.connection_routing_new () in
            let token =
              T.routing_publish routing
                (T.delivery_policy_new ~experimental_api:true
                   ~opted_out:(if opt_out then [ "account/updated" ] else []))
            in
            Option.iter T.open_broadcasts token;
            let connection =
              conn ~id:1 ~capacity:2 ~routing ~disconnect_on_full:false
            in
            let targeted =
              T.route_to_connection [ connection ] ~id:1
                (notif "account/updated")
            in
            (targeted = T.Routed T.Delivered) = not opt_out
            &&
            let state =
              T.route_broadcast [ connection ] (notif "project/changed")
            in
            List.length state.T.outcomes = 1)
          [ true; false ]);
   check "registration json exact opt-out before broadcast join"
     (T.registration_steps T.Json
      = [
          T.Publish_policy;
          T.Targeted_startup_messages;
          T.Connection_registration;
          T.Open_broadcasts;
        ]
     && List.for_all
          (fun (opt_out, receives_status) ->
            let routing = T.connection_routing_new () in
            let token =
              T.routing_publish routing
                (T.delivery_policy_new ~experimental_api:false
                   ~opted_out:[ opt_out ])
            in
            let joining =
              conn ~id:1 ~capacity:2 ~routing ~disconnect_on_full:false
            in
            let existing =
              conn ~id:8 ~capacity:2
                ~routing:(ready ~experimental_api:false ~opted_out:[])
                ~disconnect_on_full:false
            in
            let status = notif "remoteControl/status/changed" in
            let targeted =
              T.route_to_connection [ joining; existing ] ~id:1 status
            in
            (targeted = T.Routed T.Delivered) = receives_status
            && T.queue_length existing = 0
            &&
            let during = T.route_broadcast [ joining; existing ] status in
            during.T.pending = []
            && T.queue_length joining = (if receives_status then 1 else 0)
            && T.queue_length existing = 1
            &&
            (Option.iter T.open_broadcasts token;
             let after = T.route_broadcast [ joining; existing ] status in
             after.T.pending = []
             && T.queue_length existing = 2
             && T.queue_length joining
                = (if receives_status then 2 else 0)))
          [
            ("remoteControl/status/changed", false);
            ("remoteControl/*", true);
          ]));

  (* deepening round 22: outgoing notification goldens,
     experimental derive, daemon client/output, request
     serialization queue, fuzzy search session *)
  (let module O =
     Codex_appserver
     .Codex_appserver_outgoing_notification_serialization_semantics
   in
   let module E =
     Codex_appserver.Codex_appserver_experimental_api_derive_semantics
   in
   let module D =
     Codex_appserver.Codex_appserver_daemon_client_output_semantics
   in
   let module Q =
     Codex_appserver.Codex_appserver_request_serialization_queue_semantics
   in
   let module F =
     Codex_appserver.Codex_appserver_fuzzy_search_session_semantics
   in
   let js json = J.to_string json in
   check_eq "deepening22 modules transcribed" "7"
     (string_of_int
        (List.length O.transcribed_modules
        + List.length E.transcribed_modules
        + List.length D.transcribed_modules
        + List.length Q.transcribed_modules
        + List.length F.transcribed_modules));
   check "outgoing account login completed golden + envelope"
     (let notification =
        O.Account_login_completed
          {
            login_id = Some O.nil_uuid;
            success = true;
            error = None;
            onboarding_entrypoint = None;
          }
      in
      js (O.notification_to_json notification)
      = {|{"method":"account/login/completed","params":{"loginId":"00000000-0000-0000-0000-000000000000","success":true,"error":null,"onboardingEntrypoint":null}}|}
      && js (O.envelope_to_json ~emitted_at_ms:(Some 1234) notification)
         = {|{"method":"account/login/completed","params":{"loginId":"00000000-0000-0000-0000-000000000000","success":true,"error":null,"onboardingEntrypoint":null},"emittedAtMs":1234}|}
      && O.envelope_to_json ~emitted_at_ms:None notification
         = O.notification_to_json notification);
   check "outgoing rate limits + account updated goldens"
     (js
        (O.notification_to_json
           (O.Account_rate_limits_updated
              {
                rate_limits =
                  {
                    O.limit_id = Some "codex";
                    limit_name = None;
                    normal_model_slug = None;
                    primary =
                      Some
                        {
                          O.used_percent = 25;
                          window_duration_mins = Some 15;
                          resets_at = Some 123;
                        };
                    secondary = None;
                    credits = None;
                    individual_limit = None;
                    spend_control_reached = None;
                    plan_type = Some "SelfServeBusinessProLite";
                    rate_limit_reached_type = None;
                  };
              }))
      = {|{"method":"account/rateLimits/updated","params":{"rateLimits":{"limitId":"codex","limitName":null,"normalModelSlug":null,"primary":{"usedPercent":25,"windowDurationMins":15,"resetsAt":123},"secondary":null,"credits":null,"individualLimit":null,"spendControlReached":null,"planType":"self_serve_business_prolite","rateLimitReachedType":null}}}|}
      && js
           (O.notification_to_json
              (O.Account_updated
                 {
                   reason = None;
                   auth_mode = Some "Chatgpt";
                   plan_type = Some "SelfServeBusinessProLite";
                 }))
         = {|{"method":"account/updated","params":{"authMode":"chatgpt","planType":"self_serve_business_prolite","reason":null}}|});
   check "outgoing config/guardian/model/moderation goldens"
     (js
        (O.notification_to_json
           (O.Config_warning
              {
                summary = "Config error: using defaults";
                details = Some "error loading config: bad config";
                path = None;
                range = None;
              }))
      = {|{"method":"configWarning","params":{"summary":"Config error: using defaults","details":"error loading config: bad config"}}|}
      && js
           (O.notification_to_json
              (O.Guardian_warning
                 {
                   thread_id = "thread-1";
                   message =
                     "Automatic approval review denied the requested action.";
                 }))
         = {|{"method":"guardianWarning","params":{"threadId":"thread-1","message":"Automatic approval review denied the requested action."}}|}
      && js
           (O.notification_to_json
              (O.Model_rerouted
                 {
                   thread_id = "thread-1";
                   turn_id = "turn-1";
                   from_model = "gpt-5.3-codex";
                   to_model = "gpt-5.2";
                   reason = "HighRiskCyberActivity";
                 }))
         = {|{"method":"model/rerouted","params":{"threadId":"thread-1","turnId":"turn-1","fromModel":"gpt-5.3-codex","toModel":"gpt-5.2","reason":"highRiskCyberActivity"}}|}
      && js
           (O.notification_to_json
              (O.Model_verification
                 {
                   thread_id = "thread-1";
                   turn_id = "turn-1";
                   verifications = [ "TrustedAccessForCyber" ];
                 }))
         = {|{"method":"model/verification","params":{"threadId":"thread-1","turnId":"turn-1","verifications":["trustedAccessForCyber"]}}|}
      && js
           (O.notification_to_json
              (O.Turn_moderation_metadata
                 {
                   thread_id = "thread-1";
                   turn_id = "turn-1";
                   metadata =
                     J.Object [ ("presentation", J.String "inline") ];
                 }))
         = {|{"method":"turn/moderationMetadata","params":{"threadId":"thread-1","turnId":"turn-1","metadata":{"presentation":"inline"}}}|});
   check "outgoing typed response from result"
     (O.command_approval_response_from_result ~request_id:(O.Integer 7)
        (J.Object [ ("decision", J.String "acceptForSession") ])
      = Ok
          (O.Command_execution_request_approval
             { request_id = O.Integer 7; decision = O.Accept_for_session })
      && (match
            O.command_approval_response_from_result
              ~request_id:(O.Integer 7)
              (J.Object [ ("decision", J.String "bogus") ])
          with
          | Error _ -> true
          | Ok _ -> false));
   check "experimental derive enum variant shapes"
     (E.enum_variant_reason E.Unit = Some "enum/unit"
     && E.enum_variant_reason (E.Tuple 1) = Some "enum/tuple"
     && E.enum_variant_reason (E.Named { value = 1 }) = Some "enum/named"
     && E.enum_variant_reason (E.Stable_tuple 1) = None
     && E.experimental_required_message "enum/unit"
        = "enum/unit requires experimentalApi capability");
   check "experimental derive nested field/collection/map"
     (E.nested_field_reason { E.inner = Some (E.Named { value = 1 }) }
      = Some "enum/named"
     && E.nested_field_reason { E.inner = None } = None
     && E.nested_collection_reason
          { E.inners = [ E.Stable_tuple 1; E.Tuple 2 ] }
        = Some "enum/tuple"
     && E.nested_collection_reason { E.inners = [] } = None
     && E.nested_map_reason
          { E.inners = [ ("default", E.Named { value = 1 }) ] }
        = Some "enum/named"
     && E.nested_map_reason { E.inners = [] } = None);
   check "experimental derive optional field marked when some"
     (E.experimental_field_reason { E.optional_collection = Some [] }
      = Some "field/optionalCollection"
     && E.experimental_field_reason { E.optional_collection = None } = None
     && E.struct_reason
          [
            (E.Nested, E.Present None);
            (E.Direct "field/optionalCollection", E.Present None);
          ]
        = Some "field/optionalCollection");
   check "daemon user-agent version parsing"
     (D.parse_version_from_user_agent
        "codex_app_server_daemon/1.2.3 (Linux 6.8.0; x86_64) codex_cli_rs/1.2.3"
      = Ok "1.2.3"
     && (match D.parse_version_from_user_agent "codex_app_server_daemon" with
         | Error _ -> true
         | Ok _ -> false)
     && D.control_socket_response_timeout_secs = 2
     && D.initialize_request_id = 1);
   check "daemon remote control status camelCase"
     (js (D.remote_control_status_to_json D.Already_enabled)
      = {|"alreadyEnabled"|});
   check "daemon start output untagged inner serialization"
     (let lifecycle =
        {
          D.status = D.Already_running;
          backend = Some D.Pid;
          pid = None;
          managed_codex_path = "codex";
          managed_codex_version = Some "1.2.3";
          socket_path = "codex.sock";
          cli_version = Some "1.2.3";
          app_server_version = Some "1.2.4";
        }
      in
      let bootstrap =
        {
          D.bootstrap_status = "bootstrapped";
          backend = D.Pid;
          auto_update_enabled = true;
          remote_control_enabled = true;
          managed_codex_path = "codex";
          managed_codex_version = Some "1.2.3";
          socket_path = "codex.sock";
          cli_version = "1.2.3";
          app_server_version = "1.2.4";
        }
      in
      js (D.lifecycle_output_to_json lifecycle)
      = {|{"status":"alreadyRunning","backend":"pid","managedCodexPath":"codex","managedCodexVersion":"1.2.3","socketPath":"codex.sock","cliVersion":"1.2.3","appServerVersion":"1.2.4"}|}
      && D.remote_control_start_output_to_json (D.Start lifecycle)
         = D.lifecycle_output_to_json lifecycle
      && js (D.bootstrap_output_to_json bootstrap)
         = {|{"status":"bootstrapped","backend":"pid","autoUpdateEnabled":true,"remoteControlEnabled":true,"managedCodexPath":"codex","managedCodexVersion":"1.2.3","socketPath":"codex.sock","cliVersion":"1.2.3","appServerVersion":"1.2.4"}|}
      && D.remote_control_start_output_to_json (D.Bootstrap bootstrap)
         = D.bootstrap_output_to_json bootstrap);
   check "serialization queue different keys run concurrently"
     (let scheduler = Q.scheduler_new () in
      Q.enqueue scheduler (Q.Global "blocked")
        { Q.id = 1; access = Q.Exclusive; gate = Some 1 };
      Q.enqueue scheduler (Q.Global "other")
        { Q.id = 2; access = Q.Exclusive; gate = Some 1 };
      Q.running_ids scheduler (Q.Global "blocked") = [ 1 ]
      && Q.running_ids scheduler (Q.Global "other") = [ 2 ]
      && Q.started_ids scheduler = [ 1; 2 ]);
   check "serialization queue later read waits behind queued writer"
     (let scheduler = Q.scheduler_new () in
      let key = Q.Global "test" in
      let enqueue id access =
        Q.enqueue scheduler key { Q.id; access; gate = Some 1 }
      in
      enqueue 1 Q.Shared_read;
      enqueue 2 Q.Exclusive;
      enqueue 3 Q.Shared_read;
      Q.running_ids scheduler key = [ 1 ]
      && Q.pending_ids scheduler key = [ 2; 3 ]
      && (Q.finish scheduler key 1;
          Q.running_ids scheduler key = [ 2 ]
          && Q.pending_ids scheduler key = [ 3 ])
      && (Q.finish scheduler key 2;
          Q.running_ids scheduler key = [ 3 ]
          && Q.started_ids scheduler = [ 1; 2; 3 ]));
   check "serialization queue shutdown skips queued, waits running"
     (let scheduler = Q.scheduler_new () in
      let key = Q.Global "test" in
      Q.enqueue scheduler key { Q.id = 1; access = Q.Exclusive; gate = Some 9 };
      Q.enqueue scheduler key { Q.id = 2; access = Q.Exclusive; gate = Some 9 };
      Q.close_gate scheduler 9;
      Q.discard_closed scheduler;
      Q.skipped_ids scheduler = [ 2 ]
      && Q.pending_ids scheduler key = []
      && Q.running_ids scheduler key = [ 1 ]
      && Q.shutdown_waits scheduler 9
      && (Q.finish scheduler key 1;
          not (Q.shutdown_waits scheduler 9)
          && Q.started_ids scheduler = [ 1 ]));
   check "serialization queue startup config reads exclude writes"
     (let scheduler = Q.scheduler_new () in
      let enqueue_method id method_ =
        match Q.config_scope_of_method method_ with
        | Some scope ->
            let key, access =
              Q.key_and_access_of_scope ~connection_id:0 scope
            in
            Q.enqueue scheduler key { Q.id; access; gate = Some 1 };
            key
        | None -> Q.Global "none"
      in
      Q.enqueue scheduler (Q.Global "config")
        { Q.id = 0; access = Q.Exclusive; gate = Some 1 };
      let key = enqueue_method 1 "hooks/list" in
      ignore (enqueue_method 2 "configRequirements/read");
      ignore (enqueue_method 3 "config/batchWrite");
      key = Q.Global "config"
      && Q.running_ids scheduler key = [ 0 ]
      && (Q.finish scheduler key 0;
          Q.running_ids scheduler key = [ 1; 2 ]
          && Q.pending_ids scheduler key = [ 3 ])
      && (Q.finish scheduler key 1;
          Q.running_ids scheduler key = [ 2 ]
          && Q.pending_ids scheduler key = [ 3 ])
      && (Q.finish scheduler key 2;
          Q.running_ids scheduler key = [ 3 ]));
   check "fuzzy sorts by score then path, keeps indices"
     (let bonus = 65536 in
      let result path score indices =
        {
          F.root = "/root";
          path;
          match_type = F.File;
          file_name = F.file_name_of_path path;
          score;
          indices;
        }
      in
      let sorted =
        F.one_shot_results ~roots:[ "/root" ]
          [
            result "abcde" (bonus + 71) [ 0; 1; 4 ];
            result "abexy" (bonus + 84) [ 0; 1; 2 ];
            result "sub/abce" (bonus + 72) [ 2; 3; 5 ];
          ]
      in
      List.map (fun r -> (r.F.path, r.F.indices)) sorted
      = [
          ("abexy", [ 0; 1; 2 ]);
          ("sub/abce", [ 2; 3; 5 ]);
          ("abcde", [ 0; 1; 4 ]);
        ]
      && F.one_shot_results ~roots:[] sorted = []
      && F.match_limit = 50 && F.worker_threads ~cores:64 = 12
      && F.worker_threads ~cores:0 = 1);
   check "fuzzy case-insensitive grapheme indices"
     (F.match_indices ~query:"ALP" ~path:"alpha.txt" = Some [ 0; 1; 2 ]
     && F.match_indices ~query:"alp" ~path:"\240\159\145\169\226\128\141\240\159\146\187alpha.txt"
        = Some [ 1; 2; 3 ]
     && F.match_indices ~query:"zzzz" ~path:"alpha.txt" = None);
   check "fuzzy session streams, completes, re-arms on edit"
     (let registry = F.registry_new () in
      let session =
        F.start_session registry ~session_id:"session-1" ~roots:[ "/root" ]
      in
      F.update_query registry ~session_id:"session-1" ~query:"alp" = Ok ()
      && (match
            F.on_snapshot session ~snapshot_query:"alp"
              ~matches:
                [
                  {
                    F.root = "/root";
                    path = "alpha.txt";
                    match_type = F.File;
                    file_name = "alpha.txt";
                    score = 10;
                    indices = [ 0; 1; 2 ];
                  };
                ]
          with
          | Some update ->
              update.F.query = "alp" && List.length update.F.files = 1
          | None -> false)
      && F.on_snapshot session ~snapshot_query:"stale" ~matches:[] = None
      && F.on_complete session = Some "session-1"
      && F.on_snapshot session ~snapshot_query:"alp" ~matches:[] = None
      && F.update_query registry ~session_id:"session-1" ~query:"alpha"
         = Ok ()
      && F.on_snapshot session ~snapshot_query:"alpha" ~matches:[] <> None);
   check "fuzzy cleared query blank, stop silences, sessions independent"
     (let registry = F.registry_new () in
      let a = F.start_session registry ~session_id:"a" ~roots:[ "/a" ] in
      let b = F.start_session registry ~session_id:"b" ~roots:[ "/b" ] in
      ignore (F.update_query registry ~session_id:"a" ~query:"alp");
      ignore (F.update_query registry ~session_id:"a" ~query:"");
      (match F.on_snapshot a ~snapshot_query:"" ~matches:[] with
       | Some update -> update.F.query = "" && update.F.files = []
       | None -> false)
      && b.F.latest_query = "" && b.F.roots = [ "/b" ]
      && (ignore (F.update_query registry ~session_id:"b" ~query:"bet");
          F.stop_session registry ~session_id:"b";
          F.on_snapshot b ~snapshot_query:"bet" ~matches:[] = None
          && F.on_complete b = None
          && (match F.update_query registry ~session_id:"b" ~query:"bet" with
              | Error _ -> true
              | Ok () -> false))));

  (* deepening round 23: elicitation router, binding/catalog
     identity, effective/trusted/daemon settings *)
  (let module E =
     Codex_appserver.Codex_appserver_mcp_elicitation_router_semantics
   in
   let module B =
     Codex_appserver.Codex_appserver_mcp_binding_catalog_identity_semantics
   in
   let module T =
     Codex_appserver
     .Codex_appserver_mcp_effective_trusted_daemon_settings_semantics
   in
   check_eq "deepening23 modules transcribed" "12"
     (string_of_int
        (List.length E.transcribed_modules
        + List.length B.transcribed_modules
        + List.length T.transcribed_modules));
   check "elicitation abandonment ordered exactly once, sibling resolves"
     (let router = E.router_new () in
      let ch1 = E.channel_new () in
      let ch2 = E.channel_new () in
      match
        ( E.start_request router ch1 ~server_name:"server"
            ~environment_id:(Some "first"),
          E.start_request router ch2 ~server_name:"server"
            ~environment_id:(Some "second") )
      with
      | Ok (id1, _), Ok (id2, waiter2) ->
          E.channel_recv ch1
          = Some
              (E.Elicitation_request
                 {
                   server_name = "server";
                   environment_id = Some "first";
                   id = id1;
                 })
          && E.channel_recv ch2
             = Some
                 (E.Elicitation_request
                    {
                      server_name = "server";
                      environment_id = Some "second";
                      id = id2;
                    })
          && (E.drop_waiter router ~server_name:"server" ~id:id1;
              E.channel_recv ch1
              = Some
                  (E.Elicitation_abandoned
                     { server_name = "server"; id = id1 })
              && E.pending_count router = 1
              && E.resolve router ~server_name:"server" ~id:id1
                   E.approved_response
                 |> Result.is_error
              && E.resolve router ~server_name:"server" ~id:id2
                   E.approved_response
                 = Ok ()
              && waiter2.E.outcome = Some (Ok E.approved_response)
              && E.channel_is_empty ch1 && E.channel_is_empty ch2
              && E.pending_count router = 0)
      | _ -> false);
   check "elicitation bounded backpressure across close"
     (let router = E.router_new () in
      let channel = E.channel_new ~capacity:1 () in
      ignore (E.channel_enqueue channel (E.Other "queued"));
      match
        E.start_request router channel ~server_name:"server"
          ~environment_id:None
      with
      | Ok (id, waiter) ->
          E.close_router router = E.Close_done
          && E.pending_count router = 1
          && E.channel_recv_and_pump router channel = Some (E.Other "queued")
          && E.channel_recv channel
             = Some
                 (E.Elicitation_request
                    { server_name = "server"; environment_id = None; id })
          && E.resolve router ~server_name:"server" ~id E.approved_response
             = Ok ()
          && waiter.E.outcome = Some (Ok E.approved_response)
          && E.channel_is_empty channel
      | Error _ -> false);
   check "elicitation closed receiver cleans up without replay"
     (List.for_all
        (fun close_before ->
          let router = E.router_new () in
          let channel = E.channel_new () in
          if close_before then E.channel_close channel;
          let started =
            E.start_request router channel ~server_name:"server"
              ~environment_id:None
          in
          let ok =
            if close_before then
              started = Error E.failed_delivery_error
            else
              match started with
              | Ok (id, _) ->
                  ignore (E.channel_recv channel);
                  E.channel_close channel;
                  E.drop_waiter router ~server_name:"server" ~id;
                  true
              | Error _ -> false
          in
          ok && E.pending_count router = 0 && E.channel_is_empty channel)
        [ true; false ]);
   check "elicitation close joins elected, rejects retained admission"
     (let router = E.router_new () in
      let channel = E.channel_new () in
      match
        E.start_request router channel ~server_name:"server"
          ~environment_id:None
      with
      | Ok (id, waiter) -> (
          ignore (E.channel_recv channel);
          match E.take_responder router ~server_name:"server" ~id with
          | Some (responder, terminal) ->
              E.close_router router = E.Close_pending
              && E.close_router router = E.Close_pending
              && (match
                    E.start_request router channel ~server_name:"server"
                      ~environment_id:None
                  with
                  | Error message ->
                      String.length message > 0
                      && E.channel_is_empty channel
                  | Ok _ -> false)
              && (E.emit_responder_abandonment router responder terminal;
                  E.close_is_pending router
                  && (E.drop_terminal_action router responder terminal;
                      (not (E.close_is_pending router))
                      && Result.is_error
                           (Option.value waiter.E.outcome
                              ~default:(Ok E.approved_response))
                      && E.channel_recv channel
                         = Some
                             (E.Elicitation_abandoned
                                { server_name = "server"; id })
                      && E.close_router router = E.Close_done
                      && E.start_request router channel
                           ~server_name:"server" ~environment_id:None
                         |> Result.is_error
                      && E.channel_is_empty channel))
          | None -> false)
      | Error _ -> false);
   check "elicitation close invalidates published responder first"
     (let router = E.router_new () in
      let channel = E.channel_new () in
      match
        E.start_request router channel ~server_name:"server"
          ~environment_id:None
      with
      | Ok (id, waiter) ->
          ignore (E.channel_recv channel);
          E.close_router router = E.Close_done
          && Result.is_error
               (Option.value waiter.E.outcome
                  ~default:(Ok E.approved_response))
          && E.channel_recv channel
             = Some (E.Elicitation_abandoned { server_name = "server"; id })
          && E.channel_is_empty channel
      | Error _ -> false);
   check "elicitation failed delivery abandons once"
     (let router = E.router_new () in
      let channel = E.channel_new () in
      ignore
        (E.insert_published router channel ~server_name:"server"
           ~id:"published-token" ~waiter_alive:false);
      E.resolve router ~server_name:"server" ~id:"published-token"
        E.approved_response
      |> Result.is_error
      && E.close_router router = E.Close_done
      && E.channel_recv channel
         = Some
             (E.Elicitation_abandoned
                { server_name = "server"; id = "published-token" })
      && E.channel_is_empty channel);
   check "elicitation prompts without automatic decision"
     (let kinds =
        [
          E.Form; E.Form; E.Form; E.Form_user_input; E.Form_user_input;
          E.Form_user_input; E.Url; E.Strict_marker;
        ]
      in
      let response =
        {
          E.action = E.Accept;
          content = Some (J.Object [ ("answer", J.String "continue") ]);
          meta = None;
        }
      in
      List.for_all
        (fun has_reviewer ->
          let prompted, reviewer_calls, responses =
            E.prompt_sequence ~has_reviewer kinds response
          in
          prompted = 7
          && reviewer_calls = (if has_reviewer then 8 else 0)
          && List.length responses = 8
          && List.nth responses 7 = E.strict_auto_review_decline)
        [ false; true ]);
   check "elicitation closed channel immediate cleanup"
     (let router = E.router_new () in
      let channel = E.channel_new () in
      E.channel_close channel;
      E.start_request router channel ~server_name:"independent-mcp"
        ~environment_id:None
      = Error "failed to deliver MCP elicitation request"
      && E.pending_count router = 0 && E.active_elicitations router = 0);
   check "elicitation reused senders follow latest authority"
     (let table =
        {
          E.servers =
            [
              ( "attached",
                {
                  E.enabled = true;
                  hosted_apps = false;
                  auth_present = true;
                  attached_permission = E.Read_only;
                } );
              ( "codex_apps",
                {
                  E.enabled = true;
                  hosted_apps = true;
                  auth_present = true;
                  attached_permission = E.Read_only;
                } );
            ];
          thread_permission = E.Disabled;
        }
      in
      let with_attached enabled attached_permission auth_present =
        E.authority_update table
          [
            ( "attached",
              {
                E.enabled;
                hosted_apps = false;
                auth_present = true;
                attached_permission;
              } );
            ( "codex_apps",
              {
                E.enabled = true;
                hosted_apps = true;
                auth_present;
                attached_permission;
              } );
          ]
      in
      E.sender_action table ~server_name:"attached" = E.Decline
      && E.sender_action table ~server_name:"codex_apps" = E.Accept
      && (with_attached true E.Disabled true;
          E.sender_action table ~server_name:"attached" = E.Accept)
      && (with_attached false E.Disabled true;
          E.sender_action table ~server_name:"attached" = E.Decline)
      && (with_attached true E.Disabled false;
          E.sender_action table ~server_name:"codex_apps" = E.Decline));
   check "user verification requires app, cancels unavailable"
     (let prompt_gate =
        {
          E.hosted_apps_source = true;
          has_event_receiver = true;
          host_activated = true;
        }
      in
      E.user_verification_decision prompt_gate
      = E.Prompt_user_verification
      && List.for_all
           (fun gate ->
             E.user_verification_decision gate
             = E.Cancel_unavailable E.user_verification_unavailable)
           [
             { prompt_gate with has_event_receiver = false };
             { prompt_gate with host_activated = false };
             (* attached source, even under the plugin service name *)
             { prompt_gate with hosted_apps_source = false };
           ]
      && E.user_verification_unavailable.E.action = E.Cancel
      && E.user_verification_unavailable.E.content = None);
   check "user verification proof resolves once, cancel drops pending"
     (let router = E.router_new () in
      let channel = E.channel_new ~capacity:1 () in
      match
        E.start_request router channel ~server_name:"codex_apps"
          ~environment_id:None
      with
      | Ok (id, waiter) ->
          ignore (E.channel_recv channel);
          E.active_elicitations router = 1
          && E.resolve router ~server_name:"codex_apps" ~id
               E.approved_response
             = Ok ()
          && waiter.E.outcome = Some (Ok E.approved_response)
          && E.resolve router ~server_name:"codex_apps" ~id
               E.approved_response
             |> Result.is_error
          && (match
                E.start_request router channel ~server_name:"codex_apps"
                  ~environment_id:None
              with
              | Ok (id2, _) ->
                  ignore (E.channel_recv channel);
                  E.active_elicitations router = 1
                  && (E.abort_waiter router ~server_name:"codex_apps" ~id:id2;
                      E.pending_count router = 0
                      && E.active_elicitations router = 0)
              | Error _ -> false)
      | Error _ -> false);
   check "binding prepared call keeps captured authority after refresh"
     (let clock = B.catalog_clock_new 1 in
      let old_connections = { B.refs = 1; client_shutdown = false } in
      let old_step =
        {
          B.generation = 1;
          client_id = 1;
          description = "old catalog";
          origin = Some "https://old.example";
          environment_id = "old-environment";
          pollutes_memory = true;
          approval = B.Prompt;
          plugin_id = Some "old-plugin";
          selected_plugin = true;
          supports_sandbox_state_meta = true;
          permission_source =
            B.Environment
              {
                cwd = "old/executor";
                user_home_dir = Some "old/home";
                temporary_directories = Some [ "old/tmp" ];
              };
          approval_policy = "never";
          permission_profile = "read_only";
          approvals_reviewer = "user";
          environment_use_mxc = Some false;
          connections = old_connections;
        }
      in
      let old_call = B.prepare_call clock old_step in
      let new_step =
        {
          old_step with
          B.generation = 2;
          client_id = 2;
          description = "new catalog";
          environment_id = "new-environment";
          approval = B.Approve;
          permission_source = B.Thread { host_cwd = "new" };
          approval_policy = "on_request";
          approvals_reviewer = "auto_review";
          environment_use_mxc = Some true;
          connections = { B.refs = 1; client_shutdown = false };
        }
      in
      let new_call = B.prepare_call clock new_step in
      old_call.B.captured.B.description = "old catalog"
      && old_call.B.captured.B.origin = Some "https://old.example"
      && old_call.B.captured.B.environment_id = "old-environment"
      && old_call.B.captured.B.pollutes_memory
      && old_call.B.captured.B.approval = B.Prompt
      && old_call.B.captured.B.plugin_id = Some "old-plugin"
      && old_call.B.captured.B.selected_plugin
      && old_call.B.captured.B.supports_sandbox_state_meta
      && new_call.B.captured.B.description = "new catalog"
      && new_call.B.captured.B.approval = B.Approve
      && old_call.B.captured.B.client_id
         <> new_call.B.captured.B.client_id
      && (B.drop_step old_step;
          B.connections_alive old_connections
          && (B.drop_call old_call;
              not (B.connections_alive old_connections))));
   check "binding no reroute after captured close, stale rejected"
     (let clock = B.catalog_clock_new 1 in
      let connections = { B.refs = 1; client_shutdown = false } in
      let step =
        {
          B.generation = 1;
          client_id = 1;
          description = "old catalog";
          origin = None;
          environment_id = "old-environment";
          pollutes_memory = false;
          approval = B.Prompt;
          plugin_id = None;
          selected_plugin = false;
          supports_sandbox_state_meta = true;
          permission_source = B.Thread { host_cwd = "old" };
          approval_policy = "never";
          permission_profile = "read_only";
          approvals_reviewer = "user";
          environment_use_mxc = None;
          connections;
        }
      in
      let call = B.prepare_call clock step in
      connections.B.client_shutdown <- true;
      (match B.call call with
       | Error message -> message = B.client_shutdown_error
       | Ok () -> false)
      && (connections.B.client_shutdown <- false;
          B.refresh_catalog clock = B.Refresh_done
          && (match B.call call with
              | Error message -> message = B.catalog_changed_error
              | Ok () -> false)
          && (let prepared_ran = ref false in
              let admission_ran = ref false in
              B.call_with_admission call
                ~preparation:(fun () -> prepared_ran := true)
                ~admission:(fun () -> admission_ran := true)
              |> Result.is_error
              && not !prepared_ran && not !admission_ran)));
   check "binding preparation holds catalog authority"
     (let clock = B.catalog_clock_new 1 in
      let step =
        {
          B.generation = 1;
          client_id = 1;
          description = "old catalog";
          origin = None;
          environment_id = "old-environment";
          pollutes_memory = false;
          approval = B.Prompt;
          plugin_id = None;
          selected_plugin = false;
          supports_sandbox_state_meta = true;
          permission_source = B.Thread { host_cwd = "old" };
          approval_policy = "never";
          permission_profile = "read_only";
          approvals_reviewer = "user";
          environment_use_mxc = None;
          connections = { B.refs = 1; client_shutdown = false };
        }
      in
      let call = B.prepare_call clock step in
      match B.begin_preparation call with
      | Ok preparation ->
          B.refresh_catalog clock = B.Refresh_pending
          && not clock.B.validation_reached
          && (B.finish_preparation preparation;
              B.refresh_catalog clock = B.Refresh_done
              && clock.B.validation_reached && clock.B.generation = 2)
      | Error _ -> false);
   check "binding sandbox executable eligibility and metadata"
     (let probe =
        {
          B.transport = B.Stdio;
          server_environment_id = "local";
          runtime_environment_id = "local";
          executable = Some "/opt/codex";
          executable_is_absolute = true;
          executable_is_utf8 = true;
          probe_has_sandbox_state_json = true;
        }
      in
      B.sandbox_codex_executable probe = Some "/opt/codex"
      && List.for_all
           (fun variant -> B.sandbox_codex_executable variant = None)
           [
             { probe with probe_has_sandbox_state_json = false };
             { probe with executable = None };
             { probe with executable_is_utf8 = false };
             { probe with executable = Some "codex";
                           executable_is_absolute = false };
             { probe with server_environment_id = "remote";
                           runtime_environment_id = "remote" };
             { probe with runtime_environment_id = "remote" };
             { probe with transport = B.Streamable_http };
           ]
      && (let state = J.Object [ ("profile", J.String "default") ] in
          let metadata =
            Some
              (J.Object
                 [
                   ("unrelated", J.String "retained");
                   ("codex/sandbox-state", J.Object [ ("stale", J.Bool true) ]);
                   ( "codex/sandbox-state-meta",
                     J.Object [ ("different", J.Bool true) ] );
                   ( "codex/sandbox-launcher",
                     J.Object
                       [ ("codexExecutable", J.String "must-not-survive") ] );
                 ])
          in
          B.augment_sandbox_metadata metadata ~state ~executable:None
          = Some
              (J.Object
                 [
                   ("unrelated", J.String "retained");
                   ("codex/sandbox-state", state);
                   ("codex/sandbox-state-meta", state);
                 ])
          && B.augment_sandbox_metadata metadata ~state
               ~executable:(Some "/opt/codex")
             = Some
                 (J.Object
                    [
                      ("unrelated", J.String "retained");
                      ("codex/sandbox-state", state);
                      ("codex/sandbox-state-meta", state);
                      ( "codex/sandbox-launcher",
                        J.Object
                          [ ("codexExecutable", J.String "/opt/codex") ] );
                    ])));
   check "catalog executor policy and host root survive rebuild"
     (let executor =
        B.build
          [
            B.make_registration ~name:"docs" ~source:B.Executor_config
              ~url:"https://executor.example/mcp" ();
          ]
      in
      let host =
        B.build
          [
            B.make_registration ~name:"docs" ~source:B.Config
              ~url:"https://executor.example/mcp" ();
          ]
      in
      List.for_all
        (fun catalog ->
          match B.server catalog "docs" with
          | Some registration ->
              registration.B.credential_policy = B.Executor_only
              && not (B.has_same_servers catalog host)
          | None -> false)
        [
          B.rebuild executor;
          B.with_materialized_servers executor
            (B.configured_servers executor);
        ]
      && (match B.server host "docs" with
          | Some registration ->
              registration.B.credential_policy = B.Host_fallback_allowed
          | None -> false)
      && (let catalog_for_root root =
            B.build
              [
                B.make_registration ~name:"docs"
                  ~source:
                    (B.Plugin
                       { plugin_id = "plugin@test"; host_root = Some root })
                  ~url:"https://plugin.example/mcp" ();
              ]
          in
          let original = catalog_for_root "file:///plugins/original" in
          let replacement = catalog_for_root "file:///plugins/replacement" in
          (match B.server original "docs" with
           | Some registration ->
               B.plugin_host_root registration
               = Some "file:///plugins/original"
           | None -> false)
          && not (B.has_same_servers original replacement)));
   check "catalog EMA survives rebuild, rebinds, denied without policy"
     (let idp = "https://idp.example" in
      let enabled_empty = B.build ~ema_idp:idp [] in
      let original =
        B.build ~ema_idp:idp
          [
            B.make_registration ~name:"enterprise" ~source:B.Config
              ~url:"https://resource.example/mcp" ~auth:B.Ema_auth ();
          ]
      in
      let materialized =
        B.with_materialized_servers original
          [ ("enterprise", ("https://resource.example/revised", true)) ]
      in
      (not (B.has_same_servers enabled_empty (B.build [])))
      && B.has_same_servers original (B.rebuild original)
      && (match B.server materialized "enterprise" with
          | Some registration ->
              registration.B.enabled
              && registration.B.ema_idp = Some idp
              && registration.B.ema_server_url
                 = Some "https://resource.example/revised"
              && (let denied = B.reregister_without_ema registration in
                  (not denied.B.enabled) && denied.B.ema_idp = None)
          | None -> false));
   check "catalog rejected and retired plugin EMA do not veto"
     (let rejected =
        B.build
          [
            B.make_registration ~name:"codex_apps"
              ~source:
                (B.Plugin { plugin_id = "plugin@test"; host_root = None })
              ~url:"https://plugin.example/mcp" ~auth:B.Ema_auth ();
          ]
      in
      let expected_apps =
        B.make_registration ~name:"codex_apps" ~source:B.Hosted_apps
          ~url:"https://chatgpt.com/mcp" ()
      in
      List.for_all
        (fun catalog ->
          (match B.server catalog "codex_apps" with
           | Some registration -> not registration.B.enabled
           | None -> false)
          && B.server (B.register_later catalog expected_apps) "codex_apps"
             = Some expected_apps)
        [
          rejected;
          B.with_materialized_servers rejected
            (B.configured_servers rejected);
        ]
      && (let retired =
            B.build
              [
                B.make_registration ~name:"docs"
                  ~source:
                    (B.Plugin
                       { plugin_id = "plugin@test"; host_root = None })
                  ~url:"https://plugin.example/mcp" ~auth:B.Ema_auth
                  ~enabled:false ();
              ]
          in
          let expected =
            B.make_registration ~name:"docs"
              ~source:
                (B.Extension { contributor = "hosted"; contribution_order = 0 })
              ~url:"https://extension.example/mcp" ()
          in
          (match B.server retired "docs" with
           | Some registration -> not registration.B.enabled
           | None -> false)
          && B.server (B.register_later retired expected) "docs"
             = Some expected));
   check "catalog extension protocol mode follows winner"
     (let loser =
        B.make_registration ~name:"apps"
          ~source:(B.Extension { contributor = "loser"; contribution_order = 0 })
          ~url:"https://apps.example/mcp" ~protocol_mode:B.V20260728 ()
      in
      let winner_plain =
        B.make_registration ~name:"apps"
          ~source:
            (B.Extension { contributor = "winner"; contribution_order = 1 })
          ~url:"https://apps.example/mcp" ()
      in
      let winner_legacy =
        { winner_plain with B.protocol_mode = Some B.Legacy }
      in
      let without_override = B.build [ loser; winner_plain ] in
      let with_override = B.build [ winner_legacy ] in
      (match B.extension_winner [ loser; winner_plain ] with
       | Some registration -> registration.B.protocol_mode = None
       | None -> false)
      && not (B.has_same_servers without_override with_override)
      && (match
            B.server
              (B.with_materialized_servers with_override
                 [ ("apps", ("https://refreshed.example/mcp", true)) ])
              "apps"
          with
          | Some registration ->
              registration.B.url = "https://refreshed.example/mcp"
              && registration.B.protocol_mode = Some B.Legacy
              && registration.B.credential_policy
                 = B.Host_fallback_allowed
          | None -> false));
   check "apps headers originator and product sku"
     (T.apps_server_headers ~product_sku:None
        ~originator:(Some "thread_originator")
      = ( [
            ("X-OpenAI-Product-Sku", "codex");
            ("originator", "thread_originator");
          ],
          None )
      && T.apps_server_headers ~product_sku:None ~originator:None
         = ([ ("X-OpenAI-Product-Sku", "codex") ], None)
      && T.apps_server_headers ~product_sku:(Some "tpp") ~originator:None
         = ([ ("X-OpenAI-Product-Sku", "tpp") ], None)
      && T.apps_server_headers ~product_sku:(Some "tpp")
           ~originator:(Some "thread_originator")
         = ( [
               ("X-OpenAI-Product-Sku", "tpp");
               ("originator", "thread_originator");
             ],
             None ));
   check "effective servers preserve policy/runtime, apps auth-gated"
     (let server name environment policy =
        {
          T.key_environment = environment;
          name;
          url = "https://" ^ name ^ ".example/mcp";
          enabled = true;
          credential_policy = policy;
          ema_eligible = false;
          oauth_idp = None;
        }
      in
      let servers =
        [
          server "executor" (Some "remote") T.Executor_only;
          server "host" None T.Host_fallback_allowed;
          server "sample" None T.Host_fallback_allowed;
          server "docs" None T.Host_fallback_allowed;
          server T.codex_apps_server_name None T.Host_fallback_allowed;
        ]
      in
      let effective = T.effective_servers ~auth_present:true servers in
      List.length effective = 5
      && (List.nth effective 0).T.credential_policy = T.Executor_only
      && (List.nth effective 1).T.credential_policy
         = T.Host_fallback_allowed
      && List.map (fun s -> s.T.name) effective
         = [ "executor"; "host"; "sample"; "docs"; "codex_apps" ]
      && T.effective_servers ~auth_present:false
           [ server T.codex_apps_server_name (Some "remote")
               T.Host_fallback_allowed ]
         = []);
   check "EMA catalog eligibility and auth statuses"
     (let entries =
        [ ("configured", true); ("installed", false); ("selected", false) ]
      in
      List.for_all
        (fun (xaa_enabled, denied) ->
          T.ema_effective ~xaa_enabled ~denied ~idp:"idp" entries
          = List.map
              (fun (name, configured) ->
                let eligible = configured && xaa_enabled in
                ( name,
                  eligible && not denied,
                  if eligible then Some "idp" else None ))
              entries)
        [ (true, false); (true, true); (false, false) ]
      && T.ema_auth_statuses [ "first"; "second" ]
         = [ ("first", T.Bearer_token); ("second", T.Bearer_token) ]);
   check "tool plugin context collects, selected does not join local"
     (let summaries =
        [
          {
            T.config_name = "alpha@test";
            display_name = "alpha-plugin";
            app_connector_ids = [ "connector_example" ];
            mcp_server_names = [ "alpha" ];
          };
          {
            T.config_name = "beta@test";
            display_name = "beta-plugin";
            app_connector_ids = [ "connector_example"; "connector_gmail" ];
            mcp_server_names = [ "beta" ];
          };
        ]
      in
      let context =
        T.tool_plugin_context ~summaries
          ~catalog_servers:
            [
              {
                T.key = "default/alpha";
                server_name = "alpha";
                plugin_id = "alpha@test";
                display_name = "alpha-plugin";
                selected = false;
              };
            ]
      in
      context.T.display_names_by_connector
      = [
          ("connector_example", [ "alpha-plugin"; "beta-plugin" ]);
          ("connector_gmail", [ "beta-plugin" ]);
        ]
      && context.T.display_names_by_server
         = [ ("default/alpha", [ "alpha-plugin" ]) ]
      && T.plugin_id_for_server context "default/alpha" = Some "alpha@test"
      && T.plugin_id_for_server context "beta" = None
      && context.T.selected_plugin_server_keys = []
      && (let selected =
            T.tool_plugin_context
              ~summaries:
                [
                  {
                    T.config_name = "shared-plugin-id";
                    display_name = "Local GitHub";
                    app_connector_ids = [];
                    mcp_server_names = [ "github" ];
                  };
                ]
              ~catalog_servers:
                [
                  {
                    T.key = "default/github";
                    server_name = "github";
                    plugin_id = "shared-plugin-id";
                    display_name = "Executor GitHub";
                    selected = true;
                  };
                ]
          in
          selected.T.display_names_by_connector = []
          && selected.T.display_names_by_server
             = [ ("default/github", [ "Executor GitHub" ]) ]
          && selected.T.selected_plugin_server_keys = [ "default/github" ]));
   check "trusted access delivers account-bound grants from snapshot"
     (let identity = T.chatgpt_identity "account_id" in
      let request =
        T.build_verified_request ~base_url:"https://chatgpt.com/" identity
      in
      request.T.method_ = "GET"
      && request.T.url
         = "https://chatgpt.com/backend-api/accounts/verified_access"
      && request.T.account_header = Some "account_id"
      && request.T.timeout_ms = 2500
      && request.T.redirect_policy = "stop"
      && request.T.request_id = "trusted-access-status"
      && request.T.stream_response
      && (let sent, meta =
            T.add_verified_context ~initial:identity
              ~selected_at_send:(Some identity)
              ~selected_after:(Some identity)
              ~response:
                {
                  T.status = "granted";
                  grants =
                    [ ("tac2", "individual"); ("government", "organization") ];
                }
              ~caller_meta:[ ("threadId", J.String "thread-1") ]
          in
          sent
          && List.assoc_opt "threadId" meta = Some (J.String "thread-1")
          && (match List.assoc_opt "openai/entitlementContext" meta with
              | Some entitlement ->
                  J.to_string entitlement
                  = {|{"status":"granted","grants":[{"level":"tac2","source":"user"},{"level":"government","source":"current_account"}]}|}
              | None -> false)));
   check "trusted access rejects identity changes and unsupported initial"
     (let account_a = T.chatgpt_identity "account-a" in
      let account_b = T.chatgpt_identity "account-b" in
      let fedramp = { account_a with T.fedramp = true } in
      let workspace = { account_a with T.workspace = true } in
      let header_auth =
        {
          T.mode = "header";
          account_id = Some "account-a";
          fedramp = false;
          workspace = false;
        }
      in
      let response = { T.status = "granted"; grants = [ ("tac1", "individual") ] } in
      let outcome initial selected_at_send selected_after =
        T.add_verified_context ~initial ~selected_at_send ~selected_after
          ~response ~caller_meta:[]
      in
      let unknown meta =
        match List.assoc_opt "openai/entitlementContext" meta with
        | Some entitlement ->
            J.to_string entitlement = {|{"status":"unknown","grants":[]}|}
        | None -> false
      in
      List.for_all
        (fun (initial, selected) ->
          let sent, meta = outcome initial (Some selected) (Some selected) in
          (not sent) && unknown meta)
        [
          (account_a, account_b);
          (account_a, fedramp);
          (fedramp, account_a);
          (header_auth, account_a);
        ]
      && List.for_all
           (fun selected_after ->
             let sent, meta =
               outcome account_a (Some account_a) selected_after
             in
             sent && unknown meta)
           [
             Some account_b; None; Some workspace; Some header_auth;
             Some fedramp;
           ]
      && (let sent, meta =
            outcome workspace (Some workspace) (Some account_a)
          in
          sent && unknown meta)
      && (let sent, meta =
            outcome fedramp (Some fedramp) (Some account_a)
          in
          sent && unknown meta));
   check "trusted access headers use checked snapshot"
     (let identity = T.chatgpt_identity "account-a" in
      let request =
        T.build_verified_request ~base_url:"https://chatgpt.com" identity
      in
      request.T.account_header = Some "account-a"
      && List.mem "chatgpt-account-id" request.T.header_names
      && not (List.mem "x-openai-fedramp" request.T.header_names)
      && List.mem "x-openai-fedramp"
           (T.build_verified_request ~base_url:"https://chatgpt.com"
              { identity with T.fedramp = true })
             .T.header_names);
   check "daemon settings save preserves updater and future keys"
     (let legacy = J.Object [ ("remoteControlEnabled", J.Bool true) ] in
      T.load_settings (Some legacy)
      = Ok { T.default_settings with remote_control_enabled = true }
      && (let stored =
            J.Object
              [
                ("remoteControlEnabled", J.Bool true);
                ("shutdownGraceSeconds", J.int 25);
                ( "updater",
                  J.Object
                    [
                      ("autoUpdateEnabled", J.Bool false);
                      ("updateIntervalMinutes", J.int 17);
                    ] );
                ( "featureOverrides",
                  J.Object
                    [
                      ("api_key_model_discovery", J.Bool true);
                      ("code_mode_host", J.Bool false);
                    ] );
                ("futureSetting", J.int 42);
              ]
          in
          match T.load_settings (Some stored) with
          | Ok loaded ->
              T.save_settings (Some stored)
                { loaded with T.remote_control_enabled = false }
              = J.Object
                  [
                    ("remoteControlEnabled", J.Bool false);
                    ("shutdownGraceSeconds", J.int 25);
                    ( "updater",
                      J.Object
                        [
                          ("autoUpdateEnabled", J.Bool false);
                          ("updateIntervalMinutes", J.int 17);
                        ] );
                    ( "featureOverrides",
                      J.Object
                        [
                          ("api_key_model_discovery", J.Bool true);
                          ("code_mode_host", J.Bool false);
                        ] );
                    ("futureSetting", J.int 42);
                  ]
          | Error _ -> false));
   check "daemon shutdown grace and update interval validation"
     (T.load_settings None = Ok T.default_settings
      && (T.load_for_stop None).T.shutdown_grace_seconds = 60
      && List.for_all
           (fun seconds ->
             let json =
               J.Object [ ("shutdownGraceSeconds", J.int seconds) ]
             in
             let expected =
               if seconds <= T.max_shutdown_grace_seconds then Some seconds
               else None
             in
             (match T.load_settings (Some json) with
              | Ok settings -> Some settings.T.shutdown_grace_seconds
              | Error _ -> None)
             = expected
             && (T.load_for_stop (Some json)).T.shutdown_grace_seconds
                = Option.value expected ~default:60)
           [ 0; T.max_shutdown_grace_seconds; T.max_shutdown_grace_seconds + 1 ]
      && (let invalid =
            J.Object [ ("shutdownGraceSeconds", J.String "unlimited") ]
          in
          Result.is_error (T.load_settings (Some invalid))
          && (T.load_for_stop (Some invalid)).T.shutdown_grace_seconds = 60)
      && (let long_interval =
            J.Object
              [
                ( "updater",
                  J.Object
                    [ ("updateIntervalMinutes", J.Number "4294967295") ] );
              ]
          in
          (* u32::MAX exceeds OCaml int on 32-bit; value is carried
             as a positive interval on this 64-bit host *)
          match T.load_settings (Some long_interval) with
          | Ok settings -> settings.T.update_interval_minutes = 4294967295
          | Error _ -> false)
      && Result.is_error
           (T.load_settings
              (Some
                 (J.Object
                    [
                      ( "updater",
                        J.Object [ ("updateIntervalMinutes", J.int 0) ] );
                    ]))));
   check "daemon telemetry distinguishes presence from defaults"
     (List.for_all
        (fun (json, presence) ->
          List.map snd (T.telemetry_tags (Some json))
          = [ "enabled"; presence; presence; presence ])
        [
          (J.Object [], "default");
          ( J.Object
              [
                ( "updater",
                  J.Object
                    [
                      ("autoUpdateEnabled", J.Bool true);
                      ("updateIntervalMinutes", J.int 60);
                    ] );
                ("shutdownGraceSeconds", J.int 60);
              ],
            "configured" );
        ]));

  (* deepening round 24: config manager service, credential
     provider remapping *)
  (let module G =
     Codex_appserver.Codex_appserver_config_manager_service_semantics
   in
   let module C =
     Codex_appserver.Codex_appserver_credential_provider_remapping_semantics
   in
   let obj fields = J.Object fields in
   let str s = J.String s in
   let arr items = J.Array items in
   let strs items = arr (List.map str items) in
   let at config path = G.value_at config path in
   let svc ?user_path ?document ?user_config ?lower_layers ?upper_layers
       ?requirements ?ignore_user_config () =
     G.make_service ~home:"/home/test" ?user_path ?document ?user_config
       ?lower_layers ?upper_layers ?requirements ?ignore_user_config ()
   in
   let write service key_path value =
     G.write_value service ~file_path:None ~key_path ~value
       ~strategy:G.Replace ~expected_version:None
   in
   let write_upsert service key_path value =
     G.write_value service ~file_path:None ~key_path ~value
       ~strategy:G.Upsert ~expected_version:None
   in
   let err_code = function
     | Error e -> (
         match G.S.config_manager_write_error_code e with
         | Some code -> Some (G.S.config_write_error_code_wire code)
         | None -> None)
     | Ok _ -> None
   in
   let err_message = function
     | Error e -> G.S.config_manager_error_message e
     | Ok _ -> ""
   in
   let contains haystack needle = G.contains_substring haystack needle in
   let managed_layer config =
     G.make_layer (G.Legacy_managed_file "/home/test/managed.toml") config
   in
   check_eq "deepening24 modules transcribed" "6"
     (string_of_int (List.length G.transcribed_modules));
   check "config version conflict and default user paths"
     (let service =
        svc ~document:"model = \"user\"" ~user_config:(obj [ ("model", str "user") ]) ()
      in
      err_code
        (G.write_value service ~file_path:None ~key_path:"model"
           ~value:(Some (str "gpt-5.2")) ~strategy:G.Replace
           ~expected_version:(Some "sha256:bogus"))
      = Some "configVersionConflict"
      && service.G.document = "model = \"user\""
      && (let service = svc ~document:"" () in
          Result.is_ok (write service "model" (Some (str "gpt-new")))
          && contains service.G.document "model = \"gpt-new\"")
      && (let service =
            svc ~user_path:"/home/test/work.config.toml" ~document:""
              ~user_config:(obj []) ()
          in
          Result.is_ok (write service "model" (Some (str "gpt-work")))
          && service.G.document = "model = \"gpt-work\"\n"
          && service.G.user_path = "/home/test/work.config.toml"));
   check "config write preserves comments order nested app and mcp paths"
     (let original =
        "# Codex user configuration\nmodel = \"gpt-5.2\"\n\
         approval_policy = \"on-request\"\n\n[notice]\n\
         # Preserve this comment\nhide_full_access_warning = true\n\n\
         [features]\nunified_exec = true\n"
      in
      let service = svc ~document:original () in
      Result.is_ok (write service "features.personality" (Some (J.Bool true)))
      && service.G.document = original ^ "personality = true\n"
      && (let service = svc ~document:"" () in
          Result.is_ok
            (write service "apps"
               (Some
                  (obj
                     [
                       ( "app1",
                         obj
                           [
                             ("enabled", J.Bool false);
                             ("omit_tools_from", strs [ "deferred" ]);
                           ] );
                     ])))
          && Result.is_ok
               (write service "apps.app1.default_tools_approval_mode"
                  (Some (str "prompt")))
          && at service.G.user_config
               [ "apps"; "app1"; "default_tools_approval_mode" ]
             = Some (str "prompt")
          && at service.G.user_config [ "apps"; "app1"; "enabled" ]
             = Some (J.Bool false))
      && (let service =
            svc ~document:"[mcp_servers.docs]\ncommand = \"docs-server\"\n"
              ~user_config:
                (obj
                   [
                     ( "mcp_servers",
                       obj [ ("docs", obj [ ("command", str "docs-server") ]) ] );
                   ])
              ()
          in
          Result.is_ok
            (write service "mcp_servers.docs.default_tools_approval_mode"
               (Some (str "approve")))
          && contains service.G.document
               "default_tools_approval_mode = \"approve\""
          && at (G.read_service service ~include_layers:false).G.config
               [ "mcp_servers"; "docs"; "default_tools_approval_mode" ]
             = Some (str "approve")));
   check "config override reporting equal managed differing and session"
     (let service =
        svc
          ~user_config:(obj [ ("approval_policy", str "on-request") ])
          ~upper_layers:
            [ managed_layer (obj [ ("approval_policy", str "never") ]) ]
          ()
      in
      (match write service "approval_policy" (Some (str "never")) with
       | Ok response ->
           response.G.status = "ok" && response.G.overridden = None
       | Error _ -> false)
      && (let service =
            svc ~user_config:(obj [])
              ~upper_layers:
                [ managed_layer (obj [ ("approval_policy", str "never") ]) ]
              ()
          in
          match write service "approval_policy" (Some (str "on-request")) with
          | Ok response ->
              response.G.status = "okOverridden"
              && (match response.G.overridden with
                  | Some (source, value) ->
                      G.source_name source
                      = "legacyManagedConfigTomlFromFile"
                      && value = str "never"
                  | None -> false)
          | Error _ -> false)
      && (let service =
            svc
              ~user_config:(obj [ ("model", str "user") ])
              ~lower_layers:
                [ G.make_layer (G.System "/etc/codex/config.toml") (obj []) ]
              ~upper_layers:
                [
                  G.make_layer G.Session_flags (obj [ ("model", str "session") ]);
                  managed_layer (obj [ ("model", str "system") ]);
                ]
              ()
          in
          let read = G.read_service service ~include_layers:true in
          at read.G.config [ "model" ] = Some (str "system")
          && (match List.assoc_opt "model" read.G.origins with
              | Some source ->
                  G.source_name source = "legacyManagedConfigTomlFromFile"
              | None -> false)
          && List.map (fun (source, _) -> G.source_name source) read.G.layers
             = [
                 "legacyManagedConfigTomlFromFile";
                 "sessionFlags";
                 "user";
                 "system";
               ]));
   check "clearing fallback structured toggle and managed feature boolean"
     (let service =
        svc ~document:"hide_agent_reasoning = true\n"
          ~user_config:(obj [ ("hide_agent_reasoning", J.Bool true) ])
          ~lower_layers:
            [
              G.make_layer
                (G.Packaged_defaults "/pkg/defaults.toml")
                (obj [ ("hide_agent_reasoning", J.Bool false) ]);
            ]
          ()
      in
      (match write service "hide_agent_reasoning" None with
       | Ok response ->
           response.G.status = "ok" && response.G.overridden = None
           && service.G.document = ""
       | Error _ -> false)
      && (let user =
            obj
              [
                ( "features",
                  obj
                    [
                      ( "network_proxy",
                        obj
                          [
                            ("enabled", J.Bool false);
                            ("credential_broker", J.Bool true);
                          ] );
                    ] );
              ]
          in
          let managed =
            obj
              [
                ( "features",
                  obj
                    [
                      ( "network_proxy",
                        obj [ ("proxy_url", str "http://127.0.0.1:4321") ] );
                    ] );
              ]
          in
          let service =
            svc ~user_config:user ~upper_layers:[ managed_layer managed ] ()
          in
          Result.is_ok (write service "features.network_proxy" None)
          && service.G.user_config = user
          && (match write service "features.network_proxy" (Some (J.Bool true)) with
              | Ok response ->
                  response.G.status = "ok" && response.G.overridden = None
              | Error _ -> false)
          && at service.G.user_config
               [ "features"; "network_proxy"; "credential_broker" ]
             = Some (J.Bool true)
          && (let profile =
                svc ~user_path:"/home/test/work.config.toml"
                  ~user_config:(obj [])
                  ~upper_layers:[ managed_layer managed ] ()
              in
              Result.is_ok (write profile "features.network_proxy" None)
              && at profile.G.user_config [ "features"; "network_proxy" ]
                 = Some (J.Bool false))
          && (let service =
                svc ~user_config:user ~upper_layers:[ managed_layer managed ] ()
              in
              Result.is_ok
                (G.batch_write service ~file_path:None ~expected_version:None
                   [
                     ("features.network_proxy.credential_broker", None, G.Replace);
                     ("features.network_proxy", None, G.Replace);
                   ])
              && at service.G.user_config [ "features"; "network_proxy" ]
                 = None)
          && (let configured =
                obj
                  [
                    ( "features",
                      obj
                        [
                          ( "network_proxy",
                            obj
                              [
                                ("enabled", J.Bool true);
                                ( "credentials",
                                  obj
                                    [
                                      ( "vendor",
                                        obj
                                          [
                                            ("env", strs [ "VENDOR_TOKEN" ]);
                                            ("patterns", strs [ "token_[a-z]{24}" ]);
                                            ( "url_prefixes",
                                              strs [ "https://api.vendor.example" ] );
                                          ] );
                                    ] );
                              ] );
                        ] );
                  ]
              in
              let service =
                svc ~user_config:configured
                  ~upper_layers:[ managed_layer managed ] ()
              in
              Result.is_ok (write service "features.network_proxy" None)
              && at service.G.user_config
                   [ "features"; "network_proxy"; "enabled" ]
                 = Some (J.Bool false)
              && at service.G.user_config
                   [ "features"; "network_proxy"; "credentials" ]
                 <> None))
      && (let user =
            obj
              [
                ( "features",
                  obj
                    [
                      ( "multi_agent_v2",
                        obj
                          [
                            ("enabled", J.Bool true);
                            ("subagent_usage_hint_text", str "keep");
                          ] );
                      ( "network_proxy",
                        obj
                          [
                            ("enabled", J.Bool true);
                            ("credential_broker", J.Bool true);
                          ] );
                      ( "send_message_to_user_async",
                        obj
                          [
                            ("root_agent", J.Bool false);
                            ("subagents", J.Bool true);
                          ] );
                    ] );
              ]
          in
          let managed =
            obj
              [
                ( "features",
                  obj
                    [
                      ("multi_agent_v2", J.Bool false);
                      ("network_proxy", J.Bool false);
                      ("send_message_to_user_async", J.Bool false);
                    ] );
              ]
          in
          List.for_all
            (fun key_path ->
              let service =
                svc ~user_config:user
                  ~upper_layers:[ managed_layer managed ] ()
              in
              let read = G.read_service service ~include_layers:false in
              List.for_all
                (fun path ->
                  match List.assoc_opt path read.G.origins with
                  | Some source ->
                      G.source_name source
                      = "legacyManagedConfigTomlFromFile"
                  | None -> false)
                [
                  "features.multi_agent_v2.enabled";
                  "features.network_proxy";
                  "features.network_proxy.enabled";
                  "features.send_message_to_user_async";
                  "features.send_message_to_user_async.root_agent";
                ]
              &&
              match write_upsert service key_path (Some (J.Bool true)) with
              | Ok response ->
                  response.G.status = "okOverridden"
                  && (match response.G.overridden with
                      | Some (_, value) -> value = J.Bool false
                      | None -> false)
              | Error _ -> false)
            [
              "features.multi_agent_v2.enabled";
              "features.send_message_to_user_async";
            ]));
   check "shell environment formatting case and representation override"
     (let service =
        svc
          ~document:
            "[shell_environment_policy.filters]\n\"aws_*\" = \"exclude\"\n\
             \"keep_*\" = \"include\"\n"
          ~user_config:
            (obj
               [
                 ( "shell_environment_policy",
                   obj
                     [
                       ( "filters",
                         obj
                           [
                             ("aws_*", str "exclude");
                             ("keep_*", str "include");
                           ] );
                     ] );
               ])
          ()
      in
      (match
         write_upsert service "shell_environment_policy.filters.AWS_*" None
       with
       | Ok response ->
           response.G.status = "ok"
           && service.G.document
              = "[shell_environment_policy.filters]\n\"keep_*\" = \"include\"\n"
       | Error _ -> false)
      && (let document =
            "[shell_environment_policy]\ninherit = \"all\"\nexclude = [\n    \
             \"AWS_*\", # keep this comment\n]\nset = { KEEP = \"1\", OTHER = \
             \"2\", GH_HOST = \"github.stale.example\" } # keep this inline \
             table\n"
          in
          let service =
            svc ~document
              ~user_config:
                (obj
                   [
                     ( "shell_environment_policy",
                       obj
                         [
                           ("inherit", str "all");
                           ("exclude", strs [ "AWS_*" ]);
                           ( "set",
                             obj
                               [
                                 ("KEEP", str "1");
                                 ("OTHER", str "2");
                                 ("GH_HOST", str "github.stale.example");
                               ] );
                         ] );
                   ])
              ()
          in
          Result.is_ok
            (write_upsert service "shell_environment_policy.inherit"
               (Some (str "core")))
          && contains service.G.document "inherit = \"core\""
          && contains service.G.document "# keep this comment"
          && contains service.G.document "# keep this inline table"
          && Result.is_ok
               (write_upsert service "shell_environment_policy.set.gh_host"
                  (Some (str "github.trusted.example")))
          && at service.G.user_config
               [ "shell_environment_policy"; "set"; "GH_HOST" ]
             = Some (str "github.stale.example")
          && at service.G.user_config
               [ "shell_environment_policy"; "set"; "gh_host" ]
             = Some (str "github.trusted.example")
          && Result.is_ok
               (write_upsert service "shell_environment_policy.set.gh_host" None)
          && at service.G.user_config
               [ "shell_environment_policy"; "set"; "gh_host" ]
             = None)
      && (let document =
            "[shell_environment_policy]\nset = { KEEP = \"1\", OTHER = \"2\" \
             } # keep this inline table\n\n[shell_environment_policy.filters]\n\
             \"AWS_*\" = \"exclude\" # keep this edited comment\n\"KEEP_*\" = \
             \"include\" # keep this untouched comment\n"
          in
          let service =
            svc ~document
              ~user_config:
                (obj
                   [
                     ( "shell_environment_policy",
                       obj
                         [
                           ( "filters",
                             obj
                               [
                                 ("AWS_*", str "exclude");
                                 ("KEEP_*", str "include");
                               ] );
                         ] );
                   ])
              ()
          in
          match
            write_upsert service "shell_environment_policy.filters.aws_*"
              (Some (str "include"))
          with
          | Ok response ->
              contains service.G.document
                "\"AWS_*\" = \"include\" # keep this edited comment"
              && contains service.G.document "# keep this untouched comment"
              && Result.is_ok
                   (G.write_value service ~file_path:None
                      ~key_path:"shell_environment_policy.filters.AWS_*"
                      ~value:(Some (str "exclude")) ~strategy:G.Upsert
                      ~expected_version:(Some response.G.version))
          | Error _ -> false)
      && (let initial =
            "[shell_environment_policy.filters]\n\"KEEP_*\" = \"include\"\n"
          in
          let service = svc ~document:initial () in
          let result =
            write_upsert service "shell_environment_policy.filters"
              (Some (obj [ ("AWS_*", str "include"); ("aws_*", str "exclude") ]))
          in
          err_code result = Some "configValidationError"
          && contains (err_message result) "duplicate shell environment filter"
          && service.G.document = initial)
      && List.for_all
           (fun (managed, key_path, value, expected) ->
             let user =
               obj
                 [
                   ( "shell_environment_policy",
                     obj
                       [
                         ( "set",
                           obj
                             [
                               ("GH_HOST", str "github.original.example");
                               ("gh_host", str "github.original-lower.example");
                             ] );
                       ] );
                 ]
             in
             let service =
               svc ~user_config:user
                 ~upper_layers:[ managed_layer managed ] ()
             in
             match write_upsert service key_path (Some value) with
             | Ok response -> (
                 match expected with
                 | Some effective ->
                     response.G.status = "okOverridden"
                     && (match response.G.overridden with
                         | Some (_, v) -> v = effective
                         | None -> false)
                 | None ->
                     response.G.status = "ok" && response.G.overridden = None)
             | Error _ -> false)
           [
             ( obj
                 [
                   ( "shell_environment_policy",
                     obj [ ("exclude", strs [ "AWS_*" ]) ] );
                 ],
               "shell_environment_policy.filters.AWS_*",
               str "include",
               Some J.Null );
             ( obj
                 [
                   ( "shell_environment_policy",
                     obj [ ("filters", obj [ ("AWS_*", str "include") ]) ] );
                 ],
               "shell_environment_policy.exclude",
               strs [ "AWS_*" ],
               Some J.Null );
             ( obj
                 [
                   ( "shell_environment_policy",
                     obj
                       [
                         ( "set",
                           obj [ ("GH_HOST", str "github.managed.example") ] );
                       ] );
                 ],
               "shell_environment_policy.set.GH_HOST",
               str "github.user.example",
               Some (str "github.managed.example") );
             ( obj
                 [
                   ( "shell_environment_policy",
                     obj
                       [
                         ( "set",
                           obj [ ("GH_HOST", str "github.managed.example") ] );
                       ] );
                 ],
               "shell_environment_policy.set.gh_host",
               str "github.user.example",
               None );
             ( obj
                 [
                   ( "shell_environment_policy",
                     obj
                       [
                         ( "set",
                           obj [ ("gh_host", str "github.managed.example") ] );
                       ] );
                 ],
               "shell_environment_policy.set.gh_host",
               str "github.user.example",
               Some (str "github.managed.example") );
             ( obj
                 [
                   ( "shell_environment_policy",
                     obj
                       [
                         ( "set",
                           obj [ ("gh_host", str "github.managed.example") ] );
                       ] );
                 ],
               "shell_environment_policy.set.GH_HOST",
               str "github.user.example",
               None );
           ]);
   check "config validation exact otel feature and stale batch gates"
     (let service =
        svc ~document:"model = \"user\""
          ~user_config:(obj [ ("model", str "user") ])
          ~upper_layers:
            [ managed_layer (obj [ ("approval_policy", str "never") ]) ]
          ()
      in
      err_code (write service "approval_policy" (Some (str "bogus")))
      = Some "configValidationError"
      && service.G.document = "model = \"user\""
      && (let service =
            svc ~document:"model = \"user\"\n"
              ~user_config:(obj [ ("model", str "user") ]) ()
          in
          let result =
            write service "model_providers.openai.name"
              (Some (str "OpenAI Override"))
          in
          err_code result = Some "configValidationError"
          && contains (err_message result) "reserved built-in provider IDs"
          && contains (err_message result) "`openai`"
          && service.G.document = "model = \"user\"\n")
      && (let initial =
            "[features.guardianv2]\nenabled = true\nreview_threshold = 0.8\n"
          in
          let service =
            svc ~document:initial
              ~user_config:
                (obj
                   [
                     ( "features",
                       obj
                         [
                           ( "guardianv2",
                             obj
                               [
                                 ("enabled", J.Bool true);
                                 ("review_threshold", J.Number "0.8");
                               ] );
                         ] );
                   ])
              ()
          in
          err_code
            (write service "features.guardianv2.review_threshold"
               (Some (J.Number "2.0")))
          = Some "configValidationError"
          && service.G.document = initial)
      && (let req =
            {
              G.empty_requirements with
              G.feature_requirements = [ ("fast_mode", true) ];
            }
          in
          let service = svc ~document:"" ~requirements:req () in
          let result =
            write service "features.fast_mode" (Some (J.Bool false))
          in
          err_code result = Some "configValidationError"
          && contains (err_message result)
               "invalid value for `features`: `features.fast_mode=false`"
          && service.G.document = "")
      && (let req =
            {
              G.empty_requirements with
              G.feature_requirements =
                [ ("in_app_updates", true); ("unified_exec", true) ];
            }
          in
          let user =
            obj
              [
                ("experimental_use_unified_exec_tool", J.Bool false);
                ("features", obj [ ("in_app_updates", J.Bool false) ]);
              ]
          in
          let service = svc ~user_config:user ~requirements:req () in
          let edit key value = (key, Some value, G.Upsert) in
          Result.is_ok
            (G.batch_write service ~file_path:None ~expected_version:None
               [
                 edit "model" (str "test-model");
                 edit "model_reasoning_effort" (str "high");
                 edit "hide_agent_reasoning" (J.Bool true);
                 edit "desktop.appearanceTheme" (str "dark");
                 edit "desktop.selected-avatar-id" (str "codex");
                 edit "plugins.sample@catalog.enabled" (J.Bool true);
                 edit "projects.\"/tmp/sample\".trust_level" (str "trusted");
                 edit "features" (obj [ ("view_image", J.Bool true) ]);
               ])
          && at service.G.user_config [ "features"; "in_app_updates" ]
             = Some (J.Bool false)
          && at (G.effective_of service) [ "features"; "in_app_updates" ]
             = Some (J.Bool true)
          && at service.G.user_config [ "projects"; "/tmp/sample"; "trust_level" ]
             = Some (str "trusted")
          &&
          let saved = service.G.user_config in
          List.for_all
            (fun forbidden ->
              let result =
                G.batch_write service ~file_path:None ~expected_version:None
                  [ edit "model" (str "rejected"); forbidden ]
              in
              err_code result = Some "configValidationError"
              && service.G.user_config = saved)
            [
              edit "features.in_app_updates" (J.Bool false);
              edit "experimental_use_unified_exec_tool" (J.Bool false);
              edit "features.unified_exec" (J.Bool false);
              ( "features",
                Some (obj [ ("in_app_updates", J.Bool false) ]),
                G.Replace );
              edit "features" (obj [ ("in_app_updates", J.Bool false) ]);
            ])
      && (let req =
            {
              G.empty_requirements with
              G.toml =
                obj
                  [
                    ( "otel",
                      obj
                        [
                          ("tool_result", obj [ ("max_bytes", J.int 1024) ]);
                          ("log_user_prompt", J.Bool false);
                          ("log_agent_responses", J.Bool true);
                          ("log_guardian_assessments", J.Bool false);
                          ("exporter", str "none");
                          ("trace_exporter", str "none");
                          ("metrics_exporter", str "none");
                          ( "span_attributes",
                            obj [ ("service.name", str "managed-service") ] );
                          ( "resource_attributes",
                            obj [ ("deployment.team.name", str "platform") ] );
                          ( "tracestate",
                            obj
                              [
                                ("managed", obj [ ("tenant", str "enterprise") ]);
                                ("empty", obj []);
                              ] );
                        ] );
                  ];
            }
          in
          List.for_all
            (fun (key_path, managed) ->
              let service = svc ~requirements:req () in
              let result = write service key_path (Some (str "user")) in
              err_code result
              = (if managed then Some "configRequirementReadonly" else None))
            [
              ("otel", true);
              ("otel.log_user_prompt", true);
              ("otel.log_agent_responses", true);
              ("otel.log_guardian_assessments", true);
              ("otel.exporter.otlp-http.endpoint", true);
              ("otel.trace_exporter.otlp-grpc.endpoint", true);
              ("otel.metrics_exporter.otlp-http.headers", true);
              ("otel.span_attributes.\"service.name\"", true);
              ("otel.resource_attributes", true);
              ("otel.resource_attributes.\"deployment.team.name\"", true);
              ("otel.resource_attributes.\"deployment.region\"", false);
              ("otel.tracestate.managed.tenant", true);
              ("otel.environment", false);
              ("otel.tool_result.max_bytes", true);
              ("otel.span_attributes.\"service.version\"", false);
              ("otel.tracestate.local.tenant", false);
              ("otel.tracestate.managed.region", false);
              ("otel.tracestate.empty.tenant", false);
            ])
      && (let req =
            {
              G.empty_requirements with
              G.toml = obj [ ("allow_login_shell", J.Bool false) ];
              G.exact_paths = [ [ "allow_login_shell" ] ];
            }
          in
          let service = svc ~requirements:req () in
          Result.is_ok
            (write service "windows.sandbox" (Some (str "elevated")))
          && contains service.G.document "sandbox = \"elevated\""));
   check "otel read projection tool result and omitted unset"
     (let user_otel =
        obj
          [
            ("headers_helper", str "get-otel-headers");
            ("headers_helper_refresh_interval_ms", J.int 60000);
            ("tool_result", obj [ ("max_bytes", J.int 1234) ]);
            ("log_user_prompt", J.Bool true);
            ("environment", str "user");
            ("exporter", str "statsig");
            ( "span_attributes",
              obj
                [
                  ("service.name", str "user-service");
                  ("service.version", str "user-version");
                ] );
            ( "resource_attributes",
              obj
                [
                  ("deployment.team.name", str "user-team");
                  ("deployment.region", str "us");
                ] );
            ( "tracestate",
              obj
                [
                  ( "managed",
                    obj [ ("tenant", str "user-tenant"); ("region", str "us") ] );
                  ("local", obj [ ("tenant", str "preserved") ]);
                  ("empty", obj [ ("tenant", str "also-preserved") ]);
                ] );
          ]
      in
      let req =
        {
          G.empty_requirements with
          G.toml =
            obj
              [
                ( "otel",
                  obj
                    [
                      ("log_user_prompt", J.Bool false);
                      ("exporter", str "none");
                      ( "span_attributes",
                        obj [ ("service.name", str "managed-service") ] );
                      ( "resource_attributes",
                        obj [ ("deployment.team.name", str "platform") ] );
                      ( "tracestate",
                        obj
                          [
                            ("managed", obj [ ("tenant", str "enterprise") ]);
                            ("empty", obj []);
                          ] );
                    ] );
              ];
        }
      in
      let service =
        svc ~user_config:(obj [ ("otel", user_otel) ]) ~requirements:req ()
      in
      let read = G.read_service service ~include_layers:false in
      let otel = at read.G.config [ "otel" ] in
      (match otel with
       | Some otel ->
           at otel [ "log_user_prompt" ] = Some (J.Bool false)
           && at otel [ "exporter" ] = Some (str "none")
           && at otel [ "environment" ] = Some (str "user")
           && at otel [ "tool_result"; "max_bytes" ] = Some (J.int 1234)
           && at otel [ "log_sse_deltas" ] = Some J.Null
           && at otel [ "trace_exporter" ] = Some J.Null
           && at otel [ "span_attributes"; "service.name" ]
              = Some (str "managed-service")
           && at otel [ "span_attributes"; "service.version" ]
              = Some (str "user-version")
           && at otel [ "resource_attributes"; "deployment.team.name" ]
              = Some (str "platform")
           && at otel [ "resource_attributes"; "deployment.region" ]
              = Some (str "us")
           && at otel [ "tracestate"; "managed"; "tenant" ]
              = Some (str "enterprise")
           && at otel [ "tracestate"; "managed"; "region" ] = Some (str "us")
           && at otel [ "tracestate"; "local"; "tenant" ]
              = Some (str "preserved")
           && at otel [ "tracestate"; "empty"; "tenant" ]
              = Some (str "also-preserved")
       | None -> false)
      && List.for_all
           (fun (path, user_owned) ->
             List.mem_assoc path read.G.origins = user_owned)
           [
             ("otel.log_user_prompt", false);
             ("otel.exporter", false);
             ("otel.span_attributes.service.name", false);
             ("otel.resource_attributes.deployment.team.name", false);
             ("otel.resource_attributes.deployment.region", true);
             ("otel.tracestate.managed.tenant", false);
             ("otel.tracestate.managed.region", true);
             ("otel.environment", true);
             ("otel.headers_helper", true);
             ("otel.headers_helper_refresh_interval_ms", true);
             ("otel.tool_result.max_bytes", true);
             ("otel.span_attributes.service.version", true);
             ("otel.tracestate.local.tenant", true);
             ("otel.tracestate.empty.tenant", true);
           ]
      && (let req =
            {
              G.empty_requirements with
              G.toml =
                obj
                  [
                    ( "otel",
                      obj
                        [ ("tool_result", obj [ ("max_bytes", J.int 4096) ]) ] );
                  ];
            }
          in
          let service =
            svc
              ~user_config:
                (obj
                   [
                     ( "otel",
                       obj [ ("tool_result", obj [ ("max_bytes", J.int 1234) ]) ] );
                   ])
              ~requirements:req ()
          in
          let read = G.read_service service ~include_layers:false in
          at read.G.config [ "otel"; "tool_result"; "max_bytes" ]
          = Some (J.int 4096)
          && not (List.mem_assoc "otel.tool_result.max_bytes" read.G.origins))
      && (let service =
            svc
              ~user_config:
                (obj [ ("otel", obj [ ("environment", str "user") ]) ])
              ()
          in
          at (G.read_service service ~include_layers:false).G.config
            [ "otel"; "tool_result" ]
          = Some J.Null));
   check "cloud desktop storage requirements control reads and writes"
     (let original =
        "[desktop]\ndefaultProjectParent = 'user'\n\
         projectlessWorkspaceRoot = 'user'\nlocaleOverride = 'en-US'\n"
      in
      let req =
        {
          G.empty_requirements with
          G.toml =
            obj
              [
                ( "application",
                  obj
                    [
                      ( "storage",
                        obj
                          [
                            ("default_project_parent", str "/home/test/projects");
                            ("projectless_workspace_root", str "/home/test/chats");
                          ] );
                    ] );
              ];
        }
      in
      let service =
        svc ~document:original
          ~user_config:
            (obj
               [
                 ( "desktop",
                   obj
                     [
                       ("defaultProjectParent", str "user");
                       ("projectlessWorkspaceRoot", str "user");
                       ("localeOverride", str "en-US");
                     ] );
               ])
          ~requirements:req ()
      in
      let read = G.read_service service ~include_layers:false in
      at read.G.config [ "desktop"; "defaultProjectParent" ]
      = Some (str "/home/test/projects")
      && at read.G.config [ "desktop"; "projectlessWorkspaceRoot" ]
         = Some (str "/home/test/chats")
      && at read.G.config [ "desktop"; "localeOverride" ]
         = Some (str "en-US")
      && List.for_all
           (fun key ->
             err_code (write service key None)
             = Some "configRequirementReadonly")
           [
             "desktop.defaultProjectParent";
             "desktop.projectlessWorkspaceRoot";
             "desktop";
           ]
      && service.G.document = original
      && Result.is_ok
           (write service "desktop.localeOverride" (Some (str "fr-FR"))));
   check "model provider list defaults builtin fields and cli override"
     (let system =
        obj
          [
            ("model_provider", str "team");
            ( "model_providers",
              obj
                [
                  ( "team",
                    obj
                      [
                        ("name", str "System gateway");
                        ("base_url", str "https://system.example.test/v1");
                        ("env_key", str "SYSTEM_KEY");
                      ] );
                ] );
          ]
      in
      let cli_layer overrides =
        let config =
          List.fold_left
            (fun acc (key, value) ->
              match G.S.parse_key_path key with
              | Ok segments -> G.set_at_path acc segments (str value)
              | Error _ -> acc)
            (obj []) overrides
        in
        G.make_layer G.Session_flags config
      in
      List.for_all
        (fun (overrides, ignore, can_edit, can_change, name, auth_mode) ->
          let service =
            svc ~user_config:(obj [])
              ~lower_layers:
                [ G.make_layer (G.System "/home/test/system.toml") system ]
              ~upper_layers:(if overrides = [] then [] else [ cli_layer overrides ])
              ~ignore_user_config:ignore ()
          in
          let list = G.model_provider_list service in
          list.G.can_change_default = can_change
          && list.G.default_provider_id = "team"
          && (match list.G.data with
              | [ openai; team ] ->
                  openai.G.id = "openai" && not openai.G.can_edit
                  && team.G.id = "team" && team.G.name = name
                  && team.G.can_edit = can_edit
                  && team.G.base_url = Some "https://system.example.test/v1"
                  && at team.G.settings [ "auth"; "mode" ] = Some (str auth_mode)
                  && at team.G.settings [ "auth"; "envKey" ]
                     = Some (str "SYSTEM_KEY")
              | _ -> false)
          &&
          if ignore then
            err_code (G.model_provider_default_set service "openai")
            = Some "configLayerReadonly"
          else true)
        [
          ([], false, true, true, "System gateway", "environmentVariable");
          ([], true, false, false, "System gateway", "environmentVariable");
          ( [ ("model_provider", "team") ],
            false, true, false, "System gateway", "environmentVariable" );
          ( [ ("model_providers.team.base_url", "https://system.example.test/v1") ],
            false, true, true, "System gateway", "environmentVariable" );
          ( [
              ("model_providers.team.name", "System gateway");
              ("model_providers.team.base_url", "https://system.example.test/v1");
              ("model_providers.team.env_key", "SYSTEM_KEY");
            ],
            false, false, true, "System gateway", "environmentVariable" );
          ( [ ("model_providers.team.name", "OpenAI") ],
            false, false, true, "OpenAI", "externallyConfigured" );
          ( [ ("model_providers.team.name", " ") ],
            false, false, true, " ", "environmentVariable" );
        ]
      && (let user =
            obj
              [
                ( "model_providers",
                  obj
                    [
                      ( "amazon-bedrock",
                        obj [ ("aws", obj [ ("region", str "us-east-1") ]) ] );
                      ( "amazon-bedrock-runtime",
                        obj [ ("aws", obj [ ("region", str "us-east-1") ]) ] );
                      ("gcp", obj [ ("project_id", str "test-project") ]);
                    ] );
              ]
          in
          List.for_all
            (fun (id, name, settings) ->
              List.for_all
                (fun pinned ->
                  let overrides =
                    List.filteri (fun i _ -> i < pinned) settings
                    |> List.map (fun (field, value) ->
                           ("model_providers." ^ id ^ "." ^ field, value))
                  in
                  let service =
                    svc ~user_config:user
                      ~upper_layers:[ cli_layer overrides ] ()
                  in
                  match
                    List.find_opt
                      (fun (p : G.provider_summary) -> p.G.id = id)
                      (G.model_provider_list service).G.data
                  with
                  | Some summary ->
                      summary.G.name = name
                      && summary.G.can_edit = (pinned < List.length settings)
                      && summary.G.base_url = None
                      &&
                      if id = "gcp" then
                        at summary.G.settings [ "project_id" ]
                        = Some (str "test-project")
                        && at summary.G.settings [ "location" ]
                           = (if pinned = List.length settings then
                                Some (str "global")
                              else Some J.Null)
                        && at summary.G.settings [ "credential_file" ]
                           = (if pinned = List.length settings then
                                Some (str "/home/test/credentials.json")
                              else Some J.Null)
                      else
                        at summary.G.settings [ "profile" ]
                        = Some (str "default")
                        && at summary.G.settings [ "region" ]
                           = Some (str "us-east-1")
                  | None -> false)
                [ 1; List.length settings ])
            [
              ( "amazon-bedrock",
                "Amazon Bedrock Mantle",
                [ ("aws.profile", "default"); ("aws.region", "us-east-1") ] );
              ( "amazon-bedrock-runtime",
                "Amazon Bedrock Runtime",
                [ ("aws.profile", "default"); ("aws.region", "us-east-1") ] );
              ( "gcp",
                "Google Cloud Vertex AI",
                [
                  ("project_id", "test-project");
                  ("location", "global");
                  ("credential_file", "/home/test/credentials.json");
                ] );
            ]
          && List.for_all
               (fun id ->
                 List.for_all
                   (fun (section, overrides) ->
                     let provider =
                       obj [ (section, obj [ ("command", str "helper") ]) ]
                     in
                     let provider =
                       if section = "aws.credential_export" then
                         obj
                           [
                             ( "aws",
                               obj
                                 [
                                   ( "credential_export",
                                     obj [ ("command", str "helper") ] );
                                 ] );
                           ]
                       else provider
                     in
                     let service =
                       svc
                         ~user_config:
                           (obj [ ("model_providers", obj [ (id, provider) ]) ])
                         ~upper_layers:
                           (if overrides = [] then []
                            else [ cli_layer overrides ])
                         ()
                     in
                     match
                       List.find_opt
                         (fun (p : G.provider_summary) -> p.G.id = id)
                         (G.model_provider_list service).G.data
                     with
                     | Some summary -> not summary.G.can_edit
                     | None -> false)
                   [
                     ("auth", []);
                     ( "aws.credential_export",
                       [ ("model_providers." ^ id ^ ".aws.region", "us-east-1") ] );
                   ])
               [ "amazon-bedrock"; "amazon-bedrock-runtime" ])
      && (let service =
            svc ~user_config:(obj [])
              ~upper_layers:
                [
                  G.make_layer G.Session_flags
                    (obj [ ("model_provider", str "openai") ]);
                ]
              ()
          in
          match G.model_provider_default_set service "amazon-bedrock" with
          | Ok response ->
              response.G.status = "okOverridden"
              && (match response.G.overridden with
                  | Some (_, value) -> value = str "openai"
                  | None -> false)
          | Error _ -> false));
   check "model provider settings use active profile layer"
     (let system =
        obj
          [
            ("model_provider", str "gcp");
            ( "model_providers",
              obj
                [
                  ( "gateway",
                    obj
                      [
                        ("name", str "System");
                        ("env_key", str "SYSTEM_KEY");
                      ] );
                ] );
          ]
      in
      let lower = [ G.make_layer (G.System "/home/test/system.toml") system ] in
      let service =
        svc ~user_path:"/home/test/work.config.toml" ~user_config:(obj [])
          ~lower_layers:lower ()
      in
      let initial = G.model_provider_list service in
      initial.G.default_provider_id = "gcp" && initial.G.can_change_default
      && (service.G.user_config <- obj [ ("model_provider", str "openai") ];
          match
            G.model_provider_config_write service
              {
                G.provider_id = None;
                name = Some (Some "Gateway");
                base_url = Some (Some "https://gateway.example.test");
                env_key = None;
              }
          with
          | Error _ -> false
          | Ok created ->
              let selected = G.model_provider_list service in
              selected.G.default_provider_id = "openai"
              && selected.G.can_change_default
              && (match selected.G.data with
                  | first :: _ -> first.G.can_edit
                  | [] -> false)
              && Result.is_ok
                   (G.model_provider_config_write service
                      {
                        G.provider_id = Some created.G.id;
                        name = Some (Some "Renamed");
                        base_url = None;
                        env_key = None;
                      })
              && at service.G.user_config
                   [ "model_providers"; created.G.id; "name" ]
                 = Some (str "Renamed")
              && service.G.user_path = "/home/test/work.config.toml"
              &&
              let before = service.G.user_config in
              Result.is_ok
                (G.model_provider_config_write service
                   {
                     G.provider_id = Some "gateway";
                     name = None;
                     base_url = Some None;
                     env_key = None;
                   })
              && service.G.user_config = before
              && Result.is_ok
                   (G.model_provider_config_write service
                      {
                        G.provider_id = Some "gateway";
                        name = None;
                        base_url = None;
                        env_key = Some (Some "USER_KEY");
                      })
              &&
              (match
                 G.model_provider_config_write service
                   {
                     G.provider_id = Some "gateway";
                     name = Some (Some "Work");
                     base_url = None;
                     env_key = Some None;
                   }
               with
               | Ok cleared ->
                   at cleared.G.settings [ "auth"; "envKey" ]
                   = Some (str "SYSTEM_KEY")
                   && at service.G.user_config [ "model_providers"; "gateway" ]
                      = Some (obj [ ("name", str "Work") ])
               | Error _ -> false)
              &&
              let pinned =
                svc ~user_path:"/home/test/work.config.toml"
                  ~user_config:service.G.user_config ~lower_layers:lower
                  ~upper_layers:
                    [
                      G.make_layer G.Session_flags
                        (obj
                           [
                             ( "model_providers",
                               obj
                                 [
                                   ( "gateway",
                                     obj [ ("env_key", str "CLI_KEY") ] );
                                 ] );
                           ]);
                    ]
                  ()
              in
              let before = pinned.G.user_config in
              err_code
                (G.model_provider_config_write pinned
                   {
                     G.provider_id = Some "gateway";
                     name = Some (Some "Must not save");
                     base_url = None;
                     env_key = Some (Some "USER_KEY");
                   })
              = Some "configLayerReadonly"
              && pinned.G.user_config = before
              &&
              (match
                 G.model_provider_config_write pinned
                   {
                     G.provider_id = Some "gateway";
                     name = Some (Some "Allowed");
                     base_url = None;
                     env_key = None;
                   }
               with
               | Ok renamed ->
                   renamed.G.name = "Allowed"
                   && at renamed.G.settings [ "auth"; "envKey" ]
                      = Some (str "CLI_KEY")
               | Error _ -> false)
              &&
              let pinned_default =
                svc ~user_path:"/home/test/work.config.toml"
                  ~user_config:service.G.user_config ~lower_layers:lower
                  ~upper_layers:
                    [
                      G.make_layer G.Session_flags
                        (obj [ ("model_provider", str "gcp") ]);
                    ]
                  ()
              in
              let list = G.model_provider_list pinned_default in
              list.G.default_provider_id = "gcp"
              && not list.G.can_change_default));
   check "provider setup version check and last write wins"
     (let service = svc ~document:"" ~user_config:(obj []) () in
      let prepared =
        G.prepare_provider_config service "amazon-bedrock"
          [ ("aws.region", Some "us-west-2") ]
      in
      service.G.document <- "model = 'newer'";
      err_code (G.commit_provider_config service prepared)
      = Some "configVersionConflict"
      && service.G.document = "model = 'newer'"
      && (let service =
            svc
              ~user_config:
                (obj
                   [
                     ("model", str "newer");
                     ( "model_providers",
                       obj
                         [
                           ( "gateway",
                             obj
                               [
                                 ("name", str "Another writer");
                                 ("env_key", str "OTHER_KEY");
                               ] );
                         ] );
                   ])
              ()
          in
          match
            G.model_provider_config_write service
              {
                G.provider_id = Some "gateway";
                name = Some (Some "Gateway");
                base_url = Some (Some "https://gateway.example.test");
                env_key = None;
              }
          with
          | Ok summary ->
              summary.G.name = "Gateway" && summary.G.can_edit
              && summary.G.base_url = Some "https://gateway.example.test"
              && at summary.G.settings [ "auth"; "envKey" ]
                 = Some (str "OTHER_KEY")
              && service.G.user_config
                 = obj
                     [
                       ("model", str "newer");
                       ( "model_providers",
                         obj
                           [
                             ( "gateway",
                               obj
                                 [
                                   ("name", str "Gateway");
                                   ("env_key", str "OTHER_KEY");
                                   ("base_url", str "https://gateway.example.test");
                                 ] );
                           ] );
                     ]
          | Error _ -> false));
   check "toml value to item nested explicit tables"
     (let value =
        obj
          [
            ( "mcp_servers",
              obj
                [
                  ( "docs",
                    obj
                      [
                        ("command", str "docs-server");
                        ("http_headers", obj [ ("X-Doc", str "42") ]);
                      ] );
                ] );
          ]
      in
      let item = G.toml_value_to_item value in
      G.item_is_explicit_table item
      &&
      match G.item_get item "mcp_servers" with
      | Some servers ->
          G.item_is_explicit_table servers
          &&
          (match G.item_get servers "docs" with
           | Some docs -> (
               G.item_get docs "command" = Some (G.Item_value (str "docs-server"))
               &&
               match G.item_get docs "http_headers" with
               | Some headers ->
                   G.item_is_explicit_table headers
                   && G.item_get headers "X-Doc"
                      = Some (G.Item_value (str "42"))
               | None -> false)
           | None -> false)
      | None -> false);
   check "search mcp preference and psp first party routing"
     (List.for_all
        (fun (setting, value, expected) ->
          let base =
            obj
              [
                ( "tools",
                  obj
                    [
                      ( "web_search",
                        obj [ ("allowed_domains", strs [ "example.org" ]) ] );
                    ] );
                ("openai_base_url", str "https://example.org");
                ("chatgpt_base_url", str "https://chatgpt.com/backend-api");
                ( "mcp_servers",
                  obj
                    [
                      ( "codex_apps",
                        obj [ ("url", str "https://example.org/mcp") ] );
                    ] );
              ]
          in
          let effective =
            match G.S.parse_key_path setting with
            | Ok segments -> G.set_at_path base segments value
            | Error _ -> base
          in
          G.use_search_mcp ~requested:true effective = expected)
        [
          ("web_search", str "cached", true);
          ("web_search", str "indexed", true);
          ("web_search", str "disabled", false);
          ("mcp_servers.codex_apps.enabled", J.Bool false, true);
          ("chatgpt_base_url", str "https://example.org", false);
          ("tools.web_search.location.city", str "Paris", false);
          ("tools.web_search.context_size", str "high", false);
          ( "apps.connector_openai_search_service.tools.web_run.enabled",
            J.Bool false, false );
        ]
      &&
      let routing =
        G.psp_routing
          (obj
             [
               ( "features",
                 obj [ ("apps", J.Bool true); ("psp", J.Bool true) ] );
             ])
      in
      routing.G.enabled
      && routing.G.cookie = Some "oai-chat-psp=true"
      && routing.G.proxy_policy = "reqwestDefault"
      && routing.G.system_proxy_fallback);
   check "auth policy snapshot login methods and load default"
     (let req =
        {
          G.empty_requirements with
          G.toml =
            obj
              [
                ("allowed_login_methods", strs [ "api" ]);
                ("allowed_chatgpt_workspaces", strs [ "managed-workspace" ]);
              ];
        }
      in
      (match
         G.load_default_config ~selected_path:"/home/test/work.config.toml"
           ~requirements:req ~selected_valid:false
       with
       | Ok (path, requirements) ->
           path = "/home/test/work.config.toml"
           && (G.auth_policy_of_requirements requirements)
                .G.allowed_login_methods
              = Some [ "api" ]
           && (G.auth_policy_of_requirements requirements)
                .G.allowed_chatgpt_workspaces
              = Some [ "managed-workspace" ]
       | Error _ -> false)
      && Result.is_error (G.load_latest_config ~selected_valid:false)
      && (let startup_req =
            {
              G.empty_requirements with
              G.toml =
                obj
                  [
                    ("allowed_login_methods", strs [ "api" ]);
                    ("allowed_chatgpt_workspaces", strs [ "startup" ]);
                  ];
            }
          in
          let manager =
            G.auth_manager_of_policy
              (G.auth_policy_of_requirements startup_req)
          in
          (* later requirements change does not move the snapshot *)
          G.is_login_method_allowed manager "api"
          && not (G.is_login_method_allowed manager "chatgpt")
          && G.effective_chatgpt_workspaces manager = Some [ "startup" ])
      && (let req =
            {
              G.empty_requirements with
              G.toml =
                obj [ ("allowed_chatgpt_workspaces", strs [ "managed" ]) ];
            }
          in
          let manager =
            G.auth_manager_of_policy (G.auth_policy_of_requirements req)
          in
          List.for_all
            (fun (forced, expected) ->
              G.allowed_login_methods manager ~forced_workspaces:forced
              = expected)
            [
              (Some [ "managed" ], [ "api"; "chatgpt" ]);
              (Some [ "other" ], [ "api" ]);
              (Some [], [ "api" ]);
              (None, [ "api"; "chatgpt" ]);
            ]));
   check "thread refresh preserved layers and permission reload"
     ((match
         G.refresh_thread_config
           ~preserved_layers:
             [
               G.make_layer G.Session_flags
                 (obj [ ("model_provider", str "openai") ]);
             ]
           ~user_config:
             (obj
                [
                  ("model_provider", str "missing-provider");
                  ("log_dir", str "new-logs");
                  ( "features",
                    obj [ ("mcp_oauth_refresh_coordination", J.Bool false) ] );
                ])
           ~runtime_features:
             [
               ("secret_auth_storage", true);
               ("mcp_oauth_refresh_coordination", true);
             ]
           ~known_providers:[ "openai" ]
           ~user_path:"/home/test/work.config.toml"
       with
       | Ok refreshed ->
           refreshed.G.model_provider_id = "openai"
           && refreshed.G.log_dir = Some "new-logs"
           && refreshed.G.features_enabled = [ "secret_auth_storage" ]
       | Error _ -> false)
      && Result.is_error
           (G.refresh_thread_config ~preserved_layers:[]
              ~user_config:
                (obj [ ("model_provider", str "missing-provider") ])
              ~runtime_features:[] ~known_providers:[ "openai" ]
              ~user_path:"/home/test/work.config.toml")
      &&
      (match
         G.refresh_thread_config
           ~preserved_layers:
             [
               G.make_layer G.Session_flags
                 (obj [ ("model_provider", str "openai") ]);
             ]
           ~user_config:(obj [ ("approval_policy", J.Bool false) ])
           ~runtime_features:[] ~known_providers:[ "openai" ]
           ~user_path:"/home/test/work.config.toml"
       with
       | Error message -> contains message "work.config.toml"
       | Ok _ -> false)
      &&
      let layers =
        [
          G.make_layer G.Session_flags
            (obj [ ("permissions", obj [ ("first", obj [ ("filesystem", obj []) ]) ]) ]);
          G.make_layer G.Session_flags
            (obj
               [
                 ( "permissions",
                   obj [ ("second", obj [ ("extends", str ":workspace") ]) ] );
               ]);
          G.disabled_layer G.Session_flags
            (obj
               [
                 ( "permissions",
                   obj [ ("disabled", obj [ ("extends", str ":read-only") ]) ] );
               ]);
        ]
      in
      G.permission_profiles layers = [ "first"; "second" ]);
   (* credential provider remapping *)
   (let cred_config providers =
      obj
        [
          ( "features",
            obj [ ("network_proxy", obj [ ("credentials", obj providers) ]) ] );
        ]
    in
    let providers_of config = at config G.providers_path in
    let rec canon = function
      | J.Object fields ->
          J.Object
            (List.sort (fun (a, _) (b, _) -> String.compare a b)
               (List.map (fun (k, v) -> (k, canon v)) fields))
      | J.Array items -> J.Array (List.map canon items)
      | value -> value
    in
    let complete ?(env = "VENDOR_PASSWORD") ?(pattern = "^pin_[a-z]{8}$") () =
      obj
        [
          ("env", strs [ env ]);
          ("patterns", strs [ pattern ]);
          ("url_prefixes", strs [ "https://old.example" ]);
        ]
    in
    let apply edits config key_path value strategy =
      match G.S.parse_key_path key_path with
      | Ok segments ->
          C.credential_apply edits config segments value
            (match strategy with G.Upsert -> C.Upsert | G.Replace -> C.Replace)
      | Error _ -> (config, None)
    in
    check "credential batch remapping preserves ordered edits"
      (let initial =
         cred_config
           [
             ( "a",
               obj
                 [
                   ("env", strs [ "A_AUTH" ]);
                   ("patterns", strs [ "alpha" ]);
                   ("url_prefixes", strs [ "https://a.example" ]);
                 ] );
             ( "b",
               obj
                 [
                   ("env", strs [ "B_AUTH" ]);
                   ("patterns", strs [ "bravo" ]);
                   ("url_prefixes", strs [ "https://b.example" ]);
                   ("auth", strs [ "bearer" ]);
                 ] );
           ]
       in
       let retained =
         obj
           [
             ("env", strs [ "A_AUTH" ]);
             ("patterns", strs [ "bravo" ]);
             ("url_prefixes", strs [ "https://b.example" ]);
           ]
       in
       let changed_auth =
         obj
           [
             ("env", strs [ "A_AUTH" ]);
             ("patterns", strs [ "bravo" ]);
             ("url_prefixes", strs [ "https://b.example" ]);
             ("auth", strs [ "token" ]);
           ]
       in
       List.for_all
         (fun (path, value, strategy, expected_b) ->
           let edits = C.credential_new initial in
           let config, persistence =
             List.fold_left
               (fun (config, persistence) (key_path, value, strategy) ->
                 let config, edit = apply edits config key_path value strategy in
                 (config, persistence @ Option.to_list edit))
               (initial, [])
               [
                 ( "features.network_proxy.credentials.a.env",
                   Some (strs [ "B_AUTH" ]), G.Upsert );
                 ( (if path = "" then "features.network_proxy.credentials"
                    else "features.network_proxy.credentials." ^ path),
                   value, strategy );
                 ( "features.network_proxy.credentials.b.env",
                   Some (strs [ "A_AUTH" ]), G.Upsert );
               ]
           in
           let persistence =
             persistence @ C.credential_remapping_edits edits config
           in
           canon (C.apply_persistence_edits initial persistence) = canon config
           &&
           let expected =
             if path = "" then obj [ ("b", expected_b) ]
             else
               obj
                 [
                   ( "a",
                     obj
                       [
                         ("env", strs [ "B_AUTH" ]);
                         ("patterns", strs [ "alpha" ]);
                         ("url_prefixes", strs [ "https://a.example" ]);
                       ] );
                   ("b", expected_b);
                 ]
           in
           Option.map canon (providers_of config) = Some (canon expected))
         [
           ("b.auth", Some (strs [ "token" ]), G.Upsert, changed_auth);
           ("b.auth", None, G.Replace, retained);
           ("b", None, G.Replace, obj [ ("env", strs [ "A_AUTH" ]) ]);
           ( "b",
             Some
               (obj
                  [
                    ("patterns", strs [ "replacement" ]);
                    ("url_prefixes", strs [ "https://new.example" ]);
                  ]),
             G.Replace,
             obj
               [
                 ("env", strs [ "A_AUTH" ]);
                 ("patterns", strs [ "replacement" ]);
                 ("url_prefixes", strs [ "https://new.example" ]);
               ] );
           ("", None, G.Replace, obj [ ("env", strs [ "A_AUTH" ]) ]);
         ]);
    check "credential edits preserve another writers sibling update"
      (let provider env pattern url =
         obj
           [
             ("env", strs [ env ]);
             ("patterns", strs [ pattern ]);
             ("url_prefixes", strs [ url ]);
             ("auth", strs [ "bearer" ]);
           ]
       in
       let initial =
         cred_config
           [
             ("a", provider "A_AUTH" "^alpha_[a-z]{8}$" "https://a.example");
             ("b", provider "B_AUTH" "^bravo_[a-z]{8}$" "https://b.example");
             ("c", provider "C_AUTH" "^charlie_[a-z]{8}$" "https://c.example");
           ]
       in
       List.for_all
         (fun updates ->
           let edits = C.credential_new initial in
           let config, persistence =
             List.fold_left
               (fun (config, persistence) (path, value) ->
                 let config, edit =
                   apply edits config
                     ("features.network_proxy.credentials." ^ path)
                     (Some value) G.Upsert
                 in
                 (config, persistence @ Option.to_list edit))
               (initial, []) updates
           in
           let persistence =
             persistence @ C.credential_remapping_edits edits config
           in
           let sibling_file =
             G.set_at_path initial
               (G.providers_path @ [ "b"; "auth" ]) (strs [ "token" ])
           in
           let expected =
             G.set_at_path config
               (G.providers_path @ [ "b"; "auth" ]) (strs [ "token" ])
           in
           canon (C.apply_persistence_edits sibling_file persistence) = canon expected)
         [
           [ ("a.auth", strs [ "token" ]) ];
           [ ("a.env", strs [ "C_AUTH" ]) ];
           [ ("a.env", strs [ "C_AUTH" ]); ("c.env", strs [ "A_AUTH" ]) ];
         ]);
    check "credential remapping respects lower layer eviction"
      (let validate_case lower_id middle user valid strategy move_source =
         let user_config =
           if user = "" then obj [] else cred_config [ (user, complete ()) ]
         in
         let original = user_config in
         let edits = C.credential_new user_config in
         let config =
           if move_source then
             fst
               (apply edits user_config
                  "features.network_proxy.credentials.a_working.env"
                  (Some (strs [ "OTHER_PASSWORD" ])) G.Upsert)
           else user_config
         in
         let config =
           fst
             (apply edits config
                "features.network_proxy.credentials.z_new.env"
                (Some (strs [ "VENDOR_PASSWORD" ])) strategy)
         in
         let layers =
           [ (cred_config [ (lower_id, complete ()) ], false) ]
           @ (match middle with
              | Some id -> [ (cred_config [ (id, complete ()) ], false) ]
              | None -> [])
           @ [ (config, true) ]
         in
         Result.is_ok
           (C.validate_remapping edits ~original_user_config:original
              ~user_config:config ~layers_low_to_high:layers)
         = valid
       in
       List.for_all
         (fun (lower, middle, user, valid, strategy, move) ->
           validate_case lower middle user valid strategy move)
         [
           ("a_working", None, "", false, G.Upsert, false);
           ("a_working", None, "", false, G.Replace, false);
           ("z_new", None, "", true, G.Upsert, false);
           ("z_new", None, "", true, G.Replace, false);
           ("z_new", Some "a_working", "", false, G.Upsert, false);
           ("z_new", Some "a_working", "a_working", false, G.Upsert, false);
           ("a_working", None, "", false, G.Upsert, true);
           ("a_working", None, "a_working", false, G.Upsert, true);
         ]
       && List.for_all
            (fun (pattern, reverse) ->
              let original = cred_config [ ("a_working", complete ()) ] in
              let edits = C.credential_new original in
              let updates =
                [
                  ("a_working.env", strs [ "OTHER_PASSWORD" ]);
                  ("z_new.patterns", strs [ pattern ]);
                ]
              in
              let updates = if reverse then List.rev updates else updates in
              let config =
                List.fold_left
                  (fun config (path, value) ->
                    fst
                      (apply edits config
                         ("features.network_proxy.credentials." ^ path)
                         (Some value) G.Upsert))
                  original updates
              in
              Result.is_ok
                (C.validate_remapping edits ~original_user_config:original
                   ~user_config:config
                   ~layers_low_to_high:
                     [ (cred_config [ ("z_new", complete ()) ], false);
                       (config, true) ])
              = (pattern <> "["))
            [ ("[", false); ("[", true);
              ("^pin_[a-z]{8}$", false); ("^pin_[a-z]{8}$", true) ]);
    check "credential updates preserve working definitions and drafts"
      (let pattern = "^pin_[a-z]{8}$" in
       List.for_all
         (fun (lower_pattern, initial, path, value, valid, managed) ->
           let lower =
             cred_config
               [
                 ( "a",
                   obj
                     [
                       ("env", strs [ "VENDOR_PASSWORD" ]);
                       ("patterns", strs [ lower_pattern ]);
                       ("url_prefixes", strs [ "https://api.vendor.example" ]);
                     ] );
               ]
           in
           let original = cred_config initial in
           let edits = C.credential_new original in
           let key_path =
             if path = "" then "features.network_proxy.credentials"
             else "features.network_proxy.credentials." ^ path
           in
           let config =
             fst (apply edits original key_path value G.Replace)
           in
           let layers =
             [ (lower, false); (config, true) ]
             @ (match managed with
                | Some p ->
                    [
                      ( cred_config
                          [ ("a", obj [ ("patterns", strs [ p ]) ]) ],
                        false );
                    ]
                | None -> [])
           in
           Result.is_ok
             (C.validate_remapping edits ~original_user_config:original
                ~user_config:config ~layers_low_to_high:layers)
           = valid)
         [
           ( pattern, [], "a.patterns", Some (strs [ "[" ]), false, None );
           ( pattern, [], "a.auth", Some (strs [ "token" ]), true, None );
           ( "[",
             [ ("a", obj [ ("patterns", strs [ pattern ]) ]) ],
             "a", None, true, None );
           ( pattern,
             [ ("a", obj [ ("patterns", strs [ "[" ]) ]) ],
             "a.patterns", Some (strs [ "(" ]), true, None );
           ( pattern,
             [ ("b", obj [ ("env", strs [ "NEW_PASSWORD" ]) ]) ],
             "b.patterns", Some (strs [ "[" ]), true, None );
           ( pattern,
             [ ("b", obj [ ("env", strs [ "NEW_PASSWORD" ]) ]) ],
             "b",
             Some
               (obj
                  [
                    ("env", strs [ "NEW_PASSWORD" ]);
                    ("patterns", strs [ pattern ]);
                  ]),
             true, None );
           ( pattern,
             [ ("b", obj [ ("env", strs [ "NEW_PASSWORD" ]) ]) ],
             "",
             Some
               (obj
                  [
                    ( "b",
                      obj
                        [
                          ("env", strs [ "NEW_PASSWORD" ]);
                          ("patterns", strs [ pattern ]);
                        ] );
                  ]),
             true, None );
           ( "[",
             [ ("a", obj [ ("env", strs [ "VENDOR_PASSWORD" ]) ]) ],
             "a.env", Some (arr []), false, Some pattern );
         ]);
    check "credential draft remapping uses final source ownership"
      (let complete =
         obj
           [
             ("env", strs [ "VENDOR_PASSWORD" ]);
             ("patterns", strs [ "^pin_[a-z]{8}$" ]);
             ("url_prefixes", strs [ "https://api.vendor.example" ]);
           ]
       in
       let lower = cred_config [ ("b", complete) ] in
       let inherited_draft =
         cred_config
           [ ("a", complete); ("b", obj [ ("url_prefixes", arr []) ]) ]
       in
       let inherited_only =
         cred_config [ ("b", obj [ ("env", strs [ "VENDOR_PASSWORD" ]) ]) ]
       in
       let multi_source =
         [
           ( "a",
             obj
               [
                 ("env", strs [ "VENDOR_PASSWORD"; "VENDOR_ALIAS" ]);
                 ("patterns", strs [ "^pin_[a-z]{8}$" ]);
                 ("url_prefixes", strs [ "https://api.vendor.example" ]);
               ] );
           ( "c",
             obj
               [
                 ("env", strs [ "OTHER_PASSWORD" ]);
                 ("patterns", strs [ "^pin_[a-z]{8}$" ]);
                 ("url_prefixes", strs [ "https://api.vendor.example" ]);
               ] );
         ]
       in
       List.for_all
         (fun (_name, lower, original, updates, strategy, valid) ->
           let edits = C.credential_new original in
           let config =
             List.fold_left
               (fun config (path, value) ->
                 fst
                   (apply edits config
                      ("features.network_proxy.credentials." ^ path)
                      value strategy))
               original updates
           in
           Result.is_ok
             (C.validate_remapping edits ~original_user_config:original
                ~user_config:config
                ~layers_low_to_high:[ (lower, false); (config, true) ])
           = valid)
         [
           ( "eviction reveals inherited draft", inherited_only,
             cred_config multi_source,
             [ ("c.env", Some (strs [ "VENDOR_ALIAS" ])) ], G.Upsert, false );
           ( "explicit deletion after remapping", inherited_only,
             cred_config multi_source,
             [ ("c.env", Some (strs [ "VENDOR_ALIAS" ])); ("a", None) ],
             G.Upsert, true );
           ( "inherited-only draft receives source", inherited_only,
             cred_config [ ("a", complete) ],
             [ ("a.env", Some (strs [ "OTHER_PASSWORD" ])) ], G.Replace,
             false );
           ( "deletion may reveal inherited-only draft", inherited_only,
             cred_config [ ("a", complete) ], [ ("a", None) ], G.Replace,
             true );
           ( "deleting both may reveal inherited draft", inherited_only,
             cred_config [ ("a", complete); ("b", obj []) ],
             [ ("a", None); ("b", None) ], G.Replace, true );
           ( "inherited draft receives source", lower, inherited_draft,
             [ ("a.env", Some (strs [ "OTHER_PASSWORD" ])) ], G.Replace,
             false );
           ( "whole provider deletion allowed", lower, inherited_draft,
             [ ("a", None) ], G.Replace, true );
           ( "deletion with unchanged draft edit", lower, inherited_draft,
             [ ("a", None); ("b.url_prefixes", Some (arr [])) ], G.Replace,
             true );
           ( "batch completes recipient", lower, inherited_draft,
             [
               ("a.env", Some (strs [ "OTHER_PASSWORD" ]));
               ("b.url_prefixes", Some (strs [ "https://new.example" ]));
             ],
             G.Replace, true );
           ( "batch restores draft source", cred_config [],
             cred_config [ ("b", obj [ ("env", strs [ "DRAFT_PASSWORD" ]) ]) ],
             [
               ("b", Some (obj [ ("patterns", strs [ "^pin_[a-z]{8}$" ]) ]));
               ("b.env", Some (strs [ "DRAFT_PASSWORD" ]));
             ],
             G.Replace, true );
         ]);
    check "credential remapping validates fragments when source overridden"
      (List.for_all
         (fun (managed_id, strategy) ->
           let user =
             cred_config [ ("a_working", complete ()) ]
           in
           let upper =
             match managed_id with
             | None -> []
             | Some id ->
                 [
                   managed_layer
                     (cred_config
                        [
                          ( id,
                            obj
                              [
                                ("env", strs [ "VENDOR_PASSWORD" ]);
                                ("patterns", strs [ "^pin_[a-z]{8}$" ]);
                                ("url_prefix_from_env", str "VENDOR_ENDPOINT");
                              ] );
                        ]);
                 ]
           in
           let service =
             svc ~user_config:user ~upper_layers:upper ()
           in
           let result =
             match strategy with
             | G.Upsert ->
                 write_upsert service
                   "features.network_proxy.credentials.z_new.env"
                   (Some (strs [ "VENDOR_PASSWORD" ]))
             | G.Replace ->
                 write service "features.network_proxy.credentials"
                   (Some
                      (obj
                         [
                           ( "z_new",
                             obj [ ("env", strs [ "VENDOR_PASSWORD" ]) ] );
                         ]))
           in
           if managed_id = Some "z_new" then Result.is_ok result
           else
             err_code result = Some "configValidationError"
             && service.G.user_config = user)
         [
           (None, G.Upsert);
           (None, G.Replace);
           (Some "z_new", G.Upsert);
           (Some "z_new", G.Replace);
           (Some "z_managed", G.Upsert);
           (Some "z_managed", G.Replace);
         ])));

  (* deepening round 25: config RPC surface, experimental gate *)
  (let module R =
     Codex_appserver
     .Codex_appserver_config_rpc_experimental_gate_semantics
   in
   let module G =
     Codex_appserver.Codex_appserver_config_manager_service_semantics
   in
   let obj fields = J.Object fields in
   let str s = J.String s in
   let arr items = J.Array items in
   let strs items = arr (List.map str items) in
   let at config path = R.value_at config path in
   let req ?(toml = obj []) ?(exact = []) ?(features = []) () =
     { G.toml; G.exact_paths = exact; G.feature_requirements = features }
   in
   let svc ?user_config ?system_config ?project_layers ?session_flags
       ?managed_config ?requirements ?document () =
     R.make_rpc_service ~home:"/home/test" ?user_config ?system_config
       ?project_layers ?session_flags ?managed_config ?requirements
       ?document ()
   in
   let origin_name (read : R.config_read) path =
     match List.assoc_opt path read.R.origins with
     | Some source -> Some (G.source_name source)
     | None -> None
   in
   let requirements_of service =
     Option.get (R.requirements_read service.G.requirements).R.requirements
   in
   check_eq "deepening25 modules transcribed" "2"
     (string_of_int (List.length R.transcribed_modules));
   check "experimental method gate reasons and error shape"
     (List.for_all
        (fun (method_name, reason) ->
          match
            R.gate ~experimental_api:false ~method_name ~field_reasons:[]
          with
          | Error e ->
              e.R.code = -32600
              && e.R.message = reason ^ " requires experimentalApi capability"
              && e.R.data = None
          | Ok () -> false)
        [
          ("mock/experimentalMethod", "mock/experimentalMethod");
          ("thread/items/read", "thread/items/read");
          ("thread/realtime/start", "thread/realtime/start");
          ("thread/memoryMode/set", "thread/memoryMode/set");
          ("thread/settings/update", "thread/settings/update");
          ("turn/settings/update", "turn/settings/update");
        ]
     && Result.is_ok
          (R.gate ~experimental_api:true
             ~method_name:"thread/realtime/start" ~field_reasons:[])
     && Result.is_ok
          (R.gate ~experimental_api:false ~method_name:"config/read"
             ~field_reasons:[]));
   check "experimental field gate mock granular dynamic tools absent"
     (let reasons mock dynamic granular =
        R.thread_start_field_reasons ~mock_experimental_field:mock
          ~dynamic_tools:dynamic ~granular_approval:granular
      in
      (match
         R.gate ~experimental_api:false ~method_name:"thread/start"
           ~field_reasons:(reasons (Some "mock") None false)
       with
       | Error e ->
           e.R.message
           = "thread/start.mockExperimentalField requires experimentalApi \
              capability"
       | Ok () -> false)
      && (match
            R.gate ~experimental_api:false ~method_name:"thread/start"
              ~field_reasons:(reasons None None true)
          with
          | Error e ->
              e.R.message
              = "askForApproval.granular requires experimentalApi capability"
          | Ok () -> false)
      && reasons None (Some []) false = [ "thread/start.dynamicTools" ]
      && Result.is_ok
           (R.gate ~experimental_api:false ~method_name:"thread/start"
              ~field_reasons:(reasons None None false))
      && not (R.experimental_api_of_capabilities None)
      && not
           (R.experimental_api_of_capabilities
              (Some (obj [ ("experimentalApi", J.Bool false) ])))
      && R.experimental_api_of_capabilities
           (Some (obj [ ("experimentalApi", J.Bool true) ])));
   check "requirements announcements preserve order and labels"
     (let service =
        svc
          ~requirements:
            (req
               ~toml:
                 (obj
                    [
                      ( "workspace_announcements",
                        arr
                          [
                            obj
                              [
                                ("id", str "maintenance");
                                ( "message",
                                  str "Scheduled maintenance on Friday." );
                                ("title", str "Upcoming downtime");
                                ("button_label", str "Dismiss");
                              ];
                            obj
                              [
                                ("id", str "access");
                                ("message", str "Review the access policy.");
                              ];
                          ] );
                    ])
               ())
          ()
      in
      at (requirements_of service) [ "workspaceAnnouncements" ]
      = Some
          (arr
             [
               obj
                 [
                   ("id", str "maintenance");
                   ("message", str "Scheduled maintenance on Friday.");
                   ("title", str "Upcoming downtime");
                   ("buttonLabel", str "Dismiss");
                 ];
               obj
                 [
                   ("id", str "access");
                   ("message", str "Review the access policy.");
                   ("title", J.Null);
                   ("buttonLabel", J.Null);
                 ];
             ]));
   check "requirements independent speed policy all combinations"
     (List.for_all
        (fun (fast, ultrafast) ->
          let service =
            svc
              ~requirements:
                (req ~features:[ ("fast_mode", fast); ("ultrafast_mode", ultrafast) ] ())
              ()
          in
          let read = R.requirements_read service.G.requirements in
          read.R.supports_independent_speed_modes = Some true
          && at (Option.get read.R.requirements) [ "featureRequirements" ]
             = Some
                 (obj
                    [
                      ("fast_mode", J.Bool fast);
                      ("ultrafast_mode", J.Bool ultrafast);
                    ]))
        [ (false, false); (false, true); (true, false); (true, true) ]);
   check "requirements network review domains"
     (let service =
        svc
          ~requirements:
            (req
               ~toml:
                 (obj
                    [
                      ( "experimental_network",
                        obj
                          [
                            ("enabled", J.Bool true);
                            ("allowed_domains", strs [ "**.example.com" ]);
                            ("review_domains", strs [ "review.example.com" ]);
                          ] );
                    ])
               ())
          ()
      in
      let network = Option.get (at (requirements_of service) [ "network" ]) in
      at network [ "enabled" ] = Some (J.Bool true)
      && at network [ "domains" ]
         = Some (obj [ ("**.example.com", str "allow") ])
      && at network [ "reviewDomains" ]
         = Some (strs [ "review.example.com" ])
      && at network [ "allowedDomains" ] = Some (strs [ "**.example.com" ])
      && at network [ "deniedDomains" ] = Some J.Null
      && at network [ "allowLocalBinding" ] = Some J.Null);
   check "managed auth exposed enforced readonly document unchanged"
     (let document =
        "cli_auth_credentials_store = \"file\"\n\
         chatgpt_base_url = \"https://user.example/backend-api/\"\n"
      in
      let service =
        svc ~document
          ~user_config:
            (obj
               [
                 ("cli_auth_credentials_store", str "file");
                 ("chatgpt_base_url", str "https://user.example/backend-api/");
               ])
          ~requirements:
            (R.managed_auth_requirements
               ~cli_auth_credentials_store:"ephemeral"
               ~chatgpt_base_url:"https://managed.example/backend-api/")
          ()
      in
      let requirements = requirements_of service in
      let read =
        R.config_read service ~include_layers:false ~exclude_origins:false
      in
      at requirements [ "cliAuthCredentialsStore" ] = Some (str "ephemeral")
      && at requirements [ "chatgptBaseUrl" ]
         = Some (str "https://managed.example/backend-api/")
      && at read.R.config [ "cli_auth_credentials_store" ]
         = Some (str "ephemeral")
      && at read.R.config [ "chatgpt_base_url" ]
         = Some (str "https://managed.example/backend-api/")
      && List.for_all
           (fun (key_path, value) ->
             R.write_error_code
               (R.value_write service ~file_path:None ~key_path
                  ~value:(Some value) ~strategy:G.Replace
                  ~expected_version:None)
             = Some "configRequirementReadonly")
           [
             ("cli_auth_credentials_store", str "file");
             ("chatgpt_base_url", str "https://user.example/backend-api/");
           ]
      && service.G.document = document);
   check "requirements effective allow local"
     (List.for_all
        (fun (toml, expected) ->
          let service = svc ~requirements:(req ~toml ()) () in
          at (requirements_of service) [ "allowLocal" ]
          = Some (J.Bool expected))
        [
          (obj [ ("allow_local", J.Bool false) ], false);
          (obj [ ("allow_local", J.Bool true) ], true);
          (obj [ ("allow_remote_control", J.Bool false) ], true);
        ]);
   check "requirements remote control and managed hooks"
     (let service =
        svc
          ~requirements:
            (req
               ~toml:
                 (obj
                    [
                      ("allow_remote_control", J.Bool false);
                      ( "hooks",
                        obj
                          [
                            ( "PreToolUse",
                              arr
                                [
                                  obj
                                    [
                                      ("matcher", str "config-read-fixture");
                                      ( "hooks",
                                        arr
                                          [
                                            obj
                                              [
                                                ("type", str "command");
                                                ("command", str "echo managed");
                                                ( "includeWorkspaceRoots",
                                                  J.Bool true );
                                                ( "additionalContextLimit",
                                                  J.int 4096 );
                                                ("onFailure", str "block");
                                              ];
                                            obj
                                              [
                                                ("type", str "mcp_tool");
                                                ("server", str "security");
                                                ("tool", str "scan");
                                                ( "input",
                                                  obj
                                                    [
                                                      ( "path",
                                                        str
                                                          "${tool_input.file_path}"
                                                      );
                                                      ( "metadata",
                                                        obj
                                                          [
                                                            ( "enabled",
                                                              J.Bool true );
                                                            ( "retries",
                                                              J.int 2 );
                                                          ] );
                                                    ] );
                                                ("timeout", J.int 30);
                                                ( "statusMessage",
                                                  str "Scanning file" );
                                                ( "includeWorkspaceRoots",
                                                  J.Bool true );
                                                ( "additionalContextLimit",
                                                  J.int 8000 );
                                                ("onFailure", str "continue");
                                              ];
                                          ] );
                                    ];
                                ] );
                          ] );
                    ])
               ())
          ()
      in
      let requirements = requirements_of service in
      at requirements [ "allowRemoteControl" ] = Some (J.Bool false)
      && (match at requirements [ "hooks"; "preToolUse" ] with
          | Some (J.Array [ group ]) -> (
              match at group [ "hooks" ] with
              | Some (J.Array [ command; mcp ]) ->
                  at command [ "command" ] = Some (str "echo managed")
                  && at command [ "async" ] = Some (J.Bool false)
                  && at command [ "timeoutSec" ] = Some J.Null
                  && at command [ "onFailure" ] = Some (str "block")
                  && at command [ "additionalContextLimit" ]
                     = Some (J.int 4096)
                  && at mcp [ "type" ] = Some (str "mcpTool")
                  && at mcp [ "server" ] = Some (str "security")
                  && at mcp [ "timeoutSec" ] = Some (J.int 30)
                  && at mcp [ "onFailure" ] = Some (str "continue")
                  && at mcp [ "input"; "metadata"; "retries" ]
                     = Some (J.int 2)
              | _ -> false)
          | _ -> false));
   check "requirements browser computer schema"
     (let policy access downloads uploads cdp review persistent lifetime =
        obj
          [
            ("access", str access);
            ("downloads", str downloads);
            ("uploads", str uploads);
            ("full_cdp_access", str cdp);
            ("auto_review", str review);
            ("persistent_approval", J.Bool persistent);
            ("access_approval_lifetime", str lifetime);
          ]
      in
      let service =
        svc
          ~requirements:
            (req
               ~toml:
                 (obj
                    [
                      ("allow_browser_and_computer_use", J.Bool false);
                      ( "browser_use",
                        obj
                          [
                            ("allow_history_access", J.Bool false);
                            ("disable_auto_review", J.Bool true);
                            ( "allow_global_persistent_approval",
                              J.Bool false );
                            ( "extension",
                              obj
                                [
                                  ( "request_headers",
                                    arr
                                      [
                                        obj
                                          [
                                            ("name", str "x-browser-agent");
                                            ( "value",
                                              str "ChatGPT/{{session_id}}" );
                                          ];
                                      ] );
                                ] );
                            ( "default_origin_policy",
                              policy "deny" "allow" "deny" "allow" "deny"
                                false "turn" );
                            ( "origins",
                              obj
                                [
                                  ( "https://example.com",
                                    policy "allow" "deny" "allow" "deny"
                                      "deny" true "thread" );
                                ] );
                          ] );
                      ( "computer_use",
                        obj
                          [
                            ("allow_locked_computer_use", J.Bool false);
                            ("allow_persistent_approval", J.Bool false);
                            ("default_app_access", str "deny");
                            ( "macos",
                              obj
                                [
                                  ( "bundle_ids",
                                    obj [ ("com.apple.Safari", str "allow") ]
                                  );
                                ] );
                            ( "windows",
                              obj
                                [
                                  ( "aumids",
                                    obj
                                      [
                                        ( "Microsoft.Paint_8wekyb3d8bbwe!App",
                                          str "allow" );
                                      ] );
                                  ( "exes",
                                    arr
                                      [
                                        obj
                                          [
                                            ( "publisher_name",
                                              str "CN=Google LLC" );
                                            ( "product_name",
                                              str "Google Chrome" );
                                            ("binary_name", str "chrome.exe");
                                            ("access", str "deny");
                                          ];
                                      ] );
                                ] );
                          ] );
                    ])
               ())
          ()
      in
      let requirements = requirements_of service in
      let browser = Option.get (at requirements [ "browserUse" ]) in
      let computer = Option.get (at requirements [ "computerUse" ]) in
      at requirements [ "allowBrowserAndComputerUse" ] = Some (J.Bool false)
      && at browser [ "allowHistoryAccess" ] = Some (J.Bool false)
      && at browser [ "disableAutoReview" ] = Some (J.Bool true)
      && at browser [ "extension"; "requestHeaders" ]
         = Some
             (arr
                [
                  obj
                    [
                      ("name", str "x-browser-agent");
                      ("value", str "ChatGPT/{{session_id}}");
                    ];
                ])
      && at browser [ "defaultOriginPolicy"; "access" ] = Some (str "deny")
      && at browser [ "defaultOriginPolicy"; "fullCdpAccess" ]
         = Some (str "allow")
      && at browser [ "defaultOriginPolicy"; "accessApprovalLifetime" ]
         = Some (str "turn")
      && at browser [ "origins"; "https://example.com"; "persistentApproval" ]
         = Some (J.Bool true)
      && at computer [ "defaultAppAccess" ] = Some (str "deny")
      && at computer [ "macos"; "bundleIds"; "com.apple.Safari" ]
         = Some (str "allow")
      && (match at computer [ "windows"; "exes" ] with
          | Some (J.Array [ exe ]) ->
              at exe [ "binaryName" ] = Some (str "chrome.exe")
              && at exe [ "access" ] = Some (str "deny")
          | _ -> false));
   check "requirements in app updates managed model policy instructions"
     (let service =
        svc
          ~user_config:
            (obj [ ("developer_instructions", str "ordinary instructions") ])
          ~requirements:
            (req
               ~toml:
                 (obj
                    [
                      ( "additional_developer_instructions",
                        str "Follow the managed policy.\nPreserve its formatting."
                      );
                      ( "auto_review",
                        obj
                          [
                            ( "required_on_models",
                              strs [ "gpt-protected"; "gpt-sensitive" ] );
                            ("ignore_rules", strs [ "gpt-protected" ]);
                          ] );
                      ( "models",
                        obj
                          [
                            ( "new_thread",
                              obj
                                [
                                  ("model", str "gpt-managed");
                                  ("model_reasoning_effort", str "medium");
                                  ("service_tier", str "fast");
                                ] );
                          ] );
                    ])
               ~features:[ ("in_app_updates", false) ] ())
          ()
      in
      let requirements = requirements_of service in
      let read =
        R.config_read service ~include_layers:false ~exclude_origins:false
      in
      at requirements [ "featureRequirements"; "in_app_updates" ]
      = Some (J.Bool false)
      && at requirements [ "additionalDeveloperInstructions" ]
         = Some (str "Follow the managed policy.\nPreserve its formatting.")
      && at requirements [ "autoReview"; "requiredOnModels" ]
         = Some (strs [ "gpt-protected"; "gpt-sensitive" ])
      && at requirements [ "autoReview"; "ignoreRules" ]
         = Some (strs [ "gpt-protected" ])
      && at requirements [ "models"; "newThread"; "model" ]
         = Some (str "gpt-managed")
      && at requirements [ "models"; "newThread"; "modelReasoningEffort" ]
         = Some (str "medium")
      && at requirements [ "models"; "newThread"; "serviceTier" ]
         = Some (str "fast")
      && at read.R.config [ "developer_instructions" ]
         = Some (str "ordinary instructions")
      && at read.R.config [ "additional_developer_instructions" ] = None);
   check "config read disables guardian v2 under managed v1"
     (let service =
        svc
          ~user_config:
            (obj [ ("features", obj [ ("guardianv2", J.Bool true) ]) ])
          ~requirements:
            (req
               ~toml:
                 (obj
                    [
                      ( "allowed_approvals_reviewers",
                        strs [ "auto_review" ] );
                    ])
               ())
          ()
      in
      let read =
        R.config_read service ~include_layers:false ~exclude_origins:false
      in
      at read.R.config [ "features"; "guardianv2" ] = Some (J.Bool false));
   check "managed otel tracestate merges protects required only"
     (let service =
        svc
          ~user_config:
            (obj
               [
                 ( "otel",
                   obj
                     [
                       ( "tracestate",
                         obj
                           [
                             ( "vendor",
                               obj
                                 [
                                   ("tenant", str "user");
                                   ("region", str "us");
                                 ] );
                           ] );
                     ] );
               ])
          ~requirements:
            (req
               ~toml:
                 (obj
                    [
                      ( "otel",
                        obj
                          [
                            ( "tracestate",
                              obj
                                [
                                  ( "vendor",
                                    obj [ ("tenant", str "enterprise") ] );
                                ] );
                          ] );
                    ])
               ())
          ()
      in
      let read =
        R.config_read service ~include_layers:false ~exclude_origins:false
      in
      at read.R.config [ "otel"; "tracestate" ]
      = Some
          (obj
             [
               ( "vendor",
                 obj [ ("tenant", str "enterprise"); ("region", str "us") ] );
             ])
      && List.assoc_opt "otel.tracestate.vendor.tenant" read.R.origins = None
      && List.assoc_opt "otel.tracestate.vendor.region" read.R.origins <> None
      && Result.is_ok
           (R.value_write service ~file_path:None
              ~key_path:"otel.tracestate.vendor.region"
              ~value:(Some (str "eu")) ~strategy:G.Replace
              ~expected_version:None)
      && List.for_all
           (fun key_path ->
             R.write_error_code
               (R.value_write service ~file_path:None ~key_path
                  ~value:(Some (str "user")) ~strategy:G.Replace
                  ~expected_version:None)
             = Some "configRequirementReadonly")
           [
             "otel.tracestate.vendor.tenant";
             "otel.tracestate.vendor";
             "otel.tracestate";
           ]
      && at
           (R.config_read service ~include_layers:false ~exclude_origins:false)
             .R.config
           [ "otel"; "tracestate"; "vendor"; "region" ]
         = Some (str "eu"));
   check "config read redacts otel headers effective layers flags"
     (let exporter transport endpoint protocol secret =
        obj
          [
            ( transport,
              obj
                [
                  ("endpoint", str endpoint);
                  ("protocol", str protocol);
                  ("headers", obj [ ("Authorization", str secret) ]);
                ] );
          ]
      in
      let service =
        svc
          ~user_config:
            (obj
               [
                 ( "otel",
                   obj
                     [
                       ( "exporter",
                         exporter "otlp-http" "http://127.0.0.1:1/v1/logs"
                           "json" "logs-secret" );
                       ( "trace_exporter",
                         exporter "otlp-grpc" "http://127.0.0.1:1" "grpc"
                           "traces-secret" );
                       ( "metrics_exporter",
                         exporter "otlp-http" "http://127.0.0.1:1/v1/metrics"
                           "binary" "metrics-secret" );
                     ] );
               ])
          ~session_flags:
            (obj
               [
                 ( "otel",
                   obj
                     [
                       ( "exporter",
                         obj
                           [
                             ( "otlp-http",
                               obj
                                 [
                                   ( "headers",
                                     obj
                                       [ ("Authorization", str "session-secret") ]
                                   );
                                 ] );
                           ] );
                     ] );
               ])
          ()
      in
      let read =
        R.config_read service ~include_layers:true ~exclude_origins:false
      in
      let serialized =
        J.to_string read.R.config
        ^ String.concat ""
            (List.map (fun (_, layer) -> J.to_string layer) read.R.layers)
      in
      let redacted = obj [ ("Authorization", str "[redacted]") ] in
      List.for_all
        (fun (field_name, transport, secret) ->
          at read.R.config [ "otel"; field_name; transport; "headers" ]
          = Some redacted
          && not (G.contains_substring serialized secret))
        [
          ("exporter", "otlp-http", "logs-secret");
          ("trace_exporter", "otlp-grpc", "traces-secret");
          ("metrics_exporter", "otlp-http", "metrics-secret");
        ]
      && (match
            List.find_opt
              (fun (source, _) -> G.source_name source = "sessionFlags")
              read.R.layers
          with
          | Some (_, flags) ->
              at flags [ "otel" ]
              = Some
                  (obj
                     [
                       ( "exporter",
                         obj
                           [
                             ( "otlp-http",
                               obj [ ("headers", redacted) ] );
                           ] );
                     ])
              && not (G.contains_substring serialized "session-secret")
          | None -> false));
   check "config read relative cwd picks up external edits"
     (let ext_model = ref "before" in
      let service =
        svc ~user_config:(obj [ ("model", str "before") ]) ()
      in
      let reload (service : G.service) =
        service.G.user_config <- obj [ ("model", str !ext_model) ]
      in
      let models =
        List.map
          (fun model ->
            ext_model := model;
            let read =
              R.config_read_fresh service ~reload ~include_layers:false
                ~exclude_origins:false ~cwd:(Some ".")
            in
            at read.R.config [ "model" ])
          [ "before"; "after" ]
      in
      models = [ Some (str "before"); Some (str "after") ]);
   check "config read effective layers origins exclude origins"
     (let service =
        svc
          ~user_config:
            (obj
               [
                 ("model", str "gpt-user");
                 ("sandbox_mode", str "workspace-write");
               ])
          ~system_config:(obj [])
          ()
      in
      let read =
        R.config_read service ~include_layers:true ~exclude_origins:false
      in
      let compact =
        R.config_read service ~include_layers:true ~exclude_origins:true
      in
      at read.R.config [ "model" ] = Some (str "gpt-user")
      && origin_name read "model" = Some "user"
      && List.for_all
           (fun (_, source) -> G.source_name source <> "packagedDefaults")
           read.R.origins
      && List.map (fun (source, _) -> G.source_name source) read.R.layers
         = [ "sessionFlags"; "user"; "system" ]
      && (match read.R.layers with
          | (_, flags) :: _ -> flags = R.default_session_flags
          | [] -> false)
      && compact.R.config = read.R.config
      && compact.R.origins = []
      && compact.R.layers = read.R.layers);
   check "config read includes tools with array origins"
     (let service =
        svc
          ~user_config:
            (obj
               [
                 ("model", str "gpt-user");
                 ( "tools",
                   obj
                     [
                       ( "web_search",
                         obj
                           [
                             ("context_size", str "low");
                             ("allowed_domains", strs [ "example.com" ]);
                           ] );
                     ] );
               ])
          ()
      in
      let read =
        R.config_read service ~include_layers:true ~exclude_origins:false
      in
      R.tools_web_search read.R.config
      = Some
          (obj
             [
               ("contextSize", str "low");
               ("allowedDomains", strs [ "example.com" ]);
               ("location", J.Null);
             ])
      && origin_name read "tools.web_search.context_size" = Some "user"
      && origin_name read "tools.web_search.allowed_domains.0" = Some "user");
   check "config read browser computer merge requirements separate"
     (let user =
        obj
          [
            ( "browser_use",
              obj
                [
                  ("allow_history_access", J.Bool true);
                  ( "default_origin_policy",
                    obj [ ("access", str "deny"); ("downloads", str "allow") ]
                  );
                  ( "origins",
                    obj
                      [
                        ( "https://example.com",
                          obj
                            [
                              ("downloads", str "deny");
                              ("uploads", str "allow");
                            ] );
                      ] );
                ] );
            ( "computer_use",
              obj
                [
                  ("default_app_access", str "deny");
                  ( "macos",
                    obj
                      [
                        ( "bundle_ids",
                          obj [ ("com.apple.Safari", str "allow") ] );
                      ] );
                  ( "windows",
                    obj
                      [
                        ( "aumids",
                          obj
                            [
                              ( "Microsoft.Paint_8wekyb3d8bbwe!App",
                                str "deny" );
                            ] );
                        ( "exes",
                          arr
                            [
                              obj
                                [
                                  ("publisher_name", str "CN=Google LLC");
                                  ("product_name", str "Google Chrome");
                                  ("binary_name", str "chrome.exe");
                                  ("access", str "allow");
                                ];
                            ] );
                      ] );
                ] );
          ]
      in
      let project =
        G.make_layer (G.Project "/workspace/.codex")
          (obj
             [
               ( "browser_use",
                 obj
                   [
                     ( "default_origin_policy",
                       obj
                         [
                           ("uploads", str "deny");
                           ("full_cdp_access", str "allow");
                         ] );
                     ( "origins",
                       obj
                         [
                           ( "https://example.com",
                             obj
                               [
                                 ("access", str "allow");
                                 ("full_cdp_access", str "deny");
                               ] );
                         ] );
                   ] );
               ( "computer_use",
                 obj
                   [
                     ( "macos",
                       obj
                         [
                           ( "bundle_ids",
                             obj
                               [
                                 ("com.apple.TextEdit", str "allow");
                                 ("com.apple.Safari", str "deny");
                               ] );
                         ] );
                     ( "windows",
                       obj
                         [
                           ( "aumids",
                             obj
                               [
                                 ( "Microsoft.WindowsCalculator_8wekyb3d8bbwe!App",
                                   str "allow" );
                               ] );
                           ( "exes",
                             arr
                               [
                                 obj
                                   [
                                     ( "publisher_name",
                                       str "CN=Microsoft Corporation" );
                                     ( "product_name",
                                       str "Microsoft Visual Studio Code" );
                                     ("access", str "deny");
                                   ];
                               ] );
                         ] );
                   ] );
             ])
      in
      let service =
        svc ~user_config:user ~project_layers:[ project ]
          ~requirements:
            (req
               ~toml:
                 (obj
                    [
                      ("allow_browser_and_computer_use", J.Bool false);
                      ( "browser_use",
                        obj
                          [
                            ("allow_history_access", J.Bool false);
                            ( "allow_global_persistent_approval",
                              J.Bool false );
                            ( "default_origin_policy",
                              obj [ ("access", str "allow") ] );
                          ] );
                      ( "computer_use",
                        obj [ ("default_app_access", str "allow") ] );
                    ])
               ())
          ()
      in
      let read =
        R.config_read service ~include_layers:false ~exclude_origins:false
      in
      let browser =
        R.browser_config_wire
          (Option.get (at read.R.config [ "browser_use" ]))
      in
      let computer =
        R.computer_config_wire
          (Option.get (at read.R.config [ "computer_use" ]))
      in
      let requirements = requirements_of service in
      at browser [ "allowHistoryAccess" ] = Some (J.Bool true)
      && at browser [ "defaultOriginPolicy"; "access" ] = Some (str "deny")
      && at browser [ "defaultOriginPolicy"; "downloads" ]
         = Some (str "allow")
      && at browser [ "defaultOriginPolicy"; "uploads" ] = Some (str "deny")
      && at browser [ "defaultOriginPolicy"; "fullCdpAccess" ]
         = Some (str "allow")
      && at browser [ "origins"; "https://example.com"; "access" ]
         = Some (str "allow")
      && at browser [ "origins"; "https://example.com"; "downloads" ]
         = Some (str "deny")
      && at computer [ "defaultAppAccess" ] = Some (str "deny")
      && at computer [ "macos"; "bundleIds"; "com.apple.Safari" ]
         = Some (str "deny")
      && at computer [ "macos"; "bundleIds"; "com.apple.TextEdit" ]
         = Some (str "allow")
      && (match at computer [ "windows"; "exes" ] with
          | Some (J.Array [ exe ]) ->
              at exe [ "productName" ]
              = Some (str "Microsoft Visual Studio Code")
              && at exe [ "binaryName" ] = Some J.Null
          | _ -> false)
      && origin_name read "browser_use.default_origin_policy.access"
         = Some "user"
      && origin_name read "browser_use.default_origin_policy.full_cdp_access"
         = Some "project"
      && origin_name read "browser_use.allow_history_access" = Some "user"
      && origin_name read "computer_use.windows.exes.0.access"
         = Some "project"
      && at requirements [ "allowBrowserAndComputerUse" ]
         = Some (J.Bool false)
      && at requirements [ "browserUse"; "allowHistoryAccess" ]
         = Some (J.Bool false)
      && at requirements [ "computerUse"; "defaultAppAccess" ]
         = Some (str "allow"));
   check "config read forced workspace legacy and list"
     (R.forced_workspace_ids
        (obj
           [
             ( "forced_chatgpt_workspace_id",
               str "123e4567-e89b-42d3-a456-426614174000" );
           ])
      = Some (R.Single "123e4567-e89b-42d3-a456-426614174000")
     && R.forced_workspace_ids
          (obj
             [
               ( "forced_chatgpt_workspace_id",
                 strs
                   [
                     "123e4567-e89b-42d3-a456-426614174000";
                     "123e4567-e89b-42d3-a456-426614174001";
                   ] );
             ])
        = Some
            (R.Multiple
               [
                 "123e4567-e89b-42d3-a456-426614174000";
                 "123e4567-e89b-42d3-a456-426614174001";
               ]));
   check "config read nested web search and bool ignored"
     (R.tools_web_search
        (obj
           [
             ("web_search", str "live");
             ( "tools",
               obj
                 [
                   ( "web_search",
                     obj
                       [
                         ("context_size", str "high");
                         ("allowed_domains", strs [ "example.com" ]);
                         ( "location",
                           obj
                             [
                               ("country", str "US");
                               ("city", str "New York");
                               ("timezone", str "America/New_York");
                             ] );
                       ] );
                 ] );
           ])
      = Some
          (obj
             [
               ("contextSize", str "high");
               ("allowedDomains", strs [ "example.com" ]);
               ( "location",
                 obj
                   [
                     ("country", str "US");
                     ("region", J.Null);
                     ("city", str "New York");
                     ("timezone", str "America/New_York");
                   ] );
             ])
     && R.tools_web_search
          (obj [ ("tools", obj [ ("web_search", J.Bool true) ]) ])
        = None);
   check "config read apps defaults links plugin tools origins"
     (let config =
        obj
          [
            ( "apps",
              obj
                [
                  ( "_default",
                    obj
                      [
                        ("approvals_reviewer", str "auto_review");
                        ("default_tools_approval_mode", str "writes");
                      ] );
                  ( "app1",
                    obj
                      [
                        ("enabled", J.Bool false);
                        ("omit_tools_from", strs [ "deferred" ]);
                        ("approvals_reviewer", str "user");
                        ("destructive_enabled", J.Bool false);
                        ("default_tools_approval_mode", str "prompt");
                        ( "tools",
                          obj
                            [
                              ( "list",
                                obj [ ("approvals_reviewer", str "auto_review") ]
                              );
                            ] );
                        ( "links",
                          obj
                            [
                              ( "link_work",
                                obj
                                  [
                                    ( "approvals_reviewer",
                                      str "auto_review" );
                                    ( "default_tools_approval_mode",
                                      str "approve" );
                                  ] );
                              ( "link_personal",
                                obj
                                  [
                                    ( "default_tools_approval_mode",
                                      str "writes" );
                                  ] );
                            ] );
                      ] );
                  ("app_without_links", obj [ ("enabled", J.Bool true) ]);
                  ( "app_with_empty_links",
                    obj
                      [
                        ("omit_tools_from", arr []);
                        ("links", obj []);
                      ] );
                ] );
            ( "plugins",
              obj
                [
                  ( "sample@test",
                    obj
                      [
                        ( "apps",
                          obj
                            [
                              ( "app1",
                                obj
                                  [
                                    ("enabled", J.Bool true);
                                    ( "tools",
                                      obj
                                        [
                                          ( "list",
                                            obj [ ("enabled", J.Bool false) ]
                                          );
                                        ] );
                                  ] );
                            ] );
                      ] );
                ] );
          ]
      in
      let service = svc ~user_config:config () in
      let read =
        R.config_read service ~include_layers:true ~exclude_origins:false
      in
      let apps = Option.get (R.apps_projection read.R.config) in
      at apps [ "default"; "enabled" ] = Some (J.Bool true)
      && at apps [ "default"; "destructiveEnabled" ] = Some (J.Bool true)
      && at apps [ "default"; "openWorldEnabled" ] = Some (J.Bool true)
      && at apps [ "default"; "approvalsReviewer" ] = Some (str "auto_review")
      && at apps [ "apps"; "app1"; "enabled" ] = Some (J.Bool false)
      && at apps [ "apps"; "app1"; "tools"; "list"; "enabled" ]
         = Some (J.Bool false)
      && at apps [ "apps"; "app1"; "tools"; "list"; "approvalsReviewer" ]
         = None
      && at read.R.config
           [ "apps"; "app1"; "tools"; "list"; "approvals_reviewer" ]
         = Some (str "auto_review")
      && at apps [ "apps"; "app1"; "links"; "link_work"; "approvalsReviewer" ]
         = Some (str "auto_review")
      && at apps [ "apps"; "app1"; "links"; "link_personal"; "approvalsReviewer" ]
         = Some J.Null
      && at apps [ "apps"; "app_without_links"; "links" ] = Some J.Null
      && at apps [ "apps"; "app_with_empty_links"; "links" ] = Some (obj [])
      && at apps [ "apps"; "app_with_empty_links"; "enabled" ]
         = Some (J.Bool true)
      && origin_name read "apps._default.approvals_reviewer" = Some "user"
      && origin_name read "apps.app1.enabled" = Some "user"
      && List.assoc_opt "apps.app1.tools.list.enabled" read.R.origins
         = List.assoc_opt "plugins.sample@test.apps.app1.tools.list.enabled"
             read.R.origins);
   check "config read desktop settings"
     (let service =
        svc
          ~user_config:
            (obj
               [
                 ( "desktop",
                   obj
                     [
                       ("appearanceTheme", str "dark");
                       ("selected-avatar-id", str "codex");
                       ( "workspace",
                         obj
                           [
                             ("collapsed", J.Bool true);
                             ("width", J.int 320);
                           ] );
                     ] );
               ])
          ()
      in
      let read =
        R.config_read service ~include_layers:false ~exclude_origins:false
      in
      at read.R.config [ "desktop"; "appearanceTheme" ] = Some (str "dark")
      && at read.R.config [ "desktop"; "selected-avatar-id" ]
         = Some (str "codex")
      && at read.R.config [ "desktop"; "workspace" ]
         = Some (obj [ ("collapsed", J.Bool true); ("width", J.int 320) ]));
   check "config read project layers and managed root markers"
     (let candidate folder config marker =
        {
          R.dot_codex_folder = folder;
          R.config;
          R.has_root_marker = marker;
        }
      in
      let ancestor =
        candidate "/workspace/.codex"
          (obj [ ("model_context_window", J.int 32768) ]) true
      in
      let child =
        candidate "/workspace/child/.codex"
          (obj [ ("model_reasoning_effort", str "high") ]) false
      in
      let service =
        svc
          ~user_config:
            (obj
               [
                 ("model", str "gpt-user");
                 ("model_context_window", J.int 16384);
               ])
          ~project_layers:
            (R.select_project_layers ~root_markers:[ ".git" ] ~trusted:true
               [
                 candidate "/workspace/.codex"
                   (obj [ ("model_reasoning_effort", str "high") ]) true;
               ])
          ()
      in
      let read =
        R.config_read service ~include_layers:true ~exclude_origins:false
      in
      let marked =
        R.select_project_layers ~root_markers:[] ~trusted:true
          [ ancestor; child ]
      in
      let service =
        svc
          ~user_config:(obj [ ("model_context_window", J.int 16384) ])
          ~project_layers:marked
          ~managed_config:
            ("/home/test/managed_config.toml",
             obj [ ("project_root_markers", arr []) ])
          ()
      in
      let marked_read =
        R.config_read service ~include_layers:true ~exclude_origins:false
      in
      at read.R.config [ "model_reasoning_effort" ] = Some (str "high")
      && origin_name read "model_reasoning_effort" = Some "project"
      && List.length marked = 1
      && at marked_read.R.config [ "project_root_markers" ] = Some (arr [])
      && at marked_read.R.config [ "model_context_window" ]
         = Some (J.int 16384)
      && at marked_read.R.config [ "model_reasoning_effort" ]
         = Some (str "high")
      && List.filter
           (fun (source, _) -> G.source_name source = "project")
           marked_read.R.layers
         |> List.map snd
         = [ obj [ ("model_reasoning_effort", str "high") ] ]);
   check "config read system managed layer overrides origins"
     (let service =
        svc
          ~user_config:
            (obj
               [
                 ("model", str "gpt-user");
                 ("approval_policy", str "on-request");
                 ("sandbox_mode", str "workspace-write");
                 ( "sandbox_workspace_write",
                   obj
                     [
                       ("writable_roots", strs [ "/user" ]);
                       ("network_access", J.Bool true);
                     ] );
               ])
          ~system_config:(obj [])
          ~managed_config:
            ( "/home/test/managed_config.toml",
              obj
                [
                  ("model", str "gpt-system");
                  ("approval_policy", str "never");
                  ( "sandbox_workspace_write",
                    obj [ ("writable_roots", strs [ "/system" ]) ] );
                ] )
          ()
      in
      let read =
        R.config_read service ~include_layers:true ~exclude_origins:false
      in
      at read.R.config [ "model" ] = Some (str "gpt-system")
      && origin_name read "model" = Some "legacyManagedConfigTomlFromFile"
      && at read.R.config [ "approval_policy" ] = Some (str "never")
      && origin_name read "approval_policy"
         = Some "legacyManagedConfigTomlFromFile"
      && at read.R.config [ "sandbox_mode" ] = Some (str "workspace-write")
      && origin_name read "sandbox_mode" = Some "user"
      && at read.R.config [ "sandbox_workspace_write"; "writable_roots" ]
         = Some (strs [ "/system" ])
      && origin_name read "sandbox_workspace_write.writable_roots.0"
         = Some "legacyManagedConfigTomlFromFile"
      && at read.R.config [ "sandbox_workspace_write"; "network_access" ]
         = Some (J.Bool true)
      && origin_name read "sandbox_workspace_write.network_access"
         = Some "user"
      && List.map (fun (source, _) -> G.source_name source) read.R.layers
         = [
             "legacyManagedConfigTomlFromFile";
             "sessionFlags";
             "user";
             "system";
           ]);
   check "value write replaces despite stale daemon update setting"
     (let service =
        svc ~document:"model = \"gpt-old\"\n"
          ~user_config:
            (obj
               [
                 ("model", str "gpt-old");
                 ( "features",
                   obj [ ("daemon_updates", J.Bool true) ] );
               ])
          ~requirements:(req ~features:[ ("daemon_updates", false) ] ())
          ()
      in
      let expected_version = G.service_version service in
      match
        R.value_write service ~file_path:None ~key_path:"model"
          ~value:(Some (str "gpt-new")) ~strategy:G.Replace
          ~expected_version:(Some expected_version)
      with
      | Ok response ->
          response.G.status = "ok"
          && response.G.file_path = "/home/test/config.toml"
          && response.G.overridden = None
          && at
               (R.config_read service ~include_layers:false
                  ~exclude_origins:false)
                 .R.config
               [ "model" ]
             = Some (str "gpt-new")
      | Error _ -> false);
   check "desktop value and batch writes"
     (let service = svc ~user_config:(obj []) () in
      (match
         R.value_write service ~file_path:None
           ~key_path:"desktop.appearanceTheme" ~value:(Some (str "dark"))
           ~strategy:G.Replace ~expected_version:None
       with
       | Ok response -> response.G.status = "ok"
       | Error _ -> false)
      && at
           (R.config_read service ~include_layers:false ~exclude_origins:false)
             .R.config
           [ "desktop"; "appearanceTheme" ]
         = Some (str "dark")
      && (let service = svc ~user_config:(obj []) () in
          match
            R.batch_write service
              ~file_path:(Some "/home/test/config.toml")
              ~expected_version:None
              [
                ("desktop.selected-avatar-id", Some (str "codex"), G.Replace);
                ( "desktop.workspace",
                  Some
                    (obj
                       [ ("collapsed", J.Bool true); ("width", J.int 320) ]),
                  G.Replace );
              ]
          with
          | Ok response ->
              response.G.status = "ok"
              && at
                   (R.config_read service ~include_layers:false
                      ~exclude_origins:false)
                     .R.config
                   [ "desktop"; "workspace" ]
                 = Some
                     (obj [ ("collapsed", J.Bool true); ("width", J.int 320) ])
          | Error _ -> false));
   check "pipelined read after write sees written value"
     (let service =
        svc ~user_config:(obj [ ("model", str "gpt-old") ]) ()
      in
      match
        R.run_pipeline service
          [
            R.Pipeline_write ("model", Some (str "gpt-new"), G.Replace);
            R.Pipeline_read;
          ]
      with
      | [ `Write (Ok response); `Read read ] ->
          response.G.status = "ok"
          && at read.R.config [ "model" ] = Some (str "gpt-new")
      | _ -> false);
   check "value write rejects version conflict"
     (let service =
        svc ~document:"model = \"gpt-old\"\n"
          ~user_config:(obj [ ("model", str "gpt-old") ]) ()
      in
      R.write_error_code
        (R.value_write service
           ~file_path:(Some "/home/test/config.toml") ~key_path:"model"
           ~value:(Some (str "gpt-new")) ~strategy:G.Replace
           ~expected_version:(Some "sha256:stale"))
      = Some "configVersionConflict");
   check "batch write applies multiple edits"
     (let service = svc ~user_config:(obj []) () in
      match
        R.batch_write service ~file_path:(Some "/home/test/config.toml")
          ~expected_version:None
          [
            ("sandbox_mode", Some (str "workspace-write"), G.Replace);
            ( "sandbox_workspace_write",
              Some
                (obj
                   [
                     ("writable_roots", strs [ "/tmp/writable" ]);
                     ("network_access", J.Bool false);
                   ]),
              G.Replace );
          ]
      with
      | Ok response ->
          let read =
            R.config_read service ~include_layers:false ~exclude_origins:false
          in
          response.G.status = "ok"
          && response.G.file_path = "/home/test/config.toml"
          && at read.R.config [ "sandbox_mode" ]
             = Some (str "workspace-write")
          && at read.R.config [ "sandbox_workspace_write"; "writable_roots" ]
             = Some (strs [ "/tmp/writable" ])
          && at read.R.config [ "sandbox_workspace_write"; "network_access" ]
             = Some (J.Bool false)
      | Error _ -> false);
   check "batch write round trips browser computer config"
     (let service =
        svc
          ~user_config:
            (obj
               [
                 ("model", str "gpt-existing");
                 ( "browser_use",
                   obj
                     [
                       ( "origins",
                         obj
                           [
                             ( "https://stale.example",
                               obj [ ("access", str "deny") ] );
                           ] );
                     ] );
                 ( "computer_use",
                   obj
                     [
                       ( "macos",
                         obj
                           [
                             ( "bundle_ids",
                               obj [ ("com.example.Stale", str "deny") ] );
                           ] );
                       ( "windows",
                         obj
                           [
                             ( "aumids",
                               obj [ ("Stale.App_123!App", str "allow") ] );
                             ( "exes",
                               arr
                                 [
                                   obj
                                     [
                                       ("publisher_name", str "CN=Stale");
                                       ("product_name", str "Stale App");
                                       ("binary_name", str "stale.exe");
                                       ("access", str "deny");
                                     ];
                                 ] );
                           ] );
                     ] );
               ])
          ()
      in
      let policy access downloads uploads cdp =
        obj
          [
            ("access", str access);
            ("downloads", str downloads);
            ("uploads", str uploads);
            ("full_cdp_access", str cdp);
          ]
      in
      match
        R.batch_write service ~file_path:None ~expected_version:None
          [
            ( "browser_use.allow_history_access",
              Some (J.Bool true),
              G.Replace );
            ( "browser_use.default_origin_policy",
              Some (policy "allow" "deny" "allow" "deny"),
              G.Replace );
            ( "browser_use.origins.\"https://example.com\"",
              Some (policy "deny" "allow" "deny" "allow"),
              G.Replace );
            ( "browser_use.origins.\"https://stale.example\"",
              None,
              G.Replace );
            ("computer_use.default_app_access", Some (str "deny"), G.Replace);
            ( "computer_use.macos.bundle_ids.\"com.apple.Safari\"",
              Some (str "allow"),
              G.Replace );
            ( "computer_use.macos.bundle_ids.\"com.example.Stale\"",
              None,
              G.Replace );
            ( "computer_use.windows.aumids.\"Microsoft.Paint_8wekyb3d8bbwe!App\"",
              Some (str "deny"),
              G.Replace );
            ( "computer_use.windows.aumids.\"Stale.App_123!App\"",
              None,
              G.Replace );
            ( "computer_use.windows.exes",
              Some
                (arr
                   [
                     obj
                       [
                         ("publisher_name", str "CN=Google LLC");
                         ("product_name", str "Google Chrome");
                         ("binary_name", str "chrome.exe");
                         ("access", str "allow");
                       ];
                     obj
                       [
                         ( "publisher_name",
                           str "CN=Microsoft Corporation" );
                         ( "product_name",
                           str "Microsoft Visual Studio Code" );
                         ("access", str "deny");
                       ];
                   ]),
              G.Replace );
          ]
      with
      | Ok response ->
          let read =
            R.config_read service ~include_layers:false ~exclude_origins:false
          in
          let browser =
            R.browser_config_wire
              (Option.get (at read.R.config [ "browser_use" ]))
          in
          let computer =
            R.computer_config_wire
              (Option.get (at read.R.config [ "computer_use" ]))
          in
          response.G.status = "ok"
          && response.G.file_path = "/home/test/config.toml"
          && response.G.overridden = None
          && at service.G.user_config [ "model" ] = Some (str "gpt-existing")
          && at browser [ "allowHistoryAccess" ] = Some (J.Bool true)
          && at browser [ "defaultOriginPolicy"; "access" ]
             = Some (str "allow")
          && at browser [ "origins"; "https://example.com"; "access" ]
             = Some (str "deny")
          && at browser [ "origins"; "https://stale.example" ] = None
          && at computer [ "defaultAppAccess" ] = Some (str "deny")
          && at computer [ "macos"; "bundleIds" ]
             = Some (obj [ ("com.apple.Safari", str "allow") ])
          && at computer [ "windows"; "aumids" ]
             = Some
                 (obj
                    [ ("Microsoft.Paint_8wekyb3d8bbwe!App", str "deny") ])
          && (match at computer [ "windows"; "exes" ] with
              | Some (J.Array [ first; second ]) ->
                  at first [ "binaryName" ] = Some (str "chrome.exe")
                  && at second [ "binaryName" ] = Some J.Null
                  && at second [ "access" ] = Some (str "deny")
              | _ -> false)
      | Error _ -> false);
   check "batch write rejects legacy profile tables atomically"
     (let user =
        obj
          [
            ( "profiles",
              obj
                [
                  ( "team.prod",
                    obj [ ("model", str "gpt-5.3-spark") ] );
                ] );
          ]
      in
      let service = svc ~user_config:user () in
      let result =
        R.batch_write service ~file_path:(Some "/home/test/config.toml")
          ~expected_version:None
          [
            ("profiles.\"team.prod\".model", Some (str "gpt-5.5"), G.Replace);
            ("items.sample@catalog.enabled", Some (J.Bool true), G.Replace);
          ]
      in
      R.write_error_code result = Some "configValidationError"
      && G.contains_substring (R.write_error_message result) "`profiles`"
      && service.G.user_config = user);
   check "managed update policy model write all cases"
     (List.for_all
        (fun (local, required) ->
          let service =
            svc
              ~user_config:
                (obj
                   [
                     ( "features",
                       obj [ ("in_app_updates", J.Bool local) ] );
                   ])
              ~requirements:(req ~features:[ ("in_app_updates", required) ] ())
              ()
          in
          let written =
            R.batch_write service ~file_path:None ~expected_version:None
              [
                ("model", Some (str "gpt-new"), G.Upsert);
                ("model_reasoning_effort", Some (str "medium"), G.Upsert);
              ]
          in
          let persisted = service.G.user_config in
          let denied =
            R.value_write service ~file_path:None
              ~key_path:"features.in_app_updates"
              ~value:(Some (J.Bool (not required))) ~strategy:G.Replace
              ~expected_version:None
          in
          (match written with
           | Ok response -> response.G.status = "ok"
           | Error _ -> false)
          && at persisted [ "model" ] = Some (str "gpt-new")
          && at persisted [ "model_reasoning_effort" ] = Some (str "medium")
          && (match R.write_error_code denied with
              | Some ("configRequirementReadonly" | "configValidationError") ->
                  true
              | _ -> false)
          && service.G.user_config = persisted
          && at (requirements_of service)
               [ "featureRequirements"; "in_app_updates" ]
             = Some (J.Bool required))
        [ (false, true); (true, true); (false, false) ]));



  (* deepening round 26: MCP connection-manager normalization,
     startup display, elicitation routing, identity, reconciliation *)
  (let module C =
     Codex_appserver
     .Codex_appserver_mcp_connection_reconciliation_semantics
   in
   let module T =
     Codex_appserver.Codex_appserver_mcp_catalog_tool_semantics
   in
   let tool = C.create_test_tool in
   let normalize ?(prefix = true) ?(non_prefixed = []) tools =
     C.normalize_tools_for_model tools ~prefix_mcp_tool_names:prefix
       ~non_prefixed_servers:non_prefixed ~exposure:C.Legacy
   in
   let names tools = C.model_tool_names tools in
   check_eq "deepening26 modules transcribed" "7"
     (string_of_int (List.length C.transcribed_modules));
   check "normalize short prefix selection raw server global omit"
     (names
        (normalize [ tool "server1" "tool1"; tool "server1" "tool2" ])
      = [ ("mcp__server1", "tool1"); ("mcp__server1", "tool2") ]
     && names
          (normalize
             ~non_prefixed:[ "history"; "notes" ]
             [
               tool "history" "search";
               tool "notes" "read";
               tool "calendar" "list";
             ])
        = [
            ("history", "search");
            ("mcp__calendar", "list");
            ("notes", "read");
          ]
     && names
          (normalize ~non_prefixed:[ "codex_apps" ]
             [
               {
                 (tool "codex_apps" "search") with
                 T.callable_namespace = "codex_apps__calendar";
               };
             ])
        = [ ("codex_apps__calendar", "search") ]
     && names
          (normalize ~prefix:false ~non_prefixed:[ "history" ]
             [ tool "history" "search"; tool "calendar" "list" ])
        = [ ("calendar", "list"); ("history", "search") ]);
   check "normalize duplicated sanitizes hyphenated raw preserved"
     (names
        (normalize
           [ tool "server1" "duplicate_tool";
             tool "server1" "duplicate_tool" ])
      = [ ("mcp__server1", "duplicate_tool") ]
     &&
     let normalized = normalize [ tool "server.one" "tool.two-three" ] in
     List.length normalized = 1
     &&
     let t = List.hd normalized in
     (t.T.callable_namespace, t.T.callable_name)
     = ("mcp__server_one", "tool_two_three")
     && t.T.server_name = "server.one"
     && t.T.raw_tool_name = "tool.two-three"
     && C.is_code_mode_compatible_tool_name
          (t.T.callable_namespace, t.T.callable_name)
     &&
     let normalized =
       normalize [ tool "music-studio" "get-strudel-guide" ]
     in
     let t = List.hd normalized in
     (t.T.callable_namespace, t.T.callable_name)
     = ("mcp__music_studio", "get_strudel_guide")
     && t.T.raw_tool_name = "get-strudel-guide");
   check "normalize length boundaries and long names same server"
     (List.for_all
        (fun total_len ->
          let tool_name = String.make (total_len - 17) 'a' in
          let normalized =
            normalize [ tool "codex_apps" tool_name ]
          in
          let t = List.hd normalized in
          C.model_tool_name_len
            (t.T.callable_namespace, t.T.callable_name)
          = 128
          && t.T.callable_namespace = "mcp__codex_apps"
          && if total_len = 128 then t.T.callable_name = tool_name
             else t.T.callable_name <> tool_name)
        [ 128; 129 ]
     &&
     let normalized =
       normalize
         [
           tool "my_server" (String.make 128 'a');
           tool "my_server" (String.make 128 'b');
         ]
     in
     List.length normalized = 2
     && List.for_all
          (fun (t : T.tool_info) ->
            C.model_tool_name_len
              (t.T.callable_namespace, t.T.callable_name)
            = 128
            && t.T.callable_namespace = "mcp__my_server"
            && C.is_code_mode_compatible_tool_name
                 (t.T.callable_namespace, t.T.callable_name))
          normalized);
   check "normalize disambiguates namespace and tool collisions"
     (let normalized =
        normalize
          [
            tool "basic-server" "lookup";
            tool "basic_server" "query";
            tool "npm:@scope/package.name" "lookup";
            tool "npm__scope_package_name" "lookup";
          ]
      in
      List.length normalized = 4
      && List.length
           (List.sort_uniq compare
              (List.map
                 (fun (t : T.tool_info) -> t.T.callable_namespace)
                 normalized))
         = 4
      && List.sort compare
           (List.map (fun (t : T.tool_info) -> t.T.server_name) normalized)
         = [
             "basic-server";
             "basic_server";
             "npm:@scope/package.name";
             "npm__scope_package_name";
           ]
      && List.for_all
           (fun (t : T.tool_info) ->
             C.is_code_mode_compatible_tool_name
               (t.T.callable_namespace, t.T.callable_name))
           normalized
     &&
     let normalized =
       normalize [ tool "server" "tool-name"; tool "server" "tool_name" ]
     in
     List.length normalized = 2
     && List.sort compare
          (List.map (fun (t : T.tool_info) -> t.T.raw_tool_name) normalized)
        = [ "tool-name"; "tool_name" ]
     && List.length
          (List.sort_uniq compare
             (List.map
                (fun (t : T.tool_info) -> t.T.callable_name)
                normalized))
        = 2);
   check "widget resource requires opening link on current action"
     (let meta accounts =
        Some
          (J.Object
             [
               ("link_id", J.String "personal");
               ( "link_accounts",
                 J.Array
                   (List.map
                      (fun id ->
                        J.Object [ ("link_id", J.String id) ])
                      accounts) );
               ( "_codex_apps",
                 J.Object
                   [ ("requires_explicit_link_id", J.Bool true) ] );
             ])
      in
      let widget accounts =
        { (tool "codex_apps" "open") with T.meta = meta accounts }
      in
      C.tool_allows_resource_link (widget [ "personal"; "work" ])
        (Some "work")
      && not
           (C.tool_allows_resource_link
              (widget [ "personal"; "work" ]) None)
      && not
           (C.tool_allows_resource_link (widget [ "personal" ])
              (Some "work"))
      && C.tool_allows_resource_link (widget [ "personal" ])
           (Some "personal"));
   check "elicitation capability shapes"
     (C.elicitation_capability_to_json
        C.elicitation_capability_default
      = J.Object []
     && C.elicitation_capability_to_json { C.form = true; url = true }
        = J.Object [ ("form", J.Object []); ("url", J.Object []) ]);
   check "mcp init error github pat and generic"
     (C.mcp_init_error_display "github"
        (Some (C.http_config "https://api.githubcopilot.com/mcp/"))
        (C.startup_error_of_message "OAuth is unsupported") None
      = "GitHub MCP does not support OAuth. Log in by adding a \
         personal access token \
         (https://github.com/settings/personal-access-tokens) to \
         your environment and config.toml:\n\
         [mcp_servers.github]\n\
         bearer_token_env_var = CODEX_GITHUB_PERSONAL_ACCESS_TOKEN"
     && C.mcp_init_error_display "custom"
          (Some
             (C.http_config ~bearer_token_env_var:"TOKEN"
                "https://example.com"))
          (C.startup_error_of_message "boom") None
        = "MCP client for `custom` failed to start: MCP startup \
           failed: boom"
     && not
          (C.should_share_codex_apps_tools_cache "codex_apps"
             ~uses_env_bearer_token:true)
     && C.should_share_codex_apps_tools_cache "codex_apps"
          ~uses_env_bearer_token:false);
   check "mcp init error login and reauthentication hints"
     (let executor =
        C.http_config ~environment_id:"executor-1"
          "https://example.com/mcp"
      in
      let errors =
        [
          C.startup_error_of_message "Auth required for server";
          {
            (C.startup_error_of_message
               "OAuth refresh token was rejected: invalid_grant")
            with
            C.authentication_required = true;
          };
        ]
      in
      List.for_all
        (fun error ->
          C.mcp_init_error_display "example" None error None
          = "The example MCP server is not logged in. Run `codex \
             mcp login example`."
          && C.mcp_init_error_display "example" (Some executor)
               error None
             = "The example MCP server is not logged in. Use your \
                client's MCP OAuth sign-in flow.")
        errors
     &&
     let error =
       {
         (C.startup_error_of_message "authorization required")
         with
         C.authentication_required = true;
       }
     in
     C.mcp_init_error_display "example" None error
       (Some C.Reauthentication_required)
     = "The example MCP server requires OAuth reauthentication. \
        Run `codex mcp login example`."
     && C.mcp_init_error_display "example"
          (Some
             (C.http_config ~environment_id:"executor-1"
                "https://example.com/mcp"))
          error (Some C.Reauthentication_required)
        = "The example MCP server requires OAuth \
           reauthentication. Use your client's MCP OAuth sign-in \
           flow.");
   check "mcp init error quotes names and timeout hint"
     (let github =
        C.http_config "https://api.githubcopilot.com/mcp/"
      in
      let error = C.startup_error_of_message "request timed out" in
      let displays =
        List.concat_map
          (fun server_name ->
            List.map
              (fun config ->
                C.mcp_init_error_display server_name config error None)
              [ None; Some github ])
          [ "npm:@scope/package.name"; "server.name" ]
      in
      String.concat "\n\n" displays
      = "MCP client for `npm:@scope/package.name` timed out after \
         30 seconds. Add or adjust `startup_timeout_sec` in your \
         config.toml:\n\
         [mcp_servers.\"npm:@scope/package.name\"]\n\
         startup_timeout_sec = XX\n\n\
         GitHub MCP does not support OAuth. Log in by adding a \
         personal access token \
         (https://github.com/settings/personal-access-tokens) to \
         your environment and config.toml:\n\
         [mcp_servers.\"npm:@scope/package.name\"]\n\
         bearer_token_env_var = CODEX_GITHUB_PERSONAL_ACCESS_TOKEN\n\n\
         MCP client for `server.name` timed out after 30 seconds. \
         Add or adjust `startup_timeout_sec` in your config.toml:\n\
         [mcp_servers.\"server.name\"]\n\
         startup_timeout_sec = XX\n\n\
         GitHub MCP does not support OAuth. Log in by adding a \
         personal access token \
         (https://github.com/settings/personal-access-tokens) to \
         your environment and config.toml:\n\
         [mcp_servers.\"server.name\"]\n\
         bearer_token_env_var = CODEX_GITHUB_PERSONAL_ACCESS_TOKEN"
     && List.for_all
          (fun message ->
            C.mcp_init_error_display "slow" None
              (C.startup_error_of_message message) None
            = "MCP client for `slow` timed out after 30 seconds. \
               Add or adjust `startup_timeout_sec` in your \
               config.toml:\n\
               [mcp_servers.slow]\n\
               startup_timeout_sec = XX")
          [ "request timed out";
            "MCP client startup timed out after 30s" ]);
   check "mcp startup failure reason table"
     (List.for_all
        (fun (auth_state, required, expected) ->
          let error =
            {
              (C.startup_error_of_message "startup failed") with
              C.authentication_required = required;
            }
          in
          C.mcp_startup_failure_reason auth_state error = expected)
        [
          ( Some (C.Logged_out C.Reauthentication),
            true,
            Some C.Reauthentication_required );
          (Some (C.Logged_out C.Reauthentication), false, None);
          (Some (C.Logged_out C.Login), true, None);
          (Some C.Unsupported, true, None);
          (Some C.Bearer_token, true, None);
          (Some C.OAuth_state, true, Some C.Reauthentication_required);
          (Some C.OAuth_state, false, None);
          (None, true, None);
        ]);
   check "elicitation granular policy"
     (let granular =
        C.Granular
          {
            C.sandbox_approval = true;
            rules = true;
            skill_approval = true;
            request_permissions = true;
            mcp_elicitations = false;
          }
      in
      not (C.elicitation_is_rejected_by_policy C.On_request)
      && not (C.elicitation_is_rejected_by_policy C.Unless_trusted)
      && C.elicitation_is_rejected_by_policy granular
      && C.elicitation_is_rejected_by_policy C.Never);
   let elicitation_setup ?(full_access = false) ?reviewer
       approval_policy permission_profile =
     let router = C.elicitation_router_new () in
     if full_access then C.router_enable_full_access_form_input router;
     let manager =
       C.elicitation_manager_new ~router
         ~authority:
           {
             C.approval_policy;
             permission_profile;
             servers = [ "server" ];
             reviewer;
           }
     in
     let events = ref [] in
     let sender =
       C.make_sender manager ~server_name:"server"
         ~channel:(Some events)
     in
     (router, manager, events, sender)
   in
   let form ?meta requested_properties : C.elicitation_form =
     { C.meta; message = "What should I say?"; requested_properties }
   in
   let immediate = function
     | C.Immediate response -> Some response
     | C.Surfaced _ -> None
   in
   let declining_reviewer () : C.reviewer =
     { C.calls = 0; respond = (fun _ -> Some C.decline_response) }
   in
   check "disabled permissions auto accept only empty form"
     (let _, _, _, sender =
        elicitation_setup C.Never C.Disabled
      in
      immediate (sender (form []))
      = Some
          {
            C.action = C.Accept;
            content = Some (J.Object []);
            meta = None;
          }
      && immediate (sender (form [ "message" ]))
         = Some C.decline_response);
   check "tool suggestion declined before review, approval reviewed"
     (let reviewer = declining_reviewer () in
      let _, _, events, sender =
        elicitation_setup ~full_access:true ~reviewer C.On_request
          C.Disabled
      in
      let suggestion =
        form
          ~meta:
            (J.Object
               [
                 ( "codex_approval_kind",
                   J.String "tool_suggestion" );
               ])
          []
      in
      immediate (sender suggestion) = Some C.decline_response
      && reviewer.C.calls = 0
      && !events = []
      &&
      let approval =
        form
          ~meta:
            (J.Object
               [
                 ("codex_request_type", J.String "approval_request");
                 ("codex_approval_kind", J.String "mcp_tool_call");
                 ("tool_name", J.String "test_tool");
               ])
          []
      in
      immediate (sender approval) = Some C.decline_response
      && reviewer.C.calls = 1
      && !events = []);
   check "disabled permissions surface requested user input"
     (let reviewer = declining_reviewer () in
      let router, _, events, sender =
        elicitation_setup ~full_access:true ~reviewer C.Never
          C.Disabled
      in
      List.for_all
        (fun meta ->
          match sender (form ?meta [ "message" ]) with
          | C.Immediate _ -> false
          | C.Surfaced { event; pending } ->
              let response =
                {
                  C.action = C.Accept;
                  content =
                    Some
                      (J.Object
                         [
                           ( "message",
                             J.String "The actual user response." );
                         ]);
                  meta = None;
                }
              in
              event.C.server_name = "server"
              && event.C.form.C.meta = meta
              && reviewer.C.calls = 0
              && C.router_resolve router ~server_name:"server"
                   ~request_id:event.C.request_id response
                 = Ok ()
              && !pending = Some response)
        [
          None;
          Some
            (J.Object
               [
                 ("origin", J.String "https://example.com");
                 ("persist", J.String "always");
               ]);
        ]
      && List.length !events = 2);
   check "restricted and granular do not surface user input"
     (let reviewer = declining_reviewer () in
      let _, _, events, sender =
        elicitation_setup ~full_access:true ~reviewer C.Never
          C.Disabled
      in
      let approval_meta =
        J.Object
          [
            ("codex_approval_kind", J.String "mcp_tool_call");
            ("connector_id", J.String "browser-use");
            ("tool_name", J.String "access_browser_origin");
          ]
      in
      immediate (sender (form ~meta:approval_meta [ "confirmation" ]))
      = Some C.decline_response
      && reviewer.C.calls = 0
      && !events = []
     &&
     let _, _, events, sender =
       elicitation_setup ~full_access:true C.Never
         C.default_permission_profile
     in
     immediate (sender (form [ "message" ]))
     = Some C.decline_response
     && !events = []
     &&
     let granular =
       C.Granular
         {
           C.sandbox_approval = true;
           rules = true;
           skill_approval = true;
           request_permissions = true;
           mcp_elicitations = false;
         }
     in
     let _, _, events, sender =
       elicitation_setup ~full_access:true granular C.Disabled
     in
     immediate (sender (form [ "message" ]))
     = Some C.decline_response
     && !events = []
     &&
     let router = C.elicitation_router_new () in
     C.router_enable_full_access_form_input router;
     let manager =
       C.elicitation_manager_new ~router
         ~authority:
           {
             C.approval_policy = C.Never;
             permission_profile = C.Disabled;
             servers = [ "server" ];
             reviewer = None;
           }
     in
     let sender =
       C.make_sender manager ~server_name:"server" ~channel:None
     in
     immediate (sender (form [ "message" ]))
     = Some C.decline_response);
   let identity_of ?env_lookup config =
     C.connection_identity_new ~server_name:"docs" ~config
       ~store_mode:"file" ~keyring_backend_kind:"direct"
       ?env_lookup ()
   in
   check "connection identity tracks only active oauth credentials"
     (let oauth client_id client_secret callback_url callback_port :
          C.oauth_config =
        { C.client_id; client_secret; callback_url; callback_port }
      in
      let original_oauth =
        oauth (Some "client") (Some "old-secret")
          (Some "http://127.0.0.1:12799/callback/original")
          (Some 12799)
      in
      List.for_all
        (fun authorization ->
          let config oauth_value =
            C.http_config
              ?http_headers:
                (match authorization with
                | Some value -> Some [ ("Authorization", value) ]
                | None -> None)
              ?oauth:oauth_value "http://127.0.0.1:1"
          in
          let identity oauth_value =
            identity_of ~env_lookup:(fun _ -> None)
              (config oauth_value)
          in
          let original = identity (Some original_oauth) in
          C.has_same_connection_config original
            (identity (Some original_oauth))
          && List.for_all
               (fun changed ->
                 C.has_same_connection_config original
                   (identity (Some changed))
                 = (authorization <> None))
               [
                 { original_oauth with
                   C.client_secret = Some "new-secret" };
                 { original_oauth with
                   C.client_id = Some "new-client" };
               ]
          && List.for_all
               (fun changed ->
                 C.has_same_connection_config original
                   (identity (Some changed)))
               [
                 {
                   original_oauth with
                   C.callback_url =
                     Some
                       "http://127.0.0.1:12799/callback/changed";
                 };
                 { original_oauth with C.callback_port = Some 12800 };
               ]
          && C.has_same_connection_config (identity None)
               (identity
                  (Some
                     (oauth None None
                        (Some
                           "http://127.0.0.1:12799/callback/changed")
                        None)))
          && C.has_same_connection_config (identity None)
               (identity (Some (oauth None None None (Some 12800)))))
        [ None; Some "Bearer token" ]);
   check "connection identity uses effective authorization headers"
     (let env_lookup = function
        | "PATH" -> Some "/usr/bin"
        | _ -> None
      in
      List.for_all
        (fun (static_header, environment_header, has_authorization) ->
          let config =
            C.http_config
              ?http_headers:
                (match static_header with
                | Some value -> Some [ ("aUtHoRiZaTiOn", value) ]
                | None -> None)
              ?env_http_headers:
                (match environment_header with
                | Some value -> Some [ ("aUtHoRiZaTiOn", value) ]
                | None -> None)
              "http://127.0.0.1:1"
          in
          let identity keyring refresh =
            C.connection_identity_new ~server_name:"docs" ~config
              ~store_mode:"file" ~keyring_backend_kind:keyring
              ~oauth_refresh_mode:refresh ~env_lookup ()
          in
          C.has_same_connection_config
            (identity "direct" "legacy")
            (identity "secrets" "legacy")
          = has_authorization
          && C.has_same_connection_config
               (identity "direct" "legacy")
               (identity "direct" "coordinated")
             = has_authorization)
        [
          (Some "Bearer token", None, true);
          (Some "invalid\nheader", None, false);
          (None, Some "PATH", true);
          (None, Some "CODEX_TEST_UNSET_MCP_AUTHORIZATION", false);
          (None, None, false);
        ]);
   check "connection identity distinguishes accounts and agent record"
     (let config =
        C.http_config
          ~bearer_token_env_var:"CODEX_MCP_REUSE_TEST_TOKEN"
          "http://127.0.0.1:1"
      in
      let identity auth =
        C.connection_identity_new ~server_name:"docs" ~config
          ~runtime_auth_provider:"provider" ~runtime_auth:auth ()
      in
      let external_auth account_id =
        C.External_chatgpt
          {
            token = "shared-token";
            account_id;
            chatgpt_user_id = None;
            fedramp = false;
          }
      in
      C.runtime_auth_equal (external_auth "account-a")
        (external_auth "account-b")
      && not
           (C.has_same_connection_config
              (identity (external_auth "account-a"))
              (identity (external_auth "account-b")))
     &&
     let record : C.agent_identity_record =
       {
         C.agent_runtime_id = "agent-a";
         account_id = "account-a";
         chatgpt_user_id = "user-a";
         email = Some "agent@example.com";
         plan_type = "plus";
         fedramp = false;
         task_id = Some "task-a";
       }
     in
     let config =
       C.http_config
         ~bearer_token_env_var:"CODEX_MCP_REUSE_TEST_TOKEN"
         "http://127.0.0.1:1"
     in
     let identity auth =
       C.connection_identity_new ~server_name:"codex_apps" ~config
         ~runtime_auth_provider:"provider" ~runtime_auth:auth ()
     in
     let previous = identity (C.Agent_identity record) in
     List.for_all
       (fun changed ->
         C.runtime_auth_equal (C.Agent_identity record)
           (C.Agent_identity changed)
         && not
              (C.has_same_connection_config previous
                 (identity (C.Agent_identity changed))))
       [
         { record with C.account_id = "account-b" };
         { record with C.chatgpt_user_id = "user-b" };
         { record with C.fedramp = true };
         { record with C.agent_runtime_id = "agent-b" };
         { record with C.task_id = Some "task-b" };
       ]);
   let reusable_config url =
     C.http_config
       ~bearer_token_env_var:"CODEX_MCP_REUSE_TEST_TOKEN" url
   in
   let manager_with_ready ?host_plugin_root config tools :
       C.connection_set =
     let identity =
       C.connection_identity_new ~server_name:"docs" ~config
         ?host_plugin_root ()
     in
     let connection =
       C.connection_new ~identity:(Some identity)
         ~client_state:(C.Ready C.Legacy_mode)
         ~startup_timeout_sec:30 ~tools
     in
     let router = C.elicitation_router_new () in
     C.router_enable_full_access_form_input router;
     let manager =
       C.elicitation_manager_new ~router
         ~authority:
           {
             C.approval_policy = C.On_request;
             permission_profile = C.default_permission_profile;
             servers = [ "docs" ];
             reviewer = None;
           }
     in
     {
       C.servers =
         [
           ( "docs",
             {
               C.connection;
               protocol_mode = C.Legacy_mode;
               tool_filter = C.tool_filter_of_config config;
               default_tools_approval_mode =
                 C.approval_mode_of_config config;
               catalog_item_limit = 0;
               refresh_tool_list = true;
             } );
         ];
       elicitation = manager;
     }
   in
   let connection_of set =
     (List.assoc "docs" set.C.servers).C.connection
   in
   check "reconciliation reuses unchanged ready and pending"
     (let config = reusable_config "http://127.0.0.1:1" in
      let previous =
        manager_with_ready config [ tool "docs" "search" ]
      in
      let reconciled =
        C.reconcile_server ~previous ~server_name:"docs" ~config ()
      in
      C.shares_connection previous reconciled "docs"
      && names (C.list_all_tools reconciled "docs")
         = [ ("mcp__docs", "search") ]
     &&
     let config = reusable_config "http://127.0.0.1:1" in
     let previous =
       manager_with_ready config
         [ tool "docs" "search"; tool "docs" "write" ]
     in
     (connection_of previous).C.client_state <- C.Pending;
     let config =
       {
         config with
         C.enabled_tools = Some [ "search" ];
         startup_timeout_sec = Some 30;
       }
     in
     let reconciled =
       C.reconcile_server ~previous ~server_name:"docs" ~config ()
     in
     let shares = C.shares_connection previous reconciled "docs" in
     (connection_of reconciled).C.client_state <-
       C.Ready C.Legacy_mode;
     shares
     && names (C.list_all_tools reconciled "docs")
        = [ ("mcp__docs", "search") ]);
   check "reconciliation cancels reused pending when disabled"
     (let config = reusable_config "http://127.0.0.1:1" in
      let previous =
        manager_with_ready config [ tool "docs" "search" ]
      in
      (connection_of previous).C.client_state <- C.Pending;
      let reused =
        C.reconcile_server ~previous ~server_name:"docs" ~config ()
      in
      let removed =
        C.reconcile_server ~previous:reused ~server_name:"docs"
          ~config:{ config with C.enabled = false } ()
      in
      let shares = C.shares_connection previous reused "docs" in
      let absent = List.assoc_opt "docs" removed.C.servers = None in
      let cancelled_before_drop =
        (connection_of previous).C.cancelled
      in
      C.drop_connection_set previous;
      C.drop_connection_set reused;
      shares && absent && not cancelled_before_drop
      && (connection_of previous).C.cancelled);
   check "reconciliation retries auth failure and replaces closed"
     (let config = reusable_config "http://127.0.0.1:1" in
      let previous = manager_with_ready config [] in
      (connection_of previous).C.client_state <-
        C.Failed
          {
            (C.startup_error_of_message "bearer rejected") with
            C.authentication_required = true;
          };
      let reconciled =
        C.reconcile_server ~previous ~server_name:"docs" ~config ()
      in
      not (C.shares_connection previous reconciled "docs")
     &&
     let config = reusable_config "http://127.0.0.1:1" in
     let previous =
       manager_with_ready config [ tool "docs" "search" ]
     in
     (connection_of previous).C.client_state <-
       C.Closed C.Legacy_mode;
     let reconciled =
       C.reconcile_server ~previous ~server_name:"docs" ~config ()
     in
     not (C.shares_connection previous reconciled "docs"));
   check "reconciliation legacy stdio and protocol mode change"
     (let stdio env : C.server_config =
        {
          (reusable_config "http://127.0.0.1:1") with
          C.transport =
            C.Stdio
              {
                command = "legacy-server";
                args = [];
                env;
                env_vars = [];
                cwd = None;
              };
        }
      in
      let config =
        stdio (Some [ ("CODEX_MCP_PROTOCOL_VERSION", "1999-01-01") ])
      in
      let previous =
        manager_with_ready config [ tool "docs" "search" ]
      in
      C.shares_connection previous
        (C.reconcile_server ~previous ~server_name:"docs" ~config ())
        "docs"
     &&
     let config = stdio None in
     let previous =
       manager_with_ready config [ tool "docs" "search" ]
     in
     C.shares_connection previous
       (C.reconcile_server ~previous ~server_name:"docs" ~config
          ~default_protocol_mode:C.V20260728 ())
       "docs"
     &&
     let config = reusable_config "http://127.0.0.1:1" in
     let previous =
       manager_with_ready config [ tool "docs" "search" ]
     in
     not
       (C.shares_connection previous
          (C.reconcile_server ~previous ~server_name:"docs" ~config
             ~default_protocol_mode:C.V20260728 ())
          "docs"));
   check "reconciliation replaces on auth mode change"
     (let base =
        {
          (reusable_config
             "https://chatgpt.com/backend-api/ps/mcp")
          with
          C.environment_id = "customer-executor";
        }
      in
      let previous =
        manager_with_ready { base with C.auth = C.OAuth }
          [ tool "docs" "search" ]
      in
      let reconciled =
        C.reconcile_server ~previous ~server_name:"docs"
          ~config:{ base with C.auth = C.Chat_gpt } ()
      in
      (match (connection_of reconciled).C.client_state with
      | C.Failed error ->
          error.C.message
          = "executor-owned MCP server `docs` cannot use hosted \
             ChatGPT authentication; configure executor-owned \
             credentials instead"
          && not error.C.authentication_required
      | _ -> false)
      && C.list_all_tools reconciled "docs" = []);
   check "reconciliation reconnects identity and host root change"
     (let config = reusable_config "http://127.0.0.1:1" in
      let with_helper granted =
        C.http_config
          ~bearer_token_env_var:"CODEX_MCP_REUSE_TEST_TOKEN"
          ~http_headers_helper:
            ("helper",
             if granted then Some [ "HTTPS_PROXY" ] else None)
          "http://127.0.0.1:1"
      in
      List.for_all
        (fun (previous_config, next_config) ->
          let previous =
            manager_with_ready previous_config
              [ tool "docs" "search" ]
          in
          not
            (C.shares_connection previous
               (C.reconcile_server ~previous ~server_name:"docs"
                  ~config:next_config ())
               "docs"))
        [
          (config, reusable_config "http://127.0.0.1:2");
          (with_helper true, with_helper false);
        ]
     &&
     let config = reusable_config "http://127.0.0.1:1" in
     let previous =
       manager_with_ready ~host_plugin_root:"file:///plugins/original"
         config [ tool "docs" "search" ]
     in
     let unchanged =
       C.reconcile_server ~previous ~server_name:"docs" ~config
         ~host_plugin_root:"file:///plugins/original" ()
     in
     let replacement =
       C.reconcile_server ~previous:unchanged ~server_name:"docs"
         ~config ~host_plugin_root:"file:///plugins/replacement" ()
     in
     C.shares_connection previous unchanged "docs"
     && not (C.shares_connection unchanged replacement "docs"));
   check "reconciliation updates elicitation policy in place"
     (let config = reusable_config "http://127.0.0.1:1" in
      let previous =
        manager_with_ready config [ tool "docs" "search" ]
      in
      ignore
        (C.elicitation_manager_update previous.C.elicitation
           {
             C.approval_policy = C.Never;
             permission_profile = C.Disabled;
             servers = [ "docs" ];
             reviewer = None;
           });
      let events = ref [] in
      let sender =
        C.make_sender previous.C.elicitation ~server_name:"docs"
          ~channel:(Some events)
      in
      let response =
        {
          C.action = C.Accept;
          content =
            Some (J.Object [ ("message", J.String "continue") ]);
          meta = None;
        }
      in
      let current = ref previous in
      List.for_all
        (fun approval_policy ->
          let reconciled =
            C.reconcile_server ~previous:!current
              ~server_name:"docs" ~config ~approval_policy
              ~permission_profile:C.default_permission_profile ()
          in
          let shares =
            C.shares_connection !current reconciled "docs"
          in
          let authority_ok =
            match !(reconciled.C.elicitation.C.authority) with
            | Some authority ->
                authority.C.approval_policy = approval_policy
                && authority.C.permission_profile
                   = C.default_permission_profile
            | None -> false
          in
          let outcome_ok =
            match sender (form [ "message" ]) with
            | C.Surfaced { event; pending } ->
                approval_policy = C.On_request
                && C.router_resolve previous.C.elicitation.C.router
                     ~server_name:"docs"
                     ~request_id:event.C.request_id response
                   = Ok ()
                && !pending = Some response
            | C.Immediate outcome ->
                approval_policy = C.Never
                && outcome = C.decline_response
          in
          current := reconciled;
          shares && authority_ok && outcome_ok)
        [ C.On_request; C.Never; C.On_request ]);
   check "reconciliation startup timeout and read-only policy"
     (let config = reusable_config "http://127.0.0.1:1" in
      let previous =
        manager_with_ready config [ tool "docs" "search" ]
      in
      let reconciled =
        C.reconcile_server ~previous ~server_name:"docs"
          ~config:{ config with C.startup_timeout_sec = Some 60 }
          ()
      in
      names (C.list_all_tools reconciled "docs")
      = [ ("mcp__docs", "search") ]
     &&
     let config = reusable_config "http://127.0.0.1:1" in
     let previous =
       manager_with_ready config [ tool "docs" "write" ]
     in
     List.for_all
       (fun read_only ->
         C.shares_connection previous
           (C.reconcile_server ~previous ~server_name:"docs" ~config
              ~requires_read_only_mcp_tools:read_only ())
           "docs"
         = not read_only)
       [ false; true ]);
   check "view only changes reuse and preserve old binding"
     (let old_config =
        {
          (reusable_config "http://127.0.0.1:1") with
          C.default_tools_approval_mode = Some "prompt";
        }
      in
      let previous =
        manager_with_ready old_config
          [ tool "docs" "search"; tool "docs" "write" ]
      in
      let old_binding = C.capture_binding previous "docs" in
      let new_config =
        {
          old_config with
          C.enabled_tools = Some [ "search" ];
          default_tools_approval_mode = Some "approve";
        }
      in
      let reconciled =
        C.reconcile_server ~previous ~server_name:"docs"
          ~config:new_config ()
      in
      let new_binding = C.capture_binding reconciled "docs" in
      C.shares_connection previous reconciled "docs"
      && List.sort compare
           (List.map
              (fun (t : T.tool_info) -> t.T.raw_tool_name)
              old_binding.C.tools)
         = [ "search"; "write" ]
      && C.binding_prepare_call old_binding "search" = Some "prompt"
      && List.map
           (fun (t : T.tool_info) -> t.T.raw_tool_name)
           new_binding.C.tools
         = [ "search" ]
      && C.binding_prepare_call new_binding "search"
         = Some "approve"));



  (* deepening round 27: plugin catalog listing source selection,
     scope merge, cache/featured, remote build, installed conflicts *)
  (let module P =
     Codex_appserver.Codex_appserver_plugin_catalog_listing_semantics
   in
   let plan ?(cwds = None) ?(kinds = None) ?(force = false)
       ?(plugins = true) ?(global = true) ?(remote = true)
       ?(errors = 0) ?(remote_feature = true) ?(sharing = true)
       ?(catalog_remote = true) ?(refresh_scopes = false) () =
     P.list_plan ~cwds ~marketplace_kinds:kinds ~force_refetch:force
       ~plugins_enabled:plugins ~global_plugins_enabled:global
       ~remote_plugins_enabled:remote ~load_error_count:errors
       ~remote_plugin_feature:remote_feature
       ~plugin_sharing_feature:sharing ~catalog_remote
       ~cache_refresh_scopes_nonempty:refresh_scopes
   in
   check_eq "deepening27 modules transcribed" "16"
     (string_of_int (List.length P.transcribed_modules));
   check "marketplace kind wires verbatim"
     (List.map P.marketplace_kind_wire P.all_marketplace_kinds
      = [
          "local";
          "vertical";
          "workspace-directory";
          "shared-with-me";
          "created-by-me-remote";
        ]
     && P.marketplace_kind_of_wire "workspace-directory"
        = Some P.Workspace_directory
     && P.marketplace_kind_of_wire "sharedWithMe" = None);
   check "auth backend modes and ensure chatgpt auth"
     (List.map P.uses_codex_backend
        [
          P.Chatgpt;
          P.Chatgpt_auth_tokens;
          P.Headers;
          P.Agent_identity;
          P.Personal_access_token;
          P.Api_key;
          P.Bedrock_api_key;
          P.Bedrock_access_keys;
        ]
      = [ true; true; true; true; true; false; false; false ]
     && P.ensure_chatgpt_auth None = Error P.Auth_required
     && P.ensure_chatgpt_auth (Some P.Api_key)
        = Error P.Unsupported_auth_mode
     && P.ensure_chatgpt_auth (Some P.Chatgpt) = Ok P.Chatgpt);
   check "marketplace sources remote activity and shadowing"
     (let active =
        P.marketplace_sources ~remote_plugin_enabled:true
          ~auth_mode:(Some P.Chatgpt)
      in
      let api =
        P.marketplace_sources ~remote_plugin_enabled:true
          ~auth_mode:(Some P.Api_key)
      in
      let disabled =
        P.marketplace_sources ~remote_plugin_enabled:false
          ~auth_mode:(Some P.Chatgpt)
      in
      active.P.local && active.P.remote && api.P.local && not api.P.remote
      && not disabled.P.remote
      && P.sources_remote_marketplace active
         = Some "openai-curated-remote"
      && P.shadows_installed active "openai-curated"
      && P.shadows_installed active "openai-api-curated"
      && not (P.shadows_installed active "openai-curated-remote")
      && P.shadows_installed api "openai-curated-remote"
      && not (P.shadows_installed api "openai-curated")
      && P.curated_sync api && not (P.curated_sync active)
      && not (P.list_include_openai_curated active)
      && P.list_include_openai_curated api
      && P.installed_include_openai_curated);
   check "target curated marketplace by auth"
     (P.target_curated_marketplace (Some P.Chatgpt)
      = P.Open_ai_with_remote
     && P.target_curated_marketplace (Some P.Api_key) = P.Open_ai_api
     && P.target_curated_marketplace (Some P.Bedrock_api_key)
        = P.Open_ai_api
     && P.target_curated_marketplace None = P.Open_ai_api
     && P.target_curated_marketplace_name P.Open_ai_api
        = "openai-api-curated"
     && P.target_curated_marketplace_name P.Open_ai_with_remote
        = "openai-curated");
   check "marketplace roots sorted deduped"
     (P.marketplace_roots ~additional:[ "/b"; "/a" ]
        ~installed:[ "/a"; "/c" ] ~curated:(Some "/curated")
      = [ "/a"; "/b"; "/c"; "/curated" ]
     && P.marketplace_roots ~additional:[] ~installed:[] ~curated:None
        = []);
   check "list plan defaults global remote and local"
     (let p = plan () in
      p.P.kinds = [ P.Local ] && not p.P.explicit_kinds && p.P.include_local
      && p.P.include_global_remote
      && p.P.remote_sources = [ P.Source_global ]
      && p.P.cache_mode = P.Prefer_cache && p.P.background_tasks
      && not p.P.short_circuit_empty);
   check "list plan explicit kinds suppress global remote"
     (let p =
        plan
          ~kinds:
            (Some
               [
                 P.Workspace_directory;
                 P.Shared_with_me;
                 P.Created_by_me_remote;
               ])
          ()
      in
      p.P.explicit_kinds && not p.P.include_local
      && not p.P.include_global_remote && p.P.include_workspace_directory
      && p.P.remote_sources
         = [
             P.Source_global;
             P.Source_created_by_me;
             P.Source_workspace_directory;
             P.Source_shared_with_me;
           ]);
   check "list plan sharing and remote gates"
     (let no_sharing =
        plan ~kinds:(Some [ P.Shared_with_me ]) ~sharing:false ()
      in
      let remote_off =
        plan ~kinds:(Some [ P.Created_by_me_remote; P.Workspace_directory ])
          ~remote:false ~catalog_remote:false ()
      in
      no_sharing.P.include_shared_with_me
      && no_sharing.P.remote_sources = [ P.Source_global ]
      && not remote_off.P.include_created_by_me_remote
      && remote_off.P.include_workspace_directory
      && remote_off.P.remote_sources = [ P.Source_workspace_directory ]);
   check "list plan vertical fetch only while remote feature off"
     ((plan ~kinds:(Some [ P.Vertical ]) ~remote_feature:false ())
        .P.vertical_collection_fetch
     && not
          (plan ~kinds:(Some [ P.Vertical ]) ~remote_feature:true ())
            .P.vertical_collection_fetch
     && not (plan ~kinds:(Some [ P.Local ]) ~remote_feature:false ())
              .P.vertical_collection_fetch);
   check "list plan disabled short circuit and load errors"
     ((plan ~plugins:false ~global:false ~remote:false ()).P.short_circuit_empty
     && not
          (plan ~plugins:false ~global:false ~remote:false ~errors:1 ())
            .P.short_circuit_empty);
   check "force refetch outcome local only"
     (P.force_refetch_outcome ~include_local:true ~force_refetch:true
        ~refreshed:true
      = P.Refresh_with_change_hook
     && P.force_refetch_outcome ~include_local:true ~force_refetch:true
          ~refreshed:false
        = P.Refresh_without_change_hook
     && P.force_refetch_outcome ~include_local:false ~force_refetch:true
          ~refreshed:true
        = P.No_refresh
     && (plan ~force:true ()).P.cache_mode = P.Force_refetch);
   check "fetch error outcomes explicit versus implicit"
     (P.vertical_fetch_error_outcome ~explicit_kinds:true
        P.Fetch_unsupported_auth_mode
      = P.Swallow_local_only
     && P.vertical_fetch_error_outcome ~explicit_kinds:true
          P.Fetch_auth_required
        = P.Propagate "list OpenAI Curated remote plugin catalog"
     && P.vertical_fetch_error_outcome ~explicit_kinds:false
          (P.Fetch_other "boom")
        = P.Swallow_local_only
     && P.remote_fetch_error_outcome ~explicit_kinds:true
          P.Fetch_unsupported_auth_mode
        = P.Propagate "list remote plugin catalog"
     && P.remote_fetch_error_outcome ~explicit_kinds:false
          P.Fetch_auth_required
        = P.Swallow_local_only);
   check "featured ids gating and error empty"
     (P.featured_plugin_ids ~marketplace_names:[ "openai-curated-remote" ]
        ~fetch_result:(Ok [ "a@openai-curated-remote" ])
      = [ "a@openai-curated-remote" ]
     && P.featured_plugin_ids ~marketplace_names:[ "openai-curated" ]
          ~fetch_result:(Error "auth")
        = []
     && P.featured_plugin_ids ~marketplace_names:[ "workspace-directory" ]
          ~fetch_result:(Ok [ "x" ])
        = []);
   check "catalog config source omitted cwds non project"
     (P.catalog_config_source [] = P.Non_project_config
     && P.catalog_config_source [ "/repo" ] = P.Latest_config
     && P.config_load_concurrency = 5);
   check "context scopes empty cwd and error wording"
     (let global =
        {
          P.cwd = Some "/server";
          plugins_enabled = true;
          remote_plugin_enabled = true;
        }
      in
      let scopes, errors = P.context_scopes ~global ~cwd_outcomes:[] in
      List.length scopes = 1 && (List.hd scopes).P.cwd = None && errors = []
      &&
      let scopes, errors =
        P.context_scopes ~global
          ~cwd_outcomes:
            [
              Ok { global with P.cwd = Some "/a" };
              Error ("/bad", "parse error");
              Ok { global with P.cwd = Some "/b" };
            ]
      in
      List.map (fun s -> s.P.cwd) scopes = [ Some "/a"; Some "/b" ]
      && errors = [ ("/bad", "failed to reload config: parse error") ]);
   check "context gates any scope versus global remote"
     (let global =
        { P.cwd = None; plugins_enabled = false; remote_plugin_enabled = true }
      in
      let project =
        { P.cwd = Some "/r"; plugins_enabled = true; remote_plugin_enabled = true }
      in
      P.context_plugins_enabled ~global [ project ]
      && not (P.context_remote_plugins_enabled ~global)
      && P.context_remote_plugins_enabled
           ~global:{ global with P.plugins_enabled = true });
   check "merged plugin states union enabled wins"
     (let merged =
        P.merge_plugin_states
          [
            { P.installed = [ "a@m" ]; enabled = [ "a@m" ] };
            { P.installed = [ "a@m"; "b@m" ]; enabled = [] };
          ]
      in
      merged.P.installed = [ "a@m"; "b@m" ] && merged.P.enabled = [ "a@m" ]);
   check "configured states and allows plugin default"
     (P.allows_plugin ~explicit_enabled:None ~default_enabled:(Some false)
      = false
     && P.allows_plugin ~explicit_enabled:(Some true)
          ~default_enabled:(Some false)
        = true
     && P.allows_plugin ~explicit_enabled:None ~default_enabled:None = true
     &&
     let states =
       P.configured_plugin_states
         ~configured:
           [ ("a@m", None); ("b@m", Some false); ("c@m", Some true) ]
         ~store_installed:(fun key -> key <> "c@m")
         ~allows:(fun key ->
           P.allows_plugin
             ~explicit_enabled:
               (if key = "a@m" then None else Some true)
             ~default_enabled:(Some false))
     in
     states.P.installed = [ "a@m"; "b@m" ] && states.P.enabled = [ "c@m" ]);
   check "selection first scope precedence and error dedupe"
     (let sel, fresh =
        P.claim_marketplace P.empty_selection ~path:"/m1"
          ~plugin_ids:[ "a@m"; "b@m" ]
      in
      let sel, fresh2 =
        P.claim_marketplace sel ~path:"/m2" ~plugin_ids:[ "b@m"; "c@m" ]
      in
      let _sel, fresh3 =
        P.claim_marketplace sel ~path:"/m1" ~plugin_ids:[ "d@m" ]
      in
      fresh = [ "a@m"; "b@m" ] && fresh2 = [ "c@m" ] && fresh3 = []
      && P.dedupe_load_errors
           [ ("/x", "first"); ("/y", "why"); ("/x", "second") ]
         = [ ("/x", "first"); ("/y", "why") ]);
   check "catalog cache freshness ttl boundaries"
     (P.catalog_cache_ttl_seconds = 10800
     && P.cache_is_fresh ~fetched_at:(Some 1000) ~now:1000
     && P.cache_is_fresh ~fetched_at:(Some 1000) ~now:(1000 + 10800)
     && not (P.cache_is_fresh ~fetched_at:(Some 1000) ~now:(1000 + 10801))
     && not (P.cache_is_fresh ~fetched_at:(Some 1001) ~now:1000)
     && not (P.cache_is_fresh ~fetched_at:None ~now:1000));
   check "catalog cache load decisions by mode"
     (P.cache_load_decision ~mode:P.Force_refetch ~schema_version:1
        ~fetched_at:(Some 1000) ~now:1000
      = P.Cache_miss
     && P.cache_load_decision ~mode:P.Prefer_cache ~schema_version:1
          ~fetched_at:(Some 0) ~now:20000
        = P.Cache_hit_stale_refresh_needed
     && P.cache_load_decision ~mode:P.Prefer_fresh_cache ~schema_version:1
          ~fetched_at:(Some 0) ~now:20000
        = P.Cache_miss
     && P.cache_load_decision ~mode:P.Prefer_cache ~schema_version:2
          ~fetched_at:(Some 1000) ~now:1000
        = P.Cache_miss
     && P.cache_load_decision ~mode:P.Prefer_cache ~schema_version:1
          ~fetched_at:(Some 1000) ~now:1000
        = P.Cache_hit_fresh);
   check "catalog cache key scope and owner rules"
     (P.cache_key_scope P.Global = None
     && P.cache_key_scope P.Workspace = Some P.Workspace
     && P.cache_key_available ~scope:P.Global ~account_id:None
          ~chatgpt_user_id:None
     && not
          (P.cache_key_available ~scope:P.User ~account_id:None
             ~chatgpt_user_id:None)
     && P.cache_key_available ~scope:P.Workspace ~account_id:(Some "acct")
          ~chatgpt_user_id:None
     && P.cache_invalidation_collections P.Global
        = [ None; Some "vertical" ]
     && P.cache_invalidation_collections P.User = [ None ]);
   check "featured cache decision key expiry disabled"
     (let key =
        P.featured_cache_key ~product_sku:None
          ~base_url:"https://example.com///" ~account_id:(Some "a")
          ~chatgpt_user_id:None ~is_workspace_account:false
      in
      key.P.product_sku = "codex" && key.P.base_url = "https://example.com"
      && P.featured_decision ~plugins_enabled:false ~cached_key:(Some key)
           ~cached_expires_at:(Some 200) ~key ~now:100
         = P.Featured_disabled_empty
      && P.featured_decision ~plugins_enabled:true ~cached_key:(Some key)
           ~cached_expires_at:(Some 200) ~key ~now:199
         = P.Featured_cached
      && P.featured_decision ~plugins_enabled:true ~cached_key:(Some key)
           ~cached_expires_at:(Some 200) ~key ~now:200
         = P.Featured_fetch
      && P.featured_expiry ~now:100 = 100 + 10800);
   check "remote scope names canonical and discoverability"
     (P.scope_marketplace_name P.Global = "openai-curated-remote"
     && P.scope_marketplace_name P.User = "created-by-me-remote"
     && P.scope_of_marketplace_name "workspace-shared-with-me-unlisted"
        = Some P.Workspace
     && P.canonical_marketplace_name ~scope:P.Workspace ~plugin_id:"p1"
          ~discoverability:(Some P.Listed)
        = Ok "workspace-directory"
     && P.canonical_marketplace_name ~scope:P.Workspace ~plugin_id:"p1"
          ~discoverability:(Some P.Private)
        = Ok "workspace-shared-with-me"
     && P.canonical_marketplace_name ~scope:P.Workspace ~plugin_id:"p1"
          ~discoverability:None
        = Error "workspace plugin `p1` did not include discoverability");
   check "build remote marketplace merge installed only"
     (let plugin id installed enabled =
        {
          P.id;
          name = id;
          installed;
          enabled;
          discoverability = None;
        }
      in
      let built =
        P.build_remote_marketplace ~name:"openai-curated-remote"
          ~display_name:"OpenAI Curated Remote"
          ~directory:[ plugin "a" false false; plugin "b" false false ]
          ~installed:[ plugin "z" true true; plugin "a" true true ]
          ~include_installed_only:true
      in
      (match built with
      | Some m ->
          List.map (fun p -> (p.P.id, p.P.installed, p.P.enabled)) m.P.plugins
          = [ ("a", true, true); ("b", false, false); ("z", true, true) ]
      | None -> false)
      && P.build_remote_marketplace ~name:"x" ~display_name:"X"
           ~directory:[ plugin "a" false false ]
           ~installed:[ plugin "z" true true ] ~include_installed_only:false
         <> None
      && P.build_remote_marketplace ~name:"x" ~display_name:"X" ~directory:[]
           ~installed:[ plugin "z" true true ] ~include_installed_only:false
         = None);
   check "split shared with me private unlisted listed"
     (let plugin id disc =
        {
          P.id;
          name = id;
          installed = false;
          enabled = true;
          discoverability = Some disc;
        }
      in
      match
        P.split_shared_with_me
          ~shared:
            [ plugin "priv" P.Private; plugin "listed" P.Listed;
              plugin "shared-unlisted" P.Unlisted ]
          ~workspace_installed:
            [
              { (plugin "link" P.Unlisted) with P.installed = true };
              { (plugin "shared-unlisted" P.Unlisted) with
                P.installed = true
              };
              { (plugin "priv" P.Private) with P.installed = true };
            ]
      with
      | Ok (Some private_m, Some unlisted_m) ->
          private_m.P.marketplace_name = "workspace-shared-with-me-private"
          && List.map (fun p -> (p.P.id, p.P.installed)) private_m.P.plugins
             = [
                 ("priv", true);
                 ("shared-unlisted", true);
               ]
          && unlisted_m.P.marketplace_name
             = "workspace-shared-with-me-unlisted"
          && List.map (fun p -> p.P.id) unlisted_m.P.plugins = [ "link" ]
      | _ -> false);
   check "installed visible marketplaces feature gates"
     (P.installed_visible_marketplaces ~catalog_remote:true
        ~remote_plugin_feature:true ~plugin_sharing_feature:true
      = [
          "openai-curated-remote";
          "created-by-me-remote";
          "workspace-directory";
          "workspace-shared-with-me";
          "workspace-shared-with-me-private";
          "workspace-shared-with-me-unlisted";
        ]
     && P.installed_visible_marketplaces ~catalog_remote:false
          ~remote_plugin_feature:false ~plugin_sharing_feature:false
        = [ "workspace-directory" ]
     && P.installed_visible_marketplaces ~catalog_remote:false
          ~remote_plugin_feature:false ~plugin_sharing_feature:true
        = [
            "workspace-directory";
            "workspace-shared-with-me";
            "workspace-shared-with-me-private";
            "workspace-shared-with-me-unlisted";
          ]);
   check "installed filter suggestions drop empty"
     (let plugin name installed =
        {
          P.summary_id = name ^ "@m";
          summary_name = name;
          summary_installed = installed;
          summary_enabled = installed;
        }
      in
      let filtered =
        P.filter_installed_and_suggested
          ~suggestion_names:[ "computer-use" ]
          [
            {
              P.summary_marketplace_name = "openai-api-curated";
              summary_plugins =
                [
                  plugin "linear" true;
                  plugin "computer-use" false;
                  plugin "not-mentioned" false;
                ];
            };
            {
              P.summary_marketplace_name = "empty";
              summary_plugins = [ plugin "other" false ];
            };
          ]
      in
      List.length filtered = 1
      && List.map
           (fun p -> (p.P.summary_name, p.P.summary_installed))
           (List.hd filtered).P.summary_plugins
         = [ ("linear", true); ("computer-use", false) ]);
   check "curated installed conflicts remote wins when active"
     (let plugin name installed =
        {
          P.summary_id = name;
          summary_name = name;
          summary_installed = installed;
          summary_enabled = true;
        }
      in
      let marketplaces =
        [
          {
            P.summary_marketplace_name = "openai-curated";
            summary_plugins = [ plugin "shared" true; plugin "local" true ];
          };
          {
            P.summary_marketplace_name = "openai-curated-remote";
            summary_plugins = [ plugin "shared" true; plugin "remote" false ];
          };
        ]
      in
      let active =
        P.marketplace_sources ~remote_plugin_enabled:true
          ~auth_mode:(Some P.Chatgpt)
      in
      let filtered =
        P.filter_curated_installed_conflicts ~sources:active marketplaces
      in
      List.map
        (fun m ->
          ( m.P.summary_marketplace_name,
            List.map (fun p -> p.P.summary_name) m.P.summary_plugins ))
        filtered
      = [
          ("openai-curated", [ "local" ]);
          ("openai-curated-remote", [ "shared"; "remote" ]);
        ]
      &&
      let api =
        P.marketplace_sources ~remote_plugin_enabled:true
          ~auth_mode:(Some P.Api_key)
      in
      let filtered =
        P.filter_curated_installed_conflicts ~sources:api
          [
            {
              P.summary_marketplace_name = "openai-api-curated";
              summary_plugins = [ plugin "shared" true ];
            };
            {
              P.summary_marketplace_name = "openai-curated-remote";
              summary_plugins = [ plugin "shared" true ];
            };
          ]
      in
      List.map
        (fun m ->
          ( m.P.summary_marketplace_name,
            List.map (fun p -> p.P.summary_name) m.P.summary_plugins ))
        filtered
      = [ ("openai-api-curated", [ "shared" ]) ]);
   check "remote installed outcome cache fetch local only"
     (P.remote_installed_outcome ~cache_hit:true ~fetch_ok:false
      = P.Remote_installed_from_cache
     && P.remote_installed_outcome ~cache_hit:false ~fetch_ok:true
        = P.Remote_installed_fetched
     && P.remote_installed_outcome ~cache_hit:false ~fetch_ok:false
        = P.Remote_installed_local_only
     && P.installed_remote_load ~global_plugins_enabled:true
     && not (P.installed_remote_load ~global_plugins_enabled:false));
   check "summary conversion fixed fields share context"
     (List.mem ("availability", "AVAILABLE") P.configured_summary_fixed_fields
     && P.share_context_remote_id ~source:(P.Source_local "/p")
          ~shared_ids_by_local_path:[ ("/p", "remote-1") ]
        = Some "remote-1"
     && P.share_context_remote_id ~source:P.Source_git
          ~shared_ids_by_local_path:[ ("/p", "remote-1") ]
        = None
     && P.remote_entry_path = None
     && P.remote_summary_enabled ~summary_enabled:true ~policy_allows:false
        = false
     && P.remote_summary_local_version ~installed:false
          ~resolved:(Some "1.0")
        = None
     && P.remote_summary_local_version ~installed:true
          ~resolved:(Some "1.0")
        = Some "1.0");
   check "manifest paths alternate undiscoverable assets"
     (P.marketplace_manifest_relative_paths
      = [
          ".agents/plugins/marketplace.json";
          ".agents/plugins/api_marketplace.json";
          ".claude-plugin/marketplace.json";
          ".cursor-plugin/marketplace.json";
        ]
     && P.listing_keeps_undiscoverable ~manifest_found:false
     && not (P.listing_interface_present ~manifest_found:false)
     && P.absolutize_asset_path ~plugin_root:"/repo/plugins/demo"
          "./assets/icon.png"
        = "/repo/plugins/demo/assets/icon.png"
     && P.absolutize_asset_path ~plugin_root:"/repo/plugins/demo/"
          "assets/logo.png"
        = "/repo/plugins/demo/assets/logo.png"
     && P.absolutize_asset_path ~plugin_root:"/repo" "/abs/icon.png"
        = "/abs/icon.png");
   check "git source interface from cached fallback"
     (P.git_source_interface_source ~installed:true ~materialized:true
        ~fallback_has_metadata:true
      = `Cached_manifest_fallback
     && P.git_source_interface_source ~installed:true ~materialized:true
          ~fallback_has_metadata:false
        = `Installed_manifest
     && P.git_source_interface_source ~installed:false ~materialized:false
          ~fallback_has_metadata:false
        = `Marketplace_manifest);
   check "reserved marketplace spoofing guard"
     (P.is_reserved_marketplace_name "openai-curated"
     && P.is_reserved_marketplace_name "openai-api-curated"
     && P.is_reserved_marketplace_name "openai-curated-remote"
     && P.is_reserved_marketplace_name "workspace-directory"
     && not (P.is_reserved_marketplace_name "codex-curated")
     && not
          (P.marketplace_loadable_from_source ~name:"openai-curated"
             ~managed_name:None)
     && P.marketplace_loadable_from_source ~name:"openai-curated"
          ~managed_name:(Some "openai-curated")
     && P.reserved_load_error "openai-curated"
        = "marketplace `openai-curated` is reserved and cannot be loaded \
           from this source"));


  (* deepening round 28: plugin install/read decision core *)
  (let module I =
     Codex_appserver.Codex_appserver_plugin_install_read_semantics
   in
   check_eq "deepening28 modules transcribed" "14"
     (string_of_int (List.length I.transcribed_modules));
   check "activation policy explicit default legacy"
     (I.allows_plugin ~explicit_enabled:(Some true)
        ~default_enabled:(Some false)
     && not
          (I.allows_plugin ~explicit_enabled:None
             ~default_enabled:(Some false))
     && I.allows_plugin ~explicit_enabled:None ~default_enabled:None
     && not
          (I.allows_plugin ~explicit_enabled:(Some false)
             ~default_enabled:(Some true)));
   check "install source xor and config cwd"
     (I.install_source ~marketplace_path:(Some "/a/marketplace.json")
        ~remote_marketplace_name:None
      = Ok (I.Local_install "/a/marketplace.json")
     && I.install_source ~marketplace_path:None
          ~remote_marketplace_name:(Some "openai-curated-remote")
        = Ok (I.Remote_install "openai-curated-remote")
     && I.install_source ~marketplace_path:None
          ~remote_marketplace_name:None
        = Error
            "plugin/install requires exactly one of marketplacePath \
             or remoteMarketplaceName"
     && I.config_cwd_of_marketplace_path "/a/b/marketplace.json"
        = Some "/a/b");
   check "remote auth setup reload and policy gates"
     (I.remote_auth_setup ~config_reload_ok:false
        ~explicit_enabled:None ~default_enabled:None
      = I.Skip_reload_failed
     && I.remote_auth_setup ~config_reload_ok:true
          ~explicit_enabled:None ~default_enabled:(Some false)
        = I.Skip_policy_disallows
     && I.remote_auth_setup ~config_reload_ok:true
          ~explicit_enabled:(Some true)
          ~default_enabled:(Some false)
        = I.Setup_auth
     && I.remote_auth_setup ~config_reload_ok:true
          ~explicit_enabled:None ~default_enabled:None
        = I.Setup_auth);
   check "remote release validation cases"
     (I.validate_remote_release ~allow_loopback_http:false
        ~release_version:(Some "1.2.3") ~bundle_download_url:None
      = Error I.Missing_bundle_download_url
     && I.validate_remote_release ~allow_loopback_http:false
          ~release_version:(Some "1.2.3")
          ~bundle_download_url:
            (Some "http://127.0.0.1:1/bundles/linear.tar.gz")
        = Error
            (I.Unsupported_bundle_download_url_scheme "http")
     && I.validate_remote_release ~allow_loopback_http:true
          ~release_version:(Some "1.2.3")
          ~bundle_download_url:
            (Some "http://127.0.0.1:1/bundles/linear.tar.gz")
        = Ok ("1.2.3", "http://127.0.0.1:1/bundles/linear.tar.gz")
     && (match
           I.validate_remote_release ~allow_loopback_http:false
             ~release_version:(Some "../1.2.3")
             ~bundle_download_url:
               (Some "https://127.0.0.1:1/bundles/linear.tar.gz")
         with
         | Error (I.Invalid_release_version _) -> true
         | _ -> false)
     && I.validate_remote_release ~allow_loopback_http:false
          ~release_version:(Some "  ") ~bundle_download_url:None
        = Error I.Missing_release_version);
   check "version segment and download bounds"
     (I.validate_plugin_version_segment "1.2.3+build-1" = Ok ()
     && I.validate_plugin_version_segment ".."
        = Error "invalid plugin version: path traversal is not allowed"
     && I.remote_plugin_bundle_error_body_max_bytes = 8192
     && I.effective_download_limit (Some 10) = 10
     && I.effective_download_limit None = 100 * 1024 * 1024
     && String.length
          (I.bounded_error_body
             ~body:(String.make 9000 'x') ~read_error:None)
        = 8192
          + String.length
              "\n[response body truncated after 8192 bytes]"
     && I.download_error_host "https://example.com/x" = "example.com"
     && I.download_error_host "not a url" = "unknown-host");
   check "analytics classification and payload filter"
     (I.plugin_installed_event = "codex_plugin_installed"
     && I.plugin_install_failed_event = "codex_plugin_install_failed"
     && I.marketplace_error_type "InvalidMarketplaceFile"
        = "invalid_marketplace_file"
     && I.plugin_install_error_type ~variant:"Config"
          ~delegated:"unused"
        = "config"
     && I.resolution_failure_plugin_id ~variant:"PluginNotFound"
          ~plugin_name:"demo" ~marketplace_name:"curated"
        = Some "demo@curated"
     && I.resolution_failure_plugin_id
          ~variant:"InvalidMarketplaceFile" ~plugin_name:"demo"
          ~marketplace_name:"curated"
        = None
     && I.remote_failure_tracked "Catalog"
     && I.remote_failure_tracked "Bundle"
     && not (I.remote_failure_tracked "Sync")
     && I.remote_failure_classification ~kind:"DisabledByAdmin"
          ~catalog_error_type:"x" ~bundle_error_type:"y"
        = Some
            ("remote_plugin_not_available", `Fixed "disabled_by_admin")
     && I.analytics_payload_found
          ~event_type:"codex_plugin_install_failed"
          [
            ("GET", "/backend-api/codex/analytics-events/events",
             [ "codex_plugin_install_failed" ]);
            ("POST", "/unrelated", [ "codex_plugin_install_failed" ]);
            ( "POST",
              "/backend-api/codex/analytics-events/events",
              [ "other_event"; "codex_plugin_install_failed" ] );
          ]);
   check "apps needing auth gates and filter"
     (I.apps_enabled_for_auth ~apps_feature:true
        ~has_chatgpt_auth:true
     && not
          (I.apps_enabled_for_auth ~apps_feature:true
             ~has_chatgpt_auth:false)
     && I.apps_needing_auth ~declarations_empty:false
          ~apps_enabled:true ~accessible_result:`Ok
          ~codex_apps_ready:true ~summaries:[ "alpha"; "beta" ]
          ~accessible_ids:[ "beta" ]
        = [ "alpha" ]
     && I.apps_needing_auth ~declarations_empty:false
          ~apps_enabled:true
          ~accessible_result:`Error_cached_fallback
          ~codex_apps_ready:true ~summaries:[ "alpha" ]
          ~accessible_ids:[]
        = []
     && I.apps_needing_auth ~declarations_empty:true
          ~apps_enabled:true ~accessible_result:`Ok
          ~codex_apps_ready:true ~summaries:[ "alpha" ]
          ~accessible_ids:[]
        = []
     && I.remote_apps_source
          ~app_ids_needing_auth:(Some [ "alpha" ]) ~apps_enabled:true
        = I.Remote_ids [ "alpha" ]
     && I.remote_apps_source ~app_ids_needing_auth:(Some [])
          ~apps_enabled:true
        = I.No_apps
     && I.remote_apps_source ~app_ids_needing_auth:None
          ~apps_enabled:false
        = I.Local_declarations);
   check "app summaries batching slug install url"
     (let ids = List.init 250 (fun i -> "app" ^ string_of_int i) in
      List.map List.length
        (I.app_metadata_chunks ~has_auth:true ~apps_enabled:true ids)
      = [ 100; 100; 50 ]
     && I.app_metadata_chunks ~has_auth:true ~apps_enabled:false ids
        = []
     && I.chunk_reads_attempted ~chunk_count:3
          ~failing_chunk:(Some 0)
        = 1
     && I.connector_name_slug "Google Calendar" = "google-calendar"
     && I.connector_name_slug "!!!" = "app"
     && I.connector_install_url
          ~base_url:"https://chatgpt.com/backend-api/"
          ~name:"Google Calendar" ~connector_id:"calendar"
        = "https://chatgpt.com/apps/google-calendar/calendar"
     && (I.app_summary ~base_url:"https://chatgpt.com" ~metadata:None
           ~category:(Some "productivity") "alpha")
          .I.name
        = "alpha");
   check "dual surface and service generated routing"
     (I.apps_route_available (Some I.Chatgpt)
     && not (I.apps_route_available (Some I.Api_key))
     && I.routed_mcp_server_names ~auth_mode:(Some I.Chatgpt)
          ~plugin_active:true ~app_names:[ "alpha" ]
          [ "alpha"; "beta" ]
        = [ "beta" ]
     && I.routed_mcp_server_names ~auth_mode:(Some I.Api_key)
          ~plugin_active:true ~app_names:[ "alpha" ]
          [ "alpha"; "beta" ]
        = [ "alpha"; "beta" ]
     && I.routed_app_names ~auth_mode:(Some I.Api_key) [ "alpha" ]
        = []
     && I.plugin_supports_apps ~agent_plugin_manifest:true
          ~marketplace_name:"openai-curated-remote"
     && not
          (I.plugin_supports_apps ~agent_plugin_manifest:true
             ~marketplace_name:"codex-curated")
     && I.plugin_supports_apps ~agent_plugin_manifest:false
          ~marketplace_name:"codex-curated");
   check "mcp policy and requirements filtering"
     (not
        (I.server_enabled_after_policy ~declared_enabled:true
           ~policy_enabled:(Some true)
           ~has_unsupported_ema_auth:true)
     && I.server_enabled_after_policy ~declared_enabled:false
          ~policy_enabled:(Some true)
          ~has_unsupported_ema_auth:false
     && not
          (I.plugin_requirements_apply ~has_requirements:true
             ~any_mcp_servers_table:false)
     && I.plugin_requirements_apply ~has_requirements:true
          ~any_mcp_servers_table:true
     && I.global_requirements_outcome ~allowed:false
          ~has_upstream_url:false ~denied_by_same_source:false
        = I.Disabled_by_requirements
     && I.global_requirements_outcome ~allowed:true
          ~has_upstream_url:true ~denied_by_same_source:true
        = I.Allowed_reenabled
     && I.empty_allowlist_applied ~allowlist_present:true
          ~allowlist_empty:true
     && not
          (I.empty_allowlist_applied ~allowlist_present:true
             ~allowlist_empty:false));
   check "oauth start decision order"
     (let decide ?(store = I.Store_file) ?(enabled = true)
          ?(ema = false) ?(local = true) ?(runtime = true)
          ?(support = `Supported) () =
        I.oauth_start_decision ~store_mode:store
          ~server_enabled:enabled ~ema_auth:ema
          ~local_environment:local ~runtime_resolved:runtime
          ~login_support:support
      in
      decide () = I.Start_login
      && decide ~store:I.Store_disabled () = I.Skip_store_disabled
      && decide ~enabled:false () = I.Skip_server_disabled
      && decide ~ema:true () = I.Skip_ema_auth
      && decide ~local:false () = I.Skip_unowned_environment
      && decide ~runtime:false () = I.Skip_runtime_unresolved
      && decide ~support:`Unsupported () = I.Skip_unsupported
      && decide ~support:`Unknown () = I.Skip_discovery_unknown
      && I.oauth_login_candidate ~streamable_http:true
           ~has_bearer_token_env_var:false
      && not
           (I.oauth_login_candidate ~streamable_http:true
              ~has_bearer_token_env_var:true)
      && I.plugin_redirect_mode ~agent_plugin_manifest:true
         = I.Agent_plugin_v1_redirect
      && I.plugin_redirect_mode ~agent_plugin_manifest:false
         = I.Legacy_redirect);
   check "oauth scopes precedence and retry"
     (I.resolve_oauth_scopes ~explicit:(Some [ "a" ])
        ~configured:(Some [ "b" ]) ~discovered:(Some [ "c" ])
      = ([ "a" ], I.Explicit)
     && I.resolve_oauth_scopes ~explicit:None
          ~configured:(Some []) ~discovered:(Some [ "c" ])
        = ([], I.Configured)
     && I.resolve_oauth_scopes ~explicit:None ~configured:None
          ~discovered:(Some [ "c" ])
        = ([ "c" ], I.Discovered)
     && I.resolve_oauth_scopes ~explicit:None ~configured:None
          ~discovered:(Some [])
        = ([], I.Empty)
     && I.should_retry_without_scopes ~source:I.Discovered
          ~provider_error:true
     && not
          (I.should_retry_without_scopes ~source:I.Configured
             ~provider_error:true)
     && (I.oauth_completion ~name:"sample-mcp" (Ok ())).I
          .invalidate_runtimes
     && not
          (I.oauth_completion ~name:"sample-mcp" (Error "boom")).I
            .success);
   check "oauth callback resolution modes"
     (I.callback_mode ~iss_supported:true ~has_issuer:true
      = Ok I.Issuer_bound
     && I.callback_mode ~iss_supported:false ~has_issuer:false
        = Ok I.Callback_specific
     && (match I.callback_mode ~iss_supported:true ~has_issuer:false with
         | Error _ -> true
         | Ok _ -> false)
     && I.resolve_oauth_callback
          ~server_callback_url:(Some "http://127.0.0.1/cb/registered")
          ~client_id:(Some "client") ~global_callback_url:None
          ~callback_id:"abc"
        = I.Registered_callback "http://127.0.0.1/cb/registered"
     && I.resolve_oauth_callback ~server_callback_url:None
          ~client_id:None ~global_callback_url:None ~callback_id:"abc"
        = I.Legacy_global_callback None
     && I.resolve_oauth_callback ~server_callback_url:None
          ~client_id:None
          ~global_callback_url:(Some "http://127.0.0.1/global")
          ~callback_id:"abc"
        = I.Legacy_global_callback (Some "http://127.0.0.1/global")
     && I.resolve_oauth_callback ~server_callback_url:None
          ~client_id:(Some "client")
          ~global_callback_url:(Some "http://127.0.0.1/global")
          ~callback_id:"abc"
        = I.Derived_callback "http://127.0.0.1/global/abc"
     && I.append_callback_id
          ~redirect_uri:"http://127.0.0.1/callback/abc"
          ~callback_id:"abc"
        = "http://127.0.0.1/callback/abc"
     && I.resolve_callback_url ~callback_url:None ~callback_id:"abc"
          ~mode:I.Issuer_bound
        = "http://127.0.0.1/callback"
     && I.validate_callback_redirect
          ~redirect_uri:"http://127.0.0.1/callback"
          ~callback_id:"abc" ~mode:I.Issuer_bound
        = Ok ());
   check "local onboarding selection matrix"
     (let skills enabled =
        [
          { I.skill_name = "demo-plugin:other";
            skill_path = Some "skills/other/SKILL.md";
            skill_enabled = true };
          { I.skill_name = "demo-plugin:setup";
            skill_path = Some "skills/setup/SKILL.md";
            skill_enabled = enabled };
        ]
      in
      let selected explicit default skill_enabled path =
        I.local_onboarding_skill ~explicit_enabled:explicit
          ~default_enabled:default ~onboarding_path:path
          (skills skill_enabled)
        <> None
      in
      selected (Some true) None true (Some "skills/setup/SKILL.md")
      && not
           (selected (Some false) None true
              (Some "skills/setup/SKILL.md"))
      && not
           (selected (Some true) None false
              (Some "skills/setup/SKILL.md"))
      && not (selected (Some true) None true None)
      && not
           (selected (Some true) None true
              (Some "skills/missing/SKILL.md"))
      && selected None None true (Some "skills/setup/SKILL.md")
      && not
           (selected None (Some false) true
              (Some "skills/setup/SKILL.md"))
      && selected (Some true) (Some false) true
           (Some "skills/setup/SKILL.md"));
   check "remote onboarding selection matrix"
     (let skills enabled =
        [
          { I.skill_name = "other"; skill_path = None;
            skill_enabled = true };
          { I.skill_name = "setup"; skill_path = None;
            skill_enabled = enabled };
        ]
      in
      let selected detail skill_enabled available name default =
        I.remote_onboarding_skill ~detail_enabled:detail
          ~explicit_enabled:None ~default_enabled:default
          ~availability_available:available ~onboarding_name:name
          (skills skill_enabled)
        <> None
      in
      selected true true true (Some "setup") None
      && not (selected false true true (Some "setup") None)
      && not (selected true false true (Some "setup") None)
      && not (selected true true true None None)
      && not (selected true true true (Some "missing") None)
      && not (selected true true false (Some "setup") None)
      && not (selected true true true (Some "setup") (Some false))
      && I.remote_detail_local_parts ~installed:false = []
      && I.remote_detail_local_parts ~installed:true
         = [ "local_version"; "hooks" ]);
   check "install error marketplace delegation"
     (let module E =
        Codex_appserver.Codex_appserver_plugin_request_processor
        .Plugin_errors
      in
      (E.install_error ~is_invalid_request:false
         ~variant:"Marketplace"
         ~marketplace_variant:"PluginNotFound" ~message:"missing" ())
        .Codex_appserver.Codex_rpc.code
      = -32600
      && (E.install_error ~is_invalid_request:false
            ~variant:"Marketplace" ~marketplace_variant:"Io"
            ~message:"disk" ())
           .Codex_appserver.Codex_rpc.code
         = -32603));

  (* deepening round 29: account login/logout/refresh decision core *)
  (let module A =
     Codex_appserver.Codex_appserver_account_login_logout_refresh_semantics
   in
   check_eq "deepening29 modules transcribed" "7"
     (string_of_int (List.length A.transcribed_modules));
   check "auth mode wire and classification"
     (A.auth_mode_wire A.Api_key = "apikey"
     && A.api_auth_mode_wire A.Api_key = "apiKey"
     && A.api_auth_mode_wire A.Bedrock_access_keys = "bedrockAccessKeys"
     && A.has_chatgpt_account A.Chatgpt_auth_tokens
     && not (A.has_chatgpt_account A.Bedrock_api_key)
     && A.uses_codex_backend A.Personal_access_token
     && not (A.uses_codex_backend A.Api_key));
   check "login guards order and wording"
     (A.provider_login_guard ~workload_identity:true
        ~external_chatgpt_active:true ~forced:A.Forced_chatgpt
        ~provider_name:"Amazon Bedrock login"
      = Error A.configured_auth_owned_by_host_error
     && A.provider_login_guard ~workload_identity:false
          ~external_chatgpt_active:true ~forced:A.Forced_none
          ~provider_name:"Amazon Bedrock login"
        = Error A.external_auth_active_error
     && A.provider_login_guard ~workload_identity:false
          ~external_chatgpt_active:false ~forced:A.Forced_chatgpt
          ~provider_name:"Amazon Bedrock login"
        = Error
            "Amazon Bedrock login is disabled. Use ChatGPT login \
             instead."
     && A.api_key_login_guard ~external_chatgpt_active:false
          ~forced:A.Forced_chatgpt
        = Error "API key login is disabled. Use ChatGPT login instead."
     && A.chatgpt_login_guard ~external_chatgpt_active:false
          ~forced:A.Forced_api
        = Error "ChatGPT login is disabled. Use API key login instead."
     && A.external_tokens_login_guard ~forced:A.Forced_api
        = Error
            "External ChatGPT auth is disabled. Use API key login \
             instead.");
   check "login notifications completed then updated, failure alone"
     (A.login_notifications ~login_id:None ~success:true ~error:None
        ~account_read_error:None ~auth_mode:(Some A.Api_key)
        ~plan_type:None
      = [
          ( "account/login/completed",
            None,
            true,
            None,
            None,
            None );
          ("account/updated", None, true, None, Some "apiKey", None);
        ]
     && A.login_notifications ~login_id:(Some "l1") ~success:false
          ~error:(Some "device auth failed with status 400")
          ~account_read_error:None ~auth_mode:None ~plan_type:None
        = [
            ( "account/login/completed",
              Some "l1",
              false,
              Some "device auth failed with status 400",
              None,
              None );
          ]
     && (match
           A.login_notifications ~login_id:None ~success:true
             ~error:None ~account_read_error:(Some "read failed")
             ~auth_mode:(Some A.Chatgpt) ~plan_type:(Some "pro")
         with
        | (_, _, false, Some "read failed", _, _) :: _ -> true
        | _ -> false));
   check "same-owner refresh preserves login, owner change downgrades"
     (A.chatgpt_completion_outcome ~success:true ~error:None
        ~owner_changed:false
      = (true, None)
     && A.chatgpt_completion_outcome ~success:true ~error:None
          ~owner_changed:true
        = (false, Some "account changed before sign-in completed")
     && A.routing_tokens_after_same_owner_refresh
          ~stage:A.Refresh_during_routing ~delayed_is_routing:true
        = [ "initial"; "refreshed" ]
     && A.routing_tokens_after_same_owner_refresh
          ~stage:A.Refresh_during_account_read_requirements
          ~delayed_is_routing:false
        = [ "refreshed" ]);
   check "api key login plan and save failure"
     (match
        A.api_key_login_plan ~external_chatgpt_active:false
          ~forced:A.Forced_none ~save_ok:true
      with
     | Ok steps ->
         List.mem "persist_api_key" steps
         && List.mem "notify_account_updated" steps
     | Error _ -> false
     && A.api_key_login_plan ~external_chatgpt_active:false
          ~forced:A.Forced_none ~save_ok:false
        = Error "failed to save api key");
   check "bedrock credential validation and normalization"
     (A.validate_bedrock_credentials (A.Bedrock_key "  ")
      = Error "Amazon Bedrock API key must not be empty."
     && A.validate_bedrock_credentials
          (A.Bedrock_keys
             {
               access_key_id = " ";
               secret_access_key = "s";
               session_token = None;
             })
        = Error
            "AWS access key ID and secret access key must not be \
             empty."
     && A.normalized_bedrock_credentials
          (A.Bedrock_keys
             {
               access_key_id = " id ";
               secret_access_key = " secret ";
               session_token = Some "  ";
             })
        = A.Bedrock_keys
            {
              access_key_id = "id";
              secret_access_key = "secret";
              session_token = None;
            }
     && A.bedrock_auth_mode (A.Bedrock_key "k") = A.Bedrock_api_key);
   check "bedrock provider settings region only for access keys"
     (A.bedrock_provider_settings
        ~credentials:(A.Bedrock_key "k") ~region:"us-west-2"
      = [ ("aws.profile", None) ]
     && A.bedrock_provider_settings
          ~credentials:
            (A.Bedrock_keys
               {
                 access_key_id = "i";
                 secret_access_key = "s";
                 session_token = None;
               })
          ~region:" us-west-2 "
        = [ ("aws.profile", None); ("aws.region", Some "us-west-2") ]
     && A.bedrock_provider_id_wire `Amazon_bedrock_runtime
        = "amazon-bedrock-runtime");
   check "bedrock session-flag override rejection and allowance"
     (A.bedrock_override_check ~target_provider:"amazon-bedrock"
        ~model_provider_override:(Some "mock_provider") ~aws_overrides:[]
        ~credentials:(A.Bedrock_key "k")
      = Error
          "Cannot configure `model_provider`: Overridden by session \
           flags"
     && A.bedrock_override_check ~target_provider:"amazon-bedrock"
          ~model_provider_override:(Some "amazon-bedrock")
          ~aws_overrides:[] ~credentials:(A.Bedrock_key "k")
        = Ok ()
     && A.bedrock_override_check ~target_provider:"amazon-bedrock"
          ~model_provider_override:None ~aws_overrides:[ "aws.region" ]
          ~credentials:
            (A.Bedrock_keys
               {
                 access_key_id = "i";
                 secret_access_key = "s";
                 session_token = None;
               })
        = Error
            "Cannot configure \
             `model_providers.amazon-bedrock.aws.region`: Overridden \
             by session flags"
     && A.bedrock_override_check ~target_provider:"amazon-bedrock"
          ~model_provider_override:None ~aws_overrides:[ "aws.region" ]
          ~credentials:(A.Bedrock_key "k")
        = Ok ());
   check "bedrock login plan order and persisted shape"
     (match
        A.bedrock_login_plan ~guard_ok:true ~credentials_ok:true
          ~region_supported:true ~prepare_ok:true ~save_ok:true
      with
     | Ok steps ->
         List.hd steps = "cancel_active_login"
         && List.mem "commit_provider_config" steps
         && List.mem "persist_bedrock_auth" steps
     | Error _ -> false
     && A.bedrock_login_plan ~guard_ok:true ~credentials_ok:false
          ~region_supported:true ~prepare_ok:true ~save_ok:true
        = Error `Credentials
     && A.bedrock_persisted_auth_fields (A.Bedrock_key "k")
        = [
            "auth_mode=bedrockApiKey";
            "OPENAI_API_KEY=null";
            "bedrock_api_key";
          ]
     && A.bedrock_account_read ~managed:true
        = (Some "amazonBedrock", true, false));
   check "browser login options and outcome mapping"
     (A.login_issuer ~override:(Some " https://issuer.example ")
        ~default:"https://auth.openai.com"
      = " https://issuer.example "
     && A.login_issuer ~override:(Some "  ")
          ~default:"https://auth.openai.com"
        = "https://auth.openai.com"
     && A.login_success_page ~hosted:true ~app_brand:None
        = `Hosted ("https://chatgpt.com/codex/open-app", "codex")
     && A.allowed_workspace_params [ "w1"; "w2" ]
        = [ ("allowed_workspace_id", "w1"); ("allowed_workspace_id", "w2") ]
     && A.browser_login_completion A.Browser_timeout
        = (false, Some "Login timed out")
     && A.browser_login_completion (A.Browser_callback_error "boom")
        = (false, Some "Login server error: boom")
     && A.clear_active_login ~active_id:(Some "a") ~attempt_id:"a"
     && not (A.clear_active_login ~active_id:(Some "b") ~attempt_id:"a"));
   check "device code start and completion decisions"
     (A.device_code_start_error ~is_not_found:true ~message:"nope"
      = (`Invalid_request, "nope")
     && A.device_code_start_error ~is_not_found:false ~message:"boom"
        = (`Internal_error, "failed to request device code: boom")
     && A.device_login_completion A.Device_cancelled
        = (false, Some "Login was not completed")
     && A.device_login_completion
          (A.Device_poll_error "device auth failed with status 400")
        = (false, Some "device auth failed with status 400")
     && A.device_verification_url "https://issuer.example"
        = "https://issuer.example/codex/device");
   check "cancel login and replacement decisions"
     (A.cancel_login_decision ~id_parseable:false
        ~enterprise_cancelled:false ~active_matches:true
      = `Invalid_login_id
     && A.cancel_login_decision ~id_parseable:true
          ~enterprise_cancelled:true ~active_matches:false
        = `Canceled
     && A.cancel_login_decision ~id_parseable:true
          ~enterprise_cancelled:false ~active_matches:false
        = `Not_found
     && A.invalid_login_id_error "xyz" = "invalid login id: xyz"
     && A.login_replaces_active "chatgptAuthTokens"
     && A.login_replaces_active "amazonBedrockAccessKeys"
     && not (A.login_replaces_active "unknown"));
   check "external tokens workspace check and in-memory plan"
     (A.external_tokens_workspace_check
        ~expected:(Some [ "w1"; "w2" ]) ~account_id:"w2"
      = Ok ()
     && A.external_tokens_workspace_check
          ~expected:(Some [ "w1" ]) ~account_id:"w9"
        = Error
            "External auth must use one of workspace(s) [\"w1\"], but \
             received \"w9\"."
     && (match
           A.external_tokens_login_plan ~forced:A.Forced_none
             ~expected:None ~account_id:"w1"
         with
        | Ok steps ->
            List.mem "set_external_auth_in_memory" steps
            && not (List.mem "persist_api_key" steps)
        | Error _ -> false));
   check "refresh outcome external noop permanent transient"
     (A.refresh_token_outcome ~external_active:true ~do_refresh:true
        ~refresh_error:(Some (Some "reused"))
      = A.Not_attempted_or_succeeded
     && A.refresh_token_outcome ~external_active:false ~do_refresh:false
          ~refresh_error:(Some (Some "reused"))
        = A.Not_attempted_or_succeeded
     && A.refresh_token_outcome ~external_active:false ~do_refresh:true
          ~refresh_error:(Some None)
        = A.Failed_transiently
     && A.refresh_token_outcome ~external_active:false ~do_refresh:true
          ~refresh_error:(Some (Some "refresh_token_reused"))
        = A.Failed_permanently
     && not
          (A.account_read_after_refresh ~outcome:A.Failed_permanently
             ~has_chatgpt_account:true)
     && A.account_read_after_refresh ~outcome:A.Failed_transiently
          ~has_chatgpt_account:true
     && A.config_for_account_read ~reload_ok:false = `Startup
     && A.config_for_account_read ~reload_ok:true = `Latest);
   check "external refresh on unauthorized turn outcomes"
     (A.external_refresh_reason = "unauthorized"
     && A.external_refresh_turn_outcome A.Refresh_ok_same_workspace
        = `Turn_completed
     && A.external_refresh_turn_outcome A.Refresh_rpc_error
        = `Turn_failed
     && A.external_refresh_turn_outcome A.Refresh_workspace_mismatch
        = `Turn_failed
     && A.external_refresh_turn_outcome A.Refresh_invalid_token
        = `Turn_failed
     && A.model_requests_after_refresh ~path:`Responses = 2
     && A.model_requests_after_refresh ~path:`Discovery = 1);
   check "chatgpt account read shape"
     (A.chatgpt_account_read ~email:(Some "user@example.com")
        ~plan_type:(Some "pro") ~user_id:(Some "user-123")
        ~requires_openai_auth:true
      = ( Some "chatgpt",
          Some "user@example.com",
          Some "pro",
          Some "user-123",
          true )
     && A.account_updated_payload ~auth_mode:None ~plan_type:None
        = (None, None, None));
   check "logout plan reload tolerance and enterprise cleanup"
     ((match A.logout_plan ~workload_identity:false with
      | Ok steps ->
          List.hd steps = "cancel_active_login"
          && List.mem "notify_account_updated" steps
      | Error _ -> false)
     && A.logout_plan ~workload_identity:true
        = Error A.configured_auth_owned_by_host_error
     && A.logout_reload_decision ~auth_reload_ok:false
          ~config_reload_ok:true
        = `Fail_internal_keep_auth
     && A.logout_reload_decision ~auth_reload_ok:true
          ~config_reload_ok:false
        = `Proceed_fallback_config
     && A.logout_failed_error "boom" = "logout failed: boom"
     && A.enterprise_cleanup_outcome ~primary_removed:true
          ~cleanup_ok:false
     && A.sort_dedupe_lock_names [ "b"; "a"; "b" ] = [ "a"; "b" ]
     && A.enterprise_logout_key_present ~has_scope:true
          ~config_loaded:true ~has_profile:true
     && not
          (A.enterprise_logout_key_present ~has_scope:true
             ~config_loaded:false ~has_profile:true));
   check "bedrock logout config clearing and changed provider"
     (A.bedrock_config_paths_to_clear ~provider_is_bedrock:true
        ~provider_id:"amazon-bedrock-runtime"
      = [
          "model_provider";
          "model";
          "model_providers.amazon-bedrock-runtime.aws";
        ]
     && A.bedrock_config_paths_to_clear ~provider_is_bedrock:false
          ~provider_id:"amazon-bedrock"
        = []
     && A.clear_bedrock_retry ~first_error_is_version_conflict:true
          ~already_retried:false
     && not
          (A.clear_bedrock_retry ~first_error_is_version_conflict:true
             ~already_retried:true)
     && A.logout_preserves_changed_provider
          ~current_provider_is_bedrock:false);
   check "startup requirements load stage"
     (not (A.startup_fetches_cloud A.Local_auth_before_cloud)
     && A.startup_fetches_cloud A.Local_mxc_after_cloud_selection
     && A.startup_outcome ~stage:A.Local_auth_before_cloud
          ~on_windows:true ~mxc_available:false
        = `Initialize_account_none
     && A.startup_outcome ~stage:A.Cloud_mxc_without_default_recovery
          ~on_windows:true ~mxc_available:true
        = `Exit_failure
     && A.startup_outcome ~stage:A.Cloud_mxc_without_default_recovery
          ~on_windows:false ~mxc_available:false
        = `Initialize
     && A.startup_outcome ~stage:A.Local_mxc_after_cloud_selection
          ~on_windows:true ~mxc_available:true
        = `Initialize));

  (* deepening round 30: realtime conversation decision core *)
  (let module T =
     Codex_appserver.Codex_appserver_realtime_conversation_semantics
   in
   check_eq "deepening30 modules transcribed" "10"
     (string_of_int (List.length T.transcribed_modules));
   check "realtime voices builtin order and defaults"
     (T.voices_v1
      = [
          "juniper"; "maple"; "spruce"; "ember"; "vale"; "breeze";
          "arbor"; "sol"; "cove";
        ]
     && List.length T.voices_v2 = 10
     && List.hd T.voices_v2 = "alloy"
     && List.length T.voices_v3 = 26
     && T.default_voice_v1 = "cove"
     && T.default_voice_v2 = "marin");
   check "realtime version defaults per transport"
     (T.websocket_version ~configured:T.V2 ~requested:None = T.V2
     && T.webrtc_version None = T.V1
     && T.existing_call_version None = T.V1
     && T.existing_call_version (Some T.V3) = T.V3
     && T.output_modalities T.Text = [ "text" ]
     && T.output_modalities T.Audio = [ "audio" ]);
   check "startup context include skip and existing call default"
     (T.include_startup_context ~attaches_existing_call:false None
     && not
          (T.include_startup_context ~attaches_existing_call:true None)
     && T.session_instructions ~backend_prompt:"backend prompt"
          ~startup_context:"startup context" ~include_:false
        = "backend prompt"
     && T.session_instructions ~backend_prompt:"backend prompt"
          ~startup_context:"startup context" ~include_:true
        = "backend prompt\n\nstartup context");
   check "session update shapes v1 v2 and v3 none"
     (T.sends_session_update T.V1
     && T.sends_session_update T.V2
     && not (T.sends_session_update T.V3)
     && T.v2_tools = [ "background_agent"; "remain_silent" ]
     && T.v2_transcription_model = "gpt-4o-mini-transcribe"
     && T.v1_call_session_model = "gpt-realtime-1.5"
     && T.v3_call_session_model = "gpt-live-1.1-codex"
     && T.v3_delegation_ack_filler (Some false) = Some ("client", false)
     && T.v3_delegation_ack_filler None = None);
   check "call create path multipart and sdp notification"
     (T.call_create_path T.V1 = "/v1/realtime/calls"
     && T.call_create_path T.V3 = "/v1/live"
     && T.call_create_content_type
        = "multipart/form-data; boundary=codex-realtime-call-boundary"
     && T.call_create_parts
        = [ ("sdp", "application/sdp"); ("session", "application/json") ]
     && T.webrtc_start_notifications ~session_id:"sess-1"
          ~answer_sdp:"v=answer\r\n" ~version:T.V1
        = [
            ("thread/realtime/started", "sess-1", "v1");
            ("thread/realtime/sdp", "v=answer\r\n", "");
          ]
     && not T.webrtc_closes_after_sdp
     && T.backend_error_notification ~detail:"currently experiencing high demand"
        = ( "thread/realtime/error",
            "currently experiencing high demand" ));
   check "sideband join uri and alpha header"
     (T.sideband_uri T.V1 "rtc_existing"
      = "/v1/realtime?intent=quicksilver&call_id=rtc_existing"
     && T.sideband_uri T.V3 "rtc_existing" = "/v1/live/rtc_existing"
     && T.sideband_alpha_header T.V3
        = Some ("openai-alpha", "quicksilver=v2")
     && T.sideband_alpha_header T.V1 = None);
   check "existing call unsupported option order"
     (T.existing_call_unsupported_option
        ~include_startup_context:(Some true) ~prompt_present:true
        ~initial_items_nonempty:true ~model_present:true
        ~delegation_ack_filler_present:true ~call_id:"rtc_existing"
        ~sideband_base_url_present:false
      = Some "includeStartupContext"
     && T.existing_call_unsupported_option
          ~include_startup_context:(Some false) ~prompt_present:true
          ~initial_items_nonempty:true ~model_present:true
          ~delegation_ack_filler_present:true ~call_id:"rtc_existing"
          ~sideband_base_url_present:false
        = Some "prompt"
     && T.existing_call_unsupported_option
          ~include_startup_context:None ~prompt_present:false
          ~initial_items_nonempty:true ~model_present:false
          ~delegation_ack_filler_present:false ~call_id:"live_1"
          ~sideband_base_url_present:true
        = None
     && T.existing_call_unsupported_option
          ~include_startup_context:None ~prompt_present:false
          ~initial_items_nonempty:false ~model_present:false
          ~delegation_ack_filler_present:true
          ~call_id:"rtc_existing" ~sideband_base_url_present:false
        = Some "delegationAckFiller"
     && T.existing_call_unsupported_error "model"
        = (-32600, "existingCall transport does not support model", None));
   check "existing call version gate and no reinitialize"
     (T.existing_call_version_error T.V2
      = Some "AVAS realtime calls require realtime v1 or v3"
     && T.existing_call_version_error T.V1 = None
     && T.existing_call_version_error T.V3 = None
     && not T.existing_call_sends_session_update
     && not T.existing_call_issues_call_create
     && T.existing_call_started_session_id
          ~realtime_session_id:None ~call_id:"rtc_existing"
        = "rtc_existing"
     && T.existing_call_started_session_id
          ~realtime_session_id:(Some "sess_client_owned")
          ~call_id:"rtc_existing"
        = "sess_client_owned"
     && T.voice_session_id_header (Some "voice-1")
        = Some ("voice-session-id", "voice-1"));
   check "backend event notification mapping"
     (T.notification_of_backend_event
        (T.Input_transcription_delta "delegate now")
      = Some ("thread/realtime/transcript/delta", "user", "delegate now")
     && T.notification_of_backend_event
          (T.Output_text_delta "working")
        = Some
            ("thread/realtime/transcript/delta", "assistant", "working")
     && T.notification_of_backend_event
          (T.Item_done_assistant "working on it")
        = Some
            ( "thread/realtime/transcript/done",
              "assistant",
              "working on it" )
     && T.notification_of_backend_event
          (T.Audio_transcript_done "hello world")
        = None
     && T.notification_of_backend_event
          (T.Item_done_function_call ("handoff_1", "item_2"))
        = Some
            ( "thread/realtime/itemAdded",
              "handoff_request",
              "handoff_1:item_2" )
     && T.notification_of_backend_event
          (T.Backend_error "upstream boom")
        = Some ("thread/realtime/error", "", "upstream boom")
     && T.output_audio_chunk "AQID" = ("AQID", 24000, 1, Some 512));
   check "timeline item ids and delta final text"
     (T.session_started_item_id "voice-1"
      = "realtime-session-start:voice-1"
     && T.transcript_item_id_is_uuid_v7
     && T.transcript_segment_final_text [ "hello" ]
          "a substantially different final revision"
        = "hello"
     && T.transcript_segment_final_text [ "hello "; "world" ]
          "hello world"
        = "hello world"
     && T.persisted_timeline_kinds
        = [
            "realtimeSessionStarted"; "transcriptSegment";
            "realtimeSessionClosed";
          ]);
   check "stop closed tail flush and running turn"
     (T.stop_plan ~flush_tail:true ~tail:"final words"
      = [ "transcript/delta:final words"; "thread/realtime/closed" ]
     && T.stop_plan ~flush_tail:false ~tail:"final words"
        = [ "thread/realtime/closed" ]
     && T.close_reason_wire T.Requested = "requested"
     && T.close_reason_wire T.Transport_closed_reason
        = "transport_closed"
     && (match
           T.transcript_tail_carryover ~version:T.V1 ~flush_tail:true
             ~tail:"final words"
         with
        | Some text ->
            String.length text > 0
            && T.transcript_tail_carryover ~version:T.V2
                 ~flush_tail:true ~tail:"final words"
               = None
        | None -> false)
     && not T.stop_cancels_running_turn
     && T.closing_marker_after_start_marker);
   check "client instructions entry once and exit"
     (T.instructions_for_turn ~phase:`Voice_entry
        ~start_instructions:"start" ~end_instructions:"end"
        ~already_injected:false
      = Some "<realtime_conversation>\nstart\n</realtime_conversation>"
     && T.instructions_for_turn ~phase:`Voice_entry
          ~start_instructions:"start" ~end_instructions:"end"
          ~already_injected:true
        = None
     && T.instructions_for_turn ~phase:`Voice_continuing
          ~start_instructions:"start" ~end_instructions:"end"
          ~already_injected:false
        = None
     && T.instructions_for_turn ~phase:`Text_after_stop
          ~start_instructions:"start" ~end_instructions:"end"
          ~already_injected:false
        = Some "<realtime_conversation>\nend\n</realtime_conversation>");
   check "managed residency overrides static and env once"
     (T.residency_header_name = "x-openai-internal-codex-residency"
     && T.effective_residency ~managed:(Some "us")
          ~static_header:(Some "eu-static")
          ~env_header:(Some "eu-environment")
        = Some "us"
     && T.effective_residency ~managed:None
          ~static_header:(Some "eu-static")
          ~env_header:(Some "eu-environment")
        = Some "eu-environment"
     && T.effective_residency ~managed:None
          ~static_header:(Some "eu-static") ~env_header:None
        = Some "eu-static"
     && T.residency_header_count = 1
     && T.residency_applies_to = [ "call_create"; "sideband_handshake" ]);
   check "v1 automatic output client managed and handoff mode ignored"
     (T.v1_automatic_output ~client_managed_handoffs:false
        ~handoff_id:"codex"
      = T.V1_handoff_append "codex"
     && T.v1_automatic_output ~client_managed_handoffs:true
          ~handoff_id:"codex"
        = T.V1_suppressed_client_managed
     && T.v1_manual_append_speech ~text:"client-selected speech"
        = ( "conversation.handoff.append",
            "codex",
            "client-selected speech" )
     && not T.v1_handoff_mode_applies
     && T.v1_handoff_request_plan ~handoff_id:"handoff_v1"
        = [
            "delegate_turn:handoff_v1";
            "automatic_output:conversation.handoff.append:handoff_v1";
          ]);
   check "v2 automatic item manual append speaks"
     (T.v2_backend_item_text "done"
      = T.response_item_prefix ^ "\n\n[BACKEND] done"
     && not T.v2_automatic_output_requests_response_create
     && T.v2_manual_append_speech ~text:"manual voice update"
        = [
            ( "conversation.item.create",
              "user",
              "[BACKEND] manual voice update" );
            ("response.create", "", "");
          ]
     && String.length
          (T.truncate_backend_item (String.make 5000 'x'))
        = 4000
     && (let _, _, role, text =
           T.v2_assistant_output_without_handoff
             ~text:(String.make 5000 'y')
         in
         role = "developer" && String.length text <= 4000));
   check "v3 initial items and channel routing"
     (T.v3_initial_items [ ("user", "hi"); ("developer", "ctx") ]
      = [ ("message", "user", "hi"); ("message", "developer", "ctx") ]
     && T.v3_output_channel ~mode:T.Mode_thinking ~prefixes:None
          ~text:"[FINAL]finished"
        = None
     && T.v3_output_channel ~mode:T.Mode_commentary ~prefixes:None
          ~text:"[FINAL]finished"
        = Some "commentary"
     && T.v3_output_channel ~mode:T.Mode_bem_tags ~prefixes:None
          ~text:"[ANALYSIS]silent context"
        = Some "commentary"
     && T.v3_output_channel ~mode:T.Mode_bem_tags ~prefixes:None
          ~text:"[FINAL]finished"
        = Some "speakable"
     && T.v3_output_channel ~mode:T.Mode_bem_tags ~prefixes:None
          ~text:"unparsable BEM output"
        = Some "speakable"
     && T.v3_output_channel ~mode:T.Mode_bem_tags
          ~prefixes:
            (Some
               [
                 ("analysis", [ "[THOUGHT]" ]);
                 ("commentary", [ "[PROGRESS]"; "[UPDATE]" ]);
                 ("final", [ "[DONE]" ]);
               ])
          ~text:"[UPDATE]still working"
        = Some "commentary"
     && T.v3_manual_append_speech ~text:"manual spoken update"
        = ( "session.context.append",
            Some "speakable",
            "manual spoken update" ));
   check "append forwarding append only text"
     (T.append_audio_forward ~data:"BQYH"
      = ("input_audio_buffer.append", "BQYH")
     && T.append_text_forward ~text:"second"
        = [
            ( "conversation.item.create",
              "message",
              "user",
              "[USER] second" );
          ]
     && not
          (T.append_text_requests_response_create
             ~response_active:true ~response_cancelled:false)
     && not
          (T.append_text_requests_response_create
             ~response_active:false ~response_cancelled:true)
     && T.sideband_to_client (`Transcript "transcribed audio")
        = ("thread/realtime/transcript/delta", "transcribed audio"));
   check "background agent envelope progress and steering ack"
     (T.delegation_envelope ~input:"run ls"
        ~transcript_delta:"user: run ls"
      = "<realtime_delegation>\n  <input>run ls</input>\n  \
         <transcript_delta>user: run ls</transcript_delta>\n\
         </realtime_delegation>"
     && T.progress_before_function_output
     && T.background_agent_steering_ack ~call_id:"call_steer"
        = [
            ( "conversation.item.create",
              "function_call_output",
              "call_steer",
              T.steering_acknowledgement );
            ("response.create", "", "", "");
          ]
     && (match
           T.background_agent_completion ~call_id:"call_v2"
             ~progress_text:"delegated from v2"
         with
        | [ progress; _ ] ->
            progress
            = ( "conversation.item.create",
                "message",
                "user",
                "[BACKEND] delegated from v2" )
        | _ -> false));
   check "fork resume realtime allowed regardless legacy flag"
     (T.realtime_start_allowed_on_load ~load:T.Fork ~legacy_flag:None
     && T.realtime_start_allowed_on_load ~load:T.Cold_resume
          ~legacy_flag:(Some false)
     && T.realtime_start_allowed_on_load ~load:T.Fork
          ~legacy_flag:(Some true)
     && T.thread_id_after_load ~load:T.Fork ~thread_id:"t1"
          ~fork_id:"t2"
        = "t2"
     && T.thread_id_after_load ~load:T.Cold_resume ~thread_id:"t1"
          ~fork_id:"t2"
        = "t1");
   check "runtime auth dual assertion only and voice key"
     (T.runtime_auth_headers ~mode:T.Dual_header
        ~credential:"voice-key" ~assertion:"proof"
      = [
          ("authorization", "Bearer voice-key");
          ("x-openai-agent-assertion", "proof");
        ]
     && T.runtime_auth_headers ~mode:T.Assertion_only
          ~credential:"voice-key" ~assertion:"proof"
        = [ ("authorization", "AgentAssertion proof") ]
     && T.reconnect_signs_fresh_assertion
     && T.reconnect_reuses_runtime_instance
     && T.runtime_instance_for ~transport:T.Auth_voice_key
        = "runtime-voice"
     && T.runtime_instance_for ~transport:T.Auth_websocket
        = "runtime-actor"
     && T.runtime_creation_count T.Auth_voice_key = 2
     && T.runtime_creation_count T.Auth_existing_call_reconnect = 1));


  (* deepening round 31: image generation + git attribution core *)
  (let module T =
     Codex_appserver
     .Codex_appserver_image_generation_git_attribution_semantics
   in
   check_eq "deepening31 modules transcribed" "13"
     (string_of_int (List.length T.transcribed_modules));
   check "imagegen settings guidance deferred storage derivation"
     (T.prompt_guidance_of_features ~guidance_feature:false
        ~minimal_rewrite_feature:true
      = T.Control
     && T.prompt_guidance_of_features ~guidance_feature:true
          ~minimal_rewrite_feature:false
        = T.Contextual
     && T.prompt_guidance_of_features ~guidance_feature:true
          ~minimal_rewrite_feature:true
        = T.Minimal_rewrite
     && T.deferred_of_features ~defer_feature:true
          ~excluded_tool_namespaces:[]
     && not
          (T.deferred_of_features ~defer_feature:true
             ~excluded_tool_namespaces:[ "image_gen" ])
     && T.storage_of_wire None = Some T.Codex_home_storage
     && T.storage_of_wire (Some "workspace") = Some T.Workspace_storage
     && T.save_root_of_storage ~storage:T.Workspace_storage
          ~codex_home:"/home"
        = None
     && T.save_root_of_storage ~storage:T.Codex_home_storage
          ~codex_home:"/home"
        = Some "/home"
     && not
          (T.tool_offered ~provider_is_openai:false
             ~requires_openai_auth:false
             ~uses_openai_actor_authorization:false ~config_present:true));
   check "transparent background arg validation no dispatch"
     (T.transparent_background_of_arg None = Ok false
     && T.transparent_background_of_arg (Some (T.Json_bool true)) = Ok true
     && (match T.transparent_background_of_arg (Some T.Json_null) with
        | Error e -> T.contains_sub e "expected a boolean"
        | Ok _ -> false)
     && (match
           T.transparent_background_of_arg (Some (T.Json_string "true"))
         with
        | Error e -> T.contains_sub e "expected a boolean"
        | Ok _ -> false)
     && (match T.transparent_background_of_arg (Some (T.Json_number 1.0)) with
        | Error e -> T.contains_sub e "expected a boolean"
        | Ok _ -> false));
   check "imagegen arg limits gif gate and reference source"
     (T.referenced_paths_error 6
      = Some "`referenced_image_paths` must contain at most 5 paths"
     && T.num_last_images_error (Some 0) <> None
     && T.both_reference_sources_error ~paths_nonempty:true
          ~num_last_present:true
        <> None
     && T.edit_reference_source ~paths_nonempty:true ~num_last_present:false
        = Some "referenced_image_paths"
     && T.edit_reference_source ~paths_nonempty:true ~num_last_present:true
        = None
     && T.gif_gate_error ~gif_requested:true ~gif_enabled:false
        = Some "GIF output is unavailable in this session."
     && T.gif_gate_error ~gif_requested:true ~gif_enabled:true = None);
   check "generation request body defaults and gif options"
     (T.request_body_fields ~kind:T.Generate ~prompt:"paint a blue whale"
        ~transparent_background:false ~gif:None ~image_urls:[]
      = [
          ("prompt", "paint a blue whale");
          ("background", "opaque");
          ("model", "gpt-image-2");
          ("quality", "auto");
          ("size", "auto");
        ]
     && List.mem ("background", "transparent")
          (T.request_body_fields ~kind:T.Generate ~prompt:"p"
             ~transparent_background:true ~gif:None ~image_urls:[])
     && (let fields =
           T.request_body_fields ~kind:T.Edit ~prompt:"animate"
             ~transparent_background:false
             ~gif:(Some { T.frame_count = None; frame_duration_ms = None })
             ~image_urls:[ "data:image/png;base64,AAA" ]
         in
         List.mem ("output_format", "gif") fields
         && not (List.mem_assoc "frame_count" fields)
         && T.endpoint_path T.Edit = "/api/codex/images/edits")
     && List.mem ("frame_count", "2")
          (T.request_body_fields ~kind:T.Generate ~prompt:"p"
             ~transparent_background:false
             ~gif:
               (Some
                  { T.frame_count = Some 2; frame_duration_ms = Some 200 })
             ~image_urls:[]));
   check "image request headers originator turn metadata"
     (T.image_request_headers ~originator:(Some "chatgpt_cca")
        ~turn_id:"turn-1" ~turn_metadata:(Some "{\"display_name\":\"x\"}")
      = [
          ("x-codex-image-turn-id", "turn-1");
          ("originator", "chatgpt_cca");
          ("x-codex-turn-metadata", "{\"display_name\":\"x\"}");
        ]
     && T.image_request_headers ~originator:None ~turn_id:"t"
          ~turn_metadata:(Some "bad\nheader")
        = [ ("x-codex-image-turn-id", "t") ]);
   check "response background transparency mapping and first data"
     (T.transparent_background_of_response (Some T.Transparent) = Some true
     && T.transparent_background_of_response (Some T.Opaque) = Some false
     && T.transparent_background_of_response (Some T.Auto) = None
     && T.transparent_background_of_response None = None
     && T.first_data_entry [ "a"; "ignored" ] = Ok "a"
     && T.first_data_entry []
        = Error "image generation returned no image data");
   check "failed item shape and failure message"
     (let item = T.failed_item ~call_id:"image-run-failed"
          ~prompt:"paint a blue whale" ~failure:None in
      item.T.status = "failed" && item.T.result = ""
      && item.T.transparent_background = None
      && item.T.saved_path = None && item.T.input_images = []
      && T.failure_model_message
           (T.http_failure_message ~status:500
              ~reason:"Internal Server Error" ~body:"image backend failed")
         = "image generation failed: http 500 Internal Server Error: \
            Some(\"image backend failed\")");
   check "usage limit failure correlation and reset precedence"
     (T.usage_limit_failure ~limit_id:(Some "image_gen")
        ~body_resets_at:(Some 1786150800)
        ~windows:[ (100.0, Some 1786154400) ]
      = Some
          (T.Usage_limit_exceeded
             { limit_id = "image_gen"; resets_at = Some 1786150800 })
     && T.usage_limit_failure ~limit_id:(Some "imagegen_premium")
          ~body_resets_at:None
          ~windows:[ (100.0, Some 1786154400); (50.0, Some 9999999999) ]
        = Some
            (T.Usage_limit_exceeded
               { limit_id = "imagegen_premium"; resets_at = Some 1786154400 })
     && T.usage_limit_failure ~limit_id:(Some "codex") ~body_resets_at:None
          ~windows:[]
        = None
     && T.item_survives_read_resume);
   check "item wire nullable transparency skipped empties"
     (let item =
        T.completed_item ~call_id:"c1" ~prompt:"p" ~result:"AAA"
          ~transparent_background:None ~saved_path:None
          ~saved_path_uri:None ~input_images:[] ~generation_id:None
          ~image_metadata_keys:[]
      in
      List.mem ("transparentBackground", "null") (T.item_wire_fields item)
      && not (List.mem_assoc "savedPath" (T.item_wire_fields item))
      && not T.imagegen_request_id_on_wire
      && not T.metadata_in_model_request
      && T.saved_path_accepted "/tmp/x.png"
      && not (T.saved_path_accepted "relative/x.png"));
   check "artifact format path sanitize and hint cap"
     (T.format_of_base64 "R0lGODlhAQAB" = T.Gif
     && T.format_of_base64 "iVBORw0KGgo" = T.Png
     && T.mime_type T.Gif = "image/gif"
     && T.artifact_path ~save_root:"/home" ~session_id:"thread/1"
          ~call_id:"call 1" ~format:T.Png
        = "/home/generated_images/thread_1/call_1.png"
     && T.workspace_artifact_path ~cwd:"/ws" ~session_id:"t"
          ~call_id:"original" ~format:T.Png
        = "/ws/generated_images/original.png"
     && (match T.output_hint_of_location "/home/generated_images" with
        | Some hint ->
            T.contains_sub hint "Generated images are saved to"
            && T.contains_sub hint "already displayed to the user"
        | None -> false)
     && T.output_hint_of_location (String.make 2000 'x') = None);
   check "saved output hint owner rules"
     (T.contains_sub
        (T.saved_output_hint ~owner:"local" ~path:"/home/generated_images/a.png"
           ~default_owner:(Some "local") ~local_name:None)
        "/home/generated_images as /home/generated_images/a.png by default."
     && T.saved_output_hint ~owner:"other" ~path:"/x/a.png"
          ~default_owner:(Some "local") ~local_name:None
        = T.image_display_hint);
   check "workspace save sandbox outcomes no host fallback"
     (T.workspace_save_outcome ~sandbox:T.Read_only ~cwd:"/ws"
        ~call_id:"original" ~format:T.Png ~default_environment_present:true
      = T.Not_saved
     && (match
           T.workspace_save_outcome ~sandbox:T.Workspace_write ~cwd:"/ws"
             ~call_id:"original" ~format:T.Png
             ~default_environment_present:true
         with
        | T.Saved { path; _ } -> path = "/ws/generated_images/original.png"
        | T.Not_saved -> false)
     && (match
           T.workspace_save_outcome ~sandbox:T.Danger_full_access ~cwd:"/ws"
             ~call_id:"original" ~format:T.Png
             ~default_environment_present:true
         with
        | T.Saved _ -> true
        | T.Not_saved -> false)
     && not T.host_fallback_after_workspace_denial
     && not T.save_failure_fails_item
     && T.model_output_kinds ~output_hint_present:false = [ "input_image" ]);
   check "executor save guards"
     (T.executor_save_error ~base64_len:10 ~decoded_len:10
        ~parent_is_symlink:true ~parent_is_directory:true
        ~destination_exists:false
      = Some "generated image directory is not a real directory"
     && T.executor_save_error ~base64_len:10 ~decoded_len:10
          ~parent_is_symlink:false ~parent_is_directory:true
          ~destination_exists:true
        = Some "generated image destination already exists"
     && T.executor_save_error
          ~base64_len:(T.max_executor_generated_image_base64_bytes + 1)
          ~decoded_len:10 ~parent_is_symlink:false ~parent_is_directory:true
          ~destination_exists:false
        <> None);
   check "recent images selection order and shortfall"
     (T.recent_images
        ~history_newest_first:
          [ T.Image_generation_call "BBB"; T.Message_input_image ]
        ~count:2
      = Ok [ "<image>"; "data:image/png;base64,BBB" ]
     && (match
           T.recent_images ~history_newest_first:[ T.Image_generation_call "" ]
             ~count:1
         with
        | Error e -> T.contains_sub e "only 0 were available"
        | Ok _ -> false)
     && T.referenced_environment_error ~environment_count:0 ~path_count:1
        <> None);
   check "guidance only deferred and gif schema gate"
     (T.description_guidance ~exposure:T.Direct ~guidance:T.Minimal_rewrite
      = None
     && (match
           T.description_guidance ~exposure:T.Deferred ~guidance:T.Contextual
         with
        | Some (g, _) -> T.contains_sub g "Preserve the user's request"
        | None -> false)
     && (match
           T.description_guidance ~exposure:T.Deferred
             ~guidance:T.Minimal_rewrite
         with
        | Some (g, _) -> T.contains_sub g "Describe the intended effect"
        | None -> false)
     && T.description_guidance ~exposure:T.Deferred ~guidance:T.Control
        = None
     && List.mem "gif" (T.schema_properties ~gif_enabled:true)
     && not (List.mem "gif" (T.schema_properties ~gif_enabled:false)));
   check "code mode declaration result and gif preview"
     (T.contains_sub T.code_mode_declaration "image_gen__imagegen(args:"
     && T.contains_sub T.code_mode_declaration
          "transparent_background?: boolean;"
     && not (T.contains_sub T.code_mode_declaration "gif")
     && T.code_mode_result_fields ~output_hint_present:true
        = [ "image_url"; "output_hint" ]
     && T.generated_image_user_mime ~result:"R0lGODlhAQAB" = "image/gif"
     && T.generated_image_model_mime ~result:"R0lGODlhAQAB" = "image/png"
     && T.log_output = "[generated image]"
     && not T.deferred_visible_before_lookup
     && T.deferred_visible_after_lookup);
   check "rollout image blob pointer and ref precedence"
     (T.rollout_image_blob ~paginated:true ~blobs_enabled:true = `Pointer
     && T.rollout_image_blob ~paginated:false ~blobs_enabled:true = `Inline
     && T.generated_image_ref ~file_id:(Some "file-1") ~result:""
        = `File "file-1"
     && T.ui_image_ref ~upload:`Error ~result:"AAA" = `Inline "AAA");
   check "git attribution fragment decision table"
     (T.attribution_fragment ~enabled:true ~previous:T.Absent
      = Some T.enabled_instructions
     && T.attribution_fragment ~enabled:true ~previous:T.Known_enabled = None
     && T.attribution_fragment ~enabled:true ~previous:T.Unknown = None
     && T.attribution_fragment ~enabled:false ~previous:T.Known_enabled
        = Some T.disabled_instructions
     && T.attribution_fragment ~enabled:false ~previous:T.Unknown
        = Some T.disabled_instructions
     && T.attribution_fragment ~enabled:false ~previous:T.Absent = None
     && T.attribution_counts T.enabled_instructions = (1, 1, 0)
     && T.attribution_counts T.disabled_instructions = (0, 0, 1));
   check "git attribution legacy matching cold resume"
     (T.is_legacy_commit_fragment ~role:"developer"
        ~text:T.legacy_commit_attribution_instructions
     && T.legacy_matcher_matches ~enabled:false ~role:"developer"
          ~text:T.legacy_commit_attribution_instructions
     && not
          (T.legacy_matcher_matches ~enabled:true ~role:"developer"
             ~text:T.legacy_commit_attribution_instructions)
     && T.is_enabled_fragment ~role:"developer"
          ~text:
            ("<git_attribution>\n" ^ T.commit_attribution
           ^ "\nGenerated with Codex.\n</git_attribution>")
     && T.retained_matcher_present ~enabled:true
     && not (T.retained_matcher_present ~enabled:false));
   check "git attribution policy cache timeout and outcomes"
     (T.policy_resolution_timeout_secs = 5
     && T.policy_retry_delay_secs = 30
     && T.resolve_outcome ~uses_codex_backend:false ~settings:None
          ~unauthorized:false ~recovery_has_next:false ~timed_out:false
        = T.Resolved false
     && T.resolve_outcome ~uses_codex_backend:true ~settings:None
          ~unauthorized:true ~recovery_has_next:true ~timed_out:false
        = T.Retry_after_unauthorized
     && T.resolve_outcome ~uses_codex_backend:true ~settings:None
          ~unauthorized:false ~recovery_has_next:false ~timed_out:true
        = T.Timed_out_disabled
     && T.prewarm_started ~uses_codex_backend:true
     && not (T.prewarm_started ~uses_codex_backend:false)
     && T.settings_base_url ~process_base_url:"https://process"
          ~thread_override:(Some "https://thread")
        = "https://process"
     && T.workspace_policy_turn_counts
        = [ (0, 0, 0); (1, 1, 0); (1, 1, 0); (1, 1, 1); (2, 2, 1) ]);
   check "git attribution runtime auth destination headers"
     (T.runtime_auth_headers ~mode:T.Dual_header ~custom_destination:false
      = [
          ("authorization", "Bearer");
          ("x-openai-agent-assertion", "assertion");
        ]
     && T.runtime_auth_headers ~mode:T.Assertion_only
          ~custom_destination:false
        = [ ("authorization", "AgentAssertion") ]
     && T.runtime_auth_headers ~mode:T.Dual_header ~custom_destination:true
        = [ ("authorization", "Bearer") ]
     && T.runtime_auth_headers ~mode:T.Assertion_only
          ~custom_destination:true
        = [ ("authorization", "Bearer") ]));

  (* deepening round 32: MCP connection manager core *)
  (let module T =
     Codex_appserver.Codex_appserver_mcp_connection_manager_semantics
   in
   check_eq "deepening32 modules transcribed" "10"
     (string_of_int (List.length T.transcribed_modules));
   check "legacy pagination repeated cursor fails after two requests"
     (T.collect_paginated ~fetch:(fun cursor ->
          match cursor with
          | None -> ([ "first-page" ], Some "next-page")
          | Some _ -> ([ "again" ], Some "next-page"))
      = Error ("tools/list returned a repeated pagination cursor", 2));
   check "prepared call timeout includes trusted access lookup"
     (match T.prepared_call ~timeout_ms:1000 ~lookup_ms:2000 ~call_ms:0 with
      | Error (1000, message, "request_timeout") ->
          message = "timed out awaiting tools/call after 1s"
      | _ -> false);
   check "stalled apps publication expires at startup timeout"
     (T.initialized_apps_client ~now_ms:1000 ~started_at:0 ~timeout_ms:2000
        ~published:None
      = Error "pending"
     && T.initialized_apps_client ~now_ms:2000 ~started_at:0 ~timeout_ms:2000
          ~published:None
        = Error "timed out waiting for the initialized Apps client");
   check "cleanup skips only unrequested private local stdio"
     (let base =
        {
          (T.make_server ~name:"node_repl") with
          T.is_stdio = true;
          T.protocol_mode = T.Legacy;
        }
      in
      T.is_dormant_private_stdio base
      && not
           (T.is_dormant_private_stdio
              { base with T.protocol_mode = T.V20260728 })
      && not
           (T.is_dormant_private_stdio
              { base with T.has_connection_slot = true })
      && not
           (T.is_dormant_private_stdio { base with T.source = T.Plugin })
      && not
           (T.is_dormant_private_stdio
              { base with T.is_local_environment = false })
      && not
           (T.is_dormant_private_stdio { base with T.is_stdio = false }));
   check "connection statuses observe without starting"
     (let ready = T.make_server ~name:"connected" in
      ready.T.state <- T.Settled (T.Ready []);
      ready.T.startup_complete <- true;
      let failed = T.make_server ~name:"failed" in
      failed.T.state <-
        T.Settled (T.Failed { error = "broken"; auth_required = false });
      failed.T.startup_complete <- true;
      let auth = T.make_server ~name:"auth" in
      auth.T.state <-
        T.Settled (T.Failed { error = "login"; auth_required = true });
      auth.T.startup_complete <- true;
      let flat = T.make_server ~name:"flattened-auth" in
      flat.T.state <-
        T.Settled
          (T.Failed { error = "Auth required for server"; auth_required = false });
      flat.T.startup_complete <- true;
      let cancelled = T.make_server ~name:"cancelled" in
      cancelled.T.state <- T.Settled T.Cancelled;
      cancelled.T.startup_complete <- true;
      let starting = T.make_server ~name:"starting" in
      starting.T.state <- T.Pending { ready_at = None; outcome = T.Cancelled };
      starting.T.startup_triggered <- true;
      let deferred =
        { (T.make_server ~name:"deferred") with T.environment_id = "remote" }
      in
      let manager =
        {
          (T.make_manager ~prefix:true ~grace_ms:1000
             [ ready; failed; auth; flat; cancelled; starting; deferred ])
          with
          T.disabled = [ "disabled" ];
        }
      in
      let statuses = T.connection_statuses manager in
      List.assoc "connected" statuses = T.Connected
      && List.assoc "failed" statuses = T.Failed_status
      && List.assoc "auth" statuses = T.Authentication_required
      && List.assoc "flattened-auth" statuses = T.Authentication_required
      && List.assoc "cancelled" statuses = T.Cancelled_status
      && List.assoc "starting" statuses = T.Starting
      && List.assoc "deferred" statuses = T.Not_started
      && List.assoc "disabled" statuses = T.Disabled_status
      && not deferred.T.startup_triggered
      && (ready.T.cancelled <- true;
          List.assoc "connected" (T.connection_statuses manager)
          = T.Cancelled_status));
   check "status catalog waits only for in-flight requested startup"
     (let server =
        { (T.make_server ~name:"docs") with T.fixed_status_credentials = true }
      in
      let manager = T.make_manager ~prefix:true ~grace_ms:1000 [ server ] in
      (not (T.has_reusable_status_catalog manager ~name:"docs"))
      && not server.T.startup_triggered
      && (server.T.state <-
            T.Pending { ready_at = None; outcome = T.Cancelled };
          server.T.startup_triggered <- true;
          T.has_reusable_status_catalog manager ~name:"docs"));
   check "elicitation router targets exact pending and cancel removes one"
     (let router = T.make_router () in
      let a = T.router_register router ~server:"server" ~runtime:"a" in
      let b = T.router_register router ~server:"server" ~runtime:"b" in
      a <> b && router.T.outstanding = 2
      && T.router_resolve router ~server:"server" ~id:a = Ok "a"
      && T.router_resolve router ~server:"server" ~id:b = Ok "b"
      && router.T.outstanding = 0
      && (let c = T.router_register router ~server:"server" ~runtime:"c" in
          let d = T.router_register router ~server:"server" ~runtime:"d" in
          T.router_cancel router ~server:"server" ~id:c
          && T.router_resolve router ~server:"server" ~id:c
             = Error "elicitation request not found"
          && T.router_resolve router ~server:"server" ~id:d = Ok "d"));
   check "authority snapshot never mixes policy and profile"
     (T.elicitation_decision
        { T.approval_never = true; T.permissions_disabled = false }
        ~requested_fields:0
      = `Decline
     && T.elicitation_decision
          { T.approval_never = false; T.permissions_disabled = true }
          ~requested_fields:0
        = `Accept
     && T.elicitation_decision
          { T.approval_never = false; T.permissions_disabled = true }
          ~requested_fields:1
        = `Decline);
   check "shared apps snapshot needs writable discovery and shared cache"
     (T.shared_snapshot_tools ~shared:true ~read_only:false ~cached:[ "write" ]
      = [ "write" ]
     && T.shared_snapshot_tools ~shared:true ~read_only:true ~cached:[ "write" ]
        = []
     && T.shared_snapshot_tools ~shared:false ~read_only:false
          ~cached:[ "write" ]
        = []);
   check "hosted apps protocol mode independent and extension cache excluded"
     (T.protocol_mode_for ~source:T.Hosted_apps ~generic_mode:T.Legacy
        ~hosted_mode:T.V20260728 ~extension_mode:None
      = T.V20260728
     && T.protocol_mode_for ~source:T.Config ~generic_mode:T.Legacy
          ~hosted_mode:T.V20260728 ~extension_mode:None
        = T.Legacy
     && T.protocol_mode_for ~source:T.Hosted_apps ~generic_mode:T.V20260728
          ~hosted_mode:T.Legacy ~extension_mode:None
        = T.Legacy
     && T.protocol_mode_for ~source:T.Extension ~generic_mode:T.Legacy
          ~hosted_mode:T.V20260728 ~extension_mode:None
        = T.Legacy
     && T.protocol_mode_for ~source:T.Extension ~generic_mode:T.Legacy
          ~hosted_mode:T.Legacy ~extension_mode:(Some T.V20260728)
        = T.V20260728
     && not
          (T.receives_host_apps_cache ~source:T.Extension
             ~server_name:"codex_apps")
     && T.receives_host_apps_cache ~source:T.Hosted_apps
          ~server_name:"codex_apps");
   check "resource templates skip only hosted apps"
     (T.resource_templates_for ~source:T.Hosted_apps ~templates:[ "t" ] = []
     && T.resource_templates_for ~source:T.Extension ~templates:[ "t" ]
        = [ "t" ]);
   check "list all tools shared cache pending failed empty and blocking"
     (let tool =
        T.make_tool ~server_name:"codex_apps" ~name:"calendar_create_event"
      in
      let pending = T.make_server ~name:"codex_apps" in
      pending.T.state <- T.Pending { ready_at = None; outcome = T.Cancelled };
      pending.T.apps_cache <- Some [ tool ];
      let manager = T.make_manager ~prefix:true ~grace_ms:1000 [ pending ] in
      (match T.list_all_tools manager with
       | T.Listed [ listed ] ->
           listed.T.server_name = "codex_apps"
           && listed.T.callable_name = "calendar_create_event"
           && T.canonical_name listed
              = ("mcp__codex_apps", "calendar_create_event")
       | _ -> false)
      && (pending.T.state <-
            T.Settled (T.Failed { error = "down"; auth_required = false });
          pending.T.startup_complete <- true;
          pending.T.cached_server_info <- Some "Cached";
          (match T.list_all_tools manager with
           | T.Listed [ listed ] ->
               listed.T.callable_name = "calendar_create_event"
           | _ -> false)
          && T.server_info pending = Some "Cached")
      && (pending.T.apps_cache <- None;
          pending.T.apps_cache_empty_shared <- true;
          T.list_all_tools manager = T.Listed [])
      && (let bare = T.make_server ~name:"docs" in
          bare.T.state <- T.Pending { ready_at = None; outcome = T.Cancelled };
          T.list_all_tools (T.make_manager ~prefix:true ~grace_ms:1000 [ bare ])
          = T.Blocks));
   check "canonical and legacy prefixed tool names"
     (let ready = T.make_server ~name:"rmcp" in
      ready.T.state <-
        T.Settled (T.Ready [ T.make_tool ~server_name:"rmcp" ~name:"echo" ]);
      ready.T.startup_complete <- true;
      (match
         T.list_all_tools (T.make_manager ~prefix:false ~grace_ms:1000 [ ready ])
       with
       | T.Listed [ tool ] ->
           ( tool.T.server_name,
             tool.T.callable_namespace,
             tool.T.callable_name,
             tool.T.name )
           = ("rmcp", "rmcp", "echo", "echo")
       | _ -> false)
      &&
      match
        T.list_all_tools (T.make_manager ~prefix:true ~grace_ms:1000 [ ready ])
      with
      | T.Listed [ tool ] ->
          ( tool.T.server_name,
            tool.T.callable_namespace,
            tool.T.callable_name,
            tool.T.name )
          = ("rmcp", "mcp__rmcp", "echo", "echo")
      | _ -> false);
   check "server metadata approval parallel and origin preserved"
     (let metadata =
        {
          T.environment_id = "remote";
          T.default_approval = "prompt";
          T.tool_approvals = [ ("search", "approve") ];
        }
      in
      metadata.T.environment_id = "remote"
      && T.metadata_tool_approval metadata "read" = "prompt"
      && T.metadata_tool_approval metadata "search" = "approve"
      && (let server =
            {
              (T.make_server ~name:"docs") with
              T.supports_parallel = true;
              T.origin = Some "https://docs.example";
            }
          in
          server.T.state <-
            T.Settled (T.Ready [ T.make_tool ~server_name:"docs" ~name:"search" ]);
          server.T.startup_complete <- true;
          match
            T.list_all_tools
              (T.make_manager ~prefix:true ~grace_ms:1000 [ server ])
          with
          | T.Listed [ tool ] ->
              tool.T.supports_parallel_tool_calls
              && tool.T.server_origin = Some "https://docs.example"
          | _ -> false));
   check "tool catalog cache sanitizes generations ttl and modern discovery"
     (let entry = T.new_cache_entry () in
      let context = T.cache_context entry in
      (not (T.cache_has_tools context ~now:0))
      && (let generation = T.begin_fetch context in
          T.publish_if_newest context ~now:0 ~generation
            [ T.make_tool ~server_name:"docs" ~name:"search" ];
          match T.current_tools_or context ~now:0 ~fallback:None with
          | Some [ tool ] -> tool.T.read_only_hint = None
          | _ -> false)
      && (let tracking = { context with T.track_tool_list_changes = true } in
          (not (T.cache_has_tools tracking ~now:0))
          && T.current_tools_or tracking ~now:0
               ~fallback:(T.current_tools_or context ~now:0 ~fallback:None)
             = None)
      && T.cache_has_tools context ~now:0
      && (let older = T.begin_fetch context in
          let newer = T.begin_fetch context in
          let discovery =
            { context with T.before_stdio_discovery = true }
          in
          T.record_modern_stdio_discovery discovery
            ~generation:(T.begin_fetch discovery);
          T.publish_if_newest context ~now:0 ~generation:newer
            [ T.make_tool ~server_name:"docs" ~name:"new" ];
          T.publish_if_newest context ~now:0 ~generation:older
            [ T.make_tool ~server_name:"docs" ~name:"old" ];
          (match T.current_tools_or context ~now:0 ~fallback:None with
           | Some [ tool ] -> tool.T.callable_name = "new"
           | _ -> false)
          && not (T.cache_has_tools discovery ~now:0))
      && not (T.cache_has_tools context ~now:(30 * 60 * 1000 + 1)));
   check "tool catalog cache bypasses helpers and remote env vars"
     (let base =
        {
          T.is_http = true;
          T.http_headers_helper = false;
          T.has_oauth = false;
          T.has_scopes = false;
          T.has_oauth_resource = false;
          T.auth_chatgpt = false;
          T.explicit_authorization = false;
          T.oauth_credentials_present = false;
          T.discover_local_stdio = false;
          T.remote_sourced_env_var = false;
        }
      in
      T.cache_context_allowed base
      && not
           (T.cache_context_allowed { base with T.http_headers_helper = true })
      && not
           (T.cache_context_allowed
              { base with T.is_http = false; T.remote_sourced_env_var = true })
      && not
           (T.cache_context_allowed
              { base with T.is_http = false; T.discover_local_stdio = true })
);
   check "capture exposes cached tools before startup and clears hint"
     (let apps = T.make_server ~name:"codex_apps" in
      apps.T.state <- T.Pending { ready_at = None; outcome = T.Cancelled };
      apps.T.apps_cache <-
        Some
          [
            {
              (T.make_tool ~server_name:"codex_apps"
                 ~name:"shared_cached_tool")
              with
              T.read_only_hint = Some true;
            };
          ];
      let manager = T.make_manager ~prefix:true ~grace_ms:1000 [ apps ] in
      let binding =
        T.capture_binding manager ~required_servers:[] ~required_plugins:[]
          ~search_switch_fails:true
      in
      (match binding.T.tools with
       | [ tool ] ->
           tool.T.callable_name = "shared_cached_tool"
           && tool.T.read_only_hint = None
       | _ -> false)
      && not binding.T.cacheable
      && not
           (T.binding_prepare_call binding ~server:"codex_apps"
              ~tool:"shared_cached_tool")
      && (apps.T.state <-
            T.Settled
              (T.Ready
                 [ T.make_tool ~server_name:"codex_apps" ~name:"client_local_tool" ]);
          apps.T.startup_complete <- true;
          let step =
            T.capture_binding manager ~required_servers:[] ~required_plugins:[]
              ~search_switch_fails:false
          in
          List.map (fun t -> t.T.callable_name) step.T.tools
          = [ "client_local_tool" ]
          && T.binding_prepare_call step ~server:"codex_apps"
               ~tool:"client_local_tool"));
   check "capture ready catalog wins over shared cache and hides collision"
     (let apps = T.make_server ~name:"codex_apps" in
      apps.T.apps_cache <-
        Some [ T.make_tool ~server_name:"codex_apps" ~name:"shared_cached_tool" ];
      apps.T.state <-
        T.Settled
          (T.Ready
             [
               T.make_tool ~server_name:"codex_apps" ~name:"client_local_tool";
               {
                 (T.make_tool ~server_name:"codex_apps" ~name:"collision") with
                 T.connector_id = Some "z-hidden";
                 T.model_visible = false;
               };
             ]);
      apps.T.startup_complete <- true;
      let manager = T.make_manager ~prefix:true ~grace_ms:1000 [ apps ] in
      let step =
        T.capture_binding manager ~required_servers:[] ~required_plugins:[]
          ~search_switch_fails:false
      in
      List.map (fun t -> t.T.callable_name) step.T.tools
      = [ "client_local_tool" ]
      && T.binding_prepare_call step ~server:"codex_apps"
           ~tool:"client_local_tool"
      && not (T.binding_prepare_call step ~server:"codex_apps" ~tool:"collision")
      && not
           (T.binding_prepare_call step ~server:"codex_apps"
              ~tool:"shared_cached_tool"));
   check "optional grace skips pending shares deadline and required waits"
     (let optional = T.make_server ~name:"pending-one" in
      optional.T.state <-
        T.Pending { ready_at = Some 100000; outcome = T.Cancelled };
      optional.T.startup_triggered <- true;
      let entry = T.new_cache_entry () in
      optional.T.cache <- Some (T.cache_context entry);
      let manager = T.make_manager ~prefix:true ~grace_ms:250 [ optional ] in
      let binding =
        T.capture_binding manager ~required_servers:[] ~required_plugins:[]
          ~search_switch_fails:false
      in
      binding.T.tools = [] && T.now manager = 250
      && binding.T.warnings = [ "pending-one" ]
      && (let again =
            T.capture_binding manager ~required_servers:[] ~required_plugins:[]
              ~search_switch_fails:false
          in
          again.T.tools = [] && T.now manager = 250 && again.T.warnings = [])
      && (let explicit = T.make_server ~name:"pending-one" in
          explicit.T.state <-
            T.Pending
              {
                ready_at = Some 900;
                outcome =
                  T.Ready [ T.make_tool ~server_name:"pending-one" ~name:"echo" ];
              };
          explicit.T.startup_triggered <- true;
          let manager2 =
            T.make_manager ~prefix:true ~grace_ms:250 [ explicit ]
          in
          let waited =
            T.capture_binding manager2 ~required_servers:[ "pending-one" ]
              ~required_plugins:[] ~search_switch_fails:false
          in
          T.now manager2 = 900
          && List.map (fun t -> t.T.callable_name) waited.T.tools = [ "echo" ]));
   check "zero grace waits and plugin mention must wait"
     (let optional = T.make_server ~name:"optional" in
      optional.T.state <-
        T.Pending
          {
            ready_at = Some 500;
            outcome = T.Ready [ T.make_tool ~server_name:"optional" ~name:"echo" ];
          };
      optional.T.startup_triggered <- true;
      let manager = T.make_manager ~prefix:true ~grace_ms:0 [ optional ] in
      let binding =
        T.capture_binding manager ~required_servers:[] ~required_plugins:[]
          ~search_switch_fails:false
      in
      T.now manager = 500
      && T.binding_prepare_call binding ~server:"optional" ~tool:"echo"
      && (let plugin_server =
            {
              (T.make_server ~name:"plugin-server") with
              T.plugin_id = Some "selected-plugin";
              T.selected_plugin = true;
            }
          in
          plugin_server.T.state <-
            T.Pending
              {
                ready_at = Some 700;
                outcome =
                  T.Ready
                    [ T.make_tool ~server_name:"plugin-server" ~name:"echo" ];
              };
          plugin_server.T.startup_triggered <- true;
          let manager2 =
            T.make_manager ~prefix:true ~grace_ms:250 [ plugin_server ]
          in
          let waited =
            T.capture_binding manager2 ~required_servers:[]
              ~required_plugins:[ "selected-plugin" ] ~search_switch_fails:false
          in
          T.now manager2 = 700 && waited.T.tools <> []));
   check "apps inventory wait counts toward optional grace"
     (let apps = T.make_server ~name:"codex_apps" in
      apps.T.state <-
        T.Pending
          {
            ready_at = Some 600;
            outcome = T.Ready [ T.make_tool ~server_name:"codex_apps" ~name:"echo" ];
          };
      apps.T.startup_triggered <- true;
      let optional = T.make_server ~name:"optional" in
      optional.T.state <-
        T.Pending { ready_at = Some 100000; outcome = T.Cancelled };
      optional.T.startup_triggered <- true;
      let manager =
        T.make_manager ~prefix:true ~grace_ms:1000 [ apps; optional ]
      in
      T.begin_apps_inventory_wait manager
      && (T.advance manager 600;
          apps.T.state <-
            T.Settled (T.Ready [ T.make_tool ~server_name:"codex_apps" ~name:"echo" ]);
          apps.T.startup_complete <- true;
          let binding =
            T.capture_binding manager ~required_servers:[] ~required_plugins:[]
              ~search_switch_fails:false
          in
          T.now manager = 1000
          && T.binding_prepare_call binding ~server:"codex_apps" ~tool:"echo"));
   check "cache published during startup retained expiry and disabled omitted"
     (let entry = T.new_cache_entry () in
      let context = T.cache_context entry in
      let server =
        { (T.make_server ~name:"pending") with T.readiness_catalog = true }
      in
      server.T.state <- T.Pending { ready_at = None; outcome = T.Cancelled };
      server.T.startup_triggered <- true;
      server.T.cache <- Some context;
      let manager = T.make_manager ~prefix:true ~grace_ms:250 [ server ] in
      T.publish_if_newest context ~now:0 ~generation:(T.begin_fetch context)
        [ T.make_tool ~server_name:"pending" ~name:"peer_tool" ];
      let binding =
        T.capture_binding manager ~required_servers:[] ~required_plugins:[]
          ~search_switch_fails:false
      in
      List.map T.canonical_name binding.T.tools
      = [ ("mcp__pending", "peer_tool") ]
      && not server.T.startup_complete
      && (T.disable_cache context;
          let omitted =
            T.capture_binding manager ~required_servers:[] ~required_plugins:[]
              ~search_switch_fails:false
          in
          omitted.T.tools = [])
      && (let fallback =
            Some [ T.make_tool ~server_name:"pending" ~name:"cached_tool" ]
          in
          let entry2 = T.new_cache_entry () in
          let context2 = T.cache_context entry2 in
          T.publish_if_newest context2 ~now:0
            ~generation:(T.begin_fetch context2)
            [ T.make_tool ~server_name:"pending" ~name:"cached_tool" ];
          T.current_tools_or context2 ~now:(30 * 60 * 1000 + 1) ~fallback
          = fallback));
   check "stable revisions ignore terminal optional failures"
     (let ready = T.make_server ~name:"ready" in
      ready.T.state <-
        T.Settled (T.Ready [ T.make_tool ~server_name:"ready" ~name:"echo" ]);
      ready.T.startup_complete <- true;
      let failed = T.make_server ~name:"failed" in
      failed.T.state <-
        T.Settled
          (T.Failed { error = "optional startup failed"; auth_required = false });
      failed.T.startup_complete <- true;
      let manager =
        T.make_manager ~prefix:true ~grace_ms:1000 [ ready; failed ]
      in
      (match
         T.stable_catalog_revisions manager ~required_servers:[]
           ~required_plugins:[]
       with
       | Some revisions -> List.mem_assoc "ready" revisions
       | None -> false)
      && (failed.T.state <- T.Settled (T.Ready []);
          true));
   check "reconnect failed apps reuses client and later retries keep cache"
     (let apps =
        { (T.make_server ~name:"codex_apps") with T.has_reconnect = true }
      in
      apps.T.state <-
        T.Settled (T.Failed { error = "down"; auth_required = false });
      apps.T.startup_complete <- true;
      apps.T.apps_cache <-
        Some [ T.make_tool ~server_name:"codex_apps" ~name:"cached_drive_search" ];
      apps.T.reconnect_outcome <-
        T.Failed { error = "still down"; auth_required = false };
      let manager = T.make_manager ~prefix:true ~grace_ms:1000 [ apps ] in
      (match T.list_all_tools manager with
       | T.Listed [ tool ] -> tool.T.callable_name = "cached_drive_search"
       | _ -> false)
      && apps.T.reconnect_attempts = 1
      && (ignore (T.list_all_tools manager);
          apps.T.reconnect_attempts = 1)
      && (T.advance manager T.reconnect_initial_backoff_ms;
          ignore (T.list_all_tools manager);
          apps.T.reconnect_attempts = 2)
      && (ignore (T.list_all_tools manager);
          apps.T.reconnect_attempts = 2)
      && (T.advance manager T.reconnect_initial_backoff_ms;
          apps.T.reconnect_outcome <-
            T.Ready [ T.make_tool ~server_name:"codex_apps" ~name:"drive_search" ];
          match T.list_all_tools manager with
          | T.Listed [ tool ] ->
              tool.T.callable_name = "drive_search"
              && apps.T.reconnect_attempts = 3
          | _ -> false));
   check "cancelling startup keeps ready and shutdown cancels listing"
     (let ready = T.make_server ~name:"ready" in
      ready.T.state <-
        T.Settled (T.Ready [ T.make_tool ~server_name:"ready" ~name:"search" ]);
      ready.T.startup_complete <- true;
      T.cancel_startup ready;
      (match T.ready_client_tools ready with
       | Some [ tool ] -> tool.T.name = "search"
       | _ -> false)
      && (let pending = T.make_server ~name:"pending" in
          pending.T.state <-
            T.Pending { ready_at = None; outcome = T.Cancelled };
          let manager =
            T.make_manager ~prefix:true ~grace_ms:1000 [ pending ]
          in
          T.shutdown manager = []
          && T.list_all_tools manager = T.Listed []));
   check "broadcast preserves running rejects stale restores equivalent"
     (let original = [ T.make_tool ~server_name:"codex_apps" ~name:"a" ] in
      let catalog = T.make_broadcast original in
      T.broadcast_publish catalog ~version:1 original;
      catalog.T.revision = 0
      && T.run_with_snapshot catalog ~expected_revision:0
           ~expected_tools:original
         = Some ()
      && (let updated = [ T.make_tool ~server_name:"codex_apps" ~name:"b" ] in
          T.broadcast_publish catalog ~version:2 updated;
          T.run_with_snapshot catalog ~expected_revision:0
            ~expected_tools:original
          = None
          && T.late_client_adopts catalog = updated
          && (T.broadcast_publish catalog ~version:3 updated;
              T.run_with_snapshot catalog
                ~expected_revision:catalog.T.revision ~expected_tools:updated
              = Some ())
          && (ignore
                (T.broadcast_local_refresh catalog ~ticket_version:1 []);
              T.late_client_adopts catalog = updated)
          && not T.idle_client_retains_replaced_tools
          && T.old_binding_call_error ~same_client:true ~catalog_changed:true
             = Some "catalog changed"
          && T.old_binding_call_error ~same_client:false ~catalog_changed:true
             = None
          && T.hard_refresh_outcome ~client_tools:[ "a_only" ]
               ~shared_winner:[ "b_only" ]
             = ([ "a_only" ], [ "b_only" ])));
   check "hosted credentials gov apps and executor safe authorization"
     (T.chatgpt_provider_for_server ~auth_chatgpt:true ~environment_id:"local"
        ~provider_present:true
     && not
          (T.chatgpt_provider_for_server ~auth_chatgpt:true
             ~environment_id:"customer-executor" ~provider_present:true)
     && not
          (T.chatgpt_provider_for_server ~auth_chatgpt:false
             ~environment_id:"local" ~provider_present:true)
     && T.safe_explicit_authorization
          ~static_header:(Some ("aUtHoRiZaTiOn", "Bearer token"))
          ~bearer_env_var:None ~env_header:None
     && not
          (T.safe_explicit_authorization ~static_header:None
             ~bearer_env_var:None ~env_header:None)
     && not
          (T.safe_explicit_authorization
             ~static_header:(Some ("Authorization", " \t "))
             ~bearer_env_var:None ~env_header:None)
     && not
          (T.safe_explicit_authorization
             ~static_header:(Some ("Authorization", "Bearer a\r\nsecret"))
             ~bearer_env_var:None ~env_header:None)
     && not
          (T.safe_explicit_authorization
             ~static_header:(Some ("Authorization", "Bearer token"))
             ~bearer_env_var:(Some "SECRET") ~env_header:None)
     && not
          (T.safe_explicit_authorization
             ~static_header:(Some ("Authorization", "Bearer token"))
             ~bearer_env_var:None
             ~env_header:(Some ("aUtHoRiZaTiOn", "SECRET")))
     && T.executor_auth_state ~safe:true = "bearerToken"
     && T.executor_auth_state ~safe:false = "unsupported"
     && T.executor_auth_error ~server:"fake-first-party" ~safe:false
        = Some
            "executor-owned MCP server `fake-first-party` cannot use hosted \
             ChatGPT authentication; configure executor-owned credentials \
             instead");
   check "no local runtime blocks host commands keeps plain http"
     (T.host_command_outcome ~has_local_runtime:false ~kind:`Headers_helper
        ~name:"helper"
      = Error
          "HTTP headers helper for MCP server `helper` requires a local runtime"
     && T.host_command_outcome ~has_local_runtime:false ~kind:`Stdio
          ~name:"stdio"
        = Error "local stdio MCP server `stdio` requires a local environment"
     && T.host_command_outcome ~has_local_runtime:false ~kind:`Http ~name:"http"
        = Ok ()
     && T.legacy_listing_during_failed_startup ~legacy_tools:[ "drive_search" ]
        = ([ "drive_search" ], [], [], None)));

  (* deepening round 33: catalog listing/refresh core *)
  (let module T =
     Codex_appserver.Codex_appserver_catalog_listing_refresh_semantics
   in
   check_eq "deepening33 modules transcribed" "6"
     (string_of_int (List.length T.transcribed_modules));
   check "skills bundled per cwd and config tools gate"
     (let system =
        [
          T.make_skill ~name:"imagegen" ~scope:T.System;
          T.make_skill ~name:"match-settings-to-the-task" ~scope:T.System;
        ]
      in
      let cfg bundled config_tools =
        {
          T.cwd = "/c";
          T.bundled_enabled = bundled;
          T.config_tools;
          T.plugins_feature = true;
          T.plugin_enabled = true;
        }
      in
      T.system_skills_for (cfg false false) system = []
      && List.map
           (fun (s : T.skill) -> s.T.name)
           (T.system_skills_for (cfg true false) system)
         = [ "imagegen" ]
      && List.length (T.system_skills_for (cfg true true) system) = 2);
   check "disabled bundled preserves shared cache runtime enable refreshes"
     (let cache = { T.files = [ "/sys/a"; "/sys/stale" ] } in
      T.list_with_bundled ~bundled_enabled:false cache [ "/sys/a" ] = []
      && cache.T.files = [ "/sys/a"; "/sys/stale" ]
      && T.runtime_enable_refresh cache [ "/sys/a"; "/sys/b" ]
         = [ "/sys/stale" ]
      && cache.T.files = [ "/sys/a"; "/sys/b" ]);
   check "remote plugin toggle hides local curated skill"
     (T.local_curated_skill ~remote_plugin_enabled:true
        ~cached_description:"Prepare for meetings"
      = None
      && (match
            T.local_curated_skill ~remote_plugin_enabled:false
              ~cached_description:"Updated meeting preparation"
          with
         | Some skill ->
             skill.T.name = "google-calendar:meeting-prep"
             && skill.T.description = "Updated meeting preparation"
             && skill.T.plugin_id = Some "google-calendar@openai-curated"
         | None -> false));
   check "skills env disabled skips cwd roots relative cwd verbatim"
     (T.skills_for_environment ~environment_enabled:false
        ~home_skills:[ "home-skill" ] ~repo_skills:[ "repo-skill" ]
      = [ "home-skill" ]
      && T.entry_cwd "relative-cwd" = "relative-cwd");
   check "skills cwd order and per cwd plugin matrix"
     (let cfg cwd plugins_feature plugin_enabled =
        {
          T.cwd;
          T.bundled_enabled = true;
          T.config_tools = false;
          T.plugins_feature;
          T.plugin_enabled;
        }
      in
      let entries =
        T.skills_list_entries
          [ cfg "first" true true; cfg "second" false true; cfg "third" true false ]
          ~home_skill:"shared-skill"
          ~project_skill_of:(fun cwd -> cwd ^ "-project-skill")
          ~plugin_skill:"google-calendar:meeting-prep"
      in
      List.map fst entries = [ "first"; "second"; "third" ]
      && List.map snd entries
         = [
             [ "shared-skill"; "first-project-skill"; "google-calendar:meeting-prep" ];
             [ "shared-skill"; "second-project-skill" ];
             [ "shared-skill"; "third-project-skill" ];
           ]);
   check "externally updated plugin versions incl rollback"
     (List.map
        (fun version ->
          T.externally_updated_skill
            { T.version; T.root = "/cache/sample/" ^ version })
        [ "1.0.0"; "2.0.0"; "0.9.0" ]
      = [
          ( "/cache/sample/1.0.0/skills/SKILL.md",
            "version 1.0.0",
            "---\nname: search\ndescription: version 1.0.0\n---\n" );
          ( "/cache/sample/2.0.0/skills/SKILL.md",
            "version 2.0.0",
            "---\nname: search\ndescription: version 2.0.0\n---\n" );
          ( "/cache/sample/0.9.0/skills/SKILL.md",
            "version 0.9.0",
            "---\nname: search\ndescription: version 0.9.0\n---\n" );
        ]);
   check "force reload refreshes plugin roots for other cwds"
     (let cache =
        { T.skills_dir = "skills"; T.skill = "google-calendar:meeting-prep" }
      in
      T.plugin_skill_after_read cache ~force_reload:false
        ~manifest_skills_dir:"./replacement-skills"
        ~manifest_skill:"google-calendar:refreshed-skill"
      = "google-calendar:meeting-prep"
      && T.plugin_skill_after_read cache ~force_reload:true
           ~manifest_skills_dir:"./replacement-skills"
           ~manifest_skill:"google-calendar:refreshed-skill"
         = "google-calendar:refreshed-skill"
      && T.plugin_skill_after_read cache ~force_reload:false
           ~manifest_skills_dir:"skills"
           ~manifest_skill:"google-calendar:meeting-prep"
         = "google-calendar:refreshed-skill");
   check "skills cache survives session default writes until force reload"
     (List.for_all
        (fun key -> not (T.session_default_write_invalidates_skills key))
        [
          "plan_mode_reasoning_effort";
          "service_tier";
          "personality";
          "model";
          "model_reasoning_effort";
        ]
      && (let cache = { T.seeded = None } in
          T.skills_cached_read cache ~force_reload:false ~on_disk:[ "a" ]
          = [ "a" ]
          && T.skills_cached_read cache ~force_reload:false
               ~on_disk:[ "a"; "late-extra-skill" ]
             = [ "a" ]
          && T.skills_cached_read cache ~force_reload:true
               ~on_disk:[ "a"; "late-extra-skill" ]
             = [ "a"; "late-extra-skill" ]));
   check "extra roots set notifies replaces clears not persisted"
     (let state = { T.roots = [] } in
      T.extra_roots_set state [ "/extra/skills" ] = [ "skills/changed" ]
      && T.extra_root_skills state
           ~skills_of_root:(fun root ->
             if root = "/extra/skills" then [ "runtime-skill" ] else [])
         = [ "runtime-skill" ]
      && T.extra_roots_set state [ "/extra/missing-skills" ]
         = [ "skills/changed" ]
      && T.extra_root_skills state ~skills_of_root:(fun _ -> []) = []
      && T.extra_roots_set state [] = [ "skills/changed" ]
      && (T.extra_roots_after_restart ()).T.roots = []);
   check "extraRoots set emits skills changed notification"
     (match
        feed session10
          {|{"id":900,"method":"skills/extraRoots/set","params":{"extraRoots":[]}}|}
      with
     | [ notification; response ] ->
         contains10 "skills/changed" notification
         && contains10 "\"id\":900" response
     | _ -> false);
   check "hook keys user plugin and defaults"
     (T.config_hook_key ~source_path:"/home/config.toml" ~event:"pre_tool_use"
        ~group:0 ~index:0
      = "/home/config.toml:pre_tool_use:0:0"
      && T.plugin_hook_key ~plugin_id:"demo@test" ~event:"pre_tool_use"
           ~group:0 ~index:0
         = "demo@test:hooks/hooks.json:pre_tool_use:0:0"
      && (let hook =
            T.discovered_hook ~key:"k" ~event_name:"pre_tool_use"
              ~handler:(T.Command ("echo plugin hook", false))
              ~source_path:"/p/hooks.json" ~source:T.Hook_plugin
          in
          hook.T.enabled && not hook.T.is_managed
          && hook.T.trust_status = T.Untrusted && hook.T.display_order = 0
          && hook.T.handler = T.Command ("echo plugin hook", false)));
   check "plugin mcp tool hook handler mapping"
     (let hook =
        T.discovered_hook
          ~key:
            (T.plugin_hook_key ~plugin_id:"demo@test" ~event:"pre_tool_use"
               ~group:0 ~index:0)
          ~event_name:"pre_tool_use"
          ~handler:(T.Mcp_tool ("security", "inspect"))
          ~source_path:"/p/hooks.json" ~source:T.Hook_plugin
      in
      {
        hook with
        T.matcher = Some "Bash";
        T.timeout_sec = 9;
        T.status_message = Some "checking security policy";
        T.additional_context_limit = Some 4096;
        T.plugin_id = Some "demo@test";
      }
      |> fun h ->
      h.T.handler = T.Mcp_tool ("security", "inspect")
      && h.T.timeout_sec = 9 && h.T.additional_context_limit = Some 4096);
   check "plugin hook load warning and per cwd feature gate"
     (T.plugin_hook_load ~parse_ok:false
      = ([], [ "failed to parse plugin hooks config" ])
      && T.hooks_for_cwd ~hooks_feature:false [ "hook" ] = []
      && T.hooks_for_cwd ~hooks_feature:true [ "hook" ] = [ "hook" ]);
   check "linked worktree uses root hook key and trust"
     (let root =
        {
          (T.discovered_hook ~key:"/repo/.codex/config.toml:pre_tool_use:0:0"
             ~event_name:"pre_tool_use"
             ~handler:(T.Command ("echo root hook", false))
             ~source_path:"/repo/.codex/config.toml" ~source:T.Hook_project)
          with
          T.current_hash = "hash1";
        }
      in
      let worktree = T.worktree_hook ~root_hook:root in
      worktree.T.key = root.T.key
      && worktree.T.source_path = "/repo/.codex/config.toml"
      && (T.apply_hook_state worktree
            {
              T.state_enabled = None;
              T.trusted_hash = Some "hash1";
              T.trusted_content_hash = None;
            })
           .T.trust_status
         = T.Trusted);
   check "hook state toggle trust lifecycle loaded session"
     (let hook =
        {
          (T.discovered_hook ~key:"k" ~event_name:"user_prompt_submit"
             ~handler:(T.Command ("python3 hook.py", false))
             ~source_path:"/home/config.toml" ~source:T.Hook_user)
          with
          T.current_hash = "hash1";
        }
      in
      let state enabled trusted =
        {
          T.state_enabled = enabled;
          T.trusted_hash = trusted;
          T.trusted_content_hash = None;
        }
      in
      (not (T.hook_runs hook))
      && T.hook_runs_after_state hook (state None (Some "hash1"))
      && (not (T.hook_runs_after_state hook (state (Some false) (Some "hash1"))))
      && (let modified = { hook with T.current_hash = "hash2" } in
          (T.apply_hook_state modified (state None (Some "hash1"))).T.trust_status
          = T.Modified
          && not (T.hook_runs_after_state modified (state None (Some "hash1"))))
      && (T.apply_hook_state hook (state (Some false) None)).T.enabled = false
      && (T.apply_hook_state hook (state (Some true) None)).T.enabled);
   check "plugin read marketplace canonical and summary id"
     (T.canonical_marketplace_name "workspace-shared-with-me-private"
      = "workspace-shared-with-me"
      && T.canonical_marketplace_name "openai-curated-remote"
         = "openai-curated-remote"
      && T.summary_id ~name:"shared-linear"
           ~marketplace_name:"workspace-shared-with-me"
         = "shared-linear@workspace-shared-with-me");
   check "plugin default prompt legacy and list precedence"
     (T.default_prompt_of ~legacy:(Some "Use the legacy example prompt")
        ~prompts:[]
      = Some [ "Use the legacy example prompt" ]
      && T.default_prompt_of ~legacy:(Some "Use the legacy example prompt")
           ~prompts:[ "Create an example item"; "Review example projects" ]
         = Some [ "Create an example item"; "Review example projects" ]
      && T.default_prompt_of ~legacy:None ~prompts:[] = None
      && T.default_prompt_of
           ~legacy:(Some "Starter prompt for trying a plugin") ~prompts:[]
         = Some [ "Starter prompt for trying a plugin" ]);
   check "remote uninstalled mcp servers exclude app manifest"
     (let detail =
        {
          T.remote_id = "plugins~Plugin_0";
          T.name = "example-plugin";
          T.scope = "GLOBAL";
          T.status = None;
          T.share_url = None;
          T.discoverability = None;
          T.creator_account_user_id = None;
          T.creator_name = None;
          T.share_principals = None;
          T.version = Some "1.2.1";
          T.description = Some "Example plugin";
          T.keywords = [];
          T.install_policy_source = Some "implicitCanonicalApp";
          T.must_show_installation_interstitial = Some true;
          T.legacy_default_prompt = Some "Use the legacy example prompt";
          T.default_prompts = [];
          T.logo_url_dark = Some "https://example.com/example-plugin-dark.png";
          T.app_manifest_keys = [ "example-server" ];
          T.mcp_server_keys = [ "example-server"; "other-server" ];
          T.scheduled_tasks =
            [
              ("weekday-triage", "Weekday triage", "Triage the support queue.", `Weekdays "08:30");
              ("queue-monitor", "Queue monitor", "Check the queue.", `Hourly (2, Some [ "MO"; "WE"; "FR" ]));
            ];
        }
      in
      T.remote_mcp_servers detail = [ "other-server" ]
      && T.summary_id ~name:detail.T.name
           ~marketplace_name:"openai-curated-remote"
         = "example-plugin@openai-curated-remote"
      && List.length detail.T.scheduled_tasks = 2);
   check "admin disabled availability share url skill and templates"
     (T.availability_of_status (Some "DISABLED_BY_ADMIN") = "disabledByAdmin"
      && T.availability_of_status None = "available"
      && not (T.remote_skill_enabled ~disabled_skill_names:[ "plan-work" ] "plan-work")
      && T.app_template_reason (Some "NOT_CONFIGURED_FOR_WORKSPACE")
         = Some "notConfiguredForWorkspace"
      && T.app_template_reason None = None);
   check "share context principals present and missing"
     (let base =
        {
          T.remote_id = "plugins_123";
          T.name = "demo-plugin";
          T.scope = "WORKSPACE";
          T.status = None;
          T.share_url = Some "https://chatgpt.example/plugins/share/share-key-1";
          T.discoverability = Some "UNLISTED";
          T.creator_account_user_id = Some "user-owner__account-123";
          T.creator_name = Some "Owner";
          T.share_principals =
            Some
              [
                ("user", "user-owner__account-123", "owner", "Owner");
                ("user", "user-editor__account-123", "editor", "Editor");
              ];
          T.version = Some "1.2.4";
          T.description = None;
          T.keywords = [];
          T.install_policy_source = None;
          T.must_show_installation_interstitial = None;
          T.legacy_default_prompt = None;
          T.default_prompts = [];
          T.logo_url_dark = None;
          T.app_manifest_keys = [];
          T.mcp_server_keys = [];
          T.scheduled_tasks = [];
        }
      in
      let full = T.share_context_of_detail base in
      full.T.ctx_remote_version = Some "1.2.4"
      && full.T.ctx_discoverability = Some "unlisted"
      && full.T.ctx_share_url = base.T.share_url
      && (match full.T.ctx_share_principals with
         | Some [ _; (_, _, "editor", "Editor") ] -> true
         | _ -> false)
      && (let missing =
            T.share_context_of_detail { base with T.share_principals = None }
          in
          missing.T.ctx_remote_version = Some "1.2.4"
          && missing.T.ctx_discoverability = None
          && missing.T.ctx_share_url = None
          && missing.T.ctx_creator_name = None
          && missing.T.ctx_share_principals = None));
   check "share fallback without auth and malformed mapping error"
     (let ctx = T.local_share_fallback ~remote_plugin_id:"plugins_123" in
      ctx.T.ctx_remote_plugin_id = "plugins_123"
      && ctx.T.ctx_remote_version = None && ctx.T.ctx_share_url = None
      && T.share_mapping_error
         = (-32603, "failed to load plugin share local path mapping"));
   check "shared remote hooks only matching bundle"
     (T.shared_remote_hooks ~detail_id:"plugins~Plugin_1"
        ~installed_bundle_id:(Some "plugins~Plugin_1") ~hooks:[ "check" ]
      = [ "check" ]
      && T.shared_remote_hooks ~detail_id:"plugins~Plugin_1"
           ~installed_bundle_id:(Some "plugins~Plugin_2") ~hooks:[ "check" ]
         = []
      && T.shared_remote_hooks ~detail_id:"plugins~Plugin_1"
           ~installed_bundle_id:None ~hooks:[ "check" ]
         = []);
   check "plugin skill read contents and agent nested exclusion"
     (T.plugin_skill_read_contents
        ~skill_md_contents:"# Plan Work\n\nUse Linear issues to create a plan."
      = Some "# Plan Work\n\nUse Linear issues to create a plan."
      && T.agent_plugin_skills ~plugin_name:"demo-plugin"
           [ (1, "direct"); (2, "nested") ]
         = [ "demo-plugin:direct" ]);
   check "bundle contents category product hooks app url"
     (T.bundle_category ~marketplace_category:(Some "Design")
        ~manifest_category:(Some "Productivity")
      = Some "Design"
      && T.skill_product_visible [ "CODEX" ]
      && not (T.skill_product_visible [ "CHATGPT" ])
      && T.app_install_url "gmail" = "https://chatgpt.com/apps/gmail/gmail"
      && T.bundle_hook_summaries ~plugin_id:"demo-plugin@codex-curated"
           [
             ("session_start", 0, 0);
             ("pre_tool_use", 0, 0);
             ("pre_tool_use", 0, 1);
           ]
         = [
             ( "demo-plugin@codex-curated:hooks/hooks.json:pre_tool_use:0:0",
               "pre_tool_use" );
             ( "demo-plugin@codex-curated:hooks/hooks.json:pre_tool_use:0:1",
               "pre_tool_use" );
             ( "demo-plugin@codex-curated:hooks/hooks.json:session_start:0:0",
               "session_start" );
           ]);
   check "app metadata batching chunks and sorted ids"
     (let ids = List.init 101 (fun i -> Printf.sprintf "app-%03d" i) in
      List.map List.length (T.app_metadata_chunks ids) = [ 100; 1 ]
      && T.sorted_app_ids [ "app-100"; "app-000" ] = [ "app-000"; "app-100" ]
      && T.plugin_apps_for_auth ~api_key_auth:true [ "alpha" ] = []
      && T.plugin_apps_for_auth ~api_key_auth:false [ "alpha" ] = [ "alpha" ]);
   check "git source described without cloning"
     (T.git_source_description ~url:"file:///missing-remote-plugin-repo/"
        ~path:"plugins/toolkit"
      = "This is a cross-repo plugin. Install it to view more detailed \
         information. The source of the plugin is \
         file:///missing-remote-plugin-repo/, path `plugins/toolkit`."
      && T.git_source_contents = ([], [], []));
   check "model discovery enablement table"
     (let cases =
        [
          (None, None, true, T.Remote_catalog);
          (None, Some false, true, T.Empty_catalog);
          (None, Some true, true, T.Remote_catalog);
          (Some false, Some true, true, T.Empty_catalog);
          (Some true, Some false, true, T.Remote_catalog);
          (Some true, Some false, false, T.Bundled_catalog);
        ]
      in
      List.for_all
        (fun (user, app, catalog, expected) ->
          T.catalog_source ~user_enablement:user ~app_enablement:app
            ~catalog_opt_in:catalog
          = expected)
        cases
      && T.discovery_fetch_suppressed ~user_enablement:(Some false)
           ~catalog_opt_in:true
      && T.discovery_fetch_suppressed ~user_enablement:(Some true)
           ~catalog_opt_in:false
      && not
           (T.discovery_fetch_suppressed ~user_enablement:None
              ~catalog_opt_in:true));
   check "https gateway picker preserved without codex catalog"
     (T.gateway_picker ~bundled_ids:[ "bundled-a"; "bundled-b" ]
        T.Openai_style_list
      = [ "bundled-a"; "bundled-b" ]
      && T.gateway_picker ~bundled_ids:[ "bundled-a" ] (T.Http_error 403)
         = [ "bundled-a" ]
      && T.gateway_picker ~bundled_ids:[ "bundled-a" ]
           (T.Codex_catalog [ "gateway-coder" ])
         = [ "gateway-coder" ]);
   check "remote catalog source of truth ordering and mapping"
     (let model priority programs =
        {
          T.slug = Printf.sprintf "remote-only-%d" priority;
          T.priority;
          T.visibility_list = true;
          T.retirement_at_epoch =
            (if priority = 0 then Some T.retirement_epoch_2030 else None);
          T.access_programs = programs;
          T.reasoning_efforts = [ "max"; "low"; "focused" ];
          T.specialty = Some "cyber";
        }
      in
      let models =
        T.sort_remote_models
          [
            model 2 (Some ([], "unavailable_for_model"));
            model 0 (Some ([ "standard"; "daybreak_blue" ], "available"));
            model 1 (Some ([ "daybreak_red" ], "available"));
          ]
      in
      List.map (fun m -> m.T.slug) models
      = [ "remote-only-0"; "remote-only-1"; "remote-only-2" ]
      && List.map snd (T.mark_picker_default models) = [ true; false; false ]
      && (List.hd models).T.retirement_at_epoch = Some 1_893_456_000
      && T.access_programs_json (List.hd models).T.access_programs
         = Some ([ "standard"; "daybreakBlue" ], "available")
      && T.access_programs_json (Some ([ "standard" ], "future_status"))
         = Some ([ "standard" ], "default")
      && T.access_programs_json None = None
      && (List.hd models).T.reasoning_efforts = [ "max"; "low"; "focused" ]));


  (* deepening round 34: thread resume/fork decision core *)
  (let module T =
     Codex_appserver.Codex_appserver_thread_resume_fork_semantics
   in
   check_eq "deepening34 modules transcribed" "7"
     (string_of_int (List.length T.transcribed_modules));
   check "external goal daybreak live updated resumed switched"
     (let goal scenario initial =
        T.goal_access_program ~propagation:true ~scenario
          ~programs:(Some [ T.Standard; T.Daybreak_blue ])
          ~initial_choice:initial
      in
      goal T.Updated (Some true) = Some T.Standard
      && goal T.Resumed (Some false) = Some T.Standard
      && goal T.Resumed_api_key (Some false) = Some T.Standard
      && goal T.Switched_account (Some true) = Some T.Standard
      && T.reported_propagation_enrolled ~propagation:true = Some true);
   check "external goal daybreak propagation disabled omits program"
     (T.goal_access_program ~propagation:false ~scenario:T.Live
        ~programs:(Some [ T.Standard ]) ~initial_choice:(Some true)
      = None);
   check "external goal required daybreak overrides saved choice"
     (T.goal_access_program ~propagation:true ~scenario:T.Live
        ~programs:(Some [ T.Daybreak_red ])
        ~initial_choice:(Some false)
      = Some T.Daybreak_red
      && T.goal_access_program ~propagation:true ~scenario:T.Live
           ~programs:(Some [ T.Daybreak_red ]) ~initial_choice:None
         = Some T.Daybreak_red);
   check "external goal saved on standard only falls back standard"
     (T.goal_access_program ~propagation:true ~scenario:T.Live
        ~programs:(Some [ T.Standard ]) ~initial_choice:(Some true)
      = Some T.Standard);
   check "external goal empty or missing metadata pins standard when off"
     (T.goal_access_program ~propagation:true ~scenario:T.Live
        ~programs:(Some []) ~initial_choice:(Some false)
      = Some T.Standard
      && T.goal_access_program ~propagation:true ~scenario:T.Live
           ~programs:(Some []) ~initial_choice:(Some true)
         = None
      && T.goal_access_program ~propagation:true ~scenario:T.Live
           ~programs:(Some []) ~initial_choice:None
         = None
      && T.goal_access_program ~propagation:true ~scenario:T.Live
           ~programs:None ~initial_choice:(Some false)
         = Some T.Standard);
   check "resume rejects unmaterialized either mode either turns flag"
     (List.for_all
        (fun (history_mode, exclude_turns) ->
          T.resume_unmaterialized ~history_mode ~exclude_turns
            ~materialized:false ~thread_id:"t1"
          = Error "no rollout found for thread id t1")
        [
          (T.Legacy, false); (T.Legacy, true); (T.Paginated, false);
          (T.Paginated, true);
        ]);
   check "fork rejects unmaterialized either mode"
     (T.fork_unmaterialized ~history_mode:T.Legacy ~materialized:false
        ~thread_id:"t2"
      = Error "no rollout found for thread id t2"
      && T.fork_unmaterialized ~history_mode:T.Paginated
           ~materialized:false ~thread_id:"t2"
         = Error "no rollout found for thread id t2");
   check "prediction fork requires persisted parent fresh or ephemeral"
     (List.for_all
        (fun (history_mode, ephemeral) ->
          T.prediction_parent_gate ~history_mode ~ephemeral
            ~persisted:false ~thread_id:"p1"
          = Error "no rollout found for thread id p1")
        [
          (T.Legacy, false); (T.Legacy, true); (T.Paginated, false);
          (T.Paginated, true);
        ]
      && not T.fork_materializes_parent);
   check "resume preserves persisted approvals reviewer"
     (T.start_effective_reviewer ~requested:T.User
        ~required_on_model:true
      = T.Auto_review
      && T.resume_reviewer ~persisted:T.Auto_review
           ~config_reviewer:T.User ~allowlist:None
         = T.Auto_review
      && T.resume_reviewer ~persisted:T.User ~config_reviewer:T.User
           ~allowlist:None
         = T.User
      && T.resume_reviewer ~persisted:T.User ~config_reviewer:T.User
           ~allowlist:(Some [ T.Auto_review ])
         = T.Auto_review);
   check "cold resume reresolves persisted active permission profile"
     (List.for_all
        (fun _initial ->
          T.reresolve_active_profile ~profile_id:"dev"
            ~current_extends:(Some ":read-only")
            ~default_permissions:":danger-full-access"
            ~persisted_roots:[ "/prev-root" ]
            ~profile_roots:[ "/profile-root" ]
          = ( T.Read_only,
              Some { T.id = "dev"; T.extends = Some ":read-only" },
              [ "/prev-root" ] ))
        [ "extends-workspace"; "filesystem-root-write" ]);
   check "cold resume without profile restores saved full access"
     (T.restore_base_permissions ~saved_sandbox:T.Danger_full_access
        ~configured_default:":workspace"
        ~requirements:T.No_requirements ~saved_approval:"never"
      = (T.Danger_full_access, "never"));
   check "cold resume managed modes and catalog constrain saved sandbox"
     (T.restore_base_permissions ~saved_sandbox:T.Danger_full_access
        ~configured_default:":workspace"
        ~requirements:(T.Allowed_sandbox_modes [ T.Read_only ])
        ~saved_approval:"never"
      = (T.Read_only, "never")
      && T.restore_base_permissions ~saved_sandbox:T.Danger_full_access
           ~configured_default:":workspace"
           ~requirements:(T.Managed_default_profile T.Read_only)
           ~saved_approval:"never"
         = (T.Read_only, "never"));
   check "saved read only wins before incompatible default validation"
     (T.restore_base_permissions ~saved_sandbox:T.Read_only
        ~configured_default:":danger-full-access"
        ~requirements:(T.Allowed_sandbox_modes [ T.Read_only ])
        ~saved_approval:"never"
      = (T.Read_only, "never"));
   check "cold paginated resume restores usage explicit compaction corrupt"
     (let usage =
        T.Token_count
          {
            total_tokens = 150;
            last_tokens = 90;
            model_context_window = Some 200_000;
          }
      in
      let expected =
        Some
          {
            T.turn_id = "persisted-token-usage-turn";
            T.total_tokens = 150;
            T.last_tokens = 90;
            T.model_context_window = Some 200_000;
          }
      in
      T.replay_usage
        [ T.Turn_started "persisted-token-usage-turn"; usage ]
      = expected
      && T.replay_usage
           [
             T.Turn_started "persisted-token-usage-turn";
             T.Compaction_in_turn "persisted-token-usage-turn";
             usage;
           ]
         = expected
      && not T.attached_child_replays_parent_usage);
   check "cold paginated resume omits ambiguous usage"
     (let usage =
        T.Token_count
          {
            total_tokens = 150;
            last_tokens = 90;
            model_context_window = Some 200_000;
          }
      in
      T.replay_usage
        [ usage; T.Turn_started "interrupted-turn-after-token-usage" ]
      = None
      && T.replay_usage
           [
             T.Compaction_in_turn "rolled-back-turn";
             T.Thread_rolled_back 1;
             usage;
             T.Turn_started "interrupted-turn-after-token-usage";
           ]
         = None);
   check "resume provider error missing definition overrides do not bypass"
     (List.for_all
        (fun override ->
          match
            T.resume_provider_admission ~saved_provider:"old_provider"
              ~definition_present:false ~required_provider:None
              ~override
          with
          | Error (T.Provider_not_configured "old_provider") -> true
          | _ -> false)
        [
          T.No_override;
          T.Config_override "mock_provider";
          T.Typed_override "mock_provider";
        ]
      && T.provider_error_code = -32600
      && T.provider_error_data (T.Provider_not_configured "old_provider")
         = [
             ("type", "modelProviderNotConfigured");
             ("modelProvider", "old_provider");
           ]);
   check "resume provider policy conflict overrides do not bypass"
     (List.for_all
        (fun override ->
          match
            T.resume_provider_admission ~saved_provider:"old_provider"
              ~definition_present:true
              ~required_provider:(Some "mock_provider") ~override
          with
          | Error
              (T.Provider_policy_conflict
                 {
                   model_provider = "old_provider";
                   required_model_provider = "mock_provider";
                 }) ->
              true
          | _ -> false)
        [ T.Config_override "mock_provider"; T.Typed_override "mock_provider" ]
      && T.provider_error_data
           (T.Provider_policy_conflict
              {
                model_provider = "old_provider";
                required_model_provider = "mock_provider";
              })
         = [
             ("type", "modelProviderPolicyConflict");
             ("modelProvider", "old_provider");
             ("requiredModelProvider", "mock_provider");
           ]);
   check "paginated fork previews only retained prompts"
     (let heartbeat =
        "<heartbeat>\n  <automation_id>daily</automation_id>\n  \
         <instructions>\nCheck the build.\n  </instructions>\n\
         </heartbeat>\n"
      in
      T.retained_preview ~kind:T.Delegation ~output:"Check the build."
      = Some "Check the build."
      && T.retained_preview ~kind:T.Automation ~output:heartbeat
         = Some "Check the build."
      && T.retained_preview ~kind:T.Automation
           ~output:"Check the build."
         = None
      && T.retained_preview ~kind:T.Tool_result ~output:heartbeat = None
      && T.fork_preview ~kind:T.Delegation ~output:"Check the build."
           ~boundary:`Before_retained_turn
         = ""
      && T.listed_preview ~is_fork:true ~preview:None = Some ""
      && T.listed_preview ~is_fork:false ~preview:None = None);
   check "fork freezes active paginated turn marker roles and listing"
     (let frozen version attach =
        T.freeze_active_turn ~version ~attach_to_source:attach
          ~active_turn_id:"active-turn"
          ~root_turn_id:(Some "causal-root")
          ~pending_call_id:(Some "pending")
      in
      (frozen T.V1 false).T.marker_role = "user"
      && (frozen T.V2 false).T.marker_role = "developer"
      && (frozen T.V1 false).T.child_rollout_kinds
         = [
             "session_meta"; "thread_settings_applied";
             "response_item_message"; "turn_aborted";
           ]
      && (frozen T.V1 false).T.pending_call_output
         = Some ("pending", "aborted")
      && (frozen T.V1 false).T.listed_turns
         = [ ("active-turn", Some "causal-root", "interrupted") ]
      && (frozen T.V1 true).T.listed_turns = []
      && T.last_turn_active_error ~turn_id:"active-turn"
         = "lastTurnId 'active-turn' identifies an in-progress turn"
      && T.attached_cutoff_error ~turn_id:"active-turn"
         = "turn not found: active-turn");
   check "inheriting fork preserves parent config either mode"
     (let parent =
        {
          T.model = "model-x";
          T.reasoning_effort = Some "high";
          T.service_tier = Some "tier-1";
          T.disabled_plugin_ids = [ "unused@plugin" ];
          T.base_instructions = Some "Retain these base instructions.";
          T.developer_instructions =
            Some "Retain this system policy context.";
          T.plan_instructions =
            Some "Keep the parent's planning instructions.";
          T.dynamic_tools = [ "parent_tool" ];
          T.prompt_cache_key = "parent-key";
        }
      in
      let child = T.inherit_parent_config parent in
      child.T.child_model = "model-x"
      && child.T.child_reasoning_effort = Some "high"
      && child.T.child_service_tier = Some "tier-1"
      && child.T.child_disabled_plugin_ids = [ "unused@plugin" ]
      && child.T.child_path = None
      && child.T.child_prompt_cache_key = "parent-key"
      && child.T.child_dynamic_tools = [ "parent_tool" ]);
   check "prediction unload delay validation verbatim"
     (T.unload_delay_error ~value_text:"-1"
      = Some "`thread_unload_delay_secs` must be a non-negative integer"
      && T.unload_delay_error ~value_text:"18446744073709551615"
         = Some "`thread_unload_delay_secs` is too large"
      && T.unload_delay_error ~value_text:"0" = None);
   check "fork option disables mcp only incremental lite prediction"
     (not
        (T.disables_prediction_mcp ~disable_mcp:false
           ~incremental_tools:true ~responses_lite:true)
      && T.disables_prediction_mcp ~disable_mcp:true
           ~incremental_tools:true ~responses_lite:true
      && not
           (T.disables_prediction_mcp ~disable_mcp:true
              ~incremental_tools:false ~responses_lite:true)
      && not
           (T.disables_prediction_mcp ~disable_mcp:true
              ~incremental_tools:true ~responses_lite:false)
      && T.prediction_notice_counts ~disables:true = [ 0; 1; 0 ]
      && T.prediction_notice_counts ~disables:false = [ 0; 0; 0 ]
      && T.mcp_unavailable_notice
         = "MCP tools are unavailable for this request.");
   check "inheriting fork rejects invalid prediction flags in order"
     (T.prediction_head_guard ~prediction_mode:true ~disable_mcp:false
        ~ephemeral:false ~has_config_overrides:false
      = Some "`experimentalPredictionMode` requires `ephemeral: true`"
      && T.prediction_head_guard ~prediction_mode:false ~disable_mcp:true
           ~ephemeral:false ~has_config_overrides:false
         = Some
             "`experimentalDisablePredictionMcp` requires \
              `experimentalPredictionMode: true`"));

  (* deepening round 35: turn input / client metadata core *)
  (let module T =
     Codex_appserver
     .Codex_appserver_turn_input_client_metadata_semantics
   in
   check_eq "deepening35 modules transcribed" "14"
     (string_of_int (List.length T.transcribed_modules));
   check "additional context name validation shapes"
     (let entry name =
        { T.value = "v"; T.kind = T.Untrusted; T.name }
      in
      T.validate_context_entry (entry (Some "browser")) = Ok ()
      && T.validate_context_entry (entry (Some "a")) = Ok ()
      && T.validate_context_entry (entry (Some "browser_2")) = Ok ()
      && T.validate_context_entry
           (entry (Some (String.make 64 'a')))
         = Ok ()
      && T.validate_context_entry (entry None) = Ok ()
      && T.validate_context_entry (entry (Some "agent.browser"))
         = Error
             "additional context name must match [a-z][a-z0-9_]{0,63}"
      && T.validate_context_entry
           (entry (Some (String.make 65 'a')))
         = Error
             "additional context name must match [a-z][a-z0-9_]{0,63}");
   check "additional context application name rejected first"
     (T.validate_context_entry
        { T.value = "v"; T.kind = T.Application;
          T.name = Some "browser" }
      = Error
          "additional context name is only supported for untrusted \
           context"
      && T.validate_context_map
           [
             ( "b",
               { T.value = "v"; T.kind = T.Untrusted;
                 T.name = Some "Bad" } );
             ( "a",
               { T.value = "v"; T.kind = T.Application;
                 T.name = Some "browser" } );
           ]
         = Error
             "additional context name is only supported for \
              untrusted context");
   check "additional context keep replace clear"
     (let cur =
        [ ("k", { T.value = "v"; T.kind = T.Untrusted; T.name = None }) ]
      in
      T.apply_context_update ~current:cur T.Keep = cur
      && T.apply_context_update ~current:cur (T.Replace []) = []
      && T.context_history_retained_after_clear);
   check "additional context tool output rendering"
     ((match
         T.render_context_entry ~tool_outputs:true ~key:"custom_source"
           { T.value = "source value"; T.kind = T.Untrusted;
             T.name = Some "browser" }
       with
      | T.Tool_output
          { output_name; output_namespace; output_text;
            output_call_id } ->
          output_name = "browser" && output_namespace = "agent"
          && output_text = "source value" && output_call_id = None
      | T.Context_message _ -> false)
      && (match
            T.render_context_entry ~tool_outputs:true
              ~key:"custom_source"
              { T.value = "source value"; T.kind = T.Untrusted;
                T.name = None }
          with
         | T.Tool_output { output_name; _ } ->
             output_name = "custom_source"
         | T.Context_message _ -> false));
   check "additional context legacy message rendering"
     ((match
         T.render_context_entry ~tool_outputs:false
           ~key:"custom_source"
           { T.value = "source value"; T.kind = T.Untrusted;
             T.name = Some "browser" }
       with
      | T.Context_message { message_role; message_text } ->
          message_role = "user" && message_text
             = "<external_custom_source>source value</external_custom_source>"
      | T.Tool_output _ -> false)
      && (match
            T.render_context_entry ~tool_outputs:true
              ~key:"application"
              { T.value = "ctx"; T.kind = T.Application; T.name = None }
          with
         | T.Context_message { message_role; message_text } ->
             message_role = "developer"
             && message_text = "<application>ctx</application>"
         | T.Tool_output _ -> false));
   check "derived tool name from unnamed source key"
     (T.tool_name_from_key "Browser Tab/\t\195\169-_2"
      = "Browser_Tab_2"
      && T.tool_name_from_key "Browser_Tab_2" = "Browser_Tab_2"
      && T.tool_name_from_key ("!" ^ String.make 128 'A' ^ "z")
         = String.make 128 'A'
      && T.tool_name_from_key "!?" = "untrusted_content");
   check "additional context selection getter and injected keys"
     (let part getter injected =
        T.partition_context_keys ~getter_enabled:getter
          ~injected_keys:injected [ "automation_run" ]
      in
      part false None = ([ "automation_run" ], [])
      && part true None = ([], [ "automation_run" ])
      && part true (Some []) = ([], [ "automation_run" ])
      && part true (Some [ "automation_run" ])
         = ([ "automation_run" ], [])
      && not T.deferred_index_can_defer);
   check "deferred world state index entry"
     ((match
        T.deferred_index_entry [ "automation_run"; "automation_run" ]
      with
     | Some (key, entry) ->
         key = "deferred_world_state_keys"
         && entry.T.value = "{\"keys\":[\"automation_run\"]}"
         && entry.T.kind = T.Untrusted
         && (match
               T.render_context_entry ~tool_outputs:true ~key entry
             with
            | T.Tool_output { output_name; output_namespace; _ } ->
                output_name = "deferred_world_state_keys"
                && output_namespace = "agent"
            | T.Context_message _ -> false)
     | None -> false)
      && T.deferred_index_entry [] = None);
   check "scheduled prompt record each run and preview"
     (let text =
        "Automation: Project report\nAutomation ID: project-report\n\
         Automation memory: /automations/project-report/memory.md\n\
         Last run: never\n\nCheck the project."
      in
      let entries =
        [
          ( "automation_run",
            { T.value = text; T.kind = T.Untrusted;
              T.name = Some "automation_run" } );
          ( "browser_tabs",
            { T.value = "Project page"; T.kind = T.Untrusted;
              T.name = Some "browser_tabs" } );
        ]
      in
      (match
         T.scheduled_prompt_record ~input_empty:true
           ~source:"automation_run" entries
       with
      | Some record ->
          record.T.record_name = "automation_run"
          && record.T.record_namespace = "agent"
          && record.T.record_output = text
          && record.T.record_kind = "automation"
          && not record.T.record_is_steer
      | None -> false)
      && T.scheduled_prompt_record ~input_empty:false
           ~source:"automation_run" entries
         = None
      && T.scheduled_prompt_preview text = "Check the project.");
   check "tool call metadata stripped from raw notification"
     (T.public_passthrough_fields
        [ "turn_id"; "executed_tool_calls"; "tool_calls_complete";
          "cell_id" ]
      = [ "turn_id" ]
      && T.model_follow_up_keeps_executed_calls
      && T.captured_tool_result_metadata ~analytics_enabled:None
      && T.captured_tool_result_metadata
           ~analytics_enabled:(Some true)
      && not
           (T.captured_tool_result_metadata
              ~analytics_enabled:(Some false)));
   check "raw response usage amount verbatim and exclude header"
     (T.usage_amount ~upstream_metadata_amount:None = None
      && T.usage_amount ~upstream_metadata_amount:(Some "0")
         = Some "0"
      && T.usage_amount
           ~upstream_metadata_amount:
             (Some "0.12345678901234567890")
         = Some "0.12345678901234567890"
      && T.x_codex_exclude ~retain_usage_attribution:true = "tools"
      && T.x_codex_exclude ~retain_usage_attribution:false
         = "tools,usage.attribution"
      && T.retain_usage_attribution ~experimental_raw_events:true
      && not (T.retain_usage_attribution ~experimental_raw_events:false));
   check "personality override reported base instructions kept"
     (T.personality_override_report ~first:T.Pragmatic
        ~next:T.Friendly
      = T.Friendly
      && T.personality_override_report ~first:T.Friendly
           ~next:T.Pragmatic
         = T.Pragmatic
      && T.personality_override_report ~first:T.Friendly
           ~next:T.Personality_none
         = T.Personality_none
      && T.personality_wire T.Personality_none = "none"
      && T.personality_override_preserves_base_instructions);
   check "originator header defaults to client name"
     (T.originator_header ~service_name:None
        ~client_name:"codex-test-originator"
      = Some "codex-test-originator");
   check "direct input rejected only v2 thread spawn subagent"
     (T.direct_input_rejection ~uses_v2_runtime:true
        ~thread_spawn_subagent:true
      = Some
          ( -32600,
            "direct app-server input is not allowed for multi-agent \
             v2 sub-agents" )
      && T.direct_input_rejection ~uses_v2_runtime:false
           ~thread_spawn_subagent:true
         = None
      && T.direct_input_rejection ~uses_v2_runtime:true
           ~thread_spawn_subagent:false
         = None
      && T.listed_can_accept_direct_input ~uses_v2_runtime:true
           ~thread_spawn_subagent:true
         = Some false
      && List.length T.direct_input_guarded_methods = 17
      && List.mem "turn/start" T.direct_input_guarded_methods
      && List.mem "thread/goal/clear" T.direct_input_guarded_methods);
   check "inject items agent mail exception"
     (T.inject_items_allowed [ T.Agent_message ]
      && not (T.inject_items_allowed [ T.Developer_message ])
      && not
           (T.inject_items_allowed
              [ T.Agent_message; T.Developer_message ])
      && not (T.inject_items_allowed [ T.Wrapped_item ]));
   check "command execution process id launch failure"
     (let started = T.command_started ~launched_process_id:None in
      let completed =
        T.command_completed ~launched_process_id:None
          ~exit_code:None ~diagnostic:(Some "missing cwd")
      in
      started.T.process_id = None
      && started.T.status = T.In_progress
      && completed.T.process_id = started.T.process_id
      && completed.T.status = T.Failed
      && completed.T.exit_code = Some (-1)
      && completed.T.duration_ms = Some 0
      && (match completed.T.aggregated_output with
         | Some output ->
             String.length output > 38
             && String.sub output 0 38
                = "Failed to create unified exec process:"
         | None -> false));
   check "command execution process id success agrees"
     (let started =
        T.command_started ~launched_process_id:(Some "uexec-1")
      in
      let completed =
        T.command_completed ~launched_process_id:(Some "uexec-1")
          ~exit_code:(Some 0) ~diagnostic:None
      in
      started.T.process_id = completed.T.process_id
      && completed.T.status = T.Completed
      && completed.T.exit_code = Some 0);
   check "trusted plugin attribution relative script path"
     (T.plugin_attribution
        ~plugin_id:"google-calendar@openai-api-curated"
        ~plugin_root:"/home/plugins/cache/openai-api-curated/google-calendar/01234567"
        ~script_path:
          "/home/plugins/cache/openai-api-curated/google-calendar/01234567/scripts/run.sh"
      = Some ("google-calendar@openai-api-curated", "scripts/run.sh")
      && T.plugin_script_path ~plugin_root:"/root"
           ~script_path:"/elsewhere/run.sh"
         = None);
   check "client metadata reserved keys filtered"
     (T.filter_extra_metadata
        [
          ("parent_response_id", "client-correlation");
          ("fiber_run_id", "fiber-start-123");
          ("origin", "gaas");
          ("context_window_id", "client-supplied");
          ("turn_trigger", "client-supplied");
          ("thread_id", "spoofed-thread");
          ("turn_id", "spoofed-turn");
        ]
      = [
          ("parent_response_id", "client-correlation");
          ("fiber_run_id", "fiber-start-123");
          ("origin", "gaas");
        ]
      && List.length T.reserved_metadata_keys = 41
      && T.initial_window_number = 0
      && T.turn_metadata_nested_key = "x-codex-turn-metadata"
      && not (List.mem "parent_response_id" T.flat_client_metadata_keys));
   check "client metadata replacement patch and dictation capture"
     (let start =
        {
          T.replacement =
            Some
              [
                ("fiber_run_id", "fiber-start-123");
                ("codex_app_used_dictation", "false");
                ("source", "snapshot-source");
                ("start_only", "start-value");
                ( "misalignment_override",
                  "{\"review_target\":\"RB._~:-opaque\"}" );
              ];
          T.patch = Some [ ("source", "initial-source") ];
        }
      in
      let used, start = T.take_dictation start in
      let current = T.update_client_metadata ~current:[] start in
      used = Some false
      && List.assoc_opt "source" current = Some "initial-source"
      && List.assoc_opt "codex_app_used_dictation" current = None
      && List.assoc_opt "fiber_run_id" current
         = Some "fiber-start-123");
   check "client metadata steer patch keeps start only replacement drops"
     (let current =
        [
          ("fiber_run_id", "fiber-start-123");
          ("source", "initial-source");
          ("start_only", "start-value");
          ( "misalignment_override",
            "{\"review_target\":\"RB._~:-opaque\"}" );
        ]
      in
      let steer =
        [
          ("fiber_run_id", "fiber-steer-456");
          ("origin", "gaas");
          ("source", "steer-source");
          ("misalignment_override", "{\"review_target\":\"RC\"}");
        ]
      in
      let patched =
        T.update_client_metadata ~current
          { T.replacement = None; T.patch = Some steer }
      in
      let replaced =
        T.update_client_metadata ~current
          { T.replacement = Some steer; T.patch = None }
      in
      List.assoc_opt "start_only" patched = Some "start-value"
      && List.assoc_opt "start_only" replaced = None
      && List.assoc_opt "source" patched = Some "steer-source"
      && List.assoc_opt "origin" replaced = Some "gaas"
      && List.assoc_opt "misalignment_override" patched
         = Some "{\"review_target\":\"RB._~:-opaque\"}"
      && List.assoc_opt "misalignment_override" replaced
         = Some "{\"review_target\":\"RB._~:-opaque\"}"
      && T.analytics_turn_source patched = Some "steer-source");
   check "subagent inherits spawn metadata without routing intent"
     (T.client_metadata_for_child
        [
          ("cost_center", "before");
          ("parent_response_id", "root-only");
          ("mcp_request_meta", "{\"selected_connector_ids\":[]}");
          ("misalignment_override", "{\"review_target\":\"root-only\"}");
        ]
      = [ ("cost_center", "before") ]
      && T.spawn_parent_turn_id ~spawning_turn_id:"turn-1" = "turn-1");
   check "lineage fields fork review subagent"
     (T.lineage_fields (T.Fork_lineage "source-1")
      = [ ("forked_from_thread_id", "source-1") ]
      && T.lineage_fields (T.Review_lineage "thread-1")
         = [ ("parent_thread_id", "thread-1") ]
      && T.subagent_header (T.Review_lineage "thread-1")
         = Some "review"
      && T.lineage_fields
           (T.Subagent_lineage ("parent-1", "guardian"))
         = [ ("parent_thread_id", "parent-1");
             ("subagent_kind", "guardian") ]
      && T.clear_forked_from_when_parent
           [ ("parent_thread_id", "p"); ("forked_from_thread_id", "f") ]
         = [ ("parent_thread_id", "p") ]);
   check "workspace kind inference tui project assignment"
     (T.infer_workspace_kind ~client_name:(Some "codex-tui")
        ~has_client_user_message_id:true ~assigned_to_project:true
      = Some "project"
      && T.infer_workspace_kind ~client_name:(Some "codex-tui")
           ~has_client_user_message_id:true
           ~assigned_to_project:false
         = Some "projectless"
      && T.infer_workspace_kind ~client_name:(Some "codex-tui")
           ~has_client_user_message_id:false
           ~assigned_to_project:true
         = None
      && T.infer_workspace_kind ~client_name:(Some "other")
           ~has_client_user_message_id:true
           ~assigned_to_project:true
         = None
      && T.workspace_kind ~client_value:(Some "custom")
           ~inferred:(Some "project")
         = Some "custom");
   check "extra metadata bounds and key shape"
     (T.max_extra_metadata_entries = 16
      && T.max_extra_metadata_key_bytes = 64
      && T.max_extra_metadata_value_bytes = 128
      && T.valid_extra_metadata_key "fiber_run_id"
      && not (T.valid_extra_metadata_key "1bad")
      && not (T.valid_extra_metadata_key "bad key")));


  (* deepening round 36: thread sample / prediction / luna core *)
  (let module T =
     Codex_appserver.Codex_appserver_thread_sample_prediction_semantics
   in
   check_eq "deepening36 modules transcribed" "8"
     (string_of_int (List.length T.transcribed_modules));
   check "sample params serialization defaults"
     (T.params_serialized_keys T.default_params
      = [ "threadId"; "expectedTurnId"; "prompt"; "model"; "effort";
          "threadSource"; "turnTrigger"; "responsesapiClientMetadata";
          "interruptOnCancel" ]
      && List.mem "allowInProgressTurn"
           (T.params_serialized_keys
              { T.default_params with
                T.allow_in_progress_turn = true; T.stream = true;
                T.disable_mcp = true })
      && T.sample_timeout_secs = 30
      && T.max_output_bytes = 65536
      && T.delta_channel_buffer = 16);
   check "sample admission nonblank guard"
     (T.admission_guard ~expected_turn_id:" " ~prompt:"Predict"
      = Some
          (T.Invalid_request
             "thread/sample requires a nonblank expectedTurnId and prompt")
      && T.admission_guard ~expected_turn_id:"t1" ~prompt:""
         = Some
             (T.Invalid_request
                "thread/sample requires a nonblank expectedTurnId and \
                 prompt")
      && T.admission_guard ~expected_turn_id:"t1" ~prompt:"Predict"
         = None);
   check "sample source guard order idle before persistent"
     (let src running ephemeral =
        { T.loaded = true; T.running; T.ephemeral;
          T.non_root_agent = false; T.has_rollout = true }
      in
      T.source_guard ~allow_in_progress_turn:false (src true true)
      = Some (T.Invalid_request "sample source must be idle")
      && T.source_guard ~allow_in_progress_turn:true (src true true)
         = Some
             (T.Invalid_request
                "sample source must be a persistent root thread")
      && T.source_guard ~allow_in_progress_turn:false (src false false)
         = None
      && T.source_guard ~allow_in_progress_turn:false
           { (src false false) with T.loaded = false }
         = Some
             (T.Invalid_request "thread/sample requires a loaded source"));
   check "sample latest turn admission finished and in progress"
     (T.latest_turn_admission ~allow_in_progress_turn:false
        ~latest_turn_id:(Some "t1") ~latest_in_progress:false
        ~expected_turn_id:"t1"
      = Ok false
      && T.latest_turn_admission ~allow_in_progress_turn:true
           ~latest_turn_id:(Some "t1") ~latest_in_progress:false
           ~expected_turn_id:"t1"
         = Ok false
      && T.latest_turn_admission ~allow_in_progress_turn:true
           ~latest_turn_id:(Some "t1") ~latest_in_progress:true
           ~expected_turn_id:"t1"
         = Ok true
      && T.latest_turn_admission ~allow_in_progress_turn:false
           ~latest_turn_id:(Some "t1") ~latest_in_progress:true
           ~expected_turn_id:"t1"
         = Error
             (T.Invalid_request
                "sample source turn must be the latest finished turn")
      && T.latest_turn_admission ~allow_in_progress_turn:true
           ~latest_turn_id:(Some "t2") ~latest_in_progress:false
           ~expected_turn_id:"t1"
         = Error
             (T.Invalid_request
                "sample source turn must be the latest turn"));
   check "sample source changed only non in progress"
     (T.source_changed_guard ~allow_in_progress_turn:false
        ~revision_before:3 ~revision_after:4
      = Some (T.Invalid_request "sample source changed")
      && T.source_changed_guard ~allow_in_progress_turn:true
           ~revision_before:3 ~revision_after:4
         = None);
   check "sample fork plan defaults and mcp gate"
     (let plan disable_mcp lite additional =
        T.fork_plan
          { T.default_params with T.disable_mcp }
          ~config_model:None ~snapshot_model:"gpt-5.4"
          ~supports_effort_updates:true ~provider_openai:true
          ~responses_lite:lite
          ~history_has_additional_tools:additional
          ~source_in_progress:false
      in
      let p = plan false true true in
      p.T.ephemeral && p.T.agent_interrupt_message_enabled
      && p.T.reasoning_effort_override_enabled
      && p.T.auto_compaction_disabled && p.T.sample_thread_marker
      && p.T.session_source = "thread_sample"
      && p.T.thread_source = "thread_sample"
      && p.T.model = "gpt-5.4" && not p.T.mcp_servers_disabled
      && (plan true true true).T.mcp_servers_disabled
      && not (plan true false true).T.mcp_servers_disabled
      && not (plan true true false).T.mcp_servers_disabled);
   check "sample model override local announcement sequence"
     (T.model_sequence ~parent_model:"gpt-5.4"
        ~param_model:(Some "gpt-5.4-mini")
      = [ "gpt-5.4"; "gpt-5.4-mini"; "gpt-5.4"; "gpt-5.4" ]
      && T.model_announcement ~param_model:(Some "gpt-5.4-mini")
         = Some
             "<model_instructions>\nThe current model is \
              gpt-5.4-mini.\n</model_instructions>"
      && T.model_announcement ~param_model:None = None
      && T.resolve_model ~param_model:None
           ~config_model:(Some "cfg") ~snapshot_model:"snap"
         = "cfg");
   check "sample effort baseline pinned or selected update trailing"
     (T.request_effort_baseline ~overrides_enabled:true
        ~initial_effort:"high" ~selected_effort:"low"
      = "high"
      && T.request_effort_baseline ~overrides_enabled:false
           ~initial_effort:"high" ~selected_effort:"low"
         = "low"
      && T.request_effort_baseline ~overrides_enabled:true
           ~initial_effort:"low" ~selected_effort:"medium"
         = "low"
      && T.trailing_configuration_update
           ~resolved_effort:(Some "medium")
         = Some
             "{\"type\":\"configuration_update\",\"reasoning\":\
              {\"effort\":\"medium\"}}"
      && T.trailing_configuration_update ~resolved_effort:None = None);
   check "sample effort dropped unsupported model or provider"
     (T.resolve_effort ~param_effort:(Some "medium")
        ~supports_effort_updates:false ~provider_openai:true
      = None
      && T.resolve_effort ~param_effort:(Some "medium")
           ~supports_effort_updates:true ~provider_openai:false
         = None
      && T.resolve_effort ~param_effort:(Some "high")
           ~supports_effort_updates:true ~provider_openai:true
         = Some "high");
   check "sample turn metadata spoof proof parent clean"
     (let meta =
        T.sample_turn_metadata
          { T.default_params with
            T.thread_source = Some "composer_predictions";
            T.turn_trigger = Some "composer_predictions" }
          ~client_metadata:
            [ ("generation_trigger", "composer_prediction");
              ("turn_trigger", "client-supplied") ]
      in
      List.assoc_opt "thread_source" meta
      = Some "composer_predictions"
      && List.assoc_opt "turn_trigger" meta
         = Some "composer_predictions"
      && List.assoc_opt "generation_trigger" meta
         = Some "composer_prediction"
      && T.sample_turn_metadata T.default_params ~client_metadata:[]
         = [ ("thread_source", "thread_sample") ]);
   check "sample finished context preserved source unchanged"
     (let ctx status =
        T.finished_source_context ~parent_status:status
          ~parent_id:"parent" ~service_tier:(Some "priority")
          ~compaction_encrypted_content:
            (Some "sample-test-compacted-parent")
      in
      let c = ctx "completed" in
      c.T.snapshot_markers = 0 && c.T.aborted_markers = 0
      && (ctx "interrupted").T.aborted_markers = 1
      && (ctx "failed").T.aborted_markers = 0
      && c.T.service_tier = Some "priority"
      && c.T.has_parent_dynamic_tool
      && c.T.has_request_permissions_tool
      && c.T.source_rollout_unchanged
      && not c.T.thread_started_notified
      && c.T.loaded_threads = [ "parent" ]);
   check "sample in progress capture snapshot pending aborted"
     (let items =
        T.capture_in_progress
          ~history:[ "summary" ]
          ~pending_call:(Some ("pending-call", "parent_tool"))
          ~prompt:"Predict"
      in
      T.marker_counts items = (1, 0)
      && List.mem
           (T.Function_call_output ("pending-call", "aborted"))
           items
      && (match List.rev items with
          | T.Sample_prompt "Predict" :: T.Snapshot_note :: _ -> true
          | _ -> false)
      && T.snapshot_note_rendered
         = "<thread_snapshot>\nThis snapshot is a copy of the source \
            thread\xe2\x80\x99s history taken while its turn was still \
            running. Making the copy did not stop the source turn. A \
            tool call that was pending at capture may appear as \
            \"aborted\" in this copy.\n</thread_snapshot>");
   check "sample compaction without pending call no call items"
     (let items =
        T.capture_in_progress
          ~history:[ "Mid-turn compaction summary" ]
          ~pending_call:None ~prompt:"Predict"
      in
      T.marker_counts items = (1, 0)
      && not
           (List.exists
              (function
                | T.Function_call _ | T.Function_call_output _ -> true
                | _ -> false)
              items));
   check "sample skips inherited stop hooks"
     (T.stop_hook_runs ~parent_runs:1 ~is_sample_child:true = 1
      && T.stop_hook_runs ~parent_runs:1 ~is_sample_child:false = 2);
   check "sample collect text usage commentary excluded"
     (match
        T.collect_response ~stream:false
          [ T.Item_done_message
              { role = "assistant"; phase = Some "commentary";
                parts = [ (true, "Checking") ] };
            T.Item_done_reasoning;
            T.Item_done_message
              { role = "assistant"; phase = None;
                parts = [ (true, "Continue") ] };
            T.Completed
              { response_id = "sample";
                usage = Some (100, 80, 5) } ]
      with
      | Ok (r, []) ->
          r.text = Some "Continue" && r.T.input_tokens = Some 100
          && r.T.cached_input_tokens = Some 80
          && r.T.output_tokens = Some 5
      | _ -> false);
   check "sample collect custom tool null text partial delta"
     (let events =
        [ T.Item_added_message
            { role = "assistant"; phase = None;
              text = "Discard this partial answer" };
          T.Item_added_tool "custom_tool_call";
          T.Item_done_message
            { role = "assistant"; phase = None;
              parts = [ (true, "Discard this answer too") ] };
          T.Completed
            { response_id = "blocked";
              usage = Some (100, 80, 5) } ]
      in
      (match T.collect_response ~stream:true events with
       | Ok (r, [ "Discard this partial answer" ]) ->
           r.text = None && r.response_id = "blocked"
           && r.T.input_tokens = Some 100
       | _ -> false)
      && (match T.collect_response ~stream:false events with
          | Ok (r, []) -> r.text = None
          | _ -> false));
   check "sample collect streamed deltas assembled tail"
     (match
        T.collect_response ~stream:true
          [ T.Item_added_message
              { role = "assistant"; phase = Some "commentary";
                text = "" };
            T.Text_delta "Progress";
            T.Item_done_message
              { role = "assistant"; phase = Some "commentary";
                parts = [ (true, "Progress") ] };
            T.Item_added_message
              { role = "assistant"; phase = None; text = "Con" };
            T.Text_delta "tinu";
            T.Text_delta "e";
            T.Item_done_message
              { role = "assistant"; phase = None;
                parts = [ (true, "Continue") ] };
            T.Item_done_message
              { role = "assistant"; phase = None;
                parts = [ (true, "!") ] };
            T.Completed { response_id = "sample"; usage = None } ]
      with
      | Ok (r, deltas) ->
          r.text = Some "Continue!"
          && deltas = [ "Con"; "tinu"; "e"; "!" ]
          && r.T.input_tokens = None
      | _ -> false);
   check "sample collect stream error after tool not hidden"
     (T.collect_response ~stream:false
        [ T.Item_added_tool "function_call";
          T.Stream_error "quota exceeded" ]
      = Error (T.Internal "sample failed: quota exceeded")
      && T.guard_error_code (T.Internal "x") = -32603
      && T.collect_response ~stream:false []
         = Error
             (T.Internal "sample stream ended before completion"));
   check "sample collect blank text null and output limit"
     ((match
         T.collect_response ~stream:false
           [ T.Item_done_message
               { role = "assistant"; phase = None;
                 parts = [ (true, "  ") ] };
             T.Completed { response_id = "r"; usage = None } ]
       with
       | Ok (r, _) -> r.text = None
       | _ -> false)
      && T.collect_response ~stream:false
           [ T.Item_done_message
               { role = "assistant"; phase = None;
                 parts = [ (true, String.make 65537 'a') ] };
             T.Completed { response_id = "r"; usage = None } ]
         = Error (T.Internal "sample output exceeds limit"));
   check "sample task event decisions interaction stopped"
     (T.task_event_decision T.Capture_result = `Deliver
      && T.task_event_decision (T.Turn_complete None)
         = `Fail (T.Internal "sample completed without a response")
      && T.task_event_decision T.Turn_aborted
         = `Fail (T.Internal "sample turn stopped")
      && T.task_event_decision
           (T.Interaction_request "DynamicToolCallRequest")
         = `Fail
             (T.Internal "sample turn requires client interaction")
      && List.length T.interaction_requests = 6
      && T.admission_decision ~started:false
         = Some (T.Internal "sample turn was not admitted"));
   check "sample stop timeout cancel parent responsive reclaim"
     (T.stop_error T.Timeout = T.Internal "sample timed out"
      && T.stop_error T.Cancel = T.Internal "sample canceled"
      && T.cancel_is_idempotent && T.cancel_response_keys = []
      && T.parent_responsive_during_sample
      && T.child_reclaimed_after_stop);
   check "sample finish cleanup precedence source stamped"
     (let response =
        { T.source_turn_id = ""; response_id = "sample";
          text = Some "Continue"; T.input_tokens = None;
          T.cached_input_tokens = None; T.output_tokens = None }
      in
      (match
         T.finish_sample ~result:(Ok response) ~cleanup_error:None
           ~expected_turn_id:"t1"
       with
       | Ok r -> r.T.source_turn_id = "t1"
       | Error _ -> false)
      && T.finish_sample
           ~result:(Error (T.Internal "sample canceled"))
           ~cleanup_error:(Some "cleanup failed")
           ~expected_turn_id:"t1"
         = Error (T.Internal "sample canceled")
      && T.intercept_decision ~kind:"Generation" ~registered:true
      && not (T.intercept_decision ~kind:"Compaction" ~registered:true));
   check "daybreak source selections sample omits program"
     (List.for_all
        (fun (selection, wire) ->
          T.source_access_program selection
          = Option.map (fun w -> ("cyber", w)) wire
          && T.sample_access_program selection = None)
        T.program_selections
      && List.length T.program_selections = 4
      && T.program_wire T.Daybreak_red = "daybreak_red"
      && T.program_wire T.Standard = "standard");
   check "daybreak prediction model discovery and override"
     (T.prediction_model ~param_model:None ~parent_model:"gpt-5.4"
      = "gpt-5.4"
      && T.prediction_model ~param_model:(Some "gpt-5.4-mini")
           ~parent_model:"gpt-5.4"
         = "gpt-5.4-mini"
      && T.daybreak_enrolled ~feature_enabled:true
           ~param_enrolled:(Some false)
      && not
           (T.daybreak_enrolled ~feature_enabled:false
              ~param_enrolled:(Some true)));
   check "daybreak prediction source recording invalidation"
     (T.record_prediction_source ~non_root_agent:false
        ~feature_enabled:true ~selection_matches_turn:true
        ~saved_resolution_valid:true
      = `Recorded
      && T.record_prediction_source ~non_root_agent:true
           ~feature_enabled:true ~selection_matches_turn:true
           ~saved_resolution_valid:true
         = `Not_recorded
      && T.record_prediction_source ~non_root_agent:false
           ~feature_enabled:true ~selection_matches_turn:false
           ~saved_resolution_valid:true
         = `Cleared
      && T.invalidate_for_model_switch ~recorded_turn_id:"t1"
           ~switch_turn_id:"t1" ~has_selection:true
      && not
           (T.invalidate_for_model_switch ~recorded_turn_id:"t1"
              ~switch_turn_id:"t2" ~has_selection:true));
   check "luna reserve header eligibility matrix"
     (not (T.luna_header_sent ~supports_luna_reserve:false
             ~auth:T.Chatgpt)
      && T.luna_header_sent ~supports_luna_reserve:true
           ~auth:T.Chatgpt
      && not
           (T.luna_header_sent ~supports_luna_reserve:true
              ~auth:T.Fedramp)
      && not
           (T.luna_header_sent ~supports_luna_reserve:true
              ~auth:T.Personal_access_token)
      && T.luna_header = ("x-openai-codex-luna-reserve", "1")
      && T.usage_path = "/api/codex/usage");
   check "luna reserve params defaults lightweight poll"
     (T.luna_params_of_shape `Omitted = (false, false)
      && T.luna_params_of_shape `Null = (false, false)
      && T.luna_params_of_shape `Empty_object = (false, false)
      && T.luna_params_of_shape (`Object (true, true)) = (true, true)
      && T.reset_credits_summary ~exclude_details:true
           ~available_count:2 ~credits:[]
         = (2, None)
      && T.reset_credits_summary ~exclude_details:false
           ~available_count:2 ~credits:[]
         = (2, Some [])
      && not (T.detailed_credits_fetched ~exclude_details:true)
      && T.reset_credits_path
         = "/api/codex/rate-limit-reset-credits"));



  (* deepening round 37: thread/turn settings + metadata core *)
  (let module T =
     Codex_appserver
     .Codex_appserver_thread_turn_settings_metadata_semantics
   in
   check_eq "deepening37 modules transcribed" "8"
     (string_of_int (List.length T.transcribed_modules));
   let env_a =
     { T.environment_id = "remote-a"; cwd = "/w";
       runtime_workspace_roots = [ "/w" ] }
   in
   let env_b = { env_a with T.environment_id = "remote-b" } in
   let base : T.thread_settings =
     { model = "mock-model"; service_tier = None; effort = None;
       cwd = "/w"; environments = Some [];
       disabled_plugin_ids = []; approval_policy = "never";
       approvals_reviewer = "user"; sandbox_policy = "readOnly";
       active_permission_profile = Some ":read-only";
       personality = None }
   in
   let upd u =
     match T.apply_thread_settings_update base u with
     | Ok pair -> pair
     | Error _ -> (base, false)
   in
   check "environments attach replace preserve clear, notify on change"
     (let s1, n1 =
        upd { T.empty_thread_settings_update with
              u_environments = T.Value [ env_a ] }
      in
      let s2, n2 =
        match
          T.apply_thread_settings_update s1
            { T.empty_thread_settings_update with
              u_environments = T.Value [ env_b ] }
        with Ok pair -> pair | Error _ -> (s1, false)
      in
      let same, n3 =
        match
          T.apply_thread_settings_update s2
            { T.empty_thread_settings_update with
              u_environments = T.Value [ env_b ] }
        with Ok pair -> pair | Error _ -> (s2, true)
      in
      let preserved, _ =
        match
          T.apply_thread_settings_update s2
            { T.empty_thread_settings_update with
              u_environments = T.Null }
        with Ok pair -> pair | Error _ -> (s2, false)
      in
      let cleared, n4 =
        match
          T.apply_thread_settings_update s2
            { T.empty_thread_settings_update with
              u_environments = T.Value [] }
        with Ok pair -> pair | Error _ -> (s2, false)
      in
      s1.environments = Some [ env_a ] && n1
      && s2.environments = Some [ env_b ] && n2
      && same.environments = Some [ env_b ] && not n3
      && preserved.environments = Some [ env_b ]
      && cleared.environments = Some [] && n4
      && not (T.approval_policy_admitted
                ~allowed_approval_policies:[ "never" ] "on-request"));
   check "disabled plugin ids replace preserve clear without inference"
     (let seq =
        List.fold_left
          (fun (settings, _) patch ->
            match
              T.apply_thread_settings_update settings
                { T.empty_thread_settings_update with
                  u_disabled_plugin_ids = patch }
            with Ok pair -> pair | Error _ -> (settings, false))
          (base, false)
          [ T.Value [ "slack@openai"; "notion@openai" ];
            T.Value [ "slack@openai" ]; T.Absent; T.Null;
            T.Value [] ]
      in
      (fst seq).disabled_plugin_ids = []
      && T.apply_list_patch [ "slack@openai" ] T.Null
         = ([ "slack@openai" ], false));
   check "disabled plugin ids restore from fork boundary"
     (let snapshots = [ (1, [ "slack@openai" ]); (2, []) ] in
      T.disabled_plugin_ids_at_fork ~current:[] ~snapshots
        ~boundary:None = []
      && T.disabled_plugin_ids_at_fork ~current:[] ~snapshots
           ~boundary:(Some 1) = [ "slack@openai" ]
      && T.disabled_plugin_ids_on_resume ~current:[] = []);
   check "thread settings notify, future turns, loaded metadata wins"
     (let s, notify =
        upd { T.empty_thread_settings_update with
              u_collaboration_model = T.Value "model-x";
              u_service_tier = T.Value "priority" }
      in
      notify && s.model = "model-x"
      && s.service_tier = Some "priority"
      && T.service_tier_request_value ~model_supports_tier:false
           s.service_tier = None
      && T.loaded_metadata ~live_model:"model-x" ~live_effort:None
           ~stored_model:"stored-model" ~stored_effort:(Some "low")
         = ("model-x", None)
      && T.unsubscribe_status ~subscribed:true = ("unsubscribed", false)
      && T.unsubscribe_status ~subscribed:false
         = ("notSubscribed", false));
   check "cwd retargets default environment"
     (let local =
        { T.environment_id = "local"; cwd = "/old";
          runtime_workspace_roots = [ "/old" ] }
      in
      let s, _ =
        match
          T.apply_thread_settings_update
            { base with environments = Some [ local ] }
            { T.empty_thread_settings_update with
              u_cwd = T.Value "/new" }
        with Ok pair -> pair | Error _ -> (base, false)
      in
      s.cwd = "/new"
      && s.environments
         = Some [ { T.environment_id = "local"; cwd = "/new";
                    runtime_workspace_roots = [ "/new" ] } ]);
   check "null service tier uses default and omits request tier"
     (let s, notify =
        upd { T.empty_thread_settings_update with
              u_service_tier = T.Null }
      in
      notify && s.service_tier = Some "default"
      && T.service_tier_request_value ~model_supports_tier:true
           s.service_tier = None
      && T.service_tier_default_request_value = "default");
   check "permissions sandbox conflict and managed catalog"
     (T.apply_thread_settings_update base
        { T.empty_thread_settings_update with
          u_permissions = T.Value ":workspace";
          u_sandbox_policy = T.Value "dangerFullAccess" }
      = Error "`permissions` cannot be combined with `sandboxPolicy`"
      && (let allowed = [ ":read-only"; ":workspace" ] in
          let req kind network roots : T.sandbox_request =
            { kind; network_access = network; writable_roots = roots }
          in
          not (T.sandbox_request_admitted ~allowed_profiles:allowed
                 ~environment_roots:[ "/w" ]
                 (req "dangerFullAccess" false []))
          && not (T.sandbox_request_admitted ~allowed_profiles:allowed
                    ~environment_roots:[ "/w" ]
                    (req "readOnly" true []))
          && not (T.sandbox_request_admitted ~allowed_profiles:allowed
                    ~environment_roots:[ "/w" ]
                    (req "workspaceWrite" false [ "/w/extra" ]))
          && T.sandbox_request_admitted ~allowed_profiles:allowed
               ~environment_roots:[ "/w/new-workspace" ]
               (req "workspaceWrite" false [ "/w/new-workspace" ])
          && T.sandbox_request_admitted ~allowed_profiles:allowed
               ~environment_roots:[ "/tmp/project" ]
               (req "workspaceWrite" false [ "/tmp/project" ]))
      && (let s, _ =
            upd { T.empty_thread_settings_update with
                  u_approval_policy = T.Value "on-request" }
          in
          s.active_permission_profile = Some ":read-only"
          && s.sandbox_policy = "readOnly")
      && T.session_profile_preserved T.On_disk ~profile_id:"audit"
      && T.session_profile_preserved T.Inline_config
           ~profile_id:"audit"
      && T.session_profile_preserved T.Top_level_selection
           ~profile_id:":workspace");
   check "turn settings scope, unknown env, outcome mapping"
     (T.environment_scope_visibility `Turn = [ false; true; false ]
      && T.environment_scope_visibility `Thread
         = [ false; false; true ]
      && T.resolve_environment_ids ~known_ids:[ "local" ]
           [ { env_a with T.environment_id = "missing" } ]
         = Error "unknown turn environment id `missing`"
      && T.invalid_request_code = -32600
      && T.turn_settings_response T.Applied = Ok "applied"
      && T.turn_settings_response T.Target_unavailable
         = Ok "targetUnavailable"
      && T.turn_settings_response (T.Rejected "no") = Error "no");
   check "turn settings scenarios, unknown fields, null patch"
     (T.settings_scenario_models `Future = [ "A"; "A"; "B" ]
      && T.settings_scenario_models `Current = [ "A"; "B"; "A" ]
      && T.settings_scenario_models `Rejected = [ "A"; "A"; "A" ]
      && List.for_all
           (fun field ->
             T.turn_settings_unknown_field [ "threadId"; field ]
             = Some field)
           [ "personality"; "permissions"; "cwd";
             "collaborationMode"; "scope" ]
      && T.step_activation_admission
           ~destination_changes_restriction:true
         = Error
             "the destination changes the admitted node REPL \
              availability restriction"
      && (let step : T.step_settings =
            { s_model = "B"; s_effort = Some "high";
              s_summary = Some "detailed";
              s_service_tier = Some "priority" }
          in
          T.apply_turn_settings_patch step
            { T.empty_turn_settings_patch with
              p_model = T.Null; p_effort = T.Null;
              p_summary = T.Null; p_service_tier = T.Null }
          = { step with s_service_tier = None }));
   check "turn settings unavailable and feature gate"
     (T.turn_settings_outcome ~target_active:false ~admission:(Ok ())
      = T.Target_unavailable
      && T.turn_settings_gate ~step_model_switching_enabled:false
           { T.empty_turn_settings_patch with
             p_model = T.Value "B" }
         = Error
             "turn settings updates require the step_model_switching \
              feature"
      && T.turn_settings_gate ~step_model_switching_enabled:false
           { T.empty_turn_settings_patch with
             p_approvals_reviewer = T.Value "auto_review" }
         = Ok ()
      && T.reviewer_for_step ~initial:"user" ~updated:"auto_review"
           ~step_index:0 = "auto_review"
      && T.reviewer_for_step ~initial:"user" ~updated:"auto_review"
           ~step_index:1 = "user"
      && T.guardian_request_count ~initial:"user"
           ~updated:"auto_review" = 1);
   check "git metadata patch sanitize clear ephemeral"
     (T.apply_git_info_patch None
        { g_sha = T.Absent; g_branch = T.Value "feature/sidebar-pr";
          g_origin_url = T.Absent }
      = Ok (Some { T.sha = None; branch = Some "feature/sidebar-pr";
                   origin_url = None })
      && T.sanitize_git_origin_url
           "https://alice:placeholder@example.invalid/org/repo.git"
         = "https://example.invalid/org/repo.git"
      && T.apply_git_info_patch
           (Some { T.sha = Some "abc"; branch = Some "main";
                   origin_url = Some "https://example.invalid/r.git" })
           { g_sha = T.Null; g_branch = T.Null; g_origin_url = T.Null }
         = Ok None
      && T.apply_git_info_patch None
           { g_sha = T.Absent; g_branch = T.Absent;
             g_origin_url = T.Absent }
         = Error "gitInfo must include at least one field"
      && T.ephemeral_metadata_message "t1"
         = "ephemeral thread does not support metadata updates: t1"
      && T.ephemeral_section_move_message "t1"
         = "ephemeral thread does not support section moves: t1");
   check "metadata repair preserves summary"
     (let summary : T.stored_summary =
        { preview = "Stored"; created_at = 1736078400;
          archived = true; loaded = false }
      in
      T.repair_missing_row summary ~git_info:None
      = ("Stored", 1736078400, true, None));
   check "sections pin unpin order pagination"
     (T.pinned_thread_section_id
      = "01984de2-8f74-7c91-a3b2-5c5e937cf318"
      && T.pinned_thread_section_name = "Pinned"
      && T.section_list ~custom_sections:[]
         = [ (T.pinned_thread_section_id, "Pinned") ]
      && T.section_move ~known_section_ids:[] ~ephemeral:false
           ~thread_id:"t" ~section_id:(Some "unknown")
           ~before_thread_id:None ~now:1
           { section_id = None; section_position = None;
             section_entered_at = None }
         = Error "section unknown does not exist"
      && T.manual_order_move [ "a"; "b"; "c" ] ~thread_id:"c"
           ~before_thread_id:(Some "a") = [ "c"; "a"; "b" ]
      && T.section_recency_page
           ~members:[ ("older", 1); ("newer", 3); ("mid", 2) ]
           ~limit:1 ~cursor:None = ([ "newer" ], Some 1)
      && T.section_recency_page
           ~members:[ ("older", 1); ("newer", 3) ] ~limit:1
           ~cursor:(Some 1) = ([ "older" ], None)
      && T.section_list_visibility ~archived:true
           ~filter_archived:true
      && not (T.section_list_visibility ~archived:true
                ~filter_archived:false));
   check "turn metadata paging views reverts tool output"
     (let records = List.init 17 (fun i -> i) in
      let embedded, rest = T.metadata_embedded_page records in
      List.length embedded = 16 && rest = [ 16 ]
      && T.metadata_for_view ~capability:true ~view:"summary"
         = (Some "embedded", Some "revision")
      && T.metadata_for_view ~capability:true ~view:"notLoaded"
         = (None, Some "revision")
      && T.metadata_for_view ~capability:false ~view:"summary"
         = (None, None)
      && T.visible_turn_metadata ~kept_turns:[ "a"; "b"; "c" ]
         = [ "c"; "b"; "a" ]
      && T.tool_output_opens_turn ~is_steer:false ~kind:None
      && not (T.tool_output_opens_turn ~is_steer:true
                ~kind:(Some "delegation"))
      && not (T.tool_output_opens_turn ~is_steer:false
                ~kind:(Some "toolResult"))
      && T.tool_output_summary_items ~is_steer:false ~kind:None
         = ([ "prompt"; "answer" ], true)
      && T.tool_output_summary_items ~is_steer:true
           ~kind:(Some "delegation") = ([ "user" ], false)
      && T.steer_metadata_record ~client_id:"steer"
         = ("steer", 0, "steer")));



  (* deepening round 38: external import/sync, thread delete,
     projects core *)
  (let module T =
     Codex_appserver
     .Codex_appserver_external_import_thread_delete_project_semantics
   in
   check_eq "deepening38 modules transcribed" "8"
     (string_of_int (List.length T.transcribed_modules));
   check "external migration source drives, source attribution only"
     (T.effective_migration_source ~migration_source:(Some "cursor")
        ~source:(Some "other") = Some "cursor"
      && T.effective_migration_source ~migration_source:None
           ~source:(Some "cursor") = None
      && T.analytics_source ~source:None = ""
      && T.item_type_wire `Memory = "MEMORY"
      && T.item_type_wire `Mcp_server_config = "MCP_SERVER_CONFIG"
      && T.secondary_import_item_types = [ `Sessions; `Plugins ]);
   check "external redirect skip and config reload detect"
     (T.repository_import_outcome ~redirected_after_detection:true
      = T.Skipped_redirect
      && T.type_result_counts T.Skipped_redirect = (0, 0)
      && T.detect_item_types ~config_reload_ok:false
           [ `Agents_md; `Memory ] = [ `Agents_md ]
      && T.detect_item_types ~config_reload_ok:true [ `Memory ]
         = [ `Memory ]);
   check "memory gates legacy matrix and partition"
     (T.memory_import_gate ~include_memory:false ~selected:[]
      = Error "external agent memory import is disabled"
      && T.memory_import_gate ~include_memory:true ~selected:[]
         = Error "memory import requires at least one selected memory"
      && T.memory_import_gate ~include_memory:true
           ~selected:[ "project-a" ] = Ok ()
      && T.memory_expect_legacy ~legacy_workspace:false
           ~configured_version:(Some T.V2) = false
      && T.memory_expect_legacy ~legacy_workspace:true
           ~configured_version:(Some T.V2)
      && T.memory_expect_legacy ~legacy_workspace:false
           ~configured_version:(Some T.V1)
      && T.memory_expect_legacy ~legacy_workspace:false
           ~configured_version:None
      && T.memory_import_partition
           [ "project-a"; "missing-project"; "unscoped-project" ]
           [ { T.name = "project-a"; cwd = Some "/w/project-a" };
             { T.name = "unscoped-project"; cwd = None } ]
         = ( [ "project-a" ],
             [ ("missing-project", "memory_import");
               ("unscoped-project", "memory_import") ] )
      && T.memory_import_targets ~expect_legacy:false = [ T.V2 ]
      && T.memory_import_targets ~expect_legacy:true = [ T.V2; T.V1 ]
      && T.memory_phase2_watermark_positive ~expect_legacy:false T.V2
      && not (T.memory_phase2_watermark_positive ~expect_legacy:false T.V1)
      && T.memory_directory T.V2 = "memories_v2"
      && List.length (T.memory_cleanup_files "project-a") = 3
      && not (T.memory_redetected ~already_imported:true
                ~source_present:true)
      && T.memory_redetected ~already_imported:true
           ~source_present:false);
   check "external analytics failure classification no raw errors"
     (T.session_missing_failure.T.sub_error_type
      = Some "session_not_detected"
      && T.session_config_failure.T.failure_stage = "session_persist"
      && T.session_config_failure.T.sub_error_type
         = Some "failed_to_load_session_config_invalid_data"
      && (let fields =
            T.analytics_failure_fields ~import_id:"i1"
              ~source:"test_import" ~provider_id:"test-provider-42"
              ~item_type:`Sessions T.session_missing_failure
          in
          List.mem ("type", "SESSIONS") fields
          && List.mem ("failure_stage", "session_missing") fields
          && not (List.mem_assoc "raw_errors" fields)
          && not (List.mem_assoc "message" fields))
      && List.mem ("success_count", "0")
           (T.analytics_complete_event |> ignore;
            T.analytics_event_fields ~import_id:"i1"
              ~source:"test_import" ~provider_id:"p"
              ~item_type:`Sessions ~success_count:0 ~failed_count:1));
   check "plugin reinstall known marketplace identity"
     (T.plugin_import_outcome ~known_marketplaces:[ "debug" ]
        "sample@debug" = Ok "sample@debug"
      && (match
            T.plugin_import_outcome ~known_marketplaces:[ "debug" ]
              "missing@other"
          with
          | Error f -> f.T.error_type = "plugin_not_found"
          | Ok _ -> false)
      && T.plugin_analytics_identity "missing@debug"
         = ("missing@debug", "missing", "debug")
      && T.completion_ready ~pending_plugins:0
      && not (T.completion_ready ~pending_plugins:1));
   check "imported session projection mcp restart skip compact"
     (let s =
        T.imported_session_projection ~title:"Fix auth flow"
          ~destination_provider:"destination"
          ~originator:"codex_work_desktop" ~created_at:10
          ~updated_at:20
      in
      s.T.preview = "Fix auth flow" && s.T.name = Some "Fix auth flow"
      && s.T.model_provider = "destination"
      && s.T.recency_at = Some 20 && s.T.turn_item_counts = [ 1; 3 ]
      && not T.import_initializes_required_mcp
      && T.session_import_decision ~already_imported_version:true
           ~detected_in_this_process:false = `Skip_already_imported
      && T.session_import_decision ~already_imported_version:false
           ~detected_in_this_process:false = `Import
      && T.follow_up_requests ~over_compact_limit:true
           ~compact_prompt:"Summarize the conversation."
           ~summary:"LOCAL_SUMMARY" ~follow_up:"follow up"
         = [ [ "Summarize the conversation." ];
             [ "LOCAL_SUMMARY"; "follow up" ] ]);
   check "import sync decisions defer without checkpoint"
     (T.sync_decision T.Backgrounded_continuation
      = T.Import_continuation_only
      && T.sync_decision T.Cold_exact_prefix
         = T.Append_suffix_and_checkpoint
      && List.for_all
           (fun target ->
             T.sync_decision target = T.Defer_without_checkpoint
             && not (T.sync_checkpoints (T.sync_decision target))
             && T.sync_still_detected (T.sync_decision target))
           [ T.Active_target; T.Cold_diverged;
             T.Hash_changed_equal_transcript;
             T.Ambiguous_legacy_targets ]
      && T.marker_count
           (T.projected_history
              [ ("user", "first"); ("assistant", T.import_marker) ]
              [ ("assistant", "late") ]) = 1);
   check "thread delete preflight order and live thread"
     (let base : T.delete_preflight =
        { ephemeral = false;
          paginated_writer_owned_elsewhere = false;
          external_fork_reference = false;
          image_preflight_ok = true }
      in
      T.delete_preflight ~thread_id:"t1" base = Ok ()
      && T.delete_preflight ~thread_id:"t1"
           { base with ephemeral = true;
             paginated_writer_owned_elsewhere = true }
         = Error
             (-32600,
              "thread is not persisted and cannot be deleted: t1")
      && T.delete_preflight ~thread_id:"t1"
           { base with paginated_writer_owned_elsewhere = true }
         = Error (-32600, "thread t1 already has an active writer")
      && T.delete_preflight ~thread_id:"t1"
           { base with external_fork_reference = true;
             image_preflight_ok = false }
         = Error
             (-32600,
              "cannot delete thread t1: forked history still \
               references it")
      && (match
            T.delete_preflight ~thread_id:"t1"
              { base with image_preflight_ok = false }
          with Error (-32603, _) -> true | _ -> false)
      && T.live_thread_deletable ~ephemeral:false ~rollout_exists:false
      && not (T.live_thread_deletable ~ephemeral:true
                ~rollout_exists:false));
   check "thread delete receipts eligibility deadline order"
     (T.delete_outcome ~receipts_enabled:false ~acknowledged:false
      = Ok ()
      && T.delete_outcome ~receipts_enabled:true ~acknowledged:true
         = Ok ()
      && (match
            T.delete_outcome ~receipts_enabled:true
              ~acknowledged:false
          with
          | Error (-32603, msg) -> msg = T.receipt_error_message
          | _ -> false)
      && T.receipt_eligible ~deleting_user:"u1"
           [ ("b", "u1"); ("a", "u1"); ("c", "other") ] = [ "a"; "b" ]
      && T.receipt_batches ~attempts:2 [ "a"; "b" ]
         = [ [ "a"; "b" ]; [ "a"; "b" ] ]
      && T.receipt_deadline_shared
      && T.delete_order
           [ ("parent", "child"); ("child", "grandchild") ] "parent"
         = [ "grandchild"; "child"; "parent" ]
      && T.delete_order
           [ ("parent", "a"); ("parent", "b") ] "parent"
         = [ "b"; "a"; "parent" ]);
   check "thread delete boards side chat cleanup"
     (T.board_removed ~board_owner:"t1" ~deleted_ids:[ "t1" ]
        ~guardian_board:false ~guardian_enabled:false
      && not (T.board_removed ~board_owner:"t1"
                ~deleted_ids:[ "t1" ] ~guardian_board:true
                ~guardian_enabled:false)
      && T.board_removed ~board_owner:"t1" ~deleted_ids:[ "t1" ]
           ~guardian_board:true ~guardian_enabled:true
      && not (T.board_removed ~board_owner:"parent"
                ~deleted_ids:[ "child" ] ~guardian_board:false
                ~guardian_enabled:true)
      && T.board_delete_outcome T.Board_corrupt
         = `Recovered_with_backup
      && T.board_delete_outcome T.Board_open_failure = `Error (-32603)
      && T.board_cleanup_order = [ "agent_message_board"; "guardian" ]
      && T.side_chat_cleanup ~parent_id:"p"
           ~attached_parent_id:(Some "p")
           ~rollout_fork_parent_id:None = Ok ()
      && (match
            T.side_chat_cleanup ~parent_id:"p"
              ~attached_parent_id:(Some "p")
              ~rollout_fork_parent_id:(Some "other")
          with
          | Error msg ->
              String.length msg > 0
          | Ok () -> false)
      && T.side_chat_retry_valid ~attachment_present:true);
   check "project sort recency pagination validation"
     (T.project_list_sort ~sort_key:None
        ~sort_direction:(Some T.Desc)
      = Error (-32602, "sortDirection requires sortKey")
      && T.project_list_sort ~sort_key:None ~sort_direction:None
         = Ok (T.Position, T.Asc)
      && T.project_list_sort ~sort_key:(Some T.Recency_at)
           ~sort_direction:None = Ok (T.Recency_at, T.Desc)
      && T.project_recency [ Some 3; None; Some 7 ] = Some 7
      && T.project_recency [ None; None ] = None
      && (let mk id position recency : T.project =
            { id; name = id; roots = []; metadata = [];
              created_at = 0; updated_at = 0; recency_at = recency;
              position }
          in
          let projects =
            [ mk "first" 0 (Some 10); mk "second" 1 (Some 20);
              mk "empty" 2 None ]
          in
          List.map (fun (p : T.project) -> p.id)
            (T.sort_projects ~sort_key:T.Recency_at
               ~direction:T.Desc projects)
          = [ "second"; "first"; "empty" ]
          && List.map (fun (p : T.project) -> p.id)
               (T.sort_projects ~sort_key:T.Recency_at
                  ~direction:T.Asc projects)
             = [ "first"; "second"; "empty" ]
          && (match
                T.project_page ~sort_key:T.Position projects
                  ~cursor:None ~limit:1
              with
              | Ok ([ p ], Some (T.Position, 1)) -> p.id = "first"
              | _ -> false)
          && (match
                T.project_page ~sort_key:T.Recency_at projects
                  ~cursor:(Some (T.Position, 0)) ~limit:1
              with Error (-32602, _) -> true | _ -> false))
      && T.project_not_found "x" = (-32602, "project not found: x")
      && T.validate_project_name "  Work  " = Ok "Work"
      && (match T.validate_project_name "   " with
          | Error (-32602, _) -> true | _ -> false)
      && (match T.validate_idempotency_key "" with
          | Error (-32602, _) -> true | _ -> false)
      && (match T.validate_project_roots [ "/a"; "/a" ] with
          | Error (-32602, _) -> true | _ -> false));
   check "project import atomic notify assignment inheritance"
     (T.create_outcome ~existing_key:(Some "k") ~key:"k" = `Replayed
      && T.create_outcome ~existing_key:None ~key:"k" = `Created
      && T.import_notifications ~project_id:"p1"
           ~thread_ids:[ "t1"; "t2" ]
         = [ ("project/changed", "p1", "created");
             ("thread/project/updated", "t1", "p1");
             ("thread/project/updated", "t2", "p1") ]
      && (match
            T.validate_import_threads [ ("t1", false); ("t1", false) ]
          with Error (-32602, _) -> true | _ -> false)
      && (match T.validate_import_threads [ ("t1", true) ] with
          | Error (-32602, _) -> true | _ -> false)
      && T.fork_project_id (Some "p1") = Some "p1"
      && T.persisted_project_id
           ~project_deleted_before_persistence:true (Some "p1") = None
      && T.delete_notifications ~project_id:"p1"
           ~affected_thread_ids:[ "t1" ]
         = [ ("project/changed", "p1", "deleted");
             ("thread/project/updated", "t1", "null") ]
      && not (T.update_notifies ~changed:false)
      && T.project_store_error ~operation:"project/list"
         = (-32601, "project/list is unavailable without sqlite state")
      && T.sqlite_less_assignment (Some "p1") = None));
  (* deepening38 production feed: project shape/validation and
     external MEMORY empty-selection gate *)
  (let session38 = S.create_session test_config in
   ignore
     (feed session38
        {|{"id":1,"method":"initialize","params":{"clientInfo":{"name":"selftest","title":null,"version":"0.1"},"capabilities":{"experimentalApi":true}}}|});
   ignore (feed session38 {|{"method":"initialized"}|});
   let created =
     feed session38
       {|{"id":2,"method":"project/create","params":{"name":" Work ","roots":[{"path":"/w"}],"metadata":{"k":"v"},"idempotencyKey":"key-1"}}|}
   in
   let replay =
     feed session38
       {|{"id":3,"method":"project/create","params":{"name":"Work","roots":[{"path":"/w"}],"idempotencyKey":"key-1"}}|}
   in
   let bad_sort =
     feed session38
       {|{"id":4,"method":"project/list","params":{"sortDirection":"desc"}}|}
   in
   let missing =
     feed session38
       {|{"id":5,"method":"project/read","params":{"projectId":"nope"}}|}
   in
   let memory_empty =
     feed session38
       {|{"id":6,"method":"externalAgentConfig/import","params":{"migrationItems":[{"itemType":"MEMORY","description":"Import memory","cwd":null,"details":{"memory":[]}}]}}|}
   in
   let contains needle lines =
     List.exists
       (fun line ->
         let rec go i =
           i + String.length needle <= String.length line
           && (String.sub line i (String.length needle) = needle
               || go (i + 1))
         in
         go 0)
       lines
   in
   check "project create shape notify idempotency replay"
     (contains {|"method":"project/changed"|} created
      && contains {|"changeType":"created"|} created
      && contains {|"roots":[{"path":"/w"}]|} created
      && contains {|"metadata":{"k":"v"}|} created
      && contains {|"recencyAt":null|} created
      && contains {|"name":"Work"|} created
      && not (contains {|"method":"project/changed"|} replay));
   check "project list sort gate and read not found codes"
     (contains {|"code":-32602|} bad_sort
      && contains "sortDirection requires sortKey" bad_sort
      && contains {|"code":-32602|} missing
      && contains "project not found: nope" missing);
   check "external MEMORY empty selection rejected verbatim"
     (contains
        "memory import requires at least one selected memory"
        memory_empty));


  (* deepening round 39: mcp status/resource/resume core *)
  (let module T =
     Codex_appserver
     .Codex_appserver_mcp_status_resource_resume_semantics
   in
   check_eq "deepening39 modules transcribed" "6"
     (string_of_int (List.length T.transcribed_modules));
   check "status detail inventory calls codex_apps templates skip"
     (T.effective_detail None = T.Full
      && T.inventory_calls ~server_name:"widget"
           (Some T.Tools_and_auth_only)
         = [ "tools/list" ]
      && T.inventory_calls ~server_name:"widget" None
         = [ "tools/list"; "resources/list";
             "resources/templates/list" ]
      && T.inventory_calls ~server_name:"codex_apps" (Some T.Full)
         = [ "tools/list"; "resources/list" ]
      && T.status_resource_templates ~server_name:"codex_apps"
           (Some T.Full) [ "t" ] = []
      && T.status_resources ~server_name:"some-server"
           (Some T.Tools_and_auth_only) [ "r" ] = []);
   check "status connection reuse fixed auth vs stored oauth"
     (T.status_initialize_delta ~fixed_authorization:true
        ~server_name_selected:false = 0
      && T.status_initialize_delta ~fixed_authorization:false
           ~server_name_selected:false = 1
      && T.status_initialize_delta ~fixed_authorization:false
           ~server_name_selected:true = 0);
   check "status pagination discovers only requested page"
     (T.status_page [ "first"; "last" ] ~cursor:None ~limit:(Some 1)
      = ([ "first" ], Some "1")
      && T.status_page [ "first"; "last" ] ~cursor:(Some "1")
           ~limit:(Some 1) = ([ "last" ], None)
      && T.status_page [ "first"; "last" ] ~cursor:(Some "2")
           ~limit:(Some 1) = ([], None)
      && T.status_page [ "a"; "b" ] ~cursor:None ~limit:None
         = ([ "a"; "b" ], None));
   check "connector filter both meta spellings unknown empties"
     (let tool name a b : T.status_tool =
        { tool_name = name; connector_id_meta = a;
          connector_id_camel_meta = b }
      in
      List.map
        (fun (t : T.status_tool) -> t.tool_name)
        (T.filter_tools_by_connector ~connector_id:(Some "finder")
           [ tool "search" (Some "finder") None;
             tool "open" None (Some "finder");
             tool "send" (Some "mail") None; tool "other" None None ])
      = [ "search"; "open" ]
      && T.filter_tools_by_connector ~connector_id:(Some "unknown")
           [ tool "search" (Some "finder") None ] = []);
   check "desktop socket gate and header forwarding"
     (T.desktop_socket_admitted ~server_name:"codex_app"
        ~authorization:(Some "Bearer x")
      && not
           (T.desktop_socket_admitted ~server_name:"codex_app"
              ~authorization:None)
      && not
           (T.desktop_socket_admitted ~server_name:"other"
              ~authorization:(Some "Bearer x"))
      && T.desktop_forwarded_headers
           ~authorization:(Some "Bearer configured")
           ~helper_headers:
             [ ("Authorization", "Bearer helper");
               ("X-Extra", "from-helper");
               ("Proxy-Authorization", "Basic test-proxy") ]
         = [ ("authorization", "Bearer configured");
             ("x-extra", "from-helper") ]);
   check "oauth managed gate and cimd selection completion"
     (match T.oauth_login_gate ~disabled_by_managed_requirements:true with
      | Error (_, msg) ->
          msg = "MCP server is disabled by managed requirements"
          && not (T.oauth_helper_runs
                    ~disabled_by_managed_requirements:true)
          && T.cimd_selected ~metadata_issuer:None
               ~cimd_supported:true
          && T.cimd_registrations ~metadata_issuer:None
               ~cimd_supported:true = 0
          && T.cimd_client_id "cb1"
             = "https://chatgpt.com/oauth/codex/cb1/client.json"
          && T.oauth_token_authorization ~auth_method_none:true = None
          && (T.cimd_completion ~name:"cimd" ~login_id:"l1")
               .T.completion_success
          && T.reloaded_mcp_authorization "tok" = "Bearer tok"
      | Ok () -> false);
   check "status row raw names origin auth degraded capabilities"
     (T.http_origin "http://127.0.0.1:9/mcp?mode=view"
      = "http://127.0.0.1:9"
      && T.auth_status_of ~fixed_authorization:true
           ~stored_oauth:false = T.Bearer_token
      && T.auth_status_of ~fixed_authorization:false
           ~stored_oauth:false = T.Auth_unsupported
      && T.plugin_id_of ~plugin_name:(Some "sample")
           ~marketplace:(Some "debug") = Some "sample@debug"
      && T.plugin_id_of ~plugin_name:None ~marketplace:None = None
      && T.standalone_runtime_status = None
      && (T.degraded_status
            ~tools_error:"tool discovery unavailable")
           .T.degraded_capabilities_retained
      && T.startup_failed_tools_error "boom"
         = "MCP startup failed: boom");
   check "status config source runtime replacement disconnected"
     (T.status_config_servers ~thread_id:None ~global_servers:[]
        ~project_servers:[ "project-server" ] = []
      && T.status_config_servers ~thread_id:(Some "t1")
           ~global_servers:[] ~project_servers:[ "project-server" ]
         = [ "project-server" ]
      && T.thread_runtime_status ~enabled:true
           ~same_registration:true ~connected:true = Some T.Connected
      && T.thread_runtime_status ~enabled:false
           ~same_registration:true ~connected:false = Some T.Disabled
      && T.thread_runtime_status ~enabled:true
           ~same_registration:false ~connected:true = None
      && T.runtime_status_after_transport_exit T.Connected = T.Failed
      && T.dormant_thread_runtime_status ~connected_thread:false
         = Some T.Not_started
      && T.dormant_thread_process_starts ~connected_threads:2 = 1
      && T.fresh_server_runtime_status = None);
   check "same named environment selection routing unknown"
     (let regs : T.registration list =
        [ { registration_name = "notes";
            registration_environment_id = Some "env-a" };
          { registration_name = "notes";
            registration_environment_id = Some "env-b" } ]
      in
      (match
         T.select_registration regs ~server_name:"notes"
           ~environment_id:None
       with
       | Some r -> r.T.registration_environment_id = Some "env-a"
       | None -> false)
      && (match
            T.environment_call_outcome regs ~server_name:"notes"
              ~environment_id:(Some "env-b")
          with
          | Ok r -> r.T.registration_environment_id = Some "env-b"
          | Error _ -> false)
      && (match
            T.environment_call_outcome regs ~server_name:"notes"
              ~environment_id:(Some "missing")
          with
          | Error (-32603, msg) -> msg = "unknown MCP server 'notes'"
          | _ -> false)
      && T.selected_read_runtime_status = Some T.Connected);
   check "resource meta target reserved keys elicitation thread"
     (T.resource_read_meta ~caller_meta:[ ("example/trace", Some "v") ]
        ~target:
          (Some
             { T.target_connector_id = "calendar";
               target_link_id = None })
      = [ ("example/trace", Some "v");
          ("connector_id", Some "calendar"); ("link_id", None) ]
      && T.resource_read_meta ~caller_meta:[] ~target:None = []
      && (match T.validate_resource_meta_keys [ "connector_id" ] with
          | Error (-32600, _) -> true
          | _ -> false)
      && (match T.validate_resource_meta_keys [ "_codex_apps" ] with
          | Error (-32600, _) -> true
          | _ -> false)
      && T.validate_resource_meta_keys [ "example/trace" ] = Ok ()
      && T.resource_elicitation_route ~thread_id:None
         = T.Decline_without_thread
      && (match
            T.resource_read_thread_gate
              ~thread_id:(Some "missing") ~thread_known:false
          with
          | Error (-32600, msg) -> msg = "thread not found: missing"
          | _ -> false)
      && T.resource_read_origin_call_id None = None);
   check "resource protocol error preserved unknown server"
     (let error : T.protocol_error =
        { error_code = -32042;
          error_message = "resource authorization required";
          error_data_keys = [ "uri"; "protocolVersion"; "_meta" ] }
      in
      T.preserve_protocol_error error = error
      && (match
            T.resource_read_server_outcome ~known_server:false
              ~server_name:"missing"
          with
          | Error (-32603, msg) ->
              msg = "unknown MCP server 'missing'"
          | _ -> false));
   check "cloud skills gate local missing provider legacy"
     (not
        (T.cloud_skills_exposed ~local_executor:true
           ~cloud_provider:true ~cloud_skills_enabled:true)
      && not
           (T.cloud_skills_exposed ~local_executor:false
              ~cloud_provider:false ~cloud_skills_enabled:true)
      && not
           (T.cloud_skills_exposed ~local_executor:false
              ~cloud_provider:true ~cloud_skills_enabled:false)
      && T.cloud_skills_exposed ~local_executor:false
           ~cloud_provider:true ~cloud_skills_enabled:true
      && T.cloud_skills_resource_calls ~exposed:false = 0);
   check "resume revalidation mutation matrix reloads loaded"
     (T.resume_outcome T.Archive = T.Resume_rejected_removed
      && T.resume_outcome T.Duplicate_resume
         = T.Resume_rejoins_existing
      && T.resume_config_loads T.Unchanged = 1
      && T.resume_reloads_config T.Git_metadata
      && T.resume_reloads_config T.Project_deletion
      && T.resumed_project_id T.Project_deletion
           ~project_id:(Some "p1") = None
      && T.resumed_project_id T.Git_metadata ~project_id:(Some "p1")
         = Some "p1"
      && T.resumed_git_branch T.Git_metadata
           ~updated_branch:(Some "feature/updated-during-resume")
         = Some "feature/updated-during-resume"
      && not (T.resume_recreates_rollout T.Delete)
      && T.archived_rollout_exists T.Archive
      && not (T.archived_rollout_exists T.Delete)
      && T.loaded_threads_after_resume T.Archive ~thread_id:"t1" = []
      && T.loaded_threads_after_resume T.Unchanged ~thread_id:"t1"
         = [ "t1" ]
      && T.resume_exclude_turns T.Paginated_history
      && not (T.resume_exclude_turns T.Legacy_history)
      && T.resumed_workspace_roots ~latest_saved_roots:[] = []));
  (* deepening39 production feed: status pagination/filter and
     resource/read reserved-meta + unknown-thread gates *)
  (let session39 = S.create_session test_config in
   ignore
     (feed session39
        {|{"id":1,"method":"initialize","params":{"clientInfo":{"name":"selftest","title":null,"version":"0.1"},"capabilities":{"experimentalApi":true}}}|});
   ignore (feed session39 {|{"method":"initialized"}|});
   let contains needle lines =
     List.exists
       (fun line ->
         let rec go i =
           i + String.length needle <= String.length line
           && (String.sub line i (String.length needle) = needle
               || go (i + 1))
         in
         go 0)
       lines
   in
   let reserved =
     feed session39
       {|{"id":2,"method":"mcpServer/resource/read","params":{"server":"codex_apps","uri":"test://x","_meta":{"connector_id":"spoofed"}}}|}
   in
   let unknown_thread =
     feed session39
       {|{"id":3,"method":"mcpServer/resource/read","params":{"server":"codex_apps","uri":"test://x","threadId":"00000000-0000-4000-8000-000000000000"}}|}
   in
   let status_page =
     feed session39
       {|{"id":4,"method":"mcpServerStatus/list","params":{"cursor":"2","limit":1}}|}
   in
   check "resource read reserved meta rejected -32600 naming key"
     (contains {|"code":-32600|} reserved
      && contains "connector_id" reserved);
   check "resource read unknown thread thread-not-found first"
     (contains "thread not found" unknown_thread);
   check "status list cursor past end empty page no next cursor"
     (contains {|"data":[]|} status_page
      && contains {|"nextCursor":null|} status_page));

  (* deepening round 40: remote-control websocket/tracker/retry core *)
  (let module T =
     Codex_appserver
     .Codex_appserver_remote_control_websocket_retry_semantics
   in
   check_eq "deepening40 modules transcribed" "9"
     (string_of_int (List.length T.transcribed_modules));
   check "outbound buffer ack by stream segmented and segmentless"
     (let env client stream seq segment : T.outbound_envelope =
        { client_id = client; stream_id = stream; seq_id = seq;
          segment_id = segment }
      in
      let buf =
        List.fold_left T.outbound_insert []
          [ env "c1" "s1" 1 (Some 0); env "c1" "s1" 1 (Some 1);
            env "c1" "s1" 2 None; env "c1" "s2" 1 None;
            env "c2" "s1" 1 None ]
      in
      T.outbound_used buf = 5
      && T.outbound_used
           (T.outbound_ack buf ~client_id:"c1" ~stream_id:"s1"
              ~acked_seq_id:1 ~acked_segment_id:(Some 0))
         = 4
      && T.outbound_used
           (T.outbound_ack buf ~client_id:"c1" ~stream_id:"s1"
              ~acked_seq_id:1 ~acked_segment_id:None)
         = 3
      && T.outbound_replay buf = buf
      && T.writer_accepts_server_event ~used:127
      && not (T.writer_accepts_server_event ~used:128));
   check "writer seq contiguous per stream ping capacity shutdown"
     (let s1, t = T.next_seq_id [] ~client_id:"c" ~stream_id:"a" in
      let s2, t = T.next_seq_id t ~client_id:"c" ~stream_id:"a" in
      let s3, _ = T.next_seq_id t ~client_id:"c" ~stream_id:"b" in
      (s1, s2, s3) = (1, 2, 1)
      && T.writer_tick ~shutdown:false ~ping_due:true ~used:128
           ~has_envelope:true
         = T.Send_ping
      && T.writer_tick ~shutdown:false ~ping_due:false ~used:128
           ~has_envelope:true
         = T.Wait_capacity
      && T.writer_tick ~shutdown:true ~ping_due:true ~used:0
           ~has_envelope:true
         = T.Writer_stopped);
   check "chunk replay duplicate out-of-order oversized gates"
     (let chunk seq segment count payload : T.chunk =
        { c_client_id = "c"; c_stream_id = Some "s";
          c_seq_id = Some seq; c_segment_id = segment;
          c_segment_count = count;
          c_message_size_bytes = 4; c_payload = payload }
      in
      let st, o1 =
        T.observe_chunk T.empty_state ~wire_size_bytes:10
          (chunk 1 0 2 "ab")
      in
      let st, dup =
        T.observe_chunk st ~wire_size_bytes:10 (chunk 1 0 2 "ab")
      in
      let st, o2 =
        T.observe_chunk st ~wire_size_bytes:10 (chunk 1 1 2 "cd")
      in
      (* replay before delivery forwards again *)
      let st, replay1 =
        T.observe_chunk st ~wire_size_bytes:10 (chunk 1 0 2 "ab")
      in
      let st, replay2 =
        T.observe_chunk st ~wire_size_bytes:10 (chunk 1 1 2 "cd")
      in
      let st =
        T.record_delivery st ~client_id:"c" ~stream_id:(Some "s")
          ~seq_id:(Some 1) ~cursor:(Some "cur")
      in
      let _, after_delivery =
        T.observe_chunk st ~wire_size_bytes:10 (chunk 1 0 2 "ab")
      in
      o1 = T.Pending && dup = T.Dropped && o2 = T.Forward "abcd"
      && replay1 = T.Pending && replay2 = T.Forward "abcd"
      && after_delivery = T.Dropped
      && st.subscribe_cursor = Some "cur");
   check "chunk oversized stale duplicate keep assembly invalid drops"
     (let chunk seq segment payload : T.chunk =
        { c_client_id = "c"; c_stream_id = Some "s";
          c_seq_id = Some seq; c_segment_id = segment;
          c_segment_count = 2; c_message_size_bytes = 4;
          c_payload = payload }
      in
      let st, _ =
        T.observe_chunk T.empty_state ~wire_size_bytes:10
          (chunk 2 0 "ab")
      in
      let big = T.segment_max_bytes + 1 in
      let st, stale =
        T.observe_chunk st ~wire_size_bytes:big (chunk 1 0 "xy")
      in
      let st, dup =
        T.observe_chunk st ~wire_size_bytes:big (chunk 2 0 "ab")
      in
      let _st, done_ =
        T.observe_chunk st ~wire_size_bytes:10 (chunk 2 1 "cd")
      in
      let st2, _ =
        T.observe_chunk T.empty_state ~wire_size_bytes:10
          (chunk 3 0 "ab")
      in
      let st2, oversized =
        T.observe_chunk st2 ~wire_size_bytes:big (chunk 3 1 "cd")
      in
      let _, replay =
        T.observe_chunk st2 ~wire_size_bytes:10 (chunk 3 0 "ab")
      in
      stale = T.Dropped && dup = T.Dropped
      && done_ = T.Forward "abcd" && oversized = T.Dropped
      && replay = T.Pending
      && snd
           (T.observe_chunk T.empty_state ~wire_size_bytes:10
              { (chunk 4 0 "ab") with c_segment_count = 0 })
         = T.Dropped);
   check "connect classification 404 overload auth policy prepare"
     (T.reports_missing_remote_app_server ~status:404
        ~body:(Some {|{"detail":"Remote app server not found"}|})
      && T.reports_missing_remote_app_server ~status:404
           ~body:
             (Some
                {| { "detail": "Remote app server not found", "extra": true } |})
      && not
           (T.reports_missing_remote_app_server ~status:404
              ~body:(Some {|{"detail":"Not Found"}|}))
      && not
           (T.reports_missing_remote_app_server ~status:503
              ~body:(Some {|{"detail":"Remote app server not found"}|}))
      && T.classify_connect ~status:404
           ~body:(Some {|{"detail":"Remote app server not found"}|})
           ~network_policy_denied:false
         = T.Replace_stale_enrollment
      && T.classify_connect ~status:404 ~body:(Some "Not Found")
           ~network_policy_denied:false
         = T.Preserve_enrollment_generic_404
      && T.classify_connect ~status:429 ~body:None
           ~network_policy_denied:false
         = T.Overload_retry_after
      && T.classify_connect ~status:503 ~body:None
           ~network_policy_denied:false
         = T.Overload_retry_after
      && T.classify_connect ~status:401 ~body:None
           ~network_policy_denied:false
         = T.Auth_failed_clear_token
      && T.classify_connect ~status:403 ~body:None
           ~network_policy_denied:true
         = T.Permission_denied_network_policy
      && T.prepare_gate ~has_state_db:false ~has_chatgpt_auth:true
           ~has_account_id:true ~enrollment_present:true
         = T.Prepare_requires_sqlite
      && T.prepare_gate ~has_state_db:true ~has_chatgpt_auth:false
           ~has_account_id:false ~enrollment_present:true
         = T.Prepare_requires_chatgpt_auth
      && T.prepare_error T.Prepare_requires_sqlite
         = Some "remote control requires sqlite state db");
   check "connect error details token clear only when matching"
     (T.connect_error_message ~url:"wss://x" ~error:"HTTP 503"
        ~is_http:true ~request_ids:"req=1" ~body_preview:(Some "overloaded")
      = "failed to connect app-server remote control websocket `wss://x`: HTTP 503, request IDs: req=1, body: overloaded"
      && T.connect_error_message ~url:"wss://x" ~error:"closed"
           ~is_http:false ~request_ids:"" ~body_preview:None
         = "failed to connect app-server remote control websocket `wss://x`: closed"
      && T.clear_token_if_matches ~same_enrollment:true
           ~token_present:true
      && not
           (T.clear_token_if_matches ~same_enrollment:false
              ~token_present:true)
      && T.replace_enrollment_if_matches ~same_enrollment:true
      && not (T.replace_enrollment_if_matches ~same_enrollment:false));
   check "recovery revision marking and queued auth delay"
     (T.recovery_revision_marked_seen ~before:0 ~after:1
      && not (T.recovery_revision_marked_seen ~before:0 ~after:2)
      && T.auth_change_ready_at ~queued_at:100
           ~server_delay_secs:(Some 5)
         = 105
      && T.auth_change_ready_at ~queued_at:100 ~server_delay_secs:None
         = 100);
   check "backoff controller fast retries cap jitter reset shutdown"
     (let d0, st =
        T.next_reconnect_delay
          { T.attempt = 9; retried_with_controller = false }
          ~has_controller:true ~jitter_fraction:1.0
      in
      let nominals =
        List.map
          (fun attempt ->
            T.backoff_nominal_secs ~attempt ~has_controller:true)
          [ 0; 4; 5; 6; 7; 9; 20 ]
      in
      d0 = 5.0 && st.attempt = 1 && st.retried_with_controller
      && nominals = [ 5; 5; 10; 20; 30; 30; 30 ]
      && T.backoff_nominal_secs ~attempt:0 ~has_controller:false = 5
      && T.backoff_nominal_secs ~attempt:3 ~has_controller:false = 30
      && fst
           (T.next_reconnect_delay
              { T.attempt = 7; retried_with_controller = true }
              ~has_controller:true ~jitter_fraction:0.1)
         = 15.0
      && T.backoff_reset_after_healthy ~healthy_secs:60
      && not (T.backoff_reset_after_healthy ~healthy_secs:59)
      && T.backoff_wait ~shutdown_requested:true
         = T.Wait_cancelled_by_shutdown);
   check "retry after delta http date past jitter deadline max"
     (T.parse_retry_after ~received_at:1000 ~delta_seconds:(Some 120)
        ~http_date_epoch:None
      = Some 1120
      && T.parse_retry_after ~received_at:1000 ~delta_seconds:None
           ~http_date_epoch:(Some 1120)
         = Some 1120
      && T.parse_retry_after ~received_at:1000 ~delta_seconds:None
           ~http_date_epoch:(Some 900)
         = None
      && T.retry_after_with_jitter ~retry_at:1120 ~jitter_millis:30_000
         = 1150
      && T.retry_after_with_jitter ~retry_at:1120 ~jitter_millis:999_999
         = 1150
      && T.record_retry_after ~current:(Some 1120)
           ~incoming:(Some 1100)
         = Some 1120
      && T.retry_after_blocks ~now:1119 ~retry_at:(Some 1120)
      && not (T.retry_after_blocks ~now:1120 ~retry_at:(Some 1120)));
   check "reader pong idle join worker decisions"
     (T.reader_action T.Reader_pong = T.Reader_reset_pong_deadline
      && T.reader_action T.Reader_binary = T.Reader_drop_binary
      && T.reader_action T.Reader_closed = T.Reader_stream_ended_error
      && T.pong_timed_out ~now:160 ~last_pong_at:100
      && not (T.pong_timed_out ~now:159 ~last_pong_at:100)
      && T.idle_action ~now:100 ~last_activity_at:70
           ~has_controller:true
         = T.Idle_timeout_error
      && T.idle_action ~now:100 ~last_activity_at:70
           ~has_controller:false
         = T.Idle_rearm
      && T.join_action ~elapsed_secs:5 ~workers_remaining:1
         = T.Join_abort_stuck
      && T.join_action ~elapsed_secs:99 ~workers_remaining:0
         = T.Join_done);
   check "split invalid response becomes jsonrpc internal error"
     (T.split_decision ~is_server_message:true ~is_response:true
        ~serialized_len:0
        ~serialization_error:
          (Some "path contains invalid UTF-8 characters")
      = T.Split_error_envelope
          (-32603,
           "failed to serialize response: path contains invalid UTF-8 characters")
      && T.split_decision ~is_server_message:true ~is_response:true
           ~serialized_len:T.segment_max_bytes ~serialization_error:None
         = T.Split_single
      && T.split_decision ~is_server_message:true ~is_response:true
           ~serialized_len:(T.segment_max_bytes + 1)
           ~serialization_error:None
         = T.Split_chunks
      && T.split_decision ~is_server_message:false ~is_response:false
           ~serialized_len:999_999 ~serialization_error:None
         = T.Split_single);
   check "tracker controller liveness backend prefix expiry sweep"
     (let client id last : T.tracked_client =
        { tc_client_id = id; tc_stream_id = "s"; tc_connection_id = 1;
          tc_last_activity_at = last; tc_last_inbound_seq_id = None;
          tc_disconnected = false }
      in
      T.is_live_controller ~now:100 (client "phone" 0)
      && not (T.is_live_controller ~now:100 (client "backend_relay" 0))
      && not (T.client_is_alive ~now:600 (client "phone" 0))
      && T.client_is_alive ~now:599 (client "phone" 0)
      && List.length
           (T.expired_clients ~now:1000
              [ client "a" 0; client "b" 900 ])
         = 1
      && not
           (T.begin_activity_retried_flag
              ~retried_with_controller:true ~now:1000
              [ client "a" 0 ]));
   check "tracker stream resolution legacy initialize ping drop"
     (T.resolve_stream ~stream_id:(Some "s") ~is_initialize:true
        ~is_ping:false ~legacy_stream_id:None
      = T.Stream_given "s"
      && T.resolve_stream ~stream_id:None ~is_initialize:true
           ~is_ping:false ~legacy_stream_id:(Some "old")
         = T.Stream_legacy_fresh
      && T.resolve_stream ~stream_id:None ~is_initialize:false
           ~is_ping:false ~legacy_stream_id:(Some "old")
         = T.Stream_legacy_reuse "old"
      && T.resolve_stream ~stream_id:None ~is_initialize:false
           ~is_ping:true ~legacy_stream_id:None
         = T.Stream_legacy_ping_fresh
      && T.resolve_stream ~stream_id:None ~is_initialize:false
           ~is_ping:false ~legacy_stream_id:None
         = T.Stream_drop_empty);
   check "tracker inbound duplicate initialize seq record rules"
     (let client : T.tracked_client =
        { tc_client_id = "c"; tc_stream_id = "s"; tc_connection_id = 1;
          tc_last_activity_at = 0; tc_last_inbound_seq_id = Some 5;
          tc_disconnected = false }
      in
      T.inbound_decision ~is_initialize:false ~is_legacy:false
        ~seq_id:(Some 5) ~existing:(Some client) ~now:10
      = T.Inbound_drop_duplicate
      && T.inbound_decision ~is_initialize:true ~is_legacy:false
           ~seq_id:(Some 5) ~existing:(Some client) ~now:10
         = T.Inbound_keep_live_stream
      && T.inbound_decision ~is_initialize:true ~is_legacy:true
           ~seq_id:(Some 5) ~existing:(Some client) ~now:10
         = T.Inbound_open_connection
      && T.inbound_decision ~is_initialize:true ~is_legacy:false
           ~seq_id:(Some 1) ~existing:None ~now:10
         = T.Inbound_open_connection
      && T.inbound_decision ~is_initialize:false ~is_legacy:false
           ~seq_id:(Some 6) ~existing:None ~now:10
         = T.Inbound_drop_unknown_client
      && (T.record_inbound_seq ~forwarded:false ~is_initialize:false
            ~is_legacy:false ~seq_id:(Some 6) client)
           .tc_last_inbound_seq_id
         = Some 5
      && (T.record_inbound_seq ~forwarded:true ~is_initialize:true
            ~is_legacy:true ~seq_id:(Some 6) client)
           .tc_last_inbound_seq_id
         = Some 5
      && (T.record_inbound_seq ~forwarded:true ~is_initialize:false
            ~is_legacy:false ~seq_id:(Some 6) client)
           .tc_last_inbound_seq_id
         = Some 6);
   check "tracker close detached timeout outbound bookkeeping"
     (T.transport_send ~is_connection_closed:true
        ~receiver_dropped:false ~queue_full:true ~waited_secs:99
      = T.Send_detached_close
      && T.transport_send ~is_connection_closed:false
           ~receiver_dropped:false ~queue_full:true ~waited_secs:5
         = T.Send_stopped
      && T.transport_send ~is_connection_closed:false
           ~receiver_dropped:false ~queue_full:true ~waited_secs:4
         = T.Send_timed
      && T.outbound_action ~disconnect_cancelled:true ~shutdown:false
           ~queue_full:true
         = T.Outbound_break
      && T.outbound_action ~disconnect_cancelled:false ~shutdown:true
           ~queue_full:true
         = T.Outbound_break
      && T.bookkeep_emits_close ~current_connection_id:(Some 2)
           ~finished_connection_id:1
         = false
      && T.bookkeep_emits_close ~current_connection_id:None
           ~finished_connection_id:1
      && T.initialize_forward_failure.spawn_detached_close
      && T.legacy_mapping_cleared_on_close
           ~legacy_stream_id:(Some "s") ~closing_stream_id:"s"));

  (* deepening round 41: remote-control enrollment/pairing/refresh *)
  (let module T =
     Codex_appserver
     .Codex_appserver_remote_control_enrollment_pairing_semantics
   in
   check_eq "deepening41 modules transcribed" "12"
     (string_of_int (List.length T.transcribed_modules));
   check "desired state persisted startup resolve replacement"
     (T.desired_of_persisted ~remote_control_enabled:(Some true)
      = T.Enabled (Some true)
      && T.desired_of_persisted ~remote_control_enabled:(Some false)
         = T.Disabled
      && T.desired_of_persisted ~remote_control_enabled:None = T.Disabled
      && T.startup_decision ~policy_disabled:false ~has_state_db:true
           ~mode:T.Enabled_ephemeral ~url_valid:false
         = T.Startup_invalid_url
      && T.startup_decision ~policy_disabled:false ~has_state_db:true
           ~mode:T.Disabled_ephemeral ~url_valid:false
         = T.Startup_desired T.Disabled
      && T.startup_decision ~policy_disabled:false ~has_state_db:false
           ~mode:T.Enabled_ephemeral ~url_valid:true
         = T.Startup_desired T.Disabled
      && T.startup_decision ~policy_disabled:true ~has_state_db:true
           ~mode:T.Resolve_persisted ~url_valid:true
         = T.Startup_desired T.Disabled
      && T.resolve_decision ~policy_disabled:true ~current:T.Unknown
           ~has_state_db:true
         = T.Resolve_false_by_requirements
      && T.resolve_apply ~current:(T.Enabled None) ~persisted:T.Disabled
         = T.Enabled None
      && T.replacement_desired ~previous_authenticated:(Some true)
           ~previous_desired:(T.Enabled (Some true)) ~startup:T.Unknown
         = T.Disabled
      && T.replacement_desired ~previous_authenticated:(Some false)
           ~previous_desired:(T.Enabled None) ~startup:T.Disabled
         = T.Enabled None);
   check "enable gates preference preservation status publish"
     (T.enable_decision ~policy_disabled:true ~has_state_db:true
        ~auth_current:true ~current:T.Disabled
        ~persistence_preference:None
      = T.Enable_disabled_by_requirements
      && T.enable_decision ~policy_disabled:false ~has_state_db:false
           ~auth_current:true ~current:T.Disabled
           ~persistence_preference:None
         = T.Enable_unavailable
      && T.enable_decision ~policy_disabled:false ~has_state_db:true
           ~auth_current:false ~current:T.Disabled
           ~persistence_preference:None
         = T.Enable_authentication_changed
      && T.enable_decision ~policy_disabled:false ~has_state_db:true
           ~auth_current:true ~current:(T.Enabled (Some true))
           ~persistence_preference:None
         = T.Enable_ok (T.Enabled (Some true), false)
      && T.enable_status_publish T.Connected = None
      && T.enable_status_publish T.Errored = Some T.Connecting
      && T.status_environment_id ~status:T.Disabled_status
           ~environment_id:(Some "env")
         = None
      && T.status_environment_id ~status:T.Connecting
           ~environment_id:(Some "env")
         = Some "env"
      && T.disable_keeps_enrollment);
   check "persistence commit admission committed disable fallback"
     (T.commit_decision ~tasks_closed:true ~auth_current:true
      = T.Commit_shutting_down
      && T.commit_decision ~tasks_closed:false ~auth_current:false
         = T.Commit_auth_changed
      && T.save_enrollment_preference T.Disabled
         = Error "remote control disabled during enrollment"
      && T.save_enrollment_preference (T.Enabled None) = Ok None
      && T.set_preference_decision ~updated_rows:0 ~has_fallback:true
         = T.Preference_upsert_fallback
      && T.set_preference_decision ~updated_rows:1 ~has_fallback:true
         = T.Preference_row_updated
      && T.set_preference_publishes_disabled ~enabled:false
      && not (T.set_preference_publishes_disabled ~enabled:true));
   check "enrollment selection reuse persisted replace shutdown"
     (let e : T.enrollment =
        { account_id = "a"; server_id = "s"; environment_id = "env";
          server_name = "old"; has_token = true; expires_at = Some 2000;
          next_refresh_at = None }
      in
      T.load_decision ~selection:T.Reuse_or_create ~current:(Some e)
        ~persisted:None ~account_id:"a" ~server_name:"new" ~has_state_db:true
      = T.Reuse_in_memory e
      && (match
            T.load_decision ~selection:T.Reuse_or_create
              ~current:(Some { e with account_id = "b" })
              ~persisted:(Some e) ~account_id:"a" ~server_name:"new"
              ~has_state_db:true
          with
          | T.Reuse_persisted p -> p.server_name = "new"
          | _ -> false)
      && T.load_decision ~selection:T.Replace_existing ~current:(Some e)
           ~persisted:(Some e) ~account_id:"a" ~server_name:"new"
           ~has_state_db:true
         = T.Enroll_new
      && T.durable_enable_decision ~load:(T.Reuse_in_memory e)
           ~shutdown:true
         = T.Durable_enable_cached
      && T.durable_enable_decision ~load:T.Enroll_new ~shutdown:true
         = T.Durable_enable_cancelled_by_shutdown
      && T.enable_account_recheck ~enrolled_account_id:"a"
           ~current_account_id:"b"
         = Error "remote control account changed during enrollment"
      && T.replace_current ~current:(Some e)
           ~next:{ e with has_token = false }
         <> None
      && T.replace_current ~current:(Some e)
           ~next:{ e with server_id = "rotated-away" }
         = None);
   check "refresh requirement skew expiry deferral gate"
     (let e : T.enrollment =
        { account_id = "a"; server_id = "s"; environment_id = "env";
          server_name = "n"; has_token = true; expires_at = Some 1000;
          next_refresh_at = None }
      in
      T.refresh_requirement ~now:699 e = T.Not_needed
      && T.refresh_requirement ~now:700 e = T.Proactive
      && T.refresh_requirement ~now:1000 e = T.Required
      && T.refresh_requirement ~now:700
           { e with next_refresh_at = Some 900 }
         = T.Not_needed
      && T.refresh_requirement ~now:700 { e with has_token = false }
         = T.Required
      && T.refresh_precheck ~now:1000
           { e with next_refresh_at = Some 1100 }
         = Some (T.Refresh_deferred 1100)
      && T.pairing_token_gate ~now:1000 e
         = Error T.pairing_unavailable_message);
   check "refresh failure proactive fallback required explicit deadline"
     (let valid : T.enrollment =
        { account_id = "a"; server_id = "s"; environment_id = "env";
          server_name = "n"; has_token = true; expires_at = Some 1000;
          next_refresh_at = None }
      in
      let transient retry_at : T.refresh_error =
        { status = Some 502; timed_out = false; retry_at }
      in
      T.refresh_failure_outcome ~now:700 valid (transient None)
        ~backoff_sample_secs:30
      = T.Refresh_proactive_fallback 730
      && T.refresh_failure_outcome ~now:700 valid (transient (Some 900))
           ~backoff_sample_secs:30
         = T.Refresh_failed (Some 900)
      && T.refresh_failure_outcome ~now:1000 valid (transient None)
           ~backoff_sample_secs:99
         = T.Refresh_failed (Some 1036)
      && T.refresh_failure_outcome ~now:700 valid
           { status = Some 404; timed_out = false; retry_at = None }
           ~backoff_sample_secs:30
         = T.Refresh_failed None
      && T.refresh_deferral ~now:700 ~retry_at:(Some 650)
           ~backoff_sample_secs:1
         = 724);
   check "shared retry deadline blocks max transient only"
     (T.retry_deadline_blocks ~now:100 ~retry_at:(Some 101)
      && not (T.retry_deadline_blocks ~now:101 ~retry_at:(Some 101))
      && T.record_retry_deadline ~current:(Some 200)
           ~incoming:(Some 150) ~is_transient:true
         = Some 200
      && T.record_retry_deadline ~current:(Some 200)
           ~incoming:(Some 300) ~is_transient:false
         = Some 200);
   check "connect sequence waits enroll refresh failure steps"
     (T.connect_step ~has_auth:false ~has_account_id:false
        ~requires_client_name:false ~has_client_name:false
        ~has_enrollment:false ~needs_refresh:false
      = T.Wait_for_auth
      && T.connect_step ~has_auth:true ~has_account_id:false
           ~requires_client_name:false ~has_client_name:false
           ~has_enrollment:false ~needs_refresh:false
         = T.Wait_for_account_id
      && T.connect_step ~has_auth:true ~has_account_id:true
           ~requires_client_name:true ~has_client_name:false
           ~has_enrollment:true ~needs_refresh:false
         = T.Wait_for_client_name
      && T.connect_step ~has_auth:true ~has_account_id:true
           ~requires_client_name:false ~has_client_name:false
           ~has_enrollment:false ~needs_refresh:false
         = T.Enroll_before_connect
      && T.connect_step ~has_auth:true ~has_account_id:true
           ~requires_client_name:false ~has_client_name:false
           ~has_enrollment:true ~needs_refresh:true
         = T.Refresh_before_connect
      && T.connect_failure_step ~explicit_missing_server:true
           ~generic_404:false ~refresh_not_found:false
           ~reenroll_failed:false ~unauthorized:false ~disconnected:false
         = T.Reenroll_after_missing_server
      && T.connect_failure_step ~explicit_missing_server:false
           ~generic_404:true ~refresh_not_found:false
           ~reenroll_failed:false ~unauthorized:false ~disconnected:false
         = T.Preserve_after_generic_404
      && T.connect_failure_step ~explicit_missing_server:false
           ~generic_404:false ~refresh_not_found:true
           ~reenroll_failed:true ~unauthorized:false ~disconnected:false
         = T.Preserve_stale_after_failed_reenroll
      && T.connect_failure_step ~explicit_missing_server:false
           ~generic_404:false ~refresh_not_found:false
           ~reenroll_failed:false ~unauthorized:true ~disconnected:false
         = T.Refresh_after_unauthorized
      && T.handle_transition ~was_enabled:true ~now_enabled:false
         = T.Stop_connections
      && T.handle_transition ~was_enabled:false ~now_enabled:true
         = T.Restart_connections
      && T.route_virtual_client ~known_clients:[ "phone" ]
           ~client_id:"phone");
   check "pairing gates attempts recovery discard"
     (T.pairing_gate ~policy_disabled:false ~desired:T.Disabled
        ~auth_loaded:true
      = T.Pairing_not_enabled
      && T.pairing_first_attempt ~auth_error:true ~not_found:false
           ~retry_at_present:false
         = T.Pairing_retry_after_refresh
      && T.pairing_first_attempt ~auth_error:false ~not_found:true
           ~retry_at_present:false
         = T.Pairing_replace_and_retry
      && T.pairing_second_attempt ~auth_error:false ~not_found:true
           ~retry_at_present:false
         = T.Pairing_replace_then_unavailable
      && T.pairing_second_attempt ~auth_error:true ~not_found:false
           ~retry_at_present:false
         = T.Pairing_clear_then_unavailable
      && T.pairing_second_attempt ~auth_error:false ~not_found:false
           ~retry_at_present:true
         = T.Pairing_record_retry_after
      && T.pre_refresh_not_found ~is_status:true
         = T.Replace_then_unavailable
      && T.pre_refresh_not_found ~is_status:false
         = T.Replace_and_continue
      && T.pairing_refresh_recovery ~recovered:true
           ~recovered_account_id:(Some "b") ~enrollment_account_id:"a"
         = T.Recovery_clear_token_unavailable
      && T.pairing_refresh_recovery ~recovered:false
           ~recovered_account_id:None ~enrollment_account_id:"a"
         = T.Recovery_clear_token_surface_error
      && not
           (T.pairing_response_accepted ~request_account_id:"a"
              ~current_account_id:"b" ~desired:(T.Enabled None))
      && not
           (T.pairing_response_accepted ~request_account_id:"a"
              ~current_account_id:"a" ~desired:T.Disabled));
   check "pairing status code kinds error context formats"
     (T.pairing_status_code ~pairing_code:(Some "x")
        ~manual_pairing_code:None
      = Ok (`Pairing_code "x")
      && T.pairing_status_code ~pairing_code:(Some "x")
           ~manual_pairing_code:(Some "y")
         = Error
             "remote control pairing status accepts either pairingCode \
              or manualPairingCode, not both"
      && T.pairing_error_kind ~is_status:false 404 = T.Not_found
      && T.pairing_error_kind ~is_status:true 410 = T.Invalid_input
      && T.pairing_error_carries_retry 503
      && T.is_auth_error ~kind:T.Permission_denied ~policy_denied:false
      && not
           (T.is_auth_error ~kind:T.Permission_denied ~policy_denied:true)
      && T.pairing_backend_error ~is_status:false ~url:"https://x/pair"
           ~status_text:"503 Service Unavailable"
           ~request_ids:"x-request-id: request-123" ~body:"{}"
         = "remote control pairing failed at `https://x/pair`: HTTP 503 \
            Service Unavailable, request IDs: x-request-id: request-123, \
            body: {}"
      && String.length (T.body_preview (String.make 5000 'x')) = 4096);
   check "clients validation query retry kinds decode context"
     (T.clients_list_validation ~environment_id:"" ~limit:None
      = Error "remote control client list requires environmentId"
      && T.clients_list_validation ~environment_id:"env" ~limit:(Some 101)
         = Error "remote control client list limit must be between 1 and 100"
      && T.clients_list_validation ~environment_id:"env" ~limit:(Some 100)
         = Ok ()
      && T.clients_revoke_validation ~environment_id:"env" ~client_id:""
         = Error "remote control client revoke requires clientId"
      && T.clients_list_query ~cursor:(Some "c") ~limit:(Some 2)
           ~order:(Some `Desc)
         = [ ("cursor", "c"); ("limit", "2"); ("order", "desc") ]
      && T.clients_retry_after_unauthorized ~status:401 ~recovered:true
      && not (T.clients_retry_after_unauthorized ~status:403 ~recovered:true)
      && T.clients_success_error_kind 404 = T.Not_found
      && T.clients_decode_error ~url:"https://x/clients"
           ~status_text:"200 OK" ~request_ids:"none" ~body:"{"
           ~decode_error:"eof"
         = "failed to parse remote control client list response from \
            `https://x/clients`: HTTP 200 OK, request IDs: none, body: {, \
            decode error: eof");
   check "runtime auth origin account header auth load decisions"
     (T.runtime_request_decision ~runtime_configured:true
        ~endpoint_is_openai:true ~origin_supported:false ~slot_ready:true
      = T.Runtime_reject_unsupported_origin
      && T.runtime_request_decision ~runtime_configured:true
           ~endpoint_is_openai:false ~origin_supported:false
           ~slot_ready:false
         = T.Runtime_bearer_fallback
      && T.runtime_request_decision ~runtime_configured:true
           ~endpoint_is_openai:true ~origin_supported:true
           ~slot_ready:false
         = T.Runtime_not_initialized
      && T.runtime_account_check ~registered_account_id:"other"
           ~account_id:"mine"
         = Error "chatgpt-account-id does not match"
      && T.account_header_values ~selected:"mine"
           ~provider_values:[ "a"; "b" ]
         = [ "mine" ]
      && T.auth_load_decision ~has_auth:false ~uses_codex_backend:false
           ~has_account_id:false ~reloaded:false
         = T.Auth_reload_once
      && T.auth_load_decision ~has_auth:true ~uses_codex_backend:false
           ~has_account_id:false ~reloaded:true
         = T.Auth_api_key_unsupported
      && T.auth_load_decision ~has_auth:true ~uses_codex_backend:true
           ~has_account_id:false ~reloaded:true
         = T.Auth_waiting_for_account_id));

  (* completeness census: every remaining upstream test/file/module
     on the appserver line is registered (see COMPLETENESS-CENSUS.md) *)
  check_eq "census remaining tests registered" "3419"
    (string_of_int
       Codex_appserver.Codex_appserver_upstream_census.remaining_test_count);
  check_eq "census upstream files registered" "717"
    (string_of_int Codex_appserver.Codex_appserver_upstream_census.file_count);
  check_eq "census non-inventory modules registered" "48"
    (string_of_int
       Codex_appserver.Codex_appserver_upstream_census.module_count);
  check "census totals add up"
    (Codex_appserver.Codex_appserver_upstream_census_types
     .previously_registered
     + Codex_appserver.Codex_appserver_upstream_census.remaining_test_count
     = Codex_appserver.Codex_appserver_upstream_census_types
       .upstream_test_total);
  Printf.printf "%d checks, %d failures\n" !checks !failures;
  if !failures > 0 then exit 1
