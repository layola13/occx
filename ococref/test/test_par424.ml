(* par424: transcript/markdown/tool rescan vs opencode v2.6.6
   (TS TUI routes/session/message-parts.tsx <markdown conceal>
   over the CommonMark/GFM engine OpenTUI ships, as par372
   established; original read as text only, never compiled or
   run).  Avoids par420's indented-code/list-blank ground and
   par416/412's reference-label/autolink ground; probes were
   ~170 CommonMark/GFM boundary cases (HTML block types 1-7
   interruption, ATX/setext/thematic indent and closing forms,
   fence info/close rules, list start/delimiter/bullet change,
   empty-item and ordered interruption, nested/task items,
   blockquote lazy lines, reference definitions and labels,
   GFM tables, code spans, emphasis flanking/rule-of-three,
   link/image inline+reference forms, autolinks, entities,
   escapes, hard breaks, raw HTML inline, tabs/CR/NUL) plus
   the tool rows rescanned below.

   Gaps fixed:
   - A full-reference image kept its reference label visible:
     "![alt][foo]" rendered "alt[foo]", in headings, quotes,
     lists and link labels alike, while the link full
     reference and the collapsed/shortcut image forms conceal
     theirs.  The alt is now all that shows; the par416
     whitespace-label fallback "![a][ ]" still shows "a[ ]".
   - Empty or whitespace-only link text killed a full
     reference: "[][foo]", "[ ][foo]", "![][foo]" and
     "![ ][foo]" rendered literally (the second bracket then
     concealing as a shortcut).  Only the reference label
     must hold a non-whitespace character, so these are full
     references; the collapsed "[][]" / "[ ][]" and a bare
     "[]" stay literal, their label being the empty text.

   Rescanned without a further provable gap: HTML blocks
   (types 1-7, declaration case, self-closing boundary),
   setext/ATX/thematic forms, fences, lists (start bounds,
   delimiter/bullet change, interruption rules, nesting,
   task markers), blockquotes (lazy, nested, fence/table
   inside), reference/footnote definitions verbatim, tables
   (count mismatch, alignment, escaped/code pipes, row
   padding, container nesting), emphasis/strikethrough,
   code spans, entities, escapes, autolink scheme/email/www
   forms, hard/soft breaks, and tool rows (web-search
   provider naming, generic/execute primitive summaries,
   question/todo/skill rows).  First-line indent loss is the
   original's own part.text.trim(), not a gap. *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par424: " ^ name)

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

(* --- full-reference image conceals its label --- *)
let () =
  check "image full reference"
    (md "![alt][foo]\n\n[foo]: /img" = "   alt\n   \n   [foo]: /img");
  check "image full reference nested alt"
    (md "![*a* [b] c][foo]\n\n[foo]: /i"
     = "   a [b] c\n   \n   [foo]: /i");
  check "image full reference in link label"
    (md "[![alt][foo]](/u)\n\n[foo]: /i"
     = "   alt (/u)\n   \n   [foo]: /i");
  check "image full reference in heading"
    (md "# ![alt][foo]\n\n[foo]: /i" = "   alt\n   \n   [foo]: /i");
  check "image full reference in quote"
    (md "> ![alt][foo]\n\n[foo]: /i"
     = "   \226\148\130 alt\n   \n   [foo]: /i");
  check "image collapsed reference unchanged"
    (md "![foo][]\n\n[foo]: /img" = "   foo\n   \n   [foo]: /img");
  check "image shortcut reference unchanged"
    (md "![foo]\n\n[foo]: /img" = "   foo\n   \n   [foo]: /img");
  check "image whitespace label fallback unchanged"
    (md "![a][ ]" = "   a[ ]");
  check "link full reference unchanged"
    (md "[foo][bar]\n\n[bar]: /url" = "   foo\n   \n   [bar]: /url");
  check "link whitespace label fallback unchanged"
    (md "[a][ ]" = "   a[ ]")

(* --- empty/whitespace link text, full reference --- *)
let () =
  check "empty link text full reference"
    (md "[][foo]\n\n[foo]: /u" = "   \n   \n   [foo]: /u");
  check "empty alt full reference"
    (md "![][foo]\n\n[foo]: /i" = "   \n   \n   [foo]: /i");
  check "whitespace link text full reference"
    (md "[ ][foo]\n\n[foo]: /u" = "   \n   \n   [foo]: /u");
  check "whitespace alt full reference"
    (md "![ ][foo]\n\n[foo]: /i" = "   \n   \n   [foo]: /i");
  check "empty link text in list"
    (md "- [][foo]\n\n[foo]: /u" = "   - \n   \n   [foo]: /u");
  check "empty collapsed stays literal" (md "[][]" = "   [][]");
  check "whitespace collapsed stays literal" (md "[ ][]" = "   [ ][]");
  check "bare empty brackets stay literal"
    (md "[] and ![] end" = "   [] and ![] end");
  check "empty text whitespace label stays literal"
    (md "[][ ]" = "   [][ ]");
  check "empty inline link unchanged" (md "[](/u)" = "   (/u)");
  check "empty inline image unchanged"
    (md "![](/i) end" = "   end")
