(* Upstream unit-test surface, eleventh round (tools line):
   core/src/unified_exec/stdin_approval_tests.rs (7 named
   cases, 9 instances with the windows test_cases) and the
   pure-semantic core of async_watcher_tests.rs (3 named:
   utf8_boundary x2, streaming_output_bounds_invalid_bytes)
   truly run semantic 1:1 against the production bodies in
   codex_unified_exec_process_state.ml.  Lion classification
   per cluster is registered in DIFFERENTIAL_SCAN_VERDICTS.md;
   the live-session async_watcher remainder and oneshot stay
   frozen there, never fake-pinned.  Assertions are
   upstream-verbatim (snapshot texts from the upstream .snap
   files); a failure means the production body deviates, not
   the assertion.  Session/turn state enters through the
   environment/turn seam records (mock IO): capture reads
   exactly the fields upstream capture reads. *)

module P = Codex_tools.Codex_unified_exec_process_state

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

(* make_session_and_context seam: read-only environment in a
   posix workspace, no controller network, no proxy. *)
let base_environment =
  {
    P.env_profile = P.profile_read_only;
    env_cwd = "/workspace";
    env_workspace_roots = [ "/workspace" ];
    env_user_home_dir = None;
    env_temporary_directories = None;
    env_windows_type = P.Sandbox_none;
    env_windows_level = P.Win_disabled;
    env_use_legacy_landlock = false;
    env_network_policy = None;
    env_is_remote = false;
  }

let base_turn =
  { P.turn_controller_network = None; turn_controller_proxy = false }

(* stdin_approval_tests.rs terminal_permissions helper *)
let terminal_permissions profile =
  {
    P.tp_policy =
      {
        P.policy_has_denied_reads =
          P.fs_has_denied_read_restrictions ~windows_convention:false
            (P.profile_file_system_policy profile);
        policy_sandbox =
          P.context_from_permission_profile
            (P.effective_permission_profile profile None)
            "/tmp";
        policy_environment_network = None;
        policy_controller_network = None;
        policy_controller_proxy = false;
      };
    tp_sandbox_source = P.Native;
    tp_launch_permissions = P.Use_default;
    tp_filesystem_escalated = false;
    tp_additional_permissions = None;
    tp_internal_permissions = None;
  }

let () =
  (* reduced_permissions_require_review *)
  let permissions = terminal_permissions P.Profile_disabled in
  let baseline = P.profile_read_only in
  let current = terminal_permissions baseline in
  let expected = P.Require_escalated in
  check "reduced_permissions_require_review"
    (P.terminal_review_requirement permissions current.P.tp_policy baseline
    = Ok expected);
  check "reduced_permissions snapshot"
    (P.terminal_approval_reason permissions expected
    = "Send input to an existing terminal. This terminal runs without a \
       filesystem sandbox. The cwd is its launch directory; the terminal's \
       current directory and state may have changed.");

  (* proxy_bypass_requires_review_even_when_permissions_match *)
  let baseline = P.Profile_disabled in
  let permissions =
    {
      (terminal_permissions baseline) with
      P.tp_launch_permissions = P.Require_escalated;
    }
  in
  let expected = P.Require_escalated in
  check "proxy_bypass_requires_review_even_when_permissions_match"
    (P.terminal_review_requirement permissions permissions.P.tp_policy baseline
    = Ok expected);
  check "proxy_bypass snapshot"
    (P.terminal_approval_reason permissions expected
    = "Send input to an existing terminal. This terminal was launched \
       outside the sandbox, bypassing any managed network proxy. The cwd is \
       its launch directory; the terminal's current directory and state may \
       have changed.");

  (* denied_reads_reject_file_system_changes_but_only_review_network_changes *)
  let file_system =
    {
      P.fs_policy_read_only with
      P.fs_entries =
        P.fs_policy_read_only.P.fs_entries
        @ [
            {
              P.entry_path = P.Fs_glob "**/.env";
              entry_access = P.Fs_deny;
            };
          ];
    }
  in
  let baseline = P.profile_from_runtime file_system P.Network_restricted in
  let permissions = terminal_permissions P.Profile_disabled in
  let current = terminal_permissions baseline in
  check "denied_reads reject filesystem changes"
    (P.terminal_review_requirement permissions current.P.tp_policy baseline
    = Error
        "this terminal cannot enforce the current denied-read restrictions; \
         start a new terminal");
  let permissions = current in
  let baseline = P.profile_from_runtime file_system P.Network_enabled in
  let current = terminal_permissions baseline in
  check "denied_reads only review network changes"
    (P.terminal_review_requirement permissions current.P.tp_policy baseline
    = Ok P.Require_escalated);

  (* captured_network_changes_require_review *)
  let environment = base_environment in
  let proxy =
    { P.default_network_proxy_config with P.proxy_enabled = true }
  in
  let turn =
    {
      base_turn with
      P.turn_controller_network =
        Some (P.network_proxy_spec_from_config proxy);
    }
  in
  let permissions =
    P.terminal_permissions_for_launch environment turn P.Native P.Use_default
      None None
  in
  let proxy = { proxy with P.proxy_mode = "limited" } in
  let turn =
    {
      turn with
      P.turn_controller_network =
        Some (P.network_proxy_spec_from_config proxy);
    }
  in
  let current =
    P.terminal_policy_capture environment turn P.Native None
  in
  let expected = P.Require_escalated in
  check "captured_network_changes_require_review mode"
    (P.terminal_review_requirement permissions current environment.P.env_profile
    = Ok expected);
  check "network_mode snapshot"
    (P.terminal_approval_reason permissions expected
    = "Send input to an existing terminal. This terminal retains sandbox or \
       network settings that differ from the current permissions. The cwd \
       is its launch directory; the terminal's current directory and state \
       may have changed.");
  let environment =
    {
      environment with
      P.env_network_policy =
        Some
          (P.environment_policy_from_config proxy
             ~managed_allowed_domains_only:false);
    }
  in
  let current =
    P.terminal_policy_capture environment turn P.Native None
  in
  check "captured_network_changes_require_review environment policy"
    (P.terminal_review_requirement permissions current environment.P.env_profile
    = Ok P.Require_escalated);

  (* internal_grants_do_not_require_review_or_hide_agent_grants *)
  let environment = base_environment in
  let grants =
    P.additional_from_read_write_roots
      ~read:(Some [ "/workspace/private-snapshot" ])
      ~write:(Some [ "/workspace/private-metrics" ])
  in
  let cases =
    [
      (None, P.Use_default);
      ( Some
          (P.additional_from_read_write_roots ~read:None
             ~write:(Some [ "/workspace/agent-output" ])),
        P.With_additional_permissions );
      ( Some
          {
            P.add_network_enabled = Some (Some true);
            add_file_system = None;
          },
        P.With_additional_permissions );
    ]
  in
  List.iteri
    (fun index (additional_permissions, expected) ->
      let permissions =
        P.terminal_permissions_for_launch environment base_turn P.Native
          P.Use_default additional_permissions (Some grants)
      in
      check
        (Printf.sprintf "internal_grants case %d" index)
        (P.terminal_review_requirement permissions permissions.P.tp_policy
           environment.P.env_profile
        = Ok expected);
      if additional_permissions = None then
        check "internal_grant snapshot"
          (P.terminal_approval_reason permissions expected
          = "Send input to an existing terminal. This terminal uses the \
             current permissions. It also has an internal filesystem grant. \
             The cwd is its launch directory; the terminal's current \
             directory and state may have changed.");
      let bypassed =
        { permissions with P.tp_launch_permissions = P.Require_escalated }
      in
      check
        (Printf.sprintf "internal_grants bypassed case %d" index)
        (P.terminal_review_requirement bypassed bypassed.P.tp_policy
           environment.P.env_profile
        = Ok P.Require_escalated))
    cases;

  (* readable_snapshot_does_not_require_stdin_approval *)
  let environment = base_environment in
  let snapshot = "/workspace/shell-snapshot.sh" in
  let grant =
    P.snapshot_read_permissions ~snapshot_path:snapshot
      ~permissions:environment.P.env_profile ~sandbox_cwd:environment.P.env_cwd
  in
  check "readable_snapshot grant is none" (grant = None);
  let permissions =
    P.terminal_permissions_for_launch environment base_turn P.Native
      P.Use_default None grant
  in
  check "readable_snapshot_does_not_require_stdin_approval"
    (P.terminal_review_requirement permissions permissions.P.tp_policy
       environment.P.env_profile
    = Ok P.Use_default);

  (* enabling_windows_sandbox_respects_the_launch_backend *)
  let windows_cases =
    [
      (P.Native, P.Sandbox_none, P.Require_escalated);
      (P.Executor, P.Sandbox_none, P.Use_default);
      (P.Native, P.Sandbox_windows_mxc, P.Use_default);
    ]
  in
  List.iteri
    (fun index (source, sandbox_type, expected) ->
      let environment =
        {
          base_environment with
          P.env_cwd = "C:/workspace";
          env_windows_type = sandbox_type;
          env_windows_level = P.Win_disabled;
        }
      in
      check
        (Printf.sprintf "windows selection metadata %d" index)
        (P.environment_windows_selection_for_turn_metadata environment
        = if sandbox_type = P.Sandbox_windows_mxc then P.Sel_mxc
          else P.Sel_disabled);
      let permissions =
        P.terminal_permissions_for_launch environment base_turn source
          P.Use_default None None
      in
      let current =
        P.terminal_policy_capture environment base_turn source None
      in
      check
        (Printf.sprintf "windows sandbox before enable %d" index)
        (P.terminal_review_requirement permissions current
           environment.P.env_profile
        = Ok P.Use_default);
      let environment =
        { environment with P.env_windows_level = P.Win_restricted_token }
      in
      let current =
        P.terminal_policy_capture environment base_turn source None
      in
      check
        (Printf.sprintf "enabling_windows_sandbox case %d" index)
        (P.terminal_review_requirement permissions current
           environment.P.env_profile
        = Ok expected))
    windows_cases;

  (* utf8_boundary_preserves_complete_characters *)
  check "utf8 hello" (P.utf8_boundary "hello" = 5);
  let bytes = "\xc3\xa9\xc3\xa9\xc3\xa9" in
  check "utf8 e-acute prefix" (P.utf8_boundary (String.sub bytes 0 3) = 2);
  let bytes = "\xf0\x9f\x98\x80" in
  check "utf8 emoji whole" (P.utf8_boundary bytes = String.length bytes);
  for len = 1 to String.length bytes - 1 do
    check
      (Printf.sprintf "utf8 emoji prefix %d" len)
      (P.utf8_boundary (String.sub bytes 0 len) = 0)
  done;
  check "utf8 emoji plus lead" (P.utf8_boundary (bytes ^ "\xc3") = 4);

  (* utf8_boundary_batches_malformed_output *)
  check "utf8 malformed ff ab" (P.utf8_boundary "\xffab" = 3);
  check "utf8 malformed ff lead" (P.utf8_boundary "\xff\xc3" = 1);
  check "utf8 malformed ff e-acute" (P.utf8_boundary "\xff\xc3\xa9" = 3);
  check "utf8 malformed e0 80" (P.utf8_boundary "\xe0\x80" = 2);
  check "utf8 malformed a ff bbb" (P.utf8_boundary "a\xffbbb" = 5);

  (* streaming_output_bounds_invalid_bytes *)
  let chunks = ref [] in
  let output =
    P.make_streaming_buffer ~max_bytes:8 ~remaining_deltas:2
      ~call_id:"bounded-output-test" ~sink:(fun event ->
        chunks := event.P.delta_chunk :: !chunks)
  in
  P.streaming_push output "\xff\xff\xff\xff\xff\xff\xf0\x9f\x98\x80\xff\xff\xff\xc3\xa9";
  P.streaming_push output "\xfe\xfe";
  P.streaming_finish output;
  check "streaming_output_bounds_invalid_bytes"
    (List.rev !chunks
    = [ "\xff\xff\xff\xff\xff\xff"; "\xf0\x9f\x98\x80\xff\xff\xff" ]);

  (* Resident negative probes (fail-open first). *)
  (* Denied reads reject even a bypassed launch whose
     filesystem context still matches. *)
  let denied_baseline =
    P.profile_from_runtime file_system P.Network_restricted
  in
  let permissions =
    {
      (terminal_permissions denied_baseline) with
      P.tp_launch_permissions = P.Require_escalated;
    }
  in
  check "probe denied reads reject bypassed matching terminal"
    (match
       P.terminal_review_requirement permissions permissions.P.tp_policy
         denied_baseline
     with
    | Error _ -> true
    | Ok _ -> false);
  (* Internal grant paths never enter the reason; retained
     agent grants do, as stable JSON. *)
  let permissions =
    P.terminal_permissions_for_launch base_environment base_turn P.Native
      P.Use_default
      (Some
         (P.additional_from_read_write_roots ~read:None
            ~write:(Some [ "/workspace/agent-output" ])))
      (Some grants)
  in
  let reason =
    P.terminal_approval_reason permissions P.With_additional_permissions
  in
  check "probe internal paths absent from reason"
    (not (contains reason "private-snapshot")
    && not (contains reason "private-metrics"));
  check "probe retained grants in reason"
    (contains reason
       "Retained grants: {\"network\":null,\"file_system\":{\"write\":[\"/workspace/agent-output\"]}}.");
  (* Filesystem escalation alone forces review and its own
     authority text even when the policy still matches. *)
  let permissions =
    P.terminal_permissions_with_filesystem_escalation
      (P.terminal_permissions_for_launch base_environment base_turn P.Native
         P.Use_default None None)
  in
  check "probe filesystem escalation requires review"
    (P.terminal_review_requirement permissions permissions.P.tp_policy
       base_environment.P.env_profile
    = Ok P.Require_escalated);
  check "probe filesystem escalation reason"
    (contains
       (P.terminal_approval_reason permissions P.Require_escalated)
       "approved broader filesystem access; denied reads are still enforced");
  (* Policy drift in any captured field forces review:
     controller proxy appearing after launch. *)
  let permissions =
    P.terminal_permissions_for_launch base_environment base_turn P.Native
      P.Use_default None None
  in
  let current =
    P.terminal_policy_capture base_environment
      { base_turn with P.turn_controller_proxy = true }
      P.Native None
  in
  check "probe controller proxy drift requires review"
    (P.terminal_review_requirement permissions current
       base_environment.P.env_profile
    = Ok P.Require_escalated);
  (* stdin approval gate: empty, pipe interrupt and feature
     off skip; tty interrupt does not. *)
  check "probe stdin gate empty"
    (P.stdin_approval_skipped ~input:"" ~tty:true ~feature_enabled:true);
  check "probe stdin gate pipe interrupt"
    (P.stdin_approval_skipped ~input:"\x03" ~tty:false ~feature_enabled:true);
  check "probe stdin gate tty interrupt reviewed"
    (not
       (P.stdin_approval_skipped ~input:"\x03" ~tty:true ~feature_enabled:true));
  check "probe stdin gate feature off"
    (P.stdin_approval_skipped ~input:"ls\n" ~tty:true ~feature_enabled:false);
  check "probe stdin nul wording"
    (P.stdin_approval_nul_input
    = "terminal input contains a NUL byte and cannot be reviewed safely");
  (* Emitter quota: exhausted quota builds no frame and leaves
     pending untouched; empty frames consume no quota. *)
  let chunks = ref [] in
  let output =
    P.make_streaming_buffer ~max_bytes:8 ~remaining_deltas:1
      ~call_id:"probe" ~sink:(fun event ->
        chunks := event.P.delta_chunk :: !chunks)
  in
  P.streaming_push output "\xc3";
  check "probe incomplete scalar emits nothing" (!chunks = []);
  P.streaming_push output "\xa9";
  check "probe completed scalar emits once" (List.rev !chunks = [ "\xc3\xa9" ]);
  P.streaming_push output "more";
  P.streaming_finish output;
  check "probe exhausted quota emits nothing more"
    (List.rev !chunks = [ "\xc3\xa9" ]);
  (* Malformed scalars batch through; incomplete held back. *)
  check "probe utf8 surrogate batched"
    (P.utf8_boundary "\xed\xa0\x80" = 3);
  check "probe utf8 overlong batched" (P.utf8_boundary "\xc0\x80" = 2);
  check "probe utf8 incomplete held" (P.utf8_boundary "\xf0\x9f" = 0);

  Printf.printf "%d/%d\n%!" (!total - !failures) !total;
  if !failures > 0 then exit 1
