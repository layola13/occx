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
               {
                 client_id = None;
                 message = "hello";
                 images = None;
                 local_images = [];
                 text_elements = [];
                 extra = [];
               };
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
                      J.obj [ ("type", J.some (J.String "restricted")) ];
                    network = "restricted";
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
            event = Proto.Agent_message_event
              {
                message = "done";
                phase = Some Models.Phase_final_answer;
                memory_citation = None;
                extra = [];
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
  if !failures > 0 then begin
    Printf.printf "%d FAILURES\n" !failures;
    exit 1
  end
  else Printf.printf "all self-checks passed\n"
