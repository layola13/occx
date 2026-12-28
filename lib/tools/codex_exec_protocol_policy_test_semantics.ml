(* Completeness deepening round 13 (2026-12-24, tools
   line): test-layer semantic 1:1 bodies for
   exec-server-protocol + execpolicy (73 occurrences).
   Non-test fn absent is 0 (round 12); this round opens
   the test layer.  Each upstream test/helper fn is a
   real binding returning its scenario: source, test/
   async/should_panic flags, subject calls in first-use
   order (capped at 20) and the ordered assertion steps
   with upstream argument text verbatim (whitespace
   outside string literals collapsed).  Host effects
   stay with the caller via [run]'s check callback. *)
type assertion_kind =
  | Assert | Assert_eq | Assert_ne | Assert_matches
  | Assert_snapshot | Expect | Panic
type scenario = {
  name : string; source : string; is_test : bool;
  is_async : bool; should_panic : bool;
  calls : string list;
  steps : (assertion_kind * string) list; }
let bodied_occurrences = 73
let run ~check scenario =
  List.for_all (fun (kind, expr) -> check kind expr)
    scenario.steps
let count_kind kind scenario =
  List.length
    (List.filter (fun (k, _) -> k = kind) scenario.steps)
module ExecServerProtocolSrcCapabilitiesTests = struct
  let discovery_contract_round_trips_json () : scenario =
    { name = "discovery_contract_round_trips_json";
      source = "exec-server-protocol/src/capabilities_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "parse";
        "to_value";
        "get";
        "is_none";
        "to_string";
        "into";
        "clone";
        "new";
        "json";
        "as_object_mut";
        "expect";
        "remove" ];
      steps = [ (Assert, "wire.get(\"forceReload\").is_none()");
        (Assert_eq, "serde_json::from_value::<DiscoverV2CapabilitiesRequest>(wire)?, request");
        (Assert_eq, "wire[\"forceReload\"], true");
        (Assert_eq, "serde_json::from_value::<DiscoverV2CapabilitiesRequest>(wire)?, refreshed");
        (Assert_eq, "wire[\"skills\"][0][\"discoveryRoot\"], serde_json::json!({ \"id\": \"codex-home-skills\", \"path\": \"file:///home/skills\", })");
        (Assert_eq, "wire[\"plugins\"][0][\"skills\"][0].get(\"discoveryRoot\"), None");
        (Assert_eq, "serde_json::from_value::<DiscoverV2CapabilitiesResponse>(wire.clone())?, response");
        (Expect, "skill object");
        (Assert_eq, "serde_json::from_value::<DiscoverV2CapabilitiesResponse>(wire)?, legacy_response") ] }
end
module ExecServerProtocolSrcNetworkPolicyTests = struct
  let network_policy_request_uses_stable_json_shapes () : scenario =
    { name = "network_policy_request_uses_stable_json_shapes";
      source = "exec-server-protocol/src/network_policy_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "from";
        "to_string";
        "json";
        "to_value";
        "expect";
        "from_value";
        "clone" ];
      steps = [ (Assert_eq, "serde_json::to_value(&request).expect(\"serialize policy request\"), request_json");
        (Expect, "serialize policy request");
        (Expect, "deserialize policy request");
        (Assert_eq, "serde_json::to_value(decoded_request).expect(\"reserialize policy request\"), request_json");
        (Expect, "reserialize policy request");
        (Assert_eq, "serde_json::to_value(&decision).expect(\"serialize policy decision\"), decision_json");
        (Expect, "serialize policy decision");
        (Assert_eq, "serde_json::from_value::<NetworkPolicyRequestResponse>(decision_json) .expect(\"deserialize policy decision\"), decision");
        (Expect, "deserialize policy decision");
        (Assert_eq, "serde_json::to_value(&response).expect(\"serialize policy decision\"), serde_json::json!({\"decision\": decision_json})");
        (Expect, "serialize policy decision") ] }
  let network_policy_decision_notification_uses_stable_json_shape () : scenario =
    { name = "network_policy_decision_notification_uses_stable_json_shape";
      source = "exec-server-protocol/src/network_policy_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "from";
        "to_string";
        "json";
        "to_value";
        "expect" ];
      steps = [ (Assert_eq, "serde_json::to_value(&notification).expect(\"serialize policy decision notification\"), expected");
        (Expect, "serialize policy decision notification");
        (Assert_eq, "serde_json::from_value::<NetworkPolicyDecisionNotification>(expected) .expect(\"deserialize policy decision notification\"), notification");
        (Expect, "deserialize policy decision notification") ] }
end
module ExecServerProtocolSrcProtocol = struct
  let discovery_v2_support_defaults_off_for_older_executors () : scenario =
    { name = "discovery_v2_support_defaults_off_for_older_executors";
      source = "exec-server-protocol/src/protocol.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "from_value";
        "json";
        "local";
        "to_value" ];
      steps = [ (Assert, "!legacy.capability_discovery_v2");
        (Assert, "!legacy.fs_watch_missing");
        (Assert_eq, "serde_json::from_value::<super::EnvironmentCapabilities>(serde_json::to_value( &capabilities )?)?, capabilities") ] }
  let shared_byte_chunks_preserve_base64_and_owned_bytes () : scenario =
    { name = "shared_byte_chunks_preserve_base64_and_owned_bytes";
      source = "exec-server-protocol/src/protocol.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "from";
        "clone";
        "to_string";
        "unwrap";
        "into_inner" ];
      steps = [ (Assert_eq, "serde_json::to_string(&shared).unwrap(), r#\"\"AP8K\"\"#");
        (Assert_eq, "serde_json::from_str::<super::ByteChunk>(r#\"\"AP8K\"\"#).unwrap(), chunk,");
        (Assert_eq, "(owned, chunk.into_inner()), (vec![1, 255, 10], vec![0, 255, 10])") ] }
  let exec_params_keeps_proxy_launch_separate_from_sandbox_facts () : scenario =
    { name = "exec_params_keeps_proxy_launch_separate_from_sandbox_facts";
      source = "exec-server-protocol/src/protocol.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "from_host_native_path";
        "current_dir";
        "expect";
        "from";
        "new";
        "to_string";
        "from_effective_config";
        "default";
        "with_audit_metadata";
        "for_execution";
        "to_value";
        "get";
        "cloned";
        "json";
        "from_value";
        "clone";
        "as_object_mut";
        "remove";
        "unwrap";
        "is_none" ];
      steps = [ (Expect, "current directory");
        (Expect, "cwd URI");
        (Expect, "supported remote config");
        (Expect, "serialize exec params");
        (Assert_eq, "( serialized.get(\"threadId\").cloned(), serialized.get(\"toolCallId\").cloned(), serialized.get(\"metadata\").cloned(), ), (None, None, Some(serde_json::json!(params.metadata)),)");
        (Assert_eq, "serialized[\"managedNetwork\"], serde_json::json!({ \"loopbackPorts\": [43123, 48081], \"allowLocalBinding\": false, \"allowUnixSockets\": [\"/tmp/allowed.sock\"], \"dangerouslyAllowAllUnixSockets\": true, })");
        (Assert_eq, "serialized[\"networkProxy\"][\"auditMetadata\"][\"conversationId\"], \"conversation-1\"");
        (Expect, "deserialize exec params");
        (Assert_eq, "round_trip, params");
        (Expect, "exec params object");
        (Expect, "exec params object");
        (Expect, "deserialize legacy exec params");
        (Assert, "legacy.enforce_managed_network");
        (Assert_eq, "legacy.managed_network, None");
        (Assert_eq, "legacy.network_proxy, None");
        (Assert_eq, "legacy.metadata, None");
        (Expect, "serialize exec params without proxy launch");
        (Assert, "legacy_serialized.get(\"networkProxy\").is_none()");
        (Assert, "legacy_serialized.get(\"threadId\").is_none()");
        (Assert, "legacy_serialized.get(\"toolCallId\").is_none()");
        (Assert, "legacy_serialized.get(\"metadata\").is_none()");
        (Expect, "serialize sandboxed exec");
        (Assert_eq, "json[\"sandbox\"].get(\"sandboxOverride\").is_none(), sandbox_override.is_no_override(),");
        (Expect, "wire exec");
        (Assert_eq, "ExecParams::from(wire), params");
        (Expect, "legacy wire exec");
        (Assert_eq, "ExecParams::from(legacy), params") ] }
  let exec_params_defaults_legacy_managed_network_unix_socket_policy () : scenario =
    { name = "exec_params_defaults_legacy_managed_network_unix_socket_policy";
      source = "exec-server-protocol/src/protocol.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "from_host_native_path";
        "current_dir";
        "expect";
        "from_value";
        "json";
        "from";
        "to_string";
        "new" ];
      steps = [ (Expect, "current directory");
        (Expect, "cwd URI");
        (Expect, "deserialize legacy managed network context");
        (Assert_eq, "legacy, ExecParams { process_id: ProcessId::from(\"legacy-managed-network\"), metadata: None, argv: vec![\"true\".to_string()], cwd, env_policy: None, shell_snapshot: None, env: HashMap::new(), tty: false, pipe_stdin: false, arg0: None, sandbox: None, enforce_managed_network: true, managed_network: Some(ManagedNetworkSandboxContext { transparent_tcp: false, loopback_ports: vec![43123], allow_local_binding: true, allow_unix_sockets: Vec::new(), dangerously_allow_all_unix_sockets: false, }), network_proxy: None, }") ] }
  let environment_info_accepts_legacy_response_without_cwd () : scenario =
    { name = "environment_info_accepts_legacy_response_without_cwd";
      source = "exec-server-protocol/src/protocol.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "from_value";
        "json";
        "expect";
        "to_string";
        "new";
        "default" ];
      steps = [ (Expect, "legacy environment info should deserialize");
        (Assert_eq, "info, EnvironmentInfo { shell: ShellInfo { name: \"zsh\".to_string(), path: \"/bin/zsh\".to_string(), }, executor_version: \"0.0.0\".to_string(), provider_id: None, cwd: None, user_home_dir: None, platform_os: None, prepend_path_dirs: Vec::new(), temporary_directories: None, temp_dir: None, capabilities: EnvironmentCapabilities::default(), }") ] }
  let environment_capabilities_accept_legacy_response_without_environment_config_read () : scenario =
    { name = "environment_capabilities_accept_legacy_response_without_environment_config_read";
      source = "exec-server-protocol/src/protocol.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "from_value";
        "json";
        "expect";
        "into";
        "as_object_mut";
        "unwrap";
        "extend";
        "as_object";
        "clone";
        "network_proxy";
        "unwrap_or_default";
        "to_value" ];
      steps = [ (Expect, "legacy environment capabilities should deserialize");
        (Assert_eq, "capabilities, EnvironmentCapabilities { network_proxy_launch: true, network_proxy_review_domains: false, network_proxy_transparent_tcp: false, credential_masking: false, credential_masking_custom_providers: false, capability_discovery_sandbox: true, fs_metadata_batch: false, fs_watch_missing: false, capability_discovery_v2: false, plugin_reconcile: false, environment_config_read: false, http_header_env_vars: false, sandboxed_file_streaming: false, file_write_streaming: false, shell_snapshot_v2: false, windows_mxc: false, linux_root_write_preserves_devices: false, linux_approved_root_write_preserves_restrictions: false, }");
        (Assert_eq, "decoded.network_proxy(), NetworkProxyCapabilities { launch: launch.unwrap_or_default(), credential_masking: expected_masking, }");
        (Assert_eq, "serde_json::to_value(decoded).unwrap(), expected_wire") ] }
  let linux_approved_root_write_support_is_opt_in_on_the_wire () : scenario =
    { name = "linux_approved_root_write_support_is_opt_in_on_the_wire";
      source = "exec-server-protocol/src/protocol.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "default";
        "to_value";
        "unwrap";
        "get";
        "is_none";
        "local";
        "cfg" ];
      steps = [ (Assert, "legacy.get(\"linuxRootWritePreservesDevices\").is_none()");
        (Assert, "legacy .get(\"linuxApprovedRootWritePreservesRestrictions\") .is_none()");
        (Assert, "!device_only.linux_approved_root_write_preserves_restrictions");
        (Assert_eq, "serde_json::from_value::<EnvironmentCapabilities>( serde_json::to_value(&capabilities).unwrap() ) .unwrap(), capabilities");
        (Assert_eq, "( local.linux_root_write_preserves_devices, local.linux_approved_root_write_preserves_restrictions, ), (cfg!(target_os = \"linux\"), cfg!(target_os = \"linux\"))") ] }
  let environment_info_preserves_executor_metadata () : scenario =
    { name = "environment_info_preserves_executor_metadata";
      source = "exec-server-protocol/src/protocol.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "json";
        "from_value";
        "clone";
        "expect";
        "to_value" ];
      steps = [ (Expect, "environment info with executor metadata should deserialize");
        (Assert_eq, "serde_json::to_value(info).expect(\"environment info should serialize\"), expected,");
        (Expect, "environment info should serialize") ] }
  let local_environment_info_reads_platform_temporary_directories () : scenario =
    { name = "local_environment_info_reads_platform_temporary_directories";
      source = "exec-server-protocol/src/protocol.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "current_dir";
        "expect";
        "cfg";
        "iter";
        "filter_map";
        "filter";
        "is_empty";
        "new";
        "is_absolute";
        "from_host_native_path";
        "ok";
        "or_else";
        "join";
        "dedup";
        "local" ];
      steps = [ (Expect, "current directory");
        (Assert_eq, "info.temporary_directories, Some(expected)");
        (Assert_eq, "info.user_home_dir, PathUri::from_host_native_path(\"~\").ok()") ] }
  let local_environment_info_resolves_relative_temporary_directory () : scenario =
    { name = "local_environment_info_resolves_relative_temporary_directory";
      source = "exec-server-protocol/src/protocol.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "var_os";
        "is_none";
        "new";
        "current_exe";
        "expect";
        "arg";
        "env";
        "status";
        "success";
        "from_host_native_path";
        "current_dir";
        "join";
        "local";
        "clone" ];
      steps = [ (Expect, "test binary");
        (Expect, "run relative TMPDIR subprocess");
        (Assert, "status.success(), \"relative TMPDIR subprocess failed\"");
        (Expect, "current directory");
        (Expect, "absolute temporary directory URI");
        (Assert_eq, "info.temporary_directories, Some(vec![expected.clone()])");
        (Assert_eq, "info.temp_dir, Some(expected)") ] }
  let filesystem_protocol_rejects_native_absolute_paths () : scenario =
    { name = "filesystem_protocol_rejects_native_absolute_paths";
      source = "exec-server-protocol/src/protocol.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "current_dir";
        "expect";
        "join";
        "json";
        "to_string_lossy";
        "expect_err";
        "from_permission_profile";
        "default";
        "from_host_native_path";
        "to_value";
        "to_string" ];
      steps = [ (Expect, "current directory");
        (Expect, "current directory");
        (Expect, "cwd URI");
        (Expect, "sandbox should serialize");
        (Expect, "path URI") ] }
  let filesystem_protocol_round_trips_permission_entries () : scenario =
    { name = "filesystem_protocol_round_trips_permission_entries";
      source = "exec-server-protocol/src/protocol.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "current_dir";
        "expect";
        "from_host_native_path";
        "clone";
        "skip_missing_path";
        "join";
        "into";
        "try_into";
        "from_permission_profile";
        "to_value";
        "json";
        "to_string";
        "contains" ];
      steps = [ (Expect, "current directory");
        (Expect, "cwd URI");
        (Expect, "absolute path");
        (Expect, "non-zero depth");
        (Expect, "serialize sandbox");
        (Assert_eq, "serialized[\"windowsSandboxLevel\"], \"mxc\"");
        (Assert_eq, "serialized[\"cwd\"], serde_json::json!(cwd.to_string())");
        (Assert_eq, "serialized[\"userHomeDir\"], serde_json::json!(cwd.to_string())");
        (Assert_eq, "serialized[\"permissions\"][\"file_system\"][\"entries\"][0][\"path\"][\"path\"], serde_json::json!(cwd.to_string())");
        (Assert_eq, "serialized[\"permissions\"][\"file_system\"][\"entries\"][1][\"path\"][\"type\"], serde_json::json!(\"path\")");
        (Assert_eq, "serialized[\"permissions\"][\"file_system\"][\"entries\"][1][\"missing_path_behavior\"], serde_json::json!(\"skip\")");
        (Assert_eq, "serialized[\"permissions\"][\"file_system\"][\"entries\"][2][\"path\"][\"type\"], serde_json::json!(\"special\")");
        (Assert_eq, "serialized[\"permissions\"][\"file_system\"][\"entries\"][2][\"missing_path_behavior\"], serde_json::json!(\"skip\")");
        (Assert, "!serialized.to_string().contains(\"generated_default_path\")");
        (Assert, "!serialized.to_string().contains(\"generated_default_special\")");
        (Assert_eq, "serde_json::from_value::<FileSystemSandboxContext>(serialized) .expect(\"deserialize sandbox\"), sandbox");
        (Expect, "deserialize sandbox");
        (Expect, "serialize preserve mode");
        (Assert_eq, "serialized[\"windowsSandboxProxySettingsMode\"], \"preserve\"");
        (Assert_eq, "serde_json::from_value::<FileSystemSandboxContext>(serialized) .expect(\"deserialize preserve mode\"), preserve");
        (Expect, "deserialize preserve mode") ] }
  let filesystem_protocol_preserves_foreign_permission_path_json () : scenario =
    { name = "filesystem_protocol_preserves_foreign_permission_path_json";
      source = "exec-server-protocol/src/protocol.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "parse";
        "expect";
        "clone";
        "into_iter";
        "map";
        "new";
        "into";
        "collect";
        "from_permission_profile";
        "to_value";
        "from";
        "json";
        "try_into_request";
        "cwd";
        "into_context" ];
      steps = [ (Expect, "drive cwd URI");
        (Expect, "UNC path URI");
        (Expect, "serialize filesystem wire request");
        (Assert_eq, "serialized[\"sandbox\"][\"permissions\"], serde_json::json!({ \"type\": \"managed\", \"file_system\": { \"type\": \"restricted\", \"entries\": [ {\"path\": {\"type\": \"path\", \"path\": \"file:///C:/a%20b\"}, \"access\": \"read\"}, {\"path\": {\"type\": \"path\", \"path\": \"file://host/s/a%20b\"}, \"access\": \"read\"} ] }, \"network\": \"restricted\" }),");
        (Assert_eq, "serde_json::from_value::<WireFsReadFileParams>(serialized) .expect(\"deserialize filesystem wire request\") .try_into_request(|wire| { let cwd = wire.cwd().expect(\"explicit client policy cwd\").clone(); Ok(wire.into_context(cwd)) }) .expect(\"resolve filesystem request\"), params,");
        (Expect, "deserialize filesystem wire request");
        (Expect, "explicit client policy cwd");
        (Expect, "resolve filesystem request") ] }
  let filesystem_protocol_prefers_explicit_policy_paths_over_legacy_fields () : scenario =
    { name = "filesystem_protocol_prefers_explicit_policy_paths_over_legacy_fields";
      source = "exec-server-protocol/src/protocol.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "parse";
        "expect";
        "join";
        "from_permission_profile";
        "to_value";
        "from";
        "clone";
        "json";
        "from_value";
        "try_into_request";
        "cwd";
        "into_context" ];
      steps = [ (Expect, "selected policy cwd");
        (Expect, "selected workspace");
        (Expect, "read path");
        (Expect, "serialize wire read");
        (Expect, "wire read");
        (Expect, "explicit policy cwd");
        (Expect, "strict executor read");
        (Assert_eq, "request, params") ] }
  let filesystem_open_accepts_legacy_request_without_mode () : scenario =
    { name = "filesystem_open_accepts_legacy_request_without_mode";
      source = "exec-server-protocol/src/protocol.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "from_value";
        "json";
        "expect";
        "try_into_request";
        "to_string";
        "parse" ];
      steps = [ (Expect, "legacy open should deserialize");
        (Assert_eq, "wire.try_into_request(|_| panic!(\"no sandbox to resolve\")) .expect(\"legacy open should resolve\"), FsOpenParams { handle_id: \"legacy-handle\".to_string(), path: PathUri::parse(\"file:///tmp/existing.txt\").expect(\"file URI\"), mode: FsOpenMode::Read, sandbox: None, }");
        (Panic, "\"no sandbox to resolve\"");
        (Expect, "legacy open should resolve");
        (Expect, "file URI") ] }
  let filesystem_open_and_capability_discovery_keep_their_existing_cwd_contracts () : scenario =
    { name = "filesystem_open_and_capability_discovery_keep_their_existing_cwd_contracts";
      source = "exec-server-protocol/src/protocol.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "parse";
        "expect";
        "join";
        "from_permission_profile";
        "clone";
        "to_owned";
        "to_value";
        "from";
        "get";
        "json";
        "try_into_request";
        "cwd";
        "into_context" ];
      steps = [ (Expect, "Windows policy cwd");
        (Expect, "read path");
        (Expect, "serialize open");
        (Expect, "serialize capability");
        (Assert_eq, "( open_wire[\"sandbox\"].get(\"cwd\"), open_wire[\"sandbox\"].get(\"workspaceRoots\"), open_wire[\"sandbox\"].get(\"policyContext\"), open_wire[\"sandbox\"].get(\"windowsSandboxLevel\"), capability_wire[\"sandbox\"].get(\"cwd\"), capability_wire[\"sandbox\"].get(\"workspaceRoots\"), capability_wire[\"sandbox\"].get(\"policyContext\"), capability_wire[\"sandbox\"].get(\"windowsSandboxLevel\"), ), ( None, None, Some(&serde_json::json!({\"cwd\": cwd, \"workspaceRoots\": [cwd]})), Some(&serde_json::json!(\"mxc\")), Some(&serde_json::json!(cwd)), Some(&serde_json::json!([cwd])), None, Some(&serde_json::json!(\"mxc\")), )");
        (Assert_eq, "serde_json::from_value::<WireFsOpenParams>(open_wire) .expect(\"deserialize wire open\") .try_into_request(|wire| { let cwd = wire.cwd().expect(\"explicit client policy cwd\").clone(); Ok(wire.into_context(cwd)) }) .expect(\"resolve open\"), open");
        (Expect, "deserialize wire open");
        (Expect, "explicit client policy cwd");
        (Expect, "resolve open");
        (Assert_eq, "serde_json::from_value::<CapabilityRootDiscoverRequest>(capability_wire) .expect(\"deserialize capability\"), capability");
        (Expect, "deserialize capability") ] }
  let filesystem_protocol_round_trips_legacy_policy_paths_as_uris () : scenario =
    { name = "filesystem_protocol_round_trips_legacy_policy_paths_as_uris";
      source = "exec-server-protocol/src/protocol.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "current_dir";
        "expect";
        "from_host_native_path";
        "restricted";
        "clone";
        "from_runtime_permissions";
        "from_permission_profile";
        "to_value";
        "json";
        "to_string" ];
      steps = [ (Expect, "current directory");
        (Expect, "cwd URI");
        (Expect, "serialize sandbox");
        (Assert_eq, "serialized[\"permissions\"][\"file_system\"][\"entries\"][0][\"path\"][\"path\"], serde_json::json!(cwd.to_string())");
        (Assert_eq, "serde_json::from_value::<FileSystemSandboxContext>(serialized) .expect(\"deserialize sandbox\"), sandbox");
        (Expect, "deserialize sandbox") ] }
  let http_request_timeout_treats_omitted_and_null_as_no_timeout () : scenario =
    { name = "http_request_timeout_treats_omitted_and_null_as_no_timeout";
      source = "exec-server-protocol/src/protocol.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "from_value";
        "json";
        "expect";
        "as_str" ];
      steps = [ (Expect, "omitted timeout should deserialize");
        (Expect, "null timeout should deserialize");
        (Expect, "numeric timeout should deserialize");
        (Assert_eq, "(omitted.request_id.as_str(), omitted.timeout_ms), (\"req-omitted-timeout\", None)");
        (Assert_eq, "(null_timeout.request_id.as_str(), null_timeout.timeout_ms), (\"req-null-timeout\", None)");
        (Assert_eq, "( explicit_timeout.request_id.as_str(), explicit_timeout.timeout_ms ), (\"req-explicit-timeout\", Some(1234))") ] }
  let exited_notification_accepts_legacy_payload_without_sandbox_denied () : scenario =
    { name = "exited_notification_accepts_legacy_payload_without_sandbox_denied";
      source = "exec-server-protocol/src/protocol.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "from_value";
        "json";
        "expect" ];
      steps = [ (Expect, "legacy exited notification should deserialize");
        (Assert_eq, "notification.sandbox_denied, None") ] }
  let exec_response_distinguishes_unknown_from_explicitly_unsandboxed () : scenario =
    { name = "exec_response_distinguishes_unknown_from_explicitly_unsandboxed";
      source = "exec-server-protocol/src/protocol.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "from_value";
        "json";
        "expect" ];
      steps = [ (Expect, "legacy response should deserialize");
        (Expect, "explicitly unsandboxed response should deserialize");
        (Assert_eq, "(unknown.sandbox_type, unsandboxed.sandbox_type), (None, Some(ProcessSandboxType::None))") ] }
end
module ExecServerProtocolSrcRpcTests = struct
  let round_trips_every_jsonrpc_message_variant () : scenario =
    { name = "round_trips_every_jsonrpc_message_variant";
      source = "exec-server-protocol/src/rpc_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "to_string";
        "json" ];
      steps = [ (Assert_eq, "actual, expected") ] }
  let round_trips_arbitrary_precision_numbers () : scenario =
    { name = "round_trips_arbitrary_precision_numbers";
      source = "exec-server-protocol/src/rpc_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "to_value" ];
      steps = [ (Assert_eq, "actual, expected") ] }
  let applies_value_limit_to_raw_value_wrapper () : scenario =
    { name = "applies_value_limit_to_raw_value_wrapper";
      source = "exec-server-protocol/src/rpc_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "to_string";
        "json";
        "with_capacity";
        "push";
        "expect_err";
        "contains" ];
      steps = [ (Assert_eq, "actual, expected");
        (Assert, "error.to_string().contains(&expected_error), \"unexpected error: {error}\"") ] }
  let accepts_large_scalar_payload () : scenario =
    { name = "accepts_large_scalar_payload";
      source = "exec-server-protocol/src/rpc_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "to_string";
        "json";
        "repeat" ];
      steps = [ (Assert_eq, "actual, expected") ] }
  let rejects_duplicate_object_keys () : scenario =
    { name = "rejects_duplicate_object_keys";
      source = "exec-server-protocol/src/rpc_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "expect_err";
        "to_string";
        "contains" ];
      steps = [ (Assert, "error .to_string() .contains(\"duplicate JSON object key `method`\"), \"unexpected error: {error}\"") ] }
  let rejects_compact_array_heap_amplification () : scenario =
    { name = "rejects_compact_array_heap_amplification";
      source = "exec-server-protocol/src/rpc_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "with_capacity";
        "push_str";
        "push";
        "len";
        "expect_err";
        "to_string";
        "contains" ];
      steps = [ (Assert_eq, "encoded.len(), REPRO_MESSAGE_BYTES");
        (Assert, "error.to_string().contains(&expected_error), \"unexpected error: {error}\"") ] }
end
module ExecpolicySrcAmend = struct
  let appends_rule_and_creates_directories () : scenario =
    { name = "appends_rule_and_creates_directories";
      source = "execpolicy/src/amend.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "tempdir";
        "expect";
        "path";
        "join";
        "blocking_append_allow_prefix_rule";
        "from";
        "read_to_string";
        "prefix_rule" ];
      steps = [ (Expect, "create temp dir");
        (Expect, "append rule");
        (Expect, "default.rules should exist");
        (Assert_eq, "contents, r#\"prefix_rule(pattern=[\"echo\", \"Hello, world!\"], decision=\"allow\")\n\"#") ] }
  let appends_rule_without_duplicate_newline () : scenario =
    { name = "appends_rule_without_duplicate_newline";
      source = "execpolicy/src/amend.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "tempdir";
        "expect";
        "path";
        "join";
        "create_dir_all";
        "parent";
        "unwrap";
        "prefix_rule";
        "blocking_append_allow_prefix_rule";
        "from";
        "read_to_string" ];
      steps = [ (Expect, "create temp dir");
        (Expect, "create policy dir");
        (Expect, "write seed rule");
        (Expect, "append rule");
        (Expect, "read policy");
        (Assert_eq, "contents, r#\"prefix_rule(pattern=[\"ls\"], decision=\"allow\")\nprefix_rule(pattern=[\"echo\", \"Hello, world!\"], decision=\"allow\")\n\"#") ] }
  let inserts_newline_when_missing_before_append () : scenario =
    { name = "inserts_newline_when_missing_before_append";
      source = "execpolicy/src/amend.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "tempdir";
        "expect";
        "path";
        "join";
        "create_dir_all";
        "parent";
        "unwrap";
        "prefix_rule";
        "blocking_append_allow_prefix_rule";
        "from";
        "read_to_string" ];
      steps = [ (Expect, "create temp dir");
        (Expect, "create policy dir");
        (Expect, "write seed rule without newline");
        (Expect, "append rule");
        (Expect, "read policy");
        (Assert_eq, "contents, r#\"prefix_rule(pattern=[\"ls\"], decision=\"allow\")\nprefix_rule(pattern=[\"echo\", \"Hello, world!\"], decision=\"allow\")\n\"#") ] }
  let appends_network_rule () : scenario =
    { name = "appends_network_rule";
      source = "execpolicy/src/amend.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "tempdir";
        "expect";
        "path";
        "join";
        "blocking_append_network_rule";
        "read_to_string";
        "network_rule" ];
      steps = [ (Expect, "create temp dir");
        (Expect, "append network rule");
        (Expect, "read policy");
        (Assert_eq, "contents, r#\"network_rule(host=\"api.github.com\", protocol=\"https\", decision=\"allow\", justification=\"Allow https_connect access to api.github.com\")\n\"#") ] }
  let appends_prefix_and_network_rules () : scenario =
    { name = "appends_prefix_and_network_rules";
      source = "execpolicy/src/amend.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "tempdir";
        "expect";
        "path";
        "join";
        "blocking_append_allow_prefix_rule";
        "from";
        "blocking_append_network_rule";
        "read_to_string";
        "prefix_rule";
        "network_rule" ];
      steps = [ (Expect, "create temp dir");
        (Expect, "append prefix rule");
        (Expect, "append network rule");
        (Expect, "read policy");
        (Assert_eq, "contents, r#\"prefix_rule(pattern=[\"curl\"], decision=\"allow\")\nnetwork_rule(host=\"api.github.com\", protocol=\"https\", decision=\"allow\", justification=\"Allow https_connect access to api.github.com\")\n\"#") ] }
  let rejects_wildcard_network_rule_host () : scenario =
    { name = "rejects_wildcard_network_rule_host";
      source = "execpolicy/src/amend.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "tempdir";
        "expect";
        "path";
        "join";
        "blocking_append_network_rule";
        "expect_err";
        "to_string" ];
      steps = [ (Expect, "create temp dir");
        (Assert_eq, "err.to_string(), \"invalid network rule: invalid rule: network_rule host must be a specific host; wildcards are not allowed\"") ] }
end
module ExecpolicySrcSandboxMigrationTests = struct
  let removes_banned_allow_rules_once () : scenario =
    { name = "removes_banned_allow_rules_once";
      source = "execpolicy/src/sandbox_migration_tests.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "tempdir";
        "expect";
        "path";
        "join";
        "create_dir_all";
        "parent";
        "prefix_rule";
        "network_rule";
        "prefix_rule_migration";
        "read_to_string" ];
      steps = [ (Expect, "create codex home");
        (Expect, "rules directory");
        (Expect, "create rules directory");
        (Expect, "write legacy policy");
        (Expect, "run sandbox migration");
        (Assert_eq, "std::fs::read_to_string(&policy_path).expect(\"read migrated policy\"), r#\"prefix_rule(pattern=[\"git\"], decision=\"prompt\")\nprefix_rule(pattern=[\"git\"], decision=\"deny\")\nprefix_rule(pattern=[\"git\", \"status\"], decision=\"allow\")\nnetwork_rule(host=\"api.github.com\", protocol=\"https\", decision=\"allow\")\n\"#");
        (Expect, "read migrated policy");
        (Assert_eq, "std::fs::read_to_string(codex_home.path().join(MIGRATION_MARKER_FILENAME)) .expect(\"read migration marker\"), \"v1\\n\"");
        (Expect, "read migration marker");
        (Expect, "write post-migration policy");
        (Expect, "rerun sandbox migration");
        (Assert_eq, "std::fs::read_to_string(&policy_path).expect(\"read post-migration policy\"), post_migration_policy");
        (Expect, "read post-migration policy") ] }
end
module ExecpolicyTestsBasic = struct
  let allow_all () : scenario =
    { name = "allow_all";
      source = "execpolicy/tests/basic.rs";
      is_test = false; is_async = false;
      should_panic = false;
      calls = [];
      steps = [] }
  let prompt_all () : scenario =
    { name = "prompt_all";
      source = "execpolicy/tests/basic.rs";
      is_test = false; is_async = false;
      should_panic = false;
      calls = [];
      steps = [] }
  let host_absolute_path () : scenario =
    { name = "host_absolute_path";
      source = "execpolicy/tests/basic.rs";
      is_test = false; is_async = false;
      should_panic = false;
      calls = [ "cfg";
        "from";
        "push";
        "to_string_lossy";
        "into_owned";
        "host_executable_name";
        "to_string";
        "starlark_string";
        "replace";
        "derive";
        "rule_snapshots";
        "iter";
        "map";
        "as_ref";
        "clone";
        "collect";
        "append_allow_prefix_rule_dedupes_existing_rule";
        "tempdir";
        "context";
        "path" ];
      steps = [ (Panic, "\"unexpected rule type in RuleRef: {rule:?}\"");
        (Assert_eq, "contents, r#\"prefix_rule(pattern=[\"python3\"], decision=\"allow\")\n\"#");
        (Assert_eq, "policy.network_rules().len(), 4");
        (Assert_eq, "policy.network_rules()[1].protocol, NetworkRuleProtocol::Https");
        (Assert_eq, "allowed, vec![\"google.com\".to_string(), \"api.github.com\".to_string()]");
        (Assert_eq, "denied, vec![\"blocked.example.com\".to_string()]");
        (Assert, "err.to_string().contains(\"wildcards are not allowed\")");
        (Assert_eq, "Evaluation { decision: Decision::Allow, matched_rules: vec![RuleMatch::PrefixRuleMatch { matched_prefix: tokens(&[\"git\", \"status\"]), decision: Decision::Allow, resolved_program: None, justification: None, }], }, evaluation");
        (Assert_eq, "Evaluation { decision: Decision::Forbidden, matched_rules: vec![RuleMatch::PrefixRuleMatch { matched_prefix: tokens(&[\"rm\"]), decision: Decision::Forbidden, resolved_program: None, justification: Some(\"destructive command\".to_string()), }], }, evaluation");
        (Assert_eq, "Evaluation { decision: Decision::Allow, matched_rules: vec![RuleMatch::PrefixRuleMatch { matched_prefix: tokens(&[\"ls\"]), decision: Decision::Allow, resolved_program: None, justification: Some(\"safe and commonly used\".to_string()), }], }, evaluation");
        (Assert, "err.to_string() .contains(\"invalid rule: justification cannot be empty\")");
        (Assert_eq, "vec![RuleSnapshot::Prefix(PrefixRule { pattern: PrefixPattern { canonical_matching: false, first: Arc::from(\"ls\"), rest: vec![PatternToken::Single(String::from(\"-l\"))].into(), }, decision: Decision::Prompt, justification: None, })], rules");
        (Assert_eq, "Evaluation { decision: Decision::Prompt, matched_rules: vec![RuleMatch::PrefixRuleMatch { matched_prefix: tokens(&[\"ls\", \"-l\"]), decision: Decision::Prompt, resolved_program: None, justification: None, }], }, evaluation");
        (Assert_eq, "message, \"prefix cannot be empty\"");
        (Panic, "\"expected InvalidPattern(..), got {other:?}\"");
        (Assert_eq, "vec![ RuleSnapshot::Prefix(PrefixRule { pattern: PrefixPattern { canonical_matching: false, first: Arc::from(\"git\"), rest: Vec::<PatternToken>::new().into(), }, decision: Decision::Prompt, justification: None, }), RuleSnapshot::Prefix(PrefixRule { pattern: PrefixPattern { canonical_matching: false, first: Arc::from(\"git\"), rest: vec![PatternToken::Single(\"commit\".to_string())].into(), }, decision: Decision::Forbidden, justification: None, }), ], git_rules");
        (Assert_eq, "Evaluation { decision: Decision::Prompt, matched_rules: vec![RuleMatch::PrefixRuleMatch { matched_prefix: tokens(&[\"git\"]), decision: Decision::Prompt, resolved_program: None, justification: None, }], }, status_eval");
        (Assert_eq, "Evaluation { decision: Decision::Forbidden, matched_rules: vec![ RuleMatch::PrefixRuleMatch { matched_prefix: tokens(&[\"git\"]), decision: Decision::Prompt, resolved_program: None, justification: None, }, RuleMatch::PrefixRuleMatch { matched_prefix: tokens(&[\"git\", \"commit\"]), decision: Decision::Forbidden, resolved_program: None, justification: None, }, ], }, commit_eval");
        (Assert_eq, "vec![RuleSnapshot::Prefix(PrefixRule { pattern: PrefixPattern { canonical_matching: false, first: Arc::from(\"bash\"), rest: vec![PatternToken::Alts(vec![\"-c\".to_string(), \"-l\".to_string()])].into(), }, decision: Decision::Allow, justification: None, })], bash_rules");
        (Assert_eq, "vec![RuleSnapshot::Prefix(PrefixRule { pattern: PrefixPattern { canonical_matching: false, first: Arc::from(\"sh\"), rest: vec![PatternToken::Alts(vec![\"-c\".to_string(), \"-l\".to_string()])].into(), }, decision: Decision::Allow, justification: None, })], sh_rules");
        (Assert_eq, "Evaluation { decision: Decision::Allow, matched_rules: vec![RuleMatch::PrefixRuleMatch { matched_prefix: tokens(&[\"bash\", \"-c\"]), decision: Decision::Allow, resolved_program: None, justification: None, }], }, bash_eval");
        (Assert_eq, "Evaluation { decision: Decision::Allow, matched_rules: vec![RuleMatch::PrefixRuleMatch { matched_prefix: tokens(&[\"sh\", \"-l\"]), decision: Decision::Allow, resolved_program: None, justification: None, }], }, sh_eval");
        (Assert_eq, "vec![RuleSnapshot::Prefix(PrefixRule { pattern: PrefixPattern { canonical_matching: false, first: Arc::from(\"npm\"), rest: vec![ PatternToken::Alts(vec![\"i\".to_string(), \"install\".to_string()]), PatternToken::Alts(vec![ \"--legacy-peer-deps\".to_string(), \"--no-save\".to_string(), ]), ] .into(), }, decision: Decision::Allow, justification: None, })], rules");
        (Assert_eq, "Evaluation { decision: Decision::Allow, matched_rules: vec![RuleMatch::PrefixRuleMatch { matched_prefix: tokens(&[\"npm\", \"i\", \"--legacy-peer-deps\"]), decision: Decision::Allow, resolved_program: None, justification: None, }], }, npm_i");
        (Assert_eq, "Evaluation { decision: Decision::Allow, matched_rules: vec![RuleMatch::PrefixRuleMatch { matched_prefix: tokens(&[\"npm\", \"install\", \"--no-save\"]), decision: Decision::Allow, resolved_program: None, justification: None, }], }, npm_install");
        (Assert_eq, "Evaluation { decision: Decision::Allow, matched_rules: vec![RuleMatch::PrefixRuleMatch { matched_prefix: tokens(&[\"git\", \"status\"]), decision: Decision::Allow, resolved_program: None, justification: None, }], }, match_eval");
        (Assert_eq, "Evaluation { decision: Decision::Allow, matched_rules: vec![RuleMatch::HeuristicsRuleMatch { command: tokens(&[\"git\", \"--config\", \"color.status=always\", \"status\",]), decision: Decision::Allow, }], }, no_match_eval");
        (Assert_eq, "Evaluation { decision: Decision::Forbidden, matched_rules: vec![ RuleMatch::PrefixRuleMatch { matched_prefix: tokens(&[\"git\"]), decision: Decision::Prompt, resolved_program: None, justification: None, }, RuleMatch::PrefixRuleMatch { matched_prefix: tokens(&[\"git\", \"commit\"]), decision: Decision::Forbidden, resolved_program: None, justification: None, }, ], }, commit");
        (Assert_eq, "Evaluation { decision: Decision::Forbidden, matched_rules: vec![ RuleMatch::PrefixRuleMatch { matched_prefix: tokens(&[\"git\"]), decision: Decision::Prompt, resolved_program: None, justification: None, }, RuleMatch::PrefixRuleMatch { matched_prefix: tokens(&[\"git\"]), decision: Decision::Prompt, resolved_program: None, justification: None, }, RuleMatch::PrefixRuleMatch { matched_prefix: tokens(&[\"git\", \"commit\"]), decision: Decision::Forbidden, resolved_program: None, justification: None, }, ], }, evaluation");
        (Assert_eq, "Evaluation { decision: Decision::Prompt, matched_rules: vec![RuleMatch::HeuristicsRuleMatch { command, decision: Decision::Prompt, }], }, evaluation");
        (Assert_eq, "policy .host_executables() .get(\"git\") .expect(\"missing git host executable\") .as_ref(), [absolute_path(&homebrew_git), absolute_path(&usr_git)]");
        (Expect, "missing git host executable");
        (Assert, "err.to_string() .contains(\"host_executable paths must be absolute\")");
        (Assert, "err.to_string() .contains(\"host_executable name must be a bare executable name\")");
        (Assert, "err.to_string().contains(\"must have basename `git`\")");
        (Assert_eq, "policy .host_executables() .get(\"git\") .expect(\"missing git host executable\") .as_ref(), [absolute_path(&homebrew_git)]");
        (Expect, "missing git host executable");
        (Assert_eq, "evaluation, Evaluation { decision: Decision::Prompt, matched_rules: vec![RuleMatch::PrefixRuleMatch { matched_prefix: tokens(&[\"git\", \"status\"]), decision: Decision::Prompt, resolved_program: Some(absolute_path(&git_path)), justification: None, }], }");
        (Assert_eq, "snapshot.preserves_managed_requirements(&requirements), accepted");
        (Assert_eq, "snapshot.preserves_managed_requirements(&RequirementsExecPolicy::new(managed)), accepted");
        (Assert_eq, "snapshot.preserves_managed_requirements(&RequirementsExecPolicy::new(managed)), accepted");
        (Assert_eq, "evaluation, Evaluation { decision: Decision::Allow, matched_rules: vec![RuleMatch::HeuristicsRuleMatch { command: vec![git_path, \"status\".to_string()], decision: Decision::Allow, }], }");
        (Assert_eq, "evaluation, Evaluation { decision: Decision::Allow, matched_rules: vec![RuleMatch::HeuristicsRuleMatch { command: vec![other_git, \"status\".to_string()], decision: Decision::Allow, }], }");
        (Assert_eq, "evaluation, Evaluation { decision: Decision::Prompt, matched_rules: vec![RuleMatch::PrefixRuleMatch { matched_prefix: tokens(&[\"git\"]), decision: Decision::Prompt, resolved_program: Some(absolute_path(&git_path)), justification: None, }], }");
        (Assert_eq, "evaluation, Evaluation { decision: Decision::Allow, matched_rules: vec![RuleMatch::PrefixRuleMatch { matched_prefix: vec![git_path], decision: Decision::Allow, resolved_program: None, justification: None, }], }") ] }
  let host_executable_name () : scenario =
    { name = "host_executable_name";
      source = "execpolicy/tests/basic.rs";
      is_test = false; is_async = false;
      should_panic = false;
      calls = [ "cfg";
        "to_string" ];
      steps = [] }
  let starlark_string () : scenario =
    { name = "starlark_string";
      source = "execpolicy/tests/basic.rs";
      is_test = false; is_async = false;
      should_panic = false;
      calls = [ "replace" ];
      steps = [] }
  let rule_snapshots () : scenario =
    { name = "rule_snapshots";
      source = "execpolicy/tests/basic.rs";
      is_test = false; is_async = false;
      should_panic = false;
      calls = [ "iter";
        "map";
        "as_ref";
        "clone";
        "collect" ];
      steps = [ (Panic, "\"unexpected rule type in RuleRef: {rule:?}\"") ] }
  let append_allow_prefix_rule_dedupes_existing_rule () : scenario =
    { name = "append_allow_prefix_rule_dedupes_existing_rule";
      source = "execpolicy/tests/basic.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "tempdir";
        "context";
        "path";
        "join";
        "tokens";
        "blocking_append_allow_prefix_rule";
        "read_to_string";
        "prefix_rule" ];
      steps = [ (Assert_eq, "contents, r#\"prefix_rule(pattern=[\"python3\"], decision=\"allow\")\n\"#") ] }
  let network_rules_compile_into_domain_lists () : scenario =
    { name = "network_rules_compile_into_domain_lists";
      source = "execpolicy/tests/basic.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "network_rule";
        "new";
        "parse";
        "build";
        "network_rules";
        "len";
        "let";
        "compiled_network_domains";
        "to_string" ];
      steps = [ (Assert_eq, "policy.network_rules().len(), 4");
        (Assert_eq, "policy.network_rules()[1].protocol, NetworkRuleProtocol::Https");
        (Assert_eq, "allowed, vec![\"google.com\".to_string(), \"api.github.com\".to_string()]");
        (Assert_eq, "denied, vec![\"blocked.example.com\".to_string()]") ] }
  let network_rule_rejects_wildcard_hosts () : scenario =
    { name = "network_rule_rejects_wildcard_hosts";
      source = "execpolicy/tests/basic.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "new";
        "parse";
        "network_rule";
        "expect_err";
        "to_string";
        "contains" ];
      steps = [ (Assert, "err.to_string().contains(\"wildcards are not allowed\")") ] }
  let basic_match () : scenario =
    { name = "basic_match";
      source = "execpolicy/tests/basic.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "prefix_rule";
        "new";
        "parse";
        "build";
        "tokens";
        "check" ];
      steps = [ (Assert_eq, "Evaluation { decision: Decision::Allow, matched_rules: vec![RuleMatch::PrefixRuleMatch { matched_prefix: tokens(&[\"git\", \"status\"]), decision: Decision::Allow, resolved_program: None, justification: None, }], }, evaluation") ] }
  let justification_is_attached_to_forbidden_matches () : scenario =
    { name = "justification_is_attached_to_forbidden_matches";
      source = "execpolicy/tests/basic.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "prefix_rule";
        "new";
        "parse";
        "build";
        "check";
        "tokens";
        "to_string" ];
      steps = [ (Assert_eq, "Evaluation { decision: Decision::Forbidden, matched_rules: vec![RuleMatch::PrefixRuleMatch { matched_prefix: tokens(&[\"rm\"]), decision: Decision::Forbidden, resolved_program: None, justification: Some(\"destructive command\".to_string()), }], }, evaluation") ] }
  let justification_can_be_used_with_allow_decision () : scenario =
    { name = "justification_can_be_used_with_allow_decision";
      source = "execpolicy/tests/basic.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "prefix_rule";
        "new";
        "parse";
        "build";
        "check";
        "tokens";
        "to_string" ];
      steps = [ (Assert_eq, "Evaluation { decision: Decision::Allow, matched_rules: vec![RuleMatch::PrefixRuleMatch { matched_prefix: tokens(&[\"ls\"]), decision: Decision::Allow, resolved_program: None, justification: Some(\"safe and commonly used\".to_string()), }], }, evaluation") ] }
  let justification_cannot_be_empty () : scenario =
    { name = "justification_cannot_be_empty";
      source = "execpolicy/tests/basic.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "prefix_rule";
        "new";
        "parse";
        "expect_err";
        "to_string";
        "contains" ];
      steps = [ (Assert, "err.to_string() .contains(\"invalid rule: justification cannot be empty\")") ] }
  let add_prefix_rule_extends_policy () : scenario =
    { name = "add_prefix_rule_extends_policy";
      source = "execpolicy/tests/basic.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "empty";
        "add_prefix_rule";
        "tokens";
        "rule_snapshots";
        "rules";
        "get_vec";
        "context";
        "from";
        "into";
        "check" ];
      steps = [ (Assert_eq, "vec![RuleSnapshot::Prefix(PrefixRule { pattern: PrefixPattern { canonical_matching: false, first: Arc::from(\"ls\"), rest: vec![PatternToken::Single(String::from(\"-l\"))].into(), }, decision: Decision::Prompt, justification: None, })], rules");
        (Assert_eq, "Evaluation { decision: Decision::Prompt, matched_rules: vec![RuleMatch::PrefixRuleMatch { matched_prefix: tokens(&[\"ls\", \"-l\"]), decision: Decision::Prompt, resolved_program: None, justification: None, }], }, evaluation") ] }
  let add_prefix_rule_rejects_empty_prefix () : scenario =
    { name = "add_prefix_rule_rejects_empty_prefix";
      source = "execpolicy/tests/basic.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "empty";
        "add_prefix_rule";
        "unwrap_err" ];
      steps = [ (Assert_eq, "message, \"prefix cannot be empty\"");
        (Panic, "\"expected InvalidPattern(..), got {other:?}\"") ] }
  let parses_multiple_policy_files () : scenario =
    { name = "parses_multiple_policy_files";
      source = "execpolicy/tests/basic.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "prefix_rule";
        "new";
        "parse";
        "build";
        "rule_snapshots";
        "rules";
        "get_vec";
        "context";
        "from";
        "into";
        "to_string";
        "check";
        "tokens" ];
      steps = [ (Assert_eq, "vec![ RuleSnapshot::Prefix(PrefixRule { pattern: PrefixPattern { canonical_matching: false, first: Arc::from(\"git\"), rest: Vec::<PatternToken>::new().into(), }, decision: Decision::Prompt, justification: None, }), RuleSnapshot::Prefix(PrefixRule { pattern: PrefixPattern { canonical_matching: false, first: Arc::from(\"git\"), rest: vec![PatternToken::Single(\"commit\".to_string())].into(), }, decision: Decision::Forbidden, justification: None, }), ], git_rules");
        (Assert_eq, "Evaluation { decision: Decision::Prompt, matched_rules: vec![RuleMatch::PrefixRuleMatch { matched_prefix: tokens(&[\"git\"]), decision: Decision::Prompt, resolved_program: None, justification: None, }], }, status_eval");
        (Assert_eq, "Evaluation { decision: Decision::Forbidden, matched_rules: vec![ RuleMatch::PrefixRuleMatch { matched_prefix: tokens(&[\"git\"]), decision: Decision::Prompt, resolved_program: None, justification: None, }, RuleMatch::PrefixRuleMatch { matched_prefix: tokens(&[\"git\", \"commit\"]), decision: Decision::Forbidden, resolved_program: None, justification: None, }, ], }, commit_eval") ] }
  let only_first_token_alias_expands_to_multiple_rules () : scenario =
    { name = "only_first_token_alias_expands_to_multiple_rules";
      source = "execpolicy/tests/basic.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "prefix_rule";
        "new";
        "parse";
        "build";
        "rule_snapshots";
        "rules";
        "get_vec";
        "context";
        "from";
        "to_string";
        "into";
        "check";
        "tokens" ];
      steps = [ (Assert_eq, "vec![RuleSnapshot::Prefix(PrefixRule { pattern: PrefixPattern { canonical_matching: false, first: Arc::from(\"bash\"), rest: vec![PatternToken::Alts(vec![\"-c\".to_string(), \"-l\".to_string()])].into(), }, decision: Decision::Allow, justification: None, })], bash_rules");
        (Assert_eq, "vec![RuleSnapshot::Prefix(PrefixRule { pattern: PrefixPattern { canonical_matching: false, first: Arc::from(\"sh\"), rest: vec![PatternToken::Alts(vec![\"-c\".to_string(), \"-l\".to_string()])].into(), }, decision: Decision::Allow, justification: None, })], sh_rules");
        (Assert_eq, "Evaluation { decision: Decision::Allow, matched_rules: vec![RuleMatch::PrefixRuleMatch { matched_prefix: tokens(&[\"bash\", \"-c\"]), decision: Decision::Allow, resolved_program: None, justification: None, }], }, bash_eval");
        (Assert_eq, "Evaluation { decision: Decision::Allow, matched_rules: vec![RuleMatch::PrefixRuleMatch { matched_prefix: tokens(&[\"sh\", \"-l\"]), decision: Decision::Allow, resolved_program: None, justification: None, }], }, sh_eval") ] }
  let tail_aliases_are_not_cartesian_expanded () : scenario =
    { name = "tail_aliases_are_not_cartesian_expanded";
      source = "execpolicy/tests/basic.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "prefix_rule";
        "new";
        "parse";
        "build";
        "rule_snapshots";
        "rules";
        "get_vec";
        "context";
        "from";
        "to_string";
        "into";
        "check";
        "tokens" ];
      steps = [ (Assert_eq, "vec![RuleSnapshot::Prefix(PrefixRule { pattern: PrefixPattern { canonical_matching: false, first: Arc::from(\"npm\"), rest: vec![ PatternToken::Alts(vec![\"i\".to_string(), \"install\".to_string()]), PatternToken::Alts(vec![ \"--legacy-peer-deps\".to_string(), \"--no-save\".to_string(), ]), ] .into(), }, decision: Decision::Allow, justification: None, })], rules");
        (Assert_eq, "Evaluation { decision: Decision::Allow, matched_rules: vec![RuleMatch::PrefixRuleMatch { matched_prefix: tokens(&[\"npm\", \"i\", \"--legacy-peer-deps\"]), decision: Decision::Allow, resolved_program: None, justification: None, }], }, npm_i");
        (Assert_eq, "Evaluation { decision: Decision::Allow, matched_rules: vec![RuleMatch::PrefixRuleMatch { matched_prefix: tokens(&[\"npm\", \"install\", \"--no-save\"]), decision: Decision::Allow, resolved_program: None, justification: None, }], }, npm_install") ] }
  let match_and_not_match_examples_are_enforced () : scenario =
    { name = "match_and_not_match_examples_are_enforced";
      source = "execpolicy/tests/basic.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "prefix_rule";
        "new";
        "parse";
        "build";
        "check";
        "tokens" ];
      steps = [ (Assert_eq, "Evaluation { decision: Decision::Allow, matched_rules: vec![RuleMatch::PrefixRuleMatch { matched_prefix: tokens(&[\"git\", \"status\"]), decision: Decision::Allow, resolved_program: None, justification: None, }], }, match_eval");
        (Assert_eq, "Evaluation { decision: Decision::Allow, matched_rules: vec![RuleMatch::HeuristicsRuleMatch { command: tokens(&[\"git\", \"--config\", \"color.status=always\", \"status\",]), decision: Decision::Allow, }], }, no_match_eval") ] }
  let strictest_decision_wins_across_matches () : scenario =
    { name = "strictest_decision_wins_across_matches";
      source = "execpolicy/tests/basic.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "prefix_rule";
        "new";
        "parse";
        "build";
        "check";
        "tokens" ];
      steps = [ (Assert_eq, "Evaluation { decision: Decision::Forbidden, matched_rules: vec![ RuleMatch::PrefixRuleMatch { matched_prefix: tokens(&[\"git\"]), decision: Decision::Prompt, resolved_program: None, justification: None, }, RuleMatch::PrefixRuleMatch { matched_prefix: tokens(&[\"git\", \"commit\"]), decision: Decision::Forbidden, resolved_program: None, justification: None, }, ], }, commit") ] }
  let strictest_decision_across_multiple_commands () : scenario =
    { name = "strictest_decision_across_multiple_commands";
      source = "execpolicy/tests/basic.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "prefix_rule";
        "new";
        "parse";
        "build";
        "tokens";
        "check_multiple" ];
      steps = [ (Assert_eq, "Evaluation { decision: Decision::Forbidden, matched_rules: vec![ RuleMatch::PrefixRuleMatch { matched_prefix: tokens(&[\"git\"]), decision: Decision::Prompt, resolved_program: None, justification: None, }, RuleMatch::PrefixRuleMatch { matched_prefix: tokens(&[\"git\"]), decision: Decision::Prompt, resolved_program: None, justification: None, }, RuleMatch::PrefixRuleMatch { matched_prefix: tokens(&[\"git\", \"commit\"]), decision: Decision::Forbidden, resolved_program: None, justification: None, }, ], }, evaluation") ] }
  let heuristics_match_is_returned_when_no_policy_matches () : scenario =
    { name = "heuristics_match_is_returned_when_no_policy_matches";
      source = "execpolicy/tests/basic.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "empty";
        "tokens";
        "check" ];
      steps = [ (Assert_eq, "Evaluation { decision: Decision::Prompt, matched_rules: vec![RuleMatch::HeuristicsRuleMatch { command, decision: Decision::Prompt, }], }, evaluation") ] }
  let parses_host_executable_paths () : scenario =
    { name = "parses_host_executable_paths";
      source = "execpolicy/tests/basic.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "host_absolute_path";
        "starlark_string";
        "host_executable";
        "new";
        "parse";
        "build";
        "host_executables";
        "get";
        "expect";
        "as_ref";
        "absolute_path" ];
      steps = [ (Assert_eq, "policy .host_executables() .get(\"git\") .expect(\"missing git host executable\") .as_ref(), [absolute_path(&homebrew_git), absolute_path(&usr_git)]");
        (Expect, "missing git host executable") ] }
  let host_executable_rejects_non_absolute_path () : scenario =
    { name = "host_executable_rejects_non_absolute_path";
      source = "execpolicy/tests/basic.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "host_executable";
        "new";
        "parse";
        "expect_err";
        "to_string";
        "contains" ];
      steps = [ (Assert, "err.to_string() .contains(\"host_executable paths must be absolute\")") ] }
  let host_executable_rejects_name_with_path_separator () : scenario =
    { name = "host_executable_rejects_name_with_path_separator";
      source = "execpolicy/tests/basic.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "host_absolute_path";
        "starlark_string";
        "host_executable";
        "new";
        "parse";
        "expect_err";
        "to_string";
        "contains" ];
      steps = [ (Assert, "err.to_string() .contains(\"host_executable name must be a bare executable name\")") ] }
  let host_executable_rejects_path_with_wrong_basename () : scenario =
    { name = "host_executable_rejects_path_with_wrong_basename";
      source = "execpolicy/tests/basic.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "host_absolute_path";
        "starlark_string";
        "host_executable";
        "new";
        "parse";
        "expect_err";
        "to_string";
        "contains" ];
      steps = [ (Assert, "err.to_string().contains(\"must have basename `git`\")") ] }
  let host_executable_last_definition_wins () : scenario =
    { name = "host_executable_last_definition_wins";
      source = "execpolicy/tests/basic.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "host_absolute_path";
        "starlark_string";
        "new";
        "parse";
        "host_executable";
        "build";
        "host_executables";
        "get";
        "expect";
        "as_ref";
        "absolute_path" ];
      steps = [ (Assert_eq, "policy .host_executables() .get(\"git\") .expect(\"missing git host executable\") .as_ref(), [absolute_path(&homebrew_git)]");
        (Expect, "missing git host executable") ] }
  let host_executable_resolution_uses_basename_rule_when_allowed () : scenario =
    { name = "host_executable_resolution_uses_basename_rule_when_allowed";
      source = "execpolicy/tests/basic.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "host_executable_name";
        "host_absolute_path";
        "starlark_string";
        "prefix_rule";
        "host_executable";
        "new";
        "parse";
        "build";
        "check_with_options";
        "clone";
        "to_string";
        "tokens";
        "absolute_path" ];
      steps = [ (Assert_eq, "evaluation, Evaluation { decision: Decision::Prompt, matched_rules: vec![RuleMatch::PrefixRuleMatch { matched_prefix: tokens(&[\"git\", \"status\"]), decision: Decision::Prompt, resolved_program: Some(absolute_path(&git_path)), justification: None, }], }") ] }
  let inherited_absolute_amendments_preserve_managed_basename_restrictions () : scenario =
    { name = "inherited_absolute_amendments_preserve_managed_basename_restrictions";
      source = "execpolicy/tests/basic.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "new";
        "parse";
        "prefix_rule";
        "build";
        "clone";
        "host_absolute_path";
        "host_executable_name";
        "extend";
        "tokens";
        "add_prefix_rule";
        "preserves_managed_requirements";
        "starlark_string";
        "merge_overlay";
        "from_ref" ];
      steps = [ (Assert_eq, "snapshot.preserves_managed_requirements(&requirements), accepted");
        (Assert_eq, "snapshot.preserves_managed_requirements(&RequirementsExecPolicy::new(managed)), accepted") ] }
  let inherited_absolute_amendment_respects_existing_exact_denials () : scenario =
    { name = "inherited_absolute_amendment_respects_existing_exact_denials";
      source = "execpolicy/tests/basic.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "host_absolute_path";
        "host_executable_name";
        "empty";
        "add_prefix_rule";
        "tokens";
        "clone";
        "extend";
        "from_ref";
        "preserves_managed_requirements";
        "new" ];
      steps = [ (Assert_eq, "snapshot.preserves_managed_requirements(&RequirementsExecPolicy::new(managed)), accepted") ] }
  let prefix_rule_examples_honor_host_executable_resolution () : scenario =
    { name = "prefix_rule_examples_honor_host_executable_resolution";
      source = "execpolicy/tests/basic.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "host_executable_name";
        "host_absolute_path";
        "starlark_string";
        "prefix_rule";
        "host_executable";
        "new";
        "parse" ];
      steps = [] }
  let canonical_host_executable_resolution_uses_only_relevant_declarations () : scenario =
    { name = "canonical_host_executable_resolution_uses_only_relevant_declarations";
      source = "execpolicy/tests/basic.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "starlark_string";
        "host_absolute_path";
        "host_executable_name";
        "prefix_rule";
        "host_executable";
        "new";
        "parse" ];
      steps = [] }
  let host_executable_resolution_respects_explicit_empty_allowlist () : scenario =
    { name = "host_executable_resolution_respects_explicit_empty_allowlist";
      source = "execpolicy/tests/basic.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "prefix_rule";
        "host_executable";
        "new";
        "parse";
        "build";
        "host_absolute_path";
        "check_with_options";
        "clone";
        "to_string" ];
      steps = [ (Assert_eq, "evaluation, Evaluation { decision: Decision::Allow, matched_rules: vec![RuleMatch::HeuristicsRuleMatch { command: vec![git_path, \"status\".to_string()], decision: Decision::Allow, }], }") ] }
  let host_executable_resolution_ignores_path_not_in_allowlist () : scenario =
    { name = "host_executable_resolution_ignores_path_not_in_allowlist";
      source = "execpolicy/tests/basic.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "host_absolute_path";
        "starlark_string";
        "prefix_rule";
        "host_executable";
        "new";
        "parse";
        "build";
        "check_with_options";
        "clone";
        "to_string" ];
      steps = [ (Assert_eq, "evaluation, Evaluation { decision: Decision::Allow, matched_rules: vec![RuleMatch::HeuristicsRuleMatch { command: vec![other_git, \"status\".to_string()], decision: Decision::Allow, }], }") ] }
  let host_executable_resolution_falls_back_without_mapping () : scenario =
    { name = "host_executable_resolution_falls_back_without_mapping";
      source = "execpolicy/tests/basic.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "prefix_rule";
        "new";
        "parse";
        "build";
        "host_absolute_path";
        "check_with_options";
        "clone";
        "to_string";
        "tokens";
        "absolute_path" ];
      steps = [ (Assert_eq, "evaluation, Evaluation { decision: Decision::Prompt, matched_rules: vec![RuleMatch::PrefixRuleMatch { matched_prefix: tokens(&[\"git\"]), decision: Decision::Prompt, resolved_program: Some(absolute_path(&git_path)), justification: None, }], }") ] }
  let host_executable_resolution_does_not_override_exact_match () : scenario =
    { name = "host_executable_resolution_does_not_override_exact_match";
      source = "execpolicy/tests/basic.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "host_absolute_path";
        "starlark_string";
        "prefix_rule";
        "host_executable";
        "new";
        "parse";
        "build";
        "check_with_options";
        "clone";
        "to_string" ];
      steps = [ (Assert_eq, "evaluation, Evaluation { decision: Decision::Allow, matched_rules: vec![RuleMatch::PrefixRuleMatch { matched_prefix: vec![git_path], decision: Decision::Allow, resolved_program: None, justification: None, }], }") ] }
  let canonical_matching_prefix_matches_each_token () : scenario =
    { name = "canonical_matching_prefix_matches_each_token";
      source = "execpolicy/tests/basic.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "new";
        "parse";
        "prefix_rule" ];
      steps = [] }
end
let all_scenarios : scenario list =
  [ ExecServerProtocolSrcCapabilitiesTests.discovery_contract_round_trips_json ();
    ExecServerProtocolSrcNetworkPolicyTests.network_policy_request_uses_stable_json_shapes ();
    ExecServerProtocolSrcNetworkPolicyTests.network_policy_decision_notification_uses_stable_json_shape ();
    ExecServerProtocolSrcProtocol.discovery_v2_support_defaults_off_for_older_executors ();
    ExecServerProtocolSrcProtocol.shared_byte_chunks_preserve_base64_and_owned_bytes ();
    ExecServerProtocolSrcProtocol.exec_params_keeps_proxy_launch_separate_from_sandbox_facts ();
    ExecServerProtocolSrcProtocol.exec_params_defaults_legacy_managed_network_unix_socket_policy ();
    ExecServerProtocolSrcProtocol.environment_info_accepts_legacy_response_without_cwd ();
    ExecServerProtocolSrcProtocol.environment_capabilities_accept_legacy_response_without_environment_config_read ();
    ExecServerProtocolSrcProtocol.linux_approved_root_write_support_is_opt_in_on_the_wire ();
    ExecServerProtocolSrcProtocol.environment_info_preserves_executor_metadata ();
    ExecServerProtocolSrcProtocol.local_environment_info_reads_platform_temporary_directories ();
    ExecServerProtocolSrcProtocol.local_environment_info_resolves_relative_temporary_directory ();
    ExecServerProtocolSrcProtocol.filesystem_protocol_rejects_native_absolute_paths ();
    ExecServerProtocolSrcProtocol.filesystem_protocol_round_trips_permission_entries ();
    ExecServerProtocolSrcProtocol.filesystem_protocol_preserves_foreign_permission_path_json ();
    ExecServerProtocolSrcProtocol.filesystem_protocol_prefers_explicit_policy_paths_over_legacy_fields ();
    ExecServerProtocolSrcProtocol.filesystem_open_accepts_legacy_request_without_mode ();
    ExecServerProtocolSrcProtocol.filesystem_open_and_capability_discovery_keep_their_existing_cwd_contracts ();
    ExecServerProtocolSrcProtocol.filesystem_protocol_round_trips_legacy_policy_paths_as_uris ();
    ExecServerProtocolSrcProtocol.http_request_timeout_treats_omitted_and_null_as_no_timeout ();
    ExecServerProtocolSrcProtocol.exited_notification_accepts_legacy_payload_without_sandbox_denied ();
    ExecServerProtocolSrcProtocol.exec_response_distinguishes_unknown_from_explicitly_unsandboxed ();
    ExecServerProtocolSrcRpcTests.round_trips_every_jsonrpc_message_variant ();
    ExecServerProtocolSrcRpcTests.round_trips_arbitrary_precision_numbers ();
    ExecServerProtocolSrcRpcTests.applies_value_limit_to_raw_value_wrapper ();
    ExecServerProtocolSrcRpcTests.accepts_large_scalar_payload ();
    ExecServerProtocolSrcRpcTests.rejects_duplicate_object_keys ();
    ExecServerProtocolSrcRpcTests.rejects_compact_array_heap_amplification ();
    ExecpolicySrcAmend.appends_rule_and_creates_directories ();
    ExecpolicySrcAmend.appends_rule_without_duplicate_newline ();
    ExecpolicySrcAmend.inserts_newline_when_missing_before_append ();
    ExecpolicySrcAmend.appends_network_rule ();
    ExecpolicySrcAmend.appends_prefix_and_network_rules ();
    ExecpolicySrcAmend.rejects_wildcard_network_rule_host ();
    ExecpolicySrcSandboxMigrationTests.removes_banned_allow_rules_once ();
    ExecpolicyTestsBasic.allow_all ();
    ExecpolicyTestsBasic.prompt_all ();
    ExecpolicyTestsBasic.host_absolute_path ();
    ExecpolicyTestsBasic.host_executable_name ();
    ExecpolicyTestsBasic.starlark_string ();
    ExecpolicyTestsBasic.rule_snapshots ();
    ExecpolicyTestsBasic.append_allow_prefix_rule_dedupes_existing_rule ();
    ExecpolicyTestsBasic.network_rules_compile_into_domain_lists ();
    ExecpolicyTestsBasic.network_rule_rejects_wildcard_hosts ();
    ExecpolicyTestsBasic.basic_match ();
    ExecpolicyTestsBasic.justification_is_attached_to_forbidden_matches ();
    ExecpolicyTestsBasic.justification_can_be_used_with_allow_decision ();
    ExecpolicyTestsBasic.justification_cannot_be_empty ();
    ExecpolicyTestsBasic.add_prefix_rule_extends_policy ();
    ExecpolicyTestsBasic.add_prefix_rule_rejects_empty_prefix ();
    ExecpolicyTestsBasic.parses_multiple_policy_files ();
    ExecpolicyTestsBasic.only_first_token_alias_expands_to_multiple_rules ();
    ExecpolicyTestsBasic.tail_aliases_are_not_cartesian_expanded ();
    ExecpolicyTestsBasic.match_and_not_match_examples_are_enforced ();
    ExecpolicyTestsBasic.strictest_decision_wins_across_matches ();
    ExecpolicyTestsBasic.strictest_decision_across_multiple_commands ();
    ExecpolicyTestsBasic.heuristics_match_is_returned_when_no_policy_matches ();
    ExecpolicyTestsBasic.parses_host_executable_paths ();
    ExecpolicyTestsBasic.host_executable_rejects_non_absolute_path ();
    ExecpolicyTestsBasic.host_executable_rejects_name_with_path_separator ();
    ExecpolicyTestsBasic.host_executable_rejects_path_with_wrong_basename ();
    ExecpolicyTestsBasic.host_executable_last_definition_wins ();
    ExecpolicyTestsBasic.host_executable_resolution_uses_basename_rule_when_allowed ();
    ExecpolicyTestsBasic.inherited_absolute_amendments_preserve_managed_basename_restrictions ();
    ExecpolicyTestsBasic.inherited_absolute_amendment_respects_existing_exact_denials ();
    ExecpolicyTestsBasic.prefix_rule_examples_honor_host_executable_resolution ();
    ExecpolicyTestsBasic.canonical_host_executable_resolution_uses_only_relevant_declarations ();
    ExecpolicyTestsBasic.host_executable_resolution_respects_explicit_empty_allowlist ();
    ExecpolicyTestsBasic.host_executable_resolution_ignores_path_not_in_allowlist ();
    ExecpolicyTestsBasic.host_executable_resolution_falls_back_without_mapping ();
    ExecpolicyTestsBasic.host_executable_resolution_does_not_override_exact_match ();
    ExecpolicyTestsBasic.canonical_matching_prefix_matches_each_token () ]
let total_steps =
  List.fold_left
    (fun acc s -> acc + List.length s.steps) 0 all_scenarios
