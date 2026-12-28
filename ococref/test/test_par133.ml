(* par133: skill endpoint dual-serve vs original v2.5.1 (fresh HOME,
   project skills probe-skill/second + builtin). Diffs fixed in
   skill.file:
   - Sibling files on disk (scripts/run.py, ref/notes.txt, data.json,
     img.png) were served from the skill directory; Skill.read only
     serves the manifest plus files registered by whoever added the
     skill, and directory skills register none (original: 404
     FileNotFoundError with the decoded path).
   - SKILL.md went through fs serveFile (text/markdown, ETag,
     range 206, If-None-Match 304, content-disposition); the
     Uint8Array success is plain application/octet-stream.
   - Path handling: WHATWG URL normalization (dot segments incl.
     %2e spellings, backslash separators) before slicing the route
     prefix, strict decodeURIComponent (bad % is a bare router 404),
     and SkillDiscovery.isSafeRelativePath validation where a parse
     failure reports the raw encoded remainder while a read failure
     reports the decoded path.
   Known gaps unchanged: cold-location skill.list activation timing,
   legacy /skill Web bundle, plugin/MCP-registered skill files. *)

open Ocaml_opencode_lib

let check name condition =
  if not condition then failwith ("par133: " ^ name)

let contains haystack needle =
  let hl = String.length haystack and nl = String.length needle in
  let rec go i =
    i + nl <= hl && (String.sub haystack i nl = needle || go (i + 1))
  in
  nl = 0 || go 0

let () =
  let dir = Filename.temp_file "par133" "" in
  Sys.remove dir;
  Unix.mkdir dir 0o755;
  let state = Server_gap.make_state ~directory:dir () in
  Server_gap.seed state "skill"
    [
      Json.Object
        [
          ("id", Json.String "probe-skill");
          ("name", Json.String "probe-skill");
          ("description", Json.String "Probe skill desc");
          ( "path",
            Json.String
              (Filename.concat dir ".opencode/skills/probe-skill/SKILL.md")
          );
          ("content", Json.String "# Probe\nBody line.\n");
        ];
      Json.Object
        [
          ("id", Json.String "opencode");
          ("name", Json.String "OpenCode");
          ("path", Json.String "skill://opencode/SKILL.md");
          ("content", Json.String "# OpenCode body");
        ];
    ];
  let call ?(headers = []) path =
    let extra =
      List.map (fun (k, v) -> k ^ ": " ^ v ^ "\r\n") headers
      |> String.concat ""
    in
    let request =
      match
        Http_server.parse_request
          (Printf.sprintf "GET %s HTTP/1.1\r\nhost: localhost\r\n%s\r\n"
             path extra)
      with
      | Ok request -> request
      | Error message -> failwith message
    in
    Http_server.handle ~handler:(Server_gap.handler state) request
  in
  let file path = call ("/api/experimental/skill/probe-skill/file/" ^ path) in
  (* manifest: plain octet-stream, no validators *)
  let md = file "SKILL.md" in
  check "md status" (md.status = 200);
  check "md body" (md.body = "# Probe\nBody line.\n");
  check "md content-type"
    (List.assoc_opt "content-type" md.headers
     = Some "application/octet-stream");
  check "md no etag" (List.assoc_opt "etag" md.headers = None);
  check "md no disposition"
    (List.assoc_opt "content-disposition" md.headers = None);
  let ranged =
    call ~headers:[ ("range", "bytes=0-4") ]
      "/api/experimental/skill/probe-skill/file/SKILL.md"
  in
  check "range ignored" (ranged.status = 200 && ranged.body = md.body);
  let inm =
    call ~headers:[ ("if-none-match", "*") ]
      "/api/experimental/skill/probe-skill/file/SKILL.md"
  in
  check "if-none-match ignored" (inm.status = 200 && inm.body = md.body);
  (* sibling files are not registered: 404 decoded path *)
  List.iter
    (fun path ->
      let resp = file path in
      check ("sibling 404 " ^ path) (resp.status = 404);
      check
        ("sibling tag " ^ path)
        (contains resp.body "\"_tag\":\"FileNotFoundError\"");
      check
        ("sibling path " ^ path)
        (contains resp.body ("\"path\":\"" ^ path ^ "\"")))
    [ "scripts/run.py"; "ref/notes.txt"; "data.json"; "img.png"; "nope.txt" ];
  (* URL normalization: dot segments resolve before slicing *)
  let trav = file "../second/SKILL.md" in
  check "trav normalized" (trav.status = 200 && trav.body = md.body);
  let trav_enc = file "%2e%2e/second/SKILL.md" in
  check "trav enc normalized" (trav_enc.status = 200);
  let dot = file "./SKILL.md" in
  check "dot normalized" (dot.status = 200 && dot.body = md.body);
  let backslash = file "scripts\\run.py" in
  check "backslash separator"
    (backslash.status = 404
    && contains backslash.body "\"path\":\"scripts/run.py\"");
  (* parse failure reports the raw encoded remainder *)
  List.iter
    (fun (path, raw) ->
      let resp = file path in
      check ("parse 404 " ^ path) (resp.status = 404);
      check
        ("parse raw path " ^ path)
        (contains resp.body ("\"path\":\"" ^ raw ^ "\"")))
    [
      ("scripts%5Crun.py", "scripts%5Crun.py");
      ("SKILL.md%3Fx", "SKILL.md%3Fx");
      ("SKILL.md%23x", "SKILL.md%23x");
      ("SKILL.md%00", "SKILL.md%00");
      ("http%3A%2F%2F127.0.0.1/x", "http%3A%2F%2F127.0.0.1/x");
      ("SKILL.md/", "SKILL.md/");
      ("/SKILL.md", "/SKILL.md");
      ("", "");
    ];
  (* undecodable wildcard: bare router 404 *)
  let bad = file "%zz" in
  check "bad encoding bare 404" (bad.status = 404 && bad.body = "");
  (* encoded manifest spelling decodes and serves *)
  let enc = file "%53KILL.md" in
  check "encoded md" (enc.status = 200 && enc.body = md.body);
  (* unknown skill / builtin manifest *)
  let unknown = call "/api/experimental/skill/nope/file/SKILL.md" in
  check "unknown skill"
    (unknown.status = 404 && contains unknown.body "SkillNotFoundError");
  let builtin = call "/api/experimental/skill/opencode/file/SKILL.md" in
  check "builtin md" (builtin.status = 200 && builtin.body = "# OpenCode body");
  let builtin_extra = call "/api/experimental/skill/opencode/file/api.md" in
  check "builtin extra 404" (builtin_extra.status = 404);
  print_endline "par133 ok"
