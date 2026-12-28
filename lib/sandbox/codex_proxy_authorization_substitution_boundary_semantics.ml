(* Proxy authorization-path / body-budget / secret-substitution
   boundary semantics, completeness deepening round 73 (sandbox
   line).

   Upstream: network-proxy/src/authorization_path.rs,
   body_budget.rs and secret_substitution.rs at 52baeae -- MITM
   hook path safety, shared buffer lease/framing/collect rules,
   and bounded byte-exact secret substitution after destination
   authorization.  Earlier rounds transcribed these into
   Codex_network_proxy_request_policy, re-embodied the framing/
   collect copy in Codex_network_policy_audit_transaction_
   semantics and the substitution copy in
   Codex_proxy_state_secret_context_semantics; this round
   re-embodies the boundary algebra under upstream names,
   cross-checking the copies against each other.  No socket is
   opened and no secret leaves the caller-supplied values;
   platform_verified = false.

   52 bodies: authorization path 12 (upstream accepts, upstream
   rejects, encoded dot-only, empty segments, dotted names,
   encoded space/utf8, encoded separators, malformed escapes,
   raw separators, hex boundaries, query-like segment, trailing
   dots), body budget 12 (reserve reuse, reserve outcomes,
   event-stream match, event-stream to_str failure, event-stream
   non-match, transfer framing, transfer framing rejects,
   content-length match, content-length rejects, collect
   capacity, collect limit/trailers, collect error precedence),
   substitution headers/preserve 12 (identity lists, identity
   rejects, digest headers, checksum prefix, trailer headers,
   event-stream/framing, preserve unsupported, preserve
   supported, header-name case, non-UTF8 values, identity
   whitespace, plain headers), validate/compile 8 (port domain,
   max-body domain, binding count, placeholder bounds, overlap
   order, secret contains placeholder, secret length, compile
   order), apply 8 (substitute/framing rewrite, scheme/port
   scope, preserved/current headers, trailers/content-length,
   match overlap, expanded limit, search work limit, occurrence
   limit).

   Production fail-open deviations fixed this round:
   (1) Substitution validate in both copies accepted any nonzero
   int port and any negative max_body_bytes; upstream port is
   u16 and max_body_bytes is usize, so a config port of 70000
   validated and apply matched a uri_port of 70000 that no URI
   can carry.  Port must be 1..65535 and max_body_bytes
   non-negative in validate, and apply re-checks the port domain
   for unvalidated configs.  (2) is_amazon_event_stream in the
   audit copy had no HeaderValue::to_str guard, and the
   request-policy copy used is_ascii, so a control/DEL/obs-text
   byte after the ';' still read as event-stream (or, in the
   state copy, an identity coding carrying CR read as identity
   because its shared trim strips CR/LF); to_str succeeds only
   for visible ASCII plus tab/space, and all copies now reject
   such values outright.  (3) The audit collect_body checked
   trailers before classifying the frame, so an error frame
   after trailers read "unexpected request frame after
   trailers"; upstream maps the frame error first, so it reads
   "cannot read request body".  (4) The substitution occurrence
   scan measured List.length matches on every hit (quadratic
   past the 65,536 cap) and kept scanning after the cap, and
   find_sub_from materialized a substring per offset, amplifying
   work far past the charged 256 MiB search bound; counting is
   O(1), the scan stops at the cap like upstream's early return,
   and window comparison is allocation-free in both copies.

   Upstream allowances kept exactly, never tightened: empty and
   dotted-name segments are safe, three decoded dots are safe,
   an absent transfer-encoding/content-length is supported, a
   non-data non-trailers frame is skipped, x-amz-checksum
   without the trailing dash is supported, max_body_bytes = 0
   validates, and exactly 65,536 occurrences substitute.
   platform_verified = false.  ococ overlap registered only:
   ococ has no network-proxy/secret-substitution code to reuse. *)

let platform_verified = false

let deepened_count = 52

module Req = Codex_network_proxy_request_policy
module Au = Codex_network_policy_audit_transaction_semantics
module St = Codex_proxy_state_secret_context_semantics
module Up = Codex_proxy_upstream_connector_semantics

type probe = { probe_name : string; probe_passed : bool }

let probe probe_name probe_passed = { probe_name; probe_passed }

let safe path =
  Req.is_safe_for_authorization path
  && Up.is_safe_for_authorization path

let unsafe path =
  (not (Req.is_safe_for_authorization path))
  && not (Up.is_safe_for_authorization path)

let marker = "codex-secret-0123456789abcdef"

let req_config ?(port = 443) ?(max_body_bytes = 1024)
    ?(replacements =
      [ { Req.placeholder = marker; secret_source = "SECRET" } ]) () =
  { Req.replacements; port; max_body_bytes }

let validate_ok config =
  Req.validate_substitution_config config
    ~validate_secret_source:(fun _ -> Ok ())
  = Ok ()

let validate_err config wording =
  Req.validate_substitution_config config
    ~validate_secret_source:(fun _ -> Ok ())
  = Error wording

let invalid_config =
  "invalid body substitution port, bindings, or limit (maximum 16 MiB)"

let apply_req ?(config = req_config ()) ?(secrets = [ "actual-secret" ])
    ?(scheme = Some "https") ?(uri_port = None)
    ?(original_headers_supported = None)
    ?(headers = []) ?(trailers_present = false) body =
  Req.apply_substitution config ~secrets ~scheme ~uri_port
    ~original_headers_supported ~headers ~body ~trailers_present

let is_error = function Error _ -> true | Ok _ -> false

let negative_probes =
  [ (* ---- authorization path (12) ---- *)
    probe "upstream unambiguous paths accepted"
      (List.for_all safe
         [ "/openai/openai"; "/openai/openai/issues/123";
           "/openai/openai/a..b"; "/openai/openai/%20space";
           "/openai/openai/%E2%9C%93";
           "/openai/openai/contents/%2Egitignore";
           "/openai/openai/contents/.%2Egithub";
           "/openai/openai/%2e%2efoo"; "/openai/openai/%2e%2e%2e" ]);
    probe "upstream ambiguous paths rejected"
      (List.for_all unsafe
         [ "/openai/openai/../codex"; "/openai/openai/./issues";
           "/openai/openai\\..\\codex"; "/openai/openai/%2e%2e/codex";
           "/openai/openai/%2E%2E/codex";
           "/openai/openai/%2f..%2fcodex";
           "/openai/openai/%5c..%5ccodex";
           "/openai/openai/%252e%252e/codex"; "/openai/openai/%";
           "/openai/openai/%2"; "/openai/openai/%zz";
           "/openai/openai/file;parameter";
           "/openai/openai/file%3bparameter";
           "/openai/openai/file%3Bparameter" ]);
    probe "encoded dot-only segments rejected"
      (unsafe "/a/%2e/b" && unsafe "/a/.%2e/b" && unsafe "/a/%2e./b"
       && safe "/a/.../b" && safe "/a/%2e%2e%2e/b");
    probe "empty segments accepted"
      (safe "" && safe "/" && safe "//a//b//" && safe "/a/");
    probe "dotted names accepted"
      (safe "/a/.gitignore" && safe "/a/..foo" && safe "/a/foo..bar");
    probe "encoded space and utf8 accepted"
      (safe "/a/%20space" && safe "/a/%E2%9C%93" && safe "/a/%41bc");
    probe "encoded separators rejected"
      (unsafe "/a/%25/b" && unsafe "/a/%2F/b" && unsafe "/a/%5C/b"
       && unsafe "/a/%3b/b");
    probe "malformed escapes rejected"
      (unsafe "/a/%" && unsafe "/a/%2" && unsafe "/a/%2g"
       && unsafe "/a/%g2" && unsafe "/a/100%");
    probe "raw separators rejected"
      (unsafe "/a\\b" && unsafe "/a;b" && unsafe "/a/b;c/d");
    probe "hex digit boundaries"
      (safe "/a/%2Egit" && unsafe "/a/%2e%2E/b" && safe "/a/%39%61");
    probe "query-like segment accepted"
      (safe "/a/..?x" && safe "/a/.#frag");
    probe "trailing and leading dots accepted"
      (safe "/a/foo." && safe "/a/.foo" && unsafe "/a/./b");
    (* ---- body budget (12) ---- *)
    probe "reserve reuses live lease"
      (Req.reserve_decision ~has_live_lease:true ~acquire:`Closed
       = Req.Reserve_reuse_lease
       && Au.reserve_in ~has_live_lease:true
            ~acquire:(fun _ -> `Timed_out)
          = Ok Au.Reserve_reused_lease);
    probe "reserve outcomes and wording"
      (Req.reserve_decision ~has_live_lease:false ~acquire:`Acquired
       = Req.Reserve_acquire
       && Req.reserve_decision ~has_live_lease:false
            ~acquire:`Timed_out
          = Req.Reserve_error "request buffer capacity unavailable"
       && Au.reserve_in ~has_live_lease:false
            ~acquire:(fun secs ->
              if secs = 5 then `Closed else `Acquired)
          = Error "request buffer budget closed"
       && Req.buffer_slot_count = 8 && Au.buffer_slot_count = 8);
    probe "event stream mime match"
      (Req.is_amazon_event_stream
         [ ("content-type",
            " Application/Vnd.Amazon.Eventstream; version=1") ]
       && Au.is_amazon_event_stream
            [ ("Content-Type",
               "\tapplication/vnd.amazon.eventstream\t") ]);
    probe "event stream to_str failure rejected"
      ((not
          (Req.is_amazon_event_stream
             [ ("content-type",
                "application/vnd.amazon.eventstream; \001") ]))
       && (not
             (Au.is_amazon_event_stream
                [ ("content-type",
                   "application/vnd.amazon.eventstream;\255") ]))
       && not
            (Req.is_amazon_event_stream
               [ ("content-type",
                  "\127application/vnd.amazon.eventstream") ]));
    probe "event stream non-match and second value"
      ((not
          (Req.is_amazon_event_stream
             [ ("content-type", "application/json") ]))
       && Req.is_amazon_event_stream
            [ ("content-type", "application/json");
              ("content-type", "application/vnd.amazon.eventstream") ]
       && not (Au.is_amazon_event_stream []));
    probe "transfer framing supported"
      (Req.supported_transfer_framing []
       && Req.supported_transfer_framing
            [ ("transfer-encoding", " Chunked\t") ]
       && Au.supported_transfer_framing
            [ ("Transfer-Encoding", "CHUNKED") ]);
    probe "transfer framing rejected"
      ((not
          (Req.supported_transfer_framing
             [ ("transfer-encoding", "chunked");
               ("content-length", "1") ]))
       && (not
             (Req.supported_transfer_framing
                [ ("transfer-encoding", "gzip, chunked") ]))
       && (not
             (Au.supported_transfer_framing
                [ ("transfer-encoding", "chunked");
                  ("transfer-encoding", "chunked") ]))
       && not
            (Req.supported_transfer_framing
               [ ("transfer-encoding", "") ]));
    probe "content length match"
      (Req.content_length_matches [] 5
       && Req.content_length_matches [ ("content-length", "005") ] 5
       && Au.content_length_matches [ ("Content-Length", "0") ] 0);
    probe "content length rejected"
      ((not (Req.content_length_matches [ ("content-length", "5") ] 6))
       && (not
             (Req.content_length_matches
                [ ("content-length", "5"); ("content-length", "5") ]
                5))
       && (not (Req.content_length_matches [ ("content-length", "") ] 0))
       && (not
             (Au.content_length_matches [ ("content-length", "+5") ] 5))
       && (not
             (Req.content_length_matches [ ("content-length", " 5") ] 5))
       && not
            (Req.content_length_matches
               [ ("content-length", "99999999999999999999999") ] 5));
    probe "collect capacity growth"
      (Req.collect_body
         [ Req.Data_frame "ab"; Req.Data_frame "cdef";
           Req.Data_frame "ghij" ]
         ~max_bytes:100
       = Ok (10, 12, None)
       && Au.collect_body
            [ Au.Data_frame "ab"; Au.Data_frame "cde" ] 5
          = Ok ("abcde", None, 5));
    probe "collect limit and trailers"
      (Req.collect_body [ Req.Data_frame "abcd" ] ~max_bytes:4
       = Ok (4, 4, None)
       && Req.collect_body [ Req.Data_frame "abcde" ] ~max_bytes:4
          = Error "request body exceeds configured limit"
       && Au.collect_body
            [ Au.Trailers_frame []; Au.Data_frame "x" ] 10
          = Error "unexpected request frame after trailers");
    probe "collect error precedence and other frame"
      (Au.collect_body [ Au.Trailers_frame []; Au.Frame_error ] 10
       = Error "cannot read request body"
       && Au.collect_body [ Au.Frame_error ] 10
          = Error "cannot read request body"
       && Au.collect_body
            [ Au.Other_frame; Au.Data_frame "ab";
              Au.Trailers_frame [ ("x", "y") ] ]
            10
          = Ok ("ab", Some [ ("x", "y") ], 2));
    (* ---- substitution headers / preserve (12) ---- *)
    probe "identity encoding lists supported"
      (Req.body_substitution_headers_supported
         [ ("content-encoding", "Identity, identity");
           ("content-encoding", "IDENTITY") ]
       && St.body_substitution_headers_supported
            [ ("content-encoding", Some "identity") ]);
    probe "identity encoding rejected"
      ((not
          (Req.body_substitution_headers_supported
             [ ("content-encoding", "gzip") ]))
       && (not
             (Req.body_substitution_headers_supported
                [ ("content-encoding", "") ]))
       && (not
             (Req.body_substitution_headers_supported
                [ ("content-encoding", "identity,") ]))
       && not
            (St.body_substitution_headers_supported
               [ ("content-encoding", Some "identity\r") ]));
    probe "digest headers unsupported"
      (List.for_all
         (fun name ->
           not
             (Req.body_substitution_headers_supported
                [ (name, "placeholder-digest") ]))
         [ "content-md5"; "digest"; "content-digest"; "repr-digest";
           "x-amz-content-sha256" ]);
    probe "checksum prefix unsupported, bare name supported"
      ((not
          (Req.body_substitution_headers_supported
             [ ("x-amz-checksum-sha256", "x") ]))
       && (not
             (St.body_substitution_headers_supported
                [ ("x-amz-checksum-crc32", Some "x") ]))
       && Req.body_substitution_headers_supported
            [ ("x-amz-checksum", "x") ]);
    probe "trailer headers unsupported"
      (List.for_all
         (fun name ->
           not (Req.body_substitution_headers_supported [ (name, "x") ]))
         [ "trailer"; "x-amz-trailer"; "x-amz-decoded-content-length" ]);
    probe "event stream and framing unsupported"
      ((not
          (Req.body_substitution_headers_supported
             [ ("content-type",
                "application/vnd.amazon.eventstream") ]))
       && not
            (Req.body_substitution_headers_supported
               [ ("transfer-encoding", "gzip") ]));
    probe "preserve unsupported first wins"
      (Req.preserve_body_substitution_headers
         ~already_recorded:(Some false) []
       = Some false
       && Req.preserve_body_substitution_headers
            ~already_recorded:None
            [ ("content-encoding", "gzip") ]
          = Some false);
    probe "preserve supported first wins"
      (Req.preserve_body_substitution_headers
         ~already_recorded:(Some true)
         [ ("content-encoding", "gzip") ]
       = Some true
       && (let req =
             { St.sub_scheme = Some "https"; sub_port = None;
               sub_headers = []; sub_original_headers_supported = None;
               sub_body = marker; sub_trailers = false }
           in
           let once = St.preserve_body_substitution_headers req in
           (St.preserve_body_substitution_headers
              { once with
                St.sub_headers =
                  [ ("content-encoding", Some "gzip") ] })
             .St.sub_original_headers_supported
           = Some true));
    probe "header name case insensitive"
      ((not
          (Req.body_substitution_headers_supported
             [ ("Digest", "x") ]))
       && (not
             (Req.body_substitution_headers_supported
                [ ("TRANSFER-ENCODING", "chunked");
                  ("Content-Length", "1") ]))
       && not
            (St.body_substitution_headers_supported
               [ ("X-Amz-Checksum-Sha256", Some "x") ]));
    probe "non-utf8 header values unsupported"
      ((not
          (St.body_substitution_headers_supported
             [ ("content-encoding", None) ]))
       && (not
             (St.body_substitution_headers_supported
                [ ("transfer-encoding", None) ]))
       && not
            (Req.body_substitution_headers_supported
               [ ("content-encoding", "identity\255") ]));
    probe "identity whitespace supported"
      (Req.body_substitution_headers_supported
         [ ("content-encoding", "\tidentity , identity\t") ]);
    probe "plain headers supported both copies"
      (Req.body_substitution_headers_supported
         [ ("content-type", "application/json");
           ("content-length", "32") ]
       && St.body_substitution_headers_supported
            [ ("content-type", Some "application/json") ]);
    (* ---- validate / compile (8) ---- *)
    probe "port domain validated"
      (validate_err (req_config ~port:0 ()) invalid_config
       && validate_err (req_config ~port:65_536 ()) invalid_config
       && validate_err (req_config ~port:70_000 ()) invalid_config
       && validate_err (req_config ~port:(-1) ()) invalid_config
       && validate_ok (req_config ~port:65_535 ())
       && St.body_secret_substitution_config_validate
            { (St.default_body_secret_substitution_config
                 [ { St.replacement_placeholder = marker;
                     replacement_secret = St.Secret_env_var "SECRET" } ])
              with
              St.substitution_port = 70_000 }
          = Error invalid_config);
    probe "max body domain validated"
      (validate_err
         (req_config ~max_body_bytes:(16 * 1024 * 1024 + 1) ())
         invalid_config
       && validate_err (req_config ~max_body_bytes:(-1) ())
            invalid_config
       && validate_ok (req_config ~max_body_bytes:0 ())
       && validate_ok (req_config ~max_body_bytes:(16 * 1024 * 1024) ()));
    probe "binding count validated"
      (validate_err (req_config ~replacements:[] ()) invalid_config
       && (let replacements =
             List.init 33 (fun i ->
                 { Req.placeholder =
                     Printf.sprintf "placeholder-%016d" i;
                   secret_source = "SECRET" })
           in
           validate_err (req_config ~replacements ()) invalid_config
           && validate_ok
                (req_config
                   ~replacements:
                     (List.filteri (fun i _ -> i < 32) replacements)
                   ())));
    probe "placeholder bounds validated"
      (let wording =
         "body placeholders must be opaque ASCII markers of 16 to 256 \
          bytes"
       in
       let one placeholder =
         req_config
           ~replacements:
             [ { Req.placeholder; secret_source = "SECRET" } ]
           ()
       in
       validate_err (one (String.make 15 'x')) wording
       && validate_err (one (String.make 257 'x')) wording
       && validate_err (one (String.make 15 'x' ^ "\255")) wording
       && validate_ok (one (String.make 16 'x'))
       && validate_ok (one (String.make 256 'x')));
    probe "overlap order validated"
      (let overlapping =
         req_config
           ~replacements:
             [ { Req.placeholder = marker; secret_source = "A" };
               { Req.placeholder = marker; secret_source = "B" } ]
           ()
       in
       validate_err overlapping "body substitution bindings overlap"
       && Req.validate_substitution_config overlapping
            ~validate_secret_source:(fun source ->
              if source = "B" then Error "invalid proxy secret source"
              else Ok ())
          = Error "invalid proxy secret source");
    probe "compile secret contains placeholder"
      (is_error
         (Req.compile_substitution (req_config ())
            ~validate_secret_source:(fun _ -> Ok ())
            ~resolve_secret:(fun _ -> Ok marker)));
    probe "compile secret length bound"
      (is_error
         (Req.compile_substitution (req_config ~max_body_bytes:4 ())
            ~validate_secret_source:(fun _ -> Ok ())
            ~resolve_secret:(fun _ -> Ok "12345"))
       && Req.compile_substitution (req_config ~max_body_bytes:4 ())
            ~validate_secret_source:(fun _ -> Ok ())
            ~resolve_secret:(fun _ -> Ok "1234")
          = Ok [ "1234" ]);
    probe "compile order validate then resolve"
      (let resolved = ref false in
       is_error
         (Req.compile_substitution (req_config ~port:0 ())
            ~validate_secret_source:(fun _ -> Ok ())
            ~resolve_secret:(fun _ ->
              resolved := true;
              Ok "secret"))
       && not !resolved
       && Req.compile_substitution (req_config ())
            ~validate_secret_source:(fun _ -> Ok ())
            ~resolve_secret:(fun _ -> Error "missing proxy credential")
          = Error "missing proxy credential");
    (* ---- apply (8) ---- *)
    probe "apply substitutes and rewrites framing"
      (apply_req
         ~headers:
           [ ("transfer-encoding", "chunked");
             ("content-encoding", "Identity, identity") ]
         ("before:" ^ marker ^ ":after")
       = Ok
           ( "before:actual-secret:after",
             [ ("content-encoding", "Identity, identity");
               ("content-length", "26") ] ));
    probe "apply scheme and port scope"
      (apply_req ~scheme:(Some "http") marker
       = Error "body substitution requires its configured HTTPS port"
       && apply_req ~uri_port:(Some 444) marker
          = Error "body substitution requires its configured HTTPS port"
       && apply_req
            ~config:(req_config ~port:70_000 ())
            ~uri_port:(Some 70_000) marker
          = Error "body substitution requires its configured HTTPS port"
       && (match apply_req ~uri_port:(Some 443) marker with
           | Ok _ -> true
           | Error _ -> false));
    probe "apply preserved and current headers"
      (is_error
         (apply_req ~original_headers_supported:(Some false) marker)
       && is_error
            (apply_req
               ~headers:[ ("content-encoding", "gzip") ] marker)
       && is_error
            (apply_req ~original_headers_supported:(Some true)
               ~headers:[ ("digest", "x") ] marker));
    probe "apply trailers before content length"
      (apply_req ~trailers_present:true
         ~headers:[ ("content-length", "1") ] marker
       = Error "body substitution does not support request trailers"
       && apply_req ~headers:[ ("content-length", "1") ] marker
          = Error
              "body substitution content length does not match the \
               request body");
    probe "apply match overlap rejected, adjacent ok"
      (let overlapping =
         req_config ~max_body_bytes:1024
           ~replacements:
             [ { Req.placeholder = "0123456789abcdef0";
                 secret_source = "SECRET" } ]
           ()
       in
       is_error
         (apply_req ~config:overlapping ~secrets:[ "replacement" ]
            "0123456789abcdef0123456789abcdef0")
       && (match apply_req (marker ^ marker) with
           | Ok ("actual-secretactual-secret", _) -> true
           | _ -> false));
    probe "apply expanded limit"
      (let config = req_config ~max_body_bytes:40 () in
       is_error
         (apply_req ~config
            ~secrets:[ String.make 41 'x' ] marker)
       && (match
             apply_req ~config ~secrets:[ String.make 40 'x' ] marker
           with
           | Ok (body, _) -> String.length body = 40
           | Error _ -> false));
    probe "apply search work limit"
      (let replacements =
         List.init 32 (fun i ->
             { Req.placeholder =
                 String.make 254 'x' ^ Printf.sprintf "%02d" i;
               secret_source = "SECRET" })
       in
       apply_req
         ~config:
           (req_config ~max_body_bytes:(1024 * 1024) ~replacements ())
         ~secrets:(List.init 32 (fun _ -> "secret"))
         (String.make (1024 * 1024) 'x')
       = Error "body substitution search exceeds work limit");
    probe "apply occurrence limit"
      (let placeholder = "0123456789abcdef" in
       let config =
         req_config ~max_body_bytes:(2 * 1024 * 1024)
           ~replacements:
             [ { Req.placeholder; secret_source = "SECRET" } ]
           ()
       in
       let body count =
         String.concat "" (List.init count (fun _ -> placeholder))
       in
       (match
          apply_req ~config ~secrets:[ "y" ] (body 65_536)
        with
        | Ok (output, _) -> String.length output = 65_536
        | Error _ -> false)
       && apply_req ~config ~secrets:[ "y" ] (body 65_537)
          = Error "too many body substitution occurrences") ]

let negative_probes_pass =
  List.length negative_probes = deepened_count
  && List.for_all (fun p -> p.probe_passed) negative_probes
