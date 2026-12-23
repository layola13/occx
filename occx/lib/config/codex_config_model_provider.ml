(* Model providers: full schema, validation, built-ins (OCCX-024).

   Upstream correspondence (baseline 52baeae):
   - ModelProviderInfo (all 28 fields), WireApi, ResidencyRequirement,
     ModelProviderAwsAuthInfo, CredentialExportConfig,
     AwsAuthRefreshConfig, constants, validate / validate_bedrock_override
     / validate_gcp_credential_file, retry/timeout defaults+caps,
     create_openai/amazon_bedrock/amazon_bedrock_runtime/gcp/oss
     providers, built_in_model_providers,
     merge_configured_model_providers, merge_gcp_provider_overrides,
     uses_builtin_auth, CHAT_WIRE_API_REMOVED_ERROR,
     OLLAMA_CHAT_PROVIDER_REMOVED_ERROR:
     codex-rs/model-provider-info/src/lib.rs
   - ModelProviderCapabilities / RemoteCompactionSupport:
     model-provider-info/src/capabilities.rs
   - GatewayOAuthConfig / GatewayOAuthSettings / GatewayOAuthDelivery /
     OpenAiDelivery + reserved-header rules:
     model-provider-info/src/gateway_oauth.rs
   - OAuthSessionConfig / OAuthCredentialsStore:
     model-provider-info/src/oauth_session.rs
   - ModelProviderAuthInfo: codex-rs/protocol/src/config_types.rs
   - apply_default_gcp_auth: config/src/model_provider_defaults.rs
   - allowed_model_providers checks (check_model_provider,
     default_allowed_model_provider, manages_chatgpt_route, apply):
     config/src/model_provider_requirements.rs (wording verbatim)
   - validate_model_providers entry: config/src/config_toml.rs

   Reuse note: ococ lib/runner_provider / provider_openai carry
   opencode provider semantics (lion criterion: rewrite surface); the
   only reused shape is the first-pass Codex_config_types core record,
   which this module supersedes with the full field set while keeping
   [raw] for lossless round-trip.  Header-map construction and API
   provider assembly (build_header_map / to_api_provider) belong to the
   provider track; the pure inputs (header pairs, retry config,
   residency header) are transcribed here.

   Depth pass: gateway_oauth validate() transcribed in full
   (gateway_oauth.rs: AWS combination, base_url requirement, endpoint
   validation of every OAuth URL, client_id/redirect_port, same-origin
   rule for model_catalog_url/usage_url, openai_delivery preconditions,
   Authorization conflict, GCP conflict, duplicate http/env headers),
   delivery header() encoding, and
   codex_http_client::validate_endpoint_url /
   validate_https_endpoint_url (http-client/src/lib.rs) over a local
   URL parser with url-crate normalization for the endpoint shapes
   config accepts (scheme/host lowercasing, default-port elision,
   origin computation, userinfo/fragment rejection).  Precision
   pass: full WHATWG URL parsing for these shapes (IDNA/UTS46,
   percent-encode sets, opaque paths/hosts, file drive letters);
   no ococ URL parser is reusable here -- ococ
   lib/mcp_remote.ml et al. parse opencode MCP endpoints with
   different acceptance rules. *)

module T = Codex_toml

(* ---------- constants (verbatim) ---------- *)

let residency_header_name = "x-openai-internal-codex-residency"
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

let amazon_bedrock_model_ids =
  [
    "openai.gpt-5.5";
    "openai.gpt-5.6-sol";
    "openai.gpt-6.1-sol";
    "openai.gpt-6.1-terra";
    "openai.gpt-6.2-astra";
    "openai.gpt-6.2-sol";
    "openai.gpt-6.3-astra";
    "openai.gpt-6-sol";
    "openai.gpt-6-luna";
    "openai.gpt-6-astra";
    "openai.gpt-5.6-terra";
    "openai.gpt-5.6-luna";
    "global.openai.gpt-5.6-terra";
    "global.openai.gpt-5.6-luna";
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

let reserved_model_provider_ids =
  [
    amazon_bedrock_provider_id;
    amazon_bedrock_runtime_provider_id;
    gcp_provider_id;
    openai_provider_id;
    ollama_oss_provider_id;
    lmstudio_oss_provider_id;
  ]

(* ---------- types ---------- *)

type residency_requirement = Us (* serde "us" *)

let residency_requirement_to_string = function Us -> "us"

(* process-wide managed residency (upstream RwLock static) *)
let managed_residency : residency_requirement option ref = ref None
let set_managed_residency_requirement v = managed_residency := v
let read_managed_residency_requirement () = !managed_residency

type wire_api = Responses (* only variant; "chat" is a migration error *)

let wire_api_to_string = function Responses -> "responses"

let wire_api_of_string = function
  | "responses" -> Ok Responses
  | "chat" -> Error chat_wire_api_removed_error
  | other ->
      Error
        (Printf.sprintf "unknown variant `%s`, expected `responses`" other)

type remote_compaction_support = Unsupported | V2
(* serde snake_case: "unsupported" / "v2" *)

type model_provider_capabilities = {
  cyber_access_programs : bool option;
  external_web_access : bool option;
  remote_compaction : remote_compaction_support option;
  tool_search_fallback : bool; (* serde skip, runtime only *)
}

let default_capabilities =
  {
    cyber_access_programs = None;
    external_web_access = None;
    remote_compaction = None;
    tool_search_fallback = false;
  }

type oauth_credentials_store = Keyring | File
(* serde lowercase; default Keyring *)

type oauth_session_config = {
  authorization_url : string;
  token_url : string;
  device_authorization_url : string option;
  client_id : string;
  resource : string option;
  scopes : string list;
  redirect_port : int option;
  credentials_store : oauth_credentials_store; (* serde skip *)
}

type credential_export_config = {
  command : string;
  args : string list;
  timeout_ms : int64; (* NonZeroU64, default 30_000 *)
}

type aws_auth_refresh_config = {
  command : string;
  args : string list;
  timeout_ms : int64; (* NonZeroU64, default 300_000 *)
}

type model_provider_aws_auth_info = {
  profile : string option;
  region : string option;
  credential_export : credential_export_config option;
  auth_refresh : aws_auth_refresh_config option;
}

type model_provider_auth_info = {
  command : string;
  args : string list;
  timeout_ms : int64;
  refresh_interval_ms : int64;
  cwd : string option;
}

type gateway_oauth_delivery =
  | Header of { name : string; scheme : string }
  | Cookie of { name : string }
(* serde tag="kind", snake_case; default Header Authorization/Bearer *)

let default_gateway_delivery =
  Header { name = "Authorization"; scheme = "Bearer" }

type openai_delivery = Openai_header of { name : string }

type gateway_oauth_settings = {
  authorization_url : string;
  device_authorization_url : string option;
  token_url : string;
  client_id : string;
  resource : string option;
  scopes : string list;
  redirect_port : int option;
  credentials_store : oauth_credentials_store;
  delivery : gateway_oauth_delivery;
  openai_delivery : openai_delivery option;
}

type gateway_oauth_config =
  | Oauth of gateway_oauth_settings
  | Export of {
      credential_export : credential_export_config;
      delivery : gateway_oauth_delivery;
      openai_delivery : openai_delivery option;
    }
(* serde untagged; expecting message verbatim in gateway_oauth.rs *)

let gateway_oauth_expecting =
  "choose one gateway credential source: credential_export or OAuth \
   settings (authorization_url, token_url, and client_id)"

type model_provider_info = {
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
  include_internal_metadata : bool; (* serde skip *)
  raw : T.value;
}

let default_provider =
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
    raw = T.Table [];
  }

(* field names in declaration order (deny_unknown_fields) *)
let model_provider_field_names =
  [
    "name";
    "base_url";
    "model_catalog_url";
    "usage_url";
    "env_key";
    "env_key_instructions";
    "experimental_bearer_token";
    "auth";
    "gateway_oauth";
    "aws";
    "project_id";
    "location";
    "credential_file";
    "wire_api";
    "capabilities";
    "query_params";
    "http_headers";
    "env_http_headers";
    "request_max_retries";
    "stream_max_retries";
    "stream_idle_timeout_ms";
    "websocket_connect_timeout_ms";
    "requires_openai_auth";
    "supports_websockets";
    "supports_standalone_web_search";
  ]

(* ---------- decode from TOML ---------- *)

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

let opt_int raw key =
  match T.get key raw with
  | None -> Ok None
  | Some (T.Integer i) -> Ok (Some i)
  | Some v ->
      Error
        (Printf.sprintf "invalid type: %s, expected u64 for key `%s`"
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

let string_list raw key =
  match T.get key raw with
  | None -> Ok []
  | Some (T.Array xs) ->
      let rec go acc = function
        | [] -> Ok (List.rev acc)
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

let decode_credential_export raw default_timeout =
  let* command = opt_string raw "command" in
  let* args = string_list raw "args" in
  let* timeout_ms = opt_int raw "timeout_ms" in
  match command with
  | None -> Error "missing field `command`"
  | Some command ->
      Ok
        ({
           command;
           args;
           timeout_ms = Option.value timeout_ms ~default:default_timeout;
         }
          : credential_export_config)

let decode_aws raw =
  match T.get "aws" raw with
  | None -> Ok None
  | Some (T.Table _ as t) ->
      let* profile = opt_string t "profile" in
      let* region = opt_string t "region" in
      let* credential_export =
        match T.get "credential_export" t with
        | None -> Ok None
        | Some (T.Table _ as ce) ->
            let* c =
              decode_credential_export ce default_credential_export_timeout_ms
            in
            Ok (Some c)
        | Some v ->
            Error
              (Printf.sprintf "invalid type: %s, expected struct \
                               CredentialExportConfig" (T.type_name v))
      in
      let* auth_refresh =
        match T.get "auth_refresh" t with
        | None -> Ok None
        | Some (T.Table _ as ar) ->
            let* c =
              decode_credential_export ar default_aws_auth_refresh_timeout_ms
            in
            Ok
              (Some
                 ({
                    command = c.command;
                    args = c.args;
                    timeout_ms = c.timeout_ms;
                  }
                   : aws_auth_refresh_config))
        | Some v ->
            Error
              (Printf.sprintf "invalid type: %s, expected struct \
                               AwsAuthRefreshConfig" (T.type_name v))
      in
      Ok (Some ({ profile; region; credential_export; auth_refresh } : model_provider_aws_auth_info))
  | Some v ->
      Error
        (Printf.sprintf "invalid type: %s, expected struct \
                         ModelProviderAwsAuthInfo" (T.type_name v))

let decode_auth raw =
  match T.get "auth" raw with
  | None -> Ok None
  | Some (T.Table _ as t) ->
      let* command = opt_string t "command" in
      let* args = string_list t "args" in
      let* timeout_ms = opt_int t "timeout_ms" in
      let* refresh_interval_ms = opt_int t "refresh_interval_ms" in
      let* cwd = opt_string t "cwd" in
      (match command with
      | None -> Error "missing field `command`"
      | Some command ->
          Ok
            (Some
               {
                 command;
                 args;
                 timeout_ms = Option.value timeout_ms ~default:30_000L;
                 refresh_interval_ms =
                   Option.value refresh_interval_ms ~default:3_000_000L;
                 cwd;
               }))
  | Some v ->
      Error
        (Printf.sprintf "invalid type: %s, expected struct \
                         ModelProviderAuthInfo" (T.type_name v))

let decode_capabilities raw =
  match T.get "capabilities" raw with
  | None -> Ok None
  | Some (T.Table _ as t) ->
      let* cyber = opt_bool t "cyber_access_programs" in
      let* external_web = opt_bool t "external_web_access" in
      let* remote =
        match T.get "remote_compaction" t with
        | None -> Ok None
        | Some (T.String "unsupported") -> Ok (Some Unsupported)
        | Some (T.String "v2") -> Ok (Some V2)
        | Some (T.String s) ->
            Error
              (Printf.sprintf
                 "unknown variant `%s`, expected `unsupported` or `v2`" s)
        | Some v ->
            Error
              (Printf.sprintf "invalid type: %s, expected enum \
                               RemoteCompactionSupport" (T.type_name v))
      in
      Ok
        (Some
           {
             cyber_access_programs = cyber;
             external_web_access = external_web;
             remote_compaction = remote;
             tool_search_fallback = false;
           })
  | Some v ->
      Error
        (Printf.sprintf "invalid type: %s, expected struct \
                         ModelProviderCapabilities" (T.type_name v))

let decode_delivery t =
  match T.get "delivery" t with
  | None -> Ok default_gateway_delivery
  | Some (T.Table _ as d) -> (
      let* kind = opt_string d "kind" in
      let* name = opt_string d "name" in
      let* scheme = opt_string d "scheme" in
      match (kind, name) with
      | Some "header", Some name ->
          Ok (Header { name; scheme = Option.value scheme ~default:"Bearer" })
      | Some "cookie", Some name -> Ok (Cookie { name })
      | _ -> Error "missing field `kind` or `name` in gateway delivery")
  | Some v ->
      Error
        (Printf.sprintf "invalid type: %s, expected enum \
                         GatewayOAuthDelivery" (T.type_name v))

let decode_openai_delivery t =
  match T.get "openai_delivery" t with
  | None -> Ok None
  | Some (T.Table _ as d) ->
      let* name = opt_string d "name" in
      (match name with
      | Some name -> Ok (Some (Openai_header { name }))
      | None -> Error "missing field `name` in openai_delivery")
  | Some v ->
      Error
        (Printf.sprintf "invalid type: %s, expected enum OpenAiDelivery"
           (T.type_name v))

let decode_gateway_oauth raw =
  match T.get "gateway_oauth" raw with
  | None -> Ok None
  | Some (T.Table _ as t) -> (
      match T.get "credential_export" t with
      | Some (T.Table _ as ce) ->
          let* credential_export =
            decode_credential_export ce default_credential_export_timeout_ms
          in
          let* delivery = decode_delivery t in
          let* openai_delivery = decode_openai_delivery t in
          Ok (Some (Export { credential_export; delivery; openai_delivery }))
      | _ ->
          let* authorization_url = opt_string t "authorization_url" in
          let* token_url = opt_string t "token_url" in
          let* client_id = opt_string t "client_id" in
          (match (authorization_url, token_url, client_id) with
          | Some authorization_url, Some token_url, Some client_id ->
              let* device_authorization_url =
                opt_string t "device_authorization_url"
              in
              let* resource = opt_string t "resource" in
              let* scopes = string_list t "scopes" in
              let* redirect_port = opt_int t "redirect_port" in
              let* store = opt_string t "credentials_store" in
              let* delivery = decode_delivery t in
              let* openai_delivery = decode_openai_delivery t in
              Ok
                (Some
                   (Oauth
                      {
                        authorization_url;
                        device_authorization_url;
                        token_url;
                        client_id;
                        resource;
                        scopes;
                        redirect_port =
                          Option.map Int64.to_int redirect_port;
                        credentials_store =
                          (match store with
                          | Some "file" -> File
                          | _ -> Keyring);
                        delivery;
                        openai_delivery;
                      }))
          | _ -> Error gateway_oauth_expecting))
  | Some v ->
      Error
        (Printf.sprintf "invalid type: %s, expected enum GatewayOAuthConfig"
           (T.type_name v))

let decode_provider raw =
  match raw with
  | T.Table entries ->
      (* deny_unknown_fields *)
      let unknown =
        List.find_opt
          (fun (k, _) -> not (List.mem k model_provider_field_names))
          entries
      in
      (match unknown with
      | Some (k, _) ->
          Error (Printf.sprintf "unknown field `%s`, expected one of %s" k
                   (String.concat ", "
                      (List.map (fun f -> "`" ^ f ^ "`")
                         model_provider_field_names)))
      | None ->
          let* name = opt_string raw "name" in
          let* base_url = opt_string raw "base_url" in
          let* model_catalog_url = opt_string raw "model_catalog_url" in
          let* usage_url = opt_string raw "usage_url" in
          let* env_key = opt_string raw "env_key" in
          let* env_key_instructions = opt_string raw "env_key_instructions" in
          let* experimental_bearer_token =
            opt_string raw "experimental_bearer_token"
          in
          let* auth = decode_auth raw in
          let* gateway_oauth = decode_gateway_oauth raw in
          let* aws = decode_aws raw in
          let* project_id = opt_string raw "project_id" in
          let* location = opt_string raw "location" in
          let* credential_file = opt_string raw "credential_file" in
          let* wire_api =
            match T.get "wire_api" raw with
            | None -> Ok Responses
            | Some (T.String s) -> wire_api_of_string s
            | Some v ->
                Error
                  (Printf.sprintf "invalid type: %s, expected enum WireApi"
                     (T.type_name v))
          in
          let* capabilities = decode_capabilities raw in
          let* query_params = opt_string_map raw "query_params" in
          let* http_headers = opt_string_map raw "http_headers" in
          let* env_http_headers = opt_string_map raw "env_http_headers" in
          let* request_max_retries = opt_int raw "request_max_retries" in
          let* stream_max_retries = opt_int raw "stream_max_retries" in
          let* stream_idle_timeout_ms =
            opt_int raw "stream_idle_timeout_ms"
          in
          let* websocket_connect_timeout_ms =
            opt_int raw "websocket_connect_timeout_ms"
          in
          let* requires_openai_auth = opt_bool raw "requires_openai_auth" in
          let* supports_websockets = opt_bool raw "supports_websockets" in
          let* supports_standalone_web_search =
            opt_bool raw "supports_standalone_web_search"
          in
          Ok
            {
              name = Option.value name ~default:"";
              base_url;
              model_catalog_url;
              usage_url;
              env_key;
              env_key_instructions;
              experimental_bearer_token;
              auth;
              gateway_oauth;
              aws;
              project_id;
              location;
              credential_file;
              wire_api;
              capabilities;
              query_params;
              http_headers;
              env_http_headers;
              request_max_retries;
              stream_max_retries;
              stream_idle_timeout_ms;
              websocket_connect_timeout_ms;
              requires_openai_auth =
                Option.value requires_openai_auth ~default:false;
              supports_websockets =
                Option.value supports_websockets ~default:false;
              supports_standalone_web_search =
                Option.value supports_standalone_web_search ~default:false;
              include_internal_metadata = false;
              raw;
            })
  | v ->
      Error
        (Printf.sprintf "invalid type: %s, expected struct ModelProviderInfo"
           (T.type_name v))

(* ---------- predicates (verbatim semantics) ---------- *)

let uses_builtin_auth name =
  List.mem name
    [
      openai_provider_name;
      amazon_bedrock_provider_name;
      amazon_bedrock_runtime_provider_name;
      gcp_provider_name;
    ]

let is_openai p = p.name = openai_provider_name
let is_amazon_bedrock p =
  p.name = amazon_bedrock_provider_name
  || p.name = amazon_bedrock_runtime_provider_name

let is_amazon_bedrock_runtime p = p.name = amazon_bedrock_runtime_provider_name
let is_gcp p = p.name = gcp_provider_name
let has_command_auth p = p.auth <> None

let supports_codex_backend_routes p =
  is_openai p
  &&
  match p.base_url with
  | None -> true
  | Some base_url ->
      let trimmed =
        let rec strip s =
          if s <> "" && s.[String.length s - 1] = '/' then
            strip (String.sub s 0 (String.length s - 1))
          else s
        in
        strip base_url
      in
      let suffix = "/backend-api/codex" in
      let n = String.length trimmed and m = String.length suffix in
      n >= m && String.sub trimmed (n - m) m = suffix

let uses_openai_actor_authorization p =
  (not p.requires_openai_auth)
  &&
  match p.http_headers with
  | None -> false
  | Some headers ->
      List.exists
        (fun (name, value) ->
          String.lowercase_ascii name = openai_actor_authorization_header
          && String.trim value <> "")
        headers

let supports_cyber_access_programs p ~provider_id =
  match p.capabilities with
  | Some { cyber_access_programs = Some v; _ } -> v
  | _ -> provider_id = openai_provider_id


(* ---------- endpoint URL validation (http-client/src/lib.rs) ---------- *)

type endpoint_url = {
  scheme : string;
  host : string; (* lowercased; IPv6 without brackets *)
  is_ipv6 : bool;
  has_authority : bool;
      (* false for opaque-path URLs (mailto:, data:, custom:path)
         and path-absolute non-special URLs (custom:/path) *)
  port : int option; (* explicit non-default port only, as url::Url *)
  username : string;
  password : string option;
  path : string;
  query : string option;
  fragment : string option;
}

let endpoint_default_port = function
  | "http" | "ws" -> Some 80
  | "https" | "wss" -> Some 443
  | "ftp" -> Some 21
  | _ -> None

(* WHATWG URL parsing for endpoint shapes (url::Url::parse):
   leading/trailing C0-or-space trim, tab/LF/CR removal, special
   scheme backslash handling, host percent-decoding + IDNA/UTS46
   (mapping, NFC, bidi/joiner/context rules, punycode), WHATWG IPv4 (hex/octal/single-number forms) and IPv6
   parsing with canonical serialization, dot-segment path
   normalization, and percent-encode sets for path/query/
   fragment/userinfo.  Errors collapse to the upstream
   "invalid {field} URL" at the validate layer. *)

let url_is_special_scheme = function
  | "http" | "https" | "ws" | "wss" | "ftp" | "file" -> true
  | _ -> false

let url_percent_decode text =
  let n = String.length text in
  let buf = Buffer.create n in
  let hex c =
    if c >= '0' && c <= '9' then Char.code c - Char.code '0'
    else if c >= 'a' && c <= 'f' then Char.code c - Char.code 'a' + 10
    else if c >= 'A' && c <= 'F' then Char.code c - Char.code 'A' + 10
    else -1
  in
  let rec go i =
    if i < n then
      if
        text.[i] = '%' && i + 2 < n && hex text.[i + 1] >= 0
        && hex text.[i + 2] >= 0
      then begin
        Buffer.add_char buf
          (Char.chr ((hex text.[i + 1] * 16) + hex text.[i + 2]));
        go (i + 3)
      end
      else begin
        Buffer.add_char buf text.[i];
        go (i + 1)
      end
  in
  go 0;
  Buffer.contents buf

(* percent-encode sets (WHATWG): C0 controls and non-ASCII always;
   the caller adds its component-specific ASCII set *)
let url_percent_encode extra text =
  let buf = Buffer.create (String.length text) in
  String.iter
    (fun c ->
      if c <= '\x1f' || c > '\x7e' || String.contains extra c then
        Buffer.add_string buf (Printf.sprintf "%%%02X" (Char.code c))
      else Buffer.add_char buf c)
    text;
  Buffer.contents buf

let url_encode_path = url_percent_encode " \"#<>?`{}"
let url_encode_query special =
  url_percent_encode (if special then " \"#<>'" else " \"#<>")
let url_encode_fragment = url_percent_encode " \"<>`"
let url_encode_userinfo = url_percent_encode " \"#<>?`{}/:;=@[\\]^|"

(* UTF-8 decode for IDNA labels (invalid bytes kept as-is) *)
let url_decode_utf8 text =
  let n = String.length text in
  let out = ref [] in
  let i = ref 0 in
  while !i < n do
    let b = Char.code text.[!i] in
    let cont j = j < n && Char.code text.[j] land 0xc0 = 0x80 in
    let cp, len =
      if b < 0x80 then (b, 1)
      else if b land 0xe0 = 0xc0 && cont (!i + 1) then
        (((b land 0x1f) lsl 6) lor (Char.code text.[!i + 1] land 0x3f), 2)
      else if b land 0xf0 = 0xe0 && cont (!i + 1) && cont (!i + 2) then
        ( ((b land 0x0f) lsl 12)
          lor ((Char.code text.[!i + 1] land 0x3f) lsl 6)
          lor (Char.code text.[!i + 2] land 0x3f),
          3 )
      else if
        b land 0xf8 = 0xf0 && cont (!i + 1) && cont (!i + 2)
        && cont (!i + 3)
      then
        ( ((b land 0x07) lsl 18)
          lor ((Char.code text.[!i + 1] land 0x3f) lsl 12)
          lor ((Char.code text.[!i + 2] land 0x3f) lsl 6)
          lor (Char.code text.[!i + 3] land 0x3f),
          4 )
      else (b, 1)
    in
    out := cp :: !out;
    i := !i + len
  done;
  List.rev !out

(* RFC 3492 punycode encoding of one label (IDNA ToASCII) *)
let url_punycode_encode label =
  let cps = url_decode_utf8 label in
  let buf = Buffer.create (String.length label + 8) in
  let basic =
    List.filter (fun cp -> cp < 0x80) cps
  in
  List.iter (fun cp -> Buffer.add_char buf (Char.chr cp)) basic;
  let handled = ref (List.length basic) in
  if !handled > 0 && !handled < List.length cps then
    Buffer.add_char buf '-';
  let total = List.length cps in
  let n = ref 128 and delta = ref 0 and bias = ref 72 in
  let adapt delta numpoints first =
    let delta = if first then delta / 700 else delta / 2 in
    let delta = delta + (delta / numpoints) in
    let k = ref 0 in
    let delta = ref delta in
    while !delta > (36 * 26) / 2 do
      delta := !delta / 35;
      k := !k + 36
    done;
    !k + (((36 + 1) * !delta) / (!delta + 38))
  in
  let encode_digit d =
    if d < 26 then Char.chr (Char.code 'a' + d)
    else Char.chr (Char.code '0' + d - 26)
  in
  while !handled < total do
    let m =
      List.fold_left
        (fun acc cp -> if cp >= !n && cp < acc then cp else acc)
        max_int cps
    in
    delta := !delta + ((m - !n) * (!handled + 1));
    n := m;
    List.iter
      (fun cp ->
        if cp < !n then incr delta
        else if cp = !n then begin
          let q = ref !delta in
          let k = ref 36 in
          let rec emit () =
            let t =
              if !k <= !bias then 1
              else if !k >= !bias + 26 then 26
              else !k - !bias
            in
            if !q < t then Buffer.add_char buf (encode_digit !q)
            else begin
              Buffer.add_char buf
                (encode_digit (t + ((!q - t) mod (36 - t))));
              q := (!q - t) / (36 - t);
              k := !k + 36;
              emit ()
            end
          in
          emit ();
          bias := adapt !delta (!handled + 1) (!handled = List.length basic);
          delta := 0;
          incr handled
        end)
      cps;
    incr delta;
    incr n
  done;
  Buffer.contents buf

(* ---------- IDNA / UTS46 (url crate domain_to_ascii) ----------
   WHATWG domainToASCII: Unicode ToASCII with CheckHyphens=false,
   CheckBidi=true, CheckJoiners=true, Transitional=false (ß and
   ZWJ/ZWNJ are deviations, kept), UseSTD3ASCIIRules=false.
   Steps per label: UTS46 mapping (ignored code points dropped,
   compatibility/fullwidth forms mapped, case folded), NFC
   normalization, label validation (disallowed code points,
   leading combining mark, CONTEXTJ joiner rules, CONTEXTO
   rules, RFC 5893 bidi rules), punycode encoding with the
   1..63 octet label limit, xn-- labels decoded and
   round-trip validated.  Domain: ideographic/fullwidth dots
   are label separators, one trailing empty label (root) is
   kept, other empty labels fail, total length <= 253 octets
   (254 with the root dot).
   Reuse note: ococ has no IDNA/UTS46 implementation (its URL
   handling is opencode provider config strings); the NFC
   composition table below is transcribed Unicode data in the
   style of ococ lib/unicode_norm.ml, which is not linked into
   this library. *)

let url_encode_utf8_cp buf cp =
  if cp < 0x80 then Buffer.add_char buf (Char.chr cp)
  else if cp < 0x800 then begin
    Buffer.add_char buf (Char.chr (0xc0 lor (cp lsr 6)));
    Buffer.add_char buf (Char.chr (0x80 lor (cp land 0x3f)))
  end
  else if cp < 0x10000 then begin
    Buffer.add_char buf (Char.chr (0xe0 lor (cp lsr 12)));
    Buffer.add_char buf (Char.chr (0x80 lor ((cp lsr 6) land 0x3f)));
    Buffer.add_char buf (Char.chr (0x80 lor (cp land 0x3f)))
  end
  else begin
    Buffer.add_char buf (Char.chr (0xf0 lor (cp lsr 18)));
    Buffer.add_char buf (Char.chr (0x80 lor ((cp lsr 12) land 0x3f)));
    Buffer.add_char buf (Char.chr (0x80 lor ((cp lsr 6) land 0x3f)));
    Buffer.add_char buf (Char.chr (0x80 lor (cp land 0x3f)))
  end

let url_encode_utf8 cps =
  let buf = Buffer.create 32 in
  List.iter (url_encode_utf8_cp buf) cps;
  Buffer.contents buf

(* strict UTF-8 decode: overlong forms, surrogates and values
   above U+10FFFF are failures, as in WHATWG UTF-8 decode *)
let url_decode_utf8_strict text =
  let n = String.length text in
  let rec go i acc =
    if i >= n then Some (List.rev acc)
    else
      let b = Char.code text.[i] in
      let cont j =
        if j < n then
          let c = Char.code text.[j] in
          if c land 0xc0 = 0x80 then Some (c land 0x3f) else None
        else None
      in
      if b < 0x80 then go (i + 1) (b :: acc)
      else if b >= 0xc2 && b <= 0xdf then
        match cont (i + 1) with
        | Some c1 -> go (i + 2) ((((b land 0x1f) lsl 6) lor c1) :: acc)
        | None -> None
      else if b >= 0xe0 && b <= 0xef then
        match (cont (i + 1), cont (i + 2)) with
        | Some c1, Some c2 ->
            let cp =
              ((b land 0x0f) lsl 12) lor (c1 lsl 6) lor c2
            in
            if cp < 0x800 || (cp >= 0xd800 && cp <= 0xdfff) then
              None
            else go (i + 3) (cp :: acc)
        | _ -> None
      else if b >= 0xf0 && b <= 0xf4 then
        match (cont (i + 1), cont (i + 2), cont (i + 3)) with
        | Some c1, Some c2, Some c3 ->
            let cp =
              ((b land 0x07) lsl 18) lor (c1 lsl 12) lor (c2 lsl 6)
              lor c3
            in
            if cp < 0x10000 || cp > 0x10ffff then None
            else go (i + 4) (cp :: acc)
        | _ -> None
      else None
  in
  go 0 []

(* RFC 3492 punycode decoding of an xn-- label body *)
let url_punycode_decode body =
  let n = String.length body in
  let basic, rest =
    match String.rindex_opt body '-' with
    | Some i ->
        ( String.sub body 0 i,
          String.sub body (i + 1) (n - i - 1) )
    | None -> ("", body)
  in
  if
    String.exists (fun c -> c >= '\x80') basic
    || (basic <> "" && rest = "")
  then None
  else
    let output =
      ref
        (List.init (String.length basic) (fun i ->
             Char.code basic.[i]))
    in
    let decode_digit c =
      if c >= 'a' && c <= 'z' then Char.code c - Char.code 'a'
      else if c >= 'A' && c <= 'Z' then Char.code c - Char.code 'A'
      else if c >= '0' && c <= '9' then
        Char.code c - Char.code '0' + 26
      else -1
    in
    let adapt delta numpoints first =
      let delta = if first then delta / 700 else delta / 2 in
      let delta = delta + (delta / numpoints) in
      let k = ref 0 and delta = ref delta in
      while !delta > (36 * 26) / 2 do
        delta := !delta / 35;
        k := !k + 36
      done;
      !k + (((36 + 1) * !delta) / (!delta + 38))
    in
    let code = ref 128 and index = ref 0 and bias = ref 72 in
    let pos = ref 0 and failed = ref false in
    while (not !failed) && !pos < String.length rest do
      let old_index = !index in
      let weight = ref 1 and k = ref 36 in
      let rec read () =
        if !pos >= String.length rest then failed := true
        else
          let digit = decode_digit rest.[!pos] in
          incr pos;
          if digit < 0 then failed := true
          else begin
            index := !index + (digit * !weight);
            if !index > 0x10ffff * 4 then failed := true
            else
              let t =
                if !k <= !bias then 1
                else if !k >= !bias + 26 then 26
                else !k - !bias
              in
              if digit >= t then begin
                weight := !weight * (36 - t);
                k := !k + 36;
                read ()
              end
          end
      in
      read ();
      if not !failed then begin
        let out_len = List.length !output + 1 in
        bias :=
          adapt (!index - old_index) out_len (old_index = 0);
        if !index / out_len > 0x10ffff - !code then
          failed := true
        else begin
          code := !code + (!index / out_len);
          index := !index mod out_len;
          if !code > 0x10ffff
             || (!code >= 0xd800 && !code <= 0xdfff)
          then failed := true
          else begin
            let rec insert i = function
              | [] -> [ !code ]
              | x :: xs ->
                  if i = 0 then !code :: x :: xs
                  else x :: insert (i - 1) xs
            in
            output := insert !index !output;
            incr index
          end
        end
      end
    done;
    if !failed then None else Some !output

let url_nfc_compose_table =
  [
    ((0x41,0x300),0xc0); ((0x41,0x301),0xc1); ((0x41,0x302),0xc2); ((0x41,0x303),0xc3); ((0x41,0x308),0xc4); ((0x41,0x30a),0xc5);
    ((0x43,0x327),0xc7); ((0x45,0x300),0xc8); ((0x45,0x301),0xc9); ((0x45,0x302),0xca); ((0x45,0x308),0xcb); ((0x49,0x300),0xcc);
    ((0x49,0x301),0xcd); ((0x49,0x302),0xce); ((0x49,0x308),0xcf); ((0x4e,0x303),0xd1); ((0x4f,0x300),0xd2); ((0x4f,0x301),0xd3);
    ((0x4f,0x302),0xd4); ((0x4f,0x303),0xd5); ((0x4f,0x308),0xd6); ((0x55,0x300),0xd9); ((0x55,0x301),0xda); ((0x55,0x302),0xdb);
    ((0x55,0x308),0xdc); ((0x59,0x301),0xdd); ((0x61,0x300),0xe0); ((0x61,0x301),0xe1); ((0x61,0x302),0xe2); ((0x61,0x303),0xe3);
    ((0x61,0x308),0xe4); ((0x61,0x30a),0xe5); ((0x63,0x327),0xe7); ((0x65,0x300),0xe8); ((0x65,0x301),0xe9); ((0x65,0x302),0xea);
    ((0x65,0x308),0xeb); ((0x69,0x300),0xec); ((0x69,0x301),0xed); ((0x69,0x302),0xee); ((0x69,0x308),0xef); ((0x6e,0x303),0xf1);
    ((0x6f,0x300),0xf2); ((0x6f,0x301),0xf3); ((0x6f,0x302),0xf4); ((0x6f,0x303),0xf5); ((0x6f,0x308),0xf6); ((0x75,0x300),0xf9);
    ((0x75,0x301),0xfa); ((0x75,0x302),0xfb); ((0x75,0x308),0xfc); ((0x79,0x301),0xfd); ((0x79,0x308),0xff); ((0x41,0x304),0x100);
    ((0x61,0x304),0x101); ((0x41,0x306),0x102); ((0x61,0x306),0x103); ((0x41,0x328),0x104); ((0x61,0x328),0x105); ((0x43,0x301),0x106);
    ((0x63,0x301),0x107); ((0x43,0x302),0x108); ((0x63,0x302),0x109); ((0x43,0x307),0x10a); ((0x63,0x307),0x10b); ((0x43,0x30c),0x10c);
    ((0x63,0x30c),0x10d); ((0x44,0x30c),0x10e); ((0x64,0x30c),0x10f); ((0x45,0x304),0x112); ((0x65,0x304),0x113); ((0x45,0x306),0x114);
    ((0x65,0x306),0x115); ((0x45,0x307),0x116); ((0x65,0x307),0x117); ((0x45,0x328),0x118); ((0x65,0x328),0x119); ((0x45,0x30c),0x11a);
    ((0x65,0x30c),0x11b); ((0x47,0x302),0x11c); ((0x67,0x302),0x11d); ((0x47,0x306),0x11e); ((0x67,0x306),0x11f); ((0x47,0x307),0x120);
    ((0x67,0x307),0x121); ((0x47,0x327),0x122); ((0x67,0x327),0x123); ((0x48,0x302),0x124); ((0x68,0x302),0x125); ((0x49,0x303),0x128);
    ((0x69,0x303),0x129); ((0x49,0x304),0x12a); ((0x69,0x304),0x12b); ((0x49,0x306),0x12c); ((0x69,0x306),0x12d); ((0x49,0x328),0x12e);
    ((0x69,0x328),0x12f); ((0x49,0x307),0x130); ((0x4a,0x302),0x134); ((0x6a,0x302),0x135); ((0x4b,0x327),0x136); ((0x6b,0x327),0x137);
    ((0x4c,0x301),0x139); ((0x6c,0x301),0x13a); ((0x4c,0x327),0x13b); ((0x6c,0x327),0x13c); ((0x4c,0x30c),0x13d); ((0x6c,0x30c),0x13e);
    ((0x4e,0x301),0x143); ((0x6e,0x301),0x144); ((0x4e,0x327),0x145); ((0x6e,0x327),0x146); ((0x4e,0x30c),0x147); ((0x6e,0x30c),0x148);
    ((0x4f,0x304),0x14c); ((0x6f,0x304),0x14d); ((0x4f,0x306),0x14e); ((0x6f,0x306),0x14f); ((0x4f,0x30b),0x150); ((0x6f,0x30b),0x151);
    ((0x52,0x301),0x154); ((0x72,0x301),0x155); ((0x52,0x327),0x156); ((0x72,0x327),0x157); ((0x52,0x30c),0x158); ((0x72,0x30c),0x159);
    ((0x53,0x301),0x15a); ((0x73,0x301),0x15b); ((0x53,0x302),0x15c); ((0x73,0x302),0x15d); ((0x53,0x327),0x15e); ((0x73,0x327),0x15f);
    ((0x53,0x30c),0x160); ((0x73,0x30c),0x161); ((0x54,0x327),0x162); ((0x74,0x327),0x163); ((0x54,0x30c),0x164); ((0x74,0x30c),0x165);
    ((0x55,0x303),0x168); ((0x75,0x303),0x169); ((0x55,0x304),0x16a); ((0x75,0x304),0x16b); ((0x55,0x306),0x16c); ((0x75,0x306),0x16d);
    ((0x55,0x30a),0x16e); ((0x75,0x30a),0x16f); ((0x55,0x30b),0x170); ((0x75,0x30b),0x171); ((0x55,0x328),0x172); ((0x75,0x328),0x173);
    ((0x57,0x302),0x174); ((0x77,0x302),0x175); ((0x59,0x302),0x176); ((0x79,0x302),0x177); ((0x59,0x308),0x178); ((0x5a,0x301),0x179);
    ((0x7a,0x301),0x17a); ((0x5a,0x307),0x17b); ((0x7a,0x307),0x17c); ((0x5a,0x30c),0x17d); ((0x7a,0x30c),0x17e); ((0x4f,0x31b),0x1a0);
    ((0x6f,0x31b),0x1a1); ((0x55,0x31b),0x1af); ((0x75,0x31b),0x1b0); ((0x41,0x30c),0x1cd); ((0x61,0x30c),0x1ce); ((0x49,0x30c),0x1cf);
    ((0x69,0x30c),0x1d0); ((0x4f,0x30c),0x1d1); ((0x6f,0x30c),0x1d2); ((0x55,0x30c),0x1d3); ((0x75,0x30c),0x1d4); ((0xdc,0x304),0x1d5);
    ((0xfc,0x304),0x1d6); ((0xdc,0x301),0x1d7); ((0xfc,0x301),0x1d8); ((0xdc,0x30c),0x1d9); ((0xfc,0x30c),0x1da); ((0xdc,0x300),0x1db);
    ((0xfc,0x300),0x1dc); ((0xc4,0x304),0x1de); ((0xe4,0x304),0x1df); ((0x226,0x304),0x1e0); ((0x227,0x304),0x1e1); ((0xc6,0x304),0x1e2);
    ((0xe6,0x304),0x1e3); ((0x47,0x30c),0x1e6); ((0x67,0x30c),0x1e7); ((0x4b,0x30c),0x1e8); ((0x6b,0x30c),0x1e9); ((0x4f,0x328),0x1ea);
    ((0x6f,0x328),0x1eb); ((0x1ea,0x304),0x1ec); ((0x1eb,0x304),0x1ed); ((0x1b7,0x30c),0x1ee); ((0x292,0x30c),0x1ef); ((0x6a,0x30c),0x1f0);
    ((0x47,0x301),0x1f4); ((0x67,0x301),0x1f5); ((0x4e,0x300),0x1f8); ((0x6e,0x300),0x1f9); ((0xc5,0x301),0x1fa); ((0xe5,0x301),0x1fb);
    ((0xc6,0x301),0x1fc); ((0xe6,0x301),0x1fd); ((0xd8,0x301),0x1fe); ((0xf8,0x301),0x1ff); ((0x41,0x30f),0x200); ((0x61,0x30f),0x201);
    ((0x41,0x311),0x202); ((0x61,0x311),0x203); ((0x45,0x30f),0x204); ((0x65,0x30f),0x205); ((0x45,0x311),0x206); ((0x65,0x311),0x207);
    ((0x49,0x30f),0x208); ((0x69,0x30f),0x209); ((0x49,0x311),0x20a); ((0x69,0x311),0x20b); ((0x4f,0x30f),0x20c); ((0x6f,0x30f),0x20d);
    ((0x4f,0x311),0x20e); ((0x6f,0x311),0x20f); ((0x52,0x30f),0x210); ((0x72,0x30f),0x211); ((0x52,0x311),0x212); ((0x72,0x311),0x213);
    ((0x55,0x30f),0x214); ((0x75,0x30f),0x215); ((0x55,0x311),0x216); ((0x75,0x311),0x217); ((0x53,0x326),0x218); ((0x73,0x326),0x219);
    ((0x54,0x326),0x21a); ((0x74,0x326),0x21b); ((0x48,0x30c),0x21e); ((0x68,0x30c),0x21f); ((0x41,0x307),0x226); ((0x61,0x307),0x227);
    ((0x45,0x327),0x228); ((0x65,0x327),0x229); ((0xd6,0x304),0x22a); ((0xf6,0x304),0x22b); ((0xd5,0x304),0x22c); ((0xf5,0x304),0x22d);
    ((0x4f,0x307),0x22e); ((0x6f,0x307),0x22f); ((0x22e,0x304),0x230); ((0x22f,0x304),0x231); ((0x59,0x304),0x232); ((0x79,0x304),0x233);
    ((0xa8,0x301),0x385); ((0x391,0x301),0x386); ((0x395,0x301),0x388); ((0x397,0x301),0x389); ((0x399,0x301),0x38a); ((0x39f,0x301),0x38c);
    ((0x3a5,0x301),0x38e); ((0x3a9,0x301),0x38f); ((0x3ca,0x301),0x390); ((0x399,0x308),0x3aa); ((0x3a5,0x308),0x3ab); ((0x3b1,0x301),0x3ac);
    ((0x3b5,0x301),0x3ad); ((0x3b7,0x301),0x3ae); ((0x3b9,0x301),0x3af); ((0x3cb,0x301),0x3b0); ((0x3b9,0x308),0x3ca); ((0x3c5,0x308),0x3cb);
    ((0x3bf,0x301),0x3cc); ((0x3c5,0x301),0x3cd); ((0x3c9,0x301),0x3ce); ((0x3d2,0x301),0x3d3); ((0x3d2,0x308),0x3d4); ((0x415,0x300),0x400);
    ((0x415,0x308),0x401); ((0x413,0x301),0x403); ((0x406,0x308),0x407); ((0x41a,0x301),0x40c); ((0x418,0x300),0x40d); ((0x423,0x306),0x40e);
    ((0x418,0x306),0x419); ((0x438,0x306),0x439); ((0x435,0x300),0x450); ((0x435,0x308),0x451); ((0x433,0x301),0x453); ((0x456,0x308),0x457);
    ((0x43a,0x301),0x45c); ((0x438,0x300),0x45d); ((0x443,0x306),0x45e); ((0x474,0x30f),0x476); ((0x475,0x30f),0x477); ((0x416,0x306),0x4c1);
    ((0x436,0x306),0x4c2); ((0x410,0x306),0x4d0); ((0x430,0x306),0x4d1); ((0x410,0x308),0x4d2); ((0x430,0x308),0x4d3); ((0x415,0x306),0x4d6);
    ((0x435,0x306),0x4d7); ((0x4d8,0x308),0x4da); ((0x4d9,0x308),0x4db); ((0x416,0x308),0x4dc); ((0x436,0x308),0x4dd); ((0x417,0x308),0x4de);
    ((0x437,0x308),0x4df); ((0x418,0x304),0x4e2); ((0x438,0x304),0x4e3); ((0x418,0x308),0x4e4); ((0x438,0x308),0x4e5); ((0x41e,0x308),0x4e6);
    ((0x43e,0x308),0x4e7); ((0x4e8,0x308),0x4ea); ((0x4e9,0x308),0x4eb); ((0x42d,0x308),0x4ec); ((0x44d,0x308),0x4ed); ((0x423,0x304),0x4ee);
    ((0x443,0x304),0x4ef); ((0x423,0x308),0x4f0); ((0x443,0x308),0x4f1); ((0x423,0x30b),0x4f2); ((0x443,0x30b),0x4f3); ((0x427,0x308),0x4f4);
    ((0x447,0x308),0x4f5); ((0x42b,0x308),0x4f8); ((0x44b,0x308),0x4f9); ((0x627,0x653),0x622); ((0x627,0x654),0x623); ((0x648,0x654),0x624);
    ((0x627,0x655),0x625); ((0x64a,0x654),0x626); ((0x6d5,0x654),0x6c0); ((0x6c1,0x654),0x6c2); ((0x6d2,0x654),0x6d3); ((0x928,0x93c),0x929);
    ((0x930,0x93c),0x931); ((0x933,0x93c),0x934); ((0x9c7,0x9be),0x9cb); ((0x9c7,0x9d7),0x9cc); ((0xb47,0xb56),0xb48); ((0xb47,0xb3e),0xb4b);
    ((0xb47,0xb57),0xb4c); ((0xb92,0xbd7),0xb94); ((0xbc6,0xbbe),0xbca); ((0xbc7,0xbbe),0xbcb); ((0xbc6,0xbd7),0xbcc); ((0xc46,0xc56),0xc48);
    ((0xcbf,0xcd5),0xcc0); ((0xcc6,0xcd5),0xcc7); ((0xcc6,0xcd6),0xcc8); ((0xcc6,0xcc2),0xcca); ((0xcca,0xcd5),0xccb); ((0xd46,0xd3e),0xd4a);
    ((0xd47,0xd3e),0xd4b); ((0xd46,0xd57),0xd4c); ((0xdd9,0xdca),0xdda); ((0xdd9,0xdcf),0xddc); ((0xddc,0xdca),0xddd); ((0xdd9,0xddf),0xdde);
    ((0x1025,0x102e),0x1026); ((0x1b05,0x1b35),0x1b06); ((0x1b07,0x1b35),0x1b08); ((0x1b09,0x1b35),0x1b0a); ((0x1b0b,0x1b35),0x1b0c); ((0x1b0d,0x1b35),0x1b0e);
    ((0x1b11,0x1b35),0x1b12); ((0x1b3a,0x1b35),0x1b3b); ((0x1b3c,0x1b35),0x1b3d); ((0x1b3e,0x1b35),0x1b40); ((0x1b3f,0x1b35),0x1b41); ((0x1b42,0x1b35),0x1b43);
    ((0x41,0x325),0x1e00); ((0x61,0x325),0x1e01); ((0x42,0x307),0x1e02); ((0x62,0x307),0x1e03); ((0x42,0x323),0x1e04); ((0x62,0x323),0x1e05);
    ((0x42,0x331),0x1e06); ((0x62,0x331),0x1e07); ((0xc7,0x301),0x1e08); ((0xe7,0x301),0x1e09); ((0x44,0x307),0x1e0a); ((0x64,0x307),0x1e0b);
    ((0x44,0x323),0x1e0c); ((0x64,0x323),0x1e0d); ((0x44,0x331),0x1e0e); ((0x64,0x331),0x1e0f); ((0x44,0x327),0x1e10); ((0x64,0x327),0x1e11);
    ((0x44,0x32d),0x1e12); ((0x64,0x32d),0x1e13); ((0x112,0x300),0x1e14); ((0x113,0x300),0x1e15); ((0x112,0x301),0x1e16); ((0x113,0x301),0x1e17);
    ((0x45,0x32d),0x1e18); ((0x65,0x32d),0x1e19); ((0x45,0x330),0x1e1a); ((0x65,0x330),0x1e1b); ((0x228,0x306),0x1e1c); ((0x229,0x306),0x1e1d);
    ((0x46,0x307),0x1e1e); ((0x66,0x307),0x1e1f); ((0x47,0x304),0x1e20); ((0x67,0x304),0x1e21); ((0x48,0x307),0x1e22); ((0x68,0x307),0x1e23);
    ((0x48,0x323),0x1e24); ((0x68,0x323),0x1e25); ((0x48,0x308),0x1e26); ((0x68,0x308),0x1e27); ((0x48,0x327),0x1e28); ((0x68,0x327),0x1e29);
    ((0x48,0x32e),0x1e2a); ((0x68,0x32e),0x1e2b); ((0x49,0x330),0x1e2c); ((0x69,0x330),0x1e2d); ((0xcf,0x301),0x1e2e); ((0xef,0x301),0x1e2f);
    ((0x4b,0x301),0x1e30); ((0x6b,0x301),0x1e31); ((0x4b,0x323),0x1e32); ((0x6b,0x323),0x1e33); ((0x4b,0x331),0x1e34); ((0x6b,0x331),0x1e35);
    ((0x4c,0x323),0x1e36); ((0x6c,0x323),0x1e37); ((0x1e36,0x304),0x1e38); ((0x1e37,0x304),0x1e39); ((0x4c,0x331),0x1e3a); ((0x6c,0x331),0x1e3b);
    ((0x4c,0x32d),0x1e3c); ((0x6c,0x32d),0x1e3d); ((0x4d,0x301),0x1e3e); ((0x6d,0x301),0x1e3f); ((0x4d,0x307),0x1e40); ((0x6d,0x307),0x1e41);
    ((0x4d,0x323),0x1e42); ((0x6d,0x323),0x1e43); ((0x4e,0x307),0x1e44); ((0x6e,0x307),0x1e45); ((0x4e,0x323),0x1e46); ((0x6e,0x323),0x1e47);
    ((0x4e,0x331),0x1e48); ((0x6e,0x331),0x1e49); ((0x4e,0x32d),0x1e4a); ((0x6e,0x32d),0x1e4b); ((0xd5,0x301),0x1e4c); ((0xf5,0x301),0x1e4d);
    ((0xd5,0x308),0x1e4e); ((0xf5,0x308),0x1e4f); ((0x14c,0x300),0x1e50); ((0x14d,0x300),0x1e51); ((0x14c,0x301),0x1e52); ((0x14d,0x301),0x1e53);
    ((0x50,0x301),0x1e54); ((0x70,0x301),0x1e55); ((0x50,0x307),0x1e56); ((0x70,0x307),0x1e57); ((0x52,0x307),0x1e58); ((0x72,0x307),0x1e59);
    ((0x52,0x323),0x1e5a); ((0x72,0x323),0x1e5b); ((0x1e5a,0x304),0x1e5c); ((0x1e5b,0x304),0x1e5d); ((0x52,0x331),0x1e5e); ((0x72,0x331),0x1e5f);
    ((0x53,0x307),0x1e60); ((0x73,0x307),0x1e61); ((0x53,0x323),0x1e62); ((0x73,0x323),0x1e63); ((0x15a,0x307),0x1e64); ((0x15b,0x307),0x1e65);
    ((0x160,0x307),0x1e66); ((0x161,0x307),0x1e67); ((0x1e62,0x307),0x1e68); ((0x1e63,0x307),0x1e69); ((0x54,0x307),0x1e6a); ((0x74,0x307),0x1e6b);
    ((0x54,0x323),0x1e6c); ((0x74,0x323),0x1e6d); ((0x54,0x331),0x1e6e); ((0x74,0x331),0x1e6f); ((0x54,0x32d),0x1e70); ((0x74,0x32d),0x1e71);
    ((0x55,0x324),0x1e72); ((0x75,0x324),0x1e73); ((0x55,0x330),0x1e74); ((0x75,0x330),0x1e75); ((0x55,0x32d),0x1e76); ((0x75,0x32d),0x1e77);
    ((0x168,0x301),0x1e78); ((0x169,0x301),0x1e79); ((0x16a,0x308),0x1e7a); ((0x16b,0x308),0x1e7b); ((0x56,0x303),0x1e7c); ((0x76,0x303),0x1e7d);
    ((0x56,0x323),0x1e7e); ((0x76,0x323),0x1e7f); ((0x57,0x300),0x1e80); ((0x77,0x300),0x1e81); ((0x57,0x301),0x1e82); ((0x77,0x301),0x1e83);
    ((0x57,0x308),0x1e84); ((0x77,0x308),0x1e85); ((0x57,0x307),0x1e86); ((0x77,0x307),0x1e87); ((0x57,0x323),0x1e88); ((0x77,0x323),0x1e89);
    ((0x58,0x307),0x1e8a); ((0x78,0x307),0x1e8b); ((0x58,0x308),0x1e8c); ((0x78,0x308),0x1e8d); ((0x59,0x307),0x1e8e); ((0x79,0x307),0x1e8f);
    ((0x5a,0x302),0x1e90); ((0x7a,0x302),0x1e91); ((0x5a,0x323),0x1e92); ((0x7a,0x323),0x1e93); ((0x5a,0x331),0x1e94); ((0x7a,0x331),0x1e95);
    ((0x68,0x331),0x1e96); ((0x74,0x308),0x1e97); ((0x77,0x30a),0x1e98); ((0x79,0x30a),0x1e99); ((0x17f,0x307),0x1e9b); ((0x41,0x323),0x1ea0);
    ((0x61,0x323),0x1ea1); ((0x41,0x309),0x1ea2); ((0x61,0x309),0x1ea3); ((0xc2,0x301),0x1ea4); ((0xe2,0x301),0x1ea5); ((0xc2,0x300),0x1ea6);
    ((0xe2,0x300),0x1ea7); ((0xc2,0x309),0x1ea8); ((0xe2,0x309),0x1ea9); ((0xc2,0x303),0x1eaa); ((0xe2,0x303),0x1eab); ((0x1ea0,0x302),0x1eac);
    ((0x1ea1,0x302),0x1ead); ((0x102,0x301),0x1eae); ((0x103,0x301),0x1eaf); ((0x102,0x300),0x1eb0); ((0x103,0x300),0x1eb1); ((0x102,0x309),0x1eb2);
    ((0x103,0x309),0x1eb3); ((0x102,0x303),0x1eb4); ((0x103,0x303),0x1eb5); ((0x1ea0,0x306),0x1eb6); ((0x1ea1,0x306),0x1eb7); ((0x45,0x323),0x1eb8);
    ((0x65,0x323),0x1eb9); ((0x45,0x309),0x1eba); ((0x65,0x309),0x1ebb); ((0x45,0x303),0x1ebc); ((0x65,0x303),0x1ebd); ((0xca,0x301),0x1ebe);
    ((0xea,0x301),0x1ebf); ((0xca,0x300),0x1ec0); ((0xea,0x300),0x1ec1); ((0xca,0x309),0x1ec2); ((0xea,0x309),0x1ec3); ((0xca,0x303),0x1ec4);
    ((0xea,0x303),0x1ec5); ((0x1eb8,0x302),0x1ec6); ((0x1eb9,0x302),0x1ec7); ((0x49,0x309),0x1ec8); ((0x69,0x309),0x1ec9); ((0x49,0x323),0x1eca);
    ((0x69,0x323),0x1ecb); ((0x4f,0x323),0x1ecc); ((0x6f,0x323),0x1ecd); ((0x4f,0x309),0x1ece); ((0x6f,0x309),0x1ecf); ((0xd4,0x301),0x1ed0);
    ((0xf4,0x301),0x1ed1); ((0xd4,0x300),0x1ed2); ((0xf4,0x300),0x1ed3); ((0xd4,0x309),0x1ed4); ((0xf4,0x309),0x1ed5); ((0xd4,0x303),0x1ed6);
    ((0xf4,0x303),0x1ed7); ((0x1ecc,0x302),0x1ed8); ((0x1ecd,0x302),0x1ed9); ((0x1a0,0x301),0x1eda); ((0x1a1,0x301),0x1edb); ((0x1a0,0x300),0x1edc);
    ((0x1a1,0x300),0x1edd); ((0x1a0,0x309),0x1ede); ((0x1a1,0x309),0x1edf); ((0x1a0,0x303),0x1ee0); ((0x1a1,0x303),0x1ee1); ((0x1a0,0x323),0x1ee2);
    ((0x1a1,0x323),0x1ee3); ((0x55,0x323),0x1ee4); ((0x75,0x323),0x1ee5); ((0x55,0x309),0x1ee6); ((0x75,0x309),0x1ee7); ((0x1af,0x301),0x1ee8);
    ((0x1b0,0x301),0x1ee9); ((0x1af,0x300),0x1eea); ((0x1b0,0x300),0x1eeb); ((0x1af,0x309),0x1eec); ((0x1b0,0x309),0x1eed); ((0x1af,0x303),0x1eee);
    ((0x1b0,0x303),0x1eef); ((0x1af,0x323),0x1ef0); ((0x1b0,0x323),0x1ef1); ((0x59,0x300),0x1ef2); ((0x79,0x300),0x1ef3); ((0x59,0x323),0x1ef4);
    ((0x79,0x323),0x1ef5); ((0x59,0x309),0x1ef6); ((0x79,0x309),0x1ef7); ((0x59,0x303),0x1ef8); ((0x79,0x303),0x1ef9); ((0x3b1,0x313),0x1f00);
    ((0x3b1,0x314),0x1f01); ((0x1f00,0x300),0x1f02); ((0x1f01,0x300),0x1f03); ((0x1f00,0x301),0x1f04); ((0x1f01,0x301),0x1f05); ((0x1f00,0x342),0x1f06);
    ((0x1f01,0x342),0x1f07); ((0x391,0x313),0x1f08); ((0x391,0x314),0x1f09); ((0x1f08,0x300),0x1f0a); ((0x1f09,0x300),0x1f0b); ((0x1f08,0x301),0x1f0c);
    ((0x1f09,0x301),0x1f0d); ((0x1f08,0x342),0x1f0e); ((0x1f09,0x342),0x1f0f); ((0x3b5,0x313),0x1f10); ((0x3b5,0x314),0x1f11); ((0x1f10,0x300),0x1f12);
    ((0x1f11,0x300),0x1f13); ((0x1f10,0x301),0x1f14); ((0x1f11,0x301),0x1f15); ((0x395,0x313),0x1f18); ((0x395,0x314),0x1f19); ((0x1f18,0x300),0x1f1a);
    ((0x1f19,0x300),0x1f1b); ((0x1f18,0x301),0x1f1c); ((0x1f19,0x301),0x1f1d); ((0x3b7,0x313),0x1f20); ((0x3b7,0x314),0x1f21); ((0x1f20,0x300),0x1f22);
    ((0x1f21,0x300),0x1f23); ((0x1f20,0x301),0x1f24); ((0x1f21,0x301),0x1f25); ((0x1f20,0x342),0x1f26); ((0x1f21,0x342),0x1f27); ((0x397,0x313),0x1f28);
    ((0x397,0x314),0x1f29); ((0x1f28,0x300),0x1f2a); ((0x1f29,0x300),0x1f2b); ((0x1f28,0x301),0x1f2c); ((0x1f29,0x301),0x1f2d); ((0x1f28,0x342),0x1f2e);
    ((0x1f29,0x342),0x1f2f); ((0x3b9,0x313),0x1f30); ((0x3b9,0x314),0x1f31); ((0x1f30,0x300),0x1f32); ((0x1f31,0x300),0x1f33); ((0x1f30,0x301),0x1f34);
    ((0x1f31,0x301),0x1f35); ((0x1f30,0x342),0x1f36); ((0x1f31,0x342),0x1f37); ((0x399,0x313),0x1f38); ((0x399,0x314),0x1f39); ((0x1f38,0x300),0x1f3a);
    ((0x1f39,0x300),0x1f3b); ((0x1f38,0x301),0x1f3c); ((0x1f39,0x301),0x1f3d); ((0x1f38,0x342),0x1f3e); ((0x1f39,0x342),0x1f3f); ((0x3bf,0x313),0x1f40);
    ((0x3bf,0x314),0x1f41); ((0x1f40,0x300),0x1f42); ((0x1f41,0x300),0x1f43); ((0x1f40,0x301),0x1f44); ((0x1f41,0x301),0x1f45); ((0x39f,0x313),0x1f48);
    ((0x39f,0x314),0x1f49); ((0x1f48,0x300),0x1f4a); ((0x1f49,0x300),0x1f4b); ((0x1f48,0x301),0x1f4c); ((0x1f49,0x301),0x1f4d); ((0x3c5,0x313),0x1f50);
    ((0x3c5,0x314),0x1f51); ((0x1f50,0x300),0x1f52); ((0x1f51,0x300),0x1f53); ((0x1f50,0x301),0x1f54); ((0x1f51,0x301),0x1f55); ((0x1f50,0x342),0x1f56);
    ((0x1f51,0x342),0x1f57); ((0x3a5,0x314),0x1f59); ((0x1f59,0x300),0x1f5b); ((0x1f59,0x301),0x1f5d); ((0x1f59,0x342),0x1f5f); ((0x3c9,0x313),0x1f60);
    ((0x3c9,0x314),0x1f61); ((0x1f60,0x300),0x1f62); ((0x1f61,0x300),0x1f63); ((0x1f60,0x301),0x1f64); ((0x1f61,0x301),0x1f65); ((0x1f60,0x342),0x1f66);
    ((0x1f61,0x342),0x1f67); ((0x3a9,0x313),0x1f68); ((0x3a9,0x314),0x1f69); ((0x1f68,0x300),0x1f6a); ((0x1f69,0x300),0x1f6b); ((0x1f68,0x301),0x1f6c);
    ((0x1f69,0x301),0x1f6d); ((0x1f68,0x342),0x1f6e); ((0x1f69,0x342),0x1f6f); ((0x3b1,0x300),0x1f70); ((0x3b5,0x300),0x1f72); ((0x3b7,0x300),0x1f74);
    ((0x3b9,0x300),0x1f76); ((0x3bf,0x300),0x1f78); ((0x3c5,0x300),0x1f7a); ((0x3c9,0x300),0x1f7c); ((0x1f00,0x345),0x1f80); ((0x1f01,0x345),0x1f81);
    ((0x1f02,0x345),0x1f82); ((0x1f03,0x345),0x1f83); ((0x1f04,0x345),0x1f84); ((0x1f05,0x345),0x1f85); ((0x1f06,0x345),0x1f86); ((0x1f07,0x345),0x1f87);
    ((0x1f08,0x345),0x1f88); ((0x1f09,0x345),0x1f89); ((0x1f0a,0x345),0x1f8a); ((0x1f0b,0x345),0x1f8b); ((0x1f0c,0x345),0x1f8c); ((0x1f0d,0x345),0x1f8d);
    ((0x1f0e,0x345),0x1f8e); ((0x1f0f,0x345),0x1f8f); ((0x1f20,0x345),0x1f90); ((0x1f21,0x345),0x1f91); ((0x1f22,0x345),0x1f92); ((0x1f23,0x345),0x1f93);
    ((0x1f24,0x345),0x1f94); ((0x1f25,0x345),0x1f95); ((0x1f26,0x345),0x1f96); ((0x1f27,0x345),0x1f97); ((0x1f28,0x345),0x1f98); ((0x1f29,0x345),0x1f99);
    ((0x1f2a,0x345),0x1f9a); ((0x1f2b,0x345),0x1f9b); ((0x1f2c,0x345),0x1f9c); ((0x1f2d,0x345),0x1f9d); ((0x1f2e,0x345),0x1f9e); ((0x1f2f,0x345),0x1f9f);
    ((0x1f60,0x345),0x1fa0); ((0x1f61,0x345),0x1fa1); ((0x1f62,0x345),0x1fa2); ((0x1f63,0x345),0x1fa3); ((0x1f64,0x345),0x1fa4); ((0x1f65,0x345),0x1fa5);
    ((0x1f66,0x345),0x1fa6); ((0x1f67,0x345),0x1fa7); ((0x1f68,0x345),0x1fa8); ((0x1f69,0x345),0x1fa9); ((0x1f6a,0x345),0x1faa); ((0x1f6b,0x345),0x1fab);
    ((0x1f6c,0x345),0x1fac); ((0x1f6d,0x345),0x1fad); ((0x1f6e,0x345),0x1fae); ((0x1f6f,0x345),0x1faf); ((0x3b1,0x306),0x1fb0); ((0x3b1,0x304),0x1fb1);
    ((0x1f70,0x345),0x1fb2); ((0x3b1,0x345),0x1fb3); ((0x3ac,0x345),0x1fb4); ((0x3b1,0x342),0x1fb6); ((0x1fb6,0x345),0x1fb7); ((0x391,0x306),0x1fb8);
    ((0x391,0x304),0x1fb9); ((0x391,0x300),0x1fba); ((0x391,0x345),0x1fbc); ((0xa8,0x342),0x1fc1); ((0x1f74,0x345),0x1fc2); ((0x3b7,0x345),0x1fc3);
    ((0x3ae,0x345),0x1fc4); ((0x3b7,0x342),0x1fc6); ((0x1fc6,0x345),0x1fc7); ((0x395,0x300),0x1fc8); ((0x397,0x300),0x1fca); ((0x397,0x345),0x1fcc);
    ((0x1fbf,0x300),0x1fcd); ((0x1fbf,0x301),0x1fce); ((0x1fbf,0x342),0x1fcf); ((0x3b9,0x306),0x1fd0); ((0x3b9,0x304),0x1fd1); ((0x3ca,0x300),0x1fd2);
    ((0x3b9,0x342),0x1fd6); ((0x3ca,0x342),0x1fd7); ((0x399,0x306),0x1fd8); ((0x399,0x304),0x1fd9); ((0x399,0x300),0x1fda); ((0x1ffe,0x300),0x1fdd);
    ((0x1ffe,0x301),0x1fde); ((0x1ffe,0x342),0x1fdf); ((0x3c5,0x306),0x1fe0); ((0x3c5,0x304),0x1fe1); ((0x3cb,0x300),0x1fe2); ((0x3c1,0x313),0x1fe4);
    ((0x3c1,0x314),0x1fe5); ((0x3c5,0x342),0x1fe6); ((0x3cb,0x342),0x1fe7); ((0x3a5,0x306),0x1fe8); ((0x3a5,0x304),0x1fe9); ((0x3a5,0x300),0x1fea);
    ((0x3a1,0x314),0x1fec); ((0xa8,0x300),0x1fed); ((0x1f7c,0x345),0x1ff2); ((0x3c9,0x345),0x1ff3); ((0x3ce,0x345),0x1ff4); ((0x3c9,0x342),0x1ff6);
    ((0x1ff6,0x345),0x1ff7); ((0x39f,0x300),0x1ff8); ((0x3a9,0x300),0x1ffa); ((0x3a9,0x345),0x1ffc); ((0x2190,0x338),0x219a); ((0x2192,0x338),0x219b);
    ((0x2194,0x338),0x21ae); ((0x21d0,0x338),0x21cd); ((0x21d4,0x338),0x21ce); ((0x21d2,0x338),0x21cf); ((0x2203,0x338),0x2204); ((0x2208,0x338),0x2209);
    ((0x220b,0x338),0x220c); ((0x2223,0x338),0x2224); ((0x2225,0x338),0x2226); ((0x223c,0x338),0x2241); ((0x2243,0x338),0x2244); ((0x2245,0x338),0x2247);
    ((0x2248,0x338),0x2249); ((0x3d,0x338),0x2260); ((0x2261,0x338),0x2262); ((0x224d,0x338),0x226d); ((0x3c,0x338),0x226e); ((0x3e,0x338),0x226f);
    ((0x2264,0x338),0x2270); ((0x2265,0x338),0x2271); ((0x2272,0x338),0x2274); ((0x2273,0x338),0x2275); ((0x2276,0x338),0x2278); ((0x2277,0x338),0x2279);
    ((0x227a,0x338),0x2280); ((0x227b,0x338),0x2281); ((0x2282,0x338),0x2284); ((0x2283,0x338),0x2285); ((0x2286,0x338),0x2288); ((0x2287,0x338),0x2289);
    ((0x22a2,0x338),0x22ac); ((0x22a8,0x338),0x22ad); ((0x22a9,0x338),0x22ae); ((0x22ab,0x338),0x22af); ((0x227c,0x338),0x22e0); ((0x227d,0x338),0x22e1);
    ((0x2291,0x338),0x22e2); ((0x2292,0x338),0x22e3); ((0x22b2,0x338),0x22ea); ((0x22b3,0x338),0x22eb); ((0x22b4,0x338),0x22ec); ((0x22b5,0x338),0x22ed);
    ((0x304b,0x3099),0x304c); ((0x304d,0x3099),0x304e); ((0x304f,0x3099),0x3050); ((0x3051,0x3099),0x3052); ((0x3053,0x3099),0x3054); ((0x3055,0x3099),0x3056);
    ((0x3057,0x3099),0x3058); ((0x3059,0x3099),0x305a); ((0x305b,0x3099),0x305c); ((0x305d,0x3099),0x305e); ((0x305f,0x3099),0x3060); ((0x3061,0x3099),0x3062);
    ((0x3064,0x3099),0x3065); ((0x3066,0x3099),0x3067); ((0x3068,0x3099),0x3069); ((0x306f,0x3099),0x3070); ((0x306f,0x309a),0x3071); ((0x3072,0x3099),0x3073);
    ((0x3072,0x309a),0x3074); ((0x3075,0x3099),0x3076); ((0x3075,0x309a),0x3077); ((0x3078,0x3099),0x3079); ((0x3078,0x309a),0x307a); ((0x307b,0x3099),0x307c);
    ((0x307b,0x309a),0x307d); ((0x3046,0x3099),0x3094); ((0x309d,0x3099),0x309e); ((0x30ab,0x3099),0x30ac); ((0x30ad,0x3099),0x30ae); ((0x30af,0x3099),0x30b0);
    ((0x30b1,0x3099),0x30b2); ((0x30b3,0x3099),0x30b4); ((0x30b5,0x3099),0x30b6); ((0x30b7,0x3099),0x30b8); ((0x30b9,0x3099),0x30ba); ((0x30bb,0x3099),0x30bc);
    ((0x30bd,0x3099),0x30be); ((0x30bf,0x3099),0x30c0); ((0x30c1,0x3099),0x30c2); ((0x30c4,0x3099),0x30c5); ((0x30c6,0x3099),0x30c7); ((0x30c8,0x3099),0x30c9);
    ((0x30cf,0x3099),0x30d0); ((0x30cf,0x309a),0x30d1); ((0x30d2,0x3099),0x30d3); ((0x30d2,0x309a),0x30d4); ((0x30d5,0x3099),0x30d6); ((0x30d5,0x309a),0x30d7);
    ((0x30d8,0x3099),0x30d9); ((0x30d8,0x309a),0x30da); ((0x30db,0x3099),0x30dc); ((0x30db,0x309a),0x30dd); ((0x30a6,0x3099),0x30f4); ((0x30ef,0x3099),0x30f7);
    ((0x30f0,0x3099),0x30f8); ((0x30f1,0x3099),0x30f9); ((0x30f2,0x3099),0x30fa); ((0x30fd,0x3099),0x30fe); ((0x11099,0x110ba),0x1109a); ((0x1109b,0x110ba),0x1109c);
    ((0x110a5,0x110ba),0x110ab); ((0x11131,0x11127),0x1112e); ((0x11132,0x11127),0x1112f); ((0x11347,0x1133e),0x1134b); ((0x11347,0x11357),0x1134c); ((0x114b9,0x114ba),0x114bb);
    ((0x114b9,0x114b0),0x114bc); ((0x114b9,0x114bd),0x114be); ((0x115b8,0x115af),0x115ba); ((0x115b9,0x115af),0x115bb); ((0x11935,0x11930),0x11938);
  ]

(* canonical combining class for the common combining blocks,
   enough to order marks before NFC composition *)
let url_combining_class cp =
  if cp >= 0x0300 && cp <= 0x036f then
    match cp with
    | 0x0316 | 0x0317 | 0x0318 | 0x0319 | 0x031c | 0x031d | 0x031e
    | 0x031f | 0x0320 | 0x0324 | 0x0325 | 0x0326 | 0x0329 | 0x032a
    | 0x032b | 0x032c | 0x032d | 0x032e | 0x032f | 0x0330 | 0x0331
    | 0x0332 | 0x0333 | 0x0339 | 0x033a | 0x033b | 0x033c | 0x0345
    | 0x0347 | 0x0348 | 0x0349 | 0x034d | 0x034e | 0x0353 | 0x0354
    | 0x0355 | 0x0356 | 0x0359 | 0x035a | 0x035c | 0x035d | 0x035e
    | 0x035f | 0x0360 | 0x0361 | 0x0362 ->
        220
    | 0x0327 | 0x0328 -> 202
    | 0x031b -> 216
    | 0x034f -> 0
    | _ -> 230
  else if cp >= 0x0483 && cp <= 0x0489 then 230
  else if cp >= 0x0591 && cp <= 0x05bd then 230
  else if cp >= 0x0610 && cp <= 0x061a then 230
  else if cp >= 0x064b && cp <= 0x065f then 230
  else if cp = 0x0670 then 35
  else if cp >= 0x06d6 && cp <= 0x06dc then 230
  else if cp >= 0x0e31 && cp <= 0x0e3a then 107
  else if cp >= 0x0e47 && cp <= 0x0e4e then 107
  else if cp >= 0x1ab0 && cp <= 0x1aff then 230
  else if cp >= 0x1dc0 && cp <= 0x1dff then 230
  else if cp >= 0x20d0 && cp <= 0x20f0 then 230
  else if cp >= 0xfe00 && cp <= 0xfe0f then 0
  else if cp >= 0xfe20 && cp <= 0xfe2f then 230
  else 0

let url_is_combining_mark cp =
  url_combining_class cp > 0
  || (cp >= 0x0900 && cp <= 0x097f
     && List.mem cp
          [
            0x0900; 0x0901; 0x0902; 0x0903; 0x093a; 0x093b; 0x093c;
            0x093e; 0x093f; 0x0940; 0x0941; 0x0942; 0x0943; 0x0944;
            0x0945; 0x0946; 0x0947; 0x0948; 0x0949; 0x094a; 0x094b;
            0x094c; 0x094d; 0x094e; 0x094f; 0x0951; 0x0952; 0x0953;
            0x0954; 0x0955; 0x0956; 0x0957; 0x0962; 0x0963;
          ])
  || (cp >= 0x0e31 && cp <= 0x0e3a)
  || (cp >= 0x0e47 && cp <= 0x0e4e)
  || (cp >= 0xeb1 && cp <= 0xebc)
  || (cp >= 0xec8 && cp <= 0xecd)

(* NFC: canonical ordering of combining sequences, then
   composition of starter + mark pairs *)
let url_nfc cps =
  let rec order acc = function
    | [] -> List.rev acc
    | cp :: rest ->
        let cc = url_combining_class cp in
        if cc = 0 then order (cp :: acc) rest
        else
          let rec insert acc =
            match acc with
            | prev :: tail when url_combining_class prev > cc ->
                prev :: insert tail
            | _ -> cp :: acc
          in
          order (insert acc) rest
  in
  let ordered = order [] cps in
  let rec compose starter acc last_cc = function
    | [] -> List.rev (starter :: acc)
    | cp :: rest -> (
        let cc = url_combining_class cp in
        match
          if cc > 0 && (last_cc = 0 || last_cc < cc) then
            List.assoc_opt (starter, cp) url_nfc_compose_table
          else None
        with
        | Some composed -> compose composed acc last_cc rest
        | None ->
            if cc = 0 then
              compose cp (starter :: acc) 0 rest
            else compose starter (cp :: acc) cc rest)
  in
  match ordered with
  | [] -> []
  | first :: rest -> compose first [] 0 rest

(* UTS46 mapping of one code point (non-transitional) *)
let url_uts46_map_cp cp =
  match cp with
  (* ignored: soft hyphen, combining grapheme joiner, zero
     width space, word joiner, BOM, variation selectors,
     default ignorables *)
  | 0x00ad | 0x034f | 0x061c | 0x115f | 0x1160 | 0x17b4 | 0x17b5
  | 0x180b | 0x180c | 0x180d | 0x180e | 0x180f | 0x200b | 0x2060
  | 0x2061 | 0x2062 | 0x2063 | 0x2064 | 0x206a | 0x206b | 0x206c
  | 0x206d | 0x206e | 0x206f | 0x3164 | 0xfe00 | 0xfe01 | 0xfe02
  | 0xfe03 | 0xfe04 | 0xfe05 | 0xfe06 | 0xfe07 | 0xfe08 | 0xfe09
  | 0xfe0a | 0xfe0b | 0xfe0c | 0xfe0d | 0xfe0e | 0xfe0f | 0xfeff
  | 0xffa0 | 0xfff0 | 0xfff1 | 0xfff2 | 0xfff3 | 0xfff4 | 0xfff5
  | 0xfff6 | 0xfff7 | 0xfff8 ->
      []
  | cp when cp >= 0xe0100 && cp <= 0xe01ef -> []
  (* deviation / mapped specials *)
  | 0x0130 -> [ 0x69; 0x0307 ] (* İ -> i + combining dot *)
  | 0x03c2 -> [ 0x03c3 ] (* final sigma -> sigma *)
  | 0x212a -> [ 0x6b ] (* Kelvin -> k *)
  | 0x212b -> [ 0xe5 ] (* Angstrom -> å *)
  | 0x1f88 | 0x1f89 | 0x1f8a | 0x1f8b | 0x1f8c | 0x1f8d | 0x1f8e
  | 0x1f8f ->
      [ 0x1f80 + (cp - 0x1f88) ]
  | 0x1f98 | 0x1f99 | 0x1f9a | 0x1f9b | 0x1f9c | 0x1f9d | 0x1f9e
  | 0x1f9f ->
      [ 0x1f90 + (cp - 0x1f98) ]
  | 0x1fa8 | 0x1fa9 | 0x1faa | 0x1fab | 0x1fac | 0x1fad | 0x1fae
  | 0x1faf ->
      [ 0x1fa0 + (cp - 0x1fa8) ]
  | 0x1fbc -> [ 0x1fb3 ]
  | 0x1fcc -> [ 0x1fc3 ]
  | 0x1ffc -> [ 0x1ff3 ]
  (* fullwidth forms *)
  | cp when cp >= 0xff01 && cp <= 0xff5e -> [ cp - 0xfee0 ]
  | 0x3000 -> [ 0x20 ]
  (* halfwidth katakana -> fullwidth *)
  | cp when cp >= 0xff61 && cp <= 0xff9f ->
      let table =
        [
          0x3002; 0x300c; 0x300d; 0x3001; 0x30fb; 0x30f2; 0x30a1;
          0x30a3; 0x30a5; 0x30a7; 0x30a9; 0x30e3; 0x30e5; 0x30e7;
          0x30c3; 0x30fc; 0x30a2; 0x30a4; 0x30a6; 0x30a8; 0x30aa;
          0x30ab; 0x30ad; 0x30af; 0x30b1; 0x30b3; 0x30b5; 0x30b7;
          0x30b9; 0x30bb; 0x30bd; 0x30bf; 0x30c1; 0x30c4; 0x30c6;
          0x30c8; 0x30ca; 0x30cb; 0x30cc; 0x30cd; 0x30ce; 0x30cf;
          0x30d2; 0x30d5; 0x30d8; 0x30db; 0x30de; 0x30df; 0x30e0;
          0x30e1; 0x30e2; 0x30e4; 0x30e6; 0x30e8; 0x30e9; 0x30ea;
          0x30eb; 0x30ec; 0x30ed; 0x30ef; 0x30f3; 0x309b; 0x309c;
        ]
      in
      [ List.nth table (cp - 0xff61) ]
  (* ligatures and compatibility letters *)
  | 0xfb00 -> [ 0x66; 0x66 ]
  | 0xfb01 -> [ 0x66; 0x69 ]
  | 0xfb02 -> [ 0x66; 0x6c ]
  | 0xfb03 -> [ 0x66; 0x66; 0x69 ]
  | 0xfb04 -> [ 0x66; 0x66; 0x6c ]
  | 0xfb05 | 0xfb06 -> [ 0x73; 0x74 ]
  (* circled / parenthesized alphanumerics *)
  | cp when cp >= 0x2460 && cp <= 0x2473 ->
      let v = cp - 0x2460 + 1 in
      if v < 10 then [ 0x30 + v ]
      else [ 0x31; 0x30 + (v - 10) ]
  | cp when cp >= 0x24b6 && cp <= 0x24cf -> [ cp - 0x24b6 + 0x61 ]
  | cp when cp >= 0x24d0 && cp <= 0x24e9 -> [ cp - 0x24d0 + 0x61 ]
  | 0x24ea -> [ 0x30 ]
  (* superscript / subscript digits *)
  | 0x2070 -> [ 0x30 ]
  | 0x00b9 -> [ 0x31 ]
  | 0x00b2 -> [ 0x32 ]
  | 0x00b3 -> [ 0x33 ]
  | cp when cp >= 0x2074 && cp <= 0x2079 -> [ cp - 0x2074 + 0x34 ]
  | cp when cp >= 0x2080 && cp <= 0x2089 -> [ cp - 0x2080 + 0x30 ]
  (* case folding: ASCII, Latin-1, Latin Extended-A pairs,
     Greek, Cyrillic, Armenian, Georgian, Cherokee, Deseret *)
  | cp when cp >= 0x41 && cp <= 0x5a -> [ cp + 32 ]
  | cp when cp >= 0xc0 && cp <= 0xde && cp <> 0xd7 -> [ cp + 32 ]
  | cp when cp >= 0x100 && cp <= 0x12f && cp mod 2 = 0 -> [ cp + 1 ]
  | cp when cp >= 0x132 && cp <= 0x137 && cp mod 2 = 0 -> [ cp + 1 ]
  | cp when cp >= 0x139 && cp <= 0x148 && cp mod 2 = 1 -> [ cp + 1 ]
  | cp when cp >= 0x14a && cp <= 0x177 && cp mod 2 = 0 -> [ cp + 1 ]
  | cp when cp >= 0x179 && cp <= 0x17e && cp mod 2 = 1 -> [ cp + 1 ]
  | 0x0178 -> [ 0x00ff ]
  | cp when cp >= 0x391 && cp <= 0x3a1 -> [ cp + 32 ]
  | cp when cp >= 0x3a3 && cp <= 0x3ab -> [ cp + 32 ]
  | cp when cp >= 0x400 && cp <= 0x40f -> [ cp + 80 ]
  | cp when cp >= 0x410 && cp <= 0x42f -> [ cp + 32 ]
  | cp when cp >= 0x460 && cp <= 0x481 && cp mod 2 = 0 -> [ cp + 1 ]
  | cp when cp >= 0x48a && cp <= 0x4bf && cp mod 2 = 0 -> [ cp + 1 ]
  | cp when cp >= 0x4c1 && cp <= 0x4cc && cp mod 2 = 1 -> [ cp + 1 ]
  | cp when cp >= 0x4d0 && cp <= 0x52f && cp mod 2 = 0 -> [ cp + 1 ]
  | cp when cp >= 0x531 && cp <= 0x556 -> [ cp + 48 ]
  | cp when cp >= 0x10a0 && cp <= 0x10c5 -> [ cp + 0x1c60 ]
  | 0x10c7 -> [ 0x2d27 ]
  | 0x10cd -> [ 0x2d2d ]
  | cp when cp >= 0x1c90 && cp <= 0x1cba -> [ cp - 0x1c90 + 0x10d0 ]
  | cp when cp >= 0x13a0 && cp <= 0x13f5 -> [ cp - 0x13a0 + 0xab70 ]
  | cp when cp >= 0x10400 && cp <= 0x10427 -> [ cp + 40 ]
  | cp when cp >= 0x104b0 && cp <= 0x104d3 -> [ cp + 40 ]
  | cp when cp >= 0x10d0 && cp <= 0x10fa -> [ cp ]
  | _ -> [ cp ]

let url_uts46_map cps =
  url_nfc (List.concat_map url_uts46_map_cp cps)

(* IDNA2008 derived-property classification, approximated by
   block: PVALID letters/marks/numbers of the assigned scripts,
   CONTEXTJ/CONTEXTO handled separately, everything else
   (symbols, punctuation, separators, controls, private use,
   unassigned planes, noncharacters) DISALLOWED *)
let url_idna_disallowed cp =
  if cp < 0x80 then
    (* ASCII: UseSTD3ASCIIRules=false, so printable ASCII passes
       IDNA; the WHATWG forbidden-domain check runs at the host
       layer.  In a non-ASCII label, ASCII punctuation other
       than hyphen/underscore is DISALLOWED (checked by the
       caller, which knows whether the label is mixed). *)
    cp <= 0x20 || cp = 0x7f
  else if cp >= 0x80 && cp <= 0xa0 then true
  else if cp = 0x00b7 || cp = 0x0375 || cp = 0x05f3 || cp = 0x05f4
          || cp = 0x30fb || cp = 0x200c || cp = 0x200d
  then false (* CONTEXTO / CONTEXTJ, checked in context *)
  else if
    (cp >= 0xa1 && cp <= 0xbf && cp <> 0xaa && cp <> 0xb5
     && cp <> 0xba)
    || cp = 0xd7 || cp = 0xf7
    || (cp >= 0x2000 && cp <= 0x2bff)
    || (cp >= 0x2e00 && cp <= 0x2fff && not (cp >= 0x2e80 && cp <= 0x2fdf))
    || (cp >= 0x3000 && cp <= 0x303f && cp <> 0x3005 && cp <> 0x3007
        && not (cp >= 0x3021 && cp <= 0x3029)
        && not (cp >= 0x3038 && cp <= 0x303a))
    || (cp >= 0xd800 && cp <= 0xdfff)
    || (cp >= 0xe000 && cp <= 0xf8ff)
    || (cp >= 0xf900 && cp <= 0xfaff && cp > 0xfa6d && cp < 0xfa70)
    || (cp >= 0xfb00 && cp <= 0xfeff
        && not (cp >= 0xfb1d && cp <= 0xfb4f)
        && not (cp >= 0xfe00 && cp <= 0xfe0f)
        && not (cp >= 0xfe20 && cp <= 0xfe2f)
        && not (cp >= 0xfe70 && cp <= 0xfefc))
    || (cp >= 0xff01 && cp <= 0xff65)
    || (cp >= 0xffe0 && cp <= 0xffff)
    || (cp >= 0xf0000 && cp <= 0xffffd)
    || (cp >= 0x100000 && cp <= 0x10fffd)
    || cp land 0xfffe = 0xfffe
    || (cp >= 0xfdd0 && cp <= 0xfdef)
    || cp > 0x10ffff
  then true
  else false

(* bidi class approximation for RFC 5893 *)
type url_bidi_class =
  | Bidi_l
  | Bidi_r
  | Bidi_al
  | Bidi_en
  | Bidi_an
  | Bidi_es
  | Bidi_cs
  | Bidi_et
  | Bidi_on
  | Bidi_bn
  | Bidi_nsm

let url_bidi_class cp =
  if cp >= 0x30 && cp <= 0x39 then Bidi_en
  else if cp = 0x2d || cp = 0x2b then Bidi_es
  else if cp = 0x2c || cp = 0x2e || cp = 0x2f || cp = 0x3a then
    Bidi_cs
  else if cp = 0x23 || cp = 0x24 || cp = 0x25 || cp = 0x40 then
    Bidi_et
  else if cp = 0x5f then Bidi_on
  else if url_is_combining_mark cp then Bidi_nsm
  else if cp = 0x200c || cp = 0x200d then Bidi_bn
  else if cp >= 0x590 && cp <= 0x5ff then
    if cp >= 0x5d0 && cp <= 0x5ea then Bidi_r
    else if cp >= 0x5f0 && cp <= 0x5f2 then Bidi_r
    else Bidi_on
  else if
    (cp >= 0x600 && cp <= 0x6ff)
    || (cp >= 0x750 && cp <= 0x77f)
    || (cp >= 0x8a0 && cp <= 0x8ff)
    || (cp >= 0xfb50 && cp <= 0xfdff)
    || (cp >= 0xfe70 && cp <= 0xfeff)
  then
    if cp >= 0x660 && cp <= 0x669 then Bidi_an
    else if cp >= 0x6f0 && cp <= 0x6f9 then Bidi_en
    else if cp >= 0x600 && cp <= 0x605 then Bidi_bn
    else if cp = 0x6dd || cp = 0x70f then Bidi_bn
    else Bidi_al
  else if cp >= 0x700 && cp <= 0x74a then Bidi_r
  else if cp >= 0x800 && cp <= 0x83f then Bidi_r
  else if cp >= 0x840 && cp <= 0x85f then Bidi_r
  else if cp >= 0xfb1d && cp <= 0xfb4f then Bidi_r
  else Bidi_l

(* RFC 5893 bidi rules for one label (CheckBidi) *)
let url_bidi_valid cps =
  match cps with
  | [] -> false
  | first :: _ ->
      let classes = List.map url_bidi_class cps in
      let last =
        List.nth classes (List.length classes - 1)
      in
      let has cls = List.mem cls classes in
      (match url_bidi_class first with
      | Bidi_r | Bidi_al ->
          (* RTL label *)
          List.for_all
            (fun cls ->
              List.mem cls
                [
                  Bidi_r; Bidi_al; Bidi_an; Bidi_en; Bidi_es;
                  Bidi_cs; Bidi_et; Bidi_on; Bidi_bn; Bidi_nsm;
                ])
            classes
          && List.mem last
               [ Bidi_r; Bidi_al; Bidi_en; Bidi_an; Bidi_nsm ]
          && not (has Bidi_en && has Bidi_an)
      | Bidi_l ->
          (* LTR label *)
          List.for_all
            (fun cls ->
              List.mem cls
                [
                  Bidi_l; Bidi_en; Bidi_es; Bidi_cs; Bidi_on;
                  Bidi_et; Bidi_bn; Bidi_nsm;
                ])
            classes
          && List.mem last [ Bidi_l; Bidi_en; Bidi_nsm ]
      | Bidi_en ->
          (* starts with European number: treated as LTR unless
             an RTL char follows, which the rules forbid mixing *)
          not (has Bidi_r || has Bidi_al || has Bidi_an)
          && List.mem last [ Bidi_l; Bidi_en; Bidi_nsm ]
      | _ -> false)

let url_is_virama cp =
  List.mem cp
    [
      0x094d; 0x09cd; 0x0a4d; 0x0acd; 0x0b4d; 0x0bcd; 0x0c4d;
      0x0ccd; 0x0d4d; 0x0dca; 0x0e48; 0x0eb9; 0x1039; 0x103a;
      0x10a3f; 0x11002; 0x110b9; 0x11133; 0x111c0; 0x11241;
      0x11722; 0x11932; 0x11a47; 0x11c3f; 0x16af5; 0x1b45;
      0x1baa; 0xa98b; 0xa9c0; 0xeb48; 0xeb49;
    ]

(* Arabic-script joining type approximation: dual-joining
   letters for the CONTEXTJ ZWNJ rule *)
let url_joining_dual cp =
  (cp >= 0x626 && cp <= 0x64a)
  || (cp >= 0x66e && cp <= 0x6d3)
  || (cp >= 0x6fa && cp <= 0x6fc)
  || cp = 0x6ff
  || (cp >= 0x750 && cp <= 0x77f)
  || (cp >= 0x8a0 && cp <= 0x8ff)
  || (cp >= 0xfb50 && cp <= 0xfdff)
  || (cp >= 0xfe70 && cp <= 0xfefc)

(* CONTEXTJ (RFC 5892 Appendix A): ZWJ needs a preceding
   virama; ZWNJ needs a preceding virama or a joining context
   (joining letter before, skipping transparent marks, and a
   joining letter after) *)
let url_joiners_valid cps =
  let arr = Array.of_list cps in
  let n = Array.length arr in
  let rec transparent_before i =
    if i < 0 then None
    else if url_is_combining_mark arr.(i) then
      transparent_before (i - 1)
    else Some arr.(i)
  in
  let rec transparent_after i =
    if i >= n then None
    else if url_is_combining_mark arr.(i) then
      transparent_after (i + 1)
    else Some arr.(i)
  in
  let rec go i =
    if i >= n then true
    else if arr.(i) = 0x200d then
      i > 0 && url_is_virama arr.(i - 1) && go (i + 1)
    else if arr.(i) = 0x200c then
      (i > 0 && url_is_virama arr.(i - 1)
      || (match
            (transparent_before (i - 1), transparent_after (i + 1))
          with
         | Some before, Some after ->
             url_joining_dual before && url_joining_dual after
         | _ -> false))
      && go (i + 1)
    else go (i + 1)
  in
  go 0

(* CONTEXTO rules (RFC 5892 Appendix A) *)
let url_contexto_valid cps =
  let arr = Array.of_list cps in
  let n = Array.length arr in
  let has_arabic_indic =
    List.exists (fun cp -> cp >= 0x660 && cp <= 0x669) cps
  in
  let has_extended_arabic_indic =
    List.exists (fun cp -> cp >= 0x6f0 && cp <= 0x6f9) cps
  in
  if has_arabic_indic && has_extended_arabic_indic then false
  else
    let rec go i =
      if i >= n then true
      else
        let ok =
          match arr.(i) with
          | 0x00b7 ->
              (* middle dot between l (Catalan) *)
              i > 0 && i + 1 < n && arr.(i - 1) = 0x6c
              && arr.(i + 1) = 0x6c
          | 0x0375 ->
              i + 1 < n && arr.(i + 1) >= 0x370
              && arr.(i + 1) <= 0x3ff
          | 0x05f3 | 0x05f4 ->
              i > 0 && arr.(i - 1) >= 0x590 && arr.(i - 1) <= 0x5ff
          | 0x30fb ->
              (* katakana middle dot needs Japanese context *)
              List.exists
                (fun cp ->
                  (cp >= 0x3040 && cp <= 0x30ff)
                  || (cp >= 0x4e00 && cp <= 0x9fff)
                  || (cp >= 0x3400 && cp <= 0x4dbf))
                cps
          | 0x0660 | 0x0661 | 0x0662 | 0x0663 | 0x0664 | 0x0665
          | 0x0666 | 0x0667 | 0x0668 | 0x0669
          | 0x06f0 | 0x06f1 | 0x06f2 | 0x06f3 | 0x06f4 | 0x06f5
          | 0x06f6 | 0x06f7 | 0x06f8 | 0x06f9 ->
              true
          | _ -> true
        in
        ok && go (i + 1)
    in
    go 0

(* one mapped+NFC label -> ASCII label, or Error *)
let url_uts46_label_to_ascii cps =
  if cps = [] then Error ()
  else if
    List.exists url_idna_disallowed cps
    || (List.exists (fun cp -> cp >= 0x80) cps
       && List.exists
            (fun cp ->
              cp < 0x80
              && not
                   ((cp >= 0x61 && cp <= 0x7a)
                   || (cp >= 0x30 && cp <= 0x39)
                   || cp = 0x2d || cp = 0x5f))
            cps)
  then Error ()
  else if url_is_combining_mark (List.hd cps) then Error ()
  else if not (url_joiners_valid cps) then Error ()
  else if not (url_contexto_valid cps) then Error ()
  else if not (url_bidi_valid cps) then Error ()
  else if List.for_all (fun cp -> cp < 0x80) cps then
    let label = url_encode_utf8 cps in
    if String.length label > 63 then Error () else Ok label
  else
    let label = "xn--" ^ url_punycode_encode (url_encode_utf8 cps) in
    if String.length label > 63 then Error () else Ok label

(* validate an xn-- label: decode, require non-ASCII content,
   mapped/NFC stability, full label rules, exact round-trip *)
let url_validate_puny_label label =
  let lowered = String.lowercase_ascii label in
  let body = String.sub lowered 4 (String.length lowered - 4) in
  match url_punycode_decode body with
  | None -> Error ()
  | Some cps ->
      if List.for_all (fun cp -> cp < 0x80) cps then Error ()
      else if url_uts46_map cps <> cps then Error ()
      else
        match url_uts46_label_to_ascii cps with
        | Ok roundtrip when roundtrip = lowered -> Ok lowered
        | _ -> Error ()

(* WHATWG domainToASCII over a percent-decoded domain string *)
let url_domain_to_ascii domain =
  match url_decode_utf8_strict domain with
  | None -> Error ()
  | Some cps ->
      (* label separators: . and the ideographic/fullwidth dots *)
      let is_separator cp =
        cp = 0x2e || cp = 0x3002 || cp = 0xff0e || cp = 0xff61
      in
      let rec split acc current = function
        | [] -> List.rev (List.rev current :: acc)
        | cp :: rest ->
            if is_separator cp then
              split (List.rev current :: acc) [] rest
            else split acc (cp :: current) rest
      in
      let labels = split [] [] cps in
      let labels, trailing_root =
        match List.rev labels with
        | [] :: rest when List.length labels > 1 ->
            (List.rev rest, true)
        | _ -> (labels, false)
      in
      if List.exists (fun label -> label = []) labels then
        Error ()
      else
        let rec go acc = function
          | [] -> Ok (List.rev acc)
          | label :: rest ->
              let mapped = url_uts46_map label in
              let ascii_text = url_encode_utf8 mapped in
              let result =
                if
                  String.length ascii_text >= 4
                  && String.lowercase_ascii
                       (String.sub ascii_text 0 4)
                     = "xn--"
                then url_validate_puny_label ascii_text
                else url_uts46_label_to_ascii mapped
              in
              (match result with
              | Ok ascii -> go (ascii :: acc) rest
              | Error () -> Error ())
        in
        (match go [] labels with
        | Error () -> Error ()
        | Ok ascii_labels ->
            let joined = String.concat "." ascii_labels in
            let joined =
              if trailing_root then joined ^ "." else joined
            in
            if
              String.length joined
              > if trailing_root then 254 else 253
            then Error ()
            else Ok joined)


(* WHATWG IPv4 parser: 1-4 parts, decimal/octal(0)/hex(0x),
   last part spans the remaining bytes *)
let url_parse_ipv4_number text =
  if text = "" then None
  else
    let radix, digits =
      if
        String.length text >= 2
        && String.sub text 0 2 = "0x"
        || String.length text >= 2 && String.sub text 0 2 = "0X"
      then (16, String.sub text 2 (String.length text - 2))
      else if String.length text >= 2 && text.[0] = '0' then
        (8, String.sub text 1 (String.length text - 1))
      else (10, text)
    in
    if digits = "" then Some 0L
    else
      let digit_value c =
        if c >= '0' && c <= '9' then Char.code c - Char.code '0'
        else if c >= 'a' && c <= 'f' then Char.code c - Char.code 'a' + 10
        else if c >= 'A' && c <= 'F' then Char.code c - Char.code 'A' + 10
        else -1
      in
      let rec go i acc =
        if i = String.length digits then Some acc
        else
          let d = digit_value digits.[i] in
          if d < 0 || d >= radix then None
          else
            go (i + 1)
              (Int64.add (Int64.mul acc (Int64.of_int radix))
                 (Int64.of_int d))
      in
      go 0 0L

let url_parse_ipv4 host =
  let parts = String.split_on_char '.' host in
  let parts =
    match List.rev parts with
    | "" :: rest when List.length parts > 1 -> List.rev rest
    | _ -> parts
  in
  if List.length parts > 4 || parts = [] then None
  else
    let numbers = List.map url_parse_ipv4_number parts in
    if List.exists (fun n -> n = None) numbers then None
    else
      let numbers = List.map Option.get numbers in
      let count = List.length numbers in
      let rec check_prefix i = function
        | [] -> true
        | [ last ] ->
            Int64.compare last
              (Int64.shift_left 1L (8 * (5 - count)))
            < 0
            && i = count - 1
        | value :: rest ->
            Int64.compare value 256L < 0 && check_prefix (i + 1) rest
      in
      if not (check_prefix 0 numbers) then None
      else
        let address =
          List.fold_left
            (fun acc (i, value) ->
              if i = count - 1 then Int64.add acc value
              else
                Int64.add acc
                  (Int64.shift_left value (8 * (3 - i))))
            0L
            (List.mapi (fun i v -> (i, v)) numbers)
        in
        Some
          (Printf.sprintf "%Ld.%Ld.%Ld.%Ld"
             (Int64.shift_right_logical address 24)
             (Int64.logand (Int64.shift_right_logical address 16) 0xffL)
             (Int64.logand (Int64.shift_right_logical address 8) 0xffL)
             (Int64.logand address 0xffL))

let url_ends_in_number host =
  let parts = String.split_on_char '.' host in
  let parts =
    match List.rev parts with
    | "" :: rest when List.length parts > 1 -> List.rev rest
    | _ -> parts
  in
  match List.rev parts with
  | [] -> false
  | last :: _ ->
      last <> ""
      && (String.for_all (fun c -> c >= '0' && c <= '9') last
         || url_parse_ipv4_number last <> None
            && String.length last >= 2
            && (String.sub last 0 2 = "0x"
               || String.sub last 0 2 = "0X"))

(* WHATWG IPv6 parser + canonical serializer (longest zero run
   of length >= 2 compressed, lowercase hex) *)
let url_parse_ipv6 host =
  let n = String.length host in
  let pieces = Array.make 8 0 in
  let piece_index = ref 0 in
  let compress = ref None in
  let pos = ref 0 in
  let fail = ref false in
  let is_hex c =
    (c >= '0' && c <= '9')
    || (c >= 'a' && c <= 'f')
    || (c >= 'A' && c <= 'F')
  in
  let hex_value c =
    if c <= '9' then Char.code c - Char.code '0'
    else Char.code (Char.lowercase_ascii c) - Char.code 'a' + 10
  in
  if !pos < n && host.[!pos] = ':' then begin
    if !pos + 1 >= n || host.[!pos + 1] <> ':' then fail := true
    else begin
      pos := !pos + 2;
      incr piece_index;
      compress := Some !piece_index
    end
  end;
  while (not !fail) && !pos < n do
    if !piece_index = 8 then fail := true
    else begin
      let start = !pos in
      let value = ref 0 and digits = ref 0 in
      while !pos < n && is_hex host.[!pos] && !digits < 4 do
        value := (!value * 16) + hex_value host.[!pos];
        incr pos;
        incr digits
      done;
      if !pos < n && host.[!pos] = '.' then begin
        (* trailing IPv4 tail *)
        if !digits = 0 then fail := true
        else begin
          pos := start;
          if !piece_index > 6 then fail := true
          else
            let tail = String.sub host !pos (n - !pos) in
            match url_parse_ipv4 tail with
            | None -> fail := true
            | Some ipv4 -> (
                match
                  List.map int_of_string_opt
                    (String.split_on_char '.' ipv4)
                with
                | [ Some a; Some b; Some c; Some d ] ->
                    pieces.(!piece_index) <- (a * 256) + b;
                    pieces.(!piece_index + 1) <- (c * 256) + d;
                    piece_index := !piece_index + 2;
                    pos := n
                | _ -> fail := true)
        end
      end
      else if !pos < n && host.[!pos] = ':' then begin
        incr pos;
        if !pos < n && host.[!pos] = ':' then begin
          (* "::" compression marker *)
          incr pos;
          if !compress <> None then fail := true
          else begin
            pieces.(!piece_index) <- !value;
            incr piece_index;
            compress := Some !piece_index
          end
        end
        else if !pos >= n then fail := true
        else begin
          pieces.(!piece_index) <- !value;
          incr piece_index
        end
      end
      else if !pos < n then fail := true
      else begin
        pieces.(!piece_index) <- !value;
        incr piece_index
      end
    end
  done;
  if !fail then None
  else
    match !compress with
    | None -> if !piece_index <> 8 then None else Some pieces
    | Some compress_index ->
        if !piece_index = 8 then None
        else begin
          let swaps = 8 - !piece_index in
          let result = Array.make 8 0 in
          for i = 0 to compress_index - 1 do
            result.(i) <- pieces.(i)
          done;
          for i = compress_index to !piece_index - 1 do
            result.(i + swaps) <- pieces.(i)
          done;
          Some result
        end

let url_serialize_ipv6 pieces =
  (* longest run of >= 2 zero pieces, first wins *)
  let best_start = ref (-1) and best_len = ref 0 in
  let i = ref 0 in
  while !i < 8 do
    if pieces.(!i) = 0 then begin
      let start = !i in
      while !i < 8 && pieces.(!i) = 0 do
        incr i
      done;
      if !i - start > !best_len then begin
        best_start := start;
        best_len := !i - start
      end
    end
    else incr i
  done;
  let buf = Buffer.create 40 in
  let i = ref 0 in
  let ignore0 = ref false in
  while !i < 8 do
    if !best_len >= 2 && !i = !best_start then begin
      if !i = 0 then Buffer.add_string buf "::"
      else Buffer.add_char buf ':';
      i := !i + !best_len;
      if !i >= 8 then Buffer.add_char buf ':';
      ignore0 := true
    end
    else begin
      Buffer.add_string buf (Printf.sprintf "%x" pieces.(!i));
      incr i;
      if !i < 8 then Buffer.add_char buf ':'
    end
  done;
  ignore ignore0;
  Buffer.contents buf

let url_parse_host host =
  (* returns (serialized host, is_ipv6); WHATWG host parser:
     percent-decode, forbidden domain code points, IPv4 when the
     last label ends in a number, else domainToASCII (UTS46) *)
  let decoded = url_percent_decode host in
  if
    String.exists
      (fun c ->
        c <= ' ' || c = '\x7f'
        || String.contains "#%/:<>?@[\\]^|" c)
      decoded
  then Error ()
  else if url_ends_in_number decoded then
    match url_parse_ipv4 decoded with
    | Some ipv4 -> Ok (ipv4, false)
    | None -> Error ()
  else
    match url_domain_to_ascii decoded with
    | Ok domain -> Ok (domain, false)
    | Error () -> Error ()

let parse_ipv4 host = url_parse_ipv4 host

let is_ipv6_text host = url_parse_ipv6 host <> None

(* WHATWG opaque host parser (non-special scheme authority):
   forbidden host code points fail, the rest is percent-encoded
   with the C0 control set; no IDNA, no IPv4, case preserved *)
let url_parse_opaque_host host =
  if
    String.exists
      (fun c ->
        c <= ' ' || c = '\x7f'
        || String.contains "#/:<>?@[\\]^|" c)
      host
  then Error ()
  else Ok (url_percent_encode "" host)

let url_is_drive_letter text =
  String.length text = 2
  && ((text.[0] >= 'a' && text.[0] <= 'z')
     || (text.[0] >= 'A' && text.[0] <= 'Z'))
  && (text.[1] = ':' || text.[1] = '|')

let url_normalize_drive_letter text =
  if url_is_drive_letter text then
    String.make 1 text.[0] ^ ":"
  else text

(* split a URL tail into (path, query, fragment) with WHATWG
   percent-encode sets *)
let url_split_tail special tail =
  let fragment, before_fragment =
    match String.index_opt tail '#' with
    | None -> (None, tail)
    | Some i ->
        ( Some
            (url_encode_fragment
               (String.sub tail (i + 1)
                  (String.length tail - i - 1))),
          String.sub tail 0 i )
  in
  let raw_path, query =
    match String.index_opt before_fragment '?' with
    | None -> (before_fragment, None)
    | Some i ->
        ( String.sub before_fragment 0 i,
          Some
            (url_encode_query special
               (String.sub before_fragment (i + 1)
                  (String.length before_fragment - i - 1))) )
  in
  (raw_path, query, fragment)

(* dot-segment normalization for a slash path; [force_root]
   gives special-scheme URLs their "/" empty path, non-special
   authority URLs keep an empty path empty *)
let url_normalize_path force_root raw_path =
  if raw_path = "" then if force_root then "/" else ""
  else
    let segments = String.split_on_char '/' raw_path in
    let is_dot = function
      | "." | "%2e" | "%2E" -> true
      | _ -> false
    in
    let is_dotdot = function
      | ".." | ".%2e" | ".%2E" | "%2e." | "%2E." | "%2e%2e"
      | "%2E%2E" | "%2e%2E" | "%2E%2e" ->
          true
      | _ -> false
    in
    let out = ref [] in
    let trailing_slash = ref false in
    List.iter
      (fun segment ->
        if is_dotdot segment then begin
          (match !out with
          | _ :: rest ->
              (* a drive letter segment is never popped *)
              if
                List.length !out = 2
                && url_is_drive_letter (List.nth !out 1)
              then ()
              else out := rest
          | [] -> ());
          trailing_slash := true
        end
        else if is_dot segment then trailing_slash := true
        else begin
          out := segment :: !out;
          trailing_slash := segment = ""
        end)
      segments;
    let segments = List.rev !out in
    let segments =
      match segments with
      | "" :: drive :: rest when url_is_drive_letter drive ->
          "" :: url_normalize_drive_letter drive :: rest
      | _ -> segments
    in
    let joined =
      String.concat "/" (List.map url_encode_path segments)
    in
    let joined =
      if joined = "" || joined.[0] <> '/' then "/" ^ joined
      else joined
    in
    if
      !trailing_slash
      && joined.[String.length joined - 1] <> '/'
    then joined ^ "/"
    else joined

let parse_endpoint_url value =
  (* WHATWG preprocessing: trim leading/trailing C0/space, remove
     all tab/LF/CR *)
  let trimmed =
    let n = String.length value in
    let start = ref 0 and stop = ref n in
    while !start < n && value.[!start] <= ' ' do
      incr start
    done;
    while !stop > !start && value.[!stop - 1] <= ' ' do
      decr stop
    done;
    String.sub value !start (!stop - !start)
  in
  let value =
    String.concat ""
      (List.filter_map
         (fun c ->
           if c = '\t' || c = '\n' || c = '\r' then None
           else Some (String.make 1 c))
         (List.init (String.length trimmed) (String.get trimmed)))
  in
  let n = String.length value in
  if n = 0 then Error ()
  else
    match String.index_opt value ':' with
    | None -> Error ()
    | Some colon -> (
        let scheme_raw = String.sub value 0 colon in
        let scheme_ok =
          scheme_raw <> ""
          && ((scheme_raw.[0] >= 'a' && scheme_raw.[0] <= 'z')
             || (scheme_raw.[0] >= 'A' && scheme_raw.[0] <= 'Z'))
          && String.for_all
               (fun c ->
                 (c >= 'a' && c <= 'z')
                 || (c >= 'A' && c <= 'Z')
                 || (c >= '0' && c <= '9')
                 || c = '+' || c = '-' || c = '.')
               scheme_raw
        in
        if not scheme_ok then Error ()
        else
          let scheme = String.lowercase_ascii scheme_raw in
          let special = url_is_special_scheme scheme in
          let rest = String.sub value (colon + 1) (n - colon - 1) in
          (* special schemes: backslash counts as slash; missing
             slashes are tolerated by the WHATWG parser *)
          let rest =
            if special then
              String.map (fun c -> if c = '\\' then '/' else c) rest
            else rest
          in
          let after =
            if String.length rest >= 2 && String.sub rest 0 2 = "//"
            then Some (String.sub rest 2 (String.length rest - 2))
            else if special then
              (* https:example.com -> https://example.com/ *)
              let stripped =
                let rec drop i =
                  if i < String.length rest && rest.[i] = '/' then
                    drop (i + 1)
                  else String.sub rest i (String.length rest - i)
                in
                drop 0
              in
              Some stripped
            else None
          in
          (* file drive letter without authority:
             file:C:/path, file:/C|/path *)
          let file_drive_path =
            if scheme <> "file" then None
            else if
              String.length rest >= 2
              && url_is_drive_letter (String.sub rest 0 2)
              && (String.length rest = 2
                 || rest.[2] = '/' || rest.[2] = '?'
                 || rest.[2] = '#')
            then Some ("/" ^ rest)
            else if
              String.length rest >= 3 && rest.[0] = '/'
              && url_is_drive_letter (String.sub rest 1 2)
            then Some rest
            else None
          in
          match (file_drive_path, after) with
          | Some drive_path, _ ->
              let raw_path, query, fragment =
                url_split_tail true drive_path
              in
              Ok
                {
                  scheme;
                  host = "";
                  is_ipv6 = false;
                  has_authority = true;
                  port = None;
                  username = "";
                  password = None;
                  path = url_normalize_path true raw_path;
                  query;
                  fragment;
                }
          | None, None ->
              (* non-special scheme without //: opaque path
                 (mailto:user@example.com, data:text/plain,hi)
                 or path-absolute (custom:/path); no authority,
                 no host, cannot-be-a-base for opaque paths *)
              let raw_path, query, fragment =
                url_split_tail false rest
              in
              let path =
                if raw_path <> "" && raw_path.[0] = '/' then
                  url_normalize_path false raw_path
                else
                  (* opaque path percent-encode set *)
                  url_percent_encode " \"<>`" raw_path
              in
              Ok
                {
                  scheme;
                  host = "";
                  is_ipv6 = false;
                  has_authority = false;
                  port = None;
                  username = "";
                  password = None;
                  path;
                  query;
                  fragment;
                }
          | None, Some after ->
              let authority_end =
                let rec find i =
                  if i >= String.length after then String.length after
                  else
                    match after.[i] with
                    | '/' | '?' | '#' -> i
                    | _ -> find (i + 1)
                in
                find 0
              in
              let authority = String.sub after 0 authority_end in
              let tail =
                String.sub after authority_end
                  (String.length after - authority_end)
              in
              let userinfo, host_port =
                match String.rindex_opt authority '@' with
                | None -> (None, authority)
                | Some at ->
                    ( Some (String.sub authority 0 at),
                      String.sub authority (at + 1)
                        (String.length authority - at - 1) )
              in
              let username, password =
                match userinfo with
                | None -> ("", None)
                | Some ui -> (
                    match String.index_opt ui ':' with
                    | None -> (url_encode_userinfo ui, None)
                    | Some i ->
                        ( url_encode_userinfo (String.sub ui 0 i),
                          Some
                            (url_encode_userinfo
                               (String.sub ui (i + 1)
                                  (String.length ui - i - 1))) ))
              in
              let parse_port port_text =
                if port_text = "" then Ok None
                else if
                  String.for_all
                    (fun c -> c >= '0' && c <= '9')
                    port_text
                then
                  match int_of_string_opt port_text with
                  | Some port when port <= 65535 -> Ok (Some port)
                  | _ -> Error ()
                else Error ()
              in
              let host_port_result =
                if host_port <> "" && host_port.[0] = '[' then
                  match String.index_opt host_port ']' with
                  | None -> Error ()
                  | Some close -> (
                      let host = String.sub host_port 1 (close - 1) in
                      let rest =
                        String.sub host_port (close + 1)
                          (String.length host_port - close - 1)
                      in
                      match url_parse_ipv6 host with
                      | None -> Error ()
                      | Some pieces -> (
                          let serialized = url_serialize_ipv6 pieces in
                          if rest = "" then Ok (serialized, true, None)
                          else if rest.[0] = ':' then
                            match
                              parse_port
                                (String.sub rest 1
                                   (String.length rest - 1))
                            with
                            | Ok port -> Ok (serialized, true, port)
                            | Error () -> Error ()
                          else Error ()))
                else
                  let host, port_text =
                    match String.rindex_opt host_port ':' with
                    | None -> (host_port, None)
                    | Some i ->
                        ( String.sub host_port 0 i,
                          Some
                            (String.sub host_port (i + 1)
                               (String.length host_port - i - 1)) )
                  in
                  if scheme = "file" && url_is_drive_letter host_port
                  then
                    (* file://C:/path -> file:///C:/path; the
                       drive letter is re-attached to the path
                       below via the host slot marker *)
                    Ok ("\x00drive:" ^ host_port, false, None)
                  else if host = "" && special && scheme <> "file"
                  then Error ()
                  else if scheme = "file" && port_text <> None
                          && port_text <> Some ""
                  then Error ()
                  else
                    let host_result =
                      if host = "" then Ok ("", false)
                      else if not special then
                        match url_parse_opaque_host host with
                        | Ok opaque -> Ok (opaque, false)
                        | Error () -> Error ()
                      else url_parse_host host
                    in
                    match
                      ( host_result,
                        match port_text with
                        | None -> Ok None
                        | Some text -> parse_port text )
                    with
                    | Ok (serialized, is_ipv6), Ok port ->
                        let serialized =
                          if
                            scheme = "file"
                            && String.lowercase_ascii serialized
                               = "localhost"
                          then ""
                          else serialized
                        in
                        Ok (serialized, is_ipv6, port)
                    | _ -> Error ()
              in
              match host_port_result with
              | Error () -> Error ()
              | Ok (host, is_ipv6, port) ->
                  let host, tail =
                    if
                      String.length host >= 7
                      && String.sub host 0 7 = "\x00drive:"
                    then
                      ( "",
                        "/"
                        ^ String.sub host 7
                            (String.length host - 7)
                        ^ tail )
                    else (host, tail)
                  in
                  let username, password =
                    if scheme = "file" && userinfo <> None then
                      ("\x00invalid", None)
                    else (username, password)
                  in
                  if username = "\x00invalid" then Error ()
                  else
                  let port =
                    match (port, endpoint_default_port scheme) with
                    | Some p, Some d when p = d -> None
                    | p, _ -> p
                  in
                  let fragment, before_fragment =
                    match String.index_opt tail '#' with
                    | None -> (None, tail)
                    | Some i ->
                        ( Some
                            (url_encode_fragment
                               (String.sub tail (i + 1)
                                  (String.length tail - i - 1))),
                          String.sub tail 0 i )
                  in
                  let raw_path, query =
                    match String.index_opt before_fragment '?' with
                    | None -> (before_fragment, None)
                    | Some i ->
                        ( String.sub before_fragment 0 i,
                          Some
                            (url_encode_query special
                               (String.sub before_fragment (i + 1)
                                  (String.length before_fragment
                                  - i - 1))) )
                  in
                  let path =
                    url_normalize_path special raw_path
                  in
                  Ok
                    {
                      scheme;
                      host;
                      is_ipv6;
                      has_authority = true;
                      port;
                      username;
                      password;
                      path;
                      query;
                      fragment;
                    })


let endpoint_url_to_string url =
  if not url.has_authority then
    url.scheme ^ ":" ^ url.path
    ^ (match url.query with None -> "" | Some q -> "?" ^ q)
    ^ match url.fragment with None -> "" | Some f -> "#" ^ f
  else
  let authority =
    (if url.username = "" && url.password = None then ""
     else
       url.username
       ^ (match url.password with
         | None -> ""
         | Some password -> ":" ^ password)
       ^ "@")
    ^ (if url.is_ipv6 then "[" ^ url.host ^ "]" else url.host)
    ^ match url.port with None -> "" | Some port -> ":" ^ string_of_int port
  in
  url.scheme ^ "://" ^ authority ^ url.path
  ^ (match url.query with None -> "" | Some q -> "?" ^ q)
  ^ match url.fragment with None -> "" | Some f -> "#" ^ f

(* url::Url::origin serialization: tuple origin for special
   schemes with a host, opaque origin ("null") otherwise *)
let endpoint_origin url =
  if
    (not url.has_authority) || url.scheme = "file"
    || not (url_is_special_scheme url.scheme)
  then "null"
  else
  url.scheme ^ "://"
  ^ (if url.is_ipv6 then "[" ^ url.host ^ "]" else url.host)
  ^ match url.port with None -> "" | Some port -> ":" ^ string_of_int port

let endpoint_is_loopback url =
  if url.is_ipv6 then
    url.host = "::1" || url.host = "0:0:0:0:0:0:0:1"
  else
    String.lowercase_ascii url.host = "localhost"
    ||
    match parse_ipv4 url.host with
    | Some ipv4 -> String.sub ipv4 0 4 = "127."
    | None -> false

(* validate_endpoint_url (http-client/src/lib.rs), wording verbatim;
   errors never include the URL. *)
let validate_endpoint_url value field =
  match parse_endpoint_url value with
  | Error () -> Error (Printf.sprintf "invalid %s URL" field)
  | Ok url ->
      if
        url.host = "" || url.username <> "" || url.password <> None
        || url.fragment <> None
        || not
             (url.scheme = "https"
             || (url.scheme = "http" && endpoint_is_loopback url))
      then
        Error
          (Printf.sprintf
             "%s must use HTTPS (or loopback HTTP), without userinfo or \
              a fragment"
             field)
      else Ok url

let validate_https_endpoint_url value field =
  match validate_endpoint_url value field with
  | Ok url when url.scheme = "https" -> Ok url
  | _ ->
      Error
        (Printf.sprintf
           "%s URLs must use HTTPS without userinfo or fragments" field)

(* ---------- validation (wording verbatim) ---------- *)

let validate_credential_export (c : credential_export_config) field =
  if String.trim c.command = "" then
    Error (Printf.sprintf "provider %s.command must not be empty" field)
  else
    let bare = not (String.contains c.command '/') in
    let absolute =
      String.length c.command > 0 && c.command.[0] = '/'
    in
    if (not absolute) && not bare then
      Error
        (Printf.sprintf
           "provider %s.command must be an absolute path or a bare \
            executable name"
           field)
    else Ok ()

let validate_gcp_credential_file p =
  match p.credential_file with
  | Some path when not (String.length path > 0 && path.[0] = '/') ->
      Error "provider credential_file must be an absolute path"
  | _ -> Ok ()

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
    "chatgpt-account-id";
  ]

let reserved_gateway_oauth_header_prefixes =
  [ "x-codex-"; "x-openai-"; "sec-websocket-" ]

(* gateway_oauth.rs delivery/header rules *)
let is_token value =
  value <> ""
  && String.for_all
       (fun c ->
         (c >= 'a' && c <= 'z')
         || (c >= 'A' && c <= 'Z')
         || (c >= '0' && c <= '9')
         || String.contains "!#$%&'*+-.^_`|~" c)
       value

(* http::header::HeaderName: token, stored lowercase *)
let custom_header name =
  if not (is_token name) then
    Error "needs a valid HTTP header name, such as X-Gateway-Auth"
  else
    let lower = String.lowercase_ascii name in
    if
      List.mem lower reserved_gateway_oauth_headers
      || List.exists
           (fun prefix ->
             String.length lower >= String.length prefix
             && String.sub lower 0 (String.length prefix) = prefix)
           reserved_gateway_oauth_header_prefixes
    then
      Error
        "uses a reserved header. Choose a custom header accepted by \
         your gateway"
    else Ok lower

let gateway_delivery_of = function
  | Oauth settings -> settings.delivery
  | Export { delivery; _ } -> delivery

let gateway_openai_delivery_of = function
  | Oauth settings -> settings.openai_delivery
  | Export { openai_delivery; _ } -> openai_delivery

let gateway_uses_credential_export = function
  | Export _ -> true
  | Oauth _ -> false

let gateway_rejects_redirects config =
  gateway_uses_credential_export config
  || gateway_openai_delivery_of config <> None

let delivery_is_authorization_bearer = function
  | Header { name; scheme } ->
      String.lowercase_ascii name = "authorization"
      && String.lowercase_ascii scheme = "bearer"
  | Cookie _ -> false

let gateway_requires_gateway_origin config =
  delivery_is_authorization_bearer (gateway_delivery_of config)
  || gateway_uses_credential_export config

let openai_delivery_header_name (Openai_header { name }) = custom_header name

let delivery_secondary_header = function
  | Header { name; scheme } -> (
      match custom_header name with
      | Error e -> Error e
      | Ok header ->
          if is_token scheme then Ok header
          else
            Error "needs an HTTP authentication scheme such as Bearer")
  | Cookie { name } ->
      if is_token name then Ok "cookie"
      else Error "needs a valid cookie name, such as gateway_session"

(* GatewayOAuthDelivery::header -- encodes only the gateway
   credential; caller owns destination and other headers. *)
let gateway_delivery_header delivery token =
  if token = "" then Error "gateway access token is empty"
  else
    let name_value =
      match delivery with
      | Header { name; scheme } ->
          if is_token name then
            Ok (String.lowercase_ascii name, scheme ^ " " ^ token)
          else Error "invalid gateway header"
      | Cookie { name } -> Ok ("cookie", name ^ "=" ^ token)
    in
    match name_value with
    | Error e -> Error e
    | Ok (name, value) ->
        (* http::header::HeaderValue acceptance *)
        if
          String.for_all
            (fun c ->
              let code = Char.code c in
              c = '\t' || (code >= 32 && code <= 126) || code >= 128)
            value
        then Ok (name, value)
        else Error "invalid gateway OAuth token header"

(* GatewayOAuthConfig::validate (gateway_oauth.rs), order and
   wording verbatim. *)
let validate_gateway_oauth p config =
  if p.aws <> None || is_amazon_bedrock p then
    Error "provider gateway_oauth cannot be combined with AWS authentication"
  else
    match p.base_url with
    | None -> Error "gateway_oauth requires base_url"
    | Some base_url -> (
        match validate_endpoint_url base_url "base_url" with
        | Error e -> Error e
        | Ok gateway -> (
            let* () =
              match config with
              | Export { credential_export; _ } ->
                  validate_credential_export credential_export
                    "gateway_oauth.credential_export"
              | Oauth settings ->
                  let* _ =
                    validate_endpoint_url settings.authorization_url
                      "gateway_oauth.authorization_url"
                  in
                  let* () =
                    match settings.device_authorization_url with
                    | None -> Ok ()
                    | Some url ->
                        Result.map ignore
                          (validate_endpoint_url url
                             "gateway_oauth.device_authorization_url")
                  in
                  let* _ =
                    validate_endpoint_url settings.token_url
                      "gateway_oauth.token_url"
                  in
                  if
                    String.trim settings.client_id = ""
                    || settings.redirect_port = Some 0
                  then
                    Error
                      "gateway_oauth requires a nonempty client_id and \
                       a nonzero redirect_port"
                  else Ok ()
            in
            let* () =
              if gateway_requires_gateway_origin config then
                let rec check = function
                  | [] -> Ok ()
                  | (_field, None) :: rest -> check rest
                  | (field, Some target) :: rest -> (
                      match validate_endpoint_url target field with
                      | Error e -> Error e
                      | Ok url ->
                          if endpoint_origin url <> endpoint_origin gateway
                          then
                            Error
                              (Printf.sprintf
                                 "Codex would send gateway credentials \
                                  to another origin. Set %s to a URL \
                                  with the same scheme, host, and port \
                                  as base_url, or remove %s."
                                 field field)
                          else check rest)
                in
                check
                  [
                    ("model_catalog_url", p.model_catalog_url);
                    ("usage_url", p.usage_url);
                  ]
              else Ok ()
            in
            let* openai_header =
              match gateway_openai_delivery_of config with
              | None -> Ok None
              | Some delivery -> (
                  match openai_delivery_header_name delivery with
                  | Ok name -> Ok (Some name)
                  | Error reason ->
                      Error
                        (Printf.sprintf
                           "gateway_oauth.openai_delivery %s" reason))
            in
            let delivery = gateway_delivery_of config in
            if
              openai_header <> None
              && not
                   (p.requires_openai_auth
                   && delivery_is_authorization_bearer delivery)
            then
              Error
                "gateway_oauth.openai_delivery requires \
                 requires_openai_auth = true and gateway delivery in \
                 Authorization."
            else
              let* gateway_header =
                if delivery_is_authorization_bearer delivery then
                  if is_gcp p then
                    Error
                      "Google Cloud uses the Authorization header for \
                       its own token. Remove gateway_oauth to use the \
                       built-in Google Cloud provider"
                  else if
                    openai_header = None
                    && (p.requires_openai_auth || p.env_key <> None
                       || p.experimental_bearer_token <> None
                       || has_command_auth p)
                  then
                    Error
                      "Header conflict. Codex is configured to send \
                       both the model provider credential and the \
                       gateway token in the Authorization header. Set \
                       gateway_oauth.delivery to a different header \
                       or cookie that your gateway accepts for its \
                       token."
                  else Ok "authorization"
                else
                  match delivery_secondary_header delivery with
                  | Ok header -> Ok header
                  | Error reason ->
                      Error
                        (Printf.sprintf "gateway_oauth.delivery %s"
                           reason)
              in
              let header_names =
                (match p.http_headers with
                | None -> []
                | Some headers -> List.map fst headers)
                @ match p.env_http_headers with
                  | None -> []
                  | Some headers -> List.map fst headers
              in
              match
                List.find_opt
                  (fun name ->
                    gateway_header = String.lowercase_ascii name
                    || openai_header
                       = Some (String.lowercase_ascii name))
                  header_names
              with
              | Some name ->
                  Error
                    (Printf.sprintf
                       "The %s header is also set in http_headers or \
                        env_http_headers. Remove the duplicate header \
                        or choose a different gateway delivery."
                       name)
              | None -> Ok ()))

let validate p =
  let* () = if is_gcp p then validate_gcp_credential_file p else Ok () in
  let* () =
    match p.usage_url with
    | Some url -> (
        match validate_endpoint_url url "usage_url" with
        | Error e -> Error e
        | Ok _ ->
            if uses_builtin_auth p.name then
              Error "usage_url requires a custom provider"
            else Ok ())
    | None -> Ok ()
  in
  let* () =
    match p.gateway_oauth with
    | None -> Ok ()
    | Some config -> validate_gateway_oauth p config
  in
  let* () =
    match p.aws with
    | None -> Ok ()
    | Some aws ->
        if p.supports_websockets then
          Error "provider aws cannot be combined with supports_websockets"
        else
          let conflicts =
            (if p.env_key <> None then [ "env_key" ] else [])
            @ (if p.experimental_bearer_token <> None then
                 [ "experimental_bearer_token" ]
               else [])
            @ (if p.auth <> None then [ "auth" ] else [])
            @ if p.requires_openai_auth then [ "requires_openai_auth" ]
              else []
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
                  else validate_credential_export ce "aws.credential_export"
              | None -> Ok ()
            in
            (match aws.auth_refresh with
            | Some ar ->
                if String.trim ar.command = "" then
                  Error
                    "provider aws.auth_refresh.command must not be empty"
                else if ar.command <> "aws" then
                  Error "provider aws.auth_refresh.command must be `aws`"
                else Ok ()
            | None -> Ok ())
  in
  match p.auth with
  | None -> Ok ()
  | Some auth ->
      if String.trim auth.command = "" then
        Error "provider auth.command must not be empty"
      else
        let conflicts =
          (if p.env_key <> None then [ "env_key" ] else [])
          @ (if p.experimental_bearer_token <> None then
               [ "experimental_bearer_token" ]
             else [])
          @ if p.requires_openai_auth then [ "requires_openai_auth" ]
            else []
        in
        if conflicts = [] then Ok ()
        else
          Error
            (Printf.sprintf "provider auth cannot be combined with %s"
               (String.concat ", " conflicts))

(* validate_model_providers (config_toml.rs): decode + validate each,
   prefixing errors with the provider id path. *)
let validate_model_providers providers =
  let rec go = function
    | [] -> Ok ()
    | (id, raw) :: rest -> (
        match decode_provider raw with
        | Error e -> Error (Printf.sprintf "model_providers.%s: %s" id e)
        | Ok p -> (
            match validate p with
            | Ok () -> go rest
            | Error e -> Error (Printf.sprintf "model_providers.%s %s" id e)))
  in
  go providers

let is_default_provider p =
  { p with raw = T.Table [] } = default_provider

let validate_bedrock_override p =
  let unsupported =
    { p with base_url = None; auth = None; aws = None; http_headers = None }
  in
  if not (is_default_provider unsupported) then
    Error
      "only supports changing `base_url`, `auth`, `http_headers`, \
       `aws.profile`, `aws.region`, `aws.credential_export`, and \
       `aws.auth_refresh`; other non-default provider fields are not \
       supported"
  else Ok ()

(* ---------- effective retry/timeout values ---------- *)

let request_max_retries p =
  Int64.min
    (Option.value p.request_max_retries ~default:default_request_max_retries)
    max_request_max_retries

let stream_max_retries p =
  Int64.min
    (Option.value p.stream_max_retries ~default:default_stream_max_retries)
    max_stream_max_retries

let stream_idle_timeout_ms p =
  Option.value p.stream_idle_timeout_ms ~default:default_stream_idle_timeout_ms

let websocket_connect_timeout_ms p =
  Option.value p.websocket_connect_timeout_ms
    ~default:default_websocket_connect_timeout_ms

(* api_key: env lookup with EnvVarError shape (var + instructions) *)
let api_key p =
  match p.env_key with
  | None -> Ok None
  | Some env_key -> (
      match Sys.getenv_opt env_key with
      | Some v when String.trim v <> "" -> Ok (Some v)
      | _ -> Error (env_key, p.env_key_instructions))

(* build_header_map inputs: http_headers then env_http_headers (env
   values present and non-empty), invalid names/values skipped upstream *)
let header_pairs p =
  let base = Option.value p.http_headers ~default:[] in
  let from_env =
    Option.value p.env_http_headers ~default:[]
    |> List.filter_map (fun (name, var) ->
           match Sys.getenv_opt var with
           | Some v when v <> "" -> Some (name, v)
           | _ -> None)
  in
  base @ from_env

(* ---------- built-in providers ---------- *)

let create_openai_provider ~version base_url =
  {
    default_provider with
    name = openai_provider_name;
    base_url;
    http_headers = Some [ ("version", version) ];
    env_http_headers =
      Some
        [
          ("openai-organization", "OPENAI_ORGANIZATION");
          ("openai-project", "OPENAI_PROJECT");
        ];
    requires_openai_auth = true;
    supports_websockets = true;
    supports_standalone_web_search = true;
    include_internal_metadata = true;
  }

let create_amazon_bedrock_provider aws =
  {
    default_provider with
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
    http_headers = Some [ ("x-amzn-mantle-client-agent", "codex") ];
  }

let create_amazon_bedrock_runtime_provider aws =
  {
    (create_amazon_bedrock_provider aws) with
    name = amazon_bedrock_runtime_provider_name;
  }

let create_gcp_provider =
  { default_provider with name = gcp_provider_name }

let create_oss_provider_with_base_url base_url =
  {
    default_provider with
    name = "gpt-oss";
    base_url = Some base_url;
  }

(* CODEX_OSS_PORT / CODEX_OSS_BASE_URL experimental env overrides *)
let create_oss_provider default_provider_port =
  let port =
    match Sys.getenv_opt "CODEX_OSS_PORT" with
    | Some v when String.trim v <> "" -> (
        match int_of_string_opt (String.trim v) with
        | Some p -> p
        | None -> default_provider_port)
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
    (gcp_provider_id, create_gcp_provider);
    ( amazon_bedrock_runtime_provider_id,
      create_amazon_bedrock_runtime_provider None );
    (ollama_oss_provider_id, create_oss_provider default_ollama_port);
    (lmstudio_oss_provider_id, create_oss_provider default_lmstudio_port);
  ]

(* apply_default_gcp_auth (model_provider_defaults.rs) *)
let apply_default_gcp_auth p ~cwd ~windows =
  match p.auth with
  | Some _ -> p
  | None ->
      {
        p with
        auth =
          Some
            {
              command = (if windows then "gcloud.cmd" else "gcloud");
              args =
                [ "auth"; "application-default"; "print-access-token" ];
              timeout_ms = 30_000L;
              refresh_interval_ms = 3_000_000L;
              cwd = Some cwd;
            };
      }

(* ---------- merge configured into built-in ---------- *)

let is_allowed_chatgpt_host host =
  (* codex_http_client::is_allowed_chatgpt_host core set *)
  List.mem host
    [ "chatgpt.com"; "chat.openai.com"; "api.openai.com" ]
  || (let suffix = ".chatgpt.com" in
      let n = String.length host and m = String.length suffix in
      n > m && String.sub host (n - m) m = suffix)

let merge_gcp_provider_overrides built_in overrides =
  let* () =
    match validate_gcp_credential_file overrides with
    | Ok () -> validate overrides
    | Error e -> Error e
  in
  let* () =
    let rest =
      {
        overrides with
        base_url = None;
        auth = None;
        credential_file = None;
        http_headers = None;
        project_id = None;
        location = None;
      }
    in
    if not (is_default_provider rest) then
      Error
        (Printf.sprintf
           "model_providers.%s only supports changing `base_url`, `auth`, \
            `http_headers`, `project_id`, `location`, and \
            `credential_file`; other non-default provider fields are not \
            supported"
           gcp_provider_id)
    else Ok ()
  in
  match built_in with
  | None -> Ok None
  | Some provider ->
      Ok
        (Some
           {
             provider with
             project_id = overrides.project_id;
             location = overrides.location;
             credential_file = overrides.credential_file;
             base_url =
               (match overrides.base_url with
               | Some _ as b -> b
               | None -> provider.base_url);
             auth =
               (match overrides.auth with
               | Some _ as a -> a
               | None -> provider.auth);
             http_headers =
               (match overrides.http_headers with
               | Some extra ->
                   Some (Option.value provider.http_headers ~default:[] @ extra)
               | None -> provider.http_headers);
           })

let merge_configured_model_providers providers configured =
  let replace id p =
    List.map (fun (k, v) -> if k = id then (k, p) else (k, v)) providers
  in
  let rec go providers = function
    | [] -> Ok providers
    | (key, provider) :: rest ->
        if key = openai_provider_id then
          match provider.model_catalog_url with
          | None -> go providers rest
          | Some catalog_url ->
              let allowed =
                let starts prefix =
                  String.length catalog_url >= String.length prefix
                  && String.sub catalog_url 0 (String.length prefix) = prefix
                in
                if not (starts "https://") then false
                else
                  let authority =
                    let rest =
                      String.sub catalog_url 8 (String.length catalog_url - 8)
                    in
                    match String.index_opt rest '/' with
                    | Some i -> String.sub rest 0 i
                    | None -> rest
                  in
                  (not (String.contains authority '@'))
                  && is_allowed_chatgpt_host
                       (String.lowercase_ascii authority)
              in
              if not allowed then
                Error
                  "model_providers.openai.model_catalog_url must use an \
                   allowed ChatGPT host. If you need to use a 3rd party \
                   host, configure a custom model_provider"
              else
                let providers =
                  match List.assoc_opt key providers with
                  | Some built_in ->
                      replace key
                        { built_in with model_catalog_url = Some catalog_url }
                  | None -> providers
                in
                go providers rest
        else if
          key = amazon_bedrock_provider_id
          || key = amazon_bedrock_runtime_provider_id
        then
          match validate_bedrock_override provider with
          | Error e ->
              Error (Printf.sprintf "model_providers.%s %s" key e)
          | Ok () ->
              let providers =
                match List.assoc_opt key providers with
                | Some built_in ->
                    replace key
                      {
                        built_in with
                        base_url = provider.base_url;
                        auth = provider.auth;
                        aws =
                          (match provider.aws with
                          | Some _ as a -> a
                          | None -> built_in.aws);
                        http_headers =
                          (match provider.http_headers with
                          | Some extra ->
                              Some
                                (Option.value built_in.http_headers ~default:[]
                                @ extra)
                          | None -> built_in.http_headers);
                      }
                | None -> providers
              in
              go providers rest
        else if key = gcp_provider_id then
          match
            merge_gcp_provider_overrides (List.assoc_opt key providers)
              provider
          with
          | Error e ->
              if
                String.length e >= 16
                && String.sub e 0 16 = "model_providers."
              then Error e
              else Error (Printf.sprintf "model_providers.%s %s" key e)
          | Ok None -> go providers rest
          | Ok (Some merged) -> go (replace key merged) rest
        else if List.mem_assoc key providers then go providers rest
        else go (providers @ [ (key, provider) ]) rest
  in
  go providers configured

(* ---------- requirements: allowed_model_providers ---------- *)

type provider_requirements = {
  allowed_model_providers : string list option;
  pinned_model_provider : string option; (* requirements.model_provider *)
  managed_providers : (string * model_provider_info) list option;
}

let default_allowed_model_provider req =
  match req.allowed_model_providers with
  | None -> None
  | Some ids -> (
      match req.pinned_model_provider with
      | Some _ as pin -> pin
      | None -> (match ids with id :: _ -> Some id | [] -> None))

let manages_chatgpt_route req =
  match req.allowed_model_providers with
  | None -> false
  | Some ids ->
      List.exists
        (fun id ->
          id = openai_provider_id
          ||
          match req.managed_providers with
          | Some providers -> (
              match List.assoc_opt id providers with
              | Some p -> supports_codex_backend_routes p
              | None -> false)
          | None -> false)
        ids

let check_model_provider req id =
  match req.allowed_model_providers with
  | None -> Ok ()
  | Some ids ->
      if ids = [] then
        Error
          "No inference provider is permitted because \
           allowed_model_providers is empty in requirements.toml."
      else if
        (match req.pinned_model_provider with
        | Some pin -> pin <> id
        | None -> false)
        || not (List.mem id ids)
      then
        Error
          (Printf.sprintf
             "Model provider '%s' is not permitted by requirements.toml." id)
      else if
        id <> openai_provider_id
        && not
             (match req.managed_providers with
             | Some providers -> List.mem_assoc id providers
             | None -> false)
      then
        Error
          (Printf.sprintf
             "Model provider '%s' is allowed but missing a managed \
              definition. Add [model_providers.%s] to requirements.toml."
             id (T.key_to_string id))
      else Ok ()

let allows_model_provider req id = check_model_provider req id = Ok ()
