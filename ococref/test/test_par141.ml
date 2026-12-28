(* par141: skill endpoint dual-serve vs original v2.5.1 (fresh
   HOME, project skills matrix, probes on 127.0.0.1 only).
   Originally identical: list shape/order/fields, global+project+
   singular+ext-path discovery, symlink/loose-.md/nested skills,
   name/description type errors skipped, empty name/description,
   BOM/CRLF, list/file methods, auth, unknown skill.
   Diffs fixed:
   - Empty SKILL.md listed (content ""); original skips it, while
     whitespace-only and frontmatter-only files still list.
   - Unclosed frontmatter listed as whole-content skill, and [...]
     closed frontmatter; gray-matter requires a [---] close, so
     both are skipped. [--- ] with trailing space opens/closes.
   - Undecodable skillID segment (%zz, %c3%28, alpha%2) answered
     SkillNotFoundError JSON; the router strict-decodes params, so
     it is a bare 404 like the wildcard.
   - location[directory] naming an existing file answered 404
     LocationNotFoundError for skill.list/file (and command/model
     list); activation throws, original is 500 UnknownError+ref.
     A missing directory stays 404 LocationNotFoundError.
   Known gap unchanged: cold-location skill.list activation
   timing (original first list is [], ours is full). *)

open Ocaml_opencode_lib

let check name condition =
  if not condition then failwith ("par141: " ^ name)

let contains haystack needle =
  let hl = String.length haystack and nl = String.length needle in
  let rec go i =
    i + nl <= hl && (String.sub haystack i nl = needle || go (i + 1))
  in
  nl = 0 || go 0

let parsed content =
  match
    Instructions.parse_skill_file ~directory:"/skills"
      ~filepath:"/skills/probe/SKILL.md" content
  with
  | Instructions.Parsed skill -> Some skill
  | Instructions.Skipped_markdown | Instructions.Skipped_frontmatter -> None

let () =
  (* discovery parse matrix *)
  check "empty skipped" (parsed "" = None);
  check "whitespace listed"
    (match parsed "   \n\n" with Some s -> s.content = "   \n\n" | None -> false);
  check "frontmatter only listed"
    (match parsed "---\nname: fm\ndescription: d\n---\n" with
     | Some s -> s.name = "fm" && s.content = ""
     | None -> false);
  check "unclosed skipped"
    (parsed "---\nname: u\ndescription: d\nbody\n" = None);
  check "dots do not close"
    (parsed "---\nname: dots\ndescription: d\n...\nbody\n" = None);
  check "trailing space delimiter"
    (match parsed "--- \nname: trail\ndescription: d\n--- \nTrail body.\n" with
     | Some s -> s.name = "trail" && s.content = " \nTrail body.\n"
     | None -> false);
  check "parse_markdown unclosed none"
    (Instructions.parse_markdown "---\nname: u\nbody" = None);
  (* serve harness *)
  let dir = Filename.temp_file "par141" "" in
  Sys.remove dir;
  Unix.mkdir dir 0o755;
  let state = Server_gap.make_state ~directory:dir () in
  Server_gap.seed state "skill"
    [
      Json.Object
        [
          ("id", Json.String "alpha");
          ("name", Json.String "alpha");
          ("path", Json.String (Filename.concat dir "alpha/SKILL.md"));
          ("content", Json.String "Alpha body.\n");
        ];
    ];
  let call path =
    let request =
      match
        Http_server.parse_request
          (Printf.sprintf "GET %s HTTP/1.1\r\nhost: localhost\r\n\r\n" path)
      with
      | Ok request -> request
      | Error message -> failwith message
    in
    Http_server.handle ~handler:(Server_gap.handler state) request
  in
  (* undecodable skillID: bare router 404 *)
  List.iter
    (fun id ->
      let resp =
        call ("/api/experimental/skill/" ^ id ^ "/file/SKILL.md")
      in
      check ("badpct id " ^ id) (resp.status = 404 && resp.body = ""))
    [ "%zz"; "%c3%28"; "alpha%2" ];
  let ok = call "/api/experimental/skill/%61lpha/file/SKILL.md" in
  check "encoded id serves" (ok.status = 200 && ok.body = "Alpha body.\n");
  let slash = call "/api/experimental/skill/alpha%2Fbeta/file/SKILL.md" in
  check "pct slash id not found"
    (slash.status = 404 && contains slash.body "alpha/beta");
  (* location naming a file: 500 UnknownError; missing: 404 *)
  let file_path = Filename.concat dir "opencode.json" in
  let oc = open_out file_path in
  output_string oc "{}";
  close_out oc;
  let enc = file_path in
  List.iter
    (fun path ->
      let resp = call path in
      check ("loc file 500 " ^ path)
        (resp.status = 500
        && contains resp.body "\"_tag\":\"UnknownError\""
        && contains resp.body "\"ref\":\"err_"))
    [
      "/api/skill?location[directory]=" ^ enc;
      "/api/experimental/skill/alpha/file/SKILL.md?location[directory]="
      ^ enc;
    ];
  let missing =
    call "/api/skill?location[directory]=/tmp/par141-nope-xyz"
  in
  check "loc missing 404"
    (missing.status = 404
    && contains missing.body "LocationNotFoundError");
  print_endline "par141 ok"
