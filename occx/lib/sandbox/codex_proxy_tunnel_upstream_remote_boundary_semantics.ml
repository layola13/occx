(* Proxy brokered-tunnel / tcp-upstream / remote-config /
   native-certs boundary semantics, completeness deepening
   round 79 (sandbox line).

   Upstream: network-proxy/src/brokered_tunnel.rs,
   tcp_upstream.rs, remote_config.rs and native_certs.rs at
   52baeae.  Earlier rounds transcribed these into
   Codex_proxy_upstream_policy,
   Codex_proxy_upstream_connector_semantics,
   Codex_network_proxy_request_policy,
   Codex_standalone_proxy_config_semantics and
   Codex_launch_profile_proxy_semantics; this round
   re-embodies the boundary algebra under upstream names,
   cross-checking the production copies.  No socket is opened,
   no tunnel is forwarded and no certificate store is read.
   platform_verified = false.

   52 bodies: brokered peek_protocol 10, forward_http_request
   10, tcp upstream 10, remote config 15, native certs 7.

   Production fail-open deviations fixed this round:
   (1) The upstream-policy tunnel request-line check admitted
   any nonempty target, so spellings rama Uri rejects (junk
   punctuation, fragments, controls, non-ASCII, empty scheme
   head) classified as brokered HTTP and were interpreted
   instead of staying opaque; a target validator now mirrors
   the Uri subset, and the TLS record match is the exact
   5-byte header, not any longer prefix.  (2) The upgrade
   scans read non-ASCII header values as text where
   HeaderValue::to_str fails upstream: connection/upgrade
   values are now ignored when non-ASCII, a non-ASCII expected
   protocol propagates the to_str error, and a non-ASCII
   selected protocol compares as the empty string exactly as
   unwrap_or_default.  (3) The connector HostWithPort parse
   trimmed whitespace, let int_of_string read hex/signed/
   underscored ports, and admitted empty/bracketed-name/
   userinfo hosts as the trusted TCP next hop; it now admits
   decimal ports and admissible hosts only, bracketed hosts
   must be IPv6 literals.  Its peer self-tunnel check compared
   strings, so a v4-mapped target tunneled back into the v4
   proxy peer; both sides now compare to_canonical.
   (4) The request-policy tcp-upstream parse admitted empty
   hosts and out-of-u16 ports, and its CONNECT authority was
   the raw numeric spelling; the authority is now the
   canonical IP rendering, bracketed for v6.  (5) The remote
   broker cache key omitted the credential-broker destination
   context and keyed providers by name only (upstream-policy
   copy), and the standalone retained projection had no
   context field at all, so one command's broker and mappings
   were reused for another destination context or changed
   provider rules; both now carry context plus full rules,
   compared as maps.  Disabled masking also transported its
   provider list in remote_into_local_brokerage; it now
   carries none, as deserialize_normalized discards them.
   (6) The upstream-policy Linux certificate directories
   listed an extra ca-trust directory (and a duplicate) and
   missed /etc/security/certificates, widening the platform
   trust store beyond upstream; the table now matches
   native_certs.rs exactly.

   Upstream allowances kept exactly, never tightened: an
   unconfigured protocol stays opaque even when it looks like
   TLS or HTTP, a fragmented TLS record is not timed out once
   started, percent bytes in a request target are not
   validated, PRI * HTTP/2.0 classifies as HTTP, an empty
   expected upgrade token matches a non-ASCII selected
   protocol, private IPs may use the TCP upstream when
   proxy_private_ips_via_upstream is set, a disabled remote
   proxy may still carry MITM settings (only an external CA
   is refused while disabled), and macOS/Windows certificate
   arms keep their trust-settings/valid-uses filters.
   Registered subset: rama Uri/HeaderValue validity, socket
   peer addresses, resolver and certificate-store contents
   enter as host inputs.  ococ overlap registered only: ococ
   has no network-proxy tunnel code to reuse. *)

let platform_verified = false

module Up = Codex_proxy_upstream_policy
module Conn = Codex_proxy_upstream_connector_semantics
module Rp = Codex_network_proxy_request_policy
module Sa = Codex_standalone_proxy_config_semantics
module Sdp = Codex_seccomp_domain_policy
module Dm = Codex_domain_matcher

let starts_with ~prefix s =
  String.length s >= String.length prefix
  && String.sub s 0 (String.length prefix) = prefix

let ends_with ~suffix s =
  String.length s >= String.length suffix
  && String.sub s (String.length s - String.length suffix)
       (String.length suffix)
     = suffix

let contains_char s c = String.contains s c
let trim = String.trim
let lower = String.lowercase_ascii

let header_value_is_ascii value =
  let rec go i =
    i >= String.length value || (value.[i] < '\128' && go (i + 1))
  in
  go 0

(* ---- brokered_tunnel.rs peek_protocol (10) ---- *)

type brokered_protocols = { proto_tls : bool; proto_http : bool }

let brokered_protocols_default = { proto_tls = false; proto_http = false }
let prefix_timeout_ms = 250
let max_request_line = 8192

type tunnel_protocol = Tunnel_tls | Tunnel_http | Tunnel_opaque

(* The fragmented-record continuation pattern: [0x16],
   [0x16, 0x03] or [0x16, 0x03, 0x00..=0x04, ..] under 5. *)
let tls_continuation_needed prefix =
  let n = String.length prefix in
  n < 5 && n >= 1 && prefix.[0] = '\022'
  && (n = 1
      || (prefix.[1] = '\003'
          && (n = 2 || (prefix.[2] >= '\000' && prefix.[2] <= '\004'))))

let tls_record_complete prefix =
  String.length prefix = 5 && prefix.[0] = '\022'
  && prefix.[1] = '\003'
  && prefix.[2] >= '\000' && prefix.[2] <= '\004'

let http_method_token_valid = Up.http_method_token_valid
let uri_target_valid = Up.tunnel_uri_target_valid

(* One probe step over the accumulated prefix: a newline ends
   the request line, inadmissible bytes or the 8192 bound end
   the probe as opaque, otherwise more bytes are wanted. *)
type http_probe_step =
  | Probe_http
  | Probe_opaque
  | Probe_more

let http_probe_step prefix =
  match String.index_opt prefix '\n' with
  | Some newline ->
      let line = String.sub prefix 0 (newline + 1) in
      if not (ends_with ~suffix:"\r\n" line) then Probe_opaque
      else
        let line = String.sub line 0 (String.length line - 2) in
        (match String.split_on_char ' ' line with
         | [ method_name; target; version ] ->
             if
               http_method_token_valid method_name
               && uri_target_valid target
               && (version = "HTTP/1.0" || version = "HTTP/1.1"
                   || (method_name = "PRI" && target = "*"
                       && version = "HTTP/2.0"))
             then Probe_http
             else Probe_opaque
         | _ -> Probe_opaque)
  | None ->
      if
        String.length prefix >= max_request_line
        || not
             (let rec go i =
                i >= String.length prefix
                || (Up.tunnel_prefix_byte_admissible prefix.[i]
                    && go (i + 1))
              in
              go 0)
      then Probe_opaque
      else Probe_more

type first_read =
  | First_timeout
  | First_read of string
  | First_error of string

(* peek_protocol over injected reads.  The first read is
   capped at 5 bytes inside the 250ms timeout; a timeout
   leaves an empty prefix and therefore an opaque tunnel.
   Continuation chunks feed the TLS completion (untimed) or
   the HTTP probe (timed: [probe_timed_out] decides).  Every
   consumed byte is replayed for opaque forwarding. *)
let peek_protocol protocols ~first ~continuation ~probe_timed_out =
  match first with
  | First_error message -> Error ("read tunnel prefix: " ^ message)
  | First_timeout | First_read _ ->
      let prefix =
        match first with
        | First_read bytes ->
            String.sub bytes 0 (min 5 (String.length bytes))
        | _ -> ""
      in
      if
        String.length prefix > 0 && prefix.[0] = '\022'
        && protocols.proto_tls
      then
        let rec complete prefix = function
          | [] -> prefix
          | chunk :: rest ->
              if not (tls_continuation_needed prefix) then prefix
              else if chunk = "" then prefix (* read 0 breaks *)
              else
                let take =
                  min (5 - String.length prefix) (String.length chunk)
                in
                complete (prefix ^ String.sub chunk 0 take) rest
        in
        let prefix = complete prefix continuation in
        Ok
          ( (if tls_record_complete prefix then Tunnel_tls
             else Tunnel_opaque),
            prefix )
      else if protocols.proto_http && prefix <> "" then
        if probe_timed_out then Ok (Tunnel_opaque, prefix)
        else
          let rec probe prefix = function
            | [] ->
                ( (match http_probe_step prefix with
                   | Probe_http -> Tunnel_http
                   | Probe_opaque | Probe_more -> Tunnel_opaque),
                  prefix )
            | chunk :: rest -> (
                match http_probe_step prefix with
                | Probe_http -> (Tunnel_http, prefix)
                | Probe_opaque -> (Tunnel_opaque, prefix)
                | Probe_more ->
                    if chunk = "" then (Tunnel_opaque, prefix)
                    else
                      let room =
                        min 1024 (max_request_line - String.length prefix)
                      in
                      let take = min room (String.length chunk) in
                      probe (prefix ^ String.sub chunk 0 take) rest)
          in
          Ok (probe prefix continuation)
      else Ok (Tunnel_opaque, prefix)

(* ---- brokered_tunnel.rs forward_http_request (10) ---- *)

type headers = (string * string) list

let headers_get_all headers name =
  List.filter_map
    (fun (n, v) -> if lower n = lower name then Some v else None)
    headers

let headers_get headers name =
  match headers_get_all headers name with
  | value :: _ -> Some value
  | [] -> None

let connection_tokens value =
  if not (header_value_is_ascii value) then []
  else
    List.filter_map
      (fun token ->
        let token = trim token in
        if token = "" then None else Some token)
      (String.split_on_char ',' value)

(* The upgrade header is preserved only when a Connection
   value carries the upgrade token (ASCII case-insensitive). *)
let preserved_upgrade headers =
  match headers_get headers "upgrade" with
  | None -> None
  | Some upgrade ->
      if
        List.exists
          (fun value ->
            List.exists
              (fun token -> lower token = "upgrade")
              (connection_tokens value))
          (headers_get_all headers "connection")
      then Some upgrade
      else None

let upgrade_has_h2c upgrade =
  header_value_is_ascii upgrade
  && List.exists
       (fun protocol -> lower (trim protocol) = "h2c")
       (String.split_on_char ',' upgrade)

let h2c_settings headers upgrade =
  match upgrade with
  | Some value when upgrade_has_h2c value ->
      headers_get_all headers "http2-settings"
  | _ -> []

let header_name_valid name =
  name <> "" && Up.http_method_token_valid name

(* remove_hop_by_hop_request_headers: only the first
   Connection value's tokens are removed (removing the header
   drops every value), then the fixed denylist plus te. *)
let remove_hop_by_hop headers =
  let named =
    match headers_get headers "connection" with
    | Some value ->
        List.filter header_name_valid (connection_tokens value)
    | None -> []
  in
  let denylist =
    named
    @ [ "connection"; "keep-alive"; "proxy-connection";
        "proxy-authorization"; "trailer"; "transfer-encoding";
        "upgrade"; "te" ]
  in
  List.filter
    (fun (name, _) -> not (List.mem (lower name) (List.map lower denylist)))
    headers

(* Request transform: strip hop-by-hop, then reinsert the
   preserved upgrade, its h2c settings and the Connection
   value naming exactly what was reinserted. *)
let forward_request_headers headers =
  let upgrade = preserved_upgrade headers in
  let settings = h2c_settings headers upgrade in
  let stripped = remove_hop_by_hop headers in
  match upgrade with
  | None -> stripped
  | Some upgrade ->
      let connection =
        if settings = [] then "upgrade"
        else "upgrade, http2-settings"
      in
      stripped
      @ [ ("upgrade", upgrade) ]
      @ List.map (fun value -> ("http2-settings", value)) settings
      @ [ ("connection", connection) ]

(* The 101 arm: unsolicited, missing, mismatched and
   missing-endpoint upgrades are errors in that order; a
   non-101 response carries no upgrade at all. *)
let response_upgrade ~status ~expected ~selected ~downstream_present
    ~upstream_present =
  Up.tunnel_response_upgrade_admissible ~status ~expected ~selected
    ~downstream_present ~upstream_present

(* Response transform: hop-by-hop strip, proxy-authenticate
   always removed, the selected upgrade reinserted. *)
let forward_response_headers headers selected =
  let stripped =
    List.filter
      (fun (name, _) -> lower name <> "proxy-authenticate")
      (remove_hop_by_hop headers)
  in
  match selected with
  | None -> stripped
  | Some upgrade ->
      stripped @ [ ("upgrade", upgrade); ("connection", "upgrade") ]

(* ---- tcp_upstream.rs (10) ---- *)

let tcp_upstream_timeout_secs = 10
let tcp_upstream_proxy_of_string = Conn.tcp_upstream_proxy_of_string

type tcp_decision =
  | Tcp_connect of string (* authority *)
  | Tcp_refused of string

(* connect decision order: upstream allowed, self-tunnel by
   normalized host, numeric-IP gate, localhost/remote-DNS
   gate, then the CONNECT authority. *)
let tcp_upstream_decide ~allow_upstream_proxy ~proxy_host ~proxy_port
    ~target_host ~target_port ~resolved_target_blocked
    ~proxy_private_ips_via_upstream ~permits_remote_tcp_dns =
  match
    Rp.tcp_upstream_decide ~allow_upstream_proxy ~proxy_host ~proxy_port
      ~target_host ~target_port ~resolved_target_blocked
      ~proxy_private_ips_via_upstream ~permits_remote_tcp_dns
  with
  | Rp.Tcp_upstream_connect { authority } -> Tcp_connect authority
  | Rp.Tcp_upstream_error message -> Tcp_refused message

let tcp_connect_request authority = Rp.tcp_upstream_connect_request authority

(* Peer check after dial, before the status check: missing
   peer address and canonical self-tunnel are distinct. *)
let tcp_peer_check ~same_port ~target_ip ~peer_ip =
  if not same_port then Ok ()
  else
    match (target_ip, peer_ip) with
    | None, _ -> Ok ()
    | Some _, None -> Error Rp.tcp_upstream_missing_peer
    | Some target, Some peer ->
        let canonical = function
          | Sdp.Ipv6 [ 0; 0; 0; 0; 0; 0xFFFF; hi; lo ] ->
              Sdp.Ipv4 (hi lsr 8, hi land 0xFF, lo lsr 8, lo land 0xFF)
          | ip -> ip
        in
        if canonical target = canonical peer then
          Error "cannot tunnel back into the TCP upstream proxy"
        else Ok ()

let tcp_refused_status status =
  if status >= 200 && status < 300 then Ok ()
  else Error (Rp.tcp_upstream_refused (string_of_int status))

let tcp_unexpected_transport = Rp.tcp_upstream_unexpected_transport

(* ---- remote_config.rs (15) ---- *)

type remote_credential_masking =
  | Masking_disabled
  | Masking_built_in_only
  | Masking_with_configured_providers

let remote_credential_masking_default = Masking_disabled

let normalize_credential_masking = Up.normalize_credential_masking

let credential_masking_debug ~enabled ~provider_count =
  Up.credential_masking_debug ~enabled ~provider_count

(* Retained broker projection + cache, over the standalone
   production copy so the context field is exercised. *)
let retained_broker_config = Sa.retained_broker_config
let broker_if_enabled = Sa.broker_if_enabled
let remote_broker_cache_new = Sa.remote_broker_cache_new

let remote_output_policy_new = Sa.remote_output_policy_new
let remote_output_accepts = Sa.remote_output_accepts

let remote_launch_new = Sa.remote_launch_new
let remote_launch_with_audit_metadata = Sa.with_audit_metadata
let remote_launch_for_execution = Sa.for_execution
let remote_from_effective_config = Sa.from_effective_config
let remote_enable_credential_masking = Sa.enable_credential_masking
let remote_credential_masking_enabled = Sa.credential_masking_enabled
let remote_into_network_proxy_config = Sa.into_network_proxy_config

(* ---- native_certs.rs (7) ---- *)

type cert_platform = Up.cert_platform

let platform_certificate_files = Up.platform_certificate_files
let platform_certificate_dirs = Up.platform_certificate_dirs
let cert_usable_for_rustls = Up.cert_usable_for_rustls
let dedupe_certs = Up.dedupe_certs
let first_existing_path = Up.first_existing_path

type certificate_result = { certs : string list; errors : string list }

let extend_certificate_result result extra =
  { certs = result.certs @ extra.certs;
    errors = result.errors @ extra.errors }

(* Unix non-macOS arm: platform file first, then each
   existing dir, then sort+dedup; SSL_CERT_FILE/DIR are never
   consulted.  Other platforms fall back to load_native_certs
   (injected), macOS/Windows arms are decision tables below. *)
let load_platform_native_certs_unix ~load_from_paths ~exists =
  let result =
    load_from_paths
      (first_existing_path (platform_certificate_files Up.Cert_linux)
         ~exists)
      None
  in
  let result =
    List.fold_left
      (fun result dir ->
        extend_certificate_result result (load_from_paths None (Some dir)))
      result
      (List.filter exists (platform_certificate_dirs Up.Cert_linux))
  in
  { result with certs = dedupe_certs result.certs }

let macos_trust_domains = Up.macos_trust_domains
let macos_trust_error_context = Up.macos_trust_error_context

(* macOS: first domain wins per DER (User, Admin, System);
   only TrustRoot/TrustAsRoot enter the bundle, a missing
   trust setting defaults to TrustRoot. *)
let macos_trusted_certs entries =
  let rec insert acc = function
    | [] -> acc
    | (der, trust) :: rest ->
        if List.mem_assoc der acc then insert acc rest
        else insert (acc @ [ (der, trust) ]) rest
  in
  List.filter_map
    (fun (der, trust) ->
      match trust with
      | `Trust_root | `Trust_as_root | `Unspecified -> Some der
      | `Deny | `Other -> None)
    (insert [] entries)

(* Windows: usable valid-uses and time-valid, both inspected;
   an inspection error skips the certificate with a recorded
   error, never admits it. *)
let windows_cert_admissible ~valid_uses ~time_valid =
  match (valid_uses, time_valid) with
  | Error context, _ -> Error context
  | _, Error context -> Error context
  | Ok uses, Ok valid -> Ok (cert_usable_for_rustls uses && valid)

(* ---- registry + probes ---- *)

let deepened =
  [ "brokered_tunnel.rs BrokeredProtocols::default";
    "brokered_tunnel.rs PREFIX_TIMEOUT";
    "brokered_tunnel.rs MAX_REQUEST_LINE";
    "brokered_tunnel.rs peek_protocol first read";
    "brokered_tunnel.rs peek_protocol tls gate";
    "brokered_tunnel.rs peek_protocol tls continuation";
    "brokered_tunnel.rs peek_protocol tls match";
    "brokered_tunnel.rs peek_protocol http probe";
    "brokered_tunnel.rs peek_protocol request line";
    "brokered_tunnel.rs peek_protocol replay";
    "brokered_tunnel.rs forward_http_request upgrade extract";
    "brokered_tunnel.rs forward_http_request connection token";
    "brokered_tunnel.rs forward_http_request h2c detect";
    "brokered_tunnel.rs forward_http_request h2c settings";
    "brokered_tunnel.rs forward_http_request hop-by-hop strip";
    "brokered_tunnel.rs forward_http_request reinsert";
    "brokered_tunnel.rs forward_http_request 101 expected";
    "brokered_tunnel.rs forward_http_request 101 selected";
    "brokered_tunnel.rs forward_http_request upgrade mismatch";
    "brokered_tunnel.rs forward_http_request response strip";
    "tcp_upstream.rs TcpUpstreamProxy::from_str";
    "tcp_upstream.rs port nonzero ensure";
    "tcp_upstream.rs connect allow gate";
    "tcp_upstream.rs connect self-tunnel host";
    "tcp_upstream.rs connect numeric ip gate";
    "tcp_upstream.rs connect localhost remote-dns gate";
    "tcp_upstream.rs connect request shape";
    "tcp_upstream.rs connect peer check";
    "tcp_upstream.rs connect refused status";
    "tcp_upstream.rs connect timeout transport";
    "remote_config.rs broker_if_enabled disabled";
    "remote_config.rs broker_if_enabled retained projection";
    "remote_config.rs broker_if_enabled cache hit";
    "remote_config.rs broker_if_enabled cache insert";
    "remote_config.rs RemoteOutputPolicy::new";
    "remote_config.rs RemoteOutputPolicy::accepts";
    "remote_config.rs CredentialMaskingConfig::deserialize_normalized";
    "remote_config.rs CredentialMaskingConfig Debug";
    "remote_config.rs RemoteNetworkProxyLaunchConfig::new";
    "remote_config.rs with_audit_metadata";
    "remote_config.rs for_execution";
    "remote_config.rs from_effective_config";
    "remote_config.rs enable_credential_masking";
    "remote_config.rs credential_masking_enabled";
    "remote_config.rs into_network_proxy_config";
    "native_certs.rs load_platform_native_certs unix";
    "native_certs.rs extend_certificate_result";
    "native_certs.rs dedupe_certs";
    "native_certs.rs platform_cert_file";
    "native_certs.rs platform_cert_dirs";
    "native_certs.rs load_platform_native_certs macos";
    "native_certs.rs load_platform_native_certs windows" ]

let deepened_count = List.length deepened

type probe = { probe_name : string; probe_passed : bool }

let both = { proto_tls = true; proto_http = true }
let tls_only = { proto_tls = true; proto_http = false }
let http_only = { proto_tls = false; proto_http = true }

let peek protocols first continuation =
  peek_protocol protocols ~first ~continuation ~probe_timed_out:false

let negative_probes =
  let p name probe_passed = { probe_name = name; probe_passed } in
  [ p "unconfigured protocols stay opaque for tls and http bytes"
      (peek brokered_protocols_default
         (First_read "\022\003\003\000\000") []
       = Ok (Tunnel_opaque, "\022\003\003\000\000")
       && peek brokered_protocols_default
            (First_read "GET / HTTP/1.1\r\n") []
          = Ok (Tunnel_opaque, "GET /"));
    p "first read timeout is opaque with empty replay"
      (peek both First_timeout [] = Ok (Tunnel_opaque, ""));
    p "first read error carries tunnel prefix context"
      (peek both (First_error "reset") []
       = Error "read tunnel prefix: reset");
    p "tls record header classifies tls, replay exact"
      (peek tls_only (First_read "\022\003\004\001\002extra") []
       = Ok (Tunnel_tls, "\022\003\004\001\002"));
    p "fragmented tls record completes untimed"
      (peek tls_only (First_read "\022") [ "\003"; "\003\000\000" ]
       = Ok (Tunnel_tls, "\022\003\003\000\000"));
    p "tls version byte beyond 0x04 stays opaque"
      (peek tls_only (First_read "\022\003\005\000\000") []
       = Ok (Tunnel_opaque, "\022\003\005\000\000")
       && not (Up.tls_record_prefix_complete "\022\003\003\000\000x"));
    p "tls eof mid-record stays opaque with partial replay"
      (peek tls_only (First_read "\022\003") [ "" ]
       = Ok (Tunnel_opaque, "\022\003"));
    p "http request line classifies http across chunks"
      (match peek http_only (First_read "GET ") [ "/x HTTP/1.1\r\n" ] with
       | Ok (Tunnel_http, _) -> true
       | _ -> false);
    p "http probe timeout stays opaque"
      (peek_protocol http_only ~first:(First_read "GET ")
         ~continuation:[ "/x HTTP/1.1\r\n" ] ~probe_timed_out:true
       = Ok (Tunnel_opaque, "GET "));
    p "junk uri target never classifies http"
      (Up.classify_tunnel_prefix
         { Up.brokered_tls = false; brokered_http = true }
         "GET /x|y HTTP/1.1\r\n"
       = Up.Tunnel_opaque
       && not (uri_target_valid "http://a b")
       && not (uri_target_valid "/x#frag")
       && not (uri_target_valid ":443")
       && uri_target_valid "127.0.0.1:443"
       && uri_target_valid "[::1]:443"
       && uri_target_valid "/x%zz");
    p "pri preface classifies http, wrong target opaque"
      (http_probe_step "PRI * HTTP/2.0\r\n" = Probe_http
       && http_probe_step "PRI / HTTP/2.0\r\n" = Probe_opaque
       && http_probe_step "GET / HTTP/2.0\r\n" = Probe_opaque);
    p "lf-only request line stays opaque"
      (http_probe_step "GET / HTTP/1.1\n" = Probe_opaque
       && http_probe_step "GET  / HTTP/1.1\r\n" = Probe_opaque);
    p "inadmissible prefix byte ends http probe"
      (http_probe_step "GET /\001" = Probe_opaque
       && http_probe_step "GET /" = Probe_more);
    p "upgrade preserved only with connection token"
      (preserved_upgrade
         [ ("upgrade", "websocket"); ("connection", "keep-alive") ]
       = None
       && preserved_upgrade
            [ ("upgrade", "websocket");
              ("connection", "keep-alive, Upgrade") ]
          = Some "websocket");
    p "non-ascii connection value grants no upgrade"
      (preserved_upgrade
         [ ("upgrade", "websocket"); ("connection", "upgrad\233") ]
       = None
       && not (Up.connection_header_has_upgrade [ "upgrad\233" ])
       && not (Up.upgrade_header_has_h2c "h2\233"));
    p "h2c settings collected only for h2c upgrade"
      (h2c_settings
         [ ("http2-settings", "a"); ("http2-settings", "b") ]
         (Some "h2c")
       = [ "a"; "b" ]
       && h2c_settings [ ("http2-settings", "a") ] (Some "websocket")
          = []);
    p "hop-by-hop strip removes named and fixed headers"
      (remove_hop_by_hop
         [ ("connection", "x-hop"); ("x-hop", "1"); ("te", "trailers");
           ("proxy-authorization", "Basic x"); ("host", "h") ]
       = [ ("host", "h") ]);
    p "second connection value tokens are not stripped"
      (remove_hop_by_hop
         [ ("connection", "x-a"); ("connection", "x-b");
           ("x-a", "1"); ("x-b", "2") ]
       = [ ("x-b", "2") ]);
    p "forward request reinserts upgrade and settings"
      (forward_request_headers
         [ ("host", "h"); ("upgrade", "h2c");
           ("connection", "upgrade, http2-settings");
           ("http2-settings", "s1") ]
       = [ ("host", "h"); ("upgrade", "h2c");
           ("http2-settings", "s1");
           ("connection", "upgrade, http2-settings") ]);
    p "unsolicited 101 upgrade refused"
      (response_upgrade ~status:101 ~expected:None
         ~selected:(Some "websocket") ~downstream_present:true
         ~upstream_present:true
       = Error "unsolicited HTTP tunnel upgrade");
    p "missing selected protocol refused"
      (response_upgrade ~status:101 ~expected:(Some "websocket")
         ~selected:None ~downstream_present:true
         ~upstream_present:true
       = Error "missing HTTP upgrade protocol");
    p "upgrade protocol mismatch refused case-insensitively"
      (response_upgrade ~status:101 ~expected:(Some "websocket")
         ~selected:(Some "h2c") ~downstream_present:true
         ~upstream_present:true
       = Error "HTTP tunnel upgrade protocol mismatch"
       && response_upgrade ~status:101 ~expected:(Some "WebSocket")
            ~selected:(Some "websocket") ~downstream_present:true
            ~upstream_present:true
          = Ok (Some "websocket"));
    p "non-ascii expected propagates, selected compares empty"
      (response_upgrade ~status:101 ~expected:(Some "websock\233t")
         ~selected:(Some "websocket") ~downstream_present:true
         ~upstream_present:true
       = Error "failed to convert header to a str"
       && response_upgrade ~status:101 ~expected:(Some "h2c,")
            ~selected:(Some "\233") ~downstream_present:true
            ~upstream_present:true
          = Ok (Some "\233"));
    p "missing upgrade endpoints refused in order"
      (response_upgrade ~status:101 ~expected:(Some "websocket")
         ~selected:(Some "websocket") ~downstream_present:false
         ~upstream_present:false
       = Error "missing downstream HTTP upgrade"
       && response_upgrade ~status:101 ~expected:(Some "websocket")
            ~selected:(Some "websocket") ~downstream_present:true
            ~upstream_present:false
          = Error "missing upstream HTTP upgrade"
       && response_upgrade ~status:200 ~expected:None ~selected:None
            ~downstream_present:false ~upstream_present:false
          = Ok None);
    p "response strip drops proxy-authenticate always"
      (forward_response_headers
         [ ("proxy-authenticate", "Basic"); ("host", "h") ] None
       = [ ("host", "h") ]);
    p "tcp upstream parse rejects junk ports and hosts"
      ((match tcp_upstream_proxy_of_string "proxy.test:0x50" with
       | Error _ -> true
       | Ok _ -> false)
      && (match tcp_upstream_proxy_of_string " proxy.test:3128" with
          | Error _ -> true
          | Ok _ -> false)
      && (match tcp_upstream_proxy_of_string "user@proxy.test:3128" with
          | Error _ -> true
          | Ok _ -> false)
      && (match tcp_upstream_proxy_of_string "[]:3128" with
          | Error _ -> true
          | Ok _ -> false)
      && (match tcp_upstream_proxy_of_string "[proxy.test]:3128" with
          | Error _ -> true
          | Ok _ -> false)
      && (match tcp_upstream_proxy_of_string "[::1]:3128" with
          | Ok _ -> true
          | Error _ -> false));
    p "tcp upstream zero port wording verbatim"
      (tcp_upstream_proxy_of_string "proxy.test:0"
       = Error "TCP upstream proxy port must be nonzero"
       && Rp.parse_tcp_upstream_proxy ~host:"" ~port:3128
          = Error "invalid host with port"
       && Rp.parse_tcp_upstream_proxy ~host:"h" ~port:70000
          = Error "invalid port");
    p "tcp upstream disabled by policy refused first"
      (tcp_upstream_decide ~allow_upstream_proxy:false
         ~proxy_host:"proxy.test" ~proxy_port:3128
         ~target_host:"proxy.test" ~target_port:3128
         ~resolved_target_blocked:false
         ~proxy_private_ips_via_upstream:false
         ~permits_remote_tcp_dns:true
       = Tcp_refused "upstream proxies are disabled by network policy");
    p "tcp self-tunnel by normalized host refused"
      (tcp_upstream_decide ~allow_upstream_proxy:true
         ~proxy_host:"Proxy.Test." ~proxy_port:3128
         ~target_host:"proxy.test" ~target_port:3128
         ~resolved_target_blocked:false
         ~proxy_private_ips_via_upstream:false
         ~permits_remote_tcp_dns:true
       = Tcp_refused "cannot tunnel back into the TCP upstream proxy");
    p "tcp numeric non-public refused, private-via-upstream kept"
      (tcp_upstream_decide ~allow_upstream_proxy:true
         ~proxy_host:"proxy.test" ~proxy_port:3128
         ~target_host:"127.0.0.1" ~target_port:443
         ~resolved_target_blocked:false
         ~proxy_private_ips_via_upstream:true
         ~permits_remote_tcp_dns:true
       = Tcp_refused "IP destination cannot use the TCP upstream proxy"
       && tcp_upstream_decide ~allow_upstream_proxy:true
            ~proxy_host:"proxy.test" ~proxy_port:3128
            ~target_host:"10.0.0.1" ~target_port:443
            ~resolved_target_blocked:false
            ~proxy_private_ips_via_upstream:true
            ~permits_remote_tcp_dns:true
          = Tcp_connect "10.0.0.1:443");
    p "tcp authority is canonical ip rendering"
      (tcp_upstream_decide ~allow_upstream_proxy:true
         ~proxy_host:"proxy.test" ~proxy_port:3128
         ~target_host:"0x08080808" ~target_port:443
         ~resolved_target_blocked:false
         ~proxy_private_ips_via_upstream:false
         ~permits_remote_tcp_dns:true
       = Tcp_connect "8.8.8.8:443");
    p "tcp localhost and remote-dns gates refused"
      (tcp_upstream_decide ~allow_upstream_proxy:true
         ~proxy_host:"proxy.test" ~proxy_port:3128
         ~target_host:"svc.localhost" ~target_port:443
         ~resolved_target_blocked:false
         ~proxy_private_ips_via_upstream:false
         ~permits_remote_tcp_dns:true
       = Tcp_refused "destination requires local address enforcement"
       && tcp_upstream_decide ~allow_upstream_proxy:true
            ~proxy_host:"proxy.test" ~proxy_port:3128
            ~target_host:"example.com" ~target_port:443
            ~resolved_target_blocked:false
            ~proxy_private_ips_via_upstream:false
            ~permits_remote_tcp_dns:false
          = Tcp_refused "destination requires local address enforcement");
    p "tcp peer canonical self-tunnel refused"
      (tcp_peer_check ~same_port:true
         ~target_ip:
           (Some (Sdp.Ipv6 [ 0; 0; 0; 0; 0; 0xFFFF; 0x7F00; 1 ]))
         ~peer_ip:(Some (Sdp.Ipv4 (127, 0, 0, 1)))
       = Error "cannot tunnel back into the TCP upstream proxy"
       && tcp_peer_check ~same_port:true
            ~target_ip:(Some (Sdp.Ipv4 (8, 8, 8, 8))) ~peer_ip:None
          = Error "missing TCP upstream peer address"
       && tcp_peer_check ~same_port:false
            ~target_ip:(Some (Sdp.Ipv4 (127, 0, 0, 1))) ~peer_ip:None
          = Ok ());
    p "tcp refused status and transport wording"
      (tcp_refused_status 403
       = Error "TCP upstream refused CONNECT (403)"
       && tcp_refused_status 204 = Ok ()
       && tcp_unexpected_transport
          = "unexpected transport for HTTP CONNECT"
       && tcp_upstream_timeout_secs = 10);
    p "broker cache disabled never touches cache"
      (let cache = remote_broker_cache_new () in
       broker_if_enabled ~create_broker:(fun _ -> 1)
         ~configure_broker:(fun _ _ -> ()) cache None None
         Sa.default_network_proxy_config
       = None
       && cache.Sa.cache_brokers = []);
    p "broker cache separates destination contexts"
      (let cache = remote_broker_cache_new () in
       let next = ref 0 in
       let create _ = incr next; !next in
       let config context =
         { Sa.default_network_proxy_config with
           Sa.cfg_credential_broker = true;
           cfg_credential_broker_context = context }
       in
       let a =
         broker_if_enabled ~create_broker:create
           ~configure_broker:(fun _ _ -> ()) cache (Some "env")
           (Some "conv") (config [ ("dest", "a.example") ])
       in
       let b =
         broker_if_enabled ~create_broker:create
           ~configure_broker:(fun _ _ -> ()) cache (Some "env")
           (Some "conv") (config [ ("dest", "b.example") ])
       in
       let a2 =
         broker_if_enabled ~create_broker:create
           ~configure_broker:(fun _ _ -> ()) cache (Some "env")
           (Some "conv")
           (config [ ("x", "1"); ("dest", "a.example"); ("x", "1") ])
       in
       a = Some 1 && b = Some 2 && a2 = Some 3);
    p "broker cache key separates provider rules and context"
      (let key providers context =
         { Up.cache_environment_id = None;
           cache_conversation_id = None;
           cache_credential_broker = true;
           cache_allow_local_binding = false;
           cache_openai_host = None;
           cache_context = context;
           cache_providers = providers }
       in
       Up.remote_broker_cache_lookup
         [ key [ ("gh", "host=a.example") ] [ ("dest", "a") ] ]
         ~credential_broker_enabled:true
         (key [ ("gh", "host=b.example") ] [ ("dest", "a") ])
       = None
       && Up.remote_broker_cache_lookup
            [ key [ ("gh", "host=a.example") ] [ ("dest", "a") ] ]
            ~credential_broker_enabled:true
            (key [ ("gh", "host=a.example") ] [ ("dest", "b") ])
          = None
       && Up.remote_broker_cache_lookup
            [ key [ ("gh", "r"); ("oa", "s") ] [] ]
            ~credential_broker_enabled:true
            (key [ ("oa", "s"); ("gh", "r") ] [])
          = Some 0);
    p "retained projection drops non-broker settings"
      (let retained =
         retained_broker_config
           { Sa.default_network_proxy_config with
             Sa.cfg_enabled = true; cfg_credential_broker = true;
             cfg_allow_upstream_proxy = false }
       in
       not retained.Sa.cfg_enabled
       && retained.Sa.cfg_allow_upstream_proxy
       && retained.Sa.cfg_credential_broker);
    p "output policy revision captured at construction"
      (let revision = ref 7L in
       let policy =
         remote_output_policy_new
           ~config_revision:(fun _ -> !revision) "controller"
       in
       revision := 9L;
       remote_output_accepts
         ~accepts_executor_output:(fun _ _ rev -> rev = 7L)
         policy "text");
    p "masking off discards transported providers"
      (normalize_credential_masking ~enabled:false
         ~providers:[ "gh" ]
       = (false, [])
       && Up.remote_into_local_brokerage
            { Up.remote_enabled = true; remote_masking_enabled = false;
              remote_masking_providers = [ "gh" ];
              remote_enable_socks5 = true; remote_transparent_tcp = false;
              remote_enable_socks5_udp = true;
              remote_allow_upstream_proxy = true;
              remote_dangerously_allow_all_unix_sockets = false;
              remote_mode = Up.Network_full; remote_review_domains = [];
              remote_allow_local_binding = false }
          = (false, []));
    p "masking debug counts providers only"
      (credential_masking_debug ~enabled:true ~provider_count:2
       = "CredentialMaskingConfig { enabled: true, \
          credential_provider_count: 2 }"
       && credential_masking_debug ~enabled:false ~provider_count:(-1)
          = "CredentialMaskingConfig { enabled: false, \
             credential_provider_count: 0 }");
    p "remote launch defaults and execution scoping"
      (let remote =
         match
           remote_from_effective_config
             { Sa.default_network_proxy_config with
               Sa.cfg_enabled = true }
         with
         | Ok remote -> remote
         | Error _ -> assert false
       in
       let launch = remote_launch_new remote in
       launch.Sa.launch_environment_id = None
       && launch.Sa.launch_policy_decision_timeout_ms = None
       && (remote_launch_for_execution launch "env" "exec")
            .Sa.launch_execution_id
          = Some "exec"
       && not (remote_credential_masking_enabled remote));
    p "remote effective config refuses mitm and external ca"
      ((match
         remote_from_effective_config
           { Sa.default_network_proxy_config with
             Sa.cfg_enabled = true; cfg_mitm = true }
       with
       | Error message ->
           message
           = "remote exec-server network proxy does not support \
              MITM, external CAs, credential injection, or MITM hooks"
       | Ok _ -> false)
      && (match
            remote_from_effective_config
              { Sa.default_network_proxy_config with
                Sa.cfg_enabled = false; cfg_mitm = true }
          with
          | Ok _ -> true (* disabled allowance kept *)
          | Error _ -> false));
    p "remote masking re-enables broker on executor"
      (let remote =
         match
           remote_from_effective_config
             { Sa.default_network_proxy_config with
               Sa.cfg_enabled = true }
         with
         | Ok remote -> remote
         | Error _ -> assert false
       in
       let masked = remote_enable_credential_masking remote [] in
       remote_credential_masking_enabled masked
       && (remote_into_network_proxy_config masked)
            .Sa.cfg_credential_broker
       && not
            (remote_into_network_proxy_config remote)
              .Sa.cfg_credential_broker);
    p "linux cert dirs match native_certs table"
      (platform_certificate_dirs Up.Cert_linux
       = [ "/etc/ssl/certs"; "/etc/pki/tls/certs";
           "/etc/security/certificates" ]
       && List.length (platform_certificate_files Up.Cert_linux) = 8);
    p "unix cert load file then dirs then dedupe"
      (let calls = ref [] in
       let load file dir =
         calls := (file, dir) :: !calls;
         { certs = [ "b"; "a"; "b" ]; errors = [ "e" ] }
       in
       let result =
         load_platform_native_certs_unix ~load_from_paths:load
           ~exists:(fun path -> path = "/etc/ssl/cert.pem"
                                 || path = "/etc/ssl/certs")
       in
       result.certs = [ "a"; "b" ]
       && List.length result.errors = 2
       && List.rev !calls
          = [ (Some "/etc/ssl/cert.pem", None);
              (None, Some "/etc/ssl/certs") ]);
    p "dedupe sorts and drops duplicate der"
      (dedupe_certs [ "c"; "a"; "c"; "b"; "a" ] = [ "a"; "b"; "c" ]
       && extend_certificate_result
            { certs = [ "a" ]; errors = [] }
            { certs = [ "b" ]; errors = [ "x" ] }
          = { certs = [ "a"; "b" ]; errors = [ "x" ] });
    p "macos first domain wins, deny excluded"
      (macos_trusted_certs
         [ ("der1", `Deny); ("der1", `Trust_root);
           ("der2", `Unspecified); ("der3", `Other) ]
       = [ "der2" ]
       && macos_trust_error_context "admin"
          = "failed to load admin trust settings");
    p "windows cert needs server-auth use and time validity"
      (windows_cert_admissible
         ~valid_uses:(Ok (Up.Cert_oid_uses [ "1.3.6.1.5.5.7.3.1" ]))
         ~time_valid:(Ok true)
       = Ok true
       && windows_cert_admissible
            ~valid_uses:(Ok (Up.Cert_oid_uses [ "1.3.6.1.5.5.7.3.2" ]))
            ~time_valid:(Ok true)
          = Ok false
       && windows_cert_admissible ~valid_uses:(Ok Up.Cert_all_uses)
            ~time_valid:(Ok false)
          = Ok false
       && windows_cert_admissible
            ~valid_uses:
              (Error "failed to inspect certificate valid uses")
            ~time_valid:(Ok true)
          = Error "failed to inspect certificate valid uses");
    p "tcp connect request shape carries no credential"
      (tcp_connect_request "example.com:443"
       = [ ("method", "CONNECT"); ("version", "HTTP/1.1");
           ("uri", "example.com:443"); ("host", "example.com:443");
           ("proxy_protocol", "HTTP"); ("proxy_credential", "") ]);
    p "platform cert file is first existing only"
      (first_existing_path [ "/a"; "/b"; "/c" ]
         ~exists:(fun path -> path <> "/a")
       = Some "/b"
       && first_existing_path [ "/a" ] ~exists:(fun _ -> false)
          = None);
    p "remote masking default disabled, audit metadata carried"
      (remote_credential_masking_default = Masking_disabled
       && (let remote =
             match
               remote_from_effective_config
                 Sa.default_network_proxy_config
             with
             | Ok remote -> remote
             | Error _ -> assert false
           in
           let audit =
             { Sa.default_audit_metadata with
               Sa.audit_conversation_id = Some "conv" }
           in
           (remote_launch_with_audit_metadata
              (remote_launch_new remote) audit)
             .Sa.launch_audit_metadata
           = audit)) ]

let negative_probes_pass =
  List.for_all (fun probe -> probe.probe_passed) negative_probes
