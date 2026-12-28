(* Cli round-21 semantics facade (2026-12-23, no-network/
   no-debug; hard rule to 2026-12-24 07:36 CST).

   Clears the flattened-group long tail: the flag groups
   flattened into the cli spec from outside cli/exec/arg0
   and the round-20 adjacent crates -- tui/src/cli.rs and
   app-server/src/{startup_config,code_mode_host,
   plugin_mcp_launch}.rs -- were only transcribed at the
   flag surface through round 20.

   1. TUI cli: Codex_cli_tui_options -- 22-field
      inventory (14 skip / 6 visible / 2 flatten),
      InitialApprovalPreset, Deref/wrapper impls,
      mark_tui_args conflicts + auto-review help.
   2. Startup config: Codex_cli_startup_config --
      print_startup_config JSON-line discipline,
      read_startup_config sign-out/recovery tree,
      logout routing, startup_manager identity, error
      constructors, oauth::serve 3-method pipe machine.
   3. Host/launch: Codex_cli_code_mode_host_launch --
      RedactedHostUrlParser + parse_host_url order,
      transport selection, plugin launch order/overwrite
      + windows env casefold, 8-file/9-test inventory.
   4. Root: Codex_cli_flattened_root_plan bin_main_plan_flattened_groups
      (bin/main untouched).
   5. Scan: Codex_cli_scan_registry_flattened adds 40 concrete
      surfaces (264 total in this partition);
      registration only, nothing executed.

   Remaining after this round is integrator/other-track
   work only: bin/main rewiring, TUI/app-server/provider/
   config bodies behind the decisions, live transports,
   scan/integration replay after the hard rule, miniz
   crate-schedule byte identity, Windows/macOS OS-bound
   effects.  Nothing was run live. *)

include Codex_cli_tui_options
include Codex_cli_startup_config
include Codex_cli_code_mode_host_launch
include Codex_cli_flattened_root_plan
include Codex_cli_scan_registry_flattened
