(* Completeness deepening round 21 (2026-12-25, tools
   line): remaining named surface is 0 and the fn,
   non-fn item, impl-block and module-declaration
   layers are closed, so this round opens the
   re-export layer -- every [pub use] / [pub(crate)
   use] / [pub(super) use] declaration, the public
   type/name surface each owning crate presents.
   Masked census over the 18 owning crates (upstream
   52baeae; registry/selftest/named-surface text
   excluded; string/comment/char-literal masked)
   finds 688 re-export declarations (590 pub, 94
   pub(crate), 4 pub(super); 53 source files; 9 glob,
   21 aliased, no grouped use trees -- rustfmt has
   split every group into single-leaf declarations,
   so 688 leaves; 3 with an immediately preceding
   attribute/doc line), every header absent verbatim
   from occx/lib/tools body text, and an anywhere
   (not only line-start) recount also finds 688, so
   the denominator has no inline remainder.  This
   module bodies the core/tools + core/unified_exec share
   (81 occurrences) semantic 1:1: each
   declaration is a real binding returning its
   source, visibility, attributes verbatim,
   declaration header verbatim (whitespace
   collapsed), the use-tree root segment and the
   expanded leaf paths (alias kept as [path as
   name], glob kept as [path::*]).  Host effects
   stay with the caller via [run]'s check callback.
   ococ overlap: ococ has no re-export surface;
   registered only, no replacement.  Private [use]
   imports are the next, much larger layer and are
   not claimed here. *)

type reexport_decl = {
  source : string; visibility : string;
  attributes : string list; header : string;
  root : string; leaves : string list; }
let bodied_occurrences = 81
let run ~check decl = check decl
let count_visibility vis decls =
  List.length (List.filter (fun d -> d.visibility = vis) decls)
let public_decls decls =
  List.filter (fun d -> d.visibility = "pub") decls
let crate_decls decls =
  List.filter (fun d -> d.visibility = "pub(crate)") decls
let find_root root decls =
  List.filter (fun d -> d.root = root) decls
let exported_name decl =
  match decl.leaves with
  | [] -> ""
  | leaf :: _ ->
      let base =
        let rec find_as i =
          if i + 4 > String.length leaf then None
          else if String.sub leaf i 4 = " as " then Some i
          else find_as (i + 1)
        in
        match find_as 0 with
        | Some i ->
            String.sub leaf (i + 4) (String.length leaf - i - 4)
        | None -> leaf
      in
      (match String.rindex_opt base ':' with
       | Some i -> String.sub base (i + 1) (String.length base - i - 1)
       | None -> base)
let find_export name decls =
  List.filter (fun d -> exported_name d = name) decls
let is_glob decl =
  List.exists
    (fun l ->
      let n = String.length l in
      n >= 3 && String.sub l (n - 3) 3 = "::*")
    decl.leaves
let is_alias decl =
  List.exists
    (fun l ->
      let rec go i =
        i + 4 <= String.length l
        && (String.sub l i 4 = " as " || go (i + 1))
      in
      go 0)
    decl.leaves
let total_leaves_of decls =
  List.fold_left (fun acc d -> acc + List.length d.leaves) 0 decls


module CoreSrcToolsCodeModeMod = struct
  let use_codemodeexecutehandler () : reexport_decl =
    { source = "core/src/tools/code_mode/mod.rs"; visibility = "pub(crate)";
      attributes = [];
      header = "pub(crate) use execute_handler::CodeModeExecuteHandler;";
      root = "execute_handler"; leaves = ["execute_handler::CodeModeExecuteHandler"] }
  let use_code_mode_schema_options () : reexport_decl =
    { source = "core/src/tools/code_mode/mod.rs"; visibility = "pub(crate)";
      attributes = [];
      header = "pub(crate) use tool_definitions::code_mode_schema_options;";
      root = "tool_definitions"; leaves = ["tool_definitions::code_mode_schema_options"] }
  let use_prepare_code_mode_tool_definitions () : reexport_decl =
    { source = "core/src/tools/code_mode/mod.rs"; visibility = "pub(crate)";
      attributes = [];
      header = "pub(crate) use tool_definitions::prepare_code_mode_tool_definitions;";
      root = "tool_definitions"; leaves = ["tool_definitions::prepare_code_mode_tool_definitions"] }
  let use_codemodewaithandler () : reexport_decl =
    { source = "core/src/tools/code_mode/mod.rs"; visibility = "pub(crate)";
      attributes = [];
      header = "pub(crate) use wait_handler::CodeModeWaitHandler;";
      root = "wait_handler"; leaves = ["wait_handler::CodeModeWaitHandler"] }
  let all = [
    use_codemodeexecutehandler ();
    use_code_mode_schema_options ();
    use_prepare_code_mode_tool_definitions ();
    use_codemodewaithandler ();
  ]
end

module CoreSrcToolsContext = struct
  let use_tooloutput () : reexport_decl =
    { source = "core/src/tools/context.rs"; visibility = "pub";
      attributes = [];
      header = "pub use codex_tools::ToolOutput;";
      root = "codex_tools"; leaves = ["codex_tools::ToolOutput"] }
  let use_toolpayload () : reexport_decl =
    { source = "core/src/tools/context.rs"; visibility = "pub";
      attributes = [];
      header = "pub use codex_tools::ToolPayload;";
      root = "codex_tools"; leaves = ["codex_tools::ToolPayload"] }
  let all = [
    use_tooloutput ();
    use_toolpayload ();
  ]
end

module CoreSrcToolsHandlersMcpResource = struct
  let use_listmcpresourcetemplateshandler () : reexport_decl =
    { source = "core/src/tools/handlers/mcp_resource.rs"; visibility = "pub";
      attributes = [];
      header = "pub use list_mcp_resource_templates::ListMcpResourceTemplatesHandler;";
      root = "list_mcp_resource_templates"; leaves = ["list_mcp_resource_templates::ListMcpResourceTemplatesHandler"] }
  let use_listmcpresourceshandler () : reexport_decl =
    { source = "core/src/tools/handlers/mcp_resource.rs"; visibility = "pub";
      attributes = [];
      header = "pub use list_mcp_resources::ListMcpResourcesHandler;";
      root = "list_mcp_resources"; leaves = ["list_mcp_resources::ListMcpResourcesHandler"] }
  let use_readmcpresourcehandler () : reexport_decl =
    { source = "core/src/tools/handlers/mcp_resource.rs"; visibility = "pub";
      attributes = [];
      header = "pub use read_mcp_resource::ReadMcpResourceHandler;";
      root = "read_mcp_resource"; leaves = ["read_mcp_resource::ReadMcpResourceHandler"] }
  let all = [
    use_listmcpresourcetemplateshandler ();
    use_listmcpresourceshandler ();
    use_readmcpresourcehandler ();
  ]
end

module CoreSrcToolsHandlersMod = struct
  let use_codemodeexecutehandler () : reexport_decl =
    { source = "core/src/tools/handlers/mod.rs"; visibility = "pub(crate)";
      attributes = [];
      header = "pub(crate) use crate::tools::code_mode::CodeModeExecuteHandler;";
      root = "crate"; leaves = ["crate::tools::code_mode::CodeModeExecuteHandler"] }
  let use_codemodewaithandler () : reexport_decl =
    { source = "core/src/tools/handlers/mod.rs"; visibility = "pub(crate)";
      attributes = [];
      header = "pub(crate) use crate::tools::code_mode::CodeModeWaitHandler;";
      root = "crate"; leaves = ["crate::tools::code_mode::CodeModeWaitHandler"] }
  let use_applypatchhandler () : reexport_decl =
    { source = "core/src/tools/handlers/mod.rs"; visibility = "pub";
      attributes = [];
      header = "pub use apply_patch::ApplyPatchHandler;";
      root = "apply_patch"; leaves = ["apply_patch::ApplyPatchHandler"] }
  let use_configtool () : reexport_decl =
    { source = "core/src/tools/handlers/mod.rs"; visibility = "pub(crate)";
      attributes = [];
      header = "pub(crate) use config::ConfigTool;";
      root = "config"; leaves = ["config::ConfigTool"] }
  let use_currenttimehandler () : reexport_decl =
    { source = "core/src/tools/handlers/mod.rs"; visibility = "pub";
      attributes = [];
      header = "pub use current_time::CurrentTimeHandler;";
      root = "current_time"; leaves = ["current_time::CurrentTimeHandler"] }
  let use_dynamictoolhandler () : reexport_decl =
    { source = "core/src/tools/handlers/mod.rs"; visibility = "pub";
      attributes = [];
      header = "pub use dynamic::DynamicToolHandler;";
      root = "dynamic"; leaves = ["dynamic::DynamicToolHandler"] }
  let use_environmentinfohandler () : reexport_decl =
    { source = "core/src/tools/handlers/mod.rs"; visibility = "pub(crate)";
      attributes = [];
      header = "pub(crate) use environment_info::EnvironmentInfoHandler;";
      root = "environment_info"; leaves = ["environment_info::EnvironmentInfoHandler"] }
  let use_getcontextremaininghandler () : reexport_decl =
    { source = "core/src/tools/handlers/mod.rs"; visibility = "pub";
      attributes = [];
      header = "pub use get_context_remaining::GetContextRemainingHandler;";
      root = "get_context_remaining"; leaves = ["get_context_remaining::GetContextRemainingHandler"] }
  let use_listavailablepluginstoinstallhandler () : reexport_decl =
    { source = "core/src/tools/handlers/mod.rs"; visibility = "pub";
      attributes = [];
      header = "pub use list_available_plugins_to_install::ListAvailablePluginsToInstallHandler;";
      root = "list_available_plugins_to_install"; leaves = ["list_available_plugins_to_install::ListAvailablePluginsToInstallHandler"] }
  let use_mcphandler () : reexport_decl =
    { source = "core/src/tools/handlers/mod.rs"; visibility = "pub";
      attributes = [];
      header = "pub use mcp::McpHandler;";
      root = "mcp"; leaves = ["mcp::McpHandler"] }
  let use_mcphandlerdefinition () : reexport_decl =
    { source = "core/src/tools/handlers/mod.rs"; visibility = "pub(crate)";
      attributes = [];
      header = "pub(crate) use mcp::McpHandlerDefinition;";
      root = "mcp"; leaves = ["mcp::McpHandlerDefinition"] }
  let use_listmcpresourcetemplateshandler () : reexport_decl =
    { source = "core/src/tools/handlers/mod.rs"; visibility = "pub";
      attributes = [];
      header = "pub use mcp_resource::ListMcpResourceTemplatesHandler;";
      root = "mcp_resource"; leaves = ["mcp_resource::ListMcpResourceTemplatesHandler"] }
  let use_listmcpresourceshandler () : reexport_decl =
    { source = "core/src/tools/handlers/mod.rs"; visibility = "pub";
      attributes = [];
      header = "pub use mcp_resource::ListMcpResourcesHandler;";
      root = "mcp_resource"; leaves = ["mcp_resource::ListMcpResourcesHandler"] }
  let use_readmcpresourcehandler () : reexport_decl =
    { source = "core/src/tools/handlers/mod.rs"; visibility = "pub";
      attributes = [];
      header = "pub use mcp_resource::ReadMcpResourceHandler;";
      root = "mcp_resource"; leaves = ["mcp_resource::ReadMcpResourceHandler"] }
  let use_newcontextwindowhandler () : reexport_decl =
    { source = "core/src/tools/handlers/mod.rs"; visibility = "pub";
      attributes = [];
      header = "pub use new_context_window::NewContextWindowHandler;";
      root = "new_context_window"; leaves = ["new_context_window::NewContextWindowHandler"] }
  let use_planhandler () : reexport_decl =
    { source = "core/src/tools/handlers/mod.rs"; visibility = "pub";
      attributes = [];
      header = "pub use plan::PlanHandler;";
      root = "plan"; leaves = ["plan::PlanHandler"] }
  let use_preparedpermissionrequest () : reexport_decl =
    { source = "core/src/tools/handlers/mod.rs"; visibility = "pub(crate)";
      attributes = [];
      header = "pub(crate) use request_permissions::PreparedPermissionRequest;";
      root = "request_permissions"; leaves = ["request_permissions::PreparedPermissionRequest"] }
  let use_requestpermissionshandler () : reexport_decl =
    { source = "core/src/tools/handlers/mod.rs"; visibility = "pub";
      attributes = [];
      header = "pub use request_permissions::RequestPermissionsHandler;";
      root = "request_permissions"; leaves = ["request_permissions::RequestPermissionsHandler"] }
  let use_requestplugininstallhandler () : reexport_decl =
    { source = "core/src/tools/handlers/mod.rs"; visibility = "pub";
      attributes = [];
      header = "pub use request_plugin_install::RequestPluginInstallHandler;";
      root = "request_plugin_install"; leaves = ["request_plugin_install::RequestPluginInstallHandler"] }
  let use_requestuserinputhandler () : reexport_decl =
    { source = "core/src/tools/handlers/mod.rs"; visibility = "pub";
      attributes = [];
      header = "pub use request_user_input::RequestUserInputHandler;";
      root = "request_user_input"; leaves = ["request_user_input::RequestUserInputHandler"] }
  let use_requestuserinputasynchandler () : reexport_decl =
    { source = "core/src/tools/handlers/mod.rs"; visibility = "pub";
      attributes = [];
      header = "pub use request_user_input_async::RequestUserInputAsyncHandler;";
      root = "request_user_input_async"; leaves = ["request_user_input_async::RequestUserInputAsyncHandler"] }
  let use_sendmessagetouserasynchandler () : reexport_decl =
    { source = "core/src/tools/handlers/mod.rs"; visibility = "pub";
      attributes = [];
      header = "pub use send_message_to_user_async::SendMessageToUserAsyncHandler;";
      root = "send_message_to_user_async"; leaves = ["send_message_to_user_async::SendMessageToUserAsyncHandler"] }
  let use_sleephandler () : reexport_decl =
    { source = "core/src/tools/handlers/mod.rs"; visibility = "pub";
      attributes = [];
      header = "pub use sleep::SleepHandler;";
      root = "sleep"; leaves = ["sleep::SleepHandler"] }
  let use_testsynchandler () : reexport_decl =
    { source = "core/src/tools/handlers/mod.rs"; visibility = "pub";
      attributes = [];
      header = "pub use test_sync::TestSyncHandler;";
      root = "test_sync"; leaves = ["test_sync::TestSyncHandler"] }
  let use_toolsearchhandlercache () : reexport_decl =
    { source = "core/src/tools/handlers/mod.rs"; visibility = "pub(crate)";
      attributes = [];
      header = "pub(crate) use tool_search::ToolSearchHandlerCache;";
      root = "tool_search"; leaves = ["tool_search::ToolSearchHandlerCache"] }
  let use_execcommandhandler () : reexport_decl =
    { source = "core/src/tools/handlers/mod.rs"; visibility = "pub";
      attributes = [];
      header = "pub use unified_exec::ExecCommandHandler;";
      root = "unified_exec"; leaves = ["unified_exec::ExecCommandHandler"] }
  let use_execcommandhandleroptions () : reexport_decl =
    { source = "core/src/tools/handlers/mod.rs"; visibility = "pub(crate)";
      attributes = [];
      header = "pub(crate) use unified_exec::ExecCommandHandlerOptions;";
      root = "unified_exec"; leaves = ["unified_exec::ExecCommandHandlerOptions"] }
  let use_writestdinhandler () : reexport_decl =
    { source = "core/src/tools/handlers/mod.rs"; visibility = "pub";
      attributes = [];
      header = "pub use unified_exec::WriteStdinHandler;";
      root = "unified_exec"; leaves = ["unified_exec::WriteStdinHandler"] }
  let use_viewimagehandler () : reexport_decl =
    { source = "core/src/tools/handlers/mod.rs"; visibility = "pub";
      attributes = [];
      header = "pub use view_image::ViewImageHandler;";
      root = "view_image"; leaves = ["view_image::ViewImageHandler"] }
  let use_waitforenvironmenthandler () : reexport_decl =
    { source = "core/src/tools/handlers/mod.rs"; visibility = "pub(crate)";
      attributes = [];
      header = "pub(crate) use wait_for_environment::WaitForEnvironmentHandler;";
      root = "wait_for_environment"; leaves = ["wait_for_environment::WaitForEnvironmentHandler"] }
  let use_waitforenvironmenttoolconfig () : reexport_decl =
    { source = "core/src/tools/handlers/mod.rs"; visibility = "pub";
      attributes = [];
      header = "pub use wait_for_environment::WaitForEnvironmentToolConfig;";
      root = "wait_for_environment"; leaves = ["wait_for_environment::WaitForEnvironmentToolConfig"] }
  let all = [
    use_codemodeexecutehandler ();
    use_codemodewaithandler ();
    use_applypatchhandler ();
    use_configtool ();
    use_currenttimehandler ();
    use_dynamictoolhandler ();
    use_environmentinfohandler ();
    use_getcontextremaininghandler ();
    use_listavailablepluginstoinstallhandler ();
    use_mcphandler ();
    use_mcphandlerdefinition ();
    use_listmcpresourcetemplateshandler ();
    use_listmcpresourceshandler ();
    use_readmcpresourcehandler ();
    use_newcontextwindowhandler ();
    use_planhandler ();
    use_preparedpermissionrequest ();
    use_requestpermissionshandler ();
    use_requestplugininstallhandler ();
    use_requestuserinputhandler ();
    use_requestuserinputasynchandler ();
    use_sendmessagetouserasynchandler ();
    use_sleephandler ();
    use_testsynchandler ();
    use_toolsearchhandlercache ();
    use_execcommandhandler ();
    use_execcommandhandleroptions ();
    use_writestdinhandler ();
    use_viewimagehandler ();
    use_waitforenvironmenthandler ();
    use_waitforenvironmenttoolconfig ();
  ]
end

module CoreSrcToolsHandlersMultiAgents = struct
  let use_glob_multi_agents_common () : reexport_decl =
    { source = "core/src/tools/handlers/multi_agents.rs"; visibility = "pub(crate)";
      attributes = [];
      header = "pub(crate) use crate::tools::handlers::multi_agents_common::*;";
      root = "crate"; leaves = ["crate::tools::handlers::multi_agents_common::*"] }
  let use_closeagenthandler () : reexport_decl =
    { source = "core/src/tools/handlers/multi_agents.rs"; visibility = "pub(crate)";
      attributes = [];
      header = "pub(crate) use close_agent::Handler as CloseAgentHandler;";
      root = "close_agent"; leaves = ["close_agent::Handler as CloseAgentHandler"] }
  let use_resumeagenthandler () : reexport_decl =
    { source = "core/src/tools/handlers/multi_agents.rs"; visibility = "pub(crate)";
      attributes = [];
      header = "pub(crate) use resume_agent::Handler as ResumeAgentHandler;";
      root = "resume_agent"; leaves = ["resume_agent::Handler as ResumeAgentHandler"] }
  let use_sendinputhandler () : reexport_decl =
    { source = "core/src/tools/handlers/multi_agents.rs"; visibility = "pub(crate)";
      attributes = [];
      header = "pub(crate) use send_input::Handler as SendInputHandler;";
      root = "send_input"; leaves = ["send_input::Handler as SendInputHandler"] }
  let use_spawnagenthandler () : reexport_decl =
    { source = "core/src/tools/handlers/multi_agents.rs"; visibility = "pub(crate)";
      attributes = [];
      header = "pub(crate) use spawn::Handler as SpawnAgentHandler;";
      root = "spawn"; leaves = ["spawn::Handler as SpawnAgentHandler"] }
  let use_waitagenthandler () : reexport_decl =
    { source = "core/src/tools/handlers/multi_agents.rs"; visibility = "pub(crate)";
      attributes = [];
      header = "pub(crate) use wait::Handler as WaitAgentHandler;";
      root = "wait"; leaves = ["wait::Handler as WaitAgentHandler"] }
  let all = [
    use_glob_multi_agents_common ();
    use_closeagenthandler ();
    use_resumeagenthandler ();
    use_sendinputhandler ();
    use_spawnagenthandler ();
    use_waitagenthandler ();
  ]
end

module CoreSrcToolsHandlersMultiAgentsV2 = struct
  let use_followuptaskhandler () : reexport_decl =
    { source = "core/src/tools/handlers/multi_agents_v2.rs"; visibility = "pub(crate)";
      attributes = [];
      header = "pub(crate) use followup_task::Handler as FollowupTaskHandler;";
      root = "followup_task"; leaves = ["followup_task::Handler as FollowupTaskHandler"] }
  let use_interruptagenthandler () : reexport_decl =
    { source = "core/src/tools/handlers/multi_agents_v2.rs"; visibility = "pub(crate)";
      attributes = [];
      header = "pub(crate) use interrupt_agent::Handler::Interrupt as InterruptAgentHandler;";
      root = "interrupt_agent"; leaves = ["interrupt_agent::Handler::Interrupt as InterruptAgentHandler"] }
  let use_stopagenthandler () : reexport_decl =
    { source = "core/src/tools/handlers/multi_agents_v2.rs"; visibility = "pub(crate)";
      attributes = [];
      header = "pub(crate) use interrupt_agent::Handler::Stop as StopAgentHandler;";
      root = "interrupt_agent"; leaves = ["interrupt_agent::Handler::Stop as StopAgentHandler"] }
  let use_listagentshandler () : reexport_decl =
    { source = "core/src/tools/handlers/multi_agents_v2.rs"; visibility = "pub(crate)";
      attributes = [];
      header = "pub(crate) use list_agents::Handler as ListAgentsHandler;";
      root = "list_agents"; leaves = ["list_agents::Handler as ListAgentsHandler"] }
  let use_sendmessagehandler () : reexport_decl =
    { source = "core/src/tools/handlers/multi_agents_v2.rs"; visibility = "pub(crate)";
      attributes = [];
      header = "pub(crate) use send_message::Handler as SendMessageHandler;";
      root = "send_message"; leaves = ["send_message::Handler as SendMessageHandler"] }
  let use_spawnagenthandler () : reexport_decl =
    { source = "core/src/tools/handlers/multi_agents_v2.rs"; visibility = "pub(crate)";
      attributes = [];
      header = "pub(crate) use spawn::Handler as SpawnAgentHandler;";
      root = "spawn"; leaves = ["spawn::Handler as SpawnAgentHandler"] }
  let use_waitagenthandler () : reexport_decl =
    { source = "core/src/tools/handlers/multi_agents_v2.rs"; visibility = "pub(crate)";
      attributes = [];
      header = "pub(crate) use wait::Handler as WaitAgentHandler;";
      root = "wait"; leaves = ["wait::Handler as WaitAgentHandler"] }
  let all = [
    use_followuptaskhandler ();
    use_interruptagenthandler ();
    use_stopagenthandler ();
    use_listagentshandler ();
    use_sendmessagehandler ();
    use_spawnagenthandler ();
    use_waitagenthandler ();
  ]
end

module CoreSrcToolsHandlersUnifiedExec = struct
  let use_execcommandhandler () : reexport_decl =
    { source = "core/src/tools/handlers/unified_exec.rs"; visibility = "pub";
      attributes = [];
      header = "pub use exec_command::ExecCommandHandler;";
      root = "exec_command"; leaves = ["exec_command::ExecCommandHandler"] }
  let use_execcommandhandleroptions () : reexport_decl =
    { source = "core/src/tools/handlers/unified_exec.rs"; visibility = "pub(crate)";
      attributes = [];
      header = "pub(crate) use exec_command::ExecCommandHandlerOptions;";
      root = "exec_command"; leaves = ["exec_command::ExecCommandHandlerOptions"] }
  let use_writestdinhandler () : reexport_decl =
    { source = "core/src/tools/handlers/unified_exec.rs"; visibility = "pub";
      attributes = [];
      header = "pub use write_stdin::WriteStdinHandler;";
      root = "write_stdin"; leaves = ["write_stdin::WriteStdinHandler"] }
  let all = [
    use_execcommandhandler ();
    use_execcommandhandleroptions ();
    use_writestdinhandler ();
  ]
end

module CoreSrcToolsMod = struct
  let use_prepare_native_review_request () : reexport_decl =
    { source = "core/src/tools/mod.rs"; visibility = "pub(crate)";
      attributes = [];
      header = "pub(crate) use native_tool_review::prepare_native_review_request;";
      root = "native_tool_review"; leaves = ["native_tool_review::prepare_native_review_request"] }
  let use_review_native_tool_call () : reexport_decl =
    { source = "core/src/tools/mod.rs"; visibility = "pub(crate)";
      attributes = [];
      header = "pub(crate) use native_tool_review::review as review_native_tool_call;";
      root = "native_tool_review"; leaves = ["native_tool_review::review as review_native_tool_call"] }
  let use_record_confirmed_code_mode_send () : reexport_decl =
    { source = "core/src/tools/mod.rs"; visibility = "pub(crate)";
      attributes = [];
      header = "pub(crate) use user_messaging::record_confirmed_code_mode_send;";
      root = "user_messaging"; leaves = ["user_messaging::record_confirmed_code_mode_send"] }
  let use_approvalcontext () : reexport_decl =
    { source = "core/src/tools/mod.rs"; visibility = "pub(crate)";
      attributes = [];
      header = "pub(crate) use approvals::ApprovalContext;";
      root = "approvals"; leaves = ["approvals::ApprovalContext"] }
  let use_approvalresolution () : reexport_decl =
    { source = "core/src/tools/mod.rs"; visibility = "pub(crate)";
      attributes = [];
      header = "pub(crate) use approvals::ApprovalResolution;";
      root = "approvals"; leaves = ["approvals::ApprovalResolution"] }
  let use_approvalresolutionsource () : reexport_decl =
    { source = "core/src/tools/mod.rs"; visibility = "pub(crate)";
      attributes = [];
      header = "pub(crate) use approvals::ApprovalResolutionSource;";
      root = "approvals"; leaves = ["approvals::ApprovalResolutionSource"] }
  let use_executedtoolcalls () : reexport_decl =
    { source = "core/src/tools/mod.rs"; visibility = "pub(crate)";
      attributes = [];
      header = "pub(crate) use executed_tool_calls::ExecutedToolCalls;";
      root = "executed_tool_calls"; leaves = ["executed_tool_calls::ExecutedToolCalls"] }
  let use_input_call_id () : reexport_decl =
    { source = "core/src/tools/mod.rs"; visibility = "pub(crate)";
      attributes = [];
      header = "pub(crate) use executed_tool_calls::input_call_id;";
      root = "executed_tool_calls"; leaves = ["executed_tool_calls::input_call_id"] }
  let use_is_matching_tool_output () : reexport_decl =
    { source = "core/src/tools/mod.rs"; visibility = "pub(crate)";
      attributes = [];
      header = "pub(crate) use executed_tool_calls::is_matching_tool_output;";
      root = "executed_tool_calls"; leaves = ["executed_tool_calls::is_matching_tool_output"] }
  let use_output_call_id () : reexport_decl =
    { source = "core/src/tools/mod.rs"; visibility = "pub(crate)";
      attributes = [];
      header = "pub(crate) use executed_tool_calls::output_call_id;";
      root = "executed_tool_calls"; leaves = ["executed_tool_calls::output_call_id"] }
  let use_multi_agent_v2_namespace_description () : reexport_decl =
    { source = "core/src/tools/mod.rs"; visibility = "pub";
      attributes = [];
      header = "pub use multi_agent_tool::MULTI_AGENT_V2_NAMESPACE_DESCRIPTION;";
      root = "multi_agent_tool"; leaves = ["multi_agent_tool::MULTI_AGENT_V2_NAMESPACE_DESCRIPTION"] }
  let use_toolrouter () : reexport_decl =
    { source = "core/src/tools/mod.rs"; visibility = "pub";
      attributes = [];
      header = "pub use router::ToolRouter;";
      root = "router"; leaves = ["router::ToolRouter"] }
  let all = [
    use_prepare_native_review_request ();
    use_review_native_tool_call ();
    use_record_confirmed_code_mode_send ();
    use_approvalcontext ();
    use_approvalresolution ();
    use_approvalresolutionsource ();
    use_executedtoolcalls ();
    use_input_call_id ();
    use_is_matching_tool_output ();
    use_output_call_id ();
    use_multi_agent_v2_namespace_description ();
    use_toolrouter ();
  ]
end

module CoreSrcToolsRegistry = struct
  let use_toolexecutor () : reexport_decl =
    { source = "core/src/tools/registry.rs"; visibility = "pub";
      attributes = [];
      header = "pub use codex_tools::ToolExecutor;";
      root = "codex_tools"; leaves = ["codex_tools::ToolExecutor"] }
  let use_toolexposure () : reexport_decl =
    { source = "core/src/tools/registry.rs"; visibility = "pub";
      attributes = [];
      header = "pub use codex_tools::ToolExposure;";
      root = "codex_tools"; leaves = ["codex_tools::ToolExposure"] }
  let all = [
    use_toolexecutor ();
    use_toolexposure ();
  ]
end

module CoreSrcToolsRouter = struct
  let use_toolcallsource () : reexport_decl =
    { source = "core/src/tools/router.rs"; visibility = "pub";
      attributes = [];
      header = "pub use crate::tools::context::ToolCallSource;";
      root = "crate"; leaves = ["crate::tools::context::ToolCallSource"] }
  let all = [
    use_toolcallsource ();
  ]
end

module CoreSrcToolsRuntimesMod = struct
  let use_is_managed_proxy_env_var () : reexport_decl =
    { source = "core/src/tools/runtimes/mod.rs"; visibility = "pub(crate)";
      attributes = [];
      header = "pub(crate) use codex_network_proxy::is_managed_proxy_env_var;";
      root = "codex_network_proxy"; leaves = ["codex_network_proxy::is_managed_proxy_env_var"] }
  let use_strip_managed_proxy_env () : reexport_decl =
    { source = "core/src/tools/runtimes/mod.rs"; visibility = "pub(crate)";
      attributes = [];
      header = "pub(crate) use codex_network_proxy::strip_managed_proxy_env;";
      root = "codex_network_proxy"; leaves = ["codex_network_proxy::strip_managed_proxy_env"] }
  let all = [
    use_is_managed_proxy_env_var ();
    use_strip_managed_proxy_env ();
  ]
end

module CoreSrcToolsSandboxing = struct
  let use_sandboxoverride () : reexport_decl =
    { source = "core/src/tools/sandboxing.rs"; visibility = "pub(crate)";
      attributes = [];
      header = "pub(crate) use codex_protocol::sandbox::SandboxOverride;";
      root = "codex_protocol"; leaves = ["codex_protocol::sandbox::SandboxOverride"] }
  let use_approvalaction () : reexport_decl =
    { source = "core/src/tools/sandboxing.rs"; visibility = "pub(crate)";
      attributes = [];
      header = "pub(crate) use super::approvals::ApprovalAction;";
      root = "super"; leaves = ["super::approvals::ApprovalAction"] }
  let all = [
    use_sandboxoverride ();
    use_approvalaction ();
  ]
end

module CoreSrcUnifiedExecMod = struct
  let use_exec_env_policy_from_shell_policy () : reexport_decl =
    { source = "core/src/unified_exec/mod.rs"; visibility = "pub(crate)";
      attributes = [];
      header = "pub(crate) use process_manager::exec_env_policy_from_shell_policy;";
      root = "process_manager"; leaves = ["process_manager::exec_env_policy_from_shell_policy"] }
  let use_command_sessions_state () : reexport_decl =
    { source = "core/src/unified_exec/mod.rs"; visibility = "pub(crate)";
      attributes = [];
      header = "pub(crate) use command_sessions::command_sessions_state;";
      root = "command_sessions"; leaves = ["command_sessions::command_sessions_state"] }
  let use_unifiedexecerror () : reexport_decl =
    { source = "core/src/unified_exec/mod.rs"; visibility = "pub(crate)";
      attributes = [];
      header = "pub(crate) use errors::UnifiedExecError;";
      root = "errors"; leaves = ["errors::UnifiedExecError"] }
  let use_unifiedexecprocess () : reexport_decl =
    { source = "core/src/unified_exec/mod.rs"; visibility = "pub(crate)";
      attributes = [];
      header = "pub(crate) use process::UnifiedExecProcess;";
      root = "process"; leaves = ["process::UnifiedExecProcess"] }
  let use_terminalpermissions () : reexport_decl =
    { source = "core/src/unified_exec/mod.rs"; visibility = "pub(crate)";
      attributes = [];
      header = "pub(crate) use stdin_approval::TerminalPermissions;";
      root = "stdin_approval"; leaves = ["stdin_approval::TerminalPermissions"] }
  let use_terminalsandboxsource () : reexport_decl =
    { source = "core/src/unified_exec/mod.rs"; visibility = "pub(crate)";
      attributes = [];
      header = "pub(crate) use stdin_approval::TerminalSandboxSource;";
      root = "stdin_approval"; leaves = ["stdin_approval::TerminalSandboxSource"] }
  let all = [
    use_exec_env_policy_from_shell_policy ();
    use_command_sessions_state ();
    use_unifiedexecerror ();
    use_unifiedexecprocess ();
    use_terminalpermissions ();
    use_terminalsandboxsource ();
  ]
end

let all_decls =
  List.concat [
    CoreSrcToolsCodeModeMod.all;
    CoreSrcToolsContext.all;
    CoreSrcToolsHandlersMcpResource.all;
    CoreSrcToolsHandlersMod.all;
    CoreSrcToolsHandlersMultiAgents.all;
    CoreSrcToolsHandlersMultiAgentsV2.all;
    CoreSrcToolsHandlersUnifiedExec.all;
    CoreSrcToolsMod.all;
    CoreSrcToolsRegistry.all;
    CoreSrcToolsRouter.all;
    CoreSrcToolsRuntimesMod.all;
    CoreSrcToolsSandboxing.all;
    CoreSrcUnifiedExecMod.all;
  ]
let total_leaves = total_leaves_of all_decls
