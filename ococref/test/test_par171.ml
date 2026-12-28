(* par171: skill frontmatter/segment dual-serve vs original
   v2.5.1 (fresh HOME, Basic auth, ~300 frontmatter variants in
   five matrices + skill.file segment matrix, probes only
   127.0.0.1).
   Already matched: skill.file segment matrix, autoinvoke/disable
   spellings, block scalars, anchors/merge, engines' basics.
   Diffs fixed:
   - Plain scalars starting with a reserved indicator (@, `, %),
     a flow indicator (, ] }), or # were accepted as strings;
     js-yaml errors (or, for #, the value is null). A lone - or ?
     is not a plain scalar either. Reserved-indicator keys too.
   - 0o17 resolved as an octal number; js-yaml core schema keeps
     it a string (0x/0b/leading-0 octal still resolve).
   - !!binary passed the base64 text through; the original
     returns a Buffer, so such a name/description is skipped.
     !!timestamp on a non-timestamp and !!seq/!!map on a scalar
     are errors. !!str keeps the raw scalar text (!!str ~ is
     "~", a bare !!str is "").
   - An unknown verbatim tag containing a colon (!<a:b> x)
     recovers as the literal text (sanitize fallback); without a
     colon it is a parse error. Known verbatim tags
     (!<tag:yaml.org,2002:int>) apply their semantics.
   - Invalid block scalar headers (|foo, |10, |-x, |#c, "| x")
     were plain strings; they are parse errors. Chomping no
     longer reads -/+ from the header comment.
   - A BOM-only SKILL.md listed with empty content; it is empty
     once the BOM is stripped, so it is skipped.
   - A flow-map frontmatter ({name: x, description: d}) was
     unparseable; it is the whole frontmatter node.
   - js engine: template literals (including ${} over string /
     number / arithmetic), undefined fields drop, comments,
     simple getters, and function/arrow/regex/new/Symbol/class
     values are non-strings. A // comment or a newline inside a
     leading block comment before the object returns undefined
     in the original (return + ASI), so the skill is skipped;
     leading blank lines are trimmed and fine.
   Known gaps unchanged: cold skill.list activation timing
   (a fresh location lists [] in the original), legacy Web
   bundle fidelity, builtin report skill content embeds the
   HOME path on both sides. *)

open Ocaml_opencode_lib

let check name condition =
  if not condition then failwith ("par171: " ^ name)

let skill content =
  match
    Instructions.parse_skill_file ~directory:"/skills"
      ~filepath:"/skills/alpha/SKILL.md" content
  with
  | Instructions.Parsed skill -> Some skill
  | Instructions.Skipped_markdown | Instructions.Skipped_frontmatter -> None

let name_of content =
  Option.map (fun (skill : Instructions.skill) -> skill.name) (skill content)

let desc_of content =
  Option.bind (skill content) (fun skill -> skill.description)

let fm body = "---\n" ^ body ^ "\n---\nBODY\n"

let () =
  (* reserved / flow indicator plain scalars *)
  List.iter
    (fun value ->
      check ("invalid plain " ^ value)
        (skill (fm ("name: " ^ value ^ "\ndescription: d")) = None))
    [ "@foo"; "`foo"; "%YAML"; "@"; "`"; "%"; ","; "]"; "}"; "-"; "?" ];
  check "hash value is null"
    (skill (fm "name: #x\ndescription: d") = None);
  check "at inside plain ok"
    (name_of (fm "name: a@b\ndescription: d") = Some "a@b");
  check "reserved key skipped"
    (skill (fm "@key: v\nname: x\ndescription: d") = None);
  check "desc at skipped"
    (skill (fm "name: x\ndescription: @foo") = None);
  (* 0o is a string *)
  check "0o17 string" (name_of (fm "name: 0o17\ndescription: d") = Some "0o17");
  check "0x10 number skipped" (skill (fm "name: 0x10\ndescription: d") = None);
  (* tags *)
  check "binary skipped"
    (skill (fm "name: !!binary aGk=\ndescription: d") = None);
  check "timestamp non-date skipped"
    (skill (fm "name: !!timestamp x\ndescription: d") = None);
  check "seq scalar skipped" (skill (fm "name: !!seq x\ndescription: d") = None);
  check "str tilde" (name_of (fm "name: !!str ~\ndescription: d") = Some "~");
  check "str bare" (name_of (fm "name: !!str\ndescription: d") = Some "");
  check "verbatim colon literal"
    (name_of (fm "name: !<a:b> x\ndescription: d") = Some "!<a:b> x");
  check "verbatim no colon skipped"
    (skill (fm "name: !<foo> x\ndescription: d") = None);
  check "verbatim int skipped"
    (skill (fm "name: !<tag:yaml.org,2002:int> 5\ndescription: d") = None);
  check "verbatim str"
    (name_of (fm "name: !<tag:yaml.org,2002:str> 123\ndescription: d")
    = Some "123");
  (* block scalar headers *)
  List.iter
    (fun header ->
      check ("bad block header " ^ header)
        (skill (fm ("name: x\ndescription: " ^ header ^ "\n  text")) = None))
    [ "|foo"; ">foo"; "|10"; "|-x"; "|+-"; "|1x"; "| x"; "|#c"; "|0" ];
  check "block header comment chomp"
    (desc_of (fm "name: x\ndescription: | # a-b\n  text") = Some "text\n");
  check "block indent9 ok"
    (skill (fm "name: x\ndescription: |9\n         text") <> None);
  (* BOM only *)
  check "bom only skipped" (skill "\xef\xbb\xbf" = None);
  check "bom content ok"
    (name_of ("\xef\xbb\xbf" ^ fm "name: x\ndescription: d") = Some "x");
  (* flow-map frontmatter *)
  check "flow map frontmatter"
    (name_of (fm "{name: x, description: d}") = Some "x");
  check "flow map multiline"
    (name_of (fm "{name: x,\n description: d}") = Some "x");
  check "flow map comment"
    (name_of (fm "{name: x} # comment") = Some "x");
  (* js engine *)
  let js body = "---js\n" ^ body ^ "\n---\nBODY\n" in
  check "js template" (desc_of (js "{name: 'x', description: `tpl`}") = Some "tpl");
  check "js template expr"
    (name_of (js "{name: `a${1+1}b`, description: 'd'}") = Some "a2b");
  check "js template expr string"
    (name_of (js "{name: `a${'b'}c`, description: 'd'}") = Some "abc");
  check "js template escape"
    (name_of (js "{name: `a\\`b`, description: 'd'}") = Some "a`b");
  check "js undefined name defaults"
    (name_of (js "{name: undefined, description: 'd'}") = Some "alpha");
  check "js undefined desc absent"
    (desc_of (js "{name: 'x', description: undefined}") = None);
  check "js function desc skipped"
    (skill (js "{name: 'x', description: () => 'd'}") = None);
  check "js regex name skipped"
    (skill (js "{name: /regex/, description: 'd'}") = None);
  check "js new name skipped"
    (skill (js "{name: new Date(), description: 'd'}") = None);
  check "js symbol name skipped"
    (skill (js "{name: Symbol('s'), description: 'd'}") = None);
  check "js bigint name skipped" (skill (js "{name: 10n, description: 'd'}") = None);
  check "js getter"
    (name_of (js "{get name() { return 'x' }, description: 'd'}") = Some "x");
  check "js block comment inside"
    (name_of (js "{name: 'x' /* c */, description: 'd'}") = Some "x");
  check "js line comment before skipped"
    (skill (js "// hi\n{name: 'x', description: 'd'}") = None);
  check "js blank first line ok"
    (name_of ("---js\n\n{name: 'x', description: 'd'}\n---\nBODY\n")
    = Some "x");
  check "js block comment newline before skipped"
    (skill (js "/* a\nb */ {name: 'x', description: 'd'}") = None);
  print_endline "par171 ok"
