(* Completeness round (2026-12-24): the 52 Unmapped_name pub fns
   of the protocol crate (approvals/config_types/dynamic_tools/
   error/hooks/mcp/models/network_policy/openai_models/
   permissions/protocol/response_item_id/sandbox/shell_environment/
   thread_id/tool_name/turn_input/user_input), semantic 1:1 over
   the Codex_pubfn_residual_values record shape.  Reuse:
   Codex_protocol_auxiliary_types.populate_env /
   normalize_dynamic_tool_specs, Codex_openai_models guardian
   scope, Codex_json (ococ lib/json.ml shape). *)

open Codex_pubfn_residual_values
module J = Codex_json
module Aux = Codex_protocol_auxiliary_types

(* approvals.rs ExecApprovalRequestEvent::starts_command *)
let starts_command e =
  str_field_or e "kind" "" = "command"
  && not (is_some_field e "approval_id")
  && not (is_some_field e "network_approval_context")

(* approvals.rs effective_available_decisions: stored list wins,
   else legacy default_available_decisions logic (mirrors
   Codex_approvals.default_available_decisions). *)
let effective_available_decisions e =
  match opt_field e "available_decisions" with
  | Some (J.Array ds) -> ds
  | _ ->
      if is_some_field e "network_approval_context" then
        let base = [ vs "approved"; vs "approved_for_session" ] in
        let with_amendment =
          match
            List.find_opt
              (fun a -> str_field_or a "action" "" = "allow")
              (list_field e "proposed_network_policy_amendments")
          with
          | Some amendment ->
              base
              @ [ vobj
                    [ ("network_policy_amendment", amendment) ] ]
          | None -> base
        in
        with_amendment @ [ vs "abort" ]
      else if is_some_field e "additional_permissions" then
        [ vs "approved"; vs "abort" ]
      else
        let base = [ vs "approved" ] in
        let base =
          match opt_field e "proposed_execpolicy_amendment" with
          | Some prefix ->
              base
              @ [ vobj
                    [ ("approved_execpolicy_amendment", prefix) ] ]
          | None -> base
        in
        base @ [ vs "abort" ]

(* config_types.rs ModelProviderAuthInfo::refresh_interval:
   NonZeroU64::new(ms).map(Duration::from_millis) *)
let refresh_interval info =
  match int_field info "refresh_interval_ms" with
  | Some ms when ms <> 0 -> Some ms
  | _ -> None

(* config_types.rs ModeKind::is_tui_visible *)
let is_tui_visible mode = mode = "plan" || mode = "default"

(* config_types.rs CollaborationMode::apply_mask *)
let apply_mask mode mask =
  let settings =
    match opt_field mode "settings" with Some s -> s | None -> vobj []
  in
  let pick key =
    match opt_field mask key with
    | Some v -> v
    | None -> (
        match field settings key with Some v -> v | None -> vnull)
  in
  vobj
    [ ( "mode",
        match opt_field mask "mode" with
        | Some m -> m
        | None -> (
            match field mode "mode" with
            | Some m -> m
            | None -> vnull) );
      ( "settings",
        vobj
          [ ("model", pick "model");
            ("reasoning_effort", pick "reasoning_effort");
            ("developer_instructions", pick "developer_instructions")
          ] ) ]

(* dynamic_tools.rs deserialize_dynamic_tool_specs:
   Option<Vec<Value>> then normalize, error as custom. *)
let deserialize_dynamic_tool_specs = function
  | None -> ok None
  | Some values -> ok (Some (Aux.normalize_dynamic_tool_specs values))

(* error.rs CodexErr::InvalidImageRequest (constructor) *)
let invalid_image_request () =
  vobj [ ("details", vs "invalid_image_request") ]

(* hooks.rs HookEventsToml::matcher_groups_mut: the 14 events in
   upstream order, paired with their group lists. *)
let hook_event_fields =
  [ ("pre_model_request", "pre_model_request");
    ("post_model_request", "post_model_request");
    ("pre_tool_use", "pre_tool_use");
    ("permission_request", "permission_request");
    ("post_tool_use", "post_tool_use");
    ("pre_compact", "pre_compact");
    ("post_compact", "post_compact");
    ("session_start", "session_start");
    ("session_end", "session_end");
    ("user_prompt_submit", "user_prompt_submit");
    ("subagent_start", "subagent_start");
    ("subagent_stop", "subagent_stop");
    ("stop", "stop");
    ("interrupt", "interrupt") ]

let matcher_groups_mut toml =
  List.map
    (fun (event, field_name) -> (event, list_field toml field_name))
    hook_event_fields

(* hooks.rs into_matcher_groups: mem::take each group list. *)
let into_matcher_groups toml = matcher_groups_mut toml

(* mcp.rs ClientMcpExtensions::for_mcp_servers: drop client-only
   extension ids (OPENAI_STANDARD_FORM_INPUT_EXTENSION_ID). *)
let mcp_client_only_extension_ids = [ "openai/standard-form-input" ]

let for_mcp_servers extensions =
  List.filter
    (fun (id, _) -> not (List.mem id mcp_client_only_extension_ids))
    extensions

(* models.rs PermissionProfile::workspace_write_with *)
let workspace_write_with ~writable_roots ~network ~exclude_tmpdir_env_var
    ~exclude_slash_tmp =
  vobj
    [ ("type", vs "managed");
      ( "file_system",
        vobj
          [ ("type", vs "workspace_write");
            ("writable_roots", vl (List.map vs writable_roots));
            ("exclude_tmpdir_env_var", vb exclude_tmpdir_env_var);
            ("exclude_slash_tmp", vb exclude_slash_tmp) ] );
      ("network", vs network) ]

(* models.rs FunctionCallOutputPayload::content_items_mut *)
let content_items_mut payload =
  match opt_field payload "body" with
  | Some body when str_field_or body "type" "" = "content_items" ->
      Some (list_field body "items")
  | _ -> None

(* models/executed_tool_calls.rs ResponseItem::
   executed_tool_call_metadata *)
let executed_tool_call_metadata item =
  opt_field item "internal_chat_message_metadata_passthrough"

(* has_same_tool_result_metadata: compare (index, name, arguments,
   tool_result_metadata) for calls whose metadata has an
   observation, in order. *)
let has_same_tool_result_metadata a b =
  let result_metadata item =
    match executed_tool_call_metadata item with
    | None -> []
    | Some metadata ->
        list_field metadata "executed_tool_calls"
        |> List.mapi (fun index call -> (index, call))
        |> List.filter (fun (_, call) ->
               match opt_field call "tool_result_metadata" with
               | Some m -> bool_field_or m "has_observation" false
               | None -> false)
        |> List.map (fun (index, call) ->
               ( index,
                 str_field_or call "name" "",
                 (match field call "arguments" with
                  | Some v -> v
                  | None -> vnull),
                 match field call "tool_result_metadata" with
                 | Some v -> v
                 | None -> vnull ))
  in
  result_metadata a = result_metadata b

(* network_policy.rs NetworkPolicyDecisionPayload::
   is_ask_from_decider.  Strict decode first: a forged
   duplicate-field, wrong-typed or out-of-range wire is
   not an ask-from-decider provenance (previously a raw
   string compare honoured it). *)
let is_ask_from_decider payload =
  match Aux.network_policy_decision_payload_of_json_result payload with
  | Ok p -> Aux.network_policy_decision_payload_is_ask_from_decider p
  | Error _ -> false

(* openai_models/guardian.rs GuardianScope::for_mcp_server =
   for_mcp_connector(server, None) *)
let for_mcp_server server =
  match
    Codex_openai_models.guardian_scope_for_mcp_connector ~server
      ~connector_id:None
  with
  | Codex_openai_models.Scope_computer_use -> "computer_use"
  | Codex_openai_models.Scope_shell -> "shell"
  | Codex_openai_models.Scope_file_changes -> "file_changes"
  | Codex_openai_models.Scope_mcp -> "mcp"
  | Codex_openai_models.Scope_network -> "network"
  | Codex_openai_models.Scope_permissions -> "permissions"
  | Codex_openai_models.Scope_native_tool -> "native_tool"

(* openai_models/reasoning_effort.rs ModelInfo::
   resolve_reasoning_effort.  Efforts are wire strings; a custom
   effort is carried verbatim (Persistent -> Custom("disabled")). *)
let resolve_reasoning_effort model effort =
  match effort with
  | "ultra" ->
      let levels =
        (* A wrong-typed or empty preset effort is not an
           advertised ReasoningEffort (non-empty upstream);
           it must never be chosen as the resolved effort. *)
        List.filter_map
          (fun preset ->
            match str_field preset "effort" with
            | Some effort when effort <> "" -> Some effort
            | _ -> None)
          (list_field model "supported_reasoning_levels")
      in
      let multi = str_field model "multi_agent_reasoning_effort" in
      let chosen =
        match multi with
        | Some e when e <> "ultra" && List.mem e levels -> Some e
        | _ -> (
            if List.mem "max" levels then Some "max"
            else
              List.find_opt (fun e -> e <> "ultra") (List.rev levels))
      in
      (match chosen with Some e -> e | None -> "medium")
  | "persistent" -> "disabled"
  | other -> other

(* permissions.rs FileSystemSandboxEntry::skip_missing_path *)
let skip_missing_path path access =
  vobj
    [ ("path", path);
      ("access", vs access);
      ("missing_path_behavior", vs "skip") ]

(* permissions/local_aliases.rs LocalPolicyContext::as_context *)
let as_context ctx =
  let cwd = str_field_or ctx "cwd" "" in
  vobj
    [ ("cwd", vs cwd);
      ("workspace_roots", vl [ vs cwd ]);
      ( "user_home_dir",
        match field ctx "user_home_dir" with
        | Some v -> v
        | None -> vnull );
      ("temporary_directories", vl (list_field ctx "temporary_directories"))
    ]

(* protocol.rs InterAgentCommunication::new_encrypted *)
let new_encrypted ~author ~recipient ~other_recipients
    ~encrypted_content ~trigger_turn =
  vobj
    [ ("id", vnull);
      ("author", vs author);
      ("recipient", vs recipient);
      ("other_recipients", vl (List.map vs other_recipients));
      ("content", vs "");
      ("encrypted_content", vs encrypted_content);
      ("internal_chat_message_metadata_passthrough", vnull);
      ("trigger_turn", vb trigger_turn) ]

(* protocol.rs to_response_input_item: clone with id/passthrough
   cleared, JSON-serialized into an assistant commentary
   OutputText message. *)
let to_response_input_item communication =
  let stripped =
    communication
    |> fun c -> set_field c "id" vnull
    |> fun c ->
    set_field c "internal_chat_message_metadata_passthrough" vnull
  in
  let text = try J.to_string stripped with _ -> "" in
  vobj
    [ ("type", vs "message");
      ("role", vs "assistant");
      ( "content",
        vl
          [ vobj
              [ ("type", vs "output_text");
                ("annotations", vnull);
                ("logprobs", vnull);
                ("text", vs text) ] ] );
      ("phase", vs "commentary") ]

(* protocol.rs to_model_input_item_as_message =
   render_model_input_item("MESSAGE"): a user message whose single
   InputText is the rendered communication. *)
let to_model_input_item_as_message communication =
  let rendered =
    vobj
      [ ("kind", vs "MESSAGE"); ("communication", communication) ]
  in
  vobj
    [ ("type", vs "message");
      ("role", vs "user");
      ( "content",
        vl
          [ vobj
              [ ("type", vs "input_text");
                ("text", vs (J.to_string rendered)) ] ] ) ]

(* protocol.rs from_message_content / is_message_content *)
let from_message_content content =
  match content with
  | [ item ]
    when List.mem (str_field_or item "type" "")
           [ "input_text"; "output_text" ] -> (
      match str_field item "text" with
      | Some text -> (
          try Some (J.of_string text) with _ -> None)
      | None -> None)
  | _ -> None

let is_message_content content = from_message_content content <> None

(* protocol.rs GranularApprovalConfig accessors *)
let allows_sandbox_approval config =
  bool_field_or config "sandbox_approval" false

let allows_rules_approval config = bool_field_or config "rules" false

let allows_skill_approval config =
  bool_field_or config "skill_approval" false

let allows_request_permissions config =
  bool_field_or config "request_permissions" false

let allows_mcp_elicitations config =
  bool_field_or config "mcp_elicitations" false

(* protocol.rs SandboxPolicy constructors *)
let new_read_only_policy () =
  vobj [ ("type", vs "read_only"); ("network_access", vb false) ]

let new_workspace_write_policy () =
  vobj
    [ ("type", vs "workspace_write");
      ("writable_roots", vl []);
      ("network_access", vb false);
      ("exclude_tmpdir_env_var", vb false);
      ("exclude_slash_tmp", vb false) ]

(* protocol.rs TokenUsageInfo::full_context_window: default usage
   filled to the context window (fill_to_context_window sets
   total/last total_tokens to the window). *)
let zero_token_usage =
  vobj
    [ ("input_tokens", vi 0);
      ("cached_input_tokens", vi 0);
      ("cache_write_input_tokens", vi 0);
      ("output_tokens", vi 0);
      ("reasoning_output_tokens", vi 0);
      ("total_tokens", vi 0) ]

let full_context_window context_window =
  let filled = set_field zero_token_usage "total_tokens" (vi context_window) in
  vobj
    [ ("total_token_usage", filled);
      ("last_usage_includes_reasoning", vnull);
      ("last_token_usage", filled);
      ("model_context_window", vi context_window) ]

(* protocol.rs TokenUsage::tokens_in_context_window / add_assign *)
let tokens_in_context_window usage = int_field_or usage "total_tokens" 0

let add_assign usage other =
  List.fold_left
    (fun acc key ->
      set_field acc key
        (vi (int_field_or acc key 0 + int_field_or other key 0)))
    usage
    [ "input_tokens";
      "cached_input_tokens";
      "cache_write_input_tokens";
      "output_tokens";
      "reasoning_output_tokens";
      "total_tokens" ]

(* protocol.rs SessionSource: source carried as
   {type, ...} object or bare string. *)
let session_source_type source =
  match source with
  | J.String s -> s
  | _ -> str_field_or source "type" ""

let is_internal source = session_source_type source = "internal"

let sub_agent_thread_spawn source =
  if session_source_type source = "sub_agent" then
    match opt_field source "sub_agent" with
    | Some sub when str_field_or sub "type" "" = "thread_spawn" ->
        Some sub
    | _ -> None
  else None

let get_nickname source =
  match sub_agent_thread_spawn source with
  | Some spawn -> str_field spawn "agent_nickname"
  | None -> None

let get_agent_role source =
  match sub_agent_thread_spawn source with
  | Some spawn -> str_field spawn "agent_role"
  | None -> None

(* protocol.rs Product::from_session_source_name / to_app_platform
   and SessionSource::restriction_product *)
let from_session_source_name value =
  match lower (trim value) with
  | "chatgpt" -> Some "chatgpt"
  | "codex" -> Some "codex"
  | "atlas" -> Some "atlas"
  | _ -> None

let to_app_platform = function
  | "chatgpt" -> "chat"
  | "codex" -> "codex"
  | "atlas" -> "atlas"
  | other -> other

let restriction_product source =
  match session_source_type source with
  | "custom" ->
      from_session_source_name (str_field_or source "source" "")
  | "cli" | "vscode" | "exec" | "mcp" | "unknown" -> Some "codex"
  | _ -> None

(* protocol.rs estimate_compaction_content_length:
   encoded_len.div_ceil(3) *)
let estimate_compaction_content_length encoded_len =
  (encoded_len + 2) / 3

(* response_item_id.rs ResponseItemId::from_server *)
let from_server value = vobj [ ("type", vs "text"); ("value", vs value) ]

(* sandbox.rs SandboxOverride::is_no_override *)
let is_no_override override_ = override_ = "no_override"

(* sandbox.rs SandboxType::as_metric_tag *)
let as_metric_tag = function
  | "none" -> "none"
  | "macos_seatbelt" -> "seatbelt"
  | "linux_seccomp" -> "seccomp"
  | "windows_restricted_token" -> "windows_sandbox"
  | "windows_mxc" -> "windows_mxc"
  | other -> other

(* sandbox.rs effective_windows_sandbox_type *)
let effective_windows_sandbox_type sandbox_type sandbox_level =
  match (sandbox_type, sandbox_level) with
  | "windows_mxc", _ -> "windows_mxc"
  | _, "disabled" -> "none"
  | _, ("restricted_token" | "elevated") -> "windows_restricted_token"
  | _ -> "none"

(* shell_environment.rs create_env / create_env_from_vars:
   populate_env (reused) plus the Windows PATHEXT workaround. *)
let create_env_from_vars ~is_windows vars policy thread_id =
  let env_map =
    Aux.populate_env_for_platform ~is_windows vars policy thread_id
  in
  if
    is_windows
    && not
         (List.exists
            (fun (k, _) -> lower k = "pathext")
            env_map)
  then env_map @ [ ("PATHEXT", ".COM;.EXE;.BAT;.CMD") ]
  else env_map

let create_env ~is_windows ~vars policy thread_id =
  create_env_from_vars ~is_windows vars policy thread_id

(* thread_id.rs ThreadId::from_u128: UUID text form of the u128
   (hi, lo) pair. *)
let from_u128 hi lo =
  Printf.sprintf "%08Lx-%04Lx-%04Lx-%04Lx-%012Lx"
    (Int64.shift_right_logical hi 32)
    (Int64.logand (Int64.shift_right_logical hi 16) 0xffffL)
    (Int64.logand hi 0xffffL)
    (Int64.shift_right_logical lo 48)
    (Int64.logand lo 0xffffffffffffL)

(* tool_name.rs ToolName::is_default_namespace
   (DEFAULT_FUNCTION_NAMESPACE = "functions") *)
let is_default_namespace tool =
  match str_field tool "namespace" with
  | None -> true
  | Some "" -> true
  | Some "functions" -> true
  | Some _ -> false

(* turn_input.rs TurnInputRequest::on_start *)
let on_start request start = set_field request "start" start

(* user_input.rs TextElement::map_range /
   _placeholder_for_conversion_only *)
let map_range element map =
  let byte_range =
    match opt_field element "byte_range" with
    | Some r -> r
    | None -> vobj [ ("start", vi 0); ("end", vi 0) ]
  in
  set_field element "byte_range" (map byte_range)

let _placeholder_for_conversion_only element =
  str_field element "placeholder"
