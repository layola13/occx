(* Proxy transaction / body-budget / socket-path boundary
   semantics, completeness deepening round 77 (sandbox line).

   Upstream: network-proxy/src/transaction.rs (181),
   body_budget.rs (195) and socket_path.rs (36) at 52baeae,
   plus the mitm.rs authority arm that shares the parser.
   A held request is presented to a reviewer only as
   fingerprints, and only when its origin, method, path and
   framing are unambiguous; the body buffer lease bounds how
   many requests can be held at once.  Earlier rounds
   transcribed these into Codex_network_proxy_request_policy
   and Codex_network_policy_audit_transaction_semantics (and
   the authority parse again in the two MITM modules); this
   round re-embodies the boundary algebra under upstream
   names, cross-checking the production copies.  No socket
   is opened and no request is forwarded.
   platform_verified = false.

   52 bodies: authority/origin 12, capture supported/framing/
   fingerprint 10, gate/validity 6, body-budget framing
   predicates 8, collect_body 6, buffer lease 4, socket path
   6.

   Production fail-open deviations fixed this round:
   (1) All four hand-rolled authority parses admitted
   spellings rama rejects and read them as the target:
   junk ports ("example.com:443x") and bracket junk
   ("[::1]junk") fell back to the scheme default port,
   spaces/tabs were trimmed away by normalize_host, and
   int_of_string admitted hex ("0x50"), signed ("+80") and
   underscored ("8_0") ports.  One canonical parser
   (Codex_proxy_authority_parse_semantics) now serves the
   transaction, audit and both MITM copies; an empty port
   still defaults to 80 in the MITM arm exactly as
   port_u16().unwrap_or(80), and never default-matches in
   the transaction arm where as_str() <> host().
   (2) The request-policy capture never enforced MAX_BODY,
   so an over-limit body became a grantable transaction;
   it now fails with collect_body's limit wording before
   the framing ensure.  (3) is_valid admitted a negative
   body_bytes in both copies (u64 upstream).  (4) The audit
   capture always injected an acquired lease, so buffer
   exhaustion never failed capture, and a newly acquired
   lease was reported unretained; the acquire outcome is
   now an input and a successful reserve always retains.
   (5) content_length_matches overflowed on long leading
   zero runs int_of_string rejects but Rust parse::<usize>
   accepts.  (6) The request-policy collect_body had no
   frame-error or other-frame arm and checked trailers
   before the read error; precedence now matches upstream.
   (7) The handle-lifecycle socket allowlist validation
   only knew drive-letter Windows paths, rejecting UNC /
   device / verbatim spellings and the either-syntax legacy
   executor, and rendered the raw executor string instead
   of the Platform Debug name; it now delegates to
   socket_path.rs semantics.

   Upstream allowances kept exactly, never tightened:
   underscore and percent hosts, trailing-dot and uppercase
   hosts, port 0, long leading-zero ports, an empty MITM
   port defaulting to 80, Unix-style socket paths on
   Windows, and either socket syntax for a legacy executor.
   Registered subset: header names and the uri scheme enter
   already normalized by rama (lowercase token names,
   lowercase scheme); invalid spellings of those are
   unreachable upstream and not re-decided here.  ococ
   overlap registered only: ococ has no network-proxy
   transaction or body-budget code to reuse. *)

let platform_verified = false

let deepened_count = 52

module Req = Codex_network_proxy_request_policy
module Au = Codex_network_policy_audit_transaction_semantics
module Auth = Codex_proxy_authority_parse_semantics
module Mitm = Codex_mitm_forwarding_engine
module Fwd = Codex_mitm_request_forwarding_semantics
module Life = Codex_proxy_handle_lifecycle_semantics

type probe = { probe_name : string; probe_passed : bool }

let probe probe_name probe_passed = { probe_name; probe_passed }

(* ---- capture builders, both production copies ---- *)

let req_capture ?(protocol = Req.Tx_https_connect)
    ?(request_host = "example.com") ?(request_port = 443)
    ?(scheme = Some "https") ?(authority = Some "example.com")
    ?(host_headers = [ "example.com" ]) ?(method_ = "POST")
    ?(path = "/v1/models") ?(path_and_query = Some "/v1/models?x=1")
    ?(headers = [ ("host", "example.com"); ("content-length", "2") ])
    ?(body = "hi") ?(trailers_present = false) () =
  Req.capture_transaction ~protocol ~request_host ~request_port
    ~scheme ~authority ~host_headers ~method_ ~path ~path_and_query
    ~headers ~body ~trailers_present

let au_req ?(method_ = "POST") ?(scheme = Some "https")
    ?(authority = Some "example.com") ?(path = "/v1/models")
    ?(path_and_query = Some "/v1/models?x=1")
    ?(headers = [ ("host", "example.com"); ("content-length", "2") ])
    ?(frames = [ Au.Data_frame "hi" ]) ?(live_lease = true)
    ?(acquire = `Acquired) () =
  { Au.cap_method = method_;
    Au.cap_uri_scheme = scheme;
    Au.cap_uri_authority = authority;
    Au.cap_uri_path = path;
    Au.cap_uri_path_and_query = path_and_query;
    Au.cap_headers = headers;
    Au.cap_body_frames = frames;
    Au.cap_has_live_lease = live_lease;
    Au.cap_acquire = acquire }

let au_capture ?(protocol = Au.Https_connect)
    ?(request_host = "example.com") ?(request_port = 443) req =
  Au.capture ~protocol ~request_host ~request_port req

let both_error error req_result au_result =
  req_result = Error error && au_result = Error error

let tx_matches raw =
  Auth.transaction_authority_matches ~request_host:"example.com"
    ~request_port:443 ~default_port:443 raw

(* ---- buffer lease state machine (body_budget.rs) ---- *)

(* Eight slots; a lease is weak-held in request extensions,
   nested stages reuse it, retain() pins it into data frames
   queued after the body drops, and the slot frees only when
   the last holder (permit, retained body, queued frame
   clone) drops.  Reserve waits up to 5s: exhaustion is
   "request buffer capacity unavailable", a closed budget is
   "request buffer budget closed". *)
type lease_pool = {
  mutable live_leases : int list;
  mutable next_lease : int;
  mutable budget_closed : bool;
}

type lease_holder = {
  holder_pool : lease_pool;
  holder_lease : int;
  mutable holder_refs : int;
}

let make_lease_pool () =
  { live_leases = []; next_lease = 0; budget_closed = false }

let lease_reserve pool ~extension_lease =
  match extension_lease with
  | Some holder when holder.holder_refs > 0 ->
      holder.holder_refs <- holder.holder_refs + 1;
      Ok holder
  | _ ->
      if pool.budget_closed then
        Error Req.buffer_budget_closed
      else if List.length pool.live_leases >= Req.buffer_slot_count
      then Error Req.buffer_capacity_unavailable
      else begin
        pool.next_lease <- pool.next_lease + 1;
        pool.live_leases <- pool.next_lease :: pool.live_leases;
        Ok
          { holder_pool = pool;
            holder_lease = pool.next_lease;
            holder_refs = 1 }
      end

let lease_clone holder =
  holder.holder_refs <- holder.holder_refs + 1;
  holder

let lease_drop holder =
  holder.holder_refs <- holder.holder_refs - 1;
  if holder.holder_refs = 0 then
    holder.holder_pool.live_leases <-
      List.filter
        (fun lease -> lease <> holder.holder_lease)
        holder.holder_pool.live_leases

let negative_probes =
  [
    (* authority / origin *)
    probe "authority exact default and explicit port"
      (tx_matches "example.com" && tx_matches "example.com:443"
       && tx_matches "EXAMPLE.com.:443"
       && not (tx_matches "example.com:8443")
       && not (tx_matches "evil.com")
       && Result.is_ok (req_capture ())
       && Result.is_ok (au_capture (au_req ())));
    probe "authority junk port never defaults"
      (not (tx_matches "example.com:443x")
       && not (tx_matches "example.com:443 ")
       && both_error "request origin mismatch"
            (req_capture ~authority:(Some "example.com:443x") ())
            (au_capture (au_req ~authority:(Some "example.com:443x") ())));
    probe "authority empty port transaction vs mitm"
      (not (tx_matches "example.com:")
       && Auth.mitm_http_authority_matches
            ~target_host:"example.com" ~target_port:80 "example.com:"
       && not
            (Auth.mitm_http_authority_matches
               ~target_host:"example.com" ~target_port:443
               "example.com:"));
    probe "authority spaces and tabs reject"
      (not (tx_matches " example.com")
       && not (tx_matches "example.com ")
       && not (tx_matches "example.com\t:443")
       && not (tx_matches "exam ple.com")
       && both_error "request origin mismatch"
            (req_capture ~host_headers:[ " example.com" ] ())
            (au_capture
               (au_req
                  ~headers:
                    [ ("host", " example.com");
                      ("content-length", "2") ]
                  ())));
    probe "authority bracketed ipv6 and junk"
      (Auth.transaction_authority_matches ~request_host:"::1"
         ~request_port:443 ~default_port:443 "[::1]"
       && Auth.transaction_authority_matches ~request_host:"::1"
            ~request_port:8443 ~default_port:443 "[::1]:8443"
       && not
            (Auth.transaction_authority_matches ~request_host:"::1"
               ~request_port:443 ~default_port:443 "[::1]junk")
       && not
            (Auth.transaction_authority_matches ~request_host:"::1"
               ~request_port:443 ~default_port:443 "[::1]:")
       && not
            (Auth.transaction_authority_matches
               ~request_host:"127.0.0.1" ~request_port:443
               ~default_port:443 "[127.0.0.1]")
       && Auth.parse_authority "[::ffff:127.0.0.1]:443" <> None
       && Auth.parse_authority "[fe80::1%25eth0]" <> None
       && Auth.parse_authority "[1:2:3:4:5:6:7:8:9]" = None);
    probe "authority userinfo rejects"
      (not (tx_matches "user@example.com")
       && not (tx_matches "@example.com")
       && not (tx_matches "example.com@evil.com")
       && Auth.parse_authority "user@example.com:443" <> None
       && not (tx_matches "%65xample.com"));
    probe "mitm junk and int spellings reject"
      (let ctx =
         { Mitm.ctx_target_host = "example.com";
           Mitm.ctx_target_port = 80;
           Mitm.ctx_scheme = Mitm.Http;
           Mitm.ctx_mode = Mitm.Full }
       in
       Mitm.authority_matches_target ctx "example.com"
       && Mitm.authority_matches_target ctx "example.com:"
       && not (Mitm.authority_matches_target ctx "example.com:80x")
       && not (Mitm.authority_matches_target ctx "example.com:0x50")
       && not (Mitm.authority_matches_target ctx "example.com:+80")
       && not (Mitm.authority_matches_target ctx "example.com:8_0")
       && not (Mitm.authority_matches_target ctx " example.com")
       && Fwd.parse_authority "example.com:0x50" = None
       && Fwd.parse_authority "example.com:00080" <> None);
    probe "authority port bounds and leading zeros"
      (tx_matches "example.com:000000443"
       && Auth.transaction_authority_matches
            ~request_host:"example.com" ~request_port:0
            ~default_port:443 "example.com:0"
       && Auth.transaction_authority_matches
            ~request_host:"example.com" ~request_port:65535
            ~default_port:443 "example.com:65535"
       && not (tx_matches "example.com:65536")
       && not (tx_matches "example.com:99999999999999999999")
       && not (tx_matches "example.com:-443"));
    probe "authority host charset"
      (Auth.transaction_authority_matches
         ~request_host:"exa_mple.com" ~request_port:443
         ~default_port:443 "exa_mple.com"
       && List.for_all
            (fun raw -> Auth.parse_authority raw = None)
            [ "example.com/path"; "example.com?x"; "example.com#x";
              "example.com\\x"; "example.com<x>"; "example.com|x";
              "example.com^x"; "example.com`x"; "example.com{x}";
              "example.com\"x"; ":443"; ""; "example.com:443:443" ]);
    probe "host header cardinality"
      (both_error "request origin mismatch"
         (req_capture
            ~host_headers:[ "example.com"; "example.com" ] ())
         (au_capture
            (au_req
               ~headers:
                 [ ("host", "example.com"); ("host", "example.com");
                   ("content-length", "2") ]
               ()))
       && Result.is_ok (req_capture ~host_headers:[] ())
       && Result.is_ok
            (au_capture
               (au_req ~headers:[ ("content-length", "2") ] ()))
       && both_error "request origin mismatch"
            (req_capture ~authority:None ~host_headers:[] ())
            (au_capture
               (au_req ~authority:None
                  ~headers:[ ("content-length", "2") ] ())));
    probe "scheme mismatch and socks tunnel"
      (both_error "request origin mismatch"
         (req_capture ~scheme:(Some "http") ())
         (au_capture (au_req ~scheme:(Some "http") ()))
       && both_error "opaque tunnel"
            (req_capture ~protocol:Req.Tx_socks5_tcp ())
            (au_capture ~protocol:Au.Socks5_tcp (au_req ()))
       && both_error "opaque tunnel"
            (req_capture ~protocol:Req.Tx_socks5_udp ())
            (au_capture ~protocol:Au.Socks5_udp (au_req ())));
    probe "host header control and obs-text reject"
      (both_error "request origin mismatch"
         (req_capture ~host_headers:[ "example.com\x80" ] ())
         (au_capture
            (au_req
               ~headers:
                 [ ("host", "example.com\x80");
                   ("content-length", "2") ]
               ()))
       && not (tx_matches "example.com\x7f")
       && not (tx_matches "example.com\x01"));
    (* capture supported / framing / fingerprint *)
    probe "supported methods exact"
      (List.for_all
         (fun method_ ->
           Result.is_ok (req_capture ~method_ ())
           && Result.is_ok (au_capture (au_req ~method_ ())))
         [ "GET"; "HEAD"; "POST"; "PUT"; "PATCH"; "DELETE";
           "OPTIONS" ]
       && List.for_all
            (fun method_ ->
              both_error "unsupported request"
                (req_capture ~method_ ())
                (au_capture (au_req ~method_ ())))
            [ "CONNECT"; "TRACE"; "get"; ""; "POST " ]);
    probe "path shape and authorization safety"
      (List.for_all
         (fun path ->
           both_error "unsupported request"
             (req_capture ~path
                ~path_and_query:(Some path) ())
             (au_capture
                (au_req ~path ~path_and_query:(Some path) ())))
         [ "//evil"; "relative"; ""; "/a/../b"; "/%2e%2e/b";
           "/a;b"; "/a\\b"; "/%zz" ]
       && Result.is_ok
            (req_capture ~path:"/a/b" ~path_and_query:(Some "/a/b")
               ()));
    probe "upgrade and trailer headers reject"
      (List.for_all
         (fun headers ->
           both_error "unsupported request"
             (req_capture ~headers ())
             (au_capture (au_req ~headers ())))
         [ [ ("host", "example.com"); ("upgrade", "websocket");
             ("content-length", "2") ];
           [ ("host", "example.com"); ("Trailer", "x-a");
             ("content-length", "2") ] ]);
    probe "content-length leading zero capture rule"
      (both_error "unsupported request"
         (req_capture
            ~headers:
              [ ("host", "example.com"); ("content-length", "02") ]
            ())
         (au_capture
            (au_req
               ~headers:
                 [ ("host", "example.com");
                   ("content-length", "02") ]
               ()))
       && Result.is_ok
            (req_capture
               ~headers:
                 [ ("host", "example.com"); ("content-length", "0") ]
               ~body:"" ())
       && both_error "unsupported request framing"
            (req_capture
               ~headers:
                 [ ("host", "example.com"); ("content-length", "") ]
               ())
            (au_capture
               (au_req
                  ~headers:
                    [ ("host", "example.com");
                      ("content-length", "") ]
                  ())));
    probe "transfer framing and event stream unsupported"
      (List.for_all
         (fun headers ->
           both_error "unsupported request"
             (req_capture ~headers ())
             (au_capture (au_req ~headers ())))
         [ [ ("host", "example.com");
             ("transfer-encoding", "chunked");
             ("content-length", "2") ];
           [ ("host", "example.com");
             ("transfer-encoding", "gzip") ];
           [ ("host", "example.com");
             ("content-type", "application/vnd.amazon.eventstream");
             ("content-length", "2") ] ]
       && Result.is_ok
            (req_capture
               ~headers:
                 [ ("host", "example.com");
                   ("transfer-encoding", "chunked") ]
               ()));
    probe "trailers and length mismatch framing"
      (both_error "unsupported request framing"
         (req_capture ~trailers_present:true ())
         (au_capture
            (au_req
               ~frames:
                 [ Au.Data_frame "hi"; Au.Trailers_frame [] ]
               ()))
       && both_error "unsupported request framing"
            (req_capture
               ~headers:
                 [ ("host", "example.com");
                   ("content-length", "3") ]
               ())
            (au_capture
               (au_req
                  ~headers:
                    [ ("host", "example.com");
                      ("content-length", "3") ]
                  ())));
    probe "body over max never captures"
      (req_capture
         ~headers:[ ("host", "example.com") ]
         ~body:(String.make (Req.transaction_max_body + 1) 'x')
         ()
       = Error "request body exceeds configured limit"
       && Req.transaction_max_body = 16 * 1024 * 1024
       && Au.max_body = Req.transaction_max_body);
    probe "fingerprints cross-copy"
      (match req_capture (), au_capture (au_req ()) with
       | Ok tx, Ok captured ->
           tx.Req.target_sha256
           = captured.Au.captured_transaction.Au.tx_target_sha256
           && tx.Req.headers_sha256
              = captured.Au.captured_transaction.Au.tx_headers_sha256
           && tx.Req.body_sha256
              = captured.Au.captured_transaction.Au.tx_body_sha256
           && tx.Req.body_bytes = 2
           && captured.Au.captured_restored_body = "hi"
           && Req.http_transaction_is_valid tx
           && Au.http_transaction_is_valid
                captured.Au.captured_transaction
       | _ -> false);
    probe "fingerprint header grouping and target default"
      (let headers_a =
         [ ("x-b", "2"); ("host", "example.com"); ("x-a", "1");
           ("x-b", "3"); ("content-length", "2") ]
       in
       let headers_b =
         [ ("X-A", "1"); ("host", "example.com");
           ("content-length", "2"); ("x-b", "2"); ("x-b", "3") ]
       in
       match
         ( req_capture ~headers:headers_a ~path_and_query:None (),
           req_capture ~headers:headers_b ~path_and_query:None () )
       with
       | Ok a, Ok b ->
           a.Req.headers_sha256 = b.Req.headers_sha256
           && a.Req.target_sha256
              = Codex_linux_helper_mounts.sha256_hex "/"
       | _ -> false);
    probe "reserve outcome and retained lease"
      (au_capture (au_req ~live_lease:false ~acquire:`Timed_out ())
       = Error "request buffer capacity unavailable"
       && au_capture (au_req ~live_lease:false ~acquire:`Closed ())
          = Error "request buffer budget closed"
       && (match
             au_capture (au_req ~live_lease:false ~acquire:`Acquired ())
           with
           | Ok captured -> captured.Au.captured_lease_retained
           | Error _ -> false)
       && (match
             au_capture (au_req ~live_lease:true ~acquire:`Closed ())
           with
           | Ok captured -> captured.Au.captured_lease_retained
           | Error _ -> false));
    (* gate / validity *)
    probe "is_valid body bounds both copies"
      (let hash = String.make 64 'a' in
       let req_tx body_bytes =
         { Req.method_ = "GET"; Req.target_sha256 = hash;
           Req.headers_sha256 = hash; Req.body_sha256 = hash;
           Req.body_bytes }
       in
       let au_tx body_bytes =
         { Au.tx_method = "GET"; Au.tx_target_sha256 = hash;
           Au.tx_headers_sha256 = hash; Au.tx_body_sha256 = hash;
           Au.tx_body_bytes = Int64.of_int body_bytes }
       in
       Req.http_transaction_is_valid (req_tx Req.transaction_max_body)
       && Au.http_transaction_is_valid (au_tx Au.max_body)
       && not
            (Req.http_transaction_is_valid
               (req_tx (Req.transaction_max_body + 1)))
       && not (Au.http_transaction_is_valid (au_tx (Au.max_body + 1)))
       && not (Req.http_transaction_is_valid (req_tx (-1)))
       && not (Au.http_transaction_is_valid (au_tx (-1))));
    probe "is_valid hash and method shape"
      (let hash = String.make 64 'a' in
       let tx method_ target =
         { Req.method_ = method_; Req.target_sha256 = target;
           Req.headers_sha256 = hash; Req.body_sha256 = hash;
           Req.body_bytes = 0 }
       in
       Req.http_transaction_is_valid (tx "GET" hash)
       && not (Req.http_transaction_is_valid (tx "GET" (String.make 64 'A')))
       && not (Req.http_transaction_is_valid (tx "GET" (String.make 63 'a')))
       && not (Req.http_transaction_is_valid (tx "GET" (String.make 64 'g')))
       && not (Req.http_transaction_is_valid (tx "CONNECT" hash)));
    probe "requires_review short-circuit and error"
      (let consulted = ref false in
       let decider reviews =
         Au.make_decider ~reviews_requests:reviews
           (fun _ -> Au.deny "x")
       in
       Au.requires_review ~decider:(decider false)
         ~host_requires_review:(fun _ _ ->
           consulted := true;
           Ok true)
         ~host:"example.com" ~port:443
       = Ok false
       && not !consulted
       && Au.requires_review ~decider:(decider true)
            ~host_requires_review:(fun _ _ -> Ok true)
            ~host:"example.com" ~port:443
          = Ok true
       && Au.requires_review ~decider:(decider true)
            ~host_requires_review:(fun _ _ -> Error "state down")
            ~host:"example.com" ~port:443
          = Error "state down"
       && Req.transaction_requires_review
            ~decider_reviews_requests:true ~host_requires_review:true
       && not
            (Req.transaction_requires_review
               ~decider_reviews_requests:false
               ~host_requires_review:true));
    probe "evaluate gate deny arms"
      (Req.transaction_evaluate_gate ~method_allowed:true
         ~allow_upstream_proxy:false ~capture_ok:true
       = `Evaluate_for_transaction
       && List.for_all
            (fun (method_allowed, allow_upstream_proxy, capture_ok) ->
              Req.transaction_evaluate_gate ~method_allowed
                ~allow_upstream_proxy ~capture_ok
              = `Deny_not_reviewable)
            [ (false, false, true); (true, true, true);
              (true, false, false); (false, true, false) ]
       && Req.transaction_not_reviewable_reason
          = "request_not_reviewable"
       && Req.transaction_capture_timeout_seconds = 30
       && Au.capture_timeout_seconds = 30);
    probe "decider defaults deny transaction"
      (let decider = Au.make_decider (fun _ -> Au.deny "x") in
       not decider.Au.decider_reviews_requests
       && Au.decider_default_reviews_requests = false);
    probe "budget constants"
      (Req.buffer_slot_count = 8 && Au.buffer_slot_count = 8
       && Req.buffer_reserve_timeout_seconds = 5
       && Au.buffer_reserve_timeout_seconds = 5
       && Req.buffer_capacity_unavailable
          = "request buffer capacity unavailable"
       && Req.buffer_budget_closed = "request buffer budget closed"
       && Req.reserve_decision ~has_live_lease:true
            ~acquire:`Timed_out
          = Req.Reserve_reuse_lease
       && Req.reserve_decision ~has_live_lease:false
            ~acquire:`Closed
          = Req.Reserve_error "request buffer budget closed");
    (* body-budget framing predicates *)
    probe "event stream mime shape"
      (Req.is_amazon_event_stream
         [ ("content-type",
            " Application/VND.Amazon.EventStream ; charset=x") ]
       && Au.is_amazon_event_stream
            [ ("Content-Type", "application/vnd.amazon.eventstream") ]
       && not
            (Req.is_amazon_event_stream
               [ ("content-type",
                  "application/vnd.amazon.eventstream2") ])
       && not (Req.is_amazon_event_stream []));
    probe "event stream obs-text and multiple values"
      (not
         (Req.is_amazon_event_stream
            [ ("content-type",
               "application/vnd.amazon.eventstream; x=\x80") ])
       && Req.is_amazon_event_stream
            [ ("content-type", "text/plain");
              ("content-type", "application/vnd.amazon.eventstream") ]
       && not
            (Au.is_amazon_event_stream
               [ ("content-type",
                  "application/vnd.amazon.eventstream\x7f") ]));
    probe "transfer framing supported shapes"
      (Req.supported_transfer_framing []
       && Req.supported_transfer_framing
            [ ("transfer-encoding", " Chunked\t") ]
       && Au.supported_transfer_framing
            [ ("Transfer-Encoding", "CHUNKED") ]);
    probe "transfer framing rejected shapes"
      (List.for_all
         (fun headers ->
           not (Req.supported_transfer_framing headers)
           && not (Au.supported_transfer_framing headers))
         [ [ ("transfer-encoding", "gzip") ];
           [ ("transfer-encoding", "gzip, chunked") ];
           [ ("transfer-encoding", "chunked");
             ("transfer-encoding", "chunked") ];
           [ ("transfer-encoding", "chunked");
             ("content-length", "2") ];
           [ ("transfer-encoding", "chunked\x80") ];
           [ ("transfer-encoding", "") ] ]);
    probe "content length matches shapes"
      (Req.content_length_matches [] 99
       && Req.content_length_matches [ ("content-length", "2") ] 2
       && Req.content_length_matches
            [ ("content-length", String.make 100 '0' ^ "2") ] 2
       && Au.content_length_matches
            [ ("Content-Length", String.make 100 '0' ^ "2") ] 2
       && Req.content_length_matches [ ("content-length", "0") ] 0);
    probe "content length rejected spellings"
      (List.for_all
         (fun value ->
           not (Req.content_length_matches [ ("content-length", value) ] 2)
           && not (Au.content_length_matches [ ("content-length", value) ] 2))
         [ ""; "+2"; " 2"; "2 "; "0x2"; "2_0"; "-2"; "2\x80";
           "99999999999999999999999999" ]
       && not
            (Req.content_length_matches
               [ ("content-length", "2"); ("content-length", "2") ]
               2));
    probe "content length size mismatch"
      (not (Req.content_length_matches [ ("content-length", "3") ] 2)
       && not (Au.content_length_matches [ ("content-length", "1") ] 2)
       && Req.content_length_matches [ ("content-length", "0002") ] 2);
    probe "framing header names case-insensitive"
      (Req.supported_transfer_framing
         [ ("TRANSFER-ENCODING", "chunked") ]
       && not
            (Req.supported_transfer_framing
               [ ("transfer-encoding", "chunked");
                 ("CONTENT-LENGTH", "2") ])
       && Req.is_amazon_event_stream
            [ ("CONTENT-TYPE", "application/vnd.amazon.eventstream") ]);
    (* collect_body *)
    probe "collect exact limit and fragmented"
      (Req.collect_body
         [ Req.Data_frame "ab"; Req.Data_frame "cd" ]
         ~max_bytes:4
       = Ok (4, 4, None)
       && Req.collect_body [ Req.Data_frame "abcde" ] ~max_bytes:4
          = Error "request body exceeds configured limit"
       && Au.collect_body
            [ Au.Data_frame "ab"; Au.Data_frame "cd" ] 4
          = Ok ("abcd", None, 4));
    probe "collect frame after trailers"
      (Req.collect_body
         [ Req.Data_frame "ab"; Req.Trailers_frame [];
           Req.Data_frame "c" ]
         ~max_bytes:16
       = Error "unexpected request frame after trailers"
       && Au.collect_body
            [ Au.Trailers_frame []; Au.Trailers_frame [] ] 16
          = Error "unexpected request frame after trailers"
       && Req.collect_body
            [ Req.Trailers_frame []; Req.Other_frame ] ~max_bytes:16
          = Error "unexpected request frame after trailers");
    probe "collect read error precedence"
      (Req.collect_body [ Req.Frame_error ] ~max_bytes:16
       = Error "cannot read request body"
       && Req.collect_body
            [ Req.Trailers_frame []; Req.Frame_error ] ~max_bytes:16
          = Error "cannot read request body"
       && Au.collect_body
            [ Au.Trailers_frame []; Au.Frame_error ] 16
          = Error "cannot read request body"
       && Req.collect_body_read_error = "cannot read request body"
       && Req.collect_body_alloc_error
          = "request body buffer allocation failed");
    probe "collect other frame continues"
      (Req.collect_body
         [ Req.Other_frame; Req.Data_frame "ab"; Req.Other_frame ]
         ~max_bytes:16
       = Ok (2, 2, None)
       && Au.collect_body
            [ Au.Other_frame; Au.Data_frame "ab" ] 16
          = Ok ("ab", None, 2));
    probe "collect capacity growth capped"
      (Req.collect_body
         [ Req.Data_frame "a"; Req.Data_frame "b";
           Req.Data_frame "cd"; Req.Data_frame "efgh" ]
         ~max_bytes:100
       = Ok (8, 8, None)
       && Req.collect_body
            [ Req.Data_frame "a"; Req.Data_frame "bcdef" ]
            ~max_bytes:100
          = Ok (6, 6, None)
       && Req.collect_body [ Req.Data_frame "abcd" ] ~max_bytes:4
          = Ok (4, 4, None)
       && Req.collect_body [] ~max_bytes:4 = Ok (0, 0, None)
       && Au.collect_body [] 4 = Ok ("", None, 0));
    probe "collect trailers returned"
      (Req.collect_body
         [ Req.Data_frame "ab";
           Req.Trailers_frame [ ("x-a", "1") ] ]
         ~max_bytes:16
       = Ok (2, 2, Some [ ("x-a", "1") ])
       && Au.collect_body
            [ Au.Data_frame "ab";
              Au.Trailers_frame [ ("x-a", "1") ] ]
            16
          = Ok ("ab", Some [ ("x-a", "1") ], 2));
    (* buffer lease *)
    probe "lease eight slots ninth unavailable"
      (let pool = make_lease_pool () in
       let holders =
         List.init 8 (fun _ ->
             match lease_reserve pool ~extension_lease:None with
             | Ok holder -> holder
             | Error _ -> failwith "slot")
       in
       lease_reserve pool ~extension_lease:None
       = Error "request buffer capacity unavailable"
       &&
       (lease_drop (List.hd holders);
        match lease_reserve pool ~extension_lease:None with
        | Ok _ -> true
        | Error _ -> false));
    probe "lease nested reuse consumes no slot"
      (let pool = make_lease_pool () in
       match lease_reserve pool ~extension_lease:None with
       | Error _ -> false
       | Ok holder ->
           (match
              lease_reserve pool ~extension_lease:(Some holder)
            with
            | Ok nested ->
                nested.holder_lease = holder.holder_lease
                && List.length pool.live_leases = 1
            | Error _ -> false));
    probe "lease retained frame holds slot"
      (let pool = make_lease_pool () in
       match lease_reserve pool ~extension_lease:None with
       | Error _ -> false
       | Ok holder ->
           let queued = lease_clone holder in
           lease_drop holder;
           let held = List.length pool.live_leases = 1 in
           lease_drop queued;
           held && pool.live_leases = []);
    probe "lease closed and expired extension"
      (let pool = make_lease_pool () in
       pool.budget_closed <- true;
       lease_reserve pool ~extension_lease:None
       = Error "request buffer budget closed"
       &&
       let pool = make_lease_pool () in
       match lease_reserve pool ~extension_lease:None with
       | Error _ -> false
       | Ok holder ->
           let first = holder.holder_lease in
           lease_drop holder;
           (match
              lease_reserve pool ~extension_lease:(Some holder)
            with
            | Ok fresh -> fresh.holder_lease <> first
            | Error _ -> false));
    (* socket path *)
    probe "socket posix convention"
      (Req.socket_path_is_absolute Req.Posix_convention "/run/a.sock"
       && not
            (Req.socket_path_is_absolute Req.Posix_convention
               "run/a.sock")
       && not
            (Req.socket_path_is_absolute Req.Posix_convention
               "C:\\a.sock")
       && not
            (Req.socket_path_is_absolute Req.Posix_convention
               "\\\\server\\share\\a.sock")
       && not (Req.socket_path_is_absolute Req.Posix_convention ""));
    probe "socket windows convention"
      (List.for_all
         (Req.socket_path_is_absolute Req.Windows_convention)
         [ "C:\\a.sock"; "c:/a.sock"; "\\\\server\\share\\a.sock";
           "//server/share/a.sock"; "\\\\.\\pipe\\a";
           "\\\\?\\C:\\a.sock"; "/unix/style.sock" ]
       && List.for_all
            (fun path ->
              not
                (Req.socket_path_is_absolute Req.Windows_convention
                   path))
            [ "C:a.sock"; "\\a.sock"; "a.sock"; "1:\\a.sock" ]);
    probe "socket unknown convention either syntax"
      (Req.socket_path_is_absolute Req.Unknown_convention
         "C:\\a.sock"
       && Req.socket_path_is_absolute Req.Unknown_convention
            "\\\\server\\share\\a.sock"
       && Req.socket_path_is_absolute Req.Unknown_convention
            "/run/a.sock"
       && not
            (Req.socket_path_is_absolute Req.Unknown_convention
               "relative.sock"));
    probe "socket unc empty components reject"
      (List.for_all
         (fun path ->
           not
             (Req.socket_path_is_absolute Req.Windows_convention path))
         [ "\\\\server"; "\\\\server\\"; "\\\\\\\\share"; "\\\\";
           "\\\\?/" ]
       && Req.socket_path_is_absolute Req.Windows_convention
            "\\\\?\\pipe\\a");
    probe "socket allowlist validation wording"
      (let cfg paths =
         { Life.default_network_proxy_config with
           Life.cfg_unix_sockets =
             Some
               (List.map
                  (fun path -> (path, Life.Allow_socket))
                  paths) }
       in
       Life.validate_unix_socket_allowlist_paths
         (cfg [ "\\\\server\\share\\a.sock" ]) "windows"
       = Ok ()
       && Life.validate_unix_socket_allowlist_paths
            (cfg [ "C:\\a.sock" ]) "legacy-os"
          = Ok ()
       && Life.validate_unix_socket_allowlist_paths
            (cfg [ "/ok.sock"; "relative.sock" ]) "linux"
          = Error
              "invalid network.allow_unix_sockets[1]: expected a \
               NUL-free absolute path for Linux, got \
               \"relative.sock\"");
    probe "socket allowlist nul and platform names"
      (let cfg paths =
         { Life.default_network_proxy_config with
           Life.cfg_unix_sockets =
             Some
               (List.map
                  (fun path -> (path, Life.Allow_socket))
                  paths) }
       in
       (match
          Life.validate_unix_socket_allowlist_paths
            (cfg [ "/a\000b.sock" ]) "macos"
        with
        | Error message ->
            String.length message > 0
            && Req.contains_sub message "for Macos"
        | Ok () -> false)
       && (match
             Life.validate_unix_socket_allowlist_paths
               (cfg [ "relative.sock" ]) "plan9"
           with
           | Error message -> Req.contains_sub message "for Unknown"
           | Ok () -> false)
       && Life.validate_unix_socket_allowlist_paths
            (cfg [ "/denied.sock" ]) "linux"
          = Ok ());
  ]

let negative_probes_pass =
  List.length negative_probes = 52
  && List.for_all (fun probe -> probe.probe_passed) negative_probes
