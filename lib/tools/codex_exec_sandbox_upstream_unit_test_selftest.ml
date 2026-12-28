(* Upstream unit-test surface, ninth round (tools line):
   core/src/tools/handlers/unified_exec_tests.rs remainder
   (5, closing that file), core/src/tools/sandboxing_tests.rs
   (11 of 12) and core/src/tools/approvals_tests.rs (5 of 7),
   semantic 1:1 against the production bodies in this
   partition.  Lion classification per cluster is registered
   in DIFFERENTIAL_SCAN_VERDICTS.md; the three blocked cases
   (windows sandbox env, non-UTF8 cwd routing, explicit MCP
   reviewer override) stay frozen there, never fake-pinned.
   Assertions are upstream-verbatim; a failure means the
   production body deviates, not the assertion. *)

module Json = Codex_tools.Codex_json
module Exec = Codex_tools.Codex_exec
module Shell_effect = Codex_tools.Codex_shell_snapshot_effect
module Spawn_env = Codex_tools.Codex_shell_spawn_environment
module Approval = Codex_tools.Codex_approval_policy_objects
module Registry = Codex_tools.Codex_registry
module Perms = Codex_tools.Codex_request_permissions
module Sandbox_rt =
  Codex_tools.Codex_core_tools_sandbox_runtime_semantics

module Sandboxing = Sandbox_rt.Sandboxing
module Runtimes = Sandbox_rt.Runtimes

let total = ref 0
let failures = ref 0

let check name condition =
  incr total;
  if not condition then begin
    incr failures;
    Printf.printf "FAIL %s\n%!" name
  end

let contains haystack needle =
  let n = String.length haystack and m = String.length needle in
  let rec go i =
    i + m <= n && (String.sub haystack i m = needle || go (i + 1))
  in
  go 0

let exec_args arguments =
  match Exec.parse_exec_command_args arguments with
  | Ok args -> args
  | Error _ -> failwith "exec args parse"

(* ============ unified_exec get_command remainder (5) ============ *)

let () =
  (* pure semantic + real host shell discovery (mock IO:
     session shell / discover are the host seams) *)
  check "upstream test_get_command_uses_default_shell_when_unspecified"
    (let args = exec_args {|{"cmd": "echo hello"}|} in
     args.Exec.shell = None
     &&
     match
       Exec.get_command args ~session_shell:(Exec.session_shell ())
         ~allow_login_shell:true ~discover:Exec.discover_shell
     with
     | Ok (command, _) ->
         List.length command = 3 && List.nth command 2 = "echo hello"
     | Error _ -> false);
  check "upstream test_get_command_respects_explicit_bash_shell"
    (let args =
       exec_args {|{"cmd": "echo hello", "shell": "/bin/bash"}|}
     in
     args.Exec.shell = Some "/bin/bash"
     &&
     match
       Exec.get_command args ~session_shell:(Exec.session_shell ())
         ~allow_login_shell:true ~discover:Exec.discover_shell
     with
     | Ok (command, _) ->
         List.nth command (List.length command - 1) = "echo hello"
         && (not
               (List.exists
                  (fun arg ->
                    String.lowercase_ascii arg = "-command")
                  command)
             || List.mem "-NoProfile" command)
     | Error _ -> false);
  check "upstream test_get_command_respects_explicit_cmd_shell"
    (let args = exec_args {|{"cmd": "echo hello", "shell": "cmd"}|} in
     args.Exec.shell = Some "cmd"
     &&
     match
       Exec.get_command args ~session_shell:(Exec.session_shell ())
         ~allow_login_shell:true ~discover:Exec.discover_shell
     with
     | Ok (command, _) -> List.nth command 2 = "echo hello"
     | Error _ -> false);
  check "upstream test_get_command_rejects_explicit_login_when_disallowed"
    (let args = exec_args {|{"cmd": "echo hello", "login": true}|} in
     match
       Exec.get_command args ~session_shell:(Exec.session_shell ())
         ~allow_login_shell:false ~discover:Exec.discover_shell
     with
     | Error err -> contains err "login shell is disabled by config"
     | Ok _ -> false);
  check "upstream exec_command_pre_tool_use_payload_uses_raw_command"
    (Exec.exec_pre_tool_use_payload {|{"cmd": "printf exec command"}|}
     = Some
         ( "bash",
           Json.Object
             [ ("command", Json.String "printf exec command") ] ))

(* ============ sandboxing_tests (11 of 12) ============ *)

let skip bypass_sandbox =
  Approval.Skip
    { bypass_sandbox; proposed_execpolicy_amendment = None }

let needs_approval =
  Approval.Needs_approval
    { reason = None; proposed_execpolicy_amendment = None }

let () =
  check "upstream bash_permission_request_payload_omits_missing_description"
    (Approval.bash_payload ~command:"echo hi" ~description:None
       ~cwd:"file:///repo-B"
     = { Approval.tool_name = Registry.hook_tool_name_bash;
         tool_cwd = Some "file:///repo-B";
         tool_input =
           Json.Object [ ("command", Json.String "echo hi") ] });
  check
    "upstream bash_permission_request_payload_includes_description_when_present"
    (Approval.bash_payload ~command:"echo hi"
       ~description:(Some "network-access example.com")
       ~cwd:"file:///repo-B"
     = { Approval.tool_name = Registry.hook_tool_name_bash;
         tool_cwd = Some "file:///repo-B";
         tool_input =
           Json.Object
             [ ("command", Json.String "echo hi");
               ("description", Json.String "network-access example.com")
             ] });
  check "upstream external_sandbox_skips_exec_approval_on_request"
    (Approval.default_exec_approval_requirement
       Approval.Ask_on_request Approval.Fs_external
     = skip false);
  check "upstream restricted_sandbox_requires_exec_approval_on_request"
    (Approval.default_exec_approval_requirement
       Approval.Ask_on_request Approval.Fs_restricted
     = needs_approval);
  check
    "upstream windows_sandbox_selection_distinguishes_configured_and_executor_defaults"
    (Sandboxing.executor_windows_sandbox_level
       Sandboxing.Sandbox_windows_mxc Sandboxing.Level_disabled
       ~cwd_is_windows:true
     = Sandboxing.Level_disabled
     && Sandboxing.executor_windows_sandbox_selection
          Sandboxing.Sandbox_windows_mxc Sandboxing.Level_disabled
          ~cwd_is_windows:true
        = Sandboxing.Selection_mxc
     && Sandboxing.configured_windows_sandbox_selection
          Sandboxing.Sandbox_none Sandboxing.Level_disabled
          ~cwd_is_windows:true
        = Sandboxing.Selection_disabled
     && Sandboxing.executor_windows_sandbox_selection
          Sandboxing.Sandbox_none Sandboxing.Level_disabled
          ~cwd_is_windows:true
        = Sandboxing.Selection_restricted_token);
  check
    "upstream default_exec_approval_requirement_rejects_sandbox_prompt_when_granular_disables_it"
    (Approval.default_exec_approval_requirement
       (Approval.Ask_granular { allows_sandbox_approval = false })
       Approval.Fs_restricted
     = Approval.Forbidden
         { reason =
             "approval policy disallowed sandbox approval prompt" });
  check
    "upstream default_exec_approval_requirement_keeps_prompt_when_granular_allows_sandbox_approval"
    (Approval.default_exec_approval_requirement
       (Approval.Ask_granular { allows_sandbox_approval = true })
       Approval.Fs_restricted
     = needs_approval);
  check
    "upstream additional_permissions_allow_bypass_sandbox_first_attempt_when_execpolicy_skips"
    (Approval.sandbox_override_for_first_attempt
       ~permissions:Approval.With_additional_permissions
       ~requirement:(skip true) ~has_denied_reads:false
       ~already_approved:false
     = Approval.Bypass_sandbox_first_attempt);
  check
    "upstream guardian_bypasses_sandbox_for_explicit_escalation_on_first_attempt"
    (Approval.sandbox_override_for_first_attempt
       ~permissions:Approval.Require_escalated
       ~requirement:(skip false) ~has_denied_reads:false
       ~already_approved:true
     = Approval.Bypass_sandbox_first_attempt);
  check
    "upstream deny_read_preserves_the_sandbox_for_explicit_escalation_and_blocks_policy_bypass"
    ((* restricted policy with a Deny glob entry:
        has_denied_read_restrictions() is true *)
     let has_denied_reads = true in
     Approval.sandbox_override_for_first_attempt
       ~permissions:Approval.Require_escalated
       ~requirement:(skip false) ~has_denied_reads
       ~already_approved:true
     = Approval.Escalated_sandbox_with_restrictions
     && (match
           Approval.ensure_native_sandbox
             Approval.Escalated_sandbox_with_restrictions
             ~sandbox_is_none:true
         with
         | Error reason ->
             contains reason "requires an available filesystem sandbox"
         | Ok () -> false)
     && Sandboxing.sandbox_permissions_preserving_denied_reads
          Runtimes.Require_escalated has_denied_reads
        = Runtimes.Use_default
     && Sandboxing.sandbox_permissions_preserving_denied_reads
          Runtimes.With_additional_permissions has_denied_reads
        = Runtimes.With_additional_permissions
     && Sandboxing.sandbox_permissions_preserving_denied_reads
          Runtimes.Require_escalated false
        = Runtimes.Require_escalated
     && Approval.sandbox_override_for_first_attempt
          ~permissions:Approval.With_additional_permissions
          ~requirement:(skip true) ~has_denied_reads
          ~already_approved:true
        = Approval.No_override);
  check
    "upstream exec_server_env_keeps_command_native_and_carries_sandbox_context"
    (let cwd_uri = "file:///C:/workspace" in
     let argv =
       [ "/bin/bash"; "-lc"; "printf 'café au lait'"; "" ]
     in
     let managed_network = ([ 43123 ], false) in
     (* mock IO: from_sandbox_exec_request is the root-owned
        ExecRequest construction; it keeps argv/arg0/sandbox
        exactly as the sandboxing.rs request carries them *)
     let prepare ~sandbox_override ~sandbox_requested ~route
         ~proxy_launch ~enforce_managed_network
         ~exec_server_permissions =
       Sandboxing.env_for_exec_server
         ~effective_permission_profile:(fun permissions _ -> permissions)
         ~from_sandbox_exec_request:
           (fun ~sandbox ~permission_profile:_ ->
             Ok (argv, None, sandbox))
         ~sandbox_requested ~sandbox_override ~sandbox_cwd:cwd_uri
         ~workspace_roots:[ cwd_uri ] ~enforce_managed_network
         ~windows_sandbox_selection:(fun () ->
           Sandboxing.executor_windows_sandbox_selection
             Sandboxing.Sandbox_none Sandboxing.Level_disabled
             ~cwd_is_windows:true)
         ~exec_server_permissions ~additional_permissions:None
         ~managed_network:route ~network_proxy_launch:proxy_launch
         ~proxy_launch_enabled:(fun enabled -> enabled)
     in
     let workspace_write = "workspace_write" in
     match
       prepare ~sandbox_override:Approval.No_override
         ~sandbox_requested:true ~route:(Some managed_network)
         ~proxy_launch:None ~enforce_managed_network:true
         ~exec_server_permissions:workspace_write
     with
     | Error _ -> false
     | Ok
         ( (request_argv, arg0, sandbox),
           managed,
           proxy,
           enforce,
           context ) ->
         not
           (Sandboxing.is_escalated ~sandbox_requested:true
              ~should_sandbox_auto:(fun () -> true))
         && request_argv = argv && arg0 = None
         && sandbox = Sandboxing.Sandbox_none
         && context
            = Some
                ( workspace_write,
                  Approval.No_override,
                  cwd_uri,
                  [ cwd_uri ],
                  Sandboxing.Selection_restricted_token )
         && enforce && managed = Some managed_network
         && proxy = None
         &&
         (match
            prepare
              ~sandbox_override:
                Approval.Escalated_sandbox_with_restrictions
              ~sandbox_requested:true
              ~route:(Some managed_network) ~proxy_launch:None
              ~enforce_managed_network:true
              ~exec_server_permissions:workspace_write
          with
          | Ok (_, _, _, _, Some (_, override_, _, _, _)) ->
              override_
              = Approval.Escalated_sandbox_with_restrictions
          | _ -> false)
         &&
         (match
            prepare
              ~sandbox_override:
                Approval.Escalated_sandbox_with_restrictions
              ~sandbox_requested:true ~route:None
              ~proxy_launch:(Some false)
              ~enforce_managed_network:true
              ~exec_server_permissions:workspace_write
          with
          | Ok (_, _, proxy, enforce, _) ->
              (not enforce) && proxy = None
          | Error _ -> false)
         &&
         (match
            prepare
              ~sandbox_override:
                Approval.Escalated_sandbox_with_restrictions
              ~sandbox_requested:false
              ~route:(Some managed_network) ~proxy_launch:None
              ~enforce_managed_network:true
              ~exec_server_permissions:workspace_write
          with
          | Ok (_, managed, _, enforce, context) ->
              Sandboxing.is_escalated ~sandbox_requested:false
                ~should_sandbox_auto:(fun () -> true)
              && context = None && (not enforce)
              && managed = Some managed_network
          | Error _ -> false)
         (* full access is not an escalation: the manager does
            not sandbox a Disabled profile under Auto *)
         && not
              (Sandboxing.is_escalated ~sandbox_requested:false
                 ~should_sandbox_auto:(fun () -> false)))

(* ============ approvals_tests (5 of 7) ============ *)

let resolution decision source : Approval.approval_resolution =
  { Approval.decision; source }

let () =
  check "upstream approval_resolution_rejects_denied_network_policy_amendment"
    (Approval.into_tool_result ~timeout_instructions:"unused"
       (resolution Perms.Network_policy_amendment_deny Approval.User)
     = Error (Approval.Rejected "rejected by user"));
  check "upstream approval_resolution_rejects_mcp_policy_amendment"
    (Approval.into_tool_result ~timeout_instructions:"unused"
       (resolution Perms.Approved_mcp_policy_amendment Approval.User)
     = Error (Approval.Rejected "Error while requesting approval"));
  check "upstream approval_resolution_aborts_turn_when_approval_is_aborted"
    (Approval.into_tool_result ~timeout_instructions:"unused"
       (resolution Perms.Abort Approval.User)
     = Error Approval.Turn_aborted);
  check "upstream approval_resolution_uses_acting_model_timeout_instructions"
    (List.for_all
       (fun timeout_instructions ->
         Approval.into_tool_result ~timeout_instructions
           (resolution Perms.Timed_out Approval.Guardian)
         = Error (Approval.Rejected timeout_instructions))
       [ "Catalog timeout instructions."; "" ]);
  check "upstream network_hook_cwd_overrides_only_local_commands"
    (let local_cwd = "file:///tmp" in
     List.for_all
       (fun (environment_id, uri) ->
         let expected_cwd =
           match uri with None -> local_cwd | Some uri -> uri
         in
         let action =
           Approval.Network_access
             { id = "network-1";
               turn_id = "turn-1";
               environment_id;
               target = "https://example.com:443";
               host = "example.com";
               protocol = "https";
               port = 443;
               hook_command = "curl https://example.com";
               hook_run_id = "hook-1";
               command =
                 [ "network-access"; "https://example.com:443" ];
               cwd = local_cwd;
               trigger_cwd = uri }
         in
         Approval.permission_request_payload action
         = { Approval.tool_name = Registry.hook_tool_name_bash;
             tool_input =
               Json.Object
                 [ ("command", Json.String "curl https://example.com");
                   ( "description",
                     Json.String
                       "network-access https://example.com:443" ) ];
             tool_cwd =
               (if environment_id = "local" then Some expected_cwd
                else None) })
       [ ("local", None);
         ("local", Some "file:///local/repo");
         ("remote", None);
         ("remote", Some "file:///remote/repo");
         ("remote", Some "file:///C:/remote/repo") ])

(* ============ resident negative probes ============ *)

let () =
  check "negative probe denied reads never bypass on allow rule or unapproved escalation"
    (Approval.sandbox_override_for_first_attempt
       ~permissions:Approval.Require_escalated
       ~requirement:(skip true) ~has_denied_reads:true
       ~already_approved:false
     = Approval.No_override
     && Approval.sandbox_override_for_first_attempt
          ~permissions:Approval.Use_default
          ~requirement:(skip true) ~has_denied_reads:true
          ~already_approved:true
        = Approval.No_override
     && Approval.ensure_native_sandbox
          Approval.Escalated_sandbox_with_restrictions
          ~sandbox_is_none:false
        = Ok ());
  check "negative probe guardian and hook network deny wording"
    (Approval.into_tool_result ~timeout_instructions:"unused"
       (resolution Perms.Network_policy_amendment_deny
          Approval.Guardian)
     = Error
         (Approval.Rejected
            "automatic approval review denied the action")
     && Approval.into_tool_result ~timeout_instructions:"unused"
          (resolution Perms.Network_policy_amendment_deny
             Approval.Hook)
        = Error (Approval.Rejected "rejected by configuration")
     && Approval.into_tool_result ~timeout_instructions:"unused"
          (resolution Perms.Approved Approval.User)
        = Ok Perms.Approved);
  check "negative probe path prepend quoting rejects NUL and colon paths"
    (let bash : Shell_effect.shell =
       { Shell_effect.shell_type = Spawn_env.Shell_bash;
         shell_path = "/bin/bash" }
     in
     let invocation : Exec.shell_invocation =
       { Exec.invocation_shell = bash; use_login_shell = true }
     in
     Exec.derive_exec_args_with_path_prepends invocation
       ~command:"true" ~paths:[ "file:///tmp/a%00b" ]
     = None
     && Exec.derive_exec_args_with_path_prepends invocation
          ~command:"true" ~paths:[ "file:///tmp/a:b" ]
        = None
     &&
     (* equals/at/percent are quoted by shlex try_quote, not
        left bare as Python shlex would *)
     match
       Exec.derive_exec_args_with_path_prepends invocation
         ~command:"true" ~paths:[ "file:///tmp/a=b@c" ]
     with
     | Some [ _; "-lc"; script ] ->
         contains script "'/tmp/a=b@c'"
     | _ -> false);
  check "negative probe granular sandbox prompt forbidden only when restricted"
    (Approval.default_exec_approval_requirement
       (Approval.Ask_granular { allows_sandbox_approval = false })
       Approval.Fs_external
     = skip false
     && Approval.default_exec_approval_requirement
          Approval.Ask_never Approval.Fs_restricted
        = skip false)

let () =
  Printf.printf "%d/%d\n%!" (!total - !failures) !total;
  if !failures > 0 then exit 1
