(* par384: transcript/markdown/tool rescan vs opencode v2.6.6
   (TS TUI routes/session/{index,message-parts,group-view}.tsx,
   util/{tool-display,collapse-tool-output,locale}.ts,
   ui/{file-path,inline-math,session-link}.tsx; original read as
   text only, markdown follows the CommonMark/GFM engine OpenTUI
   ships with conceal following markdownMode).

   Gaps fixed (all markdown source mode, conceal=false):
   - A setext "---" underline rendered as a full-width thematic
     break and a lone "-" as an empty list item; only "===" showed
     as typed.  The underline is verbatim in source mode, also
     after a multi-line paragraph or an intervening reference
     definition, while a rule after a blank line or heading
     stays a rule.
   - Reference/footnote definitions were only verbatim in
     rendered mode: in source mode a destination/title
     continuation line and a footnote's indented continuation
     lost their indentation to paragraph rendering.
   - List block content was only collected in rendered mode: in
     source mode a loose item's second paragraph, an indented
     table/fence under an item, and a continuation line all lost
     the item indent and rendered at the transcript margin.

   Rescanned without further provable gap: tool rows for every
   display kind across streaming/running/completed/error with
   edge inputs (empty pattern/name/description, float counts,
   negative/fractional read ranges, empty answers, interrupted
   execute calls, patch targets), activity/exploration summary
   labels, notice/compaction/footer rows, diff hunks, and a
   ~90-case markdown probe (reference labels, task items,
   tables, entities, raw HTML, autolinks, source mode).
   Left as known gap: ui/session-link.ts session mentions in
   assistant markdown (ses_<26> rendered as @label, click to
   navigate) are not implemented; the span model is row-keyed
   with no cell range and labels need session-store access in
   the render path. *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par384: " ^ name)

let md ?(width = 40) text =
  Tui_message.markdown_lines ~color:false ~width text

let src ?(width = 40) text =
  Tui_message.markdown_lines ~color:false ~width
    ~mode:Tui_message.Source text

let rule width = String.concat "" (List.init width (fun _ -> "─"))

(* --- source-mode setext underline verbatim --- *)
let () =
  check "setext dashes source" (src "Sub\n---" = [ "Sub"; "---" ]);
  check "setext lone dash source" (src "Sub\n-" = [ "Sub"; "-" ]);
  check "setext equals source" (src "Title\n===" = [ "Title"; "===" ]);
  check "setext multi-line para source"
    (src "foo\nbar\n---" = [ "foo"; "bar"; "---" ]);
  check "setext ref between source"
    (src "Foo\n[bar]: /url\n---" = [ "Foo"; "[bar]: /url"; "---" ]);
  check "setext indented underline source"
    (src "Sub\n  ---" = [ "Sub"; "  ---" ]);
  check "setext rendered unchanged" (md "Sub\n---" = [ "Sub" ]);
  check "rule after blank stays rule source"
    (src "para\n\n---" = [ "para"; ""; rule 40 ]);
  check "rule after heading stays rule source"
    (src "# Head\n---" = [ "# Head"; rule 40 ]);
  check "rule after list stays rule source"
    (src "- item\n\n---" = [ "- item"; ""; rule 40 ])

(* --- source-mode reference/footnote definitions verbatim --- *)
let () =
  check "ref title continuation indent source"
    (src "[foo]: /url\n  \"title\"\n\n[foo]"
     = [ "[foo]: /url"; "  \"title\""; ""; "[foo]" ]);
  check "ref destination continuation indent source"
    (src "[foo]:\n  /url\n\n[foo]"
     = [ "[foo]:"; "  /url"; ""; "[foo]" ]);
  check "footnote continuation indent source"
    (src "text[^1]\n\n[^1]: note\n    more note"
     = [ "text[^1]"; ""; "[^1]: note"; "    more note" ]);
  check "footnote continuation indent rendered unchanged"
    (md "text[^1]\n\n[^1]: note\n    more note"
     = [ "text^1"; ""; "[^1]: note"; "    more note" ])

(* --- source-mode list block content keeps item indent --- *)
let () =
  check "list second paragraph indent source"
    (src "- a\n\n  second para\n- b"
     = [ "- a"; ""; "  second para"; "- b" ]);
  check "ordered second paragraph indent source"
    (src "1. a\n\n   second para\n2. b"
     = [ "1. a"; ""; "   second para"; "2. b" ]);
  check "list continuation indent source"
    (src "- a long\n  continuation line\n- b"
     = [ "- a long"; "  continuation line"; "- b" ]);
  check "list fence indent source"
    (src "- ```\n  code\n  ```\n- b"
     = [ "- ```"; "  code"; "  ```"; "- b" ]);
  check "list table indent source"
    (src "- a\n\n  | x |\n  | - |\n  | 1 |"
     = [
         "- a";
         "";
         "  ┌" ^ String.concat "" (List.init 36 (fun _ -> "─")) ^ "┐";
         "  │ x" ^ String.make 34 ' ' ^ "│";
         "  ├" ^ String.concat "" (List.init 36 (fun _ -> "─")) ^ "┤";
         "  │ 1" ^ String.make 34 ' ' ^ "│";
         "  └" ^ String.concat "" (List.init 36 (fun _ -> "─")) ^ "┘";
       ]);
  check "list setext underline indent source"
    (src "- Sub\n  ---\n- b" = [ "- Sub"; "  ---"; "- b" ]);
  check "list nested unchanged source"
    (src "- a\n  - b\n  - c\n- d" = [ "- a"; "  - b"; "  - c"; "- d" ]);
  check "list loose unchanged source"
    (src "- a\n\n- b" = [ "- a"; ""; "- b" ]);
  check "list task unchanged source"
    (src "- [ ] todo **b**\n- [x] done"
     = [ "- [ ] todo **b**"; "- [x] done" ]);
  check "list second paragraph rendered unchanged"
    (md "- a\n\n  second para\n- b"
     = [ "- a"; ""; "  second para"; "- b" ])

let () = print_endline "test_par384 ok"
