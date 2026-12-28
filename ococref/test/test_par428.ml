(* par428: transcript/markdown/tool rescan vs opencode v2.6.6
   (TS TUI routes/session/message-parts.tsx <markdown conceal>
   over the CommonMark/GFM engine OpenTUI ships, as par372
   established, and routes/session/index.tsx changeCounts;
   original read as text only, never compiled or run).
   Avoids par424's reference-image/empty-text ground and
   par420's indented-code/list-blank ground; probes were
   ~330 CommonMark/GFM boundary cases (link destination/title
   forms, emphasis rule-of-three, code spans, entities,
   escapes, autolink trailing punctuation and domains,
   headings/setext/thematic forms, lists/tasks, blockquotes
   lazy and nested, tables, footnotes, reference definitions
   valid and invalid, HTML inline/blocks, fences in
   containers, tabs/CR, source mode) plus the tool rows
   rescanned below.

   Gaps fixed:
   - A bare "[label]:" with no destination on the next line
     rendered verbatim as a definition: "[a]:", "[a]:\n\npara"
     and "[a]:\njunk junk" kept their brackets (and split the
     paragraph), while a line that only looks like a
     definition ("[a]: /u junk") already fell back to
     paragraph text.  A link reference definition needs its
     destination, on the same line or the next; without one
     the line is paragraph text, the shortcut conceals, and
     it joins the following paragraph line (and a lazy
     continuation after a quote paragraph).  A destination on
     the next line still completes the definition verbatim,
     title line included, and a footnote "[^a]:" is
     unchanged.
   - changeCounts' separating space: corrected in par440.
     counts().additions/deletions are the count *strings*
     ("" unless positive), so the Show truthiness test is
     string non-emptiness and the separator needs both
     counts positive: (-1, 2) shows "-2 line", (2, -1)
     "+2 line", (-1, -1) " lines".  The original par428
     reading (numeric truthiness, extra space) was wrong
     and turned par404 red.

   Rescanned without a further provable gap: link/image
   inline and reference forms (adjacency of "](" and "][",
   titles in all three forms, angle destinations holding
   spaces), emphasis/strikethrough nesting and flanking,
   code spans, entities and escapes, autolinks (www, scheme,
   email, trailing punctuation), headings, lists (start
   bounds, ordered interruption, tasks), blockquotes,
   tables (alignment, count mismatch, container nesting),
   fences (indent strip, container forms), HTML blocks and
   inline HTML, source mode, and tool rows (glob/read/grep/
   webfetch/websearch/question/todo/skill summaries,
   collapse-tool-output budgets). *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par428: " ^ name)

let strip_ansi s =
  let buf = Buffer.create (String.length s) in
  let n = String.length s in
  let rec go i =
    if i < n then
      if s.[i] = '\027' then (
        let rec stop j =
          if j >= n then n
          else if s.[j] >= '@' && s.[j] <= '~' then j + 1
          else stop (j + 1)
        in
        go (stop (i + 2)))
      else (
        Buffer.add_char buf s.[i];
        go (i + 1))
  in
  go 0;
  Buffer.contents buf

let md ?(width = 60) text =
  Tui_message.text_part_lines ~color:false ~width text
  |> List.map strip_ansi |> String.concat "\n"

(* --- bare "[label]:" without a destination is paragraph --- *)
let () =
  check "bare label colon alone" (md "[a]:" = "   a:");
  check "bare label colon trailing spaces"
    (md "[a]:   \n\npara" = "   a:\n   \n   para");
  check "bare label colon before blank"
    (md "[a]:\n\npara" = "   a:\n   \n   para");
  check "bare label colon junk destination line joins"
    (md "[a]:\njunk junk\n\n[x][a]" = "   a: junk junk\n   \n   x");
  check "bare label colon junk title line joins"
    (md "[a]:\n/u \"t\" junk\n\n[x][a]"
     = "   a: /u \"t\" junk\n   \n   x");
  check "bare label colon destination word next line is definition"
    (md "para\n[a]:\nmore" = "   para\n   [a]:\n   more");
  check "bare label colon before list"
    (md "[a]:\n- item" = "   a:\n   - item");
  check "bare label colon before heading"
    (md "[a]:\n# head" = "   a:\n   head");
  check "bare label colon in quote before blank"
    (md "> [a]:\n>\n> more"
     = "   \226\148\130 a:\n   \226\148\130 \n   \226\148\130 more");
  check "bare label colon lazy after quote para"
    (md "> para\n[a]:" = "   \226\148\130 para a:");
  (* destination on the next line still completes it *)
  check "destination next line verbatim"
    (md "[a]:\n/u\n\n[x][a]" = "   [a]:\n   /u\n   \n   x");
  check "destination and title next line verbatim"
    (md "[a]:\n/u \"t\"\n\n[x][a]" = "   [a]:\n   /u \"t\"\n   \n   x");
  check "title third line verbatim"
    (md "[a]:\n/u\n\"t\"\n\n[x][a]"
     = "   [a]:\n   /u\n   \"t\"\n   \n   x");
  check "same line definition unchanged"
    (md "[a]: /u \"t\"\n\n[x][a]" = "   [a]: /u \"t\"\n   \n   x");
  check "angle destination with spaces unchanged"
    (md "[a]: < /u >\n\n[x][a]" = "   [a]: < /u >\n   \n   x");
  check "junk after destination unchanged"
    (md "[a]: /u junk\n\n[x][a]" = "   a: /u junk\n   \n   x");
  check "footnote bare unchanged" (md "[^a]:" = "   [^a]:");
  check "footnote definition unchanged"
    (md "[^a]: note\n\nx[^a]" = "   [^a]: note\n   \n   x^a")

(* --- changeCounts separating space is JS truthiness --- *)
let () =
  let counts a d = Tui_message.change_counts a d in
  check "counts both zero" (counts 0. 0. = None);
  check "counts additions only" (counts 2. 0. = Some "+2 lines");
  check "counts deletions only" (counts 0. 2. = Some "-2 lines");
  check "counts singular" (counts 1. 0. = Some "+1 line");
  check "counts both positive" (counts 2. 1. = Some "+2 -1 lines");
  check "counts negative additions no separator"
    (counts (-1.) 2. = Some "-2 line");
  check "counts negative deletions no separator"
    (counts 2. (-1.) = Some "+2 line");
  check "counts both negative no separator"
    (counts (-1.) (-1.) = Some " lines");
  check "counts negative alone" (counts (-1.) 0. = Some " lines");
  check "counts negative deletions alone"
    (counts 0. (-1.) = Some " lines");
  check "counts fractional" (counts 0.5 0.5 = Some "+0.5 -0.5 line");
  (* the rendered body carries the same visible text *)
  let body a d =
    Tui_message.change_counts_body ~color:false
      ~theme:Tui_theme.default a d
    |> List.map fst |> String.concat "\n"
  in
  check "counts body negative additions" (body (-1.) 2. = "-2 line");
  check "counts body negative deletions" (body 2. (-1.) = "+2 line");
  check "counts body both positive" (body 2. 1. = "+2 -1 lines")
