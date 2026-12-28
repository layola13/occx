(* Cli completeness deepening round 65: live-test
   helper-body underscore surface (2026-12-26;
   upstream 52baeae).

   Remaining untranscribed cli surface was 0; rounds
   20/22/24/26-64 transcribed the helper definitions,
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
   ampersand, exclamation, angle-bracket and sigil
   surfaces, but no round registered the underscores
   the 141 helper fns themselves spell -- the
   inferred-type arguments round 48 counted only
   inside its turbofish subjects, the let-discard
   bindings round 39 folded into its plain-let total
   and the pattern wildcards rounds 46/51 kept as
   flags.  This module transcribes that surface 1:1
   per helper, in body order, over all 67 live-test
   .rs files (string/comment/raw-string aware, nested
   fn bodies excluded from their parent and counted
   in their own row, closure bodies included; the fn
   census reconciles exactly 565 = 424 cases + 141
   helpers, the (file, name, line) row set and order
   equal the round-20 Helper_fn set and the round-64
   rows exactly with async agreement; extractor
   validated against known totals ? 580, ! 464,
   | 317, < 68, > 127, # 32, @ 1 before use, and
   against & 495 against round 57's 496 -- the one
   character difference is the nested StopDaemon
   drop signature's &mut self inside
   worktree_start_and_fork, which this extractor
   excludes with the nested fn while round 57
   entered it in the parent; registered here,
   earlier rounds not rewritten): 82 entries in 27
   helpers, the other 114 spelling no standalone or
   underscore-prefixed underscore in-body.
   Async-led: 18 of 55 async helpers carry 64
   entries against 9 of 86 sync carrying 18.
   Domains integration 65 entries in 19 helpers,
   exec 11/6, support 6/2, doctor 0/0; 39 files
   define helpers, 17 carry entries; max 26 in
   worktree_start_and_fork, then daemon_startup 13
   -- the two scenario helpers hold 39 of the 82.
   The subject is the enclosing head as written
   (generic head for an inferred argument, terminal
   call head for a discard, pattern parent or
   enclosing call head for a wildcard, the name
   itself for an underscore-prefixed name); the
   detail is the position or form (arg:sole/first/
   second with +nested inside a second angle pair,
   rhs:method/free-call/path-call/macro,
   elem:first/second/sole, param:sole/second/
   typed-sole, arm:wildcard, field, let-binding);
   the int is the brace depth of the underscore
   inside the helper body (0 at body top level;
   struct and json! braces count, so it is syntactic
   nesting, not block nesting alone).  Head names
   and counts only, no fixture values.

   - Type_inference 40 in 14 helpers, half the
     surface: Vec 12 (every one arg:sole, 9 nested
     inside collect::<Vec<_>> or
     collect::<Result<Vec<_>, _>> against 3 plain
     let annotations), Ok 12 (every one
     Ok::<_, anyhow::Error> arg:first, the
     closure-return error-type pin), BTreeMap 8
     (four BTreeMap<_, _> pairs, first and second
     4 each), HashMap 6 (three nested
     collect::<HashMap<_, _>> pairs), Result 3
     (Result<Value, _> second 2, the nested
     collect::<Result<Vec<_>, _>> second once).
     Positions arg:first 18 (3 nested), arg:second
     10 (4 nested), arg:sole 12 (9 nested); 16 of
     the 40 sit inside a second angle pair.  No
     inferred argument is a third or later argument
     and none spells a lifetime or const generic.
   - Let_discard 18 in 9 helpers, every one
     let _ = <call>: rhs:method 9 (send 3, output
     2, kill/wait/lifecycle/collect_thread_events
     1 each -- the Drop and channel-send spine),
     rhs:path-call 6 (libc::close 4 in
     unix_sock_body, tokio timeout and sleep-side
     timeout 1 each), rhs:free-call 2 (signal,
     timeout), rhs:macro 2 (both writeln! to
     stderr).  No let _ binds a non-call value.
     The lone Assignment_discard is the bare
     _ = tokio::time::sleep in
     worktree_start_and_fork at depth 5, the only
     discard without let.
   - Tuple_pattern_wildcard 12 in 7 helpers:
     elem:second 10 against elem:first 2 (both
     firsts are split_once and the nested
     Ok(Ok((_, _, metadata))) heads), subjects
     let-tuple 4 (socket/output/stream/stderr
     pairs), closure-tuple 3 (ready twice, before
     once), Some 2, Ok 2 -- the queue accept and
     the metadata triple counted twice, once per
     element.  Variant_pattern_wildcard 2, Err(_)
     in find_session_file_containing_marker and
     Ok(Ok(_)) in worktree, both elem:sole.
     Match_arm_wildcard 1, the _ => unreachable!()
     arm in daemon_startup.  Closure_param_
     wildcard 5: param:sole 3 (or_else twice, map
     once), param:second 1 (retain |key, _|),
     param:typed-sole 1 (respond_with
     |_: &wiremock::Request|).  No wildcard is a
     for, if-let or while-let head pattern itself;
     every pattern wildcard sits inside a tuple,
     variant, arm or parameter list.
   - Underscore_prefixed_name 3 in 2 helpers:
     _server and _model struct fields in the
     remote_exec start, _daemon let-binding in
     worktree_start_and_fork.  No other identifier
     in any helper body begins with an underscore
     and none ends with one.
   - 28 distinct subjects, Ok 15 the mode (12 type
     arguments, 2 tuple parents, 1 variant), then
     Vec 12; 19 distinct details, elem:second and
     arg:second 10 each the mode.  Brace depth 0
     holds 24 entries, 1 holds 30, 2 holds 10, 3
     holds 7, 4 holds 2, 5 holds 6, 6 none, 7
     holds 2, 8 the deepest 1 (an Ok::<_, _> pin in
     worktree).  Kinds per helper: 22 carry one
     kind, 3 carry two, 1 carries four
     (daemon_startup), 1 carries seven
     (worktree_start_and_fork, missing only the
     match-arm wildcard); doctor spells no
     underscore at all.

   Outside the taxonomy, counted here: the 141
   bodies spell 79 standalone underscore tokens and
   3 underscore-prefixed identifiers outside
   strings and comments and every one is entered
   above; the remaining 2,460 underscore characters
   are inside ordinary identifiers.  Recheck of
   rounds 20/39/46/48/51/57/64 against this
   extractor (registered, earlier rounds not
   rewritten): the row set, order and async flags
   reproduce round 64 exactly; the 18 let-discards
   sit inside round 39's 535 plain lets; the 5
   closure-parameter wildcards reproduce round
   46/51's wildcard parameters (4 plain plus the
   one typed) and the retain pair; the 40 inferred
   arguments reproduce round 48's arg:_ turbofish
   subjects extended to the annotation spellings
   round 48 did not enter; the & total differs by
   the one nested-signature character registered
   above.  Extractor deviations found and fixed
   this round, each pinned by the goldens: the
   tuple subjects first read as bare tuple/let
   until the grandparent variant head was required
   for Some((_, tail)) and Ok((stream, _)), and
   the nested flag first marked every second
   argument until angle balance since the last
   statement boundary was required.  The underscore
   layer is the unregistered surface: 82 tokens no
   round registered, in particular the 12
   Ok::<_, anyhow::Error> pins and the lone bare
   assignment discard.  No production deviation
   found this round (test-only surface; the only
   production-adjacent change is added -s/-a/-c
   parameter differential probes in
   codex_cli_sandbox_argument_probes pinning
   existing wording and form agreement, oracle-
   probed against 0.164.0-alpha.9; version drift
   registered in COVERAGE.md).  Goldens cross-check
   the row set against the round-20 Helper_fn
   registry and the round-64 rows (exact set and
   order equality on file/name/line, async
   agreement) and pin every kind, subject and
   shape, per-domain splits and depths.  Nothing
   here runs a test; live replay of the 424 stays
   with the differential loop.

   Reuse: ococ has no codex live-test surface;
   nothing carried verbatim per lion criterion, no
   link to ocaml_opencode_lib.  New-write share:
   100% (helper underscore data is upstream
   semantics copied 1:1; head names and counts
   only, no fixture values). *)

type helper_underscore_kind =
  | Type_inference
  | Let_discard
  | Tuple_pattern_wildcard
  | Variant_pattern_wildcard
  | Match_arm_wildcard
  | Closure_param_wildcard
  | Assignment_discard
  | Underscore_prefixed_name

type helper_underscore_domain =
  | Doctor_helper
  | Integration_helper
  | Exec_helper
  | Support_helper

type live_helper_underscore_case = {
  huns_file : string;
  huns_name : string;
  huns_line : int;
  huns_async : bool;
  huns_entries :
    (helper_underscore_kind * string * string * int) list;
      (* kind, enclosing head, position/form, brace
         depth, in body order *)
}

let huns file name line async_ entries =
  {
    huns_file = file;
    huns_name = name;
    huns_line = line;
    huns_async = async_;
    huns_entries = entries;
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

let live_helper_underscore_cases =
  [

    (* cli/tests/app_server.rs *)
    huns "cli/tests/app_server.rs" "codex_command" 14 false
      [];

    (* cli/tests/app_server_daemon/package.rs *)
    huns "cli/tests/app_server_daemon/package.rs" "packaged_daemon_launch" 21 false
      [];

    (* cli/tests/app_server_daemon/support.rs *)
    huns "cli/tests/app_server_daemon/support.rs" "new" 24 false
      [];
    huns "cli/tests/app_server_daemon/support.rs" "command" 75 false
      [];
    huns "cli/tests/app_server_daemon/support.rs" "lifecycle" 81 false
      [];
    huns "cli/tests/app_server_daemon/support.rs" "pid" 94 false
      [];
    huns "cli/tests/app_server_daemon/support.rs" "drop" 104 false
      [(Let_discard, "kill", "rhs:method", 1);
      (Let_discard, "wait", "rhs:method", 1);
      (Let_discard, "lifecycle", "rhs:method", 0);
      (Let_discard, "signal", "rhs:free-call", 1)];
    huns "cli/tests/app_server_daemon/support.rs" "signal" 116 false
      [];
    huns "cli/tests/app_server_daemon/support.rs" "wait_for_exit" 126 false
      [];

    (* cli/tests/app_server_daemon_windows.rs *)
    huns "cli/tests/app_server_daemon_windows.rs" "drop" 56 false
      [(Let_discard, "output", "rhs:method", 0)];

    (* cli/tests/cloud_config.rs *)
    huns "cli/tests/cloud_config.rs" "for_backend" 59 true
      [];
    huns "cli/tests/cloud_config.rs" "new" 105 true
      [];
    huns "cli/tests/cloud_config.rs" "command" 142 false
      [];
    huns "cli/tests/cloud_config.rs" "output" 160 true
      [];
    huns "cli/tests/cloud_config.rs" "assert_user_config_unchanged" 173 false
      [];
    huns "cli/tests/cloud_config.rs" "mock_startup_bundle" 475 true
      [];
    huns "cli/tests/cloud_config.rs" "successful_json" 535 true
      [];
    huns "cli/tests/cloud_config.rs" "check_registration" 764 true
      [(Type_inference, "Vec", "arg:sole", 0)];

    (* cli/tests/common/remote_exec.rs *)
    huns "cli/tests/common/remote_exec.rs" "start" 38 true
      [(Underscore_prefixed_name, "_server", "field", 1);
      (Underscore_prefixed_name, "_model", "field", 1)];
    huns "cli/tests/common/remote_exec.rs" "caller_command" 109 false
      [];

    (* cli/tests/daemon_startup.rs *)
    huns "cli/tests/daemon_startup.rs" "check_terminal_resume_procfs" 16 false
      [];
    huns "cli/tests/daemon_startup.rs" "daemon_startup" 241 true
      [(Type_inference, "HashMap", "arg:first+nested", 0);
      (Type_inference, "HashMap", "arg:second+nested", 0);
      (Closure_param_wildcard, "retain", "param:second", 1);
      (Closure_param_wildcard, "or_else", "param:sole", 1);
      (Match_arm_wildcard, "unreachable", "arm:wildcard", 3);
      (Tuple_pattern_wildcard, "closure-tuple", "elem:second", 4);
      (Tuple_pattern_wildcard, "closure-tuple", "elem:second", 5);
      (Type_inference, "Vec", "arg:sole+nested", 5);
      (Tuple_pattern_wildcard, "Some", "elem:first", 7);
      (Tuple_pattern_wildcard, "Some", "elem:second", 7);
      (Type_inference, "Ok", "arg:first", 4);
      (Type_inference, "Ok", "arg:first", 1);
      (Tuple_pattern_wildcard, "closure-tuple", "elem:second", 1)];

    (* cli/tests/debug_clear_memories.rs *)
    huns "cli/tests/debug_clear_memories.rs" "codex_command" 9 false
      [];

    (* cli/tests/debug_models.rs *)
    huns "cli/tests/debug_models.rs" "codex_command" 6 false
      [];

    (* cli/tests/doctor_enterprise_network.rs *)
    huns "cli/tests/doctor_enterprise_network.rs" "local_provider" 24 true
      [];
    huns "cli/tests/doctor_enterprise_network.rs" "local_command" 46 false
      [];
    huns "cli/tests/doctor_enterprise_network.rs" "doctor_report" 454 false
      [];

    (* cli/tests/doctor_path_safety.rs *)
    huns "cli/tests/doctor_path_safety.rs" "new" 36 false
      [];
    huns "cli/tests/doctor_path_safety.rs" "command" 118 false
      [];

    (* cli/tests/exec_server.rs *)
    huns "cli/tests/exec_server.rs" "codex_command" 64 false
      [];
    huns "cli/tests/exec_server.rs" "assert_pat_registry_reload" 219 true
      [(Closure_param_wildcard, "respond_with", "param:typed-sole", 0);
      (Let_discard, "send", "rhs:method", 1)];
    huns "cli/tests/exec_server.rs" "accept_parent_lifetime_websocket" 1041 true
      [(Tuple_pattern_wildcard, "let-tuple", "elem:second", 0)];
    huns "cli/tests/exec_server.rs" "registered_parent_lifetime_executor_public_key" 1054 true
      [];
    huns "cli/tests/exec_server.rs" "proxy_parent_lifetime_relay" 1069 true
      [];
    huns "cli/tests/exec_server.rs" "send_json_line" 1241 true
      [];
    huns "cli/tests/exec_server.rs" "wait_for_response" 1300 true
      [];
    huns "cli/tests/exec_server.rs" "assert_metric_point" 1320 false
      [];

    (* cli/tests/features.rs *)
    huns "cli/tests/features.rs" "codex_command" 22 false
      [];

    (* cli/tests/login.rs *)
    huns "cli/tests/login.rs" "codex_command" 33 false
      [];
    huns "cli/tests/login.rs" "workload_identity_command" 39 false
      [];
    huns "cli/tests/login.rs" "write_file_auth_config" 51 false
      [];
    huns "cli/tests/login.rs" "read_auth_json" 59 false
      [];

    (* cli/tests/marketplace_add.rs *)
    huns "cli/tests/marketplace_add.rs" "codex_command" 11 false
      [];
    huns "cli/tests/marketplace_add.rs" "write_marketplace_source" 17 false
      [];

    (* cli/tests/marketplace_remove.rs *)
    huns "cli/tests/marketplace_remove.rs" "codex_command" 12 false
      [];
    huns "cli/tests/marketplace_remove.rs" "configured_marketplace_update" 18 false
      [];
    huns "cli/tests/marketplace_remove.rs" "write_installed_marketplace" 27 false
      [];

    (* cli/tests/marketplace_upgrade.rs *)
    huns "cli/tests/marketplace_upgrade.rs" "codex_command" 10 false
      [];

    (* cli/tests/mcp_add_remove.rs *)
    huns "cli/tests/mcp_add_remove.rs" "codex_command" 17 false
      [];

    (* cli/tests/mcp_list.rs *)
    huns "cli/tests/mcp_list.rs" "codex_command" 32 false
      [];
    huns "cli/tests/mcp_list.rs" "configure_http_oauth_server" 38 true
      [];

    (* cli/tests/mcp_login.rs *)
    huns "cli/tests/mcp_login.rs" "new" 41 true
      [];
    huns "cli/tests/mcp_login.rs" "with_scopes" 45 true
      [];
    huns "cli/tests/mcp_login.rs" "mount_oauth" 75 true
      [(Type_inference, "BTreeMap", "arg:first", 1);
      (Type_inference, "BTreeMap", "arg:second", 1)];
    huns "cli/tests/mcp_login.rs" "mount_resource_metadata" 112 true
      [];
    huns "cli/tests/mcp_login.rs" "start" 136 true
      [(Let_discard, "timeout", "rhs:free-call", 3)];
    huns "cli/tests/mcp_login.rs" "read_authorization_url" 173 true
      [];
    huns "cli/tests/mcp_login.rs" "callback" 201 false
      [(Type_inference, "BTreeMap", "arg:first", 0);
      (Type_inference, "BTreeMap", "arg:second", 0)];
    huns "cli/tests/mcp_login.rs" "finish" 212 true
      [(Tuple_pattern_wildcard, "let-tuple", "elem:second", 0)];
    huns "cli/tests/mcp_login.rs" "assert_no_browser_exchanges_pasted_callback_and_saves_credentials" 332 true
      [(Type_inference, "BTreeMap", "arg:first", 0);
      (Type_inference, "BTreeMap", "arg:second", 0);
      (Type_inference, "Vec", "arg:sole", 0);
      (Type_inference, "BTreeMap", "arg:first", 0);
      (Type_inference, "BTreeMap", "arg:second", 0);
      (Type_inference, "Vec", "arg:sole+nested", 0)];

    (* cli/tests/plugin_cli.rs *)
    huns "cli/tests/plugin_cli.rs" "marketplace_list_row" 38 false
      [];
    huns "cli/tests/plugin_cli.rs" "codex_command" 46 false
      [];
    huns "cli/tests/plugin_cli.rs" "codex_command_in" 53 false
      [];
    huns "cli/tests/plugin_cli.rs" "configured_local_marketplace" 59 false
      [];
    huns "cli/tests/plugin_cli.rs" "write_plugins_enabled_config" 68 false
      [];
    huns "cli/tests/plugin_cli.rs" "write_marketplace_source_with_manifest" 78 false
      [];
    huns "cli/tests/plugin_cli.rs" "write_marketplace_source" 99 false
      [];
    huns "cli/tests/plugin_cli.rs" "write_marketplace_source_with_explicit_empty_products" 117 false
      [];
    huns "cli/tests/plugin_cli.rs" "setup_local_marketplace" 138 false
      [];
    huns "cli/tests/plugin_cli.rs" "setup_unconfigured_local_marketplace" 152 false
      [];
    huns "cli/tests/plugin_cli.rs" "setup_local_marketplace_with_explicit_empty_products" 160 false
      [];
    huns "cli/tests/plugin_cli.rs" "setup_configured_marketplace_without_manifest" 174 false
      [];
    huns "cli/tests/plugin_cli.rs" "setup_configured_marketplace_with_malformed_manifest" 187 false
      [];
    huns "cli/tests/plugin_cli.rs" "setup_local_marketplace_with_implicit_system_roots" 209 false
      [];
    huns "cli/tests/plugin_cli.rs" "setup_custom_marketplace_under_implicit_system_root" 244 false
      [];
    huns "cli/tests/plugin_cli.rs" "remove_installed_plugin_config" 264 false
      [];
    huns "cli/tests/plugin_cli.rs" "setup_configured_local_marketplace_with_missing_source" 288 false
      [];
    huns "cli/tests/plugin_cli.rs" "setup_configured_local_marketplace_with_invalid_name" 302 false
      [];
    huns "cli/tests/plugin_cli.rs" "assert_configured_marketplace_snapshot_failure" 317 false
      [];
    huns "cli/tests/plugin_cli.rs" "assert_marketplace_failure" 332 false
      [];
    huns "cli/tests/plugin_cli.rs" "assert_plugin_list_succeeds_when_stdout_closes_early" 654 true
      [(Type_inference, "Vec", "arg:sole+nested", 0)];
    huns "cli/tests/plugin_cli.rs" "sample_remote_plugin_bundle" 1194 false
      [];
    huns "cli/tests/plugin_cli.rs" "new" 1222 true
      [];
    huns "cli/tests/plugin_cli.rs" "write_local_curated_marketplace" 1262 false
      [];
    huns "cli/tests/plugin_cli.rs" "run" 1295 true
      [];
    huns "cli/tests/plugin_cli.rs" "success" 1309 true
      [];
    huns "cli/tests/plugin_cli.rs" "expected_remote_installation" 1320 false
      [];

    (* cli/tests/queue.rs *)
    huns "cli/tests/queue.rs" "socket_test_home" 31 false
      [];
    huns "cli/tests/queue.rs" "respond_to_queue_request" 40 true
      [];
    huns "cli/tests/queue.rs" "run_remote_queue_command" 225 true
      [(Tuple_pattern_wildcard, "let-tuple", "elem:second", 1)];
    huns "cli/tests/queue.rs" "wait_for_socket" 273 true
      [(Type_inference, "Ok", "arg:first", 1)];
    huns "cli/tests/queue.rs" "assert_queue_rejects_daemon_bypass" 991 true
      [(Tuple_pattern_wildcard, "Ok", "elem:second", 1)];

    (* cli/tests/rollout_trace.rs *)
    huns "cli/tests/rollout_trace.rs" "reduce_with_recording_binary" 333 true
      [];

    (* cli/tests/sandbox_cloud_config.rs *)
    huns "cli/tests/sandbox_cloud_config.rs" "run_cloud_sandbox" 253 true
      [];
    huns "cli/tests/sandbox_cloud_config.rs" "run_cloud_sandbox_command" 271 true
      [(Type_inference, "Vec", "arg:sole", 0)];

    (* cli/tests/sandbox_network_proxy.rs *)
    huns "cli/tests/sandbox_network_proxy.rs" "sandbox_unavailable" 18 false
      [];

    (* cli/tests/sandbox_tty.rs *)
    huns "cli/tests/sandbox_tty.rs" "run_probe" 93 true
      [(Type_inference, "Ok", "arg:first", 1)];

    (* cli/tests/shared_sandbox_launcher.rs *)
    huns "cli/tests/shared_sandbox_launcher.rs" "sandbox_available" 29 false
      [];
    huns "cli/tests/shared_sandbox_launcher.rs" "sandbox_available" 46 false
      [];
    huns "cli/tests/shared_sandbox_launcher.rs" "spawn_launcher" 95 false
      [];
    huns "cli/tests/shared_sandbox_launcher.rs" "start_launcher" 111 true
      [];
    huns "cli/tests/shared_sandbox_launcher.rs" "next_event" 120 true
      [];
    huns "cli/tests/shared_sandbox_launcher.rs" "stop_launcher" 160 true
      [];

    (* cli/tests/update.rs *)
    huns "cli/tests/update.rs" "codex_command" 6 false
      [];

    (* cli/tests/worktree.rs *)
    huns "cli/tests/worktree.rs" "git" 20 false
      [];
    huns "cli/tests/worktree.rs" "feed" 44 false
      [];
    huns "cli/tests/worktree.rs" "rejected_start" 77 true
      [(Type_inference, "Ok", "arg:first", 3);
      (Let_discard, "writeln", "rhs:macro", 1)];
    huns "cli/tests/worktree.rs" "worktree_start_and_fork" 151 true
      [(Underscore_prefixed_name, "_daemon", "let-binding", 0);
      (Closure_param_wildcard, "or_else", "param:sole", 1);
      (Let_discard, "send", "rhs:method", 2);
      (Type_inference, "Ok", "arg:first", 3);
      (Let_discard, "send", "rhs:method", 2);
      (Type_inference, "Ok", "arg:first", 5);
      (Tuple_pattern_wildcard, "Ok", "elem:first", 1);
      (Tuple_pattern_wildcard, "Ok", "elem:second", 1);
      (Type_inference, "Ok", "arg:first", 5);
      (Assignment_discard, "sleep", "rhs:path-call", 5);
      (Variant_pattern_wildcard, "Ok", "elem:sole", 1);
      (Type_inference, "Ok", "arg:first", 3);
      (Type_inference, "Ok", "arg:first", 8);
      (Closure_param_wildcard, "map", "param:sole", 1);
      (Let_discard, "writeln", "rhs:macro", 2);
      (Type_inference, "Ok", "arg:first", 5);
      (Let_discard, "timeout", "rhs:path-call", 1);
      (Type_inference, "Vec", "arg:sole+nested", 1);
      (Type_inference, "Vec", "arg:sole+nested", 2);
      (Type_inference, "HashMap", "arg:first+nested", 2);
      (Type_inference, "HashMap", "arg:second+nested", 2);
      (Type_inference, "Vec", "arg:sole+nested", 2);
      (Type_inference, "HashMap", "arg:first+nested", 3);
      (Type_inference, "HashMap", "arg:second+nested", 3);
      (Type_inference, "Vec", "arg:sole+nested", 1);
      (Type_inference, "Vec", "arg:sole+nested", 2)];
    huns "cli/tests/worktree.rs" "drop" 279 false
      [(Let_discard, "output", "rhs:method", 0)];

    (* exec/tests/event_processor_with_json_output.rs *)
    huns "exec/tests/event_processor_with_json_output.rs" "final_answer_events" 1596 false
      [];
    huns "exec/tests/event_processor_with_json_output.rs" "check_streamed_final_message" 1831 false
      [(Let_discard, "collect_thread_events", "rhs:method", 0)];

    (* exec/tests/suite/approval_policy.rs *)
    huns "exec/tests/suite/approval_policy.rs" "run_exec_with_config" 7 true
      [];
    huns "exec/tests/suite/approval_policy.rs" "run_exec_with_auto_review_config" 34 true
      [(Tuple_pattern_wildcard, "let-tuple", "elem:second", 0)];

    (* exec/tests/suite/completion_backfill_tests.rs *)
    huns "exec/tests/suite/completion_backfill_tests.rs" "body_contains" 17 false
      [];

    (* exec/tests/suite/daybreak.rs *)
    huns "exec/tests/suite/daybreak.rs" "started_thread" 9 false
      [];
    huns "exec/tests/suite/daybreak.rs" "configured_daybreak_exec" 225 true
      [];

    (* exec/tests/suite/ephemeral.rs *)
    huns "exec/tests/suite/ephemeral.rs" "exec_sse_response" 10 false
      [];
    huns "exec/tests/suite/ephemeral.rs" "session_rollout_count" 18 false
      [];

    (* exec/tests/suite/resume.rs *)
    huns "exec/tests/suite/resume.rs" "find_session_file_containing_marker" 20 false
      [(Variant_pattern_wildcard, "Err", "elem:sole", 2);
      (Type_inference, "Result", "arg:second", 2)];
    huns "exec/tests/suite/resume.rs" "extract_conversation_id" 68 false
      [];
    huns "exec/tests/suite/resume.rs" "last_user_image_count" 80 false
      [(Type_inference, "Result", "arg:second", 1)];
    huns "exec/tests/suite/resume.rs" "exec_sse_response" 113 false
      [];
    huns "exec/tests/suite/resume.rs" "mount_exec_responses" 123 true
      [];

    (* exec/tests/suite/sandbox.rs *)
    huns "exec/tests/suite/sandbox.rs" "spawn_command_under_sandbox" 15 true
      [];
    huns "exec/tests/suite/sandbox.rs" "linux_sandbox_test_env" 101 true
      [];
    huns "exec/tests/suite/sandbox.rs" "can_apply_linux_sandbox_policy" 124 true
      [];
    huns "exec/tests/suite/sandbox.rs" "unix_sock_body" 419 false
      [(Let_discard, "close", "rhs:path-call", 1);
      (Let_discard, "close", "rhs:path-call", 1);
      (Let_discard, "close", "rhs:path-call", 1);
      (Let_discard, "close", "rhs:path-call", 1)];
    huns "exec/tests/suite/sandbox.rs" "run_code_under_sandbox" 505 true
      [];

    (* exec/tests/suite/seatbelt.rs *)
    huns "exec/tests/suite/seatbelt.rs" "workspace_fixture" 122 false
      [];
    huns "exec/tests/suite/seatbelt.rs" "permission_profile" 133 false
      [];
    huns "exec/tests/suite/seatbelt.rs" "denied_glob_profile" 154 false
      [];
    huns "exec/tests/suite/seatbelt.rs" "run_sandboxed_command" 164 true
      [];
    huns "exec/tests/suite/seatbelt.rs" "run_path_command" 184 true
      [];
    huns "exec/tests/suite/seatbelt.rs" "assert_denied_read" 198 true
      [];
    huns "exec/tests/suite/seatbelt.rs" "assert_file_contents" 212 false
      [];
    huns "exec/tests/suite/seatbelt.rs" "run_shell_command" 216 true
      [];
    huns "exec/tests/suite/seatbelt.rs" "run_after_policy_applied" 236 true
      [];

    (* exec/tests/suite/server_error_exit.rs *)
    huns "exec/tests/suite/server_error_exit.rs" "command" 33 false
      [];
    huns "exec/tests/suite/server_error_exit.rs" "check_sigterm_cleanup" 102 true
      [];

    (* exec/tests/suite/worktree.rs *)
    huns "exec/tests/suite/worktree.rs" "git" 24 false
      [];
    huns "exec/tests/suite/worktree.rs" "started_thread" 43 false
      [(Type_inference, "Vec", "arg:sole+nested", 0);
      (Type_inference, "Result", "arg:second+nested", 0)];
  ]

let live_helper_underscore_case_count =
  List.length live_helper_underscore_cases

let key file name line =
  file ^ "\t" ^ name ^ "\t" ^ string_of_int line

let row_keys =
  List.sort String.compare
    (List.map
       (fun c -> key c.huns_file c.huns_name c.huns_line)
       live_helper_underscore_cases)

let all_entries =
  List.concat_map (fun c -> c.huns_entries)
    live_helper_underscore_cases

let kind_count kind =
  List.length
    (List.filter (fun (k, _, _, _) -> k = kind)
       all_entries)

let kind_cases kind =
  List.length
    (List.filter
       (fun c ->
         List.exists (fun (k, _, _, _) -> k = kind)
           c.huns_entries)
       live_helper_underscore_cases)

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
      + if domain_of_file c.huns_file = domain then
          List.length c.huns_entries
        else 0)
    0 live_helper_underscore_cases

let domain_kind_count domain kind =
  List.fold_left
    (fun acc c ->
      acc
      + if domain_of_file c.huns_file = domain then
          List.length
            (List.filter
               (fun (k, _, _, _) -> k = kind)
               c.huns_entries)
        else 0)
    0 live_helper_underscore_cases

let domain_rows domain =
  List.length
    (List.filter
       (fun c -> domain_of_file c.huns_file = domain)
       live_helper_underscore_cases)

let domain_cases_with_entries domain =
  List.length
    (List.filter
       (fun c ->
         domain_of_file c.huns_file = domain
         && c.huns_entries <> [])
       live_helper_underscore_cases)

let cases_with_kind_count n =
  List.length
    (List.filter
       (fun c ->
         List.length
           (List.sort_uniq compare
              (List.map (fun (k, _, _, _) -> k)
                 c.huns_entries))
         = n)
       live_helper_underscore_cases)

let entries_of_async async_ =
  List.fold_left
    (fun acc c ->
      acc
      + if c.huns_async = async_ then
          List.length c.huns_entries
        else 0)
    0 live_helper_underscore_cases

let max_entries =
  List.fold_left
    (fun acc c -> max acc (List.length c.huns_entries))
    0 live_helper_underscore_cases

let depth_count n =
  List.length
    (List.filter (fun (_, _, _, d) -> d = n)
       all_entries)


let live_helper_underscore_goldens_check () =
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
  let round64_keys =
    List.sort String.compare
      (List.map
         (fun c ->
           let open
             Codex_cli_live_test_helper_sigil_surface
           in
           key c.hsig_file c.hsig_name c.hsig_line)
         Codex_cli_live_test_helper_sigil_surface
         .live_helper_sigil_cases)
  in
  [
    ( "141 helper rows, set equals round-20 Helper_fn \
       registry and round-64 rows",
      live_helper_underscore_case_count = 141
      && row_keys = registry_keys
      && row_keys = round64_keys );
    ( "row order and async flags agree with round 64, \
       55 async",
      List.length
        (List.filter (fun c -> c.huns_async)
           live_helper_underscore_cases)
      = 55
      && List.for_all2
           (fun c d ->
             let open
               Codex_cli_live_test_helper_sigil_surface
             in
             c.huns_file = d.hsig_file
             && c.huns_name = d.hsig_name
             && c.huns_line = d.hsig_line
             && c.huns_async = d.hsig_async)
           live_helper_underscore_cases
           Codex_cli_live_test_helper_sigil_surface
           .live_helper_sigil_cases );
    ( "82 entries in 27 helpers, 114 spelling none",
      List.length all_entries = 82
      && List.length
           (List.filter
              (fun c -> c.huns_entries <> [])
              live_helper_underscore_cases)
         = 27 );
    ( "async 64 against sync 18 entries, 18 async and \
       9 sync helpers carrying",
      entries_of_async true = 64
      && entries_of_async false = 18
      && List.length
           (List.filter
              (fun c -> c.huns_async && c.huns_entries <> [])
              live_helper_underscore_cases)
         = 18
      && List.length
           (List.filter
              (fun c ->
                (not c.huns_async) && c.huns_entries <> [])
              live_helper_underscore_cases)
         = 9 );
    ( "65 integration, 11 exec, 6 support, 0 doctor \
       entries",
      domain_entries Integration_helper = 65
      && domain_entries Exec_helper = 11
      && domain_entries Support_helper = 6
      && domain_entries Doctor_helper = 0 );
    ( "95/32/5/9 rows, 19/6/0/2 carrying entries by \
       domain",
      domain_rows Integration_helper = 95
      && domain_rows Exec_helper = 32
      && domain_rows Doctor_helper = 5
      && domain_rows Support_helper = 9
      && domain_cases_with_entries Integration_helper
         = 19
      && domain_cases_with_entries Exec_helper = 6
      && domain_cases_with_entries Doctor_helper = 0
      && domain_cases_with_entries Support_helper = 2 );
    ( "39 files define helpers, 17 carry entries",
      distinct
        (List.map (fun c -> c.huns_file)
           live_helper_underscore_cases)
      = 39
      && distinct
           (List.map (fun c -> c.huns_file)
              (List.filter
                 (fun c -> c.huns_entries <> [])
                 live_helper_underscore_cases))
         = 17 );
    ( "max 26 entries in worktree_start_and_fork, top \
       two hold 39",
      max_entries = 26
      && List.fold_left
           (fun acc c ->
             acc
             + if
                 c.huns_name = "worktree_start_and_fork"
                 || c.huns_name = "daemon_startup"
               then List.length c.huns_entries
               else 0)
           0 live_helper_underscore_cases
         = 39 );
    ( "Type_inference 40 in 14, Let_discard 18 in 9",
      kind_count Type_inference = 40
      && kind_cases Type_inference = 14
      && kind_count Let_discard = 18
      && kind_cases Let_discard = 9 );
    ( "tuple 12, closure-param 5, prefixed 3, variant \
       2, arm and assignment 1 each",
      kind_count Tuple_pattern_wildcard = 12
      && kind_count Closure_param_wildcard = 5
      && kind_count Underscore_prefixed_name = 3
      && kind_count Variant_pattern_wildcard = 2
      && kind_count Match_arm_wildcard = 1
      && kind_count Assignment_discard = 1 );
    ( "generic heads Vec 12, BTreeMap 8, HashMap 6, \
       Result 3",
      subject_count "Vec" = 12
      && subject_count "BTreeMap" = 8
      && subject_count "HashMap" = 6
      && subject_count "Result" = 3 );
    ( "Ok subject 15 across type, tuple and variant; \
       Some tuple parent 2",
      subject_count "Ok" = 15
      && subject_count "Some" = 2
      && subject_count "Err" = 1 );
    ( "arg positions first 18, second 10, sole 12; 16 \
       nested",
      detail_count "arg:first" + detail_count "arg:first+nested"
      = 18
      && detail_count "arg:second"
         + detail_count "arg:second+nested"
         = 10
      && detail_count "arg:sole"
         + detail_count "arg:sole+nested"
         = 12
      && detail_count "arg:first+nested"
         + detail_count "arg:second+nested"
         + detail_count "arg:sole+nested"
         = 16 );
    ( "discard rhs method 9, path-call 6, free-call \
       and macro 2 each",
      detail_count "rhs:method" = 9
      && detail_count "rhs:path-call" = 6
      && detail_count "rhs:free-call" = 2
      && detail_count "rhs:macro" = 2 );
    ( "discard heads close 4, send 3, output timeout \
       writeln 2 each",
      subject_count "close" = 4
      && subject_count "send" = 3
      && subject_count "output" = 2
      && subject_count "timeout" = 2
      && subject_count "writeln" = 2 );
    ( "tuple elem second 10, first 2; variant sole 2",
      detail_count "elem:second" = 10
      && detail_count "elem:first" = 2
      && detail_count "elem:sole" = 2 );
    ( "closure param sole 3, second and typed-sole 1 \
       each",
      detail_count "param:sole" = 3
      && detail_count "param:second" = 1
      && detail_count "param:typed-sole" = 1 );
    ( "prefixed _server _model fields, _daemon \
       let-binding",
      subject_count "_server" = 1
      && subject_count "_model" = 1
      && subject_count "_daemon" = 1
      && detail_count "field" = 2
      && detail_count "let-binding" = 1 );
    ( "28 distinct subjects, Ok 15 the mode; 19 \
       distinct details",
      distinct (List.map (fun (_, s, _, _) -> s)
                  all_entries)
      = 28
      && distinct (List.map (fun (_, _, d, _) -> d)
                     all_entries)
         = 19 );
    ( "one kind in 22 helpers, two in 3, four and \
       seven in 1 each, none in 114",
      cases_with_kind_count 1 = 22
      && cases_with_kind_count 2 = 3
      && cases_with_kind_count 4 = 1
      && cases_with_kind_count 7 = 1
      && cases_with_kind_count 0 = 114 );
    ( "doctor spells none; support type-free, exec \
       let-discard led",
      domain_kind_count Doctor_helper Type_inference = 0
      && domain_kind_count Support_helper Type_inference
         = 0
      && domain_kind_count Exec_helper Let_discard = 5
      && domain_kind_count Integration_helper
           Type_inference
         = 36 );
    ( "bare assignment discard is sleep at depth 5; \
       arm wildcard unreachable",
      List.exists
        (fun (k, s, d, dep) ->
          k = Assignment_discard && s = "sleep"
          && d = "rhs:path-call" && dep = 5)
        all_entries
      && List.exists
           (fun (k, s, d, _) ->
             k = Match_arm_wildcard && s = "unreachable"
             && d = "arm:wildcard")
           all_entries );
    ( "brace depth 0/1/2/3 as 24/30/10/7, 4/5/7/8 as \
       2/6/2/1, 6 none",
      depth_count 0 = 24
      && depth_count 1 = 30
      && depth_count 2 = 10
      && depth_count 3 = 7
      && depth_count 4 = 2
      && depth_count 5 = 6
      && depth_count 6 = 0
      && depth_count 7 = 2
      && depth_count 8 = 1 );
  ]
