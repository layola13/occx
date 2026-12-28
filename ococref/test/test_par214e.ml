(* par214e: Claude Agent runtime wiring MVP.
   Fake `claude` subprocess replaying the recordings-fixture wire
   shapes (initialize/hooks/sdkMcpServers, stream_event, assistant
   tool_use, hook_callback, mcp_message park/resume, result,
   rate_limit_event, probe). No real claude account, no network. *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par214e: " ^ name)

let contains haystack needle =
  let hl = String.length haystack and nl = String.length needle in
  let rec go i =
    i + nl <= hl && (String.sub haystack i nl = needle || go (i + 1))
  in
  nl = 0 || go 0

let temp_dir name =
  let dir =
    Filename.concat (Filename.get_temp_dir_name ())
      (Printf.sprintf "%s-%d" name (Unix.getpid ()))
  in
  (try Unix.mkdir dir 0o755 with Unix.Unix_error (Unix.EEXIST, _, _) -> ());
  dir

let write path text =
  let channel = open_out_bin path in
  output_string channel text;
  close_out channel

let read path =
  try
    let channel = open_in_bin path in
    Fun.protect
      ~finally:(fun () -> close_in_noerr channel)
      (fun () -> really_input_string channel (in_channel_length channel))
  with Sys_error _ -> ""

let fake_claude =
  {|#!/usr/bin/env python3
import json, os, sys
log = os.environ.get("FAKE_CLAUDE_LOG", "")
mode = os.environ.get("FAKE_CLAUDE_MODE", "text")
def note(obj):
    if log:
        with open(log, "a") as f:
            f.write(json.dumps(obj) + "\n")
note({"spawn": sys.argv[1:], "env": {k: os.environ.get(k) for k in
  ["CLAUDE_CODE_ENTRYPOINT","CLAUDE_CODE_DISABLE_CLAUDE_MDS","ENABLE_TOOL_SEARCH",
   "MAX_MCP_OUTPUT_TOKENS","CLAUDE_CODE_SIMPLE","ANTHROPIC_API_KEY","CLAUDE_CONFIG_DIR"]}})
sid = "fake-session"
for a in sys.argv[1:]:
    if a.startswith("--session-id="): sid = a.split("=",1)[1]
    if a.startswith("--resume="): sid = a.split("=",1)[1]
def send(obj):
    sys.stdout.write(json.dumps(obj) + "\n"); sys.stdout.flush()
def account():
    if mode == "logged-out": return {"tokenSource": "none"}
    return {"tokenSource": "oauth", "apiProvider": "firstParty"}
def models():
    return [
      {"value":"default","resolvedModel":"claude-opus-5-5","displayName":"Default (recommended)","supportedEffortLevels":["low","high"]},
      {"value":"opus","resolvedModel":"claude-opus-5-5","displayName":"Opus 5.5","supportedEffortLevels":["low","medium","high","xhigh","max"]},
      {"value":"sonnet","resolvedModel":"claude-sonnet-5-5","displayName":"Sonnet 5.5","supportedEffortLevels":["low","high"]}]
turn = 0
for line in sys.stdin:
    line = line.strip()
    if not line: continue
    frame = json.loads(line)
    note({"recv": frame})
    t = frame.get("type")
    if t == "control_request":
        req = frame.get("request", {})
        sub = req.get("subtype")
        rid = frame.get("request_id")
        if sub == "initialize":
            version = "2.1.100" if mode == "old" else "2.1.302"
            send({"type":"control_response","response":{"subtype":"success","request_id":rid,
              "response":{"commands":[],"agents":[],"models":models(),"account":account(),
                          "claude_code_version":version}}})
        elif sub == "get_context_usage":
            send({"type":"control_response","response":{"subtype":"success","request_id":rid,
              "response":{"rawMaxTokens":200000,"maxTokens":200000}}})
        elif sub == "interrupt":
            send({"type":"control_response","response":{"subtype":"success","request_id":rid,"response":{}}})
        else:
            send({"type":"control_response","response":{"subtype":"success","request_id":rid,"response":{}}})
    elif t == "user":
        turn += 1
        # transcript for resume checks
        home = os.environ.get("HOME","")
        proj = os.path.join(home, ".claude", "projects", "fake")
        os.makedirs(proj, exist_ok=True)
        with open(os.path.join(proj, sid + ".jsonl"), "a") as f:
            f.write(json.dumps(frame) + "\n")
        send({"type":"system","subtype":"init","session_id":sid,
              "mcp_servers":[{"name":"opencode","status":"connected","source":"sdk"}],
              "model":"claude-opus-5-5","claude_code_version":"2.1.302"})
        usage = {"input_tokens":10,"cache_read_input_tokens":5,"cache_creation_input_tokens":2,"output_tokens":7}
        if mode == "quota":
            send({"type":"rate_limit_event","session_id":sid,"rate_limit_info":
              {"status":"rejected","resetsAt":9999999999,"rateLimitType":"five_hour"}})
            send({"type":"assistant","parent_tool_use_id":None,"error":"rate_limit","uuid":"u-err","session_id":sid,
              "message":{"id":"msg_q","model":"claude-opus-5-5","content":[],"usage":usage}})
            send({"type":"result","subtype":"success","is_error":True,"api_error_status":429,
              "result":"","stop_reason":"end_turn","num_turns":1,"usage":usage,"session_id":sid})
        elif mode == "tools" and turn == 1:
            send({"type":"stream_event","parent_tool_use_id":None,"session_id":sid,
              "event":{"type":"message_start","message":{"id":"msg_t","model":"claude-opus-5-5","usage":usage}}})
            send({"type":"assistant","parent_tool_use_id":None,"uuid":"u-tool","session_id":sid,
              "message":{"id":"msg_t","model":"claude-opus-5-5","usage":usage,
                "content":[{"type":"tool_use","id":"toolu_1","name":"lookup","input":{"key":"a"}}]}})
            send({"type":"control_request","request_id":"hook-pre-1","request":
              {"subtype":"hook_callback","callback_id":"hook_0","tool_use_id":"toolu_1",
               "input":{"hook_event_name":"PreToolUse","tool_name":"mcp__opencode__lookup","tool_use_id":"toolu_1"}}})
            # read hook response
            resp = json.loads(sys.stdin.readline()); note({"recv": resp})
            send({"type":"control_request","request_id":"mcp-1","request":
              {"subtype":"mcp_message","server_name":"opencode","message":
                {"jsonrpc":"2.0","id":2,"method":"tools/call",
                 "params":{"name":"lookup","arguments":{"key":"a"},"_meta":{"claudecode/toolUseId":"toolu_1"}}}}})
            send({"type":"stream_event","parent_tool_use_id":None,"session_id":sid,
              "event":{"type":"message_stop"}})
            # parked: next frame is the mcp response (resume) or interrupt (cancel)
            resp = json.loads(sys.stdin.readline()); note({"recv": resp})
            if resp.get("type") == "control_request" and resp.get("request",{}).get("subtype") == "interrupt":
                send({"type":"control_response","response":{"subtype":"success",
                      "request_id":resp.get("request_id"),"response":{}}})
                send({"type":"result","subtype":"error_during_execution","is_error":True,
                  "errors":["interrupted"],"stop_reason":None,"num_turns":1,"usage":usage,"session_id":sid})
                # pending clear may answer the mcp frame; drain one more if present
                continue
            send({"type":"control_request","request_id":"hook-post-1","request":
              {"subtype":"hook_callback","callback_id":"hook_1","tool_use_id":"toolu_1",
               "input":{"hook_event_name":"PostToolUse","tool_name":"mcp__opencode__lookup","tool_use_id":"toolu_1"}}})
            resp = json.loads(sys.stdin.readline()); note({"recv": resp})
            send({"type":"user","parent_tool_use_id":None,"uuid":"u-result","session_id":sid,
              "message":{"role":"user","content":[{"type":"tool_result","tool_use_id":"toolu_1",
                "content":[{"type":"text","text":"LILAC-HERON"}]}]}})
            send({"type":"stream_event","parent_tool_use_id":None,"session_id":sid,
              "event":{"type":"message_start","message":{"id":"msg_t2","model":"claude-opus-5-5","usage":usage}}})
            send({"type":"stream_event","parent_tool_use_id":None,"session_id":sid,
              "event":{"type":"content_block_start","index":0,"content_block":{"type":"text","text":""}}})
            send({"type":"stream_event","parent_tool_use_id":None,"session_id":sid,
              "event":{"type":"content_block_delta","index":0,"delta":{"type":"text_delta","text":"done"}}})
            send({"type":"stream_event","parent_tool_use_id":None,"session_id":sid,
              "event":{"type":"content_block_stop","index":0}})
            send({"type":"stream_event","parent_tool_use_id":None,"session_id":sid,
              "event":{"type":"message_stop"}})
            send({"type":"assistant","parent_tool_use_id":None,"uuid":"u-done","session_id":sid,
              "message":{"id":"msg_t2","model":"claude-opus-5-5","usage":usage,
                "content":[{"type":"text","text":"done"}]}})
            send({"type":"result","subtype":"success","is_error":False,"api_error_status":None,
              "result":"done","stop_reason":"end_turn","num_turns":2,"usage":usage,"session_id":sid})
        else:
            send({"type":"stream_event","parent_tool_use_id":None,"session_id":sid,
              "event":{"type":"message_start","message":{"id":"msg_1","model":"claude-opus-5-5","usage":usage}}})
            send({"type":"stream_event","parent_tool_use_id":None,"session_id":sid,
              "event":{"type":"content_block_start","index":0,"content_block":{"type":"text","text":""}}})
            send({"type":"stream_event","parent_tool_use_id":None,"session_id":sid,
              "event":{"type":"content_block_delta","index":0,"delta":{"type":"text_delta","text":"hello"}}})
            send({"type":"rate_limit_event","session_id":sid,"rate_limit_info":
              {"status":"allowed","resetsAt":9999999999,"rateLimitType":"five_hour"}})
            send({"type":"stream_event","parent_tool_use_id":None,"session_id":sid,
              "event":{"type":"content_block_stop","index":0}})
            send({"type":"stream_event","parent_tool_use_id":None,"session_id":sid,
              "event":{"type":"message_delta","usage":usage}})
            send({"type":"stream_event","parent_tool_use_id":None,"session_id":sid,
              "event":{"type":"message_stop"}})
            send({"type":"assistant","parent_tool_use_id":None,"uuid":"u-hello","session_id":sid,
              "message":{"id":"msg_1","model":"claude-opus-5-5","usage":usage,
                "content":[{"type":"text","text":"hello"}]}})
            send({"type":"result","subtype":"success","is_error":False,"api_error_status":None,
              "result":"hello","stop_reason":"end_turn","num_turns":1,"usage":usage,"session_id":sid})
|}

let setup mode =
  let dir = temp_dir ("par214e-" ^ mode) in
  let home = Filename.concat dir "home" in
  (try Unix.mkdir home 0o755 with _ -> ());
  let exe = Filename.concat dir "claude" in
  write exe fake_claude;
  Unix.chmod exe 0o755;
  let log = Filename.concat dir "log.jsonl" in
  (try Unix.unlink log with Unix.Unix_error _ -> ());
  Unix.putenv "FAKE_CLAUDE_LOG" log;
  Unix.putenv "FAKE_CLAUDE_MODE" mode;
  Unix.putenv "HOME" home;
  Unix.putenv "CLAUDE_CODE_SIMPLE" "1";
  let getenv = function
    | "OPENCODE_CLAUDE_PATH" -> Some exe
    | "HOME" -> Some home
    | "PATH" -> Some "/usr/bin:/bin"
    | name -> Sys.getenv_opt name
  in
  (dir, home, exe, log, getenv)

let user_message text : Message.t =
  Message.User
    {
      base = Message.base ();
      text;
      files = None;
      agents = None;
      skills = None;
    }

let assistant_message content : Message.t =
  Message.Assistant
    {
      base = Message.base ();
      agent = "build";
      model = { Message.id = "opus"; providerID = "claude-agent"; variant = None };
      credentialID = None;
      content;
      snapshot = None;
      finish = Some "stop";
      rawFinish = None;
      native = None;
      cost = None;
      tokens = None;
      error = None;
      retry = None;
      time_first_token = None;
      time_streamed = None;
      time_completed = None;
    }

let run_request ~getenv ~storage ~session_id ~history ~tools ~emit =
  Claude_agent.run
    {
      Claude_agent.session_id;
      source_id = None;
      config_dirs = [];
      watch = None;
      model = "opus";
      effort = Some "high";
      max_output_tokens = None;
      connection = [];
      system =
        Claude_agent.primary_system ~role:(Some "You are build.")
          ~instructions:"Project instructions.";
      prompt = Claude_agent.prompt_of_history history;
      tools;
      emit;
      directory = Sys.getcwd ();
      getenv;
      storage;
    }

let lookup_tool =
  {
    Claude_agent_proc.name = "lookup";
    description = "Look up a marker.";
    input_schema =
      Json.Object
        [
          ("type", Json.String "object");
          ( "properties",
            Json.Object
              [ ("key", Json.Object [ ("type", Json.String "string") ]) ] );
        ];
  }

(* ---------- pure protocol pieces ---------- *)

let test_pure () =
  let argv =
    Claude_agent_proc.argv ~model:(Some "opus") ~effort:(Some "high")
      ~include_partial:true ~session_id:(Some "sid-1") ~resume:None
      ~persist:true
  in
  check "argv model" (List.mem "--model=opus" argv);
  check "argv thinking" (List.mem "--thinking=adaptive" argv);
  check "argv effort" (List.mem "--effort=high" argv);
  check "argv dontAsk" (List.mem "--permission-mode=dontAsk" argv);
  check "argv allowedTools" (List.mem "--allowedTools=mcp__opencode__*" argv);
  check "argv session" (List.mem "--session-id=sid-1" argv);
  let probe_argv =
    Claude_agent_proc.argv ~model:None ~effort:None ~include_partial:false
      ~session_id:None ~resume:None ~persist:false
  in
  check "probe no persist" (List.mem "--no-session-persistence" probe_argv);
  check "probe no model"
    (not (List.exists (fun a -> contains a "--model") probe_argv));
  (* connection env *)
  let getenv = function "HOME" -> Some "/home/tester" | _ -> None in
  let env =
    Claude_agent_proc.connection_env getenv
      ~settings:
        (Some
           (Json.Object
              [
                ("baseURL", Json.String "https://example.invalid");
                ("apiKey", Json.String "sk-test");
                ("authToken", Json.String "tok");
                ("configDir", Json.String "~/.claude-work");
              ]))
      ~headers:(Some [ ("x-extra", "1") ])
      ~body:(Some (Json.Object [ ("k", Json.String "v") ]))
  in
  check "env baseURL"
    (List.assoc_opt "ANTHROPIC_BASE_URL" env
    = Some "https://example.invalid");
  check "env apiKey" (List.assoc_opt "ANTHROPIC_API_KEY" env = Some "sk-test");
  check "env configDir expanded"
    (List.assoc_opt "CLAUDE_CONFIG_DIR" env
    = Some "/home/tester/.claude-work");
  check "env headers"
    (List.assoc_opt "ANTHROPIC_CUSTOM_HEADERS" env = Some "x-extra: 1");
  check "env body"
    (List.assoc_opt "CLAUDE_CODE_EXTRA_BODY" env = Some {|{"k":"v"}|});
  (* withoutDefaultFolder *)
  let stripped =
    Claude_agent_proc.without_default_folder getenv
      [ ("CLAUDE_CONFIG_DIR", "/home/tester/.claude") ]
  in
  check "default folder unnamed" (stripped = []);
  let kept =
    Claude_agent_proc.without_default_folder
      (function
        | "HOME" -> Some "/home/tester"
        | "CLAUDE_CONFIG_DIR" -> Some "/elsewhere"
        | _ -> None)
      [ ("CLAUDE_CONFIG_DIR", "/home/tester/.claude") ]
  in
  check "default folder kept when inherited" (kept <> []);
  (* initialize shape *)
  let init =
    Claude_agent_proc.initialize_request
      ~system:(Claude_agent_proc.Preset_append "append-text")
      ~tools:[ lookup_tool ] ()
  in
  let text = Json.to_string init in
  check "init hooks" (contains text {|"hookCallbackIds":["hook_0"]|});
  check "init manifest" (contains text "sdkMcpServerManifests");
  check "init alwaysLoad" (contains text "anthropic/alwaysLoad");
  check "init maxResult" (contains text "500000");
  check "init append" (contains text {|"appendSystemPrompt":"append-text"|});
  check "init aliases" (contains text {|"toolAliases":{"lookup":"mcp__opencode__lookup"}|});
  check "init skills" (contains text {|"skills":[]|});
  (* system instructions stripping *)
  let instructions =
    Claude_agent.instructions_of_system_parts
      [
        "baseline prompt";
        "Today's date: 2026-12-21\n\nHere is some useful information about \
         the environment you are running in:\n<env>\n</env>\n\nProject \
         rules.";
      ]
  in
  check "instructions stripped" (instructions = "Project rules.");
  (* decide / catch-up *)
  let prompt =
    Claude_agent.prompt_of_history
      [ user_message "hi"; assistant_message [ Message.Text { text = "hello"; native = None } ] ]
  in
  let decision, start = Claude_agent.decide prompt None in
  check "decide fresh" (decision = Claude_agent.Fresh && start = 0);
  let groups = Claude_agent.groups prompt in
  let record =
    {
      Claude_agent.claude_session_id = "sid";
      history =
        List.map
          (fun (g : Claude_agent.group) ->
            { Claude_agent.hash = g.hash; claude_message_id = None })
          groups;
      interrupted = false;
    }
  in
  let prompt2 =
    Claude_agent.prompt_of_history
      [
        user_message "hi";
        assistant_message [ Message.Text { text = "hello"; native = None } ];
        user_message "again";
      ]
  in
  let decision, start = Claude_agent.decide prompt2 (Some record) in
  check "decide continue" (decision = Claude_agent.Continue && start = 2);
  let changed =
    Claude_agent.prompt_of_history
      [ user_message "different"; user_message "again" ]
  in
  let decision, _ = Claude_agent.decide changed (Some record) in
  check "decide changed/fresh"
    (decision = Claude_agent.Changed || decision = Claude_agent.Fresh);
  let blocks = Claude_agent.catch_up_content prompt2 0 in
  check "catch-up checkpoint"
    (contains (Json.to_string (Json.Array blocks)) "conversation-checkpoint");
  (* version gate *)
  check "version old"
    (Claude_agent.version_error (Some "2.1.100") <> None);
  check "version ok" (Claude_agent.version_error (Some "2.1.302") = None);
  check "context version"
    (Claude_agent.supports_context (Some "2.1.302")
    && not (Claude_agent.supports_context (Some "2.1.250")))

(* ---------- probe + catalog ---------- *)

let test_probe_catalog () =
  let _dir, _home, exe, log, getenv = setup "text" in
  let probe =
    Claude_agent.probe ~getenv ~executable:exe ~directory:(Sys.getcwd ())
      ~connection:[] ()
  in
  check "probe version" (probe.version = Some "2.1.302");
  check "probe models" (List.length probe.models = 3);
  check "probe logged in" (Claude_agent.is_logged_in probe.account);
  check "probe sent no user" (not (contains (read log) {|"type":"user"|}));
  let saved =
    [
      {
        Claude_agent.id = "old-model";
        name = "Old";
        efforts = [];
        context_window = Some 200_000;
        resolved_model = Some "claude-old";
        hidden = false;
      };
    ]
  in
  let catalog = Claude_agent.catalog_from_probe probe.models saved in
  check "catalog drops default"
    (not (List.exists (fun (m : Claude_agent.catalog_model) -> m.id = "default") catalog));
  let opus =
    List.find (fun (m : Claude_agent.catalog_model) -> m.id = "opus") catalog
  in
  check "catalog opus efforts" (List.mem "max" opus.efforts);
  let old =
    List.find (fun (m : Claude_agent.catalog_model) -> m.id = "old-model") catalog
  in
  check "catalog old hidden" old.hidden;
  let info = Claude_agent.model_info_of_catalog opus in
  check "model name brand" (info.name = "Claude Opus 5.5");
  check "model package" (info.package = Some "aisdk:@opencode/claude-agent");
  (* probe discovery measured the window (fake claude reports
     rawMaxTokens 200000); unmeasured models keep the 1M default *)
  check "model context measured" (info.limit_context = 200_000);
  check "model output unknown" (info.limit_output = 0);
  check "model capabilities"
    (info.capabilities.tools
    && info.capabilities.input = [ "text"; "image"; "pdf" ]);
  check "model variants"
    (List.exists
       (fun (v : Models_catalog.variant) -> v.id = "high")
       info.variants);
  check "model no cost" (info.cost = []);
  let old_info = Claude_agent.model_info_of_catalog old in
  check "old deprecated" (old_info.status = "deprecated");
  (* storage round trip + inject *)
  let storage = Claude_agent.memory_storage () in
  Claude_agent.catalog_save storage catalog;
  check "catalog storage"
    (List.length (Claude_agent.catalog_load storage) = List.length catalog);
  let injected = Claude_agent.inject_catalog [] catalog in
  check "inject provider"
    (List.exists
       (fun (s : Models_catalog.snapshot) ->
         s.provider.id = "claude-agent"
         && s.provider.package = "aisdk:@opencode/claude-agent")
       injected);
  (* logged out + missing *)
  let _dir, _home, _exe, _log, getenv = setup "logged-out" in
  let status =
    Claude_agent.refresh_status ~getenv ~directory:(Sys.getcwd ())
      ~connection:[]
  in
  (match Claude_agent.status_problem status with
   | Some (message, _) ->
       check "logged-out wording" (contains message "claude auth login")
   | None -> check "logged-out wording" false);
  let missing =
    Claude_agent.refresh_status
      ~getenv:(function "PATH" -> Some "/nonexistent" | _ -> None)
      ~directory:(Sys.getcwd ()) ~connection:[]
  in
  (match Claude_agent.status_problem missing with
   | Some (message, Some url) ->
       check "missing wording" (contains message "not installed");
       check "missing url" (url = "https://code.claude.com/docs/en/setup")
   | _ -> check "missing wording" false)

(* ---------- text turn + continue + changed ---------- *)

let test_text_turn () =
  let _dir, _home, _exe, log, getenv = setup "text" in
  let storage = Claude_agent.memory_storage () in
  let events = ref [] in
  run_request ~getenv ~storage ~session_id:(Some "ses_text")
    ~history:[ user_message "hi" ] ~tools:[ lookup_tool ]
    ~emit:(fun event -> events := !events @ [ event ]);
  let text =
    List.filter_map
      (function Turn.Text_delta { text; _ } -> Some text | _ -> None)
      !events
    |> String.concat ""
  in
  check "text delta" (text = "hello");
  let finish =
    List.find_map
      (function
        | Turn.Finish { finish; usage; native } -> Some (finish, usage, native)
        | _ -> None)
      !events
  in
  (match finish with
   | Some (finish, Some usage, Some native) ->
       check "finish stop" (finish.reason = Turn.Stop);
       check "usage input" (usage.inputTokens = Some 17.);
       check "usage output" (usage.outputTokens = Some 7.);
       check "rateLimit metadata"
         (contains
            (Json.to_string
               (Claude_agent.json_of_message_json (Message.Object native)))
            "rateLimit")
   | _ -> check "finish present" false);
  let log_text = read log in
  check "spawn isolation entrypoint"
    (contains log_text {|"CLAUDE_CODE_ENTRYPOINT": "opencode"|});
  check "spawn isolation simple unset"
    (contains log_text {|"CLAUDE_CODE_SIMPLE": null|});
  check "user client_composed" (contains log_text "client_composed");
  check "initialize append runtime"
    (contains log_text "runtime_info");
  let record = Claude_agent.record_get storage "ses_text" None in
  check "record saved" (record <> None);
  (* continue: same process, only the new user message *)
  let events2 = ref [] in
  run_request ~getenv ~storage ~session_id:(Some "ses_text")
    ~history:
      [
        user_message "hi";
        assistant_message [ Message.Text { text = "hello"; native = None } ];
        user_message "again";
      ]
    ~tools:[ lookup_tool ]
    ~emit:(fun event -> events2 := !events2 @ [ event ]);
  let spawns =
    String.split_on_char '\n' (read log)
    |> List.filter (fun line -> contains line {|"spawn"|})
    |> List.length
  in
  check "continue reuses process" (spawns = 1);
  (* changed history: fresh process + checkpoint replay *)
  run_request ~getenv ~storage ~session_id:(Some "ses_text")
    ~history:
      [
        user_message "completely different";
        assistant_message [ Message.Text { text = "other"; native = None } ];
        user_message "next";
      ]
    ~tools:[ lookup_tool ] ~emit:(fun _ -> ());
  let log_text = read log in
  let spawns =
    String.split_on_char '\n' log_text
    |> List.filter (fun line -> contains line {|"spawn"|})
    |> List.length
  in
  check "changed respawns" (spawns = 2);
  check "changed checkpoint replay"
    (contains log_text "conversation-checkpoint");
  Claude_agent.retire "ses_text"

(* ---------- tools park / resume ---------- *)

let test_tools_park () =
  let _dir, _home, _exe, log, getenv = setup "tools" in
  let storage = Claude_agent.memory_storage () in
  let events = ref [] in
  run_request ~getenv ~storage ~session_id:(Some "ses_tools")
    ~history:[ user_message "look it up" ] ~tools:[ lookup_tool ]
    ~emit:(fun event -> events := !events @ [ event ]);
  let call =
    List.find_map
      (function
        | Turn.Tool_call { id; name; _ } -> Some (id, name) | _ -> None)
      !events
  in
  check "tool call mapped" (call = Some ("toolu_1", "lookup"));
  let finish =
    List.find_map
      (function Turn.Finish { finish; _ } -> Some finish | _ -> None)
      !events
  in
  check "park finish tool-calls"
    (match finish with
     | Some finish -> finish.reason = Turn.Tool_calls
     | None -> false);
  (* step 2: tool result (with a pdf file -> PostToolUse replacement) *)
  let events2 = ref [] in
  run_request ~getenv ~storage ~session_id:(Some "ses_tools")
    ~history:
      [
        user_message "look it up";
        assistant_message
          [
            Message.Tool
              {
                id = "toolu_1";
                name = "lookup";
                executed = None;
                native = None;
                state =
                  Message.Completed
                    {
                      input = [ ("key", Message.String "a") ];
                      content =
                        [
                          Message.ToolText { text = "LILAC-HERON" };
                          Message.ToolFile
                            {
                              uri = "JVBERi0=";
                              mime = "application/pdf";
                              name = Some "marker.pdf";
                            };
                        ];
                      metadata = None;
                    };
                time_created = 0L;
                time_ran = None;
                time_completed = None;
              };
          ];
      ]
    ~tools:[ lookup_tool ]
    ~emit:(fun event -> events2 := !events2 @ [ event ]);
  let text =
    List.filter_map
      (function Turn.Text_delta { text; _ } -> Some text | _ -> None)
      !events2
    |> String.concat ""
  in
  check "resume text" (text = "done");
  let log_text = read log in
  check "mcp response sent" (contains log_text "mcp_response");
  check "mcp result text" (contains log_text "LILAC-HERON");
  check "posttool replacement" (contains log_text "updatedMCPToolOutput");
  let user_frames =
    String.split_on_char '\n' log_text
    |> List.filter (fun line -> contains line {|"type": "user"|})
    |> List.length
  in
  check "one user message for parked turn" (user_frames = 1);
  Claude_agent.retire "ses_tools"

(* ---------- quota ---------- *)

let test_quota () =
  let _dir, _home, _exe, _log, getenv = setup "quota" in
  let storage = Claude_agent.memory_storage () in
  let failure =
    try
      run_request ~getenv ~storage ~session_id:(Some "ses_quota")
        ~history:[ user_message "hi" ] ~tools:[] ~emit:(fun _ -> ());
      None
    with Claude_agent.Failure failure -> Some failure
  in
  (match failure with
   | Some failure ->
       check "quota limited" failure.limited;
       check "quota retryAfter" (failure.retry_after_ms <> None);
       check "quota body window"
         (match failure.body with
          | Some body -> contains body "five_hour"
          | None -> false);
       check "quota message" (contains failure.message "limit")
   | None -> check "quota raised" false);
  Claude_agent.retire "ses_quota";
  (* runner mapping: route + provider.quota, never retryable *)
  check "route package"
    (Runner_provider.route_of_package "@opencode/claude-agent"
    = Some Runner_provider.Claude_agent);
  check "route aisdk package"
    (Runner_provider.route_of_package "aisdk:@opencode/claude-agent"
    = Some Runner_provider.Claude_agent);
  let _dir, _home, _exe, _log, getenv = setup "quota" in
  let snapshot =
    Claude_agent.snapshot_of_catalog
      [
        {
          Claude_agent.id = "opus";
          name = "Opus 5.5";
          efforts = [ "high" ];
          context_window = None;
          resolved_model = Some "claude-opus-5-5";
          hidden = false;
        };
      ]
  in
  let credentials = Credential.create_store () in
  ignore
    (Credential.create credentials ~integration_id:"claude-agent"
       (Credential.External { method_id = "claude-login"; metadata = None }));
  let config =
    Runner_provider.create ~catalog:[ snapshot ] ~credentials ~getenv
      ~claude_storage:(Claude_agent.memory_storage ()) ()
  in
  let request : Session_runner.request =
    {
      session_id = "ses_runner_quota";
      agent = Agent.default_info "build";
      model =
        { Message.id = "opus"; providerID = "claude-agent"; variant = None };
      step = 0;
      attempt = 0;
      last_step = false;
      system = [ "baseline"; "instructions" ];
      history = [ user_message "hi" ];
    }
  in
  (match Runner_provider.stream config request with
   | Error error ->
       check ("runner quota type: " ^ error.error.type_ ^ " " ^ error.error.message) (error.error.type_ = "provider.quota");
       check "runner quota no retry" (not error.retryable);
       check "runner quota retryAfter" (error.error.retryAfterMs <> None)
   | Ok _ -> check "runner quota error" false);
  Claude_agent.retire "ses_runner_quota"

(* ---------- idle retire + resume ---------- *)

let test_idle_resume () =
  let _dir, _home, _exe, log, getenv = setup "text" in
  let storage = Claude_agent.memory_storage () in
  run_request ~getenv ~storage ~session_id:(Some "ses_idle")
    ~history:[ user_message "hi" ] ~tools:[] ~emit:(fun _ -> ());
  Claude_agent.idle_ms := 1;
  Unix.sleepf 0.05;
  Claude_agent.sweep_once ();
  Claude_agent.idle_ms := 5 * 60_000;
  run_request ~getenv ~storage ~session_id:(Some "ses_idle")
    ~history:
      [
        user_message "hi";
        assistant_message [ Message.Text { text = "hello"; native = None } ];
        user_message "again";
      ]
    ~tools:[] ~emit:(fun _ -> ());
  let log_text = read log in
  let spawns =
    String.split_on_char '\n' log_text
    |> List.filter (fun line -> contains line {|"spawn"|})
    |> List.length
  in
  check "idle retire respawns" (spawns = 2);
  check "resume arg" (contains log_text "--resume=");
  Claude_agent.retire "ses_idle";
  (* remove deletes record *)
  Claude_agent.remove ~getenv ~storage "ses_idle";
  check "record removed"
    (Claude_agent.record_get storage "ses_idle" None = None)

let () =
  test_pure ();
  test_probe_catalog ();
  test_text_turn ();
  test_tools_park ();
  test_quota ();
  test_idle_resume ();
  Claude_agent.close_all ();
  print_endline "par214e ok"
