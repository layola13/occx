(* Cli completeness deepening round 46: live-test
   helper-body closure surface (2026-12-25;
   upstream 52baeae).

   Remaining untranscribed cli surface was 0; rounds
   20/22/24/26-45 transcribed the helper definitions,
   imports, attributes and helper-body async/time,
   filesystem, JSON, network, environment/
   configuration, process-launch, assertion/failure,
   text, collection/iterator, conversion/ownership,
   control-flow, macro-invocation, scalar-literal,
   binding, value-operator, projection, method-call,
   free/path-call, constructor/variant and borrow/
   reference surfaces, but no round extracted the
   closures the 141 helper fns themselves spell --
   the map/any/find predicates that walk every
   metric payload and request log, the with_context
   format closures that label every scenario failure,
   and the move |request| wiremock responders, each
   previously counted only as the argument of its
   own round's taxonomy (round 39 registered the 251
   pipe tokens outside its binding taxonomy, round
   40 the 13 empty-closure || spellings outside its
   value-operator taxonomy, round 34 the 73 iterator
   closure arguments).  This module transcribes that
   surface 1:1 per helper, in body order, over all
   67 live-test .rs files (string/comment/raw-string
   aware, nested fn bodies excluded from their
   parent and counted in their own row, closure
   bodies included, attribute spans excluded; the fn
   census reconciles exactly 565 = 424 cases + 141
   helpers, the (file, name, line) row set and order
   equal the round-20 Helper_fn set and the round-45
   rows exactly with async agreement): 119 entries
   in 29 helpers, the other 112 spelling no closure
   in-body.  Async-led: 17 of 55 async helpers carry
   entries (84) against 12 of 86 sync (35).  Domains
   integration 91 entries in 16 helpers, exec 27/12,
   support 1/1, doctor 0/0; 17 of the 39 helper
   files carry entries; max 49 in
   worktree_start_and_fork, then daemon_startup 16
   -- the two scenario helpers hold 65 of the 119,
   assert_metric_point 11 next.  The subject is the
   parameter pattern as written without its type
   (request, metric, line; () for the empty closure,
   (ready,_) for a tuple destructure, key+_ for the
   sole two-parameter closure), the detail is
   ctx:<the callee the closure is handed to, from
   the enclosing call, or let/iife> and body:<expr
   or block>, plus typed/destructure/wildcard flags
   where the parameter list spells them, the int is
   the brace depth of the opening pipe inside the
   helper body (0 at body top level; struct and
   json! braces count, so it is syntactic nesting,
   not block nesting alone).

   - Plain_closure 102 in 25 helpers, the predicate
     spine: body:expr 85, body:block 17.  Contexts
     map 17, any 13, flat_map 12, find 11, and_then
     11, filter 10, filter_map 7, is_some_and 4,
     or_else 3, is_ok_and 3, map_err 3, is_none_or
     2, and split/retain/map_or/find_map/all/
     run_cloud_sandbox_command/let 1 each -- the
     iterator contexts (map/any/flat_map/find/
     filter/filter_map/find_map/all/retain) sum to
     the 73 closure arguments round 34 registered,
     its eighth filter_map taking a fn path instead.
     Subjects request 9 and metric 9 (the wiremock
     and metric-payload walks), line 7, t 5, entry/
     tool/event 4, _ 4 (the two or_else discards,
     the nested map |_| (()) and one more); 105 of
     the 106 parameterised closures take exactly one
     parameter, the sole exception the retain
     |key, _| environment scrub in daemon_startup.
     Tuple destructures 6 ((ready,_) twice,
     (before,_), (expected_key,expected_value),
     (path,access), (k,v)); no mut, ref, @ or
     or-pattern parameter anywhere, and no return
     type is ever spelled.
   - Empty_closure 13 in 7 helpers, every one a
     lazy error/context thunk: with_context 10 (the
     format! failure labels of the scenario helpers,
     7 expr and 3 block), or_else 1, ok_or_else 1,
     and the sole immediately-invoked (|| { .. })()
     in worktree_start_and_fork; body:expr 9,
     body:block 4.  No empty closure is move or
     async, and none is bound, stored or returned --
     each is consumed by the call it is passed to,
     as is every closure in this surface except the
     one let-bound layer below.
   - Move_closure 4 in 3 helpers, every one a
     wiremock responder capturing its fixture state:
     respond_with 3, and 1 (the mount_oauth matcher),
     every one body:block and typed
     |request: &wiremock::Request| (the exec_server
     one discarding as |_: &wiremock::Request|).
     The only other typed parameter is the sole
     let-bound closure, |contents: &str| in
     mock_startup_bundle; those 5 typed parameters
     are exactly round 45's 5 closure-param
     reference types.  No async closure anywhere;
     the 2 async move spellings in queue.rs are
     async blocks handed to tokio::spawn, not
     closures.  Subjects 48 distinct, 26 singletons,
     the 9 subjects with >= 4 ((), request, metric,
     line, t, entry, _, tool, event) hold 59 of 119;
     35 distinct details, ctx:map/body:expr 12 the
     mode, then flat_map and and_then expr 11 each;
     24 distinct contexts.  Depth 0 holds 40
     entries, depth >= 4 holds 18, max depth 8.
     Kinds per helper: 24 one, 4 two, 1 three
     (worktree_start_and_fork alone spells all
     three).  Doctor spells no closure at all,
     support the one with_context thunk in pid,
     exec 26 plain + 1 empty with no block body and
     no move, integration holds all 25 block bodies
     and all 4 move closures.

   Outside the taxonomy, counted here: the 39
   remaining single-| spellings are every one an
   or-pattern (the matches! command dispatch in
   daemon_startup, the PatCredentialChange and
   QueueResponse match arms), zero bitwise-or; with
   the 106 opening and 106 closing parameter pipes
   they reconcile round 39's 251 pipe tokens
   exactly.  Logical || 20, round 40's Or_or count,
   against the 13 empty closures here.  Recheck of
   rounds 34/39/40/45 against this extractor
   (registered, earlier rounds not rewritten):
   round 34's closure 73 and Map closure 17 /
   Flat_map 12 / Any 13 / Find 11 / Filter 10
   reproduce exactly as the ctx counts above;
   round 40's 13 empty closures and 20 Or_or
   reproduce; round 45's closure-param reference
   types 5 reproduce as the 5 typed parameters and
   its closure-tail borrow as the map(|tool|
   &tool[..]) entry.  The 漏登记 is the closure
   layer itself: 119 closures, their parameter
   patterns, capture forms and receiving callees no
   round registered as a surface, in particular the
   102 plain predicates and 10 with_context thunks.
   No production deviation found this round
   (test-only surface, no production cli code
   touched).  Goldens cross-check the row set
   against the round-20 Helper_fn registry and the
   round-45 rows (exact set and order equality on
   file/name/line, async agreement), pin every
   aggregate and per-domain split, the subject/
   detail shapes and depths.  Nothing here runs a
   test; live replay of the 424 stays with the
   differential loop.

   Reuse: ococ has no codex live-test surface;
   nothing carried verbatim per lion criterion, no
   link to ocaml_opencode_lib.  New-write share:
   100% (helper closure data is upstream semantics
   copied 1:1; parameter names, callees and counts
   only, no string or fixture values). *)

type helper_closure_kind =
  | Plain_closure
  | Empty_closure
  | Move_closure

type helper_closure_domain =
  | Doctor_helper
  | Integration_helper
  | Exec_helper
  | Support_helper

type live_helper_closure_case = {
  hcl_file : string;
  hcl_name : string;
  hcl_line : int;
  hcl_async : bool;
  hcl_entries :
    (helper_closure_kind * string * string * int) list;
      (* kind, parameter pattern, ctx/body detail,
         brace depth, in body order *)
}

let hcl file name line async_ entries =
  {
    hcl_file = file;
    hcl_name = name;
    hcl_line = line;
    hcl_async = async_;
    hcl_entries = entries;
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

let live_helper_closure_cases =
  [


    (* cli/tests/app_server.rs *)
    hcl "cli/tests/app_server.rs" "codex_command" 14 false [];

    (* cli/tests/app_server_daemon/package.rs *)
    hcl "cli/tests/app_server_daemon/package.rs" "packaged_daemon_launch" 21 false [];

    (* cli/tests/app_server_daemon/support.rs *)
    hcl "cli/tests/app_server_daemon/support.rs" "new" 24 false [];
    hcl "cli/tests/app_server_daemon/support.rs" "command" 75 false [];
    hcl "cli/tests/app_server_daemon/support.rs" "lifecycle" 81 false [];
    hcl "cli/tests/app_server_daemon/support.rs" "pid" 94 false
      [(Empty_closure, "()", "ctx:with_context/body:expr", 0)];
    hcl "cli/tests/app_server_daemon/support.rs" "drop" 104 false [];
    hcl "cli/tests/app_server_daemon/support.rs" "signal" 116 false [];
    hcl "cli/tests/app_server_daemon/support.rs" "wait_for_exit" 126 false [];

    (* cli/tests/app_server_daemon_windows.rs *)
    hcl "cli/tests/app_server_daemon_windows.rs" "drop" 56 false [];

    (* cli/tests/cloud_config.rs *)
    hcl "cli/tests/cloud_config.rs" "for_backend" 59 true [];
    hcl "cli/tests/cloud_config.rs" "new" 105 true [];
    hcl "cli/tests/cloud_config.rs" "command" 142 false [];
    hcl "cli/tests/cloud_config.rs" "output" 160 true [];
    hcl "cli/tests/cloud_config.rs" "assert_user_config_unchanged" 173 false [];
    hcl "cli/tests/cloud_config.rs" "mock_startup_bundle" 475 true
      [(Plain_closure, "contents", "ctx:let/body:block/typed", 0)];
    hcl "cli/tests/cloud_config.rs" "successful_json" 535 true [];
    hcl "cli/tests/cloud_config.rs" "check_registration" 764 true
      [(Plain_closure, "request", "ctx:map/body:expr", 0)];

    (* cli/tests/common/remote_exec.rs *)
    hcl "cli/tests/common/remote_exec.rs" "start" 38 true [];
    hcl "cli/tests/common/remote_exec.rs" "caller_command" 109 false [];

    (* cli/tests/daemon_startup.rs *)
    hcl "cli/tests/daemon_startup.rs" "check_terminal_resume_procfs" 16 false
      [(Plain_closure, "byte", "ctx:split/body:expr", 1); 
        (Plain_closure, "entry", "ctx:any/body:expr", 1)];
    hcl "cli/tests/daemon_startup.rs" "daemon_startup" 241 true
      [(Plain_closure, "key+_", "ctx:retain/body:block/wildcard", 1); 
        (Plain_closure, "_", "ctx:or_else/body:expr/wildcard", 1); 
        (Plain_closure, "(ready,_)", "ctx:is_some_and/body:expr/destructure", 4); 
        (Plain_closure, "end", "ctx:is_none_or/body:expr", 3); 
        (Plain_closure, "c", "ctx:filter/body:expr", 3); 
        (Plain_closure, "part", "ctx:any/body:block", 4); 
        (Plain_closure, "pid", "ctx:is_ok_and/body:expr", 5); 
        (Plain_closure, "(before,_)", "ctx:is_some_and/body:expr/destructure", 5); 
        (Plain_closure, "s", "ctx:find/body:expr", 5); 
        (Plain_closure, "arg", "ctx:map/body:expr", 5); 
        (Plain_closure, "line", "ctx:find/body:expr", 6); 
        (Empty_closure, "()", "ctx:with_context/body:expr", 1); 
        (Plain_closure, "(ready,_)", "ctx:map_or/body:expr/destructure", 1); 
        (Plain_closure, "text", "ctx:any/body:expr", 1); 
        (Plain_closure, "tool", "ctx:find/body:expr", 2); 
        (Plain_closure, "tool", "ctx:map/body:expr", 2)];

    (* cli/tests/debug_clear_memories.rs *)
    hcl "cli/tests/debug_clear_memories.rs" "codex_command" 9 false [];

    (* cli/tests/debug_models.rs *)
    hcl "cli/tests/debug_models.rs" "codex_command" 6 false [];

    (* cli/tests/doctor_enterprise_network.rs *)
    hcl "cli/tests/doctor_enterprise_network.rs" "local_provider" 24 true [];
    hcl "cli/tests/doctor_enterprise_network.rs" "local_command" 46 false [];
    hcl "cli/tests/doctor_enterprise_network.rs" "doctor_report" 454 false [];

    (* cli/tests/doctor_path_safety.rs *)
    hcl "cli/tests/doctor_path_safety.rs" "new" 36 false [];
    hcl "cli/tests/doctor_path_safety.rs" "command" 118 false [];

    (* cli/tests/exec_server.rs *)
    hcl "cli/tests/exec_server.rs" "codex_command" 64 false [];
    hcl "cli/tests/exec_server.rs" "assert_pat_registry_reload" 219 true
      [
        (Move_closure, "_", "ctx:respond_with/body:block/typed+wildcard", 0); 
        (Plain_closure, "requests", "ctx:map/body:expr", 0)];
    hcl "cli/tests/exec_server.rs" "accept_parent_lifetime_websocket" 1041 true [];
    hcl "cli/tests/exec_server.rs" "registered_parent_lifetime_executor_public_key" 1054 true
      [(Plain_closure, "request", "ctx:find/body:expr", 0)];
    hcl "cli/tests/exec_server.rs" "proxy_parent_lifetime_relay" 1069 true [];
    hcl "cli/tests/exec_server.rs" "send_json_line" 1241 true [];
    hcl "cli/tests/exec_server.rs" "wait_for_response" 1300 true [];
    hcl "cli/tests/exec_server.rs" "assert_metric_point" 1320 false
      [(Plain_closure, "payload", "ctx:flat_map/body:expr", 0); 
        (Plain_closure, "resource", "ctx:flat_map/body:expr", 0); 
        (Plain_closure, "scope", "ctx:flat_map/body:expr", 0); 
        (Plain_closure, "metric", "ctx:filter/body:expr", 0); 
        (Plain_closure, "metric", "ctx:flat_map/body:block", 0); 
        (Plain_closure, "kind", "ctx:find_map/body:expr", 1); 
        (Plain_closure, "point", "ctx:any/body:block", 0); 
        (Plain_closure, "(expected_key,expected_value)", "ctx:all/body:block/destructure", 1); 
        (Plain_closure, "actual", "ctx:any/body:block", 2); 
        (Empty_closure, "()", "ctx:or_else/body:expr", 1); 
        (Plain_closure, "expected", "ctx:is_none_or/body:expr", 1)];

    (* cli/tests/features.rs *)
    hcl "cli/tests/features.rs" "codex_command" 22 false [];

    (* cli/tests/login.rs *)
    hcl "cli/tests/login.rs" "codex_command" 33 false [];
    hcl "cli/tests/login.rs" "workload_identity_command" 39 false [];
    hcl "cli/tests/login.rs" "write_file_auth_config" 51 false [];
    hcl "cli/tests/login.rs" "read_auth_json" 59 false [];

    (* cli/tests/marketplace_add.rs *)
    hcl "cli/tests/marketplace_add.rs" "codex_command" 11 false [];
    hcl "cli/tests/marketplace_add.rs" "write_marketplace_source" 17 false [];

    (* cli/tests/marketplace_remove.rs *)
    hcl "cli/tests/marketplace_remove.rs" "codex_command" 12 false [];
    hcl "cli/tests/marketplace_remove.rs" "configured_marketplace_update" 18 false [];
    hcl "cli/tests/marketplace_remove.rs" "write_installed_marketplace" 27 false [];

    (* cli/tests/marketplace_upgrade.rs *)
    hcl "cli/tests/marketplace_upgrade.rs" "codex_command" 10 false [];

    (* cli/tests/mcp_add_remove.rs *)
    hcl "cli/tests/mcp_add_remove.rs" "codex_command" 17 false [];

    (* cli/tests/mcp_list.rs *)
    hcl "cli/tests/mcp_list.rs" "codex_command" 32 false [];
    hcl "cli/tests/mcp_list.rs" "configure_http_oauth_server" 38 true [];

    (* cli/tests/mcp_login.rs *)
    hcl "cli/tests/mcp_login.rs" "new" 41 true [];
    hcl "cli/tests/mcp_login.rs" "with_scopes" 45 true
      [(Plain_closure, "secret", "ctx:map/body:expr", 0)];
    hcl "cli/tests/mcp_login.rs" "mount_oauth" 75 true
      [(Move_closure, "request", "ctx:and/body:block/typed", 0)];
    hcl "cli/tests/mcp_login.rs" "mount_resource_metadata" 112 true [];
    hcl "cli/tests/mcp_login.rs" "start" 136 true [];
    hcl "cli/tests/mcp_login.rs" "read_authorization_url" 173 true [];
    hcl "cli/tests/mcp_login.rs" "callback" 201 false [];
    hcl "cli/tests/mcp_login.rs" "finish" 212 true [];
    hcl "cli/tests/mcp_login.rs" "assert_no_browser_exchanges_pasted_callback_and_saves_credentials" 332 true
      [(Plain_closure, "r", "ctx:filter/body:expr", 0)];

    (* cli/tests/plugin_cli.rs *)
    hcl "cli/tests/plugin_cli.rs" "marketplace_list_row" 38 false [];
    hcl "cli/tests/plugin_cli.rs" "codex_command" 46 false [];
    hcl "cli/tests/plugin_cli.rs" "codex_command_in" 53 false [];
    hcl "cli/tests/plugin_cli.rs" "configured_local_marketplace" 59 false [];
    hcl "cli/tests/plugin_cli.rs" "write_plugins_enabled_config" 68 false [];
    hcl "cli/tests/plugin_cli.rs" "write_marketplace_source_with_manifest" 78 false [];
    hcl "cli/tests/plugin_cli.rs" "write_marketplace_source" 99 false [];
    hcl "cli/tests/plugin_cli.rs" "write_marketplace_source_with_explicit_empty_products" 117 false [];
    hcl "cli/tests/plugin_cli.rs" "setup_local_marketplace" 138 false [];
    hcl "cli/tests/plugin_cli.rs" "setup_unconfigured_local_marketplace" 152 false [];
    hcl "cli/tests/plugin_cli.rs" "setup_local_marketplace_with_explicit_empty_products" 160 false [];
    hcl "cli/tests/plugin_cli.rs" "setup_configured_marketplace_without_manifest" 174 false [];
    hcl "cli/tests/plugin_cli.rs" "setup_configured_marketplace_with_malformed_manifest" 187 false [];
    hcl "cli/tests/plugin_cli.rs" "setup_local_marketplace_with_implicit_system_roots" 209 false [];
    hcl "cli/tests/plugin_cli.rs" "setup_custom_marketplace_under_implicit_system_root" 244 false [];
    hcl "cli/tests/plugin_cli.rs" "remove_installed_plugin_config" 264 false [];
    hcl "cli/tests/plugin_cli.rs" "setup_configured_local_marketplace_with_missing_source" 288 false [];
    hcl "cli/tests/plugin_cli.rs" "setup_configured_local_marketplace_with_invalid_name" 302 false [];
    hcl "cli/tests/plugin_cli.rs" "assert_configured_marketplace_snapshot_failure" 317 false [];
    hcl "cli/tests/plugin_cli.rs" "assert_marketplace_failure" 332 false [];
    hcl "cli/tests/plugin_cli.rs" "assert_plugin_list_succeeds_when_stdout_closes_early" 654 true
      [(Plain_closure, "index", "ctx:map/body:block", 0)];
    hcl "cli/tests/plugin_cli.rs" "sample_remote_plugin_bundle" 1194 false [];
    hcl "cli/tests/plugin_cli.rs" "new" 1222 true [];
    hcl "cli/tests/plugin_cli.rs" "write_local_curated_marketplace" 1262 false [];
    hcl "cli/tests/plugin_cli.rs" "run" 1295 true [];
    hcl "cli/tests/plugin_cli.rs" "success" 1309 true [];
    hcl "cli/tests/plugin_cli.rs" "expected_remote_installation" 1320 false [];

    (* cli/tests/queue.rs *)
    hcl "cli/tests/queue.rs" "socket_test_home" 31 false [];
    hcl "cli/tests/queue.rs" "respond_to_queue_request" 40 true [];
    hcl "cli/tests/queue.rs" "run_remote_queue_command" 225 true
      [(Empty_closure, "()", "ctx:with_context/body:expr", 0)];
    hcl "cli/tests/queue.rs" "wait_for_socket" 273 true [];
    hcl "cli/tests/queue.rs" "assert_queue_rejects_daemon_bypass" 991 true [];

    (* cli/tests/rollout_trace.rs *)
    hcl "cli/tests/rollout_trace.rs" "reduce_with_recording_binary" 333 true [];

    (* cli/tests/sandbox_cloud_config.rs *)
    hcl "cli/tests/sandbox_cloud_config.rs" "run_cloud_sandbox" 253 true
      [
        (Plain_closure, "cmd", "ctx:run_cloud_sandbox_command/body:block", 0)];
    hcl "cli/tests/sandbox_cloud_config.rs" "run_cloud_sandbox_command" 271 true
      [(Plain_closure, "request", "ctx:map/body:expr", 0)];

    (* cli/tests/sandbox_network_proxy.rs *)
    hcl "cli/tests/sandbox_network_proxy.rs" "sandbox_unavailable" 18 false [];

    (* cli/tests/sandbox_tty.rs *)
    hcl "cli/tests/sandbox_tty.rs" "run_probe" 93 true [];

    (* cli/tests/shared_sandbox_launcher.rs *)
    hcl "cli/tests/shared_sandbox_launcher.rs" "sandbox_available" 29 false [];
    hcl "cli/tests/shared_sandbox_launcher.rs" "sandbox_available" 46 false [];
    hcl "cli/tests/shared_sandbox_launcher.rs" "spawn_launcher" 95 false [];
    hcl "cli/tests/shared_sandbox_launcher.rs" "start_launcher" 111 true [];
    hcl "cli/tests/shared_sandbox_launcher.rs" "next_event" 120 true [];
    hcl "cli/tests/shared_sandbox_launcher.rs" "stop_launcher" 160 true [];

    (* cli/tests/update.rs *)
    hcl "cli/tests/update.rs" "codex_command" 6 false [];

    (* cli/tests/worktree.rs *)
    hcl "cli/tests/worktree.rs" "git" 20 false [];
    hcl "cli/tests/worktree.rs" "feed" 44 false [];
    hcl "cli/tests/worktree.rs" "rejected_start" 77 true
      [(Empty_closure, "()", "ctx:with_context/body:expr", 0)];
    hcl "cli/tests/worktree.rs" "worktree_start_and_fork" 151 true
      [(Plain_closure, "_", "ctx:or_else/body:expr/wildcard", 1); 
        (Move_closure, "request", "ctx:respond_with/body:block/typed", 1); 
        (Move_closure, "request", "ctx:respond_with/body:block/typed", 1); 
        (Empty_closure, "()", "ctx:iife/body:block", 2); 
        (Plain_closure, "line", "ctx:filter_map/body:expr", 3); 
        (Plain_closure, "path", "ctx:find/body:block", 3); 
        (Plain_closure, "input", "ctx:is_some_and/body:block", 5); 
        (Plain_closure, "item", "ctx:any/body:block", 6); 
        (Plain_closure, "content", "ctx:is_some_and/body:block", 7); 
        (Plain_closure, "part", "ctx:any/body:expr", 8); 
        (Plain_closure, "result", "ctx:is_ok_and/body:expr", 2); 
        (Empty_closure, "()", "ctx:with_context/body:expr", 2); 
        (Plain_closure, "resource", "ctx:flat_map/body:expr", 7); 
        (Plain_closure, "scope", "ctx:flat_map/body:expr", 7); 
        (Plain_closure, "metric", "ctx:filter/body:expr", 7); 
        (Plain_closure, "metric", "ctx:flat_map/body:expr", 7); 
        (Plain_closure, "point", "ctx:any/body:expr", 7); 
        (Plain_closure, "attribute", "ctx:any/body:expr", 7); 
        (Empty_closure, "()", "ctx:with_context/body:expr", 3); 
        (Plain_closure, "result", "ctx:map/body:expr", 1); 
        (Plain_closure, "_", "ctx:map/body:expr/wildcard", 1); 
        (Empty_closure, "()", "ctx:with_context/body:expr", 4); 
        (Plain_closure, "request", "ctx:filter/body:expr", 1); 
        (Plain_closure, "request", "ctx:map/body:expr", 1); 
        (Plain_closure, "payload", "ctx:flat_map/body:expr", 2); 
        (Plain_closure, "resource", "ctx:flat_map/body:expr", 2); 
        (Plain_closure, "scope", "ctx:flat_map/body:expr", 2); 
        (Plain_closure, "metric", "ctx:find/body:expr", 3); 
        (Plain_closure, "metric", "ctx:filter/body:expr", 2); 
        (Plain_closure, "metric", "ctx:flat_map/body:expr", 2); 
        (Plain_closure, "attribute", "ctx:map/body:block", 2); 
        (Plain_closure, "metric", "ctx:filter/body:expr", 2); 
        (Plain_closure, "metric", "ctx:flat_map/body:expr", 2); 
        (Plain_closure, "attribute", "ctx:map/body:block", 3); 
        (Empty_closure, "()", "ctx:with_context/body:block", 1); 
        (Empty_closure, "()", "ctx:with_context/body:block", 1); 
        (Empty_closure, "()", "ctx:with_context/body:block", 1); 
        (Plain_closure, "item", "ctx:filter_map/body:expr", 1); 
        (Plain_closure, "part", "ctx:filter_map/body:expr", 1); 
        (Plain_closure, "tool", "ctx:find/body:expr", 1); 
        (Plain_closure, "tool", "ctx:map/body:expr", 1); 
        (Plain_closure, "request", "ctx:any/body:expr", 2); 
        (Plain_closure, "r", "ctx:map/body:expr", 2); 
        (Plain_closure, "line", "ctx:filter_map/body:expr", 2); 
        (Plain_closure, "path", "ctx:find/body:block", 2); 
        (Plain_closure, "line", "ctx:any/body:expr", 3); 
        (Plain_closure, "line", "ctx:filter_map/body:expr", 0); 
        (Plain_closure, "path", "ctx:find/body:block", 0); 
        (Plain_closure, "line", "ctx:any/body:expr", 1)];
    hcl "cli/tests/worktree.rs" "drop" 279 false [];

    (* exec/tests/event_processor_with_json_output.rs *)
    hcl "exec/tests/event_processor_with_json_output.rs" "final_answer_events" 1596 false [];
    hcl "exec/tests/event_processor_with_json_output.rs" "check_streamed_final_message" 1831 false [];

    (* exec/tests/suite/approval_policy.rs *)
    hcl "exec/tests/suite/approval_policy.rs" "run_exec_with_config" 7 true [];
    hcl "exec/tests/suite/approval_policy.rs" "run_exec_with_auto_review_config" 34 true [];

    (* exec/tests/suite/completion_backfill_tests.rs *)
    hcl "exec/tests/suite/completion_backfill_tests.rs" "body_contains" 17 false
      [(Plain_closure, "body", "ctx:is_ok_and/body:expr", 0)];

    (* exec/tests/suite/daybreak.rs *)
    hcl "exec/tests/suite/daybreak.rs" "started_thread" 9 false
      [(Plain_closure, "line", "ctx:filter_map/body:expr", 0); 
        (Plain_closure, "event", "ctx:find/body:expr", 0); 
        (Plain_closure, "event", "ctx:and_then/body:expr", 0)];
    hcl "exec/tests/suite/daybreak.rs" "configured_daybreak_exec" 225 true [];

    (* exec/tests/suite/ephemeral.rs *)
    hcl "exec/tests/suite/ephemeral.rs" "exec_sse_response" 10 false [];
    hcl "exec/tests/suite/ephemeral.rs" "session_rollout_count" 18 false
      [(Plain_closure, "entry", "ctx:filter/body:expr", 0); 
        (Plain_closure, "entry", "ctx:filter/body:expr", 0)];

    (* exec/tests/suite/resume.rs *)
    hcl "exec/tests/suite/resume.rs" "find_session_file_containing_marker" 20 false
      [(Plain_closure, "t", "ctx:and_then/body:expr", 2); 
        (Plain_closure, "t", "ctx:and_then/body:expr", 2)];
    hcl "exec/tests/suite/resume.rs" "extract_conversation_id" 68 false
      [(Plain_closure, "p", "ctx:and_then/body:expr", 0); 
        (Plain_closure, "v", "ctx:and_then/body:expr", 0)];
    hcl "exec/tests/suite/resume.rs" "last_user_image_count" 80 false
      [(Plain_closure, "t", "ctx:and_then/body:expr", 1); 
        (Plain_closure, "t", "ctx:and_then/body:expr", 1); 
        (Plain_closure, "r", "ctx:and_then/body:expr", 1); 
        (Plain_closure, "v", "ctx:and_then/body:expr", 1); 
        (Plain_closure, "entry", "ctx:filter/body:expr", 1); 
        (Plain_closure, "t", "ctx:and_then/body:expr", 1)];
    hcl "exec/tests/suite/resume.rs" "exec_sse_response" 113 false [];
    hcl "exec/tests/suite/resume.rs" "mount_exec_responses" 123 true [];

    (* exec/tests/suite/sandbox.rs *)
    hcl "exec/tests/suite/sandbox.rs" "spawn_command_under_sandbox" 15 true
      [(Plain_closure, "err", "ctx:map_err/body:expr", 0); 
        (Plain_closure, "err", "ctx:map_err/body:expr", 0); 
        (Empty_closure, "()", "ctx:ok_or_else/body:expr", 0); 
        (Plain_closure, "err", "ctx:map_err/body:expr", 0)];
    hcl "exec/tests/suite/sandbox.rs" "linux_sandbox_test_env" 101 true [];
    hcl "exec/tests/suite/sandbox.rs" "can_apply_linux_sandbox_policy" 124 true
      [(Plain_closure, "status", "ctx:map/body:expr", 0)];
    hcl "exec/tests/suite/sandbox.rs" "unix_sock_body" 419 false [];
    hcl "exec/tests/suite/sandbox.rs" "run_code_under_sandbox" 505 true
      [(Plain_closure, "a", "ctx:any/body:expr", 1)];

    (* exec/tests/suite/seatbelt.rs *)
    hcl "exec/tests/suite/seatbelt.rs" "workspace_fixture" 122 false [];
    hcl "exec/tests/suite/seatbelt.rs" "permission_profile" 133 false
      [
        (Plain_closure, "(path,access)", "ctx:map/body:expr/destructure", 0)];
    hcl "exec/tests/suite/seatbelt.rs" "denied_glob_profile" 154 false [];
    hcl "exec/tests/suite/seatbelt.rs" "run_sandboxed_command" 164 true [];
    hcl "exec/tests/suite/seatbelt.rs" "run_path_command" 184 true [];
    hcl "exec/tests/suite/seatbelt.rs" "assert_denied_read" 198 true [];
    hcl "exec/tests/suite/seatbelt.rs" "assert_file_contents" 212 false [];
    hcl "exec/tests/suite/seatbelt.rs" "run_shell_command" 216 true [];
    hcl "exec/tests/suite/seatbelt.rs" "run_after_policy_applied" 236 true [];

    (* exec/tests/suite/server_error_exit.rs *)
    hcl "exec/tests/suite/server_error_exit.rs" "command" 33 false
      [(Plain_closure, "(k,v)", "ctx:filter_map/body:expr/destructure", 0); 
        (Plain_closure, "v", "ctx:map/body:expr", 0)];
    hcl "exec/tests/suite/server_error_exit.rs" "check_sigterm_cleanup" 102 true [];

    (* exec/tests/suite/worktree.rs *)
    hcl "exec/tests/suite/worktree.rs" "git" 24 false [];
    hcl "exec/tests/suite/worktree.rs" "started_thread" 43 false
      [(Plain_closure, "event", "ctx:find/body:expr", 0); 
        (Plain_closure, "event", "ctx:and_then/body:expr", 0)];
  ]

let live_helper_closure_case_count =
  List.length live_helper_closure_cases

let key file name line =
  file ^ "\t" ^ name ^ "\t" ^ string_of_int line

let row_keys =
  List.sort String.compare
    (List.map
       (fun c -> key c.hcl_file c.hcl_name c.hcl_line)
       live_helper_closure_cases)

let all_entries =
  List.concat_map (fun c -> c.hcl_entries)
    live_helper_closure_cases

let kind_count kind =
  List.length
    (List.filter (fun (k, _, _, _) -> k = kind)
       all_entries)

let kind_cases kind =
  List.length
    (List.filter
       (fun c ->
         List.exists (fun (k, _, _, _) -> k = kind)
           c.hcl_entries)
       live_helper_closure_cases)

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

let detail_contains_count needle =
  List.length
    (List.filter
       (fun (_, _, d, _) -> contains d needle)
       all_entries)

let kind_detail_contains_count kind needle =
  List.length
    (List.filter
       (fun (k, _, d, _) -> k = kind && contains d needle)
       all_entries)

let kind_subject_count kind subject =
  List.length
    (List.filter
       (fun (k, s, _, _) -> k = kind && s = subject)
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
      + if domain_of_file c.hcl_file = domain then
          List.length c.hcl_entries
        else 0)
    0 live_helper_closure_cases

let domain_kind_count domain kind =
  List.fold_left
    (fun acc c ->
      acc
      + if domain_of_file c.hcl_file = domain then
          List.length
            (List.filter
               (fun (k, _, _, _) -> k = kind)
               c.hcl_entries)
        else 0)
    0 live_helper_closure_cases

let domain_cases domain =
  List.length
    (List.filter
       (fun c ->
         domain_of_file c.hcl_file = domain
         && c.hcl_entries <> [])
       live_helper_closure_cases)

let domain_rows domain =
  List.length
    (List.filter
       (fun c -> domain_of_file c.hcl_file = domain)
       live_helper_closure_cases)

let cases_with_kind_count n =
  List.length
    (List.filter
       (fun c ->
         c.hcl_entries <> []
         && List.length
              (List.sort_uniq compare
                 (List.map (fun (k, _, _, _) -> k)
                    c.hcl_entries))
            = n)
       live_helper_closure_cases)



let live_helper_closure_goldens_check () =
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
  let round45_keys =
    List.sort String.compare
      (List.map
         (fun c ->
           let open
             Codex_cli_live_test_helper_borrow_surface
           in
           key c.hb_file c.hb_name c.hb_line)
         Codex_cli_live_test_helper_borrow_surface
         .live_helper_borrow_cases)
  in
  [
    ( "141 helper rows, set equals round-20 Helper_fn \
       registry and round-45 rows",
      live_helper_closure_case_count = 141
      && row_keys = registry_keys
      && row_keys = round45_keys );
    ( "row order and async flags agree with round 45, \
       55 async",
      List.length
        (List.filter (fun c -> c.hcl_async)
           live_helper_closure_cases)
      = 55
      && List.for_all2
           (fun c d ->
             let open
               Codex_cli_live_test_helper_borrow_surface
             in
             c.hcl_file = d.hb_file
             && c.hcl_name = d.hb_name
             && c.hcl_line = d.hb_line
             && c.hcl_async = d.hb_async)
           live_helper_closure_cases
           Codex_cli_live_test_helper_borrow_surface
           .live_helper_borrow_cases );
    ( "119 entries in 29 helpers, 112 without",
      List.length all_entries = 119
      && List.length
           (List.filter
              (fun c -> c.hcl_entries <> [])
              live_helper_closure_cases)
         = 29
      && List.length
           (List.filter
              (fun c -> c.hcl_entries = [])
              live_helper_closure_cases)
         = 112 );
    ( "async-led: 17 of 55 async (84), 12 of 86 sync \
       (35) carry entries",
      List.length
        (List.filter
           (fun c -> c.hcl_async && c.hcl_entries <> [])
           live_helper_closure_cases)
      = 17
      && List.length
           (List.filter
              (fun c ->
                (not c.hcl_async) && c.hcl_entries <> [])
              live_helper_closure_cases)
         = 12
      && List.fold_left
           (fun acc c ->
             acc
             + if c.hcl_async then
                 List.length c.hcl_entries
               else 0)
           0 live_helper_closure_cases
         = 84 );
    ( "91 integration, 27 exec, 1 support, 0 doctor \
       entries",
      domain_entries Integration_helper = 91
      && domain_entries Exec_helper = 27
      && domain_entries Support_helper = 1
      && domain_entries Doctor_helper = 0 );
    ( "95/32/9/5 rows, 16/12/1/0 helpers with entries \
       by domain",
      domain_rows Integration_helper = 95
      && domain_rows Exec_helper = 32
      && domain_rows Support_helper = 9
      && domain_rows Doctor_helper = 5
      && domain_cases Integration_helper = 16
      && domain_cases Exec_helper = 12
      && domain_cases Support_helper = 1
      && domain_cases Doctor_helper = 0 );
    ( "39 files define helpers, 17 carry entries",
      distinct
        (List.map (fun c -> c.hcl_file)
           live_helper_closure_cases)
      = 39
      && distinct
           (List.filter_map
              (fun c ->
                if c.hcl_entries <> [] then
                  Some c.hcl_file
                else None)
              live_helper_closure_cases)
         = 17 );
    ( "max 49 entries in one helper, two scenario \
       helpers hold 65",
      List.fold_left
        (fun acc c ->
          max acc (List.length c.hcl_entries))
        0 live_helper_closure_cases
      = 49
      && List.fold_left
           (fun acc c ->
             acc
             + if
                 c.hcl_name = "worktree_start_and_fork"
                 || c.hcl_name = "daemon_startup"
               then List.length c.hcl_entries
               else 0)
           0 live_helper_closure_cases
         = 65 );
    ( "Plain_closure 102 in 25, expr 85, block 17, \
       map 17",
      kind_count Plain_closure = 102
      && kind_cases Plain_closure = 25
      && kind_detail_contains_count Plain_closure
           "body:expr"
         = 85
      && kind_detail_contains_count Plain_closure
           "body:block"
         = 17
      && detail_contains_count "ctx:map/" = 17 );
    ( "Empty_closure 13, with_context 10, expr 9, \
       block 4, subject () 13",
      kind_count Empty_closure = 13
      && kind_detail_contains_count Empty_closure
           "ctx:with_context/"
         = 10
      && kind_detail_contains_count Empty_closure
           "body:expr"
         = 9
      && kind_detail_contains_count Empty_closure
           "body:block"
         = 4
      && subject_count "()" = 13
      && detail_contains_count "ctx:iife/" = 1 );
    ( "Move_closure 4, respond_with 3 and and 1, all \
       block and typed, request 3",
      kind_count Move_closure = 4
      && kind_cases Move_closure = 3
      && kind_detail_contains_count Move_closure
           "ctx:respond_with/"
         = 3
      && kind_detail_contains_count Move_closure
           "ctx:and/"
         = 1
      && kind_detail_contains_count Move_closure
           "body:block"
         = 4
      && kind_detail_contains_count Move_closure
           "typed"
         = 4
      && kind_subject_count Move_closure "request" = 3 );
    ( "ctx any 13, flat_map 12, find 11, and_then 11, \
       filter 10, filter_map 7",
      detail_contains_count "ctx:any/" = 13
      && detail_contains_count "ctx:flat_map/" = 12
      && detail_contains_count "ctx:find/" = 11
      && detail_contains_count "ctx:and_then/" = 11
      && detail_contains_count "ctx:filter/" = 10
      && detail_contains_count "ctx:filter_map/" = 7
      && detail_contains_count "ctx:is_some_and/" = 4 );
    ( "body expr 94, block 25, every block body in \
       integration",
      detail_contains_count "body:expr" = 94
      && detail_contains_count "body:block" = 25
      && domain_kind_count Exec_helper Plain_closure
         = 26
      && domain_kind_count Exec_helper Empty_closure
         = 1 );
    ( "destructure 6, typed 5, wildcard 5, sole \
       two-parameter key+_ retain",
      detail_contains_count "destructure" = 6
      && detail_contains_count "typed" = 5
      && detail_contains_count "wildcard" = 5
      && subject_count "key+_" = 1
      && detail_count "ctx:retain/body:block/wildcard"
         = 1
      && subject_count "(ready,_)" = 2 );
    ( "48 distinct subjects, request 9, metric 9, \
       line 7, t 5",
      distinct (List.map (fun (_, s, _, _) -> s)
                  all_entries)
      = 48
      && subject_count "request" = 9
      && subject_count "metric" = 9
      && subject_count "line" = 7
      && subject_count "t" = 5 );
    ( "26 singleton subjects, 9 subjects >= 4 hold \
       59 entries",
      List.length
        (List.filter (fun (_, n) -> n = 1) subject_counts)
      = 26
      && List.length
           (List.filter (fun (_, n) -> n >= 4)
              subject_counts)
         = 9
      && List.fold_left
           (fun acc (_, n) -> if n >= 4 then acc + n else acc)
           0 subject_counts
         = 59 );
    ( "35 distinct details, map-expr mode 12, \
       flat_map/and_then expr 11 each",
      distinct (List.map (fun (_, _, d, _) -> d)
                      all_entries)
      = 35
      && detail_count "ctx:map/body:expr" = 12
      && detail_count "ctx:flat_map/body:expr" = 11
      && detail_count "ctx:and_then/body:expr" = 11
      && detail_count "ctx:filter/body:expr" = 10 );
    ( "depth 0 holds 40, depth >= 4 holds 18, max \
       depth 8",
      List.length
        (List.filter (fun (_, _, _, d) -> d = 0)
           all_entries)
      = 40
      && List.length
           (List.filter (fun (_, _, _, d) -> d >= 4)
              all_entries)
         = 18
      && List.fold_left
           (fun acc (_, _, _, d) -> max acc d)
           0 all_entries
         = 8 );
    ( "kinds per helper: 24 one, 4 two, 1 three",
      cases_with_kind_count 1 = 24
      && cases_with_kind_count 2 = 4
      && cases_with_kind_count 3 = 1 );
    ( "doctor none, support one empty, integration \
       holds all 4 move closures",
      domain_entries Doctor_helper = 0
      && domain_kind_count Support_helper Empty_closure
         = 1
      && domain_kind_count Integration_helper
           Move_closure
         = 4
      && domain_kind_count Integration_helper
           Plain_closure
         = 76
      && domain_kind_count Integration_helper
           Empty_closure
         = 11 );
    ( "recheck rounds 34/39/40/45: 106 parameterised \
       closures, 73 iterator closures, 5 typed",
      kind_count Plain_closure + kind_count Move_closure
      = 106
      && detail_contains_count "ctx:map/"
         + detail_contains_count "ctx:any/"
         + detail_contains_count "ctx:flat_map/"
         + detail_contains_count "ctx:find/"
         + detail_contains_count "ctx:filter/"
         + detail_contains_count "ctx:filter_map/"
         + detail_contains_count "ctx:find_map/"
         + detail_contains_count "ctx:all/"
         + detail_contains_count "ctx:retain/"
         = 73
      && detail_contains_count "typed" = 5 );
  ]
