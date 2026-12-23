(* MCP surface skeleton (OCCX-027), transcribed from upstream
   (baseline 52baeae):
   - config: codex-rs/config/src/mcp_types.rs (McpServerConfig,
     RawMcpServerConfig, McpServerTransportConfig, AppToolApproval,
     McpServerAuth, McpStartupReadiness, McpServerToolConfig,
     McpServerEnvVar, McpServerOAuthConfig) and
     config/src/config_toml.rs ([mcp_servers] table:
     HashMap<String, McpServerConfig>)
   - app-server MCP methods: app-server-protocol/src/protocol/v2/mcp.rs
     (ListMcpServerStatusParams, McpServerStatus,
     McpServerToolCallParams/Response, McpResourceReadParams)
   - tool naming: codex-rs/codex-mcp/src/mcp/mod.rs
     (MCP_TOOL_NAME_PREFIX/DELIMITER, sanitize_responses_api_tool_name)
     and codex-mcp/src/tools.rs (LEGACY_MCP_TOOL_NAME_PREFIX "mcp__")
   - MCP wire methods tools/list, tools/call, resources/list,
     resources/read, initialize, notifications/initialized:
     codex-mcp/src/rmcp_client.rs + connection_manager.rs pagination
     wording.
   Reuse note: ococ lib/mcp.ml (read-only reference, no dune
   dependency) already implements an MCP client with the same
   initialize/tools/list/tools/call framing; its transport should be
   adapted here in OCCX-027 proper instead of rewritten.
   STUB: no transport is started from this module yet; functions
   that would talk to a server return the stub error below. *)

module J = Codex_json

(* ---------- config types (config/src/mcp_types.rs) ---------- *)

(* #[serde(rename_all="snake_case")] enum AppToolApproval
   { #[default] Auto, Prompt, Writes, Approve } *)
type app_tool_approval = Auto | Prompt | Writes | Approve

let app_tool_approval_to_string = function
  | Auto -> "auto"
  | Prompt -> "prompt"
  | Writes -> "writes"
  | Approve -> "approve"

let app_tool_approval_of_string = function
  | "auto" -> Some Auto
  | "prompt" -> Some Prompt
  | "writes" -> Some Writes
  | "approve" -> Some Approve
  | _ -> None

(* AppToolApproval::restrict_to, transcribed verbatim:
   "Requires approval whenever either policy could require it." *)
let restrict_to self requested =
  match (self, requested) with
  | Prompt, _ | _, Prompt -> Prompt
  | Approve, mode | mode, Approve -> mode
  | Auto, Auto -> Auto
  | Writes, Writes -> Writes
  | Auto, Writes | Writes, Auto -> Prompt

(* McpServerToolConfig { approval_mode, output_token_limit } *)
type mcp_server_tool_config = {
  approval_mode : app_tool_approval option;
  output_token_limit : int option;
}

(* #[serde(untagged)] enum McpServerEnvVar
   { Name(String), Config { name, source } } *)
type mcp_server_env_var =
  | Env_name of string
  | Env_config of { name : string; source : string option }

(* enum McpServerAuth { #[default] OAuth="oauth", ChatGpt="chatgpt",
   EmaAuth="ema_auth" } *)
type mcp_server_auth = OAuth | Chat_gpt | Ema_auth

let mcp_server_auth_to_string = function
  | OAuth -> "oauth"
  | Chat_gpt -> "chatgpt"
  | Ema_auth -> "ema_auth"

(* enum McpStartupReadiness { #[default] Connection, Catalog }
   (snake_case: "connection" / "catalog") *)
type mcp_startup_readiness = Connection | Catalog

(* McpServerOAuthConfig field inventory (wire/TOML names verbatim):
   client_id, client_secret, token_endpoint_auth_method,
   callback_url, callback_port, authorization_server_issuer,
   ema_registration.  STUB: OAuth flow itself is OCCX-027/048;
   secret-bearing fields are carried opaquely and never logged. *)
let mcp_server_oauth_config_fields =
  [
    "client_id"; "client_secret"; "token_endpoint_auth_method";
    "callback_url"; "callback_port"; "authorization_server_issuer";
    "ema_registration";
  ]

(* #[serde(untagged)] enum McpServerTransportConfig *)
type mcp_server_transport_config =
  | Stdio of {
      command : string;
      args : string list;
      env : (string * string) list option;
      env_vars : mcp_server_env_var list;
      cwd : string option;
    }
  | Streamable_http of {
      url : string;
      bearer_token_env_var : string option;
      http_headers : (string * string) list option;
      env_http_headers : (string * string) list option;
      (* STUB: http_headers_helper (McpHttpHeadersHelper
         { command, env_vars }) carried raw; helper execution is
         OCCX-027.  Upstream: config/src/mcp_types.rs. *)
      http_headers_helper : J.t option;
      http_headers_helper_env_vars : string list option;
    }

(* McpServerConfig (effective, post-validation).  Defaults per
   upstream: environment_id "local"
   (DEFAULT_MCP_SERVER_ENVIRONMENT_ID), enabled true, required
   false, supports_parallel_tool_calls false. *)
let default_mcp_server_environment_id = "local"

type mcp_server_config = {
  transport : mcp_server_transport_config;
  auth : mcp_server_auth;
  environment_id : string;
  enabled : bool;
  required : bool;
  startup_readiness : mcp_startup_readiness;
  supports_parallel_tool_calls : bool;
  tool_input_schema_max_bytes : int option;
  (* STUB: omit_tools_from (Vec<ToolExposureSurface>) raw until the
     tools track lands; upstream config/src/mcp_types.rs. *)
  omit_tools_from : J.t option;
  startup_timeout_sec : float option;
  tool_timeout_sec : float option;
  default_tools_approval_mode : app_tool_approval option;
  enabled_tools : string list option;
  disabled_tools : string list option;
  scopes : string list option;
  oauth : J.t option;
  oauth_resource : string option;
  tools : (string * mcp_server_tool_config) list;
}

(* RawMcpServerConfig TOML field inventory, verbatim
   (config/src/mcp_types.rs).  Validation rules transcribed as
   notes: exactly one of command/url selects the transport;
   `bearer_token` is unsupported -- config/src/mcp_edit.rs wording:
   "mcp_servers.{server_name} uses unsupported `bearer_token`; set
   `bearer_token_env_var`." *)
let raw_mcp_server_config_fields =
  [
    "command"; "args"; "env"; "env_vars"; "cwd"; "http_headers";
    "env_http_headers"; "url"; "bearer_token"; "bearer_token_env_var";
    "http_headers_helper"; "http_headers_helper_env_vars";
    "environment_id"; "auth"; "startup_timeout_sec";
    "startup_timeout_ms"; "tool_timeout_sec"; "enabled"; "required";
    "startup_readiness"; "supports_parallel_tool_calls";
    "tool_input_schema_max_bytes"; "omit_tools_from";
    "default_tools_approval_mode"; "enabled_tools"; "disabled_tools";
    "scopes"; "oauth"; "oauth_resource"; "_name"; "tools";
  ]

(* [mcp_servers.*] table: name -> config, order preserved. *)
type mcp_servers = (string * mcp_server_config) list

(* Tool exposure filter: enabled_tools allow-list first, then
   disabled_tools deny-list (upstream doc comments on
   McpServerConfig::enabled_tools / disabled_tools). *)
let tool_is_enabled (config : mcp_server_config) tool_name =
  let allowed =
    match config.enabled_tools with
    | None -> true
    | Some names -> List.mem tool_name names
  in
  let denied =
    match config.disabled_tools with
    | None -> false
    | Some names -> List.mem tool_name names
  in
  allowed && not denied

(* Effective approval mode for one tool: per-tool override wins
   over default_tools_approval_mode, default Auto. *)
let tool_approval_mode (config : mcp_server_config) tool_name =
  match List.assoc_opt tool_name config.tools with
  | Some { approval_mode = Some mode; _ } -> mode
  | _ -> (
      match config.default_tools_approval_mode with
      | Some mode -> mode
      | None -> Auto)

(* ---------- tool naming (codex-mcp/src/mcp/mod.rs) ---------- *)

let mcp_tool_name_prefix = "mcp"
let mcp_tool_name_delimiter = "__"

(* sanitize_responses_api_tool_name, transcribed verbatim: keep
   ASCII alphanumerics and '_', replace everything else with '_',
   empty becomes "_".  (Upstream iterates Unicode chars; non-ASCII
   becomes one '_' per char -- byte-wise here, so multi-byte chars
   become one '_' per byte.  STUB: match char-wise in OCCX-027.) *)
let sanitize_responses_api_tool_name name =
  let buf = Buffer.create (String.length name) in
  String.iter
    (fun c ->
      if
        (c >= 'a' && c <= 'z')
        || (c >= 'A' && c <= 'Z')
        || (c >= '0' && c <= '9')
        || c = '_'
      then Buffer.add_char buf c
      else Buffer.add_char buf '_')
    name;
  let sanitized = Buffer.contents buf in
  if sanitized = "" then "_" else sanitized

(* Legacy model-visible name: mcp__<server>__<tool>
   (tools.rs LEGACY_MCP_TOOL_NAME_PREFIX = "mcp__"). *)
let legacy_tool_name ~server_name ~tool_name =
  sanitize_responses_api_tool_name
    ("mcp__" ^ server_name ^ "__" ^ tool_name)

(* ---------- MCP wire protocol types ---------- *)

(* JSON-RPC 2.0 framing for MCP proper (unlike app-server, MCP does
   send "jsonrpc":"2.0"; cf. ococ lib/mcp.ml request builders). *)
let mcp_request ~id ~method_ ~params =
  J.Object
    [
      ("jsonrpc", J.String "2.0");
      ("id", J.int id);
      ("method", J.String method_);
      ("params", params);
    ]

let mcp_notification ~method_ ~params =
  J.Object
    [
      ("jsonrpc", J.String "2.0");
      ("method", J.String method_);
      ("params", params);
    ]

(* initialize params shape (MCP spec 2025-06-18, as used by
   codex-mcp rmcp client).  STUB: capability negotiation details
   (elicitation/roots/sampling) land with the transport in
   OCCX-027; upstream codex-mcp/src/rmcp_client.rs. *)
let initialize_params ~client_name ~client_version ~protocol_version =
  J.Object
    [
      ("protocolVersion", J.String protocol_version);
      ("capabilities", J.Object []);
      ( "clientInfo",
        J.Object
          [ ("name", J.String client_name); ("version", J.String client_version) ]
      );
    ]

(* tools/list: params { cursor? }, result { tools: [Tool],
   nextCursor? }.  Pagination errors transcribed from
   codex-mcp/src/pagination.rs / connection_manager.rs:
   "tools/list returned a repeated pagination cursor",
   "tools/list exceeded the pagination limit of {n} pages",
   "tools/list exceeded the catalog limit of {n} items",
   "tools/list pagination timed out after {n}s". *)
type mcp_tool = {
  name : string;
  title : string option;
  description : string option;
  input_schema : J.t;
  output_schema : J.t option;
  annotations : J.t option;
  meta : J.t option;
}

let mcp_tool_of_json json =
  match J.string_field "name" json with
  | None -> None
  | Some name ->
      Some
        {
          name;
          title = J.string_field "title" json;
          description = J.string_field "description" json;
          input_schema =
            (match J.find "inputSchema" json with
            | Some s -> s
            | None -> J.Object []);
          output_schema = J.find "outputSchema" json;
          annotations = J.find "annotations" json;
          meta = J.find "_meta" json;
        }

let tools_list_params ?cursor () =
  match cursor with
  | None -> J.Object []
  | Some cursor -> J.Object [ ("cursor", J.String cursor) ]

(* tools/call: params { name, arguments?, _meta? }, result
   { content: [...], structuredContent?, isError?, _meta? }
   (mirrors v2/mcp.rs McpServerToolCallResponse). *)
let tools_call_params ~name ~arguments ~meta =
  let fields = [ ("name", J.String name) ] in
  let fields =
    match arguments with
    | None -> fields
    | Some a -> fields @ [ ("arguments", a) ]
  in
  let fields =
    match meta with None -> fields | Some m -> fields @ [ ("_meta", m) ]
  in
  J.Object fields

type tool_call_result = {
  content : J.t list;
  structured_content : J.t option;
  is_error : bool option;
  meta : J.t option;
}

let tool_call_result_of_json json =
  {
    content =
      (match J.find "content" json with
      | Some (J.Array items) -> items
      | _ -> []);
    structured_content = J.find "structuredContent" json;
    is_error = J.bool_field "isError" json;
    meta = J.find "_meta" json;
  }

(* resources/list, resources/read params (MCP spec; app-server
   surface is mcpServer/resource/read, v2/mcp.rs
   McpResourceReadParams { _meta?, threadId?, originCallId?,
   server, environmentId?, uri, connectorId?, target? }). *)
let resources_read_params ~uri = J.Object [ ("uri", J.String uri) ]

(* ---------- app-server MCP method params (v2/mcp.rs) ---------- *)

let list_mcp_server_status_params_fields =
  [
    "cursor"; "limit"; "detail"; "threadId"; "serverName";
    "connectorId"; "environmentId";
  ]

(* McpServerStatus fields, verbatim. *)
let mcp_server_status_fields =
  [
    "name"; "environmentId"; "runtimeStatus"; "pluginId"; "httpOrigin";
    "httpUrl"; "serverInfo"; "serverCapabilities"; "toolListMeta";
    "tools"; "toolsError"; "resources"; "resourceTemplates";
    "authStatus";
  ]

(* McpServerToolCallParams { threadId, server, environmentId?, tool,
   arguments?, _meta? } *)
type mcp_server_tool_call_params = {
  thread_id : string;
  server : string;
  environment_id : string option;
  tool : string;
  arguments : J.t option;
  meta : J.t option;
}

let mcp_server_tool_call_params_of_json params
    : (mcp_server_tool_call_params, string) result =
  let params = match params with Some p -> p | None -> J.Object [] in
  match
    ( J.string_field "threadId" params,
      J.string_field "server" params,
      J.string_field "tool" params )
  with
  | None, _, _ -> Error "missing field `threadId`"
  | _, None, _ -> Error "missing field `server`"
  | _, _, None -> Error "missing field `tool`"
  | Some thread_id, Some server, Some tool ->
      Ok
        {
          thread_id;
          server;
          environment_id = J.string_field "environmentId" params;
          tool;
          arguments = J.find "arguments" params;
          meta = J.find "_meta" params;
        }

(* STUB: MCP transport (stdio child process + streamable HTTP) not
   started yet.  Todo OCCX-027: adapt ococ lib/mcp.ml /
   lib/mcp_remote.ml client framing to codex-mcp semantics
   (connection_manager.rs catalog caching, rmcp_client.rs timeouts:
   "timed out awaiting tools/call after {n}s"). *)
let stub_error method_ =
  Codex_rpc.method_not_found (method_ ^ " is not implemented yet")
