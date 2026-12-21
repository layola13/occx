(* par220: Claude Agent accounts rotation, forkSession branching
   and the Claude web-search provider, against a fake `claude`
   that limits by config folder and writes real transcripts.
   No real claude account, no network. *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par220: " ^ name)

let contains haystack needle =
  let hl = String.length haystack and nl = String.length needle in
  let rec go i =
    i + nl <= hl && (String.sub haystack i nl = needle || go (i + 1))
  in
  nl = 0 || go 0

let temp_dir name =
  let dir =
    Filename.concat (Filename.get_temp_dir_name ())
      (Printf.sprintf "%s-%d-%d" name (Unix.getpid ())
         (Random.int 1_000_000))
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
mode_file = os.environ.get("FAKE_CLAUDE_MODE_FILE", "")
limit_file = os.environ.get("FAKE_CLAUDE_LIMIT_FILE", "")
config = os.environ.get("CLAUDE_CONFIG_DIR") or os.path.join(os.environ.get("HOME",""), ".claude")
def note(obj):
    if log:
        with open(log, "a") as f:
            f.write(json.dumps(obj) + "\n")
note({"spawn": sys.argv[1:], "cwd": os.getcwd(), "config": config})
sid = "fake-session"
for a in sys.argv[1:]:
    if a.startswith("--session-id="): sid = a.split("=",1)[1]
    if a.startswith("--resume="): sid = a.split("=",1)[1]
persist = "--no-session-persistence" not in sys.argv
def send(obj):
    sys.stdout.write(json.dumps(obj) + "\n"); sys.stdout.flush()
def transcript(entry):
    if not persist: return
    proj = os.path.join(config, "projects", "fake")
    os.makedirs(proj, exist_ok=True)
    with open(os.path.join(proj, sid + ".jsonl"), "a") as f:
        f.write(json.dumps(entry) + "\n")
def mode():
    try: return open(mode_file).read().strip()
    except Exception: return "text"
def limited():
    try: dirs = open(limit_file).read().strip().split(",")
    except Exception: dirs = []
    return os.path.basename(config) in dirs
usage = {"input_tokens":10,"cache_read_input_tokens":5,"cache_creation_input_tokens":2,"output_tokens":7}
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
            send({"type":"control_response","response":{"subtype":"success","request_id":rid,
              "response":{"commands":[],"agents":[],
                "models":[{"value":"opus","resolvedModel":"claude-opus-5-5","displayName":"Opus 5.5","supportedEffortLevels":["high"]}],
                "account":{"tokenSource":"oauth","apiProvider":"firstParty"},
                "claude_code_version":"2.1.302"}}})
        else:
            send({"type":"control_response","response":{"subtype":"success","request_id":rid,"response":{}}})
    elif t == "user":
        turn += 1
        m = mode()
        if frame.get("uuid"):
            transcript({"type":"user","uuid":frame["uuid"],"parentUuid":None,
                        "sessionId":sid,"message":frame["message"]})
        send({"type":"system","subtype":"init","session_id":sid,
              "mcp_servers":[{"name":"opencode","status":"connected","source":"sdk"}],
              "model":"claude-opus-5-5","claude_code_version":"2.1.302"})
        if m == "websearch":
            send({"type":"assistant","parent_tool_use_id":None,"uuid":"u-search","session_id":sid,
              "message":{"id":"msg_s","model":"claude-haiku","usage":usage,
                "content":[{"type":"tool_use","id":"toolu_s","name":"WebSearch","input":{"query":"q"}}]}})
            send({"type":"user","parent_tool_use_id":None,"uuid":"u-search-result","session_id":sid,
              "message":{"role":"user","content":[{"type":"tool_result","tool_use_id":"toolu_s","content":"x"}]},
              "tool_use_result":{"results":[
                "Node.js releases follow a schedule.",
                {"content":[{"title":"Node releases","url":"https://nodejs.org/releases"},
                            {"title":"Schedule","url":"https://example.com/schedule"}]}]}})
            send({"type":"assistant","parent_tool_use_id":None,"uuid":"u-answer","session_id":sid,
              "message":{"id":"msg_s2","model":"claude-haiku","usage":usage,
                "content":[{"type":"text","text":"claude answer"}]}})
            send({"type":"result","subtype":"success","is_error":False,"api_error_status":None,
              "result":"claude answer","stop_reason":"end_turn","num_turns":2,"usage":usage,"session_id":sid})
        elif m == "quota" or (m == "text" and limited()):
            send({"type":"rate_limit_event","session_id":sid,"rate_limit_info":
              {"status":"rejected","resetsAt":9999999999,"rateLimitType":"seven_day"}})
            send({"type":"assistant","parent_tool_use_id":None,"error":"rate_limit","uuid":"u-err","session_id":sid,
              "message":{"id":"msg_q","model":"claude-opus-5-5","content":[],"usage":usage}})
            send({"type":"result","subtype":"success","is_error":True,"api_error_status":429,
              "result":"You've hit your weekly limit","stop_reason":"end_turn","num_turns":1,"usage":usage,"session_id":sid})
        elif m == "limit-after-text" and limited():
            send({"type":"stream_event","parent_tool_use_id":None,"session_id":sid,
              "event":{"type":"message_start","message":{"id":"msg_1","model":"claude-opus-5-5","usage":usage}}})
            send({"type":"stream_event","parent_tool_use_id":None,"session_id":sid,
              "event":{"type":"content_block_start","index":0,"content_block":{"type":"text","text":""}}})
            send({"type":"stream_event","parent_tool_use_id":None,"session_id":sid,
              "event":{"type":"content_block_delta","index":0,"delta":{"type":"text_delta","text":"hello"}}})
            send({"type":"assistant","parent_tool_use_id":None,"error":"rate_limit","uuid":"u-err","session_id":sid,
              "message":{"id":"msg_1","model":"claude-opus-5-5","content":[],"usage":usage}})
            send({"type":"result","subtype":"success","is_error":True,"api_error_status":429,
              "result":"You've hit your limit","stop_reason":"end_turn","num_turns":1,"usage":usage,"session_id":sid})
        else:
            auuid = "u-hello-%s-%d" % (sid[:8], turn)
            send({"type":"stream_event","parent_tool_use_id":None,"session_id":sid,
              "event":{"type":"message_start","message":{"id":"msg_1","model":"claude-opus-5-5","usage":usage}}})
            send({"type":"stream_event","parent_tool_use_id":None,"session_id":sid,
              "event":{"type":"content_block_start","index":0,"content_block":{"type":"text","text":""}}})
            send({"type":"stream_event","parent_tool_use_id":None,"session_id":sid,
              "event":{"type":"content_block_delta","index":0,"delta":{"type":"text_delta","text":"hello"}}})
            send({"type":"stream_event","parent_tool_use_id":None,"session_id":sid,
              "event":{"type":"content_block_stop","index":0}})
            send({"type":"stream_event","parent_tool_use_id":None,"session_id":sid,
              "event":{"type":"message_stop"}})
            send({"type":"assistant","parent_tool_use_id":None,"uuid":auuid,"session_id":sid,
              "message":{"id":"msg_1","model":"claude-opus-5-5","usage":usage,
                "content":[{"type":"text","text":"hello"}]}})
            transcript({"type":"assistant","uuid":auuid,"parentUuid":frame.get("uuid"),
                        "sessionId":sid,"message":{"id":"msg_1","role":"assistant",
                        "content":[{"type":"text","text":"hello"}]}})
            send({"type":"result","subtype":"success","is_error":False,"api_error_status":None,
              "result":"hello","stop_reason":"end_turn","num_turns":1,"usage":usage,"session_id":sid})
|}

type fixture = {
  dir : string;
  home : string;
  log : string;
  mode_file : string;
  limit_file : string;
  getenv : string -> string option;
}

let setup () =
  Random.self_init ();
  let dir = temp_dir "par220" in
  let home = Filename.concat dir "home" in
  (try Unix.mkdir home 0o755 with _ -> ());
  let exe = Filename.concat dir "claude" in
  write exe fake_claude;
  Unix.chmod exe 0o755;
  let log = Filename.concat dir "log.jsonl" in
  let mode_file = Filename.concat dir "mode" in
  let limit_file = Filename.concat dir "limit" in
  write mode_file "text";
  write limit_file "";
  Unix.putenv "FAKE_CLAUDE_LOG" log;
  Unix.putenv "FAKE_CLAUDE_MODE_FILE" mode_file;
  Unix.putenv "FAKE_CLAUDE_LIMIT_FILE" limit_file;
  Unix.putenv "HOME" home;
  let getenv = function
    | "OPENCODE_CLAUDE_PATH" -> Some exe
    | "HOME" -> Some home
    | "PATH" -> Some "/usr/bin:/bin"
    | name -> Sys.getenv_opt name
  in
  { dir; home; log; mode_file; limit_file; getenv }

let user_message text : Message.t =
  Message.User
    { base = Message.base (); text; files = None; agents = None; skills = None }

let assistant_message text : Message.t =
  Message.Assistant
    {
      base = Message.base ();
      agent = "build";
      model = { Message.id = "opus"; providerID = "claude-agent"; variant = None };
      credentialID = None;
      content = [ Message.Text { text; native = None } ];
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

let run fx ~storage ?session_id ?source_id ?(config_dirs = []) ?(connection = [])
    ~history ~emit () =
  Claude_agent.run
    {
      Claude_agent.session_id;
      source_id;
      config_dirs;
      watch = None;
      model = "opus";
      effort = Some "high";
      max_output_tokens = None;
      connection;
      system =
        Claude_agent.primary_system ~role:(Some "You are build.")
          ~instructions:"Project instructions.";
      prompt = Claude_agent.prompt_of_history history;
      tools = [];
      emit;
      directory = fx.dir;
      getenv = fx.getenv;
      storage;
    }

let spawns fx =
  read fx.log |> String.split_on_char '\n'
  |> List.filter (fun line -> contains line {|"spawn"|})

let spawn_configs fx =
  spawns fx
  |> List.map (fun line ->
         match Json.parse line with
         | Ok json -> (
             match Json.find "config" json with
             | Some (Json.String config) -> Filename.basename config
             | _ -> "?")
         | Error _ -> "?")

let text_of events =
  List.filter_map
    (function Turn.Text_delta { text; _ } -> Some text | _ -> None)
    events
  |> String.concat ""

let account_dir fx name = Filename.concat fx.dir name

(* ---------- rotation ---------- *)

let test_rotation () =
  let fx = setup () in
  let a = account_dir fx "a" and b = account_dir fx "b" in
  write fx.limit_file "a";
  let storage = Claude_agent.memory_storage () in
  let events = ref [] in
  run fx ~storage ~session_id:"ses_rot" ~config_dirs:[ a; b ]
    ~connection:[ ("CLAUDE_CONFIG_DIR", a) ]
    ~history:[ user_message "hi" ]
    ~emit:(fun event -> events := !events @ [ event ])
    ();
  check "rotated text once" (text_of !events = "hello");
  check "rotated spawns" (spawn_configs fx = [ "a"; "b" ]);
  check "own account saved"
    (storage.get "accounts/ses_rot" = Some (Json.String b));
  check "last account saved"
    (storage.get "last-account" = Some (Json.String b));
  (* next turn stays on b and reuses its process *)
  let events2 = ref [] in
  run fx ~storage ~session_id:"ses_rot" ~config_dirs:[ a; b ]
    ~connection:[ ("CLAUDE_CONFIG_DIR", a) ]
    ~history:
      [ user_message "hi"; assistant_message "hello"; user_message "again" ]
    ~emit:(fun event -> events2 := !events2 @ [ event ])
    ();
  check "stays text" (text_of !events2 = "hello");
  check "stays process" (spawn_configs fx = [ "a"; "b" ]);
  Claude_agent.retire "ses_rot";
  (* a new chat starts on the account that last worked *)
  let events3 = ref [] in
  run fx ~storage ~session_id:"ses_new" ~config_dirs:[ a; b ]
    ~connection:[ ("CLAUDE_CONFIG_DIR", a) ]
    ~history:[ user_message "hi" ]
    ~emit:(fun event -> events3 := !events3 @ [ event ])
    ();
  check "new chat on last" (spawn_configs fx = [ "a"; "b"; "b" ]);
  Claude_agent.retire "ses_new"

let test_rotation_all_refuse () =
  let fx = setup () in
  let a = account_dir fx "a" and b = account_dir fx "b" in
  write fx.limit_file "a,b";
  let storage = Claude_agent.memory_storage () in
  let events = ref [] in
  let failure =
    try
      run fx ~storage ~session_id:"ses_refused" ~config_dirs:[ a; b ]
        ~connection:[ ("CLAUDE_CONFIG_DIR", a) ]
        ~history:[ user_message "hi" ]
        ~emit:(fun event -> events := !events @ [ event ])
        ();
      None
    with Claude_agent.Failure failure -> Some failure
  in
  (match failure with
   | Some failure ->
       check "all refuse limited" failure.limited;
       check "all refuse message" (contains failure.message "weekly limit")
   | None -> check "all refuse raised" false);
  check "all refuse tried both" (spawn_configs fx = [ "a"; "b" ]);
  check "all refuse no text" (text_of !events = "");
  check "all refuse keeps account" (storage.get "accounts/ses_refused" = None);
  check "all refuse keeps last" (storage.get "last-account" = None);
  Claude_agent.retire "ses_refused"

let test_rotation_shown_and_key () =
  let fx = setup () in
  let a = account_dir fx "a" and b = account_dir fx "b" in
  write fx.mode_file "limit-after-text";
  write fx.limit_file "a";
  let storage = Claude_agent.memory_storage () in
  let events = ref [] in
  let failure =
    try
      run fx ~storage ~session_id:"ses_shown" ~config_dirs:[ a; b ]
        ~connection:[ ("CLAUDE_CONFIG_DIR", a) ]
        ~history:[ user_message "hi" ]
        ~emit:(fun event -> events := !events @ [ event ])
        ();
      None
    with Claude_agent.Failure failure -> Some failure
  in
  check "shown raised" (failure <> None);
  check "shown text kept" (text_of !events = "hello");
  check "shown no rotation" (spawn_configs fx = [ "a" ]);
  check "shown no account" (storage.get "accounts/ses_shown" = None);
  Claude_agent.retire "ses_shown";
  (* an API key skips rotation entirely *)
  let fx = setup () in
  let a = account_dir fx "a" and b = account_dir fx "b" in
  write fx.limit_file "a";
  let storage = Claude_agent.memory_storage () in
  let failure =
    try
      run fx ~storage ~session_id:"ses_key" ~config_dirs:[ a; b ]
        ~connection:
          [ ("CLAUDE_CONFIG_DIR", a); ("ANTHROPIC_API_KEY", "sk-test") ]
        ~history:[ user_message "hi" ] ~emit:(fun _ -> ()) ();
      None
    with Claude_agent.Failure failure -> Some failure
  in
  check "key raised" (failure <> None);
  check "key no rotation" (spawn_configs fx = [ "a" ]);
  check "key no account" (storage.get "accounts/ses_key" = None);
  Claude_agent.retire "ses_key"

(* ---------- fork branching ---------- *)

let test_changed_branch () =
  let fx = setup () in
  let storage = Claude_agent.memory_storage () in
  run fx ~storage ~session_id:"ses_branch" ~history:[ user_message "hi" ]
    ~emit:(fun _ -> ()) ();
  run fx ~storage ~session_id:"ses_branch"
    ~history:
      [ user_message "hi"; assistant_message "hello"; user_message "again" ]
    ~emit:(fun _ -> ()) ();
  let before = Claude_agent.record_get storage "ses_branch" None in
  check "branch record" (before <> None);
  let original_id =
    (Option.get before).Claude_agent.claude_session_id
  in
  (* undo: resubmit a different question in place of "again" *)
  let events = ref [] in
  run fx ~storage ~session_id:"ses_branch"
    ~history:
      [
        user_message "hi";
        assistant_message "hello";
        user_message "another replacement";
      ]
    ~emit:(fun event -> events := !events @ [ event ])
    ();
  check "branch text" (text_of !events = "hello");
  let after = Claude_agent.record_get storage "ses_branch" None in
  let fork_id = (Option.get after).Claude_agent.claude_session_id in
  check "branch forked session" (fork_id <> original_id);
  let log = read fx.log in
  check "branch resumes fork" (contains log ("--resume=" ^ fork_id));
  check "branch sends only replacement"
    (contains log "another replacement"
    && not (contains log "conversation-checkpoint"));
  (* the fork transcript carries remapped uuids *)
  let fork_path =
    Filename.concat
      (Filename.concat (Filename.concat fx.home ".claude") "projects")
      (Filename.concat "fake" (fork_id ^ ".jsonl"))
  in
  let fork_text = read fork_path in
  check "fork transcript written" (fork_text <> "");
  check "fork transcript session" (contains fork_text fork_id);
  check "fork transcript prefix" (contains fork_text {|"hello"|});
  Claude_agent.retire "ses_branch"

let test_side_call_snapshot () =
  let fx = setup () in
  let storage = Claude_agent.memory_storage () in
  run fx ~storage ~session_id:"ses_side" ~history:[ user_message "hi" ]
    ~emit:(fun _ -> ()) ();
  let primary =
    (Option.get (Claude_agent.record_get storage "ses_side" None))
      .Claude_agent.claude_session_id
  in
  let events = ref [] in
  run fx ~storage ~source_id:"ses_side"
    ~history:
      [
        user_message "hi";
        assistant_message "hello";
        user_message "Summarize";
      ]
    ~emit:(fun event -> events := !events @ [ event ])
    ();
  check "side text" (text_of !events = "hello");
  let log = read fx.log in
  check "side resumes a fork"
    (contains log "--resume=" && not (contains log ("--resume=" ^ primary)));
  check "side sends only task"
    (contains log "Summarize" && not (contains log "conversation-checkpoint"));
  (* the temporary branch transcript is deleted, the primary's
     record is untouched, and the primary process still serves *)
  let projects =
    Filename.concat
      (Filename.concat (Filename.concat fx.home ".claude") "projects")
      "fake"
  in
  let files = Sys.readdir projects |> Array.to_list in
  check "side branch deleted" (files = [ primary ^ ".jsonl" ]);
  let record = Claude_agent.record_get storage "ses_side" None in
  check "side keeps primary record"
    ((Option.get record).Claude_agent.claude_session_id = primary);
  let spawns_before = List.length (spawns fx) in
  run fx ~storage ~session_id:"ses_side"
    ~history:
      [ user_message "hi"; assistant_message "hello"; user_message "again" ]
    ~emit:(fun _ -> ()) ();
  check "primary process reused" (List.length (spawns fx) = spawns_before);
  Claude_agent.retire "ses_side"

let test_fork_source_account () =
  let fx = setup () in
  let a = account_dir fx "a" and b = account_dir fx "b"
  and c = account_dir fx "c" in
  write fx.limit_file "a";
  let storage = Claude_agent.memory_storage () in
  run fx ~storage ~session_id:"ses_parent" ~config_dirs:[ a; b; c ]
    ~connection:[ ("CLAUDE_CONFIG_DIR", a) ]
    ~history:[ user_message "hi" ] ~emit:(fun _ -> ()) ();
  check "parent on b" (storage.get "accounts/ses_parent" = Some (Json.String b));
  (* move the newest account away: only the parent's saved
     account can steer the fork to b *)
  storage.set "last-account" (Json.String c);
  Claude_agent.retire "ses_parent";
  let events = ref [] in
  run fx ~storage ~session_id:"ses_child" ~source_id:"ses_parent"
    ~config_dirs:[ a; b; c ]
    ~connection:[ ("CLAUDE_CONFIG_DIR", a) ]
    ~history:
      [
        user_message "hi";
        assistant_message "hello";
        user_message "A forked question";
      ]
    ~emit:(fun event -> events := !events @ [ event ])
    ();
  check "child text" (text_of !events = "hello");
  check "child starts on parent account" (spawn_configs fx = [ "a"; "b"; "b" ]);
  check "child account saved"
    (storage.get "accounts/ses_child" = Some (Json.String b));
  check "child forked transcript" (contains (read fx.log) "--resume=");
  Claude_agent.retire "ses_child"

let test_side_call_rotation () =
  let fx = setup () in
  let a = account_dir fx "a" and b = account_dir fx "b" in
  let storage = Claude_agent.memory_storage () in
  run fx ~storage ~session_id:"ses_chat" ~config_dirs:[ a; b ]
    ~connection:[ ("CLAUDE_CONFIG_DIR", a) ]
    ~history:[ user_message "hi" ] ~emit:(fun _ -> ()) ();
  check "chat on a" (storage.get "accounts/ses_chat" = Some (Json.String a));
  write fx.limit_file "a";
  let events = ref [] in
  run fx ~storage ~source_id:"ses_chat" ~config_dirs:[ a; b ]
    ~connection:[ ("CLAUDE_CONFIG_DIR", a) ]
    ~history:
      [
        user_message "hi";
        assistant_message "hello";
        user_message "Summarize";
      ]
    ~emit:(fun event -> events := !events @ [ event ])
    ();
  check "side rotated text" (text_of !events = "hello");
  check "side rotated spawns" (spawn_configs fx = [ "a"; "a"; "b" ]);
  check "side does not move chat"
    (storage.get "accounts/ses_chat" = Some (Json.String a));
  check "side moves last" (storage.get "last-account" = Some (Json.String b));
  Claude_agent.retire "ses_chat"

(* ---------- pure pieces ---------- *)

let test_pure () =
  (* boundary stops before a pending tool call *)
  let prompt =
    Claude_agent.prompt_of_history
      [
        user_message "hi";
        assistant_message "hello";
        user_message "again";
      ]
  in
  let groups = Claude_agent.groups prompt in
  let record =
    {
      Claude_agent.claude_session_id = "sid";
      history =
        List.mapi
          (fun index (g : Claude_agent.group) ->
            {
              Claude_agent.hash = g.hash;
              claude_message_id = Some (Printf.sprintf "m%d" index);
            })
          groups;
      interrupted = false;
    }
  in
  (match Claude_agent.boundary prompt (Some record) with
   | Some (message_id, start, history) ->
       check "boundary assistant" (message_id = "m1");
       check "boundary start" (start = 2);
       check "boundary history" (List.length history = 2)
   | None -> check "boundary found" false);
  check "boundary no record" (Claude_agent.boundary prompt None = None);
  (* fork_transcript remaps uuids and parents *)
  let fx = setup () in
  let projects =
    Filename.concat
      (Filename.concat (Filename.concat fx.home ".claude") "projects")
      "fake"
  in
  (try Unix.mkdir (Filename.concat fx.home ".claude") 0o755 with _ -> ());
  (try
     Unix.mkdir
       (Filename.concat (Filename.concat fx.home ".claude") "projects")
       0o755
   with _ -> ());
  (try Unix.mkdir projects 0o755 with _ -> ());
  write
    (Filename.concat projects "src.jsonl")
    ({|{"type":"user","uuid":"u1","parentUuid":null,"sessionId":"src","message":{"role":"user","content":"hi"}}|}
    ^ "\n"
    ^ {|{"type":"assistant","uuid":"u2","parentUuid":"u1","sessionId":"src","message":{"role":"assistant","content":"hello"}}|}
    ^ "\n"
    ^ {|{"type":"user","uuid":"u3","parentUuid":"u2","sessionId":"src","message":{"role":"user","content":"again"}}|}
    ^ "\n");
  (match
     Claude_agent.fork_transcript ~getenv:fx.getenv ~config_dir:None "src" "u2"
   with
   | Some (fork_id, mapping) ->
       check "fork mapping" (List.length mapping = 2);
       let text = read (Filename.concat projects (fork_id ^ ".jsonl")) in
       check "fork prefix only"
         (contains text "hello" && not (contains text "again"));
       check "fork new uuids" (not (contains text {|"uuid":"u1"|}));
       let parent = List.assoc "u1" mapping in
       check "fork parent remapped"
         (contains text (Printf.sprintf {|"parentUuid":"%s"|} parent))
   | None -> check "fork created" false);
  check "fork missing boundary"
    (Claude_agent.fork_transcript ~getenv:fx.getenv ~config_dir:None "src"
       "nope"
    = None);
  check "fork missing transcript"
    (Claude_agent.fork_transcript ~getenv:fx.getenv ~config_dir:None "gone"
       "u1"
    = None);
  (* search results decoding *)
  let frame =
    match
      Json.parse
        {|{"type":"user","tool_use_result":{"results":["summary note",{"content":[{"title":"T","url":"https://x"}]}]}}|}
    with
    | Ok json -> json
    | Error _ -> failwith "frame parse"
  in
  (match Claude_agent.search_results_of_frame frame with
   | Some [ hit ] ->
       check "summary rides first"
         (contains hit.title "Summary of all results below"
         && hit.content = Some "summary note" && hit.url = "https://x")
   | _ -> check "summary rides first" false);
  let malformed =
    match Json.parse {|{"type":"user","tool_use_result":{"results":[42]}}|} with
    | Ok json -> json
    | Error _ -> failwith "frame parse"
  in
  check "malformed results ignored"
    (Claude_agent.search_results_of_frame malformed = None)

(* ---------- web search ---------- *)

let test_websearch () =
  let fx = setup () in
  write fx.mode_file "websearch";
  let found =
    Claude_agent.web_search ~getenv:fx.getenv ~connection:[]
      ~query:"Node.js release schedule"
  in
  check "search count" (List.length found = 2);
  (match found with
   | first :: second :: _ ->
       check "search summary title"
         (contains first.title "Summary of all results below, written by Claude");
       check "search summary content"
         (match first.content with
          | Some content -> contains content "Node.js"
          | None -> false);
       check "search second plain"
         (second.title = "Schedule" && second.content = None)
   | _ -> check "search shape" false);
  let log = read fx.log in
  check "search argv tools" (contains log "--tools=WebSearch");
  check "search argv haiku" (contains log "--model=haiku");
  check "search argv no persist" (contains log "--no-session-persistence");
  check "search argv thinking" (contains log "--thinking=disabled");
  check "search system relay" (contains log "web search relay");
  check "search query verbatim" (contains log "Node.js release schedule");
  check "search no hooks" (not (contains log "hookCallbackIds"));
  (* missing claude wording *)
  let failure =
    try
      ignore
        (Claude_agent.web_search
           ~getenv:(function "PATH" -> Some "/nonexistent" | _ -> None)
           ~connection:[] ~query:"q");
      None
    with Claude_agent.Failure failure -> Some failure
  in
  (match failure with
   | Some failure ->
       check "search missing wording"
         (failure.message
         = "Install Claude Code and run `claude auth login` first")
   | None -> check "search missing raised" false)

let () =
  test_pure ();
  test_rotation ();
  test_rotation_all_refuse ();
  test_rotation_shown_and_key ();
  test_changed_branch ();
  test_side_call_snapshot ();
  test_fork_source_account ();
  test_side_call_rotation ();
  test_websearch ();
  Claude_agent.close_all ();
  print_endline "par220 ok"
