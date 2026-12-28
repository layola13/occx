(* muse-mode + ocmini plugin independence: the muse/mini core
   logic (slash table, dialogue tools, memory, instruction,
   header/status/help) lives in the plugin packages, not the
   host lib. This test compiles both plugins from source and
   drives them through the generic host protocols (tui
   dispatch + frontend context/command/tool/header/frame). *)

open Ocaml_opencode_lib

let check name condition =
  if not condition then failwith ("check failed: " ^ name)

let contains haystack needle =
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

let shared_sources =
  [
    "ocmini_cmd.ml";
    "ocmini_tools.ml";
    "ocmini_error.ml";
    "muse_common.ml";
    "waterfall_actions.ml";
  ]

let shared_path file =
  let ocmini = Filename.concat repo ("plugins/ocmini/" ^ file) in
  if Sys.file_exists ocmini then ocmini
  else Filename.concat repo ("plugins/muse-mode/" ^ file)

let build_plugin root name =
  let src = Filename.concat repo ("plugins/" ^ name) in
  let dir = Filename.concat root name in
  Unix.mkdir dir 0o755;
  List.iter
    (fun part ->
      let command =
        Printf.sprintf
          "cp %s %s %s %s %s && cd %s && ocamlopt -thread -o %s \
           unix.cmxa threads.cmxa json.ml plugin_sdk.ml %s %s"
          (Filename.quote (Filename.concat repo "lib/json.ml"))
          (Filename.quote (Filename.concat repo "lib/plugin_sdk.ml"))
          (String.concat " "
             (List.map
                (fun file -> Filename.quote (shared_path file))
                shared_sources))
          (Filename.quote (Filename.concat src (part ^ ".ml")))
          (Filename.quote dir) (Filename.quote dir)
          (Filename.quote (Filename.concat dir part))
          (String.concat " " shared_sources)
          (Filename.quote (part ^ ".ml"))
      in
      check ("compile " ^ name ^ " " ^ part) (Sys.command command = 0))
    [ "server"; "tui"; "frontend" ];
  dir

let state_json =
  Json.Object
    [
      ("provider", Json.String "opencode");
      ("model", Json.String "muse-ember-1.1-free");
      ("variant", Json.Null);
      ("agent", Json.String "build");
      ("directory", Json.String "/tmp");
      ("sessionID", Json.String "ses_muse");
      ("messages", Json.Number "3");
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
                ("provider", Json.String "edenai");
                ("id", Json.String "ember-pro");
                ("name", Json.String "Ember Pro");
                ("variants", Json.Array []);
              ];
          ] );
      ( "agents",
        Json.Array [ Json.String "build"; Json.String "plan" ] );
      ("themes", Json.Array [ Json.String "default" ]);
      ("connected", Json.Array [ Json.String "opencode" ]);
    ]

let capability renderer kind fields =
  match Frontend_plugin.capability renderer kind fields with
  | Some fields -> fields
  | None -> failwith ("capability " ^ kind ^ " failed")

let action_of fields =
  match List.assoc_opt "action" fields with
  | Some (Json.Object action) -> action
  | _ -> failwith "action missing"

let field_str fields name =
  match List.assoc_opt name fields with
  | Some (Json.String value) -> value
  | _ -> ""

let command renderer text =
  action_of
    (capability renderer "command"
       [ ("text", Json.String text); ("state", state_json) ])

let tool renderer name input =
  capability renderer "tool"
    [
      ("name", Json.String name);
      ("input", input);
      ("state", state_json);
    ]

let () =
  (* slash table / muse tools now live in the plugins and are
     exercised below through the generic host protocol *)
  (* plain-language errors: never a bare code, raw kept, idempotent *)
  let explained = Plugin_sdk.fe_explain_error "429" in
  check "explain 429"
    (contains explained "限流"
     && contains explained "怎么办"
     && contains explained "原始错误：429");
  check "explain idempotent"
    (Plugin_sdk.fe_explain_error explained = explained);
  check "explain free limit"
    (contains
       (Plugin_sdk.fe_explain_error "FreeUsageLimitError retryAfterMs: 120000")
       "免费模型额度用完了");
  check "explain 401"
    (contains (Plugin_sdk.fe_explain_error "401 Unauthorized")
       "身份验证没通过");
  check "explain unknown keeps raw"
    (contains (Plugin_sdk.fe_explain_error "weird boom")
       "原始错误：weird boom");
  check "explain empty" (Plugin_sdk.fe_explain_error "  " = "");
  check "looks error" (Plugin_sdk.fe_looks_like_error "503 overloaded");
  check "looks notice" (not (Plugin_sdk.fe_looks_like_error "steering queued prompt"));
  (* snapshot parsers tolerate old hosts (fields absent) *)
  check "question absent" (Plugin_sdk.fe_question (Json.Object []) = None);
  check "goal absent" (Plugin_sdk.fe_goal (Json.Object []) = None);
  check "agents absent" (Plugin_sdk.fe_agents (Json.Object []) = []);
  check "approval absent" (Plugin_sdk.fe_approval (Json.Object []) = None);
  let root = Filename.temp_file "museplugin" "" in
  Sys.remove root;
  Unix.mkdir root 0o755;
  let home = Filename.concat root "home" in
  Unix.mkdir home 0o755;
  Unix.putenv "HOME" home;
  let write path text =
    let oc = open_out path in
    output_string oc text;
    close_out oc
  in
  write (Filename.concat home "MEMORY.md")
    "# MEMORY\n\n- 偏好简短中文回复\n- 项目代号 alpha\n";
  write (Filename.concat home "USER.md") "# USER\n\n- 时区 Asia/Shanghai\n";
  let muse_dir = build_plugin root "muse-mode" in
  let ocmini_dir = build_plugin root "ocmini" in
  (* tui parts: slash namespaces + mode dispatch *)
  let check_tui dir slash mode =
    match Tui_plugin_js.load dir with
    | Error message -> failwith ("tui load: " ^ message)
    | Ok loaded ->
        check "tui slash"
          (List.exists
             (fun (c : Tui_plugin_js.command) ->
               c.slash_name = Some slash)
             loaded.commands);
        check "tui opencode slash"
          (List.exists
             (fun (c : Tui_plugin_js.command) ->
               c.slash_name = Some "opencode")
             loaded.commands);
        (match Tui_plugin_js.dispatch loaded ~id:slash () with
         | Ok _ -> check "tui mode" (loaded.pending_mode = Some mode)
         | Error m -> failwith ("dispatch: " ^ m));
        (match Tui_plugin_js.dispatch loaded ~id:"opencode" () with
         | Ok _ ->
             check "tui back" (loaded.pending_mode = Some "opencode")
         | Error m -> failwith ("dispatch back: " ^ m));
        Tui_plugin_js.deactivate loaded
  in
  check_tui muse_dir "muse-mode" "muse";
  check_tui ocmini_dir "mini-mode" "mini";
  (* muse frontend: global session, tools, slash, memory *)
  let renderer =
    match
      Frontend_plugin.spawn (Filename.concat muse_dir "frontend")
    with
    | Some renderer -> renderer
    | None -> failwith "muse frontend spawn"
  in
  check "muse global session"
    (renderer.Frontend_plugin.session_id = Some "ses_muse"
    && renderer.Frontend_plugin.global_session);
  check "muse blockers declared" renderer.Frontend_plugin.blockers;
  let context = capability renderer "context" [] in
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
  check "muse tools injected"
    (List.for_all
       (fun name -> List.mem name tool_names)
       [
         "switch_model";
         "list_models";
         "muse_status";
         "muse_settings";
         "muse_memory";
         "muse_remember";
         "muse_goals";
       ]);
  let header = capability renderer "header" [ ("state", state_json) ] in
  check "muse header"
    (contains (field_str header "text") "单一全局对话");
  let action = command renderer "/muse-memory" in
  check "muse-memory notice"
    (field_str action "kind" = "notice"
    && contains (field_str action "text") "偏好简短中文回复"
    && contains (field_str action "text") "Asia/Shanghai");
  let action = command renderer "/muse-status" in
  check "muse-status notice"
    (contains (field_str action "text") "单一全局对话 ses_muse");
  let action = command renderer "/model ember" in
  check "slash switch_model fuzzy to free"
    (field_str action "kind" = "host"
    && field_str action "op" = "switch_model"
    && field_str action "provider" = "opencode"
    && field_str action "model" = "muse-ember-1.1-free");
  let action = command renderer "切换到 ember 模型" in
  check "natural language is prompt"
    (field_str action "kind" = "prompt");
  (* original slash preserved inside the plugin: /models,
     /compact, /goal family *)
  let action = command renderer "/models" in
  check "orig models"
    (field_str action "kind" = "notice"
    && contains (field_str action "text") "muse-ember-1.1-free");
  let action = command renderer "/compact" in
  check "orig compact"
    (field_str action "kind" = "host"
    && field_str action "op" = "compact");
  let action = command renderer "/goal" in
  check "goal view" (field_str action "kind" = "notice");
  let action = command renderer "/goal 把测试跑绿" in
  check "goal set"
    (field_str action "kind" = "host"
    && field_str action "op" = "goal_submit"
    && field_str action "text" = "/goal 把测试跑绿");
  let action = command renderer "/goal pause" in
  check "goal pause"
    (field_str action "op" = "goal_submit"
    && field_str action "text" = "/goal pause");
  let action = command renderer "/mini-mode" in
  check "mode switch mini"
    (field_str action "kind" = "mode"
    && field_str action "mode" = "mini");
  let result =
    tool renderer "muse_remember"
      (Json.Object [ ("text", Json.String "新偏好：先给结论") ])
  in
  check "muse_remember result"
    (contains (field_str result "result") "Remembered in");
  let action = command renderer "/muse-memory" in
  check "remember reload"
    (contains (field_str action "text") "先给结论");
  let result =
    tool renderer "switch_model"
      (Json.Object [ ("model", Json.String "ember") ])
  in
  check "tool switch_model action"
    (field_str (action_of result) "op" = "switch_model");
  (* frame rendering still the plugin's *)
  (match
     Frontend_plugin.frame renderer ~width:80 ~height:24
       ~settled:[ ("user", "hello", "") ] ~live:[]
       ~state_fields:
         [
           ("input", Json.String "");
           ("cursor", Json.Number "0");
           ("provider", Json.String "opencode");
           ("model", Json.String "muse-ember-1.1-free");
           ("agent", Json.String "build");
           ("tokens", Json.String "");
           ("running", Json.Bool false);
           ("notice", Json.String "");
           ("pending", Json.Number "0");
           ("exitArmed", Json.Bool false);
           ("now", Json.Number "0");
         ]
   with
   | Some frame ->
       check "muse frame"
         (List.exists
            (fun line -> contains line "Muse")
            (frame.Frontend_plugin.settled
            @ frame.Frontend_plugin.footer))
   | None -> failwith "muse frame failed");
  Frontend_plugin.close renderer;
  (* ocmini frontend: declared session, no muse tools *)
  let renderer =
    match
      Frontend_plugin.spawn (Filename.concat ocmini_dir "frontend")
    with
    | Some renderer -> renderer
    | None -> failwith "ocmini frontend spawn"
  in
  check "mini declared session"
    (renderer.Frontend_plugin.session_id = Some "ses_ocmini"
    && not renderer.Frontend_plugin.global_session);
  check "mini blockers declared" renderer.Frontend_plugin.blockers;
  let context = capability renderer "context" [] in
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
  check "mini tools without muse"
    (List.mem "switch_model" tool_names
    && not (List.mem "muse_status" tool_names));
  let action = command renderer "/help" in
  check "mini help" (contains (field_str action "text") "直接对话");
  let action = command renderer "/opencode" in
  check "mini back"
    (field_str action "kind" = "mode"
    && field_str action "mode" = "opencode");
  let result = tool renderer "list_models" (Json.Object []) in
  check "tool list_models"
    (contains (field_str result "result") "muse-ember-1.1-free");
  Frontend_plugin.close renderer;
  print_endline "test_museplugin ok"
