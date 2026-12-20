(* par192: mcp endpoint dual-serve vs original v2.5.1 (fresh
   HOME, Basic auth, 127.0.0.1 probes only; 134-case add
   decode/lifecycle/name/method/location matrix + 63-case
   initialize-result matrix + version/capability/icon rounds).
   Already matched: add decode, good-server lifecycle, junk
   tools/prompts catalogs, server->client roots/ping/logging
   during initialize, name segment edges, client-mcp gates,
   app gates, location 404s.
   Diffs fixed:
   - initialize result validates against the SDK schema: a
     missing/mistyped protocolVersion, capabilities (incl.
     record leaves experimental/logging/completions/extensions
     and boolean prompts/resources/tools leaves), serverInfo
     (name/version required; title/description/websiteUrl/
     icons strict), instructions or _meta fails the connection
     with "Invalid result for initialize: <zod issues>"
     instead of connecting. Local and remote share the check.
   - a well-formed but unsupported protocolVersion (anything
     outside 2025-11-25/2025-06-18/2025-03-26/2024-11-05/
     2024-10-07) fails with "Server's protocol version is not
     supported: <version>".
   - disconnect drops the serverInfo title from the disabled
     row.
   Residuals: add/connect pending-vs-synchronous timing (the
   original can sit pending and hang remove on a non-object
   initialize result), legacy Web bundle fidelity. *)

open Ocaml_opencode_lib

let check name condition =
  if not condition then failwith ("par192: " ^ name)

let contains haystack needle =
  let hl = String.length haystack and nl = String.length needle in
  let rec go i =
    i + nl <= hl && (String.sub haystack i nl = needle || go (i + 1))
  in
  nl = 0 || go 0

let validate text = Mcp.validate_initialize_result (Json.parse_exn text)

let expect_ok name text =
  match validate text with
  | Ok () -> ()
  | Error message -> failwith ("par192: " ^ name ^ " should pass: " ^ message)

let expect_error name text needle =
  match validate text with
  | Ok () -> failwith ("par192: " ^ name ^ " should fail")
  | Error message ->
      check (name ^ " wording: " ^ message) (contains message needle)

let base =
  {|{"protocolVersion":"2025-03-26","capabilities":{},
     "serverInfo":{"name":"x","version":"1"}}|}

let () =
  expect_ok "base" base;
  List.iter
    (fun version ->
      expect_ok ("supported " ^ version)
        (Printf.sprintf
           {|{"protocolVersion":"%s","capabilities":{},
              "serverInfo":{"name":"x","version":"1"}}|}
           version))
    [ "2025-11-25"; "2025-06-18"; "2025-03-26"; "2024-11-05"; "2024-10-07" ];
  expect_error "unsupported version"
    {|{"protocolVersion":"1999-01-01","capabilities":{},
       "serverInfo":{"name":"x","version":"1"}}|}
    "Server's protocol version is not supported: 1999-01-01";
  expect_error "modern version on legacy"
    {|{"protocolVersion":"2026-07-28","capabilities":{},
       "serverInfo":{"name":"x","version":"1"}}|}
    "Server's protocol version is not supported: 2026-07-28";
  expect_error "version missing"
    {|{"capabilities":{},"serverInfo":{"name":"x","version":"1"}}|}
    {|"path": [
      "protocolVersion"
    ]|};
  expect_error "version number"
    {|{"protocolVersion":5,"capabilities":{},
       "serverInfo":{"name":"x","version":"1"}}|}
    "expected string, received number";
  expect_error "capabilities missing"
    {|{"protocolVersion":"2025-03-26",
       "serverInfo":{"name":"x","version":"1"}}|}
    "expected object, received undefined";
  expect_error "capabilities string"
    {|{"protocolVersion":"2025-03-26","capabilities":"x",
       "serverInfo":{"name":"x","version":"1"}}|}
    "expected object, received string";
  expect_error "capabilities tools string"
    {|{"protocolVersion":"2025-03-26","capabilities":{"tools":"x"},
       "serverInfo":{"name":"x","version":"1"}}|}
    {|"capabilities",
      "tools"|};
  expect_error "prompts listChanged string"
    {|{"protocolVersion":"2025-03-26",
       "capabilities":{"prompts":{"listChanged":"x"}},
       "serverInfo":{"name":"x","version":"1"}}|}
    "expected boolean, received string";
  expect_error "experimental string"
    {|{"protocolVersion":"2025-03-26",
       "capabilities":{"experimental":"x"},
       "serverInfo":{"name":"x","version":"1"}}|}
    "expected record, received string";
  expect_ok "capabilities unknown key"
    {|{"protocolVersion":"2025-03-26",
       "capabilities":{"bogus":{"a":1}},
       "serverInfo":{"name":"x","version":"1"}}|};
  expect_error "serverInfo missing"
    {|{"protocolVersion":"2025-03-26","capabilities":{}}|}
    {|"path": [
      "serverInfo"
    ]|};
  expect_error "serverInfo name missing"
    {|{"protocolVersion":"2025-03-26","capabilities":{},
       "serverInfo":{"version":"1"}}|}
    {|"serverInfo",
      "name"|};
  expect_error "serverInfo title number"
    {|{"protocolVersion":"2025-03-26","capabilities":{},
       "serverInfo":{"name":"x","version":"1","title":5}}|}
    "expected string, received number";
  expect_error "icons junk entry"
    {|{"protocolVersion":"2025-03-26","capabilities":{},
       "serverInfo":{"name":"x","version":"1","icons":["junk"]}}|}
    {|"icons",
      0|};
  expect_error "icons src missing"
    {|{"protocolVersion":"2025-03-26","capabilities":{},
       "serverInfo":{"name":"x","version":"1",
                     "icons":[{"mimeType":"image/png"}]}}|}
    {|"src"|};
  expect_error "icons sizes string"
    {|{"protocolVersion":"2025-03-26","capabilities":{},
       "serverInfo":{"name":"x","version":"1",
                     "icons":[{"src":"x","sizes":"48x48"}]}}|}
    "expected array, received string";
  expect_error "instructions number"
    {|{"protocolVersion":"2025-03-26","capabilities":{},
       "serverInfo":{"name":"x","version":"1"},"instructions":5}|}
    "expected string, received number";
  expect_error "_meta string"
    {|{"protocolVersion":"2025-03-26","capabilities":{},
       "serverInfo":{"name":"x","version":"1"},"_meta":"x"}|}
    "expected record, received string";
  expect_error "result string" {|"hello"|} "Invalid result for initialize";
  expect_ok "extra field"
    {|{"protocolVersion":"2025-03-26","capabilities":{},
       "serverInfo":{"name":"x","version":"1"},"bogus":123}|};
  (* Multiple issues accumulate in schema order. *)
  (match validate {|{"protocolVersion":5,"capabilities":"x"}|} with
  | Ok () -> failwith "par192: multi-bad should fail"
  | Error message ->
      check "multi-bad prefix"
        (contains message "Invalid result for initialize: [");
      check "multi-bad three issues"
        (contains message "\"protocolVersion\""
        && contains message "\"capabilities\""
        && contains message "\"serverInfo\""));
  print_endline "test_par192 ok"
