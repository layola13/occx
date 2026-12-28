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
   only reused shape is the first-pass Codex_config_toml_types core record,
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

(* CredentialExportConfig Debug (model-provider-info): args are
   RedactedString, whose Debug is the literal <redacted> marker *)
let credential_export_debug (c : credential_export_config) =
  Printf.sprintf
    "CredentialExportConfig { command: %s, args: [%s], timeout_ms: %Ld }"
    (T.rust_debug_string c.command)
    (String.concat ", " (List.map (fun _ -> "<redacted>") c.args))
    c.timeout_ms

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

(* ModelProviderInfo Debug (derived): RedactedString fields
   (model_catalog_url, usage_url, experimental_bearer_token,
   query_params/http_headers values, auth/aws args) render as the
   literal <redacted> marker, never the secret. *)
let provider_debug (p : model_provider_info) =
  let opt_str = function
    | None -> "None"
    | Some v -> Printf.sprintf "Some(%s)" (T.rust_debug_string v)
  in
  let opt_redacted = function
    | None -> "None"
    | Some _ -> "Some(<redacted>)"
  in
  let opt_i64 = function
    | None -> "None"
    | Some v -> Printf.sprintf "Some(%Ld)" v
  in
  let map_redacted = function
    | None -> "None"
    | Some entries ->
        Printf.sprintf "Some({%s})"
          (String.concat ", "
             (List.map
                (fun (k, _) ->
                   Printf.sprintf "%s: <redacted>" (T.rust_debug_string k))
                (List.sort compare entries)))
  in
  let map_plain = function
    | None -> "None"
    | Some entries ->
        Printf.sprintf "Some({%s})"
          (String.concat ", "
             (List.map
                (fun (k, v) ->
                   Printf.sprintf "%s: %s" (T.rust_debug_string k)
                     (T.rust_debug_string v))
                (List.sort compare entries)))
  in
  let auth_debug = function
    | None -> "None"
    | Some (a : model_provider_auth_info) ->
        Printf.sprintf
          "Some(ModelProviderAuthInfo { command: %s, args: [%s], \
           timeout_ms: %Ld, refresh_interval_ms: %Ld, cwd: %s })"
          (T.rust_debug_string a.command)
          (String.concat ", " (List.map (fun _ -> "<redacted>") a.args))
          a.timeout_ms a.refresh_interval_ms
          (match a.cwd with
           | None -> "None"
           | Some cwd -> T.rust_debug_string cwd)
  in
  let aws_debug = function
    | None -> "None"
    | Some (a : model_provider_aws_auth_info) ->
        Printf.sprintf
          "Some(ModelProviderAwsAuthInfo { profile: %s, region: %s, \
           credential_export: %s, auth_refresh: %s })"
          (opt_str a.profile) (opt_str a.region)
          (match a.credential_export with
          | None -> "None"
          | Some c -> "Some(" ^ credential_export_debug c ^ ")")
          (match a.auth_refresh with
          | None -> "None"
          | Some r ->
              Printf.sprintf
                "Some(AwsAuthRefreshConfig { command: %s, args: [%s], \
                 timeout_ms: %Ld })"
                (T.rust_debug_string r.command)
                (String.concat ", "
                   (List.map (fun _ -> "<redacted>") r.args))
                r.timeout_ms)
  in
  Printf.sprintf
    "ModelProviderInfo { name: %s, base_url: %s, model_catalog_url: %s, \
     usage_url: %s, env_key: %s, env_key_instructions: %s, \
     experimental_bearer_token: %s, auth: %s, gateway_oauth: %s, aws: %s, \
     project_id: %s, location: %s, credential_file: %s, wire_api: %s, \
     capabilities: %s, query_params: %s, http_headers: %s, \
     env_http_headers: %s, request_max_retries: %s, stream_max_retries: %s, \
     stream_idle_timeout_ms: %s, websocket_connect_timeout_ms: %s, \
     requires_openai_auth: %b, supports_websockets: %b, \
     supports_standalone_web_search: %b, include_internal_metadata: %b }"
    (T.rust_debug_string p.name) (opt_str p.base_url) (opt_redacted p.model_catalog_url)
    (opt_redacted p.usage_url) (opt_str p.env_key)
    (opt_str p.env_key_instructions)
    (opt_redacted p.experimental_bearer_token)
    (auth_debug p.auth)
    (match p.gateway_oauth with
      | None -> "None"
      | Some config ->
          let delivery =
            match config with
            | Oauth settings -> settings.delivery
            | Export { delivery; _ } -> delivery
          in
          Printf.sprintf
            "Some(GatewayOAuthConfig { delivery: %s, .. })"
            (match delivery with
             | Header { name; scheme } ->
                 Printf.sprintf "Header { name: %s, scheme: %s }"
                   (T.rust_debug_string name)
                   (T.rust_debug_string scheme)
             | Cookie { name } ->
                 Printf.sprintf "Cookie { name: %s }"
                   (T.rust_debug_string name)))
    (aws_debug p.aws) (opt_str p.project_id) (opt_str p.location)
    (opt_str p.credential_file)
    (match p.wire_api with Responses -> "Responses")
(match p.capabilities with
    | None -> "None"
    | Some caps ->
        let opt_bool = function
          | None -> "None"
          | Some v -> Printf.sprintf "Some(%b)" v
        in
        Printf.sprintf
          "Some(ModelProviderCapabilities { cyber_access_programs: %s, \
           external_web_access: %s, remote_compaction: %s, \
           tool_search_fallback: %b })"
          (opt_bool caps.cyber_access_programs)
          (opt_bool caps.external_web_access)
          (match caps.remote_compaction with
           | None -> "None"
           | Some Unsupported -> "Some(Unsupported)"
           | Some V2 -> "Some(V2)")
          caps.tool_search_fallback)
    (map_redacted p.query_params) (map_redacted p.http_headers)
    (map_plain p.env_http_headers)
    (opt_i64 p.request_max_retries) (opt_i64 p.stream_max_retries)
    (opt_i64 p.stream_idle_timeout_ms)
    (opt_i64 p.websocket_connect_timeout_ms)
    p.requires_openai_auth p.supports_websockets
    p.supports_standalone_web_search p.include_internal_metadata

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

(* Serde shape for the provider cluster (round 86 exact pin):
   ModelProviderInfo / ModelProviderAwsAuthInfo /
   CredentialExportConfig / AwsAuthRefreshConfig /
   ModelProviderCapabilities carry only
   #[schemars(deny_unknown_fields)] and protocol
   ModelProviderAuthInfo likewise, so unknown keys are
   ignored by serde even repeated or ill-typed (the
   serde(skip) include_internal_metadata /
   tool_search_fallback keys included) and their values
   never decode.  Known fields decode in document order;
   a duplicate known field errors before its second value
   decodes, and an ill-typed first sighting errors first.
   String / RedactedString / PathBuf / AbsolutePathBuf
   fields accept a TOML datetime as its string spelling.
   u64 fields reject negatives, NonZeroU64 timeouts reject
   zero and negatives.  HashMap fields decode every
   sighting, last wins.  WireApi's custom Deserialize goes
   through String, so a non-string is "expected a string",
   "chat" is the removal guidance and anything else an
   unknown variant. *)

let string_of_value = function
  | T.String s -> Some s
  | T.Datetime (s, _) -> Some s
  | _ -> None

let invalid_type_for_key key value expected =
  Error
    (Printf.sprintf "invalid type: %s, expected %s for key `%s`"
       (T.unexpected value) expected key)

let decode_string_value key value =
  match string_of_value value with
  | Some s -> Ok s
  | None -> invalid_type_for_key key value "a string"

let decode_bool_value key value =
  match value with
  | T.Boolean b -> Ok b
  | v -> invalid_type_for_key key v "a boolean"

let decode_u64_value key value =
  match value with
  | T.Integer i ->
      if i < 0L then
        Error
          (Printf.sprintf
             "invalid value: integer `%Ld`, expected u64 for key `%s`" i
             key)
      else Ok i
  | v -> invalid_type_for_key key v "u64"

let decode_nonzero_u64_value key value =
  match value with
  | T.Integer i ->
      if i <= 0L then
        Error
          (Printf.sprintf
             "invalid value: integer `%Ld`, expected a nonzero u64 for \
              key `%s`"
             i key)
      else Ok i
  | v -> invalid_type_for_key key v "a nonzero u64"

let decode_string_list_value key value =
  match value with
  | T.Array xs ->
      let rec go acc = function
        | [] -> Ok (List.rev acc)
        | item :: rest -> (
            match decode_string_value key item with
            | Ok s -> go (s :: acc) rest
            | Error _ as e -> e)
      in
      go [] xs
  | v -> invalid_type_for_key key v "a sequence"

let decode_string_map_value key value =
  match value with
  | T.Table entries ->
      let rec go acc = function
        | [] -> Ok acc
        | (k, v) :: rest -> (
            match string_of_value v with
            | Some s ->
                (* HashMap: every sighting decodes, last wins *)
                let acc =
                  if List.mem_assoc k acc then
                    List.map
                      (fun (k', v') -> if k' = k then (k, s) else (k', v'))
                      acc
                  else acc @ [ (k, s) ]
                in
                go acc rest
            | None ->
                Error
                  (Printf.sprintf
                     "invalid type: %s, expected a string for key \
                      `%s.%s`"
                     (T.unexpected v) key k))
      in
      go [] entries
  | v -> invalid_type_for_key key v "a map"

(* Plain struct walk: known fields decode in document order
   through [handlers], unknown keys ignored without
   decoding, duplicate known field errors before its
   second value decodes. *)
let decode_struct_entries entries handlers initial =
  let rec go seen acc = function
    | [] -> Ok acc
    | (k, v) :: rest -> (
        match List.assoc_opt k handlers with
        | None -> go seen acc rest
        | Some handler ->
            if List.mem k seen then
              Error (Printf.sprintf "duplicate field `%s`" k)
            else (
              match handler acc v with
              | Ok acc -> go (k :: seen) acc rest
              | Error _ as e -> e))
  in
  go [] initial entries

let field decode apply acc value =
  match decode value with
  | Ok decoded -> Ok (apply acc decoded)
  | Error _ as e -> e

let opt_string raw key =
  match T.get key raw with
  | None -> Ok None
  | Some v -> (
      match decode_string_value key v with
      | Ok s -> Ok (Some s)
      | Error _ as e -> e)

(* command / args / timeout_ms triple shared by
   CredentialExportConfig and AwsAuthRefreshConfig *)
let decode_command_config struct_name raw default_timeout =
  match raw with
  | T.Table entries ->
      let* command, args, timeout_ms =
        decode_struct_entries entries
          [
            ( "command",
              field (decode_string_value "command")
                (fun (_, args, timeout_ms) command ->
                  (Some command, args, timeout_ms)) );
            ( "args",
              field (decode_string_list_value "args")
                (fun (command, _, timeout_ms) args ->
                  (command, args, timeout_ms)) );
            ( "timeout_ms",
              field (decode_nonzero_u64_value "timeout_ms")
                (fun (command, args, _) timeout_ms ->
                  (command, args, timeout_ms)) );
          ]
          (None, [], default_timeout)
      in
      (match command with
       | None -> Error "missing field `command`"
       | Some command -> Ok (command, args, timeout_ms))
  | v ->
      Error
        (Printf.sprintf "invalid type: %s, expected struct %s"
           (T.unexpected v) struct_name)

let decode_credential_export raw default_timeout =
  match decode_command_config "CredentialExportConfig" raw default_timeout with
  | Ok (command, args, timeout_ms) ->
      Ok ({ command; args; timeout_ms } : credential_export_config)
  | Error _ as e -> e

let decode_aws_auth_refresh raw =
  match
    decode_command_config "AwsAuthRefreshConfig" raw
      default_aws_auth_refresh_timeout_ms
  with
  | Ok (command, args, timeout_ms) ->
      Ok ({ command; args; timeout_ms } : aws_auth_refresh_config)
  | Error _ as e -> e

let decode_aws_value value =
  match value with
  | T.Table entries ->
      let* aws =
        decode_struct_entries entries
          [
            ( "profile",
              field (decode_string_value "profile")
                (fun aws profile ->
                  { aws with profile = Some profile }) );
            ( "region",
              field (decode_string_value "region") (fun aws region ->
                  { aws with region = Some region }) );
            ( "credential_export",
              field
                (fun v ->
                  decode_credential_export v
                    default_credential_export_timeout_ms)
                (fun aws credential_export ->
                  { aws with credential_export = Some credential_export })
            );
            ( "auth_refresh",
              field decode_aws_auth_refresh (fun aws auth_refresh ->
                  { aws with auth_refresh = Some auth_refresh }) );
          ]
          ({
             profile = None;
             region = None;
             credential_export = None;
             auth_refresh = None;
           }
            : model_provider_aws_auth_info)
      in
      Ok (Some aws)
  | v ->
      Error
        (Printf.sprintf "invalid type: %s, expected struct \
                         ModelProviderAwsAuthInfo" (T.unexpected v))

let decode_aws raw =
  match T.get "aws" raw with
  | None -> Ok None
  | Some v -> decode_aws_value v

let decode_auth_value value =
  match value with
  | T.Table entries ->
      let* command, args, timeout_ms, refresh_interval_ms, cwd =
        decode_struct_entries entries
          [
            ( "command",
              field (decode_string_value "command")
                (fun (_, args, timeout_ms, refresh_interval_ms, cwd)
                     command ->
                  (Some command, args, timeout_ms, refresh_interval_ms, cwd))
            );
            ( "args",
              field (decode_string_list_value "args")
                (fun (command, _, timeout_ms, refresh_interval_ms, cwd)
                     args ->
                  (command, args, timeout_ms, refresh_interval_ms, cwd)) );
            ( "timeout_ms",
              field (decode_nonzero_u64_value "timeout_ms")
                (fun (command, args, _, refresh_interval_ms, cwd)
                     timeout_ms ->
                  (command, args, timeout_ms, refresh_interval_ms, cwd)) );
            ( "refresh_interval_ms",
              field (decode_u64_value "refresh_interval_ms")
                (fun (command, args, timeout_ms, _, cwd)
                     refresh_interval_ms ->
                  (command, args, timeout_ms, refresh_interval_ms, cwd)) );
            ( "cwd",
              field (decode_string_value "cwd")
                (fun (command, args, timeout_ms, refresh_interval_ms, _)
                     cwd ->
                  (command, args, timeout_ms, refresh_interval_ms, Some cwd))
            );
          ]
          (None, [], 5_000L, 300_000L, None)
      in
      (match command with
       | None -> Error "missing field `command`"
       | Some command ->
           Ok
             (Some
                ({
                   command;
                   args;
                   timeout_ms;
                   refresh_interval_ms;
                   cwd;
                 }
                  : model_provider_auth_info)))
  | v ->
      Error
        (Printf.sprintf "invalid type: %s, expected struct \
                         ModelProviderAuthInfo" (T.unexpected v))

let decode_auth raw =
  match T.get "auth" raw with
  | None -> Ok None
  | Some v -> decode_auth_value v

let decode_remote_compaction_value value =
  match string_of_value value with
  | Some "unsupported" -> Ok Unsupported
  | Some "v2" -> Ok V2
  | Some s ->
      Error
        (Printf.sprintf
           "unknown variant `%s`, expected `unsupported` or `v2`" s)
  | None ->
      Error
        (Printf.sprintf "invalid type: %s, expected enum \
                         RemoteCompactionSupport" (T.unexpected value))

let decode_capabilities_value value =
  match value with
  | T.Table entries ->
      let* caps =
        decode_struct_entries entries
          [
            ( "cyber_access_programs",
              field (decode_bool_value "cyber_access_programs")
                (fun caps v ->
                  { caps with cyber_access_programs = Some v }) );
            ( "external_web_access",
              field (decode_bool_value "external_web_access")
                (fun caps v ->
                  { caps with external_web_access = Some v }) );
            ( "remote_compaction",
              field decode_remote_compaction_value (fun caps v ->
                  { caps with remote_compaction = Some v }) );
          ]
          default_capabilities
      in
      Ok (Some caps)
  | v ->
      Error
        (Printf.sprintf "invalid type: %s, expected struct \
                         ModelProviderCapabilities" (T.unexpected v))

let decode_capabilities raw =
  match T.get "capabilities" raw with
  | None -> Ok None
  | Some v -> decode_capabilities_value v

(* GatewayOAuthConfig (gateway_oauth.rs) is serde untagged with
   an expecting message: the OAuth settings variant
   (deny_unknown_fields, authorization_url/token_url/client_id
   required) is tried first, then the credential_export variant
   (deny_unknown_fields, delivery/openai_delivery optional).  A
   table matching neither -- ill-typed or unknown fields, a
   missing required field, both credential sources, an ill-typed
   delivery/openai_delivery/credentials_store -- reports the
   expecting message, never a field-level error.
   GatewayOAuthDelivery/OpenAiDelivery are internally tagged on
   kind with deny_unknown_fields (header scheme defaults to
   Bearer, cookie takes no scheme, openai delivery is header
   only); CredentialExportConfig has no serde
   deny_unknown_fields, so unknown keys inside it are ignored,
   but command/args/timeout_ms (NonZeroU64) must be well-typed. *)
let gateway_string_value = function
  | T.String s -> Some s
  | T.Datetime (s, _) -> Some s
  | _ -> None

let decode_delivery_value = function
  | T.Table entries -> (
      let keys_ok allowed =
        List.for_all (fun (k, _) -> List.mem k allowed) entries
        && List.length entries
           = List.length (List.sort_uniq compare (List.map fst entries))
      in
      let name =
        match List.assoc_opt "name" entries with
        | Some value -> gateway_string_value value
        | None -> None
      in
      match
        ( (match List.assoc_opt "kind" entries with
           | Some value -> gateway_string_value value
           | None -> None),
          name )
      with
      | Some "header", Some name
        when keys_ok [ "kind"; "name"; "scheme" ] -> (
          match List.assoc_opt "scheme" entries with
          | None -> Some (Header { name; scheme = "Bearer" })
          | Some value -> (
              match gateway_string_value value with
              | Some scheme -> Some (Header { name; scheme })
              | None -> None))
      | Some "cookie", Some name when keys_ok [ "kind"; "name" ] ->
          Some (Cookie { name })
      | _ -> None)
  | _ -> None

let decode_openai_delivery_value = function
  | T.Table entries ->
      if
        List.for_all
          (fun (k, _) -> List.mem k [ "kind"; "name" ])
          entries
        && List.length entries
           = List.length (List.sort_uniq compare (List.map fst entries))
        && (match List.assoc_opt "kind" entries with
            | Some value -> gateway_string_value value = Some "header"
            | None -> false)
      then
        match List.assoc_opt "name" entries with
        | Some value -> (
            match gateway_string_value value with
            | Some name -> Some (Openai_header { name })
            | None -> None)
        | None -> None
      else None
  | _ -> None

(* Direct delivery field (gateway.auth): not inside the untagged
   enum, so field-level serde errors surface verbatim. *)
let decode_delivery t =
  match T.get "delivery" t with
  | None -> Ok default_gateway_delivery
  | Some (T.Table entries as d) -> (
      match decode_delivery_value (T.Table entries) with
      | Some delivery -> Ok delivery
      | None -> (
          let kind =
            match T.get "kind" d with
            | Some value -> gateway_string_value value
            | None -> None
          in
          match kind with
          | Some ("header" | "cookie" as kind) -> (
              let allowed =
                if kind = "header" then [ "kind"; "name"; "scheme" ]
                else [ "kind"; "name" ]
              in
              match
                List.find_opt
                  (fun (k, _) -> not (List.mem k allowed))
                  entries
              with
              | Some (k, _) ->
                  Error
                    (Printf.sprintf
                       "unknown field `%s`, expected %s" k
                       (if kind = "header" then
                          "`kind`, `name` or `scheme`"
                        else "`kind` or `name`"))
              | None -> (
                  match T.get "name" d with
                  | Some value when gateway_string_value value = None ->
                      Error
                        (Printf.sprintf
                           "invalid type: %s, expected a string for key \
                            `name`"
                           (T.unexpected value))
                  | _ -> (
                      match T.get "scheme" d with
                      | Some value
                        when gateway_string_value value = None ->
                          Error
                            (Printf.sprintf
                               "invalid type: %s, expected a string \
                                for key `scheme`"
                               (T.unexpected value))
                      | _ ->
                          Error
                            "missing field `kind` or `name` in gateway \
                             delivery")))
          | Some other ->
              Error
                (Printf.sprintf
                   "unknown variant `%s`, expected `header` or `cookie`"
                   other)
          | None -> (
              match T.get "kind" d with
              | Some value ->
                  Error
                    (Printf.sprintf
                       "invalid type: %s, expected a string for key \
                        `kind`"
                       (T.unexpected value))
              | None ->
                  Error "missing field `kind` or `name` in gateway delivery")
          ))
  | Some v ->
      Error
        (Printf.sprintf "invalid type: %s, expected enum \
                         GatewayOAuthDelivery" (T.unexpected v))

let decode_gateway_oauth raw =
  match T.get "gateway_oauth" raw with
  | None -> Ok None
  | Some (T.Table entries as t) ->
      let keys_ok allowed =
        (* untagged deny_unknown_fields variants: a duplicated
           key fails both variants, like an unknown key *)
        List.for_all (fun (k, _) -> List.mem k allowed) entries
        && List.length entries
           = List.length (List.sort_uniq compare (List.map fst entries))
      in
      let string_field key =
        match T.get key t with
        | None -> Ok None
        | Some value -> (
            match gateway_string_value value with
            | Some s -> Ok (Some s)
            | None -> Error ())
      in
      let deliveries =
        let delivery =
          match T.get "delivery" t with
          | None -> Ok default_gateway_delivery
          | Some value -> (
              match decode_delivery_value value with
              | Some delivery -> Ok delivery
              | None -> Error ())
        in
        let openai_delivery =
          match T.get "openai_delivery" t with
          | None -> Ok None
          | Some value -> (
              match decode_openai_delivery_value value with
              | Some delivery -> Ok (Some delivery)
              | None -> Error ())
        in
        match (delivery, openai_delivery) with
        | Ok delivery, Ok openai_delivery -> Ok (delivery, openai_delivery)
        | _ -> Error ()
      in
      let oauth_variant =
        if
          not
            (keys_ok
               [
                 "authorization_url";
                 "device_authorization_url";
                 "token_url";
                 "client_id";
                 "resource";
                 "scopes";
                 "redirect_port";
                 "credentials_store";
                 "delivery";
                 "openai_delivery";
               ])
        then Error ()
        else
          match
            ( string_field "authorization_url",
              string_field "device_authorization_url",
              string_field "token_url",
              string_field "client_id",
              string_field "resource",
              deliveries )
          with
          | ( Ok (Some authorization_url),
              Ok device_authorization_url,
              Ok (Some token_url),
              Ok (Some client_id),
              Ok resource,
              Ok (delivery, openai_delivery) ) -> (
              let scopes =
                match T.get "scopes" t with
                | None -> Ok []
                | Some (T.Array xs) ->
                    let rec go acc = function
                      | [] -> Ok (List.rev acc)
                      | value :: rest -> (
                          match gateway_string_value value with
                          | Some s -> go (s :: acc) rest
                          | None -> Error ())
                    in
                    go [] xs
                | Some _ -> Error ()
              in
              let redirect_port =
                match T.get "redirect_port" t with
                | None -> Ok None
                | Some (T.Integer i) when i >= 0L && i <= 65535L ->
                    Ok (Some (Int64.to_int i))
                | Some _ -> Error ()
              in
              let credentials_store =
                match T.get "credentials_store" t with
                | None -> Ok Keyring
                | Some value -> (
                    match gateway_string_value value with
                    | Some "keyring" -> Ok Keyring
                    | Some "file" -> Ok File
                    | _ -> Error ())
              in
              match (scopes, redirect_port, credentials_store) with
              | Ok scopes, Ok redirect_port, Ok credentials_store ->
                  Ok
                    (Oauth
                       {
                         authorization_url;
                         device_authorization_url;
                         token_url;
                         client_id;
                         resource;
                         scopes;
                         redirect_port;
                         credentials_store;
                         delivery;
                         openai_delivery;
                       })
              | _ -> Error ())
          | _ -> Error ()
      in
      let export_variant =
        if
          not
            (keys_ok
               [ "credential_export"; "delivery"; "openai_delivery" ])
        then Error ()
        else
          match (T.get "credential_export" t, deliveries) with
          | Some (T.Table _ as ce), Ok (delivery, openai_delivery) -> (
              let timeout_ok =
                match T.get "timeout_ms" ce with
                | None -> true
                | Some (T.Integer i) -> i > 0L
                | Some _ -> false
              in
              if not timeout_ok then Error ()
              else
                match
                  decode_credential_export ce
                    default_credential_export_timeout_ms
                with
                | Ok credential_export ->
                    Ok
                      (Export
                         { credential_export; delivery; openai_delivery })
                | Error _ -> Error ())
          | _ -> Error ()
      in
      (match oauth_variant with
       | Ok config -> Ok (Some config)
       | Error () -> (
           match export_variant with
           | Ok config -> Ok (Some config)
           | Error () -> Error gateway_oauth_expecting))
  | Some v ->
      Error
        (Printf.sprintf "invalid type: %s, expected %s" (T.unexpected v)
           gateway_oauth_expecting)

let decode_wire_api_value value =
  (* custom Deserialize through String (model-provider-info) *)
  match string_of_value value with
  | Some s -> wire_api_of_string s
  | None -> invalid_type_for_key "wire_api" value "a string"

let decode_gateway_oauth_value value =
  decode_gateway_oauth (T.Table [ ("gateway_oauth", value) ])

let decode_provider raw =
  match raw with
  | T.Table entries ->
      let str key apply =
        (key, field (decode_string_value key) apply)
      in
      let opt_str key apply =
        str key (fun p v -> apply p (Some v))
      in
      let boolean key apply =
        (key, field (decode_bool_value key) apply)
      in
      let u64 key apply =
        (key, field (decode_u64_value key) (fun p v -> apply p (Some v)))
      in
      let string_map key apply =
        ( key,
          field (decode_string_map_value key) (fun p v -> apply p (Some v))
        )
      in
      decode_struct_entries entries
        [
          str "name" (fun p name -> { p with name });
          opt_str "base_url" (fun p base_url -> { p with base_url });
          opt_str "model_catalog_url" (fun p model_catalog_url ->
              { p with model_catalog_url });
          opt_str "usage_url" (fun p usage_url -> { p with usage_url });
          opt_str "env_key" (fun p env_key -> { p with env_key });
          opt_str "env_key_instructions" (fun p env_key_instructions ->
              { p with env_key_instructions });
          opt_str "experimental_bearer_token"
            (fun p experimental_bearer_token ->
              { p with experimental_bearer_token });
          ("auth", field decode_auth_value (fun p auth -> { p with auth }));
          ( "gateway_oauth",
            field decode_gateway_oauth_value (fun p gateway_oauth ->
                { p with gateway_oauth }) );
          ("aws", field decode_aws_value (fun p aws -> { p with aws }));
          opt_str "project_id" (fun p project_id -> { p with project_id });
          opt_str "location" (fun p location -> { p with location });
          opt_str "credential_file" (fun p credential_file ->
              { p with credential_file });
          ( "wire_api",
            field decode_wire_api_value (fun p wire_api ->
                { p with wire_api }) );
          ( "capabilities",
            field decode_capabilities_value (fun p capabilities ->
                { p with capabilities }) );
          string_map "query_params" (fun p query_params ->
              { p with query_params });
          string_map "http_headers" (fun p http_headers ->
              { p with http_headers });
          string_map "env_http_headers" (fun p env_http_headers ->
              { p with env_http_headers });
          u64 "request_max_retries" (fun p request_max_retries ->
              { p with request_max_retries });
          u64 "stream_max_retries" (fun p stream_max_retries ->
              { p with stream_max_retries });
          u64 "stream_idle_timeout_ms" (fun p stream_idle_timeout_ms ->
              { p with stream_idle_timeout_ms });
          u64 "websocket_connect_timeout_ms"
            (fun p websocket_connect_timeout_ms ->
              { p with websocket_connect_timeout_ms });
          boolean "requires_openai_auth" (fun p requires_openai_auth ->
              { p with requires_openai_auth });
          boolean "supports_websockets" (fun p supports_websockets ->
              { p with supports_websockets });
          boolean "supports_standalone_web_search"
            (fun p supports_standalone_web_search ->
              { p with supports_standalone_web_search });
        ]
        { default_provider with raw }
  | v ->
      Error
        (Printf.sprintf "invalid type: %s, expected struct ModelProviderInfo"
           (T.unexpected v))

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

(* RFC 3492 punycode encoding of one label's code points; the
   full encoder (with overflow failure) is Codex_config_idna. *)
let url_punycode_encode = Codex_config_idna.punycode_encode

(* ---------- IDNA / UTS46 (url crate domain_to_ascii) ----------
   WHATWG domainToASCII: UTS #46 ToASCII with CheckHyphens=false,
   CheckBidi=true, CheckJoiners=true, Transitional=false (the
   deviation code points U+00DF, U+03C2, U+200C, U+200D are kept),
   UseSTD3ASCIIRules=false.  The complete IdnaMappingTable,
   mapping, NFC normalization and punycode are transcribed in
   Codex_config_idna; this section carries the label/domain
   validation over it: disallowed code points (mapping-table
   status, plus the forbidden-domain C0/space/DEL set), leading
   combining mark, CONTEXTJ joiner rules, CONTEXTO rules and
   RFC 5893 bidi rules, the 1..63 octet label limit, xn-- labels
   decoded and round-trip validated.  Domain: ideographic/
   fullwidth dots are label separators (the only code points
   whose mapping contains "."), one trailing empty label (root)
   is kept, other empty labels fail, total length <= 253 octets
   (254 with the root dot).
   Reuse note: ococ has no IDNA/UTS46 implementation (its URL
   handling is opencode provider config strings; sqrequest's
   TLS SAN idna_label is ASCII folding + punycode only); see
   Codex_config_idna header. *)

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
let url_punycode_decode = Codex_config_idna.punycode_decode

(* canonical combining class and mark test: exact Unicode
   15.1 tables (Codex_config_unicode) *)
let url_combining_class cp =
  Codex_config_unicode.combining_class cp

let url_is_combining_mark cp =
  Codex_config_unicode.category_matches "m" cp

(* NFC normalization: full decomposition/composition tables and
   Hangul algorithm in Codex_config_idna *)
let url_nfc = Codex_config_idna.nfc

(* UTS #46 mapping + NFC (WHATWG parameters); [None] when the
   label contains a disallowed code point *)
let url_uts46_map = Codex_config_idna.uts46_map

(* Label code point validity (UTS #46 section 4): after mapping
   and NFC, a code point is valid when its IdnaMappingTable
   status is valid, deviation (non-transitional), or
   disallowed_STD3_valid/mapped (UseSTD3ASCIIRules is off, so
   ASCII punctuation such as "_" and "!" is valid here; the
   forbidden-domain subset is rejected by the host parser on the
   ASCII result).  Disallowed code points fail the mapping step
   itself; a mapped/ignored code point can only reach validation
   through a decoded xn-- label, where it is likewise invalid.
   The CONTEXTJ (U+200C/U+200D, deviation status) and CONTEXTO
   (U+00B7, U+0375, U+05F3, U+05F4, U+30FB, Arabic-Indic digits,
   all valid status) code points pass here and are checked in
   context below.  C0 controls, space and DEL are
   disallowed_STD3_valid in the table but are forbidden domain
   code points, so they are rejected here as well (a space can
   also arrive via a disallowed_STD3_mapped mapping such as
   U+00A0/U+3000). *)
let url_idna_disallowed cp =
  cp <= 0x20 || cp = 0x7f
  ||
  match Codex_config_idna.status_of_cp cp with
  | Codex_config_idna.Valid | Codex_config_idna.Deviation
  | Codex_config_idna.Disallowed_std3_valid
  | Codex_config_idna.Disallowed_std3_mapped ->
      false
  | Codex_config_idna.Mapped | Codex_config_idna.Ignored
  | Codex_config_idna.Disallowed ->
      true

(* bidi class: DerivedBidiClass exact table, including the
   @missing defaults for unassigned ranges *)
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
  | Bidi_other

let url_bidi_class cp =
  match Codex_config_unicode.bidi_class cp with
  | "L" -> Bidi_l
  | "R" -> Bidi_r
  | "AL" -> Bidi_al
  | "EN" -> Bidi_en
  | "AN" -> Bidi_an
  | "ES" -> Bidi_es
  | "CS" -> Bidi_cs
  | "ET" -> Bidi_et
  | "ON" -> Bidi_on
  | "BN" -> Bidi_bn
  | "NSM" -> Bidi_nsm
  | _ -> Bidi_other

(* RFC 5893 bidi rules for one label (CheckBidi).  The rules
   apply only to a label containing an R, AL or AN code point;
   a label without one (e.g. "_dmarc", "-foo", an emoji or
   symbol label) is unrestricted.  In a bidi label the first
   code point must be L (LTR label) or R/AL (RTL label); the
   allowed classes, the ending rule (last strong/number code
   point, trailing NSM transparent) and the RTL ban on mixing
   EN with AN follow RFC 5893 rules 1-6. *)
let url_bidi_valid cps =
  let classes = List.map url_bidi_class cps in
  if
    not
      (List.exists
         (fun cls -> cls = Bidi_r || cls = Bidi_al || cls = Bidi_an)
         classes)
  then true
  else
    match classes with
    | [] -> false
    | first :: _ ->
        let rtl =
          match first with
          | Bidi_r | Bidi_al -> Some true
          | Bidi_l -> Some false
          | _ -> None
        in
        (match rtl with
        | None -> false
        | Some rtl ->
            let allowed cls =
              if rtl then
                List.mem cls
                  [
                    Bidi_r; Bidi_al; Bidi_an; Bidi_en; Bidi_es;
                    Bidi_cs; Bidi_et; Bidi_on; Bidi_bn; Bidi_nsm;
                  ]
              else
                List.mem cls
                  [
                    Bidi_l; Bidi_en; Bidi_es; Bidi_cs; Bidi_on;
                    Bidi_et; Bidi_bn; Bidi_nsm;
                  ]
            in
            let ending_ok =
              List.fold_left
                (fun acc cls ->
                  if
                    List.mem cls
                      (if rtl then
                         [ Bidi_r; Bidi_al; Bidi_en; Bidi_an ]
                       else [ Bidi_l; Bidi_en ])
                  then true
                  else if cls = Bidi_nsm then acc
                  else false)
                false classes
            in
            List.for_all allowed classes && ending_ok
            && not
                 (rtl && List.mem Bidi_en classes
                 && List.mem Bidi_an classes))

(* virama: canonical combining class 9 (RFC 5892 Appendix A) *)
let url_is_virama cp = url_combining_class cp = 9

(* CONTEXTJ (RFC 5892 Appendix A): ZWJ needs a preceding virama;
   ZWNJ needs a preceding virama or a joining context -- a
   left/dual-joining code point before and a right/dual-joining
   code point after, skipping transparent (joining type T) code
   points on both sides.  Joining types are the exact
   DerivedJoiningType table (Codex_config_unicode). *)
let url_joiners_valid cps =
  let arr = Array.of_list cps in
  let n = Array.length arr in
  let joining cp = Codex_config_unicode.joining_type cp in
  let rec before i =
    if i < 0 then None
    else if joining arr.(i) = "T" then before (i - 1)
    else Some arr.(i)
  in
  let rec after i =
    if i >= n then None
    else if joining arr.(i) = "T" then after (i + 1)
    else Some arr.(i)
  in
  let rec go i =
    if i >= n then true
    else if arr.(i) = 0x200d then
      i > 0 && url_is_virama arr.(i - 1) && go (i + 1)
    else if arr.(i) = 0x200c then
      (i > 0 && url_is_virama arr.(i - 1)
      || (match (before (i - 1), after (i + 1)) with
         | Some b, Some a ->
             (joining b = "L" || joining b = "D")
             && (joining a = "R" || joining a = "D")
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
              (* following char must be Greek script *)
              i + 1 < n
              && Codex_config_unicode.script_matches "greek"
                   arr.(i + 1)
          | 0x05f3 | 0x05f4 ->
              (* preceding char must be Hebrew script *)
              i > 0
              && Codex_config_unicode.script_matches "hebrew"
                   arr.(i - 1)
          | 0x30fb ->
              (* katakana middle dot needs Japanese context *)
              List.exists
                (fun cp ->
                  Codex_config_unicode.script_matches "hiragana" cp
                  || Codex_config_unicode.script_matches "katakana"
                       cp
                  || Codex_config_unicode.script_matches "han" cp)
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
  else if List.exists url_idna_disallowed cps then Error ()
  else if url_is_combining_mark (List.hd cps) then Error ()
  else if not (url_joiners_valid cps) then Error ()
  else if not (url_contexto_valid cps) then Error ()
  else if not (url_bidi_valid cps) then Error ()
  else if List.for_all (fun cp -> cp < 0x80) cps then
    let label = url_encode_utf8 cps in
    if String.length label > 63 then Error () else Ok label
  else
    (match url_punycode_encode cps with
    | None -> Error ()
    | Some body ->
        let label = "xn--" ^ body in
        if String.length label > 63 then Error () else Ok label)

(* validate an xn-- label: decode, require non-ASCII content,
   mapped/NFC stability, full label rules, exact round-trip *)
let url_validate_puny_label label =
  let lowered = String.lowercase_ascii label in
  let body = String.sub lowered 4 (String.length lowered - 4) in
  match url_punycode_decode body with
  | None -> Error ()
  | Some cps ->
      if List.for_all (fun cp -> cp < 0x80) cps then Error ()
      else if url_uts46_map cps <> Some cps then Error ()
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
              let result =
                match url_uts46_map label with
                | None -> Error ()
                | Some mapped ->
                    let ascii_text = url_encode_utf8 mapped in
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
     percent-decode, IPv4 when the last label ends in a number,
     else domainToASCII (UTS46), then the forbidden domain code
     point check (C0 controls, space, "#%/:<>?@[\\]^|", DEL) on
     the ASCII result -- so a code point whose UTS46 mapping
     produces a forbidden character (fullwidth "#"/"@", U+2100
     "a/c") is rejected exactly like a literal or percent-decoded
     one, while STD3 punctuation outside the forbidden set
     ("_", "!", "~", ...) survives. *)
  let decoded = url_percent_decode host in
  if url_ends_in_number decoded then
    match url_parse_ipv4 decoded with
    | Some ipv4 -> Ok (ipv4, false)
    | None -> Error ()
  else
    match url_domain_to_ascii decoded with
    | Ok domain ->
        if
          String.exists
            (fun c ->
              c <= ' ' || c = '\x7f'
              || String.contains "#%/:<>?@[\\]^|" c)
            domain
        then Error ()
        else Ok (domain, false)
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

let is_default_provider p =
  { p with raw = T.Table [] } = default_provider

let same_provider_fields a b =
  { a with raw = T.Table [] } = { b with raw = T.Table [] }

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

(* validate_model_providers (config_toml.rs): reserved built-in IDs
   first (bedrock/-runtime and gcp may be overridden; openai only
   via model_catalog_url), then per provider: bedrock override
   field restriction, aws only on bedrock ids, non-empty name
   (except bedrock/-runtime/gcp/openai), gcp credential file, and
   provider validate. *)
let validate_model_providers providers =
  let decoded =
    List.fold_left
      (fun acc (id, raw) ->
        match acc with
        | Error _ as e -> e
        | Ok acc -> (
            match decode_provider raw with
            | Error e ->
                Error (Printf.sprintf "model_providers.%s: %s" id e)
            | Ok provider -> Ok (acc @ [ (id, raw, provider) ])))
      (Ok []) providers
  in
  match decoded with
  | Error _ as e -> e
  | Ok decoded ->
      let conflicts =
        decoded
        |> List.filter_map (fun (id, raw, provider) ->
               match id with
               | "amazon-bedrock" | "amazon-bedrock-runtime" | "gcp" ->
                   None
               | "openai" ->
                   if
                     same_provider_fields provider
                       {
                         default_provider with
                         model_catalog_url = provider.model_catalog_url;
                       }
                   then None
                   else Some "`openai`"
               | "ollama" | "lmstudio" -> Some (Printf.sprintf "`%s`" id)
               | _ ->
                   ignore raw;
                   None)
        |> List.sort String.compare
      in
      if conflicts <> [] then
        Error
          (Printf.sprintf
             "model_providers contains reserved built-in provider IDs: \
              %s. Built-in providers cannot be overridden. Rename your \
              custom provider (for example, `openai-custom`)."
             (String.concat ", " conflicts))
      else
        let rec go = function
          | [] -> Ok ()
          | (id, _raw, provider) :: rest ->
              let bedrock =
                id = amazon_bedrock_provider_id
                || id = amazon_bedrock_runtime_provider_id
              in
              let result =
                if bedrock then
                  match validate_bedrock_override provider with
                  | Error e ->
                      Error (Printf.sprintf "model_providers.%s %s" id e)
                  | Ok () -> Ok ()
                else if provider.aws <> None then
                  Error
                    (Printf.sprintf
                       "model_providers.%s: provider aws is only \
                        supported for `amazon-bedrock` or \
                        `amazon-bedrock-runtime`"
                       id)
                else Ok ()
              in
              let result =
                match result with
                | Error _ as e -> e
                | Ok () ->
                    if
                      (not bedrock) && id <> gcp_provider_id
                      && id <> openai_provider_id
                      && String.trim provider.name = ""
                    then
                      Error
                        (Printf.sprintf
                           "model_providers.%s: provider name must not \
                            be empty"
                           id)
                    else if id = gcp_provider_id then
                      match validate_gcp_credential_file provider with
                      | Error e ->
                          Error
                            (Printf.sprintf "model_providers.%s: %s" id e)
                      | Ok () -> Ok ()
                    else Ok ()
              in
              (match result with
              | Error _ as e -> e
              | Ok () -> (
                  match validate provider with
                  | Ok () -> go rest
                  | Error e ->
                      Error
                        (Printf.sprintf "model_providers.%s: %s" id e)))
        in
        go decoded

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
  (* http-client chatgpt_hosts.rs verbatim *)
  List.mem host [ "chatgpt.com"; "chat.openai.com"; "chatgpt-staging.com" ]
  || List.exists
       (fun suffix ->
         let n = String.length host and m = String.length suffix in
         n > m && String.sub host (n - m) m = suffix)
       [ ".chatgpt.com"; ".chatgpt-staging.com" ]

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

(* ---------- api provider assembly (lib.rs build_header_map /
   to_api_provider) ---------- *)

type auth_mode =
  | Auth_api_key
  | Auth_chatgpt
  | Auth_chatgpt_auth_tokens
  | Auth_headers
  | Auth_agent_identity
  | Auth_personal_access_token

type api_retry_config = {
  max_attempts : int64;
  base_delay_ms : int;
  retry_429 : bool;
  retry_5xx : bool;
  retry_transport : bool;
}

type api_provider = {
  api_name : string;
  api_base_url : string;
  api_query_params : (string * string) list option;
  api_headers : (string * string) list;
  api_retry : api_retry_config;
  api_stream_idle_timeout_ms : int64;
}

let header_value_valid value =
  String.for_all
    (fun c ->
      let code = Char.code c in
      c = '\t' || (code >= 32 && code <= 126) || code >= 128)
    value

(* HeaderMap insert: names lowercased, later insert replaces,
   invalid name/value pairs skipped (build_header_map). *)
let build_header_map p =
  let insert acc (name, value) =
    if is_token name && header_value_valid value then
      let name = String.lowercase_ascii name in
      (name, value) :: List.filter (fun (n, _) -> n <> name) acc
    else acc
  in
  let headers =
    List.fold_left insert []
      (Option.value p.http_headers ~default:[])
  in
  let headers =
    List.fold_left
      (fun acc (name, var) ->
        match Sys.getenv_opt var with
        | Some value when String.trim value <> "" ->
            insert acc (name, value)
        | _ -> acc)
      headers
      (Option.value p.env_http_headers ~default:[])
  in
  List.rev headers

let to_api_provider p auth_mode =
  let default_base_url =
    match auth_mode with
    | Some
        ( Auth_chatgpt | Auth_chatgpt_auth_tokens | Auth_headers
        | Auth_agent_identity | Auth_personal_access_token ) ->
        chatgpt_codex_base_url
    | Some Auth_api_key | None -> "https://api.openai.com/v1"
  in
  let headers = build_header_map p in
  let headers =
    match read_managed_residency_requirement () with
    | None -> headers
    | Some requirement ->
        (* managed residency replaces any configured header *)
        (residency_header_name, residency_requirement_to_string requirement)
        :: List.filter
             (fun (name, _) -> name <> residency_header_name)
             headers
  in
  {
    api_name = p.name;
    api_base_url = Option.value p.base_url ~default:default_base_url;
    api_query_params = p.query_params;
    api_headers = List.sort compare headers;
    api_retry =
      {
        max_attempts = request_max_retries p;
        base_delay_ms = 200;
        retry_429 = false;
        retry_5xx = true;
        retry_transport = true;
      };
    api_stream_idle_timeout_ms = stream_idle_timeout_ms p;
  }

(* ModelProviderAuthInfo::refresh_interval: 0 disables proactive
   refresh. *)
let auth_refresh_interval (auth : model_provider_auth_info) =
  if auth.refresh_interval_ms = 0L then None
  else Some auth.refresh_interval_ms

(* Serialize back to a TOML value (serde shape): Option fields are
   omitted when None in TOML output, booleans/wire_api always
   present, include_internal_metadata and capabilities
   tool_search_fallback are serde-skip and never emitted. *)
let provider_to_toml_value p =
  let opt_string key = function
    | None -> []
    | Some value -> [ (key, T.String value) ]
  in
  let opt_int key = function
    | None -> []
    | Some value -> [ (key, T.Integer value) ]
  in
  let string_map key = function
    | None -> []
    | Some entries ->
        (* HashMap cannot carry a duplicate key: last wins *)
        let deduped =
          List.fold_left
            (fun acc (k, v) ->
              if List.mem_assoc k acc then
                List.map
                  (fun (k', v') -> if k' = k then (k, v) else (k', v'))
                  acc
              else acc @ [ (k, v) ])
            [] entries
        in
        [
          ( key,
            T.Table (List.map (fun (k, v) -> (k, T.String v)) deduped) );
        ]
  in
  let delivery_value = function
    | Header { name; scheme } ->
        T.Table
          [
            ("kind", T.String "header");
            ("name", T.String name);
            ("scheme", T.String scheme);
          ]
    | Cookie { name } ->
        T.Table [ ("kind", T.String "cookie"); ("name", T.String name) ]
  in
  let credential_export_value (c : credential_export_config) =
    T.Table
      [
        ("command", T.String c.command);
        ("args", T.Array (List.map (fun a -> T.String a) c.args));
        ("timeout_ms", T.Integer c.timeout_ms);
      ]
  in
  let gateway_value = function
    | Oauth settings ->
        T.Table
          ([
             ("authorization_url", T.String settings.authorization_url);
             ("token_url", T.String settings.token_url);
             ("client_id", T.String settings.client_id);
             ( "scopes",
               T.Array (List.map (fun s -> T.String s) settings.scopes) );
             ("delivery", delivery_value settings.delivery);
           ]
          @ opt_string "device_authorization_url"
              settings.device_authorization_url
          @ opt_string "resource" settings.resource
          @ (match settings.redirect_port with
            | None -> []
            | Some port -> [ ("redirect_port", T.Integer (Int64.of_int port)) ])
          @
          if settings.credentials_store = File then
            [ ("credentials_store", T.String "file") ]
          else [])
    | Export { credential_export; delivery; _ } ->
        T.Table
          [
            ("credential_export", credential_export_value credential_export);
            ("delivery", delivery_value delivery);
          ]
  in
  T.Table
    ([ ("name", T.String p.name) ]
    @ opt_string "base_url" p.base_url
    @ opt_string "model_catalog_url" p.model_catalog_url
    @ opt_string "usage_url" p.usage_url
    @ opt_string "env_key" p.env_key
    @ opt_string "env_key_instructions" p.env_key_instructions
    @ opt_string "experimental_bearer_token" p.experimental_bearer_token
    @ (match p.auth with
      | None -> []
      | Some auth ->
          [
            ( "auth",
              T.Table
                ([
                   ("command", T.String auth.command);
                   ( "args",
                     T.Array (List.map (fun a -> T.String a) auth.args) );
                   ("timeout_ms", T.Integer auth.timeout_ms);
                   ( "refresh_interval_ms",
                     T.Integer auth.refresh_interval_ms );
                 ]
                @ opt_string "cwd" auth.cwd) );
          ])
    @ (match p.gateway_oauth with
      | None -> []
      | Some config -> [ ("gateway_oauth", gateway_value config) ])
    @ (match p.aws with
      | None -> []
      | Some aws ->
          [
            ( "aws",
              T.Table
                (opt_string "profile" aws.profile
                @ opt_string "region" aws.region
                @ (match aws.credential_export with
                  | None -> []
                  | Some c ->
                      [ ("credential_export", credential_export_value c) ])
                @
                match aws.auth_refresh with
                | None -> []
                | Some c ->
                    [
                      ( "auth_refresh",
                        credential_export_value
                          {
                            command = c.command;
                            args = c.args;
                            timeout_ms = c.timeout_ms;
                          } );
                    ]) );
          ])
    @ opt_string "project_id" p.project_id
    @ opt_string "location" p.location
    @ opt_string "credential_file" p.credential_file
    @ [ ("wire_api", T.String (wire_api_to_string p.wire_api)) ]
    @ (match p.capabilities with
      | None -> []
      | Some caps ->
          [
            ( "capabilities",
              T.Table
                ((match caps.cyber_access_programs with
                 | None -> []
                 | Some v -> [ ("cyber_access_programs", T.Boolean v) ])
                @ (match caps.external_web_access with
                  | None -> []
                  | Some v -> [ ("external_web_access", T.Boolean v) ])
                @
                match caps.remote_compaction with
                | None -> []
                | Some Unsupported ->
                    [ ("remote_compaction", T.String "unsupported") ]
                | Some V2 -> [ ("remote_compaction", T.String "v2") ]) );
          ])
    @ string_map "query_params" p.query_params
    @ string_map "http_headers" p.http_headers
    @ string_map "env_http_headers" p.env_http_headers
    @ opt_int "request_max_retries" p.request_max_retries
    @ opt_int "stream_max_retries" p.stream_max_retries
    @ opt_int "stream_idle_timeout_ms" p.stream_idle_timeout_ms
    @ opt_int "websocket_connect_timeout_ms" p.websocket_connect_timeout_ms
    @ [
        ("requires_openai_auth", T.Boolean p.requires_openai_auth);
        ("supports_websockets", T.Boolean p.supports_websockets);
        ( "supports_standalone_web_search",
          T.Boolean p.supports_standalone_web_search );
      ])
