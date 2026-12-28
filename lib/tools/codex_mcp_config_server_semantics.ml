(* Completeness deepening round 7 (2026-12-24, tools line):
   semantic 1:1 bodies for the last registry-only codex-mcp
   config/server occurrences: mcp/mod.rs 21, mcp/mod_tests.rs
   fixtures 2, parent_socket.rs 2, plugin_config.rs 4,
   server.rs 17 (upstream codex 52baeae).  Recount note:
   round 5 bodied 18 connection_manager occurrences, not 17,
   so the registry-only remainder entering this round was
   125, not the ledger's 126.  Root-owned host effects (env
   reads, URL parsing, credential stores, connection-set
   construction, snapshot fan-out) are parameters; decision
   sequence and error wording are upstream-verbatim.
   Credential values are opaque equality labels, never read.
   ococ overlap: registered only, no replacement. *)

module Json = Codex_json
module C = Codex_mcp_connection_set_semantics

type server_key = C.server_key

let unscoped = C.unscoped

let codex_apps_mcp_server_name = "codex_apps"
let default_codex_apps_mcp_product_sku = "codex"
let default_mcp_server_environment_id = "local"
let chatgpt_codex_base_url = "https://chatgpt.com/backend-api/codex"
let default_optional_mcp_startup_grace_secs = 1.0

let starts_with s prefix =
  let n = String.length prefix in
  String.length s >= n && String.sub s 0 n = prefix

let ends_with s suffix =
  let n = String.length s and m = String.length suffix in
  n >= m && String.sub s (n - m) m = suffix

let contains_sub s needle =
  let n = String.length s and m = String.length needle in
  m = 0
  || (let rec go i = i + m <= n && (String.sub s i m = needle || go (i + 1)) in
      go 0)

let trim_ascii s =
  let is_space c =
    c = ' ' || c = '\t' || c = '\n' || c = '\r' || c = '\011' || c = '\012'
  in
  let n = String.length s in
  let rec first i = if i < n && is_space s.[i] then first (i + 1) else i in
  let rec last i = if i > 0 && is_space s.[i - 1] then last (i - 1) else i in
  let a = first 0 and b = last n in
  if b <= a then "" else String.sub s a (b - a)

let eq_ignore_case a b =
  String.lowercase_ascii a = String.lowercase_ascii b

let sort_dedup xs =
  let sorted = List.sort String.compare xs in
  let rec go = function
    | a :: (b :: _ as rest) when a = b -> go rest
    | a :: rest -> a :: go rest
    | [] -> []
  in
  go sorted

(* ============ config shapes (codex-config mcp_types) ============ *)

type auth_kind = OAuth | Chat_gpt | Ema_auth

type env_var =
  | Env_name of string
  | Env_config of { name : string; source : string option }

let env_var_name = function
  | Env_name name -> name
  | Env_config { name; _ } -> name

let env_var_source = function
  | Env_name _ -> None
  | Env_config { source; _ } -> source

let env_var_is_remote_source var = env_var_source var = Some "remote"

type oauth_config = {
  client_id : string option;
  (* opaque equality label for the configured secret *)
  client_secret_label : string option;
  callback_url : string option;
  callback_port : int option;
  authorization_server_issuer : string option;
}

let empty_oauth_config =
  {
    client_id = None;
    client_secret_label = None;
    callback_url = None;
    callback_port = None;
    authorization_server_issuer = None;
  }

type transport =
  | Stdio of {
      command : string;
      args : string list;
      env : (string * string) list option;
      env_vars : env_var list;
      cwd : string option;
    }
  | Streamable_http of {
      url : string;
      bearer_token_env_var : string option;
      http_headers : (string * string) list option;
      env_http_headers : (string * string) list option;
      http_headers_helper : string option;
      http_headers_helper_env_vars : string list option;
    }

type server_config = {
  transport : transport;
  auth : auth_kind;
  environment_id : string;
  enabled : bool;
  required : bool;
  startup_readiness : string;
  supports_parallel_tool_calls : bool;
  tool_input_schema_max_bytes : int option;
  omit_tools_from : string list option;
  disabled_reason : string option;
  upstream_url_label : string option;
  startup_timeout_sec : float option;
  tool_timeout_sec : float option;
  default_tools_approval_mode : string option;
  enabled_tools : string list option;
  disabled_tools : string list option;
  scopes : string list option;
  oauth : oauth_config option;
  oauth_resource : string option;
  tools : (string * string option) list;
}

let default_server_config transport =
  {
    transport;
    auth = OAuth;
    environment_id = default_mcp_server_environment_id;
    enabled = true;
    required = false;
    startup_readiness = "connection";
    supports_parallel_tool_calls = false;
    tool_input_schema_max_bytes = None;
    omit_tools_from = None;
    disabled_reason = None;
    upstream_url_label = None;
    startup_timeout_sec = None;
    tool_timeout_sec = None;
    default_tools_approval_mode = None;
    enabled_tools = None;
    disabled_tools = None;
    scopes = None;
    oauth = None;
    oauth_resource = None;
    tools = [];
  }

let is_local_environment config =
  config.environment_id = default_mcp_server_environment_id

let base64_url_no_pad s =
  let alphabet =
    "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-_"
  in
  let n = String.length s in
  let buf = Buffer.create ((n * 4 / 3) + 4) in
  let rec go i =
    if i < n then begin
      let a = Char.code s.[i] in
      let b = if i + 1 < n then Char.code s.[i + 1] else 0 in
      let c = if i + 2 < n then Char.code s.[i + 2] else 0 in
      Buffer.add_char buf alphabet.[a lsr 2];
      Buffer.add_char buf alphabet.[((a land 3) lsl 4) lor (b lsr 4)];
      if i + 1 < n then
        Buffer.add_char buf alphabet.[((b land 15) lsl 2) lor (c lsr 6)];
      if i + 2 < n then Buffer.add_char buf alphabet.[c land 63];
      go (i + 3)
    end
  in
  go 0;
  Buffer.contents buf

(* McpServerConfig::oauth_credential_name *)
let oauth_credential_name config server_name =
  if is_local_environment config then
    if
      starts_with server_name "executor:"
      || starts_with server_name "local:"
      || starts_with server_name "ema-idp:"
    then "local:" ^ server_name
    else server_name
  else
    Printf.sprintf "executor:%s:%s"
      (base64_url_no_pad config.environment_id)
      (base64_url_no_pad server_name)

(* ============ server.rs: EffectiveMcpServer ============ *)

type credential_policy = Host_fallback_allowed | Executor_only

(* ParentSocket identity; the socket itself is a host handle. *)
type parent_socket = { socket_id : int }

(* McpRequestAuthSession view: identity + owner-refresh flag. *)
type request_auth_session = { session_id : int; needs_owner_refresh : bool }

(* McpRequestAuthProvider::bind is the host effect. *)
type request_auth_provider = { provider_id : int }

type request_hook = { hook_id : int }

type effective_server = {
  mutable parent_socket : parent_socket option;
  config : server_config;
  mutable request_auth_provider : request_auth_session option;
  mutable request_hook : request_hook option;
  credential_policy : credential_policy;
  mutable agent_plugin : bool;
  mutable requires_read_only : bool;
}

(* EffectiveMcpServer::from_config_with_policy *)
let from_config_with_policy config credential_policy =
  {
    parent_socket = None;
    config;
    request_auth_provider = None;
    request_hook = None;
    credential_policy;
    agent_plugin = false;
    requires_read_only = false;
  }

(* EffectiveMcpServer::from_host_config *)
let from_host_config config =
  from_config_with_policy config Host_fallback_allowed

(* EffectiveMcpServer::with_request_hook *)
let with_request_hook server hook =
  server.request_hook <- hook;
  server

(* EffectiveMcpServer::with_request_auth_provider: bind maps the
   provider to its session; binding is a host effect. *)
let with_request_auth_provider ~bind server provider =
  server.request_auth_provider <- Option.map bind provider;
  server

(* EffectiveMcpServer::request_auth_provider *)
let request_auth_provider server = server.request_auth_provider

(* EffectiveMcpServer::with_agent_plugin *)
let with_agent_plugin server agent_plugin =
  server.agent_plugin <- agent_plugin;
  server

(* EffectiveMcpServer::with_read_only_mcp_tools *)
let with_read_only_mcp_tools server requires_read_only =
  server.requires_read_only <- requires_read_only;
  server

(* EffectiveMcpServer::requires_read_only_mcp_tools *)
let requires_read_only_mcp_tools server = server.requires_read_only

type protocol_mode = Legacy | Discover_local_stdio | V20260728

(* McpProtocolMode::stdio_mode (rmcp-client protocol_mode.rs) *)
let stdio_mode mode version =
  match (mode, version) with
  | Legacy, _ -> Ok Legacy
  | Discover_local_stdio, None -> Ok Discover_local_stdio
  | V20260728, None -> Ok Legacy
  | _, Some "2026-07-28" -> Ok V20260728
  | _, Some version ->
      Error
        (Printf.sprintf
           "unsupported CODEX_MCP_PROTOCOL_VERSION `%s` for stdio MCP \
            server; expected `2026-07-28`"
           version)

(* EffectiveMcpServer::stdio_protocol_mode *)
let stdio_protocol_mode server mode =
  match server.config.transport with
  | Streamable_http _ -> None
  | Stdio { env; _ } ->
      let version =
        Option.bind env (fun env ->
            List.assoc_opt "CODEX_MCP_PROTOCOL_VERSION" env)
      in
      (match stdio_mode mode version with Ok mode -> Some mode | Error _ -> None)

(* EffectiveMcpServer::can_discover_local_stdio *)
let can_discover_local_stdio server server_name runtime_auth_provider =
  server_name <> codex_apps_mcp_server_name
  && is_local_environment server.config
  && Option.is_none runtime_auth_provider
  && server.config.auth <> Ema_auth
  && Option.is_some (stdio_protocol_mode server Discover_local_stdio)

(* EffectiveMcpServer::with_parent_socket *)
let with_parent_socket server socket =
  server.parent_socket <- socket;
  server

let valid_http_header_value value =
  let rec go i =
    i >= String.length value
    || (let byte = Char.code value.[i] in
        (byte = 0x09 || (byte >= 0x20 && byte <> 0x7f)) && go (i + 1))
  in
  go 0

(* has_explicit_http_authorization *)
let has_explicit_http_authorization config =
  match config.transport with
  | Stdio _ -> false
  | Streamable_http { bearer_token_env_var; http_headers; env_http_headers; _ }
    ->
      if
        Option.is_some bearer_token_env_var
        || (match env_http_headers with
            | Some headers -> headers <> []
            | None -> false)
      then false
      else
        (match http_headers with
         | None -> false
         | Some headers ->
             List.exists
               (fun (name, value) ->
                 eq_ignore_case name "authorization"
                 && trim_ascii value <> ""
                 && valid_http_header_value value)
               headers)

(* ============ server.rs: McpServerConnectionIdentity ============ *)

(* Runtime auth view: variant + equality labels, never tokens. *)
type runtime_auth = {
  agent_identity_record : string option;
  auth_label : string;
  account_id : string option;
  chatgpt_user_id : string option;
  is_fedramp : bool;
}

type oauth_credentials =
  (string option, string) result
(* Ok None: no stored snapshot; Ok (Some label): snapshot identity *)

type connection_identity = {
  auth : auth_kind;
  identity_credential_policy : credential_policy;
  transport : transport;
  upstream_url_label : string option;
  environment_id : string;
  host_plugin_root : string option;
  identity_parent_socket : parent_socket option;
  oauth_store : (string * string) option;
  oauth_refresh_mode : string option;
  oauth_config : oauth_config option;
  oauth_credentials : oauth_credentials;
  oauth_store_was_contended : bool;
  resolved_environment : (int option, string) result;
  local_stdio_fallback_cwd : string option;
  referenced_environment_variables : (string * string option) list;
  runtime_auth : runtime_auth option;
  runtime_auth_token_label : string option;
  identity_request_auth_provider : request_auth_session option;
  identity_request_hook : request_hook option;
  runtime_auth_mode : string option;
  codex_apps_cache_identity : (string * string) option;
  client_elicitation_capability : string;
  client_mcp_extensions : string;
  identity_agent_plugin : bool;
  identity_requires_read_only : bool;
}

(* McpServerConnectionIdentity::needs_request_auth_refresh *)
let needs_request_auth_refresh identity =
  match identity.identity_request_auth_provider with
  | Some session -> session.needs_owner_refresh
  | None -> false

let same_resolved_environment left right =
  match (left, right) with
  | Ok (Some a), Ok (Some b) -> a = b
  | Ok None, Ok None -> true
  | Error a, Error b -> a = b
  | Ok _, Ok _ | Ok _, Error _ | Error _, Ok _ -> false

(* McpServerConnectionIdentity::has_same_connection_config *)
let has_same_connection_config left right =
  let same_runtime_auth =
    match (left.runtime_auth, right.runtime_auth) with
    | Some a, Some b
      when Option.is_some a.agent_identity_record
           && Option.is_some b.agent_identity_record ->
        a.agent_identity_record = b.agent_identity_record
    | Some a, Some b ->
        a.auth_label = b.auth_label
        && a.account_id = b.account_id
        && a.chatgpt_user_id = b.chatgpt_user_id
        && a.is_fedramp = b.is_fedramp
    | None, None -> true
    | Some _, None | None, Some _ -> false
  in
  let oauth_client_id identity =
    Option.bind identity.oauth_config (fun oauth -> oauth.client_id)
  in
  let oauth_client_secret identity =
    Option.bind identity.oauth_config (fun oauth -> oauth.client_secret_label)
  in
  left.auth = right.auth
  && left.identity_credential_policy = right.identity_credential_policy
  && left.transport = right.transport
  && left.upstream_url_label = right.upstream_url_label
  && left.environment_id = right.environment_id
  && left.host_plugin_root = right.host_plugin_root
  && left.identity_parent_socket = right.identity_parent_socket
  && left.oauth_store = right.oauth_store
  && left.oauth_refresh_mode = right.oauth_refresh_mode
  (* Callback settings only affect a future login, not the live connection. *)
  && oauth_client_id left = oauth_client_id right
  && oauth_client_secret left = oauth_client_secret right
  && same_resolved_environment left.resolved_environment
       right.resolved_environment
  && left.local_stdio_fallback_cwd = right.local_stdio_fallback_cwd
  && left.referenced_environment_variables
     = right.referenced_environment_variables
  && same_runtime_auth
  && left.runtime_auth_token_label = right.runtime_auth_token_label
  && left.identity_request_auth_provider
     = right.identity_request_auth_provider
  && left.identity_request_hook = right.identity_request_hook
  && left.runtime_auth_mode = right.runtime_auth_mode
  && left.codex_apps_cache_identity = right.codex_apps_cache_identity
  && left.client_elicitation_capability
     = right.client_elicitation_capability
  && left.client_mcp_extensions = right.client_mcp_extensions
  && left.identity_agent_plugin = right.identity_agent_plugin
  && left.identity_requires_read_only = right.identity_requires_read_only

(* McpServerConnectionIdentity::has_fixed_credentials_for_config *)
let has_fixed_credentials_for_config identity =
  if
    Option.is_some identity.identity_request_hook
    || Option.is_some identity.identity_request_auth_provider
    || Option.is_some identity.runtime_auth
    || (match identity.oauth_store with
        | Some (mode, _) -> mode <> "disabled"
        | None -> false)
    || identity.auth = Ema_auth
  then false
  else
    match identity.transport with
    | Stdio { env_vars; _ } -> env_vars = []
    | Streamable_http
        { bearer_token_env_var; env_http_headers; http_headers_helper; _ } ->
        Option.is_none bearer_token_env_var
        && (match env_http_headers with
            | None -> true
            | Some headers -> headers = [])
        && Option.is_none http_headers_helper

(* McpServerConnectionIdentity::has_fixed_status_credentials *)
let has_fixed_status_credentials identity requested_store =
  (match identity.oauth_store with
   | None -> true
   | Some (mode, _) -> mode = requested_store)
  && has_fixed_credentials_for_config identity

(* McpServerConnectionIdentity::oauth_credentials_changed: the
   credential-store reload is a host effect returning the current
   snapshot label; warn is the tracing effect. *)
let oauth_credentials_changed ~reload ~warn identity server_name config =
  match identity.oauth_store with
  | None -> false
  | Some (store_mode, keyring_backend_kind) -> (
      match identity.transport with
      | Stdio _ -> false
      | Streamable_http { url; _ } -> (
          let credential_name = oauth_credential_name config server_name in
          match
            reload ~previous:identity.oauth_credentials ~credential_name ~url
              ~store_mode ~keyring_backend_kind
          with
          | Ok (Some current) ->
              identity.oauth_credentials <> Ok (Some current)
          | Ok None -> false
          | Error error ->
              warn server_name error;
              false))

(* ============ catalog registrations (catalog.rs source) ============ *)

type plugin_attribution = {
  plugin_id : string;
  display_name : string;
  agent_plugin : bool;
}

type server_source =
  | Plugin of plugin_attribution
  | Selected_plugin of plugin_attribution
  | Config
  | Compatibility of { id : string }
  | Extension of { id : string; host_owned_apps : bool }

let source_is_agent_plugin = function
  | Plugin attribution | Selected_plugin attribution -> attribution.agent_plugin
  | Config | Compatibility _ | Extension _ -> false

let source_is_host_owned_apps source name config =
  name = codex_apps_mcp_server_name
  && is_local_environment config
  &&
  match source with
  | Compatibility _ -> true
  | Extension { host_owned_apps; _ } -> host_owned_apps
  | Plugin _ | Selected_plugin _ | Config -> false

type registration = {
  reg_name : string;
  reg_config : server_config;
  reg_source : server_source;
  reg_credential_policy : credential_policy;
  reg_request_auth_provider : request_auth_provider option;
  reg_request_hook : request_hook option;
}

(* ============ parent_socket.rs ============ *)

type parent_binding = {
  binding_plugin_id : string;
  binding_server_name : string;
  binding_id : string;
  binding_socket : parent_socket;
}

type parent_mcp_bindings = { bindings : parent_binding list }

let parent_bindings_default = { bindings = [] }

(* ParentMcpBindings::from_value: one object or an array; entries
   that fail to deserialize are dropped (host decode effect). *)
let parent_bindings_from_value ~decode_binding value =
  let entries =
    match value with Json.Array entries -> entries | single -> [ single ]
  in
  { bindings = List.filter_map decode_binding entries }

(* ParentMcpBindings::from_launcher: ignore inherited bindings
   unless the advertiser is our immediate parent.  Env reads, the
   launcher pid check and JSON decoding are host effects. *)
let parent_bindings_from_launcher ~env_var ~is_launcher ~parse_json
    ~decode_binding =
  match env_var "CODEX_MCP_PARENT_PID" with
  | Ok pid when (match int_of_string_opt pid with
                 | Some pid -> is_launcher pid
                 | None -> false) -> (
      match env_var "CODEX_MCP_PARENT_BINDING" with
      | Ok json -> (
          match parse_json json with
          | Ok value -> parent_bindings_from_value ~decode_binding value
          | Error _ -> parent_bindings_default)
      | Error _ -> parent_bindings_default)
  | _ -> parent_bindings_default

(* ParentMcpBindings::for_registration: exactly one matching
   endpoint for a local plugin stdio declaration. *)
let parent_bindings_for_registration bindings registration =
  match registration.reg_source with
  | Plugin plugin -> (
      let config = registration.reg_config in
      match config.transport with
      | Stdio { env = Some env; _ } ->
          if not (is_local_environment config) then None
          else
            (match List.assoc_opt "CODEX_MCP_PARENT_BINDING_ID" env with
             | None -> None
             | Some id -> (
                 let matches =
                   List.filter
                     (fun binding ->
                       plugin.plugin_id = binding.binding_plugin_id
                       && registration.reg_name = binding.binding_server_name
                       && id = binding.binding_id)
                     bindings.bindings
                 in
                 match matches with
                 | [ binding ] -> Some binding.binding_socket
                 | _ -> None))
      | _ -> None)
  | _ -> None

(* ============ mcp/mod.rs: McpConfig view ============ *)

type environment_sandbox = { sandbox_id : int; sandbox_profile : string }

type server_permissions = Thread | Environment of environment_sandbox

type permission_source =
  | Permission_thread of { profile : string; host_cwd : string }
  | Permission_environment of {
      environment_id : string;
      sandbox_id : int;
    }

type client_config = {
  chatgpt_base_url : string;
  client_requires_read_only : bool;
  client_protocol_mode : protocol_mode;
  discover_local_stdio : bool;
  mcp_tool_list_changed : bool;
  client_elicitation_capability : string;
}

type connector_snapshot = {
  disabled_connector_ids : string list;
  connector_ids : string list;
  snapshot_plugin_display_names : string -> string list;
}

type mcp_config = {
  client : client_config;
  parent_bindings : parent_mcp_bindings;
  apps_mcp_product_sku : string option;
  codex_home : string;
  mcp_enterprise_managed_auth : string option;
  mcp_ema_cancellation : string;
  xaa_enabled : bool;
  ema_state_id : int;
  mcp_oauth_credentials_store_mode : string;
  oauth_refresh_mode : string;
  auth_keyring_backend_kind : string;
  mcp_oauth_callback_port : int option;
  mcp_oauth_callback_url : string option;
  optional_mcp_startup_grace_secs : float;
  skill_mcp_dependency_install_enabled : bool;
  approval_policy : string;
  mutable permission_profile : string;
  host_cwd : string;
  config_layer_stack : string;
  plugins_label : string;
  approvals_reviewer : string;
  environment_cwds : (string * string) list;
  environment_use_mxc : (string * bool) list;
  mutable server_permissions : (server_key * server_permissions) list;
  codex_self_exe : string option;
  codex_linux_sandbox_exe : string option;
  use_legacy_landlock : bool;
  apps_enabled : bool;
  apps_early_resource_discovery : bool;
  prefix_mcp_tool_names : bool;
  non_prefixed_mcp_tool_servers : string list;
  host_owned_apps_protocol_mode : protocol_mode;
  catalog : (server_key * registration) list;
  connector_snapshot : connector_snapshot;
  executor_discovery_v2 : string option;
}

let catalog_server config key = List.assoc_opt key config.catalog

(* McpConfig::set_server_permissions *)
let set_server_permissions config servers environment_sandboxes =
  config.server_permissions <-
    List.filter_map
      (fun (server_key, server) ->
        if not server.config.enabled then None
        else
          match catalog_server config server_key with
          | None -> None
          | Some registration ->
              let permissions =
                if
                  source_is_host_owned_apps registration.reg_source
                    server_key.C.name registration.reg_config
                then Some Thread
                else
                  match
                    List.assoc_opt registration.reg_config.environment_id
                      environment_sandboxes
                  with
                  | Some sandbox -> Some (Environment sandbox)
                  | None ->
                      if
                        is_local_environment registration.reg_config
                        || (match registration.reg_source with
                            | Selected_plugin _ -> true
                            | _ -> false)
                      then Some Thread
                      else None
              in
              Option.map (fun permissions -> (server_key, permissions)) permissions)
      servers

(* McpConfig::permission_source_for_server *)
let permission_source_for_server config server =
  match List.assoc_opt server config.server_permissions with
  | None -> None
  | Some (Environment { sandbox_id; _ }) -> (
      match catalog_server config server with
      | None -> None
      | Some registration ->
          Some
            (Permission_environment
               {
                 environment_id = registration.reg_config.environment_id;
                 sandbox_id;
               }))
  | Some Thread ->
      Some
        (Permission_thread
           { profile = config.permission_profile; host_cwd = config.host_cwd })

(* McpConfig::permission_profile_for_server *)
let permission_profile_for_server config server =
  match List.assoc_opt server config.server_permissions with
  | None -> None
  | Some Thread -> Some config.permission_profile
  | Some (Environment { sandbox_profile; _ }) -> Some sandbox_profile

(* McpConfig::for_threadless_operations: standalone discovery must
   not inherit thread execution authority. *)
let for_threadless_operations config servers =
  let clone = { config with server_permissions = [] } in
  clone.permission_profile <- "default";
  clone.server_permissions <-
    List.filter_map
      (fun (key, server) ->
        if server.config.enabled then Some (key, Thread) else None)
      servers;
  clone

(* ============ mcp/mod.rs: ToolPluginContext ============ *)

type tool_plugin_context = {
  plugin_display_names_by_connector_id : (string * string list) list;
  disabled_connector_ids : string list;
  plugin_display_names_by_server : (server_key * string list) list;
  plugin_ids_by_server : (server_key * string) list;
  selected_plugin_server_keys : server_key list;
}

let tool_plugin_context_default =
  {
    plugin_display_names_by_connector_id = [];
    disabled_connector_ids = [];
    plugin_display_names_by_server = [];
    plugin_ids_by_server = [];
    selected_plugin_server_keys = [];
  }

(* ToolPluginContext::allows_connector_id *)
let allows_connector_id context connector_id =
  match connector_id with
  | None -> true
  | Some id -> not (List.mem id context.disabled_connector_ids)

(* ToolPluginContext::plugin_display_names_for_connector_id *)
let plugin_display_names_for_connector_id context connector_id =
  match List.assoc_opt connector_id context.plugin_display_names_by_connector_id with
  | Some names -> names
  | None -> []

(* ToolPluginContext::plugin_display_names_for_server *)
let plugin_display_names_for_server context server_key =
  match List.assoc_opt server_key context.plugin_display_names_by_server with
  | Some names -> names
  | None -> []

(* ToolPluginContext::plugin_id_for_server *)
let plugin_id_for_server context server_key =
  List.assoc_opt server_key context.plugin_ids_by_server

(* ToolPluginContext::is_selected_plugin_server *)
let is_selected_plugin_server context server_key =
  List.mem server_key context.selected_plugin_server_keys

(* ToolPluginContext::from_config *)
let tool_plugin_context_from_config config =
  let by_connector =
    List.map
      (fun connector_id ->
        ( connector_id,
          config.connector_snapshot.snapshot_plugin_display_names connector_id ))
      config.connector_snapshot.connector_ids
  in
  let attributions =
    List.filter_map
      (fun (server_key, registration) ->
        match registration.reg_source with
        | Plugin attribution | Selected_plugin attribution ->
            Some (server_key, attribution)
        | _ -> None)
      config.catalog
  in
  let selected =
    List.filter_map
      (fun (server_key, registration) ->
        match registration.reg_source with
        | Selected_plugin _ -> Some server_key
        | _ -> None)
      config.catalog
  in
  {
    plugin_display_names_by_connector_id =
      List.map (fun (id, names) -> (id, sort_dedup names)) by_connector;
    disabled_connector_ids = config.connector_snapshot.disabled_connector_ids;
    plugin_display_names_by_server =
      List.map
        (fun (key, attribution) -> (key, sort_dedup [ attribution.display_name ]))
        attributions;
    plugin_ids_by_server =
      List.map (fun (key, attribution) -> (key, attribution.plugin_id)) attributions;
    selected_plugin_server_keys = selected;
  }

(* tool_plugin_context *)
let tool_plugin_context config = tool_plugin_context_from_config config

(* ============ mcp/mod.rs: naming / approval / trust ============ *)

(* sanitize_responses_api_tool_name: ^[a-zA-Z0-9_-]+$ per char,
   but '-' is replaced too (only alphanumerics and '_' survive). *)
let sanitize_responses_api_tool_name name =
  let buf = Buffer.create (String.length name) in
  String.iter
    (fun c ->
      let keep =
        (c >= 'a' && c <= 'z')
        || (c >= 'A' && c <= 'Z')
        || (c >= '0' && c <= '9')
        || c = '_'
      in
      Buffer.add_char buf (if keep then c else '_'))
    name;
  let sanitized = Buffer.contents buf in
  if sanitized = "" then "_" else sanitized

(* qualified_mcp_tool_name_prefix *)
let qualified_mcp_tool_name_prefix server_name =
  sanitize_responses_api_tool_name ("mcp__" ^ server_name ^ "__")

type permission_profile_kind =
  | Profile_disabled
  | Profile_external
  | Profile_managed of { has_full_disk_write_access : bool }

(* mcp_permission_prompt_is_auto_approved *)
let mcp_permission_prompt_is_auto_approved ~approval_policy ~permission_profile
    ~tool_approval_mode =
  if tool_approval_mode = Some "approve" then true
  else if approval_policy <> "never" then false
  else
    match permission_profile with
    | Profile_disabled | Profile_external -> true
    | Profile_managed { has_full_disk_write_access } ->
        has_full_disk_write_access

(* host_owned_codex_apps_enabled *)
let host_owned_codex_apps_enabled config auth_uses_codex_backend =
  config.apps_enabled
  && (match auth_uses_codex_backend with Some uses -> uses | None -> false)

(* configured_mcp_servers: catalog projection is the host effect. *)
let configured_mcp_servers ~configured_servers config =
  configured_servers config.catalog

(* URL origin view supplied by the host URL parser. *)
type parsed_url = { scheme : string; host : string option; origin : string }

(* is_trusted_chatgpt_mcp_server *)
let is_trusted_chatgpt_mcp_server ~parse_url transport chatgpt_base_url =
  match transport with
  | Stdio _ -> false
  | Streamable_http { url; _ } -> (
      match parse_url url with
      | None -> false
      | Some server_url ->
          if server_url.scheme <> "http" && server_url.scheme <> "https" then
            false
          else if
            List.exists
              (fun base_url ->
                match parse_url base_url with
                | Some trusted -> server_url.origin = trusted.origin
                | None -> false)
              [ chatgpt_codex_base_url; "https://gov.chatgpt.com" ]
          then true
          else
            (match parse_url chatgpt_base_url with
             | None -> false
             | Some staging ->
                 staging.scheme = "https"
                 && (match staging.host with
                     | Some host ->
                         host = "chatgpt-staging.com"
                         || ends_with host ".chatgpt-staging.com"
                     | None -> false)
                 && server_url.origin = staging.origin))

(* effective_mcp_server *)
let effective_mcp_server ~parse_url ~bind config auth_uses_codex_backend
    registration =
  if
    registration.reg_name = codex_apps_mcp_server_name
    && not (host_owned_codex_apps_enabled config auth_uses_codex_backend)
  then None
  else
    let server_config = registration.reg_config in
    let request_auth_provider = registration.reg_request_auth_provider in
    (* Preserve the original auth mode so startup can reject
       conflicts with a request auth provider. *)
    let server_config =
      if
        Option.is_none request_auth_provider
        && server_config.auth = Chat_gpt
        && not
             (is_trusted_chatgpt_mcp_server ~parse_url server_config.transport
                config.client.chatgpt_base_url)
      then { server_config with auth = OAuth }
      else server_config
    in
    let server =
      from_config_with_policy server_config registration.reg_credential_policy
    in
    let server =
      with_parent_socket server
        (parent_bindings_for_registration config.parent_bindings registration)
    in
    let server =
      with_agent_plugin server (source_is_agent_plugin registration.reg_source)
    in
    let server = with_request_auth_provider ~bind server request_auth_provider in
    let server = with_request_hook server registration.reg_request_hook in
    Some server

(* effective_mcp_servers *)
let effective_mcp_servers ~parse_url ~bind config auth_uses_codex_backend =
  List.filter_map
    (fun (key, registration) ->
      Option.map
        (fun server -> (key, server))
        (effective_mcp_server ~parse_url ~bind config auth_uses_codex_backend
           registration))
    config.catalog

(* ============ mcp/mod.rs: status snapshot ============ *)

type snapshot_detail = Full | Tools_and_auth_only

let snapshot_include_resources = function Full -> true | Tools_and_auth_only -> false

type server_status_snapshot = {
  mutable server_infos : (server_key * string) list;
  mutable server_capabilities : (server_key * Json.t) list;
  mutable tool_list_meta : (server_key * Json.t) list;
  mutable tools_by_server : (server_key * (string * string) list) list;
  mutable tools_errors : (server_key * string) list;
  mutable resources : (server_key * string list) list;
  mutable resource_templates : (server_key * string list) list;
  mutable auth_statuses : (server_key * string) list;
  mutable server_keys : server_key list;
}

let empty_snapshot () =
  {
    server_infos = [];
    server_capabilities = [];
    tool_list_meta = [];
    tools_by_server = [];
    tools_errors = [];
    resources = [];
    resource_templates = [];
    auth_statuses = [];
    server_keys = [];
  }

let assoc_extend current other =
  List.fold_left
    (fun acc (key, value) -> (key, value) :: List.remove_assoc key acc)
    current other

(* McpServerStatusSnapshot::extend *)
let snapshot_extend snapshot other =
  snapshot.server_infos <- assoc_extend snapshot.server_infos other.server_infos;
  snapshot.server_capabilities <-
    assoc_extend snapshot.server_capabilities other.server_capabilities;
  snapshot.tool_list_meta <-
    assoc_extend snapshot.tool_list_meta other.tool_list_meta;
  snapshot.tools_by_server <-
    assoc_extend snapshot.tools_by_server other.tools_by_server;
  snapshot.tools_errors <- assoc_extend snapshot.tools_errors other.tools_errors;
  snapshot.resources <- assoc_extend snapshot.resources other.resources;
  snapshot.resource_templates <-
    assoc_extend snapshot.resource_templates other.resource_templates;
  snapshot.auth_statuses <- assoc_extend snapshot.auth_statuses other.auth_statuses;
  snapshot.server_keys <-
    List.fold_left
      (fun acc key -> if List.mem key acc then acc else key :: acc)
      snapshot.server_keys other.server_keys

(* collect_mcp_server_status_snapshot_from_manager: the join of
   infos/catalogs/resources/templates, protocol conversion and
   auth-status fan-out are host effects; the decision sequence
   (detail gating, tool conversion skips, OAuth/EMA failure
   downgrade to not_logged_in) is upstream. *)
let collect_mcp_server_status_snapshot_from_manager ~list_server_infos
    ~list_catalogs_with_errors ~list_all_resources
    ~list_all_resource_templates ~list_server_capabilities
    ~convert_tool ~convert_resources ~convert_resource_templates
    ~authentication_failed_servers ~auth_status_of_entry ~warn
    auth_status_entries server_keys detail =
  let include_server key = List.mem key server_keys in
  let server_infos = list_server_infos include_server in
  let tools, tools_errors, tool_list_meta =
    list_catalogs_with_errors include_server
  in
  let resources =
    if snapshot_include_resources detail then
      list_all_resources include_server
    else []
  in
  let resource_templates =
    if snapshot_include_resources detail then
      list_all_resource_templates include_server
    else []
  in
  let server_capabilities = list_server_capabilities include_server in
  let tools_by_server =
    List.fold_left
      (fun acc (server_key, raw_tool_name, tool_label) ->
        match convert_tool raw_tool_name tool_label with
        | None -> acc
        | Some (tool_name, converted) ->
            let existing =
              match List.assoc_opt server_key acc with
              | Some tools -> tools
              | None -> []
            in
            ( server_key,
              (tool_name, converted) :: List.remove_assoc tool_name existing )
            :: List.remove_assoc server_key acc)
      [] tools
  in
  ignore warn;
  (* Status-only discovery has no event channel. Report OAuth and
     EMA failures from the completed connection attempt instead of
     retaining the credential-presence status read beforehand. *)
  let auth_statuses =
    List.map
      (fun (key, entry) -> (key, auth_status_of_entry entry))
      auth_status_entries
  in
  let auth_statuses =
    List.fold_left
      (fun acc key ->
        let downgrade =
          List.assoc_opt key acc = Some "oauth"
          || (match List.assoc_opt key auth_status_entries with
              | Some (_, Some config) -> config.auth = Ema_auth
              | _ -> false)
        in
        if downgrade then
          (key, "not_logged_in") :: List.remove_assoc key acc
        else acc)
      auth_statuses
      (authentication_failed_servers include_server)
  in
  {
    server_infos;
    server_capabilities;
    tool_list_meta;
    tools_by_server;
    tools_errors;
    resources = convert_resources resources;
    resource_templates = convert_resource_templates resource_templates;
    auth_statuses;
    server_keys;
  }

(* collect_mcp_server_status_snapshot_with_detail: auth-status
   computation, connection-set construction and cancellation are
   host effects sequenced around the manager snapshot. *)
let collect_mcp_server_status_snapshot_with_detail ~compute_auth_statuses
    ~make_manager ~collect_from_manager ~cancel config mcp_servers detail =
  if mcp_servers = [] then empty_snapshot ()
  else begin
    let auth_status_entries = compute_auth_statuses config mcp_servers in
    let server_keys = List.map fst mcp_servers in
    let runtime_config = for_threadless_operations config mcp_servers in
    let manager = make_manager runtime_config mcp_servers in
    let snapshot =
      collect_from_manager manager auth_status_entries server_keys detail
    in
    cancel ();
    snapshot
  end

(* ============ mcp/mod.rs: Codex Apps server config ============ *)

(* codex_apps_mcp_bearer_token_env_var *)
let codex_apps_mcp_bearer_token_env_var ~env_var =
  match env_var "CODEX_CONNECTORS_TOKEN" with
  | Ok value -> if trim_ascii value = "" then None else Some "CODEX_CONNECTORS_TOKEN"
  | Error `Not_present -> None
  | Error `Not_unicode -> Some "CODEX_CONNECTORS_TOKEN"

let trim_end_matches s c =
  let rec go i = if i > 0 && s.[i - 1] = c then go (i - 1) else i in
  String.sub s 0 (go (String.length s))

(* normalize_codex_apps_base_url *)
let normalize_codex_apps_base_url base_url =
  let base_url = trim_end_matches base_url '/' in
  if
    (starts_with base_url "https://chatgpt.com"
    || starts_with base_url "https://chat.openai.com")
    && not (contains_sub base_url "/backend-api")
  then base_url ^ "/backend-api"
  else base_url

(* codex_apps_mcp_url_for_base_url *)
let codex_apps_mcp_url_for_base_url base_url =
  let base_url = normalize_codex_apps_base_url base_url in
  let base_url =
    if contains_sub base_url "/backend-api" || contains_sub base_url "/api/codex"
    then base_url
    else base_url ^ "/api/codex"
  in
  base_url ^ "/ps/mcp"

(* mcp_server_config_for_url *)
let mcp_server_config_for_url ~env_var url apps_mcp_product_sku originator
    auth_mode =
  let product_sku =
    match apps_mcp_product_sku with
    | Some sku -> sku
    | None -> default_codex_apps_mcp_product_sku
  in
  let http_headers = [ ("X-OpenAI-Product-Sku", product_sku) ] in
  let http_headers =
    match originator with
    | Some originator -> ("originator", originator) :: http_headers
    | None -> http_headers
  in
  let config =
    default_server_config
      (Streamable_http
         {
           url;
           bearer_token_env_var = codex_apps_mcp_bearer_token_env_var ~env_var;
           http_headers = Some http_headers;
           env_http_headers = None;
           http_headers_helper = None;
           http_headers_helper_env_vars = None;
         })
  in
  {
    config with
    auth = auth_mode;
    startup_timeout_sec = Some 30.0;
  }

(* codex_apps_mcp_server_config *)
let codex_apps_mcp_server_config ~env_var chatgpt_base_url apps_mcp_product_sku
    originator =
  mcp_server_config_for_url ~env_var
    (codex_apps_mcp_url_for_base_url chatgpt_base_url)
    apps_mcp_product_sku originator Chat_gpt

(* hosted_plugin_runtime_mcp_server_config *)
let hosted_plugin_runtime_mcp_server_config ~env_var chatgpt_base_url
    apps_mcp_product_sku originator =
  codex_apps_mcp_server_config ~env_var chatgpt_base_url apps_mcp_product_sku
    originator

(* ============ plugin_config.rs ============ *)

type plugin_mcp_source =
  | Plugin_host of { root : string }
  | Plugin_environment of { root : string; environment_id : string }

type plugin_parse_error = { error_name : string; error_message : string }

type plugin_parse_outcome = {
  outcome_servers : (string * server_config) list;
  outcome_errors : plugin_parse_error list;
}

let plugin_source_display = function
  | Plugin_host { root } -> root
  | Plugin_environment { root; _ } -> root

(* parse_plugin_mcp_declarations: wrapped {mcpServers: {...}} or a
   plain server map (untagged: wrapped shape tried first). *)
let parse_plugin_mcp_declarations contents =
  match Json.of_string contents with
  | Error error -> Error error
  | Ok (Json.Object fields) -> (
      match List.assoc_opt "mcpServers" fields with
      | Some (Json.Object servers) -> Ok servers
      | _ -> Ok fields)
  | Ok _ -> Error "invalid type: expected a map"

let json_object_fields = function Json.Object fields -> fields | _ -> []

let remove_field name fields =
  (List.assoc_opt name fields, List.remove_assoc name fields)

let set_field name value fields =
  (name, value) :: List.remove_assoc name fields

let set_field_if_absent name value fields =
  if List.mem_assoc name fields then fields else (name, value) :: fields

let is_absolute_path path = starts_with path "/"

let path_join root path =
  if ends_with root "/" then root ^ path else root ^ "/" ^ path

(* normalize_plugin_mcp_server_value *)
let normalize_plugin_mcp_server_value ~warn value source =
  match value with
  | Json.Object object_fields ->
      let type_value, object_fields = remove_field "type" object_fields in
      let object_fields =
        match type_value with
        | Some (Json.String transport_type) ->
            (match transport_type with
             | "http" | "streamable_http" | "streamable-http" | "stdio" -> ()
             | other -> warn (plugin_source_display source) other);
            object_fields
        | _ -> object_fields
      in
      let oauth_value, object_fields = remove_field "oauth" object_fields in
      let object_fields =
        match oauth_value with
        | Some (Json.Object oauth) ->
            let rename camel snake oauth =
              let value, oauth = remove_field camel oauth in
              match value with
              | Some value -> set_field_if_absent snake value oauth
              | None -> oauth
            in
            let oauth = rename "callbackUrl" "callback_url" oauth in
            let oauth = rename "callbackPort" "callback_port" oauth in
            let oauth = rename "clientId" "client_id" oauth in
            let oauth = rename "clientSecret" "client_secret" oauth in
            if oauth = [] then object_fields
            else set_field "oauth" (Json.Object oauth) object_fields
        | _ -> object_fields
      in
      (match (source, List.assoc_opt "cwd" object_fields) with
       | Plugin_host { root }, Some (Json.String cwd)
         when not (is_absolute_path cwd) ->
           set_field "cwd" (Json.String (path_join root cwd)) object_fields
       | _ -> object_fields)
  | _ -> []

(* environment_cwd: PathUri parse/join + containment are host
   path effects; the error wording is upstream. *)
let environment_cwd ~parse_or_join ~starts_with_root root configured_cwd =
  match configured_cwd with
  | None -> Ok root
  | Some configured -> (
      match parse_or_join root configured with
      | Error error ->
          Error (Printf.sprintf "invalid cwd `%s`: %s" configured error)
      | Ok cwd ->
          if not (starts_with_root cwd root) then
            Error
              (Printf.sprintf "cwd `%s` must remain within plugin root `%s`"
                 configured root)
          else Ok cwd)

(* bind_environment_env_vars *)
let bind_environment_env_vars (config : server_config) =
  let local = is_local_environment config in
  match config.transport with
  | Streamable_http { env_http_headers; _ } ->
      if local then Ok config
      else if
        match env_http_headers with
        | Some headers -> headers <> []
        | None -> false
      then
        Error
          "`env_http_headers` requires executor-side environment resolution \
           for an executor-owned HTTP MCP"
      else Ok config
  | Stdio stdio -> (
      let rec go acc = function
        | [] -> Ok (List.rev acc)
        | Env_name name :: rest ->
            if local then go (Env_name name :: acc) rest
            else
              go
                (Env_config { name; source = Some "remote" } :: acc)
                rest
        | Env_config { name; source } :: rest -> (
            match (local, source) with
            | true, (None | Some "local") | false, Some "remote" ->
                go (Env_config { name; source } :: acc) rest
            | true, Some "remote" ->
                Error
                  (Printf.sprintf
                     "env_vars entry `%s` cannot use source `remote` in a \
                      local environment"
                     name)
            | false, None ->
                go
                  (Env_config { name; source = Some "remote" } :: acc)
                  rest
            | false, Some "local" ->
                Error
                  (Printf.sprintf
                     "env_vars entry `%s` cannot use source `local` in an \
                      executor-owned plugin"
                     name)
            | _, Some source ->
                (* unreachable upstream: validated env_vars source *)
                Error
                  (Printf.sprintf "validated env_vars source `%s`" source))
      in
      match go [] stdio.env_vars with
      | Error error -> Error error
      | Ok env_vars ->
          Ok { config with transport = Stdio { stdio with env_vars } })

(* normalize_plugin_mcp_server: JSON-object to McpServerConfig
   decoding is the host serde effect. *)
let normalize_plugin_mcp_server ~warn ~decode_config ~parse_or_join
    ~starts_with_root value source =
  let object_fields = normalize_plugin_mcp_server_value ~warn value source in
  (* Only host config layers can declare helper environment grants. *)
  let _, object_fields = remove_field "http_headers_helper_env_vars" object_fields in
  let object_fields_result =
    match source with
    | Plugin_host _ -> Ok object_fields
    | Plugin_environment { root; environment_id } ->
        let object_fields =
          set_field "environment_id" (Json.String environment_id) object_fields
        in
        if not (List.mem_assoc "command" object_fields) then Ok object_fields
        else
          let cwd_value, object_fields = remove_field "cwd" object_fields in
          (match cwd_value with
           | Some (Json.String cwd) -> (
               match
                 environment_cwd ~parse_or_join ~starts_with_root root (Some cwd)
               with
               | Ok cwd -> Ok (set_field "cwd" (Json.String cwd) object_fields)
               | Error error -> Error error)
           | Some Json.Null | None -> (
               match
                 environment_cwd ~parse_or_join ~starts_with_root root None
               with
               | Ok cwd -> Ok (set_field "cwd" (Json.String cwd) object_fields)
               | Error error -> Error error)
           | Some value -> Ok (set_field "cwd" value object_fields))
  in
  match object_fields_result with
  | Error error -> Error error
  | Ok object_fields -> (
      match decode_config (Json.Object object_fields) with
      | Error error -> Error error
      | Ok (config : server_config) ->
          if config.auth = Ema_auth then
            Error
              "plugin MCP declarations cannot select ema_auth; configure \
               enterprise authentication in host policy"
          else
            (match source with
             | Plugin_environment _ -> bind_environment_env_vars config
             | Plugin_host _ -> Ok config))

let normalize_plugin_mcp_declarations ~warn ~decode_config ~parse_or_join
    ~starts_with_root declarations source =
  let servers, errors =
    List.fold_left
      (fun (servers, errors) (name, value) ->
        match
          normalize_plugin_mcp_server ~warn ~decode_config ~parse_or_join
            ~starts_with_root value source
        with
        | Ok config -> ((name, config) :: servers, errors)
        | Error message ->
            (servers, { error_name = name; error_message = message } :: errors))
      ([], []) declarations
  in
  {
    outcome_servers = List.sort (fun (a, _) (b, _) -> String.compare a b) servers;
    outcome_errors = List.rev errors;
  }

let parse_plugin_mcp_config_from ~warn ~decode_config ~parse_or_join
    ~starts_with_root contents source =
  match parse_plugin_mcp_declarations contents with
  | Error error -> Error error
  | Ok declarations ->
      Ok
        (normalize_plugin_mcp_declarations ~warn ~decode_config ~parse_or_join
           ~starts_with_root declarations source)

(* parse_plugin_mcp_config *)
let parse_plugin_mcp_config ~warn ~decode_config ~parse_or_join
    ~starts_with_root plugin_root contents =
  parse_plugin_mcp_config_from ~warn ~decode_config ~parse_or_join
    ~starts_with_root contents (Plugin_host { root = plugin_root })

(* parse_executor_plugin_mcp_config *)
let parse_executor_plugin_mcp_config ~warn ~decode_config ~parse_or_join
    ~starts_with_root plugin_root contents environment_id =
  parse_plugin_mcp_config_from ~warn ~decode_config ~parse_or_join
    ~starts_with_root contents
    (Plugin_environment { root = plugin_root; environment_id })

(* normalize_executor_plugin_mcp_declarations *)
let normalize_executor_plugin_mcp_declarations ~warn ~decode_config
    ~parse_or_join ~starts_with_root plugin_root declarations environment_id =
  normalize_plugin_mcp_declarations ~warn ~decode_config ~parse_or_join
    ~starts_with_root declarations
    (Plugin_environment { root = plugin_root; environment_id })

(* ============ mcp/mod_tests.rs fixtures ============ *)

let empty_connector_snapshot =
  {
    disabled_connector_ids = [];
    connector_ids = [];
    snapshot_plugin_display_names = (fun _ -> []);
  }

(* test_mcp_config *)
let test_mcp_config ~host_cwd codex_home =
  {
    client =
      {
        chatgpt_base_url = "https://chatgpt.com";
        client_requires_read_only = false;
        client_protocol_mode = Legacy;
        discover_local_stdio = false;
        mcp_tool_list_changed = true;
        client_elicitation_capability = "default";
      };
    parent_bindings = parent_bindings_default;
    apps_mcp_product_sku = None;
    codex_home;
    mcp_enterprise_managed_auth = None;
    mcp_ema_cancellation = "default";
    xaa_enabled = false;
    ema_state_id = 0;
    mcp_oauth_credentials_store_mode = "default";
    oauth_refresh_mode = "legacy";
    auth_keyring_backend_kind = "default";
    mcp_oauth_callback_port = None;
    mcp_oauth_callback_url = None;
    optional_mcp_startup_grace_secs = default_optional_mcp_startup_grace_secs;
    skill_mcp_dependency_install_enabled = true;
    approval_policy = "on_request";
    permission_profile = "default";
    host_cwd;
    config_layer_stack = "default";
    plugins_label = "default";
    approvals_reviewer = "default";
    environment_cwds = [];
    environment_use_mxc = [];
    server_permissions = [];
    codex_self_exe = None;
    codex_linux_sandbox_exe = None;
    use_legacy_landlock = false;
    apps_enabled = false;
    apps_early_resource_discovery = false;
    prefix_mcp_tool_names = true;
    non_prefixed_mcp_tool_servers = [];
    host_owned_apps_protocol_mode = Legacy;
    catalog = [];
    connector_snapshot = empty_connector_snapshot;
    executor_discovery_v2 = None;
  }

(* test_elicitation_config *)
let test_elicitation_config ~host_cwd server_name approval_policy
    permission_profile =
  let config = test_mcp_config ~host_cwd "" in
  let config = { config with approval_policy } in
  config.permission_profile <- permission_profile;
  config.server_permissions <-
    (unscoped server_name, Thread) :: config.server_permissions;
  config
