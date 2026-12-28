(* Proxy upstream selection, policy constraints, remote launch
   config, brokered tunnel classification, MITM hook matching
   and platform ingress attribution policy (sandbox side).
   Transcription only: no socket, DNS, TLS, listener or platform
   API runs here. 12h hard rule to 2026-12-24 07:36 CST.

   Upstream files (codex 52baeae) no earlier sandbox module
   named: network-proxy/src/upstream.rs (383), state.rs (452),
   remote_config.rs (289), native_certs.rs (260),
   brokered_tunnel.rs (217), mitm_hook.rs (1581, config /
   matcher / evaluation surfaces; secret resolution and SigV4
   signing stay with the network-proxy track OCCX-054/067),
   windows_tcp_attribution.rs (309, pure table decisions),
   windows_proxy_ingress.rs (368, route registry decisions),
   config/standalone.rs (245),
   connection_lifecycle/scope.rs (35) + listeners.rs (47),
   guardian-context/src/history.rs (490, registered goldens),
   plus the test suites registered as goldens below.
   Seatbelt/windows/MXC arms are P2 parameter semantics only
   (OCCX-057/058).

   Reuse (copy-style): normalize_host from Codex_domain_matcher,
   is_non_public_ip / is_private_network_ip shape from
   Codex_seccomp_domain_policy, sha256_hex from
   Codex_linux_helper_mounts, credential provider tables from
   Codex_credential_broker_policy. ococ checked: no upstream
   proxy / MITM-hook equivalent. Verbatim-copy registration:
   env key spellings, error wordings, certificate path tables
   and bounds below are copied 1:1 from upstream. *)

(* ---- 0. shared helpers ---- *)

let starts_with ~prefix s =
  String.length s >= String.length prefix
  && String.sub s 0 (String.length prefix) = prefix

let ends_with ~suffix s =
  String.length s >= String.length suffix
  && String.sub s (String.length s - String.length suffix)
       (String.length suffix)
     = suffix

let contains_char s c =
  let rec go i = i < String.length s && (s.[i] = c || go (i + 1)) in
  go 0

let trim s =
  let n = String.length s in
  let rec lo i =
    if i < n && (s.[i] = ' ' || s.[i] = '\t' || s.[i] = '\n'
                 || s.[i] = '\r')
    then lo (i + 1) else i
  in
  let rec hi i =
    if i > 0 && (s.[i - 1] = ' ' || s.[i - 1] = '\t'
                 || s.[i - 1] = '\n' || s.[i - 1] = '\r')
    then hi (i - 1) else i
  in
  let a = lo 0 and b = hi n in
  if b <= a then "" else String.sub s a (b - a)

let lower = String.lowercase_ascii

let split_once s sep =
  let n = String.length s and m = String.length sep in
  let rec go i =
    if i + m > n then None
    else if String.sub s i m = sep then
      Some (String.sub s 0 i, String.sub s (i + m) (n - i - m))
    else go (i + 1)
  in
  if m = 0 then None else go 0

(* ---- 1. upstream.rs proxy selection ---- *)

let tool_call_header = "x-openai-internal-tool-call-id"
let tool_call_attribution_proxy_env = "CODEX_TOOL_CALL_ATTRIBUTION_PROXY"

type proxy_address = {
  proxy_protocol : string option;
  proxy_host : string;
  proxy_port : int option;
}

(* ProxyAddress::try_from surface: optional scheme, host, port;
   only http (or absent) protocol is accepted by read_proxy_env. *)
let parse_proxy_address value =
  let value = trim value in
  if value = "" then None
  else
    let protocol, authority =
      match split_once value "://" with
      | Some (scheme, rest) -> (Some (lower scheme), rest)
      | None -> (None, value)
    in
    let authority =
      match String.index_opt authority '/' with
      | Some i -> String.sub authority 0 i
      | None -> authority
    in
    let authority =
      match String.rindex_opt authority '@' with
      | Some i ->
          String.sub authority (i + 1) (String.length authority - i - 1)
      | None -> authority
    in
    if authority = "" || contains_char authority ' ' then None
    else
      let host, port =
        if starts_with ~prefix:"[" authority then
          match String.index_opt authority ']' with
          | Some j ->
              let rest =
                String.sub authority (j + 1)
                  (String.length authority - j - 1)
              in
              if rest = "" then (String.sub authority 0 (j + 1), None)
              else if starts_with ~prefix:":" rest then
                ( String.sub authority 0 (j + 1),
                  int_of_string_opt
                    (String.sub rest 1 (String.length rest - 1)) )
              else (authority, None)
          | None -> (authority, None)
        else
          match split_once authority ":" with
          | Some (h, p) -> (h, int_of_string_opt p)
          | None -> (authority, None)
      in
      if host = "" then None
      else Some { proxy_protocol = protocol; proxy_host = host;
                  proxy_port = port }

let proxy_protocol_is_http proxy =
  match proxy.proxy_protocol with
  | None -> true
  | Some protocol -> protocol = "http"

(* read_proxy_env: first key with a non-empty, parseable,
   http-protocol value wins; invalid entries are skipped. *)
let read_proxy_env env keys =
  let rec go = function
    | [] -> None
    | key :: rest ->
        (match List.assoc_opt key env with
         | None -> go rest
         | Some value ->
             let value = trim value in
             if value = "" then go rest
             else
               (match parse_proxy_address value with
                | Some proxy when proxy_protocol_is_http proxy ->
                    Some proxy
                | _ -> go rest))
  in
  go keys

type upstream_proxy_config = {
  upstream_http : proxy_address option;
  upstream_https : proxy_address option;
  upstream_all : proxy_address option;
  proxy_private_ips_via_upstream : bool;
  attribution_endpoint : proxy_address option;
  attribution_call_id : string option;
}

let upstream_proxy_config_of_env env
    ~proxy_private_ips_via_upstream ~tool_call_id =
  let attribution_endpoint, attribution_call_id =
    match tool_call_id with
    | None -> (None, None)
    | Some call_id ->
        (match
           read_proxy_env env [ tool_call_attribution_proxy_env ]
         with
         | Some endpoint -> (Some endpoint, Some call_id)
         | None -> (None, None))
  in
  {
    upstream_http = read_proxy_env env [ "HTTP_PROXY"; "http_proxy" ];
    upstream_https =
      read_proxy_env env [ "HTTPS_PROXY"; "https_proxy" ];
    upstream_all = read_proxy_env env [ "ALL_PROXY"; "all_proxy" ];
    proxy_private_ips_via_upstream;
    attribution_endpoint;
    attribution_call_id;
  }

let first_some options =
  List.fold_left
    (fun acc option ->
      match acc with Some _ -> acc | None -> option)
    None options

(* proxy_for_protocol: secure prefers https, then http, then
   all; plain prefers http, then all (never https). *)
let proxy_for_protocol config ~is_secure =
  if is_secure then
    first_some
      [ config.upstream_https; config.upstream_http;
        config.upstream_all ]
  else first_some [ config.upstream_http; config.upstream_all ]

(* proxy_for_target: non-public targets bypass the upstream
   unless private-IP proxying is explicitly enabled. *)
let proxy_for_target config ~target_is_non_public
    ~target_is_private_ip ~is_secure =
  let proxy_private_ip =
    config.proxy_private_ips_via_upstream && target_is_private_ip
  in
  if target_is_non_public && not proxy_private_ip then None
  else proxy_for_protocol config ~is_secure

(* ToolCallAttribution::call_id_for: address and protocol must
   both match, absent protocol meaning http. *)
let attribution_call_id_for config proxy =
  match (config.attribution_endpoint, config.attribution_call_id) with
  | Some endpoint, Some call_id ->
      let protocol_of proxy =
        match proxy.proxy_protocol with
        | Some protocol -> protocol
        | None -> "http"
      in
      if
        endpoint.proxy_host = proxy.proxy_host
        && endpoint.proxy_port = proxy.proxy_port
        && protocol_of endpoint = protocol_of proxy
      then Some call_id
      else None
  | _ -> None

let proxy_for_connect config ~target_is_non_public
    ~target_is_private_ip =
  let proxy =
    proxy_for_target config ~target_is_non_public
      ~target_is_private_ip ~is_secure:true
  in
  let call_id =
    match proxy with
    | Some proxy -> attribution_call_id_for config proxy
    | None -> None
  in
  (proxy, call_id)

(* ---- 2. state.rs constraints ---- *)

type network_mode = Network_limited | Network_full

let network_mode_rank = function
  | Network_limited -> 0
  | Network_full -> 1

let network_mode_name = function
  | Network_limited -> "Limited"
  | Network_full -> "Full"

type constraint_error = {
  constraint_field : string;
  constraint_candidate : string;
  constraint_allowed : string;
}

let constraint_error_message error =
  Printf.sprintf "invalid value for %s: %s (allowed %s)"
    error.constraint_field error.constraint_candidate
    error.constraint_allowed

let invalid_value field candidate allowed =
  Error
    {
      constraint_field = field;
      constraint_candidate = candidate;
      constraint_allowed = allowed;
    }

(* domain_matcher.rs: expand(normalize(pattern)) contains "*";
   the earlier spelling list missed "[*]"/"**.[*]" (fail-open
   for denied domains) and wrongly flagged "**" (upstream
   rejects it later as a repeated wildcard, not as global). *)
let is_global_wildcard_domain_pattern =
  Codex_domain_matcher.is_global_wildcard_domain_pattern

let validate_non_global_wildcard_domain_patterns field patterns =
  match List.find_opt is_global_wildcard_domain_pattern patterns with
  | Some pattern ->
      invalid_value field (trim pattern)
        "exact hosts or scoped wildcards like *.example.com or \
         **.example.com"
  | None -> Ok ()

type policy_config = {
  policy_enabled : bool;
  policy_mode : network_mode;
  policy_allow_upstream_proxy : bool;
  policy_dangerously_allow_non_loopback_proxy : bool;
  policy_dangerously_allow_all_unix_sockets : bool option;
  policy_allowed_domains : string list;
  policy_denied_domains : string list;
  policy_allow_unix_sockets : string list;
  policy_allow_local_binding : bool;
  policy_mitm : bool;
  policy_credential_broker : bool;
  policy_transparent_tcp : bool;
  policy_enable_socks5 : bool;
  policy_mitm_ca_present : bool;
}

type policy_constraints = {
  constraint_enabled : bool option;
  constraint_mode : network_mode option;
  constraint_allow_upstream_proxy : bool option;
  constraint_dangerously_allow_non_loopback_proxy : bool option;
  constraint_dangerously_allow_all_unix_sockets : bool option;
  constraint_allowed_domains : string list option;
  constraint_allowlist_expansion_enabled : bool option;
  constraint_denied_domains : string list option;
  constraint_denylist_expansion_enabled : bool option;
  constraint_allow_unix_sockets : string list option;
  constraint_allow_local_binding : bool option;
}

let empty_policy_constraints =
  {
    constraint_enabled = None;
    constraint_mode = None;
    constraint_allow_upstream_proxy = None;
    constraint_dangerously_allow_non_loopback_proxy = None;
    constraint_dangerously_allow_all_unix_sockets = None;
    constraint_allowed_domains = None;
    constraint_allowlist_expansion_enabled = None;
    constraint_denied_domains = None;
    constraint_denylist_expansion_enabled = None;
    constraint_allow_unix_sockets = None;
    constraint_allow_local_binding = None;
  }

let lower_set entries =
  List.sort_uniq compare (List.map lower entries)

let format_string_list entries =
  "["
  ^ String.concat ", "
      (List.map (fun entry -> "\"" ^ entry ^ "\"") entries)
  ^ "]"

(* build_policy_state preconditions + brokerage-created proxy
   default allowlist, in upstream order. *)
let build_policy_state_preconditions config constraints =
  let credential_broker =
    if constraints.constraint_enabled = Some false then false
    else config.policy_credential_broker
  in
  let brokerage_created_proxy =
    credential_broker && not config.policy_enabled
  in
  let brokerage_created_default_allowlist =
    brokerage_created_proxy
    && config.policy_allowed_domains = []
    && constraints.constraint_allowed_domains = None
  in
  let enabled = config.policy_enabled || brokerage_created_proxy in
  if
    config.policy_transparent_tcp
    && not (enabled && config.policy_enable_socks5)
  then
    Error "transparent_tcp requires an enabled managed SOCKS5 proxy"
  else if credential_broker && not config.policy_mitm then
    Error "network.credential_broker requires network.mitm = true"
  else if config.policy_mitm_ca_present && not config.policy_mitm then
    Error "network.mitm_ca requires network.mitm = true"
  else
    Ok
      ( enabled,
        credential_broker,
        brokerage_created_default_allowlist )

(* validate_policy_against_constraints, field order upstream:
   mitm hooks (caller), denied wildcard, enabled, mode,
   upstream, non-loopback, all-unix-sockets, local binding,
   allowed domains, denied domains, unix sockets. The
   pattern-inclusion arm takes [pattern_allows] from
   Codex_seccomp_domain_policy's DomainPattern algebra. *)
let validate_policy_against_constraints config constraints
    ~pattern_allows =
  let denied_overrides = lower_set config.policy_denied_domains in
  let check_bool field candidate constraint_value =
    match constraint_value with
    | Some false when candidate ->
        invalid_value field "true" "false (disabled by managed config)"
    | _ -> Ok ()
  in
  let ( >>= ) result f =
    match result with Ok () -> f () | Error _ as e -> e
  in
  validate_non_global_wildcard_domain_patterns "network.denied_domains"
    config.policy_denied_domains
  >>= fun () ->
  check_bool "network.enabled" config.policy_enabled
    constraints.constraint_enabled
  >>= fun () ->
  (match constraints.constraint_mode with
   | Some max_mode
     when network_mode_rank config.policy_mode
          > network_mode_rank max_mode ->
       invalid_value "network.mode"
         (network_mode_name config.policy_mode)
         (network_mode_name max_mode ^ " or more restrictive")
   | _ -> Ok ())
  >>= fun () ->
  check_bool "network.allow_upstream_proxy"
    config.policy_allow_upstream_proxy
    constraints.constraint_allow_upstream_proxy
  >>= fun () ->
  check_bool "network.dangerously_allow_non_loopback_proxy"
    config.policy_dangerously_allow_non_loopback_proxy
    constraints.constraint_dangerously_allow_non_loopback_proxy
  >>= fun () ->
  (let allow_all =
     match constraints.constraint_dangerously_allow_all_unix_sockets with
     | Some value -> value
     | None -> constraints.constraint_allow_unix_sockets = None
   in
   if
     (match config.policy_dangerously_allow_all_unix_sockets with
      | Some value -> value
      | None -> false)
     && not allow_all
   then
     invalid_value "network.dangerously_allow_all_unix_sockets" "true"
       "false (disabled by managed config)"
   else Ok ())
  >>= fun () ->
  check_bool "network.allow_local_binding"
    config.policy_allow_local_binding
    constraints.constraint_allow_local_binding
  >>= fun () ->
  (match constraints.constraint_allowed_domains with
   | None -> Ok ()
   | Some allowed_domains ->
       validate_non_global_wildcard_domain_patterns
         "network.allowed_domains" allowed_domains
       >>= fun () ->
       (match constraints.constraint_allowlist_expansion_enabled with
        | Some true ->
            let required = lower_set allowed_domains in
            let candidate = lower_set config.policy_allowed_domains in
            let missing =
              List.filter
                (fun entry ->
                  not (List.mem entry candidate)
                  && not (List.mem entry denied_overrides))
                required
            in
            if missing = [] then Ok ()
            else
              invalid_value "network.allowed_domains"
                "missing managed allowed_domains entries"
                (format_string_list missing)
        | Some false ->
            let required = lower_set allowed_domains in
            let expected =
              List.filter
                (fun entry -> not (List.mem entry denied_overrides))
                required
            in
            if lower_set config.policy_allowed_domains = expected then
              Ok ()
            else
              invalid_value "network.allowed_domains"
                (format_string_list config.policy_allowed_domains)
                "must match managed allowed_domains"
        | None ->
            let invalid =
              List.filter
                (fun entry ->
                  not
                    (List.exists
                       (fun managed -> pattern_allows managed entry)
                       allowed_domains))
                config.policy_allowed_domains
            in
            if invalid = [] then Ok ()
            else
              invalid_value "network.allowed_domains"
                (format_string_list invalid)
                "subset of managed allowed_domains"))
  >>= fun () ->
  (match constraints.constraint_denied_domains with
   | None -> Ok ()
   | Some denied_domains ->
       validate_non_global_wildcard_domain_patterns
         "network.denied_domains" denied_domains
       >>= fun () ->
       let required = lower_set denied_domains in
       (match constraints.constraint_denylist_expansion_enabled with
        | Some false ->
            if lower_set config.policy_denied_domains = required then
              Ok ()
            else
              invalid_value "network.denied_domains"
                (format_string_list config.policy_denied_domains)
                "must match managed denied_domains"
        | Some true | None ->
            let candidate = lower_set config.policy_denied_domains in
            let missing =
              List.filter
                (fun entry -> not (List.mem entry candidate))
                required
            in
            if missing = [] then Ok ()
            else
              invalid_value "network.denied_domains"
                "missing managed denied_domains entries"
                (format_string_list missing)))
  >>= fun () ->
  (match constraints.constraint_allow_unix_sockets with
   | None -> Ok ()
   | Some allowed ->
       let invalid =
         List.filter
           (fun entry -> not (List.mem entry allowed))
           config.policy_allow_unix_sockets
       in
       if invalid = [] then Ok ()
       else
         invalid_value "network.allow_unix_sockets"
           (format_string_list invalid)
           "subset of managed allow_unix_sockets")

let invalid_mitm_hook_configuration message =
  {
    constraint_field = "network.mitm_hooks";
    constraint_candidate = message;
    constraint_allowed = "valid MITM hook configuration";
  }

(* ---- 3. remote_config.rs ---- *)

type remote_credential_masking =
  | Masking_disabled
  | Masking_built_in_only
  | Masking_with_configured_providers

(* CredentialMaskingConfig deserialize_normalized: providers
   sent with masking off are discarded. *)
let normalize_credential_masking ~enabled ~providers =
  if enabled then (true, providers) else (false, [])

let credential_masking_debug ~enabled ~provider_count =
  Printf.sprintf
    "CredentialMaskingConfig { enabled: %b, \
     credential_provider_count: %d }"
    enabled (max 0 provider_count)

type remote_proxy_config = {
  remote_enabled : bool;
  remote_masking_enabled : bool;
  remote_masking_providers : string list;
  remote_enable_socks5 : bool;
  remote_transparent_tcp : bool;
  remote_enable_socks5_udp : bool;
  remote_allow_upstream_proxy : bool;
  remote_dangerously_allow_all_unix_sockets : bool;
  remote_mode : network_mode;
  remote_review_domains : string list;
  remote_allow_local_binding : bool;
}

(* from_effective_config refusal: MITM, external CA, credential
   injection and hooks do not travel to a remote executor. *)
let remote_config_admissible ~enabled ~mitm ~credential_broker
    ~plaintext_credential_injection ~mitm_hook_count ~mitm_ca_present =
  if
    mitm_ca_present
    || (enabled
        && (mitm || credential_broker
            || plaintext_credential_injection || mitm_hook_count <> 0))
  then
    Error
      "remote exec-server network proxy does not support MITM, \
       external CAs, credential injection, or MITM hooks"
  else Ok ()

let remote_enable_credential_masking config providers =
  {
    config with
    remote_masking_enabled = true;
    remote_masking_providers = providers;
  }

(* into_network_proxy_config: masking re-enables the broker on
   the executor with the transported provider rules. *)
let remote_into_local_brokerage config =
  (* into_network_proxy_config only transports providers when
     masking is enabled; disabled masking carries none, exactly
     as deserialize_normalized discards them. *)
  if config.remote_masking_enabled then
    (true, config.remote_masking_providers)
  else (false, [])

(* RemoteCredentialBrokerCache key: environment, conversation
   and the retained broker-config projection must all match. *)
type remote_broker_cache_key = {
  cache_environment_id : string option;
  cache_conversation_id : string option;
  cache_credential_broker : bool;
  cache_allow_local_binding : bool;
  cache_openai_host : string option;
  (* Destination context and the full provider rules are part
     of the retained projection upstream; keying on provider
     names alone reused a broker across destination contexts
     and across changed rules for the same provider name. *)
  cache_context : (string * string) list;
  cache_providers : (string * string) list;
}

(* CredentialBrokerContext is a HashMap and providers a
   BTreeMap: equality is per-key last-wins, order-free. *)
let canonical_cache_map entries =
  let rec insert acc = function
    | [] -> acc
    | (name, value) :: rest ->
        insert
          ((name, value)
           :: List.filter (fun (other, _) -> other <> name) acc)
          rest
  in
  List.sort compare (insert [] entries)

let canonical_remote_broker_cache_key key =
  { key with
    cache_context = canonical_cache_map key.cache_context;
    cache_providers = canonical_cache_map key.cache_providers }

let remote_broker_cache_lookup keys ~credential_broker_enabled key =
  if not credential_broker_enabled then None
  else
    let key = canonical_remote_broker_cache_key key in
    let rec find index = function
      | [] -> None
      | candidate :: rest ->
          if canonical_remote_broker_cache_key candidate = key then
            Some index
          else find (index + 1) rest
    in
    find 0 keys

(* ---- 4. config/standalone.rs ---- *)

(* normalize: limited mode or any hook forces mitm on. *)
let standalone_normalize_mitm ~mitm ~mode ~mitm_hook_count =
  mitm || mode = Network_limited || mitm_hook_count > 0

(* deserialize_document: only top-level metadata is extensible;
   strict mode allows no unknown field at all. *)
let standalone_unknown_field_admissible ~allow_metadata path =
  allow_metadata && path = "metadata"

let standalone_build_state_precondition ~enabled =
  if enabled then Ok ()
  else
    Error "standalone network proxy requires network.enabled = true"

(* ---- 5. native_certs.rs platform tables ---- *)

type cert_platform =
  | Cert_linux
  | Cert_freebsd
  | Cert_dragonfly
  | Cert_netbsd
  | Cert_openbsd
  | Cert_solaris
  | Cert_illumos
  | Cert_android
  | Cert_haiku
  | Cert_other_unix
  | Cert_macos
  | Cert_windows

let platform_certificate_files = function
  | Cert_linux ->
      [
        "/etc/ssl/certs/ca-certificates.crt";
        "/etc/pki/ca-trust/extracted/pem/tls-ca-bundle.pem";
        "/etc/pki/tls/certs/ca-bundle.crt";
        "/etc/ssl/ca-bundle.pem";
        "/etc/pki/tls/cacert.pem";
        "/etc/ssl/cert.pem";
        "/opt/etc/ssl/certs/ca-certificates.crt";
        "/etc/ssl/certs/cacert.pem";
      ]
  | Cert_freebsd -> [ "/usr/local/etc/ssl/cert.pem" ]
  | Cert_dragonfly -> [ "/usr/local/share/certs/ca-root-nss.crt" ]
  | Cert_netbsd -> [ "/etc/openssl/certs/ca-certificates.crt" ]
  | Cert_openbsd -> [ "/etc/ssl/cert.pem" ]
  | Cert_solaris -> [ "/etc/certs/ca-certificates.crt" ]
  | Cert_illumos ->
      [ "/etc/ssl/cacert.pem"; "/etc/certs/ca-certificates.crt" ]
  | Cert_android ->
      [ "/data/data/com.termux/files/usr/etc/tls/cert.pem" ]
  | Cert_haiku -> [ "/boot/system/data/ssl/CARootCertificates.pem" ]
  | Cert_other_unix -> [ "/etc/ssl/certs/ca-certificates.crt" ]
  | Cert_macos | Cert_windows -> []

let platform_certificate_dirs = function
  | Cert_linux ->
      [ "/etc/ssl/certs"; "/etc/pki/tls/certs";
        "/etc/security/certificates" ]
  | Cert_freebsd -> [ "/etc/ssl/certs"; "/usr/local/share/certs" ]
  | Cert_netbsd -> [ "/etc/openssl/certs" ]
  | Cert_illumos | Cert_solaris -> [ "/etc/certs/CA" ]
  | Cert_android -> [ "/etc/ssl/certs" ]
  | Cert_dragonfly | Cert_openbsd | Cert_haiku | Cert_other_unix ->
      [ "/etc/ssl/certs" ]
  | Cert_macos | Cert_windows -> []

let pkix_server_auth_oid = "1.3.6.1.5.5.7.3.1"

type cert_valid_uses = Cert_all_uses | Cert_oid_uses of string list

let cert_usable_for_rustls = function
  | Cert_all_uses -> true
  | Cert_oid_uses oids -> List.mem pkix_server_auth_oid oids

let macos_trust_domains = [ "user"; "admin"; "system" ]

let macos_trust_error_context = function
  | "user" -> "failed to load user trust settings"
  | "admin" -> "failed to load admin trust settings"
  | _ -> "failed to load system trust settings"

(* dedupe_certs: sort + dedup DER bytes. *)
let dedupe_certs certs = List.sort_uniq compare certs

let first_existing_path paths ~exists =
  List.find_opt exists paths

(* ---- 6. brokered_tunnel.rs classification ---- *)

type brokered_protocols = { brokered_tls : bool; brokered_http : bool }

type tunnel_protocol = Tunnel_tls | Tunnel_http | Tunnel_opaque

let tunnel_prefix_timeout_ms = 250
let tunnel_max_request_line = 8192

let tls_record_prefix_complete prefix =
  (* upstream matches the exact 5-byte record header; the first
     read is capped at 5, so a longer prefix is not a match. *)
  String.length prefix = 5
  && prefix.[0] = '\022' && prefix.[1] = '\003'
  && prefix.[2] >= '\000' && prefix.[2] <= '\004'

let tls_record_prefix_partial prefix =
  let n = String.length prefix in
  n >= 1 && prefix.[0] = '\022'
  && (n = 1
      || (prefix.[1] = '\003'
          && (n = 2
              || (prefix.[2] >= '\000' && prefix.[2] <= '\004'))))

let http_method_token_valid method_name =
  method_name <> ""
  &&
  let rec go i =
    i >= String.length method_name
    || ((method_name.[i] >= 'A' && method_name.[i] <= 'Z')
        || (method_name.[i] >= 'a' && method_name.[i] <= 'z')
        || (method_name.[i] >= '0' && method_name.[i] <= '9')
        || contains_char "!#$%&'*+-.^_`|~" method_name.[i])
       && go (i + 1)
  in
  go 0

(* peek_protocol HTTP arm: CRLF request line, exactly three
   space-separated parts, valid method + URI target, HTTP/1.0,
   HTTP/1.1, or the PRI * HTTP/2.0 preface. *)
(* rama Uri::from_str subset: no controls, space, fragment or
   the RFC3986-excluded punctuation; a colon in the first
   segment must introduce a valid scheme.  Percent bytes are
   not validated by the http Uri parser and stay admissible. *)
let tunnel_uri_target_valid target =
  let n = String.length target in
  n > 0
  &&
  let rec go i =
    i >= n
    || (let c = target.[i] in
        c > ' ' && c < '\127'
        && not (contains_char "\"<>\\^`{|}#" c)
        && go (i + 1))
  in
  go 0
  &&
  (* A colon before any path/query delimiter introduces a
     scheme or an authority host; an empty head (":443") is
     neither.  Bracketed IPv6 heads carry their own colons. *)
  if starts_with ~prefix:"[" target then
    match String.index_opt target ']' with
    | Some close -> close > 1
    | None -> false
  else
    match String.index_opt target ':' with
    | None -> true
    | Some colon ->
        let delim_before =
          List.exists
            (fun c ->
              match String.index_opt target c with
              | Some i -> i < colon
              | None -> false)
            [ '/'; '?' ]
        in
        delim_before || colon > 0

let tunnel_http_request_line_valid prefix =
  match String.index_opt prefix '\n' with
  | None -> false
  | Some newline ->
      let line = String.sub prefix 0 (newline + 1) in
      if not (ends_with ~suffix:"\r\n" line) then false
      else
        let line = String.sub line 0 (String.length line - 2) in
        (match String.split_on_char ' ' line with
         | [ method_name; target; version ] ->
             http_method_token_valid method_name
             && tunnel_uri_target_valid target
             && (version = "HTTP/1.0" || version = "HTTP/1.1"
                 || (method_name = "PRI" && target = "*"
                     && version = "HTTP/2.0"))
         | _ -> false)

let tunnel_prefix_byte_admissible byte =
  byte = '\r' || byte = '\t' || (byte >= ' ' && byte <= '~')

let classify_tunnel_prefix protocols prefix =
  if
    String.length prefix > 0 && prefix.[0] = '\022'
    && protocols.brokered_tls
  then
    if tls_record_prefix_complete prefix then Tunnel_tls
    else Tunnel_opaque
  else if protocols.brokered_http && prefix <> "" then
    if tunnel_http_request_line_valid prefix then Tunnel_http
    else Tunnel_opaque
  else Tunnel_opaque

(* forward_http_request upgrade decisions. *)
(* HeaderValue::to_str fails on non-ASCII values; upstream
   then ignores that value entirely. *)
let header_value_is_ascii value =
  let rec go i =
    i >= String.length value
    || (value.[i] < '\128' && go (i + 1))
  in
  go 0

let connection_header_has_upgrade values =
  List.exists
    (fun value ->
      header_value_is_ascii value
      && List.exists
           (fun token -> lower (trim token) = "upgrade")
           (String.split_on_char ',' value))
    values

let upgrade_header_has_h2c value =
  header_value_is_ascii value
  && List.exists
       (fun protocol -> lower (trim protocol) = "h2c")
       (String.split_on_char ',' value)

let tunnel_upgrade_connection_value ~h2c_settings_present =
  if h2c_settings_present then "upgrade, http2-settings"
  else "upgrade"

let tunnel_response_upgrade_admissible ~status ~expected ~selected
    ~downstream_present ~upstream_present =
  if status <> 101 then Ok None
  else
    match expected with
    | None -> Error "unsolicited HTTP tunnel upgrade"
    | Some expected when not (header_value_is_ascii expected) ->
        (* expected.to_str()? propagates *)
        Error "failed to convert header to a str"
    | Some expected ->
        (match selected with
         | None -> Error "missing HTTP upgrade protocol"
         | Some selected ->
             if
               not
                 (List.exists
                    (fun protocol ->
                      lower (trim protocol)
                      = lower
                          (if header_value_is_ascii selected then
                             selected
                           else
                             (* selected.to_str().unwrap_or_default() *)
                             ""))
                    (String.split_on_char ',' expected))
             then Error "HTTP tunnel upgrade protocol mismatch"
             else if not downstream_present then
               Error "missing downstream HTTP upgrade"
             else if not upstream_present then
               Error "missing upstream HTTP upgrade"
             else Ok (Some selected))

(* ---- 7. connection_lifecycle scope + listeners ---- *)

type connection_lifecycle_state =
  | Lifecycle_open
  | Lifecycle_cancelled
  | Lifecycle_shutdown

let lifecycle_cancel = function
  | Lifecycle_open -> Lifecycle_cancelled
  | state -> state

let lifecycle_shutdown _state = Lifecycle_shutdown

let lifecycle_guard_admissible = function
  | Lifecycle_open -> true
  | Lifecycle_cancelled | Lifecycle_shutdown -> false

(* ProxyListeners::cancel cancels connections and aborts
   listener tasks together; shutdown then drains both. *)
type proxy_listeners_state = {
  listeners_lifecycle : connection_lifecycle_state;
  listeners_aborted : bool;
  listeners_drained : bool;
}

let proxy_listeners_new =
  {
    listeners_lifecycle = Lifecycle_open;
    listeners_aborted = false;
    listeners_drained = false;
  }

let proxy_listeners_cancel state =
  {
    state with
    listeners_lifecycle = lifecycle_cancel state.listeners_lifecycle;
    listeners_aborted = true;
  }

let proxy_listeners_shutdown _state =
  {
    listeners_lifecycle = Lifecycle_shutdown;
    listeners_aborted = true;
    listeners_drained = true;
  }

(* ---- 8. windows_tcp_attribution.rs pure decisions ---- *)

type tcp_owner_row = {
  row_local_addr : int * int * int * int;
  row_local_port_be : int;
  row_remote_addr : int * int * int * int;
  row_remote_port_be : int;
  row_owning_pid : int;
}

let tcp_port_of_table table_port =
  let low = table_port land 255 in
  let high = (table_port lsr 8) land 255 in
  (low lsl 8) lor high

(* client_row_matches: the table row is the client socket, so
   its local end is the accepted peer and vice versa. *)
let client_row_matches row ~accepted_local ~accepted_peer =
  let local_addr, local_port = accepted_local in
  let peer_addr, peer_port = accepted_peer in
  row.row_local_addr = peer_addr
  && tcp_port_of_table row.row_local_port_be = peer_port
  && row.row_remote_addr = local_addr
  && tcp_port_of_table row.row_remote_port_be = local_port

let unique_client_process_id rows ~accepted_local ~accepted_peer =
  let matching =
    List.filter
      (fun row ->
        client_row_matches row ~accepted_local ~accepted_peer)
      rows
  in
  match matching with
  | [] ->
      Error
        "accepted connection is absent from the IPv4 TCP owner table"
  | [ row ] -> Ok row.row_owning_pid
  | _ ->
      Error "accepted connection has multiple IPv4 TCP owner rows"

let tcp_owner_table_length_admissible ~byte_len ~buffer_len
    ~rows_offset ~row_count ~row_size =
  if byte_len > buffer_len || byte_len < rows_offset then
    Error "invalid IPv4 TCP owner table length"
  else if
    row_count < 0 || row_size <= 0
    || row_count > (max_int - rows_offset) / row_size
  then Error "IPv4 TCP owner table length overflow"
  else if rows_offset + (row_count * row_size) > byte_len then
    Error "truncated IPv4 TCP owner table"
  else Ok row_count

(* ---- 9. windows_proxy_ingress.rs route registry ---- *)

let registered_route_for_sids routes restricting_sids =
  let matching =
    List.filter_map
      (fun sid -> List.assoc_opt sid routes)
      restricting_sids
  in
  match matching with
  | [] ->
      Error "proxy client token has no registered network proxy route SID"
  | [ route ] -> Ok route
  | _ ->
      Error
        "proxy client token has multiple registered network proxy \
         route SIDs"

let restricting_sid_shape a b c d =
  let u32 value = value land 0xffffffff in
  Printf.sprintf "S-1-5-21-%d-%d-%d-%d" (u32 a) (u32 b) (u32 c)
    (u32 d)

let windows_ingress_listener_log ~protocol ~addr =
  Printf.sprintf
    "shared managed Windows %s proxy ingress listening on %s"
    protocol addr

(* ---- 10. mitm_hook.rs config + matcher ---- *)

let mitm_pattern_prefix = "pattern:"
let mitm_literal_prefix = "literal:"
let mitm_secret_file_max_bytes = 65_536

type value_matcher =
  | Exact_value of string
  | Glob_value of string

type path_matcher =
  | Prefix_path of string
  | Glob_path of string

(* MatcherPattern: pattern: is glob, literal: and bare values
   are exact; glob equality is pattern-string equality. *)
let compile_value_matcher value =
  if starts_with ~prefix:mitm_pattern_prefix value then
    Glob_value
      (String.sub value (String.length mitm_pattern_prefix)
         (String.length value - String.length mitm_pattern_prefix))
  else if starts_with ~prefix:mitm_literal_prefix value then
    Exact_value
      (String.sub value (String.length mitm_literal_prefix)
         (String.length value - String.length mitm_literal_prefix))
  else Exact_value value

let compile_path_matcher value =
  if starts_with ~prefix:mitm_pattern_prefix value then
    Glob_path
      (String.sub value (String.length mitm_pattern_prefix)
         (String.length value - String.length mitm_pattern_prefix))
  else if starts_with ~prefix:mitm_literal_prefix value then
    Prefix_path
      (String.sub value (String.length mitm_literal_prefix)
         (String.length value - String.length mitm_literal_prefix))
  else Prefix_path value

(* Glob matching: * spans any run, ? one character. *)
let glob_match pattern candidate =
  let pn = String.length pattern and cn = String.length candidate in
  let rec go pi ci =
    if pi >= pn then ci >= cn
    else if pattern.[pi] = '*' then
      go (pi + 1) ci || (ci < cn && go pi (ci + 1))
    else if ci >= cn then false
    else if pattern.[pi] = '?' || pattern.[pi] = candidate.[ci] then
      go (pi + 1) (ci + 1)
    else false
  in
  go 0 0

let value_matcher_matches matcher candidate =
  match matcher with
  | Exact_value exact -> exact = candidate
  | Glob_value pattern -> glob_match pattern candidate

let path_matcher_matches matcher path =
  match matcher with
  | Prefix_path prefix -> starts_with ~prefix path
  | Glob_path pattern -> glob_match pattern path

type mitm_hook_config = {
  hook_host : string;
  hook_schemes : string list;
  hook_ports : int list;
  hook_methods : string list;
  hook_path_prefixes : string list;
  hook_body_present : bool;
  hook_strip_headers : string list;
  hook_inject_header_names : string list;
}

let normalize_methods methods =
  let normalized =
    List.map (fun method_name -> String.uppercase_ascii (trim method_name))
      methods
  in
  if List.exists (fun method_name -> not (http_method_token_valid method_name)) normalized
  then None
  else Some normalized

(* validate_mitm_hook_config order: mitm gate, per-hook host,
   schemes/ports, methods, path prefixes, reserved body. *)
let validate_mitm_hook_config ~mitm hooks =
  if hooks = [] then Ok ()
  else if not mitm then
    Error "network.mitm_hooks requires network.mitm = true"
  else
    let rec go index = function
      | [] -> Ok ()
      | hook :: rest ->
          let host =
            Codex_domain_matcher.normalize_host hook.hook_host
          in
          if
            List.exists
              (fun scheme ->
                lower scheme <> "http" && lower scheme <> "https")
              hook.hook_schemes
            || List.mem 0 hook.hook_ports
          then
            Error
              "MITM hook schemes must be HTTP/HTTPS and ports must \
               be nonzero"
          else
            (match normalize_methods hook.hook_methods with
             | None ->
                 Error
                   (Printf.sprintf
                      "invalid network.mitm_hooks[%d].match.methods"
                      index)
             | Some [] ->
                 Error
                   (Printf.sprintf
                      "network.mitm_hooks[%d].match.methods must not \
                       be empty"
                      index)
             | Some _ ->
                 if hook.hook_path_prefixes = [] then
                   Error
                     (Printf.sprintf
                        "network.mitm_hooks[%d].match.path_prefixes \
                         must not be empty"
                        index)
                 else if hook.hook_body_present then
                   Error
                     (Printf.sprintf
                        "network.mitm_hooks[%d].match.body is \
                         reserved for a future release and is not \
                         yet supported"
                        index)
                 else if host = "" then
                   Error
                     (Printf.sprintf
                        "network.mitm_hooks[%d].host must not be empty"
                        index)
                 else go (index + 1) rest)
    in
    go 0 hooks

type hook_evaluation =
  | No_hooks_for_host
  | Hook_matched of int
  | Hooked_host_no_match

type mitm_request_shape = {
  request_scheme : string;
  request_port : int;
  request_method : string;
  request_path : string;
}

let hook_matches hook request =
  (hook.hook_schemes = []
   || List.exists
        (fun scheme -> lower scheme = lower request.request_scheme)
        hook.hook_schemes)
  && (hook.hook_ports = [] || List.mem request.request_port hook.hook_ports)
  && (match normalize_methods hook.hook_methods with
      | Some methods ->
          List.mem
            (String.uppercase_ascii request.request_method)
            methods
      | None -> false)
  && List.exists
       (fun prefix ->
         path_matcher_matches (compile_path_matcher prefix)
           request.request_path)
       hook.hook_path_prefixes

let evaluate_mitm_hooks hooks ~host request =
  let normalized = Codex_domain_matcher.normalize_host host in
  let for_host =
    List.filter
      (fun hook ->
        Codex_domain_matcher.normalize_host hook.hook_host
        = normalized)
      hooks
  in
  if for_host = [] then No_hooks_for_host
  else
    let rec go index = function
      | [] -> Hooked_host_no_match
      | hook :: rest ->
          if hook_matches hook request then Hook_matched index
          else go (index + 1) rest
    in
    go 0 for_host

(* JwtHookBinding::matches_guest: exactly one Authorization
   header, Bearer alias byte-equal. *)
let jwt_binding_matches_guest ~authorization_values ~alias =
  match authorization_values with
  | [ value ] -> value = "Bearer " ^ alias
  | _ -> false

let mitm_secret_file_admissible contents =
  if String.length contents > mitm_secret_file_max_bytes then
    Error "proxy secret file exceeds 64 KiB"
  else Ok (trim contents)

(* ---- 11. test goldens registry (registration only) ---- *)

let proxy_upstream_goldens : (string * string) list =
  [
    ("network-proxy/src/attribution_tests.rs", "attribution_frame_has_bounded_binary_prefix");
    ("network-proxy/src/attribution_tests.rs", "framed_connection_receives_registered_execution_state");
    ("network-proxy/src/aws_sigv4_tests.rs", "matches_aws_published_iam_signature_vector");
    ("network-proxy/src/aws_sigv4_tests.rs", "signs_actual_payload_and_replaces_untrusted_signing_headers");
    ("network-proxy/src/aws_sigv4_tests.rs", "canonicalizes_query_order_without_changing_encoded_s3_path");
    ("network-proxy/src/aws_sigv4_tests.rs", "rejects_wrong_transport_port_streaming_presigning_and_body_overflow");
    ("network-proxy/src/aws_sigv4_tests.rs", "credentials_are_required_and_configured_limits_are_bounded");
    ("network-proxy/src/aws_sigv4_tests.rs", "sdk_trace_does_not_log_canonical_secret_headers");
    ("network-proxy/src/brokered_tunnel_tests.rs", "tls_prefix_detection_accumulates_fragmented_reads");
    ("network-proxy/src/brokered_tunnel_tests.rs", "plaintext_tunnels_translate_only_the_configured_url_prefix");
    ("network-proxy/src/brokered_tunnel_tests.rs", "plaintext_tunnels_accept_http2_clients");
    ("network-proxy/src/brokered_tunnel_tests.rs", "plaintext_tunnels_reject_retargeting_and_nested_connect");
    ("network-proxy/src/brokered_tunnel_tests.rs", "plaintext_tunnels_preserve_server_first_and_client_first_opaque_bytes");
    ("network-proxy/src/brokered_tunnel_tests.rs", "plaintext_tunnels_preserve_http_upgrades");
    ("network-proxy/src/brokered_tunnel_tests.rs", "limited_plaintext_tunnels_allow_reads_but_reject_writes_and_opaque_traffic");
    ("network-proxy/src/connection_lifecycle/lifecycle_tests.rs", "shutdown_closes_proxy_connections");
    ("network-proxy/src/connection_lifecycle/lifecycle_tests.rs", "dropping_handle_closes_proxy_connections");
    ("network-proxy/src/connection_lifecycle/lifecycle_tests.rs", "canceling_wait_closes_proxy_connections");
    ("network-proxy/src/credential_broker/configured_tests.rs", "adjacent_credentials_keep_original_boundaries");
    ("network-proxy/src/credential_broker/configured_tests.rs", "adjacent_aliases_survive_rebinding_to_existing_environment");
    ("network-proxy/src/credential_broker/configured_tests.rs", "generated_alias_spans_recognize_overlapping_dummy_candidates");
    ("network-proxy/src/credential_broker/configured_tests.rs", "adjacent_dummy_restoration_keeps_original_boundaries");
    ("network-proxy/src/credential_broker/configured_tests.rs", "local_proxy_bypass_preserves_credentials_and_aliases_across_reload");
    ("network-proxy/src/credential_broker/configured_tests.rs", "child_alias_identity_survives_scoped_dummies_and_partial_direct_restoration");
    ("network-proxy/src/credential_broker/configured_tests.rs", "local_proxy_bypass_is_scoped_for_inherited_credentials_and_aliases");
    ("network-proxy/src/credential_broker/configured_tests.rs", "configured_provider_virtualizes_credentials_aliases_and_snapshots");
    ("network-proxy/src/credential_broker/configured_tests.rs", "configured_provider_discovers_credentials_without_canonical_variables");
    ("network-proxy/src/credential_broker/configured_tests.rs", "configured_provider_uses_private_destination_context");
    ("network-proxy/src/credential_broker/configured_tests.rs", "configured_provider_preserves_credentials_without_a_resolved_destination");
    ("network-proxy/src/credential_broker/configured_tests.rs", "configured_provider_does_not_guess_ambiguous_alias_destinations");
    ("network-proxy/src/credential_broker/configured_tests.rs", "configured_owner_keeps_prefixed_builtin_shaped_aliases_scoped");
    ("network-proxy/src/credential_broker/configured_tests.rs", "known_credential_spans_preserve_overlaps_and_uncovered_adjacent_credentials");
    ("network-proxy/src/credential_broker/configured_tests.rs", "configured_provider_does_not_claim_embedded_builtin_credentials");
    ("network-proxy/src/credential_broker/configured_tests.rs", "configured_discovery_does_not_claim_overlapping_credential_spans");
    ("network-proxy/src/credential_broker/configured_tests.rs", "configured_dummy_does_not_embed_another_provider_credential");
    ("network-proxy/src/credential_broker/configured_tests.rs", "discovered_credential_aliases_rebind_when_the_destination_changes");
    ("network-proxy/src/credential_broker/configured_tests.rs", "credential_rotation_preserves_alias_destination_ownership");
    ("network-proxy/src/credential_broker/configured_tests.rs", "configured_provider_accepts_anchored_alternatives_and_ascii_character_classes");
    ("network-proxy/src/credential_broker/configured_tests.rs", "configured_provider_preserves_word_boundaries_during_unbound_discovery");
    ("network-proxy/src/credential_broker/configured_tests.rs", "configured_provider_replaces_exact_known_values_with_lazy_patterns");
    ("network-proxy/src/credential_broker/configured_tests.rs", "configured_provider_discovers_complete_unregistered_values");
    ("network-proxy/src/credential_broker/configured_tests.rs", "mixed_provider_aliases_keep_credentials_on_separate_destinations");
    ("network-proxy/src/credential_broker/configured_tests.rs", "configured_provider_virtualizes_short_credentials_in_aliases_and_snapshots");
    ("network-proxy/src/credential_broker/configured_tests.rs", "configured_provider_generates_bounded_independent_dummies");
    ("network-proxy/src/credential_broker/configured_tests.rs", "configured_provider_rejects_aliases_containing_disallowed_credentials");
    ("network-proxy/src/credential_broker/configured_tests.rs", "configured_provider_preserves_operational_values_while_redacting_url_credentials");
    ("network-proxy/src/credential_broker/configured_tests.rs", "configured_provider_does_not_rescan_registered_credential_prefixes");
    ("network-proxy/src/credential_broker/configured_tests.rs", "configured_provider_does_not_register_a_credential_inside_an_existing_dummy");
    ("network-proxy/src/credential_broker/configured_tests.rs", "builtin_dummy_rejects_known_and_late_credential_collisions");
    ("network-proxy/src/credential_broker/configured_tests.rs", "configured_provider_reload_preserves_credentials_and_rejects_overlapping_sources");
    ("network-proxy/src/credential_broker/configured_tests.rs", "configured_provider_preserves_bearer_token_basic_and_custom_header_auth");
    ("network-proxy/src/credential_broker/configured_tests.rs", "configured_provider_translates_full_basic_pairs_only_on_exact_match");
    ("network-proxy/src/credential_broker/configured_tests.rs", "configured_provider_generates_unicode_basic_dummies");
    ("network-proxy/src/credential_broker/configured_tests.rs", "configured_provider_does_not_break_usable_auth_methods_when_generating_dummies");
    ("network-proxy/src/credential_broker/configured_tests.rs", "configured_basic_dummies_preserve_username_password_and_whole_value_auth");
    ("network-proxy/src/credential_broker/configured_tests.rs", "configured_provider_destination_history_is_scoped_to_the_environment");
    ("network-proxy/src/credential_broker/configured_tests.rs", "configured_provider_preserves_filtered_destinations_but_honors_explicit_overrides");
    ("network-proxy/src/credential_broker/configured_tests.rs", "explicit_invalid_destinations_clear_previous_dynamic_bindings");
    ("network-proxy/src/credential_broker/configured_tests.rs", "configured_provider_limits_injection_to_url_prefixes");
    ("network-proxy/src/credential_broker/configured_tests.rs", "configured_provider_accepts_hostname_or_https_url_from_one_environment_key");
    ("network-proxy/src/credential_broker/configured_tests.rs", "configured_provider_rejects_unsafe_destinations_and_unusable_dummy_patterns");
    ("network-proxy/src/credential_broker/context_text_tests.rs", "context_reuses_the_issued_placeholder_and_its_existing_route");
    ("network-proxy/src/credential_broker/context_text_tests.rs", "unregistered_context_credentials_withhold_the_field_without_enrollment");
    ("network-proxy/src/credential_broker/context_text_tests.rs", "masking_withholds_a_field_that_would_reconstruct_another_credential");
    ("network-proxy/src/credential_broker/context_text_tests.rs", "context_cannot_choose_between_placeholders_with_different_destinations");
    ("network-proxy/src/credential_broker/context_text_tests.rs", "oversized_context_is_withheld_in_full");
    ("network-proxy/src/credential_broker/context_text_tests.rs", "an_issued_alias_cannot_hide_an_overlapping_unregistered_token");
    ("network-proxy/src/credential_broker/file_tests.rs", "file_routes_reject_ambiguous_destinations_before_registration");
    ("network-proxy/src/credential_broker/file_tests.rs", "redeems_exact_authorization_fields_on_a_live_file_registration");
    ("network-proxy/src/credential_broker/file_tests.rs", "masks_capture_groups_and_preserves_surrounding_text");
    ("network-proxy/src/credential_broker/file_tests.rs", "masks_whole_file_and_skips_empty_or_unmatched_input");
    ("network-proxy/src/credential_broker/file_tests.rs", "validates_every_capture_before_reporting_credentials");
    ("network-proxy/src/credential_broker/file_tests.rs", "bounds_file_size_pattern_and_matches_before_reporting");
    ("network-proxy/src/credential_broker_tests.rs", "unmasked_credentials_follow_the_selected_failure_mode");
    ("network-proxy/src/credential_broker_tests.rs", "virtualize_child_env_replaces_supported_credentials");
    ("network-proxy/src/credential_broker_tests.rs", "unsupported_children_restore_credentials_and_disable_brokerage");
    ("network-proxy/src/credential_broker_tests.rs", "brokered_credentials_match_environment_keys_case_insensitively_on_windows");
    ("network-proxy/src/credential_broker_tests.rs", "virtualize_child_env_preserves_live_dummy_mappings");
    ("network-proxy/src/credential_broker_tests.rs", "unbound_enterprise_aliases_retain_source_ownership");
    ("network-proxy/src/credential_broker_tests.rs", "virtualize_child_env_replaces_aliases_of_filtered_parent_credentials");
    ("network-proxy/src/credential_broker_tests.rs", "virtualize_child_env_preserves_paths_unless_the_credential_is_known");
    ("network-proxy/src/credential_broker_tests.rs", "virtualize_child_env_discovers_credentials_without_canonical_variables");
    ("network-proxy/src/credential_broker_tests.rs", "virtualize_child_env_preserves_operational_paths_during_credential_discovery");
    ("network-proxy/src/credential_broker_tests.rs", "virtualize_child_env_keeps_adjacent_provider_credentials_separate");
    ("network-proxy/src/credential_broker_tests.rs", "virtualize_child_env_binds_filtered_enterprise_credentials_to_child_host");
    ("network-proxy/src/credential_broker_tests.rs", "brokered_credential_env_keys_only_include_registered_credentials");
    ("network-proxy/src/credential_broker_tests.rs", "brokered_credential_value_env_keys_include_dummy_aliases");
    ("network-proxy/src/credential_broker_tests.rs", "virtualize_child_env_uses_fresh_dummy_capabilities");
    ("network-proxy/src/credential_broker_tests.rs", "child_without_dummy_cannot_use_previous_child_credential");
    ("network-proxy/src/credential_broker_tests.rs", "virtualize_child_env_keeps_unbound_enterprise_token_out_of_persisted_text");
    ("network-proxy/src/credential_broker_tests.rs", "inject_request_headers_requires_dummy_to_select_ambiguous_github_credential");
    ("network-proxy/src/credential_broker_tests.rs", "request_translation_preserves_provider_scheme_and_host_binding");
    ("network-proxy/src/credential_broker_tests.rs", "inject_request_headers_requires_dummy_and_preserves_explicit_authorization");
    ("network-proxy/src/credential_broker_tests.rs", "concurrent_commands_preserve_discovered_credential_destinations");
    ("network-proxy/src/credential_broker_tests.rs", "builtin_credentials_use_private_destination_context");
    ("network-proxy/src/credential_broker_tests.rs", "private_destination_updates_reconcile_registered_fallbacks");
    ("network-proxy/src/credential_broker_tests.rs", "openai_credentials_bind_only_to_default_and_configured_trusted_hosts");
    ("network-proxy/src/credential_broker_tests.rs", "selected_openai_credential_matches_ipv6_alias_with_plaintext_fallback");
    ("network-proxy/src/credential_broker_tests.rs", "selected_alias_checks_equivalent_and_merged_credential_bindings");
    ("network-proxy/src/credential_broker_tests.rs", "github_cloud_credentials_match_ghe_com_host_hint");
    ("network-proxy/src/credential_broker_tests.rs", "github_cloud_credentials_do_not_bind_to_ghes_host_hint");
    ("network-proxy/src/credential_broker_tests.rs", "github_enterprise_credentials_bind_to_gh_host");
    ("network-proxy/src/credential_file_forwarding_tests.rs", "only_the_issuing_command_can_redeem_a_file_placeholder");
    ("network-proxy/src/credential_file_forwarding_tests.rs", "file_registration_checks_the_live_proxy_policy");
    ("network-proxy/src/domain_matcher_tests.rs", "comparison_keys_preserve_differences_between_grants_and_restrictions");
    ("network-proxy/src/domain_matcher_tests.rs", "nat64_wildcards_still_restrict_the_translated_route");
    ("network-proxy/src/domain_matcher_tests.rs", "unicode_wildcards_preserve_utf8_byte_matching");
    ("network-proxy/src/domain_matcher_tests.rs", "compilation_rejects_unsupported_syntax_instead_of_dropping_rules");
    ("network-proxy/src/domain_matcher_tests.rs", "bracketed_patterns_preserve_port_and_trailing_dot_normalization");
    ("network-proxy/src/domain_matcher_tests.rs", "matcher_agrees_with_independent_dynamic_program_for_short_inputs");
    ("network-proxy/src/domain_matcher_tests.rs", "adversarial_retries_and_empty_boundaries");
    ("network-proxy/src/domain_matcher_tests.rs", "policy_loading_rejects_an_invalid_entry_in_either_list");
    ("network-proxy/src/domain_matcher_tests.rs", "normalize_host_lowercases_and_trims");
    ("network-proxy/src/domain_matcher_tests.rs", "normalize_host_strips_port_for_host_port");
    ("network-proxy/src/domain_matcher_tests.rs", "normalize_host_preserves_unbracketed_ipv6");
    ("network-proxy/src/domain_matcher_tests.rs", "normalize_host_strips_trailing_dot");
    ("network-proxy/src/domain_matcher_tests.rs", "normalize_host_strips_trailing_dot_with_port");
    ("network-proxy/src/domain_matcher_tests.rs", "normalize_host_strips_brackets_for_ipv6");
    ("network-proxy/src/domain_matcher_tests.rs", "normalize_host_preserves_ipv6_scope_ids");
    ("network-proxy/src/host_policy_tests.rs", "exact_ip_restrictions_follow_ipv4_across_mapped_and_nat64_addresses");
    ("network-proxy/src/host_policy_tests.rs", "ipv4_and_nat64_require_separate_explicit_grants");
    ("network-proxy/src/host_policy_tests.rs", "unapproved_hosts_do_not_trigger_dns");
    ("network-proxy/src/host_policy_tests.rs", "local_and_remote_approvals_preserve_review_precedence_and_recheck_dns");
    ("network-proxy/src/http_proxy/host_header_tests.rs", "rejects_duplicate_host_fields_before_upstream");
    ("network-proxy/src/http_proxy/host_header_tests.rs", "preserves_single_host_forwarding");
    ("network-proxy/src/http_proxy/host_header_tests.rs", "rejects_duplicate_hosts_before_unix_socket_routing");
    ("network-proxy/src/jwt_grant_tests.rs", "concurrent_redemptions_share_refresh_and_invalidation_withdraws_issued_headers");
    ("network-proxy/src/jwt_grant_tests.rs", "unlink_during_refresh_prevents_publication_and_future_refreshes");
    ("network-proxy/src/jwt_grant_tests.rs", "disconnect_after_issuer_acceptance_does_not_spend_a_rotating_credential_twice");
    ("network-proxy/src/jwt_grant_tests.rs", "ambiguous_refresh_timeout_requires_a_new_attachment");
    ("network-proxy/src/jwt_grant_tests.rs", "missing_issuer_response_does_not_retry_a_potentially_consumed_grant");
    ("network-proxy/src/jwt_grant_tests.rs", "a_queued_refresh_respects_unlink_and_cannot_spend_the_credential_twice");
    ("network-proxy/src/jwt_grant_tests.rs", "a_held_bearer_checks_only_its_issuing_grant");
    ("network-proxy/src/jwt_grant_tests.rs", "invalidation_during_an_invalid_issuer_response_cannot_retry_it");
    ("network-proxy/src/jwt_grant_tests.rs", "refresh_accepts_reordered_nested_claims_and_keeps_the_guest_alias");
    ("network-proxy/src/jwt_grant_tests.rs", "rotation_cannot_change_hidden_authority_or_fall_back_to_an_old_bearer");
    ("network-proxy/src/jwt_presentation_tests.rs", "guest_alias_has_only_requested_claims_and_a_fresh_unusable_signature");
    ("network-proxy/src/jwt_presentation_tests.rs", "refresh_may_change_time_and_token_id_but_preserves_hidden_authority");
    ("network-proxy/src/jwt_presentation_tests.rs", "malformed_compact_tokens_and_invalid_validity_windows_are_rejected");
    ("network-proxy/src/jwt_presentation_tests.rs", "private_wire_keys_cannot_manufacture_claims_or_hide_duplicates");
    ("network-proxy/src/jwt_presentation_tests.rs", "stable_claims_reject_ambiguous_numbers_and_keys_at_any_depth");
    ("network-proxy/src/jwt_presentation_tests.rs", "unusable_or_temporal_disclosures_cannot_produce_an_alias");
    ("network-proxy/src/mitm_forwarding_jwt_tests.rs", "refreshes_jwt_only_for_its_attached_https_resource");
    ("network-proxy/src/mitm_forwarding_jwt_tests.rs", "revoking_grant_during_resource_tls_handshake_sends_no_http_bytes");
    ("network-proxy/src/mitm_forwarding_jwt_tests.rs", "reloading_policy_during_resource_tls_handshake_sends_no_http_bytes");
    ("network-proxy/src/mitm_forwarding_tests.rs", "reviews_each_request_on_the_same_tls_tunnel");
    ("network-proxy/src/mitm_forwarding_tests.rs", "forwards_aoss_payload_hashes_and_signatures_over_tls");
    ("network-proxy/src/mitm_forwarding_tests.rs", "signs_only_supported_http1_requests_for_an_http2_origin");
    ("network-proxy/src/mitm_forwarding_tests.rs", "drained_signed_bodies_release_capacity_before_response_headers");
    ("network-proxy/src/mitm_forwarding_tests.rs", "forwards_substituted_body_before_signing");
    ("network-proxy/src/mitm_tests.rs", "mitm_policy_blocks_disallowed_method_and_records_telemetry");
    ("network-proxy/src/mitm_tests.rs", "mitm_policy_rejects_host_mismatch");
    ("network-proxy/src/mitm_tests.rs", "mitm_policy_rechecks_local_private_target_after_connect");
    ("network-proxy/src/mitm_tests.rs", "mitm_policy_rechecks_dns_for_approved_unallowlisted_host");
    ("network-proxy/src/mitm_tests.rs", "mitm_policy_allows_matching_hooked_write_in_full_mode");
    ("network-proxy/src/mitm_tests.rs", "mitm_policy_enforces_brokered_aliases_without_blocking_unrelated_credentials");
    ("network-proxy/src/mitm_tests.rs", "mitm_policy_checks_configured_credential_aliases_at_the_request_destination");
    ("network-proxy/src/mitm_tests.rs", "mitm_policy_blocks_encoded_path_traversal_for_repository_allowlist");
    ("network-proxy/src/mitm_tests.rs", "mitm_policy_blocks_matching_hooked_write_in_limited_mode");
    ("network-proxy/src/mitm_tests.rs", "mitm_policy_records_hook_denials_in_full_mode");
    ("network-proxy/src/mitm_tests.rs", "request_credentials_apply_hook_after_brokerage");
    ("network-proxy/src/proxy/managed_routing_tests.rs", "dedicated_listeners_preserve_http_and_socks_policy_without_restricted_tokens");
    ("network-proxy/src/proxy/managed_routing_tests.rs", "executor_policy_never_opens_a_local_ca_or_listeners");
    ("network-proxy/src/remote_config_tests.rs", "optional_socket_policy_preserves_input_and_resolves_at_remote_boundary");
    ("network-proxy/src/remote_config_tests.rs", "round_trip_preserves_supported_effective_settings");
    ("network-proxy/src/remote_config_tests.rs", "rejects_unsupported_configuration");
    ("network-proxy/src/remote_config_tests.rs", "accepts_unsupported_configuration_when_proxy_is_disabled");
    ("network-proxy/src/remote_config_tests.rs", "rejects_external_ca_even_when_proxy_is_disabled");
    ("network-proxy/src/remote_config_tests.rs", "launch_config_materializes_audit_and_execution_attribution");
    ("network-proxy/src/remote_config_tests.rs", "remote_credential_mappings_follow_the_environment_and_broker_config");
    ("network-proxy/src/remote_config_tests.rs", "policy_decision_callback_timeout_round_trips");
    ("network-proxy/src/remote_config_tests.rs", "local_binding_is_resolved_for_each_executor");
    ("network-proxy/src/upstream_tests.rs", "mitm_upstream_client_trusts_startup_custom_ca");
    ("network-proxy/src/upstream_tests.rs", "private_ip_upstream_routing_is_opt_in");
    ("network-proxy/src/upstream_tests.rs", "tool_call_header_is_scoped_to_the_configured_upstream_and_execution");
    ("network-proxy/src/upstream_tests.rs", "direct_and_other_proxy_requests_strip_tool_call_headers");
    ("network-proxy/src/upstream_tests.rs", "split_upstreams_attribute_only_the_selected_hop_regardless_of_origin_port");
    ("network-proxy/src/windows_proxy_ingress_tests.rs", "selects_exactly_one_registered_route");
    ("network-proxy/src/windows_proxy_ingress_tests.rs", "rejects_missing_or_ambiguous_registered_routes");
    ("network-proxy/src/windows_tcp_attribution_tests.rs", "parses_owner_table_and_matches_reversed_client_tuple");
    ("network-proxy/src/windows_tcp_attribution_tests.rs", "rejects_multiple_matching_owner_rows");
    ("network-proxy/src/windows_tcp_attribution_tests.rs", "rejects_truncated_owner_table");
    ("network-proxy/src/windows_tcp_attribution_tests.rs", "resolves_loopback_connection_to_current_process");
    ("windows-sandbox-rs/src/unified_exec/tests.rs", "restricted_token_rejects_managed_network_before_spawn");
    ("windows-sandbox-rs/src/unified_exec/tests.rs", "legacy_non_tty_cmd_emits_output");
    ("windows-sandbox-rs/src/unified_exec/tests.rs", "elevated_non_tty_cmd_forwards_env_output_and_exit");
    ("windows-sandbox-rs/src/unified_exec/tests.rs", "registered_non_tty_cmd_forwards_env_output_and_exit");
    ("windows-sandbox-rs/src/unified_exec/tests.rs", "legacy_non_tty_cmd_rejects_deny_read_overrides");
    ("windows-sandbox-rs/src/unified_exec/tests.rs", "legacy_non_tty_powershell_interrupt_terminates_process");
    ("windows-sandbox-rs/src/unified_exec/tests.rs", "finish_driver_spawn_keeps_stdin_open_when_requested");
    ("windows-sandbox-rs/src/unified_exec/tests.rs", "finish_driver_spawn_closes_stdin_when_not_requested");
    ("windows-sandbox-rs/src/unified_exec/tests.rs", "runner_stdin_writer_sends_close_stdin_after_input_eof");
    ("windows-sandbox-rs/src/unified_exec/tests.rs", "runner_resizer_sends_resize_frame");
    ("windows-sandbox-rs/src/unified_exec/tests.rs", "legacy_capture_emits_output_and_preserves_descendant_after_normal_exit");
    ("windows-sandbox-rs/src/unified_exec/tests.rs", "legacy_workspace_write_delete_is_limited_to_writable_roots");
    ("windows-sandbox-rs/src/unified_exec/tests.rs", "legacy_capture_cancellation_terminates_descendants_without_timeout");
    ("windows-sandbox-rs/src/unified_exec/tests.rs", "legacy_tty_job_terminates_and_preserves_descendants");
    ("windows-sandbox-rs/src/unified_exec/tests.rs", "legacy_tty_powershell_emits_output_and_accepts_input");
    ("windows-sandbox-rs/src/unified_exec/tests.rs", "legacy_tty_cmd_emits_output_and_accepts_input");
    ("utils/pty/src/tests.rs", "pty_python_repl_emits_output_and_exits");
    ("utils/pty/src/tests.rs", "pipe_process_round_trips_stdin");
    ("utils/pty/src/tests.rs", "pipe_process_detaches_from_parent_session");
    ("utils/pty/src/tests.rs", "pipe_and_pty_share_interface");
    ("utils/pty/src/tests.rs", "pipe_drains_stderr_without_stdout_activity");
    ("utils/pty/src/tests.rs", "pipe_process_can_expose_split_stdout_and_stderr");
    ("utils/pty/src/tests.rs", "driver_backed_process_can_expose_split_stdout_and_stderr");
    ("utils/pty/src/tests.rs", "driver_backed_interrupt_terminates_once");
    ("utils/pty/src/tests.rs", "driver_backed_process_can_resize_via_resizer_hook");
    ("utils/pty/src/tests.rs", "driver_backed_process_drains_output_that_arrives_after_exit_signal");
    ("utils/pty/src/tests.rs", "pipe_terminate_aborts_detached_readers");
    ("utils/pty/src/tests.rs", "pipe_terminate_reaps_child");
    ("utils/pty/src/tests.rs", "pipe_drop_reaps_child");
    ("utils/pty/src/tests.rs", "pty_spawn_without_io_driver_returns_error");
    ("utils/pty/src/tests.rs", "pty_terminate_allows_runtime_shutdown_with_detached_child");
    ("utils/pty/src/tests.rs", "pty_drop_allows_runtime_shutdown_with_detached_child");
    ("utils/pty/src/tests.rs", "pty_preserving_fds_terminate_allows_runtime_shutdown_with_detached_child");
    ("utils/pty/src/tests.rs", "pty_preserving_fds_drop_allows_runtime_shutdown_with_detached_child");
    ("utils/pty/src/tests.rs", "pty_terminate_allows_runtime_shutdown_with_full_output_channel");
    ("utils/pty/src/tests.rs", "pty_dropped_output_receiver_keeps_draining_child");
    ("utils/pty/src/tests.rs", "pty_close_stdin_preserves_large_input_and_delivers_eof");
    ("utils/pty/src/tests.rs", "pty_terminate_reaps_child_when_waiter_is_queued");
    ("utils/pty/src/tests.rs", "pty_rejects_invalid_working_directory");
    ("utils/pty/src/tests.rs", "pty_with_dispatch_name_uses_child_cwd_and_path");
    ("utils/pty/src/tests.rs", "pty_attachments_preserve_shell_environment_and_signal_status");
    ("utils/pty/src/tests.rs", "pty_terminate_kills_background_children_in_same_process_group");
    ("utils/pty/src/tests.rs", "pty_spawn_can_preserve_inherited_fds");
    ("utils/pty/src/tests.rs", "pty_preserving_inherited_fds_keeps_python_repl_running");
    ("utils/pty/src/tests.rs", "pty_spawn_with_inherited_fds_reports_exec_failures");
    ("utils/pty/src/tests.rs", "pty_spawn_with_inherited_fds_supports_resize");
    ("utils/pty/src/tests.rs", "pipe_spawn_no_stdin_can_preserve_inherited_fds");
  ]

let goldens_unique goldens =
  List.length (List.sort_uniq compare goldens) = List.length goldens

(* ---- 12. differential scan extension 240-279 ---- *)

type scan_entry = {
  scan_id : int;
  scan_surface : string;
  scan_upstream : string;
  scan_module : string;
}

let differential_surfaces_proxy_upstream : scan_entry list =
  [
    { scan_id = 240; scan_surface = "credential destination parse scheme wildcard port path"; scan_upstream = "network-proxy/src/credential_broker/destination.rs"; scan_module = "codex_credential_broker_policy" };
    { scan_id = 241; scan_surface = "credential file route https exact origin bounds"; scan_upstream = "network-proxy/src/credential_broker/destination.rs"; scan_module = "codex_credential_broker_policy" };
    { scan_id = 242; scan_surface = "github provider hosts prefixes enterprise binding"; scan_upstream = "network-proxy/src/credential_broker/providers/github.rs"; scan_module = "codex_credential_broker_policy" };
    { scan_id = 243; scan_surface = "openai provider prefixes watermark host binding"; scan_upstream = "network-proxy/src/credential_broker/providers/openai.rs"; scan_module = "codex_credential_broker_policy" };
    { scan_id = 244; scan_surface = "shaped dummy marker target length"; scan_upstream = "network-proxy/src/credential_broker/providers.rs"; scan_module = "codex_credential_broker_policy" };
    { scan_id = 245; scan_surface = "github basic bearer token header translation"; scan_upstream = "network-proxy/src/credential_broker/providers/github.rs"; scan_module = "codex_credential_broker_policy" };
    { scan_id = 246; scan_surface = "replacement spans longest overlap render masked"; scan_upstream = "network-proxy/src/credential_broker/replacement.rs"; scan_module = "codex_credential_broker_policy" };
    { scan_id = 247; scan_surface = "generated alias digest dummy ranges"; scan_upstream = "network-proxy/src/credential_broker/replacement.rs"; scan_module = "codex_credential_broker_policy" };
    { scan_id = 248; scan_surface = "credential file routes count bytes duplicate placeholder"; scan_upstream = "network-proxy/src/credential_broker/file_routes.rs"; scan_module = "codex_credential_broker_policy" };
    { scan_id = 249; scan_surface = "context text field identity scan budget bounds"; scan_upstream = "network-proxy/src/credential_broker/context_text.rs"; scan_module = "codex_credential_broker_policy" };
    { scan_id = 250; scan_surface = "captured output pipe ranges omission merge"; scan_upstream = "network-proxy/src/credential_broker/context_text/process_output.rs"; scan_module = "codex_credential_broker_policy" };
    { scan_id = 251; scan_surface = "configured provider regex dummy environment key bounds"; scan_upstream = "network-proxy/src/credential_broker/configured.rs"; scan_module = "codex_credential_broker_policy" };
    { scan_id = 252; scan_surface = "jwt presentation disclosed scalar claims bounds"; scan_upstream = "network-proxy/src/jwt_presentation.rs"; scan_module = "codex_credential_broker_policy" };
    { scan_id = 253; scan_surface = "jwt grant generation revoke refresh admission"; scan_upstream = "network-proxy/src/jwt_grant.rs"; scan_module = "codex_credential_broker_policy" };
    { scan_id = 254; scan_surface = "upstream proxy env precedence protocol filter"; scan_upstream = "network-proxy/src/upstream.rs"; scan_module = "codex_proxy_upstream_policy" };
    { scan_id = 255; scan_surface = "upstream non-public target private ip bypass"; scan_upstream = "network-proxy/src/upstream.rs"; scan_module = "codex_proxy_upstream_policy" };
    { scan_id = 256; scan_surface = "tool call attribution endpoint protocol match"; scan_upstream = "network-proxy/src/upstream.rs"; scan_module = "codex_proxy_upstream_policy" };
    { scan_id = 257; scan_surface = "policy constraints enabled mode boolean ceilings"; scan_upstream = "network-proxy/src/state.rs"; scan_module = "codex_proxy_upstream_policy" };
    { scan_id = 258; scan_surface = "allowed denied domain expansion constraint arms"; scan_upstream = "network-proxy/src/state.rs"; scan_module = "codex_proxy_upstream_policy" };
    { scan_id = 259; scan_surface = "brokerage created proxy default allowlist"; scan_upstream = "network-proxy/src/state.rs"; scan_module = "codex_proxy_upstream_policy" };
    { scan_id = 260; scan_surface = "remote config mitm credential refusal masking normalize"; scan_upstream = "network-proxy/src/remote_config.rs"; scan_module = "codex_proxy_upstream_policy" };
    { scan_id = 261; scan_surface = "remote broker cache key environment conversation"; scan_upstream = "network-proxy/src/remote_config.rs"; scan_module = "codex_proxy_upstream_policy" };
    { scan_id = 262; scan_surface = "standalone config normalize unknown field strict"; scan_upstream = "network-proxy/src/config/standalone.rs"; scan_module = "codex_proxy_upstream_policy" };
    { scan_id = 263; scan_surface = "native certs platform file dir tables dedupe"; scan_upstream = "network-proxy/src/native_certs.rs"; scan_module = "codex_proxy_upstream_policy" };
    { scan_id = 264; scan_surface = "brokered tunnel tls http opaque classification"; scan_upstream = "network-proxy/src/brokered_tunnel.rs"; scan_module = "codex_proxy_upstream_policy" };
    { scan_id = 265; scan_surface = "brokered tunnel upgrade h2c response admission"; scan_upstream = "network-proxy/src/brokered_tunnel.rs"; scan_module = "codex_proxy_upstream_policy" };
    { scan_id = 266; scan_surface = "connection lifecycle cancel shutdown listener drain"; scan_upstream = "network-proxy/src/connection_lifecycle/scope.rs"; scan_module = "codex_proxy_upstream_policy" };
    { scan_id = 267; scan_surface = "windows tcp owner row unique client pid"; scan_upstream = "network-proxy/src/windows_tcp_attribution.rs"; scan_module = "codex_proxy_upstream_policy" };
    { scan_id = 268; scan_surface = "windows proxy ingress route sid uniqueness"; scan_upstream = "network-proxy/src/windows_proxy_ingress.rs"; scan_module = "codex_proxy_upstream_policy" };
    { scan_id = 269; scan_surface = "mitm hook config validate schemes methods paths body"; scan_upstream = "network-proxy/src/mitm_hook.rs"; scan_module = "codex_proxy_upstream_policy" };
    { scan_id = 270; scan_surface = "mitm hook pattern literal glob matcher evaluation"; scan_upstream = "network-proxy/src/mitm_hook.rs"; scan_module = "codex_proxy_upstream_policy" };
    { scan_id = 271; scan_surface = "mitm jwt binding guest alias single authorization"; scan_upstream = "network-proxy/src/mitm_hook.rs"; scan_module = "codex_proxy_upstream_policy" };
    { scan_id = 272; scan_surface = "credential broker test goldens registry"; scan_upstream = "network-proxy/src/credential_broker_tests.rs"; scan_module = "codex_proxy_upstream_policy" };
    { scan_id = 273; scan_surface = "jwt grant presentation test goldens registry"; scan_upstream = "network-proxy/src/jwt_grant_tests.rs"; scan_module = "codex_proxy_upstream_policy" };
    { scan_id = 274; scan_surface = "mitm forwarding test goldens registry"; scan_upstream = "network-proxy/src/mitm_tests.rs"; scan_module = "codex_proxy_upstream_policy" };
    { scan_id = 275; scan_surface = "upstream remote config test goldens registry"; scan_upstream = "network-proxy/src/upstream_tests.rs"; scan_module = "codex_proxy_upstream_policy" };
    { scan_id = 276; scan_surface = "guardian history test goldens registry"; scan_upstream = "guardian-context/src/history.rs"; scan_module = "codex_proxy_upstream_policy" };
    { scan_id = 277; scan_surface = "windows unified exec test goldens registry"; scan_upstream = "windows-sandbox-rs/src/unified_exec/tests.rs"; scan_module = "codex_proxy_upstream_policy" };
    { scan_id = 278; scan_surface = "pty test goldens registry"; scan_upstream = "utils/pty/src/tests.rs"; scan_module = "codex_proxy_upstream_policy" };
    { scan_id = 279; scan_surface = "filename naming scan resident no serial index non-semantic names"; scan_upstream = "occx/lib/sandbox/COVERAGE.md"; scan_module = "codex_proxy_upstream_policy" };
  ]

let differential_proxy_upstream_count =
  List.length differential_surfaces_proxy_upstream

let differential_proxy_upstream_ids_unique =
  goldens_unique
    (List.map
       (fun entry -> (string_of_int entry.scan_id, entry.scan_surface))
       differential_surfaces_proxy_upstream)

let differential_proxy_upstream_nonempty =
  List.for_all
    (fun entry ->
      entry.scan_surface <> "" && entry.scan_upstream <> ""
      && entry.scan_module <> "")
    differential_surfaces_proxy_upstream

(* Resident filename-naming scan: every sandbox module name
   must be a semantic class/module name -- no round/serial/
   index suffixes and no non-semantic suffixes (tail, longtail,
   extra, edges, corners, live, misc, deep, part, v-number).
   Re-checked every round; this predicate is the executable
   form registered as scan entry 279. *)
let filename_has_non_semantic_suffix name =
  let base =
    if ends_with ~suffix:".ml" name then
      String.sub name 0 (String.length name - 3)
    else if ends_with ~suffix:".mli" name then
      String.sub name 0 (String.length name - 4)
    else name
  in
  let parts = String.split_on_char '_' base in
  let has_digit s =
    let rec go i =
      i < String.length s
      && ((s.[i] >= '0' && s.[i] <= '9') || go (i + 1))
    in
    go 0
  in
  List.exists
    (fun part ->
      List.mem part
        [ "tail"; "longtail"; "extra"; "edges"; "corners"; "live";
          "misc"; "deep"; "part"; "round"; "precision" ]
      || (String.length part > 1 && part.[0] = 'r'
          && has_digit part
          && (let rec digits i =
                i >= String.length part
                || ((part.[i] >= '0' && part.[i] <= '9')
                    && digits (i + 1))
              in
              digits 1))
      || (String.length part > 1 && part.[0] = 'v'
          && has_digit part
          && (let rec digits i =
                i >= String.length part
                || ((part.[i] >= '0' && part.[i] <= '9')
                    && digits (i + 1))
              in
              digits 1))
      || (part <> "" && has_digit part
          && (let rec digits i =
                i >= String.length part
                || ((part.[i] >= '0' && part.[i] <= '9')
                    && digits (i + 1))
              in
              digits 0)))
    parts

let sandbox_module_filenames =
  [
    "codex_approval"; "codex_bwrap"; "codex_credential_broker_policy";
    "codex_daemon_remote_spawn"; "codex_dangerous_command";
    "codex_differential_goldens"; "codex_domain_matcher";
    "codex_embedded_assets"; "codex_execpolicy";
    "codex_execpolicy_check_migration";
    "codex_guardian_context_preparation"; "codex_guardian_review";
    "codex_guardian_session"; "codex_guardian_transcript";
    "codex_helper_stage_order"; "codex_linux_helper_mounts";
    "codex_linux_managed_proxy_routing"; "codex_linux_sandbox";
    "codex_local_process"; "codex_managed_tcp_stack";
    "codex_mount_planner"; "codex_mount_projection_policy";
    "codex_network_proxy"; "codex_network_proxy_request_policy";
    "codex_permission_profile"; "codex_platform_effect_plans";
    "codex_platform_exec"; "codex_platform_host";
    "codex_platform_spawn"; "codex_platform_spawn_pipeline";
    "codex_policy_proxy_test_fixtures"; "codex_proxy_attribution";
    "codex_proxy_upstream_policy"; "codex_pty_spawn_helper";
    "codex_sandbox_effect_interpreter";
    "codex_sandbox_golden_expectations"; "codex_sandbox_integrity";
    "codex_sandbox_launch"; "codex_sandbox_manager";
    "codex_sandbox_policy"; "codex_sandbox_selftest";
    "codex_sandbox_summary_debug_service"; "codex_seatbelt_windows";
    "codex_seccomp"; "codex_seccomp_domain_policy";
    "codex_session_spawn"; "codex_shell_lowering";
    "codex_shell_snapshot"; "codex_spawn_exec";
    "codex_starlark_value_semantics"; "codex_synthetic_registry";
    "codex_test_function_registry";
    "codex_windows_sandbox_service_lifecycle";
    "codex_windows_unified_exec_shell";
  ]

let filename_naming_scan_hold =
  List.for_all
    (fun name -> not (filename_has_non_semantic_suffix name))
    sandbox_module_filenames

(* ---- 13. pure hold checks (compile-checked) ---- *)

let proxy_upstream_policy_hold =
  differential_proxy_upstream_count = 40
  && differential_proxy_upstream_ids_unique
  && differential_proxy_upstream_nonempty
  && filename_naming_scan_hold
  && List.length proxy_upstream_goldens = 230
  && goldens_unique proxy_upstream_goldens
  && classify_tunnel_prefix
       { brokered_tls = true; brokered_http = true }
       "\022\003\001\000\128"
     = Tunnel_tls
  && classify_tunnel_prefix
       { brokered_tls = true; brokered_http = true }
       "GET / HTTP/1.1\r\n"
     = Tunnel_http
  && classify_tunnel_prefix
       { brokered_tls = false; brokered_http = false }
       "GET / HTTP/1.1\r\n"
     = Tunnel_opaque
  && network_mode_rank Network_limited < network_mode_rank Network_full
  && standalone_normalize_mitm ~mitm:false ~mode:Network_limited
       ~mitm_hook_count:0
  && glob_match "/v1/*" "/v1/models"
  && not (glob_match "/v1/*" "/v2/models")
