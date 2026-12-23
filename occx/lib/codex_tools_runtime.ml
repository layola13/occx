(* Vertical-slice step 3: one read-only tool end to end.
   exec_command registered in the transcribed tool registry and
   gated by the stage-1 hybrid permission gate
   (Codex_permission: opencode popup interaction, codex overlay
   wording/keys).  Stage-1 user decision: sandbox execution
   layer deferred, commands run directly; known deviation
   registered in CONTRACT.md/P0.md.  Output rendering is
   Codex_exec.response_text (Chunk ID / Wall time / exit code /
   Original token count header, upstream wording).
   Sandbox (bwrap/seccomp) execution, tty/PTY sessions,
   write_stdin, apply_patch and execpolicy amendment persistence
   semantics are transcribed in the sandbox/tools tracks
   (semantic rounds 1-4, sandbox 1:1); wiring them into this
   runtime is post-transcription integration, deferred under
   the 12h hard rule. *)

module Cfg = Codex_config.Codex_config_toml_types
module Exec = Codex_tools.Codex_exec
module Registry = Codex_tools.Codex_registry
module Spec = Codex_tools.Codex_tool_spec
module Permission = Codex_permission

type context = {
  cwd : string;
  config : Cfg.config_toml;
  manager : Exec.manager;
  permission : Permission.session;
  (* observation hook: (command, aggregated_output, exit_code) *)
  on_command : string -> string -> int option -> unit;
}

let exec_command_handler ctx : Registry.handler =
  {
    Registry.tool_name = Spec.plain "exec_command";
    spec =
      Exec.create_exec_command_tool Exec.default_exec_command_options
        Exec.Direct;
    supports_parallel_tool_calls = true;
    handle =
      (fun payload ->
        match payload with
        | Registry.Function_payload { arguments } -> (
            match Exec.parse_exec_command_args arguments with
            | Error e -> Error e
            | Ok args -> (
                let approval =
                  Option.value ctx.config.approval_policy
                    ~default:Cfg.On_request
                in
                let escalated =
                  match args.sandbox_permissions with
                  | Some
                      (Exec.Require_escalated
                      | Exec.With_additional_permissions) ->
                      true
                  | _ -> false
                in
                let prefix =
                  match args.prefix_rule with
                  | Some p when p <> [] -> p
                  | _ -> (
                      match Permission.split_words args.cmd with
                      | w :: _ -> [ w ]
                      | [] -> [ args.cmd ])
                in
                match
                  Permission.gate ctx.permission ~approval
                    ~cmd:args.cmd ~escalated ~prefix
                with
                | Error e -> Error e
                | Ok () -> (
                    match
                      Exec.run_exec_command ctx.manager ~cwd:ctx.cwd
                        ~allow_login_shell:true args
                    with
                    | Error e -> Error (Exec.exec_error_to_string e)
                    | Ok output ->
                        ctx.on_command args.cmd output.raw_output
                          output.exit_code;
                        Ok
                          {
                            Registry.text = Exec.response_text output;
                            success = Some (output.exit_code = Some 0);
                          })))
        | _ ->
            Error
              (Registry.unsupported_tool_call_message payload
                 (Spec.plain "exec_command")));
  }

let create_registry ctx =
  let registry = Registry.create_registry () in
  Registry.register_trusted registry (exec_command_handler ctx);
  registry

(* Responses tools array JSON (provider JSON type; converted via
   string because each track library carries its own JSON copy). *)
let tools_json registry =
  let text =
    Codex_tools.Codex_json.to_string
      (Spec.create_tools_json_for_responses_api (Registry.specs registry))
  in
  match Codex_provider.Codex_json.of_string text with
  | Ok j -> Some j
  | Error _ -> None

let dispatch registry (call : Codex_turn.tool_call) =
  match
    Registry.dispatch registry (Spec.plain call.name)
      (Registry.Function_payload { arguments = call.arguments })
  with
  | Ok output -> output.Registry.text
  | Error e -> e
