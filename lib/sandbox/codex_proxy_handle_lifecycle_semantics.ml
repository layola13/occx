(* Completeness deepening round 12: plan-only / network-proxy
   handle lifecycle (2026-12-24).

   Census at e2da5070 vs upstream 52baeae: remaining plan-only 0
   (round 4), exact-name network-proxy census 845/845 (round 6),
   http_proxy.rs deepened round 9, socks5.rs round 10,
   mitm_hook.rs + connect_policy.rs round 11, but proxy.rs
   (3,620 lines; 2,161 non-test, the largest network-proxy file)
   was only reached through the round-6 residual 32 bodies
   (take/into listeners, windows managed reservation,
   prepare_for_client/apply_to_env family, validate/replace
   summaries, stop_runtimes) and Codex_network_proxy plan
   projections (listener_plan_of_builder, run_plan_of, env-key
   tables + apply_proxy_env_overrides).  The builder/build/
   start_managed/run/handle lifecycle, remote_launch_config,
   remote_policy_decider and proxy/execution_scope.rs had no
   executable body.  This module transcribes those bodies
   semantic 1:1 under upstream names, plus the
   environment_policy.rs pair remote_launch_config consults and
   the config.rs helpers its broker-only comparison needs.

   Host effects enter as injected inputs at the upstream call
   boundary ([proxy_ops]): state reads/delegations, listener
   bind/convert/spawn, Windows shared-ingress registration, CA
   trust-bundle construction, tracing sink, decider callback and
   the execution-lifetime watch.  Live listener/TLS/stream
   execution and the Windows/macOS arms remain unverified on
   this Linux host (platform_verified = false); cfg arms are
   decision tables via on_windows/on_macos flags.  The biased
   tokio::select in remote_policy_decider is modeled as
   lifetime checks before and after evaluation (unit-test
   round 11: a scope drop racing a pending decider denies,
   never returns the late Allow).

   ococ overlap registered only: no ococ network proxy.
   Copy-style reuse inside occx: Codex_network_proxy env-key
   tables / apply_proxy_env_overrides / wording constants,
   Codex_network_proxy_residual_semantics socket_addr +
   apply_ca_bundle_env, Codex_domain_matcher.normalize_host. *)

module N = Codex_network_proxy
module R = Codex_network_proxy_residual_semantics
module Dm = Codex_domain_matcher

let platform_verified = false

type env = (string * string) list
type socket_addr = R.socket_addr

let addr ip port : socket_addr = { R.ip; R.port }
let addr_to_string = R.socket_addr_to_string
let env_get env key = List.assoc_opt key env

let env_set env key value =
  if List.mem_assoc key env then
    List.map (fun (k, v) -> if k = key then (k, value) else (k, v)) env
  else env @ [ (key, value) ]

let env_remove env key = List.filter (fun (k, _) -> k <> key) env
let starts_with prefix s =
  String.length s >= String.length prefix
  && String.sub s 0 (String.length prefix) = prefix

let trim = String.trim
let lower = String.lowercase_ascii

(* ---------- Args / constants (proxy.rs) ---------- *)

let args_command_name = "codex-network-proxy"
let args_about = "Codex network sandbox proxy"
let windows_managed_http_proxy_ports = (3128, 3159)
let windows_managed_socks_proxy_ports = (8081, 8112)
let missing_state_error = N.builder_missing_state_error
let managed_by_codex_deprecation =
  "use build_for_executor() for executor hosting, build_standalone() for \
   configured local addresses, or build() for managed listeners"

(* ---------- config.rs shape remote_launch_config compares ---------- *)

type network_mode = Limited | Full

let network_mode_allows_method mode method_ =
  match mode with
  | Full -> true
  | Limited -> List.mem method_ [ "GET"; "HEAD"; "OPTIONS" ]

type domain_permission = Allow_domain | Deny_domain
type domain_entry = { entry_pattern : string; entry_permission : domain_permission }
type unix_socket_permission = Allow_socket | Deny_socket
type mitm_ca_config = { ca_certificate_file : string; ca_private_key_file : string }

type network_proxy_config = {
  cfg_enabled : bool;
  cfg_proxy_url : string;
  cfg_enable_socks5 : bool;
  cfg_transparent_tcp : bool;
  cfg_socks_url : string;
  cfg_enable_socks5_udp : bool;
  cfg_allow_upstream_proxy : bool;
  cfg_dangerously_allow_non_loopback_proxy : bool;
  cfg_dangerously_allow_all_unix_sockets : bool option;
  cfg_mode : network_mode;
  cfg_domains : domain_entry list option;
  cfg_review_domains : string list;
  cfg_unix_sockets : (string * unix_socket_permission) list option;
  cfg_allow_local_binding : bool option;
  cfg_mitm : bool;
  cfg_mitm_ca : mitm_ca_config option;
  cfg_credential_broker : bool;
  cfg_credential_broker_enabled_mitm : bool;
  cfg_credential_providers : (string * string) list;
  cfg_credential_broker_openai_host : string option;
  cfg_credential_broker_context : string;
  cfg_dangerously_allow_plaintext_credential_injection : bool;
  cfg_mitm_hooks : string list;
}

let default_network_proxy_config =
  { cfg_enabled = false;
    cfg_proxy_url = N.default_proxy_url;
    cfg_enable_socks5 = true;
    cfg_transparent_tcp = false;
    cfg_socks_url = N.default_socks_url;
    cfg_enable_socks5_udp = true;
    cfg_allow_upstream_proxy = true;
    cfg_dangerously_allow_non_loopback_proxy = false;
    cfg_dangerously_allow_all_unix_sockets = None;
    cfg_mode = Full;
    cfg_domains = None;
    cfg_review_domains = [];
    cfg_unix_sockets = None;
    cfg_allow_local_binding = None;
    cfg_mitm = false;
    cfg_mitm_ca = None;
    cfg_credential_broker = false;
    cfg_credential_broker_enabled_mitm = false;
    cfg_credential_providers = [];
    cfg_credential_broker_openai_host = None;
    cfg_credential_broker_context = "";
    cfg_dangerously_allow_plaintext_credential_injection = false;
    cfg_mitm_hooks = [] }

let config_allow_local_binding cfg =
  Option.value cfg.cfg_allow_local_binding ~default:false

let collapse_socket_entries entries =
  List.fold_left
    (fun acc (path, permission) ->
      List.filter (fun (p, _) -> p <> path) acc @ [ (path, permission) ])
    [] entries

let config_allow_unix_sockets cfg =
  match cfg.cfg_unix_sockets with
  | None -> []
  | Some entries ->
      List.filter_map
        (fun (path, permission) ->
          if permission = Allow_socket then Some path else None)
        (collapse_socket_entries entries)

(* set_unix_socket_entries: retain the opposite permission,
   insert each entry (map insert: last wins per path), and the
   table stays Some even when emptied. *)
let set_unix_socket_entries cfg entries permission =
  let kept =
    List.filter
      (fun (_, existing) -> existing <> permission)
      (Option.value cfg.cfg_unix_sockets ~default:[])
  in
  let merged =
    collapse_socket_entries
      (kept @ List.map (fun path -> (path, permission)) entries)
  in
  { cfg with cfg_unix_sockets = Some merged }

let set_allow_unix_sockets cfg sockets =
  set_unix_socket_entries cfg sockets Allow_socket

let config_domain_entries cfg permission =
  match cfg.cfg_domains with
  | None -> None
  | Some entries -> (
      (* effective_entries: deny wins exact-pattern duplicates
         in either order, first-seen pattern order. *)
      let order =
        List.fold_left
          (fun acc entry ->
            if List.mem entry.entry_pattern acc then acc
            else acc @ [ entry.entry_pattern ])
          [] entries
      in
      let patterns =
        List.filter_map
          (fun pattern ->
            let effective =
              if
                List.exists
                  (fun entry ->
                    entry.entry_pattern = pattern
                    && entry.entry_permission = Deny_domain)
                  entries
              then Deny_domain
              else Allow_domain
            in
            if effective = permission then Some pattern else None)
          order
      in
      match patterns with [] -> None | _ -> Some patterns)

let config_allowed_domains cfg = config_domain_entries cfg Allow_domain
let config_denied_domains cfg = config_domain_entries cfg Deny_domain

(* set_credential_broker_enabled: enabling forces MITM and records
   whether brokerage was what enabled it; disabling restores MITM
   only when hooks or an external CA still need it. *)
let set_credential_broker_enabled cfg enabled =
  if enabled then
    { cfg with
      cfg_credential_broker = true;
      cfg_credential_broker_enabled_mitm =
        cfg.cfg_credential_broker_enabled_mitm || not cfg.cfg_mitm;
      cfg_mitm = true }
  else if cfg.cfg_credential_broker_enabled_mitm then
    { cfg with
      cfg_credential_broker = false;
      cfg_mitm = cfg.cfg_mitm_hooks <> [] || cfg.cfg_mitm_ca <> None;
      cfg_credential_broker_enabled_mitm = false }
  else { cfg with cfg_credential_broker = false }

let set_domain_entries cfg entries permission =
  let kept =
    List.filter
      (fun entry -> entry.entry_permission <> permission)
      (Option.value cfg.cfg_domains ~default:[])
  in
  let domains =
    List.fold_left
      (fun acc pattern ->
        if
          List.exists
            (fun entry ->
              entry.entry_pattern = pattern
              && entry.entry_permission = permission)
            acc
        then acc
        else acc @ [ { entry_pattern = pattern; entry_permission = permission } ])
      kept entries
  in
  { cfg with cfg_domains = (if domains = [] then None else Some domains) }

let set_allowed_domains cfg domains = set_domain_entries cfg domains Allow_domain
let set_denied_domains cfg domains = set_domain_entries cfg domains Deny_domain

let upsert_domain_permission cfg host permission normalize =
  let normalized = normalize host in
  let kept =
    List.filter
      (fun entry -> normalize entry.entry_pattern <> normalized)
      (Option.value cfg.cfg_domains ~default:[])
  in
  let domains =
    kept @ [ { entry_pattern = host; entry_permission = permission } ]
  in
  { cfg with cfg_domains = Some domains }

(* ---------- LocalBindingPolicy (runtime.rs) ---------- *)

type local_binding_policy = Default_false | Require_true

let local_binding_resolve policy cfg =
  Option.value cfg.cfg_allow_local_binding
    ~default:(cfg.cfg_enabled && policy = Require_true)

let local_binding_resolved_config policy cfg =
  { cfg with cfg_allow_local_binding = Some (local_binding_resolve policy cfg) }

(* ---------- environment_policy.rs ---------- *)

type environment_network_policy = {
  env_requires_proxy : bool;
  env_transparent_tcp : bool;
  env_domains : domain_entry list option;
  env_review_domains : string list;
  env_unix_sockets : (string * unix_socket_permission) list option;
  env_allow_upstream_proxy : bool;
  env_dangerously_allow_all_unix_sockets : bool;
  env_allow_local_binding : bool option;
  env_managed_allowed_domains_only : bool;
}

let environment_policy_from_config cfg managed_allowed_domains_only =
  { env_requires_proxy = cfg.cfg_enabled;
    env_transparent_tcp = cfg.cfg_transparent_tcp;
    env_domains = cfg.cfg_domains;
    env_review_domains = cfg.cfg_review_domains;
    env_unix_sockets = cfg.cfg_unix_sockets;
    env_allow_upstream_proxy = cfg.cfg_allow_upstream_proxy;
    env_dangerously_allow_all_unix_sockets =
      Option.value cfg.cfg_dangerously_allow_all_unix_sockets ~default:false;
    env_allow_local_binding = cfg.cfg_allow_local_binding;
    env_managed_allowed_domains_only = managed_allowed_domains_only }

(* apply_environment_policy: attachment settings compose with
   controller restrictions; neither side drops the other's review
   selectors or denials, socket/upstream grants need both sides,
   either explicit local-binding denial wins. *)
let apply_environment_policy policy cfg =
  let review_domains =
    List.fold_left
      (fun acc pattern ->
        if
          List.exists
            (fun existing -> lower existing = lower pattern)
            acc
        then acc
        else acc @ [ pattern ])
      cfg.cfg_review_domains policy.env_review_domains
  in
  let inherited_denials =
    Option.value (config_denied_domains cfg) ~default:[]
  in
  let cfg =
    { cfg with
      cfg_transparent_tcp = cfg.cfg_transparent_tcp || policy.env_transparent_tcp;
      cfg_review_domains = review_domains;
      cfg_domains = policy.env_domains }
  in
  let cfg =
    List.fold_left
      (fun cfg domain ->
        upsert_domain_permission cfg domain Deny_domain Dm.normalize_host)
      cfg inherited_denials
  in
  let inherited_allow_all =
    Option.value cfg.cfg_dangerously_allow_all_unix_sockets
      ~default:(cfg.cfg_unix_sockets = None)
  in
  let inherited_sockets =
    collapse_socket_entries (Option.value cfg.cfg_unix_sockets ~default:[])
  in
  let owner_sockets =
    collapse_socket_entries (Option.value policy.env_unix_sockets ~default:[])
  in
  let has_deny entries =
    List.exists (fun (_, p) -> p = Deny_socket) entries
  in
  let inherited_permits_all = inherited_allow_all && not (has_deny inherited_sockets) in
  let owner_permits_all =
    policy.env_dangerously_allow_all_unix_sockets && not (has_deny owner_sockets)
  in
  let effective =
    List.filter
      (fun (path, permission) ->
        permission = Deny_socket || inherited_permits_all
        || List.assoc_opt path inherited_sockets = Some Allow_socket)
      owner_sockets
  in
  let effective =
    List.fold_left
      (fun acc (path, permission) ->
        if owner_permits_all || permission = Deny_socket then
          (path, permission) :: List.remove_assoc path acc
        else acc)
      effective inherited_sockets
  in
  { cfg with
    cfg_unix_sockets = (if effective = [] then None else Some effective);
    cfg_dangerously_allow_all_unix_sockets =
      Some (inherited_permits_all && owner_permits_all);
    cfg_allow_upstream_proxy =
      cfg.cfg_allow_upstream_proxy && policy.env_allow_upstream_proxy;
    cfg_allow_local_binding =
      (match (cfg.cfg_allow_local_binding, policy.env_allow_local_binding) with
       | Some controller, Some owner -> Some (controller && owner)
       | controller, owner ->
           (match controller with Some _ -> controller | None -> owner)) }

(* ---------- runtime settings / prepared route (proxy.rs) ---------- *)

type ca_trust_bundle = R.ca_trust_bundle

type runtime_settings = {
  settings_transparent_tcp : bool;
  settings_allow_local_binding : bool;
  settings_allow_unix_sockets : string list;
  settings_dangerously_allow_all_unix_sockets : bool;
  settings_mitm_ca_trust_bundle : ca_trust_bundle option;
}

(* from_config: MITM bundle only when mitm is on (external CA path
   vs managed bundle is the injected certs boundary); Windows
   zeroes the unix-socket arms. *)
let runtime_settings_from_config ~on_windows ~ca_bundle cfg =
  match ca_bundle cfg with
  | Error err -> Error err
  | Ok bundle ->
      Ok
        { settings_transparent_tcp = cfg.cfg_transparent_tcp;
          settings_allow_local_binding = config_allow_local_binding cfg;
          settings_allow_unix_sockets =
            (if on_windows then [] else config_allow_unix_sockets cfg);
          settings_dangerously_allow_all_unix_sockets =
            (not on_windows)
            && Option.value cfg.cfg_dangerously_allow_all_unix_sockets
                 ~default:false;
          settings_mitm_ca_trust_bundle = bundle }

type managed_network_sandbox_context = R.managed_network_sandbox_context

let default_managed_network_sandbox_context : managed_network_sandbox_context =
  { R.context_transparent_tcp = false;
    R.context_loopback_ports = [];
    R.context_allow_local_binding = false;
    R.context_allow_unix_sockets = [];
    R.context_dangerously_allow_all_unix_sockets = false }

(* Serde shape: camelCase, transparentTcp skipped when false,
   every other field always present. *)
let managed_context_json (ctx : managed_network_sandbox_context) =
  let bool_json b = if b then "true" else "false" in
  let fields =
    (if ctx.R.context_transparent_tcp then
       [ "\"transparentTcp\":true" ]
     else [])
    @ [ Printf.sprintf "\"loopbackPorts\":[%s]"
          (String.concat ","
             (List.map string_of_int ctx.R.context_loopback_ports));
        Printf.sprintf "\"allowLocalBinding\":%s"
          (bool_json ctx.R.context_allow_local_binding);
        Printf.sprintf "\"allowUnixSockets\":[%s]"
          (String.concat ","
             (List.map (fun p -> Printf.sprintf "%S" p)
                ctx.R.context_allow_unix_sockets));
        Printf.sprintf "\"dangerouslyAllowAllUnixSockets\":%s"
          (bool_json ctx.R.context_dangerously_allow_all_unix_sockets) ]
  in
  "{" ^ String.concat "," fields ^ "}"

type ca_bundle_source = R.ca_bundle_source
type prepared_network_route = R.prepared_network_route
type prepared_managed_network = {
  prepared_env : env;
  prepared_sandbox_context : prepared_network_route;
}

let prepared_route_from_portable_context portable : prepared_network_route =
  { R.route_portable = portable; R.route_ca_bundle = R.Ca_controller_environment }

let prepared_route_of_context portable : prepared_network_route =
  { R.route_portable = portable; R.route_ca_bundle = R.Ca_none }

let into_sandbox_inputs = R.into_sandbox_inputs

(* ---------- proxy runtime / local proxy / handle shapes ---------- *)

type proxy_runtime =
  | Listeners_runtime of string list (* spawned task descriptors *)
  | Shared_ingress_runtime of string (* restricting SID *)

let runtime_restricting_sid = function
  | Listeners_runtime _ -> None
  | Shared_ingress_runtime sid -> Some sid

type environment_proxy = {
  env_proxy_addrs : socket_addr * socket_addr;
  env_proxy_runtime : proxy_runtime;
}

(* WindowsProxyIngress is process-shared: every builder gets the
   same ingress object, so a later SOCKS upgrade (ensure_socks_
   listener) is visible through earlier proxies' socks_addr();
   only the active route is per-proxy.  ingress_socks_active
   mirrors active_socks_addr: present only while the SOCKS task
   runs, not merely reserved/configured. *)
type windows_ingress_shared = {
  ingress_http_addr : socket_addr;
  mutable ingress_socks_addr : socket_addr;
  mutable ingress_socks_active : bool;
}

type windows_shared_runtime = {
  windows_ingress : windows_ingress_shared;
  mutable active_route_sid : string option;
}

type reserved_listeners = {
  mutable reserved_http : socket_addr option;
  mutable reserved_socks : socket_addr option;
}

let reserved_listeners_new http socks =
  { reserved_http = Some http; reserved_socks = socks }

let take_http reserved =
  let taken = reserved.reserved_http in
  reserved.reserved_http <- None;
  taken

let take_socks reserved =
  let taken = reserved.reserved_socks in
  reserved.reserved_socks <- None;
  taken

type local_network_proxy = {
  local_http_addr : socket_addr;
  local_socks_addr : socket_addr;
  local_socks_enabled : bool;
  local_socks5_udp_enabled : bool;
  mutable local_runtime_settings : runtime_settings;
  local_reserved_listeners : reserved_listeners option;
  local_managed_proxy_routing : N.managed_proxy_routing;
  local_environment_proxies : (string * environment_proxy) list ref;
  local_windows_runtime : windows_shared_runtime option;
}

let local_http_addr local = local.local_http_addr
let local_managed_proxy_routing local = local.local_managed_proxy_routing

let local_socks_addr ~on_windows local =
  if on_windows then
    match local.local_windows_runtime with
    | Some runtime -> runtime.windows_ingress.ingress_socks_addr
    | None -> local.local_socks_addr
  else local.local_socks_addr

let local_runtime_settings local = local.local_runtime_settings
let local_allow_local_binding local =
  (local_runtime_settings local).settings_allow_local_binding

let local_allow_unix_sockets local =
  (local_runtime_settings local).settings_allow_unix_sockets

let local_dangerously_allow_all_unix_sockets local =
  (local_runtime_settings local).settings_dangerously_allow_all_unix_sockets

(* LocalNetworkProxy PartialEq: addrs (effective socks), routing
   and the runtime-settings snapshot; reserved listeners and
   environment proxies do not participate. *)
let local_proxy_equal ~on_windows left right =
  left.local_http_addr = right.local_http_addr
  && local_socks_addr ~on_windows left = local_socks_addr ~on_windows right
  && left.local_managed_proxy_routing = right.local_managed_proxy_routing
  && local_runtime_settings left = local_runtime_settings right

type execution_scope = {
  scope_environment_id : string;
  scope_execution_id : string;
  scope_attribution_token : string;
  scope_environment_policy : environment_network_policy option;
  scope_state_id : int;
}

(* ---------- injected host boundary ---------- *)

type host_block_decision =
  | Host_allowed
  | Host_blocked of string (* reason.as_str *)

type policy_request = {
  request_host : string;
  request_port : int;
  request_environment_id : string option;
  request_execution_id : string option;
}

type network_decision =
  | Decision_allow
  | Decision_deny of string
  | Decision_deny_with_source of string * string

type proxy_ops = { op_warn : string -> unit;
op_set_blocked_request_observer : int -> string option -> unit; op_current_cfg_with_provenance :
int -> (network_proxy_config * bool * string, string) result;
op_current_cfg : int -> (network_proxy_config, string) result;
op_state_local_binding_policy : int -> local_binding_policy;
op_state_environment_id : int -> string option; op_audit_metadata : int -> string;
op_ca_bundle : network_proxy_config -> (ca_trust_bundle option, string) result;
op_reserve_ephemeral_listeners : bool -> (socket_addr * socket_addr option, string) result;
op_bind_listener : socket_addr -> (socket_addr, string) result; op_windows_shared_ingress :
socket_addr -> socket_addr -> bool -> (windows_ingress_shared, string) result;
op_convert_reserved_listener : socket_addr -> (unit, string) result;
op_spawn_listener_task : string -> unit; op_cancel_listeners : string list -> unit;
op_wait_listeners : string list -> (unit, string) result;
op_shutdown_listeners : string list -> unit; op_register_windows_route : string option -> string;
op_unix_socket_permissions_supported : unit -> bool;
op_bind_credential_broker_environment : int -> string -> env -> (unit, string) result;
op_credential_broker_config_revision : int -> int;
op_add_allowed_domain : int -> string -> (unit, string) result;
op_add_denied_domain : int -> string -> (unit, string) result;
op_mask_local_aws_credentials : env -> string option -> env;
op_virtualize_child_credentials : env -> string option -> env;
op_virtualize_snapshot_credentials : env -> string option -> env;
op_restore_child_credentials : env -> string list -> env * string list;
op_restore_and_disable_child_credentials : env -> string list -> env * string list;
op_virtualize_brokered_text : string -> env -> string * bool;
op_restore_brokered_text : string -> string * bool; op_child_credential_alias_matches :
string -> string -> string -> string option -> bool; op_mask_process_output :
(string * string) list -> string -> string -> string option;
op_mask_context_text : string -> string option -> string option;
op_redact_context_blocks : string list -> string option -> string list option;
op_context_text_replacement : string option -> string option -> string option;
op_handle_unmasked_credentials : env -> string -> (env, string) result;
op_credential_broker_environment : env -> string;
op_credential_broker_environment_for_text : string -> env -> string;
op_credential_broker_source_matches_text : string -> string -> string -> bool;
op_credential_broker_sources_allowed : string -> string -> env -> (string -> bool) -> bool;
op_remote_output_policy : int -> string * int; op_create_environment_listeners :
string -> bool -> socket_addr -> ((socket_addr * socket_addr) * proxy_runtime, string) result;
op_build_policy_state : network_proxy_config -> string -> string -> (string, string) result;
op_config_state_new : network_proxy_config -> string -> string ->
(network_proxy_config, string) result;
op_replace_config_state : int -> network_proxy_config -> (unit, string) result;
op_replace_policy_state : int -> string -> (unit, string) result;
op_register_execution : string -> string -> string -> (unit, string) result;
op_unregister_execution : string -> unit; op_revoke_execution_file_credentials : string -> unit;
op_for_execution_token : string -> bool; op_prepare_credential_file :
string -> string -> string list -> (string option, string) result;
op_lifetime_changed : unit -> bool; op_lifetime_closed : unit -> bool;
op_decider_decide : string -> policy_request -> network_decision;
op_host_blocked_with_local_binding :
string -> int -> bool option -> string -> (host_block_decision, string) result;
op_from_effective_config : network_proxy_config -> (network_proxy_config, string) result;
op_absolutize_ca_path : string -> (string, string) result; }

let default_proxy_ops = { op_warn = (fun _ -> ());
op_set_blocked_request_observer = (fun _ _ -> ()); op_current_cfg_with_provenance =
(fun _ -> Ok (default_network_proxy_config, false, "linux"));
op_current_cfg = (fun _ -> Ok default_network_proxy_config);
op_state_local_binding_policy = (fun _ -> Default_false); op_state_environment_id = (fun _ -> None);
op_audit_metadata = (fun _ -> ""); op_ca_bundle = (fun _ -> Ok None);
op_reserve_ephemeral_listeners = (fun socks ->
Ok (addr "127.0.0.1" 0, if socks then Some (addr "127.0.0.1" 0) else None));
op_bind_listener = (fun a -> Ok a);
op_windows_shared_ingress = (fun http socks reserve ->
Ok { ingress_http_addr = http; ingress_socks_addr = socks;
ingress_socks_active = reserve });
op_convert_reserved_listener = (fun _ -> Ok ()); op_spawn_listener_task = (fun _ -> ());
op_cancel_listeners = (fun _ -> ()); op_wait_listeners = (fun _ -> Ok ());
op_shutdown_listeners = (fun _ -> ()); op_register_windows_route = (fun _ -> "sid");
op_unix_socket_permissions_supported = (fun () -> false);
op_bind_credential_broker_environment = (fun _ _ _ -> Ok ());
op_credential_broker_config_revision = (fun _ -> 0); op_add_allowed_domain = (fun _ _ -> Ok ());
op_add_denied_domain = (fun _ _ -> Ok ()); op_mask_local_aws_credentials = (fun env _ -> env);
op_virtualize_child_credentials = (fun env _ -> env);
op_virtualize_snapshot_credentials = (fun env _ -> env);
op_restore_child_credentials = (fun env cmd -> (env, cmd));
op_restore_and_disable_child_credentials = (fun env cmd -> (env, cmd));
op_virtualize_brokered_text = (fun text _ -> (text, false));
op_restore_brokered_text = (fun text -> (text, false));
op_child_credential_alias_matches = (fun _ _ _ _ -> false);
op_mask_process_output = (fun _ _ _ -> None); op_mask_context_text = (fun text _ -> Some text);
op_redact_context_blocks = (fun blocks _ -> Some blocks);
op_context_text_replacement = (fun _ _ -> None);
op_handle_unmasked_credentials = (fun env _ -> Ok env);
op_credential_broker_environment = (fun _ -> "");
op_credential_broker_environment_for_text = (fun _ _ -> "");
op_credential_broker_source_matches_text = (fun _ _ _ -> false);
op_credential_broker_sources_allowed = (fun _ _ _ _ -> false);
op_remote_output_policy = (fun _ -> ("", 0)); op_create_environment_listeners = (fun _ socks_enabled fallback_socks ->
Ok ((addr "127.0.0.1" 0,
if socks_enabled then addr "127.0.0.1" 0 else fallback_socks),
Listeners_runtime []));
op_build_policy_state = (fun _ _ _ -> Ok ""); op_config_state_new = (fun cfg _ _ -> Ok cfg);
op_replace_config_state = (fun _ _ -> Ok ()); op_replace_policy_state = (fun _ _ -> Ok ());
op_register_execution = (fun _ _ _ -> Ok ()); op_unregister_execution = (fun _ -> ());
op_revoke_execution_file_credentials = (fun _ -> ()); op_for_execution_token = (fun _ -> true);
op_prepare_credential_file = (fun _ _ _ -> Ok None); op_lifetime_changed = (fun () -> false);
op_lifetime_closed = (fun () -> false); op_decider_decide = (fun _ _ -> Decision_allow);
op_host_blocked_with_local_binding = (fun _ _ _ _ -> Ok Host_allowed);
op_from_effective_config = (fun cfg -> Ok cfg); op_absolutize_ca_path = (fun path -> Ok path) }

type network_proxy = {
  proxy_state_id : int;
  proxy_policy_decider : string option;
  proxy_execution_scope : execution_scope option;
  proxy_local_runtime : local_network_proxy option;
  proxy_ops : proxy_ops;
}

(* NetworkProxy Debug: only the local addrs, non-exhaustive. *)
let network_proxy_debug ~on_windows proxy =
  let local =
    match proxy.proxy_local_runtime with
    | None -> "None"
    | Some local ->
        Printf.sprintf "Some((%s, %s))"
          (addr_to_string local.local_http_addr)
          (addr_to_string (local_socks_addr ~on_windows local))
  in
  Printf.sprintf "NetworkProxy { local: %s, .. }" local

(* NetworkProxy PartialEq: both local compares locals, both
   executor-only compares state identity, mixed is unequal. *)
let network_proxy_equal ~on_windows left right =
  match (left.proxy_local_runtime, right.proxy_local_runtime) with
  | Some l, Some r -> local_proxy_equal ~on_windows l r
  | None, None -> left.proxy_state_id = right.proxy_state_id
  | _ -> false

let local_runtime proxy = proxy.proxy_local_runtime

let require_local_runtime proxy =
  match proxy.proxy_local_runtime with
  | Some local -> Ok local
  | None -> Error N.require_local_runtime_error

let credential_environment_id proxy =
  match proxy.proxy_execution_scope with
  | Some scope -> Some scope.scope_environment_id
  | None -> proxy.proxy_ops.op_state_environment_id proxy.proxy_state_id

(* ---------- config.rs resolve_runtime / clamp_bind_addrs ---------- *)

let is_loopback_ip = N.is_loopback_ip
let is_ipv4_literal host =
  match String.split_on_char '.' host with
  | [ a; b; c; d ] ->
      List.for_all
        (fun part ->
          part <> ""
          && String.for_all (fun ch -> ch >= '0' && ch <= '9') part
          && (match int_of_string_opt part with
              | Some n -> n <= 255
              | None -> false))
        [ a; b; c; d ]
  | _ -> false

(* IpAddr::V6 parse shape: hex groups separated by single
   colons, at most one "::" compression, optional trailing
   IPv4.  A scheme URL ("http://127.0.0.1:43128") is not an
   unbracketed IPv6 literal; treating every colon-bearing
   string as one silently dropped configured proxy ports to
   the defaults (unit-test round 11). *)
let is_ipv6_literal host =
  let is_hex_group group =
    group <> "" && String.length group <= 4
    && String.for_all
         (fun ch ->
           (ch >= '0' && ch <= '9')
           || (ch >= 'a' && ch <= 'f')
           || (ch >= 'A' && ch <= 'F'))
         group
  in
  if not (String.contains host ':') then false
  else
    let groups = String.split_on_char ':' host in
    let empty = List.length (List.filter (fun g -> g = "") groups) in
    let non_empty = List.filter (fun g -> g <> "") groups in
    let compression =
      let rec count i acc =
        if i + 1 >= String.length host then acc
        else if host.[i] = ':' && host.[i + 1] = ':' then
          count (i + 2) (acc + 1)
        else count (i + 1) acc
      in
      count 0 0
    in
    compression <= 1
    && List.for_all
         (fun group -> is_hex_group group || is_ipv4_literal group)
         non_empty
    && (match List.rev non_empty with
        | last :: _ when String.contains last '.' ->
            List.for_all is_hex_group
              (List.filter (fun g -> g <> last) non_empty)
        | _ -> true)
    && (if compression = 1 then
          List.length non_empty <= 7 && empty >= 1
        else List.length groups = 8 && empty = 0)

let is_ip_literal host = is_ipv4_literal host || is_ipv6_literal host

(* parse_host_port: unbracketed IPv6 first, then URL-like host/port,
   then the fallback (scheme/userinfo/path stripped, bracketed
   IPv6, single-colon host:port).  URL-parser-invalid ports fall
   through to the fallback, which substitutes the default port. *)
let parse_host_port url default_port =
  let trimmed = trim url in
  if trimmed = "" then
    Error (Printf.sprintf "missing host in network proxy address: %s" url)
  else if not (starts_with "[" trimmed) && is_ipv6_literal trimmed
  then Ok (trimmed, default_port)
  else
    let without_scheme =
      match String.split_on_char '/' trimmed with
      | _ -> (
          let rec find i =
            if i + 2 < String.length trimmed
               && String.sub trimmed i 3 = "://"
            then Some i
            else if i + 2 < String.length trimmed then find (i + 1)
            else None
          in
          match find 0 with
          | Some i -> String.sub trimmed (i + 3) (String.length trimmed - i - 3)
          | None -> trimmed)
    in
    let host_port =
      match String.split_on_char '/' without_scheme with
      | first :: _ -> first
      | [] -> without_scheme
    in
    let host_port =
      match String.rindex_opt host_port '@' with
      | Some i -> String.sub host_port (i + 1) (String.length host_port - i - 1)
      | None -> host_port
    in
    if starts_with "[" host_port then
      match String.index_opt host_port ']' with
      | Some end_ ->
          let host = String.sub host_port 1 (end_ - 1) in
          if host = "" then
            Error (Printf.sprintf "missing host in network proxy address: %s" url)
          else
            let rest =
              String.sub host_port (end_ + 1)
                (String.length host_port - end_ - 1)
            in
            let port =
              if starts_with ":" rest then
                Option.value
                  (int_of_string_opt
                     (String.sub rest 1 (String.length rest - 1)))
                  ~default:default_port
              else default_port
            in
            Ok (host, port)
      | None -> Ok (host_port, default_port)
    else
      let colons =
        String.fold_left (fun n ch -> if ch = ':' then n + 1 else n) 0 host_port
      in
      if colons = 1 then
        match String.rindex_opt host_port ':' with
        | Some i ->
            let host = String.sub host_port 0 i in
            if host = "" then
              Error
                (Printf.sprintf "missing host in network proxy address: %s" url)
            else
              let port =
                Option.value
                  (int_of_string_opt
                     (String.sub host_port (i + 1)
                        (String.length host_port - i - 1)))
                  ~default:default_port
              in
              Ok (host, port)
        | None -> Ok (host_port, default_port)
      else if host_port = "" then
        Error (Printf.sprintf "missing host in network proxy address: %s" url)
      else Ok (host_port, default_port)

let resolve_addr url default_port =
  match parse_host_port url default_port with
  | Error err -> Error err
  | Ok (host, port) ->
      let host =
        if lower host = "localhost" then "127.0.0.1" else host
      in
      if is_ip_literal host then Ok (addr host port)
      else Ok (addr "127.0.0.1" port)

let clamp_non_loopback ~warn addr allow_non_loopback name =
  if is_loopback_ip addr.R.ip then addr
  else if allow_non_loopback then begin
    warn
      (Printf.sprintf "DANGEROUS: %s listening on non-loopback address %s"
         name (addr_to_string addr));
    addr
  end
  else begin
    warn
      (N.clamp_bind_warning ~name ~addr:(addr_to_string addr)
         ~port:addr.R.port
         ~override_setting_name:"dangerously_allow_non_loopback_proxy");
    { addr with R.ip = "127.0.0.1" }
  end

(* clamp_bind_addrs: per-addr clamp, then unix-socket proxying
   forces loopback even under the dangerous override. *)
let clamp_bind_addrs ~warn http_addr socks_addr cfg =
  let allow = cfg.cfg_dangerously_allow_non_loopback_proxy in
  let http_addr = clamp_non_loopback ~warn http_addr allow "HTTP proxy" in
  let socks_addr = clamp_non_loopback ~warn socks_addr allow "SOCKS5 proxy" in
  if
    config_allow_unix_sockets cfg = []
    && not (Option.value cfg.cfg_dangerously_allow_all_unix_sockets ~default:false)
  then (http_addr, socks_addr)
  else
    let clamp label a =
      if allow && not (is_loopback_ip a.R.ip) then begin
        warn
          (Printf.sprintf
             "unix socket proxying is enabled; ignoring \
              dangerously_allow_non_loopback_proxy and clamping %s proxy to \
              loopback"
             label);
        { a with R.ip = "127.0.0.1" }
      end
      else a
    in
    (clamp "HTTP" http_addr, clamp "SOCKS5" socks_addr)

let validate_unix_socket_allowlist_paths cfg executor_os =
  (* socket_path.rs via the request-policy copy (round 77):
     Windows drive, UNC, device and verbatim spellings are
     absolute for a Windows executor, either syntax for a
     legacy executor without OS metadata, and only the
     Unix-style spelling for Linux/macOS; the error carries
     the Platform Debug name exactly as config.rs renders
     it. *)
  let convention, platform_debug =
    match executor_os with
    | "linux" ->
        (Codex_network_proxy_request_policy.Posix_convention, "Linux")
    | "macos" ->
        (Codex_network_proxy_request_policy.Posix_convention, "Macos")
    | "windows" ->
        ( Codex_network_proxy_request_policy.Windows_convention,
          "Windows" )
    | _ ->
        ( Codex_network_proxy_request_policy.Unknown_convention,
          "Unknown" )
  in
  let rec go index = function
    | [] -> Ok ()
    | path :: rest ->
        if
          Codex_network_proxy_request_policy.socket_path_is_absolute
            convention path
          && not (String.contains path '\000')
        then go (index + 1) rest
        else
          Error
            (Printf.sprintf
               "invalid network.allow_unix_sockets[%d]: expected a \
                NUL-free absolute path for %s, got %S"
               index platform_debug path)
  in
  go 0 (config_allow_unix_sockets cfg)

let resolve_runtime ~warn cfg executor_os =
  match validate_unix_socket_allowlist_paths cfg executor_os with
  | Error err -> Error err
  | Ok () -> (
      match resolve_addr cfg.cfg_proxy_url 3128 with
      | Error err ->
          Error (Printf.sprintf "invalid network.proxy_url: %s: %s" cfg.cfg_proxy_url err)
      | Ok http_addr -> (
          match resolve_addr cfg.cfg_socks_url 8081 with
          | Error err ->
              Error
                (Printf.sprintf "invalid network.socks_url: %s: %s"
                   cfg.cfg_socks_url err)
          | Ok socks_addr ->
              Ok (clamp_bind_addrs ~warn http_addr socks_addr cfg)))

(* ---------- ManagedProxyLaunch ---------- *)

type managed_proxy_launch = {
  launch_state_id : int;
  launch_platform_roots : string;
}

(* local: compile policy keeping platform roots; state-build
   failure is wrapped, from_static_config is the ops boundary. *)
let managed_proxy_launch_local ~build_state cfg =
  match build_state cfg with
  | Error err -> Error (N.build_state_error err)
  | Ok state_id ->
      Ok { launch_state_id = state_id; launch_platform_roots = "platform" }

let managed_proxy_launch_of_state state_id =
  { launch_state_id = state_id; launch_platform_roots = "platform" }

(* ---------- NetworkProxyBuilder ---------- *)

type network_proxy_builder = {
  builder_state_id : int option;
  builder_platform_roots : string;
  builder_http_addr : socket_addr option;
  builder_socks_addr : socket_addr option;
  builder_managed_by_codex : bool;
  builder_reserve_listeners : bool;
  builder_managed_proxy_routing : N.managed_proxy_routing;
  builder_policy_decider : string option;
  builder_blocked_request_observer : string option;
  builder_ops : proxy_ops;
}

let builder_default ops =
  { builder_state_id = None;
    builder_platform_roots = "platform";
    builder_http_addr = None;
    builder_socks_addr = None;
    builder_managed_by_codex = true;
    builder_reserve_listeners = false;
    builder_managed_proxy_routing = N.managed_proxy_routing_default;
    builder_policy_decider = None;
    builder_blocked_request_observer = None;
    builder_ops = ops }

let builder_state builder state_id = { builder with builder_state_id = Some state_id }
let builder_http_addr builder a = { builder with builder_http_addr = Some a }
let builder_socks_addr builder a = { builder with builder_socks_addr = Some a }
let builder_managed_by_codex builder managed =
  { builder with builder_managed_by_codex = managed }

let builder_reserve_listeners builder =
  { builder with builder_reserve_listeners = true }

let builder_managed_proxy_routing builder routing =
  { builder with builder_managed_proxy_routing = routing }

let builder_policy_decider builder decider =
  { builder with builder_policy_decider = Some decider }

let builder_policy_decider_arc = builder_policy_decider
let builder_blocked_request_observer builder observer =
  { builder with builder_blocked_request_observer = Some observer }

let builder_blocked_request_observer_arc = builder_blocked_request_observer

(* build_for_executor: policy/callbacks stay on the controller;
   no local runtime, no observer installation, no CA load. *)
let build_for_executor builder =
  match builder.builder_state_id with
  | None -> Error missing_state_error
  | Some state_id ->
      Ok
        { proxy_state_id = state_id;
          proxy_policy_decider = builder.builder_policy_decider;
          proxy_execution_scope = None;
          proxy_local_runtime = None;
          proxy_ops = builder.builder_ops }

let build ~on_windows builder =
  let ops = builder.builder_ops in
  match builder.builder_state_id with
  | None -> Error missing_state_error
  | Some state_id -> (
      ops.op_set_blocked_request_observer state_id
        builder.builder_blocked_request_observer;
      match ops.op_current_cfg_with_provenance state_id with
      | Error err -> Error err
      | Ok (current_cfg, _brokerage, executor_os) ->
          let current_cfg =
            local_binding_resolved_config
              (ops.op_state_local_binding_policy state_id)
              current_cfg
          in
          let current_cfg =
            if on_windows then
              { current_cfg with
                cfg_dangerously_allow_all_unix_sockets = Some false;
                cfg_unix_sockets = None }
            else current_cfg
          in
          (* Windows computes runtime settings before listener
             selection; other platforms after.  The settings value
             is the same either way, so one computation here keeps
             the observable order of CA-bundle errors ahead of
             reservation only on Windows -- registered. *)
          let settings_result =
            if on_windows then
              match
                runtime_settings_from_config ~on_windows
                  ~ca_bundle:ops.op_ca_bundle current_cfg
              with
              | Ok settings -> Ok (Some settings)
              | Error err -> Error err
            else Ok None
          in
          match settings_result with
          | Error err -> Error err
          | Ok windows_settings -> (
              let selection =
                if builder.builder_managed_by_codex then
                  match resolve_runtime ~warn:ops.op_warn current_cfg executor_os with
                  | Error err -> Error err
                  | Ok (runtime_http, runtime_socks) ->
                      if
                        on_windows
                        && builder.builder_managed_proxy_routing
                           = N.Shared_ingress
                      then
                        let managed_http, managed_socks =
                          clamp_bind_addrs ~warn:ops.op_warn runtime_http
                            runtime_socks current_cfg
                        in
                        match
                          ops.op_windows_shared_ingress managed_http
                            managed_socks current_cfg.cfg_enable_socks5
                        with
                        | Error err -> Error err
                        | Ok ingress ->
                            Ok
                              ( ingress.ingress_http_addr,
                                ingress.ingress_socks_addr, None,
                                Some
                                  { windows_ingress = ingress;
                                    active_route_sid = None } )
                      else
                        match
                          ops.op_reserve_ephemeral_listeners
                            current_cfg.cfg_enable_socks5
                        with
                        | Error err ->
                            Error
                              (Printf.sprintf "%s: %s" N.reserve_managed_context
                                 err)
                        | Ok (http_addr, socks_listener) ->
                            let socks_addr =
                              Option.value socks_listener ~default:runtime_socks
                            in
                            Ok
                              ( http_addr, socks_addr,
                                Some
                                  (reserved_listeners_new http_addr
                                     socks_listener),
                                None )
                else
                  match resolve_runtime ~warn:ops.op_warn current_cfg executor_os with
                  | Error err -> Error err
                  | Ok (runtime_http, runtime_socks) ->
                      Ok
                        ( Option.value builder.builder_http_addr
                            ~default:runtime_http,
                          Option.value builder.builder_socks_addr
                            ~default:runtime_socks,
                          None, None )
              in
              match selection with
              | Error err -> Error err
              | Ok (requested_http, requested_socks, reserved, windows_runtime) ->
                  let http_addr, socks_addr =
                    clamp_bind_addrs ~warn:ops.op_warn requested_http
                      requested_socks current_cfg
                  in
                  let reservation =
                    if
                      builder.builder_reserve_listeners && reserved = None
                      && not builder.builder_managed_by_codex
                    then
                      match ops.op_bind_listener http_addr with
                      | Error err ->
                          Error
                            (Printf.sprintf "%s: %s" N.reserve_http_context err)
                      | Ok http_listener -> (
                          if current_cfg.cfg_enable_socks5 then
                            match ops.op_bind_listener socks_addr with
                            | Error err ->
                                Error
                                  (Printf.sprintf "%s: %s"
                                     N.reserve_socks_context err)
                            | Ok socks_listener ->
                                Ok
                                  ( http_listener, socks_listener,
                                    Some
                                      (reserved_listeners_new http_listener
                                         (Some socks_listener)) )
                          else
                            Ok
                              ( http_listener, socks_addr,
                                Some
                                  (reserved_listeners_new http_listener None) ))
                    else Ok (http_addr, socks_addr, reserved)
                  in
                  match reservation with
                  | Error err -> Error err
                  | Ok (http_addr, socks_addr, reserved) -> (
                      let settings_result =
                        match windows_settings with
                        | Some settings -> Ok settings
                        | None ->
                            runtime_settings_from_config ~on_windows
                              ~ca_bundle:ops.op_ca_bundle current_cfg
                      in
                      match settings_result with
                      | Error err -> Error err
                      | Ok settings ->
                          Ok
                            { proxy_state_id = state_id;
                              proxy_policy_decider =
                                builder.builder_policy_decider;
                              proxy_execution_scope = None;
                              proxy_local_runtime =
                                Some
                                  { local_http_addr = http_addr;
                                    local_socks_addr = socks_addr;
                                    local_socks_enabled =
                                      current_cfg.cfg_enable_socks5;
                                    local_socks5_udp_enabled =
                                      current_cfg.cfg_enable_socks5_udp;
                                    local_runtime_settings = settings;
                                    local_reserved_listeners = reserved;
                                    local_managed_proxy_routing =
                                      builder.builder_managed_proxy_routing;
                                    local_environment_proxies = ref [];
                                    local_windows_runtime = windows_runtime };
                              proxy_ops = ops })))

let build_standalone ~on_windows builder =
  build ~on_windows { builder with builder_managed_by_codex = false }

let builder () = builder_default default_proxy_ops

(* ---------- NetworkProxy delegations (proxy.rs) ---------- *)

let network_proxy_restricting_sid ~on_windows proxy environment_id =
  if not on_windows then None
  else
    match proxy.proxy_local_runtime with
    | None -> None
    | Some local -> (
        match environment_id with
        | Some id ->
            List.assoc_opt id !(local.local_environment_proxies)
            |> Option.map (fun p -> runtime_restricting_sid p.env_proxy_runtime)
            |> Option.join
        | None -> (
            match local.local_windows_runtime with
            | Some runtime -> runtime.active_route_sid
            | None -> None))

let current_cfg proxy = proxy.proxy_ops.op_current_cfg proxy.proxy_state_id

let bind_credential_broker_environment proxy cache_id environment =
  proxy.proxy_ops.op_bind_credential_broker_environment proxy.proxy_state_id
    cache_id environment

let credential_broker_config_revision proxy =
  proxy.proxy_ops.op_credential_broker_config_revision proxy.proxy_state_id

let add_allowed_domain proxy host =
  proxy.proxy_ops.op_add_allowed_domain proxy.proxy_state_id host

let add_denied_domain proxy host =
  proxy.proxy_ops.op_add_denied_domain proxy.proxy_state_id host

let child_credential_alias_matches proxy key value snapshot_value environment_id =
  let environment_id =
    match environment_id with
    | Some _ -> environment_id
    | None ->
        Option.map
          (fun scope -> scope.scope_environment_id)
          proxy.proxy_execution_scope
  in
  proxy.proxy_ops.op_child_credential_alias_matches key value snapshot_value
    environment_id

let restore_brokered_credentials proxy env command =
  proxy.proxy_ops.op_restore_child_credentials env command

let restore_and_disable_brokered_credentials proxy env command =
  proxy.proxy_ops.op_restore_and_disable_child_credentials env command

let virtualize_brokered_text proxy text env =
  proxy.proxy_ops.op_virtualize_brokered_text text env

let restore_brokered_text proxy text =
  proxy.proxy_ops.op_restore_brokered_text text

let remote_output_policy proxy =
  proxy.proxy_ops.op_remote_output_policy proxy.proxy_state_id

(* Scoped masking family: a bound proxy refuses a conflicting
   caller environment; an unscoped proxy needs the caller to name
   one (mask_process_output) or passes None through (context). *)
let scope_conflict proxy environment_id =
  match (credential_environment_id proxy, environment_id) with
  | Some scope, Some requested -> scope <> requested
  | _ -> false

let mask_process_output proxy chunks environment_id unmatched =
  if scope_conflict proxy environment_id then None
  else
    match
      (match credential_environment_id proxy with
       | Some _ as scope -> scope
       | None -> environment_id)
    with
    | None -> None
    | Some id -> proxy.proxy_ops.op_mask_process_output chunks id unmatched

let mask_context_text_for_environment proxy text environment_id =
  if scope_conflict proxy environment_id then None
  else
    proxy.proxy_ops.op_mask_context_text text
      (match credential_environment_id proxy with
       | Some _ as scope -> scope
       | None -> environment_id)

let redact_context_blocks_for_environment proxy blocks environment_id =
  if scope_conflict proxy environment_id then None
  else
    proxy.proxy_ops.op_redact_context_blocks blocks
      (match credential_environment_id proxy with
       | Some _ as scope -> scope
       | None -> environment_id)

let context_text_replacement proxy text environment_id =
  let conflicting = scope_conflict proxy environment_id in
  proxy.proxy_ops.op_context_text_replacement
    (if conflicting then None else text)
    (match credential_environment_id proxy with
     | Some _ as scope -> scope
     | None -> environment_id)

let handle_unmasked_credentials proxy env mode =
  proxy.proxy_ops.op_handle_unmasked_credentials env mode

let credential_broker_environment proxy env =
  proxy.proxy_ops.op_credential_broker_environment env

let credential_broker_environment_for_text proxy text env =
  proxy.proxy_ops.op_credential_broker_environment_for_text text env

let credential_broker_source_matches_text proxy source source_value text =
  proxy.proxy_ops.op_credential_broker_source_matches_text source source_value
    text

let credential_broker_sources_allowed proxy value virtualized source_env
    is_allowed =
  proxy.proxy_ops.op_credential_broker_sources_allowed value virtualized
    source_env is_allowed

(* ---------- prepare_for_client / apply family ---------- *)

type environment_proxy_client = Sandboxed_process | Trusted_bridge

let environment_proxy_addrs ~on_windows proxy local environment_id client =
  match proxy.proxy_execution_scope with
  | Some scope when scope.scope_environment_id <> environment_id ->
      Error
        (Printf.sprintf
           "execution-scoped network proxy belongs to environment `%s`, not \
            `%s`"
           scope.scope_environment_id environment_id)
  | _ -> (
      match List.assoc_opt environment_id !(local.local_environment_proxies) with
      | Some existing ->
          let uses_shared =
            client = Sandboxed_process && local.local_windows_runtime <> None
          in
          if
            on_windows
            && not
                 (match (existing.env_proxy_runtime, uses_shared) with
                  | Shared_ingress_runtime _, true -> true
                  | Listeners_runtime _, false -> true
                  | _ -> false)
          then
            Error
              (Printf.sprintf
                 "network proxy for environment `%s` was prepared for a \
                  different client type"
                 environment_id)
          else Ok existing.env_proxy_addrs
      | None ->
          if
            on_windows && client = Sandboxed_process
            && local.local_windows_runtime <> None
          then
            match local.local_windows_runtime with
            | Some runtime when runtime.active_route_sid <> None ->
                let sid =
                  proxy.proxy_ops.op_register_windows_route
                    (Some environment_id)
                in
                let addrs =
                  (local.local_http_addr, local_socks_addr ~on_windows local)
                in
                local.local_environment_proxies :=
                  !(local.local_environment_proxies)
                  @ [ ( environment_id,
                        { env_proxy_addrs = addrs;
                          env_proxy_runtime = Shared_ingress_runtime sid } ) ];
                Ok addrs
            | _ -> Error "shared managed Windows proxy route is not running"
          else
            match
              proxy.proxy_ops.op_create_environment_listeners environment_id
                local.local_socks_enabled
                (local_socks_addr ~on_windows local)
            with
            | Error err -> Error err
            | Ok (addrs, runtime) ->
                local.local_environment_proxies :=
                  !(local.local_environment_proxies)
                  @ [ ( environment_id,
                        { env_proxy_addrs = addrs;
                          env_proxy_runtime = runtime } ) ];
                Ok addrs)

let prepare_for_client ~on_windows ~on_macos proxy env client environment_id =
  match require_local_runtime proxy with
  | Error err -> Error err
  | Ok local -> (
      let addrs_result =
        match environment_id with
        | Some id ->
            environment_proxy_addrs ~on_windows proxy local id client
        | None ->
            Ok (local.local_http_addr, local_socks_addr ~on_windows local)
      in
      match addrs_result with
      | Error err -> Error err
      | Ok (http_addr, socks_addr) ->
          let shared_socks_addr =
            if on_windows && client = Sandboxed_process then
              match local.local_windows_runtime with
              | Some runtime
                when runtime.windows_ingress.ingress_socks_active ->
                  Some runtime.windows_ingress.ingress_socks_addr
              | _ -> None
            else None
          in
          let socks_addr = Option.value shared_socks_addr ~default:socks_addr in
          let settings = local_runtime_settings local in
          let env =
            if client = Sandboxed_process then
              proxy.proxy_ops.op_mask_local_aws_credentials env
                (Option.map
                   (fun (b : ca_trust_bundle) -> b.R.bundle_path)
                   settings.settings_mitm_ca_trust_bundle)
            else env
          in
          let env =
            N.apply_proxy_env_overrides ~on_macos env
              ~http_addr:(addr_to_string http_addr)
              ~socks_addr:(addr_to_string socks_addr)
              ~socks_enabled:local.local_socks_enabled
              ~allow_local_binding:settings.settings_allow_local_binding
          in
          let env =
            match settings.settings_mitm_ca_trust_bundle with
            | Some bundle -> R.apply_ca_bundle_env ~on_windows env bundle
            | None -> env
          in
          let credential_env_id =
            match environment_id with
            | Some _ -> environment_id
            | None -> credential_environment_id proxy
          in
          let env =
            proxy.proxy_ops.op_virtualize_child_credentials env
              credential_env_id
          in
          let env =
            match proxy.proxy_execution_scope with
            | Some scope ->
                env_set env N.proxy_attribution_token_env_key
                  scope.scope_attribution_token
            | None -> env_remove env N.proxy_attribution_token_env_key
          in
          let expose_socks =
            local.local_socks_enabled || shared_socks_addr <> None
          in
          let loopback_ports =
            (http_addr :: if expose_socks then [ socks_addr ] else [])
            |> List.filter (fun a -> is_loopback_ip a.R.ip)
            |> List.map (fun a -> a.R.port)
            |> List.sort_uniq compare
          in
          let env =
            if not on_windows then env
            else if
              client = Sandboxed_process
              && local.local_windows_runtime <> None
            then
              env_set env N.windows_sandbox_proxy_ports_env_key
                (String.concat "," (List.map string_of_int loopback_ports))
            else env_remove env N.windows_sandbox_proxy_ports_env_key
          in
          let ca_bundle =
            match settings.settings_mitm_ca_trust_bundle with
            | None -> R.Ca_none
            | Some bundle -> (
                match proxy.proxy_ops.op_absolutize_ca_path bundle.R.bundle_path with
                | Ok path -> R.Ca_prepared (Some path)
                | Error err ->
                    proxy.proxy_ops.op_warn
                      (Printf.sprintf
                         "managed MITM CA trust bundle path is invalid: %s"
                         err);
                    R.Ca_none)
          in
          Ok
            ( env,
              { R.route_ca_bundle = ca_bundle;
                R.route_portable =
                  { R.context_loopback_ports = loopback_ports;
                    R.context_transparent_tcp =
                      settings.settings_transparent_tcp;
                    R.context_allow_local_binding =
                      settings.settings_allow_local_binding;
                    R.context_allow_unix_sockets =
                      settings.settings_allow_unix_sockets;
                    R.context_dangerously_allow_all_unix_sockets =
                      settings.settings_dangerously_allow_all_unix_sockets } }
            ))

let apply_to_env_for_optional_environment ~on_windows ~on_macos proxy env
    environment_id =
  match
    prepare_for_client ~on_windows ~on_macos proxy env Sandboxed_process
      environment_id
  with
  | Ok (env, _route) -> Ok env
  | Error err -> Error err

let apply_to_env ~on_windows ~on_macos proxy env =
  apply_to_env_for_optional_environment ~on_windows ~on_macos proxy env None

let apply_to_env_for_environment ~on_windows ~on_macos proxy env environment_id =
  apply_to_env_for_optional_environment ~on_windows ~on_macos proxy env
    (Some environment_id)

let apply_to_env_for_snapshot ~on_windows ~on_macos proxy env =
  match apply_to_env ~on_windows ~on_macos proxy env with
  | Error err -> Error err
  | Ok env ->
      Ok
        (proxy.proxy_ops.op_virtualize_snapshot_credentials env
           (credential_environment_id proxy))

let prepare_for_optional_environment ~on_windows ~on_macos proxy env
    environment_id =
  match
    prepare_for_client ~on_windows ~on_macos proxy env Sandboxed_process
      environment_id
  with
  | Error err -> Error err
  | Ok (env, route) ->
      Ok { prepared_env = env; prepared_sandbox_context = route }

let prepare_for_remote_environment ~on_windows ~on_macos proxy env
    environment_id =
  match
    prepare_for_client ~on_windows ~on_macos proxy env Trusted_bridge
      (Some environment_id)
  with
  | Error err -> Error err
  | Ok (env, route) ->
      Ok { prepared_env = env; prepared_sandbox_context = route }

(* ---------- remote_launch_config / remote_policy_decider ---------- *)

type remote_credential_masking =
  | Masking_disabled
  | Masking_built_in_only
  | Masking_with_configured_providers

type remote_launch_config = {
  remote_proxy_config : network_proxy_config;
  remote_credential_masking_providers : (string * string) list option;
  remote_audit_metadata : string;
  remote_environment_id : string option;
  remote_execution_id : string option;
  remote_policy_decision_timeout_ms : int option;
}

(* remote_launch_config: masking opt-in gates, broker-only legacy
   detection by structural comparison against a reconstructed
   broker-only config, brokerage stripping, environment-policy
   composition, local-binding resolution and the two ensures, in
   upstream order. *)
let remote_launch_config proxy local_binding_policy credential_masking =
  match
    proxy.proxy_ops.op_current_cfg_with_provenance proxy.proxy_state_id
  with
  | Error err -> Error err
  | Ok (config, brokerage_created_default_allowlist, _executor_os) ->
      let credential_masking =
        config.cfg_enabled && config.cfg_credential_broker
        && (match credential_masking with
            | Masking_disabled -> false
            | Masking_built_in_only -> config.cfg_credential_providers = []
            | Masking_with_configured_providers -> true)
      in
      if
        credential_masking
        && (config.cfg_dangerously_allow_plaintext_credential_injection
            || config.cfg_mitm_hooks <> [] || config.cfg_mitm_ca <> None)
      then
        Error
          "executor credential masking does not support plaintext injection, \
           MITM hooks, or external CAs"
      else
        let broker_only_config =
          { default_network_proxy_config with
            cfg_enabled = config.cfg_enabled;
            cfg_allow_local_binding =
              (match config.cfg_allow_local_binding with
               | Some false -> Some false
               | _ -> None);
            cfg_credential_providers = config.cfg_credential_providers;
            cfg_credential_broker_openai_host =
              config.cfg_credential_broker_openai_host;
            cfg_credential_broker_context =
              config.cfg_credential_broker_context;
            cfg_dangerously_allow_plaintext_credential_injection =
              config.cfg_dangerously_allow_plaintext_credential_injection }
        in
        let broker_only_config =
          set_credential_broker_enabled broker_only_config true
        in
        let broker_only_config =
          set_allowed_domains broker_only_config [ "*" ]
        in
        let broker_only_config =
          if
            not
              (Option.value config.cfg_dangerously_allow_all_unix_sockets
                 ~default:false)
          then
            { broker_only_config with
              cfg_dangerously_allow_all_unix_sockets =
                config.cfg_dangerously_allow_all_unix_sockets }
          else broker_only_config
        in
        let broker_only_config =
          match config.cfg_unix_sockets with
          | Some [] ->
              { broker_only_config with cfg_unix_sockets = config.cfg_unix_sockets }
          | _ -> broker_only_config
        in
        let broker_only =
          brokerage_created_default_allowlist && config = broker_only_config
        in
        let environment_policy =
          Option.bind proxy.proxy_execution_scope (fun scope ->
              scope.scope_environment_policy)
        in
        let config =
          if config.cfg_credential_broker then
            let config =
              { config with
                cfg_enabled =
                  config.cfg_enabled && ((not broker_only) || credential_masking);
                cfg_credential_broker = false;
                cfg_dangerously_allow_plaintext_credential_injection = false }
            in
            if
              config.cfg_mitm && config.cfg_mitm_hooks = []
              && config.cfg_mitm_ca = None
            then { config with cfg_mitm = false }
            else config
          else config
        in
        let config =
          match environment_policy with
          | Some policy -> apply_environment_policy policy config
          | None -> config
        in
        let config =
          { config with
            cfg_allow_local_binding =
              Some (local_binding_resolve local_binding_policy config) }
        in
        if environment_policy <> None && not config.cfg_enabled then
          Error "environment network policy requires an enabled executor proxy"
        else if
          config.cfg_enabled && local_binding_policy = Require_true
          && not (config_allow_local_binding config)
        then
          Error
            "MXC cannot enforce allow_local_binding=false: native \
             host-loopback access is bidirectional; use true or a different \
             sandbox backend"
        else
          (* RemoteNetworkProxyConfig carries provider rules only
             inside the masking opt-in; the transported proxy
             config itself never retains them (unit-test round
             11: a custom-provider launch with masking off
             equals the built-in launch). *)
          let masking_providers = config.cfg_credential_providers in
          let config = { config with cfg_credential_providers = [] } in
          match proxy.proxy_ops.op_from_effective_config config with
          | Error err -> Error err
          | Ok remote_config ->
              let environment_id, execution_id =
                match proxy.proxy_execution_scope with
                | Some scope ->
                    (Some scope.scope_environment_id, Some scope.scope_execution_id)
                | None -> (None, None)
              in
              Ok
                { remote_proxy_config = remote_config;
                  remote_credential_masking_providers =
                    (if credential_masking then Some masking_providers
                     else None);
                  remote_audit_metadata =
                    proxy.proxy_ops.op_audit_metadata proxy.proxy_state_id;
                  remote_environment_id = environment_id;
                  remote_execution_id = execution_id;
                  remote_policy_decision_timeout_ms = None }

(* remote_policy_decider: None without scope, live attribution or
   decider; the returned callback stamps environment/execution,
   denies on lifetime end, and re-checks host policy after a
   controller Allow whenever attachment policy applies or the
   baseline said NotAllowed. *)
let remote_policy_decider proxy allow_local_binding =
  match proxy.proxy_execution_scope with
  | None -> None
  | Some scope ->
      if not (proxy.proxy_ops.op_for_execution_token scope.scope_attribution_token)
      then None
      else
        match proxy.proxy_policy_decider with
        | None -> None
        | Some decider ->
            let environment_policy_applies =
              scope.scope_environment_policy <> None
            in
            Some
              (fun request ->
                let request =
                  { request with
                    request_environment_id = Some scope.scope_environment_id;
                    request_execution_id = Some scope.scope_execution_id }
                in
                if proxy.proxy_ops.op_lifetime_changed () then
                  Decision_deny N.reason_not_allowed
                else
                  let host_decision =
                    match
                      proxy.proxy_ops.op_host_blocked_with_local_binding
                        request.request_host request.request_port
                        (Some allow_local_binding) "RequireAllowlist"
                    with
                    | Ok Host_allowed when not environment_policy_applies ->
                        Ok Host_allowed
                    | Ok Host_allowed
                    | Ok (Host_blocked "not_allowed") ->
                        (match
                           proxy.proxy_ops.op_decider_decide decider request
                         with
                         | Decision_allow -> (
                             match
                               proxy.proxy_ops
                                 .op_host_blocked_with_local_binding
                                 request.request_host request.request_port
                                 (Some allow_local_binding) "Approved"
                             with
                             | Ok blocked -> Ok blocked
                             | Error err -> Error (`Message err))
                         | decision -> Error (`Decision decision))
                    | Ok (Host_blocked _ as blocked) -> Ok blocked
                    | Error err -> Error (`Message err)
                  in
                  (* Biased select: a lifetime change racing the
                     evaluation wins over a late Allow; re-check
                     after evaluation, fail-closed. *)
                  if proxy.proxy_ops.op_lifetime_changed () then
                    Decision_deny N.reason_not_allowed
                  else
                    match host_decision with
                    | Ok Host_allowed -> Decision_allow
                    | Ok (Host_blocked reason) ->
                        Decision_deny_with_source (reason, "BaselinePolicy")
                    | Error (`Decision decision) -> decision
                    | Error (`Message err) ->
                        proxy.proxy_ops.op_warn
                          (Printf.sprintf
                             "failed to evaluate controller network policy: %s"
                             err);
                        Decision_deny_with_source
                          (N.reason_not_allowed, "BaselinePolicy"))

(* ---------- validate / replace / run / handle ---------- *)

let validate_config_update current_cfg next =
  let checks =
    [ (next.cfg_enabled = current_cfg.cfg_enabled,
       "cannot update network.enabled on a running proxy");
      (next.cfg_proxy_url = current_cfg.cfg_proxy_url,
       "cannot update network.proxy_url on a running proxy");
      (next.cfg_socks_url = current_cfg.cfg_socks_url,
       "cannot update network.socks_url on a running proxy");
      (next.cfg_enable_socks5 = current_cfg.cfg_enable_socks5,
       "cannot update network.enable_socks5 on a running proxy");
      (next.cfg_enable_socks5_udp = current_cfg.cfg_enable_socks5_udp,
       "cannot update network.enable_socks5_udp on a running proxy") ]
  in
  match List.find_opt (fun (ok, _) -> not ok) checks with
  | Some (_, message) -> Error message
  | None -> Ok ()

let replace_config_state ~on_windows proxy new_config =
  match require_local_runtime proxy with
  | Error err -> Error err
  | Ok local -> (
      match current_cfg proxy with
      | Error err -> Error err
      | Ok current -> (
          match validate_config_update current new_config with
          | Error err -> Error err
          | Ok () -> (
              let config =
                local_binding_resolved_config
                  (proxy.proxy_ops.op_state_local_binding_policy
                     proxy.proxy_state_id)
                  new_config
              in
              match
                runtime_settings_from_config ~on_windows
                  ~ca_bundle:proxy.proxy_ops.op_ca_bundle config
              with
              | Error err -> Error err
              | Ok settings -> (
                  match
                    proxy.proxy_ops.op_replace_config_state
                      proxy.proxy_state_id new_config
                  with
                  | Error err -> Error err
                  | Ok () ->
                      local.local_runtime_settings <- settings;
                      Ok ()))))

let replace_policy ~on_windows proxy config constraints executor_os =
  if proxy.proxy_local_runtime = None then
    match proxy.proxy_ops.op_build_policy_state config constraints executor_os with
    | Error err -> Error err
    | Ok policy -> proxy.proxy_ops.op_replace_policy_state proxy.proxy_state_id policy
  else
    match proxy.proxy_ops.op_config_state_new config constraints executor_os with
    | Error err -> Error err
    | Ok new_config -> replace_config_state ~on_windows proxy new_config

type network_proxy_handle = {
  mutable handle_runtime : proxy_runtime option;
  mutable handle_proxy : network_proxy option;
  mutable handle_environment_proxies :
    (string * environment_proxy) list ref option;
  mutable handle_windows_active_route : windows_shared_runtime option;
  handle_ops : proxy_ops;
}

let handle_noop ops =
  { handle_runtime = None;
    handle_proxy = None;
    handle_environment_proxies = None;
    handle_windows_active_route = None;
    handle_ops = ops }

let handle_windows_shared proxy sid runtime environment_proxies =
  { handle_runtime = Some (Shared_ingress_runtime sid);
    handle_proxy = Some proxy;
    handle_environment_proxies = Some environment_proxies;
    handle_windows_active_route = Some runtime;
    handle_ops = proxy.proxy_ops }

let handle_proxy handle = handle.handle_proxy

(* stop_runtimes: clear the Windows active route, take every
   environment runtime, stop all before awaiting any. *)
let stop_runtimes handle =
  (match handle.handle_windows_active_route with
   | Some runtime ->
       runtime.active_route_sid <- None;
       handle.handle_windows_active_route <- None
   | None -> ());
  let environments =
    match handle.handle_environment_proxies with
    | Some proxies ->
        let taken = !proxies in
        proxies := [];
        handle.handle_environment_proxies <- None;
        taken
    | None -> []
  in
  let runtimes =
    (match handle.handle_runtime with
     | Some runtime ->
         handle.handle_runtime <- None;
         [ runtime ]
     | None -> [])
    @ List.map (fun (_, p) -> p.env_proxy_runtime) environments
  in
  List.filter_map
    (function
      | Listeners_runtime tasks ->
          handle.handle_ops.op_cancel_listeners tasks;
          Some tasks
      | Shared_ingress_runtime _ -> None)
    runtimes

let handle_shutdown handle =
  List.iter handle.handle_ops.op_shutdown_listeners (stop_runtimes handle);
  Ok ()

let handle_wait handle =
  let result =
    match handle.handle_runtime with
    | Some (Listeners_runtime tasks) -> handle.handle_ops.op_wait_listeners tasks
    | Some (Shared_ingress_runtime _) -> Ok () (* pending upstream *)
    | None -> Ok ()
  in
  match handle_shutdown handle with
  | Error err -> Error err
  | Ok () -> result

let handle_drop handle = ignore (stop_runtimes handle)

(* run: local-runtime and execution-scope refusals, disabled is a
   noop handle, macOS-only unix-socket warning, Windows shared
   route registration, reserved listeners convert before either
   task spawns, SOCKS task only when enabled. *)
let run ~on_windows proxy =
  match require_local_runtime proxy with
  | Error err -> Error err
  | Ok local ->
      if proxy.proxy_execution_scope <> None then
        Error N.already_running_error
      else
        match current_cfg proxy with
        | Error err -> Error err
        | Ok cfg ->
            if not cfg.cfg_enabled then begin
              proxy.proxy_ops.op_warn N.disabled_skip_warning;
              Ok (handle_noop proxy.proxy_ops)
            end
            else begin
              if
                (not on_windows)
                && not (proxy.proxy_ops.op_unix_socket_permissions_supported ())
              then proxy.proxy_ops.op_warn N.unix_socket_platform_warning;
              match
                if on_windows then local.local_windows_runtime else None
              with
              | Some runtime ->
                  if runtime.active_route_sid <> None then
                    Error N.windows_route_already_running_error
                  else
                    let sid = proxy.proxy_ops.op_register_windows_route None in
                    runtime.active_route_sid <- Some sid;
                    Ok
                      (handle_windows_shared proxy sid runtime
                         local.local_environment_proxies)
              | None -> (
                  let convert context taken =
                    match taken with
                    | None -> Ok None
                    | Some listener -> (
                        match
                          proxy.proxy_ops.op_convert_reserved_listener listener
                        with
                        | Ok () -> Ok (Some listener)
                        | Error err ->
                            Error (Printf.sprintf "%s: %s" context err))
                  in
                  let http_taken =
                    Option.bind local.local_reserved_listeners take_http
                  in
                  let socks_taken =
                    Option.bind local.local_reserved_listeners take_socks
                  in
                  match convert N.convert_reserved_http_context http_taken with
                  | Error err -> Error err
                  | Ok http_listener -> (
                      match
                        convert N.convert_reserved_socks_context socks_taken
                      with
                      | Error err -> Error err
                      | Ok socks_listener ->
                          let http_task =
                            match http_listener with
                            | Some _ -> "http:reserved"
                            | None ->
                                "http:" ^ addr_to_string local.local_http_addr
                          in
                          proxy.proxy_ops.op_spawn_listener_task http_task;
                          let tasks =
                            if cfg.cfg_enable_socks5 then begin
                              let socks_task =
                                match socks_listener with
                                | Some _ -> "socks5:reserved"
                                | None ->
                                    "socks5:"
                                    ^ addr_to_string local.local_socks_addr
                              in
                              proxy.proxy_ops.op_spawn_listener_task socks_task;
                              [ http_task; socks_task ]
                            end
                            else [ http_task ]
                          in
                          Ok
                            { handle_runtime =
                                Some (Listeners_runtime tasks);
                              handle_proxy = Some proxy;
                              handle_environment_proxies =
                                Some local.local_environment_proxies;
                              handle_windows_active_route = None;
                              handle_ops = proxy.proxy_ops }))
            end

(* start_managed: build then run, stage-wrapped errors. *)
let start_managed ~on_windows ops launch routing policy_decider
    blocked_request_observer =
  let builder =
    { (builder_default ops) with
      builder_state_id = Some launch.launch_state_id;
      builder_platform_roots = launch.launch_platform_roots;
      builder_managed_by_codex = true;
      builder_managed_proxy_routing = routing;
      builder_policy_decider = policy_decider;
      builder_blocked_request_observer = blocked_request_observer }
  in
  match build ~on_windows builder with
  | Error err -> Error (N.start_managed_build_error err)
  | Ok proxy -> (
      match run ~on_windows proxy with
      | Error err -> Error (N.start_managed_run_error err)
      | Ok handle -> Ok (proxy, handle))

(* ---------- proxy/execution_scope.rs ---------- *)

let execution_scope_drop ops scope =
  ops.op_unregister_execution scope.scope_attribution_token

(* wait_for_remote_policy_deciders: scoped waits for lifetime
   close; unscoped stays pending (modeled as the flag). *)
let wait_for_remote_policy_deciders proxy =
  match proxy.proxy_execution_scope with
  | Some _ -> proxy.proxy_ops.op_lifetime_closed ()
  | None -> false

let for_execution proxy environment_id execution_id attribution_token
    environment_policy fallback_policy_decider =
  if proxy.proxy_execution_scope <> None then
    Error "cannot scope an execution-scoped network proxy"
  else
    match
      proxy.proxy_ops.op_register_execution attribution_token environment_id
        execution_id
    with
    | Error err -> Error err
    | Ok () ->
        let policy_decider =
          match proxy.proxy_policy_decider with
          | Some _ as existing -> existing
          | None -> fallback_policy_decider
        in
        let policy_decider =
          match environment_policy with
          | Some policy when policy.env_managed_allowed_domains_only -> None
          | _ -> policy_decider
        in
        Ok
          { proxy with
            proxy_policy_decider = policy_decider;
            proxy_execution_scope =
              Some
                { scope_environment_id = environment_id;
                  scope_execution_id = execution_id;
                  scope_attribution_token = attribution_token;
                  scope_environment_policy = environment_policy;
                  scope_state_id = proxy.proxy_state_id } }

let revoke_credential_files proxy =
  match proxy.proxy_execution_scope with
  | Some scope ->
      proxy.proxy_ops.op_revoke_execution_file_credentials
        scope.scope_attribution_token
  | None -> ()

let prepare_credential_file proxy contents extraction https_routes =
  match proxy.proxy_execution_scope with
  | None -> Error "credential files require an execution-scoped proxy"
  | Some scope ->
      if
        not
          (proxy.proxy_ops.op_for_execution_token scope.scope_attribution_token)
      then Error "credential file execution has ended"
      else
        proxy.proxy_ops.op_prepare_credential_file contents extraction
          https_routes

(* ---------- deepened registry (round 12) ---------- *)
let deepened = List.map (fun name -> ("network-proxy/src/proxy.rs", name))
[ "local"; "from"; "default"; "state"; "http_addr"; "socks_addr";
"managed_by_codex"; "reserve_listeners"; "managed_proxy_routing";
"policy_decider"; "policy_decider_arc"; "blocked_request_observer";
"build_for_executor"; "build_standalone"; "build"; "from_config";
"from_portable_context"; "into_sandbox_inputs"; "from";
"network_proxy_restricting_sid"; "wait"; "stop"; "http_addr";
"managed_proxy_routing"; "socks_addr"; "allow_local_binding";
"allow_unix_sockets"; "dangerously_allow_all_unix_sockets";
"runtime_settings"; "builder"; "start_managed"; "local_runtime";
"require_local_runtime"; "network_proxy_restricting_sid";
"current_cfg"; "bind_credential_broker_environment";
"credential_broker_config_revision"; "remote_launch_config";
"remote_policy_decider"; "add_allowed_domain"; "add_denied_domain";
"prepare_for_client"; "apply_to_env"; "apply_to_env_for_snapshot";
"child_credential_alias_matches"; "restore_brokered_credentials";
"restore_and_disable_brokered_credentials"; "virtualize_brokered_text"; "remote_output_policy";
"mask_process_output"; "mask_context_text_for_environment";
"redact_context_blocks_for_environment"; "context_text_replacement";
"credential_environment_id"; "handle_unmasked_credentials"; "credential_broker_environment";
"credential_broker_environment_for_text"; "credential_broker_source_matches_text";
"credential_broker_sources_allowed"; "restore_brokered_text"; "apply_to_env_for_environment";
"apply_to_env_for_optional_environment";
"prepare_for_optional_environment"; "prepare_for_remote_environment";
"environment_proxy_addrs"; "validate_config_update"; "replace_policy";
"replace_config_state"; "run"; "noop"; "windows_shared"; "proxy";
"wait"; "shutdown"; "stop_runtimes"; "drop" ] @ List.map
(fun name -> ("network-proxy/src/proxy/execution_scope.rs", name))
[ "drop"; "wait_for_remote_policy_deciders"; "for_execution";
"revoke_credential_files"; "prepare_credential_file" ] @ List.map
(fun name -> ("network-proxy/src/environment_policy.rs", name))
[ "environment_policy_from_config"; "apply_environment_policy" ] @ List.map
(fun name -> ("network-proxy/src/config.rs", name))
[ "allow_local_binding"; "allow_unix_sockets"; "allowed_domains";
"denied_domains"; "set_credential_broker_enabled"; "set_allowed_domains"; "set_denied_domains";
"upsert_domain_permission"; "resolve_runtime"; "clamp_bind_addrs" ] @ List.map
(fun name -> ("network-proxy/src/runtime.rs", name)) [ "resolve"; "resolved_config" ]
let deepened_count = List.length deepened
