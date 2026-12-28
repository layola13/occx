(* Completeness deepening round 20 (sandbox): network-proxy
   launch spec bodies (2026-12-25).

   Census at f11ebb90 vs upstream 52baeae: remaining plan-only 0
   (round 4); every network-proxy/src and sandboxing/src function
   name is present in this track, but the launch-side spec that
   turns config + managed requirements into a started proxy --
   core/src/config/network_proxy_spec.rs (698 lines) -- had 10
   bodies absent by name (proxy_host_and_port,
   configured_proxy_ports, windows_sandbox_proxy_listeners,
   from_config_and_constraints, start_proxy,
   recompute_for_permission_profile, compose_environment_policy,
   mcp_network_policy, with_exec_policy_network_rules,
   apply_to_started_proxy) and the rest only as fragments.  This
   module transcribes all 25 bodies semantic 1:1 under upstream
   names: StartedNetworkProxy::{proxy,network_policy_decider},
   NetworkProxySpec::{enabled, credential_broker_enabled,
   proxy_host_and_port, transparent_tcp, socks_enabled,
   configured_proxy_ports, allow_local_binding,
   windows_sandbox_proxy_listeners, from_config_and_constraints,
   start_proxy, executor_proxy, recompute_for_permission_profile,
   environment_policy, for_environment,
   compose_environment_policy, mcp_network_policy,
   with_exec_policy_network_rules, apply_to_started_proxy,
   build_state_with_audit_metadata, runtime_config,
   build_config_state_for_spec, apply_requirements,
   allowlist_expansion_enabled, managed_allowed_domains_only,
   denylist_expansion_enabled, managed_sandbox_active,
   merge_domain_lists}.

   Config/constraints shapes and constraint validation are reused
   copy-style from Codex_standalone_proxy_config_semantics (full
   NetworkProxyConfig incl. typed MITM hooks) and
   Codex_proxy_upstream_policy; domain/socket entry setters,
   apply_saved_domain_rules and the environment-policy compose
   follow Codex_proxy_config_dial_policy /
   Codex_proxy_handle_lifecycle_semantics over that shape.
   Host effects (ManagedProxyLaunch::local, NetworkProxy::
   start_managed / builder build_for_executor, replace_policy,
   ConfigState::new, MITM-hook validation inside
   validate_policy_against_constraints, execpolicy
   compiled_network_domains) enter as injected inputs at the
   upstream call boundary; every decision, ordering, wording and
   list composition executes for real.  Windows listener arms
   execute via the [on_windows] parameter and remain unverified
   on this Linux host (platform_verified = false).
   Approximations registered: PermissionProfile is the
   Managed/Disabled/External + network-enabled projection,
   NetworkConstraints domains/unix_sockets arrive already
   projected to allowed/denied/allow lists (the config crate's
   TOML accessors), Platform is the native/executor tag string,
   io::Error is (kind, message) with Display = message.
   ococ overlap registered only: no ococ network proxy spec. *)

module Cfg = Codex_standalone_proxy_config_semantics
module Ups = Codex_proxy_upstream_policy
module Dial = Codex_proxy_config_dial_policy
module Dm = Codex_domain_matcher
module Sec = Codex_seccomp_domain_policy

let platform_verified = false
let deepened_count = 25

type io_error = { io_kind : string; io_message : string }

let io_other message = { io_kind = "Other"; io_message = message }

let io_invalid_input message =
  { io_kind = "InvalidInput"; io_message = message }

let lower = String.lowercase_ascii

(* PermissionProfile projection: managed_sandbox_active matches
   Managed{..}; mcp_network_policy also reads
   network_sandbox_policy().is_enabled(). *)
type permission_profile = {
  profile_managed : bool;
  profile_disabled : bool;
  profile_network_enabled : bool;
}

let managed_profile =
  { profile_managed = true; profile_disabled = false;
    profile_network_enabled = true }

let disabled_profile =
  { profile_managed = false; profile_disabled = true;
    profile_network_enabled = false }

(* AskForApproval: only the Never arm is read here. *)
type ask_for_approval = Ask_never | Ask_other

(* LocalBindingPolicy (runtime.rs): resolve = configured value,
   else enabled && RequireTrue. *)
type local_binding_policy = Default_false | Require_true

let local_binding_resolve policy config =
  Option.value config.Cfg.cfg_allow_local_binding
    ~default:(config.Cfg.cfg_enabled && policy = Require_true)

(* NetworkConstraints (config crate) projected: domains TOML
   accessors already applied (allowed_domains/denied_domains),
   unix_sockets projected to allow_unix_sockets. *)
type network_constraints = {
  req_enabled : bool option;
  req_http_port : int option;
  req_socks_port : int option;
  req_transparent_tcp : bool option;
  req_allow_upstream_proxy : bool option;
  req_dangerously_allow_non_loopback_proxy : bool option;
  req_dangerously_allow_all_unix_sockets : bool option;
  req_domains_present : bool;
  req_allowed_domains : string list option;
  req_denied_domains : string list option;
  req_review_domains : string list option;
  req_unix_sockets_present : bool;
  req_allow_unix_sockets : string list;
  req_allow_local_binding : bool option;
  req_managed_allowed_domains_only : bool option;
}

let default_network_constraints =
  { req_enabled = None; req_http_port = None; req_socks_port = None;
    req_transparent_tcp = None; req_allow_upstream_proxy = None;
    req_dangerously_allow_non_loopback_proxy = None;
    req_dangerously_allow_all_unix_sockets = None;
    req_domains_present = false; req_allowed_domains = None;
    req_denied_domains = None; req_review_domains = None;
    req_unix_sockets_present = false; req_allow_unix_sockets = [];
    req_allow_local_binding = None;
    req_managed_allowed_domains_only = None }

(* EnvironmentNetworkPolicy (environment_policy.rs) over the full
   config shape. *)
type environment_network_policy = {
  env_requires_proxy : bool;
  env_transparent_tcp : bool;
  env_domains : Cfg.domain_entry list option;
  env_review_domains : string list;
  env_unix_sockets : (string * Cfg.unix_socket_permission) list option;
  env_allow_upstream_proxy : bool;
  env_dangerously_allow_all_unix_sockets : bool;
  env_allow_local_binding : bool option;
  env_managed_allowed_domains_only : bool;
}

let environment_policy_from_config config managed_allowed_domains_only =
  { env_requires_proxy = config.Cfg.cfg_enabled;
    env_transparent_tcp = config.Cfg.cfg_transparent_tcp;
    env_domains = config.Cfg.cfg_domains;
    env_review_domains = config.Cfg.cfg_review_domains;
    env_unix_sockets = config.Cfg.cfg_unix_sockets;
    env_allow_upstream_proxy = config.Cfg.cfg_allow_upstream_proxy;
    env_dangerously_allow_all_unix_sockets =
      Option.value config.Cfg.cfg_dangerously_allow_all_unix_sockets
        ~default:false;
    env_allow_local_binding = config.Cfg.cfg_allow_local_binding;
    env_managed_allowed_domains_only = managed_allowed_domains_only }

(* ---- config entry setters (config.rs, copy-style) ---- *)

let upsert_domain_permission config host permission normalize =
  let entries = Option.value config.Cfg.cfg_domains ~default:[] in
  let normalized = normalize host in
  let retained =
    List.filter
      (fun e -> normalize e.Cfg.entry_pattern <> normalized)
      entries
  in
  { config with
    Cfg.cfg_domains =
      Some
        (retained
        @ [ { Cfg.entry_pattern = host; entry_permission = permission } ])
  }

let set_domain_entries config entries permission =
  let existing = Option.value config.Cfg.cfg_domains ~default:[] in
  let retained =
    List.filter (fun e -> e.Cfg.entry_permission <> permission) existing
  in
  let rec add acc = function
    | [] -> acc
    | entry :: rest ->
        if
          List.exists
            (fun e ->
              e.Cfg.entry_pattern = entry
              && e.Cfg.entry_permission = permission)
            acc
        then add acc rest
        else
          add
            (acc
            @ [ { Cfg.entry_pattern = entry;
                  entry_permission = permission } ])
            rest
  in
  let domains = add retained entries in
  { config with
    Cfg.cfg_domains = (if domains = [] then None else Some domains) }

let set_allowed_domains config domains =
  set_domain_entries config domains Cfg.Perm_allow

let set_denied_domains config domains =
  set_domain_entries config domains Cfg.Perm_deny

let set_allow_unix_sockets config sockets =
  let existing = Option.value config.Cfg.cfg_unix_sockets ~default:[] in
  let retained =
    List.filter (fun (_, p) -> p <> Cfg.Sock_allow) existing
  in
  let rec add acc = function
    | [] -> acc
    | entry :: rest ->
        add
          (List.filter (fun (path, _) -> path <> entry) acc
          @ [ (entry, Cfg.Sock_allow) ])
          rest
  in
  { config with Cfg.cfg_unix_sockets = Some (add retained sockets) }

let compile_allowlist_ok patterns =
  match Dm.domain_pattern_set_new patterns Dm.Allow_global with
  | Ok _ -> true
  | Error _ -> false

let compile_denylist_ok patterns =
  match Dm.domain_pattern_set_new patterns Dm.Reject_global with
  | Ok _ -> true
  | Error _ -> false

(* apply_saved_domain_rules: valid saved denials apply even when
   a malformed batch invalidates its grants; denial upserts
   normalize by ASCII lowercase only, grants by normalize_host. *)
let apply_saved_domain_rules config allowed denied =
  let valid_denials = compile_denylist_ok denied in
  let config =
    if valid_denials && compile_allowlist_ok allowed then
      List.fold_left
        (fun acc host ->
          upsert_domain_permission acc host Cfg.Perm_allow
            Dm.normalize_host)
        config allowed
    else config
  in
  List.fold_left
    (fun acc host ->
      if (not valid_denials) && not (compile_denylist_ok [ host ])
      then acc
      else
        upsert_domain_permission acc host Cfg.Perm_deny
          String.lowercase_ascii)
    config denied

(* apply_environment_policy: attachment settings compose with
   controller restrictions; neither side drops the other's
   review selectors or denials, socket/upstream grants need
   both sides, either explicit local-binding denial wins. *)
let apply_environment_policy policy config =
  let review_domains =
    List.fold_left
      (fun acc pattern ->
        if
          List.exists
            (fun existing -> lower existing = lower pattern)
            acc
        then acc
        else acc @ [ pattern ])
      config.Cfg.cfg_review_domains policy.env_review_domains
  in
  let inherited_denials =
    Option.value (Cfg.denied_domains config) ~default:[]
  in
  let config =
    { config with
      Cfg.cfg_transparent_tcp =
        config.Cfg.cfg_transparent_tcp || policy.env_transparent_tcp;
      cfg_review_domains = review_domains;
      cfg_domains = policy.env_domains }
  in
  let config =
    List.fold_left
      (fun acc domain ->
        upsert_domain_permission acc domain Cfg.Perm_deny
          Dm.normalize_host)
      config inherited_denials
  in
  let inherited_allow_all =
    Option.value config.Cfg.cfg_dangerously_allow_all_unix_sockets
      ~default:(config.Cfg.cfg_unix_sockets = None)
  in
  let collapse_sockets entries =
    List.fold_left
      (fun acc (path, permission) ->
        List.filter (fun (p, _) -> p <> path) acc @ [ (path, permission) ])
      [] entries
  in
  let inherited_sockets =
    collapse_sockets (Option.value config.Cfg.cfg_unix_sockets ~default:[])
  in
  let owner_sockets =
    collapse_sockets (Option.value policy.env_unix_sockets ~default:[])
  in
  let has_deny entries =
    List.exists (fun (_, p) -> p = Cfg.Sock_deny) entries
  in
  let inherited_permits_all =
    inherited_allow_all && not (has_deny inherited_sockets)
  in
  let owner_permits_all =
    policy.env_dangerously_allow_all_unix_sockets
    && not (has_deny owner_sockets)
  in
  let effective_sockets =
    List.filter
      (fun (path, permission) ->
        permission = Cfg.Sock_deny || inherited_permits_all
        || List.assoc_opt path inherited_sockets = Some Cfg.Sock_allow)
      owner_sockets
  in
  let effective_sockets =
    List.fold_left
      (fun acc (path, permission) ->
        if owner_permits_all || permission = Cfg.Sock_deny then
          (path, permission)
          :: List.filter (fun (p, _) -> p <> path) acc
        else acc)
      effective_sockets inherited_sockets
  in
  { config with
    Cfg.cfg_unix_sockets =
      (if effective_sockets = [] then None else Some effective_sockets);
    cfg_dangerously_allow_all_unix_sockets =
      Some (inherited_permits_all && owner_permits_all);
    cfg_allow_upstream_proxy =
      config.Cfg.cfg_allow_upstream_proxy
      && policy.env_allow_upstream_proxy;
    cfg_allow_local_binding =
      (match
         (config.Cfg.cfg_allow_local_binding,
          policy.env_allow_local_binding)
       with
       | Some controller, Some owner -> Some (controller && owner)
       | controller, owner -> (
           match controller with Some _ -> controller | None -> owner))
  }

(* ---- spec shapes ---- *)

type network_proxy_spec = {
  spec_base_config : Cfg.network_proxy_config;
  spec_requirements : network_constraints option;
  spec_config : Cfg.network_proxy_config;
  spec_constraints : Cfg.network_proxy_constraints;
  spec_hard_deny_allowlist_misses : bool;
}

(* McpNetworkRoute: the executor handling the call determines
   whether it can use the shared proxy and supplies
   local-binding semantics when it inherits controller policy. *)
type mcp_network_route = {
  route_target_allows_proxy : bool;
  route_local_binding : local_binding_policy;
  route_owner : environment_network_policy option;
}

(* StartedNetworkProxy: proxy handle identity is the injected
   host token; _handle is Some only for Local hosting. *)
type 'proxy started_network_proxy = {
  started_proxy : 'proxy;
  started_network_policy_decider : string option;
  started_handle : string option;
}

let proxy started = started.started_proxy

let network_policy_decider started =
  started.started_network_policy_decider

let enabled spec = spec.spec_config.Cfg.cfg_enabled

let credential_broker_enabled spec =
  enabled spec
  && spec.spec_config.Cfg.cfg_credential_broker
  && spec.spec_constraints.Cfg.constraint_enabled <> Some false

let proxy_host_and_port spec =
  Dial.host_and_port_from_network_addr spec.spec_config.Cfg.cfg_proxy_url
    3128

let transparent_tcp spec = spec.spec_config.Cfg.cfg_transparent_tcp
let socks_enabled spec = spec.spec_config.Cfg.cfg_enable_socks5

(* configured_proxy_ports / allow_local_binding are
   cfg(any(windows, test)) upstream; the port resolution itself
   is managed_proxy_ports over the dial-policy projection. *)
let dial_config_of config =
  { Dial.cfg_enabled = config.Cfg.cfg_enabled;
    cfg_proxy_url = config.Cfg.cfg_proxy_url;
    cfg_enable_socks5 = config.Cfg.cfg_enable_socks5;
    cfg_transparent_tcp = config.Cfg.cfg_transparent_tcp;
    cfg_socks_url = config.Cfg.cfg_socks_url;
    cfg_enable_socks5_udp = config.Cfg.cfg_enable_socks5_udp;
    cfg_allow_upstream_proxy = config.Cfg.cfg_allow_upstream_proxy;
    cfg_dangerously_allow_non_loopback_proxy =
      config.Cfg.cfg_dangerously_allow_non_loopback_proxy;
    cfg_dangerously_allow_all_unix_sockets =
      config.Cfg.cfg_dangerously_allow_all_unix_sockets;
    cfg_mode =
      (match config.Cfg.cfg_mode with
       | Cfg.Limited -> Dial.Limited
       | Cfg.Full -> Dial.Full);
    cfg_domains =
      Option.map
        (List.filter_map (fun e ->
             match e.Cfg.entry_permission with
             | Cfg.Perm_allow ->
                 Some
                   { Dial.entry_pattern = e.Cfg.entry_pattern;
                     entry_permission = Dial.Allow_domain }
             | Cfg.Perm_deny ->
                 Some
                   { Dial.entry_pattern = e.Cfg.entry_pattern;
                     entry_permission = Dial.Deny_domain }
             | Cfg.Perm_none -> None))
        config.Cfg.cfg_domains;
    cfg_review_domains = config.Cfg.cfg_review_domains;
    cfg_unix_sockets =
      Option.map
        (List.map (fun (path, permission) ->
             ( path,
               match permission with
               | Cfg.Sock_allow -> Dial.Allow_socket
               | Cfg.Sock_deny -> Dial.Deny_socket )))
        config.Cfg.cfg_unix_sockets;
    cfg_allow_local_binding = config.Cfg.cfg_allow_local_binding;
    cfg_mitm = config.Cfg.cfg_mitm;
    cfg_mitm_ca =
      Option.map
        (fun ca -> ca.Cfg.ca_certificate_file)
        config.Cfg.cfg_mitm_ca;
    cfg_credential_broker = config.Cfg.cfg_credential_broker;
    cfg_credential_broker_enabled_mitm =
      config.Cfg.cfg_credential_broker_enabled_mitm;
    cfg_credential_provider_env_keys =
      List.concat_map
        (fun (_, provider) -> provider.Cfg.provider_env)
        config.Cfg.cfg_credential_providers;
    cfg_credential_broker_openai_host =
      config.Cfg.cfg_credential_broker_openai_host;
    cfg_dangerously_allow_plaintext_credential_injection =
      config.Cfg.cfg_dangerously_allow_plaintext_credential_injection;
    cfg_mitm_hooks =
      List.map (fun hook -> hook.Cfg.hook_host) config.Cfg.cfg_mitm_hooks
  }

let configured_proxy_ports spec =
  match
    Dial.managed_proxy_ports (dial_config_of spec.spec_config)
      (Some Dial.Posix_convention)
  with
  | Ok ports -> Ok ports
  | Error message -> Error (io_other message)

let allow_local_binding spec =
  Cfg.allow_local_binding spec.spec_config

type windows_sandbox_provisioning_settings = {
  provisioning_proxy_ports : int list;
  provisioning_allow_local_binding : bool;
}

type windows_sandbox_proxy_listeners = {
  listeners_http_ports : int list;
  listeners_socks_ports : int list;
}

(* windows_sandbox_proxy_listeners (cfg windows): disabled
   config yields both defaults; the HTTP port is re-parsed from
   proxy_host_and_port's suffix, the SOCKS port is the first
   configured port distinct from HTTP (else HTTP itself). *)
let windows_sandbox_proxy_listeners spec =
  if not spec.spec_config.Cfg.cfg_enabled then
    Ok
      ( { provisioning_proxy_ports = [];
          provisioning_allow_local_binding = false },
        { listeners_http_ports = []; listeners_socks_ports = [] } )
  else
    match configured_proxy_ports spec with
    | Error _ as e -> e
    | Ok proxy_ports -> (
        let host_and_port = proxy_host_and_port spec in
        let http_port =
          match String.rindex_opt host_and_port ':' with
          | None -> None
          | Some i ->
              let suffix =
                String.sub host_and_port (i + 1)
                  (String.length host_and_port - i - 1)
              in
              (match int_of_string_opt suffix with
               | Some port when port >= 0 && port <= 65535 -> Some port
               | _ -> None)
        in
        match http_port with
        | None -> Error (io_other "invalid HTTP proxy listener port")
        | Some http_port ->
            let socks_port =
              if spec.spec_config.Cfg.cfg_enable_socks5 then
                Some
                  (Option.value
                     (List.find_opt (fun port -> port <> http_port)
                        proxy_ports)
                     ~default:http_port)
              else None
            in
            Ok
              ( { provisioning_proxy_ports = proxy_ports;
                  provisioning_allow_local_binding =
                    Cfg.allow_local_binding spec.spec_config },
                { listeners_http_ports = [ http_port ];
                  listeners_socks_ports =
                    Option.to_list socks_port } ))

(* ---- requirements composition ---- *)

let managed_sandbox_active profile = profile.profile_managed

let managed_allowed_domains_only requirements =
  Option.value requirements.req_managed_allowed_domains_only
    ~default:false

let allowlist_expansion_enabled profile hard_deny_allowlist_misses =
  managed_sandbox_active profile && not hard_deny_allowlist_misses

let denylist_expansion_enabled profile =
  managed_sandbox_active profile

let merge_domain_lists managed user_entries =
  List.fold_left
    (fun acc entry ->
      if
        List.exists
          (fun managed_entry ->
            lower managed_entry = lower entry)
          acc
      then acc
      else acc @ [ entry ])
    managed user_entries

let apply_requirements config requirements profile
    hard_deny_allowlist_misses =
  let constraints = ref Cfg.default_constraints in
  let config = ref config in
  let allowlist_expansion =
    allowlist_expansion_enabled profile hard_deny_allowlist_misses
  in
  let denylist_expansion = denylist_expansion_enabled profile in
  (match requirements.req_enabled with
   | Some enabled ->
       config := { !config with Cfg.cfg_enabled = enabled };
       constraints :=
         { !constraints with Cfg.constraint_enabled = Some enabled }
   | None -> ());
  (match requirements.req_http_port with
   | Some http_port ->
       config :=
         { !config with
           Cfg.cfg_proxy_url =
             Printf.sprintf "http://127.0.0.1:%d" http_port }
   | None -> ());
  (match requirements.req_socks_port with
   | Some socks_port ->
       config :=
         { !config with
           Cfg.cfg_socks_url =
             Printf.sprintf "http://127.0.0.1:%d" socks_port }
   | None -> ());
  (match requirements.req_transparent_tcp with
   | Some transparent_tcp ->
       config :=
         { !config with Cfg.cfg_transparent_tcp = transparent_tcp }
   | None -> ());
  (match requirements.req_allow_upstream_proxy with
   | Some allow ->
       config := { !config with Cfg.cfg_allow_upstream_proxy = allow };
       constraints :=
         { !constraints with
           Cfg.constraint_allow_upstream_proxy = Some allow }
   | None -> ());
  (match requirements.req_dangerously_allow_non_loopback_proxy with
   | Some allow ->
       config :=
         { !config with
           Cfg.cfg_dangerously_allow_non_loopback_proxy = allow };
       constraints :=
         { !constraints with
           Cfg.constraint_dangerously_allow_non_loopback_proxy =
             Some allow }
   | None -> ());
  (match requirements.req_dangerously_allow_all_unix_sockets with
   | Some allow ->
       config :=
         { !config with
           Cfg.cfg_dangerously_allow_all_unix_sockets = Some allow };
       constraints :=
         { !constraints with
           Cfg.constraint_dangerously_allow_all_unix_sockets =
             Some allow }
   | None -> ());
  let managed_allowed_domains =
    if hard_deny_allowlist_misses then
      Some (Option.value requirements.req_allowed_domains ~default:[])
    else requirements.req_allowed_domains
  in
  (match managed_allowed_domains with
   | Some managed ->
       (* Managed requirements seed the baseline allowlist. User
          additions can extend that baseline unless managed-only
          mode pins the effective allowlist to the managed set. *)
       let effective =
         if allowlist_expansion then
           merge_domain_lists managed
             (Option.value (Cfg.allowed_domains !config) ~default:[])
         else managed
       in
       config := set_allowed_domains !config effective;
       constraints :=
         { !constraints with
           Cfg.constraint_allowed_domains = Some managed;
           constraint_allowlist_expansion_enabled =
             Some allowlist_expansion }
   | None -> ());
  (match requirements.req_denied_domains with
   | Some managed_denied ->
       (* The managed allowlist can contain a shadowed spelling
          of a denied selector. Explicitly deny that spelling
          for text-based executors. *)
       let denied =
         List.filter_map
           (fun pattern ->
             match Dm.canonical_deny_pattern pattern with
             | Ok selector -> Some selector
             | Error _ -> None)
           managed_denied
       in
       let managed_denied =
         List.fold_left
           (fun acc pattern ->
             match Dm.canonical_review_pattern pattern with
             | Ok selector when List.mem selector denied ->
                 acc @ [ pattern ]
             | _ -> acc)
           managed_denied
           (Option.value !constraints.Cfg.constraint_allowed_domains
              ~default:[])
       in
       let effective =
         if denylist_expansion then
           merge_domain_lists managed_denied
             (Option.value (Cfg.denied_domains !config) ~default:[])
         else managed_denied
       in
       config := set_denied_domains !config effective;
       constraints :=
         { !constraints with
           Cfg.constraint_denied_domains = Some managed_denied;
           constraint_denylist_expansion_enabled =
             Some denylist_expansion }
   | None -> ());
  (match requirements.req_review_domains with
   | Some review_domains ->
       config :=
         { !config with
           Cfg.cfg_review_domains =
             merge_domain_lists review_domains
               !config.Cfg.cfg_review_domains }
   | None -> ());
  if requirements.req_unix_sockets_present then begin
    config :=
      set_allow_unix_sockets !config
        requirements.req_allow_unix_sockets;
    constraints :=
      { !constraints with
        Cfg.constraint_allow_unix_sockets =
          Some requirements.req_allow_unix_sockets }
  end;
  (match requirements.req_allow_local_binding with
   | Some allow ->
       config :=
         { !config with Cfg.cfg_allow_local_binding = Some allow };
       constraints :=
         { !constraints with
           Cfg.constraint_allow_local_binding = Some allow }
   | None -> ());
  (!config, !constraints)

(* Host boundary for validate_policy_against_constraints'
   MITM-hook arm (first check upstream). *)
type spec_ops = {
  op_validate_mitm_hooks :
    Cfg.network_proxy_config -> (unit, string) result;
}

let pattern_allows managed candidate =
  Sec.domain_pattern_allows
    (Sec.parse_domain_pattern_for_constraints managed)
    (Sec.parse_domain_pattern_for_constraints candidate)

let validate_against ops config constraints =
  match ops.op_validate_mitm_hooks config with
  | Error message ->
      Error
        (Ups.constraint_error_message
           (Ups.invalid_mitm_hook_configuration message))
  | Ok () -> (
      match
        Ups.validate_policy_against_constraints
          (Cfg.policy_config_of config)
          (Cfg.policy_constraints_of constraints) ~pattern_allows
      with
      | Ok () -> Ok ()
      | Error error -> Error (Ups.constraint_error_message error))

let from_config_and_constraints ops config requirements profile =
  let base_config = config in
  let hard_deny_allowlist_misses =
    match requirements with
    | Some requirements -> managed_allowed_domains_only requirements
    | None -> false
  in
  let config, constraints =
    match requirements with
    | Some requirements ->
        apply_requirements config requirements profile
          hard_deny_allowlist_misses
    | None -> (config, Cfg.default_constraints)
  in
  if
    config.Cfg.cfg_enabled && config.Cfg.cfg_mitm
    && not config.Cfg.cfg_credential_broker
    && List.exists
         (fun hook -> hook.Cfg.hook_aws_sigv4 <> None)
         config.Cfg.cfg_mitm_hooks
  then
    Error
      (io_invalid_input
         "local AWS SigV4 hooks require features.credential_masking \
          for protected shell snapshots")
  else
    match validate_against ops config constraints with
    | Error message ->
        Error
          (io_invalid_input
             ("network proxy constraints are invalid: " ^ message))
    | Ok () ->
        Ok
          { spec_base_config = base_config;
            spec_requirements = requirements; spec_config = config;
            spec_constraints = constraints;
            spec_hard_deny_allowlist_misses =
              hard_deny_allowlist_misses }

let recompute_for_permission_profile ops spec profile =
  from_config_and_constraints ops spec.spec_base_config
    spec.spec_requirements profile

let environment_policy spec =
  environment_policy_from_config spec.spec_config
    spec.spec_hard_deny_allowlist_misses

let runtime_config spec =
  if enabled spec then spec.spec_config
  else
    (* Retained managed constraints must not let brokerage
       activate a disabled proxy. *)
    Cfg.set_credential_broker_enabled spec.spec_config false

(* ---- start / executor / apply ---- *)

type network_proxy_hosting = Hosting_local | Hosting_executor_only

(* Audit metadata and routing tokens pass through verbatim;
   decider identity is a host token, the synthetic ask decider
   is [ask_not_allowed_decider]. *)
let ask_not_allowed_decider = "ask:not_allowed"

type 'proxy launch_ops = {
  op_validate_mitm_hooks :
    Cfg.network_proxy_config -> (unit, string) result;
  (* ManagedProxyLaunch::local + NetworkProxy::start_managed *)
  op_start_managed :
    config:Cfg.network_proxy_config ->
    constraints:Cfg.network_proxy_constraints ->
    audit_metadata:string ->
    local_binding_policy:local_binding_policy ->
    managed_proxy_routing:string ->
    policy_decider:string option ->
    blocked_request_observer:string option ->
    ('proxy * string, string) result;
  (* NetworkProxyState::from_executor_policy + builder
     .state(..)[.policy_decider_arc(..)].build_for_executor *)
  op_build_for_executor :
    config:Cfg.network_proxy_config ->
    constraints:Cfg.network_proxy_constraints ->
    executor_os:string ->
    audit_metadata:string ->
    policy_decider:string option -> ('proxy, string) result;
  (* NetworkProxy::replace_policy *)
  op_replace_policy :
    'proxy ->
    config:Cfg.network_proxy_config ->
    constraints:Cfg.network_proxy_constraints ->
    platform:string -> (unit, string) result;
  (* ConfigState::new *)
  op_make_config_state :
    config:Cfg.network_proxy_config ->
    constraints:Cfg.network_proxy_constraints ->
    executor_os:string -> (string, string) result;
}

let spec_ops_of_launch ops =
  { op_validate_mitm_hooks = ops.op_validate_mitm_hooks }

let executor_proxy ops spec executor_os audit_metadata policy_decider =
  match
    ops.op_build_for_executor ~config:(runtime_config spec)
      ~constraints:spec.spec_constraints ~executor_os ~audit_metadata
      ~policy_decider
  with
  | Ok proxy -> Ok proxy
  | Error message -> Error (io_other message)

let start_proxy ops spec ~hosting ~permission_profile
    ~managed_proxy_routing ~local_binding_policy ~policy_decider
    ~blocked_request_observer ~enable_network_approval_flow
    ~audit_metadata ~native_platform =
  let active_decider =
    if
      (not enable_network_approval_flow)
      || spec.spec_hard_deny_allowlist_misses
    then None
    else if
      policy_decider = None
      && managed_sandbox_active permission_profile
    then Some ask_not_allowed_decider
    else policy_decider
  in
  let started =
    match hosting with
    | Hosting_local -> (
        match
          ops.op_start_managed ~config:(runtime_config spec)
            ~constraints:spec.spec_constraints ~audit_metadata
            ~local_binding_policy ~managed_proxy_routing
            ~policy_decider:active_decider ~blocked_request_observer
        with
        | Ok (proxy, handle) -> Ok (proxy, Some handle)
        | Error message -> Error (io_other message))
    | Hosting_executor_only -> (
        match
          executor_proxy ops spec native_platform audit_metadata
            active_decider
        with
        | Ok proxy -> Ok (proxy, None)
        | Error _ as e -> e)
  in
  match started with
  | Error _ as e -> e
  | Ok (proxy, handle) ->
      Ok
        { started_proxy = proxy;
          (* The retained decider is the caller's, not the
             synthetic active one. *)
          started_network_policy_decider = policy_decider;
          started_handle = handle }

let apply_to_started_proxy ops spec started native_platform =
  match
    ops.op_replace_policy started.started_proxy
      ~config:(runtime_config spec)
      ~constraints:spec.spec_constraints ~platform:native_platform
  with
  | Ok () -> Ok ()
  | Error message ->
      Error
        (io_other
           ("failed to update network proxy state: " ^ message))

let build_config_state_for_spec ops spec executor_os =
  match
    ops.op_make_config_state ~config:(runtime_config spec)
      ~constraints:spec.spec_constraints ~executor_os
  with
  | Ok state -> Ok state
  | Error message ->
      Error
        (io_other
           ("failed to build network proxy state: " ^ message))

(* build_state_with_audit_metadata is cfg(test) upstream:
   ConfigState then NetworkProxyState::from_static_config. *)
let build_state_with_audit_metadata ops spec audit_metadata executor_os
    local_binding_policy =
  match build_config_state_for_spec ops spec executor_os with
  | Error _ as e -> e
  | Ok state ->
      Ok
        (Printf.sprintf
           "from_static_config(state=%s,audit=%s,local_binding=%s)"
           state audit_metadata
           (match local_binding_policy with
            | Default_false -> "DefaultFalse"
            | Require_true -> "RequireTrue"))

(* ---- environment composition ---- *)

let compose_environment_policy ops controller policy profile
    compiled_network_domains routed_binding =
  if routed_binding <> None && profile.profile_disabled then
    Error
      (io_invalid_input
         "environment network policy requires managed network \
          enforcement")
  else if
    routed_binding <> None
    && (match controller with
        | Some controller -> not (enabled controller)
        | None -> false)
  then
    Error
      (io_invalid_input
         "environment network policy cannot override a disabled \
          controller proxy")
  else
    let spec =
      match controller with
      | Some controller ->
          recompute_for_permission_profile (spec_ops_of_launch ops)
            controller profile
      | None ->
          from_config_and_constraints (spec_ops_of_launch ops)
            { Cfg.default_network_proxy_config with
              Cfg.cfg_enabled = true;
              (* Without a controller, the owner supplies the
                 entire permission ceiling. *)
              cfg_dangerously_allow_all_unix_sockets = Some true;
              cfg_allow_local_binding =
                Some
                  (Option.value policy.env_allow_local_binding
                     ~default:false) }
            None profile
    in
    match spec with
    | Error _ as e -> e
    | Ok spec ->
        let config = apply_environment_policy policy spec.spec_config in
        let binding =
          Option.value routed_binding ~default:Default_false
        in
        let config =
          { config with
            Cfg.cfg_allow_local_binding =
              Some (local_binding_resolve binding config) }
        in
        let protected_denials =
          Option.value (Cfg.denied_domains config) ~default:[]
        in
        (* A fixed controller allowlist remains a ceiling; an
           expandable one is only a baseline. Profiles without
           managed approvals must not reuse approvals cached by
           another profile. *)
        let fixed_allowlist =
          spec.spec_hard_deny_allowlist_misses
          || spec.spec_constraints
               .Cfg.constraint_allowlist_expansion_enabled
             = Some false
        in
        let hard_deny =
          spec.spec_hard_deny_allowlist_misses
          || policy.env_managed_allowed_domains_only
          || not (managed_sandbox_active profile)
        in
        let allow_owner_grants = (not hard_deny) && not fixed_allowlist in
        let constraints = spec.spec_constraints in
        let constraints =
          if fixed_allowlist then
            { constraints with
              Cfg.constraint_allowlist_expansion_enabled = None }
          else
            { constraints with
              Cfg.constraint_allowed_domains =
                Some
                  (Option.value (Cfg.allowed_domains config)
                     ~default:[]);
              constraint_allowlist_expansion_enabled =
                Some allow_owner_grants }
        in
        let constraints =
          { constraints with
            Cfg.constraint_denylist_expansion_enabled = Some true }
        in
        (* Saved grants can extend a reviewable owner policy;
           owner denials are restored last. *)
        let allowed_domains, denied_domains = compiled_network_domains in
        let config =
          apply_saved_domain_rules config
            (if allow_owner_grants then allowed_domains else [])
            denied_domains
        in
        let config =
          List.fold_left
            (fun acc host ->
              upsert_domain_permission acc host Cfg.Perm_deny
                Dm.normalize_host)
            config protected_denials
        in
        let constraints =
          { constraints with
            Cfg.constraint_denied_domains = Cfg.denied_domains config }
        in
        let spec =
          { spec with
            spec_config = config; spec_constraints = constraints;
            spec_hard_deny_allowlist_misses = hard_deny }
        in
        if routed_binding = None then Ok spec
        else
          match
            validate_against (spec_ops_of_launch ops) config constraints
          with
          | Ok () -> Ok spec
          | Error message ->
              Error
                (io_invalid_input
                   ("environment network policy violates managed \
                     requirements: " ^ message))

let for_environment ops controller policy profile
    compiled_network_domains local_binding_policy =
  compose_environment_policy ops controller policy profile
    compiled_network_domains (Some local_binding_policy)

let with_exec_policy_network_rules ops spec compiled_network_domains =
  let allowed, denied = compiled_network_domains in
  let config =
    apply_saved_domain_rules spec.spec_config allowed denied
  in
  match
    validate_against (spec_ops_of_launch ops) config
      spec.spec_constraints
  with
  | Ok () -> Ok { spec with spec_config = config }
  | Error _ ->
      (* A stale grant cannot invalidate saved denials. Fixed
         deny lists retain their configured set. *)
      let config =
        { spec.spec_config with
          Cfg.cfg_domains = spec.spec_config.Cfg.cfg_domains }
      in
      let config = apply_saved_domain_rules config [] denied in
      (match
         validate_against (spec_ops_of_launch ops) config
           spec.spec_constraints
       with
       | Ok () -> Ok { spec with spec_config = config }
       | Error message ->
           Error
             (io_invalid_input
                ("network proxy constraints are invalid: " ^ message)))

(* ---- MCP network policy derivation ---- *)

type network_policy_metadata = {
  meta_enabled : bool;
  meta_mode : Cfg.network_mode;
  meta_allowed_domains : string list;
  meta_denied_domains : string list;
  meta_hard_deny_allowlist_misses : bool;
}

let is_ip_literal host = Dm.is_ip_literal (Dm.normalize_host host)

let mcp_network_policy ops controller controller_profile route profile
    approval_policy compiled_network_domains =
  let direct_network = profile.profile_network_enabled in
  (* An owner can supply its own proxy when the controller is
     absent. A disabled controller vetoes that route, so file
     tools receive an offline policy. *)
  let proxy_active =
    match route.route_owner with
    | Some owner -> (
        match controller with
        | Some controller -> enabled controller
        | None -> owner.env_requires_proxy || direct_network)
    | None ->
        route.route_target_allows_proxy
        && (match controller with
            | Some controller -> enabled controller
            | None -> false)
  in
  let network_enabled =
    proxy_active || (route.route_owner = None && direct_network)
  in
  let spec =
    match route.route_owner with
    | Some owner ->
        (* Offline file tools retain the owner's traffic rules
           without needing a startable proxy. *)
        compose_environment_policy ops controller owner profile
          compiled_network_domains
          (if proxy_active then Some route.route_local_binding
           else None)
    | None -> (
        match controller with
        | Some controller when proxy_active ->
            (* The routed controller uses the thread's profile
               even for calls from another executor. *)
            (match
               recompute_for_permission_profile (spec_ops_of_launch ops)
                 controller controller_profile
             with
             | Error _ as e -> e
             | Ok spec -> (
                 match
                   with_exec_policy_network_rules ops spec
                     compiled_network_domains
                 with
                 | Ok spec -> Ok spec
                 | Error _ -> Ok spec))
        | _ ->
            (* Direct calls retain administrative policy, without
               importing unused proxy settings. *)
            from_config_and_constraints (spec_ops_of_launch ops)
              Cfg.default_network_proxy_config
              (Option.bind controller (fun c -> c.spec_requirements))
              controller_profile)
  in
  match spec with
  | Error _ as e -> e
  | Ok spec ->
      let config = spec.spec_config in
      (* The native decider reviews fresh misses only for
         managed calls with approvals enabled. *)
      let can_review =
        (route.route_owner <> None || spec.spec_requirements <> None)
        && managed_sandbox_active profile
        && approval_policy <> Ask_never
      in
      (* The domain-only MCP contract cannot check DNS answers
         at connect time. With local access restricted, only
         explicit IP grants are safe to forward. *)
      let require_ip_literal =
        proxy_active
        && not (local_binding_resolve route.route_local_binding config)
      in
      (* An MXC executor cannot launch an active proxy with an
         explicit local-binding denial. *)
      let can_route =
        not
          (require_ip_literal
          && route.route_local_binding = Require_true)
      in
      let allowed_domains =
        Option.value (Cfg.allowed_domains config) ~default:[]
      in
      let allowed_domains =
        if require_ip_literal then
          List.filter
            (fun rule ->
              (not (String.contains rule '*'))
              && (not (String.contains rule '?'))
              && is_ip_literal rule)
            allowed_domains
        else allowed_domains
      in
      let denied_domains =
        Option.value (Cfg.denied_domains config) ~default:[]
      in
      (* The receiver cannot prompt for review or enforce a
         proxy hook's per-request restrictions. *)
      let additional_denials =
        config.Cfg.cfg_review_domains
        @ (if proxy_active then
             List.map
               (fun hook -> Dm.normalize_host hook.Cfg.hook_host)
               config.Cfg.cfg_mitm_hooks
           else [])
      in
      Ok
        { meta_enabled =
            network_enabled && can_route
            && spec.spec_constraints.Cfg.constraint_enabled
               <> Some false;
          meta_mode = config.Cfg.cfg_mode;
          meta_allowed_domains = allowed_domains;
          meta_denied_domains =
            merge_domain_lists denied_domains additional_denials;
          meta_hard_deny_allowlist_misses =
            require_ip_literal || spec.spec_hard_deny_allowlist_misses
            || (proxy_active && not can_review) }

let body_names =
  [ "proxy"; "network_policy_decider"; "enabled";
    "credential_broker_enabled"; "proxy_host_and_port";
    "transparent_tcp"; "socks_enabled"; "configured_proxy_ports";
    "allow_local_binding"; "windows_sandbox_proxy_listeners";
    "from_config_and_constraints"; "start_proxy"; "executor_proxy";
    "recompute_for_permission_profile"; "environment_policy";
    "for_environment"; "compose_environment_policy";
    "mcp_network_policy"; "with_exec_policy_network_rules";
    "apply_to_started_proxy"; "build_state_with_audit_metadata";
    "runtime_config"; "build_config_state_for_spec";
    "apply_requirements"; "allowlist_expansion_enabled";
    "managed_allowed_domains_only"; "denylist_expansion_enabled";
    "managed_sandbox_active"; "merge_domain_lists" ]
