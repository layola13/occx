open Ocaml_opencode_lib

let usage_catalog models =
  let model_json (id, name) =
    Printf.sprintf
      {|"%s": {"id": "%s", "type": "chat", "name": "%s",
        "release_date": "2026-01-01",
        "modalities": {"input": ["text/plain"], "output": ["text/plain"]},
        "capabilities": {"tools": {"supported": true},
          "reasoning": {"supported": false}},
        "limit": {"context": 200000, "output": 32000},
        "cost": {"text": {"input": {"price": 2, "cache": {"read": 0}},
          "output": {"price": 8}}},
        "api": {"chat-completions":
          {"base_url": "https://example.invalid/v1",
           "sdk": {"aisdk": "@ai-sdk/openai-compatible"}}}}|}
      id id name
  in
  let text =
    Printf.sprintf
      {|{"p": {"id": "p", "name": "P", "env": [], "models": {%s}}}|}
      (String.concat ", " (List.map model_json models))
  in
  match Models_catalog.decode_catalog_text text with
  | Ok catalog -> Models_catalog.prepare catalog
  | Error error -> failwith (Json.error_to_string error)

(* par244 sidebar/footer/status/context-usage scan vs original
   2.6.6 (packages/tui):
   - util/todo.ts sessionTodos slices before the revert boundary
     (absent boundary slices nothing); parseTodos drops empty
     content, and a latest todowrite whose todos is not an array
     clears the list.
   - component/usage.tsx + util/usage-limits.ts formatDollars:
     "$5 left" / "<$0.01 left" / "$1,234.50 left", and the
     sidebar Limit row shows the exact remaining amount, not a
     re-parse of the formatted footer.
   - util/session.ts contextUsage: percent is vs the last
     assistant model's own limit.context only; the selected
     model's limit is not a fallback (sidebar + prompt footer).
   - feature-plugins/prompt/footer.tsx layout(): with a status
     row, the commands shortcut survives whenever
     promptFooterLayout fits it; width >= 44 gates only the
     no-status hints.
   - component/todo-item.tsx: cancelled todos are faint with
     STRIKETHROUGH on the content, not the marker. *)

let check name cond = if not cond then failwith ("par244: " ^ name)

let contains haystack needle =
  let h = String.length haystack and n = String.length needle in
  let rec go i = i + n <= h && (String.sub haystack i n = needle || go (i + 1)) in
  n = 0 || go 0

let model : Message.model_ref =
  { providerID = "mock"; id = "mock-1"; variant = None }

let tokens input : Message.tokens =
  { input; output = 0.; reasoning = 0.; cache_read = 0.; cache_write = 0. }

let todowrite id todos =
  Message.Tool
    {
      id;
      name = "todowrite";
      executed = None;
      native = None;
      state =
        Message.Completed
          { input = [ ("todos", todos) ]; content = []; metadata = None };
      time_created = 2L;
      time_ran = Some 2L;
      time_completed = Some 3L;
    }

let todo_item content status =
  Message.Object
    [ ("content", Message.String content); ("status", Message.String status) ]

let assistant_with id tool =
  Message.assistant ~id ~agent:"build" ~model [ tool ]

let contents todos =
  List.map (fun (t : Tui_sidebar.todo) -> t.content) todos

let () =
  (* --- todo revert boundary / parseTodos --- *)
  let session = Session.create "ses_par244_todo" in
  ignore
    (Session.add_message session
       (assistant_with "msg_a"
          (todowrite "tool_a"
             (Message.Array
                [
                  todo_item "before revert" "in_progress";
                  todo_item "" "pending";
                  todo_item "also before" "bogus-status";
                ]))));
  ignore
    (Session.add_message session (Message.user ~id:"msg_boundary" "redo"));
  ignore
    (Session.add_message session
       (assistant_with "msg_b"
          (todowrite "tool_b"
             (Message.Array [ todo_item "after revert" "pending" ]))));
  check "no revert: latest list, empty dropped"
    (contents (Tui_wiring.todos_of_session session) = [ "after revert" ]);
  session.revert <-
    Some
      {
        Session.messageID = "msg_boundary";
        partID = None;
        snapshot = None;
        files = None;
      };
  let todos = Tui_wiring.todos_of_session session in
  check "revert boundary slices later todowrite"
    (contents todos = [ "before revert"; "also before" ]);
  check "unknown status parses as pending"
    ((List.nth todos 1).status = Tui_sidebar.Pending);
  session.revert <-
    Some
      {
        Session.messageID = "msg_absent";
        partID = None;
        snapshot = None;
        files = None;
      };
  check "absent boundary slices nothing"
    (contents (Tui_wiring.todos_of_session session) = [ "after revert" ]);
  (* latest completed todowrite with non-array todos clears *)
  let session2 = Session.create "ses_par244_todo2" in
  ignore
    (Session.add_message session2
       (assistant_with "msg_a"
          (todowrite "tool_a"
             (Message.Array [ todo_item "kept?" "pending" ]))));
  ignore
    (Session.add_message session2
       (assistant_with "msg_b"
          (todowrite "tool_b" (Message.String "not-an-array"))));
  check "non-array latest todos clears"
    (Tui_wiring.todos_of_session session2 = []);

  (* --- usage footer formatDollars + exact left --- *)
  let json =
    match
      Json.parse
        {|{"workspace":{"id":"wrk_1","name":"ws",
             "usageURL":"https://opencode.ai/console/wrk_1/activity/overview"},
           "budgets":[{"id":"b1","limit":2000,"spent":1995,"scope":"each",
             "per":"model","coverage":"models",
             "models":[
               {"providerID":"p","modelID":"a","name":"A","spent":1995},
               {"providerID":"p","modelID":"b","name":"B","spent":1999.9921875},
               {"providerID":"p","modelID":"c","name":"C","spent":765.5}],
             "vendors":[],"picked":true,"shared":false,
             "resetsAt":1798761600000}]}|}
    with
    | Ok json -> json
    | Error error -> failwith (Json.error_to_string error)
  in
  let rows =
    match
      Tui_data.usage_view_of_json
        ~catalog:(usage_catalog [ ("a", "A"); ("b", "B"); ("c", "C") ])
        json
    with
    | Tui_dialogs.Usage_limits_view { rows; _ } -> rows
    | _ -> failwith "par244: usage view shape"
  in
  let footer_of value =
    (List.find
       (fun (row : Tui_dialogs.usage_row) -> row.usage_value = value)
       rows)
      .usage_footer
  in
  check "integer dollars drop cents" (footer_of "p/a" = Some "$5 left");
  check "sub-cent sliver" (footer_of "p/b" = Some "<$0.01 left");
  check "grouped dollars" (footer_of "p/c" = Some "$1,234.50 left");
  check "exact left carried"
    ((List.find
        (fun (row : Tui_dialogs.usage_row) -> row.usage_value = "p/b")
        rows)
       .usage_left
    = Some 0.0078125);

  (* sidebar Limit from the exact amount / comma footer parse *)
  let bare_session = Session.create "ses_par244_limit" in
  let sidebar_with rows =
    Tui_wiring.sidebar_of
      ~usage_view:
        (Tui_dialogs.Usage_limits_view { description = ""; rows })
      ~provider:"p" ~model:"b" ~directory:"/tmp" ~theme:Tui_theme.default
      ~color_enabled:false bare_session
    |> Tui_sidebar.render_sidebar ~height:20
    |> String.concat "\n"
  in
  check "sidebar limit sub-cent exact"
    (contains
       (sidebar_with
          [
            Tui_dialogs.usage_row ~value:"p/b" ~title:"B"
              ~footer:"<$0.01 left" ~left:0.005 ();
          ])
       "<$0.01 remaining");
  check "sidebar limit parses grouped footer"
    (contains
       (sidebar_with
          [
            Tui_dialogs.usage_row ~value:"p/b" ~title:"B"
              ~footer:"$1,234.50 left" ();
          ])
       "$1,234.50 remaining");

  (* --- context percent: no selected-model fallback --- *)
  let usage_session = Session.create "ses_par244_ctx" in
  ignore
    (Session.add_message usage_session
       (Message.assistant ~id:"msg_u" ~agent:"build" ~model
          ~tokens:(tokens 5000.) ~cost:0. []));
  let sidebar =
    Tui_wiring.sidebar_of ~context_limit:1000 ~context_limits:[]
      ~directory:"/tmp" ~theme:Tui_theme.default ~color_enabled:false
      usage_session
  in
  check "sidebar percent absent when model unlisted"
    (sidebar.Tui_sidebar.percent = None);
  check "sidebar tokens still shown" (sidebar.Tui_sidebar.tokens = Some 5000);
  let sidebar =
    Tui_wiring.sidebar_of ~context_limit:1000
      ~context_limits:[ ("mock/mock-1", 10000) ] ~directory:"/tmp"
      ~theme:Tui_theme.default ~color_enabled:false usage_session
  in
  check "sidebar percent vs own model limit"
    (sidebar.Tui_sidebar.percent = Some 50);

  (* prompt footer: same percent rule, narrow-width shortcut *)
  let footer_session = Session.create "ses_par244_footer" in
  ignore
    (Session.add_message footer_session
       (Message.assistant ~id:"msg_f" ~agent:"build" ~model
          ~tokens:(tokens 999900.) ~cost:123.45 []));
  let tui =
    Tui.create ~agent:"build" ~model:"other" ~provider:"p" ~directory:""
      ~color_enabled:false ~context_limit:1000
      ~context_limits:[ ("mock/mock-1", 1000000) ]
      footer_session
  in
  let line = Tui.footer_line ~width:40 tui in
  check "narrow footer keeps commands shortcut"
    (contains line "ctrl+p" && contains line "commands");
  check "narrow footer sheds usage core" (not (contains line "1.0M"));
  let tui =
    Tui.create ~agent:"build" ~model:"other" ~provider:"p" ~directory:""
      ~color_enabled:false ~context_limit:1000 ~context_limits:[]
      footer_session
  in
  let line = Tui.footer_line ~width:120 tui in
  check "footer percent absent when model unlisted"
    (contains line "1.0M" && not (contains line "(100%)")
   && not (contains line "%"));

  (* --- cancelled todo strikethrough on content only --- *)
  let sidebar =
    Tui_sidebar.create_sidebar ~color_enabled:true
      ~todos:
        [
          { Tui_sidebar.content = "dropped task"; status = Cancelled };
          { Tui_sidebar.content = "open task"; status = Pending };
        ]
      ()
  in
  let text =
    Tui_sidebar.render_sidebar ~height:20 sidebar |> String.concat "\n"
  in
  check "cancelled marker present" (contains text "[-]");
  check "cancelled content struck" (contains text "\027[9;");
  let sidebar =
    Tui_sidebar.create_sidebar ~color_enabled:true
      ~todos:[ { Tui_sidebar.content = "open task"; status = Pending } ]
      ()
  in
  let text =
    Tui_sidebar.render_sidebar ~height:20 sidebar |> String.concat "\n"
  in
  check "pending todo not struck" (not (contains text "\027[9;"));

  (* --- neighbours: status dialog + cold start --- *)
  let lines =
    Tui_dialogs.status_lines
      [
        {
          Tui_dialogs.name = "a";
          status = "pending";
          error = None;
          integration_id = None;
        };
        {
          Tui_dialogs.name = "b";
          status = "needs_auth";
          error = Some "expired";
          integration_id = None;
        };
      ]
  in
  check "status pending fallback + needs_auth detail"
    (lines
    = [
        "2 MCP servers";
        "• a pending";
        "• b Needs authentication: expired";
      ]);
  let usage =
    Context_usage.of_messages
      ~cache_support:[ ("mock/mock-1", true) ]
      [
        Message.assistant ~id:"msg_c" ~agent:"build" ~model
          ~tokens:(tokens 5000.) [];
      ]
  in
  check "cold start on cache-capable model"
    (match usage with
     | Some usage -> usage.cold_start && usage.cached_percent = Some "0"
     | None -> false);
  print_endline "par244 ok"
