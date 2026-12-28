(* Cli round-21 bin/main root wiring semantics, flattened
   group bodies (2026-12-23, no-network/no-debug; hard
   rule to 2026-12-24 07:36 CST).

   bin/main stays integrator-owned and untouched
   (partition rule).  Round 20 pinned bin_main_plan_standalone_entries.
   This module extends it with the round-21 flattened
   groups whose bodies are now transcribed: tui Cli
   internal controls + mark_tui_args, app-server
   startup_config print/oauth arms, code-mode host
   transport selection, plugin MCP launch settings.
   Registration only, nothing executed.

   Reuse: in-library only -- Codex_cli_standalone_entries
   (plan v6), round-21 tui/startup/host_launch modules.
   ococ lib/cli.ml checked: opencode entry semantics,
   nothing carried verbatim per lion criterion; no link
   to ocaml_opencode_lib.  New-write share: 100%. *)

module Standalone_entries = Codex_cli_standalone_entries

let integrator_steps_flattened =
  [
    "root/resume/fork TUI entry builds tui Cli per \
     Codex_cli_tui_options field table: 14 skip controls set by wrapper, \
     mark_tui_args conflicts enforced at parse";
    "app-server --print-startup-config arm per \
     Codex_cli_startup_config.startup_print_plan: one JSON line on stdout, \
     nonzero exit with startup configuration unavailable on failure";
    "app-server --startup-oauth arm per \
     Codex_cli_startup_config.startup_oauth_serve_plan: 3-method pipe, \
     one attempt, changed notification before login reply";
    "app-server --code-mode-host per \
     Codex_cli_code_mode_host_launch.code_mode_transport_of_args: omitted Local, \
     explicit Grpc(url), redacted parser errors";
    "plugin MCP launch flags per \
     Codex_cli_code_mode_host_launch.plugin_launch_into_settings_plan into Core \
     McpLaunchSettings; never written to shared config";
    "round-21 inventory replay: 8 files / 1241 lines / 9 tests; scan \
     round-21 entries after the hard rule";
  ]

let flattened_root_argv_examples =
  [
    ( "codex --ask-for-approval never --auto-review",
      "2, stderr clap conflict approval_policy vs auto_review \
       (mark_tui_args)" );
    ( "codex --dangerously-bypass-approvals-and-sandbox -a never",
      "2, stderr clap conflict approval_policy vs bypass flag" );
    ( "codex app-server --print-startup-config",
      "0, stdout one JSON line {appServerVersion, configRequirements}" );
    ( "codex app-server --print-startup-config --startup-sign-out",
      "stdout one JSON line; sign-out sequence before emit" );
    ( "codex app-server --startup-oauth",
      "stdio pipe: 3 methods, changed notification, deferred login reply" );
    ( "codex app-server --startup-client-info '{...}' (no startup mode)",
      "2, stderr clap requires startup_mode" );
    ( "codex app-server --code-mode-host https://example.test",
      "Grpc transport selected; no stdout surface" );
    ( "codex app-server --code-mode-host http://alice:secret@example.test",
      "2, stderr credentials wording, secret not echoed" );
  ]

let bin_main_plan_flattened_groups ~os ~version_line =
  Standalone_entries.bin_main_plan_standalone_entries ~os ~version_line
  @ [
      "tui Cli skip controls + mark_tui_args per Codex_cli_tui_options";
      "startup print/oauth arms per Codex_cli_startup_config plans; stdout \
       JSON-line discipline";
      "code-mode host transport + redacted parser per \
       Codex_cli_code_mode_host_launch";
      "plugin MCP launch settings per Codex_cli_code_mode_host_launch into Core";
      "flattened argv smoke set is \
       Codex_cli_flattened_root_plan.flattened_root_argv_examples";
      "integrator order is Codex_cli_flattened_root_plan.integrator_steps_flattened";
    ]

let flattened_root_plan_check () =
  [
    ("6 integrator steps", List.length integrator_steps_flattened = 6);
    ("8 argv examples", List.length flattened_root_argv_examples = 8);
    ( "plan v7 extends v6 by 6",
      List.length (bin_main_plan_flattened_groups ~os:"linux" ~version_line:"v")
      = List.length (Standalone_entries.bin_main_plan_standalone_entries ~os:"linux" ~version_line:"v")
        + 6 );
  ]
