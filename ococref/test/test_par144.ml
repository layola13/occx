(* par144: provider/model/agent/command dual-serve vs original
   v2.5.1 (fresh HOME, Basic auth, custom provider/agent/command
   config, 62+23 cases, 127.0.0.1 probes):
   - Already matched: list/get/default shapes, unknown ids,
     methods, no/wrong auth, bad/file location, trailing slash,
     extra segments, %2F/%3F/%23/%20 params, legacy routes are
     the Web shell on both sides. Remaining diffs are known:
     cold provider list empty + catalog snapshot (activation),
     per-location config isolation for provider/agent/command
     lists and gets, legacy Web bundle fidelity.
   - Diffs fixed: provider.get/agent.get with an undecodable
     segment (%zz, %c3%28, a%2) returned Provider/AgentNotFound
     JSON; the router strict-decodes params, so it is a bare
     404. Path params were query-decoded ('+' -> space); the
     router decodeURIComponent keeps '+' literal. *)

open Ocaml_opencode_lib

let check name condition =
  if not condition then failwith ("par144: " ^ name)

let contains haystack needle =
  let hl = String.length haystack and nl = String.length needle in
  let rec go i =
    i + nl <= hl && (String.sub haystack i nl = needle || go (i + 1))
  in
  nl = 0 || go 0

let request_of method_ path =
  match
    Http_server.parse_request
      (Printf.sprintf
         "%s %s HTTP/1.1\r\nhost: localhost\r\ncontent-length: 0\r\n\r\n"
         method_ path)
  with
  | Ok request -> request
  | Error message -> failwith message

let () =
  let dir = Filename.temp_file "par144" "" in
  Sys.remove dir;
  Unix.mkdir dir 0o755;
  let store = Session_store.create_store () in
  let ctx =
    Server_handlers.make_context ~directory:dir ~project_id:"proj_1"
      ~version:"2.5.1" store
  in
  let bus = Server_sse.create_bus () in
  let producer = Server_events.of_context ctx bus in
  let call path =
    Http_server.handle ~handler:(Server_events.handler ctx producer)
      (request_of "GET" path)
  in
  let bare_404 name path =
    let response = call path in
    check name (response.status = 404 && response.body = "")
  in
  bare_404 "provider %zz" "/api/provider/%zz";
  bare_404 "provider %c3%28" "/api/provider/%c3%28";
  bare_404 "provider a%2" "/api/provider/a%2";
  bare_404 "agent %zz" "/api/agent/%zz";
  bare_404 "agent %c3%28" "/api/agent/%c3%28";
  let plus = call "/api/provider/a+b" in
  check "provider plus literal"
    (plus.status = 404 && contains plus.body "\"providerID\":\"a+b\"");
  let plus_agent = call "/api/agent/a+b" in
  check "agent plus literal"
    (plus_agent.status = 404
    && contains plus_agent.body "\"agentID\":\"a+b\"");
  let unknown = call "/api/provider/nope-par144" in
  check "provider unknown json"
    (unknown.status = 404
    && contains unknown.body "ProviderNotFoundError");
  print_endline "par144 ok"
