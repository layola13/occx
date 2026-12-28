(* Completeness deepening round 12 (2026-12-24, tools
   line): semantic 1:1 bodies for the private fn layer,
   core/tools/runtimes (12) + core/unified_exec (22) +
   tools crate (25) = 59 occurrences.  Host effects are
   callbacks; literals and decision order upstream-
   verbatim (codex 52baeae). *)
module Json = Codex_json
let bodied_occurrences = 59
let opt_map f = function None -> None | Some v -> Some (f v)

(* runtimes/apply_patch.rs *)
let file_system_sandbox_context_for_attempt ~sandbox_requested
    ~effective_permissions ~sandbox_override ~cwd ~workspace_roots
    ~user_home_dir ~windows_selection ~use_legacy_landlock =
  if not sandbox_requested then None
  else
    Some
      ( sandbox_override, effective_permissions, cwd, workspace_roots,
        user_home_dir, None, windows_selection, None, use_legacy_landlock )
module Apply_patch_runtime = struct
  let wants_no_sandbox_approval ~granular_allows = function
    | `Never -> false
    | `Granular -> granular_allows
    | `On_request | `Unless_trusted -> true
  let uses_executor_managed_process_sandbox ~is_remote = is_remote
end
(* runtimes/mod.rs *)
let prepend_path_entry env path_entry =
  if path_entry = "" then None
  else
    let updated =
      match List.assoc_opt "PATH" env with
      | Some path when path <> "" ->
          String.concat ":"
            (path_entry
             :: List.filter
                  (fun entry -> entry <> "" && entry <> path_entry)
                  (String.split_on_char ':' path))
      | _ -> path_entry
    in
    Some
      ( ("PATH", updated)
        :: List.filter (fun (name, _) -> name <> "PATH") env,
        updated )
(* PowerShell + sandbox + Elevated/Mxc only; local
   fallback replaces argv0; Elevated inserts -NoProfile
   at index 1 unless already present (case-insensitive). *)
let prepare_powershell_command_for_windows_sandbox_with_fallback
    ~is_powershell ~sandbox_requested ~windows_sandbox
    ~environment_is_remote ~find_fallback command =
  if
    (not is_powershell) || not sandbox_requested
    || not (windows_sandbox = `Elevated || windows_sandbox = `Mxc)
    || command = []
  then command
  else
    let command =
      match (environment_is_remote, command) with
      | false, argv0 :: rest -> (
          match find_fallback argv0 with
          | Some fallback -> fallback :: rest
          | None -> command)
      | _ -> command
    in
    if
      windows_sandbox <> `Elevated
      || List.exists
           (fun arg ->
             String.lowercase_ascii arg = "-noprofile")
           (match command with _ :: rest -> rest | [] -> [])
    then command
    else
      match command with
      | argv0 :: rest -> argv0 :: "-NoProfile" :: rest
      | [] -> command
module Proxy_git_ssh_unix = struct
  let build_codex_proxy_git_ssh_command_exports ~key ~marker =
    let marker_pattern = String.trim marker ^ "\\ *" in
    ( Printf.sprintf
        "__CODEX_SNAPSHOT_PROXY_GIT_SSH_COMMAND_SET=\"${%s+x}\"\n__CODEX_SNAPSHOT_PROXY_GIT_SSH_COMMAND=\"${%s-}\"\ncase \"$__CODEX_SNAPSHOT_PROXY_GIT_SSH_COMMAND\" in\n  %s) __CODEX_SNAPSHOT_PROXY_GIT_SSH_COMMAND_LIVE_MARKED=1 ;;\n  *) __CODEX_SNAPSHOT_PROXY_GIT_SSH_COMMAND_LIVE_MARKED= ;;\nesac"
        key key marker_pattern,
      Printf.sprintf
        "case \"${%s-}\" in\n  %s) __CODEX_SNAPSHOT_PROXY_GIT_SSH_COMMAND_AFTER_MARKED=1 ;;\n  *) __CODEX_SNAPSHOT_PROXY_GIT_SSH_COMMAND_AFTER_MARKED= ;;\nesac\nif [ -n \"$__CODEX_SNAPSHOT_PROXY_GIT_SSH_COMMAND_LIVE_MARKED\" ]; then\n  if [ -z \"${%s+x}\" ] || [ -n \"$__CODEX_SNAPSHOT_PROXY_GIT_SSH_COMMAND_AFTER_MARKED\" ]; then\n    export %s=\"$__CODEX_SNAPSHOT_PROXY_GIT_SSH_COMMAND\"\n  fi\nelif [ -n \"$__CODEX_SNAPSHOT_PROXY_GIT_SSH_COMMAND_AFTER_MARKED\" ]; then\n  if [ -n \"$__CODEX_SNAPSHOT_PROXY_GIT_SSH_COMMAND_SET\" ]; then\n    export %s=\"$__CODEX_SNAPSHOT_PROXY_GIT_SSH_COMMAND\"\n  else\n    unset %s\n  fi\nfi"
        key marker_pattern key key key key )
end
module Proxy_git_ssh_other = struct
  let build_codex_proxy_git_ssh_command_exports () = ("", "")
end
(* runtimes/unified_exec.rs *)
let unified_exec_options network_denial_cancellation =
  ( (match network_denial_cancellation with
     | Some cancellation -> `Default_timeout_with_cancellation cancellation
     | None -> `Default_timeout),
    `Shell_tool )
module Unified_exec_runtime = struct
  let command_approval approval = Some approval
  let uses_executor_managed_process_sandbox ~is_remote
      ~has_shell_snapshot =
    is_remote || has_shell_snapshot
  (* Escalated permissions bypass network approval; no
     network and no policy is the fast path. *)
  let network_approval_spec ~requires_escalated ~has_network
      ~has_network_policy ~build =
    if requires_escalated then None
    else if (not has_network) && not has_network_policy then None
    else Some (build ())
end
let warn_if_remote_credential_masking_unavailable ~feature_enabled
    ~masking_disabled ~proxy_masking_enabled ~shell_type ~shell_name
    ~use_login_shell ~has_snapshot ~environment_id ~send_warning =
  if not feature_enabled then ()
  else
    let message =
      if masking_disabled then
        Some
          (Printf.sprintf
             "Credential masking is unavailable on environment `%s` because its exec-server does not support it. This command will run with unmasked credentials."
             environment_id)
      else if not proxy_masking_enabled then
        Some
          (Printf.sprintf
             "Credential masking is unavailable for this network proxy configuration on environment `%s`. This command will run with unmasked credentials."
             environment_id)
      else if not (shell_type = `Bash || shell_type = `Zsh) then
        Some
          (Printf.sprintf
             "Credential masking is unavailable for shell `%s` on environment `%s`. This command will run with unmasked credentials."
             shell_name environment_id)
      else if
        match shell_type with
        | `Bash -> use_login_shell || has_snapshot
        | `Zsh -> (not use_login_shell) || not has_snapshot
        | `Sh | `Power_shell | `Cmd -> true
      then
        Some
          (Printf.sprintf
             "Credential masking is unavailable for this shell startup on environment `%s`. This command will run with unmasked credentials."
             environment_id)
      else None
    in
    match message with Some message -> send_warning message | None -> ()

(* core/unified_exec *)
module Write_stdin_interaction_event = struct
  let fmt () = "WriteStdinInteractionEvent"
end
let try_reserve ~processes ~launch_ids id =
  if List.mem id processes then None
  else if List.mem id !launch_ids then None
  else begin
    launch_ids := id :: !launch_ids;
    Some id
  end
module Unified_exec_process_debug = struct
  let fmt ~has_exited ~exit_code ~sandbox_type =
    Printf.sprintf
      "UnifiedExecProcess { has_exited: %b, exit_code: %s, sandbox_type: %s, .. }"
      has_exited
      (match exit_code with Some code -> string_of_int code | None -> "None")
      sandbox_type
end
let should_use_deterministic_process_ids ~cfg_test ~force_flag =
  cfg_test || force_flag
(* exec_server_env_for_request: snapshot without PATH in
   policy set removes PATH; managed network re-adds
   managed proxy vars; no config clones request env. *)
let exec_server_env_for_request ~config ~overlay ~has_snapshot
    ~policy_set_has_path ~has_managed_network ~request_env
    ~is_managed_proxy_env_var =
  match config with
  | None -> (None, request_env)
  | Some policy ->
      let env = overlay () in
      let env =
        if has_snapshot && not policy_set_has_path then
          List.filter (fun (name, _) -> name <> "PATH") env
        else env
      in
      let env =
        if has_managed_network then
          env
          @ List.filter
              (fun (key, value) -> is_managed_proxy_env_var key value)
              request_env
        else env
      in
      (Some policy, env)
(* Process id is "{id}-{uuid}"; pipe_stdin false;
   transparent_tcp &= sandboxed (and linux for local). *)
let exec_server_params_for_request ~process_id ~uuid ~sandboxed
    ~is_linux ~local_transparent_tcp ~remote_transparent_tcp ~build =
  let local = local_transparent_tcp && sandboxed && is_linux in
  let remote = remote_transparent_tcp && sandboxed in
  build
    (Printf.sprintf "%d-%s" process_id uuid)
    false local remote
let finish_plugin_metrics ~take_sidecar ~finish exit_code =
  finish (take_sidecar ()) exit_code
let unregister_network_approval_for_entry = function
  | Some finish -> ignore (finish ())
  | None -> ()
let network_approval_error_message = function
  | `Rejected message -> message
  | `Codex message -> message
let finish_network_approval ~finish_deferred deferred =
  match finish_deferred deferred with
  | Ok () -> Ok ()
  | Error err -> Error (network_approval_error_message err)
let network_denial_message ~finish_deferred ~denied_message deferred =
  match finish_deferred deferred with
  | Ok () -> denied_message
  | Error err -> network_approval_error_message err
let wait_for_late_network_denial ~timeout_cancelled = timeout_cancelled
let finish_deferred_network_approval_after_process_exit ~deferred
    ~wait_drained_or_denial ~finish_deferred =
  if deferred <> None then wait_drained_or_denial ();
  finish_network_approval ~finish_deferred deferred
let finish_network_approval_after_process_exit_for_entry ~deferred
    ~wait_drained_or_denial ~finish_deferred =
  finish_deferred_network_approval_after_process_exit ~deferred
    ~wait_drained_or_denial ~finish_deferred
let fail_process_with_message ~failure_message ~terminate
    ~fail_and_terminate message =
  match failure_message () with
  | Some existing -> terminate (); `Process_failed existing
  | None ->
      fail_and_terminate message;
      `Process_failed
        (match failure_message () with
         | Some message -> message
         | None -> message)
let emit_failed_initial_exec_end_if_unstored ~process_stored ~emit =
  if process_stored then () else emit ()
(* Weak process: denial wins, or exit then late-denial
   grace; upgrade failure returns silently. *)
let terminate_process_on_network_denial ~denied_first ~exited_first
    ~upgrade_alive ~wait_late ~denial_message ~fail_and_terminate =
  let denied =
    if denied_first then true
    else if exited_first then
      if not (upgrade_alive ()) then false else wait_late ()
    else false
  in
  if denied && upgrade_alive () then
    fail_and_terminate (denial_message ())
(* handoff: insert+mark managed under store lock (or
   stopped), watcher installed before pruned cleanup;
   stopped publishes via startup_publications after
   pending begin, else spawn watcher directly. *)
let handoff_to_exit_watcher ~store_present ~prune_and_insert
    ~pending_begin ~spawn_watcher ~spawn_publication
    ~cleanup_pruned =
  let pruned =
    if store_present then prune_and_insert () else None
  in
  if store_present then spawn_watcher ()
  else
    spawn_publication (fun () ->
        (match pending_begin with Some begin_ -> begin_ () | None -> ());
        spawn_watcher ());
  match pruned with Some entry -> cleanup_pruned entry | None -> ()
let wait_while_paused ~is_paused ~wait_until_unpaused ~elapsed =
  if not is_paused then 0
  else begin
    wait_until_unpaused ();
    elapsed ()
  end
let wait_for_pause_change ~has_receiver ~changed ~pending =
  if has_receiver then changed () else pending ()
let file_system_context ~is_managed permissions =
  if is_managed then `Managed_restricted_network permissions
  else permissions
let approval_error reason = `Stdin_approval_rejected reason

(* tools crate *)
let code_mode_tool_definition_for_spec ~definitions spec options =
  match definitions spec options with
  | first :: _ -> Some first
  | [] -> None
let augmented_description_for_spec ~definitions ~augment
    ~description_of spec options =
  opt_map
    (fun definition -> description_of (augment definition))
    (code_mode_tool_definition_for_spec ~definitions spec options)
let ensure_default_children_for_schema_types fields schema_types =
  let fields =
    if List.mem `Object schema_types && not (List.mem_assoc "properties" fields)
    then fields @ [ ("properties", Json.Object []) ]
    else fields
  in
  if List.mem `Array schema_types && not (List.mem_assoc "items" fields)
  then
    fields
    @ [ ("items",
         Json.Object [ ("type", Json.String "string") ]) ]
  else fields
let prune_schema_table fields table reachable =
  match List.assoc_opt table fields with
  | Some (Json.Object definitions) ->
      let kept =
        List.filter
          (fun (name, _) -> List.mem (table, name) reachable)
          definitions
      in
      if kept = [] then
        List.filter (fun (name, _) -> name <> table) fields
      else
        List.map
          (fun (name, value) ->
            if name = table then (name, Json.Object kept)
            else (name, value))
          fields
  | _ -> fields
let schema_type_from_str = function
  | "string" -> Some `String
  | "number" -> Some `Number
  | "boolean" -> Some `Boolean
  | "integer" -> Some `Integer
  | "object" -> Some `Object
  | "array" -> Some `Array
  | "null" -> Some `Null
  | _ -> None
let schema_type_name = function
  | `String -> "string"
  | `Number -> "number"
  | `Boolean -> "boolean"
  | `Integer -> "integer"
  | `Object -> "object"
  | `Array -> "array"
  | `Null -> "null"
(* Missing/null properties inserted empty; description
   byte-truncated at char boundary when limited, default
   empty; defer_loading false. *)
let parse_mcp_tool_with_description_limit ~name ~description
    ~description_limit ~take_bytes ~input_schema ~parse_schema
    ~output_schema =
  let input_schema =
    match input_schema with
    | Json.Object fields
      when (match List.assoc_opt "properties" fields with
            | None | Some Json.Null -> true
            | Some _ -> false) ->
        Json.Object (fields @ [ ("properties", Json.Object []) ])
    | other -> other
  in
  match parse_schema input_schema with
  | Error err -> Error err
  | Ok input_schema ->
      Ok
        ( name,
          (match description with
           | None -> ""
           | Some description -> (
               match description_limit with
               | Some limit -> take_bytes description limit
               | None -> description)),
          input_schema, Some output_schema, false )
module Conversation_history_debug = struct
  let fmt () = "ConversationHistory { .. }"
end
module Extension_tool_call_debug = struct
  let fmt ~turn_id ~call_id ~tool_name ~model ~has_metadata
      ~truncation_policy ~source ~ephemeral ~environment_count
      ~payload =
    Printf.sprintf
      "ToolCall { turn_id: %S, call_id: %S, tool_name: %S, model: %S, has_codex_turn_metadata: %b, truncation_policy: %s, source: %s, conversation_history: ConversationHistory { .. }, turn_item_emitter: \"<host turn item emitter>\", attachment_store: \"<host attachment store>\", ephemeral: %b, environment_count: %d, payload: %s }"
      turn_id call_id tool_name model has_metadata truncation_policy
      source ephemeral environment_count payload
end
let from_iter surfaces =
  List.fold_left ( lor ) 0 surfaces
module Tool_executor_defaults = struct
  let environment_arguments _payload = Ok []
end
module Tool_output_defaults = struct
  let set_handler_duration_ms _ms = ()
  let committed_tool_name () = None
  let post_tool_use_id call_id = call_id
  let post_tool_use_cwd () = None
  let post_tool_use_input _payload = None
  let into_code_mode_result ~code_mode_result payload =
    code_mode_result payload
end
module Boxed_tool_output = struct
  let set_handler_duration_ms ~inner ms = inner ms
  let post_tool_use_id ~inner call_id = inner call_id
  let committed_tool_name ~inner = inner ()
  let post_tool_use_cwd ~inner = inner ()
  let post_tool_use_input ~inner payload = inner payload
  let into_code_mode_result ~inner payload = inner payload
end
let response_input_to_code_mode_result ~content_items_result
    ~serialize_mcp = function
  | `Message content -> content_items_result content
  | `Function_output (`Text text) | `Custom_output (`Text text) ->
      Json.String text
  | `Function_output (`Content_items items)
  | `Custom_output (`Content_items items) ->
      content_items_result items
  | `Tool_search_output tools -> Json.Array tools
  | `Mcp_output output -> (
      match serialize_mcp output with
      | Ok value -> value
      | Error err ->
          Json.String ("failed to serialize mcp result: " ^ err))
let collapse_deep_schema_objects_from_root ~collapse value =
  collapse value 0
