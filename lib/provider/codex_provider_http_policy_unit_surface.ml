(* Provider unit-test surface, round seventeen http policy
   registry (24 cases: network_policy_tests.rs 6,
   route_aware_policy_tests.rs 4, custom_ca.rs tests 5,
   native_roots_tests.rs 2, tls_backend_fallback_tests.rs 7).
   Lion four-class split: pure semantic 16 (policy
   publication/binding/host matching, CA env selection, TLS
   fallback classification and cache scoping), mock IO 8
   (loopback pool fixtures, temp CA files, concurrent root
   loader threads), blocked 0, implementation detail 2 arms
   (schannel raw OS error code enters as its Display text;
   rustls client identity is the shared route-client count,
   not a reqwest Client handle).
   Negative rows are permanent: unavailable policy never
   connects, credential binding cannot widen or revive,
   restricted hosts reject lookalikes/userinfo/plain http,
   and certificate errors never enable TLS fallback.
   Synthetic values only. *)

module H = Codex_http_client
module E = Codex_http_engine
module T = Codex_transport

let registry_count = 24
let blocked_count = 0

let contains haystack needle =
  let n = String.length needle and h = String.length haystack in
  let rec go i = i + n <= h && (String.sub haystack i n = needle || go (i + 1)) in
  n = 0 || go 0

let safe probe = try probe () with _ -> false

let start_server ?(connections = 1) handler =
  let listener = Unix.socket Unix.PF_INET Unix.SOCK_STREAM 0 in
  Unix.setsockopt listener Unix.SO_REUSEADDR true;
  Unix.bind listener (Unix.ADDR_INET (Unix.inet_addr_loopback, 0));
  Unix.listen listener 8;
  let port =
    match Unix.getsockname listener with
    | Unix.ADDR_INET (_, port) -> port
    | _ -> failwith "listener port"
  in
  let recorded = ref [] in
  let read_request fd =
    let buf = Buffer.create 1024 in
    let chunk = Bytes.create 4096 in
    let rec go () =
      let text = Buffer.contents buf in
      if contains text "\r\n\r\n" then text
      else
        match Unix.select [ fd ] [] [] 10.0 with
        | [], _, _ -> text
        | _ ->
            let read = Unix.read fd chunk 0 (Bytes.length chunk) in
            if read = 0 then text
            else begin
              Buffer.add_subbytes buf chunk 0 read;
              go ()
            end
    in
    go ()
  in
  let thread =
    Thread.create
      (fun () ->
        for index = 0 to connections - 1 do
          let fd, _ = Unix.accept listener in
          let request = read_request fd in
          recorded := request :: !recorded;
          (try handler index fd request with _ -> ());
          (try Unix.close fd with _ -> ())
        done;
        (try Unix.close listener with _ -> ()))
      ()
  in
  (Printf.sprintf "http://127.0.0.1:%d" port, recorded, thread)

let write_all fd text =
  let bytes = Bytes.of_string text in
  let rec go off =
    if off < Bytes.length bytes then
      go (off + Unix.write fd bytes off (Bytes.length bytes - off))
  in
  go 0

let pool_with_policy policy =
  E.route_aware_pool_create
    ~factory:(H.http_client_factory H.Reqwest_default)
    ~route_class:H.Api ~getenv:(fun _ -> None) ~network_policy:policy
    ~request_logging:false ()

let get url : T.http_request = { T.meth = "GET"; url; headers = []; body = None }

(* ---------- network_policy_tests.rs ---------- *)

let probe_credential_binding_keeps_both () =
  let controller = H.network_policy_controller_create () in
  let policy = H.controller_policy controller in
  let published =
    H.controller_publish controller (H.network_policy_revision policy)
      H.Unrestricted
  in
  let a = "https://example.com/a" in
  let b = "https://example.com/b" in
  let c = "https://example.com/c" in
  let credentials =
    H.policy_restrict_to_endpoints (H.policy_for_current_account policy)
      [ b; c ]
  in
  match
    H.policy_with_account_binding
      (H.policy_restrict_to_endpoints policy [ a; b ])
      credentials
  with
  | None -> false
  | Some bound -> (
      let denied_a =
        H.network_policy_acquire bound a = Error H.Destination_denied
      in
      let denied_c =
        H.network_policy_acquire bound c = Error H.Destination_denied
      in
      match H.network_policy_acquire bound b with
      | Error _ -> false
      | Ok permit ->
          H.network_policy_invalidate policy;
          let republished =
            H.controller_publish controller
              (H.network_policy_revision policy) H.Unrestricted
          in
          published && denied_a && denied_c && republished
          && H.network_policy_acquire bound b = Error H.Revoked
          && H.network_permit_check permit = Error H.Revoked)

let probe_credential_binding_cannot_replace_or_revive () =
  let controller = H.network_policy_controller_create () in
  let policy = H.controller_policy controller in
  let allowed = "https://example.com/allowed" in
  let published =
    H.controller_publish controller (H.network_policy_revision policy)
      H.Unrestricted
  in
  let caller =
    H.policy_restrict_to_endpoints (H.policy_for_current_account policy)
      [ allowed ]
  in
  match H.policy_with_account_binding caller H.network_policy_unmanaged with
  | None -> false
  | Some bound ->
      let allowed_ok =
        match H.network_policy_acquire bound allowed with
        | Ok _ -> true
        | Error _ -> false
      in
      let other_denied =
        H.network_policy_acquire bound "https://example.com/other"
        = Error H.Destination_denied
      in
      let foreign_rejected =
        H.policy_with_account_binding caller
          (H.controller_policy (H.network_policy_controller_create ()))
        = None
      in
      H.network_policy_invalidate policy;
      let republished =
        H.controller_publish controller (H.network_policy_revision policy)
          H.Unrestricted
      in
      let stale_binding_rejected =
        H.policy_with_account_binding caller
          (H.policy_for_current_account policy)
        = None
      in
      published && allowed_ok && other_denied && foreign_rejected
      && republished && stale_binding_rejected
      && H.network_policy_acquire bound allowed = Error H.Revoked

let probe_restricted_matches_exact_secure_hosts () =
  let controller = H.network_policy_controller_create () in
  let policy = H.controller_policy controller in
  let published =
    H.controller_publish controller (H.network_policy_revision policy)
      (H.Restricted { allowed_hosts = [ "example.com" ] })
  in
  published
  && List.for_all
       (fun (url, expected) ->
         (match H.network_policy_acquire policy url with
         | Ok _ -> true
         | Error _ -> false)
         = expected)
       [
         ("https://EXAMPLE.com/path", true);
         ("https://example.com.:8443/path", true);
         ("wss://example.com/path", true);
         ("http://example.com/path", false);
         ("ws://example.com/path", false);
         ("https://sub.example.com/path", false);
         ("https://example.com.evil.test/path", false);
         ("https://example.com@evil.test/path", false);
         ("https://127.0.0.1/path", false);
       ]

let probe_invalidation_revokes_and_rejects_stale () =
  let controller = H.network_policy_controller_create () in
  let policy = H.controller_policy controller in
  let url = "https://example.com" in
  let unavailable =
    H.network_policy_acquire policy url = Error H.Unavailable
  in
  let previous = H.network_policy_revision policy in
  let published = H.controller_publish controller previous H.Unrestricted in
  match H.network_policy_acquire policy url with
  | Error _ -> false
  | Ok permit ->
      H.network_policy_invalidate policy;
      let stale_rejected =
        not (H.controller_publish controller previous H.Unrestricted)
      in
      let republished =
        H.controller_publish controller (H.network_policy_revision policy)
          H.Unrestricted
      in
      unavailable && published && stale_rejected && republished
      && H.network_permit_check permit = Error H.Revoked
      && (match H.network_policy_acquire policy url with
         | Ok _ -> true
         | Error _ -> false)

let probe_load_failure_recovers_current_not_previous () =
  let controller = H.network_policy_controller_create () in
  let policy = H.controller_policy controller in
  let account = H.policy_for_current_account policy in
  let url = "https://example.com" in
  match H.network_policy_changes policy with
  | None -> false
  | Some changes ->
      ignore
        (H.controller_publish controller (H.network_policy_revision policy)
           H.Unrestricted);
      let changed = H.policy_changes_mark_seen changes in
      ignore
        (H.controller_publish controller (H.network_policy_revision policy)
           H.Unrestricted);
      let unchanged = not (H.policy_changes_has_changed changes) in
      (match H.network_policy_acquire account url with
      | Error _ -> false
      | Ok old_request ->
          H.controller_unavailable controller
            (H.network_policy_revision policy);
          let unavailable =
            H.network_policy_acquire account url = Error H.Unavailable
          in
          ignore
            (H.controller_publish controller
               (H.network_policy_revision policy) H.Unrestricted);
          let recovered =
            match H.network_policy_acquire account url with
            | Ok _ -> true
            | Error _ -> false
          in
          let old_revoked =
            H.network_permit_check old_request = Error H.Revoked
          in
          H.network_policy_invalidate policy;
          ignore
            (H.controller_publish controller
               (H.network_policy_revision policy) H.Unrestricted);
          changed && unchanged && unavailable && recovered && old_revoked
          && H.network_policy_acquire account url = Error H.Revoked
          && (match
                H.network_policy_acquire
                  (H.policy_for_current_account policy) url
              with
             | Ok _ -> true
             | Error _ -> false))

let probe_unsupported_sdk_denied_and_cancelled () =
  let controller = H.network_policy_controller_create () in
  let policy = H.controller_policy controller in
  ignore
    (H.controller_publish controller (H.network_policy_revision policy)
       H.Unrestricted);
  match H.network_policy_acquire_for_unsupported_sdk policy with
  | Error _ -> false
  | Ok permit ->
      ignore
        (H.controller_publish controller (H.network_policy_revision policy)
           (H.Restricted { allowed_hosts = [ "example.com" ] }));
      H.network_policy_acquire_for_unsupported_sdk policy
      = Error H.Unsupported_transport
      && H.network_permit_check permit = Error H.Revoked

(* ---------- route_aware_policy_tests.rs ---------- *)

let probe_unavailable_policy_does_not_connect () =
  let listener = Unix.socket Unix.PF_INET Unix.SOCK_STREAM 0 in
  Unix.bind listener (Unix.ADDR_INET (Unix.inet_addr_loopback, 0));
  Unix.listen listener 1;
  Unix.set_nonblock listener;
  let port =
    match Unix.getsockname listener with
    | Unix.ADDR_INET (_, port) -> port
    | _ -> failwith "listener port"
  in
  let controller = H.network_policy_controller_create () in
  let pool = pool_with_policy (H.controller_policy controller) in
  let result =
    E.route_aware_pool_execute pool
      (get (Printf.sprintf "https://127.0.0.1:%d/" port))
  in
  let would_block =
    try
      let fd, _ = Unix.accept listener in
      Unix.close fd;
      false
    with Unix.Unix_error (Unix.EAGAIN, _, _) -> true
  in
  Unix.close listener;
  result = Error (E.Pool_policy H.Unavailable) && would_block

let probe_account_change_cancels_redirect_selection () =
  let base, recorded, thread =
    start_server (fun _ fd _ ->
        write_all fd
          "HTTP/1.1 302 Found\r\nLocation: /final\r\nContent-Length: \
           0\r\nConnection: close\r\n\r\n")
  in
  let controller = H.network_policy_controller_create () in
  let policy = H.controller_policy controller in
  ignore
    (H.controller_publish controller (H.network_policy_revision policy)
       H.Unrestricted);
  let resolver url =
    if contains url "/final" then begin
      H.network_policy_invalidate policy;
      Thread.delay 2.0;
      Ok H.Direct
    end
    else Ok H.Direct
  in
  let pool =
    E.route_aware_pool_create
      ~factory:(H.http_client_factory H.Reqwest_default)
      ~route_class:H.Api ~getenv:(fun _ -> None) ~network_policy:policy
      ~route_resolver:resolver ~request_logging:false ()
  in
  let started = Unix.gettimeofday () in
  let result = E.route_aware_pool_execute pool (get (base ^ "/start")) in
  let elapsed = Unix.gettimeofday () -. started in
  Thread.join thread;
  result = Error (E.Pool_policy H.Revoked) && elapsed < 5.0
  && List.length !recorded = 1

let probe_managed_redirect_failure_tracked () =
  let dead_listener = Unix.socket Unix.PF_INET Unix.SOCK_STREAM 0 in
  Unix.bind dead_listener (Unix.ADDR_INET (Unix.inet_addr_loopback, 0));
  let dead_port =
    match Unix.getsockname dead_listener with
    | Unix.ADDR_INET (_, port) -> port
    | _ -> failwith "listener port"
  in
  Unix.close dead_listener;
  let base, recorded, thread =
    start_server (fun _ fd _ ->
        write_all fd
          (Printf.sprintf
             "HTTP/1.1 307 Temporary Redirect\r\nLocation: \
              http://127.0.0.1:%d/token\r\nContent-Length: 0\r\nConnection: \
              close\r\n\r\n"
             dead_port))
  in
  let controller = H.network_policy_controller_create () in
  let policy = H.controller_policy controller in
  ignore
    (H.controller_publish controller (H.network_policy_revision policy)
       H.Unrestricted);
  let redirected = ref false in
  let factory =
    {
      (H.http_client_factory H.Reqwest_default) with
      H.system_proxy_fallback = true;
    }
  in
  let pool =
    E.route_aware_pool_create ~factory ~route_class:H.Auth
      ~getenv:(fun _ -> None) ~network_policy:policy
      ~redirect_tracking:redirected ~request_logging:false ()
  in
  let result =
    E.route_aware_pool_execute pool
      {
        T.meth = "POST";
        url = base ^ "/token";
        headers = [];
        body = Some "code=one-time-code";
      }
  in
  Thread.join thread;
  (match result with Error _ -> true | Ok _ -> false)
  && !redirected && List.length !recorded = 1

let probe_credential_binding_rejects_old_operations () =
  let base, recorded, thread =
    start_server ~connections:2 (fun _ fd _ ->
        write_all fd
          "HTTP/1.1 200 OK\r\nContent-Length: 0\r\nConnection: close\r\n\r\n")
  in
  let controller = H.network_policy_controller_create () in
  let policy = H.controller_policy controller in
  let published =
    H.controller_publish controller (H.network_policy_revision policy)
      H.Unrestricted
  in
  let pool = pool_with_policy policy in
  match
    E.route_aware_pool_with_account_binding pool
      (H.policy_for_current_account policy)
  with
  | None -> false
  | Some old ->
      let url = base ^ "/account" in
      let first =
        match E.route_aware_pool_execute old (get url) with
        | Ok response -> response.T.status = 200
        | Error _ -> false
      in
      H.network_policy_invalidate policy;
      let republished =
        H.controller_publish controller (H.network_policy_revision policy)
          H.Unrestricted
      in
      let revoked =
        E.route_aware_pool_execute old (get url)
        = Error (E.Pool_policy H.Revoked)
      in
      let fresh_ok =
        match
          E.route_aware_pool_with_account_binding pool
            (H.policy_for_current_account policy)
        with
        | Some fresh -> (
            match E.route_aware_pool_execute fresh (get url) with
            | Ok response -> response.T.status = 200
            | Error _ -> false)
        | None -> false
      in
      Thread.join thread;
      published && first && republished && revoked && fresh_ok
      && List.length !recorded = 2

(* ---------- custom_ca.rs tests ---------- *)

let env_of values name = List.assoc_opt name values

let probe_ca_path_prefers_codex_env () =
  H.selected_ca_file
    ~getenv:
      (env_of
         [
           (H.codex_ca_cert_env, "/tmp/codex.pem");
           (H.ssl_cert_file_env, "/tmp/fallback.pem");
         ])
    ()
  = Some ("/tmp/codex.pem", H.codex_ca_cert_env)

let probe_ca_path_falls_back () =
  H.selected_ca_file
    ~getenv:(env_of [ (H.ssl_cert_file_env, "/tmp/fallback.pem") ])
    ()
  = Some ("/tmp/fallback.pem", H.ssl_cert_file_env)

let probe_ca_path_ignores_empty () =
  H.selected_ca_file
    ~getenv:
      (env_of
         [ (H.codex_ca_cert_env, ""); (H.ssl_cert_file_env, "/tmp/fallback.pem") ])
    ()
  = Some ("/tmp/fallback.pem", H.ssl_cert_file_env)

let with_temp_file content f =
  let path = Filename.temp_file "occx-r17-ca" ".pem" in
  let oc = open_out_bin path in
  output_string oc content;
  close_out oc;
  Fun.protect ~finally:(fun () -> try Sys.remove path with _ -> ()) (fun () -> f path)

let probe_rustls_config_uses_custom_ca () =
  (* Synthetic self-signed certificate generated for this
     probe; no credential material. *)
  let dir = Filename.temp_file "occx-r17-ca-dir" "" in
  Sys.remove dir;
  Unix.mkdir dir 0o700;
  let cert = Filename.concat dir "ca.pem" in
  let key = Filename.concat dir "ca-key.pem" in
  let status =
    Sys.command
      (Printf.sprintf
         "openssl req -x509 -newkey rsa:2048 -keyout %s -out %s -days 1 \
          -nodes -subj /CN=occx-test-ca >/dev/null 2>&1"
         (Filename.quote key) (Filename.quote cert))
  in
  let result =
    if status <> 0 then false
    else
      match
        H.maybe_build_rustls_client_config
          ~getenv:(env_of [ (H.codex_ca_cert_env, cert) ])
          ()
      with
      | Ok (Some config) ->
          config.H.rustls_enable_sni && config.H.rustls_ca_certificates = 1
      | _ -> false
  in
  (try Sys.remove cert with _ -> ());
  (try Sys.remove key with _ -> ());
  (try Unix.rmdir dir with _ -> ());
  result

let probe_rustls_config_reports_invalid_ca () =
  with_temp_file "" (fun path ->
      match
        H.maybe_build_rustls_client_config
          ~getenv:(env_of [ (H.codex_ca_cert_env, path) ])
          ()
      with
      | Error (H.Invalid_ca_file _) -> true
      | _ -> false)

(* ---------- native_roots_tests.rs ---------- *)

let probe_concurrent_loads_share_roots () =
  let loader = E.native_roots_loader_create () in
  let entered = ref false in
  let release = ref false in
  let first_result = ref None in
  let first =
    Thread.create
      (fun () ->
        first_result :=
          Some
            (E.native_roots_load loader (fun () ->
                 entered := true;
                 while not !release do
                   Thread.delay 0.005
                 done;
                 E.root_cert_store_empty)))
      ()
  in
  while not !entered do
    Thread.delay 0.005
  done;
  let second_result = ref None in
  let second =
    Thread.create
      (fun () ->
        second_result :=
          Some
            (E.native_roots_load loader (fun () ->
                 failwith "overlapping load must be shared")))
      ()
  in
  Thread.delay 0.1;
  release := true;
  Thread.join first;
  Thread.join second;
  match (!first_result, !second_result) with
  | Some first, Some second ->
      let updated =
        E.native_roots_load loader (fun () ->
            E.root_cert_store_add_pem E.root_cert_store_empty
              "-----BEGIN CERTIFICATE-----\nsynthetic\n-----END \
               CERTIFICATE-----\n")
      in
      first == second
      && ( E.root_cert_store_len first,
           E.root_cert_store_len second,
           E.root_cert_store_len updated )
         = (0, 0, 1)
  | _ -> false

let probe_panicking_load_does_not_poison () =
  let loader = E.native_roots_loader_create () in
  let panicked =
    try
      ignore
        (E.native_roots_load loader (fun () -> failwith "interrupted load"));
      false
    with Failure _ -> true
  in
  panicked
  && E.root_cert_store_len
       (E.native_roots_load loader (fun () -> E.root_cert_store_empty))
     = 0

(* ---------- tls_backend_fallback_tests.rs ---------- *)

let probe_recognizes_tls_protocol_failures () =
  List.for_all
    (fun (message, expected) ->
      E.has_retryable_tls_error [ message ] = expected)
    [
      ("client error (Connect): bad protocol version", true);
      ("BAD PROTOCOL VERSION", true);
      ( "error:0A00042E:SSL routines:ssl3_read_bytes:tlsv1 alert protocol \
         version",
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
      ("unknown issuer", false);
      ("self-signed certificate", false);
      ("hostname mismatch", false);
      ("connection refused", false);
      ("connection reset", false);
      ("dns lookup failed", false);
      ("tls handshake failed", false);
      ("unsupported protocol", false);
      ("wrong version number", false);
      ("The function requested is not supported.", false);
      ( "The client and server cannot communicate. (os error -2146893007)",
        false );
      ("operation timed out", false);
      ("407 Proxy Authentication Required", false);
    ]

let probe_recognizes_schannel_codes () =
  (* Raw OS error -2146893054 displays with its code on
     Windows; the other schannel code must not match. *)
  E.has_retryable_tls_error [ "(os error -2146893054)" ]
  && not (E.has_retryable_tls_error [ "(os error -2146893007)" ])

let probe_certificate_source_never_enables_fallback () =
  List.for_all
    (fun message ->
      not
        (E.has_retryable_tls_error
           [ "outer connect error"; message ]))
    [
      "certificate verification failed: bad protocol version";
      "certificate verification failed: tlsv1 alert protocol version";
      "certificate verification failed (os error -2146893054)";
      "certificate verification failed: 0x80090302";
    ]

let probe_rustls_fallback_scoped_origin_route () =
  let cache = E.rustls_cache_create () in
  let destination = "https://mcp.example.com/first" in
  E.rustls_cache_remember cache destination "direct";
  [
    E.rustls_cache_requires cache destination "direct";
    E.rustls_cache_requires cache "https://mcp.example.com/second" "direct";
    E.rustls_cache_requires cache "https://another.example.com/first" "direct";
    E.rustls_cache_requires cache "https://mcp.example.com:8443/first" "direct";
    E.rustls_cache_requires cache destination "proxy:http://proxy.example.com";
    E.rustls_cache_requires cache "http://mcp.example.com/first" "direct";
  ]
  = [ true; true; false; false; false; false ]

let probe_cached_rustls_clients_reused_route () =
  let cache = E.rustls_cache_create () in
  E.rustls_cache_remember cache "https://first.example.com" "direct";
  E.rustls_cache_remember cache "https://second.example.com" "direct";
  E.rustls_cache_requires cache "https://first.example.com" "direct"
  && E.rustls_cache_requires cache "https://second.example.com" "direct"
  && E.rustls_cache_client_for_route cache "direct"
  && E.rustls_cache_route_client_count cache = 1

let probe_cached_rustls_destinations_bounded () =
  let cache = E.rustls_cache_create () in
  for index = 0 to E.max_cached_rustls_destinations do
    E.rustls_cache_remember cache
      (Printf.sprintf "https://mcp-%d.example.com" index)
      "direct"
  done;
  E.rustls_cache_destination_count cache = E.max_cached_rustls_destinations
  && E.rustls_cache_route_client_count cache = 1

let probe_evicting_destination_removes_unshared_client () =
  let cache = E.rustls_cache_create () in
  for index = 0 to E.max_cached_rustls_destinations do
    E.rustls_cache_remember cache
      (Printf.sprintf "https://mcp-%d.example.com" index)
      (Printf.sprintf "proxy:http://proxy-%d.example.com" index)
  done;
  E.rustls_cache_destination_count cache = E.max_cached_rustls_destinations
  && E.rustls_cache_route_client_count cache
     = E.max_cached_rustls_destinations

let probes =
  [
    ( "credential_binding_keeps_both_endpoint_restrictions_and_account_revocation",
      safe probe_credential_binding_keeps_both );
    ( "credential_binding_cannot_replace_a_callers_policy_or_revive_its_account",
      safe probe_credential_binding_cannot_replace_or_revive );
    ( "restricted_policy_matches_exact_secure_hosts",
      safe probe_restricted_matches_exact_secure_hosts );
    ( "invalidation_revokes_existing_permits_and_rejects_stale_publication",
      safe probe_invalidation_revokes_and_rejects_stale );
    ( "load_failure_recovers_current_account_but_cannot_revive_previous_account",
      safe probe_load_failure_recovers_current_not_previous );
    ( "unsupported_sdk_work_is_denied_and_running_work_is_cancelled",
      safe probe_unsupported_sdk_denied_and_cancelled );
    ("unavailable_policy_does_not_connect", safe probe_unavailable_policy_does_not_connect);
    ( "account_change_cancels_redirect_route_selection",
      safe probe_account_change_cancels_redirect_selection );
    ( "managed_redirect_failure_is_tracked_before_proxy_retry",
      safe probe_managed_redirect_failure_tracked );
    ( "credential_binding_rejects_old_operations_after_account_replacement",
      safe probe_credential_binding_rejects_old_operations );
    ("ca_path_prefers_codex_env", safe probe_ca_path_prefers_codex_env);
    ("ca_path_falls_back_to_ssl_cert_file", safe probe_ca_path_falls_back);
    ("ca_path_ignores_empty_values", safe probe_ca_path_ignores_empty);
    ( "rustls_config_uses_custom_ca_bundle_when_configured",
      safe probe_rustls_config_uses_custom_ca );
    ( "rustls_config_reports_invalid_ca_file",
      safe probe_rustls_config_reports_invalid_ca );
    ( "concurrent_loads_share_roots_but_completed_loads_are_never_reused",
      safe probe_concurrent_loads_share_roots );
    ( "panicking_load_does_not_poison_later_trust_reads",
      safe probe_panicking_load_does_not_poison );
    ( "recognizes_platform_specific_tls_protocol_negotiation_failures",
      safe probe_recognizes_tls_protocol_failures );
    ( "recognizes_schannel_protocol_version_error_codes",
      safe probe_recognizes_schannel_codes );
    ( "certificate_errors_in_an_error_source_never_enable_fallback",
      safe probe_certificate_source_never_enables_fallback );
    ( "rustls_fallback_decisions_are_scoped_to_origin_and_outbound_route",
      safe probe_rustls_fallback_scoped_origin_route );
    ( "cached_rustls_clients_are_reused_for_the_same_outbound_route",
      safe probe_cached_rustls_clients_reused_route );
    ( "cached_rustls_destinations_remain_bounded_while_sharing_a_route_client",
      safe probe_cached_rustls_destinations_bounded );
    ( "evicting_a_destination_removes_its_unshared_route_client",
      safe probe_evicting_destination_removes_unshared_client );
  ]

let extra_probes =
  [
    ( "extra_restricted_policy_rejects_credentialed_lookalike",
      safe (fun () ->
          let controller = H.network_policy_controller_create () in
          let policy = H.controller_policy controller in
          ignore
            (H.controller_publish controller
               (H.network_policy_revision policy)
               (H.Restricted { allowed_hosts = [ "example.com" ] }));
          H.network_policy_acquire policy
            "https://example.com@evil.test/path"
          = Error H.Destination_denied) );
  ]

let production_agrees () =
  List.length probes = registry_count
  && List.for_all snd probes
  && List.for_all snd extra_probes
