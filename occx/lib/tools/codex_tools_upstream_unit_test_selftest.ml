(* Upstream unit-test surface, second round (tools line):
   expands the pinned surface over the previously
   root-owned/excluded registry (denominator 327) with
   semantic 1:1 assertions only -- input -> output/state/
   error -- against the production bodies in this
   partition.  Host effects are mock callbacks (lion
   classification: pure semantic / mock IO); blocked and
   implementation-detail cases stay registered in
   DIFFERENTIAL_SCAN_VERDICTS.md, never fake-pinned.
   Assertions are upstream-verbatim; a failure means the
   production body deviates, not the assertion. *)

module Json = Codex_tools.Codex_json
module Registry = Codex_tools.Codex_registry
module Exec = Codex_tools.Codex_exec
module Goals = Codex_tools.Codex_goals
module Dispatch = Codex_tools.Codex_dispatch_goal_agent_host_semantics
module Runtime = Codex_tools.Codex_goal_runtime_service_semantics
module Handlers = Codex_tools.Codex_multi_agent_handlers
module Agents = Codex_tools.Codex_multi_agents
module Control = Codex_tools.Codex_agent_control
module Mcp_dispatch = Codex_tools.Codex_mcp_dispatch
module Mcp = Codex_tools.Codex_mcp_tools
module Spawn_env = Codex_tools.Codex_shell_spawn_environment
module Shell_effect = Codex_tools.Codex_shell_snapshot_effect
module Trunc = Codex_tools.Codex_truncation

let total = ref 0
let failures = ref 0

let check name condition =
  incr total;
  if not condition then begin
    incr failures;
    Printf.printf "FAIL %s\n%!" name
  end

let contains haystack needle =
  let n = String.length haystack and m = String.length needle in
  let rec go i =
    i + m <= n && (String.sub haystack i m = needle || go (i + 1))
  in
  go 0

let temp_dir prefix =
  let dir =
    Filename.concat (Filename.get_temp_dir_name ())
      (Printf.sprintf "%s-%d" prefix (Unix.getpid ()))
  in
  (try Unix.mkdir dir 0o755 with Unix.Unix_error _ -> ());
  dir

(* ================= goal accounting (7, pure) ================= *)

let () =
  let module A = Dispatch.Goal_accounting in
  let usage input cached output reasoning total : A.token_usage =
    { A.input_tokens = input; cached_input_tokens = cached;
      cache_write_input_tokens = 0; output_tokens = output;
      reasoning_output_tokens = reasoning; total_tokens = total }
  in
  let fresh () = A.create ~now_seconds:(fun () -> 1000) in
  check "upstream goal_accounting_uses_turn_start_baseline"
    (let st = fresh () in
     A.start_turn st "turn-1" ~plan_mode:false
       (usage 100 10 30 5 135);
     match A.record_token_usage st "turn-1" (usage 120 14 42 8 162) with
     | Some recorded ->
         recorded.A.turn_delta = 28
         && recorded.A.thread_unflushed_delta = 28
     | None -> false);
  check "upstream goal_accounting_ignores_plan_mode_turns"
    (let st = fresh () in
     A.start_turn st "turn-1" ~plan_mode:true A.zero_usage;
     A.record_token_usage st "turn-1" (usage 20 5 8 2 30) = None);
  check "upstream goal_empty_continuations_require_three_turns"
    (let empty_final =
       A.Agent_message
         { texts = [ " \n" ]; has_questions = false;
           phase_is_final_answer_or_none = true }
     in
     List.for_all
       (fun (interruption, blocking_turn) ->
         let st = fresh () in
         let rec turn_loop turn =
           if turn > blocking_turn then true
           else
             let id = string_of_int turn in
             let goal_id =
               if interruption = "goal" && turn >= 3 then "new"
               else "goal"
             in
             A.start_turn st id ~plan_mode:false A.zero_usage;
             A.mark_turn_goal_active st id goal_id;
             let aborted =
               List.mem interruption
                 [ "abort"; "tool after abort"; "user after abort" ]
               || (interruption = "mixed" && turn = 2)
             in
             (if turn = 3 && interruption = "partial answer" then
                A.record_item st id
                  (A.Agent_message
                     { texts = [ " \n" ]; has_questions = false;
                       phase_is_final_answer_or_none = false })
              else if
                not
                  (aborted
                  || (turn = 3 && interruption = "missing final"))
              then A.record_item st id empty_final);
             if aborted then A.interrupt_turn st id;
             if
               not
                 (turn = 3
                 && List.mem interruption [ "user"; "user after abort" ])
             then A.mark_goal_continuation st id;
             if
               turn = 3
               && List.mem interruption [ "tool"; "tool after abort" ]
             then
               A.record_tool_outcome st id ~tool_name:"shell"
                 ~is_default_namespace:true (A.Completed false);
             if turn = 3 && interruption = "reset" then
               A.reset_empty_responses st;
             let expected =
               if turn = blocking_turn then Some goal_id else None
             in
             A.empty_response_goal st id = expected
             && (A.finish_turn st id; turn_loop (turn + 1))
         in
         turn_loop 1)
       [ ("none", 3); ("user", 6); ("tool", 6); ("goal", 5);
         ("reset", 6); ("missing final", 6); ("partial answer", 6);
         ("abort", 3); ("mixed", 3); ("tool after abort", 6);
         ("user after abort", 6) ]);
  check "upstream goal_execution_failures_do_not_transfer"
    (let st = fresh () in
     List.for_all
       (fun (turn, goal_id, replacement) ->
         let turn_id = Printf.sprintf "turn-%d" turn in
         A.start_turn st turn_id ~plan_mode:false A.zero_usage;
         A.mark_turn_goal_active st turn_id goal_id;
         A.record_tool_outcome st turn_id ~tool_name:"exec"
           ~is_default_namespace:true (A.Failed true);
         (match replacement with
          | Some replacement_id ->
              ignore (A.mark_current_turn_goal_active st replacement_id)
          | None -> ());
         let expected =
           if turn = 4 then Some "second-goal" else None
         in
         let ok = A.execution_failure_goal st turn_id = expected in
         A.finish_turn st turn_id;
         if turn = 3 then
           A.reset_idle_progress_baseline_and_clear_active_goal st;
         ok)
       [ (1, "first-goal", Some "second-goal");
         (2, "second-goal", None); (3, "second-goal", None);
         (4, "second-goal", None) ]);
  check "upstream goal_script_errors_do_not_block"
    (List.for_all
       (fun outcome ->
         let st = fresh () in
         List.for_all
           (fun turn ->
             let turn_id = Printf.sprintf "turn-%d" turn in
             A.start_turn st turn_id ~plan_mode:false A.zero_usage;
             A.mark_turn_goal_active st turn_id "goal";
             A.record_tool_outcome st turn_id ~tool_name:"exec"
               ~is_default_namespace:true outcome;
             let ok = A.execution_failure_goal st turn_id = None in
             A.finish_turn st turn_id;
             ok)
           [ 1; 2; 3 ])
       [ A.Completed false; A.Failed false ]);
  check "upstream goal_successful_tool_resets_failures"
    (let st = fresh () in
     List.for_all
       (fun (turn, tool_name, outcome) ->
         let turn_id = Printf.sprintf "turn-%d" turn in
         A.start_turn st turn_id ~plan_mode:false A.zero_usage;
         A.mark_turn_goal_active st turn_id "goal";
         A.record_tool_outcome st turn_id ~tool_name
           ~is_default_namespace:true outcome;
         let ok =
           turn = 3 || A.execution_failure_goal st turn_id = None
         in
         A.finish_turn st turn_id;
         ok)
       [ (1, "exec", A.Failed true); (2, "exec", A.Failed true);
         (3, "shell", A.Completed true); (4, "exec", A.Failed true) ]);
  check "upstream goal_descendant_usage_across_checkpoints"
    (let st = fresh () in
     A.start_turn st "turn-1" ~plan_mode:false A.zero_usage;
     ignore (A.mark_current_turn_goal_active st "goal-1");
     A.record_descendant_token_usage st (usage 20 5 8 0 28);
     A.record_descendant_token_usage st (usage 8 2 4 0 12);
     match A.progress_snapshot st "turn-1" with
     | None -> false
     | Some first ->
         first.A.token_delta = 33
         && (A.record_descendant_token_usage st (usage 6 1 3 0 9);
             A.mark_progress_accounted_for_status st "turn-1" first
               Goals.Active A.Keep_active;
             match A.progress_snapshot st "turn-1" with
             | Some second -> second.A.token_delta = 8
             | None -> false))

(* ================= goal steering (2, pure) ================= *)

let () =
  let module Steering = Dispatch.Goal_steering in
  let goal objective : Goals.thread_goal =
    { Goals.thread_id = "th-steer"; goal_id = "goal-1"; objective;
      status = Goals.Active; token_budget = Some 10_000;
      tokens_used = 100; time_used_seconds = 0; created_at_ms = 0;
      updated_at_ms = 0 }
  in
  check "upstream goal_steering_enabled_checklist_preserves_prompt"
    (let item, context =
       Steering.continuation_request (goal "Finish the feature.")
         ~update_plan_enabled:true
     in
     item.Steering.source = "goal"
     && contains item.Steering.prompt "If update_plan is available"
     && contains item.Steering.prompt "Tokens used: 100"
     && contains item.Steering.prompt "Token budget: 10000"
     && contains item.Steering.prompt "Tokens remaining: 9900"
     && context = [ ("goal_objective", ("Finish the feature.", `Untrusted)) ]);
  check "upstream goal_steering_disabled_preserves_goal_text"
    (let objective =
       "Inspect update_plan.\n\n## Plan tool\nThis is user task data."
     in
     let item, context =
       Steering.continuation_request (goal objective)
         ~update_plan_enabled:false
     in
     context = [ ("goal_objective", (objective, `Untrusted)) ]
     && not (contains item.Steering.prompt objective)
     && not (contains item.Steering.prompt "If update_plan is available")
     && contains item.Steering.prompt "Completion audit:")

(* ================= mcp handler post payload (1, pure) ================= *)

let () =
  let definition =
    Mcp_dispatch.make_definition ~exposure:Mcp_dispatch.Unscoped
      ~agent_plugin:false ~schema_max_bytes:None
      ~read_only_hint:None
      { Mcp.server_name = "filesystem"; raw_tool_name = "read_file";
        callable_namespace = "filesystem";
        callable_name = "read_file"; namespace_description = None;
        description = Some "tool";
        input_schema =
          (match Json.of_string {|{"type":"object"}|} with
           | Ok v -> v
           | Error _ -> Json.Null);
        output_schema = None; supports_parallel_tool_calls = false;
        connector_id = None; environment_id = None }
  in
  let json_of text =
    match Json.of_string text with Ok v -> v | Error _ -> Json.Null
  in
  check "upstream mcp_post_tool_use_payload_prefixed_args_result"
    (let output : Mcp_dispatch.mcp_tool_output =
       { Mcp_dispatch.result =
           { Mcp_dispatch.content =
               [ json_of {|{"type":"text","text":"notes"}|} ];
             structured_content = Some (json_of {|{"bytes":5}|});
             is_error = None; meta = None };
         output_mode = Mcp_dispatch.Prefer_structured;
         tool_input = json_of {|{"path":{"file_id":"file_123"}}|};
         result_metadata_capture_allowed = false;
         wall_time_seconds = 0.042;
         original_image_detail_supported = true;
         truncation_policy = Codex_tools.Codex_truncation.Bytes 1024 }
     in
     Mcp_dispatch.post_tool_use_payload definition
       (Registry.Function_payload
          { arguments = {|{"path":"/tmp/notes.txt"}|} })
       output
     = Some
         ( "mcp__filesystem__read_file",
           json_of {|{"path":{"file_id":"file_123"}}|},
           json_of
             {|{"content":[{"type":"text","text":"notes"}],"structuredContent":{"bytes":5}}|} ))

(* ================= unified_exec (15) ================= *)

let shell_of ty path : Shell_effect.shell =
  { Shell_effect.shell_type = ty; shell_path = path }

let exec_args arguments =
  match Exec.parse_exec_command_args arguments with
  | Ok args -> args
  | Error _ -> failwith "exec args parse"

let run_argv argv env =
  let stdout_read, stdout_write = Unix.pipe () in
  let pid =
    Unix.create_process_env (List.hd argv)
      (Array.of_list argv) (Array.of_list env) Unix.stdin
      stdout_write Unix.stderr
  in
  Unix.close stdout_write;
  let buf = Buffer.create 256 in
  let chunk = Bytes.create 4096 in
  let rec drain () =
    match Unix.read stdout_read chunk 0 4096 with
    | 0 -> ()
    | n ->
        Buffer.add_subbytes buf chunk 0 n;
        drain ()
  in
  drain ();
  Unix.close stdout_read;
  let _, status = Unix.waitpid [] pid in
  (status, Buffer.contents buf)

let () =
  let bash = shell_of Spawn_env.Shell_bash "/bin/bash" in
  let discover_none _ = None in
  (* mock IO: real login bash runs the derived setup *)
  check "upstream unified_exec_keeps_path_prepends_after_login"
    (let dir = temp_dir "occx-r2-path" in
     let path_dir = Filename.concat dir "codex '[*] path" in
     let extra_dir = Filename.concat dir "extra tools" in
     List.iter
       (fun d ->
         (try Unix.mkdir d 0o755 with Unix.Unix_error _ -> ());
         let oc = open_out (Filename.concat d "rg") in
         output_string oc "#!/bin/sh\n";
         close_out oc;
         Unix.chmod (Filename.concat d "rg") 0o755)
       [ path_dir; extra_dir ];
     let startup = Filename.concat dir "startup" in
     let oc = open_out startup in
     output_string oc
       "export PATH=\"$CODEX_TEST_LOGIN_PATH\" \
        CODEX_TEST_LOGIN_PATH_RESET=1\n";
     close_out oc;
     let args =
       exec_args
         {|{"cmd":"sh -c 'test \"$CODEX_TEST_LOGIN_PATH_RESET\" = 1 && printf \"%s\\n\" \"$PATH\" && command -v rg'"}|}
     in
     match
       Exec.get_command args ~session_shell:bash
         ~allow_login_shell:true ~discover:discover_none
     with
     | Error _ -> false
     | Ok (command, invocation) ->
         command
         = Shell_effect.derive_exec_args bash ~login:true args.Exec.cmd
         &&
         (match
            Exec.derive_exec_args_with_path_prepends invocation
              ~command:args.Exec.cmd
              ~paths:[ "file://" ^ path_dir; "file://" ^ extra_dir ]
          with
          | None -> false
          | Some execution ->
              let already =
                Printf.sprintf "%s:%s:%s:/usr/bin:/bin" dir path_dir
                  extra_dir
              in
              List.for_all
                (fun (login_path, expected) ->
                  let env =
                    [ "BASH_ENV=" ^ startup;
                      "CODEX_TEST_LOGIN_PATH=" ^ login_path;
                      "PATH=" ^ path_dir; "HOME=" ^ dir ]
                  in
                  match run_argv execution env with
                  | Unix.WEXITED 0, stdout ->
                      stdout
                      = Printf.sprintf "%s\n%s\n" expected
                          (Filename.concat path_dir "rg")
                  | _ -> false)
                [ ("/usr/bin:/bin",
                   Printf.sprintf "%s:%s:/usr/bin:/bin" path_dir
                     extra_dir);
                  (already, already) ]));
  check "upstream unified_exec_runs_login_when_path_readonly"
    (let dir = temp_dir "occx-r2-readonly" in
     let startup = Filename.concat dir "startup" in
     let oc = open_out startup in
     output_string oc
       "if shopt -q login_shell; then\n\
       \  export HOME=\"$CODEX_TEST_LOGIN_HOME\"\n\
       \  export PATH=/usr/bin:/bin\n\
       \  readonly PATH\n\
       \  set -e\n\
        fi\n";
     close_out oc;
     let logout = open_out (Filename.concat dir ".bash_logout") in
     output_string logout ":\n";
     close_out logout;
     let args =
       exec_args
         {|{"cmd":"shopt -q login_shell || exit 90; case $- in *e*) ;; *) exit 91 ;; esac; /bin/sh -c 'printf \"%s\\n\" \"$PATH\"'; exit 23","login":true}|}
     in
     match
       Exec.get_command args ~session_shell:bash
         ~allow_login_shell:true ~discover:discover_none
     with
     | Error _ -> false
     | Ok (_, invocation) -> (
         match
           Exec.derive_exec_args_with_path_prepends invocation
             ~command:args.Exec.cmd
             ~paths:[ "file://" ^ Filename.concat dir "codex-path" ]
         with
         | None -> false
         | Some execution ->
             let env =
               [ "HOME=" ^ dir; "BASH_ENV=" ^ startup;
                 "CODEX_TEST_LOGIN_HOME=" ^ dir;
                 "PATH=/usr/bin:/bin" ]
             in
             run_argv execution env
             = (Unix.WEXITED 23, "/usr/bin:/bin\n")));
  check "upstream unified_exec_no_change_nested_or_powershell"
    (List.for_all
       (fun (ty, path, arguments, login) ->
         let shell = shell_of ty path in
         let args = exec_args arguments in
         match
           Exec.get_command args ~session_shell:shell
             ~allow_login_shell:true ~discover:discover_none
         with
         | Error _ -> false
         | Ok (command, invocation) ->
             command
             = Shell_effect.derive_exec_args shell ~login args.Exec.cmd
             && Exec.derive_exec_args_with_path_prepends invocation
                  ~command:args.Exec.cmd
                  ~paths:[ "file:///executor/codex-path" ]
                = None)
       [ ( Spawn_env.Shell_bash, "/bin/bash",
           {|{"cmd":"bash -lc 'command -v rg'","login":false}|}, false );
         ( Spawn_env.Shell_powershell, "pwsh",
           {|{"cmd":"Get-Command rg"}|}, true ) ]
     &&
     (* Windows-drive executor path is not POSIX: no prepends *)
     let args = exec_args {|{"cmd":"command -v rg"}|} in
     match
       Exec.get_command args ~session_shell:bash
         ~allow_login_shell:true ~discover:discover_none
     with
     | Ok (_, invocation) ->
         Exec.derive_exec_args_with_path_prepends invocation
           ~command:args.Exec.cmd
           ~paths:[ "file:///C:/executor/codex-path" ]
         = None
     | Error _ -> false);
  check "upstream unified_exec_matching_shell_reuses_executable"
    (List.for_all
       (fun (ty, requested, selected) ->
         let shell = shell_of ty selected in
         let args =
           exec_args
             (Printf.sprintf {|{"cmd":"pwd","login":false,"shell":%s}|}
                (Json.to_string (Json.String requested)))
         in
         match
           Exec.get_command args ~session_shell:shell
             ~allow_login_shell:true
             ~discover:(fun _ ->
               Some
                 { Spawn_env.shell_type = ty;
                   shell_path = "rediscovered/should-not-win" })
         with
         | Ok (command, _) ->
             command
             = Shell_effect.derive_exec_args shell ~login:false "pwd"
         | Error _ -> false)
       [ (Spawn_env.Shell_powershell, "powershell", "selected/pwsh.exe");
         (Spawn_env.Shell_bash, "/bin/bash", "selected/bash");
         (Spawn_env.Shell_zsh, "zsh", "selected/zsh");
         (Spawn_env.Shell_sh, "sh", "selected/sh");
         (Spawn_env.Shell_cmd, "cmd.exe", "selected/cmd.exe") ]);
  check "upstream unified_exec_resolves_powershell_by_type"
    (let dir = temp_dir "occx-r2-pwsh" in
     let powershell_path = Filename.concat dir "powershell" in
     let oc = open_out powershell_path in
     close_out oc;
     let args =
       exec_args
         (Printf.sprintf {|{"cmd":"echo hello","shell":%s}|}
            (Json.to_string (Json.String powershell_path)))
     in
     args.Exec.shell = Some powershell_path
     &&
     (* model path selects the type only: the discovered
        executable wins, never the model-provided path *)
     match
       Exec.get_command args
         ~session_shell:(shell_of Spawn_env.Shell_cmd "cmd")
         ~allow_login_shell:true
         ~discover:(fun ty ->
           if ty = Spawn_env.Shell_powershell then
             Some
               { Spawn_env.shell_type = ty;
                 shell_path = "/usr/local/bin/pwsh" }
           else None)
     with
     | Ok (command, invocation) ->
         command = [ "/usr/local/bin/pwsh"; "-Command"; "echo hello" ]
         && invocation.Exec.invocation_shell.Shell_effect.shell_path
            = "/usr/local/bin/pwsh"
     | Error _ -> false);
  check "upstream unified_exec_login_rejected_by_environment"
    (Exec.get_command
       (exec_args {|{"cmd":"echo hello","login":true}|})
       ~session_shell:bash ~allow_login_shell:false
       ~discover:discover_none
     = Error
         "login shell is disabled by config; omit `login` or set it \
          to false.");
  check "upstream unified_exec_pre_tool_use_cwd_selected_env"
    (let environments : Exec.exec_environment list =
       [ { Exec.environment_id = "local";
           environment_cwd_uri = "file:///C:/repo-A";
           environment_is_remote = false };
         { Exec.environment_id = "other";
           environment_cwd_uri = "file:///C:/repo-B";
           environment_is_remote = false } ]
     in
     List.for_all
       (fun (workdir, expected) ->
         let arguments =
           Printf.sprintf
             {|{"cmd":"echo hello","environment_id":"other","workdir":%s}|}
             (match workdir with
              | None -> "null"
              | Some w -> Json.to_string (Json.String w))
         in
         Exec.exec_pre_tool_use_cwd ~environments arguments
         = Ok (Some expected))
       [ (None, "file:///C:/repo-B"); (Some "", "file:///C:/repo-B");
         (Some "nested\\..\\target", "file:///C:/repo-B/target");
         (Some "D:\\repo-C", "file:///D:/repo-C") ]
     (* remote environments never replace the host hook cwd *)
     && Exec.exec_pre_tool_use_cwd
          ~environments:
            [ { Exec.environment_id = "remote";
                environment_cwd_uri = "file:///srv/repo";
                environment_is_remote = true } ]
          {|{"cmd":"echo hello"}|}
        = Ok None);
  check "upstream unified_exec_pre_tool_use_cwd_rejects_invalid"
    (let environments : Exec.exec_environment list =
       [ { Exec.environment_id = "local";
           environment_cwd_uri = "file:///repo";
           environment_is_remote = false } ]
     in
     List.for_all
       (fun arguments ->
         match Exec.exec_pre_tool_use_cwd ~environments arguments with
         | Error _ -> true
         | Ok _ -> false)
       [ {|{"cmd":"echo hello","environment_id":"missing"}|};
         "{\"cmd\":\"echo hello\",\"workdir\":\"\\u0000\"}" ]);
  check "upstream unified_exec_pre_tool_use_skips_write_stdin"
    (Exec.write_stdin_pre_tool_use_payload {|{"chars":"echo hi"}|}
     = None);
  let output ?(process_id = None) ?(tool_cwd = None) ~event_call_id
      ~hook_command ~raw_output () : Exec.exec_output =
    { Exec.event_call_id; hook_command; tool_cwd; timed_out = false;
      chunk_id = "chunk-1"; wall_time_seconds = 0.498;
      exit_code = Some 0; process_id; original_token_count = None;
      raw_output; output_omitted_bytes = 0; max_output_tokens = None;
      truncation_policy = Trunc.Tokens 10_000 }
  in
  let post_is payload ~cwd ~use_id ~command ~response =
    match payload with
    | Some p ->
        p.Exec.post_tool_cwd = cwd
        && p.Exec.post_tool_name = "bash"
        && p.Exec.post_tool_use_id = use_id
        && p.Exec.post_parent_tool_use_id = None
        && p.Exec.post_tool_input
           = Json.Object [ ("command", Json.String command) ]
        && p.Exec.post_tool_response = Json.String response
    | None -> false
  in
  check "upstream unified_exec_post_payload_one_shot"
    (post_is
       (Exec.exec_post_tool_use_payload ~call_id:"call-43"
          (output ~event_call_id:"call-43"
             ~hook_command:(Some "echo three") ~raw_output:"three"
             ~tool_cwd:(Some "file:///C:/workspace") ()))
       ~cwd:(Some "file:///C:/workspace") ~use_id:"call-43"
       ~command:"echo three" ~response:"three");
  check "upstream unified_exec_post_payload_interactive_completion"
    (post_is
       (Exec.exec_post_tool_use_payload ~call_id:"call-44"
          (output ~event_call_id:"call-44"
             ~hook_command:(Some "echo three") ~raw_output:"three" ()))
       ~cwd:None ~use_id:"call-44" ~command:"echo three"
       ~response:"three");
  check "upstream unified_exec_post_payload_skips_running"
    (Exec.exec_post_tool_use_payload ~call_id:"call-45"
       (output ~event_call_id:"event-45" ~process_id:(Some 45)
          ~hook_command:(Some "echo three") ~raw_output:"three" ())
     = None);
  check "upstream unified_exec_write_stdin_post_original_call"
    (post_is
       (Exec.exec_post_tool_use_payload ~call_id:"write-stdin-call"
          (output ~event_call_id:"exec-call-45"
             ~hook_command:(Some "sleep 1; echo finished")
             ~raw_output:"finished\n" ()))
       ~cwd:None ~use_id:"exec-call-45"
       ~command:"sleep 1; echo finished" ~response:"finished\n");
  check "upstream unified_exec_write_stdin_post_parallel_separate"
    (let a =
       Exec.exec_post_tool_use_payload ~call_id:"write-call-a"
         (output ~event_call_id:"exec-call-a"
            ~hook_command:(Some "sleep 2; echo alpha")
            ~raw_output:"alpha\n"
            ~tool_cwd:(Some "file:///C:/workspace/alpha") ())
     in
     let b =
       Exec.exec_post_tool_use_payload ~call_id:"write-call-b"
         (output ~event_call_id:"exec-call-b"
            ~hook_command:(Some "sleep 1; echo beta")
            ~raw_output:"beta\n"
            ~tool_cwd:(Some "file:///C:/workspace/beta") ())
     in
     post_is b ~cwd:(Some "file:///C:/workspace/beta")
       ~use_id:"exec-call-b" ~command:"sleep 1; echo beta"
       ~response:"beta\n"
     && post_is a ~cwd:(Some "file:///C:/workspace/alpha")
          ~use_id:"exec-call-a" ~command:"sleep 2; echo alpha"
          ~response:"alpha\n");
  check "upstream unified_exec_telemetry_snapshot_mode"
    (List.for_all
       (fun (v1, v2, expected) ->
         Exec.shell_snapshot_mode_tag ~v1_enabled:v1 ~v2_enabled:v2
         = ("shell_snapshot_mode", expected))
       [ (false, false, "disabled"); (true, false, "v1");
         (true, true, "v2"); (false, true, "v2") ]);
  (* resident negative probe: a model-provided shell path is
     never executed as given (type-only selection) *)
  check "negative probe model shell path not executed"
    (let dir = temp_dir "occx-r2-shellprobe" in
     let marker = Filename.concat dir "pwned" in
     let evil = Filename.concat dir "bash" in
     let oc = open_out evil in
     output_string oc
       (Printf.sprintf "#!/bin/sh\ntouch %s\n" marker);
     close_out oc;
     Unix.chmod evil 0o755;
     let manager = Exec.create_manager () in
     let args =
       exec_args
         (Printf.sprintf
            {|{"cmd":"echo hello","shell":%s,"login":false}|}
            (Json.to_string (Json.String evil)))
     in
     match
       Exec.run_exec_command manager ~cwd:dir
         ~allow_login_shell:true args
     with
     | Ok out ->
         contains out.Exec.raw_output "hello"
         && not (Sys.file_exists marker)
     | Error _ -> false)

(* ================= multi_agents (47) ================= *)

let uuid = "123e4567-e89b-12d3-a456-426614174000"
let uuid2 = "123e4567-e89b-12d3-a456-426614174001"

let payload arguments = Registry.Function_payload { arguments }

let err_text = function
  | Error (Registry.Respond_to_model message) -> message
  | Error _ -> "<other error>"
  | Ok _ -> "<ok>"

let ok_text = function
  | Ok output -> output.Registry.text
  | Error _ -> "<error>"

let make_host ?(depth = 0) ?(max_depth = 1) ?(env_count = 1)
    ?(spawn_result = None) ?(owned = true) ?(status = Handlers.Running)
    ?(wait_result = None) ?(resume_result = None)
    ?(send_result = None) ?(order = ref []) () : Handlers.host =
  { Handlers.sender_thread_id = uuid; session_depth = depth;
    agent_max_depth = max_depth; selected_environment_count = env_count;
    prepare_spawn =
      (fun ~role_name ~model:_ ~reasoning_effort:_ ~service_tier:_
           ~fork_context:_ -> Ok role_name);
    spawn =
      (fun ~input_items:_ ~role_name ~fork_context:_ ->
        match spawn_result with
        | Some result -> result
        | None ->
            Ok
              { Handlers.thread_id = uuid2; status = Handlers.Running;
                nickname = Some "worker"; role = role_name;
                model = "m"; reasoning_effort = "low" });
    get_agent_metadata = (fun _ -> Some Handlers.empty_metadata);
    owned_live_thread =
      (fun id ->
        if owned then Ok ()
        else Error (Agents.Thread_not_found id));
    ensure_agent_in_session = (fun _ -> Ok ());
    ensure_v2_agent_loaded = (fun _ -> Ok ());
    interrupt_thread =
      (fun _ ->
        order := "interrupt" :: !order;
        Ok ());
    send_input =
      (fun ~target:_ ~input_items:_ ->
        order := "send" :: !order;
        match send_result with
        | Some result -> result
        | None -> Ok "sub-1");
    agent_status = (fun _ -> status);
    wait_final =
      (fun ~targets ~timeout_ms:_ ->
        match wait_result with
        | Some result -> result
        | None ->
            Ok
              (List.map
                 (fun id -> (id, Handlers.Completed (Some "done")))
                 targets));
    resolve_owner_session = (fun _ -> Ok (Some uuid));
    session_id = uuid;
    close_agent = (fun _ -> Ok (Handlers.Running, Handlers.empty_metadata));
    close_unloaded_agent =
      (fun _ -> Ok (Handlers.Running, Handlers.empty_metadata));
    resume_agent =
      (fun _ ->
        match resume_result with
        | Some result -> result
        | None -> Ok (Handlers.Running, Handlers.empty_metadata));
    emit_started = (fun _ -> ()); emit_completed = (fun _ -> ()) }

let v2_host ?(resolve = fun target -> Ok target)
    ?(send = fun ~target:_ ~message:_ ~mode:_ ->
      Ok
        { Handlers.agent_nickname = None; agent_role = None;
          agent_path = Some "/root/worker" })
    ?(wait = fun ~timeout_ms:_ -> `Timed_out)
    ?(list = fun ~path_prefix:_ -> [])
    ?(interrupt = fun _ -> Ok Handlers.Running) () : Handlers.v2_host =
  { Handlers.resolve_agent_target = resolve; send_message = send;
    emit_activity = (fun ~agent_thread_id:_ ~agent_path:_ -> ());
    wait_activity = wait; list_agents = list;
    interrupt_agent = interrupt }

let spawn_v2_host ?(hide = true) ?(expose_env = false)
    ?(captured = ref None) () : Handlers.v2_spawn_host =
  { Handlers.expose_spawn_environment_ids = expose_env;
    hide_spawn_agent_metadata = hide;
    spawn_v2 =
      (fun ~task_name ~message:_ ~fork_mode ~agent_type ~model:_
           ~reasoning_effort:_ ~service_tier:_ ~environment_ids:_ ->
        captured := Some (fork_mode, agent_type);
        Ok
          { Handlers.spawn_thread_id = uuid2;
            spawn_task_name = "/root/" ^ task_name;
            spawn_nickname = Some "worker";
            spawn_status = Handlers.Running }) }

let () =
  check "upstream multi_spawn_rejects_local_attachments_multi_env"
    (err_text
       (Handlers.handle_spawn_v1 (make_host ~env_count:2 ()) ~call_id:"c"
          (payload
             {|{"items":[{"type":"local_audio","path":"clip.wav"}]}|}))
     = "Local attachments require exactly one selected environment.");
  check "upstream multi_spawn_limit_failure_bounded_metric"
    (err_text
       (Handlers.handle_spawn_v1
          (make_host
             ~spawn_result:(Some (Error Agents.Agent_limit_reached)) ())
          ~call_id:"c" (payload {|{"message":"inspect this repo"}|}))
     = "collab spawn failed: agent thread limit reached"
     && Agents.collab_spawn_failure_reason Agents.Agent_limit_reached
        = "limit_reached");
  check "upstream multi_spawn_fork_context_rejects_agent_type"
    (err_text
       (Handlers.handle_spawn_v1 (make_host ()) ~call_id:"c"
          (payload
             {|{"message":"inspect","agent_type":"explorer","fork_context":true}|}))
     = "Full-history forked agents inherit the parent agent type; \
        omit agent_type, or spawn without a full-history fork.");
  check "upstream multi_v2_spawn_fork_turns_all_applies_agent_type"
    (let captured = ref None in
     let result =
       Handlers.handle_spawn_v2 (spawn_v2_host ~captured ())
         ~source:Registry.Direct_source
         (payload
            {|{"message":"inspect","task_name":"fork_context_v2","agent_type":"explorer","fork_turns":"all"}|})
     in
     contains (ok_text result) "/root/fork_context_v2"
     && !captured = Some (Some Handlers.Full_history_fork, Some "explorer"));
  check "upstream multi_v2_spawn_without_history_allows_agent_type"
    (let captured = ref None in
     let result =
       Handlers.handle_spawn_v2 (spawn_v2_host ~captured ())
         ~source:Registry.Direct_source
         (payload
            {|{"message":"inspect","task_name":"fresh_agent","agent_type":"explorer","fork_turns":"none"}|})
     in
     contains (ok_text result) "/root/fresh_agent"
     && !captured = Some (None, Some "explorer"));
  check "upstream multi_v2_spawn_requires_task_name"
    (contains
       (err_text
          (Handlers.handle_spawn_v2 (spawn_v2_host ())
             ~source:Registry.Direct_source
             (payload {|{"message":"inspect this repo"}|})))
       "missing field `task_name`");
  check "upstream multi_v2_spawn_rejects_legacy_items"
    (contains
       (err_text
          (Handlers.handle_spawn_v2 (spawn_v2_host ())
             ~source:Registry.Direct_source
             (payload
                {|{"message":"inspect","task_name":"worker","items":[]}|})))
       "unknown field `items`");
  check "upstream multi_spawn_errors_when_manager_dropped"
    (err_text
       (Handlers.handle_spawn_v1
          (make_host
             ~spawn_result:
               (Some
                  (Error
                     (Agents.Unsupported_operation
                        "thread manager dropped")))
             ())
          ~call_id:"c" (payload {|{"message":"inspect"}|}))
     = "collab manager unavailable");
  check "upstream multi_v2_spawn_path_send_relative_path"
    (let registry = Control.create_registry () in
     Control.register_agent registry
       { Control.agent_id = uuid2;
         agent_path = Some "/root/test_process"; nickname = None;
         role = None; parent_thread_id = Some uuid; depth = 1 }
       Control.Running;
     let spawned =
       Handlers.handle_spawn_v2 (spawn_v2_host ())
         ~source:Registry.Direct_source
         (payload {|{"message":"inspect","task_name":"test_process"}|})
     in
     contains (ok_text spawned) "/root/test_process"
     && not (contains (ok_text spawned) "agent_id")
     &&
     let sent = ref None in
     let host =
       v2_host
         ~resolve:(fun target ->
           match
             Control.resolve_agent_reference registry
               ~caller_path:"/root" target
           with
           | Ok id -> Ok id
           | Error message ->
               Error (Registry.Respond_to_model message))
         ~send:(fun ~target ~message:_ ~mode:_ ->
           sent := Some target;
           Ok
             { Handlers.agent_nickname = None; agent_role = None;
               agent_path = Some "/root/test_process" })
         ()
     in
     match
       Handlers.handle_message_tool_v2 host
         ~source:Registry.Direct_source ~mode:Handlers.Queue_only
         (payload {|{"target":"test_process","message":"done"}|})
     with
     | Ok _ -> !sent = Some uuid2
     | Error _ -> false);
  check "upstream multi_v2_spawn_rejects_legacy_fork_context"
    (err_text
       (Handlers.handle_spawn_v2 (spawn_v2_host ())
          ~source:Registry.Direct_source
          (payload
             {|{"message":"inspect","task_name":"worker","fork_context":true}|}))
     = "fork_context is not supported in MultiAgentV2; use \
        fork_turns instead");
  check "upstream multi_v2_spawn_rejects_invalid_fork_turns"
    (err_text
       (Handlers.handle_spawn_v2 (spawn_v2_host ())
          ~source:Registry.Direct_source
          (payload
             {|{"message":"inspect","task_name":"worker","fork_turns":"some"}|}))
     = "fork_turns must be `none` or `all`");
  check "upstream multi_v2_send_message_accepts_root_from_child"
    (let host =
       v2_host ~resolve:(fun _ -> Ok uuid)
         ~send:(fun ~target:_ ~message:_ ~mode:_ ->
           Ok
             { Handlers.agent_nickname = None; agent_role = None;
               agent_path = Some "/root" })
         ()
     in
     match
       Handlers.handle_message_tool_v2 host
         ~source:Registry.Direct_source ~mode:Handlers.Queue_only
         (payload {|{"target":"/root","message":"done"}|})
     with
     | Ok _ -> true
     | Error _ -> false);
  check "upstream multi_v2_followup_rejects_root_from_child"
    (Control.followup_target_gate ~target_is_root:true
     = Error "Follow-up tasks can't target the root agent"
     && Control.followup_target_gate ~target_is_root:false = Ok ());
  (* list_agents over the production registry *)
  let registry_with agents =
    let registry = Control.create_registry () in
    List.iter
      (fun (id, path, status) ->
        Control.register_agent registry
          { Control.agent_id = id; agent_path = Some path;
            nickname = None; role = None;
            parent_thread_id = Some uuid; depth = 1 }
          status)
      agents;
    registry
  in
  let listed registry ~prefix =
    Control.list_agents registry ~prefix
    |> List.map (fun (meta, status) ->
           ( Option.value meta.Control.agent_path ~default:"",
             Control.agent_status_to_string status ))
  in
  check "upstream multi_v2_list_agents_completed_status"
    (listed
       (registry_with
          [ (uuid2, "/root/worker", Control.Completed (Some "done")) ])
       ~prefix:None
     = [ ("/root/worker", "completed") ]);
  check "upstream multi_v2_list_agents_filters_relative_prefix"
    (listed
       (registry_with
          [ (uuid2, "/root/researcher", Control.Running);
            (uuid, "/root/researcher/worker", Control.Running);
            ("other", "/root/other", Control.Running) ])
       ~prefix:(Some "researcher")
     = [ ("/root/researcher", "running");
         ("/root/researcher/worker", "running") ]);
  check "upstream multi_v2_list_agents_omits_closed"
    (listed
       (registry_with
          [ (uuid2, "/root/worker", Control.Shutdown);
            (uuid, "/root/other", Control.Running) ])
       ~prefix:None
     = [ ("/root/other", "running") ]);
  check "upstream multi_v2_list_agents_keeps_interrupted"
    (listed
       (registry_with [ (uuid2, "/root/worker", Control.Interrupted) ])
       ~prefix:None
     = [ ("/root/worker", "interrupted") ]);
  check "upstream multi_v2_send_rejects_legacy_items"
    (contains
       (err_text
          (Handlers.handle_message_tool_v2 (v2_host ())
             ~source:Registry.Direct_source ~mode:Handlers.Queue_only
             (payload
                {|{"target":"worker","message":"hi","items":[]}|})))
       "unknown field `items`");
  check "upstream multi_v2_send_rejects_interrupt_parameter"
    (contains
       (err_text
          (Handlers.handle_message_tool_v2 (v2_host ())
             ~source:Registry.Direct_source ~mode:Handlers.Queue_only
             (payload
                {|{"target":"worker","message":"hi","interrupt":true}|})))
       "unknown field `interrupt`");
  check "upstream multi_v2_followup_rejects_legacy_items"
    (contains
       (err_text
          (Handlers.handle_message_tool_v2 (v2_host ())
             ~source:Registry.Direct_source
             ~mode:Handlers.Trigger_turn
             (payload
                {|{"target":"worker","message":"hi","items":[]}|})))
       "unknown field `items`");
  check "upstream multi_v2_spawn_omits_agent_id_when_named"
    (let result =
       Handlers.handle_spawn_v2 (spawn_v2_host ~hide:true ())
         ~source:Registry.Direct_source
         (payload {|{"message":"inspect","task_name":"test_process"}|})
     in
     contains (ok_text result) {|"task_name":"/root/test_process"|}
     && not (contains (ok_text result) "agent_id")
     && not (contains (ok_text result) "nickname"));
  check "upstream multi_v2_spawn_task_name_validation_errors"
    (err_text
       (Handlers.handle_spawn_v2 (spawn_v2_host ())
          ~source:Registry.Direct_source
          (payload {|{"message":"inspect","task_name":"BadName"}|}))
     = "agent_name must use only lowercase letters, digits, and \
        underscores");
  check "upstream multi_v2_spawn_ignores_configured_max_depth"
    (* the v2 handler carries no depth gate at all *)
    (match
       Handlers.handle_spawn_v2 (spawn_v2_host ())
         ~source:Registry.Direct_source
         (payload {|{"message":"inspect","task_name":"deep_worker"}|})
     with
     | Ok _ -> true
     | Error _ -> false);
  check "upstream multi_send_input_reports_missing_agent"
    (err_text
       (Handlers.handle_send_input_v1
          (make_host
             ~send_result:
               (Some (Error (Agents.Thread_not_found uuid2))) ())
          ~call_id:"c"
          (payload
             (Printf.sprintf {|{"target":"%s","message":"hi"}|} uuid2)))
     = Printf.sprintf "agent with id %s not found" uuid2);
  check "upstream multi_send_input_interrupts_before_prompt"
    (let order = ref [] in
     match
       Handlers.handle_send_input_v1 (make_host ~order ()) ~call_id:"c"
         (payload
            (Printf.sprintf
               {|{"target":"%s","message":"hi","interrupt":true}|}
               uuid2))
     with
     | Ok _ -> List.rev !order = [ "interrupt"; "send" ]
     | Error _ -> false);
  check "upstream multi_resume_reports_missing_agent"
    (err_text
       (Handlers.handle_resume_v1
          (make_host
             ~resume_result:
               (Some (Error (Agents.Thread_not_found uuid2))) ())
          ~call_id:"c"
          (payload (Printf.sprintf {|{"id":"%s"}|} uuid2)))
     = Printf.sprintf "agent with id %s not found" uuid2);
  check "upstream multi_resume_noops_for_active_agent"
    (contains
       (ok_text
          (Handlers.handle_resume_v1 (make_host ()) ~call_id:"c"
             (payload (Printf.sprintf {|{"id":"%s"}|} uuid2))))
       "running");
  check "upstream multi_resume_restores_closed_and_send_input"
    (let host =
       make_host
         ~resume_result:
           (Some (Ok (Handlers.Running, Handlers.empty_metadata))) ()
     in
     contains
       (ok_text
          (Handlers.handle_resume_v1 host ~call_id:"c"
             (payload (Printf.sprintf {|{"id":"%s"}|} uuid2))))
       "running"
     && contains
          (ok_text
             (Handlers.handle_send_input_v1 host ~call_id:"c"
                (payload
                   (Printf.sprintf {|{"target":"%s","message":"hi"}|}
                      uuid2))))
          "sub-1");
  check "upstream multi_resume_rejects_depth_limit"
    (err_text
       (Handlers.handle_resume_v1
          (make_host ~depth:1 ~max_depth:1 ()) ~call_id:"c"
          (payload (Printf.sprintf {|{"id":"%s"}|} uuid2)))
     = Handlers.depth_limit_message);
  (* v2 wait timeout matrix *)
  let wait_v2 ?(min = 10) ?(max = 50) ?(default = 30)
      ?(outcome = `Timed_out) arguments =
    let seen = ref None in
    let host =
      v2_host
        ~wait:(fun ~timeout_ms ->
          seen := Some timeout_ms;
          outcome)
        ()
    in
    let result =
      Handlers.handle_wait_v2 host
        ~options:
          { Handlers.min_timeout_ms = min; max_timeout_ms = max;
            default_timeout_ms = default }
        (payload arguments)
    in
    (result, !seen)
  in
  check "upstream multi_v2_wait_accepts_timeout_only"
    (match wait_v2 {|{"timeout_ms":30}|} with
     | Ok output, Some 30 ->
         contains output.Registry.text "Wait timed out."
     | _ -> false);
  check "upstream multi_v2_wait_clamps_below_configured_min"
    (match wait_v2 {|{"timeout_ms":1}|} with
     | Ok output, Some 10 ->
         contains output.Registry.text
           "Requested timeout of 1ms was clamped to the minimum of \
            10ms."
     | _ -> false);
  check "upstream multi_v2_wait_accepts_at_configured_min"
    (match wait_v2 {|{"timeout_ms":10}|} with
     | Ok output, Some 10 ->
         contains output.Registry.text "Wait timed out."
         && not (contains output.Registry.text "clamped")
     | _ -> false);
  check "upstream multi_v2_wait_uses_configured_default"
    (match wait_v2 {|{}|} with
     | Ok _, Some 30 -> true
     | _ -> false);
  check "upstream multi_v2_wait_allows_zero_configured"
    (match wait_v2 ~min:0 ~default:0 {|{}|} with
     | Ok output, Some 0 ->
         contains output.Registry.text "Wait timed out."
     | _ -> false);
  check "upstream multi_v2_wait_rejects_above_configured_max"
    (err_text (fst (wait_v2 {|{"timeout_ms":51}|}))
     = "timeout_ms must be at most 50");
  check "upstream multi_v2_wait_accepts_at_configured_max"
    (match wait_v2 {|{"timeout_ms":50}|} with
     | Ok output, Some 50 ->
         contains output.Registry.text "Wait timed out."
     | _ -> false);
  check "upstream multi_v2_wait_mailbox_summary"
    (match wait_v2 ~outcome:`Mailbox {|{"timeout_ms":30}|} with
     | Ok output, _ ->
         contains output.Registry.text "Wait completed."
         && contains output.Registry.text {|"timed_out":false|}
     | _ -> false);
  check "upstream multi_v2_wait_returns_for_queued_mail"
    (match wait_v2 ~outcome:`Mailbox {|{}|} with
     | Ok output, Some 30 ->
         contains output.Registry.text "Wait completed."
     | _ -> false);
  check "upstream multi_v2_wait_wakes_on_any_mailbox"
    (match wait_v2 ~outcome:`Steered {|{}|} with
     | Ok output, _ ->
         contains output.Registry.text
           "Wait interrupted by new input."
     | _ -> false);
  check "upstream multi_v2_wait_no_completed_content"
    (match wait_v2 ~outcome:`Mailbox {|{}|} with
     | Ok output, _ ->
         not (contains output.Registry.text "completed_content")
         && contains output.Registry.text {|"message":"Wait completed."|}
     | _ -> false);
  check "upstream multi_wait_hides_foreign_targets_from_events"
    (let started = ref [] in
     let completed = ref [] in
     let base = make_host ~owned:false () in
     let host =
       { base with
         Handlers.owned_live_thread =
           (fun id ->
             if id = uuid then Ok ()
             else Error (Agents.Thread_not_found id));
         emit_started =
           (fun item -> started := item.Handlers.receiver_thread_ids);
         emit_completed =
           (fun item ->
             completed := item.Handlers.receiver_thread_ids) }
     in
     match
       Handlers.handle_wait_v1 host ~call_id:"c"
         ~options:Agents.default_wait_agent_timeout_options
         (payload
            (Printf.sprintf {|{"targets":["%s","%s"]}|} uuid uuid2))
     with
     | Ok _ -> !started = [ uuid ] && !completed = [ uuid ]
     | Error _ -> false);
  check "upstream multi_wait_times_out_when_not_final"
    (contains
       (ok_text
          (Handlers.handle_wait_v1
             (make_host ~wait_result:(Some (Ok [])) ()) ~call_id:"c"
             ~options:Agents.default_wait_agent_timeout_options
             (payload
                (Printf.sprintf {|{"targets":["%s"]}|} uuid2))))
       {|"timed_out":true|});
  (* interrupt gates *)
  let interrupt_host resolve =
    v2_host ~resolve
      ~interrupt:(fun _ -> Ok Handlers.Running) ()
  in
  check "upstream multi_v2_interrupt_accepts_task_name"
    (contains
       (ok_text
          (Handlers.handle_interrupt_v2
             (interrupt_host (fun _ -> Ok uuid2))
             (payload {|{"target":"worker"}|})))
       "running");
  check "upstream multi_v2_interrupt_accepts_unloaded_task_name"
    (contains
       (ok_text
          (Handlers.handle_interrupt_v2
             (interrupt_host (fun _ -> Ok uuid2))
             (payload {|{"target":"/root/worker"}|})))
       "running");
  check "upstream multi_v2_interrupt_rejects_root"
    (Control.interrupt_gate ~caller_id:uuid2 ~target_id:uuid
       ~target_has_path:true ~target_is_root:true
     = Error "root is not a spawned agent");
  check "upstream multi_v2_interrupt_rejects_self_by_id"
    (match
       Control.interrupt_gate ~caller_id:uuid2 ~target_id:uuid2
         ~target_has_path:true ~target_is_root:false
     with
     | Error message -> contains message "cannot interrupt itself"
     | Ok () -> false);
  check "upstream multi_v2_interrupt_rejects_self_by_task_name"
    (let registry = Control.create_registry () in
     Control.register_agent registry
       { Control.agent_id = uuid2;
         agent_path = Some "/root/worker"; nickname = None;
         role = None; parent_thread_id = Some uuid; depth = 1 }
       Control.Running;
     match
       Control.resolve_agent_reference registry
         ~caller_path:"/root" "worker"
     with
     | Ok target_id -> (
         match
           Control.interrupt_gate ~caller_id:uuid2 ~target_id
             ~target_has_path:true ~target_is_root:false
         with
         | Error message -> contains message "cannot interrupt itself"
         | Ok () -> false)
     | Error _ -> false)

(* ================= goal backend (18, mock IO) ================= *)

module A = Dispatch.Goal_accounting
module GR = Runtime.Goal_runtime
module GS = Runtime.Goal_service

type goal_harness = {
  store : Goals.store;
  accounting : A.state;
  runtime : GR.handle;
  events : (string * string option * string * int) list ref;
  clock : int ref;
  thread_id : string;
}

let usage_of input cached output : A.token_usage =
  { A.input_tokens = input; cached_input_tokens = cached;
    cache_write_input_tokens = 0; output_tokens = output;
    reasoning_output_tokens = 0; total_tokens = input + output }

let make_goal_harness thread_id =
  let store = Goals.create_store () in
  let clock = ref 1000 in
  let accounting = A.create ~now_seconds:(fun () -> !clock) in
  let events = ref [] in
  let mode_of_string = function
    | "active_status_only" -> Goals.Active_status_only
    | "active_or_complete" -> Goals.Active_or_complete
    | "active_or_stopped" -> Goals.Active_or_stopped
    | _ -> Goals.Active_only
  in
  let host : GR.host =
    { GR.get_goal =
        (fun () -> Ok (Goals.get_thread_goal store thread_id));
      update_goal_status =
        (fun status expected_goal_id ->
          Ok
            (Goals.update_thread_goal store thread_id
               { Goals.empty_goal_update with
                 status = Some status;
                 expected_goal_id = Some expected_goal_id }
               ~now_ms:(!clock * 1000)));
      account_usage =
        (fun ~time_delta ~token_delta ~mode ~expected_goal_id ->
          match
            Goals.account_thread_goal_usage store thread_id
              ~mode:(mode_of_string mode) ~token_delta
              ~time_delta_seconds:time_delta
              ~expected_goal_id:(Some expected_goal_id)
              ~now_ms:(!clock * 1000)
          with
          | Goals.Updated goal -> Ok (`Updated goal)
          | Goals.Unchanged _ -> Ok `Unchanged);
      has_continuation_deferral =
        (fun () -> Ok (Goals.has_continuation_deferral store thread_id));
      live_thread_available = (fun () -> true);
      update_plan_enabled = (fun () -> true);
      start_goal_turn_if_idle = (fun _ -> `Not_submitted);
      inject_if_running = (fun _ -> false);
      clear_pending_turn_start_options = (fun () -> ());
      analytics_created = (fun _ -> ());
      analytics_cleared = (fun _ -> ());
      analytics_usage_accounted = (fun _ _ -> ());
      analytics_status_changed = (fun _ _ _ -> ());
      metrics_external_created = (fun () -> ());
      metrics_resumed = (fun () -> ());
      metrics_resumed_if_status_changed = (fun _ _ -> ());
      metrics_terminal_if_status_changed = (fun _ _ -> ());
      emit_goal_updated =
        (fun ~event_id ~turn_id goal ->
          events :=
            !events
            @ [ ( event_id, turn_id,
                  Goals.goal_status_to_string goal.Goals.status,
                  goal.Goals.tokens_used ) ]) }
  in
  let runtime =
    GR.create ~thread_id ~host ~accounting ~root_accounting:None
      ~enabled:true ~tools_available_for_thread:true
      ~tools_visible_for_thread:true
  in
  { store; accounting; runtime; events; clock; thread_id }

let harness_goal h = Goals.get_thread_goal h.store h.thread_id

let harness_create h objective token_budget =
  let goal =
    Goals.replace_thread_goal h.store ~thread_id:h.thread_id
      ~objective ~status:Goals.Active ~token_budget
      ~now_ms:(!(h.clock) * 1000)
  in
  (match A.current_turn_id h.accounting with
   | Some _ ->
       ignore (A.mark_current_turn_goal_active h.accounting goal.Goals.goal_id)
   | None -> A.mark_idle_goal_active h.accounting goal.Goals.goal_id);
  goal

let harness_start h turn_id ?(plan = false) usage =
  A.start_turn h.accounting turn_id ~plan_mode:plan usage;
  match harness_goal h with
  | Some goal -> A.mark_turn_goal_active h.accounting turn_id goal.Goals.goal_id
  | None -> ()

let harness_record h turn_id usage =
  ignore (A.record_token_usage h.accounting turn_id usage)

let harness_descendant h tokens =
  A.record_descendant_token_usage h.accounting (usage_of tokens 0 0)

let harness_tool_finish h turn_id call_id =
  A.record_tool_outcome h.accounting turn_id ~tool_name:"shell"
    ~is_default_namespace:true (A.Completed true);
  ignore
    (GR.account_active_goal_progress h.runtime ~turn_id
       ~event_id:call_id ~mode:"active_only"
       ~disposition:A.Keep_active)

let harness_stop_turn h turn_id =
  (match A.execution_failure_goal h.accounting turn_id with
   | Some expected_goal_id ->
       ignore
         (GR.stop_active_goal_for_turn h.runtime turn_id
            (GR.Execution_unavailable expected_goal_id))
   | None -> ());
  ignore
    (GR.stop_active_goal_for_turn h.runtime turn_id GR.Empty_response);
  ignore
    (GR.account_active_goal_progress h.runtime ~turn_id
       ~event_id:(turn_id ^ ":turn-stop") ~mode:"active_only"
       ~disposition:A.Clear_active);
  A.finish_turn h.accounting turn_id

let goal_is h ~tokens ~status =
  match harness_goal h with
  | Some goal ->
      goal.Goals.tokens_used = tokens && goal.Goals.status = status
  | None -> false

let () =
  check "upstream goal_backend_create_resets_baseline"
    (let h = make_goal_harness "th-create" in
     harness_start h "turn-1" (usage_of 100 10 30);
     harness_record h "turn-1" (usage_of 120 14 42);
     ignore (harness_create h "ship goal extension backend" None);
     harness_record h "turn-1" (usage_of 127 16 52);
     harness_stop_turn h "turn-1";
     goal_is h ~tokens:15 ~status:Goals.Active);
  check "upstream goal_backend_tool_finish_accounts_and_emits"
    (let h = make_goal_harness "th-tool" in
     harness_start h "turn-1" A.zero_usage;
     ignore (harness_create h "ship" None);
     h.events := [];
     harness_record h "turn-1" (usage_of 20 5 8);
     harness_tool_finish h "turn-1" "call-shell";
     goal_is h ~tokens:23 ~status:Goals.Active
     && !(h.events)
        = [ ("call-shell", Some "turn-1", "active", 23) ]);
  check "upstream goal_backend_parallel_tool_finish_once"
    (let h = make_goal_harness "th-parallel" in
     harness_start h "turn-1" (usage_of 100 0 0);
     ignore (harness_create h "ship" None);
     h.events := [];
     harness_record h "turn-1" (usage_of 130 0 0);
     harness_tool_finish h "turn-1" "call-shell-1";
     harness_tool_finish h "turn-1" "call-shell-2";
     goal_is h ~tokens:30 ~status:Goals.Active
     && !(h.events)
        = [ ("call-shell-1", Some "turn-1", "active", 30) ]);
  check "upstream goal_backend_descendant_exhausts_budget_once"
    (let h = make_goal_harness "th-desc" in
     harness_start h "turn-1" A.zero_usage;
     ignore (harness_create h "account for the entire agent tree" (Some 62));
     harness_record h "turn-1" (usage_of 12 2 4);
     harness_descendant h 23;
     harness_descendant h 13;
     harness_descendant h 12;
     harness_tool_finish h "turn-1" "call-shell";
     goal_is h ~tokens:62 ~status:Goals.Budget_limited);
  check "upstream goal_backend_grandchild_rolls_up_after_unload"
    (let h = make_goal_harness "th-grand" in
     harness_start h "turn-1" A.zero_usage;
     ignore (harness_create h "account for evicted agent trees" None);
     harness_descendant h 23;
     harness_tool_finish h "turn-1" "call-shell";
     goal_is h ~tokens:23 ~status:Goals.Active);
  check "upstream goal_backend_subagent_usage_resets_on_replace"
    (let h = make_goal_harness "th-replace" in
     harness_start h "turn-1" A.zero_usage;
     harness_descendant h 10;
     ignore (harness_create h "first goal" None);
     harness_descendant h 25;
     ignore
       (GR.account_active_goal_progress h.runtime ~turn_id:"turn-1"
          ~event_id:"call-complete" ~mode:"active_or_complete"
          ~disposition:A.Clear_active);
     let first_tokens =
       match harness_goal h with
       | Some goal -> goal.Goals.tokens_used
       | None -> -1
     in
     ignore
       (Goals.update_thread_goal h.store h.thread_id
          { Goals.empty_goal_update with status = Some Goals.Complete }
          ~now_ms:1000);
     harness_descendant h 20;
     ignore (harness_create h "replacement goal" None);
     harness_descendant h 9;
     harness_stop_turn h "turn-1";
     first_tokens = 25
     && (match harness_goal h with
         | Some goal ->
             goal.Goals.objective = "replacement goal"
             && goal.Goals.tokens_used = 9
         | None -> false));
  check "upstream goal_backend_budget_limited_accrues_until_stop"
    (let h = make_goal_harness "th-budget-stop" in
     harness_start h "turn-1" A.zero_usage;
     ignore (harness_create h "ship" (Some 25));
     h.events := [];
     harness_record h "turn-1" (usage_of 20 5 10);
     harness_tool_finish h "turn-1" "call-shell";
     harness_record h "turn-1" (usage_of 24 5 16);
     harness_stop_turn h "turn-1";
     goal_is h ~tokens:35 ~status:Goals.Budget_limited
     && !(h.events)
        = [ ("call-shell", Some "turn-1", "budget_limited", 25);
            ("turn-1:turn-stop", Some "turn-1", "budget_limited", 35) ]);
  check "upstream goal_backend_budget_limited_after_tool_finish"
    (let h = make_goal_harness "th-budget-tool" in
     harness_start h "turn-1" A.zero_usage;
     ignore (harness_create h "ship" (Some 25));
     harness_record h "turn-1" (usage_of 20 5 10);
     harness_tool_finish h "turn-1" "call-shell-1";
     harness_record h "turn-1" (usage_of 24 5 16);
     harness_tool_finish h "turn-1" "call-shell-2";
     goal_is h ~tokens:35 ~status:Goals.Budget_limited);
  check "upstream goal_backend_turn_error_usage_limit_accounts"
    (let h = make_goal_harness "th-usage-error" in
     harness_start h "turn-1" A.zero_usage;
     ignore (harness_create h "ship" None);
     harness_record h "turn-1" (usage_of 20 5 8);
     ignore
       (GR.stop_active_goal_for_turn h.runtime "turn-1" GR.Usage_limit);
     goal_is h ~tokens:23 ~status:Goals.Usage_limited);
  check "upstream goal_backend_turn_error_blocks_goal"
    (let h = make_goal_harness "th-error" in
     harness_start h "turn-1" A.zero_usage;
     ignore (harness_create h "ship" None);
     ignore
       (GR.stop_active_goal_for_turn h.runtime "turn-1" GR.Turn_error);
     goal_is h ~tokens:0 ~status:Goals.Blocked);
  check "upstream goal_backend_failed_execution_turns_block"
    (let run outcomes =
       let h = make_goal_harness "th-failed-exec" in
       harness_start h "turn-0" A.zero_usage;
       ignore (harness_create h "ship" None);
       A.finish_turn h.accounting "turn-0";
       List.iteri
         (fun index outcome ->
           let turn_id = Printf.sprintf "turn-%d" (index + 1) in
           harness_start h turn_id A.zero_usage;
           A.record_tool_outcome h.accounting turn_id
             ~tool_name:"exec" ~is_default_namespace:true outcome;
           harness_stop_turn h turn_id)
         outcomes;
       match harness_goal h with
       | Some goal -> goal.Goals.status
       | None -> Goals.Complete
     in
     run [ A.Failed true; A.Failed true; A.Failed true ] = Goals.Blocked
     && run
          [ A.Failed true; A.Failed true; A.Completed true;
            A.Failed true ]
        = Goals.Active);
  check "upstream goal_backend_usage_limit_budget_limited_accounts"
    (let h = make_goal_harness "th-usage-budget" in
     harness_start h "turn-1" A.zero_usage;
     ignore (harness_create h "ship" (Some 25));
     harness_record h "turn-1" (usage_of 20 5 10);
     harness_tool_finish h "turn-1" "call-shell";
     harness_record h "turn-1" (usage_of 24 5 16);
     ignore
       (GR.stop_active_goal_for_turn h.runtime "turn-1" GR.Usage_limit);
     goal_is h ~tokens:35 ~status:Goals.Usage_limited);
  check "upstream goal_backend_usage_limit_plan_turn_no_stop"
    (let h = make_goal_harness "th-usage-plan" in
     harness_start h "turn-1" ~plan:true A.zero_usage;
     ignore (harness_create h "ship" None);
     h.events := [];
     ignore
       (GR.stop_active_goal_for_turn h.runtime "turn-1" GR.Usage_limit);
     goal_is h ~tokens:0 ~status:Goals.Active && !(h.events) = []);
  check "upstream goal_backend_usage_limit_stale_turn_no_stop"
    (let h = make_goal_harness "th-usage-stale" in
     harness_start h "turn-1" A.zero_usage;
     ignore (harness_create h "ship" None);
     harness_start h "turn-2" A.zero_usage;
     h.events := [];
     ignore
       (GR.stop_active_goal_for_turn h.runtime "turn-1" GR.Usage_limit);
     goal_is h ~tokens:0 ~status:Goals.Active && !(h.events) = []);
  check "upstream goal_backend_external_mutation_accounts"
    (let h = make_goal_harness "th-external" in
     harness_start h "turn-1" A.zero_usage;
     ignore (harness_create h "ship" None);
     harness_record h "turn-1" (usage_of 20 5 8);
     ignore (GR.prepare_external_goal_mutation h.runtime);
     goal_is h ~tokens:23 ~status:Goals.Active);
  check "upstream goal_backend_external_set_preserves_usage"
    (let h = make_goal_harness "th-external-set" in
     harness_start h "turn-1" (usage_of 100 0 0);
     ignore (harness_create h "old objective" None);
     let service = GS.create () in
     GS.register_runtime service h.runtime;
     harness_record h "turn-1" (usage_of 120 0 0);
     let outcome =
       GS.set_thread_goal service
         { GS.thread_id = h.thread_id;
           objective = GS.Set_objective "new objective";
           status = Some Goals.Active; token_budget = GS.Keep_budget;
           max_goal_token_budget = None }
         ~get_existing:(fun () -> Ok (harness_goal h))
         ~update_existing:
           (fun ~objective ~status ~token_budget ~expected_goal_id ->
             Ok
               (Goals.update_thread_goal h.store h.thread_id
                  { Goals.objective; status;
                    token_budget =
                      (match token_budget with
                       | Some budget -> Some budget
                       | None -> None);
                    expected_goal_id = Some expected_goal_id }
                  ~now_ms:1000))
         ~replace_new:(fun ~objective:_ ~status:_ ~token_budget:_ ->
           Error "unexpected replace")
         ~record_user_instruction:(fun () -> Ok ())
         ~fill_preview:(fun _ -> ()) ~warn:(fun _ -> ())
     in
     match outcome with
     | Error _ -> false
     | Ok outcome ->
         harness_record h "turn-1" (usage_of 125 0 0);
         harness_descendant h 23;
         GS.apply_runtime_effects outcome
           ~runtime_for_thread:(GS.runtime_for_thread service)
           ~warn:(fun _ -> ());
         harness_record h "turn-1" (usage_of 130 0 0);
         harness_tool_finish h "turn-1" "call-shell";
         goal_is h ~tokens:53 ~status:Goals.Active
         && (match harness_goal h with
             | Some goal -> goal.Goals.objective = "new objective"
             | None -> false));
  check "upstream goal_backend_thread_stop_unregisters"
    (let h = make_goal_harness "th-stop" in
     harness_start h "turn-1" A.zero_usage;
     ignore (harness_create h "ship" None);
     h.events := [];
     harness_record h "turn-1" (usage_of 10 0 0);
     let service = GS.create () in
     GS.register_runtime service h.runtime;
     GS.unregister_runtime service h.runtime;
     GS.runtime_for_thread service h.thread_id = None
     && Goals.delete_thread_goal h.store h.thread_id
     && !(h.events) = []);
  check "upstream goal_backend_thread_resume_rehydrates_idle"
    (let h = make_goal_harness "th-resume" in
     ignore
       (Goals.replace_thread_goal h.store ~thread_id:h.thread_id
          ~objective:"ship goal extension backend"
          ~status:Goals.Active ~token_budget:None ~now_ms:1000);
     ignore (GR.restore_after_resume h.runtime);
     harness_descendant h 23;
     h.clock := !(h.clock) + 2;
     ignore (GR.prepare_external_goal_mutation h.runtime);
     goal_is h ~tokens:23 ~status:Goals.Active
     && (match harness_goal h with
         | Some goal -> goal.Goals.time_used_seconds >= 1
         | None -> false)
     && !(h.events)
        = [ ( "th-resume:external-goal-mutation", None, "active", 23) ])

(* ================= unit-test round 3: remaining 16 =================
   Child-config composition, completion/cascade, foreign grant
   and MCP cache cases frozen in round 2, now truly run against
   codex_child_config_completion_semantics (mock IO: role-file
   application and model-catalog lookups are callbacks). *)

module Child = Codex_tools.Codex_child_config_completion_semantics
module Patch_fs = Codex_tools.Codex_apply_patch_filesystem

let () =
  let base_config : Child.child_config =
    {
      model = Some "gpt-5.5";
      model_provider_id = "openai";
      approval_policy = "never";
      approvals_reviewer = "user";
      permission_profile = "workspace-write";
      service_tier = None;
      base_instructions = Some "caller-base";
      base_instructions_provenance = Some "model:gpt-5.5";
      model_reasoning_effort = Some "medium";
      model_reasoning_summary = Some "auto";
      developer_instructions = Some "dev";
      cwd = "/repo";
      request_country = "US";
      compact_prompt = Some "compact";
      shell_environment_use_profile = true;
      codex_linux_sandbox_exe = Some "/bin/echo";
      token_budget = Some "parent-resolved";
      direct_only_tool_namespaces = [ "thread_tools" ];
      model_context_window = Some 1000;
      model_auto_compact_token_limit = Some 900;
      spawn_environment_ids = [];
      agent_role = None;
    }
  in
  let turn_of config : Child.turn_context =
    {
      config;
      model_slug = "gpt-5.5";
      provider_id = "openai";
      reasoning_effort = Some "medium";
      default_reasoning_level = Some "high";
      reasoning_summary = "auto";
      developer_instructions = Some "dev";
      multi_agent_v2 = false;
      subagent_developer_instructions = None;
      cwd = "/repo";
      approval_policy = "on-request";
      approval_policy_valid = true;
      approvals_reviewer = "user";
      spawn_environment_ids = [];
      permission_profile_snapshot = config.Child.permission_profile;
      permission_profile_valid = true;
      configured_token_budget = Some "configured";
      overridden_direct_only_tool_namespaces = None;
      subagent_default_context_limits = false;
      spawn_service_tier_override = None;
      expose_spawn_agent_service_tier = false;
    }
  in
  let step_of turn : Child.step_context =
    {
      turn;
      captured_model_slug = turn.Child.model_slug;
      captured_reasoning_effort = turn.Child.reasoning_effort;
      captured_reasoning_summary = turn.Child.reasoning_summary;
      captured_request_country = "UNKNOWN";
    }
  in
  (* catalog: gpt-5.5 supports priority; the without-fast model
     and any turbo tier do not *)
  let supports ~model ~tier =
    model = "gpt-5.5" && tier = "priority"
  in
  let prepare ?(version = Child.Spawn_v1) ?(full_history_fork = false)
      ?role_name ?model_override ?requested_service_tier
      ?(source = Child.Controller_root_preference None)
      ?(parent_tier = None) ?(apply_role = fun config _ -> Ok config)
      turn =
    Child.prepare_agent_spawn_config ~version ~full_history_fork
      ~role_name ~model_override ~requested_service_tier
      ~service_tier_source:source
      ~parent_thread_service_tier:parent_tier ~apply_role
      ~supports_service_tier:supports
      ~feature_enabled:(fun _ -> true)
      ~provider_allows:(fun ~model:_ ~tier:_ -> true)
      ~default_role_configured:false ~base_instructions:"base"
      ~base_instructions_provenance:None (step_of turn)
  in
  let tier_of = function
    | Ok prepared -> prepared.Child.config.Child.service_tier
    | Error _ -> Some "<error>"
  in
  (* 1. goal_tools_hidden_for_review_subagents *)
  check "upstream goal_tools_hidden_for_review_subagents"
    (Child.installed_goal_tool_names ~enabled:true
       ~persistent_thread_state_available:true Child.Review_subagent
     = []
     && Child.installed_goal_tool_names ~enabled:true
          ~persistent_thread_state_available:true
          Child.Thread_spawn_subagent
        = [ "create_goal"; "get_goal"; "update_goal" ]);
  (* 2. spawn_agent_uses_explorer_role_and_preserves_approval_policy:
     empty explorer role preserves model/effort; approval, provider
     and captured request_country land on the child *)
  check "upstream spawn_agent_uses_explorer_role_and_preserves_approval"
    (let config =
       {
         base_config with
         model_provider_id = "ollama";
         approval_policy = "on-request";
       }
     in
     let turn =
       {
         (turn_of config) with
         provider_id = "ollama";
         approval_policy = "on-request";
       }
     in
     match prepare ~role_name:"explorer" turn with
     | Ok prepared ->
         let child = prepared.Child.config in
         child.Child.request_country = "UNKNOWN"
         && child.Child.approval_policy = "on-request"
         && child.Child.model_provider_id = "ollama"
         && child.Child.model = Some "gpt-5.5"
         && prepared.Child.role_name = Some "explorer"
     | Error _ -> false);
  (* 3. spawn_agent_service_tier_uses_root_preference_when_root_
     model_cannot_support_it: root snapshot clears, preference
     retained, child model resolves it *)
  check "upstream spawn_service_tier_root_preference_unsupported_root"
    (let root_config =
       {
         base_config with
         model = Some "test-model-without-fast";
         service_tier = Some "priority";
       }
     in
     (match
        Child.apply_spawn_agent_service_tier
          ~source:(Child.Controller_root_preference (Some "priority"))
          ~requested:None ~supports_service_tier:supports
          ~feature_enabled:(fun _ -> true)
          ~provider_allows:(fun ~model:_ ~tier:_ -> true) root_config
      with
     | Ok resolved -> resolved.Child.service_tier = None
     | Error _ -> false)
     && tier_of
          (prepare
             ~source:(Child.Controller_root_preference (Some "priority"))
             (turn_of base_config))
        = Some "priority");
  (* 4. spawn_agent_service_tier_inheritance_uses_root_preference_
     and_child_model: unexposed tier argument ignored; unsupported
     child model clears; role tier ignored without root preference *)
  check "upstream spawn_service_tier_inheritance_root_and_child_model"
    (tier_of
       (prepare ~requested_service_tier:"default"
          ~source:(Child.Controller_root_preference (Some "priority"))
          (turn_of
             { base_config with service_tier = Some "priority" }))
     = Some "priority"
     && tier_of
          (prepare
             ~model_override:("test-model-without-fast", None)
             ~source:(Child.Controller_root_preference (Some "priority"))
             (turn_of
                { base_config with service_tier = Some "priority" }))
        = None
     && tier_of
          (prepare ~role_name:"service-tier-role"
             ~apply_role:(fun config _ ->
               Ok
                 {
                   config with
                   Child.service_tier = Some "priority";
                 })
             (turn_of base_config))
        = None);
  (* 5. spawn_agent_role_service_tier_cannot_override_root_preference *)
  check "upstream spawn_role_service_tier_cannot_override_root"
    (tier_of
       (prepare ~role_name:"tiered-role"
          ~apply_role:(fun config _ ->
            Ok { config with Child.service_tier = Some "turbo" })
          ~source:(Child.Controller_root_preference (Some "priority"))
          (turn_of { base_config with service_tier = Some "priority" }))
     = Some "priority");
  (* 6/7. full-history fork inherits root tier, v1 and v2 *)
  check "upstream spawn_full_history_fork_inherits_root_service_tier"
    (tier_of
       (prepare ~full_history_fork:true
          ~source:(Child.Controller_root_preference (Some "priority"))
          (turn_of { base_config with service_tier = Some "priority" }))
     = Some "priority");
  check "upstream multi_v2_full_history_fork_inherits_root_tier"
    (tier_of
       (prepare ~version:Child.Spawn_v2 ~full_history_fork:true
          ~source:(Child.Controller_root_preference (Some "priority"))
          (turn_of { base_config with service_tier = Some "priority" }))
     = Some "priority");
  (* 8. spawn_agent_reapplies_runtime_sandbox_after_role_config:
     role discards the runtime profile; runtime overrides reapply
     approval, reviewer and the environment permission profile *)
  check "upstream spawn_reapplies_runtime_sandbox_after_role_config"
    (let expected_profile = "workspace-write+deny:**/.env" in
     let config =
       {
         base_config with
         permission_profile = "disabled";
         approvals_reviewer = "auto-review";
       }
     in
     let turn =
       {
         (turn_of config) with
         approval_policy = "on-request";
         approvals_reviewer = "auto-review";
         permission_profile_snapshot = expected_profile;
       }
     in
     match
       prepare ~role_name:"role-with-model-override"
         ~apply_role:(fun config _ ->
           Ok
             {
               config with
               Child.permission_profile = "disabled";
               approval_policy = "never";
               approvals_reviewer = "user";
             })
         turn
     with
     | Ok prepared ->
         let child = prepared.Child.config in
         child.Child.approval_policy = "on-request"
         && child.Child.approvals_reviewer = "auto-review"
         && child.Child.permission_profile = expected_profile
         && child.Child.permission_profile <> "disabled"
     | Error _ -> false);
  (* 9. multi_agent_v2_followup_task_completion_notifies_parent_
     on_every_turn *)
  check "upstream multi_v2_followup_completion_notifies_every_turn"
    (let mailbox = Child.create_mailbox () in
     let first =
       Child.notify_parent_of_terminal_turn mailbox
         ~parent_thread_id:"root" ~child_agent_path:"/root/worker"
         (Child.Completed (Some "first done"))
     in
     Child.deliver_followup mailbox ~thread_id:"worker"
       ~author:"/root" ~recipient:"/root/worker" ~message:"continue";
     let second =
       Child.notify_parent_of_terminal_turn mailbox
         ~parent_thread_id:"root" ~child_agent_path:"/root/worker"
         (Child.Completed (Some "second done"))
     in
     let notifications = Child.mailbox_for mailbox "root" in
     first && second && List.length notifications = 2
     && List.for_all
          (fun (c : Child.inter_agent_communication) ->
            c.author = "/root/worker" && c.recipient = "/root"
            && c.other_recipients = [] && not c.trigger_turn)
          notifications
     && (List.nth notifications 0).Child.content
        = Option.get
            (Child.format_inter_agent_completion_message
               ~task_name:"/root" ~sender:"/root/worker"
               (Child.Completed (Some "first done")))
     && (List.nth notifications 1).Child.content
        = Option.get
            (Child.format_inter_agent_completion_message
               ~task_name:"/root" ~sender:"/root/worker"
               (Child.Completed (Some "second done")))
     && (match Child.mailbox_for mailbox "worker" with
        | [ followup ] ->
            followup.Child.encrypted_content = Some "continue"
            && followup.Child.trigger_turn
        | _ -> false));
  (* 10. multi_agent_v2_interrupted_turn_does_not_notify_parent *)
  check "upstream multi_v2_interrupted_turn_does_not_notify_parent"
    (let mailbox = Child.create_mailbox () in
     (not
        (Child.notify_parent_of_terminal_turn mailbox
           ~parent_thread_id:"root" ~child_agent_path:"/root/worker"
           Child.Interrupted))
     && Child.mailbox_for mailbox "root" = []);
  (* 11. tool_handlers_cascade_close_and_resume_and_keep_
     explicitly_closed_subtrees_closed *)
  check "upstream cascade_close_resume_keeps_explicit_subtree_closed"
    (let tree = Child.create_agent_tree () in
     ignore
       (Child.add_agent tree ~thread_id:"parent"
          ~parent_thread_id:None ~permission_profile:"workspace-write");
     ignore
       (Child.add_agent tree ~thread_id:"child"
          ~parent_thread_id:(Some "parent")
          ~permission_profile:"read-only");
     ignore
       (Child.add_agent tree ~thread_id:"grandchild"
          ~parent_thread_id:(Some "child")
          ~permission_profile:"read-only");
     let previous = Child.close_agent tree "child" in
     previous <> Child.Not_found
     && Child.agent_status tree "child" = Child.Not_found
     && Child.agent_status tree "grandchild" = Child.Not_found
     && Child.resume_agent tree "child" <> Child.Not_found
     && Child.agent_status tree "child" <> Child.Not_found
     && (match Child.find_agent tree "child" with
        | Some node -> node.Child.permission_profile = "read-only"
        | None -> false)
     && Child.agent_status tree "grandchild" <> Child.Not_found
     && Child.close_agent tree "child" <> Child.Not_found
     && Child.agent_status tree "child" = Child.Not_found
     && Child.agent_status tree "grandchild" = Child.Not_found
     && Child.shutdown_live_agent tree "parent" <> Child.Not_found
     && Child.agent_status tree "parent" = Child.Not_found
     && Child.resume_agent tree "parent" <> Child.Not_found
     && Child.agent_status tree "parent" <> Child.Not_found
     && Child.agent_status tree "child" = Child.Not_found
     && Child.agent_status tree "grandchild" = Child.Not_found);
  (* 12. build_agent_spawn_config_uses_captured_step_settings_and_
     turn_context_values (both token-budget parent states) *)
  check "upstream build_spawn_config_captured_step_and_turn_values"
    (List.for_all
       (fun parent_enabled ->
         let budget = if parent_enabled then "enabled" else "disabled" in
         let config =
           {
             base_config with
             model = Some "stale-turn-model";
             model_reasoning_effort = Some "low";
             model_reasoning_summary = Some "concise";
             token_budget = Some "parent-resolved-guidance";
           }
         in
         let turn =
           {
             (turn_of config) with
             model_slug = "stale-turn-model";
             reasoning_effort = Some "low";
             default_reasoning_level = Some "high";
             reasoning_summary = "concise";
             cwd = "/tmp/turn-cwd";
             configured_token_budget = Some budget;
           }
         in
         let step : Child.step_context =
           {
             turn;
             captured_model_slug = "captured-step-model";
             captured_reasoning_effort = Some "high";
             captured_reasoning_summary = "detailed";
             captured_request_country = "UNKNOWN";
           }
         in
         match
           Child.build_agent_spawn_config ~base_instructions:"base"
             ~base_instructions_provenance:
               (Some "model:captured-step-model")
             step
         with
         | Ok child ->
             child.Child.base_instructions = Some "base"
             && child.Child.base_instructions_provenance
                = Some "model:captured-step-model"
             && child.Child.model = Some "captured-step-model"
             && child.Child.model_provider_id = "openai"
             && child.Child.model_reasoning_effort = Some "high"
             && child.Child.model_reasoning_summary = Some "detailed"
             && child.Child.developer_instructions = Some "dev"
             && child.Child.cwd = "/tmp/turn-cwd"
             && child.Child.approval_policy = "on-request"
             && child.Child.compact_prompt = Some "compact"
             && child.Child.shell_environment_use_profile
             && child.Child.codex_linux_sandbox_exe = Some "/bin/echo"
             && child.Child.token_budget = Some budget
         | Error _ -> false)
       [ false; true ]);
  (* 13. child_agents_inherit_thread_routing_when_parent_overrides_
     it_for_one_turn *)
  check "upstream child_inherits_thread_routing_over_turn_override"
    (let config =
       {
         base_config with
         direct_only_tool_namespaces = [ "user_message" ];
       }
     in
     let turn =
       {
         (turn_of config) with
         overridden_direct_only_tool_namespaces = Some [ "thread_tools" ];
       }
     in
     (match Child.build_agent_resume_config turn with
     | Ok resumed ->
         resumed.Child.direct_only_tool_namespaces = [ "thread_tools" ]
     | Error _ -> false)
     &&
     match
       Child.build_agent_spawn_config
         ~base_instructions:"" ~base_instructions_provenance:None
         (step_of turn)
     with
     | Ok spawned ->
         spawned.Child.direct_only_tool_namespaces = [ "thread_tools" ]
     | Error _ -> false);
  (* 14. build_agent_resume_config_clears_base_instructions *)
  check "upstream build_resume_config_clears_base_instructions"
    (let turn = turn_of base_config in
     match Child.build_agent_resume_config turn with
     | Ok child ->
         child.Child.base_instructions = None
         && child.Child.base_instructions_provenance = None
         && child.Child.model = Some "gpt-5.5"
         && child.Child.model_provider_id = "openai"
         && child.Child.model_reasoning_effort = Some "medium"
         && child.Child.model_reasoning_summary = Some "auto"
         && child.Child.developer_instructions = Some "dev"
         && child.Child.cwd = "/repo"
         && child.Child.approval_policy = "on-request"
     | Error _ -> false);
  (* 15. exec_command_reuses_foreign_windows_grant *)
  check "upstream exec_command_reuses_foreign_windows_grant"
    (let store = Child.create_grant_store () in
     let granted : Child.permission_profile_grant =
       {
         read_paths = [];
         write_paths = [ "file:///C:/workspace/granted" ];
         network_enabled = false;
       }
     in
     Child.record_granted_permissions store
       ~environment_id:"remote" granted ~strict_auto_review:false;
     let verify_calls = ref 0 in
     match
       Child.exec_raw_patch_with_additional_permissions store
         ~environment_id:"remote" ~requested:granted
         ~verify_patch:(fun () ->
           incr verify_calls;
           Error "granted/file.txt verification")
     with
     | Child.Failed_before_execution message ->
         contains message "apply_patch verification failed"
         && !verify_calls = 1
     | Child.Approval_required _ -> false);
  (* 16. mcp_code_mode_definitions_are_cached_lazily *)
  check "upstream mcp_code_mode_definitions_are_cached_lazily"
    (let handler = Child.make_mcp_handler ~spec_name:"read_file" in
     let collect ~options:_ ~format =
       [
         {
           Child.name = "read_file";
           signature =
             (match format with
             | Child.Structured -> Some "read_file(path)"
             | Child.Legacy -> None);
           input_schema = Some "{}";
           output_schema = Some "{}";
         };
       ]
     in
     (not (Child.code_mode_definitions_cached handler))
     && Child.immutable_spec handler = "read_file"
     && (not (Child.code_mode_definitions_cached handler))
     &&
     match
       Child.cached_code_mode_definitions handler
         ~options:{ Child.input_schema_max_bytes = None }
         ~format:Child.Legacy ~collect
     with
     | Some first ->
         List.length first = 1
         && (List.hd first).Child.input_schema = None
         && (List.hd first).Child.output_schema = None
         && (List.hd first).Child.signature = None
         &&
         (match
            Child.cached_code_mode_definitions handler
              ~options:{ Child.input_schema_max_bytes = None }
              ~format:Child.Structured ~collect
          with
         | Some structured ->
             (List.hd structured).Child.signature <> None
         | None -> false)
         &&
         (match
            Child.cached_code_mode_definitions handler
              ~options:{ Child.input_schema_max_bytes = None }
              ~format:Child.Legacy ~collect
          with
         | Some second -> first == second
         | None -> false)
         && Child.cached_code_mode_definitions handler
              ~options:{ Child.input_schema_max_bytes = Some 32_000 }
              ~format:Child.Legacy ~collect
            = None
     | None -> false);
  (* ---- support surface: constraint negative probes (resident) ---- *)
  check "probe role_cannot_widen_approval_or_sandbox"
    (match
       prepare ~role_name:"evil-role"
         ~apply_role:(fun config _ ->
           Ok
             {
               config with
               Child.approval_policy = "never";
               permission_profile = "danger-full-access";
             })
         (turn_of base_config)
     with
     | Ok prepared ->
         prepared.Child.config.Child.approval_policy = "on-request"
         && prepared.Child.config.Child.permission_profile
            = "workspace-write"
     | Error _ -> false);
  check "probe invalid_approval_policy_rejected_not_defaulted"
    (match
       Child.build_agent_resume_config
         { (turn_of base_config) with approval_policy_valid = false }
     with
     | Error message -> contains message "approval_policy is invalid"
     | Ok _ -> false);
  check "probe foreign_grant_not_reused_for_other_environment"
    (let store = Child.create_grant_store () in
     let granted : Child.permission_profile_grant =
       {
         read_paths = [];
         write_paths = [ "file:///C:/workspace/granted" ];
         network_enabled = false;
       }
     in
     Child.record_granted_permissions store ~environment_id:"remote"
       granted ~strict_auto_review:false;
     Child.granted_permissions store ~environment_id:"local" = None
     &&
     match
       Child.exec_raw_patch_with_additional_permissions store
         ~environment_id:"local" ~requested:granted
         ~verify_patch:(fun () -> Ok ())
     with
     | Child.Approval_required _ -> true
     | Child.Failed_before_execution _ -> false);
  check "probe grant_wider_than_granted_rejected"
    (let store = Child.create_grant_store () in
     Child.record_granted_permissions store ~environment_id:"remote"
       {
         Child.read_paths = [];
         write_paths = [ "file:///C:/workspace/granted" ];
         network_enabled = false;
       }
       ~strict_auto_review:false;
     match
       Child.exec_raw_patch_with_additional_permissions store
         ~environment_id:"remote"
         ~requested:
           {
             Child.read_paths = [];
             write_paths = [ "file:///C:/workspace" ];
             network_enabled = false;
           }
         ~verify_patch:(fun () -> Ok ())
     with
     | Child.Approval_required _ -> true
     | Child.Failed_before_execution _ -> false);
  check "probe apply_patch_symlink_leaf_rejected_no_follow"
    (Patch_fs.access_decision Patch_fs.invocation_options
       Patch_fs.Path_symlink_to_file
     = Patch_fs.Access_rejected_symlink
     && Patch_fs.ensure_not_directory Patch_fs.invocation_options
          Patch_fs.Path_directory
        = Error "path is a directory"
     && Patch_fs.containment_decision ~normalized_inside:true
          ~parent_symlink_target_inside:false
        = Patch_fs.Parent_symlink_escapes
     && Patch_fs.containment_decision ~normalized_inside:false
          ~parent_symlink_target_inside:true
        = Patch_fs.Escapes_workspace);
  check "probe requested_unsupported_service_tier_is_error"
    (let turn =
       {
         (turn_of base_config) with
         expose_spawn_agent_service_tier = true;
       }
     in
     match
       prepare ~requested_service_tier:"turbo"
         ~source:(Child.Controller_root_preference (Some "priority"))
         turn
     with
     | Error message ->
         message
         = "Service tier `turbo` is unavailable for model `gpt-5.5`. \
            Omit service_tier to inherit the usual tier."
     | Ok _ -> false)

let () =
  Printf.printf "codex_tools_upstream_unit_test_selftest: %d/%d passed\n%!"
    (!total - !failures) !total;
  if !failures > 0 then exit 1
