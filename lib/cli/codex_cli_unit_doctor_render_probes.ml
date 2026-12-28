(* Cli unit-test surface, seventh executable-pinning round
   (2026-12-26; upstream 52baeae).  Cluster: the doctor/output.rs
   render_human_report cases left assertion-transcribed by round 1
   plus the doctor.rs residual cases (websocket human output,
   progress lifecycle, interactive config overrides,
   provider-specific auth, HTTP probe transport, read_probe_file,
   windows console terminal details).

   Registry (cli line only, no cross-track sum):
   - Denominator 447; pinned before: 328; remaining was 119.
   - This round: +20 pinned executably -- doctor/output.rs
     render 10/10 remaining (details-by-default exact, environment
     rows snapshot exact + desktop update note arms, summary exact,
     threads row, memories DB state summary, ascii exact, redacted
     details, terminal warning issue, notes promotion, feature-flag
     --all expansion), doctor.rs 10/10 remaining
     (websocket_probe_human_output snapshot exact with private
     close/stream values absent, run_sync/run_async progress
     begin/finish, config_overrides_from_interactive preserving
     global options incl. arg0 exe paths, provider_specific_auth
     allow/fail arms, http_probe 405-as-reachable over a real
     localhost socket, mcp HEAD-timeout GET fallback over a real
     socket, read_probe_file unreadable rejection,
     terminal windows-console details).  Cumulative pinned:
     348 of 447.  Remaining: 99.
   - Blocked, not fake-pinned, in cluster: none of the 20; the
     HTTPS arm of the HTTP probe stays with the provider track's
     TLS client (plain HTTP transport is real below), and the
     run_async heartbeat arm needs a pending future (async runtime
     detail; begin/finish/duration semantics are pinned).
   - Lion classes: pure render/decision semantics, mock-IO at the
     progress and env seams, real socket + filesystem fixtures.
   - Parameter differentials pinned alongside: summary vs details,
     ascii vs unicode, compact vs --all feature flags, env key
     present/absent and requires-openai arms, oss on/off overrides,
     HTTP 405 vs 200 vs connect-refused vs malformed URL, readable
     vs unreadable vs missing probe file, windows console detail
     present/absent.

   Assertions are upstream input -> output/status/error semantics
   1:1, never loosened; snapshot expectations are the upstream
   insta bodies verbatim. *)

open Codex_cli_parse

module P = Doctor_probe_plans

let contains hay needle =
  let n = String.length needle and h = String.length hay in
  let rec go i = i + n <= h && (String.sub hay i n = needle || go (i + 1)) in
  n = 0 || go 0

let exact name rendered expected =
  if rendered = expected then true
  else (
    (match Sys.getenv_opt "OCCX_UT7_DEBUG" with
    | Some _ ->
        Printf.eprintf "=== %s rendered ===\n%s=== %s expected ===\n%s===\n"
          name rendered name expected
    | None -> ());
    false)

let detailed : Doctor.human_output_options =
  { show_details = true; show_all = false; ascii = false; color_enabled = false }

let summary_opts : Doctor.human_output_options =
  { detailed with show_details = false }

let detailed_all : Doctor.human_output_options =
  { detailed with show_all = true }

let ascii_summary : Doctor.human_output_options =
  { show_details = false; show_all = false; ascii = true; color_enabled = false }

let chk id category status summary =
  Doctor.check ~id ~category ~status ~summary

let report checks =
  Doctor.report_from_checks ~generated_at:"0s since unix epoch"
    ~codex_version:"0.0.0" checks

(* doctor/output.rs sample_report, verbatim fixture. *)
let sample_checks () =
  [
    Doctor.with_details
      (chk "system.environment" "system" Doctor.Ok_status "OS language en-US")
      [
        "os: macOS 15.0";
        "os language: en-US";
        "VISUAL: code --wait";
        "EDITOR: vim";
        "PAGER: less -R";
        "GIT_PAGER: delta";
        "GH_PAGER: less";
        "LESS: -FRX";
      ];
    chk "runtime.provenance" "runtime" Doctor.Ok_status
      "running local build on darwin-arm64";
    chk "installation" "install" Doctor.Ok_status
      "installation looks consistent";
    chk "runtime.search" "search" Doctor.Ok_status "search is OK (bundled)";
    Doctor.with_details
      (chk "git.environment" "git" Doctor.Ok_status "git version 2.54.0")
      [
        "selected git: /usr/bin/git";
        "git version: git version 2.54.0";
        "repo detected: true";
      ];
    chk "terminal.env" "terminal" Doctor.Warning "narrow terminal";
    Doctor.with_details
      (chk "terminal.title" "title" Doctor.Ok_status "terminal title default")
      [
        "terminal title source: default";
        "terminal title items: activity, project-name";
        "terminal title project value: codex";
      ];
    chk "state.paths" "state" Doctor.Ok_status "state paths inspectable";
    Doctor.with_remediation
      (Doctor.with_details
         (chk "auth.credentials" "auth" Doctor.Fail "token expired")
         [ "OPENAI_API_KEY: present" ])
      "Run `codex login`.";
    chk "updates.status" "updates" Doctor.Ok_status
      "update configuration is locally consistent";
    chk "network.env" "network" Doctor.Ok_status
      "network environment readable";
    chk "network.websocket_reachability" "websocket" Doctor.Ok_status
      "Responses WebSocket handshake succeeded";
    chk "app_server.status" "app-server" Doctor.Ok_status
      "background server is not running";
    chk "network.provider_reachability" "reachability" Doctor.Ok_status
      "active provider endpoints are reachable over HTTP";
  ]

let separator =
  let buf = Buffer.create 200 in
  for _ = 1 to Doctor.separator_width do
    Buffer.add_string buf "─"
  done;
  Buffer.contents buf

let expected_detailed =
  "Codex Doctor v0.0.0\n\n\
   Notes\n\
  \   ⚠ terminal     narrow terminal\n\
  \   ✗ auth         token expired - Run `codex login`.\n"
  ^ separator
  ^ "\n\n\
     Environment\n\
    \  ✓ system       en-US\n\
    \      os                       macOS 15.0\n\
    \      OS language              en-US\n\
    \      VISUAL                   code --wait\n\
    \      EDITOR                   vim\n\
    \      PAGER                    less -R\n\
    \      GIT_PAGER                delta\n\
    \      GH_PAGER                 less\n\
    \      LESS                     -FRX\n\
    \  ✓ runtime      running local build on darwin-arm64\n\
    \  ✓ install      consistent\n\
    \      managed by               npm: no · bun: no · pnpm: no · Vite+: no · package root —\n\
    \  ✓ search       search is OK (bundled)\n\
    \  ✓ git          git version 2.54.0\n\
    \      selected git             /usr/bin/git\n\
    \      version                  git version 2.54.0\n\
    \      repo detected            true\n\
    \  ⚠ terminal     narrow terminal\n\
    \  ✓ title        default · project codex\n\
    \      title source             default\n\
    \      title items              activity, project-name\n\
    \      project value            codex\n\
    \  ✓ state        state paths inspectable\n\n\
     Configuration\n\
    \  ✗ auth         token expired — Run `codex login`.\n\
    \      OPENAI_API_KEY           present\n\n\
     Updates\n\
    \  ✓ updates      update configuration is locally consistent\n\n\
     Connectivity\n\
    \  ✓ network      network environment readable\n\
    \  ✓ websocket    Responses WebSocket handshake succeeded\n\
    \  ✓ reachability active provider endpoints are reachable over HTTP\n\n\
     Background Server\n\
    \  ✓ app-server   background server is not running\n\n"
  ^ separator
  ^ "\n\
     12 ok · 2 notes · 1 warn · 1 fail failed\n\n\
     --summary compact output           --all expand truncated lists\n\
     --json redacted report\n"

let expected_summary =
  "Codex Doctor v0.0.0\n\n\
   Notes\n\
  \   ⚠ terminal     narrow terminal\n\
  \   ✗ auth         token expired - Run `codex login`.\n"
  ^ separator
  ^ "\n\n\
     Environment\n\
    \  ✓ system       en-US\n\
    \  ✓ runtime      running local build on darwin-arm64\n\
    \  ✓ install      consistent\n\
    \  ✓ search       search is OK (bundled)\n\
    \  ✓ git          git version 2.54.0\n\
    \  ⚠ terminal     narrow terminal\n\
    \  ✓ title        default · project codex\n\
    \  ✓ state        state paths inspectable\n\n\
     Configuration\n\
    \  ✗ auth         token expired — Run `codex login`.\n\n\
     Updates\n\
    \  ✓ updates      update configuration is locally consistent\n\n\
     Connectivity\n\
    \  ✓ network      network environment readable\n\
    \  ✓ websocket    Responses WebSocket handshake succeeded\n\
    \  ✓ reachability active provider endpoints are reachable over HTTP\n\n\
     Background Server\n\
    \  ✓ app-server   background server is not running\n\n"
  ^ separator
  ^ "\n\
     12 ok · 2 notes · 1 warn · 1 fail failed\n\n\
     Run codex doctor without --summary for detailed diagnostics.\n\
     --all expand truncated lists       --json redacted report\n"

let expected_ascii =
  "Codex Doctor v0.0.0\n\n\
   Notes\n\
  \   [!!] terminal     narrow terminal\n\
  \   [XX] auth         token expired - Run `codex login`.\n\
   -------------------------------------------------------------\n\n\
   Environment\n\
  \  [ok] system       en-US\n\
  \  [ok] runtime      running local build on darwin-arm64\n\
  \  [ok] install      consistent\n\
  \  [ok] search       search is OK (bundled)\n\
  \  [ok] git          git version 2.54.0\n\
  \  [!!] terminal     narrow terminal\n\
  \  [ok] title        default | project codex\n\
  \  [ok] state        state paths inspectable\n\n\
   Configuration\n\
  \  [XX] auth         token expired - Run `codex login`.\n\n\
   Updates\n\
  \  [ok] updates      update configuration is locally consistent\n\n\
   Connectivity\n\
  \  [ok] network      network environment readable\n\
  \  [ok] websocket    Responses WebSocket handshake succeeded\n\
  \  [ok] reachability active provider endpoints are reachable over HTTP\n\n\
   Background Server\n\
  \  [ok] app-server   background server is not running\n\n"
  ^ String.make Doctor.separator_width '-'
  ^ "\n\
     12 ok | 2 notes | 1 warn | 1 fail failed\n\n\
     Run codex doctor without --summary for detailed diagnostics.\n\
     --all expand truncated lists       --json redacted report\n"

let expected_environment_rows = "Codex Doctor v0.0.0\n"
  ^ "\n"
  ^ "Notes\n"
  ^ "   ↑ desktop      build 123 available (ready to install)\n"
  ^ "   ⚠ terminal     narrow terminal\n"
  ^ "   ✗ auth         token expired - Run `codex login`.\n"
  ^ "   ✗ network      provider is unreachable - A macOS system proxy is configured but unused. If your organization requires it, ask your administrator whether to enable the experimental System proxy setting in `/experimental` or with `codex features enable respect_system_proxy`. Restart Codex after changing this setting.\n"
  ^ "   ⚠ git          this worktree is not on a Windows Dev Drive - create a trusted Windows Dev Drive: https://learn.microsoft.com/en-us/windows/dev-drive/\n"
  ^ "   ⚠ security     Microsoft Defender can interfere with Codex. Verify Codex exclusions.\n"
  ^ "─────────────────────────────────────────────────────────────\n"
  ^ "\n"
  ^ "Environment\n"
  ^ "  ✓ system       en-US\n"
  ^ "      os                       macOS 15.0\n"
  ^ "      OS language              en-US\n"
  ^ "      VISUAL                   code --wait\n"
  ^ "      EDITOR                   vim\n"
  ^ "      PAGER                    less -R\n"
  ^ "      GIT_PAGER                delta\n"
  ^ "      GH_PAGER                 less\n"
  ^ "      LESS                     -FRX\n"
  ^ "  ✓ disk         sufficient free disk space (42.0 GiB)\n"
  ^ "  ⚠ security     Microsoft Defender can interfere with Codex. Verify Codex exclusions.\n"
  ^ "      endpoint products        Microsoft Defender\n"
  ^ "      exclusion targets        verified Codex app and required helpers\n"
  ^ "    ▸ Codex exclusions         not verified (expected Codex application and helper exclusions)\n"
  ^ "    → Microsoft Defender: Add a certificate or executable-path exclusion for Codex and its helpers. If Attack Surface Reduction blocks Codex, add a rule exclusion. If Controlled Folder Access blocks Codex, allow the app.\n"
  ^ "  ✓ runtime      running local build on darwin-arm64\n"
  ^ "  ✓ install      consistent\n"
  ^ "      managed by               npm: no · bun: no · pnpm: no · Vite+: no · package root —\n"
  ^ "  ✓ search       search is OK (bundled)\n"
  ^ "  ✓ git          git version 2.54.0\n"
  ^ "      selected git             /usr/bin/git\n"
  ^ "      version                  git version 2.54.0\n"
  ^ "      repo detected            true\n"
  ^ "  ⚠ git          this worktree is not on a Windows Dev Drive — create a trusted Windows Dev Drive: https://learn.microsoft.com/en-us/windows/dev-drive/\n"
  ^ "  ⚠ terminal     narrow terminal\n"
  ^ "  ✓ title        default · project codex\n"
  ^ "      title source             default\n"
  ^ "      title items              activity, project-name\n"
  ^ "      project value            codex\n"
  ^ "  ✓ state        state paths inspectable\n"
  ^ "\n"
  ^ "Configuration\n"
  ^ "  ✓ config       loaded\n"
  ^ "      feature flags            0 enabled · 0 overridden\n"
  ^ "      configured TUI mode      fullscreen\n"
  ^ "  ✗ auth         token expired — Run `codex login`.\n"
  ^ "      OPENAI_API_KEY           present\n"
  ^ "\n"
  ^ "Desktop App\n"
  ^ "  ✓ desktop      the desktop application is installed\n"
  ^ "      version                  1.2.3\n"
  ^ "      running                  true\n"
  ^ "      log directory            $HOME/Library/Logs/com.openai.codex\n"
  ^ "  ✓ desktop      the desktop app-server initialized successfully\n"
  ^ "\n"
  ^ "Updates\n"
  ^ "  ✓ updates      update configuration is locally consistent\n"
  ^ "      desktop update status    ready to install\n"
  ^ "      desktop latest build     123\n"
  ^ "\n"
  ^ "Connectivity\n"
  ^ "  ✓ network      network environment readable\n"
  ^ "  ✗ network      provider is unreachable — A macOS system proxy is configured but unused. If your organization requires it, ask your administrator whether to enable the experimental System proxy setting in `/experimental` or with `codex features enable respect_system_proxy`. Restart Codex after changing this setting.\n"
  ^ "  ✓ websocket    Responses WebSocket handshake succeeded\n"
  ^ "  ✓ reachability active provider endpoints are reachable over HTTP\n"
  ^ "\n"
  ^ "Background Server\n"
  ^ "  ✓ app-server   background server is not running\n"
  ^ "\n"
  ^ "─────────────────────────────────────────────────────────────\n"
  ^ "16 ok · 6 notes · 3 warn · 2 fail failed\n"
  ^ "\n"
  ^ "--summary compact output           --all expand truncated lists\n"
  ^ "--json redacted report\n"
  ^ ""

let expected_websocket = "successful handshake\n"
  ^ "Codex Doctor v0.0.0\n"
  ^ "\n"
  ^ "Connectivity\n"
  ^ "  [ok] network      network environment is readable\n"
  ^ "      HTTPS proxy              not set\n"
  ^ "  [ok] websocket    Responses WebSocket handshake succeeded\n"
  ^ "      handshake result         HTTP 101\n"
  ^ "      reasoning header         true\n"
  ^ "      server model present     true\n"
  ^ "  [ok] reachability active provider endpoints are reachable over HTTP\n"
  ^ "      OpenAI endpoint          HTTP 200\n"
  ^ "\n"
  ^ "-------------------------------------------------------------\n"
  ^ "3 ok | 0 warn | 0 fail ok\n"
  ^ "\n"
  ^ "--summary compact output           --all expand truncated lists\n"
  ^ "--json redacted report\n"
  ^ "\n"
  ^ "immediate close\n"
  ^ "Codex Doctor v0.0.0\n"
  ^ "\n"
  ^ "Notes\n"
  ^ "   [!!] websocket    Responses WebSocket closed immediately after handshake - Check proxy, VPN, firewall, DNS, custom CA, and WebSocket policy support.\n"
  ^ "-------------------------------------------------------------\n"
  ^ "\n"
  ^ "Connectivity\n"
  ^ "  [ok] network      network environment is readable\n"
  ^ "      HTTPS proxy              not set\n"
  ^ "  [!!] websocket    Responses WebSocket closed immediately after handshake - Check proxy, VPN, firewall, DNS, custom CA, and WebSocket policy support.\n"
  ^ "      handshake result         HTTP 101\n"
  ^ "      immediate close code     1008\n"
  ^ "      immediate close reason   present (redacted)\n"
  ^ "  [ok] reachability active provider endpoints are reachable over HTTP\n"
  ^ "      OpenAI endpoint          HTTP 200\n"
  ^ "\n"
  ^ "-------------------------------------------------------------\n"
  ^ "2 ok | 1 notes | 1 warn | 0 fail degraded\n"
  ^ "\n"
  ^ "--summary compact output           --all expand truncated lists\n"
  ^ "--json redacted report\n"
  ^ "\n"
  ^ "stream failure\n"
  ^ "Codex Doctor v0.0.0\n"
  ^ "\n"
  ^ "Notes\n"
  ^ "   [!!] websocket    Responses WebSocket failed; HTTPS fallback may still work - Check proxy, VPN, firewall, DNS, custom CA, and WebSocket policy support.\n"
  ^ "-------------------------------------------------------------\n"
  ^ "\n"
  ^ "Connectivity\n"
  ^ "  [ok] network      network environment is readable\n"
  ^ "      HTTPS proxy              not set\n"
  ^ "  [!!] websocket    Responses WebSocket failed; HTTPS fallback may still work - Check proxy, VPN, firewall, DNS, custom CA, and WebSocket policy support.\n"
  ^ "      endpoint                 wss://example.com/responses\n"
  ^ "      handshake stream error   [redacted]\n"
  ^ "  [ok] reachability active provider endpoints are reachable over HTTP\n"
  ^ "      OpenAI endpoint          HTTP 200\n"
  ^ "\n"
  ^ "-------------------------------------------------------------\n"
  ^ "2 ok | 1 notes | 1 warn | 0 fail degraded\n"
  ^ "\n"
  ^ "--summary compact output           --all expand truncated lists\n"
  ^ "--json redacted report\n"
  ^ ""

let render opts checks = Doctor.render_human_report_opts opts (report checks)

(* One-shot localhost HTTP server in a forked child: accepts
   [requests] connections, records each request line to [log_path],
   replies [status_line] to all but the first [hold_first]. *)
let with_http_server ~hold_first ~requests ~status_line f =
  let listener = Unix.socket Unix.PF_INET Unix.SOCK_STREAM 0 in
  Unix.setsockopt listener Unix.SO_REUSEADDR true;
  Unix.bind listener (Unix.ADDR_INET (Unix.inet_addr_loopback, 0));
  Unix.listen listener 4;
  let port =
    match Unix.getsockname listener with
    | Unix.ADDR_INET (_, port) -> port
    | _ -> failwith "listener addr"
  in
  let log_path =
    Printf.sprintf "%s/occx-ut7-http-%d.log"
      (Filename.get_temp_dir_name ()) (Unix.getpid ())
  in
  (try Sys.remove log_path with Sys_error _ -> ());
  match Unix.fork () with
  | 0 ->
      (try
         let held = ref [] in
         for i = 1 to requests do
           let fd, _ = Unix.accept listener in
           let buf = Bytes.create 1024 in
           let n = Unix.recv fd buf 0 1024 [] in
           let oc =
             open_out_gen [ Open_append; Open_creat; Open_text ] 0o600 log_path
           in
           output_string oc (Bytes.sub_string buf 0 n);
           close_out oc;
           if i <= hold_first then held := fd :: !held
           else (
             let response =
               Printf.sprintf
                 "HTTP/1.1 %s\r\nContent-Length: 0\r\nConnection: close\r\n\r\n"
                 status_line
             in
             ignore
               (Unix.send fd (Bytes.of_string response) 0
                  (String.length response) []);
             Unix.close fd)
         done;
         List.iter (fun fd -> try Unix.close fd with _ -> ()) !held
       with _ -> ());
      Unix._exit 0
  | pid ->
      Unix.close listener;
      let result =
        try f port
        with exn ->
          (try Unix.kill pid Sys.sigkill with _ -> ());
          ignore (Unix.waitpid [] pid);
          raise exn
      in
      ignore (Unix.waitpid [] pid);
      let log =
        if Sys.file_exists log_path then (
          let ic = open_in_bin log_path in
          let contents = really_input_string ic (in_channel_length ic) in
          close_in ic;
          Sys.remove log_path;
          contents)
        else ""
      in
      (result, log)

let probes () =
  [
    ( "render_human_report_includes_details_by_default_without_color",
      exact "details"
        (render detailed (sample_checks ()))
        expected_detailed
      && not (contains expected_detailed "\x1b[") );
    ( "render_human_report_snapshot_covers_environment_rows",
      let checks = sample_checks () in
      let security =
        let base =
          Doctor.endpoint_check_from_inspection ~os:"windows"
            (Doctor.Endpoint_complete [ "Microsoft Defender" ])
        in
        {
          base with
          Doctor.details =
            List.map
              (fun detail ->
                if
                  String.length detail >= 19
                  && String.sub detail 0 19 = "exclusion targets: "
                then
                  "exclusion targets: verified Codex app and required helpers"
                else detail)
              base.Doctor.details;
        }
      in
      let update_note status =
        let update =
          Doctor.with_details
            (chk "updates.status" "updates" Doctor.Ok_status
               "update configuration is locally consistent")
            [
              "desktop update status: " ^ status;
              "desktop latest build: 123";
            ]
        in
        match Doctor.desktop_update_note update with
        | Some note -> note.Doctor.note_summary
        | None -> ""
      in
      let checks =
        checks
        @ [
            Doctor.with_remediation
              (chk "network.reachability" "network" Doctor.Fail
                 "provider is unreachable")
              "A macOS system proxy is configured but unused. If your \
               organization requires it, ask your administrator whether to \
               enable the experimental System proxy setting in \
               `/experimental` or with `codex features enable \
               respect_system_proxy`. Restart Codex after changing this \
               setting.";
            Doctor.with_details
              (chk "config.load" "config" Doctor.Ok_status "config loaded")
              [ "configured TUI mode: fullscreen" ];
            chk "system.disk" "disk" Doctor.Ok_status
              "sufficient free disk space (42.0 GiB)";
            Doctor.with_remediation
              (chk "git.worktree.dev_drive" "git" Doctor.Warning
                 "this worktree is not on a Windows Dev Drive")
              "create a trusted Windows Dev Drive: \
               https://learn.microsoft.com/en-us/windows/dev-drive/";
            security;
            Doctor.with_details
              (chk "desktop.app.version" "desktop" Doctor.Ok_status
                 "the desktop application is installed")
              [
                "version: 1.2.3";
                "running: true";
                "log directory: $HOME/Library/Logs/com.openai.codex";
              ];
            chk "desktop.app_server.handshake" "desktop" Doctor.Ok_status
              "the desktop app-server initialized successfully";
          ]
      in
      (* upstream mutates the updates check in place before the
         snapshot: status ready to install, latest build 123 *)
      let checks =
        List.map
          (fun c ->
            if c.Doctor.category = "updates" then
              {
                c with
                Doctor.details =
                  [
                    "desktop update status: ready to install";
                    "desktop latest build: 123";
                  ];
              }
            else c)
          checks
      in
      update_note "available" = "build 123 available"
      && update_note "ready to install"
         = "build 123 available (ready to install)"
      && exact "environment_rows" (render detailed checks)
           expected_environment_rows );
    ( "render_human_report_supports_summary_output_without_color",
      exact "summary" (render summary_opts (sample_checks ())) expected_summary
      && not (contains expected_summary "os                       macOS") );
    ( "render_human_report_includes_threads_row_in_environment",
      let checks =
        sample_checks ()
        @ [
            chk "state.rollout_db_parity" "threads" Doctor.Warning
              "rollout files and state DB thread inventory differ";
          ]
      in
      let rendered = render summary_opts checks in
      let threads_line =
        List.find_opt
          (fun line -> contains line "threads")
          (String.split_on_char '\n' rendered)
      in
      (match threads_line with
      | Some line ->
          contains line "rollout files and state DB thread inventory differ"
      | None -> false)
      && not (contains (render summary_opts (sample_checks ())) "threads") );
    ( "render_human_report_includes_memories_db_in_state_health_summary",
      let checks =
        [
          Doctor.with_details
            (chk "state.paths" "state" Doctor.Ok_status
               "state paths inspectable")
            [
              "state DB: /tmp/state.sqlite";
              "state DB integrity: ok";
              "log DB: /tmp/logs.sqlite";
              "log DB integrity: ok";
              "goals DB: /tmp/goals.sqlite";
              "goals DB integrity: ok";
              "memories DB: /tmp/memories.sqlite";
              "memories DB integrity: ok";
            ];
        ]
      in
      let rendered = render detailed checks in
      contains rendered "✓ state        databases healthy"
      && contains rendered
           "memories DB              /tmp/memories.sqlite · integrity ok"
      (* differential: without the memories pair the summary is not
         the healthy-databases line *)
      && not
           (contains
              (render detailed
                 [
                   Doctor.with_details
                     (chk "state.paths" "state" Doctor.Ok_status
                        "state paths inspectable")
                     [ "state DB: /tmp/state.sqlite" ];
                 ])
              "databases healthy") );
    ( "render_human_report_supports_ascii_output",
      exact "ascii" (render ascii_summary (sample_checks ())) expected_ascii
      && not (contains expected_ascii "✓") );
    ( "render_human_report_includes_redacted_details",
      contains (render detailed (sample_checks ()))
        "      OPENAI_API_KEY           present"
      && not
           (contains (render summary_opts (sample_checks ()))
              "OPENAI_API_KEY") );
    ( "render_human_report_explains_terminal_warning_issue",
      let issue =
        {
          (Doctor.issue Doctor.Warning
             "width 79 cols - output may wrap (recommended >=80)")
          with
          Doctor.expected = Some ">= 80 columns";
          remedy = Some "resize the window to at least 80 columns";
          fields = [ "terminal size" ];
        }
      in
      let checks =
        [
          Doctor.with_issues
            (Doctor.with_details
               (chk "terminal.env" "terminal" Doctor.Warning
                  "width 79 cols - output may wrap (recommended >=80)")
               [
                 "terminal: Ghostty";
                 "terminal version: 1.3.1";
                 "terminal size: 79x26";
               ])
            [ issue ];
        ]
      in
      let rendered = render detailed checks in
      contains rendered
        "⚠ terminal     width 79 cols - output may wrap (recommended >=80)"
      && contains rendered
           "▸ terminal size            79x26 (expected >= 80 columns)"
      && contains rendered "→ resize the window to at least 80 columns"
      && not (contains rendered "⚠ terminal     Ghostty 1.3.1") );
    ( "render_human_report_promotes_notes_without_changing_statuses",
      let checks =
        [
          Doctor.with_details
            (chk "updates.status" "updates" Doctor.Ok_status
               "update configuration is locally consistent")
            [
              "latest version status: newer version is available";
              "latest version: 0.130.0";
              "dismissed version: 0.128.0";
            ];
          Doctor.with_details
            (chk "state.paths" "state" Doctor.Ok_status
               "state paths inspectable")
            [
              "active rollout files: 1515 files, 2702146365 total bytes, \
               1783594 average bytes";
            ];
          Doctor.with_details
            (chk "sandbox.helpers" "sandbox" Doctor.Ok_status
               "sandbox configuration is readable")
            [
              "filesystem sandbox: danger-full-access";
              "network sandbox: restricted";
              "approval policy: Never";
            ];
          chk "mcp.config" "mcp" Doctor.Warning
            "MCP configuration has optional issues";
          Doctor.with_details
            (chk "network.websocket_reachability" "websocket" Doctor.Ok_status
               "Responses WebSocket handshake succeeded")
            [ "auth mode: chatgpt" ];
          Doctor.with_details
            (chk "network.provider_reachability" "reachability"
               Doctor.Ok_status
               "active provider endpoints are reachable over HTTP")
            [ "reachability mode: API key auth" ];
          Doctor.with_details
            (chk "app_server.status" "app-server" Doctor.Ok_status
               "background server is not running")
            [ "status: not running"; "mode: ephemeral" ];
        ]
      in
      let rendered = render summary_opts checks in
      contains rendered "Notes\n   ↑ updates"
      && contains rendered
           "0.130.0 available (current 0.0.0, dismissed 0.128.0)"
      && contains rendered "⚠ rollouts"
      && contains rendered "⚠ sandbox"
      && contains rendered "⚠ mcp"
      && contains rendered
           "⚠ auth         mixed auth signals: ChatGPT login plus API key \
            env var; HTTP reachability uses API-key mode"
      && contains rendered "○ app-server   not running (ephemeral mode)"
      && contains rendered
           "5 ok · 1 idle · 5 notes · 1 warn · 0 fail degraded" );
    ( "render_human_report_expands_feature_flags_with_all",
      let checks =
        [
          Doctor.with_details
            (chk "config.load" "config" Doctor.Ok_status "config loaded")
            [
              "model: gpt-5.5";
              "model provider: openai";
              "feature flags enabled: 3";
              "enabled feature flags: shell_tool, memories, goals";
              "feature flag overrides: memories=true";
            ];
        ]
      in
      let compact = render detailed checks in
      let expanded = render detailed_all checks in
      (not (contains compact "enabled flags"))
      && contains compact
           "feature flags            3 enabled · 1 overridden (full list \
            with --all)"
      && contains expanded
           "enabled flags            shell_tool, memories, goals" );
    ( "websocket_probe_human_output",
      let report_of websocket =
        report
          [
            Doctor.with_details
              (chk "network.environment" "network" Doctor.Ok_status
                 "network environment is readable")
              [ "HTTPS proxy: not set" ];
            websocket;
            Doctor.with_details
              (chk "network.provider_reachability" "reachability"
                 Doctor.Ok_status
                 "active provider endpoints are reachable over HTTP")
              [ "OpenAI endpoint: HTTP 200" ];
          ]
      in
      let opts : Doctor.human_output_options =
        { show_details = true; show_all = true; ascii = true; color_enabled = false }
      in
      let success =
        Doctor.render_human_report_opts opts
          (report_of
             (Doctor.with_details
                (chk "network.websocket_reachability" "websocket"
                   Doctor.Ok_status
                   "Responses WebSocket handshake succeeded")
                [
                  "handshake result: HTTP 101";
                  "reasoning header: true";
                  "server model present: true";
                ]))
      in
      let immediate_close =
        Doctor.render_human_report_opts opts
          (report_of
             (Doctor.with_remediation
                (Doctor.with_details
                   (chk "network.websocket_reachability" "websocket"
                      Doctor.Warning
                      "Responses WebSocket closed immediately after handshake")
                   [
                     "handshake result: HTTP 101";
                     "immediate close code: 1008";
                     "immediate close reason: "
                     ^ P.close_reason_detail "private-close-reason";
                   ])
                "Check proxy, VPN, firewall, DNS, custom CA, and WebSocket \
                 policy support."))
      in
      let generic_failure =
        Doctor.render_human_report_opts opts
          (report_of
             (Doctor.websocket_probe_warning
                "Responses WebSocket failed; HTTPS fallback may still work"
                [ "endpoint: wss://example.com/responses" ]
                (P.websocket_error_detail P.Ws_stream)))
      in
      let rendered =
        Printf.sprintf "successful handshake\n%s\nimmediate close\n%s\nstream \
                        failure\n%s"
          success immediate_close generic_failure
      in
      (not (contains rendered "private-close-reason"))
      && (not (contains rendered "private-stream-error"))
      && exact "websocket" rendered expected_websocket );
    ( "run_sync_check_notifies_progress",
      let events = ref [] in
      let progress : Doctor.doctor_progress =
        {
          Doctor.quiet_progress with
          progress_begin =
            (fun label -> events := ("begin " ^ label) :: !events);
          progress_finish =
            (fun label status ->
              events :=
                Printf.sprintf "finish %s %s" label
                  (match status with
                  | Doctor.Ok_status -> "Ok"
                  | Doctor.Warning -> "Warning"
                  | Doctor.Fail -> "Fail")
                :: !events);
        }
      in
      let check =
        Doctor.run_sync_check progress "test" (fun () ->
            chk "test" "test" Doctor.Ok_status "ok")
      in
      check.Doctor.status = Doctor.Ok_status
      && List.rev !events = [ "begin test"; "finish test Ok" ] );
    ( "run_async_check_notifies_progress",
      let events = ref [] in
      let progress : Doctor.doctor_progress =
        {
          Doctor.quiet_progress with
          progress_begin =
            (fun label -> events := ("begin " ^ label) :: !events);
          progress_finish =
            (fun label status ->
              events :=
                Printf.sprintf "finish %s %s" label
                  (match status with
                  | Doctor.Ok_status -> "Ok"
                  | Doctor.Warning -> "Warning"
                  | Doctor.Fail -> "Fail")
                :: !events);
        }
      in
      let check =
        Doctor.run_async_check progress "test" (fun () ->
            chk "test" "test" Doctor.Warning "warning")
      in
      check.Doctor.status = Doctor.Warning
      && List.rev !events = [ "begin test"; "finish test Warning" ] );
    ( "config_overrides_from_interactive_preserves_global_options",
      let argv =
        [
          "--oss";
          "--local-provider";
          "ollama";
          "--model";
          "llama3.2";
          "--cd";
          "/tmp";
          "--sandbox";
          "danger-full-access";
          "--ask-for-approval";
          "never";
          "--add-dir";
          "/var/tmp";
        ]
      in
      match parse argv with
      | Parsed m ->
          let opts = exec_options_of_matches m in
          let overrides =
            Doctor.config_overrides_from_interactive
              ~dangerously_bypass:opts.dangerously_bypass_approvals_and_sandbox
              ~approval_policy:opts.approval_policy
              ~sandbox_mode:opts.sandbox_mode ~model:opts.model ~cwd:opts.cwd
              ~oss:opts.oss ~oss_provider:opts.oss_provider
              ~add_dir:opts.add_dir ~codex_self_exe:(Some "/bin/codex")
              ~codex_linux_sandbox_exe:(Some "/bin/codex-linux-sandbox")
          in
          let no_oss =
            Doctor.config_overrides_from_interactive ~dangerously_bypass:false
              ~approval_policy:None ~sandbox_mode:None ~model:None ~cwd:None
              ~oss:false ~oss_provider:(Some "ollama") ~add_dir:[]
              ~codex_self_exe:None ~codex_linux_sandbox_exe:None
          in
          overrides.Doctor.override_model = Some "llama3.2"
          && overrides.Doctor.override_model_provider = Some "ollama"
          && overrides.Doctor.override_cwd = Some "/tmp"
          && overrides.Doctor.override_approval_policy = Some "never"
          && overrides.Doctor.override_sandbox_mode
             = Some "danger-full-access"
          && overrides.Doctor.override_show_raw_agent_reasoning = Some true
          && overrides.Doctor.override_additional_writable_roots
             = [ "/var/tmp" ]
          && overrides.Doctor.override_codex_self_exe = Some "/bin/codex"
          && overrides.Doctor.override_codex_linux_sandbox_exe
             = Some "/bin/codex-linux-sandbox"
          && overrides.Doctor.override_ephemeral = None
          (* differential: without --oss the provider and raw-reasoning
             overrides stay unset even with a provider named *)
          && no_oss.Doctor.override_model_provider = None
          && no_oss.Doctor.override_show_raw_agent_reasoning = None
      | _ -> false );
    ( "provider_specific_auth_allows_non_openai_provider_without_env_key",
      match
        Doctor.provider_specific_auth_check ~requires_openai_auth:false
          ~provider_env_key:None ~provider_env_key_instructions:None []
      with
      | Some check ->
          check.Doctor.status = Doctor.Ok_status
          && check.Doctor.summary
             = "OpenAI auth is not required for the active model provider"
          (* differential: OpenAI-auth providers get no such check *)
          && Doctor.provider_specific_auth_check ~requires_openai_auth:true
               ~provider_env_key:None ~provider_env_key_instructions:None []
             = None
      | None -> false );
    ( "provider_specific_auth_fails_when_provider_env_key_is_missing",
      let key = "OCCX_UT7_PROVIDER_API_KEY" in
      Unix.putenv key "";
      let missing =
        Doctor.provider_specific_auth_check ~requires_openai_auth:false
          ~provider_env_key:(Some key)
          ~provider_env_key_instructions:
            (Some "Set PROVIDER_API_KEY before running Codex.")
          []
      in
      Unix.putenv key "present-value";
      let present =
        Doctor.provider_specific_auth_check ~requires_openai_auth:false
          ~provider_env_key:(Some key) ~provider_env_key_instructions:None []
      in
      Unix.putenv key "";
      (match missing with
      | Some check ->
          check.Doctor.status = Doctor.Fail
          && check.Doctor.summary
             = "active model provider auth env var is missing"
          && check.Doctor.remediation
             = Some "Set PROVIDER_API_KEY before running Codex."
      | None -> false)
      && (match present with
         | Some check ->
             check.Doctor.status = Doctor.Ok_status
             && check.Doctor.summary
                = "auth is provided by the active model provider"
         | None -> false) );
    ( "http_probe_treats_http_status_as_reachable",
      let status, log =
        with_http_server ~hold_first:0 ~requests:1
          ~status_line:"405 Method Not Allowed" (fun port ->
            P.http_probe_url_with_timeout
              (Printf.sprintf "http://127.0.0.1:%d/mcp" port)
              3.0)
      in
      let ok_status, _ =
        with_http_server ~hold_first:0 ~requests:1 ~status_line:"200 OK"
          (fun port ->
            P.http_probe_url_with_timeout
              (Printf.sprintf "http://127.0.0.1:%d/mcp" port)
              3.0)
      in
      status = Ok "HTTP 405"
      && ok_status = Ok "HTTP 200"
      && contains log "HEAD /mcp HTTP/1.1\r\n"
      (* differentials: malformed URL is a builder failure, a refused
         port is a connect failure, neither masquerades as reachable *)
      && P.http_probe_url_with_timeout "not a url" 1.0
         = Error "request could not be built"
      && P.http_probe_url_with_timeout "http://127.0.0.1:1/mcp" 1.0
         = Error "connect failed" );
    ( "mcp_http_probe_falls_back_to_get_when_head_times_out",
      let status, log =
        with_http_server ~hold_first:1 ~requests:2
          ~status_line:"405 Method Not Allowed" (fun port ->
            P.mcp_http_probe_url_with_timeout
              (Printf.sprintf "http://127.0.0.1:%d/mcp" port)
              0.5)
      in
      status = Ok "HTTP 405"
      && contains log "HEAD /mcp HTTP/1.1\r\n"
      && contains log "GET /mcp HTTP/1.1\r\n" );
    ( "read_probe_file_rejects_unreadable_file",
      let path =
        Printf.sprintf "%s/occx-ut7-probe-%d" (Filename.get_temp_dir_name ())
          (Unix.getpid ())
      in
      let oc = open_out_bin path in
      output_string oc "cert";
      close_out oc;
      Unix.chmod path 0o000;
      (* the selftest may run as root, which bypasses mode 000;
         drop to nobody in a child so the permission denial is
         real, exactly as upstream's unix fixture assumes *)
      let unreadable_is_error =
        match Unix.fork () with
        | 0 ->
            (try
               Unix.setgid 65534;
               Unix.setuid 65534
             with Unix.Unix_error _ -> ());
            Unix._exit
              (match Doctor.read_probe_file path with
              | Error _ -> 0
              | Ok () -> 1)
        | pid -> (
            match Unix.waitpid [] pid with
            | _, Unix.WEXITED 0 -> true
            | _ -> false)
      in
      Unix.chmod path 0o600;
      let readable = Doctor.read_probe_file path in
      Sys.remove path;
      let missing = Doctor.read_probe_file (path ^ "-missing") in
      unreadable_is_error
      && readable = Ok ()
      && (match missing with Error _ -> true | Ok () -> false) );
    ( "terminal_check_includes_windows_console_details",
      let inputs : P.terminal_check_inputs =
        {
          P.terminal_name = "unknown";
          term_is_dumb = false;
          term_program = None;
          terminal_version = None;
          term = Some "xterm-256color";
          multiplexer = None;
          env_value =
            (fun name ->
              if name = "TERM" then Some "xterm-256color" else None);
          env_present = (fun name -> name = "TERM");
          no_color_flag = false;
          stdin_is_terminal = true;
          stdout_is_terminal = true;
          stderr_is_terminal = true;
          stream_supports_color = true;
          terminal_size = Ok (120, 40);
          terminfo_details = [];
          terminfo_unreadable = false;
          tmux_details = [];
          windows_console_details =
            [ "stdout console mode: 0x00000004 (VT processing: true)" ];
        }
      in
      let check = P.terminal_check_from_inputs inputs in
      List.mem "stdout console mode: 0x00000004 (VT processing: true)"
        check.P.terminal_details
      && not
           (List.mem "stdout console mode: 0x00000004 (VT processing: true)"
              (P.terminal_check_from_inputs
                 { inputs with P.windows_console_details = [] })
                .P.terminal_details) );
  ]
