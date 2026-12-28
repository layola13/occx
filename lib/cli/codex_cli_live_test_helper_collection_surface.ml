(* Cli completeness deepening round 34: live-test
   helper-body collection/iterator surface
   (2026-12-25; upstream 52baeae).

   Remaining untranscribed cli surface was 0; rounds
   20/22/24/26-33 transcribed the helper definitions,
   imports, attributes and helper-body async/time,
   filesystem, JSON, network, environment/
   configuration, process-launch, assertion/failure
   and text surfaces, but no round extracted how the
   141 helper fns themselves build and walk
   collections -- the VecDeque of expected-screen
   steps the daemon scenario pops as output arrives,
   the env/args maps and vectors the scenario
   builders mutate, and the iterator chains that
   flatten metric payloads and request logs into
   assertions.  This module transcribes that surface
   1:1 per helper, in body order, over all 67
   live-test .rs files (string/comment/raw-string
   aware, nested fn bodies excluded from their
   parent and counted in their own row, closure
   bodies included; the fn census reconciles exactly
   565 = 424 cases + 141 helpers, the (file, name,
   line) row set and order equal the round-20
   Helper_fn set and the round-33 rows exactly with
   async agreement, and the same extractor's method
   census reproduces round 33's outside-taxonomy
   counts -- join 192, clone 28, as_str 27, len 20,
   is_empty 17, into_owned 10, chars 7): 339 entries
   in 46 helpers, the other 95 building and walking
   no collection in-body.  Async-led: 26 of 55 async
   helpers carry entries against 20 of 86 sync.
   Domains: integration 287 entries in 21 helpers,
   exec 49/23, support 1/1, doctor 2/1; 39 files
   define helpers, 20 carry entries; max 120 in
   worktree_start_and_fork, then daemon_startup 97
   and assert_metric_point 22 -- the two scenario
   helpers hold 217 of the 339.  The strings are the
   receiver terminal identifier (chain for a
   call/index/await expression, field0 for a
   tuple-field receiver, empty for a construction)
   and the detail (constructor spelling, collect
   turbofish target or inferred, closure, fn:<path>,
   literal:<verbatim first argument>, tuple, array,
   if_expr, dynamic:<head>), the int is the element
   count for a vec!/array/tuple argument and the
   argument count otherwise.

   - Construct 36 in 24 helpers: vec! 21 (54
     elements in all, sizes 1 x7, 2 x6, 3 x4, 5 x2,
     6 and 7, no empty or repeat form), Vec::new 7,
     HashMap::new 4, HashMap::from 2 (11 and 1
     pairs), BTreeMap::from 1 (5 pairs, the expected
     OAuth exchange), VecDeque::new 1 (the daemon
     steps queue).  Once 1 and Chain 1 are the
     doctor_path_safety PATH assembly
     (std::iter::once(bin).chain(split_paths)).
   - The steps queue is one helper's whole idiom:
     Push_back 32, Push_front 1, Front 3 and
     Pop_front 1, every one on receiver steps in
     daemon_startup, every push a 2-tuple of
     expected screen text and input bytes.
   - Map 29 in 17 (closure 17, fn: 12 -- str::
     to_owned 4, String::as_str 2, String::from,
     str::trim_end, Vec::as_slice, ToString::
     to_string, serde_json::from_str::<Value> and
     the exec_sse_response helper itself; the maps
     run over iterators, arrays, ranges and
     Option/Result alike), Collect 28 in 11
     (inferred 10, turbofish 18: Vec<_> 7, String 6
     -- the chars().take(n) output-prefix idiom --
     and 5 Result/HashMap targets), Insert 28 in 4,
     every key literal: env-family 22 (env 20,
     isolated and client_env 1 each), the expected-
     tags maps 4, servers and expected_exchange 1
     each.  Iter 22 in 8, Into_iter 19 in 5,
     Flatten 15 in 2 and Flat_map 12 in 2 -- the
     metric-payload flattening in assert_metric_point
     and worktree_start_and_fork holds nearly all of
     both.
   - Extend 20 in 4 (array 17 carrying 52 elements,
     one if_expr choosing the disable-feature pair,
     dynamic restricted_paths and extra_args), Push
     14 in 7 (5 literal argv words, agents x3),
     Any 13 in 5, Find 11 in 5, Filter 10 in 6,
     Filter_map 8 in 4 (7 closures and Result::ok
     over the WalkDir entries), Remove 9 in 4 (env 7:
     5 literal credential/token keys and 2
     dynamic:key loop removals; exchange
     code_verifier; field0 index 0 in feed), Take 6
     in 2, all chars().take of a literal 4000 x5 or
     200, Clear 4 in 2, Count 3 in 3, Next 3 in 3
     (lines x2 and the flattened metric chain),
     Extend_from_slice 3 in 2 (the two terminal-
     reply byte literals in feed), Skip 2 in 1,
     Entry 1 (env PATH or_default), Retain 1 (the
     TMUX/ZELLIJ env filter), Find_map 1, All 1,
     Into_values 1 (the credentials map).
   - Details in all: closure 73, empty 71,
     literal: 49, tuple 33, array 17, dynamic: 18,
     fn: 13.  Receivers: chain 162, empty 37,
     steps 37, env 29, args 21, requests 4, field0
     4.  21 helpers transform (map/filter family),
     11 mutate, 10 both source an iterator and run
     a terminal, 4 both construct and collect.
   - Outside the taxonomy, counted here: get 15
     (round 29 JSON Get_key, excluded here),
     take 7 non-iterator (Option::take 6 on child
     stdio/unmanaged, Read::take 1), next 6 on
     websocket/stream receivers, to_vec 10,
     as_slice 1, push_str 11 and len 20 / is_empty
     17 (round 33 text surface), resize 1 (the PTY
     session resize, not a Vec); zero census
     iter_mut, into_keys, copied, cloned,
     enumerate, zip, rev, sort, dedup, drain, pop,
     first, last, keys, values, contains_key,
     get_mut, swap_remove, append, truncate,
     reserve, capacity, fold, sum, min, max,
     position, partition, for_each.

   Recheck of round 30 against this extractor
   (registered, round 30 not rewritten): its
   Env_map_remove 7 reproduces exactly (5 literal,
   2 dynamic:key, both helpers), but its
   Env_map_insert 20 is 2 short -- the isolated and
   client_env CODEX_SQLITE_HOME inserts in
   worktree_start_and_fork, clones of the env map
   assembled for the rejected-start and fork-client
   runs, were not registered there; this taxonomy
   counts all 22 env-family inserts.  No other
   漏登记 found; round 29's Get_key 15 also
   reproduces as this extractor's get census,
   including the two map gets (params scope, form
   body client_secret) it classifies as JSON.  No
   production deviation found this round.  Goldens
   cross-check the row set against the round-20
   Helper_fn registry and the round-33 rows (exact
   set and order equality on file/name/line, async
   agreement), pin every aggregate and per-domain
   split, the detail shapes and overlaps.  Nothing
   here runs a test; live replay of the 424 stays
   with the differential loop.

   Reuse: ococ has no codex live-test surface;
   nothing carried verbatim per lion criterion, no
   link to ocaml_opencode_lib.  New-write share:
   100% (helper collection data is upstream
   semantics copied 1:1; literal details are key
   names, argv words and counts only, no fixture
   credential values). *)

type helper_collection_kind =
  | Construct
  | Once
  | Iter
  | Into_iter
  | Into_values
  | Map
  | Filter
  | Filter_map
  | Flat_map
  | Flatten
  | Chain
  | Skip
  | Take
  | Collect
  | Any
  | All
  | Find
  | Find_map
  | Count
  | Next
  | Push
  | Push_back
  | Push_front
  | Pop_front
  | Front
  | Insert
  | Extend
  | Extend_from_slice
  | Remove
  | Clear
  | Retain
  | Entry

type helper_collection_domain =
  | Doctor_helper
  | Integration_helper
  | Exec_helper
  | Support_helper

type live_helper_collection_case = {
  hc_file : string;
  hc_name : string;
  hc_line : int;
  hc_async : bool;
  hc_entries :
    (helper_collection_kind * string * string * int)
    list;
      (* kind, receiver, detail, element/argument
         count, in body order *)
}

let hc file name line async_ entries =
  {
    hc_file = file;
    hc_name = name;
    hc_line = line;
    hc_async = async_;
    hc_entries = entries;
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

let live_helper_collection_cases =
  [

    (* cli/tests/app_server.rs *)
    hc "cli/tests/app_server.rs" "codex_command" 14 false
      [];

    (* cli/tests/app_server_daemon/package.rs *)
    hc "cli/tests/app_server_daemon/package.rs" "packaged_daemon_launch" 21 false
      [];

    (* cli/tests/app_server_daemon/support.rs *)
    hc "cli/tests/app_server_daemon/support.rs" "new" 24 false
      [];
    hc "cli/tests/app_server_daemon/support.rs" "command" 75 false
      [];
    hc "cli/tests/app_server_daemon/support.rs" "lifecycle" 81 false
      [];
    hc "cli/tests/app_server_daemon/support.rs" "pid" 94 false
      [];
    hc "cli/tests/app_server_daemon/support.rs" "drop" 104 false
      [];
    hc "cli/tests/app_server_daemon/support.rs" "signal" 116 false
      [];
    hc "cli/tests/app_server_daemon/support.rs" "wait_for_exit" 126 false
      [];

    (* cli/tests/app_server_daemon_windows.rs *)
    hc "cli/tests/app_server_daemon_windows.rs" "drop" 56 false
      [];

    (* cli/tests/cloud_config.rs *)
    hc "cli/tests/cloud_config.rs" "for_backend" 59 true
      [(Construct, "", "Vec::new", 0)];
    hc "cli/tests/cloud_config.rs" "new" 105 true
      [];
    hc "cli/tests/cloud_config.rs" "command" 142 false
      [];
    hc "cli/tests/cloud_config.rs" "output" 160 true
      [];
    hc "cli/tests/cloud_config.rs" "assert_user_config_unchanged" 173 false
      [];
    hc "cli/tests/cloud_config.rs" "mock_startup_bundle" 475 true
      [];
    hc "cli/tests/cloud_config.rs" "successful_json" 535 true
      [];
    hc "cli/tests/cloud_config.rs" "check_registration" 764 true
      [(Iter, "requests", "", 0); (Map, "chain", "closure", 1); (Collect, "chain", "inferred", 0)];

    (* cli/tests/common/remote_exec.rs *)
    hc "cli/tests/common/remote_exec.rs" "start" 38 true
      [(Construct, "", "Vec::new", 0)];
    hc "cli/tests/common/remote_exec.rs" "caller_command" 109 false
      [];

    (* cli/tests/daemon_startup.rs *)
    hc "cli/tests/daemon_startup.rs" "check_terminal_resume_procfs" 16 false
      [(Any, "chain", "closure", 1)];
    hc "cli/tests/daemon_startup.rs" "daemon_startup" 241 true
      [(Construct, "", "vec!", 2); (Collect, "chain", "collect::<std::collections::HashMap<_,_>>", 0); (Remove, "env", "dynamic:key", 1); (Insert, "env", "literal:HOME", 2); (Entry, "env", "literal:PATH", 1); (Insert, "env", "literal:CODEX_HOME", 2); (Insert, "env", "literal:CODEX_SQLITE_HOME", 2); (Insert, "env", "literal:TERM", 2); (Remove, "env", "literal:OSC7577_TOKEN", 1); (Remove, "env", "literal:PROGRAM_RESUME_TOKEN", 1); (Retain, "env", "closure", 1); (Insert, "env", "literal:OSC7577_TOKEN", 2); (Insert, "env", "literal:PROGRAM_RESUME_TOKEN", 2); (Insert, "env", "literal:OSC7577_TOKEN_CONTROL", 2); (Construct, "", "vec!", 1); (Construct, "", "VecDeque::new", 0); (Insert, "env", "literal:AWS_CONFIG_FILE", 2); (Insert, "env", "literal:AWS_SHARED_CREDENTIALS_FILE", 2); (Remove, "env", "literal:AWS_ACCESS_KEY_ID", 1); (Remove, "env", "literal:AWS_SECRET_ACCESS_KEY", 1); (Insert, "env", "literal:AWS_REGION", 2); (Insert, "env", "literal:AWS_BEARER_TOKEN_BEDROCK", 2); (Extend, "args", "array", 4); (Map, "chain", "fn:str::to_owned", 1); (Extend, "args", "array", 6); (Map, "chain", "fn:str::to_owned", 1); (Extend, "args", "array", 2); (Push_back, "steps", "tuple", 2); (Extend, "args", "array", 7); (Map, "chain", "fn:String::from", 1); (Push_back, "steps", "tuple", 2); (Push_back, "steps", "tuple", 2); (Push_back, "steps", "tuple", 2); (Extend, "args", "array", 3); (Extend, "args", "array", 2); (Push_back, "steps", "tuple", 2); (Extend, "args", "array", 2); (Push_back, "steps", "tuple", 2); (Push_back, "steps", "tuple", 2); (Push, "args", "literal:agents", 1); (Push_back, "steps", "tuple", 2); (Push_back, "steps", "tuple", 2); (Push_back, "steps", "tuple", 2); (Push_back, "steps", "tuple", 2); (Push, "args", "literal:agents", 1); (Push_front, "steps", "tuple", 2); (Push, "args", "literal:agents", 1); (Push_back, "steps", "tuple", 2); (Extend, "args", "array", 3); (Push_back, "steps", "tuple", 2); (Push_back, "steps", "tuple", 2); (Push_back, "steps", "tuple", 2); (Push_back, "steps", "tuple", 2); (Push_back, "steps", "tuple", 2); (Push_back, "steps", "tuple", 2); (Push_back, "steps", "tuple", 2); (Push_back, "steps", "tuple", 2); (Push_back, "steps", "tuple", 2); (Push, "args", "dynamic:action", 1); (Push_back, "steps", "tuple", 2); (Push_back, "steps", "tuple", 2); (Push_back, "steps", "tuple", 2); (Extend, "args", "if_expr", 1); (Push_back, "steps", "tuple", 2); (Push_back, "steps", "tuple", 2); (Remove, "env", "literal:AWS_BEARER_TOKEN_BEDROCK", 1); (Push_back, "steps", "tuple", 2); (Push_back, "steps", "tuple", 2); (Push_back, "steps", "tuple", 2); (Extend, "args", "array", 2); (Push_back, "steps", "tuple", 2); (Push_back, "steps", "tuple", 2); (Push_back, "steps", "tuple", 2); (Insert, "env", "literal:CODEX_TEST_RESTRICTIVE_DAEMON_START", 2); (Construct, "", "vec!", 3); (Construct, "", "vec!", 5); (Front, "steps", "", 0); (Filter, "chain", "closure", 1); (Collect, "chain", "inferred", 0); (Front, "steps", "", 0); (Any, "chain", "closure", 1); (Pop_front, "steps", "", 0); (Clear, "output", "", 0); (Count, "chain", "", 0); (Map, "chain", "fn:str::trim_end", 1); (Collect, "chain", "collect::<Vec<_>>", 0); (Find, "chain", "closure", 1); (Map, "chain", "closure", 1); (Clear, "output", "", 0); (Find, "chain", "closure", 1); (Front, "steps", "", 0); (Iter, "chain", "", 0); (Any, "chain", "closure", 1); (Construct, "", "vec!", 1); (Iter, "chain", "", 0); (Find, "chain", "closure", 1); (Map, "search", "closure", 1)];

    (* cli/tests/debug_clear_memories.rs *)
    hc "cli/tests/debug_clear_memories.rs" "codex_command" 9 false
      [];

    (* cli/tests/debug_models.rs *)
    hc "cli/tests/debug_models.rs" "codex_command" 6 false
      [];

    (* cli/tests/doctor_enterprise_network.rs *)
    hc "cli/tests/doctor_enterprise_network.rs" "local_provider" 24 true
      [];
    hc "cli/tests/doctor_enterprise_network.rs" "local_command" 46 false
      [];
    hc "cli/tests/doctor_enterprise_network.rs" "doctor_report" 454 false
      [];

    (* cli/tests/doctor_path_safety.rs *)
    hc "cli/tests/doctor_path_safety.rs" "new" 36 false
      [(Once, "", "dynamic:bin", 1); (Chain, "chain", "dynamic:std::env::split_paths", 1)];
    hc "cli/tests/doctor_path_safety.rs" "command" 118 false
      [];

    (* cli/tests/exec_server.rs *)
    hc "cli/tests/exec_server.rs" "codex_command" 64 false
      [];
    hc "cli/tests/exec_server.rs" "assert_pat_registry_reload" 219 true
      [(Map, "chain", "closure", 1)];
    hc "cli/tests/exec_server.rs" "accept_parent_lifetime_websocket" 1041 true
      [];
    hc "cli/tests/exec_server.rs" "registered_parent_lifetime_executor_public_key" 1054 true
      [(Iter, "requests", "", 0); (Find, "chain", "closure", 1)];
    hc "cli/tests/exec_server.rs" "proxy_parent_lifetime_relay" 1069 true
      [];
    hc "cli/tests/exec_server.rs" "send_json_line" 1241 true
      [(Push, "encoded", "dynamic:b", 1)];
    hc "cli/tests/exec_server.rs" "wait_for_response" 1300 true
      [];
    hc "cli/tests/exec_server.rs" "assert_metric_point" 1320 false
      [(Iter, "payloads", "", 0); (Flat_map, "chain", "closure", 1); (Into_iter, "chain", "", 0); (Flatten, "chain", "", 0); (Flat_map, "chain", "closure", 1); (Into_iter, "chain", "", 0); (Flatten, "chain", "", 0); (Flat_map, "chain", "closure", 1); (Into_iter, "chain", "", 0); (Flatten, "chain", "", 0); (Filter, "chain", "closure", 1); (Flat_map, "chain", "closure", 1); (Into_iter, "chain", "", 0); (Find_map, "chain", "closure", 1); (Into_iter, "chain", "", 0); (Flatten, "chain", "", 0); (Any, "chain", "closure", 1); (Map, "chain", "fn:Vec::as_slice", 1); (Iter, "attributes", "", 0); (All, "chain", "closure", 1); (Iter, "actual_attributes", "", 0); (Any, "chain", "closure", 1)];

    (* cli/tests/features.rs *)
    hc "cli/tests/features.rs" "codex_command" 22 false
      [];

    (* cli/tests/login.rs *)
    hc "cli/tests/login.rs" "codex_command" 33 false
      [];
    hc "cli/tests/login.rs" "workload_identity_command" 39 false
      [];
    hc "cli/tests/login.rs" "write_file_auth_config" 51 false
      [];
    hc "cli/tests/login.rs" "read_auth_json" 59 false
      [];

    (* cli/tests/marketplace_add.rs *)
    hc "cli/tests/marketplace_add.rs" "codex_command" 11 false
      [];
    hc "cli/tests/marketplace_add.rs" "write_marketplace_source" 17 false
      [];

    (* cli/tests/marketplace_remove.rs *)
    hc "cli/tests/marketplace_remove.rs" "codex_command" 12 false
      [];
    hc "cli/tests/marketplace_remove.rs" "configured_marketplace_update" 18 false
      [];
    hc "cli/tests/marketplace_remove.rs" "write_installed_marketplace" 27 false
      [];

    (* cli/tests/marketplace_upgrade.rs *)
    hc "cli/tests/marketplace_upgrade.rs" "codex_command" 10 false
      [];

    (* cli/tests/mcp_add_remove.rs *)
    hc "cli/tests/mcp_add_remove.rs" "codex_command" 17 false
      [];

    (* cli/tests/mcp_list.rs *)
    hc "cli/tests/mcp_list.rs" "codex_command" 32 false
      [];
    hc "cli/tests/mcp_list.rs" "configure_http_oauth_server" 38 true
      [(Insert, "servers", "literal:oauth", 2)];

    (* cli/tests/mcp_login.rs *)
    hc "cli/tests/mcp_login.rs" "new" 41 true
      [];
    hc "cli/tests/mcp_login.rs" "with_scopes" 45 true
      [(Map, "client_secret", "closure", 1)];
    hc "cli/tests/mcp_login.rs" "mount_oauth" 75 true
      [(Collect, "chain", "inferred", 0); (Map, "chain", "fn:String::as_str", 1)];
    hc "cli/tests/mcp_login.rs" "mount_resource_metadata" 112 true
      [];
    hc "cli/tests/mcp_login.rs" "start" 136 true
      [];
    hc "cli/tests/mcp_login.rs" "read_authorization_url" 173 true
      [];
    hc "cli/tests/mcp_login.rs" "callback" 201 false
      [(Collect, "chain", "inferred", 0)];
    hc "cli/tests/mcp_login.rs" "finish" 212 true
      [];
    hc "cli/tests/mcp_login.rs" "assert_no_browser_exchanges_pasted_callback_and_saves_credentials" 332 true
      [(Collect, "chain", "inferred", 0); (Map, "chain", "fn:String::as_str", 1); (Iter, "requests", "", 0); (Filter, "chain", "closure", 1); (Collect, "chain", "inferred", 0); (Collect, "chain", "inferred", 0); (Remove, "exchange", "literal:code_verifier", 1); (Construct, "", "BTreeMap::from", 5); (Insert, "expected_exchange", "literal:client_secret", 2); (Into_values, "credentials", "", 0); (Collect, "chain", "collect::<Vec<_>>", 0); (Construct, "", "vec!", 1)];

    (* cli/tests/plugin_cli.rs *)
    hc "cli/tests/plugin_cli.rs" "marketplace_list_row" 38 false
      [];
    hc "cli/tests/plugin_cli.rs" "codex_command" 46 false
      [];
    hc "cli/tests/plugin_cli.rs" "codex_command_in" 53 false
      [];
    hc "cli/tests/plugin_cli.rs" "configured_local_marketplace" 59 false
      [];
    hc "cli/tests/plugin_cli.rs" "write_plugins_enabled_config" 68 false
      [];
    hc "cli/tests/plugin_cli.rs" "write_marketplace_source_with_manifest" 78 false
      [];
    hc "cli/tests/plugin_cli.rs" "write_marketplace_source" 99 false
      [];
    hc "cli/tests/plugin_cli.rs" "write_marketplace_source_with_explicit_empty_products" 117 false
      [];
    hc "cli/tests/plugin_cli.rs" "setup_local_marketplace" 138 false
      [];
    hc "cli/tests/plugin_cli.rs" "setup_unconfigured_local_marketplace" 152 false
      [];
    hc "cli/tests/plugin_cli.rs" "setup_local_marketplace_with_explicit_empty_products" 160 false
      [];
    hc "cli/tests/plugin_cli.rs" "setup_configured_marketplace_without_manifest" 174 false
      [];
    hc "cli/tests/plugin_cli.rs" "setup_configured_marketplace_with_malformed_manifest" 187 false
      [];
    hc "cli/tests/plugin_cli.rs" "setup_local_marketplace_with_implicit_system_roots" 209 false
      [];
    hc "cli/tests/plugin_cli.rs" "setup_custom_marketplace_under_implicit_system_root" 244 false
      [];
    hc "cli/tests/plugin_cli.rs" "remove_installed_plugin_config" 264 false
      [(Construct, "", "Vec::new", 0); (Push, "rewritten", "dynamic:line", 1)];
    hc "cli/tests/plugin_cli.rs" "setup_configured_local_marketplace_with_missing_source" 288 false
      [];
    hc "cli/tests/plugin_cli.rs" "setup_configured_local_marketplace_with_invalid_name" 302 false
      [];
    hc "cli/tests/plugin_cli.rs" "assert_configured_marketplace_snapshot_failure" 317 false
      [];
    hc "cli/tests/plugin_cli.rs" "assert_marketplace_failure" 332 false
      [];
    hc "cli/tests/plugin_cli.rs" "assert_plugin_list_succeeds_when_stdout_closes_early" 654 true
      [(Map, "chain", "closure", 1); (Collect, "chain", "collect::<Vec<_>>", 0)];
    hc "cli/tests/plugin_cli.rs" "sample_remote_plugin_bundle" 1194 false
      [(Construct, "", "Vec::new", 0)];
    hc "cli/tests/plugin_cli.rs" "new" 1222 true
      [];
    hc "cli/tests/plugin_cli.rs" "write_local_curated_marketplace" 1262 false
      [];
    hc "cli/tests/plugin_cli.rs" "run" 1295 true
      [];
    hc "cli/tests/plugin_cli.rs" "success" 1309 true
      [];
    hc "cli/tests/plugin_cli.rs" "expected_remote_installation" 1320 false
      [];

    (* cli/tests/queue.rs *)
    hc "cli/tests/queue.rs" "socket_test_home" 31 false
      [];
    hc "cli/tests/queue.rs" "respond_to_queue_request" 40 true
      [];
    hc "cli/tests/queue.rs" "run_remote_queue_command" 225 true
      [];
    hc "cli/tests/queue.rs" "wait_for_socket" 273 true
      [];
    hc "cli/tests/queue.rs" "assert_queue_rejects_daemon_bypass" 991 true
      [];

    (* cli/tests/rollout_trace.rs *)
    hc "cli/tests/rollout_trace.rs" "reduce_with_recording_binary" 333 true
      [];

    (* cli/tests/sandbox_cloud_config.rs *)
    hc "cli/tests/sandbox_cloud_config.rs" "run_cloud_sandbox" 253 true
      [];
    hc "cli/tests/sandbox_cloud_config.rs" "run_cloud_sandbox_command" 271 true
      [(Construct, "", "vec!", 2); (Into_iter, "chain", "", 0); (Map, "chain", "closure", 1); (Collect, "chain", "inferred", 0)];

    (* cli/tests/sandbox_network_proxy.rs *)
    hc "cli/tests/sandbox_network_proxy.rs" "sandbox_unavailable" 18 false
      [];

    (* cli/tests/sandbox_tty.rs *)
    hc "cli/tests/sandbox_tty.rs" "run_probe" 93 true
      [(Construct, "", "Vec::new", 0); (Extend_from_slice, "output", "dynamic:bytes", 1)];

    (* cli/tests/shared_sandbox_launcher.rs *)
    hc "cli/tests/shared_sandbox_launcher.rs" "sandbox_available" 29 false
      [];
    hc "cli/tests/shared_sandbox_launcher.rs" "sandbox_available" 46 false
      [];
    hc "cli/tests/shared_sandbox_launcher.rs" "spawn_launcher" 95 false
      [];
    hc "cli/tests/shared_sandbox_launcher.rs" "start_launcher" 111 true
      [];
    hc "cli/tests/shared_sandbox_launcher.rs" "next_event" 120 true
      [];
    hc "cli/tests/shared_sandbox_launcher.rs" "stop_launcher" 160 true
      [];

    (* cli/tests/update.rs *)
    hc "cli/tests/update.rs" "codex_command" 6 false
      [];

    (* cli/tests/worktree.rs *)
    hc "cli/tests/worktree.rs" "git" 20 false
      [];
    hc "cli/tests/worktree.rs" "feed" 44 false
      [(Construct, "", "Vec::new", 0); (Push, "field0", "dynamic:byte", 1); (Extend_from_slice, "replies", "literal:[1;1R", 1); (Clear, "field0", "", 0); (Extend_from_slice, "replies", "literal:[?1;2c", 1); (Clear, "field0", "", 0); (Remove, "field0", "literal:0", 1)];
    hc "cli/tests/worktree.rs" "rejected_start" 77 true
      [(Take, "chain", "literal:200", 1); (Collect, "chain", "collect::<String>", 0); (Take, "chain", "literal:4000", 1); (Collect, "chain", "collect::<String>", 0)];
    hc "cli/tests/worktree.rs" "worktree_start_and_fork" 151 true
      [(Collect, "chain", "inferred", 0); (Insert, "env", "literal:CODEX_HOME", 2); (Insert, "env", "literal:CODEX_SQLITE_HOME", 2); (Insert, "env", "literal:NO_PROXY", 2); (Insert, "env", "literal:no_proxy", 2); (Insert, "env", "literal:TERM", 2); (Insert, "env", "literal:TERM_PROGRAM", 2); (Insert, "env", "literal:OTEL_METRIC_EXPORT_INTERVAL", 2); (Insert, "env", "literal:OTEL_EXPORTER_OTLP_METRICS_TEMPORALITY_PREFERENCE", 2); (Remove, "env", "dynamic:key", 1); (Construct, "", "vec!", 6); (Construct, "", "vec!", 1); (Construct, "", "Vec::new", 0); (Filter_map, "chain", "closure", 1); (Find, "chain", "closure", 1); (Push, "args", "literal:--search", 1); (Extend, "args", "array", 2); (Extend, "args", "array", 4); (Extend, "args", "array", 2); (Extend, "args", "array", 2); (Extend, "args", "array", 4); (Push, "args", "dynamic:prompt", 1); (Extend, "fork", "array", 2); (Insert, "isolated", "literal:CODEX_SQLITE_HOME", 2); (Extend, "untrusted_args", "array", 2); (Insert, "client_env", "literal:CODEX_SQLITE_HOME", 2); (Iter, "input", "", 0); (Any, "chain", "closure", 1); (Iter, "content", "", 0); (Any, "chain", "closure", 1); (Into_iter, "chain", "", 0); (Flatten, "chain", "", 0); (Flat_map, "chain", "closure", 1); (Into_iter, "chain", "", 0); (Flatten, "chain", "", 0); (Flat_map, "chain", "closure", 1); (Into_iter, "chain", "", 0); (Flatten, "chain", "", 0); (Filter, "chain", "closure", 1); (Flat_map, "chain", "closure", 1); (Into_iter, "chain", "", 0); (Flatten, "chain", "", 0); (Any, "chain", "closure", 1); (Into_iter, "chain", "", 0); (Flatten, "chain", "", 0); (Any, "chain", "closure", 1); (Map, "chain", "closure", 1); (Map, "chain", "closure", 1); (Take, "chain", "literal:4000", 1); (Collect, "chain", "collect::<String>", 0); (Into_iter, "chain", "", 0); (Filter, "chain", "closure", 1); (Map, "chain", "closure", 1); (Collect, "chain", "collect::<serde_json::Result<Vec<_>>>", 0); (Iter, "metrics", "", 0); (Flat_map, "chain", "closure", 1); (Into_iter, "chain", "", 0); (Flatten, "chain", "", 0); (Flat_map, "chain", "closure", 1); (Into_iter, "chain", "", 0); (Flatten, "chain", "", 0); (Flat_map, "chain", "closure", 1); (Into_iter, "chain", "", 0); (Flatten, "chain", "", 0); (Collect, "chain", "collect::<Vec<_>>", 0); (Iter, "exported", "", 0); (Find, "chain", "closure", 1); (Iter, "exported", "", 0); (Filter, "chain", "closure", 1); (Flat_map, "chain", "closure", 1); (Into_iter, "chain", "", 0); (Flatten, "chain", "", 0); (Next, "chain", "", 0); (Iter, "chain", "", 0); (Map, "chain", "closure", 1); (Collect, "chain", "collect::<anyhow::Result<HashMap<_,_>>>", 0); (Construct, "", "HashMap::from", 11); (Insert, "expected_tags", "literal:daemon_selection_reason", 2); (Extend, "expected_tags", "array", 3); (Iter, "exported", "", 0); (Filter, "chain", "closure", 1); (Flat_map, "chain", "closure", 1); (Into_iter, "chain", "", 0); (Flatten, "chain", "", 0); (Collect, "chain", "collect::<Vec<_>>", 0); (Iter, "chain", "", 0); (Map, "chain", "closure", 1); (Collect, "chain", "collect::<anyhow::Result<HashMap<_,_>>>", 0); (Insert, "expected", "literal:observation_reason", 2); (Insert, "expected", "literal:terminal_columns", 2); (Insert, "expected", "literal:terminal_rows", 2); (Take, "chain", "literal:4000", 1); (Collect, "chain", "collect::<String>", 0); (Take, "chain", "literal:4000", 1); (Collect, "chain", "collect::<String>", 0); (Take, "chain", "literal:4000", 1); (Collect, "chain", "collect::<String>", 0); (Iter, "chain", "", 0); (Filter_map, "chain", "closure", 1); (Flatten, "chain", "", 0); (Filter_map, "chain", "closure", 1); (Collect, "chain", "collect::<Vec<_>>", 0); (Iter, "chain", "", 0); (Find, "chain", "closure", 1); (Map, "search", "closure", 1); (Iter, "chain", "", 0); (Skip, "chain", "dynamic:request_count", 1); (Any, "chain", "closure", 1); (Iter, "requests", "", 0); (Skip, "chain", "dynamic:count", 1); (Map, "chain", "closure", 1); (Collect, "chain", "collect::<Vec<_>>", 0); (Filter_map, "chain", "closure", 1); (Find, "chain", "closure", 1); (Any, "chain", "closure", 1); (Push, "previous", "dynamic:retained", 1); (Push, "previous", "dynamic:checkout", 1); (Filter_map, "chain", "closure", 1); (Find, "chain", "closure", 1); (Any, "chain", "closure", 1)];
    hc "cli/tests/worktree.rs" "drop" 279 false
      [];

    (* exec/tests/event_processor_with_json_output.rs *)
    hc "exec/tests/event_processor_with_json_output.rs" "final_answer_events" 1596 false
      [(Construct, "", "vec!", 2)];
    hc "exec/tests/event_processor_with_json_output.rs" "check_streamed_final_message" 1831 false
      [(Construct, "", "vec!", 1)];

    (* exec/tests/suite/approval_policy.rs *)
    hc "exec/tests/suite/approval_policy.rs" "run_exec_with_config" 7 true
      [(Construct, "", "vec!", 3)];
    hc "exec/tests/suite/approval_policy.rs" "run_exec_with_auto_review_config" 34 true
      [];

    (* exec/tests/suite/completion_backfill_tests.rs *)
    hc "exec/tests/suite/completion_backfill_tests.rs" "body_contains" 17 false
      [];

    (* exec/tests/suite/daybreak.rs *)
    hc "exec/tests/suite/daybreak.rs" "started_thread" 9 false
      [(Filter_map, "chain", "closure", 1); (Find, "chain", "closure", 1); (Map, "chain", "fn:str::to_owned", 1)];
    hc "exec/tests/suite/daybreak.rs" "configured_daybreak_exec" 225 true
      [];

    (* exec/tests/suite/ephemeral.rs *)
    hc "exec/tests/suite/ephemeral.rs" "exec_sse_response" 10 false
      [(Construct, "", "vec!", 3)];
    hc "exec/tests/suite/ephemeral.rs" "session_rollout_count" 18 false
      [(Into_iter, "chain", "", 0); (Filter_map, "chain", "fn:Result::ok", 1); (Filter, "chain", "closure", 1); (Filter, "chain", "closure", 1); (Count, "chain", "", 0)];

    (* exec/tests/suite/resume.rs *)
    hc "exec/tests/suite/resume.rs" "find_session_file_containing_marker" 20 false
      [(Next, "lines", "", 0); (Map, "chain", "fn:ToString::to_string", 1)];
    hc "exec/tests/suite/resume.rs" "extract_conversation_id" 68 false
      [(Next, "lines", "", 0)];
    hc "exec/tests/suite/resume.rs" "last_user_image_count" 80 false
      [(Iter, "content_items", "", 0); (Filter, "chain", "closure", 1); (Count, "chain", "", 0)];
    hc "exec/tests/suite/resume.rs" "exec_sse_response" 113 false
      [(Construct, "", "vec!", 3)];
    hc "exec/tests/suite/resume.rs" "mount_exec_responses" 123 true
      [(Map, "chain", "fn:exec_sse_response", 1); (Collect, "chain", "inferred", 0)];

    (* exec/tests/suite/sandbox.rs *)
    hc "exec/tests/suite/sandbox.rs" "spawn_command_under_sandbox" 15 true
      [];
    hc "exec/tests/suite/sandbox.rs" "linux_sandbox_test_env" 101 true
      [(Construct, "", "HashMap::new", 0); (Construct, "", "HashMap::new", 0)];
    hc "exec/tests/suite/sandbox.rs" "can_apply_linux_sandbox_policy" 124 true
      [(Construct, "", "vec!", 1); (Map, "chain", "closure", 1)];
    hc "exec/tests/suite/sandbox.rs" "unix_sock_body" 419 false
      [];
    hc "exec/tests/suite/sandbox.rs" "run_code_under_sandbox" 505 true
      [(Construct, "", "vec!", 2); (Any, "chain", "closure", 1); (Push, "cmds", "literal:--nocapture", 1); (Push, "cmds", "dynamic:test_selector", 1); (Construct, "", "HashMap::from", 1)];

    (* exec/tests/suite/seatbelt.rs *)
    hc "exec/tests/suite/seatbelt.rs" "workspace_fixture" 122 false
      [];
    hc "exec/tests/suite/seatbelt.rs" "permission_profile" 133 false
      [(Push, "entries", "dynamic:FileSystemSandboxEntry::new", 1); (Extend, "entries", "dynamic:restricted_paths", 1); (Into_iter, "restricted_paths", "", 0); (Map, "chain", "closure", 1)];
    hc "exec/tests/suite/seatbelt.rs" "denied_glob_profile" 154 false
      [(Construct, "", "vec!", 1)];
    hc "exec/tests/suite/seatbelt.rs" "run_sandboxed_command" 164 true
      [(Construct, "", "HashMap::new", 0)];
    hc "exec/tests/suite/seatbelt.rs" "run_path_command" 184 true
      [(Construct, "", "vec!", 2)];
    hc "exec/tests/suite/seatbelt.rs" "assert_denied_read" 198 true
      [];
    hc "exec/tests/suite/seatbelt.rs" "assert_file_contents" 212 false
      [];
    hc "exec/tests/suite/seatbelt.rs" "run_shell_command" 216 true
      [(Construct, "", "vec!", 5)];
    hc "exec/tests/suite/seatbelt.rs" "run_after_policy_applied" 236 true
      [(Construct, "", "vec!", 7); (Extend, "command", "dynamic:extra_args", 1); (Construct, "", "HashMap::new", 0)];

    (* exec/tests/suite/server_error_exit.rs *)
    hc "exec/tests/suite/server_error_exit.rs" "command" 33 false
      [(Filter_map, "chain", "closure", 1); (Map, "v", "closure", 1)];
    hc "exec/tests/suite/server_error_exit.rs" "check_sigterm_cleanup" 102 true
      [(Construct, "", "vec!", 2)];

    (* exec/tests/suite/worktree.rs *)
    hc "exec/tests/suite/worktree.rs" "git" 24 false
      [];
    hc "exec/tests/suite/worktree.rs" "started_thread" 43 false
      [(Map, "chain", "fn:serde_json::from_str::<Value>", 1); (Collect, "chain", "collect::<Result<Vec<_>,_>>", 0); (Iter, "events", "", 0); (Find, "chain", "closure", 1); (Map, "chain", "fn:str::to_owned", 1)];

  ]

let live_helper_collection_case_count =
  List.length live_helper_collection_cases

let key file name line =
  file ^ "\t" ^ name ^ "\t" ^ string_of_int line

let row_keys =
  List.sort String.compare
    (List.map
       (fun c -> key c.hc_file c.hc_name c.hc_line)
       live_helper_collection_cases)

let all_entries =
  List.concat_map (fun c -> c.hc_entries)
    live_helper_collection_cases

let kind_count kind =
  List.length
    (List.filter (fun (k, _, _, _) -> k = kind)
       all_entries)

let kind_cases kind =
  List.length
    (List.filter
       (fun c ->
         List.exists (fun (k, _, _, _) -> k = kind)
           c.hc_entries)
       live_helper_collection_cases)

let receiver_count receiver =
  List.length
    (List.filter
       (fun (_, r, _, _) -> r = receiver)
       all_entries)

let detail_count detail =
  List.length
    (List.filter
       (fun (_, _, d, _) -> d = detail)
       all_entries)

let has_prefix prefix s =
  let n = String.length prefix in
  String.length s >= n && String.sub s 0 n = prefix

let prefix_count prefix =
  List.length
    (List.filter
       (fun (_, _, d, _) -> has_prefix prefix d)
       all_entries)

let kind_prefix_count kind prefix =
  List.length
    (List.filter
       (fun (k, _, d, _) ->
         k = kind && has_prefix prefix d)
       all_entries)

let kind_detail_count kind detail =
  List.length
    (List.filter
       (fun (k, _, d, _) -> k = kind && d = detail)
       all_entries)

let kind_receiver_count kind receiver =
  List.length
    (List.filter
       (fun (k, r, _, _) -> k = kind && r = receiver)
       all_entries)

let detail_sum detail =
  List.fold_left
    (fun acc (_, _, d, n) ->
      acc + if d = detail then n else 0)
    0 all_entries

let distinct strings =
  List.length (List.sort_uniq String.compare strings)

let cases_with_any kinds =
  List.length
    (List.filter
       (fun c ->
         List.exists
           (fun (k, _, _, _) -> List.mem k kinds)
           c.hc_entries)
       live_helper_collection_cases)

let cases_with_both kinds1 kinds2 =
  List.length
    (List.filter
       (fun c ->
         List.exists
           (fun (k, _, _, _) -> List.mem k kinds1)
           c.hc_entries
         && List.exists
              (fun (k, _, _, _) -> List.mem k kinds2)
              c.hc_entries)
       live_helper_collection_cases)

let domain_entries domain =
  List.fold_left
    (fun acc c ->
      acc
      + if domain_of_file c.hc_file = domain then
          List.length c.hc_entries
        else 0)
    0 live_helper_collection_cases

let domain_cases domain =
  List.length
    (List.filter
       (fun c ->
         domain_of_file c.hc_file = domain
         && c.hc_entries <> [])
       live_helper_collection_cases)

let domain_rows domain =
  List.length
    (List.filter
       (fun c -> domain_of_file c.hc_file = domain)
       live_helper_collection_cases)

let live_helper_collection_goldens_check () =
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
  let round33_keys =
    List.sort String.compare
      (List.map
         (fun c ->
           let open
             Codex_cli_live_test_helper_text_surface
           in
           key c.ht_file c.ht_name c.ht_line)
         Codex_cli_live_test_helper_text_surface
         .live_helper_text_cases)
  in
  [
    ( "141 helper rows, set equals round-20 Helper_fn \
       registry and round-33 rows",
      live_helper_collection_case_count = 141
      && row_keys = registry_keys
      && row_keys = round33_keys );
    ( "row order and async flags agree with round 33, \
       55 async",
      List.length
        (List.filter (fun c -> c.hc_async)
           live_helper_collection_cases)
      = 55
      && List.for_all2
           (fun c d ->
             let open
               Codex_cli_live_test_helper_text_surface
             in
             c.hc_file = d.ht_file && c.hc_name = d.ht_name
             && c.hc_line = d.ht_line
             && c.hc_async = d.ht_async)
           live_helper_collection_cases
           Codex_cli_live_test_helper_text_surface
           .live_helper_text_cases );
    ( "339 entries in 46 helpers, 95 without",
      List.length all_entries = 339
      && List.length
           (List.filter
              (fun c -> c.hc_entries <> [])
              live_helper_collection_cases)
         = 46
      && List.length
           (List.filter
              (fun c -> c.hc_entries = [])
              live_helper_collection_cases)
         = 95 );
    ( "async-led: 26 of 55 async, 20 of 86 sync carry \
       entries",
      List.length
        (List.filter
           (fun c -> c.hc_async && c.hc_entries <> [])
           live_helper_collection_cases)
      = 26
      && List.length
           (List.filter
              (fun c ->
                (not c.hc_async) && c.hc_entries <> [])
              live_helper_collection_cases)
         = 20 );
    ( "287 integration, 49 exec, 1 support, 2 doctor \
       entries",
      domain_entries Integration_helper = 287
      && domain_entries Exec_helper = 49
      && domain_entries Support_helper = 1
      && domain_entries Doctor_helper = 2 );
    ( "95/32/9/5 rows, 21/23/1/1 helpers with entries \
       by domain",
      domain_rows Integration_helper = 95
      && domain_rows Exec_helper = 32
      && domain_rows Support_helper = 9
      && domain_rows Doctor_helper = 5
      && domain_cases Integration_helper = 21
      && domain_cases Exec_helper = 23
      && domain_cases Support_helper = 1
      && domain_cases Doctor_helper = 1 );
    ( "39 files define helpers, 20 carry entries",
      distinct
        (List.map (fun c -> c.hc_file)
           live_helper_collection_cases)
      = 39
      && distinct
           (List.filter_map
              (fun c ->
                if c.hc_entries <> [] then Some c.hc_file
                else None)
              live_helper_collection_cases)
         = 20 );
    ( "max 120 entries in one helper, two scenario \
       helpers hold 217",
      List.fold_left
        (fun acc c -> max acc (List.length c.hc_entries))
        0 live_helper_collection_cases
      = 120
      && List.fold_left
           (fun acc c ->
             acc
             + if
                 c.hc_name = "worktree_start_and_fork"
                 || c.hc_name = "daemon_startup"
               then List.length c.hc_entries
               else 0)
           0 live_helper_collection_cases
         = 217 );
    ( "Construct 36 in 24: vec! 21, Vec::new 7, \
       HashMap::new 4",
      kind_count Construct = 36
      && kind_cases Construct = 24
      && detail_count "vec!" = 21
      && detail_count "Vec::new" = 7
      && detail_count "HashMap::new" = 4
      && detail_count "HashMap::from" = 2
      && detail_count "BTreeMap::from" = 1
      && detail_count "VecDeque::new" = 1 );
    ( "vec! carries 54 elements, largest 7, none \
       empty",
      detail_sum "vec!" = 54
      && List.fold_left
           (fun acc (_, _, d, n) ->
             if d = "vec!" then max acc n else acc)
           0 all_entries
         = 7
      && List.for_all
           (fun (_, _, d, n) -> d <> "vec!" || n >= 1)
           all_entries );
    ( "steps queue: Push_back 32, Push_front 1, Front \
       3, Pop_front 1, all on steps",
      kind_count Push_back = 32
      && kind_cases Push_back = 1
      && kind_count Push_front = 1
      && kind_count Front = 3
      && kind_count Pop_front = 1
      && kind_receiver_count Push_back "steps" = 32
      && kind_receiver_count Front "steps" = 3
      && kind_detail_count Push_back "tuple" = 32 );
    ( "Map 29 in 17, closure 17, fn: 12",
      kind_count Map = 29 && kind_cases Map = 17
      && kind_detail_count Map "closure" = 17
      && kind_prefix_count Map "fn:" = 12
      && detail_count "fn:str::to_owned" = 4 );
    ( "Collect 28 in 11, inferred 10, turbofish 18",
      kind_count Collect = 28
      && kind_cases Collect = 11
      && kind_detail_count Collect "inferred" = 10
      && kind_prefix_count Collect "collect::<" = 18
      && detail_count "collect::<Vec<_>>" = 7
      && detail_count "collect::<String>" = 6 );
    ( "Insert 28 in 4, every key literal, env-family \
       22",
      kind_count Insert = 28
      && kind_cases Insert = 4
      && kind_prefix_count Insert "literal:" = 28
      && kind_receiver_count Insert "env" = 20
      && kind_receiver_count Insert "isolated" = 1
      && kind_receiver_count Insert "client_env" = 1 );
    ( "Iter 22 in 8, Into_iter 19 in 5, Flatten 15 \
       in 2, Flat_map 12 in 2",
      kind_count Iter = 22 && kind_cases Iter = 8
      && kind_count Into_iter = 19
      && kind_cases Into_iter = 5
      && kind_count Flatten = 15
      && kind_cases Flatten = 2
      && kind_count Flat_map = 12
      && kind_cases Flat_map = 2 );
    ( "Extend 20 in 4, array 17 carrying 52 \
       elements, one if_expr",
      kind_count Extend = 20
      && kind_cases Extend = 4
      && kind_detail_count Extend "array" = 17
      && List.fold_left
           (fun acc (k, _, d, n) ->
             acc
             + if k = Extend && d = "array" then n else 0)
           0 all_entries
         = 52
      && kind_detail_count Extend "if_expr" = 1 );
    ( "Push 14 in 7, 5 literal; Any 13 in 5, Find 11 \
       in 5",
      kind_count Push = 14 && kind_cases Push = 7
      && kind_prefix_count Push "literal:" = 5
      && kind_count Any = 13 && kind_cases Any = 5
      && kind_count Find = 11 && kind_cases Find = 5 );
    ( "Filter 10 in 6, Filter_map 8 in 4 with \
       Result::ok once",
      kind_count Filter = 10
      && kind_cases Filter = 6
      && kind_count Filter_map = 8
      && kind_cases Filter_map = 4
      && detail_count "fn:Result::ok" = 1 );
    ( "Remove 9 in 4, env 7 with 2 dynamic:key",
      kind_count Remove = 9
      && kind_cases Remove = 4
      && kind_receiver_count Remove "env" = 7
      && kind_detail_count Remove "dynamic:key" = 2
      && kind_prefix_count Remove "literal:" = 7 );
    ( "Take 6 in 2, literal 4000 x5 and 200; Skip 2 \
       in 1",
      kind_count Take = 6 && kind_cases Take = 2
      && kind_detail_count Take "literal:4000" = 5
      && kind_detail_count Take "literal:200" = 1
      && kind_count Skip = 2 && kind_cases Skip = 1 );
    ( "Clear 4, Count 3, Next 3, Extend_from_slice \
       3",
      kind_count Clear = 4 && kind_count Count = 3
      && kind_count Next = 3
      && kind_count Extend_from_slice = 3
      && kind_receiver_count Next "lines" = 2 );
    ( "singletons: Once, Chain, Entry, Retain, \
       Find_map, All, Into_values",
      kind_count Once = 1 && kind_count Chain = 1
      && kind_count Entry = 1
      && kind_count Retain = 1
      && kind_count Find_map = 1
      && kind_count All = 1
      && kind_count Into_values = 1
      && kind_detail_count Entry "literal:PATH" = 1 );
    ( "details closure 73, empty 71, literal: 49, \
       tuple 33, array 17, dynamic: 18, fn: 13",
      detail_count "closure" = 73
      && detail_count "" = 71
      && prefix_count "literal:" = 49
      && detail_count "tuple" = 33
      && detail_count "array" = 17
      && prefix_count "dynamic:" = 18
      && prefix_count "fn:" = 13 );
    ( "receivers chain 162, empty 37, steps 37, env \
       29, args 21",
      receiver_count "chain" = 162
      && receiver_count "" = 37
      && receiver_count "steps" = 37
      && receiver_count "env" = 29
      && receiver_count "args" = 21
      && receiver_count "field0" = 4 );
    ( "21 transform, 11 mutate, 10 source+terminal, \
       4 construct+collect",
      cases_with_any
        [ Map; Filter; Filter_map; Flat_map; Flatten;
          Chain; Skip; Take ]
      = 21
      && cases_with_any
           [ Push; Push_back; Push_front; Insert;
             Extend; Extend_from_slice; Remove; Clear;
             Retain; Entry; Pop_front ]
         = 11
      && cases_with_both [ Iter; Into_iter ]
           [ Collect; Any; All; Find; Count ]
         = 10
      && cases_with_both [ Construct ] [ Collect ]
         = 4 );
  ]
