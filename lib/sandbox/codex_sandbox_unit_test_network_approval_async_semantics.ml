(* Sandbox unit-test seventeenth round: network-approval
   async/deferred remainder, pinned against production code,
   semantic 1:1 only; no upstream test code copied.

   Machine recount first: the round-16 residual registry left
   exactly four network_approval_tests.rs cases registered
   (execution-cancellation boundary, manual prompt wakeups,
   deferred finish, deferred registration).  This round pins
   all four by name (8 expanded cases: the first two are
   three-case matrices upstream) against the production
   Codex_network_approval_session state machine, extended with
   the manual-prompt queue (single visible prompt, permit
   return wakes one waiter, session grant closes the queue
   waking every waiter into Approved, queued executions hold
   the elicitation pause), deferred registration ownership
   (finish-once outcome reuse, attribution until the last
   clone drops, abandoned fail-closed), and the inline gate
   order (attribution, cancelled-owner denial before any
   session grant, then session cache).  Async transport
   (guardian review, user prompt futures, proxy decider) stays
   with the owning lines; wake counts and pause state are the
   observable semantics asserted upstream, modelled exactly.

   Negative interception probes resident: a late callback for
   a cancelled execution is denied even after a session grant
   is inserted; recording an execution outcome does not wake
   a queued waiter; a cancelled deferred execution with no
   recorded outcome fails closed with the abandoned message;
   hook-trust three-state gate retained (trusted executes,
   untrusted observation skips visible, changed-hash
   constraint is a recorded fail-open residual, no marker).

   lion classification: A pure-semantic (approval queue,
   deferred ownership, cancellation boundary), B mockable IO
   (hook marker files, real shell); C blocked platform
   unchanged (sandboxing launch windows tilde 1,
   windows-sandbox-rs 3).  platform_verified = false.
   ococ overlap registered only: ococ has no network approval
   service or hook trust gate. *)

let platform_verified = false

let pinned_count = 4

let expanded_cases = 8

let residual_registry =
  [ ("sandboxing launch windows tilde", 1, "blocked-platform");
    ("windows-sandbox-rs tests absent by name", 3,
     "blocked-platform");
    ( "hook engine wiring to trust gate (main and sub paths)", 1,
      "registered-residual" );
    ("sandbox -P profile wiring", 1, "registered-residual");
    ( "approved-hosts decider/remote transport", 1,
      "registered-residual" ) ]

module S = Codex_network_approval_session
module Gate = Codex_hook_trust_gate

let host_key =
  S.host_key ~environment_id:"local" ~host:"example.com"
    ~protocol:S.Http ~port:80

let https_key =
  S.host_key ~environment_id:"local" ~host:"example.com"
    ~protocol:S.Https ~port:443

let call id =
  { S.registration_id = id;
    turn_id = "active-turn";
    root_turn_id = Some "root-1";
    command = "curl http://example.com";
    environment_id = "local";
    cancelled = false }

let owner_for service key exec_id execution =
  let pkey =
    { S.host = key; turn_id = "active-turn";
      execution_id = Some exec_id }
  in
  let pending, is_owner = S.get_or_create_pending service pkey in
  (S.make_owner service pkey pending execution, pending, is_owner)

let gate service exec_id =
  S.inline_policy_gate service ~execution_id:(Some exec_id)
    ~environment_id:(Some "local") host_key

(* execution_cancellation_respects_network_approval_boundary,
   pending_review arm: outcome recorded while review pending
   denies, no grant is stored, a late callback stays denied
   even after a grant is inserted, outcome and resolved event
   are preserved exactly once, queues drain empty. *)
let t_cancellation_pending_review () =
  let svc = S.create_service () in
  let exec1 = S.register_call svc (call "execution-1") in
  let owner, pending, is_owner =
    owner_for svc host_key "execution-1" (Some exec1)
  in
  let permit = S.acquire_prompt owner in
  S.record_call_outcome svc "execution-1"
    "original execution denial";
  S.complete_owner owner S.Deny;
  let denied = pending.S.decision = Some S.Deny in
  let no_grant =
    S.session_host_decision svc host_key = S.Needs_review
  in
  S.approve_for_session svc host_key;
  denied && is_owner && permit = S.Permit_acquired && no_grant
  && gate svc "execution-1" = S.Inline_deny_not_allowed
  && S.take_call_outcome svc "execution-1"
     = Some "original execution denial"
  && S.pending_is_empty svc && S.manual_prompts_is_empty svc
  && svc.S.resolved_approval_ids
     = [ S.approval_id_for_key host_key ]

(* accepted_review arm: second execution queues behind the
   visible prompt holding the elicitation pause; the session
   grant waits for the commit permit; recording the first
   execution outcome neither wakes the queued waiter nor
   overrides the accepted review; releasing the commit allows
   the first, wakes the queued request into Allow, clears the
   pause, stores the grant, and a late callback for the
   cancelled first execution is still denied. *)
let t_cancellation_accepted_review () =
  let svc = S.create_service () in
  let exec1 = S.register_call svc (call "execution-1") in
  let exec2 = S.register_call svc (call "execution-2") in
  let owner1, pending1, _ =
    owner_for svc host_key "execution-1" (Some exec1)
  in
  let _ = S.acquire_prompt owner1 in
  let owner2, pending2, _ =
    owner_for svc host_key "execution-2" (Some exec2)
  in
  let queued = S.acquire_prompt owner2 in
  S.begin_commit svc;
  let waiting =
    S.session_host_decision svc host_key = S.Waiting_for_commit
    && S.queued_review_decision owner2 = S.Review_still_queued
  in
  S.record_call_outcome svc "execution-1"
    "original execution denial";
  let no_wake_yet =
    owner2.S.wake_count = 0 && S.elicitation_paused svc
    && pending1.S.decision = None
  in
  S.approve_for_session svc host_key;
  S.end_commit svc;
  S.complete_owner owner1 S.Allow_for_session;
  let first_allowed = pending1.S.decision = Some S.Allow_for_session in
  let queued_woken =
    owner2.S.wake_count > 0
    && S.queued_review_decision owner2 = S.Review_approved
    && S.elicitation_paused svc
  in
  S.complete_owner owner2 S.Allow_for_session;
  let _ = pending2 in
  queued = S.Queued_for_prompt && waiting && no_wake_yet
  && first_allowed && queued_woken
  && not (S.elicitation_paused svc)
  && S.session_host_decision svc host_key = S.Decided S.Allow
  && gate svc "execution-1" = S.Inline_deny_not_allowed
  && S.take_call_outcome svc "execution-1"
     = Some "original execution denial"
  && S.pending_is_empty svc && S.manual_prompts_is_empty svc

(* turn_finishes_during_review arm: turn completion releases
   the waiting approval as deny not_allowed and clears the
   elicitation pause; it never approves. *)
let t_cancellation_turn_finished () =
  let svc = S.create_service () in
  let exec1 = S.register_call svc (call "execution-1") in
  let owner, pending, _ =
    owner_for svc host_key "execution-1" (Some exec1)
  in
  let _ = S.acquire_prompt owner in
  S.finish_turn_abandon_owner owner;
  pending.S.decision = Some S.Deny
  && S.to_network_decision S.Deny = S.Deny_not_allowed
  && not (S.elicitation_paused svc)
  && S.session_host_decision svc host_key = S.Needs_review
  && S.pending_is_empty svc && S.manual_prompts_is_empty svc

(* manual_prompt_wakeups matrix: first owner holds the prompt,
   three owners queue; AllowOnce and Deny wake exactly one
   waiter (permit handoff), AllowForSession wakes all three
   (queue close). *)
let manual_wakeups decision =
  let svc = S.create_service () in
  let first, _, _ = owner_for svc https_key "first" None in
  let _ = S.acquire_prompt first in
  let waiters =
    List.map
      (fun id ->
        let owner, _, _ = owner_for svc https_key id None in
        let _ = S.acquire_prompt owner in
        owner)
      [ "second"; "third"; "fourth" ]
  in
  let all_queued =
    List.for_all (fun w -> w.S.queued) waiters
    && S.elicitation_paused svc
  in
  S.complete_owner first decision;
  let wakes =
    List.fold_left (fun acc w -> acc + w.S.wake_count) 0 waiters
  in
  (all_queued, wakes, waiters)

let t_manual_wakeups_allow_once () =
  let queued, wakes, waiters = manual_wakeups S.Allow_once in
  queued && wakes = 1
  && (List.hd waiters).S.prompt_permit
  && not (List.hd waiters).S.queue_closed_approved

let t_manual_wakeups_deny () =
  let queued, wakes, waiters = manual_wakeups S.Deny in
  queued && wakes = 1 && (List.hd waiters).S.prompt_permit

let t_manual_wakeups_allow_for_session () =
  let queued, wakes, waiters =
    manual_wakeups S.Allow_for_session
  in
  queued && wakes = 3
  && List.for_all
       (fun w -> w.S.queue_closed_approved && not w.S.queued)
       waiters

(* deferred_finish_reuses_denial_result_after_first_consumer:
   the first finish consumes the recorded denial, dropping
   that clone does not lose it, the second consumer reuses
   the identical denial. *)
let t_deferred_finish_reuses_denial () =
  let svc = S.create_service () in
  let deferred =
    S.register_deferred svc (call "registration-1")
  in
  S.record_call_outcome svc "registration-1" "network denied";
  let first = S.finish_deferred deferred in
  let observer = S.clone_deferred deferred in
  S.drop_deferred deferred;
  let second = S.finish_deferred observer in
  first = Error "network denied" && second = first
  && S.deferred_is_cancelled observer

(* deferred_registration_keeps_attribution_until_last_owner_drops:
   dropping one clone keeps the call attributable for an
   unattributed blocked request; dropping the last clone
   removes attribution and the recorded outcome. *)
let t_deferred_registration_last_drop () =
  let svc = S.create_service () in
  let deferred =
    S.register_deferred svc (call "registration-1")
  in
  let observer = S.clone_deferred deferred in
  S.drop_deferred deferred;
  S.record_blocked_request svc ~execution_id:None
    "Network access to \"example.com\" was blocked: domain is \
     not on the allowlist for the current sandbox mode.";
  let still_attributed = S.deferred_is_cancelled observer in
  S.drop_deferred observer;
  still_attributed
  && S.resolve_active_call_attribution svc = S.No_call
  && S.take_call_outcome svc "registration-1" = None

(* Negative probe: a cancelled deferred execution with no
   recorded outcome fails closed with the abandoned message,
   never Ok. *)
let t_deferred_abandoned_fail_closed () =
  let svc = S.create_service () in
  let exec = call "registration-9" in
  let deferred = S.register_deferred svc exec in
  exec.S.cancelled <- true;
  S.finish_deferred deferred = Error S.abandoned_message

(* Hook-trust three-state retained with real shell markers. *)
let hook_dir =
  Filename.concat (Filename.get_temp_dir_name ())
    (Printf.sprintf "occx-hook-ut17-%d" (Unix.getpid ()))

let () =
  (try Unix.mkdir hook_dir 0o755 with Unix.Unix_error _ -> ())

let marker_command name =
  Printf.sprintf "printf ok > %s"
    (Filename.quote (Filename.concat hook_dir name))

let marker_exists name =
  Sys.file_exists (Filename.concat hook_dir name)

let contains haystack needle =
  let n = String.length needle and h = String.length haystack in
  let rec go i =
    i + n <= h && (String.sub haystack i n = needle || go (i + 1))
  in
  n = 0 || go 0

let t_hook_three_state () =
  let trusted_cmd = marker_command "ut17-trusted" in
  let trusted_ok =
    match
      Gate.run_hook ~kind:Gate.Observation
        ~recorded:(Gate.Trusted (Gate.hash_hook_command trusted_cmd))
        ~command:trusted_cmd
    with
    | Gate.Executed (Unix.WEXITED 0) -> marker_exists "ut17-trusted"
    | _ -> false
  in
  let untrusted_cmd = marker_command "ut17-untrusted" in
  let untrusted_ok =
    match
      Gate.run_hook ~kind:Gate.Observation ~recorded:Gate.Untrusted
        ~command:untrusted_cmd
    with
    | Gate.Skipped_visible notice ->
        (not (marker_exists "ut17-untrusted"))
        && contains notice (Gate.hash_hook_command untrusted_cmd)
    | _ -> false
  in
  let changed_cmd = marker_command "ut17-changed" ^ " # edited" in
  let changed_ok =
    match
      Gate.run_hook ~kind:Gate.Constraint
        ~recorded:
          (Gate.Trusted
             (Gate.hash_hook_command (marker_command "ut17-changed")))
        ~command:changed_cmd
    with
    | Gate.Skipped_fail_open_residual entry ->
        (not (marker_exists "ut17-changed"))
        && contains entry "fail-open residual"
    | _ -> false
  in
  trusted_ok && untrusted_ok && changed_ok

let checks =
  [ ( "execution_cancellation_respects_network_approval_boundary_pending_review",
      t_cancellation_pending_review () );
    ( "execution_cancellation_respects_network_approval_boundary_accepted_review",
      t_cancellation_accepted_review () );
    ( "execution_cancellation_respects_network_approval_boundary_turn_finished",
      t_cancellation_turn_finished () );
    ("manual_prompt_wakeups_approve_once_wakes_one_waiter",
     t_manual_wakeups_allow_once ());
    ("manual_prompt_wakeups_denial_wakes_one_waiter",
     t_manual_wakeups_deny ());
    ("manual_prompt_wakeups_session_grant_wakes_all_waiters",
     t_manual_wakeups_allow_for_session ());
    ("deferred_finish_reuses_denial_result_after_first_consumer",
     t_deferred_finish_reuses_denial ());
    ( "deferred_registration_keeps_attribution_until_last_owner_drops",
      t_deferred_registration_last_drop () );
    ("deferred_abandoned_execution_fails_closed",
     t_deferred_abandoned_fail_closed ());
    ("hook_trust_three_state_retained", t_hook_three_state ()) ]
