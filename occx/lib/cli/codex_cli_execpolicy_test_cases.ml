(* Cli execpolicy integration-test bodies (2026-12-23,
   no-network/no-debug; hard rule to 2026-12-24 07:36 CST).

   Upstream source (52baeae): execpolicy/tests/basic.rs
   (1086 lines, 31 #[test] cases).  Earlier rounds
   inventoried the file and its test names only
   (codex_cli_adjacent_inventory); this module transcribes
   the bodies 1:1 as data + decision functions: policy
   fixtures verbatim, expected Evaluation values, error
   substrings, host-executable resolution arms and the
   canonical-matching example tables.  The rule-matching
   engine itself is codex-execpolicy-rules, owned outside
   this partition (see codex_cli_execpolicy_bodies);
   expected evaluations enter here as classified results
   the differential loop replays after the hard rule.
   Nothing here parses Starlark or runs a process.

   Reuse: ococ lib/cli.ml / lib/json.ml checked -- opencode
   has no execpolicy rule shapes, nothing carried verbatim
   per lion criterion; copy-style reuse only, no link to
   ocaml_opencode_lib.  In-library reuse:
   Codex_cli_execpolicy_bodies decision vocabulary and
   Codex_cli_adjacent_inventory test-name table.
   New-write share: 100% (fixture bytes copied 1:1). *)

(* ---- shared vocabulary (execpolicy/src/lib.rs re-exports) ---- *)

type decision = Allow | Prompt | Forbidden

let decision_name = function
  | Allow -> "allow"
  | Prompt -> "prompt"
  | Forbidden -> "forbidden"

(* Strictness order pinned by strictest_decision_wins_*
   cases: forbidden > prompt > allow. *)
let decision_rank = function Allow -> 0 | Prompt -> 1 | Forbidden -> 2

let strictest decisions =
  List.fold_left
    (fun acc d -> if decision_rank d > decision_rank acc then d else acc)
    Allow decisions

type pattern_token = Single of string | Alts of string list

type prefix_rule_snapshot = {
  pr_canonical_matching : bool;
  pr_first : string;
  pr_rest : pattern_token list;
  pr_decision : decision;
  pr_justification : string option;
}

type rule_match =
  | Prefix_rule_match of {
      matched_prefix : string list;
      match_decision : decision;
      resolved_program : string option;
      justification : string option;
    }
  | Heuristics_rule_match of {
      command : string list;
      match_decision : decision;
    }

type evaluation = {
  eval_decision : decision;
  eval_matched_rules : rule_match list;
}

let prefix_match prefix decision =
  Prefix_rule_match
    {
      matched_prefix = prefix;
      match_decision = decision;
      resolved_program = None;
      justification = None;
    }

let heuristics_match command decision =
  Heuristics_rule_match { command; match_decision = decision }

(* Evaluation decision is the strictest matched decision;
   an empty match list never occurs upstream because the
   heuristics fallback always contributes one match. *)
let evaluation_of_matches matches =
  {
    eval_decision =
      strictest
        (List.map
           (function
             | Prefix_rule_match m -> m.match_decision
             | Heuristics_rule_match m -> m.match_decision)
           matches);
    eval_matched_rules = matches;
  }

(* Harness helpers transcribed from the file head:
   tokens, allow_all/prompt_all heuristics, absolute_path
   expect wording, host_absolute_path (C:\ root on
   windows, / elsewhere), host_executable_name (.exe on
   windows), starlark_string backslash-then-quote escape,
   rule_snapshots panic wording. *)
let allow_all _command = Allow
let prompt_all _command = Prompt
let absolute_path_expect = "path should be absolute"

let host_absolute_path ~windows segments =
  let root = if windows then "C:\\" else "/" in
  let sep = if windows then "\\" else "/" in
  root ^ String.concat sep segments

let host_executable_name ~windows name =
  if windows then name ^ ".exe" else name

let starlark_string value =
  let buf = Buffer.create (String.length value) in
  String.iter
    (fun c ->
      if c = '\\' then Buffer.add_string buf "\\\\"
      else if c = '"' then Buffer.add_string buf "\\\""
      else Buffer.add_char buf c)
    value;
  Buffer.contents buf

let rule_snapshot_panic = "unexpected rule type in RuleRef: {rule:?}"

(* ---- append_allow_prefix_rule_dedupes_existing_rule ---- *)

(* blocking_append_allow_prefix_rule twice with ["python3"]
   into <tmp>/rules/default.rules leaves exactly one line. *)
let append_dedupe_policy_path = "rules/default.rules"
let append_dedupe_prefix = [ "python3" ]

let append_dedupe_expected_contents =
  "prefix_rule(pattern=[\"python3\"], decision=\"allow\")\n"

(* ---- network rules ---- *)

let network_rules_fixture =
  "\n\
   network_rule(host = \"google.com\", protocol = \"http\", decision = \
   \"allow\")\n\
   network_rule(host = \"api.github.com\", protocol = \"https\", decision \
   = \"allow\")\n\
   network_rule(host = \"blocked.example.com\", protocol = \"https\", \
   decision = \"deny\")\n\
   network_rule(host = \"prompt-only.example.com\", protocol = \"https\", \
   decision = \"prompt\")\n    "

type network_rule = {
  nr_host : string;
  nr_protocol : string; (* http | https *)
  nr_decision : string; (* allow | deny | prompt *)
}

let network_rules_expected =
  [
    { nr_host = "google.com"; nr_protocol = "http"; nr_decision = "allow" };
    {
      nr_host = "api.github.com";
      nr_protocol = "https";
      nr_decision = "allow";
    };
    {
      nr_host = "blocked.example.com";
      nr_protocol = "https";
      nr_decision = "deny";
    };
    {
      nr_host = "prompt-only.example.com";
      nr_protocol = "https";
      nr_decision = "prompt";
    };
  ]

(* compiled_network_domains: allow -> allowed in source
   order, deny -> denied, prompt contributes to neither. *)
let compiled_network_domains rules =
  let pick decision =
    List.filter_map
      (fun r -> if r.nr_decision = decision then Some r.nr_host else None)
      rules
  in
  (pick "allow", pick "deny")

let network_wildcard_fixture =
  "network_rule(host=\"*\", protocol=\"http\", decision=\"allow\")"

let network_wildcard_error_substring = "wildcards are not allowed"
let network_wildcard_expect = "wildcard network_rule host should fail"

(* ---- basic / justification / add_prefix_rule ---- *)

type check_case = {
  cc_name : string;
  cc_policy_file : string;
  cc_policy_src : string;
  cc_command : string list;
  cc_heuristics : string; (* allow_all | prompt_all *)
  cc_expected : evaluation;
}

let basic_match_case =
  {
    cc_name = "basic_match";
    cc_policy_file = "test.rules";
    cc_policy_src = "\nprefix_rule(\n    pattern = [\"git\", \"status\"],\n)\n    ";
    cc_command = [ "git"; "status" ];
    cc_heuristics = "allow_all";
    cc_expected =
      evaluation_of_matches [ prefix_match [ "git"; "status" ] Allow ];
  }

let justification_forbidden_case =
  {
    cc_name = "justification_is_attached_to_forbidden_matches";
    cc_policy_file = "test.rules";
    cc_policy_src =
      "\n\
       prefix_rule(\n    pattern = [\"rm\"],\n    decision = \
       \"forbidden\",\n    justification = \"destructive command\",\n)\n    ";
    cc_command = [ "rm"; "-rf"; "/some/important/folder" ];
    cc_heuristics = "allow_all";
    cc_expected =
      evaluation_of_matches
        [
          Prefix_rule_match
            {
              matched_prefix = [ "rm" ];
              match_decision = Forbidden;
              resolved_program = None;
              justification = Some "destructive command";
            };
        ];
  }

let justification_allow_case =
  {
    cc_name = "justification_can_be_used_with_allow_decision";
    cc_policy_file = "test.rules";
    cc_policy_src =
      "\n\
       prefix_rule(\n    pattern = [\"ls\"],\n    decision = \"allow\",\n    \
       justification = \"safe and commonly used\",\n)\n    ";
    cc_command = [ "ls"; "-l" ];
    (* prompt_all heuristics: the allow rule still wins. *)
    cc_heuristics = "prompt_all";
    cc_expected =
      evaluation_of_matches
        [
          Prefix_rule_match
            {
              matched_prefix = [ "ls" ];
              match_decision = Allow;
              resolved_program = None;
              justification = Some "safe and commonly used";
            };
        ];
  }

let justification_empty_fixture =
  "\n\
   prefix_rule(\n    pattern = [\"ls\"],\n    decision = \"prompt\",\n    \
   justification = \"   \",\n)\n    "

let justification_empty_error_substring =
  "invalid rule: justification cannot be empty"

(* add_prefix_rule_extends_policy: Policy::empty +
   add_prefix_rule(["ls","-l"], Prompt); the stored rule
   snapshot and the check evaluation below. *)
let add_prefix_rule_snapshot =
  {
    pr_canonical_matching = false;
    pr_first = "ls";
    pr_rest = [ Single "-l" ];
    pr_decision = Prompt;
    pr_justification = None;
  }

let add_prefix_rule_evaluation =
  evaluation_of_matches [ prefix_match [ "ls"; "-l" ] Prompt ]

let add_prefix_rule_command = [ "ls"; "-l"; "/some/important/folder" ]

(* add_prefix_rule_rejects_empty_prefix:
   RuleError::InvalidPattern("prefix cannot be empty"),
   any other variant panics with the wording below. *)
let empty_prefix_error = ("InvalidPattern", "prefix cannot be empty")
let empty_prefix_panic = "expected InvalidPattern(..), got {other:?}"

(* ---- parses_multiple_policy_files ---- *)

let multiple_files_fixtures =
  [
    ( "first.rules",
      "\nprefix_rule(\n    pattern = [\"git\"],\n    decision = \"prompt\",\n)\n    "
    );
    ( "second.rules",
      "\n\
       prefix_rule(\n    pattern = [\"git\", \"commit\"],\n    decision = \
       \"forbidden\",\n)\n    " );
  ]

let multiple_files_git_snapshots =
  [
    {
      pr_canonical_matching = false;
      pr_first = "git";
      pr_rest = [];
      pr_decision = Prompt;
      pr_justification = None;
    };
    {
      pr_canonical_matching = false;
      pr_first = "git";
      pr_rest = [ Single "commit" ];
      pr_decision = Forbidden;
      pr_justification = None;
    };
  ]

let multiple_files_status_evaluation =
  evaluation_of_matches [ prefix_match [ "git" ] Prompt ]

let multiple_files_commit_evaluation =
  evaluation_of_matches
    [
      prefix_match [ "git" ] Prompt;
      prefix_match [ "git"; "commit" ] Forbidden;
    ]

(* ---- alias expansion ---- *)

(* only_first_token_alias_expands_to_multiple_rules:
   pattern [["bash","sh"],["-c","-l"]] stores one rule per
   first-token alias; the tail stays a single Alts token. *)
let first_alias_fixture =
  "\nprefix_rule(\n    pattern = [[\"bash\", \"sh\"], [\"-c\", \"-l\"]],\n)\n    "

let first_alias_snapshots =
  List.map
    (fun first ->
      {
        pr_canonical_matching = false;
        pr_first = first;
        pr_rest = [ Alts [ "-c"; "-l" ] ];
        pr_decision = Allow;
        pr_justification = None;
      })
    [ "bash"; "sh" ]

let first_alias_evaluations =
  [
    ( [ "bash"; "-c"; "echo"; "hi" ],
      evaluation_of_matches [ prefix_match [ "bash"; "-c" ] Allow ] );
    ( [ "sh"; "-l"; "echo"; "hi" ],
      evaluation_of_matches [ prefix_match [ "sh"; "-l" ] Allow ] );
  ]

(* tail_aliases_are_not_cartesian_expanded: one npm rule,
   two Alts tail tokens, no cross-product rules. *)
let tail_alias_fixture =
  "\n\
   prefix_rule(\n    pattern = [\"npm\", [\"i\", \"install\"], \
   [\"--legacy-peer-deps\", \"--no-save\"]],\n)\n    "

let tail_alias_snapshot =
  {
    pr_canonical_matching = false;
    pr_first = "npm";
    pr_rest =
      [ Alts [ "i"; "install" ]; Alts [ "--legacy-peer-deps"; "--no-save" ] ];
    pr_decision = Allow;
    pr_justification = None;
  }

let tail_alias_evaluations =
  [
    ( [ "npm"; "i"; "--legacy-peer-deps" ],
      evaluation_of_matches
        [ prefix_match [ "npm"; "i"; "--legacy-peer-deps" ] Allow ] );
    ( [ "npm"; "install"; "--no-save"; "leftpad" ],
      evaluation_of_matches
        [ prefix_match [ "npm"; "install"; "--no-save" ] Allow ] );
  ]

(* ---- match / not_match examples ---- *)

let match_examples_fixture =
  "\n\
   prefix_rule(\n    pattern = [\"git\", \"status\"],\n    match = [[\"git\", \
   \"status\"], \"git status\"],\n    not_match = [\n        [\"git\", \
   \"--config\", \"color.status=always\", \"status\"],\n        \"git --config \
   color.status=always status\",\n    ],\n)\n    "

(* The not_match command falls through to heuristics
   (allow_all), it does not match the git-status rule. *)
let match_examples_evaluations =
  [
    ( [ "git"; "status" ],
      evaluation_of_matches [ prefix_match [ "git"; "status" ] Allow ] );
    ( [ "git"; "--config"; "color.status=always"; "status" ],
      evaluation_of_matches
        [
          heuristics_match
            [ "git"; "--config"; "color.status=always"; "status" ]
            Allow;
        ] );
  ]

(* ---- strictest decision / heuristics fallback ---- *)

let strictest_fixture =
  "\n\
   prefix_rule(\n    pattern = [\"git\"],\n    decision = \"prompt\",\n)\n\
   prefix_rule(\n    pattern = [\"git\", \"commit\"],\n    decision = \
   \"forbidden\",\n)\n    "

let strictest_commit_evaluation = multiple_files_commit_evaluation

(* check_multiple concatenates matches in command order:
   git-status contributes [git prompt], git-commit
   contributes [git prompt; git commit forbidden]. *)
let strictest_multiple_commands =
  [ [ "git"; "status" ]; [ "git"; "commit"; "-m"; "hi" ] ]

let strictest_multiple_evaluation =
  evaluation_of_matches
    [
      prefix_match [ "git" ] Prompt;
      prefix_match [ "git" ] Prompt;
      prefix_match [ "git"; "commit" ] Forbidden;
    ]

let heuristics_only_evaluation =
  evaluation_of_matches [ heuristics_match [ "python" ] Prompt ]

(* ---- host_executable declarations ---- *)

(* parses_host_executable_paths: duplicate paths dedupe,
   declaration order kept (homebrew before usr). *)
let host_paths_declaration ~windows =
  let homebrew =
    host_absolute_path ~windows [ "opt"; "homebrew"; "bin"; "git" ]
  in
  let usr = host_absolute_path ~windows [ "usr"; "bin"; "git" ] in
  ( Printf.sprintf
      "\nhost_executable(\n    name = \"git\",\n    paths = [\n        \
       \"%s\",\n        \"%s\",\n        \"%s\",\n    ],\n)\n"
      (starlark_string homebrew) (starlark_string usr)
      (starlark_string usr),
    [ homebrew; usr ] )

let host_executable_error_cases =
  [
    ( "host_executable_rejects_non_absolute_path",
      "\nhost_executable(name = \"git\", paths = [\"git\"])\n",
      "host_executable paths must be absolute" );
    ( "host_executable_rejects_name_with_path_separator",
      (* name = the absolute git path itself *)
      "host_executable(name = \"<git-path>\", paths = [\"<git-path>\"])",
      "host_executable name must be a bare executable name" );
    ( "host_executable_rejects_path_with_wrong_basename",
      "host_executable(name = \"git\", paths = [\"<usr-bin-rg>\"])",
      "must have basename `git`" );
  ]

(* host_executable_last_definition_wins: shared.rules usr
   then user.rules homebrew -> only homebrew remains. *)
let host_last_definition_wins ~windows =
  let usr = host_absolute_path ~windows [ "usr"; "bin"; "git" ] in
  let homebrew =
    host_absolute_path ~windows [ "opt"; "homebrew"; "bin"; "git" ]
  in
  ( [
      ( "shared.rules",
        Printf.sprintf "host_executable(name = \"git\", paths = [\"%s\"])"
          (starlark_string usr) );
      ( "user.rules",
        Printf.sprintf "host_executable(name = \"git\", paths = [\"%s\"])"
          (starlark_string homebrew) );
    ],
    [ homebrew ] )

(* ---- host-executable resolution arms ---- *)

(* check_with_options(resolve_host_executables=true)
   outcomes, one record per upstream case.  resolved is
   Some path when the basename rule matched through
   resolution, None for exact matches and heuristics. *)
type resolution_case = {
  rc_name : string;
  rc_rule_decision : decision;
  rc_declared_paths : string list option;
    (* None: no host_executable declaration at all *)
  rc_command_program : string; (* segments joined, host form *)
  rc_expected : evaluation;
}

let resolution_cases ~windows =
  let git = host_executable_name ~windows "git" in
  let usr_git = host_absolute_path ~windows [ "usr"; "bin"; git ] in
  let usr_git_bare = host_absolute_path ~windows [ "usr"; "bin"; "git" ] in
  let other_git =
    host_absolute_path ~windows [ "opt"; "homebrew"; "bin"; "git" ]
  in
  let resolved_prompt program =
    evaluation_of_matches
      [
        Prefix_rule_match
          {
            matched_prefix = [ "git"; "status" ];
            match_decision = Prompt;
            resolved_program = Some program;
            justification = None;
          };
      ]
  in
  [
    {
      rc_name = "host_executable_resolution_uses_basename_rule_when_allowed";
      rc_rule_decision = Prompt;
      rc_declared_paths = Some [ usr_git ];
      rc_command_program = usr_git;
      rc_expected = resolved_prompt usr_git;
    };
    {
      rc_name = "host_executable_resolution_respects_explicit_empty_allowlist";
      rc_rule_decision = Prompt;
      rc_declared_paths = Some [];
      rc_command_program = usr_git_bare;
      rc_expected =
        evaluation_of_matches
          [ heuristics_match [ usr_git_bare; "status" ] Allow ];
    };
    {
      rc_name = "host_executable_resolution_ignores_path_not_in_allowlist";
      rc_rule_decision = Prompt;
      rc_declared_paths = Some [ usr_git_bare ];
      rc_command_program = other_git;
      rc_expected =
        evaluation_of_matches
          [ heuristics_match [ other_git; "status" ] Allow ];
    };
    {
      rc_name = "host_executable_resolution_falls_back_without_mapping";
      rc_rule_decision = Prompt;
      rc_declared_paths = None;
      rc_command_program = usr_git_bare;
      rc_expected =
        evaluation_of_matches
          [
            Prefix_rule_match
              {
                matched_prefix = [ "git" ];
                match_decision = Prompt;
                resolved_program = Some usr_git_bare;
                justification = None;
              };
          ];
    };
    {
      (* Exact absolute-path allow rule beats the basename
         prompt rule; resolved_program stays None. *)
      rc_name = "host_executable_resolution_does_not_override_exact_match";
      rc_rule_decision = Allow;
      rc_declared_paths = Some [ usr_git_bare ];
      rc_command_program = usr_git_bare;
      rc_expected =
        evaluation_of_matches [ prefix_match [ usr_git_bare ] Allow ];
    };
  ]

(* prefix_rule_examples_honor_host_executable_resolution:
   parse-only case; match example is the allowed path,
   not_match the homebrew path, declaration allows usr. *)
let examples_resolution_fixture ~windows =
  let git = host_executable_name ~windows "git" in
  let allowed = host_absolute_path ~windows [ "usr"; "bin"; git ] in
  let other = host_absolute_path ~windows [ "opt"; "homebrew"; "bin"; git ] in
  Printf.sprintf
    "\n\
     prefix_rule(\n    pattern = [\"git\", \"status\"],\n    match = \
     [[\"%s\", \"status\"]],\n    not_match = [[\"%s\", \"status\"]],\n)\n\
     host_executable(name = \"git\", paths = [\"%s\"])\n"
    (starlark_string allowed) (starlark_string other)
    (starlark_string allowed)

(* canonical_host_executable_resolution_uses_only_relevant_
   declarations: bash and long-s bash are distinct lookup
   keys (also on windows); parse-only case. *)
let canonical_declarations_fixture ~windows =
  let bash =
    host_absolute_path ~windows
      [ "usr"; "bin"; host_executable_name ~windows "bash" ]
  in
  let long_s =
    host_absolute_path ~windows
      [ "usr"; "bin"; host_executable_name ~windows "ba\xc5\xbfh" ]
  in
  Printf.sprintf
    "\n\
     prefix_rule(pattern = [\"bash\"], canonical_matching = True, decision \
     = \"forbidden\",\n            match = [[\"%s\"]], not_match = \
     [[\"%s\"]])\n\
     host_executable(name = \"bash\", paths = [\"%s\"])\n\
     host_executable(name = \"ba\xc5\xbfh\", paths = [\"%s\"])\n"
    (starlark_string bash) (starlark_string long_s) (starlark_string bash)
    (starlark_string long_s)

(* ---- managed-requirements preservation ---- *)

(* inherited_absolute_amendments_preserve_managed_basename_
   restrictions: managed rule git [push|send-pack]
   canonical forbidden; an absolute-path amendment is
   accepted only when it cannot bypass the restriction.
   The long-s PU\xc5\xbfH row pins canonical case folding. *)
let managed_basename_fixture =
  "prefix_rule(pattern = [\"git\", [\"push\", \"send-pack\"]], \
   canonical_matching=True, decision = \"forbidden\")"

let managed_amendment_rows =
  [
    ([ "status" ], Allow, true);
    ([], Allow, false);
    ([ "send-pack"; "origin" ], Allow, false);
    ([ "PU\xc5\xbfH" ], Allow, false);
    ([ "push" ], Forbidden, true);
  ]

(* Overlay arm: an absolute-path canonical rule merged
   over the managed policy; a bare absolute allow
   amendment is accepted iff canonical_matching=True. *)
let managed_overlay_rows = [ ("True", true); ("False", false) ]

let managed_overlay_fixture ~windows canonical =
  let git =
    host_absolute_path ~windows
      [ "usr"; "bin"; host_executable_name ~windows "git" ]
  in
  Printf.sprintf
    "prefix_rule(pattern=[\"%s\", [\"push\", \"send-pack\"]], \
     canonical_matching=%s, decision=\"forbidden\")"
    (starlark_string git) canonical

(* inherited_absolute_amendment_respects_existing_exact_
   denials: managed git push forbidden plus an exact
   absolute denial; bare absolute allow accepted iff the
   exact denial is [git push] (not [git push origin]). *)
let exact_denial_rows = [ ([ "push" ], true); ([ "push"; "origin" ], false) ]

(* ---- canonical_matching_prefix_matches_each_token ---- *)

(* Parse-only case: every match/not_match example is
   enforced at parse time.  Fixture verbatim, including
   the decomposed-accent and fullwidth examples; the
   alpha rule uses Starlark \u escapes upstream. *)
let canonical_tokens_fixture =
  "\n\
   prefix_rule(pattern=[[\"Tool\", \"bash\"], \"Run\", [\"ONE\", \"two\", \
   \"set\"]], canonical_matching=True,\n            match=[\"TOOL rUn Two \
   extra\", \"bA\xc5\xbfh RUN one\", \"bash run \xc5\xbfet\"],\n            \
   not_match=[\"TOOL run three\", \"tool runner two\"])\n\
   prefix_rule(pattern=[\"caf\xc3\xa9\", [\"r\xc3\xa9sum\xc3\xa9\", \
   \"run\"]], canonical_matching=True,\n            match=[\"CAFE\xcc\x81 \
   RE\xcc\x81SUME\xcc\x81\"], not_match=[\"cafe resume\", \
   \"\xef\xbd\x83af\xc3\xa9 r\xc3\xa9sum\xc3\xa9\"])\n\
   # Full case folding can expand one character into two, within a single \
   token.\n\
   prefix_rule(pattern=[\"stra\xc3\x9fe\"], canonical_matching=True,\n            \
   match=[\"STRASSE\"], not_match=[\"STRAS SE\"])\n\
   # U+0345 folds to a spacing iota. Reorder the acute accent before \
   folding\n\
   # so it stays attached to the alpha.\n\
   prefix_rule(pattern=[\"\xce\xb1\\u0345\\u0301\"], \
   canonical_matching=True,\n            match=[\"\xce\xac\xce\xb9\"], \
   not_match=[\"\xce\xb1\xce\xaf\"])\n\
   prefix_rule(pattern=[\"caf\xc3\xa9\"], not_match=[\"cafe\xcc\x81\"])\n\
   prefix_rule(pattern=[\"set-content\"], canonical_matching=True, \
   not_match=[\"set-c\xc3\xb8ntent\"])\n\
   prefix_rule(pattern=[\"bash\"], not_match=[\"ba\xc5\xbfh\"])\n\
   prefix_rule(pattern=[\"Tool\", \"Run\"], not_match=[\"tool Run\", \"Tool \
   run\"])\n"

(* ---- case inventory + self-check ---- *)

let basic_test_names =
  [
    "append_allow_prefix_rule_dedupes_existing_rule";
    "network_rules_compile_into_domain_lists";
    "network_rule_rejects_wildcard_hosts";
    "basic_match";
    "justification_is_attached_to_forbidden_matches";
    "justification_can_be_used_with_allow_decision";
    "justification_cannot_be_empty";
    "add_prefix_rule_extends_policy";
    "add_prefix_rule_rejects_empty_prefix";
    "parses_multiple_policy_files";
    "only_first_token_alias_expands_to_multiple_rules";
    "tail_aliases_are_not_cartesian_expanded";
    "match_and_not_match_examples_are_enforced";
    "strictest_decision_wins_across_matches";
    "strictest_decision_across_multiple_commands";
    "heuristics_match_is_returned_when_no_policy_matches";
    "parses_host_executable_paths";
    "host_executable_rejects_non_absolute_path";
    "host_executable_rejects_name_with_path_separator";
    "host_executable_rejects_path_with_wrong_basename";
    "host_executable_last_definition_wins";
    "host_executable_resolution_uses_basename_rule_when_allowed";
    "inherited_absolute_amendments_preserve_managed_basename_restrictions";
    "inherited_absolute_amendment_respects_existing_exact_denials";
    "prefix_rule_examples_honor_host_executable_resolution";
    "canonical_host_executable_resolution_uses_only_relevant_declarations";
    "host_executable_resolution_respects_explicit_empty_allowlist";
    "host_executable_resolution_ignores_path_not_in_allowlist";
    "host_executable_resolution_falls_back_without_mapping";
    "host_executable_resolution_does_not_override_exact_match";
    "canonical_matching_prefix_matches_each_token";
  ]

let execpolicy_test_cases_check () =
  let allowed, denied = compiled_network_domains network_rules_expected in
  [
    ("31 basic tests", List.length basic_test_names = 31);
    ( "network domains compiled",
      allowed = [ "google.com"; "api.github.com" ]
      && denied = [ "blocked.example.com" ] );
    ( "strictest wins",
      strictest [ Allow; Prompt; Forbidden ] = Forbidden
      && strictest [ Prompt; Allow ] = Prompt );
    ( "check_multiple match order",
      List.length strictest_multiple_evaluation.eval_matched_rules = 3
      && strictest_multiple_evaluation.eval_decision = Forbidden );
    ( "starlark escape order",
      starlark_string "a\\b\"c" = "a\\\\b\\\"c" );
    ( "host path arms",
      host_absolute_path ~windows:false [ "usr"; "bin"; "git" ]
      = "/usr/bin/git"
      && host_executable_name ~windows:true "git" = "git.exe" );
    ( "resolution arms",
      List.length (resolution_cases ~windows:false) = 5 );
    ( "amendment rows",
      List.length managed_amendment_rows = 5
      && List.length exact_denial_rows = 2 );
  ]
