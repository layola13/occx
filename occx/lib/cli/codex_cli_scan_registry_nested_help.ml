(* Cli round-19 differential scan registry expansion
   (2026-12-23, no-network/no-debug; hard rule to
   2026-12-24 07:36 CST).

   Rounds 17+18 registered 112 surfaces (55 + 57): root
   and per-arm --help, clap errors, dispatch guards,
   subcommand outputs, integration tests, snapshot
   goldens, root wiring.  This round adds 64 more,
   without executing any comparison (hard rule; the
   differential loop runs them after 2026-12-24 07:36
   CST):

   - nested-help (45): --help byte-compare for every
     nested subcommand below the round-18 arm level --
     login status, sandbox uninstall, debug (6 incl.
     app-server send-message-v2), app-server (14 incl.
     daemon + its 9 verbs), features (3), mcp (6),
     plugin (8 incl. marketplace + its 4 verbs),
     remote-control (3), exec resume/fork/review (3).
     With rounds 17/18 this closes the help tree: root,
     29 arms, 45 nested nodes.
   - exec-tests (8): exec/tests replay surfaces from
     codex_cli_exec_integration_tests (136 tests; seatbelt
     macos-only registered not-executable on Linux).
   - manifests (4): Cargo target/dependency tables and
     BUILD.bazel rules from codex_cli_crate_manifests.
   - build-bench (2): cli/build.rs directive list and
     the Bazel-only codex-help e2e benchmark shape.
   - unit-tests (1): src unit-test replay (447 tests)
     from codex_cli_src_unit_tests.
   - env-surface (4): env inventory, dotenv filter,
     proxy both-cases rows, credential classification
     from codex_cli_env_surface.

   Oracle identity and version-skew masking are the
   round-17 rules (oracle codex-cli 0.164.0-alpha.9,
   upstream baseline 52baeae; spec follows upstream).

   Reuse: in-library Codex_cli_scan_registry entry type
   and method names, Codex_cli_scan_registry_help_snapshots cumulative
   list; ococ has no oracle registry, nothing carried
   verbatim per lion criterion; no link to
   ocaml_opencode_lib.  New-write share: 100%. *)

module S = Codex_cli_scan_registry
module Scan_help_snapshots = Codex_cli_scan_registry_help_snapshots

let scan_entries_nested_help =
  [
    S.entry "help-login-status" "nested-help" "cli/src/login.rs LoginCommand::status" "codex_cli_spec + codex_clap" S.Oracle_help "0, stdout" "oracle older; mask per round-17 rules";
    S.entry "help-sandbox-uninstall" "nested-help" "cli/src/main.rs SandboxCommand::uninstall" "codex_cli_spec + codex_clap" S.Oracle_help "0, stdout" "oracle older; mask per round-17 rules";
    S.entry "help-debug-models" "nested-help" "cli/src/main.rs DebugCommand::models" "codex_cli_spec + codex_clap" S.Oracle_help "0, stdout" "oracle older; mask per round-17 rules";
    S.entry "help-debug-app-server" "nested-help" "cli/src/main.rs DebugCommand::app-server" "codex_cli_spec + codex_clap" S.Oracle_help "0, stdout" "oracle older; mask per round-17 rules";
    S.entry "help-debug-app-server-send-message-v2" "nested-help" "cli/src/main.rs DebugAppServerCommand::send-message-v2" "codex_cli_spec + codex_clap" S.Oracle_help "0, stdout" "oracle older; mask per round-17 rules";
    S.entry "help-debug-prompt-input" "nested-help" "cli/src/main.rs DebugCommand::prompt-input" "codex_cli_spec + codex_clap" S.Oracle_help "0, stdout" "oracle older; mask per round-17 rules";
    S.entry "help-debug-trace-reduce" "nested-help" "cli/src/main.rs DebugCommand::trace-reduce" "codex_cli_spec + codex_clap" S.Oracle_help "0, stdout" "oracle older; mask per round-17 rules";
    S.entry "help-debug-clear-memories" "nested-help" "cli/src/main.rs DebugCommand::clear-memories" "codex_cli_spec + codex_clap" S.Oracle_help "0, stdout" "oracle older; mask per round-17 rules";
    S.entry "help-app-server-daemon" "nested-help" "cli/src/main.rs AppServerCommand::daemon" "codex_cli_spec + codex_clap" S.Oracle_help "0, stdout" "oracle older; mask per round-17 rules";
    S.entry "help-app-server-daemon-bootstrap" "nested-help" "cli/src/main.rs DaemonCommand::bootstrap" "codex_cli_spec + codex_clap" S.Oracle_help "0, stdout" "oracle older; mask per round-17 rules";
    S.entry "help-app-server-daemon-start" "nested-help" "cli/src/main.rs DaemonCommand::start" "codex_cli_spec + codex_clap" S.Oracle_help "0, stdout" "oracle older; mask per round-17 rules";
    S.entry "help-app-server-daemon-restart" "nested-help" "cli/src/main.rs DaemonCommand::restart" "codex_cli_spec + codex_clap" S.Oracle_help "0, stdout" "oracle older; mask per round-17 rules";
    S.entry "help-app-server-daemon-update" "nested-help" "cli/src/main.rs DaemonCommand::update" "codex_cli_spec + codex_clap" S.Oracle_help "0, stdout" "oracle older; mask per round-17 rules";
    S.entry "help-app-server-daemon-enable-remote-control" "nested-help" "cli/src/main.rs DaemonCommand::enable-remote-control" "codex_cli_spec + codex_clap" S.Oracle_help "0, stdout" "oracle older; mask per round-17 rules";
    S.entry "help-app-server-daemon-disable-remote-control" "nested-help" "cli/src/main.rs DaemonCommand::disable-remote-control" "codex_cli_spec + codex_clap" S.Oracle_help "0, stdout" "oracle older; mask per round-17 rules";
    S.entry "help-app-server-daemon-stop" "nested-help" "cli/src/main.rs DaemonCommand::stop" "codex_cli_spec + codex_clap" S.Oracle_help "0, stdout" "oracle older; mask per round-17 rules";
    S.entry "help-app-server-daemon-version" "nested-help" "cli/src/main.rs DaemonCommand::version" "codex_cli_spec + codex_clap" S.Oracle_help "0, stdout" "oracle older; mask per round-17 rules";
    S.entry "help-app-server-daemon-pid-update-loop" "nested-help" "cli/src/main.rs DaemonCommand::pid-update-loop" "codex_cli_spec + codex_clap" S.Oracle_help "0, stdout" "oracle older; mask per round-17 rules";
    S.entry "help-app-server-proxy" "nested-help" "cli/src/main.rs AppServerCommand::proxy" "codex_cli_spec + codex_clap" S.Oracle_help "0, stdout" "oracle older; mask per round-17 rules";
    S.entry "help-app-server-generate-ts" "nested-help" "cli/src/main.rs AppServerCommand::generate-ts" "codex_cli_spec + codex_clap" S.Oracle_help "0, stdout" "oracle older; mask per round-17 rules";
    S.entry "help-app-server-generate-json-schema" "nested-help" "cli/src/main.rs AppServerCommand::generate-json-schema" "codex_cli_spec + codex_clap" S.Oracle_help "0, stdout" "oracle older; mask per round-17 rules";
    S.entry "help-app-server-generate-internal-json-schema" "nested-help" "cli/src/main.rs AppServerCommand::generate-internal-json-schema" "codex_cli_spec + codex_clap" S.Oracle_help "0, stdout" "oracle older; mask per round-17 rules";
    S.entry "help-features-list" "nested-help" "cli/src/main.rs FeaturesCommand::list" "codex_cli_spec + codex_clap" S.Oracle_help "0, stdout" "oracle older; mask per round-17 rules";
    S.entry "help-features-enable" "nested-help" "cli/src/main.rs FeaturesCommand::enable" "codex_cli_spec + codex_clap" S.Oracle_help "0, stdout" "oracle older; mask per round-17 rules";
    S.entry "help-features-disable" "nested-help" "cli/src/main.rs FeaturesCommand::disable" "codex_cli_spec + codex_clap" S.Oracle_help "0, stdout" "oracle older; mask per round-17 rules";
    S.entry "help-mcp-list" "nested-help" "cli/src/mcp_cmd.rs McpCommand::list" "codex_cli_spec + codex_clap" S.Oracle_help "0, stdout" "oracle older; mask per round-17 rules";
    S.entry "help-mcp-get" "nested-help" "cli/src/mcp_cmd.rs McpCommand::get" "codex_cli_spec + codex_clap" S.Oracle_help "0, stdout" "oracle older; mask per round-17 rules";
    S.entry "help-mcp-add" "nested-help" "cli/src/mcp_cmd.rs McpCommand::add" "codex_cli_spec + codex_clap" S.Oracle_help "0, stdout" "oracle older; mask per round-17 rules";
    S.entry "help-mcp-remove" "nested-help" "cli/src/mcp_cmd.rs McpCommand::remove" "codex_cli_spec + codex_clap" S.Oracle_help "0, stdout" "oracle older; mask per round-17 rules";
    S.entry "help-mcp-login" "nested-help" "cli/src/mcp_cmd.rs McpCommand::login" "codex_cli_spec + codex_clap" S.Oracle_help "0, stdout" "oracle older; mask per round-17 rules";
    S.entry "help-mcp-logout" "nested-help" "cli/src/mcp_cmd.rs McpCommand::logout" "codex_cli_spec + codex_clap" S.Oracle_help "0, stdout" "oracle older; mask per round-17 rules";
    S.entry "help-plugin-add" "nested-help" "cli/src/plugin_cmd.rs PluginCommand::add" "codex_cli_spec + codex_clap" S.Oracle_help "0, stdout" "oracle older; mask per round-17 rules";
    S.entry "help-plugin-list" "nested-help" "cli/src/plugin_cmd.rs PluginCommand::list" "codex_cli_spec + codex_clap" S.Oracle_help "0, stdout" "oracle older; mask per round-17 rules";
    S.entry "help-plugin-marketplace" "nested-help" "cli/src/plugin_cmd.rs PluginCommand::marketplace" "codex_cli_spec + codex_clap" S.Oracle_help "0, stdout" "oracle older; mask per round-17 rules";
    S.entry "help-plugin-marketplace-add" "nested-help" "cli/src/marketplace_cmd.rs MarketplaceCommand::add" "codex_cli_spec + codex_clap" S.Oracle_help "0, stdout" "oracle older; mask per round-17 rules";
    S.entry "help-plugin-marketplace-list" "nested-help" "cli/src/marketplace_cmd.rs MarketplaceCommand::list" "codex_cli_spec + codex_clap" S.Oracle_help "0, stdout" "oracle older; mask per round-17 rules";
    S.entry "help-plugin-marketplace-upgrade" "nested-help" "cli/src/marketplace_cmd.rs MarketplaceCommand::upgrade" "codex_cli_spec + codex_clap" S.Oracle_help "0, stdout" "oracle older; mask per round-17 rules";
    S.entry "help-plugin-marketplace-remove" "nested-help" "cli/src/marketplace_cmd.rs MarketplaceCommand::remove" "codex_cli_spec + codex_clap" S.Oracle_help "0, stdout" "oracle older; mask per round-17 rules";
    S.entry "help-plugin-remove" "nested-help" "cli/src/plugin_cmd.rs PluginCommand::remove" "codex_cli_spec + codex_clap" S.Oracle_help "0, stdout" "oracle older; mask per round-17 rules";
    S.entry "help-remote-control-start" "nested-help" "cli/src/remote_control_cmd.rs RemoteControlCommand::start" "codex_cli_spec + codex_clap" S.Oracle_help "0, stdout" "oracle older; mask per round-17 rules";
    S.entry "help-remote-control-stop" "nested-help" "cli/src/remote_control_cmd.rs RemoteControlCommand::stop" "codex_cli_spec + codex_clap" S.Oracle_help "0, stdout" "oracle older; mask per round-17 rules";
    S.entry "help-remote-control-pair" "nested-help" "cli/src/remote_control_cmd.rs RemoteControlCommand::pair" "codex_cli_spec + codex_clap" S.Oracle_help "0, stdout" "oracle older; mask per round-17 rules";
    S.entry "help-exec-resume" "nested-help" "exec/src/cli.rs ExecCommand::resume" "codex_cli_spec + codex_clap" S.Oracle_help "0, stdout" "oracle older; mask per round-17 rules";
    S.entry "help-exec-fork" "nested-help" "exec/src/cli.rs ExecCommand::fork" "codex_cli_spec + codex_clap" S.Oracle_help "0, stdout" "oracle older; mask per round-17 rules";
    S.entry "help-exec-review" "nested-help" "exec/src/cli.rs ExecCommand::review" "codex_cli_spec + codex_clap" S.Oracle_help "0, stdout" "oracle older; mask per round-17 rules";
    S.entry "exec-tests-suite-replay" "exec-tests" "exec/tests/suite (21 modules)" "codex_cli_exec_integration_tests" S.Exit_and_streams "per-test status, stdout/stderr, CODEX_HOME state" "seatbelt macos-only; replay after hard rule";
    S.entry "exec-tests-json-output" "exec-tests" "exec/tests/event_processor_with_json_output.rs" "codex_cli_exec_integration_tests" S.Exit_and_streams "JSONL event lines" "none known; transcription only, replay after hard rule";
    S.entry "exec-tests-resume" "exec-tests" "exec/tests/suite/resume.rs" "codex_exec_run_logic" S.Exit_and_streams "per-test status, rollout state" "none known; transcription only, replay after hard rule";
    S.entry "exec-tests-apply-patch" "exec-tests" "exec/tests/suite/apply_patch.rs + fixture" "codex_cli_exec_integration_tests" S.Exit_and_streams "per-test status, filesystem effects" "fixture byte-pinned round-19";
    S.entry "exec-tests-auth-env" "exec-tests" "exec/tests/suite/auth_env.rs + daybreak.rs" "codex_cli_env_surface" S.Exit_and_streams "per-test status, env-driven auth" "credential values synthetic only";
    S.entry "exec-tests-sandbox" "exec-tests" "exec/tests/suite/sandbox.rs" "codex_cli_exec_integration_tests" S.Exit_and_streams "per-test status, filesystem effects" "linux/macos arms per cfg";
    S.entry "exec-tests-seatbelt" "exec-tests" "exec/tests/suite/seatbelt.rs" "codex_cli_exec_integration_tests" S.Exit_and_streams "per-test status, filesystem effects" "not executable on linux x64";
    S.entry "exec-tests-worktree" "exec-tests" "exec/tests/suite/worktree.rs" "codex_cli_dispatch" S.Exit_and_streams "per-test status, checkout state" "none known; transcription only, replay after hard rule";
    S.entry "manifest-cli-targets" "manifests" "cli/Cargo.toml bins/lib/test" "codex_cli_crate_manifests" S.Golden_bytes "n/a, target table" "none known; transcription only";
    S.entry "manifest-exec-arg0-targets" "manifests" "exec/Cargo.toml + arg0/Cargo.toml" "codex_cli_crate_manifests" S.Golden_bytes "n/a, target table" "autotests=false exec only";
    S.entry "manifest-dependencies" "manifests" "cli/exec/arg0 Cargo.toml dependencies (169)" "codex_cli_crate_manifests" S.Golden_bytes "n/a, dependency table" "feature lists verbatim";
    S.entry "manifest-bazel" "manifests" "cli/exec/arg0 BUILD.bazel" "codex_cli_crate_manifests" S.Golden_bytes "n/a, rule table" "daemon package test linux/macos only";
    S.entry "build-rs-macos-link" "build-bench" "cli/build.rs" "codex_cli_crate_manifests" S.Golden_bytes "n/a, directive list" "macos arm not executable on linux x64";
    S.entry "bench-codex-help" "build-bench" "cli/e2e_benches/codex_help.rs" "codex_cli_crate_manifests" S.Exit_and_streams "0, --help success asserted" "Bazel-only, sample 20x1";
    S.entry "env-inventory" "env-surface" "cli/exec/arg0 env names (76 names, 442 sites)" "codex_cli_env_surface" S.Golden_bytes "n/a, name/site table" "values never transcribed";
    S.entry "env-dotenv-filter" "env-surface" "arg0/src/lib.rs load_dotenv/set_filtered" "codex_cli_env_surface" S.Golden_bytes "n/a, filter verdicts" "CODEX_* and resume tokens dropped";
    S.entry "env-proxy-both-cases" "env-surface" "cli doctor proxy env rows" "codex_doctor + codex_cli_env_surface" S.Oracle_output "0, stdout" "proxy diagnostics raw verbatim round-6";
    S.entry "env-credential-classification" "env-surface" "cli/exec/arg0 credential-shaped names" "codex_cli_env_surface" S.Golden_bytes "n/a, classification" "synthetic values only in replay";
    S.entry "unit-tests-replay" "unit-tests" "cli/src + exec/src + arg0/src unit tests (447)" "codex_cli_src_unit_tests" S.Exit_and_streams "per-test status vs occx selftest coverage" "none known; transcription only, replay after hard rule";
  ]

let scan_entry_count_nested_help = List.length scan_entries_nested_help

let scan_entries_all = Scan_help_snapshots.scan_entries_all @ scan_entries_nested_help

let scan_entry_count_all = List.length scan_entries_all

let scan_categories_nested_help =
  List.sort_uniq compare
    (List.map (fun e -> e.S.se_category) scan_entries_nested_help)

let scan_count_in_category category =
  List.length
    (List.filter (fun e -> e.S.se_category = category) scan_entries_nested_help)

let scan_names_unique_all () =
  let names = List.map (fun e -> e.S.se_name) scan_entries_all in
  List.length (List.sort_uniq compare names) = List.length names

let render_scan_table_nested_help () =
  let header =
    "| surface | upstream | occx module | method | exit/streams \
     | known deviation |\n\
     |---|---|---|---|---|---|\n"
  in
  let rows =
    List.map
      (fun e ->
        Printf.sprintf "| %s | %s | %s | %s | %s | %s |\n" e.S.se_name
          e.S.se_upstream e.S.se_occx
          (S.scan_method_name e.S.se_method)
          e.S.se_exit e.S.se_deviation)
      scan_entries_nested_help
  in
  header ^ String.concat "" rows

let scan_nested_help_check () =
  [
    ("64 new scan entries", scan_entry_count_nested_help = 64);
    ("176 scan entries total", scan_entry_count_all = 112 + 64);
    ("scan names unique overall", scan_names_unique_all ());
    ("6 new categories", List.length scan_categories_nested_help = 6);
    ("45 nested-help entries", scan_count_in_category "nested-help" = 45);
    ("8 exec-tests entries", scan_count_in_category "exec-tests" = 8);
    ( "every new entry has upstream and occx module",
      List.for_all
        (fun e -> e.S.se_upstream <> "" && e.S.se_occx <> "")
        scan_entries_nested_help );
    ( "table renders header plus rows",
      List.length
        (String.split_on_char '\n' (render_scan_table_nested_help ()))
      = scan_entry_count_nested_help + 3 );
  ]
