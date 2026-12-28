(* muse-mode frontend renderer: the plugin's own TUI process.
   Personal-assistant surface over one global conversation:
   banner card, 你/Muse labelled transcript, boxed composer,
   memory/goal status footer. ctrl+p toggles the memory panel
   in the footer; ctrl+t toggles thinking display. *)
open Plugin_sdk

let show_thinking = ref true
let show_memory = ref false
let started = ref false

let accent = "167;139;250"
let muted = "150;150;160"
let base = "235;235;240"
let err = "240;100;100"

let memory_summary () =
  let memory = Muse_common.load_memory () in
  Muse_common.memory_text memory

let entry_lines ~width (kind, text) =
  (* plain-language errors: never a bare 429. The plugin's own
     explain_entry runs first; fe_explain_error is idempotent
     (already-explained text passes through). *)
  let text = Waterfall_actions.explain_entry kind text in
  let text = if kind = "error" then fe_explain_error text else text in
  let text = String.trim text in
  if text = "" then []
  else
    match kind with
    | "reasoning" when not !show_thinking -> []
    | _ ->
        let label, fg =
          match kind with
          | "user" -> ("你", accent)
          | "assistant" -> ("Muse", accent)
          | "reasoning" -> ("思考", muted)
          | "tool" -> ("工具", muted)
          | "error" -> ("出错", err)
          | _ -> ("系统", muted)
        in
        let indent = String.make (fe_width label + 2) ' ' in
        let body_width = max 10 (width - fe_width indent) in
        let lines =
          String.split_on_char '\n' text
          |> List.concat_map (fun line ->
                 if line = "" then [ "" ] else fe_wrap body_width line)
        in
        List.mapi
          (fun i line ->
            fe_pad width
              ((if i = 0 then fe_style ~fg ~bold:true (label ^ "  ")
                else indent)
              ^ fe_style ~fg:(if kind = "error" then err else base) line))
          lines
        @ [ "" ]

let banner ~width json =
  let rule = String.concat "" (List.init (max 0 (width - 2)) (fun _ -> "─")) in
  [
    fe_pad width (fe_style ~fg:accent ("╭" ^ rule ^ "╮"));
    fe_pad width
      (fe_style ~fg:accent "│ "
      ^ fe_style ~fg:base ~bold:true "Muse · 个人助理"
      ^ fe_style ~fg:muted
          ("   单一全局对话 · " ^ fe_string "provider" json ^ "/"
         ^ fe_string "model" json));
    fe_pad width
      (fe_style ~fg:accent "│ "
      ^ fe_style ~fg:muted
          "直接说话即可设置：换模型 / 记住这件事 / 设个目标 · /muse-help");
    fe_pad width (fe_style ~fg:accent ("╰" ^ rule ^ "╯"));
    "";
  ]


(* wrapped styled block lines with a hanging indent *)
let block_lines ~width ~fg ?(bold = false) prefix text =
  let indent = String.make (fe_width prefix) ' ' in
  let body = max 10 (width - fe_width prefix) in
  String.split_on_char '\n' text
  |> List.concat_map (fun line ->
         if line = "" then [ "" ] else fe_wrap body line)
  |> List.mapi (fun i line ->
         fe_pad width
           (fe_style ~fg ~bold:(bold && i = 0)
              ((if i = 0 then prefix else indent) ^ line)))

let goal_lines ~width json =
  match fe_goal json with
  | None -> []
  | Some goal ->
      let status =
        match goal.status with
        | "active" -> "进行中"
        | "paused" -> "已暂停"
        | "complete" -> "已完成"
        | other -> other
      in
      block_lines ~width ~fg:accent "🎯 目标 "
        (Printf.sprintf "（%s · 轮次 %d/%d）%s" status goal.rounds
           goal.max_rounds goal.objective)
      @
      if goal.reason = "" then []
      else block_lines ~width ~fg:muted "   " goal.reason

let agent_strip json =
  let agents =
    fe_agents json |> List.filter (fun (a : fe_agent) -> a.mode <> "subagent")
  in
  match agents with
  | [] -> fe_string "agent" json
  | _ ->
      "agent "
      ^ String.concat " "
          (List.map
             (fun (a : fe_agent) ->
               (if a.current then "●" else "○") ^ a.id)
             agents)

let answer_text (field : fe_field) =
  match field.answer with
  | "" | "(required)" | "(not answered)" | "(none)" ->
      if field.required then "（必填，未答）" else "（未答）"
  | answer -> answer

(* question form block; returns lines and cursor (row, col) in it *)
let question_block ~width (q : fe_question) =
  let title =
    block_lines ~width ~fg:accent ~bold:true "❓ "
      (if q.title = "" then "需要你确认" else q.title)
  in
  let tabs =
    if q.single || List.length q.fields <= 1 then []
    else
      [
        fe_pad width
          (fe_style ~fg:muted
             ("  "
             ^ String.concat "  "
                 (List.mapi
                    (fun i (f : fe_field) ->
                      (if i = q.tab then "› " else "  ") ^ f.label)
                    q.fields
                 @ [ (if q.review then "› " else "  ") ^ "提交" ])));
      ]
  in
  let error_lines =
    if q.error = "" then []
    else
      block_lines ~width ~fg:err "⚠ "
        (if fe_looks_like_error q.error then fe_explain_error q.error
         else q.error)
  in
  let hint =
    [
      fe_pad width
        (fe_style ~fg:muted
           "  ↑↓ 选择 · 数字直选 · enter 确认 · tab 下一题 · esc 取消");
    ]
  in
  if q.review then
    let rows =
      List.concat_map
        (fun (f : fe_field) ->
          block_lines ~width ~fg:base "  " (f.label ^ "：" ^ answer_text f))
        q.fields
      @ [ fe_pad width (fe_style ~fg:accent ~bold:true "› 提交确认") ]
    in
    let lines = title @ tabs @ rows @ error_lines @ hint in
    (lines, (List.length title + List.length tabs + List.length rows - 1, 2))
  else
    match List.nth_opt q.fields q.tab with
    | None -> (title @ tabs @ error_lines @ hint, (0, 2))
    | Some field ->
        let label =
          block_lines ~width ~fg:base ~bold:true "  "
            (field.label ^ if field.required then "（必填）" else "")
        in
        let description =
          if field.description = "" then []
          else block_lines ~width ~fg:muted "  " field.description
        in
        let textual =
          field.type_ = "number" || field.type_ = "integer"
          || (field.type_ = "string" && field.options = [])
          || field.type_ = "external"
        in
        let head = title @ tabs @ label @ description in
        if textual then
          let text_line =
            fe_pad width
              (fe_style ~fg:accent "┃ " ^ fe_truncate (width - 2) q.text)
          in
          ( head @ [ text_line ] @ error_lines @ hint,
            (List.length head, 2 + fe_width q.text) )
        else
          let rows =
            List.mapi
              (fun i (opt : fe_option) ->
                let marker = if i = q.selected then "› " else "  " in
                let box =
                  if field.type_ = "multiselect" then
                    if opt.checked then "[x] " else "[ ] "
                  else ""
                in
                let text =
                  Printf.sprintf "%d. %s%s%s" (i + 1) box opt.label
                    (if opt.description = "" then ""
                     else " - " ^ opt.description)
                in
                fe_pad width
                  (fe_style
                     ~fg:(if i = q.selected then accent else base)
                     ~bold:(i = q.selected)
                     (marker ^ fe_truncate (width - 2) text)))
              field.options
          in
          let custom_row, custom_cursor =
            if not field.custom then ([], None)
            else if q.editing then
              ( [
                  fe_pad width
                    (fe_style ~fg:accent "┃ "
                    ^ fe_truncate (width - 2) q.text);
                ],
                Some (2 + fe_width q.text) )
            else
              let i = List.length field.options in
              ( [
                  fe_pad width
                    (fe_style
                       ~fg:(if i = q.selected then accent else muted)
                       ~bold:(i = q.selected)
                       ((if i = q.selected then "› " else "  ")
                       ^ "自定义回答…"));
                ],
                None )
          in
          let cursor_row =
            List.length head
            + min q.selected (max 0 (List.length rows + List.length custom_row - 1))
          in
          let cursor_col =
            match custom_cursor with Some col -> col | None -> 2
          in
          (head @ rows @ custom_row @ error_lines @ hint, (cursor_row, cursor_col))

let approval_block ~width (a : fe_approval) =
  let label = function
    | "Allow once" -> "允许一次"
    | "Always allow" -> "总是允许"
    | "Reject" -> "拒绝"
    | "Confirm" -> "确认"
    | "Cancel" -> "取消"
    | other -> other
  in
  let head =
    block_lines ~width ~fg:accent ~bold:true "🔐 需要授权 "
      a.action
    @ List.concat_map (block_lines ~width ~fg:muted "  ") a.resources
    @ (if a.message = "" then []
       else block_lines ~width ~fg:base "  " a.message)
    @ List.concat_map (block_lines ~width ~fg:muted "  ") a.always_lines
    @
    if a.reject_message = "" then []
    else block_lines ~width ~fg:base "  " a.reject_message
  in
  let rows =
    List.mapi
      (fun i option ->
        fe_pad width
          (fe_style
             ~fg:(if i = a.selected then accent else base)
             ~bold:(i = a.selected)
             ((if i = a.selected then "› " else "  ")
             ^ string_of_int (i + 1) ^ ". " ^ label option)))
      a.options
  in
  let hint =
    [
      fe_pad width
        (fe_style ~fg:muted "  ↑↓ 选择 · enter 确认 · esc 拒绝");
    ]
  in
  ( head @ rows @ hint,
    (List.length head + min a.selected (max 0 (List.length rows - 1)), 2) )

let render json =
  let width = max 20 (fe_int "width" json) in
  if fe_bool "reset" json then started := false;
  let header = if !started then [] else (started := true; banner ~width json) in
  let settled =
    header
    @ List.concat_map (entry_lines ~width) (fe_entries "settled" json)
  in
  let live =
    List.concat_map (entry_lines ~width) (fe_entries "live" json)
  in
  let running = fe_bool "running" json in
  let now =
    match Json.find "now" json with
    | Some (Json.Number n) -> float_of_string_opt n |> Option.value ~default:0.
    | _ -> 0.
  in
  let spinner =
    [| "⠋"; "⠙"; "⠹"; "⠸"; "⠼"; "⠴"; "⠦"; "⠧"; "⠇"; "⠏" |].(
      int_of_float (now *. 10.) mod 10)
  in
  let working =
    if running then
      [ fe_pad width (fe_style ~fg:accent (spinner ^ " Muse 工作中… esc 中断")) ]
    else []
  in
  let memory_panel =
    if !show_memory then
      String.split_on_char '\n' (memory_summary ())
      |> List.filteri (fun i _ -> i < 6)
      |> List.map (fun line ->
             fe_pad width
               (fe_style ~fg:muted ("  " ^ fe_truncate (width - 2) line)))
    else []
  in
  let input = fe_string "input" json in
  let cursor = fe_int "cursor" json in
  let inner = max 10 (width - 4) in
  let flat =
    String.map (fun c -> if c = '\n' || c = '\r' then ' ' else c) input
  in
  let shown, cursor_col =
    if input = "" then ("", 4)
    else if fe_width flat <= inner then (flat, 4 + fe_width (String.sub flat 0 (min (String.length flat) cursor)))
    else
      let tail =
        let chars = fe_codepoints flat in
        let rec drop n = function
          | [] -> []
          | _ :: rest when n > 0 -> drop (n - 1) rest
          | xs -> xs
        in
        drop (max 0 (List.length chars - inner)) chars
        |> List.map snd |> String.concat ""
      in
      (tail, 4 + fe_width tail)
  in
  let composer =
    [
      fe_pad width (fe_style ~fg:accent ("╭" ^ String.concat "" (List.init (max 0 (width - 2)) (fun _ -> "─")) ^ "╮"));
      fe_pad width
        (fe_style ~fg:accent "│ "
        ^ (if input = "" then
             fe_style ~fg:muted "和 Muse 说点什么…（/ 命令，esc 中断）"
           else shown));
      fe_pad width (fe_style ~fg:accent ("╰" ^ String.concat "" (List.init (max 0 (width - 2)) (fun _ -> "─")) ^ "╯"));
    ]
  in
  let notice = fe_string "notice" json in
  let notice_is_error = notice <> "" && fe_looks_like_error notice in
  let notice_lines =
    if notice_is_error then
      block_lines ~width ~fg:err "" (fe_explain_error notice)
    else []
  in
  let pending = fe_int "pending" json in
  let goal = goal_lines ~width json in
  let blocker, blocker_cursor =
    match (fe_approval json, fe_question json) with
    | Some approval, _ ->
        let lines, cursor = approval_block ~width approval in
        (lines, Some cursor)
    | None, Some question ->
        let lines, cursor = question_block ~width question in
        (lines, Some cursor)
    | None, None -> ([], None)
  in
  let middle = if blocker <> [] then blocker else composer in
  let status =
    String.concat " · "
      ((if fe_bool "exitArmed" json then [ "再按 ctrl+c 退出" ]
        else if notice <> "" && not notice_is_error then [ notice ]
        else if pending > 0 then [ string_of_int pending ^ " 条排队" ]
        else [])
      @ [
          "muse";
          fe_string "provider" json ^ "/" ^ fe_string "model" json;
          agent_strip json;
          fe_string "tokens" json;
          "ctrl+p 记忆";
          "/opencode 切回";
        ])
  in
  let prefix = working @ goal @ notice_lines @ memory_panel in
  let footer =
    prefix @ middle
    @ [ fe_pad width (fe_style ~fg:muted (fe_truncate width status)) ]
  in
  let cursor_row, cursor_col =
    match blocker_cursor with
    | Some (row, col) -> (List.length prefix + row, col)
    | None -> (List.length prefix + 1, cursor_col)
  in
  { settled; live; footer; cursor_row; cursor_col }

let () =
  Waterfall_actions.enter_mode "muse";
  serve_frontend_blockers ~name:"muse" ~exit_slashes:[ "opencode" ]
    ~keys:[ "ctrl+p"; "ctrl+t" ] ~render
    ~session_id:Muse_common.global_session_id ~global_session:true
    ~title:"Muse"
    ~on_context:(Waterfall_actions.handle_context ~mode:"muse")
    ~on_command:(Waterfall_actions.handle_command ~mode:"muse")
    ~on_tool:(Waterfall_actions.handle_tool ~mode:"muse")
    ~on_header:(Waterfall_actions.handle_header ~mode:"muse")
    ~on_cleanup:Waterfall_actions.leave_mode
    ~on_key:(fun key _ ->
      (match key with
       | "ctrl+p" -> show_memory := not !show_memory
       | "ctrl+t" -> show_thinking := not !show_thinking
       | _ -> ());
      "repaint")
    ()
