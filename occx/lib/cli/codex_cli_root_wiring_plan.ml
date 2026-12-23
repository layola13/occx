(* bin/main root wiring semantic plan + platform-arm and
   scan-replay plans (2026-12-23, no-network/no-debug;
   hard rule to 2026-12-24 07:36 CST).

   The remaining cli long tail names three things this
   partition cannot execute itself: bin/main actual
   rewiring (integrator-owned file, outside occx/lib/cli),
   Windows/macOS OS-bound effects (not executable on
   Linux x64), and scan/integration/unit replay execution
   (differential round, after the hard rule).  Per the
   partition rule the plan lives here as a semantic
   module; the integrator applies it to bin/main.

   Upstream anchors (52baeae): cli/src/main.rs root
   dispatch, cli/src/lib.rs, exec/src/main.rs,
   arg0/src/lib.rs arg0 dispatch, cli/src/exit_status.rs.
   In-library anchors: Codex_cli_bin_main_handoff (source
   sketch + arm effect signatures), Codex_cli_root_
   interpreter, Codex_cli_root_exit_router,
   Codex_cli_flattened_root_plan, Codex_cli_standalone_
   entries, Codex_cli_dispatch_arms.

   Reuse: ococ bin/main shape checked -- opencode root is
   a different command tree, nothing carried verbatim per
   lion criterion; copy-style reuse only, no link to
   ocaml_opencode_lib.  New-write share: 100%. *)

type wiring_step = {
  ws_order : int;
  ws_name : string;
  ws_occx_module : string;
  ws_upstream : string;
  ws_owner : string; (* cli | integrator | platform *)
  ws_blocked_by : string list;
}

let root_wiring_steps =
  let s order name occx upstream owner blocked =
    {
      ws_order = order;
      ws_name = name;
      ws_occx_module = occx;
      ws_upstream = upstream;
      ws_owner = owner;
      ws_blocked_by = blocked;
    }
  in
  [
    s 1 "arg0 dispatch before clap (apply-patch / exec aliases)"
      "codex_arg0" "arg0/src/lib.rs" "cli" [];
    s 2 "dotenv load + CODEX_* filter"
      "codex_cli_env_surface" "arg0/src/lib.rs load_dotenv" "cli"
      [ "arg0 dispatch before clap (apply-patch / exec aliases)" ];
    s 3 "root parse via spec + clap renderer"
      "codex_cli_spec + codex_clap" "cli/src/main.rs MultitoolCli"
      "cli" [];
    s 4 "help/version/error exits with stream separation"
      "codex_cli_root_exit_router" "cli/src/main.rs" "cli"
      [ "root parse via spec + clap renderer" ];
    s 5 "flattened flag groups applied in upstream order"
      "codex_cli_flattened_groups + codex_cli_flattened_root_plan"
      "utils/cli + tui cli_options" "cli"
      [ "root parse via spec + clap renderer" ];
    s 6 "subcommand dispatch arms"
      "codex_cli_dispatch + codex_cli_dispatch_arms"
      "cli/src/main.rs Subcommand" "cli"
      [ "flattened flag groups applied in upstream order" ];
    s 7 "exec entry (prompt/resume/fork/review)"
      "codex_exec_run_logic" "exec/src/lib.rs" "cli"
      [ "subcommand dispatch arms" ];
    s 8 "standalone entries (logs client, exec-server-cli)"
      "codex_cli_standalone_entries + codex_cli_integration_test_cases"
      "cli/src/bin/logs_client.rs" "cli" [];
    s 9 "bin/main replacement source applied"
      "codex_cli_bin_main_handoff" "occx/bin/main.ml" "integrator"
      [ "subcommand dispatch arms";
        "help/version/error exits with stream separation" ];
    s 10 "integrator arm bodies (TUI, app-server, config, provider)"
      "codex_cli_integrator_handoff" "tui/app-server/config crates"
      "integrator" [ "bin/main replacement source applied" ];
    s 11 "exit status mapping (code, else 128+signal, else 1)"
      "codex_cli_root_exit_router" "cli/src/exit_status.rs" "cli"
      [ "bin/main replacement source applied" ];
  ]

let wiring_steps_for_owner owner =
  List.filter (fun s -> s.ws_owner = owner) root_wiring_steps

(* Platform arms: named plan steps, not executable here. *)
type platform_arm = {
  pa_platform : string;
  pa_surface : string;
  pa_upstream : string;
  pa_occx_module : string;
}

let platform_arms =
  let a platform surface upstream occx =
    {
      pa_platform = platform;
      pa_surface = surface;
      pa_upstream = upstream;
      pa_occx_module = occx;
    }
  in
  [
    a "windows" "exit status fallback code 1 (no signal arm)"
      "cli/src/exit_status.rs" "codex_cli_root_exit_router";
    a "windows" "WinGet daemon install/reselect"
      "cli/tests/app_server_daemon_windows.rs"
      "codex_cli_integration_test_cases";
    a "windows" "desktop app open-or-install"
      "cli/src/desktop_app/windows.rs" "codex_cli_platform_arms";
    a "windows" "doctor windows security + dev drive checks"
      "cli/src/doctor/desktop/windows_security.rs" "codex_doctor";
    a "macos" "desktop app open-or-install"
      "cli/src/desktop_app/mac.rs" "codex_cli_platform_arms";
    a "macos" "seatbelt sandbox + debug-sandbox seatbelt"
      "cli/src/debug_sandbox/seatbelt.rs"
      "codex_cli_exec_integration_tests";
    a "macos" "doctor macos security checks"
      "cli/src/doctor/desktop/macos_security.rs" "codex_doctor";
    a "macos" "build.rs link directives" "cli/build.rs"
      "codex_cli_crate_manifests";
  ]

(* Scan replay plan: execution order for the differential
   loop once the hard rule lifts.  Registration only --
   nothing is compared in this pass. *)
type replay_stage = {
  rs_stage : string;
  rs_surfaces : string;
  rs_method : string;
  rs_gate : string;
}

let scan_replay_stages =
  [
    {
      rs_stage = "help/version/error bytes vs oracle";
      rs_surfaces = "scan registries, help categories";
      rs_method = "oracle byte compare, version-skew masks";
      rs_gate = "after 2026-12-24 07:36 CST";
    };
    {
      rs_stage = "format-determined goldens";
      rs_surfaces = "insta snapshots, manifests, artifacts, \
                     env-display divergence goldens";
      rs_method = "golden bytes, body-wins on divergence";
      rs_gate = "after 2026-12-24 07:36 CST";
    };
    {
      rs_stage = "unit-test replay";
      rs_surfaces = "cli/exec/arg0 src unit tests (447)";
      rs_method = "per-test status vs occx selftest coverage";
      rs_gate = "after 2026-12-24 07:36 CST";
    };
    {
      rs_stage = "integration-test replay";
      rs_surfaces = "cli/tests + exec/tests bodies";
      rs_method = "exit code + stdout/stderr + filesystem state";
      rs_gate = "after 2026-12-24 07:36 CST; network fixtures \
                 stay mocked";
    };
    {
      rs_stage = "platform arms";
      rs_surfaces = "windows/macos plan steps above";
      rs_method = "native runners only";
      rs_gate = "not executable on Linux x64";
    };
  ]

let root_wiring_plan_check () =
  let names = List.map (fun s -> s.ws_name) root_wiring_steps in
  [
    ("11 wiring steps", List.length root_wiring_steps = 11);
    ("orders are 1..11 in list order",
     List.mapi (fun i s -> s.ws_order = i + 1) root_wiring_steps
     |> List.for_all (fun b -> b));
    ("every blocker names an earlier step",
     List.for_all
       (fun s ->
         List.for_all
           (fun b ->
             List.exists
               (fun t -> t.ws_name = b && t.ws_order < s.ws_order)
               root_wiring_steps)
           s.ws_blocked_by)
       root_wiring_steps);
    ("step names unique",
     List.length (List.sort_uniq compare names) = List.length names);
    ("integrator owns bin/main step",
     List.exists
       (fun s -> s.ws_owner = "integrator")
       (wiring_steps_for_owner "integrator"));
    ("8 platform arms", List.length platform_arms = 8);
    ("5 replay stages", List.length scan_replay_stages = 5);
  ]
