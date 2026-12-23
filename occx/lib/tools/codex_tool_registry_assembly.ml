(* Default tool registry assembly: the binary-facing entry
   point that turns the transcribed handlers into one wired
   registry the root runtime can dispatch against directly.

   Upstream: codex-rs/core/src/tools/spec_plan.rs
   (build_tool_registry / add_shell_tools /
   add_mcp_resource_tools / add_core_utility_tools ordering and
   exposure decisions), core/src/tools/router.rs (model-visible
   specs, flat/legacy name resolution at dispatch),
   core/src/mcp_tool_call.rs (requires_mcp_tool_approval /
   requires_mcp_tool_approval_for_mode), config/src/mcp_types.rs
   (AppToolApproval, default Auto), codex-mcp/src/server.rs
   (tool_approval_mode: per-tool > server default > Auto),
   codex-mcp/src/tools.rs (normalize_tools_for_model prefixing,
   ToolFilter enabled/disabled).

   Session-owned effects (approval prompt, plan/user-input/
   permissions round trips, command observation) enter through
   the [host] record; everything else -- handler construction,
   MCP stdio connect + tools/list cataloguing, approval-mode
   gating, resource tools, tool_search registration, model
   name resolution, payload-kind selection -- is done here so
   the root wiring is: build once per turn/session, hand
   [tools_json_text] to the provider, route each model tool
   call through [dispatch_model_call], [close] at the end.

   ococ reuse: copy-style only (no ocaml_opencode_lib link);
   handlers are the transcribed Codex_exec / Codex_apply_patch /
   Codex_plan_view_image_context_tools / Codex_mcp_dispatch /
   Codex_mcp_stdio_client bodies reused unchanged. *)

module Json = Codex_json
module Spec = Codex_tool_spec
module Registry = Codex_registry
module Exec = Codex_exec
module Patch = Codex_apply_patch
module Extra = Codex_plan_view_image_context_tools
module Mcp = Codex_mcp_tools
module Dispatch = Codex_mcp_dispatch
module Stdio = Codex_mcp_stdio_client

(* ---- MCP approval mode (config AppToolApproval) ---- *)

type mcp_approval_mode = Auto | Prompt | Writes | Approve

let mcp_approval_mode_of_string = function
  | "auto" -> Some Auto
  | "prompt" -> Some Prompt
  | "writes" -> Some Writes
  | "approve" -> Some Approve
  | _ -> None

let mcp_approval_mode_to_string = function
  | Auto -> "auto"
  | Prompt -> "prompt"
  | Writes -> "writes"
  | Approve -> "approve"

(* ToolAnnotations subset the approval decision reads. *)
type tool_annotations = {
  read_only_hint : bool option;
  destructive_hint : bool option;
  open_world_hint : bool option;
}

let no_annotations =
  { read_only_hint = None; destructive_hint = None; open_world_hint = None }

let annotations_of_json json =
  let flag name =
    match Json.member name json with
    | Some (Json.Bool value) -> Some value
    | _ -> None
  in
  {
    read_only_hint = flag "readOnlyHint";
    destructive_hint = flag "destructiveHint";
    open_world_hint = flag "openWorldHint";
  }

(* requires_mcp_tool_approval: read-only never prompts;
   otherwise destructive (default true) or open-world
   (default true) prompts. *)
let requires_mcp_tool_approval annotations =
  if annotations.read_only_hint = Some true then false
  else
    Option.value annotations.destructive_hint ~default:true
    || Option.value annotations.open_world_hint ~default:true

(* requires_mcp_tool_approval_for_mode *)
let requires_mcp_tool_approval_for_mode annotations = function
  | Auto -> requires_mcp_tool_approval annotations
  | Prompt -> true
  | Writes -> annotations.read_only_hint <> Some true
  | Approve -> false

(* ---- MCP server input (plain shape of config McpServerConfig
   stdio transport; HTTP transport is reported as a startup
   error until the rmcp HTTP effect lands in this partition) ---- *)

type mcp_server_input = {
  name : string;
  program : string option;
  args : string list;
  env : (string * string) list option;
  env_var_names : string list;
  cwd : string option;
  url : string option;
  enabled : bool;
  required : bool;
  startup_timeout_secs : int option;
  tool_timeout_secs : int option;
  enabled_tools : string list option;
  disabled_tools : string list;
  default_tools_approval_mode : mcp_approval_mode option;
  tool_approval_modes : (string * mcp_approval_mode) list;
  supports_parallel_tool_calls : bool;
}

let mcp_server_input ~name () =
  {
    name;
    program = None;
    args = [];
    env = None;
    env_var_names = [];
    cwd = None;
    url = None;
    enabled = true;
    required = false;
    startup_timeout_secs = None;
    tool_timeout_secs = None;
    enabled_tools = None;
    disabled_tools = [];
    default_tools_approval_mode = None;
    tool_approval_modes = [];
    supports_parallel_tool_calls = false;
  }

(* tool_approval_mode: per-tool > server default > Auto *)
let server_tool_approval_mode server tool_name =
  match List.assoc_opt tool_name server.tool_approval_modes with
  | Some mode -> mode
  | None -> Option.value server.default_tools_approval_mode ~default:Auto

(* ---- host injection ---- *)

type host = {
  cwd : string;
  client_version : string;
  (* exec approval gate (hybrid popup at the root); [prefix]
     is the approval prefix rule candidate *)
  approve_exec :
    cmd:string -> escalated:bool -> prefix:string list -> (unit, string) result;
  approve_patch : patch:string -> (unit, string) result;
  (* MCP approval prompt; called only when the approval mode
     requires it.  None = no interactive prompt available:
     the call is denied with the upstream exec-mode wording. *)
  approve_mcp :
    (server:string ->
    tool:string ->
    arguments:Json.t option ->
    Dispatch.approval_decision)
    option;
  on_command : string -> string -> int option -> unit;
  on_plan : Extra.update_plan_args -> unit;
  on_mcp_started : Dispatch.invocation_record -> unit;
  on_mcp_completed :
    Dispatch.invocation_record -> (Dispatch.call_tool_result, string) result -> unit;
  request_user_input :
    (Extra.request_user_input_args -> (string, string) result) option;
  request_permissions :
    (Exec.request_permissions_args -> (string, string) result) option;
  (* feature/config gates, spec_plan.rs *)
  shell_enabled : bool;
  unified_exec : bool;
  one_shot_exec : bool;
  update_plan_enabled : bool;
  apply_patch_enabled : bool;
  view_image_enabled : bool;
  request_user_input_enabled : bool;
  request_permissions_enabled : bool;
  in_plan_mode : bool;
  exec_options : Exec.exec_command_handler_options;
  (* MCP tools deferred behind tool_search when true
     (can_defer_tools); direct otherwise *)
  defer_mcp_tools : bool;
  prefix_mcp_tool_names : bool;
  mcp_servers : mcp_server_input list;
  on_mcp_notification : string -> string -> Json.t -> unit;
  on_mcp_server_request :
    string -> string -> Json.t -> Stdio.server_request_outcome;
  on_mcp_stderr_line : string -> string -> unit;
}

let default_host ~cwd =
  {
    cwd;
    client_version = "0.164.0-alpha.9";
    approve_exec = (fun ~cmd:_ ~escalated:_ ~prefix:_ -> Ok ());
    approve_patch = (fun ~patch:_ -> Ok ());
    approve_mcp = None;
    on_command = (fun _ _ _ -> ());
    on_plan = (fun _ -> ());
    on_mcp_started = (fun _ -> ());
    on_mcp_completed = (fun _ _ -> ());
    request_user_input = None;
    request_permissions = None;
    shell_enabled = true;
    unified_exec = true;
    one_shot_exec = false;
    update_plan_enabled = true;
    apply_patch_enabled = true;
    view_image_enabled = true;
    request_user_input_enabled = false;
    request_permissions_enabled = false;
    in_plan_mode = false;
    exec_options =
      { Exec.default_exec_command_options with allow_tty = true };
    defer_mcp_tools = false;
    prefix_mcp_tool_names = true;
    mcp_servers = [];
    on_mcp_notification = (fun _ _ _ -> ());
    on_mcp_server_request =
      (fun _ _ _ ->
        Stdio.Server_request_error { code = -32601; message = "Method not found" });
    on_mcp_stderr_line = (fun _ _ -> ());
  }

(* ---- built-in handlers ---- *)

let split_words command =
  String.split_on_char ' ' command
  |> List.map String.trim
  |> List.filter (fun word -> word <> "")

let exec_command_handler host manager : Registry.handler =
  {
    Registry.tool_name = Exec.exec_command_tool_name;
    spec =
      Exec.exec_command_handler_spec ~options:host.exec_options
        ~lifetime:(if host.one_shot_exec then Exec.One_shot else Exec.Interactive);
    supports_parallel_tool_calls = Exec.exec_supports_parallel_tool_calls;
    handle =
      (fun payload ->
        match payload with
        | Registry.Function_payload { arguments } -> (
            match Exec.parse_exec_command_args arguments with
            | Error e -> Error e
            | Ok args -> (
                let escalated =
                  match args.Exec.sandbox_permissions with
                  | Some
                      (Exec.Require_escalated
                      | Exec.With_additional_permissions) ->
                      true
                  | _ -> false
                in
                let prefix =
                  match args.Exec.prefix_rule with
                  | Some rule when rule <> [] -> rule
                  | _ -> (
                      match split_words args.Exec.cmd with
                      | word :: _ -> [ word ]
                      | [] -> [ args.Exec.cmd ])
                in
                match
                  host.approve_exec ~cmd:args.Exec.cmd ~escalated ~prefix
                with
                | Error e -> Error e
                | Ok () -> (
                    match
                      Exec.run_exec_command manager ~cwd:host.cwd
                        ~allow_login_shell:true args
                    with
                    | Error e -> Error (Exec.exec_command_failed_message e)
                    | Ok output ->
                        host.on_command args.Exec.cmd output.Exec.raw_output
                          output.Exec.exit_code;
                        Ok
                          {
                            Registry.text = Exec.response_text output;
                            success = Some (output.Exec.exit_code = Some 0);
                          })))
        | _ -> Error Exec.exec_command_unsupported_payload_message);
  }

let write_stdin_handler manager : Registry.handler =
  {
    Registry.tool_name = Exec.write_stdin_tool_name;
    spec = Exec.write_stdin_handler_spec;
    supports_parallel_tool_calls = Exec.write_stdin_supports_parallel_tool_calls;
    handle =
      (fun payload ->
        match payload with
        | Registry.Function_payload { arguments } -> (
            match Exec.parse_write_stdin_args arguments with
            | Error e -> Error e
            | Ok args -> (
                match Exec.run_write_stdin manager args with
                | Error e -> Error (Exec.write_stdin_failed_message e)
                | Ok output ->
                    Ok
                      {
                        Registry.text = Exec.response_text output;
                        success = Some (output.Exec.exit_code = Some 0);
                      }))
        | _ -> Error Exec.write_stdin_unsupported_payload_message);
  }

(* apply_patch is a freeform (custom payload) tool; the runtime
   matches_kind gate must accept Custom and reject Function. *)
let apply_patch_handler host : Registry.handler =
  {
    Registry.tool_name = Spec.plain Patch.apply_patch_tool_name;
    spec = Patch.create_apply_patch_freeform_tool false;
    supports_parallel_tool_calls = false;
    handle =
      (fun payload ->
        match payload with
        | Registry.Custom_payload { input } -> (
            match host.approve_patch ~patch:input with
            | Error e -> Error e
            | Ok () -> (
                let stdout, stderr, result =
                  Patch.apply_patch_text input host.cwd
                in
                match result with
                | Ok _ ->
                    Ok { Registry.text = stdout; success = Some true }
                | Error error ->
                    let text =
                      if stderr <> "" then stderr
                      else Patch.apply_error_to_string error ^ "\n"
                    in
                    Ok { Registry.text; success = Some false }))
        | _ -> Error Patch.apply_patch_unsupported_payload_message);
  }

let apply_patch_runtime host =
  Registry.make_runtime
    ~matches_kind:(function
      | Registry.Custom_payload _ -> true
      | Registry.Function_payload _ | Registry.Tool_search_payload _ -> false)
    (apply_patch_handler host)

let update_plan_handler host : Registry.handler =
  {
    Registry.tool_name = Spec.plain "update_plan";
    spec = Extra.create_update_plan_tool ();
    supports_parallel_tool_calls = false;
    handle =
      (fun payload ->
        match payload with
        | Registry.Function_payload { arguments } -> (
            match Extra.parse_update_plan_args arguments with
            | Error e -> Error e
            | Ok args -> (
                match Extra.run_update_plan ~in_plan_mode:host.in_plan_mode args with
                | Error e -> Error e
                | Ok (args, message) ->
                    host.on_plan args;
                    Ok { Registry.text = message; success = Some true }))
        | _ -> Error "update_plan handler received unsupported payload");
  }

let view_image_handler host : Registry.handler =
  {
    Registry.tool_name = Spec.plain Extra.view_image_tool_name;
    spec =
      Extra.create_view_image_tool
        {
          Extra.can_request_original_image_detail = true;
          unified_image_budget = false;
          environment_id_description = None;
        };
    supports_parallel_tool_calls = true;
    handle =
      (fun payload ->
        match payload with
        | Registry.Function_payload { arguments } -> (
            match Json.of_string arguments with
            | Error err ->
                Error (Printf.sprintf "failed to parse function arguments: %s" err)
            | Ok json -> (
                match Json.member "path" json with
                | Some (Json.String path) -> (
                    let args =
                      {
                        Extra.path;
                        detail =
                          (match Json.member "detail" json with
                           | Some (Json.String detail) -> Some detail
                           | _ -> None);
                        environment_id =
                          (match Json.member "environment_id" json with
                           | Some (Json.String id) -> Some id
                           | _ -> None);
                      }
                    in
                    match Extra.run_view_image ~cwd:host.cwd args with
                    | Error e -> Error e
                    | Ok output ->
                        Ok
                          {
                            Registry.text =
                              Json.to_string
                                (Json.Object
                                   [
                                     ("image_url", Json.String output.Extra.image_url);
                                     ("detail", Json.String output.Extra.detail);
                                   ]);
                            success = Some true;
                          })
                | _ ->
                    Error
                      "failed to parse function arguments: missing field `path`"))
        | _ -> Error Extra.view_image_unsupported_payload_message);
  }

let request_user_input_handler _host ask : Registry.handler =
  {
    Registry.tool_name = Spec.plain Extra.request_user_input_tool_name;
    spec =
      Extra.create_request_user_input_tool
        (Extra.request_user_input_tool_description
           [ Extra.Plan_mode; Extra.Default_mode ]);
    supports_parallel_tool_calls = false;
    handle =
      (fun payload ->
        match payload with
        | Registry.Function_payload { arguments } -> (
            match Codex_request_user_input.parse_tool_args arguments with
            | Error e -> Error e
            | Ok args -> (
                match Extra.normalize_request_user_input_args args with
                | Error e -> Error e
                | Ok args -> (
                    match ask args with
                    | Error e -> Error e
                    | Ok answers ->
                        Ok { Registry.text = answers; success = Some true })))
        | _ -> Error "request_user_input handler received unsupported payload");
  }

let request_permissions_handler _host ask : Registry.handler =
  {
    Registry.tool_name = Spec.plain "request_permissions";
    spec = Exec.create_request_permissions_tool false;
    supports_parallel_tool_calls = false;
    handle =
      (fun payload ->
        match payload with
        | Registry.Function_payload { arguments } -> (
            match Exec.parse_request_permissions_args arguments with
            | Error e -> Error e
            | Ok args -> (
                match ask args with
                | Error e -> Error e
                | Ok granted ->
                    Ok { Registry.text = granted; success = Some true }))
        | _ -> Error Exec.request_permissions_unsupported_payload_message);
  }

(* ---- MCP catalogue + dispatch wiring ---- *)

type connected_server = {
  input : mcp_server_input;
  client : Stdio.client;
  tool_timeout_secs : int;
}

type assembly = {
  registry : Registry.registry;
  manager : Exec.manager;
  servers : connected_server list;
  startup_errors : (string * string) list;
  close : unit -> unit;
}

let tool_info_of_list_entry server entry =
  match Json.member "name" entry with
  | Some (Json.String raw_tool_name) ->
      let annotations =
        match Json.member "annotations" entry with
        | Some json -> annotations_of_json json
        | None -> no_annotations
      in
      let title =
        match Json.member "title" entry with
        | Some (Json.String title) -> Some title
        | _ -> (
            match Json.member "annotations" entry with
            | Some json -> (
                match Json.member "title" json with
                | Some (Json.String title) -> Some title
                | _ -> None)
            | None -> None)
      in
      Some
        ( {
            Mcp.server_name = server.name;
            raw_tool_name;
            callable_namespace = server.name;
            callable_name = raw_tool_name;
            namespace_description = None;
            description =
              (match Json.member "description" entry with
               | Some (Json.String description) -> Some description
               | _ -> None);
            input_schema =
              (match Json.member "inputSchema" entry with
               | Some schema -> schema
               | None -> Json.Object [ ("type", Json.String "object") ]);
            output_schema = Json.member "outputSchema" entry;
            supports_parallel_tool_calls = server.supports_parallel_tool_calls;
            connector_id = None;
            environment_id = None;
          },
          annotations,
          title )
  | _ -> None

let mcp_dispatch_host host connected annotations approval_mode : Dispatch.host =
  {
    Dispatch.prepare = (fun _ -> Ok ());
    approval_policy_error = (fun () -> None);
    request_approval =
      (fun invocation ->
        if
          not
            (requires_mcp_tool_approval_for_mode annotations approval_mode)
        then None
        else
          Some
            (match host.approve_mcp with
             | Some approve ->
                 approve ~server:invocation.Dispatch.server
                   ~tool:invocation.Dispatch.tool
                   ~arguments:invocation.Dispatch.arguments
             | None -> Dispatch.Abort Dispatch.Non_interactive));
    timeout_instructions =
      "MCP tool call approval timed out; the tool was not executed.";
    tool_start_denial = (fun () -> None);
    call =
      (fun invocation ~tool_input ->
        let arguments =
          match invocation.Dispatch.arguments with
          | Some value -> value
          | None -> tool_input
        in
        match
          Stdio.call_tool connected.client ~name:invocation.Dispatch.tool
            ~arguments ~timeout_secs:connected.tool_timeout_secs ()
        with
        | Ok result -> Ok result
        | Error error ->
            let code =
              match error with
              | Stdio.Protocol_error { code; _ } -> Some code
              | _ -> None
            in
            Error (`Transport (Stdio.error_to_string error, code)));
    notify_started = host.on_mcp_started;
    notify_completed = host.on_mcp_completed;
    notify_skip =
      (fun invocation ~already_started message ->
        if not already_started then host.on_mcp_started invocation;
        let result = Dispatch.result_from_error_text message in
        host.on_mcp_completed invocation (Error message);
        result);
    observe_server_result = (fun _ -> ());
    output_mode = Dispatch.Prefer_structured;
    original_image_detail_supported = false;
    now_seconds = Unix.gettimeofday;
  }

(* Resource tools over the connected stdio clients
   (handlers/mcp_resource.rs via Codex_mcp_dispatch). *)
let resource_host connected_servers : Dispatch.resource_host =
  let client_for registration =
    List.find_opt
      (fun connected -> connected.input.name = registration.Dispatch.server_name)
      connected_servers
  in
  let request connected ~method_ ~params =
    match
      Stdio.request connected.client ~method_ ~params
        ~timeout_secs:connected.tool_timeout_secs
    with
    | Ok result -> Ok result
    | Error error -> Error (Stdio.error_to_string error)
  in
  let cursor_params cursor =
    match cursor with
    | None -> Json.Object []
    | Some cursor -> Json.Object [ ("cursor", Json.String cursor) ]
  in
  let list_all ~method_ ~field ~cursor =
    let rec collect connected cursor acc =
      match request connected ~method_ ~params:(cursor_params cursor) with
      | Error _ -> List.rev acc
      | Ok result ->
          let items =
            match Json.member field result with
            | Some (Json.Array items) -> items
            | _ -> []
          in
          let registration =
            {
              Dispatch.server_name = connected.input.name;
              environment_id = None;
            }
          in
          let acc =
            List.fold_left
              (fun acc item ->
                Dispatch.resource_with_server_json ~exposure:Dispatch.Unscoped
                  registration item
                :: acc)
              acc items
          in
          (match Json.member "nextCursor" result with
           | Some (Json.String next) when next <> "" ->
               collect connected (Some next) acc
           | _ -> List.rev acc)
    in
    let items =
      List.concat_map
        (fun connected -> collect connected cursor [])
        connected_servers
    in
    Ok (Json.Object [ (field, Json.Array items) ])
  in
  let list_one ~method_ ~field registration ~cursor =
    match client_for registration with
    | None ->
        Error
          (Printf.sprintf "unknown MCP server '%s'"
             registration.Dispatch.server_name)
    | Some connected -> (
        match request connected ~method_ ~params:(cursor_params cursor) with
        | Error _ as e -> e
        | Ok result ->
            let items =
              match Json.member field result with
              | Some (Json.Array items) -> items
              | _ -> []
            in
            let items =
              List.map
                (Dispatch.resource_with_server_json ~exposure:Dispatch.Unscoped
                   registration)
                items
            in
            let next_cursor =
              match Json.member "nextCursor" result with
              | Some (Json.String next) -> Some next
              | _ -> None
            in
            Ok
              (Dispatch.list_resources_payload_json ~exposure:Dispatch.Unscoped
                 ~server:(Some registration) ~resources:items ~next_cursor
                 ~deferred_servers:[]))
  in
  {
    Dispatch.list_resources =
      (fun registration ~cursor ->
        match registration with
        | None ->
            list_all ~method_:"resources/list" ~field:"resources" ~cursor
        | Some registration ->
            list_one ~method_:"resources/list" ~field:"resources" registration
              ~cursor);
    list_resource_templates =
      (fun registration ~cursor ->
        match registration with
        | None ->
            list_all ~method_:"resources/templates/list"
              ~field:"resourceTemplates" ~cursor
        | Some registration ->
            list_one ~method_:"resources/templates/list"
              ~field:"resourceTemplates" registration ~cursor);
    read_resource =
      (fun registration ~uri ~origin_call_id:_ ->
        match client_for registration with
        | None ->
            Error
              (Printf.sprintf "unknown MCP server '%s'"
                 registration.Dispatch.server_name)
        | Some connected ->
            request connected ~method_:"resources/read"
              ~params:(Json.Object [ ("uri", Json.String uri) ]));
    notify_started = (fun _ -> ());
    notify_completed = (fun _ _ -> ());
    truncate = (fun text -> text);
  }

let register_mcp_resource_tools registry connected_servers =
  let host = resource_host connected_servers in
  let registrations =
    List.map
      (fun connected ->
        {
          Dispatch.server_name = connected.input.name;
          environment_id = None;
        })
      connected_servers
  in
  let make name spec handle : Registry.handler =
    {
      Registry.tool_name = Spec.plain name;
      spec;
      supports_parallel_tool_calls = Dispatch.resource_supports_parallel_tool_calls;
      handle =
        (fun payload ->
          match handle payload with
          | Ok (output, _full) -> Ok output
          | Error err -> Error (Registry.function_call_error_to_string err));
    }
  in
  Registry.register_trusted registry
    (make Mcp.list_resources_tool_name
       (Mcp.create_list_mcp_resources_tool Mcp.Functions false)
       (Dispatch.list_resources_handle host ~exposure:Dispatch.Unscoped
          ~registrations ~selected_environments:1
          ~orchestrator_mcp_enabled:false));
  Registry.register_trusted registry
    (make Mcp.list_resource_templates_tool_name
       (Mcp.create_list_mcp_resource_templates_tool Mcp.Functions false)
       (Dispatch.list_resource_templates_handle host
          ~exposure:Dispatch.Unscoped ~registrations ~selected_environments:1
          ~orchestrator_mcp_enabled:false));
  Registry.register_trusted registry
    (make Mcp.read_resource_tool_name
       (Mcp.create_read_mcp_resource_tool Mcp.Functions false false)
       (Dispatch.read_resource_handle host ~exposure:Dispatch.Unscoped
          ~registrations ~selected_environments:1
          ~orchestrator_mcp_enabled:false ~include_origin_call_id:false))

(* ---- assembly (spec_plan ordering: shell, MCP tools,
   MCP resources, utility, tool_search last) ---- *)

let build host =
  let registry = Registry.create_registry () in
  let manager = Exec.create_manager () in
  if host.shell_enabled then begin
    Registry.register_trusted registry (exec_command_handler host manager);
    if host.unified_exec && not host.one_shot_exec then
      Registry.register_trusted registry (write_stdin_handler manager)
  end;
  (* connect MCP stdio servers, catalogue tools across all
     servers before normalizing names (collision hashing is
     catalogue-wide upstream) *)
  let startup_errors = ref [] in
  let connected = ref [] in
  let catalogue = ref [] in
  List.iter
    (fun server ->
      if server.enabled then
        match (server.program, server.url) with
        | Some program, _ -> (
            let config =
              Stdio.server_config ~program ~args:server.args ?env:server.env
                ~env_var_names:server.env_var_names ?cwd:server.cwd ()
            in
            let startup_timeout_secs =
              Option.value server.startup_timeout_secs
                ~default:Codex_mcp_rmcp.default_startup_timeout_secs
            in
            let tool_timeout_secs =
              Option.value server.tool_timeout_secs
                ~default:Codex_mcp_rmcp.default_tool_timeout_secs
            in
            match
              Stdio.connect ~startup_timeout_secs
                ~client_version:host.client_version
                ~on_notification:(host.on_mcp_notification server.name)
                ~on_server_request:(host.on_mcp_server_request server.name)
                ~on_stderr_line:(host.on_mcp_stderr_line server.name)
                config
            with
            | Error error ->
                startup_errors :=
                  (server.name, Stdio.error_to_string error) :: !startup_errors
            | Ok client -> (
                match Stdio.list_tools client ~timeout_secs:tool_timeout_secs () with
                | Error error ->
                    Stdio.terminate client;
                    startup_errors :=
                      (server.name, Stdio.error_to_string error)
                      :: !startup_errors
                | Ok entries ->
                    let entry =
                      { input = server; client; tool_timeout_secs }
                    in
                    connected := entry :: !connected;
                    List.iter
                      (fun json ->
                        match tool_info_of_list_entry server json with
                        | Some (info, annotations, title) ->
                            if
                              Mcp.filter_allows
                                {
                                  Mcp.enabled = server.enabled_tools;
                                  disabled = server.disabled_tools;
                                }
                                info.Mcp.raw_tool_name
                            then
                              catalogue :=
                                (entry, info, annotations, title) :: !catalogue
                        | None -> ())
                      entries))
        | None, Some _url ->
            startup_errors :=
              ( server.name,
                "HTTP MCP transport is not wired in the tools partition yet" )
              :: !startup_errors
        | None, None ->
            startup_errors :=
              (server.name, "MCP server has neither command nor url")
              :: !startup_errors)
    host.mcp_servers;
  let connected = List.rev !connected in
  let catalogue = List.rev !catalogue in
  let normalized =
    Mcp.normalize_tools_for_model
      ~prefix_mcp_tool_names:host.prefix_mcp_tool_names
      ~non_prefixed_mcp_tool_servers:[]
      (List.map (fun (_, info, _, _) -> info) catalogue)
  in
  (* normalize sorts by raw identity; re-pair by
     (server, raw name), first occurrence wins *)
  let paired =
    List.filter_map
      (fun info ->
        match
          List.find_opt
            (fun (_, original, _, _) ->
              original.Mcp.server_name = info.Mcp.server_name
              && original.Mcp.raw_tool_name = info.Mcp.raw_tool_name)
            catalogue
        with
        | Some (entry, _, annotations, title) ->
            Some (entry, info, annotations, title)
        | None -> None)
      normalized
  in
  List.iter
    (fun (entry, info, annotations, title) ->
      let definition =
        Dispatch.make_definition ~exposure:Dispatch.Unscoped ~agent_plugin:false
          ~schema_max_bytes:None
          ~read_only_hint:annotations.read_only_hint ~title info
      in
      let approval_mode =
        server_tool_approval_mode entry.input info.Mcp.raw_tool_name
      in
      let runtime =
        Dispatch.registry_runtime
          (mcp_dispatch_host host entry annotations approval_mode)
          definition ~call_id:""
      in
      let runtime =
        {
          runtime with
          Registry.exposure =
            (if host.defer_mcp_tools then Registry.Deferred
             else Registry.Direct);
        }
      in
      ignore (Registry.register_runtime_external registry runtime))
    paired;
  if connected <> [] then register_mcp_resource_tools registry connected;
  if host.update_plan_enabled then
    Registry.register_trusted registry (update_plan_handler host);
  (match (host.request_user_input_enabled, host.request_user_input) with
   | true, Some ask ->
       Registry.register_trusted registry (request_user_input_handler host ask)
   | _ -> ());
  (match (host.request_permissions_enabled, host.request_permissions) with
   | true, Some ask ->
       Registry.register_trusted registry (request_permissions_handler host ask)
   | _ -> ());
  if host.apply_patch_enabled then
    Registry.register_runtime_trusted registry (apply_patch_runtime host);
  if host.view_image_enabled then
    Registry.register_trusted registry (view_image_handler host);
  if host.defer_mcp_tools && paired <> [] then
    Registry.register_tool_search registry
      ~source_listing:Extra.Include;
  let closed = ref false in
  {
    registry;
    manager;
    servers = connected;
    startup_errors = List.rev !startup_errors;
    close =
      (fun () ->
        if not !closed then begin
          closed := true;
          List.iter
            (fun entry -> Stdio.terminate entry.client)
            connected
        end);
  }

(* Required-server gate for the root: names of required
   servers that failed to start. *)
let required_failures host assembly =
  List.filter_map
    (fun server ->
      if
        server.enabled && server.required
        && List.mem_assoc server.name assembly.startup_errors
      then Some server.name
      else None)
    host.mcp_servers

(* ---- model-facing surface ---- *)

(* merge_into_namespaces (spec_plan.rs): same-name namespace
   specs merge at first occurrence (first non-blank description
   wins), namespace tools sort by name, and an MCP namespace
   left with a blank description gets the default wording. *)
let merge_into_namespaces specs mcp_namespaces =
  let merged = ref [] in
  List.iter
    (fun spec ->
      match spec with
      | Spec.Namespace namespace -> (
          match
            List.find_opt
              (function
                | Spec.Namespace existing -> existing.Spec.name = namespace.Spec.name
                | _ -> false)
              !merged
          with
          | Some _ ->
              merged :=
                List.map
                  (function
                    | Spec.Namespace existing
                      when existing.Spec.name = namespace.Spec.name ->
                        Spec.Namespace
                          {
                            existing with
                            Spec.description =
                              (if
                                 String.trim existing.Spec.description = ""
                                 && String.trim namespace.Spec.description <> ""
                               then namespace.Spec.description
                               else existing.Spec.description);
                            tools = existing.Spec.tools @ namespace.Spec.tools;
                          }
                    | other -> other)
                  !merged
          | None -> merged := !merged @ [ spec ])
      | _ -> merged := !merged @ [ spec ])
    specs;
  List.map
    (function
      | Spec.Namespace namespace ->
          let tool_name = function
            | Spec.Namespace_function tool -> tool.Spec.name
            | Spec.Namespace_custom tool -> tool.Spec.name
          in
          Spec.Namespace
            {
              namespace with
              Spec.description =
                (if
                   String.trim namespace.Spec.description = ""
                   && List.mem namespace.Spec.name mcp_namespaces
                 then Spec.default_namespace_description namespace.Spec.name
                 else namespace.Spec.description);
              tools =
                List.sort
                  (fun left right ->
                    String.compare (tool_name left) (tool_name right))
                  namespace.Spec.tools;
            }
      | other -> other)
    !merged

(* Responses tools array text: model-visible specs plus
   deferred tools already loaded through tool_search, with
   namespace merging applied (build_model_visible_specs). *)
let tools_json_text assembly =
  let specs =
    Registry.model_visible_specs_with_activated assembly.registry
  in
  let mcp_namespaces =
    List.map snd (Registry.mcp_namespaces assembly.registry)
  in
  Json.to_string
    (Spec.create_tools_json_for_responses_api
       (merge_into_namespaces specs mcp_namespaces))

let tool_names assembly =
  List.map Spec.tool_name_to_string (Registry.tool_names assembly.registry)

(* Resolve a model-supplied name to a registered tool.
   Accepts: exact plain name, namespace+name, flat
   namespace__name / namespace+name (legacy mcp__server__tool),
   and a bare callable name when it is unambiguous. *)
let resolve_tool_name registry ~namespace ~name =
  let names = Registry.tool_names registry in
  let normalized = List.map Spec.with_default_namespace names in
  let candidates =
    match namespace with
    | Some namespace -> [ Spec.namespaced namespace name ]
    | None ->
        [
          Spec.plain name;
          Spec.namespaced Spec.default_function_namespace name;
        ]
  in
  match
    List.find_opt
      (fun candidate ->
        List.mem (Spec.with_default_namespace candidate) normalized)
      candidates
  with
  | Some candidate -> Some candidate
  | None -> (
      let flat_matches =
        List.filter
          (fun tool_name ->
            Mcp.flat_tool_name tool_name = name
            || Mcp.hook_tool_name tool_name = name
            || (match tool_name.Spec.namespace with
                | Some namespace ->
                    namespace ^ "__" ^ tool_name.Spec.name = name
                | None -> false))
          names
      in
      match flat_matches with
      | [ tool_name ] -> Some tool_name
      | _ -> (
          match
            List.filter
              (fun (tool_name : Spec.tool_name) -> tool_name.Spec.name = name)
              names
          with
          | [ tool_name ] -> Some tool_name
          | _ -> None))

type model_call = {
  call_id : string;
  namespace : string option;
  name : string;
  arguments : string;
  custom_input : string option;
}

let model_call ~name ~arguments =
  { call_id = ""; namespace = None; name; arguments; custom_input = None }

(* Payload-kind selection from the registered spec:
   freeform -> Custom, tool_search -> ToolSearch, else
   Function.  An explicit custom_input always wins. *)
let payload_for_call registry tool_name call =
  match call.custom_input with
  | Some input -> Registry.Custom_payload { input }
  | None -> (
      match Registry.registered_tool registry tool_name with
      | Some runtime -> (
          match Registry.runtime_spec runtime with
          | Spec.Freeform _ ->
              Registry.Custom_payload { input = call.arguments }
          | Spec.Tool_search _ ->
              Registry.Tool_search_payload { arguments = call.arguments }
          | _ -> Registry.Function_payload { arguments = call.arguments })
      | None -> Registry.Function_payload { arguments = call.arguments })

let dispatch_model_call_result assembly call =
  match
    resolve_tool_name assembly.registry ~namespace:call.namespace
      ~name:call.name
  with
  | None ->
      let tool_name =
        match call.namespace with
        | Some namespace -> Spec.namespaced namespace call.name
        | None -> Spec.plain call.name
      in
      Error
        (Registry.unsupported_tool_call_message
           (Registry.Function_payload { arguments = call.arguments })
           tool_name)
  | Some tool_name ->
      let payload = payload_for_call assembly.registry tool_name call in
      let invocation =
        {
          Registry.call_id = call.call_id;
          tool_name;
          payload;
          source = Registry.Direct_source;
        }
      in
      (match
         Registry.dispatch_any assembly.registry
           Registry.default_dispatch_hooks invocation
       with
       | Ok result -> Ok result.Registry.output
       | Error err -> Error (Registry.function_call_error_to_string err))

(* Root-shaped dispatch: output text, error text on failure
   (the shape Codex_turn.run_tool consumes today). *)
let dispatch_model_call assembly call =
  match dispatch_model_call_result assembly call with
  | Ok output -> output.Registry.text
  | Error message -> message
