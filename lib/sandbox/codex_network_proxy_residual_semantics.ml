(* Completeness deepening round 6 (sandbox): plan-only /
   network-proxy residual (2026-12-24).

   Census at d4e47f60 vs upstream 52baeae: rounds 1-4 closed the
   245 registered plan bodies (remaining plan-only 0) and round 5
   closed the profile/certs/config exact-name residual, but a
   fresh exact-name census of network-proxy/src (845 non-test fn
   occurrences, inline #[cfg(test)] modules stripped) still found
   57 occurrences / 56 unique names with no executable body under
   the upstream name: proxy.rs 32, credential_broker.rs 15,
   windows_proxy_ingress.rs 7, policy.rs 2, state.rs 1
   (mask_process_output occurs in both proxy.rs and
   credential_broker.rs; the proxy body is
   [proxy_mask_process_output] here to keep one OCaml namespace).
   Several existed only as renamed decision fragments
   (Codex_network_proxy windows_managed_listener_decision /
   listener_plan_of_builder, Codex_credential_broker_live_table
   virtualize_env / select_credentials cores).  This module
   transcribes the 57 bodies semantic 1:1 under upstream names,
   reusing those cores where they are the upstream callee.

   Host effects enter as injected inputs at the upstream call
   boundary (bind/convert/spawn/register/translate/mask hooks);
   reserve_loopback_ephemeral_listener(s) is the real Linux
   implementation (loopback bind, port 0).  Windows ingress /
   managed-listener and live listener/TLS/stream execution is
   NOT verified on this Linux host: platform_verified = false,
   not claimed executed.  macOS arms are decision tables via
   on_macos flags, likewise unverified here.

   ococ reuse: none applicable (no network proxy in ococ).
   Copy-style reuse inside occx: Codex_network_proxy env-key
   tables + apply_proxy_env_overrides, Codex_credential_broker_
   live_table broker state/select_credentials, Codex_domain_
   matcher normalize_host. *)

module N = Codex_network_proxy
module B = Codex_credential_broker_live_table
module Dm = Codex_domain_matcher

let platform_verified = false

type env = (string * string) list

let env_get env key = List.assoc_opt key env

let env_set env key value =
  if List.mem_assoc key env then
    List.map (fun (k, v) -> if k = key then (k, value) else (k, v)) env
  else env @ [ (key, value) ]

let env_remove env key = List.filter (fun (k, _) -> k <> key) env

let starts_with prefix s =
  let n = String.length prefix in
  String.length s >= n && String.sub s 0 n = prefix

let ends_with suffix s =
  let n = String.length suffix and m = String.length s in
  m >= n && String.sub s (m - n) n = suffix

let contains_sub s sub = B.contains_sub s sub

let trim = B.trim

(* ---------- socket addresses / listeners (proxy.rs) ---------- *)

type socket_addr = { ip : string; port : int }

let socket_addr_to_string addr =
  if contains_sub addr.ip ":" then
    Printf.sprintf "[%s]:%d" addr.ip addr.port
  else Printf.sprintf "%s:%d" addr.ip addr.port

(* IpAddr::is_loopback on the parsed address; a "127."
   prefix on a hostname or junk quad is not loopback
   (round 82 fail-open fix). *)
let is_loopback_ip ip =
  Codex_standalone_proxy_entry_semantics.is_loopback_ip ip

type listener = {
  listener_addr : socket_addr;
  listener_fd : Unix.file_descr option;
}

let close_listener listener =
  match listener.listener_fd with
  | Some fd -> ( try Unix.close fd with Unix.Unix_error _ -> () )
  | None -> ()

(* reserve_loopback_ephemeral_listener: real Linux bind of
   127.0.0.1:0 (std TcpListener::bind sets SO_REUSEADDR off
   Windows and listens with backlog 128). *)
let reserve_loopback_ephemeral_listener () =
  try
    let fd = Unix.socket Unix.PF_INET Unix.SOCK_STREAM 0 in
    Unix.setsockopt fd Unix.SO_REUSEADDR true;
    Unix.bind fd (Unix.ADDR_INET (Unix.inet_addr_loopback, 0));
    Unix.listen fd 128;
    let port =
      match Unix.getsockname fd with
      | Unix.ADDR_INET (_, port) -> port
      | Unix.ADDR_UNIX _ -> 0
    in
    Ok
      { listener_addr = { ip = "127.0.0.1"; port };
        listener_fd = Some fd }
  with Unix.Unix_error (err, _, _) ->
    Error
      (Printf.sprintf "bind loopback ephemeral port: %s"
         (Unix.error_message err))

type reserved_listener_set = {
  set_http_listener : listener;
  set_socks_listener : listener option;
}

let reserved_set_http_addr set = Ok set.set_http_listener.listener_addr

let reserved_set_socks_addr set default_addr =
  match set.set_socks_listener with
  | None -> Ok default_addr
  | Some listener -> Ok listener.listener_addr

(* reserve_loopback_ephemeral_listeners: HTTP first, SOCKS only
   when requested; contexts verbatim.  On SOCKS failure the HTTP
   listener is dropped upstream (closed here). *)
let reserve_loopback_ephemeral_listeners reserve_socks_listener =
  match reserve_loopback_ephemeral_listener () with
  | Error err -> Error ("reserve HTTP proxy listener: " ^ err)
  | Ok http_listener -> (
      if not reserve_socks_listener then
        Ok { set_http_listener = http_listener; set_socks_listener = None }
      else
        match reserve_loopback_ephemeral_listener () with
        | Error err ->
            close_listener http_listener;
            Error ("reserve SOCKS5 proxy listener: " ^ err)
        | Ok socks_listener ->
            Ok
              { set_http_listener = http_listener;
                set_socks_listener = Some socks_listener })

(* ReservedListeners: Mutex<Option<..>> per protocol; take is
   once-only and a poisoned mutex is recovered via into_inner
   (the value is still taken, poison is not cleared). *)
type reserved_listeners = {
  mutable reserved_http : listener option;
  mutable reserved_socks : listener option;
  mutable reserved_http_poisoned : bool;
  mutable reserved_socks_poisoned : bool;
}

let reserved_listeners_new http socks =
  { reserved_http = Some http;
    reserved_socks = socks;
    reserved_http_poisoned = false;
    reserved_socks_poisoned = false }

let take_http reserved =
  let taken = reserved.reserved_http in
  reserved.reserved_http <- None;
  taken

let take_socks reserved =
  let taken = reserved.reserved_socks in
  reserved.reserved_socks <- None;
  taken

let into_reserved_listeners set =
  reserved_listeners_new set.set_http_listener set.set_socks_listener

(* into_listeners is #[cfg(target_os = "windows")] upstream. *)
let into_listeners set = (set.set_http_listener, set.set_socks_listener)

(* windows_managed_loopback_addr: always 127.0.0.1:port, warning
   only when the requested ip is not loopback (a ::1 request is
   silently rewritten to IPv4 loopback). *)
let windows_managed_loopback_addr ~warn addr =
  if not (is_loopback_ip addr.ip) then
    warn
      (Printf.sprintf
         "managed Windows proxies must bind to loopback; clamping %s \
          to 127.0.0.1:%d"
         (socket_addr_to_string addr) addr.port);
  { ip = "127.0.0.1"; port = addr.port }

type bind_error_kind = Bind_addr_in_use | Bind_permission_denied | Bind_other

type bind_error = { bind_kind : bind_error_kind; bind_message : string }

(* reserve_windows_managed_listener (Windows arm, unverified):
   fixed non-zero port required; candidates are the requested
   port first, then the bounded range in order excluding it;
   AddrInUse/PermissionDenied advance, any other error aborts
   with context; a fallback port warns; exhaustion warns and
   falls back to an ephemeral loopback listener. *)
let reserve_windows_managed_listener ~bind ~warn ~fallback requested_addr
    (range_start, range_end) protocol =
  let requested_port = requested_addr.port in
  if requested_port = 0 then
    Error
      (Printf.sprintf
         "managed Windows %s proxy must use a fixed non-zero port"
         protocol)
  else
    let rec range_ports port acc =
      if port > range_end then List.rev acc
      else
        range_ports (port + 1)
          (if port = requested_port then acc else port :: acc)
    in
    let candidates = requested_port :: range_ports range_start [] in
    let rec attempt = function
      | [] ->
          warn
            (Printf.sprintf
               "managed Windows %s proxy port %d and preferred ports \
                %d-%d are unavailable; falling back to an ephemeral \
                loopback port"
               protocol requested_port range_start range_end);
          (match fallback () with
           | Ok listener -> Ok listener
           | Error err ->
               Error
                 (Printf.sprintf
                    "reserve fallback loopback Windows %s proxy \
                     listener: %s"
                    protocol err))
      | port :: rest -> (
          let addr = { requested_addr with port } in
          match bind addr with
          | Ok listener ->
              if port <> requested_port then
                warn
                  (Printf.sprintf
                     "managed Windows %s proxy port %d is unavailable; \
                      using bounded fallback port %d"
                     protocol requested_port port);
              Ok listener
          | Error { bind_kind = Bind_addr_in_use | Bind_permission_denied; _ }
            ->
              attempt rest
          | Error err ->
              Error
                (Printf.sprintf
                   "reserve managed Windows %s proxy listener on %s: %s"
                   protocol (socket_addr_to_string addr) err.bind_message))
    in
    attempt candidates

(* reserve_windows_managed_listeners: clamp both addrs first,
   HTTP (3128..=3159) before SOCKS (8081..=8112); SOCKS only
   when requested. *)
let reserve_windows_managed_listeners ~bind ~warn ~fallback http_addr
    socks_addr reserve_socks_listener =
  let http_addr = windows_managed_loopback_addr ~warn http_addr in
  let socks_addr = windows_managed_loopback_addr ~warn socks_addr in
  match
    reserve_windows_managed_listener ~bind ~warn ~fallback http_addr
      N.windows_managed_http_proxy_ports "HTTP"
  with
  | Error err -> Error err
  | Ok http_listener -> (
      if not reserve_socks_listener then
        Ok { set_http_listener = http_listener; set_socks_listener = None }
      else
        match
          reserve_windows_managed_listener ~bind ~warn ~fallback socks_addr
            N.windows_managed_socks_proxy_ports "SOCKS5"
        with
        | Error err ->
            close_listener http_listener;
            Error err
        | Ok socks_listener ->
            Ok
              { set_http_listener = http_listener;
                set_socks_listener = Some socks_listener })

let reserve_windows_managed_socks_listener ~bind ~warn ~fallback socks_addr =
  reserve_windows_managed_listener ~bind ~warn ~fallback
    (windows_managed_loopback_addr ~warn socks_addr)
    N.windows_managed_socks_proxy_ports "SOCKS5"

(* ---------- builder (proxy.rs) ---------- *)

type proxy_builder = {
  builder_has_state : bool;
  builder_managed_by_codex : bool;
  builder_reserve_listeners : bool;
  builder_blocked_request_observer : string option;
}

let blocked_request_observer_arc builder observer =
  { builder with builder_blocked_request_observer = Some observer }

(* build_standalone: configured local addresses, i.e. build()
   with managed_by_codex forced false (build itself is the
   already-transcribed listener-plan body). *)
let build_standalone ~build builder =
  build { builder with builder_managed_by_codex = false }

(* ---------- runtime settings / prepared route (proxy.rs) ---------- *)

type ca_trust_bundle = {
  bundle_path : string;
  bundle_startup_env_values : env;
}

type runtime_settings = {
  settings_transparent_tcp : bool;
  settings_allow_local_binding : bool;
  settings_allow_unix_sockets : string list;
  settings_dangerously_allow_all_unix_sockets : bool;
  settings_mitm_ca_trust_bundle : ca_trust_bundle option;
}

type managed_network_sandbox_context = {
  context_transparent_tcp : bool;
  context_loopback_ports : int list;
  context_allow_local_binding : bool;
  context_allow_unix_sockets : string list;
  context_dangerously_allow_all_unix_sockets : bool;
}

(* CaBundleSource: Prepared carries the path as to_str() saw it
   (None = non-UTF8 path). *)
type ca_bundle_source =
  | Ca_none
  | Ca_prepared of string option
  | Ca_controller_environment

type prepared_network_route = {
  route_portable : managed_network_sandbox_context;
  route_ca_bundle : ca_bundle_source;
}

(* into_sandbox_inputs: a prepared bundle is granted only when
   its path is still a managed MITM CA trust-bundle path; a
   controller route reads the bundle from the command env; a
   local route with no CA never picks one up from env. *)
let into_sandbox_inputs ~is_managed_mitm_ca_trust_bundle_path
    ~managed_mitm_ca_from_env route env =
  let bundle =
    match route.route_ca_bundle with
    | Ca_none -> None
    | Ca_prepared path ->
        (match path with
         | Some path when is_managed_mitm_ca_trust_bundle_path path ->
             Some path
         | _ -> None)
    | Ca_controller_environment -> managed_mitm_ca_from_env env
  in
  (route.route_portable, bundle)

type environment_proxy_client = Sandboxed_process | Trusted_bridge

type proxy_runtime_kind = Listeners_runtime of string | Shared_ingress_runtime of string

type environment_proxy = {
  environment_addrs : socket_addr * socket_addr;
  environment_runtime : proxy_runtime_kind;
}

type local_proxy = {
  local_http_addr : socket_addr;
  local_socks_addr : socket_addr;
  local_ingress_socks_addr : socket_addr option;
  local_socks_enabled : bool;
  local_socks5_udp_enabled : bool;
  mutable local_runtime_settings : runtime_settings;
  mutable local_runtime_settings_poisoned : bool;
  mutable local_environment_proxies : (string * environment_proxy) list;
  local_on_windows : bool;
  local_on_macos : bool;
  local_windows_runtime_present : bool;
  local_windows_active_socks_addr : socket_addr option;
  local_windows_route_active : bool;
}

(* runtime_settings(): RwLock read with poison recovery, cloned. *)
let runtime_settings local =
  let settings = local.local_runtime_settings in
  { settings with
    settings_allow_unix_sockets =
      List.map (fun s -> s) settings.settings_allow_unix_sockets }

let local_socks_addr_effective local =
  if local.local_on_windows then
    match local.local_ingress_socks_addr with
    | Some addr -> addr
    | None -> local.local_socks_addr
  else local.local_socks_addr

(* set_env_keys: insert every key with the same value, in order. *)
let set_env_keys env keys value =
  List.fold_left (fun env key -> env_set env key value) env keys

(* The CA arm of apply_proxy_env_overrides (the endpoint arm is
   Codex_network_proxy.apply_proxy_env_overrides): custom CA
   keys keep a non-empty command-scoped override that differs
   from both the managed path and the startup value; child-only
   keys are set only when absent (env_value semantics). *)
let apply_ca_bundle_env ~on_windows env bundle =
  let managed_path = bundle.bundle_path in
  let env =
    List.fold_left
      (fun env key ->
        match env_get env key with
        | Some value
          when value <> "" && value <> managed_path
               && env_get bundle.bundle_startup_env_values key <> Some value
          ->
            env
        | _ -> env_set env key managed_path)
      env N.custom_ca_env_keys
  in
  List.fold_left
    (fun env key ->
      match B.env_value ~on_windows env key with
      | Some _ -> env
      | None -> env_set env key managed_path)
    env N.child_only_ca_env_keys

(* ---------- NetworkProxy facade (proxy.rs) ---------- *)

type proxy_hooks = {
  hook_mask_local_aws_credentials : env -> string option -> env;
  hook_virtualize_child_credentials : env -> string option -> env;
  hook_virtualize_snapshot_credentials : env -> string option -> env;
  hook_restore_child_credentials : env -> string list -> env * string list;
  hook_restore_and_disable_child_credentials :
    env -> string list -> env * string list;
  hook_broker_snapshot : unit -> string * int;
  hook_mask_process_output :
    (string * string) list -> string -> string -> string option;
  hook_mask_context_text : string -> string option -> string option;
  hook_redact_context_blocks : string list -> string option -> string list option;
  hook_register_windows_route : string -> unit;
  hook_absolutize_ca_path : string -> (string, string) result;
  hook_warn : string -> unit;
}

type network_proxy = {
  proxy_local : local_proxy option;
  proxy_execution_scope : (string * string) option;
  (* (environment_id, attribution_token) *)
  proxy_state_environment_id : string option;
  proxy_hooks : proxy_hooks;
}

let credential_environment_id proxy =
  match proxy.proxy_execution_scope with
  | Some (environment_id, _) -> Some environment_id
  | None -> proxy.proxy_state_environment_id

(* environment_proxy_addrs: execution-scope mismatch refused;
   cached environment reused (Windows: client-type mismatch
   refused); Windows sandboxed clients register a shared-ingress
   route at the local addrs; otherwise dedicated listeners are
   created by the injected creator (reserve + spawn upstream,
   contexts at that boundary) and cached. *)
let environment_proxy_addrs ~create proxy local environment_id client =
  match proxy.proxy_execution_scope with
  | Some (scope_id, _) when scope_id <> environment_id ->
      Error
        (Printf.sprintf
           "execution-scoped network proxy belongs to environment `%s`, \
            not `%s`"
           scope_id environment_id)
  | _ -> (
      match List.assoc_opt environment_id local.local_environment_proxies with
      | Some existing ->
          let uses_shared_ingress =
            client = Sandboxed_process && local.local_windows_runtime_present
          in
          if
            local.local_on_windows
            && not
                 (match (existing.environment_runtime, uses_shared_ingress) with
                  | Shared_ingress_runtime _, true -> true
                  | Listeners_runtime _, false -> true
                  | _ -> false)
          then
            Error
              (Printf.sprintf
                 "network proxy for environment `%s` was prepared for a \
                  different client type"
                 environment_id)
          else Ok existing.environment_addrs
      | None ->
          if
            local.local_on_windows && client = Sandboxed_process
            && local.local_windows_runtime_present
          then
            if not local.local_windows_route_active then
              Error "shared managed Windows proxy route is not running"
            else begin
              proxy.proxy_hooks.hook_register_windows_route environment_id;
              let addrs =
                (local.local_http_addr, local_socks_addr_effective local)
              in
              local.local_environment_proxies <-
                local.local_environment_proxies
                @ [ ( environment_id,
                      { environment_addrs = addrs;
                        environment_runtime =
                          Shared_ingress_runtime environment_id } ) ];
              Ok addrs
            end
          else
            match create environment_id with
            | Error err -> Error err
            | Ok (addrs, runtime) ->
                local.local_environment_proxies <-
                  local.local_environment_proxies
                  @ [ (environment_id,
                       { environment_addrs = addrs;
                         environment_runtime = runtime }) ];
                Ok addrs)

type prepared_managed_network = {
  prepared_env : env;
  prepared_sandbox_context : prepared_network_route;
}

(* prepare_for_client: require local runtime; environment addrs
   or local addrs (Windows sandboxed: active shared SOCKS addr
   wins); sandboxed clients mask local AWS credentials before
   endpoint overrides; overrides + CA bundle; virtualize child
   credentials for environment_id or the scoped id; attribution
   token inserted from the execution scope, removed otherwise;
   loopback ports are the sorted/deduped loopback http (+socks
   when exposed) ports; Windows sandboxed+shared writes the
   comma-joined ports env key, other Windows clients remove it;
   portable context and CA source from the same settings
   snapshot (invalid bundle path warns and degrades to none). *)
let prepare_for_client ~create proxy env client environment_id =
  match proxy.proxy_local with
  | None -> Error N.require_local_runtime_error
  | Some local -> (
      let addrs_result =
        match environment_id with
        | Some id -> environment_proxy_addrs ~create proxy local id client
        | None ->
            Ok (local.local_http_addr, local_socks_addr_effective local)
      in
      match addrs_result with
      | Error err -> Error err
      | Ok (http_addr, socks_addr) ->
          let shared_socks_addr =
            if
              local.local_on_windows && client = Sandboxed_process
            then local.local_windows_active_socks_addr
            else None
          in
          let socks_addr =
            match shared_socks_addr with
            | Some addr -> addr
            | None -> socks_addr
          in
          let settings = runtime_settings local in
          let env =
            if client = Sandboxed_process then
              proxy.proxy_hooks.hook_mask_local_aws_credentials env
                (Option.map
                   (fun bundle -> bundle.bundle_path)
                   settings.settings_mitm_ca_trust_bundle)
            else env
          in
          let env =
            N.apply_proxy_env_overrides ~on_macos:local.local_on_macos env
              ~http_addr:(socket_addr_to_string http_addr)
              ~socks_addr:(socket_addr_to_string socks_addr)
              ~socks_enabled:local.local_socks_enabled
              ~allow_local_binding:settings.settings_allow_local_binding
          in
          let env =
            match settings.settings_mitm_ca_trust_bundle with
            | Some bundle ->
                apply_ca_bundle_env ~on_windows:local.local_on_windows env
                  bundle
            | None -> env
          in
          let credential_env_id =
            match environment_id with
            | Some _ -> environment_id
            | None -> credential_environment_id proxy
          in
          let env =
            proxy.proxy_hooks.hook_virtualize_child_credentials env
              credential_env_id
          in
          let env =
            match proxy.proxy_execution_scope with
            | Some (_, token) ->
                env_set env N.proxy_attribution_token_env_key token
            | None -> env_remove env N.proxy_attribution_token_env_key
          in
          let expose_socks_port =
            local.local_socks_enabled || shared_socks_addr <> None
          in
          let loopback_ports =
            (http_addr :: if expose_socks_port then [ socks_addr ] else [])
            |> List.filter (fun addr -> is_loopback_ip addr.ip)
            |> List.map (fun addr -> addr.port)
            |> List.sort_uniq compare
          in
          let env =
            if not local.local_on_windows then env
            else if
              client = Sandboxed_process
              && local.local_windows_runtime_present
            then
              env_set env N.windows_sandbox_proxy_ports_env_key
                (String.concat ","
                   (List.map string_of_int loopback_ports))
            else env_remove env N.windows_sandbox_proxy_ports_env_key
          in
          let ca_bundle =
            match settings.settings_mitm_ca_trust_bundle with
            | None -> Ca_none
            | Some bundle -> (
                match
                  proxy.proxy_hooks.hook_absolutize_ca_path bundle.bundle_path
                with
                | Ok path -> Ca_prepared (Some path)
                | Error err ->
                    proxy.proxy_hooks.hook_warn
                      (Printf.sprintf
                         "managed MITM CA trust bundle path is invalid: %s"
                         err);
                    Ca_none)
          in
          Ok
            ( env,
              { route_ca_bundle = ca_bundle;
                route_portable =
                  { context_loopback_ports = loopback_ports;
                    context_transparent_tcp =
                      settings.settings_transparent_tcp;
                    context_allow_local_binding =
                      settings.settings_allow_local_binding;
                    context_allow_unix_sockets =
                      settings.settings_allow_unix_sockets;
                    context_dangerously_allow_all_unix_sockets =
                      settings.settings_dangerously_allow_all_unix_sockets
                  } } ))

let apply_to_env_for_optional_environment ~create proxy env environment_id =
  match prepare_for_client ~create proxy env Sandboxed_process environment_id with
  | Ok (env, _route) -> Ok env
  | Error err -> Error err

let apply_to_env ~create proxy env =
  apply_to_env_for_optional_environment ~create proxy env None

let apply_to_env_for_environment ~create proxy env environment_id =
  apply_to_env_for_optional_environment ~create proxy env (Some environment_id)

(* apply_to_env_for_snapshot: apply_to_env first, then retain
   dummies even for proxy-bypassing destinations. *)
let apply_to_env_for_snapshot ~create proxy env =
  match apply_to_env ~create proxy env with
  | Error err -> Error err
  | Ok env ->
      Ok
        (proxy.proxy_hooks.hook_virtualize_snapshot_credentials env
           (credential_environment_id proxy))

let restore_brokered_credentials proxy env command =
  proxy.proxy_hooks.hook_restore_child_credentials env command

let restore_and_disable_brokered_credentials proxy env command =
  proxy.proxy_hooks.hook_restore_and_disable_child_credentials env command

type remote_output_policy = { policy_broker_id : string; policy_revision : int }

(* remote_output_policy: bind the controller check to this
   broker and its current revision. *)
let remote_output_policy proxy =
  let broker_id, revision = proxy.proxy_hooks.hook_broker_snapshot () in
  { policy_broker_id = broker_id; policy_revision = revision }

(* proxy_mask_process_output (proxy.rs mask_process_output): a
   bound proxy rejects a different environment; an unscoped
   proxy requires an explicit environment. *)
let proxy_mask_process_output proxy chunks environment_id unmatched =
  let scope = credential_environment_id proxy in
  match (scope, environment_id) with
  | Some scope_id, Some requested when scope_id <> requested -> None
  | _ -> (
      let effective =
        match scope with Some _ -> scope | None -> environment_id
      in
      match effective with
      | None -> None
      | Some id ->
          proxy.proxy_hooks.hook_mask_process_output chunks id unmatched)

let mask_context_text_for_environment proxy text environment_id =
  let scope = credential_environment_id proxy in
  match (scope, environment_id) with
  | Some scope_id, Some requested when scope_id <> requested -> None
  | _ ->
      let effective =
        match scope with Some _ -> scope | None -> environment_id
      in
      proxy.proxy_hooks.hook_mask_context_text text effective

let redact_context_blocks_for_environment proxy blocks environment_id =
  let scope = credential_environment_id proxy in
  match (scope, environment_id) with
  | Some scope_id, Some requested when scope_id <> requested -> None
  | _ ->
      let effective =
        match scope with Some _ -> scope | None -> environment_id
      in
      proxy.proxy_hooks.hook_redact_context_blocks blocks effective

(* prepare_for_remote_environment: TrustedBridge client (no AWS
   masking, no Windows shared-SOCKS/ports-env arms), always an
   explicit environment. *)
let prepare_for_remote_environment ~create proxy env environment_id =
  match
    prepare_for_client ~create proxy env Trusted_bridge (Some environment_id)
  with
  | Ok (env, route) ->
      Ok { prepared_env = env; prepared_sandbox_context = route }
  | Error err -> Error err

(* validate_config_update: listener-shaping fields are frozen on
   a running proxy, checked in upstream order. *)
type config_update_fields = {
  update_enabled : bool;
  update_proxy_url : string;
  update_socks_url : string;
  update_enable_socks5 : bool;
  update_enable_socks5_udp : bool;
}

let validate_config_update current next =
  let ensure same field =
    if same then Ok ()
    else
      Error
        (Printf.sprintf "cannot update network.%s on a running proxy" field)
  in
  match ensure (next.update_enabled = current.update_enabled) "enabled" with
  | Error err -> Error err
  | Ok () -> (
      match
        ensure (next.update_proxy_url = current.update_proxy_url) "proxy_url"
      with
      | Error err -> Error err
      | Ok () -> (
          match
            ensure (next.update_socks_url = current.update_socks_url)
              "socks_url"
          with
          | Error err -> Error err
          | Ok () -> (
              match
                ensure
                  (next.update_enable_socks5 = current.update_enable_socks5)
                  "enable_socks5"
              with
              | Error err -> Error err
              | Ok () ->
                  ensure
                    (next.update_enable_socks5_udp
                     = current.update_enable_socks5_udp)
                    "enable_socks5_udp")))

(* replace_policy: without a local runtime the policy state is
   built and swapped directly; with one, a full ConfigState is
   built and replace_config_state validates the update. *)
let replace_policy ~build_policy_state ~replace_state ~make_config_state
    ~replace_local proxy config constraints executor_os =
  if proxy.proxy_local = None then
    match build_policy_state config constraints executor_os with
    | Error err -> Error err
    | Ok policy -> replace_state policy
  else
    match make_config_state config constraints executor_os with
    | Error err -> Error err
    | Ok state -> replace_local state

(* stop_runtimes: Windows active route cleared first, environment
   proxies taken, then every runtime stopped (main runtime
   before environments; upstream environment order is HashMap
   order, unspecified) collecting only listener runtimes.
   Shared-ingress routes unregister by drop and yield nothing. *)
type proxy_handle = {
  mutable handle_runtime : proxy_runtime_kind option;
  mutable handle_environment_proxies :
    (string * environment_proxy) list option;
  mutable handle_windows_active_route : bool option;
}

let stop_runtime ~cancel = function
  | Listeners_runtime id ->
      cancel id;
      Some id
  | Shared_ingress_runtime _ -> None

let stop_runtimes ~cancel handle =
  (match handle.handle_windows_active_route with
   | Some _ -> handle.handle_windows_active_route <- None
   | None -> ());
  let environments =
    match handle.handle_environment_proxies with
    | Some proxies ->
        handle.handle_environment_proxies <- None;
        proxies
    | None -> []
  in
  let main_runtime =
    match handle.handle_runtime with
    | Some runtime ->
        handle.handle_runtime <- None;
        [ runtime ]
    | None -> []
  in
  main_runtime
  @ List.map (fun (_, proxy) -> proxy.environment_runtime) environments
  |> List.filter_map (stop_runtime ~cancel)

(* ---------- credential broker residual (credential_broker.rs) ---------- *)

type broker = {
  broker_state : B.broker_state;
  mutable broker_poisoned : bool;
  broker_on_windows : bool;
}

(* write_state: RwLock write guard, poison recovered. *)
let write_state broker = broker.broker_state

type provider_kind = Builtin_provider | Configured_provider

(* credential_provider_definitions: builtin github then openai
   (CREDENTIAL_PROVIDERS order), then configured providers in
   state order. *)
let credential_provider_definitions state =
  [ (Builtin_provider, "github"); (Builtin_provider, "openai") ]
  @ List.map
      (fun provider -> (Configured_provider, provider.B.provider_id))
      state.B.state_configured_providers

let env_key_matches broker candidate expected =
  B.env_key_matches ~on_windows:broker.broker_on_windows candidate expected

(* brokerable_credential_value: builtin values are trimmed,
   configured values are not; empty, dummy, or header-unusable
   values are not brokerable. *)
let brokerable_credential_value ~request_header_value broker env env_var
    provider_kind =
  match B.env_value ~on_windows:broker.broker_on_windows env env_var with
  | None -> None
  | Some raw ->
      let value =
        match provider_kind with
        | Builtin_provider -> trim raw
        | Configured_provider -> raw
      in
      if
        value <> "" && not (B.is_dummy_value broker.broker_state value)
        && request_header_value value <> None
      then Some value
      else None

(* virtualize_env_var: register the brokerable value, or the
   real value behind a carried dummy for the same provider/key;
   a changed dummy is rewritten across the child env before the
   canonical key is set.  No register result, no env change. *)
let virtualize_env_var ~request_header_value ~register
    ~replace_child_env_dummies broker env env_var provider_id provider_kind
    host_binding_label environment_id =
  let state = broker.broker_state in
  let previous_dummy =
    match B.env_value ~on_windows:broker.broker_on_windows env env_var with
    | Some value when B.is_dummy_value state value -> Some value
    | _ -> None
  in
  let real_value =
    match
      brokerable_credential_value ~request_header_value broker env env_var
        provider_kind
    with
    | Some value -> Some value
    | None -> (
        match previous_dummy with
        | None -> None
        | Some dummy ->
            List.find_map
              (fun record ->
                if
                  record.B.record_dummy_value = dummy
                  && record.B.record_provider_id = provider_id
                  && env_key_matches broker record.B.record_env_var env_var
                then Some record.B.record_real_value
                else None)
              state.B.state_credentials)
  in
  match real_value with
  | None -> env
  | Some real_value -> (
      match
        register env_var provider_id host_binding_label environment_id
          real_value env
      with
      | None -> env
      | Some dummy_value ->
          let env =
            match previous_dummy with
            | Some previous when previous <> dummy_value ->
                replace_child_env_dummies env [ (previous, dummy_value) ]
            | _ -> env
          in
          B.set_env_value ~on_windows:broker.broker_on_windows env env_var
            dummy_value)

type credential_source = {
  source_provider_id : string;
  source_provider_kind : provider_kind;
  source_env_vars : string list;
  source_host_binding_label : string;
}

(* discover_parent_credentials_for_environment: disabled is a
   no-op; owners observed from the parent env; for each active
   source var with a brokerable parent value, carried identities
   are left for virtualize reconciliation, and registration
   happens only when the child env carries the real value
   somewhere other than as the canonical value itself (exact,
   builtin-shaped embedded, or provider-embedded). *)
let discover_parent_credentials_for_environment ~request_header_value
    ~active_sources ~observe_owners ~has_carried_identity
    ~is_builtin_shaped ~contains_embedded_value ~register broker parent_env
    child_env environment_id =
  let state = write_state broker in
  if state.B.state_enabled then begin
    observe_owners parent_env;
    List.iter
      (fun source ->
        List.iter
          (fun env_var ->
            match
              brokerable_credential_value ~request_header_value broker
                parent_env env_var source.source_provider_kind
            with
            | None -> ()
            | Some real_value ->
                let carried =
                  List.exists
                    (fun record ->
                      env_key_matches broker record.B.record_env_var env_var
                      && record.B.record_provider_id
                         = source.source_provider_id
                      && record.B.record_real_value = real_value
                      && has_carried_identity record child_env)
                    state.B.state_credentials
                in
                if not carried then
                  let child_canonical =
                    B.env_value ~on_windows:broker.broker_on_windows
                      child_env env_var
                  in
                  if
                    child_canonical <> Some real_value
                    && List.exists
                         (fun (_, value) ->
                           value = real_value
                           || (is_builtin_shaped real_value
                               && contains_sub value real_value)
                           || contains_embedded_value source value real_value)
                         child_env
                  then
                    ignore
                      (register env_var source.source_provider_id
                         source.source_host_binding_label environment_id
                         real_value parent_env))
          source.source_env_vars)
      (active_sources child_env)
  end

type credential_environment = Child_environment | Snapshot_environment

(* restore with an upstream predicate: marker keys untouched;
   only canonical credential keys and exact alias keys are
   rewritten, dummy -> real for predicate-selected records that
   actually occur in the env. *)
let restore_child_env_filtered ~contains_embedded broker env should_restore =
  let state = broker.broker_state in
  let credentials =
    List.filter
      (fun record ->
        should_restore record
        && List.exists
             (fun (key, value) ->
               not (env_key_matches broker key B.credential_broker_active_env_key)
               && not (env_key_matches broker key B.brokered_credentials_env_key)
               && (value = record.B.record_dummy_value
                   || contains_embedded record value
                        record.B.record_dummy_value))
             env)
      state.B.state_credentials
  in
  List.map
    (fun (key, value) ->
      if
        env_key_matches broker key B.credential_broker_active_env_key
        || env_key_matches broker key B.brokered_credentials_env_key
      then (key, value)
      else
        let canonical =
          List.exists
            (fun record -> env_key_matches broker key record.B.record_env_var)
            state.B.state_credentials
        in
        let alias =
          List.exists
            (fun alias ->
              env_key_matches broker key alias.B.alias_env_var
              && value = alias.B.alias_dummy_value)
            state.B.state_aliases
        in
        if not canonical && not alias then (key, value)
        else
          ( key,
            List.fold_left
              (fun acc record ->
                B.replace_all acc ~from:record.B.record_dummy_value
                  ~into:record.B.record_real_value)
              value credentials ))
    env

(* virtualize_env destination arm: the reconciliation core is
   Codex_credential_broker_live_table.virtualize_env; only Child
   (not Snapshot) restores local-binding-bypass credentials to
   real when allow_local_binding, because those clients bypass
   the proxy for local destinations. *)
let virtualize_env_destination ~contains_embedded ~bypasses_local_binding
    broker env environment_id destination =
  let env = B.virtualize_env broker.broker_state env in
  if
    broker.broker_state.B.state_allow_local_binding
    && destination = Child_environment
  then
    restore_child_env_filtered ~contains_embedded broker env (fun record ->
        B.belongs_to_environment record environment_id
        && List.exists bypasses_local_binding (B.record_host_bindings record))
  else env

let virtualize_child_env_for_environment ~contains_embedded
    ~bypasses_local_binding broker env environment_id =
  virtualize_env_destination ~contains_embedded ~bypasses_local_binding
    broker env environment_id Child_environment

let virtualize_snapshot_env ~contains_embedded ~bypasses_local_binding broker
    env environment_id =
  virtualize_env_destination ~contains_embedded ~bypasses_local_binding
    broker env environment_id Snapshot_environment

(* restore_and_disable_child_env: restore only when enabled and
   the broker-active marker is "1"; both markers are removed
   unconditionally afterwards. *)
let restore_and_disable_child_env ~contains_embedded broker env _command =
  let env =
    if
      broker.broker_state.B.state_enabled
      && B.env_value ~on_windows:broker.broker_on_windows env
           B.credential_broker_active_env_key
         = Some "1"
    then
      restore_child_env_filtered ~contains_embedded broker env (fun _ -> true)
    else env
  in
  env
  |> B.remove_env_value ~on_windows:broker.broker_on_windows
       B.credential_broker_active_env_key
  |> B.remove_env_value ~on_windows:broker.broker_on_windows
       B.brokered_credentials_env_key

(* child_alias_matches: snapshot value must reference registered
   credentials; an alias for the same key matches when its
   referenced credentials have exactly the same owners
   (provider + env var + real value, both directions), the
   candidate value equals the captured value after the
   local-binding restore arm, and full restore of alias and
   snapshot agree. *)
let child_alias_matches ~contains_embedded ~bypasses_local_binding broker key
    value snapshot_value environment_id =
  let state = broker.broker_state in
  if not state.B.state_enabled then false
  else
    let expected =
      restore_child_env_filtered ~contains_embedded broker
        [ (key, snapshot_value) ] (fun _ -> true)
    in
    let referenced text =
      List.filter
        (fun record ->
          text = record.B.record_dummy_value
          || contains_embedded record text record.B.record_dummy_value)
        state.B.state_credentials
    in
    let expected_credentials = referenced snapshot_value in
    if expected_credentials = [] then false
    else
      List.exists
        (fun alias ->
          if not (env_key_matches broker key alias.B.alias_env_var) then false
          else
            let alias_credentials = referenced alias.B.alias_dummy_value in
            let same_owner left right =
              left.B.record_provider_id = right.B.record_provider_id
              && env_key_matches broker left.B.record_env_var
                   right.B.record_env_var
              && left.B.record_real_value = right.B.record_real_value
            in
            let owners_match =
              List.for_all
                (fun expected_record ->
                  List.exists (same_owner expected_record) alias_credentials)
                expected_credentials
              && List.for_all
                   (fun alias_record ->
                     List.exists (same_owner alias_record)
                       expected_credentials)
                   alias_credentials
            in
            if not owners_match then false
            else
              let candidate = [ (key, alias.B.alias_dummy_value) ] in
              let candidate =
                if state.B.state_allow_local_binding then
                  restore_child_env_filtered ~contains_embedded broker
                    candidate (fun record ->
                      B.belongs_to_environment record environment_id
                      && List.exists bypasses_local_binding
                           (B.record_host_bindings record))
                else candidate
              in
              if
                B.env_value ~on_windows:broker.broker_on_windows candidate key
                <> Some value
              then false
              else
                restore_child_env_filtered ~contains_embedded broker
                  [ (key, alias.B.alias_dummy_value) ] (fun _ -> true)
                = expected)
        state.B.state_aliases

type brokered_protocols = { protocol_tls : bool; protocol_http : bool }

(* host_protocols_for_environment: normalized host; disabled
   broker yields no protocols; TLS/HTTP are OR-ed over every
   host binding of every in-environment credential. *)
let host_protocols_for_environment ~binding_protocols broker host port
    environment_id =
  let normalized_host = Dm.normalize_host host in
  if not broker.broker_state.B.state_enabled then
    { protocol_tls = false; protocol_http = false }
  else
    List.fold_left
      (fun acc record ->
        if not (B.belongs_to_environment record environment_id) then acc
        else
          List.fold_left
            (fun acc binding ->
              let protocols =
                binding_protocols record binding normalized_host port
              in
              { protocol_tls = acc.protocol_tls || protocols.protocol_tls;
                protocol_http =
                  acc.protocol_http || protocols.protocol_http })
            acc (B.record_host_bindings record))
      { protocol_tls = false; protocol_http = false }
      broker.broker_state.B.state_credentials

(* accepts_executor_output: exact local identities only --
   enabled, same launch revision, free of registered values. *)
let accepts_executor_output ~free_of_registered_values broker text
    launch_revision =
  broker.broker_state.B.state_enabled
  && broker.broker_state.B.state_config_revision = launch_revision
  && free_of_registered_values broker.broker_state text

(* mask_process_output (credential_broker.rs): captured chunks
   are masked under one broker snapshot for the environment. *)
let mask_process_output ~mask broker chunks environment_id unmatched =
  mask broker.broker_state chunks environment_id unmatched

(* restore_text: disabled is identity/false; credentials are
   applied longest-dummy first, non-overlapping ranges win in
   that order; returns the rendered text and whether it changed. *)
let restore_text ~is_builtin_shaped ~is_operational_path broker text =
  if not broker.broker_state.B.state_enabled then (text, false)
  else
    let credentials =
      List.sort
        (fun a b ->
          compare
            (String.length b.B.record_dummy_value)
            (String.length a.B.record_dummy_value))
        broker.broker_state.B.state_credentials
    in
    let ranges =
      List.concat_map
        (fun record ->
          B.value_match_ranges ~is_builtin_shaped ~is_operational_path record
            text record.B.record_dummy_value
          |> List.map (fun (start, stop) ->
                 (start, stop, record.B.record_real_value)))
        credentials
    in
    let buf = Buffer.create (String.length text) in
    let cursor = ref 0 in
    let changed = ref false in
    List.iter
      (fun (start, stop, real) ->
        if start >= !cursor then begin
          Buffer.add_string buf (String.sub text !cursor (start - !cursor));
          Buffer.add_string buf real;
          cursor := stop;
          changed := true
        end)
      (List.sort
         (fun (a_start, a_stop, _) (b_start, b_stop, _) ->
           (* longest-dummy order is the insertion order for equal
              starts; stable sort keeps it *)
           if a_start <> b_start then compare a_start b_start
           else compare b_stop a_stop)
         ranges);
    Buffer.add_string buf
      (String.sub text !cursor (String.length text - !cursor));
    (Buffer.contents buf, !changed)

(* inject_request_headers_for_environment: disabled is a no-op;
   selected credentials are inserted in selection order. *)
let inject_request_headers_for_environment ~translate ~merge_basic
    ~insert_header broker destination headers environment_id =
  if not broker.broker_state.B.state_enabled then headers
  else
    B.select_credentials ~translate ~merge_basic broker.broker_state headers
      destination environment_id
    |> List.fold_left
         (fun headers (record, name, value) ->
           insert_header headers record name value)
         headers

let url_host_of destination =
  match B.find_sub_from destination "://" 0 with
  | None -> None
  | Some at ->
      let rest =
        String.sub destination (at + 3) (String.length destination - at - 3)
      in
      if contains_sub rest " " then None
      else
        let authority =
          match String.index_opt rest '/' with
          | Some slash -> String.sub rest 0 slash
          | None -> rest
        in
        let authority =
          match String.rindex_opt authority '@' with
          | Some at_sign ->
              String.sub authority (at_sign + 1)
                (String.length authority - at_sign - 1)
          | None -> authority
        in
        if authority = "" then None else Some authority

(* request_matches_hooked_host_alias: surviving selected headers
   only; a matching credential must also bind a different hooked
   host, and a same-provider/same-real candidate translation
   must contribute one of the selected header names. *)
let request_matches_hooked_host_alias ~translate ~merge_basic
    ~binding_matches_request ~binding_matches_hostname broker destination
    headers hooked_hosts environment_id =
  let request_host = url_host_of destination in
  let normalized_host =
    Dm.normalize_host
      (match request_host with Some host -> host | None -> destination)
  in
  if not broker.broker_state.B.state_enabled then false
  else
    let selected_headers =
      B.select_credentials ~translate ~merge_basic broker.broker_state
        headers destination environment_id
      |> List.map (fun (_, name, _) -> name)
    in
    if selected_headers = [] then false
    else
      let matching =
        List.filter
          (fun record ->
            B.belongs_to_environment record environment_id
            && List.exists
                 (fun binding ->
                   binding_matches_request binding normalized_host
                     request_host)
                 (B.record_host_bindings record))
          broker.broker_state.B.state_credentials
      in
      List.exists
        (fun record ->
          List.exists
            (fun hooked_host ->
              hooked_host <> normalized_host
              && List.exists
                   (fun binding -> binding_matches_hostname binding hooked_host)
                   (B.record_host_bindings record))
            hooked_hosts
          && List.exists
               (fun candidate ->
                 candidate.B.record_provider_id = record.B.record_provider_id
                 && candidate.B.record_real_value = record.B.record_real_value
                 && List.exists
                      (fun (name, _) -> List.mem name selected_headers)
                      (translate headers candidate.B.record_dummy_value
                         record.B.record_real_value))
               matching)
        matching

(* ---------- windows proxy ingress (windows_proxy_ingress.rs) ---------- *)

type route_services = {
  route_http_service : string;
  route_socks_service : string option;
}

type windows_ingress = {
  ingress_http_addr : socket_addr;
  mutable ingress_socks_addr : socket_addr;
  mutable ingress_http_task_finished : bool;
  mutable ingress_socks_task_finished : bool option;
  mutable ingress_routes : (string * route_services) list;
}

type windows_route = {
  windows_route_sid : string;
  windows_route_services : route_services;
  windows_route_ingress : windows_ingress;
}

(* active_socks_addr: present only while the SOCKS task runs. *)
let active_socks_addr ingress =
  match ingress.ingress_socks_task_finished with
  | Some false -> Some ingress.ingress_socks_addr
  | _ -> None

(* random_restricting_sid: S-1-5-21-<u32>-<u32>-<u32>-<u32>. *)
let random_restricting_sid ~random_u32 () =
  (* u32 components render unsigned; a signed 32-bit pattern
     must not produce a negative component that can never
     match the token SID string. *)
  let u32 value = value land 0xffffffff in
  let a = u32 (random_u32 ()) in
  let b = u32 (random_u32 ()) in
  let c = u32 (random_u32 ()) in
  let d = u32 (random_u32 ()) in
  Printf.sprintf "S-1-5-21-%d-%d-%d-%d" a b c d

(* register_route: fresh SID, regenerated on collision, then
   inserted; the route owns the services identity. *)
let register_route ~random_u32 ingress http_service socks_service =
  let services =
    { route_http_service = http_service; route_socks_service = socks_service }
  in
  let rec fresh_sid () =
    let sid = random_restricting_sid ~random_u32 () in
    if List.mem_assoc sid ingress.ingress_routes then fresh_sid () else sid
  in
  let sid = fresh_sid () in
  ingress.ingress_routes <- ingress.ingress_routes @ [ (sid, services) ];
  { windows_route_sid = sid;
    windows_route_services = services;
    windows_route_ingress = ingress }

(* WindowsProxyRoute::drop: unregister only when the registry
   still holds this route's own services identity (Arc::ptr_eq);
   a replaced registration under the same SID is left alone.
   Without this a dropped route stayed authorizing. *)
let drop_windows_route route =
  let ingress = route.windows_route_ingress in
  match List.assoc_opt route.windows_route_sid ingress.ingress_routes with
  | Some services when services == route.windows_route_services ->
      ingress.ingress_routes <-
        List.remove_assoc route.windows_route_sid ingress.ingress_routes
  | _ -> ()

(* WindowsProxyIngress::drop: abort the HTTP task and the SOCKS
   task when present. *)
let drop_windows_ingress ingress =
  ingress.ingress_http_task_finished <- true;
  match ingress.ingress_socks_task_finished with
  | Some _ -> ingress.ingress_socks_task_finished <- Some true
  | None -> ()

(* is_running: HTTP task alive and SOCKS task absent or alive. *)
let is_running ingress =
  (not ingress.ingress_http_task_finished)
  &&
  match ingress.ingress_socks_task_finished with
  | None -> true
  | Some finished -> not finished

type listener_descriptor = {
  descriptor_protocol : string;
  descriptor_addr : socket_addr;
}

(* spawn_socks_listener: spawn run_listener for SOCKS5. *)
let spawn_socks_listener ~spawn _runtime _routes listener addr =
  ignore listener;
  spawn { descriptor_protocol = "SOCKS5"; descriptor_addr = addr }

(* run_listener: info log line, then serve until the listener
   ends (serve is the live arm, injected). *)
let run_listener ~info ~serve listener protocol addr =
  info
    (Printf.sprintf "shared managed Windows %s proxy ingress listening on %s"
       protocol (socket_addr_to_string addr));
  serve listener

(* ensure_socks_listener: a running SOCKS task is left alone, a
   finished one is an error; otherwise reserve (context), read
   the bound addr, convert (context), spawn, and only then
   publish addr+task. *)
let ensure_socks_listener ~reserve ~convert ~spawn ingress requested_addr =
  match ingress.ingress_socks_task_finished with
  | Some true -> Error "shared managed Windows SOCKS5 ingress stopped"
  | Some false -> Ok ()
  | None -> (
      match reserve requested_addr with
      | Error err ->
          Error ("reserve shared managed Windows SOCKS5 ingress: " ^ err)
      | Ok listener -> (
          let addr = listener.listener_addr in
          match convert listener with
          | Error err ->
              Error ("convert shared SOCKS5 ingress listener: " ^ err)
          | Ok converted ->
              let _task =
                spawn_socks_listener ~spawn () ingress.ingress_routes
                  converted addr
              in
              ingress.ingress_socks_addr <- addr;
              ingress.ingress_socks_task_finished <- Some false;
              Ok ()))

(* ---------- domain pattern constraints (policy.rs) ---------- *)

type domain_pattern =
  | Apex_and_subdomains of string
  | Subdomains_only of string
  | Exact_domain of string

let is_digit c = c >= '0' && c <= '9'
let is_hex c =
  is_digit c || (c >= 'a' && c <= 'f') || (c >= 'A' && c <= 'F')

let parse_ipv4_canonical host =
  let parts = String.split_on_char '.' host in
  if List.length parts <> 4 then None
  else
    let octets =
      List.map
        (fun part ->
          if part = "" || not (String.for_all is_digit part) then None
          else
            match int_of_string_opt part with
            | Some value when value <= 255 -> Some value
            | _ -> None)
        parts
    in
    if List.exists (fun octet -> octet = None) octets then None
    else
      Some
        (String.concat "."
           (List.map
              (fun octet ->
                string_of_int (match octet with Some v -> v | None -> 0))
              octets))

(* IPv6 canonical form: lowercase, longest zero run (>= 2 groups,
   first on ties) compressed to ::, as url::Host renders it. *)
let parse_ipv6_canonical host =
  let expand side =
    if side = "" then Some []
    else
      let groups = String.split_on_char ':' side in
      let rec go = function
        | [] -> Some []
        | group :: rest ->
            if
              group = "" || String.length group > 4
              || not (String.for_all is_hex group)
            then None
            else
              match go rest with
              | None -> None
              | Some tail -> Some (int_of_string ("0x" ^ group) :: tail)
      in
      go groups
  in
  let groups =
    match B.find_sub_from host "::" 0 with
    | Some at ->
        let left = String.sub host 0 at in
        let right =
          String.sub host (at + 2) (String.length host - at - 2)
        in
        if contains_sub right "::" then None
        else
          (match (expand left, expand right) with
           | Some left_groups, Some right_groups ->
               let missing = 8 - List.length left_groups - List.length right_groups in
               if missing < 1 then None
               else
                 Some
                   (left_groups
                    @ List.init missing (fun _ -> 0)
                    @ right_groups)
           | _ -> None)
    | None -> (
        match expand host with
        | Some groups when List.length groups = 8 -> Some groups
        | _ -> None)
  in
  match groups with
  | None -> None
  | Some groups ->
      let best_start = ref (-1) and best_len = ref 0 in
      let cur_start = ref (-1) and cur_len = ref 0 in
      List.iteri
        (fun i group ->
          if group = 0 then begin
            if !cur_start < 0 then cur_start := i;
            incr cur_len;
            if !cur_len > !best_len then begin
              best_start := !cur_start;
              best_len := !cur_len
            end
          end
          else begin
            cur_start := -1;
            cur_len := 0
          end)
        groups;
      let hex group = Printf.sprintf "%x" group in
      if !best_len < 2 then
        Some (String.concat ":" (List.map hex groups))
      else
        let before =
          List.filteri (fun i _ -> i < !best_start) groups |> List.map hex
        in
        let after =
          List.filteri (fun i _ -> i >= !best_start + !best_len) groups
          |> List.map hex
        in
        Some (String.concat ":" before ^ "::" ^ String.concat ":" after)

(* UrlHost::parse arm of parse_domain_for_constraints: domains
   are lowercased and label-validated (IDNA/punycode rendering
   of non-ASCII labels is the url crate's, not reproduced);
   IP literals canonicalize; anything else is an error. *)
let url_host_parse host =
  if contains_sub host ":" then parse_ipv6_canonical host
  else
    match parse_ipv4_canonical host with
    | Some canonical -> Some canonical
    | None ->
        let labels = String.split_on_char '.' host in
        let label_ok label =
          label <> ""
          && String.for_all
               (fun c ->
                 (c >= 'a' && c <= 'z')
                 || (c >= 'A' && c <= 'Z')
                 || is_digit c || c = '-' || c = '_'
                 || Char.code c >= 128)
               label
        in
        if host = "" || not (List.for_all label_ok labels) then None
        else Some (String.lowercase_ascii host)

(* parse_domain_for_constraints: trim, strip trailing dots,
   empty stays empty, brackets unwrapped for the parse, glob /
   percent shapes pass through verbatim (the dotted domain, not
   the unwrapped host), parse failure yields empty. *)
let parse_domain_for_constraints domain =
  let domain = trim domain in
  let rec strip_dots s =
    if ends_with "." s then strip_dots (String.sub s 0 (String.length s - 1))
    else s
  in
  let domain = strip_dots domain in
  if domain = "" then ""
  else
    let host =
      if starts_with "[" domain && ends_with "]" domain then
        String.sub domain 1 (String.length domain - 2)
      else domain
    in
    if contains_sub host "*" || contains_sub host "?" || contains_sub host "%"
    then domain
    else match url_host_parse host with Some parsed -> parsed | None -> ""

(* parse_for_constraints: **. apex+subdomains, *. subdomains
   only, otherwise exact; empty input is exact empty. *)
let parse_for_constraints input =
  let input = trim input in
  if input = "" then Exact_domain ""
  else if starts_with "**." input then
    Apex_and_subdomains
      (parse_domain_for_constraints
         (String.sub input 3 (String.length input - 3)))
  else if starts_with "*." input then
    Subdomains_only
      (parse_domain_for_constraints
         (String.sub input 2 (String.length input - 2)))
  else Exact_domain (parse_domain_for_constraints input)

let normalize_domain domain =
  let rec strip_dots s =
    if ends_with "." s then strip_dots (String.sub s 0 (String.length s - 1))
    else s
  in
  String.lowercase_ascii (strip_dots domain)

let is_subdomain_or_equal child parent =
  let child = normalize_domain child and parent = normalize_domain parent in
  child = parent || ends_with ("." ^ parent) child

let is_strict_subdomain child parent =
  let child = normalize_domain child and parent = normalize_domain parent in
  child <> parent && ends_with ("." ^ parent) child

(* DomainPattern::allows (constraint comparison). *)
let allows pattern candidate =
  match (pattern, candidate) with
  | Exact_domain domain, Exact_domain candidate ->
      normalize_domain candidate = normalize_domain domain
  | Exact_domain _, _ -> false
  | Subdomains_only domain, Exact_domain candidate ->
      is_strict_subdomain candidate domain
  | Subdomains_only domain, Subdomains_only candidate ->
      is_subdomain_or_equal candidate domain
  | Subdomains_only domain, Apex_and_subdomains candidate ->
      is_strict_subdomain candidate domain
  | Apex_and_subdomains domain, Exact_domain candidate ->
      is_subdomain_or_equal candidate domain
  | Apex_and_subdomains domain, Subdomains_only candidate ->
      is_subdomain_or_equal candidate domain
  | Apex_and_subdomains domain, Apex_and_subdomains candidate ->
      is_subdomain_or_equal candidate domain

(* ---------- constraint error (state.rs) ---------- *)

type network_proxy_constraint_error = {
  error_field_name : string;
  error_candidate : string;
  error_allowed : string;
}

(* into_anyhow: the thiserror Display, verbatim. *)
let into_anyhow error =
  Printf.sprintf "invalid value for %s: %s (allowed %s)"
    error.error_field_name error.error_candidate error.error_allowed

(* ---------- deepened registry (round 6) ---------- *)

let deepened =
  List.map
    (fun name -> ("network-proxy/src/proxy.rs", name))
    [ "take_http"; "take_socks"; "into_reserved_listeners";
      "into_listeners"; "blocked_request_observer_arc"; "build_standalone";
      "reserve_loopback_ephemeral_listeners";
      "reserve_windows_managed_listeners";
      "reserve_windows_managed_socks_listener";
      "reserve_windows_managed_listener"; "windows_managed_loopback_addr";
      "reserve_loopback_ephemeral_listener"; "into_sandbox_inputs";
      "runtime_settings"; "set_env_keys"; "prepare_for_client";
      "apply_to_env"; "apply_to_env_for_snapshot";
      "restore_brokered_credentials";
      "restore_and_disable_brokered_credentials"; "remote_output_policy";
      "mask_process_output"; "mask_context_text_for_environment";
      "redact_context_blocks_for_environment"; "credential_environment_id";
      "apply_to_env_for_environment"; "apply_to_env_for_optional_environment";
      "prepare_for_remote_environment"; "environment_proxy_addrs";
      "validate_config_update"; "replace_policy"; "stop_runtimes" ]
  @ List.map
      (fun name -> ("network-proxy/src/credential_broker.rs", name))
      [ "discover_parent_credentials_for_environment";
        "virtualize_child_env_for_environment"; "virtualize_snapshot_env";
        "restore_and_disable_child_env"; "child_alias_matches";
        "host_protocols_for_environment"; "accepts_executor_output";
        "mask_process_output"; "restore_text";
        "inject_request_headers_for_environment";
        "request_matches_hooked_host_alias"; "write_state";
        "virtualize_env_var"; "brokerable_credential_value";
        "credential_provider_definitions" ]
  @ List.map
      (fun name -> ("network-proxy/src/windows_proxy_ingress.rs", name))
      [ "active_socks_addr"; "register_route"; "is_running";
        "ensure_socks_listener"; "spawn_socks_listener"; "run_listener";
        "random_restricting_sid" ]
  @ List.map
      (fun name -> ("network-proxy/src/policy.rs", name))
      [ "parse_for_constraints"; "parse_domain_for_constraints" ]
  @ [ ("network-proxy/src/state.rs", "into_anyhow") ]

let deepened_count = List.length deepened
