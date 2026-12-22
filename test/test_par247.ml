(* par247: message markdown rendering vs upstream v2.6.6.
   Upstream TextPart (packages/tui/src/routes/session/
   message-parts.tsx) renders <markdown conceal tableOptions=
   {style:"grid",cellPaddingX:1,borderColor} streaming=...>;
   semantics are OpenTUI MarkdownRenderable (CommonMark/GFM).
   Fixture lines below are packages/cli-rs/parity U.4a/U.4c
   (width 60 frame, paddingLeft 3 => markdown width 57). *)
open Ocaml_opencode_lib

let check name cond =
  if not cond then failwith ("test_par247: " ^ name)

let contains h n =
  let lh = String.length h and ln = String.length n in
  let rec go i = i + ln <= lh && (String.sub h i ln = n || go (i + 1)) in
  ln = 0 || go 0

let join = String.concat "\n"
let md ?(width = 40) t = Tui_message.markdown_lines ~color:false ~width t
let mds ?(width = 40) t = join (md ~width t)

let () =
  (* --- upstream U.4a prose fixture (concealed) --- *)
  let prose =
    md ~width:57
      "# Session notes\n\n\
       The **runner** keeps *one* step per call. See [the plan](https://opencode.ai/docs) and `Session.prompt`.\n\n\
       ## Steps\n\n\
       - Read the inbox\n- Stream the reply\n  - nested detail\n- Finish\n\n\
       1. First\n2. Second\n\n### Done\n\nPlain closing line.\n"
  in
  check "fixture heading" (List.mem "Session notes" prose);
  check "fixture link label+url"
    (contains (join prose) "See the plan (https:/");
  check "fixture nested list" (List.mem "  - nested detail" prose);
  check "fixture ordered" (List.mem "1. First" prose && List.mem "2. Second" prose);
  (* U.4c rules fixture: full-width rule rows *)
  let rules =
    md ~width:57
      "Before the rules.\n\n- - -\n\nBetween them.\n\n***\n\nAfter the rules."
  in
  check "fixture hr"
    (List.mem (String.concat "" (List.init 57 (fun _ -> "─"))) rules);
  (* U.4a fences fixture: fence lines concealed, code verbatim *)
  let fences =
    mds ~width:57
      "Two fences:\n\n```ts\nconst answer: number = 42\n```\n\nAfter the code.\n"
  in
  check "fixture fence" (contains fences "const answer: number = 42"
                         && not (contains fences "```"));

  (* --- CRLF: \r is line ending, not content --- *)
  let crlf = mds "# Head\r\n\r\npara **b**\r\n- item\r" in
  check "crlf" (not (contains crlf "\r") && contains crlf "para b");

  (* --- code span: no flanking rule, space strip, exact run --- *)
  check "code span spaces" (mds "a `` code `` b ` x ` c" = "a code b x c");
  check "code span longer run"
    (contains (mds "``a ` b`` end") "a ` b");

  (* --- image alt inline markup concealed like link label --- *)
  check "image alt inline"
    (mds "![**bold** alt](https://e.x/i.png) end" = "bold alt end");
  check "image ref alt inline"
    (contains (mds "![*em* alt][i]\n\n[i]: https://e.x/i.png") "em alt");

  (* --- GFM single-tilde strikethrough --- *)
  check "strike single" (mds "a ~gone~ b ~~gone2~~" = "a gone b gone2");

  (* --- heading closing sequence only is empty --- *)
  check "heading empty" (md "# #" = [ "" ]);
  check "heading closing" (md "## foo ##" = [ "foo" ]);
  check "heading no-space hashes kept" (md "## foo##" = [ "foo##" ]);

  (* --- list markers: tab, multi-space, empty item --- *)
  check "list tab" (md "-\tfoo" = [ "- foo" ]);
  check "list empty bullet" (md "-\n- b" = [ "- "; "- b" ]);
  check "list empty ordered" (md "1.\n2. b" = [ "1. "; "2. b" ]);
  check "dash after para is setext"
    (md "para\n-" = [ "para" ]);
  (* continuation lines (indented and lazy) join the item *)
  check "list continuation"
    (md "- first line\n  continuation here\n- second"
     = [ "- first line continuation here"; "- second" ]);
  check "list lazy continuation"
    (md "- first line\nlazy continuation\n- second"
     = [ "- first line lazy continuation"; "- second" ]);
  check "list continuation wraps hanging"
    (md ~width:16 "- alpha beta\n  gamma delta"
     = [ "- alpha beta"; "  gamma delta" ]);
  check "task continuation"
    (contains (mds "- [ ] todo item\n  more detail") "- [ ] todo item more");

  (* --- blockquote: inner blocks parse, lazy line continues --- *)
  let quote = md "> # Head\n> - item\n>\n> second para" in
  check "quote heading" (List.mem "│ Head" quote);
  check "quote list" (List.mem "│ - item" quote);
  check "quote blank" (List.mem "│ " quote);
  check "quote para" (List.mem "│ second para" quote);
  check "quote lazy"
    (md "> quoted line\nlazy line\n\nafter"
     = [ "│ quoted line lazy line"; ""; "after" ]);
  check "quote fence"
    (md "> ```\n> code **x**\n> ```" = [ "│ code **x**" ]);
  check "quote nested" (contains (mds "> outer\n> > inner") "│ │ inner");
  check "quote narrow wraps"
    (List.for_all
       (fun l -> Tui.text_width l <= 20)
       (md ~width:20 "> a long quoted sentence that must wrap here"));

  (* --- fence indent: 4+ is indented code; content strips
         opening indent; closing fence takes no info string --- *)
  check "fence indent4 is code"
    (md "para\n\n    ```\n    code\n    ```"
     = [ "para"; ""; "```"; "code"; "```" ]);
  check "fence content indent strip"
    (md "  ```\n  code\n   more\n  ```" = [ "code"; " more" ]);
  check "fence close info not close"
    (contains (mds "```\ncode\n``` rust\nmore\n```") "``` rust");

  (* --- hr indent >3 is indented code, not a rule --- *)
  check "hr indent4"
    (md "para\n\n    ---" = [ "para"; ""; "---" ]);

  (* --- streaming unclosed blocks keep content, no crash --- *)
  check "unclosed fence" (md "```py\nx = 1" = [ "x = 1" ]);
  check "unclosed quote" (md "> partial **bo" = [ "│ partial **bo" ]);
  check "unclosed list" (md "- partial item" = [ "- partial item" ]);
  check "unclosed table header only"
    (contains (mds "| A | B |\n|---|---|") "┌");
  check "unclosed emphasis literal"
    (md "**bold unclosed" = [ "**bold unclosed" ]);

  (* --- narrow table stays within width --- *)
  let narrow =
    md ~width:20 "| Alpha | Beta | Gamma |\n|---|---|---|\n| one | two | three |"
  in
  check "narrow table width"
    (List.for_all (fun l -> Tui.text_width l <= 20) narrow);
  check "narrow table content" (contains (join narrow) "Alpha");

  (* --- source mode stays verbatim per line --- *)
  let src =
    Tui_message.markdown_lines ~color:false ~mode:Tui_message.Source
      ~width:40 "> # Head\n- item"
  in
  check "source quote verbatim" (contains (join src) "# Head")
