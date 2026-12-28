(* par440: transcript/markdown/tool rescan vs opencode v2.6.6
   (TS TUI routes/session/{index,message-parts}.tsx, util/
   {tool-display,collapse-tool-output,todo,path-format}.ts;
   original read as text only, never compiled or run).
   Probes were ~270 CommonMark/GFM boundary cases (emphasis/
   strikethrough flanking, code spans, entities/escapes, link/
   image/reference/autolink forms, headings/setext/thematic
   breaks, lists/tasks, blockquotes, fences, HTML blocks and
   inline HTML, GFM tables, footnotes, containers, hard/soft
   breaks, CRLF) plus narrow-width wrapping (paragraph, list,
   quote, heading, fence, table, task, CJK/emoji/combining)
   and the tool rows (shell collapse, read/glob/grep counts,
   write/edit/patch, subagent, execute, todo/question/skill,
   generic).  No further markdown/wrap gap was provable.

   Gap fixed:
   - PatchedFiles changeCounts separator: par428 read
     <Show when={counts().additions && counts().deletions}>
     as numeric JS truthiness, so a negative count (admitted
     by finiteNumber in parseApplyPatchFiles/
     parseScriptChanges) still emitted the separating space
     even though its own span is empty: (-1, 2) rendered
     " -2 line", (2, -1) "+2  line", (-1, -1) "  lines".
     changeCounts returns additions/deletions as *strings*
     ("" unless the count is positive), so the Show tests
     string non-emptiness and the separator appears only
     when both counts are positive: "-2 line", "+2 line",
     " lines".  This also un-breaks par404, whose negative-
     count checks the par428 change had turned red.  The
     par428 expectations are corrected to match. *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par440: " ^ name)

let contains haystack needle =
  let h = String.length haystack and n = String.length needle in
  let rec go i =
    i + n <= h && (String.sub haystack i n = needle || go (i + 1))
  in
  n = 0 || go 0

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

let md ?(width = 80) text =
  Tui_message.text_part_lines ~color:false ~width text
  |> List.map strip_ansi |> String.concat "\n"

(* --- changeCounts separator is over the count strings --- *)
let () =
  let counts a d = Tui_message.change_counts a d in
  check "counts both positive" (counts 2. 1. = Some "+2 -1 lines");
  check "counts additions only" (counts 2. 0. = Some "+2 lines");
  check "counts deletions only" (counts 0. 2. = Some "-2 lines");
  check "counts negative additions" (counts (-1.) 2. = Some "-2 line");
  check "counts negative deletions" (counts 2. (-1.) = Some "+2 line");
  check "counts both negative" (counts (-1.) (-1.) = Some " lines");
  check "counts negative alone" (counts (-1.) 0. = Some " lines");
  check "counts fractional" (counts 0.5 0.5 = Some "+0.5 -0.5 line");
  check "counts zero" (counts 0. 0. = None);
  let body a d =
    Tui_message.change_counts_body ~color:false
      ~theme:Tui_theme.default a d
    |> List.map fst |> String.concat "\n"
  in
  check "body negative additions" (body (-1.) 2. = "-2 line");
  check "body negative deletions" (body 2. (-1.) = "+2 line");
  check "body both positive" (body 2. 1. = "+2 -1 lines");
  (* colored body: no white separator span for a negative count *)
  let rendered a d =
    Tui_message.change_counts_body ~color:true
      ~theme:Tui_theme.default a d
    |> List.map snd |> String.concat "\n" |> strip_ansi
  in
  check "colored negative additions" (rendered (-1.) 2. = "-2 line");
  check "colored both positive" (rendered 2. 1. = "+2 -1 lines")

(* --- tool level: patch and execute changes with negative counts --- *)
let str k v = (k, Message.String v)
let int k v = (k, Message.Int v)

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

let completed ?(metadata = None) input =
  Message.Completed { input; content = []; metadata }

let render part =
  Tui_message.tool_part_lines ~color:false ~width:80 part
  |> List.map strip_ansi |> String.concat "\n"

let () =
  let patch_file additions deletions =
    Message.Object
      [
        str "type" "update";
        str "file" "a.txt";
        str "patch" "";
        int "additions" additions;
        int "deletions" deletions;
      ]
  in
  let patch additions deletions =
    render
      (tool "apply_patch"
         (completed
            ~metadata:
              (Some
                 [
                   ( "files",
                     Message.Array [ patch_file additions deletions ] );
                 ])
            [ str "patchText" "*** Update File: a.txt" ]))
  in
  (* the counts line inside its block: border + two padding
     spaces before the count, never a third separator space *)
  let has_line text line =
    contains text ("\226\148\131  " ^ line)
    && not (contains text ("\226\148\131   " ^ line))
  in
  check "patch negative additions" (has_line (patch (-1) 2) "-2 line");
  check "patch negative deletions" (has_line (patch 2 (-1)) "+2 line");
  check "patch both positive" (contains (patch 2 1) "+2 -1 lines");
  let script_change additions deletions =
    Message.Object
      [
        str "status" "modified";
        str "file" "b.txt";
        str "patch" "";
        int "additions" additions;
        int "deletions" deletions;
      ]
  in
  let execute additions deletions =
    render
      (tool "execute"
         (completed
            ~metadata:
              (Some
                 [
                   ( "files",
                     Message.Array
                       [ script_change additions deletions ] );
                 ])
            []))
  in
  check "execute negative additions"
    (has_line (execute (-1) 2) "-2 line");
  check "execute negative deletions"
    (has_line (execute 2 (-1)) "+2 line")

(* --- markdown/wrap regression sample from the probes --- *)
let () =
  check "emphasis nesting" (md "*a **b** c*" = "   a b c");
  check "intraword underscore" (md "a_b_c" = "   a_b_c");
  check "entity surrogate" (md "&#xD800;" = "   \239\191\189");
  check "setext multiline" (md "Foo\nbar\n---" = "   Foo bar");
  check "ordered cannot interrupt"
    (md "para\n2. notlist" = "   para 2. notlist");
  check "table mismatch is paragraph"
    (md "| a |\n|---|---|\n| 1 | 2 |"
     = "   | a | |---|---| | 1 | 2 |");
  check "quote lazy" (md "> a\nb" = "   \226\148\130 a b");
  check "list wrap hanging"
    (md ~width:20 "- a long list item that wraps"
     = "   - a long list\n     item that wraps");
  check "task wrap hanging"
    (md ~width:20 "- [ ] task item that is long enough to wrap"
     = "   - [ ] task item\n         that is\n         long enough\n\
        \         to wrap")

let () = print_endline "test_par440 ok"
