(* Completeness deepening round 56 (sandbox line): dangerous
   command classification boundary, semantic 1:1 against
   upstream 52baeae.  Census: remaining plan-only 0 (round 4,
   re-verified), absent-by-name 0 (round 53), guardian
   absent-by-name 0 (round 43); this round re-embodies the
   shallow production projections at the dangerous-command /
   exec-policy-origin boundary under upstream names with the
   exact control flow, and fixes the production deviations
   listed in COVERAGE.md round 56.  48 bodies:
   - shell-command command_safety/is_dangerous_command.rs (11):
     DangerousCommandPlatform::host, dangerous_command_match,
     dangerous_command_match_for_platform,
     dangerous_command_match_with_depth (wrapper-depth ceiling
     fails closed as Other), dangerous_powershell_words_match,
     dangerous_powershell_literal_words_match,
     executable_name_lookup_key (Posix basename; Windows
     basename + drive-letter strip + ASCII lowercase +
     .exe/.cmd/.bat/.com suffix strip, empty stem kept),
     dangerous_command_match_for_exec (rm/sudo/env/trap arms),
     dangerous_command_match_for_env (-i/--ignore-environment/
     NAME=value skipping, -- terminator),
     dangerous_command_match_for_trap (optional --, action
     must not start with -, lowered as sh -c <action>),
     rm_args_include_force_option (stops at --, --force or a
     single-dash flag cluster containing f);
   - shell-command command_safety/windows_dangerous_commands.rs
     (21): is_dangerous_command_windows (PowerShell, then CMD,
     then direct GUI launch), is_dangerous_powershell
     (structured independent lowering first, opaque words
     otherwise), powershell_commands_are_independent (any |
     anywhere, alias-rebinding heads, ShellExecute markers in
     non-head words), is_dangerous_powershell_words,
     is_dangerous_powershell_literal_words (shell/terminal
     wrapper heads stay opaque), classify_powershell_words
     (start-process family head-or-opaque rule, contains
     markers, rundll32/mshta/browser/explorer first-token
     rules, force-delete fallback), is_dangerous_cmd (/c /r -c
     body gate, unknown pre-body token bails, shlex single
     token, embedded operator split, segment rules),
     is_direct_gui_launch, split_embedded_cmd_operators,
     has_force_delete_cmdlet (hard segment separators, soft
     punctuation atoms, -force / -force: prefix),
     has_force_flag_cmd, has_recursive_flag_cmd,
     has_quiet_flag_cmd, args_have_url, looks_like_url
     (regex capture then Url::parse), url_candidate,
     parse_http_url (WHATWG special-scheme acceptance),
     executable_basename, is_powershell_executable,
     is_browser_executable, parse_powershell_invocation
     (-command/-c last-two rule, -command: attached script
     including the empty script, flag skipping, bare-word
     rest);
   - core/src/exec_policy.rs origin/approval boundary (16):
     dangerous_command_match_for_origin (Generic / PowerShell /
     PowerShellLiteral), powershell_command_origin,
     commands_for_exec_policy_for_platform (plain shell
     lowering, Windows PowerShell lowering, generic fallback),
     render_decision_for_unmatched_command_for_platform
     (dangerous or Windows-managed-without-backend gate, then
     approval-policy arms), profile_has_managed_filesystem_
     restrictions, prompt_is_rejected_by_policy, is_policy_
     match, is_banned_prefix_suggestion (exact-length banned
     table), derive_prompt_reason (most specific prefix, last
     of equal length wins, human-approval wording),
     render_shlex_command (try_join with NUL fallback to the
     plain space join), derive_forbidden_reason,
     derive_rejected_prompt_reason (only ForcedRm overrides
     the fallback), dangerous_command_rejection_reason,
     default_policy_path, requests_sandbox_override,
     child_uses_parent_exec_policy.
   Upstream allowances kept exactly, never tightened: a
   dangerous word in a non-head position of an independently
   lowered PowerShell command is not flagged (echo start
   <url>), force-delete matching is segment-wide rather than
   head-only (echo Remove-Item -Force still matches), the
   classify first-token rules name rundll32/mshta without
   .exe while the direct-launch rules accept both spellings,
   rm -force matches because the flag cluster contains f,
   and --force=x does not.  platform_verified = false.
   ococ overlap registered only: no ococ dangerous-command
   classification code. *)

let platform_verified = false
let deepened_count = 48

module D = Codex_dangerous_command
module M = Codex_mount_projection_policy
module A = Codex_approval
module E = Codex_execpolicy
module P = Codex_parse_command_summary_semantics

type platform = D.platform = Posix | Windows

type dangerous_command_match = D.dangerous_command_match =
  | Forced_rm
  | Other

let max_dangerous_command_wrapper_depth =
  D.max_dangerous_command_wrapper_depth

(* ================= is_dangerous_command.rs ================= *)

let host_platform = D.host_platform

let executable_name_lookup_key = D.executable_name_lookup_key
let rm_args_include_force_option = D.rm_args_include_force_option

(* The Windows arm is composed here because the production
   POSIX module cannot reference the mount policy without a
   cycle; control flow and depth accounting are upstream's. *)
let rec dangerous_command_match_with_depth command wrapper_depth platform =
  if wrapper_depth > max_dangerous_command_wrapper_depth then Some Other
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
    | first :: _ -> executable_name_lookup_key first platform
  in
  match (cmd0, command) with
  | Some "rm", _ :: args ->
      if rm_args_include_force_option args then Some Forced_rm else None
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
  dangerous_command_match_for_platform command host_platform

let dangerous_powershell_words_match command platform =
  if platform = Windows && M.is_dangerous_powershell_words command then
    Some Other
  else None

let dangerous_powershell_literal_words_match command =
  if M.is_dangerous_powershell_literal_words command then Some Other
  else None

(* ============ windows_dangerous_commands.rs ============ *)

let is_dangerous_command_windows = M.is_dangerous_command_windows
let is_dangerous_powershell = M.is_dangerous_powershell
let powershell_commands_are_independent =
  M.powershell_commands_are_independent
let is_dangerous_powershell_words = M.is_dangerous_powershell_words
let is_dangerous_powershell_literal_words =
  M.is_dangerous_powershell_literal_words
let classify_powershell_words = M.classify_powershell_words
let is_dangerous_cmd = M.is_dangerous_cmd
let is_direct_gui_launch = M.is_direct_gui_launch
let split_embedded_cmd_operators = M.split_embedded_cmd_operators
let has_force_delete_cmdlet = M.has_force_delete_cmdlet
let args_have_url = M.args_have_url
let looks_like_url = M.looks_like_url
let url_candidate = M.url_candidate
let parse_http_url = M.parse_http_url
let executable_basename = M.executable_basename
let is_powershell_executable = M.is_powershell_executable
let is_browser_executable = M.is_browser_executable
let parse_powershell_invocation = M.parse_powershell_invocation

(* CMD flag helpers: exact token, ASCII case-insensitive. *)
let has_cmd_flag flag args =
  List.exists (fun arg -> String.lowercase_ascii arg = flag) args

let has_force_flag_cmd args = has_cmd_flag "/f" args
let has_recursive_flag_cmd args = has_cmd_flag "/s" args
let has_quiet_flag_cmd args = has_cmd_flag "/q" args

(* ================= core exec_policy.rs ================= *)

type command_origin = Generic | Power_shell | Power_shell_literal

let dangerous_command_match_for_origin command origin platform =
  match origin with
  | Generic -> dangerous_command_match_for_platform command platform
  | Power_shell -> dangerous_powershell_words_match command platform
  | Power_shell_literal -> dangerous_powershell_literal_words_match command

let powershell_command_origin script commands =
  if powershell_commands_are_independent script commands then
    Power_shell_literal
  else Power_shell

let commands_for_exec_policy_for_platform command platform =
  match D.parse_shell_lc_plain_commands command with
  | Some commands when commands <> [] -> (commands, Generic)
  | _ -> (
      if platform <> Windows then ([ command ], Generic)
      else
        match P.extract_powershell_command ~on_windows:true command with
        | Some (_, script) -> (
            match P.parse_powershell_script_into_plain_commands script with
            | Some commands when commands <> [] ->
                (commands, powershell_command_origin script commands)
            | _ -> ([ command ], Generic))
        | None -> ([ command ], Generic))

type profile_shape = {
  managed : bool;
  fs_kind : Codex_sandbox_policy.file_system_sandbox_kind;
  full_disk_write : bool;
}

let profile_has_managed_filesystem_restrictions profile =
  profile.managed
  && profile.fs_kind = Codex_sandbox_policy.Restricted
  && not profile.full_disk_write

type unmatched_context = {
  approval_policy : A.ask_for_approval;
  profile : profile_shape;
  windows_sandbox_disabled : bool;
  on_windows : bool;
  sandbox_permissions : A.sandbox_permissions;
  origin : command_origin;
}

let render_decision_for_unmatched_command_for_platform command context
    platform =
  let dangerous =
    dangerous_command_match_for_origin command context.origin platform
  in
  let windows_managed_without_backend =
    context.on_windows && context.windows_sandbox_disabled
    && profile_has_managed_filesystem_restrictions context.profile
  in
  if dangerous <> None || windows_managed_without_backend then
    match context.approval_policy with
    | A.Never -> E.Forbidden
    | A.On_request | A.Unless_trusted | A.Granular _ -> E.Prompt
  else
    match context.approval_policy with
    | A.Never -> E.Allow
    | A.Unless_trusted -> E.Prompt
    | A.On_request | A.Granular _ -> (
        match context.profile.fs_kind with
        | Codex_sandbox_policy.Unrestricted
        | Codex_sandbox_policy.External_sandbox_kind ->
            E.Allow
        | Codex_sandbox_policy.Restricted ->
            if A.requests_sandbox_override context.sandbox_permissions then
              E.Prompt
            else E.Allow)

let prompt_is_rejected_by_policy = A.prompt_is_rejected_by_policy

let is_policy_match = function
  | E.Prefix_rule_match _ -> true
  | E.Heuristics_rule_match _ -> false

let is_banned_prefix_suggestion = A.is_banned_prefix_suggestion
let derive_prompt_reason = A.derive_prompt_reason
let render_shlex_command = A.render_shlex_command
let derive_forbidden_reason = A.derive_forbidden_reason
let derive_rejected_prompt_reason = A.derive_rejected_prompt_reason
let dangerous_command_rejection_reason =
  A.dangerous_command_rejection_reason
let default_policy_path = A.default_policy_path
let requests_sandbox_override = A.requests_sandbox_override

let child_uses_parent_exec_policy ~parent_folders ~child_folders
    ~parent_ignores_user_project ~child_ignores_user_project
    ~parent_requirements ~child_requirements =
  parent_folders = child_folders
  && parent_ignores_user_project = child_ignores_user_project
  && parent_requirements = child_requirements

(* ================= negative / constraint probes ================= *)

type probe = { probe_name : string; probe_passed : bool }

let url = "https://example.com"

let ps script = [ "powershell"; "-Command"; script ]

let prefix_match prefix decision justification =
  E.Prefix_rule_match
    { matched_prefix = prefix; decision; resolved_program = None;
      justification }

let granular_all =
  A.Granular
    { A.sandbox_approval = true; rules = true; skill_approval = true;
      request_permissions = true; mcp_elicitations = true }

let restricted_profile =
  { managed = true; fs_kind = Codex_sandbox_policy.Restricted;
    full_disk_write = false }

let unmatched ?(approval_policy = A.On_request)
    ?(profile = restricted_profile) ?(windows_sandbox_disabled = false)
    ?(on_windows = false) ?(sandbox_permissions = A.Use_default)
    ?(origin = Generic) command platform =
  render_decision_for_unmatched_command_for_platform command
    { approval_policy; profile; windows_sandbox_disabled; on_windows;
      sandbox_permissions; origin }
    platform

let negative_probes =
  [
    { probe_name = "structured-echo-start-url-not-flagged";
      probe_passed = not (is_dangerous_command_windows (ps ("echo start " ^ url))) };
    { probe_name = "structured-start-url-flagged";
      probe_passed = is_dangerous_command_windows (ps ("start " ^ url)) };
    { probe_name = "pipe-stays-opaque";
      probe_passed =
        is_dangerous_command_windows (ps ("echo start " ^ url ^ " | cat")) };
    { probe_name = "alias-rebinding-stays-opaque";
      probe_passed =
        is_dangerous_command_windows
          (ps ("Set-Alias start Remove-Item; start " ^ url)) };
    { probe_name = "marker-in-later-word-stays-opaque";
      probe_passed =
        is_dangerous_command_windows (ps ("echo start-process " ^ url)) };
    { probe_name = "independent-second-command-flagged";
      probe_passed =
        is_dangerous_command_windows (ps ("echo hi; start " ^ url)) };
    { probe_name = "command-colon-empty-script-parses";
      probe_passed =
        (match parse_powershell_invocation [ "-command:" ] with
         | Some parsed -> parsed.tokens = [] && parsed.script = Some ""
         | None -> false)
        && not (is_dangerous_command_windows [ "powershell"; "-command:" ]) };
    { probe_name = "command-colon-attached-script";
      probe_passed =
        is_dangerous_command_windows
          [ "pwsh"; "-command:Remove-Item test -Force" ] };
    { probe_name = "command-extra-arg-bails";
      probe_passed =
        not
          (is_dangerous_command_windows
             [ "powershell"; "-Command"; "Remove-Item test -Force"; "extra" ]) };
    { probe_name = "url-scheme-without-slashes";
      probe_passed = looks_like_url "http:example.com" };
    { probe_name = "url-triple-slash-host";
      probe_passed = looks_like_url "http:///example.com" };
    { probe_name = "url-backslash-separators";
      probe_passed = looks_like_url "https:\\\\example.com" };
    { probe_name = "url-port-overflow-rejected";
      probe_passed =
        (not (looks_like_url "https://example.com:99999"))
        && looks_like_url "https://example.com:65535"
        && looks_like_url "https://example.com:" };
    { probe_name = "url-space-in-authority-rejected";
      probe_passed = not (looks_like_url "https://example.com foo") };
    { probe_name = "url-space-in-path-accepted";
      probe_passed = looks_like_url "https://example.com/ foo" };
    { probe_name = "url-ipv4-overflow-rejected";
      probe_passed =
        (not (looks_like_url "https://999.999.999.999"))
        && looks_like_url "https://0x7f.1"
        && looks_like_url "https://127.0.0.1:8080/x" };
    { probe_name = "url-ipv6-brackets";
      probe_passed =
        looks_like_url "https://[::1]/x"
        && not (looks_like_url "https://[::1/x")
        && not (looks_like_url "https://[]/x") };
    { probe_name = "url-userinfo-and-empty-host";
      probe_passed =
        looks_like_url "https://user:pass@example.com/"
        && not (looks_like_url "https://")
        && not (looks_like_url "https://.example.com") };
    { probe_name = "url-punctuation-capture";
      probe_passed =
        looks_like_url "('https://example.com');"
        && looks_like_url "Start-Process('https://example.com');"
        && not (looks_like_url "ftp://example.com") };
    { probe_name = "cmd-segment-rules";
      probe_passed =
        is_dangerous_command_windows [ "cmd"; "/c"; "del"; "/f"; "x" ]
        && not (is_dangerous_command_windows [ "cmd"; "/c"; "rd"; "/s"; "x" ])
        && is_dangerous_command_windows
             [ "cmd"; "/q"; "/c"; "rd"; "/s"; "/q"; "x" ]
        && not
             (is_dangerous_command_windows
                [ "cmd"; "bogus"; "/c"; "del"; "/f"; "x" ]) };
    { probe_name = "cmd-embedded-operators";
      probe_passed =
        split_embedded_cmd_operators "echo hi&del"
        = [ "echo hi"; "&"; "del" ]
        && is_dangerous_command_windows
             [ "cmd"; "/c"; "echo hi&del /f x" ] };
    { probe_name = "gui-launch-spellings";
      probe_passed =
        is_direct_gui_launch [ "explorer.exe"; url ]
        && not (is_direct_gui_launch [ "explorer.exe"; "." ])
        && is_direct_gui_launch
             [ "rundll32.exe"; "url.dll,FileProtocolHandler"; url ]
        && is_direct_gui_launch [ "mshta.exe"; url ] };
    { probe_name = "classify-first-token-exe-allowance";
      probe_passed =
        (not (is_dangerous_powershell_words [ "rundll32.exe";
                                                "url.dll,FileProtocolHandler";
                                                url ]))
        && is_dangerous_powershell_words
             [ "rundll32"; "url.dll,FileProtocolHandler"; url ]
        && not (is_dangerous_powershell_words [ "mshta.exe"; url ]) };
    { probe_name = "force-delete-segment-wide";
      probe_passed =
        is_dangerous_powershell_words [ "echo"; "Remove-Item"; "-Force" ]
        && not
             (is_dangerous_powershell_words
                [ "Remove-Item"; "x;"; "echo"; "-Force" ])
        && is_dangerous_powershell_words [ "Remove-Item"; "x"; "-Force:$true" ]
        && not
             (is_dangerous_powershell_words
                [ "Remove-Item"; "x"; "-Forceful" ]) };
    { probe_name = "literal-wrapper-head-stays-opaque";
      probe_passed =
        is_dangerous_powershell_literal_words [ "cmd"; "start"; url ]
        && not
             (is_dangerous_powershell_literal_words [ "echo"; "start"; url ]) };
    { probe_name = "wrapper-depth-ceiling";
      probe_passed =
        (let nest depth =
           List.init depth (fun _ -> "env") @ [ "rm"; "-rf"; "/tmp/x" ]
         in
         dangerous_command_match (nest 8) = Some Forced_rm
         && dangerous_command_match (nest 9) = Some Other) };
    { probe_name = "sudo-env-trap-wrappers";
      probe_passed =
        dangerous_command_match [ "sudo"; "rm"; "-rf"; "/tmp/x" ]
        = Some Forced_rm
        && dangerous_command_match
             [ "env"; "-i"; "A=1"; "--"; "rm"; "-f"; "/tmp/x" ]
           = Some Forced_rm
        && dangerous_command_match [ "env"; "-u"; "HOME"; "rm"; "-f" ]
           = None
        && dangerous_command_match [ "trap"; "rm -rf /tmp/x"; "EXIT" ]
           = Some Forced_rm
        && dangerous_command_match [ "trap"; "-p" ] = None };
    { probe_name = "rm-force-spellings";
      probe_passed =
        rm_args_include_force_option [ "-force"; "/tmp/x" ]
        && not (rm_args_include_force_option [ "--force=x" ])
        && not (rm_args_include_force_option [ "--"; "-f" ])
        && not (rm_args_include_force_option [ "-r"; "/tmp/x" ]) };
    { probe_name = "executable-lookup-keys";
      probe_passed =
        executable_name_lookup_key "/bin/rm" Posix = Some "rm"
        && executable_name_lookup_key "/bin/" Posix = None
        && executable_name_lookup_key "C:\\tools\\RM.EXE" Windows
           = Some "rm"
        && executable_name_lookup_key ".exe" Windows = Some ""
        && executable_name_lookup_key "c:rm" Windows = Some "rm" };
    { probe_name = "origin-classification-split";
      probe_passed =
        dangerous_command_match_for_origin [ "echo"; "start"; url ]
          Power_shell Windows
        = Some Other
        && dangerous_command_match_for_origin [ "echo"; "start"; url ]
             Power_shell_literal Windows
           = None
        && dangerous_command_match_for_origin [ "Remove-Item"; "x"; "-Force" ]
             Power_shell Posix
           = None };
    { probe_name = "commands-for-exec-policy-origins";
      probe_passed =
        (let commands, origin =
           commands_for_exec_policy_for_platform
             [ "powershell"; "-Command"; "echo hi; echo bye" ] Windows
         in
         origin = Power_shell_literal && List.length commands = 2)
        && (let _, origin =
              commands_for_exec_policy_for_platform
                [ "powershell"; "-Command"; "echo hi | cat" ] Windows
            in
            origin = Power_shell)
        && (let commands, origin =
              commands_for_exec_policy_for_platform [ "bash"; "-lc"; "ls -la" ]
                Posix
            in
            origin = Generic && commands = [ [ "ls"; "-la" ] ]) };
    { probe_name = "unmatched-windows-backend-gate";
      probe_passed =
        unmatched ~on_windows:true ~windows_sandbox_disabled:true
          [ "echo"; "hi" ] Windows
        = E.Prompt
        && unmatched ~approval_policy:A.Never ~on_windows:true
             ~windows_sandbox_disabled:true [ "echo"; "hi" ] Windows
           = E.Forbidden
        && unmatched ~on_windows:true [ "echo"; "hi" ] Windows = E.Allow };
    { probe_name = "unmatched-approval-arms";
      probe_passed =
        unmatched [ "rm"; "-rf"; "/tmp/x" ] Posix = E.Prompt
        && unmatched ~approval_policy:A.Never [ "rm"; "-rf"; "/tmp/x" ] Posix
           = E.Forbidden
        && unmatched ~approval_policy:A.Unless_trusted [ "ls" ] Posix
           = E.Prompt
        && unmatched ~approval_policy:granular_all
             ~sandbox_permissions:A.Require_escalated [ "ls" ] Posix
           = E.Prompt
        && unmatched
             ~profile:
               { restricted_profile with
                 fs_kind = Codex_sandbox_policy.Unrestricted }
             [ "ls" ] Posix
           = E.Allow };
    { probe_name = "prompt-rejected-granular-precedence";
      probe_passed =
        prompt_is_rejected_by_policy A.Never ~prompt_is_rule:true <> None
        && prompt_is_rejected_by_policy A.On_request ~prompt_is_rule:true
           = None
        && prompt_is_rejected_by_policy
             (A.Granular
                { A.sandbox_approval = false; rules = true;
                  skill_approval = true; request_permissions = true;
                  mcp_elicitations = true })
             ~prompt_is_rule:true
           = None
        && prompt_is_rejected_by_policy
             (A.Granular
                { A.sandbox_approval = false; rules = true;
                  skill_approval = true; request_permissions = true;
                  mcp_elicitations = true })
             ~prompt_is_rule:false
           <> None };
    { probe_name = "reason-derivation-ties-and-wording";
      probe_passed =
        derive_prompt_reason [ "git"; "push" ]
          { E.decision = E.Prompt_user;
            matched_rules =
              [ prefix_match [ "git" ] E.Prompt_user (Some "first");
                prefix_match [ "git" ] E.Prompt_user (Some "second") ] }
        = Some "`git push` requires human approval: second"
        && derive_forbidden_reason [ "git"; "push" ]
             { E.decision = E.Forbidden;
               matched_rules =
                 [ prefix_match [ "git" ] E.Forbidden None;
                   prefix_match [ "git" ] E.Forbidden (Some "no pushes") ] }
             None
           = "`git push` rejected: no pushes" };
    { probe_name = "render-shlex-nul-fallback";
      probe_passed =
        render_shlex_command [ "echo"; "a\000b c" ] = "echo a\000b c"
        && render_shlex_command [ "echo"; "a b" ] = "echo 'a b'" };
    { probe_name = "rejected-prompt-only-forced-rm";
      probe_passed =
        derive_rejected_prompt_reason ~fallback_reason:"fallback"
          (Some Forced_rm)
        = "rm -f style commands are not permitted. Use a safer approach"
        && derive_rejected_prompt_reason ~fallback_reason:"fallback"
             (Some Other)
           = "fallback"
        && derive_rejected_prompt_reason ~fallback_reason:"fallback" None
           = "fallback" };
    { probe_name = "banned-prefix-exact-length";
      probe_passed =
        is_banned_prefix_suggestion [ "bash"; "-lc" ]
        && not (is_banned_prefix_suggestion [ "bash"; "-lc"; "ls" ])
        && not (is_banned_prefix_suggestion [ "ls" ]) };
    { probe_name = "policy-match-and-child-policy";
      probe_passed =
        is_policy_match (prefix_match [ "ls" ] E.Allow None)
        && not
             (is_policy_match
                (E.Heuristics_rule_match
                   { command = [ "ls" ]; decision = E.Allow }))
        && child_uses_parent_exec_policy ~parent_folders:[ "/a" ]
             ~child_folders:[ "/a" ] ~parent_ignores_user_project:false
             ~child_ignores_user_project:false ~parent_requirements:"r"
             ~child_requirements:"r"
        && not
             (child_uses_parent_exec_policy ~parent_folders:[ "/a" ]
                ~child_folders:[ "/b" ] ~parent_ignores_user_project:false
                ~child_ignores_user_project:false ~parent_requirements:"r"
                ~child_requirements:"r") };
    { probe_name = "independence-markers";
      probe_passed =
        powershell_commands_are_independent "echo hi" [ [ "echo"; "hi" ] ]
        && not
             (powershell_commands_are_independent "echo 'a|b'"
                [ [ "echo"; "a|b" ] ])
        && not
             (powershell_commands_are_independent "x"
                [ [ "ni"; "x" ] ])
        && not
             (powershell_commands_are_independent "x"
                [ [ "echo"; "ShellExecute" ] ])
        && powershell_commands_are_independent "x"
             [ [ "start-process"; url ] ] };
    { probe_name = "parse-invocation-flag-skipping";
      probe_passed =
        (* Unknown dash flags skip only themselves upstream, so
           a separate flag value becomes the bare-word rest. *)
        (match
           parse_powershell_invocation
             [ "-NoLogo"; "-ExecutionPolicy"; "Bypass"; "-Command";
               "Remove-Item x -Force" ]
         with
         | Some parsed ->
             parsed.script = None
             && parsed.tokens
                = [ "Bypass"; "-Command"; "Remove-Item x -Force" ]
         | None -> false)
        && (match
              parse_powershell_invocation
                [ "-NoLogo"; "-NonInteractive"; "-Command";
                  "Remove-Item x -Force" ]
            with
            | Some parsed -> parsed.script = Some "Remove-Item x -Force"
            | None -> false)
        && (match parse_powershell_invocation [ "-NoLogo" ] with
            | None -> true
            | Some _ -> false)
        && (match parse_powershell_invocation [ "Remove-Item"; "x" ] with
            | Some parsed ->
                parsed.tokens = [ "Remove-Item"; "x" ]
                && parsed.script = None
            | None -> false) };
    { probe_name = "basename-and-executable-tables";
      probe_passed =
        executable_basename "C:\\Windows\\PowerShell.EXE"
        = Some "powershell.exe"
        && executable_basename "c:" = None
        && is_powershell_executable "pwsh.exe"
        && not (is_powershell_executable "powershell_ise.exe")
        && is_browser_executable "msedge.exe"
        && not (is_browser_executable "safari") };
    { probe_name = "cmd-flag-helpers-exact";
      probe_passed =
        has_force_flag_cmd [ "del"; "/F"; "x" ]
        && not (has_force_flag_cmd [ "del"; "C:/foo" ])
        && has_recursive_flag_cmd [ "rd"; "/S" ]
        && has_quiet_flag_cmd [ "rd"; "/q" ]
        && not (has_quiet_flag_cmd [ "rd"; "/quiet" ]) };
    { probe_name = "default-policy-path-and-override";
      probe_passed =
        default_policy_path "/home/u/.codex"
        = "/home/u/.codex/rules/default.rules"
        && requests_sandbox_override A.Require_escalated
        && requests_sandbox_override A.With_additional_permissions
        && not (requests_sandbox_override A.Use_default) };
  ]

let negative_probes_pass =
  List.for_all (fun probe -> probe.probe_passed) negative_probes
