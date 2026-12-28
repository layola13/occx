(* Sandbox unit-test nineteenth round: hook dispatcher/matcher
   cluster, pinned against production
   Codex_hook_dispatcher_selection, semantic 1:1 only; no
   upstream test code copied.

   Machine recount first: upstream hooks crate 201 unique test
   names, 176 absent by name after round 18 (discovery 21 +
   config_rules 4 pinned).  This round pins all 11
   engine/dispatcher.rs tests plus all 11 events/common.rs
   matcher tests by name (22), real-run against the dispatcher
   selection and HookMatcher core transcribed this round
   (exact/pipe/all/regex matchers, alias-once selection,
   matcher-ignoring events, declaration order, duplicates).
   Remaining hooks tests: 154 absent by name, registered.

   Negative interception probes resident: invalid regex
   rejected fail-closed (never match-all); exact matcher never
   prefix-matches; anchored regex rejects longer names; exact
   and regex matchers never match a missing input while the
   all-matcher does; a handler for another event is never
   selected; unsupported constructs (look-around,
   backreference) rejected; failure policy only blocks a
   Failed run with an opt-in reason and preserves diagnostics.

   lion classification: A pure-semantic (matcher/selection/
   labels/failure policy); C blocked platform unchanged
   (sandboxing launch windows tilde 1, windows-sandbox-rs 3).
   platform_verified = false.  ococ overlap registered only:
   ococ has no hook engine. *)

let platform_verified = false

let pinned_count = 22

let hooks_tests_total = 201

let hooks_tests_absent_by_name = 154

let residual_registry =
  [ ("sandboxing launch windows tilde", 1, "blocked-platform");
    ( "windows-sandbox-rs tests absent by name", 3,
      "blocked-platform" );
    ("hooks crate tests absent by name", 154, "registered-residual");
    ( "hook engine host wiring (runner execution)",
      1, "registered-residual" );
    ("sandbox -P profile wiring", 1, "registered-residual");
    ( "approved-hosts decider/remote transport",
      1, "registered-residual" ) ]

module D = Codex_hook_dispatcher_selection
module H = Codex_hook_discovery_trust

let handler event matcher command order =
  match D.make_handler event matcher command order with
  | Ok handler -> handler
  | Error msg -> failwith ("valid matcher rejected: " ^ msg)

let orders handlers =
  List.map (fun h -> h.D.display_order) handlers

let matcher pattern =
  match D.matcher_new pattern with
  | Ok matcher -> Some matcher
  | Error msg -> failwith ("valid matcher rejected: " ^ msg)

let matches pattern input = D.matches_matcher (matcher pattern) input

let checks =
  [ (* --- engine/dispatcher.rs (11) --- *)
    ( "select_handlers_keeps_duplicate_stop_handlers",
      let handlers =
        [ handler H.Stop None "echo same" 0;
          handler H.Stop None "echo same" 1 ]
      in
      orders (D.select_handlers handlers H.Stop None) = [ 0; 1 ] );
    ( "select_handlers_ignores_interrupt_matchers",
      let handlers =
        [ handler H.Interrupt (Some "^interrupted$") "echo first" 0;
          handler H.Interrupt None "echo second" 1 ]
      in
      orders (D.select_handlers handlers H.Interrupt None) = [ 0; 1 ] );
    ( "select_handlers_keeps_overlapping_session_start_matchers",
      let handlers =
        [ handler H.Session_start (Some "start.*") "echo same" 0;
          handler H.Session_start (Some "^startup$") "echo same" 1 ]
      in
      orders
        (D.select_handlers handlers H.Session_start (Some "startup"))
      = [ 0; 1 ] );
    ( "compact_hooks_match_trigger",
      let handlers =
        [ handler H.Pre_compact (Some "manual") "echo manual" 0;
          handler H.Pre_compact (Some "auto") "echo auto" 1 ]
      in
      orders
        (D.select_handlers handlers H.Pre_compact (Some "manual"))
      = [ 0 ] );
    ( "pre_tool_use_matches_tool_name",
      let handlers =
        [ handler H.Pre_tool_use (Some "^Bash$") "echo same" 0;
          handler H.Pre_tool_use (Some "^Edit$") "echo same" 1 ]
      in
      orders (D.select_handlers handlers H.Pre_tool_use (Some "Bash"))
      = [ 0 ] );
    ( "post_tool_use_matches_tool_name",
      let handlers =
        [ handler H.Post_tool_use (Some "^Bash$") "echo same" 0;
          handler H.Post_tool_use (Some "^Edit$") "echo same" 1 ]
      in
      orders (D.select_handlers handlers H.Post_tool_use (Some "Bash"))
      = [ 0 ] );
    ( "pre_tool_use_star_matcher_matches_all_tools",
      let handlers =
        [ handler H.Pre_tool_use (Some "*") "echo same" 0;
          handler H.Pre_tool_use (Some "^Edit$") "echo same" 1 ]
      in
      orders (D.select_handlers handlers H.Pre_tool_use (Some "Bash"))
      = [ 0 ] );
    ( "pre_tool_use_regex_alternation_matches_each_tool_name",
      let handlers =
        [ handler H.Pre_tool_use (Some "Edit|Write") "echo same" 0 ]
      in
      List.length
        (D.select_handlers handlers H.Pre_tool_use (Some "Edit"))
      = 1
      && List.length
           (D.select_handlers handlers H.Pre_tool_use (Some "Write"))
         = 1
      && List.length
           (D.select_handlers handlers H.Pre_tool_use (Some "Bash"))
         = 0 );
    ( "pre_tool_use_aliases_match_once_per_handler",
      let handlers =
        [ handler H.Pre_tool_use (Some "^apply_patch$")
            "echo apply_patch" 0;
          handler H.Pre_tool_use (Some "^Write$") "echo write" 1;
          handler H.Pre_tool_use (Some "^Edit$") "echo edit" 2;
          handler H.Pre_tool_use (Some "apply_patch|Write|Edit")
            "echo combined" 3 ]
      in
      orders
        (D.select_handlers_for_matcher_inputs handlers H.Pre_tool_use
           [ "apply_patch"; "Write"; "Edit" ])
      = [ 0; 1; 2; 3 ] );
    ( "user_prompt_submit_ignores_matcher",
      let handlers =
        [ handler H.User_prompt_submit (Some "^hello") "echo first" 0;
          handler H.User_prompt_submit (Some "^unmatched$")
            "echo second" 1 ]
      in
      orders (D.select_handlers handlers H.User_prompt_submit None)
      = [ 0; 1 ] );
    ( "select_handlers_preserves_declaration_order",
      let handlers =
        [ handler H.Stop None "first" 0;
          handler H.Stop None "second" 1;
          handler H.Stop None "third" 2 ]
      in
      D.select_handlers handlers H.Stop None = handlers );
    (* --- events/common.rs matcher tests (11) --- *)
    ( "matcher_omitted_matches_all_occurrences",
      D.matches_matcher None (Some "Bash")
      && D.matches_matcher None (Some "Write") );
    ( "matcher_star_matches_all_occurrences",
      matches "*" (Some "Bash") && matches "*" (Some "Edit")
      && Result.is_ok (D.matcher_new "*") );
    ( "matcher_empty_string_matches_all_occurrences",
      matches "" (Some "Bash") && matches "" (Some "SessionStart")
      && Result.is_ok (D.matcher_new "") );
    ( "exact_matcher_supports_pipe_alternatives",
      matches "Edit|Write" (Some "Edit")
      && matches "Edit|Write" (Some "Write")
      && not (matches "Edit|Write" (Some "Bash"))
      && Result.is_ok (D.matcher_new "Edit|Write") );
    ( "literal_matcher_uses_exact_matching",
      matches "Bash" (Some "Bash")
      && not (matches "Bash" (Some "BashOutput"))
      && matches "mcp__memory__create_entities"
           (Some "mcp__memory__create_entities")
      && not
           (matches "mcp__memory"
              (Some "mcp__memory__create_entities"))
      && Result.is_ok (D.matcher_new "mcp__memory") );
    ( "matcher_uses_regex_when_it_contains_regex_characters",
      matches "^Bash" (Some "BashOutput")
      && Result.is_ok (D.matcher_new "^Bash") );
    ( "mcp_matchers_support_regex_wildcards",
      matches "mcp__memory__.*" (Some "mcp__memory__create_entities")
      && matches "mcp__.*__write.*" (Some "mcp__filesystem__write_file")
      && not
           (matches "mcp__.*__write.*"
              (Some "mcp__filesystem__read_file"))
      && Result.is_ok (D.matcher_new "mcp__memory__.*") );
    ( "matcher_supports_anchored_regexes",
      matches "^Bash$" (Some "Bash")
      && not (matches "^Bash$" (Some "BashOutput"))
      && Result.is_ok (D.matcher_new "^Bash$") );
    ( "invalid_regex_is_rejected",
      Result.is_error (D.matcher_new "[") );
    ( "unsupported_events_ignore_matchers",
      D.matcher_pattern_for_event H.User_prompt_submit (Some "^hello")
      = None
      && D.matcher_pattern_for_event H.Stop (Some "^done$") = None
      && D.matcher_pattern_for_event H.Interrupt
           (Some "^interrupted$")
         = None );
    ( "supported_events_keep_matchers",
      D.matcher_pattern_for_event H.Pre_tool_use (Some "Bash")
      = Some "Bash"
      && D.matcher_pattern_for_event H.Post_tool_use
           (Some "Edit|Write")
         = Some "Edit|Write"
      && D.matcher_pattern_for_event H.Session_start
           (Some "startup|resume")
         = Some "startup|resume"
      && D.matcher_pattern_for_event H.Session_end
           (Some "clear|other")
         = Some "clear|other"
      && D.matcher_pattern_for_event H.Pre_compact (Some "^auto$")
         = Some "^auto$"
      && D.matcher_pattern_for_event H.Post_compact
           (Some "manual|auto")
         = Some "manual|auto" );
    (* --- negative interception probes (resident) --- *)
    ( "probe_invalid_regex_never_match_all",
      Result.is_error (D.matcher_new "[")
      && Result.is_error (D.matcher_new "(")
      && Result.is_error (D.matcher_new "*a+")
      && Result.is_error
           (D.make_handler H.Pre_tool_use (Some "[") "echo" 0) );
    ( "probe_exact_and_regex_never_match_missing_input",
      not (matches "Bash" None)
      && not (matches "^Bash$" None)
      && matches "*" None && matches "" None
      && D.matches_matcher None None );
    ( "probe_other_event_handler_never_selected",
      let handlers =
        [ handler H.Pre_tool_use (Some "*") "echo pre" 0;
          handler H.Post_tool_use (Some "*") "echo post" 1 ]
      in
      orders (D.select_handlers handlers H.Pre_tool_use (Some "Bash"))
      = [ 0 ] );
    ( "probe_unsupported_regex_constructs_rejected",
      Result.is_error (D.matcher_new "(?=Bash)Ba")
      && Result.is_error (D.matcher_new "(Bash)\\1")
      && Result.is_error (D.matcher_new "a{2,1}") );
    ( "probe_regex_classes_counts_and_case_flag",
      matches "^mcp__[a-z]+__write$" (Some "mcp__fs__write")
      && not (matches "^mcp__[a-z]+__write$" (Some "mcp__fs2__write"))
      && matches "^a{2,3}$" (Some "aa")
      && not (matches "^a{2,3}$" (Some "aaaa"))
      && matches "(?i)^bash$" (Some "BASH")
      && matches "^\\w+$" (Some "tool_1")
      && not (matches "^\\w+$" (Some "tool-1")) );
    ( "probe_failure_policy_blocks_only_failed_opt_in",
      let diag = { D.kind = D.Error_entry; text = "boom" } in
      let status, entries, reason =
        D.apply_failure_policy ~failure_block_reason:(Some "blocked")
          D.Failed [ diag ]
      in
      status = D.Blocked && reason = Some "blocked"
      && List.hd entries = diag
      && D.failure_block_reason_of_events [ (status, entries) ]
         = Some "blocked"
      && D.apply_failure_policy ~failure_block_reason:(Some "blocked")
           D.Completed [ diag ]
         = (D.Completed, [ diag ], None)
      && D.apply_failure_policy ~failure_block_reason:None D.Failed
           [ diag ]
         = (D.Failed, [ diag ], None) );
    ( "probe_scope_labels_and_timing_gate",
      D.scope_for_event H.Session_start = D.Thread_scope
      && D.scope_for_event H.Pre_tool_use = D.Turn_scope
      && D.hook_scope_label D.Thread_scope = "thread"
      && D.hook_execution_mode_label D.Async_mode = "async"
      && D.hook_handler_type_label D.Mcp_tool_type = "mcp_tool"
      && D.hook_source_label H.Source_session_flags = "session_flags"
      && not
           (D.should_record_timing ~builtin:false
              ~duration_ms:(Some 10) ~status:D.Completed
              ~has_error_entry:false)
      && D.should_record_timing ~builtin:false
           ~duration_ms:(Some 10) ~status:D.Failed
           ~has_error_entry:false
      && not
           (D.should_record_timing ~builtin:true
              ~duration_ms:(Some 9999) ~status:D.Failed
              ~has_error_entry:true)
      && not (D.executor_handlers_run ~should_stop:false
                ~should_block:true)
      && D.executor_handlers_run ~should_stop:true ~should_block:true );
    ( "probe_common_text_helpers",
      D.join_text_chunks [] = None
      && D.join_text_chunks [ "a"; "b" ] = Some "a\n\nb"
      && D.trimmed_non_empty "  x " = Some "x"
      && D.trimmed_non_empty "   " = None
      && D.matcher_inputs "apply_patch" [ "Write"; "Edit" ]
         = [ "apply_patch"; "Write"; "Edit" ]
      && D.hook_run_id_for_tool_use "run1" "call9" = "run1:call9" ) ]
