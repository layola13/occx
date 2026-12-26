(* Completeness deepening round 7: plan-only / network-proxy.
   Semantic 1:1 transcription against upstream 52baeae of the
   network-proxy bodies that earlier rounds only reached through
   renamed projections or stage-order plans:
   - network-proxy/src/network_policy.rs (protocol/decision
     constructors, audit-event emission incl. the ordered tracing
     field table and observer event, decider trait defaults and
     forwarding impls, evaluate_host_policy{,_for_dial} and
     evaluate_for_transaction, map_decider_decision);
   - network-proxy/src/transaction.rs (HttpTransaction validity,
     supported methods, requires_review, the review gate in
     evaluate, and capture with its origin/framing checks and
     sha256 fingerprints);
   - network-proxy/src/body_budget.rs helpers capture depends on
     (reserve_in lease reuse, is_amazon_event_stream,
     supported_transfer_framing, content_length_matches,
     collect_body frame/limit/capacity rules, retain);
   - network-proxy/src/brokered_tunnel.rs (peek_protocol TLS/HTTP
     prefix detection and forward_http_request upgrade handling);
   - network-proxy/src/request_cancellation.rs and
     request_disconnect.rs (first-wins OnceLock publication);
   - network-proxy/src/connection_lifecycle/{scope,service,
     listeners}.rs (cancel/shutdown ordering, biased select,
     listener join error propagation);
   - network-proxy/src/reasons.rs constants and the
     network-policy-types as_str tables they feed.
   Host effects (listener/stream reads, upstream serve, tracing
   sink, clock, semaphore wait) enter as injected inputs at the
   upstream call boundary; live stream/TLS execution remains
   unverified on this Linux host (platform_verified = false),
   not claimed executed. *)

let platform_verified = false

(* ================================================================= *)
(* reasons.rs + network-policy-types as_str tables                   *)
(* ================================================================= *)

let reason_denied = "denied"
let reason_method_not_allowed = "method_not_allowed"
let reason_mitm_hook_denied = "mitm_hook_denied"
let reason_mitm_required = "mitm_required"
let reason_not_allowed = "not_allowed"
let reason_not_allowed_local = "not_allowed_local"
let reason_policy_denied = "policy_denied"
let reason_proxy_disabled = "proxy_disabled"
let reason_unix_socket_unsupported = "unix_socket_unsupported"

type network_policy_decision = Decision_deny | Decision_ask

let network_policy_decision_as_str = function
  | Decision_deny -> "deny"
  | Decision_ask -> "ask"

type network_decision_source =
  | Baseline_policy
  | Mode_guard
  | Proxy_state
  | Decider_source

let network_decision_source_as_str = function
  | Baseline_policy -> "baseline_policy"
  | Mode_guard -> "mode_guard"
  | Proxy_state -> "proxy_state"
  | Decider_source -> "decider"

(* runtime.rs HostBlockReason / HostAuthorization / HostBlockDecision *)
type host_block_reason = Block_denied | Block_not_allowed | Block_not_allowed_local

let host_block_reason_as_str = function
  | Block_denied -> reason_denied
  | Block_not_allowed -> reason_not_allowed
  | Block_not_allowed_local -> reason_not_allowed_local

type host_authorization = Require_allowlist | Approved

type host_block_decision =
  | Host_allowed
  | Host_blocked of host_block_reason

(* ================================================================= *)
(* network_policy.rs: constants, protocol, request, decision         *)
(* ================================================================= *)

let audit_target = "codex_otel.network_proxy"
let policy_decision_event_name = "codex.network_proxy.policy_decision"
let policy_scope_domain = "domain"
let policy_scope_non_domain = "non_domain"
let policy_decision_allow = "allow"
let policy_decision_deny = "deny"
let policy_reason_allow = "allow"
let default_method = "none"
let default_client_address = "unknown"

type network_protocol = Http | Https_connect | Socks5_tcp | Socks5_udp

(* serde rename_all = "snake_case" on the enum *)
let network_protocol_serde_name = function
  | Http -> "http"
  | Https_connect -> "https_connect"
  | Socks5_tcp -> "socks5_tcp"
  | Socks5_udp -> "socks5_udp"

let as_policy_protocol = network_protocol_serde_name

type network_policy_audit_event = {
  timestamp : string;
  scope : string;
  decision : string;
  source : string;
  reason : string;
  protocol : network_protocol;
  host : string;
  port : int;
  event_method : string option;
  event_client : string option;
  policy_override : bool;
}

(* NetworkRequestCancellation / NetworkRequestDisconnect are
   defined with their own files below; the request record holds
   them as opaque shared cells. *)
type cancellation_reason =
  | Process_finished
  | Process_cancelled
  | Connection_closed
  | Timed_out

type network_request_cancellation = {
  cancellation_cell : cancellation_reason option ref;
}

type network_request_disconnect = { disconnect_cell : int option ref }
(* elapsed stored as whole milliseconds (Duration) *)

type network_policy_request = {
  protocol : network_protocol;
  host : string;
  port : int;
  environment_id : string option;
  client_addr : string option;
  request_method : string option;
  command : string option;
  exec_policy_hint : string option;
  execution_id : string option;
  disconnect : network_request_disconnect option;
  cancellation : network_request_cancellation option;
}

type network_policy_request_args = {
  args_protocol : network_protocol;
  args_host : string;
  args_port : int;
  args_environment_id : string option;
  args_client_addr : string option;
  args_method : string option;
  args_command : string option;
  args_exec_policy_hint : string option;
}

(* NetworkPolicyRequest::new: execution_id/disconnect/cancellation
   start None; only the transport/controller fills them later. *)
let network_policy_request_new args =
  { protocol = args.args_protocol;
    host = args.args_host;
    port = args.args_port;
    environment_id = args.args_environment_id;
    client_addr = args.args_client_addr;
    request_method = args.args_method;
    command = args.args_command;
    exec_policy_hint = args.args_exec_policy_hint;
    execution_id = None;
    disconnect = None;
    cancellation = None }

type network_decision =
  | Allow
  | Deny of {
      reason : string;
      source : network_decision_source;
      decision : network_policy_decision;
    }

(* Empty reason is replaced by REASON_POLICY_DENIED in both
   deny_with_source and ask_with_source; deny/ask pin the source
   to Decider. *)
let deny_with_source reason source =
  let reason = if reason = "" then reason_policy_denied else reason in
  Deny { reason; source; decision = Decision_deny }

let ask_with_source reason source =
  let reason = if reason = "" then reason_policy_denied else reason in
  Deny { reason; source; decision = Decision_ask }

let deny reason = deny_with_source reason Decider_source
let ask reason = ask_with_source reason Decider_source

(* map_decider_decision: Allow passes through; any Deny keeps its
   reason and deny/ask kind but its source is forced to Decider,
   whatever the decider claimed. *)
let map_decider_decision = function
  | Allow -> Allow
  | Deny { reason; decision; source = _ } ->
      Deny { reason; source = Decider_source; decision }

(* ================================================================= *)
(* network_policy.rs: audit emission                                 *)
(* ================================================================= *)

(* runtime.rs NetworkProxyAuditMetadata *)
type audit_metadata = {
  conversation_id : string option;
  app_version : string option;
  user_account_id : string option;
  auth_mode : string option;
  originator : string option;
  user_email : string option;
  terminal_type : string option;
  model : string option;
  slug : string option;
}

let empty_audit_metadata =
  { conversation_id = None;
    app_version = None;
    user_account_id = None;
    auth_mode = None;
    originator = None;
    user_email = None;
    terminal_type = None;
    model = None;
    slug = None }

(* process_log_metadata.rs *)
type executor_log_identity = {
  identity_environment_id : string;
  identity_registration_id : string;
}

type process_log_metadata = {
  thread_id : string option;
  tool_call_id : string option;
  executor_identity : executor_log_identity option;
}

let empty_process_log_metadata =
  { thread_id = None; tool_call_id = None; executor_identity = None }

(* The slice of NetworkProxyState the audit path reads.  The
   observer is best-effort: invoked synchronously after the
   tracing event, its result ignored. *)
type audit_state = {
  state_execution_id : string option;
  state_environment_id : string option;
  state_audit_metadata : audit_metadata;
  state_process_log_metadata : process_log_metadata;
  launch_trace_id : string option;
  launch_span_id : string option;
  policy_audit_observer : (network_policy_audit_event -> unit) option;
}

let empty_audit_state =
  { state_execution_id = None;
    state_environment_id = None;
    state_audit_metadata = empty_audit_metadata;
    state_process_log_metadata = empty_process_log_metadata;
    launch_trace_id = None;
    launch_span_id = None;
    policy_audit_observer = None }

(* audit_timestamp: Utc::now().to_rfc3339_opts(Millis, true) --
   "YYYY-MM-DDTHH:MM:SS.mmmZ".  The clock enters as epoch
   milliseconds at the host boundary. *)
let audit_timestamp_of_epoch_millis epoch_ms =
  let ms_per_day = 86_400_000L in
  let days = Int64.div epoch_ms ms_per_day in
  let rem = Int64.rem epoch_ms ms_per_day in
  let days, rem =
    if rem < 0L then (Int64.sub days 1L, Int64.add rem ms_per_day)
    else (days, rem)
  in
  let rem = Int64.to_int rem in
  let hour = rem / 3_600_000 in
  let minute = rem mod 3_600_000 / 60_000 in
  let second = rem mod 60_000 / 1_000 in
  let millis = rem mod 1_000 in
  (* civil-from-days (Howard Hinnant's algorithm), epoch 1970-01-01 *)
  let z = Int64.to_int days + 719_468 in
  let era = (if z >= 0 then z else z - 146_096) / 146_097 in
  let doe = z - era * 146_097 in
  let yoe = (doe - doe / 1_460 + doe / 36_524 - doe / 146_096) / 365 in
  let y = yoe + era * 400 in
  let doy = doe - (365 * yoe + yoe / 4 - yoe / 100) in
  let mp = (5 * doy + 2) / 153 in
  let day = doy - (153 * mp + 2) / 5 + 1 in
  let month = if mp < 10 then mp + 3 else mp - 9 in
  let year = if month <= 2 then y + 1 else y in
  Printf.sprintf "%04d-%02d-%02dT%02d:%02d:%02d.%03dZ" year month day hour
    minute second millis

type policy_audit_event_args = {
  audit_scope : string;
  audit_decision : string;
  audit_source : string;
  audit_reason : string;
  audit_protocol : network_protocol;
  audit_server_address : string;
  audit_server_port : int;
  audit_method : string option;
  audit_client_addr : string option;
  audit_execution_id : string option;
  audit_policy_override : bool;
}

(* emit_policy_audit_event: builds the ordered tracing field
   table (target AUDIT_TARGET, INFO, event.name pinned) and then
   notifies the observer, if any, with the structured event.
   conversation.id prefers process-log thread_id over audit
   conversation_id; method/client fall back to "none"/"unknown"
   in the tracing fields only -- the observer event keeps the
   raw options.  Returns (tracing fields, observer event). *)
let emit_policy_audit_event state ~timestamp args =
  let audit_metadata = state.state_audit_metadata in
  let process_log_metadata = state.state_process_log_metadata in
  let conversation_id =
    match process_log_metadata.thread_id with
    | Some _ as t -> t
    | None -> audit_metadata.conversation_id
  in
  let executor_identity = process_log_metadata.executor_identity in
  let opt = function None -> "" | Some s -> s in
  let fields =
    [ ("target", audit_target);
      ("level", "INFO");
      ("event.name", policy_decision_event_name);
      ("event.timestamp", timestamp);
      ("launch.trace_id", opt state.launch_trace_id);
      ("launch.span_id", opt state.launch_span_id);
      ("conversation.id", opt conversation_id);
      ("tool.call_id", opt process_log_metadata.tool_call_id);
      ( "executor.environment_id",
        opt
          (Option.map
             (fun i -> i.identity_environment_id)
             executor_identity) );
      ( "executor.registration_id",
        opt
          (Option.map
             (fun i -> i.identity_registration_id)
             executor_identity) );
      ("app.version", opt audit_metadata.app_version);
      ("auth_mode", opt audit_metadata.auth_mode);
      ("originator", opt audit_metadata.originator);
      ("user.account_id", opt audit_metadata.user_account_id);
      ("user.email", opt audit_metadata.user_email);
      ("terminal.type", opt audit_metadata.terminal_type);
      ("model", opt audit_metadata.model);
      ("slug", opt audit_metadata.slug);
      ("network.policy.scope", args.audit_scope);
      ("network.policy.decision", args.audit_decision);
      ("network.policy.source", args.audit_source);
      ("network.policy.reason", args.audit_reason);
      ("network.transport.protocol", as_policy_protocol args.audit_protocol);
      ("server.address", args.audit_server_address);
      ("server.port", string_of_int args.audit_server_port);
      ( "http.request.request_method",
        Option.value args.audit_method ~default:default_method );
      ( "client.address",
        Option.value args.audit_client_addr ~default:default_client_address );
      ("execution.id", opt args.audit_execution_id);
      ( "network.policy.override",
        if args.audit_policy_override then "true" else "false" ) ]
  in
  let event =
    { timestamp;
      scope = args.audit_scope;
      decision = args.audit_decision;
      source = args.audit_source;
      reason = args.audit_reason;
      protocol = args.audit_protocol;
      host = args.audit_server_address;
      port = args.audit_server_port;
      event_method = args.audit_method;
      event_client = args.audit_client_addr;
      policy_override = args.audit_policy_override }
  in
  (match state.policy_audit_observer with
   | Some observer -> observer event
   | None -> ());
  (fields, event)

type block_decision_audit_event_args = {
  block_source : network_decision_source;
  block_reason : string;
  block_protocol : network_protocol;
  block_server_address : string;
  block_server_port : int;
  block_method : string option;
  block_client_addr : string option;
}

(* emit_non_domain_policy_decision_audit_event: scope is always
   non_domain, policy_override always false, execution_id read
   from state (not from the request). *)
let emit_non_domain_policy_decision_audit_event state ~timestamp args decision =
  emit_policy_audit_event state ~timestamp
    { audit_scope = policy_scope_non_domain;
      audit_decision = decision;
      audit_source = network_decision_source_as_str args.block_source;
      audit_reason = args.block_reason;
      audit_protocol = args.block_protocol;
      audit_server_address = args.block_server_address;
      audit_server_port = args.block_server_port;
      audit_method = args.block_method;
      audit_client_addr = args.block_client_addr;
      audit_execution_id = state.state_execution_id;
      audit_policy_override = false }

let emit_block_decision_audit_event state ~timestamp args =
  emit_non_domain_policy_decision_audit_event state ~timestamp args
    policy_decision_deny

let emit_allow_decision_audit_event state ~timestamp args =
  emit_non_domain_policy_decision_audit_event state ~timestamp args
    policy_decision_allow

(* ================================================================= *)
(* network_policy.rs: decider trait + evaluate                       *)
(* ================================================================= *)

(* HttpTransaction is defined with transaction.rs below; the
   decider record references it through this alias record shape. *)
type http_transaction = {
  tx_method : string;
  tx_target_sha256 : string;
  tx_headers_sha256 : string;
  tx_body_sha256 : string;
  tx_body_bytes : int64;
}

(* NetworkPolicyDecider: reviews_requests defaults false;
   decide_transaction defaults to deny("request_not_reviewable")
   -- a destination-grant decider never silently approves a held
   transaction. *)
type network_policy_decider = {
  decider_reviews_requests : bool;
  decider_decide : network_policy_request -> network_decision;
  decider_decide_transaction :
    network_policy_request -> http_transaction -> network_decision;
}

let decider_default_reviews_requests = false

let decider_default_decide_transaction _request _transaction =
  deny "request_not_reviewable"

let make_decider ?(reviews_requests = decider_default_reviews_requests)
    ?(decide_transaction = decider_default_decide_transaction) decide =
  { decider_reviews_requests = reviews_requests;
    decider_decide = decide;
    decider_decide_transaction = decide_transaction }

(* impl<D: NetworkPolicyDecider> for Arc<D>: pure forwarding of
   all three methods. *)
let arc_decider_forward decider = decider

(* impl<F, Fut> for F: Fn(NetworkPolicyRequest) -> Fut: decide is
   the closure; reviews_requests/decide_transaction keep the
   trait defaults. *)
let closure_decider decide = make_decider decide

(* DialPolicy insertion on Allow (connect_policy::DialPolicy::new
   target + authorization + request). *)
type dial_policy = {
  dial_target_host : string;
  dial_target_port : int;
  dial_authorization : host_authorization;
  dial_request_host : string;
  dial_request_port : int;
  dial_request_protocol : network_protocol;
}

type evaluate_result = {
  eval_decision : network_decision;
  eval_policy_override : bool;
  eval_audit_fields : (string * string) list;
  eval_audit_event : network_policy_audit_event;
  eval_dial_policy : dial_policy option;
  eval_attributed_request : network_policy_request option;
}

(* evaluate_for_transaction.  Host effects enter injected:
   [host_blocked] is state.host_blocked(host, port);
   [host_blocked_approved] is the recheck
   host_blocked_with_local_binding(host, port, None, Approved)
   consulted only when the decider allows.  Errors from either
   propagate (anyhow Result) before any audit event.
   Order: baseline Allowed short-circuits (decider never asked);
   Blocked(NotAllowed) with a decider attributes the request
   (environment_id filled from state only when absent,
   execution_id always overwritten from state), picks
   decide_transaction iff (reviews, Some transaction),
   decide iff (not reviews, None), else deny
   request_not_reviewable; the decider answer is source-mapped,
   and an Allow is rechecked -- a Blocked recheck demotes it to
   a baseline deny with the recheck reason.  policy_override is
   exactly "final decision is Allow via the decider path".
   Blocked(other) / NotAllowed without decider: baseline deny.
   The domain-scope audit event is always emitted; DialPolicy is
   inserted only on Allow when a dial target was supplied, with
   Approved authorization iff policy_override. *)
let evaluate_for_transaction state ~timestamp ~host_blocked
    ~host_blocked_approved ~decider ~request ~dial_target ~transaction =
  match host_blocked request.host request.port with
  | Error _ as e -> e
  | Ok host_decision -> (
      let attributed = ref None in
      let finish decision policy_override =
        let policy_decision, source, reason =
          match decision with
          | Allow ->
              ( policy_decision_allow,
                (if policy_override then Decider_source else Baseline_policy),
                (if policy_override then
                   host_block_reason_as_str Block_not_allowed
                 else policy_reason_allow) )
          | Deny { reason; source; decision } ->
              (network_policy_decision_as_str decision, source, reason)
        in
        let fields, event =
          emit_policy_audit_event state ~timestamp
            { audit_scope = policy_scope_domain;
              audit_decision = policy_decision;
              audit_source = network_decision_source_as_str source;
              audit_reason = reason;
              audit_protocol = request.protocol;
              audit_server_address = request.host;
              audit_server_port = request.port;
              audit_method = request.request_method;
              audit_client_addr = request.client_addr;
              audit_execution_id = state.state_execution_id;
              audit_policy_override = policy_override }
        in
        let dial_policy =
          match (dial_target, decision) with
          | Some (target_host, target_port), Allow ->
              Some
                { dial_target_host = target_host;
                  dial_target_port = target_port;
                  dial_authorization =
                    (if policy_override then Approved else Require_allowlist);
                  dial_request_host = request.host;
                  dial_request_port = request.port;
                  dial_request_protocol = request.protocol }
          | _ -> None
        in
        Ok
          { eval_decision = decision;
            eval_policy_override = policy_override;
            eval_audit_fields = fields;
            eval_audit_event = event;
            eval_dial_policy = dial_policy;
            eval_attributed_request = !attributed }
      in
      match host_decision with
      | Host_allowed -> finish Allow false
      | Host_blocked Block_not_allowed -> (
          match decider with
          | None ->
              finish
                (deny_with_source
                   (host_block_reason_as_str Block_not_allowed)
                   Baseline_policy)
                false
          | Some decider ->
              let attributed_request =
                { request with
                  environment_id =
                    (match request.environment_id with
                     | Some _ as e -> e
                     | None -> state.state_environment_id);
                  execution_id = state.state_execution_id }
              in
              attributed := Some attributed_request;
              let decider_decision =
                map_decider_decision
                  (match (decider.decider_reviews_requests, transaction) with
                   | true, Some tx ->
                       decider.decider_decide_transaction attributed_request tx
                   | false, None -> decider.decider_decide attributed_request
                   | _ -> deny "request_not_reviewable")
              in
              (match decider_decision with
               | Allow -> (
                   match host_blocked_approved request.host request.port with
                   | Error _ as e -> e
                   | Ok (Host_blocked reason) ->
                       finish
                         (deny_with_source (host_block_reason_as_str reason)
                            Baseline_policy)
                         false
                   | Ok Host_allowed -> finish Allow true)
               | Deny _ -> finish decider_decision false))
      | Host_blocked reason ->
          finish
            (deny_with_source (host_block_reason_as_str reason) Baseline_policy)
            false)

(* evaluate_host_policy_for_dial / evaluate_host_policy: dial and
   transaction default to None. *)
let evaluate_host_policy_for_dial state ~timestamp ~host_blocked
    ~host_blocked_approved ~decider ~request ~dial_target =
  evaluate_for_transaction state ~timestamp ~host_blocked
    ~host_blocked_approved ~decider ~request ~dial_target ~transaction:None

let evaluate_host_policy state ~timestamp ~host_blocked ~host_blocked_approved
    ~decider ~request =
  evaluate_host_policy_for_dial state ~timestamp ~host_blocked
    ~host_blocked_approved ~decider ~request ~dial_target:None

(* ================================================================= *)
(* body_budget.rs helpers (capture's framing/lease boundary)         *)
(* ================================================================= *)

let buffer_slot_count = 8
let buffer_reserve_timeout_seconds = 5

type header_map = (string * string) list

let headers_get_all headers name =
  let name = String.lowercase_ascii name in
  List.filter_map
    (fun (n, v) ->
      if String.lowercase_ascii n = name then Some v else None)
    headers

let headers_contains headers name = headers_get_all headers name <> []

let headers_get headers name =
  match headers_get_all headers name with v :: _ -> Some v | [] -> None

let trim_ascii s =
  let n = String.length s in
  let i = ref 0 in
  while !i < n && (s.[!i] = ' ' || s.[!i] = '\t') do
    incr i
  done;
  let j = ref (n - 1) in
  while !j >= !i && (s.[!j] = ' ' || s.[!j] = '\t') do
    decr j
  done;
  if !j < !i then "" else String.sub s !i (!j - !i + 1)

(* rama HeaderValue::to_str: visible ASCII plus tab/space only;
   control/DEL/obs-text values fail is_ok_and upstream. *)
let header_value_to_str_ok s =
  String.for_all
    (fun c -> c = '\t' || (Char.code c >= 32 && Char.code c <= 126))
    s

(* is_amazon_event_stream: any content-type whose mime part
   (before ';', trimmed) case-insensitively equals the event
   stream mime.  Non-UTF8 values (to_str Err) never match; here
   values are strings, so the check is the mime comparison. *)
let is_amazon_event_stream headers =
  List.exists
    (fun value ->
      header_value_to_str_ok value
      &&
      let mime =
        match String.index_opt value ';' with
        | Some i -> String.sub value 0 i
        | None -> value
      in
      String.lowercase_ascii (trim_ascii mime)
      = "application/vnd.amazon.eventstream")
    (headers_get_all headers "content-type")

(* supported_transfer_framing: no transfer-encoding is fine; a
   single "chunked" (trimmed, case-insensitive) is fine only
   without content-length; anything else (multiple codings,
   other codings) is unsupported. *)
let supported_transfer_framing headers =
  match headers_get_all headers "transfer-encoding" with
  | [] -> true
  | [ coding ] ->
      (not (headers_contains headers "content-length"))
      && header_value_to_str_ok coding
      && String.lowercase_ascii (trim_ascii coding) = "chunked"
  | _ -> false

(* content_length_matches: absent is fine; exactly one all-digit
   non-empty value must parse to the collected size. *)
let content_length_matches headers size =
  match headers_get_all headers "content-length" with
  | [] -> true
  | [ value ] ->
      header_value_to_str_ok value && value <> ""
      && (let rec digits i =
            i = String.length value
            || (value.[i] >= '0' && value.[i] <= '9' && digits (i + 1))
          in
          digits 0)
      && (match int_of_string_opt value with
          | Some n -> n = size
          | None -> false)
  | _ -> false

(* reserve_in: a live lease already in extensions is reused
   without touching the semaphore; otherwise acquire waits up to
   5s -- timeout is "request buffer capacity unavailable", a
   closed semaphore is "request buffer budget closed".  The wait
   outcome enters injected. *)
type reserve_outcome =
  | Reserve_reused_lease
  | Reserve_acquired
  | Reserve_timed_out
  | Reserve_closed

let reserve_in ~has_live_lease ~acquire =
  if has_live_lease then Ok Reserve_reused_lease
  else
    match acquire buffer_reserve_timeout_seconds with
    | `Acquired -> Ok Reserve_acquired
    | `Timed_out -> Error "request buffer capacity unavailable"
    | `Closed -> Error "request buffer budget closed"

(* collect_body: frames arrive in order; a frame error is
   "cannot read request body"; any frame after trailers is
   "unexpected request frame after trailers" (the frame result
   error is mapped first, so an error frame after trailers still
   reads "cannot read request body"); data past max_bytes is "request
   body exceeds configured limit"; capacity grows geometrically
   capped at max_bytes: min(max, max(cap*2, len)).  A trailers
   frame ends data collection; a non-trailers non-data frame
   yields trailers = None and collection continues. *)
type body_frame =
  | Data_frame of string
  | Trailers_frame of header_map
  | Other_frame
  | Frame_error

let collect_body frames max_bytes =
  let rec go bytes capacity trailers = function
    | [] -> Ok (bytes, trailers, capacity)
    | Frame_error :: _ -> Error "cannot read request body"
    | _ :: _ when trailers <> None ->
        Error "unexpected request frame after trailers"
    | Data_frame data :: rest ->
        if String.length data > max_bytes - String.length bytes then
          Error "request body exceeds configured limit"
        else
          let bytes = bytes ^ data in
          let len = String.length bytes in
          let capacity =
            if len > capacity then
              min max_bytes (max (capacity * 2) len)
            else capacity
          in
          go bytes capacity trailers rest
    | Trailers_frame t :: rest -> go bytes capacity (Some t) rest
    | Other_frame :: rest -> go bytes capacity trailers rest
  in
  go "" 0 None frames

(* retain: the lease (weak-held in extensions) is upgraded and
   pinned into the retained body so data frames queued after the
   request drops still hold a slot; without a live lease the
   body is retained bare. *)
let retain ~has_live_lease = has_live_lease

(* ================================================================= *)
(* transaction.rs                                                    *)
(* ================================================================= *)

let max_body = 16 * 1024 * 1024
let capture_timeout_seconds = 30

let supported_method = function
  | "GET" | "HEAD" | "POST" | "PUT" | "PATCH" | "DELETE" | "OPTIONS" -> true
  | _ -> false

(* HttpTransaction::is_valid: supported method, body within
   MAX_BODY, and each fingerprint exactly 64 lowercase hex. *)
let http_transaction_is_valid tx =
  let hash_ok hash =
    String.length hash = 64
    &&
    let rec go i =
      i = 64
      ||
      let c = hash.[i] in
      ((c >= '0' && c <= '9') || (c >= 'a' && c <= 'f')) && go (i + 1)
    in
    go 0
  in
  supported_method tx.tx_method
  && tx.tx_body_bytes <= Int64.of_int max_body
  && hash_ok tx.tx_target_sha256
  && hash_ok tx.tx_headers_sha256
  && hash_ok tx.tx_body_sha256

(* requires_review: both the decider reviews requests AND the
   state says this host:port requires review; short-circuit
   order means the state is not consulted for non-reviewing
   deciders.  State errors propagate. *)
let requires_review ~decider ~host_requires_review ~host ~port =
  if not decider.decider_reviews_requests then Ok false
  else host_requires_review host port

(* capture's request view.  uri fields are the parsed Uri parts;
   headers keep wire order with lowercase names (HeaderMap). *)
type capture_request = {
  cap_method : string;
  cap_uri_scheme : string option;
  cap_uri_authority : string option;
  cap_uri_path : string;
  cap_uri_path_and_query : string option;
  cap_headers : header_map;
  cap_body_frames : body_frame list;
  cap_has_live_lease : bool;
}

(* Authority parsing at the capture boundary: "[v6][:port]" or
   "host[:port]"; port must be u16 digits.  Returns
   (host, port option, raw) or None on parse failure -- upstream
   `parse()?` propagates, which evaluate folds into
   request_not_reviewable. *)
let parse_authority raw =
  let parse_port s =
    if s = "" then None
    else
      let rec digits i =
        i = String.length s
        || (s.[i] >= '0' && s.[i] <= '9' && digits (i + 1))
      in
      if digits 0 then
        match int_of_string_opt s with
        | Some p when p <= 65535 -> Some p
        | _ -> None
      else None
  in
  if raw = "" then None
  else if raw.[0] = '[' then
    match String.index_opt raw ']' with
    | None -> None
    | Some close ->
        let host = String.sub raw 1 (close - 1) in
        let rest =
          String.sub raw (close + 1) (String.length raw - close - 1)
        in
        if rest = "" then Some (host, None)
        else if String.length rest > 1 && rest.[0] = ':' then
          match parse_port (String.sub rest 1 (String.length rest - 1)) with
          | Some p -> Some (host, Some p)
          | None -> None
        else None
  else
    match String.rindex_opt raw ':' with
    | None -> Some (raw, None)
    | Some i ->
        let host = String.sub raw 0 i in
        (* a second ':' means unbracketed IPv6: Authority parse
           rejects it as host:port *)
        if String.contains host ':' then None
        else
          match
            parse_port (String.sub raw (i + 1) (String.length raw - i - 1))
          with
          | Some p -> Some (host, Some p)
          | None -> None

(* capture: fingerprint the guest input before any host-owned
   transformation.  Failure wording is part of the semantics:
   "opaque tunnel" (socks), "request origin mismatch",
   "unsupported request", "unsupported request framing", plus
   body_budget's errors.  On success the body is restored into
   the request and retain() pins the lease; both are reported
   in the result record. *)
type capture_result = {
  captured_transaction : http_transaction;
  captured_restored_body : string;
  captured_lease_retained : bool;
}

let capture ~protocol ~request_host ~request_port req =
  match protocol with
  | Socks5_tcp | Socks5_udp -> Error "opaque tunnel"
  | Http | Https_connect ->
      let scheme, default_port =
        match protocol with Http -> ("http", 80) | _ -> ("https", 443)
      in
      let authority_matches raw =
        (not (String.contains raw '@'))
        &&
        match parse_authority raw with
        | None -> false
        | Some (host, port) ->
            Codex_domain_matcher.normalize_host host = request_host
            && (port = Some request_port
                || (port = None && default_port = request_port))
      in
      let host_headers = headers_get_all req.cap_headers "host" in
      let origin_ok =
        (match req.cap_uri_scheme with
         | None -> true
         | Some s -> s = scheme)
        && (match req.cap_uri_authority with
            | None -> true
            | Some a -> authority_matches a)
        &&
        match host_headers with
        | [ h ] -> (
            (* h.to_str()?.parse()? -- an unparseable Host header
               is an error, not merely a mismatch; both fold to
               the same not-reviewable outcome upstream, and the
               ensure! wording below is what capture reports. *)
            match parse_authority h with
            | None -> false
            | Some _ -> authority_matches h)
        | [] -> req.cap_uri_authority <> None
        | _ -> false
      in
      if not origin_ok then Error "request origin mismatch"
      else
        let content_length_leading_zero_ok =
          match headers_get req.cap_headers "content-length" with
          | None -> true
          | Some length ->
              String.length length = 1
              || not (String.length length > 0 && length.[0] = '0')
        in
        let supported_ok =
          supported_method req.cap_method
          && String.length req.cap_uri_path > 0
          && req.cap_uri_path.[0] = '/'
          && not
               (String.length req.cap_uri_path >= 2
                && req.cap_uri_path.[1] = '/')
          && Codex_network_proxy_request_policy.is_safe_for_authorization
               req.cap_uri_path
          && not (headers_contains req.cap_headers "upgrade")
          && not (headers_contains req.cap_headers "trailer")
          && content_length_leading_zero_ok
          && supported_transfer_framing req.cap_headers
          && not (is_amazon_event_stream req.cap_headers)
        in
        if not supported_ok then Error "unsupported request"
        else
          let target =
            Option.value req.cap_uri_path_and_query ~default:"/"
          in
          let target_sha256 =
            Codex_linux_helper_mounts.sha256_hex target
          in
          (* header fingerprint: names sorted, each name/value
             part length-prefixed with u64 big-endian *)
          let names =
            List.sort_uniq compare
              (List.map
                 (fun (n, _) -> String.lowercase_ascii n)
                 req.cap_headers)
          in
          let buf = Buffer.create 256 in
          let add_part part =
            let len = String.length part in
            for shift = 56 downto 0 do
              if shift mod 8 = 0 then
                Buffer.add_char buf
                  (Char.chr ((len lsr shift) land 0xff))
            done;
            Buffer.add_string buf part
          in
          List.iter
            (fun name ->
              List.iter
                (fun value ->
                  add_part name;
                  add_part value)
                (headers_get_all req.cap_headers name))
            names;
          let headers_sha256 =
            Codex_linux_helper_mounts.sha256_hex (Buffer.contents buf)
          in
          (match
             reserve_in ~has_live_lease:req.cap_has_live_lease
               ~acquire:(fun _ -> `Acquired)
           with
           | Error _ as e -> e
           | Ok _ -> (
               match collect_body req.cap_body_frames max_body with
               | Error _ as e -> e
               | Ok (body, trailers, _capacity) ->
                   if
                     trailers <> None
                     || not
                          (content_length_matches req.cap_headers
                             (String.length body))
                   then Error "unsupported request framing"
                   else
                     Ok
                       { captured_transaction =
                           { tx_method = req.cap_method;
                             tx_target_sha256 = target_sha256;
                             tx_headers_sha256 = headers_sha256;
                             tx_body_sha256 =
                               Codex_linux_helper_mounts.sha256_hex body;
                             tx_body_bytes =
                               Int64.of_int (String.length body) };
                         captured_restored_body = body;
                         captured_lease_retained =
                           retain ~has_live_lease:req.cap_has_live_lease }))

(* transaction::evaluate: the held-request gate.  Capture runs
   only when the method is allowed, no upstream proxy bypass is
   configured, and capture completes within 30s; every other
   arm (including capture error/timeout) denies
   request_not_reviewable from ModeGuard and emits a non-domain
   block audit event.  A captured transaction goes to
   evaluate_for_transaction with the dial target attached. *)
let transaction_evaluate state ~timestamp ~host_blocked
    ~host_blocked_approved ~decider ~request ~authority ~method_allowed
    ~allow_upstream_proxy ~capture_outcome =
  let gate_open =
    method_allowed && not allow_upstream_proxy
  in
  match if gate_open then capture_outcome else Error "gate closed" with
  | Ok transaction ->
      evaluate_for_transaction state ~timestamp ~host_blocked
        ~host_blocked_approved ~decider:(Some decider) ~request
        ~dial_target:(Some authority) ~transaction:(Some transaction)
  | Error _ ->
      let reason = "request_not_reviewable" in
      let source = Mode_guard in
      let fields, event =
        emit_block_decision_audit_event state ~timestamp
          { block_source = source;
            block_reason = reason;
            block_protocol = request.protocol;
            block_server_address = request.host;
            block_server_port = request.port;
            block_method = request.request_method;
            block_client_addr = request.client_addr }
      in
      Ok
        { eval_decision = deny_with_source reason source;
          eval_policy_override = false;
          eval_audit_fields = fields;
          eval_audit_event = event;
          eval_dial_policy = None;
          eval_attributed_request = None }

(* ================================================================= *)
(* brokered_tunnel.rs                                                *)
(* ================================================================= *)

type brokered_protocols = { brokered_tls : bool; brokered_http : bool }

let brokered_protocols_default = { brokered_tls = false; brokered_http = false }

type tunnel_protocol = Tunnel_tls | Tunnel_http | Tunnel_opaque

let prefix_timeout_millis = 250
let max_request_line = 8192

(* Method::from_bytes: non-empty RFC 7230 token. *)
let method_from_bytes_ok method_ =
  let tchar c =
    (c >= 'a' && c <= 'z')
    || (c >= 'A' && c <= 'Z')
    || (c >= '0' && c <= '9')
    || String.contains "!#$%&'*+-.^_`|~" c
  in
  method_ <> ""
  &&
  let rec go i = i = String.length method_ || (tchar method_.[i] && go (i + 1)) in
  go 0

(* Uri::parse acceptance at the probe boundary: no controls,
   space, or the http crate's rejected delimiters; "*" and
   absolute/origin forms pass. *)
let uri_parse_ok target =
  target <> ""
  &&
  let rec go i =
    i = String.length target
    ||
    let c = target.[i] in
    Char.code c > 0x20 && Char.code c <> 0x7f
    && not (String.contains "<>\"^`{|}\\" c)
    && go (i + 1)
  in
  go 0

(* peek_protocol.  Reads enter injected: [first_read] is the
   250ms-bounded read of up to 5 bytes (Timeout leaves the prefix
   empty; a read error propagates with context "read tunnel
   prefix"); [next_read max] serves later reads ("" is EOF, an
   error string is the io error).  [probe_timed_out] reports the
   HTTP probe's 250ms deadline firing before it concluded.
   Every consumed byte is returned as the replay prefix.
   TLS arm: only when the first byte is 0x16 and TLS is
   configured; fragmented records keep reading (no timeout)
   while the prefix still matches [0x16] / [0x16;0x03] /
   [0x16;0x03;0x00..=0x04;..]; Tls iff the full 5-byte record
   header matches, else Opaque.
   HTTP arm: only when configured and the prefix is non-empty;
   the probe scans for '\n', requires the line to end "\r\n",
   split on ' ' into exactly method/target/version, a valid
   method token, a parseable Uri, and HTTP/1.0|HTTP/1.1 (or the
   PRI * HTTP/2.0 prior-knowledge preface); before each read it
   bails when the prefix reaches MAX_REQUEST_LINE or contains a
   byte outside \r \t 0x20..=0x7e; read error/EOF bail too. *)
type first_read_outcome =
  | First_read of string
  | First_read_timeout
  | First_read_error of string

let peek_protocol ~protocols ~first_read ~next_read ~probe_timed_out =
  match first_read with
  | First_read_error msg -> Error ("read tunnel prefix: " ^ msg)
  | First_read_timeout -> Ok (Tunnel_opaque, "")
  | First_read initial ->
      let prefix = ref initial in
      let byte i = Char.code !prefix.[i] in
      let tls_arm () =
        let fragmented () =
          let n = String.length !prefix in
          n < 5
          && (n = 1
              || (n = 2 && byte 1 = 0x03)
              || (n >= 3 && byte 1 = 0x03 && byte 2 <= 0x04))
        in
        let rec fill () =
          if fragmented () then
            match next_read (5 - String.length !prefix) with
            | Error _ as e -> e
            | Ok "" -> Ok ()
            | Ok chunk ->
                prefix := !prefix ^ chunk;
                fill ()
          else Ok ()
        in
        match fill () with
        | Error _ as e -> e
        | Ok () ->
            let n = String.length !prefix in
            if
              n = 5 && byte 0 = 0x16 && byte 1 = 0x03 && byte 2 <= 0x04
            then Ok (Tunnel_tls, !prefix)
            else Ok (Tunnel_opaque, !prefix)
      in
      let http_arm () =
        let rec probe () =
          match String.index_opt !prefix '\n' with
          | Some end_ ->
              let line = String.sub !prefix 0 (end_ + 1) in
              let n = String.length line in
              if n < 2 || line.[n - 2] <> '\r' then None
              else
                let stripped = String.sub line 0 (n - 2) in
                (match String.split_on_char ' ' stripped with
                 | [ method_; target; version ] ->
                     if
                       method_from_bytes_ok method_
                       && uri_parse_ok target
                       && (version = "HTTP/1.0" || version = "HTTP/1.1"
                           || (method_ = "PRI" && target = "*"
                               && version = "HTTP/2.0"))
                     then Some ()
                     else None
                 | _ -> None)
          | None ->
              let bad_byte =
                let rec go i =
                  i < String.length !prefix
                  &&
                  let c = !prefix.[i] in
                  (not
                     (c = '\r' || c = '\t'
                      || (Char.code c >= 0x20 && Char.code c <= 0x7e)))
                  || go (i + 1)
                in
                go 0
              in
              if String.length !prefix >= max_request_line || bad_byte then
                None
              else
                let remaining =
                  min 1024 (max_request_line - String.length !prefix)
                in
                (match next_read remaining with
                 | Error _ -> None
                 | Ok "" -> None
                 | Ok chunk ->
                     prefix := !prefix ^ chunk;
                     probe ())
        in
        let result = probe () in
        if result = Some () && not probe_timed_out then
          Ok (Tunnel_http, !prefix)
        else Ok (Tunnel_opaque, !prefix)
      in
      if
        String.length !prefix > 0 && byte 0 = 0x16 && protocols.brokered_tls
      then tls_arm ()
      else if protocols.brokered_http && !prefix <> "" then http_arm ()
      else Ok (Tunnel_opaque, !prefix)

(* http_proxy::remove_hop_by_hop_request_headers: Connection
   tokens name further hop headers (removed first, repeatedly
   while a Connection header remains), then the fixed list
   keep-alive/proxy-connection/proxy-authorization/trailer/
   transfer-encoding/upgrade plus "te". *)
let remove_hop_by_hop_request_headers headers =
  let rec strip_connection headers =
    match headers_get headers "connection" with
    | None -> headers
    | Some raw ->
        let tokens =
          List.filter_map
            (fun token ->
              let token = trim_ascii token in
              if token = "" then None
              else Some (String.lowercase_ascii token))
            (String.split_on_char ',' raw)
        in
        let headers =
          List.filter
            (fun (n, _) ->
              let n = String.lowercase_ascii n in
              n <> "connection" && not (List.mem n tokens))
            headers
        in
        strip_connection headers
  in
  let fixed =
    [ "keep-alive"; "proxy-connection"; "proxy-authorization"; "trailer";
      "transfer-encoding"; "upgrade"; "te" ]
  in
  List.filter
    (fun (n, _) -> not (List.mem (String.lowercase_ascii n) fixed))
    (strip_connection headers)

let header_tokens headers name =
  List.concat_map
    (fun value ->
      List.map trim_ascii (String.split_on_char ',' value))
    (headers_get_all headers name)

let token_present_ci headers name token =
  List.exists
    (fun t -> String.lowercase_ascii t = token)
    (header_tokens headers name)

(* forward_http_request: preserve an HTTP/1 upgrade on an
   already-authorized tunnel.  The request Upgrade header is
   honored only when some Connection token is "upgrade"; h2c
   additionally collects http2-settings values, which are
   re-appended after hop-by-hop stripping with Connection
   rewritten to "upgrade, http2-settings" (bare "upgrade"
   otherwise).  A 101 response must select one of the offered
   protocols (case-insensitive) and both upgrade ends must
   exist, else the exact context errors below; the bidirectional
   copy is spawned (recorded as an effect) and the response
   keeps only Upgrade + Connection: upgrade after hop-by-hop
   and proxy-authenticate stripping.  [serve] is the upstream
   call, receiving the rewritten request headers. *)
type forward_result = {
  forwarded_request_headers : header_map;
  forwarded_response_status : int;
  forwarded_response_headers : header_map;
  forwarded_effects : string list;
}

let forward_http_request ~request_headers ~has_downstream_upgrade ~serve =
  let upgrade =
    match headers_get request_headers "upgrade" with
    | Some value when token_present_ci request_headers "connection" "upgrade" ->
        Some value
    | _ -> None
  in
  let h2c_settings =
    match upgrade with
    | Some value
      when List.exists
             (fun p -> String.lowercase_ascii (trim_ascii p) = "h2c")
             (String.split_on_char ',' value) ->
        headers_get_all request_headers "http2-settings"
    | _ -> []
  in
  let stripped = remove_hop_by_hop_request_headers request_headers in
  let request_headers =
    match upgrade with
    | None -> stripped
    | Some value ->
        let connection =
          if h2c_settings = [] then "upgrade"
          else "upgrade, http2-settings"
        in
        let base =
          List.filter
            (fun (n, _) -> String.lowercase_ascii n <> "http2-settings")
            stripped
        in
        base
        @ [ ("upgrade", value) ]
        @ List.map (fun v -> ("http2-settings", v)) h2c_settings
        @ [ ("connection", connection) ]
  in
  match serve request_headers with
  | Error _ as e -> e
  | Ok (status, response_headers, has_upstream_upgrade) -> (
      let response_upgrade =
        if status = 101 then
          match upgrade with
          | None -> Error "unsolicited HTTP tunnel upgrade"
          | Some expected -> (
              match headers_get response_headers "upgrade" with
              | None -> Error "missing HTTP upgrade protocol"
              | Some selected ->
                  let offered =
                    List.map trim_ascii (String.split_on_char ',' expected)
                  in
                  if
                    not
                      (List.exists
                         (fun p ->
                           String.lowercase_ascii p
                           = String.lowercase_ascii selected)
                         offered)
                  then Error "HTTP tunnel upgrade protocol mismatch"
                  else if not has_downstream_upgrade then
                    Error "missing downstream HTTP upgrade"
                  else if not has_upstream_upgrade then
                    Error "missing upstream HTTP upgrade"
                  else Ok (Some selected))
        else Ok None
      in
      match response_upgrade with
      | Error _ as e -> e
      | Ok response_upgrade ->
          let cleaned =
            List.filter
              (fun (n, _) -> String.lowercase_ascii n <> "proxy-authenticate")
              (remove_hop_by_hop_request_headers response_headers)
          in
          let response_headers, effects =
            match response_upgrade with
            | None -> (cleaned, [])
            | Some selected ->
                ( cleaned
                  @ [ ("upgrade", selected); ("connection", "upgrade") ],
                  [ "spawn copy_bidirectional downstream<->upstream";
                    "on error: warn \"HTTP tunnel upgrade failed: {err}\"" ] )
          in
          Ok
            { forwarded_request_headers = request_headers;
              forwarded_response_status = status;
              forwarded_response_headers = response_headers;
              forwarded_effects = effects })

(* ================================================================= *)
(* request_cancellation.rs / request_disconnect.rs                   *)
(* ================================================================= *)

(* OnceLock first-wins: record publishes only when empty;
   cleanup cannot replace an earlier cause. *)
let cancellation_new () = { cancellation_cell = ref None }
let cancellation_reason c = !(c.cancellation_cell)

let cancellation_record c reason =
  match !(c.cancellation_cell) with
  | None -> c.cancellation_cell := Some reason
  | Some _ -> ()

let disconnect_new () = { disconnect_cell = ref None }
let disconnect_elapsed_ms d = !(d.disconnect_cell)

(* track_http_request: the guard publishes elapsed on drop
   (abandoned future) but is disarmed when the future completes
   normally; publication is first-wins.  [outcome] is the host
   boundary: Completed carries the result, Abandoned carries
   the elapsed milliseconds at drop. *)
let track_http_request disconnect ~outcome =
  match outcome with
  | `Completed result -> result
  | `Abandoned elapsed_ms ->
      (match !(disconnect.disconnect_cell) with
       | None -> disconnect.disconnect_cell := Some elapsed_ms
       | Some _ -> ());
      elapsed_ms

(* ================================================================= *)
(* connection_lifecycle/{scope,service,listeners}.rs                 *)
(* ================================================================= *)

(* ConnectionLifecycle: only the runtime owner holds the cancel
   sender; dropping it (cancel) signals shutdown even when an
   enclosing future is cancelled.  shutdown = cancel, then wait
   for guards to drain. *)
type connection_lifecycle = { lifecycle_cancelled : bool ref }

let connection_lifecycle_new () = { lifecycle_cancelled = ref false }
let connection_lifecycle_guard _lifecycle = "shutdown_guard"

let connection_lifecycle_cancel lifecycle =
  let was = !(lifecycle.lifecycle_cancelled) in
  lifecycle.lifecycle_cancelled := true;
  if was then [] else [ "drop cancel sender (signal shutdown)" ]

let connection_lifecycle_shutdown lifecycle =
  connection_lifecycle_cancel lifecycle
  @ [ "await shutdown drain" ]

(* CancelOnShutdown::serve: with an Executor guard in
   extensions, a biased select races guard cancellation (wins
   ties) against the inner service; without a guard the inner
   service runs directly. *)
type cancel_on_shutdown_outcome =
  | Serve_cancelled
  | Serve_inner of (unit, string) result

let cancel_on_shutdown_serve ~has_executor_guard ~guard_cancelled ~inner =
  match has_executor_guard with
  | false -> Serve_inner (inner ())
  | true ->
      if guard_cancelled then Serve_cancelled else Serve_inner (inner ())

(* ProxyListeners: listener tasks and the connection scope share
   one runtime owner.  cancel = scope cancel then abort_all;
   wait joins in completion order and propagates the first
   error (join error or listener error, `result??`);
   shutdown = cancel, join-set shutdown, then scope shutdown. *)
type proxy_listeners = {
  listeners_lifecycle : connection_lifecycle;
  listeners_spawned : int ref;
}

let proxy_listeners_new () =
  { listeners_lifecycle = connection_lifecycle_new ();
    listeners_spawned = ref 0 }

let proxy_listeners_spawn listeners =
  incr listeners.listeners_spawned;
  "spawn listener with connection guard"

let proxy_listeners_cancel listeners =
  connection_lifecycle_cancel listeners.listeners_lifecycle
  @ [ "abort_all listener tasks" ]

let proxy_listeners_wait results =
  let rec go = function
    | [] -> Ok ()
    | Error _ as e :: _ -> e
    | Ok () :: rest -> go rest
  in
  go results

let proxy_listeners_shutdown listeners =
  proxy_listeners_cancel listeners
  @ [ "await listener join-set shutdown" ]
  @ connection_lifecycle_shutdown listeners.listeners_lifecycle

(* ================================================================= *)
(* deepened registry (round 7)                                       *)
(* ================================================================= *)

let deepened =
  [ ("network-proxy/src/reasons.rs", "REASON_* constants (9)");
    ("network-policy-types/src/lib.rs", "NetworkPolicyDecision::as_str");
    ("network-policy-types/src/lib.rs", "NetworkDecisionSource::as_str");
    ("network-proxy/src/runtime.rs", "HostBlockReason::as_str");
    ("network-proxy/src/network_policy.rs", "audit constants (9)");
    ("network-proxy/src/network_policy.rs", "NetworkProtocol::as_policy_protocol");
    ("network-proxy/src/network_policy.rs", "NetworkPolicyRequest::new");
    ("network-proxy/src/network_policy.rs", "NetworkDecision::deny");
    ("network-proxy/src/network_policy.rs", "NetworkDecision::ask");
    ("network-proxy/src/network_policy.rs", "NetworkDecision::deny_with_source");
    ("network-proxy/src/network_policy.rs", "NetworkDecision::ask_with_source");
    ("network-proxy/src/network_policy.rs", "emit_block_decision_audit_event");
    ("network-proxy/src/network_policy.rs", "emit_allow_decision_audit_event");
    ("network-proxy/src/network_policy.rs", "emit_non_domain_policy_decision_audit_event");
    ("network-proxy/src/network_policy.rs", "emit_policy_audit_event");
    ("network-proxy/src/network_policy.rs", "audit_timestamp");
    ("network-proxy/src/network_policy.rs", "NetworkPolicyDecider::reviews_requests (default)");
    ("network-proxy/src/network_policy.rs", "NetworkPolicyDecider::decide_transaction (default)");
    ("network-proxy/src/network_policy.rs", "Arc<D> decider forwarding");
    ("network-proxy/src/network_policy.rs", "closure decider impl");
    ("network-proxy/src/network_policy.rs", "evaluate_host_policy");
    ("network-proxy/src/network_policy.rs", "evaluate_host_policy_for_dial");
    ("network-proxy/src/network_policy.rs", "evaluate_for_transaction");
    ("network-proxy/src/network_policy.rs", "map_decider_decision");
    ("network-proxy/src/body_budget.rs", "reserve_in");
    ("network-proxy/src/body_budget.rs", "is_amazon_event_stream");
    ("network-proxy/src/body_budget.rs", "supported_transfer_framing");
    ("network-proxy/src/body_budget.rs", "content_length_matches");
    ("network-proxy/src/body_budget.rs", "collect_body");
    ("network-proxy/src/body_budget.rs", "retain");
    ("network-proxy/src/transaction.rs", "HttpTransaction::is_valid");
    ("network-proxy/src/transaction.rs", "supported_method");
    ("network-proxy/src/transaction.rs", "requires_review");
    ("network-proxy/src/transaction.rs", "evaluate");
    ("network-proxy/src/transaction.rs", "capture");
    ("network-proxy/src/brokered_tunnel.rs", "peek_protocol");
    ("network-proxy/src/brokered_tunnel.rs", "forward_http_request");
    ("network-proxy/src/http_proxy.rs", "remove_hop_by_hop_request_headers");
    ("network-proxy/src/request_cancellation.rs", "NetworkRequestCancellation::reason");
    ("network-proxy/src/request_cancellation.rs", "NetworkRequestCancellation::record");
    ("network-proxy/src/request_disconnect.rs", "NetworkRequestDisconnect::elapsed");
    ("network-proxy/src/request_disconnect.rs", "track_http_request");
    ("network-proxy/src/connection_lifecycle/scope.rs", "ConnectionLifecycle::new");
    ("network-proxy/src/connection_lifecycle/scope.rs", "ConnectionLifecycle::guard");
    ("network-proxy/src/connection_lifecycle/scope.rs", "ConnectionLifecycle::cancel");
    ("network-proxy/src/connection_lifecycle/scope.rs", "ConnectionLifecycle::shutdown");
    ("network-proxy/src/connection_lifecycle/service.rs", "CancelOnShutdown::serve");
    ("network-proxy/src/connection_lifecycle/listeners.rs", "ProxyListeners::new");
    ("network-proxy/src/connection_lifecycle/listeners.rs", "ProxyListeners::spawn");
    ("network-proxy/src/connection_lifecycle/listeners.rs", "ProxyListeners::cancel");
    ("network-proxy/src/connection_lifecycle/listeners.rs", "ProxyListeners::wait");
    ("network-proxy/src/connection_lifecycle/listeners.rs", "ProxyListeners::shutdown") ]

let deepened_count = List.length deepened
