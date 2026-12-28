(* Session approved-hosts network approval service semantics
   (sandbox line, unit-test round 16).

   Transcription of the decision/state core of upstream
   core/src/tools/network_approval.rs (NetworkApprovalService):
   host approval keys scoped by environment/protocol/port with
   ASCII-lowercased host, session approved/denied host caches
   (denied wins over approved -- an approved host never overrides
   a session denial), pending-approval dedupe within one
   execution, owner-drop fail-closed for coalesced waiters while
   preserving a newer replacement generation, active-call
   attribution (ambiguous calls are never guessed), call-outcome
   precedence (explicit approval outcomes replace generic
   blocked-request fallbacks; fallbacks never replace an earlier
   outcome), and the approval-flow gates (AskForApproval::Never
   disables the flow; only a Managed permission profile allows
   it).  Async transport (guardian review, user prompt, proxy
   decider) stays with the owning lines; this module is the
   synchronous state machine those transports drive, with the
   commit permit modelled explicitly so readers observe
   wait-for-commit instead of a stale grant.

   ococ overlap registered only: ococ has no network approval
   service.  platform_verified = false. *)

let platform_verified = false

let reason_not_allowed = "not_allowed"

let abandoned_message =
  "network approval was cancelled before a decision was returned"

type protocol = Http | Https | Socks5_tcp | Socks5_udp

let protocol_label = function
  | Http -> "http"
  | Https -> "https"
  | Socks5_tcp -> "socks5-tcp"
  | Socks5_udp -> "socks5-udp"

type host_key = {
  environment_id : string;
  host : string;
  protocol : string;
  port : int;
}

(* HostApprovalKey::from_request: host ASCII-lowercased, protocol
   stored as its key label; environment and port scope the key. *)
let host_key ~environment_id ~host ~protocol ~port =
  { environment_id;
    host = String.lowercase_ascii host;
    protocol = protocol_label protocol;
    port }

let approval_id_for_key key =
  Printf.sprintf "network#%s#%s#%s#%d" key.environment_id
    key.protocol key.host key.port

let format_network_target key =
  Printf.sprintf "%s://%s:%d" key.protocol key.host key.port

type pending_decision = Allow_once | Allow_for_session | Deny

type network_decision = Allow | Deny_not_allowed

let to_network_decision = function
  | Allow_once | Allow_for_session -> Allow
  | Deny -> Deny_not_allowed

(* allows_network_approval_flow: only Never disables. *)
type ask_for_approval = Unless_trusted | On_failure | On_request | Never

let allows_network_approval_flow policy = policy <> Never

(* permission_profile_allows_network_approval_flow: Managed only. *)
type permission_profile_kind = Managed | Disabled | External

let permission_profile_allows_flow = function
  | Managed -> true
  | Disabled | External -> false

type pending_key = {
  host : host_key;
  turn_id : string;
  execution_id : string option;
}

(* One pending generation.  Identity matters: dropping a stale
   owner must not delete a newer same-key generation. *)
type pending = {
  generation : int;
  mutable decision : pending_decision option;
}

type active_call = {
  registration_id : string;
  turn_id : string;
  root_turn_id : string option;
  command : string;
  environment_id : string;
  mutable cancelled : bool;
}

(* Manual prompt queue (review_user_prompt): one visible prompt
   per host key; queued executions hold an elicitation pause
   until their review finishes.  Returning the permit wakes one
   waiter; a session grant closes the queue and wakes every
   waiter, whose acquire then fails into Approved. *)
type prompt_queue = {
  mutable permits : int;
  mutable closed : bool;
  mutable holders : int;
  mutable waiters : pending_owner list;
}

and service = {
  mutable approved_hosts : host_key list;
  mutable denied_hosts : host_key list;
  mutable pending_approvals : (pending_key * pending) list;
  mutable active_calls : active_call list;
  mutable call_outcomes : (string * string) list;
  mutable commit_held : bool;
  mutable next_generation : int;
  mutable manual_prompts : (host_key * prompt_queue) list;
  mutable elicitation_holds : int;
  mutable resolved_approval_ids : string list;
}

and pending_owner = {
  service : service;
  key : pending_key;
  pending : pending;
  execution : active_call option;
  mutable decision_on_drop : pending_decision;
  mutable completed : bool;
  mutable prompt_permit : bool;
  mutable queued : bool;
  mutable queue_closed_approved : bool;
  mutable elicitation_hold : bool;
  mutable wake_count : int;
}

let create_service () =
  { approved_hosts = [];
    denied_hosts = [];
    pending_approvals = [];
    active_calls = [];
    call_outcomes = [];
    commit_held = false;
    next_generation = 0;
    manual_prompts = [];
    elicitation_holds = 0;
    resolved_approval_ids = [] }

let mem_key key keys = List.exists (fun k -> k = key) keys

let approve_for_session service key =
  if not (mem_key key service.approved_hosts) then
    service.approved_hosts <- key :: service.approved_hosts

let deny_for_session service key =
  if not (mem_key key service.denied_hosts) then
    service.denied_hosts <- key :: service.denied_hosts

(* session_host_decision: readers wait for an in-flight commit
   (modelled as [Waiting_for_commit], never a stale read); a
   session denial wins over a session approval for the same key;
   no record means the request still needs review. *)
type session_decision =
  | Waiting_for_commit
  | Decided of network_decision
  | Needs_review

let session_host_decision service key =
  if service.commit_held then Waiting_for_commit
  else if mem_key key service.denied_hosts then Decided Deny_not_allowed
  else if mem_key key service.approved_hosts then Decided Allow
  else Needs_review

let begin_commit service = service.commit_held <- true
let end_commit service = service.commit_held <- false

(* can_discard_session_policy: a held commit or any recorded host
   decision (approved or denied) blocks idle eviction. *)
let can_discard_session_policy service =
  (not service.commit_held)
  && service.approved_hosts = [] && service.denied_hosts = []

(* sync_session_approved_hosts_to: replace, never merge, so stale
   grants on the target disappear; waits for the source commit. *)
let sync_approved_hosts_to ~source ~target =
  if source.commit_held then Waiting_for_commit
  else begin
    target.approved_hosts <- source.approved_hosts;
    Decided Allow
  end

(* get_or_create_pending_approval: same pending key (host key +
   turn + execution) coalesces onto one generation; the creator
   is the owner, later arrivals are waiters. *)
let get_or_create_pending service key =
  match List.find_opt (fun (k, _) -> k = key) service.pending_approvals with
  | Some (_, existing) -> (existing, false)
  | None ->
      service.next_generation <- service.next_generation + 1;
      let created =
        { generation = service.next_generation; decision = None }
      in
      service.pending_approvals <- (key, created) :: service.pending_approvals;
      (created, true)

(* PendingHostApproval::set_decision: first decision wins. *)
let set_pending_decision pending decision =
  match pending.decision with
  | Some _ -> ()
  | None -> pending.decision <- Some decision

let remove_pending_if_same service key pending =
  service.pending_approvals <-
    List.filter
      (fun (k, p) -> not (k = key && p.generation = pending.generation))
      service.pending_approvals

let make_owner service key pending execution =
  { service;
    key;
    pending;
    execution;
    decision_on_drop = Deny;
    completed = false;
    prompt_permit = false;
    queued = false;
    queue_closed_approved = false;
    elicitation_hold = false;
    wake_count = 0 }

let set_decision_on_drop owner decision =
  owner.decision_on_drop <- decision

(* publish_and_remove + cancel_execution_if_denied: the decision
   is published to waiters and the exact generation removed;
   only a denial cancels the owning execution. *)
let elicitation_paused service = service.elicitation_holds > 0

let release_elicitation_hold owner =
  if owner.elicitation_hold then begin
    owner.elicitation_hold <- false;
    owner.service.elicitation_holds <-
      max 0 (owner.service.elicitation_holds - 1)
  end

(* publish_and_remove queue arm: a session grant from the permit
   holder closes the queue (waking every waiter into Approved);
   otherwise returning the permit wakes exactly one waiter, who
   takes over the visible prompt.  The queue entry is removed
   once closed or once nobody holds or waits on it. *)
let publish_prompt_queue owner decision =
  let service = owner.service in
  match List.assoc_opt owner.key.host service.manual_prompts with
  | None -> ()
  | Some queue ->
      let had_permit = owner.prompt_permit in
      if had_permit then begin
        owner.prompt_permit <- false;
        queue.holders <- max 0 (queue.holders - 1);
        if decision = Allow_for_session then begin
          queue.closed <- true;
          List.iter
            (fun waiter ->
              waiter.wake_count <- waiter.wake_count + 1;
              waiter.queued <- false;
              waiter.queue_closed_approved <- true)
            queue.waiters;
          queue.waiters <- []
        end
        else begin
          queue.permits <- queue.permits + 1;
          match queue.waiters with
          | waiter :: rest when queue.permits > 0 ->
              queue.waiters <- rest;
              queue.permits <- queue.permits - 1;
              queue.holders <- queue.holders + 1;
              waiter.wake_count <- waiter.wake_count + 1;
              waiter.queued <- false;
              waiter.prompt_permit <- true
          | _ -> ()
        end
      end;
      if queue.closed || (queue.holders = 0 && queue.waiters = [])
      then
        service.manual_prompts <-
          List.filter
            (fun (k, _) -> k <> owner.key.host)
            service.manual_prompts

let publish owner decision =
  publish_prompt_queue owner decision;
  remove_pending_if_same owner.service owner.key owner.pending;
  owner.service.resolved_approval_ids <-
    owner.service.resolved_approval_ids
    @ [ approval_id_for_key owner.key.host ];
  release_elicitation_hold owner;
  set_pending_decision owner.pending decision;
  if decision = Deny then
    match owner.execution with
    | Some call -> call.cancelled <- true
    | None -> ()

type prompt_acquire =
  | Permit_acquired
  | Queued_for_prompt
  | Queue_closed_approved

(* review_user_prompt queue arm: take the single permit if free;
   otherwise queue behind the visible prompt holding an
   elicitation pause.  A closed queue (session grant already
   committed) approves without a prompt. *)
let acquire_prompt owner =
  let service = owner.service in
  let queue =
    match List.assoc_opt owner.key.host service.manual_prompts with
    | Some queue -> queue
    | None ->
        let queue =
          { permits = 1; closed = false; holders = 0; waiters = [] }
        in
        service.manual_prompts <-
          (owner.key.host, queue) :: service.manual_prompts;
        queue
  in
  if queue.closed then begin
    owner.queue_closed_approved <- true;
    Queue_closed_approved
  end
  else if queue.permits > 0 then begin
    queue.permits <- queue.permits - 1;
    queue.holders <- queue.holders + 1;
    owner.prompt_permit <- true;
    Permit_acquired
  end
  else begin
    queue.waiters <- queue.waiters @ [ owner ];
    owner.queued <- true;
    if not owner.elicitation_hold then begin
      owner.elicitation_hold <- true;
      service.elicitation_holds <- service.elicitation_holds + 1
    end;
    Queued_for_prompt
  end

(* After queueing, the session cache is re-read before prompting:
   a grant committed while queued approves, a denial denies with
   the policy message, otherwise the prompt itself decides. *)
type queued_review =
  | Review_approved
  | Review_denied_by_policy
  | Review_prompt_needed
  | Review_still_queued

let queued_review_decision owner =
  if owner.queued then Review_still_queued
  else if owner.queue_closed_approved then Review_approved
  else
    match session_host_decision owner.service owner.key.host with
    | Decided Allow -> Review_approved
    | Decided Deny_not_allowed -> Review_denied_by_policy
    | Waiting_for_commit -> Review_still_queued
    | Needs_review -> Review_prompt_needed

let complete_owner owner decision =
  if not owner.completed then begin
    owner.completed <- true;
    publish owner decision
  end

(* Dropping an unfinished owner fails its waiters closed with
   decision_on_drop (Deny unless changed) and removes only its
   own generation, preserving any replacement. *)
let drop_owner owner =
  if not owner.completed then begin
    owner.completed <- true;
    publish owner owner.decision_on_drop
  end

let register_call service call =
  service.active_calls <-
    call
    :: List.filter
         (fun c -> c.registration_id <> call.registration_id)
         service.active_calls;
  call

let unregister_call service registration_id =
  service.active_calls <-
    List.filter
      (fun c -> c.registration_id <> registration_id)
      service.active_calls

type attribution =
  | No_call
  | Single_call of active_call
  | Ambiguous_calls

let resolve_active_call_attribution service =
  match service.active_calls with
  | [] -> No_call
  | [ call ] -> Single_call call
  | _ -> Ambiguous_calls

(* resolve_request_attribution: an execution id must resolve to
   an active call in the same environment; an environment-only
   request attributes only to a single matching call; an
   unattributed request with multiple active calls is ambiguous
   and refused (None), never guessed. *)
type request_attribution = {
  owner : active_call option;
  environment_id : string option;
  root_turn_id : string option;
}

let resolve_request_attribution service ~execution_id ~environment_id =
  match execution_id with
  | Some id -> (
      match
        List.find_opt
          (fun c -> c.registration_id = id)
          service.active_calls
      with
      | None -> None
      | Some call ->
          let env =
            match environment_id with
            | Some env -> env
            | None -> call.environment_id
          in
          if call.environment_id = env then
            Some
              { owner = Some call;
                environment_id = Some env;
                root_turn_id = call.root_turn_id }
          else None)
  | None -> (
      match environment_id with
      | Some env ->
          let owner =
            match resolve_active_call_attribution service with
            | Single_call call when call.environment_id = env ->
                Some call
            | _ -> None
          in
          Some
            { owner; environment_id = Some env; root_turn_id = None }
      | None -> (
          match resolve_active_call_attribution service with
          | No_call ->
              Some
                { owner = None;
                  environment_id = None;
                  root_turn_id = None }
          | Single_call call ->
              Some
                { owner = Some call;
                  environment_id = Some call.environment_id;
                  root_turn_id = None }
          | Ambiguous_calls -> None))

let find_active service registration_id =
  List.find_opt
    (fun c -> c.registration_id = registration_id)
    service.active_calls

(* record_call_outcome: explicit outcomes replace earlier ones
   (including blocked-request fallbacks) and cancel the call;
   inactive calls record nothing. *)
let record_call_outcome service registration_id outcome =
  match find_active service registration_id with
  | None -> ()
  | Some call ->
      service.call_outcomes <-
        (registration_id, outcome)
        :: List.filter
             (fun (id, _) -> id <> registration_id)
             service.call_outcomes;
      call.cancelled <- true

(* record_call_outcome_if_absent: fallbacks (blocked request,
   disconnect) never replace an earlier outcome, but still cancel
   the execution. *)
let record_call_outcome_if_absent service registration_id outcome =
  match find_active service registration_id with
  | None -> ()
  | Some call ->
      if
        not
          (List.exists
             (fun (id, _) -> id = registration_id)
             service.call_outcomes)
      then
        service.call_outcomes <-
          (registration_id, outcome) :: service.call_outcomes;
      call.cancelled <- true

(* record_blocked_request: attributed by execution id, else only
   a single active call can own it; ambiguous unattributed
   blocked requests are ignored. *)
let record_blocked_request service ~execution_id message =
  let owner =
    match execution_id with
    | Some id -> find_active service id
    | None -> (
        match resolve_active_call_attribution service with
        | Single_call call -> Some call
        | _ -> None)
  in
  match owner with
  | None -> ()
  | Some call ->
      record_call_outcome_if_absent service call.registration_id message

let take_call_outcome service registration_id =
  match List.assoc_opt registration_id service.call_outcomes with
  | None -> None
  | Some outcome ->
      service.call_outcomes <-
        List.filter
          (fun (id, _) -> id <> registration_id)
          service.call_outcomes;
      Some outcome

let peek_call_outcome service registration_id =
  List.assoc_opt registration_id service.call_outcomes

(* network_approval_outcome_to_result + truncate_rejection_message:
   a recorded denial stays an error, bounded to 900 approx tokens
   (4 bytes/token) with a middle-truncation marker, so a huge
   rejection cannot flood model context. *)
let rejection_message_max_tokens = 900

let approx_token_count text = (String.length text + 3) / 4

let truncate_rejection_message message =
  let max_bytes = rejection_message_max_tokens * 4 in
  let len = String.length message in
  if len <= max_bytes then message
  else
    let left = max_bytes / 2 in
    let right = max_bytes - left in
    let removed_tokens = (len - max_bytes + 3) / 4 in
    String.sub message 0 left
    ^ Printf.sprintf "\xe2\x80\xa6%d tokens truncated\xe2\x80\xa6"
        removed_tokens
    ^ String.sub message (len - right) right

let outcome_to_result = function
  | None -> Ok ()
  | Some rejection -> Error (truncate_rejection_message rejection)

(* ---- deferred registration (unit-test round 17) ----

   NetworkApprovalRegistration owns the service entry from
   registration through completion: finish() runs once
   (SyncOnceLock), removing the active call and taking its
   outcome, and every later consumer reuses that same outcome.
   DeferredNetworkApproval clones share one registration; the
   entry stays attributable until the last clone drops, whose
   drop finishes it.  A cancelled execution with no recorded
   outcome fails closed with the abandoned message. *)

type registration = {
  reg_service : service;
  reg_id : string;
  reg_call : active_call;
  mutable finish_outcome : string option option;
  mutable refcount : int;
}

type deferred = { deferred_registration : registration }

let register_deferred service call =
  let _ = register_call service call in
  { deferred_registration =
      { reg_service = service;
        reg_id = call.registration_id;
        reg_call = call;
        finish_outcome = None;
        refcount = 1 } }

let clone_deferred deferred =
  deferred.deferred_registration.refcount <-
    deferred.deferred_registration.refcount + 1;
  deferred

let registration_finish registration =
  match registration.finish_outcome with
  | Some outcome -> outcome
  | None ->
      let outcome =
        take_call_outcome registration.reg_service registration.reg_id
      in
      unregister_call registration.reg_service registration.reg_id;
      registration.finish_outcome <- Some outcome;
      outcome

let deferred_is_cancelled deferred =
  deferred.deferred_registration.reg_call.cancelled

let finish_deferred deferred =
  let registration = deferred.deferred_registration in
  let outcome =
    match registration_finish registration with
    | Some _ as recorded -> recorded
    | None ->
        if registration.reg_call.cancelled then
          Some abandoned_message
        else None
  in
  outcome_to_result outcome

(* Dropping the last clone finishes the registration; earlier
   drops keep the call attributable for blocked requests. *)
let drop_deferred deferred =
  let registration = deferred.deferred_registration in
  registration.refcount <- max 0 (registration.refcount - 1);
  if registration.refcount = 0 then
    ignore (registration_finish registration)

(* ---- execution-cancellation boundary (round 17) ----

   handle_inline_policy_request gate order: attribution must
   resolve, a cancelled owner is denied before any session
   grant is consulted (a late callback never resurrects a
   cancelled execution, even with a host grant), then the
   session cache decides, otherwise review is needed. *)
type inline_gate =
  | Inline_deny_not_allowed
  | Inline_allow
  | Inline_needs_review
  | Inline_waiting_for_commit

let inline_policy_gate service ~execution_id ~environment_id key =
  match
    resolve_request_attribution service ~execution_id ~environment_id
  with
  | None -> Inline_deny_not_allowed
  | Some attribution -> (
      match attribution.owner with
      | Some call when call.cancelled -> Inline_deny_not_allowed
      | _ -> (
          match session_host_decision service key with
          | Decided Allow -> Inline_allow
          | Decided Deny_not_allowed -> Inline_deny_not_allowed
          | Waiting_for_commit -> Inline_waiting_for_commit
          | Needs_review -> Inline_needs_review))

(* Turn completion releases a waiting approval as a denial and
   clears its elicitation hold; it never approves. *)
let finish_turn_abandon_owner owner = drop_owner owner

let pending_is_empty service = service.pending_approvals = []
let manual_prompts_is_empty service = service.manual_prompts = []
