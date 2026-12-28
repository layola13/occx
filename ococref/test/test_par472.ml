(* par472: transcript/markdown/tool rescan vs opencode v2.6.6
   (TS TUI routes/session/{index,message-parts,group-view,rows,
   find,activity-summary}.tsx/ts, util/{tool-display,
   collapse-tool-output,locale,todo,path-format,filetype}.ts,
   ui/link.tsx, context/thinking.ts; original read as text
   only, never compiled or run).

   Gap fixed: the whitespace collapse in generic/execute tool
   summaries runs over the bracketed primitive summary, not
   over the argument list alone.  genericToolSummary and
   executeCallSummary both compute
   primitiveInputSummary(input).replace(/\s+/g, " "), and
   primitiveInputSummary already wraps its entries in "[...]",
   so a first key starting with whitespace (" query", a
   tab/NBSP run, or an all-whitespace key) shows one space
   inside the bracket: "tool [ query=x]".  The port collapsed
   the bare "key=value, ..." list first -- whose leading run
   survives as one space -- and then added the bracket around
   it, painting "tool [  query=x]" with two.  The same
   pre-collapsed form measured the generic row's toggle span,
   so its height could also count the phantom space.  All
   three sites now collapse the bracketed text, as upstream.

   Rescanned without further provable gaps: reasoning
   content/summary/header/group, text-part trim, activity and
   exploration counts and busy labels, notice/switch/skill/
   compaction/revert/shell/queued rows, user chips and URL
   ranges, every tool component's complete/pending/failed
   paint (read range, glob/grep counts, subagent label/model/
   cost, execute calls/files/output preview, patch targets and
   applied files, todo/question/skill, generic details),
   turn-token summary/table, find parts/pattern, locale/
   duration/truncate, collapse budgets, filetype, path
   formatting.  Left as known gap: ui/session-link.ts session
   mentions. *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par472: " ^ name)

let contains haystack needle =
  let h = String.length haystack and n = String.length needle in
  let rec go i =
    i + n <= h && (String.sub haystack i n = needle || go (i + 1))
  in
  n = 0 || go 0

let join = String.concat "\n"
let str k v = (k, Message.String v)
let nbsp = "\194\160" (* U+00A0 *)
let vt = "\011"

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

let completed input =
  Message.Completed { input; content = []; metadata = None }

let generic input =
  join
    (Tui_message.tool_part_lines ~color:false ~width:80
       (tool "mytool" (completed input)))

let () =
  (* --- execute summary: collapse over "[...]" --- *)
  check "execute leading-space key"
    (Tui_message.execute_call_summary "fetch" [ (" url", "x") ]
     = "fetch [ url=x]");
  check "execute leading run key"
    (Tui_message.execute_call_summary "fetch" [ (" \t\nurl", "x") ]
     = "fetch [ url=x]");
  check "execute leading nbsp/vt key"
    (Tui_message.execute_call_summary "fetch"
       [ (nbsp ^ vt ^ "url", "x") ]
     = "fetch [ url=x]");
  check "execute all-whitespace key"
    (Tui_message.execute_call_summary "fetch" [ ("  ", "x") ]
     = "fetch [ =x]");
  check "execute empty key"
    (Tui_message.execute_call_summary "fetch" [ ("", "x") ]
     = "fetch [=x]");
  check "execute trailing value space kept single"
    (Tui_message.execute_call_summary "fetch" [ ("url", "x  ") ]
     = "fetch [url=x ]");
  check "execute interior collapse unchanged"
    (Tui_message.execute_call_summary "fetch"
       [ ("a", "1  2"); ("b", "3") ]
     = "fetch [a=1 2, b=3]");
  check "execute no entries"
    (Tui_message.execute_call_summary "fetch" [] = "fetch");
  check "execute tool name verbatim"
    (Tui_message.execute_call_summary "my  tool" [ (" k", "a  b") ]
     = "my  tool [ k=a b]");

  (* fit: the unshortened form is the same single-space summary,
     and its width is the overflow baseline *)
  let url = "https://example.com/alpha/beta/gamma" in
  let full =
    Tui_message.execute_call_summary "fetch" [ (" url", url) ]
  in
  check "fit full form single space"
    (full = "fetch [ url=" ^ url ^ "]");
  check "fit at full width unshortened"
    (Tui_message.fit_execute_call_summary "fetch"
       [ (" url", url) ] (String.length full)
     = full);
  let fitted =
    Tui_message.fit_execute_call_summary "fetch" [ (" url", url) ]
      (String.length full - 1)
  in
  check "fit below full width shortens" (fitted <> full);
  check "fit keeps single space after bracket"
    (contains fitted "[ url=" && not (contains fitted "[  url="));

  (* --- generic summary paint --- *)
  let lines = generic [ str " query" "x" ] in
  check "generic leading-space key" (contains lines "mytool [ query=x]");
  check "generic no phantom space"
    (not (contains lines "mytool [  query=x]"));
  check "generic all-whitespace key"
    (contains (generic [ str " \t" "x" ]) "mytool [ =x]");
  check "generic leading nbsp key"
    (contains (generic [ str (nbsp ^ "query") "x" ])
       "mytool [ query=x]");
  check "generic ordinary summary unchanged"
    (contains (generic [ str "query" "a  b" ]) "mytool [query=a b]");
  check "generic trailing value space"
    (contains (generic [ str "query" "x " ]) "mytool [query=x ]")
