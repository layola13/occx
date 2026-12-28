(* Cli round-20 differential scan registry expansion
   (2026-12-23, no-network/no-debug; hard rule to
   2026-12-24 07:36 CST).

   Rounds 17-19 registered 176 surfaces.  This round
   adds 48 for the adjacent crates transcribed in
   round 20, each concrete to command/input/expected
   surface (the upstream field carries the invocation,
   the exit field the expected stream/exit/payload).
   Registration only -- no comparison executed (hard
   rule; the differential loop runs them after
   2026-12-24 07:36 CST).  Oracle identity and
   version-skew masking are the round-17 rules.

   Reuse: in-library Codex_cli_scan_registry entry type,
   Codex_cli_scan_registry_nested_help cumulative list; ococ has no
   oracle registry, nothing carried verbatim per lion
   criterion; no link to ocaml_opencode_lib.  New-write
   share: 100%. *)

module S = Codex_cli_scan_registry
module Scan_nested_help = Codex_cli_scan_registry_nested_help

let scan_entries_adjacent =
  [
    (* adjacent-help (6) *)
    S.entry "help-execpolicy-standalone" "adjacent-help" "`codex-execpolicy --help` execpolicy/src/main.rs" "codex_cli_execpolicy_bodies" S.Oracle_help "0, stdout about + check" "standalone binary, no oracle capture; upstream bytes";
    S.entry "help-execpolicy-check" "adjacent-help" "`codex-execpolicy check --help` execpolicycheck.rs" "codex_cli_execpolicy_bodies" S.Oracle_help "0, stdout -r/--pretty/--resolve-host-executables/COMMAND" "standalone binary; upstream bytes";
    S.entry "help-exec-server-standalone" "adjacent-help" "`codex-exec-server --help` exec-server-cli/src/lib.rs" "codex_cli_websocket_tunnel_auth" S.Oracle_help "0, stdout flattened -c + command flags" "standalone binary; upstream bytes";
    S.entry "version-exec-server-standalone" "adjacent-help" "`codex-exec-server --version`" "codex_cli_standalone_entries" S.Oracle_version "0, stdout version line" "version skew masked per round-17";
    S.entry "help-tcp-tunnel-arm" "adjacent-help" "`codex tcp-tunnel --help` tcp-tunnel/src/lib.rs Args" "codex_cli_spec + codex_cli_websocket_tunnel_auth" S.Oracle_help "0, stdout hidden-arm flags" "oracle older; mask per round-17 rules";
    S.entry "help-ws-auth-flags" "adjacent-help" "`codex app-server --help` websocket-auth WebsocketAuthArgs flattened" "codex_cli_spec + codex_cli_websocket_tunnel_auth" S.Oracle_help "0, stdout --ws-* flag group" "oracle older; mask per round-17 rules";
    (* utils-cli (10) *)
    S.entry "utils-env-display-empty" "utils-cli" "format_env_display(None, [])" "codex_cli_utils_options" S.Golden_bytes "\"-\"" "body transcribed; upstream test divergence registered";
    S.entry "utils-env-display-sorted" "utils-cli" "format_env_display({B,A}, [])" "codex_cli_utils_options" S.Golden_bytes "\"A=*****, B=*****\"" "none known";
    S.entry "utils-env-display-vars" "utils-cli" "format_env_display(None, [TOKEN,PATH]) body vs test expectation" "codex_cli_utils_options" S.Golden_bytes "body: TOKEN=*****, PATH=*****; test expects redacted form" "upstream body/test divergence, body wins (lion)";
    S.entry "utils-sanitize-csi-osc8" "utils-cli" "sanitize_terminal_text CSI colour + OSC8 link + BEL" "codex_cli_utils_options" S.Golden_bytes "visible text only, tab/newline kept" "none known";
    S.entry "utils-resume-command-quoting" "utils-cli" "resume_command names: plain / -dash / two words / quote'case" "codex_cli_utils_options" S.Golden_bytes "codex resume [--] <shlex-joined>" "none known";
    S.entry "utils-legacy-keys-unknown" "utils-cli" "`codex -c future_setting=true ...` legacy_keys" "codex_cli_utils_options + legacy_fields" S.Exit_and_streams "unknown configuration field error naming the key" "none known";
    S.entry "utils-legacy-keys-masked" "utils-cli" "legacy_keys mcp_servers.dev.env.SECRET=... + hooks.Stop table" "codex_cli_utils_options" S.Golden_bytes "wildcard-masked key set, deduplicated" "names only, no values in report";
    S.entry "utils-guardian-positions" "utils-cli" "`-c features.guardianv3=[512,true,true,true,['route',100],{...},1]`" "codex_cli_utils_options" S.Golden_bytes "positional array named in frozen order, batch_timeout_ms=100" "none known";
    S.entry "utils-override-usage-record" "utils-cli" "OverrideUsage::record analytics on/off, 1 vs many keys" "codex_cli_utils_options" S.Golden_bytes "launch + per-key counter calls, * masked to _" "telemetry names in code only";
    S.entry "utils-deprecation-warnings" "utils-cli" "conversation flag + server startup -c deprecation lines, tui hint" "codex_cli_utils_options" S.Exit_and_streams "stderr Warning lines verbatim, hint composition" "none known";
    (* execpolicy (10) *)
    S.entry "execpolicy-check-allow" "execpolicy" "`codex-execpolicy check -r p.rules -- git status` allow rule" "codex_cli_execpolicy_bodies" S.Oracle_output "0, stdout JSON matchedRules + decision allow" "rules engine integrator-owned";
    S.entry "execpolicy-check-no-match" "execpolicy" "`codex-execpolicy check -r p.rules -- rm -rf /` no rule" "codex_cli_execpolicy_bodies" S.Oracle_output "0, stdout {\"matchedRules\":[]} decision omitted" "none known";
    S.entry "execpolicy-check-pretty" "execpolicy" "`codex-execpolicy check --pretty -r p.rules -- git status`" "codex_cli_execpolicy_bodies" S.Oracle_output "0, stdout serde pretty JSON 2-space" "none known";
    S.entry "execpolicy-check-missing-rules" "execpolicy" "`codex-execpolicy check git status` without -r" "codex_cli_execpolicy_bodies" S.Oracle_error "2, stderr clap required -r/--rules" "none known";
    S.entry "execpolicy-check-missing-file" "execpolicy" "`codex-execpolicy check -r /nonexistent.rules -- git`" "codex_cli_execpolicy_bodies" S.Exit_and_streams "1, stderr failed to read policy at <path> context" "none known";
    S.entry "execpolicy-check-parse-error" "execpolicy" "policy file with invalid Starlark / decision" "codex_cli_execpolicy_bodies" S.Exit_and_streams "1, stderr failed to parse policy at <path>, span location" "none known";
    S.entry "execpolicy-append-allow" "execpolicy" "blocking_append_allow_prefix_rule [git,status] to empty file" "codex_cli_execpolicy_bodies" S.Golden_bytes "prefix_rule(pattern=[\"git\", \"status\"], decision=\"allow\") + newline" "filesystem effect in replay sandbox";
    S.entry "execpolicy-append-dedupe" "execpolicy" "append same allow rule twice; file without trailing newline" "codex_cli_execpolicy_bodies" S.Golden_bytes "second append no-op; newline separation inserted" "none known";
    S.entry "execpolicy-append-network" "execpolicy" "blocking_append_network_rule host/protocol/deny/justification; prompt-user" "codex_cli_execpolicy_bodies" S.Golden_bytes "network_rule(...) line; prompt-user rejected wording" "none known";
    S.entry "execpolicy-sandbox-migration" "execpolicy" "prefix_rule_migration banned allow rules + marker present/absent" "codex_cli_execpolicy_bodies" S.Golden_bytes "banned lines stripped case-insensitively; marker v1; one-shot" "none known";
    (* tunnel-auth (12) *)
    S.entry "ws-auth-capability-guards" "tunnel-auth" "--ws-auth capability-token with/without token file/sha256, both, signed-only flags" "codex_cli_websocket_tunnel_auth" S.Exit_and_streams "exact bail wordings per guard table" "none known";
    S.entry "ws-auth-signed-guards" "tunnel-auth" "--ws-auth signed-bearer-token missing secret file / token flags present" "codex_cli_websocket_tunnel_auth" S.Exit_and_streams "exact bail wordings per guard table" "none known";
    S.entry "ws-auth-no-mode-flags" "tunnel-auth" "--ws-issuer without --ws-auth" "codex_cli_websocket_tunnel_auth" S.Exit_and_streams "websocket auth flags require --ws-auth ... wording" "none known";
    S.entry "ws-auth-sha256-arg" "tunnel-auth" "--ws-token-sha256 short/non-hex/64-hex" "codex_cli_websocket_tunnel_auth" S.Exit_and_streams "64-character hex digest error or accepted" "synthetic digest only";
    S.entry "ws-authorize-capability" "tunnel-auth" "authorize_upgrade Bearer correct/wrong/missing/non-Bearer" "codex_cli_websocket_tunnel_auth" S.Exit_and_streams "401 wordings: missing/invalid header/invalid token" "synthetic token only";
    S.entry "ws-authorize-jwt-claims" "tunnel-auth" "signed bearer exp/nbf/iss/aud each failing, skew boundary" "codex_cli_websocket_tunnel_auth" S.Exit_and_streams "401 expired/not-valid-yet/issuer/audience wordings in order" "synthetic secret only";
    S.entry "ws-secret-file-rules" "tunnel-auth" "secret file empty/whitespace/<32 bytes signed secret" "codex_cli_websocket_tunnel_auth" S.Exit_and_streams "must-not-be-empty / at-least-32-bytes wordings" "synthetic files only";
    S.entry "ws-nonloopback-gate" "tunnel-auth" "bind 0.0.0.0 vs 127.0.0.1 with no-auth policy" "codex_cli_websocket_tunnel_auth" S.Golden_bytes "unauthenticated non-loopback detected only off-loopback" "none known";
    S.entry "tunnel-proxy-target-parse" "tunnel-auth" "proxy URL http/userinfo/query/non-origin/untrusted/@target/no-port" "codex_cli_websocket_tunnel_auth" S.Exit_and_streams "validation wordings in upstream order" "gateway value in code only";
    S.entry "tunnel-connect-rejection" "tunnel-auth" "CONNECT 403 plain vs Zscaler Server header, 405, 501, 200" "codex_cli_websocket_tunnel_auth" S.Golden_bytes "blocked vs rejected classification + display" "none known";
    S.entry "tunnel-ssh-destination" "tunnel-auth" "environment-id valid/invalid/missing, legacy target ipv4/port/token-file" "codex_cli_websocket_tunnel_auth" S.Exit_and_streams "headers x-portals-* or invalid/missing wordings" "none known";
    S.entry "tunnel-token-file-private" "tunnel-auth" "token file mode 0600 vs 0644, oversize, websocket+legacy target" "codex_cli_websocket_tunnel_auth" S.Exit_and_streams "token file must be private / WebSocket requires native OAuth" "synthetic token only";
    (* exec-server-cli (6) *)
    S.entry "exec-server-standalone-order" "exec-server-cli" "`codex-exec-server -c future_setting=true` legacy validation before run" "codex_cli_websocket_tunnel_auth + utils_cli" S.Exit_and_streams "1, stderr unknown-field anyhow line; arg0 helpers first" "none known";
    S.entry "exec-server-api-key-host" "exec-server-cli" "remote registration URL https openai/subdomain/localhost/example, http loopback" "codex_cli_websocket_tunnel_auth" S.Exit_and_streams "allowed vs restricted-host wording" "none known";
    S.entry "exec-server-credential-frame" "exec-server-cli" "stdin credential frame oversize/wrong-env/expired/valid" "codex_cli_websocket_tunnel_auth" S.Exit_and_streams "credential error taxonomy wordings in order" "synthetic credential only";
    S.entry "exec-server-chatgpt-stdin" "exec-server-cli" "ChatGPT stdin token non-pipe/oversize/account mismatch" "codex_cli_websocket_tunnel_auth" S.Exit_and_streams "pipe/bounded/mismatch wordings" "synthetic token only";
    S.entry "exec-server-telemetry-defaults" "exec-server-cli" "telemetry init defaults + shutdown parent-close/signal" "codex_cli_websocket_tunnel_auth" S.Golden_bytes "analytics off, log filter, service name, shutdown lines" "telemetry values in code only";
    S.entry "adjacent-inventory" "exec-server-cli" "adjacent crates file/test/dep/env inventory vs upstream tree" "codex_cli_adjacent_inventory" S.Golden_bytes "65 files, 142 tests, 92 deps, env names table" "names only, no values";
    (* root-standalone-entries (4) *)
    S.entry "root-plan-standalone-entries" "root-standalone-entries" "bin_main_plan_standalone_entries linux vs v5" "codex_cli_standalone_entries" S.Golden_bytes "v5 + 6 adjacent-entry steps" "bin/main integrator-owned";
    S.entry "root-adjacent-argv-smoke" "root-standalone-entries" "standalone_root_argv_examples 8 invocations" "codex_cli_standalone_entries" S.Exit_and_streams "per-example exit/stream/payload" "replay after hard rule";
    S.entry "root-standalone-exit-models" "root-standalone-entries" "execpolicy vs exec-server vs tcp-tunnel exit models" "codex_cli_standalone_entries" S.Exit_and_streams "clap 2 / anyhow 1 / JSON 0 separation" "none known";
    S.entry "adjacent-unit-tests-replay" "root-standalone-entries" "adjacent crate unit tests (142) replay vs occx coverage" "codex_cli_adjacent_inventory" S.Exit_and_streams "per-test status" "replay after hard rule";
  ]

let scan_entry_count_adjacent = List.length scan_entries_adjacent

let scan_entries_all = Scan_nested_help.scan_entries_all @ scan_entries_adjacent

let scan_entry_count_all = List.length scan_entries_all

let scan_categories_adjacent =
  List.sort_uniq compare
    (List.map (fun e -> e.S.se_category) scan_entries_adjacent)

let scan_count_in_category category =
  List.length
    (List.filter (fun e -> e.S.se_category = category)
       scan_entries_adjacent)

let scan_names_unique_all () =
  let names = List.map (fun e -> e.S.se_name) scan_entries_all in
  List.length (List.sort_uniq compare names) = List.length names

let render_scan_table_adjacent () =
  let header =
    "| surface | upstream | occx module | method | \
     exit/streams | known deviation |\n\
     |---|---|---|---|---|---|\n"
  in
  let rows =
    List.map
      (fun e ->
        Printf.sprintf "| %s | %s | %s | %s | %s | %s |\n"
          e.S.se_name e.S.se_upstream e.S.se_occx
          (S.scan_method_name e.S.se_method)
          e.S.se_exit e.S.se_deviation)
      scan_entries_adjacent
  in
  header ^ String.concat "" rows

let scan_adjacent_check () =
  [
    ("48 new scan entries", scan_entry_count_adjacent = 48);
    ("224 scan entries total", scan_entry_count_all = 176 + 48);
    ("scan names unique overall", scan_names_unique_all ());
    ("6 new categories", List.length scan_categories_adjacent = 6);
    ( "every new entry concrete",
      List.for_all
        (fun e ->
          e.S.se_upstream <> "" && e.S.se_exit <> "")
        scan_entries_adjacent );
    ( "table renders header plus rows",
      List.length
        (String.split_on_char '\n' (render_scan_table_adjacent ()))
      = scan_entry_count_adjacent + 3 );
  ]
