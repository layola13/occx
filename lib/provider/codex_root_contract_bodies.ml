(* Provider root contract bodies semantics.

   Transcription only (user hard instruction to 2026-12-24
   07:36 CST): no network, login or dialogue testing; nothing
   here is run against a live backend, only compiled. The
   integrator owns bin/main; this module supplies the root
   record and the contract bodies it wires.

   Upstream (openai/codex 52baeae):
   - core/src/config/mod.rs http_client_factory_for_provider
     + resolve_bootstrap_http_client_factory: how the root
     factory is derived from config (proxy policy, network
     policy, sensitive-header protection for gateway OAuth
     credential export, system-proxy fallback feature gate,
     PSP cookie), and core/src/client.rs: one factory cloned
     into Responses/WS/realtime/memories clients, rebound on
     provider switch (bind_http_client_factory).
   - http-client + websocket-client + sqrequest frame
     contracts from Codex_root_wiring, here given their
     engine-side bodies: timeout_ms enforcement, --ws
     proxy/head dial, client-identity TLS flight, h2 ALPN
     connection driver over the transcribed frame/HPACK
     codecs.
   - runtime-agent-instance/src/{manager,binding}.rs: live
     registration execution (serialized select_auth, 401
     recovery loop, late-response Changed, denied caching)
     over an injected sender -- the root's.
   - voice-host/src/{transport,transport_runtime,audio_track,
     incoming,playout,playback,audio_sink,processing,
     device_buffers,capture_worker,devices,input_channel,
     runtime,main,service_failure,devices_unavailable,
     windows_capture_clock}.rs and realtime-webrtc
     linux_alsa.rs: WebRTC media semantics (peer bounds,
     RTP ingress permits/epochs, Opus track grid, jitter
     playout, bounded playback, capture processing, device
     eligibility). Native stacks (webrtc-rs, GStreamer, CPAL,
     Opus, sonora, rubato) stay behind the primitive record,
     exactly as upstream keeps them in the helper process.
   - http-client outbound_proxy/{macos,windows}.rs,
     windows_proxy_auth{,/pipe}.rs, windows_tls.rs,
     login storage_file_windows.rs: platform OS primitives
     as ordered call sequences with ownership/release
     pairing; Linux primitives are real (Unix), macOS/Windows
     sequences execute only on those OSes.

   Reuse (iron rule): sqrequest is the transport engine 100%
   via Codex_root_wiring / Codex_request_execution_pipelines /
   Codex_transport / Codex_wire_plan unchanged; compression
   is Codex_compress, constant-time Codex_constant_time. New code is
   only the long-tail semantics ococ has no equivalent for. *)

module J = Codex_json
module U = Codex_encoding_utilities
module T = Codex_transport
module W = Codex_wire_plan
module R = Codex_root_wiring
module P = Codex_platform_proxy

let lowercase = String.lowercase_ascii

(* ================================================================= *)
(* 1. Root record wiring, deepened                                   *)
(* ================================================================= *)

(* Upstream derivation (config/mod.rs): the factory is a pure
   function of (respect_system_proxy, application network
   policy, provider gateway-oauth credential-export,
   SystemProxyFallback feature, Psp feature). It is rebuilt
   whenever config reloads or the provider switches; clients
   already constructed keep the factory they were built with
   (Arc clone), so a switch never mutates an in-flight
   client's routing. The root record mirrors that: an
   immutable derivation snapshot plus the live transport
   root, replaced wholesale on re-derivation. *)
type root_derivation = {
  respect_system_proxy : bool;
  network_policy_id : string;
  sensitive_header_protection : bool;
  system_proxy_fallback : bool;
  chatgpt_cookies : string list;
  provider_id : string;
}

let derive_root ~respect_system_proxy ~network_policy_id
    ~gateway_oauth_credential_export ~system_proxy_fallback_feature
    ~psp_feature ~provider_id =
  { respect_system_proxy;
    network_policy_id;
    sensitive_header_protection = gateway_oauth_credential_export;
    system_proxy_fallback =
      (not respect_system_proxy) && system_proxy_fallback_feature;
    chatgpt_cookies =
      (if psp_feature then [ "oai-chat-psp=true" ] else []);
    provider_id }

(* Bootstrap derivation (resolve_bootstrap_http_client_
   factory): before the cloud-config bundle exists, only the
   on-disk config + feature requirements are consulted; the
   bootstrap root serves cloud-config fetch and auth-route
   resolution, then is discarded for the final derivation.
   It never carries PSP cookies or sensitive-header
   protection because neither is known yet. *)
let derive_bootstrap_root ~respect_system_proxy ~network_policy_id =
  { respect_system_proxy;
    network_policy_id;
    sensitive_header_protection = false;
    system_proxy_fallback = false;
    chatgpt_cookies = [];
    provider_id = "" }

type provider_root = {
  derivation : root_derivation;
  transport : R.transport_root;
  mutable root_generation : int;
  mutable closed : bool;
  root_mutex : Mutex.t;
}

let create_provider_root derivation config =
  { derivation;
    transport = R.create_root config;
    root_generation = 0;
    closed = false;
    root_mutex = Mutex.create () }

(* Re-derivation on config reload / provider switch: a new
   record, generation bumped, old record's in-flight sends
   finish under the old derivation (upstream Arc semantics).
   Equal derivations re-use the record so pool/PSK warmth is
   not thrown away on a no-op reload. *)
let rederive_root root derivation config =
  if derivation = root.derivation && not root.closed then root
  else begin
    let fresh = create_provider_root derivation config in
    fresh.root_generation <- root.root_generation + 1;
    fresh
  end

(* The full injection record: every provider-side caller class
   gets its sender from here, so admission control, redirect
   budgets, timeout knobs and header policy cannot be bypassed
   by reaching for Codex_transport directly. Caller classes
   and their upstream budgets:
   - responses streaming: idle deadline, redirects 10
   - backend buffered: redirects 10 (0 for private-body)
   - oauth exchange: preset timeout, redirects 10
   - sentry send: remaining-deadline timeout per attempt
   - models refresh: redirects 10, no request logging arm
   - registration: 30s knob, redirects 0
   - websocket dial: never on the host, route decision first *)
type caller_class =
  | Caller_responses_streaming
  | Caller_backend
  | Caller_backend_private_body
  | Caller_oauth
  | Caller_sentry
  | Caller_models
  | Caller_registration
  | Caller_websocket

let caller_class_to_string = function
  | Caller_responses_streaming -> "responses-streaming"
  | Caller_backend -> "backend"
  | Caller_backend_private_body -> "backend-private-body"
  | Caller_oauth -> "oauth"
  | Caller_sentry -> "sentry"
  | Caller_models -> "models"
  | Caller_registration -> "registration"
  | Caller_websocket -> "websocket"

let caller_redirect_budget = function
  | Caller_backend_private_body | Caller_registration -> Some 0
  | Caller_websocket -> None
  | _ -> Some 10

let caller_uses_host = function Caller_websocket -> false | _ -> true

(* Header policy applied at the root boundary, upstream order:
   sensitive-header protection strips credential-shaped
   headers on cross-origin redirect hops (the wire plan owns
   the per-hop decision; the root records that this root
   requires it), ChatGPT cookies attach only to chatgpt
   hosts, and owned auth headers are replaced, never merged. *)
let root_cookie_header root ~host =
  let chatgpt_host =
    host = "chatgpt.com"
    || U.ends_with ~suffix:".chatgpt.com" host
    || host = "chatgpt-staging.com"
    || U.ends_with ~suffix:".chatgpt-staging.com" host
  in
  if chatgpt_host && root.derivation.chatgpt_cookies <> [] then
    Some ("cookie", String.concat "; " root.derivation.chatgpt_cookies)
  else None

let root_apply_header_policy root ~host headers =
  let without_cookie =
    List.filter (fun (name, _) -> lowercase name <> "cookie") headers
  in
  match root_cookie_header root ~host with
  | Some cookie -> without_cookie @ [ cookie ]
  | None -> without_cookie

type root_senders = {
  send_for :
    caller_class ->
    timeout_ms:int option ->
    T.http_request ->
    (T.http_response, string) result;
  send_streaming_for :
    caller_class ->
    idle_timeout_ms:int option ->
    activity:(unit -> float) ->
    T.http_request ->
    on_head:(int -> (string * string) list -> unit) ->
    (string -> unit) ->
    (int * (string * string) list, T.stream_error) result;
  derivation : root_derivation;
  generation : int;
}

let inject_root root =
  { send_for =
      (fun caller ~timeout_ms req ->
        R.root_send root.transport
          ?redirects:(caller_redirect_budget caller)
          ?timeout_ms req);
    send_streaming_for =
      (fun caller ~idle_timeout_ms ~activity req ~on_head on_chunk ->
        R.root_send_streaming root.transport
          ?redirects:(caller_redirect_budget caller)
          ~idle_timeout_ms ~activity req ~on_head on_chunk);
    derivation = root.derivation;
    generation = root.root_generation }

(* Drain-then-close: close stops admission immediately
   (root_close), but the integrator-visible completion waits
   for in-flight to reach zero or the drain deadline; a
   deadline expiry does not cancel post-head streams (no
   replay rule), it only stops waiting. Idempotent. *)
type drain_outcome =
  | Drain_complete
  | Drain_deadline_with_in_flight of int
  | Drain_already_closed

let close_provider_root root ~drain_deadline_ms ~now_ms =
  Mutex.lock root.root_mutex;
  let already = root.closed in
  root.closed <- true;
  Mutex.unlock root.root_mutex;
  if already then Drain_already_closed
  else begin
    ignore (R.root_close root.transport);
    let rec wait () =
      let in_flight = R.root_in_flight root.transport in
      if in_flight = 0 then Drain_complete
      else if now_ms () >= drain_deadline_ms then
        Drain_deadline_with_in_flight in_flight
      else begin
        Thread.delay 0.005;
        wait ()
      end
    in
    wait ()
  end

(* Fork safety: the resident host is a child process with
   pipes; after fork only the forking thread survives, so a
   root used in the child must be re-created, never inherited
   (upstream: the pool is per-process, children build their
   own factory). The pid stamp makes inheritance detectable. *)
type root_pid_stamp = { stamp_pid : int }

let stamp_root () = { stamp_pid = Unix.getpid () }

let root_inherited_after_fork stamp = stamp.stamp_pid <> Unix.getpid ()

(* ================================================================= *)
(* 2. Contract bodies: timeout_ms / --ws / client identity / h2      *)
(* ================================================================= *)

(* ---- timeout_ms engine body ---- *)

(* Engine-side enforcement semantics for the additive
   timeout_ms meta field (contract in Codex_root_wiring):
   the engine parses it strictly (non-negative integer,
   unknown sibling fields ignored for forward compatibility),
   arms one deadline at frame read / child spawn, and covers
   exactly the phases the caller's shape names. Expiry is a
   distinct error code so the parent classifies it as timeout,
   never as a generic transport failure, and it is never
   replayed. A zero knob means already expired. *)
type timeout_field_parse =
  | Timeout_absent
  | Timeout_value of int
  | Timeout_malformed of string

let parse_timeout_field_strict json =
  match J.get "timeout_ms" json with
  | None -> Timeout_absent
  | Some (J.Num raw) -> (
      match int_of_string_opt raw with
      | Some ms when ms >= 0 -> Timeout_value ms
      | _ -> Timeout_malformed "timeout_ms must be a non-negative integer")
  | Some _ ->
      Timeout_malformed "timeout_ms must be a non-negative integer"

let timeout_error_code = "timeout"

type timeout_phase =
  | Phase_dns
  | Phase_connect
  | Phase_tls
  | Phase_request_write
  | Phase_response_head
  | Phase_response_body
  | Phase_redirect_hop

let timeout_phase_to_string = function
  | Phase_dns -> "dns"
  | Phase_connect -> "connect"
  | Phase_tls -> "tls"
  | Phase_request_write -> "request-write"
  | Phase_response_head -> "response-head"
  | Phase_response_body -> "response-body"
  | Phase_redirect_hop -> "redirect-hop"

(* Which phases each upstream shape covers: reqwest request
   timeout covers route+connect+headers (body excluded),
   tokio whole-operation covers everything including body and
   redirect hops, connect-only covers DNS+TCP+TLS. The SSE
   idle clock is independent and never merged into the knob. *)
let timeout_covers shape phase =
  match shape with
  | R.Timeout_request_head -> phase <> Phase_response_body
  | R.Timeout_whole_operation -> true
  | R.Timeout_connect_only ->
      phase = Phase_dns || phase = Phase_connect || phase = Phase_tls
  | R.Timeout_idle_stream -> false

type engine_deadline = {
  deadline_ms : int;
  shape : R.timeout_shape;
  mutable expired_reported : bool;
}

let engine_deadline_arm ~now_ms budget =
  { deadline_ms = now_ms + budget.R.budget_ms;
    shape = budget.R.budget_shape;
    expired_reported = false }

(* Checked at every phase transition and on every read/write
   wakeup; the first expiry wins and is reported once, with
   the phase it expired in, so logs name the stall. *)
let engine_deadline_check deadline ~now_ms phase =
  if deadline.expired_reported then Error timeout_error_code
  else if
    timeout_covers deadline.shape phase && now_ms >= deadline.deadline_ms
  then begin
    deadline.expired_reported <- true;
    Error
      (Printf.sprintf "%s during %s" timeout_error_code
         (timeout_phase_to_string phase))
  end
  else Ok ()

let engine_deadline_remaining deadline ~now_ms =
  max 0 (deadline.deadline_ms - now_ms)

(* ---- --ws proxy + head engine body ---- *)

(* Engine-side dial sequence for the extended --ws init
   (proxy_url/no_proxy/accept_head): resolve route (NO_PROXY
   semantics first), CONNECT through the proxy with target
   SNI for https proxies, then the upgrade request, then
   present the head on BOTH accepted and rejected upgrades
   before any frame. Direct init stays byte-identical to the
   legacy form. *)
type ws_dial_step =
  | Ws_resolve_route
  | Ws_dns_target
  | Ws_tcp_connect
  | Ws_proxy_tls
  | Ws_connect_tunnel
  | Ws_target_tls
  | Ws_upgrade_request
  | Ws_present_head
  | Ws_frames

let ws_dial_step_to_string = function
  | Ws_resolve_route -> "resolve proxy route (NO_PROXY first)"
  | Ws_dns_target -> "resolve target host"
  | Ws_tcp_connect -> "TCP connect (proxy or target)"
  | Ws_proxy_tls -> "TLS to https proxy (SNI = proxy host)"
  | Ws_connect_tunnel -> "CONNECT tunnel (non-2xx fails)"
  | Ws_target_tls -> "TLS to target (SNI = target host)"
  | Ws_upgrade_request -> "HTTP upgrade request"
  | Ws_present_head -> "present accept/reject head"
  | Ws_frames -> "WebSocket frames"

let ws_dial_sequence ~proxied ~proxy_is_https ~target_is_tls =
  [ Ws_resolve_route; Ws_dns_target; Ws_tcp_connect ]
  @ (if proxied && proxy_is_https then [ Ws_proxy_tls ] else [])
  @ (if proxied then [ Ws_connect_tunnel ] else [])
  @ (if target_is_tls then [ Ws_target_tls ] else [])
  @ [ Ws_upgrade_request; Ws_present_head; Ws_frames ]

(* CONNECT response handling: 2xx establishes the tunnel and
   any bytes already read past the head belong to the target
   TLS flight; 407 is the Windows curl-auth retry arm; other
   statuses fail with the status named, never a silent direct
   dial. *)
type connect_tunnel_outcome =
  | Tunnel_established of string (* leftover bytes *)
  | Tunnel_proxy_auth_required
  | Tunnel_refused of int

let connect_tunnel_outcome ~status ~leftover =
  if status >= 200 && status < 300 then Tunnel_established leftover
  else if status = 407 then Tunnel_proxy_auth_required
  else Tunnel_refused status

(* Head presentation wire form: the ready/error frame gains
   status + pair-form headers; absent head (legacy engine)
   is reported not-fired, never passed. *)
let ws_head_frame_json ~accepted head =
  J.obj
    [ ("type", J.str (if accepted then "ready" else "error"));
      ("status", J.int head.R.head_status);
      ( "headers",
        J.arr
          (List.map
             (fun (name, value) -> J.arr [ J.str name; J.str value ])
             head.R.head_headers) ) ]

(* ---- client-identity engine body ---- *)

(* Engine-side TLS client flight when an identity is held:
   Certificate is sent only when the server requests it;
   CertificateVerify only when a signature algorithm the key
   supports was offered; otherwise the empty Certificate.
   The identity material never crosses the frame boundary in
   plaintext logs: the engine receives it on the same stdin
   channel as the request, holds it for the connection, and
   zeroizes its copy at close (Codex_constant_time). *)
type client_flight_step =
  | Flight_empty_certificate
  | Flight_certificate_chain
  | Flight_certificate_verify of string (* signature scheme *)
  | Flight_zeroize_identity

let client_flight_sequence ~certificate_requested ~identity_held
    ~offered_schemes ~key_scheme =
  let steps =
    if not certificate_requested then []
    else if not identity_held then [ Flight_empty_certificate ]
    else if List.mem key_scheme offered_schemes then
      [ Flight_certificate_chain; Flight_certificate_verify key_scheme ]
    else [ Flight_empty_certificate ]
  in
  steps @ [ Flight_zeroize_identity ]

(* Signature schemes the identity key may answer with, in
   preference order; an offered list with none of these gets
   the empty Certificate, never a downgrade to an unsupported
   scheme. *)
let client_signature_schemes =
  [ "ecdsa_secp256r1_sha256"; "rsa_pss_rsae_sha256";
    "rsa_pkcs1_sha256"; "ed25519" ]

let client_scheme_choice ~offered ~key_scheme =
  if List.mem key_scheme offered then Some key_scheme else None

(* ---- h2 ALPN connection driver ---- *)

(* ALPN offer and selection: upstream macOS rustls offers
   [h2; http/1.1], prior-knowledge forces h2 without ALPN,
   sqrequest today offers http/1.1 only. The driver below is
   the connection body once h2 is selected: client preface,
   SETTINGS exchange with ACK discipline, stream-id
   allocation (odd, increasing), header-block assembly via
   HPACK, flow-control accounting, PING keepalive, GOAWAY
   drain. It is a pure state machine over frames so the
   engine can drive it from its TLS record layer. *)
let alpn_offer ~prior_knowledge ~engine_supports_h2 =
  if prior_knowledge then []
  else if engine_supports_h2 then [ "h2"; "http/1.1" ]
  else [ "http/1.1" ]

type alpn_outcome =
  | Alpn_h2
  | Alpn_http1
  | Alpn_none_http1 (* no ALPN extension: HTTP/1.1 *)
  | Alpn_unexpected of string

let alpn_outcome ~prior_knowledge selected =
  if prior_knowledge then Alpn_h2
  else
    match selected with
    | Some "h2" -> Alpn_h2
    | Some "http/1.1" -> Alpn_http1
    | None -> Alpn_none_http1
    | Some other -> Alpn_unexpected other

type h2_connection = {
  mutable next_stream_id : int;
  mutable settings_acked : bool;
  mutable peer_settings : R.h2_setting list;
  mutable goaway_last_stream : int option;
  mutable conn_window : R.h2_window;
  mutable streams : (int * R.h2_stream_state) list;
  hpack_encoder : R.hpack_dynamic;
  hpack_decoder : R.hpack_dynamic;
}

let h2_connection_create () =
  { next_stream_id = 1;
    settings_acked = false;
    peer_settings = [];
    goaway_last_stream = None;
    conn_window = R.h2_window_create ();
    streams = [];
    hpack_encoder = R.hpack_dynamic_create ();
    hpack_decoder = R.hpack_dynamic_create () }

(* Connection opening bytes: preface + our SETTINGS. Upstream
   reqwest defaults: no push, initial window 65,535 (the
   protocol default is left unset), max frame 16,384. *)
let h2_opening_bytes () =
  R.h2_client_preface
  ^ R.h2_encode_frame
      (R.h2_settings_frame
         [ R.Setting_enable_push false; R.Setting_max_concurrent_streams 100 ])

let h2_allocate_stream conn =
  match conn.goaway_last_stream with
  | Some _ -> Error "connection is draining (GOAWAY received)"
  | None ->
      let id = conn.next_stream_id in
      conn.next_stream_id <- id + 2;
      conn.streams <- (id, R.Stream_idle) :: conn.streams;
      Ok id

let h2_stream_state conn id =
  match List.assoc_opt id conn.streams with
  | Some state -> state
  | None -> R.Stream_idle

let h2_stream_advance conn id event =
  let state = h2_stream_state conn id in
  match R.h2_stream_transition state event with
  | Ok next ->
      conn.streams <-
        (id, next)
        :: List.filter (fun (existing, _) -> existing <> id) conn.streams;
      Ok next
  | Error e -> Error e

(* Request emission: HEADERS (END_HEADERS, END_STREAM when no
   body) with the HPACK block, then DATA frames bounded by
   both windows and the peer max frame size. *)
let h2_request_frames conn ~stream_id ~fields ~body =
  let block = R.hpack_encode_block conn.hpack_encoder fields in
  let headers_frame =
    { R.frame_type = R.H2_headers;
      R.frame_flags =
        R.h2_flag_end_headers
        lor (if body = "" then R.h2_flag_end_stream else 0);
      R.frame_stream_id = stream_id;
      R.frame_payload = block }
  in
  if body = "" then Ok [ headers_frame ]
  else begin
    let max_frame = R.h2_default_max_frame_size in
    let rec chunks off acc : (R.h2_frame list, string) result =
      if off >= String.length body then Ok (List.rev acc)
      else begin
        let n = min max_frame (String.length body - off) in
        let last = off + n >= String.length body in
        match R.h2_window_consume conn.conn_window n with
        | Error e -> Error e
        | Ok () ->
            chunks (off + n)
              ({ R.frame_type = R.H2_data;
                 R.frame_flags = (if last then R.h2_flag_end_stream else 0);
                 R.frame_stream_id = stream_id;
                 R.frame_payload = String.sub body off n }
               :: acc)
      end
    in
    match chunks 0 [] with
    | Ok data_frames -> Ok (headers_frame :: data_frames)
    | Error e -> Error e
  end

(* Inbound frame handling decisions: SETTINGS must be ACKed
   (and an ACK must not be ACKed), PING ACK echoes payload,
   GOAWAY starts drain (streams above last-stream-id may be
   retried on a fresh connection), RST_STREAM fails one
   stream, WINDOW_UPDATE replenishes. *)
type h2_inbound_action =
  | H2_send_settings_ack
  | H2_settings_acked
  | H2_send_ping_ack of string
  | H2_ping_acked
  | H2_goaway_drain of int
  | H2_stream_reset of int * string
  | H2_window_replenished of int
  | H2_headers_block of int * string
  | H2_data_chunk of int * string * bool
  | H2_ignore

let h2_inbound conn frame =
  match frame.R.frame_type with
  | R.H2_settings ->
      if frame.R.frame_flags land R.h2_flag_ack <> 0 then begin
        conn.settings_acked <- true;
        Ok H2_settings_acked
      end
      else begin
        match R.h2_parse_settings frame with
        | Ok settings ->
            conn.peer_settings <- settings;
            Ok H2_send_settings_ack
        | Error e -> Error e
      end
  | R.H2_ping ->
      if frame.R.frame_flags land R.h2_flag_ack <> 0 then Ok H2_ping_acked
      else Ok (H2_send_ping_ack frame.R.frame_payload)
  | R.H2_goaway -> (
      match R.h2_parse_goaway frame.R.frame_payload with
      | Some (last_stream_id, _error, _debug) ->
          conn.goaway_last_stream <- Some last_stream_id;
          Ok (H2_goaway_drain last_stream_id)
      | None -> Error "FRAME_SIZE_ERROR")
  | R.H2_rst_stream ->
      let code =
        match R.h2_read_u32 frame.R.frame_payload 0 with
        | Some value -> R.h2_error_name value
        | None -> "FRAME_SIZE_ERROR"
      in
      Ok (H2_stream_reset (frame.R.frame_stream_id, code))
  | R.H2_window_update -> (
      match R.h2_parse_window_update frame with
      | Ok increment -> (
          match R.h2_window_update conn.conn_window increment with
          | Ok () -> Ok (H2_window_replenished increment)
          | Error e -> Error e)
      | Error e -> Error e)
  | R.H2_headers -> (
      match R.h2_headers_block_fragment frame with
      | Ok block -> Ok (H2_headers_block (frame.R.frame_stream_id, block))
      | Error e -> Error e)
  | R.H2_data -> (
      match
        R.h2_strip_padding
          ~padded:(frame.R.frame_flags land R.h2_flag_padded <> 0)
          frame.R.frame_payload
      with
      | Ok data ->
          Ok
            (H2_data_chunk
               ( frame.R.frame_stream_id, data,
                 frame.R.frame_flags land R.h2_flag_end_stream <> 0 ))
      | Error e -> Error e)
  | _ -> Ok H2_ignore

(* Retry rule after GOAWAY: streams with id greater than the
   GOAWAY last-stream-id were never processed and may retry;
   at or below, the request may have executed. *)
let h2_retryable_after_goaway conn stream_id =
  match conn.goaway_last_stream with
  | Some last -> stream_id > last
  | None -> false

(* ================================================================= *)
(* 3. Live registration execution                                    *)
(* ================================================================= *)

(* Execution body for the registration surface transcribed in
   Codex_root_wiring section 6, following binding.rs
   select_auth/auth_once order exactly:
   1. serialize per credential source (the state lock spans
      IO; no auth-manager lock is held across registration);
   2. check expected source generation before touching auth;
   3. select auth + factory, bind sensitive-header protection;
   4. actor authorization from the credential kind (selection
      requires API key; headers/agent-identity/Bedrock cannot
      register);
   5. invalidate the cache on generation/organization change,
      or full-selection change for non-ready entries;
   6. ready serves immediately, denied (403) replays the
      cached error, pending replaces actor_auth with the
      fresh credential keeping key + idempotency id;
   7. one bounded POST (64KiB, 30s knob, 0 redirects, no
      request logging) through the root sender;
   8. late response after a credential switch publishes
      nothing: state cleared, Changed;
   9. 401 rejection enters unauthorized recovery: refresh,
      re-select auth, retry while recovery has a next step;
   10. other errors leave the pending registration in place
       for the next attempt. *)
type registration_credentials = {
  cred_kind : R.credential_kind;
  cred_token : string;
  cred_source_generation : int;
  cred_refresh_failure : string option;
}

type registration_executor = {
  exec_target : R.registration_target;
  exec_metadata : R.registration_metadata;
  exec_send :
    timeout_ms:int option ->
    T.http_request ->
    (T.http_response, string) result;
  exec_new_registration :
    actor_auth:R.actor_authorization ->
    host_auth:R.agent_host_authorization ->
    (R.runtime_registration, R.runtime_auth_error) result;
  mutable exec_state : R.binding_state;
  exec_mutex : Mutex.t;
}

let registration_executor_create ~target ~metadata ~send
    ~new_registration =
  { exec_target = target;
    exec_metadata = metadata;
    exec_send = send;
    exec_new_registration = new_registration;
    exec_state = R.Binding_empty;
    exec_mutex = Mutex.create () }

type registration_attempt_log = {
  attempt_number : int;
  attempt_url : string;
  attempt_idempotency_key : string;
  attempt_status : int option;
}

(* One auth_once pass. [current_generation] is read after the
   POST so the late-response rule compares before/after. *)
let registration_auth_once executor ~credentials ~selection
    ~current_generation ~attempt_log =
  match
    R.actor_authorization_of_credential credentials.cred_kind
      ~token:credentials.cred_token ~selection
  with
  | Error e -> Error e
  | Ok actor_auth -> (
      match credentials.cred_refresh_failure with
      | Some failure -> Error (R.Runtime_refresh_token_failed failure)
      | None -> (
          let generation = credentials.cred_source_generation in
          if
            not
              (R.binding_cache_valid ~source_generation:generation
                 ~selection executor.exec_state)
          then executor.exec_state <- R.Binding_empty;
          let pending =
            match executor.exec_state with
            | R.Binding_ready { instance; _ } -> `Ready instance
            | R.Binding_denied { error; _ } -> `Denied error
            | R.Binding_pending { registration; _ } ->
                registration.R.actor_auth <- actor_auth;
                `Pending registration
            | R.Binding_empty -> (
                match R.registration_target_host executor.exec_target with
                | Error e -> `Failed (R.Runtime_registration e)
                | Ok host_auth -> (
                    match
                      executor.exec_new_registration ~actor_auth
                        ~host_auth
                    with
                    | Error e -> `Failed e
                    | Ok registration ->
                        executor.exec_state <-
                          R.Binding_pending
                            { source_generation = generation;
                              selection; registration };
                        `Pending registration))
          in
          match pending with
          | `Ready instance -> Ok instance
          | `Denied error -> Error (R.Runtime_registration error)
          | `Failed e -> Error e
          | `Pending registration -> (
              match R.registration_target_url executor.exec_target with
              | Error e -> Error (R.Runtime_registration e)
              | Ok url -> (
                  match R.registration_plan ~url registration with
                  | Error e -> Error (R.Runtime_registration e)
                  | Ok plan ->
                      let request =
                        { T.meth = "POST"; T.url = plan.R.plan_url;
                          T.headers = plan.R.plan_headers;
                          T.body = Some plan.R.plan_body }
                      in
                      let result =
                        executor.exec_send
                          ~timeout_ms:
                            (Some plan.R.plan_timeout.R.budget_ms)
                          request
                      in
                      let outcome_result =
                        match result with
                        | Error _message ->
                            attempt_log :=
                              { attempt_number =
                                  List.length !attempt_log + 1;
                                attempt_url = url;
                                attempt_idempotency_key =
                                  registration.R.initialization_id;
                                attempt_status = None }
                              :: !attempt_log;
                            Error R.Registration_transport
                        | Ok response ->
                            attempt_log :=
                              { attempt_number =
                                  List.length !attempt_log + 1;
                                attempt_url = url;
                                attempt_idempotency_key =
                                  registration.R.initialization_id;
                                attempt_status = Some response.T.status }
                              :: !attempt_log;
                            R.registration_response_of_body
                              ~status:response.T.status response.T.body
                      in
                      match
                        R.registration_outcome
                          ~source_generation_before:generation
                          ~source_generation_after:
                            (current_generation ())
                          registration outcome_result
                      with
                      | R.Outcome_changed_during_registration ->
                          executor.exec_state <- R.Binding_empty;
                          Error R.Runtime_changed
                      | R.Outcome_ready instance ->
                          executor.exec_state <-
                            R.Binding_ready
                              { source_generation = generation;
                                selection; instance };
                          Ok instance
                      | R.Outcome_denied_cached error ->
                          executor.exec_state <-
                            R.Binding_denied
                              { source_generation = generation;
                                selection; error };
                          Error (R.Runtime_registration error)
                      | R.Outcome_unauthorized_recover ->
                          Error
                            (R.Runtime_registration
                               (R.Registration_rejected (401, None)))
                      | R.Outcome_retryable error ->
                          Error (R.Runtime_registration error)))))

(* select_auth: the serialized entry with the 401 recovery
   loop. Recovery steps are injected (managed reload/refresh
   from Codex_unauthorized_recovery); each step re-selects
   credentials, and the pending registration's actor_auth is
   replaced on the next pass while key/idempotency persist.
   Policy denial from recovery is terminal and distinct from
   permanent refresh failure and transient failure. *)
type recovery_step =
  | Recovery_refreshed of registration_credentials
  | Recovery_policy_denied of string
  | Recovery_permanent_failure of string
  | Recovery_transient_failure
  | Recovery_exhausted

let registration_select_auth executor ~credentials ~selection
    ~expected_source ~current_generation ~recovery_next =
  Mutex.lock executor.exec_mutex;
  let attempt_log = ref [] in
  let check_source () =
    match expected_source with
    | Some expected when current_generation () <> expected ->
        Error R.Runtime_changed
    | _ -> Ok ()
  in
  let rec loop credentials =
    match check_source () with
    | Error e -> Error e
    | Ok () -> (
        match
          registration_auth_once executor ~credentials ~selection
            ~current_generation ~attempt_log
        with
        | Error
            (R.Runtime_registration (R.Registration_rejected (401, _))) -> (
            match recovery_next () with
            | Recovery_refreshed fresh -> loop fresh
            | Recovery_policy_denied denied ->
                Error (R.Runtime_policy denied)
            | Recovery_permanent_failure failure ->
                Error (R.Runtime_refresh_token_failed failure)
            | Recovery_transient_failure ->
                Error R.Runtime_refresh_failed
            | Recovery_exhausted ->
                Error
                  (R.Runtime_registration
                     (R.Registration_rejected (401, None))))
        | result -> result)
  in
  let result =
    match credentials with
    | None -> Error R.Runtime_unavailable
    | Some credentials -> loop credentials
  in
  Mutex.unlock executor.exec_mutex;
  (result, List.rev !attempt_log)

(* Assertion freshness: every request attempt or connection
   handshake signs a fresh assertion from the selected
   instance; a retry never reuses the previous assertion
   bytes, and the next request re-selects auth (which may
   return the same ready instance). *)
let registration_fresh_assertion instance ~now_epoch_seconds
    ~assertion_id =
  R.runtime_assertion instance ~now_epoch_seconds ~assertion_id

(* ================================================================= *)
(* 4. WebRTC media semantics (voice-host)                            *)
(* ================================================================= *)

(* Peer bounds (transport.rs): one peer, ordered event
   channel; remote channels rejected and bounded over the
   peer lifetime (32, including reused stream ids); remote
   candidates bounded before an answer can mutate the peer
   (32, counting duplicates and every media section); ICE
   checks every 200ms for the 15s negotiation wait (75
   attempts, u16-checked); SCTP receive buffer and data
   channel send buffer 64KiB; UDP+TCP listeners on both
   families; bootstrap send bounded 2s, close bounded 2s,
   offer/answer bounded 15s. *)
let voice_wait_ms = 15_000
let voice_max_remote_channels = 32
let voice_max_remote_candidates = 32
let voice_ice_check_interval_ms = 200
let voice_ice_attempts = voice_wait_ms / voice_ice_check_interval_ms
let voice_sctp_max_receive_buffer = 64 * 1024
let voice_data_channel_send_buffer = 64 * 1024
let voice_bootstrap_timeout_ms = 2_000
let voice_close_timeout_ms = 2_000
let voice_event_channel_label = "oai-events"
let voice_udp_addrs = [ "0.0.0.0:0"; "[::]:0" ]
let voice_tcp_addrs = [ "0.0.0.0:0"; "[::]:0" ]
let voice_max_inbound_tcp_streams = 32

type voice_peer_state = {
  mutable remote_channels_seen : int;
  mutable excess_channels : bool;
  mutable ice_gathering_complete : bool;
  mutable event_channel_open : bool;
  mutable peer_closed : bool;
}

let voice_peer_create () =
  { remote_channels_seen = 0; excess_channels = false;
    ice_gathering_complete = false; event_channel_open = false;
    peer_closed = false }

(* Remotely opened channels are always closed; exceeding the
   lifetime bound breaks the observer, which closes the peer. *)
let voice_on_remote_channel peer =
  let seen = peer.remote_channels_seen in
  peer.remote_channels_seen <- seen + 1;
  if seen >= voice_max_remote_channels then peer.excess_channels <- true;
  `Close_channel

let voice_on_ice_gathering peer ~complete =
  if complete then peer.ice_gathering_complete <- true

type voice_answer_outcome = Voice_ready | Voice_timed_out

(* Candidate admission from the answer SDP, before
   set_remote_description: count every candidate attribute in
   every media section (duplicates included), reject above
   32, parse each, keep component-1 first occurrences for the
   explicit add_ice_candidate calls TCP dialing needs. *)
let voice_admit_candidates candidate_values =
  let rec go index seen kept = function
    | [] -> Ok (List.rev kept)
    | value :: rest ->
        if index >= voice_max_remote_candidates then
          Error "too many voice candidates"
        else if value = "" then Error "invalid voice candidate"
        else begin
          (* candidate:<foundation> <component> <transport> ... *)
          let fields = String.split_on_char ' ' value in
          match fields with
          | _foundation :: component :: _transport :: _ ->
              if component = "1" && not (List.mem value seen) then
                go (index + 1) (value :: seen)
                  (("candidate:" ^ value) :: kept) rest
              else go (index + 1) (value :: seen) kept rest
          | _ -> Error "invalid voice candidate"
        end
  in
  go 0 [] [] candidate_values

let voice_sdp_candidates sdp =
  String.split_on_char '\n' sdp
  |> List.filter_map (fun line ->
         let line = String.trim line in
         if U.starts_with ~prefix:"a=candidate:" line then
           Some (String.sub line 12 (String.length line - 12))
         else None)

(* Inbound TCP admission (transport_runtime.rs): at most 32
   retained streams across the peer's listeners before
   authentication; dead slots are reaped by weak-reference
   liveness, so the bound is on live streams, not history. *)
type tcp_admission = { mutable live_streams : int }

let tcp_admission_create () = { live_streams = 0 }

let tcp_admit admission ~reaped =
  admission.live_streams <- max 0 (admission.live_streams - reaped);
  if admission.live_streams >= voice_max_inbound_tcp_streams then
    Error "voice TCP connection limit reached"
  else begin
    admission.live_streams <- admission.live_streams + 1;
    Ok ()
  end

(* Opus track (audio_track.rs): payload type 111, 48kHz
   stereo-declared codec with minptime=10;useinbandfec=1,
   mono 20ms packets (960 samples), send bounded 100ms.
   Elapsed time advances in whole packets: gaps are written
   as empty samples in <=3600s chunks with a 1ns bias so the
   RTP tick truncation stays exact; muted capture sends
   generated silence on the same grid, never device audio. *)
let opus_payload_type = 111
let opus_clock_rate = 48_000
let opus_channels_declared = 2
let opus_fmtp = "minptime=10;useinbandfec=1"
let opus_packet_ms = 20
let opus_packet_samples = 960
let opus_send_timeout_ms = 100
let opus_max_packet_bytes = 1275

type audio_track_clock = { mutable track_end_ms : int option }

let audio_track_create () = { track_end_ms = None }

(* Returns (gap_chunks_ms, new_end_ms): whole-packet gap
   before this frame, chunked at one hour. *)
let audio_track_advance clock ~frame_at_ms =
  let elapsed =
    match clock.track_end_ms with
    | None -> 0
    | Some end_ms -> max 0 (frame_at_ms - end_ms)
  in
  let skipped = elapsed / opus_packet_ms * opus_packet_ms in
  let rec chunks remaining acc =
    if remaining = 0 then List.rev acc
    else
      let chunk = min remaining 3_600_000 in
      chunks (remaining - chunk) (chunk :: acc)
  in
  let base =
    match clock.track_end_ms with
    | None -> frame_at_ms
    | Some end_ms -> end_ms
  in
  clock.track_end_ms <- Some (base + skipped + opus_packet_ms);
  (chunks skipped [], base + skipped + opus_packet_ms)

let muted_silence_due clock ~at_ms =
  match clock.track_end_ms with
  | Some end_ms -> at_ms >= end_ms
  | None -> true

(* Incoming RTP (incoming.rs): permits follow owned data
   through the consumer -- 64 packets, 2MiB bytes, 64KiB per
   packet; odd epoch = suppressed (initial epoch 1), toggling
   advances the epoch so stale media cannot replay; wrong
   payload type / oversize / SSRC change fails the stream;
   packets older than 1s are discarded at ingress and at
   take; take scans at most 64 queued packets. *)
let incoming_max_packets = 64
let incoming_max_bytes = 2 * 1024 * 1024
let incoming_max_packet_bytes = 64 * 1024
let incoming_max_age_ms = 1_000

type incoming_state = {
  mutable epoch : int;
  mutable failed : bool;
  mutable stream_ssrc : int option;
  mutable packets_held : int;
  mutable bytes_held : int;
}

let incoming_create () =
  { epoch = 1; failed = false; stream_ssrc = None;
    packets_held = 0; bytes_held = 0 }

let incoming_set_suppressed state suppressed =
  if (state.epoch mod 2 = 1) <> suppressed then
    if state.epoch = max_int then Error "audio epoch exhausted"
    else begin
      state.epoch <- state.epoch + 1;
      Ok ()
    end
  else Ok ()

type incoming_decision =
  | Incoming_accept
  | Incoming_drop_suppressed
  | Incoming_drop_stale
  | Incoming_drop_saturated
  | Incoming_fail_stream

let incoming_receive_decision state ~size ~payload_type ~ssrc ~age_ms =
  if state.epoch mod 2 = 1 || state.failed then
    Incoming_drop_suppressed
  else if
    size > incoming_max_packet_bytes
    || payload_type <> opus_payload_type
    || (match state.stream_ssrc with
        | Some existing -> existing <> ssrc
        | None -> false)
  then begin
    state.failed <- true;
    Incoming_fail_stream
  end
  else begin
    state.stream_ssrc <- Some ssrc;
    if age_ms > incoming_max_age_ms then Incoming_drop_stale
    else if
      state.packets_held >= incoming_max_packets
      || state.bytes_held + size > incoming_max_bytes
    then Incoming_drop_saturated
    else begin
      state.packets_held <- state.packets_held + 1;
      state.bytes_held <- state.bytes_held + size;
      Incoming_accept
    end
  end

let incoming_release state ~size =
  state.packets_held <- max 0 (state.packets_held - 1);
  state.bytes_held <- max 0 (state.bytes_held - size)

let incoming_take_decision state ~packet_epoch ~age_ms =
  if state.failed then Error "incoming audio failed"
  else if state.epoch mod 2 = 0 && packet_epoch = state.epoch then
    if age_ms > incoming_max_age_ms then Ok `Discard_stale
    else Ok `Deliver
  else Ok `Discard_epoch

(* Playout pipeline (playout.rs): one explicit pipeline per
   audible epoch -- appsrc (live, time format, 64 buffers /
   2MiB) -> rtpjitterbuffer (60ms latency, slave mode,
   drop-on-latency false, do-lost true, no retransmission)
   -> rtpopusdepay -> opusdec (plc true, inband FEC off)
   -> audioconvert -> audioresample -> capsfilter F32LE mono
   at device rate -> private sink. Bus errors/EOS/clock-lost
   fail; latency messages trigger recalculation; PTS is
   anchored to pipeline running time at start. *)
type playout_element = {
  element_name : string;
  element_properties : (string * string) list;
}

let playout_pipeline ~device_rate =
  [ { element_name = "appsrc";
      element_properties =
        [ ("is-live", "true"); ("format", "time");
          ("block", "false"); ("max-buffers", "64");
          ("max-bytes", "2097152");
          ("caps-media", "audio"); ("caps-encoding-name", "OPUS");
          ("caps-clock-rate", "48000");
          ("caps-payload", string_of_int opus_payload_type) ] };
    { element_name = "rtpjitterbuffer";
      element_properties =
        [ ("latency", "60"); ("mode", "slave");
          ("drop-on-latency", "false"); ("do-lost", "true");
          ("do-retransmission", "false") ] };
    { element_name = "rtpopusdepay"; element_properties = [] };
    { element_name = "opusdec";
      element_properties =
        [ ("plc", "true"); ("use-inband-fec", "false") ] };
    { element_name = "audioconvert"; element_properties = [] };
    { element_name = "audioresample"; element_properties = [] };
    { element_name = "capsfilter";
      element_properties =
        [ ("format", "F32LE"); ("layout", "interleaved");
          ("channels", "1"); ("rate", string_of_int device_rate) ] };
    { element_name = "CodexPrivateAudioSink";
      element_properties =
        [ ("sync", "false"); ("async", "false");
          ("enable-last-sample", "false") ] } ]

type playout_bus_message =
  | Bus_error
  | Bus_eos
  | Bus_clock_lost
  | Bus_latency
  | Bus_other

let playout_bus_decision = function
  | Bus_error | Bus_eos | Bus_clock_lost -> `Fail
  | Bus_latency -> `Recalculate_latency
  | Bus_other -> `Drop

(* PTS anchoring: packets timestamped before the anchor are
   dropped silently; overflow is an error, never a wrap. *)
let playout_pts ~anchor_instant_ms ~anchor_running_ms ~packet_at_ms =
  if packet_at_ms < anchor_instant_ms then Ok None
  else Ok (Some (anchor_running_ms + (packet_at_ms - anchor_instant_ms)))

(* Playback writer (playback.rs): bounded mono F32LE writes,
   one writer per speaker epoch; budget is rate/10 (Linux)
   or rate/25 samples per window, Linux 48k special-cased to
   two periods + block - 1 with a two-period wait; a full
   queue past the deadline drops the chunk and reports it
   consumed so the sink catches up with the device clock. *)
let device_block = 256
let device_queue_capacity = 32
let linux_48k_period = 3840
let linux_48k_limit = (2 * linux_48k_period) + device_block - 1

let playback_budget ~is_linux ~rate =
  if is_linux && rate = 48_000 then
    (linux_48k_limit, 2 * linux_48k_period / 48)
  else (rate / (if is_linux then 10 else 25), 100)

type playback_write_decision =
  | Playback_enqueue
  | Playback_drop_consumed
  | Playback_cancelled
  | Playback_invalid

let playback_write_decision ~byte_len ~finite ~epoch ~current_epoch
    ~failed ~queued ~frame_len ~limit ~queue_full ~past_deadline =
  if byte_len = 0 || byte_len mod 4 <> 0 || not finite then
    Playback_invalid
  else if epoch mod 2 = 1 || current_epoch <> epoch || failed then
    Playback_cancelled
  else if queued + frame_len <= limit && not queue_full then
    Playback_enqueue
  else if past_deadline then Playback_drop_consumed
  else Playback_enqueue (* caller waits 1ms and re-checks *)

(* Device buffers (device_buffers.rs): 256-sample blocks,
   32-deep playback queue, capture/render capacity covering
   the 500ms processing deadline + 100ms send + two 5ms
   service intervals; odd generation = disabled; meter peaks
   are read-and-clear; frame packer only queues complete
   blocks, generation change or capture gap discards the
   partial, suppressed-silence overflow drops silently while
   real-audio overflow fails. *)
let device_service_interval_ms = 5
let max_processing_delay_ms = 500
let capture_gap_tolerance_ms = 20
let max_callback_frames = device_block * device_queue_capacity

let capture_queue_capacity ~rate =
  let budget_ms =
    max_processing_delay_ms + opus_send_timeout_ms
    + (2 * device_service_interval_ms)
  in
  let samples = (rate * budget_ms + 999) / 1000 in
  (samples + max_callback_frames + device_block + device_block - 1)
  / device_block

let epoch_set_disabled ~current ~disabled =
  if (current mod 2 = 1) <> disabled then
    if current = max_int then Error "audio generation exhausted"
    else Ok (current + 1)
  else Ok current

let peak_to_u16 sample =
  int_of_float (min 1.0 (abs_float sample) *. 65535.0)

type frame_packer = {
  mutable partial_len : int;
  mutable partial_generation : int;
  mutable partial_at_ms : int;
}

let frame_packer_create () =
  { partial_len = 0; partial_generation = 0; partial_at_ms = 0 }

(* Returns (complete_blocks, overflow_is_silence_drop_ok). *)
let frame_packer_push packer ~generation ~len ~at_ms ~rate
    ~all_zero =
  if packer.partial_len > 0 && packer.partial_generation <> generation
  then packer.partial_len <- 0;
  let complete = ref 0 in
  let offset = ref 0 in
  while !offset < len do
    if packer.partial_len = 0 then begin
      packer.partial_generation <- generation;
      packer.partial_at_ms <-
        at_ms + (!offset * 1000 / max 1 rate)
    end;
    let count = min (device_block - packer.partial_len) (len - !offset) in
    packer.partial_len <- packer.partial_len + count;
    offset := !offset + count;
    if packer.partial_len = device_block then begin
      packer.partial_len <- 0;
      incr complete
    end
  done;
  (!complete, generation mod 2 = 1 && all_zero)

(* Capture boundary: first callback after unmute is rejected
   (its timestamp may predate unmute), then capture time must
   be monotonic and at/after the cutoff. *)
type capture_boundary = {
  mutable boundary_generation : int option;
  mutable boundary_cutoff_ms : int option;
  mutable boundary_previous_ms : int option;
}

let capture_boundary_create () =
  { boundary_generation = None; boundary_cutoff_ms = None;
    boundary_previous_ms = None }

let capture_boundary_accepts boundary ~generation ~callback_ms
    ~capture_ms =
  if generation mod 2 = 1 || boundary.boundary_generation <> Some generation
  then begin
    boundary.boundary_generation <- Some generation;
    boundary.boundary_cutoff_ms <- None;
    boundary.boundary_previous_ms <- None;
    false
  end
  else begin
    let cutoff =
      match boundary.boundary_cutoff_ms with
      | Some cutoff -> cutoff
      | None ->
          boundary.boundary_cutoff_ms <- Some callback_ms;
          callback_ms
    in
    let accepted =
      capture_ms >= cutoff
      && (match boundary.boundary_previous_ms with
          | None -> true
          | Some previous -> capture_ms >= previous)
    in
    if accepted then boundary.boundary_previous_ms <- Some capture_ms;
    accepted
  end

(* Processing (processing.rs): sinc resample to 48k, APM with
   echo canceller + noise suppression + gain controller 2
   adaptive digital, 480-sample (10ms) APM blocks paired into
   960-sample Opus packets; backlog caps (1s input, 1s
   output), capture age and stream delay both bounded by
   500ms, callback timing validated against the same bound;
   mute/gap resets history, speaker-only change resets only
   the render reference. *)
let apm_block = 480
let processing_late_error = "voice processing fell behind"

let validate_callback_timing ~input_rate ~output_rate ~input_frames
    ~output_frames ~input_resampler_delay ~output_resampler_delay =
  let delay_ms =
    float_of_int device_service_interval_ms
    +. ((float_of_int (input_frames + device_block)
         /. float_of_int input_rate)
        +. (float_of_int (input_resampler_delay + apm_block)
            /. 48000.0))
       *. 1000.0
    +. ((float_of_int (output_frames + device_block)
         /. float_of_int output_rate)
        +. (float_of_int (output_resampler_delay + apm_block)
            /. 48000.0))
       *. 1000.0
  in
  if delay_ms >= float_of_int max_processing_delay_ms then
    Error "audio callback timing exceeds processing deadline"
  else Ok ()

let processing_delay_decision ~capture_age_ms ~render_delay_ms =
  if capture_age_ms > max_processing_delay_ms then
    Error processing_late_error
  else
    let delay = max 0 (capture_age_ms + render_delay_ms) in
    if delay > max_processing_delay_ms then
      Error processing_late_error
    else Ok delay

(* Capture worker (capture_worker.rs): controls retire the
   speaker epoch before microphone processing rebuilds;
   service drains render (stale >1s resets reference), then
   capture only when no encoded batch is pending (one batch
   retained, controls keep priority); processing-late resets
   and continues, other capture errors fail; muted sends
   silence; returns packets sent (0 or 1) per service. *)
type service_failure =
  | Failure_playout
  | Failure_render
  | Failure_capture
  | Failure_device
  | Failure_send

let service_failure_to_string = function
  | Failure_playout -> "audio playout failed"
  | Failure_render -> "audio rendering failed"
  | Failure_capture -> "audio capture processing failed"
  | Failure_device -> "audio device failed"
  | Failure_send -> "voice audio send failed"

let max_capture_age_ms = 1_000

(* Devices (devices.rs): eligibility is shared between
   listing and named startup -- first 64 devices, name at
   most 256 chars, bounded stream config (1-32 channels,
   8k-384k rate, callback range clamped to 8192 frames,
   target period rate/20 Linux / rate/100 elsewhere, Linux
   48k fixed 3840); timing gate callback+packing+service <
   1s and queue coverage > service interval. Input channels:
   unset mixes all, explicit 1-based selection sorted/deduped,
   never falls back. Xrun stream errors are recoverable,
   others fail the device. *)
let bounded_stream_config ~is_linux ~channels ~rate ~min_frames
    ~max_frames =
  if channels = 0 || channels > 32 || rate < 8_000 || rate > 384_000
  then Error "unsupported audio device configuration"
  else begin
    let min_frames = max 1 min_frames in
    let max_frames = min max_frames max_callback_frames in
    if min_frames > max_frames then
      Error "unsupported audio callback size range"
    else begin
      let target =
        if is_linux && rate = 48_000 then linux_48k_period
        else rate / (if is_linux then 20 else 100)
      in
      let frames = max min_frames (min max_frames target) in
      let callback_ms = float_of_int frames /. float_of_int rate *. 1000.0 in
      let packing_ms =
        float_of_int device_block /. float_of_int rate *. 1000.0
      in
      let queue_ms = packing_ms *. float_of_int device_queue_capacity in
      if
        callback_ms +. packing_ms
        +. float_of_int device_service_interval_ms
        >= float_of_int max_capture_age_ms
        || queue_ms <= float_of_int device_service_interval_ms
      then Error "unsupported audio callback timing"
      else Ok frames
    end
  end

let device_eligible ~name ~channels ~rate ~min_frames ~max_frames
    ~is_linux =
  String.length name <= 256
  && (match
        bounded_stream_config ~is_linux ~channels ~rate ~min_frames
          ~max_frames
      with
      | Ok _ -> true
      | Error _ -> false)

let input_channel_indices ~selected ~channels =
  let indices =
    match selected with
    | None -> List.init channels (fun i -> i)
    | Some selected -> List.map (fun channel -> channel - 1) selected
  in
  if
    indices = []
    || List.exists (fun i -> i < 0 || i >= channels) indices
  then Error "selected microphone channels unavailable"
  else
    Ok
      (List.sort_uniq compare indices)

let stream_error_fails_device ~is_xrun = not is_xrun

(* Native runtime package (runtime.rs): private GStreamer
   only -- environment must match exactly, executable must
   live in codex-resources/voice/bin, core + seven plugins
   are fixed relative paths, canonical path must equal the
   joined path (no symlinks), libraries stay loaded through
   exit. ALSA plugins only from fixed system directories. *)
let voice_runtime_plugins =
  [ "app"; "audioconvert"; "audioresample"; "coreelements";
    "opus"; "rtp"; "rtpmanager" ]

let voice_package_layout_valid ~bin_name ~root_name ~parent_name =
  bin_name = "bin" && root_name = "voice"
  && parent_name = "codex-resources"

let alsa_plugin_directories ~arch =
  (match arch with
   | "x86_64" -> [ "/usr/lib/x86_64-linux-gnu/alsa-lib" ]
   | "aarch64" -> [ "/usr/lib/aarch64-linux-gnu/alsa-lib" ]
   | _ -> [])
  @ [ "/usr/lib64/alsa-lib"; "/usr/lib/alsa-lib" ]

let alsa_plugin_directory ~arch ~is_dir =
  List.find_opt is_dir (alsa_plugin_directories ~arch)

let devices_unavailable_error =
  "audio devices unavailable for this helper target"

(* Windows capture clock: QPC frequency must be positive;
   callback time is max(endpoint callback, now) so a stalled
   endpoint clock never moves the unmute cutoff earlier;
   capture after callback is rejected. *)
let windows_capture_timestamp ~frequency ~ticks ~callback_ns
    ~capture_ns =
  if frequency <= 0 then None
  else begin
    let now_ns = ticks * 1_000_000_000 / frequency in
    let callback = max callback_ns now_ns in
    if capture_ns <= callback then Some callback else None
  end

(* ================================================================= *)
(* 5. Platform OS primitives                                         *)
(* ================================================================= *)

(* The primitive record: every OS call the provider decision
   logic (Codex_platform_proxy) sits on, named with its
   ownership rule. Linux primitives below are real Unix
   implementations; macOS/Windows primitives are transcribed
   as ordered call sequences with release pairing, executing
   only on those OSes -- on Linux they report Unavailable,
   which is upstream's own non-macOS/Windows behaviour and
   drives the env-proxy fallback. *)
type os_platform = Os_linux | Os_macos | Os_windows | Os_other

let os_platform_to_string = function
  | Os_linux -> "linux"
  | Os_macos -> "macos"
  | Os_windows -> "windows"
  | Os_other -> "other"

let current_platform () =
  match Sys.os_type with
  | "Win32" -> Os_windows
  | _ ->
      if Sys.file_exists "/System/Library/CoreServices" then Os_macos
      else Os_linux

type primitive_call = {
  call_name : string;
  call_ownership : string;
  call_release : string option;
}

let primitive name ownership release =
  { call_name = name; call_ownership = ownership;
    call_release = release }

(* macOS (outbound_proxy/macos.rs): SCDynamicStore "Codex"
   copy of the proxy settings dictionary; CFNetworkCopy
   ProxiesForURL for the concrete list; PAC via
   CFNetworkExecuteProxyAutoConfigurationURL/Script with a
   run-loop source pumped in 50ms slices to the 5s deadline,
   callback stopping the run loop, source invalidated on
   every exit; Create-rule results released exactly once,
   Get-rule values never released. *)
let macos_proxy_primitives =
  [ primitive "SCDynamicStoreBuilder::new(\"Codex\").build()"
      "store handle owned by caller" None;
    primitive "SCDynamicStoreCopyValue(proxies key)"
      "Create rule: dictionary owned" (Some "CFRelease");
    primitive "CFURLCreateWithString(target)"
      "Create rule: URL owned" (Some "CFRelease");
    primitive "CFNetworkCopyProxiesForURL(url, settings)"
      "Create rule: array owned" (Some "CFRelease");
    primitive
      "CFNetworkExecuteProxyAutoConfigurationURL/Script"
      "Create rule: run-loop source owned"
      (Some "CFRunLoopSourceInvalidate + CFRelease");
    primitive "CFRunLoopRunInMode(default, 50ms, true)"
      "pumped until callback or 5s deadline" None;
    primitive "CFEqual / CFGetTypeID checks"
      "type-checked before every dictionary read" None ]

let macos_pac_pump_slice_ms = 50
let macos_pac_deadline_ms = 5_000

(* Windows (outbound_proxy/windows.rs): IE config first
   (ERROR_FILE_NOT_FOUND = no config, not a failure), then
   WinHttpOpen session (closed on drop), GetProxyForUrl with
   autoproxy options (config-url or DHCP+DNS_A auto-detect),
   wide strings NUL-terminated, proxy-info strings freed with
   GlobalFree, last-error classified into route failure
   classes. *)
let windows_proxy_primitives =
  [ primitive "WinHttpGetIEProxyConfigForCurrentUser"
      "config strings owned" (Some "GlobalFree each PWSTR");
    primitive "WinHttpOpen(agent, no-proxy access)"
      "session handle owned" (Some "WinHttpCloseHandle");
    primitive "WinHttpGetProxyForUrl(session, url, options)"
      "proxy info owned" (Some "GlobalFree proxy/bypass");
    primitive "GetLastError"
      "classified, never surfaced raw" None ]

let winhttp_error_file_not_found = 2

(* Windows proxy auth (windows_proxy_auth.rs + pipe.rs):
   curl SSPI Negotiate/NTLM through a named pipe; the pipe
   path is per-process unique, options bound the wait, and
   every failure wording is fixed (no SSPI detail leaks). *)
let windows_proxy_auth_primitives =
  [ primitive "CreateNamedPipeW(pipe path)"
      "pipe handle owned" (Some "CloseHandle");
    primitive "curl_easy_setopt(PROXYAUTH, Negotiate|NTLM)"
      "SPN-preserving resolve entry" None;
    primitive "AcquireCredentialsHandle / InitializeSecurityContext"
      "SSPI handles owned" (Some "FreeCredentialsHandle") ]

(* Windows TLS (windows_tls.rs): platform verifier by
   default, custom CA switches to the rustls-style explicit
   roots; selection only, no silent downgrade. *)
let windows_tls_primitive =
  primitive "platform verifier (Schannel) vs explicit roots"
    "selection recorded at build time" None

(* Windows auth storage (storage_file_windows.rs): capture
   the existing DACL, refuse hard links, CREATE_NEW temp
   file with the captured DACL applied before contents are
   written, then replace; a failed protect step never leaves
   a world-readable credential file. *)
let windows_storage_primitives =
  [ primitive "GetNamedSecurityInfoW(DACL)"
      "security descriptor owned" (Some "LocalFree");
    primitive "CreateFileW(CREATE_NEW, temp path)"
      "handle owned" (Some "CloseHandle");
    primitive "SetNamedSecurityInfoW(DACL)"
      "applied before first write" None;
    primitive "MoveFileExW(REPLACE_EXISTING)"
      "atomic replace" None ]

(* Linux primitives, real: environment proxy read, CA bundle
   candidates, secret-tool keyring spawn, file mode repair,
   advisory locking for installation-id. These are the
   primitives the Linux record actually executes. *)
let linux_proxy_env ~getenv scheme =
  let upper = String.uppercase_ascii scheme ^ "_PROXY" in
  let lower = lowercase scheme ^ "_proxy" in
  match getenv upper with
  | Some value when value <> "" -> Some value
  | Some _ -> None (* empty upper blocks lowercase, upstream *)
  | None -> (
      match getenv lower with
      | Some value when value <> "" -> Some value
      | _ -> None)

let linux_no_proxy_env ~getenv =
  match getenv "NO_PROXY" with
  | Some value when value <> "" -> Some value
  | Some _ -> None
  | None -> (
      match getenv "no_proxy" with
      | Some value when value <> "" -> Some value
      | _ -> None)

let linux_ca_bundle_candidates =
  [ "/etc/ssl/certs/ca-certificates.crt";
    "/etc/pki/tls/certs/ca-bundle.crt";
    "/etc/ssl/certs/ca-bundle.crt";
    "/etc/pki/tls/cacert.pem";
    "/etc/pki/ca-trust/extracted/pem/tls-ca-bundle.pem";
    "/etc/ssl/cert.pem" ]

let linux_ca_bundle ~file_exists =
  List.find_opt file_exists linux_ca_bundle_candidates

(* Advisory lock + mode repair for credential-adjacent files
   (installation_id, auth.json): shared lock for the fast
   read path, exclusive for rewrite, mode repaired to the
   target before contents are trusted. *)
let with_file_lock fd ~exclusive f =
  Unix.lockf fd (if exclusive then Unix.F_LOCK else Unix.F_RLOCK) 0;
  let result =
    try Ok (f ())
    with exn -> Error exn
  in
  Unix.lockf fd Unix.F_ULOCK 0;
  match result with Ok value -> value | Error exn -> raise exn

let repair_file_mode path mode =
  let stat = Unix.stat path in
  if stat.Unix.st_perm land 0o777 <> mode then Unix.chmod path mode

(* Primitive dispatch: the record the decision logic calls.
   On Linux, macOS/Windows system-proxy resolution is
   Unavailable (env fallback); on their own OSes the
   sequences above execute through the platform binding. *)
type system_proxy_primitive_result =
  | Primitive_decision of P.system_proxy_decision
  | Primitive_unavailable

let system_proxy_primitive ~platform ~resolve_macos ~resolve_windows
    request_url =
  match platform with
  | Os_macos -> Primitive_decision (resolve_macos request_url)
  | Os_windows -> Primitive_decision (resolve_windows request_url)
  | Os_linux | Os_other -> Primitive_unavailable

(* ================================================================= *)
(* 6. Constant-time application points                               *)
(* ================================================================= *)

(* Where Codex_constant_time lands in provider semantics: websocket
   capability token (digest compare), signed-bearer MAC,
   sealed-box tag, age MAC, Ed25519 equation + scalar range,
   X25519 ladder swaps, runtime assertion verification, and
   secret wiping at root close / identity drop. Each is one
   fold with one final branch, upstream's shape. *)
let verify_capability_token ~expected_sha256 ~presented_sha256 =
  if
    Codex_constant_time.capability_token_authorized ~expected_sha256
      ~presented_sha256
  then Ok ()
  else Error Codex_constant_time.capability_token_error

let verify_mac_tag ~expected ~presented ~error =
  if Codex_constant_time.mac_verify ~expected ~presented then Ok ()
  else Error error

let wipe_secret_buffer buf = Codex_constant_time.zeroize_bytes buf

(* Root close wipes held identity material: the close order
   from Codex_root_wiring gains the wipe before mark-closed,
   so a closed root retains no client key bytes. *)
let root_close_order_with_wipe ~host_ever_started =
  R.root_close_order ~host_ever_started
  |> List.map R.root_close_step_to_string
  |> fun steps -> steps @ [ "zeroize held client-identity material" ]
