(* par476: transcript/markdown/tool rescan vs opencode v2.6.6
   (TS TUI routes/session/{group-view,message-parts,rows,
   activity-summary}.tsx/ts, grouping/session.ts; original read
   as text only, never compiled or run).

   Gap fixed: a nested group's completed flag did not inherit
   its parent group's.  group-view.tsx Children passes
   completed = props.completed || (a later sibling group or
   non-pending entry) || reasoningCompleted(children), so once
   a later row closes the low-verbosity activity group, its
   trailing reasoning/exploration subgroup is completed too,
   even when the part carries no time.completed stamp.  The
   port computed each group's completed from its own following
   siblings only (build_nodes), so an expanded activity group
   closed by a following text part still showed its last
   subgroup as a live "Thinking" spinner / "Exploring: ..."
   row.  build_nodes now propagates the parent's completed
   into its children, as Children does. *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par476: " ^ name)

let contains haystack needle =
  let h = String.length haystack and n = String.length needle in
  let rec go i =
    i + n <= h && (String.sub haystack i n = needle || go (i + 1))
  in
  n = 0 || go 0

let join = String.concat "\n"

let tool id name input =
  Message.Tool
    {
      id;
      name;
      executed = None;
      native = None;
      state = Message.Completed { input; content = []; metadata = None };
      time_created = 0L;
      time_ran = None;
      time_completed = None;
    }

let shell =
  tool "tool-shell" "shell"
    [ ("command", Message.String "ls") ]

let read =
  tool "tool-read" "read" [ ("filePath", Message.String "a.txt") ]

let reasoning =
  Message.Reasoning
    {
      text = "**Planning**\n\nbody";
      native = None;
      time_created = Some 1000L;
      time_completed = None;
    }

let text = Message.Text { text = "done"; native = None }

let assistant content =
  Message.assistant ~id:"msg_par476" ~agent:"build"
    ~model:{ Message.id = "m1"; providerID = "p1"; variant = None }
    content

let expanded_activity msg =
  join
    (Tui_message.message_lines ~color:false ~width:80 ~frame:1
       ~expanded_groups:[ "activity:msg_par476:0" ] msg)

let () =
  (* activity [shell, reasoning] closed by the following text:
     the trailing reasoning subgroup is completed through the
     parent, so its header is Thought, not a Thinking spinner *)
  let rendered = expanded_activity (assistant [ shell; reasoning; text ]) in
  check "nested reasoning inherits parent completed"
    (contains rendered "Thought: Planning");
  check "nested reasoning not still thinking"
    (not (contains rendered "Thinking"));
  check "activity summary counts the thought"
    (contains rendered "1 command, 1 thought");

  (* activity [shell, read] closed by text: the trailing
     exploration subgroup is Explored even though the read part
     has no time.completed stamp *)
  let rendered = expanded_activity (assistant [ shell; read; text ]) in
  check "nested exploration inherits parent completed"
    (contains rendered "Explored: 1 read");
  check "nested exploration not still exploring"
    (not (contains rendered "Exploring"));

  (* guard: no following row closes the activity group, so the
     subgroup stays live *)
  let rendered = expanded_activity (assistant [ shell; reasoning ]) in
  check "open activity keeps nested reasoning thinking"
    (contains rendered "Thinking: Planning");
  let rendered = expanded_activity (assistant [ shell; read ]) in
  check "open activity keeps nested exploration exploring"
    (contains rendered "Exploring: 1 read");

  (* guard: medium verbosity has no activity parent; a reasoning
     group followed by text was already completed *)
  let rendered =
    join
      (Tui_message.message_lines ~color:false ~width:80 ~frame:1
         ~verbosity:Tui_message.Medium
         (assistant [ reasoning; text ]))
  in
  check "medium reasoning group completed by following text"
    (contains rendered "Thought: Planning"
    && not (contains rendered "Thinking"));

  print_endline "test_par476 ok"
