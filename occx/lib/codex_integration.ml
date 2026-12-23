(* Integration wiring (integrator-owned, see occx/CONTRACT.md).
   Each first-pass track library is referenced here as it is
   integrated, serially, so occx_lib links it and the module path
   is proven reachable.  Behavioural wiring into bin/main follows
   the vertical-slice order in CONTRACT.md section 8. *)

module Cli_parse = Codex_cli_parse

module Config_toml = Codex_config.Codex_toml
module Config_loader = Codex_config.Codex_config_loader

module Protocol_rollout = Codex_protocol.Codex_rollout
module Protocol_types = Codex_protocol.Codex_protocol_types
module Protocol_ids = Codex_protocol.Codex_ids

module Provider_responses = Codex_provider.Codex_responses
module Provider_auth = Codex_provider.Codex_auth

module Tools_registry = Codex_tools.Codex_registry
module Tools_apply_patch = Codex_tools.Codex_apply_patch

module Sandbox_bwrap = Codex_sandbox.Codex_bwrap
module Sandbox_execpolicy = Codex_sandbox.Codex_execpolicy
module Sandbox_linux = Codex_sandbox.Codex_linux_sandbox

module Config_types = Codex_config.Codex_config_types

module Tui_slash = Codex_tui.Codex_slash
module Tui_chatwidget = Codex_tui.Codex_chatwidget

module Appserver_server = Codex_appserver.Codex_server
module Appserver_methods = Codex_appserver.Codex_methods
module Appserver_mcp = Codex_appserver.Codex_mcp
