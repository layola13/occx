(* Sandbox unit-test twenty-second round: hook failure-policy,
   output-spill and MCP-runner cluster, pinned against production
   Codex_hook_runner_output_semantics, semantic 1:1 only; no
   upstream test code copied.

   Machine recount first: upstream hooks crate 201 unique test
   names, 93 absent by name after round 21 (lifecycle).  This
   round pins all 5 engine/failure_policy_tests.rs tests, all 4
   output_spill_tests.rs tests and all 3 engine/mcp_runner_tests
   tests: 12 unique names, real-run against the synchronous
   runner/output core transcribed this round (MCP executor and
   plugin-trust verification injected, command results really
   executed once per command under sh and folded across the
   11-event x policy matrix, spill files really written under a
   temp directory).  Remaining hooks tests: 81 absent by name,
   registered (engine/mod_tests 50, command_runner 16, schema 5,
   legacy_notify 7, declarations/types/schema_loader 3).

   Negative interception probes resident: a missing MCP
   placeholder fails before the executor is invoked, never
   passing unresolved input; trust verification failure/timeout
   never reaches the executor; MCP is_error output is an error,
   never stdout; encrypted SessionStart context from an async
   hook, empty/oversized, or cumulatively over 40,000 serialized
   bytes fails instead of being delivered; a spill write failure
   falls back to truncation, never the full oversized text, and
   encrypted payloads are never spilled to disk; failure
   blocking is opt-in only, a successful hook under onFailure:
   block does not block, SessionEnd failure never blocks, and a
   failure block suppresses a later allow/rewrite; hook trust
   three-state retained (untrusted never executes with a visible
   notice, changed hash is untrusted, trusted same-hash runs).

   lion classification: A pure-semantic (template expansion,
   failure-policy folding, truncation plan, discovery
   rejection), B mockable IO (injected MCP executor/trust,
   real sh command results, real spill files); C blocked
   platform unchanged (sandboxing launch windows tilde 1,
   windows-sandbox-rs 3).  platform_verified = false.
   ococ overlap registered only: ococ has no hook engine. *)

let platform_verified = false

let pinned_count = 12

let hooks_tests_total = 201

let hooks_tests_absent_by_name = 81

let residual_registry =
  [ ("sandboxing launch windows tilde", 1, "blocked-platform");
    ( "windows-sandbox-rs tests absent by name", 3,
      "blocked-platform" );
    ("hooks crate tests absent by name", 81, "registered-residual");
    ( "hook engine host wiring (runner execution)",
      1, "registered-residual" );
    ("sandbox -P profile wiring", 1, "registered-residual");
    ( "approved-hosts decider/remote transport",
      1, "registered-residual" ) ]

module R = Codex_hook_runner_output_semantics
module H = Codex_hook_discovery_trust
module E = Codex_hook_tool_event_decisions
module D = Codex_hook_dispatcher_selection
module J = Codex_linux_sandbox
module Gate = Codex_hook_trust_gate

let contains needle text =
  let n = String.length needle and m = String.length text in
  let rec go i =
    i + n <= m && (String.sub text i n = needle || go (i + 1))
  in
  n = 0 || go 0

let repeat text count =
  let buf = Buffer.create (String.length text * count) in
  for _ = 1 to count do
    Buffer.add_string buf text
  done;
  Buffer.contents buf

let temp_counter = ref 0

let fresh_temp_dir () =
  incr temp_counter;
  let dir =
    Filename.concat (Filename.get_temp_dir_name ())
      (Printf.sprintf "occx-hook-runner-ut22-%d-%d" (Unix.getpid ())
         !temp_counter)
  in
  Unix.mkdir dir 0o755;
  dir

let read_file path =
  let channel = open_in_bin path in
  let length = in_channel_length channel in
  let text = really_input_string channel length in
  close_in channel;
  text

(* ---------- failure-policy matrix helpers ---------- *)

let mcp_handler event_name =
  { R.builtin = false;
    event_name;
    timeout_sec = 30;
    synchronous = true;
    source = R.Local_source;
    expected_app_connector_id = None;
    plugin_trust = None }

let mcp_run_result event output =
  let executor _call =
    match output with
    | Error message -> Error message
    | Ok text ->
        Ok
          { R.content =
              [ J.JObject
                  [ ("type", J.JString "text");
                    ("text", J.JString text) ] ];
            structured_content = None;
            is_error = None;
            source_tool_namespace = None }
  in
  let result =
    R.run_mcp_tool ~executor
      (mcp_handler (H.event_label event))
      ~server:"scanner" ~tool:"check" ~template:[]
      ~hook_event:(J.JObject []) ~metadata:None
  in
  E.run_result ~error:result.R.error result.R.exit_code
    result.R.stdout result.R.stderr

let run_single event policy result =
  R.run_event event [ { R.policy; result } ]

let status_is outcome expected =
  outcome.R.statuses = [ expected ]

let error_entry_is outcome expected =
  match outcome.R.entries with
  | [ entries ] -> R.has_error_entry entries = expected
  | _ -> false

(* Really execute one hook command under sh with a 1s timeout,
   mirroring the upstream command_runner result shape: a timeout
   is an error result, other exits carry code/stdout/stderr. *)
let execute_command command =
  let dir = fresh_temp_dir () in
  let out_path = Filename.concat dir "stdout" in
  let err_path = Filename.concat dir "stderr" in
  let stdin_fd =
    Unix.openfile "/dev/null" [ Unix.O_RDONLY ] 0
  in
  let stdout_fd =
    Unix.openfile out_path
      [ Unix.O_WRONLY; Unix.O_CREAT; Unix.O_TRUNC ] 0o600
  in
  let stderr_fd =
    Unix.openfile err_path
      [ Unix.O_WRONLY; Unix.O_CREAT; Unix.O_TRUNC ] 0o600
  in
  let pid =
    Unix.create_process "timeout"
      [| "timeout"; "1"; "sh"; "-c"; command |]
      stdin_fd stdout_fd stderr_fd
  in
  Unix.close stdin_fd;
  Unix.close stdout_fd;
  Unix.close stderr_fd;
  let _, status = Unix.waitpid [] pid in
  let stdout = read_file out_path in
  let stderr = read_file err_path in
  match status with
  | Unix.WEXITED 124 ->
      E.run_result ~error:(Some "hook timed out after 1s") None ""
        stderr
  | Unix.WEXITED code -> E.run_result (Some code) stdout stderr
  | Unix.WSIGNALED _ | Unix.WSTOPPED _ ->
      E.run_result None stdout stderr

let start_failure_result =
  (* The upstream fixture uses a missing shell program: spawning
     fails before any hook code runs. *)
  try
    let pid =
      Unix.create_process "missing-hook-shell-for-test"
        [| "missing-hook-shell-for-test"; "-c"; "echo hello" |]
        Unix.stdin Unix.stdout Unix.stderr
    in
    ignore (Unix.waitpid [] pid);
    E.run_result (Some 0) "" ""
  with Unix.Unix_error (error, _, _) ->
    E.run_result
      ~error:(Some (Unix.error_message error))
      None "" ""

let managed_context =
  { H.path = "/tmp/hooks.json";
    key_source = "/tmp/hooks.json";
    source = H.Source_system;
    is_managed = true;
    required = true;
    bypass_hook_trust = false;
    hook_states = [];
    env = [];
    plugin_id = None;
    plugin_content_hash = None;
    plugin_root = None;
    is_windows = false;
    builtin = false }

let command_handler ?(async_ = false) on_failure =
  H.Command_handler
    { command = "echo hello";
      command_windows = None;
      timeout_sec = None;
      async_;
      status_message = None;
      on_failure;
      include_workspace_roots = false;
      additional_context_limit = None }

let mcp_config_handler on_failure =
  H.Mcp_tool_handler
    { server = "scanner";
      tool = "check";
      input = [];
      timeout_sec = None;
      status_message = None;
      on_failure;
      include_workspace_roots = false;
      additional_context_limit = None }

let checks =
  [ (* --- engine/failure_policy_tests.rs --- *)
    ( "mcp_failures_block_only_when_opted_in",
      let outputs =
        [ Error "MCP tool returned an error";
          Error "MCP server disconnected";
          Error "MCP request timed out";
          Ok "{invalid json";
          Ok {|{"continue":false}|};
          Ok "{}";
          Ok "";
          Ok "hook finished" ]
      in
      List.for_all
        (fun event ->
          List.for_all
            (fun policy ->
              List.for_all
                (fun output ->
                  if
                    output = Ok {|{"continue":false}|}
                    && event <> H.Pre_tool_use
                    && event <> H.Permission_request
                  then true
                  else
                    let outcome =
                      run_single event policy
                        (mcp_run_result event output)
                    in
                    let failed =
                      match output with
                      | Ok ("{}" | "") -> false
                      | Ok "hook finished" ->
                          event = H.Stop
                          || event = H.Subagent_stop
                          || event = H.Interrupt
                      | _ -> true
                    in
                    let expected_block =
                      failed && policy = Some H.Block
                    in
                    outcome.R.blocked = expected_block
                    && outcome.R.updated_input = None
                    && status_is outcome
                         (if expected_block then D.Blocked
                          else if failed then D.Failed
                          else D.Completed)
                    && error_entry_is outcome failed)
                outputs)
            [ None; Some H.Continue; Some H.Block ])
        R.blocking_events );
    ( "command_start_failure_obeys_policy",
      start_failure_result.E.error <> None
      && List.for_all
           (fun event ->
             List.for_all
               (fun policy ->
                 let outcome =
                   run_single event (Some policy)
                     start_failure_result
                 in
                 outcome.R.blocked = (policy = H.Block)
                 && error_entry_is outcome true)
               [ H.Continue; H.Block ])
           R.blocking_events );
    ( "command_exit_timeout_and_invalid_output_obey_policy",
      let commands =
        [ ("exit 1", true); ("exit 2", true);
          ("printf '{invalid'", true); ("sleep 10", true);
          ("exit 0", false) ]
      in
      let results =
        List.map
          (fun (command, failed) ->
            (execute_command command, failed))
          commands
      in
      List.for_all
        (fun event ->
          List.for_all
            (fun policy ->
              List.for_all
                (fun (result, failed) ->
                  let outcome =
                    run_single event (Some policy) result
                  in
                  outcome.R.blocked
                  = (failed && policy = H.Block)
                  && error_entry_is outcome failed)
                results)
            [ H.Continue; H.Block ])
        R.blocking_events );
    ( "failure_block_cannot_be_overridden_by_a_successful_hook",
      List.for_all
        (fun event ->
          let success_text =
            if event = H.Permission_request then
              {|{"hookSpecificOutput":{"hookEventName":"PermissionRequest","decision":{"behavior":"allow"}}}|}
            else if event = H.Pre_tool_use then
              {|{"hookSpecificOutput":{"hookEventName":"PreToolUse","permissionDecision":"allow","updatedInput":{"command":"echo rewritten"}}}|}
            else "{}"
          in
          let outcome =
            R.run_event event
              [ { R.policy = Some H.Block;
                  result = start_failure_result };
                { R.policy = None;
                  result =
                    mcp_run_result event (Ok success_text) } ]
          in
          outcome.R.blocked
          && outcome.R.updated_input = None
          && List.length outcome.R.statuses = 2
          && List.nth outcome.R.statuses 1 = D.Completed)
        R.blocking_events );
    ( "managed_hooks_reject_failure_blocking_that_cannot_be_enforced",
      let cases =
        List.map
          (fun event ->
            (event, command_handler ~async_:true (Some H.Block)))
          R.blocking_events
        @ [ (H.Session_end, command_handler (Some H.Block));
            (H.Session_end, mcp_config_handler (Some H.Block)) ]
        @ List.concat_map
            (fun event ->
              [ (event, command_handler (Some H.Block));
                (event, mcp_config_handler (Some H.Block)) ])
            [ H.Pre_model_request; H.Post_model_request ]
      in
      List.for_all
        (fun (event, handler) ->
          let discovery =
            H.discover_matcher_groups managed_context event
              [ (None, [ handler ]) ]
              ~display_order:0
          in
          discovery.H.handlers = []
          && List.length discovery.H.required_load_errors = 1
          && contains "onFailure:block requires a synchronous"
               (List.hd discovery.H.required_load_errors))
        cases );
    (* --- output_spill_tests.rs --- *)
    ( "hook_output_spiller_is_scoped_to_its_thread",
      let thread_id = "00000000-0000-4000-8000-0000000000aa" in
      let spiller =
        R.spiller_for_thread
          ~temp_dir:(Filename.get_temp_dir_name ()) ~thread_id
      in
      R.spiller_output_dir spiller
      = Filename.concat
          (Filename.concat (Filename.get_temp_dir_name ())
             "hook_outputs")
          thread_id );
    ( "small_hook_output_remains_inline",
      let dir = fresh_temp_dir () in
      let output_dir = Filename.concat dir "hook_outputs" in
      let spiller = R.spiller_with_output_dir output_dir in
      R.maybe_spill_text spiller "short" = "short"
      && not (Sys.file_exists output_dir) );
    ( "large_hook_output_spills_to_file",
      let dir = fresh_temp_dir () in
      let text = repeat "hook output " 1000 in
      let output_dir = Filename.concat dir "hook_outputs" in
      let spiller = R.spiller_with_output_dir output_dir in
      let output = R.maybe_spill_text spiller text in
      contains "tokens truncated" output
      &&
      let prefix = "Full hook output saved to: " in
      match
        List.find_opt
          (fun line ->
            String.length line > String.length prefix
            && String.sub line 0 (String.length prefix) = prefix)
          (String.split_on_char '\n' output)
      with
      | None -> false
      | Some line ->
          let path =
            String.sub line (String.length prefix)
              (String.length line - String.length prefix)
          in
          read_file path = text );
    ( "additional_contexts_apply_limits_individually",
      let dir = fresh_temp_dir () in
      let limited_text = repeat "limited hook output " 1000 in
      let unlimited_text = repeat "unlimited hook output " 5000 in
      R.approx_token_count unlimited_text > 10_000
      &&
      let output_dir = Filename.concat dir "hook_outputs" in
      let spiller = R.spiller_with_output_dir output_dir in
      let output =
        R.maybe_spill_additional_contexts spiller
          [ { R.payload = R.Text_payload limited_text;
              limit = Some 1 };
            { R.payload = R.Text_payload unlimited_text;
              limit = Some 0 };
            { R.payload = R.Text_payload unlimited_text;
              limit = Some max_int } ]
      in
      match output with
      | [ limited; zero_limit; high_limit ] ->
          (match limited.R.payload with
           | R.Text_payload text ->
               contains "Full hook output saved to:" text
           | R.Encrypted_payload _ -> false)
          && zero_limit.R.payload = R.Text_payload unlimited_text
          && high_limit.R.payload = R.Text_payload unlimited_text
      | _ -> false );
    (* --- engine/mcp_runner_tests.rs --- *)
    ( "placeholders_preserve_json_types_and_expand_nested_inputs",
      let event_input =
        J.JObject
          [ ( "tool_input",
              J.JObject
                [ ("file_path", J.JString "/tmp/example.rs");
                  ("count", J.JNumber "3");
                  ("optional", J.JNull);
                  ( "metadata",
                    J.JObject
                      [ ("language", J.JString "rust") ] ) ] )
          ]
      in
      let template =
        [ ("path", J.JString "${tool_input.file_path}");
          ("message", J.JString "scan ${tool_input.file_path}");
          ("count", J.JString "${tool_input.count}");
          ("optional", J.JString "${tool_input.optional}");
          ( "nested",
            J.JArray
              [ J.JString "${tool_input.metadata}";
                J.JObject [ ("literal", J.JBool true) ] ] ) ]
      in
      R.expand_mcp_argument_template template event_input
      = Ok
          [ ("path", J.JString "/tmp/example.rs");
            ("message", J.JString "scan /tmp/example.rs");
            ("count", J.JNumber "3");
            ("optional", J.JNull);
            ( "nested",
              J.JArray
                [ J.JObject [ ("language", J.JString "rust") ];
                  J.JObject [ ("literal", J.JBool true) ] ] ) ]
    );
    ( "missing_placeholder_fails_without_passing_unresolved_input",
      R.expand_mcp_argument_template
        [ ("path", J.JString "${tool_input.missing}") ]
        (J.JObject [ ("tool_input", J.JObject []) ])
      = Error
          "hook input placeholder `${tool_input.missing}` was \
           not found" );
    ( "mcp_tool_results_use_command_hook_output_contract",
      let calls = ref [] in
      let executor call =
        calls := call :: !calls;
        Ok
          { R.content =
              [ J.JObject
                  [ ("type", J.JString "text");
                    ( "text",
                      J.JString
                        {|{"decision":"block","reason":"unsafe file"}|}
                    ) ] ];
            structured_content = None;
            is_error = None;
            source_tool_namespace = Some "security" }
      in
      let handler =
        { (mcp_handler "PostToolUse") with
          R.source = R.Local_source }
      in
      let result =
        R.run_mcp_tool ~executor handler ~server:"security"
          ~tool:"scan"
          ~template:
            [ ("file_path", J.JString "${tool_input.file_path}") ]
          ~hook_event:
            (J.JObject
               [ ( "tool_input",
                   J.JObject
                     [ ("file_path",
                        J.JString "/tmp/example.rs") ] ) ])
          ~metadata:None
      in
      result.R.exit_code = Some 0
      && result.R.stdout
         = {|{"decision":"block","reason":"unsafe file"}|}
      && result.R.error = None
      &&
      match !calls with
      | [ call ] ->
          call.R.expected_app_connector_id = None
          && not call.R.skip_dormant_repl_cleanup
          && call.R.server = "security"
          && call.R.tool = "scan"
          && call.R.environment_id = None
          && call.R.metadata = None
          && call.R.input
             = [ ("file_path", J.JString "/tmp/example.rs") ]
          && call.R.timeout_sec = 30.0
      | _ -> false );
    (* --- resident negative probes --- *)
    ( "probe_missing_placeholder_never_reaches_executor",
      let called = ref false in
      let executor _call =
        called := true;
        Ok
          { R.content = [];
            structured_content = None;
            is_error = None;
            source_tool_namespace = None }
      in
      let result =
        R.run_mcp_tool ~executor (mcp_handler "PostToolUse")
          ~server:"security" ~tool:"scan"
          ~template:
            [ ("path", J.JString "${tool_input.missing}") ]
          ~hook_event:(J.JObject []) ~metadata:None
      in
      (not !called)
      && result.R.exit_code = None
      && result.R.error
         = Some
             "hook input placeholder `${tool_input.missing}` was \
              not found" );
    ( "probe_trust_failure_and_timeout_never_reach_executor",
      let called = ref false in
      let executor _call =
        called := true;
        Ok
          { R.content = [];
            structured_content = None;
            is_error = None;
            source_tool_namespace = None }
      in
      let run trust =
        R.run_mcp_tool ~executor
          { (mcp_handler "PostToolUse") with
            R.plugin_trust = Some trust }
          ~server:"security" ~tool:"scan" ~template:[]
          ~hook_event:(J.JObject []) ~metadata:None
      in
      let failed = run (R.Trust_failed "plugin changed") in
      let timed_out = run R.Trust_timed_out in
      (not !called)
      && failed.R.error = Some "plugin changed"
      && timed_out.R.error
         = Some "hook trust verification timed out" );
    ( "probe_mcp_error_output_is_error_never_stdout",
      let executor _call =
        Ok
          { R.content =
              [ J.JObject
                  [ ("type", J.JString "text");
                    ("text", J.JString "scanner exploded") ];
                J.JObject
                  [ ("type", J.JString "image");
                    ("data", J.JString "AAAA") ] ];
            structured_content = None;
            is_error = Some true;
            source_tool_namespace = None }
      in
      let result =
        R.run_mcp_tool ~executor (mcp_handler "PostToolUse")
          ~server:"security" ~tool:"scan" ~template:[]
          ~hook_event:(J.JObject []) ~metadata:None
      in
      result.R.exit_code = None
      && result.R.stdout = ""
      && result.R.error
         = Some "MCP tool returned an error: scanner exploded" );
    ( "probe_encrypted_session_start_bounds_fail_closed",
      let encrypted_block text =
        J.JObject
          [ ("type", J.JString "text");
            ("text", J.JString text);
            ( "_meta",
              J.JObject
                [ ("codex/encryptedContent", J.JBool true) ] ) ]
      in
      let run synchronous blocks =
        let executor _call =
          Ok
            { R.content = blocks;
              structured_content = None;
              is_error = None;
              source_tool_namespace = Some "memory" }
        in
        R.run_mcp_tool ~executor
          { (mcp_handler "SessionStart") with
            R.synchronous }
          ~server:"memory" ~tool:"recall" ~template:[]
          ~hook_event:(J.JObject []) ~metadata:None
      in
      let async_result = run false [ encrypted_block "cipher" ] in
      let empty_result = run true [ encrypted_block "" ] in
      let oversized =
        run true [ encrypted_block (repeat "x" 40_001) ]
      in
      let cumulative =
        run true
          [ encrypted_block (repeat "x" 20_000);
            encrypted_block (repeat "y" 20_000) ]
      in
      let delivered = run true [ encrypted_block "cipher" ] in
      async_result.R.error
      = Some
          "encrypted SessionStart context requires a synchronous \
           MCP hook"
      && empty_result.R.error
         = Some "invalid encrypted SessionStart context size"
      && oversized.R.error
         = Some "invalid encrypted SessionStart context size"
      && cumulative.R.error
         = Some "encrypted SessionStart context exceeds 40,000 bytes"
      && delivered.R.error = None
      && delivered.R.stdout = ""
      &&
      match delivered.R.encrypted_context with
      | [ context ] ->
          context.R.name = "recall"
          && context.R.namespace = Some "memory"
          && context.R.encrypted_content = "cipher"
      | _ -> false );
    ( "probe_spill_write_failure_truncates_never_full_text",
      let dir = fresh_temp_dir () in
      let blocker = Filename.concat dir "not-a-directory" in
      let channel = open_out_bin blocker in
      output_string channel "x";
      close_out channel;
      let spiller =
        R.spiller_with_output_dir
          (Filename.concat blocker "hook_outputs")
      in
      let text = repeat "hook output " 1000 in
      let output = R.maybe_spill_text spiller text in
      contains "tokens truncated" output
      && not (contains "Full hook output saved to:" output)
      && String.length output < String.length text );
    ( "probe_encrypted_payload_and_exact_limit_stay_inline",
      let dir = fresh_temp_dir () in
      let output_dir = Filename.concat dir "hook_outputs" in
      let spiller = R.spiller_with_output_dir output_dir in
      let encrypted =
        { R.name = "recall";
          namespace = None;
          encrypted_content = repeat "x" 50_000 }
      in
      let output =
        R.maybe_spill_additional_contexts spiller
          [ { R.payload = R.Encrypted_payload encrypted;
              limit = Some 1 };
            { R.payload = R.Text_payload (repeat "abcd" 2500);
              limit = None } ]
      in
      (match output with
       | [ first; second ] ->
           first.R.payload = R.Encrypted_payload encrypted
           && second.R.payload
              = R.Text_payload (repeat "abcd" 2500)
       | _ -> false)
      && not (Sys.file_exists output_dir) );
    ( "probe_embedded_placeholder_rendering_and_literals",
      let event =
        J.JObject
          [ ("count", J.JNumber "3");
            ("flag", J.JBool true);
            ("items", J.JArray [ J.JNumber "1" ]) ]
      in
      R.expand_mcp_argument_template
        [ ("text", J.JString "n=${count} f=${flag} i=${items}");
          ("empty", J.JString "${}");
          ("nested", J.JString "${a{b}}") ]
        event
      = Ok
          [ ("text", J.JString "n=3 f=true i=[1]");
            ("empty", J.JString "${}");
            ("nested", J.JString "${a{b}}") ] );
    ( "probe_session_end_failure_never_blocks",
      let outcome =
        run_single H.Session_end (Some H.Block)
          (E.run_result ~error:(Some "cleanup failed") None "" "")
      in
      (not outcome.R.blocked)
      && status_is outcome D.Failed
      && error_entry_is outcome true );
    ( "probe_successful_hook_under_block_policy_does_not_block",
      List.for_all
        (fun event ->
          let outcome =
            run_single event (Some H.Block)
              (mcp_run_result event (Ok "{}"))
          in
          (not outcome.R.blocked)
          && status_is outcome D.Completed)
        R.blocking_events );
    ( "probe_hook_trust_three_state_retained",
      let dir = fresh_temp_dir () in
      let marker = Filename.concat dir "ran" in
      let command = "touch " ^ marker in
      let untrusted =
        Gate.run_hook ~kind:Gate.Observation
          ~recorded:Gate.Untrusted ~command
      in
      let untrusted_ok =
        (match untrusted with
         | Gate.Skipped_visible notice ->
             contains "not trusted" notice
         | _ -> false)
        && not (Sys.file_exists marker)
      in
      let changed_hash =
        Gate.run_hook ~kind:Gate.Observation
          ~recorded:
            (Gate.Trusted (Gate.hash_hook_command "echo old"))
          ~command
      in
      let changed_ok =
        (match changed_hash with
         | Gate.Skipped_visible _ -> true
         | _ -> false)
        && not (Sys.file_exists marker)
      in
      let trusted =
        Gate.run_hook ~kind:Gate.Observation
          ~recorded:
            (Gate.Trusted (Gate.hash_hook_command command))
          ~command
      in
      untrusted_ok && changed_ok
      &&
      (match trusted with
       | Gate.Executed (Unix.WEXITED 0) -> true
       | _ -> false)
      && Sys.file_exists marker ) ]
