(* Upstream unit-test assertion-semantics pins for the
   remaining http-client slice claimed by this partition:
   tls_backend_fallback_tests (7 fns),
   route_aware_tls_fallback_tests (8), custom_ca inline
   tests (5), custom_ca_tls_tests (1), native_roots_tests
   (2), windows_tls_tests (1), tests/ca_env.rs (10) and
   client.rs trace-header test (1): 35 cases, a separate
   series beside the earlier unit series, same convention.
   Input -> output/state/error semantics only; no upstream
   test code is transcribed.

   Lion four-class split of the 35:
   - pure semantic (A): retryable-negotiation recognition
     and certificate veto over the error source chain,
     rustls destination/route cache bounds and eviction,
     CA env selection, PEM bundle acceptance/rejection and
     hint wording, traceparent injection/extraction;
   - mock IO (B): pool execution over injected hop outcomes
     (attempt counts, replayed bodies, backend sequence),
     real temp CA files read fresh per build, real threads
     coalescing one native-roots load;
   - blocked (C): sub-arms only -- real rustls/native-tls/
     Schannel/platform-verifier handshakes as oracle
     (hostname validation under a custom intermediate,
     Windows self-signed rejection, TLS 1.3 and
     TLS-intercepting-proxy posts, subprocess env isolation
     for ca_env; env is injected and files are real), the
     verdicts those handshakes feed (certificate veto,
     fresh-file errors, CA selection forcing rustls) are
     pinned here;
   - implementation detail (D): which destination a full
     cache evicts (HashSet order upstream; oldest here),
     log layout beyond asserted substrings.

   Negative probes ride inside the checks, fail-open
   first: a certificate marker anywhere in the chain
   vetoes fallback, a cached rustls destination never
   retries against itself, a non-replayable body is never
   resent, an empty/malformed CA bundle never builds, a
   custom CA never selects the Windows platform verifier,
   a panicking roots load never poisons later reads. *)

module P = Codex_config.Codex_config_route_aware_client_pool
module Live = P.Live
module Eff = Codex_config.Codex_config_ecma_regexp_json_rendering
module Ca = Codex_config.Codex_config_custom_ca_native_roots

let total = ref 0
let failures = ref 0

let check name ok =
  incr total;
  if not ok then begin
    incr failures;
    Printf.printf "FAIL %s\n%!" name
  end

let contains haystack needle =
  let n = String.length haystack and m = String.length needle in
  let rec go i =
    i + m <= n && (String.sub haystack i m = needle || go (i + 1))
  in
  m = 0 || go 0

(* ---------- tls_backend_fallback_tests (7) ---------- *)

let () =
  let cases =
    [ ("client error (Connect): bad protocol version", true);
      ("BAD PROTOCOL VERSION", true);
      ( "error:0A00042E:SSL routines:ssl3_read_bytes:tlsv1 alert \
         protocol version",
        true );
      ("TLSV1 ALERT PROTOCOL VERSION", true);
      ("The function requested is not supported. (os error -2146893054)", true);
      ("Schannel protocol error 0x80090302", true);
      ("SCHANNEL PROTOCOL ERROR 0X80090302", true);
      ("certificate validation failed: bad protocol version", false);
      ("bad protocol version: certificate has expired", false);
      ("certificate validation failed: tlsv1 alert protocol version", false);
      ("tlsv1 alert protocol version: certificate has expired", false);
      ("certificate validation failed (os error -2146893054)", false);
      ("certificate validation failed: 0x80090302", false);
      ("unknown issuer", false); ("self-signed certificate", false);
      ("hostname mismatch", false); ("connection refused", false);
      ("connection reset", false); ("dns lookup failed", false);
      ("tls handshake failed", false); ("unsupported protocol", false);
      ("wrong version number", false);
      ("The function requested is not supported.", false);
      ( "The client and server cannot communicate. (os error \
         -2146893007)",
        false );
      ("operation timed out", false);
      ("407 Proxy Authentication Required", false) ]
  in
  check "recognizes_platform_tls_protocol_negotiation_failures"
    (List.for_all
       (fun (message, expected) ->
         Eff.has_retryable_tls_error_chain [ (message, None) ] = expected)
       cases)

let () =
  check "recognizes_schannel_protocol_version_error_codes"
    (Eff.has_retryable_tls_error_chain
       [ ("", Some Eff.schannel_protocol_version_error) ]
     && not
          (Eff.has_retryable_tls_error_chain [ ("", Some (-2146893007)) ]))

let () =
  check "certificate_errors_in_source_never_enable_fallback"
    (List.for_all
       (fun message ->
         not
           (Eff.has_retryable_tls_error_chain
              [ ("client error (Connect)", None); (message, None) ]))
       [ "certificate verification failed: bad protocol version";
         "certificate verification failed: tlsv1 alert protocol version";
         "certificate verification failed (os error -2146893054)";
         "certificate verification failed: 0x80090302" ])

let proxy_route url = Live.Proxy { url; no_proxy = None }

let () =
  let pool =
    P.pool_with_tls_backend_fallback (P.route_pool_new Live.Reqwest_default)
  in
  P.pool_remember_rustls pool "https://mcp.example.com/first" Live.Direct;
  check "rustls_fallback_scoped_to_origin_and_route"
    ([ P.pool_requires_rustls pool "https://mcp.example.com/first" Live.Direct;
       P.pool_requires_rustls pool "https://mcp.example.com/second" Live.Direct;
       P.pool_requires_rustls pool "https://another.example.com/first" Live.Direct;
       P.pool_requires_rustls pool "https://mcp.example.com:8443/first" Live.Direct;
       P.pool_requires_rustls pool "https://mcp.example.com/first"
         (proxy_route "http://proxy.example.com");
       P.pool_requires_rustls pool "http://mcp.example.com/first" Live.Direct ]
     = [ true; true; false; false; false; false ])

let () =
  let pool =
    P.pool_with_tls_backend_fallback (P.route_pool_new Live.Reqwest_default)
  in
  P.pool_remember_rustls pool "https://first.example.com" Live.Direct;
  P.pool_remember_rustls pool "https://second.example.com" Live.Direct;
  check "cached_rustls_clients_reused_for_same_route"
    (P.pool_requires_rustls pool "https://first.example.com" Live.Direct
     && P.pool_requires_rustls pool "https://second.example.com" Live.Direct
     && P.pool_rustls_client_for_route pool Live.Direct
     && List.length pool.P.rp_rustls_routes = 1)

let () =
  let pool =
    P.pool_with_tls_backend_fallback (P.route_pool_new Live.Reqwest_default)
  in
  for index = 0 to Eff.max_cached_rustls_destinations do
    P.pool_remember_rustls pool
      (Printf.sprintf "https://mcp-%d.example.com" index)
      Live.Direct
  done;
  check "cached_rustls_destinations_bounded_sharing_route_client"
    (List.length pool.P.rp_rustls_origins
     = Eff.max_cached_rustls_destinations
     && List.length pool.P.rp_rustls_routes = 1)

let () =
  let pool =
    P.pool_with_tls_backend_fallback (P.route_pool_new Live.Reqwest_default)
  in
  for index = 0 to Eff.max_cached_rustls_destinations do
    P.pool_remember_rustls pool
      (Printf.sprintf "https://mcp-%d.example.com" index)
      (proxy_route (Printf.sprintf "http://proxy-%d.example.com" index))
  done;
  check "evicting_destination_removes_unshared_route_client"
    (List.length pool.P.rp_rustls_origins
     = Eff.max_cached_rustls_destinations
     && List.length pool.P.rp_rustls_routes
        = Eff.max_cached_rustls_destinations
     && List.for_all
          (fun (_origin, route) -> List.mem route pool.P.rp_rustls_routes)
          pool.P.rp_rustls_origins)

(* ---------- route_aware_tls_fallback_tests (8) ---------- *)

(* Drive the production pool execution with injected hop
   outcomes: the native backend always fails protocol
   negotiation; the rustls backend follows [rustls]. *)
let run_tls_pool pool ~url ~body ~private_body ~replayable ~rustls =
  let attempts = ref 0 in
  let bodies = ref [] in
  let backends = ref [] in
  let send built _route backend _manual =
    incr attempts;
    bodies := !bodies @ [ Option.value built.P.br_body ~default:"" ];
    backends := !backends @ [ backend ];
    match backend with
    | P.Tls_transport_default ->
        let message =
          "client error (Connect): bad protocol version for url (" ^ url
          ^ ")"
        in
        P.Hop_connect_error
          ( P.Rr_request
              { P.rhe_message = message; P.rhe_status = None;
                P.rhe_is_connect = true; P.rhe_is_timeout = false;
                P.rhe_url = Some url },
            [ ("bad protocol version", None) ],
            { P.hf_is_timeout = false; P.hf_is_connect = true;
              P.hf_status = None } )
    | P.Tls_rustls_fallback -> rustls built
  in
  let draft =
    { (P.draft_from_request ~method_:"POST" ~url ~headers:[] ~body)
      with
      P.rd_private_body = private_body;
      P.rd_body_replayable = replayable;
      P.rd_body_streaming = not replayable }
  in
  let result =
    P.pool_execute pool ~policy:P.network_policy_unmanaged ~draft
      ~now_ms:(fun () -> 0)
      ~resolve_route:(fun _ -> Ok Live.Direct)
      ~socket_identity:None
      ~build:(fun _decision _route -> Ok ())
      ~send
      ~windows_retry:(fun _replay _route _backend error ->
        P.Hop_error
          ( error, [],
            { P.hf_is_timeout = false; P.hf_is_connect = true;
              P.hf_status = None } ))
      ~rustls_retry:(P.pool_rustls_retry_handler pool ~send)
      ~redirect_next:(fun status built headers replay ->
        P.redirect_next_request ~status ~request:built ~headers ~replay)
      ()
  in
  (result, !attempts, !bodies, !backends)

let rustls_reject _built =
  P.Hop_connect_error
    ( P.Rr_request
        { P.rhe_message = "tlsv1 alert protocol version";
          P.rhe_status = None; P.rhe_is_connect = true;
          P.rhe_is_timeout = false; P.rhe_url = None },
      [ ("tlsv1 alert protocol version", None) ],
      { P.hf_is_timeout = false; P.hf_is_connect = true;
        P.hf_status = None } )

let rustls_ok status _built =
  let headers =
    match P.header_value "ok" with
    | Some value -> [ { P.he_name = "x-body"; P.he_value = value } ]
    | None -> []
  in
  P.Hop_response (status, headers)

let fallback_pool () =
  P.pool_with_tls_backend_fallback (P.route_pool_new Live.Reqwest_default)

let () =
  let pool = P.route_pool_new Live.Reqwest_default in
  let result, attempts, _, _ =
    run_tls_pool pool ~url:"https://mcp.example.com/mcp" ~body:None
      ~private_body:false ~replayable:true ~rustls:rustls_reject
  in
  check "default_pool_does_not_retry_native_tls_failure"
    (attempts = 1
     &&
     match result with
     | Error error -> P.route_request_error_is_connect error
     | Ok _ -> false)

let () =
  let pool = fallback_pool () in
  let url = "https://mcp.example.com/mcp" in
  let result, attempts, _, _ =
    run_tls_pool pool ~url ~body:(Some "mcp-initialize")
      ~private_body:false ~replayable:true ~rustls:rustls_reject
  in
  check "retries_native_tls_failure_once_with_rustls"
    (attempts = 2
     && (match result with
         | Error error -> P.route_request_error_is_connect error
         | Ok _ -> false)
     && not (P.pool_requires_rustls pool url Live.Direct)
     && not (P.pool_rustls_client_for_route pool Live.Direct))

let () =
  let pool = fallback_pool () in
  P.pool_remember_rustls pool "https://another-mcp.example.com/mcp"
    Live.Direct;
  let _result, attempts, _, _ =
    run_tls_pool pool ~url:"https://mcp.example.com/mcp" ~body:None
      ~private_body:false ~replayable:true ~rustls:rustls_reject
  in
  check "retries_native_tls_failure_after_another_caches_rustls"
    (attempts = 2)

let () =
  let pool = fallback_pool () in
  let url = "https://mcp.example.com/mcp" in
  P.pool_remember_rustls pool url Live.Direct;
  let result, attempts, _, backends =
    run_tls_pool pool ~url ~body:None ~private_body:false ~replayable:true
      ~rustls:rustls_reject
  in
  check "does_not_retry_cached_rustls_tls_failure"
    (attempts = 1 && backends = [ P.Tls_rustls_fallback ]
     &&
     match result with
     | Error error -> P.route_request_error_is_connect error
     | Ok _ -> false)

let replay_scenario private_body =
  let pool = fallback_pool () in
  let url = "https://mcp.example.com/mcp" in
  P.pool_remember_rustls pool "https://another-mcp.example.com/mcp"
    Live.Direct;
  let pre = not (P.pool_requires_rustls pool url Live.Direct) in
  let body = if private_body then "private-initialize" else "mcp-initialize" in
  let status = if private_body then 307 else 200 in
  let first, attempts1, bodies1, _ =
    run_tls_pool pool ~url ~body:(Some body) ~private_body
      ~replayable:true ~rustls:(rustls_ok status)
  in
  let remembered = P.pool_requires_rustls pool url Live.Direct in
  let second, attempts2, bodies2, backends2 =
    run_tls_pool pool ~url ~body:(Some "mcp-tool-call")
      ~private_body:false ~replayable:true ~rustls:(rustls_ok 200)
  in
  pre && attempts1 = 2 && attempts2 = 1 && remembered
  && bodies1 @ bodies2 = [ body; body; "mcp-tool-call" ]
  && backends2 = [ P.Tls_rustls_fallback ]
  && (match first with Ok (s, _) -> s = status | Error _ -> false)
  && match second with Ok (200, _) -> true | _ -> false

let () =
  check "successful_rustls_fallback_replays_and_reuses"
    (replay_scenario false)

let () =
  check "private_body_recovers_with_rustls_without_redirect"
    (replay_scenario true)

let () =
  let pool = fallback_pool () in
  let _result, attempts, _, _ =
    run_tls_pool pool
      ~url:"https://mcp.example.com/certificate/hostname/expired/revoked/mcp"
      ~body:None ~private_body:false ~replayable:true
      ~rustls:rustls_reject
  in
  check "retries_when_url_contains_certificate_markers" (attempts = 2)

let () =
  let pool = fallback_pool () in
  let result, attempts, _, _ =
    run_tls_pool pool ~url:"https://mcp.example.com/mcp"
      ~body:(Some "streaming body") ~private_body:false ~replayable:false
      ~rustls:rustls_reject
  in
  check "does_not_retry_non_replayable_streaming_request"
    (attempts = 1
     && Eff.should_retry_with_rustls ~is_connect:true ~is_timeout:false
          [ ("bad protocol version", None) ]
     &&
     match result with
     | Error error -> P.route_request_error_is_connect error
     | Ok _ -> false)

(* ---------- custom CA fixtures ---------- *)

(* DER SEQUENCE wrapping a small integer; registration
   verdicts are injected, so the bundle grammar is what is
   under test. *)
let cert_pem label der_b64 =
  "-----BEGIN " ^ label ^ "-----\n" ^ der_b64 ^ "\n-----END " ^ label
  ^ "-----\n"

let cert1 = cert_pem "CERTIFICATE" "MAMCAQY="
let cert2 = cert_pem "CERTIFICATE" "MAMCAQc="

let temp_file contents =
  let path = Filename.temp_file "occx-ca-" ".pem" in
  let oc = open_out_bin path in
  output_string oc contents;
  close_out oc;
  path

let write_file path contents =
  let oc = open_out_bin path in
  output_string oc contents;
  close_out oc

let build_from_env env =
  Ca.build_reqwest_client_from_env_files ~env
    ~register:(fun _index _der -> Ok ())
    ~build:(Ok ()) ~no_proxy:true

(* ---------- custom_ca inline tests (5) ---------- *)

let () =
  check "ca_path_prefers_codex_env"
    (match
       Eff.configured_ca_bundle
         [ (Eff.codex_ca_cert_env, "/tmp/codex.pem");
           (Eff.ssl_cert_file_env, "/tmp/fallback.pem") ]
     with
     | Some bundle ->
         bundle.Eff.cab_path = "/tmp/codex.pem"
         && bundle.Eff.cab_source_env = Eff.codex_ca_cert_env
     | None -> false)

let () =
  check "ca_path_falls_back_to_ssl_cert_file"
    (match
       Eff.configured_ca_bundle
         [ (Eff.ssl_cert_file_env, "/tmp/fallback.pem") ]
     with
     | Some bundle -> bundle.Eff.cab_path = "/tmp/fallback.pem"
     | None -> false)

let () =
  check "ca_path_ignores_empty_values"
    (match
       Eff.configured_ca_bundle
         [ (Eff.codex_ca_cert_env, "");
           (Eff.ssl_cert_file_env, "/tmp/fallback.pem") ]
     with
     | Some bundle -> bundle.Eff.cab_path = "/tmp/fallback.pem"
     | None -> false)

let () =
  let path = temp_file cert1 in
  let ok =
    match
      Ca.maybe_build_rustls_config_from_env_files
        ~env:[ (Eff.codex_ca_cert_env, path) ] ~native_count:3
        ~add:(fun _index _der -> Ok ())
    with
    | Ok (Some config, _logs) ->
        config.Ca.rc_enable_sni && config.Ca.rc_store.Ca.rs_added = 1
        && config.Ca.rc_store.Ca.rs_native = 3
    | _ -> false
  in
  Sys.remove path;
  check "rustls_config_uses_custom_ca_bundle_when_configured" ok

let () =
  let path = temp_file "" in
  let ok =
    match
      Ca.maybe_build_rustls_config_from_env_files
        ~env:[ (Eff.codex_ca_cert_env, path) ] ~native_count:0
        ~add:(fun _index _der -> Ok ())
    with
    | Error (Eff.Ca_invalid_file _, _logs) -> true
    | _ -> false
  in
  Sys.remove path;
  check "rustls_config_reports_invalid_ca_file" ok

(* ---------- custom_ca_tls_tests (1) ---------- *)

let () =
  let path = temp_file cert1 in
  let bundle =
    { Eff.cab_source_env = Eff.codex_ca_cert_env; Eff.cab_path = path }
  in
  let build () =
    Ca.build_rustls_client_config_from_bundle ~native_count:0 ~bundle
      ~add:(fun _index _der -> Ok ())
  in
  let first = build () in
  write_file path cert2;
  let replaced = build () in
  write_file path "";
  let empty = build () in
  Sys.remove path;
  let missing = build () in
  check "custom_intermediate_trust_fresh_file_reads"
    (match (first, replaced, empty, missing) with
     | ( Ok (first_config, _),
         Ok (replaced_config, _),
         Error (Eff.Ca_invalid_file _, _),
         Error (Eff.Ca_read_file _, _) ) ->
         first_config.Ca.rc_bundle_ders <> replaced_config.Ca.rc_bundle_ders
         && List.length first_config.Ca.rc_bundle_ders = 1
     | _ -> false)

(* ---------- native_roots_tests (2) ---------- *)

let () =
  let loader = Ca.native_roots_loader_new () in
  let entered = ref false in
  let release = ref false in
  let mutex = Mutex.create () in
  let cond = Condition.create () in
  let wait_until flag =
    Mutex.lock mutex;
    while not !flag do
      Condition.wait cond mutex
    done;
    Mutex.unlock mutex
  in
  let set flag =
    Mutex.lock mutex;
    flag := true;
    Condition.broadcast cond;
    Mutex.unlock mutex
  in
  let first_result = ref { Ca.rs_native = -1; Ca.rs_added = 0 } in
  let first =
    Thread.create
      (fun () ->
        first_result :=
          Ca.native_roots_load loader ~env:[] (fun () ->
              set entered;
              wait_until release;
              { Ca.rs_native = 0; Ca.rs_added = 0 }))
      ()
  in
  wait_until entered;
  let second_ran = ref false in
  let second_result = ref { Ca.rs_native = -1; Ca.rs_added = 0 } in
  let second =
    Thread.create
      (fun () ->
        second_result :=
          Ca.native_roots_load loader ~env:[] (fun () ->
              second_ran := true;
              { Ca.rs_native = 99; Ca.rs_added = 0 }))
      ()
  in
  Thread.delay 0.05;
  set release;
  Thread.join first;
  Thread.join second;
  let first_result = !first_result in
  let second_result = !second_result in
  let updated =
    Ca.native_roots_load loader ~env:[] (fun () ->
        { Ca.rs_native = 1; Ca.rs_added = 0 })
  in
  check "concurrent_loads_share_but_completed_never_reused"
    (not !second_ran && first_result == second_result
     && first_result.Ca.rs_native = 0 && second_result.Ca.rs_native = 0
     && updated.Ca.rs_native = 1)

let () =
  let loader = Ca.native_roots_loader_new () in
  let panicked =
    try
      ignore
        (Ca.native_roots_load loader ~env:[] (fun () ->
             failwith "interrupted load"));
      false
    with Failure _ -> true
  in
  let after =
    Ca.native_roots_load loader ~env:[] (fun () ->
        { Ca.rs_native = 0; Ca.rs_added = 0 })
  in
  (* SSL override presence forces a fresh load per call. *)
  let calls = ref 0 in
  let fresh () =
    Ca.native_roots_load loader
      ~env:[ (Eff.ssl_cert_file_env, "") ]
      (fun () ->
        incr calls;
        { Ca.rs_native = !calls; Ca.rs_added = 0 })
  in
  let a = fresh () in
  let b = fresh () in
  check "panicking_load_does_not_poison_later_trust_reads"
    (panicked && after.Ca.rs_native = 0 && a.Ca.rs_native = 1
     && b.Ca.rs_native = 2)

(* ---------- windows_tls_tests (1) ---------- *)

let () =
  check "platform_tls_rejects_self_signed_and_custom_ca_bypasses"
    (match Eff.windows_platform_tls_plan ~has_custom_ca:false with
     | Ok plan ->
         contains plan "platform_verifier"
         && (match Eff.windows_platform_tls_plan ~has_custom_ca:true with
             | Error _ -> true
             | Ok _ -> false)
         && not
              (Eff.has_retryable_tls_error_chain
                 [ ("self-signed certificate", None) ])
     | Error _ -> false)

(* ---------- tests/ca_env.rs (10) ---------- *)

let ca_env_ok env registered =
  match build_from_env env with
  | Ok outcome ->
      outcome.Ca.co_force_rustls
      && outcome.Ca.co_registered = registered
  | Error _ -> false

let () =
  let path = temp_file cert1 in
  let ok = ca_env_ok [ (Eff.codex_ca_cert_env, path) ] 1 in
  Sys.remove path;
  check "uses_codex_ca_cert_env" ok

let () =
  let path = temp_file cert1 in
  let ok = ca_env_ok [ (Eff.ssl_cert_file_env, path) ] 1 in
  Sys.remove path;
  check "falls_back_to_ssl_cert_file" ok

let () =
  let path = temp_file cert1 in
  let bad = temp_file "" in
  let ok =
    ca_env_ok
      [ (Eff.codex_ca_cert_env, path); (Eff.ssl_cert_file_env, bad) ]
      1
  in
  Sys.remove path;
  Sys.remove bad;
  check "prefers_codex_ca_cert_over_ssl_cert_file" ok

let () =
  let path = temp_file (cert1 ^ "\n" ^ cert2) in
  let ok = ca_env_ok [ (Eff.codex_ca_cert_env, path) ] 2 in
  Sys.remove path;
  check "handles_multi_certificate_bundle" ok

let () =
  (* TLS 1.3 handshake arm blocked; CA selection forcing
     rustls for the token post is pinned. *)
  let path = temp_file cert1 in
  let ok = ca_env_ok [ (Eff.codex_ca_cert_env, path) ] 1 in
  Sys.remove path;
  check "posts_to_tls13_server_using_custom_ca_bundle" ok

let () =
  (* Intercepting-proxy handshake arm blocked; same CA
     selection pin. *)
  let path = temp_file cert1 in
  let ok = ca_env_ok [ (Eff.codex_ca_cert_env, path) ] 1 in
  Sys.remove path;
  check "posts_through_tls_intercepting_proxy_with_custom_ca" ok

let ca_env_error env =
  match build_from_env env with
  | Error (error, _logs) -> Some (Eff.custom_ca_error_display error)
  | Ok _ -> None

let () =
  let path = temp_file "" in
  let ok =
    match ca_env_error [ (Eff.codex_ca_cert_env, path) ] with
    | Some display ->
        contains display "no certificates found in PEM file"
        && contains display "CODEX_CA_CERTIFICATE"
        && contains display "SSL_CERT_FILE"
    | None -> false
  in
  Sys.remove path;
  check "rejects_empty_pem_file_with_hint" ok

let () =
  let path =
    temp_file "-----BEGIN CERTIFICATE-----\nMIIBroken"
  in
  let ok =
    match ca_env_error [ (Eff.codex_ca_cert_env, path) ] with
    | Some display ->
        contains display "failed to parse PEM file"
        && contains display "CODEX_CA_CERTIFICATE"
        && contains display "SSL_CERT_FILE"
    | None -> false
  in
  Sys.remove path;
  check "rejects_malformed_pem_with_hint" ok

let () =
  (* TRUSTED CERTIFICATE with trailing trust bytes after
     the first DER item: accepted and trimmed. *)
  let trusted = cert_pem "TRUSTED CERTIFICATE" "MAMCAQYBAg==" in
  let path = temp_file trusted in
  let ok =
    ca_env_ok [ (Eff.codex_ca_cert_env, path) ] 1
    &&
    match
      Ca.load_certificates
        { Eff.cab_source_env = Eff.codex_ca_cert_env; Eff.cab_path = path }
        (Ok trusted)
    with
    | Ok outcome ->
        outcome.Ca.po_certificates = [ "\x30\x03\x02\x01\x06" ]
    | Error _ -> false
  in
  Sys.remove path;
  check "accepts_openssl_trusted_certificate" ok

let () =
  let bundle =
    cert1 ^ "-----BEGIN X509 CRL-----\nMIIC\n-----END X509 CRL-----\n"
  in
  let path = temp_file bundle in
  let ok = ca_env_ok [ (Eff.codex_ca_cert_env, path) ] 1 in
  Sys.remove path;
  check "accepts_bundle_with_crl" ok

(* ---------- client.rs trace headers (1) ---------- *)

let () =
  let trace_id = "0123456789abcdef0123456789abcdef" in
  let span_id = "0123456789abcdef" in
  let headers =
    P.trace_headers_of_span_context ~trace_id ~span_id ~sampled:true
      ~tracestate:None
  in
  let extracted =
    match List.assoc_opt "traceparent" headers with
    | Some value -> P.parse_traceparent value
    | None -> None
  in
  check "inject_trace_headers_uses_current_span_context"
    (extracted = Some (trace_id, span_id, true)
     && P.trace_headers_of_span_context
          ~trace_id:"00000000000000000000000000000000" ~span_id
          ~sampled:true ~tracestate:None
        = [])

let () =
  Printf.printf "tls-ca round14: %d/%d checks, %d failures\n%!"
    (!total - !failures) !total !failures;
  if !failures > 0 then exit 1
