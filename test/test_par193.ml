(* par193: skill endpoint dual-serve vs original v2.5.1 (fresh
   HOME, Basic auth, probes only 127.0.0.1; ~44 list/file cases,
   50 frontmatter variants, ~35 control-character and quoted
   scalar cases, session.skill payload matrix, location matrix,
   and 13 config skills/permission variants).
   Already matched: list shape and order, discovery roots,
   duplicate-id precedence, .claude/.agents compat, configured
   entries (dir, trailing slash, single SKILL.md, empty,
   non-string, duplicate, missing, glob), skill.use permission
   deny/allow/glob filtering, skill.file manifest/segment
   matrix and builtin files, session.skill payload decode,
   location missing/file errors; cold location activation
   converges to the identical list (known timing gap).
   Diffs fixed:
   - Non-printable characters (C0 controls, DEL, C1 controls
     other than NEL) in plain scalars, plain keys, unknown-field
     and list values, and block scalar content were accepted;
     js-yaml rejects them, so the skill is skipped. Quoted
     scalars, comments, escapes, and invalid UTF-8 bytes (lossy
     U+FFFD) still parse, as in the original.
   - Quoted scalars were lenient: an unclosed quote, or junk
     after the closing quote ("a" "b", "closed" extra), was kept
     as a plain string, and a quoted value with a trailing
     comment kept its quotes. js-yaml errors on the first two
     and yields the unquoted text for the last. *)
open Ocaml_opencode_lib

let check name condition =
  if not condition then failwith ("par193: " ^ name)

let skill content =
  match
    Instructions.parse_skill_file ~directory:"/skills"
      ~filepath:"/skills/alpha/SKILL.md" content
  with
  | Instructions.Parsed skill -> Some skill
  | Instructions.Skipped_markdown | Instructions.Skipped_frontmatter ->
      None

let desc_of content =
  Option.bind (skill content) (fun skill -> skill.description)

let fm body = "---\n" ^ body ^ "\n---\nBODY\n"

let () =
  (* non-printable plain scalars reject *)
  List.iter
    (fun code ->
      let ch =
        if code < 0x80 then String.make 1 (Char.chr code)
        else "\xc2" ^ String.make 1 (Char.chr code)
      in
      check
        (Printf.sprintf "control %02x desc skipped" code)
        (skill (fm ("name: x\ndescription: a" ^ ch ^ "b")) = None))
    [ 0x01; 0x07; 0x08; 0x0b; 0x0c; 0x1b; 0x7f; 0x80; 0x96 ];
  check "nel desc ok"
    (desc_of (fm "name: x\ndescription: a\xc2\x85b") = Some "a\xc2\x85b");
  check "control plain key skipped"
    (skill (fm "na\xc2\x96me: x\ndescription: d") = None);
  check "control unknown field skipped"
    (skill (fm "name: x\ndescription: d\nunknown: \xc2\x96") = None);
  check "control list item skipped"
    (skill (fm "name: x\ndescription: d\nlist:\n  - \xc2\x96") = None);
  check "control block scalar skipped"
    (skill (fm "name: x\ndescription: |\n  block \xc2\x96 text") = None);
  check "control folded scalar skipped"
    (skill (fm "name: x\ndescription: >\n  folded \xc2\x96") = None);
  check "control quoted ok"
    (desc_of (fm "name: x\ndescription: \"quoted \xc2\x96 text\"")
     = Some "quoted \xc2\x96 text");
  check "control single quoted ok"
    (desc_of (fm "name: x\ndescription: 'single \xc2\x96 text'")
     = Some "single \xc2\x96 text");
  check "control comment ok"
    (desc_of (fm "name: x\n# comment \xc2\x96 here\ndescription: ok")
     = Some "ok");
  check "control trailing comment ok"
    (desc_of (fm "name: x\ndescription: ok # trailing \xc2\x96")
     = Some "ok");
  check "control escape ok"
    (desc_of (fm "name: x\ndescription: \"esc \\u0096 text\"")
     = Some "esc \xc2\x96 text");
  check "invalid utf8 desc ok"
    (skill (fm "name: x\ndescription: invalid \xff\xfe bytes") <> None);
  check "control body ok"
    (skill "---\nname: x\ndescription: ok\n---\nbody \xc2\x96 here\n"
     <> None);
  (* quoted scalar strictness *)
  check "unclosed double skipped"
    (skill (fm "name: x\ndescription: \"unclosed") = None);
  check "unclosed single skipped"
    (skill (fm "name: x\ndescription: 'unclosed") = None);
  check "unclosed name skipped"
    (skill (fm "name: \"x\ndescription: d") = None);
  check "double junk skipped"
    (skill (fm "name: x\ndescription: \"closed\" extra") = None);
  check "single junk skipped"
    (skill (fm "name: x\ndescription: 'closed' extra") = None);
  check "two quoted skipped"
    (skill (fm "name: x\ndescription: \"a\" \"b\"") = None);
  check "quoted trailing comment"
    (desc_of (fm "name: x\ndescription: \"desc\" # comment")
     = Some "desc");
  check "single trailing comment"
    (desc_of (fm "name: x\ndescription: 'desc' # comment")
     = Some "desc");
  check "quoted hash comment no space"
    (desc_of (fm "name: x\ndescription: \"desc\"#comment") = Some "desc");
  check "plain quotes inside ok"
    (desc_of (fm "name: x\ndescription: say \"hi\" there")
     = Some "say \"hi\" there");
  check "quoted key ok"
    (desc_of (fm "\"name\": x\ndescription: quoted key")
     = Some "quoted key");
  print_endline "test_par193 ok"
