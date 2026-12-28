(* par159: mcp schema decode dual-serve vs original v2.5.1
   (fresh HOME, Basic auth, 181-case add/list/resource/connect
   decode matrix + raw/lifecycle + config-file matrices, probes
   only 127.0.0.1). Already matched: route/method matrix, name
   and config union decode, local/remote/common field decode and
   error precedence, connect/disconnect/remove, app resource/
   call gate, dup/bad location.
   Diffs fixed:
   - timeout/callback_port 1e400 (Infinity) was accepted or
     reported as range/greater-than-0; the original reports
     Expected an integer.
   - a remote server naming an identity (oidc, command, or
     unknown) lost its integrationID in mcp.list; the original
     carries one for every remote server with oauth not
     disabled and a parseable url.
   - config-file MCP servers were echoed near-verbatim: a known
     field with a bad type now drops the whole server, unknown
     and cross-type fields are dropped, the legacy spelling
     drops disabled/pool/protocol/identity and oauth
     auth_server_metadata_url, maps camelCase oauth keys,
     requires a boolean enabled, and expands a PositiveInt
     timeout number to all three leaves (an object timeout
     drops the legacy server; the native spelling also expands
     a timeout number).
   Legacy Web bundle fidelity and cold list activation timing
   remain known gaps. *)

open Ocaml_opencode_lib

let check name condition =
  if not condition then failwith ("par159: " ^ name)

let contains haystack needle =
  let hl = String.length haystack and nl = String.length needle in
  let rec go i =
    i + nl <= hl && (String.sub haystack i nl = needle || go (i + 1))
  in
  nl = 0 || go 0

let info_json text =
  match
    Config_load.parse_document ~home:"/tmp" ~dir:"/tmp" ~source:"par159"
      text
  with
  | Some info, _, _ -> Json.to_string (Config.info_to_json info)
  | None, _, _ -> failwith "par159: parse_document rejected"

let () =
  (* --- config-file server decode: bad known field drops server --- *)
  let dropped name text =
    check name (not (contains (info_json text) "\"a\""))
  in
  dropped "native bad type"
    {|{"mcp":{"servers":{"a":{"type":"bogus","command":["true"]}}}}|};
  dropped "native command string"
    {|{"mcp":{"servers":{"a":{"type":"local","command":"true"}}}}|};
  dropped "native env val num"
    {|{"mcp":{"servers":{"a":{"type":"local","command":["true"],"environment":{"A":3}}}}}|};
  dropped "native timeout zero"
    {|{"mcp":{"servers":{"a":{"type":"local","command":["true"],"timeout":{"startup":0}}}}}|};
  dropped "native protocol bogus"
    {|{"mcp":{"servers":{"a":{"type":"local","command":["true"],"protocol":"bogus"}}}}|};
  dropped "native disabled string"
    {|{"mcp":{"servers":{"a":{"type":"local","command":["true"],"disabled":"yes"}}}}|};
  dropped "native oauth callback zero"
    {|{"mcp":{"servers":{"a":{"type":"remote","url":"http://127.0.0.1:9/x","oauth":{"callback_port":0}}}}}|};
  dropped "native oauth true"
    {|{"mcp":{"servers":{"a":{"type":"remote","url":"http://127.0.0.1:9/x","oauth":true}}}}|};
  dropped "native identity num"
    {|{"mcp":{"servers":{"a":{"type":"remote","url":"http://127.0.0.1:9/x","identity":3}}}}|};
  dropped "legacy env val num"
    {|{"mcp":{"a":{"type":"local","command":["true"],"environment":{"A":3}}}}|};
  dropped "legacy timeout object"
    {|{"mcp":{"a":{"type":"local","command":["true"],"timeout":{"startup":5}}}}|};
  dropped "legacy enabled string"
    {|{"mcp":{"a":{"type":"local","command":["true"],"enabled":"no"}}}|};
  (* unknown / cross-type fields dropped, server kept *)
  let json =
    info_json
      {|{"mcp":{"servers":{"a":{"type":"local","command":["true"],"bogus":1,"url":"http://127.0.0.1:9/y","identity":"id1"}}}}|}
  in
  check "native extras dropped"
    (contains json {|"a":{"type":"local","command":["true"]}|});
  (* legacy newer fields dropped whatever their value *)
  let json =
    info_json
      {|{"mcp":{"a":{"type":"remote","url":"http://127.0.0.1:9/x","identity":"id1","protocol":"bogus","pool":"yes","disabled":"yes"}}}|}
  in
  check "legacy newer fields dropped"
    (contains json
       {|"a":{"type":"remote","url":"http://127.0.0.1:9/x"}|});
  (* legacy timeout number expands; camelCase oauth maps *)
  let json =
    info_json
      {|{"mcp":{"a":{"type":"remote","url":"http://127.0.0.1:9/x","oauth":{"clientId":"i","callbackPort":8123},"timeout":5000}}}|}
  in
  check "legacy timeout expands"
    (contains json
       {|"timeout":{"startup":5000,"catalog":5000,"execution":5000}|});
  check "legacy oauth camel maps"
    (contains json {|"oauth":{"client_id":"i","callback_port":8123}|});
  (* native oauth camel dropped, auth metadata kept *)
  let json =
    info_json
      {|{"mcp":{"servers":{"a":{"type":"remote","url":"http://127.0.0.1:9/x","oauth":{"clientId":"i","auth_server_metadata_url":"http://127.0.0.1/m"}}}}}|}
  in
  check "native oauth camel dropped"
    (contains json
       {|"oauth":{"auth_server_metadata_url":"http://127.0.0.1/m"}|});
  let json =
    info_json
      {|{"mcp":{"servers":{"a":{"type":"remote","url":"http://127.0.0.1:9/x","timeout":5000}}}}|}
  in
  check "native timeout number expands"
    (contains json
       {|"timeout":{"startup":5000,"catalog":5000,"execution":5000}|});
  (* --- integrationID: identity does not suppress it --- *)
  let remote ?(identity = None) ?(oauth = Mcp.Oauth_default) () : Mcp.remote =
    {
      url = "http://127.0.0.1:9/x";
      headers = None;
      oauth;
      identity;
      disabled = None;
      codemode = None;
      timeout = None;
      protocol = None;
      pool = None;
    }
  in
  check "identity keeps integration id"
    (Mcp_wiring.server_integration_id "r"
       (Mcp.Remote (remote ~identity:(Some "nope") ()))
     <> None);
  check "oauth false no integration id"
    (Mcp_wiring.server_integration_id "r"
       (Mcp.Remote (remote ~oauth:Mcp.Oauth_disabled ()))
     = None);
  (* --- add endpoint: Infinity is Expected an integer --- *)
  let dir = Filename.temp_file "par159" "" in
  Sys.remove dir;
  Unix.mkdir dir 0o755;
  let state = Server_gap.make_state ~directory:dir () in
  let put body =
    match
      Http_server.parse_request
        (Printf.sprintf
           "PUT /api/experimental/mcp/zz HTTP/1.1\r\nhost: \
            localhost\r\ncontent-type: application/json\r\n\
            content-length: %d\r\n\r\n%s"
           (String.length body) body)
    with
    | Ok request ->
        Http_server.handle ~handler:(Server_gap.handler state) request
    | Error message -> failwith message
  in
  let response =
    put
      {|{"config":{"type":"local","command":["true"],"timeout":{"startup":1e400}}}|}
  in
  check "timeout inf status" (response.status = 400);
  check "timeout inf wording"
    (contains response.body
       {|Expected an integer\n  at [\"config\"][\"timeout\"][\"startup\"]|});
  let response =
    put
      {|{"config":{"type":"remote","url":"http://127.0.0.1:9/x","oauth":{"callback_port":-1e400}}}|}
  in
  check "callback inf status" (response.status = 400);
  check "callback inf wording"
    (contains response.body
       {|Expected an integer\n  at [\"config\"][\"oauth\"][\"callback_port\"]|});
  print_endline "par159 ok"
