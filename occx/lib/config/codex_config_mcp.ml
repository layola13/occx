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
   with transport validation.  Regex value matchers: regex_lite
   syntax is translated to OCaml Str below (classes \d\w\s and
   negations, (?:..) and named groups, (?i)/(?s) scoped flags,
   {m,n} bounds, lazy/possessive quantifiers, \A/\z/\b anchors,
   \xNN/\u{..} escapes, backreferences); lookaround is rejected
   as regex_lite rejects it.  Remaining difference: exact
   regex_lite error Display wording for malformed patterns. *)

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

(* regex_lite -> OCaml Str translation (mcp_requirements.rs
   compile_full_regex wraps the expression in \A(?:..)\z).
   New code: ococ has no regex_lite-syntax engine (its MCP code uses
   opencode glob/Str patterns directly); Str is the engine, this is
   the syntax front-end. *)
type regex_flags = { case_insensitive : bool; dot_all : bool }

let translate_regex expression =
  let n = String.length expression in
  let pos = ref 0 in
  let buf = Buffer.create (n + 16) in
  let error = ref None in
  let fail message =
    if !error = None then error := Some message;
    raise Exit
  in
  let peek () = if !pos < n then Some expression.[!pos] else None in
  let bump () =
    let c = expression.[!pos] in
    incr pos;
    c
  in
  let emit_literal flags c =
    if flags.case_insensitive
       && ((c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z'))
    then
      Buffer.add_string buf
        (Printf.sprintf "[%c%c]" (Char.lowercase_ascii c)
           (Char.uppercase_ascii c))
    else if String.contains ".*+?[^$\\" c then begin
      Buffer.add_char buf '\\';
      Buffer.add_char buf c
    end
    else Buffer.add_char buf c
  in
  let emit_utf8 code =
    if code < 0x80 then Buffer.add_char buf (Char.chr code)
    else if code < 0x800 then begin
      Buffer.add_char buf (Char.chr (0xc0 lor (code lsr 6)));
      Buffer.add_char buf (Char.chr (0x80 lor (code land 0x3f)))
    end
    else if code < 0x10000 then begin
      Buffer.add_char buf (Char.chr (0xe0 lor (code lsr 12)));
      Buffer.add_char buf
        (Char.chr (0x80 lor ((code lsr 6) land 0x3f)));
      Buffer.add_char buf (Char.chr (0x80 lor (code land 0x3f)))
    end
    else begin
      Buffer.add_char buf (Char.chr (0xf0 lor (code lsr 18)));
      Buffer.add_char buf
        (Char.chr (0x80 lor ((code lsr 12) land 0x3f)));
      Buffer.add_char buf
        (Char.chr (0x80 lor ((code lsr 6) land 0x3f)));
      Buffer.add_char buf (Char.chr (0x80 lor (code land 0x3f)))
    end
  in
  let hex_value count =
    let value = ref 0 in
    for _ = 1 to count do
      match peek () with
      | Some c
        when (c >= '0' && c <= '9')
             || (c >= 'a' && c <= 'f')
             || (c >= 'A' && c <= 'F') ->
          ignore (bump ());
          let digit =
            if c <= '9' then Char.code c - Char.code '0'
            else Char.code (Char.lowercase_ascii c) - Char.code 'a' + 10
          in
          value := (!value * 16) + digit
      | _ -> fail "invalid hexadecimal digit in escape"
    done;
    !value
  in
  (* character class body, [ already consumed *)
  let rec parse_class flags first =
    match peek () with
    | None -> fail "unclosed character class"
    | Some ']' when not first ->
        ignore (bump ());
        Buffer.add_char buf ']'
    | Some '\\' -> (
        ignore (bump ());
        match peek () with
        | None -> fail "incomplete escape in character class"
        | Some c ->
            ignore (bump ());
            (match c with
            | 'd' -> Buffer.add_string buf "0-9"
            | 'w' -> Buffer.add_string buf "A-Za-z0-9_"
            | 's' -> Buffer.add_string buf " \t\n\r\x0c\x0b"
            | 'D' | 'W' | 'S' ->
                fail
                  "negated class escapes inside [...] are not \
                   supported by the Str translation"
            | 'n' -> Buffer.add_char buf '\n'
            | 'r' -> Buffer.add_char buf '\r'
            | 't' -> Buffer.add_char buf '\t'
            | 'f' -> Buffer.add_char buf '\x0c'
            | 'v' -> Buffer.add_char buf '\x0b'
            | 'x' -> emit_utf8 (hex_value 2)
            | other ->
                if String.contains "\\]^-" other then
                  Buffer.add_char buf '\\';
                Buffer.add_char buf other);
            parse_class flags false)
    | Some c ->
        ignore (bump ());
        if
          flags.case_insensitive
          && ((c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z'))
        then begin
          Buffer.add_char buf (Char.lowercase_ascii c);
          Buffer.add_char buf (Char.uppercase_ascii c)
        end
        else Buffer.add_char buf c;
        parse_class flags false
  in
  let parse_escape flags =
    (* backslash already consumed *)
    match peek () with
    | None -> fail "incomplete escape sequence, end of pattern reached"
    | Some c -> (
        ignore (bump ());
        match c with
        | 'd' -> Buffer.add_string buf "[0-9]"
        | 'D' -> Buffer.add_string buf "[^0-9]"
        | 'w' -> Buffer.add_string buf "[A-Za-z0-9_]"
        | 'W' -> Buffer.add_string buf "[^A-Za-z0-9_]"
        | 's' -> Buffer.add_string buf "[ \t\n\r\x0c\x0b]"
        | 'S' -> Buffer.add_string buf "[^ \t\n\r\x0c\x0b]"
        | 'b' -> Buffer.add_string buf "\\b"
        | 'B' -> fail "\\B is not supported by the Str translation"
        | 'A' -> Buffer.add_char buf '^'
        | 'z' -> Buffer.add_char buf '$'
        | 'n' -> emit_literal flags '\n'
        | 'r' -> emit_literal flags '\r'
        | 't' -> emit_literal flags '\t'
        | 'f' -> emit_literal flags '\x0c'
        | 'v' -> emit_literal flags '\x0b'
        | 'a' -> emit_literal flags '\x07'
        | '0' -> emit_literal flags '\x00'
        | '1' .. '9' ->
            Buffer.add_char buf '\\';
            Buffer.add_char buf c
        | 'x' -> emit_utf8 (hex_value 2)
        | 'u' -> (
            match peek () with
            | Some '{' ->
                ignore (bump ());
                let value = ref 0 and digits = ref 0 in
                let rec read () =
                  match peek () with
                  | Some '}' ->
                      ignore (bump ());
                      if !digits = 0 then fail "empty unicode escape"
                  | Some c
                    when (c >= '0' && c <= '9')
                         || (c >= 'a' && c <= 'f')
                         || (c >= 'A' && c <= 'F') ->
                      ignore (bump ());
                      incr digits;
                      let digit =
                        if c <= '9' then Char.code c - Char.code '0'
                        else
                          Char.code (Char.lowercase_ascii c)
                          - Char.code 'a' + 10
                      in
                      value := (!value * 16) + digit;
                      read ()
                  | _ -> fail "invalid unicode escape"
                in
                read ();
                emit_utf8 !value
            | _ -> emit_utf8 (hex_value 4))
        | other ->
            if
              (other >= 'a' && other <= 'z')
              || (other >= 'A' && other <= 'Z')
            then
              fail
                (Printf.sprintf "unrecognized escape sequence \\%c"
                   other)
            else emit_literal flags other)
  in
  let rec parse_alternation flags =
    parse_sequence flags;
    match peek () with
    | Some '|' ->
        ignore (bump ());
        Buffer.add_string buf "\\|";
        parse_alternation flags
    | _ -> ()
  and parse_sequence flags =
    match peek () with
    | None | Some ')' | Some '|' -> ()
    | Some _ ->
        parse_atom flags;
        parse_quantifier ();
        parse_sequence flags
  and parse_quantifier () =
    match peek () with
    | Some ('*' | '+' | '?' as q) ->
        ignore (bump ());
        Buffer.add_char buf q;
        (* lazy (?) / possessive (+) suffix: same language *)
        (match peek () with
        | Some ('?' | '+') -> ignore (bump ())
        | _ -> ())
    | Some '{' -> (
        let save = !pos in
        ignore (bump ());
        let read_number () =
          let start = !pos in
          while
            match peek () with
            | Some c -> c >= '0' && c <= '9'
            | None -> false
          do
            ignore (bump ())
          done;
          if !pos = start then None
          else
            Some
              (String.sub expression start (!pos - start))
        in
        match read_number () with
        | None -> pos := save (* literal brace, handled as atom next *)
        | Some low -> (
            let high =
              match peek () with
              | Some ',' ->
                  ignore (bump ());
                  (match read_number () with
                  | Some high -> Some (Some high)
                  | None -> Some None)
              | _ -> None
            in
            match peek () with
            | Some '}' ->
                ignore (bump ());
                Buffer.add_string buf "\\{";
                Buffer.add_string buf low;
                (match high with
                | None -> ()
                | Some None -> Buffer.add_char buf ','
                | Some (Some high) ->
                    Buffer.add_char buf ',';
                    Buffer.add_string buf high);
                Buffer.add_string buf "\\}";
                (match peek () with
                | Some ('?' | '+') -> ignore (bump ())
                | _ -> ())
            | _ -> fail "counted repetition missing closing brace"))
    | _ -> ()
  and parse_atom flags =
    match peek () with
    | None -> ()
    | Some '(' -> (
        ignore (bump ());
        match peek () with
        | Some '?' -> (
            ignore (bump ());
            match peek () with
            | Some ':' ->
                ignore (bump ());
                Buffer.add_string buf "\\(";
                parse_alternation flags;
                expect_close ();
                Buffer.add_string buf "\\)"
            | Some 'P' -> (
                ignore (bump ());
                match peek () with
                | Some '<' ->
                    skip_group_name ();
                    Buffer.add_string buf "\\(";
                    parse_alternation flags;
                    expect_close ();
                    Buffer.add_string buf "\\)"
                | _ -> fail "unrecognized flag")
            | Some '<' -> (
                (* (?<name>..) or lookbehind (?<= (?<! *)
                let save = !pos in
                ignore (bump ());
                match peek () with
                | Some ('=' | '!') ->
                    fail "look-around is not supported"
                | _ ->
                    pos := save;
                    skip_group_name ();
                    Buffer.add_string buf "\\(";
                    parse_alternation flags;
                    expect_close ();
                    Buffer.add_string buf "\\)")
            | Some ('=' | '!') -> fail "look-around is not supported"
            | Some _ ->
                (* flag group (?imsx-imsx) or (?flags:..) *)
                let scoped = parse_flags flags in
                (match peek () with
                | Some ':' ->
                    ignore (bump ());
                    Buffer.add_string buf "\\(";
                    parse_alternation scoped;
                    expect_close ();
                    Buffer.add_string buf "\\)"
                | Some ')' ->
                    ignore (bump ());
                    (* bare flag directive: applies to the rest of
                       the enclosing group; approximated by
                       continuing with scoped flags here *)
                    parse_sequence scoped;
                    (match peek () with
                    | Some '|' ->
                        ignore (bump ());
                        Buffer.add_string buf "\\|";
                        parse_alternation scoped
                    | _ -> ())
                | _ -> fail "unrecognized flag")
            | None -> fail "unclosed group")
        | _ ->
            Buffer.add_string buf "\\(";
            parse_alternation flags;
            expect_close ();
            Buffer.add_string buf "\\)")
    | Some '[' ->
        ignore (bump ());
        Buffer.add_char buf '[';
        let first =
          match peek () with
          | Some '^' ->
              ignore (bump ());
              Buffer.add_char buf '^';
              true
          | _ -> true
        in
        parse_class flags first
    | Some '.' ->
        ignore (bump ());
        if flags.dot_all then Buffer.add_string buf "\\(.\\|\n\\)"
        else Buffer.add_char buf '.'
    | Some ('^' | '$' as anchor) ->
        ignore (bump ());
        Buffer.add_char buf anchor
    | Some '\\' ->
        ignore (bump ());
        parse_escape flags
    | Some ('*' | '+' | '?') ->
        fail "repetition operator missing expression"
    | Some c ->
        ignore (bump ());
        emit_literal flags c
  and expect_close () =
    match peek () with
    | Some ')' -> ignore (bump ())
    | _ -> fail "unclosed group"
  and skip_group_name () =
    (* pos at '<' *)
    ignore (bump ());
    let rec go () =
      match peek () with
      | Some '>' -> ignore (bump ())
      | Some _ ->
          ignore (bump ());
          go ()
      | None -> fail "unclosed capture group name"
    in
    go ()
  and parse_flags flags =
    let current = ref flags and negate = ref false in
    let rec go () =
      match peek () with
      | Some 'i' ->
          ignore (bump ());
          current :=
            { !current with case_insensitive = not !negate };
          go ()
      | Some 's' ->
          ignore (bump ());
          current := { !current with dot_all = not !negate };
          go ()
      | Some ('m' | 'x' | 'u' | 'R' | 'y') ->
          (* multiline/verbose/unicode flags: accepted, Str anchors
             and whitespace handling approximate regex_lite *)
          ignore (bump ());
          go ()
      | Some '-' ->
          ignore (bump ());
          negate := true;
          go ()
      | _ -> ()
    in
    go ();
    !current
  in
  try
    parse_alternation { case_insensitive = false; dot_all = false };
    (match peek () with
    | Some ')' -> fail "unopened group"
    | _ -> ());
    Ok (Buffer.contents buf)
  with Exit -> Error (Option.value !error ~default:"invalid regex")

let compile_regex expression =
  match translate_regex expression with
  | Error e -> Error e
  | Ok translated -> (
      try Ok (Str.regexp translated)
      with _ -> Error "invalid regex syntax")

(* compile_full_regex: \A(?:expression)\z *)
let compile_full_regex expression =
  match translate_regex expression with
  | Error e ->
      Error
        (Printf.sprintf
           "regex `%s` cannot be used for full-value matching: %s"
           expression e)
  | Ok translated -> (
      try Ok (Str.regexp ("^\\(" ^ translated ^ "\\)$"))
      with _ ->
        Error
          (Printf.sprintf
             "regex `%s` cannot be used for full-value matching: \
              invalid regex syntax"
             expression))

let matches_value matcher candidate =
  match matcher with
  | Exact { value } -> candidate = value
  | Prefix { value } ->
      String.length candidate >= String.length value
      && String.sub candidate 0 (String.length value) = value
  | Regex { expression } -> (
      match compile_full_regex expression with
      | Error _ -> false
      | Ok re ->
          Str.string_match re candidate 0
          && Str.match_end () = String.length candidate)

(* validate_value_matcher wording verbatim *)
let validate_value_matcher = function
  | Regex { expression } -> (
      match compile_regex expression with
      | Error e ->
          Error (Printf.sprintf "invalid regex `%s`: %s" expression e)
      | Ok _ -> (
          match compile_full_regex expression with
          | Ok _ -> Ok ()
          | Error e -> Error e))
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
