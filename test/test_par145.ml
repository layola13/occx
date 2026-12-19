(* par145: config endpoints dual-serve vs original v2.5.1
   (GET /api/config, GET /api/config/shell, PATCH
   /api/experimental/config; ~190 probe cases). Routes, methods,
   location query, rich/odd config encoding, shell list and patch
   acceptance already matched. Diffs fixed, all in the JSONC edit
   layer behind Config.update:
   - inserting/deleting a property formats a range around the edit
     like jsonc-parser modify with tabSize 2: same-line containers
     expand, existing line breaks/blank lines/comments survive,
     indents normalize to a multiple of 2 (tabs count 2), ancestor
     closings move to their own lines, trailing whitespace trims
     to its newlines, BOM drops. Replacing a value does not format.
   - trailing comments stay after an inserted property; a comment
     line above a deleted property goes with it.
   - empty/comment-only config: set creates the object (comments
     move after it), delete throws. Non-object root or intermediate
     throws (500 UnknownError + ref) instead of being replaced.
   - malformed object ({bad, missing closing brace) is patched
     tolerantly like the original.
   Residual: legacy /config Web bundle fidelity (known gap);
   deeply malformed documents ({"a":}) insert placement differs. *)

open Ocaml_opencode_lib

let check name condition =
  if not condition then failwith ("par145: " ^ name)

let modify text path value =
  match Jsonc_edit.modify text path value with
  | Some updated -> updated
  | None -> failwith "par145: modify rejected"

let remove text path =
  match Jsonc_edit.remove text path with
  | Some updated -> updated
  | None -> failwith "par145: remove rejected"

let () =
  check "insert formats compact"
    (modify {|{"model":"a/b"}|} [ "shell" ] (Json.String "/bin/zsh")
     = "{\n  \"model\": \"a/b\",\n  \"shell\": \"/bin/zsh\"\n}");
  check "insert keeps 4-space indent"
    (modify "{\n    \"model\": \"a/b\"\n}\n" [ "shell" ]
       (Json.String "/bin/zsh")
     = "{\n    \"model\": \"a/b\",\n    \"shell\": \"/bin/zsh\"\n}\n");
  check "insert keeps comment and trailing comma"
    (modify "// hi\n{\n  // c\n  \"model\": \"a/b\",\n}\n" [ "shell" ]
       (Json.String "/bin/zsh")
     = "// hi\n{\n  // c\n  \"model\": \"a/b\",\n  \"shell\": \"/bin/zsh\",\n}\n");
  check "insert nested expands ancestors"
    (modify {|{"agents":{"build":{"temperature":0.5}}}|}
       [ "agents"; "build"; "model" ] (Json.String "x/y")
     = "{\n  \"agents\": {\n    \"build\": {\n      \"temperature\": 0.5,\n      \"model\": \"x/y\"\n    }\n  }\n}");
  check "insert before trailing comment"
    (modify "{\n  \"a\":1 // ca\n}\n" [ "shell" ] (Json.String "/bin/zsh")
     = "{\n  \"a\": 1,\n  \"shell\": \"/bin/zsh\" // ca\n}\n");
  check "replace does not format"
    (modify {|{"shell":"/bin/bash","model":"a/b"}|} [ "shell" ]
       (Json.String "/bin/zsh")
     = {|{"shell":"/bin/zsh","model":"a/b"}|});
  check "delete formats previous, leaves next"
    (remove "{\n  \"a\":1,\n  \"shell\":\"/bin/bash\",\n  \"b\":2\n}\n"
       [ "shell" ]
     = "{\n  \"a\": 1,\n  \"b\":2\n}\n");
  check "delete takes preceding comment"
    (remove
       "{\n  // about shell\n  \"shell\": \"/bin/bash\",\n  \"model\": \"a/b\"\n}\n"
       [ "shell" ]
     = "{\n  \"model\": \"a/b\"\n}\n");
  check "delete only nested prunes to empty object lines"
    (remove {|{"agents":{"build":{"model":"x/y"}}}|}
       [ "agents"; "build"; "model" ]
     = "{\n  \"agents\": {\n    \"build\": {}\n  }\n}");
  check "empty document creates object"
    (modify "" [ "shell" ] (Json.String "/bin/zsh")
     = "{\n  \"shell\": \"/bin/zsh\"\n}\n");
  check "comment-only document keeps comment after"
    (modify "// hi\n" [ "shell" ] (Json.String "/bin/zsh")
     = "{\n  \"shell\": \"/bin/zsh\"\n} // hi\n");
  check "non-object root rejected"
    (Jsonc_edit.modify "[]" [ "shell" ] (Json.String "/bin/zsh") = None);
  check "non-object intermediate rejected"
    (Jsonc_edit.modify {|{"agents":"x"}|}
       [ "agents"; "build"; "model" ] (Json.String "x/y")
     = None);
  check "delete from empty rejected" (Jsonc_edit.remove "" [ "shell" ] = None);
  check "malformed object inserts after brace"
    (modify "{bad" [ "shell" ] (Json.String "/bin/zsh")
     = "{\n  \"shell\": \"/bin/zsh\"bad");
  check "missing closing brace tolerated"
    (modify {|{"a":1|} [ "shell" ] (Json.String "/bin/zsh")
     = "{\n  \"a\": 1,\n  \"shell\": \"/bin/zsh\"");
  check "bom dropped"
    (modify "\xef\xbb\xbf{\"model\":\"a/b\"}" [ "shell" ]
       (Json.String "/bin/zsh")
     = "{\n  \"model\": \"a/b\",\n  \"shell\": \"/bin/zsh\"\n}")
