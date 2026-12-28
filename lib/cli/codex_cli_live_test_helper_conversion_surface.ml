(* Cli completeness deepening round 35: live-test
   helper-body conversion/ownership surface
   (2026-12-25; upstream 52baeae).

   Remaining untranscribed cli surface was 0; rounds
   20/22/24/26-34 transcribed the helper definitions,
   imports, attributes and helper-body async/time,
   filesystem, JSON, network, environment/
   configuration, process-launch, assertion/failure,
   text and collection/iterator surfaces, but no
   round extracted how the 141 helper fns themselves
   convert and own values -- the literal .into()
   argv/env words the scenario builders push, the
   String::from_utf8[_lossy] decoding of captured
   stdout/stderr every probe asserts on, and the
   clone/as_*/display borrowing that threads paths
   and payloads through the daemon/worktree
   scenarios.  This module transcribes that surface
   1:1 per helper, in body order, over all 67
   live-test .rs files (string/comment/raw-string
   aware, nested fn bodies excluded from their
   parent and counted in their own row, closure
   bodies included; the fn census reconciles exactly
   565 = 424 cases + 141 helpers, the (file, name,
   line) row set and order equal the round-20
   Helper_fn set and the round-34 rows exactly with
   async agreement, and the same extractor's census
   reproduces round 33's outside-taxonomy counts --
   clone 28 in 13, String::from_utf8 48 in 26,
   into_owned 10 in 9, to_owned 5, to_str 4,
   parse 3 in 2 -- round 27's Path::new 8 in 1 and
   PathBuf::from 2, and round 34's to_vec 10 and
   as_slice 1): 318 entries in 66 helpers, the other
   75 converting nothing in-body.  Async-led: 36 of
   55 async helpers carry entries against 30 of 86
   sync.  Domains: integration 274 entries in 41
   helpers, exec 36/20, support 8/5, doctor 0/0;
   39 files define helpers, 24 carry entries; max
   116 in worktree_start_and_fork, then
   daemon_startup 78 -- the two scenario helpers
   hold 194 of the 318.  The strings are the
   receiver terminal identifier (chain for a
   call/index/await/? expression, literal for a
   string/number literal, the argument head for a
   path constructor) and the detail (literal:
   verbatim for a literal .into(), the constructor
   spelling as written, the parse turbofish or
   inferred, the cast target, dynamic:<head> for a
   computed constructor argument), the int is the
   argument count (1 for path constructors, 0 for
   the zero-argument methods and casts).  One
   literal .into() detail is a fixture test-token
   value and is registered redacted as
   literal:<test-token>, the only non-verbatim
   detail; byte-literal to_vec receivers are
   registered as literal without copying the bytes.

   - Into 113 in only 6 helpers: 103 literal
     receivers (102 string literals, 61 distinct,
     -c x5, CODEX_SQLITE_HOME/agents/--worktree/
     --enable/worktrees/--no-alt-screen/--cd x4,
     plus the numeric 1000 expiration), 6 named
     (token, LEGACY_RESUME_TOKEN, action, command,
     prompt, test_selector) and 4 chain.  The
     env/argv word supply of the two scenario
     helpers is nearly the whole kind.
   - Decoding captured output: From_utf8_lossy 38
     in 23 (stderr 24, bytes 9, stdout 3, output 2),
     From_utf8 11 in 10 (String::from_utf8 10 --
     stdout 6, stderr 4 -- and one str::from_utf8
     on request body).  Together the 48
     String::from_utf8 spellings round 33 counted
     outside its taxonomy, now本体化.
   - Ownership: Clone 28 in 13 (chain 4,
     command_cwd/workspace 3 each, body/
     worktree_args/env 2 each), Into_owned 10 in 9
     every receiver chain (the query_pairs and
     to_string_lossy materializations), To_owned 5
     in 2 (chain 3, one literal, retained), To_vec
     10 in 3 (6 byte-literal terminal replies,
     chain 2, reply/input) -- 22 helpers own-copy
     in some form.
   - Borrowing/display: Display 27 in 13 (chain 8,
     source 4, path 3, home 2), As_path 8 in 5
     (socket_path 4), As_ref 7 in 2
     (existing_daemon 2), As_bytes 5 in 5,
     To_path_buf 5 in 4, To_str 4 in 2, As_deref 3
     in 3 (chatgpt_base_url 2), As_mut 3 in 2 (the
     child stdin/stdout/stderr takes), As_os_str 3
     in 3 every one program, As_slice 1 (requests);
     13 helpers borrow via an as_* form.  As_str is
     excluded: round 28 already transcribed all 27
     as JSON Accessor, syntactically.
   - Path/parse constructors: Path_new 8 all in
     worktree_start_and_fork (checkout 4, retained
     2, path, one dynamic retained.replace),
     From_path 8 in 6 (AbsolutePathBuf::
     from_absolute_path 5 in two spellings
     (bare 3, codex_utils_absolute_path:: 2),
     PathBuf::from literal releases and
     std::path::PathBuf::from dynamic format!,
     i32::from elevated_handoff), From_string 3 in
     2 (codex_protocol::ThreadId::from_string),
     Parse_path 2 (Url::parse), From_str_path 1
     (toml::from_str, the serde_json::from_str 12
     stay round 28 Parse_str), Parse 3 in 2
     (turbofish u32/i64, one inferred), Try_into 4
     in 3 every receiver chain, Cast 4 in 4
     (usize 2, u32, u64), and Into_bytes/
     Into_inner/Into_path_buf/To_abs_path 1 each.
   - Details in all: empty 144, literal: 103,
     constructor spellings 63, cast/parse targets
     7, dynamic: 10 (one alone, nine after a
     spelling).  Receivers: literal 111, chain 58,
     stderr 29, stdout 10, bytes 9, source/path 5
     each, socket_path/home/checkout 4 each.  2
     helpers both Into and From_utf8_lossy, 3 both
     Clone and Display.
   - Outside the taxonomy, counted here: to_string
     76 and to_string_lossy 11 (round 33 text),
     as_str 27 (round 28 Accessor), fn-reference
     conversions 10 (str::to_owned 4, Into::into 2,
     String::as_str 2, Vec::as_slice,
     ToString::to_string -- already in round 34's
     Map fn: details), String::new 10 and
     ::default() 11 (construction, not conversion),
     serde_json::from_str 12 / to_vec 5 path forms
     (round 28); zero census try_from, borrow,
     deref, as_object/as_bool/as_f64 in helpers.

   Recheck of rounds 27/33/34 against this
   extractor (registered, earlier rounds not
   rewritten): every outside-taxonomy count they
   registered for this surface reproduces exactly
   -- clone 28 in 13, String::from_utf8 48 in 26,
   into_owned 10 in 9, to_owned 5, to_str 4,
   parse 3 in 2, Path::new 8 in 1, PathBuf::from
   2, to_vec 10, as_slice 1 -- with receiver
   naming normalized (chain for call/index/await).
   No漏登记 found.  No production deviation found
   this round.  Goldens cross-check the row set
   against the round-20 Helper_fn registry and the
   round-34 rows (exact set and order equality on
   file/name/line, async agreement), pin every
   aggregate and per-domain split, the detail
   shapes and overlaps.  Nothing here runs a test;
   live replay of the 424 stays with the
   differential loop.

   Reuse: ococ has no codex live-test surface;
   nothing carried verbatim per lion criterion, no
   link to ocaml_opencode_lib.  New-write share:
   100% (helper conversion data is upstream
   semantics copied 1:1; literal details are key
   names, argv words and counts only, one fixture
   test-token value redacted). *)

type helper_conversion_kind =
  | Into
  | Clone
  | Display
  | From_utf8_lossy
  | From_utf8
  | To_vec
  | Into_owned
  | To_owned
  | Path_new
  | As_path
  | As_ref
  | As_bytes
  | To_path_buf
  | Try_into
  | To_str
  | Cast
  | Parse
  | As_deref
  | As_mut
  | As_os_str
  | From_string
  | From_path
  | From_str_path
  | Parse_path
  | As_slice
  | Into_bytes
  | Into_inner
  | Into_path_buf
  | To_abs_path

type helper_conversion_domain =
  | Doctor_helper
  | Integration_helper
  | Exec_helper
  | Support_helper

type live_helper_conversion_case = {
  hv_file : string;
  hv_name : string;
  hv_line : int;
  hv_async : bool;
  hv_entries :
    (helper_conversion_kind * string * string * int)
    list;
      (* kind, receiver, detail, argument count,
         in body order *)
}

let hv file name line async_ entries =
  {
    hv_file = file;
    hv_name = name;
    hv_line = line;
    hv_async = async_;
    hv_entries = entries;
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

let live_helper_conversion_cases =
  [


    (* cli/tests/app_server.rs *)
    hv "cli/tests/app_server.rs" "codex_command" 14 false
      [];

    (* cli/tests/app_server_daemon/package.rs *)
    hv "cli/tests/app_server_daemon/package.rs" "packaged_daemon_launch" 21 false
      [(From_utf8_lossy, "stderr", "String::from_utf8_lossy", 1); (From_utf8_lossy, "stderr", "String::from_utf8_lossy", 1); (To_str, "chain", "", 0); (From_utf8_lossy, "stderr", "String::from_utf8_lossy", 1); (From_utf8_lossy, "stderr", "String::from_utf8_lossy", 1); (To_str, "chain", "", 0)];

    (* cli/tests/app_server_daemon/support.rs *)
    hv "cli/tests/app_server_daemon/support.rs" "new" 24 false
      [(From_path, "literal", "PathBuf::from|literal:releases", 1)];
    hv "cli/tests/app_server_daemon/support.rs" "command" 75 false
      [];
    hv "cli/tests/app_server_daemon/support.rs" "lifecycle" 81 false
      [(From_utf8_lossy, "stderr", "String::from_utf8_lossy", 1)];
    hv "cli/tests/app_server_daemon/support.rs" "pid" 94 false
      [(Cast, "chain", "u32", 0)];
    hv "cli/tests/app_server_daemon/support.rs" "drop" 104 false
      [];
    hv "cli/tests/app_server_daemon/support.rs" "signal" 116 false
      [];
    hv "cli/tests/app_server_daemon/support.rs" "wait_for_exit" 126 false
      [(From_utf8_lossy, "stdout", "String::from_utf8_lossy", 1)];

    (* cli/tests/app_server_daemon_windows.rs *)
    hv "cli/tests/app_server_daemon_windows.rs" "drop" 56 false
      [];

    (* cli/tests/cloud_config.rs *)
    hv "cli/tests/cloud_config.rs" "for_backend" 59 true
      [(From_path, "chain", "AbsolutePathBuf::from_absolute_path|dynamic:codex_home", 1); (As_deref, "chatgpt_base_url", "", 0)];
    hv "cli/tests/cloud_config.rs" "new" 105 true
      [];
    hv "cli/tests/cloud_config.rs" "command" 142 false
      [];
    hv "cli/tests/cloud_config.rs" "output" 160 true
      [(From_utf8_lossy, "stdout", "String::from_utf8_lossy", 1); (From_utf8_lossy, "stderr", "String::from_utf8_lossy", 1)];
    hv "cli/tests/cloud_config.rs" "assert_user_config_unchanged" 173 false
      [];
    hv "cli/tests/cloud_config.rs" "mock_startup_bundle" 475 true
      [];
    hv "cli/tests/cloud_config.rs" "successful_json" 535 true
      [];
    hv "cli/tests/cloud_config.rs" "check_registration" 764 true
      [(From_utf8_lossy, "stderr", "String::from_utf8_lossy", 1)];

    (* cli/tests/common/remote_exec.rs *)
    hv "cli/tests/common/remote_exec.rs" "start" 38 true
      [(As_path, "socket_path", "", 0); (As_path, "socket_path", "", 0); (Display, "chain", "", 0); (To_path_buf, "codex", "", 0)];
    hv "cli/tests/common/remote_exec.rs" "caller_command" 109 false
      [];

    (* cli/tests/daemon_startup.rs *)
    hv "cli/tests/daemon_startup.rs" "check_terminal_resume_procfs" 16 false
      [(From_path, "chain", "std::path::PathBuf::from|dynamic:format", 1); (As_bytes, "expected", "", 0)];
    hv "cli/tests/daemon_startup.rs" "daemon_startup" 241 true
      [(Into, "literal", "literal:HOME", 0); (Display, "chain", "", 0); (Into, "literal", "literal:PATH", 0); (Display, "workspace_path", "", 0); (Into, "literal", "literal:CODEX_HOME", 0); (Display, "chain", "", 0); (Into, "literal", "literal:CODEX_SQLITE_HOME", 0); (Display, "chain", "", 0); (Into, "literal", "literal:TERM", 0); (Into, "literal", "literal:xterm-256color", 0); (Into, "literal", "literal:OSC7577_TOKEN", 0); (Into, "token", "", 0); (Into, "literal", "literal:PROGRAM_RESUME_TOKEN", 0); (Into, "LEGACY_RESUME_TOKEN", "", 0); (Into, "literal", "literal:OSC7577_TOKEN_CONTROL", 0); (Into, "literal", "literal:unchanged", 0); (Into, "literal", "literal:AWS_CONFIG_FILE", 0); (Into, "literal", "literal:/dev/null", 0); (Into, "literal", "literal:AWS_SHARED_CREDENTIALS_FILE", 0); (Into, "literal", "literal:/dev/null", 0); (Into, "literal", "literal:AWS_REGION", 0); (Into, "literal", "literal:us-west-2", 0); (Into, "literal", "literal:AWS_BEARER_TOKEN_BEDROCK", 0); (Into, "literal", "literal:<test-token>", 0); (From_utf8_lossy, "stderr", "String::from_utf8_lossy", 1); (To_path_buf, "chain", "", 0); (Try_into, "chain", "", 0); (Into, "literal", "literal:--search", 0); (Into, "literal", "literal:--approve-for-me", 0); (Into, "literal", "literal:--oss", 0); (Into, "literal", "literal:-m", 0); (Into, "literal", "literal:gpt-5.6-terra", 0); (Into, "literal", "literal:--local-provider", 0); (Into, "literal", "literal:local", 0); (Into, "literal", "literal:agents", 0); (Into, "literal", "literal:--no-daemon", 0); (Into, "literal", "literal:agents", 0); (Into, "literal", "literal:agents", 0); (Into, "literal", "literal:agents", 0); (Into, "literal", "literal:--search", 0); (Into, "literal", "literal:--disable", 0); (Into, "literal", "literal:daemon_auto_start", 0); (Into, "action", "", 0); (Into, "literal", "literal:--disable", 0); (Into, "literal", "literal:auth_elicitation", 0); (Into, "literal", "literal:--disable", 0); (Into, "literal", "literal:api_key_model_discovery", 0); (Into, "command", "", 0); (Into, "literal", "literal:--strict-config", 0); (Into, "literal", "literal:CODEX_TEST_RESTRICTIVE_DAEMON_START", 0); (Into, "literal", "literal:1", 0); (Into, "literal", "literal:--exact", 0); (Into, "literal", "literal:restrictive_launcher_uses_embedded_if_daemon_cannot_start", 0); (Into, "literal", "literal:--nocapture", 0); (Clone, "codex", "", 0); (As_os_str, "program", "", 0); (To_vec, "literal", "", 0); (From_utf8_lossy, "bytes", "String::from_utf8_lossy", 1); (To_vec, "reply", "", 0); (From_string, "part", "codex_protocol::ThreadId::from_string", 1); (From_utf8_lossy, "stderr", "String::from_utf8_lossy", 1); (To_vec, "input", "", 0); (As_ref, "existing_daemon", "", 0); (From_string, "s", "codex_protocol::ThreadId::from_string", 1); (To_str, "codex", "", 0); (To_str, "workspace_path", "", 0); (As_bytes, "input", "", 0); (To_vec, "chain", "", 0); (Parse, "chain", "u32", 0); (Parse, "time", "i64", 0); (From_utf8_lossy, "bytes", "String::from_utf8_lossy", 1); (As_ref, "existing_daemon", "", 0); (As_slice, "requests", "", 0); (To_path_buf, "chain", "", 0); (Into, "literal", "literal:web_search", 0); (Into, "literal", "literal:live", 0); (As_ref, "expected", "", 0); (From_utf8_lossy, "stderr", "String::from_utf8_lossy", 1)];

    (* cli/tests/debug_clear_memories.rs *)
    hv "cli/tests/debug_clear_memories.rs" "codex_command" 9 false
      [];

    (* cli/tests/debug_models.rs *)
    hv "cli/tests/debug_models.rs" "codex_command" 6 false
      [];

    (* cli/tests/doctor_enterprise_network.rs *)
    hv "cli/tests/doctor_enterprise_network.rs" "local_provider" 24 true
      [];
    hv "cli/tests/doctor_enterprise_network.rs" "local_command" 46 false
      [];
    hv "cli/tests/doctor_enterprise_network.rs" "doctor_report" 454 false
      [];

    (* cli/tests/doctor_path_safety.rs *)
    hv "cli/tests/doctor_path_safety.rs" "new" 36 false
      [];
    hv "cli/tests/doctor_path_safety.rs" "command" 118 false
      [];

    (* cli/tests/exec_server.rs *)
    hv "cli/tests/exec_server.rs" "codex_command" 64 false
      [];
    hv "cli/tests/exec_server.rs" "assert_pat_registry_reload" 219 true
      [(From_utf8_lossy, "stderr", "String::from_utf8_lossy", 1); (Cast, "expected_registry_requests", "usize", 0)];
    hv "cli/tests/exec_server.rs" "accept_parent_lifetime_websocket" 1041 true
      [];
    hv "cli/tests/exec_server.rs" "registered_parent_lifetime_executor_public_key" 1054 true
      [(Clone, "chain", "", 0)];
    hv "cli/tests/exec_server.rs" "proxy_parent_lifetime_relay" 1069 true
      [];
    hv "cli/tests/exec_server.rs" "send_json_line" 1241 true
      [];
    hv "cli/tests/exec_server.rs" "wait_for_response" 1300 true
      [];
    hv "cli/tests/exec_server.rs" "assert_metric_point" 1320 false
      [(Parse, "chain", "inferred", 0)];

    (* cli/tests/features.rs *)
    hv "cli/tests/features.rs" "codex_command" 22 false
      [];

    (* cli/tests/login.rs *)
    hv "cli/tests/login.rs" "codex_command" 33 false
      [];
    hv "cli/tests/login.rs" "workload_identity_command" 39 false
      [];
    hv "cli/tests/login.rs" "write_file_auth_config" 51 false
      [];
    hv "cli/tests/login.rs" "read_auth_json" 59 false
      [];

    (* cli/tests/marketplace_add.rs *)
    hv "cli/tests/marketplace_add.rs" "codex_command" 11 false
      [];
    hv "cli/tests/marketplace_add.rs" "write_marketplace_source" 17 false
      [];

    (* cli/tests/marketplace_remove.rs *)
    hv "cli/tests/marketplace_remove.rs" "codex_command" 12 false
      [];
    hv "cli/tests/marketplace_remove.rs" "configured_marketplace_update" 18 false
      [];
    hv "cli/tests/marketplace_remove.rs" "write_installed_marketplace" 27 false
      [];

    (* cli/tests/marketplace_upgrade.rs *)
    hv "cli/tests/marketplace_upgrade.rs" "codex_command" 10 false
      [];

    (* cli/tests/mcp_add_remove.rs *)
    hv "cli/tests/mcp_add_remove.rs" "codex_command" 17 false
      [];

    (* cli/tests/mcp_list.rs *)
    hv "cli/tests/mcp_list.rs" "codex_command" 32 false
      [];
    hv "cli/tests/mcp_list.rs" "configure_http_oauth_server" 38 true
      [(From_str_path, "chain", "toml::from_str|dynamic:format", 1)];

    (* cli/tests/mcp_login.rs *)
    hv "cli/tests/mcp_login.rs" "new" 41 true
      [];
    hv "cli/tests/mcp_login.rs" "with_scopes" 45 true
      [];
    hv "cli/tests/mcp_login.rs" "mount_oauth" 75 true
      [(Into_owned, "chain", "", 0)];
    hv "cli/tests/mcp_login.rs" "mount_resource_metadata" 112 true
      [];
    hv "cli/tests/mcp_login.rs" "start" 136 true
      [];
    hv "cli/tests/mcp_login.rs" "read_authorization_url" 173 true
      [(Parse_path, "chain", "Url::parse|dynamic:line", 1)];
    hv "cli/tests/mcp_login.rs" "callback" 201 false
      [(Into_owned, "chain", "", 0); (Parse_path, "chain", "Url::parse|dynamic:params", 1)];
    hv "cli/tests/mcp_login.rs" "finish" 212 true
      [(Into_bytes, "transcript", "", 0)];
    hv "cli/tests/mcp_login.rs" "assert_no_browser_exchanges_pasted_callback_and_saves_credentials" 332 true
      [(Into_owned, "chain", "", 0); (As_mut, "stdin", "", 0); (As_bytes, "chain", "", 0); (From_utf8_lossy, "stderr", "String::from_utf8_lossy", 1); (From_utf8, "stdout", "String::from_utf8", 1); (From_utf8, "stderr", "String::from_utf8", 1); (Into_owned, "chain", "", 0); (Clone, "chain", "", 0); (Clone, "issuer", "", 0)];

    (* cli/tests/plugin_cli.rs *)
    hv "cli/tests/plugin_cli.rs" "marketplace_list_row" 38 false
      [(Display, "root", "", 0)];
    hv "cli/tests/plugin_cli.rs" "codex_command" 46 false
      [];
    hv "cli/tests/plugin_cli.rs" "codex_command_in" 53 false
      [];
    hv "cli/tests/plugin_cli.rs" "configured_local_marketplace" 59 false
      [];
    hv "cli/tests/plugin_cli.rs" "write_plugins_enabled_config" 68 false
      [];
    hv "cli/tests/plugin_cli.rs" "write_marketplace_source_with_manifest" 78 false
      [];
    hv "cli/tests/plugin_cli.rs" "write_marketplace_source" 99 false
      [];
    hv "cli/tests/plugin_cli.rs" "write_marketplace_source_with_explicit_empty_products" 117 false
      [];
    hv "cli/tests/plugin_cli.rs" "setup_local_marketplace" 138 false
      [(Into_owned, "chain", "", 0)];
    hv "cli/tests/plugin_cli.rs" "setup_unconfigured_local_marketplace" 152 false
      [];
    hv "cli/tests/plugin_cli.rs" "setup_local_marketplace_with_explicit_empty_products" 160 false
      [(Into_owned, "chain", "", 0)];
    hv "cli/tests/plugin_cli.rs" "setup_configured_marketplace_without_manifest" 174 false
      [(Into_owned, "chain", "", 0)];
    hv "cli/tests/plugin_cli.rs" "setup_configured_marketplace_with_malformed_manifest" 187 false
      [(Into_owned, "chain", "", 0)];
    hv "cli/tests/plugin_cli.rs" "setup_local_marketplace_with_implicit_system_roots" 209 false
      [(Display, "bundled_root", "", 0); (Display, "runtime_root", "", 0)];
    hv "cli/tests/plugin_cli.rs" "setup_custom_marketplace_under_implicit_system_root" 244 false
      [(Display, "custom_root", "", 0)];
    hv "cli/tests/plugin_cli.rs" "remove_installed_plugin_config" 264 false
      [];
    hv "cli/tests/plugin_cli.rs" "setup_configured_local_marketplace_with_missing_source" 288 false
      [];
    hv "cli/tests/plugin_cli.rs" "setup_configured_local_marketplace_with_invalid_name" 302 false
      [];
    hv "cli/tests/plugin_cli.rs" "assert_configured_marketplace_snapshot_failure" 317 false
      [(Display, "source", "", 0)];
    hv "cli/tests/plugin_cli.rs" "assert_marketplace_failure" 332 false
      [(Display, "source", "", 0)];
    hv "cli/tests/plugin_cli.rs" "assert_plugin_list_succeeds_when_stdout_closes_early" 654 true
      [(From_utf8_lossy, "stderr", "String::from_utf8_lossy", 1); (From_utf8, "stderr", "String::from_utf8", 1)];
    hv "cli/tests/plugin_cli.rs" "sample_remote_plugin_bundle" 1194 false
      [(Cast, "chain", "u64", 0); (As_bytes, "contents", "", 0); (Into_inner, "archive", "", 0)];
    hv "cli/tests/plugin_cli.rs" "new" 1222 true
      [(Clone, "plugin", "", 0)];
    hv "cli/tests/plugin_cli.rs" "write_local_curated_marketplace" 1262 false
      [];
    hv "cli/tests/plugin_cli.rs" "run" 1295 true
      [];
    hv "cli/tests/plugin_cli.rs" "success" 1309 true
      [(From_utf8_lossy, "stderr", "String::from_utf8_lossy", 1); (From_utf8, "stdout", "String::from_utf8", 1)];
    hv "cli/tests/plugin_cli.rs" "expected_remote_installation" 1320 false
      [];

    (* cli/tests/queue.rs *)
    hv "cli/tests/queue.rs" "socket_test_home" 31 false
      [];
    hv "cli/tests/queue.rs" "respond_to_queue_request" 40 true
      [(Into, "chain", "", 0); (Into, "chain", "", 0); (Clone, "chain", "", 0); (Into, "chain", "", 0)];
    hv "cli/tests/queue.rs" "run_remote_queue_command" 225 true
      [(To_path_buf, "chain", "", 0); (As_path, "server_home", "", 0); (From_utf8_lossy, "stderr", "String::from_utf8_lossy", 1); (Into_owned, "chain", "", 0)];
    hv "cli/tests/queue.rs" "wait_for_socket" 273 true
      [];
    hv "cli/tests/queue.rs" "assert_queue_rejects_daemon_bypass" 991 true
      [(Try_into, "chain", "", 0); (As_path, "socket_path", "", 0); (As_path, "socket_path", "", 0); (From_utf8, "stderr", "String::from_utf8", 1)];

    (* cli/tests/rollout_trace.rs *)
    hv "cli/tests/rollout_trace.rs" "reduce_with_recording_binary" 333 true
      [(From_utf8_lossy, "stderr", "String::from_utf8_lossy", 1)];

    (* cli/tests/sandbox_cloud_config.rs *)
    hv "cli/tests/sandbox_cloud_config.rs" "run_cloud_sandbox" 253 true
      [(From_utf8, "stdout", "String::from_utf8", 1)];
    hv "cli/tests/sandbox_cloud_config.rs" "run_cloud_sandbox_command" 271 true
      [(From_path, "chain", "AbsolutePathBuf::from_absolute_path|dynamic:codex_home", 1); (Clone, "chatgpt_base_url", "", 0); (As_deref, "chatgpt_base_url", "", 0); (From_utf8_lossy, "stderr", "String::from_utf8_lossy", 1); (From_utf8_lossy, "stdout", "String::from_utf8_lossy", 1)];

    (* cli/tests/sandbox_network_proxy.rs *)
    hv "cli/tests/sandbox_network_proxy.rs" "sandbox_unavailable" 18 false
      [(From_utf8_lossy, "stderr", "String::from_utf8_lossy", 1)];

    (* cli/tests/sandbox_tty.rs *)
    hv "cli/tests/sandbox_tty.rs" "run_probe" 93 true
      [(From_utf8_lossy, "output", "String::from_utf8_lossy", 1); (To_vec, "literal", "", 0); (From_utf8_lossy, "output", "String::from_utf8_lossy", 1)];

    (* cli/tests/shared_sandbox_launcher.rs *)
    hv "cli/tests/shared_sandbox_launcher.rs" "sandbox_available" 29 false
      [(From_utf8_lossy, "stderr", "String::from_utf8_lossy", 1)];
    hv "cli/tests/shared_sandbox_launcher.rs" "sandbox_available" 46 false
      [(From_utf8_lossy, "stderr", "String::from_utf8_lossy", 1)];
    hv "cli/tests/shared_sandbox_launcher.rs" "spawn_launcher" 95 false
      [];
    hv "cli/tests/shared_sandbox_launcher.rs" "start_launcher" 111 true
      [];
    hv "cli/tests/shared_sandbox_launcher.rs" "next_event" 120 true
      [];
    hv "cli/tests/shared_sandbox_launcher.rs" "stop_launcher" 160 true
      [];

    (* cli/tests/update.rs *)
    hv "cli/tests/update.rs" "codex_command" 6 false
      [];

    (* cli/tests/worktree.rs *)
    hv "cli/tests/worktree.rs" "git" 20 false
      [(From_utf8_lossy, "stderr", "String::from_utf8_lossy", 1); (From_utf8, "stdout", "String::from_utf8", 1); (To_owned, "chain", "", 0)];
    hv "cli/tests/worktree.rs" "feed" 44 false
      [];
    hv "cli/tests/worktree.rs" "rejected_start" 77 true
      [(As_os_str, "program", "", 0); (From_utf8_lossy, "bytes", "String::from_utf8_lossy", 1)];
    hv "cli/tests/worktree.rs" "worktree_start_and_fork" 151 true
      [(From_path, "chain", "codex_utils_absolute_path::AbsolutePathBuf::from_absolute_path|dynamic:root", 1); (Into_path_buf, "chain", "", 0); (Into, "literal", "literal:CODEX_HOME", 0); (Display, "home", "", 0); (Into, "literal", "literal:CODEX_SQLITE_HOME", 0); (Display, "home", "", 0); (Into, "literal", "literal:NO_PROXY", 0); (Into, "literal", "literal:127.0.0.1,localhost", 0); (Into, "literal", "literal:no_proxy", 0); (Into, "literal", "literal:127.0.0.1,localhost", 0); (Into, "literal", "literal:TERM", 0); (Into, "literal", "literal:xterm-256color", 0); (Into, "literal", "literal:TERM_PROGRAM", 0); (Into, "literal", "literal:unrecognized-terminal", 0); (Into, "literal", "literal:OTEL_METRIC_EXPORT_INTERVAL", 0); (Into, "literal", "literal:100", 0); (Into, "literal", "literal:OTEL_EXPORTER_OTLP_METRICS_TEMPORALITY_PREFERENCE", 0); (Into, "literal", "literal:delta", 0); (Into, "literal", "literal:--worktree", 0); (Into, "literal", "literal:--enable", 0); (Into, "literal", "literal:worktrees", 0); (Into, "literal", "literal:--no-alt-screen", 0); (Into, "literal", "literal:-c", 0); (Into, "literal", "literal:suppress_unstable_features_warning=true", 0); (Clone, "home", "", 0); (Into, "literal", "literal:web_search", 0); (Into, "literal", "literal:live", 0); (Clone, "body", "", 0); (Clone, "source", "", 0); (Clone, "previous", "", 0); (Path_new, "path", "", 1); (To_owned, "chain", "", 0); (Path_new, "checkout", "", 1); (Path_new, "checkout", "", 1); (Clone, "body", "", 0); (Clone, "response", "", 0); (Clone, "worktree_args", "", 0); (Into, "literal", "literal:--search", 0); (Into, "literal", "literal:-c", 0); (Into, "literal", "literal:features.auth_elicitation=true", 0); (Into, "literal", "literal:--add-dir", 0); (Into, "literal", "literal:extra", 0); (Into, "literal", "literal:fork", 0); (Clone, "owner", "", 0); (To_owned, "literal", "", 0); (Into, "literal", "literal:--cd", 0); (Display, "source", "", 0); (Into, "literal", "literal:--cd", 0); (Display, "chain", "", 0); (Into, "literal", "literal:-c", 0); (Into, "literal", "literal:analytics.enabled=false", 0); (Into, "literal", "literal:-c", 0); (Into, "prompt", "", 0); (Try_into, "chain", "", 0); (Clone, "worktree_args", "", 0); (Into, "literal", "literal:fork", 0); (Into, "literal", "literal:missing-session", 0); (Clone, "env", "", 0); (Into, "literal", "literal:CODEX_SQLITE_HOME", 0); (Display, "chain", "", 0); (Clone, "args", "", 0); (Into, "literal", "literal:-c", 0); (Clone, "env", "", 0); (As_path, "client_home", "", 0); (Try_into, "chain", "", 0); (Into, "literal", "literal:CODEX_SQLITE_HOME", 0); (Display, "client_home", "", 0); (As_os_str, "program", "", 0); (From_utf8_lossy, "bytes", "String::from_utf8_lossy", 1); (To_vec, "literal", "", 0); (From_string, "chain", "codex_protocol::ThreadId::from_string|dynamic:metadata", 1); (As_deref, "chain", "", 0); (From_utf8_lossy, "bytes", "String::from_utf8_lossy", 1); (To_vec, "literal", "", 0); (From_utf8_lossy, "bytes", "String::from_utf8_lossy", 1); (To_vec, "literal", "", 0); (From_utf8_lossy, "bytes", "String::from_utf8_lossy", 1); (As_ref, "observed", "", 0); (As_ref, "result", "", 0); (As_bytes, "input", "", 0); (To_vec, "chain", "", 0); (From_utf8_lossy, "bytes", "String::from_utf8_lossy", 1); (To_vec, "literal", "", 0); (From_utf8_lossy, "bytes", "String::from_utf8_lossy", 1); (From_path, "elevated_handoff", "i32::from", 1); (Clone, "expected_tags", "", 0); (To_owned, "chain", "", 0); (As_ref, "owner", "", 0); (Path_new, "checkout", "", 1); (Display, "chain", "", 0); (Clone, "chain", "", 0); (From_path, "home", "codex_utils_absolute_path::AbsolutePathBuf::from_absolute_path", 1); (As_ref, "chain", "", 0); (Path_new, "checkout", "", 1); (Into, "literal", "literal:--worktree", 0); (Into, "literal", "literal:--enable", 0); (Into, "literal", "literal:worktrees", 0); (Into, "literal", "literal:--no-alt-screen", 0); (Into, "literal", "literal:fork", 0); (Clone, "next_owner", "", 0); (Into, "literal", "literal:--worktree", 0); (Into, "literal", "literal:--enable", 0); (Into, "literal", "literal:worktrees", 0); (Into, "literal", "literal:--no-alt-screen", 0); (Into, "literal", "literal:--cd", 0); (Display, "chain", "", 0); (Path_new, "retained", "", 1); (Path_new, "retained", "", 1); (To_owned, "retained", "", 0); (Into, "literal", "literal:--worktree", 0); (Into, "literal", "literal:--enable", 0); (Into, "literal", "literal:worktrees", 0); (Into, "literal", "literal:--no-alt-screen", 0); (Into, "literal", "literal:--cd", 0); (Display, "source", "", 0); (Path_new, "chain", "dynamic:retained", 1)];
    hv "cli/tests/worktree.rs" "drop" 279 false
      [];

    (* exec/tests/event_processor_with_json_output.rs *)
    hv "exec/tests/event_processor_with_json_output.rs" "final_answer_events" 1596 false
      [];
    hv "exec/tests/event_processor_with_json_output.rs" "check_streamed_final_message" 1831 false
      [];

    (* exec/tests/suite/approval_policy.rs *)
    hv "exec/tests/suite/approval_policy.rs" "run_exec_with_config" 7 true
      [(From_utf8, "stderr", "String::from_utf8", 1)];
    hv "exec/tests/suite/approval_policy.rs" "run_exec_with_auto_review_config" 34 true
      [];

    (* exec/tests/suite/completion_backfill_tests.rs *)
    hv "exec/tests/suite/completion_backfill_tests.rs" "body_contains" 17 false
      [(From_utf8, "body", "str::from_utf8", 1)];

    (* exec/tests/suite/daybreak.rs *)
    hv "exec/tests/suite/daybreak.rs" "started_thread" 9 false
      [(From_utf8_lossy, "stderr", "String::from_utf8_lossy", 1); (From_utf8, "stdout", "String::from_utf8", 1)];
    hv "exec/tests/suite/daybreak.rs" "configured_daybreak_exec" 225 true
      [(Display, "catalog", "", 0)];

    (* exec/tests/suite/ephemeral.rs *)
    hv "exec/tests/suite/ephemeral.rs" "exec_sse_response" 10 false
      [];
    hv "exec/tests/suite/ephemeral.rs" "session_rollout_count" 18 false
      [];

    (* exec/tests/suite/resume.rs *)
    hv "exec/tests/suite/resume.rs" "find_session_file_containing_marker" 20 false
      [(To_path_buf, "path", "", 0)];
    hv "exec/tests/suite/resume.rs" "extract_conversation_id" 68 false
      [];
    hv "exec/tests/suite/resume.rs" "last_user_image_count" 80 false
      [];
    hv "exec/tests/suite/resume.rs" "exec_sse_response" 113 false
      [];
    hv "exec/tests/suite/resume.rs" "mount_exec_responses" 123 true
      [];

    (* exec/tests/suite/sandbox.rs *)
    hv "exec/tests/suite/sandbox.rs" "spawn_command_under_sandbox" 15 true
      [(Into, "literal", "literal:1000", 0); (To_abs_path, "cwd", "", 0)];
    hv "exec/tests/suite/sandbox.rs" "linux_sandbox_test_env" 101 true
      [(Clone, "command_cwd", "", 0)];
    hv "exec/tests/suite/sandbox.rs" "can_apply_linux_sandbox_policy" 124 true
      [(Clone, "command_cwd", "", 0)];
    hv "exec/tests/suite/sandbox.rs" "unix_sock_body" 419 false
      [(Cast, "recvd", "usize", 0)];
    hv "exec/tests/suite/sandbox.rs" "run_code_under_sandbox" 505 true
      [(Into_owned, "chain", "", 0); (Into, "literal", "literal:--exact", 0); (Into, "literal", "literal:--nocapture", 0); (Into, "test_selector", "", 0); (Clone, "command_cwd", "", 0); (Into, "literal", "literal:IN_SANDBOX", 0); (Into, "literal", "literal:1", 0)];

    (* exec/tests/suite/seatbelt.rs *)
    hv "exec/tests/suite/seatbelt.rs" "workspace_fixture" 122 false
      [(From_path, "chain", "AbsolutePathBuf::from_absolute_path|dynamic:workspace", 1)];
    hv "exec/tests/suite/seatbelt.rs" "permission_profile" 133 false
      [(Clone, "workspace", "", 0); (Into, "chain", "", 0)];
    hv "exec/tests/suite/seatbelt.rs" "denied_glob_profile" 154 false
      [];
    hv "exec/tests/suite/seatbelt.rs" "run_sandboxed_command" 164 true
      [(Clone, "workspace", "", 0)];
    hv "exec/tests/suite/seatbelt.rs" "run_path_command" 184 true
      [(Display, "path", "", 0)];
    hv "exec/tests/suite/seatbelt.rs" "assert_denied_read" 198 true
      [(Display, "path", "", 0)];
    hv "exec/tests/suite/seatbelt.rs" "assert_file_contents" 212 false
      [];
    hv "exec/tests/suite/seatbelt.rs" "run_shell_command" 216 true
      [(Display, "path", "", 0)];
    hv "exec/tests/suite/seatbelt.rs" "run_after_policy_applied" 236 true
      [(As_path, "target", "", 0); (Display, "target", "", 0); (Display, "ready", "", 0); (Display, "proceed", "", 0); (Clone, "workspace", "", 0); (As_path, "ready", "", 0)];

    (* exec/tests/suite/server_error_exit.rs *)
    hv "exec/tests/suite/server_error_exit.rs" "command" 33 false
      [];
    hv "exec/tests/suite/server_error_exit.rs" "check_sigterm_cleanup" 102 true
      [(As_mut, "stdout", "", 0); (As_mut, "stderr", "", 0)];

    (* exec/tests/suite/worktree.rs *)
    hv "exec/tests/suite/worktree.rs" "git" 24 false
      [(From_utf8_lossy, "stderr", "String::from_utf8_lossy", 1)];
    hv "exec/tests/suite/worktree.rs" "started_thread" 43 false
      [(From_utf8_lossy, "stderr", "String::from_utf8_lossy", 1); (From_utf8, "stdout", "String::from_utf8", 1)];
  ]

let live_helper_conversion_case_count =
  List.length live_helper_conversion_cases

let key file name line =
  file ^ "\t" ^ name ^ "\t" ^ string_of_int line

let row_keys =
  List.sort String.compare
    (List.map
       (fun c -> key c.hv_file c.hv_name c.hv_line)
       live_helper_conversion_cases)

let all_entries =
  List.concat_map (fun c -> c.hv_entries)
    live_helper_conversion_cases

let kind_count kind =
  List.length
    (List.filter (fun (k, _, _, _) -> k = kind)
       all_entries)

let kind_cases kind =
  List.length
    (List.filter
       (fun c ->
         List.exists (fun (k, _, _, _) -> k = kind)
           c.hv_entries)
       live_helper_conversion_cases)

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

let kind_receiver_count kind receiver =
  List.length
    (List.filter
       (fun (k, r, _, _) ->
         k = kind && r = receiver)
       all_entries)

let distinct strings =
  List.length (List.sort_uniq String.compare strings)

let cases_with_any kinds =
  List.length
    (List.filter
       (fun c ->
         List.exists
           (fun (k, _, _, _) -> List.mem k kinds)
           c.hv_entries)
       live_helper_conversion_cases)

let cases_with_both kinds1 kinds2 =
  List.length
    (List.filter
       (fun c ->
         List.exists
           (fun (k, _, _, _) -> List.mem k kinds1)
           c.hv_entries
         && List.exists
              (fun (k, _, _, _) -> List.mem k kinds2)
              c.hv_entries)
       live_helper_conversion_cases)

let domain_entries domain =
  List.fold_left
    (fun acc c ->
      acc
      + if domain_of_file c.hv_file = domain then
          List.length c.hv_entries
        else 0)
    0 live_helper_conversion_cases

let domain_cases domain =
  List.length
    (List.filter
       (fun c ->
         domain_of_file c.hv_file = domain
         && c.hv_entries <> [])
       live_helper_conversion_cases)

let domain_rows domain =
  List.length
    (List.filter
       (fun c -> domain_of_file c.hv_file = domain)
       live_helper_conversion_cases)

let live_helper_conversion_goldens_check () =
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
  let round34_keys =
    List.sort String.compare
      (List.map
         (fun c ->
           let open
             Codex_cli_live_test_helper_collection_surface
           in
           key c.hc_file c.hc_name c.hc_line)
         Codex_cli_live_test_helper_collection_surface
         .live_helper_collection_cases)
  in
  [
    ( "141 helper rows, set equals round-20 Helper_fn \
       registry and round-34 rows",
      live_helper_conversion_case_count = 141
      && row_keys = registry_keys
      && row_keys = round34_keys );
    ( "row order and async flags agree with round 34, \
       55 async",
      List.length
        (List.filter (fun c -> c.hv_async)
           live_helper_conversion_cases)
      = 55
      && List.for_all2
           (fun c d ->
             let open
               Codex_cli_live_test_helper_collection_surface
             in
             c.hv_file = d.hc_file && c.hv_name = d.hc_name
             && c.hv_line = d.hc_line
             && c.hv_async = d.hc_async)
           live_helper_conversion_cases
           Codex_cli_live_test_helper_collection_surface
           .live_helper_collection_cases );
    ( "318 entries in 66 helpers, 75 without",
      List.length all_entries = 318
      && List.length
           (List.filter
              (fun c -> c.hv_entries <> [])
              live_helper_conversion_cases)
         = 66
      && List.length
           (List.filter
              (fun c -> c.hv_entries = [])
              live_helper_conversion_cases)
         = 75 );
    ( "async-led: 36 of 55 async, 30 of 86 sync carry \
       entries",
      List.length
        (List.filter
           (fun c -> c.hv_async && c.hv_entries <> [])
           live_helper_conversion_cases)
      = 36
      && List.length
           (List.filter
              (fun c ->
                (not c.hv_async) && c.hv_entries <> [])
              live_helper_conversion_cases)
         = 30 );
    ( "274 integration, 36 exec, 8 support, 0 doctor \
       entries",
      domain_entries Integration_helper = 274
      && domain_entries Exec_helper = 36
      && domain_entries Support_helper = 8
      && domain_entries Doctor_helper = 0 );
    ( "95/32/9/5 rows, 41/20/5/0 helpers with entries \
       by domain",
      domain_rows Integration_helper = 95
      && domain_rows Exec_helper = 32
      && domain_rows Support_helper = 9
      && domain_rows Doctor_helper = 5
      && domain_cases Integration_helper = 41
      && domain_cases Exec_helper = 20
      && domain_cases Support_helper = 5
      && domain_cases Doctor_helper = 0 );
    ( "39 files define helpers, 24 carry entries",
      distinct
        (List.map (fun c -> c.hv_file)
           live_helper_conversion_cases)
      = 39
      && distinct
           (List.filter_map
              (fun c ->
                if c.hv_entries <> [] then Some c.hv_file
                else None)
              live_helper_conversion_cases)
         = 24 );
    ( "max 116 entries in one helper, two scenario \
       helpers hold 194",
      List.fold_left
        (fun acc c ->
          max acc (List.length c.hv_entries))
        0 live_helper_conversion_cases
      = 116
      && List.fold_left
           (fun acc c ->
             acc
             + if
                 c.hv_name = "worktree_start_and_fork"
                 || c.hv_name = "daemon_startup"
               then List.length c.hv_entries
               else 0)
           0 live_helper_conversion_cases
         = 194 );
    ( "Into 113 in 6 helpers, 103 literal receivers",
      kind_count Into = 113 && kind_cases Into = 6
      && kind_receiver_count Into "literal" = 103
      && kind_receiver_count Into "chain" = 4 );
    ( "into literals: 62 distinct details, -c x5, one \
       redacted test-token",
      distinct
        (List.filter_map
           (fun (k, _, d, _) ->
             if k = Into && d <> "" then Some d
             else None)
           all_entries)
      = 62
      && detail_count "literal:-c" = 5
      && detail_count "literal:<test-token>" = 1
      && detail_count "literal:1000" = 1 );
    ( "From_utf8_lossy 38 in 23, stderr 24, bytes 9",
      kind_count From_utf8_lossy = 38
      && kind_cases From_utf8_lossy = 23
      && kind_receiver_count From_utf8_lossy "stderr"
         = 24
      && kind_receiver_count From_utf8_lossy "bytes"
         = 9 );
    ( "From_utf8 11: String:: 10, str:: 1, stdout 6",
      kind_count From_utf8 = 11
      && detail_count "String::from_utf8" = 10
      && detail_count "str::from_utf8" = 1
      && kind_receiver_count From_utf8 "stdout" = 6 );
    ( "String::from_utf8 spellings total 48 (round 33 \
       outside count)",
      prefix_count "String::from_utf8" = 48 );
    ( "Clone 28 in 13, chain 4, command_cwd 3",
      kind_count Clone = 28 && kind_cases Clone = 13
      && kind_receiver_count Clone "chain" = 4
      && kind_receiver_count Clone "command_cwd" = 3 );
    ( "Display 27 in 13, chain 8, source 4",
      kind_count Display = 27
      && kind_cases Display = 13
      && kind_receiver_count Display "chain" = 8
      && kind_receiver_count Display "source" = 4 );
    ( "To_vec 10 in 3, 6 literal; Into_owned 10 in 9, \
       all chain",
      kind_count To_vec = 10 && kind_cases To_vec = 3
      && kind_receiver_count To_vec "literal" = 6
      && kind_count Into_owned = 10
      && kind_cases Into_owned = 9
      && kind_receiver_count Into_owned "chain" = 10 );
    ( "To_owned 5 in 2; 22 helpers own-copy",
      kind_count To_owned = 5
      && kind_cases To_owned = 2
      && cases_with_any
           [ Clone; To_owned; Into_owned; To_vec ]
         = 22 );
    ( "As_path 8 socket_path 4, As_ref 7 in 2, \
       As_bytes 5, To_path_buf 5",
      kind_count As_path = 8
      && kind_receiver_count As_path "socket_path" = 4
      && kind_count As_ref = 7 && kind_cases As_ref = 2
      && kind_count As_bytes = 5
      && kind_count To_path_buf = 5 );
    ( "To_str 4, As_deref/As_mut/As_os_str 3 each, \
       As_slice 1; 13 borrow via as_*",
      kind_count To_str = 4
      && kind_count As_deref = 3
      && kind_count As_mut = 3
      && kind_count As_os_str = 3
      && kind_receiver_count As_os_str "program" = 3
      && kind_count As_slice = 1
      && cases_with_any
           [ As_path; As_ref; As_bytes; As_deref; As_mut;
             As_os_str; As_slice ]
         = 13 );
    ( "Path_new 8 in 1 helper, checkout 4",
      kind_count Path_new = 8
      && kind_cases Path_new = 1
      && kind_receiver_count Path_new "checkout" = 4 );
    ( "From_path 8 in 6, From_string 3, Parse_path 2, \
       From_str_path 1",
      kind_count From_path = 8
      && kind_cases From_path = 6
      && kind_prefix_count From_path
           "AbsolutePathBuf::from_absolute_path"
         = 3
      && kind_count From_string = 3
      && kind_count Parse_path = 2
      && kind_count From_str_path = 1 );
    ( "Parse 3 (u32/i64/inferred), Try_into 4 all \
       chain, Cast 4 (usize 2)",
      kind_count Parse = 3
      && detail_count "u32" = 2
      && detail_count "i64" = 1
      && detail_count "inferred" = 1
      && kind_count Try_into = 4
      && kind_receiver_count Try_into "chain" = 4
      && kind_count Cast = 4
      && detail_count "usize" = 2 );
    ( "Into_bytes/Into_inner/Into_path_buf/To_abs_path \
       1 each",
      kind_count Into_bytes = 1
      && kind_count Into_inner = 1
      && kind_count Into_path_buf = 1
      && kind_count To_abs_path = 1 );
    ( "receivers literal 111, chain 58, stderr 29, \
       stdout 10, bytes 9",
      receiver_count "literal" = 111
      && receiver_count "chain" = 58
      && receiver_count "stderr" = 29
      && receiver_count "stdout" = 10
      && receiver_count "bytes" = 9 );
    ( "details empty 144, literal: 103; argument \
       counts sum to 71",
      detail_count "" = 144
      && prefix_count "literal:" = 103
      && List.fold_left
           (fun acc (_, _, _, n) -> acc + n)
           0 all_entries
         = 71 );
    ( "2 helpers both Into and From_utf8_lossy, 3 both \
       Clone and Display",
      cases_with_both [ Into ] [ From_utf8_lossy ] = 2
      && cases_with_both [ Clone ] [ Display ] = 3 );
  ]

