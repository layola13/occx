(* Cli round-20 bin/main root wiring semantics, adjacent
   standalone entries (2026-12-23, no-network/no-debug;
   hard rule to 2026-12-24 07:36 CST).

   bin/main stays integrator-owned and untouched
   (partition rule).  Rounds 11-18 pinned the root plan
   through bin_main_plan_bin_main_source.  This module extends it with
   the adjacent crates' standalone entry semantics as
   driver/plan data for the integrator:

   1. Standalone binaries beside `codex`:
      codex-execpolicy (check subcommand), codex-exec-
      server (run_standalone), and the tcp-tunnel SSH
      ProxyCommand entry (no standalone binary; reached
      through the hidden cli arm / desktop spawn).
   2. argv0/helper interplay: exec-server standalone
      dispatches arg0 helpers before clap; execpolicy
      parses clap directly; both exit through anyhow
      main (Error line, exit 1) vs clap (exit 2).
   3. bin_main_plan_standalone_entries = v5 + this round's steps, plus
      canonical argv examples for the adjacent entries
      with expected stream/exit for the differential
      loop.  Registration only, nothing executed.

   Reuse: in-library only -- Codex_cli_bin_main_handoff
   (plan v5), Codex_cli_execpolicy_bodies /
   _tunnel_auth (entry semantics).  ococ lib/cli.ml
   checked: opencode entry semantics, no codex dispatch
   wording, nothing carried verbatim per lion criterion;
   no link to ocaml_opencode_lib.  New-write share:
   100%. *)

module Bin_main_handoff = Codex_cli_bin_main_handoff
module EP = Codex_cli_execpolicy_bodies
module TA = Codex_cli_websocket_tunnel_auth

type standalone_entry = {
  se_binary : string;
  se_upstream : string;
  se_arg0_dispatch_first : bool;
  se_clap_name : string;
  se_exit_model : string;
}

let standalone_entries =
  [
    {
      se_binary = EP.standalone_binary_name;
      se_upstream = "execpolicy/src/main.rs";
      se_arg0_dispatch_first = false;
      se_clap_name = "codex-execpolicy";
      se_exit_model =
        "clap error/help exit 2/0; anyhow main Err exit 1 \
         with Error line; check success prints JSON + \
         newline on stdout, exit 0";
    };
    {
      se_binary = TA.exec_server_standalone_name;
      se_upstream = "exec-server-cli/src/{main,lib}.rs";
      se_arg0_dispatch_first = true;
      se_clap_name = "codex-exec-server";
      se_exit_model =
        "arg0 helpers before parse; clap error/help exit \
         2/0; legacy_keys failure anyhow exit 1; server \
         runs until shutdown signal/parent stdin close";
    };
    {
      se_binary = "(hidden cli arm, no standalone binary)";
      se_upstream = "tcp-tunnel/src/{lib,ssh}.rs";
      se_arg0_dispatch_first = false;
      se_clap_name = "tcp-tunnel";
      se_exit_model =
        "clap guard errors exit 2; setup failures surface \
         only SetupError display (status) or SSH tunnel \
         stream failed, exit 1; relay bytes on stdout";
    };
  ]

let standalone_root_argv_examples =
  [
    ( "codex-execpolicy --help",
      "0, stdout, about + check subcommand" );
    ( "codex-execpolicy check --help",
      "0, stdout, -r/--rules required, --pretty, \
       --resolve-host-executables, COMMAND trailing" );
    ( "codex-execpolicy check -r policy.rules -- git status",
      "0, stdout single-line JSON matchedRules/decision" );
    ( "codex-execpolicy check git status (no -r)",
      "2, stderr clap required-argument error" );
    ( "codex-exec-server --help",
      "0, stdout, flattened -c/--config + exec-server \
       command flags" );
    ( "codex-exec-server --version",
      "0, stdout version line" );
    ( "codex tcp-tunnel --help (hidden arm)",
      "0, stdout if addressed directly; absent from root \
       help listing" );
    ( "codex tcp-tunnel (no environment-id/target)",
      "2, stderr clap required-unless error" );
  ]

let integrator_steps_standalone =
  [
    "wire codex-execpolicy check to \
     Codex_cli_execpolicy_bodies load/format semantics; rules \
     engine from execpolicy-rules owner";
    "wire codex-exec-server standalone per \
     Codex_cli_websocket_tunnel_auth.exec_server_standalone_plan; \
     arg0 dispatch before parse";
    "wire tcp-tunnel arm guards/mode selection per \
     Codex_cli_websocket_tunnel_auth; transports integrator-owned";
    "websocket-auth policy construction from \
     Codex_cli_websocket_tunnel_auth.ws_try_into_settings at every \
     ws listener bind; unauthenticated non-loopback \
     gate before listen";
    "utils/cli bodies from Codex_cli_utils_options replace \
     ad-hoc -c handling: legacy_keys validation, \
     override-usage record, conversation/server \
     deprecation warnings";
    "adjacent inventory replay: 65 files / 142 tests / \
     92 deps in Codex_cli_adjacent_inventory; scan round-20 entries \
     after the hard rule";
  ]

let bin_main_plan_standalone_entries ~os ~version_line =
  Bin_main_handoff.bin_main_plan_bin_main_source ~os ~version_line
  @ [
      "adjacent standalone entries per \
       Codex_cli_standalone_entries.standalone_entries (execpolicy, \
       exec-server, tcp-tunnel arm)";
      "exec-server arg0 dispatch before clap; execpolicy \
       clap-direct; exit models per standalone_entries";
      "websocket-auth settings/policy/authorize from \
       Codex_cli_websocket_tunnel_auth at ws listener binds";
      "utils/cli -c semantics from Codex_cli_utils_options \
       (legacy schema, usage record, deprecation \
       warnings)";
      "adjacent argv smoke set is \
       Codex_cli_standalone_entries.standalone_root_argv_examples";
      "integrator order is Codex_cli_standalone_entries.\
       integrator_steps_standalone";
    ]

let standalone_entries_check () =
  [
    ("3 standalone entries", List.length standalone_entries = 3);
    ( "8 adjacent argv examples",
      List.length standalone_root_argv_examples = 8 );
    ( "plan v6 extends v5 by 6",
      List.length
        (bin_main_plan_standalone_entries ~os:"linux" ~version_line:"v")
      = List.length
          (Bin_main_handoff.bin_main_plan_bin_main_source ~os:"linux" ~version_line:"v")
        + 6 );
    ( "exec-server dispatches arg0 first",
      List.exists
        (fun e ->
          e.se_binary = "codex-exec-server"
          && e.se_arg0_dispatch_first)
        standalone_entries );
  ]
