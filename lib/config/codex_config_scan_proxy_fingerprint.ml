(* Round 18 T1 config: crate goldens r18 + differential
   scan registry expansion.  Registration only: nothing
   here executes a comparison against the oracle, a
   crate, or the network (hard instruction to
   2026-12-24 07:36 CST).  Computed goldens run over
   the round-18 bodies; pending entries name the exact
   capture that closes them and never pass (round-12
   gate).  The scan expansion adds the config surfaces
   the round-17 registry (48 entries) had folded into
   broader rows or not yet registered, each with
   upstream source at 52baeae, occx module, comparison
   method and known version deviation (CONTRACT.md
   section 7 skew policy).

   Reuse (iron rule, copy-style; config links only
   unix/str, never ocaml_opencode_lib): registry types
   and validation from Codex_config_differential_scan,
   precomputed registry/gate from Codex_config_pac_javascript_interpreter,
   bodies from the round-18 modules.  ococ has no
   differential scan registry; shape follows rounds
   10/11/17. *)

module Interp = Codex_config_pac_javascript_interpreter
module DifferentialScan = Codex_config_differential_scan
module WindowsProxyAuth = Codex_config_windows_proxy_auth
module FingerprintPrecision = Codex_config_fingerprint_precision
module T = Codex_toml

let goldens18_coverage =
  [ ("scan registry expansion",
     "cfg-49..cfg-72 surfaces, methods, skew");
    ("registry merge validation",
     "72 entries, unique ids, census by method");
    ("crate goldens r18",
     "computed over r18 bodies; pending never passes") ]

(* ---------- differential scan registry expansion ---------- *)

let entry = DifferentialScan.entry
let skew_none = DifferentialScan.skew_none
let skew_oracle_older = DifferentialScan.skew_oracle_older
let skew_crate = DifferentialScan.skew_crate
let skew_platform = DifferentialScan.skew_platform

let differential_scan_expansion_r18 =
  [ entry "cfg-49" "windows proxy CONNECT 407 auth (Negotiate/NTLM)"
      "http-client/src/windows_proxy_auth.rs"
      "Codex_config_windows_proxy_auth" DifferentialScan.Method_platform_capture
      skew_platform;
    entry "cfg-50" "custom CA probe binary env/exit behaviour"
      "http-client/src/bin/custom_ca_probe.rs, custom_ca.rs"
      "Codex_config_windows_proxy_auth" DifferentialScan.Method_state_compare
      skew_oracle_older;
    entry "cfg-51" "toml Datetime Display normalization in fingerprint"
      "config/src/fingerprint.rs (toml crate Datetime)"
      "Codex_config_fingerprint_precision" DifferentialScan.Method_crate_golden
      skew_crate;
    entry "cfg-52" "config version fingerprint canonical JSON bytes"
      "config/src/fingerprint.rs, state.rs"
      "Codex_config_fingerprint_precision/Codex_config_layer_stack_state"
      DifferentialScan.Method_state_compare skew_oracle_older;
    entry "cfg-53" "host name FQDN resolution + normalization"
      "config/src/host_name.rs"
      "Codex_config_fingerprint_precision/Codex_config_layer_stack_state"
      DifferentialScan.Method_platform_capture skew_platform;
    entry "cfg-54" "config origins map incl. structured toggles"
      "config/src/fingerprint.rs record_origins, merge.rs"
      "Codex_config_fingerprint_precision/Codex_config_merge"
      DifferentialScan.Method_state_compare skew_oracle_older;
    entry "cfg-55" "key alias normalization + base-only variant"
      "config/src/key_aliases.rs"
      "Codex_config_fingerprint_precision/Codex_config_merge"
      DifferentialScan.Method_state_compare skew_oracle_older;
    entry "cfg-56" "windows proxy named-pipe adapter lifecycle"
      "http-client/src/windows_proxy_auth/pipe.rs"
      "Codex_config_windows_proxy_auth" DifferentialScan.Method_platform_capture
      skew_platform;
    entry "cfg-57" "application + storage requirements"
      "config/src/application_requirements.rs, \
       application_storage_requirements.rs"
      "Codex_config_requirements" DifferentialScan.Method_state_compare
      skew_oracle_older;
    entry "cfg-58" "browser/computer-use + in-app browser requirements"
      "config/src/browser_computer_use_requirements.rs, \
       in_app_browser_requirements.rs, browser_use.rs, \
       computer_use.rs"
      "Codex_config_requirements/Codex_config_extensions"
      DifferentialScan.Method_oracle_bytes skew_oracle_older;
    entry "cfg-59" "filesystem constraints + permission profiles"
      "config/src/filesystem_constraints.rs, \
       permission_config.rs"
      "Codex_config_requirements/Codex_config_permissions"
      DifferentialScan.Method_pty skew_oracle_older;
    entry "cfg-60" "OTel requirements exact merge + headers helper"
      "config/src/config_requirements.rs (otel), \
       requirements_layers/*"
      "Codex_config_requirements" DifferentialScan.Method_state_compare
      skew_oracle_older;
    entry "cfg-61" "network requirements domains + header injections"
      "config/src/requirements_layers/network.rs"
      "Codex_config_requirements" DifferentialScan.Method_state_compare
      skew_oracle_older;
    entry "cfg-62" "credential file requirements + profile rename"
      "config/src/requirements_layers/* (credentials)"
      "Codex_config_requirements" DifferentialScan.Method_state_compare
      skew_oracle_older;
    entry "cfg-63" "marketplace/plugin/mcp edit write-back details"
      "config/src/marketplace_edit.rs, plugin_edit.rs, mcp_edit.rs"
      "Codex_toml_edit" DifferentialScan.Method_state_compare
      skew_oracle_older;
    entry "cfg-64" "TUI keymap chords + mouse scroll + announcements"
      "config/src/tui_keymap.rs, tui_mouse_scroll.rs, \
       workspace_announcements.rs"
      "Codex_config_tui" DifferentialScan.Method_pty skew_oracle_older;
    entry "cfg-65" "guardian policy + feature policy constraints"
      "config/src/guardian.rs, guardian_policy.rs, \
       feature_policy.rs"
      "Codex_config_extensions" DifferentialScan.Method_oracle_bytes
      skew_oracle_older;
    entry "cfg-66" "skills config + hooks composition conflicts"
      "config/src/skills_config.rs, hook_config.rs, \
       requirements_layers/hooks.rs"
      "Codex_config_extensions/Codex_config_requirements"
      DifferentialScan.Method_state_compare skew_oracle_older;
    entry "cfg-67" "cloud config metrics tags + validation errors"
      "cloud-config/src/metrics.rs, validation.rs"
      "Codex_config_cloud_bundle_delivery" DifferentialScan.Method_mock_sse
      skew_oracle_older;
    entry "cfg-68" "config-server source identity + cache namespace"
      "config/src/config_server.rs, \
       cloud-config/src/config_server.rs, config_source.rs"
      "Codex_config_cloud_bundle_delivery" DifferentialScan.Method_mock_sse
      skew_oracle_older;
    entry "cfg-69" "MCP header helper + EMA cancellation"
      "config/src/mcp_header_helper.rs, mcp_ema.rs, \
       mcp_ema_cancellation.rs"
      "Codex_config_mcp" DifferentialScan.Method_mock_sse
      skew_oracle_older;
    entry "cfg-70" "model provider defaults + requirements fallback"
      "config/src/model_provider_defaults.rs, \
       model_provider_requirements.rs"
      "Codex_config_model_provider" DifferentialScan.Method_oracle_bytes
      skew_oracle_older;
    entry "cfg-71" "exec policy requirements rules composition"
      "config/src/requirements_exec_policy.rs, \
       requirements_layers/rules.rs"
      "Codex_config_requirements" DifferentialScan.Method_state_compare
      skew_oracle_older;
    entry "cfg-72" "codex-home symlink + project root markers"
      "config/src/codex_home_symlink.rs, \
       project_root_markers.rs, loader/project_discovery.rs"
      "Codex_config_layer_stack_state" DifferentialScan.Method_state_compare skew_none ]

let scan_expansion_count = List.length differential_scan_expansion_r18

let differential_scan_registry_r18 =
  DifferentialScan.differential_scan_registry
  @ differential_scan_expansion_r18

let scan_registry_r18_count =
  List.length differential_scan_registry_r18

let scan_registry_r18_validate () =
  DifferentialScan.scan_registry_validate differential_scan_registry_r18

let scan_registry_r18_census () =
  List.map
    (fun method_ ->
      ( DifferentialScan.diff_method_to_string method_,
        List.length
          (List.filter
             (fun e -> e.DifferentialScan.ds_method = method_)
             differential_scan_registry_r18) ))
    [ DifferentialScan.Method_oracle_bytes; DifferentialScan.Method_pty;
      DifferentialScan.Method_mock_sse; DifferentialScan.Method_state_compare;
      DifferentialScan.Method_crate_golden;
      DifferentialScan.Method_platform_capture ]

(* ---------- pending differentials r18 ---------- *)

type pending18 = {
  p18_id : string;
  p18_surface : string;
  p18_scan_id : string;
  p18_capture : string;
}

let pending_differentials_r18 =
  [ { p18_id = "r18-windows-proxy-auth";
      p18_surface = "libcurl Negotiate/NTLM token exchange";
      p18_scan_id = "cfg-49";
      p18_capture =
        "Windows host, CONNECT 407 proxy, capture auth \
         sequence + authenticated prefix bytes" };
    { p18_id = "r18-pipe-lifecycle";
      p18_surface = "named-pipe busy/remote-client behaviour";
      p18_scan_id = "cfg-56";
      p18_capture =
        "Windows host, concurrent pipe opens, ERROR_PIPE_BUSY \
         timing vs prepare-next-before-serve" };
    { p18_id = "r18-toml-datetime-display";
      p18_surface = "toml Datetime Display normalization";
      p18_scan_id = "cfg-51";
      p18_capture =
        "pinned toml crate: lowercase t/z, space separator, \
         fractional trailing zeros, offset spellings" };
    { p18_id = "r18-fingerprint-bytes";
      p18_surface = "version_for_toml canonical bytes";
      p18_scan_id = "cfg-52";
      p18_capture =
        "oracle state compare: config version strings for \
         float/datetime/escape-bearing layers" };
    { p18_id = "r18-host-name-platform";
      p18_surface = "AI_CANONNAME / PhysicalDnsFullyQualified";
      p18_scan_id = "cfg-53";
      p18_capture =
        "macOS/Windows host with short kernel name + FQDN \
         resolver entry" };
    { p18_id = "r18-ca-probe-live";
      p18_surface = "custom_ca_probe HTTPS POST outcome";
      p18_scan_id = "cfg-50";
      p18_capture =
        "local mock HTTPS endpoint returning ok / non-ok / \
         error status, per-process env matrix" };
    { p18_id = "r18-curl-setter-errors";
      p18_surface = "curl option setter failure Display";
      p18_scan_id = "cfg-49";
      p18_capture =
        "pinned curl crate error strings per setter in \
         curl_option_plan order" };
    { p18_id = "r18-ryu-zmij-bytes";
      p18_surface = "zmij float digits in fingerprint JSON";
      p18_scan_id = "cfg-52";
      p18_capture =
        "zmij 1.0.19 crate byte output for boundary floats \
         (carried pending from r17, cfg-22)" } ]

(* ---------- computed goldens r18 ---------- *)

let precomputed_goldens_r18 =
  let entry id input expected source =
    { Interp.pe_id = id;
      Interp.pe_kind = Interp.Pre_generic_text;
      Interp.pe_input = input;
      Interp.pe_expected = expected;
      Interp.pe_source = source }
  in
  [ entry "r18-proxy-auth-gate"
      "https target + credential-free proxy route"
      "gate-shape" "windows_proxy_auth.rs can_authenticate_route";
    entry "r18-curl-option-plan"
      "setter sequence + resolve entry + auth flags"
      "curl-plan-shape" "windows_proxy_auth.rs connect_windows_proxy";
    entry "r18-auth-loop-fold"
      "expected-peer gate, reconnect shutdown, selection"
      "auth-loop-shape" "windows_proxy_auth.rs select loop";
    entry "r18-prefix-drain"
      "8192 recv, Again readiness, prefix chain"
      "drain-shape" "windows_proxy_auth.rs prefix drain";
    entry "r18-pipe-adapter"
      "pipe path, options, serve action, timeout wording"
      "pipe-shape" "windows_proxy_auth/pipe.rs";
    entry "r18-ca-probe"
      "env matrix, builder plan, response verdict, exit"
      "probe-shape" "bin/custom_ca_probe.rs";
    entry "r18-fingerprint-canonical"
      "float/datetime/escape/sort canonical bytes"
      "fingerprint-shape" "fingerprint.rs version_for_toml";
    entry "r18-record-origins"
      "toggle double recording + include gate"
      "origins-shape" "fingerprint.rs record_origins";
    entry "r18-key-aliases"
      "remove-first drop + append order + base-only"
      "alias-shape" "key_aliases.rs";
    entry "r18-host-name"
      "Unicode trim, dots, lossy, FQDN fallback"
      "hostname-shape" "host_name.rs";
    entry "r18-scan-expansion"
      "72 surfaces validate + census"
      "scan18-shape" "COVERAGE.md scan registry r18";
    entry "r18-windows-proxy-auth" "Negotiate/NTLM exchange"
      "<pending:Windows platform capture>"
      "platform, differential loop";
    entry "r18-pipe-lifecycle" "named-pipe OS behaviour"
      "<pending:Windows platform capture>"
      "platform, differential loop";
    entry "r18-toml-datetime-display" "Datetime Display spellings"
      "<pending:toml crate byte output>"
      "real crate, differential loop";
    entry "r18-fingerprint-bytes" "canonical JSON byte identity"
      "<pending:oracle state compare>"
      "oracle, differential loop";
    entry "r18-host-name-platform" "canonname/computer-name"
      "<pending:platform capture>"
      "platform, differential loop";
    entry "r18-ca-probe-live" "probe HTTPS outcome"
      "<pending:mock HTTPS capture>"
      "mock, differential loop";
    entry "r18-curl-setter-errors" "curl setter Display strings"
      "<pending:curl crate byte output>"
      "real crate, differential loop";
    entry "r18-ryu-zmij-bytes" "zmij digit choice"
      "<pending:zmij 1.0.19 crate byte output>"
      "real crate, differential loop" ]

let precomputed_actual_r18 entry =
  match entry.Interp.pe_id with
  | "r18-proxy-auth-gate" ->
      let proxy =
        { WindowsProxyAuth.uf_scheme = "http";
          uf_username = "";
          uf_password = None;
          uf_host_str = Some "proxy.example.com";
          uf_host = Some (WindowsProxyAuth.Host_domain "proxy.example.com");
          uf_port_or_known_default = Some 8080 }
      in
      let target =
        { proxy with
          WindowsProxyAuth.uf_scheme = "https";
          uf_host_str = Some "example.com";
          uf_port_or_known_default = Some 443 }
      in
      if
        WindowsProxyAuth.can_authenticate_route_full
          ~target_parsed:(Ok target) ~proxy_parsed:(Ok proxy)
          (WindowsProxyAuth.Route_proxy
             { rp_url = "http://proxy.example.com:8080";
               rp_no_proxy = None })
        && not
             (WindowsProxyAuth.can_authenticate_route_full
                ~target_parsed:
                  (Ok { target with WindowsProxyAuth.uf_scheme = "http" })
                ~proxy_parsed:(Ok proxy)
                (WindowsProxyAuth.Route_proxy
                   { rp_url = "http://proxy.example.com:8080";
                     rp_no_proxy = None }))
        && (match
              WindowsProxyAuth.parse_proxy_url
                (Ok { proxy with WindowsProxyAuth.uf_password = Some "" })
            with
            | Error e ->
                e.WindowsProxyAuth.ie_kind = WindowsProxyAuth.Kind_invalid_input
                && e.WindowsProxyAuth.ie_message
                   = WindowsProxyAuth.invalid_proxy_message
            | Ok _ -> false)
      then "gate-shape"
      else "gate-mismatch"
  | "r18-curl-option-plan" ->
      let plan =
        WindowsProxyAuth.curl_option_plan ~proxy_host:"proxy.example.com"
          ~local_port:49152 ~target_host:"example.com"
          ~target_port:443
      in
      if
        List.map WindowsProxyAuth.curl_option_name plan
        = [ "proxy"; "resolve"; "noproxy"; "url";
            "http_proxy_tunnel"; "connect_only";
            "proxy_username"; "proxy_password"; "proxy_auth";
            "progress" ]
        && List.nth plan 1
           = WindowsProxyAuth.Curl_resolve
               [ "proxy.example.com:49152:127.0.0.1" ]
        && WindowsProxyAuth.windows_proxy_curl_auth.WindowsProxyAuth.ca_gssnegotiate
        && WindowsProxyAuth.windows_proxy_curl_auth.WindowsProxyAuth.ca_ntlm
        && WindowsProxyAuth.curl_progress_continue
             ~cancellation_closed:false
        && not
             (WindowsProxyAuth.curl_progress_continue
                ~cancellation_closed:true)
      then "curl-plan-shape"
      else "curl-plan-mismatch"
  | "r18-auth-loop-fold" ->
      let peer = { WindowsProxyAuth.sa_ip = "127.0.0.1"; sa_port = 50001 } in
      let state =
        { WindowsProxyAuth.als_expected_peer = Some peer;
          als_connection_count = 0;
          als_authenticated_port = None }
      in
      let state', action =
        WindowsProxyAuth.auth_loop_step state (WindowsProxyAuth.Event_accepted peer)
      in
      if
        (match action with
         | WindowsProxyAuth.Action_spawn_connection
             { asc_shutdown_previous = true; _ } ->
             true
         | _ -> false)
        && state'.WindowsProxyAuth.als_expected_peer = None
        && snd
             (WindowsProxyAuth.auth_loop_step state
                (WindowsProxyAuth.Event_accepted
                   { peer with WindowsProxyAuth.sa_port = 50002 }))
           = WindowsProxyAuth.Action_ignore_accept
        && WindowsProxyAuth.select_authenticated
             [ Ok None; Error (WindowsProxyAuth.io_error_other "x");
               Ok (Some "halves") ]
           = Ok "halves"
      then "auth-loop-shape"
      else "auth-loop-mismatch"
  | "r18-prefix-drain" ->
      let calls = ref 0 in
      let recv () =
        incr calls;
        match !calls with
        | 1 -> WindowsProxyAuth.Recv_bytes "ab"
        | 2 -> WindowsProxyAuth.Recv_again
        | _ -> WindowsProxyAuth.Recv_bytes ""
      in
      (match
         WindowsProxyAuth.drain_prefix ~recv
           ~wait_readable:(fun () -> Ok (WindowsProxyAuth.Recv_bytes "cd"))
       with
       | Ok "abcd" when WindowsProxyAuth.prefix_buffer_size = 8192 ->
           "drain-shape"
       | _ -> "drain-mismatch")
  | "r18-pipe-adapter" ->
      if
        WindowsProxyAuth.pipe_path ~pid:4242 ~id:7L
        = "\\\\.\\pipe\\codex-proxy-auth-4242-7"
        && WindowsProxyAuth.pipe_first_options.WindowsProxyAuth.pso_first_pipe_instance
        && not
             WindowsProxyAuth.pipe_next_options.WindowsProxyAuth.pso_first_pipe_instance
        && WindowsProxyAuth.pipe_serve_action ~connect_ok:true
             ~create_next_ok:true ~first_upstream_left:true
           = WindowsProxyAuth.Serve_reuse_first_upstream
        && (match
              WindowsProxyAuth.connect_with_timeout
                ~timeout_seconds:(Some 5) WindowsProxyAuth.Connect_elapsed
            with
            | Error e ->
                e.WindowsProxyAuth.ie_kind = WindowsProxyAuth.Kind_timed_out
                && e.WindowsProxyAuth.ie_message
                   = WindowsProxyAuth.proxy_auth_timeout_message
            | Ok () -> false)
      then "pipe-shape"
      else "pipe-mismatch"
  | "r18-ca-probe" ->
      let plan =
        WindowsProxyAuth.probe_plan
          ~proxy_env:(WindowsProxyAuth.Env_utf8 "http://proxy:8080")
          ~url_env:(WindowsProxyAuth.Env_utf8 "https://example.com/")
          ~tls13_env:WindowsProxyAuth.Env_non_utf8
      in
      if
        plan.WindowsProxyAuth.pp_timeout_seconds = Some 5
        && plan.WindowsProxyAuth.pp_min_tls13
        && WindowsProxyAuth.probe_response_verdict ~status_is_success:true
             ~status_display:"200 OK" ~body:"ok"
           = Ok ()
        && (WindowsProxyAuth.probe_main_outcome (Ok ())).WindowsProxyAuth.pmo_exit_code
           = 0
        && (WindowsProxyAuth.probe_main_outcome (Error "x"))
             .WindowsProxyAuth.pmo_exit_code
           = 1
      then "probe-shape"
      else "probe-mismatch"
  | "r18-fingerprint-canonical" ->
      let value =
        T.Table
          [ ("b", T.Float infinity);
            ("a", T.Datetime ("2026-12-23T00:00:00Z", T.Offset_datetime));
            ("c", T.String "x\b\012y") ]
      in
      if
        FingerprintPrecision.canonical_json_precise value
        = "{\"a\":{\"$__toml_private_datetime\":\
           \"2026-12-23T00:00:00Z\"},\"b\":null,\
           \"c\":\"x\\b\\fy\"}"
        && String.length (FingerprintPrecision.version_for_toml_precise value)
           = 7 + 64
      then "fingerprint-shape"
      else "fingerprint-mismatch"
  | "r18-record-origins" ->
      let value =
        T.Table
          [ ( "features",
              T.Table
                [ ("guardianv2", T.Boolean true);
                  ("code_mode", T.Boolean false) ] ) ]
      in
      let origins =
        FingerprintPrecision.record_origins ~include_path:(fun _ -> true)
          ~meta:"user" value []
      in
      if
        List.mem_assoc "features.guardianv2" origins
        && List.mem_assoc "features.guardianv2.enabled" origins
        && List.mem_assoc "features.code_mode.enabled" origins
        && not (List.mem_assoc "features.code_mode" origins)
      then "origins-shape"
      else "origins-mismatch"
  | "r18-key-aliases" ->
      let blocked =
        FingerprintPrecision.normalize_key_aliases_precise
          (T.Table
             [ ( "tui",
                 T.Table
                   [ ("whimsy", T.Boolean true);
                     ("effects", T.String "flat") ] ) ])
      in
      let moved =
        FingerprintPrecision.normalize_key_aliases_precise
          (T.Table
             [ ( "agents",
                 T.Table [ ("max_threads", T.Integer 4L) ] ) ])
      in
      if
        blocked
        = T.Table
            [ ("tui", T.Table [ ("effects", T.String "flat") ]) ]
        && moved
           = T.Table
               [ ( "agents",
                   T.Table
                     [ ( "max_concurrent_threads_per_session",
                         T.Integer 4L ) ] ) ]
      then "alias-shape"
      else "alias-mismatch"
  | "r18-host-name" ->
      if
        FingerprintPrecision.normalize_host_name_precise " RUNNER-01.CI.EXAMPLE.COM. "
        = Some "runner-01.ci.example.com"
        && FingerprintPrecision.normalize_fqdn_candidate "runner-01" = None
        && FingerprintPrecision.utf8_lossy "a\xff b" = "a\xef\xbf\xbd b"
        && FingerprintPrecision.compute_host_name ~platform:FingerprintPrecision.Host_unix
             ~kernel_bytes:"runner-01"
             ~unix_canonames:
               [ Ok (Some "runner-01");
                 Ok (Some "RUNNER-01.CI.EXAMPLE.COM.") ]
             ~windows_computer_name:(Error "unused")
           = Some "runner-01.ci.example.com"
      then "hostname-shape"
      else "hostname-mismatch"
  | "r18-scan-expansion" ->
      if
        scan_expansion_count = 24
        && scan_registry_r18_count = 72
        && scan_registry_r18_validate () = Ok ()
      then "scan18-shape"
      else "scan18-mismatch"
  | _ -> entry.Interp.pe_expected

let precomputed_verify_r18 () =
  Interp.precomputed_run precomputed_goldens_r18
    precomputed_actual_r18

let goldens18_remaining_long_tail =
  [ "pending goldens r18-* close only in the differential \
     loop (platform/crate/mock capture); pending never passes";
    "differential scan execution itself (72 surfaces: \
     cfg-01..cfg-72 in COVERAGE.md)" ]
