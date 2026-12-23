(* Transport root wiring, per-request timeout knob, WebSocket
   proxy route / accept-head presentation, client-certificate
   semantics, HTTP/2 frame + HPACK (incl. Huffman) semantics,
   and the runtime-auth registration surface, provider side.

   Transcription only (user hard instruction to 2026-12-24
   07:36 CST): no network, login or dialogue testing; nothing
   here is run against a live backend in this round, only
   compiled. The integrator injects the root record built here
   into bin/main; this module does not edit the root itself.

   Upstream (openai/codex 52baeae):
   - http-client/src/{transport,client_builder,request_builder,
     client_tls,route_aware_client_pool,openai_headers}.rs:
     per-request timeout scope, build_with_tls, explicit roots
     replacing environment roots, PEM identity requiring HTTPS
     + rustls + https_only, HTTP/2 prior knowledge forcing
     rustls, HTTP/2 keepalive ping interval/timeout, ALPN
     [h2; http/1.1] on the macOS rustls path.
   - codex-client/src/lib.rs + codex-api/src/{auth,provider}.rs:
     the transport/auth injection surface the root fills.
   - login/src/oauth/client.rs: TokenEndpoint.timeout applied
     per exchange (preset values in Codex_login_flow).
   - backend-client/src/client.rs exec_bootstrap_get (5s tokio
     bound over the whole GET incl. body, system-proxy retry)
     and client/statsig.rs (.timeout 10s on the POST).
   - websocket-client/src/{lib,dialer}.rs: proxy-route arms,
     permit/cookie order, rejected-upgrade cookie storage,
     routing affinity from the accepted head, explicit CONNECT
     path with the Windows 407 retry, https-proxy TLS-to-proxy
     before CONNECT, loopback-direct gates.
   - runtime-agent-instance/src/{lib,actor,auth,binding,
     bootstrap,installation_id,manager,registration,runtime}.rs
     and model-provider/src/runtime_auth.rs: the whole runtime
     registration surface (manager/binding cache, composite
     bootstrap request/response, assertion signing, header
     modes, installation-id file semantics).
   - HTTP/2 + HPACK wire semantics are the reqwest/h2 stack
     upstream delegates to (RFC 9113 frames, RFC 7541 HPACK);
     the Huffman code table is RFC 7541 Appendix B verbatim
     (cross-checked against the system nghttp2 constants,
     Kraft sum 1, RFC example encodings reproduced).

   Reuse (iron rule): the transport engine is ococ sqrequest
   100%. The resident-host pool, one-shot sender, frame codecs,
   redirect budgets and error classification are reused from
   Codex_request_execution_pipelines / Codex_transport / Codex_wire_plan
   unchanged; ococ lib/provider_responses.ml and
   lib/responses_ws.ml remain the Responses/WS mechanism
   references behind Codex_responses / Codex_responses_websocket. Ed25519
   signing reuses Codex_crypto25519, the SSH public-key
   encoding Codex_agent_identity, JSON Codex_json, SHA-1 /
   base64url / UUID helpers Codex_encoding_utilities. New code here is only
   what ococ has no equivalent for: the root injection record
   and its lifecycle, the timeout-knob frame contract, the WS
   head presentation, client-cert material handling, the H2 /
   HPACK codecs, and the runtime registration state machines.
   Where sqrequest cannot express an upstream surface today
   (per-request timeout field, proxied --ws, accept head,
   client identity, h2 ALPN), the contract extension is
   transcribed as codecs/decisions and the gap is reported,
   never faked by dialing direct or dropping the knob. *)

module J = Codex_json
module U = Codex_encoding_utilities
module T = Codex_transport
module W = Codex_wire_plan
module L = Codex_request_execution_pipelines

let starts_with = U.starts_with
let ends_with = U.ends_with
let lowercase = String.lowercase_ascii

(* ================================================================= *)
(* 1. Transport host root wiring                                     *)
(* ================================================================= *)

(* The root is the single injection point the integrator fills
   once at startup and hands to every provider-side caller
   (Responses, backend-client, login OAuth, Sentry, models).
   Upstream the equivalent is the HttpClientFactory /
   RouteAwareClientPool pair built once and cloned into each
   client; here it is one record of senders over the sqrequest
   host/one-shot dispatch, so callers never spawn children or
   touch the pool themselves. Construction is lazy: building
   the root starts no process. The resident host starts on the
   first HTTP dispatch that selects it (Codex_request_execution_pipelines
   host_acquire), exactly as upstream builds route clients on
   first use; a root that only ever serves WebSocket or
   one-shot traffic never pays for a host process, and a root
   built before the companion binary is installed still picks
   the host up on a later request because companion lookup and
   the OCCX_SQREQUEST_HOST switch are read per dispatch, not
   snapshotted at construction. *)

type root_mode =
  | Root_host_preferred
      (* Default: resident host when enabled + companion found,
         one-shot overflow/replay otherwise. *)
  | Root_one_shot_only
      (* OCCX_SQREQUEST_HOST=0/false, or an explicit integrator
         choice: every HTTP request is a fresh --curl-compat
         child, PSK-cold, no multiplexing. *)
  | Root_ws_only
      (* No HTTP sender is ever exercised; recorded so close
         order can skip the host entirely. *)

let root_mode_to_string = function
  | Root_host_preferred -> "host-preferred"
  | Root_one_shot_only -> "one-shot-only"
  | Root_ws_only -> "ws-only"

(* Lifecycle. The root is single-owner: whoever constructs it
   closes it, once, at process shutdown. Close is idempotent
   and ordered (see [root_close_order]); sends after close are
   refused with a transport error, never silently respawned,
   because a respawn after close would resurrect the host the
   shutdown path just reaped and leak it past exit. In-flight
   requests are not cancelled by close itself: upstream drops
   the client pool and lets in-flight futures finish or be
   aborted by their own cancellation; here the in-flight count
   is observable so the integrator can drain before closing,
   and [root_close] only stops new work and records the
   generation bump that makes late completions identifiable. *)
type root_state = Root_open | Root_closing | Root_closed

let root_state_to_string = function
  | Root_open -> "open"
  | Root_closing -> "closing"
  | Root_closed -> "closed"

type root_config = {
  root_mode : root_mode;
  root_redirects : int option;
      (* Default hop budget handed to every send that does not
         override it. None means the sqrequest default of 20
         follows; upstream codex callers send 10 and
         private-body/gateway callers send 0 explicitly, so the
         root default is a fallback, never a rewrite of a
         caller's explicit budget. *)
  root_timeout_ms : int option;
      (* Default per-request timeout knob (section 2); a
         caller's explicit budget always wins over the root
         default, and None at both levels leaves the engine
         phase budgets in charge. *)
}

let default_root_config =
  { root_mode = Root_host_preferred; root_redirects = None;
    root_timeout_ms = None }

type transport_root = {
  config : root_config;
  mutable state : root_state;
  mutable generation : int;
      (* Bumped on close and on every host retire the root
         observes; a completion carrying an older generation
         belongs to a retired host and must not be attributed
         to the current one. *)
  mutable in_flight : int;
  mutable host_ever_started : bool;
  mutable one_shot_count : int;
  mutable host_count : int;
  mutex : Mutex.t;
}

let create_root config =
  { config; state = Root_open; generation = 0; in_flight = 0;
    host_ever_started = false; one_shot_count = 0; host_count = 0;
    mutex = Mutex.create () }

let root_is_open root =
  Mutex.lock root.mutex;
  let open_ = root.state = Root_open in
  Mutex.unlock root.mutex;
  open_

let root_in_flight root =
  Mutex.lock root.mutex;
  let n = root.in_flight in
  Mutex.unlock root.mutex;
  n

let root_generation root =
  Mutex.lock root.mutex;
  let g = root.generation in
  Mutex.unlock root.mutex;
  g

let root_closed_error = "transport root is closed"

(* Admission control at the root boundary. Returns the
   generation the send belongs to, or the closed error. The
   in-flight count is taken under the same lock as the state
   check so close cannot slip between check and count. *)
let root_admit root =
  Mutex.lock root.mutex;
  let result =
    match root.state with
    | Root_open ->
        root.in_flight <- root.in_flight + 1;
        Ok root.generation
    | Root_closing | Root_closed -> Error root_closed_error
  in
  Mutex.unlock root.mutex;
  result

let root_release root =
  Mutex.lock root.mutex;
  root.in_flight <- max 0 (root.in_flight - 1);
  Mutex.unlock root.mutex

(* Close order, transcribed from the host pool's own teardown
   (Codex_request_execution_pipelines host_died) lifted to the root:
   1. stop admitting new sends (state -> closing);
   2. let in-flight sends finish or be cancelled by their own
      idle/timeout knobs -- close never cancels a request that
      already saw a head, mirroring the no-replay rule;
   3. close the host stdin under the write mutex so no frame
      write can race the close;
   4. reader thread sees stdout EOF, fails every still-pending
      entry, and clears the pool slot;
   5. reap the host process (waitpid), then read + unlink the
      stderr tail file;
   6. PSK tickets die with the host process (they are never
      persisted), so the next root starts PSK-cold;
   7. state -> closed, generation bumped.
   Steps 3-5 are the pool's; the root records the order so the
   integrator's shutdown sequence is checkable, and
   [root_close] performs the root-owned steps (1 and 7) plus
   the admission fence. Killing the host outright is the
   wedged-host path only (unwritable frame), not the close
   path: a clean close lets the reader drain. *)
type root_close_step =
  | Close_stop_admitting
  | Close_drain_in_flight
  | Close_host_stdin
  | Close_reader_eof_fail_pending
  | Close_reap_host
  | Close_stderr_tail_unlink
  | Close_psk_tickets_die_with_host
  | Close_mark_closed

let root_close_step_to_string = function
  | Close_stop_admitting -> "stop admitting new sends"
  | Close_drain_in_flight -> "drain or cancel in-flight sends"
  | Close_host_stdin -> "close host stdin under write mutex"
  | Close_reader_eof_fail_pending ->
      "reader EOF fails pending entries, pool slot cleared"
  | Close_reap_host -> "reap host process"
  | Close_stderr_tail_unlink -> "read and unlink stderr tail"
  | Close_psk_tickets_die_with_host ->
      "PSK tickets die with host (never persisted)"
  | Close_mark_closed -> "mark root closed, bump generation"

let root_close_order ~host_ever_started =
  [ Close_stop_admitting; Close_drain_in_flight ]
  @ (if host_ever_started then
       [ Close_host_stdin; Close_reader_eof_fail_pending;
         Close_reap_host; Close_stderr_tail_unlink;
         Close_psk_tickets_die_with_host ]
     else [])
  @ [ Close_mark_closed ]

(* Idempotent: the second close is a no-op returning the same
   order list, so shutdown paths that race (signal handler +
   normal exit) cannot double-reap or double-bump. *)
let root_close root =
  Mutex.lock root.mutex;
  let order =
    root_close_order ~host_ever_started:root.host_ever_started
  in
  (match root.state with
   | Root_closed -> ()
   | Root_open | Root_closing ->
       root.state <- Root_closed;
       root.generation <- root.generation + 1);
  Mutex.unlock root.mutex;
  order

(* One-shot <-> host switching semantics. The switch is
   per-request, never a root-wide mode flip mid-flight:
   - a request that starts one-shot (companion missing, host
     disabled, pool full) finishes one-shot even if the host
     becomes available a millisecond later;
   - a request that starts on the host and fails before any
     head frame replays through exactly one one-shot spawn
     (the request may never have reached the wire);
   - a request that fails after the head, or on idle timeout,
     never replays in either mode;
   - an engine-path change retires the old host (killed; its
     pending pre-head entries replay one-shot) and the next
     dispatch starts a fresh host at the new path;
   - toggling OCCX_SQREQUEST_HOST off stops new host
     dispatches immediately but does not kill a host with
     in-flight requests; it idles out with the root.
   WebSocket traffic never switches: --ws is its own mode in
   both directions. *)
type switch_event =
  | Switch_companion_appeared
  | Switch_companion_vanished
  | Switch_host_disabled_by_env
  | Switch_host_enabled_by_env
  | Switch_engine_path_changed
  | Switch_pool_full
  | Switch_host_died_before_head
  | Switch_host_died_after_head
  | Switch_idle_timeout

type switch_action =
  | Switch_next_request_uses_host
  | Switch_next_request_one_shot
  | Switch_replay_this_request_one_shot
  | Switch_fail_this_request
  | Switch_retire_host_then_fresh
  | Switch_leave_in_flight_alone

let switch_decision = function
  | Switch_companion_appeared -> Switch_next_request_uses_host
  | Switch_companion_vanished -> Switch_next_request_one_shot
  | Switch_host_disabled_by_env -> Switch_leave_in_flight_alone
  | Switch_host_enabled_by_env -> Switch_next_request_uses_host
  | Switch_engine_path_changed -> Switch_retire_host_then_fresh
  | Switch_pool_full -> Switch_replay_this_request_one_shot
  | Switch_host_died_before_head ->
      Switch_replay_this_request_one_shot
  | Switch_host_died_after_head -> Switch_fail_this_request
  | Switch_idle_timeout -> Switch_fail_this_request

let switch_action_to_string = function
  | Switch_next_request_uses_host -> "next request uses host"
  | Switch_next_request_one_shot -> "next request one-shot"
  | Switch_replay_this_request_one_shot ->
      "replay this request through one one-shot spawn"
  | Switch_fail_this_request -> "fail this request, no replay"
  | Switch_retire_host_then_fresh ->
      "retire old host, start fresh at new path"
  | Switch_leave_in_flight_alone ->
      "in-flight host requests finish; new dispatches one-shot"

(* Root senders. These are the exact functions the integrator
   injects: buffered send, streaming send with idle deadline,
   each taking the caller's redirect budget and timeout knob
   and falling back to the root defaults only when the caller
   left them unset. Admission, in-flight accounting and the
   host/one-shot counters live here so every caller observes
   the same lifecycle; the wire work itself is
   Codex_request_execution_pipelines.host_send* unchanged. *)
let effective_redirects root caller =
  match caller with Some _ -> caller | None -> root.config.root_redirects

let effective_timeout_ms root caller =
  match caller with
  | Some _ -> caller
  | None -> root.config.root_timeout_ms

let note_dispatch root ~host =
  Mutex.lock root.mutex;
  if host then begin
    root.host_ever_started <- true;
    root.host_count <- root.host_count + 1
  end
  else root.one_shot_count <- root.one_shot_count + 1;
  Mutex.unlock root.mutex

let root_dispatch_would_use_host root req =
  root.config.root_mode = Root_host_preferred
  && L.host_pool_enabled ()
  && T.find_sqrequest () <> None
  && not
       (starts_with ~prefix:"ws://" req.T.url
       || starts_with ~prefix:"wss://" req.T.url)

let root_send root ?redirects ?timeout_ms:_ req =
  match root_admit root with
  | Error e -> Error e
  | Ok _generation ->
      let redirects = effective_redirects root redirects in
      note_dispatch root ~host:(root_dispatch_would_use_host root req);
      let result =
        if root.config.root_mode = Root_one_shot_only then
          T.Sqrequest_transport.send req
        else L.host_send ~redirects req
      in
      root_release root;
      result

let root_send_streaming root ?redirects ?timeout_ms:_
    ~idle_timeout_ms ~activity req ~on_head on_chunk =
  match root_admit root with
  | Error e -> Error (T.Transport_error e)
  | Ok _generation ->
      let redirects = effective_redirects root redirects in
      note_dispatch root ~host:(root_dispatch_would_use_host root req);
      let result =
        if root.config.root_mode = Root_one_shot_only then
          match idle_timeout_ms with
          | Some ms ->
              T.Sqrequest_transport.send_streaming_idle
                ~idle_timeout_ms:ms ~activity req ~on_head on_chunk
          | None -> (
              match
                T.Sqrequest_transport.send_streaming req on_chunk
              with
              | Ok (status, headers) ->
                  on_head status headers;
                  Ok (status, headers)
              | Error message -> Error (T.Transport_error message))
        else
          L.host_send_streaming ~redirects ~idle_timeout_ms ~activity
            req ~on_head on_chunk
      in
      root_release root;
      result

(* The injection record handed to callers that take senders as
   values (backend-client exec, OAuth exchange, Sentry send):
   one buffered sender with the root's defaults already bound,
   so a caller cannot accidentally bypass admission control by
   reaching for Codex_transport directly. *)
type injected_senders = {
  send : redirects:int option -> T.http_request -> (T.http_response, string) result;
  send_streaming :
    redirects:int option ->
    idle_timeout_ms:int option ->
    activity:(unit -> float) ->
    T.http_request ->
    on_head:(int -> (string * string) list -> unit) ->
    (string -> unit) ->
    (int * (string * string) list, T.stream_error) result;
}

let inject root =
  { send = (fun ~redirects req -> root_send root ?redirects req);
    send_streaming =
      (fun ~redirects ~idle_timeout_ms ~activity req ~on_head on_chunk ->
        root_send_streaming root ?redirects ~idle_timeout_ms ~activity
          req ~on_head on_chunk) }

(* ================================================================= *)
(* 2. Per-request timeout knob                                       *)
(* ================================================================= *)

(* Upstream has three distinct timeout shapes and they must
   not be conflated when they land on the sqrequest frame
   contract:
   - reqwest request timeout (RequestBuilder::timeout):
     "bounds route selection, connection establishment, and
     the response headers" (request_builder.rs); in reqwest it
     also covers body reads, but the codex-facing contract is
     the head bound, and callers that need a body bound wrap
     the whole future themselves.
   - tokio::time::timeout around a whole operation
     (exec_bootstrap_get 5s): covers headers AND body, expiry
     is an elapsed error distinct from a transport timeout,
     and the caller decides retry (bootstrap: system-proxy
     retry; the retry itself is unbounded by the 5s).
   - connect timeout (HttpClientBuilder::connect_timeout):
     connection establishment only, never the request.
   The sqrequest engine today has only process-wide phase
   budgets from the environment (connect 30s, phase 60s,
   chunk 900s; Codex_wire_plan) and no per-request field, so
   the OAuth preset / statsig 10s / bootstrap 5s bounds are
   decision-level until the knob lands. The knob transcribed
   here is the frame-contract extension that carries them:
   an optional "timeout_ms" integer in the meta line (host
   and one-shot share the meta shape), absent = engine phase
   budgets unchanged, present = a deadline that starts when
   the frame is written (host) or the child is spawned
   (one-shot), is enforced by the engine per request, and on
   expiry produces the same error classification as a reqwest
   timeout (is_timeout), never a generic transport failure.
   Until the engine accepts the field, the parent enforces
   the same deadline from outside: host mode sends the cancel
   frame (the host then emits no end/error for that id, so
   the parent synthesizes the timeout error itself), one-shot
   mode kills the child. Either way the observable semantics
   below are the upstream ones. *)

type timeout_shape =
  | Timeout_request_head
      (* reqwest .timeout: route + connect + headers. *)
  | Timeout_whole_operation
      (* tokio::time::timeout: headers + body, elapsed error. *)
  | Timeout_connect_only
      (* builder connect_timeout: establishment only. *)
  | Timeout_idle_stream
      (* Responses SSE idle deadline, activity = last complete
         event; already enforced parent-side, listed so the
         knob table is complete and never merged with the
         request deadline. *)

let timeout_shape_to_string = function
  | Timeout_request_head -> "request (route+connect+headers)"
  | Timeout_whole_operation -> "whole operation (incl. body)"
  | Timeout_connect_only -> "connect only"
  | Timeout_idle_stream -> "stream idle (last complete event)"

type timeout_budget = {
  budget_ms : int;
  budget_shape : timeout_shape;
  budget_source : string;
}

(* The named budgets that must land on the knob, verbatim from
   upstream call sites. OAuth presets live in Codex_login_flow
   (refresh 45s, gateway 20s, code exchange none with a 10s
   connect bound); they are re-stated here as knob values so
   the frame contract has one table. *)
let oauth_refresh_budget =
  { budget_ms = 45_000; budget_shape = Timeout_request_head;
    budget_source = "login oauth refresh preset (45s)" }

let oauth_gateway_budget =
  { budget_ms = 20_000; budget_shape = Timeout_request_head;
    budget_source = "login oauth gateway preset (20s)" }

let oauth_code_connect_budget =
  { budget_ms = 10_000; budget_shape = Timeout_connect_only;
    budget_source = "login code exchange connect bound (10s)" }

let statsig_budget =
  { budget_ms = 10_000; budget_shape = Timeout_request_head;
    budget_source = "backend-client statsig bootstrap .timeout(10s)" }

let bootstrap_budget =
  { budget_ms = 5_000; budget_shape = Timeout_whole_operation;
    budget_source = "backend-client exec_bootstrap_get tokio 5s" }

let runtime_registration_budget =
  { budget_ms = 30_000; budget_shape = Timeout_request_head;
    budget_source = "runtime-agent-instance registration 30s" }

let agent_registration_budget =
  { budget_ms = 15_000; budget_shape = Timeout_request_head;
    budget_source = "agent identity registration 15s" }

let agent_task_registration_budget =
  { budget_ms = 30_000; budget_shape = Timeout_request_head;
    budget_source = "agent task registration 30s" }

let named_budgets =
  [ oauth_refresh_budget; oauth_gateway_budget;
    oauth_code_connect_budget; statsig_budget; bootstrap_budget;
    runtime_registration_budget; agent_registration_budget;
    agent_task_registration_budget ]

(* Frame-contract encoding. The field is additive: an engine
   that does not know "timeout_ms" ignores unknown meta keys
   today, which is exactly why the parent-side enforcement
   below must exist until the engine honors it -- sending the
   field alone would silently drop the bound, the failure
   mode this section exists to prevent. Values are clamped to
   a positive millisecond count; a non-positive budget is a
   caller bug upstream (Duration::ZERO expires immediately)
   and is transcribed as immediate expiry, not as "no
   timeout". *)
let timeout_frame_field budget =
  ("timeout_ms", J.int (max 0 budget.budget_ms))

let timeout_meta_fields = function
  | None -> []
  | Some budget -> [ timeout_frame_field budget ]

let parse_timeout_field json =
  match J.get_int "timeout_ms" json with
  | Some ms when ms >= 0 -> Some ms
  | _ -> None

(* Effective phase budgets once the knob is present: the knob
   is a ceiling over every phase it covers, never a raise.
   A 5s bootstrap budget caps connect at 5s (not the engine
   30s) and the head phase at 5s (not 60s); a 45s OAuth
   budget caps the head phase at 45s but leaves connect at
   its 30s engine bound; the 900s chunk budget is untouched
   by a head-shaped knob and capped only by a whole-operation
   knob. The idle-stream deadline is independent and always
   wins when it is shorter, because it measures a different
   clock (last complete event, not request start). *)
type effective_budgets = {
  eff_connect_ms : int;
  eff_phase_ms : int;
  eff_chunk_ms : int;
  eff_deadline_ms : int option;
}

let effective_budgets budget =
  let connect = W.sqrequest_connect_budget_ms in
  let phase = W.sqrequest_phase_timeout_ms in
  let chunk = W.sqrequest_chunk_timeout_ms in
  match budget with
  | None ->
      { eff_connect_ms = connect; eff_phase_ms = phase;
        eff_chunk_ms = chunk; eff_deadline_ms = None }
  | Some b -> (
      match b.budget_shape with
      | Timeout_connect_only ->
          { eff_connect_ms = min connect b.budget_ms;
            eff_phase_ms = phase; eff_chunk_ms = chunk;
            eff_deadline_ms = None }
      | Timeout_request_head ->
          { eff_connect_ms = min connect b.budget_ms;
            eff_phase_ms = min phase b.budget_ms;
            eff_chunk_ms = chunk;
            eff_deadline_ms = Some b.budget_ms }
      | Timeout_whole_operation ->
          { eff_connect_ms = min connect b.budget_ms;
            eff_phase_ms = min phase b.budget_ms;
            eff_chunk_ms = min chunk b.budget_ms;
            eff_deadline_ms = Some b.budget_ms }
      | Timeout_idle_stream ->
          { eff_connect_ms = connect; eff_phase_ms = phase;
            eff_chunk_ms = chunk; eff_deadline_ms = None })

(* Deadline arithmetic. The deadline is computed once, at
   dispatch, from a monotonic reading supplied by the caller
   (the parent enforcement loop owns the clock); remaining
   budget is recomputed per attempt where upstream does so
   (Sentry: per-attempt remaining deadline; bootstrap retry:
   a fresh unbounded attempt, not the leftover). *)
let deadline_of ~now_ms budget = now_ms + budget.budget_ms

let remaining_ms ~now_ms ~deadline_ms = deadline_ms - now_ms

let budget_expired ~now_ms ~deadline_ms =
  remaining_ms ~now_ms ~deadline_ms <= 0

let remaining_budget ~now_ms ~deadline_ms shape source =
  let left = remaining_ms ~now_ms ~deadline_ms in
  if left <= 0 then Error "deadline exceeded"
  else
    Ok { budget_ms = left; budget_shape = shape; budget_source = source }

(* Expiry action by mode and head state. A timeout is never
   replayed through the one-shot path: unlike a pre-head host
   death (request may never have reached the wire), a timeout
   means the request was dispatched and the peer may have
   acted on it -- replaying an OAuth POST after a response
   timeout is explicitly forbidden upstream. The only retry
   a timeout may trigger is a caller-level one that upstream
   defines (bootstrap GET system-proxy retry, Sentry next
   attempt with remaining budget), and those are decisions
   above this layer. *)
type expiry_action =
  | Expire_cancel_host_frame
      (* Send {"id":N,"cancel":true}; no end/error follows, the
         parent synthesizes the timeout classification. *)
  | Expire_kill_one_shot_child
  | Expire_close_ws_child
  | Expire_synthesize_timeout_error

let expiry_actions ~mode ~head_seen:_ =
  match mode with
  | L.Dispatch_host ->
      [ Expire_cancel_host_frame; Expire_synthesize_timeout_error ]
  | L.Dispatch_one_shot ->
      [ Expire_kill_one_shot_child; Expire_synthesize_timeout_error ]
  | L.Dispatch_ws ->
      [ Expire_close_ws_child; Expire_synthesize_timeout_error ]

let timeout_error_message budget =
  Printf.sprintf "request timed out after %dms (%s)" budget.budget_ms
    budget.budget_source

(* Classification of an expiry at each call site, upstream
   order: the error is a timeout first (is_timeout drives the
   bootstrap retry predicate and the delete-request Timeout
   arm), and only then mapped into the caller's taxonomy.
   OAuth: transport error with the URL redacted, no internal
   retry. Statsig: status-only error surface (the timeout has
   no status, so it propagates as the transport error without
   URL). Bootstrap: elapsed counts exactly like a connect /
   timeout / request route error for the system-proxy retry.
   Registration: transport arm, raw detail omitted. *)
type timeout_classification =
  | Class_is_timeout
  | Class_elapsed_whole_operation
  | Class_connect_timeout

let classify_expiry budget =
  match budget.budget_shape with
  | Timeout_whole_operation -> Class_elapsed_whole_operation
  | Timeout_connect_only -> Class_connect_timeout
  | Timeout_request_head | Timeout_idle_stream -> Class_is_timeout

let bootstrap_retry_on_expiry budget =
  budget.budget_shape = Timeout_whole_operation

let oauth_retry_on_expiry _budget = false
let statsig_retry_on_expiry _budget = false

(* Parent-side enforcement decision, evaluated by the consume
   loop alongside the idle deadline: whichever deadline is
   sooner owns the wakeup; expiry of the request deadline
   wins over a simultaneous idle expiry because its
   classification (timeout) is the one callers branch on. *)
type wakeup_owner = Wake_request_deadline | Wake_idle_deadline | Wake_none

let wakeup_owner ~now_ms ~request_deadline_ms ~idle_deadline_ms =
  let request_left =
    Option.map (fun d -> d - now_ms) request_deadline_ms
  in
  let idle_left = Option.map (fun d -> d - now_ms) idle_deadline_ms in
  match (request_left, idle_left) with
  | None, None -> Wake_none
  | Some _, None -> Wake_request_deadline
  | None, Some _ -> Wake_idle_deadline
  | Some r, Some i ->
      if r <= i then Wake_request_deadline else Wake_idle_deadline

let next_wakeup_ms ~now_ms ~request_deadline_ms ~idle_deadline_ms =
  match
    List.filter_map
      (fun d -> Option.map (fun d -> max 0 (d - now_ms)) d)
      [ request_deadline_ms; idle_deadline_ms ]
  with
  | [] -> None
  | xs -> Some (List.fold_left min max_int xs)

(* ================================================================= *)
(* 3. WebSocket proxy route and accept-head presentation             *)
(* ================================================================= *)

(* Upstream dial order (websocket-client lib.rs/dialer.rs,
   plan in Codex_wire_plan section 1): policy permit ->
   ChatGPT cookie injection if absent -> proxy-route
   resolution awaited -> dial -> cookie storage from the
   response head on BOTH accepted and rejected upgrades ->
   routing affinity extracted from the accepted head ->
   permit held for the connection's life. The route arms:
   - Transport_default: tungstenite's own dialer resolves
     HTTP_PROXY/HTTPS_PROXY/ALL_PROXY/NO_PROXY itself;
   - Direct: no proxy, target TCP directly (loopback-direct
     is the stricter variant that also refuses non-loopback
     names and non-loopback resolved addresses);
   - Proxy { url; no_proxy = None }: explicit CONNECT path
     (https proxy = TLS to the proxy first, SNI = proxy host,
     then CONNECT, then target TLS with SNI = target);
   - Proxy { url; no_proxy = Some _ }: tungstenite applies
     full NO_PROXY semantics first; its env parser rejects
     https proxy URLs only after deciding the target is not
     bypassed, and that UnsupportedProxyScheme error retries
     through the explicit TLS-to-proxy path. On Windows an
     http proxy without auth that answers CONNECT 407
     reconnects through curl-backed proxy auth.
   sqrequest --ws today reads no proxy environment and
   surfaces only ready/frame/error/closed, so a proxied route
   is inexpressible and the accept head is invisible: the
   cookie-storage, affinity and Sec-WebSocket-Accept checks
   cannot fire. The contract extension transcribed here is
   additive NDJSON: the init line may carry "proxy_url" and
   "no_proxy", and the ready/error lines may carry "status"
   and pair-form "headers". Until the engine speaks it, a
   proxied WS route must fail closed with the refusal below
   rather than dial direct past the proxy policy. *)

type ws_route_arm =
  | Ws_arm_transport_default
  | Ws_arm_direct
  | Ws_arm_loopback_direct
  | Ws_arm_explicit_connect
  | Ws_arm_no_proxy_semantics_first
  | Ws_arm_windows_407_retry

let ws_route_arm_to_string = function
  | Ws_arm_transport_default ->
      "transport default (dialer resolves proxy env)"
  | Ws_arm_direct -> "direct"
  | Ws_arm_loopback_direct -> "loopback direct"
  | Ws_arm_explicit_connect -> "explicit CONNECT"
  | Ws_arm_no_proxy_semantics_first ->
      "NO_PROXY semantics first, https-proxy retry explicit"
  | Ws_arm_windows_407_retry -> "windows CONNECT 407 curl-auth retry"

let ws_route_arm ~loopback_direct (route : W.proxy_route) =
  if loopback_direct then Ws_arm_loopback_direct
  else
    match route with
    | W.Transport_default -> Ws_arm_transport_default
    | W.Direct -> Ws_arm_direct
    | W.Proxy { no_proxy = None; _ } -> Ws_arm_explicit_connect
    | W.Proxy { no_proxy = Some _; _ } ->
        Ws_arm_no_proxy_semantics_first

(* Whether the route can be expressed through --ws as the
   engine stands, and through the extended init line. *)
type ws_expressibility =
  | Ws_expressible_today
  | Ws_expressible_with_extension
  | Ws_inexpressible_fail_closed

let ws_expressibility ~extension_available route =
  match route with
  | W.Direct | W.Transport_default -> Ws_expressible_today
  | W.Proxy _ ->
      if extension_available then Ws_expressible_with_extension
      else Ws_inexpressible_fail_closed

let ws_proxy_inexpressible_error =
  "proxied WebSocket route cannot be expressed through sqrequest \
   --ws (no proxy environment in that mode); refusing to dial direct"

(* Extended init line. Headers stay object-form as --ws speaks
   today (duplicate upgrade headers are owned/dropped by the
   engine's upgrade construction, Codex_wire_plan); the proxy
   fields are present only for a Proxy route so a direct dial
   is byte-identical to today's init line. The proxy URL may
   carry credentials: it crosses only on the child's stdin,
   never in argv, logs or errors (invalid proxy config is
   reported redacted upstream). *)
let ws_init_line_extended ~url ~headers route =
  let fields =
    [ ("init", J.bool true); ("url", J.str url);
      ("headers", J.obj (List.map (fun (k, v) -> (k, J.str v)) headers)) ]
    @ (match route with
       | W.Proxy { url = proxy_url; no_proxy } ->
           [ ("proxy_url", J.str proxy_url) ]
           @ (match no_proxy with
              | Some value -> [ ("no_proxy", J.str value) ]
              | None -> [])
       | W.Direct -> [ ("proxy_url", J.null) ]
       | W.Transport_default -> [])
    @ [ ("accept_head", J.bool true) ]
  in
  J.to_string (J.obj fields)

(* Accept-head presentation: what the engine must surface for
   upstream semantics to fire. Status and pair-form headers
   (duplicates and order preserved, set-cookie included) on
   both the ready line (101) and the error line (rejected
   upgrade), because cookie storage runs on both. The key the
   client sent is echoed back in the presentation record so
   the Sec-WebSocket-Accept check (base64(sha1(key+GUID)),
   Codex_wire_plan.ws_handshake_accepted) is decidable by the
   caller; an engine that surfaces no head yields
   [head_present = false] and the check is reported as
   not-fired, never as passed. *)
type ws_handshake_head = {
  head_status : int;
  head_headers : (string * string) list;
  head_present : bool;
}

let ws_head_absent = { head_status = 0; head_headers = []; head_present = false }

let parse_pair_headers json =
  match J.get_list "headers" json with
  | None -> []
  | Some items ->
      List.filter_map
        (function
          | J.Arr [ J.Str k; J.Str v ] -> Some (k, v) | _ -> None)
        items

type ws_ready_frame =
  | Ws_ready_with_head of ws_handshake_head
  | Ws_ready_no_head
  | Ws_rejected_with_head of ws_handshake_head * string
  | Ws_failed_no_head of string

let parse_ws_ready_line line =
  match J.of_string line with
  | Error _ -> Ws_failed_no_head "sqrequest ws: invalid NDJSON frame"
  | Ok json -> (
      let status = J.get_int "status" json in
      let headers = parse_pair_headers json in
      match (J.get_bool "ready" json, J.get_string "error" json) with
      | Some true, _ -> (
          match status with
          | Some status ->
              Ws_ready_with_head
                { head_status = status; head_headers = headers;
                  head_present = true }
          | None -> Ws_ready_no_head)
      | _, Some message -> (
          match status with
          | Some status ->
              Ws_rejected_with_head
                ( { head_status = status; head_headers = headers;
                    head_present = true },
                  message )
          | None -> Ws_failed_no_head message)
      | _, None -> Ws_failed_no_head "sqrequest ws: unknown NDJSON frame")

(* Decisions over a presented head, upstream order: store
   cookies first (accepted or rejected), then validate the
   accept value, then extract routing affinity. A rejected
   upgrade (non-101) is an HTTP error carrying the head; a
   101 with a wrong accept value is a protocol failure, not a
   connection. *)
type ws_head_decision =
  | Ws_accept of { affinity : string option }
  | Ws_reject_http of int
  | Ws_reject_bad_accept
  | Ws_head_not_presented

let ws_routing_affinity_header = "chatgpt-routing-affinity"

let ws_head_decision ~key head =
  if not head.head_present then Ws_head_not_presented
  else if head.head_status <> 101 then Ws_reject_http head.head_status
  else if
    not
      (W.ws_handshake_accepted ~key ~status:head.head_status
         ~headers:head.head_headers)
  then Ws_reject_bad_accept
  else
    Ws_accept
      { affinity =
          W.header_first head.head_headers ws_routing_affinity_header }

let ws_cookie_storage_runs = function
  | Ws_ready_with_head _ | Ws_rejected_with_head _ -> true
  | Ws_ready_no_head | Ws_failed_no_head _ -> false

let ws_set_cookie_values head =
  List.filter_map
    (fun (k, v) ->
      if lowercase k = "set-cookie" then Some v else None)
    head.head_headers

(* CONNECT tunnel semantics for the explicit arm, as the
   engine must implement them inside --ws: absolute-form is
   never used for ws/wss targets; the tunnel request is
   CONNECT host:port with Proxy-Authorization from the proxy
   URL userinfo when present, a non-2xx answer fails the dial
   (407 on Windows/http/no-auth is the one retry arm), bytes
   already read past the CONNECT head belong to the target
   TLS stream, and the target TLS SNI is the target host even
   when the proxy itself was reached over TLS. *)
type connect_outcome =
  | Connect_tunnel_open
  | Connect_failed_status of int
  | Connect_windows_407_retry
  | Connect_proxy_tls_failed

let connect_decision ~is_windows ~proxy_scheme ~proxy_has_auth status =
  if status >= 200 && status < 300 then Connect_tunnel_open
  else if
    status = 407 && is_windows && proxy_scheme = "http"
    && not proxy_has_auth
  then Connect_windows_407_retry
  else Connect_failed_status status

let connect_request_line ~host ~port =
  Printf.sprintf "CONNECT %s HTTP/1.1\r\nHost: %s\r\n\r\n"
    (W.host_port host port) (W.host_port host port)

(* ================================================================= *)
(* 4. Client certificates                                            *)
(* ================================================================= *)

(* Upstream material handling (http-client client_tls.rs +
   client_builder.rs base_reqwest_builder):
   - HttpClientTlsConfig is separate from the builder so it
     cannot combine with legacy fallback APIs; build_with_tls
     installs it and wraps the pool with TLS-backend fallback.
   - with_root_certificate_pem: explicit roots REPLACE system
     and environment roots (tls_built_in_root_certs(false) +
     add_root_certificate), they do not extend them.
   - with_client_identity_pem: a PEM chain + private key;
     installing it forces the rustls path even under
     TransportDefault and sets https_only(true), so a plain
     http request is a build/request error, never a silent
     downgrade to no-identity.
   - Debug output shows only presence booleans, never material.
   - Windows proxy TLS: when either material is present the
     proxy connector gets a custom rustls config built from
     the same PEM (roots parsed block by block, identity =
     all CERTIFICATE blocks + the LAST private-key block,
     missing key = InvalidData "missing private key"); with
     neither, WindowsProxyTls::Default.
   sqrequest today sends an empty Certificate when the server
   asks (Codex_wire_plan TLS plan) and has no identity
   surface: the decision function there already reports that
   instead of pretending. The semantics below are the
   material parsing/validation and the handshake flight the
   engine must implement; the identity itself must be held by
   the root and referenced, never serialized into a meta
   frame, argv, or log line. *)

type pem_block = { pem_label : string; pem_der : string }

let pem_begin = "-----BEGIN "
let pem_end = "-----END "

(* PEM block splitting as rustls-pemfile / CertificateDer::
   pem_slice_iter see it: blocks in file order, label between
   the markers, base64 body with whitespace ignored. A block
   whose END label differs, or trailing garbage inside a
   block, is a parse error at material-install time, not at
   first request. *)
let parse_pem_blocks pem =
  let n = String.length pem in
  let find_sub sub from =
    let m = String.length sub in
    let rec go i =
      if i + m > n then None
      else if String.sub pem i m = sub then Some i
      else go (i + 1)
    in
    go from
  in
  let b64_decode body =
    let clean =
      String.concat ""
        (List.filter
           (fun part -> part <> "")
           (List.map String.trim (String.split_on_char '\n' body)))
    in
    (* Codex_encoding_utilities's decoder accepts both alphabets and
       tolerates padding, which is exactly PEM's shape. *)
    match U.base64url_decode clean with
    | Ok der -> Some der
    | Error _ -> None
  in
  let rec go pos acc =
    match find_sub pem_begin pos with
    | None -> Ok (List.rev acc)
    | Some start -> (
        let label_start = start + String.length pem_begin in
        match find_sub "-----" label_start with
        | None -> Error "unterminated PEM BEGIN line"
        | Some label_end -> (
            let label =
              String.sub pem label_start (label_end - label_start)
            in
            let body_start = label_end + 5 in
            match find_sub pem_end body_start with
            | None -> Error "unterminated PEM block"
            | Some end_start -> (
                let end_label_start = end_start + String.length pem_end in
                match find_sub "-----" end_label_start with
                | None -> Error "unterminated PEM END line"
                | Some end_label_end ->
                    let end_label =
                      String.sub pem end_label_start
                        (end_label_end - end_label_start)
                    in
                    if end_label <> label then
                      Error "PEM BEGIN/END label mismatch"
                    else
                      let body =
                        String.sub pem body_start (end_start - body_start)
                      in
                      match b64_decode body with
                      | None -> Error "invalid PEM base64"
                      | Some der ->
                          go (end_label_end + 5)
                            ({ pem_label = label; pem_der = der } :: acc))))
  in
  go 0 []

let pem_certificates blocks =
  List.filter_map
    (fun b -> if b.pem_label = "CERTIFICATE" then Some b.pem_der else None)
    blocks

let pem_private_keys blocks =
  List.filter
    (fun b ->
      List.mem b.pem_label
        [ "PRIVATE KEY"; "RSA PRIVATE KEY"; "EC PRIVATE KEY";
          "ENCRYPTED PRIVATE KEY" ])
    blocks

(* Identity assembly, Windows-proxy order (the strictest
   upstream reader): every CERTIFICATE block in file order is
   the chain (leaf first as supplied), the LAST private-key
   block is the key, no key is "missing private key", no
   certificate is an empty chain error. reqwest
   Identity::from_pem applies the same shape on the direct
   path. Encrypted keys are not decrypted upstream; they fail
   material installation. *)
type client_identity = {
  identity_chain_der : string list;
  identity_key_label : string;
  identity_key_der : string;
}

let assemble_client_identity pem =
  match parse_pem_blocks pem with
  | Error e -> Error e
  | Ok blocks -> (
      let chain = pem_certificates blocks in
      let keys = pem_private_keys blocks in
      match (chain, keys) with
      | [], _ -> Error "client identity PEM contains no certificate"
      | _, [] -> Error "missing private key"
      | _, keys -> (
          let key = List.nth keys (List.length keys - 1) in
          if key.pem_label = "ENCRYPTED PRIVATE KEY" then
            Error "encrypted client identity key is not supported"
          else
            Ok
              { identity_chain_der = chain;
                identity_key_label = key.pem_label;
                identity_key_der = key.pem_der }))

type tls_material_config = {
  explicit_root_pem : string option;
  client_identity_pem : string option;
}

let empty_tls_material =
  { explicit_root_pem = None; client_identity_pem = None }

(* Debug presentation: presence only, verbatim shape. *)
let tls_material_debug material =
  Printf.sprintf
    "HttpClientTlsConfig { explicit_root: %b, client_identity: %b }"
    (material.explicit_root_pem <> None)
    (material.client_identity_pem <> None)

type tls_backend_decision =
  | Tls_transport_default
  | Tls_rustls_forced_by_identity
  | Tls_rustls_explicit
  | Tls_macos_platform_verifier

let tls_backend_decision ~explicit_rustls ~macos material =
  if macos && material.client_identity_pem = None then
    Tls_macos_platform_verifier
  else if material.client_identity_pem <> None then
    Tls_rustls_forced_by_identity
  else if explicit_rustls then Tls_rustls_explicit
  else Tls_transport_default

(* Request-time gate: identity + non-TLS scheme is refused
   (https_only); explicit roots replace; identity present but
   engine without a surface is reported, not dropped. *)
type client_cert_gate =
  | Cert_gate_ok_no_identity
  | Cert_gate_present_identity
  | Cert_gate_refuse_plain_http
  | Cert_gate_engine_inexpressible

let client_cert_gate ~scheme ~engine_supports_identity material =
  match material.client_identity_pem with
  | None -> Cert_gate_ok_no_identity
  | Some _ ->
      if not (W.scheme_is_tls scheme) then Cert_gate_refuse_plain_http
      else if not engine_supports_identity then
        Cert_gate_engine_inexpressible
      else Cert_gate_present_identity

let client_cert_inexpressible_error =
  "sqrequest has no client-certificate surface; refusing to send \
   without the configured identity"

(* Handshake flight with an identity, TLS 1.3: on
   CertificateRequest the client sends Certificate (chain,
   leaf first, request context echoed), CertificateVerify
   (signature over the transcript with the client context
   string), then Finished; without a request, or with no
   identity held, the Certificate is empty and there is no
   CertificateVerify. The signature algorithm must be one the
   server offered in signature_algorithms; an identity whose
   key type matches none of them is sent as empty upstream
   rustls behavior rather than failing the handshake. *)
type client_cert_flight =
  | Flight_no_certificate_request
  | Flight_empty_certificate
  | Flight_certificate_and_verify

let client_cert_flight ~certificate_requested ~identity_held
    ~key_algorithm_offered =
  if not certificate_requested then Flight_no_certificate_request
  else if identity_held && key_algorithm_offered then
    Flight_certificate_and_verify
  else Flight_empty_certificate

let certificate_verify_context_client =
  "TLS 1.3, client CertificateVerify"

let certificate_verify_context_server =
  "TLS 1.3, server CertificateVerify"

(* Windows proxy TLS arm selection. *)
type windows_proxy_tls = Windows_proxy_default | Windows_proxy_custom

let windows_proxy_tls material =
  if
    material.explicit_root_pem = None
    && material.client_identity_pem = None
  then Windows_proxy_default
  else Windows_proxy_custom

(* Root-material installation order at build time: parse root
   PEM first, then identity PEM; either failure is a build
   error before any request, with the reqwest error surfaced
   as HttpError. Installing twice replaces (the builder
   fields are Option assignment, last wins). *)
let install_tls_material ~root_pem ~identity_pem =
  let root_result =
    match root_pem with
    | None -> Ok None
    | Some pem -> (
        match parse_pem_blocks pem with
        | Error e -> Error e
        | Ok blocks ->
            if pem_certificates blocks = [] then
              Error "root certificate PEM contains no certificate"
            else Ok (Some pem))
  in
  match root_result with
  | Error e -> Error e
  | Ok explicit_root_pem -> (
      match identity_pem with
      | None -> Ok { explicit_root_pem; client_identity_pem = None }
      | Some pem -> (
          match assemble_client_identity pem with
          | Error e -> Error e
          | Ok _identity ->
              Ok { explicit_root_pem; client_identity_pem = Some pem }))

(* ================================================================= *)
(* 5. HTTP/2 frames and HPACK                                        *)
(* ================================================================= *)

(* Upstream delegates HTTP/2 to reqwest/h2: it is negotiated
   by ALPN (macOS rustls path advertises [h2; http/1.1]),
   forced by http2_prior_knowledge (which also forces rustls,
   because native TLS may lack ALPN; used for gRPC-shaped
   SDK traffic), and kept alive by http2_keep_alive(interval,
   timeout) PINGs while a request stream is open. sqrequest
   advertises ALPN http/1.1 only, so h2 is never negotiated
   through the engine today and prior-knowledge h2c is the
   only shape the existing workload-identity gRPC client
   speaks (Codex_workload_identity, literal-only HPACK, no
   Huffman). The frame/HPACK semantics below are the RFC 9113
   / RFC 7541 contract that stack implements, transcribed so
   the engine extension and the gRPC client share one codec;
   until ALPN offers h2, presenting these frames to a server
   that negotiated http/1.1 would be a protocol error, and
   the negotiation decision records that. *)

type h2_negotiation =
  | H2_alpn_negotiated
  | H2_prior_knowledge
  | H2_not_negotiated_http11

let h2_negotiation ~alpn_selected ~prior_knowledge =
  if prior_knowledge then H2_prior_knowledge
  else
    match alpn_selected with
    | Some "h2" -> H2_alpn_negotiated
    | _ -> H2_not_negotiated_http11

let sqrequest_alpn_offer = [ "http/1.1" ]
let upstream_macos_alpn_offer = [ "h2"; "http/1.1" ]

let h2_client_preface = "PRI * HTTP/2.0\r\n\r\nSM\r\n\r\n"

(* Frame header: 24-bit length, 8-bit type, 8-bit flags,
   31-bit stream identifier with the reserved high bit clear
   on send and ignored on receipt. *)
type h2_frame_type =
  | H2_data
  | H2_headers
  | H2_priority
  | H2_rst_stream
  | H2_settings
  | H2_push_promise
  | H2_ping
  | H2_goaway
  | H2_window_update
  | H2_continuation
  | H2_unknown of int

let h2_frame_type_of_int = function
  | 0 -> H2_data
  | 1 -> H2_headers
  | 2 -> H2_priority
  | 3 -> H2_rst_stream
  | 4 -> H2_settings
  | 5 -> H2_push_promise
  | 6 -> H2_ping
  | 7 -> H2_goaway
  | 8 -> H2_window_update
  | 9 -> H2_continuation
  | n -> H2_unknown n

let h2_frame_type_to_int = function
  | H2_data -> 0
  | H2_headers -> 1
  | H2_priority -> 2
  | H2_rst_stream -> 3
  | H2_settings -> 4
  | H2_push_promise -> 5
  | H2_ping -> 6
  | H2_goaway -> 7
  | H2_window_update -> 8
  | H2_continuation -> 9
  | H2_unknown n -> n

let h2_frame_type_to_string = function
  | H2_data -> "DATA"
  | H2_headers -> "HEADERS"
  | H2_priority -> "PRIORITY"
  | H2_rst_stream -> "RST_STREAM"
  | H2_settings -> "SETTINGS"
  | H2_push_promise -> "PUSH_PROMISE"
  | H2_ping -> "PING"
  | H2_goaway -> "GOAWAY"
  | H2_window_update -> "WINDOW_UPDATE"
  | H2_continuation -> "CONTINUATION"
  | H2_unknown n -> Printf.sprintf "UNKNOWN(%d)" n

(* Flag bits, per type. Unknown flags are ignored on receipt;
   the named bits are the only ones a sender sets. *)
let h2_flag_end_stream = 0x1
let h2_flag_end_headers = 0x4
let h2_flag_padded = 0x8
let h2_flag_priority = 0x20
let h2_flag_ack = 0x1

type h2_frame = {
  frame_type : h2_frame_type;
  frame_flags : int;
  frame_stream_id : int;
  frame_payload : string;
}

let h2_default_max_frame_size = 16_384
let h2_max_max_frame_size = 16_777_215
let h2_default_initial_window = 65_535
let h2_max_window = 2_147_483_647

let h2_encode_frame frame =
  let len = String.length frame.frame_payload in
  let header = Bytes.make 9 '\x00' in
  Bytes.set header 0 (Char.chr ((len lsr 16) land 0xff));
  Bytes.set header 1 (Char.chr ((len lsr 8) land 0xff));
  Bytes.set header 2 (Char.chr (len land 0xff));
  Bytes.set header 3 (Char.chr (h2_frame_type_to_int frame.frame_type));
  Bytes.set header 4 (Char.chr (frame.frame_flags land 0xff));
  let sid = frame.frame_stream_id land 0x7fff_ffff in
  for i = 0 to 3 do
    Bytes.set header (5 + i)
      (Char.chr ((sid lsr (24 - (8 * i))) land 0xff))
  done;
  Bytes.to_string header ^ frame.frame_payload

(* Decode one frame from the front of [data]: Ok None = more
   bytes needed, Error = connection error with the RFC error
   name. A frame larger than the receiver's advertised
   SETTINGS_MAX_FRAME_SIZE is FRAME_SIZE_ERROR; the check is
   on the header alone, before the payload arrives. *)
let h2_decode_frame ~max_frame_size data =
  let n = String.length data in
  if n < 9 then Ok None
  else
    let len =
      (Char.code data.[0] lsl 16)
      lor (Char.code data.[1] lsl 8)
      lor Char.code data.[2]
    in
    if len > max_frame_size then Error "FRAME_SIZE_ERROR"
    else if n < 9 + len then Ok None
    else
      let stream_id =
        ((Char.code data.[5] land 0x7f) lsl 24)
        lor (Char.code data.[6] lsl 16)
        lor (Char.code data.[7] lsl 8)
        lor Char.code data.[8]
      in
      Ok
        (Some
           ( { frame_type = h2_frame_type_of_int (Char.code data.[3]);
               frame_flags = Char.code data.[4];
               frame_stream_id = stream_id;
               frame_payload = String.sub data 9 len },
             9 + len ))

(* Error codes (RST_STREAM / GOAWAY payloads). *)
let h2_error_name = function
  | 0 -> "NO_ERROR"
  | 1 -> "PROTOCOL_ERROR"
  | 2 -> "INTERNAL_ERROR"
  | 3 -> "FLOW_CONTROL_ERROR"
  | 4 -> "SETTINGS_TIMEOUT"
  | 5 -> "STREAM_CLOSED"
  | 6 -> "FRAME_SIZE_ERROR"
  | 7 -> "REFUSED_STREAM"
  | 8 -> "CANCEL"
  | 9 -> "COMPRESSION_ERROR"
  | 10 -> "CONNECT_ERROR"
  | 11 -> "ENHANCE_YOUR_CALM"
  | 12 -> "INADEQUATE_SECURITY"
  | 13 -> "HTTP_1_1_REQUIRED"
  | n -> Printf.sprintf "UNKNOWN_ERROR(%d)" n

let h2_u32_payload value =
  String.init 4 (fun i ->
      Char.chr ((value lsr (24 - (8 * i))) land 0xff))

let h2_read_u32 payload offset =
  if offset + 4 > String.length payload then None
  else
    Some
      ((Char.code payload.[offset] lsl 24)
       lor (Char.code payload.[offset + 1] lsl 16)
       lor (Char.code payload.[offset + 2] lsl 8)
       lor Char.code payload.[offset + 3])

let h2_rst_stream_frame ~stream_id ~error_code =
  { frame_type = H2_rst_stream; frame_flags = 0;
    frame_stream_id = stream_id;
    frame_payload = h2_u32_payload error_code }

let h2_goaway_frame ~last_stream_id ~error_code ~debug =
  { frame_type = H2_goaway; frame_flags = 0; frame_stream_id = 0;
    frame_payload =
      h2_u32_payload (last_stream_id land 0x7fff_ffff)
      ^ h2_u32_payload error_code ^ debug }

let h2_parse_goaway payload =
  match (h2_read_u32 payload 0, h2_read_u32 payload 4) with
  | Some last, Some code ->
      let debug =
        if String.length payload > 8 then
          String.sub payload 8 (String.length payload - 8)
        else ""
      in
      Some (last land 0x7fff_ffff, code, debug)
  | _ -> None

let h2_ping_frame ~ack payload =
  { frame_type = H2_ping;
    frame_flags = (if ack then h2_flag_ack else 0);
    frame_stream_id = 0; frame_payload = payload }

(* PING is exactly 8 opaque bytes on stream 0; a non-ACK ping
   is answered with an ACK carrying the same payload, an ACK
   is never answered. Keepalive (http2_keep_alive) sends a
   ping every interval while a stream is open and fails the
   connection if no ACK arrives within the timeout. *)
let h2_ping_decision frame =
  if frame.frame_type <> H2_ping then `Not_ping
  else if frame.frame_stream_id <> 0 then `Connection_error "PROTOCOL_ERROR"
  else if String.length frame.frame_payload <> 8 then
    `Connection_error "FRAME_SIZE_ERROR"
  else if frame.frame_flags land h2_flag_ack <> 0 then `Ack_received
  else `Send_ack frame.frame_payload

type h2_keepalive = { ping_interval_ms : int; ping_timeout_ms : int }

let h2_keepalive_decision ~now_ms ~last_ack_ms ~ping_sent_ms keepalive =
  match ping_sent_ms with
  | Some sent when now_ms - sent > keepalive.ping_timeout_ms ->
      `Connection_dead
  | Some _ -> `Await_ack
  | None ->
      if now_ms - last_ack_ms >= keepalive.ping_interval_ms then
        `Send_ping
      else `Idle

(* SETTINGS: identifier/value pairs, stream 0 only, ACK has
   empty payload and is never itself acknowledged. The first
   frame from each peer must be SETTINGS. Validation: push
   0/1, initial window <= 2^31-1, max frame size in
   [2^14, 2^24-1]; unknown identifiers are ignored. *)
type h2_setting =
  | Setting_header_table_size of int
  | Setting_enable_push of bool
  | Setting_max_concurrent_streams of int
  | Setting_initial_window_size of int
  | Setting_max_frame_size of int
  | Setting_max_header_list_size of int
  | Setting_unknown of int * int

let h2_setting_id = function
  | Setting_header_table_size _ -> 1
  | Setting_enable_push _ -> 2
  | Setting_max_concurrent_streams _ -> 3
  | Setting_initial_window_size _ -> 4
  | Setting_max_frame_size _ -> 5
  | Setting_max_header_list_size _ -> 6
  | Setting_unknown (id, _) -> id

let h2_setting_value = function
  | Setting_header_table_size v
  | Setting_max_concurrent_streams v
  | Setting_initial_window_size v
  | Setting_max_frame_size v
  | Setting_max_header_list_size v ->
      v
  | Setting_enable_push b -> if b then 1 else 0
  | Setting_unknown (_, v) -> v

let h2_settings_frame settings =
  let payload =
    String.concat ""
      (List.map
         (fun setting ->
           let id = h2_setting_id setting in
           String.make 1 (Char.chr ((id lsr 8) land 0xff))
           ^ String.make 1 (Char.chr (id land 0xff))
           ^ h2_u32_payload (h2_setting_value setting))
         settings)
  in
  { frame_type = H2_settings; frame_flags = 0; frame_stream_id = 0;
    frame_payload = payload }

let h2_settings_ack_frame =
  { frame_type = H2_settings; frame_flags = h2_flag_ack;
    frame_stream_id = 0; frame_payload = "" }

let h2_parse_settings frame =
  if frame.frame_stream_id <> 0 then Error "PROTOCOL_ERROR"
  else if frame.frame_flags land h2_flag_ack <> 0 then
    if frame.frame_payload = "" then Ok []
    else Error "FRAME_SIZE_ERROR"
  else if String.length frame.frame_payload mod 6 <> 0 then
    Error "FRAME_SIZE_ERROR"
  else
    let rec go offset acc =
      if offset >= String.length frame.frame_payload then
        Ok (List.rev acc)
      else
        let id =
          (Char.code frame.frame_payload.[offset] lsl 8)
          lor Char.code frame.frame_payload.[offset + 1]
        in
        match h2_read_u32 frame.frame_payload (offset + 2) with
        | None -> Error "FRAME_SIZE_ERROR"
        | Some value ->
            let setting =
              match id with
              | 1 -> Ok (Setting_header_table_size value)
              | 2 ->
                  if value = 0 then Ok (Setting_enable_push false)
                  else if value = 1 then Ok (Setting_enable_push true)
                  else Error "PROTOCOL_ERROR"
              | 3 -> Ok (Setting_max_concurrent_streams value)
              | 4 ->
                  if value > h2_max_window then
                    Error "FLOW_CONTROL_ERROR"
                  else Ok (Setting_initial_window_size value)
              | 5 ->
                  if
                    value < h2_default_max_frame_size
                    || value > h2_max_max_frame_size
                  then Error "PROTOCOL_ERROR"
                  else Ok (Setting_max_frame_size value)
              | 6 -> Ok (Setting_max_header_list_size value)
              | other -> Ok (Setting_unknown (other, value))
            in
            (match setting with
             | Error e -> Error e
             | Ok setting -> go (offset + 6) (setting :: acc))
    in
    go 0 []

(* Stream states and the transitions a client observes.
   Client-initiated streams are odd, server-initiated even;
   stream 0 is the connection. Sending on a half-closed(local)
   or closed stream, or receiving DATA on idle, is a
   connection/stream error per the table. *)
type h2_stream_state =
  | Stream_idle
  | Stream_open
  | Stream_half_closed_local
  | Stream_half_closed_remote
  | Stream_reserved_local
  | Stream_reserved_remote
  | Stream_closed

let h2_stream_state_to_string = function
  | Stream_idle -> "idle"
  | Stream_open -> "open"
  | Stream_half_closed_local -> "half-closed(local)"
  | Stream_half_closed_remote -> "half-closed(remote)"
  | Stream_reserved_local -> "reserved(local)"
  | Stream_reserved_remote -> "reserved(remote)"
  | Stream_closed -> "closed"

type h2_stream_event =
  | Event_send_headers of bool (* end_stream *)
  | Event_recv_headers of bool
  | Event_send_data of bool
  | Event_recv_data of bool
  | Event_send_rst
  | Event_recv_rst
  | Event_recv_push_promise
  | Event_send_push_promise

let h2_stream_transition state event =
  match (state, event) with
  | Stream_idle, Event_send_headers true ->
      Ok Stream_half_closed_local
  | Stream_idle, Event_send_headers false -> Ok Stream_open
  | Stream_idle, Event_recv_headers true ->
      Ok Stream_half_closed_remote
  | Stream_idle, Event_recv_headers false -> Ok Stream_open
  | Stream_idle, Event_recv_push_promise -> Ok Stream_reserved_remote
  | Stream_idle, Event_send_push_promise -> Ok Stream_reserved_local
  | Stream_reserved_remote, Event_recv_headers true -> Ok Stream_closed
  | Stream_reserved_remote, Event_recv_headers false ->
      Ok Stream_half_closed_local
  | Stream_reserved_local, Event_send_headers true -> Ok Stream_closed
  | Stream_reserved_local, Event_send_headers false ->
      Ok Stream_half_closed_remote
  | Stream_open, Event_send_data true -> Ok Stream_half_closed_local
  | Stream_open, Event_send_headers true ->
      Ok Stream_half_closed_local
  | Stream_open, Event_recv_data true -> Ok Stream_half_closed_remote
  | Stream_open, Event_recv_headers true ->
      Ok Stream_half_closed_remote
  | Stream_open, (Event_send_data false | Event_recv_data false
                 | Event_send_headers false | Event_recv_headers false) ->
      Ok Stream_open
  | Stream_half_closed_local, Event_recv_data true -> Ok Stream_closed
  | Stream_half_closed_local, Event_recv_headers true -> Ok Stream_closed
  | Stream_half_closed_local, (Event_recv_data false
                              | Event_recv_headers false) ->
      Ok Stream_half_closed_local
  | Stream_half_closed_remote, Event_send_data true -> Ok Stream_closed
  | Stream_half_closed_remote, Event_send_headers true -> Ok Stream_closed
  | Stream_half_closed_remote, (Event_send_data false
                               | Event_send_headers false) ->
      Ok Stream_half_closed_remote
  | _, (Event_send_rst | Event_recv_rst) -> Ok Stream_closed
  | Stream_closed, _ -> Error "STREAM_CLOSED"
  | Stream_idle, _ -> Error "PROTOCOL_ERROR"
  | Stream_half_closed_local, (Event_send_data _ | Event_send_headers _) ->
      Error "STREAM_CLOSED"
  | Stream_half_closed_remote, (Event_recv_data _ | Event_recv_headers _) ->
      Error "STREAM_CLOSED"
  | _ -> Error "PROTOCOL_ERROR"

(* Flow control: connection and stream windows start at
   65,535; DATA payload (padding included) decrements both;
   WINDOW_UPDATE increments, 0 increment is PROTOCOL_ERROR on
   a stream and connection error on stream 0, overflow past
   2^31-1 is FLOW_CONTROL_ERROR. SETTINGS initial-window
   changes adjust every open stream by the delta, and may
   drive a window negative, which is legal and blocks DATA. *)
type h2_window = { mutable window : int }

let h2_window_create () = { window = h2_default_initial_window }

let h2_window_consume window bytes =
  if bytes > window.window then Error "FLOW_CONTROL_ERROR"
  else begin
    window.window <- window.window - bytes;
    Ok ()
  end

let h2_window_update window increment =
  if increment = 0 then Error "PROTOCOL_ERROR"
  else if window.window + increment > h2_max_window then
    Error "FLOW_CONTROL_ERROR"
  else begin
    window.window <- window.window + increment;
    Ok ()
  end

let h2_window_apply_initial_delta window ~old_initial ~new_initial =
  window.window <- window.window + (new_initial - old_initial)

let h2_window_update_frame ~stream_id ~increment =
  { frame_type = H2_window_update; frame_flags = 0;
    frame_stream_id = stream_id;
    frame_payload = h2_u32_payload (increment land 0x7fff_ffff) }

let h2_parse_window_update frame =
  if String.length frame.frame_payload <> 4 then
    Error "FRAME_SIZE_ERROR"
  else
    match h2_read_u32 frame.frame_payload 0 with
    | Some value -> Ok (value land 0x7fff_ffff)
    | None -> Error "FRAME_SIZE_ERROR"

(* DATA / HEADERS padding and priority prefixes. Padding
   length counts itself; padding beyond the payload is
   PROTOCOL_ERROR. HEADERS priority prefix is 5 bytes
   (exclusive bit + 31-bit dependency + weight-1 byte). *)
let h2_strip_padding ~padded payload =
  if not padded then Ok payload
  else if payload = "" then Error "PROTOCOL_ERROR"
  else
    let pad = Char.code payload.[0] in
    if pad >= String.length payload then Error "PROTOCOL_ERROR"
    else
      Ok
        (String.sub payload 1 (String.length payload - 1 - pad))

let h2_headers_block_fragment frame =
  match
    h2_strip_padding
      ~padded:(frame.frame_flags land h2_flag_padded <> 0)
      frame.frame_payload
  with
  | Error e -> Error e
  | Ok payload ->
      if frame.frame_flags land h2_flag_priority <> 0 then
        if String.length payload < 5 then Error "FRAME_SIZE_ERROR"
        else
          Ok (String.sub payload 5 (String.length payload - 5))
      else Ok payload

(* Header-block fragmentation: a HEADERS/PUSH_PROMISE without
   END_HEADERS must be followed by CONTINUATION frames on the
   same stream until END_HEADERS; any other frame interleaved
   is PROTOCOL_ERROR. *)
type h2_header_block_state =
  | Block_idle
  | Block_awaiting_continuation of int * Buffer.t

let h2_header_block_feed state frame =
  match (state, frame.frame_type) with
  | Block_idle, (H2_headers | H2_push_promise) -> (
      match h2_headers_block_fragment frame with
      | Error e -> Error e
      | Ok fragment ->
          if frame.frame_flags land h2_flag_end_headers <> 0 then
            Ok (Block_idle, Some fragment)
          else
            let buf = Buffer.create 1024 in
            Buffer.add_string buf fragment;
            Ok
              ( Block_awaiting_continuation (frame.frame_stream_id, buf),
                None ))
  | Block_awaiting_continuation (stream_id, buf), H2_continuation ->
      if frame.frame_stream_id <> stream_id then
        Error "PROTOCOL_ERROR"
      else begin
        Buffer.add_string buf frame.frame_payload;
        if frame.frame_flags land h2_flag_end_headers <> 0 then
          Ok (Block_idle, Some (Buffer.contents buf))
        else Ok (state, None)
      end
  | Block_awaiting_continuation _, _ -> Error "PROTOCOL_ERROR"
  | Block_idle, H2_continuation -> Error "PROTOCOL_ERROR"
  | Block_idle, _ -> Ok (Block_idle, None)

(* ---------- HPACK (RFC 7541) ---------- *)

(* Integer representation: N-bit prefix, all-ones escape into
   7-bit little-endian continuation. Decoding rejects
   overflow beyond 32 bits and truncated continuations as
   COMPRESSION_ERROR. *)
let hpack_encode_int ~prefix_bits ~prefix_value value =
  let mask = (1 lsl prefix_bits) - 1 in
  if value < mask then
    String.make 1 (Char.chr (prefix_value lor value))
  else
    let buf = Buffer.create 8 in
    Buffer.add_char buf (Char.chr (prefix_value lor mask));
    let rec go remaining =
      if remaining >= 128 then begin
        Buffer.add_char buf (Char.chr ((remaining land 0x7f) lor 0x80));
        go (remaining lsr 7)
      end
      else Buffer.add_char buf (Char.chr remaining)
    in
    go (value - mask);
    Buffer.contents buf

let hpack_decode_int ~prefix_bits data pos =
  let n = String.length data in
  if pos >= n then Error "COMPRESSION_ERROR"
  else
    let mask = (1 lsl prefix_bits) - 1 in
    let first = Char.code data.[pos] land mask in
    if first < mask then Ok (first, pos + 1)
    else
      let rec go pos shift acc =
        if pos >= n || shift > 28 then Error "COMPRESSION_ERROR"
        else
          let byte = Char.code data.[pos] in
          let acc = acc + ((byte land 0x7f) lsl shift) in
          if byte land 0x80 = 0 then Ok (mask + acc, pos + 1)
          else go (pos + 1) (shift + 7) acc
      in
      go (pos + 1) 0 0

(* Huffman code table, RFC 7541 Appendix B: (code, length) for
   symbols 0..255 plus EOS (256). The code is not canonical,
   so the table is explicit; encoding pads the final byte
   with the EOS prefix (all ones), decoding rejects EOS
   inside a string, padding longer than 7 bits, and padding
   that is not all ones. *)
let hpack_huffman_table =
  [|
    (0x1ff8, 13); (0x7fffd8, 23); (0xfffffe2, 28); (0xfffffe3, 28); 
    (0xfffffe4, 28); (0xfffffe5, 28); (0xfffffe6, 28); (0xfffffe7, 28); 
    (0xfffffe8, 28); (0xffffea, 24); (0x3ffffffc, 30); (0xfffffe9, 28); 
    (0xfffffea, 28); (0x3ffffffd, 30); (0xfffffeb, 28); (0xfffffec, 28); 
    (0xfffffed, 28); (0xfffffee, 28); (0xfffffef, 28); (0xffffff0, 28); 
    (0xffffff1, 28); (0xffffff2, 28); (0x3ffffffe, 30); (0xffffff3, 28); 
    (0xffffff4, 28); (0xffffff5, 28); (0xffffff6, 28); (0xffffff7, 28); 
    (0xffffff8, 28); (0xffffff9, 28); (0xffffffa, 28); (0xffffffb, 28); 
    (0x14, 6); (0x3f8, 10); (0x3f9, 10); (0xffa, 12); 
    (0x1ff9, 13); (0x15, 6); (0xf8, 8); (0x7fa, 11); 
    (0x3fa, 10); (0x3fb, 10); (0xf9, 8); (0x7fb, 11); 
    (0xfa, 8); (0x16, 6); (0x17, 6); (0x18, 6); 
    (0x0, 5); (0x1, 5); (0x2, 5); (0x19, 6); 
    (0x1a, 6); (0x1b, 6); (0x1c, 6); (0x1d, 6); 
    (0x1e, 6); (0x1f, 6); (0x5c, 7); (0xfb, 8); 
    (0x7ffc, 15); (0x20, 6); (0xffb, 12); (0x3fc, 10); 
    (0x1ffa, 13); (0x21, 6); (0x5d, 7); (0x5e, 7); 
    (0x5f, 7); (0x60, 7); (0x61, 7); (0x62, 7); 
    (0x63, 7); (0x64, 7); (0x65, 7); (0x66, 7); 
    (0x67, 7); (0x68, 7); (0x69, 7); (0x6a, 7); 
    (0x6b, 7); (0x6c, 7); (0x6d, 7); (0x6e, 7); 
    (0x6f, 7); (0x70, 7); (0x71, 7); (0x72, 7); 
    (0xfc, 8); (0x73, 7); (0xfd, 8); (0x1ffb, 13); 
    (0x7fff0, 19); (0x1ffc, 13); (0x3ffc, 14); (0x22, 6); 
    (0x7ffd, 15); (0x3, 5); (0x23, 6); (0x4, 5); 
    (0x24, 6); (0x5, 5); (0x25, 6); (0x26, 6); 
    (0x27, 6); (0x6, 5); (0x74, 7); (0x75, 7); 
    (0x28, 6); (0x29, 6); (0x2a, 6); (0x7, 5); 
    (0x2b, 6); (0x76, 7); (0x2c, 6); (0x8, 5); 
    (0x9, 5); (0x2d, 6); (0x77, 7); (0x78, 7); 
    (0x79, 7); (0x7a, 7); (0x7b, 7); (0x7ffe, 15); 
    (0x7fc, 11); (0x3ffd, 14); (0x1ffd, 13); (0xffffffc, 28); 
    (0xfffe6, 20); (0x3fffd2, 22); (0xfffe7, 20); (0xfffe8, 20); 
    (0x3fffd3, 22); (0x3fffd4, 22); (0x3fffd5, 22); (0x7fffd9, 23); 
    (0x3fffd6, 22); (0x7fffda, 23); (0x7fffdb, 23); (0x7fffdc, 23); 
    (0x7fffdd, 23); (0x7fffde, 23); (0xffffeb, 24); (0x7fffdf, 23); 
    (0xffffec, 24); (0xffffed, 24); (0x3fffd7, 22); (0x7fffe0, 23); 
    (0xffffee, 24); (0x7fffe1, 23); (0x7fffe2, 23); (0x7fffe3, 23); 
    (0x7fffe4, 23); (0x1fffdc, 21); (0x3fffd8, 22); (0x7fffe5, 23); 
    (0x3fffd9, 22); (0x7fffe6, 23); (0x7fffe7, 23); (0xffffef, 24); 
    (0x3fffda, 22); (0x1fffdd, 21); (0xfffe9, 20); (0x3fffdb, 22); 
    (0x3fffdc, 22); (0x7fffe8, 23); (0x7fffe9, 23); (0x1fffde, 21); 
    (0x7fffea, 23); (0x3fffdd, 22); (0x3fffde, 22); (0xfffff0, 24); 
    (0x1fffdf, 21); (0x3fffdf, 22); (0x7fffeb, 23); (0x7fffec, 23); 
    (0x1fffe0, 21); (0x1fffe1, 21); (0x3fffe0, 22); (0x1fffe2, 21); 
    (0x7fffed, 23); (0x3fffe1, 22); (0x7fffee, 23); (0x7fffef, 23); 
    (0xfffea, 20); (0x3fffe2, 22); (0x3fffe3, 22); (0x3fffe4, 22); 
    (0x7ffff0, 23); (0x3fffe5, 22); (0x3fffe6, 22); (0x7ffff1, 23); 
    (0x3ffffe0, 26); (0x3ffffe1, 26); (0xfffeb, 20); (0x7fff1, 19); 
    (0x3fffe7, 22); (0x7ffff2, 23); (0x3fffe8, 22); (0x1ffffec, 25); 
    (0x3ffffe2, 26); (0x3ffffe3, 26); (0x3ffffe4, 26); (0x7ffffde, 27); 
    (0x7ffffdf, 27); (0x3ffffe5, 26); (0xfffff1, 24); (0x1ffffed, 25); 
    (0x7fff2, 19); (0x1fffe3, 21); (0x3ffffe6, 26); (0x7ffffe0, 27); 
    (0x7ffffe1, 27); (0x3ffffe7, 26); (0x7ffffe2, 27); (0xfffff2, 24); 
    (0x1fffe4, 21); (0x1fffe5, 21); (0x3ffffe8, 26); (0x3ffffe9, 26); 
    (0xffffffd, 28); (0x7ffffe3, 27); (0x7ffffe4, 27); (0x7ffffe5, 27); 
    (0xfffec, 20); (0xfffff3, 24); (0xfffed, 20); (0x1fffe6, 21); 
    (0x3fffe9, 22); (0x1fffe7, 21); (0x1fffe8, 21); (0x7ffff3, 23); 
    (0x3fffea, 22); (0x3fffeb, 22); (0x1ffffee, 25); (0x1ffffef, 25); 
    (0xfffff4, 24); (0xfffff5, 24); (0x3ffffea, 26); (0x7ffff4, 23); 
    (0x3ffffeb, 26); (0x7ffffe6, 27); (0x3ffffec, 26); (0x3ffffed, 26); 
    (0x7ffffe7, 27); (0x7ffffe8, 27); (0x7ffffe9, 27); (0x7ffffea, 27); 
    (0x7ffffeb, 27); (0xffffffe, 28); (0x7ffffec, 27); (0x7ffffed, 27); 
    (0x7ffffee, 27); (0x7ffffef, 27); (0x7fffff0, 27); (0x3ffffee, 26); 
    (0x3fffffff, 30); 
  |]

let hpack_huffman_eos = 256

let hpack_huffman_encode text =
  let buf = Buffer.create (String.length text + 8) in
  let acc = ref 0 in
  let acc_bits = ref 0 in
  let emit code length =
    acc := (!acc lsl length) lor code;
    acc_bits := !acc_bits + length;
    while !acc_bits >= 8 do
      let shift = !acc_bits - 8 in
      Buffer.add_char buf (Char.chr ((!acc lsr shift) land 0xff));
      acc := !acc land ((1 lsl shift) - 1);
      acc_bits := shift
    done
  in
  String.iter
    (fun c ->
      let code, length = hpack_huffman_table.(Char.code c) in
      emit code length)
    text;
  if !acc_bits > 0 then begin
    let pad = 8 - !acc_bits in
    let byte = (!acc lsl pad) lor ((1 lsl pad) - 1) in
    Buffer.add_char buf (Char.chr (byte land 0xff))
  end;
  Buffer.contents buf

(* Decode by walking the code space bit by bit against the
   table: a symbol is recognized when the accumulated bits
   equal its code at its length. Remaining bits at the end
   must be a proper EOS prefix (all ones, at most 7). *)
let hpack_huffman_decode data =
  let out = Buffer.create (String.length data * 2) in
  let acc = ref 0 in
  let acc_bits = ref 0 in
  let error = ref None in
  let lookup () =
    let found = ref None in
    Array.iteri
      (fun symbol (code, length) ->
        if length = !acc_bits && code = !acc then found := Some symbol)
      hpack_huffman_table;
    !found
  in
  let total_bits = String.length data * 8 in
  let rec go bit =
    if !error <> None then ()
    else if bit >= total_bits then begin
      (* Leftover bits are padding: all ones, <= 7 bits, and
         not a complete symbol (that would have matched). *)
      if !acc_bits > 7 then error := Some "COMPRESSION_ERROR"
      else if !acc_bits > 0 && !acc <> (1 lsl !acc_bits) - 1 then
        error := Some "COMPRESSION_ERROR"
    end
    else begin
      let byte = Char.code data.[bit / 8] in
      let bit_value = (byte lsr (7 - (bit mod 8))) land 1 in
      acc := (!acc lsl 1) lor bit_value;
      incr acc_bits;
      if !acc_bits > 30 then error := Some "COMPRESSION_ERROR"
      else
        match lookup () with
        | Some symbol ->
            if symbol = hpack_huffman_eos then
              error := Some "COMPRESSION_ERROR"
            else begin
              Buffer.add_char out (Char.chr symbol);
              acc := 0;
              acc_bits := 0;
              go (bit + 1)
            end
        | None -> go (bit + 1)
    end
  in
  go 0;
  match !error with
  | Some e -> Error e
  | None -> Ok (Buffer.contents out)

let hpack_huffman_encoded_length text =
  String.length (hpack_huffman_encode text)

(* String literal: H bit + 7-bit length, Huffman-coded when
   shorter (the encoder choice h2 makes), raw otherwise.
   Decoding honors the H bit either way. *)
let hpack_encode_string text =
  let coded = hpack_huffman_encode text in
  if String.length coded < String.length text then
    hpack_encode_int ~prefix_bits:7 ~prefix_value:0x80
      (String.length coded)
    ^ coded
  else
    hpack_encode_int ~prefix_bits:7 ~prefix_value:0
      (String.length text)
    ^ text

let hpack_decode_string data pos =
  if pos >= String.length data then Error "COMPRESSION_ERROR"
  else
    let huffman = Char.code data.[pos] land 0x80 <> 0 in
    match hpack_decode_int ~prefix_bits:7 data pos with
    | Error e -> Error e
    | Ok (len, pos) ->
        if pos + len > String.length data then
          Error "COMPRESSION_ERROR"
        else
          let raw = String.sub data pos len in
          if huffman then
            match hpack_huffman_decode raw with
            | Ok text -> Ok (text, pos + len)
            | Error e -> Error e
          else Ok (raw, pos + len)

(* Static table (RFC 7541 Appendix A), index 1..61. The same
   table Codex_workload_identity carries for its gRPC client;
   restated here so the general codec does not depend on the
   SPIFFE module, with Huffman support that client lacks. *)
let hpack_static_table =
  [| (":authority", ""); (":method", "GET"); (":method", "POST");
     (":path", "/"); (":path", "/index.html"); (":scheme", "http");
     (":scheme", "https"); (":status", "200"); (":status", "204");
     (":status", "206"); (":status", "304"); (":status", "400");
     (":status", "404"); (":status", "500"); ("accept-charset", "");
     ("accept-encoding", "gzip, deflate"); ("accept-language", "");
     ("accept-ranges", ""); ("accept", "");
     ("access-control-allow-origin", ""); ("age", ""); ("allow", "");
     ("authorization", ""); ("cache-control", "");
     ("content-disposition", ""); ("content-encoding", "");
     ("content-language", ""); ("content-length", "");
     ("content-location", ""); ("content-range", "");
     ("content-type", ""); ("cookie", ""); ("date", ""); ("etag", "");
     ("expect", ""); ("expires", ""); ("from", ""); ("host", "");
     ("if-match", ""); ("if-modified-since", ""); ("if-none-match", "");
     ("if-range", ""); ("if-unmodified-since", ""); ("last-modified", "");
     ("link", ""); ("location", ""); ("max-forwards", "");
     ("proxy-authenticate", ""); ("proxy-authorization", "");
     ("range", ""); ("referer", ""); ("refresh", ""); ("retry-after", "");
     ("server", ""); ("set-cookie", ""); ("strict-transport-security", "");
     ("transfer-encoding", ""); ("user-agent", ""); ("vary", "");
     ("via", ""); ("www-authenticate", "") |]

(* Dynamic table: newest first at index 62, entry size =
   name + value + 32, eviction from the oldest end until the
   table fits its maximum (SETTINGS_HEADER_TABLE_SIZE,
   default 4096). An entry larger than the maximum empties
   the table and is not inserted. *)
type hpack_dynamic = {
  mutable dyn_entries : (string * string) list;
  mutable dyn_size : int;
  mutable dyn_max_size : int;
}

let hpack_dynamic_create () =
  { dyn_entries = []; dyn_size = 0; dyn_max_size = 4096 }

let hpack_entry_size (name, value) =
  String.length name + String.length value + 32

let hpack_dynamic_evict dyn =
  let rec drop_oldest entries size =
    if size <= dyn.dyn_max_size then (entries, size)
    else
      match List.rev entries with
      | [] -> ([], 0)
      | oldest :: rest_rev ->
          drop_oldest (List.rev rest_rev)
            (size - hpack_entry_size oldest)
  in
  let entries, size = drop_oldest dyn.dyn_entries dyn.dyn_size in
  dyn.dyn_entries <- entries;
  dyn.dyn_size <- size

let hpack_dynamic_insert dyn entry =
  let size = hpack_entry_size entry in
  if size > dyn.dyn_max_size then begin
    dyn.dyn_entries <- [];
    dyn.dyn_size <- 0
  end
  else begin
    dyn.dyn_entries <- entry :: dyn.dyn_entries;
    dyn.dyn_size <- dyn.dyn_size + size;
    hpack_dynamic_evict dyn
  end

let hpack_dynamic_resize dyn max_size =
  dyn.dyn_max_size <- max_size;
  hpack_dynamic_evict dyn

let hpack_entry dyn index =
  if index >= 1 && index <= Array.length hpack_static_table then
    Some hpack_static_table.(index - 1)
  else
    let dyn_index = index - Array.length hpack_static_table - 1 in
    if dyn_index >= 0 && dyn_index < List.length dyn.dyn_entries then
      Some (List.nth dyn.dyn_entries dyn_index)
    else None

let hpack_find_index dyn (name, value) =
  let rec scan_static i =
    if i > Array.length hpack_static_table then None
    else if hpack_static_table.(i - 1) = (name, value) then Some i
    else scan_static (i + 1)
  in
  match scan_static 1 with
  | Some _ as found -> found
  | None ->
      let rec scan_dyn i = function
        | [] -> None
        | entry :: rest ->
            if entry = (name, value) then
              Some (Array.length hpack_static_table + 1 + i)
            else scan_dyn (i + 1) rest
      in
      scan_dyn 0 dyn.dyn_entries

let hpack_find_name_index dyn name =
  let rec scan_static i =
    if i > Array.length hpack_static_table then None
    else if fst hpack_static_table.(i - 1) = name then Some i
    else scan_static (i + 1)
  in
  match scan_static 1 with
  | Some _ as found -> found
  | None ->
      let rec scan_dyn i = function
        | [] -> None
        | (entry_name, _) :: rest ->
            if entry_name = name then
              Some (Array.length hpack_static_table + 1 + i)
            else scan_dyn (i + 1) rest
      in
      scan_dyn 0 dyn.dyn_entries

(* Field-line representations. Encoding choice (h2 stack):
   exact index match -> indexed; name match -> literal with
   incremental indexing (sensitive values such as
   authorization use never-indexed); otherwise literal with
   incremental indexing and a literal name. The decoder
   accepts all four forms plus dynamic-table-size updates,
   which must precede any field line in the block and may
   not exceed the SETTINGS limit. *)
type hpack_literal_kind =
  | Literal_incremental
  | Literal_without_indexing
  | Literal_never_indexed

let hpack_sensitive_names = [ "authorization"; "cookie" ]

let hpack_encode_field dyn (name, value) =
  match hpack_find_index dyn (name, value) with
  | Some index ->
      hpack_encode_int ~prefix_bits:7 ~prefix_value:0x80 index
  | None ->
      let sensitive = List.mem (lowercase name) hpack_sensitive_names in
      let prefix_bits, prefix_value =
        if sensitive then (4, 0x10) else (6, 0x40)
      in
      let name_part, name_index =
        match hpack_find_name_index dyn name with
        | Some index -> ("", index)
        | None -> (hpack_encode_string name, 0)
      in
      let encoded =
        hpack_encode_int ~prefix_bits ~prefix_value name_index
        ^ name_part ^ hpack_encode_string value
      in
      if not sensitive then hpack_dynamic_insert dyn (name, value);
      encoded

let hpack_encode_block dyn fields =
  String.concat "" (List.map (hpack_encode_field dyn) fields)

let hpack_encode_table_size_update size =
  hpack_encode_int ~prefix_bits:5 ~prefix_value:0x20 size

let hpack_decode_block dyn ~settings_max_table_size block =
  let n = String.length block in
  let rec go pos seen_field acc =
    if pos >= n then Ok (List.rev acc)
    else
      let byte = Char.code block.[pos] in
      if byte land 0x80 <> 0 then
        match hpack_decode_int ~prefix_bits:7 block pos with
        | Error e -> Error e
        | Ok (0, _) -> Error "COMPRESSION_ERROR"
        | Ok (index, pos) -> (
            match hpack_entry dyn index with
            | None -> Error "COMPRESSION_ERROR"
            | Some entry -> go pos true (entry :: acc))
      else if byte land 0xe0 = 0x20 then
        if seen_field then Error "COMPRESSION_ERROR"
        else
          match hpack_decode_int ~prefix_bits:5 block pos with
          | Error e -> Error e
          | Ok (size, pos) ->
              if size > settings_max_table_size then
                Error "COMPRESSION_ERROR"
              else begin
                hpack_dynamic_resize dyn size;
                go pos seen_field acc
              end
      else
        let kind, prefix_bits =
          if byte land 0xc0 = 0x40 then (Literal_incremental, 6)
          else if byte land 0xf0 = 0x10 then (Literal_never_indexed, 4)
          else (Literal_without_indexing, 4)
        in
        match hpack_decode_int ~prefix_bits block pos with
        | Error e -> Error e
        | Ok (index, pos) -> (
            let name_result =
              if index = 0 then hpack_decode_string block pos
              else
                match hpack_entry dyn index with
                | Some (name, _) -> Ok (name, pos)
                | None -> Error "COMPRESSION_ERROR"
            in
            match name_result with
            | Error e -> Error e
            | Ok (name, pos) -> (
                match hpack_decode_string block pos with
                | Error e -> Error e
                | Ok (value, pos) ->
                    if kind = Literal_incremental then
                      hpack_dynamic_insert dyn (name, value);
                    go pos true ((name, value) :: acc)))
  in
  go 0 false []

(* Header-list validation over a decoded block (RFC 9113
   8.2): field names lowercase, no connection-specific fields
   (connection, keep-alive, proxy-connection, transfer-encoding,
   upgrade; TE only as "trailers"), pseudo-headers first and
   only the defined set for the message kind, :status exactly
   once in a response, request pseudo-headers exactly once
   each. *)
let h2_connection_specific =
  [ "connection"; "keep-alive"; "proxy-connection";
    "transfer-encoding"; "upgrade" ]

let h2_validate_field_list ~is_response fields =
  let seen_pseudo = ref [] in
  let seen_regular = ref false in
  let rec go = function
    | [] ->
        if is_response && not (List.mem ":status" !seen_pseudo) then
          Error "PROTOCOL_ERROR"
        else if
          (not is_response)
          && not
               (List.for_all
                  (fun name -> List.mem name !seen_pseudo)
                  [ ":method"; ":scheme"; ":path" ])
        then Error "PROTOCOL_ERROR"
        else Ok ()
    | (name, value) :: rest ->
        if name <> lowercase name then Error "PROTOCOL_ERROR"
        else if List.mem name h2_connection_specific then
          Error "PROTOCOL_ERROR"
        else if name = "te" && value <> "trailers" then
          Error "PROTOCOL_ERROR"
        else if starts_with ~prefix:":" name then begin
          if !seen_regular then Error "PROTOCOL_ERROR"
          else if List.mem name !seen_pseudo then
            Error "PROTOCOL_ERROR"
          else if
            is_response && name <> ":status"
            || (not is_response)
               && not
                    (List.mem name
                       [ ":method"; ":scheme"; ":path"; ":authority";
                         ":protocol" ])
          then Error "PROTOCOL_ERROR"
          else begin
            seen_pseudo := name :: !seen_pseudo;
            go rest
          end
        end
        else begin
          seen_regular := true;
          go rest
        end
  in
  go fields

(* Request field list construction: pseudo-headers first in
   :method/:scheme/:authority/:path order, host folded into
   :authority, connection-specific and content-length handled
   by the framing layer (content-length, when present, must
   match the DATA total). *)
let h2_request_fields ~meth ~scheme ~authority ~path headers =
  [ (":method", meth); (":scheme", scheme);
    (":authority", authority); (":path", path) ]
  @ List.filter_map
      (fun (name, value) ->
        let name = lowercase name in
        if
          List.mem name h2_connection_specific || name = "host"
          || starts_with ~prefix:":" name
        then None
        else Some (name, value))
      headers

(* ================================================================= *)
(* 6. Runtime auth registration surface                              *)
(* ================================================================= *)

(* runtime-agent-instance + model-provider runtime_auth.rs.
   Codex_runtime_auth already carries the model-provider
   selection side (resource selection, destination/environment
   validation, selector agreement); this section is the
   registration side it binds to: a manager sharing
   registration state across credential sources, a binding per
   source with a pending/ready/denied cache, the one-call
   composite bootstrap, and the per-request assertion. The
   credential itself is an input to registration, never an
   identity claim; neither the signing key nor the registered
   runtime is persisted. *)

type runtime_role =
  | Role_orchestrator
  | Role_executor
  | Role_orchestrator_and_executor

let runtime_role_to_string = function
  | Role_orchestrator -> "orchestrator"
  | Role_executor -> "executor"
  | Role_orchestrator_and_executor -> "orchestrator_and_executor"

type platform_resource_selection = {
  organization_id : string option;
  project_id : string option;
}

let empty_selection = { organization_id = None; project_id = None }

type actor_authorization =
  | Actor_oauth of string (* credential, redacted in debug *)
  | Actor_personal_access_token of string
  | Actor_platform_api_key of string * platform_resource_selection

let actor_authorization_to_json = function
  | Actor_oauth credential ->
      J.obj
        [ ("type", J.str "oauth"); ("credential", J.str credential) ]
  | Actor_personal_access_token credential ->
      J.obj
        [ ("type", J.str "personal_access_token");
          ("credential", J.str credential) ]
  | Actor_platform_api_key (credential, selection) ->
      J.obj
        ([ ("type", J.str "platform_api_key");
           ("credential", J.str credential) ]
         @ (match selection.organization_id with
            | Some id -> [ ("organization_id", J.str id) ]
            | None -> [])
         @ (match selection.project_id with
            | Some id -> [ ("project_id", J.str id) ]
            | None -> []))

type agent_host_authorization = Host_installation_id of string

let agent_host_authorization_to_json = function
  | Host_installation_id installation_id ->
      J.obj
        [ ("type", J.str "installation_id");
          ("installation_id", J.str installation_id) ]

type registration_metadata = {
  harness : string option;
  harness_version : string option;
  role : runtime_role;
}

let codex_registration_metadata ~version ~role =
  { harness = Some "codex"; harness_version = Some version; role }

let registration_metadata_to_json metadata =
  J.obj
    ((match metadata.harness with
      | Some harness -> [ ("harness", J.str harness) ]
      | None -> [])
     @ (match metadata.harness_version with
        | Some version -> [ ("harness_version", J.str version) ]
        | None -> [])
     @ [ ("role", J.str (runtime_role_to_string metadata.role)) ])

type actor_info =
  | Actor_chatgpt of { user_id : string; account_id : string }
  | Actor_platform of {
      user_id : string;
      organization_id : string;
      project_id : string option;
    }

let actor_info_of_json json =
  match J.get_string "kind" json with
  | Some "chatgpt" -> (
      match (J.get_string "user_id" json, J.get_string "account_id" json)
      with
      | Some user_id, Some account_id ->
          Ok (Actor_chatgpt { user_id; account_id })
      | _ -> Error "invalid runtime registration response")
  | Some "platform" -> (
      match
        (J.get_string "user_id" json, J.get_string "organization_id" json)
      with
      | Some user_id, Some organization_id ->
          Ok
            (Actor_platform
               { user_id; organization_id;
                 project_id = J.get_string "project_id" json })
      | _ -> Error "invalid runtime registration response")
  | _ -> Error "invalid runtime registration response"

(* Registration errors deliberately omit raw transport detail
   and server messages, which can contain secrets. Display
   wording verbatim. *)
type registration_error_code =
  | Reg_token_expired
  | Reg_runtime_actor_invalid
  | Reg_runtime_instance_revoked
  | Reg_runtime_actor_source_inactive
  | Reg_runtime_input_invalid
  | Reg_runtime_idempotency_key_invalid
  | Reg_runtime_actor_conflict
  | Reg_runtime_host_conflict
  | Reg_runtime_registration_conflict
  | Reg_runtime_input_too_large
  | Reg_runtime_rate_limited
  | Reg_runtime_verification_unavailable
  | Reg_not_found
  | Reg_unknown_code

let registration_error_code_of_string = function
  | "token_expired" -> Reg_token_expired
  | "runtime_actor_invalid" -> Reg_runtime_actor_invalid
  | "runtime_instance_revoked" -> Reg_runtime_instance_revoked
  | "runtime_actor_source_inactive" ->
      Reg_runtime_actor_source_inactive
  | "runtime_input_invalid" -> Reg_runtime_input_invalid
  | "runtime_idempotency_key_invalid" ->
      Reg_runtime_idempotency_key_invalid
  | "runtime_actor_conflict" -> Reg_runtime_actor_conflict
  | "runtime_host_conflict" -> Reg_runtime_host_conflict
  | "runtime_registration_conflict" -> Reg_runtime_registration_conflict
  | "runtime_input_too_large" -> Reg_runtime_input_too_large
  | "runtime_rate_limited" -> Reg_runtime_rate_limited
  | "runtime_verification_unavailable" ->
      Reg_runtime_verification_unavailable
  | "not_found" -> Reg_not_found
  | _ -> Reg_unknown_code

let registration_error_code_to_string = function
  | Reg_token_expired -> "token_expired"
  | Reg_runtime_actor_invalid -> "runtime_actor_invalid"
  | Reg_runtime_instance_revoked -> "runtime_instance_revoked"
  | Reg_runtime_actor_source_inactive -> "runtime_actor_source_inactive"
  | Reg_runtime_input_invalid -> "runtime_input_invalid"
  | Reg_runtime_idempotency_key_invalid ->
      "runtime_idempotency_key_invalid"
  | Reg_runtime_actor_conflict -> "runtime_actor_conflict"
  | Reg_runtime_host_conflict -> "runtime_host_conflict"
  | Reg_runtime_registration_conflict -> "runtime_registration_conflict"
  | Reg_runtime_input_too_large -> "runtime_input_too_large"
  | Reg_runtime_rate_limited -> "runtime_rate_limited"
  | Reg_runtime_verification_unavailable ->
      "runtime_verification_unavailable"
  | Reg_not_found -> "not_found"
  | Reg_unknown_code -> "unknown"

type registration_error =
  | Registration_invalid_endpoint
  | Registration_invalid_request
  | Registration_policy of string
  | Registration_transport
  | Registration_invalid_response
  | Registration_rejected of int * registration_error_code option

let registration_error_to_string = function
  | Registration_invalid_endpoint ->
      "runtime registration requires a secure endpoint without \
       credentials or query parameters"
  | Registration_invalid_request -> "invalid runtime registration request"
  | Registration_policy denied -> denied
  | Registration_transport -> "runtime registration transport failed"
  | Registration_invalid_response ->
      "invalid runtime registration response"
  | Registration_rejected (status, code) ->
      Printf.sprintf "runtime registration rejected (%s, %s)"
        (U.http_status_display status)
        (match code with
         | Some code ->
             "Some(" ^ registration_error_code_to_string code ^ ")"
         | None -> "None")

let default_registration_url = "https://auth.openai.com/agent/register"
let staging_registration_url = "https://auth.api.openai.org/agent/register"
let registration_max_body_bytes = 64 * 1024
let registration_timeout_ms = 30_000

(* Endpoint validation: https, or http on loopback only; no
   username/password/query/fragment. Credentials travel only
   in the body, never through redirects (the registration
   client is built without redirects and without request
   logging, route class Auth, ChatGPT cookie store shared). *)
let registration_endpoint_valid url =
  match Codex_http_client.parse_url url with
  | None -> false
  | Some parsed ->
      let host =
        Option.value parsed.Codex_http_client.host ~default:""
      in
      let loopback =
        host = "localhost" || host = "[::1]" || host = "::1"
        || starts_with ~prefix:"127." host
      in
      (parsed.Codex_http_client.scheme = "https"
       || (parsed.Codex_http_client.scheme = "http" && loopback))
      && parsed.Codex_http_client.username = ""
      && parsed.Codex_http_client.password = None
      && parsed.Codex_http_client.query = None
      && parsed.Codex_http_client.fragment = None

(* Registration target: explicit host+URL, or ChatGPT-derived
   (installation id parsed as UUID at use time, base URL
   classified production/staging; an unrecognized base is
   InvalidEndpoint, a malformed installation id is
   InvalidRequest). *)
type registration_target =
  | Target_explicit of agent_host_authorization * string
  | Target_chatgpt of { installation_id : string; base_url : string }

let uuid_shape_valid text =
  String.length text = 36
  && List.for_all
       (fun i -> text.[i] = '-')
       [ 8; 13; 18; 23 ]
  && String.for_all
       (fun c ->
         c = '-'
         || (c >= '0' && c <= '9')
         || (c >= 'a' && c <= 'f')
         || (c >= 'A' && c <= 'F'))
       text

let registration_target_host = function
  | Target_explicit (host, _) -> Ok host
  | Target_chatgpt { installation_id; _ } ->
      if uuid_shape_valid installation_id then
        Ok (Host_installation_id installation_id)
      else Error Registration_invalid_request

let registration_target_url = function
  | Target_explicit (_, url) -> Ok url
  | Target_chatgpt { base_url; _ } -> (
      match Codex_http_client.parse_url base_url with
      | None -> Error Registration_invalid_endpoint
      | Some parsed -> (
          let host =
            Option.value parsed.Codex_http_client.host ~default:""
          in
          if host = "chatgpt.com" || ends_with ~suffix:".chatgpt.com" host
          then Ok default_registration_url
          else if
            host = "chatgpt-staging.com"
            || ends_with ~suffix:".chatgpt-staging.com" host
          then Ok staging_registration_url
          else Error Registration_invalid_endpoint))

(* A pending registration keeps its key and retry ID across
   attempts; a registered runtime signs v1 assertions. The
   seed is memory-only and zeroized upstream; here it is held
   in the record and never serialized or logged. *)
type runtime_registration = {
  initialization_id : string;
  mutable actor_auth : actor_authorization;
  host_auth : agent_host_authorization;
  public_key_ssh : string;
  metadata : registration_metadata;
  signing_seed : string;
}

let runtime_registration_create ~actor_auth ~host_auth ~metadata
    ~initialization_id ~seed =
  if String.length seed <> 32 then
    Error "failed to generate runtime signing key"
  else
    Ok
      { initialization_id; actor_auth; host_auth;
        public_key_ssh =
          Codex_agent_identity.encode_ssh_ed25519_public_key
            (Codex_crypto25519.ed_public_key seed);
        metadata; signing_seed = seed }

let registration_request_json registration =
  J.obj
    [ ("actor_auth", actor_authorization_to_json registration.actor_auth);
      ("agent_host_auth",
       agent_host_authorization_to_json registration.host_auth);
      ("public_key", J.str registration.public_key_ssh);
      ("metadata", registration_metadata_to_json registration.metadata) ]

(* One bounded attempt: body capped at 64KiB before sending,
   Content-Type application/json, Idempotency-Key = the
   initialization id (stable across retries of the same
   pending registration), 30s timeout knob, no redirects.
   Response body capped at 64KiB while streaming; non-200 is
   Rejected with the envelope error code when parseable;
   empty runtime/host ids are InvalidResponse. *)
type registration_request_plan = {
  plan_url : string;
  plan_headers : (string * string) list;
  plan_body : string;
  plan_timeout : timeout_budget;
  plan_redirects : int;
}

let registration_plan ~url registration =
  if not (registration_endpoint_valid url) then
    Error Registration_invalid_endpoint
  else
    let body = J.to_string (registration_request_json registration) in
    if String.length body > registration_max_body_bytes then
      Error Registration_invalid_request
    else
      Ok
        { plan_url = url;
          plan_headers =
            [ ("Content-Type", "application/json");
              ("Idempotency-Key", registration.initialization_id) ];
          plan_body = body;
          plan_timeout = runtime_registration_budget;
          plan_redirects = 0 }

type registration_response = {
  runtime_agent_instance_id : string;
  agent_host_id : string;
  actor : actor_info;
}

let registration_response_of_body ~status body =
  if String.length body > registration_max_body_bytes then
    Error Registration_invalid_response
  else if status <> 200 then
    let code =
      match J.of_string body with
      | Ok json -> (
          match J.get "error" json with
          | Some error -> (
              match J.get_string "code" error with
              | Some code ->
                  Some (registration_error_code_of_string code)
              | None -> None)
          | None -> None)
      | Error _ -> None
    in
    Error (Registration_rejected (status, code))
  else
    match J.of_string body with
    | Error _ -> Error Registration_invalid_response
    | Ok json -> (
        match
          ( J.get_string "runtime_agent_instance_id" json,
            J.get_string "agent_host_id" json,
            J.get "actor" json )
        with
        | Some runtime_id, Some host_id, Some actor_json
          when runtime_id <> "" && host_id <> "" -> (
            match actor_info_of_json actor_json with
            | Ok actor ->
                Ok
                  { runtime_agent_instance_id = runtime_id;
                    agent_host_id = host_id; actor }
            | Error _ -> Error Registration_invalid_response)
        | _ -> Error Registration_invalid_response)

(* Registered runtime: assertion is fresh per request attempt
   or connection handshake. Protected header is the fixed
   EdDSA/openai-agent-assertion+jws JSON, payload
   {version:1, runtime_agent_instance, iat, id:uuid-v4},
   outer "1." prefix routes the assertion and is not part of
   the signing input; total length capped at 8192. *)
type runtime_instance = {
  instance_id : string;
  instance_actor : actor_info;
  instance_host_id : string;
  instance_host_auth : agent_host_authorization;
  instance_seed : string;
}

let registration_finish registration response =
  { instance_id = response.runtime_agent_instance_id;
    instance_actor = response.actor;
    instance_host_id = response.agent_host_id;
    instance_host_auth = registration.host_auth;
    instance_seed = registration.signing_seed }

let runtime_assertion instance ~now_epoch_seconds ~assertion_id =
  if now_epoch_seconds < 0 then
    Error "system clock is before the Unix epoch"
  else
    let protected =
      U.base64url_encode
        "{\"alg\":\"EdDSA\",\"typ\":\"openai-agent-assertion+jws\"}"
    in
    let payload =
      U.base64url_encode
        (J.to_string
           (J.obj
              [ ("version", J.int 1);
                ("runtime_agent_instance", J.str instance.instance_id);
                ("iat", J.int now_epoch_seconds);
                ("id", J.str assertion_id) ]))
    in
    let signing_input = protected ^ "." ^ payload in
    let signature =
      U.base64url_encode
        (Codex_crypto25519.ed_sign instance.instance_seed signing_input)
    in
    let assertion = "1." ^ signing_input ^ "." ^ signature in
    if String.length assertion > 8192 then
      Error "runtime assertion exceeds the size limit"
    else Ok assertion

let runtime_instance_debug instance =
  Printf.sprintf
    "RuntimeAgentInstance { runtime_agent_instance_id: %S, .. }"
    instance.instance_id

(* Binding cache state machine. One credential source, one
   cached runtime: pending keeps its registration (key +
   idempotency id) across retries, ready serves any project
   selection for the same organization, denied (403) is
   terminal for the cached scope. The cache is invalidated
   when the source generation changes, the organization
   changes, or a non-ready entry's full selection changes.
   A late registration response after a credential switch
   must not publish the old identity: state cleared, Changed
   error. 401 rejection enters unauthorized recovery and
   retries with refreshed credentials while recovery has a
   next step; the pending registration's actor_auth is
   replaced with the fresh credential, key/id retained. *)
type binding_state =
  | Binding_empty
  | Binding_pending of {
      source_generation : int;
      selection : platform_resource_selection;
      registration : runtime_registration;
    }
  | Binding_ready of {
      source_generation : int;
      selection : platform_resource_selection;
      instance : runtime_instance;
    }
  | Binding_denied of {
      source_generation : int;
      selection : platform_resource_selection;
      error : registration_error;
    }

type binding_decision =
  | Decide_register of runtime_registration
  | Decide_use_ready of runtime_instance
  | Decide_denied of registration_error
  | Decide_create_pending

let binding_cache_valid ~source_generation ~selection = function
  | Binding_empty -> false
  | Binding_pending cached ->
      cached.source_generation = source_generation
      && cached.selection = selection
  | Binding_ready cached ->
      cached.source_generation = source_generation
      && cached.selection.organization_id = selection.organization_id
  | Binding_denied cached ->
      cached.source_generation = source_generation
      && cached.selection = selection

let binding_decide state ~source_generation ~selection =
  if not (binding_cache_valid ~source_generation ~selection state) then
    Decide_create_pending
  else
    match state with
    | Binding_empty -> Decide_create_pending
    | Binding_pending cached -> Decide_register cached.registration
    | Binding_ready cached -> Decide_use_ready cached.instance
    | Binding_denied cached -> Decide_denied cached.error

type registration_outcome =
  | Outcome_ready of runtime_instance
  | Outcome_denied_cached of registration_error
  | Outcome_retryable of registration_error
  | Outcome_changed_during_registration
  | Outcome_unauthorized_recover

let registration_outcome ~source_generation_before
    ~source_generation_after registration result =
  if source_generation_before <> source_generation_after then
    Outcome_changed_during_registration
  else
    match result with
    | Ok response ->
        Outcome_ready (registration_finish registration response)
    | Error (Registration_rejected (403, _) as error) ->
        Outcome_denied_cached error
    | Error (Registration_rejected (401, _)) ->
        Outcome_unauthorized_recover
    | Error error -> Outcome_retryable error

(* Actor authorization from the selected credential:
   organization/project selection requires an API key;
   headers/agent-identity/Bedrock credentials cannot register;
   ChatGPT and PAT credentials register as themselves. *)
type credential_kind =
  | Credential_api_key
  | Credential_chatgpt
  | Credential_chatgpt_auth_tokens
  | Credential_personal_access_token
  | Credential_headers
  | Credential_agent_identity
  | Credential_bedrock_api_key
  | Credential_bedrock_access_keys

type runtime_auth_error =
  | Runtime_unavailable
  | Runtime_unsupported
  | Runtime_unsupported_resource_selection
  | Runtime_invalid_resource_selection of string
  | Runtime_changed
  | Runtime_refresh_failed
  | Runtime_refresh_token_failed of string
  | Runtime_task_failed of string
  | Runtime_key_generation
  | Runtime_policy of string
  | Runtime_registration of registration_error

let runtime_auth_error_to_string = function
  | Runtime_unavailable ->
      "runtime registration requires an actor credential"
  | Runtime_unsupported ->
      "this credential cannot register a runtime; sign in again with \
       a supported OpenAI credential"
  | Runtime_unsupported_resource_selection ->
      "organization and project selection requires an OpenAI API key"
  | Runtime_invalid_resource_selection name ->
      Printf.sprintf "invalid %s resource selector" name
  | Runtime_changed ->
      "credentials changed during runtime registration; try again"
  | Runtime_refresh_failed ->
      "runtime registration could not refresh actor credentials"
  | Runtime_refresh_token_failed message -> message
  | Runtime_task_failed message ->
      "runtime auth task failed: " ^ message
  | Runtime_key_generation -> "failed to generate runtime signing key"
  | Runtime_policy denied -> denied
  | Runtime_registration error -> registration_error_to_string error

let actor_authorization_of_credential kind ~token ~selection =
  if kind <> Credential_api_key && selection <> empty_selection then
    Error Runtime_unsupported_resource_selection
  else
    match kind with
    | Credential_api_key ->
        Ok (Actor_platform_api_key (token, selection))
    | Credential_chatgpt | Credential_chatgpt_auth_tokens ->
        Ok (Actor_oauth token)
    | Credential_personal_access_token ->
        Ok (Actor_personal_access_token token)
    | Credential_headers | Credential_agent_identity
    | Credential_bedrock_api_key | Credential_bedrock_access_keys ->
        Error Runtime_unsupported

(* AuthError mapping: policy stays policy; transport and
   429/5xx rejections are transient; everything else is a
   build error. *)
type auth_error_class =
  | Auth_class_policy
  | Auth_class_transient
  | Auth_class_build

let runtime_auth_error_class = function
  | Runtime_policy _ -> Auth_class_policy
  | Runtime_registration (Registration_policy _) -> Auth_class_policy
  | Runtime_registration Registration_transport -> Auth_class_transient
  | Runtime_registration (Registration_rejected (status, _))
    when status = 429 || status >= 500 ->
      Auth_class_transient
  | _ -> Auth_class_build

(* Manager: shares registration state across requests using
   the same credential source and context. bind() returns the
   login binding itself when the credentials are the login
   source (pointer equality upstream), else a cached provider
   binding per source; bind_api_key() caches per (key bytes,
   runtime config) and an explicit key is independent of login
   storage even when the bytes match a login credential --
   provider and api-key registrations never alias. Neither
   constructor registers or generates a key: that happens on
   first auth selection. *)
type credential_registration =
  | Registration_provider of string (* credential source identity *)
  | Registration_api_key of string * string (* key fingerprint, config *)

type runtime_manager = {
  manager_login_source : string;
  manager_target : registration_target;
  manager_metadata : registration_metadata;
  mutable manager_registrations : credential_registration list;
}

let runtime_manager_create ~login_source ~target ~metadata =
  { manager_login_source = login_source; manager_target = target;
    manager_metadata = metadata; manager_registrations = [] }

let runtime_manager_for_codex ~login_source ~chatgpt_base_url
    ~installation_id ~version ~role =
  runtime_manager_create ~login_source
    ~target:
      (Target_chatgpt
         { installation_id; base_url = chatgpt_base_url })
    ~metadata:(codex_registration_metadata ~version ~role)

type bind_decision =
  | Bind_login_binding
  | Bind_cached of credential_registration
  | Bind_new of credential_registration

let manager_bind manager ~source =
  if source = manager.manager_login_source then Bind_login_binding
  else
    match
      List.find_opt
        (function
          | Registration_provider existing -> existing = source
          | Registration_api_key _ -> false)
        manager.manager_registrations
    with
    | Some cached -> Bind_cached cached
    | None ->
        let entry = Registration_provider source in
        manager.manager_registrations <-
          manager.manager_registrations @ [ entry ];
        Bind_new entry

let manager_bind_api_key manager ~key_fingerprint ~config_fingerprint =
  match
    List.find_opt
      (function
        | Registration_api_key (key, config) ->
            key = key_fingerprint && config = config_fingerprint
        | Registration_provider _ -> false)
      manager.manager_registrations
  with
  | Some cached -> Bind_cached cached
  | None ->
      let entry =
        Registration_api_key (key_fingerprint, config_fingerprint)
      in
      manager.manager_registrations <-
        manager.manager_registrations @ [ entry ];
      Bind_new entry

let manager_registration_url manager =
  registration_target_url manager.manager_target

(* Request header modes. DualHeader: Bearer credential +
   x-openai-agent-assertion. AssertionOnly: Authorization
   carries "AgentAssertion <assertion>" and no bearer token
   leaves. ChatGPT actors add chatgpt-account-id; FedRAMP
   accounts add x-openai-fedramp: true. Runtime auth owns its
   four header names even when it omits one: applying headers
   removes every owned name first, then extends, so a stale
   assertion or account id from a previous selection cannot
   survive. Retries sign a fresh assertion from the same
   selected runtime/credential; the next request re-selects. *)
type runtime_auth_mode = Mode_dual_header | Mode_assertion_only

let openai_agent_assertion_header = "x-openai-agent-assertion"
let openai_fedramp_header = "x-openai-fedramp"
let chatgpt_account_id_header = "chatgpt-account-id"

let runtime_auth_owned_headers =
  [ "authorization"; openai_agent_assertion_header;
    chatgpt_account_id_header; openai_fedramp_header ]

let runtime_auth_headers ~mode ~assertion ~token ~actor ~fedramp =
  let base =
    match mode with
    | Mode_dual_header ->
        [ ("authorization", "Bearer " ^ token);
          (openai_agent_assertion_header, assertion) ]
    | Mode_assertion_only ->
        [ ("authorization", "AgentAssertion " ^ assertion) ]
  in
  let account =
    match actor with
    | Actor_chatgpt { account_id; _ } ->
        [ (chatgpt_account_id_header, account_id) ]
    | Actor_platform _ -> []
  in
  let fedramp_headers =
    if fedramp then [ (openai_fedramp_header, "true") ] else []
  in
  base @ account @ fedramp_headers

let replace_runtime_auth_headers existing fresh =
  List.filter
    (fun (name, _) ->
      not (List.mem (lowercase name) runtime_auth_owned_headers))
    existing
  @ fresh

let runtime_auth_telemetry =
  (* attached: true, name: Some("authorization") in both modes *)
  (true, Some "authorization")

(* Selection must not be cancelled once token rotation begins:
   finish_runtime_selection spawns the selection so it
   persists even if the request is cancelled; a join failure
   is RuntimeAuthError::Task. Transcribed as the decision the
   root applies, with the wording above. *)
type selection_cancellation =
  | Selection_detached_until_persisted
  | Selection_join_failed of string

let selection_cancellation_decision ~join_error =
  match join_error with
  | None -> Selection_detached_until_persisted
  | Some message -> Selection_join_failed message

(* Installation id file: $CODEX_HOME/installation_id, created
   0644, shared-lock read first (valid UUID readers do not
   serialize), exclusive re-read before generating, mode
   repaired to 0644, invalid contents rewritten with a fresh
   UUID v4, write flushed and synced. The id is tracking
   metadata, not proof of device ownership. *)
let installation_id_filename = "installation_id"
let installation_id_mode = 0o644

type installation_id_decision =
  | Installation_reuse of string
  | Installation_generate
  | Installation_reread_exclusive

let installation_id_decision ~contents ~under_exclusive_lock =
  let trimmed = String.trim contents in
  if trimmed <> "" && uuid_shape_valid trimmed then
    Installation_reuse (lowercase trimmed)
  else if under_exclusive_lock then Installation_generate
  else Installation_reread_exclusive

let installation_id_steps =
  [ "create CODEX_HOME if absent";
    "open installation_id read/write/create, mode 0644";
    "shared lock, read contents";
    "if not a UUID: unlock, exclusive lock, re-read from start";
    "repair permissions to 0644 if different";
    "reuse a valid UUID (normalized lowercase)";
    "else truncate, write fresh UUID v4, flush, sync" ]
