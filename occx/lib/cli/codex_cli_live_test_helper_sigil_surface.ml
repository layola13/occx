(* Cli completeness deepening round 64: live-test
   helper-body sigil surface (2026-12-26; upstream
   52baeae).

   Remaining untranscribed cli surface was 0; rounds
   20/22/24/26-63 transcribed the helper definitions,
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
   ampersand, exclamation and angle-bracket surfaces,
   but no round registered the hash and at sigils the
   141 helper fns themselves spell -- the in-body
   #[cfg(...)] gates round 43 counted only as 32
   attribute spans outside its call taxonomy and the
   lone insta inline-snapshot @ no round counted at
   all.  This module transcribes that surface 1:1 per
   helper, in body order, over all 67 live-test .rs
   files (string/comment/raw-string aware, nested fn
   bodies excluded from their parent and counted in
   their own row, closure bodies included; the fn
   census reconciles exactly 565 = 424 cases + 141
   helpers, the (file, name, line) row set and order
   equal the round-20 Helper_fn set and the round-63
   rows exactly with async agreement; extractor
   validated against known totals ? 580, ! 464,
   & 496, | 317, < 68, > 127 before use): 33 entries
   in 10 helpers, the other 131 spelling neither
   sigil in-body.  Async-led: 6 of 55 async helpers
   carry 22 entries against 4 of 86 sync carrying 11.
   Domains integration 22 entries in 6 helpers, exec
   4/2, support 2/1, doctor 5/1; 39 files define
   helpers, 9 carry entries; max 10 in daemon_startup,
   then worktree_start_and_fork 6 and the doctor
   path-safety new 5 -- the three hold 21 of the 33.
   The subject is the cfg predicate shape with string
   values folded to their key (target_os, target_arch)
   for a hash and the enclosing macro head for the at;
   the detail is next:<gated item form> for a hash
   (let, if, block, expr:<head>, macro:ensure,
   match-arm) and next:raw-string for the at; the int
   is the brace depth of the sigil inside the helper
   body (0 at body top level; struct and json! braces
   count, so it is syntactic nesting, not block
   nesting alone).  Head names and counts only, no
   fixture values.

   - Cfg_attribute_hash 32 in 9 helpers (21 async
     against 11 sync), every hash in every helper
     body: predicate unix 8, target_os 7,
     all(target_os,target_arch) 4, windows 4,
     not(unix) 4, not(all(target_os,target_arch)) 2,
     not(target_os) 2, not(windows) 1.  Nine
     predicates are not(...) negations and six spell
     an all(...) conjunction; no any(...), no
     debug_assertions, no cfg_attr and no inner
     #![...] attribute occurs in-body, and no other
     attribute head (derive, allow, test) is ever
     spelled inside a helper.  What the gate guards:
     next:let 11 (the paired platform bindings --
     elevated, home, root, socket home, sandbox exe),
     next:if 7, next:expr:std 4 (the symlink and
     write statements), next:block 3 (the two
     all(...) copy blocks and the doctor unix block),
     next:macro:ensure 2 (the all(...) Rosetta
     guards in daemon_startup and worktree),
     next:expr:fs 2 (the not(unix) hard_link
     fallbacks), next:expr:cli 2 (the server-error
     sandbox argument pair) and next:match-arm 1
     (the unix-only UnknownMethodVariant arm in
     respond_to_queue_request).  Complementary
     positive/negative pairs are the norm: all and
     not(all) in support and doctor new, windows and
     not(windows) for elevated, unix and not(unix)
     for home, root and both symlink sites,
     target_os and not(target_os) for the socket
     home and the server-error arguments; the
     unpaired gates are the two ensure guards, the
     restore and user_home unix lets, the depth-8
     linux action check, the doctor windows writes,
     the queue match arm, the worktree windows if
     and the two target_os let/if pairs whose
     complement is a second target_os spelling
     (sandbox_unavailable, spawn_command_under_
     sandbox).
   - Snapshot_at 1 in 1 helper, the only at-sign in
     any helper body: the insta assert_snapshot
     inline-snapshot marker before a raw string in
     assert_no_browser_exchanges_pasted_callback_
     and_saves_credentials at depth 1.  No at-binding
     pattern, no macro metavariable and no range
     pattern binding occurs in-body.
   - 9 distinct subjects, unix 8 the mode; 9
     distinct details, next:let 11 the mode.  Brace
     depth 0 holds 23 entries, 1 holds 8, 2 holds 1,
     3 through 7 none, 8 the deepest 1 (the linux
     action gate inside the daemon_startup metric
     checks).  No helper carries both kinds: 10
     carry one kind, 131 none.  Doctor and support
     spell only cfg hashes; the snapshot at is
     integration-only.

   Outside the taxonomy, counted here: the 141
   bodies spell 32 hash and 1 at characters outside
   strings and comments and every one is entered
   above.  The remaining sigils are absent outright:
   dollar, percent, caret, tilde, backslash and
   backtick each occur 0 times outside strings and
   comments in helper bodies (no macro definition,
   no remainder, no bitwise xor, no escape spelled
   outside a literal).  Recheck of rounds 20/43/63
   against this extractor (registered, earlier rounds
   not rewritten): the row set, order and async flags
   reproduce round 63 exactly; the 32 hashes
   reproduce round 43's outside-taxonomy attribute
   spans entry for entry in total, and its 47 inner
   calls reconcile as cfg 32 plus not 9 plus all 6,
   the not and all counts reproducing here as the
   negated and conjunction predicate totals.
   Extractor deviations found and fixed this round,
   each pinned by the goldens: the masked predicate
   strings first hid the target_os key shape until
   the predicate was re-read from the unmasked
   source with values folded to keys, and the at
   first read as a pattern binding until its insta
   assert_snapshot context was required.  The sigil
   layer is the unregistered surface: 33 characters
   no round registered, in particular the 11
   cfg-gated let bindings and the lone snapshot at.
   No production deviation found this round
   (test-only surface; the only production-adjacent
   change is added -s/-a/-c help/error differential
   probes in codex_cli_sandbox_argument_probes
   pinning existing wording; the one oracle/source
   divergence found, the -c help text, is version
   drift -- oracle 0.164.0-alpha.9 shows the older
   Override a configuration value text where
   upstream 52baeae reads Deprecated/legacy, and
   occx matches the source).  Goldens
   cross-check the row set against the round-20
   Helper_fn registry and the round-63 rows (exact
   set and order equality on file/name/line, async
   agreement) and pin every kind, subject and shape,
   per-domain splits and depths.  Nothing here runs
   a test; live replay of the 424 stays with the
   differential loop.

   Reuse: ococ has no codex live-test surface;
   nothing carried verbatim per lion criterion, no
   link to ocaml_opencode_lib.  New-write share:
   100% (helper sigil data is upstream semantics
   copied 1:1; head names and counts only, no
   fixture values). *)

type helper_sigil_kind =
  | Cfg_attribute_hash
  | Snapshot_at

type helper_sigil_domain =
  | Doctor_helper
  | Integration_helper
  | Exec_helper
  | Support_helper

type live_helper_sigil_case = {
  hsig_file : string;
  hsig_name : string;
  hsig_line : int;
  hsig_async : bool;
  hsig_entries :
    (helper_sigil_kind * string * string * int) list;
      (* kind, cfg predicate shape or macro head,
         gated item form, brace depth, in body
         order *)
}

let hsig file name line async_ entries =
  {
    hsig_file = file;
    hsig_name = name;
    hsig_line = line;
    hsig_async = async_;
    hsig_entries = entries;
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

let live_helper_sigil_cases =
  [

    (* cli/tests/app_server.rs *)
    hsig "cli/tests/app_server.rs" "codex_command" 14 false
      [];

    (* cli/tests/app_server_daemon/package.rs *)
    hsig "cli/tests/app_server_daemon/package.rs" "packaged_daemon_launch" 21 false
      [];

    (* cli/tests/app_server_daemon/support.rs *)
    hsig "cli/tests/app_server_daemon/support.rs" "new" 24 false
      [(Cfg_attribute_hash, "all(target_os,target_arch)", "next:block", 0);
      (Cfg_attribute_hash, "not(all(target_os,target_arch))", "next:if", 0)];
    hsig "cli/tests/app_server_daemon/support.rs" "command" 75 false
      [];
    hsig "cli/tests/app_server_daemon/support.rs" "lifecycle" 81 false
      [];
    hsig "cli/tests/app_server_daemon/support.rs" "pid" 94 false
      [];
    hsig "cli/tests/app_server_daemon/support.rs" "drop" 104 false
      [];
    hsig "cli/tests/app_server_daemon/support.rs" "signal" 116 false
      [];
    hsig "cli/tests/app_server_daemon/support.rs" "wait_for_exit" 126 false
      [];

    (* cli/tests/app_server_daemon_windows.rs *)
    hsig "cli/tests/app_server_daemon_windows.rs" "drop" 56 false
      [];

    (* cli/tests/cloud_config.rs *)
    hsig "cli/tests/cloud_config.rs" "for_backend" 59 true
      [];
    hsig "cli/tests/cloud_config.rs" "new" 105 true
      [];
    hsig "cli/tests/cloud_config.rs" "command" 142 false
      [];
    hsig "cli/tests/cloud_config.rs" "output" 160 true
      [];
    hsig "cli/tests/cloud_config.rs" "assert_user_config_unchanged" 173 false
      [];
    hsig "cli/tests/cloud_config.rs" "mock_startup_bundle" 475 true
      [];
    hsig "cli/tests/cloud_config.rs" "successful_json" 535 true
      [];
    hsig "cli/tests/cloud_config.rs" "check_registration" 764 true
      [];

    (* cli/tests/common/remote_exec.rs *)
    hsig "cli/tests/common/remote_exec.rs" "start" 38 true
      [];
    hsig "cli/tests/common/remote_exec.rs" "caller_command" 109 false
      [];

    (* cli/tests/daemon_startup.rs *)
    hsig "cli/tests/daemon_startup.rs" "check_terminal_resume_procfs" 16 false
      [];
    hsig "cli/tests/daemon_startup.rs" "daemon_startup" 241 true
      [(Cfg_attribute_hash, "windows", "next:let", 0);
      (Cfg_attribute_hash, "not(windows)", "next:let", 0);
      (Cfg_attribute_hash, "unix", "next:let", 0);
      (Cfg_attribute_hash, "not(unix)", "next:let", 0);
      (Cfg_attribute_hash, "all(target_os,target_arch)", "next:macro:ensure", 0);
      (Cfg_attribute_hash, "unix", "next:let", 0);
      (Cfg_attribute_hash, "unix", "next:if", 0);
      (Cfg_attribute_hash, "unix", "next:expr:std", 1);
      (Cfg_attribute_hash, "not(unix)", "next:expr:fs", 1);
      (Cfg_attribute_hash, "target_os", "next:if", 8)];

    (* cli/tests/debug_clear_memories.rs *)
    hsig "cli/tests/debug_clear_memories.rs" "codex_command" 9 false
      [];

    (* cli/tests/debug_models.rs *)
    hsig "cli/tests/debug_models.rs" "codex_command" 6 false
      [];

    (* cli/tests/doctor_enterprise_network.rs *)
    hsig "cli/tests/doctor_enterprise_network.rs" "local_provider" 24 true
      [];
    hsig "cli/tests/doctor_enterprise_network.rs" "local_command" 46 false
      [];
    hsig "cli/tests/doctor_enterprise_network.rs" "doctor_report" 454 false
      [];

    (* cli/tests/doctor_path_safety.rs *)
    hsig "cli/tests/doctor_path_safety.rs" "new" 36 false
      [(Cfg_attribute_hash, "all(target_os,target_arch)", "next:block", 0);
      (Cfg_attribute_hash, "not(all(target_os,target_arch))", "next:if", 0);
      (Cfg_attribute_hash, "unix", "next:block", 1);
      (Cfg_attribute_hash, "windows", "next:expr:std", 1);
      (Cfg_attribute_hash, "windows", "next:expr:std", 0)];
    hsig "cli/tests/doctor_path_safety.rs" "command" 118 false
      [];

    (* cli/tests/exec_server.rs *)
    hsig "cli/tests/exec_server.rs" "codex_command" 64 false
      [];
    hsig "cli/tests/exec_server.rs" "assert_pat_registry_reload" 219 true
      [];
    hsig "cli/tests/exec_server.rs" "accept_parent_lifetime_websocket" 1041 true
      [];
    hsig "cli/tests/exec_server.rs" "registered_parent_lifetime_executor_public_key" 1054 true
      [];
    hsig "cli/tests/exec_server.rs" "proxy_parent_lifetime_relay" 1069 true
      [];
    hsig "cli/tests/exec_server.rs" "send_json_line" 1241 true
      [];
    hsig "cli/tests/exec_server.rs" "wait_for_response" 1300 true
      [];
    hsig "cli/tests/exec_server.rs" "assert_metric_point" 1320 false
      [];

    (* cli/tests/features.rs *)
    hsig "cli/tests/features.rs" "codex_command" 22 false
      [];

    (* cli/tests/login.rs *)
    hsig "cli/tests/login.rs" "codex_command" 33 false
      [];
    hsig "cli/tests/login.rs" "workload_identity_command" 39 false
      [];
    hsig "cli/tests/login.rs" "write_file_auth_config" 51 false
      [];
    hsig "cli/tests/login.rs" "read_auth_json" 59 false
      [];

    (* cli/tests/marketplace_add.rs *)
    hsig "cli/tests/marketplace_add.rs" "codex_command" 11 false
      [];
    hsig "cli/tests/marketplace_add.rs" "write_marketplace_source" 17 false
      [];

    (* cli/tests/marketplace_remove.rs *)
    hsig "cli/tests/marketplace_remove.rs" "codex_command" 12 false
      [];
    hsig "cli/tests/marketplace_remove.rs" "configured_marketplace_update" 18 false
      [];
    hsig "cli/tests/marketplace_remove.rs" "write_installed_marketplace" 27 false
      [];

    (* cli/tests/marketplace_upgrade.rs *)
    hsig "cli/tests/marketplace_upgrade.rs" "codex_command" 10 false
      [];

    (* cli/tests/mcp_add_remove.rs *)
    hsig "cli/tests/mcp_add_remove.rs" "codex_command" 17 false
      [];

    (* cli/tests/mcp_list.rs *)
    hsig "cli/tests/mcp_list.rs" "codex_command" 32 false
      [];
    hsig "cli/tests/mcp_list.rs" "configure_http_oauth_server" 38 true
      [];

    (* cli/tests/mcp_login.rs *)
    hsig "cli/tests/mcp_login.rs" "new" 41 true
      [];
    hsig "cli/tests/mcp_login.rs" "with_scopes" 45 true
      [];
    hsig "cli/tests/mcp_login.rs" "mount_oauth" 75 true
      [];
    hsig "cli/tests/mcp_login.rs" "mount_resource_metadata" 112 true
      [];
    hsig "cli/tests/mcp_login.rs" "start" 136 true
      [];
    hsig "cli/tests/mcp_login.rs" "read_authorization_url" 173 true
      [];
    hsig "cli/tests/mcp_login.rs" "callback" 201 false
      [];
    hsig "cli/tests/mcp_login.rs" "finish" 212 true
      [];
    hsig "cli/tests/mcp_login.rs" "assert_no_browser_exchanges_pasted_callback_and_saves_credentials" 332 true
      [(Snapshot_at, "assert_snapshot", "next:raw-string", 1)];

    (* cli/tests/plugin_cli.rs *)
    hsig "cli/tests/plugin_cli.rs" "marketplace_list_row" 38 false
      [];
    hsig "cli/tests/plugin_cli.rs" "codex_command" 46 false
      [];
    hsig "cli/tests/plugin_cli.rs" "codex_command_in" 53 false
      [];
    hsig "cli/tests/plugin_cli.rs" "configured_local_marketplace" 59 false
      [];
    hsig "cli/tests/plugin_cli.rs" "write_plugins_enabled_config" 68 false
      [];
    hsig "cli/tests/plugin_cli.rs" "write_marketplace_source_with_manifest" 78 false
      [];
    hsig "cli/tests/plugin_cli.rs" "write_marketplace_source" 99 false
      [];
    hsig "cli/tests/plugin_cli.rs" "write_marketplace_source_with_explicit_empty_products" 117 false
      [];
    hsig "cli/tests/plugin_cli.rs" "setup_local_marketplace" 138 false
      [];
    hsig "cli/tests/plugin_cli.rs" "setup_unconfigured_local_marketplace" 152 false
      [];
    hsig "cli/tests/plugin_cli.rs" "setup_local_marketplace_with_explicit_empty_products" 160 false
      [];
    hsig "cli/tests/plugin_cli.rs" "setup_configured_marketplace_without_manifest" 174 false
      [];
    hsig "cli/tests/plugin_cli.rs" "setup_configured_marketplace_with_malformed_manifest" 187 false
      [];
    hsig "cli/tests/plugin_cli.rs" "setup_local_marketplace_with_implicit_system_roots" 209 false
      [];
    hsig "cli/tests/plugin_cli.rs" "setup_custom_marketplace_under_implicit_system_root" 244 false
      [];
    hsig "cli/tests/plugin_cli.rs" "remove_installed_plugin_config" 264 false
      [];
    hsig "cli/tests/plugin_cli.rs" "setup_configured_local_marketplace_with_missing_source" 288 false
      [];
    hsig "cli/tests/plugin_cli.rs" "setup_configured_local_marketplace_with_invalid_name" 302 false
      [];
    hsig "cli/tests/plugin_cli.rs" "assert_configured_marketplace_snapshot_failure" 317 false
      [];
    hsig "cli/tests/plugin_cli.rs" "assert_marketplace_failure" 332 false
      [];
    hsig "cli/tests/plugin_cli.rs" "assert_plugin_list_succeeds_when_stdout_closes_early" 654 true
      [];
    hsig "cli/tests/plugin_cli.rs" "sample_remote_plugin_bundle" 1194 false
      [];
    hsig "cli/tests/plugin_cli.rs" "new" 1222 true
      [];
    hsig "cli/tests/plugin_cli.rs" "write_local_curated_marketplace" 1262 false
      [];
    hsig "cli/tests/plugin_cli.rs" "run" 1295 true
      [];
    hsig "cli/tests/plugin_cli.rs" "success" 1309 true
      [];
    hsig "cli/tests/plugin_cli.rs" "expected_remote_installation" 1320 false
      [];

    (* cli/tests/queue.rs *)
    hsig "cli/tests/queue.rs" "socket_test_home" 31 false
      [(Cfg_attribute_hash, "target_os", "next:let", 0);
      (Cfg_attribute_hash, "not(target_os)", "next:let", 0)];
    hsig "cli/tests/queue.rs" "respond_to_queue_request" 40 true
      [(Cfg_attribute_hash, "unix", "next:match-arm", 1)];
    hsig "cli/tests/queue.rs" "run_remote_queue_command" 225 true
      [];
    hsig "cli/tests/queue.rs" "wait_for_socket" 273 true
      [];
    hsig "cli/tests/queue.rs" "assert_queue_rejects_daemon_bypass" 991 true
      [];

    (* cli/tests/rollout_trace.rs *)
    hsig "cli/tests/rollout_trace.rs" "reduce_with_recording_binary" 333 true
      [];

    (* cli/tests/sandbox_cloud_config.rs *)
    hsig "cli/tests/sandbox_cloud_config.rs" "run_cloud_sandbox" 253 true
      [];
    hsig "cli/tests/sandbox_cloud_config.rs" "run_cloud_sandbox_command" 271 true
      [];

    (* cli/tests/sandbox_network_proxy.rs *)
    hsig "cli/tests/sandbox_network_proxy.rs" "sandbox_unavailable" 18 false
      [(Cfg_attribute_hash, "target_os", "next:if", 0);
      (Cfg_attribute_hash, "target_os", "next:if", 0)];

    (* cli/tests/sandbox_tty.rs *)
    hsig "cli/tests/sandbox_tty.rs" "run_probe" 93 true
      [];

    (* cli/tests/shared_sandbox_launcher.rs *)
    hsig "cli/tests/shared_sandbox_launcher.rs" "sandbox_available" 29 false
      [];
    hsig "cli/tests/shared_sandbox_launcher.rs" "sandbox_available" 46 false
      [];
    hsig "cli/tests/shared_sandbox_launcher.rs" "spawn_launcher" 95 false
      [];
    hsig "cli/tests/shared_sandbox_launcher.rs" "start_launcher" 111 true
      [];
    hsig "cli/tests/shared_sandbox_launcher.rs" "next_event" 120 true
      [];
    hsig "cli/tests/shared_sandbox_launcher.rs" "stop_launcher" 160 true
      [];

    (* cli/tests/update.rs *)
    hsig "cli/tests/update.rs" "codex_command" 6 false
      [];

    (* cli/tests/worktree.rs *)
    hsig "cli/tests/worktree.rs" "git" 20 false
      [];
    hsig "cli/tests/worktree.rs" "feed" 44 false
      [];
    hsig "cli/tests/worktree.rs" "rejected_start" 77 true
      [];
    hsig "cli/tests/worktree.rs" "worktree_start_and_fork" 151 true
      [(Cfg_attribute_hash, "unix", "next:let", 0);
      (Cfg_attribute_hash, "not(unix)", "next:let", 0);
      (Cfg_attribute_hash, "all(target_os,target_arch)", "next:macro:ensure", 0);
      (Cfg_attribute_hash, "unix", "next:expr:std", 1);
      (Cfg_attribute_hash, "not(unix)", "next:expr:fs", 1);
      (Cfg_attribute_hash, "windows", "next:if", 2)];
    hsig "cli/tests/worktree.rs" "drop" 279 false
      [];

    (* exec/tests/event_processor_with_json_output.rs *)
    hsig "exec/tests/event_processor_with_json_output.rs" "final_answer_events" 1596 false
      [];
    hsig "exec/tests/event_processor_with_json_output.rs" "check_streamed_final_message" 1831 false
      [];

    (* exec/tests/suite/approval_policy.rs *)
    hsig "exec/tests/suite/approval_policy.rs" "run_exec_with_config" 7 true
      [];
    hsig "exec/tests/suite/approval_policy.rs" "run_exec_with_auto_review_config" 34 true
      [];

    (* exec/tests/suite/completion_backfill_tests.rs *)
    hsig "exec/tests/suite/completion_backfill_tests.rs" "body_contains" 17 false
      [];

    (* exec/tests/suite/daybreak.rs *)
    hsig "exec/tests/suite/daybreak.rs" "started_thread" 9 false
      [];
    hsig "exec/tests/suite/daybreak.rs" "configured_daybreak_exec" 225 true
      [];

    (* exec/tests/suite/ephemeral.rs *)
    hsig "exec/tests/suite/ephemeral.rs" "exec_sse_response" 10 false
      [];
    hsig "exec/tests/suite/ephemeral.rs" "session_rollout_count" 18 false
      [];

    (* exec/tests/suite/resume.rs *)
    hsig "exec/tests/suite/resume.rs" "find_session_file_containing_marker" 20 false
      [];
    hsig "exec/tests/suite/resume.rs" "extract_conversation_id" 68 false
      [];
    hsig "exec/tests/suite/resume.rs" "last_user_image_count" 80 false
      [];
    hsig "exec/tests/suite/resume.rs" "exec_sse_response" 113 false
      [];
    hsig "exec/tests/suite/resume.rs" "mount_exec_responses" 123 true
      [];

    (* exec/tests/suite/sandbox.rs *)
    hsig "exec/tests/suite/sandbox.rs" "spawn_command_under_sandbox" 15 true
      [(Cfg_attribute_hash, "target_os", "next:let", 0);
      (Cfg_attribute_hash, "target_os", "next:let", 0)];
    hsig "exec/tests/suite/sandbox.rs" "linux_sandbox_test_env" 101 true
      [];
    hsig "exec/tests/suite/sandbox.rs" "can_apply_linux_sandbox_policy" 124 true
      [];
    hsig "exec/tests/suite/sandbox.rs" "unix_sock_body" 419 false
      [];
    hsig "exec/tests/suite/sandbox.rs" "run_code_under_sandbox" 505 true
      [];

    (* exec/tests/suite/seatbelt.rs *)
    hsig "exec/tests/suite/seatbelt.rs" "workspace_fixture" 122 false
      [];
    hsig "exec/tests/suite/seatbelt.rs" "permission_profile" 133 false
      [];
    hsig "exec/tests/suite/seatbelt.rs" "denied_glob_profile" 154 false
      [];
    hsig "exec/tests/suite/seatbelt.rs" "run_sandboxed_command" 164 true
      [];
    hsig "exec/tests/suite/seatbelt.rs" "run_path_command" 184 true
      [];
    hsig "exec/tests/suite/seatbelt.rs" "assert_denied_read" 198 true
      [];
    hsig "exec/tests/suite/seatbelt.rs" "assert_file_contents" 212 false
      [];
    hsig "exec/tests/suite/seatbelt.rs" "run_shell_command" 216 true
      [];
    hsig "exec/tests/suite/seatbelt.rs" "run_after_policy_applied" 236 true
      [];

    (* exec/tests/suite/server_error_exit.rs *)
    hsig "exec/tests/suite/server_error_exit.rs" "command" 33 false
      [];
    hsig "exec/tests/suite/server_error_exit.rs" "check_sigterm_cleanup" 102 true
      [(Cfg_attribute_hash, "target_os", "next:expr:cli", 0);
      (Cfg_attribute_hash, "not(target_os)", "next:expr:cli", 0)];

    (* exec/tests/suite/worktree.rs *)
    hsig "exec/tests/suite/worktree.rs" "git" 24 false
      [];
    hsig "exec/tests/suite/worktree.rs" "started_thread" 43 false
      [];
  ]

let live_helper_sigil_case_count =
  List.length live_helper_sigil_cases

let key file name line =
  file ^ "\t" ^ name ^ "\t" ^ string_of_int line

let row_keys =
  List.sort String.compare
    (List.map
       (fun c -> key c.hsig_file c.hsig_name c.hsig_line)
       live_helper_sigil_cases)

let all_entries =
  List.concat_map (fun c -> c.hsig_entries)
    live_helper_sigil_cases

let kind_count kind =
  List.length
    (List.filter (fun (k, _, _, _) -> k = kind)
       all_entries)

let kind_cases kind =
  List.length
    (List.filter
       (fun c ->
         List.exists (fun (k, _, _, _) -> k = kind)
           c.hsig_entries)
       live_helper_sigil_cases)

let subject_count subject =
  List.length
    (List.filter
       (fun (_, s, _, _) -> s = subject)
       all_entries)

let detail_count detail =
  List.length
    (List.filter
       (fun (_, _, d, _) -> d = detail)
       all_entries)

let contains hay needle =
  let n = String.length needle in
  let rec go i =
    i + n <= String.length hay
    && (String.sub hay i n = needle || go (i + 1))
  in
  go 0

let subject_contains_count needle =
  List.length
    (List.filter
       (fun (_, s, _, _) -> contains s needle)
       all_entries)

let distinct strings =
  List.length (List.sort_uniq String.compare strings)

let domain_entries domain =
  List.fold_left
    (fun acc c ->
      acc
      + if domain_of_file c.hsig_file = domain then
          List.length c.hsig_entries
        else 0)
    0 live_helper_sigil_cases

let domain_kind_count domain kind =
  List.fold_left
    (fun acc c ->
      acc
      + if domain_of_file c.hsig_file = domain then
          List.length
            (List.filter
               (fun (k, _, _, _) -> k = kind)
               c.hsig_entries)
        else 0)
    0 live_helper_sigil_cases

let domain_rows domain =
  List.length
    (List.filter
       (fun c -> domain_of_file c.hsig_file = domain)
       live_helper_sigil_cases)

let domain_cases_with_entries domain =
  List.length
    (List.filter
       (fun c ->
         domain_of_file c.hsig_file = domain
         && c.hsig_entries <> [])
       live_helper_sigil_cases)

let cases_with_kind_count n =
  List.length
    (List.filter
       (fun c ->
         List.length
           (List.sort_uniq compare
              (List.map (fun (k, _, _, _) -> k)
                 c.hsig_entries))
         = n)
       live_helper_sigil_cases)

let entries_of_async async_ =
  List.fold_left
    (fun acc c ->
      acc
      + if c.hsig_async = async_ then
          List.length c.hsig_entries
        else 0)
    0 live_helper_sigil_cases

let max_entries =
  List.fold_left
    (fun acc c -> max acc (List.length c.hsig_entries))
    0 live_helper_sigil_cases

let depth_count n =
  List.length
    (List.filter (fun (_, _, _, d) -> d = n)
       all_entries)

let live_helper_sigil_goldens_check () =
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
  let round63_keys =
    List.sort String.compare
      (List.map
         (fun c ->
           let open
             Codex_cli_live_test_helper_angle_surface
           in
           key c.hang_file c.hang_name c.hang_line)
         Codex_cli_live_test_helper_angle_surface
         .live_helper_angle_cases)
  in
  [
    ( "141 helper rows, set equals round-20 Helper_fn \
       registry and round-63 rows",
      live_helper_sigil_case_count = 141
      && row_keys = registry_keys
      && row_keys = round63_keys );
    ( "row order and async flags agree with round 63, \
       55 async",
      List.length
        (List.filter (fun c -> c.hsig_async)
           live_helper_sigil_cases)
      = 55
      && List.for_all2
           (fun c d ->
             let open
               Codex_cli_live_test_helper_angle_surface
             in
             c.hsig_file = d.hang_file
             && c.hsig_name = d.hang_name
             && c.hsig_line = d.hang_line
             && c.hsig_async = d.hang_async)
           live_helper_sigil_cases
           Codex_cli_live_test_helper_angle_surface
           .live_helper_angle_cases );
    ( "33 entries in 10 helpers, 131 spelling none",
      List.length all_entries = 33
      && List.length
           (List.filter
              (fun c -> c.hsig_entries <> [])
              live_helper_sigil_cases)
         = 10 );
    ( "async 22 against sync 11 entries, 6 async and \
       4 sync helpers carrying",
      entries_of_async true = 22
      && entries_of_async false = 11
      && List.length
           (List.filter
              (fun c -> c.hsig_async && c.hsig_entries <> [])
              live_helper_sigil_cases)
         = 6
      && List.length
           (List.filter
              (fun c ->
                (not c.hsig_async) && c.hsig_entries <> [])
              live_helper_sigil_cases)
         = 4 );
    ( "22 integration, 4 exec, 2 support, 5 doctor \
       entries",
      domain_entries Integration_helper = 22
      && domain_entries Exec_helper = 4
      && domain_entries Support_helper = 2
      && domain_entries Doctor_helper = 5 );
    ( "95/32/5/9 rows, 6/2/1/1 carrying entries by \
       domain",
      domain_rows Integration_helper = 95
      && domain_rows Exec_helper = 32
      && domain_rows Doctor_helper = 5
      && domain_rows Support_helper = 9
      && domain_cases_with_entries Integration_helper
         = 6
      && domain_cases_with_entries Exec_helper = 2
      && domain_cases_with_entries Doctor_helper = 1
      && domain_cases_with_entries Support_helper = 1 );
    ( "39 files define helpers, 9 carry entries",
      distinct
        (List.map (fun c -> c.hsig_file)
           live_helper_sigil_cases)
      = 39
      && distinct
           (List.map (fun c -> c.hsig_file)
              (List.filter
                 (fun c -> c.hsig_entries <> [])
                 live_helper_sigil_cases))
         = 9 );
    ( "max 10 entries in daemon_startup, top two hold \
       16, doctor new 5",
      max_entries = 10
      && List.fold_left
           (fun acc c ->
             acc
             + if
                 c.hsig_name = "daemon_startup"
                 || c.hsig_name
                    = "worktree_start_and_fork"
               then List.length c.hsig_entries
               else 0)
           0 live_helper_sigil_cases
         = 16
      && List.for_all
           (fun c ->
             c.hsig_file
             <> "cli/tests/doctor_path_safety.rs"
             || c.hsig_name <> "new"
             || List.length c.hsig_entries = 5)
           live_helper_sigil_cases );
    ( "Cfg_attribute_hash 32 in 9, Snapshot_at 1 in 1",
      kind_count Cfg_attribute_hash = 32
      && kind_cases Cfg_attribute_hash = 9
      && kind_count Snapshot_at = 1
      && kind_cases Snapshot_at = 1 );
    ( "predicates unix 8, target_os 7, all 4, windows \
       4, not-unix 4",
      subject_count "unix" = 8
      && subject_count "target_os" = 7
      && subject_count "all(target_os,target_arch)" = 4
      && subject_count "windows" = 4
      && subject_count "not(unix)" = 4 );
    ( "not-all 2, not-target_os 2, not-windows 1; \
       round-43 not 9 and all 6 reconcile",
      subject_count "not(all(target_os,target_arch))"
      = 2
      && subject_count "not(target_os)" = 2
      && subject_count "not(windows)" = 1
      && subject_contains_count "not(" = 9
      && subject_contains_count "all(" = 6 );
    ( "no any, debug_assertions or cfg_attr predicate \
       in-body",
      subject_contains_count "any(" = 0
      && subject_contains_count "debug_assertions" = 0
      && subject_contains_count "cfg_attr" = 0 );
    ( "gated next let 11, if 7, expr:std 4, block 3",
      detail_count "next:let" = 11
      && detail_count "next:if" = 7
      && detail_count "next:expr:std" = 4
      && detail_count "next:block" = 3 );
    ( "gated ensure 2, expr:fs 2, expr:cli 2, \
       match-arm and raw-string 1 each",
      detail_count "next:macro:ensure" = 2
      && detail_count "next:expr:fs" = 2
      && detail_count "next:expr:cli" = 2
      && detail_count "next:match-arm" = 1
      && detail_count "next:raw-string" = 1 );
    ( "9 distinct subjects, unix 8 the mode; 9 \
       distinct details, next:let 11",
      distinct (List.map (fun (_, s, _, _) -> s)
                  all_entries)
      = 9
      && distinct (List.map (fun (_, _, d, _) -> d)
                     all_entries)
         = 9 );
    ( "one kind in 10 helpers, none in 131, no helper \
       carries both",
      cases_with_kind_count 1 = 10
      && cases_with_kind_count 0 = 131
      && cases_with_kind_count 2 = 0 );
    ( "doctor and support cfg-only; snapshot at \
       integration-only",
      domain_kind_count Doctor_helper
        Cfg_attribute_hash
      = 5
      && domain_kind_count Support_helper
           Cfg_attribute_hash
         = 2
      && domain_kind_count Exec_helper
           Cfg_attribute_hash
         = 4
      && domain_kind_count Integration_helper
           Cfg_attribute_hash
         = 21
      && domain_kind_count Integration_helper
           Snapshot_at
         = 1
      && domain_kind_count Doctor_helper Snapshot_at
         = 0 );
    ( "snapshot at is assert_snapshot raw-string at \
       depth 1",
      List.exists
        (fun (k, s, d, dep) ->
          k = Snapshot_at && s = "assert_snapshot"
          && d = "next:raw-string" && dep = 1)
        all_entries );
    ( "positive cfg predicates 23 against negated 9",
      kind_count Cfg_attribute_hash
      - subject_contains_count "not("
      = 23 );
    ( "brace depth 0/1/2/8 as 23/8/1/1, 3 to 7 none",
      depth_count 0 = 23
      && depth_count 1 = 8
      && depth_count 2 = 1
      && depth_count 3 = 0
      && depth_count 4 = 0
      && depth_count 5 = 0
      && depth_count 6 = 0
      && depth_count 7 = 0
      && depth_count 8 = 1 );
  ]
