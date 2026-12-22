(* par396: transcript/markdown/tool rescan vs opencode v2.6.6
   (TS TUI routes/session/{index,message-parts,group-view}.tsx,
   util/{tool-display,collapse-tool-output,diff,filetype,
   path-format,todo}.ts, context/thinking.ts, ui/session-link.ts;
   original read as text only, markdown follows the
   CommonMark/GFM engine OpenTUI ships).

   Gap fixed:
   - util/filetype.ts looks the language up by Node
     path.extname(input), which is "" for a basename with no
     dot and for a dotfile whose only dot leads (".ml"), and
     ignores trailing separators ("a.ml/").  The replica fell
     back to the whole basename, so a write to "makefile" (or
     "dir/makefile") was syntax-highlighted as makefile and a
     write to ".ml" as OCaml, where upstream filetype() is
     undefined and the code block stays plain.  The "makefile"
     table entry is upstream's too: it only fires for
     "x.makefile", never for the bare name.

   Rescanned without further provable gap: a ~200-case probe
   over markdown blocks/inline (frontmatter, reference and
   footnote definitions incl. next-line titles, task items,
   tables in quotes/lists, entities at the digit limits,
   emphasis/strikethrough flanking, autolinks, link
   destinations/titles, fences, ordered-list markers up to
   nine digits, source mode), tool rows (patch counts and
   targets, diagnostics cap, read offset/limit shapes,
   glob/grep zero counts, generic expanded details and
   integer-key order, question/todo/skill/websearch shapes,
   execute calls), diff hunks (split pairing, huge starts,
   CRLF, splitAddedPatch/splitPatchHunks), path formatting
   (home abbreviation, Windows/UNC roots), reasoning summary
   titles, and number/money formatting.  Left as known gap:
   ui/session-link.ts session mentions in assistant markdown,
   as recorded in par384. *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par396: " ^ name)
let contains haystack needle =
  let rec go i =
    i + String.length needle <= String.length haystack
    && (String.sub haystack i (String.length needle) = needle || go (i + 1))
  in
  needle = "" || go 0

(* --- util/filetype.ts: path.extname lookup --- *)
let () =
  let ft input = Tui_util.filetype (Some input) in
  check "plain ext" (ft "a.ml" = Some "ocaml");
  check "nested ext" (ft "src/deep/a.ml" = Some "ocaml");
  check "dotfile only dot" (ft ".ml" = None);
  check "nested dotfile only dot" (ft "dir/.ml" = None);
  check "dotfile with ext" (ft ".a.ml" = Some "ocaml");
  check "double dot ext" (ft "..ml" = Some "ocaml");
  check "bare makefile" (ft "makefile" = None);
  check "nested bare makefile" (ft "dir/makefile" = None);
  check "suffixed makefile" (ft "x.makefile" = Some "makefile");
  check "bare dockerfile" (ft "Dockerfile" = None);
  check "suffixed dockerfile" (ft "x.dockerfile" = Some "dockerfile");
  check "gitignore" (ft ".gitignore" = None);
  check "no ext" (ft "README" = None);
  check "trailing dot" (ft "a." = None);
  check "trailing slash keeps ext" (ft "a.ml/" = Some "ocaml");
  check "trailing slashes keep ext" (ft "dir/a.ml//" = Some "ocaml");
  check "dir trailing slash" (ft "dir/" = None);
  check "case sensitive" (ft "UPPER.ML" = None);
  check "compound erb" (ft "a.html.erb" = Some "erb");
  check "js maps typescript" (ft "a.js" = Some "typescript");
  check "tsx maps typescript" (ft "a.tsx" = Some "typescript");
  check "none input" (Tui_util.filetype None = Some "none");
  check "empty input" (Tui_util.filetype (Some "") = Some "none")

(* --- write block: unknown filetype stays plain --- *)
let str k v = (k, Message.String v)

let tool name state =
  Message.Tool
    {
      id = "tool-1";
      name;
      executed = None;
      native = None;
      state;
      time_created = 0L;
      time_ran = None;
      time_completed = None;
    }

let write path content =
  tool "write"
    (Message.Completed
       {
         input = [ str "path" path; str "content" content ];
         content = [];
         metadata = None;
       })

let () =
  let render path =
    String.concat "\n"
      (Tui_message.tool_part_lines ~color:true ~width:80
         (write path "let x = 1"))
  in
  check "write a.ml keyword styled" (contains (render "a.ml") "mlet\027");
  check "write makefile plain" (contains (render "makefile") "mlet x = 1\027");
  check "write .ml plain" (contains (render ".ml") "mlet x = 1\027");
  check "write x.makefile styled"
    (contains (render "x.makefile") "mlet\027")
