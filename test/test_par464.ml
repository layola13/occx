(* par464: transcript/markdown/tool rescan vs opencode v2.6.6
   (TS TUI routes/session/{index,message-parts,group-view,rows,
   find,activity-summary}.tsx/ts, component/media/model.ts,
   util/{tool-display,collapse-tool-output,locale,path-format,
   todo}.ts, util/execute-output.ts; original read as text
   only, never compiled or run).

   Gap fixed: a mentioned video's link-target title separated
   by a non-ASCII JS whitespace.  model.ts mentions() strips a
   trailing title with replace(/\s"[^"\n]*"$/, ""), and \s is
   the full JS whitespace set.  The port tested the single
   byte before the opening quote against the codepoint list
   and cut one byte, so "[v](a.mp4<NBSP>\"title\")" kept a
   dangling lead byte on the file name and
   "[v](a.mp4<U+3000>\"title\")" kept the whole title; both
   named no playable file and the finished reply showed no
   video tile.  The separator is now the codepoint ending at
   the quote, cut before it, as the regex does.

   Rescanned without further provable gaps: formatExecuteOutput
   JSON (empty containers, -0, 1e400, duplicate keys, key
   order), glob/grep count truthiness (0 hides, negative and
   fractional print), read range with non-number offset/limit,
   subagent/skill empty-name pending rows, question with an
   empty answers list (still the # Questions block), generic
   summary primitive filtering, websearch empty provider. *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par464: " ^ name)

let contains haystack needle =
  let h = String.length haystack and n = String.length needle in
  let rec go i =
    i + n <= h && (String.sub haystack i n = needle || go (i + 1))
  in
  n = 0 || go 0

let join = String.concat "\n"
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

let completed ?metadata input =
  Message.Completed { input; content = []; metadata }

let lines part =
  join (Tui_message.tool_part_lines ~color:false ~width:80 part)

let mentioned text =
  List.map fst
    (Tui_screens.media_mentioned_videos ~directory:"/work" text)

let () =
  (* --- link-target title after JS whitespace (model.ts) --- *)
  check "space title"
    (mentioned "[v](a.mp4 \"title\")" = [ "/work/a.mp4" ]);
  check "tab title"
    (mentioned "[v](a.mp4\t\"title\")" = [ "/work/a.mp4" ]);
  check "nbsp title"
    (mentioned "[v](a.mp4\194\160\"title\")" = [ "/work/a.mp4" ]);
  check "ideographic space title"
    (mentioned "[v](a.mp4\227\128\128\"title\")" = [ "/work/a.mp4" ]);
  check "feff title"
    (mentioned "[v](a.mp4\239\187\191\"title\")" = [ "/work/a.mp4" ]);
  check "narrow nbsp title"
    (mentioned "[v](a.mp4\226\128\175\"title\")" = [ "/work/a.mp4" ]);
  check "ogham space title"
    (mentioned "[v](a.mp4\225\154\128\"title\")" = [ "/work/a.mp4" ]);
  check "title with spaces after nbsp"
    (mentioned "[v](a.mp4\194\160\"my title\")" = [ "/work/a.mp4" ]);
  check "two separators, one nbsp"
    (mentioned "[v](a.mp4 \194\160\"title\")" = [ "/work/a.mp4" ]);
  (* no separator: the quote is part of the target, no file *)
  check "glued title is no mention"
    (mentioned "[v](a.mp4\"title\")" = []);
  (* a non-space separator does not strip either *)
  check "dash before title is no mention"
    (mentioned "[v](a.mp4-\"title\")" = []);
  (* angle-bracket target takes no title strip *)
  check "angle target"
    (mentioned "[v](<a.mp4>)" = [ "/work/a.mp4" ])

let () =
  (* --- rescanned, already matching --- *)
  let json, _ = Tui_screens.format_execute_output "{\"a\":{},\"b\":[]}" in
  check "exec json empty containers"
    (json = Some "{\n  \"a\": {},\n  \"b\": []\n}");
  check "glob count 0 hides"
    (not
       (contains
          (lines
             (tool "glob"
                (completed
                   ~metadata:[ ("count", Message.Int 0) ]
                   [ str "pattern" "*.ml" ])))
          "match"));
  check "glob count negative prints"
    (contains
       (lines
          (tool "glob"
             (completed
                ~metadata:[ ("count", Message.Int (-1)) ]
                [ str "pattern" "*.ml" ])))
       "(-1 matches)");
  check "read string offset/limit"
    (contains
       (lines
          (tool "read"
             (completed
                [ str "path" "a.txt"; str "offset" "x"; str "limit" "5" ])))
       "Read a.txt:1-0");
  check "question empty answers still blocks"
    (contains
       (lines
          (tool "question"
             (completed
                ~metadata:[ ("answers", Message.Array []) ]
                [
                  ( "questions",
                    Message.Array
                      [ Message.Object [ str "question" "Q1?" ] ] );
                ])))
       "(no answer)");
  print_endline "test_par464 ok"
