(* Semantic 1:1 transcription of upstream unit tests (cli track):
   - codex-rs/exec/src/cli_tests.rs (14 tests)
   - codex-rs/exec/src/main_tests.rs (2 tests)
   - codex-rs/cli/src/exec_args_tests.rs (1 test)
   - codex-rs/cli/src/exec_server_args_tests.rs (1 test)
   - codex-rs/cli/src/config_override_args_tests.rs (6 tests;
     app_server_sets_the_allowed_login_method_at_startup: only the
     cli-owned parse + override-application half is transcribed;
     ConfigBuilder/auth-policy resolution is config-track surface,
     registered blocked in COVERAGE.md, not fake-transcribed)
   Assertions keep upstream argv, values and error wording; the
   occx surface under test is parse + exec_options_of_matches +
   Subcommand_driver.run_exec_startup (apply_launch_flags /
   apply_conversation_options / validate_cloud wiring).
   Negative probes are resident: every rejection case also pins
   that the neighbouring accepted form still parses/proceeds. *)

open Codex_cli_parse

let contains hay needle =
  let n = String.length needle and h = String.length hay in
  let rec go i = i + n <= h && (String.sub hay i n = needle || go (i + 1)) in
  n = 0 || go 0

let parsed argv = match parse argv with Parsed m -> Some m | _ -> None

let is_error argv = match parse argv with Error _ -> true | _ -> false

let error_contains argv substr =
  match parse argv with
  | Error msg -> exit_code (Error msg) = 2 && contains msg substr
  | _ -> false

let opts argv =
  match parsed argv with
  | Some m -> Some (exec_options_of_matches m)
  | None -> None

let help_of argv = match parse argv with Help t -> Some t | _ -> None

(* exec startup with all effects succeeding: a guard rejection is
   Exec_exit 1 with the upstream wording; acceptance proceeds. *)
let startup argv =
  let log = ref [] in
  let fx : Subcommand_driver.exec_effects =
    {
      print_err = (fun s -> log := s :: !log);
      stdin_is_terminal = (fun () -> true);
      read_stdin = (fun () -> Ok "");
      load_config = (fun _ -> Ok []);
      login_restrictions = (fun () -> Ok ());
      in_git_repo = (fun ~cwd:_ -> true);
      auth_ready = (fun () -> Ok ());
    }
  in
  match parsed argv with
  | None -> `Parse_error
  | Some m -> (
      match Subcommand_driver.run_exec_startup fx m with
      | Subcommand_driver.Exec_exit code ->
          `Exit (code, String.concat "" (List.rev !log))
      | Subcommand_driver.Exec_proceed { prompt; _ } -> `Proceed prompt)

let exits_with argv substr =
  match startup argv with
  | `Exit (1, text) -> contains text substr
  | _ -> false

let proceeds argv =
  match startup argv with `Proceed _ -> true | _ -> false

let nil_uuid = "00000000-0000-0000-0000-000000000000"

let probes () =
  [
    (* exec/src/cli_tests.rs cloud_exec_rejects_unsupported_options *)
    ( "utest cloud rejects ephemeral/review/fork/resume-env/remote",
      List.for_all
        (fun argv ->
          match opts argv with
          | Some o -> o.cloud && not (proceeds argv)
          | None -> false)
        [
          [ "exec"; "--cloud"; "--ephemeral"; "hello" ];
          [ "exec"; "review"; "--cloud"; "--uncommitted" ];
          [ "exec"; "fork"; "--cloud"; "thread"; "hello" ];
          [ "exec"; "resume"; "--cloud"; "--env"; "saved"; "thread"; "hello" ];
          [ "exec"; "--cloud"; "--remote"; "unix://"; "hello" ];
        ]
      && exits_with
           [ "exec"; "resume"; "--cloud"; "--env"; "saved"; "thread"; "hello" ]
           "Cloud manages the environment and model when you resume or fork"
      && exits_with
           [ "exec"; "--cloud"; "--remote"; "unix://"; "hello" ]
           "--cloud cannot be combined with --remote"
      (* negative neighbour: plain cloud prompt proceeds *)
      && proceeds [ "exec"; "--cloud"; "hello" ] );
    (* cloud_exec_keeps_explicit_effort_out_of_config_overrides *)
    ( "utest cloud effort high/disabled kept, override rejected, typo rejected",
      proceeds [ "exec"; "--cloud"; "--effort"; "high"; "hello" ]
      && proceeds
           [ "exec"; "--cloud"; "--effort"; "disabled"; "resume"; nil_uuid;
             "hello" ]
      && (match
            opts [ "exec"; "--cloud"; "--effort"; "high"; "hello" ]
          with
         | Some o -> o.effort = Some "high" && o.config_overrides = []
         | None -> false)
      && exits_with
           [ "exec"; "--cloud"; "--effort"; "high"; "-c";
             "model_reasoning_effort=low"; "hello" ]
           "--cloud cannot enforce the local config override \
            model_reasoning_effort"
      && exits_with
           [ "exec"; "--cloud"; "--effort"; "disabled"; "-c";
             "model_reasoning_effort=low"; "resume"; nil_uuid; "hello" ]
           "--cloud cannot enforce the local config override \
            model_reasoning_effort"
      && exits_with [ "exec"; "--cloud"; "--effort"; "hgh" ]
           "Unsupported --effort level for --cloud. Try low, medium, or high."
      (* negative neighbour: known levels beyond high are not custom *)
      && proceeds [ "exec"; "--cloud"; "--effort"; "xhigh"; "hello" ]
      && proceeds [ "exec"; "--cloud"; "--effort"; "ultra"; "hello" ] );
    (* resume_parses_prompt_after_global_flags *)
    ( "utest resume prompt after global flags incl cyber daybreak_blue",
      match
        opts
          [
            "exec"; "resume"; "--last"; "--json"; "--model"; "gpt-5.2-codex";
            "--cyber-access-program"; "daybreak_blue";
            "--dangerously-bypass-approvals-and-sandbox";
            "--skip-git-repo-check"; "--ephemeral"; "--ignore-user-config";
            "--ignore-rules"; "echo resume-with-global-flags-after-subcommand";
          ]
      with
      | Some o ->
          o.ephemeral && o.ignore_user_config && o.ignore_rules
          && o.cyber_access_program = Some "daybreak_blue"
          && o.subcommand = Some "resume" && o.last
          && o.prompt
             = Some "echo resume-with-global-flags-after-subcommand"
      | None -> false );
    (* resume_accepts_output_flags_after_subcommand *)
    ( "utest resume output flags after subcommand",
      match
        opts
          [
            "exec"; "resume"; "session-123"; "-o"; "/tmp/resume-output.md";
            "--output-schema"; "/tmp/schema.json";
            "echo resume-with-output-file";
          ]
      with
      | Some o ->
          o.output_last_message = Some "/tmp/resume-output.md"
          && o.output_schema = Some "/tmp/schema.json"
          && o.session_id = Some "session-123"
          && o.prompt = Some "echo resume-with-output-file"
      | None -> false );
    (* fork_parses_prompt_after_global_flags *)
    ( "utest fork prompt after global flags incl thread-source",
      match
        opts
          [
            "exec"; "fork"; "session-123"; "--json"; "--model";
            "gpt-5.2-codex"; "--thread-source"; "automated_review";
            "--skip-git-repo-check"; "--ephemeral"; "continue on the fork";
          ]
      with
      | Some o ->
          o.json && o.ephemeral
          && o.thread_source = Some "automated_review"
          && o.session_id = Some "session-123"
          && o.prompt = Some "continue on the fork"
      | None -> false );
    (* parses_config_isolation_flags *)
    ( "utest config isolation flags",
      match
        opts [ "exec"; "--ignore-user-config"; "--ignore-rules"; "summarize" ]
      with
      | Some o -> o.ignore_user_config && o.ignore_rules
      | None -> false );
    (* approve_for_me_flag_applies_to_resume_when_passed_at_exec_root *)
    ( "utest approve-for-me and not-so-yolo apply to resume at exec root",
      List.for_all
        (fun flag ->
          match opts [ "exec"; flag; "resume"; "--last" ] with
          | Some o -> o.approve_for_me
          | None -> false)
        [ "--approve-for-me"; "--not-so-yolo" ] );
    (* approve_for_me_flag_conflicts_with_other_sandbox_modes *)
    ( "utest approve-for-me conflicts sandbox and bypass (exit 2)",
      error_contains
        [ "exec"; "--approve-for-me"; "--sandbox"; "read-only"; "summarize" ]
        "cannot be used with"
      && error_contains
           [
             "exec"; "--approve-for-me";
             "--dangerously-bypass-approvals-and-sandbox"; "summarize";
           ]
           "cannot be used with"
      (* negative neighbour: approve-for-me alone parses *)
      && parsed [ "exec"; "--approve-for-me"; "summarize" ] <> None );
    (* worktree_flag_is_accepted_after/before_fork_subcommand *)
    ( "utest worktree before and after fork",
      List.for_all
        (fun argv ->
          match opts argv with
          | Some o -> o.worktree && o.subcommand = Some "fork"
          | None -> false)
        [
          [ "exec"; "fork"; "session-id"; "--worktree" ];
          [ "exec"; "--worktree"; "fork"; "session-id" ];
        ] );
    (* prompt_options_require_a_local_exec_prompt_resume_or_fork:
       same message across cloud / remote-resume / review *)
    ( "utest prompt options require local exec (identical message x3)",
      let message flag value =
        List.map
          (fun argv ->
            match startup argv with
            | `Exit (1, text) -> text
            | _ -> "")
          [
            [ "exec"; "--cloud"; flag; value; "hello" ];
            [
              "exec"; "--remote"; "unix://"; "resume"; "--last"; flag; value;
            ];
            [ "exec"; flag; value; "review"; "--uncommitted" ];
          ]
      in
      let reviewer = message "--approvals-reviewer" "user" in
      let web = message "--web-search" "disabled" in
      List.for_all
        (fun t ->
          contains t
            "--approvals-reviewer requires a local exec prompt, resume, or \
             fork")
        reviewer
      && List.for_all (fun t -> t = List.hd reviewer) reviewer
      && List.for_all
           (fun t ->
             contains t
               "--web-search requires a local exec prompt, resume, or fork")
           web
      && List.for_all (fun t -> t = List.hd web) web
      (* negative neighbour: local prompt accepts both *)
      && proceeds
           [ "exec"; "--approvals-reviewer"; "user"; "--web-search";
             "disabled"; "hello" ] );
    (* reviewer_option_rejects_the_auto_review_preset *)
    ( "utest reviewer rejects auto-review preset on fork",
      (* root entry: config_override_args try_parse_from supplied()
         check fires first (ArgumentConflict, exit 2); the
         apply_launch_flags anyhow arm is the standalone
         codex-exec entry, same wording *)
      error_contains
        [
          "exec"; "--approve-for-me"; "fork"; "session-id";
          "--approvals-reviewer"; "user";
        ]
        "--approvals-reviewer cannot be combined with --approve-for-me" );
    (* subagent_preference_follows_the_last_flag_on_local_prompts *)
    ( "utest subagent preference follows last flag, -- prompt untouched",
      List.for_all
        (fun (argv, prompt, overrides) ->
          match opts argv with
          | Some o ->
              o.prompt = Some prompt && o.config_overrides = overrides
              && proceeds argv
          | None -> false)
        [
          ([ "exec"; "hello" ], "hello", []);
          ([ "exec"; "--"; "--subagents" ], "--subagents", []);
          ([ "exec"; "--"; "--no-subagents" ], "--no-subagents", []);
          ( [ "exec"; "--subagents"; "--no-subagents"; "hello" ], "hello",
            [] );
          ( [ "exec"; "--no-subagents"; "--subagents"; "hello" ], "hello",
            [] );
        ]
      && (match opts [ "exec"; "--subagents"; "--no-subagents"; "hello" ] with
         | Some o -> o.no_subagents && not o.subagents
         | None -> false)
      && match opts [ "exec"; "--no-subagents"; "--subagents"; "hello" ] with
        | Some o -> o.subagents && not o.no_subagents
        | None -> false );
    (* subagent_flags_require_a_fresh_local_exec_prompt *)
    ( "utest subagent flags require fresh local prompt (5 rejections)",
      List.for_all
        (fun argv ->
          exits_with argv
            "--subagents and --no-subagents require a fresh local exec prompt")
        [
          [ "exec"; "--subagents"; "review"; "--uncommitted" ];
          [ "exec"; "--no-subagents"; "resume"; "--last" ];
          [ "exec"; "--subagents"; "fork"; "id" ];
          [ "exec"; "--remote"; "unix://"; "--no-subagents" ];
          [ "exec"; "--cloud"; "--no-subagents"; "hello" ];
        ] );
    (* exec/src/main_tests.rs top_cli_parses_resume_prompt_after_config_flag *)
    ( "utest top cli resume prompt after config flag, override order",
      match
        opts
          [
            "exec"; "-cmodel_reasoning_effort=low"; "resume";
            "--strict-config"; "--last"; "--json"; "--model"; "gpt-5.2-codex";
            "--config"; "model_reasoning_effort=xhigh";
            "--dangerously-bypass-approvals-and-sandbox";
            "--skip-git-repo-check";
            "echo resume-with-global-flags-after-subcommand";
          ]
      with
      | Some o ->
          o.prompt
          = Some "echo resume-with-global-flags-after-subcommand"
          && o.config_overrides
             = [ "model_reasoning_effort=low"; "model_reasoning_effort=xhigh" ]
          && o.strict_config
      | None -> false );
    (* rejects_unknown_root_override_even_with_resume_overrides:
       strict/legacy unknown-field validation is config-load surface;
       cli half pins that the argv parses and overrides stay ordered
       so the loader sees future=true first (see COVERAGE blocked). *)
    ( "utest unknown root override reaches loader first (cli half)",
      match
        opts
          [ "exec"; "-cfuture=true"; "resume"; "--last"; "-cmodel=example" ]
      with
      | Some o -> o.config_overrides = [ "future=true"; "model=example" ]
      | None -> false );
    (* cli/src/exec_args_tests.rs exec_help_documents_cyber_access_program *)
    ( "utest exec help remote and cyber-access-program golden lines",
      match help_of [ "exec"; "--help" ] with
      | Some text ->
          contains text "--remote <ADDR>"
          && contains text "Connect to an existing app server"
          && contains text "--cyber-access-program <PROGRAM>"
          && contains text
               "Request an experimental Cyber access program for this turn"
          && contains text
               "[possible values: standard, daybreak_blue, daybreak_red]"
      | None -> false );
    (* cli/src/exec_server_args_tests.rs exec_server_help_documents_remote_options *)
    ( "utest exec-server help documents remote options",
      match help_of [ "exec-server"; "--help" ] with
      | Some text ->
          contains text "Usage: codex exec-server"
          && contains text "--remote"
      | None -> false );
    (* config_override_args_tests retired_command_names... *)
    ( "utest retired command names require explicit root prompt",
      List.for_all
        (fun name ->
          List.for_all is_error
            [
              [ name ];
              [ name; "--help" ];
              [ name; "exec"; "work" ];
              [ "--remote"; "cloud"; name; "exec"; "--help" ];
            ]
          &&
          match parsed [ "--remote"; "cloud"; "--"; name ] with
          | Some m -> Clap.get_positional m "prompt" = Some name
          | None -> false)
        [ "cloud"; "cloud-tasks"; "apply"; "a" ] );
    (* preserves_scoped_overrides_and_forwarded_arguments *)
    ( "utest scoped overrides preserved, mcp forwarded args untouched",
      match
        parsed
          [
            "--config=features.unified_exec=true"; "--disable";
            "unified_exec"; "mcp"; "-cmodel=example"; "add"; "example"; "-c";
            "features.unified_exec=true"; "--"; "program"; "-c"; "payload";
          ]
      with
      | Some m ->
          Clap.get_all m "raw_overrides"
          = [
              "features.unified_exec=true"; "model=example";
              "features.unified_exec=true";
            ]
          && Clap.get_all m "disable" = [ "unified_exec" ]
      | None -> false );
    (* fork_keeps_explicit_overrides_in_a_single_prefix... (parse half) *)
    ( "utest fork explicit overrides single prefix parse half",
      match
        parsed
          [ "--disable"; "unified_exec"; "fork"; "--last"; "-c";
            "model=example" ]
      with
      | Some m ->
          Clap.get_all m "raw_overrides" = [ "model=example" ]
          && Clap.get_all m "disable" = [ "unified_exec" ]
          && Clap.get_flag m "last"
      | None -> false );
    (* app_server_sets_the_allowed_login_method_at_startup (cli half) *)
    ( "utest app-server forced-login-method api/chatgpt parse, bogus rejected",
      List.for_all
        (fun method_ ->
          match
            parsed [ "app-server"; "--forced-login-method"; method_ ]
          with
          | Some m -> Clap.get_one m "forced_login_method" = Some method_
          | None -> false)
        [ "api"; "chatgpt" ]
      && is_error [ "app-server"; "--forced-login-method"; "bogus" ] );
    (* legacy_daemon_can_replay_saved_toggles_on_the_control_socket
       (parse half; validate_server_overrides is main-driver wiring) *)
    ( "utest legacy daemon replay toggles parse both listen forms",
      List.for_all
        (fun listen ->
          match
            parsed
              [
                "app-server"; "--listen"; listen; "-c";
                "features.retired_toggle=true";
              ]
          with
          | Some m ->
              Clap.get_one m "listen" = Some listen
              && Clap.get_all m "raw_overrides"
                 = [ "features.retired_toggle=true" ]
          | None -> false)
        [ "unix://"; "unix://other.sock" ] );
    (* conflicting_approvals_reviewer_choices_across_scopes *)
    ( "utest conflicting approvals reviewer across scopes exit 2",
      error_contains
        [
          "--approve-for-me"; "exec"; "resume"; "--last";
          "--approvals-reviewer"; "user";
        ]
        "--approvals-reviewer cannot be combined with --approve-for-me"
      && error_contains
           [
             "exec"; "--approve-for-me"; "resume"; "--last";
             "--approvals-reviewer"; "user";
           ]
           "--approvals-reviewer cannot be combined with --approve-for-me" );
    (* resident negative probes: cloud_options validate surface *)
    ( "utest cloud negative: env without cloud, blank env, local options",
      exits_with [ "exec"; "--env"; "saved"; "hello" ]
        "--env requires --cloud"
      && exits_with [ "exec"; "--cloud"; "--env"; "  "; "hello" ]
           "--env requires a saved environment ID"
      && exits_with [ "exec"; "--cloud"; "--oss"; "hello" ]
           "--cloud cannot apply local provider, profile, permission, or \
            worktree options"
      && exits_with
           [ "exec"; "--cloud"; "-s"; "read-only"; "hello" ]
           "--cloud cannot apply local provider, profile, permission, or \
            worktree options"
      && exits_with
           [ "exec"; "--cloud"; "--worktree"; "hello" ]
           "--cloud cannot apply local provider, profile, permission, or \
            worktree options"
      && exits_with
           [ "exec"; "--cloud"; "--add-dir"; "/tmp"; "hello" ]
           "--cloud cannot apply local provider, profile, permission, or \
            worktree options"
      (* allowlisted overrides still proceed *)
      && proceeds [ "exec"; "--cloud"; "-c"; "model=example"; "hello" ]
      && proceeds [ "exec"; "--cloud"; "-c"; "tui.theme=dark"; "hello" ]
      && proceeds [ "exec"; "--cloud"; "--env"; "saved"; "hello" ] );
  ]
