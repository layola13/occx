(* Cli completeness deepening round 55: live-test
   helper-body comment surface (2026-12-25;
   upstream 52baeae).

   Remaining untranscribed cli surface was 0; rounds
   20/22/24/26-54 transcribed the helper definitions,
   imports, attributes and helper-body async/time,
   filesystem, JSON, network, environment/
   configuration, process-launch, assertion/failure,
   text, collection/iterator, conversion/ownership,
   control-flow, macro-invocation, scalar-literal,
   binding, value-operator, projection, method-call,
   free/path-call, constructor/variant, borrow/
   reference, closure, aggregate, explicit-type,
   postfix-operator, named-entry, pattern, brace-block,
   bracket-group and string-escape surfaces, but every
   extractor so far treated comments as mask: no round
   registered the comments the 141 helper fns
   themselves spell -- the own-line prose that records
   why a daemon/worktree scenario is shaped the way it
   is (Rosetta translation caches, PTY redraw races,
   trust inheritance), the single TODO(anp) in the
   sandbox helper, and the /*name*/ argument labels
   that name the literal a call passes (secs, n, arg0).
   This module transcribes that surface 1:1 per
   helper, in body order, over all 67 live-test .rs
   files (string/comment/raw-string aware, nested fn
   bodies excluded from their parent and counted in
   their own row, closure bodies included, attribute
   spans excluded; the fn census reconciles exactly
   565 = 424 cases + 141 helpers, the (file, name,
   line) row set and order equal the round-20
   Helper_fn set and the round-54 rows exactly with
   async agreement): 125 entries in 23 helpers, the
   other 118 spelling no comment in-body.  Async-led:
   12 of 55 async helpers carry 98 entries against
   11 of 86 sync carrying 27.  Domains integration
   95 entries in 13 helpers, exec 20/7, doctor 7/2,
   support 3/1; 39 files define helpers, 15 carry
   entries; max 39 in daemon_startup, then
   worktree_start_and_fork 33 -- the two scenario
   builders hold 72 of the 125.  The subject is the
   opening word as written (the label name for a
   block comment, TODO(anp) for the todo), the detail
   is the placement and shape (own-line/w<words>/
   run-<position>/<terminal> plus /digit, /paren and
   /multi flags for a line comment; inline-arg or
   leading-arg for a block label), the int is the
   brace depth of the comment inside the helper body
   (0 at statement level).  Heads, forms and counts
   only, no comment prose copied.

   - Prose_line_comment 87 in 15 helpers, every one
     own-line (zero trailing line comments in any
     helper body): 8-15 words bar three short ones
     (w2 Clean up, w3 colon-terminated, w6), w10 the
     mode at 20, then w11 16 and w13 15; 73 of the
     88 line comments end in a period, 12 are open
     (wrapped sentences whose continuation is the
     next comment line), 1 colon, 1 comma, 1 paren;
     12 carry a second sentence (/multi), 5 a
     parenthetical, 4 a digit.  Runs of adjacent
     own-line comments: 69 runs -- 53 singletons,
     13 pairs, 3 triples (packaged_daemon_launch,
     daemon_startup, check_sigterm_cleanup) -- so
     run-single 53, run-start and run-end 16 each,
     run-middle 3.  Opening words: A 10, The 9,
     Keep 5, An 2, Hard/Only/Source/Translate 2
     each, the rest singletons, 62 distinct over the
     88 line comments counting the todo.
   - Todo_line_comment 1 in 1 helper: the
     TODO(anp) PathUri note in exec sandbox
     spawn_command_under_sandbox, own-line w10
     run-single period/paren, the only todo/fixme marker
     in any helper body.
   - Argument_label_block_comment 37 in 10 helpers,
     every one a bare /*identifier*/ naming the
     argument that follows it: secs 13, n 6, arg0 4,
     millis 2 and 12 singletons (status, rows, cols,
     scrollback_len, limit, mode, priority,
     last_message_path, started_at_ms,
     completed_at_ms, codex_self_exe,
     use_legacy_landlock), 16 distinct labels;
     inline-arg 28 (label mid-line after the callee
     or a previous argument) against leading-arg 9
     (label opening its line before the argument);
     no block comment in a helper body is prose,
     doc or multi-word.  78 distinct subjects
     overall, secs 13 the mode; 42 distinct details,
     inline-arg 28 the mode, then own-line w10 and
     w11 run-single period 11 each.  Brace depth 0
     holds 47 entries, 1 holds 34, 2 holds 20, 3
     holds 5, 4 holds 10, 5 the 9 deepest.  Kinds
     per helper: 20 carry one kind, 3 two
     (daemon_startup and worktree_start_and_fork
     prose+label, spawn_command_under_sandbox
     label+todo), none all three, 118 none.
     Support helpers spell prose only; the todo is
     exec-side, doctor carries one label (secs).

   Outside the taxonomy, counted here: the 67
   live-test files spell 527 comments in all (329
   line, 198 block, 57 of them doc comments), of
   which these 125 sit in helper bodies (88 line,
   37 block, zero doc) and the other 402 in the
   424 cases and at top level; no comment sits in a
   nested fn inside a helper or in an attribute
   span, so the body-span count and the taxonomy
   count agree at 125.  Recheck of rounds 52-54
   against this extractor (registered, earlier
   rounds not rewritten): the row set, order and
   async flags reproduce round 54 exactly, and the
   masked bodies that yielded round 52's 486 braces,
   round 53's 276 bracket groups and round 54's 324
   escapes are the same bodies whose 125 comments
   those rounds masked away.  The漏登记 is the
   comment layer itself: 125 comments no round
   registered as a surface, in particular the 37
   argument labels and the sole TODO(anp).  No
   production deviation found this round (test-only
   surface, no production cli code touched).
   Goldens cross-check the row set against the
   round-20 Helper_fn registry and the round-54
   rows (exact set and order equality on
   file/name/line, async agreement), pin every
   kind, subject and shape, per-domain splits and
   depths.  Nothing here runs a test; live replay
   of the 424 stays with the differential loop.

   Reuse: ococ has no codex live-test surface;
   nothing carried verbatim per lion criterion, no
   link to ocaml_opencode_lib.  New-write share:
   100% (helper comment data is upstream semantics
   copied 1:1; opening words, shapes and counts
   only, no comment prose). *)


type helper_comment_kind =
  | Prose_line_comment
  | Todo_line_comment
  | Argument_label_block_comment

type helper_comment_domain =
  | Doctor_helper
  | Integration_helper
  | Exec_helper
  | Support_helper

type live_helper_comment_case = {
  hcmt_file : string;
  hcmt_name : string;
  hcmt_line : int;
  hcmt_async : bool;
  hcmt_entries :
    (helper_comment_kind * string * string * int) list;
      (* kind, opening word or label, placement/shape
         detail, brace depth, in body order *)
}

let hcmt file name line async_ entries =
  {
    hcmt_file = file;
    hcmt_name = name;
    hcmt_line = line;
    hcmt_async = async_;
    hcmt_entries = entries;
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

let live_helper_comment_cases =
  [


    (* cli/tests/app_server.rs *)
    hcmt "cli/tests/app_server.rs" "codex_command" 14 false [];

    (* cli/tests/app_server_daemon/package.rs *)
    hcmt "cli/tests/app_server_daemon/package.rs" "packaged_daemon_launch" 21 false
      [(Prose_line_comment, "Both", "own-line/w14/run-start/period", 0);
       (Prose_line_comment, "Reuse", "own-line/w11/run-middle/open/paren/multi", 0);
       (Prose_line_comment, "still", "own-line/w13/run-end/period", 0)];

    (* cli/tests/app_server_daemon/support.rs *)
    hcmt "cli/tests/app_server_daemon/support.rs" "new" 24 false
      [(Prose_line_comment, "Preserve", "own-line/w11/run-single/period", 0);
       (Prose_line_comment, "Translate", "own-line/w10/run-single/period", 1);
       (Prose_line_comment, "Model", "own-line/w11/run-single/period", 0)];
    hcmt "cli/tests/app_server_daemon/support.rs" "command" 75 false [];
    hcmt "cli/tests/app_server_daemon/support.rs" "lifecycle" 81 false [];
    hcmt "cli/tests/app_server_daemon/support.rs" "pid" 94 false [];
    hcmt "cli/tests/app_server_daemon/support.rs" "drop" 104 false [];
    hcmt "cli/tests/app_server_daemon/support.rs" "signal" 116 false [];
    hcmt "cli/tests/app_server_daemon/support.rs" "wait_for_exit" 126 false [];

    (* cli/tests/app_server_daemon_windows.rs *)
    hcmt "cli/tests/app_server_daemon_windows.rs" "drop" 56 false [];

    (* cli/tests/cloud_config.rs *)
    hcmt "cli/tests/cloud_config.rs" "for_backend" 59 true [];
    hcmt "cli/tests/cloud_config.rs" "new" 105 true [];
    hcmt "cli/tests/cloud_config.rs" "command" 142 false [];
    hcmt "cli/tests/cloud_config.rs" "output" 160 true [];
    hcmt "cli/tests/cloud_config.rs" "assert_user_config_unchanged" 173 false [];
    hcmt "cli/tests/cloud_config.rs" "mock_startup_bundle" 475 true [];
    hcmt "cli/tests/cloud_config.rs" "successful_json" 535 true [];
    hcmt "cli/tests/cloud_config.rs" "check_registration" 764 true
      [(Argument_label_block_comment, "status", "inline-arg", 1)];

    (* cli/tests/common/remote_exec.rs *)
    hcmt "cli/tests/common/remote_exec.rs" "start" 38 true [];
    hcmt "cli/tests/common/remote_exec.rs" "caller_command" 109 false [];

    (* cli/tests/daemon_startup.rs *)
    hcmt "cli/tests/daemon_startup.rs" "check_terminal_resume_procfs" 16 false
      [(Prose_line_comment, "Check", "own-line/w13/run-start/period", 0);
       (Prose_line_comment, "A", "own-line/w9/run-end/period", 0)];
    hcmt "cli/tests/daemon_startup.rs" "daemon_startup" 241 true
      [(Prose_line_comment, "The", "own-line/w10/run-single/period", 0);
       (Prose_line_comment, "Keep", "own-line/w9/run-single/period", 0);
       (Prose_line_comment, "Let", "own-line/w12/run-single/period", 1);
       (Prose_line_comment, "Bazel", "own-line/w12/run-single/period", 1);
       (Prose_line_comment, "Keep", "own-line/w12/run-single/period", 0);
       (Prose_line_comment, "A", "own-line/w12/run-single/period", 1);
       (Prose_line_comment, "A", "own-line/w11/run-single/period", 1);
       (Prose_line_comment, "Hard", "own-line/w11/run-single/period", 1);
       (Prose_line_comment, "This", "own-line/w11/run-single/period", 3);
       (Prose_line_comment, "A", "own-line/w10/run-start/open", 2);
       (Prose_line_comment, "mock", "own-line/w8/run-end/period", 2);
       (Prose_line_comment, "Offline", "own-line/w10/run-start/open/multi", 2);
       (Prose_line_comment, "popup", "own-line/w11/run-end/period", 2);
       (Prose_line_comment, "Close", "own-line/w12/run-single/period", 2);
       (Prose_line_comment, "Only", "own-line/w13/run-single/period", 2);
       (Argument_label_block_comment, "arg0", "leading-arg", 1);
       (Argument_label_block_comment, "rows", "leading-arg", 1);
       (Argument_label_block_comment, "cols", "inline-arg", 1);
       (Argument_label_block_comment, "scrollback_len", "inline-arg", 1);
       (Prose_line_comment, "A", "own-line/w13/run-single/period", 1);
       (Prose_line_comment, "The", "own-line/w10/run-start/open/multi", 4);
       (Prose_line_comment, "main", "own-line/w12/run-end/period/digit/paren", 4);
       (Argument_label_block_comment, "millis", "inline-arg", 4);
       (Prose_line_comment, "The", "own-line/w10/run-single/period", 4);
       (Prose_line_comment, "PTY", "own-line/w13/run-start/open", 3);
       (Prose_line_comment, "before", "own-line/w9/run-end/period/multi", 3);
       (Prose_line_comment, "The", "own-line/w10/run-start/open/multi", 4);
       (Prose_line_comment, "an", "own-line/w13/run-end/period", 4);
       (Prose_line_comment, "A", "own-line/w11/run-start/period", 5);
       (Prose_line_comment, "Wait", "own-line/w10/run-middle/open", 5);
       (Prose_line_comment, "composer's", "own-line/w10/run-end/period", 5);
       (Prose_line_comment, "The", "own-line/w11/run-start/open/multi", 5);
       (Prose_line_comment, "the", "own-line/w11/run-end/period", 5);
       (Prose_line_comment, "A", "own-line/w11/run-single/period", 5);
       (Prose_line_comment, "Renaming", "own-line/w13/run-single/period/multi", 5);
       (Argument_label_block_comment, "secs", "inline-arg", 2);
       (Prose_line_comment, "Elevated", "own-line/w10/run-single/period", 0);
       (Prose_line_comment, "Stop", "own-line/w10/run-single/period", 0);
       (Prose_line_comment, "A", "own-line/w10/run-single/period", 1)];

    (* cli/tests/debug_clear_memories.rs *)
    hcmt "cli/tests/debug_clear_memories.rs" "codex_command" 9 false [];

    (* cli/tests/debug_models.rs *)
    hcmt "cli/tests/debug_models.rs" "codex_command" 6 false [];

    (* cli/tests/doctor_enterprise_network.rs *)
    hcmt "cli/tests/doctor_enterprise_network.rs" "local_provider" 24 true [];
    hcmt "cli/tests/doctor_enterprise_network.rs" "local_command" 46 false [];
    hcmt "cli/tests/doctor_enterprise_network.rs" "doctor_report" 454 false [];

    (* cli/tests/doctor_path_safety.rs *)
    hcmt "cli/tests/doctor_path_safety.rs" "new" 36 false
      [(Prose_line_comment, "Cargo-built", "own-line/w8/run-start/open/multi", 0);
       (Prose_line_comment, "target/", "own-line/w9/run-end/period", 0);
       (Prose_line_comment, "Hard-link", "own-line/w9/run-single/period", 0);
       (Prose_line_comment, "Translate", "own-line/w8/run-single/period", 1);
       (Prose_line_comment, "Windows", "own-line/w9/run-start/period", 0);
       (Prose_line_comment, "An", "own-line/w12/run-end/period", 0)];
    hcmt "cli/tests/doctor_path_safety.rs" "command" 118 false
      [(Argument_label_block_comment, "secs", "inline-arg", 0)];

    (* cli/tests/exec_server.rs *)
    hcmt "cli/tests/exec_server.rs" "codex_command" 64 false [];
    hcmt "cli/tests/exec_server.rs" "assert_pat_registry_reload" 219 true
      [(Prose_line_comment, "Cloud-config", "own-line/w8/run-start/period", 0);
       (Prose_line_comment, "Later", "own-line/w10/run-end/period", 0);
       (Prose_line_comment, "Exceed", "own-line/w8/run-start/open/digit", 1);
       (Prose_line_comment, "resolution", "own-line/w9/run-end/period/digit", 1);
       (Prose_line_comment, "A", "own-line/w10/run-start/open", 0);
       (Prose_line_comment, "stops", "own-line/w13/run-end/period/multi", 0)];
    hcmt "cli/tests/exec_server.rs" "accept_parent_lifetime_websocket" 1041 true [];
    hcmt "cli/tests/exec_server.rs" "registered_parent_lifetime_executor_public_key" 1054 true [];
    hcmt "cli/tests/exec_server.rs" "proxy_parent_lifetime_relay" 1069 true [];
    hcmt "cli/tests/exec_server.rs" "send_json_line" 1241 true [];
    hcmt "cli/tests/exec_server.rs" "wait_for_response" 1300 true [];
    hcmt "cli/tests/exec_server.rs" "assert_metric_point" 1320 false [];

    (* cli/tests/features.rs *)
    hcmt "cli/tests/features.rs" "codex_command" 22 false [];

    (* cli/tests/login.rs *)
    hcmt "cli/tests/login.rs" "codex_command" 33 false [];
    hcmt "cli/tests/login.rs" "workload_identity_command" 39 false [];
    hcmt "cli/tests/login.rs" "write_file_auth_config" 51 false [];
    hcmt "cli/tests/login.rs" "read_auth_json" 59 false [];

    (* cli/tests/marketplace_add.rs *)
    hcmt "cli/tests/marketplace_add.rs" "codex_command" 11 false [];
    hcmt "cli/tests/marketplace_add.rs" "write_marketplace_source" 17 false [];

    (* cli/tests/marketplace_remove.rs *)
    hcmt "cli/tests/marketplace_remove.rs" "codex_command" 12 false [];
    hcmt "cli/tests/marketplace_remove.rs" "configured_marketplace_update" 18 false [];
    hcmt "cli/tests/marketplace_remove.rs" "write_installed_marketplace" 27 false [];

    (* cli/tests/marketplace_upgrade.rs *)
    hcmt "cli/tests/marketplace_upgrade.rs" "codex_command" 10 false [];

    (* cli/tests/mcp_add_remove.rs *)
    hcmt "cli/tests/mcp_add_remove.rs" "codex_command" 17 false [];

    (* cli/tests/mcp_list.rs *)
    hcmt "cli/tests/mcp_list.rs" "codex_command" 32 false [];
    hcmt "cli/tests/mcp_list.rs" "configure_http_oauth_server" 38 true [];

    (* cli/tests/mcp_login.rs *)
    hcmt "cli/tests/mcp_login.rs" "new" 41 true [];
    hcmt "cli/tests/mcp_login.rs" "with_scopes" 45 true [];
    hcmt "cli/tests/mcp_login.rs" "mount_oauth" 75 true [];
    hcmt "cli/tests/mcp_login.rs" "mount_resource_metadata" 112 true [];
    hcmt "cli/tests/mcp_login.rs" "start" 136 true
      [(Argument_label_block_comment, "limit", "inline-arg", 3)];
    hcmt "cli/tests/mcp_login.rs" "read_authorization_url" 173 true [];
    hcmt "cli/tests/mcp_login.rs" "callback" 201 false [];
    hcmt "cli/tests/mcp_login.rs" "finish" 212 true [];
    hcmt "cli/tests/mcp_login.rs" "assert_no_browser_exchanges_pasted_callback_and_saves_credentials" 332 true [];

    (* cli/tests/plugin_cli.rs *)
    hcmt "cli/tests/plugin_cli.rs" "marketplace_list_row" 38 false [];
    hcmt "cli/tests/plugin_cli.rs" "codex_command" 46 false [];
    hcmt "cli/tests/plugin_cli.rs" "codex_command_in" 53 false [];
    hcmt "cli/tests/plugin_cli.rs" "configured_local_marketplace" 59 false [];
    hcmt "cli/tests/plugin_cli.rs" "write_plugins_enabled_config" 68 false [];
    hcmt "cli/tests/plugin_cli.rs" "write_marketplace_source_with_manifest" 78 false [];
    hcmt "cli/tests/plugin_cli.rs" "write_marketplace_source" 99 false [];
    hcmt "cli/tests/plugin_cli.rs" "write_marketplace_source_with_explicit_empty_products" 117 false [];
    hcmt "cli/tests/plugin_cli.rs" "setup_local_marketplace" 138 false [];
    hcmt "cli/tests/plugin_cli.rs" "setup_unconfigured_local_marketplace" 152 false [];
    hcmt "cli/tests/plugin_cli.rs" "setup_local_marketplace_with_explicit_empty_products" 160 false [];
    hcmt "cli/tests/plugin_cli.rs" "setup_configured_marketplace_without_manifest" 174 false [];
    hcmt "cli/tests/plugin_cli.rs" "setup_configured_marketplace_with_malformed_manifest" 187 false [];
    hcmt "cli/tests/plugin_cli.rs" "setup_local_marketplace_with_implicit_system_roots" 209 false [];
    hcmt "cli/tests/plugin_cli.rs" "setup_custom_marketplace_under_implicit_system_root" 244 false [];
    hcmt "cli/tests/plugin_cli.rs" "remove_installed_plugin_config" 264 false [];
    hcmt "cli/tests/plugin_cli.rs" "setup_configured_local_marketplace_with_missing_source" 288 false [];
    hcmt "cli/tests/plugin_cli.rs" "setup_configured_local_marketplace_with_invalid_name" 302 false [];
    hcmt "cli/tests/plugin_cli.rs" "assert_configured_marketplace_snapshot_failure" 317 false [];
    hcmt "cli/tests/plugin_cli.rs" "assert_marketplace_failure" 332 false [];
    hcmt "cli/tests/plugin_cli.rs" "assert_plugin_list_succeeds_when_stdout_closes_early" 654 true
      [(Prose_line_comment, "The", "own-line/w15/run-single/period", 0)];
    hcmt "cli/tests/plugin_cli.rs" "sample_remote_plugin_bundle" 1194 false
      [(Argument_label_block_comment, "mode", "inline-arg", 1)];
    hcmt "cli/tests/plugin_cli.rs" "new" 1222 true [];
    hcmt "cli/tests/plugin_cli.rs" "write_local_curated_marketplace" 1262 false [];
    hcmt "cli/tests/plugin_cli.rs" "run" 1295 true [];
    hcmt "cli/tests/plugin_cli.rs" "success" 1309 true [];
    hcmt "cli/tests/plugin_cli.rs" "expected_remote_installation" 1320 false [];

    (* cli/tests/queue.rs *)
    hcmt "cli/tests/queue.rs" "socket_test_home" 31 false
      [(Prose_line_comment, "macOS", "own-line/w10/run-single/period", 0)];
    hcmt "cli/tests/queue.rs" "respond_to_queue_request" 40 true [];
    hcmt "cli/tests/queue.rs" "run_remote_queue_command" 225 true [];
    hcmt "cli/tests/queue.rs" "wait_for_socket" 273 true [];
    hcmt "cli/tests/queue.rs" "assert_queue_rejects_daemon_bypass" 991 true
      [(Prose_line_comment, "Stay", "own-line/w10/run-single/period", 0);
       (Prose_line_comment, "Inherited", "own-line/w10/run-single/period", 0)];

    (* cli/tests/rollout_trace.rs *)
    hcmt "cli/tests/rollout_trace.rs" "reduce_with_recording_binary" 333 true [];

    (* cli/tests/sandbox_cloud_config.rs *)
    hcmt "cli/tests/sandbox_cloud_config.rs" "run_cloud_sandbox" 253 true [];
    hcmt "cli/tests/sandbox_cloud_config.rs" "run_cloud_sandbox_command" 271 true [];

    (* cli/tests/sandbox_network_proxy.rs *)
    hcmt "cli/tests/sandbox_network_proxy.rs" "sandbox_unavailable" 18 false [];

    (* cli/tests/sandbox_tty.rs *)
    hcmt "cli/tests/sandbox_tty.rs" "run_probe" 93 true
      [(Argument_label_block_comment, "arg0", "leading-arg", 0)];

    (* cli/tests/shared_sandbox_launcher.rs *)
    hcmt "cli/tests/shared_sandbox_launcher.rs" "sandbox_available" 29 false [];
    hcmt "cli/tests/shared_sandbox_launcher.rs" "sandbox_available" 46 false [];
    hcmt "cli/tests/shared_sandbox_launcher.rs" "spawn_launcher" 95 false [];
    hcmt "cli/tests/shared_sandbox_launcher.rs" "start_launcher" 111 true [];
    hcmt "cli/tests/shared_sandbox_launcher.rs" "next_event" 120 true [];
    hcmt "cli/tests/shared_sandbox_launcher.rs" "stop_launcher" 160 true [];

    (* cli/tests/update.rs *)
    hcmt "cli/tests/update.rs" "codex_command" 6 false [];

    (* cli/tests/worktree.rs *)
    hcmt "cli/tests/worktree.rs" "git" 20 false [];
    hcmt "cli/tests/worktree.rs" "feed" 44 false [];
    hcmt "cli/tests/worktree.rs" "rejected_start" 77 true
      [(Argument_label_block_comment, "arg0", "leading-arg", 0);
       (Argument_label_block_comment, "secs", "inline-arg", 0);
       (Argument_label_block_comment, "n", "inline-arg", 1);
       (Argument_label_block_comment, "n", "inline-arg", 1)];
    hcmt "cli/tests/worktree.rs" "worktree_start_and_fork" 151 true
      [(Prose_line_comment, "Leave", "own-line/w14/run-single/period", 0);
       (Prose_line_comment, "Forking", "own-line/w14/run-single/period", 0);
       (Prose_line_comment, "Keep", "own-line/w9/run-single/period", 0);
       (Prose_line_comment, "Keep", "own-line/w13/run-single/period", 0);
       (Prose_line_comment, "Hard", "own-line/w11/run-single/period", 1);
       (Prose_line_comment, "Every", "own-line/w11/run-single/period", 0);
       (Prose_line_comment, "The", "own-line/w9/run-single/period", 0);
       (Prose_line_comment, "An", "own-line/w9/run-single/period", 2);
       (Prose_line_comment, "Source", "own-line/w13/run-single/period/multi", 3);
       (Argument_label_block_comment, "arg0", "leading-arg", 1);
       (Argument_label_block_comment, "secs", "inline-arg", 1);
       (Prose_line_comment, "Background", "own-line/w11/run-single/period", 5);
       (Argument_label_block_comment, "secs", "inline-arg", 2);
       (Argument_label_block_comment, "secs", "inline-arg", 2);
       (Argument_label_block_comment, "millis", "inline-arg", 5);
       (Argument_label_block_comment, "secs", "inline-arg", 2);
       (Prose_line_comment, "Dismiss", "own-line/w10/run-single/period", 2);
       (Argument_label_block_comment, "secs", "inline-arg", 4);
       (Argument_label_block_comment, "secs", "inline-arg", 4);
       (Argument_label_block_comment, "secs", "inline-arg", 4);
       (Prose_line_comment, "Bypass", "own-line/w11/run-single/period", 2);
       (Argument_label_block_comment, "n", "inline-arg", 2);
       (Argument_label_block_comment, "secs", "inline-arg", 4);
       (Argument_label_block_comment, "secs", "inline-arg", 1);
       (Prose_line_comment, "Include", "own-line/w11/run-single/period", 1);
       (Argument_label_block_comment, "secs", "inline-arg", 1);
       (Argument_label_block_comment, "n", "inline-arg", 2);
       (Argument_label_block_comment, "n", "inline-arg", 2);
       (Argument_label_block_comment, "n", "inline-arg", 2);
       (Prose_line_comment, "A", "own-line/w13/run-single/period", 2);
       (Prose_line_comment, "B", "own-line/w14/run-single/period", 2);
       (Argument_label_block_comment, "priority", "inline-arg", 2);
       (Prose_line_comment, "Source", "own-line/w13/run-single/period", 0)];
    hcmt "cli/tests/worktree.rs" "drop" 279 false [];

    (* exec/tests/event_processor_with_json_output.rs *)
    hcmt "exec/tests/event_processor_with_json_output.rs" "final_answer_events" 1596 false [];
    hcmt "exec/tests/event_processor_with_json_output.rs" "check_streamed_final_message" 1831 false
      [(Argument_label_block_comment, "last_message_path", "inline-arg", 0);
       (Argument_label_block_comment, "started_at_ms", "leading-arg", 0);
       (Argument_label_block_comment, "completed_at_ms", "leading-arg", 0)];

    (* exec/tests/suite/approval_policy.rs *)
    hcmt "exec/tests/suite/approval_policy.rs" "run_exec_with_config" 7 true [];
    hcmt "exec/tests/suite/approval_policy.rs" "run_exec_with_auto_review_config" 34 true [];

    (* exec/tests/suite/completion_backfill_tests.rs *)
    hcmt "exec/tests/suite/completion_backfill_tests.rs" "body_contains" 17 false [];

    (* exec/tests/suite/daybreak.rs *)
    hcmt "exec/tests/suite/daybreak.rs" "started_thread" 9 false [];
    hcmt "exec/tests/suite/daybreak.rs" "configured_daybreak_exec" 225 true [];

    (* exec/tests/suite/ephemeral.rs *)
    hcmt "exec/tests/suite/ephemeral.rs" "exec_sse_response" 10 false [];
    hcmt "exec/tests/suite/ephemeral.rs" "session_rollout_count" 18 false [];

    (* exec/tests/suite/resume.rs *)
    hcmt "exec/tests/suite/resume.rs" "find_session_file_containing_marker" 20 false
      [(Prose_line_comment, "Skip", "own-line/w10/run-single/period", 1)];
    hcmt "exec/tests/suite/resume.rs" "extract_conversation_id" 68 false [];
    hcmt "exec/tests/suite/resume.rs" "last_user_image_count" 80 false [];
    hcmt "exec/tests/suite/resume.rs" "exec_sse_response" 113 false [];
    hcmt "exec/tests/suite/resume.rs" "mount_exec_responses" 123 true [];

    (* exec/tests/suite/sandbox.rs *)
    hcmt "exec/tests/suite/sandbox.rs" "spawn_command_under_sandbox" 15 true
      [(Argument_label_block_comment, "codex_self_exe", "leading-arg", 0);
       (Argument_label_block_comment, "use_legacy_landlock", "leading-arg", 0);
       (Todo_line_comment, "TODO(anp)", "own-line/w10/run-single/period/paren", 0)];
    hcmt "exec/tests/suite/sandbox.rs" "linux_sandbox_test_env" 101 true [];
    hcmt "exec/tests/suite/sandbox.rs" "can_apply_linux_sandbox_policy" 124 true [];
    hcmt "exec/tests/suite/sandbox.rs" "unix_sock_body" 419 false
      [(Prose_line_comment, "write()", "own-line/w8/run-single/paren/paren", 1);
       (Prose_line_comment, "recvfrom()", "own-line/w12/run-start/comma/paren/multi", 1);
       (Prose_line_comment, "so", "own-line/w8/run-end/period", 1);
       (Prose_line_comment, "Also", "own-line/w12/run-single/period", 1);
       (Prose_line_comment, "Clean", "own-line/w2/run-single/open", 1)];
    hcmt "exec/tests/suite/sandbox.rs" "run_code_under_sandbox" 505 true
      [(Prose_line_comment, "Allow", "own-line/w13/run-single/period", 1);
       (Prose_line_comment, "Your", "own-line/w3/run-single/colon", 1);
       (Prose_line_comment, "Child", "own-line/w6/run-single/period", 1)];

    (* exec/tests/suite/seatbelt.rs *)
    hcmt "exec/tests/suite/seatbelt.rs" "workspace_fixture" 122 false [];
    hcmt "exec/tests/suite/seatbelt.rs" "permission_profile" 133 false [];
    hcmt "exec/tests/suite/seatbelt.rs" "denied_glob_profile" 154 false [];
    hcmt "exec/tests/suite/seatbelt.rs" "run_sandboxed_command" 164 true [];
    hcmt "exec/tests/suite/seatbelt.rs" "run_path_command" 184 true [];
    hcmt "exec/tests/suite/seatbelt.rs" "assert_denied_read" 198 true [];
    hcmt "exec/tests/suite/seatbelt.rs" "assert_file_contents" 212 false [];
    hcmt "exec/tests/suite/seatbelt.rs" "run_shell_command" 216 true [];
    hcmt "exec/tests/suite/seatbelt.rs" "run_after_policy_applied" 236 true [];

    (* exec/tests/suite/server_error_exit.rs *)
    hcmt "exec/tests/suite/server_error_exit.rs" "command" 33 false
      [(Prose_line_comment, "Only", "own-line/w8/run-single/period", 0)];
    hcmt "exec/tests/suite/server_error_exit.rs" "check_sigterm_cleanup" 102 true
      [(Prose_line_comment, "The", "own-line/w13/run-start/period", 0);
       (Prose_line_comment, "Keep", "own-line/w14/run-middle/period/digit", 0);
       (Prose_line_comment, "The", "own-line/w14/run-end/period/multi", 0);
       (Prose_line_comment, "Read", "own-line/w13/run-single/period", 0)];

    (* exec/tests/suite/worktree.rs *)
    hcmt "exec/tests/suite/worktree.rs" "git" 24 false [];
    hcmt "exec/tests/suite/worktree.rs" "started_thread" 43 false [];
  ]

let live_helper_comment_case_count =
  List.length live_helper_comment_cases

let key file name line =
  file ^ "\t" ^ name ^ "\t" ^ string_of_int line

let row_keys =
  List.sort String.compare
    (List.map
       (fun c -> key c.hcmt_file c.hcmt_name c.hcmt_line)
       live_helper_comment_cases)

let all_entries =
  List.concat_map (fun c -> c.hcmt_entries)
    live_helper_comment_cases

let kind_count kind =
  List.length
    (List.filter (fun (k, _, _, _) -> k = kind)
       all_entries)

let kind_cases kind =
  List.length
    (List.filter
       (fun c ->
         List.exists (fun (k, _, _, _) -> k = kind)
           c.hcmt_entries)
       live_helper_comment_cases)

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

let kind_detail_contains_count kind needle =
  List.length
    (List.filter
       (fun (k, _, d, _) -> k = kind && contains d needle)
       all_entries)

let detail_contains_count needle =
  List.length
    (List.filter
       (fun (_, _, d, _) -> contains d needle)
       all_entries)

let distinct strings =
  List.length (List.sort_uniq String.compare strings)

let subject_counts =
  List.map
    (fun s -> (s, subject_count s))
    (List.sort_uniq String.compare
       (List.map (fun (_, s, _, _) -> s) all_entries))

let domain_entries domain =
  List.fold_left
    (fun acc c ->
      acc
      + if domain_of_file c.hcmt_file = domain then
          List.length c.hcmt_entries
        else 0)
    0 live_helper_comment_cases

let domain_kind_count domain kind =
  List.fold_left
    (fun acc c ->
      acc
      + if domain_of_file c.hcmt_file = domain then
          List.length
            (List.filter
               (fun (k, _, _, _) -> k = kind)
               c.hcmt_entries)
        else 0)
    0 live_helper_comment_cases

let domain_rows domain =
  List.length
    (List.filter
       (fun c -> domain_of_file c.hcmt_file = domain)
       live_helper_comment_cases)

let domain_cases_with_entries domain =
  List.length
    (List.filter
       (fun c ->
         domain_of_file c.hcmt_file = domain
         && c.hcmt_entries <> [])
       live_helper_comment_cases)

let cases_with_kind_count n =
  List.length
    (List.filter
       (fun c ->
         List.length
           (List.sort_uniq compare
              (List.map (fun (k, _, _, _) -> k)
                 c.hcmt_entries))
         = n)
       live_helper_comment_cases)

let entries_of_async async_ =
  List.fold_left
    (fun acc c ->
      acc
      + if c.hcmt_async = async_ then
          List.length c.hcmt_entries
        else 0)
    0 live_helper_comment_cases

let max_entries kind_opt =
  List.fold_left
    (fun acc c ->
      max acc
        (List.length
           (List.filter
              (fun (k, _, _, _) ->
                match kind_opt with
                | None -> true
                | Some kind -> k = kind)
              c.hcmt_entries)))
    0 live_helper_comment_cases

let depth_count n =
  List.length
    (List.filter (fun (_, _, _, d) -> d = n)
       all_entries)

let live_helper_comment_goldens_check () =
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
  let round54_keys =
    List.sort String.compare
      (List.map
         (fun c ->
           let open
             Codex_cli_live_test_helper_escape_surface
           in
           key c.hesc_file c.hesc_name c.hesc_line)
         Codex_cli_live_test_helper_escape_surface
         .live_helper_escape_cases)
  in
  [
    ( "141 helper rows, set equals round-20 Helper_fn \
       registry and round-54 rows",
      live_helper_comment_case_count = 141
      && row_keys = registry_keys
      && row_keys = round54_keys );
    ( "row order and async flags agree with round 54, \
       55 async",
      List.length
        (List.filter (fun c -> c.hcmt_async)
           live_helper_comment_cases)
      = 55
      && List.for_all2
           (fun c d ->
             let open
               Codex_cli_live_test_helper_escape_surface
             in
             c.hcmt_file = d.hesc_file
             && c.hcmt_name = d.hesc_name
             && c.hcmt_line = d.hesc_line
             && c.hcmt_async = d.hesc_async)
           live_helper_comment_cases
           Codex_cli_live_test_helper_escape_surface
           .live_helper_escape_cases );
    ( "125 entries in 23 helpers, 118 spelling none",
      List.length all_entries = 125
      && List.length
           (List.filter
              (fun c -> c.hcmt_entries <> [])
              live_helper_comment_cases)
         = 23 );
    ( "async 98 against sync 27 entries, 12 async \
       and 11 sync helpers carrying",
      entries_of_async true = 98
      && entries_of_async false = 27
      && List.length
           (List.filter
              (fun c -> c.hcmt_async && c.hcmt_entries <> [])
              live_helper_comment_cases)
         = 12
      && List.length
           (List.filter
              (fun c ->
                (not c.hcmt_async) && c.hcmt_entries <> [])
              live_helper_comment_cases)
         = 11 );
    ( "95 integration, 20 exec, 3 support, 7 doctor \
       entries",
      domain_entries Integration_helper = 95
      && domain_entries Exec_helper = 20
      && domain_entries Support_helper = 3
      && domain_entries Doctor_helper = 7 );
    ( "95/32/5/9 rows, 13/7/2/1 carrying entries by \
       domain",
      domain_rows Integration_helper = 95
      && domain_rows Exec_helper = 32
      && domain_rows Doctor_helper = 5
      && domain_rows Support_helper = 9
      && domain_cases_with_entries Integration_helper
         = 13
      && domain_cases_with_entries Exec_helper = 7
      && domain_cases_with_entries Doctor_helper = 2
      && domain_cases_with_entries Support_helper
         = 1 );
    ( "39 files define helpers, 15 carry entries",
      distinct
        (List.map (fun c -> c.hcmt_file)
           live_helper_comment_cases)
      = 39
      && distinct
           (List.map (fun c -> c.hcmt_file)
              (List.filter
                 (fun c -> c.hcmt_entries <> [])
                 live_helper_comment_cases))
         = 15 );
    ( "max 39 entries in one helper, top two hold 72",
      max_entries None = 39
      && List.fold_left
           (fun acc c ->
             acc
             + if
                 c.hcmt_name = "daemon_startup"
                 || c.hcmt_name
                    = "worktree_start_and_fork"
               then List.length c.hcmt_entries
               else 0)
           0 live_helper_comment_cases
         = 72 );
    ( "Prose_line_comment 87 in 15, every one \
       own-line, A 10 and The 9 the openings",
      kind_count Prose_line_comment = 87
      && kind_cases Prose_line_comment = 15
      && kind_detail_contains_count Prose_line_comment
           "own-line"
         = 87
      && kind_subject_count Prose_line_comment "A" = 10
      && kind_subject_count Prose_line_comment "The"
         = 9
      && kind_subject_count Prose_line_comment "Keep"
         = 5 );
    ( "Todo_line_comment 1 in 1, the TODO(anp) \
       own-line w10 run-single period/paren",
      kind_count Todo_line_comment = 1
      && kind_cases Todo_line_comment = 1
      && kind_subject_count Todo_line_comment
           "TODO(anp)"
         = 1
      && kind_detail_count Todo_line_comment
           "own-line/w10/run-single/period/paren"
         = 1
      && domain_kind_count Exec_helper
           Todo_line_comment
         = 1 );
    ( "Argument_label_block_comment 37 in 10: secs \
       13, n 6, arg0 4, millis 2",
      kind_count Argument_label_block_comment = 37
      && kind_cases Argument_label_block_comment = 10
      && kind_subject_count
           Argument_label_block_comment "secs"
         = 13
      && kind_subject_count
           Argument_label_block_comment "n"
         = 6
      && kind_subject_count
           Argument_label_block_comment "arg0"
         = 4
      && kind_subject_count
           Argument_label_block_comment "millis"
         = 2 );
    ( "labels inline-arg 28 against leading-arg 9, \
       16 distinct label subjects",
      kind_detail_count Argument_label_block_comment
        "inline-arg"
      = 28
      && kind_detail_count
           Argument_label_block_comment "leading-arg"
         = 9
      && distinct
           (List.filter_map
              (fun (k, s, _, _) ->
                if k = Argument_label_block_comment then
                  Some s
                else None)
              all_entries)
         = 16 );
    ( "line runs single 53, start 16, middle 3, \
       end 16 over 88 line comments",
      detail_contains_count "run-single" = 53
      && detail_contains_count "run-start" = 16
      && detail_contains_count "run-middle" = 3
      && detail_contains_count "run-end" = 16
      && detail_contains_count "own-line" = 88 );
    ( "line terminals period 73, open 12, colon, \
       comma and paren 1 each",
      detail_contains_count "/period" = 73
      && detail_contains_count "/open" = 12
      && detail_contains_count "/colon" = 1
      && detail_contains_count "/comma" = 1
      && detail_contains_count "run-single/paren" = 1 );
    ( "line flags multi 12, paren 5, digit 4; word \
       mode w10 20, w11 16, w13 15",
      detail_contains_count "/multi" = 12
      && detail_contains_count "/paren" = 5
      && detail_contains_count "/digit" = 4
      && detail_contains_count "/w10/" = 20
      && detail_contains_count "/w11/" = 16
      && detail_contains_count "/w13/" = 15 );
    ( "one kind 20 helpers, two 3, empty 118, none \
       all three kinds",
      cases_with_kind_count 1 = 20
      && cases_with_kind_count 2 = 3
      && cases_with_kind_count 3 = 0
      && cases_with_kind_count 0 = 118 );
    ( "78 distinct subjects, secs 13 the mode; 42 \
       distinct details, inline-arg 28 the mode",
      distinct (List.map (fun (_, s, _, _) -> s)
                  all_entries)
      = 78
      && subject_count "secs" = 13
      && distinct (List.map (fun (_, _, d, _) -> d)
                     all_entries)
         = 42
      && detail_count "inline-arg" = 28
      && detail_count "own-line/w10/run-single/period"
         = 11
      && detail_count "own-line/w11/run-single/period"
         = 11 );
    ( "support prose only, doctor one label, \
       integration prose 64 and labels 31",
      domain_kind_count Support_helper
        Prose_line_comment
      = 3
      && domain_kind_count Support_helper
           Argument_label_block_comment
         = 0
      && domain_kind_count Doctor_helper
           Argument_label_block_comment
         = 1
      && domain_kind_count Integration_helper
           Prose_line_comment
         = 64
      && domain_kind_count Integration_helper
           Argument_label_block_comment
         = 31
      && domain_kind_count Exec_helper
           Prose_line_comment
         = 14 );
    ( "brace depth 0/1/2/3/4/5 as 47/34/20/5/10/9",
      depth_count 0 = 47
      && depth_count 1 = 34
      && depth_count 2 = 20
      && depth_count 3 = 5
      && depth_count 4 = 10
      && depth_count 5 = 9 );
  ]
