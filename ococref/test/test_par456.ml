(* par456: transcript/markdown/tool rescan vs opencode v2.6.6
   (TS TUI routes/session/{index,message-parts,group-view,rows,
   find,find-view,dialog-execute,gallery,activity-summary}.tsx/ts,
   grouping/session.ts, util/{tool-display,collapse-tool-output,
   todo,locale,path-format,model}.ts, util/{duration,
   session-turn,execute-output}.ts; original read as text only,
   never compiled or run).

   One provable gap fixed, same TS-truthiness class as par448:
   an empty shellID.  ShellDisplay reads it through
   stringValue(metadata.shellID) and then only truthiness:
   output={stopped ?? (shellID ? undefined : props.output)}
   and expandable = Boolean(shellID) || collapsed.overflow.
   An empty string is falsy, so a background shell call with
   shellID "" still prints its output while collapsed and is
   not expandable on the ID alone.  The port tested presence
   (<> None) in the background-hide paint, the toggle span's
   background computation, and the expandable check, hiding
   the output and offering the toggle.  All three now require
   a non-empty ID; the Background badge itself (completed +
   metadata status running) is unchanged, as in the original.

   Rescanned without further provable gaps: reasoning
   summary/header, activity summary and exploration labels,
   grouping/rows terminal and footer conditions, find parts
   and pattern folding, every tool component's
   complete/pending/failed/denied paint and toggle spans,
   tool-display summaries, collapse budgets, locale/duration
   thresholds, user chips and image dedupe, switch/notice/
   skill/compaction/revert/shell/queued/retry messages,
   DialogExecute output formatting, transcript export,
   file-path truncation, model refs.  Markdown was probed
   over ~90 boundary inputs (tables, headings/setext, lists,
   quotes, fences, emphasis/strike, links/images/refs,
   autolinks, entities, hard breaks, code spans, HTML);
   the samples below lock the established conceal behavior.
   Known leftovers untouched: ses_ session-mention links
   (needs label plumbing + click spans) and the TurnTokenUsage
   Hit column (existing feature, par444). *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par456: " ^ name)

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

(* --- empty shellID is falsy (ShellDisplay) --- *)

let shell metadata =
  tool "shell"
    (Message.Completed
       {
         input = [ str "command" "echo hi" ];
         content = [ Message.ToolText { text = "hi output" } ];
         metadata = Some metadata;
       })

let shell_lines metadata =
  join
    (Tui_message.tool_part_lines ~color:false ~width:60 (shell metadata))

let model : Message.model_ref =
  { providerID = "p"; id = "m"; variant = None }

let span_keys part =
  let message =
    Message.assistant ~agent:"build" ~model ~time_completed:1L [ part ]
  in
  Tui_message.group_summary_spans ~color:false
    ~verbosity:Tui_message.High ~width:80 [ message ]
  |> List.map (fun (span : Tui_message.summary_span) -> span.span_key)

let () =
  let empty_id = shell_lines [ str "status" "running"; str "shellID" "" ] in
  check "empty shellID background output shows"
    (contains empty_id "hi output");
  check "empty shellID still gets Background badge"
    (contains empty_id "Background");
  let real_id =
    shell_lines [ str "status" "running"; str "shellID" "sh_1" ]
  in
  check "real shellID background output hidden while collapsed"
    (not (contains real_id "hi output"));
  check "real shellID Background badge" (contains real_id "Background");
  check "empty shellID alone is not expandable"
    (not
       (List.mem "shell tool-1"
          (span_keys (shell [ str "shellID" "" ]))));
  check "real shellID is expandable"
    (List.mem "shell tool-1"
       (span_keys (shell [ str "shellID" "sh_1" ])));
  check "no shellID and no overflow is not expandable"
    (not (List.mem "shell tool-1" (span_keys (shell []))))

(* --- markdown conceal samples (probed, established) --- *)

let md text =
  join (Tui_message.text_part_lines ~color:false ~width:60 text)

let () =
  check "table column mismatch stays a paragraph"
    (contains (md "| a | b |\n|---|\n| c | d |") "| a | b |");
  check "single-cell delimiter under piped header is setext"
    (let out = md "a | b\n---\nc | d" in
     contains out "a | b" && contains out "c | d"
     && not (contains out "\226\148\140"));
  check "ordered list starting above 1 does not interrupt"
    (contains (md "para\n2. two") "para 2. two");
  check "ordered list starting at 1 interrupts"
    (let out = md "para\n1. one" in
     contains out "para" && contains out "1. one"
     && not (contains out "para 1. one"));
  check "empty-label inline link shows destination"
    (contains (md "a [](/url) b") "a (/url) b");
  check "empty-label reference link shows nothing"
    (let out = md "a [][foo] b\n\n[foo]: /url" in
     contains out "a  b" || contains out "a b");
  check "shortcut reference shows label only"
    (contains (md "a [foo] b\n\n[foo]: /url") "a foo b");
  check "escaped pipe and code pipe in table cell"
    (contains
       (md "| a |\n|---|\n| x\\|y and `x|y` |")
       "x|y and x|y");
  check "task list markers normalize"
    (let out = md "- [ ] todo\n- [X] done" in
     contains out "- [ ] todo" && contains out "- [x] done");
  check "intraword underscores stay literal"
    (contains (md "foo_bar_baz") "foo_bar_baz");
  print_endline "test_par456 ok"
