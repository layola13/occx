(* History (scrollback) cell model.
   Upstream: codex-rs/tui/src/history_cell/ (mod.rs,
   messages.rs UserHistoryCell/AgentMessageCell/
   ReasoningSummaryCell/StreamingAgentTailCell, exec.rs,
   patches.rs PatchHistoryCell, plans.rs ProposedPlanCell/
   PlanUpdateCell, notices.rs InterruptionNotice etc.,
   approvals.rs, mcp.rs, search.rs WebSearchCell,
   session.rs SessionInfoCell, separators.rs
   FinalMessageSeparator). Prefixes verbatim: user "› ",
   agent/reasoning "• ", continuation "  ".
   ococ reuse: lib/mini.ml entry model + scrollback,
   lib/tui_message.ml markdown/diff kernel for rendering
   agent/patch cells at wiring time.
   Styled/wrapped rendering: Codex_history_render (second
   pass). Per-cell display details: codex_history_display.ml (activity groups,
   dynamic cells) — history_cell/*.rs. *)

type exec_status = Running | Completed of int | Failed of int

type cell =
  | User of { message : string; image_count : int }
  | Agent_message of { text : string }
  | Agent_streaming_tail of { text : string } (* in-flight *)
  | Reasoning of { summary : string }
  | Exec of {
      command : string;
      output : string;
      status : exec_status;
      duration_ms : int option;
        (* detailed transcript result line (exec_cell/
           transcript.rs); None until root supply passes
           the measured command duration *)
    }
  | User_shell of {
      command : string;
      output : string;
      status : exec_status;
      duration_ms : int option;
    } (* !cmd typed by the user: "You ran ..." cell *)
  | Exec_group of {
      calls : (string * string * exec_status) list;
        (* exploration group: (label, value, status) *)
    }
  | Patch of { summary : string } (* apply_patch result *)
  | Patch_failure of { message : string }
  | Proposed_plan of { text : string }
  | Plan_update of { text : string }
  | Mcp_tool_call of { server : string; tool : string; output : string }
  | Web_search of { query : string }
  | Agent_activity of { title : string; details : string list }
    (* collab/subagent lifecycle (multi_agents.rs
       collab_event): Spawned/Waiting/Finished waiting/
       Closed/Resumed/Started/Completed + detail rows *)
  | Approval_decision of { label : string }
  | Interruption_notice of string option
  | Notice of { text : string }
  | Warning of { text : string }
  | Session_info of { text : string }
  | Final_message_separator

let kind_name = function
  | User _ -> "user"
  | Agent_message _ -> "agent"
  | Agent_streaming_tail _ -> "agent-streaming"
  | Reasoning _ -> "reasoning"
  | Exec _ -> "exec"
  | Exec_group _ -> "exec-group"
  | User_shell _ -> "user-shell"
  | Patch _ -> "patch"
  | Patch_failure _ -> "patch-failure"
  | Proposed_plan _ -> "proposed-plan"
  | Plan_update _ -> "plan-update"
  | Mcp_tool_call _ -> "mcp"
  | Web_search _ -> "web-search"
  | Agent_activity _ -> "agent-activity"
  | Approval_decision _ -> "approval"
  | Interruption_notice _ -> "interruption"
  | Notice _ -> "notice"
  | Warning _ -> "warning"
  | Session_info _ -> "session-info"
  | Final_message_separator -> "separator"

(* Plain-text lines (no styling/wrapping): first line gets
   the cell prefix, continuations two spaces. This is the
   shape scrollback insertion consumes once styling lands. *)
let prefix_lines prefix text =
  match String.split_on_char '\n' text with
  | [] -> [ prefix ]
  | first :: rest -> (prefix ^ first) :: List.map (fun l -> "  " ^ l) rest

let plain_lines = function
  | User { message; _ } -> prefix_lines "\xe2\x80\xba " message
  | Agent_message { text } | Agent_streaming_tail { text } ->
      prefix_lines "\xe2\x80\xa2 " text
  | Reasoning { summary } -> prefix_lines "\xe2\x80\xa2 " summary
  | Exec { command; output; _ } ->
      prefix_lines "\xe2\x80\xa2 " ("$ " ^ command)
      @ (if output = "" then []
         else List.map (fun l -> "  " ^ l)
                (String.split_on_char '\n' output))
  | User_shell { command; output; _ } ->
      prefix_lines "\xe2\x80\xa2 " ("You ran " ^ command)
      @ (if output = "" then []
         else
           String.split_on_char '\n' output
           |> List.mapi (fun i l ->
                  if i = 0 then "  \xe2\x94\x94 " ^ l else "    " ^ l))
  | Exec_group { calls } ->
      Codex_exec_cell.group_lines
        (List.map
           (fun (label, value, status) ->
             ( label,
               value,
               match status with
               | Running -> Codex_exec_cell.Running
               | Completed c -> Codex_exec_cell.Completed c
               | Failed c -> Codex_exec_cell.Failed c ))
           calls)
  | Patch { summary } -> prefix_lines "\xe2\x80\xa2 " summary
  | Patch_failure { message } -> prefix_lines "\xe2\x80\xa2 " message
  | Proposed_plan { text } -> prefix_lines "\xe2\x80\xa2 " text
  | Plan_update { text } -> prefix_lines "\xe2\x80\xa2 " text
  | Mcp_tool_call { server; tool; output } ->
      prefix_lines "\xe2\x80\xa2 "
        (if server = "" then tool else server ^ "." ^ tool)
      @ (if output = "" then []
         else List.map (fun l -> "  " ^ l)
                (String.split_on_char '\n' output))
  | Web_search { query } ->
      (* search.rs label "Searching the web" verbatim *)
      prefix_lines "\xe2\x80\xa2 " ("Searching the web " ^ query)
  | Agent_activity { title; details } ->
      prefix_lines "\xe2\x80\xa2 " title
      @ List.mapi
          (fun i l ->
            (if i = 0 then "  \xe2\x94\x94 " else "    ") ^ l)
          details
  | Approval_decision { label } -> prefix_lines "\xe2\x80\xa2 " label
  | Interruption_notice _ ->
      (* notices.rs InterruptionNotice, verbatim *)
      [ "\xe2\x96\xa0 Conversation interrupted - use /feedback if something went wrong" ]
  | Notice { text } | Warning { text } | Session_info { text } ->
      prefix_lines "\xe2\x80\xa2 " text
  | Final_message_separator -> [ "" ]

(* Streaming accumulation: agent deltas append to the tail
   cell; finalizing converts it to a committed cell. *)
type transcript = {
  committed : cell list; (* oldest first *)
  streaming : cell option; (* active tail *)
}

let empty_transcript = { committed = []; streaming = None }

let commit tr cell = { tr with committed = tr.committed @ [ cell ] }

let stream_delta tr delta =
  match tr.streaming with
  | Some (Agent_streaming_tail { text }) ->
      { tr with streaming = Some (Agent_streaming_tail { text = text ^ delta }) }
  | Some _ -> tr
  | None ->
      { tr with streaming = Some (Agent_streaming_tail { text = delta }) }

let finalize_stream tr =
  match tr.streaming with
  | None -> tr
  | Some (Agent_streaming_tail { text }) ->
      let rec trim_end i =
        if i > 0 && (text.[i - 1] = '\n' || text.[i - 1] = '\r')
        then trim_end (i - 1)
        else i
      in
      let text = String.sub text 0 (trim_end (String.length text)) in
      { committed = tr.committed @ [ Agent_message { text } ];
        streaming = None }
  | Some cell -> { committed = tr.committed @ [ cell ]; streaming = None }

let discard_stream tr = { tr with streaming = None }
