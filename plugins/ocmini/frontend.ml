(* ocmini frontend renderer: the plugin's own TUI process.
   Waterfall scrollback, single-line horizontally-scrolling
   composer, Working yoyo, info line last at the bottom.
   ctrl+t toggles thinking display for subsequent entries. *)
open Plugin_sdk

let show_thinking = ref true
let started = ref false

let muted = "138;138;138"
let base = "230;230;230"
let err = "240;100;100"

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
        let body, fg =
          match kind with
          | "user" -> ("› " ^ text, base)
          | "reasoning" ->
              ( (if String.length text >= 9
                    && String.sub text 0 9 = "Thinking:"
                 then text
                 else "Thinking: " ^ text),
                muted )
          | "error" -> (text, err)
          | "tool" | "system" | "summary" -> (text, muted)
          | _ -> (text, base)
        in
        String.split_on_char '\n' body
        |> List.concat_map (fun line ->
               if line = "" then [ "" ]
               else
                 fe_wrap width line
                 |> List.map (fun l -> fe_pad width (fe_style ~fg l)))

let input_window ~width input cursor =
  let chars = fe_codepoints input in
  let flat =
    List.map
      (fun (cp, ch) -> if cp = 10 || cp = 13 then "⏎" else ch)
      chars
  in
  let arr = Array.of_list flat in
  let count = Array.length arr in
  let cursor = max 0 (min count cursor) in
  let widths = Array.map fe_width arr in
  let prefix = Array.make (count + 1) 0 in
  for i = 0 to count - 1 do
    prefix.(i + 1) <- prefix.(i) + widths.(i)
  done;
  let avail = max 1 (width - 2) in
  if prefix.(count) <= avail then
    (String.concat "" flat, 2 + prefix.(cursor))
  else begin
    let budget = max 1 (avail - 1) in
    let lo = ref cursor in
    while !lo > 0 && prefix.(cursor) - prefix.(!lo - 1) <= budget do
      decr lo
    done;
    let hi = ref cursor in
    while !hi < count && prefix.(!hi + 1) - prefix.(!lo) <= budget do
      incr hi
    done;
    ( Array.sub arr !lo (!hi - !lo) |> Array.to_list
      |> String.concat "",
      2 + (prefix.(cursor) - prefix.(!lo)) )
  end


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
      block_lines ~width ~fg:base "Goal "
        (Printf.sprintf "(%s · round %d/%d) %s" goal.status goal.rounds
           goal.max_rounds goal.objective)
      @
      if goal.reason = "" then []
      else block_lines ~width ~fg:muted "  " goal.reason

let agent_strip json =
  let agents =
    fe_agents json |> List.filter (fun (a : fe_agent) -> a.mode <> "subagent")
  in
  match agents with
  | [] -> fe_string "agent" json
  | _ ->
      String.concat " "
        (List.map
           (fun (a : fe_agent) -> (if a.current then "●" else "○") ^ a.id)
           agents)

let answer_text (field : fe_field) =
  match field.answer with
  | "" | "(required)" | "(not answered)" | "(none)" ->
      if field.required then "(required, not answered)" else "(not answered)"
  | answer -> answer

(* question form block; returns lines and cursor (row, col) in it *)
let question_block ~width (q : fe_question) =
  let title =
    if q.title = "" then []
    else block_lines ~width ~fg:base ~bold:true "" q.title
  in
  let tabs =
    if q.single || List.length q.fields <= 1 then []
    else
      [
        fe_pad width
          (fe_style ~fg:muted
             (String.concat "  "
                (List.mapi
                   (fun i (f : fe_field) ->
                     (if i = q.tab then "› " else "  ") ^ f.label)
                   q.fields
                @ [ (if q.review then "› " else "  ") ^ "Submit" ])));
      ]
  in
  let error_lines =
    if q.error = "" then []
    else
      block_lines ~width ~fg:err ""
        (if fe_looks_like_error q.error then fe_explain_error q.error
         else q.error)
  in
  let hint =
    [
      fe_pad width
        (fe_style ~fg:muted
           "↑↓ select · number picks · enter confirm · tab next · esc cancel");
    ]
  in
  if q.review then
    let rows =
      List.concat_map
        (fun (f : fe_field) ->
          block_lines ~width ~fg:base "  " (f.label ^ ": " ^ answer_text f))
        q.fields
      @ [ fe_pad width (fe_style ~fg:base ~bold:true "› Submit") ]
    in
    let lines = title @ tabs @ rows @ error_lines @ hint in
    (lines, (List.length title + List.length tabs + List.length rows - 1, 2))
  else
    match List.nth_opt q.fields q.tab with
    | None -> (title @ tabs @ error_lines @ hint, (0, 2))
    | Some field ->
        let label =
          block_lines ~width ~fg:base ~bold:true ""
            (field.label ^ if field.required then " (required)" else "")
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
            fe_pad width ("┃ " ^ fe_truncate (width - 2) q.text)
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
                     ~fg:(if i = q.selected then base else muted)
                     ~bold:(i = q.selected)
                     (marker ^ fe_truncate (width - 2) text)))
              field.options
          in
          let custom_row, custom_cursor =
            if not field.custom then ([], None)
            else if q.editing then
              ( [ fe_pad width ("┃ " ^ fe_truncate (width - 2) q.text) ],
                Some (2 + fe_width q.text) )
            else
              let i = List.length field.options in
              ( [
                  fe_pad width
                    (fe_style ~fg:muted ~bold:(i = q.selected)
                       ((if i = q.selected then "› " else "  ")
                       ^ "Type your own answer"));
                ],
                None )
          in
          let cursor_row =
            List.length head
            + min q.selected
                (max 0 (List.length rows + List.length custom_row - 1))
          in
          let cursor_col =
            match custom_cursor with Some col -> col | None -> 2
          in
          ( head @ rows @ custom_row @ error_lines @ hint,
            (cursor_row, cursor_col) )

let approval_block ~width (a : fe_approval) =
  let head =
    block_lines ~width ~fg:base ~bold:true ""
      ("Permission required: " ^ a.action)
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
             ~fg:(if i = a.selected then base else muted)
             ~bold:(i = a.selected)
             ((if i = a.selected then "› " else "  ")
             ^ string_of_int (i + 1) ^ ". " ^ option)))
      a.options
  in
  let hint =
    [
      fe_pad width
        (fe_style ~fg:muted "↑↓ select · enter confirm · esc reject");
    ]
  in
  ( head @ rows @ hint,
    (List.length head + min a.selected (max 0 (List.length rows - 1)), 2) )

let render json =
  let width = max 20 (fe_int "width" json) in
  let reset = fe_bool "reset" json in
  if reset then started := false;
  let header =
    if !started then []
    else begin
      started := true;
      [
        fe_pad width
          (fe_style ~fg:muted
             "mini · 单一全局对话 · /opencode 切回 · ctrl+t thinking");
      ]
    end
  in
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
  let working =
    if running then
      let dots = [| "."; ".."; "..."; ".." |].(int_of_float (now *. 3.) mod 4) in
      [ fe_pad width (fe_style ~fg:muted ("Working" ^ dots)) ]
    else []
  in
  let input = fe_string "input" json in
  let cursor = fe_int "cursor" json in
  let input_line, cursor_col =
    if input = "" then
      ( fe_pad width
          ("> "
          ^ fe_style ~fg:muted
              "Ask anything, / for commands, or say 切换到 ember 模型 / 帮助…"),
        2 )
    else
      let shown, col = input_window ~width input cursor in
      (fe_pad width ("> " ^ shown), col)
  in
  let notice = fe_string "notice" json in
  let notice_is_error = notice <> "" && fe_looks_like_error notice in
  let notice_lines =
    if notice_is_error then
      block_lines ~width ~fg:err "" (fe_explain_error notice)
    else []
  in
  let pending = fe_int "pending" json in
  let model =
    let provider = fe_string "provider" json in
    let model = fe_string "model" json in
    let variant = fe_string "variant" json in
    (if provider = "" then model else provider ^ "/" ^ model)
    ^ if variant = "" then "" else "#" ^ variant
  in
  let info =
    String.concat " · "
      ((if fe_bool "exitArmed" json then [ "Press ctrl+c again to exit" ]
        else if notice <> "" && not notice_is_error then [ notice ]
        else if pending > 0 then [ string_of_int pending ^ " pending" ]
        else [])
      @ (if fe_bool "shell" json then [ "Shell" ] else [])
      @ [ model; agent_strip json; fe_string "directory" json;
          fe_string "tokens" json ])
  in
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
  let prefix = working @ goal @ notice_lines in
  let middle = if blocker <> [] then blocker else [ input_line ] in
  let footer =
    prefix @ middle
    @ [ fe_pad width (fe_style ~fg:muted (fe_truncate width info)) ]
  in
  let cursor_row, cursor_col =
    match blocker_cursor with
    | Some (row, col) -> (List.length prefix + row, col)
    | None -> (List.length prefix, cursor_col)
  in
  { settled; live; footer; cursor_row; cursor_col }

let () =
  Waterfall_actions.enter_mode "mini";
  serve_frontend_blockers ~name:"mini" ~exit_slashes:[ "opencode" ]
    ~keys:[ "ctrl+t" ] ~render
    ~session_id:"ses_ocmini" ~title:"ocmini"
    ~on_context:(Waterfall_actions.handle_context ~mode:"mini")
    ~on_command:(Waterfall_actions.handle_command ~mode:"mini")
    ~on_tool:(Waterfall_actions.handle_tool ~mode:"mini")
    ~on_header:(Waterfall_actions.handle_header ~mode:"mini")
    ~on_cleanup:Waterfall_actions.leave_mode
    ~on_key:(fun key _ ->
      if key = "ctrl+t" then show_thinking := not !show_thinking;
      "repaint")
    ()
