(* Self-checks for the sandbox transcription (OCCX-017/018).
   Run: dune runtest occx/lib/sandbox *)

open Codex_sandbox

let failures = ref 0

let check name cond =
  if cond then Printf.printf "ok - %s\n" name
  else begin
    incr failures;
    Printf.printf "FAIL - %s\n" name
  end

let check_eq name expected actual =
  if expected = actual then Printf.printf "ok - %s\n" name
  else begin
    incr failures;
    Printf.printf "FAIL - %s\n  expected: [%s]\n  actual:   [%s]\n" name
      (String.concat "; " expected) (String.concat "; " actual)
  end

let () =
  (* --- OCCX-017: workspace-write bwrap argv --- *)
  let ws =
    Filename.concat (Filename.get_temp_dir_name ())
      (Printf.sprintf "occx-sandbox-selftest-%d" (Unix.getpid ()))
  in
  Unix.mkdir ws 0o755;
  Unix.mkdir (Filename.concat ws ".git") 0o755;
  let policy =
    Codex_sandbox_policy.Workspace_write
      { writable_roots = [];
        network_access = false;
        exclude_tmpdir_env_var = true;
        exclude_slash_tmp = true }
  in
  let options =
    { Codex_bwrap.default_bwrap_options with
      network_mode = Codex_bwrap.network_mode_for_policy policy }
  in
  (match
     Codex_bwrap.create_bwrap_command_args ~command:[ "/bin/true" ] ~policy
       ~sandbox_policy_cwd:ws ~command_cwd:ws options
   with
   | Error e -> check ("workspace-write argv builds: " ^ e) false
   | Ok argv ->
       check_eq "workspace-write bwrap argv"
         [ "--new-session"; "--die-with-parent";
           "--ro-bind"; "/"; "/";
           "--dev"; "/dev";
           "--bind"; ws; ws;
           "--ro-bind"; ws ^ "/.git"; ws ^ "/.git";
           "--proc"; "/proc";
           "--unshare-user"; "--unshare-ipc"; "--unshare-pid";
           "--unshare-net";
           "--cap-drop"; "ALL"; "--"; "/bin/true" ]
         argv;
       check_eq "launcher inserts --as-pid-1"
         ("bwrap" :: "--as-pid-1" :: argv)
         (Codex_bwrap.insert_as_pid_1 ("bwrap" :: argv)));
  (* read-only + network enabled: no unshare-net, no binds *)
  let ro = Codex_sandbox_policy.Read_only { network_access = true } in
  (match
     Codex_bwrap.create_bwrap_command_args ~command:[ "ls" ] ~policy:ro
       ~sandbox_policy_cwd:ws ~command_cwd:ws
       { Codex_bwrap.default_bwrap_options with
         network_mode = Codex_bwrap.network_mode_for_policy ro }
   with
   | Error e -> check ("read-only argv builds: " ^ e) false
   | Ok argv ->
       check_eq "read-only bwrap argv"
         [ "--new-session"; "--die-with-parent";
           "--ro-bind"; "/"; "/"; "--dev"; "/dev"; "--proc"; "/proc";
           "--unshare-user"; "--unshare-ipc"; "--unshare-pid";
           "--cap-drop"; "ALL"; "--"; "ls" ]
         argv);
  (* danger-full-access passes through unwrapped *)
  (match
     Codex_bwrap.create_bwrap_command_args ~command:[ "/bin/true" ]
       ~policy:Codex_sandbox_policy.Danger_full_access
       ~sandbox_policy_cwd:ws ~command_cwd:ws
       Codex_bwrap.default_bwrap_options
   with
   | Ok argv -> check_eq "danger-full-access unwrapped" [ "/bin/true" ] argv
   | Error e -> check ("danger-full-access: " ^ e) false);
  (* writable roots include cwd + /tmp by default *)
  let roots =
    Codex_sandbox_policy.get_writable_roots_with_cwd ~tmpdir:None
      Codex_sandbox_policy.new_workspace_write_policy ~cwd:ws
  in
  check "writable roots contain cwd and /tmp"
    (List.exists (fun r -> r.Codex_sandbox_policy.root = ws) roots
     && List.exists (fun r -> r.Codex_sandbox_policy.root = "/tmp") roots);
  check "missing .codex protected for cwd root"
    (List.exists
       (fun r ->
         r.Codex_sandbox_policy.root = ws
         && List.mem (ws ^ "/.codex") r.Codex_sandbox_policy.read_only_subpaths)
       roots);
  (* probe: capability parsing + PATH lookup shape *)
  check "capabilities parse"
    (match
       Codex_bwrap.capabilities_of_help_text
         "usage --as-pid-1 --argv0 --perms --bind-fd --ro-bind-fd"
     with
     | Some c ->
         c.Codex_bwrap.supports_argv0 && c.supports_perms
         && c.supports_fd_binds
     | None -> false);
  check "old bwrap without --as-pid-1 rejected"
    (Codex_bwrap.capabilities_of_help_text "usage --argv0" = None);
  check "missing bwrap warning verbatim prefix"
    (Codex_bwrap.contains Codex_bwrap.missing_bwrap_warning
       "Codex could not find bubblewrap on PATH.");
  (* seccomp data: restricted denies connect, socket AF_UNIX-only *)
  let filter = Codex_seccomp.filter_for_mode Codex_seccomp.Restricted in
  check "seccomp restricted denies connect (42)"
    (List.exists
       (fun r -> r.Codex_seccomp.nr = 42 && r.rules = [ [] ])
       filter.Codex_seccomp.rules);
  check "seccomp socket rule is AF_UNIX-only"
    (List.exists
       (fun r ->
         r.Codex_seccomp.nr = 41
         && r.rules
            = [ [ { Codex_seccomp.arg_index = 0;
                    op = Codex_seccomp.Ne;
                    value = 1L } ] ])
       filter.rules);
  check "seccomp apply is stub error"
    (match Codex_seccomp.apply filter with Error _ -> true | Ok () -> false);
  (* --- OCCX-018: execpolicy parse + match --- *)
  let rules_text =
    "# comment\n\
     prefix_rule(pattern=[\"git\", [\"status\", \"diff\"]], decision=\"allow\",\n\
     \            match=[\"git status\", [\"git\", \"diff\", \"--stat\"]],\n\
     \            not_match=[\"git push\"])\n\
     prefix_rule(pattern=[\"rm\"], decision=\"forbidden\",\n\
     \            justification=\"use trash instead\")\n\
     prefix_rule(pattern=[\"curl\"], decision=\"prompt\")\n\
     network_rule(host=\"Example.COM:443\", protocol=\"https\",\n\
     \             decision=\"deny\")\n\
     host_executable(name=\"git\", paths=[\"/usr/bin/git\"])\n"
  in
  (match
     Codex_execpolicy.parse_policy ~policy_identifier:"default.rules"
       rules_text
   with
   | Error e ->
       check
         ("execpolicy parse: " ^ Codex_execpolicy.error_to_string e)
         false
   | Ok policy ->
       let decide cmd =
         (Codex_execpolicy.check policy cmd
            ~heuristics_fallback:(fun _ -> Codex_execpolicy.Prompt))
           .Codex_execpolicy.decision
       in
       check "git status allowed" (decide [ "git"; "status" ] = Allow);
       check "git diff --stat allowed"
         (decide [ "git"; "diff"; "--stat" ] = Allow);
       check "git push unmatched -> heuristics prompt"
         (decide [ "git"; "push" ] = Prompt);
       check "rm forbidden" (decide [ "rm"; "-rf"; "/" ] = Forbidden);
       check "curl prompt" (decide [ "curl"; "https://x" ] = Prompt);
       check "host executable resolves /usr/bin/git status"
         ((Codex_execpolicy.check_with_options policy
             [ "/usr/bin/git"; "status" ]
             ~heuristics_fallback:(fun _ -> Codex_execpolicy.Prompt)
             { Codex_execpolicy.resolve_host_executables = true })
            .decision
          = Allow);
       let allowed, denied = Codex_execpolicy.compiled_network_domains policy in
       check "network deny compiled" (allowed = [] && denied = [ "example.com" ]);
       let ev =
         Codex_execpolicy.check policy [ "rm"; "x" ]
           ~heuristics_fallback:(fun _ -> Codex_execpolicy.Prompt)
       in
       check "forbidden reason uses justification"
         (Codex_approval.derive_forbidden_reason [ "rm"; "x" ] ev None
          = "`rm x` rejected: use trash instead"));
  (* amend rendering + append idempotence *)
  check "amend line format"
    (Codex_execpolicy.render_allow_prefix_rule [ "git"; "status" ]
     = "prefix_rule(pattern=[\"git\", \"status\"], decision=\"allow\")");
  let amend_path = Filename.concat ws "rules/default.rules" in
  (match
     Codex_execpolicy.blocking_append_allow_prefix_rule
       ~policy_path:amend_path [ "git"; "status" ]
   with
   | Ok () -> (
       match
         Codex_execpolicy.blocking_append_allow_prefix_rule
           ~policy_path:amend_path [ "git"; "status" ]
       with
       | Ok () ->
           let ic = open_in amend_path in
           let content = really_input_string ic (in_channel_length ic) in
           close_in ic;
           check "amend append idempotent"
             (content
              = "prefix_rule(pattern=[\"git\", \"status\"], \
                 decision=\"allow\")\n")
       | Error e ->
           check ("amend again: " ^ Codex_execpolicy.amend_error_to_string e)
             false)
   | Error e ->
       check ("amend: " ^ Codex_execpolicy.amend_error_to_string e) false);
  (* dangerous + approval matrix *)
  check "rm -rf dangerous"
    (Codex_dangerous_command.dangerous_command_match [ "rm"; "-rf"; "/" ]
     = Some Codex_dangerous_command.Forced_rm);
  check "sudo env rm -f dangerous"
    (Codex_dangerous_command.dangerous_command_match
       [ "sudo"; "env"; "A=1"; "rm"; "-f"; "x" ]
     = Some Codex_dangerous_command.Forced_rm);
  check "bash -lc pipe rm dangerous"
    (Codex_dangerous_command.dangerous_command_match
       [ "bash"; "-lc"; "printf x | rm -rf /tmp/example" ]
     = Some Codex_dangerous_command.Forced_rm);
  check "rm -r not dangerous"
    (Codex_dangerous_command.dangerous_command_match [ "rm"; "-r"; "x" ]
     = None);
  let unmatched ~approval_policy ~sandbox_policy ~sandbox_permissions cmd =
    Codex_approval.render_decision_for_unmatched_command ~command:cmd
      ~approval_policy ~sandbox_policy ~sandbox_permissions
  in
  check "untrusted unmatched prompts"
    (unmatched ~approval_policy:Codex_approval.Unless_trusted
       ~sandbox_policy:policy ~sandbox_permissions:Codex_approval.Use_default
       [ "ls" ]
     = Prompt);
  check "never + dangerous forbidden"
    (unmatched ~approval_policy:Codex_approval.Never ~sandbox_policy:policy
       ~sandbox_permissions:Codex_approval.Use_default [ "rm"; "-rf"; "/" ]
     = Forbidden);
  check "on-request restricted non-escalated allows"
    (unmatched ~approval_policy:Codex_approval.On_request
       ~sandbox_policy:policy ~sandbox_permissions:Codex_approval.Use_default
       [ "ls" ]
     = Allow);
  check "on-request escalated prompts"
    (unmatched ~approval_policy:Codex_approval.On_request
       ~sandbox_policy:policy
       ~sandbox_permissions:Codex_approval.Require_escalated [ "ls" ]
     = Prompt);
  check "granular rules=false rejects rule prompt"
    (Codex_approval.prompt_is_rejected_by_policy
       (Codex_approval.Granular
          { sandbox_approval = true;
            rules = false;
            skill_approval = false;
            request_permissions = false;
            mcp_elicitations = true })
       ~prompt_is_rule:true
     = Some Codex_approval.reject_rules_approval_reason);
  check "ask strings"
    (Codex_approval.ask_for_approval_to_string Codex_approval.Unless_trusted
     = "untrusted"
     && Codex_approval.ask_for_approval_of_string "on-failure"
        = Some Codex_approval.On_request);
  if !failures > 0 then begin
    Printf.printf "%d failures\n" !failures;
    exit 1
  end
  else Printf.printf "all ok\n"
