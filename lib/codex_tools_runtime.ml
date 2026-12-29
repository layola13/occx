(* Tool runtime root wiring (differential fix round 2).

   Builds the tools track's registry assembly
   (Codex_tool_registry_assembly.build) once per turn/session:
   exec_command/write_stdin, apply_patch, update_plan,
   view_image, request_user_input/permissions when enabled,
   and configured MCP stdio servers catalogued through
   tools/list.  Session-owned effects enter through the
   assembly [host] record:

   - approve_exec / approve_patch: the stage-1 hybrid
     permission gate (Codex_permission, opencode popup
     interaction, codex overlay wording/keys) under the
     configured approval policy.
   - approve_mcp: same gate for MCP calls the approval mode
     flags; None in non-interactive surfaces denies with the
     upstream exec-mode wording (assembly-owned).
   - on_command: exec observation hook (exec JSONL items).
   - request_user_input: terminal prompt when interactive,
     None otherwise.
   - mcp_servers: config [mcp_servers.*] mapped onto the
     assembly input shape.

   The provider consumes [tools_json] (assembly
   tools_json_text) and each model call routes through
   [dispatch] (dispatch_model_call); [close] terminates MCP
   server processes.  Required MCP servers that fail to
   start surface via [required_failures] for the root gate. *)

module Cfg = Codex_config.Codex_config_toml_types
module Assembly = Codex_tools.Codex_tool_registry_assembly
module Exec = Codex_tools.Codex_exec
module Permission = Codex_permission

type context = {
  cwd : string;
  thread_id : string;
  codex_home : string;
  config : Cfg.config_toml;
  permission : Permission.session;
  interactive : bool;
  (* Approval ask channel: TUI overlay in interactive mode,
     app-server client request (item/commandExecution/
     requestApproval) when the transport supplies one.  None
     (exec, app-server without a client route) rejects
     explicitly; the gate never opens /dev/tty itself. *)
  ask_approval :
    (cmd:string -> prefix:string list -> Permission.reply) option;
  (* apply_patch approval channel: app-server routes it as
     item/fileChange/requestApproval (no amendment decision),
     distinct from command approval.  None falls back to
     [ask_approval] (TUI overlay shows the patch); both None
     rejects explicitly. *)
  ask_patch : (patch:string -> Permission.reply) option;
  (* Per-thread sandbox mode (app-server thread/start sandbox /
     turn/start sandboxPolicy) overriding the process-global
     resolved mode bridge; None keeps config/env resolution. *)
  sandbox_mode_override : string option;
  (* observation hook: (command, aggregated_output, exit_code) *)
  on_command : string -> string -> int option -> unit;
}

type runtime = {
  host : Assembly.host;
  assembly : Assembly.assembly;
}

let approval_policy (config : Cfg.config_toml) =
  Option.value config.approval_policy ~default:Cfg.On_request

let mcp_server_input (server : Cfg.mcp_server_config) :
    Assembly.mcp_server_input =
  {
    (Assembly.mcp_server_input ~name:server.name ()) with
    program = server.command;
    args = server.args;
    env = (if server.env = [] then None else Some server.env);
    env_var_names = server.env_vars;
    cwd = server.cwd;
    url = server.url;
    enabled = server.enabled;
    required = server.required;
    startup_timeout_secs =
      Option.map int_of_float server.startup_timeout_sec;
    tool_timeout_secs = Option.map int_of_float server.tool_timeout_sec;
    enabled_tools = server.enabled_tools;
    disabled_tools = Option.value server.disabled_tools ~default:[];
    default_tools_approval_mode =
      Option.map
        (function
          | Cfg.Approval_auto -> Assembly.Auto
          | Cfg.Approval_prompt -> Assembly.Prompt
          | Cfg.Approval_writes -> Assembly.Writes
          | Cfg.Approval_approve -> Assembly.Approve)
        server.default_tools_approval_mode;
  }

(* Terminal request_user_input: print each question with its
   options on stderr, read one line per question from
   /dev/tty, answer in the upstream JSON shape
   {"answers":{"<id>":{"answers":["..."]}}}. *)
let terminal_request_user_input
    (args : Codex_tools.Codex_plan_view_image_context_tools
            .request_user_input_args) =
  try
    let tty_in = open_in "/dev/tty" in
    let tty_out = open_out "/dev/tty" in
    let answers =
      List.map
        (fun (q :
               Codex_tools.Codex_plan_view_image_context_tools
               .request_user_input_question) ->
          output_string tty_out (q.question ^ "\n");
          (match q.options with
          | Some options ->
              List.iteri
                (fun i (o :
                         Codex_tools.Codex_plan_view_image_context_tools
                         .request_user_input_option) ->
                  Printf.fprintf tty_out "  %d. %s\n" (i + 1) o.label)
                options
          | None -> ());
          output_string tty_out "> ";
          flush tty_out;
          let line = String.trim (input_line tty_in) in
          let answer =
            match (q.options, int_of_string_opt line) with
            | Some options, Some n
              when n >= 1 && n <= List.length options ->
                (List.nth options (n - 1)).label
            | _ -> line
          in
          (q.id, answer))
        args.questions
    in
    close_in tty_in;
    close_out tty_out;
    let escape s =
      let buf = Buffer.create (String.length s + 2) in
      Buffer.add_char buf '"';
      String.iter
        (fun c ->
          match c with
          | '"' -> Buffer.add_string buf "\\\""
          | '\\' -> Buffer.add_string buf "\\\\"
          | '\n' -> Buffer.add_string buf "\\n"
          | c -> Buffer.add_char buf c)
        s;
      Buffer.add_char buf '"';
      Buffer.contents buf
    in
    Ok
      (Printf.sprintf "{\"answers\":{%s}}"
         (String.concat ","
            (List.map
               (fun (id, answer) ->
                 Printf.sprintf "%s:{\"answers\":[%s]}" (escape id)
                   (escape answer))
               answers)))
  with Sys_error msg -> Error msg | End_of_file -> Error "request_user_input cancelled"

(* Feature gates from the config registry (spec_plan.rs):
   shell_tool / unified_exec / view_image toggles in
   [features] drive the assembly host switches. *)
let feature_enabled (config : Cfg.config_toml) key =
  (* root bridge (config + -c + --enable/--disable) wins *)
  match
    Sys.getenv_opt
      ("OCCX_RESOLVED_FEATURE_" ^ String.uppercase_ascii key)
  with
  | Some "true" -> true
  | Some "false" -> false
  | _ ->
  let module Features = Codex_config.Codex_config_features_registry in
  let entries =
    List.filter_map
      (fun (k, value) ->
        match value with
        | Codex_config.Codex_toml.Boolean enabled -> Some (k, enabled)
        | _ -> None)
      config.features
  in
  let state =
    Features.features21_apply_map
      (Features.features21_with_defaults Features.build_facts21_default)
      entries
    |> Features.features21_normalize_dependencies
  in
  match Features.feature21_for_key key with
  | Some (id, _) -> Features.features21_enabled state id
  | None -> false

let resolved_sandbox_mode ctx =
  match ctx.sandbox_mode_override with
  | Some mode -> mode
  | None -> (
      match Sys.getenv_opt "OCCX_RESOLVED_SANDBOX_MODE" with
      | Some m -> m
      | None ->
          Cfg.sandbox_mode_to_string
            (Option.value ctx.config.sandbox_mode
               ~default:Cfg.Workspace_write))

(* Sandbox arm argv carrying the parent's resolved profile.
   The arm is a fresh process that reloads config.toml from
   disk, where a CLI -s / -c sandbox_mode (or trust-derived
   default) is absent -- without explicit overrides it
   re-derives read-only and the tool round silently runs
   under the wrong profile (live openairouter journey:
   -s workspace-write with no config sandbox_mode made every
   exec_command fail read-only).  Pass the resolved mode and
   workspace-write settings as -c overrides (the arm's loader
   applies them over the file); unknown modes fail closed to
   read-only, danger-full-access needs no arm at all. *)
let sandbox_prefix_argv ~exe ~mode ~network_access ~writable_roots
    ~exclude_tmpdir_env_var ~exclude_slash_tmp =
  match mode with
  | "danger-full-access" -> []
  | "workspace-write" ->
      let roots =
        String.concat ","
          (List.map (Printf.sprintf "%S") writable_roots)
      in
      [ exe; "sandbox";
        "-c"; "sandbox_mode=\"workspace-write\"";
        "-c";
        Printf.sprintf "sandbox_workspace_write.network_access=%b"
          network_access;
        "-c";
        Printf.sprintf "sandbox_workspace_write.writable_roots=[%s]"
          roots;
        "-c";
        Printf.sprintf
          "sandbox_workspace_write.exclude_tmpdir_env_var=%b"
          exclude_tmpdir_env_var;
        "-c";
        Printf.sprintf "sandbox_workspace_write.exclude_slash_tmp=%b"
          exclude_slash_tmp;
        "--" ]
  | _ -> [ exe; "sandbox"; "-c"; "sandbox_mode=\"read-only\""; "--" ]

let sandbox_prefix ctx =
  let ws =
    Option.value ctx.config.sandbox_workspace_write
      ~default:Cfg.default_sandbox_workspace_write
  in
  let additional =
    match Sys.getenv_opt "OCCX_RESOLVED_ADDITIONAL_WRITABLE_ROOTS" with
    | Some raw when raw <> "" -> String.split_on_char '\n' raw
    | _ -> []
  in
  let network_access =
    match Sys.getenv_opt "OCCX_RESOLVED_NETWORK_ACCESS" with
    | Some "true" -> true
    | Some "false" -> false
    | _ -> ws.network_access
  in
  sandbox_prefix_argv ~exe:Sys.executable_name
    ~mode:(resolved_sandbox_mode ctx) ~network_access
    ~writable_roots:(ws.writable_roots @ additional)
    ~exclude_tmpdir_env_var:ws.exclude_tmpdir_env_var
    ~exclude_slash_tmp:ws.exclude_slash_tmp

let create ctx =
  let approval = approval_policy ctx.config in
  Permission.set_codex_home ctx.permission ctx.codex_home;
  Permission.begin_turn ctx.permission;
  let host =
    {
      (Assembly.default_host ~cwd:ctx.cwd) with
      client_version = Codex_version.occx_version;
      approve_exec =
        (fun ~cmd ~cwd ~tty ~sandbox_permissions ~additional_permissions
             ~escalated ~retry ~prefix ->
          Permission.gate ?ask:ctx.ask_approval ~retry ctx.permission
            ~approval ~cmd ~cwd ~tty ~sandbox_permissions
            ~additional_permissions ~escalated ~prefix);
      approve_patch =
        (fun ~patch ~escalated ->
          let ask =
            match ctx.ask_patch with
            | Some ask_patch ->
                Some (fun ~cmd:_ ~prefix:_ -> ask_patch ~patch)
            | None -> ctx.ask_approval
          in
          Permission.gate ?ask ~patch:true ctx.permission ~approval
            ~cmd:("apply_patch\n" ^ patch) ~cwd:ctx.cwd ~tty:false
            ~sandbox_permissions:
              (if escalated then "require_escalated" else "use_default")
            ~additional_permissions:"" ~escalated
            ~prefix:[ "apply_patch" ]);
      patch_write_policy =
        (match resolved_sandbox_mode ctx with
         | "danger-full-access" -> `Unrestricted
         | "read-only" -> `Read_only
         | _ -> `Workspace_write);
      (* Sandbox first attempt: wrap the shell in this binary's
         own sandbox arm (verified bwrap/seccomp launch) unless
         danger-full-access.  Resolved CLI/config mode wins via
         the OCCX_RESOLVED_SANDBOX_MODE bridge. *)
      sandbox_prefix = sandbox_prefix ctx;
      approve_mcp =
        (if ctx.interactive then
           Some
             (fun ~server ~tool ~arguments:_ ->
               match
                 Permission.gate ?ask:ctx.ask_approval ctx.permission
                   ~approval
                   ~cmd:(server ^ "/" ^ tool) ~cwd:ctx.cwd ~tty:false
                   ~sandbox_permissions:"use_default"
                   ~additional_permissions:"" ~escalated:false
                   ~prefix:[ server; tool ]
               with
               | Ok () -> Codex_tools.Codex_mcp_dispatch.Approved
               | Error msg ->
                   Codex_tools.Codex_mcp_dispatch.Denied msg)
         else None);
      on_command = ctx.on_command;
      request_user_input =
        (if ctx.interactive then Some terminal_request_user_input
         else None);
      request_user_input_enabled = ctx.interactive;
      shell_enabled = feature_enabled ctx.config "shell_tool";
      unified_exec = feature_enabled ctx.config "unified_exec";
      view_image_enabled = feature_enabled ctx.config "view_image";
      (* spec_plan.rs: with_additional_permissions is supplied
         only under features.exec_permission_approvals
         (UnderDevelopment, default off). *)
      exec_options =
        {
          Exec.default_exec_command_options with
          allow_tty = true;
          exec_permission_approvals_enabled =
            feature_enabled ctx.config "exec_permission_approvals";
        };
      mcp_servers = List.map mcp_server_input ctx.config.mcp_servers;
    }
  in
  let host =
    Codex_tools.Codex_host_supply.apply_root_supply host
      (Codex_tools.Codex_host_supply.default_root_supply ~cwd:ctx.cwd
         ~codex_home:ctx.codex_home ~thread_id:ctx.thread_id
         ~session_id:ctx.thread_id)
  in
  (* apply_root_supply carries zero-config defaults; re-pin
     the config-resolved gates it overwrites so the
     registered tool set matches the provider prompt/tool
     supply: web_search mode (bridge wins, sandbox mode
     never gates the hosted tool), goals/multi_agent
     feature opt-outs, and the request_permissions /
     exec_permission_approvals feature pair (both default
     off; when on, the prompt promises the tool and the
     with_additional_permissions parameter, so both must
     be registered). *)
  let web_search_mode =
    match Sys.getenv_opt "OCCX_RESOLVED_WEB_SEARCH" with
    | Some "disabled" -> Some `Disabled
    | Some "indexed" -> Some `Indexed
    | Some "live" -> Some `Live
    | Some "cached" -> Some `Cached
    | _ -> (
        match ctx.config.web_search with
        | Some Cfg.Disabled -> Some `Disabled
        | Some Cfg.Indexed -> Some `Indexed
        | Some Cfg.Live -> Some `Live
        | _ -> Some `Cached)
  in
  let request_permissions_enabled =
    feature_enabled ctx.config "request_permissions_tool"
  in
  let host =
    {
      host with
      Assembly.web_search_mode;
      (* [tools.update_plan] enabled (resolve_update_plan_
         enabled is_some_and) and the catalog apply_patch
         freeform gate for the configured model: provider
         supply inserts the apply_patch spec for such
         models, so the handler must be registered too *)
      update_plan_enabled =
        (match
           Codex_config.Codex_toml.get_path
             [ "tools"; "update_plan"; "enabled" ]
             ctx.config.raw
         with
         | Some (Codex_config.Codex_toml.Boolean enabled) ->
             enabled
         | _ -> false);
      apply_patch_enabled =
        (match ctx.config.model with
         | Some model -> (
             match
               Codex_provider.Codex_models.bundled_models ()
             with
             | Ok models -> (
                 match
                   Codex_provider.Codex_models.find_model models
                     model
                 with
                 | Some info ->
                     info
                     .Codex_provider.Codex_models
                      .apply_patch_tool_type
                     <> None
                 | None -> false)
             | Error _ -> false)
         | None -> false);
      goals_enabled = feature_enabled ctx.config "goals";
      multi_agent_enabled =
        feature_enabled ctx.config "multi_agent";
      request_permissions_enabled;
      request_permissions =
        (if request_permissions_enabled then
           Some
             (fun (args : Exec.request_permissions_args) ->
               match
                 Permission.gate ?ask:ctx.ask_approval
                   ctx.permission ~approval
                   ~cmd:
                     ("request_permissions "
                     ^ Option.value args.reason ~default:"")
                   ~cwd:ctx.cwd ~tty:false
                   ~sandbox_permissions:"with_additional_permissions"
                   ~additional_permissions:"" ~escalated:true
                   ~prefix:[ "request_permissions" ]
               with
               | Ok () ->
                   Ok
                     (Printf.sprintf
                        "{\"permissions\":%s,\"scope\":\"turn\"}"
                        (Codex_tools.Codex_json.to_string
                           args.permissions_json))
               | Error msg -> Error msg)
         else None);
      exec_options =
        {
          host.exec_options with
          Exec.exec_permission_approvals_enabled =
            feature_enabled ctx.config "exec_permission_approvals";
        };
      (* Generic hook live trigger: when ococplugin installed
         hooks.json entries, Pre/PostToolUse command handlers run
         from tool dispatch (constraint fail-closed in the runner).
         No entries -> None, dispatch unchanged. *)
      pre_tool_use_hook =
        (if Codex_hook_runner.installed ~codex_home:ctx.codex_home then
           Some
             (fun ~tool_name ~hook_name ~input ~cwd ->
               match
                 Codex_hook_runner.pre_tool_use
                   ~codex_home:ctx.codex_home ~tool_name ~hook_name
                   ~input ~cwd
               with
               | Codex_hook_runner.Continue updated ->
                   Assembly.Hook_continue updated
               | Codex_hook_runner.Blocked reason ->
                   Assembly.Hook_blocked reason)
         else None);
      post_tool_use_hook =
        (if Codex_hook_runner.installed ~codex_home:ctx.codex_home then
           Some
             (fun (payload : Assembly.post_tool_use_hook_payload) ->
               match
                 Codex_hook_runner.post_tool_use
                   ~codex_home:ctx.codex_home
                   ~cwd:payload.hook_cwd
                   ~tool_name:payload.hook_tool_name
                   ~tool_use_id:payload.hook_tool_use_id
                   ~parent_tool_use_id:payload.hook_parent_tool_use_id
                   ~input:payload.hook_input
                   ~response:payload.hook_response
               with
               | None -> Assembly.Hook_post_continue
               | Some feedback -> Assembly.Hook_post_blocked (Some feedback))
         else None);
    }
  in
  { host; assembly = Assembly.build host }

let required_failures runtime =
  Assembly.required_failures runtime.host runtime.assembly

let startup_errors runtime = runtime.assembly.startup_errors

let close runtime = runtime.assembly.close ()

(* Responses tools array JSON (provider JSON type; converted via
   string because each track library carries its own JSON copy). *)
let tools_json runtime =
  match
    Codex_provider.Codex_json.of_string
      (Assembly.tools_json_text runtime.assembly)
  with
  | Ok j -> Some j
  | Error _ -> None

let dispatch runtime (call : Codex_turn.tool_call) =
  Assembly.dispatch_model_call runtime.assembly
    {
      Assembly.call_id = call.call_id;
      namespace = call.namespace;
      name = call.name;
      arguments = call.arguments;
      custom_input = call.custom_input;
    }
