(* Cli round-18 crate goldens: insta snapshot files verbatim
   (2026-12-23, no-network/no-debug; hard rule to
   2026-12-24 07:36 CST).

   Rounds 12-17 pinned format-determined goldens (deflate,
   gzip/zlib framing, CRC/Adler, base64) and the capture
   verdict classifier, but the upstream crate's own golden
   files were never transcribed: the 27 insta .snap files
   under cli/src/snapshots, cli/src/doctor/snapshots and
   cli/tests/snapshots (upstream baseline 52baeae).  This
   module carries every one of them byte-for-byte (header
   and body; [sg_lines] rejoined with "\n" reproduces the
   file exactly, [sg_bytes] is its UTF-8 length) plus the
   insta file-format semantics needed to consume them in
   the differential loop:

   - header: "---" fence, source / assertion_line /
     expression keys (expression may wrap over indented
     continuation lines), closing "---" fence;
   - body: everything after the closing fence, verbatim,
     including the trailing newline;
   - named snapshots take their name from the file stem
     after the module-path prefix ("codex__doctor__tests__"
     etc.); the assertion site is source:assertion_line;
   - comparison is exact body equality after the site's
     own normalisation (the expression records it, e.g.
     path/error replacement in the login storage snaps,
     <ESC> substitution in doctor output colour snaps);
     a mismatch is a byte-diff verdict under the round-17
     classifier, never silently re-blessed (INSTA_UPDATE
     acceptance is a human differential-round decision).

   No credential values occur in these fixtures (checked:
   only flag names, "<redacted>" placeholders and
   [SECRETS_PATH]/[OS_ERROR] substitution markers).
   Nothing was run live (hard rule): minimum compile
   sanity only.

   Reuse: ococ lib/cli.ml, lib/json.ml and sqrequest/
   checked -- opencode shapes, no insta/codex snapshot
   wording, nothing carried verbatim per lion criterion;
   no link to ocaml_opencode_lib.  In-library reuse:
   Codex_cli_capture_goldens (verdict classifier).
   New-write share: 100% (fixture bytes are upstream
   data copied 1:1 per the copy rule). *)

type snap_golden = {
  sg_path : string; (* repo-relative, codex-rs/... *)
  sg_lines : string list; (* exact file, split on '\n' *)
  sg_bytes : int; (* UTF-8 byte length of the file *)
}

let snap_text sg = String.concat "\n" sg.sg_lines

let snap_goldens =
  [
    { sg_path = "cli/src/doctor/snapshots/codex__doctor__background__tests__configured_updater.snap";
      sg_lines =
        [
          "---";
          "source: cli/src/doctor/background.rs";
          "expression: details";
          "---";
          "update-loop pid file: CODEX_HOME/app-server-daemon/app-server-updater.pid (missing)";
          "dedicated pid file: CODEX_HOME/app-server-daemon/daemon.pid (missing)";
          "dedicated update-loop pid file: CODEX_HOME/app-server-daemon/daemon-updater.pid (missing)";
          "automatic updates: disabled (configured)";
          "update interval: 90 minutes (configured)";
          "";
        ];
      sg_bytes = 391 };
    { sg_path = "cli/src/doctor/snapshots/codex__doctor__filesystem_paths__tests__doctor_read_restricted_filesystem_paths.snap";
      sg_lines =
        [
          "---";
          "source: cli/src/doctor/filesystem_paths_tests.rs";
          "expression: \"super::super::render_human_report(&report, super::super::HumanOutputOptions\\n{ show_details: true, show_all: false, ascii: true, color_enabled: false, },)\"";
          "---";
          "Codex Doctor vtest";
          "";
          "Configuration";
          "  [ok] sandbox      configured filesystem paths listed; read restrictions prevent probes";
          "      permission profile       diagnostic";
          "      operation                resolve paths only; read/write access is not tested";
          "      probe budgets            2 seconds per path, 8 seconds total, at most 32 paths";
          "      path 1                   FIXTURE/unavailable (read); not probed (filesystem read restrictions apply)";
          "      path 1 source            permissions.diagnostic.filesystem.FIXTURE/unavailable.. in user (FIXTURE/config.toml)";
          "      path 2                   FIXTURE/unavailable/.git (write); not probed (filesystem read restrictions apply)";
          "      path 2 source            permissions.base.filesystem.FIXTURE/unavailable..git in user (FIXTURE/config.toml)";
          "      path 3                   FIXTURE/unavailable/overridden (write); not probed (filesystem read restrictions apply)";
          "      path 3 source            effective filesystem policy (entry provenance unavailable)";
          "      path 4                   FIXTURE/unavailable/subtree (read); not probed (filesystem read restrictions apply)";
          "      path 4 source            permissions.base.filesystem.FIXTURE/unavailable.subtree/** in user (FIXTURE/config.toml)";
          "      paths checked            4 of 4";
          "";
          "-------------------------------------------------------------";
          "1 ok | 0 warn | 0 fail ok";
          "";
          "--summary compact output           --all expand truncated lists";
          "--json redacted report";
          "";
        ];
      sg_bytes = 1669 };
    { sg_path = "cli/src/doctor/snapshots/codex__doctor__git__tests__reports_git_candidates_and_repo_metadata.snap";
      sg_lines =
        [
          "---";
          "source: cli/src/doctor/git.rs";
          "assertion_line: 150";
          "expression: \"super::super::render_human_report(&report, super::super::HumanOutputOptions\\n{ show_details: true, show_all: false, ascii: true, color_enabled: false, },)\"";
          "---";
          "Codex Doctor vtest";
          "";
          "Environment";
          "  [ok] git          git executable found; execution not verified";
          "      selected git             /usr/bin/git";
          "      repo detected            true";
          "      repo root                /repo";
          "      .git entry               directory";
          "      PATH entries (2)         /usr/bin/git";
          "                               /opt/bin/git";
          "      git execution            not inspected (PATH helpers are not executed)";
          "";
          "-------------------------------------------------------------";
          "1 ok | 0 warn | 0 fail ok";
          "";
          "--summary compact output           --all expand truncated lists";
          "--json redacted report";
          "";
        ];
      sg_bytes = 824 };
    { sg_path = "cli/src/doctor/snapshots/codex__doctor__output__tests__copyable_items_color.snap";
      sg_lines =
        [
          "---";
          "source: cli/src/doctor/output.rs";
          "expression: \"rendered.replace('\\\\u{1b}', \\\"<ESC>\\\")\"";
          "---";
          "  <ESC>[38;5;10m✓<ESC>[39m state        <ESC>[2m<ESC>[38;5;117m/tmp/logs_2.sqlite<ESC>[39m, <ESC>[38;5;117m~/goals_1.sqlite<ESC>[39m integrity check; try <ESC>[38;5;117m--summary<ESC>[39m or <ESC>[38;5;117mcodex doctor<ESC>[39m<ESC>[0m";
          "      <ESC>[38;5;240mlocations               <ESC>[39m see <ESC>[38;5;117m./logs<ESC>[39m, <ESC>[38;5;117m../goals<ESC>[39m. C:\\logs, D:/goals. c:\\logs, \\\\server\\share\\logs, \\\\?\\C:\\logs, \\\\?\\UNC\\server\\share\\logs, \\\\.\\pipe\\codex, \\??\\C:\\logs, \\DosDevices\\C:\\logs, \\rooted. <ESC>[38;5;117mhttp://localhost:8080<ESC>[39m: <ESC>[38;5;117mhttps://example.com<ESC>[39m; <ESC>[38;5;117mwss://example.com<ESC>[39m) and <ESC>[38;5;117m/tmp/my data/logs_2.sqlite<ESC>[39m";
          "  <ESC>[38;5;214m⚠<ESC>[39m state        <ESC>[38;5;117m/tmp/logs_2.sqlite<ESC>[39m, <ESC>[38;5;117m~/goals_1.sqlite<ESC>[39m integrity check; try <ESC>[38;5;117m--summary<ESC>[39m or <ESC>[38;5;117mcodex doctor<ESC>[39m";
          "      <ESC>[38;5;240mlocations               <ESC>[39m see <ESC>[38;5;117m./logs<ESC>[39m, <ESC>[38;5;117m../goals<ESC>[39m. C:\\logs, D:/goals. c:\\logs, \\\\server\\share\\logs, \\\\?\\C:\\logs, \\\\?\\UNC\\server\\share\\logs, \\\\.\\pipe\\codex, \\??\\C:\\logs, \\DosDevices\\C:\\logs, \\rooted. <ESC>[38;5;117mhttp://localhost:8080<ESC>[39m: <ESC>[38;5;117mhttps://example.com<ESC>[39m; <ESC>[38;5;117mwss://example.com<ESC>[39m) and <ESC>[38;5;117m/tmp/my data/logs_2.sqlite<ESC>[39m";
          "  <ESC>[38;5;196m✗<ESC>[39m state        <ESC>[38;5;196m/tmp/logs_2.sqlite<ESC>[39m, <ESC>[38;5;196m~/goals_1.sqlite<ESC>[39m integrity check; try <ESC>[38;5;117m--summary<ESC>[39m or <ESC>[38;5;117mcodex doctor<ESC>[39m";
          "      <ESC>[38;5;240mlocations               <ESC>[39m see <ESC>[38;5;196m./logs<ESC>[39m, <ESC>[38;5;196m../goals<ESC>[39m. C:\\logs, D:/goals. c:\\logs, \\\\server\\share\\logs, \\\\?\\C:\\logs, \\\\?\\UNC\\server\\share\\logs, \\\\.\\pipe\\codex, \\??\\C:\\logs, \\DosDevices\\C:\\logs, \\rooted. <ESC>[38;5;196mhttp://localhost:8080<ESC>[39m: <ESC>[38;5;196mhttps://example.com<ESC>[39m; <ESC>[38;5;196mwss://example.com<ESC>[39m) and <ESC>[38;5;196m/tmp/my data/logs_2.sqlite<ESC>[39m";
          "";
        ];
      sg_bytes = 2167 };
    { sg_path = "cli/src/doctor/snapshots/codex__doctor__output__tests__copyable_items_color_windows.snap";
      sg_lines =
        [
          "---";
          "source: cli/src/doctor/output.rs";
          "expression: \"rendered.replace('\\\\u{1b}', \\\"<ESC>\\\")\"";
          "---";
          "  <ESC>[38;5;10m✓<ESC>[39m state        <ESC>[2m<ESC>[38;5;117m/tmp/logs_2.sqlite<ESC>[39m, <ESC>[38;5;117m~/goals_1.sqlite<ESC>[39m integrity check; try <ESC>[38;5;117m--summary<ESC>[39m or <ESC>[38;5;117mcodex doctor<ESC>[39m<ESC>[0m";
          "      <ESC>[38;5;240mlocations               <ESC>[39m see <ESC>[38;5;117m./logs<ESC>[39m, <ESC>[38;5;117m../goals<ESC>[39m. <ESC>[38;5;117mC:\\logs<ESC>[39m, <ESC>[38;5;117mD:/goals<ESC>[39m. <ESC>[38;5;117mc:\\logs<ESC>[39m, <ESC>[38;5;117m\\\\server\\share\\logs<ESC>[39m, <ESC>[38;5;117m\\\\?\\C:\\logs<ESC>[39m, <ESC>[38;5;117m\\\\?\\UNC\\server\\share\\logs<ESC>[39m, <ESC>[38;5;117m\\\\.\\pipe\\codex<ESC>[39m, <ESC>[38;5;117m\\??\\C:\\logs<ESC>[39m, \\DosDevices\\C:\\logs, \\rooted. <ESC>[38;5;117mhttp://localhost:8080<ESC>[39m: <ESC>[38;5;117mhttps://example.com<ESC>[39m; <ESC>[38;5;117mwss://example.com<ESC>[39m) and <ESC>[38;5;117m/tmp/my data/logs_2.sqlite<ESC>[39m";
          "  <ESC>[38;5;214m⚠<ESC>[39m state        <ESC>[38;5;117m/tmp/logs_2.sqlite<ESC>[39m, <ESC>[38;5;117m~/goals_1.sqlite<ESC>[39m integrity check; try <ESC>[38;5;117m--summary<ESC>[39m or <ESC>[38;5;117mcodex doctor<ESC>[39m";
          "      <ESC>[38;5;240mlocations               <ESC>[39m see <ESC>[38;5;117m./logs<ESC>[39m, <ESC>[38;5;117m../goals<ESC>[39m. <ESC>[38;5;117mC:\\logs<ESC>[39m, <ESC>[38;5;117mD:/goals<ESC>[39m. <ESC>[38;5;117mc:\\logs<ESC>[39m, <ESC>[38;5;117m\\\\server\\share\\logs<ESC>[39m, <ESC>[38;5;117m\\\\?\\C:\\logs<ESC>[39m, <ESC>[38;5;117m\\\\?\\UNC\\server\\share\\logs<ESC>[39m, <ESC>[38;5;117m\\\\.\\pipe\\codex<ESC>[39m, <ESC>[38;5;117m\\??\\C:\\logs<ESC>[39m, \\DosDevices\\C:\\logs, \\rooted. <ESC>[38;5;117mhttp://localhost:8080<ESC>[39m: <ESC>[38;5;117mhttps://example.com<ESC>[39m; <ESC>[38;5;117mwss://example.com<ESC>[39m) and <ESC>[38;5;117m/tmp/my data/logs_2.sqlite<ESC>[39m";
          "  <ESC>[38;5;196m✗<ESC>[39m state        <ESC>[38;5;196m/tmp/logs_2.sqlite<ESC>[39m, <ESC>[38;5;196m~/goals_1.sqlite<ESC>[39m integrity check; try <ESC>[38;5;117m--summary<ESC>[39m or <ESC>[38;5;117mcodex doctor<ESC>[39m";
          "      <ESC>[38;5;240mlocations               <ESC>[39m see <ESC>[38;5;196m./logs<ESC>[39m, <ESC>[38;5;196m../goals<ESC>[39m. <ESC>[38;5;196mC:\\logs<ESC>[39m, <ESC>[38;5;196mD:/goals<ESC>[39m. <ESC>[38;5;196mc:\\logs<ESC>[39m, <ESC>[38;5;196m\\\\server\\share\\logs<ESC>[39m, <ESC>[38;5;196m\\\\?\\C:\\logs<ESC>[39m, <ESC>[38;5;196m\\\\?\\UNC\\server\\share\\logs<ESC>[39m, <ESC>[38;5;196m\\\\.\\pipe\\codex<ESC>[39m, <ESC>[38;5;196m\\??\\C:\\logs<ESC>[39m, \\DosDevices\\C:\\logs, \\rooted. <ESC>[38;5;196mhttp://localhost:8080<ESC>[39m: <ESC>[38;5;196mhttps://example.com<ESC>[39m; <ESC>[38;5;196mwss://example.com<ESC>[39m) and <ESC>[38;5;196m/tmp/my data/logs_2.sqlite<ESC>[39m";
          "";
        ];
      sg_bytes = 2743 };
    { sg_path = "cli/src/doctor/snapshots/codex__doctor__output__tests__doctor_human_report_environment_rows.snap";
      sg_lines =
        [
          "---";
          "source: cli/src/doctor/output.rs";
          "expression: \"render_human_report(&report, detailed_no_color_unicode_options())\"";
          "---";
          "Codex Doctor v0.0.0";
          "";
          "Notes";
          "   ↑ desktop      build 123 available (ready to install)";
          "   ⚠ terminal     narrow terminal";
          "   ✗ auth         token expired - Run `codex login`.";
          "   ✗ network      provider is unreachable - A macOS system proxy is configured but unused. If your organization requires it, ask your administrator whether to enable the experimental System proxy setting in `/experimental` or with `codex features enable respect_system_proxy`. Restart Codex after changing this setting.";
          "   ⚠ git          this worktree is not on a Windows Dev Drive - create a trusted Windows Dev Drive: https://learn.microsoft.com/en-us/windows/dev-drive/";
          "   ⚠ security     Microsoft Defender can interfere with Codex. Verify Codex exclusions.";
          "─────────────────────────────────────────────────────────────";
          "";
          "Environment";
          "  ✓ system       en-US";
          "      os                       macOS 15.0";
          "      OS language              en-US";
          "      VISUAL                   code --wait";
          "      EDITOR                   vim";
          "      PAGER                    less -R";
          "      GIT_PAGER                delta";
          "      GH_PAGER                 less";
          "      LESS                     -FRX";
          "  ✓ disk         sufficient free disk space (42.0 GiB)";
          "  ⚠ security     Microsoft Defender can interfere with Codex. Verify Codex exclusions.";
          "      endpoint products        Microsoft Defender";
          "      exclusion targets        verified Codex app and required helpers";
          "    ▸ Codex exclusions         not verified (expected Codex application and helper exclusions)";
          "    → Microsoft Defender: Add a certificate or executable-path exclusion for Codex and its helpers. If Attack Surface Reduction blocks Codex, add a rule exclusion. If Controlled Folder Access blocks Codex, allow the app.";
          "  ✓ runtime      running local build on darwin-arm64";
          "  ✓ install      consistent";
          "      managed by               npm: no · bun: no · pnpm: no · Vite+: no · package root —";
          "  ✓ search       search is OK (bundled)";
          "  ✓ git          git version 2.54.0";
          "      selected git             /usr/bin/git";
          "      version                  git version 2.54.0";
          "      repo detected            true";
          "  ⚠ git          this worktree is not on a Windows Dev Drive — create a trusted Windows Dev Drive: https://learn.microsoft.com/en-us/windows/dev-drive/";
          "  ⚠ terminal     narrow terminal";
          "  ✓ title        default · project codex";
          "      title source             default";
          "      title items              activity, project-name";
          "      project value            codex";
          "  ✓ state        state paths inspectable";
          "";
          "Configuration";
          "  ✓ config       loaded";
          "      feature flags            0 enabled · 0 overridden";
          "      configured TUI mode      fullscreen";
          "  ✗ auth         token expired — Run `codex login`.";
          "      OPENAI_API_KEY           present";
          "";
          "Desktop App";
          "  ✓ desktop      the desktop application is installed";
          "      version                  1.2.3";
          "      running                  true";
          "      log directory            $HOME/Library/Logs/com.openai.codex";
          "  ✓ desktop      the desktop app-server initialized successfully";
          "";
          "Updates";
          "  ✓ updates      update configuration is locally consistent";
          "      desktop update status    ready to install";
          "      desktop latest build     123";
          "";
          "Connectivity";
          "  ✓ network      network environment readable";
          "  ✗ network      provider is unreachable — A macOS system proxy is configured but unused. If your organization requires it, ask your administrator whether to enable the experimental System proxy setting in `/experimental` or with `codex features enable respect_system_proxy`. Restart Codex after changing this setting.";
          "  ✓ websocket    Responses WebSocket handshake succeeded";
          "  ✓ reachability active provider endpoints are reachable over HTTP";
          "";
          "Background Server";
          "  ✓ app-server   background server is not running";
          "";
          "─────────────────────────────────────────────────────────────";
          "16 ok · 6 notes · 3 warn · 2 fail failed";
          "";
          "--summary compact output           --all expand truncated lists";
          "--json redacted report";
          "";
        ];
      sg_bytes = 4343 };
    { sg_path = "cli/src/doctor/snapshots/codex__doctor__output__tests__missing_env_diagnostics.snap";
      sg_lines =
        [
          "---";
          "source: cli/src/doctor/output.rs";
          "expression: \"render_human_report(&report, detailed_all_no_color_unicode_options())\"";
          "---";
          "Codex Doctor v0.0.0";
          "";
          "Notes";
          "   ⚠ mcp          missing inputs";
          "─────────────────────────────────────────────────────────────";
          "";
          "Configuration";
          "  ⚠ mcp          missing inputs";
          "      demo                     bearer token env var DOCS_TOKEN is not set";
          "      DEMO                     header env var DOCS_SECRET is not set";
          "      stdio                    env var DOCS_TOKEN is not set";
          "      npm:@modelcontextprotocol/server-sequential.thinking env var DOCS_TOKEN is not set";
          "      typo                     bearer token env var <redacted> is not set";
          "";
          "─────────────────────────────────────────────────────────────";
          "0 ok · 1 notes · 1 warn · 0 fail degraded";
          "";
          "--summary compact output           --all expand truncated lists";
          "--json redacted report";
          "";
        ];
      sg_bytes = 1105 };
    { sg_path = "cli/src/snapshots/codex__doctor__tests__doctor_dumb_non_interactive_human.snap";
      sg_lines =
        [
          "---";
          "source: cli/src/doctor.rs";
          "expression: \"render_human_report(&report, HumanOutputOptions\\n{ show_details: true, show_all: true, ascii: true, color_enabled: false, })\"";
          "---";
          "Codex Doctor v0.0.0";
          "";
          "Notes";
          "   [!!] terminal     TERM=dumb - colors and cursor control are disabled in this non-interactive run";
          "-------------------------------------------------------------";
          "";
          "Environment";
          "  [!!] terminal     TERM=dumb - colors and cursor control are disabled in this non-interactive run";
          "      terminal                 dumb";
          "      TERM                     dumb";
          "      stdin is terminal        false";
          "      stdout is terminal       false";
          "      stderr is terminal       false";
          "      terminal size            120x40";
          "      color output             disabled (TERM=dumb)";
          "";
          "-------------------------------------------------------------";
          "0 ok | 1 notes | 1 warn | 0 fail degraded";
          "";
          "--summary compact output           --all expand truncated lists";
          "--json redacted report";
          "";
        ];
      sg_bytes = 940 };
    { sg_path = "cli/src/snapshots/codex__doctor__tests__terminal_check_prioritizes_unreadable_terminfo_over_warnings.snap";
      sg_lines =
        [
          "---";
          "source: cli/src/doctor.rs";
          "expression: \"render_human_report(&DoctorReport\\n{\\n    schema_version: 1, generated_at: \\\"0s since unix epoch\\\".to_string(),\\n    overall_status: check.status, codex_version: \\\"0.0.0\\\".to_string(), checks:\\n    vec![check],\\n}, HumanOutputOptions\\n{ show_details: false, show_all: false, ascii: true, color_enabled: false, })\"";
          "---";
          "Codex Doctor v0.0.0";
          "";
          "Notes";
          "   [XX] terminal     3 issues - TERMINFO unreadable - terminal capabilities are unknown; TERM=dumb - colors and cursor control are disabled in this non-interactive run";
          "-------------------------------------------------------------";
          "";
          "Environment";
          "  [XX] terminal     3 issues - TERMINFO unreadable - terminal capabilities are unknown; TERM=dumb - colors and cursor control are disabled in this non-interactive run";
          "";
          "-------------------------------------------------------------";
          "0 ok | 1 notes | 0 warn | 1 fail failed";
          "";
          "Run codex doctor without --summary for detailed diagnostics.";
          "--all expand truncated lists       --json redacted report";
          "";
        ];
      sg_bytes = 1021 };
    { sg_path = "cli/src/snapshots/codex__doctor__tests__websocket_probe_human_output.snap";
      sg_lines =
        [
          "---";
          "source: cli/src/doctor.rs";
          "expression: rendered";
          "---";
          "successful handshake";
          "Codex Doctor v0.0.0";
          "";
          "Connectivity";
          "  [ok] network      network environment is readable";
          "      HTTPS proxy              not set";
          "  [ok] websocket    Responses WebSocket handshake succeeded";
          "      handshake result         HTTP 101";
          "      reasoning header         true";
          "      server model present     true";
          "  [ok] reachability active provider endpoints are reachable over HTTP";
          "      OpenAI endpoint          HTTP 200";
          "";
          "-------------------------------------------------------------";
          "3 ok | 0 warn | 0 fail ok";
          "";
          "--summary compact output           --all expand truncated lists";
          "--json redacted report";
          "";
          "immediate close";
          "Codex Doctor v0.0.0";
          "";
          "Notes";
          "   [!!] websocket    Responses WebSocket closed immediately after handshake - Check proxy, VPN, firewall, DNS, custom CA, and WebSocket policy support.";
          "-------------------------------------------------------------";
          "";
          "Connectivity";
          "  [ok] network      network environment is readable";
          "      HTTPS proxy              not set";
          "  [!!] websocket    Responses WebSocket closed immediately after handshake - Check proxy, VPN, firewall, DNS, custom CA, and WebSocket policy support.";
          "      handshake result         HTTP 101";
          "      immediate close code     1008";
          "      immediate close reason   present (redacted)";
          "  [ok] reachability active provider endpoints are reachable over HTTP";
          "      OpenAI endpoint          HTTP 200";
          "";
          "-------------------------------------------------------------";
          "2 ok | 1 notes | 1 warn | 0 fail degraded";
          "";
          "--summary compact output           --all expand truncated lists";
          "--json redacted report";
          "";
          "stream failure";
          "Codex Doctor v0.0.0";
          "";
          "Notes";
          "   [!!] websocket    Responses WebSocket failed; HTTPS fallback may still work - Check proxy, VPN, firewall, DNS, custom CA, and WebSocket policy support.";
          "-------------------------------------------------------------";
          "";
          "Connectivity";
          "  [ok] network      network environment is readable";
          "      HTTPS proxy              not set";
          "  [!!] websocket    Responses WebSocket failed; HTTPS fallback may still work - Check proxy, VPN, firewall, DNS, custom CA, and WebSocket policy support.";
          "      endpoint                 wss://example.com/responses";
          "      handshake stream error   [redacted]";
          "  [ok] reachability active provider endpoints are reachable over HTTP";
          "      OpenAI endpoint          HTTP 200";
          "";
          "-------------------------------------------------------------";
          "2 ok | 1 notes | 1 warn | 0 fail degraded";
          "";
          "--summary compact output           --all expand truncated lists";
          "--json redacted report";
          "";
        ];
      sg_bytes = 2526 };
    { sg_path = "cli/src/snapshots/codex__exec_server_args_tests__exec_server_help_documents_remote_options.snap";
      sg_lines =
        [
          "---";
          "source: cli/src/exec_server_args_tests.rs";
          "expression: help_text";
          "---";
          "[EXPERIMENTAL] Run the standalone exec-server service";
          "";
          "Usage: codex exec-server [OPTIONS] [COMMAND]";
          "";
          "Commands:";
          "  forward  Register an existing WebSocket exec-server as a remote environment";
          "  help     Print this message or the help of the given subcommand(s)";
          "";
          "Options:";
          "  -c, --config <key=value>";
          "          Deprecated. Override a legacy configuration key.";
          "";
          "          Prefer a dedicated flag or set the key in `config.toml`. Use dotted";
          "          paths for nested keys. Values are parsed as TOML or, if parsing fails,";
          "          as literal strings.";
          "";
          "      --enable <FEATURE>";
          "          Enable a feature (repeatable)";
          "";
          "      --strict-config";
          "          Error out when config.toml contains fields that are not recognized by";
          "          this version of Codex";
          "";
          "      --disable <FEATURE>";
          "          Disable a feature (repeatable)";
          "";
          "      --linux-sandbox-pid-namespace <MODE>";
          "          Linux PID namespace: isolate (default) or inherit. Inherit allows";
          "          signals to other same-UID processes; enable only when provisioning a";
          "          dedicated environment";
          "";
          "          [default: isolate]";
          "";
          "      --linux-sandbox-transparent-tcp";
          "          Route managed Linux sandbox TCP through the SOCKS proxy";
          "";
          "      --tcp-upstream-proxy <HOST:PORT>";
          "          Require this HTTP CONNECT proxy for raw TCP from the managed SOCKS";
          "          listener";
          "";
          "      --proxy-private-ips-via-upstream";
          "          Allow permitted private IP destinations to use the configured upstream";
          "          proxy. If no valid upstream proxy applies to the request protocol,";
          "          connect directly. Loopback stays local. This flag does not require";
          "          upstream routing";
          "";
          "          [env: CODEX_EXEC_SERVER_PROXY_PRIVATE_IPS_VIA_UPSTREAM]";
          "";
          "      --concurrent-requests <COUNT>";
          "          Concurrent requests per connection. Use 1 for sequential processing";
          "";
          "          [default: 32]";
          "";
          "      --listen <URL>";
          "          Transport endpoint URL. Supported values: `ws://IP:PORT` (default),";
          "          `stdio`, `stdio://`, `stdio-mux`";
          "";
          "      --ws-auth <MODE>";
          "          Authentication mode for incoming WebSocket connections";
          "";
          "          [possible values: capability-token, signed-bearer-token]";
          "";
          "      --ws-token-file <PATH>";
          "          Absolute path to the capability-token file";
          "";
          "      --ws-token-sha256 <HEX>";
          "          Hex-encoded SHA-256 digest of the capability token";
          "";
          "      --ws-shared-secret-file <PATH>";
          "          Absolute path to the shared secret file for signed JWT bearer tokens";
          "";
          "      --ws-issuer <ISSUER>";
          "          Expected issuer for signed JWT bearer tokens";
          "";
          "      --ws-audience <AUDIENCE>";
          "          Expected audience for signed JWT bearer tokens";
          "";
          "      --ws-max-clock-skew-seconds <SECONDS>";
          "          Maximum clock skew when validating signed JWT bearer tokens";
          "";
          "      --remote <URL>";
          "          Register this exec-server as a remote environment using the given base";
          "          URL";
          "";
          "      --remote-transport <REMOTE_TRANSPORT>";
          "          Transport used for the remote executor connection";
          "";
          "          [default: noise]";
          "          [possible values: noise, direct]";
          "";
          "      --environment-id <ID>";
          "          Environment id to attach to when registering remotely";
          "";
          "      --name <NAME>";
          "          Human-readable environment name";
          "";
          "      --use-agent-identity-auth";
          "          Use Agent Identity auth from CODEX_ACCESS_TOKEN for remote";
          "          registration";
          "";
          "      --registration-bearer-stdin";
          "          Read one registration bearer from stdin";
          "";
          "      --executor-credential-stdin";
          "          Read rotating executor credentials from stdin; exit when the pipe";
          "          closes";
          "";
          "      --chatgpt-token-stdin";
          "          Read a ChatGPT access token from stdin for HTTPS registration";
          "";
          "      --chatgpt-account-id <ID>";
          "          ChatGPT account ID. Must match the token's account claim when present";
          "";
          "      --aws-sigv4";
          "          Sign Direct registration and WebSocket handshake requests with AWS";
          "          SigV4";
          "";
          "      --aws-profile <PROFILE>";
          "          AWS profile used for SigV4 authentication";
          "";
          "      --aws-region <REGION>";
          "          AWS signing region. Uses the SDK region chain when omitted";
          "";
          "      --aws-service <SERVICE>";
          "          AWS signing service";
          "";
          "          [default: execute-api]";
          "";
          "      --exit-on-stdin-close";
          "          Exit when the parent-owned standard-input pipe closes";
          "";
          "          [env: CODEX_EXEC_SERVER_EXIT_ON_STDIN_CLOSE]";
          "";
          "  -h, --help";
          "          Print help (see a summary with '-h')";
          "";
        ];
      sg_bytes = 4374 };
    { sg_path = "cli/src/snapshots/codex__tests__unsupported_worktree_commands.snap";
      sg_lines =
        [
          "---";
          "source: cli/src/main.rs";
          "assertion_line: 3324";
          "expression: \"errors.join(\\\"\\\\n\\\")\"";
          "---";
          "codex --worktree login: `--worktree` supports new interactive sessions, `codex fork`, `codex exec`, and `codex exec fork`";
          "codex fork --worktree: `codex fork --worktree` requires an explicit session ID";
          "codex fork --worktree --last: `codex fork --worktree` requires an explicit session ID";
          "codex exec resume --worktree session: `--worktree` cannot resume an existing session; use `codex exec fork --worktree`";
          "codex exec review --worktree: `--worktree` is not supported for code review";
          "codex resume --worktree session: `--worktree` supports new interactive sessions, `codex fork`, `codex exec`, and `codex exec fork`";
          "codex archive session --worktree: `--worktree` supports new interactive sessions, `codex fork`, `codex exec`, and `codex exec fork`";
          "codex queue --thread session --message hi --worktree: `--worktree` supports new interactive sessions, `codex fork`, `codex exec`, and `codex exec fork`";
          "";
        ];
      sg_bytes = 985 };
    { sg_path = "cli/src/snapshots/codex_cli__login__storage_tests__login_default_filter_records_sanitized_storage_fallback.snap";
      sg_lines =
        [
          "---";
          "source: cli/src/login_storage_tests.rs";
          "expression: \"logs.replace(secrets_path.to_str().unwrap(),\\n\\\"[SECRETS_PATH]\\\").replace(&cause,\\n\\\"[OS_ERROR]\\\").replace(\\\"secure_error=\\\\\\\"access_denied\\\\\\\"\\\",\\n\\\"secure_error=\\\\\\\"[OS_ERROR_CATEGORY]\\\\\\\"\\\").replace(\\\"secure_error=\\\\\\\"other\\\\\\\"\\\",\\n\\\"secure_error=\\\\\\\"[OS_ERROR_CATEGORY]\\\\\\\"\\\")\"";
          "---";
          " WARN codex_login::auth::storage: failed to save auth to keyring, falling back to file storage: failed to write OAuth tokens to encrypted auth storage: failed to read secrets file at [SECRETS_PATH]: [OS_ERROR]";
          " WARN codex_otel::auth_storage: credential storage file fallback completed credential_kind=\"codex\" store_mode=\"auto\" selected_store=\"secrets\" actual_store=\"file\" operation=\"save\" secure_outcome=\"error\" outcome=\"success\" fallback_reason=\"secure_error\" secure_error=\"[OS_ERROR_CATEGORY]\" storage_phase=\"policy\" originator=\"none\"";
          "";
        ];
      sg_bytes = 879 };
    { sg_path = "cli/src/snapshots/codex_cli__login__storage_tests__login_storage_error_displays_context_and_cause.snap";
      sg_lines =
        [
          "---";
          "source: cli/src/login_storage_tests.rs";
          "expression: \"message.replace(secrets_path.to_str().unwrap(),\\n\\\"[SECRETS_PATH]\\\").replace(&cause, \\\"[OS_ERROR]\\\")\"";
          "---";
          "failed to write OAuth tokens to encrypted auth storage: failed to read secrets file at [SECRETS_PATH]: [OS_ERROR]";
          "";
        ];
      sg_bytes = 276 };
    { sg_path = "cli/tests/snapshots/daemon_startup__agents_overview_before_folder_consent.snap";
      sg_lines =
        [
          "---";
          "source: cli/tests/daemon_startup.rs";
          "expression: transition";
          "---";
          "  Agent command center  Group: Project  ^g";
          "   All 0   Needs you 0   Working 0   Ready 0   Inactive 0                                         tab/shift+tab filter";
          "  ────────────────────────────────────────────────────────────────────────────────────────────────────────────────────";
          "  No tasks yet                                                                │";
          "                                                                              │";
          "                                                                              │";
          "                                                                              │";
          "                                                                              │";
          "                                                                              │";
          "                                                                              │";
          "                                                                              │";
          "                                                                              │";
          "                                                                              │";
          "                                                                              │";
          "                                                                              │";
          "                                                                              │";
          "                                                                              │";
          "                                                                              │";
          "                                                                              │";
          "                                                                              │";
          "                                                                              │";
          "                                                                              │";
          "                                                                              │";
          "                                                                              │";
          "                                                                              │";
          "                                                                              │";
          "                                                                              │";
          "                                                                              │";
          "                                                                              │";
          "                                                                              │";
          "                                                                              │";
          "                                                                              │";
          "                                                                              │";
          "                                                                              │";
          "                                                                              │";
          "                                                                              │";
          "                                                                              │";
          "                                                                              │";
          "                                                                              │";
          "  ? help · ↑/↓ move · enter open · n new";
          "";
          "--- Start a task ---";
          "";
          "";
          "  Folder access";
          "  [WORKSPACE]";
          "";
          "  Config, hooks, and exec policies from untrusted folders stay disabled. Trusted project folders can still contribute";
          "  settings. Skills still load, and tools follow your permission settings. Opening will not change saved trust.";
          "";
          "› 1. Open restricted";
          "  2. Back to Agent Command Center";
          "";
          "  enter continue · esc back";
          "";
        ];
      sg_bytes = 3952 };
    { sg_path = "cli/tests/snapshots/daemon_startup__restrictive_launcher_warning.snap";
      sg_lines =
        [
          "---";
          "source: cli/tests/daemon_startup.rs";
          "assertion_line: 325";
          "expression: warning.trim()";
          "---";
          "⚠ Running without the shared background server: this Windows launcher requires embedded mode.";
          "";
        ];
      sg_bytes = 187 };
    { sg_path = "cli/tests/snapshots/doctor_enterprise_network__network_only_config_failure_human_output.snap";
      sg_lines =
        [
          "---";
          "source: cli/tests/doctor_enterprise_network.rs";
          "expression: stdout";
          "---";
          "Codex Doctor v0.0.0";
          "";
          "Notes";
          "   [XX] config       config could not be loaded - Fix the reported config error, then rerun codex doctor.";
          "-------------------------------------------------------------";
          "";
          "Configuration";
          "  [XX] config       config could not be loaded - Fix the reported config error, then rerun codex doctor.";
          "      feature flags            0 enabled · 0 overridden";
          "      error                    invalid configuration";
          "      file                     <CODEX_HOME>/config.toml";
          "      line                     1";
          "      column                   18";
          "      network diagnostics      effective network configuration is unavailable";
          "";
          "-------------------------------------------------------------";
          "0 ok | 1 notes | 0 warn | 1 fail failed";
          "";
          "--summary compact output           --all expand truncated lists";
          "--json redacted report";
          "";
        ];
      sg_bytes = 891 };
    { sg_path = "cli/tests/snapshots/doctor_enterprise_network__network_only_human_output.snap";
      sg_lines =
        [
          "---";
          "source: cli/tests/doctor_enterprise_network.rs";
          "expression: stdout";
          "---";
          "Codex Doctor v0.0.0";
          "";
          "Configuration";
          "  [ok] config       loaded";
          "";
          "Connectivity";
          "  [ok] network      network-related environment looks readable";
          "  [ok] websocket    Responses WebSocket is not enabled for the active provider";
          "  [ok] reachability active provider endpoints are reachable over HTTP";
          "";
          "-------------------------------------------------------------";
          "4 ok | 0 warn | 0 fail ok";
          "";
          "Run codex doctor without --summary for detailed diagnostics.";
          "--all expand truncated lists       --json redacted report";
          "";
        ];
      sg_bytes = 571 };
    { sg_path = "cli/tests/snapshots/doctor_path_safety__doctor_config_error_location.snap";
      sg_lines =
        [
          "---";
          "source: cli/tests/doctor_path_safety.rs";
          "expression: \"serde_json::to_string_pretty(&check)?\"";
          "---";
          "{";
          "  \"category\": \"config\",";
          "  \"details\": {";
          "    \"column\": \"42\",";
          "    \"error\": \"invalid configuration\",";
          "    \"file\": \"FIXTURE/home/config.toml\",";
          "    \"line\": \"1\"";
          "  },";
          "  \"id\": \"config.load\",";
          "  \"remediation\": \"Fix the reported config error, then rerun codex doctor.\",";
          "  \"status\": \"fail\",";
          "  \"summary\": \"config could not be loaded\"";
          "}";
          "";
        ];
      sg_bytes = 423 };
    { sg_path = "cli/tests/snapshots/doctor_path_safety__doctor_config_invalid_data.snap";
      sg_lines =
        [
          "---";
          "source: cli/tests/doctor_path_safety.rs";
          "expression: \"serde_json::to_string_pretty(&check)?\"";
          "---";
          "{";
          "  \"category\": \"config\",";
          "  \"details\": {";
          "    \"error\": \"invalid data\"";
          "  },";
          "  \"id\": \"config.load\",";
          "  \"remediation\": \"Fix the reported config error, then rerun codex doctor.\",";
          "  \"status\": \"fail\",";
          "  \"summary\": \"config could not be loaded\"";
          "}";
          "";
        ];
      sg_bytes = 337 };
    { sg_path = "cli/tests/snapshots/doctor_path_safety__doctor_config_not_found.snap";
      sg_lines =
        [
          "---";
          "source: cli/tests/doctor_path_safety.rs";
          "expression: \"serde_json::to_string_pretty(&check)?\"";
          "---";
          "{";
          "  \"category\": \"config\",";
          "  \"details\": {";
          "    \"error\": \"entity not found\"";
          "  },";
          "  \"id\": \"config.load\",";
          "  \"remediation\": \"Fix the reported config error, then rerun codex doctor.\",";
          "  \"status\": \"fail\",";
          "  \"summary\": \"config could not be loaded\"";
          "}";
          "";
        ];
      sg_bytes = 341 };
    { sg_path = "cli/tests/snapshots/doctor_path_safety__doctor_configured_filesystem_paths.snap";
      sg_lines =
        [
          "---";
          "source: cli/tests/doctor_path_safety.rs";
          "expression: \"serde_json::to_string_pretty(&details)?\"";
          "---";
          "{";
          "  \"operation\": \"resolve paths only; read/write access is not tested\",";
          "  \"path 1\": \"FIXTURE/workspace/probe-existing (read); path resolved (read/write access not tested)\",";
          "  \"path 1 source\": \"permissions.diagnostic.filesystem.FIXTURE/workspace/probe-existing in user (FIXTURE/home/config.toml)\",";
          "  \"path 2\": \"FIXTURE/workspace/probe-missing (write); missing (may be intentional)\",";
          "  \"path 2 source\": \"permissions.diagnostic.filesystem.FIXTURE/workspace/probe-missing in user (FIXTURE/home/config.toml)\",";
          "  \"paths checked\": \"2 of 2\",";
          "  \"permission profile\": \"diagnostic\",";
          "  \"probe budgets\": \"2 seconds per path, 8 seconds total, at most 32 paths\"";
          "}";
          "";
        ];
      sg_bytes = 751 };
    { sg_path = "cli/tests/snapshots/doctor_path_safety__doctor_configured_filesystem_paths_windows.snap";
      sg_lines =
        [
          "---";
          "source: cli/tests/doctor_path_safety.rs";
          "expression: \"serde_json::to_string_pretty(&details)?\"";
          "---";
          "{";
          "  \"operation\": \"resolve paths only; read/write access is not tested\",";
          "  \"path 1\": \"FIXTURE/workspace/probe-existing (read); not probed on Windows (network authentication risk)\",";
          "  \"path 1 source\": \"permissions.diagnostic.filesystem.FIXTURE/workspace/probe-existing in user (FIXTURE/home/config.toml)\",";
          "  \"path 2\": \"FIXTURE/workspace/probe-missing (write); not probed on Windows (network authentication risk)\",";
          "  \"path 2 source\": \"permissions.diagnostic.filesystem.FIXTURE/workspace/probe-missing in user (FIXTURE/home/config.toml)\",";
          "  \"paths checked\": \"2 of 2\",";
          "  \"permission profile\": \"diagnostic\",";
          "  \"probe budgets\": \"2 seconds per path, 8 seconds total, at most 32 paths\"";
          "}";
          "";
        ];
      sg_bytes = 781 };
    { sg_path = "cli/tests/snapshots/doctor_path_safety__doctor_failed_log_database.snap";
      sg_lines =
        [
          "---";
          "source: cli/tests/doctor_path_safety.rs";
          "expression: state_row";
          "---";
          "  [XX] state        FIXTURE/sqlite/logs_2.sqlite database failed integrity check";
          "    -> Move the damaged SQLite database aside, then restart the interactive CLI or app server so it can rebuild that runtime database from saved data. Other entry points may not rebuild automatically.";
          "";
        ];
      sg_bytes = 352 };
    { sg_path = "cli/tests/snapshots/doctor_path_safety__doctor_failed_multiple_databases.snap";
      sg_lines =
        [
          "---";
          "source: cli/tests/doctor_path_safety.rs";
          "expression: state_row";
          "---";
          "  [XX] state        FIXTURE/sqlite/logs_2.sqlite, FIXTURE/sqlite/goals_1.sqlite databases failed integrity check";
          "    -> Move the damaged SQLite database aside, then restart the interactive CLI or app server so it can rebuild that runtime database from saved data. Other entry points may not rebuild automatically.";
          "";
        ];
      sg_bytes = 384 };
    { sg_path = "cli/tests/snapshots/features__mcp_list_reports_invalid_keybinding_reason.snap";
      sg_lines =
        [
          "---";
          "source: cli/tests/features.rs";
          "expression: output";
          "---";
          "Error: failed to load bootstrap configuration";
          "";
          "Caused by:";
          "    unknown key `backslash` in keybinding `backslash`. Use a printable character (for example `a`), function keys (`f1`-`f24`), or one of: enter, tab, backspace, esc, delete, arrows, home/end, page-up/page-down, space, minus.";
          "    See the Codex keymap documentation for supported actions and examples.";
          "    in `tui.keymap.editor.insert_newline`";
          "";
        ];
      sg_bytes = 458 };
    { sg_path = "cli/tests/snapshots/features__remote_start_rejects_add_dir_before_connecting.snap";
      sg_lines =
        [
          "---";
          "source: cli/tests/features.rs";
          "expression: \"String::from_utf8(output)?\"";
          "---";
          "Error: --add-dir is not supported with --remote. Configure additional workspace roots on the server.";
          "";
        ];
      sg_bytes = 180 };
  ]

let snap_golden_count = List.length snap_goldens

let snap_total_bytes =
  List.fold_left (fun acc sg -> acc + sg.sg_bytes) 0 snap_goldens

(* ---- insta header parsing ---- *)

type snap_header = {
  sh_source : string;
  sh_assertion_line : int option;
  sh_expression : string;
  sh_body : string;
}

let starts_with prefix s =
  let lp = String.length prefix in
  String.length s >= lp && String.sub s 0 lp = prefix

(* Parse one .snap file text.  Header keys are
   "key: value"; a value continues on following lines that
   start with a space (insta wraps long expressions).
   Returns None when either fence is missing. *)
let parse_snap text =
  match String.split_on_char '\n' text with
  | "---" :: rest ->
      let rec header acc = function
        | [] -> None
        | "---" :: body -> Some (List.rev acc, body)
        | line :: tl -> header (line :: acc) tl
      in
      (match header [] rest with
       | None -> None
       | Some (hlines, body) ->
           let fields = ref [] in
           List.iter
             (fun line ->
               if starts_with " " line then
                 match !fields with
                 | (k, v) :: tl ->
                     fields := (k, v ^ "\n" ^ line) :: tl
                 | [] -> ()
               else
                 match String.index_opt line ':' with
                 | Some i ->
                     let k = String.sub line 0 i in
                     let v =
                       let rest =
                         String.sub line (i + 1)
                           (String.length line - i - 1)
                       in
                       if starts_with " " rest then
                         String.sub rest 1 (String.length rest - 1)
                       else rest
                     in
                     fields := (k, v) :: !fields
                 | None -> ())
             hlines;
           let get k =
             match List.assoc_opt k !fields with
             | Some v -> v
             | None -> ""
           in
           Some
             {
               sh_source = get "source";
               sh_assertion_line =
                 (match get "assertion_line" with
                  | "" -> None
                  | s -> int_of_string_opt s);
               sh_expression = get "expression";
               sh_body = String.concat "\n" body;
             })
  | _ -> None

(* Snapshot name: file stem after the last "__" module
   separator, e.g. codex__doctor__tests__websocket_probe_
   human_output -> websocket_probe_human_output. *)
let snap_name sg =
  let base = Filename.basename sg.sg_path in
  let stem =
    if Filename.check_suffix base ".snap" then
      Filename.chop_suffix base ".snap"
    else base
  in
  let rec last_sep i acc =
    if i + 1 >= String.length stem then acc
    else if stem.[i] = '_' && stem.[i + 1] = '_' then
      last_sep (i + 2) (i + 2)
    else last_sep (i + 1) acc
  in
  let start = last_sep 0 0 in
  String.sub stem start (String.length stem - start)

let snap_by_name name =
  List.find_opt (fun sg -> snap_name sg = name) snap_goldens

(* Exact-body verdict for one snapshot: the differential
   loop feeds the occx-rendered body (after the site's
   recorded normalisation) and gets Exact or the first
   differing byte offset, mirroring the round-17 capture
   classifier's byte-diff arm. *)
type snap_verdict = Snap_exact | Snap_diff_at of int

let snap_verdict sg rendered_body =
  match parse_snap (snap_text sg) with
  | None -> Snap_diff_at 0
  | Some h ->
      if h.sh_body = rendered_body then Snap_exact
      else
        let a = h.sh_body and b = rendered_body in
        let n = min (String.length a) (String.length b) in
        let rec go i =
          if i >= n then Snap_diff_at n
          else if a.[i] <> b.[i] then Snap_diff_at i
          else go (i + 1)
        in
        go 0

let insta_snapshots_check () =
  [
    ("27 snap goldens", snap_golden_count = 27);
    ( "snap byte total",
      snap_total_bytes = 33851 );
    ( "every snap parses with source and body",
      List.for_all
        (fun sg ->
          match parse_snap (snap_text sg) with
          | Some h -> h.sh_source <> "" && h.sh_body <> ""
          | None -> false)
        snap_goldens );
    ( "snap text byte length matches",
      List.for_all
        (fun sg -> String.length (snap_text sg) = sg.sg_bytes)
        snap_goldens );
    ( "snap names unique",
      let names = List.map snap_name snap_goldens in
      List.length (List.sort_uniq compare names)
      = List.length names );
    ( "worktree snap present",
      snap_by_name "unsupported_worktree_commands" <> None );
    ( "exec-server help snap present",
      snap_by_name "exec_server_help_documents_remote_options"
      <> None );
  ]
