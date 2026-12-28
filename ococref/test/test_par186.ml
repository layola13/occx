(* par186: config endpoints dual-serve vs original v2.5.1
   (fresh HOME, Basic auth, 127.0.0.1 probes; ~200 cases over
   GET /api/config, GET /api/config/shell, PATCH
   /api/experimental/config: field shapes, env content, shell
   env, method/query matrix, numeric strictness).
   - Already matched: root shapes, unknown/null/wrong-type
     fields, share/autoupdate enums, formatter, instructions,
     references, skills, plugin, permission, command, keybinds,
     server, logLevel, unicode/surrogates, PATCH null/array/
     dup-keys/unknown/deep/content-types, env disable-project,
     shell env variants.
   - Diffs fixed:
     * lsp entry is a union: {disabled:true} matches first and
       strips every other field (even a malformed command);
       disabled:false keeps the full server entry.
     * Legacy agent decode is strict about temperature/top_p
       (finite number), model and variant (string): a malformed
       one drops the agent, siblings stay.
     * Schema.Int leaves are safe integers: compaction
       buffer/keep.tokens, mcp timeout leaves and
       experimental.mcp_timeout beyond 2^53-1 drop the leaf or
       server instead of echoing the literal.
     * Legacy provider options timeout/headerTimeout/
       chunkTimeout are PositiveInt: float/negative/non-finite/
       unsafe drops the provider. Model options timeouts are
       not strict and stay.
     * Model cost input/output are finite numbers (1e400 drops
       the provider, legacy and native); limit leaves are
       signed safe integers (negative kept, legacy huge clamps
       to 2^53-1, non-finite drops the provider).
     * Verbatim numbers print as JS doubles: agent request
       body (options/custom/temperature/top_p), cost leaves
       and settings timeouts print 9007199254740993 as
       9007199254740992, 1e3 as 1000, 1e400 as null.
     * PATCH body is strict JSON: comments and trailing
       commas are 400 "Expected a valid JSON body" (config
       files stay JSONC).
   - Residual: cold-start 503 service_starting timing and
     legacy Web bundle fidelity (known). *)

open Ocaml_opencode_lib

let check name condition =
  if not condition then failwith ("par186: " ^ name)

let contains haystack needle =
  let hl = String.length haystack and nl = String.length needle in
  let rec go i =
    i + nl <= hl && (String.sub haystack i nl = needle || go (i + 1))
  in
  nl = 0 || go 0

let info_json text =
  match
    Config_load.parse_document ~home:"/tmp" ~dir:"/tmp" ~source:"par186"
      text
  with
  | Some info, _, _ -> Json.to_string (Config.info_to_json info)
  | None, _, _ -> failwith "par186: parse_document rejected"

let () =
  (* lsp union *)
  let json =
    info_json
      {|{"lsp":{"a":{"command":["x"],"extensions":[".go"],"disabled":true,
                     "env":{"A":"B"},"extra":1},
                "b":{"command":"x","disabled":true},
                "c":{"command":["x"],"disabled":false}}}|}
  in
  check "lsp disabled strips" (contains json {|"a":{"disabled":true}|});
  check "lsp disabled bad command" (contains json {|"b":{"disabled":true}|});
  check "lsp enabled keeps server"
    (contains json {|"c":{"command":["x"],"disabled":false}|});
  (* legacy agent strictness *)
  List.iter
    (fun (label, agent) ->
      let json =
        info_json
          (Printf.sprintf {|{"agent":{"build":%s,"plan":{"model":"c/d"}}}|}
             agent)
      in
      check ("agent drops " ^ label)
        (contains json {|"agents":{"plan"|} && not (contains json {|"build"|})))
    [
      ("temperature string", {|{"temperature":"hot"}|});
      ("top_p string", {|{"top_p":"x"}|});
      ("model number", {|{"model":5}|});
      ("variant number", {|{"variant":5}|});
      ("temperature 1e400", {|{"temperature":1e400}|});
    ];
  (* JS double printing in agent body *)
  let json =
    info_json
      {|{"agent":{"build":{"temperature":1e3,
                           "options":{"x":9007199254740993,"y":[1e400]}}}}|}
  in
  check "temperature prints double" (contains json {|"temperature":1000|});
  check "body huge prints double"
    (contains json {|"x":9007199254740992|});
  check "body non-finite null" (contains json {|"y":[null]|});
  (* compaction safe-int leaves *)
  let json =
    info_json
      {|{"model":"a/b","compaction":{"auto":true,"buffer":9007199254740993}}|}
  in
  check "compaction buffer unsafe drops leaf"
    (contains json {|"compaction":{"auto":true}|});
  let json =
    info_json {|{"compaction":{"keep":{"tokens":9007199254740993}}}|}
  in
  check "compaction keep unsafe drops" (not (contains json "compaction"));
  (* mcp timeout safe-int *)
  let json =
    info_json
      {|{"model":"a/b","mcp":{"a":{"type":"local","command":["x"],
                                   "timeout":9007199254740993}}}|}
  in
  check "mcp timeout unsafe drops server" (not (contains json {|"mcp"|}));
  let json =
    info_json {|{"model":"a/b","experimental":{"mcp_timeout":9007199254740993}}|}
  in
  check "experimental mcp_timeout unsafe drops"
    (not (contains json {|"mcp"|}));
  (* legacy provider timeout PositiveInt *)
  List.iter
    (fun (label, timeout) ->
      let json =
        info_json
          (Printf.sprintf
             {|{"provider":{"p":{"options":{"timeout":%s}},"q":{"name":"Q"}}}|}
             timeout)
      in
      check ("provider timeout drops " ^ label)
        (contains json {|"providers":{"q"|}))
    [
      ("huge", "9007199254740993"); ("float", "1.5"); ("negative", "-5");
      ("non-finite", "1e400");
    ];
  (* model options timeout is not strict *)
  let json =
    info_json
      {|{"provider":{"p":{"models":{"m":{"options":{"timeout":1.5}}}}}}|}
  in
  check "model timeout float kept" (contains json {|"timeout":1.5|});
  (* cost finite + double printing, limit clamp/negative *)
  let json =
    info_json
      {|{"provider":{"p":{"models":{"m":{"cost":{"input":1e400,"output":2}}}}}}|}
  in
  check "cost non-finite drops provider" (contains json {|"providers":{}|});
  let json =
    info_json
      {|{"providers":{"p":{"models":{"m":{"cost":[{"input":1e400,"output":2,"cache":{}}]}}}}}|}
  in
  check "native cost non-finite drops provider"
    (contains json {|"providers":{}|});
  let json =
    info_json
      {|{"provider":{"p":{"models":{"m":
          {"cost":{"input":9007199254740993,"output":2,
                   "cache_read":9007199254740993},
           "limit":{"context":9007199254740993,"output":100}}}}}}|}
  in
  check "cost prints double" (contains json {|"input":9007199254740992|});
  check "cache prints double" (contains json {|"read":9007199254740992|});
  check "limit clamps safe" (contains json {|"context":9007199254740991|});
  let json =
    info_json
      {|{"provider":{"p":{"models":{"m":{"limit":{"context":-5,"output":100}}}}}}|}
  in
  check "limit negative kept" (contains json {|"context":-5|});
  let json =
    info_json
      {|{"provider":{"p":{"models":{"m":{"limit":{"context":1e400,"output":100}}}}}}|}
  in
  check "limit non-finite drops provider" (contains json {|"providers":{}|});
  (* native settings timeout prints double *)
  let json =
    info_json {|{"providers":{"p":{"settings":{"timeout":9007199254740993}}}}|}
  in
  check "settings timeout prints double"
    (contains json {|"timeout":9007199254740992|});
  (* strict JSON body parsing *)
  check "strict trailing comma"
    (match Json.parse_strict {|{"a":1,}|} with Error _ -> true | Ok _ -> false);
  check "strict comment"
    (match Json.parse_strict {|{/*c*/"a":1}|} with
     | Error _ -> true
     | Ok _ -> false);
  check "jsonc still tolerant"
    (match Json.parse {|{/*c*/"a":1,}|} with Ok _ -> true | Error _ -> false);
  print_endline "par186 ok"
