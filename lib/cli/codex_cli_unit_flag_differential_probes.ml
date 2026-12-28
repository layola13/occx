(* Cli unit-test surface, sixteenth executable-pinning round
   (2026-12-27; upstream 52baeae).  The cli denominator 447
   closed at 447/447 in round 14 and the adjacent utils/cli
   series closed 28/28 in round 15 (separate calibers, never
   mixed, no cross-track sum).  This round is a parameter
   differential / negative-probe cluster over the flag surface
   users actually type: -s/--sandbox, -a/--ask-for-approval,
   -c/--config bridging across the root/exec boundary, unknown
   flags, retired command names, and exit-code / stdout-stderr
   separation.  Expectations are upstream semantics 1:1
   (shared_options.rs inherit_exec_root_options trio selection,
   approval_mode_cli_arg.rs two variants, sandbox_mode_cli_arg
   three variants, config_override_args.rs try_parse_from
   retired names + approvals-reviewer conflict +
   collect_config_overrides order, clap error/help/version
   exit and stream rules); assertions never loosened to pass.
   Lion classes: A pure parse/classification semantics
   throughout; B/C/D none in cluster.  Skip count: 0. *)

open Codex_cli_parse

let contains hay needle =
  let n = String.length needle and h = String.length hay in
  let rec go i = i + n <= h && (String.sub hay i n = needle || go (i + 1)) in
  n = 0 || go 0

let parsed argv = match parse argv with Parsed m -> Some m | _ -> None

let is_error_with argv substr =
  match parse argv with
  | Error msg -> exit_code (Error msg) = 2 && contains msg substr
  | _ -> false

let one argv id =
  match parsed argv with Some m -> Clap.get_one m id | None -> None

let all argv id =
  match parsed argv with Some m -> Clap.get_all m id | None -> []

let flag argv id =
  match parsed argv with Some m -> Clap.get_flag m id | None -> false

let pos argv id =
  match parsed argv with
  | Some m -> Clap.get_positional m id
  | None -> None

let exec_opts argv =
  match parsed argv with
  | Some m -> Some (exec_options_of_matches m)
  | None -> None

let probes () =
  [
    (* ---- -s/--sandbox forms and fail-closed values ---- *)
    ( "sandbox short long attached equals forms agree",
      one [ "-s"; "read-only"; "hi" ] "sandbox_mode" = Some "read-only"
      && one [ "--sandbox"; "read-only"; "hi" ] "sandbox_mode"
         = Some "read-only"
      && one [ "-sread-only"; "hi" ] "sandbox_mode" = Some "read-only"
      && one [ "--sandbox=read-only"; "hi" ] "sandbox_mode"
         = Some "read-only"
      && one [ "-s=read-only"; "hi" ] "sandbox_mode" = Some "read-only"
      (* differential: the value, not the spelling, decides *)
      && one [ "-s"; "workspace-write"; "hi" ] "sandbox_mode"
         = Some "workspace-write"
      && one [ "-s"; "danger-full-access"; "hi" ] "sandbox_mode"
         = Some "danger-full-access" );
    ( "sandbox invalid values fail closed exit2",
      is_error_with [ "-s"; "bogus"; "hi" ] "invalid value 'bogus'"
      && is_error_with [ "-s"; "read_only"; "hi" ] "invalid value"
      && is_error_with [ "-s"; "Read-Only"; "hi" ] "invalid value"
      && is_error_with [ "-s"; ""; "hi" ] "a value is required"
      && is_error_with [ "exec"; "-s"; "full-auto"; "hi" ] "invalid value"
      (* negative neighbour: a valid mode still parses *)
      && parsed [ "-s"; "read-only"; "hi" ] <> None );
    ( "sandbox missing value is error not default",
      is_error_with [ "-s" ] "a value is required"
      && is_error_with [ "--sandbox" ] "a value is required"
      && is_error_with [ "exec"; "--sandbox" ] "a value is required"
      && is_error_with [ "-a" ] "a value is required"
      && is_error_with [ "--ask-for-approval" ] "a value is required" );
    ( "sandbox repeated same level cannot be used multiple times",
      is_error_with
        [ "-s"; "read-only"; "-s"; "workspace-write"; "hi" ]
        "cannot be used multiple times"
      && is_error_with
           [ "-a"; "never"; "-a"; "on-request"; "hi" ]
           "cannot be used multiple times"
      (* differential: across the root/exec boundary the later
         level wins instead of erroring *)
      && one [ "-s"; "read-only"; "exec"; "-s"; "workspace-write"; "hi" ]
           "sandbox_mode"
         = Some "workspace-write" );
    (* ---- -a/--ask-for-approval ---- *)
    ( "approval short long attached equals forms agree",
      one [ "-a"; "never"; "hi" ] "approval_policy" = Some "never"
      && one [ "--ask-for-approval"; "never"; "hi" ] "approval_policy"
         = Some "never"
      && one [ "-anever"; "hi" ] "approval_policy" = Some "never"
      && one [ "--ask-for-approval=on-request"; "hi" ] "approval_policy"
         = Some "on-request" );
    ( "approval invalid values fail closed exit2",
      (* ApprovalModeCliArg has exactly two variants; protocol
         values like untrusted are not CLI spellings *)
      is_error_with [ "-a"; "untrusted"; "hi" ] "invalid value 'untrusted'"
      && is_error_with [ "-a"; "always"; "hi" ] "invalid value"
      && is_error_with [ "-a"; "NEVER"; "hi" ] "invalid value"
      && is_error_with [ "-a"; ""; "hi" ] "a value is required"
      && parsed [ "-a"; "never"; "hi" ] <> None );
    ( "approval conflicts with bypass and approve-for-me both orders",
      is_error_with [ "-a"; "never"; "--yolo"; "hi" ] "cannot be used with"
      && is_error_with [ "--yolo"; "-a"; "never"; "hi" ] "cannot be used with"
      && is_error_with
           [ "-a"; "on-request"; "--approve-for-me"; "hi" ]
           "cannot be used with"
      && is_error_with
           [ "--approve-for-me"; "-a"; "on-request"; "hi" ]
           "cannot be used with"
      (* differential: -a with an explicit -s is the normal
         pairing and parses with both bound *)
      && one [ "-a"; "never"; "-s"; "read-only"; "hi" ] "approval_policy"
         = Some "never"
      && one [ "-a"; "never"; "-s"; "read-only"; "hi" ] "sandbox_mode"
         = Some "read-only" );
    ( "approval flag absent on exec present on resume fork",
      (* exec Cli has no -a; SessionTuiCli (resume/fork) does *)
      is_error_with [ "exec"; "-a"; "never"; "hi" ] "unexpected argument"
      && one [ "resume"; "sid"; "-a"; "never" ] "approval_policy"
         = Some "never"
      && one [ "fork"; "sid"; "-a"; "on-request" ] "approval_policy"
         = Some "on-request"
      (* root -a bridges into the exec typed view *)
      && (match exec_opts [ "-a"; "never"; "exec"; "hi" ] with
          | Some o -> o.approval_policy = Some "never"
          | None -> false) );
    ( "approvals reviewer cannot combine with approve-for-me",
      (* config_override_args.rs try_parse_from supplied() check,
         recursive over root and child scopes *)
      is_error_with
        [ "--approve-for-me"; "exec"; "--approvals-reviewer"; "user"; "hi" ]
        "--approvals-reviewer cannot be combined with --approve-for-me"
      && is_error_with
           [ "exec"; "--approve-for-me"; "--approvals-reviewer"; "user"; "hi" ]
           "--approvals-reviewer cannot be combined with --approve-for-me"
      && is_error_with
           [
             "exec"; "--approve-for-me"; "fork"; "sid";
             "--approvals-reviewer"; "user";
           ]
           "--approvals-reviewer cannot be combined with --approve-for-me"
      (* differential: reviewer alone, and reviewer with an
         explicit sandbox, both parse *)
      && parsed [ "exec"; "--approvals-reviewer"; "user"; "hi" ] <> None
      && parsed
           [ "exec"; "-s"; "read-only"; "--approvals-reviewer"; "auto_review";
             "hi" ]
         <> None );
    (* ---- root/exec sandbox trio bridging matrix ---- *)
    ( "root bypass discarded when exec selects sandbox",
      (* inherit_exec_root_options: an exec-side trio selection
         discards the whole root trio; a surviving bypass would
         silently widen an explicit read-only exec (fail-open) *)
      (match exec_opts [ "--yolo"; "exec"; "-s"; "read-only"; "hi" ] with
       | Some o ->
           o.sandbox_mode = Some "read-only"
           && not o.dangerously_bypass_approvals_and_sandbox
       | None -> false)
      (* differential: same-level exec -s with --yolo keeps both
         bound, bypass is the exec selection itself *)
      && flag [ "exec"; "-s"; "read-only"; "--yolo"; "hi" ]
           "dangerously_bypass_approvals_and_sandbox"
      && one [ "exec"; "-s"; "read-only"; "--yolo"; "hi" ] "sandbox_mode"
         = Some "read-only"
      (* differential: root bypass alone still inherits *)
      && (match exec_opts [ "--yolo"; "exec"; "hi" ] with
          | Some o -> o.dangerously_bypass_approvals_and_sandbox
          | None -> false) );
    ( "root sandbox discarded when exec selects bypass or auto",
      (match
         exec_opts [ "-s"; "danger-full-access"; "exec"; "--yolo"; "hi" ]
       with
       | Some o ->
           o.dangerously_bypass_approvals_and_sandbox
           && o.sandbox_mode = None
       | None -> false)
      && (match
            exec_opts
              [ "-s"; "danger-full-access"; "exec"; "--approve-for-me"; "hi" ]
          with
          | Some o -> o.approve_for_me && o.sandbox_mode = None
          | None -> false)
      (* differential: root sandbox alone still inherits *)
      && (match exec_opts [ "-s"; "read-only"; "exec"; "hi" ] with
          | Some o -> o.sandbox_mode = Some "read-only"
          | None -> false) );
    ( "root approve-for-me partial override keeps approval preset",
      (* later_exec_sandbox_partially_overrides_approve_for_me:
         exec -s wins for sandbox, auto-review approval preset
         survives as overrides *)
      (match
         exec_opts [ "--approve-for-me"; "exec"; "-s"; "read-only"; "hi" ]
       with
       | Some o ->
           o.sandbox_mode = Some "read-only"
           && o.approval_policy = Some "on-request"
           && List.mem "approvals_reviewer=\"auto_review\""
                o.config_overrides
           && not o.approve_for_me
       | None -> false) );
    (* ---- -c/--config bridging ---- *)
    ( "config short long attached equals forms agree",
      all [ "-c"; "model=\"x\""; "hi" ] "raw_overrides" = [ "model=\"x\"" ]
      && all [ "--config"; "model=\"x\""; "hi" ] "raw_overrides"
         = [ "model=\"x\"" ]
      && all [ "-cmodel=\"x\""; "hi" ] "raw_overrides" = [ "model=\"x\"" ]
      && all [ "--config=model=\"x\""; "hi" ] "raw_overrides"
         = [ "model=\"x\"" ]
      && all [ "-c=model=\"x\""; "hi" ] "raw_overrides" = [ "model=\"x\"" ] );
    ( "config repeat order preserved root and across exec",
      all [ "-c"; "a=1"; "-c"; "b=2"; "-c"; "a=3"; "hi" ] "raw_overrides"
      = [ "a=1"; "b=2"; "a=3" ]
      (* collect_config_overrides: root scope first, then child,
         each explicit -c exactly once *)
      && (match
            exec_opts [ "-c"; "root=1"; "exec"; "-c"; "child=2"; "hi" ]
          with
          | Some o -> o.config_overrides = [ "root=1"; "child=2" ]
          | None -> false)
      && (match
            exec_opts [ "-c"; "a=1"; "-c"; "b=2"; "exec"; "-c"; "c=3"; "hi" ]
          with
          | Some o -> o.config_overrides = [ "a=1"; "b=2"; "c=3" ]
          | None -> false) );
    ( "config missing value error and verbatim values",
      is_error_with [ "-c" ] "a value is required"
      && is_error_with [ "exec"; "--config" ] "a value is required"
      (* values are carried verbatim, = inside and empty value
         included; validation is a later layer *)
      && all [ "-c"; "key=\"a=b\""; "hi" ] "raw_overrides"
         = [ "key=\"a=b\"" ]
      && all [ "-c"; "key="; "hi" ] "raw_overrides" = [ "key=" ] );
    ( "config override and sandbox occurrence order preserved",
      (* precedence between -c sandbox_mode and -s is decided
         downstream from argv order; the parse layer must not
         reorder or drop either *)
      (match
         parsed [ "-c"; "sandbox_mode=\"danger-full-access\""; "-s";
                  "read-only"; "hi" ]
       with
       | Some m ->
           List.map (fun o -> o.Clap.arg_id) m.Clap.occurrences
           = [ "raw_overrides"; "sandbox_mode" ]
       | None -> false)
      && (match
            parsed [ "-s"; "read-only"; "-c";
                     "sandbox_mode=\"danger-full-access\""; "hi" ]
          with
          | Some m ->
              List.map (fun o -> o.Clap.arg_id) m.Clap.occurrences
              = [ "sandbox_mode"; "raw_overrides" ]
          | None -> false) );
    ( "config malformed override rejected by override parser",
      parsed [ "-c"; "missing-equals"; "hi" ] <> None
      && (match Utils_options.parse_overrides [ "missing-equals" ] with
          | Error _ -> true
          | Ok _ -> false)
      && (match Utils_options.parse_overrides [ "model=\"x\"" ] with
          | Ok [ ("model", _) ] -> true
          | _ -> false) );
    (* ---- unknown flags ---- *)
    ( "unknown long flag root and exec exit2 with usage",
      is_error_with [ "--bogus"; "hi" ] "unexpected argument '--bogus'"
      && is_error_with [ "--bogus" ] "Usage: codex"
      && is_error_with [ "exec"; "--bogus"; "hi" ] "unexpected argument"
      && is_error_with [ "--bogus=1"; "hi" ] "unexpected argument '--bogus'"
      (* differential: the same token after -- is a prompt *)
      && pos [ "--"; "--bogus" ] "prompt" = Some "--bogus" );
    ( "unknown short flag and bundled unknown exit2",
      is_error_with [ "-Z"; "hi" ] "unexpected argument '-Z'"
      && is_error_with [ "-sread-only"; "-Z"; "hi" ] "unexpected argument"
      && is_error_with [ "exec"; "-Z"; "hi" ] "unexpected argument"
      (* differential: known shorts still parse *)
      && parsed [ "-s"; "read-only"; "-a"; "never"; "hi" ] <> None );
    ( "unknown flag did-you-mean near miss only",
      is_error_with [ "--sandbx"; "read-only"; "hi" ] "--sandbox"
      && is_error_with [ "--ask-for-approva"; "never"; "hi" ]
           "--ask-for-approval"
      && (match parse [ "--zzzzzz"; "hi" ] with
          | Error msg ->
              not (contains msg "a similar argument exists")
              && contains msg "tip: to pass '--zzzzzz' as a value"
          | _ -> false) );
    ( "double dash separator makes flags and retired names prompts",
      pos [ "--"; "--bogus" ] "prompt" = Some "--bogus"
      && pos [ "exec"; "--"; "--bogus" ] "prompt" = Some "--bogus"
      && pos [ "-s"; "read-only"; "--"; "cloud" ] "prompt" = Some "cloud"
      && one [ "-s"; "read-only"; "--"; "cloud" ] "sandbox_mode"
         = Some "read-only" );
    (* ---- retired command names ---- *)
    ( "retired names each unrecognized subcommand exit2",
      List.for_all
        (fun name ->
          is_error_with [ name ]
            ("unrecognized subcommand '" ^ name ^ "'"))
        [ "cloud"; "cloud-tasks"; "apply"; "a" ]
      && is_error_with [ "cloud"; "exec"; "work" ]
           "unrecognized subcommand 'cloud'"
      && is_error_with [ "apply"; "patch" ] "unrecognized subcommand 'apply'" );
    ( "retired name after root flags still rejected",
      is_error_with [ "-c"; "model=\"x\""; "cloud" ]
           "unrecognized subcommand 'cloud'"
      && is_error_with [ "-s"; "read-only"; "apply" ]
           "unrecognized subcommand 'apply'"
      && is_error_with [ "cloud"; "--help" ] "unrecognized subcommand 'cloud'"
      (* differential: help first is help, exit 0 *)
      && (match parse [ "--help"; "cloud" ] with
          | Help _ -> true
          | _ -> false) );
    ( "retired name as value or exec prompt parses",
      one [ "-m"; "cloud"; "hi" ] "model" = Some "cloud"
      && pos [ "exec"; "cloud" ] "prompt" = Some "cloud"
      && pos [ "exec"; "apply" ] "prompt" = Some "apply"
      && pos [ "--"; "a" ] "prompt" = Some "a"
      (* differential: -a the flag is not the retired name a *)
      && one [ "-a"; "never"; "hi" ] "approval_policy" = Some "never" );
    ( "unknown word is root prompt but unknown mcp subcommand errors",
      pos [ "boguscmd" ] "prompt" = Some "boguscmd"
      && pos [ "exec"; "boguscmd" ] "prompt" = Some "boguscmd"
      && is_error_with [ "mcp"; "bogus" ] "unrecognized subcommand 'bogus'" );
    (* ---- exit code and stream separation ---- *)
    ( "help and version exit0 error exit2 parsed exit0",
      (match parse [ "--help" ] with
       | Help text ->
           exit_code (Help text) = 0 && contains text "Usage: codex"
       | _ -> false)
      && (match parse [ "-h" ] with Help _ -> true | _ -> false)
      && (match parse [ "exec"; "--help" ] with
          | Help text -> contains text "Usage: codex exec"
          | _ -> false)
      && parse [ "--version" ] = Version
      && exit_code Version = 0
      && parse [ "exec"; "--version" ] = Version
      && (match parse [ "--bogus" ] with
          | Error msg -> exit_code (Error msg) = 2
          | _ -> false)
      && (match parse [ "hi" ] with
          | Parsed m -> exit_code (Parsed m) = 0
          | _ -> false) );
    ( "help precedence follows argv order against unknown flag",
      (match parse [ "--help"; "--bogus" ] with
       | Help _ -> true
       | _ -> false)
      && is_error_with [ "--bogus"; "--help" ] "unexpected argument"
      && parse [ "--version"; "--bogus" ] = Version
      && is_error_with [ "--bogus"; "--version" ] "unexpected argument" );
    ( "anyhow presentation stderr only exit1 payload stdout exit0",
      let open Bundle_update in
      let err =
        presentation_anyhow_error ~prior:[] [ "outer context"; "root cause" ]
      in
      err.exit_code = 1
      && List.for_all (fun (s, _) -> s = Stderr) err.lines
      && (match err.lines with
          | (_, first) :: _ -> first = "Error: outer context"
          | [] -> false)
      && (let ok = presentation_ok [ stdout_line "{\"ok\":true}" ] in
          ok.exit_code = 0
          && ok.lines = [ (Stdout, "{\"ok\":true}") ])
      && clap_error_exit = 2
      && help_version_exit = 0 );
    ( "doctor fail report on stdout exit1 warning exit0",
      let open Bundle_update in
      (match doctor_presentation (Doctor_report { overall_fail = true; rendered = "report" }) with
       | p ->
           p.exit_code = 1 && p.lines = [ (Stdout, "report") ])
      && (match doctor_presentation (Doctor_report { overall_fail = false; rendered = "report" }) with
          | p -> p.exit_code = 0 && p.lines = [ (Stdout, "report") ]) );
  ]
