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
module Resource_payload = Codex_mcp_resource_payload
module Multi_agents = Codex_multi_agents
module Multi_agent_handlers = Codex_multi_agent_handlers
module Stdio = Codex_mcp_stdio_client
module Http = Codex_mcp_http_client
module Goals = Codex_goals
module Goals_sqlite = Codex_goals_sqlite_effect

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

(* ---- MCP server input (plain shape of config McpServerConfig:
   stdio transport via command, streamable-HTTP via url) ---- *)

type mcp_server_input = {
  name : string;
  program : string option;
  args : string list;
  env : (string * string) list option;
  env_var_names : string list;
  cwd : string option;
  url : string option;
  http_headers : (string * string) list;
  env_http_headers : (string * string) list;
  bearer_token_env_var : string option;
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
    http_headers = [];
    env_http_headers = [];
    bearer_token_env_var = None;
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

(* PreToolUse / PostToolUse hook engine injection (registry.rs
   dispatch hooks): the root supplies the hook runner (config,
   trust, process execution); this partition computes the
   per-handler payloads and applies block/rewrite outcomes.
   None = no hooks configured, dispatch is unchanged. *)
type pre_tool_use_hook_outcome =
  | Hook_continue of Json.t option (* updated hook input *)
  | Hook_blocked of string

type post_tool_use_hook_payload = {
  hook_cwd : string option;
  hook_tool_name : string;
  hook_tool_use_id : string;
  hook_parent_tool_use_id : string option;
  hook_input : Json.t;
  hook_response : Json.t;
}

type post_tool_use_hook_outcome =
  | Hook_post_continue
  | Hook_post_blocked of string option (* feedback message *)

type host = {
  cwd : string;
  client_version : string;
  (* exec approval gate (hybrid popup at the root); [prefix]
     is the approval prefix rule candidate *)
  approve_exec :
    cmd:string ->
    cwd:string ->
    tty:bool ->
    sandbox_permissions:string ->
    additional_permissions:string ->
    escalated:bool ->
    (* [retry] distinguishes the orchestrator retry-after-denial
       approval from a model-requested escalation on the first
       attempt: upstream wants_no_sandbox_approval gates only the
       retry (OnRequest/Never surface the denial, no prompt),
       while a first-attempt require_escalated under OnRequest
       does prompt. *)
    retry:bool ->
    prefix:string list ->
    (unit, string) result;
  (* argv prefix wrapping the shell in the OS sandbox
     (orchestrator.rs first attempt); [] = no sandbox
     (danger-full-access / external).  A sandboxed attempt
     that fails with a sandbox denial is retried unsandboxed
     only after approve_exec ~escalated:true (the approval
     popup), mirroring upstream retry-after-denial. *)
  sandbox_prefix : string list;
  approve_patch : patch:string -> escalated:bool -> (unit, string) result;
  (* apply_patch filesystem sandbox (runtimes/apply_patch.rs:
     FileSystemSandboxContext enforced on every patch attempt).
     Workspace_write: writes must stay under [cwd] and out of
     protected metadata dirs (.git/.agents/.codex/.aws);
     Read_only: no writes; Unrestricted: danger-full-access.
     A violating patch is retried only after approve_patch
     ~escalated:true, mirroring orchestrator retry-after-denial. *)
  patch_write_policy : [ `Unrestricted | `Workspace_write | `Read_only ];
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
  (* turn.root_capabilities_restricted (non-root agent):
     request_user_input rejects before the mode gate *)
  root_capabilities_restricted : bool;
  (* request_user_input_available_modes (tools/tool_config.rs):
     Plan only unless the DefaultModeRequestUserInput feature
     adds Default; drives the spec description and the
     unavailable-in-mode rejection *)
  request_user_input_available_modes : Extra.mode_kind list;
  request_permissions_enabled : bool;
  in_plan_mode : bool;
  (* model_info.supports_image_detail_original
     (tools/image_detail.rs can_request_original_image_detail) *)
  can_request_original_image_detail : bool;
  (* model_info.truncation_policy (handlers/mcp.rs captures
     it per call; a prepared call's output_token_limit
     overrides upstream -- that prepared-call seam is not
     yet supplied here, registered) *)
  mcp_truncation_policy : Codex_truncation.policy;
  (* ext/goal tools (Feature::Goals, stable, default on):
     the root supplies the persistent thread id and the
     goal store (state DB upstream); an empty thread id is
     the ephemeral case and execution is refused with the
     upstream wording *)
  goals_enabled : bool;
  goal_thread_id : string;
  goal_store : Goals.store;
  (* when set, goal tools run against the real
     goals_1.sqlite under this home (state DB upstream)
     instead of the in-memory store; the root supplies
     the sqlite home alongside the thread id *)
  goal_sqlite_home : string option;
  (* [goals] max_goal_token_budget config: create_goal
     defaults an absent budget to it and rejects above it
     (ext/goal tool.rs); root fills from config *)
  max_goal_token_budget : int option;
  exec_options : Exec.exec_command_handler_options;
  (* MCP tools deferred behind tool_search when true
     (can_defer_tools); direct otherwise *)
  defer_mcp_tools : bool;
  (* collaboration (spec_plan collab_tools_enabled, v1
     default: Feature::MultiAgent default on, depth gate
     is the root's); host None = specs exposed, execution
     refused as collab manager unavailable until the root
     supplies AgentControl *)
  multi_agent_enabled : bool;
  multi_agent_host : Multi_agent_handlers.host option;
  multi_agent_spawn_options : Multi_agents.spawn_agent_tool_options;
  multi_agent_wait_options : Multi_agents.wait_agent_timeout_options;
  (* turn_context.multi_agent_version (spec_plan.rs): V1
     registers the multi_agent_v1 namespace, V2/V3 the
     collaboration namespace; the root fills this from
     config/model, default V1 *)
  multi_agent_version : Multi_agents.multi_agent_version;
  (* v2 hosts (AgentControl v2 surface); None = specs
     exposed, execution refused until the root supplies *)
  multi_agent_v2_message_host : Multi_agent_handlers.v2_host option;
  multi_agent_v2_spawn_host : Multi_agent_handlers.v2_spawn_host option;
  pre_tool_use_hook :
    (tool_name:string ->
    hook_name:string ->
    input:Json.t ->
    cwd:string option ->
    pre_tool_use_hook_outcome)
    option;
  post_tool_use_hook :
    (post_tool_use_hook_payload -> post_tool_use_hook_outcome) option;
  (* hosted web_search (hosted_spec.rs): mode None or
     Disabled suppresses; root supplies config mode +
     provider capability + model tool type *)
  web_search_mode : [ `Cached | `Indexed | `Live | `Disabled ] option;
  web_search_text_and_image : bool;
  web_search_filters : Spec.web_search_filters option;
  web_search_user_location : Spec.web_search_user_location option;
  web_search_context_size : string option;
  prefix_mcp_tool_names : bool;
  mcp_servers : mcp_server_input list;
  (* tools/call _meta (callId, x-codex-turn-metadata,
     threadId/sessionId/windowId/itemId, _codex_apps,
     plugin_id, confirmation policies): root/session
     supplied per call with the server and tool names, as
     build_mcp_tool_call_request_meta receives them;
     progressToken is added by the transport.  The meta
     is built at the transport call, not at dispatch, so
     the server identity is exact.  None = progressToken
     only. *)
  mcp_call_meta :
    server:string ->
    tool:string ->
    call_id:string ->
    item_id:string ->
    Json.t option;
  on_mcp_notification : string -> string -> Json.t -> unit;
  on_mcp_server_request :
    string -> string -> Json.t -> Stdio.server_request_outcome;
  on_mcp_stderr_line : string -> string -> unit;
}

let default_host ~cwd =
  {
    cwd;
    client_version = "0.164.0-alpha.9";
    approve_exec =
      (fun ~cmd:_ ~cwd:_ ~tty:_ ~sandbox_permissions:_
           ~additional_permissions:_ ~escalated:_ ~retry:_ ~prefix:_ ->
        Ok ());
    sandbox_prefix = [];
    approve_patch = (fun ~patch:_ ~escalated:_ -> Ok ());
    patch_write_policy = `Unrestricted;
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
    (* spec_plan.rs gates with upstream zero-config defaults:
       update_plan only when [tools.update_plan] enabled=true
       (resolve_update_plan_enabled is_some_and), apply_patch
       only when model_info.apply_patch_tool_type.is_some()
       (unknown model -> absent), request_user_input on unless
       [tools.experimental_request_user_input] enabled=false
       (resolve_..._enabled is_none_or).  The root flips these
       from config/model info; differential probe 2026-12-24
       showed the previous all-on defaults over-exposed
       update_plan/apply_patch and hid request_user_input. *)
    update_plan_enabled = false;
    apply_patch_enabled = false;
    view_image_enabled = true;
    request_user_input_enabled = true;
    root_capabilities_restricted = false;
    request_user_input_available_modes = [ Extra.Plan_mode ];
    request_permissions_enabled = false;
    in_plan_mode = false;
    can_request_original_image_detail = false;
    mcp_truncation_policy = Codex_truncation.Bytes 10_000;
    goals_enabled = true;
    goal_thread_id = "";
    goal_store = Goals.create_store ();
    goal_sqlite_home = None;
    max_goal_token_budget = None;
    exec_options =
      { Exec.default_exec_command_options with allow_tty = true };
    defer_mcp_tools = false;
    multi_agent_enabled = true;
    multi_agent_host = None;
    multi_agent_spawn_options =
      Multi_agents.default_spawn_agent_tool_options;
    multi_agent_wait_options =
      Multi_agents.default_wait_agent_timeout_options;
    multi_agent_version = Multi_agents.V1;
    multi_agent_v2_message_host = None;
    multi_agent_v2_spawn_host = None;
    pre_tool_use_hook = None;
    post_tool_use_hook = None;
    (* zero-config oracle probe: web_search cached *)
    web_search_mode = Some `Cached;
    web_search_text_and_image = false;
    web_search_filters = None;
    web_search_user_location = None;
    web_search_context_size = None;
    prefix_mcp_tool_names = true;
    mcp_servers = [];
    mcp_call_meta = (fun ~server:_ ~tool:_ ~call_id:_ ~item_id:_ -> None);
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

(* BANNED_PREFIX_SUGGESTIONS (exec_policy.rs), copy-style reuse of
   the sandbox track transcription: a proposed execpolicy
   amendment prefix on this list is never suggested, because it
   would approve far more than the command at hand (["git"]
   approves every git subcommand, ["bash"] every script). *)
let banned_prefix_suggestions =
  [ [ "/bin/bash" ]; [ "/bin/bash"; "-c" ]; [ "/bin/bash"; "-lc" ];
    [ "/bin/sh" ]; [ "/bin/sh"; "-c" ]; [ "/bin/sh"; "-lc" ];
    [ "/bin/zsh" ]; [ "/bin/zsh"; "-c" ]; [ "/bin/zsh"; "-lc" ];
    [ "Rscript" ]; [ "bash" ]; [ "bash"; "-c" ]; [ "bash"; "-lc" ];
    [ "bun" ]; [ "bun"; "-e" ]; [ "bun"; "run" ]; [ "cmd" ]; [ "cmd"; "/c" ];
    [ "cmd"; "/k" ]; [ "cmd.exe" ]; [ "cmd.exe"; "/c" ]; [ "cmd.exe"; "/k" ];
    [ "dash" ]; [ "dash"; "-c" ]; [ "deno" ]; [ "deno"; "eval" ]; [ "env" ];
    [ "fish" ]; [ "fish"; "-c" ]; [ "git" ]; [ "julia" ]; [ "julia"; "-e" ];
    [ "ksh" ]; [ "ksh"; "-c" ]; [ "lua" ]; [ "lua"; "-e" ]; [ "node" ];
    [ "node"; "-e" ]; [ "nodejs" ]; [ "nodejs"; "-e" ]; [ "npm"; "run" ];
    [ "osascript" ]; [ "perl" ]; [ "perl"; "-e" ]; [ "php" ];
    [ "php"; "-r" ]; [ "pnpm"; "run" ]; [ "powershell" ];
    [ "powershell"; "-Command" ]; [ "powershell"; "-EncodedCommand" ];
    [ "powershell"; "-File" ]; [ "powershell"; "-c" ]; [ "powershell.exe" ];
    [ "powershell.exe"; "-Command" ]; [ "powershell.exe"; "-EncodedCommand" ];
    [ "powershell.exe"; "-File" ]; [ "powershell.exe"; "-c" ]; [ "pwsh" ];
    [ "pwsh"; "-Command" ]; [ "pwsh"; "-EncodedCommand" ];
    [ "pwsh"; "-File" ]; [ "pwsh"; "-c" ]; [ "pwsh"; "-e" ]; [ "pwsh"; "-ec" ];
    [ "pwsh"; "-f" ]; [ "py" ]; [ "py"; "-3" ]; [ "pypy" ]; [ "pypy3" ];
    [ "python" ]; [ "python"; "-" ]; [ "python"; "-c" ]; [ "python3" ];
    [ "python3"; "-" ]; [ "python3"; "-c" ]; [ "pythonw" ]; [ "pyw" ];
    [ "rm" ]; [ "ruby" ]; [ "ruby"; "-e" ]; [ "sh" ]; [ "sh"; "-c" ];
    [ "sh"; "-lc" ]; [ "sudo" ]; [ "yarn"; "run" ]; [ "zsh" ];
    [ "zsh"; "-c" ]; [ "zsh"; "-lc" ] ]

let is_banned_prefix prefix = List.mem prefix banned_prefix_suggestions

let rec is_word_prefix prefix words =
  match (prefix, words) with
  | [], _ -> true
  | p :: ps, w :: ws -> p = w && is_word_prefix ps ws
  | _ :: _, [] -> false

(* Approval prefix candidate (derive_requested_execpolicy_
   amendment_from_prefix_rule): honor the model's prefix_rule
   only when it is non-empty, not banned, and actually a prefix
   of the command (otherwise an amendment would grant an
   unrelated command family).  Fallback is the first word,
   widened past banned suggestions (git status, not git). *)
let approval_prefix args =
  let words = split_words args.Exec.cmd in
  match args.Exec.prefix_rule with
  | Some rule
    when rule <> [] && (not (is_banned_prefix rule))
         && is_word_prefix rule words ->
      rule
  | _ -> (
      let rec widen taken rest =
        if taken <> [] && not (is_banned_prefix taken) then taken
        else
          match rest with
          | [] -> if taken = [] then [ args.Exec.cmd ] else taken
          | word :: rest -> widen (taken @ [ word ]) rest
      in
      widen [] words)

(* normalize_and_validate_additional_permissions (handlers/mod.rs)
   minus path normalization and the OnRequest policy check (the
   approval gate owns the policy): feature gate, missing/empty
   profile, and additional_permissions without
   with_additional_permissions are rejected with the upstream
   wording before any approval prompt or execution. *)
let validate_additional_permissions host args =
  let uses_additional =
    args.Exec.sandbox_permissions = Some Exec.With_additional_permissions
  in
  if
    (not host.exec_options.Exec.exec_permission_approvals_enabled)
    && (uses_additional || args.Exec.additional_permissions <> None)
  then
    Error
      "additional permissions are disabled; enable \
       `features.exec_permission_approvals` before using \
       `with_additional_permissions`"
  else if uses_additional then
    match args.Exec.additional_permissions with
    | None ->
        Error
          "missing `additional_permissions`; provide at least one of \
           `network` or `file_system` when using \
           `with_additional_permissions`"
    | Some ap
      when ap.Exec.network_enabled = None
           && ap.Exec.file_system_read = None
           && ap.Exec.file_system_write = None ->
        Error
          "`additional_permissions` must include at least one requested \
           permission in `network` or `file_system`"
    | Some _ -> Ok ()
  else if args.Exec.additional_permissions <> None then
    Error
      "`additional_permissions` requires `sandbox_permissions` set to \
       `with_additional_permissions`"
  else Ok ()

(* SandboxDenial::detect (sandboxing/src/violation.rs): non-zero
   exit plus a case-insensitive keyword, or seccomp SIGSYS
   (128+31) with no message. *)
let sandbox_denial (output : Exec.exec_output) =
  output.Exec.exit_code = Some 159
  ||
  (output.Exec.exit_code <> Some 0
   &&
   let hay = String.lowercase_ascii output.Exec.raw_output in
   List.exists
     (fun needle ->
       let n = String.length hay in
       let m = String.length needle in
       let rec find i =
         i + m <= n && (String.sub hay i m = needle || find (i + 1))
       in
       find 0)
     [ "operation not permitted"; "permission denied";
       "read-only file system"; "seccomp"; "sandbox"; "landlock";
       "failed to write file" ])

let exec_command_handler host manager ~record_output : Registry.handler =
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
                match validate_additional_permissions host args with
                | Error e -> Error e
                | Ok () ->
                let escalated =
                  match args.Exec.sandbox_permissions with
                  | Some
                      (Exec.Require_escalated
                      | Exec.With_additional_permissions) ->
                      true
                  | _ -> false
                in
                (* Only require_escalated bypasses the sandbox on
                   the first attempt (sandbox_override_for_first_
                   attempt); with_additional_permissions stays
                   sandboxed under a widened profile upstream --
                   the fixed sandbox_prefix cannot widen yet, so
                   it runs under the baseline sandbox (fail
                   closed, never the unsandboxed over-grant). *)
                let bypass_sandbox =
                  args.Exec.sandbox_permissions
                  = Some Exec.Require_escalated
                in
                let prefix = approval_prefix args in
                let sandbox_permissions_s =
                  match args.Exec.sandbox_permissions with
                  | Some Exec.Use_default -> "use_default"
                  | Some Exec.Require_escalated -> "require_escalated"
                  | Some Exec.With_additional_permissions ->
                      "with_additional_permissions"
                  | None -> "use_default"
                in
                let additional_permissions_s =
                  match args.Exec.additional_permissions with
                  | None -> ""
                  | Some ap ->
                      Printf.sprintf "network=%s;read=%s;write=%s"
                        (match ap.Exec.network_enabled with
                         | Some true -> "true"
                         | Some false -> "false"
                         | None -> "")
                        (String.concat ","
                           (Option.value ap.Exec.file_system_read
                              ~default:[]))
                        (String.concat ","
                           (Option.value ap.Exec.file_system_write
                              ~default:[]))
                in
                let approve ~escalated ~retry =
                  host.approve_exec ~cmd:args.Exec.cmd
                    ~cwd:
                      (Option.value args.Exec.workdir ~default:host.cwd)
                    ~tty:args.Exec.tty
                    ~sandbox_permissions:sandbox_permissions_s
                    ~additional_permissions:additional_permissions_s
                    ~escalated ~retry ~prefix
                in
                match approve ~escalated ~retry:false with
                | Error e -> Error e
                | Ok () -> (
                    (* First attempt under the sandbox (unless
                       require_escalated, which the approval above
                       covered); on a sandbox denial, ask approval
                       and retry unsandboxed only when the gate's
                       wants_no_sandbox_approval allows it --
                       otherwise the denial output stands
                       (orchestrator.rs retry-after-denial). *)
                    let run prefix_argv =
                      Exec.run_exec_command_with_prefix manager
                        ~cwd:host.cwd ~allow_login_shell:true
                        ~prefix:prefix_argv args
                    in
                    let result =
                      if bypass_sandbox || host.sandbox_prefix = [] then
                        run []
                      else
                        match run host.sandbox_prefix with
                        | Ok output when sandbox_denial output -> (
                            match approve ~escalated:true ~retry:true with
                            | Ok () -> run []
                            | Error _ -> Ok output)
                        | other -> other
                    in
                    match result with
                    | Error e -> Error (Exec.exec_command_failed_message e)
                    | Ok output ->
                        record_output output;
                        host.on_command args.Exec.cmd output.Exec.raw_output
                          output.Exec.exit_code;
                        Ok
                          {
                            Registry.text = Exec.response_text output;
                            success = Some (output.Exec.exit_code = Some 0);
                            content_items = None;
                          })))
        | _ -> Error Exec.exec_command_unsupported_payload_message);
  }

let write_stdin_handler manager ~record_output : Registry.handler =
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
                    record_output output;
                    Ok
                      {
                        Registry.text = Exec.response_text output;
                        success = Some (output.Exec.exit_code = Some 0);
                        content_items = None;
                      }))
        | _ -> Error Exec.write_stdin_unsupported_payload_message);
  }

(* apply_patch is a freeform (custom payload) tool; the runtime
   matches_kind gate must accept Custom and reject Function. *)
(* Patch target paths (both sides of a move) for the FS sandbox
   check; unparseable patches fall through to the apply error. *)
let patch_target_paths patch =
  match Patch.parse_patch patch with
  | Error _ -> []
  | Ok args ->
      List.concat_map
        (function
          | Patch.Add_file { path; _ } -> [ path ]
          | Patch.Delete_file { path } -> [ path ]
          | Patch.Update_file { path; move_path; _ } ->
              path :: Option.to_list move_path)
        args.Patch.hunks

let normalize_path path =
  let absolute =
    if Filename.is_relative path then Filename.concat (Sys.getcwd ()) path
    else path
  in
  let parts =
    List.fold_left
      (fun acc part ->
        match (part, acc) with
        | "", _ | ".", _ -> acc
        | "..", _ :: rest -> rest
        | "..", [] -> acc
        | _ -> part :: acc)
      [] (String.split_on_char '/' absolute)
  in
  "/" ^ String.concat "/" (List.rev parts)

(* Resolve symlinks on the longest existing ancestor (the
   target itself when it exists), keeping the non-existent tail
   lexical.  Upstream runs sandboxed patch attempts with
   follow_symlinks=false under a FileSystemSandboxContext, so a
   symlinked dir or file escaping the workspace -- or pointing
   into a protected metadata dir -- is a violation, not a
   writable path. *)
let resolve_existing_ancestor path =
  let rec go candidate tail =
    match Unix.realpath candidate with
    | resolved ->
        List.fold_left Filename.concat resolved tail |> normalize_path
    | exception Unix.Unix_error _ ->
        let parent = Filename.dirname candidate in
        if parent = candidate then normalize_path path
        else go parent (Filename.basename candidate :: tail)
  in
  go (normalize_path path) []

(* FileSystemSandboxContext write check (workspace-write):
   target must be under the workspace root and outside
   protected metadata dirs; read-only denies every write. *)
let patch_sandbox_violation host patch =
  match host.patch_write_policy with
  | `Unrestricted -> None
  | `Read_only -> (
      match patch_target_paths patch with
      | [] -> None
      | path :: _ -> Some path)
  | `Workspace_write ->
      let root = resolve_existing_ancestor host.cwd in
      let protected = [ ".git"; ".agents"; ".codex"; ".aws" ] in
      List.find_opt
        (fun path ->
          let resolved =
            resolve_existing_ancestor
              (if Filename.is_relative path then
                 Filename.concat host.cwd path
               else path)
          in
          let under_root =
            resolved = root
            || (String.length resolved > String.length root
                && String.sub resolved 0 (String.length root + 1)
                   = root ^ "/")
          in
          let in_protected =
            List.exists
              (fun name ->
                let dir = root ^ "/" ^ name in
                resolved = dir
                || (String.length resolved > String.length dir
                    && String.sub resolved 0 (String.length dir + 1)
                       = dir ^ "/"))
              protected
          in
          (not under_root) || in_protected)
        (patch_target_paths patch)

let apply_patch_handler host : Registry.handler =
  {
    Registry.tool_name = Spec.plain Patch.apply_patch_tool_name;
    spec = Patch.create_apply_patch_freeform_tool false;
    supports_parallel_tool_calls = false;
    handle =
      (fun payload ->
        match payload with
        | Registry.Custom_payload { input } -> (
            let apply ~escalated =
              (* runtimes/apply_patch.rs: follow_symlinks =
                 !attempt.is_escalated() -- only reject links
                 when an otherwise-required sandbox was
                 bypassed, so an escalated retry never writes
                 through a symlink leaf or ancestor *)
              let options : Patch.apply_patch_options =
                { Patch.follow_symlinks = not escalated }
              in
              let stdout, stderr, result =
                Patch.apply_patch_text_with_options input options
                  host.cwd
              in
              let result =
                match result with
                | Ok (affected, _delta) -> Ok affected
                | Error failure -> Error failure.Patch.error
              in
              match result with
              | Ok _ ->
                  Ok { Registry.text = stdout; success = Some true; content_items = None }
              | Error error ->
                  let text =
                    if stderr <> "" then stderr
                    else Patch.apply_error_to_string error ^ "\n"
                  in
                  Ok { Registry.text; success = Some false; content_items = None }
            in
            match patch_sandbox_violation host input with
            | Some path -> (
                (* Sandboxed attempt denied: retry only after an
                   escalated approval (orchestrator.rs). *)
                match host.approve_patch ~patch:input ~escalated:true with
                | Ok () -> apply ~escalated:true
                | Error _ ->
                    Ok
                      {
                        Registry.text =
                          Printf.sprintf
                            "apply_patch denied by sandbox: %s is \
                             outside the writable workspace (or in a \
                             protected directory); approval to write \
                             outside the sandbox was not granted\n"
                            path;
                        success = Some false;
                        content_items = None;
                      })
            | None -> (
                match host.approve_patch ~patch:input ~escalated:false with
                | Error e -> Error e
                | Ok () -> apply ~escalated:false))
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
                    Ok { Registry.text = message; success = Some true; content_items = None }))
        | _ -> Error "update_plan handler received unsupported payload");
  }

let view_image_handler host : Registry.handler =
  {
    Registry.tool_name = Spec.plain Extra.view_image_tool_name;
    spec =
      Extra.create_view_image_tool
        {
          Extra.can_request_original_image_detail =
            host.can_request_original_image_detail;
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
                            content_items = None;
                          })
                | _ ->
                    Error
                      "failed to parse function arguments: missing field `path`"))
        | _ -> Error Extra.view_image_unsupported_payload_message);
  }

(* request_user_input.rs: namespaced under message_user,
   unavailable outside the available modes, and a missing
   prompt surface cancels with the upstream wording. *)
let request_user_input_handler host ask : Registry.handler =
  {
    Registry.tool_name =
      Spec.namespaced Extra.message_user_namespace
        Extra.request_user_input_tool_name;
    spec =
      Extra.create_request_user_input_tool
        (Extra.request_user_input_tool_description
           host.request_user_input_available_modes);
    supports_parallel_tool_calls = false;
    handle =
      (fun payload ->
        match payload with
        | Registry.Function_payload { arguments } -> (
            if host.root_capabilities_restricted then
              Error
                "request_user_input can only be used by the root thread"
            else
            let mode =
              if host.in_plan_mode then Extra.Plan_mode else Extra.Default_mode
            in
            match
              Extra.request_user_input_unavailable_message mode
                host.request_user_input_available_modes
            with
            | Some message -> Error message
            | None ->
              match Codex_request_user_input.parse_tool_args arguments with
              | Error e -> Error e
              | Ok args -> (
                  match Extra.normalize_request_user_input_args args with
                  | Error e -> Error e
                  | Ok args ->
                      let args =
                        { args with
                          Extra.is_blocking = mode = Extra.Plan_mode }
                      in
                      (
                      match ask with
                      | None ->
                          Error
                            "request_user_input was cancelled before \
                             receiving a response"
                      | Some ask -> (
                          match ask args with
                          | Error e -> Error e
                          | Ok answers ->
                              Ok
                                {
                                  Registry.text = answers;
                                  success = Some true;
                                  content_items = None;
                                }))))
        | _ -> Error "request_user_input handler received unsupported payload");
  }

let request_permissions_handler _host ask : Registry.handler =
  {
    Registry.tool_name =
      Spec.namespaced Exec.permissions_namespace "request_permissions";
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
                    Ok { Registry.text = granted; success = Some true; content_items = None }))
        | _ -> Error Exec.request_permissions_unsupported_payload_message);
  }

(* ---- goal tools (ext/goal/src/tool.rs) ---- *)

let goal_now_ms () = int_of_float (Unix.gettimeofday () *. 1000.0)

(* Goal backend: in-memory store, or the live SQLite
   GoalStore when the host supplies a sqlite home.  The
   sqlite store opens lazily once per handler and is
   shared across the three goal tools via the host. *)
let goal_sqlite_store_cache :
    (string * (Goals_sqlite.store, string) result) option ref =
  ref None

let goal_backend host =
  match host.goal_sqlite_home with
  | None -> Ok None
  | Some home -> (
      match !goal_sqlite_store_cache with
      | Some (cached_home, result) when cached_home = home ->
          Result.map Option.some result
      | _ ->
          let result = Goals_sqlite.open_store ~sqlite_home:home () in
          goal_sqlite_store_cache := Some (home, result);
          Result.map Option.some result)

let goal_get host =
  match goal_backend host with
  | Error e -> Error e
  | Ok None ->
      Ok (Goals.get_thread_goal host.goal_store host.goal_thread_id)
  | Ok (Some store) ->
      Goals_sqlite.get_thread_goal store host.goal_thread_id

let goal_replace host ~objective ~token_budget =
  match goal_backend host with
  | Error e -> Error e
  | Ok None ->
      Ok
        (Goals.replace_thread_goal host.goal_store
           ~thread_id:host.goal_thread_id ~objective
           ~status:Goals.Active ~token_budget
           ~now_ms:(goal_now_ms ()))
  | Ok (Some store) ->
      Goals_sqlite.replace_thread_goal store
        ~thread_id:host.goal_thread_id ~objective
        ~status:Goals.Active ~token_budget ()

let goal_update_status host status =
  match goal_backend host with
  | Error e -> Error e
  | Ok None ->
      Ok
        (Goals.update_thread_goal host.goal_store
           host.goal_thread_id
           { Goals.empty_goal_update with status = Some status }
           ~now_ms:(goal_now_ms ()))
  | Ok (Some store) ->
      Goals_sqlite.update_thread_goal store host.goal_thread_id
        { Goals_sqlite.empty_goal_update with
          status = Some status }
        ()

let goal_handler host kind : Registry.handler =
  let name = Goals.goal_tool_name kind in
  let spec =
    match kind with
    | Goals.Get_goal -> Extra.create_get_goal_tool ()
    | Goals.Create_goal -> Extra.create_create_goal_tool ()
    | Goals.Update_goal -> Extra.create_update_goal_tool ()
  in
  {
    Registry.tool_name = Spec.namespaced Extra.goals_namespace name;
    spec;
    supports_parallel_tool_calls = (kind = Goals.Get_goal);
    handle =
      (fun payload ->
        match payload with
        | Registry.Function_payload { arguments } ->
            if host.goal_thread_id = "" then
              Error "Goal tools require a persistent thread."
            else
              let respond goal include_report =
                Ok
                  {
                    Registry.text =
                      Json.to_string
                        (Goals.goal_response_json ~include_report goal);
                    success = Some true;
                    content_items = None;
                  }
              in
              (match kind with
               | Goals.Get_goal -> (
                   match goal_get host with
                   | Error e -> Error e
                   | Ok goal -> respond goal false)
               | Goals.Create_goal -> (
                   match Json.of_string arguments with
                   | Error err ->
                       Error
                         (Printf.sprintf "failed to parse function arguments: %s"
                            err)
                   | Ok json -> (
                       let objective =
                         match Json.member "objective" json with
                         | Some (Json.String objective) ->
                             String.trim objective
                         | _ -> ""
                       in
                       let token_budget =
                         match Json.member "token_budget" json with
                         | Some (Json.Int budget) -> Some budget
                         | _ -> host.max_goal_token_budget
                       in
                       if objective = "" then
                         Error "goal objective must not be empty"
                       else if String.length objective > 4000 then
                         Error
                           "goal objective must be at most 4000 characters"
                       else if
                         match
                           Goals.validate_goal_budget
                             ?max_goal_token_budget:
                               host.max_goal_token_budget token_budget
                         with
                         | Error _ -> true
                         | Ok () -> false
                       then
                         Error
                           (match
                              Goals.validate_goal_budget
                                ?max_goal_token_budget:
                                  host.max_goal_token_budget
                                token_budget
                            with
                            | Error message -> message
                            | Ok () -> "")
                       else
                         match goal_get host with
                         | Error e -> Error e
                         | Ok (Some existing)
                           when existing.Goals.status <> Goals.Complete ->
                             Error
                               "cannot create a new goal because this \
                                thread has an unfinished goal; complete \
                                the existing goal first"
                         | Ok _ -> (
                             match
                               goal_replace host ~objective
                                 ~token_budget
                             with
                             | Error e -> Error e
                             | Ok goal -> respond (Some goal) false)))
               | Goals.Update_goal -> (
                   match Json.of_string arguments with
                   | Error err ->
                       Error
                         (Printf.sprintf "failed to parse function arguments: %s"
                            err)
                   | Ok json -> (
                       let status =
                         match Json.member "status" json with
                         | Some (Json.String status) ->
                             Goals.goal_status_of_string status
                         | _ -> Error "missing status"
                       in
                       match status with
                       | Error err -> Error err
                       | Ok status
                         when not
                                (List.mem status
                                   [ Goals.Complete; Goals.Blocked; Goals.Paused ])
                         ->
                             Error
                               "update_goal can only mark the existing goal \
                                complete, blocked, or paused at the user's \
                                explicit request; resume, budget-limited, \
                                and usage-limited status changes are \
                                controlled by the user or system"
                       | Ok status -> (
                           match goal_update_status host status with
                           | Error e -> Error e
                           | Ok None ->
                               Error
                                 "cannot update goal because this thread \
                                  has no goal"
                           | Ok (Some goal) ->
                               respond (Some goal) (status = Goals.Complete)))))
        | _ -> Error (name ^ " handler received unsupported payload"));
  }

(* ---- MCP catalogue + dispatch wiring ---- *)

type mcp_transport =
  | Stdio_transport of Stdio.client
  | Http_transport of Http.client

type connected_server = {
  input : mcp_server_input;
  transport : mcp_transport;
  tool_timeout_secs : int;
}

(* Unified transport surface: (result, error text * RPC code) *)
let transport_request connected ~method_ ~params =
  match connected.transport with
  | Stdio_transport client -> (
      match
        Stdio.request client ~method_ ~params
          ~timeout_secs:connected.tool_timeout_secs
      with
      | Ok result -> Ok result
      | Error error ->
          let code =
            match error with
            | Stdio.Protocol_error { code; _ } -> Some code
            | _ -> None
          in
          Error (Stdio.error_to_string error, code))
  | Http_transport client -> (
      match
        Http.request client ~method_ ~params
          ~timeout_secs:connected.tool_timeout_secs
      with
      | Ok result -> Ok result
      | Error error ->
          let code =
            match error with
            | Http.Protocol_error { code; _ } -> Some code
            | _ -> None
          in
          Error (Http.error_to_string error, code))

let transport_call_tool connected ~name ~arguments ?meta () =
  match connected.transport with
  | Stdio_transport client -> (
      match
        Stdio.call_tool client ~name ~arguments ?meta
          ~timeout_secs:connected.tool_timeout_secs ()
      with
      | Ok result -> Ok result
      | Error error ->
          let code =
            match error with
            | Stdio.Protocol_error { code; _ } -> Some code
            | _ -> None
          in
          Error (Stdio.error_to_string error, code))
  | Http_transport client -> (
      match
        Http.call_tool client ~name ~arguments ?meta
          ~timeout_secs:connected.tool_timeout_secs ()
      with
      | Ok result -> Ok result
      | Error error ->
          let code =
            match error with
            | Http.Protocol_error { code; _ } -> Some code
            | _ -> None
          in
          Error (Http.error_to_string error, code))

let transport_terminate connected =
  match connected.transport with
  | Stdio_transport client -> Stdio.terminate client
  | Http_transport client -> Http.terminate client

type assembly = {
  registry : Registry.registry;
  manager : Exec.manager;
  servers : connected_server list;
  startup_errors : (string * string) list;
  hosted_specs : Spec.tool_spec list;
  pending_mcp_call : (string * string) ref;
  (* function-call item id for the in-flight dispatch
     (ToolCallOrigin.item_id upstream); set through
     dispatch_model_call_with_item_id so the model_call
     record shape root literals construct stays stable *)
  pending_item_id : string ref;
  (* completed exec outputs by call id, for PostToolUse
     payload construction at dispatch *)
  exec_outputs : (string, Exec.exec_output) Hashtbl.t;
  host_cwd : string;
  pre_tool_use_hook :
    (tool_name:string ->
    hook_name:string ->
    input:Json.t ->
    cwd:string option ->
    pre_tool_use_hook_outcome)
    option;
  post_tool_use_hook :
    (post_tool_use_hook_payload -> post_tool_use_hook_outcome) option;
  mcp_call_meta :
    server:string ->
    tool:string ->
    call_id:string ->
    item_id:string ->
    Json.t option;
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

let mcp_dispatch_host host connected annotations approval_mode
    ~pending_call : Dispatch.host =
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
        let call_id, item_id = !pending_call in
        let meta =
          host.mcp_call_meta ~server:invocation.Dispatch.server
            ~tool:invocation.Dispatch.tool ~call_id ~item_id
        in
        match
          transport_call_tool connected ~name:invocation.Dispatch.tool
            ~arguments ?meta ()
        with
        | Ok result -> Ok result
        | Error (message, code) -> Error (`Transport (message, code)));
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
    original_image_detail_supported =
      host.can_request_original_image_detail;
    truncation_policy = host.mcp_truncation_policy;
    now_seconds = Unix.gettimeofday;
  }

(* Resource tools over the connected stdio clients
   (handlers/mcp_resource.rs via Codex_mcp_dispatch). *)
let resource_host ~truncation_policy ~orchestrator_mcp_enabled
    connected_servers : Dispatch.resource_host =
  let client_for registration =
    List.find_opt
      (fun connected -> connected.input.name = registration.Dispatch.server_name)
      connected_servers
  in
  let request connected ~method_ ~params =
    match transport_request connected ~method_ ~params with
    | Ok result -> Ok result
    | Error (message, _) -> Error message
  in
  let cursor_params cursor =
    match cursor with
    | None -> Json.Object []
    | Some cursor -> Json.Object [ ("cursor", Json.String cursor) ]
  in
  (* list_all_resources / list_all_resource_templates: only
     servers the model may access (codex_apps is excluded
     unless orchestrator.mcp.enabled), payload sorted by
     McpServerKey via from_all_servers.  Deferred (not yet
     started) servers have no assembly catalog yet, so
     deferred_servers stays empty here -- registered gap. *)
  let list_all ~method_ ~field ~cursor:_ =
    let rec collect connected cursor acc =
      match request connected ~method_ ~params:(cursor_params cursor) with
      | Error _ -> List.rev acc
      | Ok result ->
          let items =
            match Json.member field result with
            | Some (Json.Array items) -> items
            | _ -> []
          in
          let acc = List.rev_append items acc in
          (match Json.member "nextCursor" result with
           | Some (Json.String next) when next <> "" ->
               collect connected (Some next) acc
           | _ -> List.rev acc)
    in
    let by_server =
      connected_servers
      |> List.filter (fun connected ->
             Dispatch.model_can_access_mcp_server ~orchestrator_mcp_enabled
               connected.input.name)
      |> List.map (fun connected ->
             ( Resource_payload.unscoped connected.input.name,
               collect connected None [] ))
    in
    let listing =
      { Resource_payload.by_server; deferred_servers = [] }
    in
    Ok
      (if field = "resources" then
         Resource_payload.list_resources_payload_from_all_servers listing
           Resource_payload.Legacy
       else
         Resource_payload.list_resource_templates_payload_from_all_servers
           listing Resource_payload.Legacy)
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
            let next_cursor =
              match Json.member "nextCursor" result with
              | Some (Json.String next) -> Some next
              | _ -> None
            in
            let key = Dispatch.payload_key registration in
            Ok
              (if field = "resources" then
                 Resource_payload.list_resources_payload_from_single_server
                   key ~resources:items ~next_cursor Resource_payload.Legacy
               else
                 Resource_payload
                 .list_resource_templates_payload_from_single_server key
                   ~templates:items ~next_cursor Resource_payload.Legacy))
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
    truncation_policy;
  }

let register_mcp_resource_tools registry ~truncation_policy connected_servers =
  (* orchestrator.mcp.enabled has no host supply yet; false
     is the fail-closed default (codex_apps excluded) *)
  let host =
    resource_host ~truncation_policy ~orchestrator_mcp_enabled:false
      connected_servers
  in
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

let unavailable_multi_agent_host : Multi_agent_handlers.host =
  let unavailable _ =
    Error (Multi_agents.Unsupported_operation "thread manager dropped")
  in
  {
    sender_thread_id = "";
    session_depth = 0;
    agent_max_depth = 1;
    selected_environment_count = 1;
    prepare_spawn =
      (fun ~role_name:_ ~model:_ ~reasoning_effort:_ ~service_tier:_
           ~fork_context:_ -> Ok None);
    spawn =
      (fun ~input_items:_ ~role_name:_ ~fork_context:_ ->
        unavailable ());
    get_agent_metadata = (fun _ -> None);
    owned_live_thread = unavailable;
    ensure_agent_in_session = unavailable;
    ensure_v2_agent_loaded = unavailable;
    interrupt_thread = unavailable;
    send_input =
      (fun ~target:_ ~input_items:_ -> unavailable ());
    agent_status = (fun _ -> Multi_agent_handlers.Not_found);
    wait_final =
      (fun ~targets:_ ~timeout_ms:_ ->
        Error
          (Registry.Respond_to_model "collab manager unavailable"));
    resolve_owner_session = unavailable;
    session_id = "";
    close_agent = unavailable;
    close_unloaded_agent = unavailable;
    resume_agent = unavailable;
    emit_started = (fun _ -> ());
    emit_completed = (fun _ -> ());
  }

(* hosted_spec.rs create_web_search_tool *)
let hosted_web_search_spec host =
  match host.web_search_mode with
  | None | Some `Disabled -> None
  | Some mode ->
      let external_web_access, indexed_web_access =
        match mode with
        | `Cached -> (false, None)
        | `Indexed -> (true, Some true)
        | `Live -> (true, None)
        | `Disabled -> assert false
      in
      Some
        (Spec.Web_search
           {
             external_web_access = Some external_web_access;
             indexed_web_access;
             filters = host.web_search_filters;
             user_location = host.web_search_user_location;
             search_context_size = host.web_search_context_size;
             search_content_types =
               (if host.web_search_text_and_image then
                  Some [ "text"; "image" ]
                else None);
           })

let unavailable_v2_message_host : Multi_agent_handlers.v2_host =
  let unavailable =
    Error (Registry.Respond_to_model "collab manager unavailable")
  in
  {
    resolve_agent_target = (fun _ -> unavailable);
    send_message =
      (fun ~target:_ ~message:_ ~mode:_ ->
        Error (Multi_agents.Unsupported_operation "thread manager dropped"));
    emit_activity = (fun ~agent_thread_id:_ ~agent_path:_ -> ());
    wait_activity = (fun ~timeout_ms:_ -> `Timed_out);
    list_agents = (fun ~path_prefix:_ -> []);
    interrupt_agent =
      (fun _ ->
        Error (Multi_agents.Unsupported_operation "thread manager dropped"));
  }

let unavailable_v2_spawn_host : Multi_agent_handlers.v2_spawn_host =
  {
    expose_spawn_environment_ids = false;
    hide_spawn_agent_metadata = false;
    spawn_v2 =
      (fun ~task_name:_ ~message:_ ~fork_mode:_ ~agent_type:_ ~model:_
           ~reasoning_effort:_ ~service_tier:_ ~environment_ids:_ ->
        Error "collab manager unavailable");
  }

let build host =
  let registry = Registry.create_registry () in
  let manager = Exec.create_manager () in
  let exec_outputs = Hashtbl.create 16 in
  if host.shell_enabled then begin
    (* runtimes so the completed exec_output is recorded
       under the invocation call id for the PostToolUse
       payload; a fresh handler per invocation keeps the
       recording exact under parallel calls *)
    let exec_runtime =
      Registry.make_runtime
        ~handle_invocation:(fun invocation ->
          let handler =
            exec_command_handler host manager
              ~record_output:(fun output ->
                Hashtbl.replace exec_outputs invocation.Registry.call_id
                  output)
          in
          match handler.Registry.handle invocation.Registry.payload with
          | Ok output -> Ok output
          | Error message ->
              Error (Registry.function_call_error_of_string message))
        (exec_command_handler host manager ~record_output:(fun _ -> ()))
    in
    Registry.register_runtime_trusted registry exec_runtime;
    if host.unified_exec && not host.one_shot_exec then begin
      let write_stdin_runtime =
        Registry.make_runtime
          (* write_stdin.rs: no second PreToolUse for transport
             into an existing exec session; PostToolUse still
             emits the original command's Bash payload. *)
          ~pre_tool_use_payload_override:(fun _ -> None)
          ~handle_invocation:(fun invocation ->
            let handler =
              write_stdin_handler manager
                ~record_output:(fun output ->
                  Hashtbl.replace exec_outputs invocation.Registry.call_id
                    output)
            in
            match handler.Registry.handle invocation.Registry.payload with
            | Ok output -> Ok output
            | Error message ->
                Error (Registry.function_call_error_of_string message))
          (write_stdin_handler manager ~record_output:(fun _ -> ()))
      in
      Registry.register_runtime_trusted registry write_stdin_runtime
    end
  end;
  (* connect MCP servers (stdio command or streamable-HTTP
     url), catalogue tools across all servers before
     normalizing names (collision hashing is catalogue-wide
     upstream) *)
  let startup_errors = ref [] in
  let connected = ref [] in
  let catalogue = ref [] in
  List.iter
    (fun server ->
      if server.enabled then
        let startup_timeout_secs =
          Option.value server.startup_timeout_secs
            ~default:Codex_mcp_rmcp.default_startup_timeout_secs
        in
        let tool_timeout_secs =
          Option.value server.tool_timeout_secs
            ~default:Codex_mcp_rmcp.default_tool_timeout_secs
        in
        let connect_result =
          match (server.program, server.url) with
          | Some program, _ -> (
              let config =
                Stdio.server_config ~program ~args:server.args ?env:server.env
                  ~env_var_names:server.env_var_names ?cwd:server.cwd ()
              in
              match
                Stdio.connect ~startup_timeout_secs
                  ~client_version:host.client_version
                  ~on_notification:(host.on_mcp_notification server.name)
                  ~on_server_request:(host.on_mcp_server_request server.name)
                  ~on_stderr_line:(host.on_mcp_stderr_line server.name)
                  config
              with
              | Ok client -> Ok (Stdio_transport client)
              | Error error -> Error (Stdio.error_to_string error))
          | None, Some url -> (
              let config =
                Http.server_config ~url ~http_headers:server.http_headers
                  ~env_http_headers:server.env_http_headers
                  ?bearer_token_env_var:server.bearer_token_env_var ()
              in
              match
                Http.connect ~startup_timeout_secs
                  ~client_version:host.client_version
                  ~on_notification:(host.on_mcp_notification server.name)
                  ~on_server_request:(host.on_mcp_server_request server.name)
                  config
              with
              | Ok client -> Ok (Http_transport client)
              | Error error -> Error (Http.error_to_string error))
          | None, None ->
              Error "MCP server has neither command nor url"
        in
        match connect_result with
        | Error message ->
            startup_errors := (server.name, message) :: !startup_errors
        | Ok transport -> (
            let entry = { input = server; transport; tool_timeout_secs } in
            let list_result =
              match transport with
              | Stdio_transport client -> (
                  match
                    Stdio.list_tools client ~timeout_secs:tool_timeout_secs ()
                  with
                  | Ok entries -> Ok entries
                  | Error error -> Error (Stdio.error_to_string error))
              | Http_transport client -> (
                  match
                    Http.list_tools client ~timeout_secs:tool_timeout_secs ()
                  with
                  | Ok entries -> Ok entries
                  | Error error -> Error (Http.error_to_string error))
            in
            match list_result with
            | Error message ->
                transport_terminate entry;
                startup_errors := (server.name, message) :: !startup_errors
            | Ok entries ->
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
  (* spec_plan.rs registration order: shell, MCP resources,
     core utility, collaboration, then MCP tools, then
     extension tools (goals), tool_search last *)
  if connected <> [] then
    register_mcp_resource_tools registry
      ~truncation_policy:host.mcp_truncation_policy connected;
  if host.update_plan_enabled then
    Registry.register_trusted registry (update_plan_handler host);
  if host.request_user_input_enabled then
    Registry.register_trusted registry
      (request_user_input_handler host host.request_user_input);
  (match (host.request_permissions_enabled, host.request_permissions) with
   | true, Some ask ->
       Registry.register_trusted registry (request_permissions_handler host ask)
   | _ -> ());
  if host.apply_patch_enabled then
    Registry.register_runtime_trusted registry (apply_patch_runtime host);
  if host.view_image_enabled then
    Registry.register_trusted registry (view_image_handler host);
  if host.multi_agent_enabled then begin
    if Multi_agents.multi_agent_version_uses_v2_runtime
         host.multi_agent_version
    then
      List.iter
        (Registry.register_runtime_trusted registry)
        (Multi_agent_handlers.v2_registry_handlers
           ~message_host:
             (Option.value host.multi_agent_v2_message_host
                ~default:unavailable_v2_message_host)
           ~spawn_host:
             (Option.value host.multi_agent_v2_spawn_host
                ~default:unavailable_v2_spawn_host)
           ~spawn_options:host.multi_agent_spawn_options
           ~wait_options:host.multi_agent_wait_options)
    else if host.multi_agent_version <> Multi_agents.Disabled then begin
      let multi_host =
        Option.value host.multi_agent_host
          ~default:unavailable_multi_agent_host
      in
      List.iter
        (Registry.register_trusted registry)
        (Multi_agent_handlers.v1_registry_handlers multi_host
           ~call_id:"" ~spawn_options:host.multi_agent_spawn_options
           ~wait_options:host.multi_agent_wait_options)
    end
  end;
  let pending_mcp_call = ref ("", "") in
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
          (mcp_dispatch_host host entry annotations approval_mode
             ~pending_call:pending_mcp_call)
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
  if host.goals_enabled then
    List.iter
      (fun kind -> Registry.register_trusted registry (goal_handler host kind))
      [ Goals.Get_goal; Goals.Create_goal; Goals.Update_goal ];
  if host.defer_mcp_tools && paired <> [] then
    Registry.register_tool_search registry
      ~source_listing:Extra.Include;
  let closed = ref false in
  {
    registry;
    manager;
    servers = connected;
    startup_errors = List.rev !startup_errors;
    hosted_specs =
      (match hosted_web_search_spec host with
       | Some spec -> [ spec ]
       | None -> []);
    pending_mcp_call;
    pending_item_id = ref "";
    exec_outputs;
    host_cwd = host.cwd;
    pre_tool_use_hook = host.pre_tool_use_hook;
    post_tool_use_hook = host.post_tool_use_hook;
    mcp_call_meta = host.mcp_call_meta;
    close =
      (fun () ->
        if not !closed then begin
          closed := true;
          List.iter
            (fun entry -> transport_terminate entry)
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
       (merge_into_namespaces specs mcp_namespaces
        @ assembly.hosted_specs))

let tool_names assembly =
  List.map Spec.tool_name_to_string (Registry.tool_names assembly.registry)

(* Resolve a model-supplied name to a registered tool,
   router.rs build_tool_call: the (namespace, name) pair with
   the default namespace filled in, plus the alternate-
   namespace retry for request tools (message_user /
   permissions) and MCP resource tools (mcp_utils) when the
   primary name is unregistered and the alternate is trusted.
   Flat mcp__server__tool names are NOT resolved (oracle
   probe 2026-12-24: "unsupported call: mcp__mock__echo";
   the previous flat/bare acceptance was over-permissive). *)
let request_tool_namespace = function
  | "request_user_input" | "request_user_input_async"
  | "send_message_to_user_async" ->
      Some Extra.message_user_namespace
  | "request_permissions" -> Some Exec.permissions_namespace
  | _ -> None

let mcp_resource_tool_namespace = function
  | "list_mcp_resources" | "list_mcp_resource_templates" | "read_mcp_resource"
    ->
      Some "mcp_utils"
  | _ -> None

let resolve_tool_name registry ~namespace ~name =
  let registered tool_name =
    Registry.registered_tool registry
      (Spec.with_default_namespace tool_name)
    <> None
  in
  let primary =
    Spec.with_default_namespace
      (match namespace with
       | Some namespace -> Spec.namespaced namespace name
       | None -> Spec.plain name)
  in
  if registered primary then Some primary
  else
    let alternate =
      if Spec.is_default_namespace primary then
        match
          match request_tool_namespace name with
          | Some namespace -> Some namespace
          | None -> mcp_resource_tool_namespace name
        with
        | Some namespace -> Some (Spec.namespaced namespace name)
        | None -> None
      else
        match mcp_resource_tool_namespace name with
        | Some resource_namespace
          when primary.Spec.namespace = Some resource_namespace ->
            Some (Spec.with_default_namespace (Spec.plain name))
        | _ -> None
    in
    match alternate with
    | Some alternate
      when (match
              Registry.registered_tool registry
                (Spec.with_default_namespace alternate)
            with
            | Some runtime -> runtime.Registry.is_trusted
            | None -> false) ->
        Some alternate
    | _ -> None

type model_call = {
  call_id : string;
  namespace : string option;
  name : string;
  arguments : string;
  custom_input : string option;
}

let model_call ~name ~arguments =
  {
    call_id = "";
    namespace = None;
    name;
    arguments;
    custom_input = None;
  }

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

(* Dispatch hooks from the host hook engine: PreToolUse
   runs before the handler with the handler's payload
   (exec_command: bash name, {command} input, resolved hook
   cwd; write_stdin has no pre payload), a block stops the
   call before execution, and an updated input rewrites
   only the cmd argument (with_updated_hook_input).
   PostToolUse receives the completed exec payload; a block
   rejects the result, not the completed execution. *)
let dispatch_hooks_of_assembly assembly : Registry.dispatch_hooks =
  let pre_tool_use (invocation : Registry.invocation) =
    match assembly.pre_tool_use_hook with
    | None -> Registry.Pre_continue None
    | Some hook -> (
        let tool_name = invocation.Registry.tool_name.Spec.name in
        match invocation.Registry.payload with
        | Registry.Function_payload { arguments }
          when tool_name = "exec_command" -> (
            match Exec.exec_pre_tool_use_payload arguments with
            | None -> Registry.Pre_continue None
            | Some (hook_name, input) ->
                let cwd =
                  match
                    Exec.exec_pre_tool_use_cwd
                      ~environments:
                        [
                          {
                            Exec.environment_id = "";
                            environment_cwd_uri =
                              "file://" ^ assembly.host_cwd;
                            environment_is_remote = false;
                          };
                        ]
                      arguments
                  with
                  | Ok cwd -> cwd
                  | Error _ -> None
                in
                match hook ~tool_name ~hook_name ~input ~cwd with
                | Hook_blocked message -> Registry.Pre_blocked message
                | Hook_continue None -> Registry.Pre_continue None
                | Hook_continue (Some updated) -> (
                    match Json.member "command" updated with
                    | Some (Json.String command) -> (
                        match Json.of_string arguments with
                        | Ok (Json.Object fields) ->
                            let fields =
                              ("cmd", Json.String command)
                              :: List.filter
                                   (fun (name, _) -> name <> "cmd")
                                   fields
                            in
                            Registry.Pre_continue
                              (Some
                                 (Registry.Function_payload
                                    {
                                      arguments =
                                        Json.to_string
                                          (Json.Object fields);
                                    }))
                        | _ ->
                            Registry.Pre_failed
                              (Registry.Respond_to_model
                                 "exec_command arguments must be an \
                                  object"))
                    | _ ->
                        Registry.Pre_failed
                          (Registry.Respond_to_model
                             "hook returned updatedInput without \
                              string field `command`")))
        | _ -> (
            (* Default function-tool PreToolUse (registry.rs):
               every non-exec function tool exposes its hook
               payload; a block stops the call and an updated
               input rewrites the arguments.  MCP runtimes keep
               their own mcp__ hook path in the dispatch layer,
               and payload overrides (write_stdin) win. *)
            match
              Registry.registered_tool assembly.registry
                invocation.Registry.tool_name
            with
            | Some runtime when runtime.Registry.mcp_server_name = None -> (
                match Registry.pre_tool_use_payload runtime invocation with
                | None -> Registry.Pre_continue None
                | Some payload -> (
                    match
                      hook ~tool_name
                        ~hook_name:payload.Registry.pre_tool_name.hook_name
                        ~input:payload.Registry.pre_tool_input ~cwd:None
                    with
                    | Hook_blocked message -> Registry.Pre_blocked message
                    | Hook_continue None -> Registry.Pre_continue None
                    | Hook_continue (Some updated) -> (
                        match
                          Registry.with_updated_hook_input invocation
                            Registry.Environments_all updated
                        with
                        | Ok payload ->
                            Registry.Pre_continue (Some payload)
                        | Error err -> Registry.Pre_failed err)))
            | _ -> Registry.Pre_continue None))
  in
  let post_tool_use (invocation : Registry.invocation) _output =
    match assembly.post_tool_use_hook with
    | None -> Ok None
    | Some hook -> (
        match
          Hashtbl.find_opt assembly.exec_outputs
            invocation.Registry.call_id
        with
        | None -> (
            (* Default function-tool PostToolUse (registry.rs):
               successful function results only; the root hook
               runner owns matcher selection, so presence of the
               runner is the match seam here.  MCP runtimes keep
               their own hook path. *)
            match
              Registry.registered_tool assembly.registry
                invocation.Registry.tool_name
            with
            | Some runtime when runtime.Registry.mcp_server_name = None -> (
                match
                  Registry.post_tool_use_payload
                    ~has_post_tool_use_match:(fun _ -> true)
                    runtime invocation _output
                with
                | None -> Ok None
                | Some payload -> (
                    match
                      hook
                        {
                          hook_cwd = payload.Registry.post_tool_cwd;
                          hook_tool_name =
                            payload.Registry.post_tool_name.hook_name;
                          hook_tool_use_id =
                            payload.Registry.post_tool_use_id;
                          hook_parent_tool_use_id =
                            payload.Registry.post_parent_tool_use_id;
                          hook_input = payload.Registry.post_tool_input;
                          hook_response =
                            payload.Registry.post_tool_response;
                        }
                    with
                    | Hook_post_continue -> Ok None
                    | Hook_post_blocked feedback ->
                        Ok
                          (Some
                             {
                               Registry.should_block = true;
                               feedback_message = feedback;
                               additional_contexts = [];
                             })))
            | _ -> Ok None)
        | Some exec_output -> (
            Hashtbl.remove assembly.exec_outputs
              invocation.Registry.call_id;
            match
              Exec.exec_post_tool_use_payload
                ~call_id:invocation.Registry.call_id exec_output
            with
            | None -> Ok None
            | Some payload -> (
                match
                  hook
                    {
                      hook_cwd = payload.Exec.post_tool_cwd;
                      hook_tool_name = payload.Exec.post_tool_name;
                      hook_tool_use_id = payload.Exec.post_tool_use_id;
                      hook_parent_tool_use_id =
                        payload.Exec.post_parent_tool_use_id;
                      hook_input = payload.Exec.post_tool_input;
                      hook_response = payload.Exec.post_tool_response;
                    }
                with
                | Hook_post_continue -> Ok None
                | Hook_post_blocked feedback ->
                    Ok
                      (Some
                         {
                           Registry.should_block = true;
                           feedback_message = feedback;
                           additional_contexts = [];
                         }))))
  in
  {
    Registry.default_dispatch_hooks with
    Registry.pre_tool_use;
    post_tool_use;
  }

let dispatch_model_call_result assembly call =
  assembly.pending_mcp_call :=
    (call.call_id, !(assembly.pending_item_id));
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
           (match call.custom_input with
            | Some input -> Registry.Custom_payload { input }
            | None ->
                Registry.Function_payload { arguments = call.arguments })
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
           (dispatch_hooks_of_assembly assembly) invocation
       with
       | Ok result -> Ok result.Registry.output
       | Error err -> Error (Registry.function_call_error_to_string err))

(* Root-shaped dispatch: output text, error text on failure
   (the shape Codex_turn.run_tool consumes today). *)
let dispatch_model_call assembly call =
  match dispatch_model_call_result assembly call with
  | Ok output -> output.Registry.text
  | Error message -> message

(* function_call_output.output value: content-item array
   for MCP items bodies, plain string otherwise.  Root
   must emit this (not dispatch_model_call text) for the
   MCP content-items shape to reach the model. *)
let dispatch_model_call_output_json assembly call =
  match dispatch_model_call_result assembly call with
  | Ok output -> (
      match output.Registry.content_items with
      | Some items -> Json.Array items
      | None -> Json.String output.Registry.text)
  | Error message -> Json.String message

(* Dispatch with the originating function-call item id
   (ToolCallOrigin upstream): the item id reaches
   mcp_call_meta for this call only and is restored
   afterwards, including on exception.  Root supplies
   the Responses item id here; the plain dispatch entry
   points above keep item_id empty. *)
let with_item_id assembly item_id run =
  let previous = !(assembly.pending_item_id) in
  assembly.pending_item_id := item_id;
  Fun.protect
    ~finally:(fun () -> assembly.pending_item_id := previous)
    run

let dispatch_model_call_with_item_id assembly ~item_id call =
  with_item_id assembly item_id (fun () ->
      dispatch_model_call assembly call)

let dispatch_model_call_output_json_with_item_id assembly ~item_id
    call =
  with_item_id assembly item_id (fun () ->
      dispatch_model_call_output_json assembly call)

let dispatch_model_call_result_with_item_id assembly ~item_id call =
  with_item_id assembly item_id (fun () ->
      dispatch_model_call_result assembly call)
