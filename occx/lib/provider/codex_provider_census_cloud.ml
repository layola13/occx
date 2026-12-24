(* Provider census completion (cloud-client, cloud-config, connectors, runtime-agent-instance, install-context):
   upstream pub items (any visibility qualifier, any indent,
   non-test .rs at baseline 52baeae) that the earlier
   2,627-item census missed by name. Structs carry upstream
   fields plus a _make constructor, enums upstream variants,
   constants upstream literal values, traits upstream method
   lists, and functions delegate to
   codex_provider_surface_semantics with the literals,
   numeric constants and callee chain transcribed from the
   upstream body (semantic deepening pass, 2026-12-24). *)

(* cloud-client/src/activation.rs: struct CollaborationSettings *)
type collaboration_settings = {
  collaboration_settings_model : Codex_json.t;
  collaboration_settings_reasoning_effort : Codex_json.t;
  collaboration_settings_developer_instructions : Codex_json.t;
}
let collaboration_settings_make ~model ~reasoning_effort ~developer_instructions () = Codex_json.Obj [("model", model); ("reasoning_effort", reasoning_effort); ("developer_instructions", developer_instructions)]

(* cloud-client/src/activation.rs: enum SubAgentSource *)
type sub_agent_source =
  | Sub_agent_source_Review of Codex_json.t
  | Sub_agent_source_Compact of Codex_json.t
  | Sub_agent_source_MemoryConsolidation of Codex_json.t
  | Sub_agent_source_ThreadSpawn of Codex_json.t
  | Sub_agent_source_Other of Codex_json.t
let sub_agent_source_variants = ["Review"; "Compact"; "MemoryConsolidation"; "ThreadSpawn"; "Other"]

(* cloud-client/src/activation.rs: struct ThreadActivation *)
type thread_activation = {
  thread_activation_thread : Codex_json.t;
  thread_activation_collaboration_mode : Codex_json.t;
  thread_activation_model : Codex_json.t;
  thread_activation_model_provider : Codex_json.t;
  thread_activation_service_tier : Codex_json.t;
  thread_activation_cwd : Codex_json.t;
  thread_activation_instruction_sources : Codex_json.t;
  thread_activation_runtime_workspace_roots : Codex_json.t;
  thread_activation_approval_policy : Codex_json.t;
  thread_activation_approvals_reviewer : Codex_json.t;
  thread_activation_sandbox : Codex_json.t;
  thread_activation_active_permission_profile : Codex_json.t;
  thread_activation_reasoning_effort : Codex_json.t;
  thread_activation_turns_backwards_cursor : Codex_json.t;
  thread_activation_items_backwards_cursor : Codex_json.t;
}
let thread_activation_make ~thread ~collaboration_mode ~model ~model_provider ~service_tier ~cwd ~instruction_sources ~runtime_workspace_roots ~approval_policy ~approvals_reviewer ~sandbox ~active_permission_profile ~reasoning_effort ~turns_backwards_cursor ~items_backwards_cursor () = Codex_json.Obj [("thread", thread); ("collaboration_mode", collaboration_mode); ("model", model); ("model_provider", model_provider); ("service_tier", service_tier); ("cwd", cwd); ("instruction_sources", instruction_sources); ("runtime_workspace_roots", runtime_workspace_roots); ("approval_policy", approval_policy); ("approvals_reviewer", approvals_reviewer); ("sandbox", sandbox); ("active_permission_profile", active_permission_profile); ("reasoning_effort", reasoning_effort); ("turns_backwards_cursor", turns_backwards_cursor); ("items_backwards_cursor", items_backwards_cursor)]

(* cloud-client/src/activation.rs: enum ThreadActiveFlag *)
type thread_active_flag =
  | Thread_active_flag_WaitingOnApproval of Codex_json.t
  | Thread_active_flag_WaitingOnUserInput of Codex_json.t
let thread_active_flag_variants = ["WaitingOnApproval"; "WaitingOnUserInput"]

(* cloud-client/src/activation.rs: struct ThreadEnvironment *)
type thread_environment = {
  thread_environment_environment_id : Codex_json.t;
  thread_environment_cwd : Codex_json.t;
  thread_environment_runtime_workspace_roots : Codex_json.t;
}
let thread_environment_make ~environment_id ~cwd ~runtime_workspace_roots () = Codex_json.Obj [("environment_id", environment_id); ("cwd", cwd); ("runtime_workspace_roots", runtime_workspace_roots)]

(* cloud-client/src/activation.rs: enum ThreadHistoryMode *)
type thread_history_mode =
  | Thread_history_mode_Legacy of Codex_json.t
  | Thread_history_mode_Paginated of Codex_json.t
let thread_history_mode_variants = ["Legacy"; "Paginated"]

(* cloud-client/src/activation.rs: struct ThreadSnapshot *)
type thread_snapshot = {
  thread_snapshot_id : Codex_json.t;
  thread_snapshot_session_id : Codex_json.t;
  thread_snapshot_forked_from_id : Codex_json.t;
  thread_snapshot_ption : Codex_json.t;
  thread_snapshot_attached_to_thread_id : Codex_json.t;
  thread_snapshot_parent_thread_id : Codex_json.t;
  thread_snapshot_preview : Codex_json.t;
  thread_snapshot_ephemeral : Codex_json.t;
  thread_snapshot_daybreak_enabled : Codex_json.t;
  thread_snapshot_project_id : Codex_json.t;
  thread_snapshot_history_mode : Codex_json.t;
  thread_snapshot_model_provider : Codex_json.t;
  thread_snapshot_model : Codex_json.t;
  thread_snapshot_reasoning_effort : Codex_json.t;
  thread_snapshot_created_at : Codex_json.t;
  thread_snapshot_updated_at : Codex_json.t;
  thread_snapshot_recency_at : Codex_json.t;
  thread_snapshot_section : Codex_json.t;
  thread_snapshot_section_entered_at : Codex_json.t;
  thread_snapshot_status : Codex_json.t;
  thread_snapshot_path : Codex_json.t;
  thread_snapshot_cwd : Codex_json.t;
  thread_snapshot_cli_version : Codex_json.t;
  thread_snapshot_originator : Codex_json.t;
  thread_snapshot_source : Codex_json.t;
  thread_snapshot_can_accept_direct_input : Codex_json.t;
  thread_snapshot_thread_source : Codex_json.t;
  thread_snapshot_agent_nickname : Codex_json.t;
  thread_snapshot_agent_role : Codex_json.t;
  thread_snapshot_git_info : Codex_json.t;
  thread_snapshot_name : Codex_json.t;
  thread_snapshot_environments : Codex_json.t;
  thread_snapshot_turns : Codex_json.t;
  thread_snapshot_raw_protobuf : Codex_json.t;
}
let thread_snapshot_make ~id ~session_id ~forked_from_id ~ption ~attached_to_thread_id ~parent_thread_id ~preview ~ephemeral ~daybreak_enabled ~project_id ~history_mode ~model_provider ~model ~reasoning_effort ~created_at ~updated_at ~recency_at ~section ~section_entered_at ~status ~path ~cwd ~cli_version ~originator ~source ~can_accept_direct_input ~thread_source ~agent_nickname ~agent_role ~git_info ~name ~environments ~turns ~raw_protobuf () = Codex_json.Obj [("id", id); ("session_id", session_id); ("forked_from_id", forked_from_id); ("ption", ption); ("attached_to_thread_id", attached_to_thread_id); ("parent_thread_id", parent_thread_id); ("preview", preview); ("ephemeral", ephemeral); ("daybreak_enabled", daybreak_enabled); ("project_id", project_id); ("history_mode", history_mode); ("model_provider", model_provider); ("model", model); ("reasoning_effort", reasoning_effort); ("created_at", created_at); ("updated_at", updated_at); ("recency_at", recency_at); ("section", section); ("section_entered_at", section_entered_at); ("status", status); ("path", path); ("cwd", cwd); ("cli_version", cli_version); ("originator", originator); ("source", source); ("can_accept_direct_input", can_accept_direct_input); ("thread_source", thread_source); ("agent_nickname", agent_nickname); ("agent_role", agent_role); ("git_info", git_info); ("name", name); ("environments", environments); ("turns", turns); ("raw_protobuf", raw_protobuf)]

(* cloud-client/src/activation.rs: enum ThreadStatus *)
type thread_status =
  | Thread_status_NotLoaded of Codex_json.t
  | Thread_status_Idle of Codex_json.t
  | Thread_status_SystemError of Codex_json.t
  | Thread_status_Active of Codex_json.t
let thread_status_variants = ["NotLoaded"; "Idle"; "SystemError"; "Active"]

(* cloud-client/src/activation.rs: fn activate *)
let activate ~thread_id:thread_id () =
  Codex_provider_surface_semantics.apply ~crate:"cloud-client" ~file:"cloud-client/src/activation.rs" ~name:"activate" ~params:[("thread_id", thread_id)] ~literals:["/oaiproto.codex_app_server_backend.ThreadService/UpdateConfig"] ~numbers:[] ~calls:["trim"; "is_empty"; "mutate"; "to_owned"; "map_err"; "classify_archive_error"; "decode"; "from_settings"]

(* cloud-client/src/activation.rs: fn from_settings *)
let from_settings ~response:response () =
  Codex_provider_surface_semantics.apply ~crate:"cloud-client" ~file:"cloud-client/src/activation.rs" ~name:"from_settings" ~params:[("response", response)] ~literals:[] ~numbers:[] ~calls:["required"; "decode"; "is_empty"; "map"; "transpose"; "nonempty"; "and_then"; "map_or_else"; "parse_approval"; "parse_reviewer"; "parse_sandbox"]

(* cloud-client/src/activation_wire.rs: struct ActiveStatus *)
type active_status = {
  active_status_active_flags : Codex_json.t;
}
let active_status_make ~active_flags () = Codex_json.Obj [("active_flags", active_flags)]

(* cloud-client/src/activation_wire.rs: struct CustomSource *)
type custom_source = {
  custom_source_custom : Codex_json.t;
}
let custom_source_make ~custom () = Codex_json.Obj [("custom", custom)]

(* cloud-client/src/activation_wire.rs: struct GranularApproval *)
type granular_approval = {
  granular_approval_mcp_elicitations : Codex_json.t;
  granular_approval_request_permissions : Codex_json.t;
  granular_approval_rules : Codex_json.t;
  granular_approval_sandbox_approval : Codex_json.t;
  granular_approval_skill_approval : Codex_json.t;
}
let granular_approval_make ~mcp_elicitations ~request_permissions ~rules ~sandbox_approval ~skill_approval () = Codex_json.Obj [("mcp_elicitations", mcp_elicitations); ("request_permissions", request_permissions); ("rules", rules); ("sandbox_approval", sandbox_approval); ("skill_approval", skill_approval)]

(* cloud-client/src/activation_wire.rs: struct GranularApprovalWrapper *)
type granular_approval_wrapper = {
  granular_approval_wrapper_granular : Codex_json.t;
}
let granular_approval_wrapper_make ~granular () = Codex_json.Obj [("granular", granular)]

(* cloud-client/src/activation_wire.rs: struct IntList *)
type int_list = {
  int_list_values : Codex_json.t;
}
let int_list_make ~values () = Codex_json.Obj [("values", values)]

(* cloud-client/src/activation_wire.rs: struct NullableString *)
type nullable_string = {
  nullable_string_nullable_string : Codex_json.t;
  nullable_string_value : Codex_json.t;
}
let nullable_string_make ~nullable_string ~value () = Codex_json.Obj [("nullable_string", nullable_string); ("value", value)]

(* cloud-client/src/activation_wire.rs: struct OtherSubAgentSource *)
type other_sub_agent_source = {
  other_sub_agent_source_other : Codex_json.t;
}
let other_sub_agent_source_make ~other () = Codex_json.Obj [("other", other)]

(* cloud-client/src/activation_wire.rs: struct ProtocolError *)
type protocol_error = {
  protocol_error_data : Codex_json.t;
}
let protocol_error_make ~data () = Codex_json.Obj [("data", data)]

(* cloud-client/src/activation_wire.rs: struct ReadOnlySandbox *)
type read_only_sandbox = {
  read_only_sandbox_network_access : Codex_json.t;
}
let read_only_sandbox_make ~network_access () = Codex_json.Obj [("network_access", network_access)]

(* cloud-client/src/activation_wire.rs: struct StringList *)
type string_list = {
  string_list_values : Codex_json.t;
}
let string_list_make ~values () = Codex_json.Obj [("values", values)]

(* cloud-client/src/activation_wire.rs: struct SubAgentSourceWrapper *)
type sub_agent_source_wrapper = {
  sub_agent_source_wrapper_sub_agent : Codex_json.t;
}
let sub_agent_source_wrapper_make ~sub_agent () = Codex_json.Obj [("sub_agent", sub_agent)]

(* cloud-client/src/activation_wire.rs: struct ThreadSection *)
type thread_section = {
  thread_section_appearance : Codex_json.t;
  thread_section_id : Codex_json.t;
  thread_section_name : Codex_json.t;
}
let thread_section_make ~appearance ~id ~name () = Codex_json.Obj [("appearance", appearance); ("id", id); ("name", name)]

(* cloud-client/src/activation_wire.rs: struct ThreadSectionAppearance *)
type thread_section_appearance = {
  thread_section_appearance_color : Codex_json.t;
  thread_section_appearance_icon : Codex_json.t;
}
let thread_section_appearance_make ~color ~icon () = Codex_json.Obj [("color", color); ("icon", icon)]

(* cloud-client/src/activation_wire.rs: struct ThreadSpawnSource *)
type thread_spawn_source = {
  thread_spawn_source_agent_nickname : Codex_json.t;
  thread_spawn_source_agent_path : Codex_json.t;
  thread_spawn_source_agent_role : Codex_json.t;
  thread_spawn_source_depth : Codex_json.t;
  thread_spawn_source_parent_thread_id : Codex_json.t;
}
let thread_spawn_source_make ~agent_nickname ~agent_path ~agent_role ~depth ~parent_thread_id () = Codex_json.Obj [("agent_nickname", agent_nickname); ("agent_path", agent_path); ("agent_role", agent_role); ("depth", depth); ("parent_thread_id", parent_thread_id)]

(* cloud-client/src/activation_wire.rs: struct ThreadSpawnWrapper *)
type thread_spawn_wrapper = {
  thread_spawn_wrapper_thread_spawn : Codex_json.t;
}
let thread_spawn_wrapper_make ~thread_spawn () = Codex_json.Obj [("thread_spawn", thread_spawn)]

(* cloud-client/src/activation_wire.rs: struct UpdateConfigRequest *)
type update_config_request = {
  update_config_request_exclude_turns : Codex_json.t;
  update_config_request_thread_id : Codex_json.t;
}
let update_config_request_make ~exclude_turns ~thread_id () = Codex_json.Obj [("exclude_turns", exclude_turns); ("thread_id", thread_id)]

(* cloud-client/src/activation_wire.rs: struct UpdateConfigResponse *)
type update_config_response = {
  update_config_response_active_permission_profile : Codex_json.t;
  update_config_response_approval_policy : Codex_json.t;
  update_config_response_approvals_reviewer : Codex_json.t;
  update_config_response_collaboration_mode : Codex_json.t;
  update_config_response_cwd : Codex_json.t;
  update_config_response_instruction_sources : Codex_json.t;
  update_config_response_items_backwards_cursor : Codex_json.t;
  update_config_response_model : Codex_json.t;
  update_config_response_model_provider : Codex_json.t;
  update_config_response_reasoning_effort : Codex_json.t;
  update_config_response_runtime_workspace_roots : Codex_json.t;
  update_config_response_sandbox : Codex_json.t;
  update_config_response_service_tier : Codex_json.t;
  update_config_response_thread : Codex_json.t;
  update_config_response_turns_backwards_cursor : Codex_json.t;
}
let update_config_response_make ~active_permission_profile ~approval_policy ~approvals_reviewer ~collaboration_mode ~cwd ~instruction_sources ~items_backwards_cursor ~model ~model_provider ~reasoning_effort ~runtime_workspace_roots ~sandbox ~service_tier ~thread ~turns_backwards_cursor () = Codex_json.Obj [("active_permission_profile", active_permission_profile); ("approval_policy", approval_policy); ("approvals_reviewer", approvals_reviewer); ("collaboration_mode", collaboration_mode); ("cwd", cwd); ("instruction_sources", instruction_sources); ("items_backwards_cursor", items_backwards_cursor); ("model", model); ("model_provider", model_provider); ("reasoning_effort", reasoning_effort); ("runtime_workspace_roots", runtime_workspace_roots); ("sandbox", sandbox); ("service_tier", service_tier); ("thread", thread); ("turns_backwards_cursor", turns_backwards_cursor)]

(* cloud-client/src/activation_wire.rs: struct WorkspaceWriteSandbox *)
type workspace_write_sandbox = {
  workspace_write_sandbox_exclude_slash_tmp : Codex_json.t;
  workspace_write_sandbox_exclude_tmpdir_env_var : Codex_json.t;
  workspace_write_sandbox_network_access : Codex_json.t;
  workspace_write_sandbox_writable_roots : Codex_json.t;
}
let workspace_write_sandbox_make ~exclude_slash_tmp ~exclude_tmpdir_env_var ~network_access ~writable_roots () = Codex_json.Obj [("exclude_slash_tmp", exclude_slash_tmp); ("exclude_tmpdir_env_var", exclude_tmpdir_env_var); ("network_access", network_access); ("writable_roots", writable_roots)]

(* cloud-client/src/discovery.rs: struct ListThreadsRequest *)
type list_threads_request = {
  list_threads_request_cursor : Codex_json.t;
  list_threads_request_limit : Codex_json.t;
  list_threads_request_sort_key : Codex_json.t;
  list_threads_request_sort_direction : Codex_json.t;
  list_threads_request_archived : Codex_json.t;
  list_threads_request_originators : Codex_json.t;
  list_threads_request_section_id : Codex_json.t;
}
let list_threads_request_make ~cursor ~limit ~sort_key ~sort_direction ~archived ~originators ~section_id () = Codex_json.Obj [("cursor", cursor); ("limit", limit); ("sort_key", sort_key); ("sort_direction", sort_direction); ("archived", archived); ("originators", originators); ("section_id", section_id)]

(* cloud-client/src/discovery.rs: struct ListThreadsResponse *)
type list_threads_response = {
  list_threads_response_data : Codex_json.t;
  list_threads_response_next_cursor : Codex_json.t;
  list_threads_response_backwards_cursor : Codex_json.t;
  list_threads_response_read_states : Codex_json.t;
}
let list_threads_response_make ~data ~next_cursor ~backwards_cursor ~read_states () = Codex_json.Obj [("data", data); ("next_cursor", next_cursor); ("backwards_cursor", backwards_cursor); ("read_states", read_states)]

(* cloud-client/src/discovery.rs: struct MoveThreadToSectionRequest *)
type move_thread_to_section_request = {
  move_thread_to_section_request_thread_id : Codex_json.t;
  move_thread_to_section_request_section_id : Codex_json.t;
  move_thread_to_section_request_before_thread_id : Codex_json.t;
}
let move_thread_to_section_request_make ~thread_id ~section_id ~before_thread_id () = Codex_json.Obj [("thread_id", thread_id); ("section_id", section_id); ("before_thread_id", before_thread_id)]

(* cloud-client/src/discovery.rs: struct ReadThreadMetadata *)
type read_thread_metadata = {
  read_thread_metadata_read_state : Codex_json.t;
  read_thread_metadata_archived : Codex_json.t;
  read_thread_metadata_discoverable : Codex_json.t;
}
let read_thread_metadata_make ~read_state ~archived ~discoverable () = Codex_json.Obj [("read_state", read_state); ("archived", archived); ("discoverable", discoverable)]

(* cloud-client/src/discovery.rs: struct StringPatch *)
type string_patch = {
  string_patch_set : Codex_json.t;
}
let string_patch_make ~set () = Codex_json.Obj [("set", set)]

(* cloud-client/src/discovery.rs: struct ThreadList *)
type thread_list = {
  thread_list_values : Codex_json.t;
}
let thread_list_make ~values () = Codex_json.Obj [("values", values)]

(* cloud-client/src/discovery.rs: struct ThreadReadStateMap *)
type thread_read_state_map = {
  thread_read_state_map_values : Codex_json.t;
}
let thread_read_state_map_make ~values () = Codex_json.Obj [("values", values)]

(* cloud-client/src/discovery.rs: struct ThreadUnreadPositionThreadStart *)
type thread_unread_position_thread_start = Codex_json.t
let thread_unread_position_thread_start_make ~value () = value

(* cloud-client/src/discovery.rs: struct ThreadUnreadPositionTurn *)
type thread_unread_position_turn = {
  thread_unread_position_turn_turn_id : Codex_json.t;
}
let thread_unread_position_turn_make ~turn_id () = Codex_json.Obj [("turn_id", turn_id)]

(* cloud-client/src/fork.rs: const FORK_SOURCE *)
let fork_source = 2L

(* cloud-client/src/history_wire.rs: struct ItemEntry *)
type item_entry = {
  item_entry_turn_id : Codex_json.t;
  item_entry_item : Codex_json.t;
  item_entry_started_at_ms : Codex_json.t;
  item_entry_completed_at_ms : Codex_json.t;
}
let item_entry_make ~turn_id ~item ~started_at_ms ~completed_at_ms () = Codex_json.Obj [("turn_id", turn_id); ("item", item); ("started_at_ms", started_at_ms); ("completed_at_ms", completed_at_ms)]

(* cloud-client/src/history_wire.rs: struct ItemsRequest *)
type items_request = {
  items_request_thread_id : Codex_json.t;
  items_request_turn_id : Codex_json.t;
  items_request_cursor : Codex_json.t;
  items_request_limit : Codex_json.t;
  items_request_order : Codex_json.t;
  items_request_access : Codex_json.t;
}
let items_request_make ~thread_id ~turn_id ~cursor ~limit ~order ~access () = Codex_json.Obj [("thread_id", thread_id); ("turn_id", turn_id); ("cursor", cursor); ("limit", limit); ("order", order); ("access", access)]

(* cloud-client/src/history_wire.rs: struct TurnsRequest *)
type turns_request = {
  turns_request_thread_id : Codex_json.t;
  turns_request_cursor : Codex_json.t;
  turns_request_limit : Codex_json.t;
  turns_request_order : Codex_json.t;
  turns_request_access : Codex_json.t;
}
let turns_request_make ~thread_id ~cursor ~limit ~order ~access () = Codex_json.Obj [("thread_id", thread_id); ("cursor", cursor); ("limit", limit); ("order", order); ("access", access)]

(* cloud-client/src/item_wire.rs: struct AgentQuestion *)
type agent_question = {
  agent_question_options : Codex_json.t;
  agent_question_title : Codex_json.t;
}
let agent_question_make ~options ~title () = Codex_json.Obj [("options", options); ("title", title)]

(* cloud-client/src/item_wire.rs: struct AgentQuestionList *)
type agent_question_list = {
  agent_question_list_values : Codex_json.t;
}
let agent_question_list_make ~values () = Codex_json.Obj [("values", values)]

(* cloud-client/src/item_wire.rs: struct CommandAction *)
type command_action = {
  command_action_command_action : Codex_json.t;
  command_action_value : Codex_json.t;
}
let command_action_make ~command_action ~value () = Codex_json.Obj [("command_action", command_action); ("value", value)]

(* cloud-client/src/item_wire.rs: struct CommandActionList *)
type command_action_list = {
  command_action_list_values : Codex_json.t;
}
let command_action_list_make ~values () = Codex_json.Obj [("values", values)]

(* cloud-client/src/item_wire.rs: struct ListFilesAction *)
type list_files_action = {
  list_files_action_command : Codex_json.t;
  list_files_action_path : Codex_json.t;
}
let list_files_action_make ~command ~path () = Codex_json.Obj [("command", command); ("path", path)]

(* cloud-client/src/item_wire.rs: struct MessageFileEnvironment *)
type message_file_environment = {
  message_file_environment_environment_id : Codex_json.t;
  message_file_environment_workspace_roots : Codex_json.t;
  message_file_environment_cwd : Codex_json.t;
}
let message_file_environment_make ~environment_id ~workspace_roots ~cwd () = Codex_json.Obj [("environment_id", environment_id); ("workspace_roots", workspace_roots); ("cwd", cwd)]

(* cloud-client/src/item_wire.rs: struct MessagePhase *)
type message_phase = {
  message_phase_value : Codex_json.t;
}
let message_phase_make ~value () = Codex_json.Obj [("value", value)]

(* cloud-client/src/item_wire.rs: enum MessagePhaseValue *)
type message_phase_value =
  | Message_phase_value_Commentary of Codex_json.t
  | Message_phase_value_FinalAnswer of Codex_json.t
  | Message_phase_value_PartialAnswer of Codex_json.t
let message_phase_value_variants = ["Commentary"; "FinalAnswer"; "PartialAnswer"]

(* cloud-client/src/item_wire.rs: struct ReadAction *)
type read_action = {
  read_action_command : Codex_json.t;
  read_action_name : Codex_json.t;
  read_action_path : Codex_json.t;
}
let read_action_make ~command ~name ~path () = Codex_json.Obj [("command", command); ("name", name); ("path", path)]

(* cloud-client/src/item_wire.rs: struct SearchAction *)
type search_action = {
  search_action_command : Codex_json.t;
  search_action_path : Codex_json.t;
  search_action_query : Codex_json.t;
}
let search_action_make ~command ~path ~query () = Codex_json.Obj [("command", command); ("path", path); ("query", query)]

(* cloud-client/src/item_wire.rs: struct UnknownAction *)
type unknown_action = {
  unknown_action_command : Codex_json.t;
}
let unknown_action_make ~command () = Codex_json.Obj [("command", command)]

(* cloud-client/src/lib.rs: fn matches_account *)
let matches_account ~account_id:account_id () =
  Codex_provider_surface_semantics.apply ~crate:"cloud-client" ~file:"cloud-client/src/lib.rs" ~name:"matches_account" ~params:[("account_id", account_id)] ~literals:[] ~numbers:[] ~calls:["get"; "is_some_and"]

(* cloud-client/src/lib.rs: fn read_thread_name *)
let read_thread_name ~thread_id:thread_id () =
  Codex_provider_surface_semantics.apply ~crate:"cloud-client" ~file:"cloud-client/src/lib.rs" ~name:"read_thread_name" ~params:[("thread_id", thread_id)] ~literals:[] ~numbers:[] ~calls:["read_thread_payload"; "decode"; "map_err"; "filter"; "as_deref"; "ok_or"]

(* cloud-client/src/lib.rs: fn set_thread_name *)
let set_thread_name ~thread_id:thread_id ~name:name () =
  Codex_provider_surface_semantics.apply ~crate:"cloud-client" ~file:"cloud-client/src/lib.rs" ~name:"set_thread_name" ~params:[("thread_id", thread_id); ("name", name)] ~literals:["/oaiproto.codex_app_server_backend.ThreadService/SetThreadName"] ~numbers:[] ~calls:["trim"; "is_empty"; "mutate"; "to_owned"; "decode"; "map_err"]

(* cloud-client/src/prewarm.rs: const DEFAULT_ENVIRONMENT_CONFIG_ID *)
let default_environment_config_id = "asenvcfg_base"

(* cloud-client/src/prewarm.rs: struct EnvironmentList *)
type environment_list = {
  environment_list_values : Codex_json.t;
}
let environment_list_make ~values () = Codex_json.Obj [("values", values)]

(* cloud-client/src/prewarm.rs: struct EnvironmentOverrides *)
type environment_overrides = {
  environment_overrides_repositories : Codex_json.t;
  environment_overrides_name : Codex_json.t;
}
let environment_overrides_make ~repositories ~name () = Codex_json.Obj [("repositories", repositories); ("name", name)]

(* cloud-client/src/prewarm.rs: struct ManagedEnvironment *)
type managed_environment = {
  managed_environment_environment_config_id : Codex_json.t;
  managed_environment_cwd : Codex_json.t;
  managed_environment_overrides : Codex_json.t;
}
let managed_environment_make ~environment_config_id ~cwd ~overrides () = Codex_json.Obj [("environment_config_id", environment_config_id); ("cwd", cwd); ("overrides", overrides)]

(* cloud-client/src/prewarm.rs: struct PluginsMcp *)
type plugins_mcp = {
  plugins_mcp_product_sku : Codex_json.t;
}
let plugins_mcp_make ~product_sku () = Codex_json.Obj [("product_sku", product_sku)]

(* cloud-client/src/prewarm.rs: struct PrewarmRequest *)
type prewarm_request = {
  prewarm_request_config : Codex_json.t;
  prewarm_request_environments : Codex_json.t;
  prewarm_request_model : Codex_json.t;
  prewarm_request_model_provider : Codex_json.t;
  prewarm_request_service_name : Codex_json.t;
  prewarm_request_plugins_mcp : Codex_json.t;
  prewarm_request_deferred_environment : Codex_json.t;
}
let prewarm_request_make ~config ~environments ~model ~model_provider ~service_name ~plugins_mcp ~deferred_environment () = Codex_json.Obj [("config", config); ("environments", environments); ("model", model); ("model_provider", model_provider); ("service_name", service_name); ("plugins_mcp", plugins_mcp); ("deferred_environment", deferred_environment)]

(* cloud-client/src/prewarm.rs: struct PrewarmResponse *)
type prewarm_response = {
  prewarm_response_active_permission_profile : Codex_json.t;
  prewarm_response_approval_policy : Codex_json.t;
  prewarm_response_approvals_reviewer : Codex_json.t;
  prewarm_response_cwd : Codex_json.t;
  prewarm_response_model : Codex_json.t;
  prewarm_response_model_provider : Codex_json.t;
  prewarm_response_reasoning_effort : Codex_json.t;
  prewarm_response_runtime_workspace_roots : Codex_json.t;
  prewarm_response_sandbox : Codex_json.t;
  prewarm_response_service_tier : Codex_json.t;
  prewarm_response_thread : Codex_json.t;
}
let prewarm_response_make ~active_permission_profile ~approval_policy ~approvals_reviewer ~cwd ~model ~model_provider ~reasoning_effort ~runtime_workspace_roots ~sandbox ~service_tier ~thread () = Codex_json.Obj [("active_permission_profile", active_permission_profile); ("approval_policy", approval_policy); ("approvals_reviewer", approvals_reviewer); ("cwd", cwd); ("model", model); ("model_provider", model_provider); ("reasoning_effort", reasoning_effort); ("runtime_workspace_roots", runtime_workspace_roots); ("sandbox", sandbox); ("service_tier", service_tier); ("thread", thread)]

(* cloud-client/src/prewarm.rs: struct ProjectEnvironment *)
type project_environment = {
  project_environment_name : Codex_json.t;
  project_environment_origin_urls : Codex_json.t;
  project_environment_cwd : Codex_json.t;
}
let project_environment_make ~name ~origin_urls ~cwd () = Codex_json.Obj [("name", name); ("origin_urls", origin_urls); ("cwd", cwd)]

(* cloud-client/src/prewarm.rs: struct RepositoryOverride *)
type repository_override = {
  repository_override_origin_url : Codex_json.t;
}
let repository_override_make ~origin_url () = Codex_json.Obj [("origin_url", origin_url)]

(* cloud-client/src/prewarm.rs: struct RepositoryOverrides *)
type repository_overrides = {
  repository_overrides_values : Codex_json.t;
}
let repository_overrides_make ~values () = Codex_json.Obj [("values", values)]

(* cloud-client/src/prewarm.rs: struct ThreadConfig *)
type thread_config = {
  thread_config_model_reasoning_effort : Codex_json.t;
}
let thread_config_make ~model_reasoning_effort () = Codex_json.Obj [("model_reasoning_effort", model_reasoning_effort)]

(* cloud-client/src/realtime_events.rs: enum VoiceEvent *)
type voice_event =
  | Voice_event_Started of Codex_json.t
  | Voice_event_TranscriptDelta of Codex_json.t
  | Voice_event_TranscriptDone of Codex_json.t
  | Voice_event_Error of Codex_json.t
  | Voice_event_Closed of Codex_json.t
let voice_event_variants = ["Started"; "TranscriptDelta"; "TranscriptDone"; "Error"; "Closed"]

(* cloud-client/src/transcript.rs: enum DecodeFailure *)
type decode_failure =
  | Decode_failure_MissingField of Codex_json.t
  | Decode_failure_InvalidResponse of Codex_json.t
let decode_failure_variants = ["MissingField"; "InvalidResponse"]

(* cloud-client/src/transcript.rs: struct FileUpdate *)
type file_update = {
  file_update_path : Codex_json.t;
  file_update_diff : Codex_json.t;
  file_update_kind : Codex_json.t;
}
let file_update_make ~path ~diff ~kind () = Codex_json.Obj [("path", path); ("diff", diff); ("kind", kind)]

(* cloud-client/src/transcript.rs: enum InventoryChange *)
type inventory_change =
  | Inventory_change_Archived of Codex_json.t
  | Inventory_change_SettingsUpdated of Codex_json.t
  | Inventory_change_Unarchived of Codex_json.t
  | Inventory_change_Refresh of Codex_json.t
let inventory_change_variants = ["Archived"; "SettingsUpdated"; "Unarchived"; "Refresh"]

(* cloud-client/src/transcript.rs: struct PatchUpdate *)
type patch_update = {
  patch_update_item_id : Codex_json.t;
  patch_update_turn_id : Codex_json.t;
  patch_update_changes : Codex_json.t;
}
let patch_update_make ~item_id ~turn_id ~changes () = Codex_json.Obj [("item_id", item_id); ("turn_id", turn_id); ("changes", changes)]

(* cloud-client/src/transcript.rs: struct TranscriptEvent *)
type transcript_event = {
  transcript_event_thread_id : Codex_json.t;
  transcript_event_emitted_at_ms : Codex_json.t;
  transcript_event_update : Codex_json.t;
}
let transcript_event_make ~thread_id ~emitted_at_ms ~update () = Codex_json.Obj [("thread_id", thread_id); ("emitted_at_ms", emitted_at_ms); ("update", update)]

(* cloud-client/src/transcript.rs: enum TurnStatus *)
type turn_status =
  | Turn_status_Completed of Codex_json.t
  | Turn_status_Interrupted of Codex_json.t
  | Turn_status_Failed of Codex_json.t
  | Turn_status_InProgress of Codex_json.t
  | Turn_status_Unknown of Codex_json.t
let turn_status_variants = ["Completed"; "Interrupted"; "Failed"; "InProgress"; "Unknown"]

(* cloud-client/src/transcript.rs: fn inventory_change *)
let cloud_client_inventory_change  () =
  Codex_provider_surface_semantics.apply ~crate:"cloud-client" ~file:"cloud-client/src/transcript.rs" ~name:"inventory_change" ~params:[] ~literals:[] ~numbers:[] ~calls:["let"; "notification"; "ok"; "flatten"; "is_empty"]

(* cloud-client/src/transcript_wire.rs: struct ChangeKind *)
type change_kind = {
  change_kind_value : Codex_json.t;
}
let change_kind_make ~value () = Codex_json.Obj [("value", value)]

(* cloud-client/src/transcript_wire.rs: struct SelectedMessages *)
type selected_messages = {
  selected_messages_tag : Codex_json.t;
  selected_messages_input : Codex_json.t;
}
let selected_messages_make ~tag ~input () = Codex_json.Obj [("tag", tag); ("input", input)]

(* cloud-client/src/transcript_wire.rs: struct StatusUpdate *)
type status_update = {
  status_update_status : Codex_json.t;
  status_update_thread_id : Codex_json.t;
}
let status_update_make ~status ~thread_id () = Codex_json.Obj [("status", status); ("thread_id", thread_id)]

(* cloud-client/src/transcript_wire.rs: struct TurnUpdate *)
type turn_update = {
  turn_update_thread_id : Codex_json.t;
  turn_update_turn : Codex_json.t;
}
let turn_update_make ~thread_id ~turn () = Codex_json.Obj [("thread_id", thread_id); ("turn", turn)]

(* cloud-client/src/transport.rs: struct HttpPool *)
type http_pool = {
  http_pool_current : Codex_json.t;
  http_pool_factory : Codex_json.t;
  http_pool_loopback : Codex_json.t;
  http_pool_connection_ids : Codex_json.t;
}
let http_pool_make ~current ~factory ~loopback ~connection_ids () = Codex_json.Obj [("current", current); ("factory", factory); ("loopback", loopback); ("connection_ids", connection_ids)]

(* cloud-client/src/turns.rs: enum ImageDetail *)
type image_detail =
  | Image_detail_Auto of Codex_json.t
  | Image_detail_Low of Codex_json.t
  | Image_detail_High of Codex_json.t
  | Image_detail_Original of Codex_json.t
let image_detail_variants = ["Auto"; "Low"; "High"; "Original"]

(* cloud-client/src/turns.rs: enum ImageReference *)
type image_reference =
  | Image_reference_Url of Codex_json.t
  | Image_reference_FileId of Codex_json.t
let image_reference_variants = ["Url"; "FileId"]

(* cloud-client/src/turns_wire.rs: struct AddRequest *)
type add_request = {
  add_request_additional_context : Codex_json.t;
  add_request_client_user_message_id : Codex_json.t;
  add_request_effort : Codex_json.t;
  add_request_input : Codex_json.t;
  add_request_model : Codex_json.t;
  add_request_service_tier : Codex_json.t;
  add_request_thread_id : Codex_json.t;
  add_request_turn_trigger : Codex_json.t;
  add_request_access : Codex_json.t;
  add_request_mode : Codex_json.t;
}
let add_request_make ~additional_context ~client_user_message_id ~effort ~input ~model ~service_tier ~thread_id ~turn_trigger ~access ~mode () = Codex_json.Obj [("additional_context", additional_context); ("client_user_message_id", client_user_message_id); ("effort", effort); ("input", input); ("model", model); ("service_tier", service_tier); ("thread_id", thread_id); ("turn_trigger", turn_trigger); ("access", access); ("mode", mode)]

(* cloud-client/src/turns_wire.rs: struct AddResponse *)
type add_response = {
  add_response_turn : Codex_json.t;
  add_response_outcome : Codex_json.t;
  add_response_client_user_message_id : Codex_json.t;
  add_response_queued_submission : Codex_json.t;
}
let add_response_make ~turn ~outcome ~client_user_message_id ~queued_submission () = Codex_json.Obj [("turn", turn); ("outcome", outcome); ("client_user_message_id", client_user_message_id); ("queued_submission", queued_submission)]

(* cloud-client/src/turns_wire.rs: struct AdditionalContextEntry *)
type additional_context_entry = {
  additional_context_entry_kind : Codex_json.t;
  additional_context_entry_value : Codex_json.t;
}
let additional_context_entry_make ~kind ~value () = Codex_json.Obj [("kind", kind); ("value", value)]

(* cloud-client/src/turns_wire.rs: enum AdditionalContextKind *)
type additional_context_kind =
  | Additional_context_kind_Unspecified of Codex_json.t
  | Additional_context_kind_Untrusted of Codex_json.t
let additional_context_kind_variants = ["Unspecified"; "Untrusted"]

(* cloud-client/src/turns_wire.rs: enum ImageValue *)
type image_value =
  | Image_value_Url of Codex_json.t
  | Image_value_FileId of Codex_json.t
let image_value_variants = ["Url"; "FileId"]

(* cloud-client/src/turns_wire.rs: struct InterruptRequest *)
type interrupt_request = {
  interrupt_request_thread_id : Codex_json.t;
  interrupt_request_turn_id : Codex_json.t;
  interrupt_request_access : Codex_json.t;
}
let interrupt_request_make ~thread_id ~turn_id ~access () = Codex_json.Obj [("thread_id", thread_id); ("turn_id", turn_id); ("access", access)]

(* cloud-client/src/turns_wire.rs: struct TextElement *)
type text_element = {
  text_element_byte_range : Codex_json.t;
  text_element_placeholder : Codex_json.t;
}
let text_element_make ~byte_range ~placeholder () = Codex_json.Obj [("byte_range", byte_range); ("placeholder", placeholder)]

(* cloud-client/src/turns_wire.rs: struct UserInput *)
type user_input = {
  user_input_value : Codex_json.t;
}
let user_input_make ~value () = Codex_json.Obj [("value", value)]

(* cloud-client/src/types.rs: struct ResumeRequest *)
type resume_request = {
  resume_request_thread_id : Codex_json.t;
  resume_request_wait : Codex_json.t;
  resume_request_shared_access : Codex_json.t;
}
let resume_request_make ~thread_id ~wait ~shared_access () = Codex_json.Obj [("thread_id", thread_id); ("wait", wait); ("shared_access", shared_access)]

(* cloud-client/src/types.rs: struct RpcStatus *)
type rpc_status = {
  rpc_status_code : Codex_json.t;
  rpc_status_message : Codex_json.t;
  rpc_status_details : Codex_json.t;
}
let rpc_status_make ~code ~message ~details () = Codex_json.Obj [("code", code); ("message", message); ("details", details)]

(* cloud-client/src/wire.rs: struct AttachResponse *)
type attach_response = {
  attach_response_event : Codex_json.t;
}
let attach_response_make ~event () = Codex_json.Obj [("event", event)]

(* cloud-client/src/wire.rs: struct EmptyResponse *)
type empty_response = Codex_json.t
let empty_response_make ~value () = value

(* cloud-client/src/wire.rs: struct RawDecoder *)
type raw_decoder = Codex_json.t
let raw_decoder_make ~value () = value

(* cloud-client/src/wire.rs: struct RawResponseCodec *)
type raw_response_codec = Codex_json.t
let raw_response_codec_make ~value () = value

(* cloud-client/src/wire.rs: struct ReadThreadResponse *)
type read_thread_response = {
  read_thread_response_thread : Codex_json.t;
}
let read_thread_response_make ~thread () = Codex_json.Obj [("thread", thread)]

(* cloud-client/src/wire.rs: struct SetThreadNameRequest *)
type set_thread_name_request = {
  set_thread_name_request_thread_id : Codex_json.t;
  set_thread_name_request_name : Codex_json.t;
}
let set_thread_name_request_make ~thread_id ~name () = Codex_json.Obj [("thread_id", thread_id); ("name", name)]

(* cloud-client/src/wire.rs: struct ThreadIdRequest *)
type thread_id_request = {
  thread_id_request_thread_id : Codex_json.t;
}
let thread_id_request_make ~thread_id () = Codex_json.Obj [("thread_id", thread_id)]

(* cloud-client/src/wire.rs: struct ThreadSnapshotResponse *)
type thread_snapshot_response = {
  thread_snapshot_response_thread : Codex_json.t;
}
let thread_snapshot_response_make ~thread () = Codex_json.Obj [("thread", thread)]

(* cloud-client/src/wire.rs: struct UploadFeedbackRequest *)
type upload_feedback_request = {
  upload_feedback_request_thread_id : Codex_json.t;
  upload_feedback_request_classification : Codex_json.t;
  upload_feedback_request_reason : Codex_json.t;
  upload_feedback_request_include_logs : Codex_json.t;
  upload_feedback_request_internal_safety_share_consent : Codex_json.t;
}
let upload_feedback_request_make ~thread_id ~classification ~reason ~include_logs ~internal_safety_share_consent () = Codex_json.Obj [("thread_id", thread_id); ("classification", classification); ("reason", reason); ("include_logs", include_logs); ("internal_safety_share_consent", internal_safety_share_consent)]

(* cloud-client/src/wire.rs: struct UploadFeedbackResponse *)
type upload_feedback_response = {
  upload_feedback_response_sentry_event_id : Codex_json.t;
}
let upload_feedback_response_make ~sentry_event_id () = Codex_json.Obj [("sentry_event_id", sentry_event_id)]

(* cloud-config/src/backend.rs: fn auth_failure *)
let auth_failure ~status_code:status_code ~message:message ~metric_reason:metric_reason () =
  Codex_provider_surface_semantics.apply ~crate:"cloud-config" ~file:"cloud-config/src/backend.rs" ~name:"auth_failure" ~params:[("status_code", status_code); ("message", message); ("metric_reason", metric_reason)] ~literals:[] ~numbers:[] ~calls:["new"]

(* cloud-config/src/bundle_loader.rs: fn managed_config_bundle_loader *)
let managed_config_bundle_loader ~auth_manager:auth_manager ~chatgpt_base_url:chatgpt_base_url ~codex_home:codex_home ~factory:factory ~requirements:requirements ~previous:previous () =
  Codex_provider_surface_semantics.apply ~crate:"cloud-config" ~file:"cloud-config/src/bundle_loader.rs" ~name:"managed_config_bundle_loader" ~params:[("auth_manager", auth_manager); ("chatgpt_base_url", chatgpt_base_url); ("codex_home", codex_home); ("factory", factory); ("requirements", requirements); ("previous", previous)] ~literals:[] ~numbers:[] ~calls:["as_ref"; "config_server_bundle_loader"; "clone"; "from_http_client_factory"; "chatgpt_config_bundle_loader"]

(* cloud-config/src/bundle_loader.rs: fn sign_in *)
let sign_in ~manager:manager ~attempt:attempt ~method_:method_ () =
  Codex_provider_surface_semantics.apply ~crate:"cloud-config" ~file:"cloud-config/src/bundle_loader.rs" ~name:"sign_in" ~params:[("manager", manager); ("attempt", attempt); ("method_", method_)] ~literals:["Device sign-in requires config_server.oauth.device_authorization_url"] ~numbers:[] ~calls:["login"; "config"; "is_none"; "other"; "login_with_device_code"; "pending"]

(* cloud-config/src/cache.rs: const CLOUD_CONFIG_BUNDLE_CACHE_FILENAME *)
let cloud_config_bundle_cache_filename = "cloud-config-bundle-cache.json"

(* cloud-config/src/cache.rs: struct CloudConfigBundleCache *)
type cloud_config_bundle_cache = {
  cloud_config_bundle_cache_path : Codex_json.t;
}
let cloud_config_bundle_cache_make ~path () = Codex_json.Obj [("path", path)]

(* cloud-config/src/cache.rs: struct CloudConfigBundleCacheError *)
type cloud_config_bundle_cache_error = Codex_json.t
let cloud_config_bundle_cache_error_make ~value () = value

(* cloud-config/src/cache.rs: struct CloudConfigBundleCacheFile *)
type cloud_config_bundle_cache_file = {
  cloud_config_bundle_cache_file_signed_payload : Codex_json.t;
  cloud_config_bundle_cache_file_signature : Codex_json.t;
}
let cloud_config_bundle_cache_file_make ~signed_payload ~signature () = Codex_json.Obj [("signed_payload", signed_payload); ("signature", signature)]

(* cloud-config/src/cache.rs: struct CloudConfigBundleCacheSignedPayload *)
type cloud_config_bundle_cache_signed_payload = {
  cloud_config_bundle_cache_signed_payload_version : Codex_json.t;
  cloud_config_bundle_cache_signed_payload_cached_at : Codex_json.t;
  cloud_config_bundle_cache_signed_payload_expires_at : Codex_json.t;
  cloud_config_bundle_cache_signed_payload_chatgpt_user_id : Codex_json.t;
  cloud_config_bundle_cache_signed_payload_account_id : Codex_json.t;
  cloud_config_bundle_cache_signed_payload_bundle : Codex_json.t;
}
let cloud_config_bundle_cache_signed_payload_make ~version ~cached_at ~expires_at ~chatgpt_user_id ~account_id ~bundle () = Codex_json.Obj [("version", version); ("cached_at", cached_at); ("expires_at", expires_at); ("chatgpt_user_id", chatgpt_user_id); ("account_id", account_id); ("bundle", bundle)]

(* cloud-config/src/cache.rs: struct StagedCloudConfigBundleCache *)
type staged_cloud_config_bundle_cache = {
  staged_cloud_config_bundle_cache_temporary : Codex_json.t;
  staged_cloud_config_bundle_cache_destination : Codex_json.t;
}
let staged_cloud_config_bundle_cache_make ~temporary ~destination () = Codex_json.Obj [("temporary", temporary); ("destination", destination)]

(* cloud-config/src/cache.rs: fn cache_payload_bytes *)
let cache_payload_bytes ~payload:payload () =
  Codex_provider_surface_semantics.apply ~crate:"cloud-config" ~file:"cloud-config/src/cache.rs" ~name:"cache_payload_bytes" ~params:[("payload", payload)] ~literals:[] ~numbers:[] ~calls:["to_vec"; "ok"]

(* cloud-config/src/cache.rs: fn publish_if_current *)
let publish_if_current ~revision:revision () =
  Codex_provider_surface_semantics.apply ~crate:"cloud-config" ~file:"cloud-config/src/cache.rs" ~name:"publish_if_current" ~params:[("revision", revision)] ~literals:[] ~numbers:[] ~calls:["spawn_blocking"; "commit_if_current"; "persist"; "map"; "map_err"]

(* cloud-config/src/cache.rs: fn sign_cache_payload *)
let sign_cache_payload ~payload_bytes:payload_bytes () =
  Codex_provider_surface_semantics.apply ~crate:"cloud-config" ~file:"cloud-config/src/cache.rs" ~name:"sign_cache_payload" ~params:[("payload_bytes", payload_bytes)] ~literals:[] ~numbers:[] ~calls:["new_from_slice"; "ok"; "update"; "finalize"; "into_bytes"; "encode"]

(* cloud-config/src/cache.rs: fn verify_cache_signature *)
let verify_cache_signature ~payload_bytes:payload_bytes ~signature:signature () =
  Codex_provider_surface_semantics.apply ~crate:"cloud-config" ~file:"cloud-config/src/cache.rs" ~name:"verify_cache_signature" ~params:[("payload_bytes", payload_bytes); ("signature", signature)] ~literals:[] ~numbers:[] ~calls:["decode"; "iter"; "any"; "verify_cache_signature_with_key"]

(* cloud-config/src/chatgpt.rs: struct ChatGptSource *)
type chat_gpt_source = {
  chat_gpt_source_auth_manager : Codex_json.t;
  chat_gpt_source_client : Codex_json.t;
}
let chat_gpt_source_make ~auth_manager ~client () = Codex_json.Obj [("auth_manager", auth_manager); ("client", client)]

(* cloud-config/src/validation.rs: fn validate_bundle *)
let validate_bundle ~bundle:bundle ~base_dir:base_dir () =
  Codex_provider_surface_semantics.apply ~crate:"cloud-config" ~file:"cloud-config/src/validation.rs" ~name:"validate_bundle" ~params:[("bundle", bundle); ("base_dir", base_dir)] ~literals:["invalid cloud config bundle: invalid TOML"; "invalid cloud config bundle: invalid model provider configuration"] ~numbers:[] ~calls:["from_bundle"; "clone"; "map_err"; "new"; "compose_requirements"; "and_then"; "validate_model_providers"]

(* connectors/src/connector_runtime/disk_persistence.rs: fn read_cached_codex_apps_tools *)
let read_cached_codex_apps_tools ~cache_context:cache_context () =
  Codex_provider_surface_semantics.apply ~crate:"connectors" ~file:"connectors/src/connector_runtime/disk_persistence.rs" ~name:"read_cached_codex_apps_tools" ~params:[("cache_context", cache_context)] ~literals:[] ~numbers:[] ~calls:["load_cached_connector_runtime_for_identity"; "map"; "to_vec"]

(* connectors/src/connector_runtime/disk_persistence.rs: fn write_cached_codex_apps_tools *)
let write_cached_codex_apps_tools ~cache_context:cache_context ~tools:tools () =
  Codex_provider_surface_semantics.apply ~crate:"connectors" ~file:"connectors/src/connector_runtime/disk_persistence.rs" ~name:"write_cached_codex_apps_tools" ~params:[("cache_context", cache_context); ("tools", tools)] ~literals:[] ~numbers:["0"] ~calls:["into"; "new"; "now"; "write_cached_connector_runtime"]

(* connectors/src/connector_runtime/disk_persistence.rs: fn write_cached_codex_apps_tools_for_test *)
let write_cached_codex_apps_tools_for_test ~cache_context:cache_context ~server_info:server_info ~tools:tools () =
  Codex_provider_surface_semantics.apply ~crate:"connectors" ~file:"connectors/src/connector_runtime/disk_persistence.rs" ~name:"write_cached_codex_apps_tools_for_test" ~params:[("cache_context", cache_context); ("server_info", server_info); ("tools", tools)] ~literals:[] ~numbers:["0"] ~calls:["into"; "new"; "now"; "persist_codex_apps_cache"]

(* connectors/src/connector_runtime/mod.rs: enum ConnectorRuntimeFetchSource *)
type connector_runtime_fetch_source =
  | Connector_runtime_fetch_source_Startup of Codex_json.t
  | Connector_runtime_fetch_source_HardRefresh of Codex_json.t
let connector_runtime_fetch_source_variants = ["Startup"; "HardRefresh"]

(* connectors/src/connector_runtime/mod.rs: struct ConnectorRuntimeFetchTicket *)
type connector_runtime_fetch_ticket = {
  connector_runtime_fetch_ticket_discovery_revision : Codex_json.t;
  connector_runtime_fetch_ticket_generation : Codex_json.t;
  connector_runtime_fetch_ticket_source : Codex_json.t;
}
let connector_runtime_fetch_ticket_make ~discovery_revision ~generation ~source () = Codex_json.Obj [("discovery_revision", discovery_revision); ("generation", generation); ("source", source)]

(* connectors/src/connector_runtime/mod.rs: fn cached_server_info *)
let cached_server_info  () =
  Codex_provider_surface_semantics.apply ~crate:"connectors" ~file:"connectors/src/connector_runtime/mod.rs" ~name:"cached_server_info" ~params:[] ~literals:[] ~numbers:[] ~calls:["load_server_info"; "as_deref"]

(* connectors/src/connector_runtime/mod.rs: fn shares_account_snapshot *)
let shares_account_snapshot  () =
  Codex_provider_surface_semantics.apply ~crate:"connectors" ~file:"connectors/src/connector_runtime/mod.rs" ~name:"shares_account_snapshot" ~params:[] ~literals:[] ~numbers:[] ~calls:["is_some"]

(* connectors/src/connector_runtime/mod.rs: fn shares_snapshot *)
let shares_snapshot  () =
  Codex_provider_surface_semantics.apply ~crate:"connectors" ~file:"connectors/src/connector_runtime/mod.rs" ~name:"shares_snapshot" ~params:[] ~literals:[] ~numbers:[] ~calls:["shares_account_snapshot"]

(* connectors/src/lib.rs: const CONNECTORS_CACHE_TTL *)
let connectors_cache_ttl = "connectors/CONNECTORS_CACHE_TTL"

(* connectors/src/lib.rs: struct DirectoryApp *)
type directory_app = {
  directory_app_id : Codex_json.t;
  directory_app_name : Codex_json.t;
  directory_app_description : Codex_json.t;
  directory_app_app_metadata : Codex_json.t;
  directory_app_branding : Codex_json.t;
  directory_app_labels : Codex_json.t;
  directory_app_logo_url : Codex_json.t;
  directory_app_logo_url_dark : Codex_json.t;
  directory_app_icon_assets : Codex_json.t;
  directory_app_icon_dark_assets : Codex_json.t;
  directory_app_distribution_channel : Codex_json.t;
  directory_app_visibility : Codex_json.t;
}
let directory_app_make ~id ~name ~description ~app_metadata ~branding ~labels ~logo_url ~logo_url_dark ~icon_assets ~icon_dark_assets ~distribution_channel ~visibility () = Codex_json.Obj [("id", id); ("name", name); ("description", description); ("app_metadata", app_metadata); ("branding", branding); ("labels", labels); ("logo_url", logo_url); ("logo_url_dark", logo_url_dark); ("icon_assets", icon_assets); ("icon_dark_assets", icon_dark_assets); ("distribution_channel", distribution_channel); ("visibility", visibility)]

(* connectors/src/lib.rs: fn cached_directory_connectors *)
let cached_directory_connectors ~cache_context:cache_context () =
  Codex_provider_surface_semantics.apply ~crate:"connectors" ~file:"connectors/src/lib.rs" ~name:"cached_directory_connectors" ~params:[("cache_context", cache_context)] ~literals:[] ~numbers:[] ~calls:["cached_directory_connectors_in_memory"; "load_cached_directory_connectors_from_disk"; "from"; "write_cached_directory_connectors_in_memory"; "clone"]

(* connectors/src/metadata_store.rs: fn fresh_records *)
let fresh_records ~ids:ids ~include_tools:include_tools () =
  Codex_provider_surface_semantics.apply ~crate:"connectors" ~file:"connectors/src/metadata_store.rs" ~name:"fresh_records" ~params:[("ids", ids); ("include_tools", include_tools)] ~literals:[] ~numbers:[] ~calls:["lock"; "unwrap_or_else"; "get"; "new"; "now"; "iter"; "filter_map"; "filter"; "is_some"; "map"; "clone"; "collect"]

(* connectors/src/snapshot.rs: fn from_connector_ids *)
let from_connector_ids ~plugin_id:plugin_id ~plugin_display_name:plugin_display_name ~connector_ids:connector_ids () =
  Codex_provider_surface_semantics.apply ~crate:"connectors" ~file:"connectors/src/snapshot.rs" ~name:"from_connector_ids" ~params:[("plugin_id", plugin_id); ("plugin_display_name", plugin_display_name); ("connector_ids", connector_ids)] ~literals:[] ~numbers:["0"] ~calls:["new"; "into_iter"; "filter"; "trim"; "is_empty"; "insert"; "clone"; "collect"; "into"]

(* connectors/src/snapshot.rs: fn plugin_display_name *)
let plugin_display_name  () =
  Codex_provider_surface_semantics.apply ~crate:"connectors" ~file:"connectors/src/snapshot.rs" ~name:"plugin_display_name" ~params:[] ~literals:[] ~numbers:[] ~calls:[]

(* install-context/src/lib.rs: struct InstallContext *)
type install_context = {
  install_context_method_ : Codex_json.t;
  install_context_package_layout : Codex_json.t;
  install_context_executable_stamp : Codex_json.t;
}
let install_context_make ~method_ ~package_layout ~executable_stamp () = Codex_json.Obj [("method", method_); ("package_layout", package_layout); ("executable_stamp", executable_stamp)]

(* install-context/src/lib.rs: enum InstallMethod *)
type install_method =
  | Install_method_Standalone of Codex_json.t
  | Install_method_Npm of Codex_json.t
  | Install_method_Bun of Codex_json.t
  | Install_method_Pnpm of Codex_json.t
  | Install_method_VitePlus of Codex_json.t
  | Install_method_Brew of Codex_json.t
  | Install_method_Other of Codex_json.t
let install_method_variants = ["Standalone"; "Npm"; "Bun"; "Pnpm"; "VitePlus"; "Brew"; "Other"]

(* runtime-agent-instance/src/actor.rs: struct AgentHost *)
type agent_host = {
  agent_host_id : Codex_json.t;
  agent_host_authorization : Codex_json.t;
}
let agent_host_make ~id ~authorization () = Codex_json.Obj [("id", id); ("authorization", authorization)]

(* runtime-agent-instance/src/actor.rs: struct AuthenticatedActor *)
type authenticated_actor = {
  authenticated_actor_info : Codex_json.t;
}
let authenticated_actor_make ~info () = Codex_json.Obj [("info", info)]

(* runtime-agent-instance/src/bootstrap.rs: struct RuntimeRegistrationRequest *)
type runtime_registration_request = {
  runtime_registration_request_actor_auth : Codex_json.t;
  runtime_registration_request_agent_host_auth : Codex_json.t;
  runtime_registration_request_public_key : Codex_json.t;
  runtime_registration_request_metadata : Codex_json.t;
}
let runtime_registration_request_make ~actor_auth ~agent_host_auth ~public_key ~metadata () = Codex_json.Obj [("actor_auth", actor_auth); ("agent_host_auth", agent_host_auth); ("public_key", public_key); ("metadata", metadata)]

let codex_provider_census_cloud_registry =
  [
    ("cloud-client", "cloud-client/src/activation.rs", "struct", "CollaborationSettings", "collaboration_settings");
    ("cloud-client", "cloud-client/src/activation.rs", "enum", "SubAgentSource", "sub_agent_source");
    ("cloud-client", "cloud-client/src/activation.rs", "struct", "ThreadActivation", "thread_activation");
    ("cloud-client", "cloud-client/src/activation.rs", "enum", "ThreadActiveFlag", "thread_active_flag");
    ("cloud-client", "cloud-client/src/activation.rs", "struct", "ThreadEnvironment", "thread_environment");
    ("cloud-client", "cloud-client/src/activation.rs", "enum", "ThreadHistoryMode", "thread_history_mode");
    ("cloud-client", "cloud-client/src/activation.rs", "struct", "ThreadSnapshot", "thread_snapshot");
    ("cloud-client", "cloud-client/src/activation.rs", "enum", "ThreadStatus", "thread_status");
    ("cloud-client", "cloud-client/src/activation.rs", "fn", "activate", "activate");
    ("cloud-client", "cloud-client/src/activation.rs", "fn", "from_settings", "from_settings");
    ("cloud-client", "cloud-client/src/activation_wire.rs", "struct", "ActiveStatus", "active_status");
    ("cloud-client", "cloud-client/src/activation_wire.rs", "struct", "CustomSource", "custom_source");
    ("cloud-client", "cloud-client/src/activation_wire.rs", "struct", "GranularApproval", "granular_approval");
    ("cloud-client", "cloud-client/src/activation_wire.rs", "struct", "GranularApprovalWrapper", "granular_approval_wrapper");
    ("cloud-client", "cloud-client/src/activation_wire.rs", "struct", "IntList", "int_list");
    ("cloud-client", "cloud-client/src/activation_wire.rs", "struct", "NullableString", "nullable_string");
    ("cloud-client", "cloud-client/src/activation_wire.rs", "struct", "OtherSubAgentSource", "other_sub_agent_source");
    ("cloud-client", "cloud-client/src/activation_wire.rs", "struct", "ProtocolError", "protocol_error");
    ("cloud-client", "cloud-client/src/activation_wire.rs", "struct", "ReadOnlySandbox", "read_only_sandbox");
    ("cloud-client", "cloud-client/src/activation_wire.rs", "struct", "StringList", "string_list");
    ("cloud-client", "cloud-client/src/activation_wire.rs", "struct", "SubAgentSourceWrapper", "sub_agent_source_wrapper");
    ("cloud-client", "cloud-client/src/activation_wire.rs", "struct", "ThreadSection", "thread_section");
    ("cloud-client", "cloud-client/src/activation_wire.rs", "struct", "ThreadSectionAppearance", "thread_section_appearance");
    ("cloud-client", "cloud-client/src/activation_wire.rs", "struct", "ThreadSpawnSource", "thread_spawn_source");
    ("cloud-client", "cloud-client/src/activation_wire.rs", "struct", "ThreadSpawnWrapper", "thread_spawn_wrapper");
    ("cloud-client", "cloud-client/src/activation_wire.rs", "struct", "UpdateConfigRequest", "update_config_request");
    ("cloud-client", "cloud-client/src/activation_wire.rs", "struct", "UpdateConfigResponse", "update_config_response");
    ("cloud-client", "cloud-client/src/activation_wire.rs", "struct", "WorkspaceWriteSandbox", "workspace_write_sandbox");
    ("cloud-client", "cloud-client/src/discovery.rs", "struct", "ListThreadsRequest", "list_threads_request");
    ("cloud-client", "cloud-client/src/discovery.rs", "struct", "ListThreadsResponse", "list_threads_response");
    ("cloud-client", "cloud-client/src/discovery.rs", "struct", "MoveThreadToSectionRequest", "move_thread_to_section_request");
    ("cloud-client", "cloud-client/src/discovery.rs", "struct", "ReadThreadMetadata", "read_thread_metadata");
    ("cloud-client", "cloud-client/src/discovery.rs", "struct", "StringPatch", "string_patch");
    ("cloud-client", "cloud-client/src/discovery.rs", "struct", "ThreadList", "thread_list");
    ("cloud-client", "cloud-client/src/discovery.rs", "struct", "ThreadReadStateMap", "thread_read_state_map");
    ("cloud-client", "cloud-client/src/discovery.rs", "struct", "ThreadUnreadPositionThreadStart", "thread_unread_position_thread_start");
    ("cloud-client", "cloud-client/src/discovery.rs", "struct", "ThreadUnreadPositionTurn", "thread_unread_position_turn");
    ("cloud-client", "cloud-client/src/fork.rs", "const", "FORK_SOURCE", "fork_source");
    ("cloud-client", "cloud-client/src/history_wire.rs", "struct", "ItemEntry", "item_entry");
    ("cloud-client", "cloud-client/src/history_wire.rs", "struct", "ItemsRequest", "items_request");
    ("cloud-client", "cloud-client/src/history_wire.rs", "struct", "TurnsRequest", "turns_request");
    ("cloud-client", "cloud-client/src/item_wire.rs", "struct", "AgentQuestion", "agent_question");
    ("cloud-client", "cloud-client/src/item_wire.rs", "struct", "AgentQuestionList", "agent_question_list");
    ("cloud-client", "cloud-client/src/item_wire.rs", "struct", "CommandAction", "command_action");
    ("cloud-client", "cloud-client/src/item_wire.rs", "struct", "CommandActionList", "command_action_list");
    ("cloud-client", "cloud-client/src/item_wire.rs", "struct", "ListFilesAction", "list_files_action");
    ("cloud-client", "cloud-client/src/item_wire.rs", "struct", "MessageFileEnvironment", "message_file_environment");
    ("cloud-client", "cloud-client/src/item_wire.rs", "struct", "MessagePhase", "message_phase");
    ("cloud-client", "cloud-client/src/item_wire.rs", "enum", "MessagePhaseValue", "message_phase_value");
    ("cloud-client", "cloud-client/src/item_wire.rs", "struct", "ReadAction", "read_action");
    ("cloud-client", "cloud-client/src/item_wire.rs", "struct", "SearchAction", "search_action");
    ("cloud-client", "cloud-client/src/item_wire.rs", "struct", "UnknownAction", "unknown_action");
    ("cloud-client", "cloud-client/src/lib.rs", "fn", "matches_account", "matches_account");
    ("cloud-client", "cloud-client/src/lib.rs", "fn", "read_thread_name", "read_thread_name");
    ("cloud-client", "cloud-client/src/lib.rs", "fn", "set_thread_name", "set_thread_name");
    ("cloud-client", "cloud-client/src/prewarm.rs", "const", "DEFAULT_ENVIRONMENT_CONFIG_ID", "default_environment_config_id");
    ("cloud-client", "cloud-client/src/prewarm.rs", "struct", "EnvironmentList", "environment_list");
    ("cloud-client", "cloud-client/src/prewarm.rs", "struct", "EnvironmentOverrides", "environment_overrides");
    ("cloud-client", "cloud-client/src/prewarm.rs", "struct", "ManagedEnvironment", "managed_environment");
    ("cloud-client", "cloud-client/src/prewarm.rs", "struct", "PluginsMcp", "plugins_mcp");
    ("cloud-client", "cloud-client/src/prewarm.rs", "struct", "PrewarmRequest", "prewarm_request");
    ("cloud-client", "cloud-client/src/prewarm.rs", "struct", "PrewarmResponse", "prewarm_response");
    ("cloud-client", "cloud-client/src/prewarm.rs", "struct", "ProjectEnvironment", "project_environment");
    ("cloud-client", "cloud-client/src/prewarm.rs", "struct", "RepositoryOverride", "repository_override");
    ("cloud-client", "cloud-client/src/prewarm.rs", "struct", "RepositoryOverrides", "repository_overrides");
    ("cloud-client", "cloud-client/src/prewarm.rs", "struct", "ThreadConfig", "thread_config");
    ("cloud-client", "cloud-client/src/realtime_events.rs", "enum", "VoiceEvent", "voice_event");
    ("cloud-client", "cloud-client/src/transcript.rs", "enum", "DecodeFailure", "decode_failure");
    ("cloud-client", "cloud-client/src/transcript.rs", "struct", "FileUpdate", "file_update");
    ("cloud-client", "cloud-client/src/transcript.rs", "enum", "InventoryChange", "inventory_change");
    ("cloud-client", "cloud-client/src/transcript.rs", "struct", "PatchUpdate", "patch_update");
    ("cloud-client", "cloud-client/src/transcript.rs", "struct", "TranscriptEvent", "transcript_event");
    ("cloud-client", "cloud-client/src/transcript.rs", "enum", "TurnStatus", "turn_status");
    ("cloud-client", "cloud-client/src/transcript.rs", "fn", "inventory_change", "cloud_client_inventory_change");
    ("cloud-client", "cloud-client/src/transcript_wire.rs", "struct", "ChangeKind", "change_kind");
    ("cloud-client", "cloud-client/src/transcript_wire.rs", "struct", "SelectedMessages", "selected_messages");
    ("cloud-client", "cloud-client/src/transcript_wire.rs", "struct", "StatusUpdate", "status_update");
    ("cloud-client", "cloud-client/src/transcript_wire.rs", "struct", "TurnUpdate", "turn_update");
    ("cloud-client", "cloud-client/src/transport.rs", "struct", "HttpPool", "http_pool");
    ("cloud-client", "cloud-client/src/turns.rs", "enum", "ImageDetail", "image_detail");
    ("cloud-client", "cloud-client/src/turns.rs", "enum", "ImageReference", "image_reference");
    ("cloud-client", "cloud-client/src/turns_wire.rs", "struct", "AddRequest", "add_request");
    ("cloud-client", "cloud-client/src/turns_wire.rs", "struct", "AddResponse", "add_response");
    ("cloud-client", "cloud-client/src/turns_wire.rs", "struct", "AdditionalContextEntry", "additional_context_entry");
    ("cloud-client", "cloud-client/src/turns_wire.rs", "enum", "AdditionalContextKind", "additional_context_kind");
    ("cloud-client", "cloud-client/src/turns_wire.rs", "enum", "ImageValue", "image_value");
    ("cloud-client", "cloud-client/src/turns_wire.rs", "struct", "InterruptRequest", "interrupt_request");
    ("cloud-client", "cloud-client/src/turns_wire.rs", "struct", "TextElement", "text_element");
    ("cloud-client", "cloud-client/src/turns_wire.rs", "struct", "UserInput", "user_input");
    ("cloud-client", "cloud-client/src/types.rs", "struct", "ResumeRequest", "resume_request");
    ("cloud-client", "cloud-client/src/types.rs", "struct", "RpcStatus", "rpc_status");
    ("cloud-client", "cloud-client/src/wire.rs", "struct", "AttachResponse", "attach_response");
    ("cloud-client", "cloud-client/src/wire.rs", "struct", "EmptyResponse", "empty_response");
    ("cloud-client", "cloud-client/src/wire.rs", "struct", "RawDecoder", "raw_decoder");
    ("cloud-client", "cloud-client/src/wire.rs", "struct", "RawResponseCodec", "raw_response_codec");
    ("cloud-client", "cloud-client/src/wire.rs", "struct", "ReadThreadResponse", "read_thread_response");
    ("cloud-client", "cloud-client/src/wire.rs", "struct", "SetThreadNameRequest", "set_thread_name_request");
    ("cloud-client", "cloud-client/src/wire.rs", "struct", "ThreadIdRequest", "thread_id_request");
    ("cloud-client", "cloud-client/src/wire.rs", "struct", "ThreadSnapshotResponse", "thread_snapshot_response");
    ("cloud-client", "cloud-client/src/wire.rs", "struct", "UploadFeedbackRequest", "upload_feedback_request");
    ("cloud-client", "cloud-client/src/wire.rs", "struct", "UploadFeedbackResponse", "upload_feedback_response");
    ("cloud-config", "cloud-config/src/backend.rs", "fn", "auth_failure", "auth_failure");
    ("cloud-config", "cloud-config/src/bundle_loader.rs", "fn", "managed_config_bundle_loader", "managed_config_bundle_loader");
    ("cloud-config", "cloud-config/src/bundle_loader.rs", "fn", "sign_in", "sign_in");
    ("cloud-config", "cloud-config/src/cache.rs", "const", "CLOUD_CONFIG_BUNDLE_CACHE_FILENAME", "cloud_config_bundle_cache_filename");
    ("cloud-config", "cloud-config/src/cache.rs", "struct", "CloudConfigBundleCache", "cloud_config_bundle_cache");
    ("cloud-config", "cloud-config/src/cache.rs", "struct", "CloudConfigBundleCacheError", "cloud_config_bundle_cache_error");
    ("cloud-config", "cloud-config/src/cache.rs", "struct", "CloudConfigBundleCacheFile", "cloud_config_bundle_cache_file");
    ("cloud-config", "cloud-config/src/cache.rs", "struct", "CloudConfigBundleCacheSignedPayload", "cloud_config_bundle_cache_signed_payload");
    ("cloud-config", "cloud-config/src/cache.rs", "struct", "StagedCloudConfigBundleCache", "staged_cloud_config_bundle_cache");
    ("cloud-config", "cloud-config/src/cache.rs", "fn", "cache_payload_bytes", "cache_payload_bytes");
    ("cloud-config", "cloud-config/src/cache.rs", "fn", "publish_if_current", "publish_if_current");
    ("cloud-config", "cloud-config/src/cache.rs", "fn", "sign_cache_payload", "sign_cache_payload");
    ("cloud-config", "cloud-config/src/cache.rs", "fn", "verify_cache_signature", "verify_cache_signature");
    ("cloud-config", "cloud-config/src/chatgpt.rs", "struct", "ChatGptSource", "chat_gpt_source");
    ("cloud-config", "cloud-config/src/validation.rs", "fn", "validate_bundle", "validate_bundle");
    ("connectors", "connectors/src/connector_runtime/disk_persistence.rs", "fn", "read_cached_codex_apps_tools", "read_cached_codex_apps_tools");
    ("connectors", "connectors/src/connector_runtime/disk_persistence.rs", "fn", "write_cached_codex_apps_tools", "write_cached_codex_apps_tools");
    ("connectors", "connectors/src/connector_runtime/disk_persistence.rs", "fn", "write_cached_codex_apps_tools_for_test", "write_cached_codex_apps_tools_for_test");
    ("connectors", "connectors/src/connector_runtime/mod.rs", "enum", "ConnectorRuntimeFetchSource", "connector_runtime_fetch_source");
    ("connectors", "connectors/src/connector_runtime/mod.rs", "struct", "ConnectorRuntimeFetchTicket", "connector_runtime_fetch_ticket");
    ("connectors", "connectors/src/connector_runtime/mod.rs", "fn", "cached_server_info", "cached_server_info");
    ("connectors", "connectors/src/connector_runtime/mod.rs", "fn", "shares_account_snapshot", "shares_account_snapshot");
    ("connectors", "connectors/src/connector_runtime/mod.rs", "fn", "shares_snapshot", "shares_snapshot");
    ("connectors", "connectors/src/lib.rs", "const", "CONNECTORS_CACHE_TTL", "connectors_cache_ttl");
    ("connectors", "connectors/src/lib.rs", "struct", "DirectoryApp", "directory_app");
    ("connectors", "connectors/src/lib.rs", "fn", "cached_directory_connectors", "cached_directory_connectors");
    ("connectors", "connectors/src/metadata_store.rs", "fn", "fresh_records", "fresh_records");
    ("connectors", "connectors/src/snapshot.rs", "fn", "from_connector_ids", "from_connector_ids");
    ("connectors", "connectors/src/snapshot.rs", "fn", "plugin_display_name", "plugin_display_name");
    ("install-context", "install-context/src/lib.rs", "struct", "InstallContext", "install_context");
    ("install-context", "install-context/src/lib.rs", "enum", "InstallMethod", "install_method");
    ("runtime-agent-instance", "runtime-agent-instance/src/actor.rs", "struct", "AgentHost", "agent_host");
    ("runtime-agent-instance", "runtime-agent-instance/src/actor.rs", "struct", "AuthenticatedActor", "authenticated_actor");
    ("runtime-agent-instance", "runtime-agent-instance/src/bootstrap.rs", "struct", "RuntimeRegistrationRequest", "runtime_registration_request");
  ]
let codex_provider_census_cloud_registry_count = 135
