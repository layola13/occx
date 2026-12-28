(* Cli unit-test surface, twentieth executable-pinning
   round (2026-12-27; upstream 52baeae).  Cli denominator
   447 closed (round 14); adjacent utils/cli 28/28,
   websocket-auth 14/14, execpolicy 8/38 (round 19),
   separate calibers, never mixed.  This round pins the
   remaining 30 execpolicy tests/basic.rs parser/engine
   cases executably against the new production policy
   engine (codex_cli_execpolicy_policy): network domain
   compilation, prefix matching, justification, alias
   expansion, example enforcement, strictest decision,
   heuristics fallback, host-executable declaration and
   resolution, managed-requirement preservation and
   canonical matching.  Assertions are upstream semantics
   1:1, never loosened; negative neighbours and parameter
   differentials are pinned alongside (invalid decisions,
   patterns and examples fail closed, exact matches
   suppress host resolution, resolve/canonical flags flip
   outcomes).  Lion class A pure semantics throughout.
   Skip count: 0.  Registered residuals: general Starlark
   programs beyond the three policy globals are rejected
   fail-closed instead of evaluated; Windows executable
   lookup folding and Unicode data newer than the tabled
   version are not executable/covered on this host. *)

open Codex_cli_parse

module P = Execpolicy_policy
module B = Adjacent_crates

let allow_all _ = P.Allow
let prompt_all _ = P.Prompt

let parse_ok sources =
  let state = P.new_parser () in
  let rec loop = function
    | [] -> Some (P.parser_build state)
    | (identifier, contents) :: rest -> (
        match P.parse_policy state identifier contents with
        | Ok () -> loop rest
        | Error _ -> None)
  in
  loop sources

let parse_one contents = parse_ok [ ("test.rules", contents) ]

let parse_error contents =
  let state = P.new_parser () in
  match P.parse_policy state "test.rules" contents with
  | Ok () -> None
  | Error e -> Some e

let error_contains contents needle =
  match parse_error contents with
  | Some e -> B.contains_substring e.P.pe_message needle
  | None -> false

let prefix_match matched_prefix decision resolved justification
    =
  P.Prefix_rule_match
    {
      matched_prefix;
      match_decision = decision;
      resolved_program = resolved;
      match_justification = justification;
    }

let evaluation decision matched_rules =
  { P.eval_decision = decision; P.matched_rules }

let check_of contents cmd fallback =
  match parse_one contents with
  | None -> None
  | Some policy -> Some (P.check policy cmd fallback)

let probes () =
  [
    ( "network rules compile into domain lists",
      match
        parse_ok
          [
            ( "network.rules",
              "network_rule(host = \"google.com\", protocol \
               = \"http\", decision = \"allow\")\n\
               network_rule(host = \"api.github.com\", \
               protocol = \"https\", decision = \"allow\")\n\
               network_rule(host = \"blocked.example.com\", \
               protocol = \"https\", decision = \"deny\")\n\
               network_rule(host = \
               \"prompt-only.example.com\", protocol = \
               \"https\", decision = \"prompt\")\n" );
          ]
      with
      | None -> false
      | Some policy ->
          List.length policy.P.pol_network_rules = 4
          && (List.nth policy.P.pol_network_rules 1).P.nr_protocol
             = B.Https
          && P.compiled_network_domains policy
             = ( [ "google.com"; "api.github.com" ],
                 [ "blocked.example.com" ] ) );
    ( "network rule rejects wildcard hosts",
      error_contains
        "network_rule(host=\"*\", protocol=\"http\", \
         decision=\"allow\")"
        "wildcards are not allowed" );
    ( "basic match",
      check_of "prefix_rule(pattern = [\"git\", \"status\"])"
        [ "git"; "status" ] allow_all
      = Some
          (evaluation P.Allow
             [
               prefix_match [ "git"; "status" ] P.Allow None
                 None;
             ]) );
    ( "justification attached to forbidden matches",
      check_of
        "prefix_rule(pattern = [\"rm\"], decision = \
         \"forbidden\", justification = \"destructive \
         command\")"
        [ "rm"; "-rf"; "/some/important/folder" ] allow_all
      = Some
          (evaluation P.Forbidden
             [
               prefix_match [ "rm" ] P.Forbidden None
                 (Some "destructive command");
             ]) );
    ( "justification with allow decision",
      check_of
        "prefix_rule(pattern = [\"ls\"], decision = \
         \"allow\", justification = \"safe and commonly \
         used\")"
        [ "ls"; "-l" ] prompt_all
      = Some
          (evaluation P.Allow
             [
               prefix_match [ "ls" ] P.Allow None
                 (Some "safe and commonly used");
             ]) );
    ( "justification cannot be empty",
      error_contains
        "prefix_rule(pattern = [\"ls\"], decision = \
         \"prompt\", justification = \"   \")"
        "invalid rule: justification cannot be empty" );
    ( "add prefix rule extends policy",
      match
        P.add_prefix_rule P.empty_policy [ "ls"; "-l" ]
          P.Prompt
      with
      | Error _ -> false
      | Ok policy ->
          P.rules_for_program policy "ls"
          = [
              {
                P.pr_canonical_matching = false;
                P.pr_first = "ls";
                P.pr_rest = [ P.Single "-l" ];
                P.pr_decision = P.Prompt;
                P.pr_justification = None;
              };
            ]
          && P.check policy
               [ "ls"; "-l"; "/some/important/folder" ]
               allow_all
             = evaluation P.Prompt
                 [
                   prefix_match [ "ls"; "-l" ] P.Prompt None
                     None;
                 ] );
    ( "add prefix rule rejects empty prefix",
      match P.add_prefix_rule P.empty_policy [] P.Allow with
      | Error e ->
          e.P.pe_message
          = "invalid pattern element: prefix cannot be empty"
      | Ok _ -> false );
    ( "parses multiple policy files",
      match
        parse_ok
          [
            ( "first.rules",
              "prefix_rule(pattern = [\"git\"], decision = \
               \"prompt\")" );
            ( "second.rules",
              "prefix_rule(pattern = [\"git\", \"commit\"], \
               decision = \"forbidden\")" );
          ]
      with
      | None -> false
      | Some policy ->
          List.map
            (fun rule -> (rule.P.pr_rest, rule.P.pr_decision))
            (P.rules_for_program policy "git")
          = [ ([], P.Prompt); ([ P.Single "commit" ], P.Forbidden) ]
          && P.check policy [ "git"; "status" ] allow_all
             = evaluation P.Prompt
                 [
                   prefix_match [ "git" ] P.Prompt None None;
                 ]
          && P.check policy
               [ "git"; "commit"; "-m"; "hi" ] allow_all
             = evaluation P.Forbidden
                 [
                   prefix_match [ "git" ] P.Prompt None None;
                   prefix_match [ "git"; "commit" ]
                     P.Forbidden None None;
                 ] );
    ( "only first token alias expands to multiple rules",
      match
        parse_one
          "prefix_rule(pattern = [[\"bash\", \"sh\"], \
           [\"-c\", \"-l\"]])"
      with
      | None -> false
      | Some policy ->
          List.map
            (fun rule -> rule.P.pr_rest)
            (P.rules_for_program policy "bash")
          = [ [ P.Alts [ "-c"; "-l" ] ] ]
          && List.map
               (fun rule -> rule.P.pr_rest)
               (P.rules_for_program policy "sh")
             = [ [ P.Alts [ "-c"; "-l" ] ] ]
          && P.check policy [ "bash"; "-c"; "echo"; "hi" ]
               allow_all
             = evaluation P.Allow
                 [
                   prefix_match [ "bash"; "-c" ] P.Allow None
                     None;
                 ]
          && P.check policy [ "sh"; "-l"; "echo"; "hi" ]
               allow_all
             = evaluation P.Allow
                 [
                   prefix_match [ "sh"; "-l" ] P.Allow None
                     None;
                 ] );
    ( "tail aliases are not cartesian expanded",
      match
        parse_one
          "prefix_rule(pattern = [\"npm\", [\"i\", \
           \"install\"], [\"--legacy-peer-deps\", \
           \"--no-save\"]])"
      with
      | None -> false
      | Some policy ->
          List.map
            (fun rule -> rule.P.pr_rest)
            (P.rules_for_program policy "npm")
          = [
              [
                P.Alts [ "i"; "install" ];
                P.Alts [ "--legacy-peer-deps"; "--no-save" ];
              ];
            ]
          && P.check policy
               [ "npm"; "i"; "--legacy-peer-deps" ] allow_all
             = evaluation P.Allow
                 [
                   prefix_match
                     [ "npm"; "i"; "--legacy-peer-deps" ]
                     P.Allow None None;
                 ]
          && P.check policy
               [ "npm"; "install"; "--no-save"; "leftpad" ]
               allow_all
             = evaluation P.Allow
                 [
                   prefix_match
                     [ "npm"; "install"; "--no-save" ]
                     P.Allow None None;
                 ] );
    ( "match and not_match examples are enforced",
      match
        parse_one
          "prefix_rule(pattern = [\"git\", \"status\"], \
           match = [[\"git\", \"status\"], \"git status\"], \
           not_match = [[\"git\", \"--config\", \
           \"color.status=always\", \"status\"], \"git \
           --config color.status=always status\"])"
      with
      | None -> false
      | Some policy ->
          P.check policy [ "git"; "status" ] allow_all
          = evaluation P.Allow
              [
                prefix_match [ "git"; "status" ] P.Allow None
                  None;
              ]
          && P.check policy
               [
                 "git";
                 "--config";
                 "color.status=always";
                 "status";
               ]
               allow_all
             = evaluation P.Allow
                 [
                   P.Heuristics_rule_match
                     {
                       command =
                         [
                           "git";
                           "--config";
                           "color.status=always";
                           "status";
                         ];
                       match_decision = P.Allow;
                     };
                 ] );
    ( "strictest decision wins across matches",
      check_of
        "prefix_rule(pattern = [\"git\"], decision = \
         \"prompt\")\n\
         prefix_rule(pattern = [\"git\", \"commit\"], \
         decision = \"forbidden\")"
        [ "git"; "commit"; "-m"; "hi" ] allow_all
      = Some
          (evaluation P.Forbidden
             [
               prefix_match [ "git" ] P.Prompt None None;
               prefix_match [ "git"; "commit" ] P.Forbidden
                 None None;
             ]) );
    ( "strictest decision across multiple commands",
      match
        parse_one
          "prefix_rule(pattern = [\"git\"], decision = \
           \"prompt\")\n\
           prefix_rule(pattern = [\"git\", \"commit\"], \
           decision = \"forbidden\")"
      with
      | None -> false
      | Some policy ->
          P.check_multiple policy
            [ [ "git"; "status" ]; [ "git"; "commit"; "-m"; "hi" ] ]
            allow_all
          = evaluation P.Forbidden
              [
                prefix_match [ "git" ] P.Prompt None None;
                prefix_match [ "git" ] P.Prompt None None;
                prefix_match [ "git"; "commit" ] P.Forbidden
                  None None;
              ] );
    ( "heuristics match when no policy matches",
      P.check P.empty_policy [ "python" ] prompt_all
      = evaluation P.Prompt
          [
            P.Heuristics_rule_match
              {
                command = [ "python" ];
                match_decision = P.Prompt;
              };
          ] );
    ( "parses host executable paths deduped",
      match
        parse_one
          "host_executable(name = \"git\", paths = \
           [\"/opt/homebrew/bin/git\", \"/usr/bin/git\", \
           \"/usr/bin/git\"])"
      with
      | None -> false
      | Some policy ->
          List.assoc_opt "git" policy.P.pol_host_executables
          = Some [ "/opt/homebrew/bin/git"; "/usr/bin/git" ]
    );
    ( "host executable rejects non-absolute path",
      error_contains
        "host_executable(name = \"git\", paths = [\"git\"])"
        "host_executable paths must be absolute" );
    ( "host executable rejects name with path separator",
      error_contains
        "host_executable(name = \"/usr/bin/git\", paths = \
         [\"/usr/bin/git\"])"
        "host_executable name must be a bare executable name"
    );
    ( "host executable rejects wrong basename",
      error_contains
        "host_executable(name = \"git\", paths = \
         [\"/usr/bin/rg\"])"
        "must have basename `git`" );
    ( "host executable last definition wins",
      match
        parse_ok
          [
            ( "shared.rules",
              "host_executable(name = \"git\", paths = \
               [\"/usr/bin/git\"])" );
            ( "user.rules",
              "host_executable(name = \"git\", paths = \
               [\"/opt/homebrew/bin/git\"])" );
          ]
      with
      | None -> false
      | Some policy ->
          List.assoc_opt "git" policy.P.pol_host_executables
          = Some [ "/opt/homebrew/bin/git" ] );
    ( "host resolution uses basename rule when allowed",
      match
        parse_one
          "prefix_rule(pattern = [\"git\", \"status\"], \
           decision = \"prompt\")\n\
           host_executable(name = \"git\", paths = \
           [\"/usr/bin/git\"])"
      with
      | None -> false
      | Some policy ->
          P.check_with_options policy
            [ "/usr/bin/git"; "status" ] allow_all
            ~resolve_host_executables:true
          = evaluation P.Prompt
              [
                prefix_match [ "git"; "status" ] P.Prompt
                  (Some "/usr/bin/git") None;
              ] );
    ( "inherited absolute amendments preserve managed \
       basename restrictions",
      match
        parse_ok
          [
            ( "managed.rules",
              "prefix_rule(pattern = [\"git\", [\"push\", \
               \"send-pack\"]], canonical_matching=True, \
               decision = \"forbidden\")" );
          ]
      with
      | None -> false
      | Some managed ->
          let git = "/usr/bin/git" in
          let cases =
            [
              ([ "status" ], P.Allow, true);
              ([], P.Allow, false);
              ([ "send-pack"; "origin" ], P.Allow, false);
              ([ "PU\xc5\xbfH" ], P.Allow, false);
              ([ "push" ], P.Forbidden, true);
            ]
          in
          List.for_all
            (fun (args, decision, accepted) ->
              match
                P.add_prefix_rule managed (git :: args)
                  decision
              with
              | Ok snapshot ->
                  P.preserves_managed_requirements snapshot
                    managed
                  = accepted
              | Error _ -> false)
            cases
          && List.for_all
               (fun (insensitive, accepted) ->
                 match
                   parse_one
                     (Printf.sprintf
                        "prefix_rule(pattern=[\"%s\", \
                         [\"push\", \"send-pack\"]], \
                         canonical_matching=%s, \
                         decision=\"forbidden\")"
                        git insensitive)
                 with
                 | None -> false
                 | Some overlay ->
                     let managed =
                       P.merge_overlay managed overlay
                     in
                     (match
                        P.add_prefix_rule managed [ git ]
                          P.Allow
                      with
                      | Ok snapshot ->
                          P.preserves_managed_requirements
                            snapshot managed
                          = accepted
                      | Error _ -> false))
               [ ("True", true); ("False", false) ] );
    ( "inherited absolute amendment respects exact denials",
      let git = "/usr/bin/git" in
      List.for_all
        (fun (denied_args, accepted) ->
          let managed =
            match
              P.add_prefix_rule P.empty_policy
                [ "git"; "push" ] P.Forbidden
            with
            | Ok policy -> policy
            | Error _ -> P.empty_policy
          in
          let managed =
            match
              P.add_prefix_rule managed (git :: denied_args)
                P.Forbidden
            with
            | Ok policy -> policy
            | Error _ -> managed
          in
          match P.add_prefix_rule managed [ git ] P.Allow with
          | Ok snapshot ->
              P.preserves_managed_requirements snapshot managed
              = accepted
          | Error _ -> false)
        [ ([ "push" ], true); ([ "push"; "origin" ], false) ]
    );
    ( "prefix rule examples honor host resolution",
      parse_one
        "prefix_rule(pattern = [\"git\", \"status\"], match \
         = [[\"/usr/bin/git\", \"status\"]], not_match = \
         [[\"/opt/homebrew/bin/git\", \"status\"]])\n\
         host_executable(name = \"git\", paths = \
         [\"/usr/bin/git\"])"
      <> None );
    ( "canonical host resolution uses relevant declarations",
      parse_one
        "prefix_rule(pattern = [\"bash\"], \
         canonical_matching = True, decision = \
         \"forbidden\", match = [[\"/usr/bin/bash\"]], \
         not_match = [[\"/usr/bin/ba\xc5\xbfh\"]])\n\
         host_executable(name = \"bash\", paths = \
         [\"/usr/bin/bash\"])\n\
         host_executable(name = \"ba\xc5\xbfh\", paths = \
         [\"/usr/bin/ba\xc5\xbfh\"])"
      <> None );
    ( "host resolution respects empty allowlist",
      match
        parse_one
          "prefix_rule(pattern = [\"git\"], decision = \
           \"prompt\")\n\
           host_executable(name = \"git\", paths = [])"
      with
      | None -> false
      | Some policy ->
          P.check_with_options policy
            [ "/usr/bin/git"; "status" ] allow_all
            ~resolve_host_executables:true
          = evaluation P.Allow
              [
                P.Heuristics_rule_match
                  {
                    command = [ "/usr/bin/git"; "status" ];
                    match_decision = P.Allow;
                  };
              ] );
    ( "host resolution ignores path not in allowlist",
      match
        parse_one
          "prefix_rule(pattern = [\"git\"], decision = \
           \"prompt\")\n\
           host_executable(name = \"git\", paths = \
           [\"/usr/bin/git\"])"
      with
      | None -> false
      | Some policy ->
          P.check_with_options policy
            [ "/opt/homebrew/bin/git"; "status" ] allow_all
            ~resolve_host_executables:true
          = evaluation P.Allow
              [
                P.Heuristics_rule_match
                  {
                    command =
                      [ "/opt/homebrew/bin/git"; "status" ];
                    match_decision = P.Allow;
                  };
              ] );
    ( "host resolution falls back without mapping",
      match
        parse_one
          "prefix_rule(pattern = [\"git\"], decision = \
           \"prompt\")"
      with
      | None -> false
      | Some policy ->
          P.check_with_options policy
            [ "/usr/bin/git"; "status" ] allow_all
            ~resolve_host_executables:true
          = evaluation P.Prompt
              [
                prefix_match [ "git" ] P.Prompt
                  (Some "/usr/bin/git") None;
              ] );
    ( "host resolution does not override exact match",
      match
        parse_one
          "prefix_rule(pattern = [\"/usr/bin/git\"], \
           decision = \"allow\")\n\
           prefix_rule(pattern = [\"git\"], decision = \
           \"prompt\")\n\
           host_executable(name = \"git\", paths = \
           [\"/usr/bin/git\"])"
      with
      | None -> false
      | Some policy ->
          P.check_with_options policy
            [ "/usr/bin/git"; "status" ] allow_all
            ~resolve_host_executables:true
          = evaluation P.Allow
              [
                prefix_match [ "/usr/bin/git" ] P.Allow None
                  None;
              ] );
    ( "canonical matching prefix matches each token",
      parse_one
        "prefix_rule(pattern=[[\"Tool\", \"bash\"], \"Run\", \
         [\"ONE\", \"two\", \"set\"]], canonical_matching=True, \
         match=[\"TOOL rUn Two extra\", \"bA\xc5\xbfh RUN \
         one\", \"bash run \xc5\xbfet\"], not_match=[\"TOOL \
         run three\", \"tool runner two\"])\n\
         prefix_rule(pattern=[\"caf\xc3\xa9\", \
         [\"r\xc3\xa9sum\xc3\xa9\", \"run\"]], \
         canonical_matching=True, match=[\"CAFE\xcc\x81 \
         RE\xcc\x81SUME\xcc\x81\"], not_match=[\"cafe \
         resume\", \"\xef\xbd\x83af\xc3\xa9 \
         r\xc3\xa9sum\xc3\xa9\"])\n\
         prefix_rule(pattern=[\"stra\xc3\x9fe\"], \
         canonical_matching=True, match=[\"STRASSE\"], \
         not_match=[\"STRAS SE\"])\n\
         prefix_rule(pattern=[\"\xce\xb1\\u0345\\u0301\"], \
         canonical_matching=True, match=[\"\xce\xac\xce\xb9\"], \
         not_match=[\"\xce\xb1\xce\xaf\"])\n\
         prefix_rule(pattern=[\"caf\xc3\xa9\"], \
         not_match=[\"cafe\xcc\x81\"])\n\
         prefix_rule(pattern=[\"set-content\"], \
         canonical_matching=True, \
         not_match=[\"set-c\xc3\xb8ntent\"])\n\
         prefix_rule(pattern=[\"bash\"], \
         not_match=[\"ba\xc5\xbfh\"])\n\
         prefix_rule(pattern=[\"Tool\", \"Run\"], \
         not_match=[\"tool Run\", \"Tool run\"])"
      <> None );
    (* ---- negative neighbours / differentials ---- *)
    ( "compiled domains later rule overrides, prompt ignored",
      match
        parse_one
          "network_rule(host=\"a.example.com\", \
           protocol=\"https\", decision=\"allow\")\n\
           network_rule(host=\"a.example.com\", \
           protocol=\"https\", decision=\"deny\")\n\
           network_rule(host=\"b.example.com\", \
           protocol=\"https\", decision=\"prompt\")\n\
           network_rule(host=\"a.example.com\", \
           protocol=\"http\", decision=\"allow\")"
      with
      | None -> false
      | Some policy ->
          P.compiled_network_domains policy
          = ([ "a.example.com" ], []) );
    ( "invalid decisions and protocols fail closed",
      error_contains
        "prefix_rule(pattern=[\"ls\"], decision=\"deny\")"
        "invalid decision: deny"
      && error_contains
           "prefix_rule(pattern=[\"ls\"], \
            decision=\"prompt-user\")"
           "invalid decision: prompt-user"
      && error_contains
           "network_rule(host=\"a.com\", protocol=\"ftp\", \
            decision=\"allow\")"
           "network_rule protocol must be one of"
      && parse_one
           "network_rule(host=\"a.com\", \
            protocol=\"https_connect\", decision=\"allow\")\n\
            network_rule(host=\"b.com\", \
            protocol=\"http-connect\", decision=\"deny\")"
         <> None );
    ( "invalid patterns fail closed with type names",
      error_contains "prefix_rule(pattern=[])"
        "pattern cannot be empty"
      && error_contains "prefix_rule(pattern=[[]])"
           "pattern alternatives cannot be empty"
      && error_contains "prefix_rule(pattern=[1])"
           "pattern element must be a string or list of \
            strings (got int)"
      && error_contains "prefix_rule(pattern=[[\"ls\", 1]])"
           "pattern alternative must be a string (got int)"
      && error_contains "prefix_rule(pattern=[True])"
           "(got bool)" );
    ( "invalid examples fail closed",
      error_contains
        "prefix_rule(pattern=[\"ls\"], match=[\"\"])"
        "example cannot be an empty string"
      && error_contains
           "prefix_rule(pattern=[\"ls\"], match=[[]])"
           "example cannot be an empty list"
      && error_contains
           "prefix_rule(pattern=[\"ls\"], match=[1])"
           "example must be a string or list of strings \
            (got int)"
      && error_contains
           "prefix_rule(pattern=[\"ls\"], match=[[1]])"
           "example tokens must be strings (got int)"
      && error_contains
           "prefix_rule(pattern=[\"ls\"], match=[\"'ls\"])"
           "invalid shell syntax"
      && parse_one
           "prefix_rule(pattern=[\"echo\", \"hi there\"], \
            match=[\"echo 'hi there'\"])"
         <> None );
    ( "example validation errors carry location, not_match \
       first",
      (match
         parse_error
           "prefix_rule(pattern=[\"git\"], match=[[\"svn\"]])"
       with
       | Some e ->
           B.contains_substring e.P.pe_message
             "expected every example to match"
           && e.P.pe_location <> None
       | None -> false)
      && (match
            parse_error
              "prefix_rule(pattern=[\"git\"], \
               match=[[\"svn\"]], not_match=[[\"git\"]])"
          with
          | Some e ->
              B.contains_substring e.P.pe_message
                "expected example to not match rule"
          | None -> false) );
    ( "example validation is per-file rules, accumulated \
       hosts",
      parse_ok
        [
          ( "first.rules",
            "prefix_rule(pattern=[\"git\"])\n\
             host_executable(name=\"git\", \
             paths=[\"/usr/bin/git\"])" );
          ( "second.rules",
            "prefix_rule(pattern=[\"git\", \"status\"], \
             match=[[\"/usr/bin/git\", \"status\"]])" );
        ]
      <> None
      && parse_ok
           [
             ("first.rules", "prefix_rule(pattern=[\"git\"])");
             ( "second.rules",
               "prefix_rule(pattern=[\"svn\"], \
                match=[[\"git\"]])" );
           ]
         = None );
    ( "justification unicode-whitespace-only rejected",
      error_contains
        "prefix_rule(pattern=[\"ls\"], \
         justification=\"\xc2\xa0\")"
        "justification cannot be empty"
      && B.validate_justification (Some "\xc2\xa0")
         = Error "justification cannot be empty" );
    ( "host name dot components rejected, paths normalized",
      error_contains
        "host_executable(name=\".\", paths=[])"
        "bare executable name"
      && error_contains
           "host_executable(name=\"..\", paths=[])"
           "bare executable name"
      && (match
            parse_one
              "host_executable(name=\"git\", \
               paths=[\"/usr/./bin/../bin/git\", \
               \"/usr/bin/git\"])"
          with
          | Some policy ->
              List.assoc_opt "git"
                policy.P.pol_host_executables
              = Some [ "/usr/bin/git" ]
          | None -> false) );
    ( "resolve flag and canonical flag flip outcomes",
      match
        parse_one
          "prefix_rule(pattern=[\"git\"], decision=\"prompt\")\n\
           prefix_rule(pattern=[\"Tool\"], \
           canonical_matching=True, decision=\"forbidden\")"
      with
      | None -> false
      | Some policy ->
          (P.check policy [ "/usr/bin/git" ] allow_all)
            .P.eval_decision
          = P.Allow
          && (P.check_with_options policy [ "/usr/bin/git" ]
                allow_all ~resolve_host_executables:true)
               .P.eval_decision
             = P.Prompt
          && (P.check policy [ "tool" ] allow_all)
               .P.eval_decision
             = P.Forbidden
          && (P.check policy [ "TOOL" ] allow_all)
               .P.eval_decision
             = P.Forbidden );
    ( "decision parameter differential",
      match
        ( check_of
            "prefix_rule(pattern=[\"ls\"], decision=\"allow\")"
            [ "ls" ] prompt_all,
          check_of
            "prefix_rule(pattern=[\"ls\"], \
             decision=\"forbidden\")"
            [ "ls" ] prompt_all )
      with
      | Some a, Some b ->
          a.P.eval_decision = P.Allow
          && b.P.eval_decision = P.Forbidden
      | _ -> false );
    ( "heuristics fallback differential and empty command",
      (P.check P.empty_policy [ "x" ] allow_all).P.eval_decision
      = P.Allow
      && (P.check P.empty_policy [ "x" ] prompt_all)
           .P.eval_decision
         = P.Prompt
      && P.check P.empty_policy [] prompt_all
         = evaluation P.Prompt
             [
               P.Heuristics_rule_match
                 { command = []; match_decision = P.Prompt };
             ]
      && (try
            ignore
              (P.check_multiple P.empty_policy [] allow_all);
            false
          with Failure _ -> true) );
    ( "relative program host fallback absolutizes",
      match
        parse_one
          "prefix_rule(pattern=[\"git\"], decision=\"prompt\")"
      with
      | None -> false
      | Some policy -> (
          match
            (P.check_with_options policy [ "./git" ] allow_all
               ~resolve_host_executables:true)
              .P.matched_rules
          with
          | [
              P.Prefix_rule_match
                { resolved_program = Some resolved; _ };
            ] ->
              String.starts_with ~prefix:"/" resolved
              && Filename.basename resolved = "git"
          | _ -> false) );
    ( "starlark surface neighbours fail closed",
      error_contains "unknown_rule(pattern=[\"ls\"])"
        "not found"
      && error_contains "x = 1" "expected `(`"
      && error_contains
           "prefix_rule(pattern=[\"ls\"]) prefix_rule(pattern=[\"rm\"])"
           "expected newline"
      && error_contains
           "prefix_rule(pattern=[\"ls\"], pattern=[\"rm\"])"
           "multiple values"
      && error_contains
           "prefix_rule(pattern=[\"ls\"], bogus=1)"
           "unexpected keyword"
      && error_contains
           "prefix_rule(decision=\"allow\", [\"ls\"])"
           "positional argument follows keyword"
      && parse_one
           "# comment\n\
            prefix_rule([\"ls\"], \"prompt\"); \
            network_rule(\"a.com\", \"https\", \"deny\") # tail\n"
         <> None );
    ( "allowed prefixes sorted deduped with alts rendered",
      match
        parse_one
          "prefix_rule(pattern=[\"git\", [\"status\", \
           \"diff\"]])\n\
           prefix_rule(pattern=[\"git\", [\"status\", \
           \"diff\"]])\n\
           prefix_rule(pattern=[\"rm\"], \
           decision=\"forbidden\")\n\
           prefix_rule(pattern=[\"ls\"])"
      with
      | None -> false
      | Some policy ->
          P.get_allowed_prefixes policy
          = [ [ "git"; "[status|diff]" ]; [ "ls" ] ] );
    ( "merge overlay and fingerprint order independence",
      match
        ( parse_one
            "prefix_rule(pattern=[\"git\"])\n\
             host_executable(name=\"git\", \
             paths=[\"/usr/bin/git\"])",
          parse_one
            "prefix_rule(pattern=[\"ls\"])\n\
             host_executable(name=\"git\", \
             paths=[\"/opt/bin/git\"])" )
      with
      | Some a, Some b ->
          let merged = P.merge_overlay a b in
          List.assoc_opt "git" merged.P.pol_host_executables
          = Some [ "/opt/bin/git" ]
          && P.requirements_fingerprint
               (P.merge_overlay a b)
             = P.requirements_fingerprint
                 (P.merge_overlay b a)
      | _ -> false );
    ( "add network rule validates host and justification",
      (match
         P.add_network_rule P.empty_policy
           ~host:"Example.COM." ~protocol:B.Https
           ~decision:P.Forbidden ~justification:None
       with
       | Ok policy ->
           P.compiled_network_domains policy
           = ([], [ "example.com" ])
       | Error _ -> false)
      && (match
            P.add_network_rule P.empty_policy ~host:"*.com"
              ~protocol:B.Https ~decision:P.Allow
              ~justification:None
          with
          | Error e ->
              B.contains_substring e.P.pe_message "wildcards"
          | Ok _ -> false)
      && (match
            P.add_network_rule P.empty_policy ~host:"a.com"
              ~protocol:B.Https ~decision:P.Allow
              ~justification:(Some "  ")
          with
          | Error _ -> true
          | Ok _ -> false) );
    ( "canonical folding neighbours",
      P.canonical_key "\xef\xac\x80" = "ff"
      && P.canonical_key "\xe2\x84\xaa" = "k"
      && P.canonical_key "\xc4\xb0" = "i\xcc\x87"
      && P.canonical_key "\xea\xb0\x80"
         = P.canonical_key "\xe1\x84\x80\xe1\x85\xa1"
      && P.canonical_key "STRASSE"
         = P.canonical_key "stra\xc3\x9fe"
      && P.canonical_key "cafe" <> P.canonical_key "caf\xc3\xa9"
    );
    ( "preserves managed network denial and host map",
      match
        ( parse_one
            "network_rule(host=\"a.com\", protocol=\"https\", \
             decision=\"deny\")",
          parse_one
            "network_rule(host=\"a.com\", protocol=\"https\", \
             decision=\"deny\")\n\
             network_rule(host=\"a.com\", protocol=\"https\", \
             decision=\"allow\")" )
      with
      | Some managed, Some weakened ->
          P.preserves_managed_requirements managed managed
          && not
               (P.preserves_managed_requirements weakened
                  managed)
          && not
               (P.preserves_managed_requirements
                  (P.set_host_executable_paths managed "git"
                     [ "/usr/bin/git" ])
                  managed)
      | _ -> false );
    ( "evaluation is_match distinguishes heuristics",
      (match check_of "prefix_rule(pattern=[\"ls\"])" [ "ls" ]
               allow_all with
       | Some ev -> P.evaluation_is_match ev
       | None -> false)
      && not
           (P.evaluation_is_match
              (P.check P.empty_policy [ "ls" ] allow_all)) );
  ]
