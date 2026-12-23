(* Live tunnel/UDS/inhibitor bodies, round 17 (tools
   side). Upstream: codex-rs/tcp-tunnel/src/{lib,ssh,
   transport,tcp,http2,websocket}.rs, codex-rs/uds/src/
   {lib,daemon_directory}.rs, codex-rs/utils/
   sleep-inhibitor/src/{lib,linux_inhibitor,macos,
   windows_inhibitor,dummy}.rs, codex-rs/utils/
   rustls-provider/src/lib.rs. Nothing is dialed,
   bound or spawned here (hard rule to 2026-12-24
   07:36 CST): admission/race/relay decisions are
   executable machines over injected results; the
   integrator owns sockets and processes. Credential
   handling is validation/presence only; no credential
   value is stored or rendered.

   ococ reuse (copy-style, no ocaml_opencode_lib link):
   Codex_live_spawn_socket_body Happy-Eyeballs/UDS
   vocabulary and Codex_live_http_client_body proxy
   route shapes reused as the semantic frame; ococ
   websocket/http_engine opencode shapes not reused.
   No ococ tunnel/inhibitor equivalent exists. *)

(* ============================================================ *)
(* 1. tcp-tunnel constants + setup errors (lib.rs)              *)
(* ============================================================ *)

let proxy_connect_timeout_s = 10
let max_field_section_size = 64 * 1024
let max_token_bytes = 64 * 1024
let quic_head_start_ms = 250
let quic_attempt_timeout_s = 5
let quic_max_idle_timeout_s = 30
let quic_keep_alive_s = 10
let relay_chunk_bytes = 64 * 1024
let ssh_stdin_buffer_bytes = 16 * 1024
let ssh_duplex_capacity = 64 * 1024

type setup_error =
  | Setup_timeout
  | Setup_rejected of int
  | Setup_connect_blocked of int
  | Setup_upgrade_rejected of int

let setup_error_display = function
  | Setup_timeout -> "SSH tunnel setup timed out"
  | Setup_upgrade_rejected status ->
      Printf.sprintf "WebSocket upgrade rejected with status %d" status
  | Setup_rejected status | Setup_connect_blocked status ->
      Printf.sprintf "CONNECT rejected with status %d" status

(* connect_rejection: 405/501, or 403 from the named
   intermediary (Server header prefix), is retryable-
   blocked; an ordinary 403 is an admission decision. *)
let connect_rejection ~status ~server_header =
  if status = 405 || status = 501 then Setup_connect_blocked status
  else if
    status = 403
    &&
    match server_header with
    | Some value -> String.starts_with ~prefix:"Zscaler/" value
    | None -> false
  then Setup_connect_blocked status
  else Setup_rejected status

(* safe_tunnel_error: only the HTTP status surfaces;
   blocked collapses to rejected; anything else is the
   generic stream failure (peer close text never
   reaches diagnostics). *)
let safe_tunnel_error = function
  | Some (Setup_rejected status) | Some (Setup_connect_blocked status) ->
      setup_error_display (Setup_rejected status)
  | Some Setup_timeout -> setup_error_display Setup_timeout
  | Some (Setup_upgrade_rejected status) ->
      setup_error_display (Setup_upgrade_rejected status)
  | None -> "SSH tunnel stream failed"

(* ============================================================ *)
(* 2. ProxyTarget parse + request (lib.rs)                      *)
(* ============================================================ *)

type proxy_target = {
  target_host : string;
  target_port : int;
  authority : string;
}

type proxy_url_parts = {
  scheme : string;
  username : string;
  has_password : bool;
  has_query : bool;
  has_fragment : bool;
  url_path : string;
  origin : string;
  host : string option;
  url_port : int option;
}

(* Validation order: HTTPS scheme, origin shape (no
   userinfo/query/fragment, path "/"), trusted origin,
   host present, target without '@', authority parses
   with non-empty host and nonzero port. Port falls
   back to 443. *)
let proxy_target_parse url ~trusted_origins ~target =
  if url.scheme <> "https" then Error "proxy URL must use HTTPS"
  else if
    url.username <> "" || url.has_password || url.has_query
    || url.has_fragment || url.url_path <> "/"
  then Error "proxy URL must be an HTTPS origin"
  else if not (List.mem url.origin trusted_origins) then
    Error "proxy URL origin is not trusted"
  else
    match url.host with
    | None -> Error "proxy URL has no host"
    | Some host ->
        if String.contains target '@' then
          Error "CONNECT target must not contain credentials"
        else
          let authority_host, authority_port =
            match String.rindex_opt target ':' with
            | Some i ->
                ( String.sub target 0 i,
                  int_of_string_opt
                    (String.sub target (i + 1)
                       (String.length target - i - 1)) )
            | None -> (target, None)
          in
          if authority_host = "" then
            Error "CONNECT target must include a nonzero port"
          else
            match authority_port with
            | Some port when port <> 0 ->
                Ok
                  {
                    target_host = host;
                    target_port =
                      (match url.url_port with
                       | Some p -> p
                       | None -> 443);
                    authority = target;
                  }
            | _ -> Error "CONNECT target must include a nonzero port"

(* CONNECT request: authority-form URI, caller headers
   with Authorization inserted (overwrites). *)
let connect_request_headers headers =
  ("authorization", `Sensitive) :: List.remove_assoc "authorization" headers

(* tls_config: native roots, parsable certs only; empty
   store errors with the native load errors; ring
   provider, safe default versions, no client auth. *)
let tls_config_plan ~parsable_certs ~native_errors =
  if parsable_certs = 0 then
    Error
      (Printf.sprintf "no native TLS roots: %s"
         (String.concat ", " native_errors))
  else
    Ok
      [
        "provider:ring";
        "versions:safe-default";
        "roots:native-parsable";
        "client-auth:none";
      ]

(* H3 connect: per resolved peer, 5s attempt budget,
   wildcard bind matching peer family, field-section
   cap; first success wins, else the generic failure.
   Lookup errors propagate immediately. *)
let h3_bind_address ~peer_is_ipv4 =
  if peer_is_ipv4 then "0.0.0.0:0" else "[::]:0"

let h3_connect_outcome attempts =
  if List.exists Fun.id attempts then Ok ()
  else Error "HTTP/3 proxy connection failed"

(* check_h3_response / bridge: non-2xx is a setup
   rejection; upload EOF finishes the send side,
   download end shuts down local write; download
   completion wins the select without waiting upload. *)
type bridge_outcome = Bridge_both_done | Bridge_download_done

let bridge_select ~upload_done_first =
  if upload_done_first then Bridge_both_done else Bridge_download_done

(* ============================================================ *)
(* 3. ssh.rs destination + token file                           *)
(* ============================================================ *)

(* Only gateways shipped with the CLI may receive the
   signed-in account's credential. *)
let public_gateway = "https://codex-portals.api.openai.com"
let gateway_origins = [ public_gateway ]

type tunnel_args = {
  proxy_url : proxy_url_parts;
  environment_id : string option;
  port : int option; (* NonZeroU16 *)
  legacy_target : (string * int * bool) option;
    (* addr text, port, is_ipv4 *)
  has_token_file : bool;
  transport_mode : [ `Auto | `Connect | `Websocket ];
}

let valid_environment_id id =
  let len = String.length id in
  len >= 1 && len <= 256
  && String.for_all
       (fun c ->
         (c >= '0' && c <= '9')
         || (c >= 'a' && c <= 'z')
         || (c >= 'A' && c <= 'Z')
         || c = '-' || c = '_')
       id

(* ssh_destination: legacy target needs IPv4 + nonzero
   port + token file, no extra headers; native path
   validates the environment id, authority is the
   gateway host:port (443 default), headers carry auth
   mode / environment / port (22 default). *)
let ssh_destination args =
  match args.legacy_target with
  | Some (addr, port, is_ipv4) ->
      if not (is_ipv4 && port <> 0 && args.has_token_file) then
        Error "invalid legacy CONNECT target"
      else
        (match
           proxy_target_parse args.proxy_url
             ~trusted_origins:gateway_origins ~target:addr
         with
         | Ok target -> Ok (target, [])
         | Error _ as e -> e)
  | None -> (
      match args.environment_id with
      | None -> Error "missing environment ID"
      | Some environment_id ->
          if not (valid_environment_id environment_id) then
            Error "invalid environment ID"
          else
            match args.proxy_url.host with
            | None -> Error "missing gateway host"
            | Some host ->
                let authority =
                  Printf.sprintf "%s:%d" host
                    (match args.proxy_url.url_port with
                     | Some p -> p
                     | None -> 443)
                in
                (match
                   proxy_target_parse args.proxy_url
                     ~trusted_origins:gateway_origins ~target:authority
                 with
                 | Error _ as e -> e
                 | Ok target ->
                     Ok
                       ( target,
                         [
                           ("x-portals-auth-mode", "oauth");
                           ("x-portals-environment-id", environment_id);
                           ( "x-portals-port",
                             string_of_int
                               (match args.port with
                                | Some p -> p
                                | None -> 22) );
                         ] )))

(* oauth_bearer validation (value never retained here):
   unpadded body non-empty, total < 64KiB, charset
   alnum + -._~+/ ; header marked sensitive. *)
let oauth_bearer_valid token =
  let unpadded =
    let n = String.length token in
    let rec cut i =
      if i > 0 && token.[i - 1] = '=' then cut (i - 1) else i
    in
    String.sub token 0 (cut n)
  in
  unpadded <> ""
  && String.length token < max_token_bytes
  && String.for_all
       (fun c ->
         (c >= '0' && c <= '9')
         || (c >= 'a' && c <= 'z')
         || (c >= 'A' && c <= 'Z')
         || List.mem c [ '-'; '.'; '_'; '~'; '+'; '/' ])
       unpadded

let oauth_bearer_error = "invalid access token"

(* Token file: regular file < 64KiB, unix mode & 0o077
   must be 0, removed before reading (one-use). *)
type token_file_plan =
  | Token_file_missing
  | Token_file_invalid
  | Token_file_not_private
  | Token_file_remove_then_read

let token_file_plan ~exists ~is_file ~size ~unix_mode =
  if not exists then Token_file_missing
  else if (not is_file) || size >= max_token_bytes then Token_file_invalid
  else
    match unix_mode with
    | Some mode when mode land 0o077 <> 0 -> Token_file_not_private
    | _ -> Token_file_remove_then_read

let token_file_error = function
  | Token_file_missing -> Some "missing token file"
  | Token_file_invalid -> Some "invalid private token file"
  | Token_file_not_private -> Some "token file must be private"
  | Token_file_remove_then_read -> None

(* Mode resolution: legacy target + websocket is an
   error; legacy forces Connect; native keeps mode.
   Token is polled only after gateway verification
   (request future). *)
let tunnel_mode args =
  match (args.legacy_target, args.transport_mode) with
  | Some _, `Websocket -> Error "WebSocket requires native OAuth"
  | Some _, _ -> Ok `Connect
  | None, mode -> Ok mode

(* stdin relay: detached blocking reader named
   "ssh-stdin", 16KiB reads, Interrupted retries;
   relay completion or input completion both end via
   relay await (EOF even while stdin held open). *)
let ssh_stdin_thread_name = "ssh-stdin"

(* ============================================================ *)
(* 4. transport.rs race                                         *)
(* ============================================================ *)

(* Config: early data off, ALPN h3 for QUIC, GSO off on
   Linux only, idle 30s, keep-alive 10s. *)
let quic_config_plan ~linux =
  [
    ("early-data", "off");
    ("alpn", "h3");
    ("segmentation-offload", if linux then "off" else "on");
    ("max-idle-timeout-s", string_of_int quic_max_idle_timeout_s);
    ("keep-alive-s", string_of_int quic_keep_alive_s);
  ]

type connection_kind = Conn_http3 | Conn_http2 | Conn_websocket

(* open(): whole setup under the 10s timeout; websocket
   mode dials directly; a system proxy skips QUIC;
   otherwise TCP waits the 250ms QUIC head start and
   the two race biased (first polled wins ties). *)
type open_plan =
  | Open_websocket_direct
  | Open_via_system_proxy
  | Open_race_quic_tcp

let open_plan ~mode ~has_system_proxy =
  match mode with
  | `Websocket -> Open_websocket_direct
  | _ -> if has_system_proxy then Open_via_system_proxy else Open_race_quic_tcp

let tcp_head_start_delay_ms ~has_system_proxy =
  if has_system_proxy then 0 else quic_head_start_ms

(* admit retry: only Auto + Http2 connection + blocked
   CONNECT retries once over WebSocket (the TCP attempt
   owns the sole retry; blocked H3 leaves it racing). *)
let admit_retry_websocket ~mode ~connection ~error =
  mode = `Auto && connection = Conn_http2
  &&
  match error with Setup_connect_blocked _ -> true | _ -> false

(* finish_setup: first connection failure admits the
   other; otherwise both admit concurrently (request
   cloned), biased select. *)
type finish_setup_plan =
  | Admit_other_only
  | Admit_both_race

let finish_setup_plan ~first_ok =
  if first_ok then Admit_both_race else Admit_other_only

(* complete_or_try_other: Rejected/UpgradeRejected are
   terminal; ConnectBlocked terminal unless Auto;
   Timeout and all other errors try the other. *)
let complete_or_try_other ~mode = function
  | Ok () -> `Done
  | Error (Setup_rejected _) | Error (Setup_upgrade_rejected _) ->
      `Terminal
  | Error (Setup_connect_blocked _) ->
      if mode = `Auto then `Try_other else `Terminal
  | Error Setup_timeout -> `Try_other

(* Connection::ready by ALPN: h2 -> Http2 handshake;
   http/1.1 or none -> WebSocket unless Connect mode;
   anything else unsupported. *)
let connection_ready ~alpn ~mode =
  match alpn with
  | Some "h2" -> Ok Conn_http2
  | (Some "http/1.1" | None) when mode <> `Connect -> Ok Conn_websocket
  | _ -> Error "unsupported gateway ALPN"

(* admit transport-closed wording per kind. *)
let admit_closed_error = function
  | Conn_http3 -> "HTTP/3 proxy transport closed"
  | Conn_http2 -> "HTTP/2 proxy transport closed"
  | Conn_websocket -> "WebSocket handshake failed"

let admit_send_context = function
  | Conn_http3 -> Some "sending CONNECT"
  | Conn_http2 | Conn_websocket -> None

let h3_response_context = "receiving CONNECT response"

(* Tunnel relay: H3 waits idle alongside forwarding
   (idle completion still awaits forward); H2 connection
   error maps to closed wording, clean connection end
   awaits forward, then the connection itself. *)
type relay_plan = Relay_websocket | Relay_http3 | Relay_http2

let relay_plan = function
  | Conn_websocket -> Relay_websocket
  | Conn_http3 -> Relay_http3
  | Conn_http2 -> Relay_http2

(* ============================================================ *)
(* 5. tcp.rs dial                                               *)
(* ============================================================ *)

(* ALPN by mode. *)
let tcp_alpn = function
  | `Auto -> [ "h2"; "http/1.1" ]
  | `Connect -> [ "h2" ]
  | `Websocket -> [ "http/1.1" ]

(* system_proxy: Matcher::from_system intercept on the
   gateway URI (IPv6 host bracketed). *)
let gateway_uri target =
  let host =
    if String.contains target.target_host ':' then
      "[" ^ target.target_host ^ "]"
    else target.target_host
  in
  Printf.sprintf "https://%s:%d/" host target.target_port

(* Direct dial: all addresses race (JoinSet), nodelay,
   TLS then ready; first success wins; any invalid-
   certificate in the chain downgrades the final error
   wording; panics ignored. *)
let dial_outcome ~any_success ~any_invalid_certificate =
  if any_success then Ok ()
  else if any_invalid_certificate then
    Error "proxy certificate verification failed"
  else Error "proxy connection failed"

let invalid_tls_server_name_error = "invalid proxy TLS server name"

(* Through proxy: scheme must be http/https; proxy TLS
   ALPN cleared, http1 enabled, basic auth attached
   when present; then gateway TLS over the tunnel. *)
let proxy_scheme_supported = function
  | Some "http" | Some "https" -> true
  | _ -> false

let unsupported_proxy_scheme_error = "unsupported HTTPS proxy scheme"

(* ============================================================ *)
(* 6. http2.rs                                                  *)
(* ============================================================ *)

let h2_copy_buffer = 64 * 1024

(* Handshake: ALPN must be h2; header list cap =
   field-section size, send buffer 64KiB, initial max
   send streams 0, push disabled; readiness requires
   peer SETTINGS admitting a stream (max concurrent
   send streams > 0) before credentials are sent;
   connection end during setup is closed wording. *)
let h2_handshake_plan ~alpn =
  if alpn <> Some "h2" then Error "proxy did not negotiate HTTP/2"
  else
    Ok
      [
        ("max-header-list-size", string_of_int max_field_section_size);
        ("max-send-buffer-size", string_of_int h2_copy_buffer);
        ("initial-max-send-streams", "0");
        ("enable-push", "false");
      ]

let h2_ready ~max_concurrent_send_streams ~connection_ended =
  if connection_ended then Error "HTTP/2 proxy closed during setup"
  else if max_concurrent_send_streams > 0 then Ok true
  else Ok false

(* admit: ready -> send_request(end_of_stream=false) ->
   response; non-2xx resets CANCEL and rejects; every
   stream error collapses to the generic wording. *)
let h2_stream_error = "HTTP/2 CONNECT stream failed"

let h2_admit_outcome ~status =
  if status >= 200 && status < 300 then `Admitted
  else `Reset_cancel_and_reject

(* bridge contexts. *)
let h2_bridge_contexts =
  [
    "reading local TCP";
    "HTTP/2 send stream closed";
    "writing local TCP";
    "flushing local TCP";
    "half-closing local TCP";
  ]

(* Upload reserves capacity then sends in capacity-sized
   splits; download releases flow-control capacity per
   chunk after write+flush. *)
let h2_upload_splits ~capacity ~data_len =
  let rec go remaining acc =
    if remaining <= 0 then List.rev acc
    else
      let take = min capacity remaining in
      go (remaining - take) (take :: acc)
  in
  if capacity <= 0 then [] else go data_len []

(* ============================================================ *)
(* 7. websocket.rs                                              *)
(* ============================================================ *)

let websocket_protocol = "portals-tcp-v1"
let websocket_chunk = 64 * 1024
let websocket_path = "/v1/tcp-tunnel"

(* native(): auth-mode header equals oauth. *)
let websocket_native headers =
  List.assoc_opt "x-portals-auth-mode" headers = Some "oauth"

(* admit: native gate, wss://{authority}/v1/tcp-tunnel,
   request headers extended then protocol inserted,
   message+frame caps 64KiB, handshake on the verified
   socket (no redirects/proxy/trust reselection);
   HTTP error -> UpgradeRejected, else generic. *)
let websocket_upgrade_url authority =
  Printf.sprintf "wss://%s%s" authority websocket_path

type websocket_admit_error =
  | Ws_not_native
  | Ws_missing_authority
  | Ws_upgrade_rejected of int
  | Ws_handshake_failed

let websocket_admit_error_display = function
  | Ws_not_native -> "WebSocket requires native OAuth"
  | Ws_missing_authority -> "missing gateway authority"
  | Ws_upgrade_rejected status ->
      setup_error_display (Setup_upgrade_rejected status)
  | Ws_handshake_failed -> "WebSocket handshake failed"

(* relay: one binary message per read; empty binary =
   half-close (sent on upload EOF too). Download:
   empty binary drops writer (duplicate EOF errors),
   data after EOF errors, ping/pong serviced, Close
   normal-or-none after EOF completes, text/frame/
   other close is unexpected, stream end without EOF
   errors. Biased select: download-first completion
   means closed before upload EOF. Final tx flush
   sends the queued Close reply. *)
type ws_download_state = { mutable ws_eof_seen : bool }

type ws_message =
  | Ws_binary of int (* byte length *)
  | Ws_ping
  | Ws_pong
  | Ws_close of int option (* code *)
  | Ws_text
  | Ws_frame

type ws_download_action =
  | Ws_write_and_flush
  | Ws_shutdown_writer
  | Ws_ignore
  | Ws_complete
  | Ws_error of string

let ws_download_step state message =
  match message with
  | Ws_binary 0 ->
      if state.ws_eof_seen then Ws_error "duplicate tunnel EOF"
      else (
        state.ws_eof_seen <- true;
        Ws_shutdown_writer)
  | Ws_binary _ ->
      if state.ws_eof_seen then Ws_error "tunnel data after EOF"
      else Ws_write_and_flush
  | Ws_ping | Ws_pong -> Ws_ignore
  | Ws_close code
    when state.ws_eof_seen
         && (code = None || code = Some 1000) ->
      Ws_complete
  | Ws_text | Ws_frame | Ws_close _ ->
      Ws_error "unexpected tunnel message"

let ws_download_stream_end_error = "tunnel closed without EOF"
let ws_closed_before_upload_eof = "tunnel closed before upload EOF"

(* ============================================================ *)
(* 8. uds crate (lib.rs + daemon_directory.rs)                  *)
(* ============================================================ *)

let socket_dir_mode = 0o700
let socket_dir_permission_bits = 0o777

(* Unix prepare_private_socket_directory: create 0700;
   AlreadyExists -> symlink_metadata must be a dir
   (symlink to dir fails: not-a-dir wording), mode
   masked != 0700 is repaired to exact 0700. Windows:
   protected user-only DACL, existing dirs rejected
   unless already owner+DACL (host injection). *)
type private_dir_plan =
  | Private_dir_created
  | Private_dir_repair_mode
  | Private_dir_ok
  | Private_dir_not_a_directory of string
  | Private_dir_propagate_error

let private_dir_plan_unix ~create_result ~is_dir ~mode ~path =
  match create_result with
  | `Created -> Private_dir_created
  | `Other_error -> Private_dir_propagate_error
  | `Already_exists ->
      if not is_dir then
        Private_dir_not_a_directory
          (Printf.sprintf
             "socket directory path exists and is not a directory: %s"
             path)
      else if mode land socket_dir_permission_bits <> socket_dir_mode
      then Private_dir_repair_mode
      else Private_dir_ok

(* Stale path: unix = symlink_metadata file_type is
   socket (error propagates when missing); windows =
   try_exists. *)
let is_stale_socket_path ~windows ~exists ~is_socket =
  if windows then exists else is_socket

(* Connect retry: InvalidInput (sun_path overflow)
   canonicalizes and retries once. *)
let uds_connect_plan ~first_error_kind =
  match first_error_kind with
  | Some "InvalidInput" -> `Canonicalize_and_retry
  | Some _ -> `Propagate
  | None -> `Connected

(* Windows stream shutdown: flush, then direct
   Shutdown::Write (compat close only flushes);
   blocking socket task failure wording. *)
let windows_blocking_task_error err =
  Printf.sprintf "blocking socket task failed: %s" err

(* Shared daemon directory: canonical /tmp (macOS
   /private/tmp) + codex-daemon-{euid}; independent of
   HOME/TMPDIR/CODEX_HOME/settings. Prepare creates
   0700 and rejects symlink/wrong-owner/wrong-mode
   with PermissionDenied wording (no repair). *)
let shared_daemon_socket_directory ~canonical_tmp ~euid =
  Printf.sprintf "%s/codex-daemon-%d" canonical_tmp euid

type daemon_dir_plan =
  | Daemon_dir_ok
  | Daemon_dir_permission_denied
  | Daemon_dir_propagate_error

let daemon_dir_error =
  "app-server socket directory must be a user-owned directory with \
   mode 0700"

let daemon_dir_plan ~create_result ~is_dir ~uid ~euid ~mode =
  match create_result with
  | `Other_error -> Daemon_dir_propagate_error
  | `Created | `Already_exists ->
      if (not is_dir) || uid <> euid
         || mode land socket_dir_permission_bits <> socket_dir_mode
      then Daemon_dir_permission_denied
      else Daemon_dir_ok

(* ============================================================ *)
(* 9. sleep-inhibitor                                           *)
(* ============================================================ *)

type sleep_inhibitor = {
  enabled : bool;
  mutable turn_running : bool;
  mutable platform_active : bool;
}

let sleep_inhibitor_new enabled =
  { enabled; turn_running = false; platform_active = false }

type inhibitor_action = Inhibitor_acquire | Inhibitor_release

(* set_turn_running records state always; disabled
   releases; enabled acquires/releases with the turn. *)
let set_turn_running inhibitor running =
  inhibitor.turn_running <- running;
  if not inhibitor.enabled then (
    inhibitor.platform_active <- false;
    Inhibitor_release)
  else if running then (
    inhibitor.platform_active <- true;
    Inhibitor_acquire)
  else (
    inhibitor.platform_active <- false;
    Inhibitor_release)

(* Linux backends, preferred-first ordering. *)
type linux_backend = Systemd_inhibit | Gnome_session_inhibit

let linux_backend_name = function
  | Systemd_inhibit -> "systemd-inhibit"
  | Gnome_session_inhibit -> "gnome-session-inhibit"

let inhibitor_assertion_reason = "Codex is running an active turn"
let inhibitor_app_id = "codex"
let blocker_sleep_seconds = "2147483647"

let linux_backend_argv = function
  | Systemd_inhibit ->
      [
        "systemd-inhibit";
        "--what=idle";
        "--mode=block";
        "--who";
        inhibitor_app_id;
        "--why";
        inhibitor_assertion_reason;
        "--";
        "sleep";
        blocker_sleep_seconds;
      ]
  | Gnome_session_inhibit ->
      [
        "gnome-session-inhibit";
        "--inhibit";
        "idle";
        "--reason";
        inhibitor_assertion_reason;
        "sleep";
        blocker_sleep_seconds;
      ]

let linux_backend_order preferred =
  match preferred with
  | Some Gnome_session_inhibit ->
      [ Gnome_session_inhibit; Systemd_inhibit ]
  | Some Systemd_inhibit | None ->
      [ Systemd_inhibit; Gnome_session_inhibit ]

(* Linux acquire: live child -> no-op; exited/errored
   child -> warn + fallback attempt; spawn then
   immediate try_wait probe (exited-immediately or
   probe-error kills+reaps, InvalidInput errors are
   child-exited and unlogged); NotFound spawn failures
   unlogged; total failure warns once until a success
   resets missing_backend_logged. Stdio all null;
   pre_exec PDEATHSIG=SIGTERM + ppid recheck raise. *)
type linux_acquire_outcome =
  | Linux_already_active
  | Linux_acquired of linux_backend
  | Linux_unavailable of { warn_no_backend : bool }

let linux_acquire ~active_child_alive ~preferred ~spawn_results
    ~missing_backend_logged =
  if active_child_alive then Linux_already_active
  else
    let order = linux_backend_order preferred in
    let rec go = function
      | [] ->
          Linux_unavailable
            { warn_no_backend = not missing_backend_logged }
      | backend :: rest ->
          if List.assoc_opt backend spawn_results = Some true then
            Linux_acquired backend
          else go rest
    in
    go order

let linux_child_exited_error_kind = "InvalidInput"

let linux_warnings =
  [
    "Linux sleep inhibitor backend exited unexpectedly; attempting \
     fallback";
    "Failed to query Linux sleep inhibitor backend status; attempting \
     restart";
    "Linux sleep inhibitor backend exited immediately";
    "Failed to query Linux sleep inhibitor backend status after spawn";
    "Failed to stop Linux sleep inhibitor backend after status probe \
     failure";
    "Failed to reap Linux sleep inhibitor backend after status probe \
     failure";
    "Failed to start Linux sleep inhibitor backend";
    "No Linux sleep inhibitor backend is available";
    "Failed to stop Linux sleep inhibitor backend";
    "Failed to reap Linux sleep inhibitor backend";
  ]

(* macOS IOKit assertion / Windows PowerCreateRequest+
   PowerSetRequest(SystemRequired) / dummy no-op:
   acquire/release idempotent at this layer. *)
type inhibitor_platform = Inhibitor_linux | Inhibitor_macos
  | Inhibitor_windows | Inhibitor_dummy

let inhibitor_platform_mechanism = function
  | Inhibitor_linux -> "systemd-inhibit|gnome-session-inhibit"
  | Inhibitor_macos -> "IOKit power assertion"
  | Inhibitor_windows -> "PowerRequestSystemRequired"
  | Inhibitor_dummy -> "no-op"

(* ============================================================ *)
(* 10. rustls-provider                                          *)
(* ============================================================ *)

let required_signature_scheme = "ECDSA_NISTP521_SHA512"

(* Once: install aws-lc-rs default; install error
   (host pre-installed) returns silently; otherwise
   the installed provider must exist (panic wording)
   and support the required scheme (assert wording). *)
type rustls_provider_outcome =
  | Provider_installed
  | Provider_preinstalled_preserved
  | Provider_missing_panic
  | Provider_scheme_assert

let rustls_provider_outcome ~install_ok ~provider_present
    ~supports_required_scheme =
  if not install_ok then Provider_preinstalled_preserved
  else if not provider_present then Provider_missing_panic
  else if not supports_required_scheme then Provider_scheme_assert
  else Provider_installed

let rustls_provider_missing_panic =
  "aws-lc-rs rustls crypto provider should be installed"

let rustls_provider_scheme_assert =
  Printf.sprintf
    "installed rustls crypto provider must support %s"
    required_signature_scheme
