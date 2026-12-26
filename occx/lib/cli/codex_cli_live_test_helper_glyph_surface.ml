(* Cli completeness deepening round 74: live-test
   helper-body arithmetic/residual glyph surface
   (2026-12-26; upstream 52baeae).

   Remaining untranscribed cli surface was 0; rounds
   20/22/24/26-73 transcribed the helper definitions,
   imports, attributes and helper-body async/time,
   filesystem, JSON, network, environment/
   configuration, process-launch, assertion/failure,
   text, collection/iterator, conversion/ownership,
   control-flow, macro-invocation, scalar-literal,
   binding, value-operator, projection, method-call,
   free/path-call, constructor/variant, borrow/
   reference, closure, aggregate, explicit-type,
   postfix-operator, named-entry, pattern, brace-block,
   bracket-group, string-escape, comment,
   trailing-comma, semicolon, colon, equals, pipe,
   ampersand, exclamation, angle-bracket, sigil,
   underscore, self/Self, mut, path-separator, dot,
   comma, paren-group, brace-group and keyword
   surfaces, but no round registered the arithmetic
   and residual glyphs the 141 helper fns themselves
   spell as one spine: round 40 entered Add/Subtract/
   Multiply/Deref/Unary_minus as value-operator
   semantics and counted the star/plus tokens only
   outside its taxonomy, and the slash, percent,
   caret, tilde, dollar, backslash, backtick, tick,
   shift, arrow and compound-assignment glyphs were
   never registered at all, present or absent.  This
   module transcribes that surface 1:1 per helper, in
   body order, over all 67 live-test .rs files
   (string/comment/raw-string aware, nested fn
   interior excluded from its parent and counted in
   its own row, closure bodies included, attribute
   spans and signatures excluded; fn census
   reconciles exactly 565 = 424 cases + 141 helpers,
   row set and order equal the round-20 Helper_fn set
   and the round-73 rows with async agreement;
   extractor validated against known totals let 588,
   if 196, else 88, await 191, mut 123, self 57,
   Self 10, 79 standalone underscores, ? 580, == 126
   and the round-73 keyword depth distribution, all
   reproduced exactly): 57 entries in 15 helpers, the
   other 126 spelling no arithmetic/residual glyph
   in-body.  Async-led: 9 of 55 async helpers carry
   46 entries against 6 of 86 sync carrying 11.
   Domains integration 47/11, exec 8/3, doctor 0/0,
   support 2/1; 39 files define helpers, 10 carry
   entries; max 22 in daemon_startup, then 12 in
   worktree_start_and_fork -- the two hold 34 of the
   57.  The kind is the glyph itself, the subject the
   next significant token (head name or punctuation
   class; number for a numeric seat, never a fixture
   value), the detail prev:<previous significant
   token class>, the int the brace depth of the glyph
   inside the helper body (0 at body top level).
   Head names and counts only, no fixture values.

   - Star_glyph 31 in 8 helpers, the widest kind:
     deref seats subject ready 7, input 4, path 3,
     query/previous_pid 2 (prev open-paren 7, pipe 3,
     and-and 3, word:if 3 -- the scenario screen
     matches), multiply seats subject number 2 with
     prev:number 2 (the 1024 * 1024 and 112 * 1024
     buffer sizes), pointer-type seats subject const
     2 and mut 2, every one prev:word:as (the
     unix_sock_body libc casts).  25 + 2 + 4 = 31,
     reconciling round 40's star census term for
     term.
   - Shr_glyph 12 in 5, every one a generic closing,
     never a shift: prev:word:_ 12 (the turbofish
     Vec<_>/HashMap<_,_> closings), subject
     open-paren 9 and gt 3 (the triple closings).
     With round 63's angle census the > glyphs
     reconcile as 44 single + 5 >= + 54 fat-arrow +
     24 in the 12 >> seats = 127.
   - Char_tick 7 in 5, every one prev:open-paren
     (a char or byte-char literal passed as an
     argument: starts_with/split_once/replace/push
     seats), subject close-paren 4 and comma 3; no
     lifetime tick anywhere in a helper body, and no
     raw identifier.
   - Minus_glyph 4 in 2, subject number always:
     prev:colon 3 (the json! JSON-RPC error codes in
     respond_to_queue_request, round 40's three
     Unary_minus) and prev:word:
     expected_registry_requests 1 (the sole Subtract).
     No arrow seat: no closure or fn-pointer return
     type is spelled in a helper body.
   - Plus_glyph 3 in 2, depth 0 always: subject
     Duration and std with prev:close-paren (the two
     now + from_secs deadline constructions, round
     40's two Add) and subject Unpin with
     prev:word:AsyncRead (the dyn trait bound).
   - Absent in-body, registered: slash, percent,
     caret, tilde, dollar, backslash and backtick
     spell zero times outside strings/comments across
     all 141 helper bodies, as do the arrow, the
     left-shift and every compound assignment
     (+= -= *= /= %= &= |= ^= <<= >>=); no division,
     remainder, bitwise or compound-assignment
     operator anywhere, matching round 40's absence
     census.  22 distinct subjects (open-paren 9,
     ready 7, number 6), 16 distinct details
     (prev:open-paren 14, prev:word:_ 12).  Glyph
     depth 0/1/2/3/4/5/8 as 13/12/6/7/7/11/1, none
     at 6/7.  Kinds per helper: 126 none, 10 one,
     3 two, 2 three (daemon_startup and
     worktree_start_and_fork).  With rounds 54-73
     every ASCII punctuation glyph now has a
     registered helper-body spine, present or absent.
     Goldens cross-check the row set against the
     round-20 Helper_fn registry and the round-73
     rows (exact set and order equality on
     file/name/line, async agreement) and pin every
     kind, subject and detail count, per-domain
     splits and depths.  Nothing here runs a test;
     live replay of the 424 stays with the
     differential loop.

   Reuse: ococ has no codex live-test surface;
   nothing carried verbatim per lion criterion, no
   link to ocaml_opencode_lib.  New-write share:
   100% (helper glyph data is upstream semantics
   copied 1:1; head names and counts only, no
   fixture values). *)

type helper_glyph_kind =
  | Star_glyph
  | Shr_glyph
  | Char_tick
  | Minus_glyph
  | Plus_glyph

type helper_glyph_domain =
  | Doctor_helper
  | Integration_helper
  | Exec_helper
  | Support_helper

type live_helper_glyph_case = {
  hg_file : string;
  hg_name : string;
  hg_line : int;
  hg_async : bool;
  hg_entries :
    (helper_glyph_kind * string * string * int) list;
      (* kind, next-token subject, prev:<class> detail,
         brace depth, in body order *)
}

let hg file name line async_ entries =
  {
    hg_file = file;
    hg_name = name;
    hg_line = line;
    hg_async = async_;
    hg_entries = entries;
  }

let support_files =
  [
    "cli/tests/app_server_daemon/support.rs";
    "cli/tests/common/remote_exec.rs";
    "exec/tests/all.rs";
    "exec/tests/suite/mod.rs";
  ]

let domain_of_file file =
  if List.mem file support_files then Support_helper
  else if
    file = "cli/tests/doctor_enterprise_network.rs"
    || file = "cli/tests/doctor_path_safety.rs"
  then Doctor_helper
  else if String.length file >= 5 && String.sub file 0 5 = "exec/"
  then Exec_helper
  else Integration_helper

let live_helper_glyph_cases =
  [


    (* cli/tests/app_server.rs *)
    hg "cli/tests/app_server.rs" "codex_command" 14 false [];

    (* cli/tests/app_server_daemon/package.rs *)
    hg "cli/tests/app_server_daemon/package.rs" "packaged_daemon_launch" 21 false [];

    (* cli/tests/app_server_daemon/support.rs *)
    hg "cli/tests/app_server_daemon/support.rs" "new" 24 false [];
    hg "cli/tests/app_server_daemon/support.rs" "command" 75 false [];
    hg "cli/tests/app_server_daemon/support.rs" "lifecycle" 81 false [];
    hg "cli/tests/app_server_daemon/support.rs" "pid" 94 false [];
    hg "cli/tests/app_server_daemon/support.rs" "drop" 104 false [];
    hg "cli/tests/app_server_daemon/support.rs" "signal" 116 false [];
    hg "cli/tests/app_server_daemon/support.rs" "wait_for_exit" 126 false [(Plus_glyph, "Duration", "prev:close-paren", 0); (Char_tick, "close-paren", "prev:open-paren", 1)];

    (* cli/tests/app_server_daemon_windows.rs *)
    hg "cli/tests/app_server_daemon_windows.rs" "drop" 56 false [];

    (* cli/tests/cloud_config.rs *)
    hg "cli/tests/cloud_config.rs" "for_backend" 59 true [];
    hg "cli/tests/cloud_config.rs" "new" 105 true [];
    hg "cli/tests/cloud_config.rs" "command" 142 false [];
    hg "cli/tests/cloud_config.rs" "output" 160 true [];
    hg "cli/tests/cloud_config.rs" "assert_user_config_unchanged" 173 false [];
    hg "cli/tests/cloud_config.rs" "mock_startup_bundle" 475 true [];
    hg "cli/tests/cloud_config.rs" "successful_json" 535 true [];
    hg "cli/tests/cloud_config.rs" "check_registration" 764 true [];

    (* cli/tests/common/remote_exec.rs *)
    hg "cli/tests/common/remote_exec.rs" "start" 38 true [];
    hg "cli/tests/common/remote_exec.rs" "caller_command" 109 false [];

    (* cli/tests/daemon_startup.rs *)
    hg "cli/tests/daemon_startup.rs" "check_terminal_resume_procfs" 16 false [(Star_glyph, "byte", "prev:pipe", 1)];
    hg "cli/tests/daemon_startup.rs" "daemon_startup" 241 true
      [
       (Shr_glyph, "open-paren", "prev:word:_", 0); (Star_glyph, "path", "prev:semi", 1);
       (Star_glyph, "ready", "prev:pipe", 4); (Star_glyph, "query", "prev:open-paren", 4);
       (Star_glyph, "query", "prev:semi", 5); (Star_glyph, "ready", "prev:and-and", 4);
       (Star_glyph, "ready", "prev:open-paren", 4); (Star_glyph, "input", "prev:or-or", 4);
       (Star_glyph, "ready", "prev:word:if", 5); (Star_glyph, "input", "prev:word:if", 5);
       (Star_glyph, "input", "prev:open-paren", 5); (Star_glyph, "input", "prev:or-or", 5);
       (Star_glyph, "ready", "prev:and-and", 4); (Star_glyph, "ready", "prev:and-and", 4);
       (Star_glyph, "workspace_path", "prev:amp", 5); (Star_glyph, "home", "prev:amp", 5);
       (Shr_glyph, "open-paren", "prev:word:_", 5); (Star_glyph, "previous_pid", "prev:not-eq", 5);
       (Char_tick, "close-paren", "prev:open-paren", 8); (Star_glyph, "previous_pid", "prev:not-eq", 5);
       (Star_glyph, "existing_daemon", "prev:eq-eq", 5); (Star_glyph, "ready", "prev:pipe", 1) ];

    (* cli/tests/debug_clear_memories.rs *)
    hg "cli/tests/debug_clear_memories.rs" "codex_command" 9 false [];

    (* cli/tests/debug_models.rs *)
    hg "cli/tests/debug_models.rs" "codex_command" 6 false [];

    (* cli/tests/doctor_enterprise_network.rs *)
    hg "cli/tests/doctor_enterprise_network.rs" "local_provider" 24 true [];
    hg "cli/tests/doctor_enterprise_network.rs" "local_command" 46 false [];
    hg "cli/tests/doctor_enterprise_network.rs" "doctor_report" 454 false [];

    (* cli/tests/doctor_path_safety.rs *)
    hg "cli/tests/doctor_path_safety.rs" "new" 36 false [];
    hg "cli/tests/doctor_path_safety.rs" "command" 118 false [];

    (* cli/tests/exec_server.rs *)
    hg "cli/tests/exec_server.rs" "codex_command" 64 false [];
    hg "cli/tests/exec_server.rs" "assert_pat_registry_reload" 219 true [(Minus_glyph, "number", "prev:word:expected_registry_requests", 0)];
    hg "cli/tests/exec_server.rs" "accept_parent_lifetime_websocket" 1041 true [];
    hg "cli/tests/exec_server.rs" "registered_parent_lifetime_executor_public_key" 1054 true [];
    hg "cli/tests/exec_server.rs" "proxy_parent_lifetime_relay" 1069 true [];
    hg "cli/tests/exec_server.rs" "send_json_line" 1241 true [(Char_tick, "close-paren", "prev:open-paren", 0)];
    hg "cli/tests/exec_server.rs" "wait_for_response" 1300 true [];
    hg "cli/tests/exec_server.rs" "assert_metric_point" 1320 false [(Star_glyph, "expected_key", "prev:open-paren", 3); (Star_glyph, "expected_value", "prev:open-paren", 3)];

    (* cli/tests/features.rs *)
    hg "cli/tests/features.rs" "codex_command" 22 false [];

    (* cli/tests/login.rs *)
    hg "cli/tests/login.rs" "codex_command" 33 false [];
    hg "cli/tests/login.rs" "workload_identity_command" 39 false [];
    hg "cli/tests/login.rs" "write_file_auth_config" 51 false [];
    hg "cli/tests/login.rs" "read_auth_json" 59 false [];

    (* cli/tests/marketplace_add.rs *)
    hg "cli/tests/marketplace_add.rs" "codex_command" 11 false [];
    hg "cli/tests/marketplace_add.rs" "write_marketplace_source" 17 false [];

    (* cli/tests/marketplace_remove.rs *)
    hg "cli/tests/marketplace_remove.rs" "codex_command" 12 false [];
    hg "cli/tests/marketplace_remove.rs" "configured_marketplace_update" 18 false [];
    hg "cli/tests/marketplace_remove.rs" "write_installed_marketplace" 27 false [];

    (* cli/tests/marketplace_upgrade.rs *)
    hg "cli/tests/marketplace_upgrade.rs" "codex_command" 10 false [];

    (* cli/tests/mcp_add_remove.rs *)
    hg "cli/tests/mcp_add_remove.rs" "codex_command" 17 false [];

    (* cli/tests/mcp_list.rs *)
    hg "cli/tests/mcp_list.rs" "codex_command" 32 false [];
    hg "cli/tests/mcp_list.rs" "configure_http_oauth_server" 38 true [];

    (* cli/tests/mcp_login.rs *)
    hg "cli/tests/mcp_login.rs" "new" 41 true [];
    hg "cli/tests/mcp_login.rs" "with_scopes" 45 true [];
    hg "cli/tests/mcp_login.rs" "mount_oauth" 75 true [];
    hg "cli/tests/mcp_login.rs" "mount_resource_metadata" 112 true [];
    hg "cli/tests/mcp_login.rs" "start" 136 true [];
    hg "cli/tests/mcp_login.rs" "read_authorization_url" 173 true [];
    hg "cli/tests/mcp_login.rs" "callback" 201 false [];
    hg "cli/tests/mcp_login.rs" "finish" 212 true [];
    hg "cli/tests/mcp_login.rs" "assert_no_browser_exchanges_pasted_callback_and_saves_credentials" 332 true [(Shr_glyph, "open-paren", "prev:word:_", 0)];

    (* cli/tests/plugin_cli.rs *)
    hg "cli/tests/plugin_cli.rs" "marketplace_list_row" 38 false [];
    hg "cli/tests/plugin_cli.rs" "codex_command" 46 false [];
    hg "cli/tests/plugin_cli.rs" "codex_command_in" 53 false [];
    hg "cli/tests/plugin_cli.rs" "configured_local_marketplace" 59 false [];
    hg "cli/tests/plugin_cli.rs" "write_plugins_enabled_config" 68 false [];
    hg "cli/tests/plugin_cli.rs" "write_marketplace_source_with_manifest" 78 false [];
    hg "cli/tests/plugin_cli.rs" "write_marketplace_source" 99 false [];
    hg "cli/tests/plugin_cli.rs" "write_marketplace_source_with_explicit_empty_products" 117 false [];
    hg "cli/tests/plugin_cli.rs" "setup_local_marketplace" 138 false [];
    hg "cli/tests/plugin_cli.rs" "setup_unconfigured_local_marketplace" 152 false [];
    hg "cli/tests/plugin_cli.rs" "setup_local_marketplace_with_explicit_empty_products" 160 false [];
    hg "cli/tests/plugin_cli.rs" "setup_configured_marketplace_without_manifest" 174 false [];
    hg "cli/tests/plugin_cli.rs" "setup_configured_marketplace_with_malformed_manifest" 187 false [];
    hg "cli/tests/plugin_cli.rs" "setup_local_marketplace_with_implicit_system_roots" 209 false [];
    hg "cli/tests/plugin_cli.rs" "setup_custom_marketplace_under_implicit_system_root" 244 false [];
    hg "cli/tests/plugin_cli.rs" "remove_installed_plugin_config" 264 false [(Char_tick, "close-paren", "prev:open-paren", 1)];
    hg "cli/tests/plugin_cli.rs" "setup_configured_local_marketplace_with_missing_source" 288 false [];
    hg "cli/tests/plugin_cli.rs" "setup_configured_local_marketplace_with_invalid_name" 302 false [];
    hg "cli/tests/plugin_cli.rs" "assert_configured_marketplace_snapshot_failure" 317 false [];
    hg "cli/tests/plugin_cli.rs" "assert_marketplace_failure" 332 false [];
    hg "cli/tests/plugin_cli.rs" "assert_plugin_list_succeeds_when_stdout_closes_early" 654 true [(Shr_glyph, "open-paren", "prev:word:_", 0); (Star_glyph, "number", "prev:number", 0)];
    hg "cli/tests/plugin_cli.rs" "sample_remote_plugin_bundle" 1194 false [];
    hg "cli/tests/plugin_cli.rs" "new" 1222 true [];
    hg "cli/tests/plugin_cli.rs" "write_local_curated_marketplace" 1262 false [];
    hg "cli/tests/plugin_cli.rs" "run" 1295 true [];
    hg "cli/tests/plugin_cli.rs" "success" 1309 true [];
    hg "cli/tests/plugin_cli.rs" "expected_remote_installation" 1320 false [];

    (* cli/tests/queue.rs *)
    hg "cli/tests/queue.rs" "socket_test_home" 31 false [];
    hg "cli/tests/queue.rs" "respond_to_queue_request" 40 true
      [
       (Minus_glyph, "number", "prev:colon", 3); (Minus_glyph, "number", "prev:colon", 3);
       (Minus_glyph, "number", "prev:colon", 3) ];
    hg "cli/tests/queue.rs" "run_remote_queue_command" 225 true [];
    hg "cli/tests/queue.rs" "wait_for_socket" 273 true [];
    hg "cli/tests/queue.rs" "assert_queue_rejects_daemon_bypass" 991 true [];

    (* cli/tests/rollout_trace.rs *)
    hg "cli/tests/rollout_trace.rs" "reduce_with_recording_binary" 333 true [];

    (* cli/tests/sandbox_cloud_config.rs *)
    hg "cli/tests/sandbox_cloud_config.rs" "run_cloud_sandbox" 253 true [];
    hg "cli/tests/sandbox_cloud_config.rs" "run_cloud_sandbox_command" 271 true [];

    (* cli/tests/sandbox_network_proxy.rs *)
    hg "cli/tests/sandbox_network_proxy.rs" "sandbox_unavailable" 18 false [];

    (* cli/tests/sandbox_tty.rs *)
    hg "cli/tests/sandbox_tty.rs" "run_probe" 93 true [];

    (* cli/tests/shared_sandbox_launcher.rs *)
    hg "cli/tests/shared_sandbox_launcher.rs" "sandbox_available" 29 false [];
    hg "cli/tests/shared_sandbox_launcher.rs" "sandbox_available" 46 false [];
    hg "cli/tests/shared_sandbox_launcher.rs" "spawn_launcher" 95 false [];
    hg "cli/tests/shared_sandbox_launcher.rs" "start_launcher" 111 true [];
    hg "cli/tests/shared_sandbox_launcher.rs" "next_event" 120 true [];
    hg "cli/tests/shared_sandbox_launcher.rs" "stop_launcher" 160 true [];

    (* cli/tests/update.rs *)
    hg "cli/tests/update.rs" "codex_command" 6 false [];

    (* cli/tests/worktree.rs *)
    hg "cli/tests/worktree.rs" "git" 20 false [];
    hg "cli/tests/worktree.rs" "feed" 44 false [];
    hg "cli/tests/worktree.rs" "rejected_start" 77 true [(Star_glyph, "code", "prev:word:if", 0)];
    hg "cli/tests/worktree.rs" "worktree_start_and_fork" 151 true
      [
       (Shr_glyph, "gt", "prev:word:_", 1); (Shr_glyph, "open-paren", "prev:word:_", 2);
       (Shr_glyph, "gt", "prev:word:_", 2); (Shr_glyph, "open-paren", "prev:word:_", 2);
       (Shr_glyph, "gt", "prev:word:_", 3); (Shr_glyph, "open-paren", "prev:word:_", 1);
       (Char_tick, "comma", "prev:open-paren", 2); (Char_tick, "comma", "prev:open-paren", 2);
       (Shr_glyph, "open-paren", "prev:word:_", 2); (Star_glyph, "path", "prev:open-paren", 3);
       (Star_glyph, "path", "prev:open-paren", 1); (Char_tick, "comma", "prev:open-paren", 0) ];
    hg "cli/tests/worktree.rs" "drop" 279 false [];

    (* exec/tests/event_processor_with_json_output.rs *)
    hg "exec/tests/event_processor_with_json_output.rs" "final_answer_events" 1596 false [];
    hg "exec/tests/event_processor_with_json_output.rs" "check_streamed_final_message" 1831 false [];

    (* exec/tests/suite/approval_policy.rs *)
    hg "exec/tests/suite/approval_policy.rs" "run_exec_with_config" 7 true [];
    hg "exec/tests/suite/approval_policy.rs" "run_exec_with_auto_review_config" 34 true [];

    (* exec/tests/suite/completion_backfill_tests.rs *)
    hg "exec/tests/suite/completion_backfill_tests.rs" "body_contains" 17 false [];

    (* exec/tests/suite/daybreak.rs *)
    hg "exec/tests/suite/daybreak.rs" "started_thread" 9 false [];
    hg "exec/tests/suite/daybreak.rs" "configured_daybreak_exec" 225 true [];

    (* exec/tests/suite/ephemeral.rs *)
    hg "exec/tests/suite/ephemeral.rs" "exec_sse_response" 10 false [];
    hg "exec/tests/suite/ephemeral.rs" "session_rollout_count" 18 false [];

    (* exec/tests/suite/resume.rs *)
    hg "exec/tests/suite/resume.rs" "find_session_file_containing_marker" 20 false [];
    hg "exec/tests/suite/resume.rs" "extract_conversation_id" 68 false [];
    hg "exec/tests/suite/resume.rs" "last_user_image_count" 80 false [];
    hg "exec/tests/suite/resume.rs" "exec_sse_response" 113 false [];
    hg "exec/tests/suite/resume.rs" "mount_exec_responses" 123 true [];

    (* exec/tests/suite/sandbox.rs *)
    hg "exec/tests/suite/sandbox.rs" "spawn_command_under_sandbox" 15 true [];
    hg "exec/tests/suite/sandbox.rs" "linux_sandbox_test_env" 101 true [];
    hg "exec/tests/suite/sandbox.rs" "can_apply_linux_sandbox_policy" 124 true [];
    hg "exec/tests/suite/sandbox.rs" "unix_sock_body" 419 false
      [
       (Star_glyph, "const", "prev:word:as", 1); (Star_glyph, "mut", "prev:word:as", 1);
       (Star_glyph, "const", "prev:word:as", 1); (Star_glyph, "mut", "prev:word:as", 1) ];
    hg "exec/tests/suite/sandbox.rs" "run_code_under_sandbox" 505 true [];

    (* exec/tests/suite/seatbelt.rs *)
    hg "exec/tests/suite/seatbelt.rs" "workspace_fixture" 122 false [];
    hg "exec/tests/suite/seatbelt.rs" "permission_profile" 133 false [];
    hg "exec/tests/suite/seatbelt.rs" "denied_glob_profile" 154 false [];
    hg "exec/tests/suite/seatbelt.rs" "run_sandboxed_command" 164 true [];
    hg "exec/tests/suite/seatbelt.rs" "run_path_command" 184 true [];
    hg "exec/tests/suite/seatbelt.rs" "assert_denied_read" 198 true [];
    hg "exec/tests/suite/seatbelt.rs" "assert_file_contents" 212 false [];
    hg "exec/tests/suite/seatbelt.rs" "run_shell_command" 216 true [];
    hg "exec/tests/suite/seatbelt.rs" "run_after_policy_applied" 236 true [];

    (* exec/tests/suite/server_error_exit.rs *)
    hg "exec/tests/suite/server_error_exit.rs" "command" 33 false [];
    hg "exec/tests/suite/server_error_exit.rs" "check_sigterm_cleanup" 102 true
      [
       (Star_glyph, "number", "prev:number", 0); (Plus_glyph, "Unpin", "prev:word:AsyncRead", 0);
       (Plus_glyph, "std", "prev:close-paren", 0) ];

    (* exec/tests/suite/worktree.rs *)
    hg "exec/tests/suite/worktree.rs" "git" 24 false [];
    hg "exec/tests/suite/worktree.rs" "started_thread" 43 false [(Shr_glyph, "open-paren", "prev:word:_", 0)];

  ]

let live_helper_glyph_case_count =
  List.length live_helper_glyph_cases

let key file name line =
  file ^ "\t" ^ name ^ "\t" ^ string_of_int line

let row_keys =
  List.sort String.compare
    (List.map
       (fun c -> key c.hg_file c.hg_name c.hg_line)
       live_helper_glyph_cases)

let all_entries =
  List.concat_map (fun c -> c.hg_entries)
    live_helper_glyph_cases

let kind_count kind =
  List.length
    (List.filter (fun (k, _, _, _) -> k = kind) all_entries)

let kind_cases kind =
  List.length
    (List.filter
       (fun c ->
         List.exists (fun (k, _, _, _) -> k = kind)
           c.hg_entries)
       live_helper_glyph_cases)

let kind_subject_count kind subject =
  List.length
    (List.filter
       (fun (k, s, _, _) -> k = kind && s = subject)
       all_entries)

let kind_detail_count kind detail =
  List.length
    (List.filter
       (fun (k, _, d, _) -> k = kind && d = detail)
       all_entries)

let subject_count subject =
  List.length
    (List.filter (fun (_, s, _, _) -> s = subject)
       all_entries)

let detail_count detail =
  List.length
    (List.filter (fun (_, _, d, _) -> d = detail)
       all_entries)

let distinct strings =
  List.length (List.sort_uniq String.compare strings)

let domain_entries domain =
  List.fold_left
    (fun acc c ->
      acc
      + if domain_of_file c.hg_file = domain then
          List.length c.hg_entries
        else 0)
    0 live_helper_glyph_cases

let domain_rows domain =
  List.length
    (List.filter
       (fun c -> domain_of_file c.hg_file = domain)
       live_helper_glyph_cases)

let domain_cases_with_entries domain =
  List.length
    (List.filter
       (fun c ->
         domain_of_file c.hg_file = domain
         && c.hg_entries <> [])
       live_helper_glyph_cases)

let cases_with_kind_count n =
  List.length
    (List.filter
       (fun c ->
         List.length
           (List.sort_uniq compare
              (List.map (fun (k, _, _, _) -> k)
                 c.hg_entries))
         = n)
       live_helper_glyph_cases)

let entries_of_async async_ =
  List.fold_left
    (fun acc c ->
      acc
      + if c.hg_async = async_ then
          List.length c.hg_entries
        else 0)
    0 live_helper_glyph_cases

let cases_with_entries_of_async async_ =
  List.length
    (List.filter
       (fun c -> c.hg_async = async_ && c.hg_entries <> [])
       live_helper_glyph_cases)

let max_entries =
  List.fold_left
    (fun acc c -> max acc (List.length c.hg_entries))
    0 live_helper_glyph_cases

let entries_of_helper name =
  List.fold_left
    (fun acc c ->
      acc
      + if c.hg_name = name then List.length c.hg_entries
        else 0)
    0 live_helper_glyph_cases

let depth_count n =
  List.length
    (List.filter (fun (_, _, _, d) -> d = n) all_entries)


let live_helper_glyph_goldens_check () =
  let registry_keys =
    List.sort String.compare
      (List.filter_map
         (fun i ->
           let open Codex_cli_live_test_fixture_surface in
           if i.lf_kind = Helper_fn then
             Some (key i.lf_file i.lf_name i.lf_line)
           else None)
         Codex_cli_live_test_fixture_surface
         .live_fixture_items)
  in
  let round73_keys =
    List.sort String.compare
      (List.map
         (fun c ->
           let open
             Codex_cli_live_test_helper_keyword_surface
           in
           key c.hkw_file c.hkw_name c.hkw_line)
         Codex_cli_live_test_helper_keyword_surface
         .live_helper_keyword_cases)
  in
  [
    ( "141 helper rows, set equals round-20 Helper_fn \
       registry and round-73 rows",
      live_helper_glyph_case_count = 141
      && row_keys = registry_keys
      && row_keys = round73_keys );
    ( "row order and async flags agree with round 73, \
       55 async",
      List.length
        (List.filter (fun c -> c.hg_async)
           live_helper_glyph_cases)
      = 55
      && List.for_all2
           (fun c d ->
             let open
               Codex_cli_live_test_helper_keyword_surface
             in
             c.hg_file = d.hkw_file
             && c.hg_name = d.hkw_name
             && c.hg_line = d.hkw_line
             && c.hg_async = d.hkw_async)
           live_helper_glyph_cases
           Codex_cli_live_test_helper_keyword_surface
           .live_helper_keyword_cases );
    ( "57 entries in 15 helpers, 126 spelling none",
      List.length all_entries = 57
      && List.length
           (List.filter (fun c -> c.hg_entries <> [])
              live_helper_glyph_cases)
         = 15
      && cases_with_kind_count 0 = 126 );
    ( "async 46 in 9 of 55, sync 11 in 6 of 86",
      entries_of_async true = 46
      && cases_with_entries_of_async true = 9
      && entries_of_async false = 11
      && cases_with_entries_of_async false = 6 );
    ( "domains integration 47/11 exec 8/3 doctor 0/0 \
       support 2/1",
      domain_entries Integration_helper = 47
      && domain_cases_with_entries Integration_helper = 11
      && domain_entries Exec_helper = 8
      && domain_cases_with_entries Exec_helper = 3
      && domain_entries Doctor_helper = 0
      && domain_cases_with_entries Doctor_helper = 0
      && domain_entries Support_helper = 2
      && domain_cases_with_entries Support_helper = 1
      && domain_rows Integration_helper = 95
      && domain_rows Exec_helper = 32
      && domain_rows Doctor_helper = 5
      && domain_rows Support_helper = 9 );
    ( "39 files define helpers, 10 carry entries, max \
       22 then 12 scenario helpers",
      distinct (List.map (fun c -> c.hg_file)
                  live_helper_glyph_cases)
      = 39
      && distinct
           (List.map (fun c -> c.hg_file)
              (List.filter (fun c -> c.hg_entries <> [])
                 live_helper_glyph_cases))
         = 10
      && max_entries = 22
      && entries_of_helper "daemon_startup" = 22
      && entries_of_helper "worktree_start_and_fork" = 12 );
    ( "every glyph kind and carrier count",
      kind_count Star_glyph = 31 && kind_count Shr_glyph = 12
      && kind_count Char_tick = 7 && kind_count Minus_glyph = 4
      && kind_count Plus_glyph = 3
      && kind_cases Star_glyph = 8 && kind_cases Shr_glyph = 5
      && kind_cases Char_tick = 5 && kind_cases Minus_glyph = 2
      && kind_cases Plus_glyph = 2 );
    ( "star reconciles deref 25 multiply 2 pointer 4",
      kind_subject_count Star_glyph "ready" = 7
      && kind_subject_count Star_glyph "input" = 4
      && kind_subject_count Star_glyph "number" = 2
      && kind_detail_count Star_glyph "prev:number" = 2
      && kind_subject_count Star_glyph "const" = 2
      && kind_subject_count Star_glyph "mut" = 2
      && kind_detail_count Star_glyph "prev:word:as" = 4 );
    ( "shr generic closings, char argument seats",
      kind_detail_count Shr_glyph "prev:word:_" = 12
      && kind_subject_count Shr_glyph "open-paren" = 9
      && kind_subject_count Shr_glyph "gt" = 3
      && kind_detail_count Char_tick "prev:open-paren" = 7
      && kind_subject_count Char_tick "close-paren" = 4
      && kind_subject_count Char_tick "comma" = 3 );
    ( "minus unary 3 subtract 1, plus add 2 bound 1",
      kind_subject_count Minus_glyph "number" = 4
      && kind_detail_count Minus_glyph "prev:colon" = 3
      && kind_detail_count Minus_glyph
           "prev:word:expected_registry_requests"
         = 1
      && kind_subject_count Plus_glyph "Duration" = 1
      && kind_subject_count Plus_glyph "std" = 1
      && kind_subject_count Plus_glyph "Unpin" = 1
      && kind_detail_count Plus_glyph "prev:close-paren" = 2
      && kind_detail_count Plus_glyph "prev:word:AsyncRead" = 1 );
    ( "22 subjects, 16 details, top seats",
      distinct (List.map (fun (_, s, _, _) -> s)
                  all_entries)
      = 22
      && distinct (List.map (fun (_, _, d, _) -> d)
                     all_entries)
         = 16
      && subject_count "open-paren" = 9
      && subject_count "ready" = 7
      && subject_count "number" = 6
      && detail_count "prev:open-paren" = 14
      && detail_count "prev:word:_" = 12 );
    ( "kinds per helper distribution",
      cases_with_kind_count 1 = 10
      && cases_with_kind_count 2 = 3
      && cases_with_kind_count 3 = 2
      && cases_with_kind_count 4 = 0 );
    ( "glyph depths 13/12/6/7/7/11/0/0/1",
      depth_count 0 = 13 && depth_count 1 = 12
      && depth_count 2 = 6 && depth_count 3 = 7
      && depth_count 4 = 7 && depth_count 5 = 11
      && depth_count 6 = 0 && depth_count 7 = 0
      && depth_count 8 = 1 );
  ]
