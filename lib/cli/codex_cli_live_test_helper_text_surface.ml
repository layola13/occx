(* Cli completeness deepening round 33: live-test
   helper-body text surface (2026-12-25; upstream
   52baeae).

   Remaining untranscribed cli surface was 0; round
   6 transcribed the expected-output literals of the
   424 live case bodies and rounds 20/22/24/26-32
   the helper definitions, imports, attributes and
   helper-body async/time, filesystem, JSON,
   network, environment/configuration, process-
   launch and assertion/failure surfaces, but no
   round extracted how the 141 helper fns
   themselves build and inspect text -- the
   format! config/snapshot templates the scenario
   builders seed, the contains checks that poll
   daemon/worktree output until it is ready, and
   the to_string conversions that turn paths and
   ids into argv and env values.  This module
   transcribes that surface 1:1 per helper, in
   body order, over all 67 live-test .rs files
   (string/comment/raw-string aware, nested fn
   bodies excluded from their parent and counted
   in their own row; the fn census reconciles
   exactly 565 = 424 cases + 141 helpers, the
   (file, name, line) row set and order equal the
   round-20 Helper_fn set and the round-32 rows
   exactly with async agreement, and the same
   extractor over case bodies reproduces round 6
   entry for entry except the char-literal
   classification below): 296 entries in 66
   helpers, the other 75 building and inspecting
   no text in-body.  Async-led: 34 of 55 async
   helpers carry entries against 32 of 86 sync.
   Domains: integration 234 entries in 42 helpers,
   exec 49/18, support 10/4, doctor 3/2; 39 files
   define helpers, 26 carry entries; max 67 in
   worktree_start_and_fork, then daemon_startup
   58 and the mcp_login no-browser helper 17 --
   the three scenario helpers hold 142 of the 296.
   The first bool is negation ([!] before the
   receiver chain or a trailing .not() on a
   predicate contains; only the contains family
   carries it -- the 2 lines() under a negated
   .any() are not negated here), the second is
   literal-argument, the strings are the receiver
   terminal identifier (chain for a call/index
   expression, literal for a string/char literal
   receiver, stdout/stderr resolved through
   String::from_utf8[_lossy](&output.stdout)
   spellings, empty for Format) and the verbatim
   argument (format: prefix where upstream spells
   format! as the argument, from=>to for a literal
   Replace pair, split/split_whitespace/
   split_once form prefix for Split, dynamic:<expr>
   for a non-literal argument), the int is the
   extra format-argument count.

   - To_string 76 in 24 helpers (literal receiver
     35, chain 26 -- helpers mostly stringify
     literals into map entries and argv), Format
     70 in 31 (every template carries a {capture},
     66 distinct, 50 extra arguments: 0 x34, 1 x28,
     2 x6, 5 x2; longest 581, the worktree config
     template), Contains 68 in 17 (48 literal, 20
     dynamic, 14 negated -- the must-not-print
     surface inside helpers; receivers stderr 24,
     output 20, text 6, chain 5; 8 are predicate
     contains, bare or predicates::str::-qualified,
     resolved to their .stdout/.stderr channel).
   - Lines 14 in 9, Starts_with 12 in 7 (9
     literal, 4 negated -- TMUX/ZELLIJ env-key
     filters and the terminal-query byte-literal
     prefixes in feed), Push_str 11 in 5 (10
     dynamic, 7 of them the from_utf8_lossy
     output-accumulation idiom), To_string_lossy
     11 in 10, Replace 10 in 3 (6 literal pairs,
     incl. the daemon snapshot normalizations
     and the credential-store file=>ephemeral
     rewrite), Split 8 in 2 (split_once 5,
     split_whitespace 2, split 1 on a NUL-byte
     closure), Strip_prefix 7 in 2 (worktree
     x5, elevated-, pid=), Trim 6 in 6,
     Ends_with 3 in 3, all literal.
   - 148 literal arguments (129 distinct, 20
     newline-bearing config templates, 5 carrying
     an ESC byte, 2 non-ASCII snapshot
     normalizations, none empty or tab-bearing)
     against 37 dynamic arguments (contains 20,
     push_str 10, replace 4, starts_with 3).
     Receivers in all: chain 52, literal 37,
     output 30, stderr 24, line 11, text 7,
     stdout 6, context 5.  10 helpers both format
     and test contains-family, 11 both format and
     to_string, 24 test contains-family at all.
   - Outside the taxonomy, counted here: as_str
     27 in 11, clone 28 in 13, join 192 in 41
     (path joins, round 28 filesystem surface),
     String::from_utf8 48 in 26, len 20 in 10,
     is_empty 17 in 8, into_owned 10 in 9,
     chars 7 in 3, eprintln! 7 in 6, to_owned 5,
     to_str 4, parse 3 in 2, repeat 3,
     writeln! 2, concat! 1; zero census
     strip_suffix, trim_start/trim_end,
     to_lowercase/to_uppercase, println!/print!,
     write!.

   Recheck of round 6 against this extractor
   (registered, round 6 not rewritten): its 301
   literal entries and 71 dynamic counts reproduce
   in all 424 cases except 2 char-literal
   arguments -- starts_with('Z') on the ps stat
   column and starts_with('{') on stdout -- which
   round 6 counted dynamic and this taxonomy
   counts literal (303 literal + 69 dynamic here);
   receiver and negation agree everywhere once
   chain/expr naming is normalized.  No
   production deviation found this round (the
   negated/literal expected-output strings spot-
   checked against production wording match).
   Goldens cross-check the row set against the
   round-20 Helper_fn registry and the round-32
   rows (exact set and order equality on
   file/name/line, async agreement), pin every
   aggregate and per-domain split, the literal
   shapes, overlaps and detail shapes.  Nothing
   here runs a test; live replay of the 424 stays
   with the differential loop.

   Reuse: ococ has no codex live-test surface;
   nothing carried verbatim per lion criterion, no
   link to ocaml_opencode_lib.  New-write share:
   100% (helper text data is upstream semantics
   copied 1:1; secret-shaped wording is flag/key
   names and redaction markers only, no fixture
   credential values). *)

type helper_text_kind =
  | Format
  | Contains
  | Starts_with
  | Ends_with
  | Lines
  | Trim
  | Split
  | Replace
  | Strip_prefix
  | Push_str
  | To_string
  | To_string_lossy

type helper_text_domain =
  | Doctor_helper
  | Integration_helper
  | Exec_helper
  | Support_helper

type live_helper_text_case = {
  ht_file : string;
  ht_name : string;
  ht_line : int;
  ht_async : bool;
  ht_entries :
    (helper_text_kind * bool * bool * string * string
     * int)
    list;
      (* kind, negated, literal-argument, receiver,
         verbatim argument or detail, extra
         format-argument count, in body order *)
}

let ht file name line async_ entries =
  {
    ht_file = file;
    ht_name = name;
    ht_line = line;
    ht_async = async_;
    ht_entries = entries;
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

let live_helper_text_cases =
  [

    (* cli/tests/app_server.rs *)
    ht "cli/tests/app_server.rs" "codex_command" 14 false
      [];

    (* cli/tests/app_server_daemon/package.rs *)
    ht "cli/tests/app_server_daemon/package.rs" "packaged_daemon_launch" 21 false
      [(Format, false, true, "", "{}-{}", 2); (Contains, false, true, "stderr", "Installing daemon from CLI version", 0); (Contains, false, true, "stderr", "rerun with --yes", 0)];

    (* cli/tests/app_server_daemon/support.rs *)
    ht "cli/tests/app_server_daemon/support.rs" "new" 24 false
      [(Format, false, true, "", "{}-apple-darwin", 1); (Format, false, true, "", "{}-unknown-linux-musl", 1); (Format, false, true, "", "0.0.0-{target}", 0)];
    ht "cli/tests/app_server_daemon/support.rs" "command" 75 false
      [];
    ht "cli/tests/app_server_daemon/support.rs" "lifecycle" 81 false
      [];
    ht "cli/tests/app_server_daemon/support.rs" "pid" 94 false
      [(Format, false, true, "", "failed to read {name}", 0)];
    ht "cli/tests/app_server_daemon/support.rs" "drop" 104 false
      [];
    ht "cli/tests/app_server_daemon/support.rs" "signal" 116 false
      [];
    ht "cli/tests/app_server_daemon/support.rs" "wait_for_exit" 126 false
      [(To_string, false, false, "pid", "", 0); (Trim, false, false, "state", "", 0); (Starts_with, false, true, "chain", "Z", 0)];

    (* cli/tests/app_server_daemon_windows.rs *)
    ht "cli/tests/app_server_daemon_windows.rs" "drop" 56 false
      [];

    (* cli/tests/cloud_config.rs *)
    ht "cli/tests/cloud_config.rs" "for_backend" 59 true
      [(Format, false, true, "", "{}/backend-api", 1); (Format, false, true, "", "cli_auth_credentials_store = \"file\"\nchatgpt_base_url = \"{chatgpt_base_url}\"\n", 0); (Format, false, true, "", "{}/mcp", 1)];
    ht "cli/tests/cloud_config.rs" "new" 105 true
      [(Format, false, true, "", "mcp_oauth_credentials_store = \"file\"\n\n[mcp_servers.{MANAGED_SERVER_NAME}]\nurl = \"{mcp_url}\"\nauth = \"oauth\"\nscopes = [\"{MANAGED_SCOPE}\"]\n\n[mcp_servers.{MANAGED_SERVER_NAME}.oauth]\nclient_id = \"{MANAGED_CLIENT_ID}\"\n\n[marketplaces.managed]\nsource_type = \"git\"\nsource = \"https://github.com/owner/repo.git\"\n", 0)];
    ht "cli/tests/cloud_config.rs" "command" 142 false
      [];
    ht "cli/tests/cloud_config.rs" "output" 160 true
      [];
    ht "cli/tests/cloud_config.rs" "assert_user_config_unchanged" 173 false
      [];
    ht "cli/tests/cloud_config.rs" "mock_startup_bundle" 475 true
      [];
    ht "cli/tests/cloud_config.rs" "successful_json" 535 true
      [];
    ht "cli/tests/cloud_config.rs" "check_registration" 764 true
      [(Format, false, true, "", "{}{config}\n", 1); (Contains, false, false, "stderr", "dynamic:expected_error", 0)];

    (* cli/tests/common/remote_exec.rs *)
    ht "cli/tests/common/remote_exec.rs" "start" 38 true
      [(Format, false, true, "", "unix://{}", 1); (To_string, false, false, "literal", "", 0); (To_string, false, false, "literal", "", 0)];
    ht "cli/tests/common/remote_exec.rs" "caller_command" 109 false
      [];

    (* cli/tests/daemon_startup.rs *)
    ht "cli/tests/daemon_startup.rs" "check_terminal_resume_procfs" 16 false
      [(Format, false, true, "", "/proc/{pid}", 0); (To_string, false, false, "literal", "", 0); (Format, false, true, "", "{key}={value}", 0); (Split, false, false, "environment", "split:dynamic:|byte| *byte == 0", 0)];
    ht "cli/tests/daemon_startup.rs" "daemon_startup" 241 true
      [(Starts_with, false, true, "command", "elevated", 0); (Starts_with, false, true, "command", "oss-custom-", 0); (Starts_with, false, true, "command", "mismatch-", 0); (Format, false, true, "", "{}\ncli_auth_credentials_store = \"file\"\nsuppress_unstable_features_warning = true\nanalytics.enabled = false\nwindows.sandbox = \"unelevated\"\ntui.disable_paste_burst = true\n{}\nnotice.model_migrations.\"gpt-5.6-terra\" = \"gpt-6-sol\"\n[projects.{}]\n{}\n", 5); (To_string, false, false, "literal", "", 0); (Format, false, true, "", "tui.status_line = [\"model\", \"thread-id\", \"thread-name\"]\nfeatures.daemon_auto_start = false\notel.metrics_exporter = \"none\"\ncheck_for_update_on_startup = false\nweb_search = \"disabled\"\nmodel_provider = \"local\"\nmodel_providers.local = {{ name = \"local\", base_url = \"{}/v1\", wire_api = \"responses\" }}", 2); (To_string, false, false, "literal", "", 0); (To_string, false, false, "literal", "", 0); (To_string, false, false, "literal", "", 0); (To_string, false, false, "chain", "", 0); (Format, false, true, "", "{}:{path}", 1); (To_string, false, false, "chain", "", 0); (To_string, false, false, "chain", "", 0); (Starts_with, true, true, "key", "TMUX", 0); (Starts_with, true, true, "key", "ZELLIJ", 0); (To_string, false, false, "literal", "", 0); (Strip_prefix, false, true, "command", "elevated-", 0); (Format, false, true, "", "rollout-2025-01-05T12-00-00-{thread_id}.jsonl", 0); (Format, false, true, "", "{metadata}\n{message}\n", 0); (Push_str, false, false, "output", "dynamic:&String::from_utf8_lossy(&bytes)", 0); (Contains, true, true, "output", "\027]7577;", 0); (Contains, false, false, "output", "dynamic:*query", 0); (Contains, false, true, "chain", "\027[?2026h", 0); (Contains, false, false, "text", "dynamic:ready", 0); (Contains, true, true, "initial_agents_screen", "n new", 0); (Split, false, false, "chain", "split_whitespace", 0); (Contains, true, true, "output", "\027[3J", 0); (Contains, false, true, "text", "Reconnecting", 0); (Contains, false, false, "text", "dynamic:expected", 0); (Split, false, false, "text", "split_once:dynamic:expected", 0); (Contains, false, false, "before", "dynamic:hint", 0); (Contains, true, true, "config", "trust_level", 0); (Format, false, true, "", "{initial_agents_screen}\n\n--- Start a task ---\n\n{}", 1); (Replace, false, false, "chain", "dynamic:&*workspace_path.to_string_lossy()|\"[WORKSPACE]\"", 0); (To_string_lossy, false, false, "workspace_path", "", 0); (Replace, false, false, "chain", "dynamic:&*home.path().to_string_lossy()|\"[CODEX_HOME]\"", 0); (To_string_lossy, false, false, "chain", "", 0); (Replace, false, true, "chain", "⌃g=>^g", 0); (Replace, false, true, "chain", "ctrl+g=>^g", 0); (Replace, false, true, "chain", "     tab/⇧tab filter=>tab/shift+tab filter", 0); (Lines, false, false, "transition", "", 0); (Contains, false, true, "text", "Cannotusethesharedbackgroundserver:Thissessionrequiresapi_key_model_discoverytobedisabled.", 0); (Contains, false, true, "text", "Server:Localbackgroundserver", 0); (Contains, false, true, "text", "Server:Localbackgroundserver", 0); (Split, false, false, "status", "split_whitespace", 0); (Format, false, true, "", "argv={argv}:cwd={cwd}", 0); (Split, false, true, "output", "split_once:\027]7577;", 0); (Split, false, true, "tail", "split_once:\027\\", 0); (Format, false, true, "", "{body}:{token}", 0); (Format, false, true, "", "{digest:x}", 0); (Split, false, true, "body", "split_once::time=", 0); (Strip_prefix, false, true, "owner", "pid=", 0); (Split, false, true, "time", "split_once::", 0); (Push_str, false, false, "output", "dynamic:&String::from_utf8_lossy(&bytes)", 0); (Lines, false, false, "contents", "", 0); (Contains, false, true, "line", "Running without the shared background server:", 0); (Trim, false, false, "warning", "", 0); (Format, false, true, "", "{command} timed out waiting for {}: {}", 2)];

    (* cli/tests/debug_clear_memories.rs *)
    ht "cli/tests/debug_clear_memories.rs" "codex_command" 9 false
      [];

    (* cli/tests/debug_models.rs *)
    ht "cli/tests/debug_models.rs" "codex_command" 6 false
      [];

    (* cli/tests/doctor_enterprise_network.rs *)
    ht "cli/tests/doctor_enterprise_network.rs" "local_provider" 24 true
      [(Format, false, true, "", "cli_auth_credentials_store = \"ephemeral\"\ncheck_for_update_on_startup = false\nmodel_provider = \"local\"\n[model_providers.local]\nname = \"local\"\nbase_url = \"{}/v1\"\nwire_api = \"responses\"\n", 1)];
    ht "cli/tests/doctor_enterprise_network.rs" "local_command" 46 false
      [];
    ht "cli/tests/doctor_enterprise_network.rs" "doctor_report" 454 false
      [];

    (* cli/tests/doctor_path_safety.rs *)
    ht "cli/tests/doctor_path_safety.rs" "new" 36 false
      [(Format, false, true, "", "codex{}", 1); (Format, false, true, "", "{name}.cmd", 0)];
    ht "cli/tests/doctor_path_safety.rs" "command" 118 false
      [];

    (* cli/tests/exec_server.rs *)
    ht "cli/tests/exec_server.rs" "codex_command" 64 false
      [];
    ht "cli/tests/exec_server.rs" "assert_pat_registry_reload" 219 true
      [(Format, false, true, "", "cli_auth_credentials_store = 'file'\nchatgpt_base_url = '{}/backend-api'\n", 2)];
    ht "cli/tests/exec_server.rs" "accept_parent_lifetime_websocket" 1041 true
      [];
    ht "cli/tests/exec_server.rs" "registered_parent_lifetime_executor_public_key" 1054 true
      [(Ends_with, false, true, "chain", "/register", 0)];
    ht "cli/tests/exec_server.rs" "proxy_parent_lifetime_relay" 1069 true
      [];
    ht "cli/tests/exec_server.rs" "send_json_line" 1241 true
      [];
    ht "cli/tests/exec_server.rs" "wait_for_response" 1300 true
      [];
    ht "cli/tests/exec_server.rs" "assert_metric_point" 1320 false
      [];

    (* cli/tests/features.rs *)
    ht "cli/tests/features.rs" "codex_command" 22 false
      [];

    (* cli/tests/login.rs *)
    ht "cli/tests/login.rs" "codex_command" 33 false
      [];
    ht "cli/tests/login.rs" "workload_identity_command" 39 false
      [];
    ht "cli/tests/login.rs" "write_file_auth_config" 51 false
      [];
    ht "cli/tests/login.rs" "read_auth_json" 59 false
      [];

    (* cli/tests/marketplace_add.rs *)
    ht "cli/tests/marketplace_add.rs" "codex_command" 11 false
      [];
    ht "cli/tests/marketplace_add.rs" "write_marketplace_source" 17 false
      [];

    (* cli/tests/marketplace_remove.rs *)
    ht "cli/tests/marketplace_remove.rs" "codex_command" 12 false
      [];
    ht "cli/tests/marketplace_remove.rs" "configured_marketplace_update" 18 false
      [];
    ht "cli/tests/marketplace_remove.rs" "write_installed_marketplace" 27 false
      [];

    (* cli/tests/marketplace_upgrade.rs *)
    ht "cli/tests/marketplace_upgrade.rs" "codex_command" 10 false
      [];

    (* cli/tests/mcp_add_remove.rs *)
    ht "cli/tests/mcp_add_remove.rs" "codex_command" 17 false
      [];

    (* cli/tests/mcp_list.rs *)
    ht "cli/tests/mcp_list.rs" "codex_command" 32 false
      [];
    ht "cli/tests/mcp_list.rs" "configure_http_oauth_server" 38 true
      [(To_string, false, false, "literal", "", 0); (Format, false, true, "", "url = \"{url}\"", 0)];

    (* cli/tests/mcp_login.rs *)
    ht "cli/tests/mcp_login.rs" "new" 41 true
      [];
    ht "cli/tests/mcp_login.rs" "with_scopes" 45 true
      [(Format, false, true, "", "{}/mcp", 1); (Format, false, true, "", "client_secret = \"{secret}\"\n", 0); (Format, false, true, "", "scopes = {scopes:?}\n", 0); (Format, false, true, "", "mcp_oauth_credentials_store = \"file\"\n[mcp_servers.manual]\nurl = \"{issuer}\"\n{saved_scopes}[mcp_servers.manual.oauth]\nclient_id = \"registered-client\"\n{saved_client_secret}", 0)];
    ht "cli/tests/mcp_login.rs" "mount_oauth" 75 true
      [(Format, false, true, "", "{}/authorize", 1); (Format, false, true, "", "{}/token", 1)];
    ht "cli/tests/mcp_login.rs" "mount_resource_metadata" 112 true
      [(Format, false, true, "", "Bearer resource_metadata=\"{}/resource-metadata\"", 1); (Push_str, false, true, "challenge", "format:, scope=\"{scope}\"", 0); (Format, false, true, "", ", scope=\"{scope}\"", 0)];
    ht "cli/tests/mcp_login.rs" "start" 136 true
      [(Format, false, true, "", "MCP login stderr: {stderr}", 0)];
    ht "cli/tests/mcp_login.rs" "read_authorization_url" 173 true
      [(Push_str, false, false, "transcript", "dynamic:&line", 0); (Starts_with, false, true, "line", "http://", 0); (Trim, false, false, "line", "", 0)];
    ht "cli/tests/mcp_login.rs" "callback" 201 false
      [];
    ht "cli/tests/mcp_login.rs" "finish" 212 true
      [];
    ht "cli/tests/mcp_login.rs" "assert_no_browser_exchanges_pasted_callback_and_saves_credentials" 332 true
      [(To_string, false, false, "authorization_url", "", 0); (Format, false, true, "", "{callback}\n", 0); (Contains, true, false, "stdout", "dynamic:client_secret", 0); (Contains, true, false, "stderr", "dynamic:client_secret", 0); (Replace, false, false, "stdout", "dynamic:&authorization_url|\"[AUTHORIZATION_URL]\"", 0); (Contains, false, true, "stderr", "Callback URL (input hidden): ", 0); (Contains, false, false, "chain", "dynamic:&verifier.len()", 0); (To_string, false, false, "literal", "", 0); (To_string, false, false, "literal", "", 0); (To_string, false, false, "literal", "", 0); (To_string, false, false, "literal", "", 0); (To_string, false, false, "literal", "", 0); (To_string, false, false, "literal", "", 0); (To_string, false, false, "literal", "", 0); (To_string, false, false, "literal", "", 0); (To_string, false, false, "literal", "", 0); (To_string, false, false, "client_secret", "", 0)];

    (* cli/tests/plugin_cli.rs *)
    ht "cli/tests/plugin_cli.rs" "marketplace_list_row" 38 false
      [(Format, false, true, "", "{marketplace_name:<width$}  {}", 2)];
    ht "cli/tests/plugin_cli.rs" "codex_command" 46 false
      [];
    ht "cli/tests/plugin_cli.rs" "codex_command_in" 53 false
      [];
    ht "cli/tests/plugin_cli.rs" "configured_local_marketplace" 59 false
      [];
    ht "cli/tests/plugin_cli.rs" "write_plugins_enabled_config" 68 false
      [];
    ht "cli/tests/plugin_cli.rs" "write_marketplace_source_with_manifest" 78 false
      [];
    ht "cli/tests/plugin_cli.rs" "write_marketplace_source" 99 false
      [];
    ht "cli/tests/plugin_cli.rs" "write_marketplace_source_with_explicit_empty_products" 117 false
      [];
    ht "cli/tests/plugin_cli.rs" "setup_local_marketplace" 138 false
      [(To_string_lossy, false, false, "chain", "", 0)];
    ht "cli/tests/plugin_cli.rs" "setup_unconfigured_local_marketplace" 152 false
      [];
    ht "cli/tests/plugin_cli.rs" "setup_local_marketplace_with_explicit_empty_products" 160 false
      [(To_string_lossy, false, false, "chain", "", 0)];
    ht "cli/tests/plugin_cli.rs" "setup_configured_marketplace_without_manifest" 174 false
      [(To_string_lossy, false, false, "chain", "", 0)];
    ht "cli/tests/plugin_cli.rs" "setup_configured_marketplace_with_malformed_manifest" 187 false
      [(To_string_lossy, false, false, "chain", "", 0)];
    ht "cli/tests/plugin_cli.rs" "setup_local_marketplace_with_implicit_system_roots" 209 false
      [(To_string, false, false, "chain", "", 0); (To_string, false, false, "chain", "", 0)];
    ht "cli/tests/plugin_cli.rs" "setup_custom_marketplace_under_implicit_system_root" 244 false
      [(To_string, false, false, "chain", "", 0)];
    ht "cli/tests/plugin_cli.rs" "remove_installed_plugin_config" 264 false
      [(Format, false, true, "", "[plugins.\"{plugin_key}\"]", 0); (Lines, false, false, "config", "", 0); (Starts_with, false, true, "line", "[", 0); (Format, false, true, "", "{}\n", 1)];
    ht "cli/tests/plugin_cli.rs" "setup_configured_local_marketplace_with_missing_source" 288 false
      [];
    ht "cli/tests/plugin_cli.rs" "setup_configured_local_marketplace_with_invalid_name" 302 false
      [];
    ht "cli/tests/plugin_cli.rs" "assert_configured_marketplace_snapshot_failure" 317 false
      [(Contains, false, true, "stderr", "failed to load configured marketplace snapshot(s):", 0); (Contains, false, true, "stderr", "`debug`", 0); (Contains, false, false, "stderr", "dynamic:source.display().to_string()", 0); (To_string, false, false, "chain", "", 0); (Contains, false, false, "stderr", "dynamic:detail", 0)];
    ht "cli/tests/plugin_cli.rs" "assert_marketplace_failure" 332 false
      [(Contains, false, true, "stderr", "failed to load marketplace(s):", 0); (Contains, false, true, "stderr", "format:`{marketplace_name}`", 0); (Format, false, true, "", "`{marketplace_name}`", 0); (Contains, false, false, "stderr", "dynamic:source.display().to_string()", 0); (To_string, false, false, "chain", "", 0); (Contains, false, false, "stderr", "dynamic:detail", 0)];
    ht "cli/tests/plugin_cli.rs" "assert_plugin_list_succeeds_when_stdout_closes_early" 654 true
      [(Format, false, true, "", "sample-{index:05}", 0); (To_string, false, false, "chain", "", 0); (Contains, true, true, "stderr", "panicked", 0)];
    ht "cli/tests/plugin_cli.rs" "sample_remote_plugin_bundle" 1194 false
      [];
    ht "cli/tests/plugin_cli.rs" "new" 1222 true
      [(Format, false, true, "", "cli_auth_credentials_store = 'file'\nchatgpt_base_url = '{}/backend-api'\n[features]\nplugins = true\nremote_plugin = true\n", 1); (Format, false, true, "", "{}/bundle.tar.gz", 1)];
    ht "cli/tests/plugin_cli.rs" "write_local_curated_marketplace" 1262 false
      [(To_string, false, false, "manifest", "", 0); (To_string, false, false, "manifest", "", 0)];
    ht "cli/tests/plugin_cli.rs" "run" 1295 true
      [];
    ht "cli/tests/plugin_cli.rs" "success" 1309 true
      [];
    ht "cli/tests/plugin_cli.rs" "expected_remote_installation" 1320 false
      [];

    (* cli/tests/queue.rs *)
    ht "cli/tests/queue.rs" "socket_test_home" 31 false
      [];
    ht "cli/tests/queue.rs" "respond_to_queue_request" 40 true
      [(To_string, false, false, "initialized_response", "", 0); (To_string, false, false, "result", "", 0); (To_string, false, false, "reply", "", 0)];
    ht "cli/tests/queue.rs" "run_remote_queue_command" 225 true
      [(Format, false, true, "", "ws://{}", 1)];
    ht "cli/tests/queue.rs" "wait_for_socket" 273 true
      [];
    ht "cli/tests/queue.rs" "assert_queue_rejects_daemon_bypass" 991 true
      [(Contains, false, true, "stderr", "embedded app server while a local app-server daemon is running", 0)];

    (* cli/tests/rollout_trace.rs *)
    ht "cli/tests/rollout_trace.rs" "reduce_with_recording_binary" 333 true
      [];

    (* cli/tests/sandbox_cloud_config.rs *)
    ht "cli/tests/sandbox_cloud_config.rs" "run_cloud_sandbox" 253 true
      [(Starts_with, false, true, "stdout", "codex", 0)];
    ht "cli/tests/sandbox_cloud_config.rs" "run_cloud_sandbox_command" 271 true
      [(Format, false, true, "", "{}/backend-api", 1); (Format, false, true, "", "cli_auth_credentials_store = \"file\"\nchatgpt_base_url = \"{chatgpt_base_url}\"\n", 1); (To_string, false, false, "literal", "", 0); (To_string, false, false, "literal", "", 0); (To_string, false, false, "literal", "", 0); (Format, false, true, "", "chatgpt_base_url=\"{chatgpt_base_url}\"", 0); (To_string, false, false, "chain", "", 0); (Contains, false, true, "stderr", "sandbox-exec: sandbox_apply: Operation not permitted", 0); (Contains, false, true, "stderr", "bwrap: Failed to make / slave: Permission denied", 0)];

    (* cli/tests/sandbox_network_proxy.rs *)
    ht "cli/tests/sandbox_network_proxy.rs" "sandbox_unavailable" 18 false
      [(Contains, false, true, "stderr", "bubblewrap is unavailable", 0); (Contains, false, true, "stderr", "bwrap: Failed to make / slave: Permission denied", 0); (Contains, false, true, "stderr", "sandbox-exec: sandbox_apply: Operation not permitted", 0); (Contains, false, true, "stderr", "sandbox_apply: Operation not permitted", 0)];

    (* cli/tests/sandbox_tty.rs *)
    ht "cli/tests/sandbox_tty.rs" "run_probe" 93 true
      [(Contains, false, true, "chain", "__ready__", 0); (Contains, false, true, "output", "__passed__", 0)];

    (* cli/tests/shared_sandbox_launcher.rs *)
    ht "cli/tests/shared_sandbox_launcher.rs" "sandbox_available" 29 false
      [(Contains, false, true, "stderr", "sandbox-exec: sandbox_apply: Operation not permitted", 0)];
    ht "cli/tests/shared_sandbox_launcher.rs" "sandbox_available" 46 false
      [(Contains, false, true, "stderr", "Operation not permitted", 0); (Contains, false, true, "stderr", "bwrap: Failed to make / slave: Permission denied", 0)];
    ht "cli/tests/shared_sandbox_launcher.rs" "spawn_launcher" 95 false
      [];
    ht "cli/tests/shared_sandbox_launcher.rs" "start_launcher" 111 true
      [(Lines, false, false, "chain", "", 0)];
    ht "cli/tests/shared_sandbox_launcher.rs" "next_event" 120 true
      [];
    ht "cli/tests/shared_sandbox_launcher.rs" "stop_launcher" 160 true
      [];

    (* cli/tests/update.rs *)
    ht "cli/tests/update.rs" "codex_command" 6 false
      [];

    (* cli/tests/worktree.rs *)
    ht "cli/tests/worktree.rs" "git" 20 false
      [(Trim, false, false, "stdout", "", 0)];
    ht "cli/tests/worktree.rs" "feed" 44 false
      [(Starts_with, true, false, "literal", "dynamic:&self.0", 0); (Starts_with, true, false, "literal", "dynamic:&self.0", 0)];
    ht "cli/tests/worktree.rs" "rejected_start" 77 true
      [(Contains, false, false, "output", "dynamic:expected", 0); (Contains, false, false, "output", "dynamic:expected", 0); (Push_str, false, false, "output", "dynamic:&String::from_utf8_lossy(&bytes)", 0); (Format, false, true, "", "rejection timed out: {output}", 0)];
    ht "cli/tests/worktree.rs" "worktree_start_and_fork" 151 true
      [(Format, false, true, "", "\ncli_auth_credentials_store = \"file\"\nchatgpt_base_url = \"{}/source/backend-api\"\nanalytics.enabled = false\ncheck_for_update_on_startup = false\nfeatures.daemon_auto_start = {}\nfeatures.mcp_oauth_refresh_coordination = true\nmodel_provider = \"local\"\nmodel = \"test-model\"\nweb_search = \"disabled\"\nsandbox_mode = \"workspace-write\"\nwindows.sandbox = \"unelevated\"\ntui.disable_paste_burst = true\n[otel]\nmetrics_exporter = \"none\"\n[model_providers.local]\nname = \"local test\"\nbase_url = \"{}/v1\"\nwire_api = \"responses\"\n[projects.{}]\ntrust_level = \"trusted\"\n[projects.{}]\ntrust_level = \"trusted\"\n", 5); (To_string, false, false, "chain", "", 0); (To_string, false, false, "chain", "", 0); (Lines, false, false, "checkouts", "", 0); (Strip_prefix, false, true, "line", "worktree ", 0); (Starts_with, false, false, "chain", "dynamic:&observed_pool", 0); (Contains, true, false, "observed_previous", "dynamic:&path.to_string()", 0); (To_string, false, false, "path", "", 0); (To_string, false, false, "chain", "", 0); (To_string, false, false, "chain", "", 0); (Format, false, true, "", "otel.metrics_exporter={{otlp-http={{endpoint=\"{}/metrics\",protocol=\"json\"}}}}", 1); (To_string, false, false, "chain", "", 0); (Contains, false, true, "output", "db-backups", 0); (Format, false, true, "", "projects={{{}={{trust_level=\"untrusted\"}}}}", 1); (To_string, false, false, "chain", "", 0); (Push_str, false, false, "output", "dynamic:&text", 0); (Contains, false, true, "output", "API key login is required", 0); (Contains, false, true, "output", "Do not use --force.", 0); (Contains, false, true, "output", "API key login is required", 0); (Contains, false, true, "output", "The checkout was kept", 0); (Push_str, false, false, "output", "dynamic:&String::from_utf8_lossy(&bytes)", 0); (Contains, true, true, "output", "Local background server", 0); (Push_str, false, false, "output", "dynamic:&String::from_utf8_lossy(&bytes)", 0); (Format, false, true, "", "daemon status timed out: {output}", 0); (Push_str, false, false, "output", "dynamic:&String::from_utf8_lossy(&bytes)", 0); (Format, false, true, "", "waiting for {reason} observation", 0); (Contains, true, true, "output", "Under-development features enabled:", 0); (Contains, true, false, "output", "dynamic:expected", 0); (Push_str, false, false, "output", "dynamic:&String::from_utf8_lossy(&bytes)", 0); (Format, false, true, "", "waiting for {expected}: {output}", 0); (Push_str, false, false, "output", "dynamic:&String::from_utf8_lossy(&bytes)", 0); (Contains, false, true, "output", "start the Windows daemon from a non-elevated terminal", 0); (Contains, true, true, "output", "The checkout was kept", 0); (Format, false, true, "", "startup timed out: {}", 1); (Format, false, true, "", "startup output: {}", 1); (Format, false, true, "", "rename output: {}", 1); (Format, false, true, "", "{checkout}/.codex", 0); (Replace, false, true, "chain", "\\=>/", 0); (Replace, false, true, "context", "\\=>/", 0); (Contains, false, false, "chain", "dynamic:&expected", 0); (Contains, false, true, "context", "committed destination instructions", 0); (Contains, true, true, "context", "uncommitted launcher instructions", 0); (Contains, false, false, "context", "dynamic:&launcher.join(\"extra\").display().to_string()", 0); (To_string, false, false, "chain", "", 0); (Contains, false, true, "context", "managed cloud instructions", 0); (To_string_lossy, false, false, "launcher", "", 0); (Replace, false, true, "launcher_config", "cli_auth_credentials_store = \"file\"=>cli_auth_credentials_store = \"ephemeral\"", 0); (Format, false, true, "", "[projects.{}]\ntrust_level = \"untrusted\"\n", 1); (Format, false, true, "", "[projects.{}]\ntrust_level = \"untrusted\"\n", 1); (To_string, false, false, "chain", "", 0); (Contains, false, true, "paths", "/source/backend-api/wham/config/bundle", 0); (Contains, true, true, "paths", "/v1/responses", 0); (Lines, false, false, "after", "", 0); (Strip_prefix, false, true, "line", "worktree ", 0); (Lines, false, false, "before", "", 0); (Strip_prefix, false, true, "line", "worktree ", 0); (Contains, false, true, "output", "The checkout was kept", 0); (To_string, false, false, "chain", "", 0); (Lines, false, false, "after", "", 0); (Strip_prefix, false, true, "line", "worktree ", 0); (Lines, false, false, "before", "", 0); (Strip_prefix, false, true, "line", "worktree ", 0); (Contains, false, true, "output", "format:{:?}", 1); (Format, false, true, "", "{:?}", 1); (Replace, false, false, "retained", "dynamic:'/'|std::path::MAIN_SEPARATOR_STR", 0); (Contains, false, true, "output", "The checkout was kept", 0); (Contains, false, true, "output", "worktree remove <checkout-path>", 0)];
    ht "cli/tests/worktree.rs" "drop" 279 false
      [];

    (* exec/tests/event_processor_with_json_output.rs *)
    ht "exec/tests/event_processor_with_json_output.rs" "final_answer_events" 1596 false
      [(To_string, false, false, "id", "", 0); (To_string, false, false, "literal", "", 0)];
    ht "exec/tests/event_processor_with_json_output.rs" "check_streamed_final_message" 1831 false
      [(To_string, false, false, "literal", "", 0); (To_string, false, false, "literal", "", 0); (To_string, false, false, "literal", "", 0); (To_string, false, false, "literal", "", 0); (To_string, false, false, "literal", "", 0); (To_string, false, false, "literal", "", 0)];

    (* exec/tests/suite/approval_policy.rs *)
    ht "exec/tests/suite/approval_policy.rs" "run_exec_with_config" 7 true
      [];
    ht "exec/tests/suite/approval_policy.rs" "run_exec_with_auto_review_config" 34 true
      [];

    (* exec/tests/suite/completion_backfill_tests.rs *)
    ht "exec/tests/suite/completion_backfill_tests.rs" "body_contains" 17 false
      [(Contains, false, false, "body", "dynamic:text", 0)];

    (* exec/tests/suite/daybreak.rs *)
    ht "exec/tests/suite/daybreak.rs" "started_thread" 9 false
      [(Lines, false, false, "stdout", "", 0)];
    ht "exec/tests/suite/daybreak.rs" "configured_daybreak_exec" 225 true
      [(Format, false, true, "", "cli_auth_credentials_store = 'file'\nchatgpt_base_url = '{}/backend-api'\nmodel_catalog_json = '{}'\nmodel = 'gpt-test'\ndaybreak = true\nfeatures.cli_daybreak = true\n", 2)];

    (* exec/tests/suite/ephemeral.rs *)
    ht "exec/tests/suite/ephemeral.rs" "exec_sse_response" 10 false
      [];
    ht "exec/tests/suite/ephemeral.rs" "session_rollout_count" 18 false
      [(To_string_lossy, false, false, "chain", "", 0); (Ends_with, false, true, "chain", ".jsonl", 0)];

    (* exec/tests/suite/resume.rs *)
    ht "exec/tests/suite/resume.rs" "find_session_file_containing_marker" 20 false
      [(To_string_lossy, false, false, "chain", "", 0); (Ends_with, false, true, "chain", ".jsonl", 0); (Lines, false, false, "content", "", 0); (Trim, false, false, "line", "", 0); (Contains, false, false, "chain", "dynamic:marker", 0)];
    ht "exec/tests/suite/resume.rs" "extract_conversation_id" 68 false
      [(Lines, false, false, "content", "", 0); (To_string, false, false, "chain", "", 0)];
    ht "exec/tests/suite/resume.rs" "last_user_image_count" 80 false
      [(Lines, false, false, "content", "", 0); (Trim, false, false, "line", "", 0)];
    ht "exec/tests/suite/resume.rs" "exec_sse_response" 113 false
      [(Format, false, true, "", "resp-exec-{index}", 0); (Format, false, true, "", "msg-exec-{index}", 0)];
    ht "exec/tests/suite/resume.rs" "mount_exec_responses" 123 true
      [];

    (* exec/tests/suite/sandbox.rs *)
    ht "exec/tests/suite/sandbox.rs" "spawn_command_under_sandbox" 15 true
      [(To_string, false, false, "err", "", 0); (To_string, false, false, "err", "", 0)];
    ht "exec/tests/suite/sandbox.rs" "linux_sandbox_test_env" 101 true
      [];
    ht "exec/tests/suite/sandbox.rs" "can_apply_linux_sandbox_policy" 124 true
      [(To_string, false, false, "literal", "", 0)];
    ht "exec/tests/suite/sandbox.rs" "unix_sock_body" 419 false
      [];
    ht "exec/tests/suite/sandbox.rs" "run_code_under_sandbox" 505 true
      [(To_string_lossy, false, false, "exe", "", 0)];

    (* exec/tests/suite/seatbelt.rs *)
    ht "exec/tests/suite/seatbelt.rs" "workspace_fixture" 122 false
      [];
    ht "exec/tests/suite/seatbelt.rs" "permission_profile" 133 false
      [];
    ht "exec/tests/suite/seatbelt.rs" "denied_glob_profile" 154 false
      [];
    ht "exec/tests/suite/seatbelt.rs" "run_sandboxed_command" 164 true
      [];
    ht "exec/tests/suite/seatbelt.rs" "run_path_command" 184 true
      [(To_string, false, false, "executable", "", 0); (To_string, false, false, "chain", "", 0)];
    ht "exec/tests/suite/seatbelt.rs" "assert_denied_read" 198 true
      [];
    ht "exec/tests/suite/seatbelt.rs" "assert_file_contents" 212 false
      [];
    ht "exec/tests/suite/seatbelt.rs" "run_shell_command" 216 true
      [(To_string, false, false, "literal", "", 0); (To_string, false, false, "literal", "", 0); (To_string, false, false, "script", "", 0); (To_string, false, false, "literal", "", 0); (To_string, false, false, "chain", "", 0)];
    ht "exec/tests/suite/seatbelt.rs" "run_after_policy_applied" 236 true
      [(To_string_lossy, false, false, "chain", "", 0); (Format, false, true, "", "{label}.ready.txt", 0); (Format, false, true, "", "{label}.proceed.txt", 0); (Format, false, true, "", "printf ready > \"$2\"; while [ ! -e \"$3\" ]; do /bin/sleep 0.01; done; {operation}", 0); (To_string, false, false, "literal", "", 0); (To_string, false, false, "literal", "", 0); (To_string, false, false, "literal", "", 0); (To_string, false, false, "chain", "", 0); (To_string, false, false, "chain", "", 0); (To_string, false, false, "chain", "", 0)];

    (* exec/tests/suite/server_error_exit.rs *)
    ht "exec/tests/suite/server_error_exit.rs" "command" 33 false
      [];
    ht "exec/tests/suite/server_error_exit.rs" "check_sigterm_cleanup" 102 true
      [(Format, false, true, "", "exec > ready; sleep 60 & printf .; wait # {padding}", 0); (To_string, false, false, "args", "", 0); (To_string, false, false, "chain", "", 0)];

    (* exec/tests/suite/worktree.rs *)
    ht "exec/tests/suite/worktree.rs" "git" 24 false
      [];
    ht "exec/tests/suite/worktree.rs" "started_thread" 43 false
      [(Lines, false, false, "stdout", "", 0)];

  ]

let live_helper_text_case_count =
  List.length live_helper_text_cases

let key file name line =
  file ^ "\t" ^ name ^ "\t" ^ string_of_int line

let row_keys =
  List.sort String.compare
    (List.map
       (fun c -> key c.ht_file c.ht_name c.ht_line)
       live_helper_text_cases)

let all_entries =
  List.concat_map (fun c -> c.ht_entries)
    live_helper_text_cases

let kind_count kind =
  List.length
    (List.filter (fun (k, _, _, _, _, _) -> k = kind)
       all_entries)

let kind_cases kind =
  List.length
    (List.filter
       (fun c ->
         List.exists (fun (k, _, _, _, _, _) -> k = kind)
           c.ht_entries)
       live_helper_text_cases)

let negated_count kind =
  List.length
    (List.filter
       (fun (k, n, _, _, _, _) -> k = kind && n)
       all_entries)

let literal_count kind =
  List.length
    (List.filter
       (fun (k, _, l, _, _, _) -> k = kind && l)
       all_entries)

let extra_sum kind =
  List.fold_left
    (fun acc (k, _, _, _, _, x) ->
      acc + if k = kind then x else 0)
    0 all_entries

let receiver_count receiver =
  List.length
    (List.filter
       (fun (_, _, _, r, _, _) -> r = receiver)
       all_entries)

let detail_count kind detail =
  List.length
    (List.filter
       (fun (k, _, _, _, d, _) -> k = kind && d = detail)
       all_entries)

let has_prefix prefix s =
  let n = String.length prefix in
  String.length s >= n && String.sub s 0 n = prefix

let prefix_count kind prefix =
  List.length
    (List.filter
       (fun (k, _, _, _, d, _) ->
         k = kind && has_prefix prefix d)
       all_entries)

let contains_char ch s =
  let rec go i =
    i < String.length s && (s.[i] = ch || go (i + 1))
  in
  go 0

let literal_details =
  List.filter_map
    (fun (_, _, l, _, d, _) -> if l then Some d else None)
    all_entries

let distinct strings =
  List.length (List.sort_uniq String.compare strings)

let cases_with_any kinds =
  List.length
    (List.filter
       (fun c ->
         List.exists
           (fun (k, _, _, _, _, _) -> List.mem k kinds)
           c.ht_entries)
       live_helper_text_cases)

let cases_with_both kinds1 kinds2 =
  List.length
    (List.filter
       (fun c ->
         List.exists
           (fun (k, _, _, _, _, _) -> List.mem k kinds1)
           c.ht_entries
         && List.exists
              (fun (k, _, _, _, _, _) -> List.mem k kinds2)
              c.ht_entries)
       live_helper_text_cases)

let contains_family = [ Contains; Starts_with; Ends_with ]

let domain_entries domain =
  List.fold_left
    (fun acc c ->
      acc
      + if domain_of_file c.ht_file = domain then
          List.length c.ht_entries
        else 0)
    0 live_helper_text_cases

let domain_cases domain =
  List.length
    (List.filter
       (fun c ->
         domain_of_file c.ht_file = domain
         && c.ht_entries <> [])
       live_helper_text_cases)

let domain_rows domain =
  List.length
    (List.filter
       (fun c -> domain_of_file c.ht_file = domain)
       live_helper_text_cases)

let live_helper_text_goldens_check () =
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
  let round32_keys =
    List.sort String.compare
      (List.map
         (fun c ->
           let open
             Codex_cli_live_test_helper_assertion_failure_surface
           in
           key c.ha_file c.ha_name c.ha_line)
         Codex_cli_live_test_helper_assertion_failure_surface
         .live_helper_assertion_cases)
  in
  [
    ( "141 helper rows, set equals round-20 Helper_fn \
       registry and round-32 rows",
      live_helper_text_case_count = 141
      && row_keys = registry_keys
      && row_keys = round32_keys );
    ( "row order and async flags agree with round 32, \
       55 async",
      List.length
        (List.filter (fun c -> c.ht_async)
           live_helper_text_cases)
      = 55
      && List.for_all2
           (fun c d ->
             let open
               Codex_cli_live_test_helper_assertion_failure_surface
             in
             c.ht_file = d.ha_file && c.ht_name = d.ha_name
             && c.ht_line = d.ha_line
             && c.ht_async = d.ha_async)
           live_helper_text_cases
           Codex_cli_live_test_helper_assertion_failure_surface
           .live_helper_assertion_cases );
    ( "296 entries in 66 helpers, 75 without",
      List.length all_entries = 296
      && List.length
           (List.filter
              (fun c -> c.ht_entries <> [])
              live_helper_text_cases)
         = 66
      && List.length
           (List.filter
              (fun c -> c.ht_entries = [])
              live_helper_text_cases)
         = 75 );
    ( "async-led: 34 of 55 async, 32 of 86 sync carry \
       entries",
      List.length
        (List.filter
           (fun c -> c.ht_async && c.ht_entries <> [])
           live_helper_text_cases)
      = 34
      && List.length
           (List.filter
              (fun c ->
                (not c.ht_async) && c.ht_entries <> [])
              live_helper_text_cases)
         = 32 );
    ( "234 integration, 49 exec, 10 support, 3 doctor \
       entries",
      domain_entries Integration_helper = 234
      && domain_entries Exec_helper = 49
      && domain_entries Support_helper = 10
      && domain_entries Doctor_helper = 3 );
    ( "95/32/9/5 rows, 42/18/4/2 helpers with entries \
       by domain",
      domain_rows Integration_helper = 95
      && domain_rows Exec_helper = 32
      && domain_rows Support_helper = 9
      && domain_rows Doctor_helper = 5
      && domain_cases Integration_helper = 42
      && domain_cases Exec_helper = 18
      && domain_cases Support_helper = 4
      && domain_cases Doctor_helper = 2 );
    ( "39 files define helpers, 26 carry entries",
      distinct
        (List.map (fun c -> c.ht_file)
           live_helper_text_cases)
      = 39
      && distinct
           (List.filter_map
              (fun c ->
                if c.ht_entries <> [] then Some c.ht_file
                else None)
              live_helper_text_cases)
         = 26 );
    ( "max 67 entries in one helper, three scenario \
       helpers hold 142",
      List.fold_left
        (fun acc c -> max acc (List.length c.ht_entries))
        0 live_helper_text_cases
      = 67
      && List.fold_left
           (fun acc c ->
             acc
             + if
                 c.ht_name = "worktree_start_and_fork"
                 || c.ht_name = "daemon_startup"
                 || c.ht_name
                    = "assert_no_browser_exchanges_pasted_callback_and_saves_credentials"
               then List.length c.ht_entries
               else 0)
           0 live_helper_text_cases
         = 142 );
    ( "To_string 76 in 24, literal receiver 35, chain \
       26",
      kind_count To_string = 76
      && kind_cases To_string = 24
      && List.length
           (List.filter
              (fun (k, _, _, r, _, _) ->
                k = To_string && r = "literal")
              all_entries)
         = 35
      && List.length
           (List.filter
              (fun (k, _, _, r, _, _) ->
                k = To_string && r = "chain")
              all_entries)
         = 26 );
    ( "Format 70 in 31, all literal, 50 extra args, \
       66 distinct templates",
      kind_count Format = 70 && kind_cases Format = 31
      && literal_count Format = 70
      && extra_sum Format = 50
      && distinct
           (List.filter_map
              (fun (k, _, _, _, d, _) ->
                if k = Format then Some d else None)
              all_entries)
         = 66
      && receiver_count "" = 70 );
    ( "every format template carries a capture, \
       longest 581",
      List.for_all
        (fun (k, _, _, _, d, _) ->
          k <> Format || contains_char '{' d)
        all_entries
      && List.fold_left
           (fun acc (k, _, _, _, d, _) ->
             if k = Format then max acc (String.length d)
             else acc)
           0 all_entries
         = 581 );
    ( "Contains 68 in 17, 48 literal, 14 negated",
      kind_count Contains = 68
      && kind_cases Contains = 17
      && literal_count Contains = 48
      && negated_count Contains = 14 );
    ( "contains receivers stderr 24, output 20, text \
       6, chain 5",
      List.length
        (List.filter
           (fun (k, _, _, r, _, _) ->
             k = Contains && r = "stderr")
           all_entries)
      = 24
      && List.length
           (List.filter
              (fun (k, _, _, r, _, _) ->
                k = Contains && r = "output")
              all_entries)
         = 20
      && List.length
           (List.filter
              (fun (k, _, _, r, _, _) ->
                k = Contains && r = "text")
              all_entries)
         = 6
      && List.length
           (List.filter
              (fun (k, _, _, r, _, _) ->
                k = Contains && r = "chain")
              all_entries)
         = 5 );
    ( "Starts_with 12 in 7 (9 literal, 4 negated), \
       Ends_with 3 in 3 all literal",
      kind_count Starts_with = 12
      && kind_cases Starts_with = 7
      && literal_count Starts_with = 9
      && negated_count Starts_with = 4
      && kind_count Ends_with = 3
      && kind_cases Ends_with = 3
      && literal_count Ends_with = 3 );
    ( "Lines 14 in 9, Trim 6 in 6, none negated",
      kind_count Lines = 14 && kind_cases Lines = 9
      && kind_count Trim = 6 && kind_cases Trim = 6
      && negated_count Lines = 0
      && negated_count Trim = 0 );
    ( "Split 8 in 2: split_once 5, split_whitespace \
       2, split 1",
      kind_count Split = 8 && kind_cases Split = 2
      && prefix_count Split "split_once" = 5
      && detail_count Split "split_whitespace" = 2
      && prefix_count Split "split:" = 1
      && literal_count Split = 4 );
    ( "Strip_prefix 7 in 2 all literal, worktree \
       prefix 5",
      kind_count Strip_prefix = 7
      && kind_cases Strip_prefix = 2
      && literal_count Strip_prefix = 7
      && detail_count Strip_prefix "worktree " = 5 );
    ( "Replace 10 in 3, 6 literal pairs; Push_str 11 \
       in 5, 1 literal",
      kind_count Replace = 10 && kind_cases Replace = 3
      && literal_count Replace = 6
      && kind_count Push_str = 11
      && kind_cases Push_str = 5
      && literal_count Push_str = 1 );
    ( "To_string_lossy 11 in 10",
      kind_count To_string_lossy = 11
      && kind_cases To_string_lossy = 10 );
    ( "148 literal arguments, 129 distinct, none \
       empty or tab-bearing",
      List.length literal_details = 148
      && distinct literal_details = 129
      && List.for_all
           (fun d -> d <> "" && not (contains_char '\t' d))
           literal_details );
    ( "20 newline-bearing, 5 ESC-bearing literals",
      List.length
        (List.filter (contains_char '\n') literal_details)
      = 20
      && List.length
           (List.filter (contains_char '\027')
              literal_details)
         = 5 );
    ( "37 dynamic arguments: contains 20, push_str \
       10, replace 4, starts_with 3",
      prefix_count Contains "dynamic:" = 20
      && prefix_count Push_str "dynamic:" = 10
      && prefix_count Replace "dynamic:" = 4
      && prefix_count Starts_with "dynamic:" = 3 );
    ( "18 negated entries, all contains-family",
      negated_count Contains + negated_count Starts_with
      + negated_count Ends_with
      = 18
      && List.for_all
           (fun (k, n, _, _, _, _) ->
             (not n) || List.mem k contains_family)
           all_entries );
    ( "receivers chain 52, literal 37, output 30, \
       stderr 24, line 11, stdout 6",
      receiver_count "chain" = 52
      && receiver_count "literal" = 37
      && receiver_count "output" = 30
      && receiver_count "stderr" = 24
      && receiver_count "line" = 11
      && receiver_count "stdout" = 6 );
    ( "10 helpers format and test, 11 format and \
       to_string, 24 test contains-family",
      cases_with_both [ Format ] contains_family = 10
      && cases_with_both [ Format ] [ To_string ] = 11
      && cases_with_any contains_family = 24 );
    ( "kind counts sum to 296",
      kind_count Format + kind_count Contains
      + kind_count Starts_with + kind_count Ends_with
      + kind_count Lines + kind_count Trim
      + kind_count Split + kind_count Replace
      + kind_count Strip_prefix + kind_count Push_str
      + kind_count To_string + kind_count To_string_lossy
      = 296 );
  ]
