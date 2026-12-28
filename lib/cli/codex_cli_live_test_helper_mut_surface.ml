(* Cli completeness deepening round 67: live-test
   helper-body mut surface (2026-12-26; upstream
   52baeae).

   Remaining untranscribed cli surface was 0; rounds
   20/22/24/26-66 transcribed the helper definitions,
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
   underscore and self/Self surfaces, but no round
   registered the mut keyword the 141 helper fns
   themselves spell in-body -- the let-mut bindings
   round 39 folded into its binding census, the
   &mut borrows round 57 entered only as borrow
   subjects and the *mut casts no round entered.
   This module transcribes that surface 1:1 per
   helper, in body order, over all 67 live-test .rs
   files (string/comment/raw-string aware, nested fn
   bodies excluded from their parent and counted in
   their own row, closure bodies included; receiver
   and parameter mut in signatures is outside the
   body and never counted; the fn census reconciles
   exactly 565 = 424 cases + 141 helpers, the
   (file, name, line) row set and order equal the
   round-20 Helper_fn set and the round-66 rows
   exactly with async agreement; extractor validated
   against known totals ? 580, ! 464, & 495, | 317,
   < 68, > 127, # 32, @ 1, 79 standalone underscores,
   57 self and 10 Self before use): 123 entries in
   59 helpers, the other 82 spelling no in-body mut.
   Async-led by entries, sync-led by carriers: 25 of
   55 async helpers carry 81 entries against 34 of
   86 sync carrying 42, because the long async
   scenario helpers accumulate mutable state.
   Domains integration 93 entries in 41 helpers,
   exec 25/13, support 3/3, doctor 2/2; 39 files
   define helpers, 32 carry entries; max 16 in
   worktree_start_and_fork, then 10 in
   daemon_startup and 7 in mcp_login start -- the
   three hold 33 of the 123.  The subject is the
   bound name for a binding or pattern mut, the
   borrow target head for &mut (array for an array
   literal target, dyn for the borrow type) and the
   pointee path for *mut; the detail is plain or
   annot plus rhs:<head> for a let-mut (head is the
   initializer path/macro/literal class), the
   pattern position plus rhs head for pattern mut,
   ctx:call-arg/for-iter/select-arm for &mut,
   annot:let for the &mut type and cast:as for
   *mut; the int is the brace depth of the token
   inside the helper body (0 at body top level;
   struct and json! braces count, so it is syntactic
   nesting, not block nesting alone).  Head names
   and counts only, no fixture values.

   - Let_mut 98 in 56 helpers, the mutable-state
     spine: cmd 15 (every codex_command builder),
     command 10, stdout/output/child 5 each, cli 4,
     queries 3.  Plain 93 against annotated 5
     (steps VecDeque, queries Vec, exchange BTreeMap,
     env HashMap, previous Vec).  Initializer heads:
     assert_cmd::Command::new 14, Command::new 8,
     String::new 8, array literal 5, spawned field
     moves 4, tokio::process::Command::new 4, vec!
     and Vec::new 3 each; the lone same-name let-mut
     rebind in one helper is cli twice in
     check_sigterm_cleanup (built, then spawned).
   - Mut_borrow 14 in 11 helpers: call-arg 12 (the
     read_line/read_to_string/read_exact sink
     discipline: line 2, array 2, stdout, transcript,
     stderr, self.transcript, prefix, header, cli,
     output 1 each), for-iter 1 (&mut queries in
     daemon_startup), select-arm 1 (&mut exit in
     rejected_start).  No &mut is stored, returned
     or bound; every one is consumed in place.
   - Tuple_pattern_mut 4 in 3 helpers: second
     position 3, every one a channel receiver
     (credential_change_rx, metric_rx, rx from
     tokio::sync::mpsc::unbounded_channel), first
     position 1 (output from timeout in mcp_login
     finish).  Variant_pattern_mut 2, both child:
     if-let Some in the daemon support drop and
     let-else Ok in can_apply_linux_sandbox_policy.
     For_pattern_mut 1 (reply, queue for-tuple over
     an array) and Struct_pattern_mut 1 (stdout_rx
     destructured from SpawnedProcess).
   - Mut_borrow_type 1, the lone in-body &mut type
     (dyn AsyncRead in check_sigterm_cleanup, a let
     annotation) and Mut_raw_pointer 2, both
     as *mut libc::c_void socketpair casts in
     unix_sock_body.  No static mut, no mut closure
     parameter, no ref mut, no mut in a macro
     metavariable position in-body.
   - 63 distinct subjects, cmd 15 the mode, then
     command 10 and child/output 7 each; 61 distinct
     details, plain+rhs:assert_cmd::Command::new 14
     the mode, then ctx:call-arg 12.  Brace depth 0
     holds 81 entries, 1 holds 31, 2 holds 5, 3 the
     deepest 6 (the daemon/worktree nested scenario
     arms); no mut token sits deeper than 3.  Kinds
     per helper: 43 carry one kind, 15 carry two,
     1 carries three (check_sigterm_cleanup: let,
     borrow type and borrow), 82 carry none.

   Outside the taxonomy, counted here: the 141
   bodies spell 123 mut tokens outside strings and
   comments and every one is entered above; mut in
   receiver/parameter signatures (&mut self, mut
   parameters, round 20) is outside the body and
   excluded, as are the nested-fn signatures the
   extractor blanks with their bodies.  Recheck of
   rounds 39/57/66 against this extractor
   (registered, earlier rounds not rewritten): the
   row set, order and async flags reproduce round
   66 exactly; the 98 let-mut sit inside round 39's
   binding census as its mutable subset; the 14
   &mut borrows plus the lone &mut type sit inside
   round 57's borrow census; the one self.transcript
   borrow reproduces round 66's lone mut-borrow.
   Extractor deviations found and fixed this round:
   pattern-mut rhs heads first read as none until
   pattern-closing parens were allowed before the
   equals, and the struct-pattern mut first read as
   unclassified until the let head was searched in
   the preceding window rather than the statement
   slice.  The mut layer is the unregistered
   surface: 123 tokens no round registered as a
   surface, in particular the channel-receiver
   tuple discipline and the sink-only &mut rule.
   Goldens cross-check the row set against the
   round-20 Helper_fn registry and the round-66
   rows (exact set and order equality on
   file/name/line, async agreement) and pin every
   kind, subject and shape, per-domain splits and
   depths.  Nothing here runs a test; live replay
   of the 424 stays with the differential loop.

   Reuse: ococ has no codex live-test surface;
   nothing carried verbatim per lion criterion, no
   link to ocaml_opencode_lib.  New-write share:
   100% (helper mut data is upstream semantics
   copied 1:1; head names and counts only, no
   fixture values). *)

type helper_mut_kind =
  | Let_mut
  | Tuple_pattern_mut
  | Variant_pattern_mut
  | For_pattern_mut
  | Struct_pattern_mut
  | Mut_borrow
  | Mut_borrow_type
  | Mut_raw_pointer

type helper_mut_domain =
  | Doctor_helper
  | Integration_helper
  | Exec_helper
  | Support_helper

type live_helper_mut_case = {
  hmut_file : string;
  hmut_name : string;
  hmut_line : int;
  hmut_async : bool;
  hmut_entries :
    (helper_mut_kind * string * string * int) list;
      (* kind, bound name / target head, detail,
         brace depth, in body order *)
}

let hmut file name line async_ entries =
  {
    hmut_file = file;
    hmut_name = name;
    hmut_line = line;
    hmut_async = async_;
    hmut_entries = entries;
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

let live_helper_mut_cases =
  [


    (* cli/tests/app_server.rs *)
    hmut "cli/tests/app_server.rs" "codex_command" 14 false
      [(Let_mut, "cmd", "plain+rhs:assert_cmd::Command::new", 0)];

    (* cli/tests/app_server_daemon/package.rs *)
    hmut "cli/tests/app_server_daemon/package.rs" "packaged_daemon_launch" 21 false
      [(Let_mut, "daemon", "plain+rhs:TestDaemon::new", 0)];

    (* cli/tests/app_server_daemon/support.rs *)
    hmut "cli/tests/app_server_daemon/support.rs" "new" 24 false
      [];
    hmut "cli/tests/app_server_daemon/support.rs" "command" 75 false
      [(Let_mut, "command", "plain+rhs:Command::new", 0)];
    hmut "cli/tests/app_server_daemon/support.rs" "lifecycle" 81 false
      [];
    hmut "cli/tests/app_server_daemon/support.rs" "pid" 94 false
      [];
    hmut "cli/tests/app_server_daemon/support.rs" "drop" 104 false
      [(Variant_pattern_mut, "child", "if-let:Some+rhs:self.unmanaged.take", 0)];
    hmut "cli/tests/app_server_daemon/support.rs" "signal" 116 false
      [];
    hmut "cli/tests/app_server_daemon/support.rs" "wait_for_exit" 126 false
      [];

    (* cli/tests/app_server_daemon_windows.rs *)
    hmut "cli/tests/app_server_daemon_windows.rs" "drop" 56 false
      [];

    (* cli/tests/cloud_config.rs *)
    hmut "cli/tests/cloud_config.rs" "for_backend" 59 true
      [];
    hmut "cli/tests/cloud_config.rs" "new" 105 true
      [];
    hmut "cli/tests/cloud_config.rs" "command" 142 false
      [(Let_mut, "command", "plain+rhs:Command::new", 0)];
    hmut "cli/tests/cloud_config.rs" "output" 160 true
      [];
    hmut "cli/tests/cloud_config.rs" "assert_user_config_unchanged" 173 false
      [];
    hmut "cli/tests/cloud_config.rs" "mock_startup_bundle" 475 true
      [];
    hmut "cli/tests/cloud_config.rs" "successful_json" 535 true
      [];
    hmut "cli/tests/cloud_config.rs" "check_registration" 764 true
      [(Let_mut, "command", "plain+rhs:fixture.command", 0)];

    (* cli/tests/common/remote_exec.rs *)
    hmut "cli/tests/common/remote_exec.rs" "start" 38 true
      [];
    hmut "cli/tests/common/remote_exec.rs" "caller_command" 109 false
      [(Let_mut, "command", "plain+rhs:Command::new", 0)];

    (* cli/tests/daemon_startup.rs *)
    hmut "cli/tests/daemon_startup.rs" "check_terminal_resume_procfs" 16 false
      [];
    hmut "cli/tests/daemon_startup.rs" "daemon_startup" 241 true
      [(Let_mut, "env", "plain+rhs:std::env::vars", 0); (Let_mut, "args", "plain+rhs:vec!", 0); (Let_mut, "steps", "annot+rhs:VecDeque::new", 0); (Let_mut, "existing_daemon", "plain+rhs:if", 1); (Let_mut, "stdout", "plain+rhs:spawned", 1); (Let_mut, "output", "plain+rhs:String::new", 1); (Let_mut, "initial_agents_screen", "plain+rhs:String::new", 1); (Let_mut, "screen", "plain+rhs:vt100::Parser::new", 1); (Let_mut, "queries", "annot+rhs:vec!", 1); (Mut_borrow, "queries", "ctx:for-iter", 3)];

    (* cli/tests/debug_clear_memories.rs *)
    hmut "cli/tests/debug_clear_memories.rs" "codex_command" 9 false
      [(Let_mut, "cmd", "plain+rhs:assert_cmd::Command::new", 0)];

    (* cli/tests/debug_models.rs *)
    hmut "cli/tests/debug_models.rs" "codex_command" 6 false
      [(Let_mut, "cmd", "plain+rhs:assert_cmd::Command::new", 0)];

    (* cli/tests/doctor_enterprise_network.rs *)
    hmut "cli/tests/doctor_enterprise_network.rs" "local_provider" 24 true
      [];
    hmut "cli/tests/doctor_enterprise_network.rs" "local_command" 46 false
      [(Let_mut, "command", "plain+rhs:Command::new", 0)];
    hmut "cli/tests/doctor_enterprise_network.rs" "doctor_report" 454 false
      [];

    (* cli/tests/doctor_path_safety.rs *)
    hmut "cli/tests/doctor_path_safety.rs" "new" 36 false
      [];
    hmut "cli/tests/doctor_path_safety.rs" "command" 118 false
      [(Let_mut, "command", "plain+rhs:assert_cmd::Command::new", 0)];

    (* cli/tests/exec_server.rs *)
    hmut "cli/tests/exec_server.rs" "codex_command" 64 false
      [(Let_mut, "cmd", "plain+rhs:assert_cmd::Command::new", 0)];
    hmut "cli/tests/exec_server.rs" "assert_pat_registry_reload" 219 true
      [(Tuple_pattern_mut, "credential_change_rx", "tuple:second+rhs:tokio::sync::mpsc::unbounded_channel", 0); (Let_mut, "command", "plain+rhs:tokio::process::Command::new", 0)];
    hmut "cli/tests/exec_server.rs" "accept_parent_lifetime_websocket" 1041 true
      [];
    hmut "cli/tests/exec_server.rs" "registered_parent_lifetime_executor_public_key" 1054 true
      [];
    hmut "cli/tests/exec_server.rs" "proxy_parent_lifetime_relay" 1069 true
      [];
    hmut "cli/tests/exec_server.rs" "send_json_line" 1241 true
      [(Let_mut, "encoded", "plain+rhs:serde_json::to_vec", 0)];
    hmut "cli/tests/exec_server.rs" "wait_for_response" 1300 true
      [(Let_mut, "line", "plain+rhs:String::new", 1); (Mut_borrow, "line", "ctx:call-arg", 1)];
    hmut "cli/tests/exec_server.rs" "assert_metric_point" 1320 false
      [];

    (* cli/tests/features.rs *)
    hmut "cli/tests/features.rs" "codex_command" 22 false
      [(Let_mut, "cmd", "plain+rhs:assert_cmd::Command::new", 0)];

    (* cli/tests/login.rs *)
    hmut "cli/tests/login.rs" "codex_command" 33 false
      [(Let_mut, "cmd", "plain+rhs:assert_cmd::Command::new", 0)];
    hmut "cli/tests/login.rs" "workload_identity_command" 39 false
      [(Let_mut, "command", "plain+rhs:codex_command", 0)];
    hmut "cli/tests/login.rs" "write_file_auth_config" 51 false
      [];
    hmut "cli/tests/login.rs" "read_auth_json" 59 false
      [];

    (* cli/tests/marketplace_add.rs *)
    hmut "cli/tests/marketplace_add.rs" "codex_command" 11 false
      [(Let_mut, "cmd", "plain+rhs:assert_cmd::Command::new", 0)];
    hmut "cli/tests/marketplace_add.rs" "write_marketplace_source" 17 false
      [];

    (* cli/tests/marketplace_remove.rs *)
    hmut "cli/tests/marketplace_remove.rs" "codex_command" 12 false
      [(Let_mut, "cmd", "plain+rhs:assert_cmd::Command::new", 0)];
    hmut "cli/tests/marketplace_remove.rs" "configured_marketplace_update" 18 false
      [];
    hmut "cli/tests/marketplace_remove.rs" "write_installed_marketplace" 27 false
      [];

    (* cli/tests/marketplace_upgrade.rs *)
    hmut "cli/tests/marketplace_upgrade.rs" "codex_command" 10 false
      [(Let_mut, "cmd", "plain+rhs:assert_cmd::Command::new", 0)];

    (* cli/tests/mcp_add_remove.rs *)
    hmut "cli/tests/mcp_add_remove.rs" "codex_command" 17 false
      [(Let_mut, "cmd", "plain+rhs:assert_cmd::Command::new", 0)];

    (* cli/tests/mcp_list.rs *)
    hmut "cli/tests/mcp_list.rs" "codex_command" 32 false
      [(Let_mut, "cmd", "plain+rhs:assert_cmd::Command::new", 0)];
    hmut "cli/tests/mcp_list.rs" "configure_http_oauth_server" 38 true
      [(Let_mut, "servers", "plain+rhs:load_global_mcp_servers", 0)];

    (* cli/tests/mcp_login.rs *)
    hmut "cli/tests/mcp_login.rs" "new" 41 true
      [];
    hmut "cli/tests/mcp_login.rs" "with_scopes" 45 true
      [];
    hmut "cli/tests/mcp_login.rs" "mount_oauth" 75 true
      [];
    hmut "cli/tests/mcp_login.rs" "mount_resource_metadata" 112 true
      [(Let_mut, "challenge", "plain+rhs:format!", 0)];
    hmut "cli/tests/mcp_login.rs" "start" 136 true
      [(Let_mut, "child", "plain+rhs:Command::new", 0); (Let_mut, "stdout", "plain+rhs:BufReader::new", 0); (Let_mut, "transcript", "plain+rhs:String::new", 0); (Mut_borrow, "stdout", "ctx:call-arg", 0); (Mut_borrow, "transcript", "ctx:call-arg", 0); (Let_mut, "stderr", "plain+rhs:String::new", 2); (Mut_borrow, "stderr", "ctx:call-arg", 3)];
    hmut "cli/tests/mcp_login.rs" "read_authorization_url" 173 true
      [(Let_mut, "line", "plain+rhs:String::new", 2); (Mut_borrow, "line", "ctx:call-arg", 2)];
    hmut "cli/tests/mcp_login.rs" "callback" 201 false
      [(Let_mut, "callback", "plain+rhs:Url::parse", 0)];
    hmut "cli/tests/mcp_login.rs" "finish" 212 true
      [(Tuple_pattern_mut, "output", "tuple:first+rhs:timeout", 0); (Mut_borrow, "self.transcript", "ctx:call-arg", 1)];
    hmut "cli/tests/mcp_login.rs" "assert_no_browser_exchanges_pasted_callback_and_saves_credentials" 332 true
      [(Let_mut, "login", "plain+rhs:fixture.start", 0); (Let_mut, "exchange", "annot+rhs:url::form_urlencoded::parse", 0); (Let_mut, "expected_exchange", "plain+rhs:BTreeMap::from", 0)];

    (* cli/tests/plugin_cli.rs *)
    hmut "cli/tests/plugin_cli.rs" "marketplace_list_row" 38 false
      [];
    hmut "cli/tests/plugin_cli.rs" "codex_command" 46 false
      [(Let_mut, "cmd", "plain+rhs:assert_cmd::Command::new", 0)];
    hmut "cli/tests/plugin_cli.rs" "codex_command_in" 53 false
      [(Let_mut, "cmd", "plain+rhs:codex_command", 0)];
    hmut "cli/tests/plugin_cli.rs" "configured_local_marketplace" 59 false
      [];
    hmut "cli/tests/plugin_cli.rs" "write_plugins_enabled_config" 68 false
      [];
    hmut "cli/tests/plugin_cli.rs" "write_marketplace_source_with_manifest" 78 false
      [];
    hmut "cli/tests/plugin_cli.rs" "write_marketplace_source" 99 false
      [];
    hmut "cli/tests/plugin_cli.rs" "write_marketplace_source_with_explicit_empty_products" 117 false
      [];
    hmut "cli/tests/plugin_cli.rs" "setup_local_marketplace" 138 false
      [];
    hmut "cli/tests/plugin_cli.rs" "setup_unconfigured_local_marketplace" 152 false
      [];
    hmut "cli/tests/plugin_cli.rs" "setup_local_marketplace_with_explicit_empty_products" 160 false
      [];
    hmut "cli/tests/plugin_cli.rs" "setup_configured_marketplace_without_manifest" 174 false
      [];
    hmut "cli/tests/plugin_cli.rs" "setup_configured_marketplace_with_malformed_manifest" 187 false
      [];
    hmut "cli/tests/plugin_cli.rs" "setup_local_marketplace_with_implicit_system_roots" 209 false
      [];
    hmut "cli/tests/plugin_cli.rs" "setup_custom_marketplace_under_implicit_system_root" 244 false
      [];
    hmut "cli/tests/plugin_cli.rs" "remove_installed_plugin_config" 264 false
      [(Let_mut, "rewritten", "plain+rhs:Vec::new", 0); (Let_mut, "skipping", "plain+rhs:false", 0)];
    hmut "cli/tests/plugin_cli.rs" "setup_configured_local_marketplace_with_missing_source" 288 false
      [];
    hmut "cli/tests/plugin_cli.rs" "setup_configured_local_marketplace_with_invalid_name" 302 false
      [];
    hmut "cli/tests/plugin_cli.rs" "assert_configured_marketplace_snapshot_failure" 317 false
      [];
    hmut "cli/tests/plugin_cli.rs" "assert_marketplace_failure" 332 false
      [];
    hmut "cli/tests/plugin_cli.rs" "assert_plugin_list_succeeds_when_stdout_closes_early" 654 true
      [(Let_mut, "child", "plain+rhs:Command::new", 0); (Let_mut, "stdout", "plain+rhs:child.stdout.take", 0); (Let_mut, "prefix", "plain+rhs:array", 0); (Mut_borrow, "prefix", "ctx:call-arg", 0)];
    hmut "cli/tests/plugin_cli.rs" "sample_remote_plugin_bundle" 1194 false
      [(Let_mut, "archive", "plain+rhs:tar::Builder::new", 0); (Let_mut, "header", "plain+rhs:tar::Header::new_gnu", 1); (Mut_borrow, "header", "ctx:call-arg", 1)];
    hmut "cli/tests/plugin_cli.rs" "new" 1222 true
      [];
    hmut "cli/tests/plugin_cli.rs" "write_local_curated_marketplace" 1262 false
      [(Let_mut, "manifest", "plain+rhs:json!", 0)];
    hmut "cli/tests/plugin_cli.rs" "run" 1295 true
      [];
    hmut "cli/tests/plugin_cli.rs" "success" 1309 true
      [];
    hmut "cli/tests/plugin_cli.rs" "expected_remote_installation" 1320 false
      [];

    (* cli/tests/queue.rs *)
    hmut "cli/tests/queue.rs" "socket_test_home" 31 false
      [];
    hmut "cli/tests/queue.rs" "respond_to_queue_request" 40 true
      [(Let_mut, "websocket", "plain+rhs:accept_async", 0); (For_pattern_mut, "reply", "tuple:second+rhs:array", 1)];
    hmut "cli/tests/queue.rs" "run_remote_queue_command" 225 true
      [];
    hmut "cli/tests/queue.rs" "wait_for_socket" 273 true
      [];
    hmut "cli/tests/queue.rs" "assert_queue_rejects_daemon_bypass" 991 true
      [(Let_mut, "command", "plain+rhs:tokio::process::Command::new", 0)];

    (* cli/tests/rollout_trace.rs *)
    hmut "cli/tests/rollout_trace.rs" "reduce_with_recording_binary" 333 true
      [];

    (* cli/tests/sandbox_cloud_config.rs *)
    hmut "cli/tests/sandbox_cloud_config.rs" "run_cloud_sandbox" 253 true
      [];
    hmut "cli/tests/sandbox_cloud_config.rs" "run_cloud_sandbox_command" 271 true
      [(Let_mut, "cli", "plain+rhs:Command::new", 0); (Mut_borrow, "cli", "ctx:call-arg", 0)];

    (* cli/tests/sandbox_network_proxy.rs *)
    hmut "cli/tests/sandbox_network_proxy.rs" "sandbox_unavailable" 18 false
      [];

    (* cli/tests/sandbox_tty.rs *)
    hmut "cli/tests/sandbox_tty.rs" "run_probe" 93 true
      [(Struct_pattern_mut, "stdout_rx", "field+rhs:spawn_pty_process", 1); (Let_mut, "output", "plain+rhs:Vec::new", 0); (Let_mut, "sent_input", "plain+rhs:false", 0)];

    (* cli/tests/shared_sandbox_launcher.rs *)
    hmut "cli/tests/shared_sandbox_launcher.rs" "sandbox_available" 29 false
      [];
    hmut "cli/tests/shared_sandbox_launcher.rs" "sandbox_available" 46 false
      [];
    hmut "cli/tests/shared_sandbox_launcher.rs" "spawn_launcher" 95 false
      [];
    hmut "cli/tests/shared_sandbox_launcher.rs" "start_launcher" 111 true
      [(Let_mut, "child", "plain+rhs:spawn_launcher", 0); (Let_mut, "output", "plain+rhs:BufReader::new", 0); (Mut_borrow, "output", "ctx:call-arg", 0)];
    hmut "cli/tests/shared_sandbox_launcher.rs" "next_event" 120 true
      [];
    hmut "cli/tests/shared_sandbox_launcher.rs" "stop_launcher" 160 true
      [];

    (* cli/tests/update.rs *)
    hmut "cli/tests/update.rs" "codex_command" 6 false
      [(Let_mut, "cmd", "plain+rhs:assert_cmd::Command::new", 0)];

    (* cli/tests/worktree.rs *)
    hmut "cli/tests/worktree.rs" "git" 20 false
      [];
    hmut "cli/tests/worktree.rs" "feed" 44 false
      [(Let_mut, "replies", "plain+rhs:Vec::new", 0)];
    hmut "cli/tests/worktree.rs" "rejected_start" 77 true
      [(Let_mut, "stdout", "plain+rhs:spawned", 0); (Let_mut, "exit", "plain+rhs:spawned", 0); (Let_mut, "output", "plain+rhs:String::new", 0); (Let_mut, "queries", "plain+rhs:TerminalQueries::default", 0); (Mut_borrow, "exit", "ctx:select-arm", 3)];
    hmut "cli/tests/worktree.rs" "worktree_start_and_fork" 151 true
      [(Let_mut, "env", "annot+rhs:std::env::vars", 0); (Let_mut, "daemon_stop", "plain+rhs:Command::new", 1); (Let_mut, "owner", "plain+rhs:None", 0); (Let_mut, "previous", "annot+rhs:Vec::new", 0); (Tuple_pattern_mut, "metric_rx", "tuple:second+rhs:tokio::sync::mpsc::unbounded_channel", 1); (Tuple_pattern_mut, "rx", "tuple:second+rhs:tokio::sync::mpsc::unbounded_channel", 1); (Let_mut, "args", "plain+rhs:worktree_args.clone", 1); (Let_mut, "fork", "plain+rhs:worktree_args.clone", 3); (Let_mut, "isolated", "plain+rhs:env.clone", 3); (Let_mut, "untrusted_args", "plain+rhs:args.clone", 2); (Let_mut, "client_env", "plain+rhs:env.clone", 1); (Let_mut, "stdout", "plain+rhs:spawned", 1); (Let_mut, "output", "plain+rhs:String::new", 1); (Let_mut, "queries", "plain+rhs:TerminalQueries::default", 1); (Let_mut, "expected_tags", "plain+rhs:HashMap::from", 2); (Let_mut, "expected", "plain+rhs:expected_tags.clone", 3)];
    hmut "cli/tests/worktree.rs" "drop" 279 false
      [];

    (* exec/tests/event_processor_with_json_output.rs *)
    hmut "exec/tests/event_processor_with_json_output.rs" "final_answer_events" 1596 false
      [];
    hmut "exec/tests/event_processor_with_json_output.rs" "check_streamed_final_message" 1831 false
      [(Let_mut, "processor", "plain+rhs:EventProcessorWithJsonOutput::new", 0)];

    (* exec/tests/suite/approval_policy.rs *)
    hmut "exec/tests/suite/approval_policy.rs" "run_exec_with_config" 7 true
      [(Let_mut, "cmd", "plain+rhs:test.cmd_with_server", 0)];
    hmut "exec/tests/suite/approval_policy.rs" "run_exec_with_auto_review_config" 34 true
      [];

    (* exec/tests/suite/completion_backfill_tests.rs *)
    hmut "exec/tests/suite/completion_backfill_tests.rs" "body_contains" 17 false
      [];

    (* exec/tests/suite/daybreak.rs *)
    hmut "exec/tests/suite/daybreak.rs" "started_thread" 9 false
      [];
    hmut "exec/tests/suite/daybreak.rs" "configured_daybreak_exec" 225 true
      [];

    (* exec/tests/suite/ephemeral.rs *)
    hmut "exec/tests/suite/ephemeral.rs" "exec_sse_response" 10 false
      [];
    hmut "exec/tests/suite/ephemeral.rs" "session_rollout_count" 18 false
      [];

    (* exec/tests/suite/resume.rs *)
    hmut "exec/tests/suite/resume.rs" "find_session_file_containing_marker" 20 false
      [(Let_mut, "lines", "plain+rhs:content.lines", 1)];
    hmut "exec/tests/suite/resume.rs" "extract_conversation_id" 68 false
      [(Let_mut, "lines", "plain+rhs:content.lines", 0)];
    hmut "exec/tests/suite/resume.rs" "last_user_image_count" 80 false
      [(Let_mut, "last_count", "plain+rhs:0", 0)];
    hmut "exec/tests/suite/resume.rs" "exec_sse_response" 113 false
      [];
    hmut "exec/tests/suite/resume.rs" "mount_exec_responses" 123 true
      [];

    (* exec/tests/suite/sandbox.rs *)
    hmut "exec/tests/suite/sandbox.rs" "spawn_command_under_sandbox" 15 true
      [(Let_mut, "child", "plain+rhs:tokio::process::Command::new", 0)];
    hmut "exec/tests/suite/sandbox.rs" "linux_sandbox_test_env" 101 true
      [];
    hmut "exec/tests/suite/sandbox.rs" "can_apply_linux_sandbox_policy" 124 true
      [(Variant_pattern_mut, "child", "let-else:Ok+rhs:spawn_result", 0)];
    hmut "exec/tests/suite/sandbox.rs" "unix_sock_body" 419 false
      [(Let_mut, "fds", "plain+rhs:array", 1); (Let_mut, "buf", "plain+rhs:array", 1); (Mut_raw_pointer, "libc::c_void", "cast:as", 1); (Let_mut, "sfds", "plain+rhs:array", 1); (Let_mut, "b2", "plain+rhs:array", 1); (Mut_raw_pointer, "libc::c_void", "cast:as", 1)];
    hmut "exec/tests/suite/sandbox.rs" "run_code_under_sandbox" 505 true
      [(Let_mut, "cmds", "plain+rhs:vec!", 1); (Let_mut, "stdio_policy", "plain+rhs:StdioPolicy::RedirectForShellTool", 1); (Let_mut, "child", "plain+rhs:spawn_command_under_sandbox", 1)];

    (* exec/tests/suite/seatbelt.rs *)
    hmut "exec/tests/suite/seatbelt.rs" "workspace_fixture" 122 false
      [];
    hmut "exec/tests/suite/seatbelt.rs" "permission_profile" 133 false
      [(Let_mut, "file_system_policy", "plain+rhs:FileSystemSandboxPolicy::read_only", 0)];
    hmut "exec/tests/suite/seatbelt.rs" "denied_glob_profile" 154 false
      [];
    hmut "exec/tests/suite/seatbelt.rs" "run_sandboxed_command" 164 true
      [];
    hmut "exec/tests/suite/seatbelt.rs" "run_path_command" 184 true
      [];
    hmut "exec/tests/suite/seatbelt.rs" "assert_denied_read" 198 true
      [];
    hmut "exec/tests/suite/seatbelt.rs" "assert_file_contents" 212 false
      [];
    hmut "exec/tests/suite/seatbelt.rs" "run_shell_command" 216 true
      [];
    hmut "exec/tests/suite/seatbelt.rs" "run_after_policy_applied" 236 true
      [(Let_mut, "command", "plain+rhs:vec!", 0)];

    (* exec/tests/suite/server_error_exit.rs *)
    hmut "exec/tests/suite/server_error_exit.rs" "command" 33 false
      [(Let_mut, "cli", "plain+rhs:tokio::process::Command::new", 0)];
    hmut "exec/tests/suite/server_error_exit.rs" "check_sigterm_cleanup" 102 true
      [(Let_mut, "ready", "plain+rhs:tokio::net::unix::pipe::OpenOptions::new", 0); (Let_mut, "cli", "plain+rhs:pipe.command", 0); (Let_mut, "cli", "plain+rhs:cli.arg", 0); (Mut_borrow_type, "dyn", "annot:let", 0); (Mut_borrow, "array", "ctx:call-arg", 0); (Mut_borrow, "array", "ctx:call-arg", 0)];

    (* exec/tests/suite/worktree.rs *)
    hmut "exec/tests/suite/worktree.rs" "git" 24 false
      [];
    hmut "exec/tests/suite/worktree.rs" "started_thread" 43 false
      [];
  ]

let live_helper_mut_case_count =
  List.length live_helper_mut_cases

let key file name line =
  file ^ "\t" ^ name ^ "\t" ^ string_of_int line

let row_keys =
  List.sort String.compare
    (List.map
       (fun c -> key c.hmut_file c.hmut_name c.hmut_line)
       live_helper_mut_cases)

let all_entries =
  List.concat_map (fun c -> c.hmut_entries)
    live_helper_mut_cases

let kind_count kind =
  List.length
    (List.filter (fun (k, _, _, _) -> k = kind)
       all_entries)

let kind_cases kind =
  List.length
    (List.filter
       (fun c ->
         List.exists (fun (k, _, _, _) -> k = kind)
           c.hmut_entries)
       live_helper_mut_cases)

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
      + if domain_of_file c.hmut_file = domain then
          List.length c.hmut_entries
        else 0)
    0 live_helper_mut_cases

let domain_kind_count domain kind =
  List.fold_left
    (fun acc c ->
      acc
      + if domain_of_file c.hmut_file = domain then
          List.length
            (List.filter
               (fun (k, _, _, _) -> k = kind)
               c.hmut_entries)
        else 0)
    0 live_helper_mut_cases

let domain_rows domain =
  List.length
    (List.filter
       (fun c -> domain_of_file c.hmut_file = domain)
       live_helper_mut_cases)

let domain_cases_with_entries domain =
  List.length
    (List.filter
       (fun c ->
         domain_of_file c.hmut_file = domain
         && c.hmut_entries <> [])
       live_helper_mut_cases)

let cases_with_kind_count n =
  List.length
    (List.filter
       (fun c ->
         List.length
           (List.sort_uniq compare
              (List.map (fun (k, _, _, _) -> k)
                 c.hmut_entries))
         = n)
       live_helper_mut_cases)

let entries_of_async async_ =
  List.fold_left
    (fun acc c ->
      acc
      + if c.hmut_async = async_ then
          List.length c.hmut_entries
        else 0)
    0 live_helper_mut_cases

let max_entries =
  List.fold_left
    (fun acc c -> max acc (List.length c.hmut_entries))
    0 live_helper_mut_cases

let depth_count n =
  List.length
    (List.filter (fun (_, _, _, d) -> d = n)
       all_entries)




let live_helper_mut_goldens_check () =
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
  let round66_keys =
    List.sort String.compare
      (List.map
         (fun c ->
           let open
             Codex_cli_live_test_helper_self_surface
           in
           key c.hself_file c.hself_name c.hself_line)
         Codex_cli_live_test_helper_self_surface
         .live_helper_self_cases)
  in
  [
    ( "141 helper rows, set equals round-20 Helper_fn \
       registry and round-66 rows",
      live_helper_mut_case_count = 141
      && row_keys = registry_keys
      && row_keys = round66_keys );
    ( "row order and async flags agree with round 66, \
       55 async",
      List.length
        (List.filter (fun c -> c.hmut_async)
           live_helper_mut_cases)
      = 55
      && List.for_all2
           (fun c d ->
             let open
               Codex_cli_live_test_helper_self_surface
             in
             c.hmut_file = d.hself_file
             && c.hmut_name = d.hself_name
             && c.hmut_line = d.hself_line
             && c.hmut_async = d.hself_async)
           live_helper_mut_cases
           Codex_cli_live_test_helper_self_surface
           .live_helper_self_cases );
    ( "123 entries in 59 helpers, 82 spelling none",
      List.length all_entries = 123
      && List.length
           (List.filter
              (fun c -> c.hmut_entries <> [])
              live_helper_mut_cases)
         = 59 );
    ( "async 81 against sync 42 entries, 25 async and \
       34 sync helpers carrying",
      entries_of_async true = 81
      && entries_of_async false = 42
      && List.length
           (List.filter
              (fun c -> c.hmut_async && c.hmut_entries <> [])
              live_helper_mut_cases)
         = 25
      && List.length
           (List.filter
              (fun c ->
                (not c.hmut_async) && c.hmut_entries <> [])
              live_helper_mut_cases)
         = 34 );
    ( "93 integration, 25 exec, 3 support, 2 doctor \
       entries",
      domain_entries Integration_helper = 93
      && domain_entries Exec_helper = 25
      && domain_entries Support_helper = 3
      && domain_entries Doctor_helper = 2 );
    ( "95/32/5/9 rows, 41/13/2/3 carrying entries by \
       domain",
      domain_rows Integration_helper = 95
      && domain_rows Exec_helper = 32
      && domain_rows Doctor_helper = 5
      && domain_rows Support_helper = 9
      && domain_cases_with_entries Integration_helper
         = 41
      && domain_cases_with_entries Exec_helper = 13
      && domain_cases_with_entries Doctor_helper = 2
      && domain_cases_with_entries Support_helper = 3 );
    ( "39 files define helpers, 32 carry entries",
      distinct
        (List.map (fun c -> c.hmut_file)
           live_helper_mut_cases)
      = 39
      && distinct
           (List.map (fun c -> c.hmut_file)
              (List.filter
                 (fun c -> c.hmut_entries <> [])
                 live_helper_mut_cases))
         = 32 );
    ( "max 16 entries, worktree fork and daemon \
       startup hold 26 of 123",
      max_entries = 16
      && List.fold_left
           (fun acc c ->
             acc
             + if
                 c.hmut_name = "worktree_start_and_fork"
                 || c.hmut_name = "daemon_startup"
               then List.length c.hmut_entries
               else 0)
           0 live_helper_mut_cases
         = 26 );
    ( "Let_mut 98 in 56, Mut_borrow 14 in 11",
      kind_count Let_mut = 98
      && kind_cases Let_mut = 56
      && kind_count Mut_borrow = 14
      && kind_cases Mut_borrow = 11 );
    ( "tuple pattern 4, variant and raw pointer 2 \
       each, for struct and borrow type 1 each",
      kind_count Tuple_pattern_mut = 4
      && kind_count Variant_pattern_mut = 2
      && kind_count Mut_raw_pointer = 2
      && kind_count For_pattern_mut = 1
      && kind_count Struct_pattern_mut = 1
      && kind_count Mut_borrow_type = 1 );
    ( "subjects cmd 15, command 10, child and output \
       7 each",
      subject_count "cmd" = 15
      && subject_count "command" = 10
      && subject_count "child" = 7
      && subject_count "output" = 7
      && subject_count "stdout" = 6
      && subject_count "cli" = 5 );
    ( "plain let-mut 93 against annotated 5",
      subject_contains_count "cmd" = 16
      && List.length
           (List.filter
              (fun (_, _, d, _) ->
                String.length d >= 6
                && String.sub d 0 6 = "annot+")
              all_entries)
         = 5
      && List.length
           (List.filter
              (fun (_, _, d, _) ->
                String.length d >= 6
                && String.sub d 0 6 = "plain+")
              all_entries)
         = 93 );
    ( "rhs heads assert_cmd Command 14, Command and \
       String 8 each, array 5",
      detail_count "plain+rhs:assert_cmd::Command::new"
      = 14
      && detail_count "plain+rhs:Command::new" = 8
      && detail_count "plain+rhs:String::new" = 8
      && detail_count "plain+rhs:array" = 5
      && detail_count
           "plain+rhs:tokio::process::Command::new"
         = 4 );
    ( "borrow contexts call-arg 12, for-iter and \
       select-arm 1 each",
      detail_count "ctx:call-arg" = 12
      && detail_count "ctx:for-iter" = 1
      && detail_count "ctx:select-arm" = 1
      && subject_count "self.transcript" = 1
      && subject_count "array" = 2 );
    ( "channel receivers second 3, timeout output \
       first 1",
      detail_count
        "tuple:second+rhs:tokio::sync::mpsc::unbounded_channel"
      = 3
      && detail_count "tuple:first+rhs:timeout" = 1
      && subject_count "rx" = 1
      && subject_count "metric_rx" = 1 );
    ( "variant child if-let Some and let-else Ok, \
       for reply, struct stdout_rx",
      detail_count "if-let:Some+rhs:self.unmanaged.take"
      = 1
      && detail_count "let-else:Ok+rhs:spawn_result" = 1
      && detail_count "tuple:second+rhs:array" = 1
      && detail_count "field+rhs:spawn_pty_process" = 1 );
    ( "lone dyn borrow type, two c_void raw casts",
      subject_count "dyn" = 1
      && detail_count "annot:let" = 1
      && subject_count "libc::c_void" = 2
      && detail_count "cast:as" = 2 );
    ( "63 distinct subjects, cmd 15 the mode; 61 \
       distinct details",
      distinct (List.map (fun (_, s, _, _) -> s)
                  all_entries)
      = 63
      && distinct (List.map (fun (_, _, d, _) -> d)
                     all_entries)
         = 61 );
    ( "one kind in 43 helpers, two in 15, three in \
       1, none in 82",
      cases_with_kind_count 1 = 43
      && cases_with_kind_count 2 = 15
      && cases_with_kind_count 3 = 1
      && cases_with_kind_count 0 = 82 );
    ( "doctor let-mut only; raw pointer and borrow \
       type exec only",
      domain_kind_count Doctor_helper Let_mut = 2
      && domain_kind_count Exec_helper Mut_raw_pointer
         = 2
      && domain_kind_count Exec_helper Mut_borrow_type
         = 1
      && domain_kind_count Integration_helper
           Tuple_pattern_mut
         = 4
      && domain_kind_count Support_helper
           Variant_pattern_mut
         = 1 );
    ( "binding mut 106 against borrow and pointer \
       mut 17 by kind split",
      kind_count Let_mut + kind_count Tuple_pattern_mut
      + kind_count Variant_pattern_mut
      + kind_count For_pattern_mut
      + kind_count Struct_pattern_mut
      = 106
      && kind_count Mut_borrow
         + kind_count Mut_borrow_type
         + kind_count Mut_raw_pointer
         = 17 );
    ( "brace depth 0/1/2/3 as 81/31/5/6, none deeper",
      depth_count 0 = 81
      && depth_count 1 = 31
      && depth_count 2 = 5
      && depth_count 3 = 6
      && depth_count 4 = 0 );
  ]
