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
   the core/tools (core/unified_exec has none) share (73 occurrences) semantic 1:1:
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
let bodied_occurrences = 73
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

module CoreSrcToolsApprovals = struct
  let serde_approval_action () : serde_attr =
    { source = "core/src/tools/approvals.rs";
      header = "#[serde(tag = \"tool\", rename_all = \"snake_case\")]";
      keys = ["tag"; "rename_all"]; owner_kind = "container";
      owner = "pub(crate) enum ApprovalAction {" }
  let serde_hook_command () : serde_attr =
    { source = "core/src/tools/approvals.rs";
      header = "#[serde(skip_serializing)]";
      keys = ["skip_serializing"]; owner_kind = "field";
      owner = "hook_command: String," }
  let serde_additional_permissions_preapproved () : serde_attr =
    { source = "core/src/tools/approvals.rs";
      header = "#[serde(skip)]";
      keys = ["skip"]; owner_kind = "field";
      owner = "additional_permissions_preapproved: bool," }
  let serde_changes () : serde_attr =
    { source = "core/src/tools/approvals.rs";
      header = "#[serde(skip_serializing)]";
      keys = ["skip_serializing"]; owner_kind = "field";
      owner = "changes: Arc<HashMap<String, FileChange>>," }
  let serde_server_key () : serde_attr =
    { source = "core/src/tools/approvals.rs";
      header = "#[serde(skip_serializing)]";
      keys = ["skip_serializing"]; owner_kind = "field";
      owner = "server_key: codex_mcp::McpServerKey," }
  let serde_hook_tool_name () : serde_attr =
    { source = "core/src/tools/approvals.rs";
      header = "#[serde(skip_serializing)]";
      keys = ["skip_serializing"]; owner_kind = "field";
      owner = "hook_tool_name: HookToolName," }
  let serde_prompt_permissions () : serde_attr =
    { source = "core/src/tools/approvals.rs";
      header = "#[serde(skip_serializing)]";
      keys = ["skip_serializing"]; owner_kind = "field";
      owner = "prompt_permissions: Option<(String, Arc<codex_file_system::FileSystemSandboxContext>)>," }
  let serde_hook_command_2 () : serde_attr =
    { source = "core/src/tools/approvals.rs";
      header = "#[serde(skip_serializing)]";
      keys = ["skip_serializing"]; owner_kind = "field";
      owner = "hook_command: String," }
  let serde_hook_run_id () : serde_attr =
    { source = "core/src/tools/approvals.rs";
      header = "#[serde(skip_serializing)]";
      keys = ["skip_serializing"]; owner_kind = "field";
      owner = "hook_run_id: String," }
  let serde_approval_cache_key () : serde_attr =
    { source = "core/src/tools/approvals.rs";
      header = "#[serde(untagged)]";
      keys = ["untagged"]; owner_kind = "container";
      owner = "pub(crate) enum ApprovalCacheKey {" }
  let all = [
    serde_approval_action (); serde_hook_command ();
    serde_additional_permissions_preapproved (); serde_changes ();
    serde_server_key (); serde_hook_tool_name ();
    serde_prompt_permissions (); serde_hook_command_2 ();
    serde_hook_run_id (); serde_approval_cache_key ();
  ]
end

module CoreSrcToolsCodeModeWaitHandler = struct
  let serde_yield_time_ms () : serde_attr =
    { source = "core/src/tools/code_mode/wait_handler.rs";
      header = "#[serde(default = \"default_wait_yield_time_ms\")]";
      keys = ["default"]; owner_kind = "field";
      owner = "yield_time_ms: u64," }
  let serde_max_tokens () : serde_attr =
    { source = "core/src/tools/code_mode/wait_handler.rs";
      header = "#[serde(default)]";
      keys = ["default"]; owner_kind = "field";
      owner = "max_tokens: Option<usize>," }
  let serde_terminate () : serde_attr =
    { source = "core/src/tools/code_mode/wait_handler.rs";
      header = "#[serde(default)]";
      keys = ["default"]; owner_kind = "field";
      owner = "terminate: bool," }
  let all = [
    serde_yield_time_ms (); serde_max_tokens (); serde_terminate ();
  ]
end

module CoreSrcToolsContext = struct
  let serde_chunk_id () : serde_attr =
    { source = "core/src/tools/context.rs";
      header = "#[serde(skip_serializing_if = \"Option::is_none\")]";
      keys = ["skip_serializing_if"]; owner_kind = "field";
      owner = "chunk_id: Option<String>," }
  let serde_exit_code () : serde_attr =
    { source = "core/src/tools/context.rs";
      header = "#[serde(skip_serializing_if = \"Option::is_none\")]";
      keys = ["skip_serializing_if"]; owner_kind = "field";
      owner = "exit_code: Option<i32>," }
  let serde_session_id () : serde_attr =
    { source = "core/src/tools/context.rs";
      header = "#[serde(skip_serializing_if = \"Option::is_none\")]";
      keys = ["skip_serializing_if"]; owner_kind = "field";
      owner = "session_id: Option<i32>," }
  let serde_original_token_count () : serde_attr =
    { source = "core/src/tools/context.rs";
      header = "#[serde(skip_serializing_if = \"Option::is_none\")]";
      keys = ["skip_serializing_if"]; owner_kind = "field";
      owner = "original_token_count: Option<usize>," }
  let all = [
    serde_chunk_id (); serde_exit_code (); serde_session_id ();
    serde_original_token_count ();
  ]
end

module CoreSrcToolsHandlersEnvironmentInfo = struct
  let serde_environment_info_args () : serde_attr =
    { source = "core/src/tools/handlers/environment_info.rs";
      header = "#[serde(deny_unknown_fields)]";
      keys = ["deny_unknown_fields"]; owner_kind = "container";
      owner = "struct EnvironmentInfoArgs {" }
  let all = [
    serde_environment_info_args ();
  ]
end

module CoreSrcToolsHandlersGetAdditionalContext = struct
  let serde_read () : serde_attr =
    { source = "core/src/tools/handlers/get_additional_context.rs";
      header = "#[serde(deny_unknown_fields)]";
      keys = ["deny_unknown_fields"]; owner_kind = "container";
      owner = "struct Read {" }
  let all = [
    serde_read ();
  ]
end

module CoreSrcToolsHandlersListAgentModels = struct
  let serde_list_agent_models_args () : serde_attr =
    { source = "core/src/tools/handlers/list_agent_models.rs";
      header = "#[serde(deny_unknown_fields)]";
      keys = ["deny_unknown_fields"]; owner_kind = "container";
      owner = "struct ListAgentModelsArgs {}" }
  let all = [
    serde_list_agent_models_args ();
  ]
end

module CoreSrcToolsHandlersMcpResource = struct
  let serde_server () : serde_attr =
    { source = "core/src/tools/handlers/mcp_resource.rs";
      header = "#[serde(default)]";
      keys = ["default"]; owner_kind = "field";
      owner = "server: Option<String>," }
  let serde_cursor () : serde_attr =
    { source = "core/src/tools/handlers/mcp_resource.rs";
      header = "#[serde(default)]";
      keys = ["default"]; owner_kind = "field";
      owner = "cursor: Option<String>," }
  let serde_environment_id () : serde_attr =
    { source = "core/src/tools/handlers/mcp_resource.rs";
      header = "#[serde(skip_serializing_if = \"Option::is_none\")]";
      keys = ["skip_serializing_if"]; owner_kind = "field";
      owner = "environment_id: Option<String>," }
  let serde_resource () : serde_attr =
    { source = "core/src/tools/handlers/mcp_resource.rs";
      header = "#[serde(flatten)]";
      keys = ["flatten"]; owner_kind = "field";
      owner = "resource: T," }
  let serde_deferred_resource_server () : serde_attr =
    { source = "core/src/tools/handlers/mcp_resource.rs";
      header = "#[serde(untagged)]";
      keys = ["untagged"]; owner_kind = "container";
      owner = "enum DeferredResourceServer {" }
  let serde_list_resources_payload () : serde_attr =
    { source = "core/src/tools/handlers/mcp_resource.rs";
      header = "#[serde(rename_all = \"camelCase\")]";
      keys = ["rename_all"]; owner_kind = "container";
      owner = "struct ListResourcesPayload {" }
  let serde_server_2 () : serde_attr =
    { source = "core/src/tools/handlers/mcp_resource.rs";
      header = "#[serde(skip_serializing_if = \"Option::is_none\")]";
      keys = ["skip_serializing_if"]; owner_kind = "field";
      owner = "server: Option<String>," }
  let serde_environment_id_2 () : serde_attr =
    { source = "core/src/tools/handlers/mcp_resource.rs";
      header = "#[serde(rename = \"environment_id\", skip_serializing_if = \"Option::is_none\")]";
      keys = ["rename"; "skip_serializing_if"]; owner_kind = "field";
      owner = "environment_id: Option<String>," }
  let serde_next_cursor () : serde_attr =
    { source = "core/src/tools/handlers/mcp_resource.rs";
      header = "#[serde(skip_serializing_if = \"Option::is_none\")]";
      keys = ["skip_serializing_if"]; owner_kind = "field";
      owner = "next_cursor: Option<String>," }
  let serde_deferred_servers () : serde_attr =
    { source = "core/src/tools/handlers/mcp_resource.rs";
      header = "#[serde(skip_serializing_if = \"Vec::is_empty\")]";
      keys = ["skip_serializing_if"]; owner_kind = "field";
      owner = "deferred_servers: Vec<DeferredResourceServer>," }
  let serde_list_resource_templates_payload () : serde_attr =
    { source = "core/src/tools/handlers/mcp_resource.rs";
      header = "#[serde(rename_all = \"camelCase\")]";
      keys = ["rename_all"]; owner_kind = "container";
      owner = "struct ListResourceTemplatesPayload {" }
  let serde_server_3 () : serde_attr =
    { source = "core/src/tools/handlers/mcp_resource.rs";
      header = "#[serde(skip_serializing_if = \"Option::is_none\")]";
      keys = ["skip_serializing_if"]; owner_kind = "field";
      owner = "server: Option<String>," }
  let serde_environment_id_3 () : serde_attr =
    { source = "core/src/tools/handlers/mcp_resource.rs";
      header = "#[serde(rename = \"environment_id\", skip_serializing_if = \"Option::is_none\")]";
      keys = ["rename"; "skip_serializing_if"]; owner_kind = "field";
      owner = "environment_id: Option<String>," }
  let serde_next_cursor_2 () : serde_attr =
    { source = "core/src/tools/handlers/mcp_resource.rs";
      header = "#[serde(skip_serializing_if = \"Option::is_none\")]";
      keys = ["skip_serializing_if"]; owner_kind = "field";
      owner = "next_cursor: Option<String>," }
  let serde_deferred_servers_2 () : serde_attr =
    { source = "core/src/tools/handlers/mcp_resource.rs";
      header = "#[serde(skip_serializing_if = \"Vec::is_empty\")]";
      keys = ["skip_serializing_if"]; owner_kind = "field";
      owner = "deferred_servers: Vec<DeferredResourceServer>," }
  let serde_environment_id_4 () : serde_attr =
    { source = "core/src/tools/handlers/mcp_resource.rs";
      header = "#[serde(skip_serializing_if = \"Option::is_none\")]";
      keys = ["skip_serializing_if"]; owner_kind = "field";
      owner = "environment_id: Option<String>," }
  let serde_result () : serde_attr =
    { source = "core/src/tools/handlers/mcp_resource.rs";
      header = "#[serde(flatten)]";
      keys = ["flatten"]; owner_kind = "field";
      owner = "result: ReadResourceResult," }
  let all = [
    serde_server (); serde_cursor (); serde_environment_id ();
    serde_resource (); serde_deferred_resource_server ();
    serde_list_resources_payload (); serde_server_2 ();
    serde_environment_id_2 (); serde_next_cursor ();
    serde_deferred_servers (); serde_list_resource_templates_payload ();
    serde_server_3 (); serde_environment_id_3 (); serde_next_cursor_2 ();
    serde_deferred_servers_2 (); serde_environment_id_4 (); serde_result ();
  ]
end

module CoreSrcToolsHandlersMultiAgentsSendInput = struct
  let serde_interrupt () : serde_attr =
    { source = "core/src/tools/handlers/multi_agents/send_input.rs";
      header = "#[serde(default)]";
      keys = ["default"]; owner_kind = "field";
      owner = "interrupt: bool," }
  let all = [
    serde_interrupt ();
  ]
end

module CoreSrcToolsHandlersMultiAgentsSpawn = struct
  let serde_fork_context () : serde_attr =
    { source = "core/src/tools/handlers/multi_agents/spawn.rs";
      header = "#[serde(default)]";
      keys = ["default"]; owner_kind = "field";
      owner = "fork_context: bool," }
  let all = [
    serde_fork_context ();
  ]
end

module CoreSrcToolsHandlersMultiAgentsWait = struct
  let serde_targets () : serde_attr =
    { source = "core/src/tools/handlers/multi_agents/wait.rs";
      header = "#[serde(default)]";
      keys = ["default"]; owner_kind = "field";
      owner = "targets: Vec<String>," }
  let all = [
    serde_targets ();
  ]
end

module CoreSrcToolsHandlersMultiAgentsV2InterruptAgent = struct
  let serde_interrupt_agent_args () : serde_attr =
    { source = "core/src/tools/handlers/multi_agents_v2/interrupt_agent.rs";
      header = "#[serde(deny_unknown_fields)]";
      keys = ["deny_unknown_fields"]; owner_kind = "container";
      owner = "struct InterruptAgentArgs {" }
  let all = [
    serde_interrupt_agent_args ();
  ]
end

module CoreSrcToolsHandlersMultiAgentsV2ListAgents = struct
  let serde_list_agents_args () : serde_attr =
    { source = "core/src/tools/handlers/multi_agents_v2/list_agents.rs";
      header = "#[serde(deny_unknown_fields)]";
      keys = ["deny_unknown_fields"]; owner_kind = "container";
      owner = "struct ListAgentsArgs {" }
  let all = [
    serde_list_agents_args ();
  ]
end

module CoreSrcToolsHandlersMultiAgentsV2MessageTool = struct
  let serde_send_message_args () : serde_attr =
    { source = "core/src/tools/handlers/multi_agents_v2/message_tool.rs";
      header = "#[serde(deny_unknown_fields)]";
      keys = ["deny_unknown_fields"]; owner_kind = "container";
      owner = "pub(crate) struct SendMessageArgs {" }
  let serde_followup_task_args () : serde_attr =
    { source = "core/src/tools/handlers/multi_agents_v2/message_tool.rs";
      header = "#[serde(deny_unknown_fields)]";
      keys = ["deny_unknown_fields"]; owner_kind = "container";
      owner = "pub(crate) struct FollowupTaskArgs {" }
  let all = [
    serde_send_message_args (); serde_followup_task_args ();
  ]
end

module CoreSrcToolsHandlersMultiAgentsV2Spawn = struct
  let serde_spawn_agent_args () : serde_attr =
    { source = "core/src/tools/handlers/multi_agents_v2/spawn.rs";
      header = "#[serde(deny_unknown_fields)]";
      keys = ["deny_unknown_fields"]; owner_kind = "container";
      owner = "struct SpawnAgentArgs {" }
  let serde_environment_ids () : serde_attr =
    { source = "core/src/tools/handlers/multi_agents_v2/spawn.rs";
      header = "#[serde(default, deserialize_with = \"deserialize_environment_ids\")]";
      keys = ["default"; "deserialize_with"]; owner_kind = "field";
      owner = "environment_ids: Option<Vec<String>>," }
  let serde_spawn_agent_result () : serde_attr =
    { source = "core/src/tools/handlers/multi_agents_v2/spawn.rs";
      header = "#[serde(untagged)]";
      keys = ["untagged"]; owner_kind = "container";
      owner = "pub(crate) enum SpawnAgentResult {" }
  let all = [
    serde_spawn_agent_args (); serde_environment_ids ();
    serde_spawn_agent_result ();
  ]
end

module CoreSrcToolsHandlersMultiAgentsV2Wait = struct
  let serde_wait_args () : serde_attr =
    { source = "core/src/tools/handlers/multi_agents_v2/wait.rs";
      header = "#[serde(deny_unknown_fields)]";
      keys = ["deny_unknown_fields"]; owner_kind = "container";
      owner = "struct WaitArgs {" }
  let all = [
    serde_wait_args ();
  ]
end

module CoreSrcToolsHandlersRequestPermissions = struct
  let serde_environment_id () : serde_attr =
    { source = "core/src/tools/handlers/request_permissions.rs";
      header = "#[serde(alias = \"environmentId\")]";
      keys = ["alias"]; owner_kind = "field";
      owner = "environment_id: Option<String>," }
  let all = [
    serde_environment_id ();
  ]
end

module CoreSrcToolsHandlersRequestPluginInstall = struct
  let serde_plugin_id () : serde_attr =
    { source = "core/src/tools/handlers/request_plugin_install.rs";
      header = "#[serde(alias = \"tool_id\")]";
      keys = ["alias"]; owner_kind = "field";
      owner = "plugin_id: String," }
  let all = [
    serde_plugin_id ();
  ]
end

module CoreSrcToolsHandlersRequestUserInputAsync = struct
  let serde_request_user_input_async_args () : serde_attr =
    { source = "core/src/tools/handlers/request_user_input_async.rs";
      header = "#[serde(deny_unknown_fields)]";
      keys = ["deny_unknown_fields"]; owner_kind = "container";
      owner = "struct RequestUserInputAsyncArgs {" }
  let all = [
    serde_request_user_input_async_args ();
  ]
end

module CoreSrcToolsHandlersSendMessageToUserAsync = struct
  let serde_send_message_to_user_async_args () : serde_attr =
    { source = "core/src/tools/handlers/send_message_to_user_async.rs";
      header = "#[serde(deny_unknown_fields)]";
      keys = ["deny_unknown_fields"]; owner_kind = "container";
      owner = "struct SendMessageToUserAsyncArgs {" }
  let all = [
    serde_send_message_to_user_async_args ();
  ]
end

module CoreSrcToolsHandlersSleep = struct
  let serde_sleep_args () : serde_attr =
    { source = "core/src/tools/handlers/sleep.rs";
      header = "#[serde(deny_unknown_fields)]";
      keys = ["deny_unknown_fields"]; owner_kind = "container";
      owner = "struct SleepArgs {" }
  let all = [
    serde_sleep_args ();
  ]
end

module CoreSrcToolsHandlersTestSync = struct
  let serde_timeout_ms () : serde_attr =
    { source = "core/src/tools/handlers/test_sync.rs";
      header = "#[serde(default = \"default_timeout_ms\")]";
      keys = ["default"]; owner_kind = "field";
      owner = "timeout_ms: u64," }
  let serde_sleep_before_ms () : serde_attr =
    { source = "core/src/tools/handlers/test_sync.rs";
      header = "#[serde(default)]";
      keys = ["default"]; owner_kind = "field";
      owner = "sleep_before_ms: Option<u64>," }
  let serde_sleep_after_ms () : serde_attr =
    { source = "core/src/tools/handlers/test_sync.rs";
      header = "#[serde(default)]";
      keys = ["default"]; owner_kind = "field";
      owner = "sleep_after_ms: Option<u64>," }
  let serde_barrier () : serde_attr =
    { source = "core/src/tools/handlers/test_sync.rs";
      header = "#[serde(default)]";
      keys = ["default"]; owner_kind = "field";
      owner = "barrier: Option<BarrierArgs>," }
  let serde_wait_for_git_enrichment () : serde_attr =
    { source = "core/src/tools/handlers/test_sync.rs";
      header = "#[serde(default)]";
      keys = ["default"]; owner_kind = "field";
      owner = "wait_for_git_enrichment: bool," }
  let all = [
    serde_timeout_ms (); serde_sleep_before_ms (); serde_sleep_after_ms ();
    serde_barrier (); serde_wait_for_git_enrichment ();
  ]
end

module CoreSrcToolsHandlersUnifiedExec = struct
  let serde_shell () : serde_attr =
    { source = "core/src/tools/handlers/unified_exec.rs";
      header = "#[serde(default)]";
      keys = ["default"]; owner_kind = "field";
      owner = "shell: Option<String>," }
  let serde_login () : serde_attr =
    { source = "core/src/tools/handlers/unified_exec.rs";
      header = "#[serde(default)]";
      keys = ["default"]; owner_kind = "field";
      owner = "login: Option<bool>," }
  let serde_tty () : serde_attr =
    { source = "core/src/tools/handlers/unified_exec.rs";
      header = "#[serde(default = \"default_tty\")]";
      keys = ["default"]; owner_kind = "field";
      owner = "tty: bool," }
  let serde_yield_time_ms () : serde_attr =
    { source = "core/src/tools/handlers/unified_exec.rs";
      header = "#[serde(default = \"default_exec_yield_time_ms\")]";
      keys = ["default"]; owner_kind = "field";
      owner = "yield_time_ms: u64," }
  let serde_timeout_ms () : serde_attr =
    { source = "core/src/tools/handlers/unified_exec.rs";
      header = "#[serde(default)]";
      keys = ["default"]; owner_kind = "field";
      owner = "timeout_ms: Option<u64>," }
  let serde_max_output_tokens () : serde_attr =
    { source = "core/src/tools/handlers/unified_exec.rs";
      header = "#[serde(default)]";
      keys = ["default"]; owner_kind = "field";
      owner = "max_output_tokens: Option<usize>," }
  let serde_sandbox_permissions () : serde_attr =
    { source = "core/src/tools/handlers/unified_exec.rs";
      header = "#[serde(default)]";
      keys = ["default"]; owner_kind = "field";
      owner = "sandbox_permissions: Option<SandboxPermissions>," }
  let serde_additional_permissions () : serde_attr =
    { source = "core/src/tools/handlers/unified_exec.rs";
      header = "#[serde(default)]";
      keys = ["default"]; owner_kind = "field";
      owner = "additional_permissions: Option<AdditionalPermissionProfile>," }
  let serde_justification () : serde_attr =
    { source = "core/src/tools/handlers/unified_exec.rs";
      header = "#[serde(default)]";
      keys = ["default"]; owner_kind = "field";
      owner = "justification: Option<String>," }
  let serde_prefix_rule () : serde_attr =
    { source = "core/src/tools/handlers/unified_exec.rs";
      header = "#[serde(default)]";
      keys = ["default"]; owner_kind = "field";
      owner = "prefix_rule: Option<Vec<String>>," }
  let serde_workdir () : serde_attr =
    { source = "core/src/tools/handlers/unified_exec.rs";
      header = "#[serde(default)]";
      keys = ["default"]; owner_kind = "field";
      owner = "workdir: Option<String>," }
  let all = [
    serde_shell (); serde_login (); serde_tty (); serde_yield_time_ms ();
    serde_timeout_ms (); serde_max_output_tokens ();
    serde_sandbox_permissions (); serde_additional_permissions ();
    serde_justification (); serde_prefix_rule (); serde_workdir ();
  ]
end

module CoreSrcToolsHandlersUnifiedExecWriteStdin = struct
  let serde_chars () : serde_attr =
    { source = "core/src/tools/handlers/unified_exec/write_stdin.rs";
      header = "#[serde(default)]";
      keys = ["default"]; owner_kind = "field";
      owner = "chars: String," }
  let serde_yield_time_ms () : serde_attr =
    { source = "core/src/tools/handlers/unified_exec/write_stdin.rs";
      header = "#[serde(default = \"super::default_write_stdin_yield_time_ms\")]";
      keys = ["default"]; owner_kind = "field";
      owner = "yield_time_ms: u64," }
  let serde_max_output_tokens () : serde_attr =
    { source = "core/src/tools/handlers/unified_exec/write_stdin.rs";
      header = "#[serde(default)]";
      keys = ["default"]; owner_kind = "field";
      owner = "max_output_tokens: Option<usize>," }
  let all = [
    serde_chars (); serde_yield_time_ms (); serde_max_output_tokens ();
  ]
end

module CoreSrcToolsHandlersWaitForEnvironment = struct
  let serde_wait_for_environment_args () : serde_attr =
    { source = "core/src/tools/handlers/wait_for_environment.rs";
      header = "#[serde(deny_unknown_fields)]";
      keys = ["deny_unknown_fields"]; owner_kind = "container";
      owner = "struct WaitForEnvironmentArgs {" }
  let all = [
    serde_wait_for_environment_args ();
  ]
end

let all_attrs =
  CoreSrcToolsApprovals.all @ CoreSrcToolsCodeModeWaitHandler.all @ CoreSrcToolsContext.all @ CoreSrcToolsHandlersEnvironmentInfo.all @ CoreSrcToolsHandlersGetAdditionalContext.all @ CoreSrcToolsHandlersListAgentModels.all @ CoreSrcToolsHandlersMcpResource.all @ CoreSrcToolsHandlersMultiAgentsSendInput.all @ CoreSrcToolsHandlersMultiAgentsSpawn.all @ CoreSrcToolsHandlersMultiAgentsWait.all @ CoreSrcToolsHandlersMultiAgentsV2InterruptAgent.all @ CoreSrcToolsHandlersMultiAgentsV2ListAgents.all @ CoreSrcToolsHandlersMultiAgentsV2MessageTool.all @ CoreSrcToolsHandlersMultiAgentsV2Spawn.all @ CoreSrcToolsHandlersMultiAgentsV2Wait.all @ CoreSrcToolsHandlersRequestPermissions.all @ CoreSrcToolsHandlersRequestPluginInstall.all @ CoreSrcToolsHandlersRequestUserInputAsync.all @ CoreSrcToolsHandlersSendMessageToUserAsync.all @ CoreSrcToolsHandlersSleep.all @ CoreSrcToolsHandlersTestSync.all @ CoreSrcToolsHandlersUnifiedExec.all @ CoreSrcToolsHandlersUnifiedExecWriteStdin.all @ CoreSrcToolsHandlersWaitForEnvironment.all
let total_keys = total_keys_of all_attrs
