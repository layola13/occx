(* Cli completeness deepening round 28: live-test
   helper-body JSON structured-data surface
   (2026-12-25; upstream 52baeae).

   Remaining untranscribed cli surface was 0; round
   9 transcribed the JSON surface of the 424 live
   case bodies (1,047 entries) and rounds
   20/22/24/26/27 the helper definitions, imports,
   attributes and helper-body async/time and
   filesystem-fixture surfaces, but no round
   extracted how the 141 helper fns themselves
   build, parse and navigate JSON -- the queue /
   worktree RPC relays, the metric-point walker and
   the daemon lifecycle readers where most payload
   navigation actually lives.  This module
   transcribes that surface 1:1 per helper, in body
   order, over all 67 live-test .rs files
   (string/comment/raw-string aware, nested fn
   bodies excluded from their parent; the fn census
   reconciles exactly 565 = 424 cases + 141
   helpers with no unclassified fn, the (file,
   name, line) row set equals the round-20
   Helper_fn set and the round-27 row set exactly
   with async agreement, and the same extractor
   over case bodies reproduces round 9 entry for
   entry -- all 424 cases, 1,047 entries, zero
   sequence diffs): 275 entries in 38 helpers, the
   other 103 building and reading no JSON in-body.
   Async-led, unlike the filesystem surface: 23 of
   55 async helpers carry entries against 15 of 86
   sync.  Domains: integration 223 entries in 27
   helpers, exec 47/8, support 4/2, doctor 1/1
   (the doctor_report Parse_slice); 39 files define
   helpers, 19 carry entries; max 89 in
   worktree_start_and_fork, then
   respond_to_queue_request 31 and
   assert_metric_point 21 -- the three payload
   walkers hold 141 of the 275.  The bool is the
   serde_json:: qualification where the spelling
   carries one (55 qualified, all parse / serialize
   / json! / Value-variant spellings); detail is
   the target type, constructed shape, literal key
   or accessor as written, never a payload value.

   - Parsing, always serde_json::-qualified, no
     bare from_str/from_slice in helper bodies:
     Parse_slice 14 in 9 helpers (integration 11,
     support 2, doctor 1, exec 0 -- captured-stdout
     bytes), Parse_str 12 in 9 (7/5 integration /
     exec, the JSONL session readers), Parse_value
     1 (registered_parent_lifetime_executor_public_
     key) and Parse_reader 1
     (reduce_with_recording_binary) -- a kind round
     9 never needed, no case body reads JSON from a
     reader.  Detail is the turbofish target where
     spelled (Value 3 + serde_json::Value 1) else
     "inferred" (24 of 28).  To_value never occurs
     in helpers (2 in cases).
   - Json_macro 39 in 16 helpers, 14 spelled
     serde_json::json! and 25 bare json! (no
     use-import of json inside helper bodies, so
     the raw serde_json::json census is exactly
     the 14 qualified macros).  Detail is the
     constructed shape: object:<first key> 36 (22
     distinct first keys; config_toml 7, id 5,
     name 3, timestamp / chatgpt_user_id 2 each),
     object:empty-or-dynamic 1, object:dynamic:flag
     1 (the daemon_startup {(flag): false} feature-
     override probe -- a dynamic-key form no case
     body uses) and string 1; array / bool / number
     / null / bare-dynamic shapes never occur in
     helpers.  Constructed values are not copied,
     only shape and first key.
   - Serialize 11 in 6 helpers, always qualified:
     to_string 6, to_vec 5; no to_string_pretty /
     to_vec_pretty / to_writer in helpers (the
     pretty forms are doctor-case only).
   - Navigation: Index_key 109 in 15 helpers
     (integration 104, exec 4, support 1 -- the
     RPC/metric tree walk is an integration-helper
     surface), detail the literal key verbatim (42
     distinct, longest 23, none empty or non-ASCII;
     id 7, name / method 6 each, dataPoints / asInt
     / params 5 each).  The 5 single-string array
     literals [".."] in helper bodies (&[..] 1,
     json value arrays after ':' 4, all in
     mcp_login) are excluded by receiver context,
     reconciling the raw 114 [".."] census, the
     same rule that reproduces round 9's 449 / 51
     split.  Index_position 11 in 4 ("0" 7, "1" 4;
     9 of the 11 in exec helpers, the session-line
     walkers), Get_key 15 in 6 (exec 12 of 15;
     every key literal, type 5, payload 3, content
     2, no <dynamic> and no numeric get),
     Contains_key 0 and Get_mut 0 in helpers.
     Index/get receivers are syntactic, not typed:
     a minority navigate TOML tables or maps with
     the same spelling, counted as spelled.
   - Accessor 55 in 13 helpers, all method form,
     no Value:: path form: as_str 27, as_array 24
     -- the pair is 51 of 55, the string/array
     payload walk -- as_i64 2, as_u64 1, is_null 1;
     as_object / as_object_mut / as_bool / as_f64 /
     as_number / is_object / is_array / is_string /
     is_boolean / is_number and .pointer never
     occur.  Value_variant 7 in 3 helpers: Bool 5
     (2 serde_json::-qualified, the daemon_startup
     feature-override pair) and String 2; Null /
     Number / Array / Object variants never occur.
     6 helpers both Parse_slice and Index_key, 5
     both Json_macro and Serialize, 7 both
     Index_key and Accessor, 3 index by key with no
     parse or json! in the body (caller-parsed
     payloads).  Outside the taxonomy, counted
     here: serde_json::Value type mentions 7 in 4
     helpers (2 of them the qualified Bool
     variants), serde_json::Result 1, zero
     serde_json::Map and zero use serde_json inside
     bodies (helper signatures carry Value 11 +
     serde_json::Value 3, outside the body surface
     like every prior round), set_body_json 17
     mock-server mounts whose argument json! is
     counted above, .insert( 28 in 4 (env / tag
     maps, one expected-exchange map), dynamic
     index [ident] 1 real (metric[kind], the other
     3 raw hits are &[u8] types), .to_string() 76
     in 24 (Display, not serde).

   Recheck of round 9 against this extractor
   (registered, round 9 not rewritten): its 1,047
   entries reproduce exactly, entry for entry in
   all 424 cases, except 3 .get_mut( forms outside
   its taxonomy -- feedback_with_logs_does_not_
   execute_path_helpers (<dynamic>) and the two
   mcp_list render cases ("docs") -- spelled but
   never registered; Get_mut is a kind here so the
   helper zero is pinned, not assumed.  No
   production deviation found this round.  Goldens
   cross-check the row set against the round-20
   Helper_fn registry and the round-27 rows (exact
   set equality on file/name/line, async
   agreement), pin every aggregate and per-domain
   split, the qualification split, cross-kind
   overlaps and detail shapes.  Nothing here
   parses JSON; live replay of the 424 stays with
   the differential loop.

   Reuse: ococ has no codex live-test surface;
   nothing carried verbatim per lion criterion,
   no link to ocaml_opencode_lib.  New-write
   share: 100% (helper JSON-surface data is
   upstream semantics copied 1:1; payload values
   deliberately not copied). *)

type helper_json_kind =
  | Parse_str
  | Parse_slice
  | Parse_value
  | Parse_reader
  | To_value
  | Json_macro
  | Serialize
  | Index_key
  | Index_position
  | Get_key
  | Get_mut
  | Contains_key
  | Accessor
  | Value_variant

type helper_json_domain =
  | Doctor_helper
  | Integration_helper
  | Exec_helper
  | Support_helper

type live_helper_json_case = {
  hj_file : string;
  hj_name : string;
  hj_line : int;
  hj_async : bool;
  hj_entries : (helper_json_kind * bool * string) list;
      (* kind, serde_json::-qualified, detail
         (target type / shape / key / accessor),
         in body order *)
}

let hj file name line async_ entries =
  {
    hj_file = file;
    hj_name = name;
    hj_line = line;
    hj_async = async_;
    hj_entries = entries;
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

let live_helper_json_cases =
  [

    (* cli/tests/app_server.rs *)
    hj "cli/tests/app_server.rs" "codex_command" 14 false [];

    (* cli/tests/app_server_daemon/package.rs *)
    hj "cli/tests/app_server_daemon/package.rs" "packaged_daemon_launch" 21 false
      [(Serialize, true, "to_vec"); (Json_macro, true, "object:version"); (Parse_slice, true, "inferred");
       (Index_key, false, "managedCodexPath"); (Parse_slice, true, "inferred"); (Index_key, false, "status");
       (Index_key, false, "managedCodexPath"); (Index_key, false, "status"); (Index_key, false, "status");
       (Index_key, false, "autoUpdateEnabled")];

    (* cli/tests/app_server_daemon/support.rs *)
    hj "cli/tests/app_server_daemon/support.rs" "new" 24 false [];
    hj "cli/tests/app_server_daemon/support.rs" "command" 75 false [];
    hj "cli/tests/app_server_daemon/support.rs" "lifecycle" 81 false
      [(Parse_slice, true, "inferred")];
    hj "cli/tests/app_server_daemon/support.rs" "pid" 94 false
      [(Parse_slice, true, "Value"); (Index_key, false, "pid"); (Accessor, false, "as_u64")];
    hj "cli/tests/app_server_daemon/support.rs" "drop" 104 false [];
    hj "cli/tests/app_server_daemon/support.rs" "signal" 116 false [];
    hj "cli/tests/app_server_daemon/support.rs" "wait_for_exit" 126 false [];

    (* cli/tests/app_server_daemon_windows.rs *)
    hj "cli/tests/app_server_daemon_windows.rs" "drop" 56 false [];

    (* cli/tests/cloud_config.rs *)
    hj "cli/tests/cloud_config.rs" "for_backend" 59 true
      [(Accessor, false, "as_str")];
    hj "cli/tests/cloud_config.rs" "new" 105 true
      [(Json_macro, false, "object:config_toml")];
    hj "cli/tests/cloud_config.rs" "command" 142 false [];
    hj "cli/tests/cloud_config.rs" "output" 160 true [];
    hj "cli/tests/cloud_config.rs" "assert_user_config_unchanged" 173 false [];
    hj "cli/tests/cloud_config.rs" "mock_startup_bundle" 475 true
      [(Json_macro, false, "object:enterprise_managed"); (Json_macro, false, "object:config_toml")];
    hj "cli/tests/cloud_config.rs" "successful_json" 535 true
      [(Parse_slice, true, "inferred")];
    hj "cli/tests/cloud_config.rs" "check_registration" 764 true [];

    (* cli/tests/common/remote_exec.rs *)
    hj "cli/tests/common/remote_exec.rs" "start" 38 true [];
    hj "cli/tests/common/remote_exec.rs" "caller_command" 109 false [];

    (* cli/tests/daemon_startup.rs *)
    hj "cli/tests/daemon_startup.rs" "check_terminal_resume_procfs" 16 false [];
    hj "cli/tests/daemon_startup.rs" "daemon_startup" 241 true
      [(Serialize, true, "to_string"); (Accessor, false, "as_str"); (Json_macro, true, "object:timestamp");
       (Json_macro, true, "object:timestamp"); (Parse_slice, true, "inferred"); (Index_key, false, "featureOverrides");
       (Index_key, false, "api_key_model_discovery"); (Index_key, false, "featureOverrides"); (Index_key, false, "auth_elicitation");
       (Accessor, false, "is_null"); (Parse_slice, true, "inferred"); (Index_key, false, "featureOverrides");
       (Json_macro, true, "object:dynamic:flag"); (Accessor, false, "as_str"); (Value_variant, true, "Bool");
       (Value_variant, true, "Bool"); (Index_key, false, "tools"); (Accessor, false, "as_array");
       (Index_key, false, "type"); (Index_key, false, "external_web_access")];

    (* cli/tests/debug_clear_memories.rs *)
    hj "cli/tests/debug_clear_memories.rs" "codex_command" 9 false [];

    (* cli/tests/debug_models.rs *)
    hj "cli/tests/debug_models.rs" "codex_command" 6 false [];

    (* cli/tests/doctor_enterprise_network.rs *)
    hj "cli/tests/doctor_enterprise_network.rs" "local_provider" 24 true [];
    hj "cli/tests/doctor_enterprise_network.rs" "local_command" 46 false [];
    hj "cli/tests/doctor_enterprise_network.rs" "doctor_report" 454 false
      [(Parse_slice, true, "inferred")];

    (* cli/tests/doctor_path_safety.rs *)
    hj "cli/tests/doctor_path_safety.rs" "new" 36 false [];
    hj "cli/tests/doctor_path_safety.rs" "command" 118 false [];

    (* cli/tests/exec_server.rs *)
    hj "cli/tests/exec_server.rs" "codex_command" 64 false [];
    hj "cli/tests/exec_server.rs" "assert_pat_registry_reload" 219 true
      [(Json_macro, true, "object:config_toml"); (Serialize, true, "to_vec"); (Json_macro, true, "object:personal_access_token");
       (Json_macro, true, "object:chatgpt_user_id"); (Json_macro, true, "object:chatgpt_user_id"); (Json_macro, true, "object:detail")];
    hj "cli/tests/exec_server.rs" "accept_parent_lifetime_websocket" 1041 true [];
    hj "cli/tests/exec_server.rs" "registered_parent_lifetime_executor_public_key" 1054 true
      [(Parse_slice, true, "inferred"); (Parse_value, true, "inferred"); (Index_key, false, "executor_public_key")];
    hj "cli/tests/exec_server.rs" "proxy_parent_lifetime_relay" 1069 true [];
    hj "cli/tests/exec_server.rs" "send_json_line" 1241 true
      [(Serialize, true, "to_vec")];
    hj "cli/tests/exec_server.rs" "wait_for_response" 1300 true
      [(Parse_str, true, "inferred"); (Index_key, false, "id"); (Accessor, false, "as_i64");
       (Get_key, false, "error")];
    hj "cli/tests/exec_server.rs" "assert_metric_point" 1320 false
      [(Index_key, false, "resourceMetrics"); (Accessor, false, "as_array"); (Index_key, false, "scopeMetrics");
       (Accessor, false, "as_array"); (Index_key, false, "metrics"); (Accessor, false, "as_array");
       (Index_key, false, "name"); (Accessor, false, "as_str"); (Index_key, false, "dataPoints");
       (Accessor, false, "as_array"); (Index_key, false, "attributes"); (Accessor, false, "as_array");
       (Index_key, false, "key"); (Accessor, false, "as_str"); (Index_key, false, "value");
       (Index_key, false, "stringValue"); (Accessor, false, "as_str"); (Index_key, false, "asInt");
       (Accessor, false, "as_i64"); (Index_key, false, "asInt"); (Accessor, false, "as_str")];

    (* cli/tests/features.rs *)
    hj "cli/tests/features.rs" "codex_command" 22 false [];

    (* cli/tests/login.rs *)
    hj "cli/tests/login.rs" "codex_command" 33 false [];
    hj "cli/tests/login.rs" "workload_identity_command" 39 false [];
    hj "cli/tests/login.rs" "write_file_auth_config" 51 false [];
    hj "cli/tests/login.rs" "read_auth_json" 59 false
      [(Parse_str, true, "inferred")];

    (* cli/tests/marketplace_add.rs *)
    hj "cli/tests/marketplace_add.rs" "codex_command" 11 false [];
    hj "cli/tests/marketplace_add.rs" "write_marketplace_source" 17 false [];

    (* cli/tests/marketplace_remove.rs *)
    hj "cli/tests/marketplace_remove.rs" "codex_command" 12 false [];
    hj "cli/tests/marketplace_remove.rs" "configured_marketplace_update" 18 false [];
    hj "cli/tests/marketplace_remove.rs" "write_installed_marketplace" 27 false [];

    (* cli/tests/marketplace_upgrade.rs *)
    hj "cli/tests/marketplace_upgrade.rs" "codex_command" 10 false [];

    (* cli/tests/mcp_add_remove.rs *)
    hj "cli/tests/mcp_add_remove.rs" "codex_command" 17 false [];

    (* cli/tests/mcp_list.rs *)
    hj "cli/tests/mcp_list.rs" "codex_command" 32 false [];
    hj "cli/tests/mcp_list.rs" "configure_http_oauth_server" 38 true [];

    (* cli/tests/mcp_login.rs *)
    hj "cli/tests/mcp_login.rs" "new" 41 true [];
    hj "cli/tests/mcp_login.rs" "with_scopes" 45 true [];
    hj "cli/tests/mcp_login.rs" "mount_oauth" 75 true
      [(Json_macro, false, "object:issuer"); (Get_key, false, "client_secret"); (Json_macro, false, "object:access_token")];
    hj "cli/tests/mcp_login.rs" "mount_resource_metadata" 112 true
      [(Json_macro, false, "object:resource")];
    hj "cli/tests/mcp_login.rs" "start" 136 true [];
    hj "cli/tests/mcp_login.rs" "read_authorization_url" 173 true [];
    hj "cli/tests/mcp_login.rs" "callback" 201 false
      [(Index_key, false, "redirect_uri"); (Index_key, false, "state")];
    hj "cli/tests/mcp_login.rs" "finish" 212 true [];
    hj "cli/tests/mcp_login.rs" "assert_no_browser_exchanges_pasted_callback_and_saves_credentials" 332 true
      [(Get_key, false, "scope"); (Index_position, false, "0"); (Index_key, false, "code_challenge_method");
       (Index_key, false, "code_challenge"); (Index_key, false, "redirect_uri"); (Parse_slice, true, "inferred");
       (Json_macro, false, "object:server_name")];

    (* cli/tests/plugin_cli.rs *)
    hj "cli/tests/plugin_cli.rs" "marketplace_list_row" 38 false [];
    hj "cli/tests/plugin_cli.rs" "codex_command" 46 false [];
    hj "cli/tests/plugin_cli.rs" "codex_command_in" 53 false [];
    hj "cli/tests/plugin_cli.rs" "configured_local_marketplace" 59 false [];
    hj "cli/tests/plugin_cli.rs" "write_plugins_enabled_config" 68 false [];
    hj "cli/tests/plugin_cli.rs" "write_marketplace_source_with_manifest" 78 false [];
    hj "cli/tests/plugin_cli.rs" "write_marketplace_source" 99 false [];
    hj "cli/tests/plugin_cli.rs" "write_marketplace_source_with_explicit_empty_products" 117 false [];
    hj "cli/tests/plugin_cli.rs" "setup_local_marketplace" 138 false [];
    hj "cli/tests/plugin_cli.rs" "setup_unconfigured_local_marketplace" 152 false [];
    hj "cli/tests/plugin_cli.rs" "setup_local_marketplace_with_explicit_empty_products" 160 false [];
    hj "cli/tests/plugin_cli.rs" "setup_configured_marketplace_without_manifest" 174 false [];
    hj "cli/tests/plugin_cli.rs" "setup_configured_marketplace_with_malformed_manifest" 187 false [];
    hj "cli/tests/plugin_cli.rs" "setup_local_marketplace_with_implicit_system_roots" 209 false [];
    hj "cli/tests/plugin_cli.rs" "setup_custom_marketplace_under_implicit_system_root" 244 false [];
    hj "cli/tests/plugin_cli.rs" "remove_installed_plugin_config" 264 false [];
    hj "cli/tests/plugin_cli.rs" "setup_configured_local_marketplace_with_missing_source" 288 false [];
    hj "cli/tests/plugin_cli.rs" "setup_configured_local_marketplace_with_invalid_name" 302 false [];
    hj "cli/tests/plugin_cli.rs" "assert_configured_marketplace_snapshot_failure" 317 false [];
    hj "cli/tests/plugin_cli.rs" "assert_marketplace_failure" 332 false [];
    hj "cli/tests/plugin_cli.rs" "assert_plugin_list_succeeds_when_stdout_closes_early" 654 true
      [(Json_macro, false, "object:name"); (Json_macro, false, "object:name")];
    hj "cli/tests/plugin_cli.rs" "sample_remote_plugin_bundle" 1194 false [];
    hj "cli/tests/plugin_cli.rs" "new" 1222 true
      [(Json_macro, false, "object:id"); (Json_macro, false, "object:plugins")];
    hj "cli/tests/plugin_cli.rs" "write_local_curated_marketplace" 1262 false
      [(Json_macro, false, "object:name"); (Index_key, false, "name"); (Json_macro, false, "string");
       (Json_macro, false, "object:pluginId")];
    hj "cli/tests/plugin_cli.rs" "run" 1295 true [];
    hj "cli/tests/plugin_cli.rs" "success" 1309 true [];
    hj "cli/tests/plugin_cli.rs" "expected_remote_installation" 1320 false
      [(Json_macro, false, "object:installed")];

    (* cli/tests/queue.rs *)
    hj "cli/tests/queue.rs" "socket_test_home" 31 false [];
    hj "cli/tests/queue.rs" "respond_to_queue_request" 40 true
      [(Parse_str, true, "inferred"); (Index_key, false, "method"); (Index_key, false, "params");
       (Index_key, false, "capabilities"); (Index_key, false, "experimentalApi"); (Json_macro, false, "object:id");
       (Index_key, false, "id"); (Parse_str, true, "inferred"); (Index_key, false, "method");
       (Parse_str, true, "inferred"); (Index_key, false, "method"); (Index_key, false, "params");
       (Index_key, false, "threadId"); (Json_macro, false, "object:id"); (Index_key, false, "id");
       (Index_key, false, "params"); (Index_key, false, "input"); (Index_key, false, "params");
       (Index_key, false, "clientUserMessageId"); (Json_macro, false, "object:id"); (Index_key, false, "id");
       (Json_macro, false, "object:id"); (Index_key, false, "id"); (Json_macro, false, "object:result");
       (Json_macro, false, "object:error"); (Parse_str, true, "inferred"); (Index_key, false, "method");
       (Index_key, false, "params"); (Index_key, false, "threadId"); (Index_key, false, "id");
       (Index_key, false, "id")];
    hj "cli/tests/queue.rs" "run_remote_queue_command" 225 true
      [(Accessor, false, "as_str"); (Accessor, false, "as_str")];
    hj "cli/tests/queue.rs" "wait_for_socket" 273 true [];
    hj "cli/tests/queue.rs" "assert_queue_rejects_daemon_bypass" 991 true [];

    (* cli/tests/rollout_trace.rs *)
    hj "cli/tests/rollout_trace.rs" "reduce_with_recording_binary" 333 true
      [(Parse_reader, true, "inferred")];

    (* cli/tests/sandbox_cloud_config.rs *)
    hj "cli/tests/sandbox_cloud_config.rs" "run_cloud_sandbox" 253 true [];
    hj "cli/tests/sandbox_cloud_config.rs" "run_cloud_sandbox_command" 271 true
      [(Value_variant, false, "String"); (Value_variant, false, "String"); (Accessor, false, "as_str");
       (Accessor, false, "as_str")];

    (* cli/tests/sandbox_network_proxy.rs *)
    hj "cli/tests/sandbox_network_proxy.rs" "sandbox_unavailable" 18 false [];

    (* cli/tests/sandbox_tty.rs *)
    hj "cli/tests/sandbox_tty.rs" "run_probe" 93 true [];

    (* cli/tests/shared_sandbox_launcher.rs *)
    hj "cli/tests/shared_sandbox_launcher.rs" "sandbox_available" 29 false [];
    hj "cli/tests/shared_sandbox_launcher.rs" "sandbox_available" 46 false [];
    hj "cli/tests/shared_sandbox_launcher.rs" "spawn_launcher" 95 false [];
    hj "cli/tests/shared_sandbox_launcher.rs" "start_launcher" 111 true
      [(Index_key, false, "method")];
    hj "cli/tests/shared_sandbox_launcher.rs" "next_event" 120 true
      [(Parse_str, true, "inferred"); (Index_key, false, "method")];
    hj "cli/tests/shared_sandbox_launcher.rs" "stop_launcher" 160 true [];

    (* cli/tests/update.rs *)
    hj "cli/tests/update.rs" "codex_command" 6 false [];

    (* cli/tests/worktree.rs *)
    hj "cli/tests/worktree.rs" "git" 20 false [];
    hj "cli/tests/worktree.rs" "feed" 44 false [];
    hj "cli/tests/worktree.rs" "rejected_start" 77 true [];
    hj "cli/tests/worktree.rs" "worktree_start_and_fork" 151 true
      [(Serialize, true, "to_string"); (Serialize, true, "to_string"); (Json_macro, true, "object:empty-or-dynamic");
       (Json_macro, true, "object:config_toml"); (Parse_slice, true, "inferred"); (Serialize, true, "to_string");
       (Parse_slice, true, "inferred"); (Index_key, false, "input"); (Accessor, false, "as_array");
       (Index_key, false, "role"); (Index_key, false, "content"); (Accessor, false, "as_array");
       (Index_key, false, "text"); (Index_key, false, "ownerThreadId"); (Accessor, false, "as_str");
       (Parse_slice, true, "inferred"); (Index_key, false, "resourceMetrics"); (Accessor, false, "as_array");
       (Index_key, false, "scopeMetrics"); (Accessor, false, "as_array"); (Index_key, false, "metrics");
       (Accessor, false, "as_array"); (Index_key, false, "name"); (Index_key, false, "sum");
       (Index_key, false, "dataPoints"); (Accessor, false, "as_array"); (Index_key, false, "attributes");
       (Accessor, false, "as_array"); (Index_key, false, "key"); (Index_key, false, "value");
       (Index_key, false, "stringValue"); (Parse_slice, true, "Value"); (Index_key, false, "resourceMetrics");
       (Accessor, false, "as_array"); (Index_key, false, "scopeMetrics"); (Accessor, false, "as_array");
       (Index_key, false, "metrics"); (Accessor, false, "as_array"); (Index_key, false, "name");
       (Index_key, false, "sum"); (Index_key, false, "dataPoints"); (Index_position, false, "0");
       (Index_key, false, "asInt"); (Index_key, false, "name"); (Index_key, false, "sum");
       (Index_key, false, "dataPoints"); (Accessor, false, "as_array"); (Index_key, false, "asInt");
       (Index_key, false, "attributes"); (Accessor, false, "as_array"); (Index_key, false, "key");
       (Accessor, false, "as_str"); (Index_key, false, "value"); (Index_key, false, "stringValue");
       (Accessor, false, "as_str"); (Index_key, false, "name"); (Index_key, false, "sum");
       (Index_key, false, "dataPoints"); (Accessor, false, "as_array"); (Index_key, false, "asInt");
       (Index_key, false, "attributes"); (Accessor, false, "as_array"); (Index_key, false, "key");
       (Accessor, false, "as_str"); (Index_key, false, "value"); (Index_key, false, "stringValue");
       (Accessor, false, "as_str"); (Index_key, false, "observation_reason"); (Index_key, false, "ownerThreadId");
       (Accessor, false, "as_str"); (Index_key, false, "input"); (Accessor, false, "as_array");
       (Index_key, false, "content"); (Accessor, false, "as_array"); (Index_key, false, "text");
       (Accessor, false, "as_str"); (Index_key, false, "model"); (Index_key, false, "tools");
       (Accessor, false, "as_array"); (Index_key, false, "type"); (Value_variant, false, "Bool");
       (Value_variant, false, "Bool"); (Value_variant, false, "Bool"); (Index_key, false, "external_web_access");
       (Index_key, false, "indexed_web_access"); (Json_macro, true, "object:config_toml"); (Serialize, true, "to_string");
       (Json_macro, true, "object:config_toml"); (Serialize, true, "to_string")];
    hj "cli/tests/worktree.rs" "drop" 279 false [];

    (* exec/tests/event_processor_with_json_output.rs *)
    hj "exec/tests/event_processor_with_json_output.rs" "final_answer_events" 1596 false [];
    hj "exec/tests/event_processor_with_json_output.rs" "check_streamed_final_message" 1831 false [];

    (* exec/tests/suite/approval_policy.rs *)
    hj "exec/tests/suite/approval_policy.rs" "run_exec_with_config" 7 true [];
    hj "exec/tests/suite/approval_policy.rs" "run_exec_with_auto_review_config" 34 true [];

    (* exec/tests/suite/completion_backfill_tests.rs *)
    hj "exec/tests/suite/completion_backfill_tests.rs" "body_contains" 17 false [];

    (* exec/tests/suite/daybreak.rs *)
    hj "exec/tests/suite/daybreak.rs" "started_thread" 9 false
      [(Parse_str, true, "serde_json::Value"); (Index_key, false, "type"); (Index_key, false, "thread_id");
       (Accessor, false, "as_str")];
    hj "exec/tests/suite/daybreak.rs" "configured_daybreak_exec" 225 true
      [(Serialize, true, "to_vec"); (Json_macro, false, "object:auth_mode"); (Serialize, true, "to_vec");
       (Json_macro, false, "object:models"); (Json_macro, false, "object:config_toml"); (Json_macro, false, "object:accounts")];

    (* exec/tests/suite/ephemeral.rs *)
    hj "exec/tests/suite/ephemeral.rs" "exec_sse_response" 10 false [];
    hj "exec/tests/suite/ephemeral.rs" "session_rollout_count" 18 false [];

    (* exec/tests/suite/resume.rs *)
    hj "exec/tests/suite/resume.rs" "find_session_file_containing_marker" 20 false
      [(Parse_str, true, "inferred"); (Get_key, false, "type"); (Accessor, false, "as_str");
       (Get_key, false, "payload"); (Get_key, false, "type"); (Accessor, false, "as_str");
       (Get_key, false, "content")];
    hj "exec/tests/suite/resume.rs" "extract_conversation_id" 68 false
      [(Parse_str, true, "inferred"); (Get_key, false, "payload"); (Get_key, false, "id");
       (Accessor, false, "as_str")];
    hj "exec/tests/suite/resume.rs" "last_user_image_count" 80 false
      [(Parse_str, true, "inferred"); (Get_key, false, "type"); (Accessor, false, "as_str");
       (Get_key, false, "payload"); (Get_key, false, "type"); (Accessor, false, "as_str");
       (Get_key, false, "role"); (Accessor, false, "as_str"); (Get_key, false, "content");
       (Accessor, false, "as_array"); (Get_key, false, "type"); (Accessor, false, "as_str")];
    hj "exec/tests/suite/resume.rs" "exec_sse_response" 113 false [];
    hj "exec/tests/suite/resume.rs" "mount_exec_responses" 123 true [];

    (* exec/tests/suite/sandbox.rs *)
    hj "exec/tests/suite/sandbox.rs" "spawn_command_under_sandbox" 15 true [];
    hj "exec/tests/suite/sandbox.rs" "linux_sandbox_test_env" 101 true [];
    hj "exec/tests/suite/sandbox.rs" "can_apply_linux_sandbox_policy" 124 true [];
    hj "exec/tests/suite/sandbox.rs" "unix_sock_body" 419 false
      [(Index_position, false, "0"); (Index_position, false, "1"); (Index_position, false, "0");
       (Index_position, false, "1"); (Index_position, false, "0"); (Index_position, false, "1");
       (Index_position, false, "0"); (Index_position, false, "1")];
    hj "exec/tests/suite/sandbox.rs" "run_code_under_sandbox" 505 true [];

    (* exec/tests/suite/seatbelt.rs *)
    hj "exec/tests/suite/seatbelt.rs" "workspace_fixture" 122 false [];
    hj "exec/tests/suite/seatbelt.rs" "permission_profile" 133 false [];
    hj "exec/tests/suite/seatbelt.rs" "denied_glob_profile" 154 false [];
    hj "exec/tests/suite/seatbelt.rs" "run_sandboxed_command" 164 true [];
    hj "exec/tests/suite/seatbelt.rs" "run_path_command" 184 true [];
    hj "exec/tests/suite/seatbelt.rs" "assert_denied_read" 198 true [];
    hj "exec/tests/suite/seatbelt.rs" "assert_file_contents" 212 false [];
    hj "exec/tests/suite/seatbelt.rs" "run_shell_command" 216 true [];
    hj "exec/tests/suite/seatbelt.rs" "run_after_policy_applied" 236 true [];

    (* exec/tests/suite/server_error_exit.rs *)
    hj "exec/tests/suite/server_error_exit.rs" "command" 33 false [];
    hj "exec/tests/suite/server_error_exit.rs" "check_sigterm_cleanup" 102 true
      [(Json_macro, true, "object:cmd"); (Index_position, false, "0")];

    (* exec/tests/suite/worktree.rs *)
    hj "exec/tests/suite/worktree.rs" "git" 24 false [];
    hj "exec/tests/suite/worktree.rs" "started_thread" 43 false
      [(Parse_str, true, "Value"); (Index_key, false, "type"); (Index_key, false, "thread_id");
       (Accessor, false, "as_str")];
  ]

let live_helper_json_case_count =
  List.length live_helper_json_cases

let key file name line =
  file ^ "\t" ^ name ^ "\t" ^ string_of_int line

let row_keys =
  List.sort String.compare
    (List.map
       (fun c -> key c.hj_file c.hj_name c.hj_line)
       live_helper_json_cases)

let all_entries =
  List.concat_map (fun c -> c.hj_entries)
    live_helper_json_cases

let kind_count kind =
  List.length
    (List.filter (fun (k, _, _) -> k = kind) all_entries)

let kind_cases kind =
  List.length
    (List.filter
       (fun c ->
         List.exists (fun (k, _, _) -> k = kind)
           c.hj_entries)
       live_helper_json_cases)

let detail_count kind detail =
  List.length
    (List.filter
       (fun (k, _, d) -> k = kind && d = detail)
       all_entries)

let qual_detail_count kind qual detail =
  List.length
    (List.filter
       (fun (k, q, d) -> k = kind && q = qual && d = detail)
       all_entries)

let cases_with kinds =
  List.length
    (List.filter
       (fun c ->
         List.for_all
           (fun kind ->
             List.exists (fun (k, _, _) -> k = kind)
               c.hj_entries)
           kinds)
       live_helper_json_cases)

let domain_entries domain =
  List.fold_left
    (fun acc c ->
      acc
      + if domain_of_file c.hj_file = domain then
          List.length c.hj_entries
        else 0)
    0 live_helper_json_cases

let domain_cases domain =
  List.length
    (List.filter
       (fun c ->
         domain_of_file c.hj_file = domain
         && c.hj_entries <> [])
       live_helper_json_cases)

let domain_rows domain =
  List.length
    (List.filter
       (fun c -> domain_of_file c.hj_file = domain)
       live_helper_json_cases)

let domain_kind_count domain kind =
  List.fold_left
    (fun acc c ->
      acc
      + if domain_of_file c.hj_file = domain then
          List.length
            (List.filter
               (fun (k, _, _) -> k = kind)
               c.hj_entries)
        else 0)
    0 live_helper_json_cases

let live_helper_json_goldens_check () =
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
  let round27_keys =
    List.sort String.compare
      (List.map
         (fun c ->
           let open
             Codex_cli_live_test_helper_filesystem_surface
           in
           key c.hf_file c.hf_name c.hf_line)
         Codex_cli_live_test_helper_filesystem_surface
         .live_helper_fs_cases)
  in
  [
    ( "141 helper rows, set equals round-20 Helper_fn \
       registry and round-27 rows",
      live_helper_json_case_count = 141
      && row_keys = registry_keys
      && row_keys = round27_keys );
    ( "async flags agree with round 27, 55 async",
      List.length
        (List.filter (fun c -> c.hj_async)
           live_helper_json_cases)
      = 55
      && List.for_all2
           (fun c d ->
             let open
               Codex_cli_live_test_helper_filesystem_surface
             in
             c.hj_file = d.hf_file && c.hj_name = d.hf_name
             && c.hj_line = d.hf_line
             && c.hj_async = d.hf_async)
           live_helper_json_cases
           Codex_cli_live_test_helper_filesystem_surface
           .live_helper_fs_cases );
    ( "275 entries in 38 helpers, 103 without",
      List.length all_entries = 275
      && List.length
           (List.filter
              (fun c -> c.hj_entries <> [])
              live_helper_json_cases)
         = 38
      && List.length
           (List.filter
              (fun c -> c.hj_entries = [])
              live_helper_json_cases)
         = 103 );
    ( "async-led: 23 of 55 async, 15 of 86 sync carry \
       entries",
      List.length
        (List.filter
           (fun c -> c.hj_async && c.hj_entries <> [])
           live_helper_json_cases)
      = 23
      && List.length
           (List.filter
              (fun c ->
                (not c.hj_async) && c.hj_entries <> [])
              live_helper_json_cases)
         = 15 );
    ( "223 integration, 47 exec, 4 support, 1 doctor \
       entries",
      domain_entries Integration_helper = 223
      && domain_entries Exec_helper = 47
      && domain_entries Support_helper = 4
      && domain_entries Doctor_helper = 1 );
    ( "95 integration, 32 exec, 9 support, 5 doctor rows",
      domain_rows Integration_helper = 95
      && domain_rows Exec_helper = 32
      && domain_rows Support_helper = 9
      && domain_rows Doctor_helper = 5 );
    ( "27 integration, 8 exec, 2 support, 1 doctor \
       helpers with entries",
      domain_cases Integration_helper = 27
      && domain_cases Exec_helper = 8
      && domain_cases Support_helper = 2
      && domain_cases Doctor_helper = 1 );
    ( "max 89 entries in one helper",
      List.fold_left
        (fun acc c -> max acc (List.length c.hj_entries))
        0 live_helper_json_cases
      = 89 );
    ( "14 parse-slice in 9, 12 parse-str in 9, 1 \
       parse-value, 1 parse-reader",
      kind_count Parse_slice = 14
      && kind_cases Parse_slice = 9
      && kind_count Parse_str = 12
      && kind_cases Parse_str = 9
      && kind_count Parse_value = 1
      && kind_count Parse_reader = 1
      && detail_count Parse_slice "inferred" = 12
      && detail_count Parse_str "inferred" = 10
      && detail_count Parse_slice "Value" = 2
      && detail_count Parse_str "Value" = 1
      && detail_count Parse_str "serde_json::Value" = 1 );
    ( "39 json macros in 16 helpers, 14 qualified 25 bare",
      kind_count Json_macro = 39
      && kind_cases Json_macro = 16
      && List.length
           (List.filter
              (fun (k, q, _) -> k = Json_macro && q)
              all_entries)
         = 14
      && List.length
           (List.filter
              (fun (k, q, _) -> k = Json_macro && not q)
              all_entries)
         = 25 );
    ( "json shapes: 36 object first keys, config_toml 7, \
       id 5, 1 empty, 1 dynamic flag, 1 string",
      detail_count Json_macro "object:config_toml" = 7
      && detail_count Json_macro "object:id" = 5
      && detail_count Json_macro "object:name" = 3
      && detail_count Json_macro
           "object:empty-or-dynamic"
         = 1
      && detail_count Json_macro "object:dynamic:flag"
         = 1
      && detail_count Json_macro "string" = 1
      && List.length
           (List.filter
              (fun (k, _, d) ->
                k = Json_macro
                && String.length d > 7
                && String.sub d 0 7 = "object:")
              all_entries)
         = 38 );
    ( "11 serialize in 6 helpers, to_string 6 to_vec 5",
      kind_count Serialize = 11
      && kind_cases Serialize = 6
      && detail_count Serialize "to_string" = 6
      && detail_count Serialize "to_vec" = 5 );
    ( "109 index keys in 15 helpers, id 7, name and \
       method 6, 42 distinct, longest 23",
      kind_count Index_key = 109
      && kind_cases Index_key = 15
      && detail_count Index_key "id" = 7
      && detail_count Index_key "name" = 6
      && detail_count Index_key "method" = 6
      && List.length
           (List.sort_uniq String.compare
              (List.filter_map
                 (fun (k, _, d) ->
                   if k = Index_key then Some d else None)
                 all_entries))
         = 42
      && List.fold_left
           (fun acc (k, _, d) ->
             if k = Index_key then
               max acc (String.length d)
             else acc)
           0 all_entries
         = 23 );
    ( "index keys concentrate in integration, 104 of 109",
      domain_kind_count Integration_helper Index_key = 104
      && domain_kind_count Exec_helper Index_key = 4
      && domain_kind_count Support_helper Index_key = 1
      && domain_kind_count Doctor_helper Index_key = 0 );
    ( "11 index positions in 4 helpers, 0 seven times, \
       1 four, 9 in exec",
      kind_count Index_position = 11
      && kind_cases Index_position = 4
      && detail_count Index_position "0" = 7
      && detail_count Index_position "1" = 4
      && domain_kind_count Exec_helper Index_position
         = 9 );
    ( "15 get keys in 6 helpers, type 5 payload 3, 12 \
       in exec, none dynamic",
      kind_count Get_key = 15
      && kind_cases Get_key = 6
      && detail_count Get_key "type" = 5
      && detail_count Get_key "payload" = 3
      && detail_count Get_key "<dynamic>" = 0
      && domain_kind_count Exec_helper Get_key = 12 );
    ( "55 accessors in 13 helpers, as_str 27 as_array 24",
      kind_count Accessor = 55
      && kind_cases Accessor = 13
      && detail_count Accessor "as_str" = 27
      && detail_count Accessor "as_array" = 24
      && detail_count Accessor "as_i64" = 2
      && detail_count Accessor "as_u64" = 1
      && detail_count Accessor "is_null" = 1 );
    ( "7 value variants in 3 helpers, Bool 5 (2 \
       qualified), String 2",
      kind_count Value_variant = 7
      && kind_cases Value_variant = 3
      && detail_count Value_variant "Bool" = 5
      && qual_detail_count Value_variant true "Bool" = 2
      && detail_count Value_variant "String" = 2 );
    ( "zero census: to-value, get-mut, contains-key",
      kind_count To_value = 0
      && kind_count Get_mut = 0
      && kind_count Contains_key = 0 );
    ( "55 qualified entries, qualification only on parse, \
       serialize, json macro, value variant",
      List.length
        (List.filter (fun (_, q, _) -> q) all_entries)
      = 55
      && List.for_all
           (fun (k, q, _) ->
             (not q)
             || k = Parse_str || k = Parse_slice
                || k = Parse_value || k = Parse_reader
                || k = Json_macro || k = Serialize
                || k = Value_variant)
           all_entries );
    ( "6 parse-slice+index, 5 json+serialize, 7 \
       index+accessor helpers",
      cases_with [ Parse_slice; Index_key ] = 6
      && cases_with [ Json_macro; Serialize ] = 5
      && cases_with [ Index_key; Accessor ] = 7 );
    ( "3 helpers index by key with no parse or json macro",
      List.length
        (List.filter
           (fun c ->
             List.exists
               (fun (k, _, _) -> k = Index_key)
               c.hj_entries
             && not
                  (List.exists
                     (fun (k, _, _) ->
                       k = Parse_str || k = Parse_slice
                       || k = Parse_value
                       || k = Parse_reader
                       || k = Json_macro)
                     c.hj_entries))
           live_helper_json_cases)
      = 3 );
    ( "39 files define helpers, 19 carry entries",
      List.length
        (List.sort_uniq String.compare
           (List.map (fun c -> c.hj_file)
              live_helper_json_cases))
      = 39
      && List.length
           (List.sort_uniq String.compare
              (List.filter_map
                 (fun c ->
                   if c.hj_entries <> [] then
                     Some c.hj_file
                   else None)
                 live_helper_json_cases))
         = 19 );
    ( "three payload walkers hold 141 entries",
      List.fold_left
        (fun acc c ->
          acc
          + if
              c.hj_name = "worktree_start_and_fork"
              || c.hj_name = "respond_to_queue_request"
              || c.hj_name = "assert_metric_point"
            then List.length c.hj_entries
            else 0)
        0 live_helper_json_cases
      = 141 );
    ( "index and get keys non-empty ASCII, json details \
       from the closed shape set",
      List.for_all
        (fun (k, _, d) ->
          match k with
          | Index_key | Get_key ->
              d <> ""
              && String.for_all
                   (fun ch -> Char.code ch < 128)
                   d
          | Json_macro ->
              d = "string"
              || (String.length d > 7
                  && String.sub d 0 7 = "object:")
          | _ -> true)
        all_entries );
  ]
