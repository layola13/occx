(* par181: mcp endpoint dual-serve vs original v2.5.1 (fresh
   HOME, Basic auth, 127.0.0.1 probes only; ~62-case decode/
   name/app/client-token matrix + timeout/connect round +
   rich catalog pagination/invalid-entry rounds + field matrix
   + config env/file substitution + remote HTTP JSON/session/
   SSE rounds).
   Already matched: add decode finite/unknown fields, name
   segment edges, client-token query decode, methods, config
   {env:}/{file:} substitution, remote session/SSE catalog.
   Diffs fixed:
   - resources/templates catalog validates strictly against
     the MCP SDK schema: a malformed entry (junk, missing
     name/uri, bad-typed title/description/mimeType/size/
     annotations/icons/_meta, priority outside 0..1, bad
     audience/lastModified, icon without src or bad theme)
     fails the whole list instead of being filtered; a
     resources failure empties templates too, a templates
     failure keeps resources. Page shape is strict too
     (missing/non-array key, non-string nextCursor, non-object
     _meta). Empty uri/name/uriTemplate and unknown fields
     pass; template size is an unknown field.
   - app/call arguments is Record<string, JSON>: a 1e400
     anywhere inside now 400s "Expected JSON value" at the
     top-level key before the apps gate, like par180 metadata.
   - MCP request timeouts report "Request timed out" (the SDK
     message) in server status, not "MCP request <method>
     timed out after <n>ms" (local and remote).
   - remote server/discover carries MCP-Protocol-Version:
     2026-07-28; catalog fetches resources before templates.
   Residuals: add/connect pending-vs-synchronous timing,
   connect blocking /api/info in occ, cursor-loop pagination,
   legacy Web bundle fidelity. *)

open Ocaml_opencode_lib

let check name condition =
  if not condition then failwith ("par181: " ^ name)

let contains haystack needle =
  let hl = String.length haystack and nl = String.length needle in
  let rec go i =
    i + nl <= hl && (String.sub haystack i nl = needle || go (i + 1))
  in
  nl = 0 || go 0

let parse text =
  Json.parse_exn text

let junk_server =
  {|
import json, sys
for line in sys.stdin:
    line = line.strip()
    if not line: continue
    try: msg = json.loads(line)
    except: continue
    mid = msg.get("id"); method = msg.get("method", "")
    if mid is None: continue
    if method == "initialize":
        res = {"protocolVersion": (msg.get("params") or {}).get("protocolVersion", "2025-03-26"),
               "capabilities": {"tools": {}, "resources": {}, "prompts": {}},
               "serverInfo": {"name": "junk", "version": "1.0"}}
    elif method == "tools/list": res = {"tools": []}
    elif method == "resources/list":
        res = {"resources": [{"uri": "x://a", "name": "a"}, "junk",
                             {"uri": "x://b", "name": "b"}]}
    elif method == "resources/templates/list":
        res = {"resourceTemplates": [{"uriTemplate": "x://{id}", "name": "t"}]}
    elif method == "prompts/list": res = {"prompts": []}
    elif method == "ping": res = {}
    else:
        print(json.dumps({"jsonrpc": "2.0", "id": mid,
                          "error": {"code": -32601, "message": "nope"}}), flush=True)
        continue
    print(json.dumps({"jsonrpc": "2.0", "id": mid, "result": res}), flush=True)
|}

let hang_tools_server =
  {|
import json, sys, time
for line in sys.stdin:
    line = line.strip()
    if not line: continue
    try: msg = json.loads(line)
    except: continue
    mid = msg.get("id"); method = msg.get("method", "")
    if mid is None: continue
    if method == "tools/list":
        time.sleep(30); continue
    if method == "initialize":
        res = {"protocolVersion": (msg.get("params") or {}).get("protocolVersion", "2025-03-26"),
               "capabilities": {"tools": {}, "resources": {}, "prompts": {}},
               "serverInfo": {"name": "hang", "version": "1.0"}}
    elif method == "resources/list": res = {"resources": []}
    elif method == "resources/templates/list": res = {"resourceTemplates": []}
    elif method == "prompts/list": res = {"prompts": []}
    elif method == "ping": res = {}
    else:
        print(json.dumps({"jsonrpc": "2.0", "id": mid,
                          "error": {"code": -32601, "message": "nope"}}), flush=True)
        continue
    print(json.dumps({"jsonrpc": "2.0", "id": mid, "result": res}), flush=True)
|}

let local_config ~dir ~script ?timeout () : Mcp.config =
  {
    timeout = None;
    servers =
      [
        ( "s1",
          Mcp.Local
            {
              command = [ "python3"; script ];
              cwd = Some dir;
              environment = None;
              disabled = None;
              codemode = None;
              timeout;
              protocol = None;
              pool = None;
            } );
      ];
  }

let () =
  (* strict resource/template decode *)
  let res_ok text = Mcp.decode_resource ~server:"s" (parse text) <> None in
  let tmpl_ok text =
    Mcp.decode_resource_template ~server:"s" (parse text) <> None
  in
  check "resource plain" (res_ok {|{"uri":"x://a","name":"a"}|});
  check "resource empty uri/name" (res_ok {|{"uri":"","name":""}|});
  check "resource unknown field"
    (res_ok {|{"uri":"x://a","name":"a","zzz":1}|});
  check "resource rich"
    (res_ok
       {|{"uri":"x://a","name":"a","title":"A","description":"d","mimeType":"text/plain","size":-1.5,"annotations":{"audience":["user"],"priority":0.5,"lastModified":"2025-01-01T00:00:00Z","zzz":1},"icons":[{"src":"http://127.0.0.1/i","sizes":["48x48"],"theme":"dark"}],"_meta":{"k":1}}|});
  List.iter
    (fun (label, text) -> check ("resource bad " ^ label) (not (res_ok text)))
    [
      ("junk", {|"junk"|});
      ("nouri", {|{"name":"a"}|});
      ("noname", {|{"uri":"x://a"}|});
      ("title num", {|{"uri":"x://a","name":"a","title":5}|});
      ("desc null", {|{"uri":"x://a","name":"a","description":null}|});
      ("mime num", {|{"uri":"x://a","name":"a","mimeType":5}|});
      ("size str", {|{"uri":"x://a","name":"a","size":"big"}|});
      ("ann str", {|{"uri":"x://a","name":"a","annotations":"x"}|});
      ( "priority range",
        {|{"uri":"x://a","name":"a","annotations":{"priority":2}}|} );
      ( "audience bad",
        {|{"uri":"x://a","name":"a","annotations":{"audience":["robot"]}}|} );
      ( "lastModified bad",
        {|{"uri":"x://a","name":"a","annotations":{"lastModified":"notdate"}}|}
      );
      ("icons junk", {|{"uri":"x://a","name":"a","icons":["junk"]}|});
      ( "icon nosrc",
        {|{"uri":"x://a","name":"a","icons":[{"mimeType":"image/png"}]}|} );
      ( "icon theme",
        {|{"uri":"x://a","name":"a","icons":[{"src":"http://127.0.0.1/i","theme":"blue"}]}|}
      );
      ("meta str", {|{"uri":"x://a","name":"a","_meta":"x"}|});
    ];
  check "template plain" (tmpl_ok {|{"uriTemplate":"x://{id}","name":"t"}|});
  check "template empty uriTemplate"
    (tmpl_ok {|{"uriTemplate":"","name":"t"}|});
  check "template size unknown"
    (tmpl_ok {|{"uriTemplate":"x://{id}","name":"t","size":"big"}|});
  check "template desc num"
    (not (tmpl_ok {|{"uriTemplate":"x://{id}","name":"t","description":5}|}));
  check "template notmpl" (not (tmpl_ok {|{"name":"t"}|}));
  (* app/call arguments finite decode before the apps gate *)
  let dir = Filename.temp_file "par181" "" in
  Sys.remove dir;
  Unix.mkdir dir 0o755;
  let state = Server_gap.make_state ~directory:dir () in
  let call method_ path ?(body = "") () =
    match
      Http_server.parse_request
        (Printf.sprintf
           "%s %s HTTP/1.1\r\nhost: localhost\r\ncontent-type: \
            application/json\r\ncontent-length: %d\r\n\r\n%s"
           method_ path (String.length body) body)
    with
    | Ok request -> Http_server.handle ~handler:(Server_gap.handler state) request
    | Error message -> failwith message
  in
  let response =
    call "POST" "/api/experimental/mcp/zz/app/call"
      ~body:{|{"sessionID":"ses_x","name":"t","arguments":{"a":1e400}}|} ()
  in
  check "app call finite status" (response.status = 400);
  check "app call finite wording"
    (contains response.body {|Expected JSON value\n  at [\"arguments\"][\"a\"]|});
  let response =
    call "POST" "/api/experimental/mcp/zz/app/call"
      ~body:{|{"sessionID":"ses_x","name":"t","arguments":{"a":{"b":[1,-1e400]}}}|}
      ()
  in
  check "app call finite deep status" (response.status = 400);
  check "app call finite deep wording"
    (contains response.body {|at [\"arguments\"][\"a\"]|});
  let response =
    call "POST" "/api/experimental/mcp/zz/app/call"
      ~body:{|{"sessionID":"ses_x","name":"t","arguments":{"a":1}}|} ()
  in
  check "app call finite ok passes decode" (response.status <> 400);
  (* junk resource entry empties the whole catalog *)
  let script = Filename.concat dir "junk_server.py" in
  let oc = open_out script in
  output_string oc junk_server;
  close_out oc;
  let registry =
    Mcp_wiring.create ~directory:dir ~version:"2.5.1"
      ~credentials:(Credential.create_store ())
      (local_config ~dir ~script ())
  in
  ignore (Mcp_wiring.connect_all registry);
  let catalog = Mcp_wiring.resource_catalog registry in
  check "junk catalog resources empty" (catalog.resources = []);
  check "junk catalog templates empty" (catalog.templates = []);
  (* tools/list timeout reports the SDK message *)
  let script = Filename.concat dir "hang_server.py" in
  let oc = open_out script in
  output_string oc hang_tools_server;
  close_out oc;
  let timeout : Mcp.timeout =
    { startup = Some 900; catalog = Some 900; execution = Some 900 }
  in
  let registry =
    Mcp_wiring.create ~directory:dir ~version:"2.5.1"
      ~credentials:(Credential.create_store ())
      (local_config ~dir ~script ~timeout ())
  in
  ignore (Mcp_wiring.connect_all registry);
  (match (List.hd (Mcp_wiring.statuses registry)).status with
   | Mcp.Failed message -> check "timeout wording" (message = "Request timed out")
   | _ -> check "timeout failed" false);
  print_endline "par181 ok"
