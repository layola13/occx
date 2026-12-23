(* Cli round-18 differential scan registry expansion
   (2026-12-23, no-network/no-debug; hard rule to
   2026-12-24 07:36 CST).

   Round 17 registered 55 surfaces.  This round adds
   57 more, in four categories, without executing any
   comparison (hard rule; the differential loop runs them
   after 2026-12-24 07:36 CST):

   - subcommand-help (29): --help byte-compare per dispatch
     arm, incl. app (cfg-absent on Linux: unknown
     subcommand, exit 2, stderr) and hidden arms
     (tcp-tunnel, git-credential, execpolicy,
     responses-api-proxy, exec-server, migrate-nfs-db).
   - integration-tests (15): cli/tests suites replayed
     with upstream argv/env/fixtures (round-18 live
     inventory: 43 files, 288 tests), comparing status,
     stdout/stderr separation and CODEX_HOME state.
   - snapshot-goldens (10): the 27 insta .snap bodies
     (round-18 goldens) and 69 assert sites (round-18
     precision), exact body after each site's recorded
     normalisation; header drift classified separately.
   - root-wiring (3): argv smoke set, registry gap
     report, bin/main replacement source.

   Oracle identity and version-skew masking are the
   round-17 rules (oracle codex-cli 0.164.0-alpha.9,
   upstream baseline 52baeae; spec follows upstream).

   Reuse: in-library Codex_cli_scan_registry entry type
   and method names; ococ has no oracle registry, nothing
   carried verbatim per lion criterion; no link to
   ocaml_opencode_lib.  New-write share: 100%. *)

module S = Codex_cli_scan_registry

let scan_entries_help_snapshots =
  [
    S.entry "help-agents" "subcommand-help" "cli/src/main.rs Subcommand::agents" "codex_cli_spec + codex_clap" S.Oracle_help "0, stdout" "oracle older; mask per round-17 rules";
    S.entry "help-tcp-tunnel" "subcommand-help" "cli/src/main.rs Subcommand::tcp-tunnel" "codex_cli_spec + codex_clap" S.Oracle_help "0, stdout" "oracle older; mask per round-17 rules";
    S.entry "help-exec" "subcommand-help" "cli/src/main.rs Subcommand::exec" "codex_cli_spec + codex_clap" S.Oracle_help "0, stdout" "oracle older; mask per round-17 rules";
    S.entry "help-review" "subcommand-help" "cli/src/main.rs Subcommand::review" "codex_cli_spec + codex_clap" S.Oracle_help "0, stdout" "oracle older; mask per round-17 rules";
    S.entry "help-mcp" "subcommand-help" "cli/src/main.rs Subcommand::mcp" "codex_cli_spec + codex_clap" S.Oracle_help "0, stdout" "oracle older; mask per round-17 rules";
    S.entry "help-plugin" "subcommand-help" "cli/src/main.rs Subcommand::plugin" "codex_cli_spec + codex_clap" S.Oracle_help "0, stdout" "oracle older; mask per round-17 rules";
    S.entry "help-app-server" "subcommand-help" "cli/src/main.rs Subcommand::app-server" "codex_cli_spec + codex_clap" S.Oracle_help "0, stdout" "oracle older; mask per round-17 rules";
    S.entry "help-remote-control" "subcommand-help" "cli/src/main.rs Subcommand::remote-control" "codex_cli_spec + codex_clap" S.Oracle_help "0, stdout" "oracle older; mask per round-17 rules";
    S.entry "help-app" "subcommand-help" "cli/src/main.rs Subcommand::app" "codex_cli_spec + codex_clap" S.Oracle_help "0, stdout" "cfg absent on linux: unknown subcommand exit 2";
    S.entry "help-resume" "subcommand-help" "cli/src/main.rs Subcommand::resume" "codex_cli_spec + codex_clap" S.Oracle_help "0, stdout" "oracle older; mask per round-17 rules";
    S.entry "help-archive" "subcommand-help" "cli/src/main.rs Subcommand::archive" "codex_cli_spec + codex_clap" S.Oracle_help "0, stdout" "oracle older; mask per round-17 rules";
    S.entry "help-queue" "subcommand-help" "cli/src/main.rs Subcommand::queue" "codex_cli_spec + codex_clap" S.Oracle_help "0, stdout" "oracle older; mask per round-17 rules";
    S.entry "help-delete" "subcommand-help" "cli/src/main.rs Subcommand::delete" "codex_cli_spec + codex_clap" S.Oracle_help "0, stdout" "oracle older; mask per round-17 rules";
    S.entry "help-migrate-rollouts" "subcommand-help" "cli/src/main.rs Subcommand::migrate-rollouts" "codex_cli_spec + codex_clap" S.Oracle_help "0, stdout" "oracle older; mask per round-17 rules";
    S.entry "help-migrate-nfs-db" "subcommand-help" "cli/src/main.rs Subcommand::migrate-nfs-db" "codex_cli_spec + codex_clap" S.Oracle_help "0, stdout" "oracle older; mask per round-17 rules";
    S.entry "help-unarchive" "subcommand-help" "cli/src/main.rs Subcommand::unarchive" "codex_cli_spec + codex_clap" S.Oracle_help "0, stdout" "oracle older; mask per round-17 rules";
    S.entry "help-fork" "subcommand-help" "cli/src/main.rs Subcommand::fork" "codex_cli_spec + codex_clap" S.Oracle_help "0, stdout" "oracle older; mask per round-17 rules";
    S.entry "help-git-credential" "subcommand-help" "cli/src/main.rs Subcommand::git-credential" "codex_cli_spec + codex_clap" S.Oracle_help "0, stdout" "oracle older; mask per round-17 rules";
    S.entry "help-login" "subcommand-help" "cli/src/main.rs Subcommand::login" "codex_cli_spec + codex_clap" S.Oracle_help "0, stdout" "oracle older; mask per round-17 rules";
    S.entry "help-logout" "subcommand-help" "cli/src/main.rs Subcommand::logout" "codex_cli_spec + codex_clap" S.Oracle_help "0, stdout" "oracle older; mask per round-17 rules";
    S.entry "help-completion" "subcommand-help" "cli/src/main.rs Subcommand::completion" "codex_cli_spec + codex_clap" S.Oracle_help "0, stdout" "oracle older; mask per round-17 rules";
    S.entry "help-update" "subcommand-help" "cli/src/main.rs Subcommand::update" "codex_cli_spec + codex_clap" S.Oracle_help "0, stdout" "oracle older; mask per round-17 rules";
    S.entry "help-doctor" "subcommand-help" "cli/src/main.rs Subcommand::doctor" "codex_cli_spec + codex_clap" S.Oracle_help "0, stdout" "oracle older; mask per round-17 rules";
    S.entry "help-sandbox" "subcommand-help" "cli/src/main.rs Subcommand::sandbox" "codex_cli_spec + codex_clap" S.Oracle_help "0, stdout" "oracle older; mask per round-17 rules";
    S.entry "help-debug" "subcommand-help" "cli/src/main.rs Subcommand::debug" "codex_cli_spec + codex_clap" S.Oracle_help "0, stdout" "oracle older; mask per round-17 rules";
    S.entry "help-execpolicy" "subcommand-help" "cli/src/main.rs Subcommand::execpolicy" "codex_cli_spec + codex_clap" S.Oracle_help "0, stdout" "oracle older; mask per round-17 rules";
    S.entry "help-responses-api-proxy" "subcommand-help" "cli/src/main.rs Subcommand::responses-api-proxy" "codex_cli_spec + codex_clap" S.Oracle_help "0, stdout" "oracle older; mask per round-17 rules";
    S.entry "help-exec-server" "subcommand-help" "cli/src/main.rs Subcommand::exec-server" "codex_cli_spec + codex_clap" S.Oracle_help "0, stdout" "oracle older; mask per round-17 rules";
    S.entry "help-features" "subcommand-help" "cli/src/main.rs Subcommand::features" "codex_cli_spec + codex_clap" S.Oracle_help "0, stdout" "oracle older; mask per round-17 rules";
    S.entry "integration-app-server" "integration-tests" "cli/tests/app_server.rs" "codex_cli_integration_tests" S.Exit_and_streams "per-test status, stdout/stderr, CODEX_HOME state" "none known; transcription only, replay after hard rule";
    S.entry "integration-daemon" "integration-tests" "cli/tests/app_server_daemon.rs + daemon_startup.rs" "codex_cli_integration_tests" S.Exit_and_streams "per-test status, stdout/stderr, CODEX_HOME state" "none known; transcription only, replay after hard rule";
    S.entry "integration-cloud-config" "integration-tests" "cli/tests/cloud_config.rs" "codex_cli_integration_tests" S.Exit_and_streams "per-test status, stdout/stderr, CODEX_HOME state" "none known; transcription only, replay after hard rule";
    S.entry "integration-doctor" "integration-tests" "cli/tests/doctor_enterprise_network.rs + doctor_path_safety.rs" "codex_doctor" S.Exit_and_streams "per-test status, stdout/stderr, CODEX_HOME state" "none known; transcription only, replay after hard rule";
    S.entry "integration-exec-server" "integration-tests" "cli/tests/exec_server.rs + exec_server_websocket_auth.rs" "codex_cli_integration_tests" S.Exit_and_streams "per-test status, stdout/stderr, CODEX_HOME state" "none known; transcription only, replay after hard rule";
    S.entry "integration-features" "integration-tests" "cli/tests/features.rs" "codex_cli_subcommand_logic" S.Exit_and_streams "per-test status, stdout/stderr, CODEX_HOME state" "none known; transcription only, replay after hard rule";
    S.entry "integration-login" "integration-tests" "cli/tests/login.rs" "codex_cli_subcommand_logic" S.Exit_and_streams "per-test status, stdout/stderr, CODEX_HOME state" "none known; transcription only, replay after hard rule";
    S.entry "integration-marketplace" "integration-tests" "cli/tests/marketplace_add.rs + marketplace_remove.rs + marketplace_upgrade.rs" "codex_cli_effect_decisions" S.Exit_and_streams "per-test status, stdout/stderr, CODEX_HOME state" "none known; transcription only, replay after hard rule";
    S.entry "integration-mcp" "integration-tests" "cli/tests/mcp_add_remove.rs + mcp_list.rs + mcp_login.rs" "codex_cli_subcommand_logic" S.Exit_and_streams "per-test status, stdout/stderr, CODEX_HOME state" "none known; transcription only, replay after hard rule";
    S.entry "integration-plugin" "integration-tests" "cli/tests/plugin_cli.rs" "codex_cli_effect_decisions" S.Exit_and_streams "per-test status, stdout/stderr, CODEX_HOME state" "none known; transcription only, replay after hard rule";
    S.entry "integration-queue" "integration-tests" "cli/tests/queue.rs" "codex_cli_subcommand_logic" S.Exit_and_streams "per-test status, stdout/stderr, CODEX_HOME state" "none known; transcription only, replay after hard rule";
    S.entry "integration-remote-exec" "integration-tests" "cli/tests/remote_exec.rs + common/remote_exec.rs" "codex_exec_run_logic" S.Exit_and_streams "per-test status, stdout/stderr, CODEX_HOME state" "none known; transcription only, replay after hard rule";
    S.entry "integration-sandbox" "integration-tests" "cli/tests/sandbox_cloud_config.rs + sandbox_network_proxy.rs + sandbox_tty.rs + sandbox_uninstall.rs + shared_sandbox_launcher.rs" "codex_cli_subcommand_logic" S.Exit_and_streams "per-test status, stdout/stderr, CODEX_HOME state" "none known; transcription only, replay after hard rule";
    S.entry "integration-worktree" "integration-tests" "cli/tests/worktree.rs" "codex_cli_dispatch" S.Exit_and_streams "per-test status, stdout/stderr, CODEX_HOME state" "none known; transcription only, replay after hard rule";
    S.entry "integration-arg0-delete-update" "integration-tests" "cli/tests/arg0_dispatch.rs + delete.rs + update.rs" "codex_arg0 + codex_cli_root_exit_router" S.Exit_and_streams "per-test status, stdout/stderr, CODEX_HOME state" "none known; transcription only, replay after hard rule";
    S.entry "snap-doctor-human" "snapshot-goldens" "cli/src/snapshots doctor dumb/terminfo/websocket" "codex_doctor" S.Golden_bytes "n/a, exact body after site normalisation" "header drift is its own class, round-18 precision";
    S.entry "snap-doctor-output" "snapshot-goldens" "cli/src/doctor/snapshots output copyable/env rows" "codex_doctor" S.Golden_bytes "n/a, exact body after site normalisation" "header drift is its own class, round-18 precision";
    S.entry "snap-doctor-background-git-fs" "snapshot-goldens" "cli/src/doctor/snapshots background/git/filesystem_paths" "codex_doctor" S.Golden_bytes "n/a, exact body after site normalisation" "header drift is its own class, round-18 precision";
    S.entry "snap-exec-server-help" "snapshot-goldens" "cli/src/snapshots exec_server_help_documents_remote_options" "codex_cli_spec + codex_clap" S.Golden_bytes "n/a, exact body after site normalisation" "header drift is its own class, round-18 precision";
    S.entry "snap-worktree-errors" "snapshot-goldens" "cli/src/snapshots unsupported_worktree_commands" "codex_cli_dispatch" S.Golden_bytes "n/a, exact body after site normalisation" "header drift is its own class, round-18 precision";
    S.entry "snap-login-storage" "snapshot-goldens" "cli/src/snapshots login storage fallback/error" "codex_cli_subcommand_logic" S.Golden_bytes "n/a, exact body after site normalisation" "header drift is its own class, round-18 precision";
    S.entry "snap-daemon-startup" "snapshot-goldens" "cli/tests/snapshots daemon_startup agents/launcher" "codex_cli_integration_tests" S.Golden_bytes "n/a, exact body after site normalisation" "header drift is its own class, round-18 precision";
    S.entry "snap-doctor-enterprise-path" "snapshot-goldens" "cli/tests/snapshots doctor_enterprise_network + doctor_path_safety" "codex_doctor" S.Golden_bytes "n/a, exact body after site normalisation" "header drift is its own class, round-18 precision";
    S.entry "snap-features" "snapshot-goldens" "cli/tests/snapshots features mcp-list/remote-add-dir" "codex_cli_subcommand_logic" S.Golden_bytes "n/a, exact body after site normalisation" "header drift is its own class, round-18 precision";
    S.entry "snap-inline-sites" "snapshot-goldens" "69 assert_snapshot sites cli/exec/arg0" "codex_cli_insta_assertions" S.Golden_bytes "n/a, exact body after site normalisation" "header drift is its own class, round-18 precision";
    S.entry "root-argv-smoke-set" "root-wiring" "cli/src/main.rs main + arg0/src/lib.rs" "codex_cli_bin_main_handoff" S.Exit_and_streams "per-example stream/exit" "none known; transcription only";
    S.entry "arm-registry-gap-report" "root-wiring" "cli/src/main.rs dispatch_cli inventory" "codex_cli_integrator_handoff" S.Exit_and_streams "1, stderr on gaps" "none known; transcription only";
    S.entry "bin-main-replacement-source" "root-wiring" "cli/src/main.rs main" "codex_cli_bin_main_handoff" S.Golden_bytes "n/a, source text" "none known; transcription only";
  ]

let scan_entry_count_help_snapshots = List.length scan_entries_help_snapshots

let scan_entries_all = S.scan_entries @ scan_entries_help_snapshots

let scan_entry_count_all = List.length scan_entries_all

let scan_categories_help_snapshots =
  List.sort_uniq compare
    (List.map (fun e -> e.S.se_category) scan_entries_help_snapshots)

let scan_names_unique_all () =
  let names = List.map (fun e -> e.S.se_name) scan_entries_all in
  List.length (List.sort_uniq compare names) = List.length names

let render_scan_table_help_snapshots () =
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
      scan_entries_help_snapshots
  in
  header ^ String.concat "" rows

let scan_help_snapshots_check () =
  [
    ("57 new scan entries", scan_entry_count_help_snapshots = 57);
    ( "112 scan entries total",
      scan_entry_count_all = 55 + 57 );
    ("scan names unique overall", scan_names_unique_all ());
    ("4 new categories", List.length scan_categories_help_snapshots = 4);
    ( "every new entry has upstream and occx module",
      List.for_all
        (fun e -> e.S.se_upstream <> "" && e.S.se_occx <> "")
        scan_entries_help_snapshots );
    ( "table renders header plus rows",
      List.length
        (String.split_on_char '\n' (render_scan_table_help_snapshots ()))
      = scan_entry_count_help_snapshots + 3 );
  ]
