(* Model-provider runtime surface, second-pass breadth.
   Upstream: model-provider/src/{provider,auth,capabilities,
   bearer_auth_provider,chatgpt_base_url,combined_auth,
   gateway_auth,gateway_export,local_auth,client_auth,
   request_preparation,request_setup,runtime_auth,shared_state,
   usage_endpoint,workspace_routing,models_identity}.rs,
   codex-api/src/provider.rs (is_azure_responses_provider).
   Reuse: ococ runner_provider assembly is opencode-shaped;
   surface re-transcribed. Deep runtime-auth/workspace-routing
   session machinery in Codex_runtime_auth. *)

module Info = Codex_provider_info

(* ---------- codex-api/src/provider.rs azure detection ------- *)

let azure_base_url_markers =
  [
    "openai.azure.";
    "cognitiveservices.azure.";
    "azure-api.";
    "azurefd.";
    "aoai.azure.";
    "windows.net/openai";
  ]

let is_azure_responses_provider ~name ~base_url =
  Codex_retry.is_azure_provider_name name
  ||
  match base_url with
  | None -> false
  | Some url ->
      let lower = String.lowercase_ascii url in
      List.exists
        (fun marker ->
          let n = String.length lower and m = String.length marker in
          let rec go i =
            i + m <= n && (String.sub lower i m = marker || go (i + 1))
          in
          go 0)
        azure_base_url_markers

(* ---------- capabilities.rs ---------- *)

type provider_capabilities = {
  reasoning_summaries : bool;
  image_generation : bool;
  web_search : bool;
  external_web_access : bool;
  remote_compaction : Info.remote_compaction_support;
}

let default_provider_capabilities =
  {
    reasoning_summaries = true;
    image_generation = true;
    web_search = true;
    external_web_access = true;
    remote_compaction = Info.Unsupported;
  }

let capabilities_from_config (info : Info.t) =
  let defaults =
    {
      default_provider_capabilities with
      remote_compaction =
        (if
           Info.is_openai info
           || is_azure_responses_provider ~name:info.name
                ~base_url:info.base_url
         then Info.V2
         else Info.Unsupported);
    }
  in
  let overrides =
    Option.value info.capabilities ~default:Info.default_capabilities
  in
  {
    defaults with
    external_web_access =
      Option.value overrides.external_web_access
        ~default:defaults.external_web_access;
    remote_compaction =
      Option.value overrides.remote_compaction
        ~default:defaults.remote_compaction;
  }

(* ---------- chatgpt_base_url.rs ---------- *)

let default_chatgpt_base_url = "https://chatgpt.com/backend-api/"
let fedramp_chatgpt_base_url = "https://gov.chatgpt.com/backend-api/"
let fedramp_api_base_url = "https://gov.api.openai.com/v1"

type chatgpt_base_url = Default_base | Configured_base of string

let resolve_chatgpt_base_url base ~is_api_key_auth ~is_fedramp_account =
  match base with
  | Configured_base url -> url
  | Default_base ->
      if is_api_key_auth && is_fedramp_account then fedramp_chatgpt_base_url
      else default_chatgpt_base_url

(* ---------- bearer_auth_provider.rs ---------- *)

type bearer_auth_provider = {
  token : string option;
  account_id : string option;
  is_fedramp_account : bool;
}

let bearer_auth_provider_new token =
  {
    token = Some token;
    account_id = None;
    is_fedramp_account = Codex_auth_modes.is_fedramp_api_key token;
  }

(* HeaderValue::from_str failures are silently skipped. *)
let valid_header_value value =
  String.for_all
    (fun c ->
      let code = Char.code c in
      code = 9 || (code >= 32 && code <> 127))
    value

let bearer_auth_headers provider =
  let insert headers name value =
    if valid_header_value value then (name, value) :: headers else headers
  in
  let headers = [] in
  let headers =
    match provider.token with
    | Some token -> insert headers "authorization" ("Bearer " ^ token)
    | None -> headers
  in
  let headers =
    match provider.account_id with
    | Some account_id ->
        insert headers Codex_http_client.chatgpt_account_id_header account_id
    | None -> headers
  in
  let headers =
    if provider.is_fedramp_account then
      ("X-OpenAI-Fedramp", "true") :: headers
    else headers
  in
  List.rev headers

let unauthenticated_auth_headers = []

(* auth_provider_from_auth: headers for each CodexAuth mode.
   Agent-identity signing lives in the round-30 auth module
   (dependency order); account/fedramp headers are exact here.
   Bedrock arms are unreachable upstream and raise. *)
let auth_headers_of_codex_auth = function
  | Codex_auth_modes.Api_key_auth key ->
      bearer_auth_headers (bearer_auth_provider_new key)
  | Codex_auth_modes.Chatgpt_auth tokens
  | Codex_auth_modes.Chatgpt_auth_tokens_auth tokens ->
      bearer_auth_headers
        {
          token = Some tokens.access_token;
          account_id =
            Codex_auth_modes.codex_auth_account_id
              (Codex_auth_modes.Chatgpt_auth tokens);
          is_fedramp_account =
            tokens.id_token.chatgpt_account_is_fedramp;
        }
  | Codex_auth_modes.Headers_auth headers -> headers
  | Codex_auth_modes.Personal_access_token_auth pat ->
      bearer_auth_headers
        {
          token = Some pat.pat_access_token;
          account_id = Some pat.pat_chatgpt_account_id;
          is_fedramp_account = pat.pat_chatgpt_account_is_fedramp;
        }
  | Codex_auth_modes.Agent_identity_auth record ->
      let headers =
        if valid_header_value record.account_id then
          [ (Codex_http_client.chatgpt_account_id_header, record.account_id) ]
        else []
      in
      if record.chatgpt_account_is_fedramp then
        headers @ [ ("X-OpenAI-Fedramp", "true") ]
      else headers
  | Codex_auth_modes.Bedrock_api_key_auth _
  | Codex_auth_modes.Bedrock_access_keys_auth _ ->
      failwith
        "Bedrock API key auth is only supported by the Amazon Bedrock          model provider"

(* ---------- provider.rs account state / recovery ---------- *)

type provider_account = {
  email : string option;
  plan_type : string option;
  account_id : string option;
}

type provider_account_state = {
  account : provider_account option;
  requires_openai_auth : bool;
}

type provider_unauthorized_recovery = Not_configured | Recovered

type provider_auth_recovery_messages = { started : string; succeeded : string }

type provider_account_error =
  | Missing_chatgpt_account_details
  | Unsupported_bedrock_api_key_auth

let provider_account_error_to_string = function
  | Missing_chatgpt_account_details ->
      "plan type is required for chatgpt authentication"
  | Unsupported_bedrock_api_key_auth ->
      "Bedrock API key auth is only supported by the Amazon Bedrock model \
       provider"

let default_approval_review_preferred_model = "codex-auto-review"
let api_key_approval_review_preferred_model = "gpt-5.6-luna"
let default_memory_extraction_preferred_model = "gpt-6-luna"
let default_memory_consolidation_preferred_model = "gpt-6.1-terra"

let provider_uses_first_party_auth_path (info : Info.t) =
  info.requires_openai_auth && info.env_key = None
  && info.experimental_bearer_token = None && info.auth = None
  && info.aws = None

(* resolve_api_provider: fedramp API-key default base URL. *)
let resolve_api_provider (info : Info.t) ~auth_mode ~uses_fedramp_api_key =
  let provider = Info.to_api_provider info ~auth_mode in
  if info.base_url = None && uses_fedramp_api_key then
    { provider with Codex_retry.base_url = fedramp_api_base_url }
  else provider

(* create_model_provider dispatch kind. *)
type model_provider_kind =
  | Configured_provider
  | Amazon_bedrock_provider
  | Gcp_provider

let model_provider_kind (info : Info.t) =
  if Info.is_amazon_bedrock info then Amazon_bedrock_provider
  else if Info.is_gcp info then Gcp_provider
  else Configured_provider

(* ---------- combined_auth.rs / gateway_auth.rs ---------- *)

(* compose_auth: primary headers + gateway delivery header;
   gateway token never overwrites a primary Authorization when
   openai_delivery reroutes it (validation in provider_info). *)
let compose_auth_headers ~primary_headers ~gateway =
  match gateway with
  | None -> Ok primary_headers
  | Some (delivery, token) -> (
      match Info.gateway_delivery_header delivery token with
      | Error e -> Error e
      | Ok (name, value) ->
          if
            List.exists
              (fun (k, _) -> String.lowercase_ascii k = name)
              primary_headers
          then
            Error
              (Printf.sprintf
                 "The request already sets the %s header. Choose a                   different header or cookie in gateway_oauth.delivery for                   the gateway token."
                 name)
          else Ok (primary_headers @ [ (name, value) ]))

(* ---------- usage_endpoint.rs ---------- *)

let usage_timeout_seconds = 5

let read_provider_usage ~usage_url ~headers =
  match
    Codex_transport.Sqrequest_transport.send
      { Codex_transport.meth = "GET"; url = usage_url; headers; body = None }
  with
  | Error msg -> Error msg
  | Ok resp ->
      if resp.Codex_transport.status >= 200
         && resp.Codex_transport.status < 300
      then Ok resp.Codex_transport.body
      else
        Error
          (Printf.sprintf "Gateway usage request failed (HTTP %d)"
             resp.Codex_transport.status)

(* ---------- workspace_routing.rs ---------- *)

let account_routing_header = "x-openai-account-routing-override"

type responses_connection_key = {
  base_url : string;
  auth_revision : int64 option;
}

(* Workspace routing/runtime auth/shared state: Codex_runtime_auth. *)
