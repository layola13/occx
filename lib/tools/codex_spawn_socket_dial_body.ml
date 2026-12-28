(* Live spawn/socket body semantics, round 15 (tools side).
   Deepens the host-wiring long tail registered after round 14:
   the actual dial/bind/spawn decision bodies beneath round 9-11
   state machines, transcribed as executable machines over
   injected results. Nothing is spawned, bound, connected or
   resolved here (hard rule to 2026-12-24 07:36 CST); the
   integrator wires these decisions to real syscalls.

   Upstream, by section:
   1. websocket-client/src/lib.rs -- WebSocketConnector (TLS
      mode, TCP_NODELAY, account binding), connect /
      connect_loopback_direct, connect_with_route order
      (URL parse, network-policy permit, cookie insertion,
      proxy-route resolution, dial, response-cookie capture on
      success AND rejected upgrade, routing affinity),
      WebSocketConnection Stream/Sink revocation semantics,
      network_policy_denial downcast recovery.
   2. websocket-client/src/dialer.rs -- proxy-route dispatch
      (TransportDefault / Direct / Proxy with and without
      NO_PROXY, windows 407 reconnect), ProxyEndpoint::parse
      (https proxy port preservation), websocket_host/port
      defaults, host_port IPv6 bracketing, loopback address
      filtering, Happy Eyeballs connect (250 ms stagger,
      preferred/alternate family interleave, error-driven
      acceleration, last-error surfacing).
   3. uds/src/lib.rs + daemon_directory.rs -- private socket
      directory preparation (0700 exact mode, symlink_metadata
      not-a-directory wording, windows owner/DACL rejection),
      stale socket path detection (unix file-type vs windows
      existence), connect InvalidInput canonicalize-and-retry
      for over-long sun_path, windows shutdown flush-then-
      Shutdown::Write, spawn_blocking error wording.
   4. utils/pty spawn/wait edges beneath Codex_process_socket_host_body /
      Codex_pty_spawn_contract: wait-status decoding, process-group
      signal escalation timeline over injected liveness polls,
      PATH search over an injected filesystem predicate, fd
      inheritance plan, environment construction order.
   5. tungstenite frame layer (the socket body exec-server
      and MCP streamable-HTTP ride on): frame header
      encode/decode, masking, length tiers, close-code
      classification, fragmentation reassembly decisions.

   ococ reuse (copy-style, no ocaml_opencode_lib link):
   Codex_process_socket_host_body (spawn plans, listener steps),
   Codex_effect_execution_machines (socket task arms, keepalive),
   Codex_pty_spawn_contract (caps/grace constants) and the ococ
   forkpty engine already carried by Codex_exec are reused
   unchanged; ococ lib/websocket.ml / http_engine.ml are
   opencode-shaped and not reused. No credential-shaped
   constant is transcribed: cookie handling is presence /
   absence decisions only, proxy URLs are opaque strings
   redacted in every rendering below. *)

module Wiring = Codex_process_socket_host_body
module Effect = Codex_effect_execution_machines
module Pty = Codex_pty_spawn_contract

(* ============================================================ *)
(* 1. websocket-client connector                                *)
(* ============================================================ *)

type tls_mode =
  | Tls_explicit_codex (* native roots + configured custom CA *)
  | Tls_rustls_supplied (* caller-provided rustls config *)
  | Tls_tungstenite_default (* dialer builds its own; HTTPS
                               proxy tunnel still builds Codex
                               TLS (dialer.rs) *)

type tcp_nodelay = Nodelay_default | Nodelay_enabled

type connector = {
  tls_mode : tls_mode;
  tcp_nodelay : tcp_nodelay;
  has_account_binding : bool;
}

let connector_new =
  { tls_mode = Tls_explicit_codex;
    tcp_nodelay = Nodelay_default;
    has_account_binding = false }

let connector_with_tcp_nodelay c = { c with tcp_nodelay = Nodelay_enabled }

(* with_account_binding: None when the factory policy cannot
   bind the captured account policy; TLS mode and nodelay are
   carried over unchanged either way. *)
let connector_with_account_binding c ~policy_binds =
  if policy_binds then Some { c with has_account_binding = true } else None

let disable_nagle c = c.tcp_nodelay = Nodelay_enabled

(* is_loopback_destination: host must exist; brackets are
   stripped for the IP parse but the localhost comparison is
   against the raw host, ASCII case-insensitive. *)
let strip_brackets host =
  let n = String.length host in
  if n >= 2 && host.[0] = '[' && host.[n - 1] = ']' then
    String.sub host 1 (n - 2)
  else host

let parse_ipv4 s =
  match String.split_on_char '.' s with
  | [ a; b; c; d ] ->
      let part x =
        if x = "" || String.length x > 3 then None
        else if
          String.for_all (fun ch -> ch >= '0' && ch <= '9') x
          && (String.length x = 1 || x.[0] <> '0')
        then
          let v = int_of_string x in
          if v <= 255 then Some v else None
        else None
      in
      (match (part a, part b, part c, part d) with
       | Some a, Some b, Some c, Some d -> Some (a, b, c, d)
       | _ -> None)
  | _ -> None

let ipv4_is_loopback (a, _, _, _) = a = 127

let ipv6_is_loopback s =
  let s = String.lowercase_ascii s in
  s = "::1" || s = "0:0:0:0:0:0:0:1"

let is_loopback_host host =
  String.lowercase_ascii host = "localhost"
  ||
  let ip = strip_brackets host in
  match parse_ipv4 ip with
  | Some quad -> ipv4_is_loopback quad
  | None -> ipv6_is_loopback ip

let is_loopback_destination = function
  | None -> false
  | Some host -> is_loopback_host host

let loopback_direct_denied =
  ( "PermissionDenied",
    "direct WebSocket connections require a loopback destination" )

let invalid_websocket_url = ("InvalidInput", "invalid WebSocket URL")

(* connect_with_route step order. The permit is acquired
   BEFORE the cookie header is touched and before the proxy
   route resolves; the route future is awaited inside the
   permit; response cookies are captured on Ok and on an
   HTTP-error (rejected upgrade) alike, never on other
   errors; routing affinity is read only from a successful
   handshake response. *)
type connect_step =
  | Parse_request_url
  | Acquire_network_permit
  | Insert_cookie_header_if_absent
  | Await_proxy_route
  | Dial
  | Capture_response_cookies
  | Capture_routing_affinity
  | Wrap_connection_with_permit

let connect_steps =
  [ Parse_request_url; Acquire_network_permit;
    Insert_cookie_header_if_absent; Await_proxy_route; Dial;
    Capture_response_cookies; Capture_routing_affinity;
    Wrap_connection_with_permit ]

type dial_outcome =
  | Dial_ok
  | Dial_http_rejected (* WebSocketError::Http *)
  | Dial_other_error

let capture_cookies_on = function
  | Dial_ok | Dial_http_rejected -> true
  | Dial_other_error -> false

let capture_affinity_on = function Dial_ok -> true | _ -> false

let insert_cookie_header ~request_has_cookie ~store_has_cookies =
  (not request_has_cookie) && store_has_cookies

(* connect() resolves the route through the factory;
   connect_loopback_direct skips proxy settings entirely but
   application destination policy (the permit) still applies,
   and the loopback host check happens before any of it. *)
type connect_entry = Connect_via_factory | Connect_loopback_direct

let entry_route_source = function
  | Connect_via_factory -> `Factory_resolved
  | Connect_loopback_direct -> `Ready_direct

let entry_loopback_gate = function
  | Connect_via_factory -> `No_gate
  | Connect_loopback_direct -> `Host_must_be_loopback

(* Tracing suppression is scoped to each dial poll: the
   serialized upgrade request is never traced. *)
let dial_trace_suppressed_per_poll = true

(* network_policy_denial: only an Io error whose inner error
   downcasts to NetworkPolicyDenied is recovered; every other
   shape is None, and callers must not retry a denial. *)
type ws_error_shape =
  | Ws_io_with_policy_denial
  | Ws_io_plain
  | Ws_http_rejected
  | Ws_connection_closed
  | Ws_url_error of string
  | Ws_tls_error

let network_policy_denial = function
  | Ws_io_with_policy_denial -> Some `Denied
  | _ -> None

let policy_error_kind = "PermissionDenied"

(* ---- WebSocketConnection revocation semantics ---- *)

(* Read and write hold independent revoked futures so split
   halves keep both wakers; either direction observing
   revocation drops the inner stream for both. *)
type connection_state = {
  inner_present : bool;
  read_terminated : bool;
  permit_revoked : bool;
}

let connection_new =
  { inner_present = true; read_terminated = false; permit_revoked = false }

type poll_result =
  | Poll_ready_message
  | Poll_ready_none
  | Poll_pending
  | Poll_ready_policy_error
  | Poll_ready_connection_closed
  | Poll_ready_ok

(* Stream::poll_next: terminated short-circuits to Ready(None)
   forever; a policy failure yields exactly one Err item and
   then terminates; inner Ready(None) also terminates. *)
let poll_next state ~inner =
  if state.read_terminated then (state, Poll_ready_none)
  else if state.permit_revoked then
    ( { state with inner_present = false; read_terminated = true },
      Poll_ready_policy_error )
  else if not state.inner_present then
    ({ state with read_terminated = true }, Poll_ready_none)
  else
    match inner with
    | Poll_ready_none ->
        ({ state with read_terminated = true }, Poll_ready_none)
    | other -> (state, other)

(* Sink poll_ready/flush: policy first, then inner; a dropped
   inner is ConnectionClosed. poll_close differs: dropped
   inner is Ok(()) -- closing an already-revoked connection
   succeeds. start_send checks the permit synchronously
   (no revoked-future poll) before touching the inner. *)
let sink_poll state ~inner =
  if state.permit_revoked then
    ({ state with inner_present = false }, Poll_ready_policy_error)
  else if not state.inner_present then (state, Poll_ready_connection_closed)
  else (state, inner)

let sink_poll_close state ~inner =
  if state.permit_revoked then
    ({ state with inner_present = false }, Poll_ready_policy_error)
  else if not state.inner_present then (state, Poll_ready_ok)
  else (state, inner)

let sink_start_send state =
  if state.permit_revoked then
    ({ state with inner_present = false }, Poll_ready_policy_error)
  else if not state.inner_present then (state, Poll_ready_connection_closed)
  else (state, Poll_ready_ok)

(* ============================================================ *)
(* 2. dialer: proxy-route dispatch                              *)
(* ============================================================ *)

type proxy_route =
  | Route_transport_default
  | Route_direct
  | Route_proxy of { url : string; no_proxy : string option }

(* Debug rendering redacts both fields unconditionally. *)
let proxy_route_debug = function
  | Route_transport_default -> "TransportDefault"
  | Route_direct -> "Direct"
  | Route_proxy _ -> "Proxy { url: \"<redacted>\", no_proxy: \"<redacted>\" }"

type dial_plan =
  | Dial_tungstenite_default (* env proxy resolution inside *)
  | Dial_direct_tcp
  | Dial_via_proxy of string (* explicit CONNECT path *)
  | Dial_tungstenite_then_proxy_fallback of string
    (* NO_PROXY present: tungstenite applies full NO_PROXY
       semantics first; only UnsupportedProxyScheme (HTTPS
       proxy URL it cannot parse, raised after the bypass
       decision) retries through the explicit path *)

let dial_plan_of_route ~windows_env_selected_http_no_auth_same route =
  match route with
  | Route_transport_default -> Dial_tungstenite_default
  | Route_direct -> Dial_direct_tcp
  | Route_proxy { url; no_proxy = None } -> Dial_via_proxy url
  | Route_proxy { url; no_proxy = Some _ } ->
      (* Windows only: when the env-selected proxy is plain
         HTTP, unauthenticated and identical to the route,
         go explicit so a 407 can be retried with OS auth. *)
      if windows_env_selected_http_no_auth_same then Dial_via_proxy url
      else Dial_tungstenite_then_proxy_fallback url

type fallback_outcome =
  | Fallback_ok
  | Fallback_unsupported_proxy_scheme
  | Fallback_other_error

let fallback_decision = function
  | Fallback_ok -> `Return_stream
  | Fallback_unsupported_proxy_scheme -> `Retry_explicit_proxy
  | Fallback_other_error -> `Return_error

(* Windows 407 reconnect: only plain-HTTP proxy, no proxy
   auth already present, and the exact CONNECT failure
   message; the tunnel is rebuilt by the OS-auth helper. *)
let windows_407_retry ~scheme_http ~proxy_has_auth ~message =
  scheme_http && (not proxy_has_auth)
  && message = "HTTP CONNECT failed with status 407"

(* ---- ProxyEndpoint::parse ---- *)

let invalid_proxy_config = ("Url", "InvalidProxyConfig(\"<redacted>\")")

(* Split scheme://authority[/path]; returns scheme, host,
   explicit port. Deliberately small: the full URL grammar
   is the url crate's, the decisions transcribed are the
   scheme/port ones dialer.rs makes. *)
let split_url url =
  match String.index_opt url ':' with
  | None -> None
  | Some i ->
      let scheme = String.lowercase_ascii (String.sub url 0 i) in
      let rest = String.sub url (i + 1) (String.length url - i - 1) in
      if String.length rest < 2 || String.sub rest 0 2 <> "//" then None
      else
        let authority_and_path = String.sub rest 2 (String.length rest - 2) in
        let authority =
          match String.index_opt authority_and_path '/' with
          | Some j -> String.sub authority_and_path 0 j
          | None -> authority_and_path
        in
        (* strip userinfo: last '@' wins *)
        let authority =
          match String.rindex_opt authority '@' with
          | Some j ->
              String.sub authority (j + 1) (String.length authority - j - 1)
          | None -> authority
        in
        if authority = "" then None
        else if authority.[0] = '[' then
          match String.index_opt authority ']' with
          | None -> None
          | Some j ->
              let host = String.sub authority 0 (j + 1) in
              let tail =
                String.sub authority (j + 1)
                  (String.length authority - j - 1)
              in
              if tail = "" then Some (scheme, host, None)
              else if tail.[0] = ':' then
                let p = String.sub tail 1 (String.length tail - 1) in
                (match int_of_string_opt p with
                 | Some port when port >= 0 && port <= 65535 ->
                     Some (scheme, host, Some port)
                 | _ -> None)
              else None
        else
          match String.rindex_opt authority ':' with
          | Some j ->
              let host = String.sub authority 0 j in
              let p =
                String.sub authority (j + 1)
                  (String.length authority - j - 1)
              in
              if host = "" then None
              else
                (match int_of_string_opt p with
                 | Some port when port >= 0 && port <= 65535 ->
                     Some (scheme, host, Some port)
                 | _ -> None)
          | None -> Some (scheme, authority, None)

let known_default_port = function
  | "http" | "ws" -> Some 80
  | "https" | "wss" -> Some 443
  | _ -> None

type proxy_endpoint = { proxy_host : string; proxy_port : int; proxy_tls : bool }

(* https proxy: capture port_or_known_default (443) BEFORE
   rewriting the scheme to http, or URL normalization would
   discard it and imply 80. Unsupported schemes surface as
   UnsupportedProxyScheme, everything else collapses to the
   redacted InvalidProxyConfig. *)
let parse_proxy_endpoint url =
  match split_url url with
  | None -> Error invalid_proxy_config
  | Some (scheme, host, port) -> (
      match scheme with
      | "http" ->
          Ok
            { proxy_host = host;
              proxy_port = Option.value port ~default:80;
              proxy_tls = false }
      | "https" ->
          Ok
            { proxy_host = host;
              proxy_port = Option.value port ~default:443;
              proxy_tls = true }
      | _ -> Error ("Url", "UnsupportedProxyScheme"))

(* Proxy TLS: reuse the connector TLS config when present,
   else build Codex TLS (custom CA) even under
   TungsteniteDefault; an unparseable proxy host is
   TlsError::InvalidDnsName, a handshake failure is Io. *)
let proxy_tls_config_source = function
  | Tls_explicit_codex | Tls_rustls_supplied -> `Connector_config
  | Tls_tungstenite_default -> `Build_codex_tls

let invalid_dns_name_error = ("Tls", "InvalidDnsName")

(* ---- websocket host/port ---- *)

let websocket_host = function
  | None -> Error ("Url", "NoHostName")
  | Some host -> Ok host

let websocket_port ~scheme ~explicit_port =
  match explicit_port with
  | Some p -> Ok p
  | None -> (
      match scheme with
      | Some "ws" -> Ok 80
      | Some "wss" -> Ok 443
      | _ -> Error ("Url", "UnsupportedUrlScheme"))

let host_port host port =
  if String.contains host ':' && not (String.starts_with ~prefix:"[" host)
  then Printf.sprintf "[%s]:%d" host port
  else Printf.sprintf "%s:%d" host port

(* ============================================================ *)
(* 2b. Happy Eyeballs TCP connect                               *)
(* ============================================================ *)

let happy_eyeballs_delay_ms = 250

type socket_addr = { ip : string; port : int; is_ipv4 : bool }

(* Interleave: first address is attempted immediately; the
   remainder splits into preferred (same family as first)
   and alternate queues, then alternates one-for-one starting
   with the alternate family. *)
let happy_eyeballs_order = function
  | [] -> []
  | first :: rest ->
      let preferred =
        List.filter (fun a -> a.is_ipv4 = first.is_ipv4) rest
      in
      let alternate =
        List.filter (fun a -> a.is_ipv4 <> first.is_ipv4) rest
      in
      let rec interleave alt pref acc =
        match (alt, pref) with
        | [], [] -> List.rev acc
        | a :: alt', [] -> interleave alt' [] (a :: acc)
        | [], p :: pref' -> interleave [] pref' (p :: acc)
        | a :: alt', p :: pref' -> interleave alt' pref' (p :: a :: acc)
      in
      first :: interleave alternate preferred []

let no_address_error = ("InvalidInput", "could not resolve to any address")
let attempts_ended_error =
  ("Other", "connection attempts ended without an error")
let address_queue_empty_error =
  ("Other", "connection address queue unexpectedly empty")

(* Attempt scheduler over injected outcomes. Events arrive
   in time order; a failure immediately launches the next
   address (and resets the 250 ms stagger), a stagger expiry
   launches the next address while attempts are in flight,
   the first success wins and cancels the rest, and when the
   queue is empty the scheduler only waits: the LAST error
   is returned once every attempt has failed. *)
type attempt_event =
  | Attempt_succeeded of socket_addr
  | Attempt_failed of string
  | Stagger_expired

type scheduler = {
  queue : socket_addr list;
  in_flight : int;
  last_error : string option;
  next_attempt_in_ms : int;
}

let scheduler_start addresses =
  match happy_eyeballs_order addresses with
  | [] -> Error no_address_error
  | _first :: queue ->
      Ok
        { queue;
          in_flight = 1;
          last_error = None;
          next_attempt_in_ms = happy_eyeballs_delay_ms }

type scheduler_action =
  | Launch_next of socket_addr
  | Wait_for_attempts
  | Connected of socket_addr
  | Failed_with of string

let scheduler_step sched event =
  match event with
  | Attempt_succeeded addr -> (sched, Connected addr)
  | Attempt_failed error ->
      let sched =
        { sched with in_flight = sched.in_flight - 1;
                     last_error = Some error }
      in
      (match sched.queue with
       | next :: queue ->
           ( { sched with queue; in_flight = sched.in_flight + 1;
                          next_attempt_in_ms = happy_eyeballs_delay_ms },
             Launch_next next )
       | [] ->
           if sched.in_flight = 0 then (sched, Failed_with error)
           else (sched, Wait_for_attempts))
  | Stagger_expired -> (
      match sched.queue with
      | next :: queue ->
          ( { sched with queue; in_flight = sched.in_flight + 1;
                         next_attempt_in_ms = happy_eyeballs_delay_ms },
            Launch_next next )
      | [] -> (sched, Wait_for_attempts))

(* Loopback-direct dialing filters resolved addresses to
   loopback BEFORE connecting (defense in depth behind the
   host check: a localhost name resolving elsewhere is
   refused), and nodelay is applied only after a successful
   connect, its failure failing the whole connect. *)
let loopback_addresses addresses =
  let kept =
    List.filter
      (fun a ->
        match parse_ipv4 a.ip with
        | Some quad -> ipv4_is_loopback quad
        | None -> ipv6_is_loopback (strip_brackets a.ip))
      addresses
  in
  if kept = [] then
    Error
      ( "PermissionDenied",
        "direct WebSocket connections must resolve to a loopback address" )
  else Ok kept

let nodelay_applied_after_connect = true
let nodelay_failure_fails_connect = true

(* ============================================================ *)
(* 3. uds: private socket directory + stream                    *)
(* ============================================================ *)

let socket_dir_mode = 0o700
let socket_dir_permission_bits = 0o777

type dir_prepare_input = {
  create_result : [ `Created | `Already_exists | `Error of string ];
  existing_is_dir : bool; (* via symlink_metadata: a symlink
                             to a directory is NOT a dir *)
  existing_mode : int;
}

type dir_prepare_action =
  | Dir_ready
  | Dir_set_permissions_0700
  | Dir_error of string * string

(* Unix: create with mode 0700; AlreadyExists falls through
   to verification; a non-directory (including a symlink) is
   AlreadyExists with the path in the message; any mode
   other than exactly 0700 -- insecure 0755 or unusable
   0600 alike -- is corrected to 0700. *)
let prepare_private_dir_unix ~path input =
  match input.create_result with
  | `Created -> Dir_ready
  | `Error kind -> Dir_error (kind, "create socket directory")
  | `Already_exists ->
      if not input.existing_is_dir then
        Dir_error
          ( "AlreadyExists",
            Printf.sprintf
              "socket directory path exists and is not a directory: %s"
              path )
      else if input.existing_mode land socket_dir_permission_bits
              <> socket_dir_mode
      then Dir_set_permissions_0700
      else Dir_ready

(* Windows: an existing directory is accepted only if it
   already has the current user as owner with a protected
   user-only DACL; permissions are never repaired in place
   because that cannot revoke preexisting handles. *)
let prepare_private_dir_windows ~exists ~owner_is_current_user
    ~protected_user_only_dacl =
  if not exists then `Create_with_protected_dacl
  else if owner_is_current_user && protected_user_only_dacl then `Ready
  else `Reject_existing

(* Shared daemon directory (daemon_directory.rs) is the
   multi-user rendezvous counterpart: created if missing,
   world-traversable by design, socket inside still gated
   by peer checks. *)
let shared_daemon_dir_world_traversable = true

(* Stale-path detection differs by platform because the
   rendezvous representation differs. *)
type stale_probe = { exists : bool; is_socket : bool }

let is_stale_socket_path_unix probe = probe.exists && probe.is_socket
let is_stale_socket_path_windows probe = probe.exists

(* Connect: only InvalidInput (path over sun_path) triggers
   canonicalize-and-retry; every other error is final, and a
   canonicalize failure replaces the original error. *)
type connect_attempt =
  | Connect_ok
  | Connect_invalid_input
  | Connect_error of string

let uds_connect_decision = function
  | Connect_ok -> `Connected
  | Connect_invalid_input -> `Canonicalize_and_retry
  | Connect_error kind -> `Fail kind

let canonicalize_failure_replaces_error = true

(* Windows stream shutdown: flush first, then a direct
   Shutdown::Write on the socket -- the compat layer's
   poll_close only flushes and would leave the peer waiting
   for EOF. Unix poll_shutdown is the tokio default. *)
type shutdown_step = Shutdown_flush | Shutdown_write_half

let windows_shutdown_steps = [ Shutdown_flush; Shutdown_write_half ]
let unix_shutdown_steps = [ Shutdown_write_half ]

let blocking_socket_task_failed error =
  Printf.sprintf "blocking socket task failed: %s" error

(* ensure_non_elevated_peer (windows): same user, neither
   side elevated, checked before any application data. *)
let peer_acceptable ~same_user ~peer_elevated ~self_elevated =
  same_user && (not peer_elevated) && not self_elevated

(* ============================================================ *)
(* 4. spawn/wait edges beneath the wiring plans                 *)
(* ============================================================ *)

(* waitpid status word decoding (POSIX): low 7 bits zero =
   exited with code in bits 8..15; low 7 bits = signal
   (0x7f = stopped, signal in bits 8..15); core-dump flag
   0x80 rides on signaled. Codex surfaces signal death as
   exit code 128+signal at the tool layer. *)
type wait_status =
  | Exited of int
  | Signaled of { signal : int; core_dumped : bool }
  | Stopped of int
  | Continued

let decode_wait_status status =
  let low = status land 0x7f in
  if status = 0xffff then Continued
  else if low = 0 then Exited ((status lsr 8) land 0xff)
  else if low = 0x7f then Stopped ((status lsr 8) land 0xff)
  else Signaled { signal = low; core_dumped = status land 0x80 <> 0 }

let tool_exit_code = function
  | Exited code -> code
  | Signaled { signal; _ } -> 128 + signal
  | Stopped _ | Continued -> -1

(* Process-group escalation timeline over injected liveness:
   SIGTERM to the group, poll through the grace window,
   SIGKILL survivors, then reap. A group that is already
   gone (ESRCH on the probe) short-circuits every stage. *)
type escalation_stage =
  | Escalate_sigterm
  | Escalate_wait_grace
  | Escalate_sigkill
  | Escalate_reap
  | Escalate_done

let escalation_plan ~group_alive ~exits_during_grace =
  if not group_alive then [ Escalate_done ]
  else if exits_during_grace then
    [ Escalate_sigterm; Escalate_wait_grace; Escalate_reap; Escalate_done ]
  else
    [ Escalate_sigterm; Escalate_wait_grace; Escalate_sigkill;
      Escalate_reap; Escalate_done ]

let escalation_grace_ms = Pty.cancellation_termination_grace_ms

(* PATH search over an injected predicate, mirroring the
   manual search in Codex_process_socket_host_body: a program containing
   a slash is used as-is; empty PATH entries mean the
   current directory; the first executable match wins;
   EACCES candidates are remembered and reported only when
   no executable match exists anywhere. *)
let path_search ~path ~program ~is_executable ~exists_not_executable =
  if String.contains program '/' then
    if is_executable program then Ok program
    else if exists_not_executable program then Error "EACCES"
    else Error "ENOENT"
  else
    let entries =
      match path with
      | None -> [ "/usr/bin"; "/bin" ]
      | Some p -> String.split_on_char ':' p
    in
    let rec search saw_eacces = function
      | [] -> Error (if saw_eacces then "EACCES" else "ENOENT")
      | entry :: rest ->
          let dir = if entry = "" then "." else entry in
          let candidate = dir ^ "/" ^ program in
          if is_executable candidate then Ok candidate
          else
            search
              (saw_eacces || exists_not_executable candidate)
              rest
    in
    search false entries

(* Environment construction: cleared base, explicit entries
   in order, later duplicates replace earlier ones (execve
   envp is built from the final map); a name containing '='
   or a NUL anywhere is rejected before spawn. *)
let build_env entries =
  let valid (name, value) =
    name <> "" && (not (String.contains name '='))
    && (not (String.contains name '\000'))
    && not (String.contains value '\000')
  in
  if not (List.for_all valid entries) then Error "InvalidInput"
  else
    let rec dedup acc = function
      | [] -> List.rev acc
      | (name, value) :: rest ->
          dedup
            ((name, value)
             :: List.filter (fun (n, _) -> n <> name) acc)
            rest
    in
    Ok (dedup [] entries)

let render_envp entries =
  List.map (fun (name, value) -> name ^ "=" ^ value) entries

(* fd inheritance plan: stdio slots are dup2'ed onto 0/1/2,
   every other descriptor is close-on-exec unless explicitly
   preserved; preserved fds keep their numbers. *)
type fd_plan_entry =
  | Dup2_onto of { from_fd : int; onto : int }
  | Preserve_fd of int
  | Close_on_exec of int

let fd_plan ~stdin_fd ~stdout_fd ~stderr_fd ~preserved ~open_fds =
  let stdio =
    [ Dup2_onto { from_fd = stdin_fd; onto = 0 };
      Dup2_onto { from_fd = stdout_fd; onto = 1 };
      Dup2_onto { from_fd = stderr_fd; onto = 2 } ]
  in
  let rest =
    List.filter_map
      (fun fd ->
        if fd <= 2 then None
        else if List.mem fd preserved then Some (Preserve_fd fd)
        else Some (Close_on_exec fd))
      open_fds
  in
  stdio @ rest

(* ============================================================ *)
(* 5. tungstenite frame layer                                   *)
(* ============================================================ *)

type opcode =
  | Op_continuation
  | Op_text
  | Op_binary
  | Op_close
  | Op_ping
  | Op_pong

let opcode_value = function
  | Op_continuation -> 0
  | Op_text -> 1
  | Op_binary -> 2
  | Op_close -> 8
  | Op_ping -> 9
  | Op_pong -> 10

let opcode_of_value = function
  | 0 -> Some Op_continuation
  | 1 -> Some Op_text
  | 2 -> Some Op_binary
  | 8 -> Some Op_close
  | 9 -> Some Op_ping
  | 10 -> Some Op_pong
  | _ -> None

let opcode_is_control = function
  | Op_close | Op_ping | Op_pong -> true
  | Op_continuation | Op_text | Op_binary -> false

(* Header: FIN+RSV+opcode, mask bit + 7-bit length tier
   (126 = u16 follows, 127 = u64 follows), optional 4-byte
   masking key. Control frames must not be fragmented and
   carry at most 125 payload bytes; RSV bits must be zero
   without a negotiated extension. *)
type frame_header = {
  fin : bool;
  rsv : int;
  opcode : opcode;
  masked : bool;
  payload_len : int;
  header_len : int;
}

let encode_frame_header ~fin ~opcode ~mask_key ~payload_len =
  if payload_len < 0 then Error "negative payload length"
  else if opcode_is_control opcode && ((not fin) || payload_len > 125) then
    Error "control frame fragmented or oversized"
  else
    let b0 = (if fin then 0x80 else 0) lor opcode_value opcode in
    let mask_bit = match mask_key with Some _ -> 0x80 | None -> 0 in
    let len_bytes =
      if payload_len < 126 then [ mask_bit lor payload_len ]
      else if payload_len <= 0xffff then
        [ mask_bit lor 126; payload_len lsr 8; payload_len land 0xff ]
      else
        let bytes = ref [ mask_bit lor 127 ] in
        for shift = 56 downto 0 do
          if shift mod 8 = 0 then
            bytes := !bytes @ [ (payload_len lsr shift) land 0xff ]
        done;
        !bytes
    in
    let key_bytes =
      match mask_key with
      | None -> []
      | Some key ->
          [ (key lsr 24) land 0xff; (key lsr 16) land 0xff;
            (key lsr 8) land 0xff; key land 0xff ]
    in
    Ok (Bytes.of_string (String.of_seq (List.to_seq (List.map Char.chr (b0 :: len_bytes @ key_bytes)))))

let apply_mask ~key payload =
  let key_bytes =
    [| (key lsr 24) land 0xff; (key lsr 16) land 0xff;
       (key lsr 8) land 0xff; key land 0xff |]
  in
  Bytes.mapi
    (fun i c -> Char.chr (Char.code c lxor key_bytes.(i mod 4)))
    payload

type frame_error =
  | Frame_incomplete (* need more bytes *)
  | Frame_reserved_bits
  | Frame_unknown_opcode of int
  | Frame_control_fragmented
  | Frame_control_oversized
  | Frame_unmasked_client (* server side: client must mask *)
  | Frame_masked_server (* client side: server must not mask *)
  | Frame_length_msb_set (* u64 length with top bit set *)

let decode_frame_header ~expect_masked bytes =
  let n = Bytes.length bytes in
  if n < 2 then Error Frame_incomplete
  else
    let b0 = Char.code (Bytes.get bytes 0) in
    let b1 = Char.code (Bytes.get bytes 1) in
    let fin = b0 land 0x80 <> 0 in
    let rsv = (b0 lsr 4) land 0x7 in
    let masked = b1 land 0x80 <> 0 in
    let len7 = b1 land 0x7f in
    if rsv <> 0 then Error Frame_reserved_bits
    else
      match opcode_of_value (b0 land 0x0f) with
      | None -> Error (Frame_unknown_opcode (b0 land 0x0f))
      | Some opcode ->
          if expect_masked && not masked then Error Frame_unmasked_client
          else if (not expect_masked) && masked then
            Error Frame_masked_server
          else
            let len_bytes = if len7 = 126 then 2 else if len7 = 127 then 8 else 0 in
            let header_len = 2 + len_bytes + if masked then 4 else 0 in
            if n < header_len then Error Frame_incomplete
            else
              let payload_len =
                if len7 < 126 then len7
                else if len7 = 126 then
                  (Char.code (Bytes.get bytes 2) lsl 8)
                  lor Char.code (Bytes.get bytes 3)
                else
                  let acc = ref 0 in
                  for i = 0 to 7 do
                    acc := (!acc lsl 8) lor Char.code (Bytes.get bytes (2 + i))
                  done;
                  !acc
              in
              if len7 = 127 && Char.code (Bytes.get bytes 2) land 0x80 <> 0
              then Error Frame_length_msb_set
              else if opcode_is_control opcode && not fin then
                Error Frame_control_fragmented
              else if opcode_is_control opcode && payload_len > 125 then
                Error Frame_control_oversized
              else
                Ok { fin; rsv; opcode; masked; payload_len; header_len }

(* Fragmentation reassembly: a data frame with FIN=0 opens a
   fragmented message, continuations append, FIN=1
   continuation closes; control frames may interleave and
   are delivered immediately; a new data frame mid-fragment
   or a stray continuation is a protocol error. *)
type fragment_state =
  | Frag_idle
  | Frag_open of { opcode : opcode; chunks : int }

type fragment_action =
  | Frag_deliver_message of opcode
  | Frag_deliver_control of opcode
  | Frag_buffer
  | Frag_protocol_error of string

let fragment_step state header =
  match (state, header.opcode, header.fin) with
  | _, (Op_close | Op_ping | Op_pong), _ ->
      (state, Frag_deliver_control header.opcode)
  | Frag_idle, (Op_text | Op_binary), true ->
      (Frag_idle, Frag_deliver_message header.opcode)
  | Frag_idle, (Op_text | Op_binary), false ->
      (Frag_open { opcode = header.opcode; chunks = 1 }, Frag_buffer)
  | Frag_idle, Op_continuation, _ ->
      (Frag_idle, Frag_protocol_error "unexpected continuation frame")
  | Frag_open _, (Op_text | Op_binary), _ ->
      (state, Frag_protocol_error "data frame during fragmented message")
  | Frag_open { opcode; chunks }, Op_continuation, false ->
      (Frag_open { opcode; chunks = chunks + 1 }, Frag_buffer)
  | Frag_open { opcode; _ }, Op_continuation, true ->
      (Frag_idle, Frag_deliver_message opcode)

(* Close codes (tungstenite CloseCode): named 1000-1013
   except 1004, Tls 1015, Reserved 1004/1014 (and other
   1016-2999), Iana 3000-3999, Library 4000-4999, Bad
   otherwise.  is_allowed (may appear on the wire):
   named/Iana/Library only; Status 1005, Abnormal 1006
   and Tls 1015 are API-only and never on the wire.
   A close payload of exactly 1 byte is invalid; the
   reason must be valid UTF-8. *)
type close_code =
  | Close_normal
  | Close_away
  | Close_protocol
  | Close_unsupported
  | Close_status
  | Close_abnormal
  | Close_invalid
  | Close_policy
  | Close_size
  | Close_extension
  | Close_library_error
  | Close_restart
  | Close_again
  | Close_tls
  | Close_reserved of int
  | Close_iana of int
  | Close_library of int
  | Close_bad of int

let close_code_of_int = function
  | 1000 -> Close_normal
  | 1001 -> Close_away
  | 1002 -> Close_protocol
  | 1003 -> Close_unsupported
  | 1005 -> Close_status
  | 1006 -> Close_abnormal
  | 1007 -> Close_invalid
  | 1008 -> Close_policy
  | 1009 -> Close_size
  | 1010 -> Close_extension
  | 1011 -> Close_library_error
  | 1012 -> Close_restart
  | 1013 -> Close_again
  | 1015 -> Close_tls
  | code when code >= 3000 && code <= 3999 -> Close_iana code
  | code when code >= 4000 && code <= 4999 -> Close_library code
  | code when code >= 1000 && code <= 2999 -> Close_reserved code
  | code -> Close_bad code

let int_of_close_code = function
  | Close_normal -> 1000
  | Close_away -> 1001
  | Close_protocol -> 1002
  | Close_unsupported -> 1003
  | Close_status -> 1005
  | Close_abnormal -> 1006
  | Close_invalid -> 1007
  | Close_policy -> 1008
  | Close_size -> 1009
  | Close_extension -> 1010
  | Close_library_error -> 1011
  | Close_restart -> 1012
  | Close_again -> 1013
  | Close_tls -> 1015
  | Close_reserved code
  | Close_iana code
  | Close_library code
  | Close_bad code -> code

let close_code_is_allowed = function
  | Close_status | Close_abnormal | Close_tls
  | Close_reserved _ | Close_bad _ -> false
  | _ -> true

let close_code_on_wire_valid code =
  close_code_is_allowed (close_code_of_int code)

let close_payload_valid ~len ~reason_utf8_valid =
  len <> 1 && reason_utf8_valid

(* Ping is answered with a pong carrying the identical
   payload; unsolicited pongs are ignored. *)
let ping_response = `Pong_same_payload
let unsolicited_pong = `Ignore

(* Tungstenite Error Display (git 4fffad3, wordings
   verified against the oracle binary's string table;
   this fork adds WriteBufferFull / AttackAttempt /
   Compression / SubProtocol / proxy UrlError variants
   over the crates.io 0.13 shape).  Inner payloads that
   are themselves Display values (io error, http status,
   httparse error, utf8 error) are carried as their
   already-rendered strings. *)
type ws_capacity_error =
  | Capacity_too_many_headers
  | Capacity_message_too_long of { size : int; max_size : int }

let string_of_ws_capacity_error = function
  | Capacity_too_many_headers -> "Too many headers"
  | Capacity_message_too_long { size; max_size } ->
      Printf.sprintf "Message too long: %d > %d" size max_size

type ws_subprotocol_error =
  | Subprotocol_unrequested
  | Subprotocol_invalid
  | Subprotocol_missing

let string_of_ws_subprotocol_error = function
  | Subprotocol_unrequested ->
      "Server sent a subprotocol but none was requested"
  | Subprotocol_invalid -> "Server sent an invalid subprotocol"
  | Subprotocol_missing -> "Server sent no subprotocol"

type ws_protocol_error =
  | Protocol_wrong_http_method
  | Protocol_wrong_http_version
  | Protocol_missing_connection_upgrade
  | Protocol_missing_upgrade_websocket
  | Protocol_missing_sec_websocket_version
  | Protocol_missing_sec_websocket_key
  | Protocol_sec_websocket_accept_mismatch
  | Protocol_junk_after_request
  | Protocol_custom_response_successful
  | Protocol_handshake_incomplete
  | Protocol_httparse_error of string
  | Protocol_send_after_closing
  | Protocol_received_after_closing
  | Protocol_nonzero_reserved_bits
  | Protocol_unmasked_frame_from_client
  | Protocol_masked_frame_from_server
  | Protocol_fragmented_control_frame
  | Protocol_compressed_control_frame
  | Protocol_control_frame_too_big
  | Protocol_unknown_control_frame_type of int
  | Protocol_unknown_data_frame_type of int
  | Protocol_unexpected_continue_frame
  | Protocol_continue_frame_compressed
  | Protocol_expected_fragment of string
  | Protocol_reset_without_closing_handshake
  | Protocol_invalid_opcode of int
  | Protocol_invalid_close_sequence
  | Protocol_invalid_extensions_header of string
  | Protocol_missing_duplicated_incorrect_header of string

let string_of_ws_protocol_error = function
  | Protocol_wrong_http_method ->
      "Unsupported HTTP method used - only GET is allowed"
  | Protocol_wrong_http_version ->
      "HTTP version must be 1.1 or higher"
  | Protocol_missing_connection_upgrade ->
      "No \"Connection: upgrade\" header"
  | Protocol_missing_upgrade_websocket ->
      "No \"Upgrade: websocket\" header"
  | Protocol_missing_sec_websocket_version ->
      "No \"Sec-WebSocket-Version: 13\" header"
  | Protocol_missing_sec_websocket_key ->
      "No \"Sec-WebSocket-Key\" header"
  | Protocol_sec_websocket_accept_mismatch ->
      "Key mismatch in \"Sec-WebSocket-Accept\" header"
  | Protocol_junk_after_request -> "Junk after client request"
  | Protocol_custom_response_successful ->
      "Custom response must not be successful"
  | Protocol_handshake_incomplete -> "Handshake not finished"
  | Protocol_httparse_error inner -> "httparse error: " ^ inner
  | Protocol_send_after_closing ->
      "Sending after closing is not allowed"
  | Protocol_received_after_closing ->
      "Remote sent after having closed"
  | Protocol_nonzero_reserved_bits -> "Reserved bits are non-zero"
  | Protocol_unmasked_frame_from_client ->
      "Received an unmasked frame from client"
  | Protocol_masked_frame_from_server ->
      "Received a masked frame from server"
  | Protocol_fragmented_control_frame -> "Fragmented control frame"
  | Protocol_compressed_control_frame -> "Compressed control frame"
  | Protocol_control_frame_too_big ->
      "Control frame too big (payload must be 125 bytes or less)"
  | Protocol_unknown_control_frame_type code ->
      Printf.sprintf "Unknown control frame type: %d" code
  | Protocol_unknown_data_frame_type code ->
      Printf.sprintf "Unknown data frame type: %d" code
  | Protocol_unexpected_continue_frame ->
      "Continue frame but nothing to continue"
  | Protocol_continue_frame_compressed ->
      "Continue frame must not have compress bit set"
  | Protocol_expected_fragment data ->
      "While waiting for more fragments received: " ^ data
  | Protocol_reset_without_closing_handshake ->
      "Connection reset without closing handshake"
  | Protocol_invalid_opcode code ->
      Printf.sprintf "Encountered invalid opcode: %d" code
  | Protocol_invalid_close_sequence -> "Invalid close sequence"
  | Protocol_invalid_extensions_header inner ->
      "Invalid \"Sec-WebSocket-Extensions\" header: " ^ inner
  | Protocol_missing_duplicated_incorrect_header inner ->
      "Missing, duplicated or incorrect header " ^ inner

type ws_url_error =
  | Url_tls_feature_not_enabled
  | Url_no_host_name
  | Url_unable_to_connect of string
  | Url_unsupported_scheme
  | Url_empty_host_name
  | Url_no_path_or_query
  | Url_unsupported_proxy_scheme
  | Url_invalid_proxy_configuration of string
  | Url_proxy_connection_failed of string

let string_of_ws_url_error = function
  | Url_tls_feature_not_enabled -> "TLS support not compiled in"
  | Url_no_host_name -> "No host name in the URL"
  | Url_unable_to_connect host -> "Unable to connect to " ^ host
  | Url_unsupported_scheme -> "URL scheme not supported"
  | Url_empty_host_name -> "URL contains empty host name"
  | Url_no_path_or_query -> "No path/query in URL"
  | Url_unsupported_proxy_scheme -> "Proxy URL scheme not supported"
  | Url_invalid_proxy_configuration inner ->
      "Invalid proxy configuration: " ^ inner
  | Url_proxy_connection_failed inner ->
      "Proxy connection failed: " ^ inner

type ws_tls_error =
  | Tls_rustls of string
  | Tls_invalid_dns_name of string

let string_of_ws_tls_error = function
  | Tls_rustls inner -> "rustls error: " ^ inner
  | Tls_invalid_dns_name inner -> "Invalid DNS name: " ^ inner

type ws_error =
  | Ws_connection_closed
  | Ws_already_closed
  | Ws_io of string
  | Ws_tls of ws_tls_error
  | Ws_capacity of ws_capacity_error
  | Ws_protocol of ws_protocol_error
  | Ws_write_buffer_full
  | Ws_attack_attempt
  | Ws_utf8 of string
  | Ws_url of ws_url_error
  | Ws_http of string (* rendered status *)
  | Ws_http_format of string
  | Ws_compression_failed of string
  | Ws_subprotocol of ws_subprotocol_error

let string_of_ws_error = function
  | Ws_connection_closed -> "Connection closed normally"
  | Ws_already_closed -> "Trying to work with closed connection"
  | Ws_io inner -> "IO error: " ^ inner
  | Ws_tls inner -> "TLS error: " ^ string_of_ws_tls_error inner
  | Ws_capacity inner ->
      "Space limit exceeded: " ^ string_of_ws_capacity_error inner
  | Ws_protocol inner ->
      "WebSocket protocol error: "
      ^ string_of_ws_protocol_error inner
  | Ws_write_buffer_full -> "Write buffer is full"
  | Ws_attack_attempt -> "Attack attempt detected"
  | Ws_utf8 inner -> "UTF-8 encoding error: " ^ inner
  | Ws_url inner -> "URL error: " ^ string_of_ws_url_error inner
  | Ws_http status -> "HTTP error: " ^ status
  | Ws_http_format inner -> "HTTP format error: " ^ inner
  | Ws_compression_failed inner ->
      "Compression/decompression failed: " ^ inner
  | Ws_subprotocol inner ->
      "SubProtocol error: " ^ string_of_ws_subprotocol_error inner

(* Reused constants, pinned so drift is visible. *)
let reused_keepalive_owner = Effect.ws_ping_missed_tick_behavior
let reused_spawn_owner = Wiring.spawn_env_cleared
