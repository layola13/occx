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
   · 新会话 — 开始新会话\n\
   · 压缩上下文 — 压缩当前上下文\n\
   · 当前状态 — 显示模型/agent/目录\n\
   · 帮助 — 本列表\n\
   · 退出 — 退出 ocmini\n\
   其他任何话直接发给模型。\n\
   slash 命令同样可用（与对话指令共用同一核心 API）：/model <模型> \
   /agent <agent> /variant <等级> /cd <路径> /new /compact /status \
   /models /agents /thinking on|off /tools on|off /help /q"
