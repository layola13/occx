(* Completeness deepening round 4 (2026-12-24, tools line):
   semantic 1:1 bodies for 24 registry-only core/tools
   occurrences: approvals into_guardian_request 1, code_mode
   session_provider / into_function_call_output_content_items
   / record_cell_timing 3, handlers apply_patch intercept /
   prepare_intercepted / prepare_patch_request 3, dynamic
   new_in_namespace 1, mcp new_agent_plugin / from_definition
   / hook_tool_name_for 3, handlers/mod permissions 4,
   tool_search get_or_build 1, lifecycle 4, spec_plan 3,
   registry_tests test_invocation 1 (upstream codex 52baeae).
   Root-owned session/host effects are parameters; decision
   sequence and error wording are upstream-verbatim. *)

(* ============ approvals.rs ============ *)

module Approvals = struct
  (* ApprovalAction variants with the fields the guardian
     request keeps; fields dropped upstream (..) are not
     carried. *)
  type approval_action =
    | Exec_command of {
        id : string;
        environment_id : string;
        command : string list;
        cwd : string;
        sandbox_permissions : string;
        additional_permissions : string option;
        justification : string option;
        tty : bool;
      }
    | Write_stdin of {
        id : string;
        approval_id : string option;
        environment_id : string;
        process_id : int;
        original_command : string list;
        input : string;
        cwd : string;
        tty : bool;
        sandbox_permissions : string;
        additional_permissions : string option;
      }
    | Apply_patch of {
        id : string;
        environment_id : string;
        cwd : string;
        files : string list;
        patch : string;
      }
    | Mcp_tool_call of {
        id : string;
        server : string;
        tool_name : string;
        arguments : string option;
        connector_id : string option;
        connector_name : string option;
        connector_description : string option;
        connected_account_email : string option;
        tool_title : string option;
        tool_description : string option;
        annotations : string option;
        prompt_permissions : string option;
      }
    | Network_access of {
        id : string;
        turn_id : string;
        environment_id : string;
        target : string;
        host : string;
        protocol : string;
        port : int;
        trigger : string option;
      }
    | Request_permissions of {
        id : string;
        environment_id : string;
        turn_id : string;
        reason : string option;
        permissions : string;
      }

  type guardian_request =
    | Guardian_exec_command of {
        id : string;
        environment_id : string;
        command : string list;
        guardian_cwd : string;
        cwd : string;
        sandbox_permissions : string;
        additional_permissions : string option;
        justification : string option;
        tty : bool;
      }
    | Guardian_write_stdin of {
        id : string;
        approval_id : string option;
        environment_id : string;
        process_id : int;
        original_command : string list;
        input : string;
        cwd : string;
        tty : bool;
        sandbox_permissions : string;
        additional_permissions : string option;
      }
    | Guardian_apply_patch of {
        id : string;
        environment_id : string;
        cwd : string;
        files : string list;
        patch : string;
      }
    | Guardian_mcp_tool_call of {
        id : string;
        server : string;
        tool_name : string;
        arguments : string option;
        connector_id : string option;
        connector_name : string option;
        connector_description : string option;
        connected_account_email : string option;
        tool_title : string option;
        tool_description : string option;
        annotations : string option;
        prompt_permissions : string option;
      }
    | Guardian_network_access of {
        id : string;
        turn_id : string;
        environment_id : string;
        target : string;
        host : string;
        protocol : string;
        port : int;
        trigger : string option;
      }
    | Guardian_request_permissions of {
        id : string;
        environment_id : string;
        turn_id : string;
        reason : string option;
        permissions : string;
      }

  (* LegacyAppPathString::from_path_uri is the host path
     conversion; its io error passes through verbatim. *)
  let into_guardian_request ~from_path_uri action
      exec_command_cwd_convention =
    match action with
    | Exec_command r -> (
        match exec_command_cwd_convention with
        | None -> Error "missing exec command cwd convention"
        | Some convention -> (
            match from_path_uri r.cwd convention with
            | Error message -> Error message
            | Ok guardian_cwd ->
                Ok
                  (Guardian_exec_command
                     {
                       id = r.id;
                       environment_id = r.environment_id;
                       command = r.command;
                       guardian_cwd;
                       cwd = r.cwd;
                       sandbox_permissions =
                         r.sandbox_permissions;
                       additional_permissions =
                         r.additional_permissions;
                       justification = r.justification;
                       tty = r.tty;
                     })))
    | Write_stdin r ->
        Ok
          (Guardian_write_stdin
             {
               id = r.id;
               approval_id = r.approval_id;
               environment_id = r.environment_id;
               process_id = r.process_id;
               original_command = r.original_command;
               input = r.input;
               cwd = r.cwd;
               tty = r.tty;
               sandbox_permissions = r.sandbox_permissions;
               additional_permissions = r.additional_permissions;
             })
    | Apply_patch r ->
        Ok
          (Guardian_apply_patch
             {
               id = r.id;
               environment_id = r.environment_id;
               cwd = r.cwd;
               files = r.files;
               patch = r.patch;
             })
    | Mcp_tool_call r ->
        Ok
          (Guardian_mcp_tool_call
             {
               id = r.id;
               server = r.server;
               tool_name = r.tool_name;
               arguments = r.arguments;
               connector_id = r.connector_id;
               connector_name = r.connector_name;
               connector_description = r.connector_description;
               connected_account_email =
                 r.connected_account_email;
               tool_title = r.tool_title;
               tool_description = r.tool_description;
               annotations = r.annotations;
               prompt_permissions = r.prompt_permissions;
             })
    | Network_access r ->
        Ok
          (Guardian_network_access
             {
               id = r.id;
               turn_id = r.turn_id;
               environment_id = r.environment_id;
               target = r.target;
               host = r.host;
               protocol = r.protocol;
               port = r.port;
               trigger = r.trigger;
             })
    | Request_permissions r ->
        Ok
          (Guardian_request_permissions
             {
               id = r.id;
               environment_id = r.environment_id;
               turn_id = r.turn_id;
               reason = r.reason;
               permissions = r.permissions;
             })
end

(* ============ code_mode/ ============ *)

module Code_mode = struct
  type 'provider service = { session_provider_field : 'provider }

  let session_provider service = service.session_provider_field

  let into_function_call_output_content_items ~into_protocol items =
    List.map into_protocol items

  (* Fan the cell timing out to every tool lifecycle
     contributor, in registration order. *)
  let record_cell_timing ~contributors ~thread_id ~call_id
      ~cell_id ~timing =
    List.iter
      (fun on_code_mode_cell_timing ->
        on_code_mode_cell_timing thread_id call_id cell_id timing)
      contributors
end

(* ============ handlers/apply_patch.rs ============ *)

module Apply_patch_handler = struct
  type function_call_error =
    | Respond_to_model of string
    | Failed_before_execution of string
    | Blocked of string
    | Other_error of string

  type patch_args = {
    args_patch : string;
    args_environment_id : string option;
  }

  type maybe_apply_patch =
    | Body of patch_args
    | Implicit_invocation
    | Patch_parse_error of string
    | Shell_parse_error of string
    | Not_apply_patch

  type pre_tool_use_result =
    | Hook_blocked of string
    | Hook_continue of string option

  (* prepare_intercepted_patch: parse, environment gate,
     checked cwd, pre-tool-use hook (publish policy is the
     caller's), hook rewrite re-parse + environment gate,
     parent check, prepare.  Host effects are parameters
     in upstream order. *)
  let prepare_intercepted_patch ~maybe_parse_apply_patch
      ~patch_verification_error ~turn_environment_id
      ~checked_patch_cwd ~new_hook_use_id ~run_pre_tool_use_hooks
      ~updated_hook_command ~parse_patch
      ~mark_hook_input_rewritten ~check_patch_parents
      ~prepare_parsed_patch =
    match maybe_parse_apply_patch () with
    | Implicit_invocation ->
        Error (patch_verification_error "ImplicitInvocation")
    | Patch_parse_error error ->
        Error (patch_verification_error error)
    | Shell_parse_error _error ->
        (* tracing::trace! only; not an apply_patch. *)
        Ok None
    | Not_apply_patch -> Ok None
    | Body args -> (
        if
          match args.args_environment_id with
          | Some environment_id ->
              environment_id <> turn_environment_id
          | None -> false
        then
          Error
            (Respond_to_model
               "apply_patch environment does not match the tool environment")
        else
          match checked_patch_cwd () with
          | Error error -> Error (patch_verification_error error)
          | Ok (patch_cwd, physical_cwd) -> (
              let hook_use_id = new_hook_use_id () in
              match
                run_pre_tool_use_hooks ~hook_use_id
                  ~tool_input_command:args.args_patch
                  ~tool_cwd:(Some patch_cwd)
                  ~target_environments:[ turn_environment_id ]
              with
              | Error () ->
                  Error (Blocked "tool call cancelled")
              | Ok (Hook_blocked reason) ->
                  Error (Blocked reason)
              | Ok (Hook_continue updated_input) -> (
                  let args_result =
                    match updated_input with
                    | None -> Ok args
                    | Some input -> (
                        match updated_hook_command input with
                        | Error error -> Error error
                        | Ok updated_patch -> (
                            match parse_patch updated_patch with
                            | Error error ->
                                Error
                                  (patch_verification_error
                                     error)
                            | Ok updated_args ->
                                if
                                  match
                                    updated_args
                                      .args_environment_id
                                  with
                                  | Some environment_id ->
                                      environment_id
                                      <> turn_environment_id
                                  | None -> false
                                then
                                  Error
                                    (Respond_to_model
                                       "PreToolUse hook cannot change the tool environment")
                                else begin
                                  if
                                    updated_patch
                                    <> args.args_patch
                                  then
                                    mark_hook_input_rewritten ();
                                  Ok updated_args
                                end))
                  in
                  match args_result with
                  | Error error -> Error error
                  | Ok args -> (
                      match
                        check_patch_parents args patch_cwd
                          physical_cwd
                      with
                      | Error error ->
                          Error (patch_verification_error error)
                      | Ok () -> (
                          match
                            prepare_parsed_patch args patch_cwd
                          with
                          | Error error -> Error error
                          | Ok request ->
                              Ok
                                (Some (request, hook_use_id)))))))

  (* intercept_apply_patch: prepare with Publish policy,
     RespondToModel downgraded to FailedBeforeExecution,
     cancellation gate, execute. *)
  let intercept_apply_patch ~prepare_intercepted_patch
      ~is_cancelled ~execute_prepared_patch =
    match prepare_intercepted_patch () with
    | Error (Respond_to_model message) ->
        Error (Failed_before_execution message)
    | Error error -> Error error
    | Ok None -> Ok None
    | Ok (Some prepared) ->
        if is_cancelled () then
          Error (Blocked "tool call cancelled")
        else
          match execute_prepared_patch prepared with
          | Error error -> Error error
          | Ok intercepted -> Ok (Some intercepted)

  let prepare_patch_request ~parse_patch ~patch_verification_error
      ~prepare_parsed_patch patch_input =
    match parse_patch patch_input with
    | Error error -> Error (patch_verification_error error)
    | Ok args -> prepare_parsed_patch args
end

(* ============ handlers/dynamic.rs + mcp.rs ============ *)

module Dynamic_handler = struct
  let new_in_namespace ~from_parts namespace tool =
    from_parts tool (Some namespace)
end

module Mcp_handler = struct
  type 'definition t = {
    definition : 'definition;
    code_mode_tool_definitions : string list option ref;
    signature_tool_definitions : string list option ref;
  }

  let new_agent_plugin ~with_agent_plugin tool_info =
    with_agent_plugin tool_info true None

  let from_definition definition =
    {
      definition;
      code_mode_tool_definitions = ref None;
      signature_tool_definitions = ref None;
    }

  let hook_tool_name_for ~canonical_tool_name ~ensure_mcp_prefix
      ~join_tool_name tool_info =
    let name = canonical_tool_name tool_info in
    ensure_mcp_prefix (join_tool_name name)
end

(* ============ handlers/mod.rs permissions ============ *)

module Handler_permissions = struct
  type sandbox_permissions =
    | Use_default
    | Require_escalated
    | With_additional_permissions

  let uses_additional_permissions = function
    | With_additional_permissions -> true
    | Use_default | Require_escalated -> false

  type approval_policy =
    | Unless_trusted
    | On_failure
    | On_request
    | Granular
    | Never

  let approval_policy_debug = function
    | Unless_trusted -> "UnlessTrusted"
    | On_failure -> "OnFailure"
    | On_request -> "OnRequest"
    | Granular -> "Granular"
    | Never -> "Never"

  (* AdditionalPermissionProfile as its emptiness plus the
     normalized value the host normalizer returns. *)
  let normalize_and_validate_additional_permissions
      ~additional_permissions_allowed ~approval_policy
      ~sandbox_permissions ~additional_permissions
      ~permissions_preapproved ~normalize_with_context
      ~is_empty =
    let uses = uses_additional_permissions sandbox_permissions in
    if
      (not permissions_preapproved)
      && (not additional_permissions_allowed)
      && (uses || additional_permissions <> None)
    then
      Error
        "additional permissions are disabled; enable `features.exec_permission_approvals` before using `with_additional_permissions`"
    else if uses then
      if
        (not permissions_preapproved)
        && approval_policy <> On_request
      then
        Error
          (Printf.sprintf
             "approval policy is %s; reject command — you cannot request additional permissions unless the approval policy is OnRequest"
             (approval_policy_debug approval_policy))
      else
        match additional_permissions with
        | None ->
            Error
              "missing `additional_permissions`; provide at least one of `network` or `file_system` when using `with_additional_permissions`"
        | Some profile -> (
            match normalize_with_context profile with
            | Error error -> Error error
            | Ok normalized ->
                if is_empty normalized then
                  Error
                    "`additional_permissions` must include at least one requested permission in `network` or `file_system`"
                else Ok (Some normalized))
    else if additional_permissions <> None then
      Error
        "`additional_permissions` requires `sandbox_permissions` set to `with_additional_permissions`"
    else Ok None

  type policy_context = { cwd : string; policy : string }

  let file_system_sandbox_policy_context_for_cwd ~policy_context
      cwd =
    { (policy_context ()) with cwd }

  let implicit_granted_permissions ~sandbox_permissions
      ~additional_permissions ~effective_additional_permissions =
    if
      (not (uses_additional_permissions sandbox_permissions))
      && sandbox_permissions <> Require_escalated
      && additional_permissions = None
    then effective_additional_permissions
    else None

  type effective = {
    sandbox_permissions : sandbox_permissions;
    additional_permissions : string option;
    permissions_preapproved : bool;
  }

  (* Granted turn permissions: RequireEscalated passes
     through untouched; otherwise merge, then a preapproved
     command executes with the stored authority, never an
     unchecked merge that could reopen a denied path. *)
  let apply_granted_turn_permissions ~sandbox_permissions
      ~additional_permissions ~granted_permissions
      ~merge_permission_profiles ~preapproved_permission_profile =
    if sandbox_permissions = Require_escalated then
      {
        sandbox_permissions;
        additional_permissions;
        permissions_preapproved = false;
      }
    else
      let effective_permissions =
        merge_permission_profiles additional_permissions
          granted_permissions
      in
      let preapproved_permissions =
        match granted_permissions with
        | None -> None
        | Some granted ->
            if additional_permissions = None then Some granted
            else
              match effective_permissions with
              | None -> None
              | Some effective ->
                  preapproved_permission_profile effective granted
      in
      let permissions_preapproved =
        preapproved_permissions <> None
      in
      let effective_permissions =
        match preapproved_permissions with
        | Some _ as preapproved -> preapproved
        | None -> effective_permissions
      in
      let sandbox_permissions =
        if
          effective_permissions <> None
          && not (uses_additional_permissions sandbox_permissions)
        then With_additional_permissions
        else sandbox_permissions
      in
      {
        sandbox_permissions;
        additional_permissions = effective_permissions;
        permissions_preapproved;
      }
end

(* ============ handlers/tool_search.rs ============ *)

module Tool_search_handler_cache = struct
  type source =
    | Immutable of string option
      (* Weak runtime upgrade result: search info if live. *)
    | Dynamic of string

  type 'handler cached = {
    handler : 'handler;
    source_listing : string;
    sources : source list;
  }

  (* Double-checked cache: sources are rebuilt from the
     registry first; a hit needs the same listing and
     matching sources, checked again under the write lock
     before installing the new handler. *)
  let get_or_build cache ~build_sources ~source_listing
      ~sources_match ~build_handler =
    let sources = build_sources () in
    let hit () =
      match !cache with
      | Some cached
        when cached.source_listing = source_listing
             && sources_match cached.sources sources ->
          Some cached.handler
      | _ -> None
    in
    match hit () with
    | Some handler -> handler
    | None ->
        let search_infos =
          List.filter_map
            (function
              | Immutable search_info -> search_info
              | Dynamic search_info -> Some search_info)
            sources
        in
        let handler = build_handler search_infos source_listing in
        (match hit () with
        | Some handler -> handler
        | None ->
            cache :=
              Some { handler; source_listing; sources };
            handler)
end

(* ============ lifecycle.rs ============ *)

module Lifecycle = struct
  (* No contributors: no config insert, no history
     snapshot, None.  Otherwise insert the turn config,
     snapshot history, resolve root turn + originating
     item, fan out in order, return the snapshot. *)
  let notify_tool_start ~contributors ~insert_turn_config
      ~conversation_history_snapshot ~root_turn_id
      ~originating_item_id ~on_tool_start =
    if contributors = [] then None
    else begin
      insert_turn_config ();
      let conversation_history = conversation_history_snapshot () in
      let root_turn_id = root_turn_id () in
      let originating_item_id = originating_item_id () in
      List.iter
        (fun contributor ->
          on_tool_start contributor ~conversation_history
            ~root_turn_id ~originating_item_id)
        contributors;
      Some conversation_history
    end

  let notify_command_start ~contributors ~on_command_start =
    List.iter on_command_start contributors

  let process_mcp_tool_result ~contributors ~on_mcp_tool_result =
    List.iter on_mcp_tool_result contributors

  let notify_tool_finish ~notify_tool_finish_parts =
    notify_tool_finish_parts ()
end

(* ============ spec_plan.rs ============ *)

module Spec_plan = struct
  (* Default agent type description from an empty role
     map, empty registry, tool-search enablement probed
     against that registry, then core sources added. *)
  let build_core_tool_registry ~build_default_agent_type_description
      ~tool_search_enabled ~wait_agent_timeout_options
      ~add_core_tool_sources =
    let default_agent_type_description =
      build_default_agent_type_description []
    in
    let registry = ref [] in
    let can_defer_tools = tool_search_enabled !registry in
    let wait_agent_timeouts = wait_agent_timeout_options () in
    add_core_tool_sources registry ~can_defer_tools
      ~default_agent_type_description ~wait_agent_timeouts;
    !registry

  (* MCP tools first (external, with exposure), then
     extension executors under native-search suppression,
     then dynamic runtimes; hosted specs last. *)
  let append_source_tools ~register_external_with_exposure
      ~suppress_native_search ~append_extension_tool_executors
      ~append_dynamic_tool_runtimes ~hosted_model_tool_specs
      ~mcp_tools ~extension_tool_executors ~dynamic_tools =
    List.iter register_external_with_exposure mcp_tools;
    let suppress_native = suppress_native_search () in
    let standalone_web_search_tool =
      append_extension_tool_executors ~suppress_native
        extension_tool_executors
    in
    append_dynamic_tool_runtimes dynamic_tools;
    hosted_model_tool_specs ~suppress_native
      ~standalone_web_search_tool

  let extension_tool_executors ~tool_contributors
      ~tools_for_step =
    List.concat_map tools_for_step tool_contributors
end

(* registry_tests.rs test_invocation fixture: Direct
   source, empty function payload, fresh diff tracker. *)
let test_invocation ~session ~turn ~call_id ~tool_name =
  ( session,
    turn,
    call_id,
    tool_name,
    "Direct",
    None,
    "{}" )
