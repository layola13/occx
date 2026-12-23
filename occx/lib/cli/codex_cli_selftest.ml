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
      check "bash completion" (contains script "complete -F _codex codex");
      check "bash completion exec" (contains script "\"codex exec\"")
  | None -> check "bash completion exists" false);
  (match Completion.generate Completion.Zsh Spec.root with
  | Some script -> check "zsh completion" (contains script "#compdef codex")
  | None -> check "zsh completion exists" false);
  (match Completion.generate Completion.Fish Spec.root with
  | Some script -> check "fish completion" (contains script "complete -c codex")
  | None -> check "fish completion exists" false);
  check "elvish stub" (Completion.generate Completion.Elvish Spec.root = None);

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

  Printf.printf "selftest: %d checks, %d failures\n" !checks !failures;
  if !failures > 0 then exit 1
