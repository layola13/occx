(* cxu gateway enforcement: fallback routing on retryable
   upstream failure, usage accounting into usedQuotaUsd
   (groupRatio x tiered-context ratio), auto-ban on final
   401, disabled-group refusal, command blacklist policy
   (builtin rules, custom fragments, network allowlist).
   Local 127.0.0.1 mock upstream only. *)

let check name condition =
  if not condition then failwith ("check failed: " ^ name)

let contains haystack needle =
  let n = String.length needle and h = String.length haystack in
  let rec go i =
    i + n <= h && (String.sub haystack i n = needle || go (i + 1))
  in
  n = 0 || go 0

let run_capture command =
  let channel = Unix.open_process_in command in
  let buffer = Buffer.create 4096 in
  (try
     while true do
       Buffer.add_channel buffer channel 4096
     done
   with End_of_file -> ());
  ignore (Unix.close_process_in channel);
  Buffer.contents buffer

let write_file path text =
  let oc = open_out_bin path in
  output_string oc text;
  close_out oc

let read_file path =
  let ic = open_in_bin path in
  let buffer = Buffer.create 4096 in
  (try
     while true do
       Buffer.add_channel buffer ic 4096
     done
   with End_of_file -> ());
  close_in ic;
  Buffer.contents buffer

let () =
  let repo =
    let rec go dir depth =
      if
        Sys.file_exists (Filename.concat dir "lib/plugin_sdk.ml")
        && Sys.file_exists (Filename.concat dir "dune-project")
      then dir
      else if depth <= 0 then failwith "repo root not found"
      else go (Filename.dirname dir) (depth - 1)
    in
    go (Sys.getcwd ()) 6
  in
  let plugin = Filename.concat repo "plugins/cxu" in
  ignore
    (run_capture
       ("cd " ^ Filename.quote plugin ^ " && ./build.sh"));
  let cxu = Filename.concat plugin "cxu" in
  check "cxu built" (Sys.file_exists cxu);
  let home = Filename.temp_file "cxu-gateway-home" "" in
  Sys.remove home;
  Unix.mkdir home 0o755;
  let config = Filename.concat home ".config/opencode" in
  ignore (run_capture ("mkdir -p " ^ Filename.quote config));
  let base_port = 20000 + (Unix.getpid () mod 20000) in
  let upstream_port = base_port in
  let gateway_port = base_port + 1 in
  (* mock upstream: /bad 500, /good 200+usage, /auth 401 *)
  let mock = Filename.concat home "mock.py" in
  write_file mock
    (Printf.sprintf
       {|import http.server,sys
class H(http.server.BaseHTTPRequestHandler):
    def log_message(self,*a): pass
    def do_POST(self):
        self.rfile.read(int(self.headers.get('Content-Length') or 0))
        if self.path.startswith('/bad'):
            code,body=500,b'{"error":"boom"}'
        elif self.path.startswith('/auth'):
            code,body=401,b'{"error":"bad key"}'
        else:
            code,body=200,b'{"id":"x","choices":[],"usage":{"prompt_tokens":250000,"completion_tokens":250000}}'
        self.send_response(code)
        self.send_header('Content-Type','application/json')
        self.send_header('Content-Length',str(len(body)))
        self.end_headers(); self.wfile.write(body)
http.server.HTTPServer(('127.0.0.1',%d),H).serve_forever()
|}
       upstream_port);
  let group id base extra =
    Printf.sprintf
      {|{"id":"%s","name":"%s","kind":"text","status":"enabled","baseUrl":"http://127.0.0.1:%d%s","groupRatio":2,"quotaUsd":null,"usedQuotaUsd":0,"priority":0,"weight":1,"keyMode":"single","models":["m1"],"responseProtocol":"openai","authType":"bearer","credentialMode":"group","keys":["sk-test"],"commandBlacklistEnabled":true,"commandBlacklist":["dropme"],"networkAllowlist":["*.example.com"]%s}|}
      id id upstream_port base extra
  in
  let store =
    Printf.sprintf
      {|{"providers":[{"id":"relay","name":"relay","baseUrl":"http://127.0.0.1:%d/good","apiKey":"sk-test","quotaUsd":null,"usedQuotaUsd":0,"groups":[%s,%s,%s]}]}|}
      upstream_port
      (group "main" "/bad"
         {|,"enableFallback":true,"fallbackGroupName":"good"|})
      (group "good" "/good"
         {|,"enableTieredContext":true,"tieredContextRatios":[{"minTokens":200000,"maxTokens":null,"ratio":0.5}]|})
      (group "authy" "/auth" {|,"autoBan":true|})
  in
  let store_path = Filename.concat config "cxu.json" in
  write_file store_path store;
  let env =
    Printf.sprintf
      "HOME=%s XDG_CONFIG_HOME=%s CXU_STORE=%s CXU_STATS=%s \
       CXU_GATEWAY_PORT=%d"
      (Filename.quote home)
      (Filename.quote (Filename.concat home ".config"))
      (Filename.quote store_path)
      (Filename.quote (Filename.concat config "requests.jsonl"))
      gateway_port
  in
  let spawn command =
    let pid =
      Unix.create_process "/bin/sh"
        [| "sh"; "-c"; command |]
        Unix.stdin Unix.stdout Unix.stderr
    in
    pid
  in
  let mock_pid = spawn ("exec python3 " ^ Filename.quote mock) in
  let gateway_pid =
    spawn ("exec env " ^ env ^ " " ^ Filename.quote cxu ^ " gateway-serve")
  in
  let cleanup () =
    (try Unix.kill mock_pid Sys.sigkill with _ -> ());
    try Unix.kill gateway_pid Sys.sigkill with _ -> ()
  in
  (try
     Unix.sleepf 1.0;
     let post group_name =
       run_capture
         (Printf.sprintf
            "curl -sS -m 10 -X POST -H 'Content-Type: \
             application/json' --data-binary %s \
             http://127.0.0.1:%d/cxu/relay/%s/v1/chat/completions"
            (Filename.quote {|{"model":"m1","messages":[]}|})
            gateway_port group_name)
     in
     (* fallback: main 500 -> good 200 with usage *)
     let reply = post "main" in
     check "fallback served by good group"
       (contains reply "\"prompt_tokens\":250000");
     let stored = read_file store_path in
     (* cost: 500k tokens /500k * ratio 2 * tier 0.5 = $1 on
        good group and provider *)
     check "usage charged to good group"
       (contains stored "\"usedQuotaUsd\": 1");
     let log =
       read_file (Filename.concat config "requests.jsonl")
     in
     check "log has fallback 500" (contains log "\"status\":500");
     check "log has usage" (contains log "\"inputTokens\":250000");
     check "log has cost" (contains log "\"costUsd\":1");
     (* auto-ban: authy 401 disables the group *)
     let reply = post "authy" in
     check "authy 401 passthrough" (contains reply "bad key");
     let stored = read_file store_path in
     check "auto-ban disabled group"
       (contains stored "\"status\": \"disabled\"");
     check "auto-ban reason recorded"
       (contains stored "auto-ban: upstream HTTP 401");
     let reply = post "authy" in
     check "disabled group refused 503 body"
       (contains reply "group disabled");
     (* blacklist policy via CLI *)
     let cli args =
       run_capture (env ^ " " ^ Filename.quote cxu ^ " " ^ args)
     in
     check "blacklist rm blocked"
       (contains
          (cli "blacklist relay main check rm -rf /tmp/x")
          "blocked [file-delete]");
     check "blacklist git force blocked"
       (contains
          (cli "blacklist relay main check git push --force")
          "blocked [git-force-write]");
     check "blacklist ssh key blocked"
       (contains
          (cli "blacklist relay main check cat ~/.ssh/id_rsa")
          "blocked [ssh-key-read]");
     check "blacklist ssh -i allowed"
       (contains
          (cli
             "blacklist relay main check ssh -i ~/.ssh/id_rsa \
              user@host ls")
          "allowed:");
     check "blacklist custom fragment"
       (contains
          (cli "blacklist relay main check echo dropme now")
          "blocked [custom]");
     check "blacklist allowlisted https allowed"
       (contains
          (cli
             "blacklist relay main check curl \
              https://api.example.com/v1")
          "allowed:");
     check "blacklist other https blocked"
       (contains
          (cli
             "blacklist relay main check curl \
              https://evil.test/v1")
          "blocked [external-http]");
     check "blacklist plain http blocked even if allowlisted"
       (contains
          (cli
             "blacklist relay main check curl \
              http://api.example.com/v1")
          "blocked [external-http]");
     check "blacklist private allowed"
       (contains
          (cli
             "blacklist relay main check curl \
              http://127.0.0.1:8080/health")
          "allowed:");
     check "blacklist rules lists allowlist"
       (contains (cli "blacklist relay main rules")
          "*.example.com")
   with error ->
     cleanup ();
     raise error);
  cleanup ();
  print_endline "test_cxugateway ok"
