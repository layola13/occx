(* Completeness deepening round 26 (appserver round25 dispatch):
   executable connection-manager semantics for 53 blocked
   codex-mcp/src/connection_manager_tests.rs census entries
   (openai/codex 52baeae): tool-name normalization and widget
   resource-link admission (tools.rs, riding on the deepening-3
   normalize transcription), elicitation capability shape,
   startup-failure reason and init-error display (startup.rs),
   elicitation policy/sender routing (elicitation.rs +
   mcp/mod.rs auto-approve rule), connection identity derivation
   and same-config comparison (server.rs), and connection-set
   reconciliation reuse/replace decisions (connection_manager.rs
   + rmcp-client protocol_mode.rs stdio handshake selection).
   Live MCP connections, startup timing/concurrency, catalog
   capture/broadcast and credential-store backends stay blocked
   per COVERAGE.md. *)

module J = Codex_json
module T = Codex_appserver_mcp_catalog_tool_semantics

let transcribed_modules =
  [
    ("codex-mcp/src/connection_manager_tests.rs", 7883);
    ("codex-mcp/src/connection_manager.rs", 1793);
    ("codex-mcp/src/server.rs", 625);
    ("codex-mcp/src/elicitation.rs", 795);
    ("codex-mcp/src/tools.rs", 395);
    ("codex-mcp/src/connection_manager/startup.rs", 144);
    ("rmcp-client/src/protocol_mode.rs", 139);
  ]

let contains_substring haystack needle =
  let h = String.length haystack and n = String.length needle in
  let rec loop i =
    if i + n > h then false
    else if String.sub haystack i n = needle then true
    else loop (i + 1)
  in
  n = 0 || loop 0

let starts_with prefix s =
  String.length s >= String.length prefix
  && String.sub s 0 (String.length prefix) = prefix

(* ---------- tools.rs: normalize + widget resource link ---------- *)

type exposure = Legacy | Environment_qualified

(* McpServerExposure::environment_id: Legacy never qualifies. *)
let exposure_environment_id exposure scoped_environment_id =
  match exposure with
  | Legacy -> None
  | Environment_qualified -> scoped_environment_id

let create_test_tool server_name tool_name : T.tool_info =
  {
    T.server_name;
    callable_namespace = server_name;
    callable_name = tool_name;
    raw_tool_name = tool_name;
    connector_id = None;
    environment_id = None;
    meta = None;
  }

(* normalize_tools_for_model_with_prefix; the tool's environment_id
   field carries the scoped environment, projected through the
   exposure before the deepening-3 normalization runs. *)
let normalize_tools_for_model tools ~prefix_mcp_tool_names
    ~non_prefixed_servers ~exposure =
  let tools =
    List.map
      (fun (tool : T.tool_info) ->
        {
          tool with
          T.environment_id =
            exposure_environment_id exposure tool.T.environment_id;
        })
      tools
  in
  T.normalize_tools_for_model tools ~prefix_mcp_tool_names
    ~non_prefixed_servers

let model_tool_names tools =
  List.sort compare
    (List.map
       (fun (tool : T.tool_info) ->
         (tool.T.callable_namespace, tool.T.callable_name))
       tools)

let model_tool_name_len (namespace, name) =
  String.length namespace + String.length "__" + String.length name

let is_code_mode_compatible_tool_name (namespace, name) =
  let ok c =
    (c >= 'a' && c <= 'z')
    || (c >= 'A' && c <= 'Z')
    || (c >= '0' && c <= '9')
    || c = '_'
  in
  let all_ok s =
    let rec loop i = i >= String.length s || (ok s.[i] && loop (i + 1)) in
    loop 0
  in
  all_ok namespace && all_ok name

(* ToolInfo::allows_resource_link (deepening-3 transcription). *)
let tool_allows_resource_link = T.tool_allows_resource_link

(* ---------- server config / transport shapes ---------- *)

type auth_mode = OAuth | Chat_gpt | Ema_auth

type oauth_config = {
  client_id : string option;
  client_secret : string option;
  callback_url : string option;
  callback_port : int option;
}

type transport =
  | Stdio of {
      command : string;
      args : string list;
      env : (string * string) list option;
      env_vars : string list;
      cwd : string option;
    }
  | Streamable_http of {
      url : string;
      bearer_token_env_var : string option;
      http_headers : (string * string) list option;
      env_http_headers : (string * string) list option;
      http_headers_helper : (string * string list option) option;
    }

type server_config = {
  auth : auth_mode;
  transport : transport;
  environment_id : string;
  enabled : bool;
  startup_timeout_sec : int option;
  oauth : oauth_config option;
  enabled_tools : string list option;
  disabled_tools : string list option;
  default_tools_approval_mode : string option;
  upstream_url : string option;
}

let default_environment_id = "local"
let codex_apps_server_name = "codex_apps"
let default_startup_timeout_sec = 30

let is_local_environment (config : server_config) =
  config.environment_id = default_environment_id

let http_config ?(auth = OAuth) ?bearer_token_env_var ?http_headers
    ?env_http_headers ?http_headers_helper
    ?(environment_id = default_environment_id) ?oauth url =
  {
    auth;
    transport =
      Streamable_http
        {
          url;
          bearer_token_env_var;
          http_headers;
          env_http_headers;
          http_headers_helper;
        };
    environment_id;
    enabled = true;
    startup_timeout_sec = None;
    oauth;
    enabled_tools = None;
    disabled_tools = None;
    default_tools_approval_mode = None;
    upstream_url = None;
  }

let valid_http_header_value value =
  let rec loop i =
    if i >= String.length value then true
    else
      let byte = Char.code value.[i] in
      (byte = 0x09 || (byte >= 0x20 && byte <> 0x7f)) && loop (i + 1)
  in
  loop 0

let header_is_authorization name =
  String.lowercase_ascii name = "authorization"

(* server.rs has_explicit_http_authorization. *)
let has_explicit_http_authorization (config : server_config) =
  match config.transport with
  | Stdio _ -> false
  | Streamable_http
      { bearer_token_env_var; http_headers; env_http_headers; _ } ->
      if
        bearer_token_env_var <> None
        || (match env_http_headers with
           | Some headers -> headers <> []
           | None -> false)
      then false
      else
        match http_headers with
        | None -> false
        | Some headers ->
            List.exists
              (fun (name, value) ->
                header_is_authorization name
                && String.trim value <> ""
                && valid_http_header_value value)
              headers

(* startup.rs should_share_codex_apps_tools_cache. *)
let should_share_codex_apps_tools_cache server_name
    ~uses_env_bearer_token =
  server_name = codex_apps_server_name && not uses_env_bearer_token

(* ---------- startup failure reason + init error display ---------- *)

type startup_error = {
  message : string;
  authentication_required : bool;
  ema_authentication_required : bool;
  cancelled : bool;
}

let startup_error_of_message message =
  {
    message;
    authentication_required = false;
    ema_authentication_required = false;
    cancelled = false;
  }

(* StartupOutcomeError::is_authentication_required. *)
let error_is_authentication_required error =
  (not error.cancelled)
  && (error.authentication_required
     || contains_substring error.message "Auth required")

let startup_error_display error =
  if error.cancelled then "MCP startup cancelled"
  else "MCP startup failed: " ^ error.message

type login_requirement = Login | Reauthentication

type auth_state =
  | Unsupported
  | Unknown
  | Logged_out of login_requirement
  | Bearer_token
  | OAuth_state

type startup_failure_reason = Reauthentication_required

(* startup.rs mcp_startup_failure_reason. *)
let mcp_startup_failure_reason auth_state error =
  if not (error_is_authentication_required error) then None
  else if error.ema_authentication_required then
    Some Reauthentication_required
  else
    match auth_state with
    | Some (Logged_out Reauthentication | OAuth_state) ->
        Some Reauthentication_required
    | Some
        ( Unsupported | Unknown | Logged_out Login | Bearer_token )
    | None ->
        None

(* startup.rs mcp_init_error_display. *)
let mcp_init_error_display server_name config error reason =
  let server_key =
    let rec all_ok i =
      if i >= String.length server_name then server_name <> ""
      else
        let c = server_name.[i] in
        ((c >= 'a' && c <= 'z')
        || (c >= 'A' && c <= 'Z')
        || (c >= '0' && c <= '9')
        || c = '_' || c = '-')
        && all_ok (i + 1)
    in
    if all_ok 0 then server_name
    else J.to_string (J.String server_name)
  in
  let github_pat =
    match config with
    | Some
        {
          transport =
            Streamable_http
              { url; bearer_token_env_var; http_headers; _ };
          _;
        } ->
        url = "https://api.githubcopilot.com/mcp/"
        && bearer_token_env_var = None
        && (match http_headers with
           | None -> true
           | Some headers -> headers = [])
    | _ -> false
  in
  if github_pat then
    Printf.sprintf
      "GitHub MCP does not support OAuth. Log in by adding a \
       personal access token \
       (https://github.com/settings/personal-access-tokens) to \
       your environment and config.toml:\n\
       [mcp_servers.%s]\n\
       bearer_token_env_var = CODEX_GITHUB_PERSONAL_ACCESS_TOKEN"
      server_key
  else if error_is_authentication_required error then
    let recovery_hint =
      match config with
      | Some { auth = Ema_auth; _ } ->
          "Sign in to your enterprise provider in Codex, then \
           start a new thread."
      | Some config when not (is_local_environment config) ->
          "Use your client's MCP OAuth sign-in flow."
      | _ -> Printf.sprintf "Run `codex mcp login %s`." server_name
    in
    let auth_status =
      match reason with
      | Some Reauthentication_required ->
          "requires OAuth reauthentication"
      | None -> "is not logged in"
    in
    Printf.sprintf "The %s MCP server %s. %s" server_name auth_status
      recovery_hint
  else if
    (not error.cancelled)
    && (contains_substring error.message "request timed out"
       || contains_substring error.message
            "timed out handshaking with MCP server"
       || contains_substring error.message
            "MCP client startup timed out")
  then
    let startup_timeout_secs =
      match config with
      | Some { startup_timeout_sec = Some secs; _ } -> secs
      | _ -> default_startup_timeout_sec
    in
    Printf.sprintf
      "MCP client for `%s` timed out after %d seconds. Add or \
       adjust `startup_timeout_sec` in your config.toml:\n\
       [mcp_servers.%s]\n\
       startup_timeout_sec = XX"
      server_name startup_timeout_secs server_key
  else
    Printf.sprintf "MCP client for `%s` failed to start: %s"
      server_name (startup_error_display error)

(* rmcp ElicitationCapability serialization: the default (form-only,
   2025-06-18 shape) serializes to {}; form/url appear as empty
   objects only when explicitly enabled. *)
type elicitation_capability = { form : bool; url : bool }

let elicitation_capability_default = { form = false; url = false }

let elicitation_capability_to_json capability =
  let fields =
    (if capability.form then [ ("form", J.Object []) ] else [])
    @ if capability.url then [ ("url", J.Object []) ] else []
  in
  J.Object fields

(* ---------- elicitation policy + sender routing ---------- *)

type granular_config = {
  sandbox_approval : bool;
  rules : bool;
  skill_approval : bool;
  request_permissions : bool;
  mcp_elicitations : bool;
}

type approval_policy =
  | Never
  | On_request
  | Unless_trusted
  | Granular of granular_config

type permission_profile =
  | Disabled
  | External
  | Managed of { full_disk_write : bool }

let default_permission_profile = Managed { full_disk_write = false }

(* elicitation.rs elicitation_is_rejected_by_policy. *)
let elicitation_is_rejected_by_policy = function
  | Never -> true
  | On_request | Unless_trusted -> false
  | Granular granular -> not granular.mcp_elicitations

(* mcp/mod.rs mcp_permission_prompt_is_auto_approved (default
   context: no per-tool Approve mode). *)
let permission_prompt_is_auto_approved approval_policy profile =
  if approval_policy <> Never then false
  else
    match profile with
    | Disabled | External -> true
    | Managed { full_disk_write } -> full_disk_write

type elicitation_action = Accept | Decline | Cancel

type elicitation_response = {
  action : elicitation_action;
  content : J.t option;
  meta : J.t option;
}

let decline_response =
  { action = Decline; content = None; meta = None }

let strict_auto_review_decline =
  {
    action = Decline;
    content = None;
    meta =
      Some
        (J.Object
           [
             ( "message",
               J.String
                 "Automated review of this operation failed. Do \
                  not proceed without asking the user for explicit \
                  approval." );
           ]);
  }

type elicitation_form = {
  meta : J.t option;
  message : string;
  requested_properties : string list;
}

type elicitation_event = {
  server_name : string;
  request_id : string;
  form : elicitation_form;
}

type reviewer = {
  mutable calls : int;
  respond : elicitation_form -> elicitation_response option;
}

type elicitation_authority = {
  approval_policy : approval_policy;
  permission_profile : permission_profile;
  servers : string list;
  reviewer : reviewer option;
}

type elicitation_router = {
  mutable full_access_form_input_enabled : bool;
  mutable next_request_id : int;
  mutable pending :
    ((string * string) * elicitation_response option ref) list;
}

let elicitation_router_new () =
  {
    full_access_form_input_enabled = false;
    next_request_id = 0;
    pending = [];
  }

let router_enable_full_access_form_input router =
  router.full_access_form_input_enabled <- true

type elicitation_manager = {
  router : elicitation_router;
  authority : elicitation_authority option ref;
}

let elicitation_manager_new ~router ~authority =
  { router; authority = ref (Some authority) }

let elicitation_manager_update manager authority =
  manager.authority := Some authority;
  true

type sender_outcome =
  | Immediate of elicitation_response
  | Surfaced of {
      event : elicitation_event;
      pending : elicitation_response option ref;
    }

let form_meta_field form key =
  match form.meta with
  | Some meta -> J.find key meta
  | None -> None

(* elicitation.rs make_sender decision order for form elicitations:
   tool-suggestion decline, authority/profile admission, strict
   auto-review gate, empty-schema auto-accept under full access,
   full-access form surfacing, policy rejection, reviewer, then
   user surfacing (declined without an event channel). *)
let make_sender manager ~server_name ~channel =
  fun (form : elicitation_form) ->
    if
      form_meta_field form "codex_approval_kind"
      = Some (J.String "tool_suggestion")
    then Immediate decline_response
    else
      match !(manager.authority) with
      | None -> Immediate decline_response
      | Some authority ->
          if not (List.mem server_name authority.servers) then
            Immediate decline_response
          else
            let strict =
              form_meta_field form "codex_strict_auto_review"
            in
            let strict_outcome =
              match strict with
              | None | Some (J.Bool false) -> None
              | Some (J.Bool true) -> (
                  match authority.approval_policy with
                  | Granular granular
                    when not granular.mcp_elicitations ->
                      Some (Immediate strict_auto_review_decline)
                  | _ -> (
                      match authority.reviewer with
                      | None -> Some (Immediate strict_auto_review_decline)
                      | Some reviewer -> (
                          reviewer.calls <- reviewer.calls + 1;
                          match reviewer.respond form with
                          | Some response
                            when ((response.action = Accept
                                  && response.content
                                     = Some (J.Object []))
                                 || (response.action <> Accept
                                    && response.content = None))
                                 && (match response.meta with
                                    | Some meta ->
                                        J.string_field
                                          "approvals_reviewer"
                                          meta
                                        = Some "auto_review"
                                    | None -> false) ->
                              Some (Immediate response)
                          | _ ->
                              Some
                                (Immediate strict_auto_review_decline))))
              | Some _ -> Some (Immediate strict_auto_review_decline)
            in
            match strict_outcome with
            | Some outcome -> outcome
            | None ->
                let auto_approved =
                  permission_prompt_is_auto_approved
                    authority.approval_policy
                    authority.permission_profile
                in
                if
                  auto_approved && form.requested_properties = []
                then
                  Immediate
                    {
                      action = Accept;
                      content = Some (J.Object []);
                      meta = None;
                    }
                else
                  let should_surface =
                    manager.router.full_access_form_input_enabled
                    && auto_approved
                    && form_meta_field form "codex_approval_kind"
                       = None
                    && form.requested_properties <> []
                  in
                  let reviewer_outcome =
                    if should_surface then None
                    else if
                      elicitation_is_rejected_by_policy
                        authority.approval_policy
                    then Some (Immediate decline_response)
                    else
                      match authority.reviewer with
                      | None -> None
                      | Some reviewer -> (
                          reviewer.calls <- reviewer.calls + 1;
                          match reviewer.respond form with
                          | Some response -> Some (Immediate response)
                          | None -> None)
                  in
                  match reviewer_outcome with
                  | Some outcome -> outcome
                  | None -> (
                      match channel with
                      | None -> Immediate decline_response
                      | Some events ->
                          let request_id =
                            Printf.sprintf
                              "codex-mcp-elicitation-%d"
                              manager.router.next_request_id
                          in
                          manager.router.next_request_id <-
                            manager.router.next_request_id + 1;
                          let pending = ref None in
                          manager.router.pending <-
                            ((server_name, request_id), pending)
                            :: manager.router.pending;
                          let event =
                            { server_name; request_id; form }
                          in
                          events := !events @ [ event ];
                          Surfaced { event; pending })

(* ElicitationRequestRouter::resolve. *)
let router_resolve router ~server_name ~request_id response =
  match
    List.assoc_opt (server_name, request_id) router.pending
  with
  | None -> Error "elicitation request not found"
  | Some pending ->
      router.pending <-
        List.remove_assoc (server_name, request_id) router.pending;
      pending := Some response;
      Ok ()

(* ---------- connection identity (server.rs) ---------- *)

type credential_policy = Host_fallback_allowed | Executor_only

type agent_identity_record = {
  agent_runtime_id : string;
  account_id : string;
  chatgpt_user_id : string;
  email : string option;
  plan_type : string;
  fedramp : bool;
  task_id : string option;
}

type runtime_auth =
  | Agent_identity of agent_identity_record
  | External_chatgpt of {
      token : string;
      account_id : string;
      chatgpt_user_id : string option;
      fedramp : bool;
    }

(* CodexAuth equality: external tokens compare by token, agent
   identity by key material; account fields are compared only by
   has_same_connection_config. *)
let runtime_auth_equal left right =
  match (left, right) with
  | Agent_identity _, Agent_identity _ -> true
  | External_chatgpt a, External_chatgpt b -> a.token = b.token
  | _ -> false

let runtime_auth_account_id = function
  | Agent_identity record -> Some record.account_id
  | External_chatgpt auth -> Some auth.account_id

let runtime_auth_user_id = function
  | Agent_identity record -> Some record.chatgpt_user_id
  | External_chatgpt auth -> auth.chatgpt_user_id

let runtime_auth_fedramp = function
  | Agent_identity record -> record.fedramp
  | External_chatgpt auth -> auth.fedramp

type connection_identity = {
  auth : auth_mode;
  credential_policy : credential_policy;
  transport : transport;
  upstream_url : string option;
  environment_id : string;
  host_plugin_root : string option;
  oauth_store : (string * string) option;
  oauth_refresh_mode : string option;
  oauth_config : oauth_config option;
  oauth_credentials : (string option, string) result;
  oauth_store_was_contended : bool;
  resolved_environment : (int option, string) result;
  local_stdio_fallback_cwd : string option;
  referenced_environment_variables :
    (string * string option) list;
  runtime_auth : runtime_auth option;
  runtime_auth_token : string option;
  runtime_auth_mode : string option;
  codex_apps_cache_identity : string option;
  client_elicitation_capability : elicitation_capability;
  client_mcp_extensions : (string * J.t) list;
  agent_plugin : bool;
  requires_read_only_mcp_tools : bool;
}

let referenced_environment_variables (config : server_config) ~env_lookup =
  let names =
    match config.transport with
    | Stdio { env_vars; _ } -> env_vars
    | Streamable_http
        { bearer_token_env_var; env_http_headers; _ } ->
        (match bearer_token_env_var with
        | Some name
          when is_local_environment config
               || env_lookup name <> None ->
            [ name ]
        | _ -> [])
        @ (match env_http_headers with
          | Some headers -> List.map snd headers
          | None -> [])
  in
  List.sort_uniq compare names
  |> List.map (fun name -> (name, env_lookup name))

(* McpServerConnectionIdentity::new: stored-OAuth inputs (store,
   refresh mode, oauth config) are tracked only when OAuth is the
   active credential path for the connection. *)
let connection_identity_new ~server_name:_ ~(config : server_config)
    ?(credential_policy = Host_fallback_allowed) ?host_plugin_root
    ?(store_mode = "file") ?(keyring_backend_kind = "direct")
    ?(oauth_refresh_mode = "legacy")
    ?(resolved_environment = Ok None) ?(local_process_cwd = "/tmp")
    ?(env_lookup = fun name -> Sys.getenv_opt name)
    ?runtime_auth_provider ?runtime_auth ?runtime_auth_mode
    ?codex_apps_cache_identity
    ?(client_elicitation_capability = elicitation_capability_default)
    ?(client_mcp_extensions = []) ?(agent_plugin = false)
    ?(requires_read_only_mcp_tools = false) () =
  let stored_oauth_url =
    if
      runtime_auth_provider <> None || config.auth = Ema_auth
      || (config.auth = Chat_gpt
         && not (is_local_environment config))
    then None
    else
      match config.transport with
      | Streamable_http
          {
            url;
            bearer_token_env_var = None;
            http_headers;
            env_http_headers;
            _;
          } ->
          let static_authorization =
            match http_headers with
            | Some headers ->
                List.exists
                  (fun (name, value) ->
                    header_is_authorization name
                    && valid_http_header_value value)
                  headers
            | None -> false
          in
          let env_authorization =
            credential_policy = Host_fallback_allowed
            &&
            match env_http_headers with
            | Some headers ->
                List.exists
                  (fun (name, env_var) ->
                    header_is_authorization name
                    &&
                    match env_lookup env_var with
                    | Some value ->
                        String.trim value <> ""
                        && valid_http_header_value value
                    | None -> false)
                  headers
            | None -> false
          in
          if static_authorization || env_authorization then None
          else Some url
      | _ -> None
  in
  let local_stdio_fallback_cwd =
    if
      is_local_environment config
      &&
      match config.transport with
      | Stdio { cwd = None; _ } -> true
      | Streamable_http { http_headers_helper = Some _; _ } -> true
      | _ -> false
    then Some local_process_cwd
    else None
  in
  {
    auth = config.auth;
    credential_policy;
    transport = config.transport;
    upstream_url = config.upstream_url;
    environment_id = config.environment_id;
    host_plugin_root;
    oauth_store =
      (match stored_oauth_url with
      | Some _ -> Some (store_mode, keyring_backend_kind)
      | None -> None);
    oauth_refresh_mode =
      (match stored_oauth_url with
      | Some _ -> Some oauth_refresh_mode
      | None -> None);
    oauth_config =
      (match stored_oauth_url with
      | Some _ -> config.oauth
      | None -> None);
    oauth_credentials = Ok None;
    oauth_store_was_contended = false;
    resolved_environment;
    local_stdio_fallback_cwd;
    referenced_environment_variables =
      (match credential_policy with
      | Host_fallback_allowed ->
          referenced_environment_variables config ~env_lookup
      | Executor_only -> []);
    runtime_auth =
      (match runtime_auth_provider with
      | Some _ -> runtime_auth
      | None -> None);
    runtime_auth_token =
      (match runtime_auth with
      | Some (External_chatgpt auth) -> Some auth.token
      | _ -> None);
    runtime_auth_mode;
    codex_apps_cache_identity;
    client_elicitation_capability;
    client_mcp_extensions;
    agent_plugin;
    requires_read_only_mcp_tools;
  }

let same_resolved_environment left right =
  match (left, right) with
  | Ok (Some a), Ok (Some b) -> a = b
  | Ok None, Ok None -> true
  | Error a, Error b -> a = b
  | _ -> false

(* McpServerConnectionIdentity::has_same_connection_config; OAuth
   callback settings are excluded (future login only). *)
let has_same_connection_config left right =
  let same_runtime_auth =
    match (left.runtime_auth, right.runtime_auth) with
    | Some (Agent_identity a), Some (Agent_identity b) -> a = b
    | Some a, Some b ->
        runtime_auth_equal a b
        && runtime_auth_account_id a = runtime_auth_account_id b
        && runtime_auth_user_id a = runtime_auth_user_id b
        && runtime_auth_fedramp a = runtime_auth_fedramp b
    | None, None -> true
    | _ -> false
  in
  let oauth_field field identity =
    match identity.oauth_config with
    | Some oauth -> field oauth
    | None -> None
  in
  left.auth = right.auth
  && left.credential_policy = right.credential_policy
  && left.transport = right.transport
  && left.upstream_url = right.upstream_url
  && left.environment_id = right.environment_id
  && left.host_plugin_root = right.host_plugin_root
  && left.oauth_store = right.oauth_store
  && left.oauth_refresh_mode = right.oauth_refresh_mode
  && oauth_field (fun oauth -> oauth.client_id) left
     = oauth_field (fun oauth -> oauth.client_id) right
  && oauth_field (fun oauth -> oauth.client_secret) left
     = oauth_field (fun oauth -> oauth.client_secret) right
  && same_resolved_environment left.resolved_environment
       right.resolved_environment
  && left.local_stdio_fallback_cwd = right.local_stdio_fallback_cwd
  && left.referenced_environment_variables
     = right.referenced_environment_variables
  && same_runtime_auth
  && left.runtime_auth_token = right.runtime_auth_token
  && left.runtime_auth_mode = right.runtime_auth_mode
  && left.codex_apps_cache_identity
     = right.codex_apps_cache_identity
  && left.client_elicitation_capability
     = right.client_elicitation_capability
  && left.client_mcp_extensions = right.client_mcp_extensions
  && left.agent_plugin = right.agent_plugin
  && left.requires_read_only_mcp_tools
     = right.requires_read_only_mcp_tools

let connection_identity_equal left right =
  has_same_connection_config left right
  && left.oauth_credentials = right.oauth_credentials

(* ---------- protocol mode + reconciliation ---------- *)

type protocol_mode = Legacy_mode | V20260728 | Discover_local_stdio

(* rmcp-client McpProtocolMode::stdio_mode. *)
let stdio_protocol_mode mode requested_version =
  match (mode, requested_version) with
  | Legacy_mode, _ -> Ok Legacy_mode
  | Discover_local_stdio, None -> Ok Discover_local_stdio
  | V20260728, None -> Ok Legacy_mode
  | _, Some "2026-07-28" -> Ok V20260728
  | _, Some version ->
      Error
        (Printf.sprintf
           "unsupported CODEX_MCP_PROTOCOL_VERSION `%s` for stdio \
            MCP server; expected `2026-07-28`"
           version)

let expected_protocol_mode (config : server_config) default_mode =
  match config.transport with
  | Streamable_http _ -> Some default_mode
  | Stdio { env; _ } ->
      let version =
        match env with
        | Some env -> List.assoc_opt "CODEX_MCP_PROTOCOL_VERSION" env
        | None -> None
      in
      (match stdio_protocol_mode default_mode version with
      | Ok mode -> Some mode
      | Error _ -> None)

type client_state =
  | Ready of protocol_mode
  | Pending
  | Failed of startup_error
  | Closed of protocol_mode

type connection = {
  id : int;
  identity : connection_identity option;
  mutable client_state : client_state;
  startup_timeout_sec : int;
  tools : T.tool_info list;
  mutable owners : int;
  mutable cancelled : bool;
  mutable dormant : bool;
}

let next_connection_id = ref 0

let connection_new ~identity ~client_state ~startup_timeout_sec
    ~tools =
  incr next_connection_id;
  {
    id = !next_connection_id;
    identity;
    client_state;
    startup_timeout_sec;
    tools;
    owners = 1;
    cancelled = false;
    dormant = false;
  }

let startup_complete connection =
  match connection.client_state with
  | Pending -> false
  | Ready _ | Failed _ | Closed _ -> true

(* McpServerConnection::reusable_client. *)
let reusable_client connection desired_identity =
  match connection.identity with
  | None -> None
  | Some current ->
      if not (has_same_connection_config current desired_identity)
      then None
      else if not (startup_complete connection) then None
      else
        match connection.client_state with
        | Ready mode -> Some mode
        | Pending | Failed _ | Closed _ -> None

type server_view = {
  connection : connection;
  protocol_mode : protocol_mode;
  tool_filter : T.tool_filter;
  default_tools_approval_mode : string;
  catalog_item_limit : int;
  refresh_tool_list : bool;
}

type connection_set = {
  servers : (string * server_view) list;
  elicitation : elicitation_manager;
}

let tool_filter_of_config (config : server_config) : T.tool_filter =
  {
    T.enabled = config.enabled_tools;
    disabled =
      (match config.disabled_tools with
      | Some tools -> tools
      | None -> []);
  }

let approval_mode_of_config (config : server_config) =
  match config.default_tools_approval_mode with
  | Some mode -> mode
  | None -> "auto"

(* rmcp_client startup validation for executor-owned ChatGPT auth. *)
let startup_validation_error server_name (config : server_config) =
  if
    config.auth = Chat_gpt
    && not (is_local_environment config)
    && not (has_explicit_http_authorization config)
  then
    Some
      {
        (startup_error_of_message
           (Printf.sprintf
              "executor-owned MCP server `%s` cannot use hosted \
               ChatGPT authentication; configure executor-owned \
               credentials instead"
              server_name))
        with
        authentication_required = false;
      }
  else None

(* McpConnectionSet::new reconciliation for one server: disabled
   servers are dropped; a previous connection is reused when the
   pending-startup or ready-client rules hold; otherwise a fresh
   connection replaces it.  The elicitation authority is updated
   in place so captured senders observe the new policy. *)
let reconcile_server ~previous ~server_name ~(config : server_config)
    ?(default_protocol_mode = Legacy_mode)
    ?(requires_read_only_mcp_tools = false) ?host_plugin_root
    ?approval_policy ?permission_profile () =
  (match (approval_policy, permission_profile) with
  | Some approval_policy, Some permission_profile ->
      ignore
        (elicitation_manager_update previous.elicitation
           {
             approval_policy;
             permission_profile;
             servers = [ server_name ];
             reviewer =
               (match !(previous.elicitation.authority) with
               | Some authority -> authority.reviewer
               | None -> None);
           })
  | _ -> ());
  if not config.enabled then
    { previous with servers = List.remove_assoc server_name previous.servers }
  else
    let identity =
      connection_identity_new ~server_name ~config ?host_plugin_root
        ~requires_read_only_mcp_tools ()
    in
    let expected = expected_protocol_mode config default_protocol_mode in
    let startup_timeout_sec =
      match config.startup_timeout_sec with
      | Some secs -> secs
      | None -> default_startup_timeout_sec
    in
    let view_of connection =
      {
        connection;
        protocol_mode =
          (match expected with
          | Some mode -> mode
          | None -> default_protocol_mode);
        tool_filter = tool_filter_of_config config;
        default_tools_approval_mode = approval_mode_of_config config;
        catalog_item_limit = 0;
        refresh_tool_list = true;
      }
    in
    let reused =
      match List.assoc_opt server_name previous.servers with
      | None -> None
      | Some previous_view ->
          let connection = previous_view.connection in
          let reusable_pending =
            (match connection.identity with
            | Some current ->
                connection_identity_equal current identity
            | None -> false)
            && not (startup_complete connection)
            && connection.startup_timeout_sec = startup_timeout_sec
            && not connection.dormant
            && not connection.cancelled
            && expected <> None
            && previous_view.protocol_mode
               = (match expected with
                 | Some mode -> mode
                 | None -> default_protocol_mode)
          in
          let ready_mode = reusable_client connection identity in
          let ready_reusable =
            match (ready_mode, expected) with
            | Some client_mode, Some expected_mode ->
                client_mode = expected_mode
            | _ -> false
          in
          if reusable_pending || ready_reusable then
            Some connection
          else None
    in
    let connection =
      match reused with
      | Some connection ->
          connection.owners <- connection.owners + 1;
          connection
      | None ->
          let client_state =
            match startup_validation_error server_name config with
            | Some error -> Failed error
            | None -> Pending
          in
          connection_new ~identity:(Some identity) ~client_state
            ~startup_timeout_sec ~tools:[]
    in
    {
      previous with
      servers =
        (server_name, view_of connection)
        :: List.remove_assoc server_name previous.servers;
    }

let shares_connection left right server_name =
  match
    ( List.assoc_opt server_name left.servers,
      List.assoc_opt server_name right.servers )
  with
  | Some a, Some b -> a.connection.id = b.connection.id
  | _ -> false

(* Dropping the last owner cancels the connection startup token
   (McpServerConnection Drop). *)
let drop_connection_set set =
  List.iter
    (fun (_, view) ->
      view.connection.owners <- view.connection.owners - 1;
      if view.connection.owners <= 0 then
        view.connection.cancelled <- true)
    set.servers

(* list_all_tools projection for a ready connection: view filter,
   then model-name normalization with the legacy prefix. *)
let list_all_tools set server_name =
  match List.assoc_opt server_name set.servers with
  | None -> []
  | Some view -> (
      match view.connection.client_state with
      | Ready _ ->
          let filtered =
            T.filter_tools view.connection.tools view.tool_filter
          in
          normalize_tools_for_model filtered
            ~prefix_mcp_tool_names:true ~non_prefixed_servers:[]
            ~exposure:Legacy
      | Pending | Failed _ | Closed _ -> [])

(* Binding snapshot captured from a set: filtered tools and the
   view approval mode survive later reconciliation. *)
type binding_snapshot = {
  tools : T.tool_info list;
  approval_mode : string;
}

let capture_binding set server_name =
  match List.assoc_opt server_name set.servers with
  | None -> { tools = []; approval_mode = "auto" }
  | Some view ->
      {
        tools =
          T.filter_tools view.connection.tools view.tool_filter;
        approval_mode = view.default_tools_approval_mode;
      }

let binding_prepare_call snapshot tool_name =
  if
    List.exists
      (fun (tool : T.tool_info) -> tool.T.raw_tool_name = tool_name)
      snapshot.tools
  then Some snapshot.approval_mode
  else None
