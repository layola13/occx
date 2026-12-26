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

type service = {
  mutable approved_hosts : host_key list;
  mutable denied_hosts : host_key list;
  mutable pending : (pending_key * pending) list;
  mutable active_calls : active_call list;
  mutable call_outcomes : (string * string) list;
  mutable commit_held : bool;
  mutable next_generation : int;
}

let create_service () =
  { approved_hosts = [];
    denied_hosts = [];
    pending = [];
    active_calls = [];
    call_outcomes = [];
    commit_held = false;
    next_generation = 0 }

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
  match List.find_opt (fun (k, _) -> k = key) service.pending with
  | Some (_, existing) -> (existing, false)
  | None ->
      service.next_generation <- service.next_generation + 1;
      let created =
        { generation = service.next_generation; decision = None }
      in
      service.pending <- (key, created) :: service.pending;
      (created, true)

(* PendingHostApproval::set_decision: first decision wins. *)
let set_pending_decision pending decision =
  match pending.decision with
  | Some _ -> ()
  | None -> pending.decision <- Some decision

let remove_pending_if_same service key pending =
  service.pending <-
    List.filter
      (fun (k, p) -> not (k = key && p.generation = pending.generation))
      service.pending

type pending_owner = {
  service : service;
  key : pending_key;
  pending : pending;
  execution : active_call option;
  mutable decision_on_drop : pending_decision;
  mutable completed : bool;
}

let make_owner service key pending execution =
  { service;
    key;
    pending;
    execution;
    decision_on_drop = Deny;
    completed = false }

let set_decision_on_drop owner decision =
  owner.decision_on_drop <- decision

(* publish_and_remove + cancel_execution_if_denied: the decision
   is published to waiters and the exact generation removed;
   only a denial cancels the owning execution. *)
let publish owner decision =
  set_pending_decision owner.pending decision;
  remove_pending_if_same owner.service owner.key owner.pending;
  if decision = Deny then
    match owner.execution with
    | Some call -> call.cancelled <- true
    | None -> ()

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
