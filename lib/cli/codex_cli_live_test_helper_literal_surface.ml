(* Cli completeness deepening round 38: live-test
   helper-body scalar-literal surface
   (2026-12-25; upstream 52baeae).

   Remaining untranscribed cli surface was 0; rounds
   20/22/24/26-37 transcribed the helper definitions,
   imports, attributes and helper-body async/time,
   filesystem, JSON, network, environment/
   configuration, process-launch, assertion/failure,
   text, collection/iterator, conversion/ownership,
   control-flow and macro-invocation surfaces, but no
   round extracted the scalar constants the 141
   helper fns themselves spell -- the timeout budgets,
   mock status codes and expect counts, terminal
   sizes, tuple step flags and None placeholders that
   decide what the scenario builders actually do,
   each previously counted only as the argument of
   its own round's taxonomy.  This module transcribes
   that surface 1:1 per helper, in body order, over
   all 67 live-test .rs files (string/comment/
   raw-string aware, nested fn bodies excluded from
   their parent and counted in their own row, closure
   bodies included; digits inside type names such as
   u64/i32 and tuple-field indices such as self.0 are
   not literals and never counted; the fn census
   reconciles exactly 565 = 424 cases + 141 helpers,
   the (file, name, line) row set and order equal the
   round-20 Helper_fn set and the round-37 rows
   exactly with async agreement): 291 entries in 60
   helpers, the other 81 spelling no scalar constant
   in-body.  Async-led: 35 of 55 async helpers carry
   entries (215) against 25 of 86 sync (76).  Domains
   integration 197 entries in 38 helpers, exec 79/15,
   support 12/5, doctor 3/2; 39 files define helpers,
   23 carry entries; max 65 in worktree_start_and_
   fork, then assert_pat_registry_reload 30 and
   unix_sock_body 26 -- the three hold 121 of the 291.
   The strings are the literal as written and the
   syntactic context (path:/method:/free:/macro: head
   of the enclosing call, field:<name>, tuple,
   comparison, json_value, index, array[_repeat],
   range_bound, operand:<op>, block/arm value,
   let_init, assignment, return), the int is the
   literal value (bool 1/0, char/byte codepoint,
   None 0, 0o644 = 420, 60_000 = 60000).

   - Integer_literal 173 in 39 helpers, 42 distinct
     spellings: 0 x39, 1 x29, 200 x19, 10 x10, 30 x9,
     2 x8, 45 and 4000 x5, 40 and 120 x4; status
     codes 401/503 x2, 400/403/502 singletons
     plus the JSON-RPC error codes 32600/32601/32603
     as negated operands; suffixed only 0i32/0u8 x2
     each (unix_sock_body arrays), underscored only
     60_000, radix only 0o644 (set_mode), no float,
     hex or binary literal anywhere.  Contexts:
     path:from_secs 26 and path:from_millis 6 (the
     Duration budgets, plus the conditional
     from_secs(if .. 90 else 45) block pair),
     path:new 26 (22 mock status codes, terminal
     120 and one 40), comparison 14 (0 x11), index 12
     (0 x8, 1 x4), macro:assert_eq 9, method:expect
     8, method:with_priority and method:take 7 each,
     range_bound 5, array/array_repeat 5 each.
   - Bool_literal 69 in 23 (false 39, true 30):
     tuple element 23 (false 17, true 6, all in
     worktree_start_and_fork step tuples bar 2),
     json_value 10, method:kill_on_drop 8 (every one
     true), free:Ok 7, path:Bool 5 (Value::Bool),
     let_init and assignment 3 each; no bool pattern,
     no condition-position bool -- helpers pass flags,
     they never branch on a literal.
   - None_literal 42 in 17, construction only, never
     a pattern: field value 20 (phase x2, the sandbox
     request placeholders), block tail 6, free:Ok 5,
     operand:& 5 (borrowed None arguments), arm_value
     and let_init and path:new 2 each.  The one
     qualified SandboxType::None in
     spawn_command_under_sandbox is an enum variant,
     not the Option unit, and is excluded here.
   - Char_literal 6 in 4, all method arguments:
     replace('\\') x2 and replace('/') in
     worktree_start_and_fork, starts_with('Z') on the
     ps stat column, starts_with('['), split_once
     (':'); Byte_literal 1, push(b'\n') in
     send_json_line.  No other char/byte literal.
   - Contexts in all: path: 70, method: 44, field:
     32, tuple 25, comparison 16, free: 16, macro:
     and json_value 13 each, index 12, operand: 11,
     block_value 9, let_init 6, range_bound/array/
     array_repeat 5 each, arm_value 4, assignment 3,
     return 2; 67 distinct details, path:new 28 the
     mode; 51 distinct (kind, spelling) subjects.
     Kinds per helper: 42 carry one kind, 14 two,
     2 three, 2 all four scalar kinds bar byte;
     11 helpers both Integer and Bool, 8 Integer and
     None, 5 Bool and None.  Doctor entries are only
     the local_provider tuple (200, 401) pair and one
     from_secs(45).
   - Outside the taxonomy, counted here: string
     literals 1950, byte strings 63, raw strings 18
     and 1 raw byte string in helper bodies (their
     contents belong to the text/fixture rounds and
     are never copied), json null and unit () are not
     scalar spellings, float/hex/binary literals 0.

   Recheck of rounds 26/28/29/31/33/37 against this
   extractor (registered, earlier rounds not
   rewritten): round 26 Duration_ctor 33 in 16
   reproduces as 34 literals -- from_secs 30 x9,
   10 x6, 45 x4, 5 x3, 1 x2, 11/15 singletons,
   from_millis 10 x3, 50/250/25 singletons, and the
   conditional 90/45 pair inside one ctor; round 29
   Template_new 24 reproduces as 22 literal status
   codes under path:new (200 x16, 503 x2, 400/401/
   403/502) plus 2 variable-status ctors, Mock_
   expect 10 as method:expect 8 (1 x6, 2, 0) plus
   the expect(1..) range bound and 1 variable, Mock_
   priority 10 with 7 literal with_priority values;
   round 31 kill_on_drop 8 always true reproduces
   exactly; round 33 take literal 4000 x5 and 200
   reproduces, with one further take(4096) its prose
   did not separate, and its starts_with('Z') char
   argument is the Char_literal above; round 28's
   dynamic-key {(flag): false} is one of the 13
   json_value entries.  The漏登记 is the scalar
   layer itself: 291 constants no round registered
   as a surface, in particular the 23 tuple step
   flags, 42 constructed Nones, 6 char + 1 byte
   literals, 0o644 and 60_000.  No production
   deviation found this round.  Goldens cross-check
   the row set against the round-20 Helper_fn
   registry and the round-37 rows (exact set and
   order equality on file/name/line, async
   agreement), pin every aggregate and per-domain
   split, the subject/context shapes and overlaps.
   Nothing here runs a test; live replay of the 424
   stays with the differential loop.

   Reuse: ococ has no codex live-test surface;
   nothing carried verbatim per lion criterion, no
   link to ocaml_opencode_lib.  New-write share:
   100% (helper literal data is upstream semantics
   copied 1:1; spellings, contexts and values only,
   no string or fixture contents). *)

type helper_literal_kind =
  | Integer_literal
  | Bool_literal
  | None_literal
  | Char_literal
  | Byte_literal

type helper_literal_domain =
  | Doctor_helper
  | Integration_helper
  | Exec_helper
  | Support_helper

type live_helper_literal_case = {
  hl_file : string;
  hl_name : string;
  hl_line : int;
  hl_async : bool;
  hl_entries :
    (helper_literal_kind * string * string * int) list;
      (* kind, literal as written, context, value,
         in body order *)
}

let hl file name line async_ entries =
  {
    hl_file = file;
    hl_name = name;
    hl_line = line;
    hl_async = async_;
    hl_entries = entries;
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

let live_helper_literal_cases =
  [


    (* cli/tests/app_server.rs *)
    hl "cli/tests/app_server.rs" "codex_command" 14 false
      [];

    (* cli/tests/app_server_daemon/package.rs *)
    hl "cli/tests/app_server_daemon/package.rs" "packaged_daemon_launch" 21 false
      [(None_literal, "None", "block_value", 0); (Bool_literal, "false", "macro:assert_eq", 0)];

    (* cli/tests/app_server_daemon/support.rs *)
    hl "cli/tests/app_server_daemon/support.rs" "new" 24 false
      [(None_literal, "None", "field:unmanaged", 0)];
    hl "cli/tests/app_server_daemon/support.rs" "command" 75 false
      [];
    hl "cli/tests/app_server_daemon/support.rs" "lifecycle" 81 false
      [];
    hl "cli/tests/app_server_daemon/support.rs" "pid" 94 false
      [];
    hl "cli/tests/app_server_daemon/support.rs" "drop" 104 false
      [];
    hl "cli/tests/app_server_daemon/support.rs" "signal" 116 false
      [(Integer_literal, "0", "comparison", 0)];
    hl "cli/tests/app_server_daemon/support.rs" "wait_for_exit" 126 false
      [(Integer_literal, "30", "path:from_secs", 30); (Char_literal, "'Z'", "method:starts_with", 90); (Integer_literal, "50", "path:from_millis", 50)];

    (* cli/tests/app_server_daemon_windows.rs *)
    hl "cli/tests/app_server_daemon_windows.rs" "drop" 56 false
      [];

    (* cli/tests/cloud_config.rs *)
    hl "cli/tests/cloud_config.rs" "for_backend" 59 true
      [(None_literal, "None", "free:Ok", 0)];
    hl "cli/tests/cloud_config.rs" "new" 105 true
      [(None_literal, "None", "free:Ok", 0); (Integer_literal, "200", "path:new", 200); (Integer_literal, "1", "method:expect", 1)];
    hl "cli/tests/cloud_config.rs" "command" 142 false
      [(Bool_literal, "true", "method:kill_on_drop", 1)];
    hl "cli/tests/cloud_config.rs" "output" 160 true
      [];
    hl "cli/tests/cloud_config.rs" "assert_user_config_unchanged" 173 false
      [];
    hl "cli/tests/cloud_config.rs" "mock_startup_bundle" 475 true
      [(Integer_literal, "1", "range_bound", 1)];
    hl "cli/tests/cloud_config.rs" "successful_json" 535 true
      [];
    hl "cli/tests/cloud_config.rs" "check_registration" 764 true
      [(Integer_literal, "200", "free:mock_startup_bundle", 200); (Integer_literal, "400", "path:new", 400); (Integer_literal, "30", "path:from_secs", 30)];

    (* cli/tests/common/remote_exec.rs *)
    hl "cli/tests/common/remote_exec.rs" "start" 38 true
      [(Integer_literal, "30", "path:from_secs", 30); (Integer_literal, "10", "path:from_millis", 10); (Bool_literal, "false", "field:required_human_approval", 0); (Bool_literal, "true", "field:experimental_api", 1); (Bool_literal, "false", "field:mcp_server_openai_form_elicitation", 0); (Integer_literal, "1", "path:Integer", 1)];
    hl "cli/tests/common/remote_exec.rs" "caller_command" 109 false
      [(Bool_literal, "true", "method:kill_on_drop", 1)];

    (* cli/tests/daemon_startup.rs *)
    hl "cli/tests/daemon_startup.rs" "check_terminal_resume_procfs" 16 false
      [(Integer_literal, "0", "comparison", 0)];
    hl "cli/tests/daemon_startup.rs" "daemon_startup" 241 true
      [(Bool_literal, "false", "let_init", 0); (None_literal, "None", "block_value", 0); (None_literal, "None", "block_value", 0); (None_literal, "None", "operand:&", 0); (Integer_literal, "40", "field:rows", 40); (Integer_literal, "120", "field:cols", 120); (Integer_literal, "40", "path:new", 40); (Integer_literal, "120", "path:new", 120); (Integer_literal, "0", "path:new", 0); (Integer_literal, "90", "block_value", 90); (Integer_literal, "45", "block_value", 45); (Integer_literal, "250", "path:from_millis", 250); (Bool_literal, "true", "comparison", 1); (Bool_literal, "true", "method:kill_on_drop", 1); (Integer_literal, "1", "comparison", 1); (Bool_literal, "false", "json_value", 0); (Integer_literal, "0", "comparison", 0); (Char_literal, "':'", "method:split_once", 58); (Integer_literal, "60", "comparison", 60); (Integer_literal, "5", "path:from_secs", 5); (Integer_literal, "0", "comparison", 0); (None_literal, "None", "arm_value", 0); (Bool_literal, "false", "path:Bool", 0); (Bool_literal, "true", "path:Bool", 1)];

    (* cli/tests/debug_clear_memories.rs *)
    hl "cli/tests/debug_clear_memories.rs" "codex_command" 9 false
      [];

    (* cli/tests/debug_models.rs *)
    hl "cli/tests/debug_models.rs" "codex_command" 6 false
      [];

    (* cli/tests/doctor_enterprise_network.rs *)
    hl "cli/tests/doctor_enterprise_network.rs" "local_provider" 24 true
      [(Integer_literal, "200", "tuple", 200); (Integer_literal, "401", "tuple", 401)];
    hl "cli/tests/doctor_enterprise_network.rs" "local_command" 46 false
      [];
    hl "cli/tests/doctor_enterprise_network.rs" "doctor_report" 454 false
      [];

    (* cli/tests/doctor_path_safety.rs *)
    hl "cli/tests/doctor_path_safety.rs" "new" 36 false
      [];
    hl "cli/tests/doctor_path_safety.rs" "command" 118 false
      [(Integer_literal, "45", "path:from_secs", 45)];

    (* cli/tests/exec_server.rs *)
    hl "cli/tests/exec_server.rs" "codex_command" 64 false
      [];
    hl "cli/tests/exec_server.rs" "assert_pat_registry_reload" 219 true
      [(Integer_literal, "200", "path:new", 200); (Integer_literal, "1", "method:expect", 1); (Integer_literal, "200", "path:new", 200); (Bool_literal, "false", "json_value", 0); (Integer_literal, "1", "method:with_priority", 1); (Integer_literal, "2", "method:up_to_n_times", 2); (Integer_literal, "2", "method:expect", 2); (Integer_literal, "503", "path:new", 503); (Integer_literal, "10", "method:with_priority", 10); (Integer_literal, "0", "method:expect", 0); (Integer_literal, "503", "path:new", 503); (Integer_literal, "1", "method:with_priority", 1); (Integer_literal, "1", "method:up_to_n_times", 1); (Integer_literal, "1", "method:expect", 1); (Integer_literal, "200", "path:new", 200); (Bool_literal, "false", "json_value", 0); (Integer_literal, "11", "path:from_secs", 11); (Integer_literal, "2", "method:with_priority", 2); (Integer_literal, "1", "method:expect", 1); (Integer_literal, "2", "arm_value", 2); (Integer_literal, "1", "arm_value", 1); (Integer_literal, "502", "path:new", 502); (Integer_literal, "1", "method:with_priority", 1); (Integer_literal, "1", "method:up_to_n_times", 1); (Integer_literal, "1", "method:expect", 1); (Integer_literal, "403", "path:new", 403); (Integer_literal, "2", "method:with_priority", 2); (Integer_literal, "1", "operand:-", 1); (Bool_literal, "true", "method:kill_on_drop", 1); (Integer_literal, "30", "path:from_secs", 30)];
    hl "cli/tests/exec_server.rs" "accept_parent_lifetime_websocket" 1041 true
      [];
    hl "cli/tests/exec_server.rs" "registered_parent_lifetime_executor_public_key" 1054 true
      [];
    hl "cli/tests/exec_server.rs" "proxy_parent_lifetime_relay" 1069 true
      [];
    hl "cli/tests/exec_server.rs" "send_json_line" 1241 true
      [(Byte_literal, "b'\\n'", "method:push", 10)];
    hl "cli/tests/exec_server.rs" "wait_for_response" 1300 true
      [(Integer_literal, "0", "comparison", 0)];
    hl "cli/tests/exec_server.rs" "assert_metric_point" 1320 false
      [];

    (* cli/tests/features.rs *)
    hl "cli/tests/features.rs" "codex_command" 22 false
      [];

    (* cli/tests/login.rs *)
    hl "cli/tests/login.rs" "codex_command" 33 false
      [];
    hl "cli/tests/login.rs" "workload_identity_command" 39 false
      [];
    hl "cli/tests/login.rs" "write_file_auth_config" 51 false
      [];
    hl "cli/tests/login.rs" "read_auth_json" 59 false
      [];

    (* cli/tests/marketplace_add.rs *)
    hl "cli/tests/marketplace_add.rs" "codex_command" 11 false
      [];
    hl "cli/tests/marketplace_add.rs" "write_marketplace_source" 17 false
      [];

    (* cli/tests/marketplace_remove.rs *)
    hl "cli/tests/marketplace_remove.rs" "codex_command" 12 false
      [];
    hl "cli/tests/marketplace_remove.rs" "configured_marketplace_update" 18 false
      [];
    hl "cli/tests/marketplace_remove.rs" "write_installed_marketplace" 27 false
      [];

    (* cli/tests/marketplace_upgrade.rs *)
    hl "cli/tests/marketplace_upgrade.rs" "codex_command" 10 false
      [];

    (* cli/tests/mcp_add_remove.rs *)
    hl "cli/tests/mcp_add_remove.rs" "codex_command" 17 false
      [];

    (* cli/tests/mcp_list.rs *)
    hl "cli/tests/mcp_list.rs" "codex_command" 32 false
      [];
    hl "cli/tests/mcp_list.rs" "configure_http_oauth_server" 38 true
      [];

    (* cli/tests/mcp_login.rs *)
    hl "cli/tests/mcp_login.rs" "new" 41 true
      [];
    hl "cli/tests/mcp_login.rs" "with_scopes" 45 true
      [];
    hl "cli/tests/mcp_login.rs" "mount_oauth" 75 true
      [(Integer_literal, "200", "path:new", 200); (Bool_literal, "true", "json_value", 1); (Integer_literal, "200", "path:new", 200)];
    hl "cli/tests/mcp_login.rs" "mount_resource_metadata" 112 true
      [(Integer_literal, "401", "path:new", 401); (Integer_literal, "200", "path:new", 200)];
    hl "cli/tests/mcp_login.rs" "start" 136 true
      [(Bool_literal, "true", "method:kill_on_drop", 1); (Integer_literal, "1", "path:from_secs", 1); (Integer_literal, "4096", "method:take", 4096)];
    hl "cli/tests/mcp_login.rs" "read_authorization_url" 173 true
      [(Integer_literal, "0", "comparison", 0)];
    hl "cli/tests/mcp_login.rs" "callback" 201 false
      [];
    hl "cli/tests/mcp_login.rs" "finish" 212 true
      [];
    hl "cli/tests/mcp_login.rs" "assert_no_browser_exchanges_pasted_callback_and_saves_credentials" 332 true
      [(Integer_literal, "1", "macro:assert_eq", 1); (Integer_literal, "0", "index", 0); (Integer_literal, "43", "range_bound", 43); (Integer_literal, "128", "range_bound", 128)];

    (* cli/tests/plugin_cli.rs *)
    hl "cli/tests/plugin_cli.rs" "marketplace_list_row" 38 false
      [];
    hl "cli/tests/plugin_cli.rs" "codex_command" 46 false
      [];
    hl "cli/tests/plugin_cli.rs" "codex_command_in" 53 false
      [];
    hl "cli/tests/plugin_cli.rs" "configured_local_marketplace" 59 false
      [(None_literal, "None", "field:ref_name", 0)];
    hl "cli/tests/plugin_cli.rs" "write_plugins_enabled_config" 68 false
      [];
    hl "cli/tests/plugin_cli.rs" "write_marketplace_source_with_manifest" 78 false
      [];
    hl "cli/tests/plugin_cli.rs" "write_marketplace_source" 99 false
      [];
    hl "cli/tests/plugin_cli.rs" "write_marketplace_source_with_explicit_empty_products" 117 false
      [];
    hl "cli/tests/plugin_cli.rs" "setup_local_marketplace" 138 false
      [];
    hl "cli/tests/plugin_cli.rs" "setup_unconfigured_local_marketplace" 152 false
      [];
    hl "cli/tests/plugin_cli.rs" "setup_local_marketplace_with_explicit_empty_products" 160 false
      [];
    hl "cli/tests/plugin_cli.rs" "setup_configured_marketplace_without_manifest" 174 false
      [];
    hl "cli/tests/plugin_cli.rs" "setup_configured_marketplace_with_malformed_manifest" 187 false
      [];
    hl "cli/tests/plugin_cli.rs" "setup_local_marketplace_with_implicit_system_roots" 209 false
      [];
    hl "cli/tests/plugin_cli.rs" "setup_custom_marketplace_under_implicit_system_root" 244 false
      [];
    hl "cli/tests/plugin_cli.rs" "remove_installed_plugin_config" 264 false
      [(Bool_literal, "false", "let_init", 0); (Bool_literal, "true", "assignment", 1); (Char_literal, "'['", "method:starts_with", 91); (Bool_literal, "false", "assignment", 0)];
    hl "cli/tests/plugin_cli.rs" "setup_configured_local_marketplace_with_missing_source" 288 false
      [];
    hl "cli/tests/plugin_cli.rs" "setup_configured_local_marketplace_with_invalid_name" 302 false
      [];
    hl "cli/tests/plugin_cli.rs" "assert_configured_marketplace_snapshot_failure" 317 false
      [];
    hl "cli/tests/plugin_cli.rs" "assert_marketplace_failure" 332 false
      [];
    hl "cli/tests/plugin_cli.rs" "assert_plugin_list_succeeds_when_stdout_closes_early" 654 true
      [(Integer_literal, "0", "range_bound", 0); (Integer_literal, "1024", "comparison", 1024); (Integer_literal, "1024", "operand:*", 1024); (Integer_literal, "0", "array", 0); (Integer_literal, "1", "array_repeat", 1)];
    hl "cli/tests/plugin_cli.rs" "sample_remote_plugin_bundle" 1194 false
      [(Integer_literal, "0o644", "method:set_mode", 420)];
    hl "cli/tests/plugin_cli.rs" "new" 1222 true
      [(Integer_literal, "200", "path:new", 200)];
    hl "cli/tests/plugin_cli.rs" "write_local_curated_marketplace" 1262 false
      [(Bool_literal, "false", "json_value", 0); (Bool_literal, "false", "json_value", 0)];
    hl "cli/tests/plugin_cli.rs" "run" 1295 true
      [];
    hl "cli/tests/plugin_cli.rs" "success" 1309 true
      [];
    hl "cli/tests/plugin_cli.rs" "expected_remote_installation" 1320 false
      [(Bool_literal, "true", "json_value", 1)];

    (* cli/tests/queue.rs *)
    hl "cli/tests/queue.rs" "socket_test_home" 31 false
      [];
    hl "cli/tests/queue.rs" "respond_to_queue_request" 40 true
      [(Bool_literal, "true", "macro:assert_eq", 1); (Integer_literal, "32601", "operand:-", 32601); (Integer_literal, "32600", "operand:-", 32600); (Integer_literal, "32603", "operand:-", 32603)];
    hl "cli/tests/queue.rs" "run_remote_queue_command" 225 true
      [(Integer_literal, "5", "path:from_secs", 5)];
    hl "cli/tests/queue.rs" "wait_for_socket" 273 true
      [(Integer_literal, "30", "path:from_secs", 30); (Integer_literal, "10", "path:from_millis", 10)];
    hl "cli/tests/queue.rs" "assert_queue_rejects_daemon_bypass" 991 true
      [];

    (* cli/tests/rollout_trace.rs *)
    hl "cli/tests/rollout_trace.rs" "reduce_with_recording_binary" 333 true
      [];

    (* cli/tests/sandbox_cloud_config.rs *)
    hl "cli/tests/sandbox_cloud_config.rs" "run_cloud_sandbox" 253 true
      [(None_literal, "None", "free:Ok", 0)];
    hl "cli/tests/sandbox_cloud_config.rs" "run_cloud_sandbox_command" 271 true
      [(None_literal, "None", "free:Ok", 0); (Integer_literal, "200", "path:new", 200); (Integer_literal, "1", "method:expect", 1); (Integer_literal, "71", "free:Some", 71)];

    (* cli/tests/sandbox_network_proxy.rs *)
    hl "cli/tests/sandbox_network_proxy.rs" "sandbox_unavailable" 18 false
      [(Bool_literal, "true", "free:Ok", 1); (Bool_literal, "true", "free:Ok", 1); (Bool_literal, "false", "free:Ok", 0)];

    (* cli/tests/sandbox_tty.rs *)
    hl "cli/tests/sandbox_tty.rs" "run_probe" 93 true
      [(None_literal, "None", "operand:&", 0); (Bool_literal, "false", "let_init", 0); (Integer_literal, "30", "path:from_secs", 30); (Bool_literal, "true", "assignment", 1); (Integer_literal, "0", "macro:assert_eq", 0)];

    (* cli/tests/shared_sandbox_launcher.rs *)
    hl "cli/tests/shared_sandbox_launcher.rs" "sandbox_available" 29 false
      [(Bool_literal, "false", "free:Ok", 0); (Bool_literal, "true", "free:Ok", 1)];
    hl "cli/tests/shared_sandbox_launcher.rs" "sandbox_available" 46 false
      [(Bool_literal, "false", "free:Ok", 0); (Bool_literal, "true", "free:Ok", 1)];
    hl "cli/tests/shared_sandbox_launcher.rs" "spawn_launcher" 95 false
      [(Bool_literal, "true", "method:kill_on_drop", 1)];
    hl "cli/tests/shared_sandbox_launcher.rs" "start_launcher" 111 true
      [];
    hl "cli/tests/shared_sandbox_launcher.rs" "next_event" 120 true
      [(Integer_literal, "45", "path:from_secs", 45)];
    hl "cli/tests/shared_sandbox_launcher.rs" "stop_launcher" 160 true
      [(Integer_literal, "10", "path:from_secs", 10)];

    (* cli/tests/update.rs *)
    hl "cli/tests/update.rs" "codex_command" 6 false
      [];

    (* cli/tests/worktree.rs *)
    hl "cli/tests/worktree.rs" "git" 20 false
      [];
    hl "cli/tests/worktree.rs" "feed" 44 false
      [(Integer_literal, "0", "method:remove", 0)];
    hl "cli/tests/worktree.rs" "rejected_start" 77 true
      [(None_literal, "None", "operand:&", 0); (Integer_literal, "40", "field:rows", 40); (Integer_literal, "120", "field:cols", 120); (Integer_literal, "45", "path:from_secs", 45); (Integer_literal, "0", "comparison", 0); (Integer_literal, "200", "method:take", 200); (Integer_literal, "4000", "method:take", 4000); (Integer_literal, "0", "macro:assert_ne", 0)];
    hl "cli/tests/worktree.rs" "worktree_start_and_fork" 151 true
      [(None_literal, "None", "block_value", 0); (None_literal, "None", "let_init", 0); (Bool_literal, "false", "tuple", 0); (Bool_literal, "false", "tuple", 0); (Bool_literal, "false", "tuple", 0); (Bool_literal, "false", "tuple", 0); (Bool_literal, "true", "tuple", 1); (Bool_literal, "false", "tuple", 0); (Bool_literal, "false", "tuple", 0); (Bool_literal, "false", "tuple", 0); (Bool_literal, "true", "tuple", 1); (Bool_literal, "true", "tuple", 1); (Bool_literal, "false", "tuple", 0); (Bool_literal, "false", "tuple", 0); (Bool_literal, "false", "tuple", 0); (Bool_literal, "false", "tuple", 0); (Bool_literal, "true", "tuple", 1); (Bool_literal, "false", "tuple", 0); (Bool_literal, "false", "tuple", 0); (Bool_literal, "false", "tuple", 0); (Bool_literal, "false", "tuple", 0); (Bool_literal, "true", "tuple", 1); (Integer_literal, "200", "path:new", 200); (Integer_literal, "200", "path:new", 200); (Integer_literal, "200", "path:new", 200); (None_literal, "None", "operand:&", 0); (Integer_literal, "40", "field:rows", 40); (Integer_literal, "120", "field:cols", 120); (Integer_literal, "45", "path:from_secs", 45); (Integer_literal, "10", "path:from_secs", 10); (Integer_literal, "0", "macro:assert_ne", 0); (Integer_literal, "10", "path:from_secs", 10); (Integer_literal, "25", "path:from_millis", 25); (Integer_literal, "10", "path:from_secs", 10); (Integer_literal, "80", "field:rows", 80); (Integer_literal, "240", "field:cols", 240); (Integer_literal, "30", "path:from_secs", 30); (Integer_literal, "10", "path:from_secs", 10); (Integer_literal, "15", "path:from_secs", 15); (Integer_literal, "4000", "method:take", 4000); (Integer_literal, "10", "path:from_secs", 10); (Integer_literal, "30", "path:from_secs", 30); (Integer_literal, "1", "path:from_secs", 1); (Integer_literal, "0", "index", 0); (Integer_literal, "1", "macro:assert_eq", 1); (Integer_literal, "1", "macro:assert_eq", 1); (Integer_literal, "2", "macro:assert_eq", 2); (Integer_literal, "1", "macro:assert_eq", 1); (Integer_literal, "4000", "method:take", 4000); (Integer_literal, "4000", "method:take", 4000); (Integer_literal, "4000", "method:take", 4000); (Char_literal, "'\\\\'", "method:replace", 92); (Char_literal, "'\\\\'", "method:replace", 92); (None_literal, "None", "arm_value", 0); (Bool_literal, "false", "path:Bool", 0); (Bool_literal, "false", "tuple", 0); (Bool_literal, "true", "path:Bool", 1); (Bool_literal, "false", "tuple", 0); (Bool_literal, "true", "path:Bool", 1); (Bool_literal, "true", "tuple", 1); (Bool_literal, "true", "comparison", 1); (Integer_literal, "200", "path:new", 200); (Integer_literal, "1", "method:with_priority", 1); (Integer_literal, "200", "path:new", 200); (Char_literal, "'/'", "method:replace", 47)];
    hl "cli/tests/worktree.rs" "drop" 279 false
      [];

    (* exec/tests/event_processor_with_json_output.rs *)
    hl "exec/tests/event_processor_with_json_output.rs" "final_answer_events" 1596 false
      [(None_literal, "None", "field:phase", 0)];
    hl "exec/tests/event_processor_with_json_output.rs" "check_streamed_final_message" 1831 false
      [(None_literal, "None", "path:new", 0); (None_literal, "None", "field:file_environment", 0); (None_literal, "None", "field:moderation", 0); (None_literal, "None", "field:phase", 0); (None_literal, "None", "field:memory_citation", 0); (None_literal, "None", "field:delivery", 0); (None_literal, "None", "field:questions", 0); (None_literal, "None", "field:intelligent_ui", 0); (None_literal, "None", "path:new", 0); (Integer_literal, "0", "path:new", 0); (None_literal, "None", "field:client_turn_id", 0); (None_literal, "None", "field:root_turn_id", 0); (None_literal, "None", "field:error", 0); (None_literal, "None", "field:started_at", 0); (None_literal, "None", "field:completed_at", 0); (None_literal, "None", "field:duration_ms", 0)];

    (* exec/tests/suite/approval_policy.rs *)
    hl "exec/tests/suite/approval_policy.rs" "run_exec_with_config" 7 true
      [];
    hl "exec/tests/suite/approval_policy.rs" "run_exec_with_auto_review_config" 34 true
      [];

    (* exec/tests/suite/completion_backfill_tests.rs *)
    hl "exec/tests/suite/completion_backfill_tests.rs" "body_contains" 17 false
      [];

    (* exec/tests/suite/daybreak.rs *)
    hl "exec/tests/suite/daybreak.rs" "started_thread" 9 false
      [];
    hl "exec/tests/suite/daybreak.rs" "configured_daybreak_exec" 225 true
      [(Bool_literal, "true", "json_value", 1); (Integer_literal, "0", "json_value", 0); (Bool_literal, "false", "json_value", 0); (Integer_literal, "10000", "json_value", 10000); (Integer_literal, "200", "path:new", 200); (Integer_literal, "200", "path:new", 200)];

    (* exec/tests/suite/ephemeral.rs *)
    hl "exec/tests/suite/ephemeral.rs" "exec_sse_response" 10 false
      [];
    hl "exec/tests/suite/ephemeral.rs" "session_rollout_count" 18 false
      [(Integer_literal, "0", "return", 0)];

    (* exec/tests/suite/resume.rs *)
    hl "exec/tests/suite/resume.rs" "find_session_file_containing_marker" 20 false
      [(None_literal, "None", "block_value", 0)];
    hl "exec/tests/suite/resume.rs" "extract_conversation_id" 68 false
      [];
    hl "exec/tests/suite/resume.rs" "last_user_image_count" 80 false
      [(Integer_literal, "0", "let_init", 0)];
    hl "exec/tests/suite/resume.rs" "exec_sse_response" 113 false
      [];
    hl "exec/tests/suite/resume.rs" "mount_exec_responses" 123 true
      [(Integer_literal, "0", "range_bound", 0)];

    (* exec/tests/suite/sandbox.rs *)
    hl "exec/tests/suite/sandbox.rs" "spawn_command_under_sandbox" 15 true
      [(None_literal, "None", "let_init", 0); (Integer_literal, "1000", "field:expiration", 1000); (None_literal, "None", "field:network", 0); (None_literal, "None", "field:network_environment_id", 0); (None_literal, "None", "field:justification", 0); (None_literal, "None", "field:arg0", 0); (None_literal, "None", "operand:&", 0); (Bool_literal, "false", "free:build_exec_request", 0); (Bool_literal, "true", "method:kill_on_drop", 1)];
    hl "exec/tests/suite/sandbox.rs" "linux_sandbox_test_env" 101 true
      [(None_literal, "None", "block_value", 0)];
    hl "exec/tests/suite/sandbox.rs" "can_apply_linux_sandbox_policy" 124 true
      [(Bool_literal, "false", "return", 0); (Bool_literal, "false", "method:unwrap_or", 0)];
    hl "exec/tests/suite/sandbox.rs" "unix_sock_body" 419 false
      [(Integer_literal, "0i32", "array", 0); (Integer_literal, "2", "array_repeat", 2); (Integer_literal, "0", "path:socketpair", 0); (Integer_literal, "0", "macro:assert_eq", 0); (Integer_literal, "0", "index", 0); (Integer_literal, "0", "comparison", 0); (Integer_literal, "0u8", "array", 0); (Integer_literal, "64", "array_repeat", 64); (Integer_literal, "1", "index", 1); (Integer_literal, "0", "path:recvfrom", 0); (Integer_literal, "0", "comparison", 0); (Integer_literal, "0i32", "array", 0); (Integer_literal, "2", "array_repeat", 2); (Integer_literal, "0", "path:socketpair", 0); (Integer_literal, "0", "macro:assert_eq", 0); (Integer_literal, "0", "index", 0); (Integer_literal, "0", "comparison", 0); (Integer_literal, "0u8", "array", 0); (Integer_literal, "64", "array_repeat", 64); (Integer_literal, "1", "index", 1); (Integer_literal, "0", "path:recv", 0); (Integer_literal, "0", "comparison", 0); (Integer_literal, "0", "index", 0); (Integer_literal, "1", "index", 1); (Integer_literal, "0", "index", 0); (Integer_literal, "1", "index", 1)];
    hl "exec/tests/suite/sandbox.rs" "run_code_under_sandbox" 505 true
      [(None_literal, "None", "free:Ok", 0)];

    (* exec/tests/suite/seatbelt.rs *)
    hl "exec/tests/suite/seatbelt.rs" "workspace_fixture" 122 false
      [];
    hl "exec/tests/suite/seatbelt.rs" "permission_profile" 133 false
      [];
    hl "exec/tests/suite/seatbelt.rs" "denied_glob_profile" 154 false
      [];
    hl "exec/tests/suite/seatbelt.rs" "run_sandboxed_command" 164 true
      [];
    hl "exec/tests/suite/seatbelt.rs" "run_path_command" 184 true
      [];
    hl "exec/tests/suite/seatbelt.rs" "assert_denied_read" 198 true
      [];
    hl "exec/tests/suite/seatbelt.rs" "assert_file_contents" 212 false
      [];
    hl "exec/tests/suite/seatbelt.rs" "run_shell_command" 216 true
      [];
    hl "exec/tests/suite/seatbelt.rs" "run_after_policy_applied" 236 true
      [(Integer_literal, "5", "path:from_secs", 5); (Integer_literal, "10", "path:from_millis", 10)];

    (* exec/tests/suite/server_error_exit.rs *)
    hl "exec/tests/suite/server_error_exit.rs" "command" 33 false
      [(Bool_literal, "true", "method:kill_on_drop", 1)];
    hl "exec/tests/suite/server_error_exit.rs" "check_sigterm_cleanup" 102 true
      [(Integer_literal, "112", "method:repeat", 112); (Integer_literal, "1024", "operand:*", 1024); (Bool_literal, "false", "json_value", 0); (Integer_literal, "60_000", "json_value", 60000); (Integer_literal, "0", "index", 0); (Integer_literal, "8192", "block_value", 8192); (Integer_literal, "30", "path:from_secs", 30); (Integer_literal, "1", "free:Some", 1); (Integer_literal, "0", "index", 0); (Integer_literal, "0", "macro:assert_eq", 0)];

    (* exec/tests/suite/worktree.rs *)
    hl "exec/tests/suite/worktree.rs" "git" 24 false
      [];
    hl "exec/tests/suite/worktree.rs" "started_thread" 43 false
      [];
  ]


let live_helper_literal_case_count =
  List.length live_helper_literal_cases

let key file name line =
  file ^ "\t" ^ name ^ "\t" ^ string_of_int line

let row_keys =
  List.sort String.compare
    (List.map
       (fun c -> key c.hl_file c.hl_name c.hl_line)
       live_helper_literal_cases)

let all_entries =
  List.concat_map (fun c -> c.hl_entries)
    live_helper_literal_cases

let kind_count kind =
  List.length
    (List.filter (fun (k, _, _, _) -> k = kind)
       all_entries)

let kind_cases kind =
  List.length
    (List.filter
       (fun c ->
         List.exists (fun (k, _, _, _) -> k = kind)
           c.hl_entries)
       live_helper_literal_cases)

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

let detail_subject_count detail subject =
  List.length
    (List.filter
       (fun (_, s, d, _) -> d = detail && s = subject)
       all_entries)

let kind_detail_count kind detail =
  List.length
    (List.filter
       (fun (k, _, d, _) -> k = kind && d = detail)
       all_entries)

let distinct strings =
  List.length (List.sort_uniq String.compare strings)

let cases_with_both kinds1 kinds2 =
  List.length
    (List.filter
       (fun c ->
         List.exists
           (fun (k, _, _, _) -> List.mem k kinds1)
           c.hl_entries
         && List.exists
              (fun (k, _, _, _) -> List.mem k kinds2)
              c.hl_entries)
       live_helper_literal_cases)

let domain_entries domain =
  List.fold_left
    (fun acc c ->
      acc
      + if domain_of_file c.hl_file = domain then
          List.length c.hl_entries
        else 0)
    0 live_helper_literal_cases

let domain_cases domain =
  List.length
    (List.filter
       (fun c ->
         domain_of_file c.hl_file = domain
         && c.hl_entries <> [])
       live_helper_literal_cases)

let domain_rows domain =
  List.length
    (List.filter
       (fun c -> domain_of_file c.hl_file = domain)
       live_helper_literal_cases)

let live_helper_literal_goldens_check () =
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
  let round37_keys =
    List.sort String.compare
      (List.map
         (fun c ->
           let open
             Codex_cli_live_test_helper_macro_surface
           in
           key c.hm_file c.hm_name c.hm_line)
         Codex_cli_live_test_helper_macro_surface
         .live_helper_macro_cases)
  in
  [
    ( "141 helper rows, set equals round-20 Helper_fn \
       registry and round-37 rows",
      live_helper_literal_case_count = 141
      && row_keys = registry_keys
      && row_keys = round37_keys );
    ( "row order and async flags agree with round 37, \
       55 async",
      List.length
        (List.filter (fun c -> c.hl_async)
           live_helper_literal_cases)
      = 55
      && List.for_all2
           (fun c d ->
             let open
               Codex_cli_live_test_helper_macro_surface
             in
             c.hl_file = d.hm_file && c.hl_name = d.hm_name
             && c.hl_line = d.hm_line
             && c.hl_async = d.hm_async)
           live_helper_literal_cases
           Codex_cli_live_test_helper_macro_surface
           .live_helper_macro_cases );
    ( "291 entries in 60 helpers, 81 without",
      List.length all_entries = 291
      && List.length
           (List.filter
              (fun c -> c.hl_entries <> [])
              live_helper_literal_cases)
         = 60
      && List.length
           (List.filter
              (fun c -> c.hl_entries = [])
              live_helper_literal_cases)
         = 81 );
    ( "async-led: 35 of 55 async (215), 25 of 86 sync \
       (76) carry entries",
      List.length
        (List.filter
           (fun c -> c.hl_async && c.hl_entries <> [])
           live_helper_literal_cases)
      = 35
      && List.length
           (List.filter
              (fun c ->
                (not c.hl_async) && c.hl_entries <> [])
              live_helper_literal_cases)
         = 25
      && List.fold_left
           (fun acc c ->
             acc
             + if c.hl_async then
                 List.length c.hl_entries
               else 0)
           0 live_helper_literal_cases
         = 215 );
    ( "197 integration, 79 exec, 12 support, 3 doctor \
       entries",
      domain_entries Integration_helper = 197
      && domain_entries Exec_helper = 79
      && domain_entries Support_helper = 12
      && domain_entries Doctor_helper = 3 );
    ( "95/32/9/5 rows, 38/15/5/2 helpers with entries \
       by domain",
      domain_rows Integration_helper = 95
      && domain_rows Exec_helper = 32
      && domain_rows Support_helper = 9
      && domain_rows Doctor_helper = 5
      && domain_cases Integration_helper = 38
      && domain_cases Exec_helper = 15
      && domain_cases Support_helper = 5
      && domain_cases Doctor_helper = 2 );
    ( "39 files define helpers, 23 carry entries",
      distinct
        (List.map (fun c -> c.hl_file)
           live_helper_literal_cases)
      = 39
      && distinct
           (List.filter_map
              (fun c ->
                if c.hl_entries <> [] then Some c.hl_file
                else None)
              live_helper_literal_cases)
         = 23 );
    ( "max 65 entries in one helper, three scenario \
       helpers hold 121",
      List.fold_left
        (fun acc c ->
          max acc (List.length c.hl_entries))
        0 live_helper_literal_cases
      = 65
      && List.fold_left
           (fun acc c ->
             acc
             + if
                 c.hl_name = "worktree_start_and_fork"
                 || c.hl_name = "assert_pat_registry_reload"
                 || c.hl_name = "unix_sock_body"
               then List.length c.hl_entries
               else 0)
           0 live_helper_literal_cases
         = 121 );
    ( "Integer 173 in 39: 0 x39, 1 x29, 200 x19, \
       30 x9",
      kind_count Integer_literal = 173
      && kind_cases Integer_literal = 39
      && subject_count "0" = 39
      && subject_count "1" = 29
      && subject_count "200" = 19
      && subject_count "30" = 9 );
    ( "Bool 69 in 23 (false 39, true 30), None 42 \
       in 17",
      kind_count Bool_literal = 69
      && kind_cases Bool_literal = 23
      && subject_count "false" = 39
      && subject_count "true" = 30
      && kind_count None_literal = 42
      && kind_cases None_literal = 17 );
    ( "Char 6 in 4, Byte 1 in 1, backslash char x2",
      kind_count Char_literal = 6
      && kind_cases Char_literal = 4
      && kind_count Byte_literal = 1
      && kind_cases Byte_literal = 1
      && subject_count "'\\\\'" = 2
      && subject_count "'Z'" = 1 );
    ( "Duration budgets: from_secs 26 (30 x9, 10 x6), \
       from_millis 6",
      detail_count "path:from_secs" = 26
      && detail_subject_count "path:from_secs" "30" = 9
      && detail_subject_count "path:from_secs" "10" = 6
      && detail_count "path:from_millis" = 6
      && detail_subject_count "path:from_millis" "10"
         = 3 );
    ( "path:new 28 (200 x16, 503 x2), tuple 25 with \
       23 bool",
      detail_count "path:new" = 28
      && detail_subject_count "path:new" "200" = 16
      && detail_subject_count "path:new" "503" = 2
      && detail_count "tuple" = 25
      && kind_detail_count Bool_literal "tuple" = 23 );
    ( "comparison 16, json_value 13, index 12, \
       assert_eq macro 11",
      detail_count "comparison" = 16
      && detail_count "json_value" = 13
      && detail_count "index" = 12
      && detail_count "macro:assert_eq" = 11 );
    ( "kill_on_drop 8 all true (round 31), take 7 \
       with 4000 x5",
      detail_count "method:kill_on_drop" = 8
      && detail_subject_count "method:kill_on_drop"
           "true"
         = 8
      && detail_count "method:take" = 7
      && detail_subject_count "method:take" "4000" = 5
      && detail_subject_count "method:take" "4096" = 1 );
    ( "wiremock counts: expect 8, with_priority 7, \
       up_to_n_times 3",
      detail_count "method:expect" = 8
      && detail_subject_count "method:expect" "1" = 6
      && detail_count "method:with_priority" = 7
      && detail_count "method:up_to_n_times" = 3 );
    ( "None field value 20 of 42, free:Ok 12, \
       operand:& 5",
      kind_detail_count None_literal "field:phase" = 2
      && List.length
           (List.filter
              (fun (k, _, d, _) ->
                k = None_literal
                && String.length d >= 6
                && String.sub d 0 6 = "field:")
              all_entries)
         = 20
      && detail_count "free:Ok" = 12
      && detail_count "operand:&" = 5 );
    ( "51 distinct subjects, 67 distinct contexts, \
       path:new mode",
      distinct
        (List.map
           (fun (k, s, _, _) ->
             (match k with
              | Integer_literal -> "i"
              | Bool_literal -> "b"
              | None_literal -> "n"
              | Char_literal -> "c"
              | Byte_literal -> "y")
             ^ s)
           all_entries)
      = 51
      && distinct (List.map (fun (_, _, d, _) -> d)
                     all_entries)
         = 67 );
    ( "radix/underscore/suffix singletons: 0o644=420, \
       60_000 max",
      subject_count "0o644" = 1
      && subject_count "60_000" = 1
      && subject_count "0i32" = 2
      && subject_count "0u8" = 2
      && List.fold_left
           (fun acc (_, _, _, v) -> max acc v)
           0 all_entries
         = 60000
      && List.exists
           (fun (_, s, _, v) -> s = "0o644" && v = 420)
           all_entries );
    ( "11 helpers both Integer and Bool, 8 Integer \
       and None, 5 Bool and None",
      cases_with_both [ Integer_literal ]
        [ Bool_literal ]
      = 11
      && cases_with_both [ Integer_literal ]
           [ None_literal ]
         = 8
      && cases_with_both [ Bool_literal ]
           [ None_literal ]
         = 5 );
    ( "doctor entries are tuple 200/401 plus \
       from_secs 45 only",
      domain_entries Doctor_helper = 3
      && detail_subject_count "tuple" "200" = 1
      && detail_subject_count "tuple" "401" = 1 );
  ]
