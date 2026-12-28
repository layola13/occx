(* Proxy connection-lifecycle / environment-policy boundary
   semantics, completeness deepening round 78 (sandbox line).

   Upstream: network-proxy/src/connection_lifecycle/{scope,
   service,listeners}.rs, request_cancellation.rs,
   request_disconnect.rs, reasons.rs, responses.rs,
   environment_policy.rs, system_dns.rs, authorization_path.rs,
   proxy/execution_scope.rs and process_log_metadata.rs at
   52baeae, plus network-policy-types effective_entries and
   config.rs denied_domains/upsert_domain_permission which
   environment_policy composes.  Earlier rounds transcribed
   these into Codex_network_proxy_request_policy,
   Codex_network_policy_audit_transaction_semantics,
   Codex_http_proxy_accept_semantics, Codex_proxy_attribution,
   Codex_proxy_handle_lifecycle_semantics,
   Codex_network_proxy_spec_launch_semantics,
   Codex_network_proxy_runtime_semantics,
   Codex_proxy_launch_decision_semantics and
   Codex_launch_profile_proxy_semantics; this round
   re-embodies the boundary algebra under upstream names,
   cross-checking the production copies.  No socket is opened
   and no request is forwarded.  platform_verified = false.

   52 bodies: connection lifecycle scope 4, cancel-on-shutdown
   service 2, listeners 5, request cancellation 3, request
   disconnect 3, reason constants 9, blocked responses 7,
   environment policy composition 5, system DNS 5,
   authorization path 3, execution scope 5, process log
   metadata 1.

   Production fail-open deviations fixed this round:
   (1) Codex_proxy_launch_decision_semantics effective_entries
   resolved duplicate patterns later-wins, so [deny x; allow x]
   read as allowed; upstream takes the max permission (deny
   wins in either order).  The request-policy, handle-lifecycle
   and runtime domain_entries copies filtered raw entries, so a
   pattern present as both allow and deny appeared in
   allowed_domains; all now go through effective_entries.
   (2) The request-policy upsert_domain_permission replaced only
   the first normalized match and stored the normalized key as
   the pattern, leaving later duplicate allows in place;
   upstream retains no normalized match and appends the raw
   host.  (3) All three apply_environment_policy copies kept
   duplicate socket paths as list entries where upstream has a
   BTreeMap: an allow+deny pair for one path could be read
   allow-first by assoc consumers, and a deny-then-allow pair
   wrongly defeated permits-all; socket entries now collapse
   last-wins per exact path (map insert semantics) before
   composition, and allow_unix_sockets copies collapse too.
   (4) The http-accept json_response never modelled the
   builder-failure fallback (bare "{}", no content-type) and
   blocked_text_response never modelled its fallback (bare
   "blocked", default 200); both now do, matching text_response.
   (5) Disconnect elapsed is a Duration upstream and cannot be
   negative; the request-policy and audit copies published any
   int, now clamped at zero.

   Upstream allowances kept exactly, never tightened: a request
   with no Executor guard runs uncancellable, an unscoped proxy
   wait for remote deciders stays pending, blocked wording for
   unknown reasons is the generic policy message, review-domain
   dedupe is ASCII-case-insensitive only, either explicit
   local-binding denial wins but a single-sided grant stands,
   authorization paths may carry encoded non-dot bytes and
   dot-only segments of zero or three-plus dots, and the macOS
   DNS lookup name is passed through unchanged.  Registered
   subset: rama Shutdown/Executor guard readiness and JoinSet
   completion order enter as host inputs.  ococ overlap
   registered only: ococ has no network-proxy lifecycle code. *)

let platform_verified = false

(* ---- reasons.rs (9) ---- *)

let reason_denied = "denied"
let reason_method_not_allowed = "method_not_allowed"
let reason_mitm_hook_denied = "mitm_hook_denied"
let reason_mitm_required = "mitm_required"
let reason_not_allowed = "not_allowed"
let reason_not_allowed_local = "not_allowed_local"
let reason_policy_denied = "policy_denied"
let reason_proxy_disabled = "proxy_disabled"
let reason_unix_socket_unsupported = "unix_socket_unsupported"

(* ---- connection_lifecycle/scope.rs (4) ---- *)

(* Only the runtime owner holds the cancel sender; dropping it
   signals shutdown even when an enclosing future is cancelled. *)
type connection_lifecycle = { mutable cancel_sender_held : bool }

let connection_lifecycle_new () = { cancel_sender_held = true }

(* A guard taken after cancel is already cancelled. *)
let connection_lifecycle_guard lifecycle =
  if lifecycle.cancel_sender_held then `Guard_live else `Guard_cancelled

let connection_lifecycle_cancel lifecycle =
  let was = lifecycle.cancel_sender_held in
  lifecycle.cancel_sender_held <- false;
  if was then [ "drop cancel sender (signal shutdown)" ] else []

let connection_lifecycle_shutdown lifecycle =
  connection_lifecycle_cancel lifecycle @ [ "await shutdown drain" ]

(* ---- connection_lifecycle/service.rs (2) ---- *)

type cancel_on_shutdown = { inner_name : string }

let cancel_on_shutdown_new inner_name = { inner_name }

(* Biased select: guard cancellation wins ties and the inner
   service is not run; without an Executor guard the inner
   service runs directly and cannot be cancelled by the scope. *)
type serve_outcome = Serve_cancelled | Serve_inner of (unit, string) result

let cancel_on_shutdown_serve service ~has_executor_guard ~guard_cancelled
    ~inner =
  ignore service;
  if has_executor_guard && guard_cancelled then Serve_cancelled
  else Serve_inner (inner ())

(* ---- connection_lifecycle/listeners.rs (5) ---- *)

type proxy_listeners = {
  listeners_lifecycle : connection_lifecycle;
  mutable listeners_spawned : int;
}

let proxy_listeners_new () =
  { listeners_lifecycle = connection_lifecycle_new (); listeners_spawned = 0 }

let proxy_listeners_spawn listeners =
  listeners.listeners_spawned <- listeners.listeners_spawned + 1;
  "spawn listener with connection guard"

let proxy_listeners_cancel listeners =
  connection_lifecycle_cancel listeners.listeners_lifecycle
  @ [ "abort_all listener tasks" ]

(* wait joins in completion order; result?? propagates the first
   join or listener error and stops joining (the JoinSet is not
   dropped, so remaining tasks are not aborted by wait). *)
let proxy_listeners_wait results =
  let rec go = function
    | [] -> Ok ()
    | Error _ as e :: _ -> e
    | Ok () :: rest -> go rest
  in
  go results

let proxy_listeners_shutdown listeners =
  (* Sequence explicitly: @ argument evaluation order is
     unspecified and both arms mutate the cancel sender. *)
  let cancelled = proxy_listeners_cancel listeners in
  let drained = connection_lifecycle_shutdown listeners.listeners_lifecycle in
  cancelled @ [ "await listener join-set shutdown" ] @ drained

(* ---- request_cancellation.rs (3) ---- *)

type cancellation_reason =
  | Process_finished
  | Process_cancelled
  | Connection_closed
  | Timed_out

(* First known reason wins; recording never authorizes access. *)
type request_cancellation = { mutable recorded : cancellation_reason option }

let request_cancellation_default () = { recorded = None }
let request_cancellation_reason cell = cell.recorded

let request_cancellation_record cell reason =
  match cell.recorded with
  | None -> cell.recorded <- Some reason
  | Some _ -> ()

(* ---- request_disconnect.rs (3) ---- *)

(* Elapsed is a Duration: never negative, first write wins. *)
type request_disconnect = { mutable elapsed_ms : int option }

let request_disconnect_elapsed cell = cell.elapsed_ms

let disconnect_guard_drop cell elapsed_ms =
  match cell.elapsed_ms with
  | None -> cell.elapsed_ms <- Some (max 0 elapsed_ms)
  | Some _ -> ()

(* The guard publishes on drop (abandoned future) before policy
   cleanup can finish the tool call; a completed request
   disarms the guard and publishes nothing. *)
let track_http_request cell ~outcome =
  match outcome with
  | `Completed result -> result
  | `Abandoned elapsed_ms ->
      disconnect_guard_drop cell elapsed_ms;
      elapsed_ms

(* ---- responses.rs (7) ---- *)

type response = {
  status : int;
  resp_headers : (string * string) list;
  body : string;
}

let text_response ?(builder_ok = true) status body =
  if builder_ok then
    { status; resp_headers = [ ("content-type", "text/plain") ]; body }
  else { status = 200; resp_headers = []; body }

(* Serialize failure logs and falls back to "{}"; builder
   failure logs and falls back to a bare "{}" even when
   serialization succeeded. *)
let json_response ?(builder_ok = true) ~log ~serialize value =
  let body =
    match serialize value with
    | Ok body -> body
    | Error err ->
        log "error"
          (Printf.sprintf "failed to serialize JSON response: %s" err);
        "{}"
  in
  if builder_ok then
    { status = 200;
      resp_headers = [ ("content-type", "application/json") ];
      body }
  else begin
    log "error" "failed to build JSON response: builder error";
    { status = 200; resp_headers = []; body = "{}" }
  end

let blocked_header_value reason =
  if reason = reason_not_allowed || reason = reason_not_allowed_local then
    "blocked-by-allowlist"
  else if reason = reason_denied then "blocked-by-denylist"
  else if reason = reason_method_not_allowed then "blocked-by-method-policy"
  else if reason = reason_mitm_hook_denied then "blocked-by-mitm-hook"
  else if reason = reason_mitm_required then "blocked-by-mitm-required"
  else "blocked-by-policy"

let blocked_message reason =
  if reason = reason_not_allowed then "Domain not in allowlist."
  else if reason = reason_not_allowed_local then
    "Sandbox policy blocks local/private network addresses."
  else if reason = reason_denied then "Domain denied by the sandbox policy."
  else if reason = reason_method_not_allowed then
    "Method not allowed in limited mode."
  else if reason = reason_mitm_hook_denied then
    "HTTPS request denied by MITM hook policy."
  else if reason = reason_mitm_required then "MITM required for limited HTTPS."
  else if reason = reason_proxy_disabled then "network proxy is disabled"
  else "Request blocked by network policy."

let blocked_text_response ?(builder_ok = true) reason =
  if builder_ok then
    { status = 403;
      resp_headers =
        [ ("content-type", "text/plain");
          ("x-proxy-error", blocked_header_value reason) ];
      body = blocked_message reason }
  else { status = 200; resp_headers = []; body = "blocked" }

type policy_decision_details = {
  details_reason : string;
  details_host : string;
  details_port : int;
}

(* details.reason/host are deliberately ignored upstream. *)
let blocked_message_with_policy reason _details = blocked_message reason

let blocked_text_response_with_policy ?(builder_ok = true) reason details =
  if builder_ok then
    { status = 403;
      resp_headers =
        [ ("content-type", "text/plain");
          ("x-proxy-error", blocked_header_value reason) ];
      body = blocked_message_with_policy reason details }
  else { status = 200; resp_headers = []; body = "blocked" }

(* ---- environment_policy.rs + config helpers (5) ---- *)

type domain_permission = Domain_allow | Domain_deny
type socket_permission = Socket_allow | Socket_deny

(* effective_entries: exact-pattern duplicates collapse to the
   max permission (deny wins in either order), first-seen
   pattern order preserved. *)
let effective_entries entries =
  let order =
    List.fold_left
      (fun acc (pattern, _) ->
        if List.mem pattern acc then acc else acc @ [ pattern ])
      [] entries
  in
  List.map
    (fun pattern ->
      let permission =
        List.fold_left
          (fun acc (p, permission) ->
            if p = pattern && permission = Domain_deny then Domain_deny
            else acc)
          Domain_allow entries
      in
      (pattern, permission))
    order

let domain_entries entries permission =
  match
    List.filter_map
      (fun (pattern, p) -> if p = permission then Some pattern else None)
      (effective_entries entries)
  with
  | [] -> None
  | patterns -> Some patterns

let denied_domains entries = domain_entries entries Domain_deny

(* upsert: retain no normalized match, append the raw host. *)
let upsert_domain_permission entries host permission ~normalize =
  let normalized = normalize host in
  List.filter (fun (pattern, _) -> normalize pattern <> normalized) entries
  @ [ (host, permission) ]

(* Socket entries are a BTreeMap upstream: duplicate exact paths
   collapse last-wins (insert semantics). *)
let collapse_socket_entries entries =
  List.fold_left
    (fun acc (path, permission) ->
      List.filter (fun (p, _) -> p <> path) acc @ [ (path, permission) ])
    [] entries

type proxy_config = {
  enabled : bool;
  transparent_tcp : bool;
  domains : (string * domain_permission) list option;
  review_domains : string list;
  unix_sockets : (string * socket_permission) list option;
  allow_upstream_proxy : bool;
  dangerously_allow_all_unix_sockets : bool option;
  allow_local_binding : bool option;
}

type environment_policy = {
  requires_proxy : bool;
  policy_transparent_tcp : bool;
  policy_domains : (string * domain_permission) list option;
  policy_review_domains : string list;
  policy_unix_sockets : (string * socket_permission) list option;
  policy_allow_upstream_proxy : bool;
  policy_dangerously_allow_all_unix_sockets : bool;
  policy_allow_local_binding : bool option;
  managed_allowed_domains_only : bool;
}

let environment_policy_from_config config ~managed_allowed_domains_only =
  { requires_proxy = config.enabled;
    policy_transparent_tcp = config.transparent_tcp;
    policy_domains = config.domains;
    policy_review_domains = config.review_domains;
    policy_unix_sockets = config.unix_sockets;
    policy_allow_upstream_proxy = config.allow_upstream_proxy;
    policy_dangerously_allow_all_unix_sockets =
      Option.value config.dangerously_allow_all_unix_sockets ~default:false;
    policy_allow_local_binding = config.allow_local_binding;
    managed_allowed_domains_only }

let apply_environment_policy policy config ~normalize =
  let review_domains =
    List.fold_left
      (fun acc pattern ->
        if
          List.exists
            (fun existing ->
              String.lowercase_ascii existing
              = String.lowercase_ascii pattern)
            acc
        then acc
        else acc @ [ pattern ])
      config.review_domains policy.policy_review_domains
  in
  let inherited_denials =
    Option.value
      (Option.bind config.domains denied_domains)
      ~default:[]
  in
  let domains =
    List.fold_left
      (fun acc domain ->
        upsert_domain_permission acc domain Domain_deny ~normalize)
      (Option.value policy.policy_domains ~default:[])
      inherited_denials
  in
  let inherited_allow_all =
    Option.value config.dangerously_allow_all_unix_sockets
      ~default:(config.unix_sockets = None)
  in
  let inherited_sockets =
    collapse_socket_entries (Option.value config.unix_sockets ~default:[])
  in
  let owner_sockets =
    collapse_socket_entries
      (Option.value policy.policy_unix_sockets ~default:[])
  in
  let has_deny sockets = List.exists (fun (_, p) -> p = Socket_deny) sockets in
  let inherited_permits_all =
    inherited_allow_all && not (has_deny inherited_sockets)
  in
  let owner_permits_all =
    policy.policy_dangerously_allow_all_unix_sockets
    && not (has_deny owner_sockets)
  in
  let effective =
    List.filter
      (fun (path, permission) ->
        permission = Socket_deny || inherited_permits_all
        || List.assoc_opt path inherited_sockets = Some Socket_allow)
      owner_sockets
  in
  let effective =
    List.fold_left
      (fun acc (path, permission) ->
        if owner_permits_all || permission = Socket_deny then
          List.filter (fun (p, _) -> p <> path) acc @ [ (path, permission) ]
        else acc)
      effective inherited_sockets
  in
  { config with
    transparent_tcp = config.transparent_tcp || policy.policy_transparent_tcp;
    review_domains;
    domains = (if domains = [] then None else Some domains);
    unix_sockets = (if effective = [] then None else Some effective);
    dangerously_allow_all_unix_sockets =
      Some (inherited_permits_all && owner_permits_all);
    allow_upstream_proxy =
      config.allow_upstream_proxy && policy.policy_allow_upstream_proxy;
    allow_local_binding =
      (match config.allow_local_binding, policy.policy_allow_local_binding with
       | Some controller, Some owner -> Some (controller && owner)
       | controller, owner -> (
           match controller with Some _ -> controller | None -> owner)) }

(* ---- system_dns.rs (5) ---- *)

type resolved_addr = Resolved_v4 of string | Resolved_v6 of string

let system_dns_ipv4_lookup addrs =
  List.filter_map
    (function Resolved_v4 ip -> Some ip | Resolved_v6 _ -> None)
    addrs

let system_dns_ipv6_lookup addrs =
  List.filter_map
    (function Resolved_v6 ip -> Some ip | Resolved_v4 _ -> None)
    addrs

(* TXT is refused, never rerouted to a different resolver. *)
let system_dns_txt_lookup () =
  Error
    ( "Unsupported",
      "the system address resolver does not support TXT lookups" )

(* Windows: absolute name, so a search suffix cannot turn an
   allowed short name into a denied host after policy checked. *)
let system_dns_lookup_name_windows domain =
  let rec strip s =
    if s <> "" && s.[String.length s - 1] = '.' then
      strip (String.sub s 0 (String.length s - 1))
    else s
  in
  strip domain ^ "."

let system_dns_lookup_name_macos domain = domain

(* ---- authorization_path.rs (3) ---- *)

let decode_hex_digit c =
  if c >= '0' && c <= '9' then Some (Char.code c - Char.code '0')
  else if c >= 'a' && c <= 'f' then Some (Char.code c - Char.code 'a' + 10)
  else if c >= 'A' && c <= 'F' then Some (Char.code c - Char.code 'A' + 10)
  else None

let is_safe_segment_for_authorization segment =
  let n = String.length segment in
  let rec go index decoded_dots has_non_dot =
    if index >= n then has_non_dot || (decoded_dots <> 1 && decoded_dots <> 2)
    else
      match segment.[index] with
      | '.' -> go (index + 1) (decoded_dots + 1) has_non_dot
      | '\\' | ';' -> false
      | '%' -> (
          if index + 2 >= n then false
          else
            match
              ( decode_hex_digit segment.[index + 1],
                decode_hex_digit segment.[index + 2] )
            with
            | Some high, Some low -> (
                match Char.chr ((high lsl 4) lor low) with
                | '%' | '/' | '\\' | ';' -> false
                | '.' -> go (index + 3) (decoded_dots + 1) has_non_dot
                | _ -> go (index + 3) decoded_dots true)
            | _ -> false)
      | _ -> go (index + 1) decoded_dots true
  in
  go 0 0 false

let is_safe_for_authorization path =
  List.for_all is_safe_segment_for_authorization
    (String.split_on_char '/' path)

(* ---- proxy/execution_scope.rs (5) ---- *)

(* Dropping the scope unregisters the execution and closes the
   lifetime channel, cancelling remote reviews. *)
let execution_scope_drop token = [ "unregister_execution " ^ token ]

(* An unscoped proxy cannot establish the boundary: pending. *)
type decider_wait = Wait_for_scope_close | Wait_pending_forever

let wait_for_remote_policy_deciders = function
  | Some _ -> Wait_for_scope_close
  | None -> Wait_pending_forever

(* Scoping a scoped proxy is refused before registration;
   registration failure propagates; a fallback decider fills
   only an absent one; strict attachment allowlists drop the
   decider entirely so approvals cannot expand them. *)
let for_execution ~already_scoped ~register_ok ~has_policy_decider
    ~has_fallback_decider ~managed_allowed_domains_only =
  if already_scoped then
    Error "cannot scope an execution-scoped network proxy"
  else if not register_ok then Error "register_execution failed"
  else
    let decider = has_policy_decider || has_fallback_decider in
    Ok (decider && not managed_allowed_domains_only)

let revoke_credential_files = function
  | None -> []
  | Some token -> [ "revoke_execution_file_credentials " ^ token ]

let prepare_credential_file ~has_scope ~execution_live =
  if not has_scope then
    Error "credential files require an execution-scoped proxy"
  else if not execution_live then Error "credential file execution has ended"
  else Ok ()

(* ---- process_log_metadata.rs (1) ---- *)

(* Correlation metadata only; never authorizes requests.
   Executor identity comes from the executor, never controller. *)
type process_log_metadata = {
  log_thread_id : string option;
  log_tool_call_id : string option;
  log_executor_identity : (string * string) option;
}

let process_log_metadata_default =
  { log_thread_id = None; log_tool_call_id = None; log_executor_identity = None }

(* ---- registry + probes ---- *)

let deepened =
  [ "connection_lifecycle/scope.rs ConnectionLifecycle::new";
    "connection_lifecycle/scope.rs ConnectionLifecycle::guard";
    "connection_lifecycle/scope.rs ConnectionLifecycle::cancel";
    "connection_lifecycle/scope.rs ConnectionLifecycle::shutdown";
    "connection_lifecycle/service.rs CancelOnShutdown::new";
    "connection_lifecycle/service.rs CancelOnShutdown::serve";
    "connection_lifecycle/listeners.rs ProxyListeners::new";
    "connection_lifecycle/listeners.rs ProxyListeners::spawn";
    "connection_lifecycle/listeners.rs ProxyListeners::cancel";
    "connection_lifecycle/listeners.rs ProxyListeners::wait";
    "connection_lifecycle/listeners.rs ProxyListeners::shutdown";
    "request_cancellation.rs NetworkRequestCancellation::default";
    "request_cancellation.rs NetworkRequestCancellation::reason";
    "request_cancellation.rs NetworkRequestCancellation::record";
    "request_disconnect.rs NetworkRequestDisconnect::elapsed";
    "request_disconnect.rs track_http_request";
    "request_disconnect.rs HttpRequestGuard::drop";
    "reasons.rs REASON_DENIED";
    "reasons.rs REASON_METHOD_NOT_ALLOWED";
    "reasons.rs REASON_MITM_HOOK_DENIED";
    "reasons.rs REASON_MITM_REQUIRED";
    "reasons.rs REASON_NOT_ALLOWED";
    "reasons.rs REASON_NOT_ALLOWED_LOCAL";
    "reasons.rs REASON_POLICY_DENIED";
    "reasons.rs REASON_PROXY_DISABLED";
    "reasons.rs REASON_UNIX_SOCKET_UNSUPPORTED";
    "responses.rs text_response";
    "responses.rs json_response";
    "responses.rs blocked_header_value";
    "responses.rs blocked_message";
    "responses.rs blocked_text_response";
    "responses.rs blocked_message_with_policy";
    "responses.rs blocked_text_response_with_policy";
    "environment_policy.rs environment_policy_from_config";
    "environment_policy.rs apply_environment_policy";
    "network-policy-types effective_entries";
    "config.rs denied_domains";
    "config.rs upsert_domain_permission";
    "system_dns.rs ipv4_lookup";
    "system_dns.rs ipv6_lookup";
    "system_dns.rs txt_lookup";
    "system_dns.rs lookup_name (windows)";
    "system_dns.rs lookup_name (macos)";
    "authorization_path.rs is_safe_for_authorization";
    "authorization_path.rs is_safe_segment_for_authorization";
    "authorization_path.rs decode_hex_digit";
    "proxy/execution_scope.rs ExecutionScope::drop";
    "proxy/execution_scope.rs wait_for_remote_policy_deciders";
    "proxy/execution_scope.rs for_execution";
    "proxy/execution_scope.rs revoke_credential_files";
    "proxy/execution_scope.rs prepare_credential_file";
    "process_log_metadata.rs NetworkProxyProcessLogMetadata::default" ]

let deepened_count = List.length deepened

type probe = { probe_name : string; probe_passed : bool }

let base_config =
  { enabled = true;
    transparent_tcp = false;
    domains = None;
    review_domains = [];
    unix_sockets = None;
    allow_upstream_proxy = true;
    dangerously_allow_all_unix_sockets = None;
    allow_local_binding = None }

let base_policy =
  environment_policy_from_config base_config
    ~managed_allowed_domains_only:false

let normalize = String.lowercase_ascii

let negative_probes =
  let p name probe_passed = { probe_name = name; probe_passed } in
  [ p "guard after cancel is cancelled"
      (let l = connection_lifecycle_new () in
       ignore (connection_lifecycle_cancel l);
       connection_lifecycle_guard l = `Guard_cancelled);
    p "cancel is idempotent, second cancel signals nothing"
      (let l = connection_lifecycle_new () in
       connection_lifecycle_cancel l <> []
       && connection_lifecycle_cancel l = []);
    p "shutdown cancels then drains"
      (let l = connection_lifecycle_new () in
       connection_lifecycle_shutdown l
       = [ "drop cancel sender (signal shutdown)"; "await shutdown drain" ]);
    p "cancel-on-shutdown biased: cancelled guard never runs inner"
      (let ran = ref false in
       cancel_on_shutdown_serve (cancel_on_shutdown_new "inner")
         ~has_executor_guard:true ~guard_cancelled:true
         ~inner:(fun () -> ran := true; Ok ())
       = Serve_cancelled
       && not !ran);
    p "no executor guard runs inner directly (allowance kept)"
      (cancel_on_shutdown_serve (cancel_on_shutdown_new "inner")
         ~has_executor_guard:false ~guard_cancelled:true
         ~inner:(fun () -> Ok ())
       = Serve_inner (Ok ()));
    p "listeners cancel aborts after scope cancel"
      (let ls = proxy_listeners_new () in
       ignore (proxy_listeners_spawn ls);
       proxy_listeners_cancel ls
       = [ "drop cancel sender (signal shutdown)";
           "abort_all listener tasks" ]);
    p "listeners wait propagates first error"
      (proxy_listeners_wait [ Ok (); Error "join"; Error "later" ]
       = Error "join");
    p "listeners shutdown order cancel, join-set, scope"
      (let ls = proxy_listeners_new () in
       proxy_listeners_shutdown ls
       = [ "drop cancel sender (signal shutdown)";
           "abort_all listener tasks";
           "await listener join-set shutdown";
           "await shutdown drain" ]);
    p "cancellation first reason wins"
      (let c = request_cancellation_default () in
       request_cancellation_record c Timed_out;
       request_cancellation_record c Process_finished;
       request_cancellation_reason c = Some Timed_out);
    p "cancellation starts empty"
      (request_cancellation_reason (request_cancellation_default ()) = None);
    p "disconnect completed request publishes nothing"
      (let d = { elapsed_ms = None } in
       track_http_request d ~outcome:(`Completed 7) = 7
       && request_disconnect_elapsed d = None);
    p "disconnect abandoned publishes elapsed first-wins"
      (let d = { elapsed_ms = None } in
       ignore (track_http_request d ~outcome:(`Abandoned 42));
       disconnect_guard_drop d 99;
       request_disconnect_elapsed d = Some 42);
    p "disconnect negative elapsed clamps to zero"
      (let d = { elapsed_ms = None } in
       disconnect_guard_drop d (-5);
       request_disconnect_elapsed d = Some 0);
    p "reason constants verbatim"
      (reason_denied = "denied" && reason_policy_denied = "policy_denied"
       && reason_unix_socket_unsupported = "unix_socket_unsupported"
       && reason_not_allowed_local = "not_allowed_local");
    p "blocked header denylist vs allowlist"
      (blocked_header_value reason_denied = "blocked-by-denylist"
       && blocked_header_value reason_not_allowed = "blocked-by-allowlist"
       && blocked_header_value reason_not_allowed_local
          = "blocked-by-allowlist");
    p "blocked header unknown reason is generic policy"
      (blocked_header_value "something_else" = "blocked-by-policy"
       && blocked_header_value reason_policy_denied = "blocked-by-policy");
    p "blocked message proxy disabled verbatim"
      (blocked_message reason_proxy_disabled = "network proxy is disabled"
       && blocked_message "x" = "Request blocked by network policy.");
    p "blocked response is 403 with x-proxy-error"
      (let r = blocked_text_response reason_denied in
       r.status = 403
       && List.assoc_opt "x-proxy-error" r.resp_headers
          = Some "blocked-by-denylist");
    p "blocked builder failure falls back bare blocked"
      (let r = blocked_text_response ~builder_ok:false reason_denied in
       r.status = 200 && r.body = "blocked" && r.resp_headers = []);
    p "blocked with policy ignores details host and reason"
      (blocked_message_with_policy reason_not_allowed
         { details_reason = reason_denied;
           details_host = "evil.example";
           details_port = 443 }
       = "Domain not in allowlist.");
    p "text builder failure keeps body, drops status and headers"
      (let r = text_response ~builder_ok:false 403 "no" in
       r.status = 200 && r.body = "no" && r.resp_headers = []);
    p "json serialize failure falls back to empty object"
      (let r =
         json_response ~log:(fun _ _ -> ())
           ~serialize:(fun () -> Error "boom") ()
       in
       r.body = "{}" && r.status = 200);
    p "json builder failure discards serialized body"
      (let r =
         json_response ~builder_ok:false ~log:(fun _ _ -> ())
           ~serialize:(fun () -> Ok "{\"a\":1}") ()
       in
       r.body = "{}" && r.resp_headers = []);
    p "effective entries deny wins allow-then-deny"
      (effective_entries [ ("x.example", Domain_allow);
                           ("x.example", Domain_deny) ]
       = [ ("x.example", Domain_deny) ]);
    p "effective entries deny wins deny-then-allow"
      (effective_entries [ ("x.example", Domain_deny);
                           ("x.example", Domain_allow) ]
       = [ ("x.example", Domain_deny) ]);
    p "denied domains excludes allow-only, includes collapsed deny"
      (denied_domains [ ("a.example", Domain_allow);
                        ("b.example", Domain_allow);
                        ("b.example", Domain_deny) ]
       = Some [ "b.example" ]);
    p "upsert removes every normalized match, appends raw host"
      (upsert_domain_permission
         [ ("X.Example", Domain_allow); ("x.example", Domain_allow) ]
         "x.EXAMPLE" Domain_deny ~normalize
       = [ ("x.EXAMPLE", Domain_deny) ]);
    p "environment policy requires_proxy follows enabled"
      ((environment_policy_from_config
          { base_config with enabled = false }
          ~managed_allowed_domains_only:true)
         .requires_proxy
       = false);
    p "apply keeps controller denial over owner allow"
      (let config =
         { base_config with
           domains = Some [ ("x.example", Domain_deny) ] }
       in
       let policy =
         { base_policy with
           policy_domains = Some [ ("x.example", Domain_allow) ] }
       in
       let applied = apply_environment_policy policy config ~normalize in
       Option.bind applied.domains denied_domains = Some [ "x.example" ]);
    p "apply review domains union, ascii-case dedupe"
      (let config = { base_config with review_domains = [ "A.example" ] } in
       let policy =
         { base_policy with
           policy_review_domains = [ "a.EXAMPLE"; "b.example" ] }
       in
       (apply_environment_policy policy config ~normalize).review_domains
       = [ "A.example"; "b.example" ]);
    p "apply socket grant needs both sides"
      (let config =
         { base_config with
           unix_sockets = Some [ ("/run/a.sock", Socket_allow) ];
           dangerously_allow_all_unix_sockets = Some false }
       in
       let policy =
         { base_policy with
           policy_unix_sockets =
             Some [ ("/run/a.sock", Socket_allow);
                    ("/run/b.sock", Socket_allow) ] }
       in
       (apply_environment_policy policy config ~normalize).unix_sockets
       = Some [ ("/run/a.sock", Socket_allow) ]);
    p "apply socket deny beats allow-all on either side"
      (let config =
         { base_config with
           unix_sockets = Some [ ("/run/a.sock", Socket_deny) ];
           dangerously_allow_all_unix_sockets = Some true }
       in
       let policy =
         { base_policy with
           policy_dangerously_allow_all_unix_sockets = true }
       in
       let applied = apply_environment_policy policy config ~normalize in
       applied.dangerously_allow_all_unix_sockets = Some false
       && applied.unix_sockets = Some [ ("/run/a.sock", Socket_deny) ]);
    p "apply duplicate socket path collapses last-wins deny"
      (let config =
         { base_config with
           unix_sockets =
             Some [ ("/run/a.sock", Socket_allow);
                    ("/run/a.sock", Socket_deny) ];
           dangerously_allow_all_unix_sockets = Some true }
       in
       let policy =
         { base_policy with
           policy_unix_sockets = Some [ ("/run/a.sock", Socket_allow) ] }
       in
       (apply_environment_policy policy config ~normalize).unix_sockets
       = Some [ ("/run/a.sock", Socket_deny) ]);
    p "apply duplicate socket deny-then-allow is map allow"
      (collapse_socket_entries
         [ ("/run/a.sock", Socket_deny); ("/run/a.sock", Socket_allow) ]
       = [ ("/run/a.sock", Socket_allow) ]);
    p "apply upstream proxy needs both grants"
      (let policy = { base_policy with policy_allow_upstream_proxy = false } in
       not
         (apply_environment_policy policy base_config ~normalize)
           .allow_upstream_proxy);
    p "apply local binding either denial wins, single grant stands"
      (let config = { base_config with allow_local_binding = Some true } in
       let denied =
         { base_policy with policy_allow_local_binding = Some false }
       in
       let unset = { base_policy with policy_allow_local_binding = None } in
       (apply_environment_policy denied config ~normalize)
         .allow_local_binding
       = Some false
       && (apply_environment_policy unset config ~normalize)
            .allow_local_binding
          = Some true);
    p "system dns ipv4 lookup drops v6, keeps order"
      (system_dns_ipv4_lookup
         [ Resolved_v6 "::1"; Resolved_v4 "127.0.0.1"; Resolved_v4 "10.0.0.1" ]
       = [ "127.0.0.1"; "10.0.0.1" ]);
    p "system dns ipv6 lookup drops v4"
      (system_dns_ipv6_lookup [ Resolved_v4 "127.0.0.1"; Resolved_v6 "::1" ]
       = [ "::1" ]);
    p "system dns txt refused unsupported"
      (system_dns_txt_lookup ()
       = Error
           ( "Unsupported",
             "the system address resolver does not support TXT lookups" ));
    p "windows lookup name made absolute, dots collapsed"
      (system_dns_lookup_name_windows "host" = "host."
       && system_dns_lookup_name_windows "host..." = "host."
       && system_dns_lookup_name_windows "" = ".");
    p "macos lookup name unchanged"
      (system_dns_lookup_name_macos "host" = "host");
    p "authorization path rejects encoded slash and backslash"
      (not (is_safe_for_authorization "/a%2fb")
       && not (is_safe_for_authorization "/a%5cb")
       && not (is_safe_for_authorization "/a\\b"));
    p "authorization path rejects semicolon plain and encoded"
      (not (is_safe_for_authorization "/a;b")
       && not (is_safe_for_authorization "/a%3bb"));
    p "authorization path rejects dot segments plain and encoded"
      (not (is_safe_for_authorization "/./a")
       && not (is_safe_for_authorization "/%2e%2e/a")
       && not (is_safe_for_authorization "/.%2e/a"));
    p "authorization path rejects malformed percent and encoded percent"
      (not (is_safe_for_authorization "/a%2")
       && not (is_safe_for_authorization "/a%zz")
       && not (is_safe_for_authorization "/a%25b"));
    p "authorization path allows encoded non-dot and three dots"
      (is_safe_for_authorization "/a%20b/..."
       && is_safe_for_authorization "/v1/models");
    p "for_execution refuses re-scoping before registration"
      (for_execution ~already_scoped:true ~register_ok:false
         ~has_policy_decider:true ~has_fallback_decider:false
         ~managed_allowed_domains_only:false
       = Error "cannot scope an execution-scoped network proxy");
    p "for_execution managed allowlist drops decider"
      (for_execution ~already_scoped:false ~register_ok:true
         ~has_policy_decider:true ~has_fallback_decider:true
         ~managed_allowed_domains_only:true
       = Ok false);
    p "for_execution fallback fills only absent decider"
      (for_execution ~already_scoped:false ~register_ok:true
         ~has_policy_decider:false ~has_fallback_decider:true
         ~managed_allowed_domains_only:false
       = Ok true);
    p "wait for deciders unscoped stays pending"
      (wait_for_remote_policy_deciders None = Wait_pending_forever
       && wait_for_remote_policy_deciders (Some "scope")
          = Wait_for_scope_close);
    p "revoke credential files unscoped is noop"
      (revoke_credential_files None = []
       && revoke_credential_files (Some "tok") <> []);
    p "prepare credential file requires live scope"
      (prepare_credential_file ~has_scope:false ~execution_live:true
       = Error "credential files require an execution-scoped proxy"
       && prepare_credential_file ~has_scope:true ~execution_live:false
          = Error "credential file execution has ended") ]

let negative_probes_pass =
  List.for_all (fun probe -> probe.probe_passed) negative_probes
