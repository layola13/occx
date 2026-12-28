(* Unit-test transcription (semantic 1:1, assertion semantics
   only) of residual upstream sandbox surfaces not pinned by the
   earlier 207-case subset or the round-87 unit surface module
   (which pins execpolicy/tests/basic.rs):
   - linux-sandbox/src/proxy_routing_tests.rs pure planning (8)
   - linux-sandbox/src/seccomp_tests.rs (9, filter-table level;
     the live install is already probed by the selftest seccomp
     child and the negative interception probes)
   - sandboxing/src/sandbox_integrity/contents_tests.rs (5,
     through the writable-roots projection the checker consumes)
   - sandboxing/src/terminal_queries_tests.rs (2, responder
     byte machine; PTY spawn wiring is exercised elsewhere)
   - linux-sandbox/src/tcp_net_setup.rs resolver denial (1)
   - execpolicy/src/sandbox_migration_tests.rs (1)
   Each check is named after its upstream test.

   Platform-unavailable suites are registered blocked below,
   never fake-transcribed; platform_verified stays false.
   The two proxy_routing bridge tests need live sockets/threads
   and stay registered live-excluded, not claimed. *)

let platform_verified = false

let blocked_platform_suites =
  [ ("sandboxing/src/seatbelt*_tests.rs", 65,
     "macOS seatbelt execution surface unavailable on Linux");
    ("sandboxing/src/windows_tests.rs", 1,
     "Windows sandbox surface unavailable on Linux");
    ("sandboxing/src/launch.rs \
      windows_cwd_relative_denial_binding_keeps_tilde_patterns_home_relative",
     1, "Windows cwd/PathUri binding unavailable on Linux");
    ("mxc-sandbox/src/*_tests.rs", 25,
     "Windows mxc native launch unavailable on Linux");
    ("windows-sandbox-rs/src/**/*_tests.rs", 293,
     "Windows sandbox execution unavailable on Linux");
    ("windows-sandbox-service/src/**/*.rs", 66,
     "Windows sandbox service unavailable on Linux") ]

let blocked_platform_count =
  List.fold_left (fun acc (_, n, _) -> acc + n) 0 blocked_platform_suites

let live_excluded =
  [ "linux-sandbox/src/proxy_routing_tests.rs \
     a_reset_on_either_side_releases_the_bridge_permit";
    "linux-sandbox/src/proxy_routing_tests.rs \
     upload_failure_drains_the_pending_response" ]

let read_file path =
  let ic = open_in_bin path in
  let s = really_input_string ic (in_channel_length ic) in
  close_in ic;
  s

let write_file path s =
  let oc = open_out_bin path in
  output_string oc s;
  close_out oc

let mkdir_p path =
  let rec go p =
    if p <> "/" && p <> "." && not (Sys.file_exists p) then begin
      go (Filename.dirname p);
      Unix.mkdir p 0o755
    end
  in
  go path

let scratch name =
  let dir =
    Filename.concat (Filename.get_temp_dir_name ())
      (Printf.sprintf "occx-utest-sandbox-%s-%d" name (Unix.getpid ()))
  in
  mkdir_p dir;
  Unix.realpath dir

(* ---- seccomp filter evaluation (match action = EPERM) ---- *)

module S = Codex_seccomp

(* Upstream probes pass protocol zero in arg2. *)
let rule_matches rule arg0 =
  List.for_all
    (fun (c : S.condition) ->
      let arg = if c.arg_index = 0 then arg0 else 0 in
      match c.op with
      | S.Eq -> Int64.of_int arg = c.value
      | S.Ne -> Int64.of_int arg <> c.value)
    rule

let syscall_denied mode nr arg0 =
  List.exists
    (fun (e : S.syscall_rules) ->
      e.nr = nr && List.exists (fun r -> rule_matches r arg0) e.rules)
    (S.filter_for_mode mode).S.rules

let modes =
  [ S.Restricted; S.Proxy_routed S.Explicit;
    S.Proxy_routed S.Transparent_tcp; S.Vm_socket_restricted ]

let checks : (string * bool) list =
  let module R = Codex_linux_managed_proxy_routing in
  [ (* ---- proxy_routing_tests.rs ---- *)
    ( "unit proxy_routing recognizes_only_proxy_url_keys_written_by_managed_setup",
      List.for_all
        (fun (key, expected) -> R.is_proxy_env_key key = expected)
        [ ("HTTP_PROXY", true); ("http_proxy", true);
          ("WS_PROXY", true); ("wss_proxy", true);
          ("HtTp_PrOxY", false); ("pip_proxy", false); ("PATH", false) ] );
    ( "unit proxy_routing parses_loopback_proxy_endpoint",
      R.parse_loopback_proxy_endpoint "http://127.0.0.1:43128"
      = Some { R.ip = "127.0.0.1"; port = 43128 } );
    ( "unit proxy_routing ignores_non_loopback_proxy_endpoint",
      R.parse_loopback_proxy_endpoint "http://example.com:3128" = None );
    ( "unit proxy_routing plan_proxy_routes_only_includes_permitted_loopback_endpoints",
      let env =
        [ ("HTTP_PROXY", "http://127.0.0.1:43128");
          ("HTTPS_PROXY", "http://example.com:3128");
          ("HtTp_PrOxY", "http://127.0.0.1:32102");
          ("PATH", "/usr/bin") ]
      in
      (match R.plan_proxy_routes env ~loopback_ports:[] with
      | Ok plan -> plan.R.routes = []
      | Error _ -> false)
      && (match R.plan_proxy_routes env ~loopback_ports:[ 43128 ] with
         | Ok plan ->
             plan.R.has_proxy_config
             && plan.R.routes
                = [ { R.env_key = "HTTP_PROXY";
                      endpoint = { R.ip = "127.0.0.1"; port = 43128 } } ]
         | Error _ -> false)
      && R.plan_proxy_routes
           (env @ [ ("ALL_PROXY", "http://127.0.0.1:32102") ])
           ~loopback_ports:[ 43128 ]
         = Error "proxy endpoint is outside the managed sandbox context" );
    ( "unit proxy_routing attribution_token_is_extracted_before_proxy_route_planning",
      R.extract_attribution_token_and_plan
        [ ("HTTP_PROXY", "http://127.0.0.1:43128");
          (R.proxy_attribution_token_env_key, "exec-token") ]
        ~loopback_ports:[ 43128 ]
      = Ok
          ( Some "exec-token",
            { R.routes =
                [ { R.env_key = "HTTP_PROXY";
                    endpoint = { R.ip = "127.0.0.1"; port = 43128 } } ];
              has_proxy_config = true } ) );
    ( "unit proxy_routing rewrites_proxy_url_to_local_loopback_port",
      R.rewrite_proxy_env_value "socks5h://127.0.0.1:8081" 43210
      = Some "socks5h://127.0.0.1:43210" );
    ( "unit proxy_routing default_proxy_ports_match_expected_schemes",
      R.default_proxy_port "http" = 80
      && R.default_proxy_port "https" = 443
      && R.default_proxy_port "socks5h" = 1080 );
    ( "unit proxy_routing proxy_route_spec_serialization_omits_proxy_urls",
      R.proxy_route_spec_to_json
        [ { R.env_key = "HTTP_PROXY"; control_fd = 3 } ]
      = "{\"routes\":[{\"env_key\":\"HTTP_PROXY\",\"control_fd\":3}]}" );
    (* ---- seccomp_tests.rs ---- *)
    ( "unit seccomp request_key_respects_network_policy",
      List.for_all
        (fun mode ->
          syscall_denied mode S.sys_request_key 0
          = (mode <> S.Vm_socket_restricted))
        modes );
    ( "unit seccomp managed_network_enforces_seccomp_even_for_full_network_policy",
      S.should_install_network_seccomp ~network_enabled:true
        ~allow_network_for_proxy:true );
    ( "unit seccomp full_network_policy_without_managed_network_skips_seccomp",
      not
        (S.should_install_network_seccomp ~network_enabled:true
           ~allow_network_for_proxy:false) );
    ( "unit seccomp restricted_network_policy_always_installs_seccomp",
      S.should_install_network_seccomp ~network_enabled:false
        ~allow_network_for_proxy:false
      && S.should_install_network_seccomp ~network_enabled:false
           ~allow_network_for_proxy:true );
    ( "unit seccomp managed_proxy_routes_use_proxy_routed_seccomp_mode",
      S.network_seccomp_mode ~network_enabled:true
        ~allow_network_for_proxy:true ~proxy_routing:(Some S.Explicit)
      = Some (S.Proxy_routed S.Explicit) );
    ( "unit seccomp restricted_network_without_proxy_routing_uses_restricted_mode",
      S.network_seccomp_mode ~network_enabled:false
        ~allow_network_for_proxy:false ~proxy_routing:None
      = Some S.Restricted );
    ( "unit seccomp full_network_without_managed_proxy_skips_network_seccomp_mode",
      S.network_seccomp_mode ~network_enabled:true
        ~allow_network_for_proxy:false ~proxy_routing:None
      = None );
    ( "unit seccomp x32_restricted_syscalls_are_denied",
      List.for_all
        (fun mode ->
          let denied =
            [ (425, 425); (426, 426); (427, 427) ]
            @ (if mode <> S.Vm_socket_restricted then
                 [ (101, 521); (310, 539); (311, 540) ]
               else [])
            @ (if mode = S.Restricted then
                 [ (42, 42); (43, 43); (288, 288); (49, 49); (50, 50);
                   (52, 52); (51, 51); (48, 48); (44, 44); (299, 537);
                   (307, 538); (54, 541); (55, 542) ]
               else [])
          in
          List.for_all
            (fun (native_nr, x32_nr) ->
              List.for_all
                (fun nr -> syscall_denied mode nr (-1))
                [ native_nr; native_nr lor S.x32_syscall_bit;
                  x32_nr lor S.x32_syscall_bit ]
              && (x32_nr = native_nr || syscall_denied mode x32_nr (-1)))
            denied)
        modes );
    ( "unit seccomp x32_preserves_allowed_calls_and_socket_conditions",
      List.for_all
        (fun mode ->
          let socket_domain =
            match mode with
            | S.Restricted | S.Vm_socket_restricted -> S.af_unix
            | S.Proxy_routed _ -> S.af_inet
          in
          let allowed =
            [ (39, 0); (S.sys_socket, socket_domain);
              (S.sys_socketpair, S.af_unix) ]
            @ (if mode = S.Proxy_routed S.Transparent_tcp then
                 [ (S.sys_socket, S.af_netlink) ]
               else [])
          in
          List.for_all
            (fun (nr, arg0) ->
              (not (syscall_denied mode nr arg0))
              && not (syscall_denied mode (nr lor S.x32_syscall_bit) arg0))
            allowed
          && List.for_all
               (fun nr ->
                 syscall_denied mode nr S.af_vsock
                 && syscall_denied mode (nr lor S.x32_syscall_bit)
                      S.af_vsock)
               [ S.sys_socket; S.sys_socketpair ])
        modes );
    (* ---- sandbox_integrity/contents_tests.rs ---- *)
    ( "unit contents contents_respect_write_grants_and_carveouts",
      let module I = Codex_sandbox_integrity in
      let root = scratch "contents" in
      let target = Filename.concat root "sandbox-helper" in
      write_file target "fixture";
      let wr path carveouts : Codex_sandbox_policy.writable_root =
        { root = path; read_only_subpaths = carveouts;
          protected_entries = []; protected_metadata_names = [] }
      in
      let check roots =
        match
          I.file_contents_checker_new
            { I.entries = []; writable_roots = roots }
            ~cwd:root
        with
        | Error _ -> None
        | Ok checker -> (
            match I.file_contents_checker_check checker target with
            | Ok finding -> Some finding
            | Error _ -> None)
      in
      let finding write_roots =
        Some
          (Some
             { I.target; write_roots;
               details = I.Contents { resolved_target = target } })
      in
      check [ wr root [] ] = finding [ root ]
      && check [ wr root [ target ] ] = Some None
      && check [ wr target [] ] = finding [ target ]
      && check [ wr root [ target ] ] = Some None
      && check [ wr root []; wr target [] ] = finding [ root; target ] );
    ( "unit contents deny_read_globs_protect_matching_contents_without_disabling_other_checks",
      let module I = Codex_sandbox_integrity in
      let root = scratch "contents-glob" in
      let target = Filename.concat root "sandbox-helper" in
      let unrelated = Filename.concat root "other-helper" in
      write_file target "fixture";
      write_file unrelated "fixture";
      let policy : I.fs_policy =
        { entries =
            [ { I.path = I.Glob_pattern (root ^ "/sandbox-*");
                access = I.Deny } ];
          writable_roots =
            [ { Codex_sandbox_policy.root;
                read_only_subpaths = []; protected_entries = [];
                protected_metadata_names = [] } ] }
      in
      match I.file_contents_checker_new policy ~cwd:root with
      | Error _ -> false
      | Ok checker ->
          I.file_contents_checker_check checker target = Ok None
          && I.file_contents_checker_check checker unrelated
             = Ok
                 (Some
                    { I.target = unrelated; write_roots = [ root ];
                      details =
                        I.Contents { resolved_target = unrelated } }) );
    ( "unit contents contents_follow_links_and_resolved_write_grants",
      let module I = Codex_sandbox_integrity in
      let root = scratch "contents-link" in
      let writable = Filename.concat root "workspace" in
      mkdir_p writable;
      let destination = Filename.concat root "sandbox-helper" in
      write_file destination "fixture";
      let link = Filename.concat writable "helper-link" in
      (try Unix.symlink destination link with Unix.Unix_error _ -> ());
      let wr path carveouts : Codex_sandbox_policy.writable_root =
        { root = path; read_only_subpaths = carveouts;
          protected_entries = []; protected_metadata_names = [] }
      in
      let check entries roots =
        match
          I.file_contents_checker_new
            { I.entries; writable_roots = roots }
            ~cwd:root
        with
        | Error _ -> None
        | Ok checker -> (
            match I.file_contents_checker_check checker link with
            | Ok finding -> Some finding
            | Error _ -> None)
      in
      let finding write_root =
        Some
          (Some
             { I.target = link; write_roots = [ write_root ];
               details = I.Contents { resolved_target = destination } })
      in
      check [] [ wr writable [] ] = Some None
      && check [] [ wr link [] ] = finding destination
      && check [] [ wr root [ link ] ] = Some None
      && check
           [ { I.path = I.Glob_pattern (writable ^ "/helper-*");
               access = I.Deny } ]
           [ wr root [] ]
         = finding root );
    ( "unit contents protected_metadata_contents_remain_read_only",
      let module I = Codex_sandbox_integrity in
      let root = scratch "contents-meta" in
      mkdir_p (Filename.concat root ".codex");
      let target = Filename.concat (Filename.concat root ".codex") "config.toml" in
      write_file target "fixture";
      match
        I.file_contents_checker_new
          { I.entries = [];
            writable_roots =
              [ { Codex_sandbox_policy.root;
                  read_only_subpaths = []; protected_entries = [];
                  protected_metadata_names = [ ".codex" ] } ] }
          ~cwd:root
      with
      | Error _ -> false
      | Ok checker -> I.file_contents_checker_check checker target = Ok None );
    ( "unit contents missing_target_has_no_contents_to_mutate",
      let module I = Codex_sandbox_integrity in
      let root = scratch "contents-missing" in
      match
        I.file_contents_checker_new
          { I.entries = [];
            writable_roots =
              [ { Codex_sandbox_policy.root;
                  read_only_subpaths = []; protected_entries = [];
                  protected_metadata_names = [] } ] }
          ~cwd:root
      with
      | Error _ -> false
      | Ok checker ->
          I.file_contents_checker_check checker
            (Filename.concat root "missing")
          = Ok None );
    (* ---- terminal_queries_tests.rs ---- *)
    ( "unit terminal driver_backed_terminal_queries_are_answered",
      let module I = Codex_sandbox_integrity in
      let responder = I.terminal_query_responder_new () in
      let out1, resp1 = I.terminal_query_process responder "before\x1b[" in
      let out2, resp2 =
        I.terminal_query_process responder
          "5n\x1b[18t\x1b[6n\x1b[?1049$p\x1b[31mafter"
      in
      resp1 ^ resp2 = "\x1b[0n\x1b[8;24;80t\x1b[1;1R\x1b[?1049;0$y"
      && out1 ^ out2 ^ I.terminal_query_flush responder
         = "before\x1b[31mafter" );
    ( "unit terminal direct_terminal_queries_are_answered",
      let module I = Codex_sandbox_integrity in
      let responder = I.terminal_query_responder_new () in
      let output, responses =
        I.terminal_query_process responder "alpha\x1b[6n"
      in
      output = "alpha" && responses = "\x1b[1;1R" );
    (* ---- tcp_net_setup.rs ---- *)
    ( "unit tcp_net_setup \
       minimal_resolver_mount_respects_explicit_denials_and_symlink_targets",
      let readable denied target =
        R.resolver_readable ~can_read:(fun _ -> false)
          ~include_platform_defaults:true ~denied
          ~logical:"/etc/resolv.conf" ~target
      in
      readable (fun _ -> false) "/etc/resolv.conf"
      && not (readable (fun _ -> false) "/private/resolv.conf")
      && not (readable (fun p -> p = "/etc/resolv.conf") "/etc/resolv.conf") );
    (* ---- sandbox_migration_tests.rs ---- *)
    ( "unit migration removes_banned_allow_rules_once",
      let home = scratch "migration" in
      mkdir_p (Filename.concat home "rules");
      let policy_path =
        Filename.concat (Filename.concat home "rules") "default.rules"
      in
      write_file policy_path
        "prefix_rule(pattern=[\"git\"], decision=\"allow\")\n\
         prefix_rule(pattern=[\"git\"], decision=\"prompt\")\n\
         prefix_rule(pattern=[\"git\"], decision=\"deny\")\n\
         prefix_rule(pattern=[\"git\", \"status\"], decision=\"allow\")\n\
         prefix_rule(pattern=[\"CMD.EXE\", \"/K\"], decision=\"allow\")\n\
         prefix_rule(pattern=[\"PWSH\", \"-EC\"], decision=\"allow\")\n\
         prefix_rule(pattern=[\"PwSh\", \"-F\"], decision=\"allow\")\n\
         network_rule(host=\"api.github.com\", protocol=\"https\", \
         decision=\"allow\")\n";
      let banned =
        [ [ "cmd.exe"; "/k" ]; [ "git" ]; [ "pwsh"; "-ec" ];
          [ "pwsh"; "-f" ] ]
      in
      let module M = Codex_execpolicy_check_migration in
      M.prefix_rule_migration ~codex_home:home ~policy_path
        ~banned_prefixes:banned
      = Ok ()
      && read_file policy_path
         = "prefix_rule(pattern=[\"git\"], decision=\"prompt\")\n\
            prefix_rule(pattern=[\"git\"], decision=\"deny\")\n\
            prefix_rule(pattern=[\"git\", \"status\"], decision=\"allow\")\n\
            network_rule(host=\"api.github.com\", protocol=\"https\", \
            decision=\"allow\")\n"
      && read_file (Filename.concat home M.migration_marker_filename)
         = "v1\n"
      && (write_file policy_path
            "prefix_rule(pattern=[\"git\"], decision=\"allow\")\n";
          M.prefix_rule_migration ~codex_home:home ~policy_path
            ~banned_prefixes:banned
          = Ok ()
          && read_file policy_path
             = "prefix_rule(pattern=[\"git\"], decision=\"allow\")\n") );
    ( "unit blocked platform suites registered",
      blocked_platform_count = 65 + 1 + 1 + 25 + 293 + 66
      && List.length live_excluded = 2
      && not platform_verified ) ]

let transcribed_count = 8 + 9 + 5 + 2 + 1 + 1
