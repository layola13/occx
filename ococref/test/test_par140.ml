(* par140: mcp endpoint dual-serve vs original v2.5.1 (fresh HOME,
   84-case lifecycle/decode matrix + 32-case schema matrix, probes
   only 127.0.0.1). Diffs fixed:
   - mcp.add payload decode accepted non-boolean disabled/codemode/
     pool, bad protocol, non-PositiveInt timeout fields, oauth
     client_id/client_secret/redirect_uri/auth_server_metadata_url
     non-string, callback_port out of 1..65535 or fractional, and
     identity non-string (original: 400 Expected ... at
     ["config"][...] in schema order).
   - API add honored legacy enabled:false (original: schema has
     only disabled; enabled is an unknown key and dropped, so the
     server connects; camelCase oauth keys likewise dropped).
   - Local failure wording: exited process carries the
     "Connection closed: " prefix, empty command is "MCP server
     command is empty", empty program is
     "Unknown: ChildProcess.spawn ( )".
   - Undecodable :server segment (%zz, %c3%28) is a bare 404
     before payload decode, not McpServerNotFoundError.
   Activation timing (pending vs failed) remains a known gap. *)

open Ocaml_opencode_lib

let check name condition =
  if not condition then failwith ("par140: " ^ name)

let contains haystack needle =
  let hl = String.length haystack and nl = String.length needle in
  let rec go i =
    i + nl <= hl && (String.sub haystack i nl = needle || go (i + 1))
  in
  nl = 0 || go 0

let mock_server =
  {|
import sys, json
for line in sys.stdin:
    try: m = json.loads(line)
    except: continue
    mid = m.get('id'); method = m.get('method', '')
    if mid is None: continue
    if method == 'initialize':
        res = {'protocolVersion': m.get('params', {}).get('protocolVersion', '2024-11-05'),
               'capabilities': {'tools': {}, 'resources': {}},
               'serverInfo': {'name': 'probe', 'version': '1.0'}}
    elif method == 'tools/list':
        res = {'tools': []}
    elif method == 'resources/list':
        res = {'resources': []}
    elif method == 'resources/templates/list':
        res = {'resourceTemplates': []}
    elif method == 'prompts/list':
        res = {'prompts': []}
    else:
        res = {}
    sys.stdout.write(json.dumps({'jsonrpc': '2.0', 'id': mid, 'result': res}) + '\n')
    sys.stdout.flush()
|}

let () =
  let dir = Filename.temp_file "par140" "" in
  Sys.remove dir;
  Unix.mkdir dir 0o755;
  let script = Filename.concat dir "mock.py" in
  let oc = open_out script in
  output_string oc mock_server;
  close_out oc;
  (* --- mcp.add payload decode (schema order) --- *)
  let state = Server_gap.make_state ~directory:dir () in
  let request method_ path body =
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
  let put name body =
    request "PUT" ("/api/experimental/mcp/" ^ name) body
  in
  let expect400 name body fragment =
    let response = put name body in
    check (name ^ " status") (response.status = 400);
    check (name ^ " wording") (contains response.body fragment)
  in
  expect400 "disabled-str"
    {|{"config":{"type":"local","command":["true"],"disabled":"yes"}}|}
    {|Expected boolean\n  at [\"config\"][\"disabled\"]|};
  expect400 "codemode-str"
    {|{"config":{"type":"local","command":["true"],"codemode":"yes"}}|}
    {|Expected boolean\n  at [\"config\"][\"codemode\"]|};
  expect400 "pool-str"
    {|{"config":{"type":"local","command":["true"],"pool":"yes"}}|}
    {|Expected boolean\n  at [\"config\"][\"pool\"]|};
  expect400 "protocol-bad"
    {|{"config":{"type":"local","command":["true"],"protocol":"bogus"}}|}
    {|Expected Mcp.Protocol\n  at [\"config\"][\"protocol\"]|};
  expect400 "timeout-zero"
    {|{"config":{"type":"local","command":["true"],"timeout":{"startup":0}}}|}
    {|Expected a value greater than 0\n  at [\"config\"][\"timeout\"][\"startup\"]|};
  expect400 "timeout-float"
    {|{"config":{"type":"local","command":["true"],"timeout":{"catalog":1.5}}}|}
    {|Expected an integer\n  at [\"config\"][\"timeout\"][\"catalog\"]|};
  expect400 "oauth-client-id"
    {|{"config":{"type":"remote","url":"http://127.0.0.1:9/mcp","oauth":{"client_id":1}}}|}
    {|Expected string\n  at [\"config\"][\"oauth\"][\"client_id\"]|};
  expect400 "oauth-callback-big"
    {|{"config":{"type":"remote","url":"http://127.0.0.1:9/mcp","oauth":{"callback_port":65536}}}|}
    {|Expected a value between 1 and 65535\n  at [\"config\"][\"oauth\"][\"callback_port\"]|};
  expect400 "oauth-redirect"
    {|{"config":{"type":"remote","url":"http://127.0.0.1:9/mcp","oauth":{"redirect_uri":1}}}|}
    {|Expected string\n  at [\"config\"][\"oauth\"][\"redirect_uri\"]|};
  expect400 "identity-num"
    {|{"config":{"type":"remote","url":"http://127.0.0.1:9/mcp","identity":1}}|}
    {|Expected string\n  at [\"config\"][\"identity\"]|};
  (* --- undecodable :server segment: bare 404 before payload --- *)
  let bad = put "%zz" "{bad" in
  check "badenc status" (bad.status = 404);
  check "badenc bare" (bad.body = "");
  let bad2 = request "DELETE" "/api/experimental/mcp/%c3%28" "" in
  check "badenc remove status" (bad2.status = 404);
  check "badenc remove bare" (bad2.body = "");
  (* --- API add drops legacy enabled, honors disabled --- *)
  let credentials = Credential.create_store () in
  let registry =
    Mcp_wiring.create ~directory:dir ~credentials ~apps:false Mcp.empty_config
  in
  let config extra =
    Json.Object
      ([ ("type", Json.String "local");
         ("command", Json.Array [ Json.String "python3"; Json.String script ]) ]
      @ extra)
  in
  Mcp_wiring.add_server registry "legacy"
    (config [ ("enabled", Json.Bool false) ]);
  (match Mcp_wiring.find registry "legacy" with
   | Some server ->
       check "enabled dropped connects"
         (server.Mcp_wiring.status = Mcp.Connected)
   | None -> check "enabled dropped connects" false);
  ignore (Mcp_wiring.remove_server registry "legacy");
  Mcp_wiring.add_server registry "off"
    (config [ ("disabled", Json.Bool true) ]);
  (match Mcp_wiring.find registry "off" with
   | Some server ->
       check "disabled honored" (server.Mcp_wiring.status = Mcp.Disabled)
   | None -> check "disabled honored" false);
  ignore (Mcp_wiring.remove_server registry "off");
  (* --- local failure wording --- *)
  let local command : Mcp.local =
    { command; cwd = None; environment = None; disabled = None;
      codemode = None; timeout = None; protocol = None; pool = None }
  in
  (match Mcp.spawn ~directory:dir ~name:"empty" (local []) with
   | Error message ->
       check "empty command" (message = "MCP server command is empty")
   | Ok _ -> check "empty command" false);
  (match Mcp.spawn ~directory:dir ~name:"blank" (local [ "" ]) with
   | Error message ->
       check "blank program" (message = "Unknown: ChildProcess.spawn ( )")
   | Ok _ -> check "blank program" false);
  (match
     Mcp.connect_local ~directory:dir ~name:"exit3" ~global_timeout:None
       (local [ "python3"; "-c"; "import sys;sys.exit(3)" ])
   with
   | Error message ->
       check "exited prefix"
         (contains message
            "Connection closed: MCP server process exited with code 3")
   | Ok _ -> check "exited prefix" false);
  print_endline "par140 ok"
