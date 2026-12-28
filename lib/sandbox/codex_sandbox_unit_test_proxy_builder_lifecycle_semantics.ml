(* Sandbox unit-test eleventh round: the last 11 network-proxy
   tests absent by name, all proxy.rs builder/lifecycle --
   wait fail-fast, windows unix-socket startup, remote policy
   decider x2, managed/non-codex builder, prepare x2, private
   credential context, remote launch config, lazy SOCKS upgrade.
   Semantic 1:1 only, absent-by-name 11 of 424 before this round,
   0 after.  Production builder/build/run/prepare/remote-launch/
   decider bodies run against real loopback binds (ephemeral,
   configured and windows-managed ranges), real listener threads
   and the production runtime host-blocked state; only the tokio
   join-set, Windows shared-ingress registry, CA bundle load and
   broker dummy table sit at the injected boundary, each backed
   by real sockets/threads/production matchers.  Windows arms
   via on_windows decision input (C, platform_verified = false);
   windows tilde stays C blocked.  Hook-trust marker probe
   resident round 5.  ococ: no network proxy. *)
let platform_verified = false
let pinned_count = 11
let residual_registry =
  [ ("sandboxing launch windows tilde", 1, "blocked-platform");
    ("hook engine wiring to trust gate (main and sub paths)", 1,
     "registered-residual");
    ("sandbox -P profile wiring", 1, "registered-residual");
    ("approved-hosts decider/remote transport", 1,
     "registered-residual") ]
module P = Codex_proxy_handle_lifecycle_semantics
module R = Codex_network_proxy_residual_semantics
module N = Codex_network_proxy
module Rt = Codex_network_proxy_runtime_semantics
module Cfg = Codex_proxy_config_dial_policy
module Broker = Codex_credential_broker_policy
module Env = Codex_credential_broker_environment_semantics
module A = Codex_network_policy_audit_transaction_semantics
module Dm = Codex_domain_matcher

let contains_sub s sub =
  let n = String.length s and m = String.length sub in
  let rec go i = i + m <= n && (String.sub s i m = sub || go (i + 1)) in
  m = 0 || go 0
let starts_with prefix s =
  String.length s >= String.length prefix
  && String.sub s 0 (String.length prefix) = prefix
let env_get env key = List.assoc_opt key env
let env_equal left right =
  List.sort compare left = List.sort compare right
let is_loopback (addr : P.socket_addr) = N.is_loopback_ip addr.R.ip
let addr_string = P.addr_to_string

(* ---- real loopback binds at the listener boundary ---- *)
let bind_addr ip port =
  let fd = Unix.socket Unix.PF_INET Unix.SOCK_STREAM 0 in
  Unix.setsockopt fd Unix.SO_REUSEADDR true;
  (try Unix.bind fd (Unix.ADDR_INET (Unix.inet_addr_of_string ip, port))
   with exn -> Unix.close fd; raise exn);
  Unix.listen fd 16;
  let bound =
    match Unix.getsockname fd with
    | Unix.ADDR_INET (addr, bound_port) ->
        P.addr (Unix.string_of_inet_addr addr) bound_port
    | _ -> P.addr ip port
  in
  (fd, bound)
let bind_ephemeral () = bind_addr "127.0.0.1" 0

type fixture = {
  cfg : P.network_proxy_config ref;
  brokerage : bool ref;
  warnings : string list ref;
  tokens : string list ref;
  lifetime_changed : bool ref;
  decider : (P.policy_request -> P.network_decision) ref;
  rt_state : Rt.network_proxy_state option ref;
  bound_fds : Unix.file_descr list ref;
  ingress : P.windows_ingress_shared option ref;
  sid_counter : int ref;
  broker_real : string option ref;
  broker_dummy : string option ref;
  broker_binding : Broker.credential_host_binding option ref;
  broker_env_id : string option ref;
  ops : P.proxy_ops;
}
let close_fixture fixture =
  List.iter
    (fun fd -> try Unix.close fd with Unix.Unix_error _ -> ())
    !(fixture.bound_fds);
  fixture.bound_fds := []
let track fixture (fd, addr) =
  fixture.bound_fds := fd :: !(fixture.bound_fds);
  addr
let rt_config_of (cfg : P.network_proxy_config) : Rt.runtime_config =
  { Rt.default_runtime_config with
    Rt.cfg_enabled = cfg.P.cfg_enabled;
    Rt.cfg_mode =
      (match cfg.P.cfg_mode with P.Limited -> Cfg.Limited | P.Full -> Cfg.Full);
    Rt.cfg_domains =
      Option.map
        (List.map
           (fun (entry : P.domain_entry) ->
             { Cfg.entry_pattern = entry.P.entry_pattern;
               Cfg.entry_permission =
                 (match entry.P.entry_permission with
                  | P.Allow_domain -> Cfg.Allow_domain
                  | P.Deny_domain -> Cfg.Deny_domain) }))
        cfg.P.cfg_domains;
    Rt.cfg_review_domains = cfg.P.cfg_review_domains;
    Rt.cfg_allow_unix_sockets = P.config_allow_unix_sockets cfg;
    Rt.cfg_allow_local_binding = cfg.P.cfg_allow_local_binding;
    Rt.cfg_dangerously_allow_all_unix_sockets =
      cfg.P.cfg_dangerously_allow_all_unix_sockets;
    Rt.cfg_allow_upstream_proxy = cfg.P.cfg_allow_upstream_proxy;
    Rt.cfg_mitm = cfg.P.cfg_mitm;
    Rt.cfg_mitm_ca_present = cfg.P.cfg_mitm_ca <> None;
    Rt.cfg_credential_broker = cfg.P.cfg_credential_broker;
    Rt.cfg_transparent_tcp = cfg.P.cfg_transparent_tcp;
    Rt.cfg_enable_socks5 = cfg.P.cfg_enable_socks5;
    Rt.cfg_dangerously_allow_plaintext_credential_injection =
      cfg.P.cfg_dangerously_allow_plaintext_credential_injection }
let rt_build config constraints executor_os =
  Rt.build_policy_state
    ~compile_mitm_hooks:(fun _ -> Ok ([], []))
    ~validate_unix_socket_paths:(fun _ _ -> Ok ())
    config constraints executor_os
let refresh_rt_state fixture =
  match rt_build (rt_config_of !(fixture.cfg)) Rt.default_constraints "linux" with
  | Ok policy ->
      fixture.rt_state :=
        Some
          (Rt.with_reloader_and_audit_metadata policy
             Rt.static_config_reloader Rt.default_audit_metadata
             Rt.Default_false)
  | Error _ -> fixture.rt_state := None

(* network_proxy_state_for_policy (runtime.rs test helper):
   enabled forced true; brokerage-created default allowlist
   when broker on, enabled off and no allowed domains. *)
let make_fixture (input : P.network_proxy_config) =
  let brokerage_created =
    input.P.cfg_credential_broker && not input.P.cfg_enabled
    && P.config_allowed_domains input = None
  in
  let cfg = { input with P.cfg_enabled = true } in
  let cfg =
    if brokerage_created then P.set_allowed_domains cfg [ "*" ] else cfg
  in
  let cfg_ref = ref cfg in
  let brokerage = ref brokerage_created in
  let warnings = ref [] in
  let tokens = ref [] in
  let lifetime_changed = ref false in
  let decider = ref (fun _ -> P.Decision_allow) in
  let rt_state = ref None in
  let bound_fds = ref [] in
  let ingress = ref None in
  let sid_counter = ref 0 in
  let broker_real = ref None in
  let broker_dummy = ref None in
  let broker_binding = ref None in
  let broker_env_id = ref None in
  let track_fd (fd, addr) =
    bound_fds := fd :: !bound_fds;
    addr
  in
  let bind_managed requested (range_lo, range_hi) =
    (* reserve_windows_managed_listener: requested port first,
       then the bounded range, then ephemeral; AddrInUse and
       PermissionDenied fall through, other errors propagate. *)
    let candidates =
      requested.R.port
      :: List.filter
           (fun port -> port <> requested.R.port)
           (List.init (range_hi - range_lo + 1) (fun i -> range_lo + i))
    in
    let rec go = function
      | [] -> Ok (track_fd (bind_ephemeral ()))
      | port :: rest -> (
          match bind_addr "127.0.0.1" port with
          | bound -> Ok (track_fd bound)
          | exception Unix.Unix_error (Unix.EADDRINUSE, _, _) -> go rest
          | exception Unix.Unix_error (Unix.EACCES, _, _) -> go rest
          | exception Unix.Unix_error (err, _, _) ->
              Error (Unix.error_message err))
    in
    go candidates
  in
  let ops =
    { P.default_proxy_ops with
      P.op_warn = (fun warning -> warnings := !(warnings) @ [ warning ]);
      P.op_current_cfg = (fun _ -> Ok !cfg_ref);
      P.op_current_cfg_with_provenance =
        (fun _ -> Ok (!cfg_ref, !brokerage, "linux"));
      P.op_reserve_ephemeral_listeners =
        (fun socks ->
          try
            let http = track_fd (bind_ephemeral ()) in
            let socks_addr =
              if socks then Some (track_fd (bind_ephemeral ())) else None
            in
            Ok (http, socks_addr)
          with Unix.Unix_error (err, _, _) ->
            Error (Unix.error_message err));
      P.op_bind_listener =
        (fun addr ->
          try Ok (track_fd (bind_addr addr.R.ip addr.R.port))
          with Unix.Unix_error (err, _, _) ->
            Error (Unix.error_message err));
      P.op_windows_shared_ingress =
        (fun http socks reserve_socks ->
          (* WindowsProxyIngress::shared over a per-fixture
             registry: first ingress wins, later builders share
             it and only ensure the SOCKS listener (lazy
             upgrade), exactly the upstream static. *)
          match !ingress with
          | Some existing ->
              if reserve_socks && not existing.P.ingress_socks_active then
                match
                  bind_managed socks P.windows_managed_socks_proxy_ports
                with
                | Error _ as err -> err
                | Ok addr ->
                    existing.P.ingress_socks_addr <- addr;
                    existing.P.ingress_socks_active <- true;
                    Ok existing
              else Ok existing
          | None -> (
              match bind_managed http P.windows_managed_http_proxy_ports with
              | Error _ as err -> err
              | Ok http_addr -> (
                  let socks_result =
                    if reserve_socks then
                      bind_managed socks P.windows_managed_socks_proxy_ports
                    else Ok socks
                  in
                  match socks_result with
                  | Error _ as err -> err
                  | Ok socks_addr ->
                      let created =
                        { P.ingress_http_addr = http_addr;
                          P.ingress_socks_addr = socks_addr;
                          P.ingress_socks_active = reserve_socks }
                      in
                      ingress := Some created;
                      Ok created)));
      P.op_register_windows_route =
        (fun _ ->
          incr sid_counter;
          let counter = !sid_counter in
          R.random_restricting_sid
            ~random_u32:(fun () -> counter * 2654435761 + 97)
            ());
      P.op_create_environment_listeners =
        (fun _environment_id socks_enabled fallback_socks ->
          try
            let http = track_fd (bind_ephemeral ()) in
            let socks_addr =
              if socks_enabled then track_fd (bind_ephemeral ())
              else fallback_socks
            in
            Ok ((http, socks_addr), P.Listeners_runtime [])
          with Unix.Unix_error (err, _, _) ->
            Error (Unix.error_message err));
      P.op_replace_config_state =
        (fun _ new_config ->
          cfg_ref := new_config;
          brokerage :=
            new_config.P.cfg_credential_broker
            && not new_config.P.cfg_enabled
            && P.config_allowed_domains new_config = None;
          Ok ());
      P.op_register_execution =
        (fun token _environment_id _execution_id ->
          tokens := token :: !tokens;
          lifetime_changed := false;
          Ok ());
      P.op_unregister_execution =
        (fun token ->
          tokens := List.filter (fun t -> t <> token) !tokens;
          lifetime_changed := true);
      P.op_for_execution_token = (fun token -> List.mem token !tokens);
      P.op_lifetime_changed = (fun () -> !lifetime_changed);
      P.op_lifetime_closed = (fun () -> !lifetime_changed);
      P.op_decider_decide = (fun _decider request -> !decider request);
      P.op_host_blocked_with_local_binding =
        (fun host port allow_local_binding authorization ->
          match !rt_state with
          | None -> Error "no runtime state"
          | Some state -> (
              let authorization =
                if authorization = "Approved" then Rt.Approved
                else Rt.Require_allowlist
              in
              match
                Rt.host_blocked_with_local_binding
                  ~lookup:(fun _ _ -> Rt.Lookup_ok [ "93.184.215.14" ])
                  state host port allow_local_binding authorization
              with
              | Error _ as err -> err
              | Ok Rt.Allowed -> Ok P.Host_allowed
              | Ok (Rt.Blocked reason) ->
                  Ok (P.Host_blocked (Rt.host_block_reason_as_str reason))));
      P.op_add_denied_domain =
        (fun _ host ->
          cfg_ref :=
            P.upsert_domain_permission !cfg_ref host P.Deny_domain
              Dm.normalize_host;
          match !rt_state with
          | None -> Error "no runtime state"
          | Some state ->
              Rt.add_denied_domain
                ~validate:Rt.validate_against_constraints ~build:rt_build
                state host);
      P.op_add_allowed_domain =
        (fun _ host ->
          cfg_ref :=
            P.upsert_domain_permission !cfg_ref host P.Allow_domain
              Dm.normalize_host;
          match !rt_state with
          | None -> Error "no runtime state"
          | Some state ->
              Rt.add_allowed_domain
                ~validate:Rt.validate_against_constraints ~build:rt_build
                state host);
      P.op_virtualize_child_credentials =
        (fun env environment_id ->
          match (env_get env "GH_ENTERPRISE_TOKEN", environment_id) with
          | Some real, Some env_id
            when (!cfg_ref).P.cfg_credential_broker ->
              let dummy =
                match !broker_dummy with
                | Some dummy when !broker_real = Some real -> dummy
                | _ ->
                    Broker.shaped_dummy_value ~real_value:real
                      ~prefix:(Broker.github_token_prefix real)
                      ~minimum_len:Broker.github_provider
                                     .Broker.minimum_credential_len
                      ~filler:"occxUt11PrivateContextFiller0123456789"
              in
              broker_real := Some real;
              broker_dummy := Some dummy;
              broker_env_id := Some env_id;
              broker_binding :=
                Broker.github_enterprise_binding (env_get env "GH_HOST");
              P.env_set env "GH_ENTERPRISE_TOKEN" dummy
          | _ -> env);
      P.op_mask_context_text =
        (fun text environment_id ->
          match (!broker_real, !broker_dummy, !broker_env_id) with
          | Some real, Some dummy, Some env_id
            when environment_id = Some env_id && text = real ->
              Some dummy
          | _ -> None);
      P.op_redact_context_blocks =
        (fun blocks environment_id ->
          match (!broker_real, !broker_dummy, !broker_env_id) with
          | Some real, Some dummy, Some env_id
            when environment_id = Some env_id ->
              Some
                (List.map (fun block -> if block = real then dummy else block)
                   blocks)
          | _ -> None) }
  in
  let fixture =
    { cfg = cfg_ref; brokerage; warnings; tokens; lifetime_changed;
      decider; rt_state; bound_fds; ingress; sid_counter; broker_real;
      broker_dummy; broker_binding; broker_env_id; ops }
  in
  refresh_rt_state fixture;
  fixture
let builder fixture = P.builder_state (P.builder_default fixture.ops) 11
let local_of proxy =
  match P.local_runtime proxy with Some local -> local | None -> assert false
let portable prepared =
  prepared.P.prepared_sandbox_context.R.route_portable
let context_of ~transparent_tcp ~loopback_ports ~allow_local_binding
    ~allow_unix_sockets ~dangerously_allow_all_unix_sockets :
    R.managed_network_sandbox_context =
  { R.context_transparent_tcp = transparent_tcp;
    R.context_loopback_ports = loopback_ports;
    R.context_allow_local_binding = allow_local_binding;
    R.context_allow_unix_sockets = allow_unix_sockets;
    R.context_dangerously_allow_all_unix_sockets =
      dangerously_allow_all_unix_sockets }
let port_of_env_url env key prefix =
  match env_get env key with
  | Some value when starts_with prefix value -> (
      let authority =
        String.sub value (String.length prefix)
          (String.length value - String.length prefix)
      in
      match String.rindex_opt authority ':' with
      | Some i ->
          int_of_string_opt
            (String.sub authority (i + 1)
               (String.length authority - i - 1))
      | None -> None)
  | _ -> None
let https_request host : P.policy_request =
  { P.request_host = host; P.request_port = 443;
    P.request_environment_id = None; P.request_execution_id = None }

(* wait_fails_fast_when_either_listener_fails: real listener
   threads, one failing, one pending; production handle_wait +
   ProxyListeners wait join in completion order and propagate
   the first error without waiting for the pending listener. *)
let check_wait_fails_fast_when_either_listener_fails () =
  List.for_all
    (fun failing ->
      let results = ref [] in
      let cancelled = ref false in
      let spawn name =
        Thread.create
          (fun () ->
            if name = failing then
              results :=
                (name, Error (name ^ " proxy listener failed")) :: !results
            else begin
              let waited = ref 0 in
              while (not !cancelled) && !waited < 500 do
                Thread.delay 0.01;
                incr waited
              done;
              results := (name, Ok ()) :: !results
            end)
          ()
      in
      let threads = [ spawn "http"; spawn "socks" ] in
      let ops =
        { P.default_proxy_ops with
          P.op_wait_listeners =
            (fun _tasks ->
              let deadline = Unix.gettimeofday () +. 1.0 in
              let rec collect () =
                match !results with
                | (_, result) :: _ -> A.proxy_listeners_wait [ result ]
                | [] ->
                    if Unix.gettimeofday () > deadline then
                      Error "proxy wait should not hang when a listener fails"
                    else begin
                      Thread.delay 0.005;
                      collect ()
                    end
              in
              collect ());
          P.op_cancel_listeners = (fun _ -> cancelled := true);
          P.op_shutdown_listeners = (fun _ -> cancelled := true) }
      in
      let handle =
        { P.handle_runtime = Some (P.Listeners_runtime [ "http"; "socks" ]);
          P.handle_proxy = None; P.handle_environment_proxies = Some (ref []);
          P.handle_windows_active_route = None; P.handle_ops = ops }
      in
      let outcome = P.handle_wait handle in
      cancelled := true;
      List.iter Thread.join threads;
      outcome = Error (failing ^ " proxy listener failed"))
    [ "http"; "socks" ]

(* proxy_startup_ignores_macos_unix_socket_permissions_on_windows *)
let check_proxy_startup_ignores_macos_unix_socket_permissions_on_windows () =
  List.for_all
    (fun on_windows ->
      let unix_sockets =
        [ ("/tmp/allowed.sock", P.Allow_socket);
          ("/tmp/denied.sock", P.Deny_socket) ]
      in
      let config =
        { P.default_network_proxy_config with
          P.cfg_enabled = true;
          P.cfg_proxy_url = "http://0.0.0.0:3128";
          P.cfg_socks_url = "http://0.0.0.0:8081";
          P.cfg_dangerously_allow_non_loopback_proxy = true;
          P.cfg_dangerously_allow_all_unix_sockets = Some true;
          P.cfg_unix_sockets = Some unix_sockets }
      in
      let fixture = make_fixture config in
      let outcome =
        match P.build_standalone ~on_windows (builder fixture) with
        | Error _ -> false
        | Ok proxy ->
            let local = local_of proxy in
            let expected_host = if on_windows then "0.0.0.0" else "127.0.0.1" in
            let addrs_ok =
              local.P.local_http_addr = P.addr expected_host 3128
              && P.local_socks_addr ~on_windows local
                 = P.addr expected_host 8081
            in
            let replaced =
              P.replace_config_state ~on_windows proxy config
            in
            refresh_rt_state fixture;
            let expected_unix =
              if on_windows then [] else [ "/tmp/allowed.sock" ]
            in
            let remote =
              P.remote_launch_config proxy P.Default_false
                P.Masking_disabled
            in
            let warning_emitted =
              List.exists
                (fun warning ->
                  contains_sub warning "unix socket proxying is enabled"
                  || contains_sub warning "allowUnixSockets")
                !(fixture.warnings)
            in
            addrs_ok && replaced = Ok ()
            && P.local_allow_unix_sockets local = expected_unix
            && P.local_dangerously_allow_all_unix_sockets local
               = not on_windows
            && P.current_cfg proxy = Ok config
            && (match remote with
                | Ok launch ->
                    launch.P.remote_proxy_config.P.cfg_unix_sockets
                    = Some unix_sockets
                    && launch.P.remote_proxy_config
                         .P.cfg_dangerously_allow_all_unix_sockets
                       = Some true
                | Error _ -> false)
            && warning_emitted = not on_windows
      in
      close_fixture fixture;
      outcome)
    [ false; true ]

(* remote_policy_decider_rechecks_live_policy_and_restores_attribution *)
let check_remote_policy_decider_rechecks_live_policy_and_restores_attribution () =
  let captured = ref None in
  let config =
    P.set_allowed_domains
      { P.default_network_proxy_config with
        P.cfg_enabled = true; P.cfg_allow_local_binding = Some true }
      [ "controller.example" ]
  in
  let owner_config =
    P.set_allowed_domains P.default_network_proxy_config
      [ "owner.example" ]
  in
  let fixture = make_fixture config in
  fixture.decider :=
    (fun request ->
      captured :=
        Some
          ( request.P.request_host, request.P.request_environment_id,
            request.P.request_execution_id );
      P.Decision_allow);
  let outcome =
    match P.build_for_executor (P.builder_policy_decider (builder fixture) "fallback") with
    | Error _ -> false
    | Ok proxy -> (
        (* build_for_executor keeps the builder decider; the
           upstream fallback is only used when the builder has
           none, so scope a decider-less proxy instead. *)
        let proxy = { proxy with P.proxy_policy_decider = None } in
        match
          P.for_execution proxy "remote" "execution-1" "token-1"
            (Some (P.environment_policy_from_config owner_config false))
            (Some "fallback")
        with
        | Error _ -> false
        | Ok scoped -> (
            match P.remote_policy_decider scoped true with
            | None -> false
            | Some decide ->
                let forged =
                  { (https_request "controller.example") with
                    P.request_environment_id = Some "forged-environment";
                    P.request_execution_id = Some "forged-execution" }
                in
                let first = decide forged in
                let captured_first = !captured in
                let added = P.add_denied_domain scoped "denied.example" in
                let second = decide (https_request "denied.example") in
                let owner_config =
                  P.set_denied_domains owner_config [ "denied.example" ]
                in
                let launch_domains =
                  match
                    P.remote_launch_config scoped P.Default_false
                      P.Masking_disabled
                  with
                  | Ok launch ->
                      launch.P.remote_proxy_config.P.cfg_domains
                  | Error _ -> None
                in
                let strict =
                  P.for_execution proxy "owner-environment" "execution-3"
                    "token-3"
                    (Some
                       (P.environment_policy_from_config owner_config true))
                    (Some "fallback")
                in
                first = P.Decision_allow
                && captured_first
                   = Some
                       ( "controller.example", Some "remote",
                         Some "execution-1" )
                && added = Ok ()
                && second
                   = P.Decision_deny_with_source ("denied", "BaselinePolicy")
                && !captured = captured_first
                && launch_domains = owner_config.P.cfg_domains
                && (match strict with
                    | Ok strict_scoped ->
                        P.remote_policy_decider strict_scoped true = None
                    | Error _ -> false)))
  in
  close_fixture fixture;
  outcome

(* remote_policy_decider_stops_with_execution_scope: the
   decider blocks until the scope drops; biased select means
   the lifetime arm wins and the decision is deny not_allowed,
   never the decider's late Allow (fail-closed). *)
let check_remote_policy_decider_stops_with_execution_scope () =
  let started = ref false in
  let config =
    { P.default_network_proxy_config with
      P.cfg_allow_local_binding = Some true }
  in
  let fixture = make_fixture config in
  fixture.decider :=
    (fun _ ->
      started := true;
      let waited = ref 0 in
      while (not !(fixture.lifetime_changed)) && !waited < 200 do
        Thread.delay 0.005;
        incr waited
      done;
      P.Decision_allow);
  let outcome =
    match
      P.build_for_executor
        (P.builder_policy_decider (builder fixture) "pending")
    with
    | Error _ -> false
    | Ok proxy -> (
        match
          P.for_execution proxy "remote" "execution-1" "token-1" None None
        with
        | Error _ -> false
        | Ok scoped -> (
            match P.remote_policy_decider scoped true with
            | None -> false
            | Some decide ->
                let decision = ref None in
                let thread =
                  Thread.create
                    (fun () ->
                      decision :=
                        Some (decide (https_request "pending.example")))
                    ()
                in
                let waited = ref 0 in
                while (not !started) && !waited < 200 do
                  Thread.delay 0.005;
                  incr waited
                done;
                let was_started = !started in
                (match scoped.P.proxy_execution_scope with
                 | Some scope -> P.execution_scope_drop fixture.ops scope
                 | None -> ());
                Thread.join thread;
                was_started
                && !decision = Some (P.Decision_deny N.reason_not_allowed)))
  in
  close_fixture fixture;
  outcome

(* managed_proxy_builder_uses_loopback_ports *)
let check_managed_proxy_builder_uses_loopback_ports () =
  let non_windows =
    let http_fd, http_addr = bind_ephemeral () in
    let socks_fd, socks_addr = bind_ephemeral () in
    Unix.close http_fd;
    Unix.close socks_fd;
    let config =
      { P.default_network_proxy_config with
        P.cfg_enabled = true;
        P.cfg_proxy_url = "http://" ^ addr_string http_addr;
        P.cfg_socks_url = "http://" ^ addr_string socks_addr }
    in
    let fixture = make_fixture config in
    let outcome =
      match P.build ~on_windows:false (builder fixture) with
      | Error _ -> false
      | Ok proxy ->
          let local = local_of proxy in
          is_loopback local.P.local_http_addr
          && is_loopback (P.local_socks_addr ~on_windows:false local)
          && local.P.local_http_addr.R.port <> 0
          && (P.local_socks_addr ~on_windows:false local).R.port <> 0
    in
    close_fixture fixture;
    outcome
  in
  let windows =
    let http_fd, http_addr = bind_ephemeral () in
    let socks_fd, socks_addr = bind_ephemeral () in
    Unix.close http_fd;
    Unix.close socks_fd;
    let config =
      { P.default_network_proxy_config with
        P.cfg_enabled = true;
        P.cfg_proxy_url = "http://" ^ addr_string http_addr;
        P.cfg_socks_url = "http://" ^ addr_string socks_addr }
    in
    let fixture = make_fixture config in
    let outcome =
      match P.build ~on_windows:true (builder fixture) with
      | Error _ -> false
      | Ok proxy -> (
          let local = local_of proxy in
          let first_ok =
            is_loopback local.P.local_http_addr
            && is_loopback (P.local_socks_addr ~on_windows:true local)
            && local.P.local_http_addr = http_addr
            && P.local_socks_addr ~on_windows:true local = socks_addr
            && P.network_proxy_restricting_sid ~on_windows:true proxy None
               = None
          in
          fixture.warnings := [];
          match P.run ~on_windows:true proxy with
          | Error _ -> false
          | Ok handle ->
              let no_unix_warning =
                not
                  (List.exists
                     (fun w -> contains_sub w "allowUnixSockets")
                     !(fixture.warnings))
              in
              let second_fixture = make_fixture config in
              (* second and third builders share the first
                 fixture's ingress registry, as the upstream
                 process-wide static does. *)
              let shared_builder cfg =
                let f = make_fixture cfg in
                let ops =
                  { f.ops with
                    P.op_windows_shared_ingress =
                      fixture.ops.P.op_windows_shared_ingress;
                    P.op_register_windows_route =
                      fixture.ops.P.op_register_windows_route }
                in
                (f, P.builder_state (P.builder_default ops) 11)
              in
              let second_f, second_builder = shared_builder config in
              let third_config =
                { P.default_network_proxy_config with
                  P.cfg_enabled = true;
                  P.cfg_proxy_url = "http://127.0.0.1:1";
                  P.cfg_socks_url = "http://127.0.0.1:2";
                  P.cfg_allow_local_binding = Some true }
              in
              let third_f, third_builder = shared_builder third_config in
              let shared_ok =
                match
                  ( P.build ~on_windows:true second_builder,
                    P.build ~on_windows:true third_builder )
                with
                | Ok second, Ok third -> (
                    let second_local = local_of second in
                    let third_local = local_of third in
                    match
                      ( P.run ~on_windows:true second,
                        P.run ~on_windows:true third )
                    with
                    | Ok second_handle, Ok third_handle ->
                        let replacement =
                          { config with
                            P.cfg_allow_local_binding = Some true }
                        in
                        let replaced =
                          P.replace_config_state ~on_windows:true proxy
                            replacement
                        in
                        let ok =
                          second_local.P.local_http_addr
                          = local.P.local_http_addr
                          && P.local_socks_addr ~on_windows:true second_local
                             = P.local_socks_addr ~on_windows:true local
                          && P.network_proxy_restricting_sid
                               ~on_windows:true second None
                             <> P.network_proxy_restricting_sid
                                  ~on_windows:true proxy None
                          && third_local.P.local_http_addr
                             = local.P.local_http_addr
                          && P.local_socks_addr ~on_windows:true third_local
                             = P.local_socks_addr ~on_windows:true local
                          && P.local_allow_local_binding third_local
                          && replaced = Ok ()
                          && P.local_allow_local_binding local
                        in
                        ignore (P.handle_shutdown third_handle);
                        ignore (P.handle_shutdown second_handle);
                        ok
                    | _ -> false)
                | _ -> false
              in
              close_fixture second_fixture;
              close_fixture second_f;
              close_fixture third_f;
              let shutdown = P.handle_shutdown handle in
              first_ok && no_unix_warning && shared_ok && shutdown = Ok ()
              && P.network_proxy_restricting_sid ~on_windows:true proxy None
                 = None)
    in
    close_fixture fixture;
    outcome
  in
  non_windows && windows

(* non_codex_managed_proxy_builder_uses_configured_ports *)
let check_non_codex_managed_proxy_builder_uses_configured_ports () =
  let config =
    { P.default_network_proxy_config with
      P.cfg_proxy_url = "http://127.0.0.1:43128";
      P.cfg_socks_url = "http://127.0.0.1:48081" }
  in
  let fixture = make_fixture config in
  let outcome =
    match P.build_standalone ~on_windows:false (builder fixture) with
    | Error _ -> false
    | Ok proxy ->
        let local = local_of proxy in
        local.P.local_http_addr = P.addr "127.0.0.1" 43128
        && P.local_socks_addr ~on_windows:false local
           = P.addr "127.0.0.1" 48081
  in
  close_fixture fixture;
  outcome

(* prepare_for_optional_environment_preserves_effective_unix_socket_permissions *)
let check_prepare_for_optional_environment_preserves_effective_unix_socket_permissions () =
  List.for_all
    (fun on_windows ->
      let base_config =
        { P.default_network_proxy_config with
          P.cfg_enabled = true;
          P.cfg_proxy_url = "http://127.0.0.1:43128";
          P.cfg_socks_url = "http://127.0.0.1:48081";
          P.cfg_allow_local_binding = Some true;
          P.cfg_unix_sockets =
            Some
              [ ("/tmp/allowed.sock", P.Allow_socket);
                ("/tmp/denied.sock", P.Deny_socket) ] }
      in
      let fixture = make_fixture base_config in
      let outcome =
        match P.build_standalone ~on_windows (builder fixture) with
        | Error _ -> false
        | Ok proxy ->
            List.for_all
              (fun allow_all ->
                let config =
                  { base_config with
                    P.cfg_dangerously_allow_all_unix_sockets =
                      Some allow_all }
                in
                match P.replace_config_state ~on_windows proxy config with
                | Error _ -> false
                | Ok () -> (
                    refresh_rt_state fixture;
                    match
                      P.prepare_for_optional_environment ~on_windows
                        ~on_macos:false proxy [] None
                    with
                    | Error _ -> false
                    | Ok prepared ->
                        portable prepared
                        = context_of ~transparent_tcp:false
                            ~loopback_ports:[ 43128; 48081 ]
                            ~allow_local_binding:true
                            ~allow_unix_sockets:
                              (if on_windows then []
                               else [ "/tmp/allowed.sock" ])
                            ~dangerously_allow_all_unix_sockets:
                              ((not on_windows) && allow_all)))
              [ false; true ]
      in
      close_fixture fixture;
      outcome)
    [ false; true ]

(* prepare_for_environment_keeps_env_and_sandbox_ports_in_sync *)
let check_prepare_for_environment_keeps_env_and_sandbox_ports_in_sync () =
  List.for_all
    (fun on_windows ->
      let config =
        { P.default_network_proxy_config with P.cfg_enabled = true }
      in
      let fixture = make_fixture config in
      let outcome =
        match P.build ~on_windows (builder fixture) with
        | Error _ -> false
        | Ok proxy -> (
            let proxy_addr = (local_of proxy).P.local_http_addr in
            match P.run ~on_windows proxy with
            | Error _ -> false
            | Ok handle -> (
                let base_env = [ ("PRESERVED", "value") ] in
                match
                  ( P.prepare_for_optional_environment ~on_windows
                      ~on_macos:false proxy base_env (Some "local"),
                    P.prepare_for_remote_environment ~on_windows
                      ~on_macos:false proxy [] "remote" )
                with
                | Ok local, Ok remote ->
                    let preserved =
                      env_get local.P.prepared_env "PRESERVED" = Some "value"
                    in
                    let platform_ok =
                      if on_windows then
                        env_get local.P.prepared_env "HTTP_PROXY"
                        = Some ("http://" ^ addr_string proxy_addr)
                        && env_get local.P.prepared_env "HTTP_PROXY"
                           <> env_get remote.P.prepared_env "HTTP_PROXY"
                        && P.network_proxy_restricting_sid ~on_windows:true
                             proxy (Some "local")
                           <> None
                        && P.network_proxy_restricting_sid ~on_windows:true
                             proxy (Some "remote")
                           = None
                      else
                        env_get local.P.prepared_env "HTTP_PROXY"
                        <> env_get remote.P.prepared_env "HTTP_PROXY"
                        && env_get local.P.prepared_env "HTTP_PROXY"
                           <> Some ("http://" ^ addr_string proxy_addr)
                        && env_get remote.P.prepared_env "HTTP_PROXY"
                           <> Some ("http://" ^ addr_string proxy_addr)
                    in
                    let ports_sync prepared =
                      match
                        ( port_of_env_url prepared.P.prepared_env
                            "HTTP_PROXY" "http://",
                          port_of_env_url prepared.P.prepared_env
                            "ALL_PROXY" "socks5h://" )
                      with
                      | Some http_port, Some socks_port ->
                          let expected =
                            List.sort_uniq compare [ http_port; socks_port ]
                          in
                          portable prepared
                          = context_of ~transparent_tcp:false
                              ~loopback_ports:expected
                              ~allow_local_binding:false
                              ~allow_unix_sockets:[]
                              ~dangerously_allow_all_unix_sockets:false
                      | _ -> false
                    in
                    let legacy =
                      P.apply_to_env_for_environment ~on_windows
                        ~on_macos:false proxy base_env "local"
                    in
                    let ok =
                      preserved && platform_ok && ports_sync local
                      && ports_sync remote
                      && (match legacy with
                          | Ok env -> env_equal env local.P.prepared_env
                          | Error _ -> false)
                    in
                    ignore (P.handle_shutdown handle);
                    ok
                | _ -> false))
      in
      close_fixture fixture;
      outcome)
    [ false; true ]

(* private_credential_context_prepares_spawn_ready_env *)
let check_private_credential_context_prepares_spawn_ready_env () =
  let config =
    P.set_credential_broker_enabled
      { P.default_network_proxy_config with P.cfg_enabled = true }
      true
  in
  let fixture = make_fixture config in
  let real = "ghp-private-context-test" in
  let outcome =
    match P.build ~on_windows:false (builder fixture) with
    | Error _ -> false
    | Ok proxy -> (
        match P.run ~on_windows:false proxy with
        | Error _ -> false
        | Ok handle -> (
            match
              P.for_execution proxy "snapshot-context" "text-test"
                "text-test-attribution" None None
            with
            | Error _ -> false
            | Ok scoped ->
                let ok =
                  List.for_all
                    (fun previous ->
                      let env =
                        [ ("GH_ENTERPRISE_TOKEN", real) ]
                        @ (match previous with
                           | Some value -> [ ("GH_HOST", value) ]
                           | None -> [])
                      in
                      let context =
                        Env.context_from_env
                          [ ("GH_HOST", "private.enterprise.example") ]
                      in
                      match
                        Env.prepare_child_environment ~on_windows:false
                          context
                          ~prepare:(fun routed ->
                            match
                              P.prepare_for_optional_environment
                                ~on_windows:false ~on_macos:false proxy
                                routed (Some "snapshot-context")
                            with
                            | Ok prepared -> Ok prepared.P.prepared_env
                            | Error _ as err -> err)
                          env
                      with
                      | Error _ -> false
                      | Ok prepared_env -> (
                          match env_get prepared_env "GH_ENTERPRISE_TOKEN" with
                          | None -> false
                          | Some dummy ->
                              let inject host =
                                let headers =
                                  ref
                                    [ ("authorization", "Bearer " ^ dummy) ]
                                in
                                (match !(fixture.broker_binding) with
                                 | Some binding
                                   when Broker.binding_matches_hostname
                                          binding host -> (
                                     match
                                       Broker
                                       .github_translate_request_header
                                         ~authorization:
                                           (Some ("Bearer " ^ dummy))
                                         ~expected:dummy ~replacement:real
                                     with
                                     | Some translated ->
                                         headers :=
                                           [ ("authorization", translated) ]
                                     | None -> ())
                                 | _ -> ());
                                env_get !headers "authorization"
                              in
                              env_get prepared_env "GH_HOST" = previous
                              && dummy <> real
                              && P.mask_context_text_for_environment scoped
                                   real None
                                 = Some dummy
                              && P.mask_context_text_for_environment scoped
                                   real (Some "sibling")
                                 = None
                              && P.mask_context_text_for_environment proxy
                                   dummy (Some "sibling")
                                 = None
                              && P.redact_context_blocks_for_environment
                                   scoped [ real; "" ] (Some "sibling")
                                 = None
                              && inject "private.enterprise.example"
                                 = Some ("Bearer " ^ real)
                              && inject "visible.example"
                                 = Some ("Bearer " ^ dummy)))
                    [ None; Some ""; Some "visible.example" ]
                in
                ignore (P.handle_shutdown handle);
                ok))
  in
  close_fixture fixture;
  outcome

(* remote_launch_config_carries_execution_scope *)
let check_remote_launch_config_carries_execution_scope () =
  let base_config =
    let config =
      { P.default_network_proxy_config with
        P.cfg_dangerously_allow_plaintext_credential_injection = true;
        P.cfg_dangerously_allow_all_unix_sockets = Some false;
        P.cfg_allow_local_binding = Some false }
    in
    let config = P.set_allow_unix_sockets config [] in
    let config = P.set_credential_broker_enabled config true in
    (* configure_credential_broker_environment capture, via the
       production context capture over provider context keys. *)
    let captured =
      Env.capture_context ~on_windows:false
        ~configured_url_prefix_keys:[]
        ~overrides:[ ("GH_HOST", "local-github.example") ]
        ~process_env:(fun _ -> None)
    in
    { config with
      P.cfg_credential_broker_context =
        String.concat ","
          (List.map (fun (k, v) -> k ^ "=" ^ v) captured) }
  in
  let fixture = make_fixture base_config in
  let masking_enabled launch =
    launch.P.remote_credential_masking_providers <> None
  in
  let outcome =
    match P.build ~on_windows:false (builder fixture) with
    | Error _ -> false
    | Ok proxy -> (
        match
          P.for_execution proxy "remote-env" "execution-1" "token-1" None
            None
        with
        | Error _ -> false
        | Ok scoped -> (
            match
              ( P.remote_launch_config scoped P.Require_true
                  P.Masking_disabled,
                P.prepare_for_optional_environment ~on_windows:false
                  ~on_macos:false scoped
                  [ (N.proxy_attribution_token_env_key, "foreign-token") ]
                  None )
            with
            | Ok launch, Ok prepared ->
                let vendor_providers =
                  [ ( "vendor",
                      "env=VENDOR_TOKEN;patterns=vendor_[a-z]{8};\
                       url_prefixes=https://api.vendor.example;auth=bearer"
                    ) ]
                in
                let custom_config =
                  { base_config with
                    P.cfg_credential_providers = vendor_providers }
                in
                let custom_fixture = make_fixture custom_config in
                let custom_ok =
                  match
                    P.build ~on_windows:false (builder custom_fixture)
                  with
                  | Error _ -> false
                  | Ok custom_proxy ->
                      (match
                         P.remote_launch_config custom_proxy
                           P.Default_false P.Masking_built_in_only
                       with
                       | Ok custom_launch ->
                           custom_launch.P.remote_proxy_config
                           = launch.P.remote_proxy_config
                           && not (masking_enabled custom_launch)
                       | Error _ -> false)
                      && (match
                            P.remote_launch_config custom_proxy
                              P.Default_false
                              P.Masking_with_configured_providers
                          with
                          | Error _ -> true
                          | Ok _ -> false)
                in
                close_fixture custom_fixture;
                let plain_config =
                  { custom_config with
                    P.cfg_dangerously_allow_plaintext_credential_injection =
                      false }
                in
                let plain_fixture = make_fixture plain_config in
                let plain_ok =
                  match P.build ~on_windows:false (builder plain_fixture) with
                  | Error _ -> false
                  | Ok plain_proxy ->
                      (match
                         P.remote_launch_config plain_proxy P.Default_false
                           P.Masking_disabled
                       with
                       | Ok plain_launch ->
                           plain_launch.P.remote_proxy_config
                           = launch.P.remote_proxy_config
                       | Error _ -> false)
                      && (match
                            P.remote_launch_config plain_proxy
                              P.Default_false
                              P.Masking_with_configured_providers
                          with
                          | Ok custom_launch ->
                              masking_enabled custom_launch
                              && custom_launch
                                   .P.remote_credential_masking_providers
                                 = Some vendor_providers
                          | Error _ -> false)
                in
                close_fixture plain_fixture;
                let owner_config =
                  P.set_allowed_domains P.default_network_proxy_config
                    [ "owner.example" ]
                in
                let owner_ok =
                  match
                    P.for_execution proxy "remote-env" "execution-2"
                      "token-2"
                      (Some
                         (P.environment_policy_from_config owner_config
                            false))
                      None
                  with
                  | Error _ -> false
                  | Ok owner_scoped -> (
                      match
                        P.remote_launch_config owner_scoped
                          P.Default_false P.Masking_disabled
                      with
                      | Error _ -> true
                      | Ok _ -> false)
                in
                let matrix_ok =
                  List.for_all
                    (fun (enabled, mode, allowed_domain, proxy_url) ->
                      let config =
                        { P.default_network_proxy_config with
                          P.cfg_enabled = enabled; P.cfg_mode = mode }
                      in
                      let config =
                        match allowed_domain with
                        | Some domain ->
                            P.set_allowed_domains config [ domain ]
                        | None -> config
                      in
                      let config =
                        match proxy_url with
                        | Some url -> { config with P.cfg_proxy_url = url }
                        | None -> config
                      in
                      let config =
                        P.set_credential_broker_enabled config true
                      in
                      let matrix_fixture = make_fixture config in
                      let ok =
                        match
                          P.build ~on_windows:false
                            (builder matrix_fixture)
                        with
                        | Error _ -> false
                        | Ok matrix_proxy ->
                            List.for_all
                              (fun (masking, expected) ->
                                match
                                  P.remote_launch_config matrix_proxy
                                    P.Default_false masking
                                with
                                | Ok matrix_launch ->
                                    matrix_launch.P.remote_proxy_config
                                      .P.cfg_enabled
                                    && matrix_launch.P.remote_proxy_config
                                         .P.cfg_mode
                                       = mode
                                    && masking_enabled matrix_launch
                                       = expected
                                | Error _ -> false)
                              [ (P.Masking_disabled, false);
                                (P.Masking_built_in_only, true) ]
                      in
                      close_fixture matrix_fixture;
                      ok)
                    [ (false, P.Full, Some "*", None);
                      (false, P.Full, Some "example.com", None);
                      (false, P.Full, None, Some "http://127.0.0.1:8123");
                      (true, P.Full, None, None);
                      (true, P.Limited, None, None) ]
                in
                 launch.P.remote_environment_id = Some "remote-env"
                && launch.P.remote_execution_id = Some "execution-1"
                && not launch.P.remote_proxy_config.P.cfg_enabled
                && (match
                      P.remote_launch_config scoped P.Default_false
                        P.Masking_built_in_only
                    with
                    | Error _ -> true
                    | Ok _ -> false)
                && custom_ok && plain_ok && owner_ok && matrix_ok
                && env_get prepared.P.prepared_env
                     N.proxy_attribution_token_env_key
                   = Some "token-1"
            | _ -> false))
  in
  close_fixture fixture;
  outcome

(* managed_proxy_builder_lazily_upgrades_disabled_socks *)
let check_managed_proxy_builder_lazily_upgrades_disabled_socks () =
  let non_windows =
    let http_fd, http_addr = bind_ephemeral () in
    Unix.close http_fd;
    let occupied_fd, socks_addr = bind_ephemeral () in
    let config =
      { P.default_network_proxy_config with
        P.cfg_enabled = true; P.cfg_enable_socks5 = false;
        P.cfg_proxy_url = "http://" ^ addr_string http_addr;
        P.cfg_socks_url = "http://" ^ addr_string socks_addr }
    in
    let fixture = make_fixture config in
    let outcome =
      match P.build ~on_windows:false (builder fixture) with
      | Error _ -> false
      | Ok proxy ->
          let local = local_of proxy in
          is_loopback local.P.local_http_addr
          && local.P.local_http_addr.R.port <> 0
          && P.local_socks_addr ~on_windows:false local = socks_addr
          && (match local.P.local_reserved_listeners with
              | Some reserved -> P.take_socks reserved = None
              | None -> false)
    in
    close_fixture fixture;
    Unix.close occupied_fd;
    outcome
  in
  let windows =
    let http_fd, http_addr = bind_ephemeral () in
    Unix.close http_fd;
    let occupied_fd, socks_addr = bind_ephemeral () in
    let config =
      { P.default_network_proxy_config with
        P.cfg_enabled = true; P.cfg_enable_socks5 = false;
        P.cfg_proxy_url = "http://" ^ addr_string http_addr;
        P.cfg_socks_url = "http://" ^ addr_string socks_addr }
    in
    let fixture = make_fixture config in
    let outcome =
      match P.build ~on_windows:true (builder fixture) with
      | Error _ -> false
      | Ok proxy -> (
          let local = local_of proxy in
          let first_ok =
            is_loopback local.P.local_http_addr
            && local.P.local_http_addr.R.port <> 0
            && P.local_socks_addr ~on_windows:true local = socks_addr
            && local.P.local_http_addr = http_addr
            && local.P.local_reserved_listeners = None
            && local.P.local_windows_runtime <> None
            && P.network_proxy_restricting_sid ~on_windows:true proxy None
               = None
          in
          match P.run ~on_windows:true proxy with
          | Error _ -> false
          | Ok handle -> (
              let sid_running =
                P.network_proxy_restricting_sid ~on_windows:true proxy None
                <> None
              in
              let before =
                P.prepare_for_optional_environment ~on_windows:true
                  ~on_macos:false proxy
                  [ (N.windows_sandbox_proxy_ports_env_key, "1,2") ]
                  None
              in
              let environment_id = "cached-before-socks-upgrade" in
              let env_before =
                P.prepare_for_optional_environment ~on_windows:true
                  ~on_macos:false proxy [] (Some environment_id)
              in
              let before_ok =
                match (before, env_before) with
                | Ok before, Ok env_before ->
                    (portable before).R.context_loopback_ports
                    = [ local.P.local_http_addr.R.port ]
                    && env_get before.P.prepared_env
                         N.windows_sandbox_proxy_ports_env_key
                       = Some
                           (string_of_int local.P.local_http_addr.R.port)
                    && env_get before.P.prepared_env "ALL_PROXY"
                       = Some
                           ("http://" ^ addr_string local.P.local_http_addr)
                    && (portable env_before).R.context_loopback_ports
                       = [ local.P.local_http_addr.R.port ]
                | _ -> false
              in
              let requested_fd, requested_socks_addr = bind_ephemeral () in
              let socks_config =
                { P.default_network_proxy_config with
                  P.cfg_enabled = true; P.cfg_enable_socks5 = true;
                  P.cfg_proxy_url = "http://" ^ addr_string http_addr;
                  P.cfg_socks_url =
                    "socks5://" ^ addr_string requested_socks_addr }
              in
              let socks_fixture = make_fixture socks_config in
              let socks_ops =
                { socks_fixture.ops with
                  P.op_windows_shared_ingress =
                    fixture.ops.P.op_windows_shared_ingress;
                  P.op_register_windows_route =
                    fixture.ops.P.op_register_windows_route }
              in
              let upgrade_ok =
                match
                  P.build ~on_windows:true
                    (P.builder_state (P.builder_default socks_ops) 11)
                with
                | Error _ -> false
                | Ok socks_proxy -> (
                    let socks_local = local_of socks_proxy in
                    let actual_socks =
                      P.local_socks_addr ~on_windows:true socks_local
                    in
                    let range_lo, range_hi =
                      P.windows_managed_socks_proxy_ports
                    in
                    match P.run ~on_windows:true socks_proxy with
                    | Error _ -> false
                    | Ok socks_handle ->
                        let expected_ports =
                          List.sort compare
                            [ local.P.local_http_addr.R.port;
                              actual_socks.R.port ]
                        in
                        let after =
                          P.prepare_for_optional_environment
                            ~on_windows:true ~on_macos:false proxy [] None
                        in
                        let env_after =
                          P.prepare_for_optional_environment
                            ~on_windows:true ~on_macos:false proxy []
                            (Some environment_id)
                        in
                        let socks_prepared =
                          P.prepare_for_optional_environment
                            ~on_windows:true ~on_macos:false socks_proxy
                            [] None
                        in
                        let remote =
                          P.prepare_for_remote_environment
                            ~on_windows:true ~on_macos:false proxy
                            [ (N.windows_sandbox_proxy_ports_env_key,
                               "1,2") ]
                            "remote"
                        in
                        let prepared_ok prepared =
                          (portable prepared).R.context_loopback_ports
                          = expected_ports
                          && env_get prepared.P.prepared_env
                               N.windows_sandbox_proxy_ports_env_key
                             = Some
                                 (String.concat ","
                                    (List.map string_of_int expected_ports))
                          && env_get prepared.P.prepared_env "ALL_PROXY"
                             = Some
                                 ("http://"
                                  ^ addr_string local.P.local_http_addr)
                        in
                        let ok =
                          requested_socks_addr <> socks_addr
                          && socks_local.P.local_http_addr
                             = local.P.local_http_addr
                          && is_loopback actual_socks
                          && actual_socks <> requested_socks_addr
                          && actual_socks.R.port >= range_lo
                          && actual_socks.R.port <= range_hi
                          && P.local_socks_addr ~on_windows:true local
                             = actual_socks
                          && (match (after, env_after) with
                              | Ok after, Ok env_after ->
                                  prepared_ok after
                                  && prepared_ok env_after
                              | _ -> false)
                          && (match socks_prepared with
                              | Ok socks_prepared ->
                                  (portable socks_prepared)
                                    .R.context_loopback_ports
                                  = expected_ports
                                  && env_get socks_prepared.P.prepared_env
                                       "ALL_PROXY"
                                     = Some
                                         ("socks5h://"
                                          ^ addr_string actual_socks)
                              | Error _ -> false)
                          && (match remote with
                              | Ok remote ->
                                  List.length
                                    (portable remote)
                                      .R.context_loopback_ports
                                  = 1
                                  && env_get remote.P.prepared_env
                                       N.windows_sandbox_proxy_ports_env_key
                                     = None
                              | Error _ -> false)
                          && P.network_proxy_restricting_sid
                               ~on_windows:true proxy (Some "remote")
                             = None
                        in
                        ignore (P.handle_shutdown socks_handle);
                        ok)
              in
              Unix.close requested_fd;
              close_fixture socks_fixture;
              let shutdown = P.handle_shutdown handle in
              first_ok && sid_running && before_ok && upgrade_ok
              && shutdown = Ok ()
              && P.network_proxy_restricting_sid ~on_windows:true proxy None
                 = None))
    in
    close_fixture fixture;
    Unix.close occupied_fd;
    outcome
  in
  non_windows && windows

let checks =
  [ ("wait_fails_fast_when_either_listener_fails",
     check_wait_fails_fast_when_either_listener_fails ());
    ("proxy_startup_ignores_macos_unix_socket_permissions_on_windows",
     check_proxy_startup_ignores_macos_unix_socket_permissions_on_windows ());
    ("remote_policy_decider_rechecks_live_policy_and_restores_attribution",
     check_remote_policy_decider_rechecks_live_policy_and_restores_attribution ());
    ("remote_policy_decider_stops_with_execution_scope",
     check_remote_policy_decider_stops_with_execution_scope ());
    ("managed_proxy_builder_uses_loopback_ports",
     check_managed_proxy_builder_uses_loopback_ports ());
    ("non_codex_managed_proxy_builder_uses_configured_ports",
     check_non_codex_managed_proxy_builder_uses_configured_ports ());
    ("prepare_for_optional_environment_preserves_effective_unix_socket_permissions",
     check_prepare_for_optional_environment_preserves_effective_unix_socket_permissions ());
    ("prepare_for_environment_keeps_env_and_sandbox_ports_in_sync",
     check_prepare_for_environment_keeps_env_and_sandbox_ports_in_sync ());
    ("private_credential_context_prepares_spawn_ready_env",
     check_private_credential_context_prepares_spawn_ready_env ());
    ("remote_launch_config_carries_execution_scope",
     check_remote_launch_config_carries_execution_scope ());
    ("managed_proxy_builder_lazily_upgrades_disabled_socks",
     check_managed_proxy_builder_lazily_upgrades_disabled_socks ()) ]
