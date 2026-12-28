(* par151: mcp endpoint dual-serve vs original v2.5.1 (fresh
   HOME, Basic auth, 113-case route/decode matrix + 45-case
   connected lifecycle + sort/location matrices, 127.0.0.1
   probes only):
   - Already matched: list/resource catalog methods, connect/
     disconnect/remove unknown, app resource/call decode and
     the apps-disabled 403 gate, client-mcp, add variants,
     name encodings, duplicate add, remote failures.
   - Diff fixed: a legacy config server [disabled] was kept
     (status disabled); the original drops it and only legacy
     [enabled] migrates to [disabled]. The native servers
     spelling keeps [disabled] and drops [enabled].
   - Diff fixed: mcp.list sorted by byte order; the original
     sorts by name.localeCompare (punctuation, digits, then
     case-insensitive letters).
   - Diff fixed: the MCP registry was global; the original
     reads the request location's service, so servers added
     or configured under one directory are invisible and not
     found under another.
   Cold list/resource activation timing remains a known gap. *)

open Ocaml_opencode_lib

let check name condition =
  if not condition then failwith ("par151: " ^ name)

let contains haystack needle =
  let hl = String.length haystack and nl = String.length needle in
  let rec go i =
    i + nl <= hl && (String.sub haystack i nl = needle || go (i + 1))
  in
  nl = 0 || go 0

let info_json text =
  match
    Config_load.parse_document ~home:"/tmp" ~dir:"/tmp" ~source:"par151"
      text
  with
  | Some info, _, _ -> Json.to_string (Config.info_to_json info)
  | None, _, _ -> failwith "par151: parse_document rejected"

let request_of method_ path ?(body = "") () =
  match
    Http_server.parse_request
      (Printf.sprintf
         "%s %s HTTP/1.1\r\nhost: localhost\r\ncontent-length: %d\r\n\r\n%s"
         method_ path (String.length body) body)
  with
  | Ok request -> request
  | Error message -> failwith message

let () =
  (* legacy spelling: disabled dropped, enabled migrates *)
  let json =
    info_json
      {|{"mcp":{"a":{"type":"local","command":["true"],"disabled":true},
                "b":{"type":"local","command":["true"],"enabled":false},
                "c":{"type":"local","command":["true"],"disabled":true,"enabled":true},
                "d":{"type":"local","command":["true"],"disabled":false}}}|}
  in
  check "legacy disabled dropped"
    (contains json {|"a":{"type":"local","command":["true"]}|});
  check "legacy enabled migrates"
    (contains json
       {|"b":{"type":"local","command":["true"],"disabled":true}|});
  check "legacy enabled wins over disabled"
    (contains json
       {|"c":{"type":"local","command":["true"],"disabled":false}|});
  check "legacy disabled false dropped"
    (contains json {|"d":{"type":"local","command":["true"]}|});
  (* native spelling: disabled kept, enabled dropped *)
  let json =
    info_json
      {|{"mcp":{"servers":{
          "x":{"type":"local","command":["true"],"disabled":true},
          "y":{"type":"local","command":["true"],"enabled":false},
          "z":{"type":"local","command":["true"],"enabled":false,"disabled":false}}}}|}
  in
  check "native disabled kept"
    (contains json
       {|"x":{"type":"local","command":["true"],"disabled":true}|});
  check "native enabled dropped"
    (contains json {|"y":{"type":"local","command":["true"]}|});
  check "native disabled wins over enabled"
    (contains json
       {|"z":{"type":"local","command":["true"],"disabled":false}|});
  (* list sort: localeCompare order *)
  let names =
    Server_seed.mcp_servers
      (List.map
         (fun name ->
           ( { Mcp.name; status = Mcp.Disabled; title = None }, None ))
         [ "zebra"; "Apple"; "apple"; "a-b"; "a_b"; "a.b"; "a0"; "aA";
           "10x"; "2x"; "_x"; "-x"; ".x"; "B"; "a"; "a b"; "a/b"; "a+b" ])
    |> List.filter_map (fun item ->
           match Json.find "name" item with
           | Some (Json.String name) -> Some name
           | _ -> None)
  in
  check "locale sort order"
    (names
     = [ "_x"; "-x"; ".x"; "10x"; "2x"; "a"; "a b"; "a_b"; "a-b";
         "a.b"; "a/b"; "a+b"; "a0"; "aA"; "apple"; "Apple"; "B";
         "zebra" ]);
  (* provider receives the request location directory *)
  let dir = Filename.temp_file "par151" "" in
  Sys.remove dir;
  Unix.mkdir dir 0o755;
  let seen = ref [] in
  Server_gap.set_mcp_provider Server_gap.default_state
    {
      Server_gap.mcp_list =
        (fun directory ->
          seen := ("list", directory) :: !seen;
          []);
      mcp_add =
        (fun directory server _ ->
          seen := ("add:" ^ server, directory) :: !seen);
      mcp_remove =
        (fun directory server ->
          seen := ("remove:" ^ server, directory) :: !seen;
          directory = dir);
      mcp_connect =
        (fun directory server ->
          seen := ("connect:" ^ server, directory) :: !seen;
          directory = dir);
      mcp_disconnect =
        (fun directory server ->
          seen := ("disconnect:" ^ server, directory) :: !seen;
          directory = dir);
      mcp_catalog =
        (fun directory ->
          seen := ("catalog", directory) :: !seen;
          Json.Object
            [ ("resources", Json.Array []); ("templates", Json.Array []) ]);
      mcp_app_resource =
        (fun directory server _ ->
          seen := ("app-resource:" ^ server, directory) :: !seen;
          Error "nope");
      mcp_app_call =
        (fun directory server _ _ ->
          seen := ("app-call:" ^ server, directory) :: !seen;
          Error "nope");
    };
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
  let response = call "GET" "/api/mcp?location[directory]=/tmp" () in
  check "list other location ok" (response.status = 200);
  check "list directory passed" (List.mem ("list", "/tmp") !seen);
  let response =
    call "DELETE" "/api/experimental/mcp/mock?location[directory]=/tmp" ()
  in
  check "remove other location not found" (response.status = 404);
  check "remove directory passed"
    (List.mem ("remove:mock", "/tmp") !seen);
  let response =
    call "POST" "/api/experimental/mcp/mock/connect?location[directory]=/tmp"
      ()
  in
  check "connect other location not found" (response.status = 404);
  let response = call "GET" "/api/mcp/resource?location[directory]=/tmp" () in
  check "catalog other location ok" (response.status = 200);
  check "catalog directory passed" (List.mem ("catalog", "/tmp") !seen);
  print_endline "par151 ok"
