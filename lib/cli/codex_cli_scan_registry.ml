(* Cli round-17 differential scan registry (2026-12-23,
   no-network/no-debug; hard rule to 2026-12-24 07:36 CST).

   The scan list for the differential loop, as data: every
   cli surface to compare against the oracle binary, with
   its upstream source file, the occx module that owns the
   transcription, the comparison method (oracle help /
   version / error bytes, exit code, stdout/stderr
   separation) and the known version deviation.  This
   module only registers the list; executing any comparison
   is differential-round work and is explicitly not done
   here (hard rule).  COVERAGE.md carries the same table
   for humans; [render_scan_table] reproduces it.

   Oracle identity: codex-cli 0.164.0-alpha.9 captures in
   fixtures/golden/oracle/; upstream source baseline
   52baeae.  Where the two disagree the spec follows
   upstream and the deviation is registered, not rolled
   back (lion policy).

   Reuse: no ococ counterpart (opencode has no oracle
   differential registry); fresh registration over the
   surfaces transcribed in rounds 1-16.  No link to
   ocaml_opencode_lib.  New-write share: 100%. *)

type scan_method =
  | Oracle_help (* byte-compare --help / -h output *)
  | Oracle_version (* byte-compare --version output *)
  | Oracle_error (* byte-compare clap error rendering *)
  | Oracle_output (* byte-compare command stdout payload *)
  | Exit_and_streams (* exit code + stdout/stderr separation *)
  | Golden_bytes (* format-determined byte goldens, no oracle *)

let scan_method_name = function
  | Oracle_help -> "oracle help bytes"
  | Oracle_version -> "oracle version bytes"
  | Oracle_error -> "oracle error bytes"
  | Oracle_output -> "oracle stdout bytes"
  | Exit_and_streams -> "exit code + stdout/stderr separation"
  | Golden_bytes -> "format-determined goldens"

type scan_entry = {
  se_name : string;
  se_category : string;
  se_upstream : string;
  se_occx : string;
  se_method : scan_method;
  se_exit : string; (* expected exit shape *)
  se_deviation : string; (* known version deviation *)
}

let entry name category upstream occx meth exit_shape deviation =
  {
    se_name = name;
    se_category = category;
    se_upstream = upstream;
    se_occx = occx;
    se_method = meth;
    se_exit = exit_shape;
    se_deviation = deviation;
  }

let skew_completion =
  "oracle older: apply/cloud/stdio-to-uds present, \
   git-credential/migrate-nfs-db absent; -c/--enable/--disable \
   wording differs"

let none_known = "none known; transcription only"

let scan_entries =
  [
    (* help / version *)
    entry "root-help" "help-version" "cli/src/main.rs MultitoolCli"
      "codex_cli_spec + codex_clap" Oracle_help "0, stdout"
      skew_completion;
    entry "root-long-help" "help-version" "cli/src/main.rs MultitoolCli"
      "codex_cli_spec + codex_clap" Oracle_help "0, stdout"
      skew_completion;
    entry "subcommand-help-tree" "help-version"
      "cli/src/main.rs Subcommand" "codex_cli_spec + codex_clap"
      Oracle_help "0, stdout" skew_completion;
    entry "help-subcommand" "help-version" "clap synthetic help tree"
      "codex_clap + codex_completion" Oracle_help "0, stdout"
      "help-help text approximation registered round-7";
    entry "version" "help-version" "cli/src/main.rs version flag"
      "codex_cli_spec" Oracle_version "0, stdout"
      "version string differs by build; mask rule round-17";
    entry "completion-5-shells" "help-version"
      "cli/src/main.rs CompletionCommand" "codex_completion"
      Oracle_output "0, stdout" skew_completion;
    (* clap errors *)
    entry "unknown-subcommand" "clap-error" "clap parser"
      "codex_clap" Oracle_error "2, stderr" none_known;
    entry "unknown-flag" "clap-error" "clap parser" "codex_clap"
      Oracle_error "2, stderr"
      "unknown-long --foo=<v> arg rendering approximation round-7";
    entry "invalid-value" "clap-error"
      "utils/cli + value_parser sites" "codex_clap" Oracle_error
      "2, stderr" "rama/url exotic-host wording approximation round-5";
    entry "missing-required" "clap-error" "clap ArgGroup/required"
      "codex_clap" Oracle_error "2, stderr" none_known;
    entry "argument-conflict" "clap-error"
      "tui/src/cli.rs SessionTuiCli prompt/last" "codex_clap"
      Oracle_error "2, stderr" none_known;
    entry "unexpected-value-help-version" "clap-error" "clap parser"
      "codex_clap" Oracle_error "2, stderr" none_known;
    entry "did-you-mean-suggestion" "clap-error"
      "clap suggestions::did_you_mean" "codex_clap" Oracle_error
      "2, stderr" none_known;
    entry "execpolicy-trailing-command" "clap-error"
      "execpolicy/src/execpolicycheck.rs" "codex_clap" Oracle_error
      "2, stderr" none_known;
    entry "env-injection-error" "clap-error"
      "exec-server env args" "codex_clap" Oracle_error "2, stderr"
      "global env args not re-read in subcommands, round-5";
    (* dispatch guards *)
    entry "remote-reject-names" "dispatch" "cli/src/main.rs dispatch_cli"
      "codex_cli_dispatch" Exit_and_streams "1, stderr" none_known;
    entry "strict-config-reject" "dispatch"
      "cli/src/main.rs reject_*_strict_config" "codex_cli_dispatch"
      Exit_and_streams "1, stderr" none_known;
    entry "worktree-reject-table" "dispatch"
      "cli/src/main.rs reject_unsupported_worktree" "codex_cli_dispatch"
      Exit_and_streams "1, stderr" none_known;
    entry "profile-v2-guard" "dispatch" "cli/src/main.rs profile_v2"
      "codex_cli_dispatch" Exit_and_streams "1, stderr" none_known;
    entry "cloud-exec-guard" "dispatch" "cli/src/main.rs dispatch_cli"
      "codex_cli_dispatch" Exit_and_streams "1, stderr" none_known;
    entry "agents-launch-guards" "dispatch" "cli/src/main.rs agents arm"
      "codex_cli_dispatch" Exit_and_streams "1, stderr" none_known;
    entry "app-server-startup-guards" "dispatch"
      "app-server startup args" "codex_cli_dispatch" Exit_and_streams
      "1, stderr" none_known;
    entry "sandbox-unsupported-os" "dispatch"
      "cli/src/main.rs sandbox arm" "codex_cli_dispatch"
      Exit_and_streams "1, stderr" "windows/macos arms not on linux";
    (* subcommand output *)
    entry "features-list" "subcommand-output"
      "cli/src/main.rs FeaturesCli" "codex_cli_subcommand_logic" Oracle_output
      "0, stdout" none_known;
    entry "mcp-list-and-add-validation" "subcommand-output"
      "cli/src/mcp_cmd.rs" "codex_cli_subcommand_logic" Exit_and_streams
      "0/1, table stdout" none_known;
    entry "login-status" "subcommand-output" "cli/src/login.rs"
      "codex_cli_subcommand_logic" Oracle_output "0, stdout" none_known;
    entry "logout" "subcommand-output" "cli/src/main.rs LogoutCommand"
      "codex_cli_subcommand_logic" Oracle_output "0, stdout" none_known;
    entry "doctor-human-report" "subcommand-output"
      "cli/src/doctor.rs + doctor/output.rs" "codex_doctor"
      Oracle_output "0 warning / 1 fail, stdout"
      "nested ANSI composition approximation, precision pass";
    entry "doctor-json-report" "subcommand-output"
      "cli/src/doctor/output.rs" "codex_doctor" Oracle_output
      "0 warning / 1 fail, stdout" none_known;
    entry "debug-models-bundled" "subcommand-output"
      "cli/src/main.rs run_debug_models_command"
      "codex_cli_bundle_update" Oracle_output "0, stdout" none_known;
    entry "debug-prompt-input" "subcommand-output"
      "cli/src/main.rs run_debug_prompt_input_command"
      "codex_cli_effect_decisions" Oracle_output "0, stdout" none_known;
    entry "update-refusals" "subcommand-output"
      "cli/src/main.rs run_update_command" "codex_cli_root_exit_router"
      Exit_and_streams "1, stderr" none_known;
    entry "plugin-list-json" "subcommand-output" "cli/src/plugin_cmd.rs"
      "codex_cli_effect_decisions" Oracle_output "0, stdout" none_known;
    entry "marketplace-list" "subcommand-output"
      "cli/src/marketplace_cmd.rs" "codex_cli_effect_decisions" Oracle_output
      "0, stdout" none_known;
    entry "queue-validation" "subcommand-output" "cli/src/queue_cmd.rs"
      "codex_cli_subcommand_logic" Oracle_error "2, stderr" none_known;
    entry "archive-delete-messages" "subcommand-output"
      "tui/src/session_archive_commands.rs" "codex_cli_dispatch"
      Exit_and_streams "0/1, stdout/stderr" none_known;
    entry "git-credential-protocol" "subcommand-output"
      "cli/src/git_credential.rs" "codex_cli_subcommand_logic" Oracle_output
      "0, stdout protocol" skew_completion;
    entry "exec-jsonl-events" "subcommand-output"
      "exec/src/event_processor_with_jsonl_output.rs"
      "codex_exec_run_logic + codex_exec_events" Oracle_output
      "0/1, stdout jsonl" none_known;
    entry "exec-human-events" "subcommand-output"
      "exec/src/event_processor_with_human_output.rs" "codex_exec_run_logic"
      Oracle_output "0/1, stdout" none_known;
    (* exit / stream discipline *)
    entry "anyhow-error-chain" "exit-streams" "cli/src/main.rs main"
      "codex_cli_bundle_update" Exit_and_streams "1, stderr"
      none_known;
    entry "doctor-fail-silent-exit" "exit-streams" "cli/src/doctor.rs"
      "codex_doctor" Exit_and_streams "1 after report" none_known;
    entry "debug-sandbox-child-status" "exit-streams"
      "cli/src/debug_sandbox.rs" "codex_cli_subcommand_logic" Exit_and_streams
      "child code / 128+signal" none_known;
    entry "broken-pipe-success" "exit-streams" "cli/src/plugin_cmd.rs"
      "codex_cli_effect_decisions" Exit_and_streams "0 on EPIPE" none_known;
    entry "handle-app-exit-fatal" "exit-streams"
      "cli/src/main.rs handle_app_exit" "codex_cli_root_exit_router"
      Exit_and_streams "1, stderr, update skipped" none_known;
    entry "arg0-helper-dispatch" "exit-streams" "arg0/src/lib.rs"
      "codex_arg0" Exit_and_streams "helper code" none_known;
    (* crate goldens *)
    entry "miniz-levels" "crate-goldens" "miniz_oxide via flate2"
      "codex_cli_deflate_optimal_parse" Golden_bytes "n/a"
      "compressed-block crate schedule unclaimed, round-16/17";
    entry "gzip-zlib-framing" "crate-goldens" "flate2 framing"
      "codex_cli_capture_goldens" Golden_bytes "n/a" none_known;
    entry "serde-json-pretty" "crate-goldens" "serde_json"
      "codex_exec_events json_value" Golden_bytes "n/a"
      "ClientInfo grammar approximation round-5";
    entry "uuid-forms" "crate-goldens" "uuid crate parse_str"
      "codex_clap" Golden_bytes "n/a" none_known;
    entry "base64-launcher" "crate-goldens"
      "cli/src/shared_sandbox_launcher.rs" "codex_cli_codec_hash_primitives"
      Golden_bytes "n/a" none_known;
    entry "completion-arg-ordering" "crate-goldens" "clap_complete 4"
      "codex_completion" Golden_bytes "n/a" skew_completion;
    (* platform arms *)
    entry "app-absent-on-linux" "platform"
      "cli/src/desktop_app/mod.rs cfg" "codex_cli_spec" Oracle_error
      "2, stderr on linux" "macos/windows only upstream";
    entry "windows-update-path" "platform"
      "cli/src/main.rs resolve_windows_update_command_from_path"
      "codex_cli_root_exit_router" Golden_bytes "n/a"
      "not executable on linux x64";
    entry "macos-desktop-plan" "platform" "cli/src/desktop_app/mac.rs"
      "codex_cli_subcommand_logic" Golden_bytes "n/a"
      "not executable on linux x64";
    entry "wsl-path-normalisation" "platform" "cli/src/wsl_paths.rs"
      "codex_cli_platform_arms" Golden_bytes "n/a" none_known;
  ]

let scan_entry_count = List.length scan_entries

let scan_categories =
  List.sort_uniq compare (List.map (fun e -> e.se_category) scan_entries)

let scan_names_unique () =
  let names = List.map (fun e -> e.se_name) scan_entries in
  List.length (List.sort_uniq compare names) = List.length names

let render_scan_table () =
  let header =
    "| surface | upstream | occx module | method | exit/streams \
     | known deviation |\n\
     |---|---|---|---|---|---|\n"
  in
  let rows =
    List.map
      (fun e ->
        Printf.sprintf "| %s | %s | %s | %s | %s | %s |\n" e.se_name
          e.se_upstream e.se_occx
          (scan_method_name e.se_method)
          e.se_exit e.se_deviation)
      scan_entries
  in
  header ^ String.concat "" rows

let scan_registry_check () =
  [
    ("scan entries registered", scan_entry_count = 55);
    ("scan names unique", scan_names_unique ());
    ("scan categories", List.length scan_categories = 7);
    ( "every entry has upstream and occx module",
      List.for_all
        (fun e -> e.se_upstream <> "" && e.se_occx <> "")
        scan_entries );
    ( "table renders header plus rows",
      List.length
        (String.split_on_char '\n' (render_scan_table ()))
      = scan_entry_count + 3 );
  ]
