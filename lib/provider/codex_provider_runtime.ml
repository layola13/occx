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

(* auth.rs bearer_auth_for_provider: env_key (api_key) wins over
   experimental_bearer_token; a configured-but-missing env var is
   an error, never a silent fallthrough to the literal token. *)
let bearer_auth_for_provider (info : Info.t) =
  match Info.api_key info with
  | Error e -> Error e
  | Ok (Some key) -> Ok (Some (bearer_auth_provider_new key))
  | Ok None -> (
      match info.experimental_bearer_token with
      | Some token -> Ok (Some (bearer_auth_provider_new token))
      | None -> Ok None)

(* codex-api auth_header_telemetry over a header list. *)
let auth_header_telemetry headers =
  let attached =
    List.exists
      (fun (name, _) -> String.lowercase_ascii name = "authorization")
      headers
  in
  (attached, if attached then Some "authorization" else None)

(* auth_provider_from_auth: headers for each CodexAuth mode.
   Agent-identity signing lives in the round-30 auth module
   (dependency order); account/fedramp headers are exact here.
   Bedrock arms are unreachable upstream and raise. *)
let auth_headers_of_codex_auth = function
  | Codex_auth_modes.Api_key_auth auth ->
      bearer_auth_headers (bearer_auth_provider_new auth.api_key)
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

(* auth.rs resolve_provider_auth: provider bearer (env_key then
   experimental) first; a provider that neither requires OpenAI
   auth nor has command auth never inherits ambient credentials;
   Bedrock ambient auth on a first-party/command provider is an
   UnsupportedOperation error; otherwise ambient headers, or
   unauthenticated when there is no ambient auth. *)
let bedrock_api_key_unsupported_message =
  "Bedrock API key auth is only supported by the Amazon Bedrock model provider"

let resolve_provider_auth_headers ~auth (info : Info.t) =
  match bearer_auth_for_provider info with
  | Error e -> Error e
  | Ok (Some bearer) -> Ok (bearer_auth_headers bearer)
  | Ok None ->
      if (not info.requires_openai_auth) && info.auth = None then
        Ok unauthenticated_auth_headers
      else
        match auth with
        | Some
            ( Codex_auth_modes.Bedrock_api_key_auth _
            | Codex_auth_modes.Bedrock_access_keys_auth _ ) ->
            Error bedrock_api_key_unsupported_message
        | Some ambient -> Ok (auth_headers_of_codex_auth ambient)
        | None -> Ok unauthenticated_auth_headers

(* auth.rs uses_fedramp_api_key: only the OpenAI provider without
   command auth; the selected provider credential decides, else
   ambient API-key auth when OpenAI auth is required. *)
let uses_fedramp_api_key ~auth (info : Info.t) =
  if (not (Info.is_openai info)) || Info.has_command_auth info then Ok false
  else
    match bearer_auth_for_provider info with
    | Error e -> Error e
    | Ok (Some bearer) -> Ok bearer.is_fedramp_account
    | Ok None ->
        Ok
          (info.requires_openai_auth
          &&
          match auth with
          | Some (Codex_auth_modes.Api_key_auth auth) ->
              Codex_auth_modes.is_fedramp_api_key auth.api_key
          | _ -> false)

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

(* protocol/src/account.rs ProviderAccount, typed. *)
type provider_account_kind =
  | Account_api_key
  | Account_chatgpt of { email : string option; plan_type : string }
  | Account_amazon_bedrock of { uses_codex_managed_credentials : bool }
  | Account_gcp

type provider_account_state_typed = {
  typed_account : provider_account_kind option;
  typed_requires_openai_auth : bool;
}

let account_plan_type_string = function
  | Some (Codex_auth.Known known) -> Codex_auth.known_plan_raw_value known
  | Some (Codex_auth.Unknown _) | None -> "unknown"

(* provider.rs ConfiguredModelProvider::account_state: the
   requires_openai_auth gate hides ambient auth entirely; a
   refresh failure or Headers auth hides the account; Bedrock
   credentials on a configured provider are an error, never a
   silent account; chatgpt-like auth reports email + plan
   (missing plan on token-backed auth is Unknown upstream). *)
let configured_account_state (info : Info.t) ~auth ~refresh_failed =
  if not info.requires_openai_auth then
    Ok { typed_account = None; typed_requires_openai_auth = false }
  else
    match auth with
    | None ->
        Ok { typed_account = None; typed_requires_openai_auth = true }
    | Some _ when refresh_failed ->
        Ok { typed_account = None; typed_requires_openai_auth = true }
    | Some (Codex_auth_modes.Headers_auth _) ->
        Ok { typed_account = None; typed_requires_openai_auth = true }
    | Some (Codex_auth_modes.Api_key_auth _) ->
        Ok
          {
            typed_account = Some Account_api_key;
            typed_requires_openai_auth = true;
          }
    | Some
        ( Codex_auth_modes.Bedrock_api_key_auth _
        | Codex_auth_modes.Bedrock_access_keys_auth _ ) ->
        Error Unsupported_bedrock_api_key_auth
    | Some (Codex_auth_modes.Chatgpt_auth tokens)
    | Some (Codex_auth_modes.Chatgpt_auth_tokens_auth tokens) ->
        Ok
          {
            typed_account =
              Some
                (Account_chatgpt
                   {
                     email = tokens.Codex_auth.id_token.email;
                     plan_type =
                       account_plan_type_string
                         tokens.Codex_auth.id_token.chatgpt_plan_type;
                   });
            typed_requires_openai_auth = true;
          }
    | Some (Codex_auth_modes.Agent_identity_auth record) ->
        Ok
          {
            typed_account =
              Some
                (Account_chatgpt
                   {
                     email = record.email;
                     plan_type =
                       account_plan_type_string
                         (Some (Codex_auth.plan_type_of_raw record.plan_type));
                   });
            typed_requires_openai_auth = true;
          }
    | Some (Codex_auth_modes.Personal_access_token_auth pat) ->
        Ok
          {
            typed_account =
              Some
                (Account_chatgpt
                   {
                     email = pat.pat_email;
                     plan_type =
                       account_plan_type_string
                         (Some
                            (Codex_auth.plan_type_of_raw
                               pat.pat_chatgpt_plan_type));
                   });
            typed_requires_openai_auth = true;
          }

let default_approval_review_preferred_model = "codex-auto-review"
let api_key_approval_review_preferred_model = "gpt-5.6-luna"
let default_memory_extraction_preferred_model = "gpt-6-luna"
let default_memory_consolidation_preferred_model = "gpt-6.1-terra"

let provider_uses_first_party_auth_path (info : Info.t) =
  info.requires_openai_auth && info.env_key = None
  && info.experimental_bearer_token = None && info.auth = None
  && info.auth = None && info.aws = None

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

(* ---------- round45 production fixes: provider.rs trait
   defaults, configured provider, workspace routing, combined
   auth, usage endpoint, request preparation, models identity -- *)

let url_scheme_host url =
  match String.index_opt url ':' with
  | None -> None
  | Some i ->
      let scheme = String.sub url 0 i in
      let rest =
        if i + 2 < String.length url && String.sub url (i + 1) 2 = "//"
        then String.sub url (i + 3) (String.length url - i - 3)
        else ""
      in
      let hostport =
        match String.index_opt rest '/' with
        | Some j -> String.sub rest 0 j
        | None -> rest
      in
      let hostport =
        match String.rindex_opt hostport '@' with
        | Some j ->
            String.sub hostport (j + 1) (String.length hostport - j - 1)
        | None -> hostport
      in
      let host =
        if String.length hostport > 0 && hostport.[0] = '[' then
          match String.index_opt hostport ']' with
          | Some j -> String.sub hostport 1 (j - 1)
          | None -> hostport
        else
          match String.index_opt hostport ':' with
          | Some j -> String.sub hostport 0 j
          | None -> hostport
      in
      if host = "" then None else Some (scheme, host)

(* trait default: configured flag, or https api.openai.com /
   allowed chatgpt host of the resolved provider base_url *)
let include_internal_metadata (info : Info.t) ~provider_base_url =
  info.include_internal_metadata
  ||
  match url_scheme_host provider_base_url with
  | Some ("https", host) ->
      host = "api.openai.com"
      || Codex_http_client.is_allowed_chatgpt_host host
  | _ -> false

(* configured is_recoverable_auth_error: only Http 401, and a
   runtime denial vetoes recovery when runtime auth is present *)
let configured_is_recoverable_auth_error ~status ~has_runtime_auth
    ~is_runtime_denial =
  status = Some 401 && ((not has_runtime_auth) || not is_runtime_denial)

let default_is_recoverable_auth_error ~status = status = Some 401

(* configured map_api_error: gateway openai_delivery + Build
   transport error becomes InvalidRequest (no retry) *)
let configured_map_api_error_kind ~has_openai_delivery ~error_kind =
  if has_openai_delivery && error_kind = "build" then "invalid_request"
  else "mapped"

(* account_state ladder: requires_openai_auth gate, refresh
   failure and Headers auth hide the account, bedrock arms error,
   chatgpt-like arms need a plan type *)
type account_auth_kind =
  | Acct_api_key
  | Acct_bedrock
  | Acct_chatgpt_like
  | Acct_headers

let account_state_decision ~requires_openai_auth ~has_cached_auth
    ~refresh_failed ~kind ~email ~plan_type =
  if not requires_openai_auth then
    Ok { account = None; requires_openai_auth }
  else if (not has_cached_auth) || refresh_failed || kind = Acct_headers
  then Ok { account = None; requires_openai_auth }
  else
    match kind with
    | Acct_api_key ->
        Ok
          {
            account =
              Some { email = None; plan_type = None; account_id = None };
            requires_openai_auth;
          }
    | Acct_bedrock -> Error Unsupported_bedrock_api_key_auth
    | Acct_headers -> Ok { account = None; requires_openai_auth }
    | Acct_chatgpt_like -> (
        match plan_type with
        | None -> Error Missing_chatgpt_account_details
        | Some plan ->
            Ok
              {
                account =
                  Some
                    { email; plan_type = Some plan; account_id = None };
                requires_openai_auth;
              })

(* runtime_for_destination: None destination keeps runtime;
   Supported keeps, Other drops, Unsupported drops only for a
   valid gateway https endpoint on 443 with dotted nonempty host *)
let runtime_kept_for_destination ~destination ~gateway_ok =
  match destination with
  | None -> true
  | Some dest -> (
      match Codex_http_client.classify_openai_api_url dest with
      | Codex_http_client.Supported -> true
      | Codex_http_client.Other -> false
      | Codex_http_client.Unsupported ->
          not
            (gateway_ok
            &&
            match
              Codex_http_client.validate_https_endpoint_url dest
                "model provider destination"
            with
            | Error _ -> false
            | Ok url ->
                let port_ok =
                  match url_scheme_host dest with
                  | Some (_, _) ->
                      (* explicit non-443 port disqualifies *)
                      let after_scheme =
                        match String.index_opt dest ':' with
                        | Some i ->
                            String.sub dest (i + 3)
                              (String.length dest - i - 3)
                        | None -> dest
                      in
                      let hostport =
                        match String.index_opt after_scheme '/' with
                        | Some j -> String.sub after_scheme 0 j
                        | None -> after_scheme
                      in
                      (match String.rindex_opt hostport ':' with
                      | None -> true
                      | Some j ->
                          String.sub hostport (j + 1)
                            (String.length hostport - j - 1)
                          = "443")
                  | None -> false
                in
                port_ok
                &&
                match url.Codex_http_client.host with
                | Some host ->
                    List.for_all
                      (fun label -> label <> "")
                      (String.split_on_char '.' host)
                | None -> false))

(* workspace_routing apply: backend origin must be bare https
   origin; override NO_CONSTRAINT removes header, us/us_cr set
   it, anything else errors; only scheme/host/port change *)
let apply_workspace_routing ~base_url ~headers ~backend_origin
    ~account_routing_override =
  let parse_origin s =
    match url_scheme_host s with
    | None -> None
    | Some (scheme, host) ->
        let rest =
          match String.index_opt s ':' with
          | Some i -> String.sub s (i + 3) (String.length s - i - 3)
          | None -> s
        in
        let path_query_fragment =
          match String.index_opt rest '/' with
          | Some j -> String.sub rest j (String.length rest - j)
          | None -> ""
        in
        let userinfo =
          let hostport =
            match String.index_opt rest '/' with
            | Some j -> String.sub rest 0 j
            | None -> rest
          in
          String.contains hostport '@'
        in
        let port =
          let hostport =
            match String.index_opt rest '/' with
            | Some j -> String.sub rest 0 j
            | None -> rest
          in
          match String.rindex_opt hostport ':' with
          | Some j when not (String.contains hostport ']') ->
              Some
                (String.sub hostport (j + 1)
                   (String.length hostport - j - 1))
          | _ -> None
        in
        Some (scheme, host, port, path_query_fragment, userinfo)
  in
  match parse_origin backend_origin with
  | Some ("https", host, port, ("" | "/"), false) -> (
      let header_value =
        match account_routing_override with
        | "NO_CONSTRAINT" -> Ok None
        | ("us" | "us_cr") as v -> Ok (Some v)
        | _ -> Error "invalid workspace routing override"
      in
      match header_value with
      | Error e -> Error e
      | Ok header_value -> (
          match parse_origin base_url with
          | None -> Error "relative URL without a base"
          | Some (_, _, _, suffix, _) ->
              let authority =
                host
                ^ match port with Some p -> ":" ^ p | None -> ""
              in
              let new_url = "https://" ^ authority ^ suffix in
              let headers =
                List.filter
                  (fun (k, _) ->
                    String.lowercase_ascii k <> account_routing_header)
                  headers
              in
              let headers =
                match header_value with
                | None -> headers
                | Some v -> headers @ [ (account_routing_header, v) ]
              in
              Ok (new_url, headers)))
  | _ -> Error "invalid workspace backend origin"

(* combined_auth insert_gateway_headers: openai_delivery moves
   Authorization to the delivery header (sensitive), caller or
   primary preset delivery header errors, missing Authorization
   errors, gateway headers conflict-check in order *)
let combined_insert_gateway_headers ~headers ~openai_header
    ~gateway_headers =
  let has name =
    List.exists
      (fun (k, _) -> String.lowercase_ascii k = String.lowercase_ascii name)
      headers
  in
  let step1 =
    match openai_header with
    | None -> Ok headers
    | Some name ->
        if has name then
          Error
            (Printf.sprintf "Primary auth already sets the %s header." name)
        else
          match
            List.find_opt
              (fun (k, _) -> String.lowercase_ascii k = "authorization")
              headers
          with
          | None ->
              Error
                "No OpenAI credential is available for \
                 gateway_oauth.openai_delivery."
          | Some (_, credential) ->
              let rest =
                List.filter
                  (fun (k, _) ->
                    String.lowercase_ascii k <> "authorization")
                  headers
              in
              Ok (rest @ [ (name, credential) ])
  in
  match step1 with
  | Error e -> Error e
  | Ok headers ->
      let rec go acc = function
        | [] -> Ok acc
        | (name, value) :: rest ->
            if
              List.exists
                (fun (k, _) ->
                  String.lowercase_ascii k = String.lowercase_ascii name)
                acc
            then
              Error
                (Printf.sprintf
                   "The request already sets the %s header. Choose a \
                    different header or cookie in \
                    gateway_oauth.delivery for the gateway token."
                   name)
            else go (acc @ [ (name, value) ]) rest
      in
      go headers gateway_headers

let combined_check_openai_headers ~headers ~openai_header =
  match openai_header with
  | None -> Ok ()
  | Some name ->
      if
        List.exists
          (fun (k, _) ->
            let l = String.lowercase_ascii k in
            l = String.lowercase_ascii name || l = "authorization")
          headers
      then
        Error
          (Printf.sprintf
             "The request already sets Authorization or %s, which \
              gateway_oauth.openai_delivery needs."
             name)
      else Ok ()

(* usage_endpoint verdicts and wording *)
let usage_missing_url_error = "missing usage_url"
let usage_timeout_error = "Gateway usage request timed out"

let usage_response_verdict = function
  | `Ok spend -> Ok (Some spend)
  | `Http 404 -> Ok None
  | `Http status ->
      Error (Printf.sprintf "Gateway usage request failed (HTTP %d)" status)
  | `Invalid_request ->
      Error "Invalid monthly usage response from the gateway"
  | `Other -> Error "Could not fetch gateway usage"

(* request_preparation loop decision *)
type prepare_change = Prepare_unchanged | Prepare_credentials_changed
  | Prepare_owner_changed

let prepare_decision ~check_auth ~before_present ~after_present ~compare =
  if not check_auth then `Return
  else
    let change =
      match (before_present, after_present) with
      | true, true -> compare
      | false, false -> Prepare_unchanged
      | _ -> Prepare_owner_changed
    in
    match change with
    | Prepare_unchanged -> `Return
    | Prepare_credentials_changed -> `Repeat
    | Prepare_owner_changed ->
        `Fail "account changed while preparing model request"

(* models_identity: stable-account and header-inclusion gates *)
let models_identity_has_stable_account ~has_account_id ~is_headers
    ~has_command_auth ~is_chatgpt_like ~has_user_id ~has_email =
  has_account_id
  &&
  if is_headers then not has_command_auth
  else is_chatgpt_like && (has_user_id || has_email)

let models_identity_include_auth_headers ~has_stable_account
    ~explicit_bearer =
  (not has_stable_account) || explicit_bearer

let models_identity_auth_suppressed (info : Info.t) =
  info.env_key <> None || info.experimental_bearer_token <> None
