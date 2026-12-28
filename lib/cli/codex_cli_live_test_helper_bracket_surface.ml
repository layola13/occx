(* Cli completeness deepening round 53: live-test
   helper-body bracket-group surface (2026-12-25;
   upstream 52baeae).

   Remaining untranscribed cli surface was 0; rounds
   20/22/24/26-52 transcribed the helper definitions,
   imports, attributes and helper-body async/time,
   filesystem, JSON, network, environment/
   configuration, process-launch, assertion/failure,
   text, collection/iterator, conversion/ownership,
   control-flow, macro-invocation, scalar-literal,
   binding, value-operator, projection, method-call,
   free/path-call, constructor/variant, borrow/
   reference, closure, aggregate, explicit-type,
   postfix-operator, named-entry, pattern and
   brace-block surfaces, but no round extracted the
   square-bracket groups the 141 helper fns
   themselves spell as one surface -- every index,
   array literal, vec! bracket, json! array, repeat,
   slice type and slice pattern, each previously
   counted only inside another round's taxonomy
   (round 41 kept the 123 indexes and tallied the
   other [ tokens outside its taxonomy, round 37
   the 21 vec! brackets, round 28 the json! values,
   round 51 the one array pattern).  This module
   transcribes that surface 1:1 per helper, in body
   order, over all 67 live-test .rs files (string/
   comment/raw-string aware, nested fn bodies
   excluded from their parent and counted in their
   own row, closure bodies included, attribute spans
   excluded; the fn census reconciles exactly
   565 = 424 cases + 141 helpers, the (file, name,
   line) row set and order equal the round-20
   Helper_fn set and the round-52 rows exactly with
   async agreement): 276 entries in 63 helpers, the
   other 78 spelling no bracket group in-body.
   Async-led: 35 of 55 async helpers carry entries
   (206) against 28 of 86 sync (70).  Domains
   integration 225 entries in 37 helpers, exec
   43/18, support 4/4, doctor 4/4; 39 files define
   helpers, 27 carry entries; max 87 in
   worktree_start_and_fork, then daemon_startup 37
   -- the two scenario helpers hold 124 of the 276.
   The subject is the bracket head as written (the
   index base, the macro name, the first-element
   form, the slice element type, the first pattern
   binding), the detail is the key/element-count
   form with +flags where spelled (context,
   trailing-comma, nested, chained, try, json), the
   int is the brace depth of the opening bracket
   inside the helper body (0 at statement level).

   - Index_bracket 123 in 16 helpers, the JSON
     response spine: string keys 109, number keys
     10 (0 x6, 1 x4), range keys 3 (the only
     slices), the one name key (kind); chained on
     an indexed receiver 18, on a try receiver 4,
     inside a json! value 8.  Bases metric 13,
     request 10, attribute 9, body 6, point 6,
     output/settings/tool/params/initialize 5 each.
   - Array_bracket 99 in 36: string-led 76,
     tuple-led 12, empty 6 (every one borrowed,
     the sparse_paths and ChildFds shapes),
     command/executable/ref/PathUri/number 1 each;
     contexts call-argument 48, borrowed 27,
     for-iterable 17, block tail 5, assignment 1,
     the one &mut single-element array; element
     counts 3 x28, 2 x27, 4 x13, 5 x11, 0 x6,
     1 x4, 6 x4, 9 x3, 7/11/14 x1, trailing
     comma 27, the one nested array.
   - Json_array_bracket 23 in 11, every one a
     json! object value after ':' (no json array
     nests directly in another): object-led 9,
     empty 6, string-led 5, if/self/plugin 1 each;
     1 element x16, 0 x6, 3 x1, nested 1.
     Macro_bracket 21 in 16, every one vec!
     (exec 12, integration 9): elements 1 x7,
     2 x6, 3 x4, 5 x2, 6/7 x1, trailing comma
     12, nested 1.  Repeat_bracket 6 in 3, all
     number-led: [0; 1], [0i32; 2] x2,
     [0u8; 64] x2 assigned, [0; 8192] borrowed
     mut.  Type_bracket 3, all in daemon_startup,
     every one &[u8] (generic tuple 2, let
     ascription 1).  Pattern_bracket 1, the
     let-else [before, after] array pattern.
     50 distinct subjects, string 81 the mode,
     vec 21, metric 13, 19 singletons; 58 distinct
     details, key:string 82 the mode, elems:1 21,
     key:string+chained 15.  Brace depth 0 holds
     92 entries, 1 holds 71, 2 holds 56, 3 holds
     26, 4 holds 9, 5 and 6 hold 4 each, 7 holds
     13, 8 the one deepest.  Kinds per helper:
     50 carry one kind, 9 two, 1 three, 2 four,
     1 five (daemon_startup), 78 none; no helper
     spells all seven.

   Outside the taxonomy, counted here: the 308 [
   tokens of the 141 bodies reconcile exactly as
   276 bracket entries + 32 attribute brackets
   (excluded with their attribute spans, round
   24's surface); the 3,788 parenthesis groups
   stay outside this round, counted only.  Recheck
   of rounds 28/37/41/51/52 against this extractor
   (registered, earlier rounds not rewritten):
   round 41's [ census reproduces term for term
   (123 indexes + 48 after ( + 32 attribute + 30
   after & + 23 after : + 21 vec![ + 17 for-in +
   6 after = + 5 after { + 2 after &mut + 1
   let-else pattern), its 109 string keys, 18
   chained and 4 try receivers reproduce; two
   classifications are corrected here -- of the
   30 after-& brackets 3 are the &[u8] slice type
   and only 27 array literals, and of the 2
   &mut brackets only [0; 8192] is a repeat, the
   other the single-element [0] array; round 37's
   Vec_macro 21 in 16 and round 51's sole array
   pattern reproduce, round 52's 487 opening
   braces as 486 here plus the one nested-fn
   brace excluded with its row.  The漏登记 is the
   bracket layer itself: 276 groups no round
   registered as a surface, in particular the 99
   array literals, the 23 json! arrays and the
   6 repeats.  No production deviation found this
   round (test-only surface, no production cli
   code touched).  Goldens cross-check the row set
   against the round-20 Helper_fn registry and the
   round-52 rows (exact set and order equality on
   file/name/line, async agreement), pin every
   kind, subject and flag shape, per-domain splits
   and depths.  Nothing here runs a test; live
   replay of the 424 stays with the differential
   loop.

   Reuse: ococ has no codex live-test surface;
   nothing carried verbatim per lion criterion, no
   link to ocaml_opencode_lib.  New-write share:
   100% (helper bracket data is upstream semantics
   copied 1:1; heads, forms and counts only, no
   string key or fixture values). *)

type helper_bracket_kind =
  | Index_bracket
  | Array_bracket
  | Json_array_bracket
  | Macro_bracket
  | Repeat_bracket
  | Type_bracket
  | Pattern_bracket

type helper_bracket_domain =
  | Doctor_helper
  | Integration_helper
  | Exec_helper
  | Support_helper

type live_helper_bracket_case = {
  hbrk_file : string;
  hbrk_name : string;
  hbrk_line : int;
  hbrk_async : bool;
  hbrk_entries :
    (helper_bracket_kind * string * string * int) list;
      (* kind, bracket head, form detail, brace
         depth, in body order *)
}

let hbrk file name line async_ entries =
  {
    hbrk_file = file;
    hbrk_name = name;
    hbrk_line = line;
    hbrk_async = async_;
    hbrk_entries = entries;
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

let live_helper_bracket_cases =
  [


    (* cli/tests/app_server.rs *)
    hbrk "cli/tests/app_server.rs" "codex_command" 14 false [];

    (* cli/tests/app_server_daemon/package.rs *)
    hbrk "cli/tests/app_server_daemon/package.rs" "packaged_daemon_launch" 21 false
      [(Array_bracket, "string", "elems:3+for-iter", 0);
       (Array_bracket, "string", "elems:3+for-iter+trailing-comma", 0);
       (Array_bracket, "string", "elems:2+for-iter", 2);
       (Array_bracket, "string", "elems:3+arg", 0);
       (Index_bracket, "output", "key:string", 0);
       (Array_bracket, "string", "elems:4+arg", 1);
       (Array_bracket, "string", "elems:5+arg", 1);
       (Array_bracket, "string", "elems:5+arg", 1);
       (Index_bracket, "output", "key:string", 1);
       (Index_bracket, "output", "key:string", 1);
       (Index_bracket, "lifecycle", "key:string+try", 1);
       (Index_bracket, "lifecycle", "key:string+try", 1);
       (Index_bracket, "output", "key:string", 1)];

    (* cli/tests/app_server_daemon/support.rs *)
    hbrk "cli/tests/app_server_daemon/support.rs" "new" 24 false [];
    hbrk "cli/tests/app_server_daemon/support.rs" "command" 75 false [];
    hbrk "cli/tests/app_server_daemon/support.rs" "lifecycle" 81 false
      [(Array_bracket, "string", "elems:3+arg", 0)];
    hbrk "cli/tests/app_server_daemon/support.rs" "pid" 94 false
      [(Index_bracket, "from_slice", "key:string+try", 0)];
    hbrk "cli/tests/app_server_daemon/support.rs" "drop" 104 false [];
    hbrk "cli/tests/app_server_daemon/support.rs" "signal" 116 false [];
    hbrk "cli/tests/app_server_daemon/support.rs" "wait_for_exit" 126 false
      [(Array_bracket, "string", "elems:4+arg", 1)];

    (* cli/tests/app_server_daemon_windows.rs *)
    hbrk "cli/tests/app_server_daemon_windows.rs" "drop" 56 false [];

    (* cli/tests/cloud_config.rs *)
    hbrk "cli/tests/cloud_config.rs" "for_backend" 59 true [];
    hbrk "cli/tests/cloud_config.rs" "new" 105 true
      [(Json_array_bracket, "object", "elems:1", 2)];
    hbrk "cli/tests/cloud_config.rs" "command" 142 false [];
    hbrk "cli/tests/cloud_config.rs" "output" 160 true [];
    hbrk "cli/tests/cloud_config.rs" "assert_user_config_unchanged" 173 false [];
    hbrk "cli/tests/cloud_config.rs" "mock_startup_bundle" 475 true
      [(Json_array_bracket, "object", "elems:1", 2)];
    hbrk "cli/tests/cloud_config.rs" "successful_json" 535 true [];
    hbrk "cli/tests/cloud_config.rs" "check_registration" 764 true
      [(Array_bracket, "string", "elems:5+borrow+trailing-comma", 0)];

    (* cli/tests/common/remote_exec.rs *)
    hbrk "cli/tests/common/remote_exec.rs" "start" 38 true
      [(Array_bracket, "string", "elems:3+borrow", 0)];
    hbrk "cli/tests/common/remote_exec.rs" "caller_command" 109 false [];

    (* cli/tests/daemon_startup.rs *)
    hbrk "cli/tests/daemon_startup.rs" "check_terminal_resume_procfs" 16 false
      [(Array_bracket, "tuple", "elems:3+for-iter+trailing-comma", 0)];
    hbrk "cli/tests/daemon_startup.rs" "daemon_startup" 241 true
      [(Macro_bracket, "vec", "elems:2+trailing-comma", 1);
       (Array_bracket, "string", "elems:9+for-iter+trailing-comma", 0);
       (Macro_bracket, "vec", "elems:1", 0);
       (Type_bracket, "u8", "form:slice+generic", 0);
       (Array_bracket, "string", "elems:3+arg", 2);
       (Array_bracket, "string", "elems:4+arg", 2);
       (Array_bracket, "string", "elems:6+arg", 2);
       (Array_bracket, "string", "elems:2+arg", 2);
       (Array_bracket, "string", "elems:7+arg", 2);
       (Array_bracket, "string", "elems:3+arg", 2);
       (Array_bracket, "string", "elems:2+arg", 3);
       (Array_bracket, "string", "elems:2+arg", 2);
       (Array_bracket, "string", "elems:3+arg", 2);
       (Array_bracket, "string", "elems:2+block", 3);
       (Array_bracket, "string", "elems:2+block", 3);
       (Type_bracket, "u8", "form:slice+ascription", 2);
       (Array_bracket, "command", "elems:2+arg", 2);
       (Macro_bracket, "vec", "elems:3+trailing-comma", 2);
       (Array_bracket, "empty", "elems:0+borrow", 1);
       (Type_bracket, "u8", "form:slice+generic", 1);
       (Macro_bracket, "vec", "elems:5+trailing-comma", 1);
       (Index_bracket, "output", "key:range", 3);
       (Index_bracket, "settings", "key:string", 6);
       (Index_bracket, "settings", "key:string+chained", 6);
       (Index_bracket, "settings", "key:string", 6);
       (Index_bracket, "settings", "key:string+chained", 6);
       (Array_bracket, "string", "elems:3+arg", 5);
       (Index_bracket, "settings", "key:string", 7);
       (Array_bracket, "executable", "elems:3+assign", 5);
       (Array_bracket, "tuple", "elems:2+for-iter", 5);
       (Array_bracket, "string", "elems:3+arg", 0);
       (Pattern_bracket, "before", "elems:2", 1);
       (Macro_bracket, "vec", "elems:1", 1);
       (Array_bracket, "tuple", "elems:2+for-iter", 1);
       (Index_bracket, "body", "key:string", 2);
       (Index_bracket, "tool", "key:string", 2);
       (Index_bracket, "tool", "key:string", 2)];

    (* cli/tests/debug_clear_memories.rs *)
    hbrk "cli/tests/debug_clear_memories.rs" "codex_command" 9 false [];

    (* cli/tests/debug_models.rs *)
    hbrk "cli/tests/debug_models.rs" "codex_command" 6 false [];

    (* cli/tests/doctor_enterprise_network.rs *)
    hbrk "cli/tests/doctor_enterprise_network.rs" "local_provider" 24 true
      [(Array_bracket, "tuple", "elems:2+for-iter", 0)];
    hbrk "cli/tests/doctor_enterprise_network.rs" "local_command" 46 false
      [(Array_bracket, "string", "elems:14+for-iter+trailing-comma", 0)];
    hbrk "cli/tests/doctor_enterprise_network.rs" "doctor_report" 454 false
      [(Array_bracket, "string", "elems:2+arg", 0)];

    (* cli/tests/doctor_path_safety.rs *)
    hbrk "cli/tests/doctor_path_safety.rs" "new" 36 false
      [(Array_bracket, "string", "elems:9+for-iter+trailing-comma", 0)];
    hbrk "cli/tests/doctor_path_safety.rs" "command" 118 false [];

    (* cli/tests/exec_server.rs *)
    hbrk "cli/tests/exec_server.rs" "codex_command" 64 false [];
    hbrk "cli/tests/exec_server.rs" "assert_pat_registry_reload" 219 true
      [(Json_array_bracket, "empty", "elems:0", 2);
       (Json_array_bracket, "empty", "elems:0", 2);
       (Array_bracket, "string", "elems:5+arg+trailing-comma", 0)];
    hbrk "cli/tests/exec_server.rs" "accept_parent_lifetime_websocket" 1041 true [];
    hbrk "cli/tests/exec_server.rs" "registered_parent_lifetime_executor_public_key" 1054 true
      [(Index_bracket, "body", "key:string", 0)];
    hbrk "cli/tests/exec_server.rs" "proxy_parent_lifetime_relay" 1069 true [];
    hbrk "cli/tests/exec_server.rs" "send_json_line" 1241 true [];
    hbrk "cli/tests/exec_server.rs" "wait_for_response" 1300 true
      [(Index_bracket, "message", "key:string", 1)];
    hbrk "cli/tests/exec_server.rs" "assert_metric_point" 1320 false
      [(Index_bracket, "payload", "key:string", 0);
       (Index_bracket, "resource", "key:string", 0);
       (Index_bracket, "scope", "key:string", 0);
       (Index_bracket, "metric", "key:string", 0);
       (Array_bracket, "string", "elems:3+block", 1);
       (Index_bracket, "metric", "key:name", 1);
       (Index_bracket, "metric", "key:string+chained", 1);
       (Index_bracket, "point", "key:string", 1);
       (Index_bracket, "actual", "key:string", 3);
       (Index_bracket, "actual", "key:string", 3);
       (Index_bracket, "actual", "key:string+chained", 3);
       (Index_bracket, "point", "key:string", 1);
       (Index_bracket, "point", "key:string", 1)];

    (* cli/tests/features.rs *)
    hbrk "cli/tests/features.rs" "codex_command" 22 false [];

    (* cli/tests/login.rs *)
    hbrk "cli/tests/login.rs" "codex_command" 33 false [];
    hbrk "cli/tests/login.rs" "workload_identity_command" 39 false [];
    hbrk "cli/tests/login.rs" "write_file_auth_config" 51 false [];
    hbrk "cli/tests/login.rs" "read_auth_json" 59 false [];

    (* cli/tests/marketplace_add.rs *)
    hbrk "cli/tests/marketplace_add.rs" "codex_command" 11 false [];
    hbrk "cli/tests/marketplace_add.rs" "write_marketplace_source" 17 false [];

    (* cli/tests/marketplace_remove.rs *)
    hbrk "cli/tests/marketplace_remove.rs" "codex_command" 12 false [];
    hbrk "cli/tests/marketplace_remove.rs" "configured_marketplace_update" 18 false
      [(Array_bracket, "empty", "elems:0+borrow", 1)];
    hbrk "cli/tests/marketplace_remove.rs" "write_installed_marketplace" 27 false [];

    (* cli/tests/marketplace_upgrade.rs *)
    hbrk "cli/tests/marketplace_upgrade.rs" "codex_command" 10 false [];

    (* cli/tests/mcp_add_remove.rs *)
    hbrk "cli/tests/mcp_add_remove.rs" "codex_command" 17 false [];

    (* cli/tests/mcp_list.rs *)
    hbrk "cli/tests/mcp_list.rs" "codex_command" 32 false [];
    hbrk "cli/tests/mcp_list.rs" "configure_http_oauth_server" 38 true [];

    (* cli/tests/mcp_login.rs *)
    hbrk "cli/tests/mcp_login.rs" "new" 41 true
      [(Array_bracket, "string", "elems:1+borrow", 0)];
    hbrk "cli/tests/mcp_login.rs" "with_scopes" 45 true [];
    hbrk "cli/tests/mcp_login.rs" "mount_oauth" 75 true
      [(Json_array_bracket, "string", "elems:1", 1);
       (Json_array_bracket, "string", "elems:1", 1);
       (Json_array_bracket, "string", "elems:1", 1);
       (Json_array_bracket, "if", "elems:1", 1)];
    hbrk "cli/tests/mcp_login.rs" "mount_resource_metadata" 112 true
      [(Json_array_bracket, "self", "elems:1", 1)];
    hbrk "cli/tests/mcp_login.rs" "start" 136 true
      [(Array_bracket, "string", "elems:4+arg", 0)];
    hbrk "cli/tests/mcp_login.rs" "read_authorization_url" 173 true [];
    hbrk "cli/tests/mcp_login.rs" "callback" 201 false
      [(Index_bracket, "params", "key:string", 0);
       (Index_bracket, "params", "key:string", 0)];
    hbrk "cli/tests/mcp_login.rs" "finish" 212 true [];
    hbrk "cli/tests/mcp_login.rs" "assert_no_browser_exchanges_pasted_callback_and_saves_credentials" 332 true
      [(Index_bracket, "tokens", "key:number", 0);
       (Index_bracket, "params", "key:string", 0);
       (Index_bracket, "params", "key:string", 0);
       (Array_bracket, "tuple", "elems:5+arg+trailing-comma+nested", 0);
       (Index_bracket, "params", "key:string", 0);
       (Macro_bracket, "vec", "elems:1+nested", 0);
       (Json_array_bracket, "string", "elems:1", 1)];

    (* cli/tests/plugin_cli.rs *)
    hbrk "cli/tests/plugin_cli.rs" "marketplace_list_row" 38 false [];
    hbrk "cli/tests/plugin_cli.rs" "codex_command" 46 false [];
    hbrk "cli/tests/plugin_cli.rs" "codex_command_in" 53 false [];
    hbrk "cli/tests/plugin_cli.rs" "configured_local_marketplace" 59 false
      [(Array_bracket, "empty", "elems:0+borrow", 1)];
    hbrk "cli/tests/plugin_cli.rs" "write_plugins_enabled_config" 68 false [];
    hbrk "cli/tests/plugin_cli.rs" "write_marketplace_source_with_manifest" 78 false [];
    hbrk "cli/tests/plugin_cli.rs" "write_marketplace_source" 99 false [];
    hbrk "cli/tests/plugin_cli.rs" "write_marketplace_source_with_explicit_empty_products" 117 false [];
    hbrk "cli/tests/plugin_cli.rs" "setup_local_marketplace" 138 false [];
    hbrk "cli/tests/plugin_cli.rs" "setup_unconfigured_local_marketplace" 152 false [];
    hbrk "cli/tests/plugin_cli.rs" "setup_local_marketplace_with_explicit_empty_products" 160 false [];
    hbrk "cli/tests/plugin_cli.rs" "setup_configured_marketplace_without_manifest" 174 false [];
    hbrk "cli/tests/plugin_cli.rs" "setup_configured_marketplace_with_malformed_manifest" 187 false [];
    hbrk "cli/tests/plugin_cli.rs" "setup_local_marketplace_with_implicit_system_roots" 209 false [];
    hbrk "cli/tests/plugin_cli.rs" "setup_custom_marketplace_under_implicit_system_root" 244 false [];
    hbrk "cli/tests/plugin_cli.rs" "remove_installed_plugin_config" 264 false [];
    hbrk "cli/tests/plugin_cli.rs" "setup_configured_local_marketplace_with_missing_source" 288 false [];
    hbrk "cli/tests/plugin_cli.rs" "setup_configured_local_marketplace_with_invalid_name" 302 false [];
    hbrk "cli/tests/plugin_cli.rs" "assert_configured_marketplace_snapshot_failure" 317 false [];
    hbrk "cli/tests/plugin_cli.rs" "assert_marketplace_failure" 332 false [];
    hbrk "cli/tests/plugin_cli.rs" "assert_plugin_list_succeeds_when_stdout_closes_early" 654 true
      [(Array_bracket, "string", "elems:4+arg", 0);
       (Array_bracket, "string", "elems:4+arg", 0);
       (Repeat_bracket, "number", "repeat:len:1+assign", 0)];
    hbrk "cli/tests/plugin_cli.rs" "sample_remote_plugin_bundle" 1194 false
      [(Array_bracket, "tuple", "elems:2+for-iter+trailing-comma", 0)];
    hbrk "cli/tests/plugin_cli.rs" "new" 1222 true
      [(Json_array_bracket, "plugin", "elems:1", 1)];
    hbrk "cli/tests/plugin_cli.rs" "write_local_curated_marketplace" 1262 false
      [(Json_array_bracket, "object", "elems:1", 1);
       (Index_bracket, "manifest", "key:string", 0)];
    hbrk "cli/tests/plugin_cli.rs" "run" 1295 true [];
    hbrk "cli/tests/plugin_cli.rs" "success" 1309 true [];
    hbrk "cli/tests/plugin_cli.rs" "expected_remote_installation" 1320 false
      [(Json_array_bracket, "object", "elems:1", 1);
       (Json_array_bracket, "empty", "elems:0", 1)];

    (* cli/tests/queue.rs *)
    hbrk "cli/tests/queue.rs" "socket_test_home" 31 false [];
    hbrk "cli/tests/queue.rs" "respond_to_queue_request" 40 true
      [(Index_bracket, "initialize", "key:string", 0);
       (Index_bracket, "initialize", "key:string", 0);
       (Index_bracket, "initialize", "key:string+chained", 0);
       (Index_bracket, "initialize", "key:string+chained", 0);
       (Index_bracket, "initialize", "key:string+json", 1);
       (Index_bracket, "initialized", "key:string", 0);
       (Index_bracket, "request", "key:string", 0);
       (Index_bracket, "request", "key:string", 0);
       (Index_bracket, "request", "key:string+chained", 0);
       (Index_bracket, "request", "key:string+json", 2);
       (Index_bracket, "request", "key:string+json", 4);
       (Index_bracket, "request", "key:string+chained+json", 4);
       (Index_bracket, "request", "key:string+json", 4);
       (Index_bracket, "request", "key:string+chained+json", 4);
       (Index_bracket, "request", "key:string+json", 2);
       (Index_bracket, "request", "key:string+json", 2);
       (Array_bracket, "tuple", "elems:2+for-iter+trailing-comma", 1);
       (Index_bracket, "rpc", "key:string", 2);
       (Index_bracket, "rpc", "key:string", 2);
       (Index_bracket, "rpc", "key:string+chained", 2);
       (Index_bracket, "reply", "key:string", 2);
       (Index_bracket, "rpc", "key:string", 2)];
    hbrk "cli/tests/queue.rs" "run_remote_queue_command" 225 true
      [(Array_bracket, "string", "elems:5+block+trailing-comma", 1);
       (Array_bracket, "string", "elems:5+block+trailing-comma", 1);
       (Array_bracket, "string", "elems:4+arg", 0)];
    hbrk "cli/tests/queue.rs" "wait_for_socket" 273 true [];
    hbrk "cli/tests/queue.rs" "assert_queue_rejects_daemon_bypass" 991 true
      [(Array_bracket, "string", "elems:3+arg", 0);
       (Array_bracket, "string", "elems:4+arg", 0)];

    (* cli/tests/rollout_trace.rs *)
    hbrk "cli/tests/rollout_trace.rs" "reduce_with_recording_binary" 333 true
      [(Array_bracket, "string", "elems:2+arg", 0)];

    (* cli/tests/sandbox_cloud_config.rs *)
    hbrk "cli/tests/sandbox_cloud_config.rs" "run_cloud_sandbox" 253 true [];
    hbrk "cli/tests/sandbox_cloud_config.rs" "run_cloud_sandbox_command" 271 true
      [(Macro_bracket, "vec", "elems:2+trailing-comma", 0);
       (Array_bracket, "string", "elems:2+arg", 0);
       (Array_bracket, "string", "elems:2+arg", 0)];

    (* cli/tests/sandbox_network_proxy.rs *)
    hbrk "cli/tests/sandbox_network_proxy.rs" "sandbox_unavailable" 18 false
      [(Array_bracket, "string", "elems:3+arg", 1)];

    (* cli/tests/sandbox_tty.rs *)
    hbrk "cli/tests/sandbox_tty.rs" "run_probe" 93 true
      [(Array_bracket, "empty", "elems:0+borrow", 0)];

    (* cli/tests/shared_sandbox_launcher.rs *)
    hbrk "cli/tests/shared_sandbox_launcher.rs" "sandbox_available" 29 false
      [(Array_bracket, "string", "elems:3+arg", 0)];
    hbrk "cli/tests/shared_sandbox_launcher.rs" "sandbox_available" 46 false
      [(Array_bracket, "string", "elems:3+arg", 0)];
    hbrk "cli/tests/shared_sandbox_launcher.rs" "spawn_launcher" 95 false [];
    hbrk "cli/tests/shared_sandbox_launcher.rs" "start_launcher" 111 true
      [(Index_bracket, "next_event", "key:string+try", 0)];
    hbrk "cli/tests/shared_sandbox_launcher.rs" "next_event" 120 true
      [(Index_bracket, "event", "key:string", 0)];
    hbrk "cli/tests/shared_sandbox_launcher.rs" "stop_launcher" 160 true [];

    (* cli/tests/update.rs *)
    hbrk "cli/tests/update.rs" "codex_command" 6 false [];

    (* cli/tests/worktree.rs *)
    hbrk "cli/tests/worktree.rs" "git" 20 false
      [(Array_bracket, "string", "elems:4+arg+trailing-comma", 0)];
    hbrk "cli/tests/worktree.rs" "feed" 44 false [];
    hbrk "cli/tests/worktree.rs" "rejected_start" 77 true
      [(Array_bracket, "empty", "elems:0+borrow", 0)];
    hbrk "cli/tests/worktree.rs" "worktree_start_and_fork" 151 true
      [(Array_bracket, "ref", "elems:4+for-iter", 0);
       (Array_bracket, "string", "elems:2+borrow", 0);
       (Array_bracket, "string", "elems:2+borrow", 0);
       (Array_bracket, "string", "elems:5+borrow", 0);
       (Array_bracket, "string", "elems:9+for-iter+trailing-comma", 0);
       (Array_bracket, "string", "elems:3+arg", 1);
       (Macro_bracket, "vec", "elems:6+trailing-comma", 0);
       (Macro_bracket, "vec", "elems:1", 0);
       (Array_bracket, "tuple", "elems:5+for-iter+trailing-comma", 0);
       (Array_bracket, "string", "elems:5+borrow+trailing-comma", 2);
       (Json_array_bracket, "object", "elems:1", 3);
       (Array_bracket, "string", "elems:3+borrow", 3);
       (Array_bracket, "string", "elems:3+borrow", 3);
       (Array_bracket, "string", "elems:2+arg", 2);
       (Array_bracket, "string", "elems:4+arg+trailing-comma", 2);
       (Array_bracket, "string", "elems:2+arg", 2);
       (Array_bracket, "string", "elems:2+arg", 2);
       (Array_bracket, "string", "elems:4+arg+trailing-comma", 2);
       (Array_bracket, "string", "elems:2+arg", 3);
       (Array_bracket, "string", "elems:2+arg+trailing-comma", 2);
       (Array_bracket, "empty", "elems:0+borrow", 1);
       (Index_bracket, "body", "key:string", 5);
       (Index_bracket, "item", "key:string", 7);
       (Index_bracket, "item", "key:string", 7);
       (Index_bracket, "part", "key:string", 8);
       (Index_bracket, "metadata", "key:string", 3);
       (Array_bracket, "string", "elems:2+for-iter", 2);
       (Index_bracket, "payload", "key:string", 7);
       (Index_bracket, "resource", "key:string", 7);
       (Index_bracket, "scope", "key:string", 7);
       (Index_bracket, "metric", "key:string", 7);
       (Index_bracket, "metric", "key:string", 7);
       (Index_bracket, "metric", "key:string+chained", 7);
       (Index_bracket, "point", "key:string", 7);
       (Index_bracket, "attribute", "key:string", 7);
       (Index_bracket, "attribute", "key:string", 7);
       (Index_bracket, "attribute", "key:string+chained", 7);
       (Array_bracket, "tuple", "elems:3+for-iter+trailing-comma", 3);
       (Index_bracket, "payload", "key:string", 2);
       (Index_bracket, "resource", "key:string", 2);
       (Index_bracket, "scope", "key:string", 2);
       (Index_bracket, "metric", "key:string", 3);
       (Index_bracket, "update", "key:string", 3);
       (Index_bracket, "update", "key:string+chained", 3);
       (Index_bracket, "update", "key:number+chained", 3);
       (Index_bracket, "update_point", "key:string", 3);
       (Index_bracket, "metric", "key:string", 2);
       (Index_bracket, "metric", "key:string", 2);
       (Index_bracket, "metric", "key:string+chained", 2);
       (Index_bracket, "point", "key:string", 2);
       (Index_bracket, "point", "key:string", 2);
       (Index_bracket, "attribute", "key:string", 3);
       (Index_bracket, "attribute", "key:string", 3);
       (Index_bracket, "attribute", "key:string+chained", 3);
       (Array_bracket, "tuple", "elems:11+arg+trailing-comma", 2);
       (Array_bracket, "tuple", "elems:3+arg+trailing-comma", 3);
       (Index_bracket, "metric", "key:string", 2);
       (Index_bracket, "metric", "key:string", 2);
       (Index_bracket, "metric", "key:string+chained", 2);
       (Index_bracket, "observation", "key:string", 3);
       (Index_bracket, "observation", "key:string", 3);
       (Index_bracket, "attribute", "key:string", 4);
       (Index_bracket, "attribute", "key:string", 4);
       (Index_bracket, "attribute", "key:string+chained", 4);
       (Index_bracket, "observation_tags", "key:string", 3);
       (Index_bracket, "metadata", "key:string", 1);
       (Array_bracket, "string", "elems:2+borrow", 1);
       (Index_bracket, "body", "key:string", 1);
       (Index_bracket, "item", "key:string", 1);
       (Index_bracket, "part", "key:string", 1);
       (Index_bracket, "body", "key:string", 1);
       (Index_bracket, "body", "key:string", 1);
       (Index_bracket, "tool", "key:string", 1);
       (Index_bracket, "tool", "key:string", 1);
       (Index_bracket, "tool", "key:string", 1);
       (Json_array_bracket, "object", "elems:1", 4);
       (Array_bracket, "string", "elems:3+borrow", 2);
       (Array_bracket, "string", "elems:6+borrow+trailing-comma", 2);
       (Array_bracket, "string", "elems:3+borrow", 2);
       (Json_array_bracket, "object", "elems:1", 4);
       (Array_bracket, "string", "elems:6+borrow+trailing-comma", 2);
       (Array_bracket, "string", "elems:3+borrow", 2);
       (Array_bracket, "string", "elems:3+borrow", 2);
       (Array_bracket, "string", "elems:5+borrow+trailing-comma", 0);
       (Array_bracket, "string", "elems:3+borrow", 0);
       (Array_bracket, "string", "elems:6+borrow+trailing-comma", 0);
       (Array_bracket, "string", "elems:3+borrow", 0)];
    hbrk "cli/tests/worktree.rs" "drop" 279 false [];

    (* exec/tests/event_processor_with_json_output.rs *)
    hbrk "exec/tests/event_processor_with_json_output.rs" "final_answer_events" 1596 false
      [(Macro_bracket, "vec", "elems:2+trailing-comma", 0)];
    hbrk "exec/tests/event_processor_with_json_output.rs" "check_streamed_final_message" 1831 false
      [(Macro_bracket, "vec", "elems:1", 1)];

    (* exec/tests/suite/approval_policy.rs *)
    hbrk "exec/tests/suite/approval_policy.rs" "run_exec_with_config" 7 true
      [(Macro_bracket, "vec", "elems:3+trailing-comma", 0)];
    hbrk "exec/tests/suite/approval_policy.rs" "run_exec_with_auto_review_config" 34 true [];

    (* exec/tests/suite/completion_backfill_tests.rs *)
    hbrk "exec/tests/suite/completion_backfill_tests.rs" "body_contains" 17 false [];

    (* exec/tests/suite/daybreak.rs *)
    hbrk "exec/tests/suite/daybreak.rs" "started_thread" 9 false
      [(Index_bracket, "event", "key:string", 0);
       (Index_bracket, "event", "key:string", 0)];
    hbrk "exec/tests/suite/daybreak.rs" "configured_daybreak_exec" 225 true
      [(Json_array_bracket, "object", "elems:1+nested", 1);
       (Json_array_bracket, "empty", "elems:0", 2);
       (Json_array_bracket, "empty", "elems:0", 2);
       (Json_array_bracket, "string", "elems:3", 3);
       (Json_array_bracket, "empty", "elems:0", 2);
       (Json_array_bracket, "object", "elems:1", 1)];

    (* exec/tests/suite/ephemeral.rs *)
    hbrk "exec/tests/suite/ephemeral.rs" "exec_sse_response" 10 false
      [(Macro_bracket, "vec", "elems:3+trailing-comma", 0)];
    hbrk "exec/tests/suite/ephemeral.rs" "session_rollout_count" 18 false [];

    (* exec/tests/suite/resume.rs *)
    hbrk "exec/tests/suite/resume.rs" "find_session_file_containing_marker" 20 false [];
    hbrk "exec/tests/suite/resume.rs" "extract_conversation_id" 68 false [];
    hbrk "exec/tests/suite/resume.rs" "last_user_image_count" 80 false [];
    hbrk "exec/tests/suite/resume.rs" "exec_sse_response" 113 false
      [(Macro_bracket, "vec", "elems:3+trailing-comma", 0)];
    hbrk "exec/tests/suite/resume.rs" "mount_exec_responses" 123 true [];

    (* exec/tests/suite/sandbox.rs *)
    hbrk "exec/tests/suite/sandbox.rs" "spawn_command_under_sandbox" 15 true
      [(Array_bracket, "PathUri", "elems:1+borrow", 0)];
    hbrk "exec/tests/suite/sandbox.rs" "linux_sandbox_test_env" 101 true [];
    hbrk "exec/tests/suite/sandbox.rs" "can_apply_linux_sandbox_policy" 124 true
      [(Macro_bracket, "vec", "elems:1", 0)];
    hbrk "exec/tests/suite/sandbox.rs" "unix_sock_body" 419 false
      [(Repeat_bracket, "number", "repeat:len:2+assign", 1);
       (Index_bracket, "fds", "key:number", 1);
       (Repeat_bracket, "number", "repeat:len:64+assign", 1);
       (Index_bracket, "fds", "key:number", 1);
       (Index_bracket, "buf", "key:range", 1);
       (Index_bracket, "msg", "key:range", 1);
       (Repeat_bracket, "number", "repeat:len:2+assign", 1);
       (Index_bracket, "sfds", "key:number", 1);
       (Repeat_bracket, "number", "repeat:len:64+assign", 1);
       (Index_bracket, "sfds", "key:number", 1);
       (Index_bracket, "sfds", "key:number", 1);
       (Index_bracket, "sfds", "key:number", 1);
       (Index_bracket, "fds", "key:number", 1);
       (Index_bracket, "fds", "key:number", 1)];
    hbrk "exec/tests/suite/sandbox.rs" "run_code_under_sandbox" 505 true
      [(Macro_bracket, "vec", "elems:2", 1);
       (Array_bracket, "tuple", "elems:1+arg", 1)];

    (* exec/tests/suite/seatbelt.rs *)
    hbrk "exec/tests/suite/seatbelt.rs" "workspace_fixture" 122 false [];
    hbrk "exec/tests/suite/seatbelt.rs" "permission_profile" 133 false [];
    hbrk "exec/tests/suite/seatbelt.rs" "denied_glob_profile" 154 false
      [(Macro_bracket, "vec", "elems:1", 0)];
    hbrk "exec/tests/suite/seatbelt.rs" "run_sandboxed_command" 164 true [];
    hbrk "exec/tests/suite/seatbelt.rs" "run_path_command" 184 true
      [(Macro_bracket, "vec", "elems:2", 0)];
    hbrk "exec/tests/suite/seatbelt.rs" "assert_denied_read" 198 true [];
    hbrk "exec/tests/suite/seatbelt.rs" "assert_file_contents" 212 false [];
    hbrk "exec/tests/suite/seatbelt.rs" "run_shell_command" 216 true
      [(Macro_bracket, "vec", "elems:5+trailing-comma", 0)];
    hbrk "exec/tests/suite/seatbelt.rs" "run_after_policy_applied" 236 true
      [(Macro_bracket, "vec", "elems:7+trailing-comma", 0)];

    (* exec/tests/suite/server_error_exit.rs *)
    hbrk "exec/tests/suite/server_error_exit.rs" "command" 33 false [];
    hbrk "exec/tests/suite/server_error_exit.rs" "check_sigterm_cleanup" 102 true
      [(Macro_bracket, "vec", "elems:2+trailing-comma", 0);
       (Array_bracket, "string", "elems:2+arg", 0);
       (Repeat_bracket, "number", "repeat:len:8192+borrow-mut", 0);
       (Array_bracket, "string", "elems:2+arg", 0);
       (Array_bracket, "number", "elems:1+borrow-mut", 0)];

    (* exec/tests/suite/worktree.rs *)
    hbrk "exec/tests/suite/worktree.rs" "git" 24 false
      [(Array_bracket, "string", "elems:4+arg+trailing-comma", 0)];
    hbrk "exec/tests/suite/worktree.rs" "started_thread" 43 false
      [(Index_bracket, "event", "key:string", 0);
       (Index_bracket, "event", "key:string", 0)];
  ]

let live_helper_bracket_case_count =
  List.length live_helper_bracket_cases

let key file name line =
  file ^ "\t" ^ name ^ "\t" ^ string_of_int line

let row_keys =
  List.sort String.compare
    (List.map
       (fun c -> key c.hbrk_file c.hbrk_name c.hbrk_line)
       live_helper_bracket_cases)

let all_entries =
  List.concat_map (fun c -> c.hbrk_entries)
    live_helper_bracket_cases

let kind_count kind =
  List.length
    (List.filter (fun (k, _, _, _) -> k = kind)
       all_entries)

let kind_cases kind =
  List.length
    (List.filter
       (fun c ->
         List.exists (fun (k, _, _, _) -> k = kind)
           c.hbrk_entries)
       live_helper_bracket_cases)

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

let kind_subject_contains_count kind needle =
  List.length
    (List.filter
       (fun (k, s, _, _) -> k = kind && contains s needle)
       all_entries)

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
      + if domain_of_file c.hbrk_file = domain then
          List.length c.hbrk_entries
        else 0)
    0 live_helper_bracket_cases

let domain_kind_count domain kind =
  List.fold_left
    (fun acc c ->
      acc
      + if domain_of_file c.hbrk_file = domain then
          List.length
            (List.filter
               (fun (k, _, _, _) -> k = kind)
               c.hbrk_entries)
        else 0)
    0 live_helper_bracket_cases

let domain_rows domain =
  List.length
    (List.filter
       (fun c -> domain_of_file c.hbrk_file = domain)
       live_helper_bracket_cases)

let domain_cases_with_entries domain =
  List.length
    (List.filter
       (fun c ->
         domain_of_file c.hbrk_file = domain
         && c.hbrk_entries <> [])
       live_helper_bracket_cases)

let cases_with_kind_count n =
  List.length
    (List.filter
       (fun c ->
         List.length
           (List.sort_uniq compare
              (List.map (fun (k, _, _, _) -> k)
                 c.hbrk_entries))
         = n)
       live_helper_bracket_cases)

let entries_of_async async_ =
  List.fold_left
    (fun acc c ->
      acc
      + if c.hbrk_async = async_ then
          List.length c.hbrk_entries
        else 0)
    0 live_helper_bracket_cases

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
              c.hbrk_entries)))
    0 live_helper_bracket_cases

let depth_count n =
  List.length
    (List.filter (fun (_, _, _, d) -> d = n)
       all_entries)




let live_helper_bracket_goldens_check () =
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
  let round52_keys =
    List.sort String.compare
      (List.map
         (fun c ->
           let open
             Codex_cli_live_test_helper_block_surface
           in
           key c.hblk_file c.hblk_name c.hblk_line)
         Codex_cli_live_test_helper_block_surface
         .live_helper_block_cases)
  in
  [
    ( "141 helper rows, set equals round-20 Helper_fn \
       registry and round-52 rows",
      live_helper_bracket_case_count = 141
      && row_keys = registry_keys
      && row_keys = round52_keys );
    ( "row order and async flags agree with round 52, \
       55 async",
      List.length
        (List.filter (fun c -> c.hbrk_async)
           live_helper_bracket_cases)
      = 55
      && List.for_all2
           (fun c d ->
             let open
               Codex_cli_live_test_helper_block_surface
             in
             c.hbrk_file = d.hblk_file
             && c.hbrk_name = d.hblk_name
             && c.hbrk_line = d.hblk_line
             && c.hbrk_async = d.hblk_async)
           live_helper_bracket_cases
           Codex_cli_live_test_helper_block_surface
           .live_helper_block_cases );
    ( "276 entries in 63 helpers, 78 spelling none",
      List.length all_entries = 276
      && List.length
           (List.filter
              (fun c -> c.hbrk_entries <> [])
              live_helper_bracket_cases)
         = 63 );
    ( "async 206 against sync 70 entries, 35 async \
       and 28 sync helpers carrying",
      entries_of_async true = 206
      && entries_of_async false = 70
      && List.length
           (List.filter
              (fun c -> c.hbrk_async && c.hbrk_entries <> [])
              live_helper_bracket_cases)
         = 35
      && List.length
           (List.filter
              (fun c ->
                (not c.hbrk_async) && c.hbrk_entries <> [])
              live_helper_bracket_cases)
         = 28 );
    ( "225 integration, 43 exec, 4 support, 4 doctor \
       entries",
      domain_entries Integration_helper = 225
      && domain_entries Exec_helper = 43
      && domain_entries Support_helper = 4
      && domain_entries Doctor_helper = 4 );
    ( "95/32/5/9 rows, 37/18/4/4 carrying entries by \
       domain",
      domain_rows Integration_helper = 95
      && domain_rows Exec_helper = 32
      && domain_rows Doctor_helper = 5
      && domain_rows Support_helper = 9
      && domain_cases_with_entries Integration_helper
         = 37
      && domain_cases_with_entries Exec_helper = 18
      && domain_cases_with_entries Doctor_helper = 4
      && domain_cases_with_entries Support_helper
         = 4 );
    ( "39 files define helpers, 27 carry entries",
      distinct
        (List.map (fun c -> c.hbrk_file)
           live_helper_bracket_cases)
      = 39
      && distinct
           (List.map (fun c -> c.hbrk_file)
              (List.filter
                 (fun c -> c.hbrk_entries <> [])
                 live_helper_bracket_cases))
         = 27 );
    ( "max 87 entries in one helper, top two hold 124",
      max_entries None = 87
      && List.fold_left
           (fun acc c ->
             acc
             + if
                 c.hbrk_name = "worktree_start_and_fork"
                 || c.hbrk_name = "daemon_startup"
               then List.length c.hbrk_entries
               else 0)
           0 live_helper_bracket_cases
         = 124 );
    ( "Index_bracket 123 in 16: string 109, number \
       10, range 3, name 1",
      kind_count Index_bracket = 123
      && kind_cases Index_bracket = 16
      && kind_detail_contains_count Index_bracket
           "key:string"
         = 109
      && kind_detail_contains_count Index_bracket
           "key:number"
         = 10
      && kind_detail_count Index_bracket "key:range"
         = 3
      && kind_detail_count Index_bracket "key:name"
         = 1 );
    ( "index chained 18, try 4, json 8; metric 13, \
       request 10, attribute 9",
      kind_detail_contains_count Index_bracket
           "chained"
         = 18
      && kind_detail_contains_count Index_bracket
           "+try"
         = 4
      && kind_detail_contains_count Index_bracket
           "+json"
         = 8
      && kind_subject_count Index_bracket "metric"
         = 13
      && kind_subject_count Index_bracket "request"
         = 10
      && kind_subject_count Index_bracket "attribute"
         = 9 );
    ( "Array_bracket 99 in 36: string 76, tuple 12, \
       empty 6",
      kind_count Array_bracket = 99
      && kind_cases Array_bracket = 36
      && kind_subject_count Array_bracket "string"
         = 76
      && kind_subject_count Array_bracket "tuple" = 12
      && kind_subject_count Array_bracket "empty" = 6 );
    ( "array contexts arg 48, for-iter 17, block 5, \
       assign 1, borrow-mut 1",
      kind_detail_contains_count Array_bracket "+arg"
         = 48
      && kind_detail_contains_count Array_bracket
           "+for-iter"
         = 17
      && kind_detail_contains_count Array_bracket
           "+block"
         = 5
      && kind_detail_contains_count Array_bracket
           "+assign"
         = 1
      && kind_detail_contains_count Array_bracket
           "+borrow-mut"
         = 1 );
    ( "array elems 3/2/4/5/0 as 28/27/13/11/6, \
       trailing comma 27",
      kind_detail_contains_count Array_bracket
           "elems:3+"
         = 28
      && kind_detail_contains_count Array_bracket
           "elems:2+"
         = 27
      && kind_detail_contains_count Array_bracket
           "elems:4+"
         = 13
      && kind_detail_contains_count Array_bracket
           "elems:5+"
         = 11
      && kind_detail_contains_count Array_bracket
           "elems:0+"
         = 6
      && kind_detail_contains_count Array_bracket
           "trailing-comma"
         = 27 );
    ( "Json_array_bracket 23 in 11: object 9, empty \
       6, string 5, elems:1 16",
      kind_count Json_array_bracket = 23
      && kind_cases Json_array_bracket = 11
      && kind_subject_count Json_array_bracket
           "object"
         = 9
      && kind_subject_count Json_array_bracket "empty"
         = 6
      && kind_subject_count Json_array_bracket
           "string"
         = 5
      && kind_detail_contains_count
           Json_array_bracket "elems:1"
         = 16 );
    ( "Macro_bracket 21 in 16 all vec, exec 12, \
       trailing comma 12",
      kind_count Macro_bracket = 21
      && kind_cases Macro_bracket = 16
      && kind_subject_count Macro_bracket "vec" = 21
      && domain_kind_count Exec_helper Macro_bracket
         = 12
      && kind_detail_contains_count Macro_bracket
           "trailing-comma"
         = 12 );
    ( "Repeat_bracket 6 in 3, Type_bracket 3 u8, \
       Pattern_bracket 1 before",
      kind_count Repeat_bracket = 6
      && kind_cases Repeat_bracket = 3
      && kind_count Type_bracket = 3
      && kind_subject_count Type_bracket "u8" = 3
      && kind_count Pattern_bracket = 1
      && kind_subject_count Pattern_bracket "before"
         = 1 );
    ( "one kind 50 helpers, two 9, three 1, four 2, \
       five 1, empty 78",
      cases_with_kind_count 1 = 50
      && cases_with_kind_count 2 = 9
      && cases_with_kind_count 3 = 1
      && cases_with_kind_count 4 = 2
      && cases_with_kind_count 5 = 1
      && cases_with_kind_count 7 = 0
      && cases_with_kind_count 0 = 78 );
    ( "50 distinct subjects, string 81 the mode, vec \
       21, 19 singletons",
      distinct (List.map (fun (_, s, _, _) -> s)
                  all_entries)
      = 50
      && subject_count "string" = 81
      && subject_count "vec" = 21
      && List.length
           (List.filter (fun (_, n) -> n = 1)
              subject_counts)
         = 19 );
    ( "58 distinct details, key:string 82 the mode, \
       elems:1 21, trailing 39, nested 3",
      distinct (List.map (fun (_, _, d, _) -> d)
                  all_entries)
      = 58
      && detail_count "key:string" = 82
      && detail_count "elems:1" = 21
      && detail_contains_count "trailing-comma" = 39
      && detail_contains_count "nested" = 3 );
    ( "brace depth 0/1/2/3/4/5/6/7/8 as \
       92/71/56/26/9/4/4/13/1",
      depth_count 0 = 92
      && depth_count 1 = 71
      && depth_count 2 = 56
      && depth_count 3 = 26
      && depth_count 4 = 9
      && depth_count 5 = 4
      && depth_count 6 = 4
      && depth_count 7 = 13
      && depth_count 8 = 1 );
  ]
