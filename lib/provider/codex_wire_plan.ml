(* Real-transport wiring semantics: the ordered wire plan that
   maps upstream codex transport behaviour onto the ococ
   sqrequest subprocess engine. Transcription only (user hard
   instruction to 2026-12-24 07:36 CST): no network, login or
   dialogue testing; this module is pure decision/encoding
   logic plus frame codecs, so every ordering claim below can
   be checked by reading, and the eventual live wiring has one
   place that states the sequence it must follow.

   Upstream (openai/codex 52baeae):
   - websocket-client/src/lib.rs (WebSocketConnector::connect /
     connect_loopback_direct / connect_with_route: network
     policy permit, ChatGPT cookie injection, proxy-route
     resolution, cookie storage from accepted AND rejected
     upgrades, routing affinity, permit revocation on read and
     write) and websocket-client/src/dialer.rs (route arms,
     proxy endpoint parsing incl. the https-proxy port capture,
     Happy Eyeballs with a 250ms stagger, loopback filtering,
     proxy TLS then CONNECT then target TLS then upgrade).
   - http-client/src/transport.rs (ReqwestTransport send /
     execute / stream_with_deadline ordering, error mapping,
     bounded bodies, deadline ends at headers for success and
     after the error body for failure),
     http-client/src/client_tls.rs (explicit roots replace
     environment roots, PEM identity requires HTTPS),
     http-client/src/route_aware_redirect.rs and
     tls_backend_fallback.rs via Codex_http_engine.
   - login/src/oauth/client.rs (OAuthClient::exchange POST
     construction and response branch order) over the endpoint
     presets already in Codex_login_flow.
   - feedback/src/upload.rs + report_upload.rs (envelope
     request construction, gzip-magic Content-Encoding, shared
     deadline, event-never-replayed) over Codex_sentry_feedback.
   - realtime-webrtc/src/{client,session,protocol,
     message_reader}.rs (helper exchange ordering and budgets)
     over Codex_webrtc_signaling; SDP creation itself is the
     realtime endpoint in Codex_realtime.

   Reuse (iron rule, sqrequest transport 100% reused): the
   engine is ococ sqrequest/ (sqrequest.ml + sq_tls.ml +
   sq_dns.ml), driven exactly as ococ drives it. Its three
   frame contracts are transcribed here as codecs: resident
   host mode (no argv), one-shot --curl-compat, and --ws
   NDJSON. Nothing opencode-shaped crosses the boundary:
   request shaping (URL, headers, body, redirect budget) is
   codex semantics decided by the caller; sqrequest supplies
   DNS, Happy-Eyeballs TCP, the Bun-shaped TLS 1.3/1.2
   handshake, HTTP/1.1 framing, redirect execution,
   decompression and the RFC 6455 client. Where upstream
   (reqwest/rustls/tokio-tungstenite) and sqrequest differ in
   mechanism but not in observable codex semantics, the plan
   records both spellings so the integrator can see which
   side owns each step. Known mechanism differences, stated
   once: sqrequest speaks HTTP/1.1 only (ALPN http/1.1; the
   h2 preference policy stays in Codex_http_engine and
   degrades on the wire), its ClientHello is Bun-shaped
   rather than rustls-shaped, PSK resumption lives inside the
   resident host process (one-shot children start cold), and
   the --ws mode does not consult the proxy environment
   (Bun applies it to fetch only), so a proxied WebSocket
   route cannot be expressed through --ws today and is
   reported as such by [ws_route_expressible] instead of
   silently dialing direct. *)

module J = Codex_json
module U = Codex_encoding_utilities
module T = Codex_transport

(* ---------- shared small helpers ---------- *)

let lowercase = String.lowercase_ascii

let header_present headers name =
  List.exists (fun (k, _) -> lowercase k = name) headers

let header_values headers name =
  List.filter_map
    (fun (k, v) -> if lowercase k = name then Some v else None)
    headers

let header_first headers name =
  match header_values headers name with v :: _ -> Some v | [] -> None

let starts_with ~prefix s =
  let lp = String.length prefix in
  String.length s >= lp && String.sub s 0 lp = prefix

let ends_with ~suffix s =
  let ls = String.length suffix and l = String.length s in
  l >= ls && String.sub s (l - ls) ls = suffix

(* Standard base64 with padding (sqrequest ws_base64 and the
   RFC 6455 accept value); Codex_encoding_utilities carries the url-safe
   no-pad spelling used by JWT/PKCE, which is a different
   alphabet and must not be substituted here. *)
let base64_encode s =
  let alphabet =
    "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
  in
  let buf = Buffer.create ((String.length s + 2) / 3 * 4) in
  let rec go i =
    if i < String.length s then begin
      let a = Char.code s.[i] in
      let b = if i + 1 < String.length s then Char.code s.[i + 1] else 0 in
      let c = if i + 2 < String.length s then Char.code s.[i + 2] else 0 in
      Buffer.add_char buf alphabet.[a lsr 2];
      Buffer.add_char buf alphabet.[((a land 3) lsl 4) lor (b lsr 4)];
      Buffer.add_char buf
        (if i + 1 < String.length s then
           alphabet.[((b land 15) lsl 2) lor (c lsr 6)]
         else '=');
      Buffer.add_char buf
        (if i + 2 < String.length s then alphabet.[c land 63] else '=');
      go (i + 3)
    end
  in
  go 0;
  Buffer.contents buf

(* ---------- 1. dial plan: socket/TLS handshake order ----------

   One ordered step list per route arm. The order is the
   semantics: policy before socket, cookie before route
   resolution is awaited, proxy TLS before CONNECT, CONNECT
   before target TLS, target TLS before the HTTP request or
   WebSocket upgrade, cookie storage after either outcome. *)

type scheme = Http | Https | Ws | Wss

let scheme_to_string = function
  | Http -> "http"
  | Https -> "https"
  | Ws -> "ws"
  | Wss -> "wss"

let scheme_is_tls = function Https | Wss -> true | Http | Ws -> false

let scheme_default_port = function
  | Https | Wss -> 443
  | Http | Ws -> 80

(* websocket_port (dialer.rs): explicit port wins, else the
   scheme default, else UnsupportedUrlScheme. *)
let websocket_port ~scheme ~explicit_port =
  match explicit_port with
  | Some port -> Ok port
  | None -> (
      match scheme with
      | Ws -> Ok 80
      | Wss -> Ok 443
      | Http | Https -> Error "unsupported URL scheme")

(* websocket_host (dialer.rs): no host is NoHostName, decided
   before any socket is opened. *)
let websocket_host = function
  | Some host when host <> "" -> Ok host
  | _ -> Error "no host name"

(* host_port (dialer.rs): a bare IPv6 literal is bracketed. *)
let host_port host port =
  if String.contains host ':' && not (starts_with ~prefix:"[" host) then
    Printf.sprintf "[%s]:%d" host port
  else Printf.sprintf "%s:%d" host port

(* is_loopback_destination (lib.rs): "localhost" case-
   insensitively, or an IP literal (brackets stripped) that
   is loopback. A DNS name that merely resolves to loopback
   does not qualify at this gate; the dialer re-checks the
   resolved addresses (loopback_addresses). *)
let is_loopback_destination host =
  match host with
  | None -> false
  | Some host ->
      let bare =
        if starts_with ~prefix:"[" host && ends_with ~suffix:"]" host then
          String.sub host 1 (String.length host - 2)
        else host
      in
      lowercase host = "localhost"
      || bare = "::1"
      || starts_with ~prefix:"127." bare

let loopback_direct_refusal =
  "direct WebSocket connections require a loopback destination"

let loopback_resolved_refusal =
  "direct WebSocket connections must resolve to a loopback address"

(* OutboundProxyRoute arms as the dialer sees them. *)
type proxy_route =
  | Transport_default
      (* Tungstenite's own dialer resolves HTTP_PROXY /
         HTTPS_PROXY / ALL_PROXY / NO_PROXY before opening the
         socket; codex does not pre-resolve. *)
  | Direct
  | Proxy of { url : string; no_proxy : string option }

type tls_mode =
  | Explicit_codex_tls
      (* Native roots + configured custom CA, built eagerly at
         connector construction; a build failure fails the
         connector, not the first dial. *)
  | Rustls_config
  | Tungstenite_default
      (* No explicit config for the target; an HTTPS proxy
         still builds the Codex config for its tunnel. *)

type dial_step =
  | Acquire_network_permit
  | Inject_chatgpt_cookie_if_absent
  | Resolve_proxy_route
  | Resolve_dns of string (* authority being resolved *)
  | Happy_eyeballs_tcp of string
  | Filter_loopback_addresses
  | Set_tcp_nodelay
  | Proxy_tls_handshake of { sni : string; config : tls_mode }
  | Proxy_connect_tunnel of { host : string; port : int }
  | Target_tls_handshake of { sni : string; config : tls_mode }
  | Send_http_request
  | Send_websocket_upgrade
  | Store_response_cookies
  | Capture_routing_affinity
  | Hold_permit_until_close

let dial_step_to_string = function
  | Acquire_network_permit -> "acquire network policy permit"
  | Inject_chatgpt_cookie_if_absent ->
      "insert ChatGPT cookie header if the request has none"
  | Resolve_proxy_route -> "resolve outbound proxy route"
  | Resolve_dns authority -> "resolve DNS for " ^ authority
  | Happy_eyeballs_tcp authority ->
      "Happy Eyeballs TCP connect to " ^ authority
  | Filter_loopback_addresses ->
      "drop resolved addresses that are not loopback"
  | Set_tcp_nodelay -> "set TCP_NODELAY"
  | Proxy_tls_handshake { sni; _ } ->
      "TLS handshake to proxy (SNI " ^ sni ^ ")"
  | Proxy_connect_tunnel { host; port } ->
      Printf.sprintf "HTTP CONNECT tunnel to %s" (host_port host port)
  | Target_tls_handshake { sni; _ } ->
      "TLS handshake to target (SNI " ^ sni ^ ")"
  | Send_http_request -> "send HTTP request head and body"
  | Send_websocket_upgrade -> "send WebSocket upgrade request"
  | Store_response_cookies ->
      "store ChatGPT response cookies (accepted or rejected)"
  | Capture_routing_affinity -> "capture scoped routing affinity cookie"
  | Hold_permit_until_close ->
      "hold network permit for the connection lifetime"

(* Proxy endpoint parsing (dialer.rs ProxyEndpoint::parse):
   an https proxy keeps its port (443 default captured BEFORE
   the scheme rewrite, because URL normalization would drop
   it) and is then spoken to as http-over-TLS; an unsupported
   proxy scheme keeps its own error, every other parse
   failure is InvalidProxyConfig with the URL redacted. *)
type proxy_endpoint = {
  proxy_scheme : string;
  proxy_host : string;
  proxy_port : int;
  proxy_tls : bool;
  proxy_has_auth : bool;
}

let invalid_proxy_config = "invalid proxy configuration: <redacted>"

let parse_proxy_endpoint url =
  (* scheme://[userinfo@]host[:port][/...] *)
  let find_sub sub start =
    let ls = String.length sub and ln = String.length url in
    let rec go i =
      if i + ls > ln then None
      else if String.sub url i ls = sub then Some i
      else go (i + 1)
    in
    go start
  in
  match find_sub "://" 0 with
  | None -> Error invalid_proxy_config
  | Some i ->
      let scheme = lowercase (String.sub url 0 i) in
      if scheme <> "http" && scheme <> "https" then
        Error "unsupported proxy scheme"
      else
        let rest = String.sub url (i + 3) (String.length url - i - 3) in
        let authority =
          match String.index_opt rest '/' with
          | Some j -> String.sub rest 0 j
          | None -> rest
        in
        let has_auth, authority =
          match String.rindex_opt authority '@' with
          | Some j ->
              ( true,
                String.sub authority (j + 1)
                  (String.length authority - j - 1) )
          | None -> (false, authority)
        in
        let default_port = if scheme = "https" then 443 else 80 in
        let host, port =
          if starts_with ~prefix:"[" authority then
            match String.index_opt authority ']' with
            | Some j ->
                let host = String.sub authority 1 (j - 1) in
                let port =
                  if
                    j + 1 < String.length authority
                    && authority.[j + 1] = ':'
                  then
                    int_of_string_opt
                      (String.sub authority (j + 2)
                         (String.length authority - j - 2))
                    |> Option.value ~default:default_port
                  else default_port
                in
                (host, port)
            | None -> (authority, default_port)
          else
            match String.rindex_opt authority ':' with
            | Some j -> (
                match
                  int_of_string_opt
                    (String.sub authority (j + 1)
                       (String.length authority - j - 1))
                with
                | Some p -> (String.sub authority 0 j, p)
                | None -> (authority, default_port))
            | None -> (authority, default_port)
        in
        if host = "" then Error invalid_proxy_config
        else
          Ok
            {
              proxy_scheme = scheme;
              proxy_host = host;
              proxy_port = port;
              proxy_tls = scheme = "https";
              proxy_has_auth = has_auth;
            }

(* The dial sequence for one connection. [kind] distinguishes
   the final send; everything before it is shared between the
   HTTP client and the WebSocket connector upstream, which is
   why both are planned here. *)
type dial_kind = Http_request | Websocket_upgrade

let dial_plan ~kind ~scheme ~host ~port ~route ~tls_mode ~tcp_nodelay
    ~loopback_direct =
  let target_authority = host_port host port in
  let finish =
    (match kind with
     | Http_request -> [ Send_http_request ]
     | Websocket_upgrade -> [ Send_websocket_upgrade ])
    @ [ Store_response_cookies; Capture_routing_affinity;
        Hold_permit_until_close ]
  in
  let target_tls =
    if scheme_is_tls scheme then
      [ Target_tls_handshake { sni = host; config = tls_mode } ]
    else []
  in
  let nodelay = if tcp_nodelay then [ Set_tcp_nodelay ] else [] in
  let direct_steps =
    [ Resolve_dns target_authority ]
    @ (if loopback_direct then [ Filter_loopback_addresses ] else [])
    @ [ Happy_eyeballs_tcp target_authority ] @ nodelay @ target_tls
  in
  let body =
    match route with
    | Transport_default ->
        (* The transport's own dialer owns proxy resolution,
           DNS, TCP, TLS and the upgrade as one step; codex
           only brackets it with policy and cookies. *)
        [ Resolve_dns target_authority; Happy_eyeballs_tcp target_authority ]
        @ nodelay @ target_tls
    | Direct -> direct_steps
    | Proxy { url; no_proxy = _ } -> (
        match parse_proxy_endpoint url with
        | Error _ -> direct_steps
        | Ok proxy ->
            let proxy_authority =
              host_port proxy.proxy_host proxy.proxy_port
            in
            [ Resolve_dns proxy_authority;
              Happy_eyeballs_tcp proxy_authority ]
            @ nodelay
            @ (if proxy.proxy_tls then
                 (* Even under Tungstenite_default the proxy
                    tunnel builds the Codex TLS config; the
                    SNI is the proxy host, never the target. *)
                 [
                   Proxy_tls_handshake
                     {
                       sni = proxy.proxy_host;
                       config =
                         (match tls_mode with
                          | Tungstenite_default -> Explicit_codex_tls
                          | mode -> mode);
                     };
                 ]
               else [])
            @ [ Proxy_connect_tunnel { host; port } ] @ target_tls)
  in
  [ Acquire_network_permit; Inject_chatgpt_cookie_if_absent;
    Resolve_proxy_route ]
  @ body @ finish

(* A proxied WebSocket cannot be expressed through sqrequest
   --ws (no proxy environment in that mode); HTTP requests
   can, because --curl-compat and host mode resolve the proxy
   environment per hop. Reporting this beats dialing direct
   and leaking the destination past the proxy policy. *)
let ws_route_expressible = function
  | Direct | Transport_default -> true
  | Proxy _ -> false

(* Permit revocation (lib.rs poll_policy): read and write
   directions revoke independently; a revoked read delivers
   one PermissionDenied error then end-of-stream, a revoked
   write fails ready/flush/close, and the inner stream is
   dropped either way. *)
type permit_outcome =
  | Permit_ok
  | Permit_revoked_read
  | Permit_revoked_write

let permit_revocation ~direction ~revoked ~already_terminated =
  if not revoked then Permit_ok
  else
    match direction with
    | `Read -> if already_terminated then Permit_ok else Permit_revoked_read
    | `Write -> Permit_revoked_write

let network_policy_denial_is_retryable = false
(* network_policy_denial (lib.rs): a policy denial recovered
   from the I/O error boundary is deterministic; callers must
   not retry it as a transient connect failure. *)

(* ---------- 2. Happy Eyeballs attempt order ----------

   connect_happy_eyeballs (dialer.rs) and Sq_tls.race_connect
   agree on the shape: first address immediately, the rest
   interleaved alternate-family-first, a new attempt every
   250ms or immediately when an attempt fails, first success
   wins and the losers are closed. sqrequest adds a total
   connect budget (SQREQUEST_CONNECT_TIMEOUT_MS, 30s) and a
   phase timeout (SQREQUEST_PHASE_TIMEOUT_MS, 60s) that is
   raised to the 900s chunk budget once the response head is
   in; upstream reqwest/tokio has no such phase split, the
   request timeout owns the whole exchange. *)

let happy_eyeballs_delay_ms = 250
let sqrequest_connect_budget_ms = 30_000
let sqrequest_phase_timeout_ms = 60_000
let sqrequest_chunk_timeout_ms = 900_000

(* Interleave rule verbatim: partition the tail by whether it
   shares the first address's family; then repeatedly take
   alternate, then preferred. *)
let happy_eyeballs_order addresses =
  match addresses with
  | [] -> []
  | first :: rest ->
      let first_is_ipv4 = first in
      let preferred, alternate =
        List.partition (fun is_ipv4 -> is_ipv4 = first_is_ipv4) rest
      in
      let rec interleave pref alt acc =
        match (pref, alt) with
        | [], [] -> List.rev acc
        | p :: ps, [] -> interleave ps [] (p :: acc)
        | [], a :: as_ -> interleave [] as_ (a :: acc)
        | p :: ps, a :: as_ -> interleave ps as_ (p :: a :: acc)
      in
      first :: interleave preferred alternate []

(* Attempt scheduler state machine: [next_attempt_at] is
   reset on every launch, whether the launch was caused by a
   failure or by the stagger timer. An empty address list is
   InvalidInput "could not resolve to any address" before any
   socket; exhausting attempts surfaces the last error, and
   an attempts set that ends without an error is the
   "connection attempts ended without an error" fallback. *)
type eyeballs_state = {
  queued : int;
  in_flight : int;
  next_attempt_in_ms : int;
  last_error : string option;
}

type eyeballs_event =
  | Attempt_failed of string
  | Stagger_elapsed
  | Attempt_succeeded

type eyeballs_action =
  | Launch_next_attempt
  | Wait_for_attempts
  | Connected
  | Failed_with of string

let eyeballs_step state event =
  match event with
  | Attempt_succeeded -> (state, Connected)
  | Attempt_failed message ->
      let state =
        { state with in_flight = max 0 (state.in_flight - 1);
                     last_error = Some message }
      in
      if state.queued > 0 then
        ( { state with queued = state.queued - 1;
                       in_flight = state.in_flight + 1;
                       next_attempt_in_ms = happy_eyeballs_delay_ms },
          Launch_next_attempt )
      else if state.in_flight > 0 then (state, Wait_for_attempts)
      else (state, Failed_with message)
  | Stagger_elapsed ->
      if state.queued > 0 then
        ( { state with queued = state.queued - 1;
                       in_flight = state.in_flight + 1;
                       next_attempt_in_ms = happy_eyeballs_delay_ms },
          Launch_next_attempt )
      else (state, Wait_for_attempts)

let eyeballs_empty_error = "could not resolve to any address"

let eyeballs_no_error_fallback =
  "connection attempts ended without an error"

(* ---------- 3. TLS handshake order (sq_tls.ml) ----------

   The ClientHello is Bun-shaped, not rustls-shaped: 17
   ciphers, extension order below, groups 4588/29/23/24,
   key_share X25519MLKEM768 + X25519, ALPN http/1.1 only,
   SNI omitted for IP literals. A resumed hello appends
   pre_shared_key (41) as the LAST extension; tickets are
   single-use, keyed host:port, kept only inside the
   resident host process, and SQREQUEST_PSK=0 disables both
   offering and storing. No early data is ever sent. *)

let client_hello_extension_order =
  [ 0; 23; 65281; 10; 11; 35; 16; 5; 13; 18; 51; 45; 43 ]

let client_hello_extension_order_resumed =
  client_hello_extension_order @ [ 41 ]

let client_hello_groups = [ 4588; 29; 23; 24 ]
let client_hello_alpn = [ "http/1.1" ]

let sni_omitted_for_ip_literal host =
  let is_digit c = c >= '0' && c <= '9' in
  String.contains host ':'
  || (host <> ""
      && String.for_all (fun c -> is_digit c || c = '.') host)

type tls_step =
  | Send_client_hello
  | Receive_server_hello
  | Hello_retry_request_once
  | Send_second_client_hello
  | Derive_handshake_keys
  | Receive_encrypted_extensions
  | Receive_certificate_request
  | Receive_certificate
  | Verify_certificate_chain_and_hostname
  | Receive_certificate_verify
  | Verify_certificate_verify_signature
  | Receive_server_finished
  | Verify_server_finished
  | Send_change_cipher_spec
  | Send_empty_certificate
  | Send_client_finished
  | Receive_new_session_tickets
  | Store_single_use_ticket
  | Application_data

let tls_step_to_string = function
  | Send_client_hello -> "send ClientHello"
  | Receive_server_hello -> "receive ServerHello"
  | Hello_retry_request_once -> "HelloRetryRequest (at most once)"
  | Send_second_client_hello ->
      "send second ClientHello (same session id, cookie echoed)"
  | Derive_handshake_keys -> "derive handshake keys"
  | Receive_encrypted_extensions -> "receive EncryptedExtensions"
  | Receive_certificate_request -> "receive CertificateRequest"
  | Receive_certificate -> "receive Certificate"
  | Verify_certificate_chain_and_hostname ->
      "verify chain, serverAuth EKU, SAN hostname, validity"
  | Receive_certificate_verify -> "receive CertificateVerify"
  | Verify_certificate_verify_signature ->
      "verify CertificateVerify over CH..Certificate transcript"
  | Receive_server_finished -> "receive server Finished"
  | Verify_server_finished -> "verify server Finished"
  | Send_change_cipher_spec -> "send ChangeCipherSpec"
  | Send_empty_certificate ->
      "send empty Certificate (no client cert held)"
  | Send_client_finished -> "send client Finished"
  | Receive_new_session_tickets -> "receive NewSessionTicket(s)"
  | Store_single_use_ticket -> "store single-use PSK ticket by host:port"
  | Application_data -> "application data"

(* TLS 1.3 flight order. The client CCS+Finished flight is
   held until the first application write, so the request
   head rides in the same write (Bun/BoringSSL shape);
   CertificateVerify is checked against the transcript
   before Finished is accepted, and ALPN, when present, must
   be http/1.1 or the handshake fails. A second
   HelloRetryRequest aborts; an HRR without TLS 1.3
   supported_versions or with a session-id echo mismatch
   aborts; a PSK selected that was not offered aborts. *)
let tls13_handshake_plan ~certificate_requested ~resumed =
  [ Send_client_hello; Receive_server_hello; Derive_handshake_keys;
    Receive_encrypted_extensions ]
  @ (if certificate_requested then [ Receive_certificate_request ]
     else [])
  @ (if resumed then []
     else
       [ Receive_certificate; Verify_certificate_chain_and_hostname;
         Receive_certificate_verify;
         Verify_certificate_verify_signature ])
  @ [ Receive_server_finished; Verify_server_finished;
      Send_change_cipher_spec ]
  @ (if certificate_requested then [ Send_empty_certificate ] else [])
  @ [ Send_client_finished; Receive_new_session_tickets;
      Store_single_use_ticket; Application_data ]

(* TLS 1.2 fallback (no supported_versions in ServerHello):
   ECDHE+AEAD only, no CBC, no static RSA; the downgrade
   sentinel in the server random is rejected, a PSK index in
   a 1.2 ServerHello is rejected, ALPN must still be
   http/1.1, and the server flight is Certificate,
   ServerKeyExchange, optional CertificateRequest,
   ServerHelloDone, then CCS+Finished under the new keys. *)
let tls12_handshake_plan ~certificate_requested =
  [ Send_client_hello; Receive_server_hello; Receive_certificate;
    Verify_certificate_chain_and_hostname ]
  @ (if certificate_requested then [ Receive_certificate_request ]
     else [])
  @ [ Send_change_cipher_spec ]
  @ (if certificate_requested then [ Send_empty_certificate ] else [])
  @ [ Send_client_finished; Receive_server_finished;
      Verify_server_finished; Application_data ]

let tls_alpn_rejection = "sqrequest: server ALPN is not http/1.1"
let tls_second_hrr_rejection =
  "sqrequest: second HelloRetryRequest (unexpected_message)"

(* Explicit-root / client-identity policy (client_tls.rs):
   explicit roots REPLACE system and environment roots rather
   than extending them; a PEM identity requires HTTPS and
   the rustls path, so presenting one on a plain-http request
   is a build-time error, not a silent downgrade. sqrequest
   has no client-identity surface today: the plan reports
   that instead of pretending the identity was presented. *)
type tls_material = {
  explicit_root_pem : bool;
  client_identity_pem : bool;
}

let tls_material_decision ~scheme material =
  if material.client_identity_pem && not (scheme_is_tls scheme) then
    Error "client identity requires HTTPS"
  else if material.client_identity_pem then
    Error "sqrequest has no client-certificate surface"
  else
    Ok
      (if material.explicit_root_pem then `Explicit_roots_replace
       else `System_and_environment_roots)

(* ---------- 4. sqrequest subprocess protocol mapping ----------

   argv selects the mode; anything else is exit 2 with
   "sqrequest: unknown arguments", --help/-h prints usage.
   SIGPIPE is ignored and stdio is binary on every platform
   (Windows CRT text mode would corrupt heads and bodies). *)

type sqrequest_mode = Host_mode | One_shot_mode | Ws_mode

let sqrequest_argv = function
  | Host_mode -> []
  | One_shot_mode -> [ "--curl-compat" ]
  | Ws_mode -> [ "--ws" ]

let sqrequest_mode_of_argv = function
  | [] -> Ok Host_mode
  | [ "--curl-compat" ] -> Ok One_shot_mode
  | [ "--ws" ] -> Ok Ws_mode
  | [ "--help" ] | [ "-h" ] -> Error `Usage
  | _ -> Error `Unknown_arguments

(* Meta line shared by host and one-shot modes. Headers are
   encoded as [[name,value],...] pairs, NOT an object: the
   object form (the current Codex_transport.meta_json) cannot
   carry duplicate header names, and sqrequest's parser
   accepts the pair form precisely to preserve them.
   [redirects] is the hop budget; absent means sqrequest's
   default of 20, so a caller whose upstream semantics reject
   redirects (gateway catalog, private-body requests) must
   send 0 explicitly -- silence follows redirects. *)
let sqrequest_default_redirects = 20

type wire_request = {
  wire_meth : string;
  wire_url : string;
  wire_headers : (string * string) list;
  wire_body : string;
  wire_redirects : int option;
}

let meta_json ?id req =
  let fields =
    (match id with Some id -> [ ("id", J.int id) ] | None -> [])
    @ [ ("url", J.str req.wire_url); ("method", J.str req.wire_meth);
        ( "headers",
          J.arr
            (List.map
               (fun (k, v) -> J.arr [ J.str k; J.str v ])
               req.wire_headers) ) ]
    @ (match req.wire_redirects with
       | Some redirects -> [ ("redirects", J.int redirects) ]
       | None -> [])
  in
  J.to_string (J.obj fields)

(* One-shot stdin: meta line, then the raw body to EOF. The
   child reads stdin to EOF before dialing, so the parent
   must close the write end (and mark its own ends
   close-on-exec, or the child inherits the write end and
   never sees EOF -- Codex_transport already does this). *)
let one_shot_stdin req = meta_json req ^ "\n" ^ req.wire_body

(* Host-mode stdin frame: meta line carrying id and body_len,
   then exactly body_len raw bytes; a cancel frame is a bare
   {"id":N,"cancel":true} line and a cancelled request emits
   no end/error frame, like the Bun host aborting its fetch. *)
let host_stdin_frame ~id req =
  let fields =
    [ ("id", J.int id); ("url", J.str req.wire_url);
      ("method", J.str req.wire_meth);
      ( "headers",
        J.arr
          (List.map
             (fun (k, v) -> J.arr [ J.str k; J.str v ])
             req.wire_headers) );
      ("body_len", J.int (String.length req.wire_body)) ]
    @ (match req.wire_redirects with
       | Some redirects -> [ ("redirects", J.int redirects) ]
       | None -> [])
  in
  J.to_string (J.obj fields) ^ "\n" ^ req.wire_body

let host_cancel_frame ~id =
  J.to_string (J.obj [ ("id", J.int id); ("cancel", J.bool true) ])
  ^ "\n"

(* Host-mode stdout frames. Chunk payloads are raw bytes of
   the stated length immediately after the frame line; head
   headers are pairs so duplicates and order survive. *)
type host_frame =
  | Host_head of {
      id : int;
      status : int;
      status_text : string;
      headers : (string * string) list;
    }
  | Host_chunk of { id : int; len : int }
  | Host_end of { id : int }
  | Host_error of { id : int; message : string; code : string option }

let parse_host_frame line =
  match J.of_string line with
  | Error _ -> Error "sqrequest: invalid host frame"
  | Ok json -> (
      let id = J.get_int "id" json |> Option.value ~default:0 in
      match J.get_string "type" json with
      | Some "head" ->
          let headers =
            match J.get "headers" json with
            | Some (J.Arr pairs) ->
                List.filter_map
                  (function
                    | J.Arr [ J.Str k; J.Str v ] -> Some (k, v)
                    | _ -> None)
                  pairs
            | _ -> []
          in
          Ok
            (Host_head
               {
                 id;
                 status =
                   J.get_int "status" json |> Option.value ~default:0;
                 status_text =
                   J.get_string "statusText" json
                   |> Option.value ~default:"";
                 headers;
               })
      | Some "chunk" ->
          Ok
            (Host_chunk
               { id; len = J.get_int "len" json |> Option.value ~default:0 })
      | Some "end" -> Ok (Host_end { id })
      | Some "error" ->
          Ok
            (Host_error
               {
                 id;
                 message =
                   J.get_string "message" json |> Option.value ~default:"";
                 code = J.get_string "code" json;
               })
      | _ -> Error "sqrequest: unknown host frame type")

(* One-shot stdout: "HTTP/1.1 <status> <text>\r\n", headers
   verbatim, blank line, then the decoded body streamed to
   EOF. Transport failure is stderr text plus exit 1 with no
   head; a head followed by a nonzero exit is also failure,
   and the stderr text wins over the partial body
   (Codex_transport's completion rule). *)
type one_shot_outcome =
  | One_shot_ok of { status : int; headers : (string * string) list }
  | One_shot_failed of string
  | One_shot_no_head

let one_shot_outcome ~head ~exit_code ~stderr =
  match (head, exit_code) with
  | Some (status, headers), 0 -> One_shot_ok { status; headers }
  | Some _, _ ->
      One_shot_failed ("sqrequest failed: " ^ String.trim stderr)
  | None, _ when String.trim stderr <> "" ->
      One_shot_failed ("sqrequest failed: " ^ String.trim stderr)
  | None, _ -> One_shot_no_head

(* Error-code spelling carried on host error frames and in
   one-shot stderr prefixes; the classification upstream
   (transport.rs map_error) is: policy denial stays Policy,
   connect-class stays Connection, timeout collapses to
   Timeout, everything else is Network with the URL stripped. *)
let sqrequest_error_codes =
  [ "ENOTFOUND"; "EAI_AGAIN"; "ECONNREFUSED"; "ECONNRESET";
    "ETIMEDOUT"; "EHOSTUNREACH"; "ENETUNREACH"; "ENETDOWN"; "EPIPE";
    "ERR_PROXY_TUNNEL"; "ERR_PROXY_CONNECT";
    "ERR_TLS_CERT_VERIFICATION_FAILED"; "HOSTNAME_MISMATCH" ]

type transport_error_class =
  | Policy_denied
  | Connection_error
  | Timeout_error
  | Network_error
  | Build_error
  | Response_too_large of { max_bytes : int }
  | Http_status_error

let classify_sqrequest_error message =
  if starts_with ~prefix:"ETIMEDOUT" message then Timeout_error
  else if
    List.exists
      (fun code ->
        starts_with ~prefix:(code ^ ":") message
        || starts_with ~prefix:(code ^ " ") message)
      [ "ENOTFOUND"; "EAI_AGAIN"; "ECONNREFUSED"; "ECONNRESET";
        "EHOSTUNREACH"; "ENETUNREACH"; "ENETDOWN"; "ERR_PROXY_CONNECT";
        "ERR_PROXY_TUNNEL" ]
  then Connection_error
  else Network_error

(* Route-aware error mapping (transport.rs
   map_route_aware_error): route/build failures are Build,
   unsupported redirect scheme and too-many-redirects are
   Network, policy and timeout keep their own arms. *)
type route_error =
  | Route_policy
  | Route_request of transport_error_class
  | Route_timeout
  | Route_resolution of string
  | Route_build of string
  | Route_unsupported_redirect_scheme of string
  | Route_too_many_redirects

let map_route_error = function
  | Route_policy -> Policy_denied
  | Route_request cls -> cls
  | Route_timeout -> Timeout_error
  | Route_resolution _ -> Build_error
  | Route_build _ -> Build_error
  | Route_unsupported_redirect_scheme _ -> Network_error
  | Route_too_many_redirects -> Network_error

(* ---------- 5. HTTP/1.1 wire semantics inside sqrequest ----------

   Request head construction (build_request): caller headers
   are NOT sent in caller order. Known names take Bun
   canonical casing, case-insensitive duplicates merge with
   ", ", the block sorts by emitted name byte-wise (so
   Title-Case known headers precede lowercase custom ones),
   set-cookie is emitted after the sorted block, and the
   synthesized headers follow in Connection / User-Agent /
   Accept / Host / Accept-Encoding / Content-Length order,
   each only when the caller did not supply it.
   Content-Length is always re-emitted from the actual body
   and Transfer-Encoding is dropped as a forbidden header.
   This is the one place the wire shape is Bun's rather than
   reqwest's; it is observable only to the peer, and the
   gateway acceptance it buys is why sqrequest exists. *)

let bun_canonical_headers =
  [ ("accept", "Accept"); ("accept-charset", "Accept-Charset");
    ("accept-encoding", "Accept-Encoding");
    ("accept-language", "Accept-Language");
    ("accept-ranges", "Accept-Ranges"); ("age", "Age");
    ("authorization", "Authorization");
    ("cache-control", "Cache-Control"); ("connection", "Connection");
    ("content-disposition", "Content-Disposition");
    ("content-encoding", "Content-Encoding");
    ("content-language", "Content-Language");
    ("content-length", "Content-Length");
    ("content-location", "Content-Location");
    ("content-range", "Content-Range");
    ("content-security-policy", "Content-Security-Policy");
    ("content-type", "Content-Type"); ("cookie", "Cookie");
    ("dnt", "DNT"); ("date", "Date"); ("etag", "ETag");
    ("expect", "Expect"); ("expires", "Expires"); ("host", "Host");
    ("if-match", "If-Match"); ("if-modified-since", "If-Modified-Since");
    ("if-none-match", "If-None-Match"); ("if-range", "If-Range");
    ("if-unmodified-since", "If-Unmodified-Since");
    ("keep-alive", "Keep-Alive"); ("last-modified", "Last-Modified");
    ("link", "Link"); ("location", "Location"); ("origin", "Origin");
    ("pragma", "Pragma"); ("proxy-authorization", "Proxy-Authorization");
    ("range", "Range"); ("referer", "Referer");
    ("sec-fetch-dest", "Sec-Fetch-Dest");
    ("sec-fetch-mode", "Sec-Fetch-Mode"); ("te", "TE");
    ("trailer", "Trailer"); ("upgrade", "Upgrade");
    ("user-agent", "User-Agent"); ("vary", "Vary"); ("via", "Via") ]

(* Fetch normalizes the standard methods to uppercase; custom
   methods keep their case. A body on GET/HEAD is rejected
   outright rather than silently dropped; the empty body is
   the protocol's spelling of no body and stays allowed. *)
let normalize_method meth =
  let upper = String.uppercase_ascii meth in
  if
    List.mem upper
      [ "DELETE"; "GET"; "HEAD"; "OPTIONS"; "POST"; "PUT" ]
  then upper
  else meth

let validate_method_body meth body =
  let meth = normalize_method meth in
  if (meth = "GET" || meth = "HEAD") && body <> "" then
    Error "Request with GET/HEAD method cannot have body"
  else Ok meth

let build_http_request_head ~meth ~target ~host_header ~headers ~body =
  match validate_method_body meth body with
  | Error _ as e -> e
  | Ok meth ->
      let merged = ref [] in
      List.iter
        (fun (k, v) ->
          let lower = lowercase k in
          if lower <> "content-length" && lower <> "transfer-encoding"
          then
            match List.find_opt (fun (l, _, _) -> l = lower) !merged with
            | Some _ ->
                merged :=
                  List.map
                    (fun (l, n, vs) ->
                      if l = lower then (l, n, vs @ [ v ]) else (l, n, vs))
                    !merged
            | None ->
                let name =
                  match List.assoc_opt lower bun_canonical_headers with
                  | Some canonical -> canonical
                  | None -> k
                in
                merged := !merged @ [ (lower, name, [ v ]) ])
        headers;
      let has lower = List.exists (fun (l, _, _) -> l = lower) !merged in
      let sorted, set_cookie =
        List.partition (fun (l, _, _) -> l <> "set-cookie") !merged
      in
      let sorted =
        List.sort (fun (_, a, _) (_, b, _) -> String.compare a b) sorted
      in
      let buf = Buffer.create 1024 in
      Buffer.add_string buf (meth ^ " " ^ target ^ " HTTP/1.1\r\n");
      let emit name value =
        Buffer.add_string buf (name ^ ": " ^ value ^ "\r\n")
      in
      List.iter
        (fun (_, name, values) -> emit name (String.concat ", " values))
        (sorted @ set_cookie);
      if not (has "connection") then emit "Connection" "keep-alive";
      if not (has "user-agent") then emit "User-Agent" "Bun/1.4.4";
      if not (has "accept") then emit "Accept" "*/*";
      if not (has "host") then emit "Host" host_header;
      if not (has "accept-encoding") then
        emit "Accept-Encoding" "gzip, deflate, br, zstd";
      if meth <> "GET" && meth <> "HEAD" then
        emit "Content-Length" (string_of_int (String.length body));
      Buffer.add_string buf "\r\n";
      if meth <> "GET" && meth <> "HEAD" then Buffer.add_string buf body;
      Ok (Buffer.contents buf)

(* Response head parsing: status line must be HTTP/x.y with a
   three-digit 1xx-5xx code; header names are lowercased,
   values trimmed, colon-less lines skipped; a head over
   256KiB fails, EOF before the terminator is a truncated
   head (an entirely empty reply is its own message), and
   interim 1xx heads are consumed and re-read except 101,
   which is final (the WebSocket upgrade). *)
let max_response_head_bytes = 262_144

let parse_response_head head =
  match String.split_on_char '\n' head with
  | [] -> Error "sqrequest: missing response status line"
  | status_line :: lines ->
      let strip_cr s =
        let l = String.length s in
        if l > 0 && s.[l - 1] = '\r' then String.sub s 0 (l - 1) else s
      in
      let parts = String.split_on_char ' ' (strip_cr status_line) in
      (match parts with
       | version :: code :: rest
         when String.length version >= 8
              && String.sub version 0 5 = "HTTP/"
              && String.length code = 3
              && code.[0] >= '1' && code.[0] <= '5'
              && code.[1] >= '0' && code.[1] <= '9'
              && code.[2] >= '0' && code.[2] <= '9' ->
           let headers =
             List.filter_map
               (fun line ->
                 let line = strip_cr line in
                 match String.index_opt line ':' with
                 | Some i ->
                     Some
                       ( lowercase (String.sub line 0 i),
                         String.trim
                           (String.sub line (i + 1)
                              (String.length line - i - 1)) )
                 | None -> None)
               lines
           in
           Ok (int_of_string code, String.concat " " rest, headers)
       | _ ->
           Error
             ("sqrequest: invalid response status line: "
             ^ strip_cr status_line))

let is_interim_status status =
  status >= 100 && status < 200 && status <> 101

(* Body framing decision (body_source): HEAD, 204, 304 and
   1xx have no body regardless of headers; chunked wins over
   Content-Length; a non-numeric Content-Length is an error,
   not a fallback to EOF; otherwise the body runs to EOF.
   Chunk extensions after ';' are ignored, trailers are
   consumed, and a short chunk is a truncated-body error. *)
type body_framing =
  | No_body
  | Chunked_body
  | Length_body of int
  | Eof_body
  | Invalid_content_length of string

let body_framing ~meth ~status ~headers =
  if
    meth = "HEAD" || status = 204 || status = 304
    || (status >= 100 && status < 200)
  then No_body
  else
    match header_first headers "transfer-encoding" with
    | Some te when lowercase (String.trim te) = "chunked" -> Chunked_body
    | _ -> (
        match header_first headers "content-length" with
        | None -> Eof_body
        | Some cl ->
            let cl = String.trim cl in
            let valid =
              cl <> ""
              && String.for_all (fun c -> c >= '0' && c <= '9') cl
            in
            if valid then
              match int_of_string_opt cl with
              | Some n -> Length_body n
              | None -> Invalid_content_length cl
            else Invalid_content_length cl)

(* Decompression order: Content-Encoding lists codings in
   application order, so decoding applies them in reverse;
   gzip/deflate inflate in-process, br/zstd through dlopen
   only when actually sent. The caller never sees encoded
   bytes, while content-encoding/content-length headers are
   retained verbatim (fetch behaviour). *)
let decode_order headers =
  match header_first headers "content-encoding" with
  | None -> []
  | Some value ->
      value |> String.split_on_char ','
      |> List.map (fun e -> lowercase (String.trim e))
      |> List.filter (fun e -> e <> "" && e <> "identity")
      |> List.rev

(* Redirect hop decision (perform): 301/302/303/307/308 with
   a Location and budget left. The redirect body is drained
   before the next hop; 307/308 and HEAD keep method and
   body, the rest become GET with no body and the content
   headers dropped; Proxy-Authorization never forwards (it
   is re-derived per hop); crossing origin drops every
   credential header, same-origin keeps all. An unparseable
   target fails closed: credentials dropped, then the hop
   errors before connecting. Proxy resolution is re-run per
   hop. Upstream reqwest follows at most 10 by default
   (Codex_http_engine.max_redirects); sqrequest's budget is
   the caller's [redirects] meta field, default 20, so the
   codex-semantics caller sends 10 (or 0 to reject). *)
let redirect_statuses = [ 301; 302; 303; 307; 308 ]
let upstream_default_max_redirects = 10

let header_name_is_credential name =
  let n = lowercase name in
  List.mem n
    [ "authorization"; "proxy-authorization"; "cookie"; "cookie2";
      "api-key"; "apikey"; "api_key"; "x-api-key"; "x-goog-api-key";
      "ocp-apim-subscription-key"; "x-amz-security-token"; "auth-token";
      "x-bf-vk" ]
  || ends_with ~suffix:"-api-key" n
  || ends_with ~suffix:"-api-keys" n
  || ends_with ~suffix:"-apikey" n
  || ends_with ~suffix:"authorization" n
  || ends_with ~suffix:"-auth-token" n
  || ends_with ~suffix:"-api-token" n
  || ends_with ~suffix:"-access-token" n
  || ends_with ~suffix:"-security-token" n
  || ends_with ~suffix:"-session-token" n
  || U.contains_substring n "subscription-key"
  || (starts_with ~prefix:"x-azure-" n && ends_with ~suffix:"key" n)

type redirect_decision =
  | Follow_redirect of {
      meth : string;
      body : string;
      headers : (string * string) list;
      redirects_left : int;
    }
  | Final_response

let redirect_decision ~status ~meth ~body ~headers ~redirects
    ~same_origin =
  if
    List.mem status redirect_statuses && redirects > 0
    && header_present headers "location"
  then
    let meth', body' =
      if List.mem status [ 307; 308 ] || meth = "HEAD" then (meth, body)
      else ("GET", "")
    in
    let headers =
      List.filter
        (fun (k, _) -> lowercase k <> "proxy-authorization")
        headers
    in
    let headers =
      if same_origin then headers
      else
        List.filter
          (fun (k, _) -> not (header_name_is_credential k))
          headers
    in
    let headers =
      if meth' = "GET" && meth <> "GET" then
        List.filter
          (fun (k, _) ->
            not
              (List.mem (lowercase k)
                 [ "content-encoding"; "content-language";
                   "content-location"; "content-type" ]))
          headers
      else headers
    in
    Follow_redirect
      { meth = meth'; body = body'; headers; redirects_left = redirects - 1 }
  else Final_response

(* Bounded-body rule (transport.rs): the limit applies to
   observed bytes including error responses; a declared
   Content-Length over the limit rejects before reading, and
   the chunk that crosses the remaining budget is the error,
   never a truncated success. *)
type bounded_step = Bounded_chunk of int | Bounded_too_large | Bounded_done

let bounded_declared_check ~max_bytes ~content_length =
  match content_length with
  | Some length when length > max_bytes -> Bounded_too_large
  | _ -> Bounded_chunk max_bytes

let bounded_chunk_step ~max_bytes ~remaining ~chunk_len =
  if chunk_len <= remaining then Bounded_chunk (remaining - chunk_len)
  else if chunk_len = 0 then Bounded_done
  else
    let _ = max_bytes in
    Bounded_too_large

(* Execute/stream branch order (transport.rs): trace first;
   on non-success the body is still read (bounded if a limit
   is set), a too-large or policy body error surfaces as
   itself, other bounded diagnostic-body failures degrade to
   no body so HTTP auth/retry status is not hidden, and an
   unbounded body failure propagates. The stream deadline
   bounds setup only: it ends at successful headers, or
   after the error body on failure, and never limits a
   successful body's lifetime. *)
type execute_outcome =
  | Execute_ok
  | Execute_http_error of { body : string option }
  | Execute_body_error of transport_error_class

let execute_outcome ~status ~body_result ~bounded =
  let success = status >= 200 && status < 300 in
  match (success, body_result) with
  | true, Ok _ -> Execute_ok
  | true, Error cls -> Execute_body_error cls
  | false, Ok body -> Execute_http_error { body = Some body }
  | false, Error (Response_too_large _ as cls) -> Execute_body_error cls
  | false, Error Policy_denied -> Execute_body_error Policy_denied
  | false, Error _ when bounded -> Execute_http_error { body = None }
  | false, Error cls -> Execute_body_error cls

(* ---------- 6. WebSocket frames and the --ws contract ----------

   NDJSON contract (sqrequest run_ws): stdin lines
   {"init":true,"url":..,"headers":{..}} once, then
   {"message":"<frame text>"} or {"close":true}; stdout
   {"ready":true} after the 101, {"frame":".."} per complete
   reassembled message, {"error":".."} then {"closed":1006}
   on failure, {"closed":<code>} on a close frame. EOF or
   close sends a masked close frame with code 1000. The
   read timeout after the handshake is 900s. *)

type ws_stdin =
  | Ws_init of { url : string; headers : (string * string) list }
  | Ws_message of string
  | Ws_close

let ws_init_line ~url ~headers =
  J.to_string
    (J.obj
       [ ("init", J.bool true); ("url", J.str url);
         ( "headers",
           J.obj (List.map (fun (k, v) -> (k, J.str v)) headers) ) ])

let ws_message_line text =
  J.to_string (J.obj [ ("message", J.str text) ])

let ws_close_line = J.to_string (J.obj [ ("close", J.bool true) ])

type ws_stdout =
  | Ws_ready
  | Ws_frame of string
  | Ws_error of string
  | Ws_closed of int

let parse_ws_stdout line =
  match J.of_string line with
  | Error _ -> Error "sqrequest ws: invalid NDJSON frame"
  | Ok json ->
      if J.get_bool "ready" json = Some true then Ok Ws_ready
      else
        match J.get_string "frame" json with
        | Some text -> Ok (Ws_frame text)
        | None -> (
            match J.get_string "error" json with
            | Some message -> Ok (Ws_error message)
            | None -> (
                match J.get_int "closed" json with
                | Some code -> Ok (Ws_closed code)
                | None -> Error "sqrequest ws: unknown NDJSON frame"))

(* Upgrade request construction (run_ws): request line, Host,
   Upgrade, Connection, Sec-WebSocket-Key (16 random bytes,
   base64), Sec-WebSocket-Version 13, then caller headers in
   caller order minus the hop-by-hop names the client owns.
   Upstream tungstenite additionally validates
   Sec-WebSocket-Accept = base64(sha1(key + GUID)); sqrequest
   accepts any 101. The accept check is transcribed here so
   the wiring can enforce upstream semantics over the
   sqrequest head if the head is ever surfaced; today --ws
   surfaces only ready/frame/error/closed, so the check
   cannot fire and that gap is recorded, not hidden. *)
let ws_accept_guid = "258EAFA5-E914-47DA-95CA-C5AB0DC85B11"

let ws_accept_value key = base64_encode (U.sha1 (key ^ ws_accept_guid))

let ws_handshake_accepted ~key ~status ~headers =
  status = 101
  &&
  match header_first headers "sec-websocket-accept" with
  | Some accept -> String.trim accept = ws_accept_value key
  | None -> false

let ws_upgrade_request ~path ~host_header ~key ~headers =
  let buf = Buffer.create 1024 in
  Buffer.add_string buf ("GET " ^ path ^ " HTTP/1.1\r\n");
  Buffer.add_string buf ("Host: " ^ host_header ^ "\r\n");
  Buffer.add_string buf "Upgrade: websocket\r\nConnection: Upgrade\r\n";
  Buffer.add_string buf ("Sec-WebSocket-Key: " ^ key ^ "\r\n");
  Buffer.add_string buf "Sec-WebSocket-Version: 13\r\n";
  List.iter
    (fun (k, v) ->
      if
        not
          (List.mem (lowercase k)
             [ "host"; "upgrade"; "connection"; "sec-websocket-key";
               "sec-websocket-version"; "content-length" ])
      then Buffer.add_string buf (k ^ ": " ^ v ^ "\r\n"))
    headers;
  Buffer.add_string buf "\r\n";
  Buffer.contents buf

let ws_handshake_failure_status status =
  Printf.sprintf "sqrequest ws: handshake status %d" status

(* RFC 6455 frame codec as sqrequest speaks it: client frames
   are always masked with a fresh 4-byte mask, FIN always set
   on send (no client fragmentation), length tiers
   <126 / 126+u16 / 127+u64. Server frames may be masked or
   not, fragmented messages reassemble across continuation
   frames, ping is answered with pong carrying the same
   payload, pong is ignored, unknown opcodes are ignored,
   a payload over 64MiB fails the connection, and a close
   payload under 2 bytes reports code 1006. *)
let ws_max_frame_payload = 64 * 1024 * 1024
let ws_close_code_normal = 1000
let ws_close_code_abnormal = 1006

let ws_encode_frame ~mask opcode payload =
  let len = String.length payload in
  let buf = Buffer.create (len + 14) in
  Buffer.add_char buf (Char.chr (0x80 lor opcode));
  if len < 126 then Buffer.add_char buf (Char.chr (0x80 lor len))
  else if len <= 0xffff then begin
    Buffer.add_char buf (Char.chr (0x80 lor 126));
    Buffer.add_char buf (Char.chr (len lsr 8));
    Buffer.add_char buf (Char.chr (len land 0xff))
  end
  else begin
    Buffer.add_char buf (Char.chr (0x80 lor 127));
    for i = 7 downto 0 do
      Buffer.add_char buf (Char.chr ((len lsr (8 * i)) land 0xff))
    done
  end;
  Buffer.add_string buf mask;
  Buffer.add_string buf
    (String.init len (fun i ->
         Char.chr
           (Char.code payload.[i] lxor Char.code mask.[i mod 4])));
  Buffer.contents buf

type ws_frame = { fin : bool; opcode : int; payload : string }

(* Parse one frame from the front of [data]; [None] means
   more bytes are needed, [Error] is a connection failure. *)
let ws_decode_frame data =
  let n = String.length data in
  if n < 2 then Ok None
  else
    let b0 = Char.code data.[0] and b1 = Char.code data.[1] in
    let fin = b0 land 0x80 <> 0 in
    let opcode = b0 land 0x0f in
    let masked = b1 land 0x80 <> 0 in
    let short_len = b1 land 0x7f in
    let header_len, payload_len =
      if short_len < 126 then (2, short_len)
      else if short_len = 126 then
        if n < 4 then (0, -1)
        else (4, (Char.code data.[2] lsl 8) lor Char.code data.[3])
      else if n < 10 then (0, -1)
      else
        let value = ref 0 in
        for i = 2 to 9 do
          value := (!value lsl 8) lor Char.code data.[i]
        done;
        (10, !value)
    in
    if payload_len < 0 then Ok None
    else if payload_len > ws_max_frame_payload then
      Error "sqrequest ws: frame too large"
    else
      let mask_len = if masked then 4 else 0 in
      if n < header_len + mask_len + payload_len then Ok None
      else
        let mask =
          if masked then String.sub data header_len 4 else ""
        in
        let raw =
          String.sub data (header_len + mask_len) payload_len
        in
        let payload =
          if masked then
            String.init payload_len (fun i ->
                Char.chr
                  (Char.code raw.[i] lxor Char.code mask.[i mod 4]))
          else raw
        in
        Ok
          (Some
             ( { fin; opcode; payload },
               header_len + mask_len + payload_len ))

type ws_reassembly = { fragment : Buffer.t }

let ws_reassembly_create () = { fragment = Buffer.create 4096 }

type ws_event =
  | Ws_text_message of string
  | Ws_ping of string
  | Ws_pong_ignored
  | Ws_close_received of int
  | Ws_unknown_opcode_ignored
  | Ws_fragment_buffered

let ws_feed_frame state frame =
  match frame.opcode with
  | 8 ->
      let code =
        if String.length frame.payload >= 2 then
          (Char.code frame.payload.[0] lsl 8)
          lor Char.code frame.payload.[1]
        else ws_close_code_abnormal
      in
      Ws_close_received code
  | 9 -> Ws_ping frame.payload
  | 10 -> Ws_pong_ignored
  | 0 | 1 | 2 ->
      Buffer.add_string state.fragment frame.payload;
      if frame.fin then begin
        let text = Buffer.contents state.fragment in
        Buffer.clear state.fragment;
        Ws_text_message text
      end
      else Ws_fragment_buffered
  | _ -> Ws_unknown_opcode_ignored

(* ---------- 7. OAuth POST construction (login oauth/client.rs) ----------

   The request is built in a fixed order: POST to the
   endpoint URL, timeout applied when the preset carries one,
   then exactly one Content-Type header and the encoded body.
   Form encoding preserves parameter order (grant_type,
   client_id, then grant fields, resource, refresh_reason);
   JSON encoding collects into a BTreeMap, so keys sort and a
   duplicate key keeps the last value. No Authorization
   header, no Accept header: the client_id in the body is
   the only client authentication. The send goes through the
   route-aware client, so proxy/CA policy is the HTTP
   client's, not the OAuth client's. *)

module Login = Codex_login_flow

type oauth_post_plan = {
  oauth_url : string;
  oauth_headers : (string * string) list;
  oauth_body : string;
  oauth_timeout_seconds : int option;
  oauth_secrets : string list;
  oauth_redirects : int;
}

(* Redirects: upstream reqwest follows them for the token
   POST (no prevent_body_redirects on this path; that guard
   is for private-body transport requests), bounded by the
   client default of 10. The wire plan therefore sends the
   sqrequest budget explicitly instead of inheriting 20. *)
let oauth_post_plan ~(endpoint : Login.token_endpoint) ~parameters
    ~secrets =
  let body, content_type =
    match endpoint.Login.endpoint_encoding with
    | Login.Form_encoding ->
        (U.encode_query parameters, "application/x-www-form-urlencoded")
    | Login.Json_encoding ->
        let sorted =
          List.sort (fun (a, _) (b, _) -> String.compare a b) parameters
        in
        (* BTreeMap collect: last duplicate wins. *)
        let deduped =
          List.fold_left
            (fun acc (k, v) ->
              (k, v) :: List.remove_assoc k acc)
            [] sorted
          |> List.rev
        in
        ( J.to_string
            (J.obj (List.map (fun (k, v) -> (k, J.str v)) deduped)),
          "application/json" )
  in
  {
    oauth_url = endpoint.Login.endpoint_url;
    oauth_headers = [ ("content-type", content_type) ];
    oauth_body = body;
    oauth_timeout_seconds = endpoint.Login.endpoint_timeout_seconds;
    oauth_secrets = secrets;
    oauth_redirects = upstream_default_max_redirects;
  }

let oauth_wire_request plan =
  {
    wire_meth = "POST";
    wire_url = plan.oauth_url;
    wire_headers = plan.oauth_headers;
    wire_body = plan.oauth_body;
    wire_redirects = Some plan.oauth_redirects;
  }

(* Response branch order (exchange): transport failure first
   (URL redacted before it can reach a log), then non-success
   becomes a rejection carrying status, request id and the
   bounded, secret-redacted body -- the success decoder never
   sees an error body -- then success JSON decode, where a
   policy denial stays Transport and every other decode
   failure is InvalidResponse so token values cannot leak
   through decoder errors. There is no retry inside exchange;
   recovery policy belongs to the caller. *)
type oauth_response_branch =
  | Oauth_transport_failure
  | Oauth_rejected
  | Oauth_decode_success
  | Oauth_invalid_response

let oauth_response_branch ~transport_ok ~status ~decode_ok ~decode_policy =
  if not transport_ok then Oauth_transport_failure
  else if status < 200 || status >= 300 then Oauth_rejected
  else if decode_ok then Oauth_decode_success
  else if decode_policy then Oauth_transport_failure
  else Oauth_invalid_response

(* Grant parameter/secrets pairing, so a plan can never be
   built with the redaction list of the other grant. *)
let oauth_code_post_plan ~endpoint ~code ~redirect_uri ~pkce ~resource =
  oauth_post_plan ~endpoint
    ~parameters:
      (Codex_auth.authorization_code_parameters
         ~client_id:endpoint.Login.endpoint_client_id ~redirect_uri ~pkce
         ~code ~resource)
    ~secrets:[ code; pkce.Codex_auth.code_verifier ]

let oauth_refresh_post_plan ~endpoint ~refresh_token ~resource
    ~refresh_reason =
  oauth_post_plan ~endpoint
    ~parameters:
      (Codex_auth.refresh_parameters
         ~client_id:endpoint.Login.endpoint_client_id ~refresh_token
         ~resource ~refresh_reason)
    ~secrets:[ refresh_token ]

(* ---------- 8. Sentry envelope send order (feedback/upload.rs) ----------

   Envelope bytes are retained exactly across retries; the
   event envelope is never replayed, attachments retry at
   most twice. The request is POST to the DSN envelope URL
   with X-Sentry-Auth, plus Content-Encoding: gzip iff the
   persisted body starts with the gzip magic (an
   uncompressed envelope starts with a JSON header, so the
   magic cannot false-positive). Each attempt's timeout is
   the remaining shared deadline, recomputed per attempt;
   an exhausted deadline fails before sending with
   "feedback upload deadline exceeded". The state machine
   itself is Codex_sentry_feedback.send_envelope; the plan
   below is the per-attempt wire shape it must emit. *)

module Sentry = Codex_sentry_feedback

type sentry_attempt_plan = {
  sentry_url : string;
  sentry_headers : (string * string) list;
  sentry_body : string;
  sentry_timeout_seconds : float;
  sentry_redirects : int;
}

let sentry_attempt_plan ~dsn ~body ~deadline ~now =
  let timeout = deadline -. now in
  if timeout <= 0.0 then Error "feedback upload deadline exceeded"
  else
    let req = Sentry.envelope_request dsn body in
    Ok
      {
        sentry_url = req.T.url;
        sentry_headers = req.T.headers;
        sentry_body = body;
        sentry_timeout_seconds = timeout;
        sentry_redirects = upstream_default_max_redirects;
      }

let sentry_wire_request plan =
  {
    wire_meth = "POST";
    wire_url = plan.sentry_url;
    wire_headers = plan.sentry_headers;
    wire_body = plan.sentry_body;
    wire_redirects = Some plan.sentry_redirects;
  }

(* Upload ordering (report_upload.rs via
   Codex_sentry_feedback.upload_feedback): event first, then
   attachments in their fixed order, all under one shared
   deadline; once rate-limited, later parts are skipped
   rather than sent past the quota. *)
type sentry_part = Sentry_event_part | Sentry_attachment_part of string

let sentry_upload_order attachment_filenames =
  Sentry_event_part
  :: List.map (fun name -> Sentry_attachment_part name) attachment_filenames

let sentry_part_may_send ~rate_limited part =
  match part with
  | Sentry_event_part -> true
  | Sentry_attachment_part _ -> not rate_limited

(* ---------- 9. WebRTC signaling exchange order ----------

   Signaling is a helper-process protocol, not a socket the
   provider owns: u32-BE length-prefixed JSON frames (128KiB
   cap) over the helper's stdio, one request/response
   exchange at a time, each with its own budget. The order
   below is session.rs startup: hello, runtime init, claim,
   start transport (offer), apply answer with the call
   bootstrap, open devices, then controls; close is last and
   its exit status must be observed. Media (ICE/DTLS/SRTP)
   stays helper-side as upstream. The SDP offer/answer
   exchange with the backend is the realtime call endpoint
   (Codex_realtime): create call with the offer SDP, receive
   the answer SDP, apply it to the helper -- the bootstrap
   event (thread id + model) rides with apply-answer, never
   with the offer. *)

module Rtc = Codex_webrtc_signaling

type rtc_step = {
  rtc_exchange : Rtc.exchange_spec;
  rtc_frame : string;
}

let rtc_step_of_exchange exchange =
  match Rtc.encode_frame exchange.Rtc.request with
  | Ok frame -> Ok { rtc_exchange = exchange; rtc_frame = frame }
  | Error _ as e -> e

let rtc_startup_plan ~build_commit ~lock_path ~answer_sdp ~bootstrap
    ~selection ~controls =
  let exchanges =
    [ Rtc.hello_exchange build_commit; Rtc.initialize_runtime_exchange;
      Rtc.claim_voice_exchange lock_path; Rtc.start_transport_exchange;
      Rtc.apply_answer_exchange answer_sdp bootstrap;
      Rtc.open_devices_exchange selection;
      Rtc.set_audio_controls_exchange controls ]
  in
  List.fold_right
    (fun exchange acc ->
      match (rtc_step_of_exchange exchange, acc) with
      | Ok step, Ok steps -> Ok (step :: steps)
      | Error _ as e, _ -> e
      | _, (Error _ as e) -> e)
    exchanges (Ok [])

let rtc_close_plan () = rtc_step_of_exchange Rtc.close_exchange

(* Total startup budget is the sum of the exchange budgets
   only as an upper bound; session.rs additionally caps the
   whole startup wait (95s) and the answer wait (40s), so a
   step that consumes its full budget can still fail the
   session cap before the next exchange starts. *)
let rtc_plan_budget_seconds steps =
  List.fold_left
    (fun acc step -> acc +. step.rtc_exchange.Rtc.budget_secs)
    0.0 steps

let rtc_startup_within_cap ~elapsed_seconds =
  elapsed_seconds < Rtc.startup_wait_secs

let rtc_answer_within_cap ~elapsed_seconds =
  elapsed_seconds < Rtc.answer_wait_secs

(* Response matching: an exchange accepts exactly its
   expected message (start-transport accepts the offer);
   anything else is the exchange's unexpected-message error,
   and a timeout is classified by the caller (claim timeout
   is voice-in-use, answer timeout terminates the helper). *)
let rtc_response_accepted exchange response =
  match (exchange.Rtc.expected, response) with
  | Some expected, actual -> expected = actual
  | None, Rtc.Offer _ -> true
  | None, _ -> false

(* ---------- 10. end-to-end request plan ----------

   One record that carries a codex HTTP request from caller
   semantics to the sqrequest frame, so the integrator wires
   exactly one path: dial plan, meta frame, head/body
   framing, redirect budget, bounded-body limit and the
   execute/stream branch. [private_body] mirrors
   transport.rs: a private body prevents body-carrying
   redirects (the redirect is not followed with the body),
   which on the sqrequest side is expressed as a zero
   redirect budget for that request. *)

type request_plan = {
  plan_wire : wire_request;
  plan_dial : dial_step list;
  plan_response_limit_bytes : int option;
  plan_private_body : bool;
  plan_deadline_seconds : float option;
}

let request_plan ~kind ~scheme ~host ~port ~route ~tls_mode ~tcp_nodelay
    ~meth ~url ~headers ~body ~redirects ~response_limit_bytes
    ~private_body ~deadline_seconds =
  let redirects = if private_body then Some 0 else redirects in
  {
    plan_wire =
      {
        wire_meth = meth;
        wire_url = url;
        wire_headers = headers;
        wire_body = body;
        wire_redirects = redirects;
      };
    plan_dial =
      dial_plan ~kind ~scheme ~host ~port ~route ~tls_mode ~tcp_nodelay
        ~loopback_direct:false;
    plan_response_limit_bytes = response_limit_bytes;
    plan_private_body = private_body;
    plan_deadline_seconds = deadline_seconds;
  }

let request_plan_one_shot_stdin plan = one_shot_stdin plan.plan_wire

let request_plan_host_frame ~id plan =
  host_stdin_frame ~id plan.plan_wire

(* Trace shape (transport.rs request_body_for_trace): JSON
   bodies trace verbatim, encoded JSON traces its trace
   bytes lossily, raw bodies trace only their length, and
   without_request_logging disables the trace entirely.
   Callers must apply secret redaction before tracing; the
   OAuth and Sentry plans above carry their secret lists for
   exactly that. *)
type trace_body =
  | Trace_json of string
  | Trace_encoded_json of string
  | Trace_raw of int
  | Trace_none

let request_body_for_trace = function
  | Trace_json body -> body
  | Trace_encoded_json body -> U.utf8_lossy body
  | Trace_raw len -> Printf.sprintf "<raw body: %d bytes>" len
  | Trace_none -> ""

let trace_request ~logging_enabled ~meth ~url ~body =
  if logging_enabled then
    Some
      (Printf.sprintf "%s to %s: %s" meth url
         (request_body_for_trace body))
  else None
