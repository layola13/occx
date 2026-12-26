(* Sandbox unit-test eighth round: network-proxy config
   host/port parsing, proxy env overrides, and mitm_hook
   validate/compile/evaluate, pinned by upstream test name
   against production code, semantic 1:1 only; no upstream
   test code copied.

   Pinned upstream cases (46), all previously absent by name
   (network-proxy absent-by-name 149 of 424 before this round):
   - config.rs (14): parse_host_port empty/whitespace error,
     host:port, scheme+path, userinfo strip, bracketed IPv6,
     unbracketed IPv6 not host:port, invalid port falls back;
     host_and_port_from_network_addr empty and IPv6 format;
     resolve_addr localhost, IPv4, IPv6, hostname fallback to
     loopback (never a non-loopback bind from a hostname).
   - proxy.rs (13): proxy_url_env_value lowercase alias,
     has_proxy_url_env_vars lowercase + websocket keys,
     apply_proxy_env_overrides common tool vars, local-binding
     NO_PROXY, only expected keys, MITM CA trust bundle vars
     (no NIX_SSL_CERT_FILE), command-scoped CA override
     preserved (incl. empty DENO_CERT), HTTP ALL_PROXY without
     socks, plain HTTP proxy URL, and the three macOS
     GIT_SSH_COMMAND arms (preserve existing, preserve unmarked
     proxy-shaped, refresh stale Codex-marked) run through the
     production on_macos decision parameter.
   - mitm_hook.rs (19): secret User-Agent rejected before
     source load, validate requires MITM / allows full mode /
     rejects body matcher, relative secret file, dual secret
     sources, invalid wildcard path; compile env-backed and
     file-backed (real temp file) injected headers; evaluate
     first match (scheme/port fallthrough, secret absent from
     actions debug), query+header constraints, ambiguous
     query/header credential rejection with method case rules,
     wildcard path/query/header, wildcard not crossing segment
     boundaries, normalization-unsafe paths rejected, glob
     metacharacters literal without pattern prefix, literal:
     reserved prefixes, hooked-host no-match, no-hooks host.

   lion classification: config parse/resolve and env overrides
   are A pure semantic; mitm compile file arm is B real file
   IO, env resolver arms are B mock-IO; the three macOS
   GIT_SSH arms are C platform arms transcribed through the
   on_macos parameter, platform_verified = false.  Windows
   tilde stays C blocked platform.  Hook-trust three-state
   marker probe stays resident in the round-5 module/selftest,
   unchanged; hook engine wiring, -P profile and approved-
   hosts transport remain registered residuals, not fake-
   wired.  ococ overlap registered only: ococ has no network
   proxy, proxy env writer or MITM hooks. *)

let platform_verified = false

let pinned_count = 46

let residual_registry =
  [ ("sandboxing launch windows tilde", 1, "blocked-platform");
    ("hook engine wiring to trust gate (main and sub paths)", 1,
     "registered-residual");
    ("sandbox -P profile wiring", 1, "registered-residual");
    ("approved-hosts decider/remote transport", 1,
     "registered-residual") ]

module Cfg = Codex_proxy_config_dial_policy
module N = Codex_network_proxy
module R = Codex_network_proxy_residual_semantics
module H = Codex_mitm_hook_evaluation_semantics

let contains_sub s sub =
  let n = String.length s and m = String.length sub in
  let rec go i =
    i + m <= n && (String.sub s i m = sub || go (i + 1))
  in
  m = 0 || go 0

let err_contains needle = function
  | Error e -> contains_sub e needle
  | Ok _ -> false

(* ---- config.rs parse_host_port / resolve_addr ---- *)

let parts input default_port =
  match Cfg.parse_host_port input default_port with
  | Ok p -> Some (p.Cfg.part_host, p.Cfg.part_port)
  | Error _ -> None

let config_checks =
  [ ( "parse_host_port_defaults_for_empty_string",
      parts "" 1234 = None );
    ( "parse_host_port_defaults_for_whitespace",
      parts "   " 5555 = None );
    ( "parse_host_port_parses_host_port_without_scheme",
      parts "127.0.0.1:8080" 3128 = Some ("127.0.0.1", 8080) );
    ( "parse_host_port_parses_host_port_with_scheme_and_path",
      parts "http://example.com:8080/some/path" 3128
      = Some ("example.com", 8080) );
    ( "parse_host_port_strips_userinfo",
      parts "http://user:pass@host.example:5555" 3128
      = Some ("host.example", 5555) );
    ( "parse_host_port_parses_ipv6_with_brackets",
      parts "http://[::1]:9999" 3128 = Some ("::1", 9999) );
    ( "parse_host_port_does_not_treat_unbracketed_ipv6_as_host_port",
      parts "2001:db8::1" 3128 = Some ("2001:db8::1", 3128) );
    ( "parse_host_port_falls_back_to_default_port_when_port_is_invalid",
      parts "example.com:notaport" 3128
      = Some ("example.com", 3128) );
    ( "host_and_port_from_network_addr_defaults_for_empty_string",
      Cfg.host_and_port_from_network_addr "" 1234 = "<missing>" );
    ( "host_and_port_from_network_addr_formats_ipv6",
      Cfg.host_and_port_from_network_addr "http://[::1]:8080" 3128
      = "[::1]:8080" );
    ( "resolve_addr_maps_localhost_to_loopback",
      Cfg.resolve_addr "localhost" 3128 = Ok ("127.0.0.1", 3128) );
    ( "resolve_addr_parses_ip_literals",
      Cfg.resolve_addr "1.2.3.4" 80 = Ok ("1.2.3.4", 80) );
    ( "resolve_addr_parses_ipv6_literals",
      Cfg.resolve_addr "http://[::1]:8080" 3128
      = Ok ("::1", 8080) );
    ( "resolve_addr_falls_back_to_loopback_for_hostnames",
      Cfg.resolve_addr "http://example.com:5555" 3128
      = Ok ("127.0.0.1", 5555) ) ]

(* ---- proxy.rs env overrides ---- *)

let apply ?(on_macos = false) ?(socks_enabled = true)
    ?(allow_local_binding = false) ?bundle env =
  let env =
    N.apply_proxy_env_overrides ~on_macos env
      ~http_addr:"127.0.0.1:3128" ~socks_addr:"127.0.0.1:8081"
      ~socks_enabled ~allow_local_binding
  in
  match bundle with
  | None -> env
  | Some path ->
      R.apply_ca_bundle_env ~on_windows:false env
        { R.bundle_path = path; R.bundle_startup_env_values = [] }

let get env key = List.assoc_opt key env

let proxy_env_checks =
  [ ( "proxy_url_env_value_resolves_lowercase_aliases",
      N.proxy_url_env_value
        [ ("http_proxy", "http://127.0.0.1:3128") ] "HTTP_PROXY"
      = Some "http://127.0.0.1:3128" );
    ( "has_proxy_url_env_vars_detects_lowercase_aliases",
      N.has_proxy_url_env_vars
        [ ("all_proxy", "socks5h://127.0.0.1:8081") ] );
    ( "has_proxy_url_env_vars_detects_websocket_proxy_keys",
      N.has_proxy_url_env_vars
        [ ("wss_proxy", "http://127.0.0.1:3128") ] );
    ( "apply_proxy_env_overrides_sets_common_tool_vars",
      let env = apply [] in
      get env "HTTP_PROXY" = Some "http://127.0.0.1:3128"
      && get env "WS_PROXY" = Some "http://127.0.0.1:3128"
      && get env "WSS_PROXY" = Some "http://127.0.0.1:3128"
      && get env "npm_config_proxy" = Some "http://127.0.0.1:3128"
      && get env "ALL_PROXY" = Some "socks5h://127.0.0.1:8081"
      && get env "FTP_PROXY" = Some "socks5h://127.0.0.1:8081"
      && get env "NO_PROXY" = Some ""
      && get env N.proxy_active_env_key = Some "1"
      && get env N.allow_local_binding_env_key = Some "0"
      && get env N.electron_get_use_proxy_env_key = Some "true"
      && get env N.node_use_env_proxy_env_key = Some "1"
      && get env N.git_ssh_command_env_key = None );
    ( "apply_proxy_env_overrides_keeps_local_targets_direct_when_local_binding_enabled",
      get (apply ~allow_local_binding:true []) "NO_PROXY"
      = Some N.default_no_proxy_value );
    ( "apply_proxy_env_overrides_sets_only_expected_env_keys",
      List.for_all
        (fun (key, _) -> List.mem key N.proxy_env_keys)
        (apply []) );
    ( "apply_proxy_env_overrides_sets_mitm_ca_trust_bundle_vars",
      let path = "/tmp/codex-proxy/ca-bundle.pem" in
      let env = apply ~bundle:path [] in
      get env "NIX_SSL_CERT_FILE" = None
      && List.for_all
           (fun key -> get env key = Some path)
           (N.custom_ca_env_keys
            @ [ "DENO_CERT"; "CLOUDSDK_CORE_CUSTOM_CA_CERTS_FILE" ]) );
    ( "apply_proxy_env_overrides_preserves_command_scoped_mitm_ca_override",
      let command = "/tmp/command-ca.pem" in
      let path = "/tmp/codex-proxy/ca-bundle.pem" in
      let env =
        apply ~bundle:path
          [ ("REQUESTS_CA_BUNDLE", command);
            ("CLOUDSDK_CORE_CUSTOM_CA_CERTS_FILE", command);
            ("DENO_CERT", ""); ("NIX_SSL_CERT_FILE", command) ]
      in
      List.for_all
        (fun key -> get env key = Some command)
        [ "REQUESTS_CA_BUNDLE"; "CLOUDSDK_CORE_CUSTOM_CA_CERTS_FILE";
          "NIX_SSL_CERT_FILE" ]
      && get env "DENO_CERT" = Some ""
      && get env "SSL_CERT_FILE" = Some path );
    ( "apply_proxy_env_overrides_uses_http_for_all_proxy_without_socks",
      let env =
        apply ~socks_enabled:false ~allow_local_binding:true []
      in
      get env "ALL_PROXY" = Some "http://127.0.0.1:3128"
      && get env N.allow_local_binding_env_key = Some "1" );
    ( "apply_proxy_env_overrides_uses_plain_http_proxy_url",
      let env = apply [] in
      get env "HTTP_PROXY" = Some "http://127.0.0.1:3128"
      && get env "HTTPS_PROXY" = Some "http://127.0.0.1:3128"
      && get env "WS_PROXY" = Some "http://127.0.0.1:3128"
      && get env "WSS_PROXY" = Some "http://127.0.0.1:3128"
      && get env "ALL_PROXY" = Some "socks5h://127.0.0.1:8081"
      && get env N.git_ssh_command_env_key = None );
    ( "apply_proxy_env_overrides_preserves_existing_git_ssh_command",
      let existing =
        "ssh -o ProxyCommand='tsh proxy ssh --cluster=dev %r@%h:%p'"
      in
      get
        (apply ~on_macos:true
           [ (N.git_ssh_command_env_key, existing) ])
        N.git_ssh_command_env_key
      = Some existing );
    ( "apply_proxy_env_overrides_preserves_unmarked_git_ssh_command_with_proxy_shape",
      let existing =
        "ssh -o ProxyCommand='nc -X 5 -x 127.0.0.1:8081 %h %p'"
      in
      get
        (apply ~on_macos:true
           [ (N.git_ssh_command_env_key, existing) ])
        N.git_ssh_command_env_key
      = Some existing );
    ( "apply_proxy_env_overrides_refreshes_previous_codex_proxy_git_ssh_command",
      (* socks port moves 8081 -> 48081 in this arm *)
      let env =
        N.apply_proxy_env_overrides ~on_macos:true
          [ ( N.git_ssh_command_env_key,
              N.codex_proxy_git_ssh_command "127.0.0.1:8081" ) ]
          ~http_addr:"127.0.0.1:43128"
          ~socks_addr:"127.0.0.1:48081" ~socks_enabled:true
          ~allow_local_binding:false
      in
      get env N.git_ssh_command_env_key
      = Some (N.codex_proxy_git_ssh_command "127.0.0.1:48081") ) ]

(* ---- mitm_hook.rs validate / compile / evaluate ---- *)

let github_hook =
  { H.cfg_host = "api.github.com";
    H.cfg_matcher =
      { H.default_mitm_hook_match_config with
        H.cfg_methods = [ "POST"; "PUT" ];
        H.cfg_path_prefixes = [ "/repos/openai/" ] };
    H.cfg_actions =
      { H.default_mitm_hook_actions_config with
        H.cfg_strip_request_headers = [ "authorization" ];
        H.cfg_inject_request_headers =
          [ { H.default_injected_header_config with
              H.cfg_name = "authorization";
              H.cfg_secret_env_var = Some "CODEX_GITHUB_TOKEN";
              H.cfg_prefix = Some "Bearer " } ] } }

let config hooks = { H.np_mitm = true; H.np_mitm_hooks = hooks }

let validate hooks =
  H.validate_mitm_hook_config H.default_hook_compile_ops
    (config hooks)

let compile hooks =
  H.compile_mitm_hooks_with_resolvers H.default_hook_compile_ops
    (config hooks)
    ~resolve_env_var:(fun _ -> Some "abc")
    ~read_secret_file:(fun _ -> Error "unexpected file lookup")

let origin = { H.origin_scheme = "https"; H.origin_port = 443 }

let evaluate hooks req =
  H.evaluate_mitm_hooks hooks "api.github.com" req origin None

let request ?(query : string option = None) ?(headers = []) method_ path =
  H.make_request ~query ~headers ~method_ ~path ()

let matched_value = function
  | H.Matched actions -> (
      match actions.H.actions_inject_request_headers with
      | [ header ] -> Some header.H.resolved_value
      | _ -> None)
  | _ -> None

let is_matched = function H.Matched _ -> true | _ -> false

let with_hook hook f =
  match compile [ hook ] with Ok hooks -> f hooks | Error _ -> false

let set_inject hook f =
  match hook.H.cfg_actions.H.cfg_inject_request_headers with
  | [ header ] ->
      { hook with
        H.cfg_actions =
          { hook.H.cfg_actions with
            H.cfg_inject_request_headers = [ f header ] } }
  | _ -> hook

let mitm_checks =
  [ ( "rejects_secret_user_agent_before_loading_the_source",
      List.for_all
        (fun placeholder ->
          match
            H.validate_injected_headers
              [ { H.default_injected_header_config with
                  H.cfg_name = "User-Agent";
                  H.cfg_secret_env_var = Some "PROXY_SECRET";
                  H.cfg_placeholder = placeholder } ]
          with
          | Error _ -> true
          | Ok () -> false)
        [ None; Some "guest" ] );
    ( "validate_requires_mitm_for_hooks",
      err_contains "network.mitm_hooks requires network.mitm = true"
        (H.validate_mitm_hook_config H.default_hook_compile_ops
           { H.np_mitm = false; H.np_mitm_hooks = [ github_hook ] }) );
    ( "validate_allows_hooks_in_full_mode",
      (* full mode is not a validate input upstream beyond the
         config projection; hooks validate with mitm on *)
      validate [ github_hook ] = Ok () );
    ( "validate_rejects_body_matchers_for_now",
      err_contains "match.body is reserved"
        (validate
           [ { github_hook with
               H.cfg_matcher =
                 { github_hook.H.cfg_matcher with
                   H.cfg_body =
                     Some
                       (H.Body_config
                          "{\"repository\":\"openai/codex\"}") } } ]) );
    ( "validate_rejects_relative_secret_file",
      err_contains "secret_file must be an absolute path"
        (validate
           [ set_inject github_hook (fun header ->
                 { header with
                   H.cfg_secret_env_var = None;
                   H.cfg_secret_file = Some "token.txt" }) ]) );
    ( "validate_rejects_dual_secret_sources",
      err_contains "exactly one of secret_env_var or secret_file"
        (validate
           [ set_inject github_hook (fun header ->
                 { header with
                   H.cfg_secret_file = Some "/tmp/github-token" }) ]) );
    ( "compile_resolves_env_backed_injected_headers",
      match
        H.compile_mitm_hooks_with_resolvers
          H.default_hook_compile_ops (config [ github_hook ])
          ~resolve_env_var:(fun name ->
            if name = "CODEX_GITHUB_TOKEN" then Some "ghp-secret"
            else None)
          ~read_secret_file:(fun _ ->
            Error "unexpected file lookup")
      with
      | Ok hooks -> (
          match List.assoc_opt "api.github.com" hooks with
          | Some [ hook ] -> (
              match
                hook.H.hook_actions.H.actions_inject_request_headers
              with
              | [ header ] ->
                  header.H.resolved_source
                  = H.Env_var "CODEX_GITHUB_TOKEN"
                  && header.H.resolved_value = "Bearer ghp-secret"
              | _ -> false)
          | _ -> false)
      | Error _ -> false );
    ( "compile_resolves_file_backed_injected_headers",
      let path, oc = Filename.open_temp_file "occx-hook" ".txt" in
      output_string oc "ghp-file-secret\n";
      close_out oc;
      let hook =
        set_inject github_hook (fun header ->
            { header with
              H.cfg_secret_env_var = None;
              H.cfg_secret_file = Some path })
      in
      let result =
        H.compile_mitm_hooks H.default_hook_compile_ops
          (config [ hook ])
      in
      (try Sys.remove path with Sys_error _ -> ());
      match result with
      | Ok hooks -> (
          match List.assoc_opt "api.github.com" hooks with
          | Some [ compiled ] -> (
              match
                compiled.H.hook_actions
                  .H.actions_inject_request_headers
              with
              | [ header ] ->
                  header.H.resolved_value = "Bearer ghp-file-secret"
              | _ -> false)
          | _ -> false)
      | Error _ -> false );
    ( "evaluate_returns_first_matching_hook",
      let first =
        { github_hook with
          H.cfg_matcher =
            { github_hook.H.cfg_matcher with
              H.cfg_schemes = [ "https" ]; H.cfg_ports = [ 443 ] } }
      in
      let second =
        set_inject github_hook (fun header ->
            { header with H.cfg_prefix = Some "Token " })
      in
      match compile [ first; second ] with
      | Error _ -> false
      | Ok hooks ->
          let req =
            request ~headers:[ ("x-trace", [ "1" ]) ] "POST"
              "/repos/openai/codex/issues"
          in
          matched_value (evaluate hooks req) = Some "Bearer abc"
          && (match evaluate hooks req with
              | H.Matched actions ->
                  not
                    (contains_sub
                       (H.mitm_hook_actions_debug actions)
                       "Bearer abc")
              | _ -> false)
          && List.for_all
               (fun (scheme, port) ->
                 matched_value
                   (H.evaluate_mitm_hooks hooks "api.github.com" req
                      { H.origin_scheme = scheme;
                        H.origin_port = port }
                      None)
                 = Some "Token abc")
               [ ("http", 443); ("https", 8443) ] );
    ( "evaluate_matches_query_and_header_constraints",
      let hook =
        { github_hook with
          H.cfg_matcher =
            { github_hook.H.cfg_matcher with
              H.cfg_query =
                [ ("state", [ "open"; "triage" ]) ];
              H.cfg_headers =
                [ ("x-github-api-version", [ "2022-11-28" ]) ] } }
      in
      with_hook hook (fun hooks ->
          is_matched
            (evaluate hooks
               (request ~query:(Some "state=open&per_page=10")
                  ~headers:
                    [ ("x-github-api-version", [ "2022-11-28" ]) ]
                  "POST" "/repos/openai/codex/issues"))) );
    ( "credential_hooks_reject_ambiguous_query_and_header_values",
      let hook =
        { github_hook with
          H.cfg_matcher =
            { github_hook.H.cfg_matcher with
              H.cfg_methods = [ "post"; "ReadItem" ];
              H.cfg_query = [ ("tenant", [ "good" ]) ];
              H.cfg_headers = [ ("x-tenant", [ "pattern:good*" ]) ] } }
      in
      let hook =
        set_inject hook (fun header ->
            { header with H.cfg_placeholder = Some "dummy" })
      in
      with_hook hook (fun hooks ->
          let run query tenants method_ =
            is_matched
              (evaluate hooks
                 (request ~query:(Some query)
                    ~headers:
                      [ ("authorization", [ "dummy" ]);
                        ("x-tenant", tenants) ]
                    method_ "/repos/openai/issues"))
          in
          List.for_all
            (fun (query, tenants, allowed) ->
              run query tenants "POST" = allowed)
            [ ("tenant=good", [ "good" ], true);
              ("tenant=bad&tenant=good", [ "good" ], false);
              ("tenant=good&tenant=bad", [ "good" ], false);
              ("tenant=good&%74enant=bad", [ "good" ], false);
              ("tenant=good", [ "good"; "bad" ], false);
              ("tenant=good", [ "bad"; "good" ], false);
              ("tenant=good", [ "good, bad" ], false) ]
          && List.for_all
               (fun (method_, matched) ->
                 run "tenant=good" [ "good" ] method_ = matched)
               [ ("post", false); ("ReadItem", true);
                 ("READITEM", false) ]) );
    ( "evaluate_matches_wildcard_path_query_and_header_constraints",
      let hook =
        { github_hook with
          H.cfg_matcher =
            { github_hook.H.cfg_matcher with
              H.cfg_path_prefixes =
                [ "pattern:/repos/*/codex/issues*" ];
              H.cfg_query = [ ("state", [ "pattern:op*" ]) ];
              H.cfg_headers =
                [ ( "x-github-api-version",
                    [ "pattern:2022*preview" ] ) ] } }
      in
      with_hook hook (fun hooks ->
          is_matched
            (evaluate hooks
               (request ~query:(Some "state=open")
                  ~headers:
                    [ ( "x-github-api-version",
                        [ "2022-11-28-preview" ] ) ]
                  "POST" "/repos/openai/codex/issues"))) );
    ( "validate_rejects_invalid_wildcard_path_pattern",
      err_contains "invalid glob pattern"
        (validate
           [ { github_hook with
               H.cfg_matcher =
                 { github_hook.H.cfg_matcher with
                   H.cfg_path_prefixes = [ "pattern:/repos/[" ] } } ]) );
    ( "evaluate_path_wildcard_does_not_cross_segment_boundaries",
      let hook =
        { github_hook with
          H.cfg_matcher =
            { github_hook.H.cfg_matcher with
              H.cfg_path_prefixes =
                [ "pattern:/repos/*/codex/issues*" ] } }
      in
      with_hook hook (fun hooks ->
          evaluate hooks
            (request "POST" "/repos/openai/private/codex/issues")
          = H.Hooked_host_no_match) );
    ( "evaluate_rejects_paths_that_upstream_may_normalize",
      let hook =
        { github_hook with
          H.cfg_matcher =
            { github_hook.H.cfg_matcher with
              H.cfg_methods = [ "GET" ];
              H.cfg_path_prefixes =
                [ "pattern:/openai/openai/**" ] } }
      in
      with_hook hook (fun hooks ->
          List.for_all
            (fun path ->
              evaluate hooks (request "GET" path)
              = H.Hooked_host_no_match)
            [ "/openai/openai/../codex";
              "/openai/openai/%2e%2e/codex";
              "/openai/openai/%2E%2E/codex";
              "/openai/openai/.%2e/codex";
              "/openai/openai/%2e./codex";
              "/openai/openai/%252e%252e/codex";
              "/openai/openai/%2f..%2fcodex";
              "/openai/openai/%5c..%5ccodex";
              "/openai/openai/%2e%2e/%2e%2e/microsoft/vscode" ]) );
    ( "evaluate_treats_glob_metacharacters_as_literal_without_glob_prefix",
      let hook =
        { github_hook with
          H.cfg_matcher =
            { github_hook.H.cfg_matcher with
              H.cfg_path_prefixes = [ "/repos/[draft]/" ];
              H.cfg_query = [ ("state", [ "op*" ]) ];
              H.cfg_headers =
                [ ("x-github-api-version", [ "2022-11-28[preview]" ]) ]
            } }
      in
      with_hook hook (fun hooks ->
          is_matched
            (evaluate hooks
               (request ~query:(Some "state=op*")
                  ~headers:
                    [ ( "x-github-api-version",
                        [ "2022-11-28[preview]" ] ) ]
                  "POST" "/repos/[draft]/codex/issues"))
          && evaluate hooks
               (request ~query:(Some "state=open")
                  ~headers:
                    [ ("x-github-api-version", [ "2022-11-28-preview" ]) ]
                  "POST" "/repos/draft/codex/issues")
             = H.Hooked_host_no_match) );
    ( "evaluate_allows_literal_values_with_reserved_prefixes",
      let hook =
        { github_hook with
          H.cfg_matcher =
            { github_hook.H.cfg_matcher with
              H.cfg_query = [ ("state", [ "literal:pattern:*" ]) ];
              H.cfg_headers =
                [ ("x-github-api-version", [ "literal:pattern:*" ]) ]
            } }
      in
      with_hook hook (fun hooks ->
          is_matched
            (evaluate hooks
               (request ~query:(Some "state=pattern%3A%2A")
                  ~headers:
                    [ ("x-github-api-version", [ "pattern:*" ]) ]
                  "POST" "/repos/openai/codex/issues"))
          && evaluate hooks
               (request ~query:(Some "state=pattern%3Aopen")
                  ~headers:
                    [ ("x-github-api-version", [ "pattern:preview" ]) ]
                  "POST" "/repos/openai/codex/issues")
             = H.Hooked_host_no_match) );
    ( "evaluate_returns_hooked_host_no_match_when_query_constraint_fails",
      let hook =
        { github_hook with
          H.cfg_matcher =
            { github_hook.H.cfg_matcher with
              H.cfg_query = [ ("state", [ "open" ]) ] } }
      in
      with_hook hook (fun hooks ->
          evaluate hooks
            (request ~query:(Some "state=closed") "POST"
               "/repos/openai/codex/issues")
          = H.Hooked_host_no_match) );
    ( "evaluate_returns_no_hooks_for_unconfigured_host",
      evaluate [] (request "POST" "/repos/openai/codex/issues")
      = H.No_hooks_for_host ) ]

let checks = config_checks @ proxy_env_checks @ mitm_checks
