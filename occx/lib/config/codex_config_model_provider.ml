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
   origin computation, userinfo/fragment rejection).  Full WHATWG
   URL parsing (IDNA, percent-encode sets) stays with the provider
   track's transport; no ococ URL parser is reusable here -- ococ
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
   scheme backslash handling, host percent-decoding + IDNA
   punycode, WHATWG IPv4 (hex/octal/single-number forms) and IPv6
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
  (* returns (serialized host, is_ipv6) *)
  let decoded = url_percent_decode host in
  if
    String.exists
      (fun c ->
        c <= ' '
        || String.contains "#/:<>?@[\\]^|" c)
      decoded
  then Error ()
  else if url_ends_in_number decoded then
    match url_parse_ipv4 decoded with
    | Some ipv4 -> Ok (ipv4, false)
    | None -> Error ()
  else
    (* domain: lowercase, IDNA per label *)
    let labels = String.split_on_char '.' decoded in
    let ascii_labels =
      List.map
        (fun label ->
          let lowered =
            String.map
              (fun c ->
                if c >= 'A' && c <= 'Z' then Char.lowercase_ascii c
                else c)
              label
          in
          if String.exists (fun c -> c > '\x7e') lowered then
            "xn--" ^ url_punycode_encode lowered
          else lowered)
        labels
    in
    Ok (String.concat "." ascii_labels, false)

let parse_ipv4 host = url_parse_ipv4 host

let is_ipv6_text host = url_parse_ipv6 host <> None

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
          match after with
          | None -> Error ()
          | Some after ->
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
                  if host = "" && special then Error ()
                  else
                    match
                      ( url_parse_host host,
                        match port_text with
                        | None -> Ok None
                        | Some text -> parse_port text )
                    with
                    | Ok (serialized, is_ipv6), Ok port ->
                        Ok (serialized, is_ipv6, port)
                    | _ -> Error ()
              in
              match host_port_result with
              | Error () -> Error ()
              | Ok (host, is_ipv6, port) ->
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
                  (* dot-segment normalization *)
                  let path =
                    let segments = String.split_on_char '/' raw_path in
                    let is_dot = function
                      | "." | "%2e" | "%2E" -> true
                      | _ -> false
                    in
                    let is_dotdot = function
                      | ".." | ".%2e" | ".%2E" | "%2e." | "%2E."
                      | "%2e%2e" | "%2E%2E" | "%2e%2E" | "%2E%2e" ->
                          true
                      | _ -> false
                    in
                    let out = ref [] in
                    let trailing_slash = ref false in
                    List.iter
                      (fun segment ->
                        if is_dotdot segment then begin
                          (match !out with
                          | _ :: rest -> out := rest
                          | [] -> ());
                          trailing_slash := true
                        end
                        else if is_dot segment then
                          trailing_slash := true
                        else begin
                          out := segment :: !out;
                          trailing_slash := segment = ""
                        end)
                      segments;
                    let joined =
                      String.concat "/"
                        (List.map url_encode_path (List.rev !out))
                    in
                    let joined =
                      if joined = "" || joined.[0] <> '/' then
                        "/" ^ joined
                      else joined
                    in
                    if
                      !trailing_slash
                      && joined.[String.length joined - 1] <> '/'
                    then joined ^ "/"
                    else joined
                  in
                  Ok
                    {
                      scheme;
                      host;
                      is_ipv6;
                      port;
                      username;
                      password;
                      path;
                      query;
                      fragment;
                    })


let endpoint_url_to_string url =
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

(* url::Url::origin serialization for tuple origins *)
let endpoint_origin url =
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
