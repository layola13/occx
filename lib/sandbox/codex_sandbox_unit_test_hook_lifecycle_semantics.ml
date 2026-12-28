(* Sandbox unit-test twenty-first round: hook lifecycle-event
   decision cluster, pinned against production
   Codex_hook_lifecycle_event_decisions, semantic 1:1 only; no
   upstream test code copied.

   Machine recount first: upstream hooks crate 201 unique test
   names, 122 absent by name after round 20 (tool events).  This
   round pins all 7 events/compact.rs tests, all 8
   events/stop.rs tests, all 5 events/session_start.rs tests
   (continue_false_preserves_context_for_later_turns asserted
   for both the SessionStart and UserPromptSubmit arms), the 3
   remaining events/user_prompt_submit.rs tests, all 4
   events/interrupt_tests.rs tests and both
   events/session_end_tests.rs tests: 29 unique names, real-run
   against the lifecycle decision core transcribed this round.
   Remaining hooks tests: 93 absent by name, registered
   (engine/mod_tests 50, command_runner 16, failure_policy 5,
   schema 5, output_spill 4, legacy_notify 7, mcp_runner 3,
   declarations/types/schema_loader 3).

   Negative interception probes resident: compact
   decision:block is invalid wire, never a block; stop/prompt
   block without a non-empty reason fails, never blocks and
   never silently allows; continue:false overrides block;
   exit 2 without stderr fails instead of blocking and async
   exit 2 never blocks; async stop invalid stdout is ignored
   while sync fails; SubagentStart continue:false cannot stop
   the child; interrupt control fields are invalid wire and
   non-JSON stdout fails; SessionEnd successful block output
   is ignored and its failure policy never blocks; invalid
   JSON-looking session-start stdout fails instead of becoming
   context and drops encrypted context; failure-block policy
   converts failed compact/session-start runs to a stop.

   lion classification: A pure-semantic (wire decoding,
   decision folding, command-input shapes, matcher preview);
   C blocked platform unchanged (sandboxing launch windows
   tilde 1, windows-sandbox-rs 3).  platform_verified = false.
   ococ overlap registered only: ococ has no hook engine. *)

let platform_verified = false

let pinned_count = 29

let hooks_tests_total = 201

let hooks_tests_absent_by_name = 93

let residual_registry =
  [ ("sandboxing launch windows tilde", 1, "blocked-platform");
    ( "windows-sandbox-rs tests absent by name", 3,
      "blocked-platform" );
    ("hooks crate tests absent by name", 93, "registered-residual");
    ( "hook engine host wiring (runner execution)",
      1, "registered-residual" );
    ("sandbox -P profile wiring", 1, "registered-residual");
    ( "approved-hosts decider/remote transport",
      1, "registered-residual" ) ]

module L = Codex_hook_lifecycle_event_decisions
module E = Codex_hook_tool_event_decisions
module D = Codex_hook_dispatcher_selection
module J = Codex_linux_sandbox

let handler event_label event_name =
  E.make_handler ~event_label ~event_name

let pre_compact = handler "pre-compact" "PreCompact"
let post_compact = handler "post-compact" "PostCompact"
let stop = handler "stop" "Stop"
let session_start = handler "session-start" "SessionStart"
let subagent_start = handler "subagent-start" "SubagentStart"
let user_prompt = handler "user-prompt-submit" "UserPromptSubmit"
let interrupt = handler "interrupt" "Interrupt"
let session_end = handler "session-end" "SessionEnd"

let async h = { h with E.can_apply_control_effects = false }
let with_limit limit h = { h with E.additional_context_limit = limit }

let run exit_code stdout stderr = E.run_result exit_code stdout stderr

let entry kind text : E.entry = { E.kind; text }
let err text = entry E.Error_entry text
let warn text = entry E.Warning text
let feed text = entry E.Feedback text
let ctx text = entry E.Context text
let stop_e text = entry E.Stop_entry text

let contexts pairs =
  List.map (fun (context, limit) -> { E.context; limit }) pairs

let json_field key = function
  | J.JObject fields -> List.assoc_opt key fields
  | _ -> None

let checks =
  [ (* --- events/compact.rs --- *)
    ( "pre_compact_input_includes_lifecycle_metadata",
      let input =
        L.compact_command_input ~event_name:"PreCompact"
          ~session_id:"00000000-0000-4000-8000-000000000001"
          ~turn_id:"turn-1" ~agent_id:None ~agent_type:None
          ~transcript_path:None ~cwd:"/tmp" ~model:"gpt-test"
          ~trigger:"manual"
      in
      input
      = J.JObject
          [ ("session_id", J.JString "00000000-0000-4000-8000-000000000001");
            ("turn_id", J.JString "turn-1");
            ("transcript_path", J.JNull);
            ("cwd", J.JString "/tmp");
            ("hook_event_name", J.JString "PreCompact");
            ("model", J.JString "gpt-test");
            ("trigger", J.JString "manual") ] );
    ( "post_compact_input_includes_lifecycle_metadata",
      let input =
        L.compact_command_input ~event_name:"PostCompact"
          ~session_id:"00000000-0000-4000-8000-000000000002"
          ~turn_id:"turn-1" ~agent_id:None ~agent_type:None
          ~transcript_path:None ~cwd:"/tmp" ~model:"gpt-test"
          ~trigger:"manual"
      in
      json_field "hook_event_name" input = Some (J.JString "PostCompact")
      && json_field "session_id" input
         = Some (J.JString "00000000-0000-4000-8000-000000000002")
      && json_field "transcript_path" input = Some J.JNull
      && json_field "trigger" input = Some (J.JString "manual") );
    ( "block_decision_is_not_supported_for_pre_compact",
      let parsed =
        L.parse_completed_compact pre_compact
          (run (Some 0)
             {|{"decision":"block","reason":"policy blocked compaction"}|}
             "")
      in
      parsed.L.compact_status = D.Failed
      && (not parsed.L.compact_should_stop)
      && parsed.L.compact_entries
         = [ err "hook returned invalid PreCompact hook JSON output" ]
    );
    ( "continue_false_stops_before_compaction",
      let parsed =
        L.parse_completed_compact pre_compact
          (run (Some 0) {|{"continue":false,"stopReason":"nope"}|} "")
      in
      parsed.L.compact_status = D.Stopped
      && parsed.L.compact_should_stop
      && parsed.L.compact_stop_reason = Some "nope"
      && parsed.L.compact_entries = [ stop_e "nope" ] );
    ( "post_compact_continue_false_stops_after_compaction",
      let parsed =
        L.parse_completed_compact post_compact
          (run (Some 0)
             {|{"continue":false,"stopReason":"pause after compact"}|}
             "")
      in
      parsed.L.compact_status = D.Stopped
      && parsed.L.compact_should_stop
      && parsed.L.compact_stop_reason = Some "pause after compact"
      && parsed.L.compact_entries = [ stop_e "pause after compact" ] );
    ( "pre_compact_ignores_plain_stdout",
      let parsed =
        L.parse_completed_compact pre_compact
          (run (Some 0) "checking compact policy\n" "")
      in
      parsed.L.compact_status = D.Completed
      && parsed.L.compact_entries = []
      && not parsed.L.compact_should_stop );
    ( "post_compact_ignores_plain_stdout",
      let parsed =
        L.parse_completed_compact post_compact
          (run (Some 0) "logged compact summary\n" "")
      in
      parsed.L.compact_status = D.Completed
      && parsed.L.compact_entries = [] );
    (* --- events/stop.rs --- *)
    ( "block_decision_with_reason_sets_continuation_prompt",
      let parsed =
        L.parse_completed_stop stop
          (run (Some 0)
             {|{"decision":"block","reason":"retry with tests"}|} "")
      in
      (not parsed.L.stop_should_stop)
      && parsed.L.stop_stop_reason = None
      && parsed.L.stop_should_block
      && parsed.L.stop_block_reason = Some "retry with tests"
      && parsed.L.stop_continuation_fragments
         = [ { L.text = "retry with tests";
               hook_run_id = E.run_id stop } ]
      && parsed.L.stop_status = D.Blocked
      && parsed.L.stop_entries = [ feed "retry with tests" ] );
    ( "block_decision_without_reason_is_invalid",
      let parsed =
        L.parse_completed_stop stop
          (run (Some 0) {|{"decision":"block"}|} "")
      in
      let async_parsed =
        L.parse_completed_stop (async stop)
          (run (Some 0) {|{"decision":"block"}|} "")
      in
      (not parsed.L.stop_should_block)
      && parsed.L.stop_block_reason = None
      && parsed.L.stop_continuation_fragments = []
      && parsed.L.stop_status = D.Failed
      && parsed.L.stop_entries
         = [ err
               "Stop hook returned decision:block without a \
                non-empty reason" ]
      && async_parsed.L.stop_status = D.Completed
      && async_parsed.L.stop_entries = [] );
    ( "continue_false_overrides_block_decision",
      let parsed =
        L.parse_completed_stop stop
          (run (Some 0)
             {|{"continue":false,"stopReason":"done","decision":"block","reason":"keep going"}|}
             "")
      in
      parsed.L.stop_should_stop
      && parsed.L.stop_stop_reason = Some "done"
      && (not parsed.L.stop_should_block)
      && parsed.L.stop_block_reason = None
      && parsed.L.stop_continuation_fragments = []
      && parsed.L.stop_status = D.Stopped );
    ( "exit_code_two_uses_stderr_feedback_only",
      let parsed =
        L.parse_completed_stop stop
          (run (Some 2) "ignored stdout" "retry with tests")
      in
      (not parsed.L.stop_should_stop)
      && parsed.L.stop_should_block
      && parsed.L.stop_block_reason = Some "retry with tests"
      && parsed.L.stop_continuation_fragments
         = [ { L.text = "retry with tests";
               hook_run_id = E.run_id stop } ]
      && parsed.L.stop_status = D.Blocked );
    ( "exit_code_two_without_stderr_does_not_block",
      let parsed =
        L.parse_completed_stop stop (run (Some 2) "" "   ")
      in
      (not parsed.L.stop_should_block)
      && parsed.L.stop_status = D.Failed
      && parsed.L.stop_entries
         = [ err
               "Stop hook exited with code 2 but did not write a \
                continuation prompt to stderr" ] );
    ( "block_decision_with_blank_reason_fails_instead_of_blocking",
      let parsed =
        L.parse_completed_stop stop
          (run (Some 0) {|{"decision":"block","reason":"   "}|} "")
      in
      (not parsed.L.stop_should_block)
      && parsed.L.stop_status = D.Failed
      && parsed.L.stop_entries
         = [ err
               "Stop hook returned decision:block without a \
                non-empty reason" ] );
    ( "invalid_stdout_fails_instead_of_silently_nooping",
      let parsed =
        L.parse_completed_stop stop (run (Some 0) "not json" "")
      in
      let async_parsed =
        L.parse_completed_stop (async stop) (run (Some 0) "not json" "")
      in
      parsed.L.stop_status = D.Failed
      && parsed.L.stop_entries
         = [ err "hook returned invalid stop hook JSON output" ]
      && async_parsed.L.stop_status = D.Completed
      && async_parsed.L.stop_entries = [] );
    ( "aggregate_results_concatenates_blocking_reasons_in_declaration_order",
      let fragment text id = { L.text; hook_run_id = id } in
      let data reason id =
        { L.empty_stop_data with
          L.stop_should_block = true;
          stop_block_reason = Some reason;
          stop_continuation_fragments = [ fragment reason id ] }
      in
      let aggregate =
        L.aggregate_stop_results
          [ data "first" "run-1"; data "second" "run-2" ]
      in
      (not aggregate.L.stop_should_stop)
      && aggregate.L.stop_should_block
      && aggregate.L.stop_block_reason = Some "first\n\nsecond"
      && aggregate.L.stop_continuation_fragments
         = [ fragment "first" "run-1"; fragment "second" "run-2" ] );
    (* --- events/session_start.rs --- *)
    ( "plain_stdout_becomes_model_context",
      let parsed =
        L.parse_completed_session_start
          (with_limit (Some 7) session_start)
          (run (Some 0) "hello from hook\n" "")
      in
      (not parsed.L.start_should_stop)
      && parsed.L.start_contexts
         = contexts [ ("hello from hook", Some 7) ]
      && parsed.L.start_status = D.Completed
      && parsed.L.start_entries = [ ctx "hello from hook" ] );
    ( "continue_false_preserves_context_for_later_turns",
      (* SessionStart arm and the shared UserPromptSubmit arm. *)
      let parsed =
        L.parse_completed_session_start session_start
          (run (Some 0)
             {|{"continue":false,"stopReason":"pause","hookSpecificOutput":{"hookEventName":"SessionStart","additionalContext":"do not inject"}}|}
             "")
      in
      let prompt =
        L.parse_completed_user_prompt_submit user_prompt
          (run (Some 0)
             {|{"continue":false,"stopReason":"pause","decision":"block","reason":"ignored","hookSpecificOutput":{"hookEventName":"UserPromptSubmit","additionalContext":"do not inject"}}|}
             "")
      in
      parsed.L.start_should_stop
      && parsed.L.start_stop_reason = Some "pause"
      && parsed.L.start_contexts = contexts [ ("do not inject", None) ]
      && parsed.L.start_status = D.Stopped
      && parsed.L.start_entries
         = [ ctx "do not inject"; stop_e "pause" ]
      && prompt.L.prompt_should_stop
      && prompt.L.prompt_stop_reason = Some "pause"
      && prompt.L.prompt_contexts = contexts [ ("do not inject", None) ]
      && prompt.L.prompt_status = D.Stopped
      && prompt.L.prompt_entries
         = [ ctx "do not inject"; stop_e "pause" ] );
    ( "invalid_json_like_stdout_fails_instead_of_becoming_model_context",
      let stdout =
        {|{"hookSpecificOutput":{"hookEventName":"SessionStart"|}
      in
      let plain =
        L.parse_completed_session_start session_start
          ~encrypted_context:[ "sealed-memory" ]
          (run (Some 0) stdout "")
      in
      let blocking =
        L.parse_completed_session_start
          (E.with_failure_block session_start)
          ~encrypted_context:[ "sealed-memory" ]
          (run (Some 0) stdout "")
      in
      let reason =
        "SessionStart hook failed. This hook is configured to block \
         continuation on failure."
      in
      (not plain.L.start_should_stop)
      && plain.L.start_stop_reason = None
      && plain.L.start_contexts = []
      && plain.L.start_status = D.Failed
      && plain.L.start_entries
         = [ err "hook returned invalid session start JSON output" ]
      && blocking.L.start_should_stop
      && blocking.L.start_stop_reason = Some reason
      && blocking.L.start_contexts = []
      && blocking.L.start_status = D.Blocked
      && blocking.L.start_entries
         = [ err "hook returned invalid session start JSON output";
             feed reason ] );
    ( "subagent_start_plain_stdout_becomes_model_context",
      let parsed =
        L.parse_completed_session_start
          (with_limit (Some 4096) subagent_start)
          (run (Some 0) "hello from subagent hook\n" "")
      in
      (not parsed.L.start_should_stop)
      && parsed.L.start_contexts
         = contexts [ ("hello from subagent hook", Some 4096) ]
      && parsed.L.start_status = D.Completed
      && parsed.L.start_entries = [ ctx "hello from subagent hook" ]
    );
    ( "subagent_start_continue_false_is_ignored",
      let parsed =
        L.parse_completed_session_start subagent_start
          (run (Some 0)
             {|{"continue":false,"stopReason":"skip child","hookSpecificOutput":{"hookEventName":"SubagentStart","additionalContext":"child context"}}|}
             "")
      in
      (not parsed.L.start_should_stop)
      && parsed.L.start_stop_reason = None
      && parsed.L.start_contexts = contexts [ ("child context", None) ]
      && parsed.L.start_status = D.Completed
      && parsed.L.start_entries = [ ctx "child context" ] );
    (* --- events/user_prompt_submit.rs (remaining) --- *)
    ( "allowed_feedback_requires_explicit_continue_and_nonblank_reason",
      List.for_all
        (fun (stdout, feedback) ->
          let parsed =
            L.parse_completed_user_prompt_submit user_prompt
              (run (Some 0) stdout "")
          in
          (not parsed.L.prompt_should_stop)
          && parsed.L.prompt_stop_reason = None
          && parsed.L.prompt_contexts = []
          && parsed.L.prompt_status = D.Completed
          && parsed.L.prompt_entries
             = (match feedback with
                | Some text -> [ feed text ]
                | None -> []))
        [ ({|{"continue":true,"reason":"display only"}|},
           Some "display only");
          ({|{"reason":"ignored"}|}, None);
          ({|{"continue":true,"reason":"  "}|}, None);
          ({|{"continue":true}|}, None) ] );
    ( "claude_block_decision_blocks_processing",
      let parsed =
        L.parse_completed_user_prompt_submit user_prompt
          (run (Some 0)
             {|{"continue":true,"decision":"block","reason":"slow down","hookSpecificOutput":{"hookEventName":"UserPromptSubmit","additionalContext":"do not inject"}}|}
             "")
      in
      parsed.L.prompt_should_stop
      && parsed.L.prompt_stop_reason = Some "slow down"
      && parsed.L.prompt_contexts = contexts [ ("do not inject", None) ]
      && parsed.L.prompt_status = D.Blocked
      && parsed.L.prompt_entries
         = [ ctx "do not inject"; feed "slow down" ] );
    ( "claude_block_decision_requires_reason",
      let stdout =
        {|{"decision":"block","hookSpecificOutput":{"hookEventName":"UserPromptSubmit","additionalContext":"do not inject"}}|}
      in
      let parsed =
        L.parse_completed_user_prompt_submit user_prompt
          (run (Some 0) stdout "")
      in
      let async_parsed =
        L.parse_completed_user_prompt_submit (async user_prompt)
          (run (Some 0) stdout "")
      in
      (not parsed.L.prompt_should_stop)
      && parsed.L.prompt_contexts = []
      && parsed.L.prompt_status = D.Failed
      && parsed.L.prompt_entries
         = [ err
               "UserPromptSubmit hook returned decision:block \
                without a non-empty reason" ]
      && async_parsed.L.prompt_status = D.Completed
      && async_parsed.L.prompt_entries = [ ctx "do not inject" ] );
    (* --- events/interrupt_tests.rs --- *)
    ( "empty_stdout_succeeds",
      let parsed =
        L.parse_completed_interrupt interrupt (run (Some 0) "" "")
      in
      parsed.L.interrupt_status = D.Completed
      && parsed.L.interrupt_entries = [] );
    ( "system_message_becomes_warning",
      let parsed =
        L.parse_completed_interrupt interrupt
          (run (Some 0) {|{"systemMessage":"watch the tide"}|} "ignored")
      in
      parsed.L.interrupt_status = D.Completed
      && parsed.L.interrupt_entries = [ warn "watch the tide" ] );
    ( "invalid_json_outputs_fail",
      List.for_all
        (fun stdout ->
          let parsed =
            L.parse_completed_interrupt interrupt
              (run (Some 0) stdout "ignored")
          in
          parsed.L.interrupt_status = D.Failed
          && parsed.L.interrupt_entries
             = [ err "hook returned invalid interrupt hook JSON output" ])
        [ {|{"continue":true}|};
          {|{"stopReason":null}|};
          {|{"suppressOutput":false}|};
          {|{"decision":"block"}|};
          {|{"systemMessage":"watch the tide"|} ] );
    ( "other_failures_use_standard_errors",
      List.for_all
        (fun (exit_code, stdout, expected) ->
          let parsed =
            L.parse_completed_interrupt interrupt
              (run exit_code stdout "ignored")
          in
          parsed.L.interrupt_status = D.Failed
          && parsed.L.interrupt_entries = [ err expected ])
        [ (Some 0, "aloha", "Interrupt hook returned non-JSON stdout");
          (Some 2, "", "hook exited with code 2") ] );
    (* --- events/session_end_tests.rs --- *)
    ( "session_end_matches_other_reason",
      let handler order matcher =
        match
          D.make_handler
            Codex_hook_discovery_trust.Session_end matcher "echo hook"
            order
        with
        | Ok h -> h
        | Error _ -> failwith "valid matcher"
      in
      let selected =
        L.session_end_preview
          [ handler 0 (Some "clear");
            handler 1 (Some "other");
            handler 2 None ]
      in
      List.map (fun h -> h.D.display_order) selected = [ 1; 2 ] );
    ( "session_end_ignores_successful_output",
      let parsed =
        L.parse_completed_session_end session_end
          (run (Some 0)
             {|{"continue":false,"decision":"block","reason":"ignored"}|}
             "")
      in
      parsed.L.end_status = D.Completed && parsed.L.end_entries = [] );
    (* --- resident negative interception probes --- *)
    ( "probe_async_compact_continue_false_never_stops",
      let parsed =
        L.parse_completed_compact (async pre_compact)
          (run (Some 0)
             {|{"continue":false,"stopReason":"nope","systemMessage":"seen"}|}
             "")
      in
      parsed.L.compact_status = D.Completed
      && (not parsed.L.compact_should_stop)
      && parsed.L.compact_entries = [ warn "seen" ] );
    ( "probe_compact_unknown_field_and_failure_policy_stop",
      let invalid =
        L.parse_completed_compact pre_compact
          (run (Some 0) {|{"unexpectedField":true}|} "")
      in
      let blocking =
        L.parse_completed_compact
          (E.with_failure_block pre_compact)
          (run (Some 3) "" "boom")
      in
      invalid.L.compact_status = D.Failed
      && blocking.L.compact_status = D.Blocked
      && blocking.L.compact_should_stop
      && blocking.L.compact_stop_reason
         = Some
             "PreCompact hook failed. This hook is configured to \
              block continuation on failure."
      && blocking.L.compact_entries
         = [ err "boom";
             feed
               "PreCompact hook failed. This hook is configured to \
                block continuation on failure." ] );
    ( "probe_stop_aggregate_stop_suppresses_all_blocks",
      let blocker =
        L.parse_completed_stop stop
          (run (Some 0) {|{"decision":"block","reason":"keep"}|} "")
      in
      let stopper =
        L.parse_completed_stop stop
          (run (Some 0) {|{"continue":false,"stopReason":"done"}|} "")
      in
      let aggregate = L.aggregate_stop_results [ blocker; stopper ] in
      aggregate.L.stop_should_stop
      && aggregate.L.stop_stop_reason = Some "done"
      && (not aggregate.L.stop_should_block)
      && aggregate.L.stop_block_reason = None
      && aggregate.L.stop_continuation_fragments = [] );
    ( "probe_subagent_stop_block_wording_and_async_exit_two",
      let subagent_stop = handler "subagent-stop" "SubagentStop" in
      let invalid =
        L.parse_completed_stop subagent_stop
          (run (Some 0) {|{"decision":"block"}|} "")
      in
      let async_exit =
        L.parse_completed_stop (async stop)
          (run (Some 2) "" "retry")
      in
      invalid.L.stop_status = D.Failed
      && invalid.L.stop_entries
         = [ err
               "SubagentStop hook returned decision:block without a \
                non-empty reason" ]
      && async_exit.L.stop_status = D.Failed
      && (not async_exit.L.stop_should_block)
      && async_exit.L.stop_entries
         = [ err "hook exited with code 2" ] );
    ( "probe_user_prompt_exit_two_and_plain_context",
      let blocked =
        L.parse_completed_user_prompt_submit user_prompt
          (run (Some 2) "" "blocked by policy\n")
      in
      let async_exit =
        L.parse_completed_user_prompt_submit (async user_prompt)
          (run (Some 2) "" "blocked by policy\n")
      in
      let plain =
        L.parse_completed_user_prompt_submit user_prompt
          (run (Some 0) "extra context\n" "")
      in
      blocked.L.prompt_should_stop
      && blocked.L.prompt_stop_reason = Some "blocked by policy"
      && blocked.L.prompt_status = D.Blocked
      && blocked.L.prompt_entries = [ feed "blocked by policy" ]
      && async_exit.L.prompt_status = D.Failed
      && (not async_exit.L.prompt_should_stop)
      && plain.L.prompt_contexts = contexts [ ("extra context", None) ]
      && plain.L.prompt_entries = [ ctx "extra context" ] );
    ( "probe_interrupt_failure_policy_never_resumes",
      let parsed =
        L.parse_completed_interrupt
          (E.with_failure_block interrupt)
          (run (Some 0) "aloha" "")
      in
      parsed.L.interrupt_status = D.Blocked
      && parsed.L.interrupt_entries
         = [ err "Interrupt hook returned non-JSON stdout";
             feed
               "Interrupt hook failed. This hook is configured to \
                block continuation on failure." ] );
    ( "probe_session_end_failure_never_blocks_and_input_shape",
      let failed =
        L.parse_completed_session_end
          (E.with_failure_block session_end)
          (run (Some 2) "" "teardown boom")
      in
      let input =
        L.session_end_command_input ~session_id:"session-1"
          ~transcript_path:None ~cwd:"/tmp"
      in
      failed.L.end_status = D.Failed
      && failed.L.end_entries = [ err "teardown boom" ]
      && L.session_end_reason = "other"
      && L.session_end_default_timeout_sec = 1
      && L.session_end_max_timeout_sec = 3
      && json_field "reason" input = Some (J.JString "other")
      && json_field "hook_event_name" input
         = Some (J.JString "SessionEnd") );
    ( "probe_session_start_encrypted_context_retained_when_stopped",
      let parsed =
        L.parse_completed_session_start session_start
          ~encrypted_context:[ "sealed" ]
          (run (Some 0) {|{"continue":false,"stopReason":"pause"}|} "")
      in
      parsed.L.start_status = D.Stopped
      && parsed.L.start_contexts = contexts [ ("sealed", None) ] ) ]
