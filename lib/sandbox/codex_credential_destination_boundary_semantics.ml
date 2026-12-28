(* Credential destination / authorization-path / replacement
   boundary semantics, completeness deepening round 76
   (sandbox line).

   Upstream: network-proxy/src/credential_broker/
   destination.rs (195), replacement.rs (155) and
   authorization_path.rs at 52baeae -- a configured credential
   destination is the only place a real credential may be
   substituted, so its parse decides where secrets can go:
   HTTPS unless loopback HTTP, exact host or scoped wildcard,
   port and path prefix, and a request matches only on an
   unambiguous authorization-safe path.  Earlier rounds
   transcribed these into Codex_credential_broker_policy and
   Codex_credential_provider_definition_semantics; this round
   re-embodies the boundary algebra under upstream names,
   cross-checking both production copies.  No socket is
   opened and no real credential is read.
   platform_verified = false.

   52 bodies: destination parse/scheme 12 (bare https default,
   loopback http default, non-loopback http and foreign
   scheme rejection, explicit default ports, wildcard scheme,
   userinfo, empty userinfo and path at-sign, query/fragment
   presence, invalid port spellings, empty/zero/leading-zero
   ports, alternate IPv4 loopback, invalid IPv4-like hosts),
   host normalization 11 (case, trailing dot, percent-decoded
   host, tab/newline removal, backslash separator, leading
   slashes, forbidden host characters, punycode and label
   separators, IPv6 canonicalization, invalid IPv6, empty
   labels and underscore), file route 8 (https exactness,
   2048 bound, authority spellings, query/backslash, Unicode
   whitespace/control, ambiguous dot-segment path, port
   route, host case and punycode), matching 12 (exact
   host/port, wildcard subdomain, wildcard apex/deep/empty
   label, mitm vs http interception, path prefix boundary,
   trailing-slash prefix, root prefix, unsafe request path,
   scheme and request port, absent request, local-binding
   bypass, hostname-only hook match), authorization path 4
   (upstream accept list, upstream reject list, decoded-dot
   counting, invalid percent), replacement 5 (masked
   overlap, longest span wins, tie and adjacency, generated
   alias context, child-env plan).

   Production fail-open deviations fixed this round, in both
   destination copies (now one parser,
   Codex_credential_destination_url_semantics): (1) an invalid
   port spelling (non-numeric, signed, underscored, hex,
   multi-colon, past 65535) silently read as the default
   port, so a destination upstream rejects became a live
   https destination on 443; ports are now digit-only up to
   65535, empty still meaning the default.  (2) Forbidden
   host characters (space, angle brackets, caret, pipe,
   controls, DEL) were kept as a hostname that could never
   match, while percent-encoded, tab/newline-split,
   backslash-separated, alternate-IPv4 (0x7f.1, 127.1,
   2130706433) and Unicode hosts never canonicalized to the
   host upstream derives -- loopback HTTP destinations in
   those spellings were refused and configured destinations
   silently pointed nowhere; hosts now percent-decode,
   domain-to-ASCII with punycode, ends-in-number IPv4
   validation and canonicalization, and bracketed IPv6
   canonicalization (zone ids and junk after the bracket
   reject).  (3) The path prefix was kept raw, so dot
   segments and escapes in a configured prefix never matched
   the normalized request path upstream compares against;
   prefixes now dot-segment-normalize with the WHATWG path
   percent-encode set.  (4) An at-sign anywhere rejected the
   destination, including in the path where upstream allows
   it, and empty userinfo upstream accepts was refused.
   (5) File routes only scanned ASCII for whitespace/control,
   so a NBSP, NEL or ideographic space rode into a route
   upstream calls invalid; the scan is Unicode-wide.
   (6) Generated-alias dummy ranges scanned byte offsets and
   hashed alias contexts that start or end inside a UTF-8
   sequence; upstream scans char indices and slices with
   text.get, so those never count.  (7) The local-binding
   bypass asked a WHATWG numeric-host question where upstream
   asks std IpAddr parse.

   Upstream allowances kept exactly, never tightened: empty
   userinfo, an at-sign in the path, an empty port, port 0,
   leading-zero ports, empty host labels, underscore hosts,
   a wildcard matching an empty-label subdomain, exactly
   2048 bytes of file route, and a generated alias confirming
   at a shifted offset when the context bytes are identical.
   Registered subset: exotic UTS46 compatibility mappings
   punycode instead of mapping to ASCII and joiner controls
   reject; both fail closed.  ococ overlap registered only:
   ococ has no credential-broker destination code to reuse. *)

let platform_verified = false

let deepened_count = 52

module Broker = Codex_credential_broker_policy
module Provider = Codex_credential_provider_definition_semantics

type probe = { probe_name : string; probe_passed : bool }

let probe probe_name probe_passed = { probe_name; probe_passed }

let dest value = Broker.parse_credential_destination value

let is_error value = Result.is_error (dest value)

let dest_is value ~scheme ~host ~wildcard ~port ~path =
  match dest value with
  | Ok d ->
      d.Broker.dest_scheme = scheme && d.Broker.dest_host = host
      && d.Broker.dest_wildcard = wildcard && d.Broker.dest_port = port
      && d.Broker.dest_path_prefix = path
  | Error _ -> false

let https = Broker.Destination_https
let http = Broker.Destination_http

let request scheme port path =
  Some
    { Broker.req_scheme = scheme; req_port = port; req_path = path }

let matches value host req =
  match dest value with
  | Ok d -> Broker.destination_matches_request d host req
  | Error _ -> false

let file_route value = Broker.parse_credential_file_route value

let negative_probes =
  [
    (* ---- destination parse / scheme ---- *)
    probe "bare host https default"
      (dest_is "api.example.com" ~scheme:https ~host:"api.example.com"
         ~wildcard:false ~port:443 ~path:"/"
       && dest_is "  api.example.com/api  " ~scheme:https
            ~host:"api.example.com" ~wildcard:false ~port:443
            ~path:"/api");
    probe "bare loopback http default"
      (dest_is "127.0.0.1" ~scheme:http ~host:"127.0.0.1"
         ~wildcard:false ~port:80 ~path:"/"
       && dest_is "localhost:8080" ~scheme:http ~host:"localhost"
            ~wildcard:false ~port:8080 ~path:"/"
       && dest_is "[::1]" ~scheme:http ~host:"::1" ~wildcard:false
            ~port:80 ~path:"/");
    probe "non-loopback http and foreign scheme rejected"
      (is_error "http://api.example.com"
       && is_error "ftp://api.example.com"
       && is_error "ws://127.0.0.1"
       && dest_is "HTTPS://api.example.com" ~scheme:https
            ~host:"api.example.com" ~wildcard:false ~port:443
            ~path:"/");
    probe "explicit default ports"
      (dest_is "http://127.0.0.1:443" ~scheme:http ~host:"127.0.0.1"
         ~wildcard:false ~port:443 ~path:"/"
       && dest_is "https://api.example.com:443" ~scheme:https
            ~host:"api.example.com" ~wildcard:false ~port:443
            ~path:"/"
       && dest_is "http://127.0.0.1:80" ~scheme:http
            ~host:"127.0.0.1" ~wildcard:false ~port:80 ~path:"/");
    probe "wildcard scheme"
      (dest_is "*.example.com:8443/api" ~scheme:https
         ~host:"example.com" ~wildcard:true ~port:8443 ~path:"/api"
       && is_error "http://*.example.com"
       && is_error "http://*.localhost"
       && is_error "*.*.example.com");
    probe "userinfo rejected"
      (List.for_all is_error
         [ "https://user@api.example.com";
           "https://user:pass@api.example.com";
           "https://:pass@api.example.com";
           "https://@@api.example.com";
           "user@api.example.com" ]);
    probe "empty userinfo and path at-sign allowed"
      (dest_is "https://@api.example.com" ~scheme:https
         ~host:"api.example.com" ~wildcard:false ~port:443 ~path:"/"
       && dest_is "api.example.com/@user" ~scheme:https
            ~host:"api.example.com" ~wildcard:false ~port:443
            ~path:"/@user");
    probe "query and fragment presence rejected"
      (List.for_all is_error
         [ "api.example.com?x=1"; "api.example.com?";
           "api.example.com#frag"; "api.example.com#";
           "api.example.com/api?x"; "api.example.com/api#f" ]);
    probe "invalid port spellings rejected"
      (List.for_all is_error
         [ "api.example.com:abc"; "api.example.com:99999";
           "api.example.com:65536"; "api.example.com:+443";
           "api.example.com:-443"; "api.example.com:44_3";
           "api.example.com:80:90"; "api.example.com:0x50";
           "[::1]:abc"; "api.example.com:443x" ]);
    probe "empty zero and leading-zero ports"
      (dest_is "api.example.com:" ~scheme:https
         ~host:"api.example.com" ~wildcard:false ~port:443 ~path:"/"
       && dest_is "api.example.com:0" ~scheme:https
            ~host:"api.example.com" ~wildcard:false ~port:0 ~path:"/"
       && dest_is "api.example.com:000443" ~scheme:https
            ~host:"api.example.com" ~wildcard:false ~port:443
            ~path:"/"
       && dest_is "api.example.com:65535" ~scheme:https
            ~host:"api.example.com" ~wildcard:false ~port:65535
            ~path:"/");
    probe "alternate ipv4 loopback canonicalized"
      (List.for_all
         (fun value ->
           dest_is value ~scheme:http ~host:"127.0.0.1"
             ~wildcard:false ~port:80 ~path:"/")
         [ "0x7f.1"; "127.1"; "2130706433"; "0177.0.0.1";
           "127.0.0.1."; "0x7f.0.0.1" ]);
    probe "invalid ipv4-like hosts rejected"
      (List.for_all is_error
         [ "999.1.1.1"; "1.2.3.4.5"; "08.0.0.1"; "*.127.0.0.1";
           "example.123"; "1.2.3.08" ]);
    (* ---- host normalization ---- *)
    probe "host case folded path case kept"
      (dest_is "API.Example.COM/API" ~scheme:https
         ~host:"api.example.com" ~wildcard:false ~port:443
         ~path:"/API");
    probe "trailing dot normalized"
      (dest_is "api.example.com./api" ~scheme:https
         ~host:"api.example.com" ~wildcard:false ~port:443
         ~path:"/api"
       && dest_is "localhost." ~scheme:http ~host:"localhost"
            ~wildcard:false ~port:80 ~path:"/");
    probe "percent-decoded host"
      (dest_is "%65xample.com" ~scheme:https ~host:"example.com"
         ~wildcard:false ~port:443 ~path:"/"
       && dest_is "example%2ecom" ~scheme:https ~host:"example.com"
            ~wildcard:false ~port:443 ~path:"/"
       && is_error "exam%2fple.com"
       && is_error "exam%5cple.com"
       && is_error "%zz.com");
    probe "tab and newline removed"
      (dest_is "exa\tmple.com" ~scheme:https ~host:"example.com"
         ~wildcard:false ~port:443 ~path:"/"
       && dest_is "example.com/ap\ni" ~scheme:https
            ~host:"example.com" ~wildcard:false ~port:443
            ~path:"/api");
    probe "backslash is a path separator"
      (dest_is "example.com\\admin" ~scheme:https
         ~host:"example.com" ~wildcard:false ~port:443
         ~path:"/admin"
       && dest_is "example.com\\@evil.com" ~scheme:https
            ~host:"example.com" ~wildcard:false ~port:443
            ~path:"/@evil.com"
       && dest_is "example.com\\..\\admin" ~scheme:https
            ~host:"example.com" ~wildcard:false ~port:443
            ~path:"/admin");
    probe "leading slashes swallowed"
      (dest_is "//example.com/api" ~scheme:https ~host:"example.com"
         ~wildcard:false ~port:443 ~path:"/api"
       && dest_is "/api" ~scheme:https ~host:"api" ~wildcard:false
            ~port:443 ~path:"/"
       && is_error "/"
       && is_error "");
    probe "forbidden host characters rejected"
      (List.for_all is_error
         [ "exam ple.com"; "exam<ple.com"; "exam>ple.com";
           "exam^ple.com"; "exam|ple.com"; "exam\127ple.com";
           "\001example.com"; "exam[ple.com"; "exam]ple.com" ]);
    probe "punycode and label separators"
      (dest_is "m\195\188nchen.de" ~scheme:https
         ~host:"xn--mnchen-3ya.de" ~wildcard:false ~port:443
         ~path:"/"
       && dest_is "example\227\128\130com" ~scheme:https
            ~host:"example.com" ~wildcard:false ~port:443 ~path:"/"
       && dest_is
            "\239\189\133\239\189\152\239\189\129\239\189\141\
             \239\189\144\239\189\140\239\189\133.com"
            ~scheme:https ~host:"example.com" ~wildcard:false
            ~port:443 ~path:"/");
    probe "ipv6 canonicalized"
      (dest_is "[0:0:0:0:0:0:0:1]" ~scheme:http ~host:"::1"
         ~wildcard:false ~port:80 ~path:"/"
       && dest_is "https://[::ffff:127.0.0.1]" ~scheme:https
            ~host:"::ffff:7f00:1" ~wildcard:false ~port:443
            ~path:"/"
       && dest_is "https://[2001:0DB8:0:0:0:0:0:1]" ~scheme:https
            ~host:"2001:db8::1" ~wildcard:false ~port:443 ~path:"/");
    probe "invalid ipv6 rejected"
      (List.for_all is_error
         [ "[::g]"; "[fe80::1%25eth0]"; "[::1]x"; "[::1";
           "[v1.fe80]"; "[]" ]);
    probe "empty labels and underscore hosts"
      (dest_is "sub..example.com" ~scheme:https
         ~host:"sub..example.com" ~wildcard:false ~port:443
         ~path:"/"
       && dest_is ".example.com" ~scheme:https
            ~host:".example.com" ~wildcard:false ~port:443 ~path:"/"
       && dest_is "exam_ple.com" ~scheme:https
            ~host:"exam_ple.com" ~wildcard:false ~port:443 ~path:"/"
       && is_error ".."
       && is_error ".");
    (* ---- file route ---- *)
    probe "file route https exactness"
      (Result.is_ok (file_route "https://api.example.com/v1")
       && file_route "http://api.example.com/v1"
          = Error "credential file routes require HTTPS"
       && file_route "HTTPS://api.example.com/v1"
          = Error "credential file routes require HTTPS"
       && Result.is_ok (file_route "https://api.example.com"));
    probe "file route 2048 bound"
      (let route = "https://example.com/" ^ String.make 2028 'a' in
       String.length route = 2048
       && Result.is_ok (file_route route)
       && file_route (route ^ "a")
          = Error "credential file route exceeds size limit");
    probe "file route authority spellings rejected"
      (List.for_all
         (fun value ->
           file_route value = Error "invalid credential file route")
         [ "https://*.example.com/v1"; "https://%65xample.com/v1";
           "https://user@example.com/v1"; "https:///v1" ]);
    probe "file route query fragment backslash rejected"
      (List.for_all
         (fun value ->
           file_route value = Error "invalid credential file route")
         [ "https://example.com/v1?x"; "https://example.com/v1#f";
           "https://example.com\\v1"; "https://example.com/v1\\x" ]);
    probe "file route unicode whitespace control rejected"
      (List.for_all
         (fun value ->
           file_route value = Error "invalid credential file route")
         [ "https://example.com/\194\160";
           "https://example.com/\194\133";
           "https://example.com/\227\128\128";
           "https://example.com/v 1" ]);
    probe "file route ambiguous dot-segment path"
      (List.for_all
         (fun value ->
           file_route value
           = Error "ambiguous credential file route path")
         [ "https://example.com/api/../admin";
           "https://example.com/%2e%2e/admin";
           "https://example.com/api/%2e";
           "https://example.com/api/./v1" ]);
    probe "file route port"
      ((match file_route "https://example.com:8443/api" with
        | Ok d -> d.Broker.dest_port = 8443
        | Error _ -> false)
       && (match file_route "https://example.com:443/" with
          | Ok d ->
              d.Broker.dest_port = 443 && d.Broker.dest_path_prefix = "/"
          | Error _ -> false)
       && Result.is_error (file_route "https://example.com:abc/api"));
    probe "file route host case and punycode"
      ((match file_route "https://API.example.com/v1" with
        | Ok d -> d.Broker.dest_host = "api.example.com"
        | Error _ -> false)
       && (match file_route "https://m\195\188nchen.de/v1" with
           | Ok d -> d.Broker.dest_host = "xn--mnchen-3ya.de"
           | Error _ -> false));
    (* ---- matching ---- *)
    probe "exact host and port matching"
      (matches "api.example.com:8443" "api.example.com"
         (request "https" (Some 8443) "/v1")
       && not
            (matches "api.example.com:8443" "api.example.com"
               (request "https" (Some 443) "/v1"))
       && not
            (matches "api.example.com" "other.example.com"
               (request "https" None "/v1")));
    probe "wildcard subdomain matching"
      (matches "*.example.com" "a.example.com"
         (request "https" None "/")
       && not (matches "*.example.com" "example.com"
                 (request "https" None "/")));
    probe "wildcard deep empty-label and lookalikes"
      (matches "*.example.com" "a.b.example.com"
         (request "https" None "/")
       && matches "*.example.com" ".example.com"
            (request "https" None "/")
       && not (matches "*.example.com" "evil-example.com"
                 (request "https" None "/"))
       && not (matches "*.example.com" "example.com.evil.com"
                 (request "https" None "/")));
    probe "mitm versus http interception"
      ((match dest "api.example.com" with
        | Ok d ->
            Broker.destination_requires_mitm d "api.example.com" 443
            && not
                 (Broker.destination_requires_http_interception d
                    "api.example.com" 443)
        | Error _ -> false)
       && match dest "127.0.0.1:8080" with
          | Ok d ->
              Broker.destination_requires_http_interception d
                "127.0.0.1" 8080
              && not (Broker.destination_requires_mitm d "127.0.0.1"
                        8080)
          | Error _ -> false);
    probe "path prefix boundary"
      (matches "api.example.com/api" "api.example.com"
         (request "https" None "/api")
       && matches "api.example.com/api" "api.example.com"
            (request "https" None "/api/v1")
       && not (matches "api.example.com/api" "api.example.com"
                 (request "https" None "/apix")));
    probe "trailing slash prefix"
      (matches "api.example.com/api/" "api.example.com"
         (request "https" None "/api/v1")
       && matches "api.example.com/api/" "api.example.com"
            (request "https" None "/api/")
       && not (matches "api.example.com/api/" "api.example.com"
                 (request "https" None "/api")));
    probe "root prefix matches safe paths"
      (matches "api.example.com" "api.example.com"
         (request "https" None "/anything/at/all")
       && matches "api.example.com/" "api.example.com"
            (request "https" None "/"));
    probe "unsafe request path never matches"
      (List.for_all
         (fun path ->
           not (matches "api.example.com" "api.example.com"
                  (request "https" None path)))
         [ "/%2e%2e/admin"; "/api/../admin"; "/api/..\\admin";
           "/file;parameter"; "/file%3bparameter"; "/%2f..%2fadmin";
           "/api/./v1" ]);
    probe "scheme and request port matching"
      (not (matches "api.example.com" "api.example.com"
              (request "http" (Some 443) "/"))
       && matches "127.0.0.1" "127.0.0.1" (request "http" None "/")
       && not (matches "127.0.0.1" "127.0.0.1"
                 (request "http" (Some 8080) "/")));
    probe "absent request matching"
      (not (matches "api.example.com" "api.example.com" None)
       && Broker.binding_matches_request
            (Broker.Exact_host "api.example.com") "api.example.com"
            None
       && not
            (Broker.binding_matches_request
               (Broker.Exact_host "api.example.com") "api.example.com"
               (request "http" None "/")));
    probe "local binding bypass"
      ((List.for_all
         (fun value ->
           match dest value with
           | Ok d ->
               Broker.destination_bypasses_proxy_with_local_binding d
           | Error _ -> false)
         [ "localhost"; "127.0.0.1"; "https://192.168.1.1";
           "[::1]"; "https://sub.localhost"; "*.localhost" ])
      && List.for_all
           (fun value ->
             match dest value with
             | Ok d ->
                 not
                   (Broker.destination_bypasses_proxy_with_local_binding
                      d)
             | Error _ -> false)
           [ "api.example.com"; "https://8.8.8.8"; "*.example.com" ]);
    probe "hostname only hook matching"
      (match dest "*.example.com:8443/api" with
       | Ok d ->
           Broker.destination_matches_hostname d "a.example.com"
           && not (Broker.destination_matches_host d "a.example.com"
                     443)
           && Broker.binding_matches_hostname
                (Broker.Configured_hosts [ d ]) "a.example.com"
       | Error _ -> false);
    (* ---- authorization path ---- *)
    probe "authorization path accept list"
      (List.for_all
         Codex_network_proxy_request_policy.is_safe_for_authorization
         [ "/openai/openai"; "/openai/openai/issues/123";
           "/openai/openai/a..b"; "/openai/openai/%20space";
           "/openai/openai/%E2%9C%93";
           "/openai/openai/contents/%2Egitignore";
           "/openai/openai/contents/.%2Egithub";
           "/openai/openai/%2e%2efoo"; "/openai/openai/%2e%2e%2e" ]);
    probe "authorization path reject list"
      (List.for_all
         (fun path ->
           not
             (Codex_network_proxy_request_policy
              .is_safe_for_authorization path))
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
    probe "authorization decoded dot counting"
      (Codex_network_proxy_request_policy.is_safe_for_authorization
         "/%2e%2e%2e"
       && Codex_network_proxy_request_policy.is_safe_for_authorization
            "/..a"
       && Codex_network_proxy_request_policy.is_safe_for_authorization
            "/a."
       && not
            (Codex_network_proxy_request_policy
             .is_safe_for_authorization "/%2e")
       && not
            (Codex_network_proxy_request_policy
             .is_safe_for_authorization "/."));
    probe "authorization invalid percent"
      (List.for_all
         (fun path ->
           not
             (Codex_network_proxy_request_policy
              .is_safe_for_authorization path))
         [ "/%"; "/%2"; "/%zz"; "/%2g"; "/a%2" ]);
    (* ---- replacement ---- *)
    probe "masked overlap"
      (let span start stop =
         { Broker.span_start = start; span_end = stop;
           span_value = "X"; span_dummy = None }
       in
       Broker.replacements_masked "0123456789" [ span 2 5; span 4 7 ]
       = "01\000\000\000\000\000" ^ "789");
    probe "render longest span wins"
      (let span start stop value =
         { Broker.span_start = start; span_end = stop;
           span_value = value; span_dummy = None }
       in
       let output, changed, _ =
         Broker.replacements_render "12345"
           [ span 0 2 "A"; span 0 5 "LONG!" ]
           ~natural_ranges:(fun _ _ -> [])
       in
       changed && output = "LONG!");
    probe "render tie first wins and adjacency"
      (let span start stop value =
         { Broker.span_start = start; span_end = stop;
           span_value = value; span_dummy = None }
       in
       let output, _, _ =
         Broker.replacements_render "xyz"
           [ span 0 3 "AAA"; span 0 3 "BBB" ]
           ~natural_ranges:(fun _ _ -> [])
       in
       let adjacent, _, _ =
         Broker.replacements_render "abcd"
           [ span 0 2 "AA"; span 2 4 "BB" ]
           ~natural_ranges:(fun _ _ -> [])
       in
       output = "AAA" && adjacent = "AABB");
    probe "generated alias context"
      (let text = "xx dummy- yy" in
       let alias = Broker.generated_alias_of_output text 3 9 in
       Broker.generated_dummy_ranges ~dummy_value:"dummy-"
         ~aliases:[ alias ] text
       = [ (3, 9) ]
       && Broker.generated_dummy_ranges ~dummy_value:"dummy-"
            ~aliases:[ alias ] "zz dummy- yy"
          = []
       && Broker.generated_dummy_ranges ~dummy_value:"dummy-"
            ~aliases:[ alias ] ("q" ^ text)
          = [ (4, 10) ]
       && Broker.generated_dummy_ranges ~dummy_value:"dummy-"
            ~aliases:[] text
          = []);
    probe "child env replacement plan"
      (Broker.child_env_replacement_plan
         ~credentials:[ "dummy-a"; "dummy-b" ]
         ~replacements:
           [ ("dummy-a", "dummy-b"); ("dummy-a", "other") ]
       = [ ("dummy-a", "dummy-b", Some "dummy-b");
           ("dummy-b", "dummy-b", Some "dummy-b") ]
       && Provider.parse_destination "*.example.com:8443/api"
          |> Result.is_ok);
  ]

let negative_probes_pass =
  List.length negative_probes = deepened_count
  && List.for_all (fun p -> p.probe_passed) negative_probes
