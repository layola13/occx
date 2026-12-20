let check name cond =
  if not cond then begin
    Printf.eprintf "FAIL %s\n" name;
    exit 1
  end

open Ocaml_opencode_lib

let () =
  let p = Ocmini_cmd.parse in
  check "model-zh"
    (p "切换到 muse ember 模型" = Ocmini_cmd.Switch_model "muse ember");
  check "model-zh2" (p "用 iceman 模型" = Ocmini_cmd.Switch_model "iceman");
  check "model-en"
    (p "switch to ember model" = Ocmini_cmd.Switch_model "ember");
  check "model-slash" (p "/model ember" = Ocmini_cmd.Switch_model "ember");
  check "dir-zh"
    (p "工作目录切换到 /tmp/proj" = Ocmini_cmd.Switch_dir "/tmp/proj");
  check "dir-cd" (p "cd ~/work" = Ocmini_cmd.Switch_dir "~/work");
  check "dir-not-model"
    (p "切换到目录 /tmp" = Ocmini_cmd.Switch_dir "/tmp");
  check "agent"
    (p "切换到 plan agent" = Ocmini_cmd.Switch_agent "plan");
  check "new" (p "新会话" = Ocmini_cmd.New_session);
  check "compact" (p "压缩上下文" = Ocmini_cmd.Compact);
  check "exit" (p "退出" = Ocmini_cmd.Exit);
  check "help" (p "帮助" = Ocmini_cmd.Help);
  check "status" (p "当前状态" = Ocmini_cmd.Status);
  check "prompt"
    (p "帮我写一个排序函数" = Ocmini_cmd.Prompt "帮我写一个排序函数");
  check "prompt-en"
    (p "explain this code" = Ocmini_cmd.Prompt "explain this code");
  (* fuzzy model match *)
  let cands =
    [
      {
        Ocmini_cmd.provider_id = "opencode";
        model_id = "muse-ember-1.1-free";
        name = "Muse Ember 1.1 Free";
      };
      {
        Ocmini_cmd.provider_id = "opencode";
        model_id = "iceman-free";
        name = "Iceman Free";
      };
      {
        Ocmini_cmd.provider_id = "edenai";
        model_id = "ember-1";
        name = "Ember-1";
      };
      {
        Ocmini_cmd.provider_id = "openai";
        model_id = "gpt-5";
        name = "GPT-5";
      };
    ]
  in
  (match Ocmini_cmd.match_model "ember" cands with
   | Some c -> check "match-ember" (c.model_id = "muse-ember-1.1-free")
   | None -> check "match-ember" false);
  (match Ocmini_cmd.match_model "muse ember" cands with
   | Some c -> check "match-muse-ember" (c.model_id = "muse-ember-1.1-free")
   | None -> check "match-muse-ember" false);
  (match Ocmini_cmd.match_model "iceman" cands with
   | Some c -> check "match-iceman" (c.model_id = "iceman-free")
   | None -> check "match-iceman" false);
  check "match-none" (Ocmini_cmd.match_model "zzzz" cands = None);
  (* error explanations: never a bare code, always what/why/fix+raw *)
  let e = Ocmini_error.explain in
  let has s sub = Ocmini_error.contains s sub in
  let free = e "FreeUsageLimitError status 429 retryAfterMs 3600000" in
  check "err-free-what" (has free "免费模型额度用完了");
  check "err-free-reset" (has free "60 分钟");
  check "err-free-raw" (has free "原始错误");
  check "err-401" (has (e "401 Unauthorized") "身份验证没通过");
  check "err-proxy" (has (e "ERR_PROXY_TUNNEL connect failed") "代理");
  check "err-timeout" (has (e "ETIMEDOUT: connect") "超时");
  check "err-dns" (has (e "ENOTFOUND opencode.ai") "域名解析失败");
  check "err-5xx" (has (e "503 Service Unavailable") "服务端自己出故障");
  check "err-enoent" (has (e "ENOENT: no such file") "不存在");
  check "err-unknown" (has (e "weird boom") "原始错误：weird boom");
  print_endline "test_ocmini ok"
