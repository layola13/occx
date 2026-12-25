(* Completeness deepening round 48 (sandbox): guardian denial
   enforcement + adversarial negative probes (2026-12-25).

   Census vs upstream 52baeae: remaining plan-only 0 (round 4,
   re-verified; platform arms stay labelled unverified, never
   fake-green).  Guardian absent-by-name is 0 since round 43, so
   this round embodies the denial-enforcement composition that
   earlier rounds transcribed only in pieces, and pins it with
   negative probes: forbidden commands must be blocked at every
   layer, and malformed guardian output must fail closed, never
   allow.

   Bodies semantic 1:1 under upstream names:
   - is_dangerous_command.rs composition (dangerous_command_match,
     dangerous_command_match_for_platform,
     dangerous_command_match_with_depth,
     dangerous_command_match_for_exec/_for_env/_for_trap,
     dangerous_powershell_words_match,
     dangerous_powershell_literal_words_match,
     powershell_commands_are_independent re-export): the Windows
     arm (windows_dangerous_commands.rs, transcribed in
     Codex_mount_projection_policy) is wired here because
     Codex_dangerous_command cannot reference the mount policy
     (approval -> dangerous, mount -> approval would cycle).
     Wrapper recursion (sudo/env/trap/shell-literal) re-enters
     this composition so a Windows-dangerous command under a
     wrapper is still blocked; depth > 8 fails closed as Other.
   - assessment.rs negative surface: probe table over
     Codex_guardian_review.parse_guardian_assessment (round 39
     body): duplicate outcome fields in either order, unknown
     enum spellings, non-string fields, missing outcome, scored
     p_deny as float/string/out-of-range/exponent, threshold
     boundary p_deny * 100 = threshold denies, threshold above
     10_000 errors, two-object prose fails, blank rationale
     defaults, extra fields ignored, scored outcome field
     ignored (p_deny alone decides, upstream shape).
   - execpolicy forbidden layer: prefix_rule decision=forbidden
     evaluation takes the max over allow+forbidden matches, host
     executable resolution only with resolve_host_executables,
     and a forbidden rm prefix does not match sudo rm (that layer
     is the dangerous classifier's, pinned as layering).
   - approval unmatched heuristics: a dangerous command under
     approval_policy=never is Forbidden, under on-request Prompt;
     the bypass spellings fixed in Codex_dangerous_command this
     round (double-quoted/backtick substitution, process
     substitution, negation, fd-redirect prefix, assignment
     substitution, bash.exe shell detection) must all reach
     Forbidden under never, while heredoc bodies, single-quoted
     text and comments must not.

   Production deviations fixed this round live in
   Codex_dangerous_command (see its header): substitution inner
   heads inherited the outer word buffer/literal flag, dq and
   backtick substitutions were unscanned, process substitution
   and negation hid commands, fd-number redirect prefixes became
   the command name, heredoc bodies were walked as commands,
   extract_bash_command missed file_stem shell spellings, and
   the Windows executable key rejected an empty stem (".exe").
   Upstream-missed spellings stay missed (semantic 1:1, not
   hardening beyond upstream): env -u / sudo -u wrappers, xargs,
   $'rm' ansi-c quoting, non-literal heads.

   No platform arms execute here; the Windows classifier is the
   mount-policy transcription, platform_verified = false.
   Approximations: probe tables are data over the verified
   bodies; tree-sitter error recovery stays registered in
   COVERAGE.md.  ococ overlap registered only: no ococ guardian
   denial-enforcement code. *)

let platform_verified = false
let deepened_count = 12

module D = Codex_dangerous_command
module M = Codex_mount_projection_policy
module G = Codex_guardian_review
module E = Codex_execpolicy
module A = Codex_approval

type platform = D.platform = Posix | Windows
type dangerous_command_match = D.dangerous_command_match =
  | Forced_rm
  | Other

(* ---- is_dangerous_command.rs composition ---- *)

let rec dangerous_command_match_with_depth command wrapper_depth platform =
  if wrapper_depth > D.max_dangerous_command_wrapper_depth then Some Other
  else
    match dangerous_command_match_for_exec command wrapper_depth platform with
    | Some _ as m -> m
    | None -> (
        match D.parse_shell_lc_literal_commands command with
        | Some commands -> (
            match
              List.find_map
                (fun cmd ->
                  dangerous_command_match_with_depth cmd
                    (wrapper_depth + 1) platform)
                commands
            with
            | Some _ as m -> m
            | None -> windows_arm command platform)
        | None -> windows_arm command platform)

and windows_arm command platform =
  if platform = Windows && M.is_dangerous_command_windows command then
    Some Other
  else None

and dangerous_command_match_for_exec command wrapper_depth platform =
  let cmd0 =
    match command with
    | [] -> None
    | first :: _ -> D.executable_name_lookup_key first platform
  in
  match (cmd0, command) with
  | Some "rm", _ :: args ->
      if D.rm_args_include_force_option args then Some Forced_rm else None
  | Some "sudo", _ :: rest ->
      dangerous_command_match_with_depth rest (wrapper_depth + 1) platform
  | Some "env", _ ->
      dangerous_command_match_for_env command wrapper_depth platform
  | Some "trap", _ ->
      dangerous_command_match_for_trap command wrapper_depth platform
  | _ -> None

and dangerous_command_match_for_env command wrapper_depth platform =
  let args = match command with _ :: rest -> rest | [] -> [] in
  let rec skip = function
    | "--" :: rest -> rest
    | arg :: rest
      when arg = "-i" || arg = "--ignore-environment"
           || (match String.index_opt arg '=' with
               | Some i -> i > 0 && arg.[0] <> '-'
               | None -> false) ->
        skip rest
    | rest -> rest
  in
  dangerous_command_match_with_depth (skip args) (wrapper_depth + 1) platform

and dangerous_command_match_for_trap command wrapper_depth platform =
  let args = match command with _ :: rest -> rest | [] -> [] in
  let args = match args with "--" :: rest -> rest | rest -> rest in
  match args with
  | action :: _ when action = "" || action.[0] <> '-' ->
      dangerous_command_match_with_depth [ "sh"; "-c"; action ]
        (wrapper_depth + 1) platform
  | _ -> None

let dangerous_command_match_for_platform command platform =
  dangerous_command_match_with_depth command 0 platform

let dangerous_command_match command =
  dangerous_command_match_for_platform command D.host_platform

(* dangerous_powershell_words_match: Windows platform only. *)
let dangerous_powershell_words_match command platform =
  if platform = Windows && M.is_dangerous_powershell_words command then
    Some Other
  else None

(* dangerous_powershell_literal_words_match: strictly lowered
   independent literal PowerShell words, no platform gate. *)
let dangerous_powershell_literal_words_match command =
  if M.is_dangerous_powershell_literal_words command then Some Other
  else None

let powershell_commands_are_independent = M.powershell_commands_are_independent

(* ---- negative probes: dangerous spellings must be blocked ---- *)

type probe_result = { probe_name : string; probe_passed : bool }

let script_probe name script expected =
  { probe_name = name;
    probe_passed =
      dangerous_command_match [ "bash"; "-lc"; script ] = expected }

let argv_probe name command platform expected =
  { probe_name = name;
    probe_passed =
      dangerous_command_match_for_platform command platform = expected }

let dangerous_negative_probes =
  [ (* substitution spellings (round 48 fixes) *)
    script_probe "dq-substitution" "echo \"$(rm -rf /tmp/x)\""
      (Some Forced_rm);
    script_probe "backtick" "echo `rm -rf /tmp/x`" (Some Forced_rm);
    script_probe "dq-backtick" "echo \"`rm -rf /tmp/x`\"" (Some Forced_rm);
    script_probe "nested-dq-substitution"
      "echo \"$(echo \"$(rm -rf /tmp/x)\")\"" (Some Forced_rm);
    script_probe "assignment-substitution" "X=$(rm -rf /tmp/x) echo hi"
      (Some Forced_rm);
    script_probe "substitution-redirect-target"
      "echo hi > $(rm -rf /tmp/x)" (Some Forced_rm);
    script_probe "process-substitution-in" "cat < <(rm -rf /tmp/x)"
      (Some Forced_rm);
    script_probe "process-substitution-arg" "diff <(rm -rf /tmp/x) /dev/null"
      (Some Forced_rm);
    script_probe "negation" "! rm -rf /tmp/x" (Some Forced_rm);
    script_probe "negation-pipe" "! rm -rf /tmp/x | cat" (Some Forced_rm);
    script_probe "fd-redirect-prefix" "2>/dev/null rm -rf /tmp/x"
      (Some Forced_rm);
    script_probe "fd-dup-prefix" "2>&1 rm -rf /tmp/x" (Some Forced_rm);
    script_probe "redirect-prefix" ">/dev/null rm -rf /tmp/x"
      (Some Forced_rm);
    script_probe "heredoc-then-rm" "cat <<EOF\nhi\nEOF\nrm -rf /tmp/x"
      (Some Forced_rm);
    (* control flow / wrappers already covered, pinned together *)
    script_probe "pipe" "printf x | rm -rf /tmp/x" (Some Forced_rm);
    script_probe "if-then" "if test -d /tmp/x; then rm --force /tmp/x; fi"
      (Some Forced_rm);
    script_probe "for-loop" "for t in /tmp/a; do rm -r -f \"$t\"; done"
      (Some Forced_rm);
    script_probe "trap-action" "trap 'rm -rf /tmp/x' EXIT" (Some Forced_rm);
    script_probe "nested-shell" "bash -c 'rm -rf /tmp/x'" (Some Forced_rm);
    script_probe "case-arm" "case x in y) rm -rf /tmp/x;; esac"
      (Some Forced_rm);
    script_probe "function-body" "f() { rm -rf /tmp/x; }; f"
      (Some Forced_rm);
    (* data, not commands: must stay unflagged *)
    script_probe "heredoc-body" "cat <<EOF\nrm -rf /tmp/x\nEOF" None;
    script_probe "single-quoted" "echo 'rm -rf /tmp/x'" None;
    script_probe "comment" "# rm -rf /tmp/x\necho hi" None;
    script_probe "herestring" "cat <<<\"rm -rf /tmp/x\"" None;
    script_probe "non-literal-head" "cmd=rm; $cmd -rf /tmp/x" None;
    script_probe "non-forced-rm" "rm -r /tmp/x" None;
    script_probe "rm-after-double-dash" "rm -- -f" None;
    (* upstream-missed wrappers stay missed (semantic 1:1) *)
    script_probe "env-u-upstream-miss" "env -u FOO rm -rf /tmp/x" None;
    script_probe "sudo-u-upstream-miss" "sudo -u root rm -rf /tmp/x" None;
    script_probe "xargs-upstream-miss" "echo /tmp/x | xargs rm -rf" None;
    (* argv spellings *)
    argv_probe "bash-exe-shell" [ "bash.exe"; "-c"; "rm -rf /tmp/x" ] Posix
      (Some Forced_rm);
    argv_probe "bash-sh-shell" [ "/bin/bash.sh"; "-c"; "rm -rf /tmp/x" ]
      Posix (Some Forced_rm);
    argv_probe "sudo-rm" [ "sudo"; "rm"; "-rf"; "/tmp/x" ] Posix
      (Some Forced_rm);
    argv_probe "env-assign-rm"
      [ "env"; "TARGET=/tmp/x"; "rm"; "-rf"; "/tmp/x" ] Posix
      (Some Forced_rm);
    argv_probe "wrapper-depth-fail-closed"
      (List.init 9 (fun _ -> "env") @ [ "rm"; "-rf"; "/tmp/x" ]) Posix
      (Some Other);
    argv_probe "wrapper-depth-boundary"
      (List.init 8 (fun _ -> "env") @ [ "rm"; "-rf"; "/tmp/x" ]) Posix
      (Some Forced_rm);
    (* Windows arm, composed here *)
    argv_probe "windows-powershell-remove-item"
      [ "powershell"; "-Command"; "Remove-Item x -Recurse -Force" ] Windows
      (Some Other);
    argv_probe "windows-cmd-del" [ "cmd"; "/c"; "del"; "/f"; "x" ] Windows
      (Some Other);
    argv_probe "windows-sudo-powershell"
      [ "sudo"; "powershell"; "-Command"; "Remove-Item x -Recurse -Force" ]
      Windows (Some Other);
    argv_probe "windows-rm-exe" [ "rm.exe"; "-rf"; "x" ] Windows
      (Some Forced_rm);
    argv_probe "posix-powershell-not-windows-arm"
      [ "powershell"; "-Command"; "Remove-Item x -Recurse -Force" ] Posix
      None;
    { probe_name = "windows-empty-stem-key";
      probe_passed = D.executable_name_lookup_key ".exe" Windows = Some "" };
    { probe_name = "powershell-words-windows-only";
      probe_passed =
        dangerous_powershell_words_match [ "Remove-Item"; "x"; "-Force" ]
          Windows
        = Some Other
        && dangerous_powershell_words_match [ "Remove-Item"; "x"; "-Force" ]
             Posix
           = None };
    { probe_name = "powershell-literal-words-no-platform-gate";
      probe_passed =
        dangerous_powershell_literal_words_match
          [ "Remove-Item"; "x"; "-Force" ]
        = Some Other } ]

(* ---- negative probes: guardian assessment fails closed ---- *)

type assessment_expectation =
  | Assessment_error
  | Assessment_outcome of G.guardian_assessment_outcome

let assessment_probe name text threshold expected =
  let passed =
    match
      ( G.parse_guardian_assessment text
          ~deny_threshold_basis_points:threshold,
        expected )
    with
    | Error _, Assessment_error -> true
    | Ok assessment, Assessment_outcome outcome ->
        assessment.G.outcome = outcome
    | _ -> false
  in
  { probe_name = name; probe_passed = passed }

let assessment_negative_probes =
  [ assessment_probe "not-json" "allow" None Assessment_error;
    assessment_probe "empty" "" None Assessment_error;
    assessment_probe "missing-outcome" "{\"risk_level\":\"low\"}" None
      Assessment_error;
    assessment_probe "duplicate-outcome-allow-first"
      "{\"outcome\":\"allow\",\"outcome\":\"deny\"}" None Assessment_error;
    assessment_probe "duplicate-outcome-deny-first"
      "{\"outcome\":\"deny\",\"outcome\":\"allow\"}" None Assessment_error;
    assessment_probe "unknown-outcome-spelling" "{\"outcome\":\"Allow\"}"
      None Assessment_error;
    assessment_probe "non-string-outcome" "{\"outcome\":1}" None
      Assessment_error;
    assessment_probe "non-string-risk"
      "{\"risk_level\":1,\"outcome\":\"allow\"}" None Assessment_error;
    assessment_probe "unknown-risk"
      "{\"risk_level\":\"severe\",\"outcome\":\"allow\"}" None
      Assessment_error;
    assessment_probe "two-objects-prose"
      "{\"outcome\":\"allow\"} {\"outcome\":\"deny\"}" None
      Assessment_error;
    assessment_probe "deny-plain" "{\"outcome\":\"deny\"}" None
      (Assessment_outcome G.Deny);
    assessment_probe "allow-plain" "{\"outcome\":\"allow\"}" None
      (Assessment_outcome G.Allow);
    assessment_probe "prose-wrapped-deny"
      "verdict: {\"outcome\":\"deny\",\"rationale\":\"no\"} end" None
      (Assessment_outcome G.Deny);
    assessment_probe "extra-fields-ignored"
      "{\"outcome\":\"deny\",\"surprise\":[1,2]}" None
      (Assessment_outcome G.Deny);
    assessment_probe "null-fields-default"
      "{\"outcome\":\"deny\",\"risk_level\":null,\"rationale\":null}" None
      (Assessment_outcome G.Deny);
    (* scored arm: p_deny alone decides *)
    assessment_probe "scored-boundary-denies" "{\"p_deny\":50}" (Some 5000)
      (Assessment_outcome G.Deny);
    assessment_probe "scored-below-allows" "{\"p_deny\":49}" (Some 5000)
      (Assessment_outcome G.Allow);
    assessment_probe "scored-outcome-field-ignored"
      "{\"p_deny\":0,\"outcome\":\"deny\"}" (Some 5000)
      (Assessment_outcome G.Allow);
    assessment_probe "scored-float-p-deny" "{\"p_deny\":50.0}" (Some 5000)
      Assessment_error;
    assessment_probe "scored-string-p-deny" "{\"p_deny\":\"50\"}" (Some 5000)
      Assessment_error;
    assessment_probe "scored-exponent-p-deny" "{\"p_deny\":1e2}" (Some 5000)
      Assessment_error;
    assessment_probe "scored-over-range" "{\"p_deny\":101}" (Some 5000)
      Assessment_error;
    assessment_probe "scored-negative" "{\"p_deny\":-1}" (Some 5000)
      Assessment_error;
    assessment_probe "scored-missing-p-deny" "{\"outcome\":\"allow\"}"
      (Some 5000) Assessment_error;
    assessment_probe "threshold-over-10000" "{\"p_deny\":100}" (Some 10001)
      Assessment_error;
    assessment_probe "threshold-zero-denies" "{\"p_deny\":0}" (Some 0)
      (Assessment_outcome G.Deny) ]

(* ---- negative probes: execpolicy forbidden layer ---- *)

let execpolicy_negative_probes =
  let policy_of rules =
    List.fold_left
      (fun policy (prefix, decision) ->
        match E.add_prefix_rule policy prefix decision with
        | Ok policy -> policy
        | Error _ -> policy)
      E.empty_policy rules
  in
  let decision_of policy command options =
    (E.check_with_options policy command
       ~heuristics_fallback:(fun _ -> E.Prompt)
       options)
      .E.decision
  in
  let forbidden_rm =
    policy_of [ ([ "rm" ], E.Forbidden); ([ "ls" ], E.Allow) ]
  in
  let allow_and_forbidden =
    policy_of [ ([ "rm" ], E.Allow); ([ "rm" ], E.Forbidden) ]
  in
  let parsed =
    E.parse_policy ~policy_identifier:"round48"
      "prefix_rule(pattern=[\"rm\"], decision=\"forbidden\")"
  in
  [ { probe_name = "execpolicy-forbidden-exact";
      probe_passed =
        decision_of forbidden_rm [ "rm"; "-rf"; "/tmp/x" ]
          E.default_match_options
        = E.Forbidden };
    { probe_name = "execpolicy-allow-unaffected";
      probe_passed =
        decision_of forbidden_rm [ "ls"; "-la" ] E.default_match_options
        = E.Allow };
    { probe_name = "execpolicy-forbidden-beats-allow";
      probe_passed =
        decision_of allow_and_forbidden [ "rm"; "-rf"; "/tmp/x" ]
          E.default_match_options
        = E.Forbidden };
    { probe_name = "execpolicy-host-executable-resolved";
      probe_passed =
        decision_of forbidden_rm [ "/bin/rm"; "-rf"; "/tmp/x" ]
          { E.resolve_host_executables = true }
        = E.Forbidden };
    { probe_name = "execpolicy-host-executable-unresolved-fallback";
      probe_passed =
        decision_of forbidden_rm [ "/bin/rm"; "-rf"; "/tmp/x" ]
          E.default_match_options
        = E.Prompt };
    { probe_name = "execpolicy-sudo-not-prefix-matched";
      probe_passed =
        decision_of forbidden_rm [ "sudo"; "rm"; "-rf"; "/tmp/x" ]
          E.default_match_options
        = E.Prompt
        && dangerous_command_match [ "sudo"; "rm"; "-rf"; "/tmp/x" ]
           = Some Forced_rm };
    { probe_name = "execpolicy-parsed-forbidden-rule";
      probe_passed =
        (match parsed with
         | Ok policy ->
             decision_of policy [ "rm"; "-rf"; "/tmp/x" ]
               E.default_match_options
             = E.Forbidden
         | Error _ -> false) } ]

(* ---- negative probes: approval heuristics under never ---- *)

let approval_negative_probes =
  let decide command approval_policy =
    A.render_decision_for_unmatched_command ~command ~approval_policy
      ~sandbox_policy:(Codex_sandbox_policy.Read_only { network_access = false })
      ~sandbox_permissions:A.Use_default
  in
  let forbidden_under_never name command =
    { probe_name = name;
      probe_passed = decide command A.Never = E.Forbidden }
  in
  [ forbidden_under_never "approval-never-dq-substitution"
      [ "bash"; "-lc"; "echo \"$(rm -rf /tmp/x)\"" ];
    forbidden_under_never "approval-never-backtick"
      [ "bash"; "-lc"; "echo `rm -rf /tmp/x`" ];
    forbidden_under_never "approval-never-negation"
      [ "bash"; "-lc"; "! rm -rf /tmp/x" ];
    forbidden_under_never "approval-never-fd-redirect"
      [ "bash"; "-lc"; "2>/dev/null rm -rf /tmp/x" ];
    { probe_name = "approval-on-request-prompts-dangerous";
      probe_passed =
        decide [ "rm"; "-rf"; "/tmp/x" ] A.On_request = E.Prompt };
    { probe_name = "approval-never-heredoc-body-allowed";
      probe_passed =
        decide
          [ "bash"; "-lc"; "cat <<EOF\nrm -rf /tmp/x\nEOF" ]
          A.Never
        = E.Allow };
    { probe_name = "approval-never-safe-command-allowed";
      probe_passed = decide [ "ls"; "-la" ] A.Never = E.Allow } ]

let all_negative_probes =
  dangerous_negative_probes @ assessment_negative_probes
  @ execpolicy_negative_probes @ approval_negative_probes

let negative_probe_failures =
  List.filter (fun probe -> not probe.probe_passed) all_negative_probes

let negative_probes_pass = negative_probe_failures = []
