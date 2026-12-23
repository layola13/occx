# T1 config coverage checklist (second pass, OCCX-023/024)

Upstream baseline 52baeae: codex-rs/config + cloud-config + config-schema + model-provider-info.
Files: 149 total (94 non-test, 55 test), 50580 lines upstream.
Every file is inventoried with its public surface in codex_config_surface.ml
(917 items: struct fields / enum variants / consts / fns) and carried
semantically by the occx module named below. Test files are checklist
references for the differential pass; occx self-checks live in
codex_config_test.ml (89 checks).

| Upstream file | Lines | Kind | occx module |
|---|---:|---|---|
| config/examples/generate-proto.rs | 20 | src | Codex_config_types |
| config/src/application_requirements.rs | 74 | src | Codex_config_requirements |
| config/src/application_requirements_tests.rs | 348 | test | Codex_config_requirements |
| config/src/application_storage_requirements.rs | 75 | src | Codex_config_requirements |
| config/src/application_storage_requirements_tests.rs | 171 | test | Codex_config_requirements |
| config/src/auth_policy.rs | 62 | src | Codex_config_extensions |
| config/src/bedrock_runtime_tests.rs | 49 | test | Codex_config_types |
| config/src/browser_computer_use_requirements.rs | 144 | src | Codex_config_requirements |
| config/src/browser_computer_use_requirements_tests.rs | 137 | test | Codex_config_requirements |
| config/src/browser_use.rs | 27 | src | Codex_config_extensions |
| config/src/browser_use_tests.rs | 53 | test | Codex_config_extensions |
| config/src/cloud_config_bundle.rs | 595 | src | Codex_config_cloud |
| config/src/cloud_config_bundle_tests.rs | 331 | test | Codex_config_cloud |
| config/src/cloud_config_layers.rs | 129 | src | Codex_config_cloud |
| config/src/cloud_config_layers_tests.rs | 252 | test | Codex_config_cloud |
| config/src/codex_home_symlink.rs | 29 | src | Codex_config_state |
| config/src/computer_use.rs | 40 | src | Codex_config_extensions |
| config/src/computer_use_tests.rs | 55 | test | Codex_config_extensions |
| config/src/config_layer_source.rs | 162 | src | Codex_config_layer |
| config/src/config_requirements.rs | 2986 | src | Codex_config_requirements |
| config/src/config_requirements_tests.rs | 1879 | test | Codex_config_requirements |
| config/src/config_server.rs | 127 | src | Codex_config_cloud |
| config/src/config_toml.rs | 1280 | src | Codex_config_types |
| config/src/config_toml_tests.rs | 332 | test | Codex_config_types |
| config/src/constraint.rs | 348 | src | Codex_config_requirements |
| config/src/diagnostics.rs | 538 | src | Codex_config_diagnostics |
| config/src/feature_policy.rs | 96 | src | Codex_config_extensions |
| config/src/filesystem_constraints.rs | 63 | src | Codex_config_requirements |
| config/src/fingerprint.rs | 73 | src | Codex_config_state |
| config/src/fingerprint_tests.rs | 27 | test | Codex_config_state |
| config/src/guardian.rs | 113 | src | Codex_config_extensions |
| config/src/guardian_policy.rs | 102 | src | Codex_config_extensions |
| config/src/guardian_tests.rs | 154 | test | Codex_config_extensions |
| config/src/hook_config.rs | 79 | src | Codex_config_extensions |
| config/src/hooks_tests.rs | 394 | test | Codex_config_extensions |
| config/src/host_name.rs | 120 | src | Codex_config_state |
| config/src/in_app_browser_requirements.rs | 15 | src | Codex_config_requirements |
| config/src/in_app_browser_requirements_tests.rs | 145 | test | Codex_config_requirements |
| config/src/key_aliases.rs | 127 | src | Codex_config_state |
| config/src/lib.rs | 276 | src | Codex_config_types |
| config/src/loader/application.rs | 99 | src | Codex_config_state |
| config/src/loader/cloud_layers_tests.rs | 452 | test | Codex_config_cloud |
| config/src/loader/diagnostics_tests.rs | 191 | test | Codex_config_state |
| config/src/loader/layer_io.rs | 219 | src | Codex_config_state |
| config/src/loader/layer_precedence_tests.rs | 808 | test | Codex_config_state |
| config/src/loader/layer_selection_tests.rs | 344 | test | Codex_config_state |
| config/src/loader/local.rs | 457 | src | Codex_config_state |
| config/src/loader/macos.rs | 280 | src | Codex_config_state |
| config/src/loader/macos_tests.rs | 140 | test | Codex_config_state |
| config/src/loader/managed_preferences_tests.rs | 273 | test | Codex_config_state |
| config/src/loader/managed_project_discovery_tests.rs | 715 | test | Codex_config_state |
| config/src/loader/managed_requirements.rs | 297 | src | Codex_config_requirements |
| config/src/loader/mod.rs | 2231 | src | Codex_config_state |
| config/src/loader/project_discovery.rs | 43 | src | Codex_config_state |
| config/src/loader/project_layers_tests.rs | 217 | test | Codex_config_state |
| config/src/loader/project_trust_tests.rs | 996 | test | Codex_config_state |
| config/src/loader/projectless_directory_tests.rs | 176 | test | Codex_config_state |
| config/src/loader/requirements_tests.rs | 477 | test | Codex_config_requirements |
| config/src/loader/test_support.rs | 188 | src | Codex_config_state |
| config/src/loader/windows.rs | 69 | src | Codex_config_state |
| config/src/loader/worktree_hooks_tests.rs | 386 | test | Codex_config_extensions |
| config/src/marketplace_edit.rs | 385 | src | Codex_toml_edit |
| config/src/mcp_edit.rs | 57 | src | Codex_toml_edit |
| config/src/mcp_ema.rs | 425 | src | Codex_config_mcp |
| config/src/mcp_ema_cancellation.rs | 85 | src | Codex_config_mcp |
| config/src/mcp_ema_tests.rs | 328 | test | Codex_config_mcp |
| config/src/mcp_header_helper.rs | 141 | src | Codex_config_mcp |
| config/src/mcp_header_helper_tests.rs | 104 | test | Codex_config_mcp |
| config/src/mcp_requirements.rs | 95 | src | Codex_config_requirements |
| config/src/mcp_requirements_tests.rs | 259 | test | Codex_config_requirements |
| config/src/mcp_types.rs | 762 | src | Codex_config_mcp |
| config/src/mcp_types_tests.rs | 819 | test | Codex_config_mcp |
| config/src/merge.rs | 257 | src | Codex_config_state |
| config/src/merge_tests.rs | 759 | test | Codex_config_state |
| config/src/model_provider_defaults.rs | 28 | src | Codex_config_model_provider |
| config/src/model_provider_requirements.rs | 113 | src | Codex_config_model_provider |
| config/src/model_provider_requirements_tests.rs | 100 | test | Codex_config_model_provider |
| config/src/overrides.rs | 101 | src | Codex_config_state |
| config/src/path_context.rs | 116 | src | Codex_config_state |
| config/src/path_context_tests.rs | 256 | test | Codex_config_state |
| config/src/permission_config.rs | 108 | src | Codex_config_permissions |
| config/src/permission_config_tests.rs | 168 | test | Codex_config_permissions |
| config/src/permissions_toml.rs | 740 | src | Codex_config_permissions |
| config/src/permissions_toml_tests.rs | 322 | test | Codex_config_permissions |
| config/src/plugin_edit.rs | 308 | src | Codex_toml_edit |
| config/src/profile_toml.rs | 84 | src | Codex_config_types |
| config/src/project_root_markers.rs | 51 | src | Codex_config_state |
| config/src/project_trust.rs | 109 | src | Codex_config_state |
| config/src/project_trust_tests.rs | 92 | test | Codex_config_state |
| config/src/requirements_exec_policy.rs | 211 | src | Codex_config_requirements |
| config/src/requirements_exec_policy_tests.rs | 209 | test | Codex_config_requirements |
| config/src/requirements_layers/gateway.rs | 222 | src | Codex_config_requirements |
| config/src/requirements_layers/hooks.rs | 246 | src | Codex_config_requirements |
| config/src/requirements_layers/layer.rs | 411 | src | Codex_config_requirements |
| config/src/requirements_layers/mod.rs | 16 | src | Codex_config_requirements |
| config/src/requirements_layers/models.rs | 61 | src | Codex_config_requirements |
| config/src/requirements_layers/network.rs | 324 | src | Codex_config_requirements |
| config/src/requirements_layers/permissions.rs | 85 | src | Codex_config_requirements |
| config/src/requirements_layers/policy_tests.rs | 1032 | test | Codex_config_requirements |
| config/src/requirements_layers/rules.rs | 27 | src | Codex_config_requirements |
| config/src/requirements_layers/stack.rs | 532 | src | Codex_config_requirements |
| config/src/requirements_layers/stack_tests.rs | 1575 | test | Codex_config_requirements |
| config/src/requirements_merge_tests.rs | 943 | test | Codex_config_requirements |
| config/src/schema.rs | 333 | src | Codex_config_schema |
| config/src/shell_environment_policy.rs | 174 | src | Codex_config_types |
| config/src/shell_environment_policy_tests.rs | 110 | test | Codex_config_types |
| config/src/skills_config.rs | 230 | src | Codex_config_extensions |
| config/src/skills_config_tests.rs | 281 | test | Codex_config_extensions |
| config/src/state.rs | 1200 | src | Codex_config_state |
| config/src/state_tests.rs | 499 | test | Codex_config_state |
| config/src/strict_config.rs | 408 | src | Codex_config_diagnostics |
| config/src/strict_config_tests.rs | 371 | test | Codex_config_diagnostics |
| config/src/test_support.rs | 94 | src | Codex_config_state |
| config/src/test_support_tests.rs | 26 | test | Codex_config_state |
| config/src/thread_config.rs | 328 | src | Codex_config_thread |
| config/src/thread_config/proto/codex.thread_config.v1.rs | 420 | src | Codex_config_thread |
| config/src/thread_config/remote.rs | 651 | src | Codex_config_thread |
| config/src/tui_config_tests.rs | 244 | test | Codex_config_tui |
| config/src/tui_effects.rs | 38 | src | Codex_config_tui |
| config/src/tui_keymap.rs | 971 | src | Codex_config_tui |
| config/src/tui_keymap_chord_tests.rs | 94 | test | Codex_config_tui |
| config/src/tui_mouse_scroll.rs | 27 | src | Codex_config_tui |
| config/src/tui_rendering.rs | 32 | src | Codex_config_tui |
| config/src/types.rs | 1419 | src | Codex_config_types |
| config/src/types_tests.rs | 223 | test | Codex_config_types |
| config/src/workspace_announcements.rs | 81 | src | Codex_config_tui |
| cloud-config/src/backend.rs | 208 | src | Codex_config_cloud |
| cloud-config/src/bundle_loader.rs | 345 | src | Codex_config_cloud |
| cloud-config/src/cache.rs | 293 | src | Codex_config_cloud |
| cloud-config/src/cache_tests.rs | 213 | test | Codex_config_cloud |
| cloud-config/src/chatgpt.rs | 110 | src | Codex_config_cloud |
| cloud-config/src/config_server.rs | 518 | src | Codex_config_cloud |
| cloud-config/src/config_server_tests.rs | 561 | test | Codex_config_cloud |
| cloud-config/src/config_source.rs | 44 | src | Codex_config_cloud |
| cloud-config/src/discovery.rs | 115 | src | Codex_config_cloud |
| cloud-config/src/discovery_tests.rs | 287 | test | Codex_config_cloud |
| cloud-config/src/lib.rs | 36 | src | Codex_config_cloud |
| cloud-config/src/metrics.rs | 96 | src | Codex_config_cloud |
| cloud-config/src/service.rs | 561 | src | Codex_config_cloud |
| cloud-config/src/service_tests.rs | 1877 | test | Codex_config_cloud |
| cloud-config/src/validation.rs | 43 | src | Codex_config_cloud |
| cloud-config/src/validation_tests.rs | 112 | test | Codex_config_cloud |
| config-schema/src/main.rs | 44 | src | Codex_config_schema |
| model-provider-info/src/capabilities.rs | 37 | src | Codex_config_model_provider |
| model-provider-info/src/gateway_oauth.rs | 327 | src | Codex_config_model_provider |
| model-provider-info/src/gateway_oauth_tests.rs | 196 | test | Codex_config_model_provider |
| model-provider-info/src/lib.rs | 981 | src | Codex_config_model_provider |
| model-provider-info/src/model_provider_info_tests.rs | 1129 | test | Codex_config_model_provider |
| model-provider-info/src/oauth_session.rs | 42 | src | Codex_config_model_provider |

## Remaining STUBs (registered in module headers)

- cloud transport/login/HMAC cache signing: cloud-config/src/{service,bundle_loader,config_server,discovery,cache,chatgpt,backend}.rs (provider+auth wiring)
- diagnostics span lookup exactness: config/src/diagnostics.rs span_for_config_path (textual approximation)
- merge normalize_host IDNA: network-proxy crate
- gateway_oauth full cross-field validate + endpoint URL validation: model-provider-info/src/gateway_oauth.rs, http-client
- requirements into_toml normalization of nested tables: config/src/config_requirements.rs (raw table retained)
- schema doc descriptions / untagged anyOf: config/src/schema.rs schemars output
- macOS MDM / Windows namespace / codex_home_symlink: platform-gated, inert on Linux
- remote thread config gRPC: config/src/thread_config/remote.rs
- toml_edit multiline-value + inline-table decor byte fidelity: toml_edit crate via plugin_edit.rs/marketplace_edit.rs
- MCP regex matcher syntax: regex_lite vs OCaml Str (config/src/mcp_requirements.rs)

