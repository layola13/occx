(* Shallow-pin deepening round 10 (2026-12-24), protocol line:
   executable semantic 1:1 pins for 27 app-server-protocol
   upstream unit tests the completeness round only registered as
   Registered_semantics: protocol/event_mapping.rs tests 6,
   protocol/item_builders_tests.rs 4,
   protocol/live_thread_projection_tests.rs 10 and
   protocol/thread_history_projection_tests.rs 7. Each check is
   named by its upstream test fn and transcribes that test's
   assertion semantics against the production bodies in
   Codex_app_server_event_mapping, Codex_app_server_item_builders,
   Codex_live_thread_projection and Codex_thread_history_builder.
   Modelled deltas pinned at their observable surface, as in prior
   rounds: core events are fed as their snake_case wire JSON,
   notifications are the (method, params) pair, ThreadItems are
   the flat camelCase payload plus lifecycle timestamps, the
   builder's UUIDv7 id generators are injected deterministically,
   a missing contentTokenCount pins the notification constructor's
   null default, and JSON equality is canonical (object field
   order is not observable in serde_json::Value).
   Deviations found by these pins are fixed in the production
   bodies, not in the pins (see COVERAGE.md round 10).
   ococ overlap (registered only, per standing rule): ococ has no
   codex app-server projection surface; nothing reused. *)

module J = Codex_json
module Mapping = Codex_app_server_event_mapping
module Builders = Codex_app_server_item_builders
module Live = Codex_live_thread_projection
module History = Codex_thread_history_builder

let all cases = List.for_all (fun ok -> ok) cases

let parse text =
  match J.of_string_result text with Ok value -> value | Error _ -> J.Null

let rec canonical = function
  | J.Object fields ->
      J.Object
        (List.sort (fun (a, _) (b, _) -> String.compare a b)
           (List.map (fun (key, value) -> (key, canonical value)) fields))
  | J.Array values -> J.Array (List.map canonical values)
  | other -> other

let json_eq a b = canonical a = canonical b

let field json key =
  match J.find key json with Some value -> value | None -> J.Null

let field2 json key1 key2 = field (field json key1) key2

let index json i =
  match json with
  | J.Array values -> (try List.nth values i with _ -> J.Null)
  | _ -> J.Null

let repeat text n =
  let buf = Buffer.create (String.length text * n) in
  for _ = 1 to n do
    Buffer.add_string buf text
  done;
  Buffer.contents buf

let str_opt = function None -> J.Null | Some s -> J.String s

(* ---- event_mapping.rs tests ---- *)

let checks_event_mapping =
  [ ( "streamed_rename_uses_the_executors_path_convention",
      all
        (List.map
           (fun (dir, expected_move) ->
             let event =
               J.obj
                 [ ("type", J.some (J.String "patch_apply_updated"));
                   ("call_id", J.some (J.String "patch"));
                   ( "changes",
                     J.some
                       (parse
                          {|{"old.txt":{"type":"update","unified_diff":"@@","move_path":"//server/share/new.txt"}}|}) );
                   ( "environment_cwd",
                     J.some
                       (J.obj
                          [ ("environment_id", J.some (J.String "build"));
                            ( "path",
                              J.some (J.String ("file:///" ^ dir)) ) ]) )
                 ]
             in
             let method_, params =
               Mapping.item_event_to_server_notification event "thread"
                 "turn"
             in
             let change = index (field params "changes") 0 in
             method_ = "item/fileChange/patchUpdated"
             && field change "pathUri"
                = J.String ("env://build/" ^ dir ^ "/old.txt")
             && field2 change "kind" "movePathUri"
                = J.String expected_move)
           [ ("D:/repo", "env://build//server/share/new.txt");
             ("workspace", "env://build/server/share/new.txt") ]) );
    ( "assistant_completion_count_is_optional_envelope_metadata",
      let item =
        parse
          {|{"type":"AgentMessage","moderation":null,"id":"answer","content":[{"type":"Text","text":"Answer"}],"phase":null,"memory_citation":null,"delivery":null,"questions":null,"file_environment":null,"content_format":null,"rendering":null}|}
      in
      all
        (List.map
           (fun count ->
             let event =
               J.obj
                 [ ("type", J.some (J.String "item_completed"));
                   ("thread_id", J.some (J.String "thread"));
                   ("turn_id", J.some (J.String "turn"));
                   ("item", J.some item);
                   ( "content_token_count",
                     J.some
                       (match count with
                        | None -> J.Null
                        | Some n -> J.int n) );
                   ("started_at_ms", J.some (J.int 1));
                   ("completed_at_ms", J.some (J.int 2)) ]
             in
             let method_, params =
               Mapping.item_event_to_server_notification event "thread"
                 "turn"
             in
             method_ = "item/completed"
             && json_eq params
                  (J.obj
                     [ ("threadId", J.some (J.String "thread"));
                       ("turnId", J.some (J.String "turn"));
                       ( "contentTokenCount",
                         J.some
                           (match count with
                            | None -> J.Null
                            | Some n -> J.int n) );
                       ("completedAtMs", J.some (J.int 2));
                       ( "item",
                         J.some
                           (parse
                              {|{"type":"agentMessage","moderation":null,"id":"answer","text":"Answer","phase":null,"memoryCitation":null,"delivery":null,"questions":null,"fileEnvironment":null,"startedAtMs":1,"completedAtMs":2}|}) )
                     ])
             (* The field is envelope metadata: absent on the wire it
                defaults to null, which is the constructor default. *)
             && field
                  (snd
                     (Mapping.item_completed_notification "thread" "turn"
                        (Mapping.thread_item_payload_of_turn_item item)
                        (Some 1L) 2L))
                  "contentTokenCount"
                = J.Null)
           [ None; Some 0; Some 23 ]) );
    ( "collab_resume_begin_maps_to_item_started_resume_agent",
      let event =
        parse
          {|{"type":"collab_resume_begin","call_id":"call-1","started_at_ms":123,"sender_thread_id":"sender","receiver_thread_id":"receiver","receiver_agent_nickname":null,"receiver_agent_role":null}|}
      in
      let method_, params =
        Mapping.item_event_to_server_notification event "thread-1"
          "turn-1"
      in
      method_ = "item/started"
      && json_eq params
           (parse
              {|{"threadId":"thread-1","turnId":"turn-1","startedAtMs":123,"item":{"type":"collabAgentToolCall","id":"call-1","tool":"resumeAgent","status":"inProgress","senderThreadId":"sender","receiverThreadIds":["receiver"],"prompt":null,"model":null,"reasoningEffort":null,"agentsStates":{},"startedAtMs":123,"completedAtMs":null}}|}) );
    ( "collab_resume_end_maps_to_item_completed_resume_agent",
      let event =
        parse
          {|{"type":"collab_resume_end","call_id":"call-2","completed_at_ms":456,"sender_thread_id":"sender","receiver_thread_id":"receiver","receiver_agent_nickname":null,"receiver_agent_role":null,"status":"not_found"}|}
      in
      let method_, params =
        Mapping.item_event_to_server_notification event "thread-2"
          "turn-2"
      in
      method_ = "item/completed"
      && json_eq params
           (parse
              {|{"threadId":"thread-2","turnId":"turn-2","contentTokenCount":null,"completedAtMs":456,"item":{"type":"collabAgentToolCall","id":"call-2","tool":"resumeAgent","status":"failed","senderThreadId":"sender","receiverThreadIds":["receiver"],"prompt":null,"model":null,"reasoningEffort":null,"agentsStates":{"receiver":{"status":"notFound","message":null}},"startedAtMs":null,"completedAtMs":456}}|}) );
    ( "mcp_tool_call_progress_preserves_the_originating_turn_and_item",
      let event =
        parse
          {|{"type":"mcp_tool_call_progress","call_id":"call-1","turn_id":"turn-1","message":"Scanning 12 of 30 partitions"}|}
      in
      let method_, params =
        Mapping.item_event_to_server_notification event "thread-1"
          "newer-turn"
      in
      method_ = "item/mcpToolCall/progress"
      && json_eq params
           (parse
              {|{"threadId":"thread-1","turnId":"turn-1","itemId":"call-1","message":"Scanning 12 of 30 partitions"}|}) );
    ( "exec_command_output_delta_maps_to_command_execution_output_delta",
      (* chunk is the base64 wire form of the byte vector "hello". *)
      let event =
        parse
          {|{"type":"exec_command_output_delta","call_id":"call-1","stream":"stdout","chunk":"aGVsbG8="}|}
      in
      let method_, params =
        Mapping.item_event_to_server_notification event "thread-1"
          "turn-1"
      in
      method_ = "item/commandExecution/outputDelta"
      && json_eq params
           (parse
              {|{"threadId":"thread-1","turnId":"turn-1","itemId":"call-1","delta":"hello"}|}) ) ]

(* ---- item_builders_tests.rs ---- *)

let checks_item_builders =
  [ ( "read_command_actions_preserve_native_and_foreign_paths",
      let secret = "sk-" ^ repeat "a" 24 in
      all
        (List.map
           (fun (cwd_uri, relative_path, expected_path) ->
             let command = "cat " ^ relative_path in
             let parsed_cmd =
               [ J.obj
                   [ ("type", J.some (J.String "read"));
                     ("cmd", J.some (J.String command));
                     ("name", J.some (J.String "main.rs"));
                     ("path", J.some (J.String relative_path)) ];
                 parse
                   {|{"type":"list_files","cmd":"ls","path":"subdir"}|};
                 J.obj
                   [ ("type", J.some (J.String "search"));
                     ("cmd", J.some (J.String ("rg " ^ secret)));
                     ("query", J.some (J.String secret));
                     ("path", J.some (J.String "src")) ];
                 parse
                   {|{"type":"search","cmd":"rg needle","query":"needle","path":"src"}|} ]
             in
             json_eq
               (J.Array
                  (Builders.command_actions_for_path_uri parsed_cmd
                     cwd_uri))
               (J.Array
                  [ J.obj
                      [ ("type", J.some (J.String "read"));
                        ("command", J.some (J.String command));
                        ("name", J.some (J.String "main.rs"));
                        ("path", J.some (J.String expected_path)) ];
                    parse
                      {|{"type":"listFiles","command":"ls","path":"subdir"}|};
                    parse
                      {|{"type":"search","command":"rg [REDACTED_SECRET]","query":"[REDACTED_SECRET]","path":"src"}|};
                    parse
                      {|{"type":"search","command":"rg needle","query":"needle","path":"src"}|} ]))
           [ ("file:///home/alice/repo", "src/main.rs",
              "/home/alice/repo/src/main.rs");
             ( "file:///C:/Users/Alice%20Smith/repo", "src\\main.rs",
               "C:\\Users\\Alice Smith\\repo\\src\\main.rs" );
             ( "file:///C:/Users/Alice%20Smith/repo", "C:src\\main.rs",
               "C:\\Users\\Alice Smith\\repo\\src\\main.rs" );
             ( "file://server/share/repo", "src\\main.rs",
               "\\\\server\\share\\repo\\src\\main.rs" ) ]) );
    ( "guardian_stdin_reviews_preserve_parent_command_history",
      let begin_event =
        parse
          {|{"type":"exec_command_begin","call_id":"terminal-command","plugin_id":null,"script_path":null,"process_id":"42","turn_id":"turn-1","started_at_ms":1000,"command":["cat"],"cwd":"file:///home/alice/repo","parsed_cmd":[{"type":"unknown","cmd":"cat"}],"source":"unified_exec_startup","interaction_input":null}|}
      in
      let start_turn turn_id =
        J.obj
          [ ("type", J.some (J.String "event_msg"));
            ( "payload",
              J.some
                (J.obj
                   [ ("type", J.some (J.String "task_started"));
                     ("turn_id", J.some (J.String turn_id)) ]) ) ]
      in
      let rollout_event payload =
        J.obj
          [ ("type", J.some (J.String "event_msg"));
            ("payload", J.some payload) ]
      in
      let build items =
        History.build_turns_from_rollout_items
          ~new_turn_id:(fun () -> "minted-turn")
          ~new_item_id:(fun () -> "minted-item")
          ~warn_dropped_item:(fun ~item_id:_ ~turn_id:_ -> ())
          items
      in
      let items =
        [ start_turn "turn-1"; rollout_event begin_event;
          start_turn "turn-2" ]
      in
      let expected = build items in
      let begin_item =
        Mapping.thread_item_json
          (Builders.build_command_execution_begin_item begin_event)
          (Some 1000L) None
      in
      List.length expected = 2
      && json_eq
           (field (List.nth expected 0) "items")
           (J.Array [ begin_item ])
      && field begin_item "cwd" = J.String "/home/alice/repo"
      && field (List.nth expected 1) "items" = J.Array []
      && all
           (List.concat_map
              (fun turn_id ->
                List.map
                  (fun status ->
                    let assessment =
                      J.obj
                        [ ("type", J.some (J.String "guardian_assessment"));
                          ("id", J.some (J.String "review-stdin"));
                          ( "target_item_id",
                            J.some (J.String "terminal-command") );
                          ("plugin_id", J.some J.Null);
                          ("script_path", J.some J.Null);
                          ("turn_id", J.some (J.String turn_id));
                          ("started_at_ms", J.some (J.int 2000));
                          ("completed_at_ms", J.some J.Null);
                          ("status", J.some (J.String status));
                          ("risk_level", J.some J.Null);
                          ("user_authorization", J.some J.Null);
                          ("rationale", J.some J.Null);
                          ("decision_source", J.some J.Null);
                          ( "action",
                            J.some
                              (parse
                                 {|{"type":"write_stdin","approval_id":"stdin-approval","process_id":"42","stdin":"yes\n","cwd":"file:///home/alice/repo"}|}) )
                        ]
                    in
                    json_eq
                      (J.Array (build (items @ [ rollout_event assessment ])))
                      (J.Array expected))
                  [ "in_progress"; "approved"; "denied"; "timed_out";
                    "aborted" ])
              [ "turn-1"; "turn-2" ]) );
    ( "foreign_rename_without_uris_keeps_both_paths",
      (* The non-Windows branch of the upstream cfg. *)
      let change =
        parse
          {|{"path":"C:/work/old.rs","pathUri":null,"kind":{"type":"update","movePath":"C:/work/new.rs","movePathUri":null},"diff":""}|}
      in
      Builders.file_update_change_display_paths change
        (Some "C:/work")
      = [ "C:/work/old.rs"; "C:/work/new.rs" ] );
    ( "renamed_file_strips_the_exact_display_trailer",
      let change =
        J.obj
          [ ("type", J.some (J.String "update"));
            ("unified_diff", J.some (J.String "body"));
            ("move_path", J.some (J.String "dest-\255")) ]
      in
      let files =
        Builders.convert_patch_changes
          (J.Object [ ("a \226\134\146 b", change) ])
          None
      in
      match files with
      | [ file ] ->
          Builders.file_update_change_diff_body file = "body"
          && Builders.file_update_change_display_label file None
             = "\"a \226\134\146 b\" \226\134\146 dest-\239\191\189"
      | _ -> false ) ]

(* ---- live_thread_projection_tests.rs ---- *)

let agent_message id text =
  J.obj
    [ ("type", J.some (J.String "agentMessage"));
      ("id", J.some (J.String id));
      ("text", J.some (J.String text));
      ("phase", J.some J.Null);
      ("memoryCitation", J.some J.Null);
      ("delivery", J.some J.Null) ]

let command_item id =
  parse
    (Printf.sprintf
       {|{"type":"commandExecution","id":%S,"pluginId":null,"scriptPath":null,"command":"sleep 60","cwd":"/tmp","processId":null,"source":"agent","status":"inProgress","commandActions":[],"aggregatedOutput":null,"exitCode":null,"durationMs":null}|}
       id)

let turn_json id status =
  J.obj
    [ ("id", J.some (J.String id));
      ("clientTurnId", J.some J.Null);
      ("rootTurnId", J.some J.Null);
      ("items", J.some (J.Array []));
      ("itemsView", J.some (J.String "full"));
      ("status", J.some (J.String status));
      ("error", J.some J.Null);
      ("startedAt", J.some (J.int 1));
      ("completedAt", J.some J.Null);
      ("durationMs", J.some J.Null) ]

let started_notification ?(turn_id = "turn-1") payload =
  ( "item/started",
    J.obj
      [ ("threadId", J.some (J.String "thread-1"));
        ("turnId", J.some (J.String turn_id));
        ( "item",
          J.some (Mapping.thread_item_json payload (Some 100L) None) );
        ("startedAtMs", J.some (J.int 100)) ] )

let completed_notification ?(turn_id = "turn-1") payload =
  ( "item/completed",
    J.obj
      [ ("threadId", J.some (J.String "thread-1"));
        ("turnId", J.some (J.String turn_id));
        ( "item",
          J.some (Mapping.thread_item_json payload None (Some 200L)) );
        ("contentTokenCount", J.some J.Null);
        ("completedAtMs", J.some (J.int 200)) ] )

let turn_started_notification turn =
  ( "turn/started",
    J.obj
      [ ("threadId", J.some (J.String "thread-1"));
        ("turn", J.some turn) ] )

let turn_completed_notification status =
  ( "turn/completed",
    J.obj
      [ ("threadId", J.some (J.String "thread-1"));
        ("turn", J.some (turn_json "turn-1" status)) ] )

let started_state () =
  let state = Live.live_projection_all_items () in
  Live.observe state
    (turn_started_notification (turn_json "turn-1" "inProgress"));
  state

let in_progress_eq state expected =
  json_eq (J.Array (Live.in_progress_items state)) (J.Array expected)

let started_entry ?(turn_id = "turn-1") payload =
  J.obj
    [ ("threadId", J.some (J.String "thread-1"));
      ("turnId", J.some (J.String turn_id));
      ( "item",
        J.some (Mapping.thread_item_json payload (Some 100L) None) );
      ("startedAtMs", J.some (J.int 100)) ]

let snapshot_items state view =
  match Live.current_turn_snapshot state view with
  | Some turn -> field turn "items"
  | None -> J.Null

let checks_live =
  [ ( "snapshots_include_accumulated_agent_message_text",
      let state = started_state () in
      Live.observe state
        (started_notification (agent_message "message-1" ""));
      Live.observe state
        ( "item/agentMessage/delta",
          parse
            {|{"threadId":"thread-1","turnId":"turn-1","itemId":"message-1","delta":"hello"}|} );
      in_progress_eq state
        [ started_entry (agent_message "message-1" "hello") ] );
    ( "command_output_snapshot_keeps_the_latest_twenty_thousand_characters",
      let state = started_state () in
      Live.observe state (started_notification (command_item "command-1"));
      List.iter
        (fun delta ->
          Live.observe state
            ( "item/commandExecution/outputDelta",
              J.obj
                [ ("threadId", J.some (J.String "thread-1"));
                  ("turnId", J.some (J.String "turn-1"));
                  ("itemId", J.some (J.String "command-1"));
                  ("delta", J.some (J.String delta)) ] ))
        [ repeat "\231\149\140" 20_010; "\206\178" ];
      match Live.in_progress_items state with
      | [ item ] ->
          field2 item "item" "aggregatedOutput"
          = J.String
              (Live.truncated_output_prefix
              ^ repeat "\231\149\140" 19_999
              ^ "\206\178")
      | _ -> false );
    ( "replay_only_drops_completed_items",
      let state = Live.live_projection_in_progress_items_only () in
      let running = command_item "cmd" in
      let active =
        Mapping.set_field (turn_json "turn-1" "inProgress") "items"
          (J.Array
             [ Mapping.thread_item_json
                 (agent_message "old" "done")
                 None (Some 200L);
               Mapping.thread_item_json running (Some 100L) None ])
      in
      Live.observe state (turn_started_notification active);
      Live.observe state
        (started_notification (agent_message "answer" "working"));
      Live.observe state
        (completed_notification (agent_message "answer" "done"));
      let current_items =
        match state.Live.ltp_current_turn with
        | Some live -> field live.Live.lt_turn "items"
        | None -> J.Null
      in
      in_progress_eq state [ started_entry running ]
      && json_eq current_items
           (J.Array
              [ Mapping.thread_item_json running (Some 100L) None ])
      && (match Live.current_turn_snapshot state Live.Full with
          | Some snapshot ->
              json_eq snapshot
                (Mapping.set_field
                   (Mapping.set_field (turn_json "turn-1" "inProgress")
                      "items" (J.Array []))
                   "itemsView" (J.String "notLoaded"))
          | None -> false) );
    ( "replay_preserves_item_order_after_removal",
      let state = Live.live_projection_in_progress_items_only () in
      Live.observe state
        (turn_started_notification (turn_json "turn-1" "inProgress"));
      for id = 0 to 63 do
        Live.observe state
          (started_notification (agent_message (string_of_int id) ""))
      done;
      Live.observe state
        ( "item/completed",
          J.obj
            [ ("threadId", J.some (J.String "thread-1"));
              ("turnId", J.some (J.String "turn-1"));
              ( "item",
                J.some
                  (Mapping.thread_item_json
                     (agent_message "0" "done")
                     (Some 100L) None) );
              ("contentTokenCount", J.some J.Null);
              ("completedAtMs", J.some (J.int 0)) ] );
      Live.observe state
        ( "item/agentMessage/delta",
          parse
            {|{"threadId":"thread-1","turnId":"turn-1","itemId":"63","delta":"last"}|} );
      let items = Live.in_progress_items state in
      List.length items = 63
      && field2 (List.nth items 0) "item" "id" = J.String "1"
      && json_eq (List.nth items 62)
           (started_entry (agent_message "63" "last")) );
    ( "replay_only_includes_the_current_turn",
      let state = started_state () in
      let previous = started_notification (command_item "cmd") in
      Live.observe state previous;
      Live.observe state
        (turn_started_notification (turn_json "turn-2" "inProgress"));
      let current_payload = agent_message "message" "partial" in
      Live.observe state
        (started_notification ~turn_id:"turn-2" current_payload);
      Live.observe state (turn_completed_notification "interrupted");
      Live.observe state previous;
      in_progress_eq state
        [ started_entry ~turn_id:"turn-2" current_payload ] );
    ( "live_summary_keeps_an_opening_delivery_across_a_steer",
      let state = started_state () in
      let delivery =
        parse
          {|{"type":"functionCallOutput","id":"prompt","name":"assign","namespace":null,"kind":"delegation","isSteer":false,"output":"Check the build."}|}
      in
      List.iter
        (fun payload ->
          Live.observe state (completed_notification payload))
        [ parse {|{"type":"contextCompaction","id":"compact"}|};
          delivery;
          parse
            {|{"type":"userMessage","id":"steer","clientId":null,"content":[]}|} ];
      json_eq
        (snapshot_items state Live.Summary)
        (J.Array
           [ Mapping.thread_item_json delivery None (Some 200L) ]) );
    ( "summary_requires_a_nonblank_string_for_marked_prompts",
      let item output =
        J.obj
          [ ("type", J.some (J.String "functionCallOutput"));
            ("id", J.some (J.String "output"));
            ("name", J.some (J.String "assign"));
            ("namespace", J.some J.Null);
            ("kind", J.some (J.String "delegation"));
            ("isSteer", J.some (J.Bool false));
            ("output", J.some output) ]
      in
      all
        [ Live.is_delivered_prompt (item (J.String "Check the build."));
          not (Live.is_delivered_prompt (item (J.String "  ")));
          not
            (Live.is_delivered_prompt
               (item
                  (J.Array
                     [ parse
                         {|{"type":"inputText","text":"Check the build."}|} ]))) ] );
    ( "live_snapshot_selects_items_and_clears_on_completion",
      let state = Live.live_projection_all_items () in
      let before = Live.current_turn_snapshot state Live.Summary in
      let active =
        turn_json "turn-1" "inProgress"
        |> (fun j ->
             Mapping.set_field j "clientTurnId" (J.String "client"))
        |> fun j -> Mapping.set_field j "rootTurnId" (J.String "root")
      in
      Live.observe state (turn_started_notification active);
      let user id =
        J.obj
          [ ("type", J.some (J.String "userMessage"));
            ("id", J.some (J.String id));
            ("clientId", J.some J.Null);
            ("content", J.some (J.Array [])) ]
      in
      let first = user "first" in
      let answer = agent_message "answer" "answer" in
      List.iter
        (fun payload ->
          Live.observe state (completed_notification payload))
        [ first; user "steering"; agent_message "draft" "draft";
          answer;
          J.obj
            [ ("type", J.some (J.String "reasoning"));
              ("id", J.some (J.String "reasoning"));
              ("summary", J.some (J.Array []));
              ( "content",
                J.some (J.Array [ J.String (repeat "omitted" 1024) ]) )
            ] ];
      let summary = Live.current_turn_snapshot state Live.Summary in
      let not_loaded =
        Live.current_turn_snapshot state Live.Not_loaded
      in
      Live.observe state (started_notification (command_item "cmd"));
      Live.observe state (turn_completed_notification "completed");
      before = None
      && (match summary with
          | Some snapshot ->
              json_eq snapshot
                (active
                |> (fun j ->
                     Mapping.set_field j "items"
                       (J.Array
                          [ Mapping.thread_item_json first None
                              (Some 200L);
                            Mapping.thread_item_json answer None
                              (Some 200L) ]))
                |> fun j ->
                Mapping.set_field j "itemsView" (J.String "summary"))
          | None -> false)
      && (match not_loaded with
          | Some snapshot ->
              json_eq snapshot
                (active
                |> (fun j -> Mapping.set_field j "items" (J.Array []))
                |> fun j ->
                Mapping.set_field j "itemsView" (J.String "notLoaded"))
          | None -> false)
      && Live.in_progress_items state = []
      && Live.current_turn_snapshot state Live.Summary = None );
    ( "snapshots_include_plan_reasoning_and_file_change_updates",
      let state = started_state () in
      List.iter
        (fun payload ->
          Live.observe state (started_notification payload))
        [ parse {|{"type":"plan","id":"plan-1","text":""}|};
          parse
            {|{"type":"reasoning","id":"reasoning-1","summary":[],"content":[]}|};
          parse
            {|{"type":"fileChange","id":"file-1","changes":[],"status":"inProgress"}|} ];
      Live.observe state
        ( "item/plan/delta",
          parse
            {|{"threadId":"thread-1","turnId":"turn-1","itemId":"plan-1","delta":"step one"}|} );
      List.iter
        (fun summary_index ->
          Live.observe state
            ( "item/reasoning/summaryPartAdded",
              J.obj
                [ ("threadId", J.some (J.String "thread-1"));
                  ("turnId", J.some (J.String "turn-1"));
                  ("itemId", J.some (J.String "reasoning-1"));
                  ("summaryIndex", J.some (J.int summary_index)) ] ))
        [ 1024; 2 ];
      Live.observe state
        ( "item/reasoning/summaryTextDelta",
          parse
            {|{"threadId":"thread-1","turnId":"turn-1","itemId":"reasoning-1","delta":"summary","summaryIndex":1}|} );
      Live.observe state
        ( "item/reasoning/textDelta",
          parse
            {|{"threadId":"thread-1","turnId":"turn-1","itemId":"reasoning-1","delta":"details","contentIndex":0}|} );
      let changes =
        parse
          {|[{"path":"src/main.rs","pathUri":null,"kind":{"type":"update","movePath":null,"movePathUri":null},"diff":"+updated"}]|}
      in
      Live.observe state
        ( "item/fileChange/patchUpdated",
          J.obj
            [ ("threadId", J.some (J.String "thread-1"));
              ("turnId", J.some (J.String "turn-1"));
              ("itemId", J.some (J.String "file-1"));
              ("changes", J.some changes) ] );
      json_eq
        (snapshot_items state Live.Full)
        (J.Array
           [ Mapping.thread_item_json
               (parse
                  {|{"type":"plan","id":"plan-1","text":"step one"}|})
               (Some 100L) None;
             Mapping.thread_item_json
               (parse
                  {|{"type":"reasoning","id":"reasoning-1","summary":["","summary",""],"content":["details"]}|})
               (Some 100L) None;
             Mapping.thread_item_json
               (J.obj
                  [ ("type", J.some (J.String "fileChange"));
                    ("id", J.some (J.String "file-1"));
                    ("changes", J.some changes);
                    ("status", J.some (J.String "inProgress")) ])
               (Some 100L) None ]) );
    ( "corrected_agent_message_text_is_not_evicted",
      let state = started_state () in
      Live.set_completed_agent_message_retention state
        Live.Keep_latest_text;
      List.iter
        (fun (id, text) ->
          Live.observe state
            (completed_notification (agent_message id text)))
        [ ("a", "old"); ("b", "draft"); ("b", "corrected");
          ("c", "latest") ];
      let evicted = Live.evicted_agent_message_ids state in
      let items = snapshot_items state Live.Full in
      Live.observe state
        (completed_notification (agent_message "a" "restored"));
      evicted = [ "a" ]
      && json_eq items
           (J.Array
              (List.map
                 (fun (id, text) ->
                   Mapping.thread_item_json (agent_message id text)
                     None (Some 200L))
                 [ ("a", ""); ("b", "corrected"); ("c", "latest") ]))
      && Live.evicted_agent_message_ids state = [] ) ]

(* ---- thread_history_projection_tests.rs ---- *)

let project payload =
  Live.project_rollout_line
    (J.obj
       [ ("timestamp", J.some (J.String "2026-07-09T00:00:00.000Z"));
         ("ordinal", J.some (J.int 7));
         ("type", J.some (J.String "event_msg"));
         ("payload", J.some payload) ])

let project_line type_ payload =
  Live.project_rollout_line
    (J.obj
       [ ("timestamp", J.some (J.String "2026-07-09T00:00:00.000Z"));
         ("ordinal", J.some (J.int 7));
         ("type", J.some (J.String type_));
         ("payload", J.some payload) ])

let change_set_eq changes ~items ~turns =
  json_eq (J.Array changes.Live.changed_items) (J.Array items)
  && json_eq (J.Array changes.Live.changed_turns) (J.Array turns)
  && changes.Live.removed_turn_ids = []

let turn_metadata turn_id root client status error started completed
    duration =
  J.obj
    [ ("turnId", J.some (J.String turn_id));
      ("rootTurnId", J.some (str_opt root));
      ("clientTurnId", J.some (str_opt client));
      ("status", J.some (J.String status));
      ("error", J.some error);
      ( "startedAt",
        J.some (match started with None -> J.Null | Some n -> J.int n) );
      ( "completedAt",
        J.some
          (match completed with None -> J.Null | Some n -> J.int n) );
      ( "durationMs",
        J.some
          (match duration with None -> J.Null | Some n -> J.int n) ) ]

let item_completed_event turn_id item started completed =
  J.obj
    [ ("type", J.some (J.String "item_completed"));
      ("thread_id", J.some (J.String "thread"));
      ("turn_id", J.some (J.String turn_id));
      ("item", J.some item);
      ("content_token_count", J.some J.Null);
      ( "started_at_ms",
        J.some (match started with None -> J.Null | Some n -> J.int n) );
      ("completed_at_ms", J.some (J.int completed)) ]

let checks_thread_history_projection =
  [ ( "projects_turn_lifecycle_without_prior_builder_state",
      let client_turn_id = "caller:history-turn/01" in
      let project_started client =
        project
          (J.obj
             [ ("type", J.some (J.String "task_started"));
               ("turn_id", J.some (J.String "turn-1"));
               ("client_turn_id", J.some (str_opt client));
               ("root_turn_id", J.some (J.String "root-turn"));
               ("trace_id", J.some J.Null);
               ("started_at", J.some (J.int 10));
               ("model_context_window", J.some J.Null) ])
      in
      let completed =
        project
          (J.obj
             [ ("type", J.some (J.String "task_complete"));
               ("root_turn_id", J.some (J.String "root-turn"));
               ("turn_id", J.some (J.String "turn-1"));
               ("client_turn_id", J.some (J.String client_turn_id));
               ("last_agent_message", J.some J.Null);
               ("error", J.some J.Null);
               ("started_at", J.some (J.int 10));
               ("completed_at", J.some (J.int 20));
               ("duration_ms", J.some (J.int 10_000));
               ("time_to_first_token_ms", J.some J.Null) ])
      in
      change_set_eq (project_started None) ~items:[]
        ~turns:
          [ turn_metadata "turn-1" (Some "root-turn") None
              "inProgress" J.Null (Some 10) None None ]
      && change_set_eq (project_started (Some client_turn_id))
           ~items:[]
           ~turns:
             [ turn_metadata "turn-1" (Some "root-turn")
                 (Some client_turn_id) "inProgress" J.Null (Some 10)
                 None None ]
      && change_set_eq completed ~items:[]
           ~turns:
             [ turn_metadata "turn-1" (Some "root-turn")
                 (Some client_turn_id) "completed" J.Null (Some 10)
                 (Some 20) (Some 10_000) ] );
    ( "projects_failed_turn_completion_as_snapshot",
      (* The rejected-audio metadata sibling does not reach the
         change set; only the failed turn snapshot does. *)
      let changes =
        project
          (parse
             {|{"type":"task_complete","root_turn_id":null,"turn_id":"turn-1","client_turn_id":null,"last_agent_message":null,"error":{"message":"request failed","codex_error_info":null,"misalignment":null},"started_at":10,"completed_at":20,"duration_ms":10000,"time_to_first_token_ms":null}|})
      in
      change_set_eq changes ~items:[]
        ~turns:
          [ turn_metadata "turn-1" None None "failed"
              (parse
                 {|{"message":"request failed","codexErrorInfo":null,"additionalDetails":null,"misalignment":null}|})
              (Some 10) (Some 20) (Some 10_000) ] );
    ( "projects_completed_canonical_turn_items",
      let user_item =
        parse
          {|{"type":"UserMessage","id":"user-1","client_id":null,"content":[{"type":"text","text":"hello","text_elements":[]}]}|}
      in
      let agent_item =
        parse
          {|{"type":"AgentMessage","moderation":null,"id":"agent-1","content":[{"type":"Text","text":"done"}],"phase":null,"memory_citation":null,"delivery":null,"questions":null,"file_environment":{"environment_id":"remote","cwd":"/workspace/repo/src","workspace_roots":["/workspace"]},"content_format":null,"rendering":null}|}
      in
      let user_changes =
        project
          (item_completed_event "turn-1" user_item (Some 100) 123)
      in
      let saved = parse (J.to_string agent_item) in
      let agent_changes =
        project (item_completed_event "turn-1" saved (Some 100) 123)
      in
      change_set_eq user_changes ~turns:[]
        ~items:
          [ J.obj
              [ ("turnId", J.some (J.String "turn-1"));
                ( "item",
                  J.some
                    (Mapping.thread_item_json
                       (Mapping.thread_item_payload_of_turn_item
                          user_item)
                       (Some 100L) (Some 123L)) ) ] ]
      && field2 (List.hd user_changes.Live.changed_items) "item"
           "content"
         = parse {|[{"type":"text","text":"hello","textElements":[]}]|}
      && change_set_eq agent_changes ~turns:[]
           ~items:
             [ J.obj
                 [ ("turnId", J.some (J.String "turn-1"));
                   ( "item",
                     J.some
                       (Mapping.thread_item_json
                          (Mapping.thread_item_payload_of_turn_item
                             agent_item)
                          (Some 100L) (Some 123L)) ) ] ]
      && field2 (List.hd agent_changes.Live.changed_items) "item"
           "text"
         = J.String "done"
      && json_eq
           (field2 (List.hd agent_changes.Live.changed_items) "item"
              "fileEnvironment")
           (parse
              {|{"environmentId":"remote","cwd":"/workspace/repo/src","workspaceRoots":["/workspace"]}|}) );
    ( "foreign_saved_image_keeps_its_location_in_shared_history",
      (* The non-Windows branch of the upstream cfg. *)
      all
        (List.concat_map
           (fun (path, uri) ->
             List.map
               (fun (owner, display) ->
                 let item =
                   J.obj
                     [ ("type", J.some (J.String "Extension"));
                       ("kind", J.some (J.String "image_gen.generation"));
                       ("id", J.some (J.String "image"));
                       ("status", J.some (J.String "completed"));
                       ("result", J.some (J.String ""));
                       ("savedPath", J.some (J.String path));
                       ("savedPathUri", J.some (str_opt owner)) ]
                 in
                 let payload =
                   Mapping.thread_item_payload_of_turn_item item
                 in
                 let changes =
                   project
                     (item_completed_event "turn" item (Some 100) 123)
                 in
                 match changes.Live.changed_items with
                 | [ change ] ->
                     let cached = field change "item" in
                     field payload "type" = J.String "imageGeneration"
                     && field payload "savedPath" = J.String path
                     && json_eq
                          (Mapping.remove_field
                             (Mapping.remove_field cached "startedAtMs")
                             "completedAtMs")
                          (Mapping.remove_field
                             (Mapping.remove_field
                                (Mapping.thread_item_json payload None
                                   None)
                                "startedAtMs")
                             "completedAtMs")
                     && J.find "savedPath" cached = None
                     && field cached "savedPathUri" = str_opt owner
                     && field cached "savedPathDisplay" = str_opt display
                 | _ -> false)
               [ (Some uri, None); (None, Some path) ])
           [ ("C:\\work\\a.png", "env://build/C:/work/a.png");
             ("//server/share/a.png", "env://build//server/share/a.png") ]) );
    ( "projects_optional_completed_item_lifecycle_timestamps",
      let item =
        parse
          {|{"type":"UserMessage","id":"user-1","client_id":null,"content":[]}|}
      in
      all
        (List.map
           (fun (started, completed, expected_completed) ->
             let changes =
               project
                 (item_completed_event "turn-1" item started completed)
             in
             change_set_eq changes ~turns:[]
               ~items:
                 [ J.obj
                     [ ("turnId", J.some (J.String "turn-1"));
                       ( "item",
                         J.some
                           (Mapping.thread_item_json
                              (Mapping.thread_item_payload_of_turn_item
                                 item)
                              (Option.map Int64.of_int started)
                              (Option.map Int64.of_int
                                 expected_completed)) ) ] ])
           [ (None, 123, Some 123); (Some 100, 0, None) ]) );
    ( "ignores_legacy_abort_without_turn_id_and_context_only_records",
      let aborted =
        project
          (parse
             {|{"type":"turn_aborted","root_turn_id":null,"turn_id":null,"client_turn_id":null,"reason":"interrupted","error":null,"started_at":null,"completed_at":null,"duration_ms":null}|})
      in
      let compacted =
        project_line "compacted"
          (parse
             {|{"message":"","replacement_history":null,"retained_context":null,"guardian_history":null,"mcp_resource_origins":null,"window_number":null,"first_window_id":null,"previous_window_id":null,"window_id":null,"compaction_response_id":null,"latest_token_usage_record":null,"resume_metadata":null}|})
      in
      let security_risk =
        project_line "security_risk_score"
          (parse
             {|{"scores":{"action_risk":0.92},"call_id":null,"action":null,"sampled_at":null}|})
      in
      Live.change_set_is_empty aborted
      && Live.change_set_is_empty compacted
      && Live.change_set_is_empty security_risk );
    ( "projects_identified_turn_aborts",
      let client_turn_id = "caller:interrupted-turn/01" in
      let changes =
        project
          (J.obj
             [ ("type", J.some (J.String "turn_aborted"));
               ("root_turn_id", J.some (J.String "root-turn"));
               ("turn_id", J.some (J.String "turn-1"));
               ("client_turn_id", J.some (J.String client_turn_id));
               ("reason", J.some (J.String "interrupted"));
               ("error", J.some J.Null);
               ("started_at", J.some (J.int 10));
               ("completed_at", J.some (J.int 20));
               ("duration_ms", J.some (J.int 10_000)) ])
      in
      change_set_eq changes ~items:[]
        ~turns:
          [ turn_metadata "turn-1" (Some "root-turn")
              (Some client_turn_id) "interrupted" J.Null (Some 10)
              (Some 20) (Some 10_000) ] ) ]

let checks =
  checks_event_mapping @ checks_item_builders @ checks_live
  @ checks_thread_history_projection

let check_count = List.length checks
