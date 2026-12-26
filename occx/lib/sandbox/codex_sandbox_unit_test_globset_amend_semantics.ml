(* Sandbox unit-test sixth round: network-proxy globset /
   config-state / domain-list expansion / bind clamping plus
   execpolicy amend, pinned by upstream test name against
   production code, semantic 1:1 only; no upstream test code
   copied.

   Pinned upstream cases (35):
   - execpolicy amend.rs (6): appends_rule_and_creates_
     directories, appends_rule_without_duplicate_newline,
     inserts_newline_when_missing_before_append,
     appends_network_rule, appends_prefix_and_network_rules,
     rejects_wildcard_network_rule_host.  These were the last
     execpolicy tests absent by name in code (38/38 now named).
   - network-proxy policy.rs compile_globset (7): normalizes
     apex+subdomains, bracketed IPv6, trailing dots, wildcards,
     scoped IPv6 preservation, mid-label wildcards, and the
     question-mark contract table (allow and deny arms, host
     normalized exactly as upstream).
   - network-proxy runtime.rs compile_globset (9): global
     wildcard allowed for allowlist, dedupe, apex exclusion /
     inclusion, case-insensitivity, and rejection of [*],
     **.[*], * and "[" for the denylist.
   - network-proxy runtime.rs config_state (4): [*] and * are
     allowed as allowed_domains, rejected as denied_domains
     (with the upstream invalid-value wording for [*]).
   - network-proxy runtime.rs add_allowed/add_denied_domain
     (6): opposite-list entry removal with case folding,
     global-wildcard allowlist still blocked after deny, and
     managed-baseline expansion rejected when fixed / allowed
     when expansion is enabled, for both lists.
   - network-proxy config.rs clamp_bind_addrs (3): non-loopback
     kept when dangerously allowed, forced to loopback when
     all-unix-sockets or a unix-socket allowlist is enabled
     (IPv6 loopback untouched).

   Production fail-open deviations fixed this round:
   (1) Codex_proxy_upstream_policy.is_global_wildcard_domain_
   pattern was a spelling list missing "[*]"/"**.[*]" (denied
   global wildcard slipped the constraint validator) and
   wrongly flagging "**"; it now delegates to the domain
   matcher expand(normalize(pattern)) rule, upstream 1:1.
   (2) build_policy_state's denied pre-check had the same
   spelling list and hard-coded "*" in the wording; it now
   uses the same predicate and renders the trimmed pattern.
   (3) runtime_constraints dropped the denied-domains /
   denylist-expansion arm, so a fixed managed denylist could
   not be carried into update_domain_list; both fields are
   restored and Rt.validate_against_constraints bridges the
   runtime projection to the production constraint validator,
   so add_*_domain expansion against a fixed baseline is
   actually rejected (never an authorization loosening).

   lion classification: globset/config-state/clamp are A pure
   semantic; amend is B mock-IO (temp fs, real append+lock);
   add-domain host_blocked is B with counted-shape mock DNS
   (fixed public answer, never real DNS); windows tilde stays
   C blocked platform, platform_verified = false.  Hook-trust
   three-state marker probe stays resident in the round-5
   module/selftest, unchanged.  ococ overlap registered only:
   ococ has no network-proxy globset, managed domain lists or
   execpolicy amend. *)

let platform_verified = false

let pinned_count = 35

let residual_registry =
  [ ("sandboxing launch windows tilde", 1, "blocked-platform");
    ("hook engine wiring to trust gate (main and sub paths)", 1,
     "registered-residual");
    ("sandbox -P profile wiring", 1, "registered-residual");
    ("approved-hosts decider/remote transport", 1,
     "registered-residual") ]

module Dm = Codex_domain_matcher
module Rt = Codex_network_proxy_runtime_semantics
module Cfg = Codex_proxy_config_dial_policy
module Ep = Codex_execpolicy

let contains haystack needle =
  let lh = String.length haystack and ln = String.length needle in
  let rec go i =
    i + ln <= lh && (String.sub haystack i ln = needle || go (i + 1))
  in
  ln = 0 || go 0

(* ---- globset compile arms (policy.rs compile_allowlist /
   compile_denylist over the production pattern set) ---- *)

let compile_allowlist patterns =
  Dm.domain_pattern_set_new patterns Dm.Allow_global

let compile_denylist patterns =
  Dm.domain_pattern_set_new patterns Dm.Reject_global

let deny_matches patterns hosts =
  match compile_denylist patterns with
  | Error _ -> false
  | Ok set ->
      List.for_all
        (fun (host, expected) -> Dm.is_match set host = expected)
        hosts

let globset_policy_checks =
  [ ( "compile_globset_normalizes_apex_and_subdomains",
      deny_matches [ "**.Example.COM." ]
        [ ("example.com", true); ("api.example.com", true) ] );
    ( "compile_globset_normalizes_bracketed_ipv6_literals",
      deny_matches [ "[::1]" ] [ ("::1", true) ] );
    ( "compile_globset_normalizes_trailing_dots",
      deny_matches [ "Example.COM." ]
        [ ("example.com", true); ("api.example.com", false) ] );
    ( "compile_globset_normalizes_wildcards",
      deny_matches [ "*.Example.COM." ]
        [ ("api.example.com", true); ("example.com", false) ] );
    ( "compile_globset_preserves_scoped_ipv6_literals",
      deny_matches [ "[fe80::1%25lo0]" ]
        [ ("fe80::1%lo0", true); ("fe80::1%lo1", false);
          ("fe80::1", false) ] );
    ( "compile_globset_supports_mid_label_wildcards",
      deny_matches [ "region*.v2.argotunnel.com" ]
        [ ("region1.v2.argotunnel.com", true);
          ("region.v2.argotunnel.com", true);
          ("xregion1.v2.argotunnel.com", false);
          ("foo.region1.v2.argotunnel.com", false) ] );
    ( "compile_globset_supports_question_mark_wildcards",
      let table =
        [ ("api?.example.com", "api1.example.com", true);
          ("api?.example.com", "api.example.com", false);
          ("api?.example.com", "api12.example.com", false);
          ("api??.example.com", "api12.example.com", true);
          ("api??.example.com", "api1.example.com", false);
          ("api*?.example.com", "api.example.com", false);
          ("api*?.example.com", "api1.example.com", true);
          ("api*?.example.com", "api123.example.com", true);
          ("api?example.com", "api.example.com", true);
          ("*.api?.example.com", "api1.example.com", false);
          ("*.api?.example.com", "www.api1.example.com", true);
          ("*.api?.example.com", "nested.www.api1.example.com", true);
          ("*.api?.example.com", "www.api12.example.com", false);
          ("**.api?.example.com", "api1.example.com", true);
          ("**.api?.example.com", "www.api1.example.com", true);
          ("**.api?.example.com", "nested.www.api1.example.com", true);
          ("**.api?.example.com", "api12.example.com", false);
          ("**.api?.example.com", "www.api12.example.com", false);
          (" API?.EXAMPLE.COM. ", "API1.EXAMPLE.COM.", true) ]
      in
      List.for_all
        (fun (pattern, host, expected) ->
          List.for_all
            (fun compile ->
              match compile [ pattern ] with
              | Error _ -> false
              | Ok set ->
                  Dm.is_match set (Dm.normalize_host host) = expected)
            [ compile_allowlist; compile_denylist ])
        table ) ]

let globset_runtime_checks =
  [ ( "compile_globset_allows_global_wildcard_when_enabled",
      match compile_allowlist [ "*" ] with
      | Error _ -> false
      | Ok set ->
          Dm.is_match set "example.com"
          && Dm.is_match set "api.openai.com"
          && Dm.is_match set "localhost" );
    ( "compile_globset_dedupes_patterns_without_changing_behavior",
      deny_matches [ "example.com"; "example.com" ]
        [ ("example.com", true); ("EXAMPLE.COM", true);
          ("not-example.com", false) ] );
    ( "compile_globset_excludes_apex_for_subdomain_patterns",
      deny_matches [ "*.openai.com" ]
        [ ("api.openai.com", true); ("openai.com", false);
          ("evilopenai.com", false) ] );
    ( "compile_globset_includes_apex_for_double_wildcard_patterns",
      deny_matches [ "**.openai.com" ]
        [ ("openai.com", true); ("api.openai.com", true);
          ("evilopenai.com", false) ] );
    ( "compile_globset_is_case_insensitive",
      deny_matches [ "ExAmPle.CoM" ]
        [ ("example.com", true); ("EXAMPLE.COM", true) ] );
    ( "compile_globset_rejects_bracketed_global_wildcard",
      match compile_denylist [ "[*]" ] with Error _ -> true | Ok _ -> false );
    ( "compile_globset_rejects_double_wildcard_bracketed_global_wildcard",
      match compile_denylist [ "**.[*]" ] with
      | Error _ -> true
      | Ok _ -> false );
    ( "compile_globset_rejects_global_wildcard",
      match compile_denylist [ "*" ] with Error _ -> true | Ok _ -> false );
    ( "compile_globset_rejects_invalid_patterns",
      (* "**" is not a global wildcard upstream; it is rejected
         as a repeated wildcard, never silently accepted. *)
      (match compile_denylist [ "[" ] with
       | Error _ -> true
       | Ok _ -> false)
      && not (Dm.is_global_wildcard_domain_pattern "**")
      && Dm.is_global_wildcard_domain_pattern "[*]"
      && match compile_denylist [ "**" ] with
         | Error _ -> true
         | Ok _ -> false ) ]

(* ---- config state + domain-list updates ---- *)

let entries permission patterns =
  List.map
    (fun pattern ->
      { Cfg.entry_pattern = pattern; Cfg.entry_permission = permission })
    patterns

let build_state ?(allowed = []) ?(denied = [])
    ?(constraints = Rt.default_constraints) () =
  let config =
    { Rt.default_runtime_config with
      Rt.cfg_enabled = true;
      Rt.cfg_domains =
        (match
           entries Cfg.Allow_domain allowed
           @ entries Cfg.Deny_domain denied
         with
         | [] -> None
         | es -> Some es) }
  in
  Rt.build_policy_state
    ~compile_mitm_hooks:(fun _ -> Ok ([], []))
    ~validate_unix_socket_paths:(fun _ _ -> Ok ())
    config constraints "linux"

let config_state_checks =
  [ ( "config_state_allows_bracketed_global_wildcard_allowed_domains",
      match build_state ~allowed:[ "[*]" ] () with
      | Ok _ -> true
      | Error _ -> false );
    ( "config_state_allows_global_wildcard_allowed_domains",
      match build_state ~allowed:[ "*" ] () with
      | Ok _ -> true
      | Error _ -> false );
    ( "config_state_rejects_bracketed_global_wildcard_denied_domains",
      match build_state ~allowed:[ "example.com" ] ~denied:[ "[*]" ] () with
      | Error message ->
          contains message
            "invalid value for network.denied_domains: [*] (allowed \
             exact hosts or scoped wildcards like *.example.com or \
             **.example.com)"
      | Ok _ -> false );
    ( "config_state_rejects_global_wildcard_denied_domains",
      match build_state ~allowed:[ "example.com" ] ~denied:[ "*" ] () with
      | Error _ -> true
      | Ok _ -> false ) ]

let public_lookup _host _port = Rt.Lookup_ok [ "93.184.215.14" ]

let host_decision state host =
  Rt.host_blocked_with_lookup state host 80 None Rt.Require_allowlist
    public_lookup

let add_domain_checks =
  let build =
    Rt.build_policy_state
      ~compile_mitm_hooks:(fun _ -> Ok ([], []))
      ~validate_unix_socket_paths:(fun _ _ -> Ok ())
  in
  let validate = Rt.validate_against_constraints in
  let proxy_of result =
    match result with
    | Ok state -> Some (Rt.with_reloader state Rt.static_config_reloader)
    | Error _ -> None
  in
  [ ( "add_allowed_domain_removes_matching_deny_entry",
      match proxy_of (build_state ~denied:[ "example.com" ] ()) with
      | None -> false
      | Some state ->
          Rt.add_allowed_domain ~validate ~build state "ExAmPlE.CoM"
          = Ok ()
          && Rt.current_patterns state = Ok ([ "example.com" ], [])
          && host_decision state "example.com" = Ok Rt.Allowed );
    ( "add_denied_domain_removes_matching_allow_entry",
      match proxy_of (build_state ~allowed:[ "example.com" ] ()) with
      | None -> false
      | Some state ->
          Rt.add_denied_domain ~validate ~build state "EXAMPLE.COM"
          = Ok ()
          && Rt.current_patterns state = Ok ([], [ "example.com" ])
          && host_decision state "example.com"
             = Ok (Rt.Blocked Rt.Denied) );
    ( "add_denied_domain_forces_block_with_global_wildcard_allowlist",
      match proxy_of (build_state ~allowed:[ "*" ] ()) with
      | None -> false
      | Some state ->
          host_decision state "8.8.8.8" = Ok Rt.Allowed
          && Rt.add_denied_domain ~validate ~build state "8.8.8.8"
             = Ok ()
          && Rt.current_patterns state = Ok ([ "*" ], [ "8.8.8.8" ])
          && host_decision state "8.8.8.8"
             = Ok (Rt.Blocked Rt.Denied) );
    ( "add_allowed_domain_rejects_expansion_when_managed_baseline_is_fixed",
      let constraints =
        { Rt.default_constraints with
          Rt.constraint_allowed_domains = Some [ "managed.example.com" ];
          Rt.constraint_allowlist_expansion_enabled = Some false }
      in
      match
        proxy_of
          (build_state ~allowed:[ "managed.example.com" ] ~constraints ())
      with
      | None -> false
      | Some state -> (
          match
            Rt.add_allowed_domain ~validate ~build state
              "user.example.com"
          with
          | Error message ->
              contains message
                "network.allowed_domains constrained by managed config"
              && Rt.current_patterns state
                 = Ok ([ "managed.example.com" ], [])
          | Ok () -> false) );
    ( "add_allowed_domain_succeeds_when_managed_baseline_allows_expansion",
      let constraints =
        { Rt.default_constraints with
          Rt.constraint_allowed_domains = Some [ "managed.example.com" ];
          Rt.constraint_allowlist_expansion_enabled = Some true }
      in
      match
        proxy_of
          (build_state ~allowed:[ "managed.example.com" ] ~constraints ())
      with
      | None -> false
      | Some state ->
          Rt.add_allowed_domain ~validate ~build state "user.example.com"
          = Ok ()
          && Rt.current_patterns state
             = Ok
                 ( [ "managed.example.com"; "user.example.com" ], [] ) );
    ( "add_denied_domain_rejects_expansion_when_managed_baseline_is_fixed",
      let constraints =
        { Rt.default_constraints with
          Rt.constraint_denied_domains = Some [ "managed.example.com" ];
          Rt.constraint_denylist_expansion_enabled = Some false }
      in
      match
        proxy_of
          (build_state ~denied:[ "managed.example.com" ] ~constraints ())
      with
      | None -> false
      | Some state -> (
          match
            Rt.add_denied_domain ~validate ~build state
              "user.example.com"
          with
          | Error message ->
              contains message
                "network.denied_domains constrained by managed config"
              && Rt.current_patterns state
                 = Ok ([], [ "managed.example.com" ])
          | Ok () -> false) ) ]

(* ---- clamp_bind_addrs ---- *)

let clamp_checks =
  let http = ("0.0.0.0", 3128) and socks = ("0.0.0.0", 8081) in
  let dangerous =
    { Cfg.default_proxy_config with
      Cfg.cfg_dangerously_allow_non_loopback_proxy = true }
  in
  [ ( "clamp_bind_addrs_allows_non_loopback_when_enabled",
      let http_addr, socks_addr, _ =
        Cfg.clamp_bind_addrs http socks dangerous
      in
      http_addr = http && socks_addr = socks );
    ( "clamp_bind_addrs_forces_loopback_when_all_unix_sockets_enabled",
      let cfg =
        { dangerous with
          Cfg.cfg_dangerously_allow_all_unix_sockets = Some true }
      in
      let http_addr, socks_addr, _ = Cfg.clamp_bind_addrs http socks cfg in
      http_addr = ("127.0.0.1", 3128)
      && socks_addr = ("127.0.0.1", 8081) );
    ( "clamp_bind_addrs_forces_loopback_when_unix_sockets_enabled",
      let cfg =
        Cfg.set_allow_unix_sockets dangerous [ "/tmp/docker.sock" ]
      in
      let http_addr, socks_addr, _ = Cfg.clamp_bind_addrs http socks cfg in
      let ipv6 = ("::1", 3128) in
      let http6, socks6, _ = Cfg.clamp_bind_addrs ipv6 socks_addr cfg in
      http_addr = ("127.0.0.1", 3128)
      && socks_addr = ("127.0.0.1", 8081)
      && (http6, socks6) = (ipv6, socks_addr) ) ]

(* ---- execpolicy amend (temp fs, real append) ---- *)

let amend_counter = ref 0

let fresh_policy_path () =
  incr amend_counter;
  let dir =
    Filename.concat (Filename.get_temp_dir_name ())
      (Printf.sprintf "occx-sandbox-ut6-amend-%d-%d" (Unix.getpid ())
         !amend_counter)
  in
  Unix.mkdir dir 0o755;
  Filename.concat (Filename.concat dir "rules") "default.rules"

let read_file path =
  let ic = open_in path in
  let contents = really_input_string ic (in_channel_length ic) in
  close_in ic;
  contents

let write_file path contents =
  let oc = open_out path in
  output_string oc contents;
  close_out oc

let seed_policy seed =
  let path = fresh_policy_path () in
  Unix.mkdir (Filename.dirname path) 0o755;
  write_file path seed;
  path

let amend_checks =
  [ ( "appends_rule_and_creates_directories",
      let path = fresh_policy_path () in
      Ep.blocking_append_allow_prefix_rule ~policy_path:path
        [ "echo"; "Hello, world!" ]
      = Ok ()
      && read_file path
         = "prefix_rule(pattern=[\"echo\", \"Hello, world!\"], \
            decision=\"allow\")\n" );
    ( "appends_rule_without_duplicate_newline",
      let path =
        seed_policy "prefix_rule(pattern=[\"ls\"], decision=\"allow\")\n"
      in
      Ep.blocking_append_allow_prefix_rule ~policy_path:path
        [ "echo"; "Hello, world!" ]
      = Ok ()
      && read_file path
         = "prefix_rule(pattern=[\"ls\"], decision=\"allow\")\n\
            prefix_rule(pattern=[\"echo\", \"Hello, world!\"], \
            decision=\"allow\")\n" );
    ( "inserts_newline_when_missing_before_append",
      let path =
        seed_policy "prefix_rule(pattern=[\"ls\"], decision=\"allow\")"
      in
      Ep.blocking_append_allow_prefix_rule ~policy_path:path
        [ "echo"; "Hello, world!" ]
      = Ok ()
      && read_file path
         = "prefix_rule(pattern=[\"ls\"], decision=\"allow\")\n\
            prefix_rule(pattern=[\"echo\", \"Hello, world!\"], \
            decision=\"allow\")\n" );
    ( "appends_network_rule",
      let path = fresh_policy_path () in
      Ep.blocking_append_network_rule ~policy_path:path
        ~host:"Api.GitHub.com" ~protocol:Ep.Https ~decision:Ep.Allow
        ~justification:
          (Some "Allow https_connect access to api.github.com")
      = Ok ()
      && read_file path
         = "network_rule(host=\"api.github.com\", protocol=\"https\", \
            decision=\"allow\", justification=\"Allow https_connect \
            access to api.github.com\")\n" );
    ( "appends_prefix_and_network_rules",
      let path = fresh_policy_path () in
      Ep.blocking_append_allow_prefix_rule ~policy_path:path [ "curl" ]
      = Ok ()
      && Ep.blocking_append_network_rule ~policy_path:path
           ~host:"api.github.com" ~protocol:Ep.Https
           ~decision:Ep.Allow
           ~justification:
             (Some "Allow https_connect access to api.github.com")
         = Ok ()
      && read_file path
         = "prefix_rule(pattern=[\"curl\"], decision=\"allow\")\n\
            network_rule(host=\"api.github.com\", protocol=\"https\", \
            decision=\"allow\", justification=\"Allow https_connect \
            access to api.github.com\")\n" );
    ( "rejects_wildcard_network_rule_host",
      let path = fresh_policy_path () in
      (match
         Ep.blocking_append_network_rule ~policy_path:path
           ~host:"*.example.com" ~protocol:Ep.Https ~decision:Ep.Allow
           ~justification:None
       with
       | Error error ->
           Ep.amend_error_to_string error
           = "invalid network rule: invalid rule: network_rule host \
              must be a specific host; wildcards are not allowed"
       | Ok () -> false)
      && not (Sys.file_exists path) ) ]

let checks =
  amend_checks @ globset_policy_checks @ globset_runtime_checks
  @ config_state_checks @ add_domain_checks @ clamp_checks
