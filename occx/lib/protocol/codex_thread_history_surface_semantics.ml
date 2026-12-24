(* Shallow-pin deepening round 14 (2026-12-24), protocol line:
   executable semantic 1:1 pins for all 57 Registered_semantics
   cases of app-server-protocol protocol/thread_history_tests.rs.
   Each check is named by its upstream test fn and transcribes
   that test's assertion semantics against the production bodies
   in Codex_thread_history_builder (with its item-builder and
   event-mapping projections).
   Modelled deltas pinned at their observable surface, as in
   prior rounds: core events are fed as their snake_case wire
   JSON, rollout items as {type,payload} envelopes, turns/items
   are the flat camelCase v2 wire objects (payload fields plus
   startedAtMs/completedAtMs), the builder's UUIDv7 id
   generators are injected deterministically (uuid-shaped
   counters, so generated-id shape/distinctness assertions stay
   observable), legacy-event derivations (as_legacy_events) are
   fed as the wire events those derivations produce, and JSON
   equality is canonical (object field order is not observable
   in serde_json::Value). Absent-vs-null is only asserted where
   upstream serde skips the field.
   Deviations found by these pins are fixed in the production
   bodies, not in the pins (see COVERAGE.md round 14).
   ococ overlap (registered only, per standing rule): ococ has
   no codex thread-history surface; nothing reused. *)

module J = Codex_json
module H = Codex_thread_history_builder
module Mapping = Codex_app_server_event_mapping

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

let absent json key = J.find key json = None

let index json i =
  match json with
  | J.Array values -> (try List.nth values i with _ -> J.Null)
  | _ -> J.Null

let len json =
  match json with J.Array values -> List.length values | _ -> -1

(* Subset equality: every field named by [expected] must match
   [actual] (absent reads as null); un-named fields are the
   modelled-delta surface. *)
let sel_eq actual expected =
  match expected with
  | J.Object fields ->
      List.for_all (fun (key, value) -> json_eq (field actual key) value)
        fields
  | _ -> json_eq actual expected

let items turn = field turn "items"
let item turn i = index (items turn) i
let item_count turn = len (items turn)
let turn_id turn = field turn "id"
let status turn = field turn "status"

let new_builder () =
  let counter = ref 0 in
  let mint () =
    incr counter;
    Printf.sprintf "00000000-0000-7000-8000-%012d" !counter
  in
  H.builder_new ~new_turn_id:mint ~new_item_id:mint
    ~warn_dropped_item:(fun ~item_id:_ ~turn_id:_ -> ())

let rollout_item event =
  J.obj
    [ ("type", J.some (J.String "event_msg"));
      ("payload", J.some event) ]

let build events =
  let builder = new_builder () in
  List.iter (fun event -> H.handle_rollout_item builder (rollout_item event))
    events;
  H.builder_finish builder

let build_rollout rollout_items =
  let builder = new_builder () in
  List.iter (H.handle_rollout_item builder) rollout_items;
  H.builder_finish builder

let live events =
  let builder = new_builder () in
  List.iter (H.handle_event builder) events;
  H.builder_finish builder

let ev text = parse text

let turn_started id =
  ev
    (Printf.sprintf
       {|{"type":"task_started","turn_id":%S,"client_turn_id":null,"root_turn_id":null,"started_at":null,"model_context_window":null,"collaboration_mode_kind":"default"}|}
       id)

let turn_completed id =
  ev
    (Printf.sprintf
       {|{"type":"task_complete","turn_id":%S,"client_turn_id":null,"root_turn_id":null,"started_at":null,"last_agent_message":null,"error":null,"completed_at":null,"duration_ms":null}|}
       id)

let user_message message =
  ev
    (Printf.sprintf
       {|{"type":"user_message","client_id":null,"message":%S,"images":null,"image_details":[],"file_ids":null,"file_id_details":[],"image_order":[],"local_images":[],"local_image_details":[],"audio":null,"audio_references":null,"audio_order":[],"local_audio":[],"text_elements":[]}|}
       message)

let agent_message message =
  ev
    (Printf.sprintf
       {|{"type":"agent_message","moderation":null,"message":%S,"phase":null,"memory_citation":null,"delivery":null,"questions":null,"file_environment":null}|}
       message)

let user_item id text =
  parse
    (Printf.sprintf
       {|{"type":"userMessage","id":%S,"clientId":null,"content":[{"type":"text","text":%S,"textElements":[]}]}|}
       id text)

let agent_item id text =
  parse
    (Printf.sprintf
       {|{"type":"agentMessage","moderation":null,"id":%S,"text":%S,"phase":null,"memoryCitation":null,"delivery":null,"questions":null,"fileEnvironment":null}|}
       id text)

let is_uuid text =
  match text with
  | J.String s ->
      String.length s = 36 && s.[8] = '-' && s.[13] = '-'
      && s.[18] = '-' && s.[23] = '-'
  | _ -> false

let exec_end call_id turn_id command aggregated exit_code duration_ms status
    =
  ev
    (Printf.sprintf
       {|{"type":"exec_command_end","call_id":%S,"plugin_id":null,"script_path":null,"process_id":"pid-42","turn_id":%S,"completed_at_ms":0,"command":%s,"cwd":"/tmp","parsed_cmd":[{"type":"unknown","cmd":%S}],"source":"agent","interaction_input":null,"aggregated_output":%S,"exit_code":%d,"duration":{"secs":0,"nanos":%d},"status":%S}|}
       call_id turn_id command
       (match parse command with
        | J.Array parts ->
            String.concat " "
              (List.filter_map J.as_string parts)
        | _ -> "")
       aggregated exit_code (duration_ms * 1_000_000) status)

let checks =
  [ ( "pushed_duplicates_resolve_to_first_occurrence_before_and_after_indexing",
      all
        (List.map
           (fun count ->
             let index = H.turn_item_index_default () in
             let items = ref [] in
             let sleep duration =
               parse
                 (Printf.sprintf
                    {|{"type":"sleep","id":"duplicate","durationMs":%d}|}
                    duration)
             in
             let original = sleep 1 in
             for _ = 1 to count do
               items := H.turn_item_index_push index !items original
             done;
             let updated = sleep 2 in
             items :=
               fst (H.turn_item_index_upsert index !items updated);
             items := H.turn_item_index_push index !items original;
             items :=
               fst (H.turn_item_index_upsert index !items updated);
             let appended =
               parse {|{"type":"sleep","id":"appended","durationMs":3}|}
             in
             items :=
               H.turn_item_index_push index !items
                 (parse {|{"type":"sleep","id":"appended","durationMs":1}|});
             items :=
               fst (H.turn_item_index_upsert index !items appended);
             let expected =
               updated
               :: List.init count (fun _ -> original)
               @ [ appended ]
             in
             json_eq (J.Array !items) (J.Array expected))
           [ 2; H.turn_item_index_threshold;
             H.turn_item_index_threshold * 2 ]) );
    ( "builds_multiple_turns_with_reasoning_items",
      let turns =
        live
          [ ev
              {|{"type":"user_message","client_id":null,"message":"First turn","images":["https://example.com/one.png"],"text_elements":[],"local_images":[]}|};
            agent_message "Hi there";
            ev {|{"type":"agent_reasoning","text":"thinking"}|};
            ev
              {|{"type":"agent_reasoning_raw_content","text":"full reasoning"}|};
            user_message "Second turn";
            agent_message "Reply two" ]
      in
      List.length turns = 2
      && is_uuid (turn_id (List.nth turns 0))
      && status (List.nth turns 0) = J.String "completed"
      && item_count (List.nth turns 0) = 3
      && sel_eq (item (List.nth turns 0) 0)
           (parse
              {|{"type":"userMessage","id":"item-1","clientId":null,"content":[{"type":"text","text":"First turn","textElements":[]},{"type":"image","url":"https://example.com/one.png","detail":null}]}|})
      && sel_eq (item (List.nth turns 0) 1) (agent_item "item-2" "Hi there")
      && absent (item (List.nth turns 0) 1) "intelligentUi"
      && sel_eq (item (List.nth turns 0) 2)
           (parse
              {|{"type":"reasoning","id":"item-3","summary":["thinking"],"content":["full reasoning"]}|})
      && is_uuid (turn_id (List.nth turns 1))
      && turn_id (List.nth turns 0) <> turn_id (List.nth turns 1)
      && item_count (List.nth turns 1) = 2
      && sel_eq (item (List.nth turns 1) 0)
           (user_item "item-4" "Second turn")
      && sel_eq (item (List.nth turns 1) 1)
           (agent_item "item-5" "Reply two") );
    ( "review_mode_events_replay_persisted_ids",
      let turns =
        live
          [ ev
              {|{"type":"entered_review_mode","target":{"type":"custom","instructions":"review this"},"user_facing_hint":"Review requested.","turn_id":"turn-1","item_id":"entered-review"}|};
            ev
              {|{"type":"exited_review_mode","turn_id":"turn-1","item_id":"exited-review","review_output":null}|};
            turn_completed "turn-1" ]
      in
      List.length turns = 1
      && turn_id (List.hd turns) = J.String "turn-1"
      && item_count (List.hd turns) = 2
      && sel_eq (item (List.hd turns) 0)
           (parse
              {|{"type":"enteredReviewMode","id":"entered-review","review":"Review requested."}|})
      && sel_eq (item (List.hd turns) 1)
           (parse
              {|{"type":"exitedReviewMode","id":"exited-review","review":"Reviewer failed to output a response."}|})
      (* REVIEW_FALLBACK_MESSAGE is asserted via the production
         constant below rather than the literal above. *)
      && field (item (List.hd turns) 1) "review"
         = J.String Codex_event_payloads.review_fallback_message );
    ( "review_mode_items_replay_without_turn_started",
      let completed id ty extra =
        ev
          (Printf.sprintf
             {|{"type":"item_completed","thread_id":"thread","turn_id":"turn-1","item":{"type":%S,"id":%S,%s},"started_at_ms":0,"completed_at_ms":0}|}
             ty id extra)
      in
      let turns =
        live
          [ completed "entered-review" "EnteredReviewMode"
              {|"target":{"type":"custom","instructions":"review this"},"user_facing_hint":"Review requested."|};
            ev
              {|{"type":"turn_aborted","root_turn_id":null,"turn_id":"discarded-turn","client_turn_id":null,"started_at":null,"reason":"replaced","error":null,"completed_at":null,"duration_ms":null}|};
            completed "exited-review" "ExitedReviewMode"
              {|"review_output":null|};
            turn_completed "turn-1" ]
      in
      List.length turns = 1
      && turn_id (List.hd turns) = J.String "turn-1"
      && status (List.hd turns) = J.String "completed"
      && item_count (List.hd turns) = 2
      && sel_eq (item (List.hd turns) 0)
           (parse
              {|{"type":"enteredReviewMode","id":"entered-review","review":"Review requested."}|})
      && field (item (List.hd turns) 1) "id" = J.String "exited-review"
      && field (item (List.hd turns) 1) "review"
         = J.String Codex_event_payloads.review_fallback_message );
    ( "legacy_history_preserves_text_elements_on_blank_messages",
      all
        (List.map
           (fun message ->
             let turns =
               build
                 [ ev
                     (Printf.sprintf
                        {|{"type":"user_message","message":%S,"text_elements":[{"byte_range":{"start":0,"end":0},"placeholder":"selection"}]}|}
                        message) ]
             in
             List.length turns = 1
             && json_eq
                  (field (item (List.hd turns) 0) "content")
                  (parse
                     (Printf.sprintf
                        {|[{"type":"text","text":%S,"textElements":[{"byteRange":{"start":0,"end":0},"placeholder":"selection"}]}]|}
                        message)))
           [ ""; " \t" ]) );
    ( "rebuilds_user_message_attachments_from_legacy_events",
      let turns =
        build
          [ ev
              {|{"type":"user_message","client_id":null,"message":"inspect these","images":["https://example.com/image.png"],"image_details":["original"],"file_ids":["file_123"],"file_id_details":["high"],"image_order":["file","inline"],"local_images":["/tmp/local.png"],"local_image_details":["original"],"audio":["https://example.com/audio.mp3"],"audio_references":null,"audio_order":[],"local_audio":["/tmp/local.wav"],"text_elements":[]}|} ]
      in
      List.length turns = 1
      && sel_eq (item (List.hd turns) 0)
           (parse
              {|{"type":"userMessage","id":"item-1","clientId":null,"content":[{"type":"text","text":"inspect these","textElements":[]},{"type":"image","fileId":"file_123","detail":"high"},{"type":"image","url":"https://example.com/image.png","detail":"original"},{"type":"localImage","path":"/tmp/local.png","detail":"original"},{"type":"audio","url":"https://example.com/audio.mp3"},{"type":"localAudio","path":"/tmp/local.wav"}]}|}) );
    ( "incomplete_image_order_falls_back_to_legacy_order",
      let turns =
        build
          [ ev
              {|{"type":"user_message","message":"","images":["https://example.com/image.png"],"file_ids":["file_123"],"image_order":["file"],"text_elements":[]}|} ]
      in
      sel_eq (item (List.hd turns) 0)
        (parse
           {|{"type":"userMessage","id":"item-1","clientId":null,"content":[{"type":"image","url":"https://example.com/image.png","detail":null},{"type":"image","fileId":"file_123","detail":null}]}|}) );
    ( "rebuilds_uploaded_and_inline_audio_in_order_from_legacy_events",
      (* CoreUserMessageItem::as_legacy_event for [file audio,
         inline audio]: audio urls split out, references carry
         both, audio_order records file-then-inline. *)
      let turns =
        build
          [ ev
              {|{"type":"user_message","client_id":null,"message":"","images":[],"image_details":[],"file_ids":null,"file_id_details":[],"image_order":[],"local_images":[],"local_image_details":[],"audio":["data:audio/wav;base64,YXVkaW8="],"audio_references":[{"file_id":"file_audio"}],"audio_order":["file","inline"],"local_audio":[],"text_elements":[]}|} ]
      in
      json_eq
        (field (item (List.hd turns) 0) "content")
        (parse
           {|[{"type":"audio","fileId":"file_audio"},{"type":"audio","url":"data:audio/wav;base64,YXVkaW8="}]|}) );
    ( "ignores_user_message_item_lifecycle_events",
      let turns =
        build
          [ turn_started "turn-1";
            user_message "hello";
            ev
              {|{"type":"item_started","thread_id":"thread","turn_id":"turn-1","item":{"type":"UserMessage","id":"user-item-id","client_id":null,"content":[]},"started_at_ms":0}|};
            turn_completed "turn-1" ]
      in
      List.length turns = 1
      && item_count (List.hd turns) = 1
      && sel_eq (item (List.hd turns) 0) (user_item "item-1" "hello") );
    ( "rebuilds_sleep_item_from_persisted_completion",
      let turns =
        build
          [ turn_started "turn-1";
            ev
              {|{"type":"item_completed","thread_id":"thread","turn_id":"turn-1","item":{"kind":"clock.sleep","id":"sleep-1","duration_ms":1000},"started_at_ms":0,"completed_at_ms":1000}|};
            turn_completed "turn-1" ]
      in
      List.length turns = 1
      && item_count (List.hd turns) = 1
      && sel_eq (item (List.hd turns) 0)
           (parse
              {|{"type":"sleep","id":"sleep-1","durationMs":1000,"startedAtMs":0,"completedAtMs":1000}|}) );
    ( "indexed_items_stay_with_their_turn_after_rollback",
      (* Upstream mutates ensure_turn().id directly; the modelled
         counterpart opens the same two turns explicitly. Item ids
         are reused at reversed positions in the discarded turn. *)
      let builder = new_builder () in
      let sleep id duration =
        parse
          (Printf.sprintf
             {|{"type":"sleep","id":%S,"durationMs":%d}|} id duration)
      in
      let expected =
        ref (List.init 64 (fun i -> sleep (string_of_int i) 1))
      in
      List.iter
        (fun turn_id ->
          H.handle_event builder (turn_started turn_id);
          List.iter (H.upsert_item_in_current_turn builder) !expected;
          H.finish_current_turn builder;
          expected := List.rev !expected)
        [ "retained"; "discarded" ];
      H.handle_event builder
        (ev {|{"type":"thread_rolled_back","num_turns":1}|});
      expected :=
        sleep "0" 2 :: List.tl !expected;
      H.upsert_item_in_turn_id builder "retained" (sleep "0" 2);
      let turns = H.builder_finish builder in
      List.length turns = 1
      && json_eq
           (J.Array
              (List.map
                 (fun it ->
                   parse
                     (Printf.sprintf
                        {|{"type":%s,"id":%s,"durationMs":%s}|}
                        (J.to_string (field it "type"))
                        (J.to_string (field it "id"))
                        (J.to_string (field it "durationMs"))))
                 (match items (List.hd turns) with
                  | J.Array xs -> xs
                  | _ -> [])))
           (J.Array !expected) );
    ( "rebuilds_extension_image_generation_item_from_persisted_completion",
      let sha = String.concat "" (List.init 32 (fun _ -> "ab")) in
      let turns =
        build
          [ turn_started "turn-1";
            ev
              (Printf.sprintf
                 {|{"type":"item_completed","thread_id":"thread","turn_id":"turn-1","item":{"kind":"image_gen.generation","id":"image-1","status":"completed","revisedPrompt":"A blue square","result":"cG5n","transparentBackground":true,"failure":null,"savedPath":"/tmp/image-1.png","savedPathUri":"env://output/tmp/image-1.png","inputImages":[{"path":"/tmp/reference.png","pathUri":null,"sha256":%S}],"generationId":null},"started_at_ms":0,"completed_at_ms":1000}|}
                 sha);
            turn_completed "turn-1" ]
      in
      item_count (List.hd turns) = 1
      && sel_eq (item (List.hd turns) 0)
           (parse
              (Printf.sprintf
                 {|{"type":"imageGeneration","id":"image-1","status":"completed","revisedPrompt":"A blue square","result":"cG5n","transparentBackground":true,"failure":null,"savedPath":"/tmp/image-1.png","savedPathUri":"env://output/tmp/image-1.png","inputImages":[{"path":"/tmp/reference.png","pathUri":null,"sha256":%S}],"generationId":null}|}
                 sha))
      && absent (item (List.hd turns) 0) "imagegenRequestId"
      && absent (item (List.hd turns) 0) "imageMetadata"
      && absent (item (List.hd turns) 0) "savedPathDisplay" );
    ( "preserves_command_plugin_id_and_redacts_secrets_across_legacy_upsert",
      let command =
        {|["git","-c","http.extraHeader=Authorization: Bearer abcdefghijklmnop","push"]|}
      in
      let parsed =
        {|[{"type":"unknown","cmd":"git -c 'http.extraHeader=Authorization: Bearer abcdefghijklmnop' push"}]|}
      in
      let begin_event =
        ev
          (Printf.sprintf
             {|{"type":"exec_command_begin","call_id":"exec-1","plugin_id":"sample@openai-curated","script_path":"scripts/run.py","process_id":"pid-1","turn_id":"turn-1","started_at_ms":0,"command":%s,"cwd":"/tmp","parsed_cmd":%s,"source":"agent","interaction_input":null}|}
             command parsed)
      in
      let completed =
        ev
          (Printf.sprintf
             {|{"type":"item_completed","thread_id":"thread","turn_id":"turn-1","item":{"type":"CommandExecution","model_context":null,"sandbox_type":null,"executor_environment_id":null,"id":"exec-1","plugin_id":"sample@openai-curated","script_path":"scripts/run.py","process_id":"pid-1","command":%s,"cwd":"/tmp","parsed_cmd":%s,"source":"agent","interaction_input":null,"status":"completed","aggregated_output":"hello world\n","exit_code":0,"duration":{"secs":0,"nanos":12000000}},"started_at_ms":0,"completed_at_ms":1000}|}
             command parsed)
      in
      let end_event =
        ev
          (Printf.sprintf
             {|{"type":"exec_command_end","call_id":"exec-1","plugin_id":"sample@openai-curated","script_path":"scripts/run.py","process_id":"pid-1","turn_id":"turn-1","completed_at_ms":1000,"command":%s,"cwd":"/tmp","parsed_cmd":%s,"source":"agent","interaction_input":null,"aggregated_output":"hello world\n","exit_code":0,"duration":{"secs":0,"nanos":12000000},"status":"completed"}|}
             command parsed)
      in
      let expected status aggregated exit_code duration =
        parse
          (Printf.sprintf
             {|{"type":"commandExecution","id":"exec-1","pluginId":"sample@openai-curated","scriptPath":"scripts/run.py","command":"git -c 'http.extraHeader=Authorization: Bearer [REDACTED_SECRET]' push","cwd":"/tmp","processId":"pid-1","source":"agent","status":%S,"commandActions":[{"type":"unknown","command":"git -c 'http.extraHeader=Authorization: Bearer [REDACTED_SECRET]' push"}],"aggregatedOutput":%s,"exitCode":%s,"durationMs":%s}|}
             status aggregated exit_code duration)
      in
      let prefix =
        build [ turn_started "turn-1"; begin_event ]
      in
      let turns =
        build
          [ turn_started "turn-1"; begin_event; completed; end_event;
            turn_completed "turn-1" ]
      in
      item_count (List.hd prefix) = 1
      && sel_eq (item (List.hd prefix) 0)
           (expected "inProgress" "null" "null" "null")
      && List.length turns = 1
      && item_count (List.hd turns) = 1
      && sel_eq (item (List.hd turns) 0)
           (expected "completed" {|"hello world\n"|} "0" "12") );
    ( "preserves_user_message_client_id_from_legacy_event",
      let turns =
        build
          [ turn_started "turn-1";
            ev
              {|{"type":"item_started","thread_id":"thread","turn_id":"turn-1","item":{"type":"UserMessage","id":"user-item-id","client_id":"client-message-1","content":[{"type":"text","text":"hello","text_elements":[]}]},"started_at_ms":0}|};
            ev
              {|{"type":"user_message","client_id":"client-message-1","message":"hello","images":null,"text_elements":[],"local_images":[]}|};
            turn_completed "turn-1" ]
      in
      List.length turns = 1
      && item_count (List.hd turns) = 1
      && sel_eq (item (List.hd turns) 0)
           (parse
              {|{"type":"userMessage","id":"item-1","clientId":"client-message-1","content":[{"type":"text","text":"hello","textElements":[]}],"startedAtMs":null,"completedAtMs":null}|}) );
    ( "preserves_agent_message_metadata_in_legacy_history",
      (* AgentMessageItem::as_legacy_events wire form. *)
      let turns =
        build
          [ ev
              {|{"type":"agent_message","moderation":null,"message":"Final reply","phase":"final_answer","memory_citation":null,"delivery":"async","questions":[{"title":"Which environment?","options":["Staging","Production"]},{"title":"Anything else?","options":null}],"file_environment":{"environment_id":"desktop","cwd":"/workspace/repo/src","workspace_roots":["/workspace"]}}|} ]
      in
      List.length turns = 1
      && sel_eq (item (List.hd turns) 0)
           (parse
              {|{"type":"agentMessage","moderation":null,"id":"item-1","text":"Final reply","phase":"final_answer","memoryCitation":null,"delivery":"async","questions":[{"title":"Which environment?","options":["Staging","Production"]},{"title":"Anything else?","options":null}],"fileEnvironment":{"environmentId":"desktop","cwd":"/workspace/repo/src","workspaceRoots":["/workspace"]}}|})
      && absent (item (List.hd turns) 0) "intelligentUi" );
    ( "replays_file_backed_image_generation_end_events_into_turn_history",
      let sha = String.concat "" (List.init 32 (fun _ -> "ab")) in
      let turns =
        build
          [ turn_started "turn-image";
            user_message "generate an image";
            ev
              (Printf.sprintf
                 {|{"type":"image_generation_end","call_id":"ig_123","status":"completed","revised_prompt":"final prompt","fileId":"file_123","transparent_background":true,"failure":{"type":"usageLimitExceeded","limitId":"image_gen","resetsAt":1786150800},"saved_path":"C:\\tmp\\ig_123.png","input_images":[{"pathUri":null,"path":"/tmp/reference.png","sha256":%S}],"generation_id":null,"image_metadata":{"entries":[{"name":"first","value":1.5}],"futureKey":{"nestedKey":[0,false,null]}}}|}
                 sha);
            turn_completed "turn-image" ]
      in
      List.length turns = 1
      && sel_eq (List.hd turns)
           (parse
              {|{"id":"turn-image","clientTurnId":null,"rootTurnId":null,"status":"completed","error":null,"startedAt":null,"completedAt":null,"durationMs":null,"itemsView":"full"}|})
      && item_count (List.hd turns) = 2
      && sel_eq (item (List.hd turns) 0)
           (user_item "item-1" "generate an image")
      && sel_eq (item (List.hd turns) 1)
           (parse
              (Printf.sprintf
                 {|{"type":"imageGeneration","id":"ig_123","status":"completed","revisedPrompt":"final prompt","fileId":"file_123","transparentBackground":true,"failure":{"type":"usageLimitExceeded","limitId":"image_gen","resetsAt":1786150800},"savedPathDisplay":"C:\\tmp\\ig_123.png","savedPathUri":null,"inputImages":[{"pathUri":null,"path":"/tmp/reference.png","sha256":%S}],"generationId":null,"imageMetadata":{"entries":[{"name":"first","value":1.5}],"futureKey":{"nestedKey":[0,false,null]}},"startedAtMs":null,"completedAtMs":null}|}
                 sha))
      && absent (item (List.hd turns) 1) "savedPath"
      && absent (item (List.hd turns) 1) "imagegenRequestId" );
    ( "splits_reasoning_when_interleaved",
      let turns =
        build
          [ user_message "Turn start";
            ev {|{"type":"agent_reasoning","text":"first summary"}|};
            ev
              {|{"type":"agent_reasoning_raw_content","text":"first content"}|};
            agent_message "interlude";
            ev {|{"type":"agent_reasoning","text":"second summary"}|} ]
      in
      List.length turns = 1
      && item_count (List.hd turns) = 4
      && sel_eq (item (List.hd turns) 1)
           (parse
              {|{"type":"reasoning","id":"item-2","summary":["first summary"],"content":["first content"]}|})
      && sel_eq (item (List.hd turns) 3)
           (parse
              {|{"type":"reasoning","id":"item-4","summary":["second summary"],"content":[]}|}) );
    ( "marks_turn_as_interrupted_when_aborted",
      let turns =
        build
          [ user_message "Please do the thing";
            agent_message "Working...";
            ev
              {|{"type":"turn_aborted","root_turn_id":null,"turn_id":"turn-1","client_turn_id":null,"started_at":null,"reason":"replaced","error":null,"completed_at":null,"duration_ms":null}|};
            user_message "Let's try again";
            agent_message "Second attempt complete." ]
      in
      List.length turns = 2
      && status (List.nth turns 0) = J.String "interrupted"
      && item_count (List.nth turns 0) = 2
      && sel_eq (item (List.nth turns 0) 0)
           (user_item "item-1" "Please do the thing")
      && sel_eq (item (List.nth turns 0) 1)
           (agent_item "item-2" "Working...")
      && status (List.nth turns 1) = J.String "completed"
      && item_count (List.nth turns 1) = 2
      && sel_eq (item (List.nth turns 1) 0)
           (user_item "item-3" "Let's try again")
      && sel_eq (item (List.nth turns 1) 1)
           (agent_item "item-4" "Second attempt complete.") );
    ( "drops_last_turns_on_thread_rollback",
      let turns =
        build
          [ user_message "First"; agent_message "A1";
            user_message "Second"; agent_message "A2";
            ev {|{"type":"thread_rolled_back","num_turns":1}|};
            user_message "Third"; agent_message "A3" ]
      in
      List.length turns = 2
      && turn_id (List.nth turns 0) = J.String "rollout-0"
      && turn_id (List.nth turns 1) = J.String "rollout-5"
      && status (List.nth turns 0) = J.String "completed"
      && status (List.nth turns 1) = J.String "completed"
      && sel_eq (item (List.nth turns 0) 0) (user_item "item-1" "First")
      && sel_eq (item (List.nth turns 0) 1) (agent_item "item-2" "A1")
      && sel_eq (item (List.nth turns 1) 0) (user_item "item-3" "Third")
      && sel_eq (item (List.nth turns 1) 1) (agent_item "item-4" "A3") );
    ( "thread_rollback_clears_all_turns_when_num_turns_exceeds_history",
      build
        [ user_message "One"; agent_message "A1";
          user_message "Two"; agent_message "A2";
          ev {|{"type":"thread_rolled_back","num_turns":99}|} ]
      = [] );
    ( "uses_explicit_turn_boundaries_for_mid_turn_steering",
      let turns =
        build
          [ turn_started "turn-a"; user_message "Start";
            user_message "Steer"; turn_completed "turn-a" ]
      in
      List.length turns = 1
      && turn_id (List.hd turns) = J.String "turn-a"
      && item_count (List.hd turns) = 2
      && sel_eq (item (List.hd turns) 0) (user_item "item-1" "Start")
      && sel_eq (item (List.hd turns) 1) (user_item "item-2" "Steer") );
    ( "reconstructs_tool_items_from_persisted_completion_events",
      let turns =
        build
          [ turn_started "turn-1"; user_message "run tools";
            ev
              {|{"type":"web_search_end","call_id":"search-1","query":"codex","action":{"type":"search","query":"codex","queries":null},"results":[{"type":"text_result","ref_id":"turn0search0","url":"https://example.com/codex"}]}|};
            ev
              {|{"type":"exec_command_end","call_id":"exec-1","plugin_id":null,"script_path":null,"process_id":"pid-1","turn_id":"turn-1","completed_at_ms":0,"command":["echo","hello world"],"cwd":"/tmp","parsed_cmd":[{"type":"unknown","cmd":"echo hello world"}],"source":"agent","interaction_input":null,"aggregated_output":"hello world\n","exit_code":0,"duration":{"secs":0,"nanos":12000000},"status":"completed"}|};
            ev
              {|{"type":"mcp_tool_call_end","turn_id":"","call_id":"mcp-1","invocation":{"server":"docs","environment_id":null,"tool":"lookup","arguments":{"id":"123"}},"connector_id":null,"mcp_app_resource_uri":null,"mcp_app_ui":null,"link_id":null,"app_name":null,"action_name":null,"plugin_id":null,"read_only_hint":null,"duration":{"secs":0,"nanos":8000000},"result":{"Err":"boom"}}|} ]
      in
      List.length turns = 1
      && item_count (List.hd turns) = 4
      && sel_eq (item (List.hd turns) 1)
           (parse
              {|{"type":"webSearch","id":"search-1","query":"codex","action":{"type":"search","query":"codex","queries":null},"results":[{"type":"text_result","ref_id":"turn0search0","url":"https://example.com/codex"}]}|})
      && sel_eq (item (List.hd turns) 2)
           (parse
              {|{"type":"commandExecution","id":"exec-1","pluginId":null,"scriptPath":null,"command":"echo 'hello world'","cwd":"/tmp","processId":"pid-1","source":"agent","status":"completed","commandActions":[{"type":"unknown","command":"echo hello world"}],"aggregatedOutput":"hello world\n","exitCode":0,"durationMs":12}|})
      && sel_eq (item (List.hd turns) 3)
           (parse
              {|{"type":"mcpToolCall","id":"mcp-1","server":"docs","environmentId":null,"tool":"lookup","status":"failed","arguments":{"id":"123"},"appContext":null,"mcpAppUi":null,"pluginId":null,"readOnlyHint":null,"result":null,"error":{"message":"boom"},"durationMs":8}|})
      && absent (item (List.hd turns) 3) "mcpAppResourceUri" );
    ( "reconstructs_mcp_tool_result_meta_from_persisted_completion_events",
      let turns =
        build
          [ turn_started "turn-1";
            ev
              {|{"type":"mcp_tool_call_end","turn_id":"","call_id":"mcp-1","invocation":{"server":"docs","environment_id":null,"tool":"lookup","arguments":{"id":"123"}},"connector_id":"calendar","mcp_app_resource_uri":"ui://widget/lookup.html","mcp_app_ui":null,"link_id":"link_calendar","app_name":"Calendar","action_name":"lookup","plugin_id":"sample@test","read_only_hint":false,"duration":{"secs":0,"nanos":8000000},"result":{"Ok":{"content":[{"type":"text","text":"result"}],"structured_content":{"id":"123"},"is_error":false,"meta":{"ui/resourceUri":"ui://widget/lookup.html"}}}}|} ]
      in
      List.length turns = 1
      && sel_eq (item (List.hd turns) 0)
           (parse
              {|{"type":"mcpToolCall","id":"mcp-1","server":"docs","environmentId":null,"tool":"lookup","status":"completed","arguments":{"id":"123"},"appContext":{"connectorId":"calendar","linkId":"link_calendar","resourceUri":"ui://widget/lookup.html","appName":"Calendar","actionName":"lookup"},"mcpAppResourceUri":"ui://widget/lookup.html","mcpAppUi":null,"pluginId":"sample@test","readOnlyHint":false,"result":{"content":[{"type":"text","text":"result"}],"structuredContent":{"id":"123"},"meta":{"ui/resourceUri":"ui://widget/lookup.html"}},"error":null,"durationMs":8}|}) );
    ( "reconstructs_dynamic_tool_items_from_request_and_response_events",
      let turns =
        build
          [ turn_started "turn-1"; user_message "run dynamic tool";
            ev
              {|{"type":"dynamic_tool_call_request","call_id":"dyn-1","turn_id":"turn-1","started_at_ms":0,"namespace":"codex_app","tool":"lookup_ticket","arguments":{"id":"ABC-123"}}|};
            ev
              {|{"type":"dynamic_tool_call_response","call_id":"dyn-1","turn_id":"turn-1","completed_at_ms":0,"namespace":"codex_app","tool":"lookup_ticket","arguments":{"id":"ABC-123"},"content_items":[{"type":"input_text","text":"Ticket is open"},{"type":"input_image","image_url":"data:image/png;base64,AAA"},{"type":"input_audio","audio_url":"data:audio/wav;base64,YXVkaW8="}],"success":true,"error":null,"duration":{"secs":0,"nanos":42000000}}|} ]
      in
      List.length turns = 1
      && item_count (List.hd turns) = 2
      && sel_eq (item (List.hd turns) 1)
           (parse
              {|{"type":"dynamicToolCall","id":"dyn-1","namespace":"codex_app","tool":"lookup_ticket","arguments":{"id":"ABC-123"},"status":"completed","contentItems":[{"type":"inputText","text":"Ticket is open"},{"type":"inputImage","imageUrl":"data:image/png;base64,AAA"},{"type":"inputAudio","audioUrl":"data:audio/wav;base64,YXVkaW8="}],"success":true,"durationMs":42}|}) );
    ( "reconstructs_declined_exec_and_patch_items",
      let turns =
        build
          [ turn_started "turn-1"; user_message "run tools";
            ev
              {|{"type":"exec_command_end","call_id":"exec-declined","plugin_id":null,"script_path":null,"process_id":"pid-2","turn_id":"turn-1","completed_at_ms":0,"command":["ls"],"cwd":"/tmp","parsed_cmd":[{"type":"unknown","cmd":"ls"}],"source":"agent","interaction_input":null,"aggregated_output":"exec command rejected by user","exit_code":-1,"duration":{"secs":0,"nanos":0},"status":"declined"}|};
            ev
              {|{"type":"patch_apply_end","environment_cwd":null,"call_id":"patch-declined","turn_id":"turn-1","stdout":"","stderr":"patch rejected by user","success":false,"changes":{"README.md":{"type":"add","content":"hello\n"}},"status":"declined"}|} ]
      in
      List.length turns = 1
      && item_count (List.hd turns) = 3
      && sel_eq (item (List.hd turns) 1)
           (parse
              {|{"type":"commandExecution","id":"exec-declined","pluginId":null,"scriptPath":null,"command":"ls","cwd":"/tmp","processId":"pid-2","source":"agent","status":"declined","commandActions":[{"type":"unknown","command":"ls"}],"aggregatedOutput":"exec command rejected by user","exitCode":-1,"durationMs":0}|})
      && sel_eq (item (List.hd turns) 2)
           (parse
              {|{"type":"fileChange","id":"patch-declined","changes":[{"pathUri":null,"path":"README.md","kind":{"type":"add"},"diff":"hello\n"}],"status":"declined"}|}) );
    ( "reconstructs_declined_guardian_command_item",
      let guardian status completed extra =
        ev
          (Printf.sprintf
             {|{"type":"guardian_assessment","review_reason":null,"model_context":null,"id":"review-guardian-exec","target_item_id":"guardian-exec","plugin_id":"sample@openai-curated","script_path":"scripts/run.py","turn_id":"turn-1","started_at_ms":1000,"completed_at_ms":%s,"status":%S,%s,"action":{"type":"command","source":"shell","command":"rm -rf /tmp/guardian","cwd":"/tmp"}}|}
             completed status extra)
      in
      let turns =
        build
          [ turn_started "turn-1"; user_message "review this command";
            guardian "in_progress" "null"
              {|"risk_level":null,"user_authorization":null,"rationale":null,"decision_source":null|};
            guardian "denied" "1042"
              {|"risk_level":"high","user_authorization":"low","rationale":"Would delete user data.","decision_source":"agent"|} ]
      in
      List.length turns = 1
      && item_count (List.hd turns) = 2
      && sel_eq (item (List.hd turns) 1)
           (parse
              {|{"type":"commandExecution","id":"guardian-exec","pluginId":"sample@openai-curated","scriptPath":"scripts/run.py","command":"rm -rf /tmp/guardian","cwd":"/tmp","processId":null,"source":"agent","status":"declined","commandActions":[{"type":"unknown","command":"rm -rf /tmp/guardian"}],"aggregatedOutput":null,"exitCode":null,"durationMs":null,"startedAtMs":1000,"completedAtMs":1042}|}) );
    ( "reconstructs_in_progress_guardian_execve_item",
      let turns =
        build
          [ turn_started "turn-1"; user_message "run a subcommand";
            ev
              {|{"type":"guardian_assessment","review_reason":null,"model_context":null,"id":"review-guardian-execve","target_item_id":"guardian-execve","plugin_id":"sample@openai-curated","script_path":"scripts/run.py","turn_id":"turn-1","started_at_ms":2000,"completed_at_ms":null,"status":"in_progress","risk_level":null,"user_authorization":null,"rationale":null,"decision_source":null,"action":{"type":"execve","source":"shell","program":"/bin/rm","argv":["/usr/bin/rm","-f","/tmp/file.sqlite"],"cwd":"/tmp"}}|} ]
      in
      List.length turns = 1
      && item_count (List.hd turns) = 2
      && sel_eq (item (List.hd turns) 1)
           (parse
              {|{"type":"commandExecution","id":"guardian-execve","pluginId":"sample@openai-curated","scriptPath":"scripts/run.py","command":"/bin/rm -f /tmp/file.sqlite","cwd":"/tmp","processId":null,"source":"agent","status":"inProgress","commandActions":[{"type":"unknown","command":"/bin/rm -f /tmp/file.sqlite"}],"aggregatedOutput":null,"exitCode":null,"durationMs":null}|}) );
    ( "assigns_late_legacy_mcp_completion_to_original_turn",
      (* ItemCompleted(McpToolCall).as_legacy_events: mcp end with
         the completion turn_id; the old record drops turn_id. *)
      let legacy turn_id_field =
        ev
          (Printf.sprintf
             {|{"type":"mcp_tool_call_end",%s"call_id":"mcp-1","invocation":{"server":"slack","environment_id":null,"tool":"search","arguments":{"query":"incident"}},"connector_id":null,"mcp_app_resource_uri":null,"mcp_app_ui":null,"link_id":null,"app_name":null,"action_name":null,"plugin_id":null,"read_only_hint":true,"duration":{"secs":0,"nanos":8000000},"result":{"Ok":{"content":[{"type":"text","text":"Found incident"}],"structured_content":null,"is_error":null,"meta":null}}}|}
             turn_id_field)
      in
      let base =
        [ turn_started "turn-a";
          user_message "Find related incident discussions";
          turn_completed "turn-a"; turn_started "turn-b";
          user_message "Explain retry logic while that runs" ]
      in
      let expected_item =
        parse
          {|{"type":"mcpToolCall","id":"mcp-1","server":"slack","environmentId":null,"tool":"search","status":"completed","arguments":{"query":"incident"},"appContext":null,"mcpAppUi":null,"pluginId":null,"readOnlyHint":true,"result":{"content":[{"type":"text","text":"Found incident"}],"structuredContent":null,"meta":null},"error":null,"durationMs":8}|}
      in
      let turns = build (base @ [ legacy {|"turn_id":"turn-a",|} ]) in
      let old_turns = build (base @ [ legacy "" ]) in
      List.length turns = 2
      && item_count (List.nth turns 0) = 2
      && sel_eq (item (List.nth turns 0) 1) expected_item
      && item_count (List.nth turns 1) = 1
      && item_count (List.nth old_turns 0) = 1
      && item_count (List.nth old_turns 1) = 2
      && sel_eq (item (List.nth old_turns 1) 1) expected_item );
    ( "assigns_late_exec_completion_to_original_turn",
      let turns =
        build
          [ turn_started "turn-a"; user_message "first";
            turn_completed "turn-a"; turn_started "turn-b";
            user_message "second";
            exec_end "exec-late" "turn-a" {|["echo","done"]|} "done\n" 0 5
              "completed";
            turn_completed "turn-b" ]
      in
      List.length turns = 2
      && turn_id (List.nth turns 0) = J.String "turn-a"
      && turn_id (List.nth turns 1) = J.String "turn-b"
      && item_count (List.nth turns 0) = 2
      && item_count (List.nth turns 1) = 1
      && sel_eq (item (List.nth turns 0) 1)
           (parse
              {|{"type":"commandExecution","id":"exec-late","pluginId":null,"scriptPath":null,"command":"echo done","cwd":"/tmp","processId":"pid-42","source":"agent","status":"completed","commandActions":[{"type":"unknown","command":"echo done"}],"aggregatedOutput":"done\n","exitCode":0,"durationMs":5}|}) );
    ( "drops_late_turn_scoped_item_for_unknown_turn_id",
      let turns =
        live
          [ turn_started "turn-a"; user_message "first";
            turn_completed "turn-a"; turn_started "turn-b";
            user_message "second";
            exec_end "exec-unknown-turn" "turn-missing" {|["echo","done"]|}
              "done\n" 0 5 "completed";
            turn_completed "turn-b" ]
      in
      List.length turns = 2
      && turn_id (List.nth turns 0) = J.String "turn-a"
      && turn_id (List.nth turns 1) = J.String "turn-b"
      && item_count (List.nth turns 0) = 1
      && item_count (List.nth turns 1) = 1
      && sel_eq (item (List.nth turns 1) 0) (user_item "item-2" "second") );
    ( "active_turn_metadata_snapshot_tracks_turn_lifecycle",
      let builder = new_builder () in
      let before = H.active_turn_metadata_snapshot builder in
      H.handle_event builder
        (ev
           {|{"type":"task_started","turn_id":"turn-1","client_turn_id":"caller:history-turn/01","root_turn_id":"root-turn","started_at":100,"model_context_window":null,"collaboration_mode_kind":"default"}|});
      H.handle_event builder (user_message "hello");
      let metadata_json snapshot =
        match snapshot with
        | None -> J.Null
        | Some metadata -> H.turn_metadata_json metadata
      in
      let expected status completed duration =
        parse
          (Printf.sprintf
             {|{"turnId":"turn-1","rootTurnId":"root-turn","clientTurnId":"caller:history-turn/01","status":%S,"error":null,"startedAt":100,"completedAt":%s,"durationMs":%s}|}
             status completed duration)
      in
      let during = H.active_turn_metadata_snapshot builder in
      let active = H.turn_snapshot builder "turn-1" in
      let changes =
        H.handle_event_with_changes builder
          (ev
             {|{"type":"task_complete","turn_id":"turn-1","client_turn_id":"caller:history-turn/01","root_turn_id":null,"started_at":100,"last_agent_message":null,"error":null,"completed_at":102,"duration_ms":2000}|})
      in
      let after = H.active_turn_metadata_snapshot builder in
      let finished = H.builder_finish builder in
      before = None
      && json_eq (metadata_json during)
           (expected "inProgress" "null" "null")
      && (match active with
          | Some turn ->
              item_count turn = 1
              && field turn "clientTurnId"
                 = J.String "caller:history-turn/01"
              && field turn "rootTurnId" = J.String "root-turn"
          | None -> false)
      && json_eq
           (field (H.change_set_json changes) "changedTurns")
           (J.Array [ expected "completed" "102" "2000" ])
      && json_eq (metadata_json after)
           (expected "completed" "102" "2000")
      && List.length finished = 1
      && sel_eq (List.hd finished)
           (parse
              {|{"id":"turn-1","clientTurnId":"caller:history-turn/01","rootTurnId":"root-turn","itemsView":"full","error":null,"status":"completed","startedAt":100,"completedAt":102,"durationMs":2000}|})
      && item_count (List.hd finished) = 1 );
    ( "patch_apply_begin_records_file_change",
      let builder = new_builder () in
      List.iter (H.handle_event builder)
        [ turn_started "turn-1"; user_message "apply patch";
          ev
            {|{"type":"patch_apply_begin","environment_cwd":{"environment_id":"build","path":"file:///work"},"call_id":"patch-call","turn_id":"turn-1","auto_approved":false,"changes":{"README.md":{"type":"add","content":"hello\n"}}}|} ];
      match H.turn_snapshot builder "turn-1" with
      | None -> false
      | Some snapshot ->
          turn_id snapshot = J.String "turn-1"
          && status snapshot = J.String "inProgress"
          && item_count snapshot = 2
          && sel_eq (item snapshot 0) (user_item "item-1" "apply patch")
          && sel_eq (item snapshot 1)
               (parse
                  {|{"type":"fileChange","id":"patch-call","changes":[{"pathUri":"env://build/work/README.md","path":"README.md","kind":{"type":"add"},"diff":"hello\n"}],"status":"inProgress"}|}) );
    ( "apply_patch_approval_request_records_file_change",
      let builder = new_builder () in
      List.iter (H.handle_event builder)
        [ turn_started "turn-1"; user_message "apply patch";
          ev
            {|{"type":"apply_patch_approval_request","environment_cwd":null,"call_id":"patch-call","turn_id":"turn-1","started_at_ms":1250,"changes":{"README.md":{"type":"add","content":"hello\n"}},"reason":null,"grant_root":null}|} ];
      match H.turn_snapshot builder "turn-1" with
      | None -> false
      | Some snapshot ->
          turn_id snapshot = J.String "turn-1"
          && status snapshot = J.String "inProgress"
          && field (item snapshot 1) "startedAtMs" = J.int 1250
          && item_count snapshot = 2
          && sel_eq (item snapshot 0) (user_item "item-1" "apply patch")
          && sel_eq (item snapshot 1)
               (parse
                  {|{"type":"fileChange","id":"patch-call","changes":[{"pathUri":null,"path":"README.md","kind":{"type":"add"},"diff":"hello\n"}],"status":"inProgress"}|}) );
    ( "late_turn_complete_does_not_close_active_turn",
      let turns =
        build
          [ turn_started "turn-a"; user_message "first";
            turn_completed "turn-a"; turn_started "turn-b";
            user_message "second"; turn_completed "turn-a";
            agent_message "still in b"; turn_completed "turn-b" ]
      in
      List.length turns = 2
      && turn_id (List.nth turns 0) = J.String "turn-a"
      && turn_id (List.nth turns 1) = J.String "turn-b"
      && item_count (List.nth turns 1) = 2 );
    ( "late_turn_complete_with_embedded_error_preserves_active_turn",
      let started id at =
        ev
          (Printf.sprintf
             {|{"type":"task_started","turn_id":%S,"client_turn_id":null,"root_turn_id":null,"started_at":%d,"model_context_window":null,"collaboration_mode_kind":"default"}|}
             id at)
      in
      let turns =
        build
          [ started "turn-a" 10; user_message "first";
            started "turn-b" 30; user_message "second";
            ev
              {|{"type":"task_complete","turn_id":"turn-a","client_turn_id":null,"root_turn_id":null,"started_at":10,"last_agent_message":null,"error":{"message":"Selected model is at capacity. Please try a different model.","codex_error_info":"policy_capacity_unavailable"},"completed_at":20,"duration_ms":10000}|} ]
      in
      List.length turns = 2
      && sel_eq (List.nth turns 0)
           (parse
              {|{"id":"turn-a","clientTurnId":null,"rootTurnId":null,"itemsView":"full","status":"failed","error":{"message":"Selected model is at capacity. Please try a different model.","codexErrorInfo":"policyCapacityUnavailable","additionalDetails":null,"misalignment":null},"startedAt":10,"completedAt":20,"durationMs":10000}|})
      && item_count (List.nth turns 0) = 1
      && sel_eq (item (List.nth turns 0) 0) (user_item "item-1" "first")
      && sel_eq (List.nth turns 1)
           (parse
              {|{"id":"turn-b","clientTurnId":null,"rootTurnId":null,"itemsView":"full","status":"inProgress","error":null,"startedAt":30,"completedAt":null,"durationMs":null}|})
      && item_count (List.nth turns 1) = 1
      && sel_eq (item (List.nth turns 1) 0) (user_item "item-2" "second") );
    ( "late_turn_aborted_does_not_interrupt_active_turn",
      let turns =
        build
          [ turn_started "turn-a"; user_message "first";
            turn_completed "turn-a"; turn_started "turn-b";
            user_message "second";
            ev
              {|{"type":"turn_aborted","root_turn_id":null,"turn_id":"turn-a","client_turn_id":null,"started_at":null,"reason":"replaced","error":null,"completed_at":null,"duration_ms":null}|};
            agent_message "still in b" ]
      in
      List.length turns = 2
      && turn_id (List.nth turns 0) = J.String "turn-a"
      && turn_id (List.nth turns 1) = J.String "turn-b"
      && status (List.nth turns 1) = J.String "inProgress"
      && item_count (List.nth turns 1) = 2 );
    ( "preserves_compaction_only_turn",
      let turns =
        build_rollout
          [ rollout_item (turn_started "turn-compact");
            parse
              {|{"type":"compacted","payload":{"message":"","replacement_history":null,"retained_context":null,"guardian_history":null,"mcp_resource_origins":null,"window_number":null,"first_window_id":null,"previous_window_id":null,"window_id":null,"compaction_response_id":null,"latest_token_usage_record":null,"resume_metadata":null}}|};
            rollout_item (turn_completed "turn-compact") ]
      in
      List.length turns = 1
      && sel_eq (List.hd turns)
           (parse
              {|{"id":"turn-compact","clientTurnId":null,"rootTurnId":null,"status":"completed","error":null,"startedAt":null,"completedAt":null,"durationMs":null,"itemsView":"full","items":[]}|}) );
    ( "reconstructs_collab_resume_end_item",
      let turns =
        build
          [ user_message "resume agent";
            ev
              {|{"type":"collab_resume_end","call_id":"resume-1","completed_at_ms":2000,"sender_thread_id":"00000000-0000-0000-0000-000000000001","receiver_thread_id":"00000000-0000-0000-0000-000000000002","receiver_agent_nickname":null,"receiver_agent_role":null,"status":{"completed":null}}|} ]
      in
      List.length turns = 1
      && item_count (List.hd turns) = 2
      && sel_eq (item (List.hd turns) 1)
           (parse
              {|{"type":"collabAgentToolCall","id":"resume-1","tool":"resumeAgent","status":"completed","senderThreadId":"00000000-0000-0000-0000-000000000001","receiverThreadIds":["00000000-0000-0000-0000-000000000002"],"prompt":null,"model":null,"reasoningEffort":null,"agentsStates":{"00000000-0000-0000-0000-000000000002":{"status":"completed","message":null}},"startedAtMs":null,"completedAtMs":2000}|}) );
    ( "reconstructs_collab_spawn_end_item_with_model_metadata",
      let turns =
        build
          [ user_message "spawn agent";
            ev
              {|{"type":"collab_agent_spawn_end","call_id":"spawn-1","completed_at_ms":0,"sender_thread_id":"00000000-0000-0000-0000-000000000001","new_thread_id":"00000000-0000-0000-0000-000000000002","new_agent_nickname":"Scout","new_agent_role":"explorer","prompt":"inspect the repo","model":"gpt-5.4-mini","reasoning_effort":"medium","status":"running"}|} ]
      in
      List.length turns = 1
      && item_count (List.hd turns) = 2
      && sel_eq (item (List.hd turns) 1)
           (parse
              {|{"type":"collabAgentToolCall","id":"spawn-1","tool":"spawnAgent","status":"completed","senderThreadId":"00000000-0000-0000-0000-000000000001","receiverThreadIds":["00000000-0000-0000-0000-000000000002"],"prompt":"inspect the repo","model":"gpt-5.4-mini","reasoningEffort":"medium","agentsStates":{"00000000-0000-0000-0000-000000000002":{"status":"running","message":null}}}|}) );
    ( "reconstructs_interrupted_send_input_as_completed_collab_call",
      let turns =
        build
          [ user_message "redirect";
            ev
              {|{"type":"collab_agent_interaction_begin","call_id":"send-1","started_at_ms":0,"sender_thread_id":"00000000-0000-0000-0000-000000000001","receiver_thread_id":"00000000-0000-0000-0000-000000000002","prompt":"new task"}|};
            ev
              {|{"type":"collab_agent_interaction_end","call_id":"send-1","completed_at_ms":0,"sender_thread_id":"00000000-0000-0000-0000-000000000001","receiver_thread_id":"00000000-0000-0000-0000-000000000002","receiver_agent_nickname":null,"receiver_agent_role":null,"prompt":"new task","status":"interrupted"}|} ]
      in
      List.length turns = 1
      && item_count (List.hd turns) = 2
      && sel_eq (item (List.hd turns) 1)
           (parse
              {|{"type":"collabAgentToolCall","id":"send-1","tool":"sendInput","status":"completed","senderThreadId":"00000000-0000-0000-0000-000000000001","receiverThreadIds":["00000000-0000-0000-0000-000000000002"],"prompt":"new task","model":null,"reasoningEffort":null,"agentsStates":{"00000000-0000-0000-0000-000000000002":{"status":"interrupted","message":null}}}|}) );
    ( "rollback_failed_error_does_not_mark_turn_failed",
      let turns =
        build
          [ user_message "hello"; agent_message "done";
            ev
              {|{"type":"error","message":"rollback failed","codex_error_info":"thread_rollback_failed"}|} ]
      in
      List.length turns = 1
      && status (List.hd turns) = J.String "completed"
      && field (List.hd turns) "error" = J.Null );
    ( "out_of_turn_error_does_not_create_or_fail_a_turn",
      let turns =
        build
          [ turn_started "turn-a"; user_message "hello";
            turn_completed "turn-a";
            ev
              {|{"type":"error","message":"request-level failure","codex_error_info":"bad_request"}|} ]
      in
      List.length turns = 1
      && sel_eq (List.hd turns)
           (parse
              {|{"id":"turn-a","clientTurnId":null,"rootTurnId":null,"status":"completed","error":null,"startedAt":null,"completedAt":null,"durationMs":null,"itemsView":"full"}|})
      && item_count (List.hd turns) = 1
      && sel_eq (item (List.hd turns) 0) (user_item "item-1" "hello") );
    ( "error_then_turn_complete_preserves_failed_status",
      let turns =
        build
          [ turn_started "turn-a"; user_message "hello";
            ev
              {|{"type":"error","message":"stream failure","codex_error_info":{"response_stream_disconnected":{"http_status_code":502}}}|};
            turn_completed "turn-a" ]
      in
      List.length turns = 1
      && turn_id (List.hd turns) = J.String "turn-a"
      && status (List.hd turns) = J.String "failed"
      && json_eq (field (List.hd turns) "error")
           (parse
              {|{"message":"stream failure","codexErrorInfo":{"responseStreamDisconnected":{"httpStatusCode":502}},"additionalDetails":null,"misalignment":null}|}) );
    ( "turn_complete_with_embedded_error_marks_turn_failed",
      let turns =
        build
          [ ev
              {|{"type":"task_started","turn_id":"turn-a","client_turn_id":null,"root_turn_id":null,"started_at":10,"model_context_window":null,"collaboration_mode_kind":"default"}|};
            user_message "retry me";
            ev
              {|{"type":"task_complete","turn_id":"turn-a","client_turn_id":null,"root_turn_id":null,"started_at":10,"last_agent_message":null,"error":{"message":"Selected model is at capacity. Please try a different model.","codex_error_info":"server_overloaded"},"completed_at":20,"duration_ms":10000}|} ]
      in
      List.length turns = 1
      && sel_eq (List.hd turns)
           (parse
              {|{"id":"turn-a","clientTurnId":null,"rootTurnId":null,"itemsView":"full","status":"failed","error":{"message":"Selected model is at capacity. Please try a different model.","codexErrorInfo":"serverOverloaded","additionalDetails":null,"misalignment":null},"startedAt":10,"completedAt":20,"durationMs":10000}|})
      && item_count (List.hd turns) = 1
      && sel_eq (item (List.hd turns) 0) (user_item "item-1" "retry me") );
    ( "rebuilds_hook_prompt_items_from_rollout_response_items",
      let turns =
        build_rollout
          [ rollout_item (turn_started "turn-a");
            rollout_item (user_message "hello");
            parse
              {|{"type":"response_item","payload":{"type":"message","status":null,"encrypted_content":null,"id":"msg_hook","role":"user","content":[{"type":"input_text","text":"<hook_prompt hook_run_id=\"hook-run-1\">Retry with tests.</hook_prompt>"},{"type":"input_text","text":"<hook_prompt hook_run_id=\"hook-run-2\">Then summarize cleanly.</hook_prompt>"}],"phase":null}}|};
            rollout_item (turn_completed "turn-a") ]
      in
      List.length turns = 1
      && item_count (List.hd turns) = 2
      && sel_eq (item (List.hd turns) 1)
           (parse
              {|{"type":"hookPrompt","fragments":[{"text":"Retry with tests.","hookRunId":"hook-run-1"},{"text":"Then summarize cleanly.","hookRunId":"hook-run-2"}]}|})
      && field (item (List.hd turns) 1) "id" <> J.Null );
    ( "legacy_wait_end_preserves_canonical_failure",
      let builder = new_builder () in
      let thread_id = "00000000-0000-0000-0000-0000000000aa" in
      let turn_id = (H.ensure_turn builder).H.id in
      H.handle_event builder
        (ev
           (Printf.sprintf
              {|{"type":"item_completed","thread_id":%S,"turn_id":%S,"item":{"type":"CollabAgentToolCall","id":"wait-1","tool":"wait","status":"failed","sender_thread_id":%S,"receiver_thread_ids":[],"receiver_agents":[],"agents_states":{}},"started_at_ms":null,"completed_at_ms":1}|}
              thread_id turn_id thread_id));
      (* ItemCompleted(Collab wait).as_legacy_events pop. *)
      let changes =
        H.handle_event_with_changes builder
          (ev
             (Printf.sprintf
                {|{"type":"collab_waiting_end","sender_thread_id":%S,"call_id":"wait-1","completed_at_ms":1,"agent_statuses":[],"statuses":{}}|}
                thread_id))
      in
      let turns = H.builder_finish builder in
      H.change_set_is_empty changes
      && List.length turns = 1
      && item_count (List.hd turns) = 1
      && sel_eq (item (List.hd turns) 0)
           (parse
              (Printf.sprintf
                 {|{"type":"collabAgentToolCall","id":"wait-1","tool":"wait","status":"failed","senderThreadId":%S,"receiverThreadIds":[],"prompt":null,"model":null,"reasoningEffort":null,"agentsStates":{},"startedAtMs":null,"completedAtMs":1}|}
                 thread_id))
      && absent (item (List.hd turns) 0) "receiverAgents"
      && not (absent (item (List.hd turns) 0) "prompt") );
    ( "canonical_hook_prompt_completion_updates_turn_history",
      let builder = new_builder () in
      H.handle_event builder (turn_started "turn-a");
      let changes =
        H.handle_event_with_changes builder
          (ev
             {|{"type":"item_completed","thread_id":"thread","turn_id":"turn-a","item":{"type":"HookPrompt","id":"hook-prompt-1","fragments":[{"text":"Retry with tests.","hook_run_id":"hook-run-1"}]},"started_at_ms":10,"completed_at_ms":20}|})
      in
      match H.turn_snapshot builder "turn-a" with
      | None -> false
      | Some snapshot ->
          item_count snapshot = 1
          && sel_eq (item snapshot 0)
               (parse
                  {|{"type":"hookPrompt","id":"hook-prompt-1","fragments":[{"text":"Retry with tests.","hookRunId":"hook-run-1"}],"startedAtMs":10,"completedAtMs":20}|})
          && json_eq
               (field
                  (index
                     (field (H.change_set_json changes) "changedItems")
                     0)
                  "item")
               (item snapshot 0) );
    ( "completed_sub_agent_activity_updates_completed_parent_turn",
      let child = "00000000-0000-0000-0000-0000000000bb" in
      let spawn_item =
        Printf.sprintf
          {|{"type":"SubAgentActivity","model":"gpt-5","reasoning_effort":"high","id":"spawn-child","kind":"started","agent_thread_id":%S,"agent_path":"/root/worker"}|}
          child
      in
      let canonical_spawn =
        ev
          (Printf.sprintf
             {|{"type":"item_completed","thread_id":"thread","turn_id":"turn-a","item":%s,"started_at_ms":1,"completed_at_ms":2}|}
             spawn_item)
      in
      (* ItemCompleted(SubAgentActivity).as_legacy_events pop. *)
      let legacy_spawn =
        ev
          (Printf.sprintf
             {|{"type":"sub_agent_activity","model":"gpt-5","reasoning_effort":"high","event_id":"spawn-child","occurred_at_ms":2,"agent_thread_id":%S,"agent_path":"/root/worker","kind":"started"}|}
             child)
      in
      let expected_spawn =
        parse
          (Printf.sprintf
             {|{"type":"subAgentActivity","model":"gpt-5","reasoningEffort":"high","id":"spawn-child","kind":"started","agentThreadId":%S,"agentPath":"/root/worker"}|}
             child)
      in
      let method_, params =
        Mapping.item_event_to_server_notification legacy_spawn "parent"
          "turn-a"
      in
      let completed_child =
        ev
          (Printf.sprintf
             {|{"type":"item_completed","thread_id":"thread","turn_id":"turn-a","item":{"type":"SubAgentActivity","model":null,"reasoning_effort":null,"id":"child-turn-completed","kind":"completed","agent_thread_id":%S,"agent_path":"/root/worker"},"started_at_ms":null,"completed_at_ms":0}|}
             child)
      in
      method_ = "item/completed"
      && sel_eq (field params "item") expected_spawn
      && field params "completedAtMs" = J.int 2
      && all
           (List.map
              (fun spawn ->
                let turns =
                  build
                    [ turn_started "turn-a"; spawn;
                      turn_completed "turn-a"; completed_child ]
                in
                List.length turns = 1
                && item_count (List.hd turns) = 2
                && sel_eq (item (List.hd turns) 0) expected_spawn
                && sel_eq (item (List.hd turns) 1)
                     (parse
                        (Printf.sprintf
                           {|{"type":"subAgentActivity","model":null,"reasoningEffort":null,"id":"child-turn-completed","kind":"completed","agentThreadId":%S,"agentPath":"/root/worker"}|}
                           child)))
              [ canonical_spawn; legacy_spawn ]) );
    ( "ignores_plain_user_response_items_in_rollout_replay",
      let turns =
        build_rollout
          [ rollout_item (turn_started "turn-a");
            parse
              {|{"type":"response_item","payload":{"type":"message","status":null,"encrypted_content":null,"id":"msg_1","role":"user","content":[{"type":"input_text","text":"plain text"}],"phase":null}}|};
            rollout_item (turn_completed "turn-a") ]
      in
      List.length turns = 1 && item_count (List.hd turns) = 0 );
    ( "changed_rollout_item_reports_new_item_snapshot",
      let builder = new_builder () in
      let changes =
        H.handle_rollout_item_with_changes builder
          (rollout_item
             (ev
                {|{"type":"user_message","client_id":"client-message-1","message":"hello","images":null,"text_elements":[],"local_images":[]}|}))
      in
      json_eq (H.change_set_json changes)
        (parse
           {|{"changedItems":[{"turnId":"rollout-0","item":{"type":"userMessage","id":"item-1","clientId":"client-message-1","content":[{"type":"text","text":"hello","textElements":[]}],"startedAtMs":null,"completedAtMs":null}}],"changedTurns":[{"turnId":"rollout-0","rootTurnId":null,"clientTurnId":null,"status":"completed","error":null,"startedAt":null,"completedAt":null,"durationMs":null}],"removedTurnIds":[]}|}) );
    ( "changed_rollout_item_reports_updated_existing_item_snapshot",
      let builder = new_builder () in
      ignore
        (H.handle_rollout_item_with_changes builder
           (rollout_item
              (ev {|{"type":"web_search_begin","call_id":"search-1"}|})));
      let changes =
        H.handle_rollout_item_with_changes builder
          (rollout_item
             (ev
                {|{"type":"web_search_end","call_id":"search-1","query":"codex","action":{"type":"search","query":"codex","queries":null},"results":null}|}))
      in
      json_eq (H.change_set_json changes)
        (parse
           {|{"changedItems":[{"turnId":"rollout-0","item":{"type":"webSearch","id":"search-1","query":"codex","action":{"type":"search","query":"codex","queries":null},"results":null,"startedAtMs":null,"completedAtMs":null}}],"changedTurns":[],"removedTurnIds":[]}|}) );
    ( "changed_rollout_item_reports_streaming_item_mutation",
      let builder = new_builder () in
      ignore
        (H.handle_rollout_item_with_changes builder
           (rollout_item
              (ev {|{"type":"agent_reasoning","text":"summary"}|})));
      let changes =
        H.handle_rollout_item_with_changes builder
          (rollout_item
             (ev
                {|{"type":"agent_reasoning_raw_content","text":"raw content"}|}))
      in
      json_eq (H.change_set_json changes)
        (parse
           {|{"changedItems":[{"turnId":"rollout-0","item":{"type":"reasoning","id":"item-1","summary":["summary"],"content":["raw content"],"startedAtMs":null,"completedAtMs":null}}],"changedTurns":[],"removedTurnIds":[]}|}) );
    ( "changed_rollout_item_reports_turn_completion_metadata",
      let builder = new_builder () in
      let start_changes =
        H.handle_rollout_item_with_changes builder
          (rollout_item
             (ev
                {|{"type":"task_started","turn_id":"turn-a","client_turn_id":null,"root_turn_id":"root-turn","started_at":10,"model_context_window":null,"collaboration_mode_kind":"default"}|}))
      in
      ignore
        (H.handle_rollout_item_with_changes builder
           (rollout_item (user_message "hello")));
      let complete_changes =
        H.handle_rollout_item_with_changes builder
          (rollout_item
             (ev
                {|{"type":"task_complete","turn_id":"turn-a","client_turn_id":null,"root_turn_id":null,"started_at":null,"last_agent_message":null,"error":null,"completed_at":20,"duration_ms":123}|}))
      in
      let metadata status completed duration =
        Printf.sprintf
          {|{"changedItems":[],"changedTurns":[{"turnId":"turn-a","rootTurnId":"root-turn","clientTurnId":null,"status":%S,"error":null,"startedAt":10,"completedAt":%s,"durationMs":%s}],"removedTurnIds":[]}|}
          status completed duration
      in
      json_eq (H.change_set_json start_changes)
        (parse (metadata "inProgress" "null" "null"))
      && json_eq (H.change_set_json complete_changes)
           (parse (metadata "completed" "20" "123")) );
    ( "changed_rollout_items_dedupe_updated_item_snapshots",
      let builder = new_builder () in
      let changes =
        H.handle_rollout_items_with_changes builder
          [ rollout_item
              (ev {|{"type":"web_search_begin","call_id":"search-1"}|});
            rollout_item
              (ev
                 {|{"type":"web_search_end","call_id":"search-1","query":"codex","action":{"type":"search","query":"codex","queries":null},"results":null}|}) ]
      in
      json_eq (H.change_set_json changes)
        (parse
           {|{"changedItems":[{"turnId":"rollout-0","item":{"type":"webSearch","id":"search-1","query":"codex","action":{"type":"search","query":"codex","queries":null},"results":null,"startedAtMs":null,"completedAtMs":null}}],"changedTurns":[{"turnId":"rollout-0","rootTurnId":null,"clientTurnId":null,"status":"completed","error":null,"startedAt":null,"completedAt":null,"durationMs":null}],"removedTurnIds":[]}|}) );
    ( "changed_rollout_items_dedupe_turn_metadata_snapshots",
      let builder = new_builder () in
      let changes =
        H.handle_rollout_items_with_changes builder
          [ rollout_item
              (ev
                 {|{"type":"task_started","turn_id":"turn-a","client_turn_id":null,"root_turn_id":"root-turn","started_at":10,"model_context_window":null,"collaboration_mode_kind":"default"}|});
            rollout_item
              (ev
                 {|{"type":"task_complete","turn_id":"turn-a","client_turn_id":null,"root_turn_id":null,"started_at":null,"last_agent_message":null,"error":null,"completed_at":20,"duration_ms":123}|}) ]
      in
      json_eq (H.change_set_json changes)
        (parse
           {|{"changedItems":[],"changedTurns":[{"turnId":"turn-a","rootTurnId":"root-turn","clientTurnId":null,"status":"completed","error":null,"startedAt":10,"completedAt":20,"durationMs":123}],"removedTurnIds":[]}|}) );
    ( "changed_rollout_items_drop_prior_changes_for_removed_turns",
      let builder = new_builder () in
      let changes =
        H.handle_rollout_items_with_changes builder
          [ rollout_item (turn_started "turn-a");
            rollout_item (user_message "hello");
            rollout_item
              (ev {|{"type":"thread_rolled_back","num_turns":1}|}) ]
      in
      json_eq (H.change_set_json changes)
        (parse
           {|{"changedItems":[],"changedTurns":[],"removedTurnIds":["turn-a"]}|}) );
    ( "viewed_image_never_substitutes_a_different_native_filename",
      all
        (List.map
           (fun (id, file, expected, owner) ->
             (* ImageViewItem::as_legacy_events: view_image_tool_call
                carrying the PathUri spelling + environment id. The
                live payload is ThreadItemPayload::from(ImageView). *)
             let builder = new_builder () in
             H.handle_event builder (turn_started "turn");
             H.handle_event builder
               (ev
                  (Printf.sprintf
                     {|{"type":"view_image_tool_call","environment_id":%S,"call_id":"image","path":%S}|}
                     id file));
             let live =
               Mapping.thread_item_payload_of_turn_item
                 (parse
                    (Printf.sprintf
                       {|{"type":"ImageView","id":"image","path":%S,"environment_id":%S}|}
                       file id))
             in
             match H.turn_snapshot builder "turn" with
             | None -> false
             | Some turn ->
                 item_count turn = 1
                 && sel_eq (item turn 0) live
                 && field live "path" = J.String expected
                 && json_eq (field live "pathUri") owner)
           [ ( "build", "file:///D:/repo/chart.png",
               "D:\\repo\\chart.png",
               parse {|"env://build/D:/repo/chart.png"|} );
             ( "build", "file:///D:/NUL.png",
               "[remote] D:\\NUL.png", J.Null );
             ( "build", "file:///tmp/%FE/a.png",
               "file:///tmp/%FE/a.png",
               parse {|"env://build/tmp/%FE/a.png"|} );
             ( "build", "file:///tmp/%EF%BF%BD/a.png",
               "/tmp/\xef\xbf\xbd/a.png",
               parse {|"env://build/tmp/%EF%BF%BD/a.png"|} );
             ( "Build_1", "file:///tmp/a.png", "[remote] /tmp/a.png",
               J.Null ) ]) ) ]

let check_count = List.length checks
