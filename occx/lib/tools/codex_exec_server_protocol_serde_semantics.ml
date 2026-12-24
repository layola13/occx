(* Completeness deepening round 23 (2026-12-25, tools
   line): named/fn/non-fn/impl/module-declaration/
   re-export/derive layers are closed, so this round
   opens the next sibling-attribute layer -- every
   #[serde(...)] attribute, the wire-format surface
   (rename/tag/skip/default/flatten) each owning-crate
   type, variant and field declares.  Masked census
   over the 18 owning crates (upstream 52baeae;
   string/comment/char-literal masked) finds 467
   serde attributes (68 source files; 567 key slots
   over 16 distinct keys -- default 172, rename_all
   147, skip_serializing_if 133, rename 41,
   deny_unknown_fields 20, tag 12, untagged 9;
   owners 180 container / 274 field / 13 variant;
   one multiline attribute, one inline tuple-field
   attribute in ByteChunk, the rest single-line at
   line start after indent; 371 headers absent
   verbatim from prior body text, 96 already present
   in production bodies and re-bodied here so the
   layer denominator closes).  This module bodies
   the exec-server-protocol share (197 occurrences) semantic 1:1:
   each attribute is a real binding returning its
   source, header verbatim (whitespace outside string
   literals collapsed), ordered serde keys, owner
   kind and owner declaration line verbatim
   (whitespace collapsed).  Host effects stay with
   the caller via [run]'s check callback.  ococ
   overlap: ococ has no serde-attribute surface;
   registered only, no replacement.  cfg/allow/
   expect/error/instrument attributes and private
   [use] imports are later layers, not claimed. *)

type serde_attr = {
  source : string; header : string;
  keys : string list; owner_kind : string;
  owner : string; }
let bodied_occurrences = 197
let run ~check attr = check attr
let count_kind kind attrs =
  List.length (List.filter (fun a -> a.owner_kind = kind) attrs)
let has_key key attr = List.mem key attr.keys
let count_key key attrs =
  List.length (List.filter (has_key key) attrs)
let total_keys_of attrs =
  List.fold_left (fun acc a -> acc + List.length a.keys) 0 attrs
let owner_name attr =
  let o = attr.owner in
  let rec find kw i =
    let k = String.length kw in
    if i + k > String.length o then None
    else if String.sub o i k = kw then Some (i + k)
    else find kw (i + 1)
  in
  let ident_from start =
    let rec stop i =
      if i >= String.length o then i
      else
        match o.[i] with
        | ' ' | '<' | '(' | '{' | ';' | ':' | ',' -> i
        | _ -> stop (i + 1)
    in
    String.sub o start (stop start - start)
  in
  if attr.owner_kind = "container" then
    match find "struct " 0 with
    | Some i -> ident_from i
    | None ->
      (match find "enum " 0 with
       | Some i -> ident_from i | None -> ident_from 0)
  else if String.length o > 4 && String.sub o 0 4 = "pub " then
    let rest = String.sub o 4 (String.length o - 4) in
    if String.length rest > 2 && String.sub rest 0 2 = "r#" then
      ident_from 6
    else ident_from 4
  else ident_from 0
let find_owner name attrs =
  List.filter (fun a -> owner_name a = name) attrs

module ExecServerProtocolSrcCapabilities = struct
  let serde_discover_v2_capabilities_request () : serde_attr =
    { source = "exec-server-protocol/src/capabilities.rs";
      header = "#[serde(rename_all = \"camelCase\")]";
      keys = ["rename_all"]; owner_kind = "container";
      owner = "pub struct DiscoverV2CapabilitiesRequest {" }
  let serde_sandbox () : serde_attr =
    { source = "exec-server-protocol/src/capabilities.rs";
      header = "#[serde(default)]";
      keys = ["default"]; owner_kind = "field";
      owner = "pub sandbox: Option<FileSystemSandboxContext>," }
  let serde_force_reload () : serde_attr =
    { source = "exec-server-protocol/src/capabilities.rs";
      header = "#[serde(default, skip_serializing_if = \"std::ops::Not::not\")]";
      keys = ["default"; "skip_serializing_if"]; owner_kind = "field";
      owner = "pub force_reload: bool," }
  let serde_discover_v2_capabilities_response () : serde_attr =
    { source = "exec-server-protocol/src/capabilities.rs";
      header = "#[serde(rename_all = \"camelCase\")]";
      keys = ["rename_all"]; owner_kind = "container";
      owner = "pub struct DiscoverV2CapabilitiesResponse {" }
  let serde_warnings () : serde_attr =
    { source = "exec-server-protocol/src/capabilities.rs";
      header = "#[serde(default)]";
      keys = ["default"]; owner_kind = "field";
      owner = "pub warnings: Vec<String>," }
  let serde_executor_plugin () : serde_attr =
    { source = "exec-server-protocol/src/capabilities.rs";
      header = "#[serde(rename_all = \"camelCase\")]";
      keys = ["rename_all"]; owner_kind = "container";
      owner = "pub struct ExecutorPlugin {" }
  let serde_skill_discovery_root () : serde_attr =
    { source = "exec-server-protocol/src/capabilities.rs";
      header = "#[serde(rename_all = \"camelCase\")]";
      keys = ["rename_all"]; owner_kind = "container";
      owner = "pub struct SkillDiscoveryRoot {" }
  let serde_executor_skill () : serde_attr =
    { source = "exec-server-protocol/src/capabilities.rs";
      header = "#[serde(rename_all = \"camelCase\")]";
      keys = ["rename_all"]; owner_kind = "container";
      owner = "pub struct ExecutorSkill {" }
  let serde_short_description () : serde_attr =
    { source = "exec-server-protocol/src/capabilities.rs";
      header = "#[serde(default)]";
      keys = ["default"]; owner_kind = "field";
      owner = "pub short_description: Option<String>," }
  let serde_discovery_root () : serde_attr =
    { source = "exec-server-protocol/src/capabilities.rs";
      header = "#[serde(default, skip_serializing_if = \"Option::is_none\")]";
      keys = ["default"; "skip_serializing_if"]; owner_kind = "field";
      owner = "pub discovery_root: Option<SkillDiscoveryRoot>," }
  let all = [
    serde_discover_v2_capabilities_request (); serde_sandbox ();
    serde_force_reload (); serde_discover_v2_capabilities_response ();
    serde_warnings (); serde_executor_plugin ();
    serde_skill_discovery_root (); serde_executor_skill ();
    serde_short_description (); serde_discovery_root ();
  ]
end

module ExecServerProtocolSrcEnvironmentConfig = struct
  let serde_environment_config_read_params () : serde_attr =
    { source = "exec-server-protocol/src/environment_config.rs";
      header = "#[serde(rename_all = \"camelCase\")]";
      keys = ["rename_all"]; owner_kind = "container";
      owner = "pub struct EnvironmentConfigReadParams {" }
  let serde_environment_config_read_response () : serde_attr =
    { source = "exec-server-protocol/src/environment_config.rs";
      header = "#[serde(rename_all = \"camelCase\")]";
      keys = ["rename_all"]; owner_kind = "container";
      owner = "pub struct EnvironmentConfigReadResponse {" }
  let serde_environment_config_layer_stack () : serde_attr =
    { source = "exec-server-protocol/src/environment_config.rs";
      header = "#[serde(rename_all = \"camelCase\")]";
      keys = ["rename_all"]; owner_kind = "container";
      owner = "pub struct EnvironmentConfigLayerStack {" }
  let serde_environment_config_layer () : serde_attr =
    { source = "exec-server-protocol/src/environment_config.rs";
      header = "#[serde(rename_all = \"camelCase\")]";
      keys = ["rename_all"]; owner_kind = "container";
      owner = "pub struct EnvironmentConfigLayer {" }
  let all = [
    serde_environment_config_read_params ();
    serde_environment_config_read_response ();
    serde_environment_config_layer_stack ();
    serde_environment_config_layer ();
  ]
end

module ExecServerProtocolSrcNetworkPolicy = struct
  let serde_network_policy_request_params () : serde_attr =
    { source = "exec-server-protocol/src/network_policy.rs";
      header = "#[serde(rename_all = \"camelCase\")]";
      keys = ["rename_all"]; owner_kind = "container";
      owner = "pub struct NetworkPolicyRequestParams {" }
  let serde_exec_server_network_policy_request () : serde_attr =
    { source = "exec-server-protocol/src/network_policy.rs";
      header = "#[serde(rename_all = \"camelCase\")]";
      keys = ["rename_all"]; owner_kind = "container";
      owner = "pub struct ExecServerNetworkPolicyRequest {" }
  let serde_network_policy_decision_notification () : serde_attr =
    { source = "exec-server-protocol/src/network_policy.rs";
      header = "#[serde(rename_all = \"camelCase\")]";
      keys = ["rename_all"]; owner_kind = "container";
      owner = "pub struct NetworkPolicyDecisionNotification {" }
  let serde_method () : serde_attr =
    { source = "exec-server-protocol/src/network_policy.rs";
      header = "#[serde(default, skip_serializing_if = \"Option::is_none\")]";
      keys = ["default"; "skip_serializing_if"]; owner_kind = "field";
      owner = "pub method: Option<String>," }
  let serde_client () : serde_attr =
    { source = "exec-server-protocol/src/network_policy.rs";
      header = "#[serde(default, skip_serializing_if = \"Option::is_none\")]";
      keys = ["default"; "skip_serializing_if"]; owner_kind = "field";
      owner = "pub client: Option<String>," }
  let serde_policy_override () : serde_attr =
    { source = "exec-server-protocol/src/network_policy.rs";
      header = "#[serde(default)]";
      keys = ["default"]; owner_kind = "field";
      owner = "pub policy_override: bool," }
  let serde_exec_server_network_protocol () : serde_attr =
    { source = "exec-server-protocol/src/network_policy.rs";
      header = "#[serde(rename_all = \"snake_case\")]";
      keys = ["rename_all"]; owner_kind = "container";
      owner = "pub enum ExecServerNetworkProtocol {" }
  let serde_network_policy_request_response () : serde_attr =
    { source = "exec-server-protocol/src/network_policy.rs";
      header = "#[serde(rename_all = \"camelCase\")]";
      keys = ["rename_all"]; owner_kind = "container";
      owner = "pub struct NetworkPolicyRequestResponse {" }
  let serde_exec_server_network_policy_decision () : serde_attr =
    { source = "exec-server-protocol/src/network_policy.rs";
      header = "#[serde(tag = \"type\", rename_all = \"snake_case\")]";
      keys = ["tag"; "rename_all"]; owner_kind = "container";
      owner = "pub enum ExecServerNetworkPolicyDecision {" }
  let all = [
    serde_network_policy_request_params ();
    serde_exec_server_network_policy_request ();
    serde_network_policy_decision_notification (); serde_method ();
    serde_client (); serde_policy_override ();
    serde_exec_server_network_protocol ();
    serde_network_policy_request_response ();
    serde_exec_server_network_policy_decision ();
  ]
end

module ExecServerProtocolSrcProcessId = struct
  let serde_process_id () : serde_attr =
    { source = "exec-server-protocol/src/process_id.rs";
      header = "#[serde(transparent)]";
      keys = ["transparent"]; owner_kind = "container";
      owner = "pub struct ProcessId(String);" }
  let all = [
    serde_process_id ();
  ]
end

module ExecServerProtocolSrcProtocol = struct
  let serde_plugin_reconcile_params () : serde_attr =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[serde(deny_unknown_fields)]";
      keys = ["deny_unknown_fields"]; owner_kind = "container";
      owner = "pub struct PluginReconcileParams {}" }
  let serde_plugin_reconcile_response () : serde_attr =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[serde(rename_all = \"camelCase\")]";
      keys = ["rename_all"]; owner_kind = "container";
      owner = "pub struct PluginReconcileResponse {" }
  let serde_byte_chunk () : serde_attr =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[serde(transparent)]";
      keys = ["transparent"]; owner_kind = "container";
      owner = "pub struct ByteChunk(#[serde(with = \"base64_bytes\")] pub Arc<Vec<u8>>);" }
  let serde_byte_chunk_2 () : serde_attr =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[serde(with = \"base64_bytes\")]";
      keys = ["with"]; owner_kind = "field";
      owner = "pub struct ByteChunk(#[serde(with = \"base64_bytes\")] pub Arc<Vec<u8>>);" }
  let serde_initialize_params () : serde_attr =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[serde(rename_all = \"camelCase\")]";
      keys = ["rename_all"]; owner_kind = "container";
      owner = "pub struct InitializeParams {" }
  let serde_resume_session_id () : serde_attr =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[serde(default)]";
      keys = ["default"]; owner_kind = "field";
      owner = "pub resume_session_id: Option<String>," }
  let serde_initialize_response () : serde_attr =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[serde(rename_all = \"camelCase\")]";
      keys = ["rename_all"]; owner_kind = "container";
      owner = "pub struct InitializeResponse {" }
  let serde_environment_info () : serde_attr =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[serde(default, skip_serializing_if = \"Option::is_none\")]";
      keys = ["default"; "skip_serializing_if"]; owner_kind = "field";
      owner = "pub environment_info: Option<EnvironmentInfo>," }
  let serde_environment_info_2 () : serde_attr =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[serde(rename_all = \"camelCase\")]";
      keys = ["rename_all"]; owner_kind = "container";
      owner = "pub struct EnvironmentInfo {" }
  let serde_executor_version () : serde_attr =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[serde(default = \"unknown_executor_version\")]";
      keys = ["default"]; owner_kind = "field";
      owner = "pub executor_version: String," }
  let serde_provider_id () : serde_attr =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[serde(default, skip_serializing_if = \"Option::is_none\")]";
      keys = ["default"; "skip_serializing_if"]; owner_kind = "field";
      owner = "pub provider_id: Option<String>," }
  let serde_cwd () : serde_attr =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[serde(default)]";
      keys = ["default"]; owner_kind = "field";
      owner = "pub cwd: Option<PathUri>," }
  let serde_user_home_dir () : serde_attr =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[serde(default, skip_serializing_if = \"Option::is_none\")]";
      keys = ["default"; "skip_serializing_if"]; owner_kind = "field";
      owner = "pub user_home_dir: Option<PathUri>," }
  let serde_platform_os () : serde_attr =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[serde(default, skip_serializing_if = \"Option::is_none\")]";
      keys = ["default"; "skip_serializing_if"]; owner_kind = "field";
      owner = "pub platform_os: Option<String>," }
  let serde_prepend_path_dirs () : serde_attr =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[serde(default, skip_serializing_if = \"Vec::is_empty\")]";
      keys = ["default"; "skip_serializing_if"]; owner_kind = "field";
      owner = "pub prepend_path_dirs: Vec<PathUri>," }
  let serde_temporary_directories () : serde_attr =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[serde(default, skip_serializing_if = \"Option::is_none\")]";
      keys = ["default"; "skip_serializing_if"]; owner_kind = "field";
      owner = "pub temporary_directories: Option<Vec<PathUri>>," }
  let serde_temp_dir () : serde_attr =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[serde(default, skip_serializing_if = \"Option::is_none\")]";
      keys = ["default"; "skip_serializing_if"]; owner_kind = "field";
      owner = "pub temp_dir: Option<PathUri>," }
  let serde_capabilities () : serde_attr =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[serde(default)]";
      keys = ["default"]; owner_kind = "field";
      owner = "pub capabilities: EnvironmentCapabilities," }
  let serde_environment_capabilities () : serde_attr =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[serde(rename_all = \"camelCase\")]";
      keys = ["rename_all"]; owner_kind = "container";
      owner = "pub struct EnvironmentCapabilities {" }
  let serde_network_proxy_launch () : serde_attr =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[serde(default)]";
      keys = ["default"]; owner_kind = "field";
      owner = "network_proxy_launch: bool," }
  let serde_network_proxy_review_domains () : serde_attr =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[serde(default, skip_serializing_if = \"std::ops::Not::not\")]";
      keys = ["default"; "skip_serializing_if"]; owner_kind = "field";
      owner = "pub network_proxy_review_domains: bool," }
  let serde_network_proxy_transparent_tcp () : serde_attr =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[serde(default, skip_serializing_if = \"std::ops::Not::not\")]";
      keys = ["default"; "skip_serializing_if"]; owner_kind = "field";
      owner = "pub network_proxy_transparent_tcp: bool," }
  let serde_credential_masking () : serde_attr =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[serde(default, skip_serializing_if = \"std::ops::Not::not\")]";
      keys = ["default"; "skip_serializing_if"]; owner_kind = "field";
      owner = "credential_masking: bool," }
  let serde_credential_masking_custom_providers () : serde_attr =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[serde(default, skip_serializing_if = \"std::ops::Not::not\")]";
      keys = ["default"; "skip_serializing_if"]; owner_kind = "field";
      owner = "credential_masking_custom_providers: bool," }
  let serde_capability_discovery_sandbox () : serde_attr =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[serde(default)]";
      keys = ["default"]; owner_kind = "field";
      owner = "pub capability_discovery_sandbox: bool," }
  let serde_fs_metadata_batch () : serde_attr =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[serde(default, skip_serializing_if = \"std::ops::Not::not\")]";
      keys = ["default"; "skip_serializing_if"]; owner_kind = "field";
      owner = "pub fs_metadata_batch: bool," }
  let serde_fs_watch_missing () : serde_attr =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[serde(default, skip_serializing_if = \"std::ops::Not::not\")]";
      keys = ["default"; "skip_serializing_if"]; owner_kind = "field";
      owner = "pub fs_watch_missing: bool," }
  let serde_capability_discovery_v2 () : serde_attr =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[serde(default)]";
      keys = ["default"]; owner_kind = "field";
      owner = "pub capability_discovery_v2: bool," }
  let serde_plugin_reconcile () : serde_attr =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[serde(default, skip_serializing_if = \"std::ops::Not::not\")]";
      keys = ["default"; "skip_serializing_if"]; owner_kind = "field";
      owner = "pub plugin_reconcile: bool," }
  let serde_environment_config_read () : serde_attr =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[serde(default)]";
      keys = ["default"]; owner_kind = "field";
      owner = "pub environment_config_read: bool," }
  let serde_http_header_env_vars () : serde_attr =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[serde(default)]";
      keys = ["default"]; owner_kind = "field";
      owner = "pub http_header_env_vars: bool," }
  let serde_sandboxed_file_streaming () : serde_attr =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[serde(default)]";
      keys = ["default"]; owner_kind = "field";
      owner = "pub sandboxed_file_streaming: bool," }
  let serde_file_write_streaming () : serde_attr =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[serde(default)]";
      keys = ["default"]; owner_kind = "field";
      owner = "pub file_write_streaming: bool," }
  let serde_shell_snapshot_v2 () : serde_attr =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[serde(default)]";
      keys = ["default"]; owner_kind = "field";
      owner = "pub shell_snapshot_v2: bool," }
  let serde_windows_mxc () : serde_attr =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[serde(default)]";
      keys = ["default"]; owner_kind = "field";
      owner = "pub windows_mxc: bool," }
  let serde_linux_root_write_preserves_devices () : serde_attr =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[serde(default, skip_serializing_if = \"std::ops::Not::not\")]";
      keys = ["default"; "skip_serializing_if"]; owner_kind = "field";
      owner = "pub linux_root_write_preserves_devices: bool," }
  let serde_linux_approved_root_write_preserves_restrictions () : serde_attr =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[serde(default, skip_serializing_if = \"std::ops::Not::not\")]";
      keys = ["default"; "skip_serializing_if"]; owner_kind = "field";
      owner = "pub linux_approved_root_write_preserves_restrictions: bool," }
  let serde_environment_status () : serde_attr =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[serde(rename_all = \"camelCase\")]";
      keys = ["rename_all"]; owner_kind = "container";
      owner = "pub struct EnvironmentStatus {" }
  let serde_environment_status_kind () : serde_attr =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[serde(rename_all = \"camelCase\")]";
      keys = ["rename_all"]; owner_kind = "container";
      owner = "pub enum EnvironmentStatusKind {" }
  let serde_shell_info () : serde_attr =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[serde(rename_all = \"camelCase\")]";
      keys = ["rename_all"]; owner_kind = "container";
      owner = "pub struct ShellInfo {" }
  let serde_exec_metadata () : serde_attr =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[serde(rename_all = \"camelCase\")]";
      keys = ["rename_all"]; owner_kind = "container";
      owner = "pub struct ExecMetadata {" }
  let serde_thread_id () : serde_attr =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[serde(default, skip_serializing_if = \"Option::is_none\")]";
      keys = ["default"; "skip_serializing_if"]; owner_kind = "field";
      owner = "pub thread_id: Option<ThreadId>," }
  let serde_tool_call_id () : serde_attr =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[serde(default, skip_serializing_if = \"Option::is_none\")]";
      keys = ["default"; "skip_serializing_if"]; owner_kind = "field";
      owner = "pub tool_call_id: Option<String>," }
  let serde_exec_params () : serde_attr =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[serde(rename_all = \"camelCase\")]";
      keys = ["rename_all"]; owner_kind = "container";
      owner = "pub struct ExecParams {" }
  let serde_metadata () : serde_attr =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[serde(default, skip_serializing_if = \"Option::is_none\")]";
      keys = ["default"; "skip_serializing_if"]; owner_kind = "field";
      owner = "pub metadata: Option<ExecMetadata>," }
  let serde_env_policy () : serde_attr =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[serde(default)]";
      keys = ["default"]; owner_kind = "field";
      owner = "pub env_policy: Option<ExecEnvPolicy>," }
  let serde_shell_snapshot () : serde_attr =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[serde(default, skip_serializing_if = \"Option::is_none\")]";
      keys = ["default"; "skip_serializing_if"]; owner_kind = "field";
      owner = "pub shell_snapshot: Option<ShellSnapshotRequest>," }
  let serde_pipe_stdin () : serde_attr =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[serde(default)]";
      keys = ["default"]; owner_kind = "field";
      owner = "pub pipe_stdin: bool," }
  let serde_sandbox () : serde_attr =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[serde(default)]";
      keys = ["default"]; owner_kind = "field";
      owner = "pub sandbox: Option<FileSystemSandboxContext>," }
  let serde_enforce_managed_network () : serde_attr =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[serde(default)]";
      keys = ["default"]; owner_kind = "field";
      owner = "pub enforce_managed_network: bool," }
  let serde_managed_network () : serde_attr =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[serde(default)]";
      keys = ["default"]; owner_kind = "field";
      owner = "pub managed_network: Option<ManagedNetworkSandboxContext>," }
  let serde_network_proxy () : serde_attr =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[serde(default, skip_serializing_if = \"Option::is_none\")]";
      keys = ["default"; "skip_serializing_if"]; owner_kind = "field";
      owner = "pub network_proxy: Option<RemoteNetworkProxyLaunchConfig>," }
  let serde_wire_exec_params () : serde_attr =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[serde(rename_all = \"camelCase\")]";
      keys = ["rename_all"]; owner_kind = "container";
      owner = "pub struct WireExecParams {" }
  let serde_pipe_stdin_2 () : serde_attr =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[serde(default)]";
      keys = ["default"]; owner_kind = "field";
      owner = "pipe_stdin: bool," }
  let serde_enforce_managed_network_2 () : serde_attr =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[serde(default)]";
      keys = ["default"]; owner_kind = "field";
      owner = "enforce_managed_network: bool," }
  let serde_exec_env_policy () : serde_attr =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[serde(rename_all = \"camelCase\")]";
      keys = ["rename_all"]; owner_kind = "container";
      owner = "pub struct ExecEnvPolicy {" }
  let serde_shell_snapshot_request () : serde_attr =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[serde(rename_all = \"camelCase\")]";
      keys = ["rename_all"]; owner_kind = "container";
      owner = "pub struct ShellSnapshotRequest {" }
  let serde_process_start_error_data () : serde_attr =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[serde(tag = \"kind\", rename_all = \"camelCase\")]";
      keys = ["tag"; "rename_all"]; owner_kind = "container";
      owner = "pub enum ProcessStartErrorData {" }
  let serde_exec_response () : serde_attr =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[serde(rename_all = \"camelCase\")]";
      keys = ["rename_all"]; owner_kind = "container";
      owner = "pub struct ExecResponse {" }
  let serde_sandbox_type () : serde_attr =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[serde(default)]";
      keys = ["default"]; owner_kind = "field";
      owner = "pub sandbox_type: Option<ProcessSandboxType>," }
  let serde_process_sandbox_type () : serde_attr =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[serde(rename_all = \"camelCase\")]";
      keys = ["rename_all"]; owner_kind = "container";
      owner = "pub enum ProcessSandboxType {" }
  let serde_read_params () : serde_attr =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[serde(rename_all = \"camelCase\")]";
      keys = ["rename_all"]; owner_kind = "container";
      owner = "pub struct ReadParams {" }
  let serde_process_output_chunk () : serde_attr =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[serde(rename_all = \"camelCase\")]";
      keys = ["rename_all"]; owner_kind = "container";
      owner = "pub struct ProcessOutputChunk {" }
  let serde_read_response () : serde_attr =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[serde(rename_all = \"camelCase\")]";
      keys = ["rename_all"]; owner_kind = "container";
      owner = "pub struct ReadResponse {" }
  let serde_sandbox_denied () : serde_attr =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[serde(default)]";
      keys = ["default"]; owner_kind = "field";
      owner = "pub sandbox_denied: bool," }
  let serde_write_params () : serde_attr =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[serde(rename_all = \"camelCase\")]";
      keys = ["rename_all"]; owner_kind = "container";
      owner = "pub struct WriteParams {" }
  let serde_write_status () : serde_attr =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[serde(rename_all = \"camelCase\")]";
      keys = ["rename_all"]; owner_kind = "container";
      owner = "pub enum WriteStatus {" }
  let serde_write_response () : serde_attr =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[serde(rename_all = \"camelCase\")]";
      keys = ["rename_all"]; owner_kind = "container";
      owner = "pub struct WriteResponse {" }
  let serde_process_signal () : serde_attr =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[serde(rename_all = \"camelCase\")]";
      keys = ["rename_all"]; owner_kind = "container";
      owner = "pub enum ProcessSignal {" }
  let serde_signal_params () : serde_attr =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[serde(rename_all = \"camelCase\")]";
      keys = ["rename_all"]; owner_kind = "container";
      owner = "pub struct SignalParams {" }
  let serde_signal_response () : serde_attr =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[serde(rename_all = \"camelCase\")]";
      keys = ["rename_all"]; owner_kind = "container";
      owner = "pub struct SignalResponse {}" }
  let serde_terminate_params () : serde_attr =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[serde(rename_all = \"camelCase\")]";
      keys = ["rename_all"]; owner_kind = "container";
      owner = "pub struct TerminateParams {" }
  let serde_graceful () : serde_attr =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[serde(default, skip_serializing_if = \"std::ops::Not::not\")]";
      keys = ["default"; "skip_serializing_if"]; owner_kind = "field";
      owner = "pub graceful: bool," }
  let serde_terminate_response () : serde_attr =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[serde(rename_all = \"camelCase\")]";
      keys = ["rename_all"]; owner_kind = "container";
      owner = "pub struct TerminateResponse {" }
  let serde_fs_read_file_params () : serde_attr =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[serde(rename_all = \"camelCase\")]";
      keys = ["rename_all"]; owner_kind = "container";
      owner = "pub struct FsReadFileParams {" }
  let serde_follow_symlinks () : serde_attr =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[serde(default, skip_serializing_if = \"Option::is_none\")]";
      keys = ["default"; "skip_serializing_if"]; owner_kind = "field";
      owner = "pub follow_symlinks: Option<bool>," }
  let serde_wire_fs_read_file_params () : serde_attr =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[serde(rename_all = \"camelCase\")]";
      keys = ["rename_all"]; owner_kind = "container";
      owner = "pub struct WireFsReadFileParams {" }
  let serde_follow_symlinks_2 () : serde_attr =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[serde(default, skip_serializing_if = \"Option::is_none\")]";
      keys = ["default"; "skip_serializing_if"]; owner_kind = "field";
      owner = "follow_symlinks: Option<bool>," }
  let serde_fs_read_file_response () : serde_attr =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[serde(rename_all = \"camelCase\")]";
      keys = ["rename_all"]; owner_kind = "container";
      owner = "pub struct FsReadFileResponse {" }
  let serde_fs_open_mode () : serde_attr =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[serde(rename_all = \"camelCase\")]";
      keys = ["rename_all"]; owner_kind = "container";
      owner = "pub enum FsOpenMode {" }
  let serde_fs_open_params () : serde_attr =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[serde(rename_all = \"camelCase\")]";
      keys = ["rename_all"]; owner_kind = "container";
      owner = "pub struct FsOpenParams {" }
  let serde_mode () : serde_attr =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[serde(default)]";
      keys = ["default"]; owner_kind = "field";
      owner = "pub mode: FsOpenMode," }
  let serde_wire_fs_open_params () : serde_attr =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[serde(rename_all = \"camelCase\")]";
      keys = ["rename_all"]; owner_kind = "container";
      owner = "pub struct WireFsOpenParams {" }
  let serde_mode_2 () : serde_attr =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[serde(default)]";
      keys = ["default"]; owner_kind = "field";
      owner = "mode: FsOpenMode," }
  let serde_fs_open_response () : serde_attr =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[serde(rename_all = \"camelCase\")]";
      keys = ["rename_all"]; owner_kind = "container";
      owner = "pub struct FsOpenResponse {" }
  let serde_fs_read_block_params () : serde_attr =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[serde(rename_all = \"camelCase\")]";
      keys = ["rename_all"]; owner_kind = "container";
      owner = "pub struct FsReadBlockParams {" }
  let serde_fs_read_block_response () : serde_attr =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[serde(rename_all = \"camelCase\")]";
      keys = ["rename_all"]; owner_kind = "container";
      owner = "pub struct FsReadBlockResponse {" }
  let serde_fs_write_block_params () : serde_attr =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[serde(rename_all = \"camelCase\")]";
      keys = ["rename_all"]; owner_kind = "container";
      owner = "pub struct FsWriteBlockParams {" }
  let serde_fs_write_block_response () : serde_attr =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[serde(rename_all = \"camelCase\")]";
      keys = ["rename_all"]; owner_kind = "container";
      owner = "pub struct FsWriteBlockResponse {}" }
  let serde_fs_close_params () : serde_attr =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[serde(rename_all = \"camelCase\")]";
      keys = ["rename_all"]; owner_kind = "container";
      owner = "pub struct FsCloseParams {" }
  let serde_fs_close_response () : serde_attr =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[serde(rename_all = \"camelCase\")]";
      keys = ["rename_all"]; owner_kind = "container";
      owner = "pub struct FsCloseResponse {}" }
  let serde_fs_write_file_params () : serde_attr =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[serde(rename_all = \"camelCase\")]";
      keys = ["rename_all"]; owner_kind = "container";
      owner = "pub struct FsWriteFileParams {" }
  let serde_follow_symlinks_3 () : serde_attr =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[serde(default, skip_serializing_if = \"Option::is_none\")]";
      keys = ["default"; "skip_serializing_if"]; owner_kind = "field";
      owner = "pub follow_symlinks: Option<bool>," }
  let serde_wire_fs_write_file_params () : serde_attr =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[serde(rename_all = \"camelCase\")]";
      keys = ["rename_all"]; owner_kind = "container";
      owner = "pub struct WireFsWriteFileParams {" }
  let serde_follow_symlinks_4 () : serde_attr =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[serde(default, skip_serializing_if = \"Option::is_none\")]";
      keys = ["default"; "skip_serializing_if"]; owner_kind = "field";
      owner = "follow_symlinks: Option<bool>," }
  let serde_fs_write_file_response () : serde_attr =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[serde(rename_all = \"camelCase\")]";
      keys = ["rename_all"]; owner_kind = "container";
      owner = "pub struct FsWriteFileResponse {}" }
  let serde_fs_create_directory_params () : serde_attr =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[serde(rename_all = \"camelCase\")]";
      keys = ["rename_all"]; owner_kind = "container";
      owner = "pub struct FsCreateDirectoryParams {" }
  let serde_follow_symlinks_5 () : serde_attr =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[serde(default, skip_serializing_if = \"Option::is_none\")]";
      keys = ["default"; "skip_serializing_if"]; owner_kind = "field";
      owner = "pub follow_symlinks: Option<bool>," }
  let serde_wire_fs_create_directory_params () : serde_attr =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[serde(rename_all = \"camelCase\")]";
      keys = ["rename_all"]; owner_kind = "container";
      owner = "pub struct WireFsCreateDirectoryParams {" }
  let serde_follow_symlinks_6 () : serde_attr =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[serde(default, skip_serializing_if = \"Option::is_none\")]";
      keys = ["default"; "skip_serializing_if"]; owner_kind = "field";
      owner = "follow_symlinks: Option<bool>," }
  let serde_fs_create_directory_response () : serde_attr =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[serde(rename_all = \"camelCase\")]";
      keys = ["rename_all"]; owner_kind = "container";
      owner = "pub struct FsCreateDirectoryResponse {}" }
  let serde_fs_get_metadata_params () : serde_attr =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[serde(rename_all = \"camelCase\")]";
      keys = ["rename_all"]; owner_kind = "container";
      owner = "pub struct FsGetMetadataParams {" }
  let serde_follow_symlinks_7 () : serde_attr =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[serde(default, skip_serializing_if = \"Option::is_none\")]";
      keys = ["default"; "skip_serializing_if"]; owner_kind = "field";
      owner = "pub follow_symlinks: Option<bool>," }
  let serde_fs_get_metadata_batch_params () : serde_attr =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[serde(rename_all = \"camelCase\")]";
      keys = ["rename_all"]; owner_kind = "container";
      owner = "pub struct FsGetMetadataBatchParams {" }
  let serde_follow_symlinks_8 () : serde_attr =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[serde(default, skip_serializing_if = \"Option::is_none\")]";
      keys = ["default"; "skip_serializing_if"]; owner_kind = "field";
      owner = "pub follow_symlinks: Option<bool>," }
  let serde_fs_get_metadata_batch_response () : serde_attr =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[serde(rename_all = \"camelCase\")]";
      keys = ["rename_all"]; owner_kind = "container";
      owner = "pub struct FsGetMetadataBatchResponse {" }
  let serde_fs_watch_missing_params () : serde_attr =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[serde(rename_all = \"camelCase\")]";
      keys = ["rename_all"]; owner_kind = "container";
      owner = "pub struct FsWatchMissingParams {" }
  let serde_fs_watch_missing_response () : serde_attr =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[serde(rename_all = \"camelCase\")]";
      keys = ["rename_all"]; owner_kind = "container";
      owner = "pub struct FsWatchMissingResponse {" }
  let serde_fs_missing_changed_notification () : serde_attr =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[serde(rename_all = \"camelCase\")]";
      keys = ["rename_all"]; owner_kind = "container";
      owner = "pub struct FsMissingChangedNotification {" }
  let serde_wire_fs_get_metadata_params () : serde_attr =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[serde(rename_all = \"camelCase\")]";
      keys = ["rename_all"]; owner_kind = "container";
      owner = "pub struct WireFsGetMetadataParams {" }
  let serde_follow_symlinks_9 () : serde_attr =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[serde(default, skip_serializing_if = \"Option::is_none\")]";
      keys = ["default"; "skip_serializing_if"]; owner_kind = "field";
      owner = "follow_symlinks: Option<bool>," }
  let serde_fs_get_metadata_response () : serde_attr =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[serde(rename_all = \"camelCase\")]";
      keys = ["rename_all"]; owner_kind = "container";
      owner = "pub struct FsGetMetadataResponse {" }
  let serde_fs_canonicalize_params () : serde_attr =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[serde(rename_all = \"camelCase\")]";
      keys = ["rename_all"]; owner_kind = "container";
      owner = "pub struct FsCanonicalizeParams {" }
  let serde_wire_fs_canonicalize_params () : serde_attr =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[serde(rename_all = \"camelCase\")]";
      keys = ["rename_all"]; owner_kind = "container";
      owner = "pub struct WireFsCanonicalizeParams {" }
  let serde_fs_canonicalize_response () : serde_attr =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[serde(rename_all = \"camelCase\")]";
      keys = ["rename_all"]; owner_kind = "container";
      owner = "pub struct FsCanonicalizeResponse {" }
  let serde_fs_read_directory_params () : serde_attr =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[serde(rename_all = \"camelCase\")]";
      keys = ["rename_all"]; owner_kind = "container";
      owner = "pub struct FsReadDirectoryParams {" }
  let serde_wire_fs_read_directory_params () : serde_attr =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[serde(rename_all = \"camelCase\")]";
      keys = ["rename_all"]; owner_kind = "container";
      owner = "pub struct WireFsReadDirectoryParams {" }
  let serde_fs_read_directory_entry () : serde_attr =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[serde(rename_all = \"camelCase\")]";
      keys = ["rename_all"]; owner_kind = "container";
      owner = "pub struct FsReadDirectoryEntry {" }
  let serde_fs_read_directory_response () : serde_attr =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[serde(rename_all = \"camelCase\")]";
      keys = ["rename_all"]; owner_kind = "container";
      owner = "pub struct FsReadDirectoryResponse {" }
  let serde_fs_walk_params () : serde_attr =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[serde(rename_all = \"camelCase\")]";
      keys = ["rename_all"]; owner_kind = "container";
      owner = "pub struct FsWalkParams {" }
  let serde_wire_fs_walk_params () : serde_attr =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[serde(rename_all = \"camelCase\")]";
      keys = ["rename_all"]; owner_kind = "container";
      owner = "pub struct WireFsWalkParams {" }
  let serde_fs_remove_params () : serde_attr =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[serde(rename_all = \"camelCase\")]";
      keys = ["rename_all"]; owner_kind = "container";
      owner = "pub struct FsRemoveParams {" }
  let serde_follow_symlinks_10 () : serde_attr =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[serde(default, skip_serializing_if = \"Option::is_none\")]";
      keys = ["default"; "skip_serializing_if"]; owner_kind = "field";
      owner = "pub follow_symlinks: Option<bool>," }
  let serde_wire_fs_remove_params () : serde_attr =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[serde(rename_all = \"camelCase\")]";
      keys = ["rename_all"]; owner_kind = "container";
      owner = "pub struct WireFsRemoveParams {" }
  let serde_follow_symlinks_11 () : serde_attr =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[serde(default, skip_serializing_if = \"Option::is_none\")]";
      keys = ["default"; "skip_serializing_if"]; owner_kind = "field";
      owner = "follow_symlinks: Option<bool>," }
  let serde_fs_remove_response () : serde_attr =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[serde(rename_all = \"camelCase\")]";
      keys = ["rename_all"]; owner_kind = "container";
      owner = "pub struct FsRemoveResponse {}" }
  let serde_fs_copy_params () : serde_attr =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[serde(rename_all = \"camelCase\")]";
      keys = ["rename_all"]; owner_kind = "container";
      owner = "pub struct FsCopyParams {" }
  let serde_wire_fs_copy_params () : serde_attr =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[serde(rename_all = \"camelCase\")]";
      keys = ["rename_all"]; owner_kind = "container";
      owner = "pub struct WireFsCopyParams {" }
  let serde_fs_copy_response () : serde_attr =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[serde(rename_all = \"camelCase\")]";
      keys = ["rename_all"]; owner_kind = "container";
      owner = "pub struct FsCopyResponse {}" }
  let serde_capability_roots_discover_params () : serde_attr =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[serde(rename_all = \"camelCase\")]";
      keys = ["rename_all"]; owner_kind = "container";
      owner = "pub struct CapabilityRootsDiscoverParams {" }
  let serde_wire_capability_roots_discover_params () : serde_attr =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[serde(rename_all = \"camelCase\")]";
      keys = ["rename_all"]; owner_kind = "container";
      owner = "pub struct WireCapabilityRootsDiscoverParams {" }
  let serde_capability_root_discover_request () : serde_attr =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[serde(rename_all = \"camelCase\")]";
      keys = ["rename_all"]; owner_kind = "container";
      owner = "pub struct CapabilityRootDiscoverRequest {" }
  let serde_sandbox_2 () : serde_attr =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[serde(default)]";
      keys = ["default"]; owner_kind = "field";
      owner = "pub sandbox: Option<FileSystemSandboxContext>," }
  let serde_wire_capability_root_discover_request () : serde_attr =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[serde(rename_all = \"camelCase\")]";
      keys = ["rename_all"]; owner_kind = "container";
      owner = "pub struct WireCapabilityRootDiscoverRequest {" }
  let serde_capability_roots_discover_response () : serde_attr =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[serde(rename_all = \"camelCase\")]";
      keys = ["rename_all"]; owner_kind = "container";
      owner = "pub struct CapabilityRootsDiscoverResponse {" }
  let serde_capability_text_file () : serde_attr =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[serde(rename_all = \"camelCase\")]";
      keys = ["rename_all"]; owner_kind = "container";
      owner = "pub struct CapabilityTextFile {" }
  let serde_discovered_plugin_files () : serde_attr =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[serde(rename_all = \"camelCase\")]";
      keys = ["rename_all"]; owner_kind = "container";
      owner = "pub struct DiscoveredPluginFiles {" }
  let serde_mcp_config () : serde_attr =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[serde(default)]";
      keys = ["default"]; owner_kind = "field";
      owner = "pub mcp_config: Option<CapabilityTextFile>," }
  let serde_apps_config () : serde_attr =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[serde(default)]";
      keys = ["default"]; owner_kind = "field";
      owner = "pub apps_config: Option<CapabilityTextFile>," }
  let serde_discovered_skill_files () : serde_attr =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[serde(rename_all = \"camelCase\")]";
      keys = ["rename_all"]; owner_kind = "container";
      owner = "pub struct DiscoveredSkillFiles {" }
  let serde_metadata_2 () : serde_attr =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[serde(default)]";
      keys = ["default"]; owner_kind = "field";
      owner = "pub metadata: Option<CapabilityTextFile>," }
  let serde_capability_root_discovery () : serde_attr =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[serde(rename_all = \"camelCase\")]";
      keys = ["rename_all"]; owner_kind = "container";
      owner = "pub struct CapabilityRootDiscovery {" }
  let serde_plugin () : serde_attr =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[serde(default)]";
      keys = ["default"]; owner_kind = "field";
      owner = "pub plugin: Option<DiscoveredPluginFiles>," }
  let serde_skills () : serde_attr =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[serde(default)]";
      keys = ["default"]; owner_kind = "field";
      owner = "pub skills: Vec<DiscoveredSkillFiles>," }
  let serde_namespace_manifests () : serde_attr =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[serde(default)]";
      keys = ["default"]; owner_kind = "field";
      owner = "pub namespace_manifests: Vec<CapabilityTextFile>," }
  let serde_warnings () : serde_attr =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[serde(default)]";
      keys = ["default"]; owner_kind = "field";
      owner = "pub warnings: Vec<String>," }
  let serde_error () : serde_attr =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[serde(default)]";
      keys = ["default"]; owner_kind = "field";
      owner = "pub error: Option<String>," }
  let serde_http_header () : serde_attr =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[serde(rename_all = \"camelCase\")]";
      keys = ["rename_all"]; owner_kind = "container";
      owner = "pub struct HttpHeader {" }
  let serde_value_env_var () : serde_attr =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[serde(default, skip_serializing_if = \"Option::is_none\")]";
      keys = ["default"; "skip_serializing_if"]; owner_kind = "field";
      owner = "pub value_env_var: Option<String>," }
  let serde_http_redirect_policy () : serde_attr =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[serde(rename_all = \"camelCase\")]";
      keys = ["rename_all"]; owner_kind = "container";
      owner = "pub enum HttpRedirectPolicy {" }
  let serde_http_request_params () : serde_attr =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[serde(rename_all = \"camelCase\")]";
      keys = ["rename_all"]; owner_kind = "container";
      owner = "pub struct HttpRequestParams {" }
  let serde_headers () : serde_attr =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[serde(default)]";
      keys = ["default"]; owner_kind = "field";
      owner = "pub headers: Vec<HttpHeader>," }
  let serde_body () : serde_attr =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[serde(default, rename = \"bodyBase64\")]";
      keys = ["default"; "rename"]; owner_kind = "field";
      owner = "pub body: Option<ByteChunk>," }
  let serde_timeout_ms () : serde_attr =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[serde(default, skip_serializing_if = \"Option::is_none\")]";
      keys = ["default"; "skip_serializing_if"]; owner_kind = "field";
      owner = "pub timeout_ms: Option<u64>," }
  let serde_redirect_policy () : serde_attr =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[serde(default)]";
      keys = ["default"]; owner_kind = "field";
      owner = "pub redirect_policy: HttpRedirectPolicy," }
  let serde_stream_response () : serde_attr =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[serde(default)]";
      keys = ["default"]; owner_kind = "field";
      owner = "pub stream_response: bool," }
  let serde_http_request_response () : serde_attr =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[serde(rename_all = \"camelCase\")]";
      keys = ["rename_all"]; owner_kind = "container";
      owner = "pub struct HttpRequestResponse {" }
  let serde_body_2 () : serde_attr =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[serde(rename = \"bodyBase64\")]";
      keys = ["rename"]; owner_kind = "field";
      owner = "pub body: ByteChunk," }
  let serde_http_request_body_delta_notification () : serde_attr =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[serde(rename_all = \"camelCase\")]";
      keys = ["rename_all"]; owner_kind = "container";
      owner = "pub struct HttpRequestBodyDeltaNotification {" }
  let serde_delta () : serde_attr =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[serde(rename = \"deltaBase64\")]";
      keys = ["rename"]; owner_kind = "field";
      owner = "pub delta: ByteChunk," }
  let serde_done () : serde_attr =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[serde(default)]";
      keys = ["default"]; owner_kind = "field";
      owner = "pub done: bool," }
  let serde_error_2 () : serde_attr =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[serde(default)]";
      keys = ["default"]; owner_kind = "field";
      owner = "pub error: Option<String>," }
  let serde_exec_output_stream () : serde_attr =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[serde(rename_all = \"camelCase\")]";
      keys = ["rename_all"]; owner_kind = "container";
      owner = "pub enum ExecOutputStream {" }
  let serde_exec_output_delta_notification () : serde_attr =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[serde(rename_all = \"camelCase\")]";
      keys = ["rename_all"]; owner_kind = "container";
      owner = "pub struct ExecOutputDeltaNotification {" }
  let serde_exec_exited_notification () : serde_attr =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[serde(rename_all = \"camelCase\")]";
      keys = ["rename_all"]; owner_kind = "container";
      owner = "pub struct ExecExitedNotification {" }
  let serde_sandbox_denied_2 () : serde_attr =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[serde(default)]";
      keys = ["default"]; owner_kind = "field";
      owner = "pub sandbox_denied: Option<bool>," }
  let serde_exec_closed_notification () : serde_attr =
    { source = "exec-server-protocol/src/protocol.rs";
      header = "#[serde(rename_all = \"camelCase\")]";
      keys = ["rename_all"]; owner_kind = "container";
      owner = "pub struct ExecClosedNotification {" }
  let all = [
    serde_plugin_reconcile_params (); serde_plugin_reconcile_response ();
    serde_byte_chunk (); serde_byte_chunk_2 (); serde_initialize_params ();
    serde_resume_session_id (); serde_initialize_response ();
    serde_environment_info (); serde_environment_info_2 ();
    serde_executor_version (); serde_provider_id (); serde_cwd ();
    serde_user_home_dir (); serde_platform_os ();
    serde_prepend_path_dirs (); serde_temporary_directories ();
    serde_temp_dir (); serde_capabilities ();
    serde_environment_capabilities (); serde_network_proxy_launch ();
    serde_network_proxy_review_domains ();
    serde_network_proxy_transparent_tcp (); serde_credential_masking ();
    serde_credential_masking_custom_providers ();
    serde_capability_discovery_sandbox (); serde_fs_metadata_batch ();
    serde_fs_watch_missing (); serde_capability_discovery_v2 ();
    serde_plugin_reconcile (); serde_environment_config_read ();
    serde_http_header_env_vars (); serde_sandboxed_file_streaming ();
    serde_file_write_streaming (); serde_shell_snapshot_v2 ();
    serde_windows_mxc (); serde_linux_root_write_preserves_devices ();
    serde_linux_approved_root_write_preserves_restrictions ();
    serde_environment_status (); serde_environment_status_kind ();
    serde_shell_info (); serde_exec_metadata (); serde_thread_id ();
    serde_tool_call_id (); serde_exec_params (); serde_metadata ();
    serde_env_policy (); serde_shell_snapshot (); serde_pipe_stdin ();
    serde_sandbox (); serde_enforce_managed_network ();
    serde_managed_network (); serde_network_proxy ();
    serde_wire_exec_params (); serde_pipe_stdin_2 ();
    serde_enforce_managed_network_2 (); serde_exec_env_policy ();
    serde_shell_snapshot_request (); serde_process_start_error_data ();
    serde_exec_response (); serde_sandbox_type ();
    serde_process_sandbox_type (); serde_read_params ();
    serde_process_output_chunk (); serde_read_response ();
    serde_sandbox_denied (); serde_write_params (); serde_write_status ();
    serde_write_response (); serde_process_signal ();
    serde_signal_params (); serde_signal_response ();
    serde_terminate_params (); serde_graceful ();
    serde_terminate_response (); serde_fs_read_file_params ();
    serde_follow_symlinks (); serde_wire_fs_read_file_params ();
    serde_follow_symlinks_2 (); serde_fs_read_file_response ();
    serde_fs_open_mode (); serde_fs_open_params (); serde_mode ();
    serde_wire_fs_open_params (); serde_mode_2 ();
    serde_fs_open_response (); serde_fs_read_block_params ();
    serde_fs_read_block_response (); serde_fs_write_block_params ();
    serde_fs_write_block_response (); serde_fs_close_params ();
    serde_fs_close_response (); serde_fs_write_file_params ();
    serde_follow_symlinks_3 (); serde_wire_fs_write_file_params ();
    serde_follow_symlinks_4 (); serde_fs_write_file_response ();
    serde_fs_create_directory_params (); serde_follow_symlinks_5 ();
    serde_wire_fs_create_directory_params (); serde_follow_symlinks_6 ();
    serde_fs_create_directory_response (); serde_fs_get_metadata_params ();
    serde_follow_symlinks_7 (); serde_fs_get_metadata_batch_params ();
    serde_follow_symlinks_8 (); serde_fs_get_metadata_batch_response ();
    serde_fs_watch_missing_params (); serde_fs_watch_missing_response ();
    serde_fs_missing_changed_notification ();
    serde_wire_fs_get_metadata_params (); serde_follow_symlinks_9 ();
    serde_fs_get_metadata_response (); serde_fs_canonicalize_params ();
    serde_wire_fs_canonicalize_params (); serde_fs_canonicalize_response ();
    serde_fs_read_directory_params ();
    serde_wire_fs_read_directory_params ();
    serde_fs_read_directory_entry (); serde_fs_read_directory_response ();
    serde_fs_walk_params (); serde_wire_fs_walk_params ();
    serde_fs_remove_params (); serde_follow_symlinks_10 ();
    serde_wire_fs_remove_params (); serde_follow_symlinks_11 ();
    serde_fs_remove_response (); serde_fs_copy_params ();
    serde_wire_fs_copy_params (); serde_fs_copy_response ();
    serde_capability_roots_discover_params ();
    serde_wire_capability_roots_discover_params ();
    serde_capability_root_discover_request (); serde_sandbox_2 ();
    serde_wire_capability_root_discover_request ();
    serde_capability_roots_discover_response ();
    serde_capability_text_file (); serde_discovered_plugin_files ();
    serde_mcp_config (); serde_apps_config ();
    serde_discovered_skill_files (); serde_metadata_2 ();
    serde_capability_root_discovery (); serde_plugin (); serde_skills ();
    serde_namespace_manifests (); serde_warnings (); serde_error ();
    serde_http_header (); serde_value_env_var ();
    serde_http_redirect_policy (); serde_http_request_params ();
    serde_headers (); serde_body (); serde_timeout_ms ();
    serde_redirect_policy (); serde_stream_response ();
    serde_http_request_response (); serde_body_2 ();
    serde_http_request_body_delta_notification (); serde_delta ();
    serde_done (); serde_error_2 (); serde_exec_output_stream ();
    serde_exec_output_delta_notification ();
    serde_exec_exited_notification (); serde_sandbox_denied_2 ();
    serde_exec_closed_notification ();
  ]
end

module ExecServerProtocolSrcRpc = struct
  let serde_request_id () : serde_attr =
    { source = "exec-server-protocol/src/rpc.rs";
      header = "#[serde(untagged)]";
      keys = ["untagged"]; owner_kind = "container";
      owner = "pub enum RequestId {" }
  let serde_jsonrpc_message () : serde_attr =
    { source = "exec-server-protocol/src/rpc.rs";
      header = "#[serde(untagged)]";
      keys = ["untagged"]; owner_kind = "container";
      owner = "pub enum JSONRPCMessage {" }
  let serde_params () : serde_attr =
    { source = "exec-server-protocol/src/rpc.rs";
      header = "#[serde(default, skip_serializing_if = \"Option::is_none\")]";
      keys = ["default"; "skip_serializing_if"]; owner_kind = "field";
      owner = "pub params: Option<serde_json::Value>," }
  let serde_trace () : serde_attr =
    { source = "exec-server-protocol/src/rpc.rs";
      header = "#[serde(default, skip_serializing_if = \"Option::is_none\")]";
      keys = ["default"; "skip_serializing_if"]; owner_kind = "field";
      owner = "pub trace: Option<W3cTraceContext>," }
  let serde_params_2 () : serde_attr =
    { source = "exec-server-protocol/src/rpc.rs";
      header = "#[serde(default, skip_serializing_if = \"Option::is_none\")]";
      keys = ["default"; "skip_serializing_if"]; owner_kind = "field";
      owner = "pub params: Option<serde_json::Value>," }
  let serde_data () : serde_attr =
    { source = "exec-server-protocol/src/rpc.rs";
      header = "#[serde(default, skip_serializing_if = \"Option::is_none\")]";
      keys = ["default"; "skip_serializing_if"]; owner_kind = "field";
      owner = "pub data: Option<serde_json::Value>," }
  let all = [
    serde_request_id (); serde_jsonrpc_message (); serde_params ();
    serde_trace (); serde_params_2 (); serde_data ();
  ]
end

let all_attrs =
  ExecServerProtocolSrcCapabilities.all @ ExecServerProtocolSrcEnvironmentConfig.all @ ExecServerProtocolSrcNetworkPolicy.all @ ExecServerProtocolSrcProcessId.all @ ExecServerProtocolSrcProtocol.all @ ExecServerProtocolSrcRpc.all
let total_keys = total_keys_of all_attrs
