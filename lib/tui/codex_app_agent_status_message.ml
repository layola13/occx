(* App agent-status feed + agent-message consolidation.
   Upstream (52baeae): app/agent_status_feed.rs (234),
   app/agent_message_consolidation.rs (213).
   Transcription only (hard rule until 2026-12-24
   07:36 CST).  ococ reuse (header-named, no dune dep):
   mini/mini_live scrollback+footer, tui_notty paint,
   tui_input selection, tui_dialog picker, permission.ml
   hybrid shape, tui_util width/grapheme, tui_message
   markdown kernel.  ococ has no /subagents status cell
   or stream-fragment consolidation; new-written codex
   surface.  0 lines moved.  Approximations: Style as
   tags, textwrap greedy, grapheme count via codepoints. *)

(* ---- agent_status_feed.rs ---- *)
let agent_status_preview_lines = 3
let agent_status_preview_items = 6
let agent_status_preview_graphemes = 240
let agent_status_preview_indent = 4

let truncate_graphemes s limit =
  (* Codepoint approximation of grapheme truncation;
     upstream truncate_text counts graphemes. *)
  let n = String.length s in
  if n <= limit then s else String.sub s 0 limit

let bounded_summary summary =
  let truncated =
    truncate_graphemes summary agent_status_preview_graphemes
  in
  let words =
    String.split_on_char ' ' truncated
    |> List.filter (fun w -> w <> "")
    (* split_whitespace also splits tabs/newlines *)
    |> List.concat_map (String.split_on_char '\t')
    |> List.concat_map (String.split_on_char '\n')
    |> List.filter (fun w -> w <> "")
  in
  match words with
  | [] -> None
  | _ -> Some (String.concat " " words)

type collab_tool =
  | Send_message | Followup_task | Interrupt_agent | List_agents
  | Spawn_agent | Send_input | Resume_agent | Wait | Close_agent

type subagent_activity_kind =
  | Started | Interacted | Interrupted | Completed

type status_item =
  | Agent_message of string
  | Plan of string
  | Reasoning of string list
  | Command_execution of string
  | File_change of int
  | Mcp_tool_call of string * string
  | Dynamic_tool_call of string option * string
  | Collab_tool_call of collab_tool
  | Subagent_activity of subagent_activity_kind * string
  | Web_search of string
  | Image_view of string * string option
  | Image_generation
  | Entered_review_mode
  | Exited_review_mode
  | Context_compaction
  | User_message
  | Hook_prompt
  | Function_call_output
  | Sleep_item

let activity_summary = function
  | Agent_message text | Plan text -> bounded_summary text
  | Reasoning summary ->
      (match List.rev summary with
       | last :: _ -> bounded_summary last
       | [] -> None)
  | Command_execution command ->
      let command =
        truncate_graphemes command
          (agent_status_preview_graphemes - 2)
      in
      bounded_summary ("$ " ^ command)
  | File_change count ->
      bounded_summary
        (Printf.sprintf "Updated %d file(s)" count)
  | Mcp_tool_call (server, tool) ->
      bounded_summary ("MCP " ^ server ^ "/" ^ tool)
  | Dynamic_tool_call (namespace, tool) ->
      let tool =
        match namespace with
        | Some ns -> ns ^ "/" ^ tool
        | None -> tool
      in
      bounded_summary ("Tool " ^ tool)
  | Collab_tool_call tool ->
      (match tool with
       | Send_message | Followup_task | Interrupt_agent
       | List_agents -> None
       | Spawn_agent -> Some "Spawned an agent"
       | Send_input -> Some "Sent input to an agent"
       | Resume_agent -> Some "Resumed an agent"
       | Wait -> Some "Waited for an agent"
       | Close_agent -> Some "Closed an agent")
  | Subagent_activity (kind, agent_path) ->
      let action =
        match kind with
        | Started -> "Started"
        | Interacted -> "Contacted"
        | Interrupted -> "Interrupted"
        | Completed -> "Completed"
      in
      bounded_summary (action ^ " " ^ agent_path)
  | Web_search query -> bounded_summary ("Web search: " ^ query)
  | Image_view (path, environment) ->
      (match bounded_summary ("Viewed " ^ path) with
       | None -> None
       | Some summary ->
           Some
             (match environment with
              | Some env -> summary ^ " (" ^ env ^ ")"
              | None -> summary))
  | Image_generation -> Some "Generated an image"
  | Entered_review_mode -> Some "Entered review mode"
  | Exited_review_mode -> Some "Exited review mode"
  | Context_compaction -> Some "Compacted context"
  | User_message | Hook_prompt | Function_call_output
  | Sleep_item -> None

(* from_events: reverse event order, only ItemStarted/
   ItemCompleted notifications, dedupe by item id
   (first seen in reverse = latest wins), collect up to
   6 summaries, then reverse to chronological. *)
let collect_activity events =
  let seen = ref [] in
  let activity = ref [] in
  List.iter
    (fun (item_id, item) ->
      if List.length !activity < agent_status_preview_items
         && not (List.mem item_id !seen)
      then begin
        seen := item_id :: !seen;
        match activity_summary item with
        | Some summary -> activity := summary :: !activity
        | None -> ()
      end)
    events;
  List.rev !activity

(* display_lines: "/subagents" magenta, "Sub-agents
   running" bold, blank; empty -> italic
   "  • No sub-agents running."; per entry title
   "  • `<path>`" accent, preview width
   max(width-4,1), wrapped non-blank lines kept to last
   3, indented 4 spaces, or dim italic
   "No recent activity yet."; blank between entries,
   trailing blank popped.  raw_lines = plain lines at
   width u16::MAX. *)
let agent_status_header = [ "/subagents"; "Sub-agents running"; "" ]
let agent_status_empty = "  \xe2\x80\xa2 No sub-agents running."
let agent_status_no_activity = "No recent activity yet."
let agent_status_title agent_path =
  "  \xe2\x80\xa2 `" ^ agent_path ^ "`"
let preview_width width = max (width - agent_status_preview_indent) 1
let keep_last_preview_lines lines =
  let n = List.length lines in
  if n <= agent_status_preview_lines then lines
  else
    List.filteri
      (fun i _ -> i >= n - agent_status_preview_lines)
      lines

(* ---- agent_message_consolidation.rs ---- *)
type scrollback_reflow =
  | Preserve
  | Verify_table_rows
  | If_resize_reflow_ran
  | Required

type stream_cell_kind =
  | Agent_message_fragment of bool (* is_stream_continuation *)
  | Agent_markdown
  | User_history
  | Final_message_separator
  | Notice_cell

(* group_stream_fragments: reverse walk bounded by
   emitted_cells; stop at boundary (AgentMarkdownCell),
   user cell, or final separator; fragment with
   continuation=false ends walk after inclusion.
   Notices interleaved stay outside replacement range:
   when range wider than fragments, stable-partition
   fragments first (notices keep identity/order), and
   without native width retain view before regroup. *)
let group_stream_fragments cells emitted =
  let n = List.length cells in
  let start = ref n in
  let end_ = ref n in
  let fragments = ref 0 in
  let stop = ref false in
  List.iteri
    (fun rev_i cell ->
      if not !stop then begin
        let index = n - 1 - rev_i in
        if !fragments = emitted then stop := true
        else
          match cell with
          | Agent_markdown | User_history
          | Final_message_separator -> stop := true
          | Agent_message_fragment continuation ->
              if !fragments = 0 then end_ := index + 1;
              start := index;
              incr fragments;
              if not continuation then stop := true
          | Notice_cell -> ()
      end)
    (List.rev cells);
  (!start, !end_, !fragments)

(* Deferred cell: inserted into transcript overlay,
   pushed to cells; native append_table only when
   reflow=VerifyTableRows, no overlay, no replay buffer,
   no pending reflow, and native insert reports not
   already present; otherwise deferred in native queue.
   Table suffix append additionally needs fragments =
   emitted = range length, non-empty, and (single
   fragment or printed width known); printed prefix rows
   must match final rows (hyperlinks, bidi levels,
   styled graphemes or blank-line rule) before draining
   them and downgrading reflow to IfResizeReflowRan. *)
let append_table_gate ~reflow ~overlay ~replay_buffer
    ~pending_reflow ~native_insert_present =
  reflow = Verify_table_rows && not overlay
  && not replay_buffer && not pending_reflow
  && not native_insert_present

(* replace_agent_message: non-empty fragment range ->
   consolidate range into AgentMarkdownCell; notices
   after range with displayable lines + native width +
   IfResizeReflowRan + consolidated not in native queue
   upgrade reflow to Required; overlay regroups whole
   range; splice.  Empty range: Preserve stays, other
   modes return IfResizeReflowRan.  No native width:
   clear pending reflow + stream flags, redraw, return
   None; else return reflow decision. *)
type replace_plan =
  | Consolidate of scrollback_reflow option
  | Empty_preserve
  | Empty_if_resize
  | Clear_reflow_redraw
let replace_plan ~fragments ~reflow ~native_width
    ~notices_displayable ~consolidated_in_native =
  if fragments > 0 then
    let reflow =
      if notices_displayable && native_width
         && reflow = If_resize_reflow_ran
         && not consolidated_in_native
      then Required
      else reflow
    in
    if native_width then Consolidate (Some reflow)
    else Clear_reflow_redraw
  else if not native_width then Clear_reflow_redraw
  else if reflow = Preserve then Empty_preserve
  else Empty_if_resize

let app_agent_status_message_pins_hold =
  agent_status_preview_lines = 3
  && agent_status_preview_items = 6
  && activity_summary (Collab_tool_call Spawn_agent)
     = Some "Spawned an agent"
  && activity_summary User_message = None
  && group_stream_fragments
       [ User_history; Agent_message_fragment false;
         Notice_cell; Agent_message_fragment true ] 2
     = (1, 4, 2)
