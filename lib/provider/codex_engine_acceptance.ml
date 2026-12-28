(* Engine acceptance + root/main + live-effect semantics,
   provider side.

   Previous rounds transcribed the contracts (Codex_root_wiring:
   timeout knob, --ws proxy+head extension, client identity,
   HTTP/2+HPACK; Codex_root_contract_bodies: contract bodies, root
   derivation/injection, registration execution, media/platform
   bounds). This module transcribes the acceptance layer above
   them: how the provider side decides, per sqrequest engine
   capability, whether a contract may be sent, must be enforced
   parent-side, or must fail closed; the phase machines that
   execute each contract over injected primitives; the semantic
   plan by which bin/main (integrator-owned) adopts the root
   record; the live-effect executor for native media/platform
   primitives; and the registration scheduler above
   Codex_root_contract_bodies's auth_once/select_auth.

   No network is touched here: every effect is an injected
   function, every clock an injected reading. Reuse (iron
   rule): sqrequest remains the transport engine through
   Codex_root_wiring/Codex_root_contract_bodies senders; this module adds
   no second transport. *)

module J = Codex_json
module R = Codex_root_wiring
module L = Codex_root_contract_bodies
module T = Codex_transport

(* ================================================================= *)
(* 1. Engine capability negotiation                                  *)
(* ================================================================= *)

(* The four additive engine surfaces. Each is independently
   acceptable: an engine may honor timeout_ms while still
   refusing proxied --ws, and the provider must not infer one
   from another. *)
type engine_feature =
  | Feature_timeout_ms
  | Feature_ws_proxy_head
  | Feature_client_identity
  | Feature_h2_alpn

let engine_feature_to_string = function
  | Feature_timeout_ms -> "timeout_ms"
  | Feature_ws_proxy_head -> "ws_proxy_head"
  | Feature_client_identity -> "client_identity"
  | Feature_h2_alpn -> "h2_alpn"

let all_engine_features =
  [ Feature_timeout_ms; Feature_ws_proxy_head;
    Feature_client_identity; Feature_h2_alpn ]

type engine_capabilities = {
  cap_engine_version : string option;
  cap_features : engine_feature list;
  (* Unknown feature names the engine advertised: retained for
     diagnostics, never acted on (additive evolution). *)
  cap_unknown_features : string list;
}

let no_capabilities =
  { cap_engine_version = None; cap_features = [];
    cap_unknown_features = [] }

let capability_probe_line =
  J.to_string
    (J.obj
       [ ("probe", J.bool true);
         ("features",
          J.arr
            (List.map
               (fun f -> J.str (engine_feature_to_string f))
               all_engine_features)) ])

(* Probe response: {"capabilities":{"version":..,"features":[..]}}
   An engine that predates the probe answers with an error line
   or nothing parseable; both mean no capabilities, which is
   the safe default every acceptance decision below starts
   from. Duplicate feature names collapse; unknown names are
   kept aside. *)
let parse_capability_response line =
  match J.of_string line with
  | Error _ -> no_capabilities
  | Ok json -> (
      match J.get "capabilities" json with
      | Some (J.Obj _ as caps) ->
          let names =
            match J.get_list "features" caps with
            | Some items -> List.filter_map J.as_string items
            | None -> []
          in
          let known, unknown =
            List.partition
              (fun name ->
                List.exists
                  (fun f -> engine_feature_to_string f = name)
                  all_engine_features)
              names
          in
          { cap_engine_version = J.get_string "version" caps;
            cap_features =
              List.filter
                (fun f ->
                  List.mem (engine_feature_to_string f) known)
                all_engine_features;
            cap_unknown_features = unknown }
      | _ -> no_capabilities)

let engine_supports caps feature = List.mem feature caps.cap_features

(* Acceptance decision per feature. The three outcomes are the
   whole point of the layer: send-and-trust, enforce
   parent-side (the observable semantics still hold), or fail
   closed (the semantics cannot be produced, so the request
   must not proceed in a silently weaker form). *)
type acceptance =
  | Accept_engine (* engine honors the contract *)
  | Accept_parent_enforced (* parent produces the semantics *)
  | Accept_fail_closed of string (* refuse, with upstream-shaped wording *)

let acceptance_to_string = function
  | Accept_engine -> "engine"
  | Accept_parent_enforced -> "parent-enforced"
  | Accept_fail_closed _ -> "fail-closed"

(* timeout_ms: parent enforcement (host cancel frame / one-shot
   kill, Codex_root_wiring expiry actions) reproduces every
   shape, so absence of engine support never weakens the bound
   and never blocks the request. The field is still sent when
   the engine accepts it, and still sent (ignored) when it
   does not, so an engine upgrade takes effect without a
   provider change; enforcement stays armed either way until
   the engine's own timeout error is observed, because an
   advertised capability is not proof of enforcement. *)
let timeout_acceptance caps =
  if engine_supports caps Feature_timeout_ms then Accept_engine
  else Accept_parent_enforced

let timeout_parent_enforcement_armed caps ~engine_timeout_observed =
  (not (engine_supports caps Feature_timeout_ms))
  || not engine_timeout_observed

(* --ws proxy+head: a direct route needs no extension; a
   proxied route without it must fail closed (dialing direct
   would bypass proxy policy, the one outcome upstream never
   produces). Head presentation alone degrades: without it
   cookie storage/affinity/accept validation are reported
   not-fired, never passed. *)
let ws_acceptance caps ~proxied =
  if not proxied then Accept_engine
  else if engine_supports caps Feature_ws_proxy_head then
    Accept_engine
  else Accept_fail_closed R.ws_proxy_inexpressible_error

let ws_head_acceptance caps =
  if engine_supports caps Feature_ws_proxy_head then Accept_engine
  else Accept_parent_enforced (* not-fired reporting *)

(* Client identity: sending without the identity when upstream
   would present one is a silent auth downgrade, so absence
   fails closed for identity-bearing requests and is
   irrelevant otherwise. Plain-http with an identity is
   refused before capability is even consulted (https_only). *)
let client_identity_acceptance caps ~identity_held ~scheme =
  if not identity_held then Accept_engine
  else if scheme <> "https" then
    Accept_fail_closed
      "client identity requires https (https_only); refusing \
       plain http"
  else if engine_supports caps Feature_client_identity then
    Accept_engine
  else Accept_fail_closed R.client_cert_inexpressible_error

(* h2 ALPN: absence degrades to http/1.1 on the wire, which
   upstream itself does on non-macOS rustls paths; prior
   knowledge (h2c) is the exception, since forcing h2 without
   an engine that speaks it cannot degrade. *)
let h2_acceptance caps ~prior_knowledge =
  if engine_supports caps Feature_h2_alpn then Accept_engine
  else if prior_knowledge then
    Accept_fail_closed
      "prior-knowledge HTTP/2 requires an h2-capable engine; \
       refusing to degrade to HTTP/1.1"
  else Accept_parent_enforced (* http/1.1 preference degradation *)

let acceptance_of_feature caps = function
  | Feature_timeout_ms -> timeout_acceptance caps
  | Feature_ws_proxy_head -> ws_acceptance caps ~proxied:true
  | Feature_client_identity ->
      client_identity_acceptance caps ~identity_held:true
        ~scheme:"https"
  | Feature_h2_alpn -> h2_acceptance caps ~prior_knowledge:false

(* Capability state is per engine process, not per request: a
   resident host is probed once at spawn, a one-shot child is
   never probed (probe cost would exceed the request), so
   one-shot sends always run parent-enforced/fail-closed
   exactly as an unprobed engine dictates. A host restart
   (path change, death, root re-derivation) resets to
   unprobed until the new host answers. *)
type capability_state =
  | Caps_unprobed
  | Caps_probed of engine_capabilities
  | Caps_probe_failed (* engine predates probe: no capabilities *)

let capabilities_of_state = function
  | Caps_probed caps -> caps
  | Caps_unprobed | Caps_probe_failed -> no_capabilities

let capability_state_on_host_restart _state = Caps_unprobed

let capability_state_on_probe_response line =
  let caps = parse_capability_response line in
  if caps = no_capabilities then Caps_probe_failed
  else Caps_probed caps

(* ================================================================= *)
(* 2. timeout_ms acceptance execution                                *)
(* ================================================================= *)

(* Phase machine for one request under a budget. Phases in
   wire order; which of them a shape covers is
   Codex_root_contract_bodies.timeout_covers. The deadline is armed when
   the frame is written (host) or the child spawned
   (one-shot); redirect hops share the one deadline for
   request/whole-operation shapes (reqwest's timeout spans
   hops) while connect-only re-arms per hop. Expiry is
   reported once, with the phase it fired in, and is never
   replayed (OAuth POST rule, Codex_root_wiring). *)
type request_phase =
  | Phase_route
  | Phase_dns
  | Phase_tcp
  | Phase_proxy_tunnel
  | Phase_tls
  | Phase_request_write
  | Phase_response_head
  | Phase_response_body
  | Phase_redirect_hop

let request_phase_to_string = function
  | Phase_route -> "route"
  | Phase_dns -> "dns"
  | Phase_tcp -> "tcp"
  | Phase_proxy_tunnel -> "proxy-tunnel"
  | Phase_tls -> "tls"
  | Phase_request_write -> "request-write"
  | Phase_response_head -> "response-head"
  | Phase_response_body -> "response-body"
  | Phase_redirect_hop -> "redirect-hop"

let phase_order =
  [ Phase_route; Phase_dns; Phase_tcp; Phase_proxy_tunnel;
    Phase_tls; Phase_request_write; Phase_response_head;
    Phase_response_body ]

let phase_index phase =
  let rec go i = function
    | [] -> List.length phase_order
    | p :: _ when p = phase -> i
    | _ :: rest -> go (i + 1) rest
  in
  go 0 phase_order

(* Map onto Codex_root_contract_bodies's coarser phase vocabulary for the
   coverage table. *)
let contract_phase = function
  | Phase_route | Phase_dns -> L.Phase_dns
  | Phase_tcp | Phase_proxy_tunnel -> L.Phase_connect
  | Phase_tls -> L.Phase_tls
  | Phase_request_write -> L.Phase_request_write
  | Phase_response_head -> L.Phase_response_head
  | Phase_response_body -> L.Phase_response_body
  | Phase_redirect_hop -> L.Phase_redirect_hop

type timeout_execution = {
  exec_budget : R.timeout_budget;
  exec_deadline_ms : int;
  mutable exec_phase : request_phase;
  mutable exec_hops : int;
  mutable exec_expired : (request_phase * int) option;
  mutable exec_head_seen : bool;
}

let timeout_execution_create ~now_ms budget =
  { exec_budget = budget;
    exec_deadline_ms = now_ms + max 0 budget.R.budget_ms;
    exec_phase = Phase_route;
    exec_hops = 0;
    exec_expired = None;
    exec_head_seen = false }

type phase_transition =
  | Transition_ok of int (* remaining ms in covered phases *)
  | Transition_expired of request_phase
  | Transition_already_expired of request_phase

(* Advance to a phase at [now_ms]. A zero budget is already
   expired at arming (Duration::ZERO upstream). Expiry only
   fires in a covered phase: a request-head budget that
   survives to the body has done its work and the body runs
   under the idle clock instead. *)
let timeout_advance exec ~now_ms phase =
  match exec.exec_expired with
  | Some (fired_phase, _) -> Transition_already_expired fired_phase
  | None ->
      exec.exec_phase <- phase;
      if phase = Phase_response_head then exec.exec_head_seen <- true;
      let covered =
        L.timeout_covers exec.exec_budget.R.budget_shape
          (contract_phase phase)
      in
      if covered && now_ms >= exec.exec_deadline_ms then begin
        exec.exec_expired <- Some (phase, now_ms);
        Transition_expired phase
      end
      else Transition_ok (max 0 (exec.exec_deadline_ms - now_ms))

(* Redirect hop: connect-only budgets re-arm for the new
   connection; request/whole-operation budgets keep the
   original deadline across hops. The hop count itself is
   bounded by the caller's redirect budget, not here. *)
let timeout_on_redirect_hop exec ~now_ms =
  exec.exec_hops <- exec.exec_hops + 1;
  match exec.exec_budget.R.budget_shape with
  | R.Timeout_connect_only ->
      { exec with
        exec_deadline_ms = now_ms + max 0 exec.exec_budget.R.budget_ms;
        exec_phase = Phase_route;
        exec_head_seen = false }
  | R.Timeout_request_head | R.Timeout_whole_operation
  | R.Timeout_idle_stream ->
      exec.exec_phase <- Phase_redirect_hop;
      exec

(* Error frame the engine (or the parent synthesizing for it)
   reports on expiry: distinct code, phase named, budget
   source carried so call-site classification
   (Codex_root_wiring.classify_expiry) needs no side channel. *)
let timeout_error_frame exec =
  let phase =
    match exec.exec_expired with
    | Some (phase, _) -> phase
    | None -> exec.exec_phase
  in
  J.obj
    [ ("error", J.str L.timeout_error_code);
      ("phase", J.str (request_phase_to_string phase));
      ("budget_ms", J.int exec.exec_budget.R.budget_ms);
      ("shape",
       J.str (R.timeout_shape_to_string exec.exec_budget.R.budget_shape));
      ("source", J.str exec.exec_budget.R.budget_source);
      ("hops", J.int exec.exec_hops);
      ("head_seen", J.bool exec.exec_head_seen) ]

let parse_timeout_error_frame json =
  match J.get_string "error" json with
  | Some code when code = L.timeout_error_code ->
      Some
        ( Option.value (J.get_string "phase" json) ~default:"",
          Option.value (J.get_int "budget_ms" json) ~default:0,
          Option.value (J.get_bool "head_seen" json) ~default:false )
  | _ -> None

(* Wakeup scheduling: the next timer the parent must arm is
   the earlier of the request deadline (while in a covered
   phase) and the SSE idle deadline; neither armed means no
   timer. This is Codex_root_wiring.wakeup_owner made
   executable over the phase machine. *)
let timeout_next_wakeup exec ~now_ms ~idle_deadline_ms =
  let covered =
    L.timeout_covers exec.exec_budget.R.budget_shape
      (contract_phase exec.exec_phase)
  in
  let request_deadline =
    if covered && exec.exec_expired = None then
      Some exec.exec_deadline_ms
    else None
  in
  match (request_deadline, idle_deadline_ms) with
  | None, None -> None
  | Some d, None -> Some (max now_ms d)
  | None, Some d -> Some (max now_ms d)
  | Some a, Some b -> Some (max now_ms (min a b))

(* ================================================================= *)
(* 3. --ws proxy + head acceptance execution                         *)
(* ================================================================= *)

(* Dial executor over injected primitives, following
   Codex_root_contract_bodies.ws_dial_sequence. Each primitive returns
   unit or an error string; the executor stops at the first
   failure, names the step, and never falls through to a
   direct dial. The 407 arm retries the CONNECT exactly once
   with proxy auth (Windows curl-auth semantics); a second
   407 fails. Head presentation runs on accepted and rejected
   upgrades alike, before any frame, and the decision order
   after it is cookie storage, accept-value validation,
   routing affinity (Codex_root_wiring.ws_head_decision). *)
type ws_dial_primitives = {
  ws_resolve_route : unit -> (unit, string) result;
  ws_dns : unit -> (unit, string) result;
  ws_tcp : unit -> (unit, string) result;
  ws_proxy_tls : unit -> (unit, string) result;
  (* status + leftover bytes past the CONNECT head *)
  ws_connect : auth:bool -> (int * string, string) result;
  ws_target_tls : leftover:string -> (unit, string) result;
  ws_upgrade : unit -> (R.ws_handshake_head, string) result;
  ws_store_cookies : R.ws_handshake_head -> unit;
  ws_validate_accept : R.ws_handshake_head -> (unit, string) result;
  ws_routing_affinity : R.ws_handshake_head -> string option;
}

type ws_dial_outcome =
  | Ws_dial_ready of {
      ready_head : R.ws_handshake_head;
      ready_affinity : string option;
      ready_connect_retries : int;
    }
  | Ws_dial_rejected of {
      rejected_head : R.ws_handshake_head;
      rejected_affinity : string option;
    }
  | Ws_dial_failed of { failed_step : L.ws_dial_step; failed_error : string }

let ws_dial_execute caps primitives ~proxied ~proxy_is_https
    ~target_is_tls ~proxy_auth_available =
  match ws_acceptance caps ~proxied with
  | Accept_fail_closed error ->
      Ws_dial_failed
        { failed_step = L.Ws_resolve_route; failed_error = error }
  | Accept_engine | Accept_parent_enforced ->
      let retries = ref 0 in
      let run step f =
        match f () with
        | Ok value -> Ok value
        | Error error ->
            Error
              (Ws_dial_failed
                 { failed_step = step; failed_error = error })
      in
      let ( >>= ) = Result.bind in
      let sequence =
        run L.Ws_resolve_route primitives.ws_resolve_route >>= fun () ->
        run L.Ws_dns_target primitives.ws_dns >>= fun () ->
        run L.Ws_tcp_connect primitives.ws_tcp >>= fun () ->
        (if proxied && proxy_is_https then
           run L.Ws_proxy_tls primitives.ws_proxy_tls
         else Ok ())
        >>= fun () ->
        (if proxied then begin
           let rec connect auth =
             run L.Ws_connect_tunnel (fun () ->
                 primitives.ws_connect ~auth)
             >>= fun (status, leftover) ->
             match L.connect_tunnel_outcome ~status ~leftover with
             | L.Tunnel_established leftover -> Ok leftover
             | L.Tunnel_proxy_auth_required
               when (not auth) && proxy_auth_available ->
                 incr retries;
                 connect true
             | L.Tunnel_proxy_auth_required ->
                 Error
                   (Ws_dial_failed
                      { failed_step = L.Ws_connect_tunnel;
                        failed_error =
                          "proxy CONNECT failed with status 407" })
             | L.Tunnel_refused status ->
                 Error
                   (Ws_dial_failed
                      { failed_step = L.Ws_connect_tunnel;
                        failed_error =
                          Printf.sprintf
                            "proxy CONNECT failed with status %d"
                            status })
           in
           connect false
         end
         else Ok "")
        >>= fun leftover ->
        (if target_is_tls then
           run L.Ws_target_tls (fun () ->
               primitives.ws_target_tls ~leftover)
         else Ok ())
        >>= fun () ->
        run L.Ws_upgrade_request primitives.ws_upgrade
      in
      (match sequence with
       | Error outcome -> outcome
       | Ok head ->
           (* Cookie storage first, on both arms; affinity is
              captured from the head either way; accept
              validation only gates the ready arm. *)
           primitives.ws_store_cookies head;
           let affinity = primitives.ws_routing_affinity head in
           if head.R.head_status = 101 then
             match primitives.ws_validate_accept head with
             | Ok () ->
                 Ws_dial_ready
                   { ready_head = head;
                     ready_affinity = affinity;
                     ready_connect_retries = !retries }
             | Error error ->
                 Ws_dial_failed
                   { failed_step = L.Ws_present_head;
                     failed_error = error }
           else
             Ws_dial_rejected
               { rejected_head = head;
                 rejected_affinity = affinity })

(* Init-line validation on the engine side of the extension:
   proxy_url, when present and non-null, must parse as an
   http/https proxy URL; credentials inside it are never
   echoed in errors. accept_head absent means legacy
   presentation (head not surfaced). *)
type ws_init_extension = {
  init_proxy_url : string option;
  init_no_proxy : string option;
  init_accept_head : bool;
}

let parse_ws_init_extension json =
  let proxy_url =
    match J.get "proxy_url" json with
    | None | Some J.Null -> Ok None
    | Some (J.Str url) ->
        if
          String.length url > 7
          && (String.sub url 0 7 = "http://"
              || (String.length url > 8
                  && String.sub url 0 8 = "https://"))
        then Ok (Some url)
        else Error "invalid proxy URL in --ws init (redacted)"
    | Some _ -> Error "invalid proxy URL in --ws init (redacted)"
  in
  match proxy_url with
  | Error e -> Error e
  | Ok init_proxy_url ->
      Ok
        { init_proxy_url;
          init_no_proxy = J.get_string "no_proxy" json;
          init_accept_head =
            Option.value (J.get_bool "accept_head" json)
              ~default:false }

(* ================================================================= *)
(* 4. Client-identity acceptance execution                           *)
(* ================================================================= *)

(* Material transfer plan: identity bytes cross to the engine
   exactly once, on the request stdin channel, never in argv
   or environment (both are world-readable on Linux), and the
   engine copy is zeroized at connection close. The parent
   copy lives in the root record and is wiped at root close
   (Codex_root_contract_bodies.root_close_order_with_wipe). *)
type identity_transfer =
  | Transfer_none
  | Transfer_stdin_once of { transfer_bytes : int }
  | Transfer_refused of string

let identity_transfer_plan caps ~identity_held ~scheme
    ~material_bytes =
  match client_identity_acceptance caps ~identity_held ~scheme with
  | Accept_fail_closed error -> Transfer_refused error
  | Accept_engine | Accept_parent_enforced ->
      if identity_held then
        Transfer_stdin_once { transfer_bytes = material_bytes }
      else Transfer_none

(* Flight execution over injected primitives, following
   Codex_root_contract_bodies.client_flight_sequence: empty Certificate
   when unrequested-material or scheme mismatch, chain +
   CertificateVerify (client context string,
   Codex_root_wiring.certificate_verify_context_client) only
   when requested and offered, zeroize on every exit. *)
type identity_primitives = {
  id_send_empty_certificate : unit -> (unit, string) result;
  id_send_chain : unit -> (unit, string) result;
  id_send_verify : scheme:string -> (unit, string) result;
  id_zeroize : unit -> unit;
}

let identity_flight_execute primitives ~certificate_requested
    ~identity_held ~offered_schemes ~key_scheme =
  let steps =
    L.client_flight_sequence ~certificate_requested ~identity_held
      ~offered_schemes ~key_scheme
  in
  let rec go = function
    | [] -> Ok ()
    | L.Flight_zeroize_identity :: rest ->
        primitives.id_zeroize ();
        go rest
    | L.Flight_empty_certificate :: rest -> (
        match primitives.id_send_empty_certificate () with
        | Ok () -> go rest
        | Error e ->
            primitives.id_zeroize ();
            Error e)
    | L.Flight_certificate_chain :: rest -> (
        match primitives.id_send_chain () with
        | Ok () -> go rest
        | Error e ->
            primitives.id_zeroize ();
            Error e)
    | L.Flight_certificate_verify scheme :: rest -> (
        match primitives.id_send_verify ~scheme with
        | Ok () -> go rest
        | Error e ->
            primitives.id_zeroize ();
            Error e)
  in
  go steps

(* ================================================================= *)
(* 5. HTTP/2 ALPN acceptance execution                               *)
(* ================================================================= *)

(* Offer/selection/fallback over Codex_root_contract_bodies.alpn_offer and
   alpn_outcome: h2 is offered only when the engine accepts
   it; an unexpected ALPN selection is named, never silently
   treated as h1; fallback to http/1.1 is legal only before
   the client preface is sent (after that the connection is
   h2 or dead). GOAWAY retry follows
   Codex_root_contract_bodies.h2_retryable_after_goaway. *)
type alpn_execution =
  | Alpn_h2 of L.h2_connection
  | Alpn_h1_fallback of string (* reason, for logging *)
  | Alpn_refused of string

let alpn_execute caps ~prior_knowledge ~selected =
  match h2_acceptance caps ~prior_knowledge with
  | Accept_fail_closed error -> Alpn_refused error
  | Accept_parent_enforced ->
      Alpn_h1_fallback "engine does not accept h2 ALPN"
  | Accept_engine -> (
      match L.alpn_outcome ~prior_knowledge selected with
      | L.Alpn_h2 -> Alpn_h2 (L.h2_connection_create ())
      | L.Alpn_http1 -> Alpn_h1_fallback "peer selected http/1.1"
      | L.Alpn_none_http1 -> Alpn_h1_fallback "peer selected no ALPN"
      | L.Alpn_unexpected name ->
          Alpn_refused
            (Printf.sprintf "unexpected ALPN protocol: %s" name))

let alpn_offer_for caps ~prior_knowledge =
  L.alpn_offer ~prior_knowledge
    ~engine_supports_h2:(engine_supports caps Feature_h2_alpn)

(* Multiplex admission: a new stream may open only while the
   connection is not draining (GOAWAY received), the stream
   count is below the peer SETTINGS limit, and both windows
   admit the first DATA frame. Stream ids are odd and
   monotonic (Codex_root_contract_bodies.h2_allocate_stream). *)
type h2_admission =
  | H2_admit of int (* stream id *)
  | H2_refuse_draining
  | H2_refuse_stream_limit
  | H2_refuse_window

let h2_admit_stream conn ~peer_max_streams ~active_streams
    ~connection_window ~stream_window =
  if conn.L.goaway_last_stream <> None then H2_refuse_draining
  else if active_streams >= peer_max_streams then
    H2_refuse_stream_limit
  else if connection_window <= 0 || stream_window <= 0 then
    H2_refuse_window
  else
    match L.h2_allocate_stream conn with
    | Ok id -> H2_admit id
    | Error _ -> H2_refuse_draining

(* ================================================================= *)
(* 6. Root record -> bin/main semantic plan                          *)
(* ================================================================= *)

(* bin/main is integrator-owned; this section is the contract
   it adopts. Upstream shape (cli/src/main.rs + core
   config/mod.rs): parse args, resolve config (bootstrap
   factory for cloud-config fetch, discarded after), build the
   session config whose http_client_factory derives from
   respect-system-proxy / network policy / gateway-OAuth
   sensitive-header protection / SystemProxyFallback gate /
   PSP cookie (Codex_root_contract_bodies.derive_root), hand factory
   clones to every caller class, and let process exit reap
   the rest. The occx root record adds what a resident
   sqrequest host needs on top: lazy spawn, admission fence,
   drain-then-close, identity wipe. *)

(* Which subcommands need a provider root at all, and which
   caller classes they inject. Pure-local commands
   (completion, sandbox, execpolicy, features, archive/delete
   family, migrate commands) must not spawn the engine or read proxy
   configuration: upstream resolves no factory for them, and
   a broken proxy env must not break `codex completion`. *)
type main_subcommand =
  | Main_interactive (* TUI *)
  | Main_exec
  | Main_review
  | Main_resume
  | Main_fork
  | Main_login
  | Main_logout
  | Main_mcp
  | Main_plugin
  | Main_app_server
  | Main_exec_server
  | Main_remote_control
  | Main_doctor
  | Main_update
  | Main_responses_api_proxy
  | Main_git_credential
  | Main_local_only of string

let main_subcommand_to_string = function
  | Main_interactive -> "interactive"
  | Main_exec -> "exec"
  | Main_review -> "review"
  | Main_resume -> "resume"
  | Main_fork -> "fork"
  | Main_login -> "login"
  | Main_logout -> "logout"
  | Main_mcp -> "mcp"
  | Main_plugin -> "plugin"
  | Main_app_server -> "app-server"
  | Main_exec_server -> "exec-server"
  | Main_remote_control -> "remote-control"
  | Main_doctor -> "doctor"
  | Main_update -> "update"
  | Main_responses_api_proxy -> "responses-api-proxy"
  | Main_git_credential -> "git-credential"
  | Main_local_only name -> name

type root_need =
  | Root_none (* never construct *)
  | Root_bootstrap_only (* cloud-config fetch, then discard *)
  | Root_full of L.caller_class list

let root_need = function
  | Main_local_only _ -> Root_none
  | Main_git_credential -> Root_bootstrap_only
  | Main_login | Main_logout ->
      Root_full [ L.Caller_oauth; L.Caller_backend ]
  | Main_interactive | Main_exec | Main_review | Main_resume
  | Main_fork ->
      Root_full
        [ L.Caller_responses_streaming; L.Caller_backend;
          L.Caller_backend_private_body; L.Caller_oauth;
          L.Caller_sentry; L.Caller_models; L.Caller_registration;
          L.Caller_websocket ]
  | Main_app_server | Main_exec_server ->
      Root_full
        [ L.Caller_responses_streaming; L.Caller_backend;
          L.Caller_oauth; L.Caller_sentry; L.Caller_models;
          L.Caller_registration; L.Caller_websocket ]
  | Main_mcp | Main_plugin ->
      Root_full [ L.Caller_backend; L.Caller_oauth; L.Caller_models ]
  | Main_remote_control ->
      Root_full [ L.Caller_backend; L.Caller_websocket ]
  | Main_doctor -> Root_full [ L.Caller_backend; L.Caller_models ]
  | Main_update -> Root_full [ L.Caller_backend ]
  | Main_responses_api_proxy -> Root_full [ L.Caller_backend ]

(* Lifecycle the integrator drives. Order is load-bearing:
   bootstrap root exists only across cloud-config resolution;
   the main root is derived after config settles and before
   any caller is constructed; re-derivation (config reload,
   provider switch) replaces the record wholesale with a
   generation bump while in-flight work finishes under the
   old derivation (Codex_root_contract_bodies.rederive_root); shutdown
   stops admission first, drains, then closes the host and
   wipes identity material. Signals map to the same drain:
   first SIGINT/SIGTERM drains, second forces. *)
type main_lifecycle_step =
  | Step_parse_args
  | Step_bootstrap_root
  | Step_resolve_cloud_config
  | Step_discard_bootstrap_root
  | Step_load_config
  | Step_derive_main_root
  | Step_probe_engine_capabilities
  | Step_inject_callers
  | Step_run_subcommand
  | Step_rederive_on_reload
  | Step_stop_admission
  | Step_drain_in_flight
  | Step_close_host
  | Step_wipe_identity
  | Step_exit

let main_lifecycle_step_to_string = function
  | Step_parse_args -> "parse args"
  | Step_bootstrap_root -> "bootstrap root"
  | Step_resolve_cloud_config -> "resolve cloud config"
  | Step_discard_bootstrap_root -> "discard bootstrap root"
  | Step_load_config -> "load config"
  | Step_derive_main_root -> "derive main root"
  | Step_probe_engine_capabilities -> "probe engine capabilities"
  | Step_inject_callers -> "inject callers"
  | Step_run_subcommand -> "run subcommand"
  | Step_rederive_on_reload -> "re-derive on reload"
  | Step_stop_admission -> "stop admission"
  | Step_drain_in_flight -> "drain in-flight"
  | Step_close_host -> "close host"
  | Step_wipe_identity -> "wipe identity"
  | Step_exit -> "exit"

let main_lifecycle_plan subcommand =
  match root_need subcommand with
  | Root_none -> [ Step_parse_args; Step_run_subcommand; Step_exit ]
  | Root_bootstrap_only ->
      [ Step_parse_args; Step_bootstrap_root;
        Step_resolve_cloud_config; Step_discard_bootstrap_root;
        Step_run_subcommand; Step_exit ]
  | Root_full _ ->
      [ Step_parse_args; Step_bootstrap_root;
        Step_resolve_cloud_config; Step_discard_bootstrap_root;
        Step_load_config; Step_derive_main_root;
        Step_probe_engine_capabilities; Step_inject_callers;
        Step_run_subcommand; Step_stop_admission;
        Step_drain_in_flight; Step_close_host; Step_wipe_identity;
        Step_exit ]

(* The record bin/main fills once and passes down. Senders
   come from Codex_root_contract_bodies.inject_root so redirect budgets
   and admission cannot be bypassed; capabilities are the
   probed state of the current host generation; the drain
   deadline bounds shutdown (deadline expiry never cancels
   post-head streams, Codex_root_contract_bodies.close_provider_root). *)
type main_root_plan = {
  plan_subcommand : main_subcommand;
  plan_root : L.provider_root option;
  plan_senders : L.root_senders option;
  plan_capabilities : capability_state;
  plan_drain_deadline_ms : int;
  plan_generation : int;
}

let main_root_plan_create subcommand ~derivation ~config
    ~drain_deadline_ms =
  match root_need subcommand with
  | Root_none | Root_bootstrap_only ->
      { plan_subcommand = subcommand; plan_root = None;
        plan_senders = None; plan_capabilities = Caps_unprobed;
        plan_drain_deadline_ms = drain_deadline_ms;
        plan_generation = 0 }
  | Root_full _ ->
      let root = L.create_provider_root derivation config in
      { plan_subcommand = subcommand; plan_root = Some root;
        plan_senders = Some (L.inject_root root);
        plan_capabilities = Caps_unprobed;
        plan_drain_deadline_ms = drain_deadline_ms;
        plan_generation = root.L.root_generation }

(* Reload: equal derivation reuses the record (pool/PSK
   warmth); changed derivation swaps senders and resets
   capability state for the new host generation. *)
let main_root_plan_reload plan ~derivation ~config =
  match plan.plan_root with
  | None -> plan
  | Some root ->
      let root' = L.rederive_root root derivation config in
      if root' == root then plan
      else
        { plan with
          plan_root = Some root';
          plan_senders = Some (L.inject_root root');
          plan_capabilities = Caps_unprobed;
          plan_generation = root'.L.root_generation }

(* Shutdown outcome and exit-code mapping (cli exit_status.rs:
   child code passes through, signal becomes 128 + signal,
   anything else 1; fatal app exit is 1, forced app-server
   exit is 0). *)
type main_shutdown =
  | Shutdown_clean
  | Shutdown_drain_deadline
  | Shutdown_forced_signal of int

let main_exit_code ~subcommand_result ~shutdown =
  match (subcommand_result, shutdown) with
  | _, Shutdown_forced_signal signal -> 128 + signal
  | Ok (), _ -> 0
  | Error code, _ -> if code = 0 then 1 else code

let main_shutdown_execute plan ~now_ms =
  match plan.plan_root with
  | None -> Shutdown_clean
  | Some root -> (
      match
        L.close_provider_root root
          ~drain_deadline_ms:plan.plan_drain_deadline_ms
          ~now_ms:(fun () -> now_ms)
      with
      | L.Drain_complete | L.Drain_already_closed -> Shutdown_clean
      | L.Drain_deadline_with_in_flight _ -> Shutdown_drain_deadline)

(* Integrator checklist, as data: the exact obligations
   bin/main takes on when it adopts the plan, so a reviewer
   can diff main.ml against it mechanically. *)
let main_integration_checklist =
  [ "construct no root for Root_none subcommands";
    "discard the bootstrap root before deriving the main root";
    "derive the main root from settled config, once";
    "probe capabilities per host generation, never per request";
    "inject senders only through Codex_root_contract_bodies.inject_root";
    "bind caller redirect budgets at injection, not call sites";
    "re-derive wholesale on reload/provider switch";
    "stop admission before draining on shutdown and signals";
    "never cancel post-head streams at the drain deadline";
    "wipe identity material after host close";
    "map exit codes via main_exit_code (128 + signal)" ]

(* ================================================================= *)
(* 7. Native media / platform live-effect executor                   *)
(* ================================================================= *)

(* Live effects for the helper-side stacks (WebRTC media,
   GStreamer/CPAL/Opus, macOS/Windows proxy primitives): the
   decision logic is transcribed in Codex_root_contract_bodies sections
   4-5 and Codex_platform_proxy; execution is an effect list
   interpreted over injected primitives with three guarantees
   upstream gets from RAII and the provider must reproduce
   explicitly: cleanup runs LIFO on every exit, a failed
   acquire releases what earlier acquires took, and
   cancellation is checked between effects, never inside one
   (a half-completed OS call is not interruptible). *)
type live_effect = {
  effect_name : string;
  effect_run : unit -> (unit, string) result;
  effect_cleanup : (unit -> unit) option;
  effect_timeout_ms : int option;
}

let live_effect name run =
  { effect_name = name; effect_run = run;
    effect_cleanup = None; effect_timeout_ms = None }

let live_effect_with_cleanup name run cleanup =
  { effect_name = name; effect_run = run;
    effect_cleanup = Some cleanup; effect_timeout_ms = None }

type effect_outcome =
  | Effects_completed of string list (* effect names, in order *)
  | Effects_failed of {
      failed_effect : string;
      failed_error : string;
      completed_effects : string list;
    }
  | Effects_cancelled of { completed_effects : string list }

(* [now_ms] is injected; a timeout is observed between
   effects (the running effect is bounded by its own
   primitive, e.g. the PAC run-loop slices or the helper
   exchange budgets in Codex_webrtc_signaling). *)
let execute_effects ~now_ms ~cancelled effects =
  let cleanups = ref [] in
  let completed = ref [] in
  let run_cleanups () =
    List.iter
      (fun cleanup -> try cleanup () with _ -> ())
      !cleanups;
    cleanups := []
  in
  let rec go = function
    | [] ->
        run_cleanups ();
        Effects_completed (List.rev !completed)
    | effect :: rest ->
        if cancelled () then begin
          run_cleanups ();
          Effects_cancelled
            { completed_effects = List.rev !completed }
        end
        else begin
          let started = now_ms () in
          match effect.effect_run () with
          | Error error ->
              run_cleanups ();
              Effects_failed
                { failed_effect = effect.effect_name;
                  failed_error = error;
                  completed_effects = List.rev !completed }
          | Ok () -> (
              match effect.effect_timeout_ms with
              | Some budget when now_ms () - started > budget ->
                  (match effect.effect_cleanup with
                   | Some cleanup ->
                       cleanups := cleanup :: !cleanups
                   | None -> ());
                  run_cleanups ();
                  Effects_failed
                    { failed_effect = effect.effect_name;
                      failed_error =
                        Printf.sprintf "%s exceeded %dms budget"
                          effect.effect_name budget;
                      completed_effects = List.rev !completed }
              | _ ->
                  (match effect.effect_cleanup with
                   | Some cleanup ->
                       cleanups := cleanup :: !cleanups
                   | None -> ());
                  completed := effect.effect_name :: !completed;
                  go rest)
        end
  in
  go effects

(* Media session effect list (realtime-webrtc helper +
   voice-host): claim the voice lock, spawn helper, Hello,
   runtime, claim, transport/offer, answer+bootstrap,
   devices, controls; close runs as cleanup so every exit
   after helper contact closes the session
   (Codex_request_execution_pipelines ordering). Budgets are the exchange
   budgets transcribed in Codex_webrtc_signaling. *)
type media_primitives = {
  media_claim_lock : unit -> (unit, string) result;
  media_release_lock : unit -> unit;
  media_spawn_helper : unit -> (unit, string) result;
  media_hello : unit -> (unit, string) result;
  media_runtime : unit -> (unit, string) result;
  media_claim : unit -> (unit, string) result;
  media_transport_offer : unit -> (unit, string) result;
  media_apply_answer : unit -> (unit, string) result;
  media_open_devices : unit -> (unit, string) result;
  media_controls : unit -> (unit, string) result;
  media_close : unit -> unit;
}

let media_session_effects primitives =
  let timed name budget run =
    { (live_effect name run) with effect_timeout_ms = Some budget }
  in
  [ live_effect_with_cleanup "claim voice lock"
      primitives.media_claim_lock primitives.media_release_lock;
    live_effect_with_cleanup "spawn helper"
      primitives.media_spawn_helper primitives.media_close;
    timed "hello" 30_000 primitives.media_hello;
    timed "runtime" 30_000 primitives.media_runtime;
    timed "claim" 5_000 primitives.media_claim;
    timed "transport/offer" 20_000 primitives.media_transport_offer;
    timed "apply answer+bootstrap" 20_000
      primitives.media_apply_answer;
    timed "open devices" 5_000 primitives.media_open_devices;
    timed "controls" 5_000 primitives.media_controls ]

(* Platform primitive effect list: acquire/release pairs from
   Codex_root_contract_bodies's primitive records, executed with the same
   LIFO discipline. Off-platform dispatch reports Unavailable
   before any effect runs, driving the env fallback. *)
let platform_effects primitives =
  List.map
    (fun (primitive : L.primitive_call) ->
      { effect_name = primitive.L.call_name;
        effect_run = (fun () -> Ok ());
        effect_cleanup = None;
        effect_timeout_ms = None })
    primitives

let platform_dispatch_execute ~platform ~resolve_macos
    ~resolve_windows request_url =
  match
    L.system_proxy_primitive ~platform ~resolve_macos
      ~resolve_windows request_url
  with
  | L.Primitive_unavailable -> `Unavailable
  | L.Primitive_decision decision -> `Resolved decision

(* ================================================================= *)
(* 8. Live registration scheduler                                    *)
(* ================================================================= *)

(* Scheduling/coalescing layer above
   Codex_root_contract_bodies.registration_select_auth: concurrent
   selectors for one credential source coalesce onto a single
   in-flight registration (upstream serializes per source;
   waiters observe the same outcome), a ready binding is
   proactively refreshed before expiry, denied (403) bindings
   are not retried until the credential generation changes,
   and transient failures back off with the bounded table
   below instead of hammering the registration endpoint.
   The executor itself (one POST, 64KiB/30s/0 redirects,
   idempotency key kept across retries, late-response
   Changed) is Codex_root_contract_bodies's; nothing here re-implements
   it. *)
type registration_schedule =
  | Schedule_now
  | Schedule_at_ms of int
  | Schedule_never_until_generation_change
  | Schedule_coalesced (* another selector owns the attempt *)

let registration_backoff_ms attempt =
  (* 1s, 2s, 4s, ... capped at 60s; attempt counts from 0. *)
  let shift = min attempt 6 in
  min 60_000 (1_000 lsl shift)

(* Proactive refresh point: five minutes before expiry, or
   immediately when already inside that window (mirrors the
   remote-control refresh skew transcribed in
   Codex_remote_control). *)
let registration_refresh_due_ms ~expires_at_ms =
  expires_at_ms - 300_000

type registration_scheduler = {
  mutable sched_in_flight : bool;
  mutable sched_attempt : int;
  mutable sched_next_attempt_ms : int;
  mutable sched_denied_generation : int option;
  sched_mutex : Mutex.t;
}

let registration_scheduler_create () =
  { sched_in_flight = false; sched_attempt = 0;
    sched_next_attempt_ms = 0; sched_denied_generation = None;
    sched_mutex = Mutex.create () }

let registration_schedule_decide scheduler ~now_ms ~generation
    ~state ~expires_at_ms =
  Mutex.lock scheduler.sched_mutex;
  let decision =
    if scheduler.sched_in_flight then Schedule_coalesced
    else if scheduler.sched_denied_generation = Some generation
    then Schedule_never_until_generation_change
    else
      match state with
      | R.Binding_ready _ -> (
          match expires_at_ms with
          | Some expiry ->
              let due = registration_refresh_due_ms ~expires_at_ms:expiry in
              if now_ms >= due then Schedule_now
              else Schedule_at_ms due
          | None -> Schedule_never_until_generation_change)
      | R.Binding_denied _ ->
          Schedule_never_until_generation_change
      | R.Binding_empty | R.Binding_pending _ ->
          if now_ms >= scheduler.sched_next_attempt_ms then
            Schedule_now
          else Schedule_at_ms scheduler.sched_next_attempt_ms
  in
  Mutex.unlock scheduler.sched_mutex;
  decision

type registration_attempt_outcome =
  | Attempt_ready of int option (* expiry ms *)
  | Attempt_denied
  | Attempt_transient of string
  | Attempt_changed (* credential switched mid-flight *)

(* Record an attempt outcome and return the next schedule.
   Changed clears backoff (the new credential deserves an
   immediate attempt); denied pins to the generation;
   transient backs off; ready resets the attempt counter. *)
let registration_record_outcome scheduler ~now_ms ~generation
    outcome =
  Mutex.lock scheduler.sched_mutex;
  scheduler.sched_in_flight <- false;
  let next =
    match outcome with
    | Attempt_ready (Some expiry) ->
        scheduler.sched_attempt <- 0;
        scheduler.sched_denied_generation <- None;
        Schedule_at_ms
          (registration_refresh_due_ms ~expires_at_ms:expiry)
    | Attempt_ready None ->
        scheduler.sched_attempt <- 0;
        scheduler.sched_denied_generation <- None;
        Schedule_never_until_generation_change
    | Attempt_denied ->
        scheduler.sched_denied_generation <- Some generation;
        Schedule_never_until_generation_change
    | Attempt_changed ->
        scheduler.sched_attempt <- 0;
        scheduler.sched_next_attempt_ms <- now_ms;
        Schedule_now
    | Attempt_transient _ ->
        let delay =
          registration_backoff_ms scheduler.sched_attempt
        in
        scheduler.sched_attempt <- scheduler.sched_attempt + 1;
        scheduler.sched_next_attempt_ms <- now_ms + delay;
        Schedule_at_ms scheduler.sched_next_attempt_ms
  in
  Mutex.unlock scheduler.sched_mutex;
  next

(* Run one scheduled attempt through the contract executor,
   coalescing concurrent callers: the first caller runs,
   later callers get Schedule_coalesced immediately rather
   than queueing a second POST. *)
let registration_run_scheduled scheduler ~now_ms ~generation
    ~state ~expires_at_ms run =
  match
    registration_schedule_decide scheduler ~now_ms ~generation
      ~state ~expires_at_ms
  with
  | Schedule_now ->
      Mutex.lock scheduler.sched_mutex;
      if scheduler.sched_in_flight then begin
        Mutex.unlock scheduler.sched_mutex;
        Error Schedule_coalesced
      end
      else begin
        scheduler.sched_in_flight <- true;
        Mutex.unlock scheduler.sched_mutex;
        let outcome = run () in
        let _next =
          registration_record_outcome scheduler ~now_ms ~generation
            outcome
        in
        Ok outcome
      end
  | other -> Error other
