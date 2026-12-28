(* par160: skill frontmatter/segment dual-serve vs original
   v2.5.1 (fresh HOME, Basic auth, ~230 frontmatter variants in
   four matrices + skill.file segment matrix, probes only
   127.0.0.1).
   Already matched: skill.file segment matrix (encoded slash/dot,
   traversal, bad pct/utf8/NUL, backslash, double encoding,
   methods, noauth, unknown skill/file), discovery, anchors,
   merge keys, duplicate keys, flow/block scalars (clip/strip),
   autoinvoke spellings, extra fields.
   Diffs fixed:
   - YAML 1.1 booleans: yes/no/on/off/y/n resolved as booleans,
     so such a name/description was skipped; the original
     (js-yaml core schema) keeps them strings. Timestamps became
     ISO strings; the original returns Dates, so a date
     name/description is skipped.
   - Double-quoted escapes were Scanf.unescaped with a raw
     fallback: \u/\x/\U/\a/\v/\f/\e/\0/\/ stayed literal and an
     unknown escape (\q) was accepted; now full YAML escapes,
     unknown/malformed is a parse error.
   - Unknown tags (!mytag) were stripped; the original errors.
     Verbatim tags (!<tag:yaml.org,2002:str>) split at the comma.
   - Opening delimiter: only [---] plus trailing spaces opened;
     the original accepts engine names yaml/yml/Yaml, json
     (strict JSON.parse) and js/javascript object literals, and
     an unknown engine (---foo, --- # hi, ---toml) is skipped.
     [----] is not a delimiter. The closing delimiter is any
     [---] line, its rest leading the body (---foo, ----, ---\t).
   - A lone [---] or a CR-only file ending in CR lists with empty
     content; an unclosed CR-only opener is skipped.
   - Mixed indentation (name at 0, description at 1-2) was
     accepted with the indented entry dropped; the original
     errors. Leftover frontmatter lines are now unparseable.
   - Block scalar |+ at the end of the frontmatter carried one
     extra trailing newline.
   Known gaps unchanged: cold skill.list activation timing,
   legacy Web bundle fidelity, builtin report skill content
   embeds the HOME path on both sides. *)

open Ocaml_opencode_lib

let check name condition =
  if not condition then failwith ("par160: " ^ name)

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

let content_of content =
  Option.map (fun (skill : Instructions.skill) -> skill.content) (skill content)

let () =
  (* core-schema booleans stay strings; true/false still skip *)
  List.iter
    (fun word ->
      check ("bool word " ^ word)
        (name_of ("---\nname: " ^ word ^ "\ndescription: d\n---\nB\n")
        = Some word))
    [ "yes"; "no"; "on"; "off"; "y"; "n"; "Yes"; "Off"; "YES" ];
  check "true name skipped"
    (skill "---\nname: true\ndescription: d\n---\nB\n" = None);
  (* timestamps are Dates, not strings *)
  check "date name skipped"
    (skill "---\nname: 2026-12-20\ndescription: d\n---\nB\n" = None);
  check "date description skipped"
    (skill "---\nname: x\ndescription: 2026-12-20\n---\nB\n" = None);
  (* double-quoted escapes *)
  check "dq unicode escapes"
    (name_of "---\nname: \"\\u0041\\x42\\U0001F600\"\ndescription: d\n---\nB\n"
    = Some "AB\xf0\x9f\x98\x80");
  check "dq control escapes"
    (name_of "---\nname: \"\\a\\v\\f\\e\\0\\/\"\ndescription: d\n---\nB\n"
    = Some "\007\011\012\027\000/");
  check "dq unknown escape skipped"
    (skill "---\nname: \"\\q\"\ndescription: d\n---\nB\n" = None);
  check "dq bad hex skipped"
    (skill "---\nname: \"\\u00zz\"\ndescription: d\n---\nB\n" = None);
  (* tags *)
  check "unknown tag skipped"
    (skill "---\nname: !mytag hello\ndescription: d\n---\nB\n" = None);
  check "verbatim str tag"
    (name_of
       "---\nname: !<tag:yaml.org,2002:str> 123\ndescription: d\n---\nB\n"
    = Some "123");
  check "bang tag passes"
    (name_of "---\nname: ! hello\ndescription: d\n---\nB\n" = Some "hello");
  (* opening engine names *)
  List.iter
    (fun lang ->
      check ("engine " ^ lang)
        (name_of ("---" ^ lang ^ "\nname: x\ndescription: d\n---\nB\n")
        = Some "x"))
    [ "yaml"; "yml"; "Yaml"; " yaml"; "yaml  " ];
  check "json engine"
    (name_of "---json\n{\"name\":\"x\",\"description\":\"d\"}\n---\nB\n"
    = Some "x");
  check "json engine metadata autoinvoke"
    (match
       skill
         "---json\n\
          {\"name\":\"x\",\"metadata\":{\"opencode/autoinvoke\":false}}\n\
          ---\nB\n"
     with
     | Some skill -> skill.autoinvoke = Some false
     | None -> false);
  check "json trailing comma skipped"
    (skill "---json\n{\"name\":\"x\",}\n---\nB\n" = None);
  check "json array skipped" (skill "---json\n[1,2]\n---\nB\n" = None);
  check "js engine"
    (name_of "---js\n({name:'x',description:'d'})\n---\nB\n" = Some "x");
  check "javascript engine"
    (name_of "---javascript\n({name:'x'})\n---\nB\n" = Some "x");
  List.iter
    (fun lang ->
      check ("unknown engine " ^ lang)
        (skill ("---" ^ lang ^ "\nname: x\ndescription: d\n---\nB\n") = None))
    [ "foo"; "toml"; "yamlx"; "JSON"; " # hi"; " -"; "_foo" ];
  check "four dashes not a delimiter"
    (name_of "----\nname: x\ndescription: d\n---\nB\n" = Some "alpha");
  (* closing delimiter rest leads the body *)
  check "close foo"
    (content_of "---\nname: x\ndescription: d\n---foo\nB\n"
    = Some "foo\nB\n");
  check "close four"
    (content_of "---\nname: x\ndescription: d\n----\nB\n" = Some "-\nB\n");
  check "close tab"
    (content_of "---\nname: x\ndescription: d\n---\t\nB\n" = Some "\t\nB\n");
  check "close comment"
    (content_of "---\nname: x\ndescription: d\n--- # end\nB\n"
    = Some " # end\nB\n");
  (* lone / CR-only openers *)
  check "lone dashes" (content_of "---" = Some "");
  check "lone dashes cr" (content_of "---\r" = Some "");
  check "cr only ending cr"
    (content_of "---\rname: x\rdescription: d\r---\rB\r" = Some "");
  check "cr only unclosed skipped"
    (skill "---\rname: x\r---\rB" = None);
  (* mixed indentation errors *)
  check "indent mix skipped"
    (skill "---\nname: x\n description: d\n---\nB\n" = None);
  check "indent mix 2 skipped"
    (skill "---\n  name: x\ndescription: d\n---\nB\n" = None);
  check "uniform indent ok"
    (name_of "---\n  name: x\n  description: d\n---\nB\n" = Some "x");
  (* block scalar keep at document end *)
  check "keep one blank at end"
    (desc_of "---\nname: x\ndescription: |+\n  a\n\n---\nB\n" = Some "a\n");
  check "keep two blanks at end"
    (desc_of "---\nname: x\ndescription: |+\n  a\n\n\n---\nB\n"
    = Some "a\n\n");
  check "keep blanks before key"
    (desc_of "---\ndescription: |+\n  a\n\n\nname: x\n---\nB\n"
    = Some "a\n\n\n");
  print_endline "par160 ok"
