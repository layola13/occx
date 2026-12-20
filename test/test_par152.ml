(* par152: skill endpoint dual-serve vs original v2.5.1 (fresh
   HOME, Basic auth, project/global/claude/agents/config skills,
   83-case route/decode/file matrix + config-path/frontmatter
   matrices, 127.0.0.1 probes only):
   - Already matched: list shape/order/fields byte-identical
     (discovery, duplicates, nested, hidden, symlink, unicode,
     block/folded/CRLF/BOM frontmatter, numeric/bool name and
     description skipped), methods, auth, location query,
     skill.file manifest-only serving, traversal/encoding,
     unknown skill/file errors.
   - Diff fixed: the skill.file SKILL.md success went through
     the compression middleware (vary Origin, Accept-Encoding,
     gzip for large bodies); the original Uint8Array response
     bypasses it (vary Origin, never compressed).
   - Diff fixed: configured [skills] paths kept [./], [../] and
     duplicate separators in skill paths; the original
     path.resolves them before scanning.
   Known gaps unchanged: cold-location skill.list activation
   timing, legacy Web bundle fidelity, Node chunked framing. *)

open Ocaml_opencode_lib

let check name condition =
  if not condition then failwith ("par152: " ^ name)

let () =
  (* configured skills paths resolve lexically *)
  let sources =
    Instructions.resolve_sources ~config_directories:[]
      ~configured:
        [
          "./custom-skills";
          "custom-skills/../custom-skills/";
          "custom-skills//";
          "~/./home-skills";
          "/abs/./x/../y";
        ]
      ~home:"/home/u" ~location:"/proj"
  in
  check "configured paths normalized and deduped"
    (List.map Instructions.source_key sources
    = [
        "directory:/proj/custom-skills";
        "directory:/home/u/home-skills";
        (* An absolute item is kept verbatim as a source; the
           scan normalizes the paths it yields (par182). *)
        "directory:/abs/./x/../y";
      ]);
  (* skill.file success bypasses compression *)
  let dir = Filename.temp_file "par152" "" in
  Sys.remove dir;
  Unix.mkdir dir 0o755;
  let big = String.make 4096 'x' in
  let state = Server_gap.make_state ~directory:dir () in
  Server_gap.seed state "skill"
    [
      Json.Object
        [
          ("id", Json.String "alpha");
          ("name", Json.String "alpha");
          ("path", Json.String (Filename.concat dir "alpha/SKILL.md"));
          ("content", Json.String big);
        ];
    ];
  let call ?(headers = "") path =
    let request =
      match
        Http_server.parse_request
          (Printf.sprintf "GET %s HTTP/1.1\r\nhost: localhost\r\n%s\r\n"
             path headers)
      with
      | Ok request -> request
      | Error message -> failwith message
    in
    Http_server.handle ~handler:(Server_gap.handler state) request
  in
  let resp =
    call ~headers:"accept-encoding: gzip\r\n"
      "/api/experimental/skill/alpha/file/SKILL.md"
  in
  check "skill file not compressed"
    (resp.status = 200 && resp.body = big
    && List.assoc_opt "content-encoding" resp.headers = None);
  check "skill file vary origin only"
    (List.assoc_opt "vary" resp.headers = Some "Origin");
  check "skill file pseudo header stripped at render"
    (let rendered = Http_server.render_response resp in
     let rec contains i =
       i + 13 <= String.length rendered
       && (String.sub rendered i 13 = "x-no-compress" || contains (i + 1))
     in
     not (contains 0));
  (* sibling files stay manifest-only 404 JSON, compressed vary *)
  let missing = call "/api/experimental/skill/alpha/file/extra.txt" in
  check "sibling file 404" (missing.status = 404);
  check "sibling file vary"
    (List.assoc_opt "vary" missing.headers
    = Some "Origin, Accept-Encoding")
