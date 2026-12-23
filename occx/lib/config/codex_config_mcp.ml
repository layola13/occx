(* MCP server config: full schema + transport validation (OCCX-023).

   Upstream correspondence (baseline 52baeae):
   - RawMcpServerConfig (all fields), McpServerConfig,
     McpServerTransportConfig (Stdio / StreamableHttp),
     McpServerEnvVar, McpServerOAuthConfig, McpServerAuth,
     McpStartupReadiness, McpServerToolConfig, McpHttpHeadersHelper,
     AppToolApproval, McpServerDisabledReason, TryFrom validation
     (throw_if_set wording, "invalid transport", oauth cross-field
     rules): config/src/mcp_types.rs
   - McpEnterpriseManagedAuthConfig / McpServerIdpOAuthConfig /
     McpEmaRegistration / McpEmaAuthScope /
     McpEmaTokenEndpointAuthMethod: config/src/mcp_ema.rs;
     cancellation token shape: config/src/mcp_ema_cancellation.rs
   - matches_requirement / validate_mcp_server_requirement:
     config/src/mcp_requirements.rs (matcher types from
     protocol/src/mcp_policy.rs)
   - http_headers_helper env grants: config/src/mcp_header_helper.rs

   Reuse note: ococ has MCP client code with opencode config semantics
   (lion criterion: surface rewritten); first-pass
   Codex_config_types.mcp_server_config core decode is superseded here
   with transport validation.  Regex value matchers use OCaml Str
   (full-match anchored); upstream regex_lite syntax differences are a
   registered STUB for exotic patterns. *)

module T = Codex_toml
module Ty = Codex_config_types

let default_mcp_server_environment_id = "local"

type app_tool_approval = Ty.app_tool_approval

type mcp_server_disabled_reason =
  | Disabled_unknown
  | Disabled_requirements of Codex_config_requirements.requirement_source
  | Disabled_explicit_and_requirements of
      Codex_config_requirements.requirement_source

type mcp_server_tool_config = {
  approval_mode : app_tool_approval option;
  output_token_limit : int option;
}

type mcp_env_var_source = Local_env | Remote_env

type mcp_server_env_var =
  | Env_name of string
  | Env_config of { name : string; source : string option }

let env_var_name = function
  | Env_name n -> n
  | Env_config { name; _ } -> name

type mcp_ema_token_endpoint_auth_method =
  | Client_secret_basic
  | Client_secret_post
  | Private_key_jwt
  | None_auth_method

type mcp_ema_registration = {
  issuer : string option;
  client_id : string option;
  raw : T.value;
}

type mcp_server_oauth_config = {
  client_id : string option;
  client_secret : string option;
  token_endpoint_auth_method : mcp_ema_token_endpoint_auth_method option;
  callback_url : string option;
  callback_port : int option;
  authorization_server_issuer : string option;
  ema_registration : mcp_ema_registration option;
}

type mcp_server_auth = Auth_oauth | Auth_chatgpt | Auth_ema
(* serde: "oauth" (default) / "chatgpt" / "ema_auth" *)

let mcp_server_auth_of_string = function
  | "oauth" -> Some Auth_oauth
  | "chatgpt" -> Some Auth_chatgpt
  | "ema_auth" -> Some Auth_ema
  | _ -> None

type mcp_startup_readiness = Connection | Catalog
(* serde snake_case; default Connection *)

type mcp_http_headers_helper = {
  command : string;
  env_vars : mcp_server_env_var list option;
}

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
      http_headers_helper : mcp_http_headers_helper option;
      http_headers_helper_env_vars : string list option;
    }

type mcp_server_config = {
  name : string;
  transport : mcp_server_transport_config;
  auth : mcp_server_auth;
  environment_id : string;
  enabled : bool;
  required : bool;
  startup_readiness : mcp_startup_readiness;
  supports_parallel_tool_calls : bool;
  tool_input_schema_max_bytes : int option;
  omit_tools_from : string list option;
  disabled_reason : mcp_server_disabled_reason option;
  upstream_url : string option;
  startup_timeout_sec : float option;
  tool_timeout_sec : float option;
  default_tools_approval_mode : app_tool_approval option;
  enabled_tools : string list option;
  disabled_tools : string list option;
  scopes : string list option;
  oauth : mcp_server_oauth_config option;
  oauth_resource : string option;
  tools : (string * mcp_server_tool_config) list;
  raw : T.value;
}

(* RawMcpServerConfig field names, declaration order *)
let raw_mcp_server_field_names =
  [
    "command";
    "args";
    "env";
    "env_vars";
    "cwd";
    "http_headers";
    "env_http_headers";
    "url";
    "bearer_token";
    "bearer_token_env_var";
    "http_headers_helper";
    "http_headers_helper_env_vars";
    "environment_id";
    "auth";
    "startup_timeout_sec";
    "startup_timeout_ms";
    "tool_timeout_sec";
    "enabled";
    "required";
    "startup_readiness";
    "supports_parallel_tool_calls";
    "tool_input_schema_max_bytes";
    "omit_tools_from";
    "default_tools_approval_mode";
    "enabled_tools";
    "disabled_tools";
    "scopes";
    "oauth";
    "oauth_resource";
    "_name";
    "tools";
  ]

let ( let* ) = Result.bind

let opt_string raw key =
  match T.get key raw with
  | None -> Ok None
  | Some (T.String s) -> Ok (Some s)
  | Some v ->
      Error
        (Printf.sprintf "invalid type: %s, expected a string for key `%s`"
           (T.type_name v) key)

let opt_bool raw key =
  match T.get key raw with
  | None -> Ok None
  | Some (T.Boolean b) -> Ok (Some b)
  | Some v ->
      Error
        (Printf.sprintf "invalid type: %s, expected a boolean for key `%s`"
           (T.type_name v) key)

let opt_string_list raw key =
  match T.get key raw with
  | None -> Ok None
  | Some (T.Array xs) ->
      let rec go acc = function
        | [] -> Ok (Some (List.rev acc))
        | T.String s :: rest -> go (s :: acc) rest
        | v :: _ ->
            Error
              (Printf.sprintf
                 "invalid type: %s, expected a string for key `%s`"
                 (T.type_name v) key)
      in
      go [] xs
  | Some v ->
      Error
        (Printf.sprintf "invalid type: %s, expected a sequence for key `%s`"
           (T.type_name v) key)

let opt_string_map raw key =
  match T.get key raw with
  | None -> Ok None
  | Some (T.Table entries) ->
      let rec go acc = function
        | [] -> Ok (Some (List.rev acc))
        | (k, T.String s) :: rest -> go ((k, s) :: acc) rest
        | (k, v) :: _ ->
            Error
              (Printf.sprintf
                 "invalid type: %s, expected a string for key `%s.%s`"
                 (T.type_name v) key k)
      in
      go [] entries
  | Some v ->
      Error
        (Printf.sprintf "invalid type: %s, expected a map for key `%s`"
           (T.type_name v) key)

let decode_env_vars raw =
  match T.get "env_vars" raw with
  | None -> Ok None
  | Some (T.Array xs) ->
      let rec go acc = function
        | [] -> Ok (Some (List.rev acc))
        | T.String s :: rest -> go (Env_name s :: acc) rest
        | (T.Table _ as t) :: rest -> (
            match T.get "name" t with
            | Some (T.String name) ->
                let source =
                  match T.get "source" t with
                  | Some (T.String s) -> Some s
                  | _ -> None
                in
                go (Env_config { name; source } :: acc) rest
            | _ -> Error "missing field `name`")
        | v :: _ ->
            Error
              (Printf.sprintf "invalid type: %s, expected enum \
                               McpServerEnvVar" (T.type_name v))
      in
      go [] xs
  | Some v ->
      Error
        (Printf.sprintf "invalid type: %s, expected a sequence for key \
                         `env_vars`" (T.type_name v))

let decode_oauth raw =
  match T.get "oauth" raw with
  | None -> Ok None
  | Some (T.Table _ as t) ->
      let* client_id = opt_string t "client_id" in
      let* client_secret = opt_string t "client_secret" in
      let* callback_url = opt_string t "callback_url" in
      let* authorization_server_issuer =
        opt_string t "authorization_server_issuer"
      in
      let callback_port =
        match T.get "callback_port" t with
        | Some (T.Integer i) -> Some (Int64.to_int i)
        | _ -> None
      in
      let token_endpoint_auth_method =
        match T.get "token_endpoint_auth_method" t with
        | Some (T.String "client_secret_basic") -> Some Client_secret_basic
        | Some (T.String "client_secret_post") -> Some Client_secret_post
        | Some (T.String "private_key_jwt") -> Some Private_key_jwt
        | Some (T.String "none") -> Some None_auth_method
        | _ -> None
      in
      let ema_registration =
        match T.get "ema_registration" t with
        | Some (T.Table _ as reg) ->
            Some
              {
                issuer =
                  (match T.get "issuer" reg with
                  | Some (T.String s) -> Some s
                  | _ -> None);
                client_id =
                  (match T.get "client_id" reg with
                  | Some (T.String s) -> Some s
                  | _ -> None);
                raw = reg;
              }
        | _ -> None
      in
      Ok
        (Some
           {
             client_id;
             client_secret;
             token_endpoint_auth_method;
             callback_url;
             callback_port;
             authorization_server_issuer;
             ema_registration;
           })
  | Some v ->
      Error
        (Printf.sprintf "invalid type: %s, expected struct \
                         McpServerOAuthConfig" (T.type_name v))

let decode_tools raw =
  match T.get "tools" raw with
  | None -> Ok []
  | Some (T.Table entries) ->
      let rec go acc = function
        | [] -> Ok (List.rev acc)
        | (name, (T.Table _ as t)) :: rest ->
            let approval_mode =
              match T.get "approval_mode" t with
              | Some (T.String s) -> Ty.app_tool_approval_of_string s
              | _ -> None
            in
            let output_token_limit =
              match T.get "output_token_limit" t with
              | Some (T.Integer i) -> Some (Int64.to_int i)
              | _ -> None
            in
            go ((name, { approval_mode; output_token_limit }) :: acc) rest
        | (name, v) :: _ ->
            Error
              (Printf.sprintf
                 "invalid type: %s, expected struct McpServerToolConfig \
                  for key `tools.%s`"
                 (T.type_name v) name)
      in
      go [] entries
  | Some v ->
      Error
        (Printf.sprintf "invalid type: %s, expected a map for key `tools`"
           (T.type_name v))

let throw_if_set transport field = function
  | None -> Ok ()
  | Some _ ->
      Error (Printf.sprintf "%s is not supported for %s" field transport)

let decode_mcp_server name raw =
  match raw with
  | T.Table _ ->
      let* command = opt_string raw "command" in
      let* args = opt_string_list raw "args" in
      let* env = opt_string_map raw "env" in
      let* env_vars = decode_env_vars raw in
      let* cwd = opt_string raw "cwd" in
      let* http_headers = opt_string_map raw "http_headers" in
      let* env_http_headers = opt_string_map raw "env_http_headers" in
      let* url = opt_string raw "url" in
      let* bearer_token = opt_string raw "bearer_token" in
      let* bearer_token_env_var = opt_string raw "bearer_token_env_var" in
      let* http_headers_helper = opt_string raw "http_headers_helper" in
      let* http_headers_helper_env_vars =
        opt_string_list raw "http_headers_helper_env_vars"
      in
      let* environment_id = opt_string raw "environment_id" in
      let* auth =
        match T.get "auth" raw with
        | None -> Ok None
        | Some (T.String s) -> (
            match mcp_server_auth_of_string s with
            | Some a -> Ok (Some a)
            | None ->
                Error
                  (Printf.sprintf
                     "unknown variant `%s`, expected one of `oauth`, \
                      `chatgpt`, `ema_auth`"
                     s))
        | Some v ->
            Error
              (Printf.sprintf "invalid type: %s, expected enum McpServerAuth"
                 (T.type_name v))
      in
      let timeout key =
        match T.get key raw with
        | None -> Ok None
        | Some (T.Integer i) -> Ok (Some (Int64.to_float i))
        | Some (T.Float f) -> Ok (Some f)
        | Some v ->
            Error
              (Printf.sprintf "invalid type: %s, expected f64 for key `%s`"
                 (T.type_name v) key)
      in
      let* startup_timeout_sec = timeout "startup_timeout_sec" in
      let* startup_timeout_ms =
        match T.get "startup_timeout_ms" raw with
        | None -> Ok None
        | Some (T.Integer i) -> Ok (Some i)
        | Some v ->
            Error
              (Printf.sprintf "invalid type: %s, expected u64 for key \
                               `startup_timeout_ms`" (T.type_name v))
      in
      let startup_timeout_sec =
        match (startup_timeout_sec, startup_timeout_ms) with
        | Some sec, _ -> Some sec
        | None, Some ms -> Some (Int64.to_float ms /. 1000.0)
        | None, None -> None
      in
      let* tool_timeout_sec = timeout "tool_timeout_sec" in
      let* enabled = opt_bool raw "enabled" in
      let* required = opt_bool raw "required" in
      let* startup_readiness =
        match T.get "startup_readiness" raw with
        | None -> Ok Connection
        | Some (T.String "connection") -> Ok Connection
        | Some (T.String "catalog") -> Ok Catalog
        | Some (T.String s) ->
            Error
              (Printf.sprintf
                 "unknown variant `%s`, expected `connection` or `catalog`" s)
        | Some v ->
            Error
              (Printf.sprintf "invalid type: %s, expected enum \
                               McpStartupReadiness" (T.type_name v))
      in
      let* supports_parallel_tool_calls =
        opt_bool raw "supports_parallel_tool_calls"
      in
      let tool_input_schema_max_bytes =
        match T.get "tool_input_schema_max_bytes" raw with
        | Some (T.Integer i) -> Some (Int64.to_int i)
        | _ -> None
      in
      let* omit_tools_from = opt_string_list raw "omit_tools_from" in
      let* default_tools_approval_mode =
        match T.get "default_tools_approval_mode" raw with
        | None -> Ok None
        | Some (T.String s) -> (
            match Ty.app_tool_approval_of_string s with
            | Some a -> Ok (Some a)
            | None ->
                Error
                  (Printf.sprintf
                     "unknown variant `%s`, expected one of `auto`, \
                      `prompt`, `writes`, `approve`"
                     s))
        | Some v ->
            Error
              (Printf.sprintf "invalid type: %s, expected enum \
                               AppToolApproval" (T.type_name v))
      in
      let* enabled_tools = opt_string_list raw "enabled_tools" in
      let* disabled_tools = opt_string_list raw "disabled_tools" in
      let* scopes = opt_string_list raw "scopes" in
      let* oauth = decode_oauth raw in
      let* oauth_resource = opt_string raw "oauth_resource" in
      let* tools = decode_tools raw in
      let* transport =
        match command with
        | Some command ->
            let* () = throw_if_set "stdio" "url" url in
            let* () =
              throw_if_set "stdio" "bearer_token_env_var" bearer_token_env_var
            in
            let* () = throw_if_set "stdio" "bearer_token" bearer_token in
            let* () =
              throw_if_set "stdio" "http_headers_helper" http_headers_helper
            in
            let* () = throw_if_set "stdio" "http_headers" http_headers in
            let* () =
              throw_if_set "stdio" "env_http_headers" env_http_headers
            in
            let* () = throw_if_set "stdio" "oauth" oauth in
            let* () = throw_if_set "stdio" "oauth_resource" oauth_resource in
            let* () = throw_if_set "stdio" "auth" auth in
            Ok
              (Stdio
                 {
                   command;
                   args = Option.value args ~default:[];
                   env;
                   env_vars = Option.value env_vars ~default:[];
                   cwd;
                 })
        | None -> (
            match url with
            | Some url ->
                let* () = throw_if_set "streamable_http" "args" args in
                let* () = throw_if_set "streamable_http" "env" env in
                let* () = throw_if_set "streamable_http" "env_vars" env_vars in
                let* () = throw_if_set "streamable_http" "cwd" cwd in
                let* () =
                  throw_if_set "streamable_http" "bearer_token" bearer_token
                in
                let* () =
                  match http_headers_helper with
                  | Some helper when String.trim helper = "" ->
                      Error "http_headers_helper must not be empty"
                  | _ -> Ok ()
                in
                let* () =
                  match (environment_id, http_headers_helper) with
                  | Some env_id, Some _
                    when env_id <> default_mcp_server_environment_id ->
                      Error
                        "http_headers_helper is only supported for local \
                         MCP servers"
                  | _ -> Ok ()
                in
                Ok
                  (Streamable_http
                     {
                       url;
                       bearer_token_env_var;
                       http_headers;
                       env_http_headers;
                       http_headers_helper =
                         Option.map
                           (fun command -> { command; env_vars = None })
                           http_headers_helper;
                       http_headers_helper_env_vars;
                     })
            | None -> Error "invalid transport")
      in
      let auth = Option.value auth ~default:Auth_oauth in
      let* () =
        match oauth with
        | Some { client_secret = Some secret; client_id; _ } ->
            if String.trim secret = "" then
              Error "oauth.client_secret must not be empty"
            else if
              match client_id with
              | None -> true
              | Some id -> String.trim id = ""
            then Error "oauth.client_secret requires oauth.client_id"
            else Ok ()
        | _ -> Ok ()
      in
      let* () =
        match oauth with
        | Some { token_endpoint_auth_method = Some _; client_secret; _ } ->
            if auth <> Auth_ema then
              Error
                "oauth.token_endpoint_auth_method requires auth = \
                 \"ema_auth\""
            else if client_secret = None then
              Error
                "oauth.token_endpoint_auth_method requires \
                 oauth.client_secret"
            else Ok ()
        | _ -> Ok ()
      in
      let* () =
        if
          auth <> Auth_ema
          &&
          match oauth with
          | Some { authorization_server_issuer = Some _; _ } -> true
          | _ -> false
        then
          Error
            "oauth.authorization_server_issuer requires auth = \"ema_auth\""
        else Ok ()
      in
      Ok
        {
          name;
          transport;
          auth;
          environment_id =
            Option.value environment_id
              ~default:default_mcp_server_environment_id;
          enabled = Option.value enabled ~default:true;
          required = Option.value required ~default:false;
          startup_readiness;
          supports_parallel_tool_calls =
            Option.value supports_parallel_tool_calls ~default:false;
          tool_input_schema_max_bytes;
          omit_tools_from;
          disabled_reason = None;
          upstream_url = None;
          startup_timeout_sec;
          tool_timeout_sec;
          default_tools_approval_mode;
          enabled_tools;
          disabled_tools;
          scopes;
          oauth;
          oauth_resource;
          tools;
          raw;
        }
  | v ->
      Error
        (Printf.sprintf "invalid type: %s, expected struct McpServerConfig"
           (T.type_name v))

(* ---------- EMA (mcp_ema.rs) ---------- *)

type mcp_server_idp_oauth_config = {
  issuer : string;
  client_id : string;
  client_secret : string option;
  token_endpoint_auth_method : mcp_ema_token_endpoint_auth_method option;
}

type mcp_enterprise_managed_auth_config = {
  idp : mcp_server_idp_oauth_config;
  raw : T.value;
}

let decode_enterprise_managed_auth raw =
  match T.get "idp" raw with
  | Some (T.Table _ as idp) ->
      let* issuer = opt_string idp "issuer" in
      let* client_id = opt_string idp "client_id" in
      let* client_secret = opt_string idp "client_secret" in
      (match (issuer, client_id) with
      | Some issuer, Some client_id ->
          Ok
            {
              idp =
                {
                  issuer;
                  client_id;
                  client_secret;
                  token_endpoint_auth_method = None;
                };
              raw;
            }
      | _ -> Error "missing field `issuer` or `client_id`")
  | _ -> Error "missing field `idp`"

(* McpEmaCancellation: cooperative cancellation flag *)
type mcp_ema_cancellation = { cancelled : bool ref }

let ema_cancellation_new () = { cancelled = ref false }
let ema_cancel c = c.cancelled := true
let ema_is_cancelled c = !(c.cancelled)

(* ---------- requirements matching (mcp_requirements.rs) ---------- *)

type mcp_server_value_matcher =
  | Exact of { value : string }
  | Prefix of { value : string }
  | Regex of { expression : string }

type mcp_server_identity =
  | Identity_command of { command : string }
  | Identity_url of { url : string }

type mcp_server_requirement =
  | Requirement_identity of mcp_server_identity
  | Requirement_command of {
      executable : string;
      args : mcp_server_value_matcher list;
    }
  | Requirement_url of mcp_server_value_matcher

let matches_value matcher candidate =
  match matcher with
  | Exact { value } -> candidate = value
  | Prefix { value } ->
      String.length candidate >= String.length value
      && String.sub candidate 0 (String.length value) = value
  | Regex { expression } -> (
      (* full-value matching: \A(?:expr)\z upstream *)
      try
        let re = Str.regexp ("^\\(" ^ expression ^ "\\)$") in
        Str.string_match re candidate 0
        && Str.match_end () = String.length candidate
      with _ -> false)

let validate_value_matcher = function
  | Regex { expression } -> (
      try
        ignore (Str.regexp expression);
        Ok ()
      with _ ->
        Error (Printf.sprintf "invalid regex `%s`" expression))
  | _ -> Ok ()

let validate_mcp_server_requirement = function
  | Requirement_identity _ -> Ok ()
  | Requirement_command { args; _ } ->
      let rec go i = function
        | [] -> Ok ()
        | matcher :: rest -> (
            match validate_value_matcher matcher with
            | Ok () -> go (i + 1) rest
            | Error e ->
                Error
                  (Printf.sprintf "invalid argument matcher at index %d: %s"
                     i e))
      in
      go 0 args
  | Requirement_url matcher -> validate_value_matcher matcher

let matches_requirement server requirement =
  match (requirement, server.transport) with
  | Requirement_identity (Identity_command { command = want }), Stdio { command = got; _ } ->
      got = want
  | Requirement_identity (Identity_url { url = want }), Streamable_http { url = got; _ } ->
      Option.value server.upstream_url ~default:got = want
  | Requirement_command { executable; args = matchers }, Stdio { command; args; _ } ->
      executable = command
      && List.length matchers = List.length args
      && List.for_all2 matches_value matchers args
  | Requirement_url matcher, Streamable_http { url; _ } ->
      matches_value matcher (Option.value server.upstream_url ~default:url)
  | _ -> false

(* ---------- header helper grants (mcp_header_helper.rs) ---------- *)

let is_valid_env_var_name name =
  name <> ""
  && String.for_all
       (fun c ->
         (c >= 'a' && c <= 'z')
         || (c >= 'A' && c <= 'Z')
         || (c >= '0' && c <= '9')
         || c = '_')
       name
  && not (name.[0] >= '0' && name.[0] <= '9')
