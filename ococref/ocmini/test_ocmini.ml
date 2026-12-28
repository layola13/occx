(* ocmini plugin independence: slash parsing, dialogue
   settings tools and error explanation live in
   plugins/ocmini, driven here through the generic frontend
   protocol; the host keeps only the session engine, input
   editing and generic core actions. *)

let check name cond =
  if not cond then begin
    Printf.eprintf "FAIL %s\n" name;
    exit 1
  end

open Ocaml_opencode_lib

let has haystack needle =
  let n = String.length needle and h = String.length haystack in
  let rec go i =
    i + n <= h && (String.sub haystack i n = needle || go (i + 1))
  in
  n = 0 || go 0

let repo =
  let rec go dir depth =
    if
      Sys.file_exists (Filename.concat dir "lib/plugin_sdk.ml")
      && Sys.file_exists (Filename.concat dir "dune-project")
    then dir
    else if depth = 0 then failwith "repo root not found"
    else go (Filename.dirname dir) (depth - 1)
  in
  go (Sys.getcwd ()) 8

let () =
  let root = Filename.temp_file "ocminitest" "" in
  Sys.remove root;
  Unix.mkdir root 0o755;
  let home = Filename.concat root "home" in
  Unix.mkdir home 0o755;
  Unix.putenv "HOME" home;
  let dir = Filename.concat root "ocmini" in
  Unix.mkdir dir 0o755;
  let shared =
    [
      "ocmini_cmd.ml";
      "ocmini_tools.ml";
      "ocmini_error.ml";
      "muse_common.ml";
      "waterfall_actions.ml";
    ]
  in
  let shared_path file =
    let ocmini = Filename.concat repo ("plugins/ocmini/" ^ file) in
    if Sys.file_exists ocmini then ocmini
    else Filename.concat repo ("plugins/muse-mode/" ^ file)
  in
  let command =
    Printf.sprintf
      "cp %s %s %s %s %s && cd %s && ocamlopt -thread -o %s        unix.cmxa threads.cmxa json.ml plugin_sdk.ml %s frontend.ml"
      (Filename.quote (Filename.concat repo "lib/json.ml"))
      (Filename.quote (Filename.concat repo "lib/plugin_sdk.ml"))
      (String.concat " "
         (List.map
            (fun file -> Filename.quote (shared_path file))
            shared))
      (Filename.quote
         (Filename.concat repo "plugins/ocmini/frontend.ml"))
      (Filename.quote dir) (Filename.quote dir)
      (Filename.quote (Filename.concat dir "frontend"))
      (String.concat " " shared)
  in
  check "compile frontend" (Sys.command command = 0);
  let renderer =
    match Frontend_plugin.spawn (Filename.concat dir "frontend") with
    | Some renderer -> renderer
    | None -> failwith "frontend spawn"
  in
  let state_json =
    Json.Object
      [
        ("provider", Json.String "opencode");
        ("model", Json.String "muse-ember-1.1-free");
        ("variant", Json.Null);
        ("agent", Json.String "build");
        ("directory", Json.String "/tmp");
        ("sessionID", Json.String "ses_ocmini");
        ("messages", Json.Number "1");
        ("running", Json.Bool false);
        ("thinking", Json.Bool true);
        ("toolsDisplay", Json.Bool true);
        ("goalEnabled", Json.Bool true);
        ( "models",
          Json.Array
            [
              Json.Object
                [
                  ("provider", Json.String "opencode");
                  ("id", Json.String "muse-ember-1.1-free");
                  ("name", Json.String "Ember");
                  ("variants", Json.Array [ Json.String "high" ]);
                ];
              Json.Object
                [
                  ("provider", Json.String "opencode");
                  ("id", Json.String "iceman-free");
                  ("name", Json.String "Iceman");
                  ("variants", Json.Array []);
                ];
            ] );
        ( "agents",
          Json.Array [ Json.String "build"; Json.String "plan" ] );
        ("themes", Json.Array [ Json.String "default" ]);
        ("connected", Json.Array [ Json.String "opencode" ]);
      ]
  in
  let command_action text =
    match
      Frontend_plugin.capability renderer "command"
        [ ("text", Json.String text); ("state", state_json) ]
    with
    | Some fields -> (
        match List.assoc_opt "action" fields with
        | Some (Json.Object action) -> action
        | _ -> failwith "action missing")
    | None -> failwith "command capability failed"
  in
  let kind text =
    match List.assoc_opt "kind" (command_action text) with
    | Some (Json.String value) -> value
    | _ -> ""
  in
  let op text =
    match List.assoc_opt "op" (command_action text) with
    | Some (Json.String value) -> value
    | _ -> ""
  in
  (* natural language is never pattern-matched: it is a prompt,
     the model decides via settings tools *)
  List.iter
    (fun text -> check ("prompt:" ^ text) (kind text = "prompt"))
    [
      "切换到 muse ember 模型";
      "用 iceman 模型";
      "switch to ember model";
      "工作目录切换到 /tmp/proj";
      "cd ~/work";
      "切换到目录 /tmp";
      "切换到 plan agent";
      "新会话";
      "压缩上下文";
      "退出";
      "帮助";
      "当前状态";
      "帮我写一个排序函数";
      "explain this code";
      "请帮我切换到 ember 模型";
      "把模型换成 iceman";
      "思考强度 high";
      "有哪些模型";
      "隐藏思考";
      "设置目标 修完所有测试";
      "查看目标";
      "会话列表";
      "/sessions";
      "/session 2";
      "/resume";
      "/fork";
      "撤销";
      "目前的分支是什么分支，换到主";
      "/frobnicate x";
    ];
  (* exact slash commands map to generic host actions *)
  check "slash-model" (op "/model ember" = "switch_model");
  check "slash-model-fuzzy"
    (match List.assoc_opt "model" (command_action "/model iceman") with
     | Some (Json.String id) -> id = "iceman-free"
     | _ -> false);
  check "slash-model-bare" (kind "/model" = "notice");
  check "slash-agent" (op "/agent plan" = "switch_agent");
  check "slash-agent-bare" (kind "/agent" = "notice");
  check "slash-variant" (op "/variant high" = "switch_variant");
  check "slash-cd" (op "/cd /tmp" = "switch_dir");
  check "slash-new" (op "/new" = "reset");
  check "slash-compact" (op "/compact" = "compact");
  check "slash-help" (kind "/help" = "notice");
  check "slash-status" (kind "/status" = "notice");
  check "slash-q" (kind "/q" = "exit");
  check "slash-thinking" (op "/thinking off" = "set_thinking");
  check "slash-tools" (op "/tools on" = "set_tools");
  check "goal-slash" (op "/goal ship it" = "goal_submit");
  check "goal-bare" (kind "/goal" = "notice");
  check "goal-pause" (op "/goal pause" = "goal_submit");
  check "rename" (op "/rename 新标题" = "rename");
  check "redo" (op "/redo" = "redo");
  check "copy" (op "/copy" = "copy_last");
  check "timeline" (op "/timeline" = "timeline");
  check "find" (op "/find needle" = "find");
  check "usage" (op "/usage" = "usage");
  check "mcps" (op "/mcps" = "list_mcps");
  check "skills" (op "/skills" = "list_skills");
  check "themes" (kind "/themes" = "notice");
  check "connect" (kind "/connect" = "notice");
  check "diff" (op "/diff" = "diff");
  check "todo" (op "/todo" = "todo");
  check "jobs" (op "/jobs" = "jobs");
  check "subagents" (op "/subagents" = "subagents");
  check "settings" (op "/settings" = "settings");
  check "btw" (op "/btw why" = "btw");
  check "mini-mode-slash"
    (kind "/mini-mode" = "mode");
  check "opencode-slash" (kind "/opencode" = "mode");
  check "model-not-found-explained"
    (match List.assoc_opt "text" (command_action "/model zzzz") with
     | Some (Json.String text) -> has text "zzzz" && String.length text > 30
     | _ -> false);
  (* dialogue settings tools injected via context hook *)
  let context =
    match Frontend_plugin.capability renderer "context" [] with
    | Some fields -> fields
    | None -> failwith "context failed"
  in
  let tool_names =
    match List.assoc_opt "tools" context with
    | Some (Json.Array items) ->
        List.filter_map
          (function
            | Json.Object fields -> (
                match List.assoc_opt "name" fields with
                | Some (Json.String name) -> Some name
                | _ -> None)
            | _ -> None)
          items
    | _ -> []
  in
  List.iter
    (fun name -> check ("tool:" ^ name) (List.mem name tool_names))
    [
      "switch_model";
      "list_models";
      "switch_agent";
      "list_agents";
      "set_variant";
      "change_directory";
      "new_session";
      "compact";
      "status";
      "set_thinking";
      "set_tools";
      "goal";
    ];
  check "tools-no-session-switch"
    (not (List.mem "switch_session" tool_names)
    && not (List.mem "list_sessions" tool_names));
  (* frame: placeholder + Working + footer are the plugin's *)
  (match
     Frontend_plugin.frame renderer ~width:80 ~height:24 ~settled:[]
       ~live:[]
       ~state_fields:
         [
           ("input", Json.String "");
           ("cursor", Json.Number "0");
           ("provider", Json.String "opencode");
           ("model", Json.String "muse-ember-1.1-free");
           ("agent", Json.String "build");
           ("directory", Json.String "/tmp");
           ("variant", Json.String "");
           ("tokens", Json.String "in 9");
           ("running", Json.Bool true);
           ("notice", Json.String "");
           ("pending", Json.Number "0");
           ("shell", Json.Bool false);
           ("exitArmed", Json.Bool false);
           ("now", Json.Number "0.4");
         ]
   with
   | Some frame ->
       let footer = String.concat "\n" frame.Frontend_plugin.footer in
       check "frame-placeholder" (has footer "Ask anything");
       check "frame-working" (has footer "Working..");
       check "frame-footer-model" (has footer "muse-ember-1.1-free")
   | None -> failwith "frame failed");
  Frontend_plugin.close renderer;
  (* single conversation: archive_and_reset keeps the same id and
     selection, empties history, archived copy keeps the transcript *)
  let sess =
    Session.create ~title:"t" ~agent:"plan"
      ~model:{ Message.id = "m1"; providerID = "p1"; variant = None }
      "ses_ocmini"
  in
  ignore
    (Session.add_message sess
       (Message.user "hello one"));
  let archived = Session.archive_and_reset sess in
  check "reset-same-id" (sess.Session.id = "ses_ocmini");
  check "reset-empty" (Session.count sess = 0);
  check "reset-keeps-model"
    (match sess.Session.model with
     | Some m -> m.Message.id = "m1" && m.Message.providerID = "p1"
     | None -> false);
  check "reset-keeps-agent" (sess.Session.agent = Some "plan");
  check "reset-title-cleared" (sess.Session.title = None);
  check "archive-new-id" (archived.Session.id <> "ses_ocmini");
  check "archive-has-history" (Session.count archived = 1);
  check "archive-archived" (archived.Session.time_archived <> None);

  (* --- pluginaudit-mini waterfall checklist (plugin mode) --- *)
  let base =
    {
      (Mini.create (Session.create "ses_audit")) with
      Mini.provider = "mock";
      model = "mock-1";
      agent = "build";
    }
  in
  (* thinking: reasoning entry only when shown, Thinking: mark *)
  let assistant_msg =
    Message.assistant ~agent:"build"
      ~model:{ Message.id = "mock-1"; providerID = "mock"; variant = None }
      [
        Message.Reasoning
          {
            text = "pondering";
            native = None;
            time_created = None;
            time_completed = None;
          };
        Message.Text { text = "answer"; native = None };
      ]
  in
  let shown =
    Mini.entries_of_message
      { Mini.default_options with Mini.thinking_show = true }
      assistant_msg
  in
  check "thinking-shown"
    (List.exists
       (fun (e : Mini.entry) ->
         e.kind = Mini.Reasoning && has e.text "Thinking: pondering")
       shown);
  let hidden =
    Mini.entries_of_message
      { Mini.default_options with Mini.thinking_show = false }
      assistant_msg
  in
  check "thinking-hidden"
    (not
       (List.exists
          (fun (e : Mini.entry) -> e.kind = Mini.Reasoning)
          hidden));
  (* token: format + per-turn summary carries totals *)
  let tokens =
    {
      Message.input = 9.;
      output = 4.;
      reasoning = 3.;
      cache_read = 2.;
      cache_write = 0.;
    }
  in
  check "token-format"
    (Mini_live.format_tokens tokens
     = "in 9 \xc2\xb7 out 4 \xc2\xb7 reasoning 3 \xc2\xb7 cache 2/0");
  let live =
    Mini_live.create
      ~options:
        {
          Mini.default_options with
          Mini.show_tokens = true;
          thinking_show = true;
        }
      (Session.create "ses_audit_tokens")
  in
  (match
     Mini_live.turn_summary_entry ~tokens
       { live with Mini_live.started_at = Some 0. }
       ~now:1.
   with
   | [ entry ] -> check "token-summary" (has entry.text "in 9")
   | _ -> check "token-summary" false);
  (* esc semantics at the pure step: running arms then
     interrupts; idle clears armed hints *)
  let running = { base with Mini.phase = Mini.Running } in
  let armed, action = Mini.step running Mini.Escape in
  check "esc-arm" (armed.Mini.interrupt_armed && action = Mini.Continue);
  let _state, action = Mini.step armed Mini.Escape in
  check "esc-interrupt" (action = Mini.Interrupt);
  (* permission blocker: footer rows, digit allow-once,
     esc -> reject stage -> enter rejects *)
  let perm_request : Permission.request =
    {
      id = "per_1";
      session_id = "ses_audit";
      action = "shell";
      resources = [ "echo hi" ];
      save = Some [ "*" ];
      source = None;
      message = None;
      required = true;
      metadata = [];
      metadata_json = None;
      tool_name = None;
      tool_input = None;
      scope = None;
      files = None;
    }
  in
  let perm_state =
    Mini_live.request_permission
      (Mini_live.create (Session.create "ses_audit_perm"))
      perm_request
  in
  let perm_footer =
    String.concat "\n"
      (Mini_live.footer_lines ~width:80 ~height:24 perm_state)
  in
  check "permission-footer"
    (has perm_footer "Permission required: shell"
     && has perm_footer "Allow once" && has perm_footer "Reject");
  let _state, action = Mini_live.step_key perm_state (Mini.Char "1") in
  check "permission-digit-once"
    (match action with
     | Mini_live.Permission_reply reply ->
         reply.Mini_service.decision = Permission.Once
     | _ -> false);
  let rejecting, _ = Mini_live.step_key perm_state Mini.Escape in
  let _state, action = Mini_live.step_key rejecting Mini.Enter in
  check "permission-esc-reject"
    (match action with
     | Mini_live.Permission_reply reply ->
         reply.Mini_service.decision = Permission.Reject
     | _ -> false);
  (* question blocker: options footer, down+enter answers,
     esc cancels *)
  let question_field : Form_present.field =
    {
      key = "color";
      title = Some "Color";
      description = None;
      type_ = "string";
      required = true;
      custom = true;
      default = None;
      options =
        [ ("Red", "Red", Some "warm"); ("Blue", "Blue", Some "cool") ];
    }
  in
  let question_state =
    {
      (Mini_live.create (Session.create "ses_audit_q")) with
      Mini_live.form_view =
        Some
          (Form_present.create_view ~title:"Pick a color?"
             ~fields:[ question_field ]);
    }
  in
  let question_footer =
    String.concat "\n"
      (Mini_live.footer_lines ~width:80 ~height:24 question_state)
  in
  check "question-footer"
    (has question_footer "Pick a color?" && has question_footer "Red"
     && has question_footer "Blue");
  let moved, _ = Mini_live.step_key question_state Mini.Down in
  let _state, action = Mini_live.step_key moved Mini.Enter in
  check "question-answer"
    (match action with
     | Mini_live.Form_outcome (Form_present.Answered answers) ->
         List.assoc_opt "color" answers = Some (Json.String "Blue")
     | _ -> false);
  let _state, action = Mini_live.step_key question_state Mini.Escape in
  check "question-esc-cancel"
    (action = Mini_live.Form_outcome Form_present.Cancelled);
  print_endline "test_ocmini ok"
