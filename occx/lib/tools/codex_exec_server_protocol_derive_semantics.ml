(* Completeness deepening round 22 (2026-12-25, tools
   line): named/fn/non-fn/impl/module-declaration/
   re-export layers are closed, so this round opens
   the derive layer -- every #[derive(...)] and
   #[cfg_attr(..., derive(...))] attribute, the
   trait surface each owning-crate type declares.
   Masked census over the 18 owning crates (upstream
   52baeae; string/comment/char-literal masked)
   finds 823 derive declarations (813 direct, 10
   cfg_attr(test, ...); 276 source files; 2,492
   trait slots over 19 distinct trait paths;
   owners 603 struct / 220 enum; Clone 526, Debug
   523, PartialEq 368, Eq 277, Deserialize 254,
   Serialize 203, Default 148, Copy 142), every one
   a single line at line start (after indent), so
   the denominator has no inline remainder.  This
   module bodies the exec-server-protocol share (116
   occurrences) semantic 1:1: each declaration is
   a real binding returning its source, attribute
   header verbatim, cfg condition ("" when direct),
   ordered trait paths, owner kind and owner
   declaration header verbatim (whitespace
   collapsed).  Nine identical (source, header,
   owner) triples in multi_agents_tests.rs are
   bodied as nine bindings.  Host effects stay
   with the caller via [run]'s check callback.
   ococ overlap: ococ has no derive surface;
   registered only, no replacement.  Private [use]
   imports and sibling attributes (serde/cfg) are
   later layers and are not claimed here. *)

type derive_decl = {
  source : string; header : string;
  condition : string; traits : string list;
  owner_kind : string; owner : string; }
let bodied_occurrences = 116
let run ~check decl = check decl
let count_kind kind decls =
  List.length (List.filter (fun d -> d.owner_kind = kind) decls)
let has_trait trait decl = List.mem trait decl.traits
let count_trait trait decls =
  List.length (List.filter (has_trait trait) decls)
let conditional decls =
  List.filter (fun d -> d.condition <> "") decls
let total_traits_of decls =
  List.fold_left (fun acc d -> acc + List.length d.traits) 0 decls
let owner_name decl =
  let o = decl.owner in
  let rec find kw i =
    let k = String.length kw in
    if i + k > String.length o then None
    else if String.sub o i k = kw then Some (i + k)
    else find kw (i + 1)
  in
  let start =
    match find "struct " 0 with
    | Some i -> i
    | None -> (match find "enum " 0 with Some i -> i | None -> 0)
  in
  let rec stop i =
    if i >= String.length o then i
    else
      match o.[i] with
      | ' ' | '<' | '(' | '{' | ';' -> i
      | _ -> stop (i + 1)
  in
  String.sub o start (stop start - start)
let find_owner name decls =
  List.filter (fun d -> owner_name d = name) decls


module ExecServerProtocolSrcCapabilities = struct
  let derive_executor_capability_discovery_v2_snapshot () : derive_decl =
    { source = "exec-server-protocol/src/capabilities.rs";
      header = "#[derive(Clone, Debug, PartialEq, Eq)]"; condition = "";
      traits = ["Clone"; "Debug"; "PartialEq"; "Eq"]; owner_kind = "struct";
      owner = "pub struct ExecutorCapabilityDiscoveryV2Snapshot {" }
  let derive_discover_v2_capabilities_request () : derive_decl =
    { source = "exec-server-protocol/src/capabilities.rs";
      header = "#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]"; condition = "";
      traits = ["Debug"; "Clone"; "PartialEq"; "Eq"; "Serialize"; "Deserialize"]; owner_kind = "struct";
      owner = "pub struct DiscoverV2CapabilitiesRequest {" }
  let derive_discover_v2_capabilities_response () : derive_decl =
    { source = "exec-server-protocol/src/capabilities.rs";
      header = "#[derive(Debug, Clone, Default, PartialEq, Eq, Serialize, Deserialize)]"; condition = "";
      traits = ["Debug"; "Clone"; "Default"; "PartialEq"; "Eq"; "Serialize"; "Deserialize"]; owner_kind = "struct";
      owner = "pub struct DiscoverV2CapabilitiesResponse {" }
  let derive_executor_plugin () : derive_decl =
    { source = "exec-server-protocol/src/capabilities.rs";
      header = "#[derive(Clone, PartialEq, Eq, Serialize, Deserialize)]"; condition = "";
      traits = ["Clone"; "PartialEq"; "Eq"; "Serialize"; "Deserialize"]; owner_kind = "struct";
      owner = "pub struct ExecutorPlugin {" }
  let derive_skill_discovery_root () : derive_decl =
    { source = "exec-server-protocol/src/capabilities.rs";
      header = "#[derive(Clone, Debug, PartialEq, Eq, Serialize, Deserialize)]"; condition = "";
      traits = ["Clone"; "Debug"; "PartialEq"; "Eq"; "Serialize"; "Deserialize"]; owner_kind = "struct";
      owner = "pub struct SkillDiscoveryRoot {" }
  let derive_executor_skill () : derive_decl =
    { source = "exec-server-protocol/src/capabilities.rs";
      header = "#[derive(Clone, PartialEq, Eq, Serialize, Deserialize)]"; condition = "";
      traits = ["Clone"; "PartialEq"; "Eq"; "Serialize"; "Deserialize"]; owner_kind = "struct";
      owner = "pub struct ExecutorSkill {" }
  let all = [
    derive_executor_capability_discovery_v2_snapshot (); derive_discover_v2_capabilities_request (); derive_discover_v2_capabilities_response (); derive_executor_plugin ();
    derive_skill_discovery_root (); derive_executor_skill ();
  ]
end

module ExecServerProtocolSrcEnvironmentConfig = struct
  let derive_environment_config_read_params () : derive_decl =
    { source = "exec-server-protocol/src/environment_config.rs";
      header = "#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]"; condition = "";
      traits = ["Debug"; "Clone"; "PartialEq"; "Eq"; "Serialize"; "Deserialize"]; owner_kind = "struct";
      owner = "pub struct EnvironmentConfigReadParams {" }
  let derive_environment_config_read_response () : derive_decl =
    { source = "exec-server-protocol/src/environment_config.rs";
      header = "#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]"; condition = "";
      traits = ["Debug"; "Clone"; "PartialEq"; "Eq"; "Serialize"; "Deserialize"]; owner_kind = "struct";
      owner = "pub struct EnvironmentConfigReadResponse {" }
  let derive_environment_config_layer_stack () : derive_decl =
    { source = "exec-server-protocol/src/environment_config.rs";
      header = "#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]"; condition = "";
      traits = ["Debug"; "Clone"; "PartialEq"; "Eq"; "Serialize"; "Deserialize"]; owner_kind = "struct";
      owner = "pub struct EnvironmentConfigLayerStack {" }
  let derive_environment_config_layer () : derive_decl =
    { source = "exec-server-protocol/src/environment_config.rs";
      header = "#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]"; condition = "";
      traits = ["Debug"; "Clone"; "PartialEq"; "Eq"; "Serialize"; "Deserialize"]; owner_kind = "struct";
      owner = "pub struct EnvironmentConfigLayer {" }
  let all = [
    derive_environment_config_read_params (); derive_environment_config_read_response (); derive_environment_config_layer_stack (); derive_environment_config_layer ();
  ]
end

module ExecServerProtocolSrcNetworkPolicy = struct
  let derive_network_policy_request_params () : derive_decl =
    { source = "exec-server-protocol/src/network_policy.rs";
      header = "#[derive(Debug, Clone, Serialize, Deserialize)]"; condition = "";
      traits = ["Debug"; "Clone"; "Serialize"; "Deserialize"]; owner_kind = "struct";
      owner = "pub struct NetworkPolicyRequestParams {" }
  let derive_exec_server_network_policy_request () : derive_decl =
    { source = "exec-server-protocol/src/network_policy.rs";
      header = "#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]"; condition = "";
      traits = ["Debug"; "Clone"; "PartialEq"; "Eq"; "Serialize"; "Deserialize"]; owner_kind = "struct";
      owner = "pub struct ExecServerNetworkPolicyRequest {" }
  let derive_network_policy_decision_notification () : derive_decl =
    { source = "exec-server-protocol/src/network_policy.rs";
      header = "#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]"; condition = "";
      traits = ["Debug"; "Clone"; "PartialEq"; "Eq"; "Serialize"; "Deserialize"]; owner_kind = "struct";
      owner = "pub struct NetworkPolicyDecisionNotification {" }
  let derive_exec_server_network_protocol () : derive_decl =
    { source = "exec-server-protocol/src/network_policy.rs";
      header = "#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize, Deserialize)]"; condition = "";
      traits = ["Debug"; "Clone"; "Copy"; "PartialEq"; "Eq"; "Serialize"; "Deserialize"]; owner_kind = "enum";
      owner = "pub enum ExecServerNetworkProtocol {" }
  let derive_network_policy_request_response () : derive_decl =
    { source = "exec-server-protocol/src/network_policy.rs";
      header = "#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]"; condition = "";
      traits = ["Debug"; "Clone"; "PartialEq"; "Eq"; "Serialize"; "Deserialize"]; owner_kind = "struct";
      owner = "pub struct NetworkPolicyRequestResponse {" }
  let derive_exec_server_network_policy_decision () : derive_decl =
    { source = "exec-server-protocol/src/network_policy.rs";
      header = "#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]"; condition = "";
      traits = ["Debug"; "Clone"; "PartialEq"; "Eq"; "Serialize"; "Deserialize"]; owner_kind = "enum";
      owner = "pub enum ExecServerNetworkPolicyDecision {" }
  let all = [
    derive_network_policy_request_params (); derive_exec_server_network_policy_request (); derive_network_policy_decision_notification (); derive_exec_server_network_protocol ();
    derive_network_policy_request_response (); derive_exec_server_network_policy_decision ();
  ]
end

module ExecServerProtocolSrcProcessId = struct
  let derive_process_id () : derive_decl =
    { source = "exec-server-protocol/src/process_id.rs";
      header = "#[derive(Debug, Clone, PartialEq, Eq, Hash, PartialOrd, Ord, Serialize, Deserialize)]"; condition = "";
      traits = ["Debug"; "Clone"; "PartialEq"; "Eq"; "Hash"; "PartialOrd"; "Ord"; "Serialize"; "Deserialize"]; owner_kind = "struct";
      owner = "pub struct ProcessId(String);" }
  let all = [
    derive_process_id ();
  ]
end

module ExecServerProtocolSrcProtocol = struct
  let derive_plugin_reconcile_params () : derive_decl =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[derive(Debug, Clone, Default, PartialEq, Eq, Serialize, Deserialize)]"; condition = "";
      traits = ["Debug"; "Clone"; "Default"; "PartialEq"; "Eq"; "Serialize"; "Deserialize"]; owner_kind = "struct";
      owner = "pub struct PluginReconcileParams {}" }
  let derive_plugin_reconcile_response () : derive_decl =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[derive(Debug, Clone, Default, PartialEq, Eq, Serialize, Deserialize)]"; condition = "";
      traits = ["Debug"; "Clone"; "Default"; "PartialEq"; "Eq"; "Serialize"; "Deserialize"]; owner_kind = "struct";
      owner = "pub struct PluginReconcileResponse {" }
  let derive_byte_chunk () : derive_decl =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]"; condition = "";
      traits = ["Debug"; "Clone"; "PartialEq"; "Eq"; "Serialize"; "Deserialize"]; owner_kind = "struct";
      owner = "pub struct ByteChunk(#[serde(with = \"base64_bytes\")] pub Arc<Vec<u8>>);" }
  let derive_initialize_params () : derive_decl =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]"; condition = "";
      traits = ["Debug"; "Clone"; "PartialEq"; "Eq"; "Serialize"; "Deserialize"]; owner_kind = "struct";
      owner = "pub struct InitializeParams {" }
  let derive_initialize_response () : derive_decl =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]"; condition = "";
      traits = ["Debug"; "Clone"; "PartialEq"; "Eq"; "Serialize"; "Deserialize"]; owner_kind = "struct";
      owner = "pub struct InitializeResponse {" }
  let derive_environment_info () : derive_decl =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]"; condition = "";
      traits = ["Debug"; "Clone"; "PartialEq"; "Eq"; "Serialize"; "Deserialize"]; owner_kind = "struct";
      owner = "pub struct EnvironmentInfo {" }
  let derive_environment_capabilities () : derive_decl =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[derive(Debug, Clone, Default, PartialEq, Eq, Serialize, Deserialize)]"; condition = "";
      traits = ["Debug"; "Clone"; "Default"; "PartialEq"; "Eq"; "Serialize"; "Deserialize"]; owner_kind = "struct";
      owner = "pub struct EnvironmentCapabilities {" }
  let derive_network_proxy_capabilities () : derive_decl =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[derive(Debug, Clone, Default, PartialEq, Eq)]"; condition = "";
      traits = ["Debug"; "Clone"; "Default"; "PartialEq"; "Eq"]; owner_kind = "struct";
      owner = "pub struct NetworkProxyCapabilities {" }
  let derive_environment_status () : derive_decl =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]"; condition = "";
      traits = ["Debug"; "Clone"; "PartialEq"; "Eq"; "Serialize"; "Deserialize"]; owner_kind = "struct";
      owner = "pub struct EnvironmentStatus {" }
  let derive_environment_status_kind () : derive_decl =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize, Deserialize)]"; condition = "";
      traits = ["Debug"; "Clone"; "Copy"; "PartialEq"; "Eq"; "Serialize"; "Deserialize"]; owner_kind = "enum";
      owner = "pub enum EnvironmentStatusKind {" }
  let derive_shell_info () : derive_decl =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]"; condition = "";
      traits = ["Debug"; "Clone"; "PartialEq"; "Eq"; "Serialize"; "Deserialize"]; owner_kind = "struct";
      owner = "pub struct ShellInfo {" }
  let derive_exec_metadata () : derive_decl =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[derive(Debug, Clone, Default, PartialEq, Eq, Serialize, Deserialize)]"; condition = "";
      traits = ["Debug"; "Clone"; "Default"; "PartialEq"; "Eq"; "Serialize"; "Deserialize"]; owner_kind = "struct";
      owner = "pub struct ExecMetadata {" }
  let derive_exec_params () : derive_decl =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]"; condition = "";
      traits = ["Debug"; "Clone"; "PartialEq"; "Eq"; "Serialize"; "Deserialize"]; owner_kind = "struct";
      owner = "pub struct ExecParams {" }
  let derive_wire_exec_params () : derive_decl =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[derive(Deserialize)]"; condition = "";
      traits = ["Deserialize"]; owner_kind = "struct";
      owner = "pub struct WireExecParams {" }
  let derive_exec_env_policy () : derive_decl =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]"; condition = "";
      traits = ["Debug"; "Clone"; "PartialEq"; "Eq"; "Serialize"; "Deserialize"]; owner_kind = "struct";
      owner = "pub struct ExecEnvPolicy {" }
  let derive_shell_snapshot_request () : derive_decl =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]"; condition = "";
      traits = ["Debug"; "Clone"; "PartialEq"; "Eq"; "Serialize"; "Deserialize"]; owner_kind = "struct";
      owner = "pub struct ShellSnapshotRequest {" }
  let derive_process_start_error_data () : derive_decl =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[derive(Debug, Serialize, Deserialize)]"; condition = "";
      traits = ["Debug"; "Serialize"; "Deserialize"]; owner_kind = "enum";
      owner = "pub enum ProcessStartErrorData {" }
  let derive_exec_response () : derive_decl =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]"; condition = "";
      traits = ["Debug"; "Clone"; "PartialEq"; "Eq"; "Serialize"; "Deserialize"]; owner_kind = "struct";
      owner = "pub struct ExecResponse {" }
  let derive_process_sandbox_type () : derive_decl =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize, Deserialize)]"; condition = "";
      traits = ["Debug"; "Clone"; "Copy"; "PartialEq"; "Eq"; "Serialize"; "Deserialize"]; owner_kind = "enum";
      owner = "pub enum ProcessSandboxType {" }
  let derive_read_params () : derive_decl =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]"; condition = "";
      traits = ["Debug"; "Clone"; "PartialEq"; "Eq"; "Serialize"; "Deserialize"]; owner_kind = "struct";
      owner = "pub struct ReadParams {" }
  let derive_process_output_chunk () : derive_decl =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]"; condition = "";
      traits = ["Debug"; "Clone"; "PartialEq"; "Eq"; "Serialize"; "Deserialize"]; owner_kind = "struct";
      owner = "pub struct ProcessOutputChunk {" }
  let derive_read_response () : derive_decl =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]"; condition = "";
      traits = ["Debug"; "Clone"; "PartialEq"; "Eq"; "Serialize"; "Deserialize"]; owner_kind = "struct";
      owner = "pub struct ReadResponse {" }
  let derive_write_params () : derive_decl =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]"; condition = "";
      traits = ["Debug"; "Clone"; "PartialEq"; "Eq"; "Serialize"; "Deserialize"]; owner_kind = "struct";
      owner = "pub struct WriteParams {" }
  let derive_write_status () : derive_decl =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize, Deserialize)]"; condition = "";
      traits = ["Debug"; "Clone"; "Copy"; "PartialEq"; "Eq"; "Serialize"; "Deserialize"]; owner_kind = "enum";
      owner = "pub enum WriteStatus {" }
  let derive_write_response () : derive_decl =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]"; condition = "";
      traits = ["Debug"; "Clone"; "PartialEq"; "Eq"; "Serialize"; "Deserialize"]; owner_kind = "struct";
      owner = "pub struct WriteResponse {" }
  let derive_process_signal () : derive_decl =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize, Deserialize)]"; condition = "";
      traits = ["Debug"; "Clone"; "Copy"; "PartialEq"; "Eq"; "Serialize"; "Deserialize"]; owner_kind = "enum";
      owner = "pub enum ProcessSignal {" }
  let derive_signal_params () : derive_decl =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]"; condition = "";
      traits = ["Debug"; "Clone"; "PartialEq"; "Eq"; "Serialize"; "Deserialize"]; owner_kind = "struct";
      owner = "pub struct SignalParams {" }
  let derive_signal_response () : derive_decl =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]"; condition = "";
      traits = ["Debug"; "Clone"; "PartialEq"; "Eq"; "Serialize"; "Deserialize"]; owner_kind = "struct";
      owner = "pub struct SignalResponse {}" }
  let derive_terminate_params () : derive_decl =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]"; condition = "";
      traits = ["Debug"; "Clone"; "PartialEq"; "Eq"; "Serialize"; "Deserialize"]; owner_kind = "struct";
      owner = "pub struct TerminateParams {" }
  let derive_terminate_response () : derive_decl =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]"; condition = "";
      traits = ["Debug"; "Clone"; "PartialEq"; "Eq"; "Serialize"; "Deserialize"]; owner_kind = "struct";
      owner = "pub struct TerminateResponse {" }
  let derive_fs_read_file_params () : derive_decl =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]"; condition = "";
      traits = ["Debug"; "Clone"; "PartialEq"; "Eq"; "Serialize"; "Deserialize"]; owner_kind = "struct";
      owner = "pub struct FsReadFileParams {" }
  let derive_wire_fs_read_file_params () : derive_decl =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[derive(Serialize, Deserialize)]"; condition = "";
      traits = ["Serialize"; "Deserialize"]; owner_kind = "struct";
      owner = "pub struct WireFsReadFileParams {" }
  let derive_fs_read_file_response () : derive_decl =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]"; condition = "";
      traits = ["Debug"; "Clone"; "PartialEq"; "Eq"; "Serialize"; "Deserialize"]; owner_kind = "struct";
      owner = "pub struct FsReadFileResponse {" }
  let derive_fs_open_mode () : derive_decl =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[derive(Debug, Clone, Copy, Default, PartialEq, Eq, Serialize, Deserialize)]"; condition = "";
      traits = ["Debug"; "Clone"; "Copy"; "Default"; "PartialEq"; "Eq"; "Serialize"; "Deserialize"]; owner_kind = "enum";
      owner = "pub enum FsOpenMode {" }
  let derive_fs_open_params () : derive_decl =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]"; condition = "";
      traits = ["Debug"; "Clone"; "PartialEq"; "Eq"; "Serialize"; "Deserialize"]; owner_kind = "struct";
      owner = "pub struct FsOpenParams {" }
  let derive_wire_fs_open_params () : derive_decl =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[derive(Serialize, Deserialize)]"; condition = "";
      traits = ["Serialize"; "Deserialize"]; owner_kind = "struct";
      owner = "pub struct WireFsOpenParams {" }
  let derive_fs_open_response () : derive_decl =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]"; condition = "";
      traits = ["Debug"; "Clone"; "PartialEq"; "Eq"; "Serialize"; "Deserialize"]; owner_kind = "struct";
      owner = "pub struct FsOpenResponse {" }
  let derive_fs_read_block_params () : derive_decl =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]"; condition = "";
      traits = ["Debug"; "Clone"; "PartialEq"; "Eq"; "Serialize"; "Deserialize"]; owner_kind = "struct";
      owner = "pub struct FsReadBlockParams {" }
  let derive_fs_read_block_response () : derive_decl =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]"; condition = "";
      traits = ["Debug"; "Clone"; "PartialEq"; "Eq"; "Serialize"; "Deserialize"]; owner_kind = "struct";
      owner = "pub struct FsReadBlockResponse {" }
  let derive_fs_write_block_params () : derive_decl =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]"; condition = "";
      traits = ["Debug"; "Clone"; "PartialEq"; "Eq"; "Serialize"; "Deserialize"]; owner_kind = "struct";
      owner = "pub struct FsWriteBlockParams {" }
  let derive_fs_write_block_response () : derive_decl =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]"; condition = "";
      traits = ["Debug"; "Clone"; "PartialEq"; "Eq"; "Serialize"; "Deserialize"]; owner_kind = "struct";
      owner = "pub struct FsWriteBlockResponse {}" }
  let derive_fs_close_params () : derive_decl =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]"; condition = "";
      traits = ["Debug"; "Clone"; "PartialEq"; "Eq"; "Serialize"; "Deserialize"]; owner_kind = "struct";
      owner = "pub struct FsCloseParams {" }
  let derive_fs_close_response () : derive_decl =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]"; condition = "";
      traits = ["Debug"; "Clone"; "PartialEq"; "Eq"; "Serialize"; "Deserialize"]; owner_kind = "struct";
      owner = "pub struct FsCloseResponse {}" }
  let derive_fs_write_file_params () : derive_decl =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]"; condition = "";
      traits = ["Debug"; "Clone"; "PartialEq"; "Eq"; "Serialize"; "Deserialize"]; owner_kind = "struct";
      owner = "pub struct FsWriteFileParams {" }
  let derive_wire_fs_write_file_params () : derive_decl =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[derive(Serialize, Deserialize)]"; condition = "";
      traits = ["Serialize"; "Deserialize"]; owner_kind = "struct";
      owner = "pub struct WireFsWriteFileParams {" }
  let derive_fs_write_file_response () : derive_decl =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]"; condition = "";
      traits = ["Debug"; "Clone"; "PartialEq"; "Eq"; "Serialize"; "Deserialize"]; owner_kind = "struct";
      owner = "pub struct FsWriteFileResponse {}" }
  let derive_fs_create_directory_params () : derive_decl =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]"; condition = "";
      traits = ["Debug"; "Clone"; "PartialEq"; "Eq"; "Serialize"; "Deserialize"]; owner_kind = "struct";
      owner = "pub struct FsCreateDirectoryParams {" }
  let derive_wire_fs_create_directory_params () : derive_decl =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[derive(Serialize, Deserialize)]"; condition = "";
      traits = ["Serialize"; "Deserialize"]; owner_kind = "struct";
      owner = "pub struct WireFsCreateDirectoryParams {" }
  let derive_fs_create_directory_response () : derive_decl =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]"; condition = "";
      traits = ["Debug"; "Clone"; "PartialEq"; "Eq"; "Serialize"; "Deserialize"]; owner_kind = "struct";
      owner = "pub struct FsCreateDirectoryResponse {}" }
  let derive_fs_get_metadata_params () : derive_decl =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]"; condition = "";
      traits = ["Debug"; "Clone"; "PartialEq"; "Eq"; "Serialize"; "Deserialize"]; owner_kind = "struct";
      owner = "pub struct FsGetMetadataParams {" }
  let derive_fs_get_metadata_batch_params () : derive_decl =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]"; condition = "";
      traits = ["Debug"; "Clone"; "PartialEq"; "Eq"; "Serialize"; "Deserialize"]; owner_kind = "struct";
      owner = "pub struct FsGetMetadataBatchParams {" }
  let derive_fs_get_metadata_batch_response () : derive_decl =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[derive(Debug, Clone, PartialEq, Serialize, Deserialize)]"; condition = "";
      traits = ["Debug"; "Clone"; "PartialEq"; "Serialize"; "Deserialize"]; owner_kind = "struct";
      owner = "pub struct FsGetMetadataBatchResponse {" }
  let derive_fs_watch_missing_params () : derive_decl =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[derive(Debug, Serialize, Deserialize)]"; condition = "";
      traits = ["Debug"; "Serialize"; "Deserialize"]; owner_kind = "struct";
      owner = "pub struct FsWatchMissingParams {" }
  let derive_fs_watch_missing_response () : derive_decl =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[derive(Debug, Serialize, Deserialize)]"; condition = "";
      traits = ["Debug"; "Serialize"; "Deserialize"]; owner_kind = "struct";
      owner = "pub struct FsWatchMissingResponse {" }
  let derive_fs_missing_changed_notification () : derive_decl =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[derive(Debug, Serialize, Deserialize)]"; condition = "";
      traits = ["Debug"; "Serialize"; "Deserialize"]; owner_kind = "struct";
      owner = "pub struct FsMissingChangedNotification {" }
  let derive_wire_fs_get_metadata_params () : derive_decl =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[derive(Serialize, Deserialize)]"; condition = "";
      traits = ["Serialize"; "Deserialize"]; owner_kind = "struct";
      owner = "pub struct WireFsGetMetadataParams {" }
  let derive_fs_get_metadata_response () : derive_decl =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]"; condition = "";
      traits = ["Debug"; "Clone"; "PartialEq"; "Eq"; "Serialize"; "Deserialize"]; owner_kind = "struct";
      owner = "pub struct FsGetMetadataResponse {" }
  let derive_fs_canonicalize_params () : derive_decl =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]"; condition = "";
      traits = ["Debug"; "Clone"; "PartialEq"; "Eq"; "Serialize"; "Deserialize"]; owner_kind = "struct";
      owner = "pub struct FsCanonicalizeParams {" }
  let derive_wire_fs_canonicalize_params () : derive_decl =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[derive(Serialize, Deserialize)]"; condition = "";
      traits = ["Serialize"; "Deserialize"]; owner_kind = "struct";
      owner = "pub struct WireFsCanonicalizeParams {" }
  let derive_fs_canonicalize_response () : derive_decl =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]"; condition = "";
      traits = ["Debug"; "Clone"; "PartialEq"; "Eq"; "Serialize"; "Deserialize"]; owner_kind = "struct";
      owner = "pub struct FsCanonicalizeResponse {" }
  let derive_fs_read_directory_params () : derive_decl =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]"; condition = "";
      traits = ["Debug"; "Clone"; "PartialEq"; "Eq"; "Serialize"; "Deserialize"]; owner_kind = "struct";
      owner = "pub struct FsReadDirectoryParams {" }
  let derive_wire_fs_read_directory_params () : derive_decl =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[derive(Serialize, Deserialize)]"; condition = "";
      traits = ["Serialize"; "Deserialize"]; owner_kind = "struct";
      owner = "pub struct WireFsReadDirectoryParams {" }
  let derive_fs_read_directory_entry () : derive_decl =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]"; condition = "";
      traits = ["Debug"; "Clone"; "PartialEq"; "Eq"; "Serialize"; "Deserialize"]; owner_kind = "struct";
      owner = "pub struct FsReadDirectoryEntry {" }
  let derive_fs_read_directory_response () : derive_decl =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]"; condition = "";
      traits = ["Debug"; "Clone"; "PartialEq"; "Eq"; "Serialize"; "Deserialize"]; owner_kind = "struct";
      owner = "pub struct FsReadDirectoryResponse {" }
  let derive_fs_walk_params () : derive_decl =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]"; condition = "";
      traits = ["Debug"; "Clone"; "PartialEq"; "Eq"; "Serialize"; "Deserialize"]; owner_kind = "struct";
      owner = "pub struct FsWalkParams {" }
  let derive_wire_fs_walk_params () : derive_decl =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[derive(Serialize, Deserialize)]"; condition = "";
      traits = ["Serialize"; "Deserialize"]; owner_kind = "struct";
      owner = "pub struct WireFsWalkParams {" }
  let derive_fs_remove_params () : derive_decl =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]"; condition = "";
      traits = ["Debug"; "Clone"; "PartialEq"; "Eq"; "Serialize"; "Deserialize"]; owner_kind = "struct";
      owner = "pub struct FsRemoveParams {" }
  let derive_wire_fs_remove_params () : derive_decl =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[derive(Serialize, Deserialize)]"; condition = "";
      traits = ["Serialize"; "Deserialize"]; owner_kind = "struct";
      owner = "pub struct WireFsRemoveParams {" }
  let derive_fs_remove_response () : derive_decl =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]"; condition = "";
      traits = ["Debug"; "Clone"; "PartialEq"; "Eq"; "Serialize"; "Deserialize"]; owner_kind = "struct";
      owner = "pub struct FsRemoveResponse {}" }
  let derive_fs_copy_params () : derive_decl =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]"; condition = "";
      traits = ["Debug"; "Clone"; "PartialEq"; "Eq"; "Serialize"; "Deserialize"]; owner_kind = "struct";
      owner = "pub struct FsCopyParams {" }
  let derive_wire_fs_copy_params () : derive_decl =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[derive(Serialize, Deserialize)]"; condition = "";
      traits = ["Serialize"; "Deserialize"]; owner_kind = "struct";
      owner = "pub struct WireFsCopyParams {" }
  let derive_fs_copy_response () : derive_decl =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]"; condition = "";
      traits = ["Debug"; "Clone"; "PartialEq"; "Eq"; "Serialize"; "Deserialize"]; owner_kind = "struct";
      owner = "pub struct FsCopyResponse {}" }
  let derive_capability_roots_discover_params () : derive_decl =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]"; condition = "";
      traits = ["Debug"; "Clone"; "PartialEq"; "Eq"; "Serialize"; "Deserialize"]; owner_kind = "struct";
      owner = "pub struct CapabilityRootsDiscoverParams {" }
  let derive_wire_capability_roots_discover_params () : derive_decl =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[derive(Deserialize)]"; condition = "";
      traits = ["Deserialize"]; owner_kind = "struct";
      owner = "pub struct WireCapabilityRootsDiscoverParams {" }
  let derive_capability_root_discover_request () : derive_decl =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]"; condition = "";
      traits = ["Debug"; "Clone"; "PartialEq"; "Eq"; "Serialize"; "Deserialize"]; owner_kind = "struct";
      owner = "pub struct CapabilityRootDiscoverRequest {" }
  let derive_wire_capability_root_discover_request () : derive_decl =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[derive(Deserialize)]"; condition = "";
      traits = ["Deserialize"]; owner_kind = "struct";
      owner = "pub struct WireCapabilityRootDiscoverRequest {" }
  let derive_capability_roots_discover_response () : derive_decl =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]"; condition = "";
      traits = ["Debug"; "Clone"; "PartialEq"; "Eq"; "Serialize"; "Deserialize"]; owner_kind = "struct";
      owner = "pub struct CapabilityRootsDiscoverResponse {" }
  let derive_capability_text_file () : derive_decl =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]"; condition = "";
      traits = ["Debug"; "Clone"; "PartialEq"; "Eq"; "Serialize"; "Deserialize"]; owner_kind = "struct";
      owner = "pub struct CapabilityTextFile {" }
  let derive_discovered_plugin_files () : derive_decl =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]"; condition = "";
      traits = ["Debug"; "Clone"; "PartialEq"; "Eq"; "Serialize"; "Deserialize"]; owner_kind = "struct";
      owner = "pub struct DiscoveredPluginFiles {" }
  let derive_discovered_skill_files () : derive_decl =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]"; condition = "";
      traits = ["Debug"; "Clone"; "PartialEq"; "Eq"; "Serialize"; "Deserialize"]; owner_kind = "struct";
      owner = "pub struct DiscoveredSkillFiles {" }
  let derive_capability_root_discovery () : derive_decl =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]"; condition = "";
      traits = ["Debug"; "Clone"; "PartialEq"; "Eq"; "Serialize"; "Deserialize"]; owner_kind = "struct";
      owner = "pub struct CapabilityRootDiscovery {" }
  let derive_executor_capability_discovery_snapshot () : derive_decl =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[derive(Clone, Debug)]"; condition = "";
      traits = ["Clone"; "Debug"]; owner_kind = "struct";
      owner = "pub struct ExecutorCapabilityDiscoverySnapshot {" }
  let derive_executor_capability_discovery_snapshot_entry () : derive_decl =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[derive(Clone, Debug)]"; condition = "";
      traits = ["Clone"; "Debug"]; owner_kind = "struct";
      owner = "pub struct ExecutorCapabilityDiscoverySnapshotEntry {" }
  let derive_http_header () : derive_decl =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]"; condition = "";
      traits = ["Debug"; "Clone"; "PartialEq"; "Eq"; "Serialize"; "Deserialize"]; owner_kind = "struct";
      owner = "pub struct HttpHeader {" }
  let derive_http_redirect_policy () : derive_decl =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[derive(Debug, Clone, Copy, Default, PartialEq, Eq, Serialize, Deserialize)]"; condition = "";
      traits = ["Debug"; "Clone"; "Copy"; "Default"; "PartialEq"; "Eq"; "Serialize"; "Deserialize"]; owner_kind = "enum";
      owner = "pub enum HttpRedirectPolicy {" }
  let derive_http_request_params () : derive_decl =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]"; condition = "";
      traits = ["Debug"; "Clone"; "PartialEq"; "Eq"; "Serialize"; "Deserialize"]; owner_kind = "struct";
      owner = "pub struct HttpRequestParams {" }
  let derive_http_request_response () : derive_decl =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]"; condition = "";
      traits = ["Debug"; "Clone"; "PartialEq"; "Eq"; "Serialize"; "Deserialize"]; owner_kind = "struct";
      owner = "pub struct HttpRequestResponse {" }
  let derive_http_request_body_delta_notification () : derive_decl =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]"; condition = "";
      traits = ["Debug"; "Clone"; "PartialEq"; "Eq"; "Serialize"; "Deserialize"]; owner_kind = "struct";
      owner = "pub struct HttpRequestBodyDeltaNotification {" }
  let derive_exec_output_stream () : derive_decl =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize, Deserialize)]"; condition = "";
      traits = ["Debug"; "Clone"; "Copy"; "PartialEq"; "Eq"; "Serialize"; "Deserialize"]; owner_kind = "enum";
      owner = "pub enum ExecOutputStream {" }
  let derive_exec_output_delta_notification () : derive_decl =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]"; condition = "";
      traits = ["Debug"; "Clone"; "PartialEq"; "Eq"; "Serialize"; "Deserialize"]; owner_kind = "struct";
      owner = "pub struct ExecOutputDeltaNotification {" }
  let derive_exec_exited_notification () : derive_decl =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]"; condition = "";
      traits = ["Debug"; "Clone"; "PartialEq"; "Eq"; "Serialize"; "Deserialize"]; owner_kind = "struct";
      owner = "pub struct ExecExitedNotification {" }
  let derive_exec_closed_notification () : derive_decl =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]"; condition = "";
      traits = ["Debug"; "Clone"; "PartialEq"; "Eq"; "Serialize"; "Deserialize"]; owner_kind = "struct";
      owner = "pub struct ExecClosedNotification {" }
  let all = [
    derive_plugin_reconcile_params (); derive_plugin_reconcile_response (); derive_byte_chunk (); derive_initialize_params ();
    derive_initialize_response (); derive_environment_info (); derive_environment_capabilities (); derive_network_proxy_capabilities ();
    derive_environment_status (); derive_environment_status_kind (); derive_shell_info (); derive_exec_metadata ();
    derive_exec_params (); derive_wire_exec_params (); derive_exec_env_policy (); derive_shell_snapshot_request ();
    derive_process_start_error_data (); derive_exec_response (); derive_process_sandbox_type (); derive_read_params ();
    derive_process_output_chunk (); derive_read_response (); derive_write_params (); derive_write_status ();
    derive_write_response (); derive_process_signal (); derive_signal_params (); derive_signal_response ();
    derive_terminate_params (); derive_terminate_response (); derive_fs_read_file_params (); derive_wire_fs_read_file_params ();
    derive_fs_read_file_response (); derive_fs_open_mode (); derive_fs_open_params (); derive_wire_fs_open_params ();
    derive_fs_open_response (); derive_fs_read_block_params (); derive_fs_read_block_response (); derive_fs_write_block_params ();
    derive_fs_write_block_response (); derive_fs_close_params (); derive_fs_close_response (); derive_fs_write_file_params ();
    derive_wire_fs_write_file_params (); derive_fs_write_file_response (); derive_fs_create_directory_params (); derive_wire_fs_create_directory_params ();
    derive_fs_create_directory_response (); derive_fs_get_metadata_params (); derive_fs_get_metadata_batch_params (); derive_fs_get_metadata_batch_response ();
    derive_fs_watch_missing_params (); derive_fs_watch_missing_response (); derive_fs_missing_changed_notification (); derive_wire_fs_get_metadata_params ();
    derive_fs_get_metadata_response (); derive_fs_canonicalize_params (); derive_wire_fs_canonicalize_params (); derive_fs_canonicalize_response ();
    derive_fs_read_directory_params (); derive_wire_fs_read_directory_params (); derive_fs_read_directory_entry (); derive_fs_read_directory_response ();
    derive_fs_walk_params (); derive_wire_fs_walk_params (); derive_fs_remove_params (); derive_wire_fs_remove_params ();
    derive_fs_remove_response (); derive_fs_copy_params (); derive_wire_fs_copy_params (); derive_fs_copy_response ();
    derive_capability_roots_discover_params (); derive_wire_capability_roots_discover_params (); derive_capability_root_discover_request (); derive_wire_capability_root_discover_request ();
    derive_capability_roots_discover_response (); derive_capability_text_file (); derive_discovered_plugin_files (); derive_discovered_skill_files ();
    derive_capability_root_discovery (); derive_executor_capability_discovery_snapshot (); derive_executor_capability_discovery_snapshot_entry (); derive_http_header ();
    derive_http_redirect_policy (); derive_http_request_params (); derive_http_request_response (); derive_http_request_body_delta_notification ();
    derive_exec_output_stream (); derive_exec_output_delta_notification (); derive_exec_exited_notification (); derive_exec_closed_notification ();
  ]
end

module ExecServerProtocolSrcRpc = struct
  let derive_request_id () : derive_decl =
    { source = "exec-server-protocol/src/rpc.rs";
      header = "#[derive(Debug, Clone, PartialEq, PartialOrd, Ord, Deserialize, Serialize, Hash, Eq)]"; condition = "";
      traits = ["Debug"; "Clone"; "PartialEq"; "PartialOrd"; "Ord"; "Deserialize"; "Serialize"; "Hash"; "Eq"]; owner_kind = "enum";
      owner = "pub enum RequestId {" }
  let derive_jsonrpc_message () : derive_decl =
    { source = "exec-server-protocol/src/rpc.rs";
      header = "#[derive(Debug, Clone, PartialEq, Serialize)]"; condition = "";
      traits = ["Debug"; "Clone"; "PartialEq"; "Serialize"]; owner_kind = "enum";
      owner = "pub enum JSONRPCMessage {" }
  let derive_jsonrpc_request () : derive_decl =
    { source = "exec-server-protocol/src/rpc.rs";
      header = "#[derive(Debug, Clone, PartialEq, Deserialize, Serialize)]"; condition = "";
      traits = ["Debug"; "Clone"; "PartialEq"; "Deserialize"; "Serialize"]; owner_kind = "struct";
      owner = "pub struct JSONRPCRequest {" }
  let derive_jsonrpc_notification () : derive_decl =
    { source = "exec-server-protocol/src/rpc.rs";
      header = "#[derive(Debug, Clone, PartialEq, Deserialize, Serialize)]"; condition = "";
      traits = ["Debug"; "Clone"; "PartialEq"; "Deserialize"; "Serialize"]; owner_kind = "struct";
      owner = "pub struct JSONRPCNotification {" }
  let derive_jsonrpc_response () : derive_decl =
    { source = "exec-server-protocol/src/rpc.rs";
      header = "#[derive(Debug, Clone, PartialEq, Deserialize, Serialize)]"; condition = "";
      traits = ["Debug"; "Clone"; "PartialEq"; "Deserialize"; "Serialize"]; owner_kind = "struct";
      owner = "pub struct JSONRPCResponse {" }
  let derive_jsonrpc_error () : derive_decl =
    { source = "exec-server-protocol/src/rpc.rs";
      header = "#[derive(Debug, Clone, PartialEq, Deserialize, Serialize)]"; condition = "";
      traits = ["Debug"; "Clone"; "PartialEq"; "Deserialize"; "Serialize"]; owner_kind = "struct";
      owner = "pub struct JSONRPCError {" }
  let derive_jsonrpc_error_error () : derive_decl =
    { source = "exec-server-protocol/src/rpc.rs";
      header = "#[derive(Debug, Clone, PartialEq, Deserialize, Serialize)]"; condition = "";
      traits = ["Debug"; "Clone"; "PartialEq"; "Deserialize"; "Serialize"]; owner_kind = "struct";
      owner = "pub struct JSONRPCErrorError {" }
  let all = [
    derive_request_id (); derive_jsonrpc_message (); derive_jsonrpc_request (); derive_jsonrpc_notification ();
    derive_jsonrpc_response (); derive_jsonrpc_error (); derive_jsonrpc_error_error ();
  ]
end

let all_decls =
  ExecServerProtocolSrcCapabilities.all @ ExecServerProtocolSrcEnvironmentConfig.all @ ExecServerProtocolSrcNetworkPolicy.all @ ExecServerProtocolSrcProcessId.all @ ExecServerProtocolSrcProtocol.all @ ExecServerProtocolSrcRpc.all
let total_traits = total_traits_of all_decls
