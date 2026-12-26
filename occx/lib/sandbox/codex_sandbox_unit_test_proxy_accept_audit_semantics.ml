(* Sandbox unit-test ninth round: network-proxy http_proxy
   accept/plain (22), socks5 mode guards (8), network_policy
   audit events (9), connect_policy dial checks (6) -- 45
   upstream tests pinned by name, semantic 1:1 only, absent-
   by-name 103 of 424 before this round.  Production accept/
   plain/socks/connect bodies wired to production runtime
   state (mock DNS only, never real DNS), audit emitter,
   blocked queue, MITM hook compiler/evaluator and credential
   destination matcher; only the broker dummy/real table and
   wire sockets (real loopback) sit at the injected boundary.
   macOS unix-socket arms via on_macos (C, platform_verified
   = false); windows tilde stays C blocked.  Hook-trust
   marker probe resident round 5.  ococ: no network proxy. *)
let platform_verified = false

let pinned_count = 45

let residual_registry =
  [ ("sandboxing launch windows tilde", 1, "blocked-platform");
    ("hook engine wiring to trust gate (main and sub paths)", 1,
     "registered-residual");
    ("sandbox -P profile wiring", 1, "registered-residual");
    ("approved-hosts decider/remote transport", 1,
     "registered-residual") ]
module A = Codex_network_policy_audit_transaction_semantics
module H = Codex_http_proxy_accept_semantics
module S = Codex_socks5_accept_semantics
module Rt = Codex_network_proxy_runtime_semantics
module Cfg = Codex_proxy_config_dial_policy
module Cp = Codex_connect_policy_dial_semantics
module Broker = Codex_credential_broker_policy
module Hook = Codex_mitm_hook_evaluation_semantics
module Up = Codex_proxy_upstream_connector_semantics
module Dm = Codex_domain_matcher

let timestamp = A.audit_timestamp_of_epoch_millis 1767225600000L

let contains_sub s sub =
  let n = String.length s and m = String.length sub in
  let rec go i = i + m <= n && (String.sub s i m = sub || go (i + 1)) in
  m = 0 || go 0

let field fields name = List.assoc_opt name fields

type fixture = {
  state : Rt.network_proxy_state;
  build :
    Rt.runtime_config ->
    Rt.runtime_constraints ->
    string ->
    (Rt.config_state, string) result;
  audit_fields : (string * string) list list ref;
  audit_events : A.network_policy_audit_event list ref;
  process_metadata : A.process_log_metadata ref;
  decider :
    (A.network_policy_request -> A.network_decision) option ref;
  decider_reviews : bool ref;
  binding : Broker.credential_host_binding option ref;
  broker_enabled : bool ref;
  real_token : string ref;
  dummy_token : string ref;
  last_dial : Cp.dial_policy option ref;
  serve_resolved : (string * int) list ref;
  dial_count : int ref;
  serve_count : int ref;
}
let entries permission patterns =
  List.map
    (fun pattern ->
      { Cfg.entry_pattern = pattern; Cfg.entry_permission = permission })
    patterns

let destination_host destination =
  match String.index_opt destination '/' with
  | _ when contains_sub destination "://" ->
      let rest =
        let i = ref 0 in
        while
          !i + 2 < String.length destination
          && String.sub destination !i 3 <> "://"
        do
          incr i
        done;
        String.sub destination (!i + 3)
          (String.length destination - !i - 3)
      in
      let authority =
        match String.index_opt rest '/' with
        | Some i -> String.sub rest 0 i
        | None -> rest
      in
      let host =
        if String.starts_with ~prefix:"[" authority then
          match String.index_opt authority ']' with
          | Some i -> String.sub authority 1 (i - 1)
          | None -> authority
        else
          match String.rindex_opt authority ':' with
          | Some i -> String.sub authority 0 i
          | None -> authority
      in
      Dm.normalize_host host
  | _ -> Dm.normalize_host destination

let parse_destination_request destination =
  if not (contains_sub destination "://") then None
  else
    let scheme_end = ref 0 in
    while
      !scheme_end + 2 < String.length destination
      && String.sub destination !scheme_end 3 <> "://"
    do
      incr scheme_end
    done;
    let scheme = String.sub destination 0 !scheme_end in
    let rest =
      String.sub destination (!scheme_end + 3)
        (String.length destination - !scheme_end - 3)
    in
    let authority, path =
      match String.index_opt rest '/' with
      | Some i ->
          ( String.sub rest 0 i,
            String.sub rest i (String.length rest - i) )
      | None -> (rest, "/")
    in
    let port =
      if String.starts_with ~prefix:"[" authority then
        match String.index_opt authority ']' with
        | Some i
          when i + 1 < String.length authority
               && authority.[i + 1] = ':' ->
            int_of_string_opt
              (String.sub authority (i + 2)
                 (String.length authority - i - 2))
        | _ -> None
      else
        match String.rindex_opt authority ':' with
        | Some i ->
            int_of_string_opt
              (String.sub authority (i + 1)
                 (String.length authority - i - 1))
        | None -> None
    in
    Some
      { Broker.req_scheme = scheme;
        Broker.req_port = port;
        Broker.req_path = path }
let make_fixture ?(allowed = []) ?(denied = []) ?(review = [])
    ?(enabled = true) ?(mode = Cfg.Full) ?allow_local_binding
    ?(mitm = false) ?(mitm_present = false)
    ?(credential_broker = false) ?(plaintext = false)
    ?(allow_upstream = true) ?(hooks = []) ?(unix_sockets = [])
    ?(on_macos = false) ?binding ?audit_metadata () =
  let config =
    { Rt.default_runtime_config with
      Rt.cfg_enabled = enabled;
      Rt.cfg_mode = mode;
      Rt.cfg_domains =
        (match
           entries Cfg.Allow_domain allowed
           @ entries Cfg.Deny_domain denied
         with
         | [] -> None
         | es -> Some es);
      Rt.cfg_review_domains = review;
      Rt.cfg_allow_unix_sockets = unix_sockets;
      Rt.cfg_allow_local_binding = allow_local_binding;
      Rt.cfg_allow_upstream_proxy = allow_upstream;
      Rt.cfg_mitm = mitm || credential_broker;
      Rt.cfg_credential_broker = credential_broker;
      Rt.cfg_dangerously_allow_plaintext_credential_injection =
        plaintext }
  in
  let hook_hosts = List.map (fun h -> h.Hook.cfg_host) hooks in
  let build config constraints executor_os =
    match
      Rt.build_policy_state
        ~compile_mitm_hooks:(fun _ -> Ok (hook_hosts, []))
        ~validate_unix_socket_paths:(fun _ _ -> Ok ())
        config constraints executor_os
    with
    | Error _ as e -> e
    | Ok policy ->
        if mitm_present then policy.Rt.state_mitm <- Some "mitm";
        Ok policy
  in
  match build config Rt.default_constraints "linux" with
  | Error _ -> None
  | Ok policy ->
      let metadata =
        match audit_metadata with
        | Some m -> m
        | None -> Rt.default_audit_metadata
      in
      let state =
        Rt.with_reloader_and_audit_metadata policy
          Rt.static_config_reloader metadata Rt.Default_false
      in
      let state = { state with Rt.proxy_on_macos = on_macos } in
      let fixture =
        { state;
          build;
          audit_fields = ref [];
          audit_events = ref [];
          process_metadata = ref A.empty_process_log_metadata;
          decider = ref None;
          decider_reviews = ref false;
          binding = ref binding;
          broker_enabled = ref credential_broker;
          real_token = ref "";
          dummy_token = ref "";
          last_dial = ref None;
          serve_resolved = ref [];
          dial_count = ref 0;
          serve_count = ref 0 }
      in
      (* Broker credential table at the injected boundary: the
         dummy/real pair plus the provider host binding; every
         match decision runs through the production credential
         destination matcher. *)
      let broker = Rt.credential_broker state in
      let replace_dummy headers =
        if !(fixture.dummy_token) <> "" then
          headers :=
            List.map
              (fun (name, value) ->
                if
                  String.lowercase_ascii name = "authorization"
                  && contains_sub value !(fixture.dummy_token)
                then
                  let i = ref 0 in
                  while
                    !i + String.length !(fixture.dummy_token)
                    <= String.length value
                    && String.sub value !i
                         (String.length !(fixture.dummy_token))
                       <> !(fixture.dummy_token)
                  do
                    incr i
                  done;
                  ( name,
                    String.sub value 0 !i ^ !(fixture.real_token)
                    ^ String.sub value
                        (!i + String.length !(fixture.dummy_token))
                        (String.length value - !i
                         - String.length !(fixture.dummy_token)) )
                else (name, value))
              !headers
      in
      let broker =
        { broker with
          Rt.broker_ops =
            { broker.Rt.broker_ops with
              Rt.op_inject_request_headers =
                (fun destination headers environment_id ->
                  match (!(fixture.binding), environment_id) with
                  | Some binding, None ->
                      let host = destination_host destination in
                      let matches =
                        match parse_destination_request destination with
                        | Some request ->
                            Broker.binding_matches_request binding host
                              (Some request)
                        | None ->
                            (* Bare host: configured destinations
                               require a request URL; only exact /
                               pattern bindings match. *)
                            Broker.binding_matches_request binding host
                              None
                      in
                      if matches then replace_dummy headers
                  | _ -> ());
              Rt.op_host_protocols =
                (fun host port environment_id ->
                  match (!(fixture.binding), environment_id) with
                  | Some binding, None ->
                      let tls =
                        Broker.binding_requires_mitm binding host port
                      in
                      let http =
                        match binding with
                        | Broker.Configured_hosts destinations ->
                            List.exists
                              (fun dest ->
                                Broker
                                .destination_requires_http_interception
                                  dest host port)
                              destinations
                        | _ -> false
                      in
                      { Rt.proto_tls = tls; Rt.proto_http = http }
                  | _ -> { Rt.proto_tls = false; Rt.proto_http = false });
              Rt.op_request_matches_hooked_host_alias =
                (fun destination headers hooked_hosts _environment_id ->
                  !(fixture.broker_enabled)
                  && !(fixture.dummy_token) <> ""
                  && List.exists
                       (fun (_, value) ->
                         contains_sub value !(fixture.dummy_token))
                       !headers
                  &&
                  let host = destination_host destination in
                  List.exists
                    (fun hooked ->
                      (Broker.github_cloud_host host
                       && Broker.github_cloud_host hooked)
                      || (host = Broker.openai_api_host
                          && hooked = Broker.openai_api_host))
                    hooked_hosts) } }
      in
      state.Rt.proxy_credential_broker := broker;
      Some fixture

let with_fixture fixture f =
  match fixture with None -> false | Some fixture -> f fixture

let audit_state fixture =
  let metadata = Rt.audit_metadata fixture.state in
  { A.state_execution_id = Rt.execution_id fixture.state;
    A.state_environment_id = Rt.environment_id fixture.state;
    A.state_audit_metadata =
      { A.conversation_id = metadata.Rt.conversation_id;
        A.app_version = metadata.Rt.app_version;
        A.user_account_id = metadata.Rt.user_account_id;
        A.auth_mode = metadata.Rt.auth_mode;
        A.originator = metadata.Rt.originator;
        A.user_email = metadata.Rt.user_email;
        A.terminal_type = metadata.Rt.terminal_type;
        A.model = metadata.Rt.model;
        A.slug = metadata.Rt.slug };
    A.state_process_log_metadata = !(fixture.process_metadata);
    A.launch_trace_id = None;
    A.launch_span_id = None;
    A.policy_audit_observer =
      Some
        (fun event ->
          fixture.audit_events := !(fixture.audit_events) @ [ event ]) }
let public_lookup _host _port = Rt.Lookup_ok [ "93.184.215.14" ]
let host_blocked_of fixture authorization host port =
  match
    Rt.host_blocked_with_lookup fixture.state host port None
      authorization public_lookup
  with
  | Error _ as e -> e
  | Ok Rt.Allowed -> Ok A.Host_allowed
  | Ok (Rt.Blocked Rt.Denied) -> Ok (A.Host_blocked A.Block_denied)
  | Ok (Rt.Blocked Rt.Not_allowed) ->
      Ok (A.Host_blocked A.Block_not_allowed)
  | Ok (Rt.Blocked Rt.Not_allowed_local) ->
      Ok (A.Host_blocked A.Block_not_allowed_local)
let decider_of fixture =
  Option.map
    (fun decide ->
      A.make_decider ~reviews_requests:!(fixture.decider_reviews)
        decide)
    !(fixture.decider)
let evaluate fixture request dial_target =
  let result =
    A.evaluate_host_policy_for_dial (audit_state fixture) ~timestamp
      ~host_blocked:(host_blocked_of fixture Rt.Require_allowlist)
      ~host_blocked_approved:(host_blocked_of fixture Rt.Approved)
      ~decider:(decider_of fixture) ~request ~dial_target
  in
  (match result with
   | Ok eval ->
       fixture.audit_fields :=
         !(fixture.audit_fields) @ [ eval.A.eval_audit_fields ];
       fixture.last_dial :=
         Option.map
           (fun dial ->
             { Cp.policy_target =
                 { Cp.target_host = Cp.Name dial.A.dial_target_host;
                   Cp.target_port = dial.A.dial_target_port };
               Cp.policy_authorization =
                 (match dial.A.dial_authorization with
                  | A.Approved -> Rt.Approved
                  | A.Require_allowlist -> Rt.Require_allowlist);
               Cp.policy_protocol = dial.A.dial_request_protocol;
               Cp.policy_client = None;
               Cp.policy_method = None })
           eval.A.eval_dial_policy
   | Error _ -> ());
  result

let to_h_decision = function
  | A.Allow -> H.Decision_allow
  | A.Deny { reason; source; decision } ->
      H.Decision_deny
        { deny_reason = reason; deny_source = source;
          deny_decision = decision }
let policy_request_of (request : H.policy_request) =
  A.network_policy_request_new
    { A.args_protocol = request.H.policy_protocol;
      A.args_host = request.H.policy_host;
      A.args_port = request.H.policy_port;
      A.args_environment_id = request.H.policy_environment_id;
      A.args_client_addr = request.H.policy_client_addr;
      A.args_method = request.H.policy_method;
      A.args_command = None;
      A.args_exec_policy_hint = None }
let evaluate_for_h fixture request authority =
  match
    evaluate fixture (policy_request_of request)
      (Some (authority.H.authority_host, authority.H.authority_port))
  with
  | Error _ as e -> e
  | Ok eval -> Ok (to_h_decision eval.A.eval_decision)
let record_blocked fixture (args : H.blocked_request_args) =
  let _ =
    Rt.record_blocked fixture.state
      (Rt.blocked_request_new ~now:0L
         { Rt.args_host = args.H.record_host;
           Rt.args_reason = args.H.record_reason;
           Rt.args_client = args.H.record_client;
           Rt.args_method = args.H.record_method;
           Rt.args_mode = args.H.record_mode;
           Rt.args_protocol = args.H.record_protocol;
           Rt.args_decision = args.H.record_decision;
           Rt.args_source = args.H.record_source;
           Rt.args_port = args.H.record_port })
  in
  ()
let audit_block fixture (args : H.block_decision_audit_event_args) =
  let fields, _event =
    A.emit_block_decision_audit_event (audit_state fixture) ~timestamp
      { A.block_source = args.H.audit_source;
        A.block_reason = args.H.audit_reason;
        A.block_protocol = args.H.audit_protocol;
        A.block_server_address = args.H.audit_server_address;
        A.block_server_port = args.H.audit_server_port;
        A.block_method = args.H.audit_method;
        A.block_client_addr = args.H.audit_client_addr }
  in
  fixture.audit_fields := !(fixture.audit_fields) @ [ fields ]
let audit_allow fixture (args : H.block_decision_audit_event_args) =
  let fields, _event =
    A.emit_allow_decision_audit_event (audit_state fixture) ~timestamp
      { A.block_source = args.H.audit_source;
        A.block_reason = args.H.audit_reason;
        A.block_protocol = args.H.audit_protocol;
        A.block_server_address = args.H.audit_server_address;
        A.block_server_port = args.H.audit_server_port;
        A.block_method = args.H.audit_method;
        A.block_client_addr = args.H.audit_client_addr }
  in
  fixture.audit_fields := !(fixture.audit_fields) @ [ fields ]
let tcp_connect fixture (ip, port) =
  incr fixture.dial_count;
  try
    let sock = Unix.socket Unix.PF_INET Unix.SOCK_STREAM 0 in
    Unix.connect sock
      (Unix.ADDR_INET (Unix.inet_addr_of_string ip, port));
    Unix.close sock;
    Ok (Printf.sprintf "%s:%d" ip port)
  with Unix.Unix_error (err, _, _) ->
    Error
      { Cp.io_kind = "Other"; Cp.io_message = Unix.error_message err }
let connect_ops fixture =
  { Cp.resolved_target_blocked =
      (fun host ip authorization ->
        Rt.resolved_target_blocked fixture.state host ip authorization);
    Cp.allow_local_binding =
      (fun () -> Rt.allow_local_binding fixture.state);
    Cp.host_blocked_with_local_binding =
      (fun host port authorization ->
        Rt.host_blocked_with_lookup fixture.state host port None
          authorization public_lookup);
    Cp.tcp_connect = tcp_connect fixture;
    Cp.emit_block_audit =
      (fun args ->
        audit_block fixture
          { H.audit_source = args.A.block_source;
            H.audit_reason = args.A.block_reason;
            H.audit_protocol = args.A.block_protocol;
            H.audit_server_address = args.A.block_server_address;
            H.audit_server_port = args.A.block_server_port;
            H.audit_method = args.A.block_method;
            H.audit_client_addr = args.A.block_client_addr });
    Cp.record_blocked =
      (fun args ->
        record_blocked fixture
          { H.record_host = args.Rt.args_host;
            H.record_reason = args.Rt.args_reason;
            H.record_client = args.Rt.args_client;
            H.record_method = args.Rt.args_method;
            H.record_mode = args.Rt.args_mode;
            H.record_protocol = args.Rt.args_protocol;
            H.record_decision = args.Rt.args_decision;
            H.record_source = args.Rt.args_source;
            H.record_port = args.Rt.args_port };
        Ok ()) }
let serve_via_connect fixture authority =
  incr fixture.serve_count;
  match !(fixture.serve_resolved) with
  | [] ->
      Ok { H.status = 200; H.resp_headers = []; H.body = "upstream" }
  | resolved -> (
      let target =
        { Cp.target_host = Cp.Name authority.H.authority_host;
          Cp.target_port = authority.H.authority_port }
      in
      match
        Cp.target_checked_serve (connect_ops fixture) ~on_macos:false
          ~on_windows:false
          { Cp.input_has_proxy_address = false;
            Cp.input_target = Ok (Some target);
            Cp.input_dial_policy = !(fixture.last_dial);
            Cp.input_resolved_addrs = resolved }
      with
      | Cp.Serve_connected _ ->
          Ok { H.status = 200; H.resp_headers = []; H.body = "upstream" }
      | Cp.Serve_resolved_targets_denied ->
          Error
            (H.Serve_resolved_targets_denied
               Cp.resolved_targets_denied_message)
      | Cp.Serve_error err -> Error (H.Serve_error err.Cp.io_message))
let state_ops fixture hooks on_macos =
  let compiled_hooks =
    match
      Hook.compile_mitm_hooks Hook.default_hook_compile_ops
        { Hook.np_mitm = true; Hook.np_mitm_hooks = hooks }
    with
    | Ok compiled -> compiled
    | Error _ -> []
  in
  { H.log = (fun _ _ -> ());
    H.audit_block = audit_block fixture;
    H.audit_allow = audit_allow fixture;
    H.record_blocked = record_blocked fixture;
    H.enabled = (fun () -> Rt.enabled fixture.state);
    H.method_allowed =
      (fun method_ -> Rt.method_allowed fixture.state method_);
    H.network_mode = (fun () -> Rt.network_mode fixture.state);
    H.mitm_state =
      (fun () ->
        match Rt.mitm_state fixture.state with
        | Ok present -> Ok (present <> None)
        | Error _ as e -> e);
    H.host_mitm_requirement =
      (fun host port ->
        match Rt.host_mitm_requirement fixture.state host port with
        | Error _ as e -> e
        | Ok Rt.Mitm_none -> Ok H.Mitm_none
        | Ok Rt.Mitm_always -> Ok H.Mitm_always
        | Ok (Rt.Mitm_credential protocols) ->
            Ok
              (H.Mitm_credential
                 { H.proto_tls = protocols.Rt.proto_tls;
                   H.proto_http = protocols.Rt.proto_http }));
    H.allow_upstream_proxy =
      (fun () -> Rt.allow_upstream_proxy fixture.state);
    H.is_unix_socket_allowed =
      (fun path ->
        Rt.is_unix_socket_allowed ~canonicalize:(fun p -> Some p)
          fixture.state path);
    H.unix_socket_permissions_supported = on_macos;
    H.on_macos;
    H.plaintext_credential_injection_enabled =
      (fun () -> Rt.plaintext_credential_injection_enabled fixture.state);
    H.evaluate_mitm_hook_request =
      (fun host request origin destinations ->
        let path =
          match request.H.request_path_and_query with
          | Some path -> (
              match String.index_opt path '?' with
              | Some i -> String.sub path 0 i
              | None -> path)
          | None -> "/"
        in
        let evaluate_hooks _hosts _host _method _headers environment_id =
          let hook_request =
            Hook.make_request ~method_:request.H.request_method ~path
              ~headers:
                (List.map
                   (fun (name, value) ->
                     (String.lowercase_ascii name, [ value ]))
                   request.H.request_headers)
              ()
          in
          match
            Hook.evaluate_mitm_hooks compiled_hooks host hook_request
              { Hook.origin_scheme = origin.H.origin_scheme;
                Hook.origin_port = origin.H.origin_port }
              environment_id
          with
          | Hook.Matched _ -> Rt.Hook_matched false
          | Hook.Hooked_host_no_match -> Rt.Hooked_host_no_match
          | Hook.No_hooks_for_host -> Rt.No_hooks_for_host
        in
        match
          Rt.evaluate_mitm_hook_request ~evaluate_hooks fixture.state
            host request.H.request_method
            (ref request.H.request_headers)
            destinations
        with
        | Error _ as e -> e
        | Ok (Rt.Hook_matched _) -> Ok H.Hook_matched
        | Ok Rt.Hooked_host_no_match -> Ok H.Hook_hooked_host_no_match
        | Ok Rt.No_hooks_for_host -> Ok H.Hook_no_hooks_for_host);
    H.inject_request_credentials =
      (fun destination headers ->
        Rt.inject_request_credentials fixture.state destination headers);
    H.serve_upstream =
      (fun _kind request ->
        match request.H.request_authority with
        | Ok authority -> serve_via_connect fixture authority
        | Error err -> Error (H.Serve_error err));
    H.serve_unix_socket =
      (fun path _request ->
        try
          let sock = Unix.socket Unix.PF_UNIX Unix.SOCK_STREAM 0 in
          Unix.connect sock (Unix.ADDR_UNIX path);
          Unix.close sock;
          Ok { H.status = 200; H.resp_headers = []; H.body = "unix" }
        with Unix.Unix_error (err, _, _) ->
          Error (Unix.error_message err)) }
let requires_review fixture (request : H.policy_request) =
  match decider_of fixture with
  | None -> Ok false
  | Some decider ->
      A.requires_review ~decider
        ~host_requires_review:(fun host port ->
          Rt.host_requires_review ~lookup:public_lookup fixture.state
            host port)
        ~host:request.H.policy_host ~port:request.H.policy_port

let connect_accept fixture hooks on_macos environment_id request =
  H.http_connect_accept
    { H.state_ops = state_ops fixture hooks on_macos;
      H.has_decider = !(fixture.decider) <> None;
      H.environment_id;
      H.requires_review = requires_review fixture;
      H.evaluate_host_policy_for_dial = evaluate_for_h fixture }
    request

let plain_proxy fixture hooks on_macos environment_id request =
  H.http_plain_proxy
    { H.plain_state_ops = state_ops fixture hooks on_macos;
      H.plain_has_decider = !(fixture.decider) <> None;
      H.plain_environment_id = environment_id;
      H.plain_requires_review = requires_review fixture;
      H.evaluate_transaction =
        (fun request authority _http_request ->
          evaluate_for_h fixture request authority);
      H.plain_evaluate_host_policy_for_dial = evaluate_for_h fixture }
    request

let authority ?explicit ?(default_port = false) host port =
  { H.authority_host = host;
    H.authority_port = port;
    H.authority_explicit_port = explicit;
    H.authority_has_default_port = default_port }
let http_request ?(method_ = "GET") ?scheme ?path ?(headers = [])
    authority =
  H.make_http_request ~method_ ?uri_scheme:scheme
    ?path_and_query:path ~headers (Ok authority)
let x_proxy_error response =
  H.headers_get response.H.resp_headers "x-proxy-error"

let drain_blocked fixture =
  match Rt.drain_blocked fixture.state with
  | Ok blocked -> blocked
  | Error _ -> []
let virtualize fixture env =
  List.map
    (fun (key, value) ->
      if
        List.mem key
          [ "GH_TOKEN"; "GH_ENTERPRISE_TOKEN"; "OPENAI_API_KEY";
            "PROVIDER_TOKEN" ]
      then begin
        fixture.real_token := value;
        let dummy =
          if key = "PROVIDER_TOKEN" then
            "provider_abcdefghijklmnopqrstuvwx"
          else if key = "OPENAI_API_KEY" then "sk-dummy-openai-token"
          else "ghp-dummy-github-token"
        in
        fixture.dummy_token := dummy;
        (key, dummy)
      end
      else (key, value))
    env

let hook host methods path_prefixes =
  { Hook.cfg_host = host;
    Hook.cfg_matcher =
      { Hook.default_mitm_hook_match_config with
        Hook.cfg_methods = methods;
        Hook.cfg_path_prefixes = path_prefixes };
    Hook.cfg_actions = Hook.default_mitm_hook_actions_config }
let with_listener f =
  let listener = Unix.socket Unix.PF_INET Unix.SOCK_STREAM 0 in
  Unix.setsockopt listener Unix.SO_REUSEADDR true;
  Unix.bind listener
    (Unix.ADDR_INET (Unix.inet_addr_of_string "127.0.0.1", 0));
  Unix.listen listener 8;
  let port =
    match Unix.getsockname listener with
    | Unix.ADDR_INET (_, port) -> port
    | _ -> 0
  in
  let result = try f port listener with _ -> false in
  (try Unix.close listener with _ -> ());
  result

let policy_req ?method_ ?client host port =
  A.network_policy_request_new
    { A.args_protocol = A.Http;
      A.args_host = host;
      A.args_port = port;
      A.args_environment_id = None;
      A.args_client_addr = client;
      A.args_method = method_;
      A.args_command = None;
      A.args_exec_policy_hint = None }
let rfc3339_millis s =
  String.length s = 24
  && s.[4] = '-' && s.[7] = '-' && s.[10] = 'T' && s.[13] = ':'
  && s.[16] = ':' && s.[19] = '.' && s.[23] = 'Z'
  && String.for_all
       (fun c -> (c >= '0' && c <= '9') || String.contains "-T:.Z" c)
       s

let network_policy_checks =
  [ ( "policy_audit_observer_receives_domain_and_non_domain_decisions",
      with_fixture
        (make_fixture ~allow_upstream:false ())
        (fun fixture ->
          fixture.decider := Some (fun _ -> A.Allow);
          let request = policy_req "example.com" 80 in
          let domain = evaluate fixture request None in
          let capture =
            A.capture ~protocol:A.Http ~request_host:"example.com"
              ~request_port:80
              { A.cap_method = "GET";
                A.cap_uri_scheme = Some "http";
                A.cap_uri_authority = Some "example.com";
                A.cap_uri_path = "/";
                A.cap_uri_path_and_query = Some "/";
                A.cap_headers =
                  [ ("host", "example.com"); ("upgrade", "websocket") ];
                A.cap_body_frames = [];
                A.cap_has_live_lease = true;
                A.cap_acquire = `Acquired }
          in
          let transaction =
            match decider_of fixture with
            | None -> Error "no decider"
            | Some decider ->
                A.transaction_evaluate (audit_state fixture) ~timestamp
                  ~host_blocked:
                    (host_blocked_of fixture Rt.Require_allowlist)
                  ~host_blocked_approved:
                    (host_blocked_of fixture Rt.Approved)
                  ~decider ~request ~authority:("example.com", 80)
                  ~method_allowed:true ~allow_upstream_proxy:false
                  ~capture_outcome:
                    (match capture with
                     | Ok captured -> Ok captured.A.captured_transaction
                     | Error _ as e -> e)
          in
          (match (domain, transaction) with
           | Ok domain, Ok transaction ->
               domain.A.eval_decision = A.Allow
               && (match transaction.A.eval_decision with
                   | A.Deny { reason; _ } ->
                       reason = "request_not_reviewable"
                   | A.Allow -> false)
           | _ -> false)
          && List.map
               (fun event -> (event.A.scope, event.A.decision))
               !(fixture.audit_events)
             = [ ("domain", "allow"); ("non_domain", "deny") ]
          && (match !(fixture.audit_events) with
              | [ _; second ] -> second.A.reason = "request_not_reviewable"
              | _ -> false)) );
    ( "evaluate_host_policy_emits_domain_event_for_decider_allow_override",
      with_fixture (make_fixture ()) (fun fixture ->
          let calls = ref 0 in
          fixture.decider :=
            Some
              (fun _ ->
                incr calls;
                A.Allow);
          match evaluate fixture (policy_req "example.com" 80) None with
          | Error _ -> false
          | Ok eval ->
              let fields = eval.A.eval_audit_fields in
              eval.A.eval_decision = A.Allow && !calls = 1
              && field fields "target" = Some A.audit_target
              && contains_sub A.audit_target "codex_otel."
              && field fields "event.name"
                 = Some A.policy_decision_event_name
              && field fields "network.policy.scope" = Some "domain"
              && field fields "network.policy.decision" = Some "allow"
              && field fields "network.policy.source" = Some "decider"
              && field fields "network.policy.reason"
                 = Some A.reason_not_allowed
              && field fields "network.transport.protocol" = Some "http"
              && field fields "server.address" = Some "example.com"
              && field fields "server.port" = Some "80"
              && field fields "http.request.method" = Some A.default_method
              && field fields "client.address"
                 = Some A.default_client_address
              && field fields "network.policy.override" = Some "true"
              && (match field fields "event.timestamp" with
                  | Some ts -> rfc3339_millis ts
                  | None -> false)
              && field fields "event.name"
                 <> Some "codex.network_proxy.domain_policy_decision"
              && field fields "event.name"
                 <> Some "codex.network_proxy.block_decision") );
    ( "evaluate_host_policy_emits_execution_id_for_baseline_allow",
      with_fixture
        (make_fixture ~allowed:[ "example.com" ] ())
        (fun fixture ->
          match
            Rt.register_execution fixture.state "token-baseline-allow"
              "local" "execution-baseline-allow"
          with
          | Error _ -> false
          | Ok () -> (
              match
                Rt.for_execution_token fixture.state
                  "token-baseline-allow"
              with
              | None -> false
              | Some state ->
                  let fixture = { fixture with state } in
                  match
                    evaluate fixture (policy_req "example.com" 80) None
                  with
                  | Error _ -> false
                  | Ok eval ->
                      eval.A.eval_decision = A.Allow
                      && field eval.A.eval_audit_fields "execution.id"
                         = Some "execution-baseline-allow"
                      && field eval.A.eval_audit_fields "execution.id"
                         <> Some "token-baseline-allow")) );
    ( "evaluate_host_policy_emits_domain_event_for_baseline_deny",
      with_fixture
        (make_fixture ~allowed:[ "example.com" ]
           ~denied:[ "blocked.com" ] ())
        (fun fixture ->
          match
            Rt.register_execution fixture.state "token-baseline-deny"
              "local" "execution-baseline-deny"
          with
          | Error _ -> false
          | Ok () -> (
              match
                Rt.for_execution_token fixture.state "token-baseline-deny"
              with
              | None -> false
              | Some state ->
                  let fixture = { fixture with state } in
                  match
                    evaluate fixture
                      (policy_req ~method_:"GET"
                         ~client:"127.0.0.1:1234" "blocked.com" 80)
                      None
                  with
                  | Error _ -> false
                  | Ok eval ->
                      let fields = eval.A.eval_audit_fields in
                      eval.A.eval_decision
                      = A.Deny
                          { reason = A.reason_denied;
                            source = A.Baseline_policy;
                            decision = A.Decision_deny }
                      && field fields "network.policy.decision"
                         = Some "deny"
                      && field fields "network.policy.source"
                         = Some "baseline_policy"
                      && field fields "network.policy.reason"
                         = Some A.reason_denied
                      && field fields "network.policy.override"
                         = Some "false"
                      && field fields "http.request.method" = Some "GET"
                      && field fields "client.address"
                         = Some "127.0.0.1:1234"
                      && field fields "execution.id"
                         = Some "execution-baseline-deny"
                      && field fields "execution.id"
                         <> Some "token-baseline-deny")) );
    ( "evaluate_host_policy_emits_domain_event_for_decider_ask",
      with_fixture (make_fixture ()) (fun fixture ->
          fixture.decider :=
            Some (fun _ -> A.ask A.reason_not_allowed);
          match
            evaluate fixture
              (policy_req ~method_:"GET" "example.com" 80)
              None
          with
          | Error _ -> false
          | Ok eval ->
              let fields = eval.A.eval_audit_fields in
              eval.A.eval_decision
              = A.Deny
                  { reason = A.reason_not_allowed;
                    source = A.Decider_source;
                    decision = A.Decision_ask }
              && field fields "network.policy.decision" = Some "ask"
              && field fields "network.policy.source" = Some "decider"
              && field fields "network.policy.reason"
                 = Some A.reason_not_allowed
              && field fields "network.policy.override" = Some "false") );
    ( "evaluate_host_policy_emits_metadata_fields",
      with_fixture
        (make_fixture ~mode:Cfg.Full
           ~audit_metadata:
             { Rt.conversation_id = Some "conversation-1";
               Rt.app_version = Some "1.2.3";
               Rt.user_account_id = Some "acct-1";
               Rt.auth_mode = Some "Chatgpt";
               Rt.originator = Some "codex_cli_rs";
               Rt.user_email = Some "test@example.com";
               Rt.terminal_type = Some "iTerm.app/3.6.5";
               Rt.model = Some "gpt-5.3-codex";
               Rt.slug = Some "gpt-5.3-codex" }
           ())
        (fun fixture ->
          List.for_all
            (fun (thread_id, expected_conversation) ->
              fixture.process_metadata :=
                { A.thread_id;
                  A.tool_call_id = Some "call-1";
                  A.executor_identity =
                    Some
                      { A.identity_environment_id = "environment-1";
                        A.identity_registration_id = "registration-1" } };
              match
                evaluate fixture
                  (policy_req ~method_:"GET" "example.com" 80)
                  None
              with
              | Error _ -> false
              | Ok eval ->
                  let fields = eval.A.eval_audit_fields in
                  field fields "conversation.id"
                  = Some expected_conversation
                  && field fields "tool.call_id" = Some "call-1"
                  && field fields "executor.environment_id"
                     = Some "environment-1"
                  && field fields "executor.registration_id"
                     = Some "registration-1"
                  && field fields "app.version" = Some "1.2.3"
                  && field fields "auth_mode" = Some "Chatgpt"
                  && field fields "originator" = Some "codex_cli_rs"
                  && field fields "user.account_id" = Some "acct-1"
                  && field fields "user.email"
                     = Some "test@example.com"
                  && field fields "terminal.type" = Some "iTerm.app/3.6.5"
                  && field fields "model" = Some "gpt-5.3-codex"
                  && field fields "slug" = Some "gpt-5.3-codex")
            [ (None, "conversation-1");
              (Some "process-thread-1", "process-thread-1");
              (None, "conversation-1") ]) );
    ( "emit_block_decision_audit_event_emits_non_domain_event",
      with_fixture (make_fixture ()) (fun fixture ->
          let fields, _event =
            A.emit_block_decision_audit_event (audit_state fixture)
              ~timestamp
              { A.block_source = A.Mode_guard;
                A.block_reason = A.reason_method_not_allowed;
                A.block_protocol = A.Http;
                A.block_server_address = "unix-socket";
                A.block_server_port = 0;
                A.block_method = Some "POST";
                A.block_client_addr = None }
          in
          field fields "target" = Some A.audit_target
          && field fields "network.policy.scope" = Some "non_domain"
          && field fields "network.policy.decision" = Some "deny"
          && field fields "network.policy.source" = Some "mode_guard"
          && field fields "network.policy.reason"
             = Some A.reason_method_not_allowed
          && field fields "network.transport.protocol" = Some "http"
          && field fields "server.address" = Some "unix-socket"
          && field fields "server.port" = Some "0"
          && field fields "http.request.method" = Some "POST"
          && field fields "client.address"
             = Some A.default_client_address
          && field fields "network.policy.override" = Some "false"
          && field fields "event.name"
             <> Some "codex.network_proxy.block_decision") );
    ( "evaluate_host_policy_still_denies_not_allowed_local_without_decider_override",
      with_fixture
        (make_fixture ~allowed:[ "example.com" ]
           ~allow_local_binding:false ())
        (fun fixture ->
          match
            evaluate fixture
              (policy_req ~method_:"GET" "127.0.0.1" 80)
              None
          with
          | Error _ -> false
          | Ok eval ->
              eval.A.eval_decision
              = A.Deny
                  { reason = A.reason_not_allowed_local;
                    source = A.Baseline_policy;
                    decision = A.Decision_deny }) );
    ( "ask_uses_decider_source_and_ask_decision",
      A.ask A.reason_not_allowed
      = A.Deny
          { reason = A.reason_not_allowed;
            source = A.Decider_source;
            decision = A.Decision_ask } ) ]
let serve_direct fixture target resolved dial_policy =
  Cp.target_checked_serve (connect_ops fixture) ~on_macos:false
    ~on_windows:false
    { Cp.input_has_proxy_address = false;
      Cp.input_target = Ok (Some target);
      Cp.input_dial_policy = dial_policy;
      Cp.input_resolved_addrs = resolved }
let ip_target port =
  { Cp.target_host = Cp.Address "127.0.0.1"; Cp.target_port = port }
let connect_checks =
  [ ( "direct_connector_rejects_non_public_target_when_local_binding_disabled",
      with_listener (fun port _listener ->
          with_fixture (make_fixture ()) (fun fixture ->
              match
                serve_direct fixture (ip_target port)
                  [ ("127.0.0.1", port) ] None
              with
              | Cp.Serve_error err ->
                  err.Cp.io_kind = "PermissionDenied"
                  && contains_sub err.Cp.io_message
                       "network target rejected by policy"
                  && !(fixture.dial_count) = 0
              | _ -> false)) );
    ( "direct_connector_allows_non_public_target_when_local_binding_enabled",
      with_listener (fun port _listener ->
          with_fixture
            (make_fixture ~allow_local_binding:true ())
            (fun fixture ->
              match
                serve_direct fixture (ip_target port)
                  [ ("127.0.0.1", port) ] None
              with
              | Cp.Serve_connected _ -> !(fixture.dial_count) = 1
              | _ -> false)) );
    ( "direct_connector_allows_explicitly_allowlisted_non_public_target",
      with_listener (fun port _listener ->
          with_fixture
            (make_fixture ~allowed:[ "127.0.0.1" ] ())
            (fun fixture ->
              let allowed =
                match
                  serve_direct fixture (ip_target port)
                    [ ("127.0.0.1", port) ] None
                with
                | Cp.Serve_connected _ -> true
                | _ -> false
              in
              allowed
              && Rt.add_denied_domain
                   ~validate:(fun _ _ -> Ok ())
                   ~build:fixture.build fixture.state "127.0.0.1"
                 = Ok ()
              && (match
                    serve_direct fixture (ip_target port)
                      [ ("127.0.0.1", port) ] None
                  with
                  | Cp.Serve_error _ -> true
                  | _ -> false))) );
    ( "direct_connector_allows_explicitly_allowlisted_localhost_target",
      with_listener (fun port _listener ->
          with_fixture
            (make_fixture ~allowed:[ "localhost" ] ())
            (fun fixture ->
              match
                serve_direct fixture
                  { Cp.target_host = Cp.Name "localhost";
                    Cp.target_port = port }
                  [ ("127.0.0.1", port) ] None
              with
              | Cp.Serve_connected _ -> !(fixture.dial_count) = 1
              | _ -> false)) );
    ( "policy_refresh_cannot_grant_a_missing_dial_approval",
      with_listener (fun port _listener ->
          with_fixture
            (make_fixture ~allowed:[ "localhost" ]
               ~review:[ "127.0.0.1"; "::1" ]
               ~allow_local_binding:true ())
            (fun fixture ->
              let target =
                { Cp.target_host = Cp.Name "localhost";
                  Cp.target_port = port }
              in
              let admit decider =
                fixture.decider := decider;
                let request =
                  A.network_policy_request_new
                    { A.args_protocol = A.Socks5_tcp;
                      A.args_host = "localhost";
                      A.args_port = port;
                      A.args_environment_id = None;
                      A.args_client_addr = None;
                      A.args_method = None;
                      A.args_command = None;
                      A.args_exec_policy_hint = None }
                in
                match
                  evaluate fixture request (Some ("LOCALHOST.", port))
                with
                | Ok eval when eval.A.eval_decision = A.Allow ->
                    !(fixture.last_dial)
                | _ -> None
              in
              let addresses_blocked authorization =
                let attempts = ref 0 in
                let connector =
                  { Cp.stream_authorization = authorization;
                    Cp.stream_attempts = attempts;
                    Cp.stream_target = target }
                in
                List.for_all
                  (fun ip ->
                    match
                      Cp.stream_connect (connect_ops fixture) connector
                        (ip, port)
                    with
                    | Error err -> err.Cp.io_kind = "PermissionDenied"
                    | Ok _ -> false)
                  [ "127.0.0.1"; "::ffff:127.0.0.1";
                    "64:ff9b::127.0.0.1" ]
              in
              let original = admit None in
              let original_blocked =
                addresses_blocked Rt.Require_allowlist
              in
              (* Refresh: localhost joins the review set. *)
              let refreshed_config =
                { Rt.default_runtime_config with
                  Rt.cfg_enabled = true;
                  Rt.cfg_domains =
                    Some (entries Cfg.Allow_domain [ "localhost" ]);
                  Rt.cfg_review_domains =
                    [ "127.0.0.1"; "::1"; "localhost" ];
                  Rt.cfg_allow_local_binding = Some true }
              in
              let refreshed =
                match
                  fixture.build refreshed_config Rt.default_constraints
                    "linux"
                with
                | Ok policy ->
                    Rt.replace_config_state fixture.state policy = Ok ()
                | Error _ -> false
              in
              let approved = admit (Some (fun _ -> A.Allow)) in
              let other_port =
                { target with Cp.target_port = port lxor 1 }
              in
              let literal = ip_target port in
              let socks_name =
                { Cp.target_host = Cp.Name "127.0.0.1";
                  Cp.target_port = port }
              in
              let socks_policy =
                Cp.dial_policy_new socks_name Rt.Approved
                  { Cp.request_protocol = A.Socks5_tcp;
                    Cp.request_client_addr = None;
                    Cp.request_method = None }
              in
              original_blocked && refreshed
              && Cp.dial_policy_for_target approved other_port = None
              && Cp.dial_policy_for_target approved literal = None
              && Cp.dial_policy_authorization (Some socks_policy) literal
                 = Rt.Approved
              && (match
                    serve_direct fixture target [ ("127.0.0.1", port) ]
                      original
                  with
                  | Cp.Serve_error _ | Cp.Serve_resolved_targets_denied ->
                      true
                  | Cp.Serve_connected _ -> false)
              && (match
                    serve_direct fixture target [ ("127.0.0.1", port) ]
                      approved
                  with
                  | Cp.Serve_connected _ -> true
                  | _ -> false)
              && Rt.add_denied_domain
                   ~validate:(fun _ _ -> Ok ())
                   ~build:fixture.build fixture.state "127.0.0.1"
                 = Ok ()
              && addresses_blocked Rt.Approved)) );
    ( "direct_connector_rejects_non_public_addresses_for_allowlisted_hostname",
      with_fixture
        (make_fixture ~allowed:[ "example.com" ] ())
        (fun fixture ->
          let attempts = ref 0 in
          let connector =
            { Cp.stream_authorization = Rt.Require_allowlist;
              Cp.stream_attempts = attempts;
              Cp.stream_target =
                { Cp.target_host = Cp.Name "example.com";
                  Cp.target_port = 443 } }
          in
          List.for_all
            (fun ip ->
              match
                Cp.stream_connect (connect_ops fixture) connector
                  (ip, 443)
              with
              | Error err -> err.Cp.io_kind = "PermissionDenied"
              | Ok _ -> false)
            [ "127.0.0.1"; "64:ff9b:1::192.0.2.1";
              "64:ff9b::192.0.2.1" ]
          && !attempts = Cp.blocked
          && !(fixture.dial_count) = 0) ) ]
let connect_req host port =
  http_request ~method_:"CONNECT" ~scheme:"https"
    ~headers:[ ("host", Printf.sprintf "%s:%d" host port) ]
    (authority ~explicit:port host port)
let http_checks =
  [ ( "http_connect_accept_blocks_in_limited_mode",
      with_fixture
        (make_fixture ~allowed:[ "example.com" ] ())
        (fun fixture ->
          Rt.set_network_mode ~validate:(fun _ _ -> Ok ()) fixture.state
            Cfg.Limited
          = Ok ()
          &&
          match
            connect_accept fixture [] false None
              (connect_req "example.com" 443)
          with
          | Error response ->
              response.H.status = 403
              && x_proxy_error response = Some "blocked-by-mitm-required"
          | Ok _ -> false) );
    ( "all_resolved_addresses_blocked_reports_a_policy_denial",
      with_fixture
        (make_fixture ~allowed:[ "localhost" ]
           ~denied:[ "127.0.0.1"; "::1" ] ~allow_local_binding:true
           ~allow_upstream:false ())
        (fun fixture ->
          fixture.serve_resolved :=
            [ ("127.0.0.1", 8080); ("::1", 8080) ];
          let response =
            plain_proxy fixture [] false None
              (http_request ~scheme:"http" ~path:"/"
                 ~headers:[ ("host", "localhost:8080") ]
                 (authority ~explicit:8080 "localhost" 8080))
          in
          let blocked = drain_blocked fixture in
          response.H.status = 403
          && List.map
               (fun event ->
                 (event.A.decision, event.A.host, event.A.port))
               !(fixture.audit_events)
             = [ ("allow", "localhost", 8080);
                 ("deny", "localhost", 8080) ]
          && List.length blocked = 1
          && (List.hd blocked).Rt.blocked_host = "localhost"
          && !(fixture.dial_count) = 0) );
    ( "http_connect_accept_allows_allowlisted_host_in_full_mode",
      with_fixture
        (make_fixture ~allowed:[ "example.com" ]
           ~allow_local_binding:true ())
        (fun fixture ->
          match
            connect_accept fixture [] false None
              (connect_req "example.com" 443)
          with
          | Ok (response, _request) -> response.H.status = 200
          | Error _ -> false) );
    ( "http_connect_accept_passes_environment_id_to_decider",
      with_fixture (make_fixture ()) (fun fixture ->
          let seen = ref None in
          fixture.decider :=
            Some
              (fun request ->
                seen := request.A.environment_id;
                A.Allow);
          match
            connect_accept fixture [] false (Some "remote")
              (connect_req "example.com" 443)
          with
          | Ok (response, _request) ->
              response.H.status = 200 && !seen = Some "remote"
          | Error _ -> false) );
    ( "http_connect_accept_defers_brokered_host_mitm_until_protocol_detection",
      with_fixture
        (make_fixture ~allowed:[ "github.com" ] ~mitm:true
           ~credential_broker:true ~binding:Broker.github_cloud_binding
           ())
        (fun fixture ->
          let env =
            virtualize fixture [ ("GH_TOKEN", "ghp-real") ]
          in
          List.assoc_opt "GH_TOKEN" env <> Some "ghp-real"
          &&
          match
            connect_accept fixture [] false None
              (connect_req "github.com" 22)
          with
          | Ok (response, request) ->
              response.H.status = 200
              && request.H.ext_connect_mitm_mode
                 = Some
                     (H.Connect_detect_protocol
                        { H.proto_tls = true; H.proto_http = false })
          | Error _ -> false) );
    ( "plaintext_credential_injection_requires_explicit_opt_in",
      List.for_all
        (fun enabled ->
          with_fixture
            (make_fixture ~mitm:true ~credential_broker:true
               ~plaintext:enabled ~binding:Broker.github_cloud_binding
               ())
            (fun fixture ->
              let env =
                virtualize fixture
                  [ ("GH_TOKEN", "ghp-real-token-value") ]
              in
              let dummy = List.assoc "GH_TOKEN" env in
              let request =
                http_request ~scheme:"http" ~path:"/"
                  ~headers:
                    [ ("authorization", "Bearer " ^ dummy) ]
                  (authority ~default_port:true "api.github.com" 80)
              in
              match
                H.forward_request_credential_destinations
                  (state_ops fixture [] false)
                  (authority ~default_port:true "api.github.com" 80)
                  request
              with
              | Error _ -> false
              | Ok destinations ->
                  let headers = ref request.H.request_headers in
                  List.iter
                    (fun destination ->
                      Rt.inject_request_credentials fixture.state
                        destination headers)
                    destinations;
                  let expected =
                    if enabled then "ghp-real-token-value" else dummy
                  in
                  H.headers_get !headers "authorization"
                  = Some ("Bearer " ^ expected)))
        [ false; true ] );
    ( "configured_forward_requests_match_destination_scheme_and_port",
      List.for_all
        (fun (host, port, prefix) ->
          List.for_all
            (fun scope ->
              let provider_url =
                Printf.sprintf "%s%s:%d%s" prefix host port scope
              in
              match Broker.parse_credential_destination provider_url with
              | Error _ -> false
              | Ok destination ->
                  with_fixture
                    (make_fixture ~mitm:true ~credential_broker:true
                       ~plaintext:true
                       ~binding:(Broker.Configured_hosts [ destination ])
                       ())
                    (fun fixture ->
                      let env =
                        virtualize fixture
                          [ ("PROVIDER_TOKEN", "provider_real_token");
                            ("PROVIDER_URL", provider_url) ]
                      in
                      let dummy = List.assoc "PROVIDER_TOKEN" env in
                      let requirement =
                        Rt.host_mitm_requirement fixture.state host port
                      in
                      let expected_requirement =
                        Rt.Mitm_credential
                          { Rt.proto_tls = prefix <> "";
                            Rt.proto_http = prefix = "" }
                      in
                      dummy <> "provider_real_token"
                      && requirement = Ok expected_requirement
                      && Rt.host_mitm_requirement fixture.state host
                           (port + 1)
                         = Ok Rt.Mitm_none
                      && Rt.host_mitm_requirement
                           (Rt.for_environment_id fixture.state
                              (Some "other"))
                           host port
                         = Ok Rt.Mitm_none
                      && List.for_all
                           (fun (scheme, uri_port, path, method_, inject) ->
                             let auth =
                               authority ~explicit:uri_port host uri_port
                             in
                             let request =
                               http_request ~method_ ~scheme ~path
                                 ~headers:
                                   [ ( "host",
                                       Printf.sprintf "%s:%d" host
                                         uri_port );
                                     ( "authorization",
                                       "Bearer " ^ dummy ) ]
                                 auth
                             in
                             match
                               H.forward_request_credential_destinations
                                 (state_ops fixture [] false) auth request
                             with
                             | Error _ -> false
                             | Ok destinations ->
                                 let headers =
                                   ref request.H.request_headers
                                 in
                                 List.iter
                                   (fun destination ->
                                     Rt.inject_request_credentials
                                       fixture.state destination headers)
                                   destinations;
                                 let expected =
                                   if inject then "provider_real_token"
                                   else dummy
                                 in
                                 H.headers_get !headers "authorization"
                                 = Some ("Bearer " ^ expected))
                           [ ("http", port, "/v1/models", "GET",
                              prefix = "");
                             ("http", port + 1, "/v1/models", "GET",
                              false);
                             ("https", port + 1, "/v1/models", "GET",
                              false);
                             ("https", port, "/v1/models", "GET",
                              prefix <> "");
                             ("http", port, "/v1/models", "GET",
                              prefix = "");
                             ("https", port, "/other", "GET",
                              prefix <> "" && scope = "/");
                             ("http", port, "*", "OPTIONS",
                              prefix = "" && scope = "/") ]))
            [ "/v1"; "/" ])
        [ ("localhost", 8080, ""); ("127.0.0.1", 8081, "");
          ("api.provider.example", 443, "https://");
          ("api.provider.example", 8443, "https://") ] );
    ( "http_plain_proxy_blocks_brokered_provider_alias_before_credential_injection",
      let hooks = [ hook "api.github.com" [ "POST" ] [ "/repos/openai/" ] ] in
      with_fixture
        (make_fixture ~allowed:[ "api.github.com"; "github.com" ]
           ~allow_local_binding:true ~mitm:true
           ~credential_broker:true ~plaintext:true ~hooks
           ~binding:Broker.github_cloud_binding ())
        (fun fixture ->
          let env = virtualize fixture [ ("GH_TOKEN", "ghp-real") ] in
          let dummy = List.assoc "GH_TOKEN" env in
          let responses =
            List.map
              (fun scheme ->
                plain_proxy fixture hooks false None
                  (http_request ~scheme
                     ~path:"/repos/openai/codex/issues"
                     ~headers:
                       [ ("host", "github.com");
                         ("authorization", "Bearer " ^ dummy) ]
                     (authority ~default_port:true "github.com"
                        (if scheme = "https" then 443 else 80))))
              [ "http"; "https" ]
          in
          let blocked = drain_blocked fixture in
          List.for_all
            (fun response ->
              response.H.status = 403
              && x_proxy_error response = Some "blocked-by-mitm-hook")
            responses
          && List.length blocked = 2
          && List.for_all
               (fun entry ->
                 entry.Rt.blocked_host = "github.com"
                 && entry.Rt.blocked_reason = A.reason_mitm_hook_denied
                 && entry.Rt.blocked_protocol = "http"
                 && entry.Rt.blocked_source = Some "mode_guard")
               blocked
          && (List.nth blocked 0).Rt.blocked_port = Some 80
          && (List.nth blocked 1).Rt.blocked_port = Some 443) );
    ( "http_connect_accept_blocks_hooked_host_in_full_mode_without_mitm_state",
      let hooks =
        [ hook "hook.example.invalid" [ "POST" ] [ "/repos/openai/" ] ]
      in
      with_fixture
        (make_fixture ~allowed:[ "hook.example.invalid" ]
           ~allow_local_binding:true ~mitm:true ~hooks ())
        (fun fixture ->
          match
            connect_accept fixture hooks false None
              (connect_req "hook.example.invalid" 8443)
          with
          | Error response ->
              response.H.status = 403
              && x_proxy_error response = Some "blocked-by-mitm-required"
          | Ok _ -> false) );
    ( "brokered_connect_forwards_server_first_opaque_protocol_without_mitm",
      with_listener (fun port listener ->
          let banner = "SSH-2.0-server\r\n" in
          let server =
            Thread.create
              (fun () ->
                try
                  let stream, _ = Unix.accept listener in
                  let _ =
                    Unix.write_substring stream banner 0
                      (String.length banner)
                  in
                  Unix.close stream
                with _ -> ())
              ()
          in
          let result =
            with_fixture
              (make_fixture ~allowed:[ "127.0.0.1" ]
                 ~allow_local_binding:true ~mitm:true
                 ~mitm_present:true ~credential_broker:true
                 ~binding:(Broker.Exact_host "127.0.0.1") ())
              (fun fixture ->
                let _env =
                  virtualize fixture
                    [ ("GH_HOST", "127.0.0.1");
                      ("GH_ENTERPRISE_TOKEN", "ghp-enterprise-real") ]
                in
                match
                  connect_accept fixture [] false None
                    (connect_req "127.0.0.1" port)
                with
                | Error _ -> false
                | Ok (response, request) ->
                    let received = ref "" in
                    let tunnel_ops =
                      { H.tunnel_log = (fun _ _ -> ());
                        H.forward_connect_tunnel =
                          (fun _request ->
                            try
                              let sock =
                                Unix.socket Unix.PF_INET
                                  Unix.SOCK_STREAM 0
                              in
                              Unix.connect sock
                                (Unix.ADDR_INET
                                   ( Unix.inet_addr_of_string
                                       "127.0.0.1",
                                     port ));
                              let buf = Bytes.create 64 in
                              let n = Unix.read sock buf 0 64 in
                              received := Bytes.sub_string buf 0 n;
                              Unix.close sock;
                              Ok ()
                            with Unix.Unix_error (err, _, _) ->
                              Error (Unix.error_message err));
                        H.mitm_connect_tunnel = (fun _ -> Error "mitm");
                        H.peek_protocol =
                          (fun _request protocols ->
                            match
                              A.peek_protocol
                                ~protocols:
                                  { A.brokered_tls =
                                      protocols.H.proto_tls;
                                    A.brokered_http =
                                      protocols.H.proto_http }
                                ~first_read:A.First_read_timeout
                                ~next_read:(fun _ -> Ok "")
                                ~probe_timed_out:true
                            with
                            | Ok (A.Tunnel_opaque, _) ->
                                Ok H.Tunnel_opaque
                            | Ok (A.Tunnel_tls, _) -> Ok H.Tunnel_tls
                            | Ok (A.Tunnel_http, _) -> Ok H.Tunnel_http
                            | Error _ as e -> e);
                        H.mitm_stream_http = (fun _ -> Error "http") }
                    in
                    response.H.status = 200
                    && H.http_connect_proxy tunnel_ops request = Ok ()
                    && !received = banner)
          in
          Thread.join server;
          result) );
    ( "inbound_connect_attributes_the_selected_upstream",
      with_listener (fun port listener ->
          let captured_head = ref "" in
          let server =
            Thread.create
              (fun () ->
                try
                  let stream, _ = Unix.accept listener in
                  let buf = Bytes.create 1024 in
                  let n = Unix.read stream buf 0 1024 in
                  captured_head := Bytes.sub_string buf 0 n;
                  let reply =
                    "HTTP/1.1 200 Connection Established\r\n\r\n\
                     tunnel ready"
                  in
                  let _ =
                    Unix.write_substring stream reply 0
                      (String.length reply)
                  in
                  Unix.close stream
                with _ -> ())
              ()
          in
          let upstream = Printf.sprintf "http://127.0.0.1:%d" port in
          let env =
            [ ("HTTPS_PROXY", upstream);
              ("CODEX_TOOL_CALL_ATTRIBUTION_PROXY", upstream) ]
          in
          let result =
            with_fixture
              (make_fixture ~allowed:[ "same.example" ]
                 ~allow_local_binding:true ())
              (fun fixture ->
                let request =
                  http_request ~method_:"CONNECT" ~scheme:"https"
                    ~headers:
                      [ ("host", "same.example:443");
                        (Up.tool_call_header, "guest-value") ]
                    (authority ~explicit:443 "same.example" 443)
                in
                match connect_accept fixture [] false None request with
                | Error _ -> false
                | Ok (response, request) ->
                    let tunnel_bytes = ref "" in
                    let forward_ops =
                      { H.forward_log = (fun _ _ -> ());
                        H.allow_upstream_proxy = (fun () -> Ok true);
                        H.proxy_for_connect =
                          (fun target ->
                            let proxy, call_id, _warnings =
                              Up.proxy_for_connect ~env
                                ~proxy_private_ips_via_upstream:false
                                ~tool_call_id:(Some "controller-call")
                                { Up.host = target.H.authority_host;
                                  Up.port = target.H.authority_port }
                            in
                            ( Option.map Up.proxy_address_to_string
                                proxy,
                              call_id ));
                        H.dial =
                          (fun target _proxy call_id ->
                            try
                              let connector =
                                Up.upstream_proxy_connector call_id
                              in
                              let head =
                                Printf.sprintf
                                  "CONNECT %s:%d HTTP/1.1\r\nHost: \
                                   %s:%d\r\n%s\r\n"
                                  target.H.authority_host
                                  target.H.authority_port
                                  target.H.authority_host
                                  target.H.authority_port
                                  (match connector.Up.custom_header with
                                   | Some (name, value) ->
                                       Printf.sprintf "%s: %s\r\n"
                                         name value
                                   | None -> "")
                              in
                              let sock =
                                Unix.socket Unix.PF_INET
                                  Unix.SOCK_STREAM 0
                              in
                              Unix.connect sock
                                (Unix.ADDR_INET
                                   ( Unix.inet_addr_of_string
                                       "127.0.0.1",
                                     port ));
                              let _ =
                                Unix.write_substring sock head 0
                                  (String.length head)
                              in
                              let buf = Bytes.create 1024 in
                              let n = Unix.read sock buf 0 1024 in
                              tunnel_bytes := Bytes.sub_string buf 0 n;
                              Unix.close sock;
                              Ok ()
                            with Unix.Unix_error (err, _, _) ->
                              Error (Unix.error_message err));
                        H.forward_stream = (fun _ -> Ok ());
                        H.elapsed_ms = (fun () -> 0) }
                    in
                    response.H.status = 200
                    && H.forward_connect_tunnel forward_ops request
                       = Ok ()
                    && contains_sub !tunnel_bytes "tunnel ready")
          in
          Thread.join server;
          let ids =
            String.split_on_char '\n' !captured_head
            |> List.filter_map (fun line ->
                   match String.index_opt line ':' with
                   | Some i
                     when String.lowercase_ascii
                            (String.trim (String.sub line 0 i))
                          = Up.tool_call_header ->
                       Some
                         (String.trim
                            (String.sub line (i + 1)
                               (String.length line - i - 1)))
                   | _ -> None)
          in
          result
          && contains_sub !captured_head
               "CONNECT same.example:443 HTTP/1.1"
          && ids = [ "controller-call" ]) );
    ( "http_proxy_blocks_absolute_form_https_for_hooked_host",
      let hooks = [ hook "127.0.0.1" [ "GET" ] [ "/repos/openai/ALLOWED" ] ] in
      with_listener (fun port _listener ->
          with_fixture
            (make_fixture ~allowed:[ "127.0.0.1" ]
               ~allow_local_binding:true ~mitm:true ~hooks ())
            (fun fixture ->
              fixture.serve_resolved := [ ("127.0.0.1", port) ];
              let response =
                plain_proxy fixture hooks false None
                  (http_request ~scheme:"https"
                     ~path:"/repos/openai/UNAUTHORIZED"
                     ~headers:
                       [ ( "host",
                           Printf.sprintf "127.0.0.1:%d" port );
                         ("connection", "close") ]
                     (authority ~explicit:port "127.0.0.1" port))
              in
              let blocked = drain_blocked fixture in
              response.H.status = 403
              && x_proxy_error response = Some "blocked-by-mitm-required"
              && !(fixture.serve_count) = 0
              && !(fixture.dial_count) = 0
              && List.length blocked = 1
              && (List.hd blocked).Rt.blocked_reason
                 = A.reason_mitm_required)) );
    ( "http_plain_proxy_blocks_unix_socket_when_method_not_allowed",
      with_fixture (make_fixture ~mode:Cfg.Limited ()) (fun fixture ->
          let response =
            plain_proxy fixture [] false None
              (http_request ~method_:"POST" ~scheme:"http" ~path:"/"
                 ~headers:[ ("x-unix-socket", "/tmp/test.sock") ]
                 (authority ~default_port:true "example.com" 80))
          in
          response.H.status = 403
          && x_proxy_error response = Some "blocked-by-method-policy") );
    ( "http_plain_proxy_rejects_unix_socket_when_not_allowlisted",
      let request () =
        http_request ~scheme:"http" ~path:"/"
          ~headers:[ ("x-unix-socket", "/tmp/test.sock") ]
          (authority ~default_port:true "example.com" 80)
      in
      with_fixture (make_fixture ()) (fun fixture ->
          let response = plain_proxy fixture [] false None (request ()) in
          response.H.status = 501)
      && with_fixture
           (make_fixture ~on_macos:true ())
           (fun fixture ->
             let response =
               plain_proxy fixture [] true None (request ())
             in
             response.H.status = 403
             && x_proxy_error response = Some "blocked-by-allowlist") );
    ( "http_plain_proxy_attempts_allowed_unix_socket_proxy",
      with_fixture
        (make_fixture ~on_macos:true
           ~unix_sockets:[ "/tmp/test.sock" ] ())
        (fun fixture ->
          let response =
            plain_proxy fixture [] true None
              (http_request ~scheme:"http" ~path:"/"
                 ~headers:[ ("x-unix-socket", "/tmp/test.sock") ]
                 (authority ~default_port:true "example.com" 80))
          in
          response.H.status = 502) );
    ( "http_connect_accept_denies_denylisted_host",
      with_fixture
        (make_fixture ~allowed:[ "**.openai.com" ]
           ~denied:[ "api.openai.com" ] ())
        (fun fixture ->
          match
            connect_accept fixture [] false None
              (connect_req "api.openai.com" 443)
          with
          | Error response ->
              response.H.status = 403
              && x_proxy_error response = Some "blocked-by-denylist"
          | Ok _ -> false) );
    ( "private_ip_upstream_routing_preserves_destination_policy",
      List.for_all
        (fun (allowlisted, denied, expected_error) ->
          with_fixture
            (make_fixture
               ~allowed:
                 (if allowlisted then [ "100.68.58.50" ] else [])
               ~denied:(if denied then [ "100.68.58.50" ] else [])
               ~allow_local_binding:true ())
            (fun fixture ->
              Rt.set_proxy_private_ips_via_upstream fixture.state true;
              let auth = authority ~explicit:80 "100.68.58.50" 80 in
              let get_response =
                plain_proxy fixture [] false None
                  (http_request ~scheme:"http" ~path:"/api/items"
                     ~headers:[ ("host", "100.68.58.50:80") ] auth)
              in
              let connect_response =
                match
                  connect_accept fixture [] false None
                    (http_request ~method_:"CONNECT" ~scheme:"http"
                       ~path:"/api/items"
                       ~headers:[ ("host", "100.68.58.50:80") ] auth)
                with
                | Error response -> response
                | Ok (response, _) -> response
              in
              List.for_all
                (fun response ->
                  response.H.status = 403
                  && x_proxy_error response = Some expected_error)
                [ get_response; connect_response ]))
        [ (true, true, "blocked-by-denylist");
          (false, false, "blocked-by-allowlist") ] );
    ( "http_plain_proxy_rejects_absolute_uri_host_header_mismatch",
      with_fixture (make_fixture ()) (fun fixture ->
          let response =
            plain_proxy fixture [] false None
              (http_request ~scheme:"http"
                 ~path:"/openai/codex/main/README.md"
                 ~headers:[ ("host", "api.github.com") ]
                 (authority ~default_port:true
                    "raw.githubusercontent.com" 80))
          in
          response.H.status = 400) );
    ( "validate_absolute_form_host_header_allows_matching_default_port",
      let auth = authority ~default_port:true "example.com" 80 in
      H.validate_absolute_form_host_header
        (http_request ~scheme:"http" ~path:"/"
           ~headers:[ ("host", "example.com") ] auth)
        auth
      = Ok () );
    ( "validate_absolute_form_host_header_rejects_mismatched_host",
      let auth =
        authority ~default_port:true "raw.githubusercontent.com" 80
      in
      H.validate_absolute_form_host_header
        (http_request ~scheme:"http" ~path:"/"
           ~headers:[ ("host", "api.github.com") ] auth)
        auth
      = Error "Host header does not match request target" );
    ( "validate_absolute_form_host_header_rejects_missing_non_default_port",
      let auth = authority ~explicit:8080 "example.com" 8080 in
      H.validate_absolute_form_host_header
        (http_request ~scheme:"http" ~path:"/"
           ~headers:[ ("host", "example.com") ] auth)
        auth
      = Error "Host header does not match request target" );
    ( "remove_hop_by_hop_request_headers_keeps_forwarding_headers",
      let headers =
        H.remove_hop_by_hop_request_headers
          [ ("connection", "x-hop, keep-alive"); ("x-hop", "1");
            ("proxy-authorization", "Basic abc");
            ("x-forwarded-for", "127.0.0.1");
            ("host", "example.com") ]
      in
      H.headers_get headers "connection" = None
      && H.headers_get headers "x-hop" = None
      && H.headers_get headers "proxy-authorization" = None
      && H.headers_get headers "x-forwarded-for" = Some "127.0.0.1"
      && H.headers_get headers "host" = Some "example.com" ) ]
let socks_ops fixture hooks on_macos =
  { S.default_socks_ops with
    S.state = state_ops fixture hooks on_macos;
    S.evaluate_for_dial =
      (fun request ->
        evaluate_for_h fixture request
          (authority request.H.policy_host request.H.policy_port));
    S.evaluate_host =
      (fun request ->
        evaluate_for_h fixture request
          (authority request.H.policy_host request.H.policy_port)) }
let socks_tcp fixture hooks host port =
  S.handle_socks5_tcp (socks_ops fixture hooks false)
    ~policy_decider:false ~environment_id:None
    (S.make_tcp_request (authority ~explicit:port host port))
let audit_field fixture name =
  match !(fixture.audit_fields) with
  | fields :: _ -> field fields name
  | [] -> None

let socks_audit_ok fixture ~source ~reason ~protocol ~host ~port =
  audit_field fixture "network.policy.scope" = Some "non_domain"
  && audit_field fixture "network.policy.decision" = Some "deny"
  && audit_field fixture "network.policy.source" = Some source
  && audit_field fixture "network.policy.reason" = Some reason
  && audit_field fixture "network.transport.protocol" = Some protocol
  && audit_field fixture "server.address" = Some host
  && audit_field fixture "server.port" = Some (string_of_int port)
  && audit_field fixture "http.request.method" = Some "none"
  && audit_field fixture "client.address" = Some "unknown"

let socks_checks =
  [ ( "handle_socks5_tcp_emits_block_decision_for_proxy_disabled",
      with_fixture
        (make_fixture ~enabled:false ~mode:Cfg.Full ())
        (fun fixture ->
          match socks_tcp fixture [] "example.com" 443 with
          | Error _ ->
              socks_audit_ok fixture ~source:"proxy_state"
                ~reason:A.reason_proxy_disabled ~protocol:"socks5_tcp"
                ~host:"example.com" ~port:443
          | Ok _ -> false) );
    ( "handle_socks5_tcp_uses_mitm_in_limited_mode",
      with_fixture
        (make_fixture ~enabled:true ~mode:Cfg.Limited ~mitm:true
           ~mitm_present:true ~allowed:[ "example.com" ]
           ~allow_local_binding:true ())
        (fun fixture ->
          match socks_tcp fixture [] "example.com" 443 with
          | Ok established -> (
              match established.S.established_conn with
              | H.Socks_mitm _ -> true
              | _ -> false)
          | Error _ -> false) );
    ( "handle_socks5_tcp_blocks_non_https_in_limited_mode",
      with_fixture
        (make_fixture ~enabled:true ~mode:Cfg.Limited
           ~allowed:[ "example.com" ] ())
        (fun fixture ->
          match socks_tcp fixture [] "example.com" 80 with
          | Error _ ->
              socks_audit_ok fixture ~source:"mode_guard"
                ~reason:A.reason_method_not_allowed
                ~protocol:"socks5_tcp" ~host:"example.com" ~port:80
          | Ok _ -> false) );
    ( "handle_socks5_tcp_detects_tls_for_brokered_nonstandard_port_in_full_mode",
      with_fixture
        (make_fixture ~enabled:true ~mode:Cfg.Full ~mitm:true
           ~mitm_present:true ~credential_broker:true
           ~allowed:[ "api.openai.com" ] ~allow_local_binding:true
           ~binding:(Broker.Exact_host Broker.openai_api_host) ())
        (fun fixture ->
          let _env =
            virtualize fixture [ ("OPENAI_API_KEY", "sk-real") ]
          in
          match socks_tcp fixture [] "api.openai.com" 8443 with
          | Ok established -> (
              match established.S.established_conn with
              | H.Socks_detect_protocol _ -> true
              | _ -> false)
          | Error _ -> false) );
    ( "handle_socks5_tcp_blocks_limited_mode_without_mitm_state",
      with_fixture
        (make_fixture ~enabled:true ~mode:Cfg.Limited
           ~allowed:[ "example.com" ] ~allow_local_binding:true ())
        (fun fixture ->
          match socks_tcp fixture [] "example.com" 443 with
          | Error err -> contains_sub err.S.io_message "MITM required"
          | Ok _ -> false) );
    ( "handle_socks5_tcp_uses_mitm_for_hooked_host_in_full_mode",
      let hooks = [ hook "api.github.com" [ "POST" ] [ "/repos/openai/" ] ] in
      with_fixture
        (make_fixture ~enabled:true ~mode:Cfg.Full ~mitm:true
           ~mitm_present:true ~hooks ~allowed:[ "api.github.com" ]
           ~allow_local_binding:true ())
        (fun fixture ->
          match socks_tcp fixture hooks "api.github.com" 443 with
          | Ok established -> (
              match established.S.established_conn with
              | H.Socks_mitm _ -> true
              | _ -> false)
          | Error _ -> false) );
    ( "handle_socks5_tcp_blocks_hooked_non_https_host_in_full_mode",
      let hooks = [ hook "api.github.com" [ "POST" ] [ "/repos/openai/" ] ] in
      with_fixture
        (make_fixture ~enabled:true ~mode:Cfg.Full ~mitm:true
           ~mitm_present:true ~hooks ~allowed:[ "api.github.com" ]
           ~allow_local_binding:true ())
        (fun fixture ->
          match socks_tcp fixture hooks "api.github.com" 80 with
          | Error err -> contains_sub err.S.io_message "MITM required"
          | Ok _ -> false) );
    ( "inspect_socks5_udp_emits_block_decision_for_mode_guard_deny",
      with_fixture
        (make_fixture ~enabled:true ~mode:Cfg.Limited ())
        (fun fixture ->
          match
            S.inspect_socks5_udp (socks_ops fixture [] false)
              ~policy_decider:false ~environment_id:None
              { S.relay_server_host = "93.184.216.34";
                S.relay_server_port = 53;
                S.relay_payload = "";
                S.relay_client_addr = None;
                S.relay_extensions = [] }
          with
          | Error _ ->
              socks_audit_ok fixture ~source:"mode_guard"
                ~reason:A.reason_method_not_allowed
                ~protocol:"socks5_udp" ~host:"93.184.216.34" ~port:53
          | Ok _ -> false) ) ]
let checks =
  network_policy_checks @ connect_checks @ http_checks @ socks_checks
