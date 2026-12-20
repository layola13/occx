(* ocmini command recognition: rule-based (no LLM) natural-language
   system commands, rehearsing a future voice-input mode. Anything
   not recognized is a prompt for the model. Pure and unit-tested;
   the frontend (ocmini_main) executes the actions against the
   shared core. *)

type command =
  | Prompt of string
  | Switch_model of string (* raw query, fuzzy-matched by caller *)
  | Switch_dir of string
  | Switch_agent of string
  | Switch_variant of string
  | List_models
  | List_agents
  | Set_thinking of bool
  | Set_tools of bool
  | New_session
  | Compact
  | Status
  | Help
  | Exit
  (* simplified waterfall mappings of the TUI dialogs/panels:
     same core API, text presentation + dialogue/slash input *)
  | Goal_set of string
  | Goal_view
  | Goal_pause
  | Goal_resume
  | Goal_clear
  | List_sessions
  | Switch_session of string (* index, id, or title query *)
  | Rename_session of string
  | Fork_session
  | Undo
  | Redo
  | Copy_last
  | Export_session
  | Timeline
  | Find_in_session of string
  | Usage
  | List_mcps
  | List_plugins
  | List_skills
  | List_themes
  | Switch_theme of string
  | Connect of string option
  | Diff
  | Todo
  | Jobs
  | Subagents
  | Worktrees
  | Settings
  | Editor
  | Clear_screen
  | Reload_config
  | Debug_info
  | Btw of string

let trim = String.trim

let lower_ascii s = String.lowercase_ascii s

let starts_with s prefix =
  let n = String.length prefix in
  String.length s >= n && String.sub s 0 n = prefix

let ends_with s suffix =
  let n = String.length suffix in
  String.length s >= n && String.sub s (String.length s - n) n = suffix

let strip_prefix s prefix =
  trim (String.sub s (String.length prefix) (String.length s - String.length prefix))

let strip_suffix s suffix =
  trim (String.sub s 0 (String.length s - String.length suffix))

(* Trailing sentence punctuation from dictation/typing. *)
let strip_punct s =
  let s = trim s in
  let rec go s =
    if s = "" then s
    else
      let last = s.[String.length s - 1] in
      if last = '.' || last = '!' || last = '?' then
        go (trim (String.sub s 0 (String.length s - 1)))
      else if ends_with s "。" || ends_with s "！" || ends_with s "？" then
        go (trim (String.sub s 0 (String.length s - 3)))
      else s
  in
  go s

let mem x xs = List.mem x xs

let parse input =
  let raw = trim input in
  let text = strip_punct raw in
  let text =
    let rec strip_polite t =
      let prefixes =
        [ "请帮我"; "帮我"; "请"; "麻烦"; "please " ]
      in
      match
        List.find_opt
          (fun p ->
            starts_with t p || starts_with (lower_ascii t) p)
          prefixes
      with
      | Some p -> strip_polite (strip_prefix t p)
      | None -> t
    in
    strip_polite text
  in
  let low = lower_ascii text in
  if text = "" then Prompt raw
  else if
    mem low
      [ "退出"; "再见"; "exit"; "quit"; "/exit"; "/quit"; "/q"; "q" ]
  then Exit
  else if
    mem low
      [
        "帮助"; "help"; "/help"; "指令"; "有哪些指令"; "你能做什么";
        "能做什么"; "commands";
      ]
  then Help
  else if
    mem low
      [
        "新会话"; "新建会话"; "新对话"; "新建对话"; "清空会话";
        "new session"; "new chat"; "/new"; "clear";
      ]
  then New_session
  else if
    mem low
      [
        "压缩上下文"; "压缩"; "压缩对话"; "compact"; "/compact";
        "compact context";
      ]
  then Compact
  else if
    mem low
      [
        "当前状态"; "状态"; "status"; "/status"; "pwd"; "当前目录"; "现在在哪个目录";
        "现在用的什么模型"; "当前模型"; "用的什么模型";
      ]
  then Status
  else if
    mem low
      [
        "有哪些模型"; "模型列表"; "列出模型"; "/models"; "models";
        "list models"; "可用模型"; "/model";
      ]
  then List_models
  else if
    mem low
      [ "有哪些agent"; "agent列表"; "列出agent"; "/agents"; "/agent"; "agents" ]
  then List_agents
  else if
    mem low
      [ "显示思考"; "打开思考"; "开启思考"; "thinking on"; "show thinking"; "/thinking on"; "/thinking show" ]
  then Set_thinking true
  else if
    mem low
      [ "隐藏思考"; "关闭思考"; "thinking off"; "hide thinking"; "/thinking off"; "/thinking hide" ]
  then Set_thinking false
  else if mem low [ "显示工具"; "打开工具"; "tools on"; "show tools"; "/tools on"; "/tools show" ]
  then Set_tools true
  else if mem low [ "隐藏工具"; "关闭工具"; "tools off"; "hide tools"; "/tools off"; "/tools hide" ]
  then Set_tools false
  else if
    mem low
      [
        "查看目标"; "当前目标"; "目标是什么"; "goal"; "/goal"; "/goal view";
        "show goal"; "goal status";
      ]
  then Goal_view
  else if mem low [ "暂停目标"; "/goal pause"; "pause goal" ] then Goal_pause
  else if mem low [ "恢复目标"; "继续目标"; "/goal resume"; "resume goal" ]
  then Goal_resume
  else if mem low [ "清除目标"; "取消目标"; "/goal clear"; "clear goal" ]
  then Goal_clear
  else if
    mem low
      [
        "会话列表"; "有哪些会话"; "历史会话"; "列出会话"; "/sessions";
        "/session"; "sessions"; "list sessions"; "/resume"; "/continue";
      ]
  then List_sessions
  else if mem low [ "分叉会话"; "fork"; "/fork"; "fork session" ] then
    Fork_session
  else if mem low [ "撤销"; "undo"; "/undo" ] then Undo
  else if mem low [ "重做"; "redo"; "/redo" ] then Redo
  else if
    mem low [ "复制上一条"; "复制回答"; "copy"; "/copy"; "copy last" ]
  then Copy_last
  else if mem low [ "导出会话"; "export"; "/export"; "export session" ] then
    Export_session
  else if mem low [ "时间线"; "timeline"; "/timeline" ] then Timeline
  else if
    mem low
      [
        "用量"; "token用量"; "使用量"; "统计"; "usage"; "/usage"; "stats";
        "/stats";
      ]
  then Usage
  else if mem low [ "mcp列表"; "有哪些mcp"; "/mcps"; "mcps"; "list mcp" ]
  then List_mcps
  else if
    mem low [ "插件列表"; "有哪些插件"; "/plugins"; "plugins"; "list plugins" ]
  then List_plugins
  else if mem low [ "技能列表"; "有哪些技能"; "/skills"; "skills" ] then
    List_skills
  else if mem low [ "主题列表"; "有哪些主题"; "/themes"; "/theme"; "themes" ]
  then List_themes
  else if mem low [ "连接"; "登录"; "/connect"; "connect"; "/login"; "/auth" ]
  then Connect None
  else if mem low [ "diff"; "/diff"; "看diff"; "查看diff"; "改了什么" ] then
    Diff
  else if mem low [ "todo"; "/todo"; "待办"; "任务列表"; "todos" ] then Todo
  else if
    mem low [ "后台任务"; "jobs"; "/jobs"; "background jobs"; "后台" ]
  then Jobs
  else if
    mem low [ "子agent"; "子会话"; "subagents"; "/subagents"; "children" ]
  then Subagents
  else if mem low [ "worktrees"; "/worktrees"; "工作区列表" ] then Worktrees
  else if mem low [ "设置"; "settings"; "/settings" ] then Settings
  else if mem low [ "编辑器"; "editor"; "/editor"; "打开编辑器" ] then Editor
  else if mem low [ "清屏"; "clear screen"; "/clear" ] then Clear_screen
  else if mem low [ "重新加载配置"; "reload"; "/reload" ] then Reload_config
  else if mem low [ "调试信息"; "debug"; "/debug" ] then Debug_info
  else
    (* argument commands: goal / session switch / rename / find /
       theme / connect / btw. Checked before model switches so
       设置目标 X never reads as a model name. *)
    let arg_prefixes =
      [
        (Goal_set "", [ "/goal "; "设置目标"; "目标是"; "目标为"; "set goal " ]);
        ( Switch_session "",
          [
            "切换到会话"; "打开会话"; "恢复会话"; "/sessions "; "/session ";
            "switch session ";
          ] );
        (Rename_session "", [ "重命名会话"; "改名为"; "/rename "; "rename " ]);
        (Find_in_session "", [ "查找"; "搜索会话"; "/find "; "find " ]);
        (Switch_theme "", [ "切换主题到"; "换主题"; "/themes "; "/theme " ]);
        (Btw "", [ "/btw " ]);
      ]
    in
    let rec find_arg = function
      | [] -> None
      | (cmd, prefixes) :: rest -> (
          match
            List.find_opt
              (fun p -> starts_with text p || starts_with low p)
              prefixes
          with
          | Some p ->
              let arg =
                strip_prefix text p
                |> fun a ->
                if starts_with a "为" || starts_with a "到" then
                  strip_prefix a (String.sub a 0 3)
                else a
              in
              if arg = "" then find_arg rest
              else
                Some
                  (match cmd with
                   | Goal_set _ -> Goal_set arg
                   | Switch_session _ -> Switch_session arg
                   | Rename_session _ -> Rename_session arg
                   | Find_in_session _ -> Find_in_session arg
                   | Switch_theme _ -> Switch_theme arg
                   | Btw _ -> Btw arg
                   | other -> other)
          | None -> find_arg rest)
    in
    match find_arg arg_prefixes with
    | Some cmd -> cmd
    | None ->
    if starts_with low "/connect " then
      Connect (Some (strip_prefix text "/connect "))
    else
    (* directory switches first: 切换到目录 X must not read as model *)
    let dir_prefixes =
      [
        "工作目录切换到"; "切换工作目录到"; "切换到目录"; "切换目录到";
        "工作目录换到"; "目录切换到"; "cd "; "/cd ";
        "change directory to "; "switch directory to "; "go to directory ";
      ]
    in
    let rec find_prefix prefixes =
      match prefixes with
      | [] -> None
      | p :: rest ->
          if starts_with text p then Some (strip_prefix text p)
          else if starts_with low p then
            Some (strip_prefix text p)
          else find_prefix rest
    in
    match find_prefix dir_prefixes with
    | Some path when path <> "" -> Switch_dir path
    | _ -> (
        (* agent switches *)
        let agent_of s =
          let s = trim s in
          if ends_with s "智能体" then Some (strip_suffix s "智能体")
          else if ends_with (lower_ascii s) " agent" then
            Some (strip_suffix s " agent")
          else if ends_with (lower_ascii s) "agent" then
            Some (strip_suffix s "agent")
          else None
        in
        let agent_prefixes =
          [ "切换agent到"; "切换智能体到"; "/agent "; "switch agent to " ]
        in
        match find_prefix agent_prefixes with
        | Some name when name <> "" -> Switch_agent name
        | _ -> (
            let switch_prefixes =
              [
                "把模型切换到"; "把模型换成"; "模型换成"; "模型改成";
                "切换到"; "切换成"; "切换至"; "换成"; "换到"; "改成";
                "改用"; "switch to "; "switch model to ";
                "change model to "; "use model "; "use "; "使用"; "用";
              ]
            in
            match find_prefix switch_prefixes with
            | Some rest when rest <> "" -> (
                match agent_of rest with
                | Some name when name <> "" -> Switch_agent name
                | _ ->
                    let rest =
                      if ends_with rest "模型" then strip_suffix rest "模型"
                      else if ends_with (lower_ascii rest) " model" then
                        strip_suffix rest " model"
                      else if starts_with rest "模型" then
                        strip_prefix rest "模型"
                      else rest
                    in
                    if rest = "" then Prompt raw else Switch_model rest)
            | _ -> (
                let variant_prefixes =
                  [
                    "思考强度"; "思考等级"; "推理强度"; "variant ";
                    "/variant "; "effort ";
                  ]
                in
                match find_prefix variant_prefixes with
                | Some name when name <> "" ->
                    let name =
                      List.fold_left
                        (fun acc p ->
                          if starts_with acc p then strip_prefix acc p
                          else acc)
                        name
                        [ "调到"; "调成"; "设为"; "设置为"; "到"; "为" ]
                    in
                    Switch_variant name
                | _ -> (
                (* 切换模型到 X / model X *)
                let model_prefixes =
                  [
                    "切换模型到"; "模型切换到"; "换模型到"; "换个模型";
                    "/model "; "model ";
                  ]
                in
                match find_prefix model_prefixes with
                | Some name when name <> "" ->
                    let name =
                      if ends_with name "模型" then strip_suffix name "模型"
                      else name
                    in
                    Switch_model name
                | _ -> Prompt raw))))

(* --- fuzzy model matching over the catalog --- *)

type candidate = { provider_id : string; model_id : string; name : string }

let normalize s =
  let buf = Buffer.create (String.length s) in
  String.iter
    (fun c ->
      let c = Char.lowercase_ascii c in
      if
        (c >= 'a' && c <= 'z') || (c >= '0' && c <= '9')
      then Buffer.add_char buf c)
    s;
  Buffer.contents buf

let contains hay needle =
  let n = String.length hay and m = String.length needle in
  if m = 0 then true
  else if m > n then false
  else
    let rec go i =
      if i + m > n then false
      else if String.sub hay i m = needle then true
      else go (i + 1)
    in
    go 0

(* Score: exact > prefix > substring > subsequence; ties prefer the
   opencode (free) provider, then the shorter model id. *)
let match_model ?current_provider query candidates =
  let q = normalize query in
  if q = "" then None
  else
    let score (c : candidate) =
      let base =
      let id = normalize c.model_id in
      let name = normalize c.name in
      let full = normalize (c.provider_id ^ c.model_id) in
      if q = id || q = name || q = full then 100
      else if starts_with id q || starts_with name q then 80
      else if contains id q || contains name q || contains full q then 60
      else
        (* subsequence *)
        let rec sub i j =
          if j >= String.length q then true
          else if i >= String.length id then false
          else if id.[i] = q.[j] then sub (i + 1) (j + 1)
          else sub (i + 1) j
        in
        if sub 0 0 then 30 else 0
      in
      (* free opencode models are the default surface: a strong
         bonus so "ember" lands on muse-ember-1.1-free, not a
         same-named paid model on another provider *)
      if base = 0 then 0
      else
        base
        + (if Some c.provider_id = current_provider then 30 else 0)
        + (if c.provider_id = "opencode" then 25 else 0)
    in
    let ranked =
      List.filter_map
        (fun c ->
          let s = score c in
          if s = 0 then None else Some (s, c))
        candidates
    in
    match
      List.sort
        (fun (s1, a) (s2, b) ->
          if s1 <> s2 then compare s2 s1
          else
            let free c = if c.provider_id = "opencode" then 0 else 1 in
            let f = compare (free a) (free b) in
            if f <> 0 then f
            else compare (String.length a.model_id) (String.length b.model_id))
        ranked
    with
    | [] -> None
    | (_, c) :: _ -> Some c

let help_text =
  "指令（打字或语音转文字都可以）：\n\
   · 切换到 <模型>模型 / 用 <模型> 模型 — 切换模型（模糊匹配，如：切换到 ember 模型）\n\
   · 工作目录切换到 <路径> / cd <路径> — 切换工作目录\n\
   · 切换到 <agent> agent — 切换 agent\n\
   · 思考强度 <等级> — 切换 variant/思考强度（如：思考强度 high）\n\
   · 有哪些模型 / 有哪些agent — 列出可用模型/agent\n\
   · 显示思考 / 隐藏思考 — 思考内容开关\n\
   · 显示工具 / 隐藏工具 — 工具行开关\n\
   · 设置目标 <目标> / 查看目标 / 暂停目标 / 恢复目标 / 清除目标 — goal\n\
   · 会话列表 / 切换到会话 <序号|标题> / 重命名会话 <标题> / 分叉会话\n\
   · 时间线 / 查找 <文本> / 撤销 / 重做 / 复制上一条 / 导出会话\n\
   · 用量 — token 与费用统计；待办 — todo；后台任务；子会话\n\
   · mcp列表 / 插件列表 / 技能列表 / 主题列表 / 连接 — 集成状态\n\
   · diff — 工作区改动；设置；编辑器；清屏；重新加载配置\n\
   · 新会话 — 开始新会话\n\
   · 压缩上下文 — 压缩当前上下文\n\
   · 当前状态 — 显示模型/agent/目录\n\
   · 帮助 — 本列表\n\
   · 退出 — 退出 ocmini\n\
   question/permission 出现时直接打字选择：↑↓ 选、Enter 确认、Esc 取消，\n\
   也可以输入选项序号。\n\
   其他任何话直接发给模型。\n\
   slash 命令同样可用（与对话指令共用同一核心 API）：/model <模型> \
   /agent <agent> /variant <等级> /cd <路径> /new /compact /status \
   /models /agents /thinking on|off /tools on|off /goal <目标> /sessions \
   /rename <标题> /fork /undo /redo /copy /export /timeline /find <文本> \
   /usage /mcps /plugins /skills /themes /connect /diff /todo /settings \
   /editor /clear /reload /debug /btw <问题> /help /q"
