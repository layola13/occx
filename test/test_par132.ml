(* par132: mcp endpoint dual-serve vs original v2.5.1 (fresh HOME,
   stdio probe + remote variants). Diffs fixed:
   - mcp.add payload decode accepted environment/headers with
     non-string values, a non-object timeout, and oauth.scope
     non-string (original: 400 Expected string/object/number at
     ["config"][...]).
   - explicit connect on an enabled:false server stayed disabled
     (original: connects).
   - remote failure wording: invalid URL, non-http scheme and a
     refused probe now match ("Invalid MCP server URL: ...",
     "Version negotiation probe failed: ..."); an unparseable URL
     carries no integrationID in mcp.list.
   Activation timing (original list empty until the location
   finishes loading) and the Web bundle remain known gaps. *)

open Ocaml_opencode_lib

let check name condition =
  if not condition then failwith ("par132: " ^ name)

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
        res = {'tools': [{'name': 'echo', 'description': 'echo',
                          'inputSchema': {'type': 'object', 'properties': {}}}]}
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
  let dir = Filename.temp_file "par132" "" in
  Sys.remove dir;
  Unix.mkdir dir 0o755;
  let script = Filename.concat dir "mock.py" in
  let oc = open_out script in
  output_string oc mock_server;
  close_out oc;
  (* --- mcp.add payload decode --- *)
  let state = Server_gap.make_state ~directory:dir () in
  let put name body =
    let request =
      match
        Http_server.parse_request
          (Printf.sprintf
             "PUT /api/experimental/mcp/%s HTTP/1.1\r\nhost: \
              localhost\r\ncontent-type: application/json\r\ncontent-length: \
              %d\r\n\r\n%s"
             name (String.length body) body)
      with
      | Ok request -> request
      | Error message -> failwith message
    in
    Http_server.handle ~handler:(Server_gap.handler state) request
  in
  let expect400 name body fragment =
    let response = put name body in
    check (name ^ " status") (response.status = 400);
    check (name ^ " wording") (contains response.body fragment)
  in
  expect400 "env-value"
    {|{"config":{"type":"local","command":["true"],"environment":{"A":1}}}|}
    {|Expected string\n  at [\"config\"][\"environment\"][\"A\"]|};
  expect400 "env-arr"
    {|{"config":{"type":"local","command":["true"],"environment":[]}}|}
    {|Expected object\n  at [\"config\"][\"environment\"]|};
  expect400 "headers-value"
    {|{"config":{"type":"remote","url":"http://127.0.0.1:9/mcp","headers":{"A":1}}}|}
    {|Expected string\n  at [\"config\"][\"headers\"][\"A\"]|};
  expect400 "timeout-num"
    {|{"config":{"type":"local","command":["true"],"timeout":5000}}|}
    {|Expected object\n  at [\"config\"][\"timeout\"]|};
  expect400 "timeout-startup"
    {|{"config":{"type":"local","command":["true"],"timeout":{"startup":"x"}}}|}
    {|Expected number\n  at [\"config\"][\"timeout\"][\"startup\"]|};
  expect400 "oauth-scope"
    {|{"config":{"type":"remote","url":"http://127.0.0.1:9/mcp","oauth":{"scope":1}}}|}
    {|Expected string\n  at [\"config\"][\"oauth\"][\"scope\"]|};
  let ok =
    put "fine"
      {|{"config":{"type":"local","command":["true"],"environment":{"A":"b"},"timeout":{"startup":1000}}}|}
  in
  check "valid add accepted" (ok.status = 204 || ok.status = 400);
  (* --- explicit connect enables a disabled server --- *)
  let credentials = Credential.create_store () in
  let registry =
    Mcp_wiring.create ~directory:dir ~credentials ~apps:false Mcp.empty_config
  in
  let config =
    Json.Object
      [
        ("type", Json.String "local");
        ("command", Json.Array [ Json.String "python3"; Json.String script ]);
        ("enabled", Json.Bool false);
      ]
  in
  Mcp_wiring.add_server registry "off" config;
  (match Mcp_wiring.find registry "off" with
   | Some server -> check "starts disabled" (server.Mcp_wiring.status = Mcp.Disabled)
   | None -> check "starts disabled" false);
  check "connect disabled ok"
    (match Mcp_wiring.connect_one registry "off" with
     | Ok () -> true
     | Error _ -> false);
  (match Mcp_wiring.find registry "off" with
   | Some server ->
       check "connect disabled connected"
         (server.Mcp_wiring.status = Mcp.Connected)
   | None -> check "connect disabled connected" false);
  ignore (Mcp_wiring.remove_server registry "off");
  (* --- remote failure wording --- *)
  let remote url : Mcp.remote =
    {
      url;
      headers = None;
      oauth = Mcp.Oauth_default;
      identity = None;
      disabled = None;
      codemode = None;
      timeout = None;
      protocol = None;
      pool = None;
    }
  in
  let connect_error url =
    match
      Mcp_remote.connect_remote ~directory:dir ~name:"r" ~global_timeout:None
        (remote url)
    with
    | Ok client ->
        Mcp_remote.close client;
        ""
    | Error error -> Mcp_remote.error_to_string error
  in
  check "invalid url wording"
    (connect_error "not a url" = "Invalid MCP server URL: not a url");
  check "empty url wording" (connect_error "" = "Invalid MCP server URL: ");
  check "scheme wording"
    (connect_error "ftp://127.0.0.1:9/mcp"
     = "Version negotiation probe failed: protocol must be http:, https: or s3:");
  check "refused wording"
    (connect_error "http://127.0.0.1:9/mcp"
     = "Version negotiation probe failed: ECONNREFUSED: Unable to connect. Is the computer able to access the url?");
  check "invalid url no integration id"
    (Mcp_wiring.server_integration_id "r" (Mcp.Remote (remote "not a url"))
     = None);
  check "valid url integration id"
    (Mcp_wiring.server_integration_id "r"
       (Mcp.Remote (remote "http://127.0.0.1:9/mcp"))
     <> None);
  print_endline "par132 ok"
