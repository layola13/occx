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
  expect_error "help unknown tip" [ "help"; "exce" ]
    "tip: a similar subcommand exists: 'exec'";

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
    "was provided more than once";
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
      [ "exec-server"; "--remote"; "https://x"; "--environment-id"; "e1";
        "forward"; "--connect"; "ws://127.0.0.1:9" ]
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
    (Exec_logic.prompt_with_stdin_context "hi" "ctx"
     = "hi\n\n<stdin>\nctx\n</stdin>");
  check "review target empty"
    (Exec_logic.build_review_target ~uncommitted:false ~base:None ~commit:None
       ~title:None ~prompt:(Some "  ")
     = Error "Review prompt cannot be empty");
  check "approval warning never"
    (Exec_logic.human_approval_warning ~policy:"never" ~reviewer:"user"
       ~flags_supported:true
     = []);
  check "mcp log filter"
    (Exec_logic.mcp_worker_event_suppressed ~target:"rmcp::transport::worker"
       ~message:
         "worker quit with fatal: Transport channel closed, when Client(HttpStatus { status: 401 })");
  check "blended total"
    (Exec_logic.blended_total ~input_tokens:100 ~cached_input_tokens:30
       ~output_tokens:10
     = 80);
  check "tokens separators" (Exec_logic.format_with_separators 1234567 = "1,234,567");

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
    (Cli_logic.win_path_to_wsl "C:\\Temp\\codex.zip"
     = Some "/mnt/c/Temp/codex.zip");
  check "exit status signal"
    (Cli_logic.exit_code_of_status ~code:None ~signal:(Some 9) = 137);
  check "plugin selection"
    (Cli_logic.parse_plugin_selection "sample@debug" None
     = Ok ("sample", "debug"));
  check "git credential eligible"
    (Cli_logic.git_credential_request_eligible
       [
         ("capability[]", "authtype"); ("protocol", "https");
         ("host", "chatgpt.com");
         ("path", "backend-api/codex/sites/git/repo");
       ]);
  check "git credential rejects dotdot"
    (not
       (Cli_logic.git_credential_request_eligible
          [
            ("capability[]", "authtype"); ("protocol", "https");
            ("host", "chatgpt.com");
            ("path", "backend-api/codex/sites/git/../etc");
          ]));
  check "format bytes" (Cli_logic.format_bytes 2048 = "2.0 KB");
  check "format elapsed" (Cli_logic.format_elapsed_s 3661 = "1h01m01s");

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
    [ "queue"; "--thread"; "t"; "--message"; "" ] "value cannot be empty";
  expect_error "migrate thread uuid" [ "migrate-rollouts"; "--thread"; "nope" ]
    "invalid length: expected length 32 for simple format, found 4";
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
  check "exit class clap" (Cli_logic.exit_code_of_class Cli_logic.Exit_clap_error = 2);
  check "exit class signal"
    (Cli_logic.exit_code_of_class
       (Cli_logic.Exit_child_status { code = None; signal = Some 9 })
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
    (Live_exec.resolve_helper_role ~os:"linux" ~argv0:"codex"
       ~args:[ "--codex-run-as-sandbox-launcher" ]
     = Live_exec.Role_sandbox_launcher
     && Live_exec.resolve_helper_role ~os:"linux"
          ~argv0:"/x/codex-linux-sandbox"
          ~args:[ "--codex-run-as-sandbox-launcher" ]
        = Live_exec.Role_linux_sandbox
     && Live_exec.resolve_helper_role ~os:"windows" ~argv0:"codex"
          ~args:[ "--codex-run-as-arg0-exec-helper" ]
        = Live_exec.Role_main);
  check "installer guards order"
    (Live_exec.check_installer_guards ~script:"CODEX_INSTALL_DAEMON_ONLY"
       ~guard:"CODEX_INSTALL_IF_LATEST" ~daemon_owned_root:true
     = Error
         "standalone installer does not support CODEX_INSTALL_IF_LATEST \
          guarded updates");
  check "stderr tail ring"
    (let tail = Live_exec.stderr_tail_create () in
     Live_exec.stderr_tail_push tail (String.make 3000 'a');
     Live_exec.stderr_tail_push tail "bc";
     String.length (Live_exec.stderr_tail_contents tail) = 2048
     && Live_exec.stderr_tail_contents tail
        = String.make 2046 'a' ^ "bc");
  check "tar checked path"
    (Live_exec.checked_tar_output_path ~os:"linux" ~destination:"/d"
       "./a/b.txt"
     = Ok "/d/a/b.txt"
     && (match
           Live_exec.checked_tar_output_path ~os:"linux" ~destination:"/d"
             "../evil"
         with
        | Error (Live_exec.Unpack_invalid _) -> true
        | _ -> false));
  check "bundle limit clamp"
    (Live_exec.bundle_effective_limit (Some (200 * 1024 * 1024))
     = 100 * 1024 * 1024);
  check "daemon skip priority"
    (Live_exec.daemon_skip_gate ~workload_identity:true
       ~access_token_present:true ~exec_server_url_present:true
     = Live_exec.Skip_workload_identity);
  check "manual frames same length"
    (String.length Live_exec.manual_update_frame
     = String.length Live_exec.manual_check_frame);
  check "platform target"
    (Live_exec.platform_target ~os:"linux" ~arch:"x86_64" ~gnu:true
     = Ok "x86_64-unknown-linux-gnu");

  check "daemon pid namespace"
    (Live_bodies.daemon_pid_names ~codex_home:"/h"
       ~managed_codex_bin:"/h/packages/standalone/current/bin/codex"
     = ("app-server.pid", "app-server-updater.pid")
     && Live_bodies.daemon_pid_names ~codex_home:"/h"
          ~managed_codex_bin:"/h/packages/app-server-daemon/current/bin/codex"
        = ("daemon.pid", "daemon-updater.pid"));
  check "with_extension siblings"
    (Live_bodies.with_extension "/s/daemon.pid" "pid.lock" = "/s/daemon.pid.lock"
     && Live_bodies.with_extension "/s/settings.json" "tmp" = "/s/settings.tmp"
     && Live_bodies.with_extension "/s/daemon-updater.pid" "sock"
        = "/s/daemon-updater.sock");
  check "restart decision table"
    (Live_bodies.restart_decision ~mode:Live_bodies.Restart_if_version_changed
       ~info_version:None ~managed_version:None
     = Live_bodies.Decision_not_ready
     && Live_bodies.restart_decision
          ~mode:Live_bodies.Restart_if_version_changed
          ~info_version:(Some "1") ~managed_version:(Some "1")
        = Live_bodies.Decision_already_current
     && Live_bodies.restart_decision ~mode:Live_bodies.Restart_always
          ~info_version:(Some "1") ~managed_version:(Some "1")
        = Live_bodies.Decision_restart);
  check "updater ensure marker rule"
    (Live_bodies.ensure_updater_decision ~auto_update_enabled:true
       ~policy_allowed:true ~stable:false ~has_marker:true ~resolved_ok:true
       ~supports_loop:true ~selection_still_current:true
     = Live_bodies.Updater_keep_and_false);
  check "pid command args"
    (Live_bodies.pid_command_args ~kind:(Live_bodies.Pid_app_server false)
       ~feature_overrides:[ ("b", true); ("a", false) ]
     = [ "app-server"; "--listen"; "unix://"; "--analytics-default-enabled";
         "-c"; "features.a=false"; "-c"; "features.b=true" ]
     && Live_bodies.pid_command_env (Live_bodies.Pid_app_server false)
        = Some ("CODEX_INTERNAL_APP_SERVER_REMOTE_CONTROL_DISABLED", "1"));
  check "helper routing table size"
    (List.length Live_bodies.helper_routing_table = 8);
  check "arg0 exec helper missing"
    (Live_bodies.arg0_exec_helper_decision [ "x" ]
     = Error ("missing program for exec helper", 1));
  check "daemon dispatch check ownership"
    (Live_bodies.daemon_dispatch_of
       (Live_bodies.Daemon_pid_update_loop (true, None))
     = Live_bodies.Dispatch_check_ownership_silent);
  check "tar checksum roundtrip"
    (let block = Bytes.make 512 '\x00' in
     Bytes.blit_string "file.txt" 0 block 0 8;
     Bytes.blit_string "ustar\x00" 0 block 257 6;
     let sum = Live_bodies.tar_checksum_unsigned (Bytes.to_string block) in
     Bytes.blit_string (Printf.sprintf "%06o\x00 " sum) 0 block 148 8;
     Live_bodies.tar_checksum_valid (Bytes.to_string block)
     && Live_bodies.tar_magic_of (Bytes.to_string block)
        = Live_bodies.Magic_ustar);
  check "sparse classify gnu unsupported"
    (Live_bodies.tar_classify ~type_char:'S' ~header_size:10L ~pax:None
     = Live_bodies.Class_unsupported "GNUSparse");
  check "sparse expand holes"
    (Live_bodies.expand_sparse ~real_size:6L
       [ { Live_bodies.sp_offset = 2L; sp_size = 2L } ] "ab"
     = "\x00\x00ab\x00\x00");
  check "store same release fallback"
    (let effects : Live_bodies.store_effects =
       {
         store_read_state =
           (fun _ -> Ok (Live_bodies.Entry_remote ("r1", Some "1")));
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
     Live_bodies.replace_remote_plugin_root ~live:"/live"
       ~staged_entry:(Some "/staged")
       ~before:(Live_bodies.Entry_remote ("r1", Some "1"))
       ~matches_same_release:(fun _ -> true) effects
     = Ok Live_bodies.Replacement_same_release);
  check "verify absent not required"
    (let effects : Live_bodies.verify_effects =
       {
         verify_sha256_hex = (fun _ -> Ok "");
         verify_fetch_key = (fun _ -> Error Live_bodies.Fail_unknown_signing_key);
         verify_decode_b64 = (fun _ -> None);
         verify_rsa = (fun _ _ _ -> false);
         verify_telemetry = (fun _ _ -> ());
       }
     in
     Live_bodies.verify_archive ~signing:Live_bodies.Signing_absent
       ~archive_bytes:"x" ~plugin_scope:"global" effects
     = Ok `Not_required);
  check "verify digest before key fetch"
    (let fetched = ref false in
     let effects : Live_bodies.verify_effects =
       {
         verify_sha256_hex = (fun _ -> Ok (String.make 64 'b'));
         verify_fetch_key =
           (fun _ -> fetched := true; Error Live_bodies.Fail_unknown_signing_key);
         verify_decode_b64 = (fun s -> Some s);
         verify_rsa = (fun _ _ _ -> true);
         verify_telemetry = (fun _ _ -> ());
       }
     in
     Live_bodies.verify_archive
       ~signing:
         (Live_bodies.Signing_present
            {
              Live_bodies.sm_sha256 = String.make 64 'a';
              sm_signature = "c2ln";
              sm_key_id = "k1";
              sm_algorithm = "RSA_PKCS1_SHA256";
            })
       ~archive_bytes:"x" ~plugin_scope:"global" effects
     = Error Live_bodies.Fail_digest_mismatch
     && not !fetched);

  (* Round 10 live primitives: known-answer vectors, added but not
     run under the hard rule; compile sanity only. *)
  check "sha256 abc"
    (Live_primitives.Sha256.hex_digest "abc"
     = "ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad");
  check "crc32 check value"
    (Live_primitives.crc32 "123456789" = 0xcbf43926l);
  check "blake3 empty"
    (Live_primitives.Blake3.hash_hex ""
     = "af1349b9f5f9a1a6a0404dea36dcc9499bcb25c9adc112b7cc9a93cae41f3262");
  check "blake3 abc"
    (Live_primitives.Blake3.hash_hex "abc"
     = "6437b3ac38465133ffb63b75273a8db54885f8ecc035c40c0e0a77a2c06b8a5c2");
  check "gzip roundtrip"
    (let data = String.make 5000 'x' ^ "hello hello hello" in
     Live_primitives.gzip_decode (Live_primitives.gzip_encode data)
     = Ok data);
  check "deflate roundtrip incompressible"
    (let data =
       String.init 4096 (fun i -> Char.chr ((i * 167 + 13) land 0xff))
     in
     Live_primitives.inflate (Live_primitives.deflate data) = Ok data);
  check "zlib roundtrip"
    (Live_primitives.zlib_decode (Live_primitives.zlib_encode "codex")
     = Ok "codex");
  check "pax size overrides header"
    (match
       Live_primitives.tar_resolve_sizes ~header_size:10L
         ~global_records:[] ~local_records:[ ("size", "9999") ]
         ~sparse_1_0_map_len:0
     with
     | Ok r -> r.Live_primitives.tsr_stored_len = 9999L
     | Error _ -> false);
  check "seatbelt argv fixed executable"
    (let policy =
       Live_primitives.seatbelt_build_policy
         ~profile:Live_primitives.Seatbelt_process ~roots:[]
         ~full_read:true ~full_write:false ~network_enabled:false
         ~extra_unix_sockets:[]
     in
     match Live_primitives.seatbelt_command_argv policy [ "ls" ] with
     | "/usr/bin/sandbox-exec" :: "-p" :: _ -> true
     | _ -> false);
  check "windows job kill on close flag"
    (Live_primitives.windows_job_limit_flags
       Live_primitives.windows_job_default_limits
     = Live_primitives.job_object_limit_kill_on_job_close);
  check "acl deny defeats grant"
    (let aces =
       [
         {
           Live_primitives.ace_kind = Live_primitives.Ace_allow;
           ace_sid = "S-1-5-21-1";
           ace_mask = Live_primitives.file_generic_write;
           ace_inherit_only = false;
           ace_inheritable = true;
         };
         {
           Live_primitives.ace_kind = Live_primitives.Ace_deny;
           ace_sid = "S-1-5-21-1";
           ace_mask = Live_primitives.file_generic_write;
           ace_inherit_only = false;
           ace_inheritable = true;
         };
       ]
     in
     not
       (Live_primitives.dacl_grants aces "S-1-5-21-1"
          Live_primitives.file_generic_write));

  (* Round 11 long tail: cases added, not run (hard rule). *)
  check "tls fallback protocol version"
    (Longtail.tls_should_retry_with_rustls ~is_connect:true
       ~is_timeout:false
       ~chain:
         [
           {
             Longtail.te_message = "tlsv1 alert protocol version";
             te_raw_os_error = None;
           };
         ]);
  check "tls fallback certificate veto"
    (not
       (Longtail.tls_should_retry_with_rustls ~is_connect:true
          ~is_timeout:false
          ~chain:
            [
              {
                Longtail.te_message = "bad protocol version";
                te_raw_os_error = None;
              };
              {
                Longtail.te_message = "certificate expired";
                te_raw_os_error = None;
              };
            ]));
  check "tls ca env precedence"
    (Longtail.tls_env_root_source
       [ ("CODEX_CA_CERTIFICATE", ""); ("SSL_CERT_FILE", "/tmp/ca.pem") ]
     = Longtail.Roots_env_bundle
         { env_name = "SSL_CERT_FILE"; path = "/tmp/ca.pem" });
  check "dynamic deflate roundtrip"
    (let data =
       String.concat ""
         (List.init 200 (fun i ->
              Printf.sprintf "line %d the quick brown fox\n" i))
     in
     Live_primitives.inflate (Longtail.deflate_dynamic data) = Ok data);
  check "dynamic gzip roundtrip"
    (let data = String.make 8000 'a' ^ "tail" in
     Live_primitives.gzip_decode
       (Longtail.gzip_encode_level ~level:Longtail.Deflate_default data)
     = Ok data);
  check "deflate choice stored for level none"
    (Longtail.deflate_choose_block ~level:Longtail.Deflate_none
       ~data_len:3 (Live_primitives.lz77_tokenize "abc")
     = Longtail.Block_stored);
  check "linux tmpdir binding ceiling"
    (match
       Longtail.bind_linux_policy_environment
         ~entries:
           [
             Longtail.fs_entry Longtail.Fs_special_root Longtail.Fs_read;
             Longtail.fs_entry Longtail.Fs_special_tmpdir
               Longtail.Fs_write;
           ]
         ~command_env:[ ("TMPDIR", "/tmp/work") ] ~policy_cwd:"/repo"
         ~canonical_cwd:None ~user_home:(Some "/home/u")
         ~legacy_landlock:false
     with
     | Ok (_, Some binding) ->
         binding.Longtail.lb_ceiling = Some Longtail.Fs_read
         && binding.Longtail.lb_implicit_tmpdir_root = Some "/tmp/work"
     | _ -> false);
  check "fs effective access deny glob"
    (Longtail.fs_effective_access
       [
         Longtail.fs_entry (Longtail.Fs_concrete "/repo")
           Longtail.Fs_write;
         Longtail.fs_entry (Longtail.Fs_glob "*.pem") Longtail.Fs_deny;
       ]
       "/repo/key.pem"
     = Longtail.Fs_deny);
  check "rpc not initialized"
    (match
       Longtail.rpc_dispatch Longtail.rpc_session_new ~draining:false
         ~request:
           {
             Longtail.rq_id = "1";
             rq_method = "thread/list";
             rq_experimental_reason = None;
             rq_thread_id = None;
           }
         ~handle:(fun _ -> Ok "x")
     with
     | Longtail.Rpc_error_sent err, _ -> err.Longtail.re_code = -32600
     | _ -> false);
  check "rpc turn admission recheck draining"
    (let session =
       {
         Longtail.rpc_session_new with
         Longtail.rs_initialized = true;
       }
     in
     match
       Longtail.rpc_dispatch session ~draining:true
         ~request:
           {
             Longtail.rq_id = "2";
             rq_method = "turn/start";
             rq_experimental_reason = None;
             rq_thread_id = Some "t1";
           }
         ~handle:(fun _ -> Ok "x")
     with
     | Longtail.Rpc_error_sent err, _ ->
         err.Longtail.re_data_reason = Some "serverShuttingDown"
     | _ -> false);
  check "root plan completion skips config"
    (let steps =
       Longtail.root_plan ~platform:Longtail.Platform_linux ~argv:[]
         ~outcome:(Longtail.Root_parsed (Some Dispatch.Completion))
     in
     not (List.mem Longtail.Root_load_config steps));
  check "root launcher arity"
    (Longtail.root_launcher_decision ~platform:Longtail.Platform_linux
       [ "--codex-run-as-sandbox-launcher"; "extra" ]
     = Longtail.Launcher_error
         "--codex-run-as-sandbox-launcher does not accept additional \
          arguments");


  (* Round 12: cases added, not run (hard rule). *)
  check "root interpreter tui awaited after dispatch"
    (let r =
       Round12.root_execute ~platform:Longtail.Platform_linux ~argv:[]
         ~outcome:(Longtail.Root_parsed None) (fun _ ->
           Round12.Eff_continue)
     in
     r.Round12.rr_exit_code = 0 && r.Round12.rr_tui_awaited);
  check "root interpreter guard error prevents tui"
    (let r =
       Round12.root_execute ~platform:Longtail.Platform_linux ~argv:[]
         ~outcome:(Longtail.Root_parsed None) (fun instr ->
           match instr with
           | Round12.Ri_guard_cloud_surface ->
               Round12.Eff_anyhow_error "cloud"
           | _ -> Round12.Eff_continue)
     in
     r.Round12.rr_exit_code = 1 && not r.Round12.rr_tui_awaited);
  check "precomputed root plans agree"
    (Round12.verify_precomputed_root_plans () = []);
  check "precomputed tls matrix agrees"
    (Round12.verify_precomputed_tls_matrix () = []);
  check "miniz goldens"
    (List.for_all (fun v -> v.Round12.mg_ok) (Round12.miniz_goldens_check ()));
  check "miniz deflate roundtrip level 1 and 6"
    (let data = String.make 5000 'x' ^ "hello hello hello" in
     Live_primitives.inflate (Round12.miniz_deflate ~level:1 data) = Ok data
     && Live_primitives.inflate (Round12.miniz_deflate ~level:6 data)
        = Ok data);
  check "tls env bundle adds to native roots"
    (let d =
       Round12.tls_builder_decide
         {
           Round12.tb_platform = Longtail.Platform_linux;
           tb_explicit_rustls = false;
           tb_http2_prior_knowledge = false;
           tb_macos_platform_verifier = false;
           tb_explicit_root = false;
           tb_client_identity = false;
           tb_env = [ ("CODEX_CA_CERTIFICATE", Round12.Env_utf8 "/tmp/ca.pem") ];
         }
     in
     Round12.tls_roots_tag d.Round12.td_roots = "native+env"
     && d.Round12.td_backend = Longtail.Tls_rustls);
  check "tls non-utf8 ssl cert file counts for custom trust only"
    (Round12.tls_has_custom_trust_precise
       [ ("SSL_CERT_FILE", Round12.Env_non_utf8) ]
     && Round12.tls_configured_ca_bundle
          [ ("SSL_CERT_FILE", Round12.Env_non_utf8) ]
        = None);
  check "tls fallback top message not scanned"
    (not
       (Round12.tls_should_retry_precise ~is_connect:true ~is_timeout:false
          ~top_message:"tlsv1 alert protocol version" ~source_chain:[]));
  check "tls fallback later veto kills recognised"
    (not
       (Round12.tls_chain_retryable_precise
          [
            {
              Round12.ce_message = "bad protocol version";
              ce_raw_os_error = None;
              ce_is_io_error = false;
            };
            {
              Round12.ce_message = "certificate expired";
              ce_raw_os_error = None;
              ce_is_io_error = false;
            };
          ]));
  check "der item length long form"
    (Round12.der_item_length ("\x30\x82\x01\x00" ^ String.make 256 'a')
     = Some 260);
  check "golden compare exit code class"
    (let g =
       {
         Round12.gr_case = "x";
         gr_stdout = "a";
         gr_stderr = "";
         gr_exit_code = 0;
         gr_trace = [];
       }
     in
     (Round12.golden_compare ~known_skew_surfaces:[] g
        { g with Round12.gr_exit_code = 2 })
       .Round12.gv_class
     = Round12.Diff_exit_code);

  (* round-13: executable root, daemon/remote-control entry,
     TLS record/X.509/HKDF, miniz flushing + byte goldens.
     Added under the no-debug hard rule; not run this round. *)
  check "anyhow chain rendering"
    (Round13.render_anyhow_debug
       (Round13.anyhow_context "outer" (Round13.anyhow "inner"))
     = "outer\n\nCaused by:\n    inner");
  check "remote control disabled env exact 1"
    (fst
       (Round13.take_remote_control_disabled_env_pure
          [ (Round13.remote_control_disabled_env_var, "1") ])
     && not
          (fst
             (Round13.take_remote_control_disabled_env_pure
                [ (Round13.remote_control_disabled_env_var, "true") ])));
  check "sandbox launcher arity"
    (match
       Round13.sandbox_launcher_decide ~os:"linux"
         ~args:[ "--codex-run-as-sandbox-launcher"; "extra" ]
         ~linux_sandbox_exe:None
     with
    | Round13.Launcher_arity_error _ -> true
    | _ -> false);
  check "daemon feature alias precedence"
    (match
       Round13.daemon_feature_overrides ~action:"start"
         ~known_feature:(fun n -> Some n)
         [
           ("imagegenext", Round13.Tv_bool true);
           ("image_generation", Round13.Tv_bool false);
         ]
     with
    | Ok [ ("image_generation", false) ] -> true
    | _ -> false);
  check "daemon unknown feature wording"
    (match
       Round13.daemon_feature_overrides ~action:"restart"
         ~known_feature:(fun _ -> None)
         [ ("nope", Round13.Tv_bool true) ]
     with
    | Error e ->
         e.Round13.ae_message
         = "daemon restart requires a boolean feature toggle: nope"
    | Ok _ -> false);
  check "remote-control no-daemon subcommand bail"
    (match
       Round13.run_remote_control
         {
           Round13.rcf_progress = (fun _ -> Ok ());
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
         ~json:false ~no_daemon:true ~subcommand:Round13.Rc_start
     with
    | Error _ -> true
    | Ok () -> false);
  check "tls record roundtrip"
    (match
       Round13.tls_record_encode Round13.Ct_handshake "hello"
     with
    | Ok wire -> (
        match Round13.tls_record_decode wire with
        | Ok (record, "") -> record.Round13.tr_payload = "hello"
        | _ -> false)
    | Error _ -> false);
  check "tls alert name"
    (Round13.tls_alert_name 48 = "unknown_ca");
  check "dns wildcard one label"
    (Round13.dns_name_matches ~pattern:"*.example.com"
       ~host:"a.example.com"
     && not
          (Round13.dns_name_matches ~pattern:"*.example.com"
             ~host:"a.b.example.com"));
  check "hkdf expand label length"
    (String.length
       (Round13.hkdf_expand_label ~secret:(String.make 32 '\x01')
          ~label:"key" ~context:"" ~length:16)
     = 16);
  check "miniz code lengths kraft"
    (let lengths =
       Round13.miniz_code_lengths ~max_bits:15 [| 10; 5; 3; 1; 1 |]
     in
     Array.fold_left
       (fun acc l -> acc +. (2. ** float_of_int (-l)))
       0. lengths
     <= 1.0);
  check "byte goldens all match"
    (List.for_all
       (fun v -> v.Round12.gv_divergences = [])
       (Round13.byte_goldens_check ()));
  check "miniz flushed roundtrip"
    (Round13.miniz_flushed_roundtrip ~level:6
       (String.make 5000 'a' ^ "hello hello hello"));

  (* round-14: TLS record protection + ECDSA/Ed25519 links,
     published-vector goldens, cli-owned root arms.
     Added under the no-debug hard rule; not run this round. *)
  check "crypto goldens all match"
    (List.for_all snd (Round14.crypto_goldens_check ()));
  check "tls13 record protect/unprotect roundtrip"
    (let layer =
       Round14.record_layer_create Round14.Tls_aes_128_gcm_sha256
         ~send_secret:(String.make 32 '\x02')
         ~recv_secret:(String.make 32 '\x02')
     in
     match
       Round14.record_layer_send layer Round13.Ct_application_data "hello"
     with
     | Ok wire -> (
         match Round14.record_layer_recv layer wire with
         | Ok (Round13.Ct_application_data, "hello") -> true
         | _ -> false)
     | Error _ -> false);
  check "tls13 chacha record padding stripped"
    (let keys =
       Round14.traffic_keys_of_secret Round14.Tls_chacha20_poly1305_sha256
         (String.make 32 '\x03')
     in
     match
       Round14.protect_record Round14.Tls_chacha20_poly1305_sha256 keys
         ~seq:0L ~padding:8 Round13.Ct_handshake "abc"
     with
     | Ok wire -> (
         match
           Round14.unprotect_record Round14.Tls_chacha20_poly1305_sha256
             keys ~seq:0L wire
         with
         | Ok (Round13.Ct_handshake, "abc") -> true
         | _ -> false)
     | Error _ -> false);
  check "ecdsa p256 generator-key verify"
    (let curve = Round14.curve_p256 in
     let digest = Live_primitives.Sha256.digest "occx" in
     (* d = 1, k = 1: r = Gx mod n, s = e + r (mod n). *)
     let r =
       Round14.bn_mod curve.Round14.ec_gx curve.Round14.ec_n
     in
     let e = Live_primitives.Bignum.of_bytes_be digest in
     let s = Round14.bn_addmod e r curve.Round14.ec_n in
     Round14.ecdsa_verify curve
       ~public_key:(Round14.ec_generator curve) ~digest ~r ~s);
  check "x25519 small-order rejected"
    (Round14.x25519 ~scalar:(String.make 32 '\x01')
       ~u_coordinate:(String.make 32 '\x00')
     = None);
  check "reject remote wording"
    (match
       Round14.reject_remote_mode ~remote:(Some "ws://h:1")
         ~remote_auth_token_env:None ~subcommand:"doctor"
     with
     | Error e ->
         e.Round13.ae_message
         = "`--remote ws://h:1` is only supported for interactive TUI \
            commands, not `codex doctor`"
     | Ok () -> false);
  check "feature toggles order"
    (Round14.feature_toggles_to_overrides ~known_feature:(fun _ -> true)
       ~enable:[ "a" ] ~disable:[ "b" ]
     = Ok [ "features.a=true"; "features.b=false" ]);
  check "wiring manifest covers all arms"
    (List.length Round14.wiring_manifest = 29);

  (* round-15: P-521 chain/CertificateVerify, miniz goldens v2,
     Windows/macOS arm semantics, root effect-body plan.
     Added under the no-debug hard rule; not run this round. *)
  check "p521 goldens all match"
    (List.for_all snd (Round15.p521_goldens_check ()));
  check "miniz goldens v2 all match"
    (List.for_all
       (fun v -> v.Round12.gv_divergences = [])
       (Round15.goldens_v2_check ()));
  check "miniz schedule model discipline"
    (Round15.schedule_model_check ());
  check "platform goldens all match"
    (List.for_all snd (Round15.platform_goldens_check ()));
  check "root goldens all match"
    (List.for_all snd (Round15.root_goldens_check ()));
  check "root spec coverage complete"
    (Round15.spec_coverage_complete ());

  (* round-16: executable root driver, live bodies, deflate
     optimal parse, TLS precision corners.
     Added under the no-debug hard rule; not run this round. *)
  check "live goldens all match"
    (List.for_all snd (Round16.live_goldens_check ()));
  check "root16 goldens all match"
    (List.for_all snd (Round16.root_goldens_check ()));
  check "deflate goldens all match"
    (List.for_all snd (Round16.deflate_goldens_check ()));
  check "precision goldens all match"
    (List.for_all snd (Round16.precision_goldens_check ()));
  check "driver trace complete shape"
    (Round16.driver_trace_complete [ 1; 2; 3; 4; 5; 6; 7; 8; 9; 10; 11 ]);
  check "optimal parse not worse than lazy"
    (Round16.lazy_vs_optimal_gap "abcabcabcabc" >= 0);

  (* round-17: integrator handoff, crate goldens, precision
     corners, differential scan registry.
     Added under the no-debug hard rule; not run this round. *)
  check "root17 goldens all match"
    (List.for_all snd (Round17.root17_goldens_check ()));
  check "goldens17 all match"
    (List.for_all snd (Round17.goldens17_check ()));
  check "precision17 goldens all match"
    (List.for_all snd (Round17.precision17_goldens_check ()));
  check "scan17 goldens all match"
    (List.for_all snd (Round17.scan17_goldens_check ()));
  check "scan registry 55 entries" (Round17.scan_entry_count = 55);
  check "arm registry complete"
    (Round17.registry_complete Round17.expected_registry);

  (* round-18: bin/main final handoff, integration-test
     live semantics, insta snap goldens, insta precision,
     scan registry expansion.
     Added under the no-debug hard rule; not run this round. *)
  check "root18 goldens all match"
    (List.for_all snd (Round18.root18_goldens_check ()));
  check "live18 goldens all match"
    (List.for_all snd (Round18.live18_check ()));
  check "goldens18 all match"
    (List.for_all snd (Round18.goldens18_check ()));
  check "precision18 goldens all match"
    (List.for_all snd (Round18.precision18_check ()));
  check "scan18 goldens all match"
    (List.for_all snd (Round18.scan18_goldens_check ()));
  check "scan registry 112 entries"
    (Round18.scan_entry_count_all = 112);
  check "snap goldens 27 files" (Round18.snap_golden_count = 27);
  check "integration tests 288"
    (Round18.integration_test_count = 288);

  Printf.printf "selftest: %d checks, %d failures\n" !checks !failures;
  if !failures > 0 then exit 1
