(* par436: transcript/markdown/tool rescan vs opencode v2.6.6
   (TS TUI routes/session/message-parts.tsx <markdown conceal>
   over the CommonMark/GFM engine OpenTUI ships, as par372
   established; original read as text only, never compiled or
   run).  Avoids par432's spanning reference definitions,
   par428's bare-label/changeCounts, par424's reference-image
   and par420's indented-code-after-closed-blocks/two-blank
   ground; probes were ~380 CommonMark/GFM boundary cases
   (emphasis/strikethrough flanking, code spans, entities and
   escapes, link/image/reference/autolink forms, inline HTML,
   headings/setext/thematic breaks, lists, blockquotes incl.
   lazy/dedent, fences, HTML block types 1-7 and paragraph
   interruption by every block kind, GFM tables, footnotes,
   container nesting) plus the tool rows in
   routes/session/index.tsx (generic/execute summaries,
   shell collapse, read/glob/grep counts, subagent label,
   patch targets, todo/question/skill rows).

   Gap fixed:
   - A paragraph-continuation line indented 4+ that looked
     like a list item, blockquote or table interrupted the
     paragraph: "para\n    - a" rendered the item on its own
     indented line, "para\n    > q" opened a quote and
     "para\n    | a |\n    |---|" opened a table (a delimiter
     row indented 4+ likewise made the line above it a
     table).  Block openers allow at most 3 spaces of indent
     and an indented code block cannot interrupt a paragraph,
     so those lines are paragraph text and join it, as the
     heading/thematic-break/reference-definition forms
     already did.  The same holds inside containers (quote
     and list item paragraphs, lazy lines) and for tab
     indents reaching column 4.  A <=3-indent opener still
     interrupts, and the 4+-indented lines after a blank
     line or a closed block are still indented code verbatim
     (par420).

   Rescanned without a further provable gap: emphasis and
   strikethrough flanking/nesting, code-span space rules,
   entities (incl. the 7-digit decimal / 6-digit hex caps)
   and escapes, inline/reference/collapsed/shortcut links
   and images (label brackets, destination/title forms,
   label case/whitespace folding), angle and bare autolinks
   (scheme/email/www forms and trailing punctuation), inline
   HTML, ATX/setext headings and thematic breaks (incl.
   "- ---" as a rule), lists (start/delimiter/task forms,
   content indent, empty items, interruption rules),
   blockquotes (lazy, nested, dedent, fence/table/heading
   inside), fences (indent strip, close forms, info
   strings), HTML blocks (types 1-7, interruption and end
   conditions), GFM tables (alignment, cell count, escaped
   and code-span pipes, containers), footnotes, hard/soft
   breaks, and the tool rows listed above. *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par436: " ^ name)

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

let mds text =
  Tui_message.text_part_lines ~color:false ~width:60
    ~mode:Tui_message.Source text
  |> List.map strip_ansi |> String.concat "\n"

(* --- 4+-indented list/quote/table lines join the paragraph --- *)
let () =
  check "indented bullet joins"
    (md "para\n    - a" = "   para - a");
  check "indented bullet deeper joins"
    (md "para\n     - a" = "   para - a");
  check "indented ordered joins"
    (md "para\n    1. a" = "   para 1. a");
  check "indented quote joins"
    (md "para\n    > q" = "   para > q");
  check "indented table joins"
    (md "para\n    | a |\n    |---|\n    | 1 |"
     = "   para | a | |---| | 1 |");
  check "indented delimiter is no table"
    (md "| a |\n    |---|\n| 1 |" = "   | a | |---| | 1 |");
  check "tab indent bullet joins"
    (md "para\n\t- a" = "   para - a");
  check "space tab indent quote joins"
    (md "para\n \t> q" = "   para > q");
  check "three spaces tab bullet joins"
    (md "para\n   \t- a" = "   para - a");
  check "joined then plain continuation"
    (md "para\n    - a\nmore" = "   para - a more");
  check "joined then blank paragraph"
    (md "para\n    - a\n\nnext" = "   para - a\n   \n   next");
  check "joined then real list item"
    (md "para\n    - a\n- b" = "   para - a\n   - b");
  check "joined then real quote"
    (md "para\n    > q\n> r"
     = "   para > q\n   \226\148\130 r");
  check "inline markup across the join"
    (md "para *emph*\n    - a *more*" = "   para emph - a more");
  check "indented task marker joins as text"
    (md "para\n    - [ ] task" = "   para - [ ] task")

(* --- inside containers --- *)
let () =
  check "quote paragraph indented bullet joins"
    (md "> para\n>     - a" = "   \226\148\130 para - a");
  check "quote paragraph lazy indented bullet joins"
    (md "> para\n    - a" = "   \226\148\130 para - a");
  check "quote paragraph indented quote joins"
    (md "> para\n>     > q" = "   \226\148\130 para > q");
  check "list paragraph indented bullet joins"
    (md "- para\n      - a" = "   - para - a");
  check "list paragraph indented quote joins"
    (md "- para\n      > q" = "   - para > q")

(* --- <=3-indent openers still interrupt, code still code --- *)
let () =
  check "three-indent bullet still a list"
    (md "para\n   - a" = "   para\n      - a");
  check "three-indent quote still a quote"
    (md "para\n   > q" = "   para\n   \226\148\130 q");
  check "base table still a table"
    (let out = md "para\n| a |\n|---|\n| 1 |" in
     String.length out > 200
     && String.sub out 0 8 = "   para\n");
  check "indented bullet after blank is code"
    (md "para\n\n    - a" = "   para\n   \n   - a");
  check "indented quote after blank is code"
    (md "para\n\n    > q" = "   para\n   \n   > q");
  check "indented bullet after heading is code"
    (md "# head\n    - a" = "   head\n   - a");
  check "nested list under item unchanged"
    (md "- para\n    - a" = "   - para\n       - a");
  check "source mode verbatim"
    (mds "para\n    - a" = "   para\n       - a")
