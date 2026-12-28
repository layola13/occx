(* Proxy state-constraints / attribution / secret-substitution
   boundary semantics, completeness deepening round 80
   (sandbox line).

   Upstream: network-proxy/src/state.rs, attribution.rs and
   secret_substitution.rs (+ policy.rs DomainPattern constraint
   algebra and config.rs effective domain/socket entries) at
   52baeae.  Earlier rounds transcribed these into
   Codex_proxy_state_secret_context_semantics,
   Codex_proxy_attribution, Codex_proxy_config_dial_policy and
   Codex_seccomp_domain_policy; this round re-embodies the
   boundary algebra under upstream names, cross-checking the
   production copies.  No socket is opened, no frame is read
   from a stream and no secret is resolved from the host.
   platform_verified = false.

   52 bodies: state build/validate 18, attribution 14, secret
   substitution 20.

   Production fail-open deviations fixed this round:
   (1) The seccomp-domain-policy constraint pattern parse only
   normalized spellings, so junk subdomains ("foo bar.example.com",
   "a/b.example.com", ends-in-number "1.2.3.4.5") read as inside
   a managed **.example.com allowlist where UrlHost::parse
   fails upstream and the domain collapses to empty; it now
   mirrors parse_domain_for_constraints (bracket unwrap,
   */?/% verbatim, WHATWG IPv4, bracketed IPv6 display,
   forbidden host code points fail to empty).
   (2) The config-dial-policy domain_entries filtered raw
   entries, so an allow+deny duplicate pattern appeared in
   allowed_domains and entered the allow set and the managed
   constraint comparison as allowed; it now reads
   effective_entries (deny wins exact duplicates, first-seen
   order), like the runtime/request-policy copies fixed in
   round 78.
   (3) The same copy's allow_unix_sockets filtered the raw
   list, so an allow+deny duplicate path still read as
   allowed where upstream entries is a BTreeMap; last write
   wins per exact path, sorted iteration.
   (4) Attribution truncated frames read as InvalidData where
   read_exact EOF is UnexpectedEof ("failed to fill whole
   buffer"), and for_environment_id dropped the base execution
   id that ..self.clone() retains upstream; both fixed.

   Upstream allowances kept exactly, never tightened: a
   brokerage-created proxy gets the global "*" allowlist only
   when neither config nor constraints name allowed domains,
   allowlist expansion Some(true) tolerates required entries
   overridden by config denials, an absent attribution frame
   (non-NUL first byte) binds the environment state, a token
   bound to no expected environment passes, identity
   content-encoding (any case, comma list) supports body
   substitution, placeholders may be any opaque ASCII, and a
   secret equal to max_body_bytes compiles.  Registered
   subset: rama Uri/HeaderValue validity, IDNA/punycode,
   stream timing and secret-store contents enter as host
   inputs; HashSet missing-entry order is sorted here.
   ococ overlap registered only: ococ has no network-proxy
   state/attribution/substitution code to reuse. *)

let platform_verified = false

module St = Codex_proxy_state_secret_context_semantics
module At = Codex_proxy_attribution
module Cfg = Codex_proxy_config_dial_policy
module Sec = Codex_seccomp_domain_policy

let contains_sub s sub =
  let ls = String.length s and ln = String.length sub in
  let rec go i =
    i + ln <= ls && (String.sub s i ln = sub || go (i + 1))
  in
  ln = 0 || go 0

(* ---- state.rs build_policy_state / validate (18) ---- *)

let network_mode_rank = function Cfg.Limited -> 0 | Cfg.Full -> 1

let constraint_error_display field_name candidate allowed =
  Printf.sprintf "invalid value for %s: %s (allowed %s)" field_name
    candidate allowed

let brokerage_created_proxy ~credential_broker ~enabled =
  credential_broker && not enabled

let brokerage_created_default_allowlist ~created ~config_allowed
    ~constraint_allowed =
  created && config_allowed = None && constraint_allowed = None

let transparent_tcp_gate ~transparent_tcp ~enabled ~enable_socks5 =
  (not transparent_tcp) || (enabled && enable_socks5)

let credential_broker_mitm_gate ~credential_broker ~mitm =
  (not credential_broker) || mitm

let mitm_ca_gate ~mitm_ca_present ~mitm =
  (not mitm_ca_present) || mitm

(* effective_entries: deny wins exact duplicates, first-seen. *)
let effective_domain_entries entries =
  let order =
    List.fold_left
      (fun acc (pattern, _) ->
        if List.mem pattern acc then acc else acc @ [ pattern ])
      [] entries
  in
  List.map
    (fun pattern ->
      ( pattern,
        if
          List.exists
            (fun (p, permission) ->
              p = pattern && permission = Cfg.Deny_domain)
            entries
        then Cfg.Deny_domain
        else Cfg.Allow_domain ))
    order

let domain_entries entries permission =
  let selected =
    List.filter_map
      (fun (pattern, effective) ->
        if effective = permission then Some pattern else None)
      (effective_domain_entries entries)
  in
  if selected = [] then None else Some selected

(* BTreeMap socket entries: last wins, sorted paths. *)
let allow_unix_sockets entries =
  let collapsed =
    List.fold_left
      (fun acc (path, permission) ->
        (path, permission) :: List.remove_assoc path acc)
      [] entries
  in
  List.filter_map
    (fun (path, permission) ->
      if permission = Cfg.Allow_socket then Some path else None)
    (List.sort (fun (a, _) (b, _) -> String.compare a b) collapsed)

let bool_constraint_violated ~candidate ~max_allowed =
  candidate && not max_allowed

let all_unix_sockets_allowed ~constraint_value ~constraint_sockets =
  match constraint_value with
  | Some value -> value
  | None -> constraint_sockets = None

let lower_set entries =
  List.sort_uniq String.compare (List.map String.lowercase_ascii entries)

(* allowlist expansion Some(true): required entries missing
   from the candidate and not overridden by config denials. *)
let allowlist_expansion_missing ~required ~candidate ~denied =
  let candidate_set = lower_set candidate in
  let denied_set = lower_set denied in
  List.filter
    (fun entry ->
      (not (List.mem entry candidate_set))
      && not (List.mem entry denied_set))
    (lower_set required)

(* allowlist expansion Some(false): exact set equality against
   required minus denied overrides. *)
let allowlist_exact_matches ~required ~candidate ~denied =
  lower_set candidate
  = List.filter
      (fun entry -> not (List.mem entry (lower_set denied)))
      (lower_set required)

(* allowlist expansion None: every candidate pattern must be
   allowed by some managed pattern (policy.rs algebra). *)
let allowlist_subset_of_managed ~managed ~candidate =
  let managed_patterns =
    List.map Sec.parse_domain_pattern_for_constraints managed
  in
  List.for_all
    (fun entry ->
      let candidate_pattern =
        Sec.parse_domain_pattern_for_constraints entry
      in
      List.exists
        (fun pattern -> Sec.domain_pattern_allows pattern candidate_pattern)
        managed_patterns)
    candidate

let denylist_missing ~required ~candidate =
  let candidate_set = lower_set candidate in
  List.filter
    (fun entry -> not (List.mem entry candidate_set))
    (lower_set required)

let unix_socket_subset ~allowed ~candidate =
  List.for_all (fun entry -> List.mem entry allowed) candidate

let global_wildcard_rejected patterns =
  List.exists
    Codex_domain_matcher.is_global_wildcard_domain_pattern patterns

(* ---- attribution.rs (14) ---- *)

let proxy_attribution_token_env_key = "CODEX_NETWORK_PROXY_ATTRIBUTION"
let attribution_frame_magic = "\000CDXPXY1"
let max_attribution_token_len = 128
let attribution_frame_timeout_secs = 3.0

let attribution_token_length_valid len =
  len > 0 && len <= max_attribution_token_len

let write_attribution_frame token =
  let len = String.length token in
  if not (attribution_token_length_valid len) then
    Error "invalid network proxy attribution token length"
  else
    Ok
      (attribution_frame_magic
      ^ String.make 1 (Char.chr ((len lsr 8) land 0xff))
      ^ String.make 1 (Char.chr (len land 0xff))
      ^ token)

type frame_read =
  | Frame_absent
  | Frame_token of string
  | Frame_error of string * string (* kind, message *)

let read_attribution_frame ~peeked ~timed_out =
  match At.read_attribution_token ~peeked ~timed_out with
  | Ok (None, _) -> Frame_absent
  | Ok (Some token, _) -> Frame_token token
  | Error error ->
      Frame_error
        (At.attribution_error_kind error, At.attribution_error_message error)

let bind_decision registry ~token ~expected_environment_id =
  match
    At.bind_connection_attribution registry ~token
      ~expected_environment_id
  with
  | Ok bound -> Ok bound.At.bound_environment_id
  | Error error -> Error (At.attribution_error_message error)

(* ---- secret_substitution.rs (20) ---- *)

let max_substitution_search_bytes = 256 * 1024 * 1024
let https_port = 443
let default_max_body_bytes = 8 * 1024 * 1024
let max_substitution_occurrences = 65_536
let substitution_read_timeout_secs = 30

let placeholder_valid placeholder =
  let len = String.length placeholder in
  len >= 16 && len <= 256
  && String.for_all (fun ch -> Char.code ch < 128) placeholder

let bindings_overlap placeholders =
  let rec go seen = function
    | [] -> false
    | placeholder :: rest ->
        List.exists
          (fun previous ->
            contains_sub previous placeholder
            || contains_sub placeholder previous)
          seen
        || go (placeholder :: seen) rest
  in
  go [] placeholders

let substitution_config_bounds_valid ~port ~max_body_bytes ~bindings =
  port > 0 && port <= 65_535 && max_body_bytes >= 0
  && max_body_bytes <= 16 * 1024 * 1024
  && bindings >= 1 && bindings <= 32

let secret_source_valid = function
  | St.Secret_env_var name ->
      name <> "" && not (contains_sub name "=")
      && not (contains_sub name "\000")
  | St.Secret_file path ->
      String.length path > 0 && path.[0] = '/'

let identity_encoding_supported values =
  List.for_all
    (fun value ->
      match value with
      | None -> false
      | Some value ->
          List.for_all
            (fun coding ->
              String.lowercase_ascii (String.trim coding) = "identity")
            (String.split_on_char ',' value))
    values

let integrity_header_present names =
  List.exists
    (fun name ->
      let name = String.lowercase_ascii name in
      List.mem name
        [ "content-md5"; "digest"; "content-digest"; "repr-digest";
          "x-amz-content-sha256"; "trailer"; "x-amz-trailer";
          "x-amz-decoded-content-length" ]
      || (String.length name >= 15
          && String.sub name 0 15 = "x-amz-checksum-"))
    names

let apply_scheme_port_gate ~scheme ~port ~configured_port =
  scheme = Some "https"
  && (match port with Some value -> value | None -> 443)
     = configured_port

(* Search work: every window charged its full placeholder
   length, checked arithmetic, 256 MiB cap. *)
let search_work_within_limit ~body_len ~placeholder_lens =
  let work =
    List.fold_left
      (fun acc placeholder_len ->
        match acc with
        | None -> None
        | Some total ->
            let windows = max 0 (body_len - (placeholder_len - 1)) in
            let charge = windows * placeholder_len in
            if charge < 0 || total > max_int - charge then None
            else Some (total + charge))
      (Some 0) placeholder_lens
  in
  match work with
  | Some total -> total <= max_substitution_search_bytes
  | None -> false

let occurrences_within_limit count = count <= max_substitution_occurrences

let expanded_size_within_limit ~size ~max_body_bytes =
  size <= max_body_bytes

(* ---- negative / constraint probes ---- *)

type probe = { probe_name : string; probe_passed : bool }

let ops_ok : St.state_ops =
  { St.op_validate_mitm_hook_config = (fun _ -> Ok ());
    St.op_compile_mitm_hooks = (fun _ -> Ok []) }

let cfg_with domains =
  { Cfg.default_proxy_config with Cfg.cfg_domains = domains }

let entry pattern permission =
  { Cfg.entry_pattern = pattern; Cfg.entry_permission = permission }

let validate config constraints =
  St.validate_policy_against_constraints ops_ok config constraints

let validate_error_contains config constraints needle =
  match validate config constraints with
  | Error error ->
      contains_sub (St.constraint_error_display error) needle
  | Ok () -> false

let placeholder = "PLACEHOLDER-0123456789abcdef"
let placeholder_b = "OTHERPLACEHOLDER-0123456789"

let substitution_config ?(port = 443) ?(max_body_bytes = 1024)
    replacements : St.body_secret_substitution_config =
  { St.substitution_replacements = replacements;
    St.substitution_port = port;
    St.substitution_max_body_bytes = max_body_bytes }

let replacement placeholder secret : St.body_secret_replacement =
  { St.replacement_placeholder = placeholder;
    St.replacement_secret = secret }

let compiled_ok config =
  match
    St.body_secret_substitution_config_compile
      ~env:(fun _ -> Some "s3cr3t-value")
      ~file:(fun _ -> Ok "s3cr3t-value") config
  with
  | Ok compiled -> Some compiled
  | Error _ -> None

let apply_req ?(scheme = Some "https") ?(port = None) ?(headers = [])
    ?(original = None) ?(trailers = false) body : St.substitution_request =
  { St.sub_scheme = scheme; St.sub_port = port;
    St.sub_headers = headers;
    St.sub_original_headers_supported = original;
    St.sub_body = body; St.sub_trailers = trailers }

let apply_ops : St.substitution_ops =
  { St.op_reserve_body = (fun () -> Ok ());
    St.op_collect_body = (fun body _ -> Ok (body, false)) }

let apply_error_contains compiled req needle =
  match St.body_secret_substitution_apply apply_ops compiled req with
  | Error message -> contains_sub message needle
  | Ok _ -> false

let frame_of token =
  match At.write_attribution_frame token with
  | Ok frame -> frame
  | Error _ -> assert false

let negative_probes =
  let dup_domains =
    cfg_with
      (Some
         [ entry "x.example" Cfg.Allow_domain;
           entry "x.example" Cfg.Deny_domain ])
  in
  let dup_domains_rev =
    cfg_with
      (Some
         [ entry "x.example" Cfg.Deny_domain;
           entry "x.example" Cfg.Allow_domain ])
  in
  let managed =
    { St.default_constraints with
      St.constraint_allowed_domains = Some [ "**.example.com" ] }
  in
  let registry =
    At.attribution_registry_create ~base_environment_id:"base-env"
      ~base_execution_id:"base-exec" ()
  in
  let registered =
    At.register_execution registry ~token:"tok-1"
      ~environment_id:"env-1" ~execution_id:"exec-1"
  in
  let compiled =
    compiled_ok
      (substitution_config
         [ replacement placeholder (St.Secret_env_var "SECRET_ENV") ])
  in
  let compiled = match compiled with Some c -> c | None -> assert false in
  [ { probe_name = "junk-space-subdomain-not-in-managed-allowlist";
      probe_passed =
        not
          (allowlist_subset_of_managed ~managed:[ "**.example.com" ]
             ~candidate:[ "foo bar.example.com" ])
        && validate_error_contains
             (cfg_with
                (Some [ entry "foo bar.example.com" Cfg.Allow_domain ]))
             managed "subset of managed allowed_domains" };
    { probe_name = "junk-slash-subdomain-not-in-managed-allowlist";
      probe_passed =
        not
          (allowlist_subset_of_managed ~managed:[ "**.example.com" ]
             ~candidate:[ "a/b.example.com" ]) };
    { probe_name = "ends-in-number-junk-not-in-managed-allowlist";
      probe_passed =
        Sec.parse_domain_pattern_for_constraints "1.2.3.4.5"
        = Sec.Exact_domain ""
        && not
             (allowlist_subset_of_managed ~managed:[ "**.4.5" ]
                ~candidate:[ "1.2.3.4.5" ]) };
    { probe_name = "bracketed-ipv6-matches-unbracketed-managed";
      probe_passed =
        allowlist_subset_of_managed ~managed:[ "[::1]" ]
          ~candidate:[ "::1" ]
        && Sec.parse_domain_pattern_for_constraints "[0:0:0:0:0:0:0:1]"
           = Sec.Exact_domain "[::1]" };
    { probe_name = "whatwg-ipv4-spelling-matches-managed";
      probe_passed =
        allowlist_subset_of_managed ~managed:[ "127.0.0.1" ]
          ~candidate:[ "0x7f.1" ] };
    { probe_name = "allow-deny-duplicate-not-allowed";
      probe_passed =
        Cfg.allowed_domains dup_domains = None
        && Cfg.denied_domains dup_domains = Some [ "x.example" ]
        && domain_entries
             [ ("x.example", Cfg.Allow_domain);
               ("x.example", Cfg.Deny_domain) ]
             Cfg.Allow_domain
           = None };
    { probe_name = "deny-allow-duplicate-not-allowed";
      probe_passed =
        Cfg.allowed_domains dup_domains_rev = None
        && Cfg.denied_domains dup_domains_rev = Some [ "x.example" ] };
    { probe_name = "socket-allow-deny-duplicate-not-allowed";
      probe_passed =
        Cfg.allow_unix_sockets
          { Cfg.default_proxy_config with
            Cfg.cfg_unix_sockets =
              Some
                [ ("/run/a.sock", Cfg.Allow_socket);
                  ("/run/a.sock", Cfg.Deny_socket) ] }
        = []
        && allow_unix_sockets
             [ ("/run/a.sock", Cfg.Allow_socket);
               ("/run/a.sock", Cfg.Deny_socket) ]
           = [] };
    { probe_name = "socket-deny-allow-last-wins-sorted";
      probe_passed =
        Cfg.allow_unix_sockets
          { Cfg.default_proxy_config with
            Cfg.cfg_unix_sockets =
              Some
                [ ("/run/b.sock", Cfg.Allow_socket);
                  ("/run/a.sock", Cfg.Deny_socket);
                  ("/run/a.sock", Cfg.Allow_socket) ] }
        = [ "/run/a.sock"; "/run/b.sock" ] };
    { probe_name = "global-wildcard-denied-rejected";
      probe_passed =
        global_wildcard_rejected [ "*" ]
        && validate_error_contains
             (cfg_with (Some [ entry "*" Cfg.Deny_domain ]))
             St.default_constraints "network.denied_domains" };
    { probe_name = "global-wildcard-managed-allowlist-rejected";
      probe_passed =
        validate_error_contains Cfg.default_proxy_config
          { St.default_constraints with
            St.constraint_allowed_domains = Some [ "*" ] }
          "network.allowed_domains" };
    { probe_name = "enabled-constraint-blocks-enabled-config";
      probe_passed =
        validate_error_contains
          { Cfg.default_proxy_config with Cfg.cfg_enabled = true }
          { St.default_constraints with
            St.constraint_enabled = Some false }
          "network.enabled" };
    { probe_name = "mode-constraint-blocks-full";
      probe_passed =
        network_mode_rank Cfg.Full > network_mode_rank Cfg.Limited
        && validate_error_contains Cfg.default_proxy_config
             { St.default_constraints with
               St.constraint_mode = Some Cfg.Limited }
             "network.mode" };
    { probe_name = "upstream-proxy-constraint-blocks";
      probe_passed =
        validate_error_contains Cfg.default_proxy_config
          { St.default_constraints with
            St.constraint_allow_upstream_proxy = Some false }
          "network.allow_upstream_proxy" };
    { probe_name = "non-loopback-constraint-blocks";
      probe_passed =
        validate_error_contains
          { Cfg.default_proxy_config with
            Cfg.cfg_dangerously_allow_non_loopback_proxy = true }
          { St.default_constraints with
            St.constraint_dangerously_allow_non_loopback_proxy =
              Some false }
          "dangerously_allow_non_loopback_proxy" };
    { probe_name = "all-unix-sockets-implicit-constraint-blocks";
      probe_passed =
        not
          (all_unix_sockets_allowed ~constraint_value:None
             ~constraint_sockets:(Some [ "/run/a.sock" ]))
        && validate_error_contains
             { Cfg.default_proxy_config with
               Cfg.cfg_dangerously_allow_all_unix_sockets = Some true }
             { St.default_constraints with
               St.constraint_allow_unix_sockets = Some [ "/run/a.sock" ] }
             "dangerously_allow_all_unix_sockets" };
    { probe_name = "local-binding-constraint-blocks";
      probe_passed =
        validate_error_contains
          { Cfg.default_proxy_config with
            Cfg.cfg_allow_local_binding = Some true }
          { St.default_constraints with
            St.constraint_allow_local_binding = Some false }
          "network.allow_local_binding" };
    { probe_name = "allowlist-expansion-missing-required-blocks";
      probe_passed =
        allowlist_expansion_missing ~required:[ "a.example" ]
          ~candidate:[] ~denied:[]
        = [ "a.example" ]
        && validate_error_contains Cfg.default_proxy_config
             { St.default_constraints with
               St.constraint_allowed_domains = Some [ "a.example" ];
               St.constraint_allowlist_expansion_enabled = Some true }
             "missing managed allowed_domains" };
    { probe_name = "allowlist-expansion-denied-override-tolerated";
      probe_passed =
        allowlist_expansion_missing ~required:[ "a.example" ]
          ~candidate:[] ~denied:[ "A.EXAMPLE" ]
        = [] };
    { probe_name = "allowlist-exact-mismatch-blocks";
      probe_passed =
        not
          (allowlist_exact_matches ~required:[ "a.example" ]
             ~candidate:[ "a.example"; "b.example" ] ~denied:[])
        && validate_error_contains
             (cfg_with
                (Some
                   [ entry "a.example" Cfg.Allow_domain;
                     entry "b.example" Cfg.Allow_domain ]))
             { St.default_constraints with
               St.constraint_allowed_domains = Some [ "a.example" ];
               St.constraint_allowlist_expansion_enabled = Some false }
             "must match managed allowed_domains" };
    { probe_name = "denylist-missing-required-blocks";
      probe_passed =
        denylist_missing ~required:[ "bad.example" ] ~candidate:[]
        = [ "bad.example" ]
        && validate_error_contains Cfg.default_proxy_config
             { St.default_constraints with
               St.constraint_denied_domains = Some [ "bad.example" ] }
             "missing managed denied_domains" };
    { probe_name = "denylist-exact-mismatch-blocks";
      probe_passed =
        validate_error_contains
          (cfg_with (Some [ entry "bad.example" Cfg.Deny_domain ]))
          { St.default_constraints with
            St.constraint_denied_domains = Some [ "other.example" ];
            St.constraint_denylist_expansion_enabled = Some false }
          "must match managed denied_domains" };
    { probe_name = "unix-socket-outside-managed-subset-blocks";
      probe_passed =
        not
          (unix_socket_subset ~allowed:[ "/run/a.sock" ]
             ~candidate:[ "/run/b.sock" ])
        && validate_error_contains
             { Cfg.default_proxy_config with
               Cfg.cfg_unix_sockets =
                 Some [ ("/run/b.sock", Cfg.Allow_socket) ] }
             { St.default_constraints with
               St.constraint_allow_unix_sockets = Some [ "/run/a.sock" ] }
             "subset of managed allow_unix_sockets" };
    { probe_name = "transparent-tcp-without-socks5-blocks";
      probe_passed =
        not
          (transparent_tcp_gate ~transparent_tcp:true ~enabled:true
             ~enable_socks5:false)
        && (match
              St.build_policy_state ops_ok
                { Cfg.default_proxy_config with
                  Cfg.cfg_enabled = true; Cfg.cfg_transparent_tcp = true;
                  Cfg.cfg_enable_socks5 = false }
                St.default_constraints None
            with
            | Error message -> contains_sub message "transparent_tcp"
            | Ok _ -> false) };
    { probe_name = "credential-broker-without-mitm-blocks";
      probe_passed =
        not (credential_broker_mitm_gate ~credential_broker:true ~mitm:false)
        && not (mitm_ca_gate ~mitm_ca_present:true ~mitm:false)
        && (match
              St.build_policy_state ops_ok
                { Cfg.default_proxy_config with
                  Cfg.cfg_enabled = true;
                  Cfg.cfg_credential_broker = true; Cfg.cfg_mitm = false }
                St.default_constraints None
            with
            | Error message -> contains_sub message "credential_broker"
            | Ok _ -> false) };
    { probe_name = "brokerage-default-allowlist-only-unconfigured";
      probe_passed =
        brokerage_created_proxy ~credential_broker:true ~enabled:false
        && brokerage_created_default_allowlist ~created:true
             ~config_allowed:None ~constraint_allowed:None
        && not
             (brokerage_created_default_allowlist ~created:true
                ~config_allowed:None
                ~constraint_allowed:(Some [ "a.example" ])) };
    { probe_name = "mitm-hook-invalid-wrapped";
      probe_passed =
        (match
           St.validate_policy_against_constraints
             { ops_ok with
               St.op_validate_mitm_hook_config =
                 (fun _ -> Error "bad hook") }
             Cfg.default_proxy_config St.default_constraints
         with
         | Error error ->
             contains_sub (St.constraint_error_display error)
               "network.mitm_hooks"
         | Ok () -> false) };
    { probe_name = "attribution-empty-connection-eof";
      probe_passed =
        read_attribution_frame ~peeked:"" ~timed_out:false
        = Frame_error ("unexpected_eof", "empty proxy connection") };
    { probe_name = "attribution-non-nul-first-byte-absent";
      probe_passed =
        read_attribution_frame ~peeked:"GET / HTTP/1.1" ~timed_out:false
        = Frame_absent };
    { probe_name = "attribution-invalid-magic-rejected";
      probe_passed =
        read_attribution_frame ~peeked:"\000CDXPXY2\000\001x"
          ~timed_out:false
        = Frame_error
            ("invalid_data", "invalid network proxy attribution frame") };
    { probe_name = "attribution-truncated-frame-eof";
      probe_passed =
        read_attribution_frame ~peeked:"\000CDX" ~timed_out:false
        = Frame_error ("unexpected_eof", "failed to fill whole buffer")
        && read_attribution_frame
             ~peeked:(String.sub (frame_of "tok-1") 0 12)
             ~timed_out:false
           = Frame_error ("unexpected_eof", "failed to fill whole buffer") };
    { probe_name = "attribution-token-length-bounds";
      probe_passed =
        not (attribution_token_length_valid 0)
        && attribution_token_length_valid 128
        && not (attribution_token_length_valid 129)
        && (match At.write_attribution_frame "" with
            | Error _ -> true
            | Ok _ -> false)
        && read_attribution_frame
             ~peeked:(attribution_frame_magic ^ "\000\129")
             ~timed_out:false
           = Frame_error
               ( "invalid_data",
                 "invalid network proxy attribution token length" ) };
    { probe_name = "attribution-non-utf8-token-rejected";
      probe_passed =
        read_attribution_frame
          ~peeked:(attribution_frame_magic ^ "\000\002\255\254")
          ~timed_out:false
        = Frame_error
            ("invalid_data", "network proxy attribution token is not UTF-8") };
    { probe_name = "attribution-frame-timeout";
      probe_passed =
        read_attribution_frame ~peeked:(frame_of "tok-1") ~timed_out:true
        = Frame_error
            ("timed_out", "network proxy attribution frame timed out") };
    { probe_name = "attribution-duplicate-token-rejected";
      probe_passed =
        registered = Ok ()
        && (match
              At.register_execution registry ~token:"tok-1"
                ~environment_id:"env-2" ~execution_id:"exec-2"
            with
            | Error message -> contains_sub message "already in use"
            | Ok () -> false) };
    { probe_name = "attribution-unknown-token-denied";
      probe_passed =
        bind_decision registry ~token:(Some "nope")
          ~expected_environment_id:None
        = Error "unknown network proxy attribution token" };
    { probe_name = "attribution-environment-mismatch-denied";
      probe_passed =
        bind_decision registry ~token:(Some "tok-1")
          ~expected_environment_id:(Some "other-env")
        = Error "network proxy attribution environment mismatch"
        && bind_decision registry ~token:(Some "tok-1")
             ~expected_environment_id:(Some "env-1")
           = Ok (Some "env-1") };
    { probe_name = "attribution-absent-frame-binds-environment";
      probe_passed =
        bind_decision registry ~token:None
          ~expected_environment_id:(Some "env-9")
        = Ok (Some "env-9")
        && (At.for_environment_id registry ~environment_id:None)
             .At.bound_execution_id
           = Some "base-exec" };
    { probe_name = "attribution-unregister-revokes";
      probe_passed =
        let reg = At.attribution_registry_create () in
        ignore
          (At.register_execution reg ~token:"t" ~environment_id:"e"
             ~execution_id:"x");
        At.unregister_execution reg ~token:"t";
        At.for_execution_token reg ~token:"t" = None };
    { probe_name = "substitution-port-and-binding-bounds";
      probe_passed =
        not
          (substitution_config_bounds_valid ~port:0 ~max_body_bytes:1024
             ~bindings:1)
        && not
             (substitution_config_bounds_valid ~port:443
                ~max_body_bytes:(16 * 1024 * 1024 + 1) ~bindings:1)
        && not
             (substitution_config_bounds_valid ~port:443
                ~max_body_bytes:1024 ~bindings:33)
        && (match
              St.body_secret_substitution_config_validate
                (substitution_config ~port:0
                   [ replacement placeholder (St.Secret_env_var "E") ])
            with
            | Error _ -> true
            | Ok () -> false) };
    { probe_name = "substitution-placeholder-shape";
      probe_passed =
        placeholder_valid placeholder
        && not (placeholder_valid "short")
        && not (placeholder_valid (placeholder ^ "\200"))
        && (match
              St.body_secret_substitution_config_validate
                (substitution_config
                   [ replacement "short" (St.Secret_env_var "E") ])
            with
            | Error message -> contains_sub message "opaque ASCII"
            | Ok () -> false) };
    { probe_name = "substitution-overlapping-bindings-rejected";
      probe_passed =
        bindings_overlap [ placeholder; placeholder ^ "-suffix" ]
        && (match
              St.body_secret_substitution_config_validate
                (substitution_config
                   [ replacement placeholder (St.Secret_env_var "E");
                     replacement (placeholder ^ "-suffix")
                       (St.Secret_env_var "F") ])
            with
            | Error message -> contains_sub message "bindings overlap"
            | Ok () -> false) };
    { probe_name = "substitution-secret-source-shape";
      probe_passed =
        secret_source_valid (St.Secret_env_var "GOOD_NAME")
        && not (secret_source_valid (St.Secret_env_var "A=B"))
        && not (secret_source_valid (St.Secret_file "relative/path"))
        && secret_source_valid (St.Secret_file "/run/secret") };
    { probe_name = "substitution-secret-contains-placeholder-rejected";
      probe_passed =
        (match
           St.body_secret_substitution_config_compile
             ~env:(fun _ -> Some ("x" ^ placeholder ^ "y"))
             ~file:(fun _ -> Ok "unused")
             (substitution_config
                [ replacement placeholder (St.Secret_env_var "E") ])
         with
         | Error message -> contains_sub message "contains a placeholder"
         | Ok _ -> false) };
    { probe_name = "substitution-headers-identity-only";
      probe_passed =
        identity_encoding_supported [ Some "Identity, identity" ]
        && not (identity_encoding_supported [ Some "gzip" ])
        && not (identity_encoding_supported [ None ])
        && integrity_header_present [ "x-amz-checksum-sha256" ]
        && not
             (St.body_substitution_headers_supported
                [ ("content-encoding", Some "gzip") ])
        && not
             (St.body_substitution_headers_supported
                [ ("trailer", Some "x-checksum") ]) };
    { probe_name = "substitution-preserve-first-wins";
      probe_passed =
        let req =
          St.preserve_body_substitution_headers
            (apply_req ~headers:[ ("content-encoding", Some "gzip") ] "")
        in
        let req =
          St.preserve_body_substitution_headers
            { req with St.sub_headers = [] }
        in
        req.St.sub_original_headers_supported = Some false };
    { probe_name = "substitution-apply-scheme-port-gate";
      probe_passed =
        apply_scheme_port_gate ~scheme:(Some "https") ~port:None
          ~configured_port:443
        && not
             (apply_scheme_port_gate ~scheme:(Some "http") ~port:None
                ~configured_port:443)
        && apply_error_contains compiled
             (apply_req ~scheme:(Some "http") placeholder)
             "configured HTTPS port"
        && apply_error_contains compiled
             (apply_req ~port:(Some 8443) placeholder)
             "configured HTTPS port" };
    { probe_name = "substitution-apply-original-headers-gate";
      probe_passed =
        apply_error_contains compiled
          (apply_req ~original:(Some false) placeholder)
          "does not support encoded" };
    { probe_name = "substitution-apply-trailers-rejected";
      probe_passed =
        (match
           St.body_secret_substitution_apply
             { apply_ops with
               St.op_collect_body = (fun body _ -> Ok (body, true)) }
             compiled (apply_req placeholder)
         with
         | Error message -> contains_sub message "trailers"
         | Ok _ -> false) };
    { probe_name = "substitution-apply-content-length-mismatch";
      probe_passed =
        apply_error_contains compiled
          (apply_req
             ~headers:[ ("content-length", Some "999") ]
             placeholder)
          "content length does not match" };
    { probe_name = "substitution-search-work-limit";
      probe_passed =
        search_work_within_limit ~body_len:1024
          ~placeholder_lens:[ 32 ]
        && not
             (search_work_within_limit ~body_len:(8 * 1024 * 1024)
                ~placeholder_lens:(List.init 32 (fun _ -> 256)))
        && occurrences_within_limit 65_536
        && not (occurrences_within_limit 65_537) };
    { probe_name = "substitution-apply-replaces-and-rewrites-length";
      probe_passed =
        (match
           St.body_secret_substitution_apply apply_ops compiled
             (apply_req ("a " ^ placeholder ^ " b"))
         with
         | Ok req ->
             req.St.sub_body = "a s3cr3t-value b"
             && List.mem
                  ("content-length", Some "16")
                  req.St.sub_headers
             && expanded_size_within_limit ~size:16 ~max_body_bytes:1024
         | Error _ -> false)
        && placeholder_b <> placeholder } ]

let negative_probes_pass =
  List.for_all (fun probe -> probe.probe_passed) negative_probes

let deepened_bodies =
  List.map
    (fun name -> ("network-proxy/src/state.rs", name))
    [ "build_policy_state"; "validate_policy_against_constraints";
      "invalid_mitm_hook_configuration";
      "validate_non_global_wildcard_domain_patterns";
      "NetworkProxyConstraintError::into_anyhow"; "network_mode_rank";
      "brokerage_created_proxy"; "brokerage_created_default_allowlist";
      "transparent_tcp_gate"; "credential_broker_mitm_gate";
      "mitm_ca_gate"; "effective_domain_entries"; "domain_entries";
      "allow_unix_sockets"; "allowlist_expansion_missing";
      "allowlist_exact_matches"; "allowlist_subset_of_managed";
      "denylist_missing" ]
  @ List.map
      (fun name -> ("network-proxy/src/attribution.rs", name))
      [ "BindConnectionAttribution::new";
        "BindConnectionAttribution::serve"; "read_attribution_token";
        "write_attribution_frame"; "register_execution";
        "unregister_execution"; "for_execution_token";
        "for_environment_id"; "attribution_token_length_valid";
        "attribution_frame_magic"; "max_attribution_token_len";
        "attribution_frame_timeout"; "environment_mismatch_gate";
        "unknown_token_gate" ]
  @ List.map
      (fun name -> ("network-proxy/src/secret_substitution.rs", name))
      [ "preserve_body_substitution_headers";
        "body_substitution_headers_supported"; "https_port";
        "default_max_body_bytes"; "BodySecretSubstitution::debug";
        "BodySecretSubstitutionConfig::validate";
        "BodySecretSubstitutionConfig::compile";
        "BodySecretSubstitution::apply"; "placeholder_valid";
        "bindings_overlap"; "secret_source_valid";
        "identity_encoding_supported"; "integrity_header_present";
        "apply_scheme_port_gate"; "search_work_within_limit";
        "occurrences_within_limit"; "expanded_size_within_limit";
        "max_substitution_search_bytes"; "substitution_read_timeout";
        "trailers_gate" ]

let deepened_count = List.length deepened_bodies
