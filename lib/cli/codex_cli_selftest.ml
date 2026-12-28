(* Self-check for the occx CLI parsing layer (OCCX-010/011/015).
   Run: dune exec occx/lib/cli/codex_cli_selftest.exe
   Asserts parse results and clap error wording for typical argv. *)

open Codex_cli_parse

let failures = ref 0
let checks = ref 0

let check name cond =
  incr checks;
  if not cond then (
    incr failures;
    Printf.printf "FAIL: %s\n" name)

let contains hay needle =
  let n = String.length needle and h = String.length hay in
  let rec go i = i + n <= h && (String.sub hay i n = needle || go (i + 1)) in
  n = 0 || go 0

let expect_error name argv substr =
  match parse argv with
  | Error msg ->
      check (name ^ " exit2") (exit_code (Error msg) = 2);
      if not (contains msg substr) then (
        incr checks;
        incr failures;
        Printf.printf "FAIL: %s\n  expected substring: %s\n  got:\n%s\n" name
          substr msg)
      else incr checks
  | _ -> check (name ^ " is error") false

let expect_parsed name argv =
  match parse argv with
  | Parsed m -> m
  | Help _ ->
      check (name ^ " parsed (got help)") false;
      failwith name
  | Version ->
      check (name ^ " parsed (got version)") false;
      failwith name
  | Error msg ->
      check (name ^ " parsed") false;
      Printf.printf "  error was:\n%s\n" msg;
      failwith name

let () =
  (* doctor blocked_probe_fixture: exact upstream harness argv
     (--ignored --exact <name>) runs the 30s fixture sleep and
     nothing else; every other argv falls through. *)
  if
    Codex_cli_unit_tail_residual_probes
    .run_blocked_probe_fixture_if_invoked Sys.argv
  then exit 0;
  if Array.length Sys.argv > 2 && Sys.argv.(1) = "--dump-completion" then (
    (match Completion.shell_of_string Sys.argv.(2) with
    | Some shell -> (
        match Completion.generate shell Spec.root with
        | Some script -> print_string script
        | None -> ())
    | None -> ());
    exit 0);
  if Array.length Sys.argv > 1 && Sys.argv.(1) = "--dump-help" then (
    (match parse [ "--help" ] with Help t -> print_string t | _ -> ());
    print_string "\n===== exec --help (width 80) =====\n";
    (match help_text ~width:80 ~long:true [ "exec" ] with
    | Some t -> print_string t
    | None -> ());
    Printf.printf "spec args+positionals total: %d\n" (Spec.count_args Spec.root);
    exit 0);
  (* top-level help shape *)
  (match parse [ "--help" ] with
  | Help text ->
      check "help usage" (contains text "Usage: codex [OPTIONS] [PROMPT]");
      check "help commands" (contains text "Commands:");
      check "help exec alias" (contains text "[aliases: e]");
      check "help options" (contains text "Options:");
      check "help long about"
        (contains text "If no subcommand is specified");
      check "help hides tcp-tunnel" (not (contains text "tcp-tunnel"));
      check "help -c" (contains text "-c, --config <key=value>")
  | _ -> check "--help is Help" false);
  (match parse [ "-h" ] with
  | Help text -> check "-h short about" (not (contains text "If no subcommand"))
  | _ -> check "-h is Help" false);
  (match parse [ "--version" ] with
  | Version -> ()
  | _ -> check "--version" false);
  (match parse [ "help"; "exec" ] with
  | Help text ->
      check "help exec usage"
        (contains text "Usage: codex exec [OPTIONS] [PROMPT]");
      check "help exec --json" (contains text "--json");
      check "help exec -o" (contains text "-o, --output-last-message <FILE>")
  | _ -> check "help exec" false);
  expect_error "help unknown" [ "help"; "exce" ]
    "error: unrecognized subcommand 'exce'";
  (* clap help-subcommand errors carry no similar tip
     (oracle-verified fix round 13). *)
  expect_error "help unknown no tip" [ "help"; "exce" ]
    "error: unrecognized subcommand 'exce'\n\nUsage: codex";

  (* unknown word is the interactive prompt (upstream test
     import_remains_an_interactive_prompt) *)
  let m = expect_parsed "prompt fallback" [ "import" ] in
  check "prompt fallback value"
    (Clap.get_positional m "prompt" = Some "import");
  check "prompt fallback path" (m.command_path = [ "codex" ]);

  (* exec --json basic + typed view *)
  let m = expect_parsed "exec --json" [ "exec"; "--json"; "fix the bug" ] in
  let eo = exec_options_of_matches m in
  check "exec json" eo.json;
  check "exec prompt" (eo.prompt = Some "fix the bug");
  check "exec color default" (eo.color = "auto");
  let m = expect_parsed "exec alias e" [ "e"; "--json" ] in
  check "alias path" (m.command_path = [ "codex"; "exec" ]);

  (* --flag=value, attached short, combined shorts, -- separator *)
  let m =
    expect_parsed "exec forms"
      [ "exec"; "--model=gpt-x"; "-oout.txt"; "--json"; "--"; "--not-a-flag" ]
  in
  let eo = exec_options_of_matches m in
  check "model=value" (eo.model = Some "gpt-x");
  check "-oattached" (eo.output_last_message = Some "out.txt");
  check "-- prompt" (eo.prompt = Some "--not-a-flag");
  let m = expect_parsed "combined shorts" [ "-c"; "a=1"; "exec"; "--json" ] in
  check "global -c before subcommand"
    ((exec_options_of_matches m).config_overrides = [ "a=1" ]);
  let m = expect_parsed "global after subcommand" [ "exec"; "-c"; "a=1"; "--enable"; "foo" ] in
  check "-c after exec" ((exec_options_of_matches m).config_overrides = [ "a=1" ]);
  check "--enable after exec" ((exec_options_of_matches m).enable = [ "foo" ]);

  (* exec resume --last reinterpretation (upstream test) *)
  let m =
    expect_parsed "exec resume --last"
      [ "exec"; "--json"; "resume"; "--last"; "2+2" ]
  in
  let eo = exec_options_of_matches m in
  check "resume last" eo.last;
  check "resume session none" (eo.session_id = None);
  check "resume prompt" (eo.prompt = Some "2+2");
  check "resume json global" eo.json;
  (* global exec flags after exec subcommand *)
  let m =
    expect_parsed "exec resume -o after"
      [ "exec"; "resume"; "--last"; "-o"; "last.txt"; "hi" ]
  in
  check "resume -o" ((exec_options_of_matches m).output_last_message = Some "last.txt");

  (* errors: unknown flag + did-you-mean, missing value, invalid value,
     conflict, unexpected positional, missing required *)
  expect_error "unknown flag" [ "exec"; "--jsoon" ]
    "error: unexpected argument '--jsoon' found";
  expect_error "unknown flag tip" [ "exec"; "--jsoon" ]
    "tip: a similar argument exists: '--json'";
  expect_error "unknown flag usage" [ "exec"; "--jsoon" ]
    "Usage: codex exec [OPTIONS] [PROMPT]";
  expect_error "missing value" [ "exec"; "--model" ]
    "error: a value is required for '--model <MODEL>' but none was supplied";
  expect_error "missing value before flag" [ "exec"; "--model"; "--json" ]
    "a value is required for '--model <MODEL>'";
  expect_error "invalid color" [ "exec"; "--color"; "purple" ]
    "error: invalid value 'purple' for '--color <COLOR>'";
  expect_error "invalid color values" [ "exec"; "--color"; "purple" ]
    "[possible values: always, never, auto]";
  expect_error "conflict sandbox/approve"
    [ "exec"; "-s"; "read-only"; "--approve-for-me" ]
    "cannot be used with";
  expect_error "extra positional" [ "exec"; "one"; "two" ]
    "error: unexpected argument 'two' found";
  expect_error "login status extra" [ "login"; "status"; "extra" ]
    "unexpected argument 'extra'";
  expect_error "archive missing SESSION" [ "archive" ]
    "the following required arguments were not provided:";
  expect_error "archive missing SESSION name" [ "archive" ] "<SESSION>";
  expect_error "review title requires commit"
    [ "exec"; "review"; "--title"; "x" ] "--commit <SHA>";
  expect_error "review conflict"
    [ "exec"; "review"; "--uncommitted"; "--base"; "main" ]
    "cannot be used with";
  expect_error "bool with value" [ "exec"; "--json=true" ]
    "error: unexpected value 'true' for '--json' found; no more were expected";
  expect_error "unknown short" [ "exec"; "-x" ]
    "error: unexpected argument '-x' found";
  expect_error "repeated model" [ "exec"; "-m"; "a"; "-m"; "b" ]
    "cannot be used multiple times";
  expect_error "completion bad shell" [ "completion"; "tcsh" ]
    "invalid value 'tcsh'";

  (* overrides_with: last wins *)
  let m =
    expect_parsed "subagents override"
      [ "exec"; "--subagents"; "--no-subagents"; "hi" ]
  in
  check "no-subagents wins"
    (Clap.get_flag m "no_subagents" && not (Clap.get_flag m "subagents"));

  (* images: comma delimiter + num_args 1.. *)
  let m =
    expect_parsed "images" [ "exec"; "-i"; "a.png,b.png"; "c.png"; "--json"; "hi" ]
  in
  check "images split+multi"
    ((exec_options_of_matches m).images = [ "a.png"; "b.png"; "c.png" ]);

  (* completion generation *)
  (match Completion.generate Completion.Bash Spec.root with
  | Some script ->
      check "bash completion" (contains script "complete -F _codex -o nosort");
      check "bash completion exec" (contains script "codex__exec")
  | None -> check "bash completion exists" false);
  (match Completion.generate Completion.Zsh Spec.root with
  | Some script -> check "zsh completion" (contains script "#compdef codex")
  | None -> check "zsh completion exists" false);
  (match Completion.generate Completion.Fish Spec.root with
  | Some script -> check "fish completion" (contains script "complete -c codex")
  | None -> check "fish completion exists" false);
  (match Completion.generate Completion.Elvish Spec.root with
  | Some script ->
      check "elvish completion" (contains script "edit:completion:arg-completer[codex]");
      check "elvish completion exec" (contains script "cand exec")
  | None -> check "elvish completion exists" false);
  (match Completion.generate Completion.Powershell Spec.root with
  | Some script ->
      check "powershell completion"
        (contains script "Register-ArgumentCompleter -Native -CommandName 'codex'");
      check "powershell completion exec" (contains script "'codex;exec'")
  | None -> check "powershell completion exists" false);
  List.iter
    (fun shell ->
      match Completion.generate shell Spec.root with
      | Some script ->
          check
            ("completion " ^ Completion.shell_name shell ^ " has mcp")
            (contains script "mcp")
      | None -> check ("completion " ^ Completion.shell_name shell) false)
    [ Completion.Bash; Completion.Elvish; Completion.Fish;
      Completion.Powershell; Completion.Zsh ];

  (* differential fix round 4: completion ordering (values before
     flags, mut_arg reinsertion), powershell ParameterValue,
     code-mode-host raw error, doctor assembly check set,
     app-server proxy connect chain, filename inventory. *)
  let index_of hay needle =
    let n = String.length needle and h = String.length hay in
    let rec go i =
      if i + n > h then -1
      else if String.sub hay i n = needle then i
      else go (i + 1)
    in
    go 0
  in
  (match Completion.generate Completion.Fish Spec.root with
   | Some script ->
       check "fish values before flags"
         (index_of script "-l image" < index_of script "-l strict-config"
          && index_of script "-l ask-for-approval"
             < index_of script "-l strict-config");
       check "fish mut_arg bypass before approve"
         (index_of script "-l worktree"
          < index_of script "-l dangerously-bypass-approvals-and-sandbox"
          && index_of script "-l dangerously-bypass-approvals-and-sandbox"
             < index_of script "-l approve-for-me")
   | None -> check "fish ordering exists" false);
  (match Completion.generate Completion.Powershell Spec.root with
   | Some script ->
       check "powershell subcommand ParameterValue"
         (contains script
            "[CompletionResult]::new('exec', 'exec', \
             [CompletionResultType]::ParameterValue")
   | None -> check "powershell ordering exists" false);
  (match Completion.generate Completion.Zsh Spec.root with
   | Some script ->
       check "zsh exclusion declared direction only"
         (contains script
            "'(-s --sandbox --dangerously-bypass-approvals-and-sandbox -a \
             --ask-for-approval)--approve-for-me"
          && not (contains script "'(--approve-for-me)-s"))
   | None -> check "zsh ordering exists" false);
  (match
     parse
       [
         "app-server";
         "--code-mode-host";
         "https://user:secretpass@example.com/x";
       ]
   with
   | Error msg ->
       check "code-mode-host raw error"
         (msg
          = "error: gRPC code-mode host URL must not contain credentials")
   | _ -> check "code-mode-host raw error is error" false);
  check "doctor assembly full check set"
    (let inputs =
       Doctor_assembly.default_inputs ~codex_home:"/nonexistent-occx-home"
         ~cwd:"/" ~version:"0.0.0"
     in
     let checks = Doctor_assembly.build_checks inputs in
     List.length checks = 21
     && List.exists
          (fun (c : Doctor.doctor_check) -> c.id = "app_server.status")
          checks
     && List.exists
          (fun (c : Doctor.doctor_check) ->
            c.id = "network.provider_reachability")
          checks);
  check "doctor assembly network-only set"
    (let inputs =
       {
         (Doctor_assembly.default_inputs
            ~codex_home:"/nonexistent-occx-home" ~cwd:"/" ~version:"0.0.0")
         with
         Doctor_assembly.network_only = true;
       }
     in
     List.map
       (fun (c : Doctor.doctor_check) -> c.id)
       (Doctor_assembly.build_checks inputs)
     = [
         "config.load";
         "network.env";
         "network.websocket_reachability";
         "network.provider_reachability";
       ]);
  check "doctor dns detail family counts"
    (let detail = Doctor_assembly.dns_lookup_detail "localhost" in
     contains detail "DNS: " && contains detail "IPv4"
     && contains detail "first ");
  check "filename inventory 92"
    (Module_rename_registry.cli_filename_count = 92);

  (* second-pass flag tables: mcp / plugin / marketplace /
     remote-control / exec-server / tcp-tunnel / git-credential /
     execpolicy / app-server flatten / sandbox uninstall *)
  let m = expect_parsed "mcp list json" [ "mcp"; "list"; "--json" ] in
  check "mcp list path" (m.command_path = [ "codex"; "mcp"; "list" ]);
  let m =
    expect_parsed "mcp add stdio"
      [ "mcp"; "add"; "srv"; "--env"; "K=V"; "--"; "npx"; "-y"; "pkg" ]
  in
  check "mcp add command trailing"
    (Clap.get_positionals m "command" = [ "npx"; "-y"; "pkg" ]);
  check "mcp add env" (Clap.get_all m "env" = [ "K=V" ]);
  let m =
    expect_parsed "mcp add http"
      [ "mcp"; "add"; "srv"; "--url"; "https://x"; "--bearer-token-env-var";
        "TOK" ]
  in
  check "mcp add url" (Clap.get_one m "url" = Some "https://x");
  expect_error "mcp bearer requires url"
    [ "mcp"; "add"; "srv"; "--bearer-token-env-var"; "TOK" ] "--url <URL>";
  let m =
    expect_parsed "mcp login scopes"
      [ "mcp"; "login"; "srv"; "--no-browser"; "--scopes"; "a,b" ]
  in
  check "mcp login scopes split" (Clap.get_all m "scopes" = [ "a"; "b" ]);
  expect_error "mcp get missing name" [ "mcp"; "get" ] "<NAME>";
  let m =
    expect_parsed "plugin add" [ "plugin"; "add"; "sample@debug"; "--json" ]
  in
  check "plugin add selector"
    (Clap.get_positional m "plugin" = Some "sample@debug");
  expect_error "plugin list available requires json"
    [ "plugin"; "list"; "--available" ] "--json";
  let m =
    expect_parsed "marketplace add"
      [ "plugin"; "marketplace"; "add"; "owner/repo"; "--ref"; "main";
        "--sparse"; "plugins/foo" ]
  in
  check "marketplace sparse" (Clap.get_all m "sparse_paths" = [ "plugins/foo" ]);
  (match parse [ "help"; "plugin"; "add" ] with
  | Help text -> check "plugin add examples" (contains text "Examples:")
  | _ -> check "plugin add help" false);
  let m =
    expect_parsed "remote-control pair json"
      [ "remote-control"; "--json"; "pair" ]
  in
  check "remote-control json global" (Clap.get_flag m "json");
  let m =
    expect_parsed "exec-server remote"
      [ "exec-server"; "--remote"; "https://x"; "--environment-id"; "e1";
        "--aws-sigv4"; "--remote-transport"; "direct" ]
  in
  check "exec-server transport" (Clap.get_one m "remote_transport" = Some "direct");
  expect_error "exec-server remote requires env id"
    [ "exec-server"; "--remote"; "https://x" ] "--environment-id <ID>";
  let m =
    expect_parsed "exec-server forward"
      [ "exec-server"; "forward"; "--remote"; "https://x";
        "--environment-id"; "e1"; "--connect"; "ws://127.0.0.1:9" ]
  in
  check "exec-server forward connect"
    (Clap.get_one m "connect" = Some "ws://127.0.0.1:9");
  let m =
    expect_parsed "tcp-tunnel"
      [ "tcp-tunnel"; "--environment-id"; "env1"; "--port"; "22" ]
  in
  check "tcp-tunnel port" (Clap.get_one m "port" = Some "22");
  expect_error "tcp-tunnel target conflict"
    [ "tcp-tunnel"; "--environment-id"; "e"; "--target"; "1.2.3.4:22";
      "--token-file"; "/tmp/t" ]
    "cannot be used with";
  let m = expect_parsed "git-credential get" [ "git-credential"; "get" ] in
  check "git-credential op" (Clap.get_positional m "operation" = Some "get");
  expect_error "git-credential bad op" [ "git-credential"; "peek" ]
    "invalid value 'peek'";
  let m =
    expect_parsed "execpolicy check"
      [ "execpolicy"; "check"; "-r"; "a.rules"; "--pretty"; "--"; "ls"; "-la" ]
  in
  check "execpolicy command"
    (Clap.get_positionals m "command" = [ "ls"; "-la" ]);
  expect_error "execpolicy rules required" [ "execpolicy"; "check"; "--"; "ls" ]
    "--rules <PATH>";
  let m =
    expect_parsed "app-server flatten"
      [ "app-server"; "--listen"; "ws://127.0.0.1:0"; "--ws-auth";
        "capability-token"; "--model-provider"; "openai"; "--log-dir"; "/tmp/l" ]
  in
  check "app-server ws-auth" (Clap.get_one m "ws_auth" = Some "capability-token");
  check "app-server log-dir" (Clap.get_one m "log_dir" = Some "/tmp/l");
  let m = expect_parsed "sandbox uninstall" [ "sandbox"; "uninstall" ] in
  check "sandbox uninstall path"
    (m.command_path = [ "codex"; "sandbox"; "uninstall" ]);
  let m = expect_parsed "sandbox command" [ "sandbox"; "--"; "ls"; "-la" ] in
  check "sandbox trailing" (Clap.get_positionals m "command" = [ "ls"; "-la" ]);
  let m = expect_parsed "daemon start" [ "app-server"; "daemon"; "start" ] in
  check "daemon start path"
    (m.command_path = [ "codex"; "app-server"; "daemon"; "start" ]);
  check "spec arg count grew" (Spec.count_args Spec.root > 380);

  (* exec full-flag typed view *)
  let m =
    expect_parsed "exec full flags"
      [ "exec"; "--web-search"; "live"; "--effort"; "high"; "--service-tier";
        "fast"; "--subagents"; "--read-memories"; "--cloud"; "--env"; "e1";
        "hi" ]
  in
  let eo = exec_options_of_matches m in
  check "exec web-search" (eo.web_search = Some "live");
  check "exec effort" (eo.effort = Some "high");
  check "exec cloud" (eo.cloud && eo.cloud_env = Some "e1");

  (* arg0 dispatch *)
  check "arg0 linux sandbox"
    (Arg0.decide ~argv0:"/x/codex-linux-sandbox" ~args:[] = Arg0.Linux_sandbox);
  check "arg0 apply_patch misspelled"
    (Arg0.decide ~argv0:"applypatch" ~args:[] = Arg0.Apply_patch_main);
  check "arg0 fs helper"
    (Arg0.decide ~argv0:"codex" ~args:[ "--codex-run-as-fs-helper" ]
     = Arg0.Fs_helper);
  check "arg0 main" (Arg0.decide ~argv0:"codex" ~args:[ "exec" ] = Arg0.Main);
  check "arg0 dotenv filter"
    (not (Arg0.dotenv_key_allowed "CODEX_HOME")
    && Arg0.dotenv_key_allowed "EDITOR"
    && not (Arg0.dotenv_key_allowed "osc7577_token"));
  check "arg0 scrub"
    (Arg0.scrub_entry ~key:"OSC7577_TOKEN" "OSC7577_TOKEN=abc"
     = "OSC7577_TOKEN=***");

  (* exec logic *)
  check "prompt stdin context"
    (Exec_run_logic.prompt_with_stdin_context "hi" "ctx"
     = "hi\n\n<stdin>\nctx\n</stdin>");
  check "review target empty"
    (Exec_run_logic.build_review_target ~uncommitted:false ~base:None ~commit:None
       ~title:None ~prompt:(Some "  ")
     = Error "Review prompt cannot be empty");
  check "approval warning never"
    (Exec_run_logic.human_approval_warning ~policy:"never" ~reviewer:"user"
       ~flags_supported:true
     = []);
  check "mcp log filter"
    (Exec_run_logic.mcp_worker_event_suppressed ~target:"rmcp::transport::worker"
       ~message:
         "worker quit with fatal: Transport channel closed, when Client(HttpStatus { status: 401 })");
  check "blended total"
    (Exec_run_logic.blended_total ~input_tokens:100 ~cached_input_tokens:30
       ~output_tokens:10
     = 80);
  check "tokens separators" (Exec_run_logic.format_with_separators 1234567 = "1,234,567");

  (* doctor *)
  let report =
    Doctor.report_from_checks ~generated_at:"0s since unix epoch"
      ~codex_version:"0.0.0"
      [
        Doctor.check ~id:"config.load" ~category:"config"
          ~status:Doctor.Ok_status ~summary:"config loaded";
        Doctor.check ~id:"auth.credentials" ~category:"auth"
          ~status:Doctor.Warning ~summary:"no credentials";
      ]
  in
  check "doctor overall warning" (report.overall_status = Doctor.Warning);
  check "doctor summary line"
    (contains (Doctor.summary_line ~ascii:true report) "degraded");
  check "doctor json"
    (contains (Doctor.report_to_json report) "\"schemaVersion\": 1");
  check "doctor human"
    (contains
       (Doctor.render_human_report ~ascii:true ~show_details:false report)
       "Configuration");

  (* cli logic *)
  check "wsl path"
    (Subcommand_logic.win_path_to_wsl "C:\\Temp\\codex.zip"
     = Some "/mnt/c/Temp/codex.zip");
  check "exit status signal"
    (Subcommand_logic.exit_code_of_status ~code:None ~signal:(Some 9) = 137);
  check "plugin selection"
    (Subcommand_logic.parse_plugin_selection "sample@debug" None
     = Ok ("sample", "debug"));
  check "git credential eligible"
    (Subcommand_logic.git_credential_request_eligible
       [
         ("capability[]", "authtype"); ("protocol", "https");
         ("host", "chatgpt.com");
         ("path", "backend-api/codex/sites/git/repo");
       ]);
  check "git credential rejects dotdot"
    (not
       (Subcommand_logic.git_credential_request_eligible
          [
            ("capability[]", "authtype"); ("protocol", "https");
            ("host", "chatgpt.com");
            ("path", "backend-api/codex/sites/git/../etc");
          ]));
  check "format bytes" (Subcommand_logic.format_bytes 2048 = "2.0 KB");
  check "format elapsed" (Subcommand_logic.format_elapsed_s 3661 = "1h01m01s");

  (* exec events JSONL *)
  let line =
    Exec_events.event_to_jsonl_line
      (Exec_events.Thread_started { thread_id = "t1" })
  in
  check "thread.started json"
    (line = "{\"type\":\"thread.started\",\"thread_id\":\"t1\"}\n");
  let line =
    Exec_events.event_to_jsonl_line
      (Exec_events.Item_completed
         {
           item =
             {
               id = "item_1";
               details =
                 Exec_events.Agent_message { text = "hi \"x\""; phase = None };
             };
         })
  in
  check "agent_message json"
    (contains line "\"type\":\"agent_message\""
    && contains line "hi \\\"x\\\"");
  let line =
    Exec_events.event_to_jsonl_line
      (Exec_events.Turn_completed { usage = Exec_events.zero_usage })
  in
  check "turn.completed usage" (contains line "\"input_tokens\":0");

  (* round-5 value_parser / requires_if / env / standalone specs *)
  expect_error "profile v2 name" [ "--profile"; "a/b" ]
    "invalid --profile value `a/b`; pass a plain name such as `work`";
  expect_error "queue empty message"
    [ "queue"; "--thread"; "t"; "--message"; "" ]
    "a value is required for '--message <TEXT>' but none was supplied";
  expect_error "migrate thread uuid" [ "migrate-rollouts"; "--thread"; "nope" ]
    "invalid character: expected an optional prefix of `urn:uuid:` \
     followed by [0-9a-fA-F-], found `n` at 1";
  expect_error "migrate mib range"
    [ "migrate-rollouts"; "--max-mib-per-second"; "0" ] "0 is not in 1..";
  expect_error "migrate mib digit"
    [ "migrate-rollouts"; "--max-mib-per-second"; "x" ]
    "invalid digit found in string";
  expect_error "app-server listen" [ "app-server"; "--listen"; "bogus" ]
    "unsupported --listen URL `bogus`";
  expect_error "app-server listen ws"
    [ "app-server"; "--listen"; "ws://localhost" ]
    "invalid websocket --listen URL";
  expect_error "startup client info missing field"
    [
      "app-server"; "--print-startup-config"; "--startup-client-info"; "{}";
    ]
    "missing field `name`";
  expect_error "mcp env pair" [ "mcp"; "add"; "srv"; "--env"; "NOEQUALS"; "--"; "cmd" ]
    "environment entries must be in KEY=VALUE form";
  expect_error "remote-transport direct requires aws"
    [
      "exec-server"; "--remote"; "https://example.com"; "--environment-id";
      "env1"; "--remote-transport"; "direct";
    ]
    "--aws-sigv4";
  expect_error "tcp-tunnel port zero"
    [ "tcp-tunnel"; "--environment-id"; "e"; "--port"; "0" ]
    "number would be zero for non-zero type";
  expect_error "tcp-tunnel target addr"
    [ "tcp-tunnel"; "--target"; "localhost:22"; "--token-file"; "f" ]
    "invalid socket address syntax";
  let m =
    expect_parsed "execpolicy allow hyphen"
      [ "execpolicy"; "check"; "-r"; "r.toml"; "-weird"; "--flag" ]
  in
  check "execpolicy command tokens"
    (Clap.get_positionals m "command" = [ "-weird"; "--flag" ]);
  (match Clap.parse Spec.logs_client_command [ "--level"; "INFO" ] with
  | Parsed m -> check "logs level ignore_case" (Clap.get_one m "level" = Some "info")
  | _ -> check "logs level ignore_case" false);
  (match Clap.parse Spec.sandbox_setup_command [ "--elevated" ] with
  | Error msg ->
      check "sandbox setup group required"
        (contains msg "the following required arguments were not provided")
  | _ -> check "sandbox setup group required" false);
  (match
     Clap.parse Spec.standalone_app_server_command
       [ "--session-source"; " VSCode " ]
   with
  | Parsed m ->
      check "session source normalised"
        (Clap.get_one m "session_source" = Some "vscode")
  | _ -> check "session source normalised" false);
  Unix.putenv "CODEX_EXEC_SERVER_EXIT_ON_STDIN_CLOSE" "true";
  expect_error "env exit-on-stdin-close requires remote" [ "exec-server" ]
    "--remote";
  Unix.putenv "CODEX_EXEC_SERVER_EXIT_ON_STDIN_CLOSE" "false";
  check "exit class clap" (Subcommand_logic.exit_code_of_class Subcommand_logic.Exit_clap_error = 2);
  check "exit class signal"
    (Subcommand_logic.exit_code_of_class
       (Subcommand_logic.Exit_child_status { code = None; signal = Some 9 })
     = 137);

  (* Round 6: feedback archive + plugin bundle CLI semantics.
     Cases transcribed from upstream tests/wording; not run under
     the no-debug hard rule, compile-checked only. *)
  check "no feedback subcommand"
    (not Feedback_bundle.feedback_cli_subcommand_exists);
  check "feedback save guard order"
    (Feedback_bundle.feedback_save_guard ~is_absolute:false ~exists:true
       ~has_parent:false
     = Error "feedback save path must be absolute");
  check "archive basename traversal"
    (Feedback_bundle.feedback_archive_basename "../.." = "attachment");
  check "archive entry numbering"
    (Feedback_bundle.feedback_archive_entry_name ~index:3
       ~filename:"a/b\\c.log"
     = "attachments/0003/c.log");
  check "optional append at cap omitted"
    (Feedback_bundle.feedback_append_decision
       ~role:Feedback_bundle.Role_images ~index:128
       ~limits:Feedback_bundle.feedback_archive_default_limits
       ~remaining:100 ~buffer_len:1 ~manifest_len_with_entry:2
     = Feedback_bundle.Append_omitted_optional);
  check "diagnostics raw proxy value"
    (Feedback_bundle.feedback_diagnostics_text
       [ ("HTTPS_PROXY", "https://user:password@proxy.example:443") ]
     = Some
         "Connectivity diagnostics\n\n- Proxy environment variables are \
          set and may affect connectivity.\n  - HTTPS_PROXY = \
          https://user:password@proxy.example:443");
  check "rollout custom rename"
    (Feedback_bundle.rollout_append_decision ~filename:"x/y.jsonl"
       ~content_type:(Some "application/jsonl") ~buffer_len:1
       ~max_bytes:10 ~existing:[]
     = Feedback_bundle.Rollout_append_as "custom-rollout-0.jsonl");
  check "plugin selection mismatch"
    (match
       Feedback_bundle.parse_plugin_selection ~plugin:"sample@debug"
         ~marketplace_name:(Some "other")
     with
     | Error msg -> contains msg "belongs to marketplace `debug`"
     | Ok _ -> false);
  check "plugin selection requires marketplace"
    (Feedback_bundle.parse_plugin_selection ~plugin:"sample"
       ~marketplace_name:None
     = Error
         "plugin requires --marketplace unless passed as \
          <plugin>@<marketplace>");
  check "bundle url http rejected in release"
    (not
       (Feedback_bundle.bundle_download_url_allowed ~scheme:"http"
          ~host:(Feedback_bundle.Host_domain "localhost")
          ~allow_loopback_http:false));
  check "detached signature uppercase sha rejected"
    (match
       Feedback_bundle.detached_signature_guard
         ~algorithm:"RSA_PKCS1_SHA256"
         ~sha256:(String.make 64 'A') ~signature_b64_len:10
         ~signature_decoded_len:5 ~key_id:"k"
     with
     | Error Feedback_bundle.Malformed_metadata -> true
     | _ -> false);
  check "tar escape rejected"
    (match
       Feedback_bundle.checked_tar_output_path ~destination:"/tmp/x"
         ~entry_display:"../evil" ~windows:false
         [ Feedback_bundle.Tar_parent_dir; Feedback_bundle.Tar_normal "evil" ]
     with
     | Error msg -> contains msg "escapes extraction root"
     | Ok _ -> false);
  check "subcommand inventory count"
    (Feedback_bundle.subcommand_count = 29);
  check "plugin runtime exit anyhow"
    (Feedback_bundle.plugin_runtime_error_exit = 1);

  (* round 7: bundle download / update presentation + clap corners *)
  expect_error "help with value" [ "--help=x" ]
    "error: unexpected value 'x' for '--help'";
  expect_error "version with value" [ "--version=x" ]
    "error: unexpected value 'x' for '--version'";
  (match parse [ "queue"; "--help" ] with
  | Help text ->
      check "queue cd heading"
        (contains text "Local server options (without --remote):");
      check "queue hides model" (not (contains text "--model"))
  | _ -> check "queue --help is Help" false);
  check "anyhow chain single"
    (Bundle_update.anyhow_error_lines [ "boom" ] = [ "Error: boom" ]);
  check "anyhow chain context"
    (Bundle_update.anyhow_error_lines [ "outer"; "inner" ]
     = [ "Error: outer"; ""; "Caused by:"; "    inner" ]);
  check "daemon output json field order"
    (Bundle_update.daemon_update_output_json
       {
         Bundle_update.status = Bundle_update.Unsupported;
         managed_codex_path = "/h/bin/codex";
         installed_version = None;
         running_version = Some "1.2.3";
         message = "m";
       }
     = "{\"status\":\"unsupported\",\"managedCodexPath\":\"/h/bin/codex\",\"installedVersion\":null,\"runningVersion\":\"1.2.3\",\"message\":\"m\"}");
  check "upgrade failure suppresses json"
    (let pres =
       Bundle_update.marketplace_upgrade_presentation ~json:true
         ~marketplace_name:None
         {
           Bundle_update.selected = [ "a" ];
           upgraded_roots = [ "/r" ];
           errors = [ ("a", "nope") ];
         }
     in
     pres.Bundle_update.exit_code = 1
     && List.for_all
          (fun (stream, _) -> stream = Bundle_update.Stderr)
          pres.Bundle_update.lines);
  check "doctor warning exits 0"
    ((Bundle_update.doctor_presentation
        (Bundle_update.Doctor_report
           { overall_fail = false; rendered = "r" }))
       .Bundle_update.exit_code
     = 0);
  check "verification failure line"
    (contains
       (Bundle_update.archive_verification_error_line ~plugin_id:"p@m"
          ~version:"1" Feedback_bundle.Signature_mismatch)
       "failed archive verification: archive signature does not verify");

  (* round-8 live-exec semantics (compiled, not run under hard rule) *)
  check "helper role launcher after arg0"
    (Pipeline_drivers.resolve_helper_role ~os:"linux" ~argv0:"codex"
       ~args:[ "--codex-run-as-sandbox-launcher" ]
     = Pipeline_drivers.Role_sandbox_launcher
     && Pipeline_drivers.resolve_helper_role ~os:"linux"
          ~argv0:"/x/codex-linux-sandbox"
          ~args:[ "--codex-run-as-sandbox-launcher" ]
        = Pipeline_drivers.Role_linux_sandbox
     && Pipeline_drivers.resolve_helper_role ~os:"windows" ~argv0:"codex"
          ~args:[ "--codex-run-as-arg0-exec-helper" ]
        = Pipeline_drivers.Role_main);
  check "installer guards order"
    (Pipeline_drivers.check_installer_guards ~script:"CODEX_INSTALL_DAEMON_ONLY"
       ~guard:"CODEX_INSTALL_IF_LATEST" ~daemon_owned_root:true
     = Error
         "standalone installer does not support CODEX_INSTALL_IF_LATEST \
          guarded updates");
  check "stderr tail ring"
    (let tail = Pipeline_drivers.stderr_tail_create () in
     Pipeline_drivers.stderr_tail_push tail (String.make 3000 'a');
     Pipeline_drivers.stderr_tail_push tail "bc";
     String.length (Pipeline_drivers.stderr_tail_contents tail) = 2048
     && Pipeline_drivers.stderr_tail_contents tail
        = String.make 2046 'a' ^ "bc");
  check "tar checked path"
    (Pipeline_drivers.checked_tar_output_path ~os:"linux" ~destination:"/d"
       "./a/b.txt"
     = Ok "/d/a/b.txt"
     && (match
           Pipeline_drivers.checked_tar_output_path ~os:"linux" ~destination:"/d"
             "../evil"
         with
        | Error (Pipeline_drivers.Unpack_invalid _) -> true
        | _ -> false));
  check "bundle limit clamp"
    (Pipeline_drivers.bundle_effective_limit (Some (200 * 1024 * 1024))
     = 100 * 1024 * 1024);
  check "daemon skip priority"
    (Pipeline_drivers.daemon_skip_gate ~workload_identity:true
       ~access_token_present:true ~exec_server_url_present:true
     = Pipeline_drivers.Skip_workload_identity);
  check "manual frames same length"
    (String.length Pipeline_drivers.manual_update_frame
     = String.length Pipeline_drivers.manual_check_frame);
  check "platform target"
    (Pipeline_drivers.platform_target ~os:"linux" ~arch:"x86_64" ~gnu:true
     = Ok "x86_64-unknown-linux-gnu");

  check "daemon pid namespace"
    (Daemon_helper_bodies.daemon_pid_names ~codex_home:"/h"
       ~managed_codex_bin:"/h/packages/standalone/current/bin/codex"
     = ("app-server.pid", "app-server-updater.pid")
     && Daemon_helper_bodies.daemon_pid_names ~codex_home:"/h"
          ~managed_codex_bin:"/h/packages/app-server-daemon/current/bin/codex"
        = ("daemon.pid", "daemon-updater.pid"));
  check "with_extension siblings"
    (Daemon_helper_bodies.with_extension "/s/daemon.pid" "pid.lock" = "/s/daemon.pid.lock"
     && Daemon_helper_bodies.with_extension "/s/settings.json" "tmp" = "/s/settings.tmp"
     && Daemon_helper_bodies.with_extension "/s/daemon-updater.pid" "sock"
        = "/s/daemon-updater.sock");
  check "restart decision table"
    (Daemon_helper_bodies.restart_decision ~mode:Daemon_helper_bodies.Restart_if_version_changed
       ~info_version:None ~managed_version:None
     = Daemon_helper_bodies.Decision_not_ready
     && Daemon_helper_bodies.restart_decision
          ~mode:Daemon_helper_bodies.Restart_if_version_changed
          ~info_version:(Some "1") ~managed_version:(Some "1")
        = Daemon_helper_bodies.Decision_already_current
     && Daemon_helper_bodies.restart_decision ~mode:Daemon_helper_bodies.Restart_always
          ~info_version:(Some "1") ~managed_version:(Some "1")
        = Daemon_helper_bodies.Decision_restart);
  check "updater ensure marker rule"
    (Daemon_helper_bodies.ensure_updater_decision ~auto_update_enabled:true
       ~policy_allowed:true ~stable:false ~has_marker:true ~resolved_ok:true
       ~supports_loop:true ~selection_still_current:true
     = Daemon_helper_bodies.Updater_keep_and_false);
  check "pid command args"
    (Daemon_helper_bodies.pid_command_args ~kind:(Daemon_helper_bodies.Pid_app_server false)
       ~feature_overrides:[ ("b", true); ("a", false) ]
     = [ "app-server"; "--listen"; "unix://"; "--analytics-default-enabled";
         "-c"; "features.a=false"; "-c"; "features.b=true" ]
     && Daemon_helper_bodies.pid_command_env (Daemon_helper_bodies.Pid_app_server false)
        = Some ("CODEX_INTERNAL_APP_SERVER_REMOTE_CONTROL_DISABLED", "1"));
  check "helper routing table size"
    (List.length Daemon_helper_bodies.helper_routing_table = 8);
  check "arg0 exec helper missing"
    (Daemon_helper_bodies.arg0_exec_helper_decision [ "x" ]
     = Error ("missing program for exec helper", 1));
  check "daemon dispatch check ownership"
    (Daemon_helper_bodies.daemon_dispatch_of
       (Daemon_helper_bodies.Daemon_pid_update_loop (true, None))
     = Daemon_helper_bodies.Dispatch_check_ownership_silent);
  check "tar checksum roundtrip"
    (let block = Bytes.make 512 '\x00' in
     Bytes.blit_string "file.txt" 0 block 0 8;
     Bytes.blit_string "ustar\x00" 0 block 257 6;
     let sum = Daemon_helper_bodies.tar_checksum_unsigned (Bytes.to_string block) in
     Bytes.blit_string (Printf.sprintf "%06o\x00 " sum) 0 block 148 8;
     Daemon_helper_bodies.tar_checksum_valid (Bytes.to_string block)
     && Daemon_helper_bodies.tar_magic_of (Bytes.to_string block)
        = Daemon_helper_bodies.Magic_ustar);
  check "sparse classify gnu unsupported"
    (Daemon_helper_bodies.tar_classify ~type_char:'S' ~header_size:10L ~pax:None
     = Daemon_helper_bodies.Class_unsupported "GNUSparse");
  check "sparse expand holes"
    (Daemon_helper_bodies.expand_sparse ~real_size:6L
       [ { Daemon_helper_bodies.sp_offset = 2L; sp_size = 2L } ] "ab"
     = "\x00\x00ab\x00\x00");
  check "store same release fallback"
    (let reads = ref 0 in
     let effects : Daemon_helper_bodies.store_effects =
       {
         (* Guard read sees [before]; the post-error re-read sees a
            concurrent same-release install (current <> before),
            which upstream store.rs recognises as success. *)
         store_read_state =
           (fun _ ->
             incr reads;
             if !reads = 1 then
               Ok (Daemon_helper_bodies.Entry_remote ("r1", Some "1"))
             else Ok (Daemon_helper_bodies.Entry_remote ("r1", Some "2")));
         store_staging_dir = (fun _ -> Ok "/staging");
         store_detach = (fun _ _ -> Ok "/backup");
         store_detached_changed = (fun _ _ -> false);
         store_rename_staged = (fun _ _ -> Error "boom");
         store_restore = (fun _ _ -> Ok ());
         store_cleanup_backup = (fun _ -> ());
         store_keep_backup = (fun b -> b ^ "/entry");
         store_warn = (fun _ -> ());
       }
     in
     Daemon_helper_bodies.replace_remote_plugin_root ~live:"/live"
       ~staged_entry:(Some "/staged")
       ~before:(Daemon_helper_bodies.Entry_remote ("r1", Some "1"))
       ~matches_same_release:(fun _ -> true) effects
     = Ok Daemon_helper_bodies.Replacement_same_release);
  check "verify absent not required"
    (let effects : Daemon_helper_bodies.verify_effects =
       {
         verify_sha256_hex = (fun _ -> Ok "");
         verify_fetch_key = (fun _ -> Error Daemon_helper_bodies.Fail_unknown_signing_key);
         verify_decode_b64 = (fun _ -> None);
         verify_rsa = (fun _ _ _ -> false);
         verify_telemetry = (fun _ _ -> ());
       }
     in
     Daemon_helper_bodies.verify_archive ~signing:Daemon_helper_bodies.Signing_absent
       ~archive_bytes:"x" ~plugin_scope:"global" effects
     = Ok `Not_required);
  check "verify digest before key fetch"
    (let fetched = ref false in
     let effects : Daemon_helper_bodies.verify_effects =
       {
         verify_sha256_hex = (fun _ -> Ok (String.make 64 'b'));
         verify_fetch_key =
           (fun _ -> fetched := true; Error Daemon_helper_bodies.Fail_unknown_signing_key);
         verify_decode_b64 = (fun s -> Some s);
         verify_rsa = (fun _ _ _ -> true);
         verify_telemetry = (fun _ _ -> ());
       }
     in
     Daemon_helper_bodies.verify_archive
       ~signing:
         (Daemon_helper_bodies.Signing_present
            {
              Daemon_helper_bodies.sm_sha256 = String.make 64 'a';
              sm_signature = "c2ln";
              sm_key_id = "k1";
              sm_algorithm = "RSA_PKCS1_SHA256";
            })
       ~archive_bytes:"x" ~plugin_scope:"global" effects
     = Error Daemon_helper_bodies.Fail_digest_mismatch
     && not !fetched);

  (* Round 10 live primitives: known-answer vectors, added but not
     run under the hard rule; compile sanity only. *)
  check "sha256 abc"
    (Codec_hash_primitives.Sha256.hex_digest "abc"
     = "ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad");
  check "crc32 check value"
    (Codec_hash_primitives.crc32 "123456789" = 0xcbf43926l);
  check "blake3 empty"
    (Codec_hash_primitives.Blake3.hash_hex ""
     = "af1349b9f5f9a1a6a0404dea36dcc9499bcb25c9adc112b7cc9a93cae41f3262");
  check "blake3 abc"
    (Codec_hash_primitives.Blake3.hash_hex "abc"
     = "6437b3ac38465133ffb63b75273a8db548c558465d79db03fd359c6cd5bd9d85");
  check "gzip roundtrip"
    (let data = String.make 5000 'x' ^ "hello hello hello" in
     Codec_hash_primitives.gzip_decode (Codec_hash_primitives.gzip_encode data)
     = Ok data);
  check "deflate roundtrip incompressible"
    (let data =
       String.init 4096 (fun i -> Char.chr ((i * 167 + 13) land 0xff))
     in
     Codec_hash_primitives.inflate (Codec_hash_primitives.deflate data) = Ok data);
  check "zlib roundtrip"
    (Codec_hash_primitives.zlib_decode (Codec_hash_primitives.zlib_encode "codex")
     = Ok "codex");
  check "pax size overrides header"
    (match
       Codec_hash_primitives.tar_resolve_sizes ~header_size:10L
         ~global_records:[] ~local_records:[ ("size", "9999") ]
         ~sparse_1_0_map_len:0
     with
     | Ok r -> r.Codec_hash_primitives.tsr_stored_len = 9999L
     | Error _ -> false);
  check "seatbelt argv fixed executable"
    (let policy =
       Codec_hash_primitives.seatbelt_build_policy
         ~profile:Codec_hash_primitives.Seatbelt_process ~roots:[]
         ~full_read:true ~full_write:false ~network_enabled:false
         ~extra_unix_sockets:[]
     in
     match Codec_hash_primitives.seatbelt_command_argv policy [ "ls" ] with
     | "/usr/bin/sandbox-exec" :: "-p" :: _ -> true
     | _ -> false);
  check "windows job kill on close flag"
    (Codec_hash_primitives.windows_job_limit_flags
       Codec_hash_primitives.windows_job_default_limits
     = Codec_hash_primitives.job_object_limit_kill_on_job_close);
  check "acl deny defeats grant"
    (let aces =
       [
         {
           Codec_hash_primitives.ace_kind = Codec_hash_primitives.Ace_allow;
           ace_sid = "S-1-5-21-1";
           ace_mask = Codec_hash_primitives.file_generic_write;
           ace_inherit_only = false;
           ace_inheritable = true;
         };
         {
           Codec_hash_primitives.ace_kind = Codec_hash_primitives.Ace_deny;
           ace_sid = "S-1-5-21-1";
           ace_mask = Codec_hash_primitives.file_generic_write;
           ace_inherit_only = false;
           ace_inheritable = true;
         };
       ]
     in
     not
       (Codec_hash_primitives.dacl_grants aces "S-1-5-21-1"
          Codec_hash_primitives.file_generic_write));

  (* Round 11 long tail: cases added, not run (hard rule). *)
  check "tls fallback protocol version"
    (Tls_deflate_sandbox.tls_should_retry_with_rustls ~is_connect:true
       ~is_timeout:false
       ~chain:
         [
           {
             Tls_deflate_sandbox.te_message = "tlsv1 alert protocol version";
             te_raw_os_error = None;
           };
         ]);
  check "tls fallback certificate veto"
    (not
       (Tls_deflate_sandbox.tls_should_retry_with_rustls ~is_connect:true
          ~is_timeout:false
          ~chain:
            [
              {
                Tls_deflate_sandbox.te_message = "bad protocol version";
                te_raw_os_error = None;
              };
              {
                Tls_deflate_sandbox.te_message = "certificate expired";
                te_raw_os_error = None;
              };
            ]));
  check "tls ca env precedence"
    (Tls_deflate_sandbox.tls_env_root_source
       [ ("CODEX_CA_CERTIFICATE", ""); ("SSL_CERT_FILE", "/tmp/ca.pem") ]
     = Tls_deflate_sandbox.Roots_env_bundle
         { env_name = "SSL_CERT_FILE"; path = "/tmp/ca.pem" });
  check "dynamic deflate roundtrip"
    (let data =
       String.concat ""
         (List.init 200 (fun i ->
              Printf.sprintf "line %d the quick brown fox\n" i))
     in
     Codec_hash_primitives.inflate (Tls_deflate_sandbox.deflate_dynamic data) = Ok data);
  check "dynamic gzip roundtrip"
    (let data = String.make 8000 'a' ^ "tail" in
     Codec_hash_primitives.gzip_decode
       (Tls_deflate_sandbox.gzip_encode_level ~level:Tls_deflate_sandbox.Deflate_default data)
     = Ok data);
  check "deflate choice stored for level none"
    (Tls_deflate_sandbox.deflate_choose_block ~level:Tls_deflate_sandbox.Deflate_none
       ~data_len:3 (Codec_hash_primitives.lz77_tokenize "abc")
     = Tls_deflate_sandbox.Block_stored);
  check "linux tmpdir binding ceiling"
    (match
       Tls_deflate_sandbox.bind_linux_policy_environment
         ~entries:
           [
             Tls_deflate_sandbox.fs_entry Tls_deflate_sandbox.Fs_special_root Tls_deflate_sandbox.Fs_read;
             Tls_deflate_sandbox.fs_entry Tls_deflate_sandbox.Fs_special_tmpdir
               Tls_deflate_sandbox.Fs_write;
           ]
         ~command_env:[ ("TMPDIR", "/tmp/work") ] ~policy_cwd:"/repo"
         ~canonical_cwd:None ~user_home:(Some "/home/u")
         ~legacy_landlock:false
     with
     | Ok (_, Some binding) ->
         binding.Tls_deflate_sandbox.lb_ceiling = Some Tls_deflate_sandbox.Fs_read
         && binding.Tls_deflate_sandbox.lb_implicit_tmpdir_root = Some "/tmp/work"
     | _ -> false);
  check "fs effective access deny glob"
    (Tls_deflate_sandbox.fs_effective_access
       [
         Tls_deflate_sandbox.fs_entry (Tls_deflate_sandbox.Fs_concrete "/repo")
           Tls_deflate_sandbox.Fs_write;
         Tls_deflate_sandbox.fs_entry (Tls_deflate_sandbox.Fs_glob "*.pem") Tls_deflate_sandbox.Fs_deny;
       ]
       "/repo/key.pem"
     = Tls_deflate_sandbox.Fs_deny);
  check "rpc not initialized"
    (match
       Tls_deflate_sandbox.rpc_dispatch Tls_deflate_sandbox.rpc_session_new ~draining:false
         ~request:
           {
             Tls_deflate_sandbox.rq_id = "1";
             rq_method = "thread/list";
             rq_experimental_reason = None;
             rq_thread_id = None;
           }
         ~handle:(fun _ -> Ok "x")
     with
     | Tls_deflate_sandbox.Rpc_error_sent err, _ -> err.Tls_deflate_sandbox.re_code = -32600
     | _ -> false);
  check "rpc turn admission recheck draining"
    (let session =
       {
         Tls_deflate_sandbox.rpc_session_new with
         Tls_deflate_sandbox.rs_initialized = true;
       }
     in
     match
       Tls_deflate_sandbox.rpc_dispatch session ~draining:true
         ~request:
           {
             Tls_deflate_sandbox.rq_id = "2";
             rq_method = "turn/start";
             rq_experimental_reason = None;
             rq_thread_id = Some "t1";
           }
         ~handle:(fun _ -> Ok "x")
     with
     | Tls_deflate_sandbox.Rpc_error_sent err, _ ->
         err.Tls_deflate_sandbox.re_data_reason = Some "serverShuttingDown"
     | _ -> false);
  check "root plan completion skips config"
    (let steps =
       Tls_deflate_sandbox.root_plan ~platform:Tls_deflate_sandbox.Platform_linux ~argv:[]
         ~outcome:(Tls_deflate_sandbox.Root_parsed (Some Dispatch.Completion))
     in
     not (List.mem Tls_deflate_sandbox.Root_load_config steps));
  check "root launcher arity"
    (Tls_deflate_sandbox.root_launcher_decision ~platform:Tls_deflate_sandbox.Platform_linux
       [ "--codex-run-as-sandbox-launcher"; "extra" ]
     = Tls_deflate_sandbox.Launcher_error
         "--codex-run-as-sandbox-launcher does not accept additional \
          arguments");


  (* Round 12: cases added, not run (hard rule). *)
  check "root interpreter tui awaited after dispatch"
    (let r =
       Root_interpreter.root_execute ~platform:Tls_deflate_sandbox.Platform_linux ~argv:[]
         ~outcome:(Tls_deflate_sandbox.Root_parsed None) (fun _ ->
           Root_interpreter.Eff_continue)
     in
     r.Root_interpreter.rr_exit_code = 0 && r.Root_interpreter.rr_tui_awaited);
  check "root interpreter guard error prevents tui"
    (let r =
       Root_interpreter.root_execute ~platform:Tls_deflate_sandbox.Platform_linux ~argv:[]
         ~outcome:(Tls_deflate_sandbox.Root_parsed None) (fun instr ->
           match instr with
           | Root_interpreter.Ri_guard_cloud_surface ->
               Root_interpreter.Eff_anyhow_error "cloud"
           | _ -> Root_interpreter.Eff_continue)
     in
     r.Root_interpreter.rr_exit_code = 1 && not r.Root_interpreter.rr_tui_awaited);
  check "precomputed root plans agree"
    (Root_interpreter.verify_precomputed_root_plans () = []);
  check "precomputed tls matrix agrees"
    (Root_interpreter.verify_precomputed_tls_matrix () = []);
  check "miniz goldens"
    (List.for_all (fun v -> v.Root_interpreter.mg_ok) (Root_interpreter.miniz_goldens_check ()));
  check "miniz deflate roundtrip level 1 and 6"
    (let data = String.make 5000 'x' ^ "hello hello hello" in
     Codec_hash_primitives.inflate (Root_interpreter.miniz_deflate ~level:1 data) = Ok data
     && Codec_hash_primitives.inflate (Root_interpreter.miniz_deflate ~level:6 data)
        = Ok data);
  check "tls env bundle adds to native roots"
    (let d =
       Root_interpreter.tls_builder_decide
         {
           Root_interpreter.tb_platform = Tls_deflate_sandbox.Platform_linux;
           tb_explicit_rustls = false;
           tb_http2_prior_knowledge = false;
           tb_macos_platform_verifier = false;
           tb_explicit_root = false;
           tb_client_identity = false;
           tb_env = [ ("CODEX_CA_CERTIFICATE", Root_interpreter.Env_utf8 "/tmp/ca.pem") ];
         }
     in
     Root_interpreter.tls_roots_tag d.Root_interpreter.td_roots = "native+env"
     && d.Root_interpreter.td_backend = Tls_deflate_sandbox.Tls_rustls);
  check "tls non-utf8 ssl cert file counts for custom trust only"
    (Root_interpreter.tls_has_custom_trust_precise
       [ ("SSL_CERT_FILE", Root_interpreter.Env_non_utf8) ]
     && Root_interpreter.tls_configured_ca_bundle
          [ ("SSL_CERT_FILE", Root_interpreter.Env_non_utf8) ]
        = None);
  check "tls fallback top message not scanned"
    (not
       (Root_interpreter.tls_should_retry_precise ~is_connect:true ~is_timeout:false
          ~top_message:"tlsv1 alert protocol version" ~source_chain:[]));
  check "tls fallback later veto kills recognised"
    (not
       (Root_interpreter.tls_chain_retryable_precise
          [
            {
              Root_interpreter.ce_message = "bad protocol version";
              ce_raw_os_error = None;
              ce_is_io_error = false;
            };
            {
              Root_interpreter.ce_message = "certificate expired";
              ce_raw_os_error = None;
              ce_is_io_error = false;
            };
          ]));
  check "der item length long form"
    (Root_interpreter.der_item_length ("\x30\x82\x01\x00" ^ String.make 256 'a')
     = Some 260);
  check "golden compare exit code class"
    (let g =
       {
         Root_interpreter.gr_case = "x";
         gr_stdout = "a";
         gr_stderr = "";
         gr_exit_code = 0;
         gr_trace = [];
       }
     in
     (Root_interpreter.golden_compare ~known_skew_surfaces:[] g
        { g with Root_interpreter.gr_exit_code = 2 })
       .Root_interpreter.gv_class
     = Root_interpreter.Diff_exit_code);

  (* differential fix round 1 (T3 cli): help ordering/layout,
     usage shapes, error wording, subcommand driver arms. *)
  let index_of hay needle =
    let n = String.length needle and h = String.length hay in
    let rec go i =
      if i + n > h then -1
      else if String.sub hay i n = needle then i
      else go (i + 1)
    in
    go 0
  in
  (match parse [ "doctor"; "--help" ] with
  | Help text ->
      check "doctor help global interleave"
        (index_of text "--config" < index_of text "--enable"
        && index_of text "--enable" < index_of text "--json"
        && index_of text "--json" < index_of text "--disable")
  | _ -> check "doctor --help is Help" false);
  (match parse [ "mcp"; "add"; "-h" ] with
  | Help text ->
      check "mcp add -h no crash, env before enable"
        (index_of text "--env <KEY=VALUE>" < index_of text "--enable"
        && index_of text "--enable" < index_of text "\n      --url <URL>"
        && index_of text "--bearer-token-env-var"
           < index_of text "--disable")
  | _ -> check "mcp add -h is Help" false);
  (match parse [ "sandbox"; "-h" ] with
  | Help text ->
      check "sandbox -h no crash"
        (contains text "Usage: codex sandbox [OPTIONS] [COMMAND]...")
  | _ -> check "sandbox -h is Help" false);
  (match parse [ "help"; "help" ] with
  | Help text ->
      check "help help page"
        (contains text "Usage: codex help [COMMAND]...")
  | _ -> check "help help is Help" false);
  (match parse [ "mcp"; "list"; "-h" ] with
  | Help text ->
      check "short help two-column"
        (contains text "--json                Output")
  | _ -> check "mcp list -h is Help" false);
  expect_error "queue missing smart usage" [ "queue" ]
    "Usage: codex queue --thread <THREAD> --message <TEXT>";
  expect_error "execpolicy missing smart usage"
    [ "execpolicy"; "check" ]
    "Usage: codex execpolicy check --rules <PATH> <COMMAND>...";
  expect_error "mcp add missing group+name" [ "mcp"; "add" ]
    "<COMMAND|--url <URL>>\n  <NAME>";
  expect_error "completion invalid shell tip" [ "completion"; "tcsh" ]
    "invalid value 'tcsh' for '[SHELL]'";
  expect_error "completion invalid shell similar"
    [ "completion"; "tcsh" ] "tip: a similar value exists: 'zsh'";
  expect_error "sandbox invalid similar tip"
    [ "--sandbox"; "read-onlyy" ]
    "tip: a similar value exists: 'read-only'";
  expect_error "conflict subject first in argv"
    [
      "--ask-for-approval";
      "never";
      "--dangerously-bypass-approvals-and-sandbox";
    ]
    "the argument '--ask-for-approval <APPROVAL_POLICY>' cannot be used \
     with '--dangerously-bypass-approvals-and-sandbox'";
  expect_error "conflict smart usage"
    [ "app-server"; "--stdio"; "--listen"; "ws://127.0.0.1:0" ]
    "Usage: codex app-server --stdio";
  expect_error "flag multiple times" [ "doctor"; "--json"; "--json" ]
    "the argument '--json' cannot be used multiple times";
  expect_error "value multiple times" [ "--model"; "a"; "--model"; "b" ]
    "the argument '--model <MODEL>' cannot be used multiple times";
  expect_error "nested unknown subcommand usage" [ "mcp"; "nosuch" ]
    "Usage: codex mcp [OPTIONS] <COMMAND>";
  (* Round 12: unknown short takes full usage; present
     positionals render required-form in smart usage. *)
  expect_error "unknown short full usage"
    [ "doctor"; "--summary"; "-Z" ] "Usage: codex doctor [OPTIONS]\n";
  expect_error "unknown long smart usage kept"
    [ "doctor"; "--summary"; "--nope" ] "Usage: codex doctor --summary\n";
  expect_error "present positional required form"
    [ "resume"; "abc"; "--nope" ]
    "Usage: codex resume <SESSION_ID> [PROMPT]";
  expect_error "present prompt required form"
    [ "review"; "prompt"; "--nope" ] "Usage: codex review <PROMPT>";
  check "review title requirement waived by prompt conflict"
    (match parse [ "review"; "--title"; "T"; "prompt" ] with
    | Parsed _ -> true
    | _ -> false);
  expect_error "review title alone requires commit"
    [ "review"; "--title"; "T" ] "--commit <SHA>";
  expect_error "sandbox missing profile command required form"
    [ "sandbox"; "-C"; "/tmp"; "echo"; "hi" ]
    "Usage: codex sandbox --permission-profile <NAME> --cd <DIR> \
     <COMMAND>...\n";
  (match
     Subcommand_driver.run Subcommand_driver.default_effects ~os:"linux"
       (expect_parsed "sandbox uninstall parse"
          [ "sandbox"; "uninstall" ])
   with
  | Subcommand_driver.Ran outcome ->
      check "sandbox uninstall windows-only"
        (outcome.exit_code = 1
        && contains outcome.stderr "only supported on Windows")
  | Not_cli_owned -> check "sandbox uninstall driver" false);
  (match
     Subcommand_driver.run Subcommand_driver.default_effects ~os:"linux"
       (expect_parsed "update parse" [ "update" ])
   with
  | Subcommand_driver.Ran outcome ->
      check "update unknown install refusal"
        (outcome.exit_code = 1
        && contains outcome.stderr "Could not detect")
  | Not_cli_owned -> check "update driver" false);
  (match
     Subcommand_driver.run
       {
         Subcommand_driver.default_effects with
         auth_status = (fun () -> Ok `Not_logged_in);
       }
       ~os:"linux"
       (expect_parsed "login status parse" [ "login"; "status" ])
   with
  | Subcommand_driver.Ran outcome ->
      check "login status not logged in"
        (outcome.exit_code = 1 && outcome.stderr = "Not logged in\n")
  | Not_cli_owned -> check "login status driver" false);
  let plan =
    Subcommand_driver.exec_startup_plan ~prompt:(Some "hello")
      ~stdin_is_terminal:false ~stdin_content:""
      ~skip_git_repo_check:false ~dangerously_bypass:false
      ~in_git_repo:false
  in
  check "exec startup stdin notice before trust"
    (plan.notices <> [] && plan.trust_error <> None
    && plan.prompt_error = None);
  (* fix round 2: bare required-subcommand groups print short
     help (stderr, exit 2); with local args the error names the
     subcommands. *)
  expect_error "bare features group short help" [ "features" ]
    "Inspect feature flags";
  expect_error "bare mcp group short help" [ "mcp" ]
    "Manage external MCP servers";
  expect_error "features with arg requires subcommand"
    [ "features"; "-c"; "a=b" ] "[subcommands: list, enable, disable, help]";
  (* fix round 2 driver arms with default effects. *)
  let driver_outcome name argv =
    match
      Subcommand_driver.run Subcommand_driver.default_effects ~os:"linux"
        (expect_parsed name argv)
    with
    | Subcommand_driver.Ran outcome -> Some outcome
    | Not_cli_owned -> None
  in
  check "mcp list empty state"
    (match driver_outcome "mcp list parse" [ "mcp"; "list" ] with
    | Some o -> o.exit_code = 0 && contains o.stdout "No MCP servers"
    | None -> false);
  check "mcp remove not found stdout exit 0"
    (match driver_outcome "mcp remove parse" [ "mcp"; "remove"; "nope" ] with
    | Some o -> o.exit_code = 0 && contains o.stdout "No MCP server named"
    | None -> false);
  check "archive not found wording"
    (match driver_outcome "archive parse" [ "archive"; "abc" ] with
    | Some o ->
        o.exit_code = 1
        && contains o.stderr "No active session found matching 'abc'."
    | None -> false);
  check "archive uuid not found wording"
    (match
       driver_outcome "archive uuid parse"
         [ "archive"; "00000000-0000-0000-0000-000000000000" ]
     with
     | Some o ->
         o.exit_code = 1 && o.stderr = "Error: failed to archive session\n"
     | None -> false);
  check "delete force name guard"
    (match
       driver_outcome "delete force parse" [ "delete"; "abc"; "--force" ]
     with
     | Some o ->
         o.exit_code = 1 && contains o.stderr "--force requires a session UUID"
     | None -> false);
  check "plugin list json empty shape"
    (match
       driver_outcome "plugin list json parse"
         [ "plugin"; "list"; "--json" ]
     with
     | Some o ->
         o.exit_code = 0
         && o.stdout = "{\n  \"installed\": [],\n  \"available\": []\n}\n"
     | None -> false);
  check "marketplace list json empty shape"
    (match
       driver_outcome "marketplace list json parse"
         [ "plugin"; "marketplace"; "list"; "--json" ]
     with
     | Some o ->
         o.exit_code = 0 && o.stdout = "{\n  \"marketplaces\": []\n}\n"
     | None -> false);
  check "queue image restricted"
    (match
       driver_outcome "queue image parse"
         [ "queue"; "--thread"; "abc"; "--message"; "hi"; "--image"; "x.png" ]
     with
     | Some o ->
         o.exit_code = 1
         && contains o.stderr "does not support image attachments"
     | None -> false);
  expect_error "forward requires closure"
    [ "exec-server"; "forward" ]
    "--remote <URL>\n  --environment-id <ID>\n  --connect <URL>";
  expect_error "client info missing field column"
    [ "app-server"; "--startup-client-info"; "{\"name\":\"x\"}" ]
    "missing field `version` at line 1 column 12";
  expect_error "pid namespace fromstr wording"
    [ "exec-server"; "--linux-sandbox-pid-namespace"; "bogus" ]
    "expected 'isolate' or 'inherit'";
  check "exec resume worktree parses hidden"
    (Clap.get_flag
       (expect_parsed "exec resume worktree parse"
          [ "exec"; "resume"; "--worktree"; "--last" ])
       "worktree");
  check "exec resume model global parses"
    (Clap.get_one
       (expect_parsed "exec resume model parse"
          [ "exec"; "resume"; "--model"; "o3"; "--last" ])
       "model"
     = Some "o3");
  check "app-server ws token guard"
    (match
       driver_outcome "app-server ws parse"
         [ "app-server"; "--ws-token-file"; "/nonexistent" ]
     with
    | Some o ->
        o.exit_code = 1 && contains o.stderr "websocket auth flags require"
    | None -> false);
  check "remote-control stop not running"
    (match
       driver_outcome "rc stop parse" [ "remote-control"; "stop" ]
     with
    | Some o ->
        o.exit_code = 0 && contains o.stdout "Remote control is not running."
    | None -> false);
  check "root guard remote reject doctor"
    (match
       Subcommand_driver.root_guard_outcome
         (expect_parsed "remote doctor parse"
            [ "--remote"; "ws://x"; "doctor" ])
     with
    | Some o ->
        o.exit_code = 1
        && contains o.stderr "only supported for interactive TUI commands"
    | None -> false);
  check "root guard unknown feature toggle"
    (match
       Subcommand_driver.root_guard_outcome
         (expect_parsed "doctor enable unknown parse"
            [ "doctor"; "--enable"; "nope_feature" ])
     with
    | Some o ->
        o.exit_code = 1
        && o.stderr = "Error: Unknown feature flag: nope_feature\n"
    | None -> false);
  check "doctor probe filesystem path silent exit"
    (match
       Subcommand_driver.run Subcommand_driver.default_effects ~os:"linux"
         (expect_parsed "doctor probe parse"
            [ "doctor"; "--probe-filesystem-path"; "/tmp" ])
     with
    | Subcommand_driver.Ran o ->
        o.exit_code = 0 && o.stdout = "" && o.stderr = ""
    | Not_cli_owned -> false);
  check "doctor probe missing path exit 2"
    (match
       Subcommand_driver.run Subcommand_driver.default_effects ~os:"linux"
         (expect_parsed "doctor probe missing parse"
            [ "doctor"; "--probe-filesystem-path"; "/nonexistent-occx-xyz" ])
     with
    | Subcommand_driver.Ran o -> o.exit_code = 2 && o.stdout = ""
    | Not_cli_owned -> false);
  (* fix round 13: help-path unrecognized subcommand has no
     similar tip; direct unknown subcommand keeps it. *)
  expect_error "help bogus no tip" [ "help"; "bogus" ]
    "error: unrecognized subcommand 'bogus'\n\nUsage: codex";
  expect_error "help mcp bogus no tip" [ "help"; "mcp"; "bogus" ]
    "error: unrecognized subcommand 'bogus'\n\nUsage: codex mcp";
  expect_error "mcp bogus keeps tip" [ "mcp"; "bogus" ]
    "tip: a similar subcommand exists: 'logout'";
  (* fix round 13: -m= / -c= are attached empty values; the
     next argv stays a positional / subcommand. *)
  check "short equals empty model"
    (let m = expect_parsed "exec -m= parse" [ "exec"; "-m="; "hi" ] in
     Clap.get_one m "model" = Some ""
     && Clap.get_positional m "prompt" = Some "hi");
  check "short equals empty config"
    (let m = expect_parsed "-c= parse" [ "-c="; "doctor" ] in
     Clap.get_all m "raw_overrides" = [ "" ]);
  check "root guard known feature toggle passes"
    (Subcommand_driver.root_guard_outcome
       (expect_parsed "doctor enable known parse"
          [ "doctor"; "--enable"; "shell_tool"; "--disable"; "collab" ])
     = None);
  check "root guard -c features anyhow"
    (match
       Subcommand_driver.root_guard_outcome
         (expect_parsed "bad override parse"
            [ "-c"; "badpair"; "features"; "list" ])
     with
    | Some o ->
        o.exit_code = 1
        && contains o.stderr "Error: Invalid override (missing '='): badpair"
    | None -> false);
  check "root guard -c doctor ignored"
    (Subcommand_driver.root_guard_outcome
       (expect_parsed "bad override doctor parse" [ "-c"; "badpair"; "doctor" ])
     = None);
  check "root guard -c archive failed-to-parse"
    (match
       Subcommand_driver.root_guard_outcome
         (expect_parsed "bad override archive parse"
            [ "-c"; "badpair"; "archive"; "nope" ])
     with
    | Some o ->
        o.exit_code = 1
        && contains o.stderr "Error: failed to parse -c overrides:"
    | None -> false);
  check "root guard remote features list name"
    (match
       Subcommand_driver.root_guard_outcome
         (expect_parsed "remote features parse"
            [ "--remote"; "ws://x"; "features"; "list" ])
     with
    | Some o -> contains o.stderr "not `codex features list`"
    | None -> false);
  check "root guard remote archive accepted"
    (Subcommand_driver.root_guard_outcome
       (expect_parsed "remote archive parse"
          [ "--remote"; "ws://x"; "archive"; "nope" ])
     = None);
  (* fix round 14: plugin add/remove valid-selection supply
     (empty-state defaults byte-exact vs oracle), plugin list
     marketplace empty shape, remote-control --no-daemon bail,
     debug prompt-input supply, doctor supply record. *)
  check "driver round14 plugin/remote/debug arms"
    (let run argv =
       Subcommand_driver.run Subcommand_driver.default_effects ~os:"linux"
         (expect_parsed "round14 parse" argv) in
     let stdout_is argv expected =
       match run argv with
       | Subcommand_driver.Ran o ->
           o.exit_code = 0 && o.stdout = expected && o.stderr = ""
       | Not_cli_owned -> false in
     let stderr_is argv expected =
       match run argv with
       | Subcommand_driver.Ran o ->
           o.exit_code = 1 && o.stdout = "" && o.stderr = expected
       | Not_cli_owned -> false in
     stdout_is [ "plugin"; "remove"; "foo@bar" ]
       "Removed plugin `foo` from marketplace `bar`.\n"
     && stdout_is [ "plugin"; "remove"; "foo@bar"; "--json" ]
          "{\n  \"pluginId\": \"foo@bar\",\n  \"name\": \"foo\",\n  \
           \"marketplaceName\": \"bar\"\n}\n"
     && stdout_is
          [ "plugin"; "remove"; "foo"; "--marketplace"; "bar"; "--json" ]
          "{\n  \"pluginId\": \"foo@bar\",\n  \"name\": \"foo\",\n  \
           \"marketplaceName\": \"bar\"\n}\n"
     && stderr_is [ "plugin"; "add"; "foo@bar" ]
          "Error: plugin `foo` was not found in marketplace `bar`\n"
     && stdout_is [ "plugin"; "list"; "--marketplace"; "bar" ]
          "No plugins found in marketplace `bar`.\n"
     && stdout_is [ "plugin"; "list" ] "No marketplace plugins found.\n"
     && stderr_is [ "remote-control"; "--no-daemon"; "start" ]
          "Error: `--no-daemon` cannot be used with a remote-control \
           subcommand\n"
     && stderr_is [ "remote-control"; "--no-daemon"; "stop" ]
          "Error: `--no-daemon` cannot be used with a remote-control \
           subcommand\n"
     && stderr_is [ "debug"; "prompt-input"; "hello" ]
          "Error: prompt construction not wired yet (owner: \
           root/provider)\n");
  (* fix round 14 clap: excess positional resembling a
     subcommand is unrecognized-subcommand (oracle-pinned:
     foo extra tips 'e', hello world stays unexpected);
     sandbox help subcommand wins over trailing COMMAND. *)
  expect_error "excess positional similar subcommand"
    [ "foo"; "extra" ]
    "error: unrecognized subcommand 'extra'\n\n  tip: a similar \
     subcommand exists: 'e'";
  expect_error "excess positional dissimilar unexpected"
    [ "hello"; "world" ] "error: unexpected argument 'world' found";
  check "sandbox help subcommand"
    (match parse [ "sandbox"; "help" ] with
     | Help text -> contains text "Usage: codex sandbox"
     | _ -> false);
  check "sandbox help uninstall"
    (match parse [ "sandbox"; "help"; "uninstall" ] with
     | Help text -> contains text "Usage: codex sandbox uninstall"
     | _ -> false);
  expect_error "sandbox help bogus no tip" [ "sandbox"; "help"; "bogus" ]
    "error: unrecognized subcommand 'bogus'\n\nUsage: codex sandbox";
  check "doctor supply record outcome"
    (let m =
       expect_parsed "doctor supply parse" [ "doctor"; "--json" ] in
     let o =
       Subcommand_driver.doctor_outcome_of_supply
         { Subcommand_driver.empty_doctor_supply with
           version = "0.0.0-test";
           codex_home = "/nonexistent-home";
           cwd = "/nonexistent-cwd" }
         m in
     o.stderr = "" && contains o.stdout "\"auth.credentials\""
     && contains o.stdout "\"network.env\"");
  (* fix round 15: doctor assembly residuals pinned vs oracle
     (empty home, NO_COLOR=1, dead proxy): the provider-auth
     detail only appears on the provider-specific arm
     (doctor.rs provider_specific_auth_check), approval policy
     renders as the AskForApproval Debug name even when root
     supplies the kebab label, and terminal.env carries the
     COLOR_ENV_VARS rows with NO_COLOR taking precedence in
     the color-output reason. *)
  check "doctor round15 auth/approval/terminal details"
    (let inputs =
       Doctor_assembly.default_inputs ~codex_home:"/nonexistent-home"
         ~cwd:"/nonexistent-cwd" ~version:"0.0.0-test" in
     let auth = Doctor_assembly.auth_check inputs in
     let auth_provider =
       Doctor_assembly.auth_check
         { inputs with
           Doctor_assembly.provider_requires_openai_auth = false } in
     let sandbox =
       Doctor_assembly.sandbox_helpers_check
         { inputs with Doctor_assembly.approval_policy = "on-request" } in
     Unix.putenv "NO_COLOR" "1";
     let terminal = Doctor_assembly.terminal_check inputs in
     (not
        (List.mem "model provider requires OpenAI auth: true" auth.details))
     && List.mem "model provider requires OpenAI auth: false"
          auth_provider.details
     && List.mem "approval policy: OnRequest" sandbox.details
     && List.mem "NO_COLOR: 1" terminal.details
     && List.mem "color output: disabled (NO_COLOR)" terminal.details);
  (* exec startup driver: stdin notice, then trust, auth last. *)
  let exec_log = ref [] in
  let exec_fx : Subcommand_driver.exec_effects =
    {
      print_err = (fun s -> exec_log := s :: !exec_log);
      stdin_is_terminal = (fun () -> false);
      read_stdin = (fun () -> Ok "");
      load_config = (fun _ -> Ok []);
      login_restrictions = (fun () -> Ok ());
      in_git_repo = (fun ~cwd:_ -> false);
      auth_ready =
        (fun () -> Error Subcommand_driver.not_logged_in_message);
    }
  in
  check "exec startup trust before auth"
    (match
       Subcommand_driver.run_exec_startup exec_fx
         (expect_parsed "exec hello parse" [ "exec"; "hello" ])
     with
    | Subcommand_driver.Exec_exit 1 ->
        let text = String.concat "" (List.rev !exec_log) in
        contains text "Reading additional input from stdin"
        && contains text "Not inside a trusted directory"
        && not (contains text "Not logged in")
    | _ -> false);
  exec_log := [];
  check "top-level review startup target validation"
    (match
       Subcommand_driver.run_exec_startup exec_fx
         (expect_parsed "review parse" [ "review" ])
     with
    | Subcommand_driver.Exec_exit 1 ->
        contains (String.concat "" (List.rev !exec_log))
          "Error: Specify --uncommitted, --base, --commit"
    | _ -> false);
  expect_error "smart usage optional positional"
    [ "exec"; "fork" ] "Usage: codex exec fork <SESSION_ID> [PROMPT]";
  expect_error "smart usage conflict optional positional"
    [ "exec"; "review"; "--uncommitted"; "--base"; "main" ]
    "Usage: codex exec review --uncommitted [PROMPT]";
  expect_error "unknown flag suggested smart usage"
    [ "doctor"; "--jso" ] "Usage: codex doctor --json";
  expect_error "unknown flag used smart usage"
    [ "doctor"; "--summary"; "--unknown" ] "Usage: codex doctor --summary";
  expect_error "unknown flag no used full usage"
    [ "doctor"; "--unknown" ] "Usage: codex doctor [OPTIONS]";
  expect_error "unexpected value smart usage"
    [ "doctor"; "--json=x" ] "Usage: codex doctor --json";
  expect_error "unknown positional full usage"
    [ "doctor"; "extra" ] "Usage: codex doctor [OPTIONS]";
  expect_error "responses proxy oidc requires all"
    [ "responses-api-proxy"; "--github-oidc" ] "--oidc-audience <AUDIENCE>";
  expect_error "forward remote aggregates required connect"
    [ "exec-server"; "forward"; "--remote"; "ws://x" ] "--connect <URL>";

  (* fix round 6: unexpected-value group alternation, missing
     gather order, conflict subject, argv-order smart usage *)
  expect_error "unexpected value group usage"
    [ "doctor"; "--summary"; "--json=x" ]
    "Usage: codex doctor <--probe-filesystem-path \
     <PROBE_FILESYSTEM_PATH>|--json|--network-only|--feedback|--summary|--all|--no-color|--ascii>";
  expect_error "unexpected value prior value arg dropped"
    [ "doctor"; "-c"; "model=x"; "--json=y" ] "Usage: codex doctor --json\n";
  expect_error "unexpected value group outside flag"
    [ "exec"; "resume"; "--all"; "--json=x" ]
    "Usage: codex exec resume --json \
     <SESSION_ID|--last|--all|--image <FILE>|PROMPT>";
  expect_error "unknown flag argv order usage"
    [ "doctor"; "--summary"; "--json"; "--unknown" ]
    "Usage: codex doctor --summary --json";
  expect_error "oidc missing gather order"
    [ "responses-api-proxy"; "--oidc-audience"; "x" ]
    "--identity-provider-id <ID>\n  --service-account-id <ID>\n  \
     --github-oidc-request-url <URL>\n  --github-oidc\n\nUsage: codex \
     responses-api-proxy --oidc-audience <AUDIENCE> \
     --identity-provider-id <ID> --service-account-id <ID> \
     --github-oidc-request-url <URL> --github-oidc";
  expect_error "oidc github present gather order"
    [ "responses-api-proxy"; "--github-oidc"; "--oidc-audience"; "x" ]
    "Usage: codex responses-api-proxy --github-oidc --oidc-audience \
     <AUDIENCE> --identity-provider-id <ID>";
  expect_error "exec-server agent identity missing order"
    [ "exec-server"; "--use-agent-identity-auth" ]
    "--environment-id <ID>\n  --remote <URL>";
  expect_error "sandbox smart usage no duplicate command"
    [ "sandbox"; "--cd"; "/tmp"; "--"; "echo" ]
    "Usage: codex sandbox --permission-profile <NAME> --cd <DIR> \
     <COMMAND>...\n";
  expect_error "mcp add bearer aggregates name"
    [ "mcp"; "add"; "--bearer-token-env-var"; "X" ]
    "<COMMAND|--url <URL>>\n  <NAME>";
  expect_error "review prompt conflict subject flag"
    [ "exec"; "review"; "--uncommitted"; "myprompt" ]
    "the argument '--uncommitted' cannot be used with '[PROMPT]'\n\n\
     Usage: codex exec review --uncommitted [PROMPT]";
  expect_error "review prompt conflict subject positional"
    [ "exec"; "review"; "myprompt"; "--uncommitted" ]
    "the argument '[PROMPT]' cannot be used with '--uncommitted'\n\n\
     Usage: codex exec review <PROMPT>";
  expect_error "resume last prompt conflict"
    [ "resume"; "--last"; "sess"; "myprompt" ]
    "the argument '--last' cannot be used with '[PROMPT]'\n\nUsage: \
     codex resume --last <SESSION_ID> [PROMPT]";
  check "login both credential sources"
    (match
       driver_outcome "login both parse"
         [ "login"; "--with-api-key"; "--with-access-token" ]
     with
    | Some o ->
        o.exit_code = 1
        && o.stderr
           = "Choose one login credential source: --with-api-key or \
              --with-access-token.\n"
    | None -> false);
  check "login api-key deprecated before stdin secret"
    (match
       driver_outcome "login api-key parse"
         [ "login"; "--with-api-key"; "--api-key"; "x" ]
     with
    | Some o ->
        o.exit_code = 1 && contains o.stderr "no longer supported"
    | None -> false);
  expect_error "global before subcommand does not satisfy requires"
    [ "exec-server"; "--remote"; "https://example.com"; "forward" ]
    "--remote <URL>\n  --environment-id <ID>\n  --connect <URL>";
  expect_error "multi image missing value display" [ "--image" ]
    "'--image <FILE>...'";
  check "arg0 temp home validation"
    (match
       Arg0.validate_codex_home_for_aliases ~codex_home:"/tmp/cli6home"
         ~temp_root:"/tmp"
     with
    | Error (_, msg) -> contains msg "Cannot create Codex helper binaries"
    | Ok () -> false);

  (* fix round 7: top-level review conversion, version line
     supply, doctor matches supply *)
  check "top-level review converts to exec review"
    (let m = expect_parsed "review convert" [ "review"; "--uncommitted" ] in
     m.Clap.command_path = [ "codex"; "exec"; "review" ]
     && Clap.present m top_level_review_marker
     && Clap.get_flag m "uncommitted");
  check "exec review not marked top-level"
    (let m =
       expect_parsed "exec review" [ "exec"; "review"; "--uncommitted" ]
     in
     m.Clap.command_path = [ "codex"; "exec"; "review" ]
     && not (Clap.present m top_level_review_marker));
  check "review help keeps review surface"
    (match parse [ "review"; "--help" ] with
    | Help t -> contains t "Usage: codex review"
    | _ -> false);
  expect_error "review unknown flag keeps review usage"
    [ "review"; "--bogus" ] "Usage: codex review";
  check "review remote rejected pre-conversion"
    (let m =
       expect_parsed "review remote"
         [ "--remote"; "ws://127.0.0.1:9"; "review" ]
     in
     match Subcommand_driver.root_guard_outcome m with
     | Some o ->
         o.exit_code = 1
         && contains o.stderr "not `codex review`"
     | None -> false);
  check "version line subcommand name"
    (match parse [ "exec"; "--version" ] with
    | Version -> version_line "codex-cli 0.0.0-test" = "codex-cli-exec 0.0.0-test"
    | _ -> false);
  check "version line root name"
    (match parse [ "--version" ] with
    | Version -> version_line "codex-cli 0.0.0-test" = "codex-cli 0.0.0-test"
    | _ -> false);
  check "doctor outcome_of_matches network-only subset"
    (let m =
       expect_parsed "doctor network" [ "doctor"; "--network-only"; "--json" ]
     in
     let inputs =
       Doctor_assembly.default_inputs ~codex_home:"/nonexistent-home"
         ~cwd:"/nonexistent-cwd" ~version:"0.0.0-test"
     in
     let _exit, stdout, stderr =
       Doctor_assembly.outcome_of_matches inputs m
     in
     stderr = "" && contains stdout "\"network.env\"" 
     && not (contains stdout "\"auth.credentials\""));
  check "plugin add requires marketplace"
    (match driver_outcome "plugin add parse" [ "plugin"; "add"; "foo" ] with
    | Some o ->
        o.exit_code = 1
        && o.stderr
           = "Error: plugin requires --marketplace unless passed as \
              <plugin>@<marketplace>\n"
    | None -> false);
  check "plugin remove marketplace mismatch"
    (match
       driver_outcome "plugin remove parse"
         [ "plugin"; "remove"; "foo@bar"; "--marketplace"; "baz" ]
     with
    | Some o ->
        o.exit_code = 1
        && contains o.stderr
             "plugin id `foo@bar` belongs to marketplace `bar`, but \
              --marketplace specified `baz`"
    | None -> false);
  expect_error "sandbox unknown flag both tips"
    [ "sandbox"; "--state-json"; "{}"; "--"; "echo"; "hi" ]
    "tip: a similar argument exists: '--sandbox-state-json'\n  tip: to \
     pass '--state-json' as a value, use '-- --state-json'";

  (* fix round 8: review custom-prompt stdin semantics, fork
     no-prompt guards, output-schema load, doctor detail order,
     migrate arms *)
  let exec_fx_git =
    { exec_fx with Subcommand_driver.in_git_repo = (fun ~cwd:_ -> true);
      auth_ready = (fun () -> Ok ()) } in
  let startup argv =
    exec_log := [];
    let result =
      Subcommand_driver.run_exec_startup exec_fx_git
        (expect_parsed "round8 startup parse" argv) in
    (result, String.concat "" (List.rev !exec_log)) in
  let proceeds argv prompt =
    match startup argv with
    | Subcommand_driver.Exec_proceed { prompt = p; _ }, text ->
        p = prompt && not (contains text "Reading additional")
    | _ -> false in
  let exits argv needle =
    match startup argv with
    | Subcommand_driver.Exec_exit 1, text -> contains text needle
    | _ -> false in
  check "review custom prompt ignores stdin, trimmed"
    (proceeds [ "review"; "  look here  " ] "look here");
  check "review empty custom prompt bails"
    (exits [ "exec"; "review"; "   " ] "Error: Review prompt cannot be empty");
  check "review commit title arg id"
    (Clap.get_one
       (expect_parsed "review title" [ "review"; "--commit"; "abc"; "--title"; "T" ])
       "commit_title"
     = Some "T"
     && proceeds [ "review"; "--commit"; "abc"; "--title"; "T" ] "");
  check "fork no prompt proceeds fork-only"
    (proceeds [ "exec"; "fork"; "00000000-0000-0000-0000-000000000000" ] "");
  check "fork ephemeral requires prompt"
    (exits
       [ "exec"; "fork"; "--ephemeral"; "00000000-0000-0000-0000-000000000000" ]
       "Error: Ephemeral forks require a prompt");
  check "fork output options require prompt"
    (exits
       [ "exec"; "fork"; "--output-last-message"; "/tmp/out";
         "00000000-0000-0000-0000-000000000000" ]
       "Error: Forking with output options requires a prompt");
  check "exec output schema missing file wording"
    (exits [ "exec"; "--output-schema"; "/nonexistent-occx-schema.json"; "hi" ]
       "Failed to read output schema file /nonexistent-occx-schema.json: \
        No such file or directory (os error 2)");
  check "doctor config/auth detail order"
    (let inputs =
       Doctor_assembly.default_inputs ~codex_home:"/nonexistent-home"
         ~cwd:"/nonexistent-cwd" ~version:"0.0.0-test" in
     let config = Doctor_assembly.config_check inputs in
     let auth = Doctor_assembly.auth_check inputs in
     (match config.details with
      | first :: _ ->
          first = "configuration scope: invocation config, including \
                   cloud-managed policy"
      | [] -> false)
     && List.mem "enabled feature flags: none" config.details
     && List.mem "feature flag overrides: none" config.details
     && List.mem "config.toml: missing" config.details
     && not
          (List.mem "model provider requires OpenAI auth: true" auth.details)
     && List.mem "auth storage mode: File" auth.details);
  check "migrate empty scan + nfs stdin guard"
    (let effects =
       { Subcommand_driver.default_effects with
         Subcommand_driver.codex_home = (fun () -> "/nonexistent-home");
         stdin_is_terminal = (fun () -> false) } in
     let run argv =
       Subcommand_driver.run effects ~os:"linux"
         (expect_parsed "migrate parse" argv) in
     (match run [ "migrate-rollouts"; "--json" ] with
      | Subcommand_driver.Ran o ->
          o.exit_code = 0 && o.stdout = "{\n  \"outcomes\": []\n}\n"
      | Not_cli_owned -> false)
     && match run [ "migrate-nfs-db" ] with
        | Subcommand_driver.Ran o ->
            o.exit_code = 1 && o.stderr = "Error: stdin is not a terminal\n"
        | Not_cli_owned -> false);

  (* fix round 9: exec launch guards, fork-only auth skip,
     fork output-schema load, last-message bound open, doctor
     supplied adoption *)
  check "exec launch guard subagents with review"
    (exits [ "exec"; "--subagents"; "review"; "--uncommitted" ]
       "Error: --subagents and --no-subagents require a fresh local exec prompt");
  check "exec launch guard cyber review"
    (exits
       [ "exec"; "--cyber-access-program"; "standard"; "review"; "--uncommitted" ]
       "Error: --cyber-access-program is not supported with `codex exec review`");
  check "exec launch guard cyber fork no prompt"
    (exits
       [ "exec"; "--cyber-access-program"; "standard"; "fork";
         "00000000-0000-0000-0000-000000000000" ]
       "Error: Forking with --cyber-access-program requires a prompt");
  check "exec launch guard memories resume"
    (exits
       [ "exec"; "--read-memories"; "resume";
         "00000000-0000-0000-0000-000000000000"; "hi" ]
       "Error: --read-memories and --no-read-memories require a fresh local");
  check "exec launch guard service tier resume"
    (exits
       [ "exec"; "--service-tier"; "fast"; "resume";
         "00000000-0000-0000-0000-000000000000"; "hi" ]
       "Error: --service-tier requires a new local prompt, fork, or review");
  check "exec launch guard cloud fork"
    (exits
       [ "exec"; "--cloud"; "fork"; "00000000-0000-0000-0000-000000000000" ]
       "Error: Cloud does not support exec fork or review");
  check "fork-only skips auth check"
    (let fx =
       { exec_fx_git with
         Subcommand_driver.auth_ready =
           (fun () -> Error Subcommand_driver.not_logged_in_message) } in
     exec_log := [];
     match
       Subcommand_driver.run_exec_startup fx
         (expect_parsed "fork only auth" [ "exec"; "fork";
           "00000000-0000-0000-0000-000000000000" ])
     with
     | Subcommand_driver.Exec_proceed _ -> true
     | _ -> false);
  check "fork with prompt loads output schema"
    (exits
       [ "exec"; "--output-schema"; "/nonexistent-occx-schema.json"; "fork";
         "00000000-0000-0000-0000-000000000000"; "hi" ]
       "Failed to read output schema file /nonexistent-occx-schema.json:");
  check "exec last-message bound open error"
    (exits
       [ "exec"; "--output-last-message"; "/nonexistent-occx-dir/out"; "hi" ]
       "Error: Failed to open last message file \"/nonexistent-occx-dir/out\": \
        No such file or directory (os error 2)");
  check "doctor supplied adoption network-only"
    (let m =
       expect_parsed "doctor supplied" [ "doctor"; "--network-only"; "--json" ]
     in
     let _exit, stdout, stderr =
       Doctor_assembly.outcome_of_matches_supplied ~version:"0.0.0-test"
         ~codex_home:"/nonexistent-home" ~cwd:"/nonexistent-cwd"
         ~auth_mode:"none" ~enabled_feature_flags:[] m
     in
     stderr = "" && contains stdout "\"network.env\""
     && not (contains stdout "\"auth.credentials\""));

  (* fix round 10: exec -C canonicalize, exec-server listen,
     marketplace remove/upgrade, execpolicy directory read,
     debug models compact JSON *)
  check "exec missing -C bails before trust"
    (exits [ "exec"; "-C"; "/nonexistent-occx-dir"; "hi" ]
       "Error: No such file or directory (os error 2)");
  check "exec missing -C review bails"
    (exits
       [ "exec"; "-C"; "/nonexistent-occx-dir"; "review"; "--uncommitted" ]
       "Error: No such file or directory (os error 2)");
  check "exec -C file canonicalises"
    (match startup [ "exec"; "-C"; "/etc/hosts"; "hi" ] with
     | Subcommand_driver.Exec_proceed { prompt = "hi"; _ }, _ -> true
     | _ -> false);
  check "driver round10 arms"
    (let run argv =
       Subcommand_driver.run Subcommand_driver.default_effects ~os:"linux"
         (expect_parsed "round10 parse" argv) in
     let is_error argv needle =
       match run argv with
       | Subcommand_driver.Ran o ->
           o.exit_code = 1 && contains o.stderr needle
       | Not_cli_owned -> false in
     is_error [ "exec-server"; "--listen"; "bogus" ]
       "unsupported --listen URL `bogus`; expected `ws://IP:PORT`, \
        `stdio`, or `stdio-mux`"
     && is_error [ "exec-server"; "--listen"; "ws://bogus" ]
          "invalid websocket --listen URL `ws://bogus`"
     && (match run [ "exec-server"; "--listen"; "stdio" ] with
         | Not_cli_owned -> true
         | Ran _ -> false)
     && is_error [ "plugin"; "marketplace"; "remove"; "nope" ]
          "marketplace `nope` is not configured or installed"
     && is_error [ "plugin"; "marketplace"; "upgrade"; "nope" ]
          "marketplace `nope` is not configured as a Git marketplace"
     && (match run [ "plugin"; "marketplace"; "upgrade" ] with
         | Subcommand_driver.Ran o ->
             o.exit_code = 0
             && o.stdout = "No configured Git marketplaces to upgrade.\n"
         | Not_cli_owned -> false)
     && is_error
          [ "execpolicy"; "check"; "--rules"; "/tmp"; "--"; "ls" ]
          "Is a directory (os error 21)");
  check "debug models compact json"
    (let effects =
       { Subcommand_driver.default_effects with
         Subcommand_driver.debug_models =
           (fun ~bundled:_ ->
             Ok "{\n  \"models\": [{\"slug\": \"a b\"}]\n}\n") } in
     match
       Subcommand_driver.run effects ~os:"linux"
         (expect_parsed "debug models parse" [ "debug"; "models" ])
     with
     | Subcommand_driver.Ran o ->
         o.stdout = "{\"models\":[{\"slug\":\"a b\"}]}\n"
     | Not_cli_owned -> false);

  (* fix round 11: mcp add/remove name validation + add-output
     hint shape, marketplace add source guards, clap
     requires-url singular/group ordering *)
  expect_error "mcp bearer requires url singular"
    [ "mcp"; "add"; "x"; "--bearer-token-env-var"; "TOK"; "--"; "/bin/true" ]
    "error: the following required argument was not provided: url\n\n\
     Usage: codex [OPTIONS] [PROMPT]";
  expect_error "mcp oauth secret missing order"
    [ "mcp"; "add"; "x"; "--oauth-client-secret"; "s" ]
    "--oauth-client-id <CLIENT_ID>\n  <COMMAND|--url <URL>>";
  check "driver round11 mcp/marketplace arms"
    (let run argv =
       Subcommand_driver.run Subcommand_driver.default_effects ~os:"linux"
         (expect_parsed "round11 parse" argv) in
     let is_error argv needle =
       match run argv with
       | Subcommand_driver.Ran o ->
           o.exit_code = 1 && contains o.stderr needle
       | Not_cli_owned -> false in
     is_error [ "mcp"; "add"; "bad name!"; "--"; "/bin/true" ]
       "invalid server name 'bad name!'"
     && is_error [ "mcp"; "remove"; "bad name!" ] "invalid server name"
     && is_error [ "plugin"; "marketplace"; "add"; "" ]
          "marketplace source must not be empty"
     && is_error [ "plugin"; "marketplace"; "add"; "nope" ]
          "invalid marketplace source format"
     && is_error [ "plugin"; "marketplace"; "add"; "a/b/c" ]
          "invalid marketplace source format"
     && is_error
          [ "plugin"; "marketplace"; "add"; "--ref"; "main";
            "./nope-occx-dir" ]
          "--ref is only supported for git marketplace sources"
     && is_error [ "plugin"; "marketplace"; "add"; "./nope-occx-dir" ]
          "failed to resolve local marketplace source path: No such file"
     && is_error [ "plugin"; "marketplace"; "add"; "/tmp" ]
          "marketplace root does not contain a supported manifest"
     && is_error
          [ "plugin"; "marketplace"; "add"; "--sparse"; "x"; "/tmp" ]
          "--sparse is only supported for git marketplace sources"
     && is_error [ "plugin"; "marketplace"; "add"; "owner/repo" ]
          "marketplace install not wired yet (owner: config)");
  check "mcp add stdio output has no login hint"
    (let effects =
       { Subcommand_driver.default_effects with
         Subcommand_driver.mcp_add =
           (fun _ ->
             Ok
               "Added global MCP server 'x'.\n\
                MCP server may or may not require login. Run `codex mcp \
                login x` to login.\n") } in
     match
       Subcommand_driver.run effects ~os:"linux"
         (expect_parsed "mcp add stdio parse"
            [ "mcp"; "add"; "x"; "--"; "/bin/true" ])
     with
     | Subcommand_driver.Ran o ->
         o.stdout = "Added global MCP server 'x'.\n"
     | Not_cli_owned -> false);

  check "git-credential capability/store/ineligible"
    (let run stdin argv =
       let effects =
         { Subcommand_driver.default_effects with
           Subcommand_driver.read_stdin = (fun () -> Ok stdin) } in
       Subcommand_driver.run effects ~os:"linux"
         (expect_parsed "git-credential parse" argv) in
     (match run "" [ "git-credential"; "capability" ] with
      | Subcommand_driver.Ran o ->
          o.exit_code = 0
          && o.stdout = "version 0\ncapability authtype\n"
      | Not_cli_owned -> false)
     && (match run "protocol=https\n\n" [ "git-credential"; "store" ] with
         | Subcommand_driver.Ran o -> o.exit_code = 0 && o.stdout = ""
         | Not_cli_owned -> false)
     && (match
           run "capability[]=authtype\nprotocol=https\nhost=example.com\n\n"
             [ "git-credential"; "get" ]
         with
         | Subcommand_driver.Ran o -> o.exit_code = 0 && o.stdout = ""
         | Not_cli_owned -> false)
     && match
          run
            "capability[]=authtype\nprotocol=https\nhost=chatgpt.com\n\
             path=backend-api/codex/sites/git/x\n\n"
            [ "git-credential"; "get" ]
        with
        | Subcommand_driver.Ran o ->
            o.exit_code = 0 && o.stdout = "quit=true\n"
        | Not_cli_owned -> false);

  (* round-13: executable root, daemon/remote-control entry,
     TLS record/X.509/HKDF, miniz flushing + byte goldens.
     Added under the no-debug hard rule; not run this round. *)
  check "anyhow chain rendering"
    (Executable_backend.render_anyhow_debug
       (Executable_backend.anyhow_context "outer" (Executable_backend.anyhow "inner"))
     = "outer\n\nCaused by:\n    inner");
  check "remote control disabled env exact 1"
    (fst
       (Executable_backend.take_remote_control_disabled_env_pure
          [ (Executable_backend.remote_control_disabled_env_var, "1") ])
     && not
          (fst
             (Executable_backend.take_remote_control_disabled_env_pure
                [ (Executable_backend.remote_control_disabled_env_var, "true") ])));
  check "sandbox launcher arity"
    (match
       Executable_backend.sandbox_launcher_decide ~os:"linux"
         ~args:[ "--codex-run-as-sandbox-launcher"; "extra" ]
         ~linux_sandbox_exe:None
     with
    | Executable_backend.Launcher_arity_error _ -> true
    | _ -> false);
  check "daemon feature alias precedence"
    (match
       Executable_backend.daemon_feature_overrides ~action:"start"
         ~known_feature:(fun n -> Some n)
         [
           ("imagegenext", Executable_backend.Tv_bool true);
           ("image_generation", Executable_backend.Tv_bool false);
         ]
     with
    | Ok [ ("image_generation", false) ] -> true
    | _ -> false);
  check "daemon unknown feature wording"
    (match
       Executable_backend.daemon_feature_overrides ~action:"restart"
         ~known_feature:(fun _ -> None)
         [ ("nope", Executable_backend.Tv_bool true) ]
     with
    | Error e ->
         e.Executable_backend.ae_message
         = "daemon restart requires a boolean feature toggle: nope"
    | Ok _ -> false);
  check "remote-control no-daemon subcommand bail"
    (match
       Executable_backend.run_remote_control
         {
           Executable_backend.rcf_progress = (fun _ -> Ok ());
           rcf_daemon_eligible = (fun () -> Ok true);
           rcf_run_foreground = (fun ~json:_ -> Ok ());
           rcf_start_daemon = (fun () -> Ok None);
           rcf_start_daemon_detached_restricted = false;
           rcf_enable_on_socket = (fun _ -> Ok "");
           rcf_ensure_ready = (fun () -> Ok "");
           rcf_stop_daemon = (fun () -> Ok "");
           rcf_start_pairing = (fun () -> Ok "");
           rcf_print = (fun _ -> ());
           rcf_os = "linux";
         }
         ~json:false ~no_daemon:true ~subcommand:Executable_backend.Rc_start
     with
    | Error _ -> true
    | Ok () -> false);
  check "tls record roundtrip"
    (match
       Executable_backend.tls_record_encode Executable_backend.Ct_handshake "hello"
     with
    | Ok wire -> (
        match Executable_backend.tls_record_decode wire with
        | Ok (record, "") -> record.Executable_backend.tr_payload = "hello"
        | _ -> false)
    | Error _ -> false);
  check "tls alert name"
    (Executable_backend.tls_alert_name 48 = "unknown_ca");
  check "dns wildcard one label"
    (Executable_backend.dns_name_matches ~pattern:"*.example.com"
       ~host:"a.example.com"
     && not
          (Executable_backend.dns_name_matches ~pattern:"*.example.com"
             ~host:"a.b.example.com"));
  check "hkdf expand label length"
    (String.length
       (Executable_backend.hkdf_expand_label ~secret:(String.make 32 '\x01')
          ~label:"key" ~context:"" ~length:16)
     = 16);
  check "miniz code lengths kraft"
    (let lengths =
       Executable_backend.miniz_code_lengths ~max_bits:15 [| 10; 5; 3; 1; 1 |]
     in
     Array.fold_left
       (fun acc l -> acc +. (2. ** float_of_int (-l)))
       0. lengths
     <= 1.0);
  check "byte goldens all match"
    (List.for_all
       (fun v -> v.Root_interpreter.gv_divergences = [])
       (Executable_backend.byte_goldens_check ()));
  check "miniz flushed roundtrip"
    (Executable_backend.miniz_flushed_roundtrip ~level:6
       (String.make 5000 'a' ^ "hello hello hello"));

  (* round-14: TLS record protection + ECDSA/Ed25519 links,
     published-vector goldens, cli-owned root arms.
     Added under the no-debug hard rule; not run this round. *)
  check "crypto goldens all match"
    (List.for_all snd (Crypto_dispatch.crypto_goldens_check ()));
  check "tls13 record protect/unprotect roundtrip"
    (let layer =
       Crypto_dispatch.record_layer_create Crypto_dispatch.Tls_aes_128_gcm_sha256
         ~send_secret:(String.make 32 '\x02')
         ~recv_secret:(String.make 32 '\x02')
     in
     match
       Crypto_dispatch.record_layer_send layer Executable_backend.Ct_application_data "hello"
     with
     | Ok wire -> (
         match Crypto_dispatch.record_layer_recv layer wire with
         | Ok (Executable_backend.Ct_application_data, "hello") -> true
         | _ -> false)
     | Error _ -> false);
  check "tls13 chacha record padding stripped"
    (let keys =
       Crypto_dispatch.traffic_keys_of_secret Crypto_dispatch.Tls_chacha20_poly1305_sha256
         (String.make 32 '\x03')
     in
     match
       Crypto_dispatch.protect_record Crypto_dispatch.Tls_chacha20_poly1305_sha256 keys
         ~seq:0L ~padding:8 Executable_backend.Ct_handshake "abc"
     with
     | Ok wire -> (
         match
           Crypto_dispatch.unprotect_record Crypto_dispatch.Tls_chacha20_poly1305_sha256
             keys ~seq:0L wire
         with
         | Ok (Executable_backend.Ct_handshake, "abc") -> true
         | _ -> false)
     | Error _ -> false);
  check "ecdsa p256 generator-key verify"
    (let curve = Crypto_dispatch.curve_p256 in
     let digest = Codec_hash_primitives.Sha256.digest "occx" in
     (* d = 1, k = 1: r = Gx mod n, s = e + r (mod n). *)
     let r =
       Crypto_dispatch.bn_mod curve.Crypto_dispatch.ec_gx curve.Crypto_dispatch.ec_n
     in
     let e = Codec_hash_primitives.Bignum.of_bytes_be digest in
     let s = Crypto_dispatch.bn_addmod e r curve.Crypto_dispatch.ec_n in
     Crypto_dispatch.ecdsa_verify curve
       ~public_key:(Crypto_dispatch.ec_generator curve) ~digest ~r ~s);
  check "x25519 small-order rejected"
    (Crypto_dispatch.x25519 ~scalar:(String.make 32 '\x01')
       ~u_coordinate:(String.make 32 '\x00')
     = None);
  check "reject remote wording"
    (match
       Crypto_dispatch.reject_remote_mode ~remote:(Some "ws://h:1")
         ~remote_auth_token_env:None ~subcommand:"doctor"
     with
     | Error e ->
         e.Executable_backend.ae_message
         = "`--remote ws://h:1` is only supported for interactive TUI \
            commands, not `codex doctor`"
     | Ok () -> false);
  check "feature toggles order"
    (Crypto_dispatch.feature_toggles_to_overrides ~known_feature:(fun _ -> true)
       ~enable:[ "a" ] ~disable:[ "b" ]
     = Ok [ "features.a=true"; "features.b=false" ]);
  check "wiring manifest covers all arms"
    (List.length Crypto_dispatch.wiring_manifest = 29);

  (* round-15: P-521 chain/CertificateVerify, miniz goldens v2,
     Windows/macOS arm semantics, root effect-body plan.
     Added under the no-debug hard rule; not run this round. *)
  check "p521 goldens all match"
    (List.for_all snd (P521_miniz_platform.p521_goldens_check ()));
  check "miniz goldens v2 all match"
    (List.for_all
       (fun v -> v.Root_interpreter.gv_divergences = [])
       (P521_miniz_platform.schedule_goldens_check ()));
  check "miniz schedule model discipline"
    (P521_miniz_platform.schedule_model_check ());
  check "platform goldens all match"
    (List.for_all snd (P521_miniz_platform.platform_goldens_check ()));
  check "root goldens all match"
    (List.for_all snd (P521_miniz_platform.root_goldens_check ()));
  check "root spec coverage complete"
    (P521_miniz_platform.spec_coverage_complete ());

  (* round-16: executable root driver, live bodies, deflate
     optimal parse, TLS precision corners.
     Added under the no-debug hard rule; not run this round. *)
  check "live goldens all match"
    (List.for_all snd (Executable_bodies_tls.live_goldens_check ()));
  check "root16 goldens all match"
    (List.for_all snd (Executable_bodies_tls.root_goldens_check ()));
  check "deflate goldens all match"
    (List.for_all snd (Executable_bodies_tls.deflate_goldens_check ()));
  check "precision goldens all match"
    (List.for_all snd (Executable_bodies_tls.precision_goldens_check ()));
  check "driver trace complete shape"
    (Executable_bodies_tls.driver_trace_complete [ 1; 2; 3; 4; 5; 6; 7; 8; 9; 10; 11 ]);
  check "optimal parse not worse than lazy"
    (Executable_bodies_tls.lazy_vs_optimal_gap "abcabcabcabc" >= 0);

  (* round-17: integrator handoff, crate goldens, precision
     corners, differential scan registry.
     Added under the no-debug hard rule; not run this round. *)
  check "root17 goldens all match"
    (List.for_all snd (Handoff_goldens_scan.integrator_handoff_check ()));
  check "goldens17 all match"
    (List.for_all snd (Handoff_goldens_scan.capture_goldens_check ()));
  check "precision17 goldens all match"
    (List.for_all snd (Handoff_goldens_scan.clap_surface_rules_check ()));
  check "scan17 goldens all match"
    (List.for_all snd (Handoff_goldens_scan.scan_registry_check ()));
  check "scan registry 55 entries" (Handoff_goldens_scan.scan_entry_count = 55);
  check "arm registry complete"
    (Handoff_goldens_scan.registry_complete Handoff_goldens_scan.expected_registry);

  (* round-18: bin/main final handoff, integration-test
     live semantics, insta snap goldens, insta precision,
     scan registry expansion.
     Added under the no-debug hard rule; not run this round. *)
  check "root18 goldens all match"
    (List.for_all snd (Snapshot_tests_handoff.bin_main_handoff_check ()));
  check "live18 goldens all match"
    (List.for_all snd (Snapshot_tests_handoff.integration_tests_check ()));
  check "goldens18 all match"
    (List.for_all snd (Snapshot_tests_handoff.insta_snapshots_check ()));
  check "precision18 goldens all match"
    (List.for_all snd (Snapshot_tests_handoff.insta_assertions_check ()));
  check "scan18 goldens all match"
    (List.for_all snd (Snapshot_tests_handoff.scan_help_snapshots_check ()));
  check "scan registry 112 entries"
    (Snapshot_tests_handoff.scan_entry_count_all = 112);
  check "snap goldens 27 files" (Snapshot_tests_handoff.snap_golden_count = 27);
  check "integration tests 288"
    (Snapshot_tests_handoff.integration_test_count = 288);


  (* fix16: upstream cli unit-test semantics subset (doctor /
     mcp / plugin / marketplace / exec-cli / main main-paths).
     Assertions mirror upstream input->output/status/error
     semantics, not test shape. *)
  let module Probe = Doctor_probe_plans in
  check "unit overall_status_prefers_fail"
    (Doctor.overall_status
       [
         Doctor.check ~id:"a" ~category:"config" ~status:Doctor.Warning
           ~summary:"warning";
         Doctor.check ~id:"b" ~category:"auth" ~status:Doctor.Fail
           ~summary:"fail";
       ]
     = Doctor.Fail);
  check "unit startup_warning_counts_group_known_sources"
    (Probe.startup_warning_count_details
       [
         "Skipped loading 2 skill(s) due to invalid SKILL.md files.";
         "[features].codex_hooks is deprecated. Use [features].hooks \
          instead.";
         "plugin example failed to load";
         "MCP server example failed to start";
       ]
     = [
         "startup warnings: 4";
         "startup warning skills: 1";
         "startup warning hooks: 1";
         "startup warning plugins: 1";
         "startup warning MCP: 1";
         "startup warning deprecated: 1";
       ]);
  check "unit websocket_error_detail categories no wire values"
    (List.map Probe.websocket_error_detail
       [
         Probe.Ws_transport_http "403 Forbidden";
         Probe.Ws_transport_network;
         Probe.Ws_transport_build;
         Probe.Ws_api_status "401 Unauthorized";
         Probe.Ws_stream;
         Probe.Ws_response_incomplete;
         Probe.Ws_retryable;
         Probe.Ws_rate_limit_exceeded;
         Probe.Ws_rate_limit;
         Probe.Ws_invalid_request;
         Probe.Ws_invalid_audio_input;
         Probe.Ws_model_not_found;
         Probe.Ws_invalid_prompt;
         Probe.Ws_content_policy_violation;
         Probe.Ws_access_program_not_enabled;
         Probe.Ws_strong_session_required;
         Probe.Ws_cyber_policy;
         Probe.Ws_bio_policy;
         Probe.Ws_misalignment_policy_violation;
       ]
     = [
         "handshake transport error: http 403 Forbidden: [redacted]";
         "handshake transport error: network error: [redacted]";
         "handshake transport error: request build error: [redacted]";
         "handshake API error: 401 Unauthorized [redacted]";
         "handshake stream error: [redacted]";
         "handshake error: incomplete response: [redacted]";
         "handshake error: retryable error: [redacted]";
         "handshake error: rate limit exceeded: [redacted]";
         "handshake error: rate limit: [redacted]";
         "handshake error: invalid request: [redacted]";
         "handshake error: invalid audio input: [redacted]";
         "handshake error: model not found: [redacted]";
         "handshake error: invalid prompt: [redacted]";
         "handshake error: content policy violation";
         "handshake error: access program not enabled";
         "handshake error: stronger sign-in required";
         "handshake error: cyber policy: [redacted]";
         "handshake error: bio policy: [redacted]";
         "handshake error: misalignment policy violation: [redacted]";
       ]
    && Probe.close_reason_detail "private-close-reason"
       = "present (redacted)");
  check "unit redacted_json_report sanitizes details"
    (let report =
       Doctor.report_from_checks ~generated_at:"0s since unix epoch"
         ~codex_version:"0.0.0"
         [
           Doctor.with_details
             (Doctor.check ~id:"system.environment" ~category:"system"
                ~status:Doctor.Ok_status ~summary:"OS language en-US")
             [
               "VISUAL: code --wait";
               "EDITOR: env AWS_ACCESS_KEY_ID=AKIAEXAMPLE vim";
               "LESS: -FRX";
             ];
           Doctor.with_details
             (Doctor.check ~id:"mcp.config" ~category:"mcp"
                ~status:Doctor.Warning
                ~summary:"MCP configuration has optional issues")
             [
               "optional reachability failed: remote: \
                https://user:pass@example.com/mcp?x=abc (connect \
                failed)";
               "duplicate: one";
               "duplicate: two";
               "freeform note";
             ];
         ]
     in
     let json = Doctor.report_to_json report in
     (not (contains json "user:pass"))
     && (not (contains json "x=abc"))
     && (not (contains json "AKIAEXAMPLE"))
     && (not (contains json "code --wait"))
     && contains json "https://example.com/mcp"
     && contains json "\"VISUAL\": \"set\""
     && contains json "\"duplicate\": ["
     && contains json "\"notes\": [");
  let mcp_http ~required ~probe ?bearer () : Probe.mcp_server_descriptor
      =
    {
      Probe.server_name = "srv";
      enabled = true;
      disabled_reason = false;
      required;
      transport =
        Probe.Mcp_streamable_http
          {
            url = "http://127.0.0.1:9/mcp";
            bearer_token_env_var = bearer;
            header_env_vars = [];
            probe;
          };
    }
  in
  let mcp_stdio ?(local = true) ?cwd ?(env_vars = [])
      ?(resolves = Ok ()) ~required command :
      Probe.mcp_server_descriptor =
    {
      Probe.server_name = "srv";
      enabled = true;
      disabled_reason = false;
      required;
      transport =
        Probe.Mcp_stdio
          {
            command;
            env_keys = [];
            env_vars;
            cwd;
            local_environment = local;
            cwd_exists = true;
            command_resolves = resolves;
          };
    }
  in
  let no_env _ = false in
  check "unit mcp_check_ignores_disabled_servers"
    (let d =
       Probe.mcp_check_from_servers ~env_present:no_env
         [
           {
             (mcp_http ~required:true ~probe:(Error "connect failed")
                ~bearer:"CODEX_DOCTOR_DISABLED_MCP_TOKEN" ())
             with
             Probe.enabled = false;
           };
         ]
     in
     d.Probe.mcp_status = Probe.Status_ok
     && d.Probe.mcp_summary
        = "MCP configuration is locally consistent"
     && List.mem "disabled servers: 1" d.Probe.mcp_details
     && List.for_all
          (fun detail ->
            (not (contains detail "CODEX_DOCTOR_DISABLED_MCP_TOKEN"))
            && not (contains detail "reachability failed"))
          d.Probe.mcp_details);
  check "unit mcp_check_warns_for_optional_http_reachability"
    (let d =
       Probe.mcp_check_from_servers ~env_present:no_env
         [ mcp_http ~required:false ~probe:(Error "connect failed") () ]
     in
     d.Probe.mcp_status = Probe.Status_warning
     && d.Probe.mcp_summary = "MCP configuration has optional issues"
     && d.Probe.mcp_remediation
        = Some
            "Check that the MCP server is running and its URL is \
             reachable. Alternatively, disable the affected server."
     && List.exists
          (fun detail ->
            contains detail "optional reachability failed: srv:")
          d.Probe.mcp_details);
  check "unit mcp_check_reports_both_missing_token_and_unreachable"
    (let d =
       Probe.mcp_check_from_servers ~env_present:no_env
         [
           mcp_http ~required:true ~probe:(Error "connect failed")
             ~bearer:"CODEX_DOCTOR_MISSING_MCP_TOKEN" ();
         ]
     in
     d.Probe.mcp_status = Probe.Status_fail
     && d.Probe.mcp_remediation
        = Some
            "Set the missing MCP env vars. Check that the MCP server \
             is running and its URL is reachable. Alternatively, \
             disable the affected server.");
  check "unit mcp_check_fails_required_remote_stdio_env_var"
    (let d =
       Probe.mcp_check_from_servers ~env_present:no_env
         [
           mcp_stdio ~required:true
             ~env_vars:
               [
                 {
                   Probe.env_var_name = "REMOTE_ONLY_TOKEN";
                   remote_source = true;
                 };
               ]
             "/bin/echo";
         ]
     in
     d.Probe.mcp_status = Probe.Status_fail
     && List.exists
          (fun detail ->
            contains detail
              "env_vars entry `REMOTE_ONLY_TOKEN` uses source \
               `remote`, which requires remote MCP stdio")
          d.Probe.mcp_details);
  check "unit mcp_check_does_not_probe_environment_stdio_on_host"
    (let d =
       Probe.mcp_check_from_servers ~env_present:no_env
         [
           mcp_stdio ~required:true ~local:false
             ~cwd:"C:\\plugins\\demo"
             ~env_vars:
               [
                 {
                   Probe.env_var_name = "REMOTE_ONLY_TOKEN";
                   remote_source = true;
                 };
               ]
             ~resolves:(Error "not found on PATH")
             "remote-only-command";
         ]
     in
     d.Probe.mcp_status = Probe.Status_ok
     && d.Probe.mcp_summary
        = "MCP configuration is locally consistent");
  check "unit mcp_check_fails_required_missing_stdio_command"
    (let d =
       Probe.mcp_check_from_servers ~env_present:no_env
         [
           mcp_stdio ~required:true
             ~resolves:(Error "not found on PATH")
             "definitely-missing-codex-doctor-mcp";
         ]
     in
     d.Probe.mcp_status = Probe.Status_fail
     && d.Probe.mcp_summary
        = "MCP configuration has failing required inputs or \
           reachability"
     && d.Probe.mcp_remediation
        = Some
            "Correct the listed MCP server configuration errors. \
             Alternatively, disable the affected server."
     && List.exists
          (fun detail ->
            contains detail
              "stdio command \"definitely-missing-codex-doctor-mcp\" \
               is not resolvable")
          d.Probe.mcp_details);
  check "unit mcp_check_validates_remote_stdio_cwd"
    (let missing =
       {
         (mcp_stdio ~required:true ~local:false "echo") with
         Probe.server_name = "missing";
       }
     in
     let relative =
       {
         (mcp_stdio ~required:true ~local:false ~cwd:"relative" "echo")
         with
         Probe.server_name = "relative";
       }
     in
     let d =
       Probe.mcp_check_from_servers ~env_present:no_env
         [ missing; relative ]
     in
     d.Probe.mcp_status = Probe.Status_fail
     && List.mem "missing: remote stdio requires an explicit cwd"
          d.Probe.mcp_details
     && List.mem
          "relative: remote stdio cwd is not absolute (relative)"
          d.Probe.mcp_details);
  check "unit stored_auth_validation semantics"
    (let api_key_auth =
       {
         Probe.empty_stored_auth with
         Probe.auth_mode = Some Probe.Api_key;
       }
     in
     Probe.stored_auth_issues api_key_auth no_env
     = [ "API key auth is missing an API key" ]
     && Probe.stored_auth_issues api_key_auth
          (fun name -> name = "OPENAI_API_KEY")
        = []
     && Probe.stored_auth_issues Probe.empty_stored_auth no_env
        = [
            "ChatGPT auth is missing token data";
            "ChatGPT auth is missing refresh metadata";
          ]
     && Probe.stored_auth_mode
          {
            Probe.empty_stored_auth with
            Probe.personal_access_token = Some "pat";
          }
        = "personal_access_token"
     && Probe.stored_auth_issues
          {
            Probe.empty_stored_auth with
            Probe.auth_mode = Some Probe.Personal_access_token;
          }
          no_env
        = [
            "personal access token auth is missing a personal access \
             token";
          ]);
  check "unit provider_reachability mode and plans"
    (let mode = Probe.provider_auth_reachability_mode_from_auth in
     let api_key_auth =
       {
         Probe.empty_stored_auth with
         Probe.auth_mode = Some Probe.Api_key;
       }
     in
     let chatgpt_auth =
       {
         Probe.empty_stored_auth with
         Probe.auth_mode = Some Probe.Chatgpt;
       }
     in
     mode ~requires_openai_auth:true ~provider_env_key:None
       ~provider_base_url:None ~env_present:no_env
       ~stored_auth:(Some api_key_auth)
     = Probe.Api_key_mode
     && mode ~requires_openai_auth:true ~provider_env_key:None
          ~provider_base_url:(Some "https://custom.example/v1")
          ~env_present:(fun n -> n = "OPENAI_API_KEY")
          ~stored_auth:(Some chatgpt_auth)
        = Probe.Chatgpt_mode
     && mode ~requires_openai_auth:true
          ~provider_env_key:(Some "OPENAI_API_KEY")
          ~provider_base_url:(Some "https://custom.example/v1")
          ~env_present:(fun n -> n = "OPENAI_API_KEY")
          ~stored_auth:(Some chatgpt_auth)
        = Probe.Api_key_mode
     &&
     let azure =
       Probe.provider_reachability_plan_from_parts
         ~mode:Probe.Not_required ~provider_id:"azure"
         ~provider_name:"azure"
         ~provider_base_url:
           (Some "https://example.openai.azure.com/openai/v1")
         ~provider_query_params:None ~is_amazon_bedrock:false
         ~is_azure_responses_provider:true
         ~chatgpt_base_url:"https://chatgpt.com/backend-api/"
     in
     azure.Probe.description = "provider auth"
     && (match azure.Probe.endpoints with
        | [ e ] ->
            e.Probe.label = "azure API"
            && e.Probe.url
               = "https://example.openai.azure.com/openai/v1/responses"
            && e.Probe.required && e.Probe.route_probe_url = None
        | _ -> false)
     &&
     let custom =
       Probe.provider_reachability_plan_from_parts
         ~mode:Probe.Chatgpt_mode ~provider_id:"custom"
         ~provider_name:"Custom"
         ~provider_base_url:(Some "https://example.com/openai/v1/")
         ~provider_query_params:(Some [ ("api-version", "2026-01-01") ])
         ~is_amazon_bedrock:false ~is_azure_responses_provider:false
         ~chatgpt_base_url:"https://chatgpt.com/backend-api/"
     in
     (match custom.Probe.endpoints with
     | [ e ] ->
         e.Probe.url
         = "https://example.com/openai/v1/responses?api-version=2026-01-01"
         && e.Probe.route_probe_url
            = Some
                "https://example.com/openai/v1/models?api-version=2026-01-01"
     | _ -> false)
     &&
     let bedrock =
       Probe.provider_reachability_plan_from_parts
         ~mode:Probe.Not_required ~provider_id:"amazon-bedrock"
         ~provider_name:"Amazon Bedrock"
         ~provider_base_url:
           (Some
              "https://bedrock-runtime.us-east-1.amazonaws.com/openai/v1")
         ~provider_query_params:None ~is_amazon_bedrock:true
         ~is_azure_responses_provider:false
         ~chatgpt_base_url:"https://chatgpt.com/backend-api/"
     in
     (match bedrock.Probe.endpoints with
     | [ e ] -> e.Probe.route_probe_url = None
     | _ -> false)
     &&
     let api_key_plan =
       Probe.provider_reachability_plan_from_parts
         ~mode:Probe.Api_key_mode ~provider_id:"openai"
         ~provider_name:"OpenAI" ~provider_base_url:None
         ~provider_query_params:None ~is_amazon_bedrock:false
         ~is_azure_responses_provider:false
         ~chatgpt_base_url:"https://chatgpt.com/backend-api/"
     in
     (match api_key_plan.Probe.endpoints with
     | [ e ] ->
         e.Probe.url = "https://api.openai.com/v1/responses"
         && e.Probe.route_probe_url
            = Some "https://api.openai.com/v1/models"
     | _ -> false)
     && (match Probe.default_reachability_plan.Probe.endpoints with
        | [ e ] ->
            e.Probe.label = "ChatGPT"
            && e.Probe.url
               = "https://chatgpt.com/backend-api/codex/responses"
            && e.Probe.route_probe_url = None
        | _ -> false)
     && Probe.provider_reachability_outcome ~required_failures:0
          ~warnings:1
        = ( Probe.Status_warning,
            "provider endpoint checks returned warnings" )
     && Probe.provider_reachability_outcome ~required_failures:1
          ~warnings:0
        = ( Probe.Status_fail,
            "one or more required provider endpoints are unreachable \
             over HTTP" )
     && Probe.route_probe_outcome_of_status (Ok 404)
        = Probe.Route_fail "HTTP 404"
     && Probe.route_probe_outcome_of_status (Ok 401)
        = Probe.Route_ok "HTTP 401");
  check "unit rollout_stats plain and compressed files"
    (Probe.is_rollout_file "rollout-2026-05-13T00-00-00-test.jsonl"
     && Probe.is_rollout_file
          "rollout-2026-05-13T00-00-00-test.jsonl.zst"
     && not (Probe.is_rollout_file "not-a-rollout.jsonl.zst")
     && not
          (Probe.is_rollout_file
             "rollout-2026-05-13T01-00-00-compressed.jsonl.zst.tmp")
     && Probe.rollout_stats_details
          ~active:{ Probe.files = 3; total_bytes = 15; error = None }
          ~archived:{ Probe.files = 1; total_bytes = 4; error = None }
        = [
            "active rollout files: 3 files, 15 total bytes, 5 average \
             bytes";
            "archived rollout files: 1 files, 4 total bytes, 4 \
             average bytes";
          ]);
  check "unit executable_path_exists rejects non-executable"
    (Probe.executable_path_exists ~unix:true "/tmp/x"
       (Probe.Metadata_file 0o600)
     <> Ok ()
     && Probe.executable_path_exists ~unix:true "/tmp/x"
          (Probe.Metadata_file 0o700)
        = Ok ());
  check "unit should_enable_color respects terminal inputs"
    (Probe.should_enable_color ~no_color_flag:false ~no_color_env:false
       ~term:(Some "xterm-256color") ~stdout_is_tty:true
       ~stream_supports_color:true
     && not
          (Probe.should_enable_color ~no_color_flag:true
             ~no_color_env:false ~term:(Some "xterm-256color")
             ~stdout_is_tty:true ~stream_supports_color:true)
     && not
          (Probe.should_enable_color ~no_color_flag:false
             ~no_color_env:true ~term:(Some "xterm-256color")
             ~stdout_is_tty:true ~stream_supports_color:true)
     && not
          (Probe.should_enable_color ~no_color_flag:false
             ~no_color_env:false ~term:(Some "dumb") ~stdout_is_tty:true
             ~stream_supports_color:true)
     && not
          (Probe.should_enable_color ~no_color_flag:false
             ~no_color_env:false ~term:(Some "xterm-256color")
             ~stdout_is_tty:false ~stream_supports_color:true));
  let term_inputs ?(env = [ ("TERM", "xterm-256color") ]) () :
      Probe.terminal_check_inputs =
    {
      Probe.terminal_name = "unknown";
      term_is_dumb = false;
      term_program = None;
      terminal_version = None;
      term = Some "xterm-256color";
      multiplexer = None;
      env_value = (fun name -> List.assoc_opt name env);
      env_present = (fun name -> List.mem_assoc name env);
      no_color_flag = false;
      stdin_is_terminal = true;
      stdout_is_terminal = true;
      stderr_is_terminal = true;
      stream_supports_color = true;
      terminal_size = Ok (120, 40);
      terminfo_details = [];
      terminfo_unreadable = false;
      tmux_details = [];
      windows_console_details = [];
    }
  in
  check "unit terminal_check_dumb_requires_interactive_stream"
    (let dumb stdin stdout stderr =
       Probe.terminal_check_from_inputs
         {
           (term_inputs ~env:[ ("TERM", "dumb") ] ()) with
           Probe.term_is_dumb = true;
           term = Some "dumb";
           stdin_is_terminal = stdin;
           stdout_is_terminal = stdout;
           stderr_is_terminal = stderr;
         }
     in
     (dumb false false false).Probe.terminal_status
     = Probe.Status_warning
     && (dumb false false true).Probe.terminal_status
        = Probe.Status_warning
     && (dumb false true false).Probe.terminal_status
        = Probe.Status_fail
     && (dumb true false false).Probe.terminal_status
        = Probe.Status_fail
     && (match (dumb false true false).Probe.terminal_issues with
        | [ issue ] ->
            issue.Probe.term_remedy
            = Some "set TERM to a real value, for example xterm-256color"
            && issue.Probe.term_expected
               = Some "TERM=xterm-256color or another real terminal type"
        | _ -> false)
     && (match (dumb false false false).Probe.terminal_issues with
        | [ issue ] -> issue.Probe.term_remedy = None
        | _ -> false));
  check "unit terminal_check narrow declared locale terminfo remote"
    (let narrow =
       Probe.terminal_check_from_inputs
         { (term_inputs ()) with Probe.terminal_size = Ok (79, 24) }
     in
     narrow.Probe.terminal_status = Probe.Status_warning
     && narrow.Probe.terminal_summary
        = "width 79 cols - output may wrap (recommended >=80)"
     &&
     let declared =
       Probe.terminal_check_from_inputs
         (term_inputs
            ~env:[ ("TERM", "xterm-256color"); ("COLUMNS", "60") ]
            ())
     in
     declared.Probe.terminal_status = Probe.Status_warning
     && declared.Probe.terminal_summary
        = "COLUMNS=60 - output may wrap (recommended >=80)"
     && List.mem "COLUMNS: 60" declared.Probe.terminal_details
     &&
     let locale =
       Probe.terminal_check_from_inputs
         (term_inputs
            ~env:[ ("TERM", "xterm-256color"); ("LANG", "C") ]
            ())
     in
     locale.Probe.terminal_status = Probe.Status_warning
     && locale.Probe.terminal_summary
        = "locale is not UTF-8 - unicode glyphs may render incorrectly"
     && List.mem "effective locale: C" locale.Probe.terminal_details
     &&
     let terminfo =
       Probe.terminal_check_from_inputs
         {
           (term_inputs
              ~env:
                [
                  ("TERM", "dumb");
                  ("LANG", "C");
                  ("TERMINFO", "/nonexistent-terminfo");
                ]
              ())
           with
           Probe.term_is_dumb = true;
           term = Some "dumb";
           stdin_is_terminal = false;
           stdout_is_terminal = false;
           terminfo_details =
             [ "TERMINFO: /nonexistent-terminfo (missing)" ];
           terminfo_unreadable = true;
         }
     in
     terminfo.Probe.terminal_status = Probe.Status_fail
     && terminfo.Probe.terminal_summary
        = "TERMINFO unreadable - terminal capabilities are unknown"
     &&
     let remote =
       Probe.terminal_check_from_inputs
         (term_inputs
            ~env:
              [
                ("TERM", "xterm-256color");
                ("SSH_CONNECTION", "10.0.0.1 1 10.0.0.2 22");
              ]
            ())
     in
     List.mem "SSH_CONNECTION: present" remote.Probe.terminal_details
     && List.for_all
          (fun d -> not (contains d "10.0.0.1"))
          remote.Probe.terminal_details
     &&
     let tmux =
       Probe.terminal_check_from_inputs
         { (term_inputs ()) with Probe.multiplexer = Some "tmux" }
     in
     tmux.Probe.terminal_status = Probe.Status_ok
     && tmux.Probe.terminal_summary = "terminal metadata was detected");
  check "unit color_output_summary disabled reasons"
    (Probe.color_output_summary_of_inputs
       { (term_inputs ()) with Probe.no_color_flag = true }
     = "disabled (--no-color)"
     && Probe.color_output_summary_of_inputs
          {
            (term_inputs ~env:[ ("TERM", "xterm-256color") ] ()) with
            Probe.env_present =
              (fun name -> name = "NO_COLOR" || name = "TERM");
          }
        = "disabled (NO_COLOR)"
     && Probe.color_output_summary_of_inputs
          (term_inputs ~env:[ ("TERM", "dumb") ] ())
        = "disabled (TERM=dumb)"
     && Probe.color_output_summary_of_inputs
          { (term_inputs ()) with Probe.stdout_is_terminal = false }
        = "disabled (stdout is not a terminal)");
  check "unit plugin_list broken pipe success other errors kept"
    (Effect_decisions.plugin_list_write_outcome (Ok ()) = Ok ()
     && Effect_decisions.plugin_list_write_outcome
          (Error `Broken_pipe)
        = Ok ()
     && Effect_decisions.plugin_list_write_outcome
          (Error (`Other "output failed"))
        = Error "output failed");
  check "unit marketplace sparse before after repeated"
    (let before =
       expect_parsed "sparse before"
         [
           "plugin";
           "marketplace";
           "add";
           "--sparse";
           "plugins/foo";
           "owner/repo";
         ]
     in
     let after =
       expect_parsed "sparse after"
         [
           "plugin";
           "marketplace";
           "add";
           "owner/repo";
           "--sparse";
           "plugins/foo";
         ]
     in
     let repeated =
       expect_parsed "sparse repeated"
         [
           "plugin";
           "marketplace";
           "add";
           "--sparse";
           "plugins/foo";
           "--sparse";
           "skills/bar";
           "owner/repo";
         ]
     in
     Clap.get_positional before "source" = Some "owner/repo"
     && Clap.get_all before "sparse_paths" = [ "plugins/foo" ]
     && Clap.get_positional after "source" = Some "owner/repo"
     && Clap.get_all after "sparse_paths" = [ "plugins/foo" ]
     && Clap.get_all repeated "sparse_paths"
        = [ "plugins/foo"; "skills/bar" ]);
  check "unit marketplace upgrade optional remove name"
    (let upgrade_all =
       expect_parsed "upgrade all" [ "plugin"; "marketplace"; "upgrade" ]
     in
     let upgrade_one =
       expect_parsed "upgrade one"
         [ "plugin"; "marketplace"; "upgrade"; "debug" ]
     in
     let remove =
       expect_parsed "remove one"
         [ "plugin"; "marketplace"; "remove"; "debug" ]
     in
     Clap.get_positional upgrade_all "marketplace_name" = None
     && Clap.get_positional upgrade_one "marketplace_name" = Some "debug"
     && Clap.get_positional remove "marketplace_name" = Some "debug");
  check "unit oauth_client_secret requires url and client id"
    (match
       parse
         [
           "mcp";
           "add";
           "private";
           "--oauth-client-secret";
           "cli-secret-marker";
           "--url";
           "https://example.com/mcp";
         ]
     with
    | Error msg ->
        contains msg "--oauth-client-id"
        && not (contains msg "cli-secret-marker")
    | _ -> false);
  check "unit exec resume fork isolation worktree parse"
    (let resume =
       expect_parsed "exec resume global flags"
         [
           "exec";
           "resume";
           "--last";
           "--json";
           "--model";
           "gpt-5.2-codex";
           "--skip-git-repo-check";
           "--ephemeral";
           "--ignore-user-config";
           "--ignore-rules";
           "echo prompt";
         ]
     in
     let fork =
       expect_parsed "exec fork global flags"
         [
           "exec";
           "fork";
           "session-123";
           "--json";
           "--ephemeral";
           "continue";
         ]
     in
     let isolation =
       expect_parsed "exec isolation"
         [ "exec"; "--ignore-user-config"; "--ignore-rules"; "summarize" ]
     in
     let worktree_after =
       expect_parsed "worktree after fork"
         [ "exec"; "fork"; "session-id"; "--worktree" ]
     in
     let worktree_before =
       expect_parsed "worktree before fork"
         [ "exec"; "--worktree"; "fork"; "session-id" ]
     in
     Clap.get_flag resume "ephemeral"
     && Clap.get_flag resume "ignore_user_config"
     && Clap.get_flag fork "json"
     && Clap.get_flag isolation "ignore_rules"
     && Clap.get_flag worktree_after "worktree"
     && Clap.get_flag worktree_before "worktree");
  expect_error "unit approve_for_me conflicts sandbox"
    [ "exec"; "--approve-for-me"; "--sandbox"; "read-only"; "summarize" ]
    "cannot be used with";
  check "unit main marketplace top-level and responses prompt"
    ((match parse [ "marketplace"; "list" ] with
     | Error _ -> true
     | Parsed m -> Clap.get_positional m "prompt" = Some "marketplace"
     | _ -> false)
    &&
    match parse [ "responses" ] with
    | Parsed m -> Clap.get_positional m "prompt" = Some "responses"
    | _ -> false);

  expect_error "unit profile_v2 rejects non-plain names"
    [ "--profile"; "../evil"; "doctor" ] "pass a plain name";
  expect_error "unit app_server listen invalid url"
    [ "app-server"; "--listen"; "bogus://x" ] "unsupported --listen URL";
  List.iter
    (fun (name, ok) -> check ("unit assertion registry: " ^ name) ok)
    (Unit_assertion_registry.unit_assertion_goldens_check ());
  List.iter
    (fun (name, ok) -> check ("unit assertion arm recheck: " ^ name) ok)
    (Unit_assertion_arm_recheck.unit_assertion_arm_recheck_goldens_check ());
  List.iter
    (fun (name, ok) -> check ("unit assertion outcome: " ^ name) ok)
    (Unit_assertion_outcome_ontology.unit_assertion_outcome_goldens_check ());
  List.iter
    (fun (name, ok) ->
      check ("doctor/integration/exec outcomes: " ^ name) ok)
    (Doctor_integration_exec_outcomes
     .doctor_integration_exec_goldens_check ());
  List.iter
    (fun (name, ok) ->
      check ("unit assertion failure channels: " ^ name) ok)
    (Unit_assertion_failure_channels
     .unit_assertion_failure_goldens_check ());
  List.iter
    (fun (name, ok) ->
      check ("live test failure channels: " ^ name) ok)
    (Live_test_failure_channels.live_failure_goldens_check ());
  List.iter
    (fun (name, ok) -> check ("live test stimulus: " ^ name) ok)
    (Live_test_stimulus.live_stimulus_goldens_check ());
  List.iter
    (fun (name, ok) -> check ("live test expected output: " ^ name) ok)
    (Live_test_expected_output.live_expected_goldens_check ());
  List.iter
    (fun (name, ok) -> check ("live test exit status: " ^ name) ok)
    (Live_test_exit_status.live_exit_goldens_check ());
  List.iter
    (fun (name, ok) ->
      check ("live test filesystem fixture: " ^ name) ok)
    (Live_test_filesystem_fixture.live_fs_goldens_check ());
  List.iter
    (fun (name, ok) -> check ("live test json surface: " ^ name) ok)
    (Live_test_json_surface.live_json_goldens_check ());
  List.iter
    (fun (name, ok) ->
      check ("live test process lifecycle: " ^ name) ok)
    (Live_test_process_lifecycle.live_lifecycle_goldens_check ());
  List.iter
    (fun (name, ok) ->
      check ("unit test filesystem fixture: " ^ name) ok)
    (Unit_test_filesystem_fixture.unit_fixture_goldens_check ());
  List.iter
    (fun (name, ok) ->
      check ("unit test process lifecycle: " ^ name) ok)
    (Unit_test_process_lifecycle.unit_lifecycle_goldens_check ());
  List.iter
    (fun (name, ok) -> check ("unit test json surface: " ^ name) ok)
    (Unit_test_json_surface.unit_json_goldens_check ());
  List.iter
    (fun (name, ok) -> check ("live test network surface: " ^ name) ok)
    (Live_test_network_surface.live_network_goldens_check ());
  List.iter
    (fun (name, ok) ->
      check ("live test environment surface: " ^ name) ok)
    (Live_test_environment_surface.live_environment_goldens_check ());
  List.iter
    (fun (name, ok) ->
      check ("live test configuration surface: " ^ name) ok)
    (Live_test_configuration_surface
     .live_configuration_goldens_check ());
  List.iter
    (fun (name, ok) ->
      check
        ("unit test environment/configuration surface: " ^ name)
        ok)
    (Unit_test_environment_configuration_surface
     .unit_environment_configuration_goldens_check ());
  List.iter
    (fun (name, ok) ->
      check ("unit test network surface: " ^ name) ok)
    (Unit_test_network_surface.unit_network_goldens_check ());
  List.iter
    (fun (name, ok) ->
      check ("unit test async/time surface: " ^ name) ok)
    (Unit_test_async_time_surface
     .unit_async_time_goldens_check ());
  List.iter
    (fun (name, ok) ->
      check ("live test fixture surface: " ^ name) ok)
    (Live_test_fixture_surface
     .live_fixture_goldens_check ());
  List.iter
    (fun (name, ok) ->
      check ("unit test fixture surface: " ^ name) ok)
    (Unit_test_fixture_surface
     .unit_fixture_goldens_check ());
  List.iter
    (fun (name, ok) ->
      check ("live test import surface: " ^ name) ok)
    (Live_test_import_surface
     .live_import_goldens_check ());
  List.iter
    (fun (name, ok) ->
      check ("unit test import surface: " ^ name) ok)
    (Unit_test_import_surface
     .unit_import_goldens_check ());
  List.iter
    (fun (name, ok) ->
      check ("live test attribute surface: " ^ name) ok)
    (Live_test_attribute_surface
     .live_attribute_goldens_check ());
  List.iter
    (fun (name, ok) ->
      check ("unit test attribute surface: " ^ name) ok)
    (Unit_test_attribute_surface
     .unit_attribute_goldens_check ());
  List.iter
    (fun (name, ok) ->
      check
        ("live test helper async/time surface: " ^ name)
        ok)
    (Live_test_helper_async_time_surface
     .live_helper_async_goldens_check ());
  List.iter
    (fun (name, ok) ->
      check
        ("live test helper filesystem surface: " ^ name)
        ok)
    (Live_test_helper_filesystem_surface
     .live_helper_fs_goldens_check ());
  List.iter
    (fun (name, ok) ->
      check
        ("live test helper json surface: " ^ name)
        ok)
    (Live_test_helper_json_surface
     .live_helper_json_goldens_check ());
  List.iter
    (fun (name, ok) ->
      check
        ("live test helper network surface: " ^ name)
        ok)
    (Live_test_helper_network_surface
     .live_helper_network_goldens_check ());
  List.iter
    (fun (name, ok) ->
      check
        ("live test helper env/config surface: " ^ name)
        ok)
    (Live_test_helper_environment_configuration_surface
     .live_helper_env_config_goldens_check ());
  List.iter
    (fun (name, ok) ->
      check
        ("live test helper launch surface: " ^ name)
        ok)
    (Live_test_helper_launch_surface
     .live_helper_launch_goldens_check ());
  List.iter
    (fun (name, ok) ->
      check
        ("live test helper assertion/failure surface: "
         ^ name)
        ok)
    (Live_test_helper_assertion_failure_surface
     .live_helper_assertion_failure_goldens_check ());
  List.iter
    (fun (name, ok) ->
      check
        ("live test helper text surface: " ^ name)
        ok)
    (Live_test_helper_text_surface
     .live_helper_text_goldens_check ());
  List.iter
    (fun (name, ok) ->
      check
        ("live test helper collection surface: " ^ name)
        ok)
    (Live_test_helper_collection_surface
     .live_helper_collection_goldens_check ());
  List.iter
    (fun (name, ok) ->
      check
        ("live test helper conversion surface: " ^ name)
        ok)
    (Live_test_helper_conversion_surface
     .live_helper_conversion_goldens_check ());
  List.iter
    (fun (name, ok) ->
      check
        ("live test helper control flow surface: " ^ name)
        ok)
    (Live_test_helper_control_flow_surface
     .live_helper_control_flow_goldens_check ());
  List.iter
    (fun (name, ok) ->
      check
        ("live test helper macro surface: " ^ name)
        ok)
    (Live_test_helper_macro_surface
     .live_helper_macro_goldens_check ());
  List.iter
    (fun (name, ok) ->
      check
        ("live test helper literal surface: " ^ name)
        ok)
    (Live_test_helper_literal_surface
     .live_helper_literal_goldens_check ());
  List.iter
    (fun (name, ok) ->
      check
        ("live test helper binding surface: " ^ name)
        ok)
    (Live_test_helper_binding_surface
     .live_helper_binding_goldens_check ());
  List.iter
    (fun (name, ok) ->
      check
        ("live test helper operator surface: " ^ name)
        ok)
    (Live_test_helper_operator_surface
     .live_helper_operator_goldens_check ());
  List.iter
    (fun (name, ok) ->
      check
        ("live test helper projection surface: " ^ name)
        ok)
    (Live_test_helper_projection_surface
     .live_helper_projection_goldens_check ());
  List.iter
    (fun (name, ok) ->
      check
        ("live test helper method surface: " ^ name)
        ok)
    (Live_test_helper_method_surface
     .live_helper_method_goldens_check ());
  List.iter
    (fun (name, ok) ->
      check
        ("live test helper call surface: " ^ name)
        ok)
    (Live_test_helper_call_surface
     .live_helper_call_goldens_check ());
  List.iter
    (fun (name, ok) ->
      check
        ("live test helper constructor surface: " ^ name)
        ok)
    (Live_test_helper_constructor_surface
     .live_helper_constructor_goldens_check ());
  List.iter
    (fun (name, ok) ->
      check
        ("live test helper borrow surface: " ^ name)
        ok)
    (Live_test_helper_borrow_surface
     .live_helper_borrow_goldens_check ());
  List.iter
    (fun (name, ok) ->
      check
        ("live test helper closure surface: " ^ name)
        ok)
    (Live_test_helper_closure_surface
     .live_helper_closure_goldens_check ());
  List.iter
    (fun (name, ok) ->
      check
        ("live test helper aggregate surface: " ^ name)
        ok)
    (Live_test_helper_aggregate_surface
     .live_helper_aggregate_goldens_check ());
  List.iter
    (fun (name, ok) ->
      check
        ("live test helper type surface: " ^ name)
        ok)
    (Live_test_helper_type_surface
     .live_helper_type_goldens_check ());
  List.iter
    (fun (name, ok) ->
      check
        ("live test helper postfix surface: " ^ name)
        ok)
    (Live_test_helper_postfix_surface
     .live_helper_postfix_goldens_check ());
  List.iter
    (fun (name, ok) ->
      check
        ("live test helper named entry surface: " ^ name)
        ok)
    (Live_test_helper_named_entry_surface
     .live_helper_named_entry_goldens_check ());
  List.iter
    (fun (name, ok) ->
      check
        ("live test helper pattern surface: " ^ name)
        ok)
    (Live_test_helper_pattern_surface
     .live_helper_pattern_goldens_check ());
  List.iter
    (fun (name, ok) ->
      check
        ("live test helper block surface: " ^ name)
        ok)
    (Live_test_helper_block_surface
     .live_helper_block_goldens_check ());
  List.iter
    (fun (name, ok) ->
      check
        ("live test helper bracket surface: " ^ name)
        ok)
    (Live_test_helper_bracket_surface
     .live_helper_bracket_goldens_check ());
  List.iter
    (fun (name, ok) ->
      check
        ("live test helper escape surface: " ^ name)
        ok)
    (Live_test_helper_escape_surface
     .live_helper_escape_goldens_check ());
  List.iter
    (fun (name, ok) ->
      check
        ("live test helper comment surface: " ^ name)
        ok)
    (Live_test_helper_comment_surface
     .live_helper_comment_goldens_check ());
  List.iter
    (fun (name, ok) ->
      check
        ("live test helper trailing comma surface: " ^ name)
        ok)
    (Live_test_helper_trailing_comma_surface
     .live_helper_trailing_comma_goldens_check ());
  List.iter
    (fun (name, ok) ->
      check
        ("live test helper semicolon surface: " ^ name)
        ok)
    (Live_test_helper_semicolon_surface
     .live_helper_semicolon_goldens_check ());
  List.iter
    (fun (name, ok) ->
      check
        ("live test helper colon surface: " ^ name)
        ok)
    (Live_test_helper_colon_surface
     .live_helper_colon_goldens_check ());
  List.iter
    (fun (name, ok) ->
      check
        ("live test helper equals surface: " ^ name)
        ok)
    (Live_test_helper_equals_surface
     .live_helper_equals_goldens_check ());
  List.iter
    (fun (name, ok) ->
      check
        ("live test helper pipe surface: " ^ name)
        ok)
    (Live_test_helper_pipe_surface
     .live_helper_pipe_goldens_check ());
  List.iter
    (fun (name, ok) ->
      check
        ("live test helper ampersand surface: " ^ name)
        ok)
    (Live_test_helper_ampersand_surface
     .live_helper_ampersand_goldens_check ());
  List.iter
    (fun (name, ok) ->
      check
        ("live test helper exclamation surface: " ^ name)
        ok)
    (Live_test_helper_exclamation_surface
     .live_helper_exclamation_goldens_check ());
  List.iter
    (fun (name, ok) ->
      check
        ("live test helper angle surface: " ^ name)
        ok)
    (Live_test_helper_angle_surface
     .live_helper_angle_goldens_check ());
  List.iter
    (fun (name, ok) ->
      check
        ("live test helper sigil surface: " ^ name)
        ok)
    (Live_test_helper_sigil_surface
     .live_helper_sigil_goldens_check ());
  List.iter
    (fun (name, ok) ->
      check
        ("live test helper underscore surface: " ^ name)
        ok)
    (Live_test_helper_underscore_surface
     .live_helper_underscore_goldens_check ());
  List.iter
    (fun (name, ok) ->
      check
        ("live test helper self surface: " ^ name)
        ok)
    (Live_test_helper_self_surface
     .live_helper_self_goldens_check ());
  List.iter
    (fun (name, ok) ->
      check
        ("live test helper mut surface: " ^ name)
        ok)
    (Live_test_helper_mut_surface
     .live_helper_mut_goldens_check ());
  List.iter
    (fun (name, ok) ->
      check
        ("live test helper path separator surface: " ^ name)
        ok)
    (Live_test_helper_path_separator_surface
     .live_helper_path_separator_goldens_check ());
  List.iter
    (fun (name, ok) ->
      check ("live test helper dot surface: " ^ name) ok)
    (Live_test_helper_dot_surface
     .live_helper_dot_goldens_check ());
  List.iter
    (fun (name, ok) ->
      check ("live test helper comma surface: " ^ name) ok)
    (Live_test_helper_comma_surface
     .live_helper_comma_goldens_check ());
  List.iter
    (fun (name, ok) ->
      check ("live test helper paren surface: " ^ name) ok)
    (Live_test_helper_paren_surface
     .live_helper_paren_goldens_check ());
  List.iter
    (fun (name, ok) ->
      check ("live test helper brace surface: " ^ name) ok)
    (Live_test_helper_brace_surface
     .live_helper_brace_goldens_check ());
  List.iter
    (fun (name, ok) ->
      check ("live test helper keyword surface: " ^ name) ok)
    (Live_test_helper_keyword_surface
     .live_helper_keyword_goldens_check ());
  List.iter
    (fun (name, ok) ->
      check ("live test helper glyph surface: " ^ name) ok)
    (Live_test_helper_glyph_surface
     .live_helper_glyph_goldens_check ());
  List.iter
    (fun (name, ok) ->
      check
        ("live test helper string literal surface: " ^ name)
        ok)
    (Live_test_helper_string_literal_surface
     .live_helper_string_literal_goldens_check ());
  List.iter
    (fun (name, ok) ->
      check
        ("live test helper format placeholder surface: "
         ^ name)
        ok)
    (Live_test_helper_format_placeholder_surface
     .live_helper_format_placeholder_goldens_check ());
  List.iter
    (fun (name, ok) ->
      check
        ("live test helper identifier surface: " ^ name)
        ok)
    (Live_test_helper_identifier_surface
     .live_helper_identifier_goldens_check ());
  List.iter
    (fun (name, ok) ->
      check
        ("live test helper punctuation surface: " ^ name)
        ok)
    (Live_test_helper_punctuation_surface
     .live_helper_punctuation_goldens_check ());
  List.iter
    (fun (name, ok) ->
      check
        ("live test helper usage surface: " ^ name)
        ok)
    (Live_test_helper_usage_surface
     .live_helper_usage_goldens_check ());
  List.iter
    (fun (name, ok) ->
      check
        ("live test helper signature surface: " ^ name)
        ok)
    (Live_test_helper_signature_surface
     .live_helper_signature_goldens_check ());
  List.iter
    (fun (name, ok) ->
      check
        ("live test helper context surface: " ^ name)
        ok)
    (Live_test_helper_context_surface
     .live_helper_context_goldens_check ());
  List.iter
    (fun (name, ok) ->
      check
        ("live test helper adjacency surface: " ^ name)
        ok)
    (Live_test_helper_adjacency_surface
     .live_helper_adjacency_goldens_check ());
  List.iter
    (fun (name, ok) ->
      check
        ("live test helper name surface: " ^ name)
        ok)
    (Live_test_helper_name_surface
     .live_helper_name_goldens_check ());
  List.iter
    (fun (name, ok) ->
      check
        ("live test helper layout surface: " ^ name)
        ok)
    (Live_test_helper_layout_surface
     .live_helper_layout_goldens_check ());
  List.iter
    (fun (name, ok) ->
      check
        ("live test helper bodies: " ^ name)
        ok)
    (Live_test_helper_bodies
     .live_helper_bodies_goldens_check ());
  List.iter
    (fun (name, ok) ->
      check
        ("live test helper bodies extended: " ^ name)
        ok)
    (Live_test_helper_bodies_extended
     .live_helper_bodies_extended_goldens_check ());
  List.iter
    (fun (name, ok) -> check ("sandbox argument probe: " ^ name) ok)
    (Codex_cli_sandbox_argument_probes.probes ());
  List.iter
    (fun (name, ok) -> check ("unit transcription probe: " ^ name) ok)
    (Codex_cli_unit_transcription_probes.probes ());
  List.iter
    (fun (name, ok) -> check ("unit doctor output probe: " ^ name) ok)
    (Codex_cli_unit_doctor_output_probes.probes ());
  List.iter
    (fun (name, ok) -> check ("unit pure semantic probe: " ^ name) ok)
    (Codex_cli_unit_pure_semantic_probes.probes ());
  List.iter
    (fun (name, ok) -> check ("unit exec output probe: " ^ name) ok)
    (Codex_cli_unit_exec_output_probes.probes ());
  List.iter
    (fun (name, ok) -> check ("unit main probe: " ^ name) ok)
    (Codex_cli_unit_main_probes.probes ());
  List.iter
    (fun (name, ok) -> check ("unit doctor submodule probe: " ^ name) ok)
    (Codex_cli_unit_doctor_submodule_probes.probes ());
  List.iter
    (fun (name, ok) -> check ("unit arg0 login probe: " ^ name) ok)
    (Codex_cli_unit_arg0_login_probes.probes ());
  List.iter
    (fun (name, ok) -> check ("unit doctor render probe: " ^ name) ok)
    (Codex_cli_unit_doctor_render_probes.probes ());
  List.iter
    (fun (name, ok) -> check ("unit exit marketplace probe: " ^ name) ok)
    (Codex_cli_unit_exit_marketplace_probes.probes ());
  List.iter
    (fun (name, ok) -> check ("unit desktop platform probe: " ^ name) ok)
    (Codex_cli_unit_desktop_platform_probes.probes ());
  List.iter
    (fun (name, ok) -> check ("unit exec doctor residual probe: " ^ name) ok)
    (Codex_cli_unit_exec_doctor_residual_probes.probes ());
  List.iter
    (fun (name, ok) -> check ("unit debug sandbox probe: " ^ name) ok)
    (Codex_cli_unit_debug_sandbox_probes.probes ());
  List.iter
    (fun (name, ok) -> check ("unit managed network probe: " ^ name) ok)
    (Codex_cli_unit_managed_network_probes.probes ());
  List.iter
    (fun (name, ok) -> check ("unit platform residual probe: " ^ name) ok)
    (Codex_cli_unit_platform_residual_probes.probes ());
  List.iter
    (fun (name, ok) -> check ("unit tail residual probe: " ^ name) ok)
    (Codex_cli_unit_tail_residual_probes.probes ());
  List.iter
    (fun (name, ok) -> check ("unit utils cli probe: " ^ name) ok)
    (Codex_cli_unit_utils_cli_probes.probes ());
  List.iter
    (fun (name, ok) -> check ("unit flag differential probe: " ^ name) ok)
    (Codex_cli_unit_flag_differential_probes.probes ());
  List.iter
    (fun (name, ok) -> check ("unit utils cli depth probe: " ^ name) ok)
    (Codex_cli_unit_utils_cli_depth_probes.probes ());
  List.iter
    (fun (name, ok) -> check ("unit websocket auth probe: " ^ name) ok)
    (Codex_cli_unit_websocket_auth_probes.probes ());
  List.iter
    (fun (name, ok) ->
      check ("unit execpolicy amend migration probe: " ^ name) ok)
    (Codex_cli_unit_execpolicy_amend_migration_probes.probes ());
  List.iter
    (fun (name, ok) ->
      check ("unit execpolicy policy probe: " ^ name) ok)
    (Codex_cli_unit_execpolicy_policy_probes.probes ());
  List.iter
    (fun (name, ok) ->
      check ("unit exec server config args probe: " ^ name) ok)
    (Codex_cli_unit_exec_server_config_args_probes.probes ());
  List.iter
    (fun (name, ok) ->
      check ("unit exec server auth probe: " ^ name) ok)
    (Codex_cli_unit_exec_server_auth_probes.probes ());
  Printf.printf "selftest: %d checks, %d failures\n" !checks !failures;
  if !failures > 0 then exit 1
