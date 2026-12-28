(* ocmini error explanation layer: every system/provider/tool error
   is presented as plain language -- what it is, why, what to do --
   with the raw error kept after it for reference. Never a bare
   "429". Pure and unit-tested. *)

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

let lower = String.lowercase_ascii

(* Extract a retry/reset hint if the raw error carries one. *)
let retry_hint raw =
  let low = lower raw in
  let grab marker =
    match
      let rec find i =
        if i + String.length marker > String.length low then None
        else if String.sub low i (String.length marker) = marker then
          Some (i + String.length marker)
        else find (i + 1)
      in
      find 0
    with
    | None -> None
    | Some start ->
        let rest =
          String.sub raw start (String.length raw - start) |> String.trim
        in
        let rest =
          if String.length rest > 0 && rest.[0] = ':' then
            String.trim (String.sub rest 1 (String.length rest - 1))
          else rest
        in
        let stop =
          let rec go i =
            if i >= String.length rest then i
            else
              match rest.[i] with
              | ',' | '}' | '"' | '\n' -> i
              | _ -> go (i + 1)
          in
          go 0
        in
        let value = String.trim (String.sub rest 0 stop) in
        if value = "" then None else Some value
  in
  match grab "retryafterms" with
  | Some ms -> (
      match int_of_string_opt ms with
      | Some n when n > 0 ->
          let minutes = n / 60000 in
          if minutes >= 1 then
            Some (Printf.sprintf "约 %d 分钟后额度窗口重置" minutes)
          else Some "额度窗口即将重置"
      | _ -> None)
  | None -> (
      match grab "retry-after" with
      | Some v -> Some ("服务端建议 " ^ v ^ " 后重试")
      | None -> None)

type explanation = { what : string; why : string; fix : string }

let classify raw =
  let low = lower raw in
  let has s = contains low s in
  if
    has "freeusagelimit" || has "free usage limit" || has "free-limit"
    || has "free limit"
  then
    {
      what = "免费模型额度用完了（429）";
      why = "这个出口 IP 的 free 额度窗口耗尽，不是程序坏了";
      fix =
        (match retry_hint raw with
         | Some hint -> hint ^ "；也可以先切换到其他模型继续"
         | None -> "等额度窗口重置，或切换到其他模型继续");
    }
  else if has "429" || has "rate limit" || has "rate_limit" || has "too many requests"
  then
    {
      what = "请求太频繁，被服务端限流了（429）";
      why = "短时间内请求过多，触发了 provider 的速率限制";
      fix =
        (match retry_hint raw with
         | Some hint -> hint ^ "；或切换到其他模型"
         | None -> "稍等一会儿再发，或切换到其他模型");
    }
  else if
    has "401" || has "unauthorized" || has "invalid api key"
    || has "invalid_api_key" || has "authentication"
  then
    {
      what = "身份验证没通过（401）";
      why = "这个 provider 的 API key 无效、过期，或还没登录";
      fix = "检查 key 是否正确，或换一个已登录的 provider/模型";
    }
  else if has "403" || has "forbidden" || has "permission denied" then
    {
      what = "没有权限（403）";
      why = "当前账号/key 无权访问这个模型或资源";
      fix = "换一个有权限的模型，或检查账号套餐";
    }
  else if has "404" || has "not found" || has "model_not_found" then
    {
      what = "找不到请求的模型或资源（404）";
      why = "模型名可能写错，或该模型已下线";
      fix = "说「切换到 <模型>模型」换一个，或说「帮助」看指令";
    }
  else if
    has "context" && (has "length" || has "window" || has "too long" || has "exceed")
  then
    {
      what = "上下文太长了";
      why = "对话历史超过了模型的上下文窗口";
      fix = "说「压缩上下文」，或「新会话」重新开始";
    }
  else if
    has "econnrefused" || has "connection refused" || has "err_proxy"
    || has "proxy"
  then
    {
      what = "连不上代理或服务端";
      why = "代理没开、地址端口不对，或服务端拒绝连接";
      fix = "检查 ALL_PROXY/https_proxy 设置和代理是否在运行；不用代理就清掉这两个变量";
    }
  else if
    has "etimedout" || has "timed out" || has "timeout" || has "deadline"
  then
    {
      what = "请求超时";
      why = "网络太慢或服务端长时间没响应";
      fix = "重试一次；反复超时就检查网络/代理，或切换模型";
    }
  else if
    has "enotfound" || has "dns" || has "name resolution"
    || has "could not resolve"
  then
    {
      what = "域名解析失败";
      why = "DNS 查不到服务端地址，通常是网络或代理问题";
      fix = "检查网络连接和 DNS；走代理的话确认代理能解析域名（socks5h）";
    }
  else if
    has "econnreset" || has "connection reset" || has "broken pipe"
    || has "eof" || has "socket hang up"
  then
    {
      what = "连接中途断了";
      why = "服务端或中间网络把连接关了，回复没传完";
      fix = "直接重试；反复出现检查代理/网络稳定性";
    }
  else if has "tls" || has "certificate" || has "ssl" || has "handshake" then
    {
      what = "TLS 安全连接失败";
      why = "证书校验或握手出问题，可能是代理拦截或系统时间不对";
      fix = "检查系统时间；走代理时确认代理支持 CONNECT 隧道";
    }
  else if
    has "500" || has "502" || has "503" || has "504"
    || has "internal server error" || has "bad gateway"
    || has "service unavailable" || has "overloaded"
  then
    {
      what = "服务端自己出故障了（5xx）";
      why = "provider 服务器错误或过载，不是本地问题";
      fix = "等一会儿重试，或切换到其他模型";
    }
  else if has "no such file" || has "enoent" then
    {
      what = "文件或目录不存在";
      why = "路径写错，或文件已被移动/删除";
      fix = "确认路径；说「当前状态」看现在的工作目录";
    }
  else if has "permission" && (has "denied" || has "eacces" || has "eperm") then
    {
      what = "本地权限不足";
      why = "当前用户无权读写这个文件/目录";
      fix = "换一个有权限的目录，或检查文件权限";
    }
  else if has "quota" || has "insufficient" || has "billing" || has "credit" then
    {
      what = "额度/余额不足";
      why = "这个 provider 的配额或余额用完了";
      fix = "充值/等配额重置，或切换到其他模型";
    }
  else if has "sqrequest" then
    {
      what = "请求通道（sqrequest）出问题";
      why = "独立请求程序没找到或退出了";
      fix = "确认 sqrequest 和 ocmini 放在同一目录，或设置 OPENCODE_SQREQUEST 指向它";
    }
  else
    {
      what = "出错了";
      why = "暂时没归到已知类别，原始错误在下面";
      fix = "可以重试一次；反复出现把原始错误发给开发者看";
    }

(* Rendered system-message text: explanation first, raw after. *)
let explain raw =
  let raw = String.trim raw in
  let e = classify raw in
  Printf.sprintf "⚠ %s。%s。怎么办：%s。\n（原始错误：%s）" e.what e.why
    e.fix raw
