(* Cli completeness deepening round 36: live-test
   helper-body control-flow / branching surface
   (2026-12-25; upstream 52baeae).

   Remaining untranscribed cli surface was 0; rounds
   20/22/24/26-35 transcribed the helper definitions,
   imports, attributes and helper-body async/time,
   filesystem, JSON, network, environment/
   configuration, process-launch, assertion/failure,
   text, collection/iterator and conversion/
   ownership surfaces, but no round extracted how
   the 141 helper fns themselves branch -- the
   command/backend dispatch chains of the two
   scenario helpers, the polling loops that wait
   for socket/output, and the let-else early exits
   that skip unparseable lines.  This module
   transcribes that surface 1:1 per helper, in
   body order, over all 67 live-test .rs files
   (string/comment/raw-string aware, nested fn
   bodies excluded from their parent and counted
   in their own row, closure bodies included; the
   fn census reconciles exactly 565 = 424 cases +
   141 helpers, the (file, name, line) row set and
   order equal the round-20 Helper_fn set and the
   round-35 rows exactly with async agreement):
   343 entries in 47 helpers, the other 94
   branching nowhere in-body (straight-line
   builders and probes).  Async-led: 30 of 55
   async helpers carry entries against 17 of 86
   sync.  Domains: integration 285 entries in 30
   helpers, exec 46/10, support 8/4, doctor 4/3;
   39 files define helpers, 21 carry entries; max
   120 in daemon_startup, then
   worktree_start_and_fork 64 -- the two scenario
   helpers hold 184 of the 343.  The strings are
   the subject head (terminal identifier of the
   condition/scrutinee/iterable/pattern/value,
   array-literal for an array iterable, literal
   for a string-literal receiver, empty for an
   unlabelled loop/break/continue) and the detail
   (condition flags else-if/let/negated/and/or/
   has-else joined by +, pat:<head> plus tuple/
   ref/mut/iter-mut for a for, arms:<n> for a
   match, pattern head plus alt/guard for
   matches!, diverge:<head> for a let-else), the
   int is the brace depth of the keyword inside
   the helper body (0 at body top level; struct
   and json! braces count, so it is syntactic
   nesting, not block nesting alone).

   - If 193 in 34 helpers, the dispatch spine:
     subject command 36, matches 15 (if [!]matches!
     on the command/change), Some 14 (if-let),
     backend 8, action 6, cfg 6 (if cfg!(...)),
     trust_restart/replies 5 each.  Flags: has-else
     74, and 34, else-if 33, negated 23, let 15,
     or 12; 65 carry no flag at all.  Else
     reconciles exactly: 88 else keywords = 74
     attached to an If (has-else) + 14 let-else.
   - Loops: For 25 in 14 (17 over an array literal
     of fixture words, 9 tuple patterns, one
     &mut queries drain, one WalkDir::new walk),
     While 9 in 7 (5 negated socket/output polls,
     3 while-let recv/accept drains, 1 negated-and
     prefix feed), Loop 10 in 7, none labelled.
     Continue 24 in 5 (14 at depth 2, the
     line-skip loops of the resume scanners),
     Break 4 in 2, none labelled or valued; no
     helper both While and Break -- polling exits
     by condition, scanning by continue.
   - Match 15 in 10 (arms 2 x8, 3 x5, 4 x2, 39
     arms in all; scrutinee change 3, initial/
     mode 2 each), Matches_macro 23 in 6 (subject
     command 10, change 4; pattern literal+alt 11
     -- the command-word alternations -- Ok 4,
     ResumeRejected 2, one Ok+guard), Guard_if 3
     in 2 (2 select! branch guards, 1 matches!
     pattern guard, the only guard ifs; no match
     arm guard in any helper).
   - Early exit: Return 23 in 18 (Ok 18, Some 2,
     Err/literal/false 1 each, none at depth 0 --
     every early return is nested, the tail value
     is never spelled return), Let_else 14 in 8
     (pattern Some 9, Ok 4, one array-pattern;
     diverge continue 6, return/break 3 each,
     bail/ensure 1 each).
   - Subjects in all: command 47, empty 38, Some
     27, Ok 24, array-literal 17, matches 15,
     backend 8, change 7; 83 distinct subjects,
     58 distinct details, detail empty 126.
     Depths: 0 x96, 1 x107, 2 x55, 3 x21, >=4
     x64, max 8.  6 helpers both If and
     Matches_macro, 5 both For and Continue, 4
     both Match and Matches_macro, 2 both Loop
     and Continue.
   - Outside the taxonomy, counted here: [?]
     propagation 580 in 100 helpers (80 [.await?]
     in 32; round 32 prose census, not re-entered
     as entries), else 88 in 17 (encoded above),
     && 54 / || 33 in 12 each (condition flags
     above count only the if/while share), => 54
     (39 match arms, 14 select! branches, 1
     insta settings), let 588 in 113 (binding
     surface, not branching), one impl-for header
     (impl Drop for StopDaemon inside
     worktree_start_and_fork, excluded -- not a
     loop); zero census labelled loop/break/
     continue, match arm guard, return at depth 0.

   Recheck of rounds 26/32 against this extractor
   (registered, earlier rounds not rewritten):
   every count they registered for this surface
   reproduces exactly -- round 32's [?] 580 in
   100, [.await?] 80, early return 23 in 18,
   matches! 23 in 6, is_some 1, is_none 2,
   is_empty 17 in 8, map_err 5 in 3, and round
   26's select! 7 in 5 (whose 2 branch guards
   this round registers as Guard_if).  The one
   form earlier prose did not separate is
   let-else 14, previously inside the else
   total.  No漏登记 found.  No production
   deviation found this round.  Goldens
   cross-check the row set against the round-20
   Helper_fn registry and the round-35 rows
   (exact set and order equality on file/name/
   line, async agreement), pin every aggregate
   and per-domain split, the flag shapes, depth
   distribution and overlaps.  Nothing here runs
   a test; live replay of the 424 stays with the
   differential loop.

   Reuse: ococ has no codex live-test surface;
   nothing carried verbatim per lion criterion, no
   link to ocaml_opencode_lib.  New-write share:
   100% (helper control-flow data is upstream
   semantics copied 1:1; subjects/details are
   identifier heads, flags and counts only). *)

type helper_control_flow_kind =
  | If
  | For
  | While
  | Loop
  | Match
  | Matches_macro
  | Guard_if
  | Let_else
  | Return
  | Break
  | Continue

type helper_control_flow_domain =
  | Doctor_helper
  | Integration_helper
  | Exec_helper
  | Support_helper

type live_helper_control_flow_case = {
  hb_file : string;
  hb_name : string;
  hb_line : int;
  hb_async : bool;
  hb_entries :
    (helper_control_flow_kind * string * string * int)
    list;
      (* kind, subject, detail, brace depth,
         in body order *)
}

let hb file name line async_ entries =
  {
    hb_file = file;
    hb_name = name;
    hb_line = line;
    hb_async = async_;
    hb_entries = entries;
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

let live_helper_control_flow_cases =
  [

    (* cli/tests/app_server.rs *)
    hb "cli/tests/app_server.rs" "codex_command" 14 false
      [];

    (* cli/tests/app_server_daemon/package.rs *)
    hb "cli/tests/app_server_daemon/package.rs" "packaged_daemon_launch" 21 false
      [(If, "action", "and+has-else", 0); (For, "array-literal", "pat:directory", 0); (For, "array-literal", "pat:helper", 0); (If, "cfg", "has-else", 0); (If, "cfg", "else-if+has-else", 0); (If, "action", "and", 0); (If, "initial", "", 0); (If, "action", "", 1); (For, "array-literal", "pat:log", 2); (Match, "initial", "arms:2", 0); (Match, "initial", "arms:2", 0); (If, "action", "", 0); (If, "initial", "", 1); (If, "initial", "", 1); (If, "Some", "let", 1); (If, "initial", "", 1); (If, "action", "", 0)];

    (* cli/tests/app_server_daemon/support.rs *)
    hb "cli/tests/app_server_daemon/support.rs" "new" 24 false
      [(If, "cfg", "has-else", 0); (If, "hard_link", "", 0)];
    hb "cli/tests/app_server_daemon/support.rs" "command" 75 false
      [];
    hb "cli/tests/app_server_daemon/support.rs" "lifecycle" 81 false
      [];
    hb "cli/tests/app_server_daemon/support.rs" "pid" 94 false
      [];
    hb "cli/tests/app_server_daemon/support.rs" "drop" 104 false
      [(If, "Some", "let", 0); (If, "Ok", "let", 0)];
    hb "cli/tests/app_server_daemon/support.rs" "signal" 116 false
      [];
    hb "cli/tests/app_server_daemon/support.rs" "wait_for_exit" 126 false
      [(Loop, "", "", 0); (If, "output", "negated+or", 1); (Return, "Ok", "", 2)];

    (* cli/tests/app_server_daemon_windows.rs *)
    hb "cli/tests/app_server_daemon_windows.rs" "drop" 56 false
      [];

    (* cli/tests/cloud_config.rs *)
    hb "cli/tests/cloud_config.rs" "for_backend" 59 true
      [(If, "bootstrap_config", "or", 0); (Return, "Ok", "", 1)];
    hb "cli/tests/cloud_config.rs" "new" 105 true
      [(Let_else, "Some", "diverge:return", 0); (Return, "Ok", "", 1)];
    hb "cli/tests/cloud_config.rs" "command" 142 false
      [];
    hb "cli/tests/cloud_config.rs" "output" 160 true
      [];
    hb "cli/tests/cloud_config.rs" "assert_user_config_unchanged" 173 false
      [];
    hb "cli/tests/cloud_config.rs" "mock_startup_bundle" 475 true
      [];
    hb "cli/tests/cloud_config.rs" "successful_json" 535 true
      [];
    hb "cli/tests/cloud_config.rs" "check_registration" 764 true
      [(If, "Some", "let", 0)];

    (* cli/tests/common/remote_exec.rs *)
    hb "cli/tests/common/remote_exec.rs" "start" 38 true
      [(While, "socket_path", "negated", 1)];
    hb "cli/tests/common/remote_exec.rs" "caller_command" 109 false
      [];

    (* cli/tests/daemon_startup.rs *)
    hb "cli/tests/daemon_startup.rs" "check_terminal_resume_procfs" 16 false
      [(For, "array-literal", "pat:key+tuple", 0)];
    hb "cli/tests/daemon_startup.rs" "daemon_startup" 241 true
      [(Matches_macro, "command", "literal+alt", 0); (Matches_macro, "command", "literal+alt", 0); (If, "trust_restart", "", 0); (If, "command", "has-else", 0); (If, "command", "has-else", 0); (If, "command", "else-if+has-else", 0); (If, "command", "else-if+has-else", 0); (If, "custom_oss", "has-else", 0); (If, "Some", "else-if+let+has-else", 0); (If, "command", "else-if+has-else", 0); (If, "matches", "else-if+and+or+has-else", 0); (Matches_macro, "command", "literal+alt", 0); (If, "bedrock_onboarding", "else-if+has-else", 0); (If, "trust_restart", "has-else", 0); (If, "command", "else-if+has-else", 0); (Matches_macro, "command", "literal+alt", 0); (If, "bedrock_onboarding", "negated+and", 0); (For, "array-literal", "pat:key", 0); (If, "command", "", 0); (If, "matches", "", 0); (Matches_macro, "command", "literal+alt", 0); (Matches_macro, "key", "literal+alt", 2); (If, "matches", "or", 0); (Matches_macro, "command", "literal+alt", 0); (If, "cfg", "has-else", 1); (If, "command", "", 1); (If, "persisted", "has-else", 2); (If, "matches", "and+or+has-else", 1); (Matches_macro, "command", "literal+alt", 1); (If, "command", "", 2); (If, "command", "has-else", 1); (If, "matches", "else-if+has-else", 1); (Matches_macro, "command", "literal+alt", 1); (If, "command", "", 2); (If, "command", "else-if+has-else", 1); (If, "command", "else-if+has-else", 1); (If, "command", "else-if+has-else", 1); (If, "custom_oss", "else-if+has-else", 1); (If, "command", "", 2); (If, "command", "else-if+has-else", 1); (If, "command", "else-if+has-else", 1); (If, "trust_restart", "else-if+has-else", 1); (If, "command", "has-else", 2); (If, "command", "else-if+has-else", 1); (If, "command", "else-if+has-else", 1); (If, "elevated_launch", "else-if+and+or+has-else", 1); (If, "Some", "let", 2); (If, "command", "else-if+has-else", 1); (If, "mismatch", "else-if+has-else", 1); (If, "disabling", "and+has-else", 2); (Match, "command", "arms:4", 2); (If, "command", "has-else", 2); (If, "restart", "has-else", 3); (If, "command", "else-if+has-else", 1); (If, "bedrock_onboarding", "else-if+has-else", 1); (If, "command", "has-else", 2); (If, "elevated", "has-else", 2); (If, "cfg", "and+has-else", 1); (If, "disabling", "has-else", 1); (Loop, "", "", 2); (Guard_if, "steps", "select-guard", 4); (Continue, "", "", 5); (Let_else, "Some", "diverge:break", 3); (Break, "", "", 4); (If, "command", "", 3); (For, "queries", "pat:query+tuple+iter-mut", 3); (If, "query", "negated+and", 4); (If, "command", "and", 3); (Continue, "", "", 4); (If, "Some", "let+and+has-else", 3); (If, "command", "and", 4); (If, "initial_agents_screen", "negated", 5); (Continue, "", "", 6); (If, "ready", "and+or", 4); (Continue, "", "", 5); (If, "command", "", 4); (If, "ready", "", 5); (If, "input", "and", 5); (Continue, "", "", 6); (If, "input", "and+or", 5); (Continue, "", "", 6); (If, "disabling", "and", 4); (If, "persisted", "has-else", 5); (If, "trust_restart", "and+has-else", 4); (If, "steps", "else-if+and", 3); (If, "command", "", 4); (If, "matches", "", 4); (Matches_macro, "command", "literal+alt", 4); (If, "trust_restart", "", 4); (If, "command", "", 4); (If, "mismatch", "has-else", 4); (If, "command", "has-else", 5); (If, "restart", "", 6); (If, "disabling", "and+has-else", 7); (If, "command", "else-if+has-else", 4); (If, "command", "else-if+has-else", 4); (Let_else, "Some", "diverge:continue", 5); (Continue, "", "", 6); (For, "array-literal", "pat:input+tuple", 5); (Loop, "", "", 6); (If, "Some", "let+and", 7); (If, "action", "", 8); (Break, "", "", 8); (If, "command", "else-if+has-else", 4); (If, "command", "else-if+has-else", 4); (If, "Some", "else-if+let+has-else", 4); (If, "elevated_launch", "else-if+has-else", 4); (If, "bedrock_onboarding", "else-if+has-else", 4); (If, "command", "else-if", 4); (If, "elevated", "negated", 5); (Return, "Ok", "", 4); (If, "matches", "and", 1); (Matches_macro, "command", "literal+alt", 1); (Matches_macro, "result", "Ok", 1); (If, "elevated", "and", 0); (Return, "Ok", "", 1); (If, "Some", "let", 0); (Let_else, "array-pattern", "diverge:bail", 1); (Match, "mode", "arms:3", 1); (For, "array-literal", "pat:phase+tuple", 1)];

    (* cli/tests/debug_clear_memories.rs *)
    hb "cli/tests/debug_clear_memories.rs" "codex_command" 9 false
      [];

    (* cli/tests/debug_models.rs *)
    hb "cli/tests/debug_models.rs" "codex_command" 6 false
      [];

    (* cli/tests/doctor_enterprise_network.rs *)
    hb "cli/tests/doctor_enterprise_network.rs" "local_provider" 24 true
      [(For, "array-literal", "pat:request_method+tuple", 0)];
    hb "cli/tests/doctor_enterprise_network.rs" "local_command" 46 false
      [(For, "array-literal", "pat:name", 0)];
    hb "cli/tests/doctor_enterprise_network.rs" "doctor_report" 454 false
      [];

    (* cli/tests/doctor_path_safety.rs *)
    hb "cli/tests/doctor_path_safety.rs" "new" 36 false
      [(If, "hard_link", "", 0); (For, "array-literal", "pat:name", 0)];
    hb "cli/tests/doctor_path_safety.rs" "command" 118 false
      [];

    (* cli/tests/exec_server.rs *)
    hb "cli/tests/exec_server.rs" "codex_command" 64 false
      [];
    hb "cli/tests/exec_server.rs" "assert_pat_registry_reload" 219 true
      [(If, "matches", "negated", 0); (Matches_macro, "change", "Logout+alt", 0); (Match, "change", "arms:3", 1); (If, "matches", "", 1); (Matches_macro, "change", "UnavailableReplacement", 1); (If, "matches", "has-else", 1); (Matches_macro, "change", "SlowReplacement", 1); (Match, "change", "arms:2", 0); (If, "matches", "has-else", 0); (Matches_macro, "change", "Unchanged", 0); (Match, "change", "arms:3", 1)];
    hb "cli/tests/exec_server.rs" "accept_parent_lifetime_websocket" 1041 true
      [];
    hb "cli/tests/exec_server.rs" "registered_parent_lifetime_executor_public_key" 1054 true
      [];
    hb "cli/tests/exec_server.rs" "proxy_parent_lifetime_relay" 1069 true
      [(Loop, "", "", 0); (Let_else, "Some", "diverge:break", 3); (Break, "", "", 4); (Let_else, "Some", "diverge:break", 3); (Break, "", "", 4)];
    hb "cli/tests/exec_server.rs" "send_json_line" 1241 true
      [];
    hb "cli/tests/exec_server.rs" "wait_for_response" 1300 true
      [(Loop, "", "", 0); (If, "stdout", "", 1); (If, "message", "", 1); (Return, "Ok", "", 2)];
    hb "cli/tests/exec_server.rs" "assert_metric_point" 1320 false
      [];

    (* cli/tests/features.rs *)
    hb "cli/tests/features.rs" "codex_command" 22 false
      [];

    (* cli/tests/login.rs *)
    hb "cli/tests/login.rs" "codex_command" 33 false
      [];
    hb "cli/tests/login.rs" "workload_identity_command" 39 false
      [];
    hb "cli/tests/login.rs" "write_file_auth_config" 51 false
      [];
    hb "cli/tests/login.rs" "read_auth_json" 59 false
      [];

    (* cli/tests/marketplace_add.rs *)
    hb "cli/tests/marketplace_add.rs" "codex_command" 11 false
      [];
    hb "cli/tests/marketplace_add.rs" "write_marketplace_source" 17 false
      [];

    (* cli/tests/marketplace_remove.rs *)
    hb "cli/tests/marketplace_remove.rs" "codex_command" 12 false
      [];
    hb "cli/tests/marketplace_remove.rs" "configured_marketplace_update" 18 false
      [];
    hb "cli/tests/marketplace_remove.rs" "write_installed_marketplace" 27 false
      [];

    (* cli/tests/marketplace_upgrade.rs *)
    hb "cli/tests/marketplace_upgrade.rs" "codex_command" 10 false
      [];

    (* cli/tests/mcp_add_remove.rs *)
    hb "cli/tests/mcp_add_remove.rs" "codex_command" 17 false
      [];

    (* cli/tests/mcp_list.rs *)
    hb "cli/tests/mcp_list.rs" "codex_command" 32 false
      [];
    hb "cli/tests/mcp_list.rs" "configure_http_oauth_server" 38 true
      [];

    (* cli/tests/mcp_login.rs *)
    hb "cli/tests/mcp_login.rs" "new" 41 true
      [];
    hb "cli/tests/mcp_login.rs" "with_scopes" 45 true
      [(If, "scopes", "has-else", 0)];
    hb "cli/tests/mcp_login.rs" "mount_oauth" 75 true
      [(If, "client_secret", "has-else", 1)];
    hb "cli/tests/mcp_login.rs" "mount_resource_metadata" 112 true
      [(If, "Some", "let", 0)];
    hb "cli/tests/mcp_login.rs" "start" 136 true
      [(Match, "read_authorization_url", "arms:2", 0); (If, "Some", "let", 2); (Return, "Err", "", 2)];
    hb "cli/tests/mcp_login.rs" "read_authorization_url" 173 true
      [(Loop, "", "", 1); (If, "stdout", "", 2); (If, "line", "", 2); (Return, "Ok", "", 3)];
    hb "cli/tests/mcp_login.rs" "callback" 201 false
      [];
    hb "cli/tests/mcp_login.rs" "finish" 212 true
      [];
    hb "cli/tests/mcp_login.rs" "assert_no_browser_exchanges_pasted_callback_and_saves_credentials" 332 true
      [(If, "Some", "let", 0); (If, "Some", "let", 0)];

    (* cli/tests/plugin_cli.rs *)
    hb "cli/tests/plugin_cli.rs" "marketplace_list_row" 38 false
      [];
    hb "cli/tests/plugin_cli.rs" "codex_command" 46 false
      [];
    hb "cli/tests/plugin_cli.rs" "codex_command_in" 53 false
      [];
    hb "cli/tests/plugin_cli.rs" "configured_local_marketplace" 59 false
      [];
    hb "cli/tests/plugin_cli.rs" "write_plugins_enabled_config" 68 false
      [];
    hb "cli/tests/plugin_cli.rs" "write_marketplace_source_with_manifest" 78 false
      [];
    hb "cli/tests/plugin_cli.rs" "write_marketplace_source" 99 false
      [];
    hb "cli/tests/plugin_cli.rs" "write_marketplace_source_with_explicit_empty_products" 117 false
      [];
    hb "cli/tests/plugin_cli.rs" "setup_local_marketplace" 138 false
      [];
    hb "cli/tests/plugin_cli.rs" "setup_unconfigured_local_marketplace" 152 false
      [];
    hb "cli/tests/plugin_cli.rs" "setup_local_marketplace_with_explicit_empty_products" 160 false
      [];
    hb "cli/tests/plugin_cli.rs" "setup_configured_marketplace_without_manifest" 174 false
      [];
    hb "cli/tests/plugin_cli.rs" "setup_configured_marketplace_with_malformed_manifest" 187 false
      [];
    hb "cli/tests/plugin_cli.rs" "setup_local_marketplace_with_implicit_system_roots" 209 false
      [];
    hb "cli/tests/plugin_cli.rs" "setup_custom_marketplace_under_implicit_system_root" 244 false
      [];
    hb "cli/tests/plugin_cli.rs" "remove_installed_plugin_config" 264 false
      [(For, "config", "pat:line", 0); (If, "line", "", 1); (Continue, "", "", 2); (If, "skipping", "and", 1); (If, "skipping", "negated", 1)];
    hb "cli/tests/plugin_cli.rs" "setup_configured_local_marketplace_with_missing_source" 288 false
      [];
    hb "cli/tests/plugin_cli.rs" "setup_configured_local_marketplace_with_invalid_name" 302 false
      [];
    hb "cli/tests/plugin_cli.rs" "assert_configured_marketplace_snapshot_failure" 317 false
      [];
    hb "cli/tests/plugin_cli.rs" "assert_marketplace_failure" 332 false
      [];
    hb "cli/tests/plugin_cli.rs" "assert_plugin_list_succeeds_when_stdout_closes_early" 654 true
      [];
    hb "cli/tests/plugin_cli.rs" "sample_remote_plugin_bundle" 1194 false
      [(For, "array-literal", "pat:path+tuple", 0)];
    hb "cli/tests/plugin_cli.rs" "new" 1222 true
      [];
    hb "cli/tests/plugin_cli.rs" "write_local_curated_marketplace" 1262 false
      [];
    hb "cli/tests/plugin_cli.rs" "run" 1295 true
      [];
    hb "cli/tests/plugin_cli.rs" "success" 1309 true
      [];
    hb "cli/tests/plugin_cli.rs" "expected_remote_installation" 1320 false
      [];

    (* cli/tests/queue.rs *)
    hb "cli/tests/queue.rs" "socket_test_home" 31 false
      [];
    hb "cli/tests/queue.rs" "respond_to_queue_request" 40 true
      [(Match, "response", "arms:3", 0); (If, "matches", "", 0); (Matches_macro, "response", "ResumeRejected", 0); (For, "array-literal", "pat:method+tuple+mut", 1)];
    hb "cli/tests/queue.rs" "run_remote_queue_command" 225 true
      [(Matches_macro, "response", "MethodNotFound", 0); (Matches_macro, "response", "ResumeRejected", 0); (If, "remote_first", "has-else", 0)];
    hb "cli/tests/queue.rs" "wait_for_socket" 273 true
      [(While, "socket_path", "negated", 1)];
    hb "cli/tests/queue.rs" "assert_queue_rejects_daemon_bypass" 991 true
      [(While, "Ok", "let", 1); (For, "NON_INHERITABLE_ENV_VARS", "pat:key", 0)];

    (* cli/tests/rollout_trace.rs *)
    hb "cli/tests/rollout_trace.rs" "reduce_with_recording_binary" 333 true
      [];

    (* cli/tests/sandbox_cloud_config.rs *)
    hb "cli/tests/sandbox_cloud_config.rs" "run_cloud_sandbox" 253 true
      [(Let_else, "Some", "diverge:return", 0); (Return, "Ok", "", 1); (If, "output", "", 0)];
    hb "cli/tests/sandbox_cloud_config.rs" "run_cloud_sandbox_command" 271 true
      [(If, "bootstrap_config", "or", 0); (Return, "Ok", "", 1)];

    (* cli/tests/sandbox_network_proxy.rs *)
    hb "cli/tests/sandbox_network_proxy.rs" "sandbox_unavailable" 18 false
      [(If, "stderr", "or", 0); (Return, "Ok", "", 1); (If, "stderr", "", 0); (If, "from_utf8_lossy", "", 1); (Return, "Ok", "", 2)];

    (* cli/tests/sandbox_tty.rs *)
    hb "cli/tests/sandbox_tty.rs" "run_probe" 93 true
      [(While, "Some", "let", 1); (If, "sent_input", "negated+and", 2)];

    (* cli/tests/shared_sandbox_launcher.rs *)
    hb "cli/tests/shared_sandbox_launcher.rs" "sandbox_available" 29 false
      [(If, "probe", "negated+and", 0); (Return, "Ok", "", 1)];
    hb "cli/tests/shared_sandbox_launcher.rs" "sandbox_available" 46 false
      [(If, "probe", "negated+and+or", 0); (Return, "Ok", "", 1)];
    hb "cli/tests/shared_sandbox_launcher.rs" "spawn_launcher" 95 false
      [];
    hb "cli/tests/shared_sandbox_launcher.rs" "start_launcher" 111 true
      [];
    hb "cli/tests/shared_sandbox_launcher.rs" "next_event" 120 true
      [];
    hb "cli/tests/shared_sandbox_launcher.rs" "stop_launcher" 160 true
      [];

    (* cli/tests/update.rs *)
    hb "cli/tests/update.rs" "codex_command" 6 false
      [];

    (* cli/tests/worktree.rs *)
    hb "cli/tests/worktree.rs" "git" 20 false
      [];
    hb "cli/tests/worktree.rs" "feed" 44 false
      [(For, "bytes", "pat:byte+ref", 0); (If, "self", "has-else", 1); (If, "self", "else-if+has-else", 1); (While, "literal", "negated+and", 2)];
    hb "cli/tests/worktree.rs" "rejected_start" 77 true
      [(Loop, "", "", 1); (Guard_if, "output", "select-guard", 3); (Return, "Ok", "", 3); (Let_else, "Some", "diverge:ensure", 4); (Return, "Ok", "", 5); (If, "replies", "negated", 4); (If, "matches", "negated", 0); (Matches_macro, "result", "Ok+guard", 0); (Guard_if, "code", "matches-guard", 0); (If, "result", "", 0)];
    hb "cli/tests/worktree.rs" "worktree_start_and_fork" 151 true
      [(For, "array-literal", "pat:path", 0); (For, "array-literal", "pat:key", 0); (If, "backend", "has-else", 0); (If, "cfg", "has-else", 1); (For, "array-literal", "pat:fork+tuple", 0); (If, "auth_failure", "", 1); (If, "live_search", "", 1); (If, "backend", "and", 1); (If, "fork", "has-else", 1); (If, "explicit_cd", "has-else", 2); (If, "explicit_cd", "", 1); (If, "analytics", "", 1); (If, "previous", "", 1); (If, "backend", "", 2); (If, "backend", "and", 1); (Loop, "", "", 2); (If, "is_user_turn", "negated", 5); (Continue, "", "", 6); (Return, "Ok", "", 5); (If, "auth_failure", "and", 5); (If, "replies", "negated", 5); (If, "auth_failure", "", 1); (Continue, "", "", 2); (If, "fork", "negated+and+has-else", 1); (Loop, "", "", 3); (If, "find_thread_name_by_id", "", 4); (Return, "Ok", "", 5); (If, "replies", "negated", 6); (If, "backend", "and", 1); (Matches_macro, "observed", "Ok", 1); (While, "output", "negated", 3); (If, "replies", "negated", 4); (If, "fork", "", 2); (If, "analytics", "", 1); (For, "array-literal", "pat:reason", 2); (If, "reason", "has-else", 3); (Loop, "", "", 4); (If, "found", "", 7); (Return, "Ok", "", 8); (If, "replies", "negated", 7); (If, "reason", "", 3); (If, "matches", "negated+or", 1); (Matches_macro, "startup_result", "Ok", 1); (If, "matches", "and+has-else", 1); (Matches_macro, "startup_result", "Ok", 1); (If, "fork", "negated+and+has-else", 2); (For, "array-literal", "pat:input+tuple", 3); (While, "output", "negated", 5); (While, "Some", "let", 2); (If, "analytics", "has-else", 1); (If, "backend", "", 2); (If, "backend", "has-else", 2); (If, "is_elevated", "", 2); (If, "backend", "", 2); (For, "observations", "pat:observation", 2); (Match, "reason", "arms:3", 3); (If, "explicit_cd", "", 1); (If, "fork", "", 1); (If, "live_search", "has-else", 1); (Match, "mode", "arms:4", 1); (If, "previous", "", 1); (If, "cache", "", 2); (If, "cache", "", 2); (If, "cache", "", 2)];
    hb "cli/tests/worktree.rs" "drop" 279 false
      [];

    (* exec/tests/event_processor_with_json_output.rs *)
    hb "exec/tests/event_processor_with_json_output.rs" "final_answer_events" 1596 false
      [];
    hb "exec/tests/event_processor_with_json_output.rs" "check_streamed_final_message" 1831 false
      [];

    (* exec/tests/suite/approval_policy.rs *)
    hb "exec/tests/suite/approval_policy.rs" "run_exec_with_config" 7 true
      [];
    hb "exec/tests/suite/approval_policy.rs" "run_exec_with_auto_review_config" 34 true
      [];

    (* exec/tests/suite/completion_backfill_tests.rs *)
    hb "exec/tests/suite/completion_backfill_tests.rs" "body_contains" 17 false
      [];

    (* exec/tests/suite/daybreak.rs *)
    hb "exec/tests/suite/daybreak.rs" "started_thread" 9 false
      [];
    hb "exec/tests/suite/daybreak.rs" "configured_daybreak_exec" 225 true
      [];

    (* exec/tests/suite/ephemeral.rs *)
    hb "exec/tests/suite/ephemeral.rs" "exec_sse_response" 10 false
      [];
    hb "exec/tests/suite/ephemeral.rs" "session_rollout_count" 18 false
      [(If, "sessions_dir", "negated", 0); (Return, "literal", "", 1)];

    (* exec/tests/suite/resume.rs *)
    hb "exec/tests/suite/resume.rs" "find_session_file_containing_marker" 20 false
      [(For, "WalkDir::new", "pat:entry", 0); (Match, "entry", "arms:2", 1); (Continue, "", "", 2); (If, "entry", "negated", 1); (Continue, "", "", 2); (If, "entry", "negated", 1); (Continue, "", "", 2); (Let_else, "Ok", "diverge:continue", 1); (Continue, "", "", 2); (If, "lines", "", 1); (Continue, "", "", 2); (For, "lines", "pat:line", 1); (If, "line", "", 2); (Continue, "", "", 3); (Let_else, "Ok", "diverge:continue", 2); (Continue, "", "", 3); (If, "item", "and", 2); (Return, "Some", "", 3)];
    hb "exec/tests/suite/resume.rs" "extract_conversation_id" 68 false
      [];
    hb "exec/tests/suite/resume.rs" "last_user_image_count" 80 false
      [(For, "content", "pat:line", 0); (If, "line", "", 1); (Continue, "", "", 2); (Let_else, "Ok", "diverge:continue", 1); (Continue, "", "", 2); (If, "item", "", 1); (Continue, "", "", 2); (Let_else, "Some", "diverge:continue", 1); (Continue, "", "", 2); (If, "payload", "", 1); (Continue, "", "", 2); (If, "payload", "", 1); (Continue, "", "", 2); (Let_else, "Some", "diverge:continue", 1); (Continue, "", "", 2)];
    hb "exec/tests/suite/resume.rs" "exec_sse_response" 113 false
      [];
    hb "exec/tests/suite/resume.rs" "mount_exec_responses" 123 true
      [];

    (* exec/tests/suite/sandbox.rs *)
    hb "exec/tests/suite/sandbox.rs" "spawn_command_under_sandbox" 15 true
      [(If, "Some", "let", 0); (Match, "stdio_policy", "arms:2", 0)];
    hb "exec/tests/suite/sandbox.rs" "linux_sandbox_test_env" 101 true
      [(If, "can_apply_linux_sandbox_policy", "", 0); (Return, "Some", "", 1)];
    hb "exec/tests/suite/sandbox.rs" "can_apply_linux_sandbox_policy" 124 true
      [(Let_else, "Ok", "diverge:return", 0); (Return, "false", "", 1)];
    hb "exec/tests/suite/sandbox.rs" "unix_sock_body" 419 false
      [];
    hb "exec/tests/suite/sandbox.rs" "run_code_under_sandbox" 505 true
      [(If, "var", "has-else", 0); (If, "args", "", 1)];

    (* exec/tests/suite/seatbelt.rs *)
    hb "exec/tests/suite/seatbelt.rs" "workspace_fixture" 122 false
      [];
    hb "exec/tests/suite/seatbelt.rs" "permission_profile" 133 false
      [];
    hb "exec/tests/suite/seatbelt.rs" "denied_glob_profile" 154 false
      [];
    hb "exec/tests/suite/seatbelt.rs" "run_sandboxed_command" 164 true
      [];
    hb "exec/tests/suite/seatbelt.rs" "run_path_command" 184 true
      [];
    hb "exec/tests/suite/seatbelt.rs" "assert_denied_read" 198 true
      [];
    hb "exec/tests/suite/seatbelt.rs" "assert_file_contents" 212 false
      [];
    hb "exec/tests/suite/seatbelt.rs" "run_shell_command" 216 true
      [];
    hb "exec/tests/suite/seatbelt.rs" "run_after_policy_applied" 236 true
      [(While, "ready", "negated", 1)];

    (* exec/tests/suite/server_error_exit.rs *)
    hb "exec/tests/suite/server_error_exit.rs" "command" 33 false
      [(Match, "self", "arms:2", 0)];
    hb "exec/tests/suite/server_error_exit.rs" "check_sigterm_cleanup" 102 true
      [(Match, "pipe", "arms:2", 0)];

    (* exec/tests/suite/worktree.rs *)
    hb "exec/tests/suite/worktree.rs" "git" 24 false
      [];
    hb "exec/tests/suite/worktree.rs" "started_thread" 43 false
      [];
  ]

let live_helper_control_flow_case_count =
  List.length live_helper_control_flow_cases

let key file name line =
  file ^ "\t" ^ name ^ "\t" ^ string_of_int line

let row_keys =
  List.sort String.compare
    (List.map
       (fun c -> key c.hb_file c.hb_name c.hb_line)
       live_helper_control_flow_cases)

let all_entries =
  List.concat_map (fun c -> c.hb_entries)
    live_helper_control_flow_cases

let kind_count kind =
  List.length
    (List.filter (fun (k, _, _, _) -> k = kind)
       all_entries)

let kind_cases kind =
  List.length
    (List.filter
       (fun c ->
         List.exists (fun (k, _, _, _) -> k = kind)
           c.hb_entries)
       live_helper_control_flow_cases)

let subject_count subject =
  List.length
    (List.filter
       (fun (_, s, _, _) -> s = subject)
       all_entries)

let kind_subject_count kind subject =
  List.length
    (List.filter
       (fun (k, s, _, _) -> k = kind && s = subject)
       all_entries)

let detail_count detail =
  List.length
    (List.filter
       (fun (_, _, d, _) -> d = detail)
       all_entries)

let flag_count kind flag =
  List.length
    (List.filter
       (fun (k, _, d, _) ->
         k = kind
         && List.mem flag (String.split_on_char '+' d))
       all_entries)

let depth_count depth =
  List.length
    (List.filter
       (fun (_, _, _, n) -> n = depth)
       all_entries)

let distinct strings =
  List.length (List.sort_uniq String.compare strings)

let cases_with_both kinds1 kinds2 =
  List.length
    (List.filter
       (fun c ->
         List.exists
           (fun (k, _, _, _) -> List.mem k kinds1)
           c.hb_entries
         && List.exists
              (fun (k, _, _, _) -> List.mem k kinds2)
              c.hb_entries)
       live_helper_control_flow_cases)

let domain_entries domain =
  List.fold_left
    (fun acc c ->
      acc
      + if domain_of_file c.hb_file = domain then
          List.length c.hb_entries
        else 0)
    0 live_helper_control_flow_cases

let domain_cases domain =
  List.length
    (List.filter
       (fun c ->
         domain_of_file c.hb_file = domain
         && c.hb_entries <> [])
       live_helper_control_flow_cases)

let domain_rows domain =
  List.length
    (List.filter
       (fun c -> domain_of_file c.hb_file = domain)
       live_helper_control_flow_cases)

let live_helper_control_flow_goldens_check () =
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
  let round35_keys =
    List.sort String.compare
      (List.map
         (fun c ->
           let open
             Codex_cli_live_test_helper_conversion_surface
           in
           key c.hv_file c.hv_name c.hv_line)
         Codex_cli_live_test_helper_conversion_surface
         .live_helper_conversion_cases)
  in
  [
    ( "141 helper rows, set equals round-20 Helper_fn \
       registry and round-35 rows",
      live_helper_control_flow_case_count = 141
      && row_keys = registry_keys
      && row_keys = round35_keys );
    ( "row order and async flags agree with round 35, \
       55 async",
      List.length
        (List.filter (fun c -> c.hb_async)
           live_helper_control_flow_cases)
      = 55
      && List.for_all2
           (fun c d ->
             let open
               Codex_cli_live_test_helper_conversion_surface
             in
             c.hb_file = d.hv_file && c.hb_name = d.hv_name
             && c.hb_line = d.hv_line
             && c.hb_async = d.hv_async)
           live_helper_control_flow_cases
           Codex_cli_live_test_helper_conversion_surface
           .live_helper_conversion_cases );
    ( "343 entries in 47 helpers, 94 without",
      List.length all_entries = 343
      && List.length
           (List.filter
              (fun c -> c.hb_entries <> [])
              live_helper_control_flow_cases)
         = 47
      && List.length
           (List.filter
              (fun c -> c.hb_entries = [])
              live_helper_control_flow_cases)
         = 94 );
    ( "async-led: 30 of 55 async, 17 of 86 sync carry \
       entries",
      List.length
        (List.filter
           (fun c -> c.hb_async && c.hb_entries <> [])
           live_helper_control_flow_cases)
      = 30
      && List.length
           (List.filter
              (fun c ->
                (not c.hb_async) && c.hb_entries <> [])
              live_helper_control_flow_cases)
         = 17 );
    ( "285 integration, 46 exec, 8 support, 4 doctor \
       entries",
      domain_entries Integration_helper = 285
      && domain_entries Exec_helper = 46
      && domain_entries Support_helper = 8
      && domain_entries Doctor_helper = 4 );
    ( "95/32/9/5 rows, 30/10/4/3 helpers with entries \
       by domain",
      domain_rows Integration_helper = 95
      && domain_rows Exec_helper = 32
      && domain_rows Support_helper = 9
      && domain_rows Doctor_helper = 5
      && domain_cases Integration_helper = 30
      && domain_cases Exec_helper = 10
      && domain_cases Support_helper = 4
      && domain_cases Doctor_helper = 3 );
    ( "39 files define helpers, 21 carry entries",
      distinct
        (List.map (fun c -> c.hb_file)
           live_helper_control_flow_cases)
      = 39
      && distinct
           (List.filter_map
              (fun c ->
                if c.hb_entries <> [] then Some c.hb_file
                else None)
              live_helper_control_flow_cases)
         = 21 );
    ( "max 120 entries in one helper, two scenario \
       helpers hold 184",
      List.fold_left
        (fun acc c ->
          max acc (List.length c.hb_entries))
        0 live_helper_control_flow_cases
      = 120
      && List.fold_left
           (fun acc c ->
             acc
             + if
                 c.hb_name = "worktree_start_and_fork"
                 || c.hb_name = "daemon_startup"
               then List.length c.hb_entries
               else 0)
           0 live_helper_control_flow_cases
         = 184 );
    ( "If 193 in 34 helpers, subject command 36, \
       matches 15, Some 14",
      kind_count If = 193 && kind_cases If = 34
      && kind_subject_count If "command" = 36
      && kind_subject_count If "matches" = 15
      && kind_subject_count If "Some" = 14
      && kind_subject_count If "cfg" = 6 );
    ( "if flags has-else 74, and 34, else-if 33, \
       negated 23, let 15, or 12",
      flag_count If "has-else" = 74
      && flag_count If "and" = 34
      && flag_count If "else-if" = 33
      && flag_count If "negated" = 23
      && flag_count If "let" = 15
      && flag_count If "or" = 12
      && detail_count "" = 126 );
    ( "else reconciles: 74 has-else + 14 let-else = 88",
      flag_count If "has-else" + kind_count Let_else
      = 88
      && kind_count Let_else = 14
      && kind_cases Let_else = 8
      && kind_subject_count Let_else "Some" = 9
      && detail_count "diverge:continue" = 6
      && detail_count "diverge:return" = 3
      && detail_count "diverge:break" = 3 );
    ( "For 25 in 14, 17 array-literal, 9 tuple \
       patterns",
      kind_count For = 25 && kind_cases For = 14
      && kind_subject_count For "array-literal" = 17
      && flag_count For "tuple" = 9
      && kind_subject_count For "WalkDir::new" = 1 );
    ( "While 9 in 7 (negated 6, let 3), Loop 10 in 7, \
       none labelled",
      kind_count While = 9 && kind_cases While = 7
      && flag_count While "negated" = 6
      && flag_count While "let" = 3
      && kind_count Loop = 10 && kind_cases Loop = 7
      && kind_subject_count Loop "" = 10 );
    ( "Continue 24 in 5, Break 4 in 2, no helper both \
       While and Break",
      kind_count Continue = 24
      && kind_cases Continue = 5
      && kind_count Break = 4 && kind_cases Break = 2
      && cases_with_both [ While ] [ Break ] = 0
      && cases_with_both [ For ] [ Continue ] = 5 );
    ( "Match 15 in 10, arms 2/3/4 split 8/5/2",
      kind_count Match = 15 && kind_cases Match = 10
      && detail_count "arms:2" = 8
      && detail_count "arms:3" = 5
      && detail_count "arms:4" = 2
      && kind_subject_count Match "change" = 3 );
    ( "Matches_macro 23 in 6 (round 32 census), \
       literal+alt 11, Ok 4",
      kind_count Matches_macro = 23
      && kind_cases Matches_macro = 6
      && kind_subject_count Matches_macro "command"
         = 10
      && detail_count "literal+alt" = 11
      && detail_count "Ok" = 4
      && detail_count "Ok+guard" = 1 );
    ( "Guard_if 3 in 2: 2 select guards, 1 matches \
       guard",
      kind_count Guard_if = 3
      && kind_cases Guard_if = 2
      && detail_count "select-guard" = 2
      && detail_count "matches-guard" = 1 );
    ( "Return 23 in 18 (round 32 census), Ok 18, none \
       at depth 0",
      kind_count Return = 23
      && kind_cases Return = 18
      && kind_subject_count Return "Ok" = 18
      && kind_subject_count Return "Some" = 2
      && List.length
           (List.filter
              (fun (k, _, _, n) -> k = Return && n = 0)
              all_entries)
         = 0 );
    ( "subjects command 47, empty 38, Some 27, Ok 24; \
       83 distinct",
      subject_count "command" = 47
      && subject_count "" = 38
      && subject_count "Some" = 27
      && subject_count "Ok" = 24
      && distinct
           (List.map (fun (_, s, _, _) -> s) all_entries)
         = 83 );
    ( "58 distinct details, depths 0/1/2 = 96/107/55, \
       max 8",
      distinct
        (List.map (fun (_, _, d, _) -> d) all_entries)
      = 58
      && depth_count 0 = 96 && depth_count 1 = 107
      && depth_count 2 = 55 && depth_count 8 = 3
      && List.fold_left
           (fun acc (_, _, _, n) -> max acc n)
           0 all_entries
         = 8 );
    ( "64 entries at depth >= 4",
      List.length
        (List.filter (fun (_, _, _, n) -> n >= 4)
           all_entries)
      = 64 );
    ( "6 helpers both If and Matches_macro, 4 both \
       Match and Matches_macro",
      cases_with_both [ If ] [ Matches_macro ] = 6
      && cases_with_both [ Match ] [ Matches_macro ]
         = 4
      && cases_with_both [ Loop ] [ Continue ] = 2
      && cases_with_both [ Return ] [ Let_else ] = 6 );
  ]
