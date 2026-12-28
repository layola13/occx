(* Sandbox surface census and zeroing classification.
   Round-26 recheck against upstream codex 52baeae: every .rs
   file in linux-sandbox, sandboxing, execpolicy,
   execpolicy-rules, network-proxy, windows-sandbox-rs,
   windows-sandbox-service, mxc-sandbox and bwrap is listed
   once below with its upstream line count and exactly one
   primary class. Semantic_transcribed: pure/decision semantics
   have an executable transcription in occx/lib/sandbox.
   Platform_golden: semantics transcribed, verification needs
   the Windows/macOS/MXC platform (OCCX-057/058).
   Integrator_wiring: bin/main, build script or CLI entry the
   integrator owns. Live_host: decision semantics transcribed,
   remaining work is host execution (listeners, TUN, spawn).
   Test_golden: upstream test file, registered as a golden /
   differential surface, verdict not-run this round.
   Function census (non-test fn names, exact-name presence in
   sandbox .ml) is summarized per crate; an exact-name miss is
   not an untranscribed function -- most are renamed semantic
   transcriptions, trait/host methods, or effect plans. The
   residual exact-name pure functions found by this recheck are
   transcribed in Codex_proxy_config_dial_policy and
   Codex_windows_setup_diagnostics. Transcription only: nothing
   here runs a sandbox, proxy, or platform API. *)
type census_class =
  | Semantic_transcribed
  | Platform_golden
  | Integrator_wiring
  | Live_host
  | Test_golden
let census_class_name = function
  | Semantic_transcribed -> "semantic-transcribed"
  | Platform_golden -> "platform-golden"
  | Integrator_wiring -> "integrator-wiring"
  | Live_host -> "live-host"
  | Test_golden -> "test-golden-not-run"
type census_entry = {
  census_path : string;
  census_lines : int;
  census_class : census_class;
}
let entry census_path census_lines census_class =
  { census_path; census_lines; census_class }
let sandbox_file_census =
  [
    entry "linux-sandbox/build.rs" 3 Integrator_wiring;
    entry "linux-sandbox/src/bazel_bwrap.rs" 74 Semantic_transcribed;
    entry "linux-sandbox/src/bundled_bwrap.rs" 317 Live_host;
    entry "linux-sandbox/src/bundled_bwrap_tests.rs" 126 Test_golden;
    entry "linux-sandbox/src/bwrap.rs" 2329 Semantic_transcribed;
    entry "linux-sandbox/src/bwrap_tests.rs" 2143 Test_golden;
    entry "linux-sandbox/src/bwrap_wslg_tests.rs" 239 Test_golden;
    entry "linux-sandbox/src/credential_file.rs" 302 Semantic_transcribed;
    entry "linux-sandbox/src/credential_file_env.rs" 76 Semantic_transcribed;
    entry "linux-sandbox/src/credential_file_env_tests.rs" 39 Test_golden;
    entry "linux-sandbox/src/daemon_mounts.rs" 313 Semantic_transcribed;
    entry "linux-sandbox/src/daemon_mounts_tests.rs" 324 Test_golden;
    entry "linux-sandbox/src/exec_util.rs" 46 Semantic_transcribed;
    entry "linux-sandbox/src/exec_util_tests.rs" 35 Test_golden;
    entry "linux-sandbox/src/fd_mount.rs" 104 Semantic_transcribed;
    entry "linux-sandbox/src/fd_mount_tests.rs" 130 Test_golden;
    entry "linux-sandbox/src/helper_mounts.rs" 357 Semantic_transcribed;
    entry "linux-sandbox/src/helper_mounts_tests.rs" 37 Test_golden;
    entry "linux-sandbox/src/inner_exe.rs" 43 Semantic_transcribed;
    entry "linux-sandbox/src/launcher.rs" 251 Live_host;
    entry "linux-sandbox/src/launcher_tests.rs" 162 Test_golden;
    entry "linux-sandbox/src/lib.rs" 72 Semantic_transcribed;
    entry "linux-sandbox/src/linux_run_main.rs" 1831 Semantic_transcribed;
    entry "linux-sandbox/src/linux_run_main_tests.rs" 785 Test_golden;
    entry "linux-sandbox/src/main.rs" 6 Integrator_wiring;
    entry "linux-sandbox/src/managed_tcp.rs" 159 Live_host;
    entry "linux-sandbox/src/managed_tcp_dns.rs" 177 Semantic_transcribed;
    entry "linux-sandbox/src/managed_tcp_pending.rs" 140 Semantic_transcribed;
    entry "linux-sandbox/src/managed_tcp_relay_tests.rs" 38 Test_golden;
    entry "linux-sandbox/src/managed_tcp_stack.rs" 344 Live_host;
    entry "linux-sandbox/src/managed_tcp_tests.rs" 80 Test_golden;
    entry "linux-sandbox/src/mounts.rs" 148 Semantic_transcribed;
    entry "linux-sandbox/src/proxy_lifecycle.rs" 254 Live_host;
    entry "linux-sandbox/src/proxy_lifecycle_tests.rs" 124 Test_golden;
    entry "linux-sandbox/src/proxy_routing.rs" 592 Live_host;
    entry "linux-sandbox/src/proxy_routing_tests.rs" 207 Test_golden;
    entry "linux-sandbox/src/seccomp.rs" 292 Semantic_transcribed;
    entry "linux-sandbox/src/seccomp_tests.rs" 263 Test_golden;
    entry "linux-sandbox/src/tcp_namespace.rs" 133 Live_host;
    entry "linux-sandbox/src/tcp_net_setup.rs" 150 Live_host;
    entry "linux-sandbox/src/wslg.rs" 66 Semantic_transcribed;
    entry "linux-sandbox/src/wslg_tests.rs" 49 Test_golden;
    entry "linux-sandbox/tests/all.rs" 5 Test_golden;
    entry "linux-sandbox/tests/suite/bundled_bwrap.rs" 119 Test_golden;
    entry "linux-sandbox/tests/suite/bwrap_path.rs" 264 Test_golden;
    entry "linux-sandbox/tests/suite/credential_file_tests.rs" 78 Test_golden;
    entry "linux-sandbox/tests/suite/daemon_sockets_tests.rs" 380 Test_golden;
    entry "linux-sandbox/tests/suite/denied_files_tests.rs" 751 Test_golden;
    entry "linux-sandbox/tests/suite/managed_proxy.rs" 1153 Test_golden;
    entry "linux-sandbox/tests/suite/managed_proxy_bridge_lifecycle_tests.rs" 366 Test_golden;
    entry "linux-sandbox/tests/suite/managed_proxy_unix_sockets_tests.rs" 243 Test_golden;
    entry "linux-sandbox/tests/suite/managed_tcp.rs" 276 Test_golden;
    entry "linux-sandbox/tests/suite/mod.rs" 5 Test_golden;
    entry "linux-sandbox/tests/suite/nested_metadata_tests.rs" 204 Test_golden;
    entry "linux-sandbox/tests/suite/root_metadata_tests.rs" 396 Test_golden;
    entry "linux-sandbox/tests/suite/sandbox.rs" 2113 Test_golden;
    entry "linux-sandbox/tests/suite/wslg_tests.rs" 80 Test_golden;
    entry "sandboxing/src/bwrap.rs" 576 Semantic_transcribed;
    entry "sandboxing/src/bwrap_tests.rs" 440 Test_golden;
    entry "sandboxing/src/launch.rs" 557 Semantic_transcribed;
    entry "sandboxing/src/lib.rs" 111 Semantic_transcribed;
    entry "sandboxing/src/linux.rs" 356 Semantic_transcribed;
    entry "sandboxing/src/linux/route_reports.rs" 60 Semantic_transcribed;
    entry "sandboxing/src/linux_credential_files.rs" 279 Semantic_transcribed;
    entry "sandboxing/src/linux_pid_namespace.rs" 23 Semantic_transcribed;
    entry "sandboxing/src/linux_policy.rs" 282 Semantic_transcribed;
    entry "sandboxing/src/linux_tests.rs" 136 Test_golden;
    entry "sandboxing/src/manager.rs" 866 Semantic_transcribed;
    entry "sandboxing/src/manager_tests.rs" 1626 Test_golden;
    entry "sandboxing/src/policy_transforms.rs" 687 Semantic_transcribed;
    entry "sandboxing/src/policy_transforms_tests.rs" 1402 Test_golden;
    entry "sandboxing/src/sandbox_integrity/contents.rs" 99 Semantic_transcribed;
    entry "sandboxing/src/sandbox_integrity/contents_tests.rs" 143 Test_golden;
    entry "sandboxing/src/sandbox_integrity/finding.rs" 18 Semantic_transcribed;
    entry "sandboxing/src/sandbox_integrity/mod.rs" 9 Semantic_transcribed;
    entry "sandboxing/src/sandbox_integrity/policy.rs" 34 Semantic_transcribed;
    entry "sandboxing/src/sandbox_integrity/request.rs" 34 Semantic_transcribed;
    entry "sandboxing/src/seatbelt.rs" 1034 Semantic_transcribed;
    entry "sandboxing/src/seatbelt_credential_files.rs" 133 Semantic_transcribed;
    entry "sandboxing/src/seatbelt_credential_files_tests.rs" 409 Test_golden;
    entry "sandboxing/src/seatbelt_daemon.rs" 24 Semantic_transcribed;
    entry "sandboxing/src/seatbelt_daemon_socket_tests.rs" 84 Test_golden;
    entry "sandboxing/src/seatbelt_fcntl_tests.rs" 254 Test_golden;
    entry "sandboxing/src/seatbelt_network_tests.rs" 86 Test_golden;
    entry "sandboxing/src/seatbelt_scratch.rs" 32 Semantic_transcribed;
    entry "sandboxing/src/seatbelt_tests.rs" 3425 Test_golden;
    entry "sandboxing/src/seatbelt_tls_tests.rs" 235 Test_golden;
    entry "sandboxing/src/spawn.rs" 156 Live_host;
    entry "sandboxing/src/terminal_queries.rs" 104 Semantic_transcribed;
    entry "sandboxing/src/terminal_queries_tests.rs" 104 Test_golden;
    entry "sandboxing/src/violation.rs" 151 Semantic_transcribed;
    entry "sandboxing/src/violation_tests.rs" 160 Test_golden;
    entry "sandboxing/src/windows.rs" 458 Semantic_transcribed;
    entry "sandboxing/src/windows_mxc.rs" 94 Semantic_transcribed;
    entry "sandboxing/src/windows_tests.rs" 58 Test_golden;
    entry "execpolicy/src/amend.rs" 342 Semantic_transcribed;
    entry "execpolicy/src/error.rs" 47 Semantic_transcribed;
    entry "execpolicy/src/execpolicycheck.rs" 95 Semantic_transcribed;
    entry "execpolicy/src/lib.rs" 31 Semantic_transcribed;
    entry "execpolicy/src/main.rs" 18 Integrator_wiring;
    entry "execpolicy/src/parser.rs" 461 Semantic_transcribed;
    entry "execpolicy/src/sandbox_migration.rs" 123 Semantic_transcribed;
    entry "execpolicy/src/sandbox_migration_tests.rs" 58 Test_golden;
    entry "execpolicy/tests/basic.rs" 1086 Test_golden;
    entry "execpolicy-rules/src/decision.rs" 30 Semantic_transcribed;
    entry "execpolicy-rules/src/error.rs" 84 Semantic_transcribed;
    entry "execpolicy-rules/src/executable_name.rs" 32 Semantic_transcribed;
    entry "execpolicy-rules/src/lib.rs" 29 Semantic_transcribed;
    entry "execpolicy-rules/src/policy.rs" 595 Semantic_transcribed;
    entry "execpolicy-rules/src/rule.rs" 320 Semantic_transcribed;
    entry "network-proxy/src/attribution.rs" 145 Semantic_transcribed;
    entry "network-proxy/src/attribution_tests.rs" 61 Test_golden;
    entry "network-proxy/src/authorization_path.rs" 64 Semantic_transcribed;
    entry "network-proxy/src/authorization_path_tests.rs" 50 Test_golden;
    entry "network-proxy/src/aws_sigv4.rs" 656 Semantic_transcribed;
    entry "network-proxy/src/aws_sigv4_tests.rs" 370 Test_golden;
    entry "network-proxy/src/body_budget.rs" 195 Semantic_transcribed;
    entry "network-proxy/src/body_budget_tests.rs" 94 Test_golden;
    entry "network-proxy/src/brokered_tunnel.rs" 217 Live_host;
    entry "network-proxy/src/brokered_tunnel_tests.rs" 548 Test_golden;
    entry "network-proxy/src/certs.rs" 1357 Semantic_transcribed;
    entry "network-proxy/src/config.rs" 1178 Semantic_transcribed;
    entry "network-proxy/src/config/standalone.rs" 245 Semantic_transcribed;
    entry "network-proxy/src/connect_policy.rs" 520 Semantic_transcribed;
    entry "network-proxy/src/connection_lifecycle/lifecycle_tests.rs" 269 Test_golden;
    entry "network-proxy/src/connection_lifecycle/listeners.rs" 47 Live_host;
    entry "network-proxy/src/connection_lifecycle/mod.rs" 12 Live_host;
    entry "network-proxy/src/connection_lifecycle/scope.rs" 35 Live_host;
    entry "network-proxy/src/connection_lifecycle/service.rs" 43 Live_host;
    entry "network-proxy/src/credential_broker.rs" 1973 Semantic_transcribed;
    entry "network-proxy/src/credential_broker/configured.rs" 611 Semantic_transcribed;
    entry "network-proxy/src/credential_broker/configured_tests.rs" 3205 Test_golden;
    entry "network-proxy/src/credential_broker/context_text.rs" 330 Semantic_transcribed;
    entry "network-proxy/src/credential_broker/context_text/process_output.rs" 178 Semantic_transcribed;
    entry "network-proxy/src/credential_broker/context_text_tests.rs" 314 Test_golden;
    entry "network-proxy/src/credential_broker/destination.rs" 195 Semantic_transcribed;
    entry "network-proxy/src/credential_broker/environment.rs" 473 Semantic_transcribed;
    entry "network-proxy/src/credential_broker/file.rs" 136 Semantic_transcribed;
    entry "network-proxy/src/credential_broker/file_routes.rs" 192 Semantic_transcribed;
    entry "network-proxy/src/credential_broker/file_tests.rs" 304 Test_golden;
    entry "network-proxy/src/credential_broker/matching.rs" 548 Semantic_transcribed;
    entry "network-proxy/src/credential_broker/providers.rs" 215 Semantic_transcribed;
    entry "network-proxy/src/credential_broker/providers/github.rs" 171 Semantic_transcribed;
    entry "network-proxy/src/credential_broker/providers/openai.rs" 95 Semantic_transcribed;
    entry "network-proxy/src/credential_broker/registry.rs" 473 Semantic_transcribed;
    entry "network-proxy/src/credential_broker/replacement.rs" 155 Semantic_transcribed;
    entry "network-proxy/src/credential_broker_tests.rs" 1763 Test_golden;
    entry "network-proxy/src/credential_file_forwarding_tests.rs" 332 Test_golden;
    entry "network-proxy/src/domain_matcher.rs" 311 Semantic_transcribed;
    entry "network-proxy/src/domain_matcher_tests.rs" 263 Test_golden;
    entry "network-proxy/src/environment_policy.rs" 97 Semantic_transcribed;
    entry "network-proxy/src/host_policy_tests.rs" 209 Test_golden;
    entry "network-proxy/src/http_proxy.rs" 2318 Live_host;
    entry "network-proxy/src/http_proxy/host_header_tests.rs" 170 Test_golden;
    entry "network-proxy/src/jwt_grant.rs" 241 Semantic_transcribed;
    entry "network-proxy/src/jwt_grant_tests.rs" 285 Test_golden;
    entry "network-proxy/src/jwt_presentation.rs" 235 Semantic_transcribed;
    entry "network-proxy/src/jwt_presentation_tests.rs" 194 Test_golden;
    entry "network-proxy/src/lib.rs" 159 Semantic_transcribed;
    entry "network-proxy/src/main.rs" 461 Integrator_wiring;
    entry "network-proxy/src/main_tests.rs" 354 Test_golden;
    entry "network-proxy/src/mitm.rs" 936 Semantic_transcribed;
    entry "network-proxy/src/mitm_forwarding_jwt_tests.rs" 532 Test_golden;
    entry "network-proxy/src/mitm_forwarding_tests.rs" 751 Test_golden;
    entry "network-proxy/src/mitm_hook.rs" 1581 Semantic_transcribed;
    entry "network-proxy/src/mitm_tests.rs" 620 Test_golden;
    entry "network-proxy/src/native_certs.rs" 260 Live_host;
    entry "network-proxy/src/network_policy.rs" 1190 Semantic_transcribed;
    entry "network-proxy/src/policy.rs" 418 Semantic_transcribed;
    entry "network-proxy/src/process_log_metadata.rs" 17 Semantic_transcribed;
    entry "network-proxy/src/proxy.rs" 3620 Live_host;
    entry "network-proxy/src/proxy/execution_scope.rs" 93 Semantic_transcribed;
    entry "network-proxy/src/proxy/managed_routing_tests.rs" 188 Test_golden;
    entry "network-proxy/src/reasons.rs" 9 Semantic_transcribed;
    entry "network-proxy/src/remote_config.rs" 289 Semantic_transcribed;
    entry "network-proxy/src/remote_config_tests.rs" 441 Test_golden;
    entry "network-proxy/src/request_cancellation.rs" 32 Semantic_transcribed;
    entry "network-proxy/src/request_disconnect.rs" 45 Semantic_transcribed;
    entry "network-proxy/src/request_disconnect_tests.rs" 41 Test_golden;
    entry "network-proxy/src/responses.rs" 121 Semantic_transcribed;
    entry "network-proxy/src/runtime.rs" 3035 Live_host;
    entry "network-proxy/src/secret_substitution.rs" 264 Semantic_transcribed;
    entry "network-proxy/src/secret_substitution_tests.rs" 261 Test_golden;
    entry "network-proxy/src/socket_path.rs" 36 Semantic_transcribed;
    entry "network-proxy/src/socks5.rs" 1238 Live_host;
    entry "network-proxy/src/state.rs" 452 Semantic_transcribed;
    entry "network-proxy/src/system_dns.rs" 62 Live_host;
    entry "network-proxy/src/system_dns_tests.rs" 107 Test_golden;
    entry "network-proxy/src/tcp_upstream.rs" 133 Live_host;
    entry "network-proxy/src/tcp_upstream_tests.rs" 126 Test_golden;
    entry "network-proxy/src/transaction.rs" 181 Semantic_transcribed;
    entry "network-proxy/src/upstream.rs" 383 Live_host;
    entry "network-proxy/src/upstream_tests.rs" 317 Test_golden;
    entry "network-proxy/src/windows_proxy_ingress.rs" 368 Semantic_transcribed;
    entry "network-proxy/src/windows_proxy_ingress_tests.rs" 43 Test_golden;
    entry "network-proxy/src/windows_tcp_attribution.rs" 309 Semantic_transcribed;
    entry "network-proxy/src/windows_tcp_attribution_tests.rs" 112 Test_golden;
    entry "network-proxy/tests/windows_stable_ingress.rs" 595 Test_golden;
    entry "windows-sandbox-rs/build.rs" 39 Integrator_wiring;
    entry "windows-sandbox-rs/src/acl.rs" 1257 Platform_golden;
    entry "windows-sandbox-rs/src/acl_tests.rs" 241 Test_golden;
    entry "windows-sandbox-rs/src/allow.rs" 383 Platform_golden;
    entry "windows-sandbox-rs/src/app_package.rs" 246 Platform_golden;
    entry "windows-sandbox-rs/src/app_package_tests.rs" 176 Test_golden;
    entry "windows-sandbox-rs/src/bin/command_runner/main.rs" 14 Integrator_wiring;
    entry "windows-sandbox-rs/src/bin/command_runner/win.rs" 731 Integrator_wiring;
    entry "windows-sandbox-rs/src/bin/command_runner/win/cwd_junction.rs" 140 Integrator_wiring;
    entry "windows-sandbox-rs/src/bin/command_runner/win/input_loop_tests.rs" 86 Test_golden;
    entry "windows-sandbox-rs/src/bin/managed_deny_probe/main.rs" 13 Integrator_wiring;
    entry "windows-sandbox-rs/src/bin/managed_deny_probe/win.rs" 101 Integrator_wiring;
    entry "windows-sandbox-rs/src/bin/setup_main/main.rs" 9 Integrator_wiring;
    entry "windows-sandbox-rs/src/cap.rs" 203 Platform_golden;
    entry "windows-sandbox-rs/src/cmd_script.rs" 23 Platform_golden;
    entry "windows-sandbox-rs/src/cmd_script_tests.rs" 19 Test_golden;
    entry "windows-sandbox-rs/src/conpty/mod.rs" 178 Platform_golden;
    entry "windows-sandbox-rs/src/deny_read_acl.rs" 152 Platform_golden;
    entry "windows-sandbox-rs/src/deny_read_resolver.rs" 714 Platform_golden;
    entry "windows-sandbox-rs/src/deny_read_resolver_access_tests.rs" 229 Test_golden;
    entry "windows-sandbox-rs/src/deny_read_state.rs" 178 Platform_golden;
    entry "windows-sandbox-rs/src/deny_read_state_tests.rs" 351 Test_golden;
    entry "windows-sandbox-rs/src/desktop.rs" 523 Platform_golden;
    entry "windows-sandbox-rs/src/desktop/ssh.rs" 151 Platform_golden;
    entry "windows-sandbox-rs/src/desktop/ssh_tests.rs" 48 Test_golden;
    entry "windows-sandbox-rs/src/desktop_tests.rs" 295 Test_golden;
    entry "windows-sandbox-rs/src/dpapi.rs" 85 Platform_golden;
    entry "windows-sandbox-rs/src/elevated/ipc_framed.rs" 262 Platform_golden;
    entry "windows-sandbox-rs/src/elevated/mod.rs" 4 Platform_golden;
    entry "windows-sandbox-rs/src/elevated/runner_client.rs" 659 Platform_golden;
    entry "windows-sandbox-rs/src/elevated/runner_metrics.rs" 35 Platform_golden;
    entry "windows-sandbox-rs/src/elevated/runner_metrics_tests.rs" 27 Test_golden;
    entry "windows-sandbox-rs/src/elevated/runner_pipe.rs" 133 Platform_golden;
    entry "windows-sandbox-rs/src/elevated_impl.rs" 332 Platform_golden;
    entry "windows-sandbox-rs/src/env.rs" 177 Platform_golden;
    entry "windows-sandbox-rs/src/environment_transport.rs" 197 Platform_golden;
    entry "windows-sandbox-rs/src/environment_transport_tests.rs" 146 Test_golden;
    entry "windows-sandbox-rs/src/file_write.rs" 149 Platform_golden;
    entry "windows-sandbox-rs/src/file_write_tests.rs" 70 Test_golden;
    entry "windows-sandbox-rs/src/framed_io.rs" 91 Platform_golden;
    entry "windows-sandbox-rs/src/helper_materialization.rs" 432 Platform_golden;
    entry "windows-sandbox-rs/src/helper_materialization/copy.rs" 120 Platform_golden;
    entry "windows-sandbox-rs/src/helper_materialization/copy_tests.rs" 58 Test_golden;
    entry "windows-sandbox-rs/src/hide_users.rs" 198 Platform_golden;
    entry "windows-sandbox-rs/src/identity.rs" 617 Platform_golden;
    entry "windows-sandbox-rs/src/identity_integration_tests.rs" 274 Test_golden;
    entry "windows-sandbox-rs/src/installation_record.rs" 101 Platform_golden;
    entry "windows-sandbox-rs/src/launch_environment.rs" 38 Platform_golden;
    entry "windows-sandbox-rs/src/launch_environment_tests.rs" 16 Test_golden;
    entry "windows-sandbox-rs/src/lib.rs" 1087 Platform_golden;
    entry "windows-sandbox-rs/src/logging.rs" 284 Platform_golden;
    entry "windows-sandbox-rs/src/no_reparse_dir.rs" 284 Platform_golden;
    entry "windows-sandbox-rs/src/no_reparse_dir_tests.rs" 194 Test_golden;
    entry "windows-sandbox-rs/src/package_identity.rs" 48 Platform_golden;
    entry "windows-sandbox-rs/src/path_normalization.rs" 31 Platform_golden;
    entry "windows-sandbox-rs/src/proc_thread_attr.rs" 143 Platform_golden;
    entry "windows-sandbox-rs/src/process.rs" 368 Platform_golden;
    entry "windows-sandbox-rs/src/provisioning_client.rs" 489 Platform_golden;
    entry "windows-sandbox-rs/src/provisioning_client/group_change.rs" 25 Platform_golden;
    entry "windows-sandbox-rs/src/provisioning_client/refresh_retry.rs" 105 Platform_golden;
    entry "windows-sandbox-rs/src/provisioning_client/refresh_retry_tests.rs" 121 Test_golden;
    entry "windows-sandbox-rs/src/provisioning_client_tests.rs" 105 Test_golden;
    entry "windows-sandbox-rs/src/provisioning_protocol.rs" 89 Platform_golden;
    entry "windows-sandbox-rs/src/resolved_permissions.rs" 689 Platform_golden;
    entry "windows-sandbox-rs/src/runtime_ownership.rs" 258 Platform_golden;
    entry "windows-sandbox-rs/src/runtime_ownership_tests.rs" 280 Test_golden;
    entry "windows-sandbox-rs/src/sandbox_utils.rs" 119 Platform_golden;
    entry "windows-sandbox-rs/src/service_diagnostics.rs" 129 Platform_golden;
    entry "windows-sandbox-rs/src/service_identity.rs" 67 Platform_golden;
    entry "windows-sandbox-rs/src/service_identity_tests.rs" 26 Test_golden;
    entry "windows-sandbox-rs/src/setup.rs" 2744 Platform_golden;
    entry "windows-sandbox-rs/src/setup_acl_error.rs" 43 Platform_golden;
    entry "windows-sandbox-rs/src/setup_acl_error_tests.rs" 74 Test_golden;
    entry "windows-sandbox-rs/src/setup_error.rs" 295 Platform_golden;
    entry "windows-sandbox-rs/src/setup_launch.rs" 75 Platform_golden;
    entry "windows-sandbox-rs/src/setup_launch_tests.rs" 136 Test_golden;
    entry "windows-sandbox-rs/src/setup_mutex.rs" 83 Platform_golden;
    entry "windows-sandbox-rs/src/setup_provisioning.rs" 1632 Platform_golden;
    entry "windows-sandbox-rs/src/setup_provisioning/acl_tests.rs" 236 Test_golden;
    entry "windows-sandbox-rs/src/setup_provisioning/firewall.rs" 641 Platform_golden;
    entry "windows-sandbox-rs/src/setup_provisioning/firewall_apartment_tests.rs" 40 Test_golden;
    entry "windows-sandbox-rs/src/setup_provisioning/read_acl_mutex.rs" 61 Platform_golden;
    entry "windows-sandbox-rs/src/setup_provisioning/registered_tests.rs" 91 Test_golden;
    entry "windows-sandbox-rs/src/setup_provisioning/sandbox_users.rs" 526 Platform_golden;
    entry "windows-sandbox-rs/src/setup_provisioning/sandbox_users_tests.rs" 104 Test_golden;
    entry "windows-sandbox-rs/src/setup_provisioning/service.rs" 51 Platform_golden;
    entry "windows-sandbox-rs/src/setup_provisioning/setup_runtime_bin.rs" 229 Platform_golden;
    entry "windows-sandbox-rs/src/setup_provisioning/setup_runtime_bin_tests.rs" 255 Test_golden;
    entry "windows-sandbox-rs/src/setup_provisioning/setup_runtime_long_paths_tests.rs" 80 Test_golden;
    entry "windows-sandbox-rs/src/setup_refresh_tests.rs" 64 Test_golden;
    entry "windows-sandbox-rs/src/spawn_prep.rs" 719 Platform_golden;
    entry "windows-sandbox-rs/src/ssh_config_dependencies.rs" 249 Platform_golden;
    entry "windows-sandbox-rs/src/stdio_bridge.rs" 126 Platform_golden;
    entry "windows-sandbox-rs/src/stdio_bridge_tests.rs" 63 Test_golden;
    entry "windows-sandbox-rs/src/token.rs" 533 Platform_golden;
    entry "windows-sandbox-rs/src/token_groups_tests.rs" 118 Test_golden;
    entry "windows-sandbox-rs/src/token_tests.rs" 231 Test_golden;
    entry "windows-sandbox-rs/src/token_user.rs" 74 Platform_golden;
    entry "windows-sandbox-rs/src/token_user_tests.rs" 78 Test_golden;
    entry "windows-sandbox-rs/src/unified_exec/backends/elevated.rs" 282 Platform_golden;
    entry "windows-sandbox-rs/src/unified_exec/backends/elevated_tests.rs" 260 Test_golden;
    entry "windows-sandbox-rs/src/unified_exec/backends/legacy.rs" 505 Platform_golden;
    entry "windows-sandbox-rs/src/unified_exec/backends/mod.rs" 3 Platform_golden;
    entry "windows-sandbox-rs/src/unified_exec/backends/windows_common.rs" 178 Platform_golden;
    entry "windows-sandbox-rs/src/unified_exec/backends/windows_common_tests.rs" 34 Test_golden;
    entry "windows-sandbox-rs/src/unified_exec/mod.rs" 189 Platform_golden;
    entry "windows-sandbox-rs/src/unified_exec/tests.rs" 1196 Test_golden;
    entry "windows-sandbox-rs/src/uninstall_windows.rs" 203 Platform_golden;
    entry "windows-sandbox-rs/src/uninstall_windows/firewall.rs" 35 Platform_golden;
    entry "windows-sandbox-rs/src/uninstall_windows/principals.rs" 185 Platform_golden;
    entry "windows-sandbox-rs/src/uninstall_windows/principals_tests.rs" 245 Test_golden;
    entry "windows-sandbox-rs/src/uninstall_windows/processes.rs" 231 Platform_golden;
    entry "windows-sandbox-rs/src/uninstall_windows/retained_logons.rs" 81 Platform_golden;
    entry "windows-sandbox-rs/src/uninstall_windows/retained_logons_tests.rs" 109 Test_golden;
    entry "windows-sandbox-rs/src/wfp.rs" 449 Platform_golden;
    entry "windows-sandbox-rs/src/wfp/filter_specs.rs" 157 Platform_golden;
    entry "windows-sandbox-rs/src/wfp/loopback.rs" 66 Platform_golden;
    entry "windows-sandbox-rs/src/wfp_setup.rs" 167 Platform_golden;
    entry "windows-sandbox-rs/src/winutil.rs" 363 Platform_golden;
    entry "windows-sandbox-rs/src/workspace_acl.rs" 30 Platform_golden;
    entry "windows-sandbox-rs/src/wrapper.rs" 489 Platform_golden;
    entry "windows-sandbox-rs/src/wrapper_tests.rs" 195 Test_golden;
    entry "windows-sandbox-rs/tests/helper_manifest.rs" 116 Test_golden;
    entry "windows-sandbox-rs/tests/support/src/lib.rs" 76 Test_golden;
    entry "windows-sandbox-rs/tests/support/src/staging.rs" 52 Test_golden;
    entry "windows-sandbox-service/src/installation_record.rs" 120 Platform_golden;
    entry "windows-sandbox-service/src/installation_record_tests.rs" 25 Test_golden;
    entry "windows-sandbox-service/src/ipc.rs" 405 Platform_golden;
    entry "windows-sandbox-service/src/ipc/authentication.rs" 224 Platform_golden;
    entry "windows-sandbox-service/src/ipc/home.rs" 170 Platform_golden;
    entry "windows-sandbox-service/src/ipc/listener.rs" 121 Platform_golden;
    entry "windows-sandbox-service/src/ipc/request.rs" 97 Platform_golden;
    entry "windows-sandbox-service/src/ipc_tests.rs" 901 Test_golden;
    entry "windows-sandbox-service/src/lib.rs" 45 Platform_golden;
    entry "windows-sandbox-service/src/machine_policy.rs" 157 Platform_golden;
    entry "windows-sandbox-service/src/machine_policy_tests.rs" 334 Test_golden;
    entry "windows-sandbox-service/src/main.rs" 22 Integrator_wiring;
    entry "windows-sandbox-service/src/main_tests.rs" 44 Test_golden;
    entry "windows-sandbox-service/src/package_identity.rs" 121 Platform_golden;
    entry "windows-sandbox-service/src/package_identity/registered.rs" 83 Platform_golden;
    entry "windows-sandbox-service/src/package_lifecycle.rs" 375 Platform_golden;
    entry "windows-sandbox-service/src/package_lifecycle/cleanup.rs" 193 Platform_golden;
    entry "windows-sandbox-service/src/package_lifecycle/registered.rs" 153 Platform_golden;
    entry "windows-sandbox-service/src/provisioning.rs" 146 Platform_golden;
    entry "windows-sandbox-service/src/provisioning/legacy_bin.rs" 87 Platform_golden;
    entry "windows-sandbox-service/src/provisioning/registered.rs" 222 Platform_golden;
    entry "windows-sandbox-service/src/provisioning/registered_tests.rs" 266 Test_golden;
    entry "windows-sandbox-service/src/registered_runtime.rs" 397 Platform_golden;
    entry "windows-sandbox-service/src/registered_runtime/known_folder.rs" 32 Platform_golden;
    entry "windows-sandbox-service/src/registered_runtime/metadata.rs" 326 Platform_golden;
    entry "windows-sandbox-service/src/registered_runtime/metadata_tests.rs" 97 Test_golden;
    entry "windows-sandbox-service/src/registered_runtime/registration_result.rs" 114 Platform_golden;
    entry "windows-sandbox-service/src/registered_runtime/registration_result/appx_events.rs" 57 Platform_golden;
    entry "windows-sandbox-service/src/registered_runtime/registration_result_tests.rs" 139 Test_golden;
    entry "windows-sandbox-service/src/registered_runtime/removal.rs" 283 Platform_golden;
    entry "windows-sandbox-service/src/registered_runtime/removal_tests.rs" 153 Test_golden;
    entry "windows-sandbox-service/src/service.rs" 406 Platform_golden;
    entry "windows-sandbox-service/src/service/runtime_lifecycle.rs" 180 Platform_golden;
    entry "windows-sandbox-service/src/service/runtime_lifecycle_tests.rs" 103 Test_golden;
    entry "windows-sandbox-service/src/uninstall_policy.rs" 28 Platform_golden;
    entry "windows-sandbox-service/src/uninstall_policy_tests.rs" 74 Test_golden;
    entry "mxc-sandbox/src/availability.rs" 11 Platform_golden;
    entry "mxc-sandbox/src/lib.rs" 216 Platform_golden;
    entry "mxc-sandbox/src/native.rs" 33 Platform_golden;
    entry "mxc-sandbox/src/policy.rs" 699 Platform_golden;
    entry "mxc-sandbox/src/policy_tests.rs" 1158 Test_golden;
    entry "mxc-sandbox/src/transport.rs" 44 Platform_golden;
    entry "mxc-sandbox/src/transport_tests.rs" 56 Test_golden;
    entry "mxc-sandbox/src/windows.rs" 261 Platform_golden;
    entry "bwrap/build.rs" 106 Integrator_wiring;
    entry "bwrap/src/main.rs" 45 Integrator_wiring;
  ]
type crate_census = {
  crate_name : string;
  crate_files : int;
  crate_lines : int;
  crate_non_test_fns : int;
  crate_exact_name_misses : int;
}
let crate_census_table =
  [
    { crate_name = "linux-sandbox"; crate_files = 57; crate_lines = 19793;
      crate_non_test_fns = 230; crate_exact_name_misses = 22 };
    { crate_name = "sandboxing"; crate_files = 38; crate_lines = 14739;
      crate_non_test_fns = 157; crate_exact_name_misses = 23 };
    { crate_name = "execpolicy"; crate_files = 9; crate_lines = 2261;
      crate_non_test_fns = 37; crate_exact_name_misses = 8 };
    { crate_name = "execpolicy-rules"; crate_files = 6; crate_lines = 1090;
      crate_non_test_fns = 53; crate_exact_name_misses = 4 };
    { crate_name = "network-proxy"; crate_files = 88; crate_lines = 42272;
      crate_non_test_fns = 588; crate_exact_name_misses = 250 };
    { crate_name = "windows-sandbox-rs"; crate_files = 125; crate_lines = 31209;
      crate_non_test_fns = 522; crate_exact_name_misses = 271 };
    { crate_name = "windows-sandbox-service"; crate_files = 36; crate_lines = 6700;
      crate_non_test_fns = 94; crate_exact_name_misses = 9 };
    { crate_name = "mxc-sandbox"; crate_files = 8; crate_lines = 2478;
      crate_non_test_fns = 30; crate_exact_name_misses = 5 };
    { crate_name = "bwrap"; crate_files = 2; crate_lines = 151;
      crate_non_test_fns = 3; crate_exact_name_misses = 2 };
  ]
let census_file_count = List.length sandbox_file_census
let census_line_count =
  List.fold_left (fun acc e -> acc + e.census_lines) 0 sandbox_file_census
let census_count_of_class cls =
  List.length
    (List.filter (fun e -> e.census_class = cls) sandbox_file_census)
let census_paths_unique =
  let paths = List.map (fun e -> e.census_path) sandbox_file_census in
  List.length paths = List.length (List.sort_uniq String.compare paths)
let census_every_file_classified =
  census_paths_unique
  && List.for_all (fun e -> e.census_lines > 0) sandbox_file_census
  && census_count_of_class Semantic_transcribed
     + census_count_of_class Platform_golden
     + census_count_of_class Integrator_wiring
     + census_count_of_class Live_host
     + census_count_of_class Test_golden
     = census_file_count
let census_crate_totals_match =
  List.fold_left (fun acc c -> acc + c.crate_files) 0 crate_census_table
  = census_file_count
  && List.fold_left (fun acc c -> acc + c.crate_lines) 0 crate_census_table
     = census_line_count
let census_lookup path =
  List.find_opt (fun e -> e.census_path = path) sandbox_file_census
(* Residual exact-name pure functions transcribed this round;
   everything else in the exact-name miss set is a renamed
   transcription, a trait/host method, or an effect plan whose
   remaining class is the file class above. *)
let residual_functions_transcribed =
  [ "set_credential_broker_enabled";
    "configure_credential_broker_environment";
    "has_ambiguous_windows_credential_environment";
    "allowed_domains"; "denied_domains"; "domain_entries";
    "allow_unix_sockets"; "set_allowed_domains";
    "set_denied_domains"; "apply_saved_domain_rules";
    "upsert_domain_permission"; "set_allow_unix_sockets";
    "set_domain_entries"; "set_unix_socket_entries";
    "trusted_credential_broker_host"; "allows_method";
    "clamp_non_loopback"; "clamp_bind_addrs";
    "validate_unix_socket_allowlist_paths"; "resolve_runtime";
    "managed_proxy_ports"; "resolve_addr";
    "host_and_port_from_network_addr"; "format_host_and_port";
    "parse_host_port"; "parse_host_port_fallback";
    "socket_path_is_absolute"; "windows_path_is_absolute";
    "is_non_public_target"; "target_matches_non_public_addr";
    "blocked_header_value"; "blocked_message";
    "blocked_text_response"; "text_response"; "json_response";
    "should_warn_about_system_bwrap";
    "system_bwrap_warning_for_path"; "proc_version_indicates_wsl1";
    "is_user_namespace_failure"; "strip_banned_allow_rules";
    "should_remove_rule"; "write_migration_marker";
    "clean_rules_file"; "redact_home_paths";
    "redact_username_segments"; "sanitize_metric_tag_value";
    "setup_error_path"; "clear_setup_error_report";
    "write_setup_error_report"; "read_setup_error_report";
    "log_file_path_for_utc_date"; "current_log_file_path";
    "exe_label"; "preview"; "release_setup_log"; "append_line";
    "log_start"; "log_success"; "log_failure"; "debug_log";
    "log_note"; "log_runtime_note"; "prepend_path";
    "reorder_pathext_for_stubs"; "ensure_denybin" ]
(* ---- differential scan registry extension 400-414 ---- *)
type differential_surface = {
  surface_id : int;
  surface_name : string;
  surface_upstream : string;
  surface_module : string;
  surface_verdict : string;
}
let differential_surfaces_census =
  let entry surface_id surface_name surface_upstream =
    { surface_id; surface_name; surface_upstream;
      surface_module = "codex_sandbox_surface_census";
      surface_verdict = "not-run" }
  in
  [ entry 400 "linux sandbox file census classification zeroing"
      "linux-sandbox/src/linux_run_main.rs";
    entry 401 "sandboxing file census classification zeroing"
      "sandboxing/src/manager.rs";
    entry 402 "execpolicy file census classification zeroing"
      "execpolicy/src/parser.rs";
    entry 403 "execpolicy rules census classification zeroing"
      "execpolicy-rules/src/policy.rs";
    entry 404 "network proxy file census classification zeroing"
      "network-proxy/src/proxy.rs";
    entry 405 "windows sandbox rs census platform golden class"
      "windows-sandbox-rs/src/setup.rs";
    entry 406 "windows sandbox service census platform class"
      "windows-sandbox-service/src/service.rs";
    entry 407 "mxc sandbox census platform golden class"
      "mxc-sandbox/src/policy.rs";
    entry 408 "bwrap crate census integrator wiring class"
      "bwrap/src/main.rs";
    entry 409 "function census exact name miss residual list"
      "occx/lib/sandbox/COVERAGE.md";
    entry 410 "semantic transcribed class count reconciliation"
      "occx/lib/sandbox/COVERAGE.md";
    entry 411 "platform golden integrator live class counts"
      "occx/lib/sandbox/COVERAGE.md";
    entry 412 "test golden not run class count reconciliation"
      "occx/lib/sandbox/COVERAGE.md";
    entry 413 "census paths unique line totals match crates"
      "occx/lib/sandbox/COVERAGE.md";
    { surface_id = 414;
      surface_name = "filename naming scan resident semantic names";
      surface_upstream = "occx/lib/sandbox/COVERAGE.md";
      surface_module = "codex_sandbox_surface_census";
      surface_verdict = "not-run" } ]
let differential_census_count =
  List.length differential_surfaces_census
let sandbox_surface_census_hold =
  census_file_count = 369 && census_line_count = 120693
  && census_every_file_classified && census_crate_totals_match
  && census_count_of_class Semantic_transcribed = 95
  && census_count_of_class Platform_golden = 108
  && census_count_of_class Integrator_wiring = 14
  && census_count_of_class Live_host = 22
  && census_count_of_class Test_golden = 130
  && differential_census_count = 15
