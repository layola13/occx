(* Sandbox unit-test seventh round: network-proxy host_blocked /
   validate_policy_against_constraints / blocked queue / policy
   method+loopback+non-public, pinned by upstream test name
   against production code, semantic 1:1 only; no upstream test
   code copied.

   Pinned upstream cases (43), all previously absent by name
   (network-proxy absent-by-name 192 of 424 before this round):
   - runtime.rs validate_policy_against_constraints (16):
     widening allowed domains rejected, expansion allowed when
     enabled, mode widening rejected, wildcard narrowing allowed
     / widening rejected, global wildcard in managed allowlist
     rejected in *, [*] and **.[*] spellings, managed denied
     entries required, fixed denylist expansion rejected,
     enabling / allow-local-binding / allow-all-unix-sockets
     rejected against managed opt-outs (incl. managed unix
     allowlist), allow-all-unix allowed with opt-in and when
     unmanaged.  Run against the production full validator
     Codex_proxy_upstream_policy.validate_policy_against_
     constraints (the runtime bridge carries only its subset).
   - runtime.rs host_blocked / DNS (19): deny wins over allow,
     allowlist match required (incl. brokerage-created default
     allowlist arm), subdomain wildcard excludes apex, global
     wildcard allowlist except denylist, loopback/private/
     scoped-IPv6 literal rejection when local binding disabled
     or allowlist empty, explicit local allowlist grants
     (localhost incl. standalone-subset vs override arms,
     private literal, scoped IPv6), exact scoped-IPv6 match
     required for allow and deny, equivalent IP literal
     spellings denied before local binding, allowlisted host
     blocked when DNS fails, all DNS answers checked (NAT64
     private blocked, NAT64 public allowed), and
     host_resolves_to_non_public_ip timeout/error fail-closed
     vs public resolution.  B mock DNS only, never real DNS.
   - runtime.rs blocked queue (3): snapshot does not consume,
     drain returns the buffered window capped at
     MAX_BLOCKED_EVENTS dropping oldest, violation log line
     serializes the exact payload.
   - policy.rs (5): full mode allows every method, limited
     only GET/HEAD/OPTIONS, loopback localhost variants and IP
     literals, non-public private/loopback ranges incl.
     v4-mapped and NAT64 spellings.

   lion classification: validate/method/loopback/non-public/
   violation-line are A pure semantic; host_blocked and the
   blocked queue are B mock-IO (counted-shape mock DNS, in-
   memory queue); windows tilde stays C blocked platform,
   platform_verified = false.  Hook-trust three-state marker
   probe stays resident in the round-5 module/selftest,
   unchanged.  ococ overlap registered only: ococ has no
   network-proxy host policy, managed constraints or blocked
   queue. *)

let platform_verified = false

let pinned_count = 43

let residual_registry =
  [ ("sandboxing launch windows tilde", 1, "blocked-platform");
    ("hook engine wiring to trust gate (main and sub paths)", 1,
     "registered-residual");
    ("sandbox -P profile wiring", 1, "registered-residual");
    ("approved-hosts decider/remote transport", 1,
     "registered-residual") ]

module Rt = Codex_network_proxy_runtime_semantics
module Cfg = Codex_proxy_config_dial_policy
module Ups = Codex_proxy_upstream_policy
module Sdp = Codex_seccomp_domain_policy

(* ---- validate_policy_against_constraints (production) ---- *)

let policy_config ?(enabled = true) ?(mode = Ups.Network_full)
    ?(allowed = []) ?(denied = []) ?allow_local_binding
    ?dangerously_allow_all_unix_sockets () =
  { Ups.policy_enabled = enabled;
    Ups.policy_mode = mode;
    Ups.policy_allow_upstream_proxy = true;
    Ups.policy_dangerously_allow_non_loopback_proxy = false;
    Ups.policy_dangerously_allow_all_unix_sockets =
      dangerously_allow_all_unix_sockets;
    Ups.policy_allowed_domains = allowed;
    Ups.policy_denied_domains = denied;
    Ups.policy_allow_unix_sockets = [];
    Ups.policy_allow_local_binding =
      Option.value allow_local_binding ~default:false;
    Ups.policy_mitm = false;
    Ups.policy_credential_broker = false;
    Ups.policy_transparent_tcp = false;
    Ups.policy_enable_socks5 = true;
    Ups.policy_mitm_ca_present = false }

let validate config constraints =
  Ups.validate_policy_against_constraints config constraints
    ~pattern_allows:(fun managed candidate ->
      Sdp.domain_pattern_allows
        (Sdp.parse_domain_pattern_for_constraints managed)
        (Sdp.parse_domain_pattern_for_constraints candidate))

let is_err = function Error _ -> true | Ok () -> false
let is_ok = function Ok () -> true | Error _ -> false

let constraints = Ups.empty_policy_constraints

let validate_checks =
  [ ( "validate_policy_against_constraints_disallows_widening_allowed_domains",
      is_err
        (validate
           (policy_config ~allowed:[ "example.com"; "evil.com" ] ())
           { constraints with
             Ups.constraint_allowed_domains = Some [ "example.com" ] }) );
    ( "validate_policy_against_constraints_allows_expanding_allowed_domains_when_enabled",
      is_ok
        (validate
           (policy_config
              ~allowed:[ "example.com"; "api.openai.com" ] ())
           { constraints with
             Ups.constraint_allowed_domains = Some [ "example.com" ];
             Ups.constraint_allowlist_expansion_enabled = Some true }) );
    ( "validate_policy_against_constraints_disallows_widening_mode",
      is_err
        (validate
           (policy_config ~mode:Ups.Network_full ())
           { constraints with
             Ups.constraint_mode = Some Ups.Network_limited }) );
    ( "validate_policy_against_constraints_allows_narrowing_wildcard_allowlist",
      is_ok
        (validate
           (policy_config ~allowed:[ "api.example.com" ] ())
           { constraints with
             Ups.constraint_allowed_domains =
               Some [ "*.example.com" ] }) );
    ( "validate_policy_against_constraints_rejects_widening_wildcard_allowlist",
      is_err
        (validate
           (policy_config ~allowed:[ "**.example.com" ] ())
           { constraints with
             Ups.constraint_allowed_domains =
               Some [ "*.example.com" ] }) );
    ( "validate_policy_against_constraints_rejects_global_wildcard_in_managed_allowlist",
      is_err
        (validate
           (policy_config ~allowed:[ "api.example.com" ] ())
           { constraints with
             Ups.constraint_allowed_domains = Some [ "*" ] }) );
    ( "validate_policy_against_constraints_rejects_bracketed_global_wildcard_in_managed_allowlist",
      is_err
        (validate
           (policy_config ~allowed:[ "api.example.com" ] ())
           { constraints with
             Ups.constraint_allowed_domains = Some [ "[*]" ] }) );
    ( "validate_policy_against_constraints_rejects_double_wildcard_bracketed_global_wildcard_in_managed_allowlist",
      is_err
        (validate
           (policy_config ~allowed:[ "api.example.com" ] ())
           { constraints with
             Ups.constraint_allowed_domains = Some [ "**.[*]" ] }) );
    ( "validate_policy_against_constraints_requires_managed_denied_domains_entries",
      is_err
        (validate (policy_config ())
           { constraints with
             Ups.constraint_denied_domains = Some [ "evil.com" ] }) );
    ( "validate_policy_against_constraints_disallows_expanding_denied_domains_when_fixed",
      is_err
        (validate
           (policy_config ~denied:[ "evil.com"; "more-evil.com" ] ())
           { constraints with
             Ups.constraint_denied_domains = Some [ "evil.com" ];
             Ups.constraint_denylist_expansion_enabled = Some false })
    );
    ( "validate_policy_against_constraints_disallows_enabling_when_managed_disabled",
      is_err
        (validate (policy_config ())
           { constraints with Ups.constraint_enabled = Some false }) );
    ( "validate_policy_against_constraints_disallows_allow_local_binding_when_managed_disabled",
      is_err
        (validate
           (policy_config ~allow_local_binding:true ())
           { constraints with
             Ups.constraint_allow_local_binding = Some false }) );
    ( "validate_policy_against_constraints_disallows_allow_all_unix_sockets_without_managed_opt_in",
      is_err
        (validate
           (policy_config ~dangerously_allow_all_unix_sockets:true ())
           { constraints with
             Ups.constraint_dangerously_allow_all_unix_sockets =
               Some false }) );
    ( "validate_policy_against_constraints_disallows_allow_all_unix_sockets_when_allowlist_is_managed",
      is_err
        (validate
           (policy_config ~dangerously_allow_all_unix_sockets:true ())
           { constraints with
             Ups.constraint_allow_unix_sockets =
               Some [ "/tmp/allowed.sock" ] }) );
    ( "validate_policy_against_constraints_allows_allow_all_unix_sockets_with_managed_opt_in",
      is_ok
        (validate
           (policy_config ~dangerously_allow_all_unix_sockets:true ())
           { constraints with
             Ups.constraint_dangerously_allow_all_unix_sockets =
               Some true }) );
    ( "validate_policy_against_constraints_allows_allow_all_unix_sockets_when_unmanaged",
      is_ok
        (validate
           (policy_config ~dangerously_allow_all_unix_sockets:true ())
           constraints) ) ]

(* ---- host_blocked state construction (production) ---- *)

let entries permission patterns =
  List.map
    (fun pattern ->
      { Cfg.entry_pattern = pattern; Cfg.entry_permission = permission })
    patterns

let make_policy ?(allowed = []) ?(denied = []) ?(enabled = true)
    ?allow_local_binding ?(credential_broker = false)
    ?(constraints = Rt.default_constraints) () =
  let config =
    { Rt.default_runtime_config with
      Rt.cfg_enabled = enabled;
      Rt.cfg_domains =
        (match
           entries Cfg.Allow_domain allowed
           @ entries Cfg.Deny_domain denied
         with
         | [] -> None
         | es -> Some es);
      Rt.cfg_allow_local_binding = allow_local_binding;
      Rt.cfg_credential_broker = credential_broker;
      (* set_credential_broker_enabled(true) forces mitm on. *)
      Rt.cfg_mitm = credential_broker }
  in
  Rt.build_policy_state
    ~compile_mitm_hooks:(fun _ -> Ok ([], []))
    ~validate_unix_socket_paths:(fun _ _ -> Ok ())
    config constraints "linux"

let make_state ?allowed ?denied ?enabled ?allow_local_binding
    ?credential_broker ?constraints () =
  match
    make_policy ?allowed ?denied ?enabled ?allow_local_binding
      ?credential_broker ?constraints ()
  with
  | Error _ -> None
  | Ok policy -> Some (Rt.with_reloader policy Rt.static_config_reloader)

let public_lookup _host _port = Rt.Lookup_ok [ "93.184.215.14" ]

let decision ?(lookup = public_lookup) ?allow_local_binding state host =
  Rt.host_blocked_with_lookup state host 80 allow_local_binding
    Rt.Require_allowlist lookup

let with_state make f =
  match make with None -> false | Some state -> f state

let host_blocked_checks =
  [ ( "host_blocked_denied_wins_over_allowed",
      with_state
        (make_state ~allowed:[ "example.com" ]
           ~denied:[ "example.com" ] ())
        (fun state ->
          decision state "example.com"
          = Ok (Rt.Blocked Rt.Denied)) );
    ( "host_blocked_requires_allowlist_match",
      with_state (make_state ~allowed:[ "example.com" ] ())
        (fun state ->
          decision state "example.com" = Ok Rt.Allowed
          && decision state "8.8.8.8"
             = Ok (Rt.Blocked Rt.Not_allowed))
      && List.for_all
           (fun enabled ->
             match
               make_policy ~enabled ~credential_broker:true ()
             with
             | Error _ -> false
             | Ok policy ->
                 policy.Rt.brokerage_created_default_allowlist
                 = not enabled
                 &&
                 let state =
                   Rt.with_reloader policy Rt.static_config_reloader
                 in
                 decision state "8.8.8.8"
                 = Ok
                     (if enabled then Rt.Blocked Rt.Not_allowed
                      else Rt.Allowed)
                 && decision state "127.0.0.1"
                    = Ok (Rt.Blocked Rt.Not_allowed_local))
           [ false; true ] );
    ( "host_blocked_subdomain_wildcards_exclude_apex",
      with_state (make_state ~allowed:[ "*.openai.com" ] ())
        (fun state ->
          decision
            ~lookup:(fun _host _port -> Rt.Lookup_ok [ "8.8.8.8" ])
            state "api.openai.com"
          = Ok Rt.Allowed
          && decision state "openai.com"
             = Ok (Rt.Blocked Rt.Not_allowed)) );
    ( "host_blocked_global_wildcard_allowlist_allows_public_hosts_except_denylist",
      with_state
        (make_state ~allowed:[ "*" ] ~denied:[ "evil.example" ] ())
        (fun state ->
          let lookup _host _port = Rt.Lookup_ok [ "8.8.8.8" ] in
          decision ~lookup state "example.com" = Ok Rt.Allowed
          && decision ~lookup state "api.openai.com" = Ok Rt.Allowed
          && decision state "evil.example"
             = Ok (Rt.Blocked Rt.Denied)) );
    ( "host_blocked_rejects_loopback_when_local_binding_disabled",
      with_state (make_state ~allowed:[ "example.com" ] ())
        (fun state ->
          decision state "127.0.0.1"
          = Ok (Rt.Blocked Rt.Not_allowed_local)
          && decision state "localhost"
             = Ok (Rt.Blocked Rt.Not_allowed_local)) );
    ( "host_blocked_allows_loopback_when_explicitly_allowlisted_and_local_binding_disabled",
      with_state (make_state ~allowed:[ "localhost" ] ())
        (fun state -> decision state "localhost" = Ok Rt.Allowed)
      &&
      let rt_constraints =
        { Rt.default_constraints with
          Rt.constraint_allowed_domains = Some [ "**.localhost" ] }
      in
      (match
         make_policy ~allowed:[ "localhost" ]
           ~allow_local_binding:false ~constraints:rt_constraints ()
       with
       | Error _ -> false
       | Ok policy ->
           let standalone =
             Rt.from_standalone_config policy Rt.static_config_reloader
           in
           decision standalone "localhost" = Ok Rt.Allowed)
      && with_state
           (make_state ~allowed:[ "localhost" ]
              ~allow_local_binding:true ~constraints:rt_constraints ())
           (fun state ->
             decision ~allow_local_binding:false state
               "localhost"
             = Ok (Rt.Blocked Rt.Not_allowed_local)) );
    ( "host_blocked_allows_private_ip_literal_when_explicitly_allowlisted",
      with_state (make_state ~allowed:[ "10.0.0.1" ] ())
        (fun state -> decision state "10.0.0.1" = Ok Rt.Allowed) );
    ( "host_blocked_rejects_scoped_ipv6_literal_when_not_allowlisted",
      with_state (make_state ~allowed:[ "example.com" ] ())
        (fun state ->
          decision state "fe80::1%lo0"
          = Ok (Rt.Blocked Rt.Not_allowed_local)) );
    ( "host_blocked_allows_scoped_ipv6_literal_when_explicitly_allowlisted",
      with_state (make_state ~allowed:[ "fe80::1" ] ())
        (fun state -> decision state "fe80::1%lo0" = Ok Rt.Allowed) );
    ( "host_blocked_requires_exact_scoped_ipv6_allowlist_match",
      with_state
        (make_state ~allowed:[ "fe80::1%eth0" ]
           ~allow_local_binding:true ())
        (fun state ->
          decision state "fe80::1%eth0" = Ok Rt.Allowed
          && decision state "fe80::1%eth1"
             = Ok (Rt.Blocked Rt.Not_allowed)) );
    ( "host_blocked_denies_equivalent_ip_literals_before_local_binding",
      with_state
        (make_state ~allowed:[ "*" ]
           ~denied:[ "fd00::1"; "127.0.0.1" ]
           ~allow_local_binding:true ())
        (fun state ->
          List.for_all
            (fun host ->
              decision state host = Ok (Rt.Blocked Rt.Denied))
            [ "fd00::1%eth0"; "[fd00::1%eth0]"; "[fd00::1%25eth0]";
              "::ffff:127.0.0.1"; "127.1"; "2130706433";
              "0177.0.0.1"; "0x7f000001" ]) );
    ( "host_blocked_requires_exact_scoped_ipv6_denylist_match",
      with_state
        (make_state ~allowed:[ "*" ] ~denied:[ "fd00::1%eth0" ]
           ~allow_local_binding:true ())
        (fun state ->
          decision state "fd00::1%eth0"
          = Ok (Rt.Blocked Rt.Denied)
          && decision state "fd00::1%eth1" = Ok Rt.Allowed) );
    ( "host_blocked_rejects_private_ip_literals_when_local_binding_disabled",
      with_state (make_state ~allowed:[ "example.com" ] ())
        (fun state ->
          decision state "10.0.0.1"
          = Ok (Rt.Blocked Rt.Not_allowed_local)) );
    ( "host_blocked_rejects_loopback_when_allowlist_empty",
      with_state (make_state ())
        (fun state ->
          decision state "127.0.0.1"
          = Ok (Rt.Blocked Rt.Not_allowed_local)) );
    ( "host_blocked_rejects_allowlisted_hostname_when_dns_lookup_fails",
      with_state
        (make_state ~allowed:[ "does-not-resolve.invalid" ] ())
        (fun state ->
          decision
            ~lookup:(fun _host _port ->
              Rt.Lookup_error "no such host")
            state "does-not-resolve.invalid"
          = Ok (Rt.Blocked Rt.Not_allowed_local)) );
    ( "host_resolves_to_non_public_ip_blocks_on_dns_lookup_timeout",
      Rt.host_resolves_to_non_public_ip ~log:(fun _ -> ())
        "slow.example" 80 (fun _host _port -> Rt.Lookup_timeout) );
    ( "host_resolves_to_non_public_ip_blocks_on_dns_lookup_error",
      Rt.host_resolves_to_non_public_ip ~log:(fun _ -> ())
        "error.example" 80
        (fun _host _port -> Rt.Lookup_error "forced failure") );
    ( "host_blocked_checks_all_dns_answers_for_allowlisted_hostname",
      with_state (make_state ~allowed:[ "example.com" ] ())
        (fun state ->
          List.for_all
            (fun (ip, expected) ->
              decision
                ~lookup:(fun _host _port ->
                  Rt.Lookup_ok [ "8.8.8.8"; ip ])
                state "example.com"
              = Ok expected)
            [ ("127.0.0.1", Rt.Blocked Rt.Not_allowed_local);
              ("64:ff9b:1:c0a8:f0:a00::",
               Rt.Blocked Rt.Not_allowed_local);
              ("64:ff9b::192.168.240.10",
               Rt.Blocked Rt.Not_allowed_local);
              ("64:ff9b::8.8.8.8", Rt.Allowed) ]) );
    ( "host_resolves_to_non_public_ip_allows_public_resolution",
      not
        (Rt.host_resolves_to_non_public_ip ~log:(fun _ -> ())
           "public.example" 80
           (fun _host _port -> Rt.Lookup_ok [ "8.8.8.8" ])) ) ]

(* ---- blocked queue ---- *)

let blocked_args host =
  { Rt.args_host = host;
    Rt.args_reason = "not_allowed";
    Rt.args_client = None;
    Rt.args_method = Some "GET";
    Rt.args_mode = None;
    Rt.args_protocol = "http";
    Rt.args_decision = Some "ask";
    Rt.args_source = Some "decider";
    Rt.args_port = Some 80 }

let blocked_queue_checks =
  [ ( "blocked_snapshot_does_not_consume_entries",
      with_state (make_state ()) (fun state ->
          Rt.record_blocked state
            (Rt.blocked_request_new ~now:0L
               (blocked_args "google.com"))
          = Ok ()
          &&
          match Rt.blocked_snapshot state with
          | Error _ -> false
          | Ok snapshot ->
              List.length snapshot = 1
              && (List.hd snapshot).Rt.blocked_host = "google.com"
              && (List.hd snapshot).Rt.blocked_decision = Some "ask"
              &&
              match Rt.drain_blocked state with
              | Error _ -> false
              | Ok drained ->
                  List.length drained = 1
                  && (List.hd drained).Rt.blocked_host
                     = (List.hd snapshot).Rt.blocked_host
                  && (List.hd drained).Rt.blocked_reason
                     = (List.hd snapshot).Rt.blocked_reason
                  && (List.hd drained).Rt.blocked_decision
                     = (List.hd snapshot).Rt.blocked_decision
                  && (List.hd drained).Rt.blocked_source
                     = (List.hd snapshot).Rt.blocked_source
                  && (List.hd drained).Rt.blocked_port
                     = (List.hd snapshot).Rt.blocked_port) );
    ( "drain_blocked_returns_buffered_window",
      with_state (make_state ()) (fun state ->
          let rec record idx =
            if idx >= Rt.max_blocked_events + 5 then true
            else
              Rt.record_blocked state
                (Rt.blocked_request_new ~now:0L
                   (blocked_args
                      (Printf.sprintf "example%d.com" idx)))
              = Ok ()
              && record (idx + 1)
          in
          record 0
          &&
          match Rt.drain_blocked state with
          | Error _ -> false
          | Ok blocked ->
              List.length blocked = Rt.max_blocked_events
              && (List.hd blocked).Rt.blocked_host = "example5.com") );
    ( "blocked_request_violation_log_line_serializes_payload",
      let entry =
        { Rt.blocked_host = "google.com";
          Rt.blocked_reason = "not_allowed";
          Rt.blocked_client = Some "127.0.0.1";
          Rt.blocked_method = Some "GET";
          Rt.blocked_mode = Some Cfg.Full;
          Rt.blocked_protocol = "http";
          Rt.blocked_execution_id = None;
          Rt.blocked_decision = Some "ask";
          Rt.blocked_source = Some "decider";
          Rt.blocked_port = Some 80;
          Rt.blocked_timestamp = 1_735_689_600L }
      in
      Rt.blocked_request_violation_log_line
        ~serialize:(fun e -> Ok (Rt.blocked_request_to_json e))
        ~log:(fun _ -> ()) entry
      = "CODEX_NETWORK_POLICY_VIOLATION \
         {\"host\":\"google.com\",\"reason\":\"not_allowed\",\
         \"client\":\"127.0.0.1\",\"method\":\"GET\",\
         \"mode\":\"full\",\"protocol\":\"http\",\
         \"decision\":\"ask\",\"source\":\"decider\",\"port\":80,\
         \"timestamp\":1735689600}" ) ]

(* ---- policy.rs method / loopback / non-public ---- *)

let non_public spelling expected =
  match Rt.parse_ip_addr spelling with
  | Some ip -> Sdp.is_non_public_ip ip = expected
  | None -> false

let policy_checks =
  [ ( "method_allowed_full_allows_everything",
      Cfg.allows_method Cfg.Full "GET"
      && Cfg.allows_method Cfg.Full "POST"
      && Cfg.allows_method Cfg.Full "CONNECT" );
    ( "method_allowed_limited_allows_only_safe_methods",
      Cfg.allows_method Cfg.Limited "GET"
      && Cfg.allows_method Cfg.Limited "HEAD"
      && Cfg.allows_method Cfg.Limited "OPTIONS"
      && not (Cfg.allows_method Cfg.Limited "POST")
      && not (Cfg.allows_method Cfg.Limited "CONNECT") );
    ( "is_loopback_host_handles_localhost_variants",
      Sdp.is_loopback_host "localhost"
      && Sdp.is_loopback_host "localhost."
      && Sdp.is_loopback_host "LOCALHOST"
      && not (Sdp.is_loopback_host "notlocalhost") );
    ( "is_loopback_host_handles_ip_literals",
      Sdp.is_loopback_host "127.0.0.1"
      && Sdp.is_loopback_host "::1"
      && not (Sdp.is_loopback_host "1.2.3.4") );
    ( "is_non_public_ip_rejects_private_and_loopback_ranges",
      List.for_all
        (fun (spelling, expected) -> non_public spelling expected)
        [ ("127.0.0.1", true); ("10.0.0.1", true);
          ("192.168.0.1", true); ("100.64.0.1", true);
          ("192.0.0.1", true); ("192.0.2.1", true);
          ("198.18.0.1", true); ("198.51.100.1", true);
          ("203.0.113.1", true); ("240.0.0.1", true);
          ("0.1.2.3", true); ("8.8.8.8", false);
          ("::ffff:127.0.0.1", true); ("::ffff:10.0.0.1", true);
          ("::ffff:8.8.8.8", false);
          ("64:ff9b:1::8.8.8.8", true);
          ("64:ff9b::169.254.169.254", true);
          ("64:ff9b::8.8.8.8", false); ("::1", true);
          ("fe80::1", true); ("fc00::1", true) ] ) ]

let checks =
  validate_checks @ host_blocked_checks @ blocked_queue_checks
  @ policy_checks
