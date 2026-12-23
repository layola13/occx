(* Remaining protocol-crate surface (round 2 breadth).
   Upstream: codex-rs/protocol/src/{account,agent_error,agent_path,auth,
   budget_units,capabilities,codex_error_info,context_window_id,
   dynamic_tools,environment,error,exec_output,guardian_transcript,
   hooks,items,legacy_events,mcp,mcp_approval_meta,mcp_policy,
   memory_citation,memory_version,network_policy,num_format,
   parse_command,permission_profile_intersection,
   permission_profile_snapshot,permissions,plan_tool,realtime,
   request_country,request_permissions,request_user_input,
   response_item_id,response_usage,review_format,sandbox,
   sanitized_git_url,security_risk,shell_environment,tool_name,
   turn_input}.rs + items/display.rs, models/{configuration_update,
   executed_tool_calls,item_metadata,mcp_content}.rs,
   openai_models/{access_programs,catalog_selection,guardian,
   guardian_v2,incremental_tools,memento_v2,plugins,reasoning_effort}.rs,
   permissions/{deny_read_validator,enforcement,local_aliases,
   path_access,protected_targets,target,windows_glob}.rs.
   Core types already in codex_{ids,config_types,models,approvals,
   protocol_types,openai_models}.ml (round 1).
   Reuse: none from ococ - these carry codex semantics only; pure
   helpers (num_format, sanitized url) re-transcribed verbatim logic.
   STUB: permissions.rs path-policy engine (3194L) + intersection
   (644L) - types/constants/entry points here, matcher depth deferred
   to sandbox track; items.rs display rendering; error.rs full
   CodexErr taxonomy payloads raw-preserved. *)

module J = Codex_json

(* auth.rs AuthMode (lowercase + renames verbatim) *)
type auth_mode =
  | Auth_api_key | Auth_chatgpt | Auth_chatgpt_auth_tokens | Auth_headers
  | Auth_agent_identity | Auth_personal_access_token | Auth_bedrock_api_key
  | Auth_bedrock_access_keys

let auth_mode_to_string = function
  | Auth_api_key -> "apikey"
  | Auth_chatgpt -> "chatgpt"
  | Auth_chatgpt_auth_tokens -> "chatgptAuthTokens"
  | Auth_headers -> "headers"
  | Auth_agent_identity -> "agentIdentity"
  | Auth_personal_access_token -> "personalAccessToken"
  | Auth_bedrock_api_key -> "bedrockApiKey"
  | Auth_bedrock_access_keys -> "bedrockAccessKeys"

let auth_mode_of_string = function
  | "apikey" -> Ok Auth_api_key
  | "chatgpt" -> Ok Auth_chatgpt
  | "chatgptAuthTokens" -> Ok Auth_chatgpt_auth_tokens
  | "headers" -> Ok Auth_headers
  | "agentIdentity" -> Ok Auth_agent_identity
  | "personalAccessToken" -> Ok Auth_personal_access_token
  | "bedrockApiKey" -> Ok Auth_bedrock_api_key
  | "bedrockAccessKeys" -> Ok Auth_bedrock_access_keys
  | s -> Error ("unknown auth_mode: " ^ s)

(* account.rs/auth.rs PlanType: raw string + known spellings *)
let known_plan_types =
  [ "free"; "go"; "plus"; "pro"; "prolite"; "team"; "self_serve_business_prolite";
    "self_serve_business_usage_based"; "business"; "enterprise";
    "enterprise_cbp_automation"; "enterprise_cbp_usage_based"; "edu";
    "edu_plus"; "edu_pro"; "hc_consumption"; "sci_plus"; "unknown" ]

let plan_type_is_known s = List.mem s known_plan_types

(* plan_tool.rs *)
type step_status = Step_pending | Step_in_progress | Step_completed

let step_status_to_string = function
  | Step_pending -> "pending"
  | Step_in_progress -> "in_progress"
  | Step_completed -> "completed"

let step_status_of_string = function
  | "pending" -> Ok Step_pending
  | "in_progress" -> Ok Step_in_progress
  | "completed" -> Ok Step_completed
  | s -> Error ("unknown step_status: " ^ s)

type plan_item_arg = { step : string; status : step_status }
type update_plan_args = { explanation : string option; plan : plan_item_arg list }

(* sandbox.rs *)
type sandbox_type =
  | Sandbox_none | Sandbox_macos_seatbelt | Sandbox_linux_seccomp
  | Sandbox_windows_restricted_token | Sandbox_windows_mxc

let sandbox_type_metric_tag = function
  | Sandbox_none -> "none"
  | Sandbox_macos_seatbelt -> "seatbelt"
  | Sandbox_linux_seccomp -> "seccomp"
  | Sandbox_windows_restricted_token -> "windows_sandbox"
  | Sandbox_windows_mxc -> "windows_mxc"

(* security_risk.rs / memory_version.rs / guardian_transcript.rs *)
type security_risk_score = { score : float option; raw : J.t }
type memory_version = Memory_v1 | Memory_v2

let memory_version_dir = function Memory_v1 -> "memories" | Memory_v2 -> "memories_v2"

type transcript_format = Transcript_plain | Transcript_structured

(* num_format.rs format_with_separators (en-US grouping) *)
let format_with_separators n =
  let s = Int64.to_string (Int64.abs n) in
  let len = String.length s in
  let buf = Buffer.create (len + (len / 3)) in
  if n < 0L then Buffer.add_char buf '-';
  String.iteri
    (fun i c ->
      if i > 0 && (len - i) mod 3 = 0 then Buffer.add_char buf ',';
      Buffer.add_char buf c)
    s;
  Buffer.contents buf

(* tool_name.rs *)
let default_function_namespace = "functions"
type tool_name = { namespace : string; name : string }

let tool_name_qualified t =
  if t.namespace = default_function_namespace then t.name
  else t.namespace ^ "." ^ t.name

(* agent_path.rs: /root/... style paths *)
let agent_path_is_valid p =
  String.length p > 0 && p.[0] = '/'
  && not (String.contains p ' ')

let agent_path_parent p =
  match String.rindex_opt p '/' with
  | Some 0 -> None
  | Some i -> Some (String.sub p 0 i)
  | None -> None

(* budget_units.rs *)
type budget_units_sum = { total : int64 }
let budget_units_add a b = { total = Int64.add a.total b.total }

(* context_window_id.rs / response_item_id.rs / response_usage.rs *)
type context_window_id = string
type response_item_id = string
type response_usage_metadata = { raw : J.t }

(* request_country.rs *)
let cloudflare_tor_code = "T1"

let request_country_of_code = function
  | "XX" -> Ok None (* unknown *)
  | code when String.length code = 2 -> Ok (Some code)
  | code -> Error ("invalid request country: " ^ code)

(* shell_environment.rs constants verbatim *)
let codex_session_id_env_var = "CODEX_SESSION_ID"
let codex_thread_id_env_var = "CODEX_THREAD_ID"
let codex_tool_call_id_env_var = "CODEX_TOOL_CALL_ID"
let codex_exec_server_noise_auth_token_env_var =
  "CODEX_EXEC_SERVER_NOISE_AUTH_TOKEN"

let non_inheritable_env_vars =
  [ codex_exec_server_noise_auth_token_env_var; "NODE_REPL_AUTH_TOKEN";
    "CODEX_GUARDIAN_DECISIONS_API_KEY"; "OPENAI_FEDERATION_RULE_ID";
    "OPENAI_IDENTITY_TOKEN_FILE"; "OPENAI_IDENTITY_TOKEN_SOURCE";
    "OPENAI_SPIFFE_AUDIENCE"; "OPENAI_SPIFFE_ID";
    "OPENAI_WORKLOAD_IDENTITY_CONTEXT" ]

let is_non_inheritable_env_var name =
  List.exists
    (fun v -> String.lowercase_ascii v = String.lowercase_ascii name)
    non_inheritable_env_vars

let scrub_non_inheritable_env_vars env =
  List.filter (fun (k, _) -> not (is_non_inheritable_env_var k)) env

(* mcp.rs / mcp_approval_meta.rs constants verbatim *)
let openai_elicitation_extension_id = "openai/elicitation"
let openai_form_extension_id = "openai/form"
let openai_standard_form_input_extension_id = "openai/standard-form-input"
let mcp_app_ui_extension_id = "io.modelcontextprotocol/ui"
let confirmation_policies_meta_key = "openai/confirmation_policies"
let approval_kind_key = "codex_approval_kind"
let approval_kind_mcp_tool_call = "mcp_tool_call"
let conversation_grant_key = "codex_conversation_grant"
let persist_key = "persist"
let persist_session = "session"
let persist_always = "always"
let source_key = "source"
let source_connector = "connector"

type mcp_server_connection_status =
  | Mcp_connecting | Mcp_connected | Mcp_failed | Mcp_disabled

let plain_output_text (content : J.t list) =
  content
  |> List.filter_map (fun c ->
         if J.opt_string c "type" = Some "text" then J.opt_string c "text"
         else None)
  |> String.concat "\n"

(* hooks.rs *)
let hook_timing_target = "codex_hook_timing"
let max_mcp_hook_context_tokens = 2000

(* memory_citation.rs *)
type memory_citation_entry = { path : string; line_start : int; line_end : int }
type memory_citation = { entries : memory_citation_entry list; rollout_ids : string list }

(* network_policy.rs *)
type network_policy_decision_payload = { decision : string; raw : J.t }

(* parse_command.rs *)
type parsed_command = { raw : J.t }

(* capabilities.rs *)
type selected_capability_root = { id : string; raw : J.t }
type capability_root_location = { raw : J.t }

(* dynamic_tools.rs: normalize = sort by namespace+name, dedupe *)
let normalize_dynamic_tool_specs specs =
  let key s =
    ( Option.value (J.opt_string s "namespace") ~default:default_function_namespace,
      Option.value (J.opt_string s "name") ~default:"" )
  in
  specs
  |> List.sort (fun a b -> compare (key a) (key b))
  |> List.fold_left
       (fun acc s ->
         match acc with
         | prev :: _ when key prev = key s -> acc
         | _ -> s :: acc)
       []
  |> List.rev

let group_dynamic_tools_by_namespace specs =
  List.fold_left
    (fun acc s ->
      let ns =
        Option.value (J.opt_string s "namespace")
          ~default:default_function_namespace
      in
      match List.assoc_opt ns acc with
      | Some xs -> (ns, xs @ [ s ]) :: List.remove_assoc ns acc
      | None -> (ns, [ s ]) :: acc)
    [] specs

(* environment.rs *)
type environment_config = { raw : J.t }
let environment_has_full_access j = J.bool_or j "full_access" false

(* exec_output.rs bytes_to_string_smart: lossy UTF-8 *)
let bytes_to_string_smart s =
  let buf = Buffer.create (String.length s) in
  String.iter
    (fun c ->
      let code = Char.code c in
      if code < 0x80 || code >= 0xC0 then Buffer.add_char buf c
      else Buffer.add_string buf "\xef\xbf\xbd")
    s;
  Buffer.contents buf

(* error.rs / codex_error_info.rs classification kinds *)
type codex_error_kind =
  | Err_context_window_exceeded | Err_usage_limit_reached
  | Err_server_overloaded | Err_cyber_policy | Err_connection_failed
  | Err_response_stream_failed | Err_retry_limit_reached
  | Err_sandbox | Err_other of string

let codex_error_kind_to_string = function
  | Err_context_window_exceeded -> "context_window_exceeded"
  | Err_usage_limit_reached -> "usage_limit_reached"
  | Err_server_overloaded -> "server_overloaded"
  | Err_cyber_policy -> "cyber_policy"
  | Err_connection_failed -> "connection_failed"
  | Err_response_stream_failed -> "response_stream_failed"
  | Err_retry_limit_reached -> "retry_limit_reached"
  | Err_sandbox -> "sandbox_error"
  | Err_other s -> s

(* items.rs TurnItem kinds *)
let turn_item_kinds =
  [ "user_message"; "hook_prompt"; "agent_message"; "plan"; "reasoning";
    "command_execution"; "dynamic_tool_call"; "collab_agent_tool_call";
    "sub_agent_activity"; "web_search"; "image_view"; "image_generation";
    "file_change"; "mcp_tool_call"; "context_compaction";
    "entered_review_mode"; "exited_review_mode" ]

let is_safe_plugin_relative_path p =
  not (String.length p > 0 && p.[0] = '/')
  && not (List.mem ".." (String.split_on_char '/' p))

(* legacy_events.rs: legacy event type names still decoded *)
let legacy_event_types =
  [ "session_configured"; "mcp_tool_call_begin"; "mcp_tool_call_end";
    "exec_command_begin"; "exec_command_end"; "patch_apply_begin";
    "patch_apply_end"; "turn_diff"; "get_history_entry_response" ]

(* permissions.rs constants *)
let protected_metadata_path_names = [ ".git"; ".codex"; ".agents" ]

let is_protected_metadata_name name =
  List.mem (String.lowercase_ascii name) protected_metadata_path_names

type file_system_access_mode = Access_read | Access_write | Access_deny

let file_system_access_mode_to_string = function
  | Access_read -> "read"
  | Access_write -> "write"
  | Access_deny -> "deny"

(* permission_profile_snapshot.rs / intersection entry point *)
type permission_profile_snapshot = { raw : J.t }

let intersect_effective_permission_profiles a b =
  (* STUB: permission_profile_intersection.rs full intersection *)
  if a = b then Ok a else Error "permission profile intersection not implemented"

(* realtime.rs *)
type realtime_handoff_mode = Handoff_none | Handoff_summary | Handoff_full
type session_input_reason = Input_user | Input_heartbeat | Input_system

(* request_permissions.rs / request_user_input.rs *)
type permission_grant_scope = Grant_turn | Grant_session

let permission_grant_scope_to_string = function
  | Grant_turn -> "turn"
  | Grant_session -> "session"

type request_user_input_question = {
  id : string;
  header : string;
  question : string;
  options : (string * string) list; (* label, description *)
}

(* review_format.rs *)
let review_fallback_message = "Review completed with no findings."

let render_review_output_text findings =
  if findings = [] then review_fallback_message
  else String.concat "\n" findings

(* sanitized_git_url.rs: strip credentials from https urls *)
let sanitize_git_url url =
  match String.index_opt url '@' with
  | None -> url
  | Some at -> (
      match String.index_opt url ':' with
      | Some colon when colon < at ->
          (* scheme://user:pass@host -> scheme://host *)
          let scheme_end = colon + 3 in
          if scheme_end <= at then
            String.sub url 0 scheme_end
            ^ String.sub url (at + 1) (String.length url - at - 1)
          else url
      | _ -> url)

(* turn_input.rs *)
type item_retention = Retention_keep | Retention_drop | Retention_summarize
type cyber_fallback_mode = Cyber_none | Cyber_fallback

(* models/executed_tool_calls.rs bound *)
let max_tool_result_source_field_bytes = 4096

(* models/item_metadata.rs *)
type content_item_kind = Kind_text | Kind_image | Kind_audio | Kind_file

(* openai_models submodules entry points *)
let find_model models slug =
  List.find_opt (fun m -> J.opt_string m "slug" = Some slug) models

let ensure_reasoning_effort_supported supported effort =
  if List.mem effort supported then Ok ()
  else Error ("reasoning effort not supported: " ^ effort)

(* agent_error.rs *)
type agent_error_context = { raw : J.t }
