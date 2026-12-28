(* Waterfall frontend decision logic, shared by the ocmini,
   muse-mode and codex-skin frontend processes (this file is
   copied into each plugin package at build/package time; the
   single source lives in plugins/ocmini).

   The host sends a live state snapshot with every command/tool
   request and executes the generic core action this module
   returns. Slash parsing (Ocmini_cmd), fuzzy model matching,
   settings-tool validation, muse memory/status/help text and
   plain-language error explanation (Ocmini_error) are all
   plugin-side; no muse/mini logic lives in the host. *)

let str_field name json =
  match Json.find name json with
  | Some (Json.String value) -> value
  | _ -> ""

let opt_field name json =
  match Json.find name json with
  | Some (Json.String value) when value <> "" -> Some value
  | _ -> None

let int_field name json =
  match Json.find name json with
  | Some (Json.Number n) -> int_of_string_opt n |> Option.value ~default:0
  | _ -> 0

let bool_field name json = Json.find name json = Some (Json.Bool true)

let state_of json =
  match Json.find "state" json with Some state -> state | None -> json

type model = {
  provider_id : string;
  model_id : string;
  name : string;
  variants : string list;
}

let models_of state =
  match Json.find "models" state with
  | Some (Json.Array items) ->
      List.filter_map
        (function
          | Json.Object _ as item ->
              Some
                {
                  provider_id = str_field "provider" item;
                  model_id = str_field "id" item;
                  name = str_field "name" item;
                  variants =
                    (match Json.find "variants" item with
                     | Some (Json.Array variants) ->
                         List.filter_map
                           (function
                             | Json.String v -> Some v | _ -> None)
                           variants
                     | _ -> []);
                }
          | _ -> None)
        items
  | _ -> []

let agents_of state =
  match Json.find "agents" state with
  | Some (Json.Array items) ->
      List.filter_map
        (function Json.String id -> Some id | _ -> None)
        items
  | _ -> []

let strings_of name state =
  match Json.find name state with
  | Some (Json.Array items) ->
      List.filter_map
        (function Json.String value -> Some value | _ -> None)
        items
  | _ -> []

(* --- shared on/off state files (server context hooks read
   these; frontends write them on entry/cleanup/mode switch) --- *)

let home_dir () = Option.value (Sys.getenv_opt "HOME") ~default:"."

let write_ocmini_on on =
  let path =
    Filename.concat (home_dir ()) ".config/opencode/ocmini-mode.json"
  in
  Muse_common.mkdir_p (Filename.dirname path);
  try
    let oc = open_out path in
    output_string oc
      (Json.to_string
         (Json.Object
            [ ("on", Json.Bool on); ("session", Json.String "ses_ocmini") ]));
    close_out oc
  with _ -> ()

let read_ocmini_on () =
  try
    let path =
      Filename.concat (home_dir ()) ".config/opencode/ocmini-mode.json"
    in
    let ic = open_in path in
    let text = really_input_string ic (in_channel_length ic) in
    close_in ic;
    match Json.parse text with
    | Ok json -> Json.find "on" json = Some (Json.Bool true)
    | Error _ -> false
  with _ -> false

(* Entering a waterfall frontend: exactly one of ocmini/muse
   instruction layers is live. Codex is a waterfall frontend
   for settings purposes (ocmini layer; its own server hook
   may replace the prompt). *)
let enter_mode mode =
  match mode with
  | "muse" ->
      Muse_common.write_on true;
      write_ocmini_on false
  | _ ->
      write_ocmini_on true;
      Muse_common.write_on false

let leave_mode () =
  write_ocmini_on false;
  Muse_common.write_on false

(* --- action constructors --- *)

let action fields = Json.Object [ ("action", Json.Object fields) ]

let prompt_action = action [ ("kind", Json.String "prompt") ]

let notice text =
  action [ ("kind", Json.String "notice"); ("text", Json.String text) ]

let host op fields =
  action
    ([ ("kind", Json.String "host"); ("op", Json.String op) ] @ fields)

let host_arg op key value = host op [ (key, Json.String value) ]

let expand_dir raw =
  let raw = String.trim raw in
  if raw = "~" then Option.value (Sys.getenv_opt "HOME") ~default:raw
  else if String.length raw > 2 && String.sub raw 0 2 = "~/" then
    Filename.concat
      (Option.value (Sys.getenv_opt "HOME") ~default:"~")
      (String.sub raw 2 (String.length raw - 2))
  else raw

let dir_error dir =
  try
    if Sys.is_directory dir then None
    else Some (Printf.sprintf "chdir %s: Not a directory" dir)
  with Sys_error _ ->
    Some (Printf.sprintf "chdir %s: No such file or directory" dir)

let switch_dir_action raw =
  let dir = expand_dir raw in
  match dir_error dir with
  | Some message -> notice (Ocmini_error.explain message)
  | None -> host_arg "switch_dir" "path" dir

let muse_status_now state =
  Muse_common.status_text_full ~provider:(str_field "provider" state)
    ~model:(str_field "model" state)
    ~variant:(opt_field "variant" state)
    ~agent:(str_field "agent" state)
    ~directory:(str_field "directory" state)
    ~session_id:(str_field "sessionID" state)
    ~messages:(int_field "messages" state)
    ~goal:
      (match opt_field "goalText" state with
       | Some text ->
           Some
             (text
             ^ Printf.sprintf "（轮次 %d/%d）" (int_field "goalRounds" state)
                 (int_field "goalMaxRounds" state))
       | None -> None)
    (Muse_common.load_memory ())

let muse_settings_text state =
  let memory = Muse_common.load_memory () in
  Printf.sprintf
    "Muse 设置（直接对话即可改）\n\
     模型 %s/%s%s · agent %s\n\
     目录 %s\n\
     思考 %s · 工具行 %s · 记忆 %s"
    (str_field "provider" state) (str_field "model" state)
    (match opt_field "variant" state with
     | Some v -> "#" ^ v
     | None -> "")
    (str_field "agent" state) (str_field "directory" state)
    (if bool_field "thinking" state then "显示" else "隐藏")
    (if bool_field "toolsDisplay" state then "显示" else "隐藏")
    (if Muse_common.memory_loaded memory then "已载入" else "未载入")

let reset_notice mode =
  if mode = "muse" then
    "Muse 已清空重开：旧对话已归档，仍是同一个全局对话（模型/agent/目录/记忆不变）。"
  else "已清空重开：旧对话已归档，仍是同一个对话（模型/agent/目录不变）。"

(* --- slash command decision --- *)

let handle_command ~mode json =
  let state = state_of json in
  let text = str_field "text" json in
  let muse = mode = "muse" in
  match Ocmini_cmd.parse text with
  | Ocmini_cmd.Prompt _ -> prompt_action
  | Ocmini_cmd.Exit ->
      leave_mode ();
      action [ ("kind", Json.String "exit") ]
  | Ocmini_cmd.Mode_switch target ->
      (match target with
       | "opencode" -> leave_mode ()
       | other -> enter_mode other);
      action
        [ ("kind", Json.String "mode"); ("mode", Json.String target) ]
  | Ocmini_cmd.Help ->
      notice
        (if muse then Muse_common.help_text else Ocmini_cmd.help_text)
  | Ocmini_cmd.Muse_help -> notice Muse_common.help_text
  | Ocmini_cmd.Muse_status -> notice (muse_status_now state)
  | Ocmini_cmd.Muse_memory ->
      notice (Muse_common.memory_text (Muse_common.load_memory ()))
  | Ocmini_cmd.Muse_remember text -> (
      match Muse_common.remember text with
      | Ok path -> notice ("已记入记忆：" ^ path)
      | Error message -> notice (Ocmini_error.explain message))
  | Ocmini_cmd.Muse_goals ->
      notice
        (match opt_field "goalText" state with
         | Some text ->
             "当前目标：" ^ text
             ^ Printf.sprintf "（轮次 %d/%d）" (int_field "goalRounds" state)
                 (int_field "goalMaxRounds" state)
         | None ->
             "当前没有目标。直接说「设置目标 <目标>」或 /goal <目标> 设定，muse 会跟踪到完成。")
  | Ocmini_cmd.Muse_settings -> notice (muse_settings_text state)
  | Ocmini_cmd.Muse_clear ->
      host "reset"
        [
          ("notice", Json.String (reset_notice "muse"));
          ( "runningNotice",
            Json.String
              "本轮结束后清空重开（旧对话归档，仍是同一全局对话）。" );
        ]
  | Ocmini_cmd.Status ->
      notice
        (Printf.sprintf "模型 %s/%s · agent %s · 目录 %s"
           (str_field "provider" state) (str_field "model" state)
           (str_field "agent" state) (str_field "directory" state))
  | Ocmini_cmd.New_session ->
      host "reset"
        [
          ("notice", Json.String (reset_notice mode));
          ( "runningNotice",
            Json.String "本轮结束后清空重开（旧对话归档）。" );
        ]
  | Ocmini_cmd.Compact -> host "compact" []
  | Ocmini_cmd.Switch_model query -> (
      let candidates =
        List.map
          (fun m ->
            {
              Ocmini_cmd.provider_id = m.provider_id;
              model_id = m.model_id;
              name = m.name;
            })
          (models_of state)
      in
      match
        Ocmini_cmd.match_model
          ~current_provider:(str_field "provider" state)
          query candidates
      with
      | None ->
          notice (Ocmini_error.explain ("model not found: " ^ query))
      | Some c ->
          host "switch_model"
            [
              ("provider", Json.String c.Ocmini_cmd.provider_id);
              ("model", Json.String c.Ocmini_cmd.model_id);
              ("name", Json.String c.Ocmini_cmd.name);
            ])
  | Ocmini_cmd.Switch_agent name ->
      let ids = agents_of state in
      if List.mem name ids then host_arg "switch_agent" "name" name
      else
        notice
          (Ocmini_error.explain
             ("agent not found: " ^ name ^ "（可用："
             ^ String.concat ", " ids ^ "）"))
  | Ocmini_cmd.Switch_variant name ->
      let variant =
        if
          List.mem (String.lowercase_ascii name)
            [ "default"; "默认"; "none"; "无" ]
        then None
        else Some name
      in
      host "switch_variant"
        [
          ( "variant",
            match variant with
            | Some v -> Json.String v
            | None -> Json.Null );
        ]
  | Ocmini_cmd.List_models ->
      let lines =
        List.map
          (fun m ->
            Printf.sprintf "%s/%s（%s）" m.provider_id m.model_id m.name)
          (models_of state)
      in
      notice
        ("可用模型（实时 catalog，切换到 <名字>模型 即可）：\n"
        ^ String.concat "\n" lines)
  | Ocmini_cmd.List_agents ->
      notice
        ("可用 agent（切换到 <名字> agent 即可）："
        ^ String.concat ", " (agents_of state))
  | Ocmini_cmd.Set_thinking on ->
      host "set_thinking" [ ("enabled", Json.Bool on) ]
  | Ocmini_cmd.Set_tools on ->
      host "set_tools" [ ("enabled", Json.Bool on) ]
  | Ocmini_cmd.Goal_set objective ->
      host_arg "goal_submit" "text" ("/goal " ^ objective)
  | Ocmini_cmd.Goal_view ->
      notice
        (if not (bool_field "goalEnabled" state) then
           "goal 插件未启用（config 中被移除）"
         else
           match opt_field "goalText" state with
           | Some text ->
               text
               ^ Printf.sprintf "\n轮次 %d/%d" (int_field "goalRounds" state)
                   (int_field "goalMaxRounds" state)
           | None -> "当前没有目标。说「设置目标 <目标>」或 /goal <目标> 设定。")
  | Ocmini_cmd.Goal_pause -> host_arg "goal_submit" "text" "/goal pause"
  | Ocmini_cmd.Goal_resume ->
      host_arg "goal_submit" "text" "/goal resume"
  | Ocmini_cmd.Goal_clear -> host_arg "goal_submit" "text" "/goal clear"
  | Ocmini_cmd.Rename_session title -> host_arg "rename" "title" title
  | Ocmini_cmd.Undo -> host "undo" []
  | Ocmini_cmd.Redo -> host "redo" []
  | Ocmini_cmd.Copy_last -> host "copy_last" []
  | Ocmini_cmd.Export_session -> host "export" []
  | Ocmini_cmd.Timeline -> host "timeline" []
  | Ocmini_cmd.Find_in_session query -> host_arg "find" "query" query
  | Ocmini_cmd.Usage -> host "usage" []
  | Ocmini_cmd.List_mcps -> host "list_mcps" []
  | Ocmini_cmd.List_plugins -> host "list_plugins" []
  | Ocmini_cmd.List_skills -> host "list_skills" []
  | Ocmini_cmd.List_themes ->
      notice
        ("主题（occ TUI 用；ocmini 瀑布流固定 default）：\n"
        ^ String.concat ", " (strings_of "themes" state))
  | Ocmini_cmd.Switch_theme name ->
      if List.mem name (strings_of "themes" state) then
        notice
          ("主题 " ^ name
         ^ " 已记录；ocmini 瀑布流固定 default 配色，occ TUI 中生效")
      else notice (Ocmini_error.explain ("theme not found: " ^ name))
  | Ocmini_cmd.Connect target ->
      let connected = strings_of "connected" state in
      notice
        (Printf.sprintf
           "已连接：%s%s\n\
            连接新 provider 用 occ 的 /connect 或 opencode auth login（需要交互式登录流程，ocmini 不代填凭据）"
           (if connected = [] then "(无)"
            else String.concat ", " connected)
           (match target with
            | Some t -> "\n目标：" ^ t
            | None -> ""))
  | Ocmini_cmd.Diff -> host "diff" []
  | Ocmini_cmd.Todo -> host "todo" []
  | Ocmini_cmd.Jobs -> host "jobs" []
  | Ocmini_cmd.Subagents -> host "subagents" []
  | Ocmini_cmd.Worktrees -> host "worktrees" []
  | Ocmini_cmd.Settings -> host "settings" []
  | Ocmini_cmd.Editor -> host "editor" []
  | Ocmini_cmd.Clear_screen -> host "clear_screen" []
  | Ocmini_cmd.Reload_config ->
      notice
        "配置在每轮请求时按目录重新解析（config entries 热更新）；改完 config 直接发下一条即可"
  | Ocmini_cmd.Debug_info ->
      notice
        (Printf.sprintf
           "session %s\nmodel %s/%s\nagent %s\ndirectory %s\nmessages %d"
           (str_field "sessionID" state) (str_field "provider" state)
           (str_field "model" state) (str_field "agent" state)
           (str_field "directory" state) (int_field "messages" state))
  | Ocmini_cmd.Btw question -> host_arg "btw" "question" question
  | Ocmini_cmd.Switch_dir raw -> switch_dir_action raw

(* --- dialogue settings tool decision --- *)

let tool_result text = Json.Object [ ("result", Json.String text) ]
let tool_error text = Json.Object [ ("error", Json.String text) ]

let tool_host op fields receipt =
  Json.Object
    [
      ( "action",
        Json.Object
          ([ ("op", Json.String op); ("receipt", Json.String receipt) ]
          @ fields) );
    ]

let goal_tool_action state input ~muse_goals =
  let action_name = opt_field "action" input in
  if not (bool_field "goalEnabled" state) then
    tool_error "Goal is not enabled in this config."
  else
    match action_name with
    | None when muse_goals ->
        tool_result
          (match opt_field "goalText" state with
           | Some text ->
               "Current goal: " ^ text
               ^ Printf.sprintf "（轮次 %d/%d）"
                   (int_field "goalRounds" state)
                   (int_field "goalMaxRounds" state)
           | None -> "No goal is set for this global conversation.")
    | None -> tool_error "goal requires an action"
    | Some "view" ->
        tool_result
          (match opt_field "goalText" state with
           | Some text ->
               text
               ^ Printf.sprintf "\nrounds %d/%d"
                   (int_field "goalRounds" state)
                   (int_field "goalMaxRounds" state)
           | None ->
               if muse_goals then
                 "No goal is set for this global conversation."
               else "No goal is set for this session.")
    | Some action_name ->
        let objective =
          Option.value (opt_field "objective" input) ~default:""
        in
        let text =
          match action_name with
          | "set" -> objective
          | "pause" -> "pause"
          | "resume" -> "resume"
          | "clear" -> "clear"
          | other -> other
        in
        if action_name = "set" && String.trim text = "" then
          tool_error
            (if muse_goals then "muse_goals set requires an objective"
             else "goal set requires an objective")
        else
          tool_host "goal" [ ("text", Json.String text) ]
            ("Goal " ^ action_name ^ " applied.")

let handle_tool ~mode json =
  let state = state_of json in
  let input =
    match Json.find "input" json with Some input -> input | None -> json
  in
  let muse = mode = "muse" in
  match str_field "name" json with
  | "list_models" ->
      let models = models_of state in
      if models = [] then
        tool_result "No chat models are currently available."
      else
        tool_result
          (Printf.sprintf "Available chat models (%d, live catalog):\n%s"
             (List.length models)
             (String.concat "\n"
                (List.map
                   (fun m ->
                     Printf.sprintf "%s/%s (%s)%s" m.provider_id
                       m.model_id m.name
                       (match m.variants with
                        | [] -> ""
                        | variants ->
                            " variants: " ^ String.concat "," variants))
                   models)))
  | "switch_model" -> (
      match opt_field "model" input with
      | None -> tool_error "switch_model requires a model argument"
      | Some query ->
          let models = models_of state in
          let exact =
            List.find_opt
              (fun m ->
                m.provider_id ^ "/" ^ m.model_id = query
                || m.model_id = query)
              models
          in
          let chosen =
            match exact with
            | Some _ as found -> found
            | None ->
                Ocmini_cmd.match_model
                  ~current_provider:(str_field "provider" state)
                  query
                  (List.map
                     (fun m ->
                       {
                         Ocmini_cmd.provider_id = m.provider_id;
                         model_id = m.model_id;
                         name = m.name;
                       })
                     models)
                |> Option.map (fun c ->
                       List.find
                         (fun m ->
                           m.provider_id = c.Ocmini_cmd.provider_id
                           && m.model_id = c.Ocmini_cmd.model_id)
                         models)
          in
          match chosen with
          | None ->
              tool_error
                (Printf.sprintf
                   "Model not available: %s. It is not in the live \
                    catalog of available chat models; call \
                    list_models to see what can be switched to."
                   query)
          | Some m ->
              tool_host "switch_model"
                [
                  ("provider", Json.String m.provider_id);
                  ("model", Json.String m.model_id);
                  ("name", Json.String m.name);
                ]
                (Printf.sprintf
                   "Switched model to %s/%s (%s). It takes effect from \
                    the next step/turn."
                   m.provider_id m.model_id m.name))
  | "list_agents" ->
      tool_result
        ("Available agents (live registry): "
        ^ String.concat ", " (agents_of state))
  | "switch_agent" -> (
      match opt_field "agent" input with
      | None -> tool_error "switch_agent requires an agent argument"
      | Some agent_id ->
          let agents = agents_of state in
          if List.mem agent_id agents then
            tool_host "switch_agent"
              [ ("name", Json.String agent_id) ]
              ("Switched agent to " ^ agent_id ^ ".")
          else
            tool_error
              (Printf.sprintf "Agent not available: %s. Available: %s"
                 agent_id (String.concat ", " agents)))
  | "set_variant" -> (
      match opt_field "variant" input with
      | None -> tool_error "set_variant requires a variant argument"
      | Some raw ->
          let variant =
            if
              List.mem
                (String.lowercase_ascii (String.trim raw))
                [ "default"; "none"; "" ]
            then None
            else Some (String.trim raw)
          in
          let known =
            match
              List.find_opt
                (fun m ->
                  m.provider_id = str_field "provider" state
                  && m.model_id = str_field "model" state)
                (models_of state)
            with
            | Some m -> m.variants
            | None -> []
          in
          match variant with
          | Some v when known <> [] && not (List.mem v known) ->
              tool_error
                (Printf.sprintf
                   "Variant %s is not available for %s/%s. Available \
                    variants: %s"
                   v (str_field "provider" state)
                   (str_field "model" state)
                   (String.concat ", " known))
          | _ ->
              tool_host "set_variant"
                [
                  ( "variant",
                    match variant with
                    | Some v -> Json.String v
                    | None -> Json.Null );
                ]
                ("Variant set to "
                ^ Option.value variant ~default:"default"
                ^ "."))
  | "change_directory" -> (
      match opt_field "path" input with
      | None -> tool_error "change_directory requires a path argument"
      | Some raw ->
          let dir = expand_dir raw in
          match dir_error dir with
          | Some message ->
              tool_error
                (Printf.sprintf "Cannot change directory to %s: %s" dir
                   (match String.split_on_char ':' message with
                    | _ :: rest ->
                        String.trim (String.concat ":" rest)
                    | [] -> message))
          | None ->
              (* receipt uses the canonical path the host lands on *)
              let cwd =
                try Unix.realpath dir with _ -> dir
              in
              tool_host "change_directory"
                [ ("path", Json.String dir) ]
                ("Working directory changed to " ^ cwd ^ "."))
  | "new_session" ->
      tool_host "new_session"
        [ ("notice", Json.String (reset_notice mode)) ]
        "The conversation will be cleared after this turn: the old \
         transcript is archived and the same single conversation \
         restarts empty, keeping the current model/agent/directory."
  | "compact" ->
      tool_host "compact" [] "Context compaction queued after this turn."
  | "status" ->
      tool_result
        (Printf.sprintf "model %s/%s%s · agent %s · directory %s · session %s"
           (str_field "provider" state) (str_field "model" state)
           (match opt_field "variant" state with
            | Some v -> "#" ^ v
            | None -> "")
           (str_field "agent" state) (str_field "directory" state)
           (str_field "sessionID" state))
  | "set_thinking" -> (
      match Json.find "enabled" input with
      | Some (Json.Bool on) ->
          tool_host "set_thinking" [ ("enabled", Json.Bool on) ]
            (if on then "Thinking display on."
             else "Thinking display off.")
      | _ -> tool_error "set_thinking requires enabled")
  | "set_tools" -> (
      match Json.find "enabled" input with
      | Some (Json.Bool on) ->
          tool_host "set_tools" [ ("enabled", Json.Bool on) ]
            (if on then "Tool lines display on."
             else "Tool lines display off.")
      | _ -> tool_error "set_tools requires enabled")
  | "goal" -> goal_tool_action state input ~muse_goals:false
  | "muse_status" ->
      if not muse then tool_error "muse_status is muse-mode only"
      else tool_result (muse_status_now state)
  | "muse_settings" ->
      if not muse then tool_error "muse_settings is muse-mode only"
      else
        let memory = Muse_common.load_memory () in
        tool_result
          (Printf.sprintf
             "model %s/%s%s · agent %s · directory %s · thinking %s · \
              tools %s · memory %s. Change settings with \
              switch_model/switch_agent/set_variant/change_directory/set_thinking/set_tools."
             (str_field "provider" state) (str_field "model" state)
             (match opt_field "variant" state with
              | Some v -> "#" ^ v
              | None -> "")
             (str_field "agent" state) (str_field "directory" state)
             (if bool_field "thinking" state then "show" else "hide")
             (if bool_field "toolsDisplay" state then "show" else "hide")
             (if Muse_common.memory_loaded memory then "loaded"
              else "not loaded"))
  | "muse_memory" ->
      if not muse then tool_error "muse_memory is muse-mode only"
      else
        tool_result
          (Muse_common.memory_text (Muse_common.load_memory ()))
  | "muse_remember" -> (
      if not muse then tool_error "muse_remember is muse-mode only"
      else
        match opt_field "text" input with
        | None -> tool_error "muse_remember requires a text argument"
        | Some text -> (
            match Muse_common.remember text with
            | Ok path ->
                tool_result
                  ("Remembered in " ^ path ^ ": " ^ String.trim text)
            | Error message -> tool_error message))
  | "muse_goals" ->
      if not muse then tool_error "muse_goals is muse-mode only"
      else goal_tool_action state input ~muse_goals:true
  | other -> tool_error ("Unknown settings tool: " ^ other)

(* --- per-turn context: tool injection (instruction layers are
   appended by the ocmini/muse-mode server session/context
   hooks, gated on the shared on/off state files) --- *)

let handle_context ~mode _json =
  Json.Object
    [
      ( "tools",
        Ocmini_tools.definitions_json
          (Ocmini_tools.definitions
          @ if mode = "muse" then Muse_common.definitions else []) );
    ]

let handle_header ~mode json =
  let state = state_of json in
  Json.Object
    [
      ( "text",
        Json.String
          (if mode = "muse" then
             Muse_common.header_text
               ~provider:(str_field "provider" state)
               ~model:(str_field "model" state)
               ~agent:(str_field "agent" state)
               ~directory:(str_field "directory" state)
               ~messages:(int_field "messages" state)
               (Muse_common.load_memory ())
           else "") );
    ]

(* Error entries are explained plugin-side (plain language,
   never a bare code); other kinds pass through. *)
let explain_entry kind text =
  if kind = "error" then Ocmini_error.explain text else text
