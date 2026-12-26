(* Proxy standalone-entry / execution-scope boundary
   semantics, completeness deepening round 82 (sandbox line).

   Upstream: network-proxy/src/main.rs,
   proxy/execution_scope.rs and lib.rs at 52baeae.  Earlier
   rounds transcribed these into
   Codex_standalone_proxy_entry_semantics (entry),
   Codex_proxy_attribution and
   Codex_proxy_connection_lifecycle_boundary_semantics
   (execution scope); this round re-embodies the boundary
   algebra under upstream names, cross-checking the
   production copies.  No listener binds, no socket connects
   and no config file is read.  platform_verified = false.

   52 bodies: main.rs 40, execution_scope.rs 10, lib.rs 2.

   Production fail-open deviations fixed this round:
   (1) The entry parse_socket_addr used int_of_string_opt for
   the port, accepting 0x/0o/0b and underscore spellings
   ("127.0.0.1:0x50") Rust u16 parsing rejects, and accepted
   any colon-bearing string as an IPv6 literal while only
   "::1" and the full form read as loopback; it now parses
   ports strictly (optional '+', digits, <= 65535) and
   parses IPv6 groups for real, so every ::1 spelling is
   loopback and junk literals are invalid socket addresses.
   (2) is_loopback_ip in the network-proxy and residual
   copies was a "127." string prefix, so "127.evil.example"
   and "127.999.1.1" read as loopback for bind clamping,
   Windows managed-loopback warnings and loopback-port
   export; both now parse the address (127/8 or ::1 only).
   (3) stage_readiness ignored the write_substring count, so
   a partial write published a truncated readiness document;
   it now write_all loops.  (4) connect_policy canonicalized
   before the absolute check, so a relative callback path
   reported the filesystem error instead of upstream's
   absolute-without-symlinks refusal; the absolute check now
   short-circuits first, as upstream.

   Upstream allowances kept exactly, never tightened: a
   "+80" port parses, 127.0.0.2 is loopback, an unscoped
   revoke_credential_files is a no-op, a fallback decider
   fills only an absent one, review replies other than the
   exact JSON string "allow_once" deny without error, and
   process-log style metadata never authorizes.  Registered
   subset: clap help rendering, rama/tokio timing, peer
   credentials and filesystem races enter as host inputs.
   ococ overlap registered only: ococ has no standalone
   network-proxy entry. *)

let platform_verified = false

module E = Codex_standalone_proxy_entry_semantics
module C = Codex_standalone_proxy_config_semantics
module A = Codex_proxy_attribution
module L = Codex_proxy_connection_lifecycle_boundary_semantics
module R = Codex_network_proxy_residual_semantics
module N = Codex_network_proxy

(* ---- main.rs constants / Args shape (40 bodies) ---- *)

let max_config_bytes = 1024 * 1024
let command_name = "codex-network-proxy"
let command_about = "Codex network policy proxy"
let policy_ask_timeout_seconds = 30
let policy_session_handshake_timeout_seconds = 10
let max_policy_reply_bytes = 16
let socket_policy_slots = 32

(* Args fields in declaration order with cfg gates. *)
let args_fields ~linux ~unix =
  [ "--config" ]
  @ (if linux then [ "--policy-session" ] else [])
  @ [ "--strict" ]
  @ (if unix then [ "--policy-socket"; "--review-requests" ] else [])
  @ [ "--http-addr"; "--socks-addr"; "--ready-file";
      "--ignore-proxy-env"; "--mitm-ca-certificate";
      "--mitm-ca-key" ]

(* config is required unless a linux policy session supplies
   it; off linux it is always required. *)
let config_required ~linux ~policy_session =
  not (linux && policy_session)

let parse_loopback_addr = E.parse_loopback_addr
let is_loopback_ip = E.is_loopback_ip

(* readiness status document: socks_addr is null unless
   socks is enabled, even when a socks listener exists. *)
let readiness_status ~http_addr ~socks_addr ~socks_enabled =
  C.json_to_string
    (C.Jobject
       [ ("http_addr", C.Jstring http_addr);
         ( "socks_addr",
           if socks_enabled then
             C.json_of_option C.json_of_string socks_addr
           else C.Jnull ) ])

(* publish_readiness: hard_link is no-clobber; cleanup
   responsibility starts only after a successful link. *)
type publish_outcome =
  | Published_guard_armed
  | Publish_refused_existing
  | Publish_failed

let publish_decision ~link_result =
  match link_result with
  | `Linked -> Published_guard_armed
  | `Already_exists -> Publish_refused_existing
  | `Other_error -> Publish_failed

(* Args::parse_config policy-socket gates, in order. *)
let parse_config_policy_socket_gate ~path ~allowlist_expansion_enabled
    ~dangerously_allow_all_unix_sockets ~allow_unix_sockets =
  if not (String.length path > 0 && path.[0] = '/') then
    Error "--policy-socket requires an absolute path"
  else if allowlist_expansion_enabled <> Some true then
    Error
      "--policy-socket requires \
       constraints.allowlist_expansion_enabled = true"
  else if
    dangerously_allow_all_unix_sockets = Some true
    || allow_unix_sockets <> []
  then
    Error
      "--policy-socket cannot be combined with workload Unix \
       socket grants"
  else Ok ()

(* connect_policy gates, in upstream order. *)
let connect_policy_gate ~path ~canonical ~is_socket ~socket_mode
    ~parent_is_dir ~parent_mode ~parent_uid ~socket_uid ~peer_uid =
  if not (String.length path > 0 && path.[0] = '/') then
    Error "callback path must be absolute without symlinks"
  else if canonical <> path then
    Error "callback path must be absolute without symlinks"
  else if
    not
      (is_socket && socket_mode land 0o077 = 0 && parent_is_dir
      && parent_mode land 0o077 = 0 && parent_uid = socket_uid)
  then
    Error
      "callback socket and directory must be private and have \
       the same owner"
  else if peer_uid <> socket_uid then Error "unexpected controller UID"
  else Ok ()

(* SocketPolicy::ask decision algebra. *)
type ask_outcome =
  | Ask_allow
  | Ask_deny of string

let ask_precheck ~protocol_is_socks5_udp ~review_requests
    ~has_transaction ~slots_available =
  if protocol_is_socks5_udp || review_requests <> has_transaction
  then Some (Ask_deny "not_allowed")
  else if slots_available <= 0 then Some (Ask_deny "policy_busy")
  else None

(* Destination question: protocol rides along only for a
   controller-bound or reviewing policy. *)
let destination_includes_protocol ~controller_pid ~review_requests =
  controller_pid <> None || review_requests

(* Reply handling: EOF after one answer, at most 16 bytes;
   review mode accepts only the exact "allow_once" string,
   destination mode a JSON bool; anything else denies. *)
let ask_reply_decision ~review_requests ~reply =
  if String.length reply > max_policy_reply_bytes then
    Ask_deny "policy_unavailable"
  else if review_requests then
    match C.json_parse reply with
    | Ok (C.Jstring "allow_once") -> Ask_allow
    | _ -> Ask_deny "policy_denied"
  else
    match C.json_parse reply with
    | Ok (C.Jbool true) -> Ask_allow
    | Ok (C.Jbool false) -> Ask_deny "policy_denied"
    | _ -> Ask_deny "policy_unavailable"

let ask_exchange_decision = function
  | `Allow -> Ask_allow
  | `Denied -> Ask_deny "policy_denied"
  | `Error -> Ask_deny "policy_unavailable"
  | `Timeout -> Ask_deny "policy_timeout"

(* Args::build_proxy gates, in upstream order. *)
let build_proxy_gate ~mitm ~mitm_ca_present ~ready_file ~enabled
    ~review_requests ~allow_upstream_proxy =
  if not (mitm || not mitm_ca_present) then
    Error "CA override requires TLS interception in a policy"
  else if ready_file && not enabled then
    Error "disabled proxy cannot publish readiness"
  else if review_requests && allow_upstream_proxy then
    Error "request review requires direct transport"
  else if review_requests && mitm && not mitm_ca_present then
    Error "reviewed TLS requires host-owned CA material"
  else Ok ()

let reserve_listeners_decision ~ready_file ~http_addr ~socks_addr =
  ready_file || http_addr || socks_addr

let reloader_source_label = "standalone network proxy config"
let reloader_maybe_reload () = Ok None
let reloader_reload_now state = Ok state

(* run: config file arm caps at MAX_CONFIG_BYTES and wraps
   parse errors with the path; session arm requires a strict
   policy session, a positive controller pid and a capped
   [document, reviews] tuple whose reviews replace
   review_domains wholesale. *)
let run_config_size_gate size =
  if size <= max_config_bytes then Ok ()
  else
    Error
      (Printf.sprintf "network proxy config exceeds %d bytes"
         max_config_bytes)

let run_session_gate ~policy_session ~strict ~peer_pid ~size =
  if not (policy_session && strict) then
    Error "expected a strict policy session"
  else
    match peer_pid with
    | Some pid when pid > 0 ->
        if size > max_config_bytes then
          Error "oversized session config"
        else Ok pid
    | _ -> Error "missing controller PID"

(* serve order: build, stage readiness, run, publish, wait;
   the lease arm ends the process when the lifetime stream
   yields anything. *)
let serve_order =
  [ "build_proxy"; "stage_readiness"; "run"; "publish_readiness";
    "wait" ]

let lease_ended_error = "policy session ended"

(* ---- proxy/execution_scope.rs (10 bodies) ---- *)

let execution_scope_drop token = [ "unregister_execution " ^ token ]

type decider_wait = Wait_for_scope_close | Wait_pending_forever

let wait_for_remote_policy_deciders ~scoped =
  if scoped then Wait_for_scope_close else Wait_pending_forever

let for_execution_decision ~already_scoped ~register_ok
    ~has_policy_decider ~has_fallback_decider
    ~managed_allowed_domains_only =
  if already_scoped then
    Error "cannot scope an execution-scoped network proxy"
  else if not register_ok then Error "register_execution failed"
  else
    let decider = has_policy_decider || has_fallback_decider in
    Ok (decider && not managed_allowed_domains_only)

let revoke_credential_files = function
  | None -> []
  | Some token -> [ "revoke_execution_file_credentials " ^ token ]

let prepare_credential_file_gate ~has_scope ~execution_live =
  if not has_scope then
    Error "credential files require an execution-scoped proxy"
  else if not execution_live then
    Error "credential file execution has ended"
  else Ok ()

(* ---- lib.rs (2 bodies) ---- *)

(* cfg-gated modules: system_dns on macos/windows, the two
   windows modules on windows only. *)
let lib_module_present ~os name =
  match name with
  | "system_dns" -> os = "macos" || os = "windows"
  | "windows_proxy_ingress" | "windows_tcp_attribution" ->
      os = "windows"
  | _ -> true

let lib_public_export_count = 113

(* ---- probes ---- *)

type probe = { probe_name : string; probe_passed : bool }

let linux_unix = E.native_platform_cfg

let parse_ok argv =
  match E.parse_args linux_unix argv with
  | Ok (E.Parsed _) -> true
  | _ -> false

let parse_err argv =
  match E.parse_args linux_unix argv with
  | Error _ -> true
  | _ -> false

let negative_probes =
  [ { probe_name = "max-config-bytes";
      probe_passed =
        max_config_bytes = C.max_config_bytes
        && max_config_bytes = 1048576
        && run_config_size_gate 1048576 = Ok ()
        && run_config_size_gate 1048577 <> Ok ()
        && command_name = "codex-network-proxy"
        && command_about = "Codex network policy proxy" };
        { probe_name = "args-fields-linux-unix";
      probe_passed =
        List.length (args_fields ~linux:true ~unix:true) = 11
        && List.length (args_fields ~linux:false ~unix:false) = 8 };
    { probe_name = "config-required-gate";
      probe_passed =
        config_required ~linux:true ~policy_session:false
        && not (config_required ~linux:true ~policy_session:true)
        && config_required ~linux:false ~policy_session:true };
    { probe_name = "loopback-v4-127-8";
      probe_passed =
        is_loopback_ip "127.0.0.1" && is_loopback_ip "127.0.0.2"
        && is_loopback_ip "127.255.255.254"
        && not (is_loopback_ip "128.0.0.1") };
    { probe_name = "loopback-prefix-junk-refused";
      probe_passed =
        not (is_loopback_ip "127.evil.example")
        && not (is_loopback_ip "127.999.1.1")
        && not (R.is_loopback_ip "127.evil.example")
        && not (N.is_loopback_ip "127.999.1.1")
        && R.is_loopback_ip "127.0.0.2" && N.is_loopback_ip "::1" };
    { probe_name = "loopback-v6-spellings";
      probe_passed =
        is_loopback_ip "::1" && is_loopback_ip "::0001"
        && is_loopback_ip "0:0:0:0:0:0:0:01"
        && not (is_loopback_ip "::2")
        && not (is_loopback_ip "fe80::1") };
    { probe_name = "loopback-addr-port-hex-refused";
      probe_passed =
        parse_loopback_addr "127.0.0.1:0x50" <> Ok (E.parse_socket_addr "127.0.0.1:80" |> Result.get_ok)
        && (match parse_loopback_addr "127.0.0.1:0x50" with
            | Error _ -> true
            | Ok _ -> false)
        && (match parse_loopback_addr "127.0.0.1:8_0" with
            | Error _ -> true
            | Ok _ -> false) };
    { probe_name = "loopback-addr-port-plus-allowed";
      probe_passed =
        match parse_loopback_addr "127.0.0.1:+80" with
        | Ok addr -> addr.E.addr_port = 80
        | Error _ -> false };
    { probe_name = "loopback-addr-port-range";
      probe_passed =
        (match parse_loopback_addr "127.0.0.1:65535" with
         | Ok _ -> true
         | Error _ -> false)
        && (match parse_loopback_addr "127.0.0.1:65536" with
            | Error _ -> true
            | Ok _ -> false)
        && (match parse_loopback_addr "127.0.0.1:-1" with
            | Error _ -> true
            | Ok _ -> false) };
    { probe_name = "loopback-addr-nonloopback-wording";
      probe_passed =
        parse_loopback_addr "192.168.1.1:80"
        = Error "listener override must be loopback-only"
        && parse_loopback_addr "[::2]:80"
           = Error "listener override must be loopback-only" };
    { probe_name = "loopback-addr-junk-v6-invalid";
      probe_passed =
        (match parse_loopback_addr "[1::2::3]:80" with
         | Error _ -> true
         | Ok _ -> false)
        && (match parse_loopback_addr "[::ffff:127.0.0.1]:80" with
            | Error "listener override must be loopback-only" ->
                true
            | _ -> false)
        && (match parse_loopback_addr "[127.0.0.1]:80" with
            | Error _ -> true
            | Ok _ -> false) };
        { probe_name = "args-missing-config";
      probe_passed =
        parse_ok [ "--config"; "proxy.json" ]
        && parse_err [] && parse_err [ "--strict" ] };
    { probe_name = "args-policy-session-conflicts-config";
      probe_passed =
        parse_err
          [ "--config"; "p.json"; "--policy-session";
            "--policy-socket"; "/run/policy.sock"; "--strict" ] };
    { probe_name = "args-policy-session-requires-socket";
      probe_passed = parse_err [ "--policy-session"; "--strict" ] };
    { probe_name = "args-policy-socket-requires-strict";
      probe_passed =
        parse_err
          [ "--config"; "p.json"; "--policy-socket";
            "/run/policy.sock" ] };
    { probe_name = "args-review-requires-socket";
      probe_passed =
        parse_err [ "--config"; "p.json"; "--review-requests" ] };
    { probe_name = "args-mitm-ca-pair-required";
      probe_passed =
        parse_err
          [ "--config"; "p.json"; "--mitm-ca-certificate"; "ca.pem" ]
        && parse_err
             [ "--config"; "p.json"; "--mitm-ca-key"; "ca.key" ]
        && parse_ok
             [ "--config"; "p.json"; "--mitm-ca-certificate";
               "ca.pem"; "--mitm-ca-key"; "ca.key" ] };
    { probe_name = "args-repeat-refused";
      probe_passed =
        parse_err
          [ "--config"; "a.json"; "--config"; "b.json" ]
        && parse_err
             [ "--config"; "a.json"; "--strict"; "--strict" ] };
    { probe_name = "args-unknown-and-positional-refused";
      probe_passed =
        parse_err [ "--config"; "a.json"; "--bogus" ]
        && parse_err [ "--config"; "a.json"; "extra" ]
        && parse_err [ "--config"; "a.json"; "--"; "extra" ] };
    { probe_name = "args-http-addr-loopback-only";
      probe_passed =
        parse_ok
          [ "--config"; "a.json"; "--http-addr"; "127.0.0.1:8080" ]
        && parse_err
             [ "--config"; "a.json"; "--http-addr"; "0.0.0.0:8080" ]
        && parse_err
             [ "--config"; "a.json"; "--socks-addr";
               "127.0.0.1:0x50" ] };
    { probe_name = "readiness-status-socks-null";
      probe_passed =
        readiness_status ~http_addr:"127.0.0.1:1"
          ~socks_addr:(Some "127.0.0.1:2") ~socks_enabled:false
        = "{\"http_addr\":\"127.0.0.1:1\",\"socks_addr\":null}"
        && readiness_status ~http_addr:"127.0.0.1:1"
             ~socks_addr:(Some "127.0.0.1:2") ~socks_enabled:true
           = "{\"http_addr\":\"127.0.0.1:1\",\"socks_addr\":\
              \"127.0.0.1:2\"}" };
    { probe_name = "publish-no-clobber";
      probe_passed =
        publish_decision ~link_result:`Linked
        = Published_guard_armed
        && publish_decision ~link_result:`Already_exists
           = Publish_refused_existing };
    { probe_name = "parse-config-socket-absolute";
      probe_passed =
        parse_config_policy_socket_gate ~path:"relative.sock"
          ~allowlist_expansion_enabled:(Some true)
          ~dangerously_allow_all_unix_sockets:None
          ~allow_unix_sockets:[]
        = Error "--policy-socket requires an absolute path" };
    { probe_name = "parse-config-expansion-required";
      probe_passed =
        parse_config_policy_socket_gate ~path:"/run/p.sock"
          ~allowlist_expansion_enabled:(Some false)
          ~dangerously_allow_all_unix_sockets:None
          ~allow_unix_sockets:[]
        <> Ok ()
        && parse_config_policy_socket_gate ~path:"/run/p.sock"
             ~allowlist_expansion_enabled:None
             ~dangerously_allow_all_unix_sockets:None
             ~allow_unix_sockets:[]
           <> Ok () };
    { probe_name = "parse-config-unix-grants-conflict";
      probe_passed =
        parse_config_policy_socket_gate ~path:"/run/p.sock"
          ~allowlist_expansion_enabled:(Some true)
          ~dangerously_allow_all_unix_sockets:(Some true)
          ~allow_unix_sockets:[]
        <> Ok ()
        && parse_config_policy_socket_gate ~path:"/run/p.sock"
             ~allowlist_expansion_enabled:(Some true)
             ~dangerously_allow_all_unix_sockets:None
             ~allow_unix_sockets:[ "/run/other.sock" ]
           <> Ok ()
        && parse_config_policy_socket_gate ~path:"/run/p.sock"
             ~allowlist_expansion_enabled:(Some true)
             ~dangerously_allow_all_unix_sockets:(Some false)
             ~allow_unix_sockets:[]
           = Ok () };
    { probe_name = "connect-policy-relative-wording";
      probe_passed =
        connect_policy_gate ~path:"relative.sock"
          ~canonical:"/elsewhere/relative.sock" ~is_socket:true
          ~socket_mode:0o600 ~parent_is_dir:true ~parent_mode:0o700
          ~parent_uid:1000 ~socket_uid:1000 ~peer_uid:1000
        = Error "callback path must be absolute without symlinks"
        && E.connect_policy
             ~connect:(fun _ -> Error "unreached")
             ~peer_cred:(fun _ -> Error "unreached")
             "relative.sock"
           = Error
               "callback path must be absolute without symlinks" };
    { probe_name = "connect-policy-symlink-refused";
      probe_passed =
        connect_policy_gate ~path:"/run/p.sock"
          ~canonical:"/run/real.sock" ~is_socket:true
          ~socket_mode:0o600 ~parent_is_dir:true ~parent_mode:0o700
          ~parent_uid:1000 ~socket_uid:1000 ~peer_uid:1000
        <> Ok () };
    { probe_name = "connect-policy-private-owner";
      probe_passed =
        connect_policy_gate ~path:"/run/p.sock"
          ~canonical:"/run/p.sock" ~is_socket:true
          ~socket_mode:0o660 ~parent_is_dir:true ~parent_mode:0o700
          ~parent_uid:1000 ~socket_uid:1000 ~peer_uid:1000
        <> Ok ()
        && connect_policy_gate ~path:"/run/p.sock"
             ~canonical:"/run/p.sock" ~is_socket:true
             ~socket_mode:0o600 ~parent_is_dir:true
             ~parent_mode:0o755 ~parent_uid:1000 ~socket_uid:1000
             ~peer_uid:1000
           <> Ok ()
        && connect_policy_gate ~path:"/run/p.sock"
             ~canonical:"/run/p.sock" ~is_socket:true
             ~socket_mode:0o600 ~parent_is_dir:true
             ~parent_mode:0o700 ~parent_uid:0 ~socket_uid:1000
             ~peer_uid:1000
           <> Ok ()
        && connect_policy_gate ~path:"/run/p.sock"
             ~canonical:"/run/p.sock" ~is_socket:false
             ~socket_mode:0o600 ~parent_is_dir:true
             ~parent_mode:0o700 ~parent_uid:1000 ~socket_uid:1000
             ~peer_uid:1000
           <> Ok () };
    { probe_name = "connect-policy-peer-uid";
      probe_passed =
        connect_policy_gate ~path:"/run/p.sock"
          ~canonical:"/run/p.sock" ~is_socket:true
          ~socket_mode:0o600 ~parent_is_dir:true ~parent_mode:0o700
          ~parent_uid:1000 ~socket_uid:1000 ~peer_uid:1001
        = Error "unexpected controller UID"
        && connect_policy_gate ~path:"/run/p.sock"
             ~canonical:"/run/p.sock" ~is_socket:true
             ~socket_mode:0o600 ~parent_is_dir:true
             ~parent_mode:0o700 ~parent_uid:1000 ~socket_uid:1000
             ~peer_uid:1000
           = Ok () };
    { probe_name = "ask-udp-never-escalates";
      probe_passed =
        ask_precheck ~protocol_is_socks5_udp:true
          ~review_requests:false ~has_transaction:false
          ~slots_available:32
        = Some (Ask_deny "not_allowed") };
    { probe_name = "ask-review-transaction-match";
      probe_passed =
        ask_precheck ~protocol_is_socks5_udp:false
          ~review_requests:true ~has_transaction:false
          ~slots_available:32
        = Some (Ask_deny "not_allowed")
        && ask_precheck ~protocol_is_socks5_udp:false
             ~review_requests:false ~has_transaction:true
             ~slots_available:32
           = Some (Ask_deny "not_allowed")
        && ask_precheck ~protocol_is_socks5_udp:false
             ~review_requests:true ~has_transaction:true
             ~slots_available:32
           = None };
    { probe_name = "ask-slots-busy";
      probe_passed =
        socket_policy_slots = C.socket_policy_slots
        && ask_precheck ~protocol_is_socks5_udp:false
             ~review_requests:false ~has_transaction:false
             ~slots_available:0
           = Some (Ask_deny "policy_busy")
        && destination_includes_protocol ~controller_pid:(Some 42)
             ~review_requests:false
        && not
             (destination_includes_protocol ~controller_pid:None
                ~review_requests:false) };
        { probe_name = "ask-reply-review-allow-once-only";
      probe_passed =
        ask_reply_decision ~review_requests:true
          ~reply:"\"allow_once\""
        = Ask_allow
        && ask_reply_decision ~review_requests:true ~reply:"true"
           = Ask_deny "policy_denied"
        && ask_reply_decision ~review_requests:true
             ~reply:"\"allow\""
           = Ask_deny "policy_denied" };
    { probe_name = "ask-reply-bool-destination";
      probe_passed =
        ask_reply_decision ~review_requests:false ~reply:"true"
        = Ask_allow
        && ask_reply_decision ~review_requests:false ~reply:"false"
           = Ask_deny "policy_denied"
        && ask_reply_decision ~review_requests:false
             ~reply:"\"allow_once\""
           = Ask_deny "policy_unavailable" };
    { probe_name = "ask-reply-oversized-and-truncated";
      probe_passed =
        max_policy_reply_bytes = C.max_policy_reply_bytes
        && ask_reply_decision ~review_requests:false
             ~reply:"true             "
           = Ask_deny "policy_unavailable"
        && ask_reply_decision ~review_requests:false ~reply:"tru"
           = Ask_deny "policy_unavailable"
        && ask_reply_decision ~review_requests:false
             ~reply:"true false"
           = Ask_deny "policy_unavailable" };
    { probe_name = "ask-exchange-outcomes";
      probe_passed =
        policy_ask_timeout_seconds = 30
        && ask_exchange_decision `Timeout
           = Ask_deny "policy_timeout"
        && ask_exchange_decision `Error
           = Ask_deny "policy_unavailable"
        && ask_exchange_decision `Denied
           = Ask_deny "policy_denied" };
    { probe_name = "build-proxy-ca-requires-mitm";
      probe_passed =
        build_proxy_gate ~mitm:false ~mitm_ca_present:true
          ~ready_file:false ~enabled:true ~review_requests:false
          ~allow_upstream_proxy:false
        = Error "CA override requires TLS interception in a policy"
        && build_proxy_gate ~mitm:true ~mitm_ca_present:true
             ~ready_file:false ~enabled:true ~review_requests:false
             ~allow_upstream_proxy:false
           = Ok () };
    { probe_name = "build-proxy-ready-requires-enabled";
      probe_passed =
        build_proxy_gate ~mitm:false ~mitm_ca_present:false
          ~ready_file:true ~enabled:false ~review_requests:false
          ~allow_upstream_proxy:false
        = Error "disabled proxy cannot publish readiness"
        && reserve_listeners_decision ~ready_file:true
             ~http_addr:false ~socks_addr:false
        && not
             (reserve_listeners_decision ~ready_file:false
                ~http_addr:false ~socks_addr:false) };
    { probe_name = "build-proxy-review-gates";
      probe_passed =
        build_proxy_gate ~mitm:false ~mitm_ca_present:false
          ~ready_file:false ~enabled:true ~review_requests:true
          ~allow_upstream_proxy:true
        = Error "request review requires direct transport"
        && build_proxy_gate ~mitm:true ~mitm_ca_present:false
             ~ready_file:false ~enabled:true ~review_requests:true
             ~allow_upstream_proxy:false
           = Error "reviewed TLS requires host-owned CA material" };
        { probe_name = "reloader-static";
      probe_passed =
        reloader_source_label = C.standalone_reloader_source_label
        && reloader_maybe_reload () = Ok None
        && reloader_reload_now 7 = Ok 7 };
    { probe_name = "run-session-gate";
      probe_passed =
        policy_session_handshake_timeout_seconds = 10
        && run_session_gate ~policy_session:true ~strict:false
             ~peer_pid:(Some 42) ~size:10
           = Error "expected a strict policy session"
        && run_session_gate ~policy_session:true ~strict:true
             ~peer_pid:(Some 0) ~size:10
           = Error "missing controller PID"
        && run_session_gate ~policy_session:true ~strict:true
             ~peer_pid:None ~size:10
           = Error "missing controller PID"
        && run_session_gate ~policy_session:true ~strict:true
             ~peer_pid:(Some 42) ~size:1048577
           = Error "oversized session config"
        && run_session_gate ~policy_session:true ~strict:true
             ~peer_pid:(Some 42) ~size:1048576
           = Ok 42 };
    { probe_name = "serve-order-and-lease";
      probe_passed =
        serve_order
        = [ "build_proxy"; "stage_readiness"; "run";
            "publish_readiness"; "wait" ]
        && lease_ended_error = "policy session ended" };
    { probe_name = "execution-scope-drop-unregisters";
      probe_passed =
        execution_scope_drop "tok"
        = L.execution_scope_drop "tok" };
    { probe_name = "wait-unscoped-pending";
      probe_passed =
        wait_for_remote_policy_deciders ~scoped:false
        = Wait_pending_forever
        && wait_for_remote_policy_deciders ~scoped:true
           = Wait_for_scope_close
        && A.decider_wait_of_scope None
           = A.Wait_pending_forever };
    { probe_name = "for-execution-already-scoped";
      probe_passed =
        for_execution_decision ~already_scoped:true
          ~register_ok:true ~has_policy_decider:true
          ~has_fallback_decider:true
          ~managed_allowed_domains_only:false
        = Error "cannot scope an execution-scoped network proxy"
        && A.for_execution_decision ~already_scoped:true
             ~has_policy_decider:true ~has_fallback_decider:true
             ~managed_allowed_domains_only:false
           = Error "cannot scope an execution-scoped network proxy" };
    { probe_name = "for-execution-register-and-fallback";
      probe_passed =
        for_execution_decision ~already_scoped:false
          ~register_ok:false ~has_policy_decider:true
          ~has_fallback_decider:false
          ~managed_allowed_domains_only:false
        <> Ok true
        && for_execution_decision ~already_scoped:false
             ~register_ok:true ~has_policy_decider:false
             ~has_fallback_decider:true
             ~managed_allowed_domains_only:false
           = Ok true
        && for_execution_decision ~already_scoped:false
             ~register_ok:true ~has_policy_decider:false
             ~has_fallback_decider:false
             ~managed_allowed_domains_only:false
           = Ok false };
    { probe_name = "for-execution-strict-drops-decider";
      probe_passed =
        for_execution_decision ~already_scoped:false
          ~register_ok:true ~has_policy_decider:true
          ~has_fallback_decider:true
          ~managed_allowed_domains_only:true
        = Ok false
        && L.for_execution ~already_scoped:false ~register_ok:true
             ~has_policy_decider:true ~has_fallback_decider:true
             ~managed_allowed_domains_only:true
           = Ok false };
    { probe_name = "revoke-credential-files-scope";
      probe_passed =
        revoke_credential_files None = []
        && revoke_credential_files (Some "tok")
           = L.revoke_credential_files (Some "tok") };
    { probe_name = "prepare-credential-file-gates";
      probe_passed =
        prepare_credential_file_gate ~has_scope:false
          ~execution_live:true
        = Error "credential files require an execution-scoped proxy"
        && prepare_credential_file_gate ~has_scope:true
             ~execution_live:false
           = Error "credential file execution has ended"
        && prepare_credential_file_gate ~has_scope:true
             ~execution_live:true
           = Ok ()
        && A.credential_files_require_scope_error
           = "credential files require an execution-scoped proxy" };
    { probe_name = "lib-cfg-gates-and-exports";
      probe_passed =
        lib_public_export_count = 113
        && lib_module_present ~os:"linux" "state"
        && not (lib_module_present ~os:"linux" "system_dns")
        && lib_module_present ~os:"macos" "system_dns"
        && not
             (lib_module_present ~os:"macos"
                "windows_proxy_ingress")
        && lib_module_present ~os:"windows"
             "windows_tcp_attribution" };
    { probe_name = "args-inline-value-and-help";
      probe_passed =
        parse_ok [ "--config=proxy.json"; "--strict" ]
        && (match E.parse_args linux_unix [ "--help" ] with
            | Ok (E.Help _) -> true
            | _ -> false) };
    { probe_name = "platform-verified-false";
      probe_passed =
        not platform_verified && not E.platform_verified } ]

let negative_probes_pass =
  List.for_all (fun probe -> probe.probe_passed) negative_probes

let deepened_bodies =
  List.map
    (fun name -> ("network-proxy/src/main.rs", name))
    [ "MAX_CONFIG_BYTES"; "Args"; "parse_loopback_addr";
      "readiness_io"; "stage_readiness"; "publish_readiness";
      "Args::parse_config"; "connect_policy";
      "SocketPolicy::decide"; "SocketPolicy::reviews_requests";
      "SocketPolicy::decide_transaction"; "SocketPolicy::ask";
      "Args::build_proxy"; "StaticConfigReloader::source_label";
      "StaticConfigReloader::maybe_reload";
      "StaticConfigReloader::reload_now"; "main"; "run";
      "Args::parse clap gates"; "readiness status document";
      "publish no-clobber guard"; "policy-socket absolute gate";
      "allowlist expansion gate"; "unix grants conflict gate";
      "callback canonical gate"; "callback private owner gate";
      "controller uid gate"; "ask udp refusal";
      "ask review transaction match"; "ask slot budget";
      "destination protocol inclusion"; "reply eof cap";
      "review allow_once reply"; "bool destination reply";
      "ask timeout mapping"; "ca override gate";
      "ready enabled gate"; "review direct transport gate";
      "reviewed tls ca gate"; "reserve listeners condition" ]
  @ List.map
      (fun name ->
        ("network-proxy/src/proxy/execution_scope.rs", name))
      [ "ExecutionScope::drop"; "wait_for_remote_policy_deciders";
        "for_execution"; "revoke_credential_files";
        "prepare_credential_file"; "already-scoped refusal";
        "register propagation"; "fallback decider fill";
        "strict allowlist decider drop"; "lifetime channel close" ]
  @ List.map
      (fun name -> ("network-proxy/src/lib.rs", name))
      [ "cfg-gated modules"; "public export surface" ]

let deepened_count = List.length deepened_bodies
