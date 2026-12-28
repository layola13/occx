(* codex dynamic tools empty state exec checks: body transcription.
   Upstream: dynamic-tools response/discovery, empty-state animation, exec-command and experimental-feature tests
   at 52baeae (35 declarations), as ordered
   setup/act/check/snapshot step scenarios over the
   already-transcribed bodies: inputs, keys, widths,
   snapshot names and asserted text/styles follow
   upstream; executable semantic pins for the
   pure-logic assertions are at the end of this
   module and exercised from the selftest.
   ococ overlap: mini/tui_input/tui_dialog/tui_notty
   shapes registered only, no replacement. *)

type step =
  | Setup of string
  | Act of string
  | Check of string
  | Snapshot of string

type scenario = { steps : step list }

let scenario steps = { steps }

(* ---- src/dynamic_tools_response_tests.rs ---- *)

(* src/dynamic_tools_response_tests.rs:5 *)
let oversized_wait_preserves_every_target_and_marks_shortened_answers () =
  scenario
    [ Setup "let answer = \"\\\"\\\\\\n🦀\".repeat(10_000);";
      Setup "let polls = (0..8).map(|i| json!({ \"schemaVersion\": 1, \"thread \
            \": {\"id\": format!(\"thread-{i}\"), \"status\": {\"type\": \"idl \
            e\"}}, \"cursor\": for...";
      Setup "let input = json!({\"timedOut\": false, \"wake\": {\"threadId\":  \
            \"thread-0\"}, \"polls\": polls, \"errors\": []});";
      Setup "let text = serialize(input.clone()).unwrap();";
      Check "assert!(text.len() <= MAX_RESPONSE_BYTES);";
      Setup "let output: Value = serde_json::from_str(&text).unwrap();";
      Setup "let mut expected = input;";
      Act "expected[\"truncated\"] = json!(true);";
      Check "for (index, poll) in expected[\"polls\"] .as_array_mut() .unwrap() \
             .iter_mut() .enumerate() { poll[\"truncated\"] = json!(true); let \
             retained...";
      Check "assert_eq!(output, expected);" ]

(* src/dynamic_tools_response_tests.rs:41 *)
let oversized_list_preserves_entries_and_pagination () =
  scenario
    [ Setup "let entries = (0..50) .map(|i| { json!({ \"id\": format!(\"thread- \
            {i}\"), \"kind\": \"codex\", \"title\": \"Title\".repeat(400), \"s \
            ummary\": \"Summary\"...";
      Setup "let text = serialize(json!({\"threads\": entries, \"nextCursor\":  \
            \"next-page\"})).unwrap();";
      Check "assert!(text.len() <= MAX_RESPONSE_BYTES);";
      Setup "let output: Value = serde_json::from_str(&text).unwrap();";
      Check "assert_eq!(output[\"nextCursor\"], \"next-page\");";
      Check "assert_eq!( output[\"threads\"] .as_array() .unwrap() .iter() .map \
            (|thread| thread[\"id\"].clone()) .collect::<Vec<_>>(), (0..50) .m \
            ap(|i| js..." ]

(* ---- src/dynamic_tools_tests.rs ---- *)

(* src/dynamic_tools_tests.rs:15 *)
let test_server () =
  scenario
    [ Setup "let codex_home = tempfile::tempdir()?;";
      Setup "let config = ConfigBuilder::default() .codex_home(codex_home.path( \
            ).to_path_buf()) .build() .await?;";
      Setup "let target = create_fake_paginated_rollout( codex_home.path(), \"2 \
            026-01-02T00-00-00\", \"2026-01-02T00:00:00Z\", \"Persisted test t \
            ask\", Some...";
      Setup "let path = rollout_path(codex_home.path(), \"2026-01-02T00-00-00\" \
            , &target);";
      Setup "let mut records = std::fs::read_to_string(&path)? .lines() .map(se \
            rde_json::from_str::<Value>) .collect::<Result<Vec<_>, _>>()?;";
      Setup "let start = json!({ \"type\": \"task_started\", \"turn_id\": \"per \
            sisted-turn\", \"model_context_window\": null });";
      Setup "let messages = (0..older_messages).map(|i| { json!({ \"type\": \"i \
            tem_completed\", \"thread_id\": target, \"turn_id\": \"persisted-t \
            urn\", \"item\": ...";
      Act "for payload in std::iter::once(start).chain(messages).chain([ json \
            !({ \"type\": \"item_completed\", \"thread_id\": target, \"turn_id \
            \": \"persiste...";
      Setup "let records = records .into_iter() .map(|record| record.to_string( \
            )) .collect::<Vec<_>>() .join(\"\\n\");";
      Act "std::fs::write(path, format!(\"{records}\\n\"))?;";
      Setup "let mut server = crate::start_embedded_app_server_for_picker(&conf \
            ig).await?;";
      Setup "let source = server .start_thread(&config) .await? .session .threa \
            d_id .to_string();";
      Act "server .resume_thread( &crate::test_support::client_settings(&conf \
            ig), config, ThreadId::from_string(&target)?, ResumeModelSettings: \
            :Rest...";
      Act "Ok((codex_home, server, source, target))" ]

(* src/dynamic_tools_tests.rs:154 *)
let cancelling_discovery_releases_new_and_unclaimed_resumed_threads () =
  scenario
    [ Act "use codex_app_server_client::AppServerClient;";
      Act "use codex_app_server_client::CloudClient;";
      Act "use codex_app_server_client::CloudOperation;";
      Check "for resumed in [false, true] { let id = ThreadId::new(); let (clie \
            nt, mut commands, _events) = CloudClient::channel(/*capacity*/ 1); \
             let ..." ]

(* src/dynamic_tools_tests.rs:206 *)
let background_thread () =
  scenario
    [ Act "json!({ \"id\": id, \"sessionId\": \"session\", \"preview\": \"\", \
             \"ephemeral\": false, \"modelProvider\": \"openai\", \"createdAt \
            \": 0, \"updatedAt\": 0, \"..." ]

(* src/dynamic_tools_tests.rs:216 *)
let cancelled_registration_waits_for_the_ui_before_releasing_ownership () =
  scenario
    [ Act "use codex_app_server_client::AppServerClient;";
      Act "use codex_app_server_client::CloudClient;";
      Check "for accepted in [false, true] { let id = ThreadId::new(); let (cli \
            ent, mut commands, _events) = CloudClient::channel(/*capacity*/ 1) \
            ; let..." ]

(* src/dynamic_tools_tests.rs:267 *)
let stalled_background_discovery_does_not_block_validation () =
  scenario
    [ Act "use codex_app_server_client::AppServerClient;";
      Act "use codex_app_server_client::CloudClient;";
      Check "for attached in [true, false] { // Keep the host connected without \
             answering any discovery request. let (client, _commands, _events) \
             = Cl..." ]

(* src/dynamic_tools_tests.rs:310 *)
let stalled_resume_config_leaves_automatic_daybreak_with_the_host () =
  scenario
    [ Act "use codex_app_server_client::AppServerClient;";
      Act "use codex_app_server_client::CloudClient;";
      Act "use codex_app_server_client::CloudOperation;";
      Setup "let (client, mut commands, _events) = CloudClient::channel(/*capac \
            ity*/ 2);";
      Setup "let client = AppServerClient::Cloud(client);";
      Setup "let handle = client.request_handle();";
      Setup "let mut thread: Thread = serde_json::from_value(background_thread( \
            ThreadId::new())).unwrap();";
      Act "thread.daybreak_program_propagation_enrolled = Some(true);";
      Setup "let mut features = Features::with_defaults();";
      Act "features.set_enabled(Feature::CliDaybreak, /*enabled*/ true);";
      Setup "let lookup = background_turn_program( &features, &handle, &thread, \
             BackgroundModel { model: \"test\", provider: \"openai\", supports \
            _selector...";
      Check "let host = async { loop { let command = commands.recv().await.unwr \
            ap(); let CloudOperation::Request(request) = command.operation els \
            e { p...";
      Setup "let (program, _pending) = tokio::time::timeout(Duration::from_secs \
            (/*secs*/ 6), async { tokio::join!(lookup, host) }) .await .expect \
            (\"con...";
      Check "assert_eq!(program.unwrap(), None);" ]

(* src/dynamic_tools_tests.rs:367 *)
let failed_background_validation_releases_only_the_requested_subscription () =
  scenario
    [ Act "use codex_app_server_client::AppServerClient;";
      Act "use codex_app_server_client::CloudClient;";
      Act "use codex_app_server_client::CloudOperation;";
      Act "use codex_app_server_protocol::JSONRPCErrorError;";
      Act "use std::sync::Arc;";
      Check "for (mismatch, saved, required, account) in [ (false, None, false, \
             \"chatgpt\"), (false, None, false, \"gateway\"), (true, None, fal \
            se, \"chat..." ]

(* src/dynamic_tools_tests.rs:512 *)
let turn_summary () =
  scenario
    [ Act "summarize_turn(turn, include_outputs, output_chars, &mut HashMap:: \
            new())" ]

(* src/dynamic_tools_tests.rs:516 *)
let response_json () =
  scenario
    [ Check "assert!(response.success, \"tool call failed: {response:?}\");";
      Check "let [DynamicToolCallOutputContentItem::InputText { text }] = respo \
            nse.content_items.as_slice() else { panic!(\"expected one JSON tex \
            t resp...";
      Act "serde_json::from_str(text).expect(\"dynamic tool response should c \
            ontain JSON\")" ]

(* src/dynamic_tools_tests.rs:526 *)
let read_thread_returns_the_newest_twenty_items_in_order () =
  scenario
    [ Setup "let (_home, server, source, target) = test_server(json!({}), /*old \
            er_messages*/ 25).await?;";
      Setup "let mut expected = (7..25).map(|i| format!(\"older-{i}\")).collect \
            ::<Vec<_>>();";
      Act "expected.extend([ \"persisted-message\".to_string(), \"persisted-t \
            ool\".to_string(), ]);";
      Check "for include_outputs in [false, true] { let read = response_json( c \
            all_tool( &server, &source, \"read_thread\", json!({ \"threadId\": \
             target, ...";
      Act "Ok(())" ]

(* src/dynamic_tools_tests.rs:559 *)
let oversized_read_preserves_answer_in_next_model_request () =
  scenario
    [ Setup "let (_home, app_server, source, target) = test_server( json!({\"pa \
            dding\": \"supporting tool arguments\".repeat(4_000)}), /*older_me \
            ssages*/ ...";
      Setup "let mock_server = responses::start_mock_server().await;";
      Setup "let call_id = \"read-task\";";
      Setup "let mock = responses::mount_sse_sequence( &mock_server, vec![ resp \
            onses::sse(vec![ responses::ev_response_created(\"resp-1\"), respo \
            nses::e...";
      Setup "let home = tempfile::tempdir()?;";
      Setup "let base_url = mock_server.uri();";
      Act "std::fs::write( home.path().join(\"config.toml\"), format!( r#\" m \
            odel = \"gpt-5.5\" model_provider = \"readback-test\" tool_output_ \
            token_limit ...";
      Setup "let config = ConfigBuilder::default() .codex_home(home.path().to_p \
            ath_buf()) .build() .await?;";
      Setup "let mut model_server = crate::start_embedded_app_server_for_picker \
            (&config).await?;";
      Setup "let started: codex_app_server_protocol::ThreadStartResponse = requ \
            est(&model_server.request_handle(), |request_id| { ClientRequest:: \
            Threa...";
      Setup "let _: TurnStartResponse = request(&model_server.request_handle(), \
             |request_id| { ClientRequest::TurnStart { request_id, params: Tur \
            nStar...";
      Setup "let result = call_tool( &app_server, &source, \"read_thread\", jso \
            n!({\"threadId\": target}), ) .await;";
      Setup "let expected = response_json(result.clone());";
      Check "assert_eq!(expected[\"truncated\"], true);";
      Check "assert_eq!(expected[\"pathScope\"], \"source chat only\");";
      Check "assert_eq!( expected[\"turns\"][0][\"items\"], json!([{ \"type\":  \
            \"agentMessage\", \"id\": \"persisted-message\", \"phase\": \"fina \
            l_answer\", \"text\": \"...";
      Check "assert_eq!(expected[\"page\"][\"order\"], \"newest_first\");";
      Check "tokio::time::timeout(Duration::from_secs(/*secs*/ 30), async { whi \
            le let Some(event) = model_server.next_event().await { match event \
            .even...";
      Setup "let requests = mock.requests();";
      Check "assert_eq!(requests.len(), 2);";
      Setup "let output = requests[1].function_call_output(call_id);";
      Setup "let text = output[\"output\"].as_str().expect(\"text response\");";
      Check "assert!(text.len() > 999);";
      Check "assert!(text.len() <= response::MAX_RESPONSE_BYTES);";
      Check "assert_eq!(serde_json::from_str::<Value>(text)?, expected);";
      Act "model_server.shutdown().await?;";
      Act "Ok(())" ]

(* src/dynamic_tools_tests.rs:701 *)
let delegated_prompts_match_desktop_xml_contract () =
  scenario
    [ Check "for (namespace, kind, expected) in [ (\"codex_tui\", Some(Function \
            CallOutputKind::Delegation), true), (\"codex_app\", None, true), ( \
            \"codex_ap...";
      Check "assert_eq!( delegated_prompt(\"thread-1\", \"Check <main> & report \
             > status\"), \"<codex_delegation>\\n <source_thread_id>thread-1</ \
            source_thre...";
      Check "assert!( validate_prompt( &delegated_prompt(\"thread-1\", &\"&\".r \
            epeat(MAX_INPUT_BYTES)), MAX_DELEGATED_INPUT_BYTES, ) .is_err() );" ]

(* src/dynamic_tools_tests.rs:736 *)
let activity_metadata_is_retained_without_including_outputs () =
  scenario
    [ Setup "let assistant_text = \"Working\".repeat(400);";
      Setup "let turn: Turn = serde_json::from_value(json!({ \"id\": \"turn-1\" \
            , \"status\": \"completed\", \"items\": [ {\"type\": \"reasoning\" \
            , \"id\": \"thought-1\"...";
      Setup "let summary = response_json( success_response(turn_summary( &turn, \
             /*include_outputs*/ false, DEFAULT_OUTPUT_CHARS, )) .expect(\"tas \
            k resp...";
      Check "assert_eq!( summary[\"items\"], json!([ {\"type\": \"reasoning\",  \
            \"id\": \"thought-1\", \"summary\": [\"Thinking\"]}, {\"type\": \" \
            commandExecution\", \"id...";
      Setup "let full = turn_summary(&turn, /*include_outputs*/ true, DEFAULT_O \
            UTPUT_CHARS);";
      Check "assert_eq!( full[\"items\"][0][\"content\"], json!([{\"text\": \"P \
            rivate reasoning\", \"truncated\": false}]) );";
      Check "assert_eq!( full[\"items\"][1][\"output\"], json!({\"text\": \"Com \
            mand output\", \"truncated\": false}) );";
      Check "assert_eq!( full[\"items\"][2][\"changes\"][0][\"diff\"], json!({ \
            \"text\": \"+hello\", \"truncated\": false}) );";
      Check "assert_eq!( full[\"items\"][8][\"result\"], json!({\"text\": \"ima \
            ge bytes\", \"truncated\": false}) );";
      Check "assert_eq!( full[\"items\"][13][\"output\"], json!({\"text\": dele \
            gated_prompt(\"source-3\", \"Scheduled work\"), \"truncated\": fal \
            se}) );";
      Setup "let no_outputs = turn_summary( &turn, /*include_outputs*/ true, /* \
            output_chars*/ 0, );";
      Check "assert_eq!(no_outputs[\"items\"][5][\"text\"], assistant_text);";
      Check "assert_eq!( no_outputs[\"items\"][1][\"output\"], json!({\"text\": \
             \"\", \"truncated\": true, \"originalChars\": 14}) );";
      Check "assert_eq!( no_outputs[\"items\"][8][\"result\"], json!({\"text\": \
             \"\", \"truncated\": true, \"originalChars\": 11}) );";
      Act "Ok(())" ]

(* src/dynamic_tools_tests.rs:863 *)
let reading_another_chats_remote_history_does_not_export_its_selectors () =
  scenario
    [ Setup "let turn: Turn = serde_json::from_value(json!({ \"id\": \"turn-1\" \
            , \"status\": \"completed\", \"items\": [ {\"type\": \"fileChange \
            \", \"id\": \"edit\", \"s...";
      Check "for include_outputs in [false, true] { let summary = turn_summary( \
            &turn, include_outputs, DEFAULT_OUTPUT_CHARS); assert!(!summary.to \
            _stri...";
      Act "Ok(())" ]

(* src/dynamic_tools_tests.rs:912 *)
let file_backed_image_generation_is_retained_as_a_reference () =
  scenario
    [ Setup "let turn: Turn = serde_json::from_value(json!({ \"id\": \"turn-1\" \
            , \"status\": \"completed\", \"items\": [{ \"type\": \"imageGenera \
            tion\", \"id\": \"imag...";
      Check "assert_eq!( turn_summary(&turn, /*include_outputs*/ true, DEFAULT_ \
            OUTPUT_CHARS)[\"items\"][0], json!({ \"type\": \"imageGeneration\" \
            , \"id\": \"im...";
      Check "assert_eq!( turn_summary(&turn, /*include_outputs*/ false, DEFAULT \
            _OUTPUT_CHARS)[\"items\"][0], json!({ \"type\": \"imageGeneration \
            \", \"id\": \"i...";
      Act "Ok(())" ]

(* src/dynamic_tools_tests.rs:949 *)
let task_management_tools_use_existing_app_server_operations () =
  scenario
    [ Setup "let (codex_home, server, source, target) = test_server(json!({}),  \
            /*older_messages*/ 0).await?;";
      Setup "let listed = response_json(call_tool(&server, &source, \"list_thre \
            ads\", json!({})).await);";
      Check "assert_eq!(listed[\"schemaVersion\"], 5);";
      Check "assert_eq!( listed[\"navigationHint\"], \"Link to a returned threa \
            d in Markdown as [title](codex://threads/<id>); clicking opens it  \
            in the T...";
      Check "assert!( listed[\"threads\"] .as_array() .is_some_and(|threads| {  \
            threads.iter().any(|thread| thread[\"id\"] == target) }) );";
      Setup "let legacy = create_fake_rollout( codex_home.path(), \"2026-01-03T \
            00-00-00\", \"2026-01-03T00:00:00Z\", \"Legacy test task\", Some( \
            \"openai\"), /...";
      Check "for thread_id in [&target, &legacy] { let read = response_json( ca \
            ll_tool( &server, &source, \"read_thread\", json!({\"threadId\": t \
            hread_id,...";
      Setup "let renamed = response_json( call_tool( &server, &source, \"set_th \
            read_title\", json!({\"threadId\": target, \"title\": \"Renamed ta \
            sk\"}), ) .aw...";
      Check "assert_eq!( renamed, json!({\"threadId\": target, \"title\": \"Ren \
            amed task\"}) );";
      Setup "let forked = response_json( call_tool(&server, &source, \"fork_thr \
            ead\", json!({\"threadId\": target})).await, );";
      Check "assert_ne!(forked[\"threadId\"], target);";
      Setup "let self_forked = response_json(call_tool(&server, &target, \"fork \
            _thread\", json!({})).await);";
      Check "assert_ne!(self_forked[\"threadId\"], target);";
      Check "assert_eq!(self_forked[\"sourceThreadId\"], target);";
      Check "assert_eq!( self_forked[\"environment\"], json!({\"type\": \"same- \
            directory\"}) );";
      Setup "let self_archive = call_tool( &server, &source, \"set_thread_archi \
            ved\", json!({\"threadId\": source.to_uppercase(), \"archived\": t \
            rue}), ) .a...";
      Check "assert!(!self_archive.success);";
      Setup "let archived = response_json( call_tool( &server, &source, \"set_t \
            hread_archived\", json!({\"threadId\": target, \"archived\": true} \
            ), ) .await...";
      Check "assert_eq!(archived, json!({\"threadId\": target, \"archived\": tr \
            ue}));";
      Setup "let mut expected_archived = vec![target.clone()];";
      Check "for day in 4..12 { let archived_id = create_fake_paginated_rollout \
            ( codex_home.path(), &format!(\"2026-01-{day:02}T00-00-00\"), &for \
            mat!(\"2...";
      Setup "let mut archived_threads = response_json( call_tool( &server, &sou \
            rce, \"list_archived_threads\", json!({\"limit\": 2}), ) .await, ) \
            ;";
      Check "assert!( archived_threads[\"threads\"] .as_array() .is_some_and(|t \
            hreads| threads.len() < expected_archived.len()) );";
      Setup "let mut listed_archived = Vec::new();";
      Check "loop { assert_eq!(archived_threads[\"navigationHint\"], listed[\"n \
            avigationHint\"]); listed_archived.extend( archived_threads[\"thre \
            ads\"] .as_...";
      Act "expected_archived.sort();";
      Act "listed_archived.sort();";
      Check "assert_eq!(listed_archived, expected_archived);";
      Setup "let restored = response_json( call_tool( &server, &source, \"set_t \
            hread_archived\", json!({\"threadId\": target, \"archived\": false \
            }), ) .awai...";
      Check "assert_eq!(restored, json!({\"threadId\": target, \"archived\": fa \
            lse}));";
      Act "server.shutdown().await?;";
      Act "Ok(())" ]

(* src/dynamic_tools_tests.rs:1128 *)
let wait_threads_preserves_snapshots_and_rejects_self_wait () =
  scenario
    [ Setup "let (_codex_home, server, source, target) = test_server(json!({}), \
             /*older_messages*/ 0).await?;";
      Setup "let snapshot = response_json( call_tool( &server, &source, \"wait_ \
            threads\", json!({\"targets\": [{\"threadId\": target}, {\"threadI \
            d\": \"missing...";
      Check "assert_eq!(snapshot[\"timedOut\"], false);";
      Check "assert_eq!(snapshot[\"wake\"][\"threadId\"], target);";
      Check "assert_eq!(snapshot[\"wake\"][\"reason\"], \"turnCompleted\");";
      Check "assert!(snapshot.get(\"errors\").is_none());";
      Check "assert_eq!( snapshot[\"wake\"][\"turnId\"], snapshot[\"polls\"][0] \
            [\"latestTurn\"][\"id\"] );";
      Setup "let assistant = &snapshot[\"polls\"][0][\"latestAssistantMessage\" \
            ];";
      Check "assert_eq!(assistant[\"id\"], \"persisted-message\");";
      Check "assert_eq!( assistant[\"turnId\"], snapshot[\"polls\"][0][\"latest \
            Turn\"][\"id\"] );";
      Check "assert_eq!( assistant, &json!({ \"id\": \"persisted-message\", \"t \
            urnId\": \"persisted-turn\", \"text\": \"Persisted assistant outpu \
            t\".repeat(120), ...";
      Check "assert_eq!( snapshot[\"polls\"][0][\"latestToolMarker\"], json!({  \
            \"id\": \"persisted-tool\", \"turnId\": \"persisted-turn\", \"type \
            \": \"dynamicToolCal...";
      Setup "let cursor = snapshot[\"polls\"][0][\"cursor\"] .as_str() .expect( \
            \"snapshot cursor\") .to_string();";
      Setup "let cursor_value: Value = serde_json::from_str(&cursor)?;";
      Check "assert_eq!( cursor_value[\"turnId\"], snapshot[\"polls\"][0][\"lat \
            estTurn\"][\"id\"] );";
      Check "assert_eq!( cursor_value[\"turnStatus\"], snapshot[\"polls\"][0][ \
            \"latestTurn\"][\"status\"] );";
      Check "assert_eq!(cursor_value[\"latestItemId\"], \"persisted-tool\");";
      Setup "let unchanged = response_json( call_tool( &server, &source, \"wait \
            _threads\", json!({\"targets\": [{\"threadId\": target, \"afterCur \
            sor\": cursor...";
      Check "assert_eq!(unchanged[\"timedOut\"], true);";
      Check "assert_eq!(unchanged[\"wake\"], Value::Null);";
      Check "assert_eq!(unchanged[\"polls\"][0][\"changed\"], false);";
      Check "assert_eq!(unchanged[\"polls\"][0][\"latestAssistantMessage\"], Va \
            lue::Null);";
      Setup "let self_wait = call_tool( &server, &source, \"wait_threads\", jso \
            n!({\"targets\": [{\"threadId\": source.to_uppercase()}], \"timeou \
            tMs\": 0}), )...";
      Check "assert!(!self_wait.success);";
      Setup "let duplicate_wait = call_tool( &server, &source, \"wait_threads\" \
            , json!({\"targets\": [{\"threadId\": target}, {\"threadId\": targ \
            et.to_upperca...";
      Check "assert!(!duplicate_wait.success);";
      Act "server.shutdown().await?;";
      Act "Ok(())" ]

(* src/dynamic_tools_tests.rs:1221 *)
let task_creation_and_followup_start_background_turns () =
  scenario
    [ Setup "let (codex_home, mut server, source, target) = test_server(json!({ \
            }), /*older_messages*/ 0).await?;";
      Check "for (tool, arguments) in [ ( \"create_thread\", json!({\"prompt\": \
             \"&\".repeat(MAX_INPUT_BYTES)}), ), ( \"send_message_to_thread\", \
             json!({\"thre...";
      Check "assert!( !call_tool( &server, &source, \"send_message_to_thread\", \
             json!({\"threadId\": target, \"prompt\": \"Follow up\", \"model\" \
            : \"\"}), ) .awai...";
      Setup "let ephemeral: codex_app_server_protocol::ThreadStartResponse = re \
            quest(&server.request_handle(), |request_id| { ClientRequest::Thre \
            adSta...";
      Setup "let rejected = call_tool( &server, &ephemeral.thread.id, \"create_ \
            thread\", json!({\"prompt\": \"Start a background task\"}), ) .awa \
            it;";
      Check "assert!(!rejected.success);";
      Setup "let inherited_sandbox = codex_app_server_protocol::SandboxPolicy:: \
            WorkspaceWrite { writable_roots: vec![ codex_utils_absolute_path:: \
            Absol...";
      Act "request::<codex_app_server_protocol::ThreadSettingsUpdateResponse> \
            ( &server.request_handle(), |request_id| ClientRequest::ThreadSett \
            ingsU...";
      Act "while let Some(event) = server.next_event().await { if let AppServ \
            erEvent::ServerNotification(notification) = event.event && matches \
            !(*no...";
      Setup "let created = response_json( call_tool( &server, &target, \"create \
            _thread\", json!({\"prompt\": \"x\".repeat(MAX_INPUT_BYTES), \"tit \
            le\": \"Backgr...";
      Check "assert!(created[\"threadId\"].is_string());";
      Setup "let child: ThreadResumeResponse = request(&server.request_handle() \
            , |request_id| { ClientRequest::ThreadResume { request_id, params: \
             Thre...";
      Check "assert_eq!(child.sandbox, inherited_sandbox);";
      Setup "let continued = response_json( call_tool( &server, &source, \"send \
            _message_to_thread\", json!({\"threadId\": target, \"prompt\": \"x \
            \".repeat(MAX...";
      Check "assert_eq!(continued[\"threadId\"], target);";
      Setup "let oversized = call_tool( &server, &source, \"list_archived_threa \
            ds\", json!({\"cursor\": \"x\".repeat(MAX_ERROR_CHARS + 1)}), ) .a \
            wait;";
      Check "assert!(!oversized.success);";
      Check "assert!( matches!(&oversized.content_items[..], [DynamicToolCallOu \
            tputContentItem::InputText { text }] if text.chars().count() <= MA \
            X_ERR...";
      Act "server.shutdown().await?;";
      Act "Ok(())" ]

(* src/dynamic_tools_tests.rs:1354 *)
let non_openai_background_turn_skips_discovery () =
  scenario
    [ Act "use codex_app_server_client::AppServerClient;";
      Act "use codex_app_server_client::CloudClient;";
      Act "use futures::FutureExt;";
      Setup "let (client, mut commands, _events) = CloudClient::channel(/*capac \
            ity*/ 2);";
      Setup "let client = AppServerClient::Cloud(client);";
      Setup "let mut features = Features::with_defaults();";
      Act "features.set_enabled(Feature::CliDaybreak, /*enabled*/ true);";
      Setup "let thread: Thread = serde_json::from_value(background_thread(Thre \
            adId::new())).unwrap();";
      Setup "let program = background_turn_program( &features, &client.request_ \
            handle(), &thread, BackgroundModel { model: \"test\", provider: \" \
            gateway\"...";
      Check "assert_eq!(program.unwrap(), None);";
      Check "assert!(commands.try_recv().is_err());" ]

(* ---- src/empty_state_animation_tests.rs ---- *)

(* src/empty_state_animation_tests.rs:8 *)
let first_screen_stage_ignores_notices_and_hides_instead_of_shrinking () =
  scenario
    [ Setup "let mut animation = EmptyStateAnimation::default();";
      Act "animation.start_fresh();";
      Setup "let screen = Rect::new( /*x*/ 7, /*y*/ 3, /*width*/ 80, /*height*/ \
             44, );";
      Setup "let mut buffer = Buffer::empty(screen);";
      Check "for header_rows in [5, 7, 11] { buffer.reset(); let free = Rect::n \
            ew( screen.x, screen.y + header_rows, screen.width, screen.height  \
            - hea...";
      Act "// Content which reaches the center must win; it must not move the \
             stage down. let free = Rect::new(screen.x, /*y*/ 20, screen.width \
            , /*h...";
      Act "animation.render_first_screen( screen, free, &mut buffer, Some(Com \
            poserState::Empty), MotionMode::Animated, );";
      Check "assert_eq!(animation.stage, None);";
      Check "// Both sides of the minimum size, and a terminal that is too shor \
            t for the full logo. for (width, height, expected) in [(44, 36, tr \
            ue), ..." ]

(* src/empty_state_animation_tests.rs:66 *)
let first_screen_single_click_replays_the_visible_blossom () =
  scenario
    [ Setup "let mut animation = EmptyStateAnimation::default();";
      Act "animation.start_fresh();";
      Setup "let screen = Rect::new( /*x*/ 0, /*y*/ 0, /*width*/ 80, /*height*/ \
             44, );";
      Setup "let mut buffer = Buffer::empty(screen);";
      Setup "let click = MouseEvent { kind: MouseEventKind::Down(MouseButton::L \
            eft), column: 40, row: 22, modifiers: KeyModifiers::NONE, };";
      Setup "let draw = |animation: &mut EmptyStateAnimation, buffer: &mut Buff \
            er, composer| { buffer.reset(); animation.render_first_screen(scre \
            en, s...";
      Check "assert_eq!( draw(&mut animation, &mut buffer, Some(ComposerState:: \
            Empty)), None );";
      Setup "let static_frame = buffer.clone();";
      Check "for other in [ MouseEvent { column: 0, row: 0, ..click }, MouseEve \
            nt { modifiers: KeyModifiers::CONTROL, ..click }, MouseEvent { kin \
            d: Mo...";
      Check "assert_eq!( draw(&mut animation, &mut buffer, Some(ComposerState:: \
            Empty)), None );";
      Check "assert_eq!(buffer, static_frame);";
      Check "assert!(animation.handle_mouse(click));";
      Check "// Release belongs to the transcript if it started a selection out \
            side the logo. assert!(!animation.handle_mouse(MouseEvent { kind:  \
            Mouse...";
      Check "assert_eq!( draw(&mut animation, &mut buffer, Some(ComposerState:: \
            Empty)), Some(FRAME_INTERVAL) );";
      Check "assert_eq!(buffer, static_frame);";
      Setup "let started = animation.last_frame.unwrap();";
      Setup "let stage = animation.stage.unwrap();";
      Act "buffer.reset();";
      Check "assert_eq!( animation.render_in_at( stage, &mut buffer, Presentati \
            on::Animated, started + sequence::STATIC_FADE, ), Some(FRAME_INTER \
            VAL) );";
      Check "assert_ne!(buffer, static_frame);";
      Check "assert!(animation.handle_mouse(click));";
      Check "assert_eq!( draw(&mut animation, &mut buffer, Some(ComposerState:: \
            Empty)), Some(FRAME_INTERVAL) );";
      Check "assert_eq!(buffer, static_frame);";
      Setup "let finished_at = animation.last_frame.unwrap() + sequence::SPIN_D \
            URATION - animation.spin_elapsed;";
      Setup "let mut fade_frames = Vec::new();";
      Check "for elapsed in [ Duration::ZERO, sequence::STATIC_FADE / 2, sequen \
            ce::STATIC_FADE, ] { buffer.reset(); crate::terminal_palette::with \
            _test...";
      Snapshot "insta::assert_snapshot!(\"first_screen_replay_fade\", fade_frames. \
            join(\"\\n\"));";
      Check "assert_eq!( draw(&mut animation, &mut buffer, Some(ComposerState:: \
            Empty)), None );";
      Check "assert_eq!(buffer, static_frame);";
      Check "assert!(!animation.replaying);";
      Check "assert!(animation.handle_mouse(click));";
      Check "assert_eq!( draw(&mut animation, &mut buffer, Some(ComposerState:: \
            Draft)), Some(FRAME_INTERVAL) );";
      Act "animation.spin_elapsed = sequence::SPIN_DURATION + sequence::STATI \
            C_FADE;";
      Check "assert!(!animation.handle_mouse(click));";
      Check "assert_eq!( draw(&mut animation, &mut buffer, Some(ComposerState:: \
            Empty)), None );";
      Check "assert_eq!(buffer, static_frame);";
      Act "// Disabling motion removes both the logo and its click target. bu \
            ffer.reset();";
      Act "animation.render_first_screen( screen, screen, &mut buffer, Some(C \
            omposerState::Empty), MotionMode::Reduced, );";
      Check "assert_eq!(buffer, Buffer::empty(screen));";
      Check "assert!(!animation.handle_mouse(click));" ]

(* src/empty_state_animation_tests.rs:211 *)
let loop_closes_and_light_themes_preserve_coverage () =
  scenario
    [ Setup "let mut renderer = Renderer::default();";
      Setup "let dark = Lighting::terminal(/*fg*/ (210, 221, 235), /*bg*/ (15,  \
            20, 37));";
      Setup "let first = renderer .frame( /*columns*/ 60, /*rows*/ 21, /*phase* \
            / 0.0, &dark, ) .to_vec();";
      Check "assert_eq!( renderer.frame( /*columns*/ 60, /*rows*/ 21, /*phase*/ \
             1.0, &dark ), first );";
      Setup "let other_mark = renderer.frame( /*columns*/ 60, /*rows*/ 21, /*ph \
            ase*/ 0.5, &dark, );";
      Check "assert!(first.iter().any(|cell| cell.dots != 0));";
      Check "assert!(other_mark.iter().any(|cell| cell.dots != 0));";
      Check "assert_ne!(other_mark, first);";
      Setup "let light = Lighting::terminal(/*fg*/ (32, 32, 32), /*bg*/ (250, 2 \
            50, 250));";
      Setup "let light_frame = renderer.frame( /*columns*/ 60, /*rows*/ 21, /*p \
            hase*/ 0.0, &light, );";
      Check "assert_eq!( light_frame.iter().map(|cell| cell.dots).collect::<Vec \
            <_>>(), first.iter().map(|cell| cell.dots).collect::<Vec<_>>() );";
      Check "for cell in light_frame.iter().filter(|cell| cell.dots != 0) { let \
             [_, r, g, b] = cell.rgb.to_be_bytes(); assert!( r < 200 && g < 20 \
            0 && ..." ]

(* src/empty_state_animation_tests.rs:249 *)
let background_only_keeps_logo_visible_and_composer_shaded () =
  scenario
    [ Setup "let colors = terminal_palette::DefaultColors { fg: None, bg: (210, \
             221, 235), };";
      Snapshot "terminal_palette::with_test_palette(Some(colors), || { let area =  \
            Rect::new( /*x*/ 0, /*y*/ 0, /*width*/ 48, /*height*/ 17, ); let m \
            ut bu..." ]

(* src/empty_state_animation_tests.rs:274 *)
let faded_presentation_settles_without_redraws_then_resumes () =
  scenario
    [ Setup "let area = Rect::new( /*x*/ 0, /*y*/ 0, /*width*/ 48, /*height*/ 1 \
            7, );";
      Setup "let start = Instant::now();";
      Check "for elapsed in [ Duration::from_secs(/*secs*/ 2), sequence::SPIN_D \
            URATION - FRAME_INTERVAL * 2, ] { let mut animation = EmptyStateAn \
            imati..." ]

(* src/empty_state_animation_tests.rs:356 *)
let skipped_frames_preserve_spin_until_visible_time_resumes () =
  scenario
    [ Setup "let area = Rect::new( /*x*/ 0, /*y*/ 0, /*width*/ 48, /*height*/ 1 \
            7, );";
      Setup "let start = Instant::now();";
      Act "// The same pause is used before editor handoff and after a job-co \
            ntrol resume. // Calling it after an arbitrarily long interruption \
             must...";
      Act "animation.start_fresh();";
      Setup "let mut buffer = Buffer::empty(area);";
      Act "animation.render_in_at(area, &mut buffer, Presentation::Animated,  \
            start);";
      Setup "let visible = Duration::from_millis(/*millis*/ 150);";
      Act "buffer.reset();";
      Act "animation.render_in_at(area, &mut buffer, Presentation::Animated,  \
            start + visible);";
      Setup "let before = buffer.clone();";
      Act "animation.pause_clock();";
      Setup "let resumed = start + Duration::from_secs(/*secs*/ 3600);";
      Act "buffer.reset();";
      Check "assert_eq!( animation.render_in_at(area, &mut buffer, Presentation \
            ::Animated, resumed), Some(FRAME_INTERVAL) );";
      Check "assert_eq!(buffer, before);";
      Check "assert_eq!(animation.spin_elapsed, visible);";
      Act "buffer.reset();";
      Act "animation.render_in_at( area, &mut buffer, Presentation::Animated, \
             resumed + FRAME_INTERVAL, );";
      Check "assert_eq!(animation.spin_elapsed, visible + FRAME_INTERVAL);" ]

(* src/empty_state_animation_tests.rs:391 *)
let hidden_and_clipped_frames_preserve_spin_budget_without_restarting () =
  scenario
    [ Setup "let area = Rect::new( /*x*/ 0, /*y*/ 0, /*width*/ 48, /*height*/ 1 \
            7, );";
      Setup "let start = Instant::now();";
      Check "for hidden_area in [area, Rect::default()] { let mut animation = E \
            mptyStateAnimation::default(); animation.start_fresh(); animation. \
            spin_..." ]

(* src/empty_state_animation_tests.rs:439 *)
let onboarding_keeps_full_color_after_budget_and_pause () =
  scenario
    [ Snapshot "crate::terminal_palette::with_test_default_colors( crate::terminal \
            _probe::DefaultColors { fg: (210, 221, 235), bg: (15, 20, 37), },  \
            || { ..." ]

(* ---- src/exec_command.rs ---- *)

(* src/exec_command.rs:58 *)
let test_escape_command () =
  scenario
    [ Setup "let args = vec![\"foo\".into(), \"bar baz\".into(), \"weird&stuff \
            \".into()];";
      Setup "let cmdline = escape_command(&args);";
      Check "assert_eq!(cmdline, \"foo 'bar baz' 'weird&stuff'\");" ]

(* src/exec_command.rs:65 *)
let test_strip_bash_lc_and_escape () =
  scenario
    [ Act "// Test bash let args = vec![\"bash\".into(), \"-lc\".into(), \"ec \
            ho hello\".into()];";
      Setup "let cmdline = strip_bash_lc_and_escape(&args);";
      Check "assert_eq!(cmdline, \"echo hello\");";
      Act "// Test zsh let args = vec![\"zsh\".into(), \"-lc\".into(), \"echo \
             hello\".into()];";
      Setup "let cmdline = strip_bash_lc_and_escape(&args);";
      Check "assert_eq!(cmdline, \"echo hello\");";
      Act "// Test absolute path to zsh let args = vec![\"/usr/bin/zsh\".into \
            (), \"-lc\".into(), \"echo hello\".into()];";
      Setup "let cmdline = strip_bash_lc_and_escape(&args);";
      Check "assert_eq!(cmdline, \"echo hello\");";
      Act "// Test absolute path to bash let args = vec![\"/bin/bash\".into() \
            , \"-lc\".into(), \"echo hello\".into()];";
      Setup "let cmdline = strip_bash_lc_and_escape(&args);";
      Check "assert_eq!(cmdline, \"echo hello\");" ]

(* src/exec_command.rs:88 *)
let split_command_string_round_trips_shell_wrappers () =
  scenario
    [ Setup "let command = shlex::try_join([\"/bin/zsh\", \"-lc\", r#\"python3  \
            -c 'print(\"Hello, world!\")'\"#]) .expect(\"round-trippable comma \
            nd\");";
      Check "assert_eq!( split_command_string(&command), vec![ \"/bin/zsh\".to_ \
            string(), \"-lc\".to_string(), r#\"python3 -c 'print(\"Hello, worl \
            d!\")'\"#.to_..." ]

(* src/exec_command.rs:103 *)
let split_command_string_preserves_non_roundtrippable_windows_commands () =
  scenario
    [ Setup "let command = r#\"C:\\Program Files\\Git\\bin\\bash.exe -lc \"echo \
             hi\"\"#;";
      Check "assert_eq!(split_command_string(command), vec![command.to_string() \
            ]);" ]

(* ---- src/experimental_features_tests.rs ---- *)

(* src/experimental_features_tests.rs:13 *)
let experimental_features_rpc_paginates_thread_config_and_bounds_bad_servers () =
  scenario
    [ Check "for scenario in [\"pages\", \"cycle\", \"limit\", \"error\", \"tim \
            eout\"] { let listener = tokio::net::TcpListener::bind(\"127.0.0.1 \
            :0\").await.unwra..." ]

(* src/experimental_features_tests.rs:156 *)
let experimental_feature_writes_use_server_defaults_and_refresh_configured_values () =
  scenario
    [ Check "for scenario in [ \"overridden\", \"write_error\", \"write_timeout \
            \", \"readback_error\", ] { let listener = tokio::net::TcpListener \
            ::bind(\"127.0..." ]

let all_scenarios =
  [ oversized_wait_preserves_every_target_and_marks_shortened_answers ();
    oversized_list_preserves_entries_and_pagination ();
    test_server ();
    cancelling_discovery_releases_new_and_unclaimed_resumed_threads ();
    background_thread ();
    cancelled_registration_waits_for_the_ui_before_releasing_ownership ();
    stalled_background_discovery_does_not_block_validation ();
    stalled_resume_config_leaves_automatic_daybreak_with_the_host ();
    failed_background_validation_releases_only_the_requested_subscription ();
    turn_summary ();
    response_json ();
    read_thread_returns_the_newest_twenty_items_in_order ();
    oversized_read_preserves_answer_in_next_model_request ();
    delegated_prompts_match_desktop_xml_contract ();
    activity_metadata_is_retained_without_including_outputs ();
    reading_another_chats_remote_history_does_not_export_its_selectors ();
    file_backed_image_generation_is_retained_as_a_reference ();
    task_management_tools_use_existing_app_server_operations ();
    wait_threads_preserves_snapshots_and_rejects_self_wait ();
    task_creation_and_followup_start_background_turns ();
    non_openai_background_turn_skips_discovery ();
    first_screen_stage_ignores_notices_and_hides_instead_of_shrinking ();
    first_screen_single_click_replays_the_visible_blossom ();
    loop_closes_and_light_themes_preserve_coverage ();
    background_only_keeps_logo_visible_and_composer_shaded ();
    faded_presentation_settles_without_redraws_then_resumes ();
    skipped_frames_preserve_spin_until_visible_time_resumes ();
    hidden_and_clipped_frames_preserve_spin_budget_without_restarting ();
    onboarding_keeps_full_color_after_budget_and_pause ();
    test_escape_command ();
    test_strip_bash_lc_and_escape ();
    split_command_string_round_trips_shell_wrappers ();
    split_command_string_preserves_non_roundtrippable_windows_commands ();
    experimental_features_rpc_paginates_thread_config_and_bounds_bad_servers ();
    experimental_feature_writes_use_server_defaults_and_refresh_configured_values () ]

(* ---- executable semantic pins ---- *)
(* Dynamic-tool responses stay valid JSON under the
   8,000-byte budget with every entry and its cursor
   fields preserved; exec-command quoting/stripping and
   splitting follow shlex + extract_shell_command; the
   empty-state sequence progress is smootherstep. *)
let dynamic_tools_empty_state_exec_pin =
  let module A = Codex_app_info_backend_cli in
  let contains hay needle =
    let rec go i =
      i + String.length needle <= String.length hay
      && (String.sub hay i (String.length needle) = needle
         || go (i + 1))
    in
    go 0
  in
  let threads =
    let entry i =
      Printf.sprintf
        "{\"id\":\"t%d\",\"kind\":\"task\",\"title\":\"%s\",\"summary\":\"%s\",\"status\":\"idle\",\"junk\":\"%s\"}"
        i (String.make 80 'x') (String.make 80 'y')
        (String.make 80 'z')
    in
    "{\"threads\":["
    ^ String.concat "," (List.init 60 entry)
    ^ "],\"cursor\":\"next-page\"}"
  in
  A.truncate_dynamic_response "{\"ok\":true}" = Ok "{\"ok\":true}"
  && (match A.truncate_dynamic_response threads with
      | Ok text ->
          String.length text <= A.dynamic_response_max_bytes
          && contains text "\"truncated\":true"
          && contains text "\"id\":\"t59\""
          && contains text "\"cursor\":\"next-page\""
          && not (contains text "junk")
      | Error _ -> false)
  && (match
        A.truncate_dynamic_response
          ("{\"threads\":[{\"id\":\""
          ^ String.make 9000 'i'
          ^ "\",\"status\":\"idle\"}]}")
      with
      | Error message ->
          message = "Task response metadata exceeds the output budget"
      | Ok _ -> false)
  && A.escape_command [ "foo"; "bar baz"; "weird&stuff" ]
     = "foo 'bar baz' 'weird&stuff'"
  && A.shell_quote "" = "''"
  && A.shell_quote "a*b" = "'a*b'"
  && A.strip_bash_lc [ "bash"; "-lc"; "echo hello" ] = "echo hello"
  && A.strip_bash_lc [ "/bin/bash"; "-c"; "echo hello" ]
     = "echo hello"
  && A.strip_bash_lc [ "bash"; "-lc"; "echo hello"; "extra" ]
     = "bash -lc 'echo hello' extra"
  && A.strip_bash_lc
       [ "pwsh"; "-NoProfile"; "-Command"; "Get-ChildItem" ]
     = "Get-ChildItem"
  && A.strip_bash_lc [ "pwsh"; "-BadFlag"; "-Command"; "x" ]
     = "pwsh -BadFlag -Command x"
  && A.split_command_string
       (A.escape_command [ "/bin/zsh"; "-lc"; "python3 -c 'print(1)'" ])
     = [ "/bin/zsh"; "-lc"; "python3 -c 'print(1)'" ]
  && A.split_command_string
       "C:\\Program Files\\Git\\bin\\bash.exe -lc \"echo hi\""
     = [ "C:\\Program Files\\Git\\bin\\bash.exe -lc \"echo hi\"" ]
  && Codex_blossom_geometry.sequence_progress 0.0 0.4 = 0.0
  && Codex_blossom_geometry.sequence_progress 0.2 0.4 = 0.5
  && Codex_blossom_geometry.sequence_progress 9.0 0.4 = 1.0
  && Codex_blossom_geometry.is_startup_cell
       Codex_blossom_geometry.Session_header
  && not
       (Codex_blossom_geometry.is_startup_cell
          (Codex_blossom_geometry.Warning
             { server_version_notice = false }))
  && A.experimental_repeated_cursor
     = "Experimental feature pagination repeated a cursor"
