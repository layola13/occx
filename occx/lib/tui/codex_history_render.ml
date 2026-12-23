(* Styled/wrapped history-cell rendering.
   Upstream: codex-rs/tui/src/history_cell/ (messages.rs,
   exec.rs, patches.rs, plans.rs, notices.rs, approvals.rs,
   mcp.rs, search.rs, session.rs, separators.rs, warnings.rs,
   hook_cell.rs), insert_history.rs.
   Prefixes verbatim from first pass: user "› ", agent "• ",
   continuation "  " (LIVE_PREFIX_COLS=2).
   ococ reuse: lib/tui_message.ml markdown/diff kernel +
   lib/mini.ml scrollback at wiring; cell presentation here
   is codex. Agent text goes through Codex_markdown, patch
   summaries through Codex_diff when a diff body is given. *)

open Codex_style
open Codex_history_cell

let user_prefix = "\xe2\x80\xba " (* › *)
let agent_prefix = "\xe2\x80\xa2 " (* • *)
let continuation = "  "

let with_prefix prefix lines =
  match lines with
  | [] -> [ [ span prefix ] ]
  | first :: rest ->
      (span prefix :: first)
      :: List.map (fun l -> span continuation :: l) rest

let wrap_plain ~width prefix text =
  Codex_text.wrap_text
    { (Codex_text.wrap_options width) with
      initial_indent = prefix; subsequent_indent = continuation }
    text
  |> List.map (fun l -> [ span l ])

let render_cell ?(width = 80) cell =
  let inner = max 10 (width - live_prefix_cols) in
  match cell with
  | User { message; image_count } ->
      let img =
        if image_count > 0 then
          [ [ span continuation;
              span ~style:(dim default_style)
                (Printf.sprintf "[%d image%s attached]" image_count
                   (if image_count = 1 then "" else "s")) ] ]
        else []
      in
      wrap_plain ~width user_prefix message @ img
  | Agent_message { text } | Agent_streaming_tail { text } ->
      with_prefix agent_prefix (Codex_markdown.render ~width:inner text)
  | Reasoning { summary } ->
      wrap_plain ~width agent_prefix summary
      |> List.map (List.map (fun s -> { s with style = dim (italic s.style) }))
  | Exec { command; output; status } ->
      let st =
        match status with
        | Running -> Codex_exec_cell.Running
        | Completed c -> Codex_exec_cell.Completed c
        | Failed c -> Codex_exec_cell.Failed c
      in
      Codex_exec_cell.render ~command ~output ~status:st ~user_shell:false
      |> List.map (fun l -> [ span l ])
  | User_shell { command; output; status } ->
      let st =
        match status with
        | Running -> Codex_exec_cell.Running
        | Completed c -> Codex_exec_cell.Completed c
        | Failed c -> Codex_exec_cell.Failed c
      in
      Codex_exec_cell.render ~command ~output ~status:st ~user_shell:true
      |> List.map (fun l -> [ span l ])
  | Patch { summary } -> wrap_plain ~width agent_prefix summary
  | Patch_failure { message } ->
      wrap_plain ~width agent_prefix message
      |> List.map (List.map (fun s -> { s with style = fg Red s.style }))
  | Proposed_plan { text } ->
      [ [ span agent_prefix;
          span ~style:(bold default_style) "Proposed plan" ] ]
      @ with_prefix continuation (Codex_markdown.render ~width:inner text)
  | Plan_update { text } -> wrap_plain ~width agent_prefix text
  | Mcp_tool_call { server; tool; output } ->
      wrap_plain ~width agent_prefix (server ^ "." ^ tool)
      @ (if output = "" then []
         else
           Codex_exec_cell.truncate_output output
           |> List.map (fun l -> [ span (continuation ^ l) ]))
  | Web_search { query } ->
      wrap_plain ~width agent_prefix ("Searching the web " ^ query)
  | Approval_decision { label } -> wrap_plain ~width agent_prefix label
  | Interruption_notice _ ->
      [ [ span
            "\xe2\x96\xa0 Conversation interrupted - use /feedback if something went wrong" ] ]
  | Notice { text } -> wrap_plain ~width agent_prefix text
  | Warning { text } ->
      wrap_plain ~width agent_prefix text
      |> List.map (List.map (fun s -> { s with style = fg Yellow s.style }))
  | Session_info { text } ->
      (* session/status card body renders verbatim
         (already indented upstream), no cell prefix *)
      String.split_on_char '\n' text
      |> List.map (fun l ->
             [ { (span l) with style = dim default_style } ])
  | Final_message_separator -> [ [] ]

let render_transcript ?width (tr : transcript) =
  List.concat_map (render_cell ?width) tr.committed
  @ (match tr.streaming with
     | None -> []
     | Some cell -> render_cell ?width cell)

let render_plain ?width cell = lines_text (render_cell ?width cell)
