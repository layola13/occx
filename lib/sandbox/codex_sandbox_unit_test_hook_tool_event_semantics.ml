(* Sandbox unit-test twentieth round: hook tool-event decision
   cluster, pinned against production
   Codex_hook_tool_event_decisions, semantic 1:1 only; no
   upstream test code copied.

   Machine recount first: upstream hooks crate 201 unique test
   names, 154 absent by name after round 19 (dispatcher/matcher
   22 pinned).  This round pins all 17 events/pre_tool_use.rs
   tests, all 11 events/post_tool_use.rs tests (4 names shared
   with pre_tool_use, both arms asserted in one check), all 4
   events/permission_request.rs tests and all 4
   engine/output_parser.rs tests: 32 unique names, real-run
   against the output-parser and parse_completed decision core
   transcribed this round.  Remaining hooks tests: 122 absent
   by name, registered.

   Negative interception probes resident: unsupported universal
   fields invalidate PreToolUse/PermissionRequest decisions;
   deny/block without a reason never blocks and never silently
   allows with a rewrite; updatedInput without allow and
   reason-without-decision are invalid; async handlers cannot
   block/rewrite/decide; environment-sourced allow is
   suppressed while its deny still stands; exit 2 without
   stderr fails instead of blocking; unknown fields and wrong
   hookEventName types reject structured output; failure-block
   policy converts a failed permission hook to deny.

   lion classification: A pure-semantic (wire decoding,
   decision folding, command-input shapes); C blocked platform
   unchanged (sandboxing launch windows tilde 1,
   windows-sandbox-rs 3).  platform_verified = false.  ococ
   overlap registered only: ococ has no hook engine. *)

let platform_verified = false

let pinned_count = 32

let hooks_tests_total = 201

let hooks_tests_absent_by_name = 122

let residual_registry =
  [ ("sandboxing launch windows tilde", 1, "blocked-platform");
    ( "windows-sandbox-rs tests absent by name", 3,
      "blocked-platform" );
    ("hooks crate tests absent by name", 122, "registered-residual");
    ( "hook engine host wiring (runner execution)",
      1, "registered-residual" );
    ("sandbox -P profile wiring", 1, "registered-residual");
    ( "approved-hosts decider/remote transport",
      1, "registered-residual" ) ]

module E = Codex_hook_tool_event_decisions
module D = Codex_hook_dispatcher_selection
module J = Codex_linux_sandbox

let pre_handler =
  E.make_handler ~event_label:"pre-tool-use" ~event_name:"PreToolUse"

let post_handler =
  E.make_handler ~event_label:"post-tool-use"
    ~event_name:"PostToolUse"

let permission_handler =
  E.make_handler ~event_label:"permission-request"
    ~event_name:"PermissionRequest"

let async handler = { handler with E.can_apply_control_effects = false }

let request tool_use_id =
  { E.session_id = "session-1";
    turn_id = "turn-1";
    agent_id = None;
    agent_type = None;
    transcript_path = None;
    cwd = "/tmp";
    tool_cwd_uri = None;
    model = "gpt-test";
    permission_mode = "default";
    tool_name = "Bash";
    tool_input = J.JObject [ ("command", J.JString "echo hello") ];
    tool_use_id;
    parent_tool_use_id = None;
    tool_target_is_remote = None;
    review_only = false }

let entry kind text = { E.kind; text }

let checks =
  [ (* --- events/pre_tool_use.rs + post_tool_use.rs shared --- *)
    ( "command_input_uses_request_tool_name",
      let req =
        { (request "call-apply-patch") with tool_name = "apply_patch" }
      in
      E.json_field "tool_name" (E.pre_tool_use_command_input req)
      = Some (J.JString "apply_patch")
      && E.json_field "tool_name"
           (E.post_tool_use_command_input req
              (J.JObject [ ("ok", J.JBool true) ]))
         = Some (J.JString "apply_patch") );
    ( "additional_context_is_recorded",
      let handler =
        { pre_handler with E.additional_context_limit = Some 13 }
      in
      let parsed =
        E.parse_completed_pre_tool_use handler
          (E.run_result (Some 0)
             "{\"hookSpecificOutput\":{\"hookEventName\":\"PreToolUse\",\"permissionDecision\":\"deny\",\"permissionDecisionReason\":\"do not run that\",\"additionalContext\":\"nope\"}}"
             "")
      in
      parsed.E.pre_should_block
      && parsed.E.pre_block_reason_result = Some "do not run that"
      && parsed.E.pre_contexts
         = [ { E.context = "nope"; limit = Some 13 } ]
      && parsed.E.pre_status = D.Blocked
      && parsed.E.pre_entries
         = [ entry E.Context "nope";
             entry E.Feedback "do not run that" ]
      &&
      let handler =
        { post_handler with E.additional_context_limit = Some 17 }
      in
      let parsed =
        E.parse_completed_post_tool_use handler
          (E.run_result (Some 0)
             "{\"hookSpecificOutput\":{\"hookEventName\":\"PostToolUse\",\"additionalContext\":\"Remember the bash cleanup note.\"}}"
             "")
      in
      (not parsed.E.post_should_block_result)
      && parsed.E.post_contexts
         = [ { E.context = "Remember the bash cleanup note.";
               limit = Some 17 } ]
      && parsed.E.post_feedback = []
      && parsed.E.post_entries
         = [ entry E.Context "Remember the bash cleanup note." ] );
    ( "preview_and_completed_run_ids_include_tool_use_id",
      E.run_id_for_tool_use pre_handler "tool-call-123"
      = "pre-tool-use:0:/tmp/hooks.json:tool-call-123"
      && E.run_id_for_tool_use post_handler "tool-call-456"
         = "post-tool-use:0:/tmp/hooks.json:tool-call-456" );
    ( "serialization_failure_run_ids_include_tool_use_id",
      let completed =
        E.serialization_failure_events_for_tool_use [ pre_handler ]
          "serialize failed" "tool-call-123"
      in
      List.length completed = 1
      && (List.hd completed).E.completed_run_id
         = "pre-tool-use:0:/tmp/hooks.json:tool-call-123"
      &&
      let handler = E.with_failure_block pre_handler in
      let completed =
        E.serialization_failure_events_for_tool_use [ handler ]
          "serialize failed" "tool-call-123"
      in
      E.failure_block_reason_of_completed completed
      = Some
          "PreToolUse hook failed. This hook is configured to \
           block continuation on failure."
      && (List.hd completed).E.completed_status = D.Blocked
      &&
      let completed =
        E.serialization_failure_events_for_tool_use [ post_handler ]
          "serialize failed" "tool-call-456"
      in
      List.length completed = 1
      && (List.hd completed).E.completed_run_id
         = "post-tool-use:0:/tmp/hooks.json:tool-call-456" );
    (* --- events/pre_tool_use.rs --- *)
    ( "command_input_marks_recorded_reviews_and_omits_live_marker",
      let req = request "call-review" in
      let live = E.pre_tool_use_command_input req in
      E.json_field "review_only" live = None
      &&
      let reviewed =
        E.pre_tool_use_command_input { req with review_only = true }
      in
      E.json_field "review_only" reviewed = Some (J.JBool true)
      && (match (live, reviewed) with
          | J.JObject live_fields, J.JObject reviewed_fields ->
              reviewed_fields
              = live_fields @ [ ("review_only", J.JBool true) ]
          | _ -> false) );
    ( "command_input_uses_tool_cwd_with_its_own_path_convention",
      let req = request "call-cwd" in
      let original = E.pre_tool_use_command_input req in
      List.for_all
        (fun (uri, expected) ->
          let actual =
            E.pre_tool_use_command_input
              { req with tool_cwd_uri = Some uri }
          in
          match (original, actual) with
          | J.JObject original_fields, J.JObject actual_fields ->
              actual_fields
              = List.map
                  (fun (key, value) ->
                    if key = "cwd" then (key, J.JString expected)
                    else (key, value))
                  original_fields
          | _ -> false)
        [ ("file:///repo-B", "/repo-B");
          ("file:///C:/repo-B", "C:\\repo-B") ] );
    ( "permission_decision_deny_blocks_processing",
      let parsed =
        E.parse_completed_pre_tool_use pre_handler
          (E.run_result (Some 0)
             "{\"hookSpecificOutput\":{\"hookEventName\":\"PreToolUse\",\"permissionDecision\":\"deny\",\"permissionDecisionReason\":\"do not run that\"}}"
             "")
      in
      parsed.E.pre_should_block
      && parsed.E.pre_block_reason_result = Some "do not run that"
      && parsed.E.pre_contexts = []
      && parsed.E.pre_updated_input_result = None
      && parsed.E.pre_status = D.Blocked
      && parsed.E.pre_entries
         = [ entry E.Feedback "do not run that" ] );
    ( "permission_decision_allow_can_update_input",
      let parsed =
        E.parse_completed_pre_tool_use pre_handler
          (E.run_result (Some 0)
             "{\"hookSpecificOutput\":{\"hookEventName\":\"PreToolUse\",\"permissionDecision\":\"allow\",\"updatedInput\":{\"command\":\"echo rewritten\"}}}"
             "")
      in
      (not parsed.E.pre_should_block)
      && parsed.E.pre_block_reason_result = None
      && parsed.E.pre_contexts = []
      && parsed.E.pre_updated_input_result
         = Some
             (J.JObject [ ("command", J.JString "echo rewritten") ])
      && parsed.E.pre_status = D.Completed
      && parsed.E.pre_entries = [] );
    ( "last_completed_updated_input_wins",
      let later_configured =
        { (E.parse_completed_pre_tool_use pre_handler
             (E.run_result (Some 0)
                "{\"hookSpecificOutput\":{\"hookEventName\":\"PreToolUse\",\"permissionDecision\":\"allow\",\"updatedInput\":{\"command\":\"echo configured later\"}}}"
                ""))
          with
          E.pre_completion_order = 0 }
      in
      let earlier_configured =
        { (E.parse_completed_pre_tool_use pre_handler
             (E.run_result (Some 0)
                "{\"hookSpecificOutput\":{\"hookEventName\":\"PreToolUse\",\"permissionDecision\":\"allow\",\"updatedInput\":{\"command\":\"echo finished later\"}}}"
                ""))
          with
          E.pre_completion_order = 1 }
      in
      E.latest_updated_input [ later_configured; earlier_configured ]
      = Some
          (J.JObject [ ("command", J.JString "echo finished later") ])
      && E.latest_updated_input
           [ earlier_configured; later_configured ]
         = Some
             (J.JObject
                [ ("command", J.JString "echo finished later") ]) );
    ( "permission_decision_allow_without_updated_input_fails_open",
      let stdout =
        "{\"hookSpecificOutput\":{\"hookEventName\":\"PreToolUse\",\"permissionDecision\":\"allow\",\"additionalContext\":\"preserved\"}}"
      in
      let parsed =
        E.parse_completed_pre_tool_use pre_handler
          (E.run_result (Some 0) stdout "")
      in
      (not parsed.E.pre_should_block)
      && parsed.E.pre_contexts = []
      && parsed.E.pre_updated_input_result = None
      && parsed.E.pre_status = D.Failed
      && parsed.E.pre_entries
         = [ entry E.Error_entry
               "PreToolUse hook returned unsupported \
                permissionDecision:allow" ]
      &&
      let parsed =
        E.parse_completed_pre_tool_use (async pre_handler)
          (E.run_result (Some 0) stdout "")
      in
      parsed.E.pre_status = D.Completed
      && parsed.E.pre_entries = [ entry E.Context "preserved" ] );
    ( "deprecated_block_decision_blocks_processing",
      let parsed =
        E.parse_completed_pre_tool_use pre_handler
          (E.run_result (Some 0)
             "{\"decision\":\"block\",\"reason\":\"do not run that\"}"
             "")
      in
      parsed.E.pre_should_block
      && parsed.E.pre_block_reason_result = Some "do not run that"
      && parsed.E.pre_status = D.Blocked
      && parsed.E.pre_entries
         = [ entry E.Feedback "do not run that" ] );
    ( "deprecated_block_decision_with_additional_context_blocks_processing",
      let parsed =
        E.parse_completed_pre_tool_use pre_handler
          (E.run_result (Some 0)
             "{\"decision\":\"block\",\"reason\":\"do not run that\",\"hookSpecificOutput\":{\"hookEventName\":\"PreToolUse\",\"additionalContext\":\"remember this\"}}"
             "")
      in
      parsed.E.pre_should_block
      && parsed.E.pre_contexts
         = [ { E.context = "remember this"; limit = None } ]
      && parsed.E.pre_status = D.Blocked
      && parsed.E.pre_entries
         = [ entry E.Context "remember this";
             entry E.Feedback "do not run that" ] );
    ( "unsupported_permission_decision_fails_open",
      let parsed =
        E.parse_completed_pre_tool_use pre_handler
          (E.run_result (Some 0)
             "{\"hookSpecificOutput\":{\"hookEventName\":\"PreToolUse\",\"permissionDecision\":\"ask\",\"permissionDecisionReason\":\"please confirm\"}}"
             "")
      in
      (not parsed.E.pre_should_block)
      && parsed.E.pre_status = D.Failed
      && parsed.E.pre_entries
         = [ entry E.Error_entry
               "PreToolUse hook returned unsupported \
                permissionDecision:ask" ] );
    ( "deprecated_approve_decision_fails_open",
      let parsed =
        E.parse_completed_pre_tool_use pre_handler
          (E.run_result (Some 0) "{\"decision\":\"approve\"}" "")
      in
      (not parsed.E.pre_should_block)
      && parsed.E.pre_status = D.Failed
      && parsed.E.pre_entries
         = [ entry E.Error_entry
               "PreToolUse hook returned unsupported \
                decision:approve" ] );
    ( "plain_stdout_is_ignored",
      let parsed =
        E.parse_completed_pre_tool_use pre_handler
          (E.run_result (Some 0) "hook ran successfully\n" "")
      in
      (not parsed.E.pre_should_block)
      && parsed.E.pre_status = D.Completed
      && parsed.E.pre_entries = [] );
    ( "invalid_json_like_stdout_fails_instead_of_becoming_noop",
      let parsed =
        E.parse_completed_pre_tool_use pre_handler
          (E.run_result (Some 0) "{\"decision\":\n" "")
      in
      (not parsed.E.pre_should_block)
      && parsed.E.pre_status = D.Failed
      && parsed.E.pre_entries
         = [ entry E.Error_entry
               "hook returned invalid pre-tool-use JSON output" ] );
    ( "exit_code_two_blocks_processing",
      let parsed =
        E.parse_completed_pre_tool_use pre_handler
          (E.run_result (Some 2) "" "blocked by policy\n")
      in
      parsed.E.pre_should_block
      && parsed.E.pre_block_reason_result = Some "blocked by policy"
      && parsed.E.pre_status = D.Blocked
      && parsed.E.pre_entries
         = [ entry E.Feedback "blocked by policy" ] );
    (* --- events/post_tool_use.rs --- *)
    ( "command_input_uses_execution_cwd_path_convention",
      let req = request "call-cwd" in
      let response = J.JObject [ ("ok", J.JBool true) ] in
      let original = E.post_tool_use_command_input req response in
      List.for_all
        (fun (uri, expected) ->
          let actual =
            E.post_tool_use_command_input
              { req with tool_cwd_uri = Some uri }
              response
          in
          match (original, actual) with
          | J.JObject original_fields, J.JObject actual_fields ->
              actual_fields
              = List.map
                  (fun (key, value) ->
                    if key = "cwd" then (key, J.JString expected)
                    else (key, value))
                  original_fields
          | _ -> false)
        [ ("file:///repo-B", "/repo-B");
          ("file:///C:/repo-B", "C:\\repo-B") ] );
    ( "block_decision_stops_normal_processing",
      let parsed =
        E.parse_completed_post_tool_use post_handler
          (E.run_result (Some 0)
             "{\"decision\":\"block\",\"reason\":\"bash output looked sketchy\"}"
             "")
      in
      parsed.E.post_should_block_result
      && parsed.E.post_contexts = []
      && parsed.E.post_feedback = [ "bash output looked sketchy" ]
      && parsed.E.post_status = D.Blocked );
    ( "unsupported_updated_mcp_tool_output_fails_open",
      let stdout =
        "{\"hookSpecificOutput\":{\"hookEventName\":\"PostToolUse\",\"updatedMCPToolOutput\":{\"ok\":true},\"additionalContext\":\"preserved\"}}"
      in
      let parsed =
        E.parse_completed_post_tool_use post_handler
          (E.run_result (Some 0) stdout "")
      in
      (not parsed.E.post_should_block_result)
      && parsed.E.post_contexts = []
      && parsed.E.post_feedback = []
      && parsed.E.post_status = D.Failed
      && parsed.E.post_entries
         = [ entry E.Error_entry
               "PostToolUse hook returned unsupported \
                updatedMCPToolOutput" ]
      &&
      let parsed =
        E.parse_completed_post_tool_use (async post_handler)
          (E.run_result (Some 0) stdout "")
      in
      parsed.E.post_status = D.Completed
      && parsed.E.post_entries = [ entry E.Context "preserved" ] );
    ( "exit_two_blocks_with_feedback",
      let parsed =
        E.parse_completed_post_tool_use post_handler
          (E.run_result (Some 2) "" "post hook says pause")
      in
      parsed.E.post_should_block_result
      && parsed.E.post_feedback = [ "post hook says pause" ]
      && parsed.E.post_status = D.Blocked );
    ( "continue_false_stops_with_reason",
      let parsed =
        E.parse_completed_post_tool_use post_handler
          (E.run_result (Some 0)
             "{\"continue\":false,\"stopReason\":\"halt after bash output\",\"reason\":\"post-tool hook says stop\"}"
             "")
      in
      (not parsed.E.post_should_block_result)
      && parsed.E.post_feedback = [ "post-tool hook says stop" ]
      && parsed.E.post_status = D.Stopped
      && parsed.E.post_entries
         = [ entry E.Stop_entry "halt after bash output" ] );
    ( "continue_false_without_reason_synthesizes_feedback",
      let parsed =
        E.parse_completed_post_tool_use post_handler
          (E.run_result (Some 0) "{\"continue\":false}" "")
      in
      (not parsed.E.post_should_block_result)
      && parsed.E.post_feedback
         = [ "PostToolUse hook stopped execution" ]
      && parsed.E.post_status = D.Stopped
      && parsed.E.post_entries
         = [ entry E.Stop_entry "PostToolUse hook stopped execution" ]
      );
    ( "plain_stdout_is_ignored_for_post_tool_use",
      let parsed =
        E.parse_completed_post_tool_use post_handler
          (E.run_result (Some 0) "plain text only" "")
      in
      (not parsed.E.post_should_block_result)
      && parsed.E.post_status = D.Completed
      && parsed.E.post_entries = [] );
    (* --- events/permission_request.rs --- *)
    ( "command_input_uses_approval_cwd_path_convention",
      let req =
        { (request "call-cwd") with
          cwd = "/local";
          tool_name = "Bash";
          model = "test" }
      in
      let original = E.permission_request_command_input req in
      List.for_all
        (fun (uri, expected) ->
          let actual =
            E.permission_request_command_input
              { req with tool_cwd_uri = Some uri }
          in
          match (original, actual) with
          | J.JObject original_fields, J.JObject actual_fields ->
              actual_fields
              = List.map
                  (fun (key, value) ->
                    if key = "cwd" then (key, J.JString expected)
                    else (key, value))
                  original_fields
          | _ -> false)
        [ ("file:///repo-B", "/repo-B");
          ("file:///C:/repo-B", "C:\\repo-B") ] );
    ( "permission_request_deny_overrides_earlier_allow",
      E.resolve_permission_request_decision
        [ E.Allow; E.Deny "repo deny" ]
      = Some (E.Deny "repo deny")
      && E.resolve_permission_request_decision
           [ E.Deny "first"; E.Allow ]
         = Some (E.Deny "first") );
    ( "permission_request_returns_allow_when_no_handler_denies",
      E.resolve_permission_request_decision [ E.Allow; E.Allow ]
      = Some E.Allow );
    ( "permission_request_returns_none_when_no_handler_decides",
      E.resolve_permission_request_decision [] = None );
    (* --- engine/output_parser.rs --- *)
    ( "structured_output_rejects_invalid_shapes_and_types",
      List.for_all
        (fun stdout -> E.parse_user_prompt_submit stdout = None)
        [ "[]"; "{\"systemMessage\":123}";
          "{\"hookSpecificOutput\":{\"hookEventName\":\"UserPromptSubmit\",\"additionalContext\":123}}";
          "{\"hookSpecificOutput\":{\"additionalContext\":\"missing event name\"}}";
          "{\"hookSpecificOutput\":{\"hookEventName\":\"UserPromptSubmit\",\"updatedInput\":{}}}";
          "{\"unexpectedField\":true}"; "{" ] );
    ( "permission_request_rejects_reserved_updated_input_field",
      match
        E.parse_permission_request
          "{\"continue\":true,\"hookSpecificOutput\":{\"hookEventName\":\"PermissionRequest\",\"decision\":{\"behavior\":\"allow\",\"updatedInput\":{}}}}"
      with
      | Some parsed ->
          parsed.E.permission_invalid_reason
          = Some
              "PermissionRequest hook returned unsupported \
               updatedInput"
          && parsed.E.permission_decision = None
      | None -> false );
    ( "permission_request_rejects_reserved_updated_permissions_field",
      match
        E.parse_permission_request
          "{\"continue\":true,\"hookSpecificOutput\":{\"hookEventName\":\"PermissionRequest\",\"decision\":{\"behavior\":\"allow\",\"updatedPermissions\":{}}}}"
      with
      | Some parsed ->
          parsed.E.permission_invalid_reason
          = Some
              "PermissionRequest hook returned unsupported \
               updatedPermissions"
          && parsed.E.permission_decision = None
      | None -> false );
    ( "permission_request_rejects_reserved_interrupt_field",
      match
        E.parse_permission_request
          "{\"continue\":true,\"hookSpecificOutput\":{\"hookEventName\":\"PermissionRequest\",\"decision\":{\"behavior\":\"allow\",\"interrupt\":true}}}"
      with
      | Some parsed ->
          parsed.E.permission_invalid_reason
          = Some
              "PermissionRequest hook returned unsupported \
               interrupt:true"
          && parsed.E.permission_decision = None
      | None -> false );
    (* --- negative interception probes (resident) --- *)
    ( "probe_unsupported_universal_invalidates_decisions",
      let pre =
        E.parse_completed_pre_tool_use pre_handler
          (E.run_result (Some 0)
             "{\"continue\":false,\"hookSpecificOutput\":{\"hookEventName\":\"PreToolUse\",\"permissionDecision\":\"allow\",\"updatedInput\":{\"command\":\"echo x\"}}}"
             "")
      in
      pre.E.pre_status = D.Failed
      && pre.E.pre_updated_input_result = None
      &&
      let permission =
        E.parse_completed_permission_request permission_handler
          (E.run_result (Some 0)
             "{\"suppressOutput\":true,\"hookSpecificOutput\":{\"hookEventName\":\"PermissionRequest\",\"decision\":{\"behavior\":\"allow\"}}}"
             "")
      in
      permission.E.permission_status = D.Failed
      && permission.E.permission_decision_result = None );
    ( "probe_deny_or_block_without_reason_never_applies",
      let pre =
        E.parse_completed_pre_tool_use pre_handler
          (E.run_result (Some 0)
             "{\"hookSpecificOutput\":{\"hookEventName\":\"PreToolUse\",\"permissionDecision\":\"deny\",\"permissionDecisionReason\":\"  \"}}"
             "")
      in
      (not pre.E.pre_should_block) && pre.E.pre_status = D.Failed
      &&
      let post =
        E.parse_completed_post_tool_use post_handler
          (E.run_result (Some 0) "{\"decision\":\"block\"}" "")
      in
      (not post.E.post_should_block_result)
      && post.E.post_status = D.Failed
      && post.E.post_feedback = [] );
    ( "probe_updated_input_without_allow_and_reason_without_decision",
      (match
         E.parse_pre_tool_use
           "{\"hookSpecificOutput\":{\"hookEventName\":\"PreToolUse\",\"updatedInput\":{\"command\":\"echo x\"}}}"
       with
       | Some parsed ->
           parsed.E.pre_invalid_reason
           = Some
               "PreToolUse hook returned updatedInput without \
                permissionDecision:allow"
           && parsed.E.pre_updated_input = None
       | None -> false)
      &&
      match E.parse_pre_tool_use "{\"reason\":\"orphan\"}" with
      | Some parsed ->
          parsed.E.pre_invalid_reason
          = Some "PreToolUse hook returned reason without decision"
      | None -> false );
    ( "probe_async_handler_cannot_block_rewrite_or_decide",
      let pre =
        E.parse_completed_pre_tool_use (async pre_handler)
          (E.run_result (Some 2) "" "blocked by policy")
      in
      (not pre.E.pre_should_block) && pre.E.pre_status = D.Failed
      &&
      let permission =
        E.parse_completed_permission_request
          (async permission_handler)
          (E.run_result (Some 0)
             "{\"hookSpecificOutput\":{\"hookEventName\":\"PermissionRequest\",\"decision\":{\"behavior\":\"deny\",\"message\":\"no\"}}}"
             "")
      in
      permission.E.permission_decision_result = None
      && permission.E.permission_status = D.Completed );
    ( "probe_environment_allow_suppressed_deny_stands",
      let handler =
        { permission_handler with E.environment_source = true }
      in
      let allow =
        E.parse_completed_permission_request handler
          (E.run_result (Some 0)
             "{\"hookSpecificOutput\":{\"hookEventName\":\"PermissionRequest\",\"decision\":{\"behavior\":\"allow\"}}}"
             "")
      in
      allow.E.permission_decision_result = None
      &&
      let deny =
        E.parse_completed_permission_request handler
          (E.run_result (Some 0)
             "{\"hookSpecificOutput\":{\"hookEventName\":\"PermissionRequest\",\"decision\":{\"behavior\":\"deny\",\"message\":\"env deny\"}}}"
             "")
      in
      deny.E.permission_decision_result = Some (E.Deny "env deny")
      && deny.E.permission_status = D.Blocked );
    ( "probe_exit_two_without_stderr_fails_not_blocks",
      let pre =
        E.parse_completed_pre_tool_use pre_handler
          (E.run_result (Some 2) "" "  \n")
      in
      (not pre.E.pre_should_block) && pre.E.pre_status = D.Failed
      &&
      let permission =
        E.parse_completed_permission_request permission_handler
          (E.run_result (Some 2) "" "")
      in
      permission.E.permission_decision_result = None
      && permission.E.permission_status = D.Failed );
    ( "probe_unknown_fields_and_bad_event_name_rejected",
      E.parse_pre_tool_use "{\"unexpectedField\":true}" = None
      && E.parse_pre_tool_use
           "{\"hookSpecificOutput\":{\"hookEventName\":\"SessionEnd\",\"additionalContext\":\"x\"}}"
         = None
      && E.parse_post_tool_use
           "{\"decision\":\"approve\",\"reason\":\"x\"}"
         = None
      && E.parse_permission_request
           "{\"hookSpecificOutput\":{\"hookEventName\":\"PermissionRequest\",\"decision\":{\"behavior\":\"maybe\"}}}"
         = None );
    ( "probe_failure_block_policy_denies_permission",
      let handler = E.with_failure_block permission_handler in
      let parsed =
        E.parse_completed_permission_request handler
          (E.run_result (Some 1) "" "boom")
      in
      parsed.E.permission_status = D.Blocked
      && parsed.E.permission_decision_result
         = Some
             (E.Deny
                "PermissionRequest hook failed. This hook is \
                 configured to block continuation on failure.")
      && E.failure_block_reason_for
           { handler with E.event_name = "SessionEnd" }
         = None ) ]
