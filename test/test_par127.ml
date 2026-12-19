(* par127: global/health/path + location/info dual-serve vs
   original v2.5.1. Legacy /global/health, /global/config, /path
   are gone in v2 (Web fallback both sides); /api/info matched.
   Diffs fixed:
   - location.get ignored location[directory]/x-opencode-directory
     (always serve directory); now resolves the requested
     directory, 404 LocationNotFoundError when missing, 500
     UnknownError for a file, project = git root / realpath.
   - Directory values normalize lexically (trailing slash, dot
     segments; "." stays ".").
   - Repeated location[directory] is first-wins, not 400.
   - model/provider/agent/form/pty/shell envelopes name the
     requested location.
   - debug.location lists activated locations only (fresh serve
     []), and DELETE evicts the requested directory. *)

open Ocaml_opencode_lib

let check name cond =
  if not cond then failwith ("par127: " ^ name)

let contains haystack needle =
  let hl = String.length haystack and nl = String.length needle in
  let rec go i =
    i + nl <= hl && (String.sub haystack i nl = needle || go (i + 1))
  in
  nl = 0 || go 0

let request ?(headers = []) query : Http_server.request =
  { Http_server.method_ = "GET"; path = "/api/location"; query; headers;
    body = "" }

let call state query =
  let route, params =
    match Protocol.match_route ~method_:"GET" ~path:"/api/location" with
    | Some found -> found
    | None -> failwith "par127: route"
  in
  match Server_gap.handler state (request query) route params with
  | Some response -> response
  | None -> failwith "par127: no handler"

let () =
  check "normalize trailing"
    (Server_gap.normalize_directory "/tmp/plain/" = "/tmp/plain");
  check "normalize dotdot"
    (Server_gap.normalize_directory "/tmp/plain/sub/.." = "/tmp/plain");
  check "normalize dot" (Server_gap.normalize_directory "." = ".");
  check "normalize root" (Server_gap.normalize_directory "/" = "/");
  check "normalize relative"
    (Server_gap.normalize_directory "a/./b" = "a/b");
  let state = Server_gap.make_state ~directory:"/tmp" () in
  check "debug fresh empty" (Server_gap.opened_locations state = []);
  let response = call state [ ("location[directory]", "/nonexistent-xyz") ] in
  check "missing 404" (response.Http_server.status = 404);
  check "missing tag"
    (contains response.Http_server.body
       {|{"_tag":"LocationNotFoundError","location":{"directory":"/nonexistent-xyz"},"message":"Location not found: /nonexistent-xyz"}|});
  let response = call state [ ("location[directory]", "/etc/hosts") ] in
  check "file 500" (response.Http_server.status = 500);
  check "file tag"
    (contains response.Http_server.body {|"UnknownError"|});
  (* dup first-wins: first value resolves, second ignored *)
  let response =
    call state
      [ ("location[directory]", "/tmp"); ("location[directory]", "/etc") ]
  in
  check "dup first wins" (response.Http_server.status = 200);
  check "dup directory"
    (contains response.Http_server.body {|"directory":"/tmp"|});
  check "activated recorded"
    (List.exists
       (fun (dir, _, _) -> dir = "/tmp")
       (Server_gap.opened_locations state));
  (* evict *)
  let route, params =
    match Protocol.match_route ~method_:"DELETE" ~path:"/api/debug/location"
    with
    | Some found -> found
    | None -> failwith "par127: evict route"
  in
  let req =
    { (request [ ("location[directory]", "/tmp") ]) with
      Http_server.method_ = "DELETE"; path = "/api/debug/location" }
  in
  (match Server_gap.handler state req route params with
   | Some response -> check "evict 204" (response.Http_server.status = 204)
   | None -> failwith "par127: evict handler");
  check "evicted"
    (not
       (List.exists
          (fun (dir, _, _) -> dir = "/tmp")
          (Server_gap.opened_locations state)))
