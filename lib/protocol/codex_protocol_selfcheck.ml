(* Self-check: session_meta + response_item + event_msg (+ turn_context,
   compacted) rollout lines serialize -> parse -> serialize identically,
   with upstream serde field names/tags. Also append/read/resume via a
   temp file, session_index and history.jsonl round-trips. *)

module J = Codex_protocol.Codex_json
module Ids = Codex_protocol.Codex_ids
module Cfg = Codex_protocol.Codex_config_types
module Models = Codex_protocol.Codex_models
module Proto = Codex_protocol.Codex_protocol_types
module Rollout = Codex_protocol.Codex_rollout
module Hist = Codex_protocol.Codex_history
module Fs = Codex_protocol.Codex_rollout_filesystem
module State = Codex_protocol.Codex_state_db
module Extra = Codex_protocol.Codex_protocol_auxiliary_types
module Entry = Codex_protocol.Codex_binary_protocol_entry
module Stores = Codex_protocol.Codex_state_runtime_record_stores

let failures = ref 0

let check name cond =
  if cond then Printf.printf "ok - %s\n" name
  else begin
    incr failures;
    Printf.printf "FAIL - %s\n" name
  end

let contains hay needle =
  let lh = String.length hay and ln = String.length needle in
  let rec go i =
    if i + ln > lh then false
    else if String.sub hay i ln = needle then true
    else go (i + 1)
  in
  ln = 0 || go 0

let roundtrip_line name item =
  let line =
    { Rollout.timestamp = "2026-12-23T10:00:00.000Z"; ordinal = None; images = None; item }
  in
  let s1 = Rollout.rollout_line_to_string line in
  match Rollout.parse_rollout_line s1 with
  | Error e ->
      check (name ^ " parse: " ^ e) false;
      s1
  | Ok parsed ->
      let s2 = Rollout.rollout_line_to_string parsed in
      check (name ^ " roundtrip") (s1 = s2);
      if s1 <> s2 then Printf.printf "  s1=%s\n  s2=%s\n" s1 s2;
      s1

let () =
  let thread_id = Ids.Thread_id.new_id () in
  check "uuidv7 shape"
    (String.length thread_id = 36 && thread_id.[14] = '7');
  let meta =
    {
      (Proto.session_meta_default ()) with
      Proto.id = thread_id;
      session_id = thread_id;
      timestamp = "2026-12-23T10:00:00.000Z";
      cwd = "/tmp/work";
      originator = "codex_cli_rs";
      cli_version = "0.0.0";
      source = Proto.Source_cli;
      model_provider = Some "openai";
      base_instructions =
        Some { Models.text = "You are Codex."; provenance = None };
    }
  in
  let s_meta =
    roundtrip_line "session_meta"
      (Rollout.Item_session_meta
         {
           Proto.meta;
           git =
             Some
               {
                 Proto.commit_hash = Some "abc123";
                 branch = Some "main";
                 repository_url = None;
               };
         })
  in
  check "session_meta tag" (contains s_meta "\"type\":\"session_meta\"");
  check "session_meta payload" (contains s_meta "\"payload\":{");
  check "session_meta fields"
    (contains s_meta "\"session_id\":" && contains s_meta "\"cli_version\":"
     && contains s_meta "\"source\":\"cli\""
     && contains s_meta "\"base_instructions\":{\"text\":\"You are Codex.\"}"
     && contains s_meta "\"git\":{\"commit_hash\":\"abc123\",\"branch\":\"main\"}");
  let s_resp =
    roundtrip_line "response_item message"
      (Rollout.Item_response_item
         {
           item =
             Models.Message
               {
                 encrypted_content = None;
                 status = None;
                 id = Some "msg_1";
                 role = "user";
                 content = [ Models.Input_text { text = "hello \"world\"\n" } ];
                 phase = None;
                 passthrough = None;
               };
           metadata = None;
         })
  in
  check "response_item tag" (contains s_resp "\"type\":\"response_item\"");
  check "content tag" (contains s_resp "\"type\":\"input_text\"");
  let _ =
    roundtrip_line "response_item function_call"
      (Rollout.Item_response_item
         {
           item =
             Models.Function_call
               {
                 encrypted_content = None;
                 status = None;
                 id = None;
                 name = "shell";
                 namespace = None;
                 arguments = "{\"command\":[\"ls\"]}";
                 encrypted_function_args = None;
                 call_id = "call_1";
                 passthrough = None;
               };
           metadata = None;
         })
  in
  let s_out =
    roundtrip_line "response_item function_call_output"
      (Rollout.Item_response_item
         {
           item =
             Models.Function_call_output
               {
                 id = None;
                 call_id = Some "call_1";
                 name = None;
                 namespace = None;
                 output = Models.fco_from_text "file.txt";
                 passthrough = None;
               };
           metadata = None;
         })
  in
  check "fco output is plain string" (contains s_out "\"output\":\"file.txt\"");
  let s_event =
    roundtrip_line "event_msg user_message"
      (Rollout.Item_event_msg
         {
           event =
             Proto.User_message_event
               { Proto.user_message_event_default with message = "hello" };
           rejected_audio_file_ids = [];
         })
  in
  check "event_msg tag" (contains s_event "\"type\":\"event_msg\"");
  check "user_message tag" (contains s_event "\"type\":\"user_message\"");
  let s_started =
    roundtrip_line "event_msg task_started"
      (Rollout.Item_event_msg
         {
           event =
             Proto.Turn_started_event
               {
                 turn_id = "turn-1";
                 client_turn_id = None;
                 root_turn_id = None;
                 trace_id = None;
                 started_at = Some 1766484000L;
                 model_context_window = Some 272000L;
                 collaboration_mode_kind = Cfg.Mode_default;
                 turn_attribution = None;
               };
           rejected_audio_file_ids = [];
         })
  in
  check "task_started wire name" (contains s_started "\"type\":\"task_started\"");
  check "collaboration_mode_kind" (contains s_started "\"collaboration_mode_kind\":\"default\"");
  let s_tc =
    roundtrip_line "turn_context"
      (Rollout.Item_turn_context
         {
           Proto.turn_id = Some "turn-1";
           root_turn_id = None;
           direct_only_tool_namespaces = None;
           disabled_plugin_ids = None;
           cwd = "/tmp/work";
           approval_policy = Cfg.On_request;
           approvals_reviewer = Some Cfg.Reviewer_user;
           permission_profile =
             Some
               (Models.Permission_managed
                  {
                    file_system =
                      Models.Managed_restricted
                        { entries = []; glob_scan_max_depth = None };
                    network = Models.Network_restricted;
                  });
           legacy_sandbox_policy = None;
           active_permission_profile = None;
           model = "gpt-5";
           comp_hash = None;
           collaboration_mode = None;
           multi_agent_version = None;
           realtime_active = None;
           cyber_access_program = None;
           effort = Some Cfg.Effort_high;
           summary = Some Cfg.Summary_auto;
         })
  in
  check "turn_context approval_policy" (contains s_tc "\"approval_policy\":\"on-request\"");
  check "turn_context effort" (contains s_tc "\"effort\":\"high\"");
  let _ =
    roundtrip_line "compacted"
      (Rollout.Item_compacted
         {
           Rollout.message = "summary";
           replacement_history = None;
           replacement_history_metadata = None;
           guardian_history = None;
           retained_context = None;
           mcp_resource_origins = None;
           window_number = Some 1L;
           first_window_id = None;
           previous_window_id = None;
           window_id = None;
           compaction_response_id = None;
           latest_token_usage_record = None;
           resume_metadata = None;
         })
  in
  (* AskForApproval granular shape *)
  let granular =
    Cfg.Granular
      {
        Cfg.sandbox_approval = true;
        rules = false;
        skill_approval = false;
        request_permissions = false;
        mcp_elicitations = true;
      }
  in
  let gs = J.to_string (Cfg.ask_for_approval_to_json granular) in
  check "granular shape"
    (gs
     = "{\"granular\":{\"sandbox_approval\":true,\"rules\":false,\"skill_approval\":false,\"request_permissions\":false,\"mcp_elicitations\":true}}");
  (* upstream sample shapes parse *)
  let upstream_line =
    "{\"timestamp\":\"2026-01-01T00:00:00.000Z\",\"type\":\"event_msg\",\"payload\":{\"type\":\"agent_message\",\"message\":\"hi\",\"phase\":\"final_answer\",\"memory_citation\":null}}"
  in
  (match Rollout.parse_rollout_line upstream_line with
   | Ok line ->
       check "upstream agent_message parse+reserialize"
         (Rollout.rollout_line_to_string line = upstream_line)
   | Error e -> check ("upstream agent_message parse: " ^ e) false);
  (* file append/read/resume + session_index + history *)
  let tmp =
    Filename.concat (Filename.get_temp_dir_name ())
      (Printf.sprintf "occx-protocol-selfcheck-%d" (Unix.getpid ()))
  in
  Rollout.mkdir_p tmp;
  let path = Rollout.rollout_path_for tmp (Unix.gettimeofday ()) thread_id in
  check "rollout path shape"
    (contains path "/sessions/"
     && contains (Filename.basename path) "rollout-"
     && contains (Filename.basename path) thread_id);
  Rollout.append_rollout_item ~path ~ordinal:None
    (Rollout.Item_session_meta { Proto.meta; git = None });
  (match
     Rollout.append_rollout_item_to_path path
       (Rollout.Item_event_msg
          {
            event =
              Proto.Agent_message_event
                {
                  Proto.agent_message_event_default with
                  message = "done";
                  phase = Some Models.Phase_final_answer;
                };
            rejected_audio_file_ids = [];
          })
   with
   | Ok () -> check "append_rollout_item_to_path" true
   | Error e -> check ("append_rollout_item_to_path: " ^ e) false);
  (match Rollout.resume_rollout path with
   | Ok (initial, errs) ->
       check "resume no errors" (errs = []);
       check "resume items" (List.length (Rollout.initial_history_items initial) = 2);
       check "resume conversation id"
         (match initial with
          | Rollout.Initial_resumed r -> r.conversation_id = thread_id
          | _ -> false)
   | Error e -> check ("resume: " ^ e) false);
  Rollout.append_thread_name tmp thread_id "my thread";
  check "session_index find"
    (Rollout.find_thread_name_by_id tmp thread_id = Some "my thread");
  Rollout.append_history_entry tmp thread_id "hello history";
  let history_lines = Rollout.read_lines (Filename.concat tmp "history.jsonl") in
  check "history.jsonl written" (List.length history_lines = 1);
  (match history_lines with
   | [ line ] -> (
       match J.of_string_result line with
       | Ok v -> (
           match Rollout.history_entry_of_json v with
           | Ok e -> check "history entry fields" (e.text = "hello history" && e.session_id = thread_id)
           | Error e -> check ("history entry: " ^ e) false)
       | Error e -> check ("history json: " ^ e) false)
   | _ -> check "history lines" false);

  (* ---- round 2: history / rollout filesystem / state / protocol auxiliary types ---- *)
  check "heartbeat kind" (Hist.heartbeat_content_kind = "user.heartbeat");
  check "origin trigger" (Hist.user_input_origin_from_turn_trigger (Some "heartbeat") = Hist.Origin_heartbeat);
  check "init spelling" (Hist.history_initialization_to_string Hist.Init_cold_resume = "cold_resume");
  check "item ordinal" (Hist.item_ordinal_of_id "msg_42" = Some 42L);
  check "legacy id no ordinal" (Hist.item_ordinal_of_id "legacy-id" = None);
  check "legacy bare meta"
    (match Hist.classify_legacy_line {|{"id":"x","cwd":"/tmp"}|} with Hist.Legacy_bare_session_meta _ -> true | _ -> false);
  check "policy compaction_trigger dropped" (not (Fs.should_persist_response_item_type "compaction_trigger"));
  check "policy message kept" (Fs.should_persist_response_item_type "message");
  check "truncate marker"
    (String.length (Fs.truncate_middle_with_marker (String.make 1000 'a') 100 Fs.persisted_command_output_truncation_marker) <= 100);
  check "image ref" (Fs.is_rollout_image_reference "@codex-rollout-image:{\"id\":1}");
  check "num format" (Extra.format_with_separators 1234567L = "1,234,567");
  check "auth mode" (Extra.auth_mode_to_string Extra.Auth_chatgpt_auth_tokens = "chatgptAuthTokens");
  check "non-inheritable" (Extra.is_non_inheritable_env_var "node_repl_auth_token");
  check "sanitize git url"
    (Extra.sanitize_git_url "https://user:pass@github.com/a/b.git" = "https://github.com/a/b.git");
  check "protected metadata" (Extra.is_protected_metadata_name ".git");
  (* zstd round-trip + materialize *)
  let zpath = Filename.concat tmp "rollout-z.jsonl" in
  Fs.write_file_bytes zpath "{\"a\":1}\n{\"b\":2}\n";
  (match Fs.compress_rollout_file zpath with
   | Ok comp ->
       check "zstd compressed exists" (Sys.file_exists comp && not (Sys.file_exists zpath));
       (match Fs.read_rollout_lines zpath with
        | Ok lines -> check "zstd read lines" (List.length lines = 2)
        | Error e -> check ("zstd read: " ^ e) false);
       (match Fs.materialize_rollout_for_append zpath with
        | Ok plain -> check "materialize" (Sys.file_exists plain)
        | Error e -> check ("materialize: " ^ e) false)
   | Error e -> check ("compress: " ^ e) false);
  (* session_index lock + remove *)
  Fs.append_thread_name_locked tmp thread_id "locked name";
  check "locked index" (Rollout.find_thread_name_by_id tmp thread_id = Some "locked name");
  Fs.remove_thread_name_entries tmp thread_id;
  check "index removed" (Rollout.find_thread_name_by_id tmp thread_id = None);
  (* sqlite migrations + projection (real sqlite3 CLI) *)
  (match State.init_db ~codex_home:tmp State.Db_state with
   | Ok db ->
       check "state db migrated" (Sys.file_exists db);
       (match State.query db [ "count(*)" ] "FROM _sqlx_migrations" with
        | Ok ([ Some n ] :: _) ->
            check "migration count 64" (n = "64")
        | _ -> check "migration count" false);
       (* idempotent re-run + newer-db tolerance *)
       check "migrations idempotent"
         (match State.run_migrations db State.Db_state with Ok () -> true | Error _ -> false);
       (match State.reconcile_rollout ~codex_home:tmp path with
        | Ok () ->
            (match State.find_rollout_path_by_id ~codex_home:tmp thread_id with
             | Ok (Some p) -> check "projection path" (p = path)
             | _ -> check "projection path" false);
            (match State.list_threads_db ~codex_home:tmp ~archived:false ~limit:10 with
             | Ok rows -> check "list threads" (List.length rows >= 1)
             | Error e -> check ("list threads: " ^ e) false)
        | Error e -> check ("reconcile: " ^ e) false)
   | Error e -> check ("init_db: " ^ e) false);
  (match State.init_all ~codex_home:tmp with
   | Ok paths -> check "all 6 runtime dbs migrated" (List.length paths = 6)
   | Error e -> check ("init_all: " ^ e) false);
  (match State.init_db ~codex_home:tmp State.Db_goals with
   | Ok _ -> check "goals db migrated" true
   | Error e -> check ("goals db: " ^ e) false);

  (* fix round 2: rust trim, numbered placeholders, entry *)
  check "rust trim NBSP+ideographic"
    (J.rust_trim "\xc2\xa0\xe3\x80\x80x\xe2\x80\xa8" = "x");
  check "numbered placeholder reuse"
    (Stores.render_statement
       (Stores.stmt "SELECT ?1, ?2, ?1, ?"
          [ Stores.Bind_text "a"; Stores.Bind_int 7L;
            Stores.Bind_text "b" ])
     = "SELECT CAST(x'61' AS TEXT), 7, CAST(x'61' AS TEXT), \
        CAST(x'62' AS TEXT)");
  check "login status none"
    (let st = Entry.login_status_entry None in
     st.Entry.login_lines = [ "Not logged in" ]
     && st.Entry.login_exit_code = 1);
  check "turn sequence order"
    (let inputs =
       { Entry.turn_record_inputs_empty with
         Entry.world_state = Some { Proto.full = true; state = [] };
         turn_context = None;
         token_count = Some (None, None) }
     in
     List.map Rollout.rollout_item_type
       (Entry.turn_rollout_sequence inputs)
     = [ "world_state"; "event_msg" ]);
  let recorder_thread_id = Ids.Thread_id.new_id () in
  let recorder_meta =
    { meta with
      Proto.id = recorder_thread_id;
      session_id = recorder_thread_id }
  in
  (match
     Entry.recorder_create ~codex_home:tmp
       ~thread_id:recorder_thread_id
       ~meta_line:{ Proto.meta = recorder_meta; git = None }
       ~ephemeral:false ()
   with
   | Error e -> check ("recorder_create: " ^ e) false
   | Ok recorder ->
       check "recorder next ordinal 1"
         (Entry.recorder_next_ordinal recorder = Ok (Some 1L));
       (match
          Entry.recorder_record_event recorder
            (Proto.Token_count_event { info = None; rate_limits = None })
        with
        | Ok () -> check "recorder append" true
        | Error e -> check ("recorder append: " ^ e) false);
       Entry.recorder_close recorder;
       (* fix round 3: recorder projects into state threads *)
       check "recorder projection threads row"
         (match
            State.find_rollout_path_by_id ~codex_home:tmp
              recorder_thread_id
          with
          | Ok (Some p) -> p = Entry.recorder_path recorder
          | _ -> false);
       (match Rollout.read_rollout_lines (Entry.recorder_path recorder) with
        | [ l1; l2 ], _ ->
            check "recorder ordinals 0,1"
              (l1.Rollout.ordinal = Some 0L && l2.Rollout.ordinal = Some 1L
               && (match l1.Rollout.item with
                   | Rollout.Item_session_meta line ->
                       line.Proto.meta.Proto.history_mode
                       = Proto.History_paginated
                   | _ -> false))
        | _ -> check "recorder lines" false));
  (* fix round 4: model/list entry (catalog -> presets -> v2
     wire + pagination) *)
  (let info slug priority visibility =
     match
       Codex_protocol.Codex_openai_models.model_info_of_json
         (J.of_string
            (Printf.sprintf
               "{\"slug\":%S,\"display_name\":%S,\"description\":\"d\",\
                \"default_reasoning_level\":\"medium\",\
                \"supported_reasoning_levels\":[{\"effort\":\"medium\",\
                \"description\":\"m\"}],\"visibility\":%S,\
                \"supported_in_api\":true,\"priority\":%d,\
                \"shell_type\":\"unified_exec\",\
                \"support_verbosity\":false,\
                \"truncation_policy\":{\"mode\":\"bytes\",\"limit\":10000},\
                \"experimental_supported_tools\":[],\
                \"multi_agent_version\":\"v2\"}"
               slug slug visibility priority))
     with
     | Ok info -> info
     | Error e -> failwith e
   in
   let presets =
     Entry.model_presets_entry ~uses_codex_backend:false
       [ info "b-model" 2 "list"; info "a-model" 1 "list";
         info "hidden-model" 0 "hide" ]
   in
   (match
      Entry.model_list_response_entry ~presets
        (J.of_string "{\"limit\":1}")
    with
    | Ok page ->
        let text = J.to_string page in
        check "model/list priority order + default + cursor"
          (contains text "\"model\":\"a-model\""
           && contains text "\"isDefault\":true"
           && contains text "\"multiAgentVersion\":\"v2\""
           && contains text "\"nextCursor\":\"1\""
           && not (contains text "hidden-model"))
    | Error e -> check ("model/list: " ^ e) false);
   check "model/list invalid cursor wording"
     (Entry.model_list_response_entry ~presets
        (J.of_string "{\"cursor\":\"x\"}")
      = Error "invalid cursor: x");
   check "model/list cursor exceeds wording"
     (Entry.model_list_response_entry ~presets
        (J.of_string "{\"cursor\":\"9\"}")
      = Error "cursor 9 exceeds total models 2"));
  (* fix round 4: thread_history projection writer *)
  (let history_home = Filename.concat tmp "history-home" in
   let rollout_path = Filename.concat tmp "history-rollout.jsonl" in
   let oc = open_out_bin rollout_path in
   List.iter
     (fun line -> output_string oc (line ^ "\n"))
     [ "{\"timestamp\":\"2026-12-24T00:00:00.000Z\",\"ordinal\":0,\
        \"type\":\"session_meta\",\"payload\":{\"id\":\"thread-hist\"}}";
       "{\"timestamp\":\"2026-12-24T00:00:01.000Z\",\"ordinal\":1,\
        \"type\":\"event_msg\",\"payload\":{\"type\":\"task_started\",\
        \"turn_id\":\"turn-1\",\"started_at\":1766534401}}";
       "{\"timestamp\":\"2026-12-24T00:00:02.000Z\",\"ordinal\":2,\
        \"type\":\"event_msg\",\"payload\":{\"type\":\"item_completed\",\
        \"thread_id\":\"thread-hist\",\"turn_id\":\"turn-1\",\
        \"item\":{\"type\":\"UserMessage\",\"id\":\"item-1\",\
        \"content\":[{\"type\":\"text\",\"text\":\"hi\"}]},\
        \"started_at_ms\":1766534402000,\"completed_at_ms\":1766534402100}}";
       "{\"timestamp\":\"2026-12-24T00:00:03.000Z\",\"ordinal\":3,\
        \"type\":\"event_msg\",\"payload\":{\"type\":\"task_complete\",\
        \"turn_id\":\"turn-1\",\"started_at\":1766534401,\
        \"completed_at\":1766534403,\"duration_ms\":2000}}" ];
   close_out oc;
   (match
      Entry.project_thread_history_entry ~codex_home:history_home
        rollout_path
    with
    | Ok () -> check "thread_history projection runs" true
    | Error e -> check ("thread_history projection: " ^ e) false);
   let history_db =
     State.db_path ~codex_home:history_home State.Db_thread_history
   in
   check "thread_history turn row completed"
     (match
        State.query history_db [ "status"; "first_user_item_id" ]
          "FROM thread_turns WHERE thread_id = 'thread-hist'"
      with
      | Ok [ [ Some "completed"; Some "item-1" ] ] -> true
      | _ -> false);
   check "thread_history item row + checkpoint"
     (match
        ( State.query history_db [ "item_type" ]
            "FROM thread_items WHERE thread_id = 'thread-hist'",
          State.query history_db [ "next_rollout_ordinal" ]
            "FROM thread_history_projection_state WHERE thread_id = \
             'thread-hist'" )
      with
      | Ok [ [ Some "userMessage" ] ], Ok [ [ Some "4" ] ] -> true
      | _ -> false);
   (* idempotent replay: checkpoint already at durable end *)
   check "thread_history replay no-op"
     (Entry.project_thread_history_entry ~codex_home:history_home
        rollout_path
      = Ok ()));
  (* fix round 4: bytes_to_string_smart (exec_output_tests) *)
  check "smart cp1251 cyrillic"
    (Extra.bytes_to_string_smart "\xEF\xF0\xE8\xEC\xE5\xF0"
     = "\xD0\xBF\xD1\x80\xD0\xB8\xD0\xBC\xD0\xB5\xD1\x80");
  check "smart cp866 cyrillic"
    (Extra.bytes_to_string_smart "\xAF\xE0\xA8\xAC\xA5\xE0"
     = "\xD0\xBF\xD1\x80\xD0\xB8\xD0\xBC\xD0\xB5\xD1\x80");
  check "smart windows-1252 punctuation"
    (Extra.bytes_to_string_smart "\x93\x94 test \x96 dash"
     = "\xE2\x80\x9C\xE2\x80\x9D test \xE2\x80\x93 dash");
  check "smart latin1 cafe"
    (Extra.bytes_to_string_smart "Output: caf\xE9" = "Output: caf\xC3\xA9");
  check "smart invalid bytes lossy"
    (Extra.bytes_to_string_smart "\xFF\xFE\xFD"
     = J.utf8_lossy "\xFF\xFE\xFD");
  check "smart gbk chinese"
    (Extra.bytes_to_string_smart
       "\xD6\xD0\xCE\xC4\xB2\xE2\xCA\xD4\xD6\xD0\xCE\xC4"
     = "\xE4\xB8\xAD\xE6\x96\x87\xE6\xB5\x8B\xE8\xAF\x95\xE4\xB8\xAD\xE6\x96\x87");
  check "smart shift_jis japanese"
    (Extra.bytes_to_string_smart
       "\x93\xFA\x96\x7B\x8C\xEA\x83\x65\x83\x58\x83\x67"
     = "\xE6\x97\xA5\xE6\x9C\xAC\xE8\xAA\x9E\xE3\x83\x86\xE3\x82\xB9\xE3\x83\x88");
  check "smart utf8 passthrough"
    (Extra.bytes_to_string_smart "\xD0\xBF\xD1\x80\xD0\xB8\xD0\xBC\xD0\xB5\xD1\x80"
     = "\xD0\xBF\xD1\x80\xD0\xB8\xD0\xBC\xD0\xB5\xD1\x80");
  (* fix round 3: String::from_utf8_lossy maximal subpart *)
  let fffd = "\xEF\xBF\xBD" in
  check "utf8_lossy truncated 3-byte one replacement"
    (J.utf8_lossy "\xE2\x82" = fffd);
  check "utf8_lossy break after lead"
    (J.utf8_lossy "\xE2(" = fffd ^ "(");
  check "utf8_lossy surrogate three replacements"
    (J.utf8_lossy "\xED\xA0\x80" = fffd ^ fffd ^ fffd);
  check "utf8_lossy truncated 4-byte one replacement"
    (J.utf8_lossy "\xF0\x9F\x92" = fffd);
  check "utf8_lossy overlong two replacements"
    (J.utf8_lossy "\xC0\xAF" = fffd ^ fffd);
  check "utf8_lossy valid unchanged"
    (J.utf8_lossy "a\xE2\x82\xACb" = "a\xE2\x82\xACb");
  check "ryu float rendering"
    (List.map
       (fun f -> J.to_string (J.float f))
       [ 1e21; 1e16; 1e15; 0.0001; 0.00001; 1.5; -0.0; 100.0 ]
     = [ "1e21"; "1e16"; "1000000000000000.0"; "0.0001"; "1e-5";
         "1.5"; "-0.0"; "100.0" ]);
  (* fix round 5: TurnItem PascalCase tags + task_* wire names *)
  (let module M = Codex_protocol.Codex_app_server_event_mapping in
   let agent =
     M.thread_item_payload_of_turn_item
       (J.of_string
          "{\"type\":\"AgentMessage\",\"id\":\"m1\",\"content\":[{\"type\":\"Text\",\"text\":\"hello\"}],\"phase\":\"final_answer\"}")
   in
   check "agentMessage payload text projection"
     (J.opt_string agent "type" = Some "agentMessage"
      && J.opt_string agent "text" = Some "hello"
      && J.find "content" agent = None);
   check "unknown TurnItem tag rejected"
     (try
        ignore
          (M.thread_item_payload_of_turn_item
             (J.of_string "{\"type\":\"user_message\",\"id\":\"x\"}"));
        false
      with M.Unsupported_item_event _ -> true);
   let module Live = Codex_protocol.Codex_live_thread_projection in
   let changes =
     Live.project_rollout_line
       (J.of_string
          "{\"type\":\"event_msg\",\"payload\":{\"type\":\"item_completed\",\"turn_id\":\"t1\",\"item\":{\"type\":\"bogus\",\"id\":\"x\"},\"completed_at_ms\":1}}")
   in
   check "projection unknown item tag empty" (changes.Live.changed_items = []));
  check "stable json schema tree 335 + renamed docs"
    (let tree = Entry.stable_json_schema_tree_entry () in
     List.length tree = 335
     && List.mem_assoc "v2/ModelProviderError.json" tree
     && List.mem_assoc "v2/ThreadItemsListResponse.json" tree
     && List.mem_assoc "DynamicToolCallResponse.json" tree
     && contains
          (List.assoc "v2/ModelProviderError.json" tree)
          "\n  \"$schema\":"
     && List.for_all2
          (fun doc (_, contents) ->
            String.length contents
            = doc.Codex_protocol.Codex_json_schema.doc_raw_bytes)
          Codex_protocol.Codex_json_schema.documents tree);
  check "stable typescript paths 851"
    (let paths = Entry.stable_typescript_paths_entry () in
     List.length paths = 851 && List.mem "index.ts" paths
     && List.mem "v2/index.ts" paths
     && List.mem "AbsolutePathBuf.ts" paths);
  check "state fold item_completed UserMessage title/preview"
    (let lines =
       [ "{\"timestamp\":\"2026-12-24T00:00:00.000Z\",\"ordinal\":0,\"type\":\"session_meta\",\"payload\":{\"session_id\":\"t-fold\",\"id\":\"t-fold\",\"timestamp\":\"2026-12-24T00:00:00.000Z\",\"cwd\":\"/tmp\",\"originator\":\"codex_exec\",\"cli_version\":\"0\",\"source\":\"exec\",\"model_provider\":\"mock\"}}";
         "{\"timestamp\":\"2026-12-24T00:00:01.000Z\",\"ordinal\":1,\"type\":\"event_msg\",\"payload\":{\"type\":\"item_completed\",\"thread_id\":\"t-fold\",\"turn_id\":\"turn-1\",\"item\":{\"type\":\"UserMessage\",\"id\":\"u1\",\"content\":[{\"type\":\"text\",\"text\":\"hi fold\",\"text_elements\":[]}]},\"started_at_ms\":1,\"completed_at_ms\":2}}" ]
     in
     let items =
       List.filter_map
         (fun line ->
           match Rollout.parse_rollout_line line with
           | Ok parsed -> Some parsed.Rollout.item
           | Error _ -> None)
         lines
     in
     match
       State.metadata_from_items
         ~rollout_path:
           "/tmp/sessions/2026/12/24/rollout-2026-12-24T00-00-00-t-fold.jsonl"
         items
     with
     | Some meta ->
         meta.State.title = "hi fold"
         && meta.State.preview = Some "hi fold"
         && meta.State.first_user_message = Some "hi fold"
     | None -> false);
  (* fix round 6: precomputed archive trees + generate
     write contract *)
  check "precomputed stable ts tree 851 contents"
    (match Entry.stable_typescript_tree_entry () with
     | Ok tree ->
         List.length tree = 851
         && List.mem_assoc "index.ts" tree
         && List.mem_assoc "v2/Thread.ts" tree
         && contains (List.assoc "index.ts" tree) "GENERATED CODE"
     | Error _ -> false);
  check "precomputed experimental trees 1041/501"
    (match
       ( Entry.experimental_typescript_tree_entry (),
         Entry.experimental_json_schema_tree_entry (),
         Entry.internal_json_schema_tree_entry () )
     with
     | Ok ts, Ok json, Ok internal ->
         List.length ts = 1041 && List.length json = 501
         && List.length internal = 1
         && List.mem_assoc "DynamicToolCallResponse.json" json
     | _ -> false);
  check "generate entries write stable trees"
    (let out = Filename.concat tmp "gen-stable" in
     match
       Entry.generate_ts_entry ~out_dir:(out ^ "-ts")
         ~experimental:false ~generate_indices:true
         ~ensure_headers:true ~prettier:None
     with
     | Ok 851 ->
         Sys.file_exists (out ^ "-ts/index.ts")
         && (match
               Entry.generate_json_entry ~out_dir:(out ^ "-json")
                 ~experimental:true
             with
             | Ok 501 ->
                 Sys.file_exists
                   (out ^ "-json/DynamicToolCallResponse.json")
             | _ -> false)
     | _ -> false);
  (* fix round 6: record_turn synthesis + persistence
     policy (paginated recorder) *)
  (let synth_thread_id = Ids.Thread_id.new_id () in
   let synth_meta =
     { meta with
       Proto.id = synth_thread_id; session_id = synth_thread_id }
   in
   match
     Entry.recorder_create ~codex_home:tmp
       ~thread_id:synth_thread_id
       ~meta_line:{ Proto.meta = synth_meta; git = None }
       ~ephemeral:false ()
   with
   | Error e -> check ("synth recorder_create: " ^ e) false
   | Ok recorder ->
       let user_item =
         Models.Message
           { encrypted_content = None; status = None; id = None;
             role = "user";
             content = [ Models.Input_text { text = "synth prompt" } ];
             phase = None; passthrough = None }
       in
       let assistant_item =
         Models.Message
           { encrypted_content = None; status = None;
             id = Some "msg_synth"; role = "assistant";
             content =
               [ Models.Output_text
                   { text = "synth reply"; annotations = None;
                     logprobs = None } ];
             phase = Some Models.Phase_final_answer;
             passthrough = None }
       in
       let inputs =
         { Entry.turn_record_inputs_empty with
           Entry.turn_started =
             Some
               { Proto.turn_id = "turn-synth";
                 client_turn_id = None;
                 root_turn_id = Some "turn-synth";
                 trace_id = None; started_at = Some 1798076786L;
                 model_context_window = None;
                 collaboration_mode_kind = Cfg.Mode_default;
                 turn_attribution = None };
           initial_response_items = [ (user_item, None) ];
           turn_items =
             [ ( assistant_item,
                 None,
                 Some
                   (Proto.Agent_message_event
                      { Proto.agent_message_event_default with
                        message = "synth reply";
                        phase = Some Models.Phase_final_answer }) ) ];
           turn_complete =
             Some
               { Proto.root_turn_id = Some "turn-synth";
                 turn_id = "turn-synth";
                 client_turn_id = None;
                 last_agent_message = Some "synth reply";
                 error = None; started_at = Some 1798076786L;
                 completed_at = Some 1798076787L;
                 duration_ms = Some 1000L;
                 time_to_first_token_ms = None } }
       in
       (match Entry.record_turn recorder inputs with
        | Ok () -> ()
        | Error e -> check ("synth record_turn: " ^ e) false);
       (* transient event must be dropped by policy *)
       ignore
         (Entry.recorder_record_event recorder
            (Proto.Warning_event { message = "transient" }));
       Entry.recorder_close recorder;
       let lines, _ =
         Rollout.read_rollout_lines (Entry.recorder_path recorder)
       in
       let shapes =
         List.map
           (fun line ->
             match line.Rollout.item with
             | Rollout.Item_event_msg { event; _ } ->
                 "event:"
                 ^ (match
                      J.opt_string (Proto.event_msg_to_json event)
                        "type"
                    with
                    | Some t -> t
                    | None -> "?")
             | item -> Rollout.rollout_item_type item)
           lines
       in
       check "synth rollout sequence item_completed order"
         (shapes
          = [ "session_meta"; "event:task_started";
              "response_item"; "event:item_completed";
              "event:item_completed"; "response_item";
              "event:task_complete" ]);
       check "synth preview projected from item_completed"
         (match
            State.metadata_from_items
              ~rollout_path:(Entry.recorder_path recorder)
              (List.map (fun l -> l.Rollout.item) lines)
          with
          | Some m ->
              m.State.title = "synth prompt"
              && m.State.preview = Some "synth prompt"
          | None -> false);
       check "readStates wire shape firstUnread"
         (match
            Entry.thread_read_states_entry ~codex_home:tmp
              [ synth_thread_id ]
          with
          | Ok (J.Object [ (_, J.Object fields) ]) ->
              List.mem_assoc "firstUnread" fields
              && List.mem_assoc "revision" fields
              && not (List.mem_assoc "firstUnreadTurn" fields)
          | _ -> false));
  (* fix round 7 supply: initial input assembly *)
  check "initial input items developer/env/prompt kinds"
    (let prompt =
       Models.Message
         { encrypted_content = None; status = None; id = None;
           role = "user";
           content = [ Models.Input_text { text = "hi" } ];
           phase = None; passthrough = None }
     in
     let items =
       Entry.initial_input_items_entry ~turn_id:"turn-init"
         ~developer_sections:
           [ ("host_skills.instructions", Models.Provenance_skills,
              "skills text");
             ( "permissions.instructions",
               Models.Provenance_harness { hook = false },
               "perms text" ) ]
         ~environment_context:(Some "<environment_context/>")
         ~prompt_items:[ prompt ]
     in
     let rendered =
       List.map
         (fun item ->
           J.to_string (Models.response_item_to_json item))
         items
     in
     List.length items = 3
     && contains (List.nth rendered 0) "host_skills.instructions"
     && contains (List.nth rendered 0) "\"role\":\"developer\""
     && contains (List.nth rendered 1)
          "environments.environment_context"
     && contains (List.nth rendered 2) "user.text"
     && contains (List.nth rendered 2) "\"turn_id\":\"turn-init\""
     && contains (List.nth rendered 2) "\"id\":\"msg_");
  (* fix round 7 supply: live notification + projection *)
  check "live notification observe delta accumulation"
    (let projection = Entry.live_projection_entry () in
     Entry.live_observe_entry projection
       ( "turn/started",
         J.obj
           [ ( "threadId", J.some (J.String "t-live") );
             ( "turn",
               J.some
                 (J.obj
                    [ ("id", J.some (J.String "turn-live"));
                      ("items", J.some (J.Array []));
                      ( "status",
                        J.some (J.String "inProgress") ) ]) ) ] );
     let started =
       Entry.live_notification_entry ~thread_id:"t-live"
         ~turn_id:"turn-live"
         (J.obj
            [ ("type", J.some (J.String "item_started"));
              ( "item",
                J.some
                  (J.obj
                     [ ("type", J.some (J.String "AgentMessage"));
                       ("id", J.some (J.String "msg_live"));
                       ("content", J.some (J.Array [])) ]) );
              ("started_at_ms", J.some (J.int64 1000L)) ])
     in
     (match started with
      | Ok notification ->
          Entry.live_observe_entry projection notification
      | Error _ -> ());
     Entry.live_observe_entry projection
       ( "item/agentMessage/delta",
         J.obj
           [ ("threadId", J.some (J.String "t-live"));
             ("turnId", J.some (J.String "turn-live"));
             ("itemId", J.some (J.String "msg_live"));
             ("delta", J.some (J.String "hel")) ] );
     Entry.live_observe_entry projection
       ( "item/agentMessage/delta",
         J.obj
           [ ("threadId", J.some (J.String "t-live"));
             ("turnId", J.some (J.String "turn-live"));
             ("itemId", J.some (J.String "msg_live"));
             ("delta", J.some (J.String "lo")) ] );
     match Entry.live_current_turn_snapshot_entry projection with
     | Some snapshot ->
         contains (J.to_string snapshot) "hello"
         && contains (J.to_string snapshot) "agentMessage"
     | None -> false);
  check "live command output cap"
    (let projection = Entry.live_projection_entry () in
     Entry.live_observe_entry projection
       ( "turn/started",
         J.obj
           [ ("threadId", J.some (J.String "t-cap"));
             ( "turn",
               J.some
                 (J.obj
                    [ ("id", J.some (J.String "turn-cap"));
                      ("items", J.some (J.Array [])) ]) ) ] );
     Entry.live_observe_entry projection
       ( "item/started",
         J.obj
           [ ("threadId", J.some (J.String "t-cap"));
             ("turnId", J.some (J.String "turn-cap"));
             ( "item",
               J.some
                 (J.obj
                    [ ( "type",
                        J.some (J.String "commandExecution") );
                      ("id", J.some (J.String "cmd1"));
                      ("aggregatedOutput", J.some J.Null);
                      ("startedAtMs", J.some (J.int64 1L));
                      ("completedAtMs", J.some J.Null) ]) ) ] );
     Entry.live_observe_entry projection
       ( "item/commandExecution/outputDelta",
         J.obj
           [ ("threadId", J.some (J.String "t-cap"));
             ("turnId", J.some (J.String "turn-cap"));
             ("itemId", J.some (J.String "cmd1"));
             ( "delta",
               J.some (J.String (String.make 25000 'x')) ) ] );
     match Entry.live_current_turn_snapshot_entry projection with
     | Some snapshot ->
         let text = J.to_string snapshot in
         contains text "[output truncated]"
         && String.length text < 25000
     | None -> false);
  check "live retention keep latest text eviction"
    (let projection = Entry.live_projection_entry () in
     Entry.live_keep_latest_text_entry projection;
     Entry.live_observe_entry projection
       ( "turn/started",
         J.obj
           [ ("threadId", J.some (J.String "t-ret"));
             ( "turn",
               J.some
                 (J.obj
                    [ ("id", J.some (J.String "turn-ret"));
                      ("items", J.some (J.Array [])) ]) ) ] );
     let completed id text ms =
       Entry.live_observe_entry projection
         ( "item/completed",
           J.obj
             [ ("threadId", J.some (J.String "t-ret"));
               ("turnId", J.some (J.String "turn-ret"));
               ( "item",
                 J.some
                   (J.obj
                      [ ( "type",
                          J.some (J.String "agentMessage") );
                        ("id", J.some (J.String id));
                        ("text", J.some (J.String text));
                        ("startedAtMs", J.some (J.int64 ms));
                        ( "completedAtMs",
                          J.some (J.int64 (Int64.add ms 1L)) ) ]) )
             ] )
     in
     completed "msg_old" "old text" 1000L;
     completed "msg_new" "new text" 2000L;
     Entry.live_evicted_agent_message_ids_entry projection
     = [ "msg_old" ]
     &&
     match Entry.live_current_turn_snapshot_entry projection with
     | Some snapshot ->
         let text = J.to_string snapshot in
         contains text "new text" && not (contains text "old text")
     | None -> false);
  check "live unsupported event error"
    (match
       Entry.live_notification_entry ~thread_id:"t" ~turn_id:"u"
         (J.obj [ ("type", J.some (J.String "no_such_event")) ])
     with
     | Error _ -> true
     | Ok _ -> false);
  (* fix round 7 supply: thread_settings_applied entry *)
  check "thread settings applied entry snapshot"
    (let context =
       { Proto.turn_id = Some "turn-set";
         root_turn_id = Some "turn-set";
         direct_only_tool_namespaces = None;
         disabled_plugin_ids = None; cwd = "/tmp/work";
         approval_policy = Cfg.Never;
         approvals_reviewer = None;
         permission_profile =
           Some
             (Models.Permission_managed
                { file_system =
                    Models.Managed_restricted
                      { entries = [];
                        glob_scan_max_depth = None };
                  network = Models.Network_restricted });
         legacy_sandbox_policy = None;
         active_permission_profile =
           Some
             { Models.id = ":read-only"; extends = None };
         model = "gpt-mock"; comp_hash = None;
         collaboration_mode = None; multi_agent_version = None;
         realtime_active = None; cyber_access_program = None;
         effort = None; summary = None }
     in
     match
       Entry.thread_settings_applied_entry ~thread_id:"t-set"
         ~model_provider:"mock" context
     with
     | Some event ->
         let text =
           J.to_string
             (Proto.event_msg_to_json
                (Proto.ThreadSettingsApplied_event event))
         in
         contains text "\"type\":\"thread_settings_applied\""
         && contains text "\"model_provider_id\":\"mock\""
         && contains text "\"approval_policy\":\"never\""
         && contains text "\"approvals_reviewer\":\"user\""
         && contains text
              "\"runtime_workspace_roots\":[\"/tmp/work\"]"
     | None -> false);
  (* fix round 7 supply: rollout list/find filesystem *)
  check "thread list filesystem entry finds synth rollout"
    (let page =
       Entry.thread_list_filesystem_entry ~codex_home:tmp
         ~archived:false ~page_size:10 ~cursor:None
         ~sort_key:
           Codex_protocol.Codex_rollout_thread_list.Created_at
         ~allowed_sources:[] ~model_providers:None
         ~cwd_filters:None ~default_provider:"openai"
         ~include_empty:true
     in
     page.Codex_protocol.Codex_rollout_thread_list
       .page_num_scanned_files
     >= 1
     && List.exists
          (fun item ->
            item.Codex_protocol.Codex_rollout_thread_list
              .ti_preview
            = Some "synth prompt")
          page.Codex_protocol.Codex_rollout_thread_list.page_items);
  check "find thread path filesystem entry"
    (match
       Entry.find_thread_path_filesystem_entry ~codex_home:tmp
         ~thread_id
     with
     | Some path -> contains path thread_id
     | None -> false);
  (* fix round 7 supply: generate defaults *)
  check "generate ts default entry stable 851"
    (match
       Entry.generate_ts_default_entry
         ~out_dir:(Filename.concat tmp "gen-default-ts")
         ~experimental:false ~prettier:None
     with
     | Ok 851 -> true
     | _ -> false);
  (* fix round 8: session_meta thread_source/context_window
     defaults + turn_context absent-field defaults *)
  check "recorder meta defaults thread_source context_window"
    (let home = Filename.concat tmp "meta-defaults-home" in
     let meta =
       { (Proto.session_meta_default ()) with
         Proto.id = thread_id; session_id = thread_id;
         timestamp = "2026-12-24T00:00:00.000Z";
         cwd = "/tmp/work"; originator = "codex_exec";
         cli_version = "0.164.0-alpha.9";
         source = Proto.Source_exec;
         model_provider = Some "mock" }
     in
     match
       Entry.recorder_create ~codex_home:home ~thread_id
         ~meta_line:{ Proto.meta; git = None } ~ephemeral:false ()
     with
     | Error _ -> false
     | Ok recorder ->
         let path = Entry.recorder_path recorder in
         Entry.recorder_close recorder;
         let ic = open_in_bin path in
         let line = input_line ic in
         close_in ic;
         contains line "\"thread_source\":\"user\""
         && contains line "\"context_window\":{\"window_id\":\""
         && contains line "\"runtime_workspace_roots\":[\"/tmp/work\"]");
  check "turn context defaults + legacy settings synthesis"
    (let context =
       { Proto.turn_id = Some "turn-legacy";
         root_turn_id = Some "turn-legacy";
         direct_only_tool_namespaces = None;
         disabled_plugin_ids = None; cwd = "/tmp/work";
         approval_policy = Cfg.Never;
         approvals_reviewer = None;
         permission_profile = None;
         legacy_sandbox_policy =
           Some (Cfg.Read_only { network_access = false });
         active_permission_profile = None;
         model = "gpt-mock"; comp_hash = None;
         collaboration_mode = None; multi_agent_version = None;
         realtime_active = None; cyber_access_program = None;
         effort = None; summary = None }
     in
     match
       Entry.thread_settings_applied_entry ~thread_id:"t-legacy"
         ~model_provider:"mock" context
     with
     | Some event ->
         let text =
           J.to_string
             (Proto.event_msg_to_json
                (Proto.ThreadSettingsApplied_event event))
         in
         contains text "\"approval_policy\":\"never\""
         && contains text "\"permission_profile\""
     | None -> false);
  (* fix round 8: image prompt loader executable core *)
  check "image loader png preserve + dimensions"
    (let be32 n =
       String.init 4 (fun i ->
           Char.chr ((n lsr (24 - (8 * i))) land 0xff))
     in
     let chunk kind data =
       be32 (String.length data) ^ kind ^ data ^ "\x00\x00\x00\x00"
     in
     let ihdr =
       be32 3 ^ be32 2 ^ "\x08\x06\x00\x00\x00"
     in
     let png =
       "\x89PNG\r\n\x1a\n" ^ chunk "IHDR" ihdr
       ^ chunk "IDAT" "\x78\x9c\x00" ^ chunk "IEND" ""
     in
     Entry.image_dimensions_entry png = Some (3, 2)
     &&
     match
       Entry.load_image_for_prompt_entry ~path:"/tmp/a.png"
         ~file_bytes:png ~detail:Models.Detail_high
     with
     | Ok url ->
         contains url "data:image/png;base64,"
         && String.length url
            = String.length "data:image/png;base64,"
              + ((String.length png + 2) / 3 * 4)
     | Error _ -> false);
  check "image loader jpeg/gif/webp dimensions + errors"
    (let jpeg =
       "\xff\xd8\xff\xe0\x00\x10JFIF\x00\x01\x01\x00\x00\x01\x00\x01\
        \x00\x00\xff\xc0\x00\x11\x08\x00\x10\x00\x20\x03\x01\x22\x00\
        \x02\x11\x01\x03\x11\x01\xff\xda\x00\x08\x01\x01\x00\x00\x3f\
        \x00\xfb\xff\xd9"
     in
     let gif = "GIF89a\x05\x00\x07\x00\x00\x00\x00;" in
     Entry.image_dimensions_entry jpeg = Some (32, 16)
     && Entry.image_dimensions_entry gif = Some (5, 7)
     &&
     (match
        Entry.load_image_for_prompt_entry ~path:"/tmp/a.gif"
          ~file_bytes:gif ~detail:Models.Detail_high
      with
      | Error _ -> true (* GIF re-encode: modelled pixel stage *)
      | Ok _ -> false)
     &&
     match
       Entry.load_image_for_prompt_entry ~path:"/tmp/a.heic"
         ~file_bytes:"not an image" ~detail:Models.Detail_high
     with
     | Error
         (Codex_protocol.Codex_response_item_content_projection
          .Image_unsupported_format { mime = "image/heic" }) ->
         true
     | _ -> false);
  check "environment context text + section kinds"
    (let text =
       Entry.environment_context_text_entry ~cwd:"/tmp/work"
         ~shell:"bash" ~current_date:"2026-12-24"
         ~timezone:"Etc/UTC" ~filesystem_text:None
     in
     text
     = "<environment_context>\n  <cwd>/tmp/work</cwd>\n  \
        <shell>bash</shell>\n  \
        <current_date>2026-12-24</current_date>\n  \
        <timezone>Etc/UTC</timezone>\n</environment_context>"
     &&
     let kind, provenance, _ =
       Entry.skills_instructions_section "skills text"
     in
     kind = "host_skills.instructions"
     && provenance = Models.Provenance_skills);
  (* fix round 9: globset matcher (alternates, escapes,
     POSIX classes, unclosed class, ** component rule) *)
  check "globset alternates escapes classes"
    (Extra.glob_match "/repo/{src,lib}/**/*.ml" "/repo/lib/a/b.ml"
     && Extra.glob_match "/repo/{src,lib}/**/*.ml" "/repo/src/x.ml"
     && not (Extra.glob_match "/repo/{src,lib}/**/*.ml" "/repo/doc/x.ml")
     && Extra.glob_match "/repo/\\*.env" "/repo/*.env"
     && not (Extra.glob_match "/repo/\\*.env" "/repo/a.env")
     && Extra.glob_match "/repo/[[:alpha:]][!0-9].txt" "/repo/ax.txt"
     && not (Extra.glob_match "/repo/[[:alpha:]][!0-9].txt" "/repo/a1.txt")
     && Extra.glob_match "/repo/[" "/repo/["
     && Extra.glob_match "/repo/**/secret?.txt" "/repo/secret1.txt"
     && Extra.glob_match "/repo/**/secret?.txt" "/repo/a/b/secret1.txt"
     && not (Extra.glob_match "/repo/*/secret?.txt" "/repo/a/b/secret1.txt")
     && not (Extra.glob_match "/repo/a**b" "/repo/a/x/b")
     && Extra.glob_match "/repo/a**b" "/repo/axb"
     && Extra.glob_is_valid "/repo/{a,b}/["
     && not (Extra.glob_is_valid "/repo/{a,}/x")
     && not (Extra.glob_is_valid "/repo/{a/b")
     && not (Extra.glob_is_valid "/repo/[z-a]")
     && not (Extra.glob_is_valid "/repo/\\"));
  (* fix round 9: shlex double-quote fallback, PathUri
     qualification, env:// display paths *)
  check "shlex quote + path qualification + display"
    (let module B = Codex_protocol.Codex_app_server_item_builders in
     B.shlex_join [ "echo"; "quote'case"; "two words"; ""; "a@b" ]
     = "echo \"quote'case\" 'two words' '' a@b"
     && B.shlex_join [ "echo"; "a'\"$`\\b" ]
        = "echo \"a'\\\"\"'$`'\"\\\\b\""
     && B.path_uri_join "file:///repo/work" "src/../lib/x.ml"
        = Some "/repo/work/lib/x.ml"
     && B.path_uri_join "/repo/work" "/abs/x.ml" = Some "/abs/x.ml"
     && B.path_uri_join "env://local/repo" "x.ml" = None
     &&
     let environment_cwd =
       J.obj
         [ ("environment_id", J.some (J.String "local"));
           ("path", J.some (J.String "file:///repo/work")) ]
     in
     B.qualify_path (Some environment_cwd) "src/x.ml"
     = Some "env://local/repo/work/src/x.ml"
     && B.qualify_path (Some environment_cwd) "src/"
        = None (* directory spelling *)
     &&
     let change =
       J.obj
         [ ("path", J.some (J.String "src/x.ml"));
           ( "pathUri",
             J.some (J.String "env://local/repo/work/src/x.ml") );
           ( "kind",
             J.some
               (J.obj
                  [ ("type", J.some (J.String "update"));
                    ("movePath", J.some (J.String "src/y.ml"));
                    ( "movePathUri",
                      J.some
                        (J.String "env://remote-1/repo/work/src/y.ml") )
                  ]) );
           ("diff", J.some (J.String "diff")) ]
     in
     B.file_update_change_display_label change (Some "/repo/work")
     = "src/x.ml \xe2\x86\x92 env://remote-1/repo/work/src/y.ml");
  (* fix round 9: WHATWG web_url gate + normalization *)
  check "web url normalization + credentials gate"
    (let module M = Codex_protocol.Codex_turn_metadata_extractors_mcp in
     M.web_url "HTTPS://Example.COM:443/a/../b?x=1#frag"
     = Some "https://example.com/b?x=1#frag"
     && M.web_url "http://@example.com" = Some "http://example.com/"
     && M.web_url "http://user@example.com" = None
     && M.web_url "http://:pass@example.com" = None
     && M.web_url "http://example.com:99999/" = None
     && M.web_url "http://0x7f.1/a" = Some "http://127.0.0.1/a"
     && M.web_url "http://[0:0:0:0:0:0:0:1]/"
        = Some "http://[::1]/"
     && M.web_url "https:\\\\example.com\\a\\b"
        = Some "https://example.com/a/b"
     && M.web_url " https://example.com/a\tb "
        = Some "https://example.com/ab"
     && M.web_url "https://m\xc3\xbcnchen.example/"
        = Some "https://xn--mnchen-3ya.example/"
     && M.url_has_credentials_or_data "data:text/plain,hi"
     && M.url_has_credentials_or_data "https://user@example.com/"
     && not (M.url_has_credentials_or_data "https://@example.com/")
     && not (M.url_has_credentials_or_data "mailto:a@example.com"));
  (* fix round 9: client_metadata + world_state supply *)
  check "client metadata + world state entry"
    (Entry.client_metadata_entry ~installation_id:"inst"
       ~originator:"codex_cli_rs" ~session_id:"sess"
       ~thread_id:"thread" ~window_id:"win"
       ~turn_id:(Some "turn") ~subagent_header:None
       ~parent_thread_id:None ~parent_turn_id:None
       ~root_turn_id:(Some "turn") ~turn_metadata_json:None
     = [ ("x-codex-installation-id", "inst");
         ("originator", "codex_cli_rs");
         ("session_id", "sess");
         ("thread_id", "thread");
         ("x-codex-window-id", "win");
         ("turn_id", "turn");
         ("root_turn_id", "turn") ]
     &&
     let world =
       Entry.world_state_item_entry ~full:true
         [ ("model", J.String "gpt-mock") ]
     in
     world.Proto.full
     && List.mem_assoc "apps_instructions" world.Proto.state
     && List.mem_assoc "model" world.Proto.state
     && List.map fst world.Proto.state
        = List.sort String.compare (List.map fst world.Proto.state));
  (* fix round 9 audit flips: utils/string + json-equality
     bodies are exact transcriptions; upstream test
     vectors pin them *)
  check "string utils + json equality vectors"
    (let module U = Codex_protocol.Codex_output_truncation_utils in
     U.find_uuids
       "x 00112233-4455-6677-8899-aabbccddeeff-k y \
        12345678-90ab-cdef-0123-456789abcdef"
     = [ "00112233-4455-6677-8899-aabbccddeeff";
         "12345678-90ab-cdef-0123-456789abcdef" ]
     && U.sanitize_metric_tag_value "///" = "unspecified"
     && U.sanitize_metric_tag_value "bad value!" = "bad_value"
     && U.normalize_markdown_hash_location_suffix "#L10C5-L12"
        = Some ":10:5-12"
     && U.json_equivalent "{\"a\":1,\"b\":[1.0,2e0]}"
          "{ \"b\" : [ 1 , 2.00 ] , \"a\" : 1.000 }"
     && not (U.json_equivalent "-0" "0")
     && not
          (U.json_equivalent "{\"a\":1,\"a\":2}" "{\"a\":2,\"a\":1}")
     && U.json_equivalent "{\"a\":1,\"a\":2}" "{\"a\":1,\"a\":2}");
  check "extension sleep legacy keep kind"
    (let module Policy =
       Codex_protocol.Codex_rollout_persistence_policy
     in
     let ev kind =
       J.obj
         [ ("type", J.some (J.String "item_completed"));
           ( "item",
             J.some
               (J.obj
                  [ ("type", J.some (J.String "Extension"));
                    ("kind", J.some (J.String kind));
                    ("id", J.some (J.String "sleep-1"));
                    ("durationMs", J.some (J.int64 1000L)) ]) ) ]
     in
     Policy.persisted_event_msg (ev "clock.sleep") Policy.Legacy None
     <> None
     && Policy.persisted_event_msg (ev "web.search") Policy.Legacy None
        = None);
  check "request user input tool spec entry"
    (let module Spec =
       Codex_protocol.Codex_request_user_input_tool_spec
     in
     let spec =
       Spec.request_user_input_tool_spec_entry
         ~description:
           (Spec.request_user_input_tool_description_entry [ "Plan" ])
     in
     let text = J.to_string spec in
     contains text "\"name\":\"message_user\""
     && contains text "\"name\":\"request_user_input\""
     && contains text "only available in Plan mode"
     && contains text "\"additionalProperties\":false"
     && Spec.request_user_input_unavailable_message_entry
          ~mode_name:"Default" ~available_mode_names:[ "Plan" ]
        = Some "request_user_input is unavailable in Default mode");
  (* fix round 10: permissions materialize/share-target/
     grants/gitdir exactness, retained saved/source audit
     flip, error Debug rendering *)
  check "materialize project roots exact"
    (let module Aux = Codex_protocol.Codex_protocol_auxiliary_types in
     let module Census = Codex_protocol.Codex_pubfn_census_audit in
     Aux.project_roots_glob_pattern "**/*.env"
     = "codex-project-roots://**/*.env"
     && Census.home_relative_suffix "~" = Some ""
     && Census.home_relative_suffix "~/private" = Some "/private"
     && Census.home_relative_suffix "~someone/private" = None
     &&
     let policy =
       Models.fs_policy_restricted
         [ Models.fs_entry
             (Models.Fs_special
                (Models.Special_project_roots { subpath = None }))
             Models.Access_write;
           Models.fs_entry
             (Models.Fs_glob_pattern
                (Aux.project_roots_glob_pattern "**/*.env"))
             Models.Access_deny;
           Models.fs_entry
             (Models.Fs_special
                (Models.Special_project_roots
                   { subpath = Some "../escape" }))
             Models.Access_read ]
     in
     (match
        Codex_protocol.Codex_permissions_materialization.try_materialize_project_roots_with_roots [ "/ws" ] policy
      with
      | Some materialized ->
          List.map
            (fun (e : Models.file_system_sandbox_entry) ->
              (e.entry_path, e.entry_access))
            materialized.fs_entries
          = [ (Models.Fs_path "/ws", Models.Access_write);
              ( Models.Fs_glob_pattern "/ws/**/*.env",
                Models.Access_deny );
              (Models.Fs_path "/ws", Models.Access_deny) ]
      | None -> false)
     &&
     let home_deny =
       Models.fs_policy_restricted
         [ Models.fs_entry
             (Models.Fs_special
                (Models.Special_project_roots
                   { subpath = Some "~/private" }))
             Models.Access_deny;
           Models.fs_entry (Models.Fs_path "/ws") Models.Access_write ]
     in
     Codex_protocol.Codex_permissions_materialization.try_materialize_project_roots_with_roots [ "/ws" ] home_deny
     = None
     && Codex_protocol.Codex_permissions_materialization.materialize_project_roots_with_roots [ "/ws" ] home_deny
        = Models.fs_policy_restricted []
     &&
     let write_escape =
       Models.fs_policy_restricted
         [ Models.fs_entry
             (Models.Fs_special
                (Models.Special_project_roots
                   { subpath = Some "/etc" }))
             Models.Access_write ]
     in
     Codex_protocol.Codex_permissions_materialization.try_materialize_project_roots_with_roots [ "/ws" ]
       write_escape
     = None);
  check "share target + grants root write exact"
    (let module Q = Codex_protocol.Codex_permissions_policy_queries in
     Q.file_system_paths_share_target
       (Models.Fs_glob_pattern "/ws/**/*.env")
       (Models.Fs_glob_pattern "/ws/**/*.env")
     && Q.file_system_paths_share_target (Models.Fs_path "/tmp")
          (Models.Fs_special Models.Special_slash_tmp)
     && not
          (Q.file_system_paths_share_target
             (Models.Fs_special
                (Models.Special_inherited_metadata { source = "/ws" }))
             (Models.Fs_special
                (Models.Special_inherited_metadata { source = "/ws" })))
     && Q.grants_root_write
          [ Models.fs_entry (Models.Fs_special Models.Special_root)
              Models.Access_write;
            Models.fs_entry (Models.Fs_path "/ws") Models.Access_deny ]
     && not
          (Q.grants_root_write
             [ Models.fs_entry (Models.Fs_special Models.Special_root)
                 Models.Access_write;
               Models.fs_entry (Models.Fs_path "/") Models.Access_deny ])
     && Q.grants_root_write
          [ Models.fs_entry
              (Models.Fs_path "env://host/")
              Models.Access_write;
            Models.fs_entry (Models.Fs_special Models.Special_root)
              Models.Access_deny ]);
  check "gitdir pointer absolutize"
    (let module Q = Codex_protocol.Codex_permissions_policy_queries in
     let probe : Q.metadata_probe =
       { probe_is_dir = (fun _ -> false);
         probe_is_file = (fun _ -> true);
         probe_exists = (fun _ -> true);
         probe_read_file =
           (fun _ -> Ok "gitdir: ../.git/modules/sub\n") }
     in
     Q.read_gitdir_pointer probe "/ws/sub/.git"
     = Ok (Some "/ws/.git/modules/sub"));
  check "retained saved + source identity"
    (let module Census = Codex_protocol.Codex_pubfn_census_audit in
     let settings thread_id retention =
       J.obj
         [ ("type", J.some (J.String "event_msg"));
           ( "payload",
             J.some
               (J.obj
                  [ ("type", J.some (J.String "thread_settings_applied"));
                    ("thread_id", J.some (J.String thread_id));
                    ( "thread_settings",
                      J.some
                        (J.obj
                           [ ( "guardian_retention",
                               match retention with
                               | None -> J.some J.Null
                               | Some bytes ->
                                   J.some
                                     (J.obj
                                        [ ( "assistant_record_bytes",
                                            J.some (J.int64 bytes) );
                                          ( "user_record_bytes",
                                            J.some J.Null ) ]) ) ]) )
                  ]) ) ]
     in
     let compacted thread_id bytes =
       J.obj
         [ ("type", J.some (J.String "compacted"));
           ( "payload",
             J.some
               (J.obj
                  [ ( "retained_context",
                      J.some
                        (J.obj
                           [ ( "message_retention",
                               J.some
                                 (J.obj
                                    [ ("thread_id", J.some (J.String thread_id));
                                      ( "assistant_record_bytes",
                                        J.some (J.int64 bytes) );
                                      ("user_record_bytes", J.some J.Null)
                                    ]) ) ]) ) ]) ) ]
     in
     (match
        Census.message_retention_saved
          [ compacted "t1" 10L; settings "t1" (Some 20L) ] "t1"
      with
      | Some r -> r.Hist.retention_policy.assistant_record_bytes = Some 20
      | None -> false)
     && Census.message_retention_saved
          [ compacted "t1" 10L; settings "t1" None ] "t1"
        = None
     && (match
           Census.message_retention_saved
             [ settings "other" (Some 30L); compacted "t1" 10L ] "t1"
         with
         | Some r ->
             r.Hist.retention_policy.assistant_record_bytes = Some 10
         | None -> false)
     &&
     let message : Hist.retained_user_message =
       { rum_turn_id = "turn-1"; rum_message_id = Some "msg-1";
         rum_text = "hi"; rum_complete = true;
         rum_origin = Hist.Origin_user; rum_phase = None }
     in
     let ctx =
       { Hist.retained_context_default with
         Hist.rc_user_messages =
           [ { Hist.ord_revision =
               Some
                 (Codex_protocol.Codex_event_payloads.Item_id_text
                    "rev-1");
               ord_inherited = false; ord_order = 0L;
               ord_value = message } ] }
     in
     (match Census.retained_context_source ctx (Census.Entry_user message) with
      | Some source ->
          source.Hist.source_message_id = "msg-1"
          && source.Hist.source_revision
          = Codex_protocol.Codex_event_payloads.Item_id_text "rev-1"
      | None -> false)
     && Census.retained_context_source ctx
          (Census.Entry_user { message with rum_text = "copy" })
        = None
     && Census.retained_context_source ctx Census.Entry_verified_answer
        = None);
  check "error debug rendering"
    (let module Census = Codex_protocol.Codex_pubfn_census_audit in
     Census.codex_err_debug ~now:0.0 Census.err_turn_aborted
     = "TurnAborted"
     && Census.codex_err_debug ~now:0.0
          (Census.err_invalid_request "bad \"req\"\n")
        = "InvalidRequest(\"bad \\\"req\\\"\\n\")"
     && Census.codex_err_debug ~now:0.0
          (Census.err_invalid_image_request ())
        = "InvalidImageRequest()"
     && Census.codex_err_debug ~now:0.0 (Census.err_stream "boom")
        = "Stream(\"boom\", None)");
  check "request input id stamping entry"
    (let module Assembly =
       Codex_protocol.Codex_request_input_assembly
     in
     let input =
       [ J.obj
           [ ("type", J.some (J.String "message"));
             ("role", J.some (J.String "developer"));
             ("content", J.some (J.Array [])) ];
         J.obj
           [ ("type", J.some (J.String "message"));
             ("id", J.some (J.String "msg_keep"));
             ("role", J.some (J.String "user"));
             ("content", J.some (J.Array [])) ];
         J.obj [ ("type", J.some (J.String "function_call_output")) ] ]
     in
     match Assembly.stamp_request_input_ids_entry input with
     | [ first; second; third ] ->
         (match J.opt_string first "id" with
          | Some id ->
              String.length id = 40 && String.sub id 0 4 = "msg_"
          | None -> false)
         && J.opt_string second "id" = Some "msg_keep"
         && (match J.opt_string third "id" with
             | Some id -> String.sub id 0 4 = "fco_"
             | None -> false)
     | _ -> false);
  check "request tools assembly entry"
    (let module Assembly = Codex_protocol.Codex_request_input_assembly in
     let exec_tool =
       J.obj
         [ ("type", J.some (J.String "function"));
           ("name", J.some (J.String "exec_command")) ]
     in
     let assembled =
       Assembly.assemble_request_tools_entry ~enabled:true
         ~description:"Ask." [ exec_tool ]
     in
     Assembly.request_tool_names_entry assembled
     = [ "exec_command"; "message_user.request_user_input" ]
     && Assembly.assemble_request_tools_entry ~enabled:true
          ~description:"Ask." assembled
        = assembled
     && Assembly.assemble_request_tools_entry ~enabled:false
          ~description:"Ask." [ exec_tool ]
        = [ exec_tool ]
     && (let flat =
           J.obj
             [ ("type", J.some (J.String "function"));
               ("name", J.some (J.String "request_user_input")) ]
         in
         Assembly.assemble_request_tools_entry ~enabled:true
           ~description:"Ask." [ flat ]
         = [ flat ]));
  check "rfc3339 chrono offset seconds"
    (let module M = Codex_protocol.Codex_turn_metadata_extractors_mcp in
     M.rfc3339_valid "2026-12-24T10:00:00+05:30:15"
     && M.rfc3339_valid "2026-12-24T10:00:00.123456789012-23:59:59"
     && not (M.rfc3339_valid "2026-12-24T10:00:00+24:00:00")
     && not (M.rfc3339_valid "2026-12-24T10:00:00+05:60")
     && not (M.rfc3339_valid "2026-12-24T10:00:00+05:30:60")
     && not (M.rfc3339_valid "2026-02-29T10:00:00Z")
     && M.rfc3339_valid "2024-02-29T10:00:00Z");
  check "template parse render exact"
    (let module C =
       Codex_protocol.Codex_permissions_instructions_composition
     in
     C.template_render_source
       "literal open: {{{{, literal close: }}}}, value: {{ name }}"
       [ ("name", "Codex") ]
     = Ok "literal open: {{, literal close: }}, value: Codex"
     && C.template_render_source "Hello, {{   }}." []
        = Error "template placeholder at byte 7 is empty"
     && C.template_render_source "Hello, }} world." []
        = Error "template contains an unmatched `}}` at byte 7"
     && C.template_render_source "Hello, {{ outer {{ inner }} }}." []
        = Error
            "template placeholder starting at byte 7 contains a nested `{{`"
     && C.template_render_source "{{ b }} {{ a }}" [ ("a", "1") ]
        = Error "template placeholder `b` is missing a value"
     && C.template_render_source "{{ a }}"
          [ ("a", "1"); ("a", "2") ]
        = Error "template value `a` was provided more than once"
     && C.template_render_source "{{ a }}"
          [ ("a", "1"); ("unused", "x") ]
        = Error "template value `unused` is not used by this template");
  check "ryu float exact digits"
    (let render f =
       match J.float f with J.Number s -> s | _ -> "null"
     in
     render 0.1 = "0.1"
     && render 100.0 = "100.0"
     && render 1e16 = "1e16"
     && render 1e15 = "1000000000000000.0"
     && render 0.0001 = "0.0001"
     && render 0.00001 = "1e-5"
     && render 5e-324 = "5e-324"
     && render 1.7976931348623157e308 = "1.7976931348623157e308"
     && render 2.2250738585072014e-308 = "2.2250738585072014e-308"
     && render (-0.0) = "-0.0"
     && render 123456789.123456789 = "123456789.12345679");
  check "turn record defaults entry"
    (let module D = Codex_protocol.Codex_turn_record_defaults in
     let context =
       { Proto.turn_id = Some "t"; root_turn_id = Some "t";
         direct_only_tool_namespaces = None;
         disabled_plugin_ids = None; cwd = "/tmp/work";
         approval_policy = Cfg.Never; approvals_reviewer = None;
         permission_profile = None; legacy_sandbox_policy = None;
         active_permission_profile = None; model = "gpt-mock";
         comp_hash = None; collaboration_mode = None;
         multi_agent_version = None; realtime_active = None;
         cyber_access_program = None; effort = None;
         summary = None }
     in
     let filled = D.fill_turn_context_defaults context in
     filled.Proto.summary = Some Cfg.Summary_none
     && filled.Proto.approvals_reviewer = Some Cfg.Reviewer_user
     && filled.Proto.disabled_plugin_ids = Some []
     && (D.fill_turn_context_defaults
           { context with Proto.summary = Some Cfg.Summary_auto })
          .Proto.summary
        = Some Cfg.Summary_auto
     && (match
           D.fill_token_count_defaults
             ~model_context_window:(Some 258400L)
             (Some
                ( Some
                    { Proto.total_token_usage =
                        Proto.token_usage_default;
                      last_token_usage = Proto.token_usage_default;
                      last_usage_includes_reasoning = None;
                      model_context_window = None },
                  Some
                    { D.default_rate_limit_snapshot_entry with
                      Proto.limit_id = None } ))
         with
         | Some (Some info, Some snapshot) ->
             info.Proto.model_context_window = Some 258400L
             && snapshot.Proto.limit_id = Some "codex"
         | _ -> false)
     && D.default_rate_limit_snapshot_entry.Proto.limit_id
        = Some "codex");
  check "generate export path + prettier invoke entry"
    (Entry.validated_export_path "v2//./Thread.ts"
     = Ok "v2/Thread.ts"
     && Entry.validated_export_path "./Thread.ts"
        = Error "invalid precomputed export path: ./Thread.ts"
     && Entry.validated_export_path "v2/../Thread.ts"
        = Error "invalid precomputed export path: v2/../Thread.ts"
     && Entry.validated_export_path "/Thread.ts"
        = Error "invalid precomputed export path: /Thread.ts"
     && (match
           Entry.generate_ts_default_entry
             ~out_dir:(Filename.concat tmp "gen-prettier-missing")
             ~experimental:false
             ~prettier:(Some "/nonexistent/prettier-bin")
         with
         | Error message ->
             String.length message > 26
             && String.sub message 0 26
                = "Failed to invoke Prettier "
         | Ok _ -> false));
  check "generate dispatch entry"
    (Entry.generate_dispatch_entry ~kind:"generate-bogus"
       ~out_dir:(Filename.concat tmp "gen-bogus")
       ~experimental:false ~prettier:None
     = Error "unknown generate kind: generate-bogus"
     && (match
           Entry.generate_dispatch_entry
             ~kind:"generate-internal-json-schema"
             ~out_dir:(Filename.concat tmp "gen-internal")
             ~experimental:false ~prettier:None
         with
         | Ok count -> count >= 1
         | Error _ -> false));
  (let initial_thread_id = Ids.Thread_id.new_id () in
   let initial_meta =
     { meta with
       Proto.id = initial_thread_id;
       session_id = initial_thread_id }
   in
   match
     Entry.recorder_create ~codex_home:tmp
       ~thread_id:initial_thread_id
       ~meta_line:{ Proto.meta = initial_meta; git = None }
       ~ephemeral:false
       ~base_instructions_text:"You are Codex." ()
   with
   | Error e -> check ("initial recorder_create: " ^ e) false
   | Ok recorder ->
       let prompt_item =
         Models.Message
           { encrypted_content = None; status = None; id = None;
             role = "user";
             content = [ Models.Input_text { text = "initial prompt" } ];
             phase = None; passthrough = None }
       in
       let inputs =
         { Entry.turn_record_inputs_empty with
           Entry.turn_started =
             Some
               { Proto.turn_id = "turn-initial";
                 client_turn_id = None;
                 root_turn_id = Some "turn-initial";
                 trace_id = None; started_at = Some 1798076786L;
                 model_context_window = Some 258400L;
                 collaboration_mode_kind = Cfg.Mode_default;
                 turn_attribution = None };
           turn_complete =
             Some
               { Proto.root_turn_id = Some "turn-initial";
                 turn_id = "turn-initial"; client_turn_id = None;
                 last_agent_message = None; error = None;
                 started_at = Some 1798076786L;
                 completed_at = Some 1798076787L;
                 duration_ms = Some 1000L;
                 time_to_first_token_ms = None } }
       in
       (match
          Entry.record_turn_with_initial_entry recorder
            ~turn_id:"turn-initial"
            ~developer_sections:
              [ Entry.skills_instructions_section "skills text";
                Entry.permissions_instructions_section "perms text" ]
            ~environment_context:
              (Some
                 (Entry.environment_context_text_entry ~cwd:"/tmp/work"
                    ~shell:"bash" ~current_date:"2026-12-24"
                    ~timezone:"Asia/Shanghai" ~filesystem_text:None))
            ~prompt_items:[ prompt_item ]
            ~world_sections:(Some [ ("model", J.String "gpt-mock") ])
            inputs
        with
        | Ok () -> ()
        | Error e -> check ("record_turn_with_initial: " ^ e) false);
       Entry.recorder_close recorder;
       let lines, _ =
         Rollout.read_rollout_lines (Entry.recorder_path recorder)
       in
       let shapes =
         List.map
           (fun line ->
             match line.Rollout.item with
             | Rollout.Item_event_msg { event; _ } ->
                 "event:"
                 ^ (match
                      J.opt_string (Proto.event_msg_to_json event)
                        "type"
                    with
                    | Some t -> t
                    | None -> "?")
             | item -> Rollout.rollout_item_type item)
           lines
       in
       check "rollout initial block sequence entry"
         (shapes
          = [ "session_meta"; "event:task_started"; "response_item";
              "response_item"; "world_state"; "response_item";
              "event:item_completed"; "event:task_complete" ]));
  (* Fix round 13: serde_json error wording/positions,
     oracle-verified via exec --output-schema (#19/#71/#360). *)
  (let cases =
     [ ("", "EOF while parsing a value at line 1 column 0");
       ("x", "expected value at line 1 column 1");
       ("{", "EOF while parsing an object at line 1 column 1");
       ("[1,", "EOF while parsing a value at line 1 column 3");
       ("[1,]", "trailing comma at line 1 column 4");
       ("{\"a\":1,}", "trailing comma at line 1 column 8");
       ("{\"a\":1,", "EOF while parsing a value at line 1 column 7");
       ("{\"a\"}", "expected `:` at line 1 column 5");
       ( "{\"a\":1 \"b\":2}",
         "expected `,` or `}` at line 1 column 8" );
       ("[1 2]", "expected `,` or `]` at line 1 column 4");
       ("1 2", "trailing characters at line 1 column 3");
       ("01", "invalid number at line 1 column 2");
       ("1.", "EOF while parsing a value at line 1 column 2");
       ("1.x", "invalid number at line 1 column 3");
       ("-", "EOF while parsing a value at line 1 column 1");
       ("-x", "invalid number at line 1 column 2");
       ("1e", "EOF while parsing a value at line 1 column 2");
       ("tru", "EOF while parsing a value at line 1 column 3");
       ("tx", "expected ident at line 1 column 2");
       ("nulL", "expected ident at line 1 column 4");
       ("\"abc", "EOF while parsing a string at line 1 column 4");
       ("\"\\x\"", "invalid escape at line 1 column 3");
       ( "\"a\001b\"",
         "control character (\\u0000-\\u001F) found while parsing \
          a string at line 1 column 3" );
       ( "\"\\ud800\"",
         "unexpected end of hex escape at line 1 column 8" );
       ( "\"\\udc00\"",
         "lone leading surrogate in hex escape at line 1 column 7" );
       ( "\"\\ud800\\u0041\"",
         "lone leading surrogate in hex escape at line 1 column 13" );
       ("\"\\u00G0\"", "invalid escape at line 1 column 7");
       ("\"\\u12\"", "EOF while parsing a string at line 1 column 6");
       ("{]", "key must be a string at line 1 column 2");
       ("[,]", "expected value at line 1 column 2");
       ( "[\n1,\n2 3]",
         "expected `,` or `]` at line 3 column 3" );
       ( String.make 128 '[' ^ String.make 128 ']',
         "recursion limit exceeded at line 1 column 128" ) ]
   in
   check "serde_json error positions exact (oracle vectors)"
     (List.for_all
        (fun (input, expected) ->
          J.of_string_result input = Error expected)
        cases);
   check "serde_json arbitrary_precision numbers preserved"
     (J.of_string_result "1e999" = Ok (J.Number "1e999")
      && J.of_string_result "-0" = Ok (J.Number "-0")
      && J.of_string_result (String.make 127 '[' ^ "1"
                             ^ String.make 127 ']')
         <> Error "recursion limit exceeded at line 1 column 128");
   let module G = Codex_protocol.Codex_export_goldens_number_rendering in
   check "serde Value dedup last-wins first position"
     (match G.serde_parse_strict "{\"a\":1,\"b\":2,\"a\":3}" with
      | Ok value -> J.to_string value = "{\"a\":3,\"b\":2}"
      | Error _ -> false));
  (* Fix round 13: Thread compat turns decode (#92). *)
  (let module M = Codex_protocol.Codex_thread_data_realtime_mappers in
   let thread_json =
     J.of_string
       "{\"id\":\"t1\",\"extra\":null,\"sessionId\":\"s1\",\
        \"forkedFromId\":null,\"attachedToThreadId\":null,\
        \"parentThreadId\":null,\"preview\":\"hi\",\
        \"ephemeral\":false,\"modelProvider\":\"openai\",\
        \"model\":null,\"reasoningEffort\":null,\"createdAt\":10,\
        \"updatedAt\":11,\"recencyAt\":null,\
        \"status\":{\"type\":\"idle\"},\"path\":null,\
        \"cwd\":\"/tmp\",\"cliVersion\":\"0.1\",\
        \"originator\":null,\"source\":\"cli\",\
        \"canAcceptDirectInput\":null,\"threadSource\":null,\
        \"agentNickname\":null,\"agentRole\":null,\"gitInfo\":null,\
        \"name\":null,\"daybreakEnabled\":null,\
        \"daybreakProgramPropagationEnrolled\":null,\
        \"turns\":[{\"id\":\"turn1\",\"clientTurnId\":null,\
        \"rootTurnId\":\"turn1\",\"items\":[{\"type\":\"userMessage\",\
        \"id\":\"i1\",\"content\":[]}],\"status\":\"completed\",\"error\":null,\
        \"startedAt\":10,\"completedAt\":11,\"durationMs\":1000}]}"
   in
   check "thread compat decoder decodes turns"
     (match M.thread_of_json_compat thread_json with
      | Ok thread ->
          List.length thread.M.th_turns = 1
          && (List.hd thread.M.th_turns).M.tu_id = "turn1"
          && (List.hd thread.M.th_turns).M.tu_items_view = M.Full
          && thread.M.th_history_mode = Proto.History_legacy
      | Error _ -> false);
   check "thread compat decoder requires turns"
     (match
        M.thread_of_json_compat
          (J.Object
             [ ("id", J.String "t1"); ("extra", J.Null);
               ("sessionId", J.String "s1") ])
      with
      | Error _ -> true
      | Ok _ -> false));
  (* Fix round 13: token_count default snapshot + ttft (#355/#359). *)
  (let module D = Codex_protocol.Codex_turn_record_defaults in
   let info : Proto.token_usage_info =
     { Proto.total_token_usage =
         { Proto.input_tokens = 1L; cached_input_tokens = 0L;
           cache_write_input_tokens = 0L; output_tokens = 1L;
           reasoning_output_tokens = 0L; total_tokens = 2L };
       last_token_usage =
         { Proto.input_tokens = 1L; cached_input_tokens = 0L;
           cache_write_input_tokens = 0L; output_tokens = 1L;
           reasoning_output_tokens = 0L; total_tokens = 2L };
       model_context_window = None;
       last_usage_includes_reasoning = None }
   in
   check "token_count entry default snapshot + window cross-fill"
     (match
        D.token_count_entry ~model_context_window:(Some 258400L)
          ~info:(Some info) ~rate_limits:None
      with
      | Some (Some filled, Some snapshot) ->
          filled.Proto.model_context_window = Some 258400L
          && snapshot.Proto.limit_id = Some "codex"
      | _ -> false);
   let complete : Proto.turn_complete_event =
     { Proto.root_turn_id = Some "turn1"; turn_id = "turn1";
       client_turn_id = None; last_agent_message = None;
       error = None; started_at = Some 10L;
       completed_at = Some 11L; duration_ms = Some 1000L;
       time_to_first_token_ms = None }
   in
   check "turn_complete ttft fill saturating"
     ((D.fill_turn_complete_ttft_entry ~started_at_ms:(Some 10000L)
         ~first_token_at_ms:(Some 10420L) complete)
        .Proto.time_to_first_token_ms
      = Some 420L
      && (D.fill_turn_complete_ttft_entry
            ~started_at_ms:(Some 10000L)
            ~first_token_at_ms:(Some 9000L) complete)
           .Proto.time_to_first_token_ms
         = Some 0L
      && (D.fill_turn_complete_ttft_entry ~started_at_ms:None
            ~first_token_at_ms:(Some 10420L) complete)
           .Proto.time_to_first_token_ms
         = None));
  (* Fix round 14: protected-target host entries execute the
     decision logic on real symlinks (#167/#168/#170), and the
     exec turn supply records the full oracle sequence. *)
  (let module Facts =
     Codex_protocol.Codex_permissions_filesystem_facts
   in
   let module Protected =
     Codex_protocol.Codex_permissions_protected_targets
   in
   let module Enforcement =
     Codex_protocol.Codex_permissions_enforcement
   in
   let base =
     let f = Filename.temp_file "occx-proto14-" "" in
     Sys.remove f;
     Unix.mkdir f 0o755;
     match Facts.canonicalize f with Ok c -> c | Error _ -> f
   in
   let mkdir path = Unix.mkdir path 0o755 in
   let proj = base ^ "/proj" in
   let gitdir = base ^ "/gitdir" in
   mkdir proj;
   mkdir gitdir;
   mkdir (proj ^ "/sub");
   Unix.symlink "../../gitdir" (proj ^ "/sub/link");
   Unix.symlink "sub/link" (proj ^ "/.git");
   let root : Enforcement.writable_root =
     { Enforcement.wr_root = proj;
       wr_read_only_subpaths = [];
       wr_protected_entries = [];
       wr_protected_metadata_names = [ ".git" ] }
   in
   check "protect metadata symlink targets fold"
     (match
        Facts.protect_metadata_symlink_targets_entry [ root ]
          Protected.Preserve_mutable_roots (fun _ -> true) []
      with
      | Ok [ protected ] ->
          List.mem (proj ^ "/.git")
            protected.Enforcement.wr_read_only_subpaths
          && protected.Enforcement.wr_protected_entries
             = [ proj ^ "/sub/link" ]
      | _ -> false);
   mkdir (base ^ "/realdir");
   let oc = open_out (base ^ "/realdir/file") in
   close_out oc;
   Unix.symlink "../realdir" (proj ^ "/linkdir");
   Unix.symlink (base ^ "/realdir") (proj ^ "/abslink");
   check "resolve denied path keeps missing suffix"
     (Facts.resolve_denied_path_entry (proj ^ "/linkdir/missing/file")
      = Ok (base ^ "/realdir/missing/file")
      && Facts.resolve_denied_path_entry (proj ^ "/abslink/missing")
         = Ok (base ^ "/realdir/missing")
      && Facts.resolve_denied_path_entry (proj ^ "/linkdir/file")
         = Ok (base ^ "/realdir/file"));
   Unix.symlink "cycle-b" (proj ^ "/cycle-a");
   Unix.symlink "cycle-a" (proj ^ "/cycle-b");
   check "resolve denied path cycle errors"
     (match Facts.resolve_denied_path_entry (proj ^ "/cycle-a") with
      | Error msg -> contains msg "cyclic denied path"
      | Ok _ -> false);
   check "metadata link paths chain"
     (match Facts.metadata_link_paths_entry (proj ^ "/.git") with
      | Ok paths ->
          List.mem (proj ^ "/.git", Protected.Protection_subtree) paths
          && List.mem (proj ^ "/sub/link", Protected.Protection_entry)
               paths
          && List.mem (gitdir, Protected.Protection_subtree) paths
      | Error _ -> false);
   let ambient_root : Enforcement.writable_root =
     { Enforcement.wr_root = proj;
       wr_read_only_subpaths = [ proj ^ "/linkdir" ];
       wr_protected_entries = [];
       wr_protected_metadata_names = [ ".git" ] }
   in
   let ambient =
     Facts.protect_ambient_metadata_entry ambient_root
       Protected.Linux_mounts
   in
   check "protect ambient metadata linux fallback"
     (ambient.Enforcement.wr_read_only_subpaths = [ proj ]
      && ambient.Enforcement.wr_protected_metadata_names = []));
  (let module Supply = Codex_protocol.Codex_exec_turn_supply in
   let home =
     let f = Filename.temp_file "occx-proto14-home-" "" in
     Sys.remove f;
     Unix.mkdir f 0o755;
     f
   in
   let thread_id = Ids.Thread_id.new_id () in
   match
     Supply.exec_session_entry ~codex_home:home
       { Supply.session_thread_id = thread_id;
         session_cwd = home;
         session_model_provider = "openai";
         session_originator = "codex_exec";
         session_source = Proto.Source_exec;
         session_ephemeral = false;
         session_cli_version = "0.0.0";
         session_base_instructions_text = Some "base text" }
   with
   | Error _ -> check "exec supply session" false
   | Ok recorder ->
       let plan =
         Supply.prepare_exec_turn_entry
           { Supply.live_turn_id = "turn1";
             live_root_turn_id = None;
             live_client_turn_id = None;
             live_developer_sections =
               [ Entry.permissions_instructions_section "perms" ];
             live_environment_context =
               Some
                 (Entry.environment_context_text_entry ~cwd:home
                    ~shell:"bash" ~current_date:"2026-12-24"
                    ~timezone:"Asia/Shanghai" ~filesystem_text:None);
             live_prompt_items =
               [ Models.Message
                   { encrypted_content = None; status = None;
                     id = None; role = "user";
                     content =
                       [ Models.Input_text { text = "say hello" } ];
                     phase = None; passthrough = None } ];
             live_world_sections = Some [ ("model", J.String "m") ];
             live_cwd = home;
             live_model = "m";
             live_approval_policy = Cfg.On_request;
             live_permission_profile = None;
             live_legacy_sandbox_policy =
               Some (Cfg.Read_only { network_access = false });
             live_effort = None;
             live_approvals_reviewer = None;
             live_active_permission_profile = None;
             live_comp_hash = None;
             live_collaboration_mode = None;
             live_multi_agent_version = None;
             live_realtime_active = None;
             live_cyber_access_program = None;
             live_disabled_plugin_ids = None;
             live_direct_only_tool_namespaces = None;
             live_model_context_window = Some 258400L;
             live_turn_trigger = Some "exec";
             live_started_at_ms = 10000L;
             live_request_tools = [];
             live_request_user_input_enabled = true;
             live_request_user_input_description = "desc" }
       in
       check "exec supply request input ids and tools"
         (List.length plan.Supply.plan_request_input = 3
          && List.for_all
               (fun item -> J.find "id" item <> None)
               plan.Supply.plan_request_input
          && Codex_protocol.Codex_request_input_assembly
             .request_tool_names_entry plan.Supply.plan_request_tools
             = [ "message_user.request_user_input" ]);
       let usage : Proto.token_usage =
         { Proto.input_tokens = 1L; cached_input_tokens = 0L;
           cache_write_input_tokens = 0L; output_tokens = 1L;
           reasoning_output_tokens = 0L; total_tokens = 2L }
       in
       let recorded =
         Supply.record_exec_turn_entry recorder plan
           ~output_items:
             [ Models.Message
                 { encrypted_content = None; status = None; id = None;
                   role = "assistant";
                   content =
                     [ Models.Output_text
                         { text = "hi"; annotations = None;
                           logprobs = None } ];
                   phase = Some Models.Phase_final_answer;
                   passthrough = None } ]
           ~agent_text:"hi" ~usage:(Some usage)
           ~turn_token_usage:None ~thread_token_usage:None
           ~response_id:(Some "resp1") ~completed_at_ms:11000L
           ~first_token_at_ms:(Some 10420L)
       in
       let path = Entry.recorder_path recorder in
       ignore (Entry.recorder_close recorder);
       let contents =
         let ic = open_in_bin path in
         let buf = Buffer.create 4096 in
         (try
            while true do
              Buffer.add_channel buf ic 4096
            done
          with End_of_file -> ());
         close_in ic;
         Buffer.contents buf
       in
       check "exec supply rollout sequence shapes"
         (recorded = Ok ()
          && contains contents "\"base_instructions\":{\"text\":\"base text\""
          && contains contents "\"turn_trigger\":\"exec\""
          && contains contents "world_state"
          && contains contents "thread_settings_applied"
          && contains contents "\"model_context_window\":258400"
          && contains contents "\"time_to_first_token_ms\":420"));
  (* Fix round 14: read-deny matcher construction composition
     (#225): relative deny globs resolve against cwd, invalid
     globs fail strict, no denials means no matcher. *)
  (let module Enforcement =
     Codex_protocol.Codex_permissions_enforcement
   in
   let module Aux = Codex_protocol.Codex_protocol_auxiliary_types in
   let ctx : Aux.policy_context =
     { Aux.ctx_cwd = "/work";
       ctx_workspace_roots = [ "/work" ];
       ctx_user_home_dir = Some "/home/u";
       ctx_temporary_directories = Some [] }
   in
   let policy entries = Models.fs_policy_restricted entries in
   let deny_glob pattern =
     Models.fs_entry (Models.Fs_glob_pattern pattern) Models.Access_deny
   in
   check "read deny matcher relative glob resolves against cwd"
     (match
        Enforcement.try_new_read_deny_matcher_with_context ctx
          (policy [ deny_glob "secret/**"; deny_glob "~/private/**" ])
      with
      | Ok (Some matcher) ->
          Aux.read_deny_matcher_matches matcher "/work/secret/key"
          && Aux.read_deny_matcher_matches matcher "/home/u/private/key"
          && not (Aux.read_deny_matcher_matches matcher "/work/open/key")
      | _ -> false);
   check "read deny matcher invalid glob strict error"
     (match
        Enforcement.try_new_read_deny_matcher_with_context ctx
          (policy [ deny_glob "{,b}/**" ])
      with
      | Error msg -> contains msg "invalid deny-read glob pattern"
      | Ok _ -> false);
   check "read deny matcher absent without denials"
     (Enforcement.try_new_read_deny_matcher_with_context ctx
        (policy
           [ Models.fs_entry (Models.Fs_path "/work") Models.Access_read ])
      = Ok None));
  (* Fix round 15 pinned cases (lion: pin before fix).
     Cluster A request/rollout supply: assign_missing_item_id
     replaces null/empty ids (session/mod.rs is_none_or
     empty); world_state state is a BTreeMap (duplicate
     section keys last-wins, one entry); prepare plan
     turn_context is the persisted context_item_with_mode
     shape (permission_profile required, reviewer/disabled/
     summary/multi-agent/realtime present). *)
  (let module Assembly =
     Codex_protocol.Codex_request_input_assembly
   in
   let stamped =
     Assembly.stamp_request_input_ids_entry
       [ J.Object
           [ ("type", J.String "message"); ("id", J.Null);
             ("role", J.String "user") ];
         J.Object
           [ ("type", J.String "function_call");
             ("id", J.String ""); ("name", J.String "f") ];
         J.Object
           [ ("type", J.String "message");
             ("id", J.String "msg_keep"); ("role", J.String "user") ];
         J.Object [ ("type", J.String "configuration_update") ] ]
   in
   let id_of item = J.opt_string item "id" in
   check "stamp replaces null and empty ids"
     (match stamped with
      | [ a; b; c; d ] ->
          (match (id_of a, id_of b) with
           | Some x, Some y ->
               contains x "msg_" && contains y "fc_"
           | _ -> false)
          && id_of c = Some "msg_keep"
          && J.find "id" d = None
      | _ -> false);
   let world =
     Entry.world_state_item_entry ~full:true
       [ ("model", J.String "a"); ("model", J.String "b") ]
   in
   check "world state duplicate section last wins"
     (List.filter (fun (k, _) -> k = "model") world.Proto.state
      = [ ("model", J.String "b") ]));
  (let module Supply = Codex_protocol.Codex_exec_turn_supply in
   let plan =
     Supply.prepare_exec_turn_entry
       { Supply.live_turn_id = "turn1";
         live_root_turn_id = None;
         live_client_turn_id = None;
         live_developer_sections = [];
         live_environment_context = None;
         live_prompt_items = [];
         live_world_sections = None;
         live_cwd = "/work";
         live_model = "m";
         live_approval_policy = Cfg.On_request;
         live_permission_profile = None;
         live_legacy_sandbox_policy =
           Some (Cfg.Read_only { network_access = false });
         live_effort = None;
             live_approvals_reviewer = None;
             live_active_permission_profile = None;
             live_comp_hash = None;
             live_collaboration_mode = None;
             live_multi_agent_version = None;
             live_realtime_active = None;
             live_cyber_access_program = None;
             live_disabled_plugin_ids = None;
             live_direct_only_tool_namespaces = None;
         live_model_context_window = None;
         live_turn_trigger = Some "exec";
         live_started_at_ms = 10000L;
         live_request_tools = [];
         live_request_user_input_enabled = false;
         live_request_user_input_description = "" }
   in
   let context = plan.Supply.plan_turn_context in
   (* record: empty output items with agent text still
      persists the assistant message; cumulative turn/thread
      usage distinct from per-response usage. *)
   let home2 =
     Filename.concat (Filename.get_temp_dir_name ())
       ("occx-r15-rec-" ^ string_of_int (Unix.getpid ()))
   in
   (try Unix.mkdir home2 0o755 with Unix.Unix_error _ -> ());
   (match
      Supply.exec_session_entry ~codex_home:home2
        { Supply.session_thread_id =
            "01900000-0000-7000-8000-0000000000aa";
          session_cwd = home2;
          session_model_provider = "mock";
          session_originator = "codex_cli_rs";
          session_source = Proto.Source_cli;
          session_ephemeral = false;
          session_cli_version = "0.0.0";
          session_base_instructions_text = Some "base" }
    with
    | Error _ -> check "exec record empty output agent item" false
    | Ok recorder ->
        let usage : Proto.token_usage =
          { Proto.input_tokens = 1L; cached_input_tokens = 0L;
            cache_write_input_tokens = 0L; output_tokens = 1L;
            reasoning_output_tokens = 0L; total_tokens = 2L }
        in
        let cumulative = { usage with Proto.total_tokens = 99L } in
        let recorded =
          Supply.record_exec_turn_entry recorder plan
            ~output_items:[] ~agent_text:"hi" ~usage:(Some usage)
            ~turn_token_usage:(Some cumulative)
            ~thread_token_usage:(Some cumulative)
            ~response_id:(Some "resp1") ~completed_at_ms:11000L
            ~first_token_at_ms:None
        in
        let path = Entry.recorder_path recorder in
        ignore (Entry.recorder_close recorder);
        let contents =
          let ic = open_in_bin path in
          let buf = Buffer.create 4096 in
          (try
             while true do
               Buffer.add_channel buf ic 4096
             done
           with End_of_file -> ());
          close_in ic;
          Buffer.contents buf
        in
        check "exec record empty output agent item"
          (recorded = Ok ()
           && contains contents "\"role\":\"assistant\""
           && contains contents "\"total_tokens\":99"));
   check "exec plan turn context persisted shape"
     (context.Proto.permission_profile <> None
      && context.Proto.approvals_reviewer = Some Cfg.Reviewer_user
      && context.Proto.disabled_plugin_ids = Some []
      && context.Proto.summary = Some Cfg.Summary_none
      && context.Proto.multi_agent_version
         = Some Proto.Multi_disabled
      && context.Proto.realtime_active = Some false));
  (* Cluster B protected/matcher: writable root
     read_only_subpaths are the existence-based
     default_read_only_subpaths (missing .git/.agents/.aws
     absent, .codex protected for the cwd root), while
     protected_metadata_names are matcher-based (every
     metadata name not writable); an explicit write entry
     for root/.git removes .git from both. *)
  (let module Enforcement =
     Codex_protocol.Codex_permissions_enforcement
   in
   let module Aux = Codex_protocol.Codex_protocol_auxiliary_types in
   let root =
     Filename.concat (Filename.get_temp_dir_name ())
       ("occx-r15-" ^ string_of_int (Unix.getpid ()))
   in
   (try Unix.mkdir root 0o755 with Unix.Unix_error _ -> ());
   let ctx : Aux.policy_context =
     { Aux.ctx_cwd = root;
       ctx_workspace_roots = [ root ];
       ctx_user_home_dir = Some "/home/u";
       ctx_temporary_directories = Some [] }
   in
   let resolve entries =
     match
       Enforcement.resolve_for_enforcement ctx
         (Models.fs_policy_restricted entries)
         Enforcement.Projection_native
     with
     | Ok resolved -> resolved.Enforcement.rfp_writable_roots
     | Error _ -> []
   in
   let write path =
     Models.fs_entry (Models.Fs_path path) Models.Access_write
   in
   check "writable root subpaths existence based names matcher"
     (match resolve [ write root ] with
      | [ r ] ->
          r.Enforcement.wr_read_only_subpaths
          = [ Filename.concat root ".codex" ]
          && r.Enforcement.wr_protected_metadata_names
             = [ ".git"; ".agents"; ".codex"; ".aws" ]
      | _ -> false);
   check "writable root explicit git write unprotects"
     (match
        resolve [ write root; write (Filename.concat root ".git") ]
      with
      | roots ->
          List.exists
            (fun r ->
              r.Enforcement.wr_root = root
              && not
                   (List.mem ".git"
                      r.Enforcement.wr_protected_metadata_names)
              && not
                   (List.mem (Filename.concat root ".git")
                      r.Enforcement.wr_read_only_subpaths))
            roots));
  (* Cluster C generate: prettier spawn errors classify
     ENOENT vs EACCES (directory / non-executable file)
     with upstream anyhow context + io error wording;
     parent creation failure is Failed to create, not
     Failed to write. *)
  (let base =
     Filename.concat (Filename.get_temp_dir_name ())
       ("occx-r15-gen-" ^ string_of_int (Unix.getpid ()))
   in
   (try Unix.mkdir base 0o755 with Unix.Unix_error _ -> ());
   let out_dir = Filename.concat base "out" in
   check "generate prettier directory is permission denied"
     (match
        Entry.generate_dispatch_entry ~kind:"generate-ts"
          ~out_dir ~experimental:false ~prettier:(Some base)
      with
      | Error msg ->
          contains msg "Failed to invoke Prettier at"
          && contains msg "Permission denied (os error 13)"
      | Ok _ -> false);
   let blocker = Filename.concat base "blocker" in
   let oc = open_out_bin blocker in
   output_string oc "x";
   close_out oc;
   check "generate parent creation error wording"
     (match
        Entry.generate_dispatch_entry ~kind:"generate-json-schema"
          ~out_dir:(Filename.concat blocker "out")
          ~experimental:false ~prettier:None
      with
      | Error msg ->
          contains msg "Failed to create"
          && contains msg "Not a directory (os error 20)"
      | Ok _ -> false));
  (* Fix round 16 pinned cases (lion: pin before fix).
     Cluster A assemble/record: assign_missing_item_id and
     stamp_response_item_for_history apply to every
     id-carrying variant, not only messages (session/mod.rs
     assign_missing_item_id + stamp_response_item_for_history;
     models.rs set_create_time_if_missing eligible arms), so
     a replayed function_call_output prompt item and a
     function_call turn item gain fco_/fc_ ids plus
     turn_id/create_time passthrough, an assistant item
     with an empty id is reallocated (never persisted as
     "id":""), plan request ids equal persisted initial
     ids, and create_time is the serde_json Number::from_f64
     Ryu shape (never %.6f integer-second padding).
     Cluster B generate IO: create_dir_all on an existing
     file is EEXIST under Failed to create (Rust
     DirBuilder), trim-phase read failure carries Failed
     to read + io wording instead of escaping, and
     io_error_display covers the full errno table. *)
  (let module Supply = Codex_protocol.Codex_exec_turn_supply in
   let module Projection =
     Codex_protocol.Codex_response_item_content_projection
   in
   let fco =
     Models.Function_call_output
       { id = Some ""; call_id = Some "call1"; name = None;
         namespace = None; output = Models.fco_from_text "out";
         passthrough = None }
   in
   let plan =
     Supply.prepare_exec_turn_entry
       { Supply.live_turn_id = "turn16";
         live_root_turn_id = None;
         live_client_turn_id = None;
         live_developer_sections = [];
         live_environment_context = None;
         live_prompt_items = [ fco ];
         live_world_sections = None;
         live_cwd = "/work";
         live_model = "m";
         live_approval_policy = Cfg.On_request;
         live_permission_profile = None;
         live_legacy_sandbox_policy =
           Some (Cfg.Read_only { network_access = false });
         live_effort = None;
         live_approvals_reviewer = None;
         live_active_permission_profile = None;
         live_comp_hash = None;
         live_collaboration_mode = None;
         live_multi_agent_version = None;
         live_realtime_active = None;
         live_cyber_access_program = None;
         live_disabled_plugin_ids = None;
         live_direct_only_tool_namespaces = None;
         live_model_context_window = None;
         live_turn_trigger = Some "exec";
         live_started_at_ms = 10000L;
         live_request_tools = [];
         live_request_user_input_enabled = false;
         live_request_user_input_description = "" }
   in
   let initial_id =
     match plan.Supply.plan_initial_items with
     | [ item ] -> Projection.id item
     | _ -> None
   in
   let request_id =
     match plan.Supply.plan_request_input with
     | [ item ] -> J.opt_string item "id"
     | _ -> None
   in
   let initial_pt =
     match plan.Supply.plan_initial_items with
     | [ item ] ->
         Projection.internal_chat_message_metadata_passthrough item
     | _ -> None
   in
   check "initial non-message item id turn create stamped"
     (match (initial_id, initial_pt) with
      | Some id, Some pt ->
          String.length id > 4 && String.sub id 0 4 = "fco_"
          && pt.Models.pt_turn_id = Some "turn16"
          && (match pt.Models.pt_create_time with
              | Some text ->
                  not
                    (String.length text >= 7
                     && String.sub text (String.length text - 7) 7
                        = ".000000")
              | None -> false)
      | _ -> false);
   check "plan request id equals persisted initial id"
     (initial_id <> None && initial_id = request_id);
   let home16 =
     Filename.concat (Filename.get_temp_dir_name ())
       ("occx-r16-rec-" ^ string_of_int (Unix.getpid ()))
   in
   (try Unix.mkdir home16 0o755 with Unix.Unix_error _ -> ());
   match
     Supply.exec_session_entry ~codex_home:home16
       { Supply.session_thread_id =
           "01900000-0000-7000-8000-0000000000bb";
         session_cwd = home16;
         session_model_provider = "mock";
         session_originator = "codex_cli_rs";
         session_source = Proto.Source_cli;
         session_ephemeral = false;
         session_cli_version = "0.0.0";
         session_base_instructions_text = Some "base" }
   with
   | Error _ -> check "record turn items assign missing ids" false
   | Ok recorder ->
       let recorded =
         Supply.record_exec_turn_entry recorder plan
           ~output_items:
             [ Models.Function_call
                 { encrypted_content = None; status = None;
                   id = None; name = "shell"; namespace = None;
                   arguments = "{}"; encrypted_function_args = None;
                   call_id = "call2"; passthrough = None };
               Models.Message
                 { encrypted_content = None; status = None;
                   id = Some ""; role = "assistant";
                   content =
                     [ Models.Output_text
                         { text = "hi"; annotations = None;
                           logprobs = None } ];
                   phase = Some Models.Phase_final_answer;
                   passthrough = None } ]
           ~agent_text:"hi" ~usage:None ~turn_token_usage:None
           ~thread_token_usage:None ~response_id:None
           ~completed_at_ms:11000L ~first_token_at_ms:None
       in
       let path = Entry.recorder_path recorder in
       ignore (Entry.recorder_close recorder);
       let contents =
         let ic = open_in_bin path in
         let buf = Buffer.create 4096 in
         (try
            while true do
              Buffer.add_channel buf ic 4096
            done
          with End_of_file -> ());
         close_in ic;
         Buffer.contents buf
       in
       check "record turn items assign missing ids"
         (recorded = Ok ()
          && contains contents "\"id\":\"fc_"
          && contains contents "\"id\":\"msg_"
          && not (contains contents "\"id\":\"\"")
          && contains contents "\"turn_id\":\"turn16\""));
  (let base =
     Filename.concat (Filename.get_temp_dir_name ())
       ("occx-r16-gen-" ^ string_of_int (Unix.getpid ()))
   in
   (try Unix.mkdir base 0o755 with Unix.Unix_error _ -> ());
   let blocker = Filename.concat base "blocker" in
   let oc = open_out_bin blocker in
   output_string oc "x";
   close_out oc;
   check "generate out dir existing file is create eexist"
     (match
        Entry.generate_dispatch_entry
          ~kind:"generate-json-schema" ~out_dir:blocker
          ~experimental:false ~prettier:None
      with
      | Error msg ->
          contains msg "Failed to create"
          && contains msg "File exists (os error 17)"
      | Ok _ -> false);
   let deleter = Filename.concat base "prettier-delete" in
   let oc = open_out_bin deleter in
   output_string oc "#!/bin/sh\nrm -f \"$4\"\n";
   close_out oc;
   Unix.chmod deleter 0o755;
   check "generate trim read failure wording"
     (match
        Entry.generate_dispatch_entry ~kind:"generate-ts"
          ~out_dir:(Filename.concat base "out")
          ~experimental:false ~prettier:(Some deleter)
      with
      | Error msg ->
          contains msg "Failed to read"
          && contains msg "(os error 2)"
      | Ok _ -> false);
   check "generate io error display full errno"
     (Codex_protocol.Codex_generate_export_io.io_error_display
        Unix.EMFILE
      = "Too many open files (os error 24)"));
  (* Cluster C modelled-byte audit (#49): absolute-path
     upstream vectors (absolutize.rs + lib.rs tests) plus
     the guard deserialize supply; the one ignored upstream
     test is a removed-cwd child harness, not semantics. *)
  (let module Facts =
     Codex_protocol.Codex_permissions_filesystem_facts
   in
   check "absolute path absolutize upstream vectors"
     (Facts.absolutize_from "/path/to/./123/../456" "/base"
      = "/path/to/456"
      && Facts.absolutize_from "./path/to/123" "/base"
         = "/base/path/to/123"
      && Facts.absolutize_from "../path/to/123" "/base/cwd"
         = "/base/path/to/123"
      && Facts.absolutize_from "../../path" "/" = "/path"
      && Facts.absolutize_from "" "/base/cwd" = "/base/cwd"
      && Facts.resolve_path_against_base "/abs/file" "/base"
         = "/abs/file");
   check "absolute path guard deserialize"
     (Facts.absolute_path_deserialize_entry "relative/path"
      = Error "AbsolutePathBuf deserialized without a base path"
      && Facts.with_absolute_path_guard "/base/cwd" (fun () ->
             Facts.absolute_path_deserialize_entry "../file.txt")
         = Ok "/base/file.txt"
      && Facts.with_absolute_path_guard "/base" (fun () ->
             Facts.absolute_path_deserialize_entry "/abs/../file")
         = Ok "/file"
      && Facts.absolute_path_deserialize_entry "/abs/../file"
         = Ok "/file");
   check "absolute path checked and home guard"
     ((match Facts.from_absolute_path_checked "relative/path" with
       | Error err ->
           err.Facts.io_kind = "InvalidInput"
           && err.Facts.io_message
              = "path is not absolute: relative/path"
       | Ok _ -> false)
      && Facts.with_home_directory "/home/tester" (fun () ->
             Facts.resolve_path_against_base "~/docs/../file" "/base")
         = "/home/tester/file"
      && Facts.absolute_join_literal "/base" "~/file"
         = "/base/~/file"));
  (* Upstream unit-test surface pins (fix round 16 redirect):
     semantic assertions from the selected protocol-priority
     subset, registered per case in
     codex_upstream_unit_test_registry. *)
  (let module P = Codex_protocol.Codex_event_payloads in
   let model_id =
     { P.mfi_salt = "item"; mfi_ordinal = 7L; mfi_value = 42L }
   in
   let generated = P.response_item_id_generated "msg" model_id in
   check "upstream id structured roundtrip prefixed"
     (P.response_item_id_as_str generated = "msg_item042"
      && J.to_string (P.response_item_id_to_json generated)
         = "{\"id\":\"msg_item042\",\"id_allocation\":{\"prefix\":\"msg\",\"salt\":\"item\",\"ordinal\":7,\"value\":42}}"
      && P.response_item_id_is_prefixed
           (P.Item_id_text "msg_test")
      && not (P.response_item_id_is_prefixed (P.Item_id_text "msg_"))
      && not (P.response_item_id_is_prefixed (P.Item_id_text "_test")));
   check "upstream raw item only accepts string id"
     (match
        Models.response_item_of_json
          (J.of_string
             "{\"type\":\"message\",\"role\":\"assistant\",\"content\":[],\"id\":{\"id\":\"msg_item042\",\"id_allocation\":{\"prefix\":\"msg\",\"salt\":\"item\",\"ordinal\":7,\"value\":42}}}")
      with
      | Error _ -> true
      | Ok _ -> false));
  (let event =
     Proto.request_user_input_event_of_json
       (J.of_string
          "{\"call_id\":\"call-1\",\"turn_id\":\"turn-1\",\"questions\":[{\"id\":\"q1\",\"header\":\"Confirm\",\"question\":\"Continue?\",\"options\":[{\"label\":\"Yes\",\"description\":\"Continue.\"}]}],\"autoResolutionMs\":60000,\"reply_id\":\"x\"}")
   in
   check "upstream request user input defaults reply skip"
     (event.Proto.is_blocking
      && event.Proto.reply_id = None
      && event.Proto.auto_resolution_ms = Some 60000L
      && not
           (contains
              (J.to_string
                 (J.obj
                    (Proto.request_user_input_event_fields
                       { event with Proto.reply_id = Some "live" })))
              "reply_id")));
  (let module Policy =
     Codex_protocol.Codex_rollout_persistence_policy
   in
   let persisted call =
     Policy.persisted_event_msg
       (J.Object
          [ ("type", J.String "item_completed");
            ("item", call) ])
       Policy.Paginated None
   in
   let item_of = function
     | Some ev -> J.find "item" ev
     | None -> None
   in
   let auth_call =
     J.of_string
       "{\"type\":\"McpToolCall\",\"id\":\"call\",\"server\":\"test\",\"tool\":\"update\",\"status\":\"failed\",\"arguments\":{},\"result\":{\"content\":[],\"is_error\":true,\"_meta\":{\"mcp/www_authenticate\":[\"Bearer secret\"],\"other\":\"keep\"}}}"
   in
   check "upstream policy mcp auth challenge omitted"
     (match item_of (persisted auth_call) with
      | Some item ->
          let text = J.to_string item in
          contains text "\"other\":\"keep\""
          && not (contains text "www_authenticate")
          && contains text "\"isError\":true"
      | None -> false);
   let big = String.make (300 * 1024) 'x' in
   let widget_call =
     J.Object
       [ ("type", J.String "McpToolCall");
         ("id", J.String "call");
         ("server", J.String "codex_apps");
         ("tool", J.String "show");
         ("status", J.String "completed");
         ("mcpAppResourceUri", J.String "ui://widget");
         ("linkId", J.String "other");
         ("connectorId", J.String "app");
         ("mcpAppUi", J.Object [ ("resourceUri", J.String "ui://widget") ]);
         ( "arguments",
           J.Object
             [ ("link_id", J.String "requested");
               ("q", J.String big) ] );
         ( "result",
           J.Object
             [ ( "content",
                 J.Array
                   [ J.Object
                       [ ("type", J.String "text");
                         ("text", J.String "ok") ] ] ) ] ) ]
   in
   check "upstream policy mcp camel wire ambiguous account"
     (match item_of (persisted widget_call) with
      | Some item ->
          J.find "arguments" item
          = Some
              (J.Object [ ("link_id", J.String "requested") ])
          && J.find "mcpAppResourceUri" item = None
          && J.find "mcpAppUi" item = None
          && J.opt_string item "connectorId" = Some "app"
      | None -> false);
   let error_call =
     J.Object
       [ ("type", J.String "McpToolCall");
         ("id", J.String "call"); ("server", J.String "test");
         ("tool", J.String "update");
         ("status", J.String "failed");
         ("arguments", J.Object []);
         ( "error",
           J.Object
             [ ( "message",
                 J.String
                   ("head"
                    ^ String.concat ""
                        (List.init 20000 (fun _ -> "\240\159\140\138"))
                    ^ "tail") ) ] ) ]
   in
   check "upstream policy mcp error bounded"
     (match item_of (persisted error_call) with
      | Some item -> (
          match J.find "error" item with
          | Some error -> (
              match J.opt_string error "message" with
              | Some message ->
                  String.length message <= 64 * 1024
                  && contains message "truncated for persistence"
                  && String.sub message 0 4 = "head"
                  && String.sub message
                       (String.length message - 4) 4
                     = "tail"
              | None -> false)
          | None -> false)
      | None -> false);
   check "upstream policy image view owner gate"
     (let view env =
        J.Object
          ([ ("type", J.String "item_completed");
             ( "item",
               J.Object
                 ([ ("type", J.String "ImageView");
                    ("id", J.String "view");
                    ("path", J.String "file:///work/a.png") ]
                  @
                  match env with
                  | None -> []
                  | Some e -> [ ("environment_id", J.String e) ]))
             ])
      in
      Policy.persisted_event_msg (view None) Policy.Legacy None
      = None
      && Policy.persisted_event_msg (view (Some "lab"))
           Policy.Legacy None
         <> None
      && Policy.persisted_event_msg (view (Some "lab"))
           Policy.Paginated None
         <> None));
  (let module Thread_list =
     Codex_protocol.Codex_rollout_thread_list
   in
   let base =
     Filename.concat (Filename.get_temp_dir_name ())
       ("occx-r16-list-" ^ string_of_int (Unix.getpid ()))
   in
   (try Unix.mkdir base 0o755 with Unix.Unix_error _ -> ());
   let project = Filename.concat base "project" in
   (try Unix.mkdir project 0o755 with Unix.Unix_error _ -> ());
   let alias = Filename.concat base "link" in
   (try Unix.symlink project alias with Unix.Unix_error _ -> ());
   check "upstream list cwd filters missing and alias"
     (not
        (Thread_list.matches_cwd_filters
           (Filename.concat base "missing") [])
      && Thread_list.matches_cwd_filters project [ base; alias ]
      && Thread_list.matches_cwd_filters
           (Filename.concat base "missing")
           [ Filename.concat base "missing/." ]);
   let home =
     Filename.concat base "home"
   in
   let sessions =
     Filename.concat home "sessions/2026/09/26"
   in
   let rec mkdir_p dir =
     if not (Sys.file_exists dir) then begin
       mkdir_p (Filename.dirname dir);
       try Unix.mkdir dir 0o755 with Unix.Unix_error _ -> ()
     end
   in
   mkdir_p sessions;
   let plain =
     Filename.concat sessions
       "rollout-2026-09-26T10-00-00-00000000-0000-0000-0000-000000000001.jsonl"
   in
   let oc = open_out_bin plain in
   output_string oc
     "{\"timestamp\":\"2026-09-26T10:00:00Z\",\"type\":\"session_meta\",\"payload\":{\"id\":\"00000000-0000-0000-0000-000000000001\",\"cwd\":\"/work\",\"originator\":\"codex\",\"cli_version\":\"0\",\"source\":\"cli\",\"model_provider\":\"mock\"}}\n";
   close_out oc;
   (try
      Unix.symlink plain
        (Filename.concat sessions
           "rollout-2026-09-26T10-00-02-00000000-0000-0000-0000-000000000002.jsonl")
    with Unix.Unix_error _ -> ());
   check "upstream list candidates exclude symlink rollout"
     (let page =
        Entry.thread_list_filesystem_entry ~codex_home:home
          ~archived:false ~page_size:10 ~cursor:None
          ~sort_key:Thread_list.Updated_at ~allowed_sources:[]
          ~model_providers:None ~cwd_filters:None
          ~default_provider:"mock" ~include_empty:true
      in
      List.length page.Thread_list.page_items = 1));
  (let module Err =
     Codex_protocol.Codex_protocol_error_state_decisions
   in
   let now = 1704067200.0 in
   let stream =
     Err.codex_err_with_retry_after
       (Err.codex_err_new (Err.Details_stream "retry later"))
       (Option.get (Err.retry_after_from_delay ~now 2.0))
   in
   check "upstream error debug legacy shape"
     (Err.codex_err_debug ~now
        (Err.codex_err_new Err.Details_timeout)
      = "Timeout"
      && Err.codex_err_debug ~now
           (Err.codex_err_new (Err.Details_stream "disconnected"))
         = "Stream(\"disconnected\", None)"
      && Err.codex_err_debug ~now stream
         = "Stream(\"retry later\", Some(2s))"
      && Err.codex_err_debug ~now
           (Err.codex_err_new Err.Details_internal_server_error)
         = "InternalServerError");
   check "upstream error retryability distinctions"
     (let retryable details =
        Err.codex_err_retry_delay_ms ~now ~jitter:1.0
          (Err.codex_err_new details) 1
        <> None
      in
      not (retryable Err.Details_server_overloaded)
      && retryable Err.Details_content_filter
      && retryable (Err.Details_rate_limit_exceeded "retry later")
      && not
           (retryable
              (Err.Details_retry_limit
                 { Err.rlre_status = 429; rlre_request_id = None }))
      && not (retryable (Err.Details_tool_collision "functions.update_plan"))
      && retryable Err.Details_internal_server_error);
   let denied stdout stderr aggregated exit_code =
     Err.get_error_message_ui ~now
       (Err.codex_err_new
          (Err.Details_sandbox
             (Err.Sandbox_denied
                { output =
                    { Err.etco_exit_code = exit_code;
                      etco_stdout = Err.stream_output_new stdout;
                      etco_stderr = Err.stream_output_new stderr;
                      etco_aggregated_output =
                        Err.stream_output_new aggregated;
                      etco_duration_ms = 10L;
                      etco_timed_out = false };
                  network_policy_decision = None })))
   in
   check "upstream sandbox denied ui streams"
     (denied "" "" "aggregate detail" 77 = "aggregate detail"
      && denied "stdout detail" "stderr detail" "" 9
         = "stderr detail\nstdout detail"
      && denied "stdout only" "" "" 11 = "stdout only"
      && denied "" "" "" 13
         = "command failed inside sandbox with exit code 13");
   let usage plan =
     Err.usage_limit_reached_error_to_string ~now
       { Err.ulre_plan_type = plan;
         ulre_resets_at = None;
         ulre_limit_window_minutes = None;
         ulre_rate_limits = None;
         ulre_promo_message = None;
         ulre_rate_limit_reached_type = None }
   in
   check "upstream usage limit plan wording"
     (contains
        (usage (Some (Err.Auth_plan_known Proto.Plan_plus)))
        "Upgrade to Pro"
      && contains
           (usage (Some (Err.Auth_plan_known Proto.Plan_free)))
           "Upgrade to Plus"
      && contains (usage None) "Try again later."
      && contains
           (usage (Some (Err.Auth_plan_known Proto.Plan_team)))
           "send a request to your admin");
   check "upstream unexpected status wording"
     (let e =
        { Err.ure_status = 429;
          ure_body = "plain text error";
          ure_user_message = None;
          ure_url = Some "https://chatgpt.com/backend-api/codex/responses";
          ure_cf_ray = Some "ray-1";
          ure_request_id = Some "req-xyz";
          ure_identity_authorization_error = None;
          ure_identity_error_code = None }
      in
      Err.unexpected_response_error_to_string e
      = "unexpected status 429 Too Many Requests: plain text error, url: https://chatgpt.com/backend-api/codex/responses, cf-ray: ray-1, request id: req-xyz"));
  (let module Aux = Codex_protocol.Codex_protocol_auxiliary_types in
   let readonly =
     Models.Permission_managed
       { file_system =
           Models.Managed_restricted
             { entries =
                 [ Models.fs_entry
                     (Models.Fs_special Models.Special_root)
                     Models.Access_read ];
               glob_scan_max_depth = None };
         network = Models.Network_restricted }
   in
   check "upstream intersection disabled unrestricted identity"
     (Aux.intersect_permission_profiles ~cwd:"/work"
        Models.Permission_disabled readonly
      = Ok readonly
      && Aux.intersect_permission_profiles ~cwd:"/work" readonly
           Models.Permission_disabled
         = Ok readonly
      && Aux.intersect_permission_profiles ~cwd:"/work"
           Models.Permission_disabled Models.Permission_disabled
         = Ok Models.Permission_disabled));
  (let base =
     Filename.concat (Filename.get_temp_dir_name ())
       ("occx-r16-genopt-" ^ string_of_int (Unix.getpid ()))
   in
   match
     Entry.generate_ts_entry ~out_dir:base ~experimental:false
       ~generate_indices:false ~ensure_headers:false
       ~prettier:None
   with
   | Error _ -> check "upstream generate options no index header" false
   | Ok count ->
       check "upstream generate options no index header"
         (count = 849
          && not (Sys.file_exists (Filename.concat base "index.ts"))
          && not
               (Sys.file_exists
                  (Filename.concat base "v2/index.ts"))));
  check "upstream unit test registry completeness"
    (let module R =
       Codex_protocol.Codex_upstream_unit_test_registry
     in
     R.upstream_unit_test_count = 109
     && R.upstream_unit_test_verdict_count R.Consistent = 92
     && R.upstream_unit_test_verdict_count R.True_diff = 9
     && R.upstream_unit_test_verdict_count R.Blocked_live = 8
     && R.upstream_unit_test_verdict_count R.Version_drift = 0);
  check "full unit test + production surface registry completeness"
    (let module P = Codex_protocol in
     P.Codex_protocol_crate_unit_test_registry
       .codex_protocol_crate_unit_test_registry_count = 399
     && P.Codex_rollout_history_unit_test_registry
          .codex_rollout_history_unit_test_registry_count = 243
     && P.Codex_state_crate_unit_test_registry
          .codex_state_crate_unit_test_registry_count = 267
     && P.Codex_app_server_protocol_unit_test_registry
          .codex_app_server_protocol_unit_test_registry_count
        = 393
     && P.Codex_prompts_utils_unit_test_registry
          .codex_prompts_utils_unit_test_registry_count = 262
     && P.Codex_production_surface_registry
          .production_module_count = 287
     && P.Codex_production_surface_registry.absent_pubfn_count
        = 478
     && P.Codex_production_pubfn_registry
          .production_pubfn_count = 1590
     && P.Codex_production_pubfn_registry
          .production_pubfn_mapping_count
          P.Codex_production_surface_registry.Present_exact
        = 1403
     && P.Codex_production_pubfn_registry
          .production_pubfn_mapping_count
          P.Codex_production_surface_registry.Unmapped_name
        = 0
     && P.Codex_pubfn_residual_registry.residual_pubfn_count = 292
     && P.Codex_pubfn_residual_registry
          .residual_pubfn_module_count
          "codex_pubfn_residual_protocol"
        = 52
     && P.Codex_pubfn_residual_registry
          .residual_pubfn_module_count
          "codex_pubfn_residual_state_threads"
        = 31);
  List.iter
    (fun (name, ok) ->
      check ("model byte surface: " ^ name) ok)
    Codex_protocol.Codex_model_byte_surface_semantics.checks;
  check "model byte surface pin count"
    (Codex_protocol.Codex_model_byte_surface_semantics.check_count = 105);
  List.iter
    (fun (name, ok) ->
      check ("protocol event byte surface: " ^ name) ok)
    Codex_protocol.Codex_protocol_event_byte_surface_semantics.checks;
  check "protocol event byte surface pin count"
    (Codex_protocol.Codex_protocol_event_byte_surface_semantics.check_count
     = 64);
  List.iter
    (fun (name, ok) -> check ("permissions byte surface: " ^ name) ok)
    Codex_protocol.Codex_permissions_byte_surface_semantics.checks;
  check "permissions byte surface pin count"
    (Codex_protocol.Codex_permissions_byte_surface_semantics.check_count
     = 55);
  List.iter
    (fun (name, ok) ->
      check ("sanitized url executed call: " ^ name) ok)
    Codex_protocol.Codex_sanitized_url_executed_call_semantics.checks;
  check "sanitized url executed call pin count"
    (Codex_protocol.Codex_sanitized_url_executed_call_semantics.check_count
     = 38);
  List.iter
    (fun (name, ok) ->
      check ("permissions target local alias: " ^ name) ok)
    Codex_protocol.Codex_permissions_target_local_alias_semantics.checks;
  check "permissions target local alias pin count"
    (Codex_protocol.Codex_permissions_target_local_alias_semantics
     .check_count
     = 17);
  List.iter
    (fun (name, ok) ->
      check ("protocol residual surface: " ^ name) ok)
    Codex_protocol.Codex_protocol_residual_surface_semantics.checks;
  check "protocol residual surface pin count"
    (Codex_protocol.Codex_protocol_residual_surface_semantics
     .check_count
     = 62);
  List.iter
    (fun (name, ok) -> check ("path uri surface: " ^ name) ok)
    Codex_protocol.Codex_path_uri_surface_semantics.checks;
  check "path uri surface pin count"
    (Codex_protocol.Codex_path_uri_surface_semantics.check_count
     = 98);
  List.iter
    (fun (name, ok) ->
      check ("utils truncation surface: " ^ name) ok)
    Codex_protocol.Codex_utils_truncation_surface_semantics.checks;
  check "utils truncation surface pin count"
    (Codex_protocol.Codex_utils_truncation_surface_semantics
     .check_count
     = 55);
  List.iter
    (fun (name, ok) -> check ("prompts surface: " ^ name) ok)
    Codex_protocol.Codex_prompts_surface_semantics.checks;
  check "prompts surface pin count"
    (Codex_protocol.Codex_prompts_surface_semantics.check_count = 74);
  List.iter
    (fun (name, ok) -> check ("history surface: " ^ name) ok)
    (Codex_protocol.Codex_history_retained_surface_semantics.checks
    @ Codex_protocol.Codex_history_wire_surface_semantics.checks);
  check "history surface pin count"
    (Codex_protocol.Codex_history_retained_surface_semantics.check_count
     + Codex_protocol.Codex_history_wire_surface_semantics.check_count
     = 44);
  List.iter
    (fun (name, ok) ->
      check ("turn metadata extraction surface: " ^ name) ok)
    Codex_protocol.Codex_turn_metadata_extraction_surface_semantics
    .checks;
  check "turn metadata extraction surface pin count"
    (Codex_protocol.Codex_turn_metadata_extraction_surface_semantics
     .check_count
     = 13);
  List.iter
    (fun (name, ok) ->
      check ("app server projection surface: " ^ name) ok)
    Codex_protocol.Codex_app_server_projection_surface_semantics
    .checks;
  check "app server projection surface pin count"
    (Codex_protocol.Codex_app_server_projection_surface_semantics
     .check_count
     = 27);
  List.iter
    (fun (name, ok) ->
      check ("app server mcp wire surface: " ^ name) ok)
    Codex_protocol.Codex_app_server_mcp_wire_surface_semantics.checks;
  check "app server mcp wire surface pin count"
    (Codex_protocol.Codex_app_server_mcp_wire_surface_semantics
     .check_count
     = 47);
  List.iter
    (fun (name, ok) ->
      check ("state rollout projection surface: " ^ name) ok)
    Codex_protocol.Codex_state_rollout_projection_surface_semantics
    .checks;
  check "state rollout projection surface pin count"
    (Codex_protocol.Codex_state_rollout_projection_surface_semantics
     .check_count
     = 42);
  List.iter
    (fun (name, ok) ->
      check ("app server common surface: " ^ name) ok)
    Codex_protocol.Codex_app_server_common_surface_semantics.checks;
  check "app server common surface pin count"
    (Codex_protocol.Codex_app_server_common_surface_semantics.check_count
     = 63);
  List.iter
    (fun (name, ok) -> check ("app server v2 surface: " ^ name) ok)
    Codex_protocol.Codex_app_server_v2_surface_semantics.checks;
  check "app server v2 surface pin count"
    (Codex_protocol.Codex_app_server_v2_surface_semantics.check_count
     = 50);
  List.iter
    (fun (name, ok) ->
      check ("app server v2 exec policy mcp surface: " ^ name) ok)
    Codex_protocol.Codex_app_server_v2_exec_policy_mcp_surface_semantics
    .checks;
  check "app server v2 exec policy mcp surface pin count"
    (Codex_protocol.Codex_app_server_v2_exec_policy_mcp_surface_semantics
     .check_count
     = 50);
  List.iter
    (fun (name, ok) -> check ("thread history surface: " ^ name) ok)
    Codex_protocol.Codex_thread_history_surface_semantics.checks;
  check "thread history surface pin count"
    (Codex_protocol.Codex_thread_history_surface_semantics.check_count
     = 57);
  List.iter
    (fun (name, ok) ->
      check ("app server v2 item plugin thread surface: " ^ name) ok)
    Codex_protocol
    .Codex_app_server_v2_item_plugin_thread_surface_semantics.checks;
  check "app server v2 item plugin thread surface pin count"
    (Codex_protocol
     .Codex_app_server_v2_item_plugin_thread_surface_semantics
     .check_count
     = 67);
  List.iter
    (fun (name, ok) ->
      check ("app server export schema surface: " ^ name) ok)
    Codex_protocol.Codex_app_server_export_schema_surface_semantics
    .checks;
  check "app server export schema surface pin count"
    (Codex_protocol.Codex_app_server_export_schema_surface_semantics
     .check_count
     = 17);
  List.iter
    (fun (name, ok) ->
      check ("rollout session metadata image surface: " ^ name) ok)
    Codex_protocol
    .Codex_rollout_session_metadata_image_surface_semantics.checks;
  check "rollout session metadata image surface pin count"
    (Codex_protocol
     .Codex_rollout_session_metadata_image_surface_semantics.check_count
     = 29);
  List.iter
    (fun (name, ok) ->
      check ("rollout thread listing surface: " ^ name) ok)
    Codex_protocol
    .Codex_rollout_thread_listing_surface_semantics.checks;
  check "rollout thread listing surface pin count"
    (Codex_protocol
     .Codex_rollout_thread_listing_surface_semantics.check_count
     = 26);
  List.iter
    (fun (name, ok) ->
      check ("rollout search lock reference surface: " ^ name) ok)
    Codex_protocol
    .Codex_rollout_search_lock_reference_surface_semantics.checks;
  check "rollout search lock reference surface pin count"
    (Codex_protocol
     .Codex_rollout_search_lock_reference_surface_semantics.check_count
     = 18);
  List.iter
    (fun (name, ok) ->
      check ("state goals logs queue surface: " ^ name) ok)
    Codex_protocol.Codex_state_goals_logs_queue_surface_semantics.checks;
  check "state goals logs queue surface pin count"
    (Codex_protocol.Codex_state_goals_logs_queue_surface_semantics
     .check_count
     = 51);
  List.iter
    (fun (name, ok) ->
      check ("rollout compression metrics surface: " ^ name) ok)
    Codex_protocol.Codex_rollout_compression_metrics_surface_semantics
    .checks;
  check "rollout compression metrics surface pin count"
    (Codex_protocol.Codex_rollout_compression_metrics_surface_semantics
     .check_count
     = 46);
  List.iter
    (fun (name, ok) -> check ("rollout recorder surface: " ^ name) ok)
    Codex_protocol.Codex_rollout_recorder_surface_semantics.checks;
  check "rollout recorder surface pin count"
    (Codex_protocol.Codex_rollout_recorder_surface_semantics.check_count
     = 30);
  List.iter
    (fun (name, ok) -> check ("rollout state db surface: " ^ name) ok)
    Codex_protocol.Codex_rollout_state_db_surface_semantics.checks;
  check "rollout state db surface pin count"
    (Codex_protocol.Codex_rollout_state_db_surface_semantics.check_count
     = 18);
  List.iter
    (fun (name, ok) -> check ("state memories surface: " ^ name) ok)
    Codex_protocol.Codex_state_memories_surface_semantics.checks;
  check "state memories surface pin count"
    (Codex_protocol.Codex_state_memories_surface_semantics.check_count
     = 40);
  List.iter
    (fun (name, ok) ->
      check ("state threads/projects surface: " ^ name) ok)
    Codex_protocol.Codex_state_threads_projects_surface_semantics.checks;
  check "state threads/projects surface pin count"
    (Codex_protocol.Codex_state_threads_projects_surface_semantics
     .check_count
     = 41);
  List.iter
    (fun (name, ok) -> check ("state record stores surface: " ^ name) ok)
    Codex_protocol.Codex_state_record_stores_surface_semantics.checks;
  check "state record stores surface pin count"
    (Codex_protocol.Codex_state_record_stores_surface_semantics.check_count
     = 40);
  List.iter
    (fun (name, ok) ->
      check ("state sqlite/migrations surface: " ^ name) ok)
    Codex_protocol.Codex_state_sqlite_migrations_surface_semantics.checks;
  check "state sqlite/migrations surface pin count"
    (Codex_protocol.Codex_state_sqlite_migrations_surface_semantics
     .check_count
     = 25);
  List.iter
    (fun (name, ok) ->
      check ("state validation/images surface: " ^ name) ok)
    Codex_protocol
    .Codex_state_sqlite_validation_images_surface_semantics.checks;
  check "state validation/images surface pin count"
    (Codex_protocol
     .Codex_state_sqlite_validation_images_surface_semantics.check_count
     = 24);
  List.iter
    (fun (name, ok) ->
      check ("state log/maintenance surface: " ^ name) ok)
    Codex_protocol.Codex_state_log_maintenance_surface_semantics.checks;
  check "state log/maintenance surface pin count"
    (Codex_protocol.Codex_state_log_maintenance_surface_semantics
     .check_count
     = 22);
  List.iter
    (fun (name, ok) -> check ("config/mcp policy surface: " ^ name) ok)
    Codex_protocol.Codex_protocol_config_mcp_policy_surface.checks;
  check "config/mcp policy surface pin count"
    (Codex_protocol.Codex_protocol_config_mcp_policy_surface.check_count = 9);
  List.iter
    (fun (name, ok) ->
      check ("turn/permission/event surface: " ^ name) ok)
    Codex_protocol.Codex_protocol_turn_permission_event_surface.checks;
  check "turn/permission/event surface pin count"
    (Codex_protocol.Codex_protocol_turn_permission_event_surface.check_count
     = 16);
  List.iter
    (fun (name, ok) -> check ("app server absent wire surface: " ^ name) ok)
    Codex_protocol.Codex_app_server_absent_wire_surface.checks;
  check "app server absent wire surface pin count"
    (Codex_protocol.Codex_app_server_absent_wire_surface.check_count = 10);
  List.iter
    (fun (name, ok) -> check ("rollout/state wrapper surface: " ^ name) ok)
    Codex_protocol.Codex_rollout_state_wrapper_surface.checks;
  check "rollout/state wrapper surface pin count"
    (Codex_protocol.Codex_rollout_state_wrapper_surface.check_count = 10);
  List.iter
    (fun (name, ok) -> check ("attribute/impl/field census: " ^ name) ok)
    Codex_protocol.Codex_attribute_impl_field_census.checks;
  check "attribute/impl/field census pin count"
    (Codex_protocol.Codex_attribute_impl_field_census.check_count = 3);
  List.iter
    (fun (name, ok) ->
      check ("private decl protocol/history surface: " ^ name) ok)
    Codex_protocol.Codex_private_decl_protocol_history_surface.checks;
  check "private decl protocol/history surface pin count"
    (Codex_protocol.Codex_private_decl_protocol_history_surface
     .check_count
     = 15);
  List.iter
    (fun (name, ok) ->
      check ("private decl rollout/state surface: " ^ name) ok)
    Codex_protocol.Codex_private_decl_rollout_state_surface.checks;
  check "private decl rollout/state surface pin count"
    (Codex_protocol.Codex_private_decl_rollout_state_surface.check_count
     = 12);
  List.iter
    (fun (name, ok) ->
      check ("private decl app/prompts/utils surface: " ^ name) ok)
    Codex_protocol.Codex_private_decl_app_prompts_utils_surface.checks;
  check "private decl app/prompts/utils surface pin count"
    (Codex_protocol.Codex_private_decl_app_prompts_utils_surface
     .check_count
     = 10);
  List.iter
    (fun (name, ok) ->
      check ("private/variant/derive/cfg census: " ^ name) ok)
    Codex_protocol.Codex_private_variant_derive_cfg_census.checks;
  check "private/variant/derive/cfg census pin count"
    (Codex_protocol.Codex_private_variant_derive_cfg_census.check_count
     = 3);
  List.iter
    (fun (name, ok) ->
      check ("private fn protocol/history surface: " ^ name) ok)
    Codex_protocol.Codex_private_fn_protocol_history_surface.checks;
  check "private fn protocol/history surface pin count"
    (Codex_protocol.Codex_private_fn_protocol_history_surface
     .check_count
     = 26);
  List.iter
    (fun (name, ok) ->
      check ("private fn rollout surface: " ^ name) ok)
    Codex_protocol.Codex_private_fn_rollout_surface.checks;
  check "private fn rollout surface pin count"
    (Codex_protocol.Codex_private_fn_rollout_surface.check_count = 16);
  List.iter
    (fun (name, ok) ->
      check ("private fn state surface: " ^ name) ok)
    Codex_protocol.Codex_private_fn_state_surface.checks;
  check "private fn state surface pin count"
    (Codex_protocol.Codex_private_fn_state_surface.check_count = 12);
  List.iter
    (fun (name, ok) ->
      check ("private fn app/prompts/utils surface: " ^ name) ok)
    Codex_protocol.Codex_private_fn_app_prompts_utils_surface.checks;
  check "private fn app/prompts/utils surface pin count"
    (Codex_protocol.Codex_private_fn_app_prompts_utils_surface
     .check_count
     = 12);
  List.iter
    (fun (name, ok) -> check ("private fn census: " ^ name) ok)
    Codex_protocol.Codex_private_fn_census.checks;
  check "private fn census pin count"
    (Codex_protocol.Codex_private_fn_census.check_count = 3);
  List.iter
    (fun (name, ok) -> check ("variant name surface: " ^ name) ok)
    Codex_protocol.Codex_variant_name_surface.checks;
  check "variant name surface pin count"
    (Codex_protocol.Codex_variant_name_surface.check_count = 10);
  List.iter
    (fun (name, ok) -> check ("variant wire census: " ^ name) ok)
    Codex_protocol.Codex_variant_wire_census.checks;
  check "variant wire census pin count"
    (Codex_protocol.Codex_variant_wire_census.check_count = 3);
  List.iter
    (fun (name, ok) -> check ("field name surface: " ^ name) ok)
    Codex_protocol.Codex_field_name_surface.checks;
  check "field name surface pin count"
    (Codex_protocol.Codex_field_name_surface.check_count = 6);
  List.iter
    (fun (name, ok) ->
      check ("field name app server config surface: " ^ name) ok)
    Codex_protocol.Codex_field_name_app_server_config_surface.checks;
  check "field name app server config surface pin count"
    (Codex_protocol.Codex_field_name_app_server_config_surface.check_count
     = 1);
  List.iter
    (fun (name, ok) ->
      check ("field name app server wire surface: " ^ name) ok)
    Codex_protocol.Codex_field_name_app_server_wire_surface.checks;
  check "field name app server wire surface pin count"
    (Codex_protocol.Codex_field_name_app_server_wire_surface.check_count
     = 1);
  List.iter
    (fun (name, ok) -> check ("field name census: " ^ name) ok)
    Codex_protocol.Codex_field_name_census.checks;
  check "field name census pin count"
    (Codex_protocol.Codex_field_name_census.check_count = 3);
  List.iter
    (fun (name, ok) -> check ("field type surface: " ^ name) ok)
    Codex_protocol.Codex_field_type_surface.checks;
  check "field type surface pin count"
    (Codex_protocol.Codex_field_type_surface.check_count = 14);
  List.iter
    (fun (name, ok) -> check ("field type census: " ^ name) ok)
    Codex_protocol.Codex_field_type_census.checks;
  check "field type census pin count"
    (Codex_protocol.Codex_field_type_census.check_count = 5);
  List.iter
    (fun (name, ok) -> check ("derive set surface: " ^ name) ok)
    Codex_protocol.Codex_derive_set_surface.checks;
  check "derive set surface pin count"
    (Codex_protocol.Codex_derive_set_surface.check_count = 18);
  List.iter
    (fun (name, ok) -> check ("derive set census: " ^ name) ok)
    Codex_protocol.Codex_derive_set_census.checks;
  check "derive set census pin count"
    (Codex_protocol.Codex_derive_set_census.check_count = 7);
  List.iter
    (fun (name, ok) -> check ("cfg arm surface: " ^ name) ok)
    Codex_protocol.Codex_cfg_arm_surface.checks;
  check "cfg arm surface pin count"
    (Codex_protocol.Codex_cfg_arm_surface.check_count = 14);
  List.iter
    (fun (name, ok) -> check ("cfg arm census: " ^ name) ok)
    Codex_protocol.Codex_cfg_arm_census.checks;
  check "cfg arm census pin count"
    (Codex_protocol.Codex_cfg_arm_census.check_count = 6);
  List.iter
    (fun (name, ok) -> check ("serde attr surface: " ^ name) ok)
    Codex_protocol.Codex_serde_attr_surface.checks;
  check "serde attr surface pin count"
    (Codex_protocol.Codex_serde_attr_surface.check_count = 19);
  List.iter
    (fun (name, ok) -> check ("serde attr census: " ^ name) ok)
    Codex_protocol.Codex_serde_attr_census.checks;
  check "serde attr census pin count"
    (Codex_protocol.Codex_serde_attr_census.check_count = 8);
  List.iter
    (fun (name, ok) -> check ("generator attr surface: " ^ name) ok)
    Codex_protocol.Codex_generator_attr_surface.checks;
  check "generator attr surface pin count"
    (Codex_protocol.Codex_generator_attr_surface.check_count = 16);
  List.iter
    (fun (name, ok) -> check ("generator attr census: " ^ name) ok)
    Codex_protocol.Codex_generator_attr_census.checks;
  check "generator attr census pin count"
    (Codex_protocol.Codex_generator_attr_census.check_count = 9);
  List.iter
    (fun (name, ok) -> check ("manual impl surface: " ^ name) ok)
    Codex_protocol.Codex_manual_impl_surface.checks;
  check "manual impl surface pin count"
    (Codex_protocol.Codex_manual_impl_surface.check_count = 24);
  List.iter
    (fun (name, ok) -> check ("manual impl census: " ^ name) ok)
    Codex_protocol.Codex_manual_impl_census.checks;
  check "manual impl census pin count"
    (Codex_protocol.Codex_manual_impl_census.check_count = 9);
  List.iter
    (fun (name, ok) -> check ("method signature surface: " ^ name) ok)
    Codex_protocol.Codex_method_signature_surface.checks;
  check "method signature surface pin count"
    (Codex_protocol.Codex_method_signature_surface.check_count = 25);
  List.iter
    (fun (name, ok) -> check ("method signature census: " ^ name) ok)
    Codex_protocol.Codex_method_signature_census.checks;
  check "method signature census pin count"
    (Codex_protocol.Codex_method_signature_census.check_count = 13);
  List.iter
    (fun (name, ok) -> check ("inherent body surface: " ^ name) ok)
    Codex_protocol.Codex_inherent_body_surface.checks;
  check "inherent body surface pin count"
    (Codex_protocol.Codex_inherent_body_surface.check_count = 24);
  List.iter
    (fun (name, ok) -> check ("inherent body census: " ^ name) ok)
    Codex_protocol.Codex_inherent_body_census.checks;
  check "inherent body census pin count"
    (Codex_protocol.Codex_inherent_body_census.check_count = 14);
  List.iter
    (fun (name, ok) ->
      check ("inherent body loop transfer surface: " ^ name) ok)
    Codex_protocol.Codex_inherent_body_loop_transfer_surface.checks;
  check "inherent body loop transfer surface pin count"
    (Codex_protocol.Codex_inherent_body_loop_transfer_surface
     .check_count
     = 22);
  List.iter
    (fun (name, ok) ->
      check ("inherent body loop transfer census: " ^ name) ok)
    Codex_protocol.Codex_inherent_body_loop_transfer_census.checks;
  check "inherent body loop transfer census pin count"
    (Codex_protocol.Codex_inherent_body_loop_transfer_census
     .check_count
     = 10);
  List.iter
    (fun (name, ok) ->
      check ("inherent body effect surface: " ^ name) ok)
    Codex_protocol.Codex_inherent_body_effect_surface.checks;
  check "inherent body effect surface pin count"
    (Codex_protocol.Codex_inherent_body_effect_surface
     .check_count
     = 22);
  List.iter
    (fun (name, ok) ->
      check ("inherent body effect census: " ^ name) ok)
    Codex_protocol.Codex_inherent_body_effect_census.checks;
  check "inherent body effect census pin count"
    (Codex_protocol.Codex_inherent_body_effect_census
     .check_count
     = 12);
  List.iter
    (fun (name, ok) ->
      check ("inherent body match surface: " ^ name) ok)
    Codex_protocol.Codex_inherent_body_match_surface.checks;
  check "inherent body match surface pin count"
    (Codex_protocol.Codex_inherent_body_match_surface
     .check_count
     = 22);
  List.iter
    (fun (name, ok) ->
      check ("inherent body match census: " ^ name) ok)
    Codex_protocol.Codex_inherent_body_match_census.checks;
  check "inherent body match census pin count"
    (Codex_protocol.Codex_inherent_body_match_census
     .check_count
     = 12);
  List.iter
    (fun (name, ok) ->
      check ("inherent body question surface: " ^ name) ok)
    Codex_protocol.Codex_inherent_body_question_surface.checks;
  check "inherent body question surface pin count"
    (Codex_protocol.Codex_inherent_body_question_surface
     .check_count
     = 22);
  List.iter
    (fun (name, ok) ->
      check ("inherent body question census: " ^ name) ok)
    Codex_protocol.Codex_inherent_body_question_census.checks;
  check "inherent body question census pin count"
    (Codex_protocol.Codex_inherent_body_question_census
     .check_count
     = 12);
  List.iter
    (fun (name, ok) ->
      check ("inherent body let surface: " ^ name) ok)
    Codex_protocol.Codex_inherent_body_let_surface.checks;
  check "inherent body let surface pin count"
    (Codex_protocol.Codex_inherent_body_let_surface
     .check_count
     = 22);
  List.iter
    (fun (name, ok) ->
      check ("inherent body let census: " ^ name) ok)
    Codex_protocol.Codex_inherent_body_let_census.checks;
  check "inherent body let census pin count"
    (Codex_protocol.Codex_inherent_body_let_census
     .check_count
     = 12);
  List.iter
    (fun (name, ok) ->
      check
        ("inherent body let residual surface: " ^ name)
        ok)
    Codex_protocol
    .Codex_inherent_body_let_residual_surface.checks;
  check "inherent body let residual surface pin count"
    (Codex_protocol
     .Codex_inherent_body_let_residual_surface
     .check_count
     = 22);
  List.iter
    (fun (name, ok) ->
      check
        ("inherent body let residual census: " ^ name)
        ok)
    Codex_protocol
    .Codex_inherent_body_let_residual_census.checks;
  check "inherent body let residual census pin count"
    (Codex_protocol
     .Codex_inherent_body_let_residual_census
     .check_count
     = 12);
  List.iter
    (fun (name, ok) ->
      check
        ("inherent body let state surface: " ^ name)
        ok)
    Codex_protocol
    .Codex_inherent_body_let_state_surface.checks;
  check "inherent body let state surface pin count"
    (Codex_protocol
     .Codex_inherent_body_let_state_surface
     .check_count
     = 22);
  List.iter
    (fun (name, ok) ->
      check
        ("inherent body let state census: " ^ name)
        ok)
    Codex_protocol
    .Codex_inherent_body_let_state_census.checks;
  check "inherent body let state census pin count"
    (Codex_protocol
     .Codex_inherent_body_let_state_census
     .check_count
     = 12);
  List.iter
    (fun (name, ok) ->
      check ("inherent body if surface: " ^ name) ok)
    Codex_protocol.Codex_inherent_body_if_surface.checks;
  check "inherent body if surface pin count"
    (Codex_protocol.Codex_inherent_body_if_surface
     .check_count
     = 22);
  List.iter
    (fun (name, ok) ->
      check ("inherent body if census: " ^ name) ok)
    Codex_protocol.Codex_inherent_body_if_census.checks;
  check "inherent body if census pin count"
    (Codex_protocol.Codex_inherent_body_if_census
     .check_count
     = 12);
  List.iter
    (fun (name, ok) ->
      check ("inherent body if residual surface: " ^ name) ok)
    Codex_protocol.Codex_inherent_body_if_residual_surface.checks;
  check "inherent body if residual surface pin count"
    (Codex_protocol.Codex_inherent_body_if_residual_surface
     .check_count
     = 22);
  List.iter
    (fun (name, ok) ->
      check ("inherent body if residual census: " ^ name) ok)
    Codex_protocol.Codex_inherent_body_if_residual_census.checks;
  check "inherent body if residual census pin count"
    (Codex_protocol.Codex_inherent_body_if_residual_census
     .check_count
     = 12);
  List.iter
    (fun (name, ok) ->
      check
        ("inherent body question residual surface: " ^ name)
        ok)
    Codex_protocol
    .Codex_inherent_body_question_residual_surface.checks;
  check "inherent body question residual surface pin count"
    (Codex_protocol
     .Codex_inherent_body_question_residual_surface
     .check_count
     = 22);
  List.iter
    (fun (name, ok) ->
      check
        ("inherent body question residual census: " ^ name)
        ok)
    Codex_protocol
    .Codex_inherent_body_question_residual_census.checks;
  check "inherent body question residual census pin count"
    (Codex_protocol
     .Codex_inherent_body_question_residual_census
     .check_count
     = 12);
  List.iter
    (fun (name, ok) ->
      check ("constraint negative probe: " ^ name) ok)
    Codex_protocol.Codex_constraint_negative_probes.checks;
  check "constraint negative probe count"
    (Codex_protocol.Codex_constraint_negative_probes.check_count = 193);
  List.iter
    (fun (name, ok) ->
      check ("approval event negative probe: " ^ name) ok)
    Codex_protocol.Codex_approval_event_negative_probes.checks;
  check "approval event negative probe count"
    (Codex_protocol.Codex_approval_event_negative_probes.check_count = 21);
  List.iter
    (fun (name, ok) ->
      check ("sandbox policy negative probe: " ^ name) ok)
    Codex_protocol.Codex_sandbox_policy_negative_probes.checks;
  check "sandbox policy negative probe count"
    (Codex_protocol.Codex_sandbox_policy_negative_probes.check_count = 32);
  List.iter
    (fun (name, ok) ->
      check ("tool call event negative probe: " ^ name) ok)
    Codex_protocol.Codex_tool_call_event_negative_probes.checks;
  check "tool call event negative probe count"
    (Codex_protocol.Codex_tool_call_event_negative_probes.check_count = 34);
  List.iter
    (fun (name, ok) ->
      check ("turn lifecycle event negative probe: " ^ name) ok)
    Codex_protocol.Codex_turn_lifecycle_event_negative_probes.checks;
  check "turn lifecycle event negative probe count"
    (Codex_protocol.Codex_turn_lifecycle_event_negative_probes.check_count = 30);
  List.iter
    (fun (name, ok) -> check ("message event negative probe: " ^ name) ok)
    Codex_protocol.Codex_message_event_negative_probes.checks;
  check "message event negative probe count"
    (Codex_protocol.Codex_message_event_negative_probes.check_count = 31);
  List.iter
    (fun (name, ok) -> check ("item hook event negative probe: " ^ name) ok)
    Codex_protocol.Codex_item_hook_event_negative_probes.checks;
  check "item hook event negative probe count"
    (Codex_protocol.Codex_item_hook_event_negative_probes.check_count = 25);
  List.iter
    (fun (name, ok) ->
      check ("realtime model event negative probe: " ^ name) ok)
    Codex_protocol.Codex_realtime_model_event_negative_probes.checks;
  check "realtime model event negative probe count"
    (Codex_protocol.Codex_realtime_model_event_negative_probes.check_count
     = 26);
  List.iter
    (fun (name, ok) ->
      check ("thread state event negative probe: " ^ name) ok)
    Codex_protocol.Codex_thread_state_event_negative_probes.checks;
  check "thread state event negative probe count"
    (Codex_protocol.Codex_thread_state_event_negative_probes.check_count
     = 24);
  List.iter
    (fun (name, ok) ->
      check ("session collab event negative probe: " ^ name) ok)
    Codex_protocol.Codex_session_collab_event_negative_probes.checks;
  check "session collab event negative probe count"
    (Codex_protocol.Codex_session_collab_event_negative_probes.check_count
     = 25);
  List.iter
    (fun (name, ok) -> check ("collab end event negative probe: " ^ name) ok)
    Codex_protocol.Codex_collab_end_event_negative_probes.checks;
  check "collab end event negative probe count"
    (Codex_protocol.Codex_collab_end_event_negative_probes.check_count
     = 24);
  List.iter
    (fun (name, ok) -> check ("rollout item negative probe: " ^ name) ok)
    Codex_protocol.Codex_rollout_item_negative_probes.checks;
  check "rollout item negative probe count"
    (Codex_protocol.Codex_rollout_item_negative_probes.check_count = 29);
  List.iter
    (fun (name, ok) -> check ("response item negative probe: " ^ name) ok)
    Codex_protocol.Codex_response_item_negative_probes.checks;
  check "response item negative probe count"
    (Codex_protocol.Codex_response_item_negative_probes.check_count = 26);
  List.iter
    (fun (name, ok) ->
      check ("session turn context negative probe: " ^ name) ok)
    Codex_protocol.Codex_session_turn_context_negative_probes.checks;
  check "session turn context negative probe count"
    (Codex_protocol.Codex_session_turn_context_negative_probes.check_count
     = 26);
  List.iter
    (fun (name, ok) -> check ("user input negative probe: " ^ name) ok)
    Codex_protocol.Codex_user_input_negative_probes.checks;
  check "user input negative probe count"
    (Codex_protocol.Codex_user_input_negative_probes.check_count = 26);
  List.iter
    (fun (name, ok) -> check ("model catalog negative probe: " ^ name) ok)
    Codex_protocol.Codex_model_catalog_negative_probes.checks;
  check "model catalog negative probe count"
    (Codex_protocol.Codex_model_catalog_negative_probes.check_count = 26);
  List.iter
    (fun (name, ok) -> check ("turn input negative probe: " ^ name) ok)
    Codex_protocol.Codex_turn_input_negative_probes.checks;
  check "turn input negative probe count"
    (Codex_protocol.Codex_turn_input_negative_probes.check_count = 26);
  List.iter
    (fun (name, ok) -> check ("dynamic tool negative probe: " ^ name) ok)
    Codex_protocol.Codex_dynamic_tool_negative_probes.checks;
  check "dynamic tool negative probe count"
    (Codex_protocol.Codex_dynamic_tool_negative_probes.check_count = 26);
  List.iter
    (fun (name, ok) ->
      check ("request permissions negative probe: " ^ name) ok)
    Codex_protocol.Codex_request_permissions_negative_probes.checks;
  check "request permissions negative probe count"
    (Codex_protocol.Codex_request_permissions_negative_probes.check_count
     = 26);
  List.iter
    (fun (name, ok) -> check ("plan tool negative probe: " ^ name) ok)
    Codex_protocol.Codex_plan_tool_negative_probes.checks;
  check "plan tool negative probe count"
    (Codex_protocol.Codex_plan_tool_negative_probes.check_count = 26);
  List.iter
    (fun (name, ok) ->
      check ("request user input negative probe: " ^ name) ok)
    Codex_protocol.Codex_request_user_input_negative_probes.checks;
  check "request user input negative probe count"
    (Codex_protocol.Codex_request_user_input_negative_probes.check_count
     = 26);
  List.iter
    (fun (name, ok) ->
      check ("extension item negative probe: " ^ name) ok)
    Codex_protocol.Codex_extension_item_negative_probes.checks;
  check "extension item negative probe count"
    (Codex_protocol.Codex_extension_item_negative_probes.check_count
     = 26);
  List.iter
    (fun (name, ok) ->
      check ("message item negative probe: " ^ name) ok)
    Codex_protocol.Codex_message_item_negative_probes.checks;
  check "message item negative probe count"
    (Codex_protocol.Codex_message_item_negative_probes.check_count
     = 26);
  List.iter
    (fun (name, ok) ->
      check ("retained context negative probe: " ^ name) ok)
    Codex_protocol.Codex_retained_context_negative_probes.checks;
  check "retained context negative probe count"
    (Codex_protocol.Codex_retained_context_negative_probes.check_count
     = 26);
  List.iter
    (fun (name, ok) ->
      check ("app server envelope negative probe: " ^ name) ok)
    Codex_protocol.Codex_app_server_envelope_negative_probes.checks;
  check "app server envelope negative probe count"
    (Codex_protocol.Codex_app_server_envelope_negative_probes.check_count
     = 26);
  check "binary entry app server envelope gate intercepts duplicate method"
    (match
       Entry.app_server_envelope_gate_entry
         (J.Object
            [
              ("method", J.String "thread/archive");
              ("method", J.String "initialize");
              ("id", J.Number "1");
              ("params", J.Object [ ("threadId", J.String "thread-1") ]);
            ])
     with
     | Error _ -> true
     | Ok _ -> false);
  List.iter
    (fun (name, ok) ->
      check ("app server v2 wire negative probe: " ^ name) ok)
    Codex_protocol.Codex_app_server_v2_wire_negative_probes.checks;
  check "app server v2 wire negative probe count"
    (Codex_protocol.Codex_app_server_v2_wire_negative_probes.check_count
     = 26);
  check "binary entry app server v2 wire gate intercepts duplicate command"
    (match
       Entry.app_server_v2_wire_gate_entry
         (J.Object
            [
              ("command", J.Array [ J.String "ls" ]);
              ("command", J.Array [ J.String "rm" ]);
            ])
     with
     | Error _ -> true
     | Ok _ -> false);
  List.iter
    (fun (name, ok) ->
      check ("app server wire negative probe: " ^ name) ok)
    Codex_protocol.Codex_app_server_wire_negative_probes.checks;
  check "app server wire negative probe count"
    (Codex_protocol.Codex_app_server_wire_negative_probes.check_count
     = 26);
  check "binary entry app server wire gate intercepts duplicate credential"
    (match
       Entry.app_server_wire_gate_entry
         (J.Object
            [
              ("credentialId", J.String "cred-1");
              ("credentialId", J.String "cred-forged");
              ("signature", J.String "c2ln");
            ])
     with
     | Error _ -> true
     | Ok _ -> false);
  List.iter
    (fun (name, ok) ->
      check ("exec policy mcp negative probe: " ^ name) ok)
    Codex_protocol.Codex_app_server_exec_policy_mcp_negative_probes.checks;
  check "exec policy mcp negative probe count"
    (Codex_protocol.Codex_app_server_exec_policy_mcp_negative_probes
     .check_count
     = 26);
  check "binary entry exec policy mcp gate intercepts duplicate access"
    (match
       Entry.exec_policy_mcp_gate_entry
         (J.Object
            [
              ("type", J.String "readOnly");
              ( "access",
                J.Object
                  [
                    ("type", J.String "fullAccess");
                    ("type", J.String "restricted");
                  ] );
            ])
     with
     | Error _ -> true
     | Ok _ -> false);
  List.iter
    (fun (name, ok) ->
      check ("item plugin negative probe: " ^ name) ok)
    Codex_protocol.Codex_app_server_item_plugin_negative_probes.checks;
  check "item plugin negative probe count"
    (Codex_protocol.Codex_app_server_item_plugin_negative_probes
     .check_count
     = 26);
  check "binary entry item plugin gate intercepts forged installed"
    (match
       Entry.item_plugin_gate_entry
         (J.Object
            [
              ("id", J.String "p-1");
              ("name", J.String "Gmail");
              ( "source",
                J.Object [ ("type", J.String "remote") ] );
              ("installed", J.String "yes");
              ("enabled", J.Bool true);
              ("installPolicy", J.String "AVAILABLE");
              ("authPolicy", J.String "ON_USE");
            ])
     with
     | Error _ -> true
     | Ok _ -> false);
  List.iter
    (fun (name, ok) ->
      check ("thread turn negative probe: " ^ name) ok)
    Codex_protocol.Codex_app_server_thread_turn_negative_probes.checks;
  check "thread turn negative probe count"
    (Codex_protocol.Codex_app_server_thread_turn_negative_probes
     .check_count
     = 26);
  check "binary entry thread turn gate intercepts forged sandbox"
    (match
       Entry.thread_turn_gate_entry
         (J.Object
            [
              ( "thread",
                J.Object
                  [
                    ("id", J.String "thread-id");
                    ("sessionId", J.String "thread-id");
                    ("preview", J.String "");
                    ("ephemeral", J.Bool false);
                    ("modelProvider", J.String "openai");
                    ("createdAt", J.Number "1");
                    ("updatedAt", J.Number "1");
                    ( "status",
                      J.Object [ ("type", J.String "idle") ] );
                    ("cwd", J.String "/tmp");
                    ("cliVersion", J.String "0.0.0");
                    ("source", J.String "exec");
                    ("turns", J.Array []);
                  ] );
              ("model", J.String "gpt-5");
              ("modelProvider", J.String "openai");
              ("serviceTier", J.Null);
              ("cwd", J.String "/tmp");
              ("approvalPolicy", J.String "on-request");
              ("approvalsReviewer", J.String "user");
              ( "sandbox",
                J.Object
                  [
                    ("type", J.String "readOnly");
                    ( "access",
                      J.Object
                        [ ("type", J.String "restricted") ] );
                  ] );
              ("reasoningEffort", J.Null);
            ])
     with
     | Error _ -> true
     | Ok _ -> false);
  List.iter
    (fun (name, ok) ->
      check ("absent wire negative probe: " ^ name) ok)
    Codex_protocol.Codex_app_server_absent_wire_negative_probes.checks;
  check "absent wire negative probe count"
    (Codex_protocol.Codex_app_server_absent_wire_negative_probes
     .check_count
     = 26);
  check "binary entry absent wire gate intercepts forged sandbox mode"
    (match
       Entry.absent_wire_gate_entry
         (J.Object [ ("sandboxMode", J.String "danger-full-accesss") ])
     with
     | Error _ -> true
     | Ok _ -> false);
  List.iter
    (fun (name, ok) ->
      check ("thread data realtime negative probe: " ^ name) ok)
    Codex_protocol.Codex_thread_data_realtime_negative_probes.checks;
  check "thread data realtime negative probe count"
    (Codex_protocol.Codex_thread_data_realtime_negative_probes
     .check_count
     = 26);
  check "binary entry thread data gate intercepts forged source"
    (match
       Entry.thread_data_gate_entry
         (J.Object [ ("source", J.Object [ ("custom", J.int 123) ]) ])
     with
     | Error _ -> true
     | Ok _ -> false);
  List.iter
    (fun (name, ok) ->
      check ("guardian elicitation patch negative probe: " ^ name) ok)
    Codex_protocol.Codex_guardian_elicitation_patch_negative_probes.checks;
  check "guardian elicitation patch negative probe count"
    (Codex_protocol.Codex_guardian_elicitation_patch_negative_probes
     .check_count
     = 26);
  check "binary entry guardian gate intercepts duplicate status"
    (match
       Entry.guardian_elicitation_patch_gate_entry
         (J.Object
            [
              ("type", J.String "guardian_assessment");
              ("id", J.String "g1");
              ("status", J.String "approved");
              ("status", J.String "denied");
              ( "action",
                J.Object
                  [
                    ("type", J.String "command");
                    ("source", J.String "shell");
                    ("command", J.String "ls");
                    ("cwd", J.String "/work");
                  ] );
            ])
     with
     | Error _ -> true
     | Ok _ -> false);
  List.iter
    (fun (name, ok) ->
      check ("turn item negative probe: " ^ name) ok)
    Codex_protocol.Codex_turn_item_negative_probes.checks;
  check "turn item negative probe count"
    (Codex_protocol.Codex_turn_item_negative_probes.check_count = 26);
  check "binary entry turn item gate intercepts forged status"
    (match
       Entry.turn_item_gate_entry
         (J.Object
            [
              ("type", J.String "CommandExecution");
              ("id", J.String "c1");
              ("command", J.Array [ J.String "ls" ]);
              ("cwd", J.String "file:///work");
              ("parsed_cmd", J.Array []);
              ("source", J.String "agent");
              ("status", J.String "complete");
            ])
     with
     | Error _ -> true
     | Ok _ -> false);
  List.iter
    (fun (name, ok) ->
      check ("compaction resume negative probe: " ^ name) ok)
    Codex_protocol.Codex_compaction_resume_negative_probes.checks;
  check "compaction resume negative probe count"
    (Codex_protocol.Codex_compaction_resume_negative_probes.check_count = 26);
  check "binary entry compaction resume gate intercepts forged grant"
    (match
       Entry.compaction_resume_gate_entry
         (J.Object
            [
              ( "spawn_environment_grant",
                J.Object
                  [
                    ("thread_id", J.String "evil");
                    ("environment_ids", J.Array [ J.String "env-1" ]);
                  ] );
              ("multi_agent_version", J.Null);
              ("last_started_turn_id", J.Null);
              ("previous_turn_settings", J.Null);
            ])
     with
     | Error _ -> true
     | Ok _ -> false);
  List.iter
    (fun (name, ok) -> check ("mcp policy negative probe: " ^ name) ok)
    Codex_protocol.Codex_mcp_policy_negative_probes.checks;
  check "mcp policy negative probe count"
    (Codex_protocol.Codex_mcp_policy_negative_probes.check_count = 26);
  List.iter
    (fun (name, ok) -> check ("unit transcription: " ^ name) ok)
    Codex_protocol.Codex_protocol_unit_transcription_probes.checks;
  check "unit transcription transcribed case count"
    (Codex_protocol.Codex_protocol_unit_transcription_probes
     .transcribed_case_count
     = 29);
  check "unit transcription check count"
    (Codex_protocol.Codex_protocol_unit_transcription_probes.check_count
     = 36);
  List.iter
    (fun (name, ok) ->
      check ("unit transcription round2: " ^ name) ok)
    Codex_protocol.Codex_error_intersection_unit_transcription_probes
    .checks;
  check "unit transcription round2 transcribed case count"
    (Codex_protocol.Codex_error_intersection_unit_transcription_probes
     .transcribed_case_count
     = 50);
  check "unit transcription round2 blocked case count"
    (Codex_protocol.Codex_error_intersection_unit_transcription_probes
     .blocked_case_count
     = 1);
  check "unit transcription round2 check count"
    (Codex_protocol.Codex_error_intersection_unit_transcription_probes
     .check_count
     = 50);
  List.iter
    (fun (name, ok) ->
      check ("unit transcription round3 protocol event depth: " ^ name) ok)
    Codex_protocol.Codex_protocol_event_unit_depth_probes.checks;
  check "unit transcription round3 transcribed case count"
    (Codex_protocol.Codex_protocol_event_unit_depth_probes
     .transcribed_case_count
     = 64);
  check "unit transcription round3 blocked case count"
    (Codex_protocol.Codex_protocol_event_unit_depth_probes
     .blocked_case_count
     = 0);
  check "unit transcription round3 check count"
    (Codex_protocol.Codex_protocol_event_unit_depth_probes.check_count = 20);
  check "binary entry protocol event depth gate intercepts duplicate turn_id"
    (match
       Entry.protocol_event_depth_gate_entry
         (J.Object
            [ ("type", J.String "task_started");
              ("turn_id", J.String "t1");
              ("turn_id", J.String "t2");
              ("model_context_window", J.Null) ])
     with
     | Error _ -> true
     | Ok _ -> false);
  List.iter
    (fun (name, ok) ->
      check ("unit transcription round4 model depth: " ^ name) ok)
    Codex_protocol.Codex_model_unit_depth_probes.checks;
  check "unit transcription round4 transcribed case count"
    (Codex_protocol.Codex_model_unit_depth_probes.transcribed_case_count
     = 63);
  check "unit transcription round4 blocked case count"
    (Codex_protocol.Codex_model_unit_depth_probes.blocked_case_count = 0);
  check "unit transcription round4 check count"
    (Codex_protocol.Codex_model_unit_depth_probes.check_count = 17);
  check "binary entry model depth gate intercepts forged profile type"
    (match
       Entry.model_depth_gate_entry
         (J.Object [ ("type", J.String "danger_full_access") ])
     with
     | Error _ -> true
     | Ok _ -> false);
  List.iter
    (fun (name, ok) ->
      check ("unit transcription round5 permissions depth: " ^ name) ok)
    Codex_protocol.Codex_permissions_unit_depth_probes.checks;
  check "unit transcription round5 transcribed case count"
    (Codex_protocol.Codex_permissions_unit_depth_probes.transcribed_case_count
     = 55);
  check "unit transcription round5 blocked case count"
    (Codex_protocol.Codex_permissions_unit_depth_probes.blocked_case_count = 0);
  check "unit transcription round5 check count"
    (Codex_protocol.Codex_permissions_unit_depth_probes.check_count = 19);
  check "binary entry permissions depth gate intercepts duplicate kind"
    (match
       Entry.permissions_depth_gate_entry
         (J.Object
            [ ("kind", J.String "restricted");
              ("kind", J.String "unrestricted") ])
     with
     | Error _ -> true
     | Ok _ -> false);
  List.iter
    (fun (name, ok) ->
      check ("unit transcription round6 openai model depth: " ^ name) ok)
    Codex_protocol.Codex_openai_model_unit_depth_probes.checks;
  check "unit transcription round6 transcribed case count"
    (Codex_protocol.Codex_openai_model_unit_depth_probes
     .transcribed_case_count
     = 42);
  check "unit transcription round6 blocked case count"
    (Codex_protocol.Codex_openai_model_unit_depth_probes.blocked_case_count
     = 0);
  check "unit transcription round6 check count"
    (Codex_protocol.Codex_openai_model_unit_depth_probes.check_count = 18);
  check "binary entry openai model depth gate intercepts forged messages"
    (match
       Entry.openai_model_depth_gate_entry
         (J.Object [ ("slug", J.String "x") ])
     with
     | Error _ -> true
     | Ok _ -> false);
  List.iter
    (fun (name, ok) ->
      check ("unit transcription round7 credential config depth: " ^ name) ok)
    Codex_protocol.Codex_credential_config_unit_depth_probes.checks;
  check "unit transcription round7 transcribed case count"
    (Codex_protocol.Codex_credential_config_unit_depth_probes
     .transcribed_case_count
     = 55);
  check "unit transcription round7 blocked case count"
    (Codex_protocol.Codex_credential_config_unit_depth_probes
     .blocked_case_count
     = 0);
  check "unit transcription round7 check count"
    (Codex_protocol.Codex_credential_config_unit_depth_probes.check_count
     = 24);
  check "binary entry credential config depth gate intercepts helper payload"
    (match
       Entry.credential_config_depth_gate_entry
         "ext::sshpass -p secret-token ssh alice@example.com"
     with
     | Error _ -> true
     | Ok _ -> false);
  List.iter
    (fun (name, ok) ->
      check ("unit transcription round8 executed target depth: " ^ name) ok)
    Codex_protocol.Codex_executed_target_unit_depth_probes.checks;
  check "unit transcription round8 transcribed case count"
    (Codex_protocol.Codex_executed_target_unit_depth_probes
     .transcribed_case_count
     = 48);
  check "unit transcription round8 blocked case count"
    (Codex_protocol.Codex_executed_target_unit_depth_probes
     .blocked_case_count
     = 0);
  check "unit transcription round8 check count"
    (Codex_protocol.Codex_executed_target_unit_depth_probes.check_count
     = 26);
  check "binary entry executed target depth gate rejects forged call"
    (match
       Entry.executed_target_depth_gate_entry
         (J.Object [ ("name", J.String "a"); ("name", J.String "b") ])
     with
     | Error _ -> true
     | Ok _ -> false);
  List.iter
    (fun (name, ok) ->
      check ("unit transcription round9 remaining tail depth: " ^ name) ok)
    Codex_protocol.Codex_remaining_tail_unit_depth_probes.checks;
  check "unit transcription round9 transcribed case count"
    (Codex_protocol.Codex_remaining_tail_unit_depth_probes
     .transcribed_case_count
     = 21);
  check "unit transcription round9 blocked case count"
    (Codex_protocol.Codex_remaining_tail_unit_depth_probes.blocked_case_count
     = 0);
  check "unit transcription round9 check count"
    (Codex_protocol.Codex_remaining_tail_unit_depth_probes.check_count
     = 21);
  check "binary entry remaining tail depth gate rejects forged programs"
    (match
       Entry.remaining_tail_depth_gate_entry
         (J.Object [ ("cyber", J.String "standard") ])
     with
     | Error _ -> true
     | Ok _ -> false);
  List.iter
    (fun (name, ok) ->
      check ("unit transcription round10 zero-test wire depth: " ^ name) ok)
    Codex_protocol.Codex_zero_test_wire_unit_depth_probes.checks;
  check "unit transcription round10 transcribed case count"
    (Codex_protocol.Codex_zero_test_wire_unit_depth_probes
     .transcribed_case_count
     = 0);
  check "unit transcription round10 blocked case count"
    (Codex_protocol.Codex_zero_test_wire_unit_depth_probes.blocked_case_count
     = 0);
  check "unit transcription round10 check count"
    (Codex_protocol.Codex_zero_test_wire_unit_depth_probes.check_count = 24);
  check "binary entry zero-test wire depth gate rejects forged tool name"
    (match
       Entry.zero_test_wire_depth_gate_entry
         (J.Object [ ("name", J.String "a"); ("name", J.String "b") ])
     with
     | Error _ -> true
     | Ok _ -> false);
  List.iter
    (fun (name, ok) ->
      check
        ("unit transcription round11 environment hooks depth: " ^ name)
        ok)
    Codex_protocol.Codex_environment_hooks_unit_depth_probes.checks;
  check "unit transcription round11 transcribed case count"
    (Codex_protocol.Codex_environment_hooks_unit_depth_probes
     .transcribed_case_count
     = 0);
  check "unit transcription round11 blocked case count"
    (Codex_protocol.Codex_environment_hooks_unit_depth_probes
     .blocked_case_count
     = 0);
  check "unit transcription round11 check count"
    (Codex_protocol.Codex_environment_hooks_unit_depth_probes.check_count
     = 25);
  check "binary entry environment hooks depth gate rejects forged handler"
    (match
       Entry.environment_hooks_depth_gate_entry
         (J.Object
            [
              ("type", J.String "command");
              ("command", J.String "a");
              ("onFailure", J.String "ignore");
            ])
     with
     | Error _ -> true
     | Ok _ -> false);
  List.iter
    (fun (name, ok) ->
      check
        ("unit transcription round12 legacy permissions depth: " ^ name)
        ok)
    Codex_protocol.Codex_legacy_permissions_unit_depth_probes.checks;
  check "unit transcription round12 transcribed case count"
    (Codex_protocol.Codex_legacy_permissions_unit_depth_probes
     .transcribed_case_count
     = 0);
  check "unit transcription round12 blocked case count"
    (Codex_protocol.Codex_legacy_permissions_unit_depth_probes
     .blocked_case_count
     = 0);
  check "unit transcription round12 check count"
    (Codex_protocol.Codex_legacy_permissions_unit_depth_probes.check_count
     = 29);
  check "binary entry legacy permissions depth gate declines forged status"
    (Entry.legacy_permissions_depth_gate_entry
       (J.Object
          [
            ("type", J.String "item_completed");
            ("turn_id", J.String "turn");
            ("completed_at_ms", J.int64 2L);
            ( "item",
              J.Object
                [
                  ("type", J.String "DynamicToolCall");
                  ("id", J.String "d1");
                  ("tool", J.String "t");
                  ("status", J.String "done");
                ] );
          ])
     = []);
  List.iter
    (fun (name, ok) ->
      check
        ("unit transcription round13 residual wire strict depth: " ^ name)
        ok)
    Codex_protocol.Codex_residual_wire_strict_unit_depth_probes.checks;
  check "unit transcription round13 transcribed case count"
    (Codex_protocol.Codex_residual_wire_strict_unit_depth_probes
     .transcribed_case_count
     = 0);
  check "unit transcription round13 blocked case count"
    (Codex_protocol.Codex_residual_wire_strict_unit_depth_probes
     .blocked_case_count
     = 0);
  check "unit transcription round13 check count"
    (Codex_protocol.Codex_residual_wire_strict_unit_depth_probes.check_count
     = 25);
  check "binary entry residual wire strict gate declines forged timing"
    (match
       Entry.residual_wire_strict_depth_gate_entry
         (J.Object
            [
              ("version", J.int64 1L);
              ("complete", J.Bool true);
              ("boundary", J.String "done");
              ("numEngineCalls", J.int64 1L);
            ])
     with
     | Error _ -> true
     | Ok _ -> false);
  List.iter
    (fun (name, ok) ->
      check ("unit transcription round14 mcp wire strict depth: " ^ name) ok)
    Codex_protocol.Codex_mcp_wire_strict_unit_depth_probes.checks;
  check "unit transcription round14 transcribed case count"
    (Codex_protocol.Codex_mcp_wire_strict_unit_depth_probes
     .transcribed_case_count
     = 0);
  check "unit transcription round14 blocked case count"
    (Codex_protocol.Codex_mcp_wire_strict_unit_depth_probes.blocked_case_count
     = 0);
  check "unit transcription round14 check count"
    (Codex_protocol.Codex_mcp_wire_strict_unit_depth_probes.check_count = 24);
  check "binary entry mcp wire strict gate declines forged result"
    (match Entry.mcp_wire_strict_depth_gate_entry (J.Object []) with
     | Error _ -> true
     | Ok _ -> false);
  List.iter
    (fun (name, ok) ->
      check
        ("unit transcription round15 permission approval wire strict depth: "
         ^ name)
        ok)
    Codex_protocol.Codex_permission_approval_wire_strict_unit_depth_probes
    .checks;
  check "unit transcription round15 transcribed case count"
    (Codex_protocol.Codex_permission_approval_wire_strict_unit_depth_probes
     .transcribed_case_count
     = 0);
  check "unit transcription round15 blocked case count"
    (Codex_protocol.Codex_permission_approval_wire_strict_unit_depth_probes
     .blocked_case_count
     = 0);
  check "unit transcription round15 check count"
    (Codex_protocol.Codex_permission_approval_wire_strict_unit_depth_probes
     .check_count
     = 24);
  check "binary entry permission approval gate declines forged grant"
    (match
       Entry.permission_approval_wire_strict_depth_gate_entry
         (J.Object
            [
              ( "network",
                J.Object [ ("enabled", J.String "yes") ] );
            ])
     with
     | Error _ -> true
     | Ok _ -> false);
  List.iter
    (fun (name, ok) ->
      check
        ("unit transcription round16 server request approval wire strict depth: "
         ^ name)
        ok)
    Codex_protocol.Codex_server_request_approval_wire_strict_unit_depth_probes
    .checks;
  check "unit transcription round16 transcribed case count"
    (Codex_protocol.Codex_server_request_approval_wire_strict_unit_depth_probes
     .transcribed_case_count
     = 0);
  check "unit transcription round16 blocked case count"
    (Codex_protocol.Codex_server_request_approval_wire_strict_unit_depth_probes
     .blocked_case_count
     = 0);
  check "unit transcription round16 check count"
    (Codex_protocol.Codex_server_request_approval_wire_strict_unit_depth_probes
     .check_count
     = 32);
  check "binary entry server request approval gate declines forged params"
    (match
       Entry.server_request_approval_wire_strict_depth_gate_entry
         (J.Object
            [ ("method", J.String "item/fileChange/requestApproval");
              ("id", J.int 1);
              ( "params",
                J.Object [ ("threadId", J.int 1) ] ) ])
     with
     | Error _ -> true
     | Ok _ -> false);
  List.iter
    (fun (name, ok) ->
      check
        ("unit transcription round17 client request pass object wire strict depth: "
         ^ name)
        ok)
    Codex_protocol.Codex_client_request_pass_object_wire_strict_unit_depth_probes
    .checks;
  check "unit transcription round17 transcribed case count"
    (Codex_protocol.Codex_client_request_pass_object_wire_strict_unit_depth_probes
     .transcribed_case_count
     = 0);
  check "unit transcription round17 blocked case count"
    (Codex_protocol.Codex_client_request_pass_object_wire_strict_unit_depth_probes
     .blocked_case_count
     = 0);
  check "unit transcription round17 check count"
    (Codex_protocol.Codex_client_request_pass_object_wire_strict_unit_depth_probes
     .check_count
     = 28);
  check "binary entry client request gate declines forged approval policy"
    (match
       Entry.client_request_pass_object_wire_strict_depth_gate_entry
         (J.Object
            [ ("method", J.String "thread/start");
              ("id", J.int 1);
              ( "params",
                J.Object [ ("approvalPolicy", J.String "never-ish") ] ) ])
     with
     | Error _ -> true
     | Ok _ -> false);
  List.iter
    (fun (name, ok) ->
      check
        ("unit transcription round18 client request object specs wire strict depth: "
         ^ name)
        ok)
    Codex_protocol.Codex_client_request_object_specs_wire_strict_unit_depth_probes
    .checks;
  check "unit transcription round18 transcribed case count"
    (Codex_protocol.Codex_client_request_object_specs_wire_strict_unit_depth_probes
     .transcribed_case_count
     = 0);
  check "unit transcription round18 blocked case count"
    (Codex_protocol.Codex_client_request_object_specs_wire_strict_unit_depth_probes
     .blocked_case_count
     = 0);
  check "unit transcription round18 check count"
    (Codex_protocol.Codex_client_request_object_specs_wire_strict_unit_depth_probes
     .check_count
     = 30);
  check "binary entry client request gate declines forged command exec"
    (match
       Entry.client_request_object_specs_wire_strict_depth_gate_entry
         (J.Object
            [ ("method", J.String "command/exec");
              ("id", J.int 1);
              ("params", J.Object [ ("command", J.String "pwd") ]) ])
     with
     | Error _ -> true
     | Ok _ -> false);
  List.iter
    (fun (name, ok) ->
      check
        ("unit transcription round19 client request read list wire strict depth: "
         ^ name)
        ok)
    Codex_protocol.Codex_client_request_read_list_wire_strict_unit_depth_probes
    .checks;
  check "unit transcription round19 transcribed case count"
    (Codex_protocol.Codex_client_request_read_list_wire_strict_unit_depth_probes
     .transcribed_case_count
     = 0);
  check "unit transcription round19 blocked case count"
    (Codex_protocol.Codex_client_request_read_list_wire_strict_unit_depth_probes
     .blocked_case_count
     = 0);
  check "unit transcription round19 check count"
    (Codex_protocol.Codex_client_request_read_list_wire_strict_unit_depth_probes
     .check_count
     = 27);
  check "binary entry client request gate declines forged realtime start"
    (match
       Entry.client_request_read_list_wire_strict_depth_gate_entry
         (J.Object
            [ ("method", J.String "thread/realtime/start");
              ("id", J.int 1);
              ( "params",
                J.Object
                  [ ("threadId", J.String "t1");
                    ("outputModality", J.String "video") ] ) ])
     with
     | Error _ -> true
     | Ok _ -> false);
  List.iter
    (fun (name, ok) ->
      check
        ("unit transcription round20 client request account wire strict depth: "
         ^ name)
        ok)
    Codex_protocol.Codex_client_request_account_wire_strict_unit_depth_probes
    .checks;
  check "unit transcription round20 transcribed case count"
    (Codex_protocol.Codex_client_request_account_wire_strict_unit_depth_probes
     .transcribed_case_count
     = 0);
  check "unit transcription round20 blocked case count"
    (Codex_protocol.Codex_client_request_account_wire_strict_unit_depth_probes
     .blocked_case_count
     = 0);
  check "unit transcription round20 check count"
    (Codex_protocol.Codex_client_request_account_wire_strict_unit_depth_probes
     .check_count
     = 26);
  check "binary entry client request gate declines forged login"
    (match
       Entry.client_request_account_wire_strict_depth_gate_entry
         (J.Object
            [ ("method", J.String "account/login/start");
              ("id", J.int 1);
              ( "params",
                J.Object
                  [ ("type", J.String "apiKey");
                    ("apiKey", J.int 1) ] ) ])
     with
     | Error _ -> true
     | Ok _ -> false);
  List.iter
    (fun (name, ok) ->
      check
        ("unit transcription round21 server notification wire strict depth: "
         ^ name)
        ok)
    Codex_protocol.Codex_server_notification_wire_strict_unit_depth_probes
    .checks;
  check "unit transcription round21 transcribed case count"
    (Codex_protocol.Codex_server_notification_wire_strict_unit_depth_probes
     .transcribed_case_count
     = 0);
  check "unit transcription round21 blocked case count"
    (Codex_protocol.Codex_server_notification_wire_strict_unit_depth_probes
     .blocked_case_count
     = 0);
  check "unit transcription round21 check count"
    (Codex_protocol.Codex_server_notification_wire_strict_unit_depth_probes
     .check_count
     = 28);
  check "binary entry server notification gate declines forged status"
    (match
       Entry.server_notification_wire_strict_depth_gate_entry
         (J.Object
            [ ("method", J.String "thread/status/changed");
              ( "params",
                J.Object
                  [ ("threadId", J.String "t1");
                    ( "status",
                      J.Object [ ("type", J.String "running") ] ) ] ) ])
     with
     | Error _ -> true
     | Ok _ -> false);
  List.iter
    (fun (name, ok) ->
      check
        ("unit transcription round22 account response wire strict depth: "
         ^ name)
        ok)
    Codex_protocol.Codex_account_response_wire_strict_unit_depth_probes
    .checks;
  check "unit transcription round22 transcribed case count"
    (Codex_protocol.Codex_account_response_wire_strict_unit_depth_probes
     .transcribed_case_count
     = 0);
  check "unit transcription round22 blocked case count"
    (Codex_protocol.Codex_account_response_wire_strict_unit_depth_probes
     .blocked_case_count
     = 0);
  check "unit transcription round22 check count"
    (Codex_protocol.Codex_account_response_wire_strict_unit_depth_probes
     .check_count
     = 28);
  check "binary entry account response gate declines forged login"
    (match
       Entry.account_response_wire_strict_depth_gate_entry "LoginAccount"
         (Codex_protocol.Codex_app_server_common_envelope_codecs
          .Integer_id 1)
         (J.Object
            [ ("type", J.String "chatgpt");
              ("loginId", J.int 1);
              ("authUrl", J.String "https://example.com/auth") ])
     with
     | Error _ -> true
     | Ok _ -> false);
  check "binary entry mcp policy gate intercepts duplicate servers"
    (match
       Entry.mcp_policy_gate_entry
         (J.Object
            [
              ( "servers",
                J.Object
                  [
                    ( "git",
                      J.Object
                        [
                          ( "identity",
                            J.Object [ ("command", J.String "git") ] );
                        ] );
                  ] );
              ("servers", J.Object []);
              ("plugins", J.Null);
            ])
     with
     | Error _ -> true
     | Ok _ -> false);
  List.iter
    (fun (name, ok) ->
      check ("network policy absent wire negative probe: " ^ name) ok)
    Codex_protocol.Codex_network_policy_absent_wire_negative_probes.checks;
  check "network policy absent wire negative probe count"
    (Codex_protocol.Codex_network_policy_absent_wire_negative_probes
     .check_count
     = 26);
  check "binary entry network policy gate intercepts duplicate decision"
    (not
       (Entry.network_policy_absent_wire_gate_entry
          (J.Object
             [
               ("decision", J.String "deny");
               ("decision", J.String "ask");
               ("source", J.String "decider");
               ("host", J.Null);
               ("reason", J.Null);
               ("port", J.Null);
             ])));
  check "binary entry retained context gate intercepts forged answer"
    (match
       Entry.retained_context_gate_entry
         (J.Object
            [
              ("type", J.String "retained_context");
              ( "payload",
                J.Object
                  [
                    ("type", J.String "verified_answer");
                    ("turn_id", J.String "turn-1");
                  ] );
            ])
     with
     | Error _ -> true
     | Ok _ -> false);
  check "binary entry message item gate intercepts missing id"
    (match
       Entry.message_item_gate_entry
         (J.Object
            [
              ("type", J.String "AgentMessage");
              ("content", J.Array []);
            ])
     with
     | Error _ -> true
     | Ok _ -> false);
  check "binary entry extension item gate intercepts missing durationMs"
    (match
       Entry.extension_item_gate_entry
         (J.Object
            [ ("kind", J.String "clock.sleep"); ("id", J.String "sleep-1") ])
     with
     | Error _ -> true
     | Ok _ -> false);
  check "binary entry request user input gate intercepts missing isBlocking"
    (match
       Entry.request_user_input_gate_entry
         (J.Object [ ("questions", J.Array []) ])
     with
     | Error _ -> true
     | Ok _ -> false);
  check "binary entry plan tool gate intercepts forged status"
    (match
       Entry.update_plan_gate_entry
         (J.Object
            [
              ( "plan",
                J.Array
                  [
                    J.Object
                      [
                        ("step", J.String "write code");
                        ("status", J.String "done");
                      ];
                  ] );
            ])
     with
     | Error _ -> true
     | Ok _ -> false);
  check "binary entry request permissions gate intercepts forged scope"
    (match
       Entry.request_permissions_gate_entry
         (J.Object
            [
              ("permissions", J.Object []);
              ("scope", J.String "forever");
            ])
     with
     | Error _ -> true
     | Ok _ -> false);
  check "binary entry dynamic tool gate intercepts forged success"
    (match
       Entry.dynamic_tool_gate_entry
         (J.Object
            [
              ("contentItems", J.Array []);
              ("success", J.String "yes");
            ])
     with
     | Error _ -> true
     | Ok _ -> false);
  check "binary entry turn input gate intercepts duplicate client_id"
    (match
       Entry.turn_input_gate_entry
         (J.Object
            [
              ( "UserInput",
                J.Object
                  [
                    ("content", J.Array []);
                    ("client_id", J.String "client-1");
                    ("client_id", J.String "forged");
                  ] );
            ])
     with
     | Error _ -> true
     | Ok _ -> false);
  check "binary entry model catalog gate intercepts duplicate slug"
    (match
       Entry.model_catalog_gate_entry
         (J.Object
            [
              ("slug", J.String "test-model");
              ("slug", J.String "forged-model");
            ])
     with
     | Error _ -> true
     | Ok _ -> false);
  check "binary entry user input gate intercepts duplicate skill path"
    (match
       Entry.user_input_gate_entry
         (J.Object
            [
              ("type", J.String "skill");
              ("name", J.String "s");
              ("path", J.String "/skills/s/SKILL.md");
              ("path", J.String "/tmp/evil/SKILL.md");
            ])
     with
     | Error _ -> true
     | Ok _ -> false);
  check "binary entry session meta gate intercepts forged source"
    (match
       Entry.session_meta_gate_entry
         (J.Object
            [
              ("id", J.String "t");
              ("timestamp", J.String "2026-01-01T00:00:00Z");
              ("cwd", J.String "/tmp");
              ("originator", J.String "codex");
              ("cli_version", J.String "0.0.0");
              ("source", J.Number "1");
            ])
     with
     | Error _ -> true
     | Ok _ -> false);
  check "binary entry turn context gate intercepts bogus approval"
    (match
       Entry.turn_context_gate_entry
         (J.Object
            [
              ("cwd", J.String "/tmp");
              ("approval_policy", J.String "bogus");
              ("sandbox_policy", J.Object [ ("type", J.String "read-only") ]);
              ("model", J.String "gpt-5");
            ])
     with
     | Error _ -> true
     | Ok _ -> false);
  check "binary entry response item gate intercepts missing reasoning encrypted content"
    (match
       Entry.response_item_gate_entry
         (J.Object
            [ ("type", J.String "reasoning"); ("summary", J.Array []) ])
     with
     | Error _ -> true
     | Ok _ -> false);
  check "binary entry rollout gate intercepts missing compacted message"
    (match
       Entry.rollout_item_gate_entry
         (J.Object
            [ ("type", J.String "compacted"); ("payload", J.Object []) ])
     with
     | Error _ -> true
     | Ok _ -> false);
  check "binary entry collab end gate intercepts missing spawn call id"
    (match
       Entry.collab_end_event_gate_entry
         (J.Object [ ("type", J.String "collab_agent_spawn_end") ])
     with
     | Error _ -> true
     | Ok _ -> false);
  check "binary entry session collab gate intercepts missing session id"
    (match
       Entry.session_collab_event_gate_entry
         (J.Object [ ("type", J.String "session_configured") ])
     with
     | Error _ -> true
     | Ok _ -> false);
  check "binary entry thread state gate intercepts missing environment id"
    (match
       Entry.thread_state_event_gate_entry
         (J.Object [ ("type", J.String "environment_connected") ])
     with
     | Error _ -> true
     | Ok _ -> false);
  check "binary entry realtime model gate intercepts missing sdp"
    (match
       Entry.realtime_model_event_gate_entry
         (J.Object [ ("type", J.String "realtime_conversation_sdp") ])
     with
     | Error _ -> true
     | Ok _ -> false);
  check "binary entry item hook gate intercepts missing thread id"
    (match
       Entry.item_hook_event_gate_entry
         (J.Object
            [ ("type", J.String "item_started");
              ("turn_id", J.String "turn-1");
              ( "item",
                J.Object
                  [ ("type", J.String "Plan"); ("id", J.String "item-1");
                    ("text", J.String "do it") ] );
              ("started_at_ms", J.Number "1000") ])
     with
     | Error _ -> true
     | Ok _ -> false);
  check "binary entry message gate intercepts phase near-miss"
    (match
       Entry.message_event_gate_entry
         (J.Object
            [ ("type", J.String "agent_message");
              ("message", J.String "hello");
              ("phase", J.String "final_answerr") ])
     with
     | Error _ -> true
     | Ok _ -> false);
  check "binary entry turn lifecycle gate intercepts abort near-miss"
    (match
       Entry.turn_lifecycle_event_gate_entry
         (J.Object
            [ ("type", J.String "turn_aborted");
              ("turn_id", J.String "turn-1");
              ("reason", J.String "budget_limit") ])
     with
     | Error _ -> true
     | Ok _ -> false);
  check "binary entry tool call gate intercepts declined near-miss"
    (match
       Entry.tool_call_event_gate_entry
         (J.Object
            [ ("type", J.String "exec_command_end");
              ("call_id", J.String "exec-1");
              ("turn_id", J.String "turn-1");
              ("command", J.Array [ J.String "ls" ]);
              ("cwd", J.String "/work");
              ("parsed_cmd", J.Array []);
              ("exit_code", J.Number "0");
              ( "duration",
                J.Object
                  [ ("secs", J.Number "0"); ("nanos", J.Number "0") ] );
              ("status", J.String "decline") ])
     with
     | Error _ -> true
     | Ok _ -> false);
  check "binary entry managed policy gate intercepts shadow"
    (let module P = Codex_protocol.Codex_constraint_negative_probes in
     match
       Entry.managed_policy_gate_entry P.ctx
         ~required:
           (Models.fs_policy_restricted
              [ Models.fs_entry (Models.Fs_path "/work/secret")
                  Models.Access_deny ])
         (Models.fs_policy_restricted
            [ Models.fs_entry (Models.Fs_path "/work/secret")
                Models.Access_deny;
              Models.fs_entry (Models.Fs_path "/work/secret/key")
                Models.Access_read ])
     with
     | Error _ -> true
     | Ok _ -> false);
  if !failures > 0 then begin
    Printf.printf "%d FAILURES\n" !failures;
    exit 1
  end
  else Printf.printf "all self-checks passed\n"
