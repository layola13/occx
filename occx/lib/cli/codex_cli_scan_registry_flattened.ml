(* Cli round-21 differential scan registry expansion
   (2026-12-23, no-network/no-debug; hard rule to
   2026-12-24 07:36 CST).

   Rounds 17-20 registered 224 surfaces.  This round
   adds 40 for the flattened-group bodies transcribed
   in round 21 (tui cli, startup_config + oauth,
   code-mode host, plugin MCP launch), each concrete
   to command/input/expected surface.  Registration
   only -- no comparison executed (hard rule; the
   differential loop runs them after 2026-12-24
   07:36 CST).  Oracle identity and version-skew
   masking are the round-17 rules.

   Reuse: in-library Codex_cli_scan_registry entry type,
   Codex_cli_scan_registry_adjacent cumulative list; ococ has no
   oracle registry, nothing carried verbatim per lion
   criterion; no link to ocaml_opencode_lib.  New-write
   share: 100%. *)

module S = Codex_cli_scan_registry
module Scan_adjacent = Codex_cli_scan_registry_adjacent

let scan_entries_flattened =
  [
    (* tui-cli (8) *)
    S.entry "tui-field-inventory" "tui-cli" "tui/src/cli.rs Cli 22 fields" "codex_cli_tui_options" S.Golden_bytes "14 skip / 6 visible / 2 flatten, declaration order" "none known";
    S.entry "tui-approval-conflict-bypass" "tui-cli" "`codex -a never --dangerously-bypass-approvals-and-sandbox`" "codex_cli_tui_options + codex_clap" S.Oracle_error "2, stderr clap conflict" "oracle older; mask per round-17 rules";
    S.entry "tui-approval-conflict-auto-review" "tui-cli" "`codex --ask-for-approval never --auto-review`" "codex_cli_tui_options + codex_clap" S.Oracle_error "2, stderr clap conflict" "oracle older; mask per round-17 rules";
    S.entry "tui-auto-review-help" "tui-cli" "`codex --help` auto-review line" "codex_cli_tui_options + codex_cli_spec" S.Oracle_help "0, stdout mark_tui_args help incl. codex agents sentence" "oracle older; mask per round-17 rules";
    S.entry "tui-no-alt-screen-long-help" "tui-cli" "`codex --help` no-alt-screen long help" "codex_cli_tui_options + codex_cli_spec" S.Oracle_help "0, stdout inline-mode paragraph" "oracle older; mask per round-17 rules";
    S.entry "tui-skip-fields-absent" "tui-cli" "`codex --resume-picker` / `--fork-last` unknown flags" "codex_cli_tui_options + codex_clap" S.Oracle_error "2, stderr unknown argument (skip fields unexposed)" "none known";
    S.entry "tui-entry-mode-classification" "tui-cli" "resume/fork/agents wrapper skip-field sets" "codex_cli_tui_options" S.Golden_bytes "plain/resume/fork/agents classification" "wrapper dispatch integrator-owned";
    S.entry "tui-deref-wrapper" "tui-cli" "TuiSharedCliOptions augment + update paths" "codex_cli_tui_options" S.Golden_bytes "mark_tui_args on both augment paths" "none known";
    (* startup-config (12) *)
    S.entry "startup-args-relations" "startup-config" "`codex app-server --startup-sign-out` without print flag" "codex_cli_startup_config + codex_cli_spec" S.Oracle_error "2, stderr clap requires print_startup_config" "oracle older; mask per round-17 rules";
    S.entry "startup-mode-conflicts" "startup-config" "`codex app-server --print-startup-config --listen stdio://`" "codex_cli_startup_config + codex_cli_spec" S.Oracle_error "2, stderr clap conflict listen" "oracle older; mask per round-17 rules";
    S.entry "startup-client-info-requires" "startup-config" "`codex app-server --startup-client-info {}` no mode" "codex_cli_startup_config + codex_cli_spec" S.Oracle_error "2, stderr clap requires startup_mode" "none known";
    S.entry "startup-print-ok" "startup-config" "`codex app-server --print-startup-config` valid config" "codex_cli_startup_config" S.Exit_and_streams "0, stdout one JSON line appServerVersion + configRequirements" "config body config-track; replay after hard rule";
    S.entry "startup-print-error" "startup-config" "`codex app-server --print-startup-config` invalid config" "codex_cli_startup_config" S.Exit_and_streams "nonzero, stdout one JSON line {error}, startup configuration unavailable" "none known";
    S.entry "startup-sign-out-external-auth" "startup-config" "--print-startup-config --startup-sign-out with external auth selected" "codex_cli_startup_config" S.Exit_and_streams "stdout error envelope, external-auth wording, -32600" "synthetic env only";
    S.entry "startup-bootstrap-fallback" "startup-config" "sign-out with cloud policy unavailable" "codex_cli_startup_config" S.Golden_bytes "bootstrap config retained, sign-out sequence runs" "cloud body provider-track";
    S.entry "startup-relogin-recovery" "startup-config" "relogin action with multiple saved accounts" "codex_cli_startup_config" S.Golden_bytes "Confirm sign-out of all saved accounts + savedAccountRecovery" "none known";
    S.entry "startup-config-server-auth" "startup-config" "config server Auth requires_login vs not" "codex_cli_startup_config" S.Golden_bytes "configServerLogin action vs LoginFailed data shapes" "none known";
    S.entry "startup-error-data" "startup-config" "config load error with/without data, warning range" "codex_cli_startup_config" S.Golden_bytes "configLoad data filePath/line/column/detail or passthrough" "none known";
    S.entry "startup-manager-identity" "startup-config" "--startup-client-info name/version, invalid header name" "codex_cli_startup_config" S.Exit_and_streams "originator + UA suffix name; version, or invalid client name -32602" "none known";
    S.entry "startup-logout-routing" "startup-config" "logout_cli_account ChatGPT vs api-key vs none" "codex_cli_startup_config" S.Golden_bytes "configured vs single logout route" "auth body provider-track";
    (* startup-oauth (10) *)
    S.entry "startup-oauth-unknown-method" "startup-oauth" "pipe request method initialize" "codex_cli_startup_config" S.Exit_and_streams "stdout reply -32601 Unknown startup OAuth method" "replay after hard rule";
    S.entry "startup-oauth-manager-error" "startup-oauth" "pipe with manager construction failure" "codex_cli_startup_config" S.Exit_and_streams "stdout reply manager error verbatim per request" "none known";
    S.entry "startup-oauth-login-guards" "startup-oauth" "login wrong target / modelProvider / deviceAuth" "codex_cli_startup_config" S.Exit_and_streams "stdout reply -32602 guard wordings in order" "none known";
    S.entry "startup-oauth-in-progress" "startup-oauth" "second login / configRequirements/read while active" "codex_cli_startup_config" S.Exit_and_streams "stdout reply -32600 Sign-in already in progress" "none known";
    S.entry "startup-oauth-not-configured" "startup-oauth" "login with no config_server requirements" "codex_cli_startup_config" S.Exit_and_streams "stdout reply LoginFailed not configured" "none known";
    S.entry "startup-oauth-handoff" "startup-oauth" "login success start" "codex_cli_startup_config" S.Exit_and_streams "stdout changed notification started/configServer/authUrl, no reply yet" "browser body provider-track";
    S.entry "startup-oauth-cancel" "startup-oauth" "cancel pending login (oauth_tests shape)" "codex_cli_startup_config" S.Exit_and_streams "login-id LoginFailed cancelled, then cancel-id result {}" "replay after hard rule";
    S.entry "startup-oauth-cancel-idle" "startup-oauth" "cancel with no active attempt" "codex_cli_startup_config" S.Exit_and_streams "stdout reply result {} only" "none known";
    S.entry "startup-oauth-read-resolution" "startup-oauth" "configRequirements/read success + sign-in-required failure" "codex_cli_startup_config" S.Exit_and_streams "result + appServerVersion; resolution kept on failure" "none known";
    S.entry "startup-oauth-eof-malformed" "startup-oauth" "EOF mid-attempt; malformed JSON line" "codex_cli_startup_config" S.Exit_and_streams "EOF exit 0; malformed line pipe error, no reply" "none known";
    (* code-mode-host (5) *)
    S.entry "host-accept-endpoints" "code-mode-host" "parse_host_url http loopback port / https host" "codex_cli_code_mode_host_launch" S.Golden_bytes "Ok Url both" "none known";
    S.entry "host-credentials-redacted" "code-mode-host" "--code-mode-host with userinfo variants" "codex_cli_code_mode_host_launch" S.Oracle_error "2, stderr credentials wording, no user/secret echo" "synthetic credentials only";
    S.entry "host-reject-table" "code-mode-host" "parse_host_url 12 invalid endpoints" "codex_cli_code_mode_host_launch" S.Golden_bytes "all Err, scheme/fragment/credentials/path-query order" "url exotic-host approximation round-5";
    S.entry "host-transport-selection" "code-mode-host" "omitted vs explicit --code-mode-host" "codex_cli_code_mode_host_launch" S.Golden_bytes "Local vs Grpc(url)" "grpc body integrator-owned";
    S.entry "host-nonutf8" "code-mode-host" "--code-mode-host non-UTF8 argv bytes" "codex_cli_code_mode_host_launch" S.Exit_and_streams "2, stderr InvalidUtf8 wording" "none known";
    (* plugin-launch (5) *)
    S.entry "launch-compose" "plugin-launch" "plugin_launch_flags_compose_per_server argv shape" "codex_cli_code_mode_host_launch + codex_cli_subcommand_logic" S.Golden_bytes "per-server cwd/executable/env regrouped by field" "none known";
    S.entry "launch-duplicates" "plugin-launch" "duplicate command/env vs duplicate cwd/configured" "codex_cli_code_mode_host_launch + codex_cli_subcommand_logic" S.Exit_and_streams "command/env InvalidInput duplicate wording; cwd/configured overwrite" "none known";
    S.entry "launch-invalid-inputs" "plugin-launch" "relative executable, env non-string/=key/NUL value" "codex_cli_code_mode_host_launch + codex_cli_subcommand_logic" S.Exit_and_streams "InvalidInput each" "none known";
    S.entry "launch-windows-env-casefold" "plugin-launch" "env PATH/Path duplicate linux vs windows" "codex_cli_code_mode_host_launch" S.Golden_bytes "linux accepted, windows invalid launch environment" "windows arm not executable on linux x64";
    S.entry "launch-root-plan-flattened" "plugin-launch" "bin_main_plan_flattened_groups linux vs v6 + flattened argv examples" "codex_cli_flattened_root_plan" S.Golden_bytes "v6 + 6 steps, 8 examples" "bin/main integrator-owned";
  ]

let scan_entry_count_flattened = List.length scan_entries_flattened

let scan_entries_all = Scan_adjacent.scan_entries_all @ scan_entries_flattened

let scan_entry_count_all = List.length scan_entries_all

let scan_categories_flattened =
  List.sort_uniq compare
    (List.map (fun e -> e.S.se_category) scan_entries_flattened)

let scan_count_in_category_flattened category =
  List.length
    (List.filter (fun e -> e.S.se_category = category) scan_entries_flattened)

let scan_names_unique_all_flattened () =
  let names = List.map (fun e -> e.S.se_name) scan_entries_all in
  List.length (List.sort_uniq compare names) = List.length names

let render_scan_table_flattened () =
  let header =
    "| surface | upstream | occx module | method | \
     exit/streams | known deviation |\n\
     |---|---|---|---|---|---|\n"
  in
  let rows =
    List.map
      (fun e ->
        Printf.sprintf "| %s | %s | %s | %s | %s | %s |\n" e.S.se_name
          e.S.se_upstream e.S.se_occx
          (S.scan_method_name e.S.se_method)
          e.S.se_exit e.S.se_deviation)
      scan_entries_flattened
  in
  header ^ String.concat "" rows

let scan_flattened_check () =
  [
    ("40 new scan entries", scan_entry_count_flattened = 40);
    ("264 scan entries total", scan_entry_count_all = 224 + 40);
    ("scan names unique overall", scan_names_unique_all_flattened ());
    ("5 new categories", List.length scan_categories_flattened = 5);
    ( "every new entry concrete",
      List.for_all
        (fun e -> e.S.se_upstream <> "" && e.S.se_exit <> "")
        scan_entries_flattened );
    ( "table renders header plus rows",
      List.length (String.split_on_char '\n' (render_scan_table_flattened ()))
      = scan_entry_count_flattened + 3 );
  ]
