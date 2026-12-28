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

module Config_types = Codex_config.Codex_config_toml_types

module Tui_slash = Codex_tui.Codex_slash
module Tui_chatwidget = Codex_tui.Codex_chatwidget

module Appserver_server = Codex_appserver.Codex_server
module Appserver_methods = Codex_appserver.Codex_methods
module Appserver_mcp = Codex_appserver.Codex_mcp

(* Round 7 long-tail modules, reachable from occx_lib. *)
module Config_bundle = Codex_config.Codex_config_plugin_archive_download
module Protocol_archive = Codex_protocol.Codex_archive_codec
module Cli_bundle_update = Codex_cli_parse.Bundle_update
module Provider_wire_plan = Codex_provider.Codex_wire_plan
module Tools_tree_sitter_grammar = Codex_tools.Codex_tree_sitter_grammar
module Sandbox_helper_stage = Codex_sandbox.Codex_helper_stage_order
module Sandbox_starlark = Codex_sandbox.Codex_starlark_value_semantics
module Tui_unicode_context = Codex_tui.Codex_unicode_context
module Tui_grapheme_emoji = Codex_tui.Codex_grapheme_emoji_sequence
module Appserver_responses = Codex_appserver.Codex_responses
module Appserver_responses_table = Codex_appserver.Codex_responses_table
module Appserver_client_sdk = Codex_appserver.Codex_client_sdk

(* Round 8 long-tail modules, reachable from occx_lib. *)
module Config_cloud_backend = Codex_config.Codex_config_cloud_backend
module Protocol_generated_schema = Codex_protocol.Codex_generated_schema
module Protocol_generated_python = Codex_protocol.Codex_generated_python
module Protocol_sdk_types = Codex_protocol.Codex_sdk_types
module Cli_live_exec = Codex_cli_parse.Pipeline_drivers
module Provider_live_pipeline = Codex_provider.Codex_request_execution_pipelines
module Tools_tree_sitter_lr = Codex_tools.Codex_tree_sitter_lr
module Sandbox_live_spawn = Codex_sandbox.Codex_platform_spawn_pipeline
module Tui_bidi_paragraph = Codex_tui.Codex_bidi_paragraph
module Tui_emoji_rgi = Codex_tui.Codex_emoji_rgi
module Appserver_test_client = Codex_appserver.Codex_test_client

(* Round 9 long-tail modules, reachable from occx_lib.  Root
   pipeline order: config live facts -> provider transport host
   root -> appserver host/daemon -> cli installer/helper dispatch
   -> tools live objects -> sandbox platform host -> tui paint;
   protocol JSON Schema/codec generation feeds appserver
   Codec_gen/Schema_ref.  Live execution behind these semantics
   stays post-transcription per hard rule. *)
module Config_live = Codex_config.Codex_config_auth_claims_proxy_routing
module Protocol_json_schema = Codex_protocol.Codex_json_schema
module Protocol_schema_semantics = Codex_protocol.Codex_json_schema_validator_codecs
module Cli_live_bodies = Codex_cli_parse.Daemon_helper_bodies
module Provider_root_wiring = Codex_provider.Codex_root_wiring
module Tools_live_approvals = Codex_tools.Codex_approval_policy_objects
module Tools_live_mcp_process = Codex_tools.Codex_mcp_server_process
module Sandbox_platform_host = Codex_sandbox.Codex_platform_host
module Tui_bidi_masking = Codex_tui.Codex_bidi_masking
module Tui_paint_exec = Codex_tui.Codex_paint_exec
module Tui_ucd_delta = Codex_tui.Codex_ucd_delta
module Appserver_host = Codex_appserver.Codex_appserver_daemon_transport_wiring

(* Differential fix round 1 root wiring. *)
module Appserver_core_adapter =
  Codex_appserver.Codex_appserver_core_turn_adapter

module Appserver_approval_channel =
  Codex_appserver.Codex_appserver_client_approval_channel

module Sandbox_execpolicy_check =
  Codex_sandbox.Codex_execpolicy_check_command

module Sandbox_debug_command = Codex_sandbox.Codex_debug_sandbox_command
module Tui_interactive_session = Codex_tui.Codex_interactive_session
module Tui_approval = Codex_tui.Codex_approval
module Tui_root_supply = Codex_tui.Codex_root_supply

(* Differential fix round 2 root wiring: track entry points the
   integrator drives from bin/main / root modules. *)
module Cli_subcommand_driver = Codex_cli_parse.Subcommand_driver
module Cli_doctor = Codex_cli_parse.Doctor
module Config_features_registry =
  Codex_config.Codex_config_features_registry
module Config_toml_edit = Codex_config.Codex_toml_edit
module Config_diagnostics = Codex_config.Codex_config_diagnostics
module Protocol_binary_entry = Codex_protocol.Codex_binary_protocol_entry
module Provider_auth_modes = Codex_provider.Codex_auth_modes
module Provider_unauthorized_recovery =
  Codex_provider.Codex_unauthorized_recovery
module Provider_models = Codex_provider.Codex_models
module Tools_registry_assembly = Codex_tools.Codex_tool_registry_assembly
module Appserver_schema_generation =
  Codex_appserver.Codex_appserver_schema_generation_driver
module Appserver_daemon_lifecycle =
  Codex_appserver.Codex_appserver_daemon_lifecycle_driver
module Appserver_daemon_update_loop =
  Codex_appserver.Codex_appserver_daemon_update_loop_worker
module Tui_slash_commands = Codex_tui.Codex_slash
module Config_mcp_text = Codex_config.Codex_config_mcp_text_rendering
