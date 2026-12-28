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

(* Oracle SGR (tmux esc frames, differential fix round
   three): user prefix bold+dim, agent prefix dim,
   continuation plain. *)
let user_prefix_style = dim (bold default_style)
let agent_prefix_style = dim default_style

(* Live wiring (close round C): every history-cell text
   field passes the pinned history/transcript render
   state's sanitize_history_text before painting, line by
   line so hard newlines survive while ESC/BEL/C1/CR
   controls from untrusted cell text never reach the
   terminal (fail-closed; printable payload kept). *)
let sanitize_cell_text text =
  String.split_on_char '\n' text
  |> List.map
       Codex_history_markdown_transcript_render_state
       .sanitize_history_text
  |> String.concat "\n"

let sanitize_cell = function
  | User { message; image_count } ->
      User { message = sanitize_cell_text message; image_count }
  | Agent_message { text } ->
      Agent_message { text = sanitize_cell_text text }
  | Agent_streaming_tail { text } ->
      Agent_streaming_tail { text = sanitize_cell_text text }
  | Reasoning { summary } ->
      Reasoning { summary = sanitize_cell_text summary }
  | Exec ({ command; output; _ } as e) ->
      Exec
        { e with
          command = sanitize_cell_text command;
          output = sanitize_cell_text output }
  | User_shell ({ command; output; _ } as e) ->
      User_shell
        { e with
          command = sanitize_cell_text command;
          output = sanitize_cell_text output }
  | Exec_group { calls } ->
      Exec_group
        { calls =
            List.map
              (fun (label, value, status) ->
                ( sanitize_cell_text label,
                  sanitize_cell_text value,
                  status ))
              calls }
  | Patch { summary } -> Patch { summary = sanitize_cell_text summary }
  | Patch_failure { message } ->
      Patch_failure { message = sanitize_cell_text message }
  | Proposed_plan { text } ->
      Proposed_plan { text = sanitize_cell_text text }
  | Plan_update { text } ->
      Plan_update { text = sanitize_cell_text text }
  | Mcp_tool_call { server; tool; output } ->
      Mcp_tool_call
        { server = sanitize_cell_text server;
          tool = sanitize_cell_text tool;
          output = sanitize_cell_text output }
  | Web_search { query } ->
      Web_search { query = sanitize_cell_text query }
  | Agent_activity { title; details } ->
      Agent_activity
        { title = sanitize_cell_text title;
          details = List.map sanitize_cell_text details }
  | Approval_decision { label } ->
      Approval_decision { label = sanitize_cell_text label }
  | Interruption_notice _ as cell -> cell
  | Notice { text } -> Notice { text = sanitize_cell_text text }
  | Warning { text } -> Warning { text = sanitize_cell_text text }
  | Session_info { text } ->
      Session_info { text = sanitize_cell_text text }
  | Final_message_separator -> Final_message_separator

let with_prefix ?(prefix_style = default_style) prefix lines =
  match lines with
  | [] -> [ [ span ~style:prefix_style prefix ] ]
  | first :: rest ->
      (span ~style:prefix_style prefix :: first)
      :: List.map (fun l -> span continuation :: l) rest

let wrap_plain ?(prefix_style = default_style) ~width prefix text =
  (* Live wiring (close round C): plain history cells wrap
     through the pinned transcript render-tree state's
     wrap_text (word wrap, indents, hard break of overlong
     tokens), not the generic text wrapper. *)
  Codex_transcript_render_tree_streaming_state.wrap_text ~width
    ~initial_indent:prefix ~subsequent_indent:continuation
    ~break_words:true ~hyphen_split:false text
  |> List.mapi (fun i l ->
         if i = 0 && String.length l >= String.length prefix
            && String.sub l 0 (String.length prefix) = prefix
         then
           [ span ~style:prefix_style prefix;
             span
               (String.sub l (String.length prefix)
                  (String.length l - String.length prefix)) ]
         else [ span l ])

(* Exec header spans (exec_cell/render.rs): bullet
   green+bold on success, red+bold on failure, dim while
   running; title bold; command plain (bash highlighting
   is the markdown/highlight cluster, still plain here);
   output dim with dim └ connector for user shell. *)
let exec_styled ~command ~output ~status ~user_shell =
  let lines =
    Codex_exec_cell.render ~command ~output ~status ~user_shell
  in
  let bullet_style =
    match status with
    | Codex_exec_cell.Completed 0 ->
        bold (fg (Indexed 2) default_style)
    | Codex_exec_cell.Running -> dim default_style
    (* failed bullet is bold with no fg (alpha oracle
       esc frame, exit 3) *)
    | _ -> bold default_style
  in
  List.mapi
    (fun i l ->
      if i = 0 then
        (* "• <Title> <command...>" *)
        let bullet = "\xe2\x80\xa2" in
        let rest =
          String.sub l (String.length bullet + 1)
            (String.length l - String.length bullet - 1)
        in
        let title, cmd =
          match String.index_opt rest ' ' with
          | Some _ when String.length rest > 16
                        && String.sub rest 0 16
                           = "Exited (status " -> (
              match String.index_opt rest ')' with
              | Some k ->
                  ( String.sub rest 0 (k + 1),
                    String.sub rest (k + 1)
                      (String.length rest - k - 1) )
              | None -> (rest, ""))
          | Some j when String.sub rest 0 j = "You" ->
              (match String.index_from_opt rest (j + 1) ' ' with
               | Some k ->
                   ( String.sub rest 0 k,
                     String.sub rest k (String.length rest - k) )
               | None -> (rest, ""))
          | Some j ->
              ( String.sub rest 0 j,
                String.sub rest j (String.length rest - j) )
          | None -> (rest, "")
        in
        [ span ~style:bullet_style bullet; span " ";
          span ~style:(bold default_style) title ]
        @ (if cmd = "" then []
           else if String.length cmd > 0 && cmd.[0] = ' ' then
             (* bash highlighting (catppuccin-mocha spans,
                oracle shellhl frame); the leading space
                takes the text color *)
             let body =
               String.sub cmd 1 (String.length cmd - 1)
             in
             let command, suffix =
               let rec find i =
                 if i + 9 > String.length body then None
                 else if
                   String.sub body i 9 = " (Failed "
                   || String.sub body i 9 = " (Complet"
                 then Some i
                 else find (i + 1)
               in
               match find 0 with
               | Some i ->
                   ( String.sub body 0 i,
                     String.sub body i
                       (String.length body - i) )
               | None -> (body, "")
             in
             span " "
             :: Codex_bash_highlight.highlight_line command
             @ (if suffix = "" then [] else [ span suffix ])
           else [ span cmd ])
      else [ span ~style:(dim default_style) l ])
    lines

(* Session/status card line styling (history_cell/
   session.rs + oracle /status esc frame): header title
   accent/bold/dim-version, "Label:   value" labels dim
   with plain values (trailing parenthetical dim), slash
   command echo magenta (indexed 5), everything else dim
   (Worked-for separator, Limits row). *)
let accent_style =
  fg (Indexed (rgb_to_indexed ui_accent)) default_style

let session_info_line l =
  let dim_span t = span ~style:(dim default_style) t in
  if
    String.length l > 11
    && String.sub l 0 11 = "  \xe2\x94\x94 Tip: "
  then
    (* turn tip: dim prefix, bold Tip:, markdown body
       with code spans (oracle tip3turns esc frame) *)
    dim_span "  \xe2\x94\x94 "
    :: span ~style:(bold default_style) "Tip:"
    :: span " "
    :: Codex_markdown.parse_inline
         (String.sub l 11 (String.length l - 11))
  else if
    String.length l > 4
    && String.sub l 0 4 = "\xe2\x80\xa2 "
  then
    (* info cell (goal/vim/...): dim bullet, plain body,
       gray "No goal is currently set." tail (oracle) *)
    let rest = String.sub l 4 (String.length l - 4) in
    let tail = "No goal is currently set." in
    if
      String.length rest > String.length tail
      && String.sub rest
           (String.length rest - String.length tail)
           (String.length tail)
         = tail
    then
      [ dim_span "\xe2\x80\xa2 ";
        span
          (String.sub rest 0
             (String.length rest - String.length tail));
        span ~style:(fg (Indexed 8) default_style) tail ]
    else [ dim_span "\xe2\x80\xa2 "; span rest ]
  else
  if String.length l > 0 && l.[0] = '/' then
    [ span ~style:(fg (Indexed 5) default_style) l ]
  else if
    String.length l > 5 && String.sub l 0 5 = "  >_ "
  then
    let rest = String.sub l 5 (String.length l - 5) in
    (match String.index_opt rest '(' with
     | Some j ->
         [ span "  "; span ~style:accent_style ">_ ";
           span ~style:(bold default_style)
             (String.trim (String.sub rest 0 j));
           dim_span
             (" " ^ String.sub rest j (String.length rest - j)) ]
     | None ->
         [ span "  "; span ~style:accent_style ">_ ";
           span ~style:(bold default_style) rest ])
  else
    (* label: two-space indent, label chars, ':', 2+ spaces *)
    let n = String.length l in
    let rec scan i =
      if i >= n then None
      else if l.[i] = ':' then Some i
      else if
        (l.[i] >= 'A' && l.[i] <= 'Z')
        || (l.[i] >= 'a' && l.[i] <= 'z')
        || l.[i] = ' ' || l.[i] = '.' || l.[i] = '-'
      then scan (i + 1)
      else None
    in
    match if n > 2 && String.sub l 0 2 = "  " then scan 2 else None with
    | Some j
      when j + 2 < n && l.[j + 1] = ' ' && l.[j + 2] = ' ' ->
        let label_end =
          let rec e k = if k < n && l.[k] = ' ' then e (k + 1) else k in
          e (j + 1)
        in
        let value = String.sub l label_end (n - label_end) in
        (* trailing " (...)" parenthetical is dim upstream *)
        let label = String.sub l 2 (j - 2) in
        if label = "Limits" then [ dim_span l ]
        else
        let vmain, vparen =
          match
            if label = "Model" || label = "Token usage" then
              String.index_opt value '('
            else None
          with
          | Some k when k > 0 && value.[k - 1] = ' ' ->
              ( String.sub value 0 (k - 1),
                String.sub value (k - 1) (String.length value - k + 1) )
          | _ -> (value, "")
        in
        [ dim_span (String.sub l 0 label_end); span vmain;
          dim_span vparen ]
    | _ -> [ dim_span l ]

let render_cell ?(width = 80) cell =
  let cell = sanitize_cell cell in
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
      wrap_plain ~prefix_style:user_prefix_style ~width user_prefix message @ img
  | Agent_message { text } | Agent_streaming_tail { text } ->
      with_prefix ~prefix_style:agent_prefix_style agent_prefix (Codex_markdown.render ~width:inner text)
  | Reasoning { summary } ->
      wrap_plain ~width agent_prefix summary
      |> List.map (List.map (fun s -> { s with style = dim (italic s.style) }))
  | Exec { command; output; status; _ } ->
      let st =
        match status with
        | Running -> Codex_exec_cell.Running
        | Completed c -> Codex_exec_cell.Completed c
        | Failed c -> Codex_exec_cell.Failed c
      in
      exec_styled ~command ~output ~status:st ~user_shell:false
  | User_shell { command; output; status; _ } ->
      let st =
        match status with
        | Running -> Codex_exec_cell.Running
        | Completed c -> Codex_exec_cell.Completed c
        | Failed c -> Codex_exec_cell.Failed c
      in
      exec_styled ~command ~output ~status:st ~user_shell:true
  | Exec_group { calls } ->
      let active =
        List.exists
          (fun (_, _, status) -> status = Running)
          calls
      in
      [ [ span ~style:(dim default_style) "•";
          span " ";
          span ~style:(bold default_style)
            (if active then "Exploring" else "Explored") ] ]
      @ (calls
         |> List.mapi (fun i (label, value, _status) ->
                let connector =
                  if i = 0 then "  └ " else "    "
                in
                let value_spans =
                  (* Search: query plain, " in " dim, path *)
                  let needle = " in " in
                  let rec find j =
                    if j + 4 > String.length value then None
                    else if String.sub value j 4 = needle
                    then Some j
                    else find (j + 1)
                  in
                  match
                    if label = "Search" then find 0 else None
                  with
                  | Some j ->
                      [ span (String.sub value 0 j);
                        span ~style:(dim default_style) needle;
                        span
                          (String.sub value (j + 4)
                             (String.length value - j - 4)) ]
                  | None -> [ span value ]
                in
                span
                  ~style:
                    (if i = 0 then dim default_style
                     else default_style)
                  connector
                :: span
                     ~style:(fg (Indexed 75) default_style)
                     label
                :: span " " :: value_spans))
      @ [ [ span ~style:(dim default_style)
              "    + Show details" ] ]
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
      wrap_plain ~width agent_prefix
        (if server = "" then tool else server ^ "." ^ tool)
      @ (if output = "" then []
         else
           Codex_exec_cell.truncate_output output
           |> List.map (fun l -> [ span (continuation ^ l) ]))
  | Web_search { query } ->
      wrap_plain ~width agent_prefix ("Searching the web " ^ query)
  | Agent_activity { title; details } ->
      (* multi_agents.rs collab_event: dim bullet, bold
         title, detail rows under a connector *)
      [ [ span ~style:(dim default_style) "\xe2\x80\xa2 ";
          span ~style:(bold default_style) title ] ]
      @ List.concat
          (List.mapi
             (fun i detail ->
               wrap_plain ~width
                 (if i = 0 then "  \xe2\x94\x94 " else "    ")
                 detail)
             details)
  | Approval_decision { label } -> wrap_plain ~width agent_prefix label
  | Interruption_notice _ ->
      [ [ span
            "\xe2\x96\xa0 Conversation interrupted - use /feedback if something went wrong" ] ]
  | Notice { text } ->
      wrap_plain ~prefix_style:agent_prefix_style ~width
        agent_prefix text
  | Warning { text } ->
      (* warnings.rs WarningHistoryCell: "⚠ " prefix,
         bold body, continuation indent (oracle ctrl-t
         frame) *)
      wrap_plain ~prefix_style:(bold default_style) ~width
        "\xe2\x9a\xa0 " text
      |> List.map
           (List.map (fun s -> { s with style = bold s.style }))
  | Session_info { text } ->
      (* session/status card body renders verbatim
         (already indented upstream), no cell prefix *)
      String.split_on_char '\n' text |> List.map session_info_line
  | Final_message_separator -> [ [] ]

(* Detailed transcript presentation (ctrl-t,
   exec_cell/transcript.rs detailed_hyperlink_lines):
   "$ <cmd>" with magenta $, full untruncated output,
   then a result line when a duration is known or the
   exit code is non-zero: green bold check, or red bold
   cross with the code, plus dim " \xc2\xb7 <duration>"
   (utils/elapsed format_duration). Other cells keep
   their display lines (transcript_lines default). *)
let format_duration_ms millis =
  if millis < 1000 then Printf.sprintf "%dms" millis
  else if millis < 60_000 then
    Printf.sprintf "%.2fs" (float_of_int millis /. 1000.0)
  else
    Printf.sprintf "%dm %02ds" (millis / 60_000)
      (millis mod 60_000 / 1000)

let detailed_exec_lines ~command ~output ~status
    ~duration_ms =
  let header =
    span ~style:(fg (Indexed 5) default_style) "$ "
    :: Codex_bash_highlight.highlight_line command
  in
  let output_lines =
    (* raw user-shell output keeps its trailing newline;
       transcript_lines drops the empty tail row *)
    let rec trim_end i =
      if i > 0 && (output.[i - 1] = '\n' || output.[i - 1] = '\r')
      then trim_end (i - 1)
      else i
    in
    let output =
      String.sub output 0 (trim_end (String.length output))
    in
    if output = "" then []
    else
      String.split_on_char '\n' output
      |> List.map (fun l -> [ span l ])
  in
  let exit_code =
    match status with
    | Completed code | Failed code -> Some code
    | Running -> None
  in
  let result =
    match exit_code with
    | Some code when duration_ms <> None || code <> 0 ->
        let mark =
          if code = 0 then
            [ span
                ~style:(bold (fg (Indexed 2) default_style))
                "\xe2\x9c\x93" ]
          else
            [ span
                ~style:(bold (fg (Indexed 1) default_style))
                "\xe2\x9c\x97";
              span (Printf.sprintf " (%d)" code) ]
        in
        [ mark
          @ (match duration_ms with
             | Some millis ->
                 [ span ~style:(dim default_style)
                     (" \xe2\x80\xa2 " ^ format_duration_ms millis) ]
             | None -> []) ]
    | _ -> []
  in
  header :: output_lines @ result

let render_cell_detailed ?(width = 80) cell =
  match sanitize_cell cell with
  | Exec { command; output; status; duration_ms }
  | User_shell { command; output; status; duration_ms } ->
      detailed_exec_lines ~command ~output ~status
        ~duration_ms
  | Reasoning { summary } ->
      (* Live wiring (close round C): the ctrl-t transcript
         presentation of a reasoning cell delegates to the
         pinned history/transcript adjacent state's
         reasoning_transcript_lines (bold header part
         resolved, empty-comment parts dropped); the main
         display arm above is unchanged. *)
      Codex_history_transcript_adjacent_state
      .reasoning_transcript_lines [ summary ]
      |> List.map (fun l ->
             [ span ~style:(dim (italic default_style)) l ])
  | cell -> render_cell ~width cell

(* Collapsed tool activity (transcript_view/turn_details.rs
   ToolGroup, config tui.collapse_turn_details default
   true): adjacent tool cells fold into one disclosure row
   in the main transcript -- single call "▸ Ran <cmd>",
   several successful commands "▸ Ran N commands",
   exploration "▸ Explored files", mixed "▸ Explored
   files · ran N commands", anything else "{count} tool
   calls · {last call}".  Output previews only appear
   when expanded (ctrl-t detailed transcript here; the
   compact 3-line preview is the expanded group's member
   presentation upstream, not the default row).  Patch
   cells break the group (upstream keeps the inline diff
   disclosure), as does any non-tool cell. *)
let is_tool_cell = function
  | Exec _ | Exec_group _ | Mcp_tool_call _ | Web_search _ ->
      true
  | _ -> false

let exec_call_label ~label ~value ~status =
  let running = status = Running in
  let base =
    match label with
    | "Read" ->
        (if running then "Reading " else "Read ") ^ value
    | "Search" ->
        (if running then "Searching for " else "Searched for ")
        ^ value
    | "List" ->
        (if running then "Listing files in "
         else "Listed files in ")
        ^ value
    | _ -> (if running then "Running " else "Ran ") ^ value
  in
  match status with
  | Completed code | Failed code when code <> 0 ->
      Printf.sprintf "%s (exit %d)" base code
  | _ -> base

let tool_call_labels cell =
  match sanitize_cell cell with
  | Exec { command; status; _ } ->
      let label, value =
        match Codex_exec_cell.parsed_label command with
        | Some pair -> pair
        | None -> ("Ran", command)
      in
      [ exec_call_label ~label ~value ~status ]
  | Exec_group { calls } ->
      List.map
        (fun (label, value, status) ->
          exec_call_label ~label ~value ~status)
        calls
  | Mcp_tool_call { server; tool; _ } ->
      [ "Called "
        ^ (if server = "" then tool else server ^ "." ^ tool) ]
  | Web_search { query } ->
      [ if query = "" then "Searched the web"
        else "Searched the web for " ^ query ]
  | _ -> []

(* (count, explored, ran, last_call): explored/ran only
   count exec cells whose calls all exited 0 (upstream
   ToolGroup push); a failed or non-exec call makes the
   summary fall back to the tool-calls label. *)
let tool_group_summary cells =
  let count, explored, ran, last =
    List.fold_left
      (fun (count, explored, ran, _last) cell ->
        let labels = tool_call_labels cell in
        let count = count + List.length labels in
        let last =
          match List.rev labels with
          | l :: _ -> l
          | [] -> _last
        in
        let explored, ran =
          match cell with
          | Exec { command; status; _ }
            when status = Completed 0 ->
              if Codex_exec_cell.parsed_label command <> None
              then (explored + 1, ran)
              else (explored, ran + 1)
          | Exec_group { calls }
            when List.for_all
                   (fun (_, _, status) ->
                     status = Completed 0)
                   calls ->
              (explored + List.length calls, ran)
          | _ -> (explored, ran)
        in
        (count, explored, ran, last))
      (0, 0, 0, "") cells
  in
  let label =
    if count > 1 && explored + ran = count then
      let noun = if ran = 1 then "command" else "commands" in
      match (explored, ran) with
      | 0, _ -> Printf.sprintf "Ran %d %s" ran noun
      | _, 0 -> "Explored files"
      | _ ->
          Printf.sprintf "Explored files \xc2\xb7 ran %d %s"
            ran noun
    else
      let first =
        match String.split_on_char '\n' last with
        | [] -> ""
        | [ line ] -> line
        | line :: _ -> line ^ " \xe2\x80\xa6"
      in
      if count > 1 then
        Printf.sprintf "%d tool calls \xc2\xb7 %s" count first
      else first
  in
  let arrow =
    if
      String.length last >= 6
      && String.sub last 0 6 = "Search"
    then "\xe2\x8c\x95" (* ⌕ *)
    else "\xe2\x96\xb8" (* ▸ *)
  in
  arrow ^ " " ^ label

let render_tool_group ?(width = 80) cells =
  [ [ span ~style:(dim default_style)
        (Codex_text.truncate_to_width
           (tool_group_summary cells) width) ] ]

let render_transcript ?width ?(collapse = true)
    (tr : transcript) =
  let width = match width with Some w -> w | None -> 80 in
  let rec go = function
    | [] -> []
    | cell :: rest when collapse && is_tool_cell cell ->
        let rec span acc = function
          | c :: tl when is_tool_cell c -> span (c :: acc) tl
          | tl -> (List.rev acc, tl)
        in
        let group, rest = span [] (cell :: rest) in
        render_tool_group ~width group @ go rest
    | cell :: rest -> render_cell ~width cell @ go rest
  in
  go tr.committed
  @ (match tr.streaming with
     | None -> []
     | Some cell -> render_cell ~width cell)

let render_plain ?width cell = lines_text (render_cell ?width cell)
