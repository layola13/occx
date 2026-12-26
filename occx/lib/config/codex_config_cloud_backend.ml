(* Cloud backend semantics for config: the backend-client and
   cloud-client slices that feed cloud-delivered config /
   requirements, plus the generated OpenAPI bundle models they
   carry (round 8, T1 config line).

   Upstream correspondence (baseline 52baeae):
   - codex-backend-openapi-models/src/models/{config_bundle_response,
     delivered_config_toml,delivered_requirements_toml,
     delivered_managed_layers,delivered_toml_fragment,
     config_file_response}.rs: generated serde shapes, transcribed
     field-for-field incl. double_option (missing vs null vs value)
     and skip_serializing_if.
   - backend-client/src/lib.rs + types.rs (config-relevant exports:
     ConfigBundleResponse re-exports, AccountsCheckResponse /
     AccountEntry + inventory_complete deserialize, CodexUserSettings-
     Response, CodexWorkspaceMessage(s)Response, VoiceSettings) and
     client.rs config slice (PathStyle, with_http normalization,
     constructors/redirect policy, headers assembly, with_bearer_
     token fedramp-claim decision, RequestError/DeleteRequestError,
     exec_bootstrap_get proxy-fallback decision, decode_json wording,
     get_config_bundle / get_accounts_check / get_user_settings /
     list_workspace_messages URL + sequencing).  The rest of
     backend-client (rate limits, usage, analytics, profile, ...)
     is the provider track's codex_backend; only the config /
     discovery surface is duplicated here as decision logic.
   - cloud-config/src/backend.rs fragment converters by their
     upstream names (config_fragment_from_delivered /
     requirements_fragment_from_delivered) and the managed_layers
     drop in bundle_from_response.
   - cloud-client/src/{environments,prewarm,types}.rs config slice:
     SavedEnvironment catalog (filter/pagination/dedup), environment
     file preview guard, EnvironmentSelection / ProjectEnvironment
     (redacted Debug), prewarm managed-environment mapping + wire
     tags, Credentials header guard, Error wording for the
     environment/config variants.  Cloud thread discovery/turns/
     history/realtime stay with their owning tracks.

   Reuse (iron rule): JSON value/parser/printer and the bundle model
   from Codex_config_cloud_bundle_delivery (itself following ococ lib/json.ml value
   shape); trim from Codex_config_path_and_shell_env; is_runtime_auth_denial
   from Codex_config_callback_boundaries; "chatgpt-account-id" spelling as in
   ococ lib/runner_provider.ml / Codex_config_model_provider.
   New code only where upstream semantics have no ococ counterpart:
   double_option serde, accounts/check map-form inventory logic,
   catalog filtering, prewarm wire mapping -- none exist in ococ
   (opencode has no cloud config bundle / managed environments).
   Real network execution is NOT performed: transport, auth header
   application and proxy routing are injected callbacks, and only
   the wiring order / decision logic is transcribed. *)

module C = Codex_config_cloud_bundle_delivery
module LT = Codex_config_path_and_shell_env
module Inj = Codex_config_callback_boundaries

(* ---------- per-module checklist (打勾清单) ---------- *)

type coverage_entry = {
  upstream_path : string;
  upstream_lines : int;
  occx_symbol : string;
  status : string; (* "done" | "decision-only" | "other-track" *)
}

let cloud_backend_coverage =
  [
    { upstream_path = "cloud-config/src/lib.rs"; upstream_lines = 35;
      occx_symbol = "Codex_config_cloud_bundle_delivery (exports) + this module";
      status = "done" };
    { upstream_path = "cloud-config/src/backend.rs"; upstream_lines = 207;
      occx_symbol = "Codex_config_cloud_bundle_delivery + config_fragment_from_delivered";
      status = "done" };
    { upstream_path = "cloud-config/src/bundle_loader.rs";
      upstream_lines = 344; occx_symbol = "Codex_config_cloud_bundle_delivery";
      status = "done" };
    { upstream_path = "cloud-config/src/cache.rs"; upstream_lines = 292;
      occx_symbol = "Codex_config_cloud_bundle_delivery"; status = "done" };
    { upstream_path = "cloud-config/src/chatgpt.rs"; upstream_lines = 109;
      occx_symbol = "Codex_config_cloud_bundle_delivery"; status = "done" };
    { upstream_path = "cloud-config/src/config_server.rs";
      upstream_lines = 517; occx_symbol = "Codex_config_cloud_bundle_delivery";
      status = "done" };
    { upstream_path = "cloud-config/src/config_source.rs";
      upstream_lines = 43; occx_symbol = "Codex_config_cloud_bundle_delivery";
      status = "done" };
    { upstream_path = "cloud-config/src/discovery.rs"; upstream_lines = 114;
      occx_symbol = "Codex_config_cloud_bundle_delivery"; status = "done" };
    { upstream_path = "cloud-config/src/metrics.rs"; upstream_lines = 95;
      occx_symbol = "Codex_config_cloud_bundle_delivery"; status = "done" };
    { upstream_path = "cloud-config/src/service.rs"; upstream_lines = 560;
      occx_symbol = "Codex_config_cloud_bundle_delivery"; status = "done" };
    { upstream_path = "cloud-config/src/validation.rs"; upstream_lines = 42;
      occx_symbol = "Codex_config_cloud_bundle_delivery"; status = "done" };
    { upstream_path = "cloud-config/src/*_tests.rs"; upstream_lines = 3081;
      occx_symbol = "codex_config_test checks (reference)";
      status = "decision-only" };
    { upstream_path = "backend-client/src/lib.rs"; upstream_lines = 63;
      occx_symbol = "backend_client_exports"; status = "done" };
    { upstream_path = "backend-client/src/types.rs"; upstream_lines = 393;
      occx_symbol = "accounts_check_of_json et al. (config slice)";
      status = "done" };
    { upstream_path = "backend-client/src/client.rs (config slice)";
      upstream_lines = 1519;
      occx_symbol = "backend_client_* (rest: provider track)";
      status = "decision-only" };
    { upstream_path =
        "codex-backend-openapi-models/src/models/config_*.rs + delivered_*.rs";
      upstream_lines = 221; occx_symbol = "openapi_* models below";
      status = "done" };
    { upstream_path = "cloud-client/src/environments.rs";
      upstream_lines = 151; occx_symbol = "saved_environment_*";
      status = "done" };
    { upstream_path = "cloud-client/src/prewarm.rs"; upstream_lines = 314;
      occx_symbol = "prewarm_* / managed_environment_of_selection";
      status = "decision-only" };
    { upstream_path = "cloud-client/src/types.rs (config slice)";
      upstream_lines = 200; occx_symbol = "cloud_credentials / cloud_error";
      status = "done" };
    { upstream_path = "cloud-client/src/{discovery,turns,history,items,\
                       realtime,activation,transport,wire}.rs";
      upstream_lines = 0; occx_symbol = "owning tracks (not config)";
      status = "other-track" };
  ]

(* backend-client/src/lib.rs pub use list, verbatim order *)
let backend_client_exports =
  [
    "AddCreditsNudgeCreditType"; "ChatgptThreadTurnCosts";
    "ChatgptTurnCost"; "Client"; "DeleteRequestError"; "RequestError";
    "ThreadUsage"; "ThreadUsageBreakdownGroup"; "AnalyticsReport";
    "AnalyticsResponse"; "AccountProfile"; "ProfileIdentity";
    "ProfileInvocation"; "ProfileInvocationKind"; "ProfileMetadata";
    "ProfileStats"; "StatsigBootstrapContext"; "ApiKeyResponseCost";
    "ApiKeyTurnCost"; "ApiKeyTurnCostStatus"; "AccountEntry";
    "AccountsCheckResponse"; "CodexUserSettingsResponse";
    "CodexWorkspaceMessage"; "CodexWorkspaceMessageType";
    "CodexWorkspaceMessagesResponse"; "ConfigBundleResponse";
    "ConsumeRateLimitResetCreditCode";
    "ConsumeRateLimitResetCreditResponse"; "DeliveredConfigToml";
    "DeliveredManagedLayers"; "DeliveredRequirementsToml";
    "DeliveredTomlFragment"; "RateLimitResetCreditDetails";
    "RateLimitResetCreditsDetails"; "RateLimitResetCreditsSummary";
    "RateLimitsWithResetCredits"; "TokenUsageProfile";
    "TokenUsageProfileDailyBucket"; "TokenUsageProfileStats";
    "VoiceOption"; "VoiceSettings"; "PlanLimitBreakdown";
    "PlanLimitDimension"; "PlanLimitHistory"; "PlanLimitPeriod";
    "PlanLimitValue"; "TaskCredits"; "TaskUsage"; "TaskUsageAmounts";
    "TaskUsageGroup"; "TaskUsageResponse"; "TaskUsageStatus";
    "TaskUsageThread"; "analytics_models"; "GatewayOrganizationMessage";
    "GatewayOrganizationMessages";
  ]

(* ---------- small helpers (serde-shaped) ---------- *)

let contains_sub s sub =
  let n = String.length s and m = String.length sub in
  if m = 0 then true
  else begin
    let rec go i =
      if i + m > n then false
      else if String.sub s i m = sub then true
      else go (i + 1)
    in
    go 0
  end

let starts_with s prefix =
  String.length s >= String.length prefix
  && String.sub s 0 (String.length prefix) = prefix

let ends_with s suffix =
  String.length s >= String.length suffix
  && String.sub s (String.length s - String.length suffix)
       (String.length suffix)
     = suffix

let strip_suffix s suffix =
  if ends_with s suffix then
    Some (String.sub s 0 (String.length s - String.length suffix))
  else None

(* http::HeaderValue::from_str acceptance: visible ASCII, space/tab,
   obs-text (>= 0x80); other controls and DEL are rejected. *)
let header_value_valid s =
  let ok = ref true in
  String.iter
    (fun c ->
      let code = Char.code c in
      if not (code = 9 || (code >= 32 && code <> 127)) then ok := false)
    s;
  !ok

(* ---------- OpenAPI generated models ----------
   double_option: field absent -> None; explicit null -> Some None;
   value -> Some (Some v).  skip_serializing_if = "Option::is_none":
   only the absent case is omitted on serialize. *)

type delivered_toml_fragment = {
  fragment_id : string;
  fragment_name : string;
  fragment_contents : string;
}

let delivered_toml_fragment_new id name contents =
  { fragment_id = id; fragment_name = name; fragment_contents = contents }

type delivered_managed_layers = {
  baseline : delivered_toml_fragment list;
  system_overlay : delivered_toml_fragment list;
}

let delivered_managed_layers_new baseline system_overlay =
  { baseline; system_overlay }

type delivered_config_toml = {
  config_enterprise_managed : delivered_toml_fragment list option option;
  config_managed_layers : delivered_managed_layers option option;
}

type delivered_requirements_toml = {
  requirements_enterprise_managed :
    delivered_toml_fragment list option option;
  requirements_managed_layers : delivered_managed_layers option option;
}

type config_bundle_response = {
  bundle_config_toml : delivered_config_toml option option;
  bundle_requirements_toml : delivered_requirements_toml option option;
}

let config_bundle_response_new () =
  { bundle_config_toml = None; bundle_requirements_toml = None }

type config_file_response = {
  file_contents : string option;
  file_sha256 : string option;
  file_updated_at : string option;
  file_updated_by_user_id : string option;
}

let config_file_response_new contents sha256 updated_at updated_by_user_id =
  {
    file_contents = contents;
    file_sha256 = sha256;
    file_updated_at = updated_at;
    file_updated_by_user_id = updated_by_user_id;
  }

(* serde decode over Codex_config_cloud_bundle_delivery.json_value; errors keep the
   serde_json flavour ("missing field `id`", "invalid type: ...")
   closely enough for the differential pass to pin down. *)
type 'a decode_result = ('a, string) result

let field obj name = C.json_get name obj

(* Round 35: serde Unexpected value spelling on the JSON side
   (the TOML side was rounds 33/34); the field suffix is the occx
   convention those rounds kept.  A non-object where a struct is
   expected is the serde struct error, not missing-field/default. *)
let invalid_field value name expected =
  Error
    (Printf.sprintf "invalid type: %s, expected %s for field `%s`"
       (C.json_unexpected value) expected name)

let struct_guard name = function
  | C.Json_object _ -> Ok ()
  | value ->
      Error
        (Printf.sprintf "invalid type: %s, expected struct %s"
           (C.json_unexpected value) name)

let req_string obj name : string decode_result =
  match field obj name with
  | Some (C.Json_string s) -> Ok s
  | Some value -> invalid_field value name "a string"
  | None -> Error (Printf.sprintf "missing field `%s`" name)

let opt_string obj name : string option decode_result =
  match field obj name with
  | None | Some C.Json_null -> Ok None
  | Some (C.Json_string s) -> Ok (Some s)
  | Some value -> invalid_field value name "a string"

let delivered_fragment_of_json value : delivered_toml_fragment decode_result =
  match struct_guard "DeliveredTomlFragment" value with
  | Error e -> Error e
  | Ok () -> (
      match
    (req_string value "id", req_string value "name",
     req_string value "contents")
  with
      | Ok id, Ok name, Ok contents ->
          Ok (delivered_toml_fragment_new id name contents)
      | Error e, _, _ | _, Error e, _ | _, _, Error e -> Error e)

let fragments_of_json_strict value
    : delivered_toml_fragment list decode_result =
  match value with
  | C.Json_array items ->
      let rec go acc = function
        | [] -> Ok (List.rev acc)
        | item :: rest -> (
            match delivered_fragment_of_json item with
            | Ok f -> go (f :: acc) rest
            | Error e -> Error e)
      in
      go [] items
  | value ->
      Error
        (Printf.sprintf "invalid type: %s, expected a sequence"
           (C.json_unexpected value))

let managed_layers_of_json value : delivered_managed_layers decode_result =
  match struct_guard "DeliveredManagedLayers" value with
  | Error e -> Error e
  | Ok () -> (
      match (field value "baseline", field value "system_overlay") with
  | None, _ -> Error "missing field `baseline`"
  | _, None -> Error "missing field `system_overlay`"
  | Some baseline, Some overlay -> (
      match
        (fragments_of_json_strict baseline,
         fragments_of_json_strict overlay)
      with
      | Ok b, Ok o -> Ok (delivered_managed_layers_new b o)
      | Error e, _ | _, Error e -> Error e))

(* double_option field decode *)
let double_option obj name decode : 'a option option decode_result =
  match field obj name with
  | None -> Ok None
  | Some C.Json_null -> Ok (Some None)
  | Some value -> (
      match decode value with
      | Ok v -> Ok (Some (Some v))
      | Error e -> Error e)

let delivered_config_toml_of_json value
    : delivered_config_toml decode_result =
  match struct_guard "DeliveredConfigToml" value with
  | Error e -> Error e
  | Ok () -> (
      match
    ( double_option value "enterprise_managed" fragments_of_json_strict,
      double_option value "managed_layers" managed_layers_of_json )
  with
  | Ok em, Ok ml ->
      Ok { config_enterprise_managed = em; config_managed_layers = ml }
  | Error e, _ | _, Error e -> Error e)

let delivered_requirements_toml_of_json value
    : delivered_requirements_toml decode_result =
  match struct_guard "DeliveredRequirementsToml" value with
  | Error e -> Error e
  | Ok () -> (
      match
    ( double_option value "enterprise_managed" fragments_of_json_strict,
      double_option value "managed_layers" managed_layers_of_json )
  with
  | Ok em, Ok ml ->
      Ok
        {
          requirements_enterprise_managed = em;
          requirements_managed_layers = ml;
        }
  | Error e, _ | _, Error e -> Error e)

let config_bundle_response_of_json value : config_bundle_response decode_result
    =
  match struct_guard "ConfigBundleResponse" value with
  | Error e -> Error e
  | Ok () -> (
      match
    ( double_option value "config_toml" delivered_config_toml_of_json,
      double_option value "requirements_toml"
        delivered_requirements_toml_of_json )
  with
  | Ok ct, Ok rt ->
      Ok { bundle_config_toml = ct; bundle_requirements_toml = rt }
  | Error e, _ | _, Error e -> Error e)

let config_file_response_of_json value : config_file_response decode_result =
  match struct_guard "ConfigFileResponse" value with
  | Error e -> Error e
  | Ok () -> (
      match
    ( opt_string value "contents", opt_string value "sha256",
      opt_string value "updated_at", opt_string value "updated_by_user_id" )
  with
  | Ok c, Ok s, Ok u, Ok by -> Ok (config_file_response_new c s u by)
  | Error e, _, _, _ | _, Error e, _, _ | _, _, Error e, _
  | _, _, _, Error e ->
      Error e)

(* serialize: skip_serializing_if Option::is_none (absent only) *)
let fragment_to_json f =
  C.Json_object
    [
      ("id", C.Json_string f.fragment_id);
      ("name", C.Json_string f.fragment_name);
      ("contents", C.Json_string f.fragment_contents);
    ]

let double_option_to_field name encode = function
  | None -> []
  | Some None -> [ (name, C.Json_null) ]
  | Some (Some v) -> [ (name, encode v) ]

let managed_layers_to_json layers =
  C.Json_object
    [
      ( "baseline",
        C.Json_array (List.map fragment_to_json layers.baseline) );
      ( "system_overlay",
        C.Json_array (List.map fragment_to_json layers.system_overlay) );
    ]

let delivered_config_toml_to_json (v : delivered_config_toml) =
  C.Json_object
    (double_option_to_field "enterprise_managed"
       (fun fs -> C.Json_array (List.map fragment_to_json fs))
       v.config_enterprise_managed
    @ double_option_to_field "managed_layers" managed_layers_to_json
        v.config_managed_layers)

let delivered_requirements_toml_to_json (v : delivered_requirements_toml) =
  C.Json_object
    (double_option_to_field "enterprise_managed"
       (fun fs -> C.Json_array (List.map fragment_to_json fs))
       v.requirements_enterprise_managed
    @ double_option_to_field "managed_layers" managed_layers_to_json
        v.requirements_managed_layers)

let config_bundle_response_to_json (v : config_bundle_response) =
  C.Json_object
    (double_option_to_field "config_toml" delivered_config_toml_to_json
       v.bundle_config_toml
    @ double_option_to_field "requirements_toml"
        delivered_requirements_toml_to_json v.bundle_requirements_toml)

let config_file_response_to_json (v : config_file_response) =
  let opt name = function
    | None -> []
    | Some s -> [ (name, C.Json_string s) ]
  in
  C.Json_object
    (opt "contents" v.file_contents @ opt "sha256" v.file_sha256
   @ opt "updated_at" v.file_updated_at
   @ opt "updated_by_user_id" v.file_updated_by_user_id)

(* cloud-config/src/backend.rs converters, upstream names *)
let config_fragment_from_delivered (f : delivered_toml_fragment)
    : C.cloud_config_fragment =
  { id = f.fragment_id; name = f.fragment_name; contents = f.fragment_contents }

let requirements_fragment_from_delivered (f : delivered_toml_fragment)
    : C.cloud_requirements_fragment =
  { id = f.fragment_id; name = f.fragment_name; contents = f.fragment_contents }

(* bundle_from_response over the full OpenAPI shape.  NOTE upstream:
   managed_layers (baseline/system_overlay) is delivered on the wire
   but dropped here -- only enterprise_managed is consumed, with
   every absent/null layer flattening to the empty list. *)
let bundle_from_openapi_response (response : config_bundle_response)
    : C.cloud_config_bundle =
  let flatten_config = function
    | Some (Some (v : delivered_config_toml)) -> (
        match v.config_enterprise_managed with
        | Some (Some fs) -> fs
        | _ -> [])
    | _ -> []
  in
  let flatten_requirements = function
    | Some (Some (v : delivered_requirements_toml)) -> (
        match v.requirements_enterprise_managed with
        | Some (Some fs) -> fs
        | _ -> [])
    | _ -> []
  in
  {
    config_enterprise_managed =
      List.map config_fragment_from_delivered
        (flatten_config response.bundle_config_toml);
    requirements_enterprise_managed =
      List.map requirements_fragment_from_delivered
        (flatten_requirements response.bundle_requirements_toml);
  }

(* ---------- backend-client/src/client.rs (config slice) ---------- *)

type path_style = Codex_api (* /api/codex/... *) | Chatgpt_api (* /wham/... *)

let path_style_from_base_url base_url =
  if contains_sub base_url "/backend-api" then Chatgpt_api else Codex_api

let path_style_to_string = function
  | Codex_api -> "CodexApi"
  | Chatgpt_api -> "ChatGptApi"

(* Redirect/cookie posture chosen by the constructor:
   new = cloudflare cookies, redirects followed;
   new_without_redirects = cookies, never forwards credentials to a
   redirect destination; for_config_endpoint = no cookies, no
   redirects, no request logging.  All use ClientRouteClass::Api. *)
type backend_client_posture =
  | Posture_default
  | Posture_without_redirects
  | Posture_config_endpoint

type backend_client = {
  client_base_url : string;
  client_path_style : path_style;
  client_user_agent : string option;
  client_chatgpt_account_id : string option;
  client_chatgpt_account_is_fedramp : bool;
  client_config_server_base_url : string option;
  client_posture : backend_client_posture;
  client_auth_present : bool;
  (* Supplied HttpClientFactory facts, preserved verbatim:
     outbound proxy policy spelling, system-proxy fallback
     opt-in, and the network-policy acquire verdict for a URL
     (None = no policy bound).  A denied acquire fails the
     config GETs with RequestError::Policy before any request
     is sent, on the default and the fallback route alike. *)
  client_outbound_proxy_policy : string;
  client_allows_system_proxy_fallback : bool;
  client_network_policy_acquire : (string -> bool) option;
}

(* with_http: trim trailing slashes, then normalize common ChatGPT
   hostnames to include /backend-api so we hit the WHAM paths. *)
let normalize_backend_base_url base_url =
  let rec trim s =
    match strip_suffix s "/" with Some s' -> trim s' | None -> s
  in
  let base_url = trim base_url in
  if
    (starts_with base_url "https://chatgpt.com"
    || starts_with base_url "https://chat.openai.com")
    && not (contains_sub base_url "/backend-api")
  then base_url ^ "/backend-api"
  else base_url

let backend_client_with_http posture base_url =
  let base_url = normalize_backend_base_url base_url in
  {
    client_base_url = base_url;
    client_path_style = path_style_from_base_url base_url;
    client_user_agent = None;
    client_chatgpt_account_id = None;
    client_chatgpt_account_is_fedramp = false;
    client_config_server_base_url = None;
    client_posture = posture;
    client_auth_present = false;
    client_outbound_proxy_policy = "ReqwestDefault";
    client_allows_system_proxy_fallback = false;
    client_network_policy_acquire = None;
  }

let backend_client_new base_url =
  backend_client_with_http Posture_default base_url

(* Client::new(base_url, factory): the supplied factory's
   outbound proxy policy, system-proxy fallback opt-in and
   network policy are preserved on the client, not replaced
   by defaults. *)
let backend_client_new_with_factory base_url ~outbound_proxy_policy
    ~allows_system_proxy_fallback ~network_policy_acquire =
  let client = backend_client_new base_url in
  {
    client with
    client_outbound_proxy_policy = outbound_proxy_policy;
    client_allows_system_proxy_fallback =
      allows_system_proxy_fallback;
    client_network_policy_acquire = network_policy_acquire;
  }

let backend_client_new_without_redirects base_url =
  backend_client_with_http Posture_without_redirects base_url

(* for_config_endpoint: base_url is kept verbatim as the config
   server base (config_bundle_url strips one trailing slash), while
   the client base_url still goes through with_http normalization. *)
let backend_client_for_config_endpoint base_url =
  let client = backend_client_with_http Posture_config_endpoint base_url in
  { client with client_config_server_base_url = Some base_url }

(* from_auth: new + get_codex_user_agent() + auth provider from auth *)
let backend_client_from_auth ~user_agent base_url =
  let client = backend_client_new base_url in
  { client with client_user_agent = Some user_agent; client_auth_present = true }

let backend_client_with_user_agent client ua =
  if header_value_valid ua then { client with client_user_agent = Some ua }
  else client

let backend_client_with_chatgpt_account_id client account_id =
  { client with client_chatgpt_account_id = Some account_id }

let backend_client_with_fedramp_routing_header client =
  { client with client_chatgpt_account_is_fedramp = true }

let backend_client_with_path_style client style =
  { client with client_path_style = style }

(* Debug impl: auth is "<provider>", config_server_base_url is
   hidden by finish_non_exhaustive. *)
let backend_client_debug client =
  Printf.sprintf
    "Client { base_url: %s, auth: \"<provider>\", user_agent: %s, \
     chatgpt_account_id: %s, chatgpt_account_is_fedramp: %b, \
     path_style: %s, .. }"
    (Codex_toml.rust_debug_string client.client_base_url)
    (match client.client_user_agent with
     | Some ua -> Printf.sprintf "Some(%s)" (Codex_toml.rust_debug_string ua)
     | None -> "None")
    (match client.client_chatgpt_account_id with
     | Some id -> Printf.sprintf "Some(%s)" (Codex_toml.rust_debug_string id)
     | None -> "None")
    client.client_chatgpt_account_is_fedramp
    (path_style_to_string client.client_path_style)

(* with_bearer_token decision: custom config servers issue their own
   OAuth tokens, so JWT claim parsing (fedramp routing) is skipped
   for them; a data-error JSON claim failure bails with the verbatim
   message, other parse errors mean an opaque token. *)
type bearer_claim_outcome =
  | Claims_ok of bool (* is_fedramp_account *)
  | Claims_json_data_error
  | Claims_opaque

type bearer_token_decision =
  | Bearer_accepted of bool (* resulting is_fedramp_account *)
  | Bearer_rejected of string

let with_bearer_token_decision client ~token_present ~claims =
  if client.client_config_server_base_url <> None || not token_present then
    Bearer_accepted false
  else
    match claims with
    | Claims_ok fedramp -> Bearer_accepted fedramp
    | Claims_json_data_error ->
        Bearer_rejected "Invalid ChatGPT access token claims"
    | Claims_opaque -> Bearer_accepted false

(* headers assembly order (headers_with): user-agent (or the
   "codex-cli" static), then auth headers applied over it, then
   chatgpt-account-id (only if a valid header value), then
   X-OpenAI-Fedramp: true, then validate_headers.  Auth application
   itself is injected (provider track). *)
let chatgpt_account_id_header = "chatgpt-account-id"
let fedramp_header_name = "X-OpenAI-Fedramp"
let default_user_agent = "codex-cli"

let backend_client_headers client ~auth_headers =
  let headers =
    [
      ( "user-agent",
        match client.client_user_agent with
        | Some ua -> ua
        | None -> default_user_agent );
    ]
  in
  let headers = headers @ auth_headers in
  let headers =
    match client.client_chatgpt_account_id with
    | Some account_id when header_value_valid account_id ->
        headers @ [ (chatgpt_account_id_header, account_id) ]
    | _ -> headers
  in
  if client.client_chatgpt_account_is_fedramp then
    headers @ [ (fedramp_header_name, "true") ]
  else headers

(* RequestError (client.rs) *)
type request_error =
  | Request_policy_denied of string (* NetworkPolicyDenied display *)
  | Request_unexpected_status of {
      method_ : string;
      url : string;
      status : int;
      content_type : string;
      body : string;
      identity_error_code : string option;
    }
  | Request_other of string

let request_error_status = function
  | Request_unexpected_status { status; _ } -> Some status
  | Request_policy_denied _ | Request_other _ -> None

let request_error_is_unauthorized = function
  | Request_unexpected_status { status; body; identity_error_code; _ } ->
      status = 401
      && not
           (Inj.is_runtime_auth_denial ~status ~body ~identity_error_code)
  | Request_policy_denied _ | Request_other _ -> false

let status_reason = function
  | 200 -> "OK"
  | 204 -> "No Content"
  | 400 -> "Bad Request"
  | 401 -> "Unauthorized"
  | 403 -> "Forbidden"
  | 404 -> "Not Found"
  | 429 -> "Too Many Requests"
  | 500 -> "Internal Server Error"
  | _ -> ""

let status_display status =
  match status_reason status with
  | "" -> string_of_int status
  | reason -> Printf.sprintf "%d %s" status reason

let request_error_to_string = function
  | Request_policy_denied message -> message
  | Request_unexpected_status { method_; url; status; content_type; body; _ }
    ->
      Printf.sprintf "%s %s failed: %s; content-type=%s; body=%s" method_ url
        (status_display status) content_type body
  | Request_other message -> message

(* From conversions: AuthError::Policy / HttpError::Policy stay
   Policy; every other variant collapses to Other. *)
type auth_error_kind = Auth_policy of string | Auth_other of string

let request_error_of_auth_error = function
  | Auth_policy message -> Request_policy_denied message
  | Auth_other message -> Request_other message

type http_error_kind =
  | Http_policy of string
  | Http_request of string
  | Http_route of string
  | Http_build of string
  | Http_unsupported_redirect_scheme of string
  | Http_too_many_redirects
  | Http_timeout

let request_error_of_http_error = function
  | Http_policy message -> Request_policy_denied message
  | Http_request message | Http_route message | Http_build message
  | Http_unsupported_redirect_scheme message ->
      Request_other message
  | Http_too_many_redirects -> Request_other "too many redirects"
  | Http_timeout -> Request_other "request timed out"

(* Network-policy acquire gate for the config GETs: a denied
   destination is RequestError::Policy before any request is
   sent (typed denial, never a transport error). *)
let backend_policy_gate client url : (unit, request_error) result =
  match client.client_network_policy_acquire with
  | Some acquire when not (acquire url) ->
      Error
        (Request_policy_denied
           (Inj.network_policy_denied_message Inj.Policy_unavailable))
  | _ -> Ok ()

(* DeleteRequestError: receipt failures contain no request data or
   response body. *)
type delete_request_error =
  | Delete_auth
  | Delete_timeout
  | Delete_transport
  | Delete_unexpected_status of int

(* endpoint URLs (config/discovery slice) *)
let config_bundle_url client =
  match client.client_config_server_base_url with
  | Some base_url ->
      let base_url =
        match strip_suffix base_url "/" with
        | Some stripped -> stripped
        | None -> base_url
      in
      base_url ^ "/codex/config/bundle"
  | None -> (
      match client.client_path_style with
      | Codex_api -> client.client_base_url ^ "/api/codex/config/bundle"
      | Chatgpt_api -> client.client_base_url ^ "/wham/config/bundle")

let accounts_check_url client =
  match client.client_path_style with
  | Codex_api -> client.client_base_url ^ "/api/codex/accounts/check"
  | Chatgpt_api -> client.client_base_url ^ "/wham/accounts/check"

let user_settings_url client =
  match client.client_path_style with
  | Codex_api -> client.client_base_url ^ "/api/codex/settings/user"
  | Chatgpt_api -> client.client_base_url ^ "/wham/settings/user"

let workspace_messages_url client =
  match client.client_path_style with
  | Codex_api -> client.client_base_url ^ "/api/codex/workspace-messages"
  | Chatgpt_api -> client.client_base_url ^ "/wham/workspace-messages"

(* exec_bootstrap_get decision: without system-proxy fallback the
   GET runs once; with it, the complete GET (incl. body) is bounded
   to 5s to leave time for proxy discovery and retry within the
   cloud loader's startup budget, and only connect/timeout/request
   route errors or the 5s timeout itself trigger one retry under
   OutboundProxyPolicy::RespectSystemProxy.  GETs are safe to retry
   after a response timeout. *)
let bootstrap_get_timeout_secs = 5

type bootstrap_first_outcome =
  | Bootstrap_response of (string * string, request_error) result
  | Bootstrap_route_error of [ `Connect | `Timeout | `Request | `Other ]
  | Bootstrap_timed_out

type bootstrap_decision =
  | Bootstrap_return of (string * string, request_error) result
  | Bootstrap_retry_respect_system_proxy

let bootstrap_get_decision ~allows_system_proxy_fallback outcome =
  if not allows_system_proxy_fallback then
    match outcome with
    | Bootstrap_response result -> Bootstrap_return result
    | Bootstrap_route_error _ | Bootstrap_timed_out ->
        Bootstrap_return (Error (Request_other "request failed"))
  else
    match outcome with
    | Bootstrap_response (Ok _ as ok) -> Bootstrap_return ok
    | Bootstrap_response (Error (Request_other _)) ->
        (* downcast to RouteAwareRequestError is the caller's fact;
           see Bootstrap_route_error for the retryable shapes *)
        Bootstrap_return
          (match outcome with
           | Bootstrap_response result -> result
           | _ -> assert false)
    | Bootstrap_response (Error _ as err) -> Bootstrap_return err
    | Bootstrap_route_error (`Connect | `Timeout | `Request) ->
        Bootstrap_retry_respect_system_proxy
    | Bootstrap_route_error `Other ->
        Bootstrap_return (Error (Request_other "request failed"))
    | Bootstrap_timed_out -> Bootstrap_retry_respect_system_proxy

(* decode_json wording *)
let decode_json_error ~url ~content_type ~body ~serde_error =
  Printf.sprintf "Decode error for %s: %s; content-type=%s; body=%s" url
    serde_error content_type body

(* Wiring order for the config GETs over an injected transport.
   transport: method -> url -> extra headers -> (body, content-type)
   or RequestError.  No real network here. *)
type backend_transport =
  string -> string -> (string * string) list ->
  (string * string, request_error) result

let get_config_bundle client ~transport ~auth_headers
    : (config_bundle_response, request_error) result =
  let url = config_bundle_url client in
  let headers = backend_client_headers client ~auth_headers in
  match backend_policy_gate client url with
  | Error e -> Error e
  | Ok () -> (
      match transport "GET" url headers with
  | Error e -> Error e
  | Ok (body, content_type) -> (
      match C.json_parse body with
      | Error serde_error ->
          Error
            (Request_other
               (decode_json_error ~url ~content_type ~body ~serde_error))
      | Ok value -> (
          match config_bundle_response_of_json value with
          | Ok response -> Ok response
          | Error serde_error ->
              Error
                (Request_other
                   (decode_json_error ~url ~content_type ~body ~serde_error)))))

let get_user_settings_headers client ~auth_headers =
  backend_client_headers client ~auth_headers
  @ [ ("cache-control", "no-cache, no-store") ]

let list_workspace_messages_headers client ~auth_headers =
  backend_client_headers client ~auth_headers
  @ [ ("cache-control", "no-store") ]

(* ---------- backend-client/src/types.rs (config slice) ---------- *)

(* CodexUserSettingsResponse: older backend responses omit the
   field, which safely defaults to disabled. *)
type codex_user_settings_response = { commit_attribution_enabled : bool }

let codex_user_settings_default = { commit_attribution_enabled = false }

let codex_user_settings_of_json value
    : codex_user_settings_response decode_result =
  match struct_guard "CodexUserSettingsResponse" value with
  | Error e -> Error e
  | Ok () -> (
      match field value "commit_attribution_enabled" with
      | None -> Ok codex_user_settings_default
      | Some (C.Json_bool b) -> Ok { commit_attribution_enabled = b }
      | Some v ->
          invalid_field v "commit_attribution_enabled" "a boolean")

let get_user_settings client ~transport ~auth_headers
    : (codex_user_settings_response, request_error) result =
  let url = user_settings_url client in
  let headers = get_user_settings_headers client ~auth_headers in
  match transport "GET" url headers with
  | Error e -> Error e
  | Ok (body, content_type) -> (
      match C.json_parse body with
      | Error serde_error ->
          Error
            (Request_other
               (decode_json_error ~url ~content_type ~body ~serde_error))
      | Ok value -> (
          match codex_user_settings_of_json value with
          | Ok settings -> Ok settings
          | Error serde_error ->
              Error
                (Request_other
                   (decode_json_error ~url ~content_type ~body ~serde_error))))

(* CodexWorkspaceMessageType: snake_case, unknown -> Unknown *)
type codex_workspace_message_type =
  | Message_headline
  | Message_announcement
  | Message_unknown

let workspace_message_type_of_string = function
  | "headline" -> Message_headline
  | "announcement" -> Message_announcement
  | _ -> Message_unknown

type codex_workspace_message = {
  message_id : string;
  message_type : codex_workspace_message_type;
  message_body : string;
  message_created_at : string option;
  message_archived_at : string option;
}

type codex_workspace_messages_response = {
  workspace_messages : codex_workspace_message list;
}

let workspace_message_of_json value : codex_workspace_message decode_result =
  match struct_guard "CodexWorkspaceMessage" value with
  | Error e -> Error e
  | Ok () -> (
      match
    ( req_string value "message_id", req_string value "message_type",
      req_string value "message_body", opt_string value "created_at",
      opt_string value "archived_at" )
  with
  | Ok id, Ok ty, Ok body, Ok created, Ok archived ->
      Ok
        {
          message_id = id;
          message_type = workspace_message_type_of_string ty;
          message_body = body;
          message_created_at = created;
          message_archived_at = archived;
        }
  | Error e, _, _, _, _ | _, Error e, _, _, _ | _, _, Error e, _, _
  | _, _, _, Error e, _ | _, _, _, _, Error e ->
      Error e)

let workspace_messages_of_json value
    : codex_workspace_messages_response decode_result =
  match struct_guard "CodexWorkspaceMessagesResponse" value with
  | Error e -> Error e
  | Ok () -> (
      match field value "messages" with
  | None -> Ok { workspace_messages = [] }
  | Some (C.Json_array items) ->
      let rec go acc = function
        | [] -> Ok { workspace_messages = List.rev acc }
        | item :: rest -> (
            match workspace_message_of_json item with
            | Ok m -> go (m :: acc) rest
            | Error e -> Error e)
      in
      go [] items
  | Some v -> invalid_field v "messages" "a sequence")

(* VoiceSettings / VoiceOption (settings surface) *)
type voice_option = {
  voice : string;
  voice_name : string option;
  voice_description : string option;
  voice_accent : string option;
  voice_preview_url : string option;
}

type voice_settings = {
  selected_voice : string;
  voices : voice_option list;
}

let voice_option_of_json value : voice_option decode_result =
  match struct_guard "VoiceOption" value with
  | Error e -> Error e
  | Ok () -> (
      match
    ( req_string value "voice", opt_string value "name",
      opt_string value "description", opt_string value "accent",
      opt_string value "preview_url" )
  with
  | Ok voice, Ok name, Ok description, Ok accent, Ok preview_url ->
      Ok
        {
          voice;
          voice_name = name;
          voice_description = description;
          voice_accent = accent;
          voice_preview_url = preview_url;
        }
  | Error e, _, _, _, _ | _, Error e, _, _, _ | _, _, Error e, _, _
  | _, _, _, Error e, _ | _, _, _, _, Error e ->
      Error e)

let voice_settings_of_json value : voice_settings decode_result =
  match struct_guard "VoiceSettings" value with
  | Error e -> Error e
  | Ok () -> (
      match (req_string value "selected", field value "voices") with
  | Error e, _ -> Error e
  | _, None -> Error "missing field `voices`"
  | Ok selected, Some (C.Json_array items) ->
      let rec go acc = function
        | [] -> Ok { selected_voice = selected; voices = List.rev acc }
        | item :: rest -> (
            match voice_option_of_json item with
            | Ok v -> go (v :: acc) rest
            | Error e -> Error e)
      in
      go [] items
  | Ok _, Some v -> invalid_field v "voices" "a sequence")

(* AccountsCheckResponse / AccountEntry.
   plan_type is the workspace SKU (protocol auth PlanType): missing
   or malformed SKU metadata cannot grant cross-user access, but
   does not invalidate the other workspace metadata needed for
   same-user switching (deserialize_workspace_sku swallows errors). *)
type account_entry = {
  enable_account_switching : bool option;
  self_serve_business_account_switching_enabled : bool option;
  account_id : string;
  can_access_with_session : bool option;
  sso_connection_name : string option;
  is_deactivated : bool;
  is_fedramp_compliant_workspace : bool;
  plan_type : string option; (* raw SKU, None when malformed/absent *)
  workspace_backend_origin : string option;
  account_routing_override : string option;
  account_name : string option;
  profile_picture_url : string option;
  structure : string;
}

(* Some accounts/check responses identify a government workspace
   only by its origin. *)
let account_entry_is_government_workspace entry =
  entry.is_fedramp_compliant_workspace
  || entry.workspace_backend_origin = Some "https://gov.chatgpt.com"

type accounts_check_response = {
  inventory_complete : bool;
  accounts : account_entry list;
  account_ordering : string list;
  default_account_id : string option;
}

let opt_bool obj name : bool option decode_result =
  match field obj name with
  | None | Some C.Json_null -> Ok None
  | Some (C.Json_bool b) -> Ok (Some b)
  | Some value -> invalid_field value name "a boolean"

let default_bool obj name : bool decode_result =
  match field obj name with
  | None -> Ok false
  | Some (C.Json_bool b) -> Ok b
  | Some value -> invalid_field value name "a boolean"

let default_string obj name : string decode_result =
  match field obj name with
  | None -> Ok ""
  | Some (C.Json_string s) -> Ok s
  | Some value -> invalid_field value name "a string"

(* alias = "enableAccountSwitching" *)
let enable_account_switching_of_json obj =
  match field obj "enable_account_switching" with
  | Some _ -> opt_bool obj "enable_account_switching"
  | None -> opt_bool obj "enableAccountSwitching"

(* deserialize_workspace_sku: any failure -> None *)
let workspace_sku_of_json obj =
  match field obj "plan_type" with
  | Some (C.Json_string s) -> Some s
  | _ -> None

let account_entry_fields obj ~id =
  match
    ( enable_account_switching_of_json obj,
      opt_bool obj "self_serve_business_account_switching_enabled",
      opt_string obj "sso_connection_name", default_bool obj "is_deactivated",
      default_bool obj "is_fedramp_compliant_workspace",
      opt_string obj "workspace_backend_origin",
      opt_string obj "account_routing_override", opt_string obj "name",
      opt_string obj "profile_picture_url", default_string obj "structure" )
  with
  | ( Ok enable, Ok self_serve, Ok sso, Ok deactivated, Ok fedramp,
      Ok origin, Ok routing, Ok name, Ok picture, Ok structure ) ->
      Ok
        ( enable, self_serve, sso, deactivated, fedramp, origin, routing,
          name, picture, structure, id )
  | Error e, _, _, _, _, _, _, _, _, _
  | _, Error e, _, _, _, _, _, _, _, _
  | _, _, Error e, _, _, _, _, _, _, _
  | _, _, _, Error e, _, _, _, _, _, _
  | _, _, _, _, Error e, _, _, _, _, _
  | _, _, _, _, _, Error e, _, _, _, _
  | _, _, _, _, _, _, Error e, _, _, _
  | _, _, _, _, _, _, _, Error e, _, _
  | _, _, _, _, _, _, _, _, Error e, _
  | _, _, _, _, _, _, _, _, _, Error e ->
      Error e

let account_entry_of_json value : account_entry decode_result =
  match struct_guard "AccountEntry" value with
  | Error e -> Error e
  | Ok () -> (
      match req_string value "id" with
  | Error e -> Error e
  | Ok id -> (
      match
        ( account_entry_fields value ~id,
          opt_bool value "can_access_with_session" )
      with
      | Ok (enable, self_serve, sso, deactivated, fedramp, origin, routing,
            name, picture, structure, _), Ok can_access ->
          Ok
            {
              enable_account_switching = enable;
              self_serve_business_account_switching_enabled = self_serve;
              account_id = id;
              can_access_with_session = can_access;
              sso_connection_name = sso;
              is_deactivated = deactivated;
              is_fedramp_compliant_workspace = fedramp;
              plan_type = workspace_sku_of_json value;
              workspace_backend_origin = origin;
              account_routing_override = routing;
              account_name = name;
              profile_picture_url = picture;
              structure;
            }
      | Error e, _ | _, Error e -> Error e))

(* RawAccounts untagged: List or legacy Map.  The legacy map may
   include a duplicate "default" entry; real members omitted from
   ordering would otherwise disappear before policy sees them, so
   inventory_complete is computed exactly as upstream. *)
let accounts_check_of_json value : accounts_check_response decode_result =
  match struct_guard "RawAccountsCheckResponse" value with
  | Error e -> Error e
  | Ok () ->
  let ordering =
    match field value "account_ordering" with
    | Some (C.Json_array items) ->
        List.filter_map C.json_as_string items
    | _ -> []
  in
  let default_account_id =
    match opt_string value "default_account_id" with
    | Ok v -> v
    | Error _ -> None
  in
  match field value "accounts" with
  | None | Some (C.Json_array []) ->
      Ok
        {
          inventory_complete = true;
          accounts = [];
          account_ordering = ordering;
          default_account_id;
        }
  | Some (C.Json_array items) ->
      let rec go acc = function
        | [] ->
            Ok
              {
                inventory_complete = true;
                accounts = List.rev acc;
                account_ordering = ordering;
                default_account_id;
              }
        | item :: rest -> (
            match account_entry_of_json item with
            | Ok entry -> go (entry :: acc) rest
            | Error e -> Error e)
      in
      go [] items
  | Some (C.Json_object entries) ->
      (* map form: key -> { account: {...}, can_access_with_session,
         sso_connection_name } *)
      let parsed =
        List.map
          (fun (key, entry) ->
            let account = field entry "account" in
            let account_id =
              match account with
              | Some obj -> (
                  match opt_string obj "account_id" with
                  | Ok v -> v
                  | Error _ -> None)
              | None -> None
            in
            (key, entry, account, account_id))
          entries
      in
      let ordered_set = ordering in
      let inventory_complete =
        List.length (List.sort_uniq String.compare ordered_set)
        = List.length ordering
        && List.for_all
             (fun (key, _entry, _account, account_id) ->
               match account_id with
               | None -> false
               | Some id ->
                   (key = "default" || key = id)
                   && id <> "default"
                   && List.mem_assoc id entries
                   && List.mem id ordered_set)
             parsed
        && List.for_all
             (fun id -> id <> "default" && List.mem_assoc id entries)
             ordering
      in
      let accounts =
        List.filter_map
          (fun account_id ->
            match List.assoc_opt account_id entries with
            | None -> None
            | Some entry -> (
                match field entry "account" with
                | None -> None
                | Some account -> (
                    match opt_string account "account_id" with
                    | Ok (Some id) -> (
                        match
                          ( account_entry_fields account ~id,
                            opt_bool entry "can_access_with_session",
                            opt_string entry "sso_connection_name" )
                        with
                        | ( Ok
                              ( enable, self_serve, _sso, deactivated,
                                fedramp, origin, routing, name, picture,
                                structure, _ ),
                            Ok can_access, Ok sso ) ->
                            Some
                              {
                                enable_account_switching = enable;
                                self_serve_business_account_switching_enabled =
                                  self_serve;
                                account_id = id;
                                can_access_with_session = can_access;
                                sso_connection_name = sso;
                                is_deactivated = deactivated;
                                is_fedramp_compliant_workspace = fedramp;
                                plan_type = workspace_sku_of_json account;
                                workspace_backend_origin = origin;
                                account_routing_override = routing;
                                account_name = name;
                                profile_picture_url = picture;
                                structure;
                              }
                        | _ -> None)
                    | _ -> None)))
          ordering
      in
      Ok
        {
          inventory_complete;
          accounts;
          account_ordering = ordering;
          default_account_id;
        }
  | Some _ ->
      Error "data did not match any variant of untagged enum RawAccounts"

(* get_accounts_check: bootstrap GET; decode failure wording is the
   fixed "Invalid accounts response." (not decode_json's). *)
let invalid_accounts_response_message = "Invalid accounts response."

let get_accounts_check client ~transport ~auth_headers
    : (accounts_check_response, request_error) result =
  let url = accounts_check_url client in
  let headers = backend_client_headers client ~auth_headers in
  match backend_policy_gate client url with
  | Error e -> Error e
  | Ok () -> (
      match transport "GET" url headers with
      | Error e -> Error e
      | Ok (body, _content_type) -> (
      match C.json_parse body with
      | Error _ -> Error (Request_other invalid_accounts_response_message)
      | Ok value -> (
          match accounts_check_of_json value with
          | Ok response -> Ok response
          | Error _ ->
              Error (Request_other invalid_accounts_response_message))))

(* ---------- cloud-client config slice ----------
   environments.rs + prewarm.rs + types.rs (Credentials/Error).
   Constants verbatim; transport injected, never run here. *)

let catalog_timeout_secs = 10
let max_catalog_page_bytes = 1024 * 1024
let environment_file_timeout_secs = 30
let default_environment_config_id = "asenvcfg_base"
let product_sku_header = ("x-openai-product-sku", "codex")

type cloud_error =
  | Cloud_invalid_endpoint
  | Cloud_invalid_credentials
  | Cloud_client_build
  | Cloud_timeout
  | Cloud_rpc of { rpc_code : int; rpc_message : string }
  | Cloud_model_catalog_unavailable
  | Cloud_model_catalog_too_large
  | Cloud_realtime_connect
  | Cloud_realtime_clock_unavailable
  | Cloud_realtime_rejected of int
  | Cloud_realtime_disconnected
  | Cloud_environment_catalog_unavailable
  | Cloud_file_preview_unavailable
  | Cloud_file_preview_too_large
  | Cloud_invalid_response
  | Cloud_unsupported_response of string

let cloud_error_to_string = function
  | Cloud_invalid_endpoint ->
      "invalid gRPC origin (HTTPS required except on unrestricted \
       unmanaged loopback)"
  | Cloud_invalid_credentials -> "invalid bearer token or account header"
  | Cloud_client_build -> "could not construct the HTTP client"
  | Cloud_timeout -> "gRPC request timed out; request outcome may be unknown"
  | Cloud_rpc { rpc_code; _ } ->
      Printf.sprintf
        "gRPC failed; request outcome may be unknown: RpcStatus { code: %d, \
         .. }"
        rpc_code
  | Cloud_model_catalog_unavailable -> "Cloud model catalog is unavailable"
  | Cloud_model_catalog_too_large ->
      "Cloud model catalog exceeds the response limit"
  | Cloud_realtime_connect -> "Could not connect to the Cloud thread for voice"
  | Cloud_realtime_clock_unavailable ->
      "Cloud voice could not determine the server time"
  | Cloud_realtime_rejected status ->
      Printf.sprintf "Cloud voice connection rejected: %s"
        (status_display status)
  | Cloud_realtime_disconnected -> "Cloud voice connection closed"
  | Cloud_environment_catalog_unavailable ->
      "Cloud environment catalog is unavailable"
  | Cloud_file_preview_unavailable ->
      "Check that the Cloud computer is connected and you have access to \
       this file."
  | Cloud_file_preview_too_large -> "This Cloud file is too large to preview."
  | Cloud_invalid_response -> "invalid gRPC event envelope"
  | Cloud_unsupported_response what ->
      Printf.sprintf "cloud response contains an unsupported %s" what

(* Credentials::new: caller-owned bearer token + selected account,
   validated as HTTP headers, both marked sensitive. *)
type cloud_credentials = { credential_headers : (string * string) list }

let cloud_credentials_new ~bearer_token ~account_id
    : (cloud_credentials, cloud_error) result =
  if bearer_token = "" || account_id = "" then Error Cloud_invalid_credentials
  else
    let authorization = "Bearer " ^ bearer_token in
    if
      header_value_valid authorization && header_value_valid account_id
    then
      Ok
        {
          credential_headers =
            [
              ("authorization", authorization);
              (chatgpt_account_id_header, account_id);
            ];
        }
    else Error Cloud_invalid_credentials

let cloud_credentials_debug _ = "Credentials { headers: <redacted> }"

(* SavedEnvironment: workspace_shared is #[serde(skip)] -- set from
   the catalog scope after decode, never from the wire. *)
type saved_environment = {
  environment_id : string;
  environment_name : string;
  workspace_shared : bool;
}

type catalog_entry = {
  catalog_environment : saved_environment;
  catalog_status : string;
  latest_ready_version_id : string option;
  version_revision : int option;
}

type catalog_page = {
  page_data : catalog_entry list;
  next_cursor : string option;
}

let catalog_entry_of_json value : catalog_entry decode_result =
  match
    ( req_string value "id", req_string value "name",
      req_string value "status", opt_string value "latestReadyVersionId" )
  with
  | Ok id, Ok name, Ok status, Ok latest ->
      let revision =
        match field value "versionRevision" with
        | Some (C.Json_number text) -> int_of_string_opt text
        | _ -> None
      in
      Ok
        {
          catalog_environment =
            { environment_id = id; environment_name = name;
              workspace_shared = false };
          catalog_status = status;
          latest_ready_version_id = latest;
          version_revision = revision;
        }
  | Error e, _, _, _ | _, Error e, _, _ | _, _, Error e, _
  | _, _, _, Error e ->
      Error e

let catalog_page_of_json value : catalog_page decode_result =
  match field value "data" with
  | Some (C.Json_array items) ->
      let rec go acc = function
        | [] -> (
            match opt_string value "nextCursor" with
            | Ok cursor ->
                Ok { page_data = List.rev acc; next_cursor = cursor }
            | Error e -> Error e)
        | item :: rest -> (
            match catalog_entry_of_json item with
            | Ok entry -> go (entry :: acc) rest
            | Error e -> Error e)
      in
      go [] items
  | _ -> Error "missing field `data`"

(* Catalog filter, verbatim guard order: revision > 1, a ready
   version exists, status in ready/pending/failed, non-empty id,
   not the default environment config, non-blank name. *)
let catalog_entry_accepted ~scope entry =
  let config =
    { entry.catalog_environment with
      workspace_shared = (scope = "workspace") }
  in
  if
    (match entry.version_revision with
     | Some revision -> revision > 1
     | None -> false)
    && entry.latest_ready_version_id <> None
    && List.mem entry.catalog_status [ "ready"; "pending"; "failed" ]
    && config.environment_id <> ""
    && config.environment_id <> default_environment_config_id
    && LT.trim_ascii_ws config.environment_name <> ""
  then Some config
  else None

(* list_saved_environments: user scope then workspace scope, first
   occurrence of an id wins; the whole listing is bounded by
   CATALOG_TIMEOUT and any failure collapses to
   EnvironmentCatalogUnavailable. *)
let dedup_saved_environments environments =
  let seen = ref [] in
  List.filter
    (fun env ->
      if List.mem env.environment_id !seen then false
      else begin
        seen := env.environment_id :: !seen;
        true
      end)
    environments

let saved_environment_catalog_query ~scope ~cursor =
  let base =
    [ ("scope", scope); ("limit", "100"); ("omitDraft", "true") ]
  in
  match cursor with
  | Some cursor -> base @ [ ("cursor", cursor) ]
  | None -> base

let saved_environment_catalog_path = "/v2/environment-configs"

(* Pagination state machine for one scope: a repeated cursor is a
   hard EnvironmentCatalogUnavailable, not a termination. *)
type catalog_pagination =
  | Catalog_next_page of string (* cursor *)
  | Catalog_done
  | Catalog_unavailable

let catalog_pagination_step ~seen_cursors page =
  match page.next_cursor with
  | None -> Catalog_done
  | Some cursor ->
      if List.mem cursor seen_cursors then Catalog_unavailable
      else Catalog_next_page cursor

(* read_environment_file guard + URL shape: id "", "." or ".." is
   FilePreviewUnavailable before any request; path segments are
   [v1, environments, <id>, file] on the model-catalog origin with
   root/path query pairs; non-200 and transport failures collapse
   to FilePreviewUnavailable, oversize to FilePreviewTooLarge. *)
let environment_file_id_valid environment_id =
  not (List.mem environment_id [ ""; "."; ".." ])

let percent_encode_segment s =
  let buf = Buffer.create (String.length s) in
  String.iter
    (fun c ->
      let code = Char.code c in
      if
        (code >= Char.code 'A' && code <= Char.code 'Z')
        || (code >= Char.code 'a' && code <= Char.code 'z')
        || (code >= Char.code '0' && code <= Char.code '9')
        || c = '-' || c = '.' || c = '_' || c = '~'
      then Buffer.add_char buf c
      else Buffer.add_string buf (Printf.sprintf "%%%02X" code))
    s;
  Buffer.contents buf

(* application/x-www-form-urlencoded (url::query_pairs_mut) *)
let form_encode s =
  let buf = Buffer.create (String.length s) in
  String.iter
    (fun c ->
      let code = Char.code c in
      if
        (code >= Char.code 'A' && code <= Char.code 'Z')
        || (code >= Char.code 'a' && code <= Char.code 'z')
        || (code >= Char.code '0' && code <= Char.code '9')
        || c = '-' || c = '.' || c = '_' || c = '*'
      then Buffer.add_char buf c
      else if c = ' ' then Buffer.add_char buf '+'
      else Buffer.add_string buf (Printf.sprintf "%%%02X" code))
    s;
  Buffer.contents buf

let query_string pairs =
  String.concat "&"
    (List.map (fun (k, v) -> form_encode k ^ "=" ^ form_encode v) pairs)

let environment_file_url ~origin ~environment_id ~root ~path =
  Printf.sprintf "%s/v1/environments/%s/file?%s" origin
    (percent_encode_segment environment_id)
    (query_string [ ("root", root); ("path", path) ])

type environment_file_outcome =
  | File_bytes of string
  | File_status of int
  | File_transport_error
  | File_too_large

let environment_file_result = function
  | File_bytes bytes -> Ok bytes
  | File_status 200 -> Error Cloud_file_preview_unavailable
  | File_status _ -> Error Cloud_file_preview_unavailable
  | File_transport_error -> Error Cloud_file_preview_unavailable
  | File_too_large -> Error Cloud_file_preview_too_large

(* prewarm.rs: ProjectEnvironment / EnvironmentSelection.
   Callers must supply credential-free origin URLs; this client
   does not inspect local Git state.  Debug is redacted. *)
type project_environment = {
  project_name : string;
  origin_urls : string list;
  project_cwd : string option;
}

let project_environment_debug _ = "ProjectEnvironment([redacted])"

type environment_selection =
  | Selection_saved of string
  | Selection_project of project_environment

(* wire::ManagedEnvironment mapping *)
type repository_override = { origin_url : string option }

type environment_overrides = {
  override_repositories : repository_override list option;
  override_name : string option;
}

type managed_environment = {
  managed_environment_config_id : string option;
  managed_cwd : string option;
  managed_overrides : environment_overrides option;
}

let managed_environment_default =
  {
    managed_environment_config_id = None;
    managed_cwd = None;
    managed_overrides = None;
  }

let managed_environment_of_selection = function
  | Some (Selection_saved id) ->
      { managed_environment_default with
        managed_environment_config_id = Some id }
  | Some (Selection_project project) ->
      {
        managed_environment_config_id = Some default_environment_config_id;
        managed_cwd = project.project_cwd;
        managed_overrides =
          Some
            {
              override_repositories =
                Some
                  (List.map
                     (fun origin_url -> { origin_url = Some origin_url })
                     project.origin_urls);
              override_name = Some project.project_name;
            };
      }
  | None -> managed_environment_default

(* PrewarmRequest wire tags (prost): config 5, environments 10,
   model 15, model_provider 16, service_name 24, plugins_mcp 28,
   deferred_environment 29.  ThreadConfig.model_reasoning_effort
   tag 10; PluginsMcp.product_sku tag 1 = "codex";
   EnvironmentList.values tag 1; EnvironmentSelection.managed
   tag 1; ManagedEnvironment tags 1/2/3; EnvironmentOverrides
   repositories 1, name 2; RepositoryOverrides.values 1;
   RepositoryOverride.origin_url 5. *)
let prewarm_wire_tags =
  [
    ("PrewarmRequest.config", 5);
    ("PrewarmRequest.environments", 10);
    ("PrewarmRequest.model", 15);
    ("PrewarmRequest.model_provider", 16);
    ("PrewarmRequest.service_name", 24);
    ("PrewarmRequest.plugins_mcp", 28);
    ("PrewarmRequest.deferred_environment", 29);
    ("ThreadConfig.model_reasoning_effort", 10);
    ("PluginsMcp.product_sku", 1);
    ("EnvironmentList.values", 1);
    ("EnvironmentSelection.managed", 1);
    ("ManagedEnvironment.environment_config_id", 1);
    ("ManagedEnvironment.cwd", 2);
    ("ManagedEnvironment.overrides", 3);
    ("EnvironmentOverrides.repositories", 1);
    ("EnvironmentOverrides.name", 2);
    ("RepositoryOverrides.values", 1);
    ("RepositoryOverride.origin_url", 5);
    ("PrewarmResponse.thread", 14);
  ]

let prewarm_rpc_path =
  "/oaiproto.codex_app_server_backend.ThreadService/Prewarm"

type prewarm_request = {
  prewarm_config_effort : string option;
  prewarm_model : string option;
  prewarm_model_provider : string option;
  prewarm_service_name : string option;
  prewarm_product_sku : string;
  prewarm_deferred_environment : bool option;
  prewarm_managed : managed_environment;
}

(* prewarm_thread_with_service_name request construction.  This
   mutation is never retried; a timeout or disconnect can leave a
   thread prepared even if its identity and settings were not
   received; the caller must not use this ordinary-thread API for
   an ephemeral session.  Cloud discovery filters on the
   originator recorded at creation (service_name). *)
let prewarm_request_of ~model ~model_provider ~environment ~service_name
    ~effort =
  {
    prewarm_config_effort = effort;
    prewarm_model = model;
    prewarm_model_provider = model_provider;
    prewarm_service_name = service_name;
    prewarm_product_sku = "codex";
    prewarm_deferred_environment =
      (match environment with Some _ -> Some true | None -> None);
    prewarm_managed = managed_environment_of_selection environment;
  }

(* PrewarmThread omits turns, but the native Thread requires an
   empty ThreadTurns message: prefix tag 31 with an empty bytes
   field (0xFA 0x01 0x00) so the original wire bytes, including
   unknown fields, are preserved and malformed trailing data stays
   invalid. *)
let prewarm_thread_prefix = "\xfa\x01\x00"

let prewarm_thread_bytes thread = prewarm_thread_prefix ^ thread

(* cloud-client lib.rs constants on the config/catalog path *)
let cloud_request_timeout_secs = 150
let cloud_max_message_bytes = 64 * 1024 * 1024
let model_catalog_timeout_secs = 10
let max_model_catalog_bytes = 1024 * 1024

