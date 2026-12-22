(* par404: transcript/markdown/tool rescan vs opencode v2.6.6
   (TS TUI routes/session/{index,message-parts,group-view}.tsx,
   util/{tool-display,collapse-tool-output,diff,locale,todo}.ts,
   ui/{link,file-path,session-link}.tsx, context/thinking.ts;
   original read as text only, markdown follows the
   CommonMark/GFM engine OpenTUI ships).

   Gap fixed:
   - urlRanges (ui/link.tsx) strips trailing sentence
     punctuation with /[),.;:!?\]]+$/: the \\] in the JS class
     is an escaped ], so a backslash is NOT in the strip set
     and a user-prompt URL ending in a backslash keeps it in
     the href (URL.canParse accepts it).  The replica copied
     the class into an OCaml string, where "\\]" is a real
     backslash plus ], so the styled link span dropped the
     trailing backslash (and kept dropping through it to any
     punctuation before it).  The strip set is now exactly
     ),.;:!?] and the backslash stays linked.

   Rescanned without further provable gap: a ~60-case markdown
   probe (emphasis nesting/intraword, code spans, hard breaks,
   entities, angle/bare autolinks, ATX/setext headings, list
   interruption and loose/tight/nested/ordered lists, task
   items, indented/fenced code, blockquote lazy continuation,
   tables incl. code-span pipes, reference/footnote
   definitions as OpenTUI shows them, thematic breaks, link
   titles, strikethrough), tool rows for every display kind,
   activity/exploration summaries, changeCounts with negative
   counts (separator follows the rendered strings, unit
   follows the sum), notice/compaction rows and diff hunks.
   Left as known gap: ui/session-link.ts session mentions in
   assistant markdown, as recorded in par384. *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par404: " ^ name)
let join = String.concat "\n"

let contains hay needle =
  let n = String.length hay and m = String.length needle in
  let rec go i = i + m <= n && (String.sub hay i m = needle || go (i + 1)) in
  m = 0 || go 0

(* --- user prompt URL links (ui/link.tsx urlRanges) --- *)
let () =
  let user ?(color = true) text =
    Tui_message.user_lines ~color ~width:80 (Message.user text) |> join
  in
  let link_sgr = "\027[4;38;2;250;178;131;" in
  (* trailing backslash stays inside the linked span *)
  let colored = user "see https://example.com/a\\ end" in
  check "user url trailing backslash linked"
    (contains colored (link_sgr ^ "48;2;")
    && contains colored "mhttps://example.com/a\\\027[0m");
  (* punctuation after the backslash strips, the backslash stays *)
  let colored = user "see https://example.com/a\\.] end" in
  check "user url backslash before stripped punctuation linked"
    (contains colored "mhttps://example.com/a\\\027[0m");
  (* the escaped ] itself still strips *)
  let colored = user "see [https://example.com/a] end" in
  check "user url trailing bracket plain"
    (contains colored "mhttps://example.com/a\027[0m"
    && not (contains colored "example.com/a]\027[0m"));
  (* trailing sentence punctuation still strips *)
  let colored = user "see https://example.com/a. end" in
  check "user url trailing period plain"
    (contains colored "mhttps://example.com/a\027[0m"
    && not (contains colored "example.com/a.\027[0m"));
  (* visible text is untouched either way *)
  check "user url visible text kept"
    (contains
       (user ~color:false "see https://example.com/a\\ end")
       "see https://example.com/a\\ end");
  (* a match URL.canParse rejects is dropped whole *)
  check "user invalid url not linked"
    (not (contains (user "see https://example.com:99999/a\\ end") link_sgr))

(* --- markdown probe: no-regression spot checks --- *)
let () =
  let md s =
    Tui_message.markdown_lines ~color:false ~width:60 s |> String.concat " / "
  in
  check "task list markers" (md "- [X] done\n- [ ] todo" = "- [x] done / - [ ] todo");
  check "ordered list interrupts only from 1"
    (md "para\n1. item" = "para / 1. item" && md "para\n2. item" = "para 2. item");
  check "blockquote lazy continuation"
    (md "> quote\nlazy" = "\226\148\130 quote lazy");
  check "intraword underscore literal" (md "a_b_c and a*b*c" = "a_b_c and abc");
  check "hard break backslash" (md "a\\\nhard break" = "a / hard break");
  check "entities" (md "&amp; &#65; &unknown;" = "& A &unknown;")

(* --- changeCounts: negative counts follow the strings --- *)
let () =
  check "change_counts additions only"
    (Tui_message.change_counts 2. (-1.) = Some "+2 line");
  check "change_counts deletions only"
    (Tui_message.change_counts (-1.) 2. = Some "-2 line");
  check "change_counts neither"
    (Tui_message.change_counts (-1.) (-1.) = Some " lines");
  check "change_counts zero" (Tui_message.change_counts 0. 0. = None)
