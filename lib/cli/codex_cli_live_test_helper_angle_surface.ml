(* Cli completeness deepening round 63: live-test
   helper-body angle-bracket surface (2026-12-26;
   upstream 52baeae).

   Remaining untranscribed cli surface was 0; rounds
   20/22/24/26-62 transcribed the helper definitions,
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
   ampersand and exclamation surfaces, but no round
   registered the angle-bracket characters the 141
   helper fns themselves spell as one surface -- the
   turbofish opens round 48 counted from the type
   side, the ordering comparisons round 40 counted
   as operators and the fat-arrow halves round 57
   counted from the equals side.  This module
   transcribes that surface 1:1 per helper, in body
   order, over all 67 live-test .rs files (string/
   comment/raw-string aware, nested fn bodies
   excluded from their parent and counted in their
   own row, closure bodies included; the fn census
   reconciles exactly 565 = 424 cases + 141 helpers,
   the (file, name, line) row set and order equal
   the round-20 Helper_fn set and the round-62 rows
   exactly with async agreement): 195 entries in 26
   helpers, the other 115 spelling no angle bracket
   in-body.  Async-led: 16 of 55 async helpers carry
   164 entries against 10 of 86 sync carrying 31.
   Domains integration 164 entries in 16 helpers,
   exec 28/8, support 3/2, doctor 0/0; 39 files
   define helpers, 16 carry entries; max 76 in
   worktree_start_and_fork, then daemon_startup 32
   -- the two scenario helpers hold 108 of the 195.
   The subject is the callee head before a turbofish
   open, the type head before a generic open, the
   matching open's head for a generic close (stack
   pairing), the terminal pattern head before a fat
   arrow (literal-pattern for a string-literal arm)
   and the left-hand terminal head for a comparison;
   the detail is arg:<first argument head> for an
   open, next:<following token class> for a close
   or fat arrow and op:<operator>/rhs:<right-hand
   head> for a comparison; the int is the brace
   depth of the bracket inside the helper body (0
   at body top level; struct and json! braces count,
   so it is syntactic nesting, not block nesting
   alone).  Head names and counts only, no fixture
   values.

   - Turbofish_open_angle 35 in 10 helpers (31 async
     against 4 sync): collect 18, Ok 11, from_slice/
     parse/from_str 2 each -- five callees only;
     first argument _ 11 (the inferred collect/Ok
     targets), Vec 7, String 6, Value 3,
     serde_json/anyhow 2 each, std/u32/i64/Result
     1 each.
   - Generic_open_angle 31 in 11 helpers (26 async
     against 5 sync), the let-annotation type
     constructors: Vec 15, Result 6, BTreeMap 5,
     HashMap 4, VecDeque 1; first argument _ 19,
     String 4, tuple/Vec/HashMap/Value 2 each.
     Opens reconcile exactly: 35 turbofish plus 31
     generic = 66, every one closed in-body.
   - Generic_close_angle 66 in 16 helpers (57 async
     against 9 sync), stack-paired with the opens:
     collect 18, Vec 15, Ok 11, Result 6, BTreeMap
     5, HashMap 4, from_slice/parse/from_str 2
     each, VecDeque 1; what follows is open-paren
     34 (the turbofish call itself), equals 15 (the
     annotated binding), close-angle 15 (a nested
     generic closing inside its parent), comma and
     close-paren 1 each.  No close is ever followed
     by a question mark, dot or semicolon: a tried
     or chained value always goes through the call
     paren first.
   - Fat_arrow_angle 54 in 12 helpers (46 async
     against 8 sync), the match/select arm spine:
     subjects recv 7 (the select! channel arms),
     literal-pattern 5 (string-literal match arms),
     SlowReplacement 3, then Missing/Legacy/
     Disabled/Cached/Indexed/Unchanged/Logout/next/
     Err/JsonStdout/HumanStderr 2 each; what follows
     is open-brace 16, word:Some 6, comma 5 (the
     masked string-literal arm bodies), word:cli 4,
     macro:json 3, open-paren/macro:unreachable/
     word:None/literal/word:std 2 each.  One arm is
     not a match or select arm at all: the insta
     with_settings snapshot_path setting.
   - Comparison_angle 9 in 5 helpers (4 async
     against 5 sync), ordering almost absent as
     round 40 registered: op:>= 5 (sent/recvd/snt2/
     rcv2 >= literal:0 in unix_sock_body, elapsed
     >= Duration), op:> 2 (pid > literal:0, len >
     literal:1024), op:< 1 (now < deadline),
     op:<= 1 (abs_diff <= literal:60); no chained
     comparison, no shift, no float ordering.
   - 48 distinct subjects, collect 36 the mode
     (18 opens plus 18 closes), then Vec 30 and Ok
     24; 40 distinct details, next:open-paren 36
     the mode, then arg:_ 30.  Brace depth 0 holds
     47 entries, 1 holds 52, 2 holds 45, 3 holds
     18, 4 holds 10, 5 holds 12, 6 holds 3, 7
     none, 8 the deepest 8.  Kinds per helper: 10
     carry one (8 fat-arrow-only, 2 comparison-
     only), 9 two (5 generic open+close, 4
     turbofish+close), 4 three, 1 four, 2 all five
     (daemon_startup and worktree_start_and_fork),
     115 none.  Doctor spells no angle bracket at
     all; support holds one turbofish pair and the
     wait_for_exit poll comparison.

   Outside the taxonomy, counted here: the 141
   bodies spell 68 less-than and 127 greater-than
   characters outside strings and comments and
   every one is entered above -- 66 generic opens
   (35 turbofish, 31 plain) and 2 ordering
   less-thans; 66 generic closes, 54 fat-arrow
   halves and 7 ordering greater-thans.  No
   higher-ranked for<> bound, qualified <T as
   Trait> path, shift operator or return-arrow
   occurs in any helper body (the four minus signs
   are one subtraction and three negative JSON-RPC
   error codes).  Recheck of rounds 40/48/57/62
   against this extractor (registered, earlier
   rounds not rewritten): the row set, order and
   async flags reproduce round 62 exactly; the 35
   turbofish opens reproduce round 48's Turbofish
   entries entry for entry on callee head; the 9
   comparisons reproduce round 40's Less/Less_equal/
   Greater/Greater_equal entries (1/1/2/5) on
   subject and depth; the 54 fat arrows reproduce
   round 57's outside-taxonomy fat-arrow count.
   Extractor deviations found and fixed this round,
   each pinned by the goldens: the parse::<u32>
   close first read as a comparison until the
   generic stack was required to decide, the
   VecDeque<(&str, &[u8])> close first read as a
   comparison until a digit right-hand side was
   required for ordering, and the literal:60/
   literal:1024 right-hand sides first truncated
   to one digit.  The 漏登记 is the angle
   layer itself: 195 characters no round registered
   as a surface, in particular the 66 stack-paired
   closes and the 15 nested close-angle sequences.
   No production deviation found this round
   (test-only surface, no production cli code
   touched).  Goldens cross-check the row set
   against the round-20 Helper_fn registry and the
   round-62 rows (exact set and order equality on
   file/name/line, async agreement), the turbofish
   total and per-helper counts against the round-48
   registry and the comparison totals against round
   40's entries, and pin every kind, subject and
   shape, per-domain splits and depths.  Nothing
   here runs a test; live replay of the 424 stays
   with the differential loop.

   Reuse: ococ has no codex live-test surface;
   nothing carried verbatim per lion criterion, no
   link to ocaml_opencode_lib.  New-write share:
   100% (helper angle-bracket data is upstream
   semantics copied 1:1; head names and counts only,
   no fixture values). *)

type helper_angle_kind =
  | Turbofish_open_angle
  | Generic_open_angle
  | Generic_close_angle
  | Fat_arrow_angle
  | Comparison_angle

type helper_angle_domain =
  | Doctor_helper
  | Integration_helper
  | Exec_helper
  | Support_helper

type live_helper_angle_case = {
  hang_file : string;
  hang_name : string;
  hang_line : int;
  hang_async : bool;
  hang_entries :
    (helper_angle_kind * string * string * int) list;
      (* kind, callee/type/pattern/left-hand head,
         arg, next or op/rhs form, brace depth, in
         body order *)
}

let hang file name line async_ entries =
  {
    hang_file = file;
    hang_name = name;
    hang_line = line;
    hang_async = async_;
    hang_entries = entries;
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

let live_helper_angle_cases =
  [


    (* cli/tests/app_server.rs *)
    hang "cli/tests/app_server.rs" "codex_command" 14 false
      [];

    (* cli/tests/app_server_daemon/package.rs *)
    hang "cli/tests/app_server_daemon/package.rs" "packaged_daemon_launch" 21 false
      [(Fat_arrow_angle, "Missing", "next:open-paren", 1);
      (Fat_arrow_angle, "Legacy", "next:open-paren", 1);
      (Fat_arrow_angle, "Missing", "next:open-brace", 1);
      (Fat_arrow_angle, "Legacy", "next:word:Some", 1)];

    (* cli/tests/app_server_daemon/support.rs *)
    hang "cli/tests/app_server_daemon/support.rs" "new" 24 false
      [];
    hang "cli/tests/app_server_daemon/support.rs" "command" 75 false
      [];
    hang "cli/tests/app_server_daemon/support.rs" "lifecycle" 81 false
      [];
    hang "cli/tests/app_server_daemon/support.rs" "pid" 94 false
      [(Turbofish_open_angle, "from_slice", "arg:Value", 0);
      (Generic_close_angle, "from_slice", "next:open-paren", 0)];
    hang "cli/tests/app_server_daemon/support.rs" "drop" 104 false
      [];
    hang "cli/tests/app_server_daemon/support.rs" "signal" 116 false
      [];
    hang "cli/tests/app_server_daemon/support.rs" "wait_for_exit" 126 false
      [(Comparison_angle, "now", "op:</rhs:deadline", 1)];

    (* cli/tests/app_server_daemon_windows.rs *)
    hang "cli/tests/app_server_daemon_windows.rs" "drop" 56 false
      [];

    (* cli/tests/cloud_config.rs *)
    hang "cli/tests/cloud_config.rs" "for_backend" 59 true
      [];
    hang "cli/tests/cloud_config.rs" "new" 105 true
      [];
    hang "cli/tests/cloud_config.rs" "command" 142 false
      [];
    hang "cli/tests/cloud_config.rs" "output" 160 true
      [];
    hang "cli/tests/cloud_config.rs" "assert_user_config_unchanged" 173 false
      [];
    hang "cli/tests/cloud_config.rs" "mock_startup_bundle" 475 true
      [];
    hang "cli/tests/cloud_config.rs" "successful_json" 535 true
      [];
    hang "cli/tests/cloud_config.rs" "check_registration" 764 true
      [(Generic_open_angle, "Vec", "arg:_", 0);
      (Generic_close_angle, "Vec", "next:equals", 0)];

    (* cli/tests/common/remote_exec.rs *)
    hang "cli/tests/common/remote_exec.rs" "start" 38 true
      [];
    hang "cli/tests/common/remote_exec.rs" "caller_command" 109 false
      [];

    (* cli/tests/daemon_startup.rs *)
    hang "cli/tests/daemon_startup.rs" "check_terminal_resume_procfs" 16 false
      [];
    hang "cli/tests/daemon_startup.rs" "daemon_startup" 241 true
      [(Turbofish_open_angle, "collect", "arg:std", 0);
      (Generic_open_angle, "HashMap", "arg:_", 0);
      (Generic_close_angle, "HashMap", "next:close-angle", 0);
      (Generic_close_angle, "collect", "next:open-paren", 0);
      (Generic_open_angle, "VecDeque", "arg:tuple", 0);
      (Generic_close_angle, "VecDeque", "next:equals", 0);
      (Fat_arrow_angle, "literal-pattern", "next:comma", 3);
      (Fat_arrow_angle, "literal-pattern", "next:comma", 3);
      (Fat_arrow_angle, "literal-pattern", "next:comma", 3);
      (Fat_arrow_angle, "_", "next:macro:unreachable", 3);
      (Generic_open_angle, "Vec", "arg:tuple", 1);
      (Generic_close_angle, "Vec", "next:equals", 1);
      (Fat_arrow_angle, "recv", "next:word:bytes", 4);
      (Fat_arrow_angle, "is_some_and", "next:open-brace", 4);
      (Turbofish_open_angle, "collect", "arg:Vec", 5);
      (Generic_open_angle, "Vec", "arg:_", 5); (Generic_close_angle,
      "Vec", "next:close-angle", 5); (Generic_close_angle,
      "collect", "next:open-paren", 5); (Fat_arrow_angle,
      "snapshot_path", "next:word:snapshot", 6);
      (Turbofish_open_angle, "parse", "arg:u32", 8);
      (Generic_close_angle, "parse", "next:open-paren", 8);
      (Comparison_angle, "pid", "op:>/rhs:literal:0", 8);
      (Turbofish_open_angle, "parse", "arg:i64", 8);
      (Generic_close_angle, "parse", "next:open-paren", 8);
      (Comparison_angle, "abs_diff", "op:<=/rhs:literal:60", 8);
      (Turbofish_open_angle, "Ok", "arg:_", 4);
      (Generic_close_angle, "Ok", "next:open-paren", 4);
      (Turbofish_open_angle, "Ok", "arg:_", 1);
      (Generic_close_angle, "Ok", "next:open-paren", 1);
      (Fat_arrow_angle, "Disabled", "next:word:None", 2);
      (Fat_arrow_angle, "Cached", "next:word:Some", 2);
      (Fat_arrow_angle, "Indexed", "next:word:Some", 2)];

    (* cli/tests/debug_clear_memories.rs *)
    hang "cli/tests/debug_clear_memories.rs" "codex_command" 9 false
      [];

    (* cli/tests/debug_models.rs *)
    hang "cli/tests/debug_models.rs" "codex_command" 6 false
      [];

    (* cli/tests/doctor_enterprise_network.rs *)
    hang "cli/tests/doctor_enterprise_network.rs" "local_provider" 24 true
      [];
    hang "cli/tests/doctor_enterprise_network.rs" "local_command" 46 false
      [];
    hang "cli/tests/doctor_enterprise_network.rs" "doctor_report" 454 false
      [];

    (* cli/tests/doctor_path_safety.rs *)
    hang "cli/tests/doctor_path_safety.rs" "new" 36 false
      [];
    hang "cli/tests/doctor_path_safety.rs" "command" 118 false
      [];

    (* cli/tests/exec_server.rs *)
    hang "cli/tests/exec_server.rs" "codex_command" 64 false
      [];
    hang "cli/tests/exec_server.rs" "assert_pat_registry_reload" 219 true
      [(Fat_arrow_angle, "SlowReplacement", "next:comma", 2);
      (Fat_arrow_angle, "SwitchAccount", "next:comma", 2);
      (Fat_arrow_angle, "Unchanged", "next:macro:unreachable", 2);
      (Fat_arrow_angle, "SlowReplacement", "next:literal", 1);
      (Fat_arrow_angle, "Logout", "next:literal", 1);
      (Fat_arrow_angle, "SlowReplacement", "next:word:std", 2);
      (Fat_arrow_angle, "Logout", "next:word:std", 2);
      (Fat_arrow_angle, "Unchanged", "next:word:Ok", 2)];
    hang "cli/tests/exec_server.rs" "accept_parent_lifetime_websocket" 1041 true
      [];
    hang "cli/tests/exec_server.rs" "registered_parent_lifetime_executor_public_key" 1054 true
      [];
    hang "cli/tests/exec_server.rs" "proxy_parent_lifetime_relay" 1069 true
      [(Fat_arrow_angle, "next", "next:open-brace", 2);
      (Fat_arrow_angle, "next", "next:open-brace", 2)];
    hang "cli/tests/exec_server.rs" "send_json_line" 1241 true
      [];
    hang "cli/tests/exec_server.rs" "wait_for_response" 1300 true
      [];
    hang "cli/tests/exec_server.rs" "assert_metric_point" 1320 false
      [];

    (* cli/tests/features.rs *)
    hang "cli/tests/features.rs" "codex_command" 22 false
      [];

    (* cli/tests/login.rs *)
    hang "cli/tests/login.rs" "codex_command" 33 false
      [];
    hang "cli/tests/login.rs" "workload_identity_command" 39 false
      [];
    hang "cli/tests/login.rs" "write_file_auth_config" 51 false
      [];
    hang "cli/tests/login.rs" "read_auth_json" 59 false
      [];

    (* cli/tests/marketplace_add.rs *)
    hang "cli/tests/marketplace_add.rs" "codex_command" 11 false
      [];
    hang "cli/tests/marketplace_add.rs" "write_marketplace_source" 17 false
      [];

    (* cli/tests/marketplace_remove.rs *)
    hang "cli/tests/marketplace_remove.rs" "codex_command" 12 false
      [];
    hang "cli/tests/marketplace_remove.rs" "configured_marketplace_update" 18 false
      [];
    hang "cli/tests/marketplace_remove.rs" "write_installed_marketplace" 27 false
      [];

    (* cli/tests/marketplace_upgrade.rs *)
    hang "cli/tests/marketplace_upgrade.rs" "codex_command" 10 false
      [];

    (* cli/tests/mcp_add_remove.rs *)
    hang "cli/tests/mcp_add_remove.rs" "codex_command" 17 false
      [];

    (* cli/tests/mcp_list.rs *)
    hang "cli/tests/mcp_list.rs" "codex_command" 32 false
      [];
    hang "cli/tests/mcp_list.rs" "configure_http_oauth_server" 38 true
      [];

    (* cli/tests/mcp_login.rs *)
    hang "cli/tests/mcp_login.rs" "new" 41 true
      [];
    hang "cli/tests/mcp_login.rs" "with_scopes" 45 true
      [];
    hang "cli/tests/mcp_login.rs" "mount_oauth" 75 true
      [(Generic_open_angle, "BTreeMap", "arg:_", 1);
      (Generic_close_angle, "BTreeMap", "next:equals", 1)];
    hang "cli/tests/mcp_login.rs" "mount_resource_metadata" 112 true
      [];
    hang "cli/tests/mcp_login.rs" "start" 136 true
      [(Fat_arrow_angle, "Ok", "next:word:authorization_url", 1);
      (Fat_arrow_angle, "Err", "next:open-brace", 1)];
    hang "cli/tests/mcp_login.rs" "read_authorization_url" 173 true
      [];
    hang "cli/tests/mcp_login.rs" "callback" 201 false
      [(Generic_open_angle, "BTreeMap", "arg:_", 0);
      (Generic_close_angle, "BTreeMap", "next:equals", 0)];
    hang "cli/tests/mcp_login.rs" "finish" 212 true
      [];
    hang "cli/tests/mcp_login.rs" "assert_no_browser_exchanges_pasted_callback_and_saves_credentials" 332 true
      [(Generic_open_angle, "BTreeMap", "arg:_", 0);
      (Generic_close_angle, "BTreeMap", "next:equals", 0);
      (Generic_open_angle, "Vec", "arg:_", 0); (Generic_close_angle,
      "Vec", "next:equals", 0); (Generic_open_angle, "BTreeMap",
      "arg:_", 0); (Generic_close_angle, "BTreeMap", "next:equals",
      0); (Generic_open_angle, "BTreeMap", "arg:String", 0);
      (Generic_close_angle, "BTreeMap", "next:equals", 0);
      (Turbofish_open_angle, "collect", "arg:Vec", 0);
      (Generic_open_angle, "Vec", "arg:_", 0); (Generic_close_angle,
      "Vec", "next:close-angle", 0); (Generic_close_angle,
      "collect", "next:open-paren", 0)];

    (* cli/tests/plugin_cli.rs *)
    hang "cli/tests/plugin_cli.rs" "marketplace_list_row" 38 false
      [];
    hang "cli/tests/plugin_cli.rs" "codex_command" 46 false
      [];
    hang "cli/tests/plugin_cli.rs" "codex_command_in" 53 false
      [];
    hang "cli/tests/plugin_cli.rs" "configured_local_marketplace" 59 false
      [];
    hang "cli/tests/plugin_cli.rs" "write_plugins_enabled_config" 68 false
      [];
    hang "cli/tests/plugin_cli.rs" "write_marketplace_source_with_manifest" 78 false
      [];
    hang "cli/tests/plugin_cli.rs" "write_marketplace_source" 99 false
      [];
    hang "cli/tests/plugin_cli.rs" "write_marketplace_source_with_explicit_empty_products" 117 false
      [];
    hang "cli/tests/plugin_cli.rs" "setup_local_marketplace" 138 false
      [];
    hang "cli/tests/plugin_cli.rs" "setup_unconfigured_local_marketplace" 152 false
      [];
    hang "cli/tests/plugin_cli.rs" "setup_local_marketplace_with_explicit_empty_products" 160 false
      [];
    hang "cli/tests/plugin_cli.rs" "setup_configured_marketplace_without_manifest" 174 false
      [];
    hang "cli/tests/plugin_cli.rs" "setup_configured_marketplace_with_malformed_manifest" 187 false
      [];
    hang "cli/tests/plugin_cli.rs" "setup_local_marketplace_with_implicit_system_roots" 209 false
      [];
    hang "cli/tests/plugin_cli.rs" "setup_custom_marketplace_under_implicit_system_root" 244 false
      [];
    hang "cli/tests/plugin_cli.rs" "remove_installed_plugin_config" 264 false
      [];
    hang "cli/tests/plugin_cli.rs" "setup_configured_local_marketplace_with_missing_source" 288 false
      [];
    hang "cli/tests/plugin_cli.rs" "setup_configured_local_marketplace_with_invalid_name" 302 false
      [];
    hang "cli/tests/plugin_cli.rs" "assert_configured_marketplace_snapshot_failure" 317 false
      [];
    hang "cli/tests/plugin_cli.rs" "assert_marketplace_failure" 332 false
      [];
    hang "cli/tests/plugin_cli.rs" "assert_plugin_list_succeeds_when_stdout_closes_early" 654 true
      [(Turbofish_open_angle, "collect", "arg:Vec", 0);
      (Generic_open_angle, "Vec", "arg:_", 0); (Generic_close_angle,
      "Vec", "next:close-angle", 0); (Generic_close_angle,
      "collect", "next:open-paren", 0); (Comparison_angle, "len",
      "op:>/rhs:literal:1024", 0)];
    hang "cli/tests/plugin_cli.rs" "sample_remote_plugin_bundle" 1194 false
      [];
    hang "cli/tests/plugin_cli.rs" "new" 1222 true
      [];
    hang "cli/tests/plugin_cli.rs" "write_local_curated_marketplace" 1262 false
      [];
    hang "cli/tests/plugin_cli.rs" "run" 1295 true
      [];
    hang "cli/tests/plugin_cli.rs" "success" 1309 true
      [];
    hang "cli/tests/plugin_cli.rs" "expected_remote_installation" 1320 false
      [];

    (* cli/tests/queue.rs *)
    hang "cli/tests/queue.rs" "socket_test_home" 31 false
      [];
    hang "cli/tests/queue.rs" "respond_to_queue_request" 40 true
      [(Fat_arrow_angle, "ResumeRejected", "next:macro:json", 1);
      (Fat_arrow_angle, "MethodNotFound", "next:macro:json", 1);
      (Fat_arrow_angle, "UnknownMethodVariant", "next:macro:json",
      1)];
    hang "cli/tests/queue.rs" "run_remote_queue_command" 225 true
      [];
    hang "cli/tests/queue.rs" "wait_for_socket" 273 true
      [(Turbofish_open_angle, "Ok", "arg:_", 1);
      (Generic_close_angle, "Ok", "next:open-paren", 1)];
    hang "cli/tests/queue.rs" "assert_queue_rejects_daemon_bypass" 991 true
      [];

    (* cli/tests/rollout_trace.rs *)
    hang "cli/tests/rollout_trace.rs" "reduce_with_recording_binary" 333 true
      [];

    (* cli/tests/sandbox_cloud_config.rs *)
    hang "cli/tests/sandbox_cloud_config.rs" "run_cloud_sandbox" 253 true
      [];
    hang "cli/tests/sandbox_cloud_config.rs" "run_cloud_sandbox_command" 271 true
      [(Generic_open_angle, "Vec", "arg:_", 0);
      (Generic_close_angle, "Vec", "next:equals", 0)];

    (* cli/tests/sandbox_network_proxy.rs *)
    hang "cli/tests/sandbox_network_proxy.rs" "sandbox_unavailable" 18 false
      [];

    (* cli/tests/sandbox_tty.rs *)
    hang "cli/tests/sandbox_tty.rs" "run_probe" 93 true
      [(Turbofish_open_angle, "Ok", "arg:_", 1);
      (Generic_close_angle, "Ok", "next:open-paren", 1)];

    (* cli/tests/shared_sandbox_launcher.rs *)
    hang "cli/tests/shared_sandbox_launcher.rs" "sandbox_available" 29 false
      [];
    hang "cli/tests/shared_sandbox_launcher.rs" "sandbox_available" 46 false
      [];
    hang "cli/tests/shared_sandbox_launcher.rs" "spawn_launcher" 95 false
      [];
    hang "cli/tests/shared_sandbox_launcher.rs" "start_launcher" 111 true
      [];
    hang "cli/tests/shared_sandbox_launcher.rs" "next_event" 120 true
      [];
    hang "cli/tests/shared_sandbox_launcher.rs" "stop_launcher" 160 true
      [];

    (* cli/tests/update.rs *)
    hang "cli/tests/update.rs" "codex_command" 6 false
      [];

    (* cli/tests/worktree.rs *)
    hang "cli/tests/worktree.rs" "git" 20 false
      [];
    hang "cli/tests/worktree.rs" "feed" 44 false
      [];
    hang "cli/tests/worktree.rs" "rejected_start" 77 true
      [(Fat_arrow_angle, "contains", "next:word:return", 3);
      (Turbofish_open_angle, "Ok", "arg:_", 3);
      (Generic_close_angle, "Ok", "next:open-paren", 3);
      (Fat_arrow_angle, "recv", "next:open-brace", 3);
      (Turbofish_open_angle, "collect", "arg:String", 1);
      (Generic_close_angle, "collect", "next:open-paren", 1);
      (Turbofish_open_angle, "collect", "arg:String", 1);
      (Generic_close_angle, "collect", "next:open-paren", 1)];
    hang "cli/tests/worktree.rs" "worktree_start_and_fork" 151 true
      [(Generic_open_angle, "HashMap", "arg:String", 0);
      (Generic_close_angle, "HashMap", "next:equals", 0);
      (Generic_open_angle, "Vec", "arg:String", 0);
      (Generic_close_angle, "Vec", "next:equals", 0);
      (Generic_open_angle, "Vec", "arg:String", 0);
      (Generic_close_angle, "Vec", "next:equals", 0);
      (Turbofish_open_angle, "Ok", "arg:_", 3);
      (Generic_close_angle, "Ok", "next:open-paren", 3);
      (Fat_arrow_angle, "recv", "next:open-brace", 4);
      (Turbofish_open_angle, "Ok", "arg:_", 5);
      (Generic_close_angle, "Ok", "next:open-paren", 5);
      (Fat_arrow_angle, "recv", "next:open-brace", 4);
      (Turbofish_open_angle, "Ok", "arg:_", 5);
      (Generic_close_angle, "Ok", "next:open-paren", 5);
      (Fat_arrow_angle, "recv", "next:open-brace", 5);
      (Fat_arrow_angle, "sleep", "next:open-brace", 5);
      (Turbofish_open_angle, "Ok", "arg:_", 3);
      (Generic_close_angle, "Ok", "next:open-paren", 3);
      (Fat_arrow_angle, "recv", "next:open-brace", 6);
      (Turbofish_open_angle, "Ok", "arg:_", 8);
      (Generic_close_angle, "Ok", "next:open-paren", 8);
      (Fat_arrow_angle, "recv", "next:open-brace", 6);
      (Comparison_angle, "elapsed", "op:>=/rhs:Duration", 4);
      (Turbofish_open_angle, "collect", "arg:String", 2);
      (Generic_close_angle, "collect", "next:open-paren", 2);
      (Turbofish_open_angle, "Ok", "arg:_", 5);
      (Generic_close_angle, "Ok", "next:open-paren", 5);
      (Turbofish_open_angle, "from_slice", "arg:Value", 1);
      (Generic_close_angle, "from_slice", "next:open-paren", 1);
      (Turbofish_open_angle, "collect", "arg:serde_json", 1);
      (Generic_open_angle, "Result", "arg:Vec", 1);
      (Generic_open_angle, "Vec", "arg:_", 1); (Generic_close_angle,
      "Vec", "next:close-angle", 1); (Generic_close_angle, "Result",
      "next:close-angle", 1); (Generic_close_angle, "collect",
      "next:open-paren", 1); (Turbofish_open_angle, "collect",
      "arg:Vec", 2); (Generic_open_angle, "Vec", "arg:_", 2);
      (Generic_close_angle, "Vec", "next:close-angle", 2);
      (Generic_close_angle, "collect", "next:open-paren", 2);
      (Turbofish_open_angle, "collect", "arg:anyhow", 2);
      (Generic_open_angle, "Result", "arg:HashMap", 2);
      (Generic_open_angle, "HashMap", "arg:_", 2);
      (Generic_close_angle, "HashMap", "next:close-angle", 2);
      (Generic_close_angle, "Result", "next:close-angle", 2);
      (Generic_close_angle, "collect", "next:open-paren", 2);
      (Turbofish_open_angle, "collect", "arg:Vec", 2);
      (Generic_open_angle, "Vec", "arg:_", 2); (Generic_close_angle,
      "Vec", "next:close-angle", 2); (Generic_close_angle,
      "collect", "next:open-paren", 2); (Turbofish_open_angle,
      "collect", "arg:anyhow", 3); (Generic_open_angle, "Result",
      "arg:HashMap", 3); (Generic_open_angle, "HashMap", "arg:_",
      3); (Generic_close_angle, "HashMap", "next:close-angle", 3);
      (Generic_close_angle, "Result", "next:close-angle", 3);
      (Generic_close_angle, "collect", "next:open-paren", 3);
      (Fat_arrow_angle, "literal-pattern", "next:open-brace", 4);
      (Fat_arrow_angle, "literal-pattern", "next:open-brace", 4);
      (Fat_arrow_angle, "other", "next:word:anyhow", 4);
      (Turbofish_open_angle, "collect", "arg:String", 2);
      (Generic_close_angle, "collect", "next:open-paren", 2);
      (Turbofish_open_angle, "collect", "arg:String", 2);
      (Generic_close_angle, "collect", "next:open-paren", 2);
      (Turbofish_open_angle, "collect", "arg:String", 2);
      (Generic_close_angle, "collect", "next:open-paren", 2);
      (Turbofish_open_angle, "collect", "arg:Vec", 1);
      (Generic_open_angle, "Vec", "arg:_", 1); (Generic_close_angle,
      "Vec", "next:close-angle", 1); (Generic_close_angle,
      "collect", "next:open-paren", 1); (Fat_arrow_angle,
      "Disabled", "next:word:None", 2); (Fat_arrow_angle, "Cached",
      "next:word:Some", 2); (Fat_arrow_angle, "Live",
      "next:word:Some", 2); (Fat_arrow_angle, "Indexed",
      "next:word:Some", 2); (Turbofish_open_angle, "collect",
      "arg:Vec", 2); (Generic_open_angle, "Vec", "arg:_", 2);
      (Generic_close_angle, "Vec", "next:close-angle", 2);
      (Generic_close_angle, "collect", "next:open-paren", 2)];
    hang "cli/tests/worktree.rs" "drop" 279 false
      [];

    (* exec/tests/event_processor_with_json_output.rs *)
    hang "exec/tests/event_processor_with_json_output.rs" "final_answer_events" 1596 false
      [];
    hang "exec/tests/event_processor_with_json_output.rs" "check_streamed_final_message" 1831 false
      [];

    (* exec/tests/suite/approval_policy.rs *)
    hang "exec/tests/suite/approval_policy.rs" "run_exec_with_config" 7 true
      [];
    hang "exec/tests/suite/approval_policy.rs" "run_exec_with_auto_review_config" 34 true
      [];

    (* exec/tests/suite/completion_backfill_tests.rs *)
    hang "exec/tests/suite/completion_backfill_tests.rs" "body_contains" 17 false
      [];

    (* exec/tests/suite/daybreak.rs *)
    hang "exec/tests/suite/daybreak.rs" "started_thread" 9 false
      [(Turbofish_open_angle, "from_str", "arg:serde_json", 0);
      (Generic_close_angle, "from_str", "next:open-paren", 0)];
    hang "exec/tests/suite/daybreak.rs" "configured_daybreak_exec" 225 true
      [];

    (* exec/tests/suite/ephemeral.rs *)
    hang "exec/tests/suite/ephemeral.rs" "exec_sse_response" 10 false
      [];
    hang "exec/tests/suite/ephemeral.rs" "session_rollout_count" 18 false
      [];

    (* exec/tests/suite/resume.rs *)
    hang "exec/tests/suite/resume.rs" "find_session_file_containing_marker" 20 false
      [(Fat_arrow_angle, "Ok", "next:word:e", 2); (Fat_arrow_angle,
      "Err", "next:word:continue", 2); (Generic_open_angle,
      "Result", "arg:Value", 2); (Generic_close_angle, "Result",
      "next:equals", 2)];
    hang "exec/tests/suite/resume.rs" "extract_conversation_id" 68 false
      [];
    hang "exec/tests/suite/resume.rs" "last_user_image_count" 80 false
      [(Generic_open_angle, "Result", "arg:Value", 1);
      (Generic_close_angle, "Result", "next:equals", 1)];
    hang "exec/tests/suite/resume.rs" "exec_sse_response" 113 false
      [];
    hang "exec/tests/suite/resume.rs" "mount_exec_responses" 123 true
      [];

    (* exec/tests/suite/sandbox.rs *)
    hang "exec/tests/suite/sandbox.rs" "spawn_command_under_sandbox" 15 true
      [(Fat_arrow_angle, "RedirectForShellTool", "next:open-brace",
      1); (Fat_arrow_angle, "Inherit", "next:open-brace", 1)];
    hang "exec/tests/suite/sandbox.rs" "linux_sandbox_test_env" 101 true
      [];
    hang "exec/tests/suite/sandbox.rs" "can_apply_linux_sandbox_policy" 124 true
      [];
    hang "exec/tests/suite/sandbox.rs" "unix_sock_body" 419 false
      [(Comparison_angle, "sent", "op:>=/rhs:literal:0", 1);
      (Comparison_angle, "recvd", "op:>=/rhs:literal:0", 1);
      (Comparison_angle, "snt2", "op:>=/rhs:literal:0", 1);
      (Comparison_angle, "rcv2", "op:>=/rhs:literal:0", 1)];
    hang "exec/tests/suite/sandbox.rs" "run_code_under_sandbox" 505 true
      [];

    (* exec/tests/suite/seatbelt.rs *)
    hang "exec/tests/suite/seatbelt.rs" "workspace_fixture" 122 false
      [];
    hang "exec/tests/suite/seatbelt.rs" "permission_profile" 133 false
      [];
    hang "exec/tests/suite/seatbelt.rs" "denied_glob_profile" 154 false
      [];
    hang "exec/tests/suite/seatbelt.rs" "run_sandboxed_command" 164 true
      [];
    hang "exec/tests/suite/seatbelt.rs" "run_path_command" 184 true
      [];
    hang "exec/tests/suite/seatbelt.rs" "assert_denied_read" 198 true
      [];
    hang "exec/tests/suite/seatbelt.rs" "assert_file_contents" 212 false
      [];
    hang "exec/tests/suite/seatbelt.rs" "run_shell_command" 216 true
      [];
    hang "exec/tests/suite/seatbelt.rs" "run_after_policy_applied" 236 true
      [];

    (* exec/tests/suite/server_error_exit.rs *)
    hang "exec/tests/suite/server_error_exit.rs" "command" 33 false
      [(Fat_arrow_angle, "JsonStdout", "next:word:cli", 1);
      (Fat_arrow_angle, "HumanStderr", "next:word:cli", 1)];
    hang "exec/tests/suite/server_error_exit.rs" "check_sigterm_cleanup" 102 true
      [(Fat_arrow_angle, "read_u8", "next:word:byte", 1);
      (Fat_arrow_angle, "wait", "next:word:anyhow", 1);
      (Fat_arrow_angle, "JsonStdout", "next:word:cli", 1);
      (Fat_arrow_angle, "HumanStderr", "next:word:cli", 1)];

    (* exec/tests/suite/worktree.rs *)
    hang "exec/tests/suite/worktree.rs" "git" 24 false
      [];
    hang "exec/tests/suite/worktree.rs" "started_thread" 43 false
      [(Turbofish_open_angle, "from_str", "arg:Value", 0);
      (Generic_close_angle, "from_str", "next:close-paren", 0);
      (Turbofish_open_angle, "collect", "arg:Result", 0);
      (Generic_open_angle, "Result", "arg:Vec", 0);
      (Generic_open_angle, "Vec", "arg:_", 0); (Generic_close_angle,
      "Vec", "next:comma", 0); (Generic_close_angle, "Result",
      "next:close-angle", 0); (Generic_close_angle, "collect",
      "next:open-paren", 0)];
  ]

let live_helper_angle_case_count =
  List.length live_helper_angle_cases

let key file name line =
  file ^ "\t" ^ name ^ "\t" ^ string_of_int line

let row_keys =
  List.sort String.compare
    (List.map
       (fun c -> key c.hang_file c.hang_name c.hang_line)
       live_helper_angle_cases)

let all_entries =
  List.concat_map (fun c -> c.hang_entries)
    live_helper_angle_cases

let kind_count kind =
  List.length
    (List.filter (fun (k, _, _, _) -> k = kind)
       all_entries)

let kind_cases kind =
  List.length
    (List.filter
       (fun c ->
         List.exists (fun (k, _, _, _) -> k = kind)
           c.hang_entries)
       live_helper_angle_cases)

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

let distinct strings =
  List.length (List.sort_uniq String.compare strings)

let domain_entries domain =
  List.fold_left
    (fun acc c ->
      acc
      + if domain_of_file c.hang_file = domain then
          List.length c.hang_entries
        else 0)
    0 live_helper_angle_cases

let domain_kind_count domain kind =
  List.fold_left
    (fun acc c ->
      acc
      + if domain_of_file c.hang_file = domain then
          List.length
            (List.filter
               (fun (k, _, _, _) -> k = kind)
               c.hang_entries)
        else 0)
    0 live_helper_angle_cases

let domain_rows domain =
  List.length
    (List.filter
       (fun c -> domain_of_file c.hang_file = domain)
       live_helper_angle_cases)

let domain_cases_with_entries domain =
  List.length
    (List.filter
       (fun c ->
         domain_of_file c.hang_file = domain
         && c.hang_entries <> [])
       live_helper_angle_cases)

let cases_with_kind_count n =
  List.length
    (List.filter
       (fun c ->
         List.length
           (List.sort_uniq compare
              (List.map (fun (k, _, _, _) -> k)
                 c.hang_entries))
         = n)
       live_helper_angle_cases)

let entries_of_async async_ =
  List.fold_left
    (fun acc c ->
      acc
      + if c.hang_async = async_ then
          List.length c.hang_entries
        else 0)
    0 live_helper_angle_cases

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
              c.hang_entries)))
    0 live_helper_angle_cases

let depth_count n =
  List.length
    (List.filter (fun (_, _, _, d) -> d = n)
       all_entries)

let live_helper_angle_goldens_check () =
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
  let round62_keys =
    List.sort String.compare
      (List.map
         (fun c ->
           let open
             Codex_cli_live_test_helper_exclamation_surface
           in
           key c.hex_file c.hex_name c.hex_line)
         Codex_cli_live_test_helper_exclamation_surface
         .live_helper_exclamation_cases)
  in
  let detail_suffix detail =
    match String.index_opt detail ':' with
    | Some i ->
        String.sub detail (i + 1)
          (String.length detail - i - 1)
    | None -> detail
  in
  let turbofish_per_helper_agree =
    List.for_all2
      (fun c d ->
        let open Codex_cli_live_test_helper_type_surface in
        c.hang_file = d.ht_file
        && c.hang_name = d.ht_name
        && c.hang_line = d.ht_line
        && List.map
             (fun (_, s, _, _) -> s)
             (List.filter
                (fun (k, _, _, _) ->
                  k = Turbofish_open_angle)
                c.hang_entries)
           = List.map
               (fun (_, _, detail, _) ->
                 detail_suffix detail)
               (List.filter
                  (fun (k, _, _, _) -> k = Turbofish)
                  d.ht_entries))
      live_helper_angle_cases
      Codex_cli_live_test_helper_type_surface
      .live_helper_type_cases
  in
  let operator_entries =
    List.concat_map
      (fun c ->
        let open
          Codex_cli_live_test_helper_operator_surface
        in
        c.ho_entries)
      Codex_cli_live_test_helper_operator_surface
      .live_helper_operator_cases
  in
  let operator_kind_count kind =
    List.length
      (List.filter (fun (k, _, _, _) -> k = kind)
         operator_entries)
  in
  [
    ( "141 helper rows, set equals round-20 Helper_fn \
       registry and round-62 rows",
      live_helper_angle_case_count = 141
      && row_keys = registry_keys
      && row_keys = round62_keys );
    ( "row order and async flags agree with round 62, \
       55 async",
      List.length
        (List.filter (fun c -> c.hang_async)
           live_helper_angle_cases)
      = 55
      && List.for_all2
           (fun c d ->
             let open
               Codex_cli_live_test_helper_exclamation_surface
             in
             c.hang_file = d.hex_file
             && c.hang_name = d.hex_name
             && c.hang_line = d.hex_line
             && c.hang_async = d.hex_async)
           live_helper_angle_cases
           Codex_cli_live_test_helper_exclamation_surface
           .live_helper_exclamation_cases );
    ( "195 entries in 26 helpers, 115 spelling none",
      List.length all_entries = 195
      && List.length
           (List.filter
              (fun c -> c.hang_entries <> [])
              live_helper_angle_cases)
         = 26 );
    ( "async 164 against sync 31 entries, 16 async \
       and 10 sync helpers carrying",
      entries_of_async true = 164
      && entries_of_async false = 31
      && List.length
           (List.filter
              (fun c -> c.hang_async && c.hang_entries <> [])
              live_helper_angle_cases)
         = 16
      && List.length
           (List.filter
              (fun c ->
                (not c.hang_async) && c.hang_entries <> [])
              live_helper_angle_cases)
         = 10 );
    ( "164 integration, 28 exec, 3 support, 0 doctor \
       entries",
      domain_entries Integration_helper = 164
      && domain_entries Exec_helper = 28
      && domain_entries Support_helper = 3
      && domain_entries Doctor_helper = 0 );
    ( "95/32/5/9 rows, 16/8/0/2 carrying entries by \
       domain",
      domain_rows Integration_helper = 95
      && domain_rows Exec_helper = 32
      && domain_rows Doctor_helper = 5
      && domain_rows Support_helper = 9
      && domain_cases_with_entries Integration_helper
         = 16
      && domain_cases_with_entries Exec_helper = 8
      && domain_cases_with_entries Doctor_helper = 0
      && domain_cases_with_entries Support_helper = 2 );
    ( "39 files define helpers, 16 carry entries",
      distinct
        (List.map (fun c -> c.hang_file)
           live_helper_angle_cases)
      = 39
      && distinct
           (List.map (fun c -> c.hang_file)
              (List.filter
                 (fun c -> c.hang_entries <> [])
                 live_helper_angle_cases))
         = 16 );
    ( "max 76 entries in one helper, top two hold \
       108, next 12",
      max_entries None = 76
      && List.fold_left
           (fun acc c ->
             acc
             + if
                 c.hang_name = "worktree_start_and_fork"
                 || c.hang_name = "daemon_startup"
               then List.length c.hang_entries
               else 0)
           0 live_helper_angle_cases
         = 108
      && List.for_all
           (fun c ->
             c.hang_name
             <> "assert_no_browser_exchanges_pasted_callback_and_saves_credentials"
             || List.length c.hang_entries = 12)
           live_helper_angle_cases );
    ( "Turbofish_open_angle 35 in 10: collect 18, Ok \
       11, arg:_ 11, arg:Vec 7",
      kind_count Turbofish_open_angle = 35
      && kind_cases Turbofish_open_angle = 10
      && kind_subject_count Turbofish_open_angle
           "collect"
         = 18
      && kind_subject_count Turbofish_open_angle "Ok"
         = 11
      && kind_detail_count Turbofish_open_angle "arg:_"
         = 11
      && kind_detail_count Turbofish_open_angle
           "arg:Vec"
         = 7 );
    ( "Generic_open_angle 31 in 11: Vec 15, Result \
       6, BTreeMap 5, HashMap 4",
      kind_count Generic_open_angle = 31
      && kind_cases Generic_open_angle = 11
      && kind_subject_count Generic_open_angle "Vec"
         = 15
      && kind_subject_count Generic_open_angle "Result"
         = 6
      && kind_subject_count Generic_open_angle
           "BTreeMap"
         = 5
      && kind_subject_count Generic_open_angle "HashMap"
         = 4
      && kind_detail_count Generic_open_angle "arg:_"
         = 19 );
    ( "Generic_close_angle 66 in 16: next open-paren \
       34, equals 15, close-angle 15",
      kind_count Generic_close_angle = 66
      && kind_cases Generic_close_angle = 16
      && kind_detail_count Generic_close_angle
           "next:open-paren"
         = 34
      && kind_detail_count Generic_close_angle
           "next:equals"
         = 15
      && kind_detail_count Generic_close_angle
           "next:close-angle"
         = 15 );
    ( "opens reconcile closes: 35+31=66, no close \
       before question or dot",
      kind_count Turbofish_open_angle
      + kind_count Generic_open_angle
      = kind_count Generic_close_angle
      && kind_detail_contains_count Generic_close_angle
           "question"
         = 0
      && kind_detail_contains_count Generic_close_angle
           "dot"
         = 0 );
    ( "Fat_arrow_angle 54 in 12: recv 7, \
       literal-pattern 5, next open-brace 16",
      kind_count Fat_arrow_angle = 54
      && kind_cases Fat_arrow_angle = 12
      && kind_subject_count Fat_arrow_angle "recv" = 7
      && kind_subject_count Fat_arrow_angle
           "literal-pattern"
         = 5
      && kind_detail_count Fat_arrow_angle
           "next:open-brace"
         = 16
      && kind_detail_count Fat_arrow_angle
           "next:word:Some"
         = 6 );
    ( "Comparison_angle 9 in 5: >= 5, > 2, < and \
       <= 1 each",
      kind_count Comparison_angle = 9
      && kind_cases Comparison_angle = 5
      && kind_detail_contains_count Comparison_angle
           "op:>=/"
         = 5
      && kind_detail_contains_count Comparison_angle
           "op:>/"
         = 2
      && kind_detail_contains_count Comparison_angle
           "op:</"
         = 1
      && kind_detail_contains_count Comparison_angle
           "op:<=/"
         = 1 );
    ( "68 less-than and 127 greater-than reconcile \
       195: no shift or return arrow",
      kind_count Turbofish_open_angle
      + kind_count Generic_open_angle
      + kind_detail_contains_count Comparison_angle
          "op:<"
      = 68
      && kind_count Generic_close_angle
      + kind_count Fat_arrow_angle
      + kind_detail_contains_count Comparison_angle
          "op:>"
      = 127 );
    ( "turbofish callees equal round-48 registry \
       entry for entry per helper",
      turbofish_per_helper_agree );
    ( "comparison totals equal round-40 Less, \
       Less_equal, Greater, Greater_equal entries",
      operator_kind_count
        Codex_cli_live_test_helper_operator_surface.Less
      + operator_kind_count
          Codex_cli_live_test_helper_operator_surface
          .Less_equal
      + operator_kind_count
          Codex_cli_live_test_helper_operator_surface
          .Greater
      + operator_kind_count
          Codex_cli_live_test_helper_operator_surface
          .Greater_equal
      = kind_count Comparison_angle
      && operator_kind_count
           Codex_cli_live_test_helper_operator_surface
           .Greater_equal
         = 5 );
    ( "one/two/three/four/five kinds 10/9/4/1/2, \
       empty 115",
      cases_with_kind_count 1 = 10
      && cases_with_kind_count 2 = 9
      && cases_with_kind_count 3 = 4
      && cases_with_kind_count 4 = 1
      && cases_with_kind_count 5 = 2
      && cases_with_kind_count 0 = 115 );
    ( "48 distinct subjects, collect 36 the mode; 40 \
       distinct details, open-paren 36",
      distinct (List.map (fun (_, s, _, _) -> s)
                  all_entries)
      = 48
      && subject_count "collect" = 36
      && subject_count "Vec" = 30
      && subject_count "Ok" = 24
      && distinct (List.map (fun (_, _, d, _) -> d)
                     all_entries)
         = 40
      && detail_count "next:open-paren" = 36
      && detail_count "arg:_" = 30 );
    ( "doctor angle-free; support one turbofish pair \
       and one comparison; exec 10 fat arrows",
      domain_entries Doctor_helper = 0
      && domain_kind_count Support_helper
           Turbofish_open_angle
         = 1
      && domain_kind_count Support_helper
           Generic_close_angle
         = 1
      && domain_kind_count Support_helper
           Comparison_angle
         = 1
      && domain_kind_count Exec_helper Fat_arrow_angle
         = 10
      && domain_kind_count Integration_helper
           Fat_arrow_angle
         = 44 );
    ( "brace depth 0/1/2/3/4/5/6/7/8 as \
       47/52/45/18/10/12/3/0/8",
      depth_count 0 = 47
      && depth_count 1 = 52
      && depth_count 2 = 45
      && depth_count 3 = 18
      && depth_count 4 = 10
      && depth_count 5 = 12
      && depth_count 6 = 3
      && depth_count 7 = 0
      && depth_count 8 = 8 );
  ]
