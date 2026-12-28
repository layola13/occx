(* Upstream unit-test surface, tenth round (tools line):
   core/src/tools/network_approval_tests.rs, 26 of 28 named
   cases truly run semantic 1:1 against the production bodies
   in codex_approval_policy_objects.ml (network_approval.rs +
   network_policy_decision.rs denied message + events.rs
   rejection truncation).  Lion classification per cluster is
   registered in DIFFERENTIAL_SCAN_VERDICTS.md; the two
   blocked cases (execution_cancellation_respects_network_
   approval_boundary, 3 test_cases, and manual_prompt_wakeups,
   3 test_cases) need a live Session, event channels and the
   prompt-queue wakers, and stay frozen there, never
   fake-pinned.  Assertions are upstream-verbatim; a failure
   means the production body deviates, not the assertion.
   Async upstream tests run against the synchronous state
   machine with injected cancellation tokens and log sink
   (mock IO seams); wait_for_decision reads the published
   OnceLock decision. *)

module A = Codex_tools.Codex_approval_policy_objects
module Truncation = Codex_tools.Codex_truncation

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

let host_key ~environment_id ~host ~protocol ~port =
  A.host_key ~environment_id ~host ~protocol ~port

let default_trigger registration_id =
  {
    A.trigger_call_id = registration_id;
    trigger_tool_name = "exec_command";
    trigger_command = [ "curl"; "https://example.com" ];
    trigger_cwd = "/tmp";
    trigger_sandbox_permissions = "UseDefault";
    trigger_additional_permissions = None;
    trigger_justification = None;
    trigger_tty = None;
  }

(* register_call_with_default_shell_trigger *)
let register_default service registration_id =
  let cancellation_token = A.create_cancellation_token () in
  let call =
    {
      A.registration_id;
      turn_id = "turn-1";
      root_turn_id = None;
      trigger = default_trigger registration_id;
      call_tool_name = A.plain_tool_name "exec_command";
      command = "curl https://example.com";
      call_environment_id = "local";
      call_cancellation_token = cancellation_token;
    }
  in
  ignore (A.register_active_call service call);
  (A.create_network_registration registration_id, cancellation_token)

let denied_blocked_request host =
  {
    A.blocked_host = host;
    blocked_reason = "not_allowed";
    blocked_client = None;
    blocked_method = None;
    blocked_mode = None;
    blocked_protocol = "http";
    blocked_decision = Some "deny";
    blocked_source = Some "decider";
    blocked_port = Some 80;
    blocked_execution_id = None;
  }

let denied_blocked_request_for_execution host execution_id =
  {
    (denied_blocked_request host) with
    A.blocked_execution_id = Some execution_id;
  }

let blocked_message =
  "Network access to \"example.com\" was blocked: domain is not on the \
   allowlist for the current sandbox mode."

let outcome_is_rejected outcome expected =
  match A.network_approval_outcome_to_result outcome with
  | Error (A.Rejected message) -> message = expected
  | _ -> false

(* ============ pending approval dedupe (4) ============ *)

let () =
  check "upstream pending_approvals_are_deduped_within_one_execution"
    (let service = A.create_network_approval_service () in
     let host =
       host_key ~environment_id:"local" ~host:"example.com" ~protocol:A.Http
         ~port:443
     in
     let first, first_is_owner =
       A.get_or_create_pending_approval service ~host ~turn_id:"turn-1"
         ~execution_id:(Some "execution-1")
     in
     let second, second_is_owner =
       A.get_or_create_pending_approval service ~host ~turn_id:"turn-1"
         ~execution_id:(Some "execution-1")
     in
     first_is_owner && (not second_is_owner) && first == second);
  check "upstream pending_approvals_do_not_dedupe_across_ports"
    (let service = A.create_network_approval_service () in
     let first_host =
       host_key ~environment_id:"local" ~host:"example.com" ~protocol:A.Https
         ~port:443
     in
     let second_host = { first_host with A.port = 8443 } in
     let first, first_is_owner =
       A.get_or_create_pending_approval service ~host:first_host
         ~turn_id:"turn-1" ~execution_id:(Some "execution-1")
     in
     let second, second_is_owner =
       A.get_or_create_pending_approval service ~host:second_host
         ~turn_id:"turn-1" ~execution_id:(Some "execution-1")
     in
     first_is_owner && second_is_owner && first != second);
  check "upstream pending_approvals_do_not_dedupe_across_environments"
    (let service = A.create_network_approval_service () in
     let first_host =
       host_key ~environment_id:"local" ~host:"example.com" ~protocol:A.Https
         ~port:443
     in
     let second_host = { first_host with A.environment_id = "remote" } in
     let first, first_is_owner =
       A.get_or_create_pending_approval service ~host:first_host
         ~turn_id:"turn-1" ~execution_id:(Some "execution-1")
     in
     let second, second_is_owner =
       A.get_or_create_pending_approval service ~host:second_host
         ~turn_id:"turn-1" ~execution_id:(Some "execution-1")
     in
     first_is_owner && second_is_owner && first != second);
  check "upstream pending_approvals_do_not_dedupe_across_execution_or_turn"
    (let service = A.create_network_approval_service () in
     let host =
       host_key ~environment_id:"remote" ~host:"example.com" ~protocol:A.Https
         ~port:443
     in
     let first, first_is_owner =
       A.get_or_create_pending_approval service ~host ~turn_id:"turn-1"
         ~execution_id:(Some "execution-1")
     in
     let second, second_is_owner =
       A.get_or_create_pending_approval service ~host ~turn_id:"turn-1"
         ~execution_id:(Some "execution-2")
     in
     let third, third_is_owner =
       A.get_or_create_pending_approval service ~host ~turn_id:"turn-2"
         ~execution_id:(Some "execution-1")
     in
     first_is_owner && second_is_owner && third_is_owner && first != second
     && first != third)

(* ============ session approved hosts (3) ============ *)

let () =
  check "upstream session_approved_hosts_are_scoped_by_environment"
    (let service = A.create_network_approval_service () in
     let local_key =
       host_key ~environment_id:"local" ~host:"example.com" ~protocol:A.Https
         ~port:443
     in
     let remote_key = { local_key with A.environment_id = "remote" } in
     A.can_discard_session_policy service
     &&
     (service.A.session_approved_hosts <- [ A.host_key_string local_key ];
      (not (A.can_discard_session_policy service))
      && (not
            (List.mem (A.host_key_string remote_key)
               service.A.session_approved_hosts))
      &&
      (service.A.session_approved_hosts <- [];
       service.A.session_denied_hosts <- [ A.host_key_string remote_key ];
       not (A.can_discard_session_policy service))));
  check "upstream session_approved_hosts_preserve_protocol_and_port_scope"
    (let source = A.create_network_approval_service () in
     let keys =
       [
         host_key ~environment_id:"local" ~host:"example.com"
           ~protocol:A.Https ~port:443;
         host_key ~environment_id:"local" ~host:"example.com"
           ~protocol:A.Https ~port:8443;
         host_key ~environment_id:"local" ~host:"example.com" ~protocol:A.Http
           ~port:80;
       ]
     in
     source.A.session_approved_hosts <- List.map A.host_key_string keys;
     let seeded = A.create_network_approval_service () in
     A.sync_session_approved_hosts_to ~from:source ~into:seeded;
     let copied = List.sort compare seeded.A.session_approved_hosts in
     let expected =
       List.sort compare
         (List.map A.host_key_string
            [
              host_key ~environment_id:"local" ~host:"example.com"
                ~protocol:A.Http ~port:80;
              host_key ~environment_id:"local" ~host:"example.com"
                ~protocol:A.Https ~port:443;
              host_key ~environment_id:"local" ~host:"example.com"
                ~protocol:A.Https ~port:8443;
            ])
     in
     copied = expected);
  check
    "upstream session_policy_readers_wait_for_commit_and_replace_stale_grants"
    (let source = A.create_network_approval_service () in
     let key =
       host_key ~environment_id:"local" ~host:"source.example.com"
         ~protocol:A.Https ~port:443
     in
     let target = A.create_network_approval_service () in
     let stale =
       host_key ~environment_id:"local" ~host:"stale.example.com"
         ~protocol:A.Https ~port:8443
     in
     target.A.session_approved_hosts <- [ A.host_key_string stale ];
     (* hold the commit permit: readers wait, policy is not
        discardable, and the sync does not land early *)
     A.try_acquire_session_policy_commit source
     && (not (A.can_discard_session_policy source))
     && A.session_host_decision_result source key = A.Commit_pending
     && (not (A.sync_session_approved_hosts_to_result ~from:source ~into:target))
     && target.A.session_approved_hosts = [ A.host_key_string stale ]
     &&
     (source.A.session_approved_hosts <- [ A.host_key_string key ];
      A.release_session_policy_commit source;
      A.session_host_decision source key = Some A.Net_allow
      && A.sync_session_approved_hosts_to_result ~from:source ~into:target
      && target.A.session_approved_hosts = [ A.host_key_string key ]))

(* ============ pending owner drop / complete (2) ============ *)

let () =
  check "upstream dropping_pending_owner_denies_waiters_and_preserves_replacement"
    (let service = A.create_network_approval_service () in
     let registration, execution_cancellation =
       register_default service "execution-1"
     in
     let deferred =
       A.create_deferred_network_approval ~registration
         ~cancellation_token:execution_cancellation
     in
     let host =
       host_key ~environment_id:"remote" ~host:"example.com" ~protocol:A.Https
         ~port:443
     in
     let pending, is_owner =
       A.get_or_create_pending_approval service ~host ~turn_id:"turn-1"
         ~execution_id:(Some "execution-1")
     in
     is_owner
     &&
     let owner =
       A.create_pending_owner service ~host ~turn_id:"turn-1"
         ~execution_id:(Some "execution-1") ~pending
         ~execution_cancellation:(Some execution_cancellation)
     in
     (* two coalesced waiters, still undecided before the drop *)
     pending.A.decided = None
     &&
     (A.drop_pending_owner_record owner;
      (* waiters fail closed, execution is cancelled, and the
         deferred finish rejects with the abandoned message *)
      pending.A.decided = Some A.Deny
      && A.token_is_cancelled execution_cancellation
      &&
      (match A.finish_deferred_network_approval service deferred with
      | Error (A.Rejected message) ->
          message = A.abandoned_network_approval_message
      | _ -> false)
      &&
      let replacement, is_owner =
        A.get_or_create_pending_approval service ~host ~turn_id:"turn-1"
          ~execution_id:(Some "execution-1")
      in
      is_owner && replacement != pending
      &&
      let replacement_owner =
        A.create_pending_owner service ~host ~turn_id:"turn-1"
          ~execution_id:(Some "execution-1") ~pending:replacement
          ~execution_cancellation:None
      in
      (* a stale owner dropping must deny only its own
         generation, never delete the replacement *)
      let stale = A.create_pending_host_approval () in
      A.drop_pending_owner_record
        (A.create_pending_owner service ~host ~turn_id:"turn-1"
           ~execution_id:(Some "execution-1") ~pending:stale
           ~execution_cancellation:None);
      stale.A.decided = Some A.Deny
      &&
      let current, is_owner =
        A.get_or_create_pending_approval service ~host ~turn_id:"turn-1"
          ~execution_id:(Some "execution-1")
      in
      (not is_owner) && current == replacement
      &&
      (A.complete_pending_owner replacement_owner A.Allow_once;
       replacement.A.decided = Some A.Allow_once)));
  check "upstream pending_owner_cancels_execution_only_for_denial"
    (let service = A.create_network_approval_service () in
     let host =
       host_key ~environment_id:"remote" ~host:"example.com" ~protocol:A.Https
         ~port:443
     in
     let pending, is_owner =
       A.get_or_create_pending_approval service ~host ~turn_id:"turn-1"
         ~execution_id:(Some "execution-1")
     in
     is_owner
     &&
     let execution_cancellation = A.create_cancellation_token () in
     let owner =
       A.create_pending_owner service ~host ~turn_id:"turn-1"
         ~execution_id:(Some "execution-1") ~pending
         ~execution_cancellation:(Some execution_cancellation)
     in
     A.set_decision_on_drop owner A.Allow_for_session;
     A.drop_pending_owner_record owner;
     (not (A.token_is_cancelled execution_cancellation))
     && pending.A.decided = Some A.Allow_for_session
     &&
     let pending, is_owner =
       A.get_or_create_pending_approval service ~host ~turn_id:"turn-1"
         ~execution_id:(Some "execution-1")
     in
     is_owner
     &&
     let execution_cancellation = A.create_cancellation_token () in
     A.complete_pending_owner
       (A.create_pending_owner service ~host ~turn_id:"turn-1"
          ~execution_id:(Some "execution-1") ~pending
          ~execution_cancellation:(Some execution_cancellation))
       A.Deny;
     A.token_is_cancelled execution_cancellation
     && pending.A.decided = Some A.Deny)

(* ============ flow gates (3) ============ *)

let () =
  check "upstream allow_once_and_allow_for_session_both_allow_network"
    (A.pending_decision_to_network A.Allow_once = A.Net_allow
    && A.pending_decision_to_network A.Allow_for_session = A.Net_allow);
  check "upstream only_never_policy_disables_network_approval_flow"
    ((not (A.allows_network_approval_flow A.Ask_never))
    && A.allows_network_approval_flow A.Ask_on_request
    && A.allows_network_approval_flow A.Ask_unless_trusted);
  check "upstream network_approval_flow_is_limited_to_restricted_sandbox_modes"
    (A.permission_profile_allows_network_approval_flow `Managed
    && (not (A.permission_profile_allows_network_approval_flow `Disabled))
    && not (A.permission_profile_allows_network_approval_flow `External))

(* ============ active call attribution (2) ============ *)

let () =
  check "upstream active_call_preserves_triggering_command_context"
    (let service = A.create_network_approval_service () in
     let tool_name = A.namespaced_tool_name "mcp__example" "exec_command" in
     let expected =
       {
         A.trigger_call_id = "call-1";
         trigger_tool_name = A.tool_name_to_string tool_name;
         trigger_command = [ "curl"; "https://example.com" ];
         trigger_cwd = "file:///C:/repo";
         trigger_sandbox_permissions = "UseDefault";
         trigger_additional_permissions = None;
         trigger_justification = Some "fetch release metadata";
         trigger_tty = None;
       }
     in
     let call =
       {
         A.registration_id = "registration-1";
         turn_id = "turn-1";
         root_turn_id = Some "issuing-root";
         trigger = expected;
         call_tool_name = tool_name;
         command = "curl https://example.com";
         call_environment_id = "remote";
         call_cancellation_token = A.create_cancellation_token ();
       }
     in
     ignore (A.register_active_call service call);
     match
       A.resolve_request_attribution service
         ~execution_id:(Some "registration-1") ~environment_id:(Some "remote")
     with
     | Some attributed ->
         attributed.A.reviewed_action_root_turn_id = Some "issuing-root"
         &&
         (match attributed.A.owner_call with
         | Some owner ->
             owner.A.trigger = expected && owner.A.call_tool_name = tool_name
             && owner.A.command = "curl https://example.com"
             && owner.A.call_environment_id = "remote"
         | None -> false)
         &&
         (match
            A.resolve_request_attribution service ~execution_id:None
              ~environment_id:(Some "remote")
          with
         | Some untagged ->
             untagged.A.owner_call <> None
             && untagged.A.reviewed_action_root_turn_id = None
         | None -> false)
     | None -> false);
  check "upstream multiple_active_calls_are_ambiguous_even_in_the_same_environment"
    (let service = A.create_network_approval_service () in
     ignore (register_default service "registration-1");
     ignore (register_default service "registration-2");
     match A.resolve_active_call_attribution service with
     | A.Attribution_ambiguous -> true
     | A.Attribution_none | A.Attribution_single _ -> false)

(* ============ blocked request outcomes (9) ============ *)

let () =
  check
    "upstream blocked_request_observer_logs_denial_and_sets_policy_outcome_for_owner_call"
    (let service = A.create_network_approval_service () in
     let _registration, cancellation_token =
       register_default service "registration-1"
     in
     let logs = ref [] in
     let observer =
       A.build_blocked_request_observer service ~log:(fun line ->
           logs := line :: !logs)
     in
     let blocked =
       {
         (denied_blocked_request "example.com") with
         A.blocked_client = Some "curl";
         blocked_method = Some "GET";
         blocked_mode = Some "Limited";
       }
     in
     observer blocked;
     List.exists
       (fun line ->
         contains line
           "recorded sandbox violation: resource=network \
            backend=managed_network_proxy protocol=http host=example.com \
            port=Some(80) reason=not_allowed method=Some(\"GET\") \
            mode=Some(Limited) client=Some(\"curl\") \
            decision=Some(\"deny\") source=Some(\"decider\")")
       !logs
     && A.token_is_cancelled cancellation_token
     && A.take_call_outcome service "registration-1" = Some blocked_message);
  check "upstream blocked_request_does_not_override_recorded_approval_outcome"
    (let service = A.create_network_approval_service () in
     ignore (register_default service "registration-1");
     let rejection = "approval client unavailable" in
     A.record_call_outcome service ~registration_id:"registration-1"
       ~outcome:rejection;
     A.record_blocked_request service (denied_blocked_request "example.com");
     outcome_is_rejected
       (A.take_call_outcome service "registration-1")
       rejection);
  check "upstream specific_approval_outcome_replaces_earlier_blocked_request"
    (let service = A.create_network_approval_service () in
     ignore (register_default service "registration-1");
     let rejection = "specific approval rejection" in
     A.record_blocked_request service (denied_blocked_request "example.com");
     A.record_call_outcome service ~registration_id:"registration-1"
       ~outcome:rejection;
     outcome_is_rejected
       (A.take_call_outcome service "registration-1")
       rejection);
  check "upstream disconnect_fallback_preserves_earlier_approval_outcome"
    (let service = A.create_network_approval_service () in
     let _registration, cancellation =
       register_default service "registration-1"
     in
     let denial = "approval client unavailable" in
     A.record_call_outcome service ~registration_id:"registration-1"
       ~outcome:denial;
     A.record_call_outcome_if_absent service ~registration_id:"registration-1"
       ~outcome:"network disconnected";
     A.token_is_cancelled cancellation
     && A.take_call_outcome service "registration-1" = Some denial);
  check
    "upstream disconnect_fallback_cancels_execution_and_yields_to_explicit_denial"
    (let service = A.create_network_approval_service () in
     let _registration, cancellation =
       register_default service "registration-1"
     in
     let disconnect = "network disconnected" in
     let denial = "explicit approval denial" in
     A.record_call_outcome_if_absent service ~registration_id:"registration-1"
       ~outcome:disconnect;
     A.token_is_cancelled cancellation
     && A.take_call_outcome service "registration-1" = Some disconnect
     &&
     (A.record_call_outcome_if_absent service ~registration_id:"registration-1"
        ~outcome:disconnect;
      A.record_call_outcome service ~registration_id:"registration-1"
        ~outcome:denial;
      A.take_call_outcome service "registration-1" = Some denial));
  check "upstream latest_specific_approval_outcome_replaces_earlier_specific_outcome"
    (let service = A.create_network_approval_service () in
     ignore (register_default service "registration-1");
     A.record_call_outcome service ~registration_id:"registration-1"
       ~outcome:"earlier approval rejection";
     A.record_call_outcome service ~registration_id:"registration-1"
       ~outcome:"latest approval rejection";
     outcome_is_rejected
       (A.take_call_outcome service "registration-1")
       "latest approval rejection");
  check "upstream record_call_outcome_ignores_inactive_call"
    (let service = A.create_network_approval_service () in
     let registration, cancellation_token =
       register_default service "registration-1"
     in
     A.drop_network_registration service registration;
     A.record_call_outcome service ~registration_id:"registration-1"
       ~outcome:"network denied";
     (not (A.token_is_cancelled cancellation_token))
     && A.take_call_outcome service "registration-1" = None);
  check
    "upstream record_blocked_request_ignores_ambiguous_unattributed_blocked_requests"
    (let service = A.create_network_approval_service () in
     ignore (register_default service "registration-1");
     ignore (register_default service "registration-2");
     A.record_blocked_request service (denied_blocked_request "example.com");
     A.take_call_outcome service "registration-1" = None
     && A.take_call_outcome service "registration-2" = None);
  check "upstream attributed_blocked_request_targets_one_of_multiple_active_calls"
    (let service = A.create_network_approval_service () in
     let _first_registration, first = register_default service "registration-1" in
     let _second_registration, second =
       register_default service "registration-2"
     in
     A.record_blocked_request service
       (denied_blocked_request_for_execution "example.com" "registration-2");
     (not (A.token_is_cancelled first))
     && A.token_is_cancelled second
     && A.take_call_outcome service "registration-1" = None
     && A.take_call_outcome service "registration-2" = Some blocked_message)

(* ============ denial bound + deferred finish (3) ============ *)

let () =
  check "upstream approval_denial_messages_are_bounded_for_model_context"
    (let rejection = String.make 40_000 'x' in
     match A.network_approval_outcome_to_result (Some rejection) with
     | Error (A.Rejected message) ->
         Truncation.approx_token_count message < 1_000
         && contains message "tokens truncated"
     | _ -> false);
  check "upstream deferred_finish_reuses_denial_result_after_first_consumer"
    (let service = A.create_network_approval_service () in
     let registration, cancellation_token =
       register_default service "registration-1"
     in
     let deferred =
       A.create_deferred_network_approval ~registration
         ~cancellation_token
     in
     A.record_call_outcome service ~registration_id:"registration-1"
       ~outcome:"network denied";
     let first = A.finish_deferred_network_approval service deferred in
     let observer = A.clone_deferred_network_approval deferred in
     A.drop_deferred_network_approval service deferred;
     let second = A.finish_deferred_network_approval service observer in
     (match first with
     | Error (A.Rejected message) -> message = "network denied"
     | _ -> false)
     &&
     match second with
     | Error (A.Rejected message) -> message = "network denied"
     | _ -> false);
  check "upstream deferred_registration_keeps_attribution_until_last_owner_drops"
    (let service = A.create_network_approval_service () in
     let registration, cancellation_token =
       register_default service "registration-1"
     in
     let deferred =
       A.create_deferred_network_approval ~registration
         ~cancellation_token
     in
     let observer = A.clone_deferred_network_approval deferred in
     A.drop_deferred_network_approval service deferred;
     A.record_blocked_request service (denied_blocked_request "example.com");
     (* the remaining owner still receives denials *)
     A.token_is_cancelled cancellation_token
     &&
     (A.drop_deferred_network_approval service observer;
      A.resolve_single_active_call service = None
      && A.take_call_outcome service "registration-1" = None))

(* ============ resident negative probes ============ *)

let () =
  check "negative probe session denial overrides fresh session approval"
    (let service = A.create_network_approval_service () in
     let host =
       host_key ~environment_id:"local" ~host:"example.com" ~protocol:A.Https
         ~port:443
     in
     service.A.session_denied_hosts <- [ A.host_key_string host ];
     A.commit_approved_decision service host A.Approved_for_session = A.Deny
     && A.commit_approved_decision service host A.Approved_once = A.Deny
     && service.A.session_approved_hosts = []
     && A.session_host_decision service host
        = Some (A.Net_deny "not_allowed"));
  check "negative probe amendment deny clears grant and allow clears denial"
    (let service = A.create_network_approval_service () in
     let host =
       host_key ~environment_id:"local" ~host:"example.com" ~protocol:A.Https
         ~port:443
     in
     A.commit_network_policy_amendment service host ~allow:true
     = A.Allow_for_session
     && A.session_host_decision service host = Some A.Net_allow
     && A.commit_network_policy_amendment service host ~allow:false = A.Deny
     && service.A.session_approved_hosts = []
     && A.session_host_decision service host
        = Some (A.Net_deny "not_allowed")
     && A.commit_network_policy_amendment service host ~allow:true
        = A.Allow_for_session
     && service.A.session_denied_hosts = []);
  check "negative probe non-deny blocked request records no outcome"
    (let service = A.create_network_approval_service () in
     let _registration, cancellation =
       register_default service "registration-1"
     in
     A.record_blocked_request service
       { (denied_blocked_request "example.com") with A.blocked_decision = Some "ask" };
     A.record_blocked_request service
       { (denied_blocked_request "example.com") with A.blocked_decision = None };
     (not (A.token_is_cancelled cancellation))
     && A.take_call_outcome service "registration-1" = None
     && A.denied_network_policy_message
          { (denied_blocked_request "  ") with A.blocked_host = "  " }
        = Some "Network access was blocked by policy.");
  check "negative probe blocked denial never guesses an owner"
    (let service = A.create_network_approval_service () in
     (* zero active calls: untagged denial is dropped *)
     A.record_blocked_request service (denied_blocked_request "example.com");
     let _registration, cancellation =
       register_default service "registration-1"
     in
     (* unknown execution tag: the one active call is not blamed *)
     A.record_blocked_request service
       (denied_blocked_request_for_execution "example.com" "registration-9");
     (not (A.token_is_cancelled cancellation))
     && A.take_call_outcome service "registration-1" = None
     (* environment mismatch on a tagged request: no attribution *)
     && A.resolve_request_attribution service
          ~execution_id:(Some "registration-1")
          ~environment_id:(Some "remote")
        = None);
  check "negative probe published denial cannot be flipped to allow"
    (let pending = A.create_pending_host_approval () in
     A.pending_set_decision pending A.Deny
     && (not (A.pending_set_decision pending A.Allow_for_session))
     && pending.A.decided = Some A.Deny
     && A.pending_decision_to_network A.Deny = A.Net_deny "not_allowed");
  check "negative probe host key case-folds for dedupe"
    (let service = A.create_network_approval_service () in
     let upper =
       A.host_key_from_request ~environment_id:"local" ~host:"EXAMPLE.com"
         ~protocol:A.Https ~port:443
     in
     let lower =
       host_key ~environment_id:"local" ~host:"example.com" ~protocol:A.Https
         ~port:443
     in
     let first, first_is_owner =
       A.get_or_create_pending_approval service ~host:upper ~turn_id:"turn-1"
         ~execution_id:(Some "execution-1")
     in
     let second, second_is_owner =
       A.get_or_create_pending_approval service ~host:lower ~turn_id:"turn-1"
         ~execution_id:(Some "execution-1")
     in
     first_is_owner && (not second_is_owner) && first == second);
  check "negative probe begin gate registers nothing when flow is off"
    (let service = A.create_network_approval_service () in
     A.begin_network_approval service ~has_proxy:true ~policy:A.Ask_never
       ~profile:`Managed ~registration_id:"r1" ~execution_id:None
     = A.No_network_approval_flow
     && A.begin_network_approval service ~has_proxy:false
          ~policy:A.Ask_on_request ~profile:`Managed ~registration_id:"r2"
          ~execution_id:None
        = A.No_network_approval_flow
     && A.begin_network_approval service ~has_proxy:true
          ~policy:A.Ask_on_request ~profile:`External ~registration_id:"r3"
          ~execution_id:None
        = A.No_network_approval_flow
     && service.A.active_calls = [])

let () =
  Printf.printf "%d/%d\n%!" (!total - !failures) !total;
  if !failures > 0 then exit 1
