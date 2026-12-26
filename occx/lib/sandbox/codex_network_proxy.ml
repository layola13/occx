(* Network-proxy listener / TLS / MITM executor semantics +
   credential-proxy extraction + PROXY_ENV_KEYS broker spellings.

   Upstream (openai/codex 52baeae):
   - codex-rs/network-proxy/src/proxy.rs (builder, listener
     reservation, run(), env-key tables, apply_proxy_env_overrides,
     strip_managed_proxy_env)
   - codex-rs/network-proxy/src/config.rs (defaults, clamp_bind_addrs,
     resolve_runtime)
   - codex-rs/network-proxy/src/http_proxy.rs (CONNECT accept,
     MITM mode selection, plain proxy, blocked responses)
   - codex-rs/network-proxy/src/socks5.rs (TCP/UDP handling,
     MITM mode, policy-denied error)
   - codex-rs/network-proxy/src/mitm.rs (MitmState, TLS termination,
     per-request policy, credential destination, placeholders)
   - codex-rs/network-proxy/src/certs.rs (managed MITM CA, trust
     bundle, CA env keys)
   - codex-rs/network-proxy/src/credential_broker.rs +
     credential_broker/{file,environment,providers,matching,
     configured,destination,replacement,registry,context_text,
     file_routes}.rs (extraction bounds, masking modes, shell
     startup classification)
   - codex-rs/network-proxy/src/reasons.rs, responses.rs

   Executor semantics only: no socket is opened here (12h hard
   rule: no network testing); host effects are decision values the
   integrator's listener tasks consume. Reuse: domain decision from
   Codex_domain_matcher, attribution/blocked wording from
   Codex_proxy_attribution, env-key extraction on the sandbox side
   from Codex_linux_managed_proxy_routing. ococ has no network proxy; sqrequest
   TLS shape is the provider line's, not reused for MITM
   termination (different semantics: per-host leaf issuance). *)

module A = Codex_proxy_attribution

(* ---- env-key tables (proxy.rs), broker spellings resolved ---- *)

let proxy_active_env_key = "CODEX_NETWORK_PROXY_ACTIVE"
let allow_local_binding_env_key = "CODEX_NETWORK_ALLOW_LOCAL_BINDING"
let credential_broker_active_env_key =
  "CODEX_NETWORK_PROXY_CREDENTIAL_BROKER_ACTIVE"

let brokered_credentials_env_key = "CODEX_NETWORK_PROXY_BROKERED_CREDENTIALS"
let proxy_attribution_token_env_key = A.proxy_attribution_token_env_key
let windows_sandbox_proxy_ports_env_key = "CODEX_WINDOWS_SANDBOX_PROXY_PORTS"
let electron_get_use_proxy_env_key = "ELECTRON_GET_USE_PROXY"
let node_use_env_proxy_env_key = "NODE_USE_ENV_PROXY"
let git_ssh_command_env_key = "GIT_SSH_COMMAND"

let proxy_url_env_keys =
  [ "HTTP_PROXY"; "HTTPS_PROXY"; "WS_PROXY"; "WSS_PROXY"; "ALL_PROXY";
    "FTP_PROXY"; "YARN_HTTP_PROXY"; "YARN_HTTPS_PROXY";
    "NPM_CONFIG_HTTP_PROXY"; "NPM_CONFIG_HTTPS_PROXY"; "NPM_CONFIG_PROXY";
    "BUNDLE_HTTP_PROXY"; "BUNDLE_HTTPS_PROXY"; "PIP_PROXY";
    "DOCKER_HTTP_PROXY"; "DOCKER_HTTPS_PROXY" ]

let all_proxy_env_keys = [ "ALL_PROXY"; "all_proxy" ]
let ftp_proxy_env_keys = [ "FTP_PROXY"; "ftp_proxy" ]

let websocket_proxy_env_keys =
  [ "WS_PROXY"; "WSS_PROXY"; "ws_proxy"; "wss_proxy" ]

let no_proxy_env_keys =
  [ "NO_PROXY"; "no_proxy"; "npm_config_noproxy"; "NPM_CONFIG_NOPROXY";
    "BUNDLE_NO_PROXY" ]

let default_no_proxy_value =
  "localhost,127.0.0.1,::1,10.0.0.0/8,172.16.0.0/12,192.168.0.0/16"

(* PROXY_ENV_KEYS in upstream order; the Windows-only ports key is
   included in the table (spelling registered for all hosts, the
   cfg gate is upstream's). *)
let proxy_env_keys =
  [ proxy_active_env_key; credential_broker_active_env_key;
    brokered_credentials_env_key; allow_local_binding_env_key;
    windows_sandbox_proxy_ports_env_key; proxy_attribution_token_env_key;
    electron_get_use_proxy_env_key; node_use_env_proxy_env_key;
    "HTTP_PROXY"; "HTTPS_PROXY"; "http_proxy"; "https_proxy";
    "YARN_HTTP_PROXY"; "YARN_HTTPS_PROXY"; "npm_config_http_proxy";
    "npm_config_https_proxy"; "npm_config_proxy"; "NPM_CONFIG_HTTP_PROXY";
    "NPM_CONFIG_HTTPS_PROXY"; "NPM_CONFIG_PROXY"; "BUNDLE_HTTP_PROXY";
    "BUNDLE_HTTPS_PROXY"; "PIP_PROXY"; "DOCKER_HTTP_PROXY";
    "DOCKER_HTTPS_PROXY"; "WS_PROXY"; "WSS_PROXY"; "ws_proxy"; "wss_proxy";
    "NO_PROXY"; "no_proxy"; "npm_config_noproxy"; "NPM_CONFIG_NOPROXY";
    "YARN_NO_PROXY"; "BUNDLE_NO_PROXY"; "ALL_PROXY"; "all_proxy";
    "FTP_PROXY"; "ftp_proxy" ]

let is_proxy_env_key key = List.mem key proxy_env_keys

(* certs.rs CA env keys. *)
let custom_ca_env_keys =
  [ "CODEX_CA_CERTIFICATE"; "SSL_CERT_FILE"; "REQUESTS_CA_BUNDLE";
    "CURL_CA_BUNDLE"; "NODE_EXTRA_CA_CERTS"; "GIT_SSL_CAINFO";
    "CARGO_HTTP_CAINFO"; "PIP_CERT"; "BUNDLE_SSL_CA_CERT";
    "npm_config_cafile"; "NPM_CONFIG_CAFILE" ]

let child_only_ca_env_keys = [ "CLOUDSDK_CORE_CUSTOM_CA_CERTS_FILE"; "DENO_CERT" ]
let ssl_cert_dir_env_key = "SSL_CERT_DIR"
let aws_ca_bundle_env_key = "AWS_CA_BUNDLE"

let codex_proxy_git_ssh_command_marker = "CODEX_PROXY_GIT_SSH_COMMAND=1 "
let codex_proxy_git_ssh_command_prefix =
  "CODEX_PROXY_GIT_SSH_COMMAND=1 ssh -o ProxyCommand='nc -X 5 -x "

let codex_proxy_git_ssh_command_suffix = " %h %p'"

let codex_proxy_git_ssh_command socks_addr =
  codex_proxy_git_ssh_command_prefix ^ socks_addr
  ^ codex_proxy_git_ssh_command_suffix

let starts_with s prefix =
  let n = String.length prefix in
  String.length s >= n && String.sub s 0 n = prefix

let ends_with s suffix =
  let n = String.length suffix in
  String.length s >= n && String.sub s (String.length s - n) n = suffix

let is_codex_proxy_git_ssh_command command =
  starts_with command codex_proxy_git_ssh_command_prefix
  && ends_with command codex_proxy_git_ssh_command_suffix

(* is_managed_proxy_env_var: table hit, or CA key pointing at the
   managed MITM trust bundle, or (macOS) the marked GIT_SSH_COMMAND. *)
let is_managed_proxy_env_var ~on_macos ~is_managed_ca_bundle_path key value =
  if is_proxy_env_key key then true
  else if
    key = aws_ca_bundle_env_key
    || List.mem key custom_ca_env_keys
    || List.mem key child_only_ca_env_keys
  then is_managed_ca_bundle_path value
  else if on_macos then
    key = git_ssh_command_env_key
    && starts_with value codex_proxy_git_ssh_command_marker
  else false

(* strip_managed_proxy_env also drops marked credential dummies. *)
let strip_managed_proxy_env ~on_macos ~is_managed_ca_bundle_path
    ~marked_dummy_keys env =
  List.filter
    (fun (key, value) ->
      (not (List.mem key marked_dummy_keys))
      && not
           (is_managed_proxy_env_var ~on_macos ~is_managed_ca_bundle_path key
              value))
    env

let proxy_url_env_value env canonical_key =
  match List.assoc_opt canonical_key env with
  | Some value -> Some value
  | None -> List.assoc_opt (String.lowercase_ascii canonical_key) env

let has_proxy_url_env_vars env =
  List.exists
    (fun key ->
      match proxy_url_env_value env key with
      | Some value -> String.trim value <> ""
      | None -> false)
    proxy_url_env_keys

(* apply_proxy_env_overrides: HTTP clients get the HTTP endpoint,
   WS/WSS align to it, NO_PROXY only when local binding is allowed,
   ALL/FTP switch to SOCKS only when socks is enabled, macOS SSH
   wrapper preserved unless it is a stale Codex fallback. *)
let apply_proxy_env_overrides ~on_macos env ~http_addr ~socks_addr
    ~socks_enabled ~allow_local_binding =
  let http_proxy_url = "http://" ^ http_addr in
  let socks_proxy_url = "socks5h://" ^ socks_addr in
  let set env key value =
    (key, value) :: List.remove_assoc key env
  in
  let set_keys env keys value =
    List.fold_left (fun env key -> set env key value) env keys
  in
  let env = set env proxy_active_env_key "1" in
  let env =
    set env allow_local_binding_env_key
      (if allow_local_binding then "1" else "0")
  in
  let env =
    set_keys env
      [ "HTTP_PROXY"; "HTTPS_PROXY"; "http_proxy"; "https_proxy";
        "YARN_HTTP_PROXY"; "YARN_HTTPS_PROXY"; "npm_config_http_proxy";
        "npm_config_https_proxy"; "npm_config_proxy";
        "NPM_CONFIG_HTTP_PROXY"; "NPM_CONFIG_HTTPS_PROXY";
        "NPM_CONFIG_PROXY"; "BUNDLE_HTTP_PROXY"; "BUNDLE_HTTPS_PROXY";
        "PIP_PROXY"; "DOCKER_HTTP_PROXY"; "DOCKER_HTTPS_PROXY" ]
      http_proxy_url
  in
  let env = set_keys env websocket_proxy_env_keys http_proxy_url in
  let no_proxy = if allow_local_binding then default_no_proxy_value else "" in
  let env = set_keys env no_proxy_env_keys no_proxy in
  let env = set env electron_get_use_proxy_env_key "true" in
  let env = set env node_use_env_proxy_env_key "1" in
  let env =
    if socks_enabled then
      set_keys (set_keys env all_proxy_env_keys socks_proxy_url)
        ftp_proxy_env_keys socks_proxy_url
    else
      set_keys (set_keys env all_proxy_env_keys http_proxy_url)
        ftp_proxy_env_keys http_proxy_url
  in
  if on_macos && socks_enabled then
    match List.assoc_opt git_ssh_command_env_key env with
    | Some command when not (is_codex_proxy_git_ssh_command command) -> env
    | _ -> set env git_ssh_command_env_key (codex_proxy_git_ssh_command socks_addr)
  else env

(* ---- config defaults + bind clamping (config.rs) ---- *)

let default_proxy_url = "http://127.0.0.1:3128"
let default_socks_url = "http://127.0.0.1:8081"
let default_http_port = 3128
let default_socks_port = 8081
let default_enable_socks5 = true
let default_enable_socks5_udp = true

let windows_managed_http_proxy_ports = (3128, 3159)
let windows_managed_socks_proxy_ports = (8081, 8112)

let clamp_bind_warning ~name ~addr ~port ~override_setting_name =
  Printf.sprintf
    "%s requested non-loopback bind (%s); clamping to 127.0.0.1:%d (set %s \
     to override)"
    name addr port override_setting_name

(* IpAddr::is_loopback on the parsed address; a "127."
   prefix on a hostname or junk quad is not loopback
   (round 82 fail-open fix). *)
let is_loopback_ip ip =
  Codex_standalone_proxy_entry_semantics.is_loopback_ip ip

(* clamp_bind_addrs: non-loopback binds clamp to 127.0.0.1 unless the
   override setting allows them. *)
let clamp_bind_addr ~allow_non_loopback (ip, port) =
  if allow_non_loopback || is_loopback_ip ip then (ip, port)
  else ("127.0.0.1", port)

(* ---- builder / listener reservation / run (proxy.rs) ---- *)

type managed_proxy_routing = Shared_ingress | Dedicated_listeners

let managed_proxy_routing_default = Shared_ingress

type proxy_builder = {
  has_state : bool;
  http_addr : (string * int) option;
  socks_addr : (string * int) option;
  managed_by_codex : bool;
  reserve_listeners : bool;
  routing : managed_proxy_routing;
  has_policy_decider : bool;
  has_blocked_observer : bool;
}

let proxy_builder_default =
  { has_state = false;
    http_addr = None;
    socks_addr = None;
    managed_by_codex = true;
    reserve_listeners = false;
    routing = managed_proxy_routing_default;
    has_policy_decider = false;
    has_blocked_observer = false }

let builder_missing_state_error =
  "NetworkProxyBuilder requires a state; supply one via builder.state(...)"

type listener_plan =
  | Listeners_reserved_ephemeral of { reserve_socks : bool }
  | Listeners_configured_addrs
  | Listeners_windows_shared_ingress
  | Listeners_executor_only (* build_for_executor: no local runtime *)

(* build(): managed = reserve loopback ephemeral listeners (or the
   Windows shared ingress); standalone = configured addresses,
   optionally reserved up front. build_for_executor never binds. *)
let listener_plan_of_builder builder ~on_windows ~enable_socks5 =
  if not builder.has_state then Error builder_missing_state_error
  else if builder.managed_by_codex then
    if on_windows && builder.routing = Shared_ingress then
      Ok Listeners_windows_shared_ingress
    else Ok (Listeners_reserved_ephemeral { reserve_socks = enable_socks5 })
  else Ok Listeners_configured_addrs

let reserve_http_context = "reserve HTTP proxy listener"
let reserve_socks_context = "reserve SOCKS5 proxy listener"
let reserve_managed_context = "reserve managed loopback proxy listeners"
let bind_ephemeral_context = "bind loopback ephemeral port"
let reserved_http_addr_context = "failed to read reserved HTTP proxy address"
let reserved_socks_addr_context = "failed to read reserved SOCKS5 proxy address"

(* Windows managed listener: fixed nonzero port required; try the
   requested port, then the bounded range, AddrInUse/PermissionDenied
   fall through, other errors abort; exhausted range falls back to
   ephemeral loopback with a warning. *)
let windows_managed_port_error protocol =
  Printf.sprintf "managed Windows %s proxy must use a fixed non-zero port"
    protocol

let windows_managed_fallback_warning ~protocol ~requested ~port =
  Printf.sprintf
    "managed Windows %s proxy port %d is unavailable; using bounded \
     fallback port %d"
    protocol requested port

let windows_managed_exhausted_warning ~protocol ~requested ~start ~end_ =
  Printf.sprintf
    "managed Windows %s proxy port %d and preferred ports %d-%d are \
     unavailable; falling back to an ephemeral loopback port"
    protocol requested start end_

let windows_managed_loopback_clamp_warning ~addr ~port =
  Printf.sprintf
    "managed Windows proxies must bind to loopback; clamping %s to \
     127.0.0.1:%d"
    addr port

type bind_attempt = Bind_ok | Bind_addr_in_use | Bind_permission_denied
  | Bind_other_error of string

let windows_managed_port_candidates ~requested ~range:(start, end_) =
  requested
  :: List.filter (fun p -> p <> requested)
       (List.init (end_ - start + 1) (fun i -> start + i))

let windows_managed_listener_decision ~protocol ~requested ~range ~attempt =
  if requested = 0 then Error (windows_managed_port_error protocol)
  else
    let rec go = function
      | [] -> Ok `Ephemeral_fallback
      | port :: rest -> (
          match attempt port with
          | Bind_ok -> Ok (`Port port)
          | Bind_addr_in_use | Bind_permission_denied -> go rest
          | Bind_other_error err ->
              Error
                (Printf.sprintf
                   "reserve managed Windows %s proxy listener on \
                    127.0.0.1:%d: %s"
                   protocol port err))
    in
    go (windows_managed_port_candidates ~requested ~range)

(* run(): executor-only and already-running refusals, disabled
   policy is a noop handle, unix-socket warning off macOS, reserved
   listeners convert before either task spawns, SOCKS task only
   when enabled. *)
let require_local_runtime_error =
  "network policy requires an executor-hosted proxy"

let already_running_error = "execution-scoped network proxy is already running"
let windows_route_already_running_error =
  "shared managed Windows proxy route is already running"

let disabled_skip_warning = "network.enabled is false; skipping proxy listeners"

let unix_socket_platform_warning =
  "allowUnixSockets and dangerouslyAllowAllUnixSockets are macOS-only; \
   requests will be rejected on this platform"

let convert_reserved_http_context = "convert reserved HTTP proxy listener"
let convert_reserved_socks_context = "convert reserved SOCKS5 proxy listener"
let start_managed_build_error err =
  Printf.sprintf "failed to build network proxy: %s" err

let start_managed_run_error err =
  Printf.sprintf "failed to run network proxy: %s" err

let build_state_error err =
  Printf.sprintf "failed to build network proxy state: %s" err

type run_plan =
  | Run_noop_disabled
  | Run_windows_shared_route
  | Run_listeners of { spawn_socks : bool }

let run_plan_of ~has_local_runtime ~execution_scoped ~enabled ~on_windows
    ~has_windows_runtime ~windows_route_active ~enable_socks5 =
  if not has_local_runtime then Error require_local_runtime_error
  else if execution_scoped then Error already_running_error
  else if not enabled then Ok Run_noop_disabled
  else if on_windows && has_windows_runtime then
    if windows_route_active then Error windows_route_already_running_error
    else Ok Run_windows_shared_route
  else Ok (Run_listeners { spawn_socks = enable_socks5 })

(* Handle shutdown: stop runtimes, drop also stops; wait joins. *)
type handle_kind = Handle_noop | Handle_listeners | Handle_windows_shared

(* ---- reasons (reasons.rs) ---- *)

let reason_denied = "denied"
let reason_method_not_allowed = "method_not_allowed"
let reason_mitm_hook_denied = "mitm_hook_denied"
let reason_mitm_required = "mitm_required"
let reason_not_allowed = "not_allowed"
let reason_not_allowed_local = "not_allowed_local"
let reason_policy_denied = "policy_denied"
let reason_proxy_disabled = "proxy_disabled"
let reason_unix_socket_unsupported = "unix_socket_unsupported"

(* ---- HTTP proxy executor (http_proxy.rs) ---- *)

type network_mode = Mode_full | Mode_limited

type host_mitm_requirement =
  | Mitm_none
  | Mitm_credential of { http : bool; https : bool }
  | Mitm_always

type connect_mitm_mode =
  | Connect_mitm_disabled
  | Connect_mitm_enabled
  | Connect_mitm_detect_protocol of { detect_http : bool; detect_https : bool }

(* CONNECT accept validation order: duplicate Host, missing state,
   missing authority, empty host, disabled policy, policy decision,
   then MITM mode. Status/wording verbatim. *)
type connect_reject = { status : int; body : string }

let connect_multiple_host_reject =
  { status = 400; body = "multiple Host headers" }

let connect_missing_state_reject = { status = 500; body = "missing state" }
let connect_missing_authority_reject =
  { status = 400; body = "missing authority" }

let connect_invalid_host_reject = { status = 400; body = "invalid host" }
let connect_mitm_state_error_reject = { status = 500; body = "error" }
let connect_missing_interception_policy_warning =
  "CONNECT missing interception policy"

let connect_policy_internal_error err =
  Printf.sprintf "failed to evaluate CONNECT policy: %s" err

(* MITM mode selection: request review or limited mode (without
   brokered HTTP) forces Enabled; credential requirement defers to
   protocol detection; Always enables; None disables. Enabled with
   no MITM state blocks with REASON_MITM_REQUIRED (mode guard). *)
let connect_mitm_mode_of ~requires_review ~mode ~requirement =
  let brokered_http =
    match requirement with
    | Mitm_credential { http; _ } -> http
    | Mitm_none | Mitm_always -> false
  in
  if requires_review || (mode = Mode_limited && not brokered_http) then
    Connect_mitm_enabled
  else
    match requirement with
    | Mitm_none -> Connect_mitm_disabled
    | Mitm_credential { http; https } ->
        Connect_mitm_detect_protocol { detect_http = http; detect_https = https }
    | Mitm_always -> Connect_mitm_enabled

let connect_mitm_blocked ~mode ~has_mitm_state =
  mode = Connect_mitm_enabled && not has_mitm_state

(* Plain (absolute-form) proxy: Host header must agree with the
   absolute-form authority; unix-socket targets route separately;
   disabled policy and blocks share the blocked-response shape. *)
let absolute_form_host_mismatch_reject =
  { status = 400; body = "host header does not match request URI" }

let bind_http_proxy_context addr = Printf.sprintf "bind HTTP proxy: %s" addr

let convert_std_listener_context =
  "convert std listener to HTTP proxy listener"

let http_listening_log addr = Printf.sprintf "HTTP proxy listening on %s" addr

(* ---- SOCKS5 executor (socks5.rs) ---- *)

type socks_mitm_mode = Socks_mitm_disabled | Socks_mitm_enabled
  | Socks_mitm_detect

(* SOCKS5 TCP: greeting/method, CONNECT target policy, then opaque
   tunnel or MITM; UDP associate is inspected per-datagram.
   Policy denial surfaces as an io error carrying the reason. *)
let socks_policy_denied_error reason = reason

type socks_target_kind = Socks_tcp_connect | Socks_udp_associate
  | Socks_unsupported_command

let socks_unsupported_command_reply = 0x07 (* Command not supported *)
let socks_policy_denied_reply = 0x02 (* Connection not allowed by ruleset *)
let socks_success_reply = 0x00

(* ---- MITM executor (mitm.rs + certs.rs) ---- *)

let mitm_inspect_bodies = false
let mitm_max_body_bytes = 4096
let review_handshake_timeout_secs = 10.0
let review_handshake_slots = 32

let mitm_missing_state_error = "missing MITM state"
let mitm_missing_app_state_error = "missing app state"
let mitm_missing_target_error = "missing proxy target"
let mitm_too_many_review_handshakes_error =
  "too many pending review handshakes"

let mitm_review_handshake_timeout_error = "review TLS handshake timed out"
let mitm_handshake_error err = Printf.sprintf "MITM handshake error: %s" err
let mitm_serve_error err = Printf.sprintf "MITM serve error: %s" err

(* Upstream client: env proxy only when allowed and no per-request
   review is active (a reload must not reroute a reviewed request). *)
type upstream_client_kind = Upstream_direct | Upstream_env_proxy

let upstream_client_of ~allow_upstream_proxy ~has_review =
  if allow_upstream_proxy && not has_review then Upstream_env_proxy
  else Upstream_direct

(* Credential destination: scheme://authority + path-and-query,
   with server-wide OPTIONS "*" mapped to "/". *)
let authority_header_value ~host ~port ~scheme =
  let default_port = match scheme with "https" -> 443 | _ -> 80 in
  if port = default_port then host
  else Printf.sprintf "%s:%d" host port

let credential_destination ~scheme ~host ~port ~path_and_query =
  let path = if path_and_query = "*" then "/" else path_and_query in
  Printf.sprintf "%s://%s%s" scheme
    (authority_header_value ~host ~port ~scheme)
    path

(* Placeholder match: JWT binding needs HTTPS, no hop-by-hop
   authority, matching origin (explicit :443 allowed), at most one
   Host; header placeholders need HTTPS:443 and exactly the
   placeholder value. *)
let jwt_placeholder_origin_matches ~authority ~port value =
  String.lowercase_ascii value = String.lowercase_ascii authority
  || (port = 443
      && String.lowercase_ascii value
         = String.lowercase_ascii (authority ^ ":443"))

let header_placeholder_matches ~scheme ~port ~values ~placeholder =
  scheme = "https" && port = 443 && values = [ placeholder ]

(* Managed CA artifacts under $CODEX_HOME/proxy. *)
let managed_mitm_ca_dir = "proxy"
let managed_mitm_ca_artifact_lock = ".artifacts.lock"
let managed_mitm_ca_cert_prefix = "ca"
let managed_mitm_ca_trust_bundle_prefix = "ca-bundle"
let managed_mitm_external_ca_dir = "external"
let max_external_ca_file_bytes = 1024 * 1024

let managed_ca_dir_error =
  "failed to resolve CODEX_HOME for managed MITM CA"

let managed_ca_parse_error = "failed to parse managed MITM CA certificate"
let host_cert_sign_error err = Printf.sprintf "failed to sign host cert: %s" err

let managed_ca_lock_warning err =
  Printf.sprintf
    "failed to lock managed MITM CA artifacts; skipping pruning: %s" err

(* CA source: external files when configured, else load-or-create
   the process-local CA (cached per proxy dir). *)
type ca_source = Ca_external_files | Ca_managed_load_or_create

let ca_source_of ~has_external_ca =
  if has_external_ca then Ca_external_files else Ca_managed_load_or_create

(* ---- credential broker extraction (credential_broker submodules) ---- *)

let min_embedded_credential_length = 16
let brokered_credential_alias_marker_prefix = "@alias:"
let redacted_marker = "[redacted]"

type credential_masking_failure_mode =
  | Mask_warn (* warn and keep unmasked values *)
  | Mask_deny (* remove variables containing unmasked values *)
  | Mask_error (* reject the command environment *)

type shell_startup_credentials =
  | Startup_protected_snapshot
  | Startup_masked_command
  | Startup_unmasked_command

let basename path =
  match String.rindex_opt path '/' with
  | Some i -> String.sub path (i + 1) (String.length path - i - 1)
  | None -> path

(* supports_snapshot: linux/macos, no arg0, exact [zsh_path; -lc; _]
   with the program basename zsh. *)
let shell_supports_snapshot ~on_linux_or_macos ~argv ~arg0 ~shell_name
    ~shell_path =
  on_linux_or_macos && arg0 = None && shell_name = "zsh"
  &&
  match argv with
  | [ program; flag; _ ] ->
      program = shell_path && flag = "-lc" && basename program = "zsh"
  | _ -> false

(* for_command: snapshot shell first; else exact bash -c without
   startup-env keys is masked; everything else unmasked. *)
let shell_startup_credentials_of ~on_linux_or_macos ~argv ~arg0
    ~snapshot_shell ~env_keys =
  match snapshot_shell with
  | Some (name, path)
    when shell_supports_snapshot ~on_linux_or_macos ~argv ~arg0
           ~shell_name:name ~shell_path:path ->
      Startup_protected_snapshot
  | Some _ -> Startup_unmasked_command
  | None ->
      if
        on_linux_or_macos && arg0 = None
        && (match argv with
            | [ program; flag; _ ] -> basename program = "bash" && flag = "-c"
            | _ -> false)
        && not
             (List.exists
                (fun key -> List.mem key env_keys)
                [ "BASH_ENV"; "ENV"; "SSH_CLIENT"; "SSH2_CLIENT" ])
      then Startup_masked_command
      else Startup_unmasked_command

(* apply: masked warns on unmasked; protected/unmasked restore real
   credentials and disable brokering for this child. *)
type startup_apply_action =
  | Apply_handle_unmasked_warn
  | Apply_restore_and_disable

let startup_apply_action = function
  | Startup_masked_command -> Apply_handle_unmasked_warn
  | Startup_protected_snapshot | Startup_unmasked_command ->
      Apply_restore_and_disable

(* Credential-file extraction bounds (file.rs), verbatim errors.
   Placeholder generation itself is host randomness; the decision
   surface (bounds, ranges, dedup, callback-after-validation) is
   transcribed. *)
let credential_file_max_bytes = 1024 * 1024
let credential_file_max_matches = 1024
let credential_file_max_pattern_bytes = 2048
let credential_file_max_credentials = 128
let credential_file_min_placeholder_bytes = 22

let credential_file_max_output_bytes =
  credential_file_max_bytes
  + (credential_file_max_matches * credential_file_min_placeholder_bytes)

type credential_file_extraction =
  | Extract_whole_file (* preserve trailing CR/LF *)
  | Extract_capture_group1 of string

let credential_file_size_error = "credential file exceeds size limit"
let credential_file_not_utf8_error = "credential file is not UTF-8"

let credential_file_pattern_size_error =
  "credential file extraction pattern exceeds size limit"

let credential_file_pattern_invalid_error =
  "invalid credential file extraction pattern"

let credential_file_pattern_group_error =
  "credential file pattern requires capture group 1"

let credential_file_too_many_matches_error =
  "credential file has too many matches"

let credential_file_capture_absent_error =
  "credential file capture group 1 was absent"

let credential_file_overlap_error = "credential file captures overlap"

let credential_file_too_many_distinct_error =
  "credential file has too many distinct captures"

let credential_file_placeholder_error =
  "could not generate a unique credential placeholder"

let credential_file_output_size_error =
  "masked credential file exceeds size limit"

(* Whole-file range: trailing CR/LF excluded; empty selects nothing
   (None upstream). *)
let whole_file_range contents =
  let rec trim_end i =
    if i > 0 && (contents.[i - 1] = '\r' || contents.[i - 1] = '\n') then
      trim_end (i - 1)
    else i
  in
  let end_ = trim_end (String.length contents) in
  if end_ = 0 then None else Some (0, end_)

(* Placeholder length preserves credential length above the minimum. *)
let placeholder_length real_len =
  max real_len credential_file_min_placeholder_bytes

(* Validation order: size, UTF-8, pattern size/compile/group,
   match count + group presence, overlap, distinct cap, output cap;
   callback fires only after all validation. *)
type extraction_validation_stage =
  | Validate_size
  | Validate_utf8
  | Validate_pattern
  | Validate_matches
  | Validate_overlap
  | Validate_distinct
  | Validate_output
  | Fire_callbacks

let extraction_validation_order =
  [ Validate_size; Validate_utf8; Validate_pattern; Validate_matches;
    Validate_overlap; Validate_distinct; Validate_output; Fire_callbacks ]

(* Env-key matching is case-insensitive on Windows spellings;
   brokered dummy/marker/value key families derive from the
   provider definitions (environment.rs). *)
let env_key_matches candidate expected =
  String.lowercase_ascii candidate = String.lowercase_ascii expected

let is_broker_marker_key key =
  env_key_matches key credential_broker_active_env_key
  || env_key_matches key brokered_credentials_env_key

(* Embedded credential: only values at least MIN length count as
   embedded occurrences inside a larger env value. *)
let contains_embedded_credential ~value ~credential =
  String.length credential >= min_embedded_credential_length
  &&
  let n = String.length value and m = String.length credential in
  let rec find i =
    i + m <= n && (String.sub value i m = credential || find (i + 1))
  in
  find 0
