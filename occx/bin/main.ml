(* occx entry point, vertical slice step 1 (CONTRACT.md section 8):
   bin/main wired to the clap-behaviour CLI parse layer
   (occx/lib/cli) and the layered config loader (occx/lib/config).

   Behaviour now real:
   - --help / -h / help <cmd...> rendered from the transcribed spec
     tables; --version; clap-shaped parse errors on stderr, exit 2.
     An unrecognised first word is the interactive PROMPT, matching
     upstream (positional fallback), not an unknown-subcommand error.
   - `completion [shell]` generates bash/zsh/fish scripts from the
     spec tables (all five shells generated).
   - Every other parsed command resolves CODEX_HOME (fatal on a bad
     path, upstream wording) and loads the layered config
     (packaged defaults -> system -> user -> profile-v2 -> project
     -> session flags incl. -c overrides, --profile, --strict-config,
     exec --ignore-user-config) before dispatch; config errors are
     fatal, loader warnings go to stderr.

   Still STUB: actual execution of every command (interactive TUI,
   exec turn, login, app-server, ...).  Dispatch says so explicitly
   and exits 1; nothing here pretends to be a working Codex yet.
   Next vertical-slice steps: sqrequest streaming round, one
   read-only tool, rollout persistence, TUI minimal loop. *)

open Occx_lib

module Cli = Codex_integration.Cli_parse
module Clap = Cli.Clap
module Loader = Codex_integration.Config_loader
module Toml = Codex_integration.Config_toml

let fatal msg =
  prerr_endline msg;
  exit 1

(* Session-flag overrides mapped from dedicated CLI flags, mirroring
   upstream session config overrides (-m/--model, -s/--sandbox). *)
let session_overrides (m : Clap.matches) =
  let opt id key =
    match Clap.get_one m id with
    | Some v -> [ (key, Toml.String v) ]
    | None -> []
  in
  opt "model" "model" @ opt "sandbox_mode" "sandbox_mode"

let load_config (m : Clap.matches) =
  let home =
    match Codex_home.find_codex_home () with
    | Ok home -> home
    | Error err -> fatal err
  in
  let cwd =
    match Clap.get_one m "cwd" with
    | Some dir -> dir
    | None -> Sys.getcwd ()
  in
  let options =
    {
      (Loader.default_options ~codex_home:home) with
      cwd = Some cwd;
      profile = Clap.get_one m "config_profile_v2";
      cli_overrides = Clap.get_all m "raw_overrides";
      session_overrides = session_overrides m;
      ignore_user_config = Clap.get_flag m "ignore_user_config";
      strict_config = Clap.get_flag m "strict_config";
    }
  in
  match Loader.load options with
  | Error err -> fatal err
  | Ok result ->
      List.iter prerr_endline result.Loader.warnings;
      result

let run_completion (m : Clap.matches) =
  let shell_name =
    Option.value (Clap.get_positional m "shell") ~default:"bash"
  in
  match Cli.Completion.shell_of_string shell_name with
  | None -> fatal ("occx: unknown shell '" ^ shell_name ^ "'")
  | Some shell -> (
      match Cli.Completion.generate shell Cli.Spec.root with
      | Some script -> print_string script
      | None ->
          fatal
            (Printf.sprintf
               "occx vertical slice: completion for %s not yet implemented \
                (STUB, upstream baseline %s)."
               shell_name Codex_version.upstream_baseline))

module Events = Cli.Exec_events

let read_stdin_all () =
  let buf = Buffer.create 4096 in
  (try
     while true do
       Buffer.add_channel buf stdin 4096
     done
   with End_of_file -> ());
  Buffer.contents buf

(* Vertical slice step 2: `codex exec [PROMPT]` really runs one
   streaming Responses round over sqrequest.  --json emits the
   upstream exec JSONL events; plain mode prints the final agent
   message.  Tools/rollout land in steps 3-4. *)
let run_exec ?resume_id (m : Clap.matches) =
  let result = load_config m in
  let home =
    match Codex_home.find_codex_home () with
    | Ok home -> home
    | Error err -> fatal err
  in
  let prompt =
    match Clap.get_positional m "prompt" with
    | Some "-" -> String.trim (read_stdin_all ())
    | Some p -> p
    | None -> String.trim (read_stdin_all ())
  in
  if prompt = "" then fatal "No prompt provided. Specify one as an argument or pipe it via stdin.";
  let json = Clap.get_flag m "json" in
  let emit ev =
    if json then begin
      print_string (Events.event_to_jsonl_line ev);
      flush stdout
    end
  in
  let cwd =
    match Clap.get_one m "cwd" with
    | Some dir -> dir
    | None -> Sys.getcwd ()
  in
  let ephemeral = Clap.get_flag m "ephemeral" in
  let resumed =
    match resume_id with
    | None -> None
    | Some id ->
        let path =
          if id = "--last" then
            Codex_session.latest_rollout ~codex_home:home
          else Codex_session.find_rollout ~codex_home:home ~thread_id:id
        in
        (match path with
        | None -> fatal ("no rollout found for session " ^ id)
        | Some path -> (
            match Codex_session.resume ~codex_home:home ~path with
            | Ok r -> Some r
            | Error e -> fatal e))
  in
  let thread_id, session, prior_input =
    match resumed with
    | Some r ->
        (r.Codex_session.session.thread_id, r.session, r.input)
    | None ->
        let thread_id =
          Codex_integration.Protocol_ids.Thread_id.to_string
            (Codex_integration.Protocol_ids.Thread_id.new_id ())
        in
        let session =
          match
            Codex_session.create ~codex_home:home ~thread_id ~cwd
              ~model_provider:
                (Option.value result.Loader.config.model_provider
                   ~default:"openai")
              ~ephemeral
          with
          | Ok s -> s
          | Error e -> fatal e
        in
        (thread_id, session, [])
  in
  emit (Events.Thread_started { thread_id });
  emit Events.Turn_started;
  match Codex_turn.resolve_provider ~codex_home:home result.Loader.config with
  | Error err ->
      emit (Events.Turn_failed { error = { Events.message = err } });
      fatal err
  | Ok target -> (
      let user_item = Codex_turn.Resp.user_message prompt in
      let input = prior_input @ [ user_item ] in
      (match Codex_session.record_user_prompt session prompt with
      | Ok () -> ()
      | Error e -> prerr_endline ("rollout: " ^ e));
      (match Codex_session.record_response_items session [ user_item ] with
      | Ok () -> ()
      | Error e -> prerr_endline ("rollout: " ^ e));
      let item_counter = ref 0 in
      let registry =
        Codex_tools_runtime.create_registry
          {
            Codex_tools_runtime.cwd;
            config = result.Loader.config;
            manager =
              Codex_tools_runtime.Exec.create_manager ();
            permission = Codex_permission.create_session ();
            on_command =
              (fun command aggregated_output exit_code ->
                incr item_counter;
                let item : Events.thread_item =
                  {
                    id = Printf.sprintf "item_%d" !item_counter;
                    details =
                      Events.Command_execution
                        {
                          command;
                          aggregated_output;
                          exit_code;
                          status =
                            (if exit_code = Some 0 then Events.Completed
                             else Events.Failed);
                        };
                  }
                in
                emit (Events.Item_completed { item }));
          }
      in
      match
        Codex_turn.run_turn ~target ~thread_id ~input
          ~tools:(Codex_tools_runtime.tools_json registry)
          ~run_tool:(Some (Codex_tools_runtime.dispatch registry))
          ~on_text_delta:(fun _ -> ())
          ~on_tool_call:(fun _ -> ())
      with
      | Error err ->
          emit (Events.Turn_failed { error = { Events.message = err } });
          fatal err
      | Ok turn ->
          (match
             Codex_session.record_response_items session
               turn.Codex_turn.output_items
           with
          | Ok () -> ()
          | Error e -> prerr_endline ("rollout: " ^ e));
          (match
             Codex_session.record_agent_message session
               turn.Codex_turn.text
           with
          | Ok () -> ()
          | Error e -> prerr_endline ("rollout: " ^ e));
          incr item_counter;
          let item : Events.thread_item =
            {
              id = Printf.sprintf "item_%d" !item_counter;
              details =
                Events.Agent_message
                  { text = turn.Codex_turn.text; phase = None };
            }
          in
          emit (Events.Item_completed { item });
          let usage =
            match turn.Codex_turn.usage with
            | None -> Events.zero_usage
            | Some u ->
                {
                  Events.input_tokens = u.input_tokens;
                  cached_input_tokens = u.cached_input_tokens;
                  cache_write_input_tokens = u.cache_write_input_tokens;
                  output_tokens = u.output_tokens;
                  reasoning_output_tokens = u.reasoning_output_tokens;
                }
          in
          emit (Events.Turn_completed { usage });
          if not json then print_endline turn.Codex_turn.text)

(* Depth round integration: `codex app-server` single-point entry
   (Codex_server.run_entry); core hook adapter lands with the
   post-transcription debugging phase, mock hook proves the
   thread/turn path shape only. *)
let run_app_server (m : Clap.matches) =
  let result = load_config m in
  let home =
    match Codex_home.find_codex_home () with
    | Ok home -> home
    | Error err -> fatal err
  in
  let cwd =
    match Clap.get_one m "cwd" with
    | Some dir -> dir
    | None -> Sys.getcwd ()
  in
  let module Cfg = Codex_integration.Config_types in
  let module Mcp = Codex_integration.Appserver_mcp in
  let module Server = Codex_integration.Appserver_server in
  let mcp_input (s : Cfg.mcp_server_config) : Mcp.mcp_server_input =
    {
      name = s.name;
      command = s.command;
      args = s.args;
      env = s.env;
      env_vars = s.env_vars;
      cwd = s.cwd;
      url = s.url;
      http_headers = s.http_headers;
      env_http_headers = s.env_http_headers;
      bearer_token_env_var = s.bearer_token_env_var;
      enabled = s.enabled;
      required = s.required;
      startup_timeout_sec = s.startup_timeout_sec;
      tool_timeout_sec = s.tool_timeout_sec;
      enabled_tools = s.enabled_tools;
      disabled_tools = s.disabled_tools;
      default_tools_approval_mode =
        Option.map
          (function
            | Cfg.Approval_auto -> "auto"
            | Cfg.Approval_prompt -> "prompt"
            | Cfg.Approval_writes -> "writes"
            | Cfg.Approval_approve -> "approve")
          s.default_tools_approval_mode;
      environment_id = s.environment_id;
    }
  in
  match
    Server.run_entry
      {
        Server.default_entry_options with
        listen_url =
          (if Clap.get_flag m "stdio" then "stdio://"
           else
             Option.value (Clap.get_one m "listen") ~default:"stdio://");
        codex_home = home;
        cwd;
        default_model = result.Loader.config.model;
        default_model_provider =
          Option.value result.Loader.config.model_provider
            ~default:"openai";
        mcp_servers =
          List.map mcp_input result.Loader.config.mcp_servers;
        core_hook =
          Some
            (let module Adapter = Codex_integration.Appserver_core_adapter in
             Adapter.core_hook_of_runner
               (fun ~thread_id ~input ~on_text_delta ->
                 match
                   Codex_turn.resolve_provider ~codex_home:home
                     result.Loader.config
                 with
                 | Error msg -> Error msg
                 | Ok target ->
                     let registry =
                       Codex_tools_runtime.create_registry
                         {
                           Codex_tools_runtime.cwd;
                           config = result.Loader.config;
                           manager =
                             Codex_tools_runtime.Exec.create_manager ();
                           permission =
                             Codex_permission.create_session ();
                           on_command = (fun _ _ _ -> ());
                         }
                     in
                     let input =
                       List.filter_map
                         (fun item ->
                           match
                             Codex_provider.Codex_json.of_string
                               (Adapter.J.to_string item)
                           with
                           | Ok j -> Some j
                           | Error _ -> None)
                         input
                     in
                     (match
                        Codex_turn.run_turn ~target ~thread_id ~input
                          ~tools:
                            (Codex_tools_runtime.tools_json registry)
                          ~run_tool:
                            (Some
                               (Codex_tools_runtime.dispatch registry))
                          ~on_text_delta
                          ~on_tool_call:(fun _ -> ())
                      with
                     | Error msg -> Error msg
                     | Ok r ->
                         Ok
                           {
                             Adapter.text = r.Codex_turn.text;
                             output_items =
                               List.filter_map
                                 (fun item ->
                                   match
                                     Adapter.J.parse
                                       (Codex_provider.Codex_json
                                        .to_string item)
                                   with
                                   | Ok j -> Some j
                                   | Error _ -> None)
                                 r.output_items;
                             usage =
                               Option.map
                                 (fun (u : Codex_provider.Codex_sse.token_usage) ->
                                   {
                                     Adapter.total_tokens =
                                       Int64.to_int u.total_tokens;
                                     input_tokens =
                                       Int64.to_int u.input_tokens;
                                     cached_input_tokens =
                                       Int64.to_int
                                         u.cached_input_tokens;
                                     cache_write_input_tokens =
                                       Int64.to_int
                                         u.cache_write_input_tokens;
                                     output_tokens =
                                       Int64.to_int u.output_tokens;
                                     reasoning_output_tokens =
                                       Int64.to_int
                                         u.reasoning_output_tokens;
                                     model_context_window = None;
                                   })
                                 r.usage;
                             response_id = r.response_id;
                           })));
      }
  with
  | Ok () -> ()
  | Error msg -> fatal msg

(* Interactive TUI root wiring (differential fix round 1):
   tui closed loop with provider turn + shell callbacks. *)
let run_interactive (m : Clap.matches) =
  let result = load_config m in
  let home =
    match Codex_home.find_codex_home () with
    | Ok home -> home
    | Error err -> fatal err
  in
  let cwd =
    match Clap.get_one m "cwd" with
    | Some dir -> dir
    | None -> Sys.getcwd ()
  in
  let module Session = Codex_integration.Tui_interactive_session in
  let thread_id =
    Codex_integration.Protocol_ids.Thread_id.to_string
      (Codex_integration.Protocol_ids.Thread_id.new_id ())
  in
  let input = ref [] in
  let callbacks : Session.callbacks =
    {
      run_turn =
        (fun prompt ctx ->
          match
            Codex_turn.resolve_provider ~codex_home:home
              result.Loader.config
          with
          | Error msg -> Error msg
          | Ok target ->
              let registry =
                Codex_tools_runtime.create_registry
                  {
                    Codex_tools_runtime.cwd;
                    config = result.Loader.config;
                    manager =
                      Codex_tools_runtime.Exec.create_manager ();
                    permission = Codex_permission.create_session ();
                    on_command = (fun _ _ _ -> ());
                  }
              in
              input :=
                !input @ [ Codex_turn.Resp.user_message prompt ];
              (match
                 Codex_turn.run_turn ~target ~thread_id
                   ~input:!input
                   ~tools:(Codex_tools_runtime.tools_json registry)
                   ~run_tool:
                     (Some (Codex_tools_runtime.dispatch registry))
                   ~on_text_delta:ctx.emit_delta
                   ~on_tool_call:(fun _ -> ())
               with
              | Error msg -> Error msg
              | Ok r ->
                  input := !input @ r.Codex_turn.output_items;
                  Ok ()));
      run_shell =
        (fun command ->
          let ic =
            Unix.open_process_in (command ^ " 2>&1")
          in
          let buf = Buffer.create 1024 in
          (try
             while true do
               Buffer.add_channel buf ic 1024
             done
           with End_of_file -> ());
          let code =
            match Unix.close_process_in ic with
            | Unix.WEXITED n -> n
            | Unix.WSIGNALED n -> 128 + n
            | Unix.WSTOPPED n -> 128 + n
          in
          (Buffer.contents buf, code));
      run_slash = (fun _ _ -> Session.Slash_unhandled);
    }
  in
  Session.run
    {
      Session.default_options with
      version = "0.164.0-alpha.9";
      cwd;
      cwd_display = cwd;
      model_label =
        Option.value result.Loader.config.model
          ~default:"gpt-6.3-astra";
      session_id = Some thread_id;
      initial_prompt = Clap.get_positional m "prompt";
    }
    callbacks

let dispatch (m : Clap.matches) =
  match m.Clap.command_path with
  | [ "codex" ] -> exit (run_interactive m)
  | [ "codex"; "completion" ] -> run_completion m
  | [ "codex"; "app-server" ] -> run_app_server m
  | [ "codex"; "exec" ] -> run_exec m
  | [ "codex"; "exec"; "resume" ] ->
      let id =
        if Clap.get_flag m "last" then "--last"
        else
          match Clap.get_positional m "session_id" with
          | Some id -> id
          | None -> "--last"
      in
      run_exec ~resume_id:id m
  | path -> (
      (* Differential fix round 1: cli-owned subcommand driver
         (login status/logout/features/update/sandbox uninstall/
         execpolicy check) before the vertical-slice stub. *)
      match
        Cli.Subcommand_driver.run Cli.Subcommand_driver.default_effects
          ~os:"linux" m
      with
      | Cli.Subcommand_driver.Ran outcome ->
          print_string outcome.stdout;
          prerr_string outcome.stderr;
          exit outcome.exit_code
      | Cli.Subcommand_driver.Not_cli_owned ->
      let result = load_config m in
      let what =
        match path with
        | [ "codex" ] -> "interactive TUI"
        | _ -> "'" ^ String.concat " " (List.tl path) ^ "'"
      in
      Printf.eprintf
        "occx vertical slice: %s parsed and config loaded (%d layers), \
         execution not yet implemented (upstream baseline %s).\n"
        what
        (List.length result.Loader.layers)
        Codex_version.upstream_baseline;
      exit 1)

(* apply_patch arg0 / --codex-run-as-apply-patch dispatch
   (upstream arg0 order, after linux-sandbox helper). *)
let dispatch_apply_patch () =
  let exe = Filename.basename Sys.argv.(0) in
  let args = List.tl (Array.to_list Sys.argv) in
  let patch_args =
    if exe = "apply_patch" || exe = "applypatch" then Some args
    else
      match args with
      | "--codex-run-as-apply-patch" :: rest -> Some rest
      | _ -> None
  in
  match patch_args with
  | None -> ()
  | Some [] ->
      prerr_endline "Usage: apply_patch 'PATCH'";
      exit 1
  | Some (patch :: _) ->
      let stdout, stderr, result =
        Codex_integration.Tools_apply_patch.apply_patch_text patch
          (Sys.getcwd ())
      in
      print_string stdout;
      prerr_string stderr;
      exit (match result with Ok _ -> 0 | Error _ -> 1)

let () =
  (* argv0=codex-linux-sandbox helper stage, before any CLI work
     (upstream arg0 dispatch order). *)
  Codex_integration.Sandbox_linux.dispatch_arg0 ();
  dispatch_apply_patch ();
  let argv = List.tl (Array.to_list Sys.argv) in
  match Cli.parse argv with
  | Cli.Help text -> print_string text
  | Cli.Version -> print_endline Codex_version.version_line
  | Cli.Error msg ->
      prerr_string msg;
      exit 2
  | Cli.Parsed m -> dispatch m
