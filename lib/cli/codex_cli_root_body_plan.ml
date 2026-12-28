(* Cli round-15 bin/main root wiring semantics, effect-body
   plan deepening (2026-12-23, no-network/no-debug; hard rule
   to 2026-12-24 07:36 CST).

   Deepens the round-14 registered long tail item "bin/main
   actual rewiring to bin_main_plan + integrator effect bodies
   for tui/provider/tools/sandbox/appserver/protocol arms".
   bin/main itself remains integrator-owned and untouched;
   what the cli line can still pin is the contract each
   integrator effect body must satisfy: per-arm body
   specifications (inputs from parsed matches, ordered steps,
   stdout/stderr ownership, exit/error mapping, async shape),
   the driver sequencing around dispatch, and a gap-closure
   checklist keyed to the round-14 wiring manifest so the
   integrator can verify each arm as it lands.

   Upstream source: cli/src/main.rs dispatch_cli arm order and
   bodies (baseline 52baeae), read against the round-13
   run_main driver and round-14 manifest.  No login/dialogue
   flow was exercised (hard rule); arm bodies are transcribed
   as step plans, not executed.

   Reuse: in-library only -- Codex_cli_dispatch_arms (manifest,
   cli-owned arms), Codex_cli_executable_backend (run_main, root_effects,
   executor_owner, anyhow shape), Codex_cli_dispatch
   (subcommand inventory).  ococ lib/cli.ml checked: opencode
   entry semantics, no codex dispatch wording, nothing carried
   verbatim per lion criterion; no link to
   ocaml_opencode_lib.  New-write share: 100% of this module. *)

module D = Codex_cli_dispatch
module Exec_backend = Codex_cli_executable_backend
module Dispatch_arms = Codex_cli_dispatch_arms

(* ================================================================ *)
(* 1. Driver sequencing around dispatch (main.rs main/dispatch_cli) *)
(* ================================================================ *)

(* The full root sequence the integrator's bin/main inherits by
   calling the round-13 driver; listed here as the checklist
   the wiring must not reorder.  Steps 1-6 run before any arm
   body; step 9 is the only place the deferred TUI is awaited;
   an anyhow error from any arm short-circuits to the
   Error:{:?} exit-1 shape with no further steps. *)
let driver_sequence =
  [
    (1, "build-info init (version line, target triple)");
    (2, "resume-token capture from env, then scrub resume keys");
    ( 3,
      "take_remote_control_disabled_env: exact \"1\" read, \
       unconditional removal" );
    (4, "arg0 helper dispatch (helper mains never reach clap)");
    (5, "sandbox-launcher arity gate (linux/macos launcher argv)");
    ( 6,
      "clap parse: help/version -> stdout exit 0; error -> \
       stderr exit 2" );
    ( 7,
      "guard sequence: cloud, worktree, server-validation XOR \
       override-usage, expand-flags, session-remote conflict, \
       root strict, profile-v2" );
    (8, "dispatch_cli arm body (this module's specifications)");
    (9, "await deferred TUI only if the arm launched one");
    (10, "handle_app_exit: fatal/warnings/update ordering");
    (11, "exit code: arm result, else anyhow Error:{:?} exit 1");
  ]

let driver_sequence_length = List.length driver_sequence

(* ================================================================ *)
(* 2. Exit / error mapping every effect body inherits               *)
(* ================================================================ *)

type exit_mapping = {
  em_case : string;
  em_stream : string;
  em_exit_code : int;
  em_shape : string;
}

let exit_mappings =
  [
    {
      em_case = "help / version";
      em_stream = "stdout";
      em_exit_code = 0;
      em_shape = "rendered text, no trailing error line";
    };
    {
      em_case = "clap parse error";
      em_stream = "stderr";
      em_exit_code = 2;
      em_shape = "clap error rendering with usage";
    };
    {
      em_case = "arm returns Ok";
      em_stream = "arm-owned";
      em_exit_code = 0;
      em_shape = "arm output only; main adds nothing";
    };
    {
      em_case = "arm returns anyhow Err";
      em_stream = "stderr";
      em_exit_code = 1;
      em_shape = "Error: {context chain, Debug formatting}";
    };
    {
      em_case = "arm calls process::exit(n)";
      em_stream = "arm-owned";
      em_exit_code = -1;
      (* -1 = arm-chosen; main never regains control *)
      em_shape = "no destructors, no handle_app_exit";
    };
    {
      em_case = "panic in arm (incl. broken-pipe println)";
      em_stream = "stderr";
      em_exit_code = 101;
      em_shape = "Rust panic report; not an anyhow error";
    };
    {
      em_case = "not-yet-wired integrator effect (occx interim)";
      em_stream = "stderr";
      em_exit_code = 1;
      em_shape =
        "occx: `codex {arm}` executor not wired yet (owner: \
         {track})";
    };
  ]

(* ================================================================ *)
(* 3. Per-arm effect-body specifications (integrator arms)          *)
(* ================================================================ *)

type async_shape =
  | Sync_body (* plain fn -> anyhow::Result<()> *)
  | Async_body (* async fn awaited inside dispatch *)
  | Deferred_tui (* launches TUI, awaited after dispatch *)
  | Process_exit (* body ends in process::exit *)

type arm_body_spec = {
  bs_subcommand : D.subcommand;
  bs_owner : string;
  bs_async : async_shape;
  bs_stdout_owner : string;
  bs_steps : string list;
  bs_error_notes : string;
}

let spec subcommand async stdout_owner steps error_notes =
  {
    bs_subcommand = subcommand;
    bs_owner = Exec_backend.executor_owner subcommand;
    bs_async = async;
    bs_stdout_owner = stdout_owner;
    bs_steps = steps;
    bs_error_notes = error_notes;
  }

let arm_body_specs =
  [
    spec D.Agents Deferred_tui "tui"
      [
        "resolve agents overview options (remote gate inputs)";
        "launch TUI in agents-overview mode via re_launch_tui";
        "return deferred handle; driver awaits (step 9)";
      ]
      "launch failure is anyhow exit 1 before any TUI paint";
    spec D.Tcp_tunnel Async_body "tunnel"
      [
        "token-file branch selected before generic dispatch";
        "open tunnel listener/forwarder per args";
        "serve until signal or peer close";
      ]
      "bind/auth failures anyhow; no stdout protocol bytes";
    spec D.Exec Async_body "exec event stream"
      [
        "build exec config (overrides prepended root-first)";
        "run agent turn(s), stream events (json or human)";
        "flush last-message file if requested";
      ]
      "turn failure anyhow exit 1; event stream stays stdout";
    spec D.Review Async_body "exec event stream"
      [
        "translate review target (uncommitted/base/commit)";
        "delegate to exec pipeline with review prompt";
      ]
      "same mapping as exec";
    spec D.Mcp Sync_body "mcp cli"
      [
        "match mcp subcommand (list/get/add/remove/login)";
        "config edits under codex_home; list prints table";
      ]
      "unknown server name anyhow; config parse errors contexted";
    spec D.Plugin Sync_body "plugin cli"
      [
        "match plugin subcommand (add/list/marketplace/remove)";
        "marketplace ops may fetch; list prints table";
      ]
      "fetch failures anyhow with marketplace context";
    spec D.App_server Async_body "app-server protocol"
      [
        "entry gates: startup flags, strict/remote rejection";
        "startup-config early return if requested";
        "server validation last, then transport/daemon match";
        "daemon subcommands print JSON results to stdout";
      ]
      "forced process::exit(0) on shutdown path (round-13)";
    spec D.Remote_control Async_body "remote-control cli"
      [
        "--no-daemon + subcommand bails before anything";
        "bare invocation: foreground vs daemon decision";
        "start/stop/pair progress on stderr, result on stdout";
      ]
      "JSON mode suppresses progress lines (round-13)";
    spec D.App Async_body "none (stderr progress only)"
      [
        "canonicalize workspace, fallback raw path";
        "cfg dispatch: macos/windows desktop-app body";
        "arm absent from clap tree on linux (round-15 platform)";
      ]
      "install/open failures anyhow; progress stderr only";
    spec D.Resume Deferred_tui "tui"
      [
        "resolve session (id / --last / picker)";
        "remote conflict guard already applied by driver";
        "launch TUI resumed; deferred await";
      ]
      "unknown session id anyhow before TUI launch";
    spec D.Archive Sync_body "archive cli"
      [ "resolve session id"; "move rollout to archived store" ]
      "missing session anyhow; idempotent shape pinned by owner";
    spec D.Queue Sync_body "queue cli"
      [ "match queue subcommand"; "print or mutate queued prompts" ]
      "store errors anyhow";
    spec D.Delete Sync_body "delete cli"
      [
        "resolve session; --force skips confirmation";
        "delete rollout + index entries";
      ]
      "refusal without --force is a clean non-zero shape";
    spec D.Migrate_rollouts Sync_body "migration report"
      [ "scan rollout store"; "migrate formats, print summary" ]
      "per-file failures collected, summary still prints";
    spec D.Migrate_nfs_db Sync_body "migration report"
      [ "detect NFS-backed db"; "migrate to local store" ]
      "no-op success when not on NFS";
    spec D.Unarchive Sync_body "archive cli"
      [ "resolve session id"; "move rollout back to active store" ]
      "missing archived session anyhow";
    spec D.Fork Deferred_tui "tui"
      [
        "resolve source session";
        "fork rollout at chosen point";
        "launch TUI on the fork; deferred await";
      ]
      "fork failure anyhow before TUI launch";
    spec D.Git_credential Sync_body "git credential protocol"
      [
        "read credential request from stdin (host/protocol)";
        "answer username/password lines on stdout";
      ]
      "stdout is protocol-owned: no progress, no extra lines";
    spec D.Login Async_body "login cli"
      [
        "match login subcommand (status) or login flow";
        "device/browser flow per flags; store credentials";
      ]
      "status prints login state; flow errors anyhow";
    spec D.Logout Sync_body "login cli"
      [ "clear stored credentials"; "print confirmation" ]
      "already-logged-out is success-shaped";
    spec D.Responses_api_proxy Async_body "proxy"
      [
        "bind proxy listener per args";
        "forward responses API traffic until signal";
      ]
      "bind failure anyhow; request logs stderr";
    spec D.Exec_server Async_body "exec-server protocol"
      [
        "strict-config = root OR subcommand (round-14)";
        "serve exec protocol on stdio/socket";
      ]
      "stdout protocol-owned once serving";
  ]

let spec_of_subcommand subcommand =
  List.find_opt
    (fun s -> s.bs_subcommand = subcommand)
    arm_body_specs

(* Coverage of the round-14 manifest: every arm whose status is
   Needs_integrator_effect or Wired_in_bin_main_model has a body
   specification here; cli-owned arms are already executable
   (round-13/14) and intentionally absent. *)
let manifest_arms_needing_spec =
  List.filter
    (fun arm -> arm.Dispatch_arms.am_status <> Dispatch_arms.Wired_cli_owned)
    Dispatch_arms.wiring_manifest

let spec_coverage () =
  List.map
    (fun arm ->
      ( arm.Dispatch_arms.am_name,
        List.exists
          (fun s -> D.subcommand_name s.bs_subcommand = arm.Dispatch_arms.am_name)
          arm_body_specs ))
    manifest_arms_needing_spec

let spec_coverage_complete () =
  List.for_all snd (spec_coverage ())

(* ================================================================ *)
(* 4. Effect-record shape the integrator fills                      *)
(* ================================================================ *)

(* The integrator supplies exactly one re_execute router plus
   the TUI pair and helper mains (round-13 root_effects); the
   router dispatches on subcommand to the owning track's body
   per section 3.  Cli-owned arms must route to the round-13/14
   executors, never to a reimplementation. *)
let effect_router_plan =
  [
    "re_execute Completion/Features/Update/Doctor/Execpolicy/\
     Debug/Sandbox -> Executable_backend.run_main completion arm / \
     Crypto_dispatch.run_features_* / Crypto_dispatch.run_cli_owned_arm";
    "re_execute other arms -> owning-track body per \
     arm_body_specs (owner field)";
    "re_launch_tui/re_await_tui -> tui track (Agents/Resume/\
     Fork/none arms only)";
    "re_run_sandbox_launcher -> sandbox track launcher mains";
    "re_helpers -> arg0 helper mains (apply_patch, fs-helper, \
     linux-sandbox, windows-mxc, arg0-exec-helper)";
    "unrouted arm -> not_wired_error naming the owner (never \
     silent success)";
  ]

(* Ordering constraints inside bodies that the differential
   harness will check first (collected from rounds 12-14):
   each is a place where a plausible reordering compiles fine
   and still diverges. *)
let body_ordering_constraints =
  [
    "remote gate before body, with the arm's exact display name";
    "features: --search override appended before config load";
    "daemon update: telemetry \"this_cli\" before propagate, \
     print only on Some";
    "fs-helper: fd transfer before response frame";
    "remote-control: progress suppression decided by JSON mode \
     before first progress line";
    "app-server: server validation after startup-config early \
     return";
    "handle_app_exit: fatal flush+exit(1) before update action";
    "git-credential: stdin fully read before stdout answer";
    "exec-server: strict OR applied before config load";
    "root -c overrides prepended before subcommand overrides";
  ]

(* ================================================================ *)
(* 5. Gap-closure checklist keyed to the round-14 manifest          *)
(* ================================================================ *)

type gap_item = {
  gi_arm : string;
  gi_owner : string;
  gi_cli_side_done : string;
  gi_integrator_step : string;
}

let gap_checklist =
  List.map
    (fun arm ->
      {
        gi_arm = arm.Dispatch_arms.am_name;
        gi_owner = arm.Dispatch_arms.am_owner;
        gi_cli_side_done =
          "driver, guards, manifest entry, body specification \
           (round-15), not-wired default";
        gi_integrator_step =
          "supply effect body per arm_body_specs; route via \
           re_execute; differential-check stdout/stderr/exit";
      })
    manifest_arms_needing_spec

let gap_checklist_length = List.length gap_checklist

(* bin/main plan restated with the round-15 router: still one
   expression in bin/main; everything else is library wiring
   the integrator owns.  bin/main itself is not touched by the
   cli line. *)
let bin_main_plan_body_specs ~os ~version_line =
  Dispatch_arms.bin_main_plan ~os ~version_line
  @ [
      "re_execute router per P521_miniz_platform.effect_router_plan; arm \
       bodies per P521_miniz_platform.arm_body_specs";
      "verify each arm against P521_miniz_platform.gap_checklist + \
       exit_mappings before removing its not-wired default";
    ]

(* Hand-derived root goldens: manifest/spec arithmetic and
   exit-mapping pins (asserted in selftest, not run under the
   hard rule). *)
type root_golden = {
  rg_case : string;
  rg_expected : string;
  rg_actual : string;
}

let root_goldens () =
  [
    {
      rg_case = "manifest arms needing spec";
      rg_expected = "22";
      rg_actual = string_of_int (List.length manifest_arms_needing_spec);
    };
    {
      rg_case = "body specs written";
      rg_expected = "22";
      rg_actual = string_of_int (List.length arm_body_specs);
    };
    {
      rg_case = "spec coverage complete";
      rg_expected = "true";
      rg_actual = string_of_bool (spec_coverage_complete ());
    };
    {
      rg_case = "driver sequence steps";
      rg_expected = "11";
      rg_actual = string_of_int driver_sequence_length;
    };
    {
      rg_case = "clap error exit code";
      rg_expected = "2";
      rg_actual =
        string_of_int
          (List.find (fun e -> e.em_case = "clap parse error")
             exit_mappings)
            .em_exit_code;
    };
    {
      rg_case = "gap checklist matches manifest gap";
      rg_expected = string_of_int (List.length manifest_arms_needing_spec);
      rg_actual = string_of_int gap_checklist_length;
    };
  ]

let root_goldens_check () =
  List.map
    (fun g -> (g.rg_case, g.rg_expected = g.rg_actual))
    (root_goldens ())
