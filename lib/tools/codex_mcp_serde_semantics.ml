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
   the codex-mcp share (40 occurrences) semantic 1:1:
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
let bodied_occurrences = 40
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

module CodexMcpSrcAgentPluginConfig = struct
  let serde_agent_plugin_mcp_file () : serde_attr =
    { source = "codex-mcp/src/agent_plugin_config.rs";
      header = "#[serde(rename_all = \"camelCase\", deny_unknown_fields)]";
      keys = ["rename_all"; "deny_unknown_fields"]; owner_kind = "container";
      owner = "struct AgentPluginMcpFile {" }
  let serde_schema () : serde_attr =
    { source = "codex-mcp/src/agent_plugin_config.rs";
      header = "#[serde(rename = \"$schema\")]";
      keys = ["rename"]; owner_kind = "field";
      owner = "schema: String," }
  let serde_agent_plugin_mcp_server () : serde_attr =
    { source = "codex-mcp/src/agent_plugin_config.rs";
      header = "#[serde(tag = \"type\", deny_unknown_fields)]";
      keys = ["tag"; "deny_unknown_fields"]; owner_kind = "container";
      owner = "enum AgentPluginMcpServer {" }
  let serde_stdio () : serde_attr =
    { source = "codex-mcp/src/agent_plugin_config.rs";
      header = "#[serde(rename = \"stdio\")]";
      keys = ["rename"]; owner_kind = "variant";
      owner = "Stdio {" }
  let serde_args () : serde_attr =
    { source = "codex-mcp/src/agent_plugin_config.rs";
      header = "#[serde(default)]";
      keys = ["default"]; owner_kind = "field";
      owner = "args: Vec<String>," }
  let serde_env () : serde_attr =
    { source = "codex-mcp/src/agent_plugin_config.rs";
      header = "#[serde(default)]";
      keys = ["default"]; owner_kind = "field";
      owner = "env: BTreeMap<String, String>," }
  let serde_streamable_http () : serde_attr =
    { source = "codex-mcp/src/agent_plugin_config.rs";
      header = "#[serde(rename = \"streamable-http\")]";
      keys = ["rename"]; owner_kind = "variant";
      owner = "StreamableHttp {" }
  let serde_sse () : serde_attr =
    { source = "codex-mcp/src/agent_plugin_config.rs";
      header = "#[serde(rename = \"sse\")]";
      keys = ["rename"]; owner_kind = "variant";
      owner = "Sse {" }
  let serde__url () : serde_attr =
    { source = "codex-mcp/src/agent_plugin_config.rs";
      header = "#[serde(rename = \"url\")]";
      keys = ["rename"]; owner_kind = "field";
      owner = "_url: String," }
  let serde__headers () : serde_attr =
    { source = "codex-mcp/src/agent_plugin_config.rs";
      header = "#[serde(rename = \"headers\")]";
      keys = ["rename"]; owner_kind = "field";
      owner = "_headers: Option<BTreeMap<String, String>>," }
  let all = [
    serde_agent_plugin_mcp_file (); serde_schema ();
    serde_agent_plugin_mcp_server (); serde_stdio (); serde_args ();
    serde_env (); serde_streamable_http (); serde_sse (); serde__url ();
    serde__headers ();
  ]
end

module CodexMcpSrcAuthElicitation = struct
  let serde_auth_reason () : serde_attr =
    { source = "codex-mcp/src/auth_elicitation.rs";
      header = "#[serde(skip_serializing_if = \"Option::is_none\")]";
      keys = ["skip_serializing_if"]; owner_kind = "field";
      owner = "auth_reason: Option<&'a str>," }
  let serde_link_id () : serde_attr =
    { source = "codex-mcp/src/auth_elicitation.rs";
      header = "#[serde(skip_serializing_if = \"Option::is_none\")]";
      keys = ["skip_serializing_if"]; owner_kind = "field";
      owner = "link_id: Option<&'a str>," }
  let serde_error_code () : serde_attr =
    { source = "codex-mcp/src/auth_elicitation.rs";
      header = "#[serde(skip_serializing_if = \"Option::is_none\")]";
      keys = ["skip_serializing_if"]; owner_kind = "field";
      owner = "error_code: Option<&'a str>," }
  let serde_error_http_status_code () : serde_attr =
    { source = "codex-mcp/src/auth_elicitation.rs";
      header = "#[serde(skip_serializing_if = \"Option::is_none\")]";
      keys = ["skip_serializing_if"]; owner_kind = "field";
      owner = "error_http_status_code: Option<i64>," }
  let serde_error_action () : serde_attr =
    { source = "codex-mcp/src/auth_elicitation.rs";
      header = "#[serde(skip_serializing_if = \"Option::is_none\")]";
      keys = ["skip_serializing_if"]; owner_kind = "field";
      owner = "error_action: Option<&'a str>," }
  let all = [
    serde_auth_reason (); serde_link_id (); serde_error_code ();
    serde_error_http_status_code (); serde_error_action ();
  ]
end

module CodexMcpSrcConnectionManagerNetworkPolicy = struct
  let serde_network_policy_metadata () : serde_attr =
    { source = "codex-mcp/src/connection_manager/network_policy.rs";
      header = "#[serde(rename_all = \"camelCase\")]";
      keys = ["rename_all"]; owner_kind = "container";
      owner = "pub struct NetworkPolicyMetadata {" }
  let all = [
    serde_network_policy_metadata ();
  ]
end

module CodexMcpSrcParentSocket = struct
  let serde_socket () : serde_attr =
    { source = "codex-mcp/src/parent_socket.rs";
      header = "#[serde(flatten)]";
      keys = ["flatten"]; owner_kind = "field";
      owner = "socket: ParentSocket," }
  let all = [
    serde_socket ();
  ]
end

module CodexMcpSrcPluginConfig = struct
  let serde_plugin_mcp_servers_file () : serde_attr =
    { source = "codex-mcp/src/plugin_config.rs";
      header = "#[serde(rename_all = \"camelCase\")]";
      keys = ["rename_all"]; owner_kind = "container";
      owner = "struct PluginMcpServersFile {" }
  let serde_plugin_mcp_file () : serde_attr =
    { source = "codex-mcp/src/plugin_config.rs";
      header = "#[serde(untagged)]";
      keys = ["untagged"]; owner_kind = "container";
      owner = "enum PluginMcpFile {" }
  let all = [
    serde_plugin_mcp_servers_file (); serde_plugin_mcp_file ();
  ]
end

module CodexMcpSrcResourceClient = struct
  let serde_codex_apps_resource_list_params () : serde_attr =
    { source = "codex-mcp/src/resource_client.rs";
      header = "#[serde(rename_all = \"camelCase\")]";
      keys = ["rename_all"]; owner_kind = "container";
      owner = "pub struct CodexAppsResourceListParams {" }
  let serde_cursor () : serde_attr =
    { source = "codex-mcp/src/resource_client.rs";
      header = "#[serde(skip_serializing_if = \"Option::is_none\")]";
      keys = ["skip_serializing_if"]; owner_kind = "field";
      owner = "pub cursor: Option<String>," }
  let serde_mcp_event_definition () : serde_attr =
    { source = "codex-mcp/src/resource_client.rs";
      header = "#[serde(rename_all = \"camelCase\")]";
      keys = ["rename_all"]; owner_kind = "container";
      owner = "pub struct McpEventDefinition {" }
  let serde_mcp_event_list_result () : serde_attr =
    { source = "codex-mcp/src/resource_client.rs";
      header = "#[serde(rename_all = \"camelCase\")]";
      keys = ["rename_all"]; owner_kind = "container";
      owner = "struct McpEventListResult {" }
  let all = [
    serde_codex_apps_resource_list_params (); serde_cursor ();
    serde_mcp_event_definition (); serde_mcp_event_list_result ();
  ]
end

module CodexMcpSrcSandboxMetadata = struct
  let serde_sandbox_state () : serde_attr =
    { source = "codex-mcp/src/sandbox_metadata.rs";
      header = "#[serde(rename_all = \"camelCase\")]";
      keys = ["rename_all"]; owner_kind = "container";
      owner = "pub struct SandboxState {" }
  let serde_use_legacy_landlock () : serde_attr =
    { source = "codex-mcp/src/sandbox_metadata.rs";
      header = "#[serde(default)]";
      keys = ["default"]; owner_kind = "field";
      owner = "pub use_legacy_landlock: bool," }
  let serde_use_mxc () : serde_attr =
    { source = "codex-mcp/src/sandbox_metadata.rs";
      header = "#[serde(default)]";
      keys = ["default"]; owner_kind = "field";
      owner = "pub use_mxc: bool," }
  let serde_sandbox_launcher () : serde_attr =
    { source = "codex-mcp/src/sandbox_metadata.rs";
      header = "#[serde(rename_all = \"camelCase\")]";
      keys = ["rename_all"]; owner_kind = "container";
      owner = "struct SandboxLauncher {" }
  let all = [
    serde_sandbox_state (); serde_use_legacy_landlock (); serde_use_mxc ();
    serde_sandbox_launcher ();
  ]
end

module CodexMcpSrcServerKey = struct
  let serde_name () : serde_attr =
    { source = "codex-mcp/src/server_key.rs";
      header = "#[serde(rename = \"server_name\")]";
      keys = ["rename"]; owner_kind = "field";
      owner = "name: String," }
  let serde_scoped_environment_id () : serde_attr =
    { source = "codex-mcp/src/server_key.rs";
      header = "#[serde(default, skip_serializing_if = \"Option::is_none\")]";
      keys = ["default"; "skip_serializing_if"]; owner_kind = "field";
      owner = "scoped_environment_id: Option<String>," }
  let all = [
    serde_name (); serde_scoped_environment_id ();
  ]
end

module CodexMcpSrcTools = struct
  let serde_server_key () : serde_attr =
    { source = "codex-mcp/src/tools.rs";
      header = "#[serde(flatten)]";
      keys = ["flatten"]; owner_kind = "field";
      owner = "pub server_key: McpServerKey," }
  let serde_supports_parallel_tool_calls () : serde_attr =
    { source = "codex-mcp/src/tools.rs";
      header = "#[serde(default)]";
      keys = ["default"]; owner_kind = "field";
      owner = "pub supports_parallel_tool_calls: bool," }
  let serde_server_origin () : serde_attr =
    { source = "codex-mcp/src/tools.rs";
      header = "#[serde(default)]";
      keys = ["default"]; owner_kind = "field";
      owner = "pub server_origin: Option<String>," }
  let serde_callable_name () : serde_attr =
    { source = "codex-mcp/src/tools.rs";
      header = "#[serde(rename = \"tool_name\", alias = \"callable_name\")]";
      keys = ["rename"; "alias"]; owner_kind = "field";
      owner = "pub callable_name: String," }
  let serde_callable_namespace () : serde_attr =
    { source = "codex-mcp/src/tools.rs";
      header = "#[serde(rename = \"tool_namespace\", alias = \"callable_namespace\")]";
      keys = ["rename"; "alias"]; owner_kind = "field";
      owner = "pub callable_namespace: String," }
  let serde_namespace_description () : serde_attr =
    { source = "codex-mcp/src/tools.rs";
      header = "#[serde(default, alias = \"connector_description\")]";
      keys = ["default"; "alias"]; owner_kind = "field";
      owner = "pub namespace_description: Option<String>," }
  let serde_openai_file_input_optional_fields () : serde_attr =
    { source = "codex-mcp/src/tools.rs";
      header = "#[serde(default, skip_serializing_if = \"HashMap::is_empty\")]";
      keys = ["default"; "skip_serializing_if"]; owner_kind = "field";
      owner = "pub openai_file_input_optional_fields: HashMap<String, Vec<String>>," }
  let serde_plugin_display_names () : serde_attr =
    { source = "codex-mcp/src/tools.rs";
      header = "#[serde(default)]";
      keys = ["default"]; owner_kind = "field";
      owner = "pub plugin_display_names: Vec<String>," }
  let all = [
    serde_server_key (); serde_supports_parallel_tool_calls ();
    serde_server_origin (); serde_callable_name ();
    serde_callable_namespace (); serde_namespace_description ();
    serde_openai_file_input_optional_fields ();
    serde_plugin_display_names ();
  ]
end

module CodexMcpSrcTrustedAccess = struct
  let serde_verified_access_state () : serde_attr =
    { source = "codex-mcp/src/trusted_access.rs";
      header = "#[serde(rename_all = \"snake_case\")]";
      keys = ["rename_all"]; owner_kind = "container";
      owner = "enum VerifiedAccessState {" }
  let serde_trusted_access_level () : serde_attr =
    { source = "codex-mcp/src/trusted_access.rs";
      header = "#[serde(rename_all = \"snake_case\")]";
      keys = ["rename_all"]; owner_kind = "container";
      owner = "enum TrustedAccessLevel {" }
  let serde_verified_access_source () : serde_attr =
    { source = "codex-mcp/src/trusted_access.rs";
      header = "#[serde(rename_all = \"snake_case\")]";
      keys = ["rename_all"]; owner_kind = "container";
      owner = "enum VerifiedAccessSource {" }
  let all = [
    serde_verified_access_state (); serde_trusted_access_level ();
    serde_verified_access_source ();
  ]
end

let all_attrs =
  CodexMcpSrcAgentPluginConfig.all @ CodexMcpSrcAuthElicitation.all @ CodexMcpSrcConnectionManagerNetworkPolicy.all @ CodexMcpSrcParentSocket.all @ CodexMcpSrcPluginConfig.all @ CodexMcpSrcResourceClient.all @ CodexMcpSrcSandboxMetadata.all @ CodexMcpSrcServerKey.all @ CodexMcpSrcTools.all @ CodexMcpSrcTrustedAccess.all
let total_keys = total_keys_of all_attrs
