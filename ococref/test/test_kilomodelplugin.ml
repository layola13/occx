(* kilomodel plugin: KiloCode free models split out of cxu.
   Eligibility (isFree / :free / -free), default pick
   (kilo-auto/free first), sync into opencode config as
   provider kilocode (openai-response, auth none,
   User-Agent opencode-kilo-provider), remove. Runs the
   plugin CLI against a 127.0.0.1 mock catalog. *)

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
      else if depth = 0 then failwith "repo root not found"
      else go (Filename.dirname dir) (depth - 1)
    in
    go (Sys.getcwd ()) 6
  in
  let plugin = Filename.concat repo "plugins/kilomodel" in
  let home = Filename.temp_file "kilomodel-home" "" in
  Sys.remove home;
  Unix.mkdir home 0o755;
  let config_dir =
    Filename.concat home ".config/opencode"
  in
  ignore
    (Sys.command
       (Printf.sprintf "mkdir -p %s" (Filename.quote config_dir)));
  write_file
    (Filename.concat config_dir "opencode.json")
    "{\"provider\":{\"keepme\":{\"npm\":\"x\"}}}\n";
  (* mock catalog on 127.0.0.1 *)
  let mock = Filename.concat home "mock.py" in
  write_file mock
    "import http.server, json\n\
     class H(http.server.BaseHTTPRequestHandler):\n\
    \    def log_message(self,*a): pass\n\
    \    def do_GET(self):\n\
    \        assert self.headers.get('User-Agent')=='opencode-kilo-provider'\n\
    \        assert 'Authorization' not in self.headers\n\
    \        body=json.dumps({'data':[\n\
    \          {'id':'paid/pro','name':'Paid'},\n\
    \          {'id':'kilo-auto/free','name':'Kilo Auto','isFree':True,'context_length':256000,'top_provider':{'max_completion_tokens':8192},'architecture':{'modality':'text+image->text','input_modalities':['text','image']},'supported_parameters':['tools','tool_choice','reasoning']},\n\
    \          {'id':'a/b:free'},\n\
    \          {'id':'c/d-free'},\n\
    \          {'id':'kilo-auto/free'}]}).encode()\n\
    \        self.send_response(200)\n\
    \        self.send_header('Content-Length',str(len(body)))\n\
    \        self.end_headers(); self.wfile.write(body)\n\
    \    def do_POST(self):\n\
    \        assert self.path.endswith('/responses')\n\
    \        assert self.headers.get('User-Agent')=='opencode-kilo-provider'\n\
    \        payload=json.loads(self.rfile.read(int(self.headers.get('Content-Length') or 0)))\n\
    \        assert payload['model']=='kilo-auto/free' and payload['input']=='hi'\n\
    \        body=json.dumps({'output_text':'hello from kilo'}).encode()\n\
    \        self.send_response(200)\n\
    \        self.send_header('Content-Length',str(len(body)))\n\
    \        self.end_headers(); self.wfile.write(body)\n\
     http.server.HTTPServer(('127.0.0.1',18937),H).serve_forever()\n";
  let mock_pid =
    Unix.create_process "python3"
      [| "python3"; mock |]
      Unix.stdin Unix.stdout Unix.stderr
  in
  Unix.sleepf 0.7;
  let env =
    Printf.sprintf
      "HOME=%s KILOMODEL_BASE_URL=http://127.0.0.1:18937/api/openrouter"
      (Filename.quote home)
  in
  let cli args =
    run_capture
      (Printf.sprintf "%s %s %s 2>&1" env
         (Filename.quote (Filename.concat plugin "kilomodel"))
         args)
  in
  (try
     let out = cli "fetch" in
     check "fetch count" (contains out "fetched 3");
     check "default star" (contains out "* kilocode/kilo-auto/free");
     check "paid excluded" (not (contains out "paid/pro"));
     let config =
       read_file (Filename.concat config_dir "opencode.json")
     in
     check "keepme preserved" (contains config "keepme");
     check "provider kilocode" (contains config "\"kilocode\"");
     check "openai-response npm"
       (contains config "@ai-sdk/openai");
     check "ua header" (contains config "opencode-kilo-provider");
     check "auth none no apiKey"
       (not (contains config "apiKey"));
     check "context limit" (contains config "256000");
     check "output limit" (contains config "8192");
     check "tool_call true"
       (contains config "\"tool_call\": true");
     check "reasoning true"
       (contains config "\"reasoning\": true");
     check "vision modality" (contains config "\"image\"");
     check "free cost" (contains config "\"cost\"");
     check "list caps" (contains out "[tools]");
     let out = cli "test" in
     check "probe ok" (contains out "kilomodel test ok");
     check "probe reply" (contains out "hello from kilo");
     let out = cli "use" in
     check "use default"
       (contains out "kilocode/kilo-auto/free");
     let out = cli "status" in
     check "status catalog" (contains out "source catalog");
     let out = cli "remove" in
     check "remove" (contains out "removed provider kilocode");
     let config =
       read_file (Filename.concat config_dir "opencode.json")
     in
     check "kilocode gone" (not (contains config "kilocode"));
     check "keepme still there" (contains config "keepme")
   with exn ->
     (try Unix.kill mock_pid Sys.sigterm with _ -> ());
     raise exn);
  (try Unix.kill mock_pid Sys.sigterm with _ -> ());
  print_endline "test_kilomodelplugin ok"
