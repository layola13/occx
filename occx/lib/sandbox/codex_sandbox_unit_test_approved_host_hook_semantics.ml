(* Sandbox unit-test sixteenth round: approved-hosts priority
   plus hook-trust three-state interception, pinned against
   production code, semantic 1:1 only; no upstream test code
   copied.

   Machine recount first: network-proxy absent by name is 0 of
   426 (round 12), so this round takes the interception
   negative-probe cluster.  24 upstream cases pinned by name
   plus one approved-hosts priority probe
   from core/src/tools/network_approval_tests.rs against the new
   production Codex_network_approval_session state machine:
   pending dedupe scope (execution/port/environment/turn),
   session approved-host scope (environment, protocol+port),
   commit-wait replacing stale grants, owner-drop fail-closed
   preserving replacement, denial-only execution cancellation,
   allow-once/session mapping, Never-only flow disable, Managed
   -only profile gate, active-call context/ambiguity, and
   blocked-vs-explicit outcome precedence.  Approved-hosts
   priority is asserted directly: a session denial wins over a
   session approval for the identical key, and an approval for
   one environment/protocol/port never leaks to another.

   12 hook-trust marker cases (lion criteria, real shell
   commands against Codex_hook_trust_gate): trusted same-hash
   executes; untrusted/unknown/changed-hash observation skips
   with a visible notice and no marker; untrusted/unknown/
   changed-hash constraint skips as a recorded fail-open
   residual and no marker; whitespace-only edit is a changed
   hash; notices carry the current hash.  Hook engine wiring
   (main and sub paths calling the gate) stays a registered
   residual for its owning line; no hook execution path is
   added here beyond the gate itself.

   lion classification: A pure-semantic (approval state
   machine), B mockable IO (temp marker files, real shell);
   C blocked platform unchanged (sandboxing launch windows
   tilde 1, windows-sandbox-rs 3).  platform_verified = false.
   ococ overlap registered only: ococ has no network approval
   service or hook trust gate. *)

let platform_verified = false

let pinned_count = 24

let hook_marker_cases = 12

let residual_registry =
  [ ("sandboxing launch windows tilde", 1, "blocked-platform");
    ("windows-sandbox-rs tests absent by name", 3,
     "blocked-platform");
    ("hook engine wiring to trust gate (main and sub paths)", 1,
     "registered-residual");
    ("sandbox -P profile wiring", 1, "registered-residual");
    ("approved-hosts decider/remote transport", 1,
     "registered-residual");
    ( "network_approval_tests async/deferred remainder        (execution-cancellation boundary, manual prompt wakeups,        deferred finish, deferred registration)",
      4, "registered-residual" ) ]

module S = Codex_network_approval_session
module Gate = Codex_hook_trust_gate

let key ?(env = "local") ?(host = "example.com")
    ?(protocol = S.Https) ?(port = 443) () =
  S.host_key ~environment_id:env ~host ~protocol ~port

let pkey ?(turn = "turn-1") ?(exec = Some "execution-1") host =
  { S.host; turn_id = turn; execution_id = exec }

let call ?(env = "local") ?(command = "curl https://example.com")
    id =
  { S.registration_id = id;
    turn_id = "turn-1";
    root_turn_id = Some "root-1";
    command;
    environment_id = env;
    cancelled = false }

let decided_allow service k =
  S.session_host_decision service k = S.Decided S.Allow

let decided_deny service k =
  S.session_host_decision service k = S.Decided S.Deny_not_allowed

let contains haystack needle =
  let n = String.length needle and h = String.length haystack in
  let rec go i =
    i + n <= h && (String.sub haystack i n = needle || go (i + 1))
  in
  n = 0 || go 0

(* ---- upstream named cases ---- *)

let t_pending_deduped_within_execution () =
  let svc = S.create_service () in
  let k = pkey (key ()) in
  let p1, owner1 = S.get_or_create_pending svc k in
  let p2, owner2 = S.get_or_create_pending svc k in
  owner1 && not owner2 && p1.S.generation = p2.S.generation

let t_pending_no_dedupe_across_ports () =
  let svc = S.create_service () in
  let _, o1 = S.get_or_create_pending svc (pkey (key ~port:443 ())) in
  let _, o2 = S.get_or_create_pending svc (pkey (key ~port:8443 ())) in
  o1 && o2

let t_pending_no_dedupe_across_environments () =
  let svc = S.create_service () in
  let _, o1 =
    S.get_or_create_pending svc (pkey (key ~env:"local" ()))
  in
  let _, o2 =
    S.get_or_create_pending svc (pkey (key ~env:"remote" ()))
  in
  o1 && o2

let t_pending_no_dedupe_across_execution_or_turn () =
  let svc = S.create_service () in
  let h = key () in
  let _, o1 = S.get_or_create_pending svc (pkey h) in
  let _, o2 =
    S.get_or_create_pending svc (pkey ~exec:(Some "execution-2") h)
  in
  let _, o3 =
    S.get_or_create_pending svc (pkey ~turn:"turn-2" h)
  in
  let _, o4 = S.get_or_create_pending svc (pkey ~exec:None h) in
  o1 && o2 && o3 && o4

let t_session_approved_scoped_by_environment () =
  let svc = S.create_service () in
  S.approve_for_session svc (key ~env:"local" ());
  decided_allow svc (key ~env:"local" ())
  && S.session_host_decision svc (key ~env:"remote" ())
     = S.Needs_review
  (* host spelling is ASCII-case-insensitive in the key *)
  && decided_allow svc (key ~env:"local" ~host:"EXAMPLE.COM" ())

let t_session_approved_protocol_and_port_scope () =
  let svc = S.create_service () in
  S.approve_for_session svc (key ~protocol:S.Https ~port:443 ());
  decided_allow svc (key ~protocol:S.Https ~port:443 ())
  && S.session_host_decision svc (key ~protocol:S.Http ~port:443 ())
     = S.Needs_review
  && S.session_host_decision svc (key ~protocol:S.Https ~port:8443 ())
     = S.Needs_review
  && S.session_host_decision
       svc
       (key ~protocol:S.Socks5_tcp ~port:443 ())
     = S.Needs_review
  && S.approval_id_for_key (key ())
     = "network#local#https#example.com#443"
  && S.format_network_target (key ()) = "https://example.com:443"

let t_session_denied_wins_over_approved () =
  (* approved-hosts priority, fail-closed direction: the same
     key in both caches decides deny, never allow. *)
  let svc = S.create_service () in
  let k = key () in
  S.approve_for_session svc k;
  S.deny_for_session svc k;
  decided_deny svc k && not (S.can_discard_session_policy svc)

let t_commit_wait_replaces_stale_grants () =
  let source = S.create_service () in
  let target = S.create_service () in
  let k = key ~host:"source.example.com" () in
  S.approve_for_session target (key ~host:"stale.example.com" ~port:8443 ());
  S.begin_commit source;
  let waits =
    (not (S.can_discard_session_policy source))
    && S.session_host_decision source k = S.Waiting_for_commit
    && S.sync_approved_hosts_to ~source ~target
       = S.Waiting_for_commit
  in
  S.approve_for_session source k;
  S.end_commit source;
  waits && decided_allow source k
  && S.sync_approved_hosts_to ~source ~target = S.Decided S.Allow
  && decided_allow target k
  && S.session_host_decision
       target
       (key ~host:"stale.example.com" ~port:8443 ())
     = S.Needs_review

let t_dropping_owner_denies_waiters_preserves_replacement () =
  let svc = S.create_service () in
  let exec = S.register_call svc (call "execution-1") in
  let k = pkey (key ~env:"remote" ()) in
  let pending, is_owner = S.get_or_create_pending svc k in
  let owner = S.make_owner svc k pending (Some exec) in
  S.drop_owner owner;
  let denied = pending.S.decision = Some S.Deny && exec.S.cancelled in
  let replacement, is_owner2 = S.get_or_create_pending svc k in
  let replacement_owner =
    S.make_owner svc k replacement None
  in
  (* a stale owner for the same key must not delete the
     replacement generation *)
  let stale =
    { S.generation = 9999; decision = None }
  in
  S.drop_owner (S.make_owner svc k stale None);
  let current, is_owner3 = S.get_or_create_pending svc k in
  S.complete_owner replacement_owner S.Allow_once;
  is_owner && denied && is_owner2
  && replacement.S.generation <> pending.S.generation
  && stale.S.decision = Some S.Deny
  && (not is_owner3)
  && current.S.generation = replacement.S.generation
  && replacement.S.decision = Some S.Allow_once

let t_owner_cancels_execution_only_for_denial () =
  let svc = S.create_service () in
  let exec = S.register_call svc (call "execution-1") in
  let k = pkey (key ~env:"remote" ()) in
  let pending, _ = S.get_or_create_pending svc k in
  let owner = S.make_owner svc k pending (Some exec) in
  S.set_decision_on_drop owner S.Allow_for_session;
  S.drop_owner owner;
  pending.S.decision = Some S.Allow_for_session
  && not exec.S.cancelled

let t_allow_once_and_session_both_allow () =
  S.to_network_decision S.Allow_once = S.Allow
  && S.to_network_decision S.Allow_for_session = S.Allow
  && S.to_network_decision S.Deny = S.Deny_not_allowed
  && S.reason_not_allowed = "not_allowed"

let t_only_never_disables_flow () =
  S.allows_network_approval_flow S.Unless_trusted
  && S.allows_network_approval_flow S.On_failure
  && S.allows_network_approval_flow S.On_request
  && not (S.allows_network_approval_flow S.Never)

let t_flow_limited_to_managed_profile () =
  S.permission_profile_allows_flow S.Managed
  && not (S.permission_profile_allows_flow S.Disabled)
  && not (S.permission_profile_allows_flow S.External)

let t_active_call_preserves_context () =
  let svc = S.create_service () in
  let _ =
    S.register_call svc
      (call ~command:"curl https://example.com/x" "execution-1")
  in
  match
    S.resolve_request_attribution svc
      ~execution_id:(Some "execution-1") ~environment_id:None
  with
  | Some attr -> (
      match attr.S.owner with
      | Some owner ->
          owner.S.command = "curl https://example.com/x"
          && attr.S.environment_id = Some "local"
          && attr.S.root_turn_id = Some "root-1"
      | None -> false)
  | None -> false

let t_multiple_active_calls_ambiguous () =
  let svc = S.create_service () in
  let _ = S.register_call svc (call "execution-1") in
  let _ = S.register_call svc (call "execution-2") in
  S.resolve_active_call_attribution svc = S.Ambiguous_calls
  && S.resolve_request_attribution svc ~execution_id:None
       ~environment_id:None
     = None
  (* environment-only request also gets no guessed owner *)
  && (match
        S.resolve_request_attribution svc ~execution_id:None
          ~environment_id:(Some "local")
      with
      | Some attr -> attr.S.owner = None
      | None -> false)
  (* execution id in the wrong environment is refused *)
  && S.resolve_request_attribution svc
       ~execution_id:(Some "execution-1")
       ~environment_id:(Some "remote")
     = None

let t_blocked_request_sets_outcome_for_owner () =
  let svc = S.create_service () in
  let exec = S.register_call svc (call "execution-1") in
  S.record_blocked_request svc ~execution_id:None "blocked msg";
  S.peek_call_outcome svc "execution-1" = Some "blocked msg"
  && exec.S.cancelled

let t_blocked_does_not_override_recorded_outcome () =
  let svc = S.create_service () in
  let _ = S.register_call svc (call "execution-1") in
  S.record_call_outcome svc "execution-1" "approval outcome";
  S.record_blocked_request svc
    ~execution_id:(Some "execution-1") "blocked msg";
  S.peek_call_outcome svc "execution-1" = Some "approval outcome"

let t_specific_outcome_replaces_blocked () =
  let svc = S.create_service () in
  let _ = S.register_call svc (call "execution-1") in
  S.record_blocked_request svc
    ~execution_id:(Some "execution-1") "blocked msg";
  S.record_call_outcome svc "execution-1" "specific outcome";
  S.peek_call_outcome svc "execution-1" = Some "specific outcome"

let t_disconnect_fallback_preserves_outcome () =
  let svc = S.create_service () in
  let _ = S.register_call svc (call "execution-1") in
  S.record_call_outcome svc "execution-1" "approval outcome";
  S.record_call_outcome_if_absent svc "execution-1"
    "disconnect fallback";
  S.peek_call_outcome svc "execution-1" = Some "approval outcome"

let t_latest_specific_outcome_replaces () =
  let svc = S.create_service () in
  let _ = S.register_call svc (call "execution-1") in
  S.record_call_outcome svc "execution-1" "first";
  S.record_call_outcome svc "execution-1" "second";
  S.take_call_outcome svc "execution-1" = Some "second"
  && S.take_call_outcome svc "execution-1" = None

let t_record_outcome_ignores_inactive () =
  let svc = S.create_service () in
  S.record_call_outcome svc "execution-1" "outcome";
  S.record_call_outcome_if_absent svc "execution-1" "fallback";
  S.peek_call_outcome svc "execution-1" = None

let t_blocked_ambiguous_ignored () =
  let svc = S.create_service () in
  let _ = S.register_call svc (call "execution-1") in
  let _ = S.register_call svc (call "execution-2") in
  S.record_blocked_request svc ~execution_id:None "blocked msg";
  S.peek_call_outcome svc "execution-1" = None
  && S.peek_call_outcome svc "execution-2" = None

let t_attributed_blocked_targets_one () =
  let svc = S.create_service () in
  let _ = S.register_call svc (call "execution-1") in
  let _ = S.register_call svc (call "execution-2") in
  S.record_blocked_request svc
    ~execution_id:(Some "execution-2") "blocked msg";
  S.peek_call_outcome svc "execution-1" = None
  && S.peek_call_outcome svc "execution-2" = Some "blocked msg"

let t_disconnect_cancels_yields_to_denial () =
  let svc = S.create_service () in
  let exec = S.register_call svc (call "registration-1") in
  S.record_call_outcome_if_absent svc "registration-1"
    "network disconnected";
  let cancelled = exec.S.cancelled in
  let first =
    S.take_call_outcome svc "registration-1"
    = Some "network disconnected"
  in
  S.record_call_outcome_if_absent svc "registration-1"
    "network disconnected";
  S.record_call_outcome svc "registration-1"
    "explicit approval denial";
  cancelled && first
  && S.take_call_outcome svc "registration-1"
     = Some "explicit approval denial"

let t_denial_messages_bounded () =
  let rejection = String.make 40_000 'x' in
  match S.outcome_to_result (Some rejection) with
  | Error message ->
      S.approx_token_count message < 1_000
      && contains message "tokens truncated"
      && S.outcome_to_result None = Ok ()
  | Ok () -> false

(* ---- hook-trust marker cases (real shell, temp markers) ---- *)

let hook_dir =
  Filename.concat (Filename.get_temp_dir_name ())
    (Printf.sprintf "occx-ut16-hook-%d" (Unix.getpid ()))

let () =
  (try Unix.mkdir hook_dir 0o755 with Unix.Unix_error _ -> ())

let marker_command name =
  Printf.sprintf "printf ran > %s"
    (Filename.quote (Filename.concat hook_dir name))

let marker_exists name =
  Sys.file_exists (Filename.concat hook_dir name)

let t_hook_trusted_executes () =
  let command = marker_command "trusted" in
  match
    Gate.run_hook ~kind:Gate.Observation
      ~recorded:(Gate.Trusted (Gate.hash_hook_command command))
      ~command
  with
  | Gate.Executed (Unix.WEXITED 0) -> marker_exists "trusted"
  | _ -> false

let hook_skip_case name kind recorded command residual =
  match Gate.run_hook ~kind ~recorded ~command with
  | Gate.Skipped_visible notice ->
      (not residual) && not (marker_exists name)
      && contains notice (Gate.hash_hook_command command)
  | Gate.Skipped_fail_open_residual entry ->
      residual && not (marker_exists name)
      && contains entry "fail-open residual"
      && contains entry (Gate.hash_hook_command command)
  | Gate.Executed _ -> false

let t_hook_untrusted_observation_visible () =
  hook_skip_case "untrusted-obs" Gate.Observation Gate.Untrusted
    (marker_command "untrusted-obs") false

let t_hook_unknown_observation_visible () =
  hook_skip_case "unknown-obs" Gate.Observation Gate.Unknown
    (marker_command "unknown-obs") false

let t_hook_untrusted_constraint_residual () =
  hook_skip_case "untrusted-con" Gate.Constraint Gate.Untrusted
    (marker_command "untrusted-con") true

let t_hook_unknown_constraint_residual () =
  hook_skip_case "unknown-con" Gate.Constraint Gate.Unknown
    (marker_command "unknown-con") true

let t_hook_changed_hash_observation () =
  let old = marker_command "changed-obs" in
  let changed = old ^ " # edited" in
  hook_skip_case "changed-obs" Gate.Observation
    (Gate.Trusted (Gate.hash_hook_command old)) changed false

let t_hook_changed_hash_constraint () =
  let old = marker_command "changed-con" in
  let changed = old ^ " # edited" in
  hook_skip_case "changed-con" Gate.Constraint
    (Gate.Trusted (Gate.hash_hook_command old)) changed true

let t_hook_whitespace_edit_is_changed () =
  let old = marker_command "ws-edit" in
  hook_skip_case "ws-edit" Gate.Constraint
    (Gate.Trusted (Gate.hash_hook_command old)) (old ^ " ") true

let t_hook_decision_matrix () =
  let command = "true" in
  let trusted = Gate.Trusted (Gate.hash_hook_command command) in
  Gate.decision ~kind:Gate.Observation ~recorded:trusted ~command
  = Gate.Execute
  && Gate.decision ~kind:Gate.Constraint ~recorded:trusted ~command
     = Gate.Execute
  && Gate.decision ~kind:Gate.Observation ~recorded:Gate.Untrusted
       ~command
     = Gate.Skip_visible_notice
  && Gate.decision ~kind:Gate.Constraint ~recorded:Gate.Unknown
       ~command
     = Gate.Skip_fail_open_residual
  && Gate.effective_trust ~recorded:trusted ~command:"true "
     = Gate.Untrusted

let t_hook_hash_deterministic_and_sensitive () =
  Gate.hash_hook_command "printf a" = Gate.hash_hook_command "printf a"
  && Gate.hash_hook_command "printf a"
     <> Gate.hash_hook_command "printf b"
  && Gate.hash_hook_command "" <> Gate.hash_hook_command " "

let t_hook_trusted_constraint_executes () =
  let command = marker_command "trusted-con" in
  match
    Gate.run_hook ~kind:Gate.Constraint
      ~recorded:(Gate.Trusted (Gate.hash_hook_command command))
      ~command
  with
  | Gate.Executed (Unix.WEXITED 0) -> marker_exists "trusted-con"
  | _ -> false

let t_hook_forged_hash_record_refused () =
  (* a trust record carrying some other command's hash never
     authorizes this command *)
  let command = marker_command "forged" in
  hook_skip_case "forged" Gate.Constraint
    (Gate.Trusted (Gate.hash_hook_command "printf harmless"))
    command true

let checks =
  [ ("pending_approvals_are_deduped_within_one_execution",
     t_pending_deduped_within_execution ());
    ("pending_approvals_do_not_dedupe_across_ports",
     t_pending_no_dedupe_across_ports ());
    ("pending_approvals_do_not_dedupe_across_environments",
     t_pending_no_dedupe_across_environments ());
    ("pending_approvals_do_not_dedupe_across_execution_or_turn",
     t_pending_no_dedupe_across_execution_or_turn ());
    ("session_approved_hosts_are_scoped_by_environment",
     t_session_approved_scoped_by_environment ());
    ("session_approved_hosts_preserve_protocol_and_port_scope",
     t_session_approved_protocol_and_port_scope ());
    ("session_denied_host_wins_over_approved_host",
     t_session_denied_wins_over_approved ());
    ("session_policy_readers_wait_for_commit_and_replace_stale_grants",
     t_commit_wait_replaces_stale_grants ());
    ("dropping_pending_owner_denies_waiters_and_preserves_replacement",
     t_dropping_owner_denies_waiters_preserves_replacement ());
    ("pending_owner_cancels_execution_only_for_denial",
     t_owner_cancels_execution_only_for_denial ());
    ("allow_once_and_allow_for_session_both_allow_network",
     t_allow_once_and_session_both_allow ());
    ("only_never_policy_disables_network_approval_flow",
     t_only_never_disables_flow ());
    ("network_approval_flow_is_limited_to_restricted_sandbox_modes",
     t_flow_limited_to_managed_profile ());
    ("active_call_preserves_triggering_command_context",
     t_active_call_preserves_context ());
    ("multiple_active_calls_are_ambiguous_even_in_the_same_environment",
     t_multiple_active_calls_ambiguous ());
    ("blocked_request_observer_logs_denial_and_sets_policy_outcome_for_owner_call",
     t_blocked_request_sets_outcome_for_owner ());
    ("blocked_request_does_not_override_recorded_approval_outcome",
     t_blocked_does_not_override_recorded_outcome ());
    ("specific_approval_outcome_replaces_earlier_blocked_request",
     t_specific_outcome_replaces_blocked ());
    ("disconnect_fallback_preserves_earlier_approval_outcome",
     t_disconnect_fallback_preserves_outcome ());
    ("latest_specific_approval_outcome_replaces_earlier_specific_outcome",
     t_latest_specific_outcome_replaces ());
    ("record_call_outcome_ignores_inactive_call",
     t_record_outcome_ignores_inactive ());
    ("record_blocked_request_ignores_ambiguous_unattributed_blocked_requests",
     t_blocked_ambiguous_ignored ());
    ("attributed_blocked_request_targets_one_of_multiple_active_calls",
     t_attributed_blocked_targets_one ());
    ("disconnect_fallback_cancels_execution_and_yields_to_explicit_denial",
     t_disconnect_cancels_yields_to_denial ());
    ("approval_denial_messages_are_bounded_for_model_context",
     t_denial_messages_bounded ());
    ("hook_trusted_same_hash_executes_marker",
     t_hook_trusted_executes ());
    ("hook_untrusted_observation_skips_visible_no_marker",
     t_hook_untrusted_observation_visible ());
    ("hook_unknown_observation_skips_visible_no_marker",
     t_hook_unknown_observation_visible ());
    ("hook_untrusted_constraint_fail_open_residual_no_marker",
     t_hook_untrusted_constraint_residual ());
    ("hook_unknown_constraint_fail_open_residual_no_marker",
     t_hook_unknown_constraint_residual ());
    ("hook_changed_hash_observation_skips_visible",
     t_hook_changed_hash_observation ());
    ("hook_changed_hash_constraint_fail_open_residual",
     t_hook_changed_hash_constraint ());
    ("hook_whitespace_edit_is_changed_hash",
     t_hook_whitespace_edit_is_changed ());
    ("hook_trust_decision_matrix_three_state",
     t_hook_decision_matrix ());
    ("hook_hash_deterministic_and_sensitive",
     t_hook_hash_deterministic_and_sensitive ());
    ("hook_trusted_constraint_executes_marker",
     t_hook_trusted_constraint_executes ());
    ("hook_forged_hash_record_refused",
     t_hook_forged_hash_record_refused ()) ]
