(* Model provider registry surface, second-pass breadth.
   Upstream: model-provider-info/src/lib.rs (ModelProviderInfo,
   WireApi, built-ins, merge rules, validation wording),
   model-provider-info/src/capabilities.rs,
   model-provider-info/src/gateway_oauth.rs,
   model-provider-info/src/oauth_session.rs,
   codex-client/src/provider.rs (via Codex_retry.api_provider).
   Reuse: ococ lib/runner_provider.ml provider assembly carries
   opencode semantics, so the surface is re-transcribed per lion
   criterion; header-map/env mechanics follow the same shape.
   Config-file decoding of these fields is the config track's;
   this module is the typed registry + validation + defaults. *)

(* ---------- constants, verbatim ---------- *)

let residency_header_name = Codex_auth.residency_header_name

type residency_requirement = Codex_auth.residency_requirement = Us

let residency_requirement_to_string =
  Codex_auth.residency_requirement_to_string

let residency_requirement_of_string = function
  | "us" -> Some Us
  | _ -> None

let set_managed_residency_requirement =
  Codex_auth.set_managed_residency_requirement

let read_managed_residency_requirement =
  Codex_auth.read_managed_residency_requirement

let default_stream_idle_timeout_ms = 300_000L
let default_stream_max_retries = 5L
let default_request_max_retries = 4L
let default_credential_export_timeout_ms = 30_000L
let default_aws_auth_refresh_timeout_ms = 300_000L
let default_websocket_connect_timeout_ms = 15_000L
let max_stream_max_retries = 100L
let max_request_max_retries = 100L

let openai_provider_name = "OpenAI"
let openai_actor_authorization_header = "x-openai-actor-authorization"
let openai_provider_id = "openai"
let chatgpt_codex_base_url = "https://chatgpt.com/backend-api/codex"
let amazon_bedrock_provider_name = "Amazon Bedrock"
let amazon_bedrock_provider_id = "amazon-bedrock"
let amazon_bedrock_runtime_provider_name = "Amazon Bedrock Runtime"
let amazon_bedrock_runtime_provider_id = "amazon-bedrock-runtime"
let gcp_provider_name = "Google Cloud Vertex AI"
let gcp_provider_id = "gcp"
let amazon_bedrock_default_base_url =
  "https://bedrock-mantle.us-east-1.api.aws/openai/v1"

let amazon_bedrock_mantle_client_agent_header = "x-amzn-mantle-client-agent"
let amazon_bedrock_mantle_client_agent_value = "codex"

let bedrock_model_ids =
  [
    ("gpt-5.5", "openai.gpt-5.5");
    ("gpt-5.6-sol", "openai.gpt-5.6-sol");
    ("gpt-6.1-sol", "openai.gpt-6.1-sol");
    ("gpt-6.1-terra", "openai.gpt-6.1-terra");
    ("gpt-6.2-astra", "openai.gpt-6.2-astra");
    ("gpt-6.2-sol", "openai.gpt-6.2-sol");
    ("gpt-6.3-astra", "openai.gpt-6.3-astra");
    ("gpt-6-sol", "openai.gpt-6-sol");
    ("gpt-6-luna", "openai.gpt-6-luna");
    ("gpt-6-astra", "openai.gpt-6-astra");
    ("gpt-5.6-terra", "openai.gpt-5.6-terra");
    ("gpt-5.6-luna", "openai.gpt-5.6-luna");
  ]

let bedrock_runtime_global_model_ids =
  [
    ("gpt-5.6-terra", "global.openai.gpt-5.6-terra");
    ("gpt-5.6-luna", "global.openai.gpt-5.6-luna");
  ]

let chat_wire_api_removed_error =
  "`wire_api = \"chat\"` is no longer supported.\n\
   How to fix: set `wire_api = \"responses\"` in your provider config.\n\
   More info: https://github.com/openai/codex/discussions/7782"

let legacy_ollama_chat_provider_id = "ollama-chat"

let ollama_chat_provider_removed_error =
  "`ollama-chat` is no longer supported.\n\
   How to fix: replace `ollama-chat` with `ollama` in `model_provider`, \
   `oss_provider`, or `--local-provider`.\n\
   More info: https://github.com/openai/codex/discussions/7782"

let default_lmstudio_port = 1234
let default_ollama_port = 11434
let lmstudio_oss_provider_id = "lmstudio"
let ollama_oss_provider_id = "ollama"

(* http-client/src/openai_headers.rs *)
let chatgpt_account_id_header = "chatgpt-account-id"
let openai_organization_header = "openai-organization"
let openai_project_header = "openai-project"

(* ---------- WireApi ---------- *)

type wire_api = Responses

let wire_api_to_string = function Responses -> "responses"

let wire_api_of_string = function
  | "responses" -> Ok Responses
  | "chat" -> Error chat_wire_api_removed_error
  | other ->
      Error
        (Printf.sprintf "unknown variant `%s`, expected `responses`" other)

(* ---------- capabilities.rs ---------- *)

type remote_compaction_support = Unsupported | V2

let remote_compaction_support_to_string = function
  | Unsupported -> "unsupported"
  | V2 -> "v2"

type model_provider_capabilities = {
  cyber_access_programs : bool option;
  external_web_access : bool option;
  remote_compaction : remote_compaction_support option;
  tool_search_fallback : bool;
}

let default_capabilities =
  {
    cyber_access_programs = None;
    external_web_access = None;
    remote_compaction = None;
    tool_search_fallback = false;
  }

(* ---------- oauth_session.rs ---------- *)

type oauth_credentials_store = Keyring | File

let oauth_credentials_store_to_string = function
  | Keyring -> "keyring"
  | File -> "file"

let oauth_credentials_store_of_string = function
  | "keyring" -> Some Keyring
  | "file" -> Some File
  | _ -> None

type oauth_session_config = {
  authorization_url : string;
  token_url : string;
  device_authorization_url : string option;
  client_id : string;
  resource : string option;
  scopes : string list;
  redirect_port : int option;
  credentials_store : oauth_credentials_store;
}

(* ---------- credential export / AWS auth info ---------- *)

type credential_export_config = {
  command : string;
  args : string list;
  timeout_ms : int64;
}

let is_bare_executable_name command =
  (not (String.contains command '/')) && command <> "" && command <> "."
  && command <> ".."

let validate_credential_export field cfg =
  if String.trim cfg.command = "" then
    Error (Printf.sprintf "provider %s.command must not be empty" field)
  else if
    (not (Filename.is_relative cfg.command |> not))
    && not (is_bare_executable_name cfg.command)
  then
    Error
      (Printf.sprintf
         "provider %s.command must be an absolute path or a bare \
          executable name"
         field)
  else Ok ()

type aws_auth_refresh_config = {
  refresh_command : string;
  refresh_args : string list;
  refresh_timeout_ms : int64;
}

type model_provider_aws_auth_info = {
  profile : string option;
  region : string option;
  credential_export : credential_export_config option;
  auth_refresh : aws_auth_refresh_config option;
}

(* protocol config_types ModelProviderAuthInfo (command auth).
   Serde defaults: timeout 5_000ms, refresh interval
   300_000ms (0 disables proactive refresh), cwd = process
   cwd at decode time. None here means "serde default". *)
let default_provider_auth_timeout_ms = 5_000L
let default_provider_auth_refresh_interval_ms = 300_000L

type model_provider_auth_info = {
  auth_command : string;
  auth_args : string list;
  auth_timeout_ms : int64 option;
  auth_refresh_interval_ms : int64 option;
  auth_cwd : string option;
}

let provider_auth_timeout_ms auth =
  Option.value auth.auth_timeout_ms ~default:default_provider_auth_timeout_ms

(* refresh_interval(): NonZeroU64::new, so 0 disables. *)
let provider_auth_refresh_interval_ms auth =
  let interval =
    Option.value auth.auth_refresh_interval_ms
      ~default:default_provider_auth_refresh_interval_ms
  in
  if interval = 0L then None else Some interval

(* ---------- gateway_oauth.rs ---------- *)

type gateway_oauth_delivery =
  | Header of { name : string; scheme : string }
  | Cookie of { name : string }

type openai_delivery = Openai_header of { name : string }

type gateway_oauth_settings = {
  gw_authorization_url : string;
  gw_device_authorization_url : string option;
  gw_token_url : string;
  gw_client_id : string;
  gw_resource : string option;
  gw_scopes : string list;
  gw_redirect_port : int option;
  gw_credentials_store : oauth_credentials_store;
  gw_delivery : gateway_oauth_delivery;
  gw_openai_delivery : openai_delivery option;
}

type gateway_oauth_config =
  | Gateway_oauth of gateway_oauth_settings
  | Gateway_export of {
      credential_export : credential_export_config;
      delivery : gateway_oauth_delivery;
      openai_delivery : openai_delivery option;
    }

let gateway_oauth_expecting =
  "choose one gateway credential source: credential_export or OAuth \
   settings (authorization_url, token_url, and client_id)"

let default_gateway_delivery =
  Header { name = "Authorization"; scheme = "Bearer" }

let reserved_gateway_oauth_headers =
  [
    "authorization";
    "proxy-authorization";
    "cookie";
    "host";
    "content-length";
    "transfer-encoding";
    "connection";
    "upgrade";
    chatgpt_account_id_header;
  ]

let reserved_gateway_oauth_header_prefixes =
  [ "x-codex-"; "x-openai-"; "sec-websocket-" ]

let is_token value =
  value <> ""
  && String.for_all
       (fun c ->
         (c >= 'a' && c <= 'z')
         || (c >= 'A' && c <= 'Z')
         || (c >= '0' && c <= '9')
         || String.contains "!#$%&'*+-.^_`|~" c)
       value

let is_valid_header_name name = is_token name

(* http crate HeaderValue::from_str: HTAB, visible ASCII, or
   obs-text bytes; DEL and other controls are invalid. *)
let is_valid_header_value value =
  String.for_all
    (fun c ->
      let code = Char.code c in
      code = 9 || (code >= 32 && code <= 126) || code >= 128)
    value

let custom_header name =
  if not (is_valid_header_name name) then
    Error "needs a valid HTTP header name, such as X-Gateway-Auth"
  else
    let lower = String.lowercase_ascii name in
    if
      List.mem lower reserved_gateway_oauth_headers
      || List.exists
           (fun p ->
             String.length lower >= String.length p
             && String.sub lower 0 (String.length p) = p)
           reserved_gateway_oauth_header_prefixes
    then
      Error
        "uses a reserved header. Choose a custom header accepted by your \
         gateway"
    else Ok lower

let gateway_delivery_header delivery token =
  if token = "" then Error "gateway access token is empty"
  else
    match delivery with
    | Header { name; scheme } ->
        if not (is_valid_header_name name) then
          Error "invalid gateway header"
        else if is_valid_header_value (scheme ^ " " ^ token) then
          Ok (String.lowercase_ascii name, scheme ^ " " ^ token)
        else Error "invalid gateway OAuth token header"
    | Cookie { name } ->
        if is_valid_header_value (name ^ "=" ^ token) then
          Ok ("cookie", name ^ "=" ^ token)
        else Error "invalid gateway OAuth token header"

let gateway_delivery_is_authorization_bearer = function
  | Header { name; scheme } ->
      String.lowercase_ascii name = "authorization"
      && String.lowercase_ascii scheme = "bearer"
  | Cookie _ -> false

let gateway_config_delivery = function
  | Gateway_oauth s -> s.gw_delivery
  | Gateway_export { delivery; _ } -> delivery

let gateway_config_openai_delivery = function
  | Gateway_oauth s -> s.gw_openai_delivery
  | Gateway_export { openai_delivery; _ } -> openai_delivery

let gateway_uses_credential_export = function
  | Gateway_export _ -> true
  | Gateway_oauth _ -> false

let gateway_rejects_redirects cfg =
  gateway_uses_credential_export cfg
  || gateway_config_openai_delivery cfg <> None

let gateway_requires_gateway_origin cfg =
  gateway_delivery_is_authorization_bearer (gateway_config_delivery cfg)
  || gateway_uses_credential_export cfg

(* ---------- ModelProviderInfo ---------- *)

type t = {
  name : string;
  base_url : string option;
  model_catalog_url : string option;
  usage_url : string option;
  env_key : string option;
  env_key_instructions : string option;
  experimental_bearer_token : string option;
  auth : model_provider_auth_info option;
  gateway_oauth : gateway_oauth_config option;
  aws : model_provider_aws_auth_info option;
  project_id : string option;
  location : string option;
  credential_file : string option;
  wire_api : wire_api;
  capabilities : model_provider_capabilities option;
  query_params : (string * string) list option;
  http_headers : (string * string) list option;
  env_http_headers : (string * string) list option;
  request_max_retries : int64 option;
  stream_max_retries : int64 option;
  stream_idle_timeout_ms : int64 option;
  websocket_connect_timeout_ms : int64 option;
  requires_openai_auth : bool;
  supports_websockets : bool;
  supports_standalone_web_search : bool;
  include_internal_metadata : bool;
}

let default =
  {
    name = "";
    base_url = None;
    model_catalog_url = None;
    usage_url = None;
    env_key = None;
    env_key_instructions = None;
    experimental_bearer_token = None;
    auth = None;
    gateway_oauth = None;
    aws = None;
    project_id = None;
    location = None;
    credential_file = None;
    wire_api = Responses;
    capabilities = None;
    query_params = None;
    http_headers = None;
    env_http_headers = None;
    request_max_retries = None;
    stream_max_retries = None;
    stream_idle_timeout_ms = None;
    websocket_connect_timeout_ms = None;
    requires_openai_auth = false;
    supports_websockets = false;
    supports_standalone_web_search = false;
    include_internal_metadata = false;
  }

let is_openai p = p.name = openai_provider_name

let is_amazon_bedrock p =
  p.name = amazon_bedrock_provider_name
  || p.name = amazon_bedrock_runtime_provider_name

let is_amazon_bedrock_runtime p =
  p.name = amazon_bedrock_runtime_provider_name

let is_gcp p = p.name = gcp_provider_name
let has_command_auth p = p.auth <> None

let uses_builtin_auth name =
  name = openai_provider_name || name = amazon_bedrock_provider_name
  || name = amazon_bedrock_runtime_provider_name || name = gcp_provider_name

let supports_codex_backend_routes p =
  is_openai p
  &&
  match p.base_url with
  | None -> true
  | Some u ->
      let u = Codex_retry.trim_end_slashes u in
      let suffix = "/backend-api/codex" in
      String.length u >= String.length suffix
      && String.sub u (String.length u - String.length suffix)
           (String.length suffix)
         = suffix

let uses_openai_actor_authorization p =
  (not p.requires_openai_auth)
  &&
  match p.http_headers with
  | Some headers ->
      List.exists
        (fun (name, value) ->
          String.lowercase_ascii name = openai_actor_authorization_header
          && String.trim value <> "")
        headers
  | None -> false

let supports_cyber_access_programs p ~provider_id =
  match p.capabilities with
  | Some { cyber_access_programs = Some b; _ } -> b
  | _ -> provider_id = openai_provider_id

let request_max_retries p =
  min
    (Option.value p.request_max_retries ~default:default_request_max_retries)
    max_request_max_retries

let stream_max_retries p =
  min
    (Option.value p.stream_max_retries ~default:default_stream_max_retries)
    max_stream_max_retries

let stream_idle_timeout_ms p =
  Option.value p.stream_idle_timeout_ms
    ~default:default_stream_idle_timeout_ms

let websocket_connect_timeout_ms p =
  Option.value p.websocket_connect_timeout_ms
    ~default:default_websocket_connect_timeout_ms

(* build_header_map: configured headers, then env headers whose
   variable is set and non-blank; invalid names/values skipped. *)
let build_header_map p =
  let acc = ref [] in
  let insert k v =
    if is_valid_header_name k && is_valid_header_value v then
      acc :=
        (String.lowercase_ascii k, v)
        :: List.remove_assoc (String.lowercase_ascii k) !acc
  in
  (match p.http_headers with
  | Some headers -> List.iter (fun (k, v) -> insert k v) headers
  | None -> ());
  (match p.env_http_headers with
  | Some headers ->
      List.iter
        (fun (header, env_var) ->
          match Sys.getenv_opt env_var with
          | Some v when String.trim v <> "" -> insert header v
          | _ -> ())
        headers
  | None -> ());
  List.rev !acc

(* api_key: env_key lookup with upstream EnvVarError wording.
   Full wording lives in protocol error.rs; shape transcribed. *)
let api_key p =
  match p.env_key with
  | None -> Ok None
  | Some env_key -> (
      match Sys.getenv_opt env_key with
      | Some v when String.trim v <> "" -> Ok (Some v)
      | _ ->
          let instructions =
            match p.env_key_instructions with
            | Some i -> "\n" ^ i
            | None -> ""
          in
          Error
            (Printf.sprintf
               "Missing environment variable: `%s`.%s" env_key instructions))

(* to_api_provider: auth-mode-dependent default base URL, residency
   header wins over configured headers, retry defaults verbatim
   (base_delay 200ms, retry_429 false, retry_5xx/transport true). *)
let to_api_provider p ~auth_mode =
  let default_base_url =
    match auth_mode with
    | Some
        ( Codex_auth.Chatgpt | Codex_auth.Chatgpt_auth_tokens
        | Codex_auth.Headers | Codex_auth.Agent_identity
        | Codex_auth.Personal_access_token ) ->
        chatgpt_codex_base_url
    | _ -> "https://api.openai.com/v1"
  in
  let headers = build_header_map p in
  let headers =
    match read_managed_residency_requirement () with
    | Some req ->
        (residency_header_name, residency_requirement_to_string req)
        :: List.remove_assoc residency_header_name headers
    | None -> headers
  in
  {
    Codex_retry.name = p.name;
    base_url = Option.value p.base_url ~default:default_base_url;
    query_params = p.query_params;
    headers;
    retry =
      {
        Codex_retry.cfg_max_attempts = request_max_retries p;
        cfg_base_delay_ms = 200L;
        cfg_retry_429 = false;
        cfg_retry_5xx = true;
        cfg_retry_transport = true;
      };
    stream_idle_timeout_ms = stream_idle_timeout_ms p;
  }

(* ---------- validation (wording verbatim) ---------- *)

let validate_bedrock_override p =
  let unsupported =
    { p with base_url = None; auth = None; aws = None; http_headers = None }
  in
  if unsupported <> default then
    Error
      "only supports changing `base_url`, `auth`, `http_headers`, \
       `aws.profile`, `aws.region`, `aws.credential_export`, and \
       `aws.auth_refresh`; other non-default provider fields are not \
       supported"
  else Ok ()

let validate_gcp_credential_file p =
  match p.credential_file with
  | Some f when Filename.is_relative f ->
      Error "provider credential_file must be an absolute path"
  | _ -> Ok ()

(* http-client validate_endpoint_url, delegated to the
   Codex_http_client transcription (https or loopback http,
   no userinfo/fragment; wording verbatim, URL never echoed). *)
let validate_endpoint_url_basic url field =
  match Codex_http_client.validate_endpoint_url url field with
  | Ok _ -> Ok ()
  | Error e -> Error e

(* Url::origin: scheme + host + effective port (default port
   for the scheme when none is spelled). *)
let endpoint_origin (url : Codex_http_client.url_parts) =
  let port =
    match url.port with
    | Some _ as p -> p
    | None -> (
        match url.scheme with
        | "https" -> Some 443
        | "http" -> Some 80
        | _ -> None)
  in
  (url.scheme, url.host, port)

(* GatewayOAuthDelivery::secondary_header *)
let gateway_secondary_header delivery =
  match delivery with
  | Header { name; scheme } -> (
      match custom_header name with
      | Error e -> Error e
      | Ok lower ->
          if is_token scheme then Ok lower
          else
            Error "needs an HTTP authentication scheme such as Bearer")
  | Cookie { name } ->
      if is_token name then Ok "cookie"
      else Error "needs a valid cookie name, such as gateway_session"

let validate_gateway_oauth cfg p =
  if p.aws <> None || is_amazon_bedrock p then
    Error "provider gateway_oauth cannot be combined with AWS authentication"
  else
    match p.base_url with
    | None -> Error "gateway_oauth requires base_url"
    | Some base_url -> (
        match Codex_http_client.validate_endpoint_url base_url "base_url" with
        | Error e -> Error e
        | Ok gateway -> (
            let ( let* ) = Result.bind in
            let* () =
              match cfg with
              | Gateway_export { credential_export; _ } ->
                  validate_credential_export
                    "gateway_oauth.credential_export" credential_export
              | Gateway_oauth s ->
                  let* () =
                    validate_endpoint_url_basic s.gw_authorization_url
                      "gateway_oauth.authorization_url"
                  in
                  let* () =
                    match s.gw_device_authorization_url with
                    | Some url ->
                        validate_endpoint_url_basic url
                          "gateway_oauth.device_authorization_url"
                    | None -> Ok ()
                  in
                  let* () =
                    validate_endpoint_url_basic s.gw_token_url
                      "gateway_oauth.token_url"
                  in
                  if
                    String.trim s.gw_client_id = ""
                    || s.gw_redirect_port = Some 0
                  then
                    Error
                      "gateway_oauth requires a nonempty client_id and a \
                       nonzero redirect_port"
                  else Ok ()
            in
            let* () =
              if gateway_requires_gateway_origin cfg then
                let check field = function
                  | None -> Ok ()
                  | Some target -> (
                      match
                        Codex_http_client.validate_endpoint_url target field
                      with
                      | Error e -> Error e
                      | Ok url ->
                          if endpoint_origin url = endpoint_origin gateway
                          then Ok ()
                          else
                            Error
                              (Printf.sprintf
                                 "Codex would send gateway credentials to \
                                  another origin. Set %s to a URL with the \
                                  same scheme, host, and port as base_url, \
                                  or remove %s."
                                 field field))
                in
                let* () = check "model_catalog_url" p.model_catalog_url in
                check "usage_url" p.usage_url
              else Ok ()
            in
            let delivery = gateway_config_delivery cfg in
            let bearer = gateway_delivery_is_authorization_bearer delivery in
            let* openai_header =
              match gateway_config_openai_delivery cfg with
              | None -> Ok None
              | Some (Openai_header { name }) -> (
                  match custom_header name with
                  | Ok lower -> Ok (Some lower)
                  | Error reason ->
                      Error
                        (Printf.sprintf "gateway_oauth.openai_delivery %s"
                           reason))
            in
            let* () =
              if openai_header <> None
                 && not (p.requires_openai_auth && bearer)
              then
                Error
                  "gateway_oauth.openai_delivery requires \
                   requires_openai_auth = true and gateway delivery in \
                   Authorization."
              else Ok ()
            in
            let* gateway_header =
              if bearer then
                if is_gcp p then
                  Error
                    "Google Cloud uses the Authorization header for its \
                     own token. Remove gateway_oauth to use the built-in \
                     Google Cloud provider"
                else if
                  openai_header = None
                  && (p.requires_openai_auth || p.env_key <> None
                     || p.experimental_bearer_token <> None
                     || has_command_auth p)
                then
                  Error
                    "Header conflict. Codex is configured to send both \
                     the model provider credential and the gateway token \
                     in the Authorization header. Set \
                     gateway_oauth.delivery to a different header or \
                     cookie that your gateway accepts for its token."
                else Ok "authorization"
              else
                match gateway_secondary_header delivery with
                | Ok header -> Ok header
                | Error reason ->
                    Error
                      (Printf.sprintf "gateway_oauth.delivery %s" reason)
            in
            let configured =
              (match p.http_headers with Some hs -> hs | None -> [])
              @ (match p.env_http_headers with Some hs -> hs | None -> [])
            in
            match
              List.find_opt
                (fun (name, _) ->
                  let lower = String.lowercase_ascii name in
                  lower = gateway_header || Some lower = openai_header)
                configured
            with
            | Some (name, _) ->
                Error
                  (Printf.sprintf
                     "The %s header is also set in http_headers or \
                      env_http_headers. Remove the duplicate header or \
                      choose a different gateway delivery."
                     name)
            | None -> Ok ()))

let validate p =
  let ( let* ) = Result.bind in
  let* () = if is_gcp p then validate_gcp_credential_file p else Ok () in
  let* () =
    match p.usage_url with
    | Some url ->
        let* () = validate_endpoint_url_basic url "usage_url" in
        if uses_builtin_auth p.name then
          Error "usage_url requires a custom provider"
        else Ok ()
    | None -> Ok ()
  in
  let* () =
    match p.gateway_oauth with
    | Some cfg -> validate_gateway_oauth cfg p
    | None -> Ok ()
  in
  let* () =
    match p.aws with
    | None -> Ok ()
    | Some aws ->
        if p.supports_websockets then
          Error "provider aws cannot be combined with supports_websockets"
        else
          let conflicts =
            List.filter_map
              (fun (cond, name) -> if cond then Some name else None)
              [
                (p.env_key <> None, "env_key");
                (p.experimental_bearer_token <> None,
                 "experimental_bearer_token");
                (p.auth <> None, "auth");
                (p.requires_openai_auth, "requires_openai_auth");
              ]
          in
          if conflicts <> [] then
            Error
              (Printf.sprintf "provider aws cannot be combined with %s"
                 (String.concat ", " conflicts))
          else
            let* () =
              match aws.credential_export with
              | Some ce ->
                  if aws.profile <> None then
                    Error
                      "provider aws.credential_export cannot be combined \
                       with aws.profile"
                  else validate_credential_export "aws.credential_export" ce
              | None -> Ok ()
            in
            (match aws.auth_refresh with
            | Some r ->
                if String.trim r.refresh_command = "" then
                  Error
                    "provider aws.auth_refresh.command must not be empty"
                else if r.refresh_command <> "aws" then
                  Error "provider aws.auth_refresh.command must be `aws`"
                else Ok ()
            | None -> Ok ())
  in
  match p.auth with
  | None -> Ok ()
  | Some auth ->
      if String.trim auth.auth_command = "" then
        Error "provider auth.command must not be empty"
      else
        let conflicts =
          List.filter_map
            (fun (cond, name) -> if cond then Some name else None)
            [
              (p.env_key <> None, "env_key");
              (p.experimental_bearer_token <> None,
               "experimental_bearer_token");
              (p.requires_openai_auth, "requires_openai_auth");
            ]
        in
        if conflicts = [] then Ok ()
        else
          Error
            (Printf.sprintf "provider auth cannot be combined with %s"
               (String.concat ", " conflicts))

(* ---------- built-in constructors ---------- *)

(* CARGO_PKG_VERSION of the upstream build; integrator wires the
   real version string. Header name "version" verbatim. *)
let create_openai_provider ~version base_url =
  {
    default with
    name = openai_provider_name;
    base_url;
    http_headers = Some [ ("version", version) ];
    env_http_headers =
      Some
        [
          (openai_organization_header, "OPENAI_ORGANIZATION");
          (openai_project_header, "OPENAI_PROJECT");
        ];
    requires_openai_auth = true;
    supports_websockets = true;
    supports_standalone_web_search = true;
    include_internal_metadata = true;
  }

let create_amazon_bedrock_provider aws =
  {
    default with
    name = amazon_bedrock_provider_name;
    aws =
      Some
        (Option.value aws
           ~default:
             {
               profile = None;
               region = None;
               credential_export = None;
               auth_refresh = None;
             });
    http_headers =
      Some
        [
          ( amazon_bedrock_mantle_client_agent_header,
            amazon_bedrock_mantle_client_agent_value );
        ];
  }

let create_amazon_bedrock_runtime_provider aws =
  {
    (create_amazon_bedrock_provider aws) with
    name = amazon_bedrock_runtime_provider_name;
  }

let create_gcp_provider () = { default with name = gcp_provider_name }

let create_oss_provider_with_base_url base_url =
  { default with name = "gpt-oss"; base_url = Some base_url }

let create_oss_provider default_provider_port =
  let port =
    (* upstream parses the untrimmed value as u16: padding,
       signs, and out-of-range values fall back *)
    match Sys.getenv_opt "CODEX_OSS_PORT" with
    | Some v when String.trim v <> "" ->
        let parsed =
          if
            v <> ""
            && String.for_all (fun c -> c >= '0' && c <= '9') v
          then
            match int_of_string_opt v with
            | Some n when n <= 65535 -> Some n
            | _ -> None
          else None
        in
        Option.value parsed ~default:default_provider_port
    | _ -> default_provider_port
  in
  let base_url =
    match Sys.getenv_opt "CODEX_OSS_BASE_URL" with
    | Some v when String.trim v <> "" -> v
    | _ -> Printf.sprintf "http://localhost:%d/v1" port
  in
  create_oss_provider_with_base_url base_url

let built_in_model_providers ~version openai_base_url =
  [
    (openai_provider_id, create_openai_provider ~version openai_base_url);
    (amazon_bedrock_provider_id, create_amazon_bedrock_provider None);
    (gcp_provider_id, create_gcp_provider ());
    ( amazon_bedrock_runtime_provider_id,
      create_amazon_bedrock_runtime_provider None );
    (ollama_oss_provider_id, create_oss_provider default_ollama_port);
    (lmstudio_oss_provider_id, create_oss_provider default_lmstudio_port);
  ]

(* ---------- merge rules ---------- *)

(* Allowed ChatGPT hosts check is http-client's
   is_allowed_chatgpt_host; the exact host list is transcribed in
   Codex_http_client and injected here to avoid a cycle. *)
(* HashMap::extend: later entries replace same-name (header
   names compare case-insensitively) entries. *)
let extend_headers base extra =
  List.fold_left
    (fun acc (k, v) ->
      List.filter
        (fun (k2, _) -> String.lowercase_ascii k2 <> String.lowercase_ascii k)
        acc
      @ [ (k, v) ])
    base extra

let merge_configured_model_providers ~is_allowed_chatgpt_host built_ins
    configured =
  let providers = ref built_ins in
  let replace key f =
    providers :=
      List.map (fun (k, v) -> if k = key then (k, f v) else (k, v)) !providers
  in
  let rec go = function
    | [] -> Ok !providers
    | (key, provider) :: rest ->
        if key = "openai" then
          match provider.model_catalog_url with
          | None -> go rest
          | Some catalog_url ->
              let lower = String.lowercase_ascii catalog_url in
              let host =
                match String.split_on_char '/' lower with
                | "https:" :: "" :: h :: _ -> Some h
                | _ -> None
              in
              let allowed =
                match host with
                | Some h ->
                    (* http::Uri host() excludes the port;
                       authority '@' (userinfo) rejects *)
                    let bare_host =
                      match String.rindex_opt h ':' with
                      | Some i -> String.sub h 0 i
                      | None -> h
                    in
                    is_allowed_chatgpt_host bare_host
                    && not (String.contains h '@')
                | None -> false
              in
              if not allowed then
                Error
                  "model_providers.openai.model_catalog_url must use an \
                   allowed ChatGPT host. If you need to use a 3rd party \
                   host, configure a custom model_provider"
              else begin
                replace key (fun b ->
                    { b with model_catalog_url = Some catalog_url });
                go rest
              end
        else if
          key = amazon_bedrock_provider_id
          || key = amazon_bedrock_runtime_provider_id
        then
          match validate_bedrock_override provider with
          | Error msg ->
              Error (Printf.sprintf "model_providers.%s %s" key msg)
          | Ok () ->
              replace key (fun b ->
                  {
                    b with
                    base_url = provider.base_url;
                    auth = provider.auth;
                    aws =
                      (match provider.aws with
                      | Some _ as a -> a
                      | None -> b.aws);
                    http_headers =
                      (match provider.http_headers with
                      | Some extra ->
                        Some
                          (extend_headers
                             (Option.value b.http_headers ~default:[])
                             extra)
                      | None -> b.http_headers);
                  });
              go rest
        else if key = gcp_provider_id then
          let check =
            match validate_gcp_credential_file provider with
            | Error e -> Error e
            | Ok () -> validate provider
          in
          (match check with
          | Error msg ->
              Error
                (Printf.sprintf "model_providers.%s %s" gcp_provider_id msg)
          | Ok () ->
              let rest_fields =
                {
                  provider with
                  base_url = None;
                  auth = None;
                  credential_file = None;
                  http_headers = None;
                  project_id = None;
                  location = None;
                }
              in
              if rest_fields <> default then
                Error
                  (Printf.sprintf
                     "model_providers.%s only supports changing \
                      `base_url`, `auth`, `http_headers`, `project_id`, \
                      `location`, and `credential_file`; other \
                      non-default provider fields are not supported"
                     gcp_provider_id)
              else begin
                replace key (fun b ->
                    {
                      b with
                      project_id = provider.project_id;
                      location = provider.location;
                      credential_file = provider.credential_file;
                      base_url =
                        (match provider.base_url with
                        | Some _ as u -> u
                        | None -> b.base_url);
                      auth =
                        (match provider.auth with
                        | Some _ as a -> a
                        | None -> b.auth);
                      http_headers =
                        (match provider.http_headers with
                        | Some extra ->
                            Some
                              (extend_headers
                                 (Option.value b.http_headers ~default:[])
                                 extra)
                        | None -> b.http_headers);
                    });
                go rest
              end)
        else begin
          if not (List.mem_assoc key !providers) then
            providers := !providers @ [ (key, provider) ];
          go rest
        end
  in
  go configured
