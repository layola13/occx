(* Cli differential scan registry expansion: probe-plan,
   thread-resolution, sandbox-launch and foreground
   bodies (2026-12-23, no-network/no-debug; hard rule to
   2026-12-24 07:36 CST).

   The adjacent-tests registry registered 316 surfaces.
   This expansion adds 24: doctor probe plans, exec
   thread resolution, debug-sandbox launch, remote-
   control foreground lifecycle, and the standing
   filename-norm re-check.  Registration only -- no
   comparison executed (hard rule; verdict not-run, the
   differential loop runs them after the lift).

   Reuse: in-library Codex_cli_scan_registry entry type,
   Codex_cli_scan_registry_adjacent_tests cumulative
   list; ococ has no oracle registry, nothing carried
   verbatim per lion criterion; no link to
   ocaml_opencode_lib.  New-write share: 100%. *)

module S = Codex_cli_scan_registry
module Scan_adjacent_tests = Codex_cli_scan_registry_adjacent_tests

let scan_entries_probe_bodies =
  [
    (* doctor-probe-plans (6) *)
    S.entry "doctor-reachability-plan" "doctor-probe-plans"
      "cli/src/doctor.rs provider_reachability_plan_from_parts"
      "codex_cli_doctor_probe_plans" S.Golden_bytes
      "api-key/chatgpt/not-required endpoint shapes, route probe"
      "none known";
    S.entry "doctor-reachability-mode" "doctor-probe-plans"
      "cli/src/doctor.rs provider_auth_reachability_mode_from_auth"
      "codex_cli_doctor_probe_plans" S.Golden_bytes
      "env/stored-auth precedence arms" "none known";
    S.entry "doctor-stored-auth-issues" "doctor-probe-plans"
      "cli/src/doctor.rs stored_auth_issues"
      "codex_cli_doctor_probe_plans" S.Golden_bytes
      "8 auth-mode issue arms verbatim" "none known";
    S.entry "doctor-route-probe-outcome" "doctor-probe-plans"
      "cli/src/doctor.rs provider_route_probe_url + outcome"
      "codex_cli_doctor_probe_plans" S.Golden_bytes
      "2xx/401/403 ok, 404 fail, else warning; issue rows"
      "none known";
    S.entry "doctor-probe-fallbacks" "doctor-probe-plans"
      "cli/src/doctor.rs mcp/http probe + dns family details"
      "codex_cli_doctor_probe_plans" S.Golden_bytes
      "HEAD then GET, combined error; DNS counts/first family"
      "mock endpoints only, no live network";
    S.entry "doctor-rollout-stats-stdio" "doctor-probe-plans"
      "cli/src/doctor.rs rollout stats + stdio_command_resolves"
      "codex_cli_doctor_probe_plans" S.Golden_bytes
      "scan latch/averages; PATH/PATHEXT resolution arms"
      "windows PATHEXT arm not executable on linux x64";
    (* exec-thread-resolution (6) *)
    S.entry "exec-thread-start-params" "exec-thread-resolution"
      "exec/src/lib.rs thread_start_params_from_config"
      "codex_cli_exec_thread_resolution" S.Golden_bytes
      "permissions suppress sandbox; daybreak/history gates"
      "none known";
    S.entry "exec-inherited-permissions" "exec-thread-resolution"
      "exec/src/lib.rs inherited_thread_permissions"
      "codex_cli_exec_thread_resolution" S.Golden_bytes
      "explicitness from overrides+launch layers, downgrade re-resolve"
      "none known";
    S.entry "exec-thread-resume-params" "exec-thread-resolution"
      "exec/src/lib.rs thread_resume_params_from_config"
      "codex_cli_exec_thread_resolution" S.Golden_bytes
      "cwd/sandbox/permissions explicit-only, exclude_turns"
      "none known";
    S.entry "exec-resume-last-resolution" "exec-thread-resolution"
      "exec/src/lib.rs resolve_resume_thread_id --last arm"
      "codex_cli_exec_thread_resolution" S.Golden_bytes
      "state-db then rollout scan, meta-id and cwd gates"
      "none known";
    S.entry "exec-resume-named-resolution" "exec-thread-resolution"
      "exec/src/lib.rs resolve_resume_thread_id named arm"
      "codex_cli_exec_thread_resolution" S.Golden_bytes
      "uuid, exact title, rollout name, search paging order"
      "none known";
    S.entry "exec-turn-backfill" "exec-thread-resolution"
      "exec/src/lib.rs maybe_backfill_turn_completed_items"
      "codex_cli_exec_thread_resolution" S.Golden_bytes
      "paginated merge/cursor errors, legacy warn-only arm"
      "none known";
    (* debug-sandbox-launch (5) *)
    S.entry "sandbox-launch-entries" "debug-sandbox-launch"
      "cli/src/debug_sandbox.rs seatbelt/linux/windows entries"
      "codex_cli_debug_sandbox_launch" S.Exit_and_streams
      "platform rejection wording, piped/log-denials arms"
      "seatbelt/windows arms not executable on linux x64";
    S.entry "sandbox-launch-profile" "debug-sandbox-launch"
      "cli/src/debug_sandbox.rs start_command_under_sandbox profile"
      "codex_cli_debug_sandbox_launch" S.Golden_bytes
      "external-to-read-only, disable-network rejection, rebuild"
      "none known";
    S.entry "sandbox-launch-backend" "debug-sandbox-launch"
      "cli/src/debug_sandbox.rs backend + transparent-tcp selection"
      "codex_cli_debug_sandbox_launch" S.Golden_bytes
      "enforcement x type matrix, proxy requirement errors"
      "windows session arm not executable on linux x64";
    S.entry "sandbox-launch-credentials" "debug-sandbox-launch"
      "cli/src/debug_sandbox.rs credential rules + proxy gating"
      "codex_cli_debug_sandbox_launch" S.Exit_and_streams
      "silent exit 1 arms, duplicate/conflict errors"
      "linux only";
    S.entry "sandbox-launch-config" "debug-sandbox-launch"
      "cli/src/debug_sandbox.rs load/build config two-pass"
      "codex_cli_debug_sandbox_launch" S.Golden_bytes
      "legacy read-only rebuild, managed-requirements mode"
      "none known";
    (* remote-control-foreground (5) *)
    S.entry "remote-control-dispatch" "remote-control-foreground"
      "cli/src/remote_control_cmd.rs run dispatch"
      "codex_cli_remote_control_foreground" S.Exit_and_streams
      "bare/start/stop/pair arms, no-daemon rejection"
      "none known";
    S.entry "remote-control-daemon-eligible"
      "remote-control-foreground"
      "cli/src/remote_control_cmd.rs daemon_eligible"
      "codex_cli_remote_control_foreground" S.Golden_bytes
      "overrides/workload/exec-url/elevated/drvfs disqualifiers"
      "windows elevated arm not executable on linux x64";
    S.entry "remote-control-foreground-setup"
      "remote-control-foreground"
      "cli/src/remote_control_cmd.rs foreground socket/runtime"
      "codex_cli_remote_control_foreground" S.Golden_bytes
      "codex-rc- tempdir vs windows pid socket, runtime options"
      "windows socket arm not executable on linux x64";
    S.entry "remote-control-startup-race"
      "remote-control-foreground"
      "cli/src/remote_control_cmd.rs startup/wait races"
      "codex_cli_remote_control_foreground" S.Exit_and_streams
      "ready/stopped/failed/exited followups, abort plan"
      "none known";
    S.entry "remote-control-json-shapes"
      "remote-control-foreground"
      "cli/src/remote_control_cmd.rs start JSON output"
      "codex_cli_remote_control_foreground" S.Golden_bytes
      "camelCase fields, daemon field skip rule, check points"
      "none known";
    (* filename-norm (2, standing) *)
    S.entry "filename-norm-probe-body-modules" "filename-norm"
      "occx/lib/cli new filenames this pass"
      "codex_cli_module_rename_registry" S.Golden_bytes
      "doctor_probe_plans/exec_thread_resolution/debug_sandbox_launch/remote_control_foreground/scan_registry_probe_bodies all semantic"
      "standing item: re-check every round";
    S.entry "filename-norm-inventory-probe-bodies" "filename-norm"
      "occx/lib/cli .ml inventory after this pass"
      "codex_cli_module_rename_registry" S.Golden_bytes
      "86 .ml files, zero serial/index residue"
      "standing item: re-check every round";
  ]

let scan_entry_count_probe_bodies =
  List.length scan_entries_probe_bodies

let scan_entries_all =
  Scan_adjacent_tests.scan_entries_all @ scan_entries_probe_bodies

let scan_entry_count_all = List.length scan_entries_all

let scan_categories_probe_bodies =
  List.sort_uniq compare
    (List.map (fun e -> e.S.se_category) scan_entries_probe_bodies)

let scan_count_in_category_probe_bodies category =
  List.length
    (List.filter (fun e -> e.S.se_category = category)
       scan_entries_probe_bodies)

let scan_names_unique_all_probe_bodies () =
  let names = List.map (fun e -> e.S.se_name) scan_entries_all in
  List.length (List.sort_uniq compare names) = List.length names

let render_scan_table_probe_bodies () =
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
      scan_entries_probe_bodies
  in
  header ^ String.concat "" rows

let scan_probe_bodies_check () =
  [
    ("24 new scan entries", scan_entry_count_probe_bodies = 24);
    ("340 scan entries total", scan_entry_count_all = 316 + 24);
    ("scan names unique overall", scan_names_unique_all_probe_bodies ());
    ("5 new categories", List.length scan_categories_probe_bodies = 5);
    ( "filename-norm standing item re-registered",
      scan_count_in_category_probe_bodies "filename-norm" = 2 );
    ( "every new entry concrete",
      List.for_all
        (fun e -> e.S.se_upstream <> "" && e.S.se_exit <> "")
        scan_entries_probe_bodies );
  ]
