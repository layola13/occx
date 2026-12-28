(* par556: transcript rescan vs opencode v2.6.6 (source read as
   text only, never compiled or run: TS TUI
   routes/session/{index,group-view,activity-summary,rows}.tsx/ts,
   grouping/session.ts).

   Provable gap found and fixed: partitionPending. A tool part
   blocked on a permission ask was folded into its collapsed
   activity/exploration group like any other part. The original
   leaves it out of the group summary/label counts and renders
   it below the root group even while collapsed
   (group-view.tsx PendingEntries), in the warning color unless
   autoaccept suppresses it (useToolPermission; a required ask
   still warns). A group holding only the blocked tool shows no
   summary row at all. *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par556: " ^ name)

let contains haystack needle =
  let h = String.length haystack and n = String.length needle in
  let rec go i =
    i + n <= h && (String.sub haystack i n = needle || go (i + 1))
  in
  n = 0 || go 0

let count_occurrences haystack needle =
  let h = String.length haystack and n = String.length needle in
  let rec go i acc =
    if i + n > h then acc
    else if String.sub haystack i n = needle then go (i + n) (acc + 1)
    else go (i + 1) acc
  in
  go 0 0

let str k v = (k, Message.String v)

let tool id name state time_completed =
  Message.Tool
    { id; name; executed = None; native = None; state;
      time_created = 0L; time_ran = None; time_completed }

let completed input = Message.Completed { input; content = []; metadata = None }

let running input =
  Message.Running { input; metadata = []; data = None }

let model : Message.model_ref = { providerID = "p"; id = "m"; variant = None }

let assistant content =
  Message.assistant ~id:"m1" ~agent:"build" ~model ~time_created:0L content

let render ?(verbosity = Tui_message.Low) ?(expanded_groups = [])
    ?(pending_tools = []) message =
  Tui_message.render_messages ~color:false ~verbosity ~expanded_groups
    ~pending_tools ~width:80 [ message ]
  |> List.map String.trim
  |> List.filter (fun line -> line <> "")
  |> String.concat "\n"

let read_done =
  tool "t1" "read" (completed [ str "path" "a.txt" ]) (Some 10L)

let shell_running =
  tool "t2" "shell" (running [ str "command" "ls -la" ]) None

(* --- low verbosity: blocked tool below the activity summary --- *)

let () =
  let message = assistant [ read_done; shell_running ] in
  let plain = render message in
  check "collapsed activity hides running shell"
    (contains plain "1 read" && not (contains plain "ls -la"));
  let pending = render ~pending_tools:[ ("t2", true) ] message in
  check "summary counts exclude the blocked tool"
    (contains pending "1 read" && not (contains pending "command"));
  check "blocked shell renders below the summary"
    (contains pending "ls -la");
  check "blocked shell renders once"
    (count_occurrences pending "ls -la" = 1)

(* --- a group of only the blocked tool: no summary row --- *)

let () =
  let message =
    assistant [ tool "t1" "read" (running [ str "path" "a.txt" ]) None ]
  in
  let pending = render ~pending_tools:[ ("t1", true) ] message in
  check "only blocked tool shows its row, no busy summary"
    (contains pending "Read a.txt"
    && not (contains pending "Running read"))

(* --- expanded activity: children exclude it, still below --- *)

let () =
  let message = assistant [ read_done; shell_running ] in
  let pending =
    render ~expanded_groups:[ "activity:m1:0" ]
      ~pending_tools:[ ("t2", true) ] message
  in
  check "expanded activity shows kept child and blocked tool once"
    (contains pending "Explored: 1 read"
    && count_occurrences pending "ls -la" = 1)

(* --- medium verbosity: exploration label excludes it --- *)

let () =
  let message =
    assistant
      [ read_done;
        tool "t2" "grep" (running [ str "pattern" "needle" ]) None ]
  in
  let plain = render ~verbosity:Tui_message.Medium message in
  check "exploration counts both tools without a pending ask"
    (contains plain "Exploring: 1 read, 1 search"
    && not (contains plain "Grep"));
  let pending =
    render ~verbosity:Tui_message.Medium ~pending_tools:[ ("t2", true) ]
      message
  in
  check "exploration label excludes the blocked tool"
    (contains pending "Explored: 1 read"
    && not (contains pending "search"));
  check "blocked grep renders below the exploration header"
    (contains pending "Grep \"needle\"")

(* --- warning color gate (useToolPermission) --- *)

let () =
  let part =
    tool "t2" "grep" (running [ str "pattern" "needle" ]) None
  in
  let plain =
    Tui_message.tool_part_lines ~color:true ~width:80 part
  in
  let warned =
    Tui_message.tool_part_lines ~color:true ~permission:true ~width:80
      part
  in
  check "permission row paints in the warning color"
    (plain <> warned
    && List.map Tui_util.strip_ansi plain
       = List.map Tui_util.strip_ansi warned);
  (* a standalone shell block takes the warning color too *)
  let message = assistant [ shell_running ] in
  let render_color pending_tools =
    Tui_message.render_messages ~color:true
      ~verbosity:Tui_message.Medium ~pending_tools ~width:80 [ message ]
  in
  check "standalone blocked shell warns, autoaccept form does not"
    (render_color [ ("t2", true) ] <> render_color [ ("t2", false) ]
    && List.map Tui_util.strip_ansi (render_color [ ("t2", true) ])
       = List.map Tui_util.strip_ansi (render_color [ ("t2", false) ]))

(* --- anchors/spans: pending part registers, span excludes it --- *)

let () =
  let message = assistant [ read_done; shell_running ] in
  let anchors =
    Tui_message.timeline_anchors ~color:false
      ~pending_tools:[ ("t2", true) ] ~width:80 [ message ]
  in
  check "blocked part keeps its timeline anchor"
    (List.exists
       (fun (anchor : Tui_message.timeline_anchor) ->
         anchor.anchor_target
         = Tui_message.Anchor_part
             { message_id = "m1"; part_id = "t2" })
       anchors);
  let spans =
    Tui_message.group_summary_spans ~color:false
      ~pending_tools:[ ("t2", true) ] ~width:80 [ message ]
  in
  check "activity span covers the summary row only"
    (match spans with
     | [ span ] -> span.span_height = 1 && not span.span_expanded
     | _ -> false);
  print_endline "par556 ok"
