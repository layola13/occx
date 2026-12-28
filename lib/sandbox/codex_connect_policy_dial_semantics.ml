(* Completeness deepening round 11: plan-only residual /
   network-proxy connect-policy dial surface (2026-12-24).

   Census at 02334041 vs upstream 52baeae: remaining plan-only 0
   (round 4); connect_policy.rs (520 lines; 301 non-test) was
   only reached through renamed projections
   (codex_proxy_config_dial_policy dial_policy_for_target /
   dial_attempt_decision / resolved_targets_denied summaries,
   round-9/10 DialPolicy extension presence).  Its connector
   bodies -- ResolvedTargetsDenied::caused chain walk,
   DialPolicy::new/for_target/authorization,
   TargetCheckedTcpConnector::new/serve (ProxyAddress bypass,
   transport-context target read, attempts bitmask,
   BLOCKED-only audit+record+ResolvedTargetsDenied conversion),
   TargetCheckedStreamConnector::connect (resolved-target /
   non-public gate order, PermissionDenied wording, attempt
   bits, real dial), allows_non_public_target (local-binding
   read, target/addr match, host_blocked_with_local_binding),
   is_non_public_target, target_matches_non_public_addr -- had
   no executable semantic body under the upstream names.

   Host effects enter as injected inputs at the upstream call
   boundary: TcpConnector serve (with SystemDnsResolver on
   macOS/Windows as a decision flag), transport-context read,
   state resolved_target_blocked / allow_local_binding /
   host_blocked_with_local_binding, audit emit, blocked record,
   tokio TcpStream::connect.  is_non_public_ip and normalize_host
   are reused copy-style from existing occx modules; audit /
   blocked-record shapes from rounds 7/8.  No ococ library
   linking; ococ has no network proxy (overlap registered
   only).  Live dial/DNS execution and the macOS/Windows
   SystemDnsResolver arm remain unverified on this Linux host
   (platform_verified = false), not claimed executed. *)

let platform_verified = false

module A = Codex_network_policy_audit_transaction_semantics
module Dm = Codex_domain_matcher
module R = Codex_network_proxy_runtime_semantics
module Sdp = Codex_seccomp_domain_policy

let normalize_host = Dm.normalize_host
let is_non_public_ip ip =
  match R.parse_ip_addr ip with
  | Some parsed -> Sdp.is_non_public_ip parsed
  | None -> false

let blocked = 1
let dialed = 2

(* ---- ResolvedTargetsDenied ---- *)

let resolved_targets_denied_message =
  "all resolved addresses were blocked by network policy"

(* Error chain projection: each link knows whether it is the
   ResolvedTargetsDenied type (downcast) and its source. *)
type error_link = {
  error_is_resolved_targets_denied : bool;
  error_message : string;
  error_source : error_link option;
}

let rec resolved_targets_denied_caused = function
  | None -> false
  | Some error ->
      error.error_is_resolved_targets_denied
      || resolved_targets_denied_caused error.error_source

(* ---- DialPolicy ---- *)

type host = Name of string | Address of string (* canonical IP *)

type host_with_port = { target_host : host; target_port : int }

let host_to_string = function Name name -> name | Address ip -> ip

type dial_policy = {
  policy_target : host_with_port;
  policy_authorization : R.host_authorization;
  policy_protocol : A.network_protocol;
  policy_client : string option;
  policy_method : string option;
}

(* NetworkPolicyRequest projection read by DialPolicy::new. *)
type network_policy_request = {
  request_protocol : A.network_protocol;
  request_client_addr : string option;
  request_method : string option;
}

let dial_policy_new target authorization request =
  { policy_target = target; policy_authorization = authorization;
    policy_protocol = request.request_protocol;
    policy_client = request.request_client_addr;
    policy_method = request.request_method }

let trim_end_dots s =
  let rec go n = if n > 0 && s.[n - 1] = '.' then go (n - 1) else n in
  String.sub s 0 (go (String.length s))

let eq_ignore_ascii_case a b =
  String.lowercase_ascii a = String.lowercase_ascii b

(* DialPolicy::for_target: extension lookup + scoped match.
   MITM can drop the DNS root dot; SOCKS5 name-encoded IPv4
   literal matches the rebuilt IP authority (IPv4 only). *)
let dial_policy_for_target extension target =
  match extension with
  | None -> None
  | Some policy ->
      if policy.policy_target.target_port <> target.target_port then None
      else
        let matches =
          match (policy.policy_target.target_host, target.target_host) with
          | Name a, Name b ->
              eq_ignore_ascii_case (trim_end_dots a) (trim_end_dots b)
          | Name name, Address ip
            when policy.policy_protocol = A.Socks5_tcp ->
              Dm.parse_ipv4 (trim_end_dots name) <> None
              && trim_end_dots name = ip
          | a, b -> a = b
        in
        if matches then Some policy else None

let dial_policy_authorization extension target =
  match dial_policy_for_target extension target with
  | Some policy -> policy.policy_authorization
  | None -> R.Require_allowlist

(* ---- non-public target predicates ---- *)

let is_non_public_target = function
  | Address ip -> is_non_public_ip ip
  | Name name -> eq_ignore_ascii_case (trim_end_dots name) "localhost"

let is_loopback_ip ip =
  match Dm.parse_ipv4 ip with
  | Some _ -> String.length ip >= 4 && String.sub ip 0 4 = "127."
  | None -> ip = "::1"

let target_matches_non_public_addr host addr =
  match host with
  | Address ip -> ip = addr
  | Name name ->
      eq_ignore_ascii_case (trim_end_dots name) "localhost"
      && is_loopback_ip addr

(* ---- connector host effects ---- *)

type io_error = { io_kind : string; io_message : string }

type connect_ops = {
  (* state.resolved_target_blocked(host, ip, authorization) *)
  resolved_target_blocked :
    string -> string -> R.host_authorization -> (bool, string) result;
  (* state.allow_local_binding() *)
  allow_local_binding : unit -> (bool, string) result;
  (* state.host_blocked_with_local_binding(host, port, None, auth) *)
  host_blocked_with_local_binding :
    string -> int -> R.host_authorization ->
    (R.host_block_decision, string) result;
  (* tokio::net::TcpStream::connect(addr) *)
  tcp_connect : string * int -> (string, io_error) result;
  (* emit_block_decision_audit_event(state, args) *)
  emit_block_audit : A.block_decision_audit_event_args -> unit;
  (* state.record_blocked(BlockedRequest::new(args)) -- result
     deliberately ignored upstream (let _ =). *)
  record_blocked : R.blocked_request_args -> (unit, string) result;
}

let default_connect_ops =
  { resolved_target_blocked = (fun _ _ _ -> Ok false);
    allow_local_binding = (fun () -> Ok false);
    host_blocked_with_local_binding =
      (fun _ _ _ -> Ok (R.Blocked R.Not_allowed));
    tcp_connect = (fun (ip, port) -> Ok (Printf.sprintf "%s:%d" ip port));
    emit_block_audit = (fun _ -> ());
    record_blocked = (fun _ -> Ok ()) }

(* TargetCheckedStreamConnector *)
type target_checked_stream_connector = {
  stream_authorization : R.host_authorization;
  stream_attempts : int ref;
  stream_target : host_with_port;
}

let allows_non_public_target ops connector addr_ip =
  match ops.allow_local_binding () with
  | Error e -> Error ("read network proxy config: " ^ e)
  | Ok true -> Ok true
  | Ok false ->
      if
        not
          (target_matches_non_public_addr connector.stream_target.target_host
             addr_ip)
      then Ok false
      else
        (match
           ops.host_blocked_with_local_binding
             (host_to_string connector.stream_target.target_host)
             connector.stream_target.target_port
             connector.stream_authorization
         with
         | Ok decision -> Ok (decision = R.Allowed)
         | Error e -> Error ("evaluate network proxy target: " ^ e))

(* TcpStreamConnector::connect for one resolved address. *)
let stream_connect ops connector (addr_ip, addr_port) =
  let gate =
    match
      ops.resolved_target_blocked
        (host_to_string connector.stream_target.target_host)
        addr_ip connector.stream_authorization
    with
    | Error _ as e -> e
    | Ok true -> Ok true
    | Ok false ->
        if is_non_public_ip addr_ip then
          (match allows_non_public_target ops connector addr_ip with
           | Ok allowed -> Ok (not allowed)
           | Error _ as e -> e)
        else Ok false
  in
  match gate with
  | Error e -> Error { io_kind = "Other"; io_message = e }
  | Ok true ->
      connector.stream_attempts := !(connector.stream_attempts) lor blocked;
      Error
        { io_kind = "PermissionDenied";
          io_message = "network target rejected by policy" }
  | Ok false ->
      connector.stream_attempts := !(connector.stream_attempts) lor dialed;
      ops.tcp_connect (addr_ip, addr_port)

(* ---- TargetCheckedTcpConnector::serve ---- *)

type serve_input = {
  input_has_proxy_address : bool;
  (* try_ref_into_transport_ctx().host_with_port() *)
  input_target : (host_with_port option, string) result;
  input_dial_policy : dial_policy option;
  (* resolved addresses the inner TcpConnector will dial, in
     order; the first success wins, as in rama's connector. *)
  input_resolved_addrs : (string * int) list;
}

type serve_outcome =
  | Serve_connected of string
  | Serve_error of io_error
  | Serve_resolved_targets_denied

(* cfg(any(target_os = "macos", windows)): SystemDnsResolver. *)
let uses_system_dns_resolver ~on_macos ~on_windows = on_macos || on_windows

let target_checked_serve ops ~on_macos:_ ~on_windows:_ input =
  if input.input_has_proxy_address then
    (* ProxyAddress present: plain TcpConnector, no policy gate. *)
    match input.input_resolved_addrs with
    | [] ->
        Serve_error
          { io_kind = "Other"; io_message = "no resolved addresses" }
    | addr :: _ -> (
        match ops.tcp_connect addr with
        | Ok stream -> Serve_connected stream
        | Error e -> Serve_error e)
  else
    match input.input_target with
    | Error e ->
        Serve_error
          { io_kind = "Other";
            io_message = "read network target: " ^ e }
    | Ok None ->
        Serve_error
          { io_kind = "Other";
            io_message = "network target is missing a port" }
    | Ok (Some target) ->
        let policy = dial_policy_for_target input.input_dial_policy target in
        let attempts = ref 0 in
        let connector =
          { stream_authorization =
              (match policy with
               | Some p -> p.policy_authorization
               | None -> R.Require_allowlist);
            stream_attempts = attempts; stream_target = target }
        in
        let rec dial = function
          | [] ->
              Error
                { io_kind = "Other";
                  io_message = "no resolved addresses" }
          | addr :: rest -> (
              match stream_connect ops connector addr with
              | Ok stream -> Ok stream
              | Error e -> (
                  match rest with [] -> Error e | _ -> dial rest))
        in
        (match dial input.input_resolved_addrs with
         | Ok stream -> Serve_connected stream
         | Error e ->
             if !attempts = blocked then
               match policy with
               | None -> Serve_error e
               | Some policy ->
                   let host =
                     normalize_host
                       (host_to_string policy.policy_target.target_host)
                   in
                   ops.emit_block_audit
                     { A.block_source = A.Baseline_policy;
                       A.block_reason = A.reason_policy_denied;
                       A.block_protocol = policy.policy_protocol;
                       A.block_server_address = host;
                       A.block_server_port =
                         policy.policy_target.target_port;
                       A.block_method = policy.policy_method;
                       A.block_client_addr = policy.policy_client };
                   let _ =
                     ops.record_blocked
                       { R.args_host = host;
                         R.args_reason = A.reason_policy_denied;
                         R.args_client = policy.policy_client;
                         R.args_method = policy.policy_method;
                         R.args_mode = None;
                         R.args_protocol =
                           A.as_policy_protocol policy.policy_protocol;
                         R.args_decision =
                           Some A.policy_decision_deny;
                         R.args_source =
                           Some
                             (A.network_decision_source_as_str
                                A.Baseline_policy);
                         R.args_port =
                           Some policy.policy_target.target_port }
                   in
                   Serve_resolved_targets_denied
             else Serve_error e)

let deepened_bodies =
  [ "ResolvedTargetsDenied::caused"; "DialPolicy::new";
    "DialPolicy::for_target"; "DialPolicy::authorization";
    "TargetCheckedTcpConnector::new";
    "TargetCheckedTcpConnector::serve";
    "TargetCheckedStreamConnector::connect";
    "TargetCheckedStreamConnector::allows_non_public_target";
    "is_non_public_target"; "target_matches_non_public_addr" ]

let deepened_count = List.length deepened_bodies
