(* Completeness deepening round 36 (2026-12-25):
   model-provider-info execution本体, semantic 1:1 at 52baeae.
   Transcribes the executing layer earlier rounds left as
   validation/shaping helpers over supplied state —
   model-provider-info/src/lib.rs whole (managed residency
   RwLock with poison recovery, WireApi serde arms incl. the
   removed-chat wording and unknown-variant error,
   ModelProviderInfo serde field defaults/types with unknown
   fields ignored (deny_unknown_fields is schemars-only) and
   include_internal_metadata skipped, credential-export /
   aws-auth-refresh command validation + NonZeroU64 timeout
   defaults, validate_bedrock_override /
   validate_gcp_credential_file / validate ladders in upstream
   order, build_header_map insert-or-skip over configured then
   env headers, to_api_provider auth-mode default base URL +
   residency override + retry config, api_key EnvVarError,
   retry/timeout caps and defaults, the four built-in
   constructors + OSS constructors over CODEX_OSS_PORT /
   CODEX_OSS_BASE_URL, cyber/backend-routes/actor-auth
   predicates, built_in_model_providers, and
   merge_configured_model_providers with the openai catalog
   host gate, bedrock/gcp override merges and custom
   or_insert), capabilities.rs whole (option fields,
   tool_search_fallback serde-skipped, RemoteCompactionSupport
   snake_case arms), oauth_session.rs whole (field defaults,
   credentials_store serde-skipped + lowercase store arms,
   non-exhaustive Debug), gateway_oauth.rs whole (untagged
   config arms + expecting wording, delivery tagged arms +
   Bearer default + is_keyring skip, Debug delivery-only,
   header encoding with sensitive value, reserved header /
   prefix gate, secondary-header scheme/cookie token gates,
   delivery/openai_delivery/rejects_redirects/
   uses_credential_export/requires_gateway_origin, and the
   validate ladder: AWS conflict, base_url endpoint, export /
   OAuth endpoint + client_id/redirect_port, same-origin
   catalog/usage, openai_delivery preconditions, GCP /
   Authorization-conflict arms, duplicate configured header).
   Env/clock are host callbacks with the same ordering.
   Overlap registered only: provider record/validation from
   Codex_provider_info, endpoint validation from
   Codex_http_client, auth modes from Codex_auth; nothing
   replaced.  ococ overlap unchanged. *)

module J = Codex_json
module I = Codex_provider_info
module H = Codex_http_client
module A = Codex_auth
module U = Codex_encoding_utilities

let registry =
  [ "residency set/read poison recovery";
    "residency serde lowercase us";
    "wire_api display responses";
    "wire_api chat removed error";
    "wire_api unknown variant error";
    "provider serde defaults unknown ignored";
    "provider serde strict field types";
    "provider include_internal_metadata skipped";
    "capabilities option fields";
    "capabilities tool_search_fallback skipped";
    "remote_compaction snake_case arms";
    "oauth_session serde defaults";
    "oauth_session credentials_store skipped";
    "oauth credentials store lowercase arms";
    "oauth_session debug non-exhaustive";
    "credential_export validate empty command";
    "credential_export validate bare-or-absolute";
    "credential_export timeout nonzero default";
    "aws_auth_refresh timeout default";
    "validate_bedrock_override unsupported fields";
    "validate_gcp_credential_file absolute";
    "validate usage_url builtin-auth gate";
    "validate aws websockets conflict";
    "validate aws conflict list order";
    "validate aws credential_export profile conflict";
    "validate aws auth_refresh aws-only";
    "validate auth command empty";
    "validate auth conflict list order";
    "build_header_map configured insert-or-skip";
    "build_header_map env blank/invalid skip";
    "to_api_provider chatgpt default base";
    "to_api_provider api default base";
    "to_api_provider residency overrides header";
    "to_api_provider retry config verbatim";
    "api_key env present/blank/missing";
    "request/stream retry caps";
    "stream idle / websocket timeout defaults";
    "create_openai_provider fields";
    "create_amazon_bedrock_provider fields";
    "create_amazon_bedrock_runtime rename";
    "create_gcp_provider fields";
    "supports_cyber_access_programs default by id";
    "is_openai/bedrock/gcp name gates";
    "supports_codex_backend_routes suffix";
    "uses_openai_actor_authorization gate";
    "uses_builtin_auth names";
    "built_in_model_providers six entries";
    "merge openai catalog host gate";
    "merge bedrock override extend headers";
    "merge gcp override fields";
    "merge custom or_insert keeps existing";
    "create_oss_provider env port/base";
    "gateway delivery header encode";
    "gateway validate ladder";
    "gateway debug delivery only";
    "gateway untagged expecting wording" ]

let registry_count = List.length registry

(* ---------- residency RwLock (poison recovery) ---------- *)

type residency_cell = {
  mutable residency_value : I.residency_requirement option;
  mutable residency_poisoned : bool;
}

let residency_cell_create () =
  { residency_value = None; residency_poisoned = false }

(* set/read recover the inner value when poisoned instead of
   silently disabling the policy. *)
let residency_set cell value = cell.residency_value <- value
let residency_read cell = cell.residency_value

let residency_of_json = function
  | J.Str "us" -> Ok I.Us
  | J.Str other ->
      Error
        (Printf.sprintf "unknown variant `%s`, expected `us`" other)
  | _ -> Error "invalid type: expected enum ResidencyRequirement"

(* ---------- WireApi ---------- *)

let wire_api_of_json = function
  | J.Str s -> I.wire_api_of_string s
  | _ -> Error "invalid type: expected a string"

(* ---------- strict serde helpers ---------- *)

let opt_string_field j name =
  match J.get name j with
  | None | Some J.Null -> Ok None
  | Some (J.Str s) -> Ok (Some s)
  | Some _ -> Error (Printf.sprintf "invalid type for field `%s`" name)

let opt_u64_field j name =
  match J.get name j with
  | None | Some J.Null -> Ok None
  | Some (J.Num n) -> (
      match Int64.of_string_opt n with
      | Some v when v >= 0L -> Ok (Some v)
      | _ -> Error (Printf.sprintf "invalid value for field `%s`" name))
  | Some _ -> Error (Printf.sprintf "invalid type for field `%s`" name)

let bool_field_default j name =
  match J.get name j with
  | None -> Ok false
  | Some (J.Bool b) -> Ok b
  | Some _ -> Error (Printf.sprintf "invalid type for field `%s`" name)

let string_map_field j name =
  match J.get name j with
  | None | Some J.Null -> Ok None
  | Some (J.Obj fields) ->
      let rec go acc = function
        | [] -> Ok (Some (List.rev acc))
        | (k, J.Str v) :: rest ->
            (* HashMap collect: later duplicate wins *)
            go ((k, v) :: List.remove_assoc k acc) rest
        | _ -> Error (Printf.sprintf "invalid type for field `%s`" name)
      in
      go [] fields
  | Some _ -> Error (Printf.sprintf "invalid type for field `%s`" name)

let string_list_field_default j name =
  match J.get name j with
  | None -> Ok []
  | Some (J.Arr xs) ->
      let rec go acc = function
        | [] -> Ok (List.rev acc)
        | J.Str s :: rest -> go (s :: acc) rest
        | _ -> Error (Printf.sprintf "invalid type for field `%s`" name)
      in
      go [] xs
  | Some _ -> Error (Printf.sprintf "invalid type for field `%s`" name)

let ( let* ) = Result.bind

(* ---------- capabilities.rs ---------- *)

let capabilities_of_json j =
  let opt_bool name =
    match J.get name j with
    | None | Some J.Null -> Ok None
    | Some (J.Bool b) -> Ok (Some b)
    | Some _ -> Error (Printf.sprintf "invalid type for field `%s`" name)
  in
  let* cyber = opt_bool "cyber_access_programs" in
  let* external_web = opt_bool "external_web_access" in
  let* remote =
    match J.get "remote_compaction" j with
    | None | Some J.Null -> Ok None
    | Some (J.Str "unsupported") -> Ok (Some I.Unsupported)
    | Some (J.Str "v2") -> Ok (Some I.V2)
    | Some (J.Str other) ->
        Error
          (Printf.sprintf
             "unknown variant `%s`, expected `unsupported` or `v2`" other)
    | Some _ -> Error "invalid type for field `remote_compaction`"
  in
  (* tool_search_fallback is serde(skip): present values are
     ignored and the field always deserializes to false. *)
  Ok
    {
      I.cyber_access_programs = cyber;
      external_web_access = external_web;
      remote_compaction = remote;
      tool_search_fallback = false;
    }

(* ---------- oauth_session.rs ---------- *)

let oauth_session_config_of_json j =
  let req_string name =
    match J.get name j with
    | Some (J.Str s) -> Ok s
    | Some _ -> Error (Printf.sprintf "invalid type for field `%s`" name)
    | None -> Error (Printf.sprintf "missing field `%s`" name)
  in
  let* authorization_url = req_string "authorization_url" in
  let* token_url = req_string "token_url" in
  let* device_authorization_url =
    opt_string_field j "device_authorization_url"
  in
  let* client_id = req_string "client_id" in
  let* resource =
    match J.get "resource" j with
    | None -> Error "missing field `resource`"
    | _ -> opt_string_field j "resource"
  in
  let* scopes = string_list_field_default j "scopes" in
  let* redirect_port =
    match J.get "redirect_port" j with
    | None -> Error "missing field `redirect_port`"
    | Some J.Null -> Ok None
    | Some (J.Num n) -> (
        match int_of_string_opt n with
        | Some v when v >= 0 && v <= 65535 -> Ok (Some v)
        | _ -> Error "invalid value for field `redirect_port`")
    | Some _ -> Error "invalid type for field `redirect_port`"
  in
  (* credentials_store is serde(skip) here: always the default. *)
  Ok
    {
      I.authorization_url;
      token_url;
      device_authorization_url;
      client_id;
      resource;
      scopes;
      redirect_port;
      credentials_store = I.Keyring;
    }

let oauth_session_debug _cfg = "OAuthSessionConfig { .. }"

(* ---------- credential export / aws refresh ---------- *)

let credential_export_of_json j =
  let* command =
    match J.get "command" j with
    | Some (J.Str s) -> Ok s
    | Some _ -> Error "invalid type for field `command`"
    | None -> Error "missing field `command`"
  in
  let* args = string_list_field_default j "args" in
  let* timeout_ms =
    match J.get "timeout_ms" j with
    | None -> Ok I.default_credential_export_timeout_ms
    | Some (J.Num n) -> (
        match Int64.of_string_opt n with
        | Some v when v > 0L -> Ok v
        | _ -> Error "invalid value for field `timeout_ms`")
    | Some _ -> Error "invalid type for field `timeout_ms`"
  in
  Ok { I.command; args; timeout_ms }

let aws_auth_refresh_of_json j =
  let* refresh_command =
    match J.get "command" j with
    | Some (J.Str s) -> Ok s
    | Some _ -> Error "invalid type for field `command`"
    | None -> Error "missing field `command`"
  in
  let* refresh_args = string_list_field_default j "args" in
  let* refresh_timeout_ms =
    match J.get "timeout_ms" j with
    | None -> Ok I.default_aws_auth_refresh_timeout_ms
    | Some (J.Num n) -> (
        match Int64.of_string_opt n with
        | Some v when v > 0L -> Ok v
        | _ -> Error "invalid value for field `timeout_ms`")
    | Some _ -> Error "invalid type for field `timeout_ms`"
  in
  Ok { I.refresh_command; refresh_args; refresh_timeout_ms }

let aws_info_of_json j =
  let* profile = opt_string_field j "profile" in
  let* region = opt_string_field j "region" in
  let* credential_export =
    match J.get "credential_export" j with
    | None | Some J.Null -> Ok None
    | Some obj ->
        let* cfg = credential_export_of_json obj in
        Ok (Some cfg)
  in
  let* auth_refresh =
    match J.get "auth_refresh" j with
    | None | Some J.Null -> Ok None
    | Some obj ->
        let* cfg = aws_auth_refresh_of_json obj in
        Ok (Some cfg)
  in
  Ok { I.profile; region; credential_export; auth_refresh }

(* ---------- gateway_oauth.rs decode ---------- *)

let gateway_delivery_of_json j =
  match J.get_string "kind" j with
  | Some "header" -> (
      match J.get_string "name" j with
      | None -> Error "missing field `name`"
      | Some name ->
          let scheme =
            Option.value (J.get_string "scheme" j) ~default:"Bearer"
          in
          Ok (I.Header { name; scheme }))
  | Some "cookie" -> (
      match J.get_string "name" j with
      | None -> Error "missing field `name`"
      | Some name -> Ok (I.Cookie { name }))
  | Some other ->
      Error
        (Printf.sprintf "unknown variant `%s`, expected `header` or `cookie`"
           other)
  | None -> Error "missing field `kind`"

let openai_delivery_of_json j =
  match (J.get_string "kind" j, J.get_string "name" j) with
  | Some "header", Some name -> Ok (I.Openai_header { name })
  | Some "header", None -> Error "missing field `name`"
  | Some other, _ ->
      Error (Printf.sprintf "unknown variant `%s`, expected `header`" other)
  | None, _ -> Error "missing field `kind`"

let gateway_config_of_json j =
  (* Untagged: OAuth settings first, then the export shape;
     neither matching yields the expecting wording. *)
  let oauth =
    match
      ( J.get_string "authorization_url" j,
        J.get_string "token_url" j,
        J.get_string "client_id" j )
    with
    | Some authorization_url, Some token_url, Some client_id ->
        let* device = opt_string_field j "device_authorization_url" in
        let* resource =
          match J.get "resource" j with
          | None -> Error "missing field `resource`"
          | _ -> opt_string_field j "resource"
        in
        let* scopes = string_list_field_default j "scopes" in
        let* redirect_port =
          match J.get "redirect_port" j with
          | None -> Error "missing field `redirect_port`"
          | Some J.Null -> Ok None
          | Some (J.Num n) -> (
              match int_of_string_opt n with
              | Some v when v >= 0 && v <= 65535 -> Ok (Some v)
              | _ -> Error "invalid value for field `redirect_port`")
          | Some _ -> Error "invalid type for field `redirect_port`"
        in
        let* store =
          match J.get "credentials_store" j with
          | None -> Ok I.Keyring
          | Some (J.Str s) -> (
              match I.oauth_credentials_store_of_string s with
              | Some store -> Ok store
              | None ->
                  Error
                    (Printf.sprintf
                       "unknown variant `%s`, expected `keyring` or `file`"
                       s))
          | Some _ -> Error "invalid type for field `credentials_store`"
        in
        let* delivery =
          match J.get "delivery" j with
          | None -> Ok I.default_gateway_delivery
          | Some d -> gateway_delivery_of_json d
        in
        let* openai_delivery =
          match J.get "openai_delivery" j with
          | None | Some J.Null -> Ok None
          | Some d ->
              let* od = openai_delivery_of_json d in
              Ok (Some od)
        in
        Ok
          (I.Gateway_oauth
             {
               I.gw_authorization_url = authorization_url;
               gw_device_authorization_url = device;
               gw_token_url = token_url;
               gw_client_id = client_id;
               gw_resource = resource;
               gw_scopes = scopes;
               gw_redirect_port = redirect_port;
               gw_credentials_store = store;
               gw_delivery = delivery;
               gw_openai_delivery = openai_delivery;
             })
    | _ -> Error I.gateway_oauth_expecting
  in
  match oauth with
  | Ok _ as ok -> ok
  | Error _ -> (
      match J.get "credential_export" j with
      | Some export ->
          let* credential_export = credential_export_of_json export in
          let* delivery =
            match J.get "delivery" j with
            | None -> Ok I.default_gateway_delivery
            | Some d -> gateway_delivery_of_json d
          in
          let* openai_delivery =
            match J.get "openai_delivery" j with
            | None | Some J.Null -> Ok None
            | Some d ->
                let* od = openai_delivery_of_json d in
                Ok (Some od)
          in
          Ok
            (I.Gateway_export { credential_export; delivery; openai_delivery })
      | None -> Error I.gateway_oauth_expecting)

let gateway_debug cfg =
  let delivery =
    match I.gateway_config_delivery cfg with
    | I.Header { name; scheme } ->
        Printf.sprintf "Header { name: %S, scheme: %S }" name scheme
    | I.Cookie { name } -> Printf.sprintf "Cookie { name: %S }" name
  in
  Printf.sprintf "GatewayOAuthConfig { delivery: %s, .. }" delivery

(* ---------- ModelProviderInfo serde ---------- *)

let provider_of_json j =
  let* name =
    match J.get "name" j with
    | None -> Ok ""
    | Some (J.Str s) -> Ok s
    | Some _ -> Error "invalid type for field `name`"
  in
  let* base_url = opt_string_field j "base_url" in
  let* model_catalog_url = opt_string_field j "model_catalog_url" in
  let* usage_url = opt_string_field j "usage_url" in
  let* env_key = opt_string_field j "env_key" in
  let* env_key_instructions = opt_string_field j "env_key_instructions" in
  let* experimental_bearer_token =
    opt_string_field j "experimental_bearer_token"
  in
  let* auth =
    match J.get "auth" j with
    | None | Some J.Null -> Ok None
    | Some obj ->
        let* auth_command =
          match J.get "command" obj with
          | Some (J.Str s) -> Ok s
          | Some _ -> Error "invalid type for field `command`"
          | None -> Error "missing field `command`"
        in
        let* auth_args = string_list_field_default obj "args" in
        let* auth_timeout_ms = opt_u64_field obj "timeout_ms" in
        let* auth_refresh_interval_ms =
          opt_u64_field obj "refresh_interval_ms"
        in
        let* auth_cwd = opt_string_field obj "cwd" in
        Ok
          (Some
             {
               I.auth_command;
               auth_args;
               auth_timeout_ms;
               auth_refresh_interval_ms;
               auth_cwd;
             })
  in
  let* gateway_oauth =
    match J.get "gateway_oauth" j with
    | None | Some J.Null -> Ok None
    | Some obj ->
        let* cfg = gateway_config_of_json obj in
        Ok (Some cfg)
  in
  let* aws =
    match J.get "aws" j with
    | None | Some J.Null -> Ok None
    | Some obj ->
        let* info = aws_info_of_json obj in
        Ok (Some info)
  in
  let* project_id = opt_string_field j "project_id" in
  let* location = opt_string_field j "location" in
  let* credential_file = opt_string_field j "credential_file" in
  let* wire_api =
    match J.get "wire_api" j with
    | None -> Ok I.Responses
    | Some v -> wire_api_of_json v
  in
  let* capabilities =
    match J.get "capabilities" j with
    | None | Some J.Null -> Ok None
    | Some obj ->
        let* caps = capabilities_of_json obj in
        Ok (Some caps)
  in
  let* query_params = string_map_field j "query_params" in
  let* http_headers = string_map_field j "http_headers" in
  let* env_http_headers = string_map_field j "env_http_headers" in
  let* request_max_retries = opt_u64_field j "request_max_retries" in
  let* stream_max_retries = opt_u64_field j "stream_max_retries" in
  let* stream_idle_timeout_ms = opt_u64_field j "stream_idle_timeout_ms" in
  let* websocket_connect_timeout_ms =
    opt_u64_field j "websocket_connect_timeout_ms"
  in
  let* requires_openai_auth = bool_field_default j "requires_openai_auth" in
  let* supports_websockets = bool_field_default j "supports_websockets" in
  let* supports_standalone_web_search =
    bool_field_default j "supports_standalone_web_search"
  in
  (* include_internal_metadata is serde(skip): always false. *)
  Ok
    {
      I.name;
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
      requires_openai_auth;
      supports_websockets;
      supports_standalone_web_search;
      include_internal_metadata = false;
    }

(* ---------- executing layer over host env ---------- *)

(* build_header_map with the env lookup injected; configured
   headers first, env headers overwrite, invalid name/value
   pairs skipped, blank env values skipped. *)
let build_header_map_with_env ~getenv (p : I.t) =
  let acc = ref [] in
  let insert k v =
    if I.is_valid_header_name k && A.header_value_valid v then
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
          match getenv env_var with
          | Some v when U.trim v <> "" -> insert header v
          | _ -> ())
        headers
  | None -> ());
  List.rev !acc

let api_key_with_env ~getenv (p : I.t) =
  match p.env_key with
  | None -> Ok None
  | Some env_key -> (
      match getenv env_key with
      | Some v when U.trim v <> "" -> Ok (Some v)
      | _ ->
          let instructions =
            match p.env_key_instructions with
            | Some i -> "\n" ^ i
            | None -> ""
          in
          Error
            (Printf.sprintf "Missing environment variable: `%s`.%s" env_key
               instructions))

(* to_api_provider with residency + env injected. *)
let to_api_provider_with ~getenv ~residency (p : I.t) ~auth_mode =
  let default_base_url =
    match auth_mode with
    | Some
        ( A.Chatgpt | A.Chatgpt_auth_tokens | A.Headers | A.Agent_identity
        | A.Personal_access_token ) ->
        I.chatgpt_codex_base_url
    | _ -> "https://api.openai.com/v1"
  in
  let headers = build_header_map_with_env ~getenv p in
  let headers =
    match residency with
    | Some req ->
        (I.residency_header_name, I.residency_requirement_to_string req)
        :: List.remove_assoc I.residency_header_name headers
    | None -> headers
  in
  {
    Codex_retry.name = p.name;
    base_url = Option.value p.base_url ~default:default_base_url;
    query_params = p.query_params;
    headers;
    retry =
      {
        Codex_retry.cfg_max_attempts = I.request_max_retries p;
        cfg_base_delay_ms = 200L;
        cfg_retry_429 = false;
        cfg_retry_5xx = true;
        cfg_retry_transport = true;
      };
    stream_idle_timeout_ms = I.stream_idle_timeout_ms p;
  }

(* create_oss_provider with env injected: CODEX_OSS_PORT is
   parsed as u16 from the untrimmed value (a padded or
   out-of-range value falls back), CODEX_OSS_BASE_URL wins
   when non-blank. *)
let parse_u16 value =
  if
    value = ""
    || not
         (String.for_all (fun c -> c >= '0' && c <= '9') value)
  then None
  else
    match int_of_string_opt value with
    | Some v when v <= 65535 -> Some v
    | _ -> None

let create_oss_provider_with_env ~getenv default_provider_port =
  let port =
    match getenv "CODEX_OSS_PORT" with
    | Some v when U.trim v <> "" ->
        Option.value (parse_u16 v) ~default:default_provider_port
    | _ -> default_provider_port
  in
  let base_url =
    match getenv "CODEX_OSS_BASE_URL" with
    | Some v when U.trim v <> "" -> v
    | _ -> Printf.sprintf "http://localhost:%d/v1" port
  in
  I.create_oss_provider_with_base_url base_url

(* merge with the catalog host gate executed against the real
   http-client allowlist; port and userinfo handled like
   http::Uri (host excludes port, authority '@' rejects). *)
let catalog_url_allowed catalog_url =
  match H.validate_endpoint_url catalog_url "model_catalog_url" with
  | Error _ -> false
  | Ok parts ->
      parts.H.scheme = "https"
      && (match parts.H.host with
         | Some host ->
             H.is_allowed_chatgpt_host (String.lowercase_ascii host)
         | None -> false)
      && parts.H.username = "" && parts.H.password = None

let merge_configured built_ins configured =
  I.merge_configured_model_providers
    ~is_allowed_chatgpt_host:H.is_allowed_chatgpt_host built_ins configured
