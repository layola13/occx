(* Enterprise-managed authorization (EMA) body.
   Upstream: rmcp-client/src/ema_auth.rs (resource AS
   selection + ID-JAG exchange entry), ema_auth_policy.rs
   (failure taxonomy, client-auth resolution, endpoint/
   resource validation), ema_claims.rs (OIDC assertion
   binding), ema_exchange.rs (two-stage exchange),
   ema_identity.rs (account/stored IdP identity),
   ema_resource.rs (protected-resource discovery),
   ema_http_client.rs (request authority + authenticated
   client), enterprise_oauth_login.rs (staged keyring
   commit, logout guard, callback settings, URL/body
   resource stripping), codex-mcp/src/ema_account.rs,
   ema_auth.rs, ema_token_source.rs.
   Decision bodies 1:1 over injected effects; credential
   values presence/shape only, diagnostics sanitized
   exactly as upstream.  Copy first, masking later.
   ococ reuse (copy-style, no ocaml_opencode_lib link):
   Codex_json (claims/metadata shapes),
   Codex_fs_helper_image_codec_body.base64_decode adapted
   to URL-safe JWT segments, Codex_rmcp_oauth_store_body
   stored-token shape. *)

module Json = Codex_json
module Store = Codex_rmcp_oauth_store_body

let trim = String.trim
let non_blank s = trim s <> ""
let starts prefix s = String.starts_with ~prefix s
let ends suffix s = String.ends_with ~suffix s

let id_jag_grant_profile = "urn:ietf:params:oauth:grant-profile:id-jag"
let id_jag_token_type = "urn:ietf:params:oauth:token-type:id-jag"
let token_exchange_grant_type =
  "urn:ietf:params:oauth:grant-type:token-exchange"

let jwt_bearer_grant_type = "urn:ietf:params:oauth:grant-type:jwt-bearer"
let enterprise_extension_id_name = "ENTERPRISE_MANAGED_AUTHORIZATION_EXTENSION_ID"

(* ---------- ema_auth_policy.rs: failures ---------- *)

type grant_source = Source_enterprise_identity | Source_resource_authorization

type ema_auth_failure =
  | Failure_invalid_grant of grant_source
  | Failure_insufficient_user_authentication of grant_source
  | Failure_identity_client_rejected
  | Failure_reauthentication_required

let ema_auth_failure_display = function
  | Failure_invalid_grant _ -> "invalid_grant"
  | Failure_insufficient_user_authentication _ ->
      "insufficient_user_authentication"
  | Failure_identity_client_rejected ->
      "enterprise identity rejected the OAuth client"
  | Failure_reauthentication_required ->
      "enterprise identity requires authentication"

type credential_kind = Credential_account | Credential_keyring

(* EmaErrorDetail: static local text or sanitized SDK
   fields (stage/status/allowlisted code) only; never an
   arbitrary error display, provider response or chain.
   from_error prefers the SDK detail, else the last
   EmaErrorDetail in the chain, else the generic. *)
type ema_error_detail = {
  detail_message : string;
  detail_stage : string option;
  detail_status : int option;
}

let error_detail message =
  { detail_message = message; detail_stage = None; detail_status = None }

let generic_exchange_detail = error_detail "enterprise MCP token exchange failed"

type sdk_error_shape =
  | Sdk_invalid_request of string
  | Sdk_invalid_response of string * string
  | Sdk_request_failed of string
  | Sdk_invalid_grant of string
  | Sdk_insufficient of string
  | Sdk_oauth_rejected of string * int * string
  | Sdk_other

let error_detail_of_sdk = function
  | Sdk_invalid_request message -> error_detail message
  | Sdk_invalid_response (stage, message) ->
      { detail_message = message; detail_stage = Some stage;
        detail_status = None }
  | Sdk_request_failed stage ->
      { detail_message = "request failed"; detail_stage = Some stage;
        detail_status = None }
  | Sdk_invalid_grant stage ->
      { detail_message = "invalid_grant"; detail_stage = Some stage;
        detail_status = None }
  | Sdk_insufficient stage ->
      { detail_message = "insufficient_user_authentication";
        detail_stage = Some stage; detail_status = None }
  | Sdk_oauth_rejected (stage, status, code) ->
      { detail_message = code; detail_stage = Some stage;
        detail_status = Some status }
  | Sdk_other -> generic_exchange_detail

let error_detail_display detail =
  (match detail.detail_stage with
  | Some stage -> stage ^ ": "
  | None -> "")
  ^ (match detail.detail_status with
    | Some status -> Printf.sprintf "HTTP %d: " status
    | None -> "")
  ^ detail.detail_message

type token_source_error =
  | Source_auth_failure of credential_kind * ema_auth_failure
  | Source_unexpected of credential_kind * ema_error_detail

let token_source_unexpected kind =
  Source_unexpected (kind, generic_exchange_detail)

(* is_authentication_required matrix. *)
let is_authentication_required = function
  | Source_unexpected _ -> false
  | Source_auth_failure (_, Failure_reauthentication_required) -> true
  | Source_auth_failure
      (_, (Failure_invalid_grant Source_enterprise_identity
          | Failure_insufficient_user_authentication
              Source_enterprise_identity)) ->
      true
  | Source_auth_failure (Credential_account, Failure_identity_client_rejected)
    ->
      true
  | Source_auth_failure _ -> false

let token_source_error_display = function
  | Source_unexpected (_, detail) -> error_detail_display detail
  | Source_auth_failure
      (_, Failure_insufficient_user_authentication
            Source_resource_authorization) ->
      "The MCP authorization server requires additional user \
       authentication; contact your administrator"
  | Source_auth_failure (Credential_keyring, Failure_identity_client_rejected)
    ->
      "The enterprise IdP rejected the configured MCP OAuth client; \
       contact your administrator"
  | Source_auth_failure
      ( Credential_account,
        (Failure_invalid_grant Source_enterprise_identity
        | Failure_insufficient_user_authentication Source_enterprise_identity
        | Failure_identity_client_rejected) ) ->
      "Complete enterprise sign-in for this MCP server"
  | Source_auth_failure (Credential_account, Failure_reauthentication_required)
    ->
      "Sign in to your Codex account to restore enterprise MCP access"
  | Source_auth_failure
      ( Credential_keyring,
        (Failure_invalid_grant Source_enterprise_identity
        | Failure_insufficient_user_authentication Source_enterprise_identity
        | Failure_reauthentication_required) ) ->
      "Complete enterprise sign-in to restore MCP access"
  | Source_auth_failure
      (_, Failure_invalid_grant Source_resource_authorization) ->
      "The MCP authorization server rejected the enterprise grant: \
       invalid_grant"

(* ---------- client auth + endpoint policy ---------- *)

type token_endpoint_auth_method = Auth_client_secret_basic
  | Auth_client_secret_post

let auth_method_name = function
  | Auth_client_secret_basic -> "client_secret_basic"
  | Auth_client_secret_post -> "client_secret_post"

let default_auth_method = Auth_client_secret_basic

type client_authentication =
  | Client_auth_none
  | Client_auth_basic
  | Client_auth_post

(* resolve_ema_client_auth: with a secret, blank bails;
   the registered method (default Basic) is validated
   against advertised methods -- absent capabilities
   default to Basic only (RFC 8414), malformed advertised
   value is unsupported; capabilities never select the
   method.  Without a secret, a configured method bails,
   and public-client requires explicit "none" advertised
   in a well-formed array. *)
let resolve_ema_client_auth ~advertised ~secret_present ~secret_blank
    ~configured_method ~description =
  if secret_present then
    if secret_blank then
      Error (description ^ " client secret must not be empty")
    else
      let registered = Option.value configured_method ~default:default_auth_method in
      let supported =
        match advertised with
        | None -> registered = Auth_client_secret_basic
        | Some (`Methods methods) ->
            List.mem (auth_method_name registered) methods
        | Some `Malformed -> false
      in
      if not supported then
        Error
          (description
          ^ " does not support the registered token endpoint \
             authentication method")
      else
        Ok
          (match registered with
          | Auth_client_secret_basic -> Client_auth_basic
          | Auth_client_secret_post -> Client_auth_post)
  else if configured_method <> None then
    Error
      (description
      ^ " token endpoint authentication method requires a client secret")
  else
    match advertised with
    | None ->
        Error
          (description
          ^ " does not explicitly advertise public-client token endpoint \
             authentication")
    | Some `Malformed ->
        Error
          (description
          ^ " advertised malformed token endpoint authentication methods")
    | Some (`Methods methods) ->
        if List.mem "none" methods then Ok Client_auth_none
        else
          Error
            (description
            ^ " does not support public-client token endpoint authentication")

(* validate_credential_destination: https, or http
   loopback (localhost domain / loopback IP); no
   userinfo or fragment. *)
type url_shape = {
  scheme : string;
  host : string option;
  host_is_loopback_ip : bool;
  has_userinfo : bool;
  has_fragment : bool;
  has_query : bool;
  query : string option;
  path : string;
  origin : string;
}

let url_is_loopback url =
  url.host = Some "localhost" || url.host_is_loopback_ip

let validate_credential_destination url ~description =
  if
    url.scheme <> "https"
    && not (url.scheme = "http" && url_is_loopback url)
  then
    Error (description ^ " must use HTTPS or an HTTP loopback address")
  else if url.has_userinfo || url.has_fragment then
    Error (description ^ " contains disallowed credentials or a URL fragment")
  else Ok ()

let validate_ema_oauth_endpoint ~parse_ok url ~description =
  if not parse_ok then Error (description ^ " is not a valid URL")
  else validate_credential_destination url ~description

(* advertised_capability: absent -> None, malformed ->
   error, else membership. *)
let advertised_capability ~value ~expected ~description =
  match value with
  | None -> Ok None
  | Some `Malformed -> Error (description ^ " is malformed")
  | Some (`Values values) -> Ok (Some (List.mem expected values))

let trim_trailing_slashes s =
  let rec loop s =
    if ends "/" s && String.length s > 0 then
      loop (String.sub s 0 (String.length s - 1))
    else s
  in
  loop s

(* validate_ema_auth_resource: server URL itself is a
   credential destination; blank resource is absent;
   resource must share origin+query and its path must
   contain the server path (equal or slash-boundary
   prefix after trailing-slash trim). *)
let validate_ema_auth_resource ~server ~resource =
  match validate_credential_destination server
          ~description:"enterprise MCP server URL" with
  | Error e -> Error e
  | Ok () -> (
      match resource with
      | None -> Ok ()
      | Some resource ->
          if
            not
              (Result.is_ok
                 (validate_credential_destination resource
                    ~description:"enterprise MCP resource indicator"))
          then
            validate_credential_destination resource
              ~description:"enterprise MCP resource indicator"
          else if resource.origin <> server.origin || resource.query <> server.query
          then
            Error
              "enterprise MCP resource indicator must match the configured \
               MCP server origin and query"
          else
            let resource_path = trim_trailing_slashes resource.path in
            let server_path = trim_trailing_slashes server.path in
            if
              server_path = resource_path
              || starts (resource_path ^ "/") server_path
            then Ok ()
            else
              Error
                "enterprise MCP resource indicator path must contain the \
                 configured MCP server path")

let ema_resource_parse_errors =
  [ "enterprise MCP server URL is invalid";
    "enterprise MCP resource indicator is invalid" ]

(* ---------- ema_claims.rs ---------- *)

(* signed_jwt: exactly three non-empty segments, header
   alg present and not none (case-insensitive); signature
   itself is not verified here -- the IdP verifies during
   exchange.  Claims: iss/sub/aud(single|multiple)/azp/exp. *)
type jwt_shape = {
  segments : int;
  empty_segment : bool;
  alg : string option;
  claims_parse_ok : bool;
}

let validate_signed_jwt_shape shape =
  if shape.segments <> 3 then
    Error "identity assertion is not a compact signed JWT"
  else if shape.empty_segment then
    Error "identity assertion contains an empty JWT segment"
  else
    match shape.alg with
    | None -> Error "invalid identity assertion JWT header"
    | Some alg ->
        if not (non_blank alg) || String.lowercase_ascii alg = "none" then
          Error "identity assertion is unsigned"
        else if not shape.claims_parse_ok then
          Error "invalid identity assertion JWT claims"
        else Ok ()

type oidc_claims = {
  iss : string;
  sub : string;
  aud : string list;
  aud_multiple : bool;
  azp : string option;
  exp : int;
}

let oidc_identity claims ~expected_issuer ~expected_audience =
  if not (non_blank expected_issuer) || not (non_blank expected_audience)
  then
    Error
      "OIDC identity assertion requires a non-empty expected issuer and \
       client"
  else if claims.iss <> expected_issuer || not (non_blank claims.sub) then
    Error
      "OIDC identity assertion issuer or subject does not match the \
       enterprise IdP"
  else
    let audience_matches = List.mem expected_audience claims.aud in
    let multiple = claims.aud_multiple && List.length claims.aud > 1 in
    if
      (not audience_matches)
      || (match claims.azp with
         | Some party -> party <> expected_audience
         | None -> false)
      || (multiple && claims.azp <> Some expected_audience)
    then
      Error
        "OIDC identity assertion audience or authorized party does not \
         match the IdP client"
    else Ok claims

(* Issuer hint is unverified, explanatory only -- never
   authority for where a refresh token is sent. *)
let oidc_issuer_hint claims ~expected_issuer =
  match claims with Some c -> c.iss = expected_issuer | None -> false

let validate_oidc_identity_assertion claims ~expected_issuer
    ~expected_audience ~now_secs =
  match oidc_identity claims ~expected_issuer ~expected_audience with
  | Error e -> Error e
  | Ok claims ->
      if claims.exp <= now_secs then
        Error "OIDC identity assertion is expired"
      else Ok ()

(* base64url segment decode for header/claims. *)
let base64url_decode segment =
  let mapped =
    String.map (function '-' -> '+' | '_' -> '/' | c -> c) segment
  in
  let pad = (4 - (String.length mapped mod 4)) mod 4 in
  Codex_fs_helper_image_codec_body.base64_decode
    (mapped ^ String.make pad '=')

(* ---------- ema_exchange.rs ---------- *)

type subject_token_kind = Subject_refresh_token | Subject_id_token

(* EmaAccessToken debug redacts the token, shows
   expires_in, hides received_at. *)
let ema_access_token_debug expires_in =
  Printf.sprintf "EmaAccessToken { access_token: \"[REDACTED]\", \
                  expires_in: %s, .. }"
    expires_in

(* exchange_id_jag order: build both adapters (Legacy
   redirect, no configured headers), IdP exchange with
   scopes, drop subject token, finish_idp releases the
   lease before resource-AS I/O, resource exchange,
   granted-scope subset check (resource may narrow, never
   widen beyond the ID-JAG grant). *)
let exchange_steps =
  [ "idp adapter"; "resource adapter"; "EmaAuthorizationServer idp";
    "EmaAuthorizationServer resource"; "exchange_id_jag with_scopes";
    "drop subject token"; "finish_idp (release lease)";
    "assertion exchange at resource AS"; "scope subset check" ]

let exchange_scope_error = "access token scope exceeds ID-JAG scope"

let scopes_subset ~token_scopes ~granted_scopes =
  List.for_all (fun s -> List.mem s granted_scopes) token_scopes

(* exchange_error classification: invalid_grant /
   insufficient by stage, unauthorized_client|invalid_client
   at the IdP is identity-client-rejected; future stages
   never invalidate the shared credential. *)
type exchange_error_shape = {
  stage : grant_source option;
  kind : string;
  code : string option;
}

let exchange_failure shape =
  match (shape.kind, shape.stage, shape.code) with
  | "invalid_grant", Some source, _ -> Some (Failure_invalid_grant source)
  | "insufficient_user_authentication", Some source, _ ->
      Some (Failure_insufficient_user_authentication source)
  | "oauth_rejected", Some Source_enterprise_identity,
    Some ("unauthorized_client" | "invalid_client") ->
      Some Failure_identity_client_rejected
  | _ -> None

(* ---------- ema_resource.rs ---------- *)

let max_ema_authorization_servers = 16
let max_ema_discovery_redirects = 10
let ema_discovery_timeout_secs = 30

(* Discovery client: one 30s deadline across resource +
   AS discovery; every hop revalidated as a credential
   destination; server errors and 408/425/429 bail with
   the status; redirects followed for GET only, same
   origin only, at most 10; POST never redirects. *)
type discovery_hop_decision =
  | Hop_return_response
  | Hop_follow_redirect
  | Hop_bail of string

let discovery_hop_decision ~method_is_get ~status ~has_location
    ~same_origin ~hop =
  if status >= 500 || status = 408 || status = 425 || status = 429 then
    Hop_bail (Printf.sprintf "enterprise metadata discovery returned HTTP %d" status)
  else if status < 300 || status >= 400 || not method_is_get then
    Hop_return_response
  else if not has_location then Hop_return_response
  else if not same_origin then
    Hop_bail "enterprise metadata discovery refused a cross-origin redirect"
  else if hop >= max_ema_discovery_redirects then
    Hop_bail "enterprise metadata discovery exceeded its redirect limit"
  else Hop_follow_redirect

let discovery_deadline_error = "enterprise metadata discovery timed out"
let discovery_request_error_prefix =
  "enterprise metadata discovery request failed: "

(* discovery_response_message: JSON body directly, or SSE
   events named absent/empty/message with non-blank data,
   first terminal response/error message wins. *)
let sse_event_admitted ~event_name ~data_non_blank ~is_terminal =
  (match event_name with None | Some "" | Some "message" -> true | _ -> false)
  && data_non_blank && is_terminal

(* validate_ema_metadata_issuer: endpoint policy, no
   query; both-loopback (incl *.localhost) allowed;
   otherwise metadata hostnames and non-public IPs are
   refused. *)
let metadata_host_disallowed host =
  let host = trim_trailing_slashes (String.lowercase_ascii host) in
  let host =
    if ends "." host then String.sub host 0 (String.length host - 1) else host
  in
  List.mem host
    [ "localhost"; "metadata"; "metadata.google.internal";
      "metadata.azure.internal" ]
  || ends ".localhost" host

let validate_ema_metadata_issuer ~resource_loopback ~issuer_loopback
    ~issuer_has_query ~issuer_host_disallowed ~issuer_ip_non_public
    ~issuer_has_host =
  if issuer_has_query then
    Error "enterprise authorization server issuer must not contain a query"
  else if resource_loopback && issuer_loopback then Ok ()
  else if
    issuer_host_disallowed || issuer_ip_non_public || not issuer_has_host
  then
    Error
      "enterprise discovery refused a private authorization-server \
       metadata destination"
  else Ok ()

(* discover_ema_resource candidate order: server URL
   probe first (modern discover RPC 2026-07-28 with the
   EMA extension, legacy fallback GET then initialize
   2025-06-18 on 400/404/405/406), then protected-resource
   well-knowns (path-suffixed, path-prefixed, root);
   401 challenge resource_metadata pointer followed;
   first 200 parseable metadata wins. *)
let resource_metadata_candidates ~path =
  if path = "" then [ "server"; "/.well-known/oauth-protected-resource" ]
  else
    [
      "server";
      "/.well-known/oauth-protected-resource/" ^ path;
      "/" ^ path ^ "/.well-known/oauth-protected-resource";
      "/.well-known/oauth-protected-resource";
    ]

let legacy_probe_decision ~status ~method_not_found =
  status <> 401
  && (method_not_found || status = 404 || status = 405)

let legacy_initialize_statuses = [ 400; 404; 405; 406 ]
let ema_discover_request_id = "ema-auth-discover"
let ema_initialize_request_id = "ema-auth-initialize"

(* Metadata acceptance: resource non-blank, validates
   against the configured server, exact match with a
   configured resource; issuers = singular then plural,
   cap 16, expected-issuer filter must retain one. *)
let resource_metadata_acceptance ~resource_blank ~configured_resource
    ~metadata_resource ~issuer_count ~expected_issuer ~issuers =
  if resource_blank then
    Error "enterprise MCP protected-resource identifier is empty"
  else if
    configured_resource <> None && configured_resource <> Some metadata_resource
  then
    Error
      "configured enterprise MCP resource does not match the RFC 9728 \
       protected-resource metadata"
  else if issuer_count > max_ema_authorization_servers then
    Error
      "enterprise MCP protected-resource metadata advertises too many \
       authorization servers"
  else
    match expected_issuer with
    | Some expected when not (List.mem expected issuers) ->
        Error
          "enterprise MCP authorization server issuer does not match \
           configured issuer"
    | _ -> Ok ()

let resource_metadata_missing_error =
  "enterprise MCP protected-resource metadata is missing or invalid"

(* ---------- ema_auth.rs ---------- *)

(* exchange_ema_auth_token pre-checks, in order: resource
   validation; non-blank MCP client id; confidential
   client requires a configured AS issuer.  Discovery
   (context detail) precedes polling identity; missing
   metadata issuer bails before identity is awaited. *)
let ema_exchange_precheck ~client_id ~secret_present ~expected_issuer =
  match client_id with
  | None ->
      Error
        "ema_auth requires the OAuth client ID registered with the MCP \
         authorization server"
  | Some id when not (non_blank id) ->
      Error
        "ema_auth requires the OAuth client ID registered with the MCP \
         authorization server"
  | Some _ ->
      if
        secret_present
        && (match expected_issuer with
           | None -> true
           | Some issuer -> not (non_blank issuer))
      then
        Error "confidential ema_auth requires a configured authorization server issuer"
      else Ok ()

let ema_discovery_context = "enterprise MCP authorization server discovery failed"
let ema_missing_issuer_error = "MCP authorization metadata is missing an issuer"

(* AS metadata candidate URLs per issuer, in order. *)
let authorization_metadata_candidates ~path =
  let suffix = if path = "" then "" else "/" ^ path in
  [ "/.well-known/oauth-authorization-server" ^ suffix;
    "/.well-known/openid-configuration" ^ suffix ]
  @
  if path = "" then []
  else
    [ "/" ^ path ^ "/.well-known/openid-configuration";
      "/.well-known/oauth-authorization-server" ]

(* Per-issuer loop: unparseable/invalid issuer skips
   unless an expected issuer is configured (then error);
   non-200/unparseable metadata continues; issuer mismatch
   bails outright; token endpoint validated, origin
   pinned when expected issuer configured; ID-JAG profile
   explicitly false or JWT-bearer grant not true breaks
   to the next issuer; client-auth failure breaks unless
   expected issuer configured. *)
type issuer_candidate_decision =
  | Issuer_skip
  | Issuer_break
  | Issuer_error of string
  | Issuer_accept

let issuer_candidate_decision ~expected_configured ~issuer_parse_ok
    ~issuer_valid ~metadata_issuer_matches ~profile ~grant
    ~client_auth_ok =
  if not issuer_parse_ok then
    if expected_configured then
      Issuer_error
        "configured enterprise authorization server issuer is invalid"
    else Issuer_skip
  else if not issuer_valid then
    if expected_configured then Issuer_error "issuer validation failed"
    else Issuer_skip
  else if not metadata_issuer_matches then
    Issuer_error
      "enterprise authorization metadata issuer does not match its \
       advertised issuer"
  else if profile = Some false || grant <> Some true then Issuer_break
  else if not client_auth_ok then
    if expected_configured then Issuer_error "client auth resolution failed"
    else Issuer_break
  else Issuer_accept

let ema_no_authorization_server_error =
  "enterprise MCP discovery found no authorization server supporting the \
   configured client authentication and ID-JAG JWT bearer grant"

let ema_token_endpoint_origin_error =
  "enterprise MCP authorization server token endpoint changed origin"

(* ---------- ema_identity.rs ---------- *)

(* Account identity: blank refresh token is
   reauthentication-required; a configured IdP secret
   must belong to the account client; ID-token claims
   corroborate (no signature/expiry authentication);
   only the refresh token is exchanged. *)
let account_identity_precheck ~refresh_blank ~secret_present
    ~client_matches_idp =
  if refresh_blank then
    Error "Codex account has no refresh token; sign in again"
  else if secret_present && not client_matches_idp then
    Error "enterprise IdP client secret does not belong to the account OAuth client"
  else Ok ()

let stored_identity_is_usable ~url ~bound_issuer ~client_id ~issuer
    ~expected_client_id ~subject_ok =
  url = issuer && bound_issuer = Some issuer
  && client_id = expected_client_id && subject_ok

(* resolve_ema_idp_authorization_manager: endpoint
   policy, missing issuer NOT allowed, metadata must be
   discovered (not synthesized), issuer exact, token
   endpoint policy, client-auth resolution. *)
let idp_manager_steps =
  [ "validate_ema_oauth_endpoint issuer";
    "AuthorizationManager::new_with_oauth_http_client";
    "set_allow_missing_issuer(false)"; "resolve_metadata";
    "require discovered source"; "issuer exact match";
    "validate token endpoint"; "resolve_ema_client_auth" ]

let idp_manager_messages =
  [ "failed to create enterprise IdP metadata discovery client";
    "failed to discover enterprise IdP authorization metadata";
    "enterprise IdP must publish authorization metadata";
    "enterprise IdP authorization metadata issuer does not match configuration";
    "enterprise IdP discovery or validation failed" ]

(* Stored identity resolution: non-blank issuer/client,
   stored url+bound issuer+client match, subject check,
   token endpoint discovery, then lock + spawn_blocking
   reread retaining the lock.  Capability check: ID-JAG
   requested-token-types and token-exchange grant must
   not be explicitly false. *)
let stored_identity_precheck ~issuer ~client_id ~url_matches
    ~bound_issuer_matches ~client_matches =
  if not (non_blank issuer) || not (non_blank client_id) then
    Error "ema_auth requires a non-empty enterprise IdP issuer and client ID"
  else if not (url_matches && bound_issuer_matches && client_matches) then
    Error
      "stored enterprise IdP credentials do not match the configured \
       issuer and client"
  else Ok ()

let idp_capability_fields =
  [
    ("identity_chaining_requested_token_types_supported", id_jag_token_type);
    ("grant_types_supported", token_exchange_grant_type);
  ]

let idp_capability_error =
  "enterprise IdP does not advertise the required ID-JAG token exchange \
   capability"

let idp_reread_messages =
  [ "failed to lock enterprise credentials";
    "enterprise IdP credential reread task failed" ]

(* ---------- ema_http_client.rs ---------- *)

(* Request authority: child shares revocation; revoke
   closes new requests; check vs check_new_request
   (policy updating/unavailable); quiesce waits for
   in-flight; cancelled future resolves on revoke. *)
type request_authority = { mutable revoked : bool; policy_pending : bool }

let authority_check authority =
  if authority.revoked then
    Error
      "enterprise MCP authorization changed; reconnect before using this \
       server"
  else Ok ()

let authority_check_new_request authority =
  match authority_check authority with
  | Error e -> Error e
  | Ok () ->
      if authority.policy_pending then
        Error
          "enterprise MCP policy is updating or unavailable; retry after \
           it is applied"
      else Ok ()

(* Cached token: fresh until expiry minus skew; renewal
   gate single-flights; destination must equal the
   configured endpoint origin+path or the bearer is
   refused; authorization header replaced, others kept;
   401 clears the rejected token and errors reconnect;
   redirects are not allowed. *)
let cached_token_fresh ~now_millis ~received_millis ~expires_in_millis =
  match expires_in_millis with
  | None -> true
  | Some lifetime -> now_millis < received_millis + lifetime - 30_000

let ema_http_messages =
  [ "invalid enterprise MCP destination";
    "refusing to send enterprise bearer token outside the configured MCP endpoint";
    "enterprise token renewal gate closed";
    "enterprise MCP bearer token changed during credential validation";
    "enterprise MCP bearer token was rejected; reconnect to renew authorization";
    "enterprise MCP redirects are not allowed";
    "enterprise MCP authentication is required";
    "enterprise MCP token acquisition or credential validation failed";
    "enterprise MCP request timed out" ]

let authenticate_header_plan =
  [ "validate destination"; "acquire authority"; "cached or renew token";
    "strip existing authorization headers"; "set authorization Bearer" ]

let validate_response_decision ~status ~is_redirect =
  if status = 401 then `Rejected_clear_token
  else if is_redirect then `Redirect_refused
  else `Accept

let remaining_timeout_decision ~deadline_millis ~now_millis =
  if now_millis >= deadline_millis then
    Error "enterprise MCP request timed out"
  else Ok (deadline_millis - now_millis)

(* ---------- enterprise_oauth_login.rs ---------- *)

(* Logout guard: Disabled -> no guard; acquire lock +
   generation file; delete replaces generation BEFORE
   deleting (no successful logout admits an earlier
   login), keyring-only, diagnostics suppressed. *)
let enterprise_logout_steps =
  [ "acquire refresh lock"; "open login-attempt generation";
    "generation replace"; "delete tokens keyring-only";
    "removed boolean" ]

let enterprise_guard_messages =
  [ "failed to lock enterprise credentials";
    "failed to open enterprise login generation";
    "failed to invalidate pending enterprise sign-ins";
    "failed to delete enterprise credentials" ]

(* Staged commit: browser completion never persists;
   commit_if revalidates generation + authority under
   the logout lock, then saves keyring-only with no
   intervening await. *)
let enterprise_commit_steps =
  [ "acquire guard"; "read generation"; "generation equality";
    "is_current authority"; "save keyring-only"; "return authority proof" ]

let enterprise_commit_messages =
  [ "failed to read enterprise login generation";
    "enterprise sign-in was invalidated by logout";
    "enterprise sign-in no longer matches the active account or configuration";
    "failed to store enterprise credentials";
    "enterprise IdP authorization failed" ]

(* Login start: ensure storage, observe generation,
   flow with openid+offline_access, keyring-only, no
   browser, no resource; generation replaced only after
   setup succeeds and only if unchanged; failure drops
   the flow and awaits callback closure. *)
let enterprise_login_scopes = [ "openid"; "offline_access" ]

let enterprise_login_start_messages =
  [ "failed to read enterprise login generation";
    "enterprise login changed during replacement setup";
    "failed to start enterprise login generation";
    "failed to start enterprise IdP authorization" ]

(* enterprise_callback_settings: issuer policy, registered
   client required, callback http loopback only
   (localhost/127/::1), port conflict bails, listener
   port = configured or registered. *)
let enterprise_callback_settings ~client_id ~callback_scheme
    ~callback_host_loopback ~configured_port ~registered_port =
  match client_id with
  | None -> Error "enterprise IdP login requires its registered client ID"
  | Some id when not (non_blank id) ->
      Error "enterprise IdP login requires its registered client ID"
  | Some _ ->
      if callback_scheme <> None
         && not (callback_scheme = Some "http" && callback_host_loopback)
      then
        Error "enterprise IdP callback URL must use an HTTP loopback address"
      else
        match (configured_port, registered_port) with
        | Some configured, Some registered when configured <> registered ->
            Error
              "enterprise IdP callback URL and listener specify different ports"
        | _ ->
            Ok
              (match configured_port with
              | Some _ as p -> p
              | None -> registered_port)

(* validate_enterprise_credentials: id_token extra field
   required, assertion validated against stored issuer
   (fallback url) + client; failure wording fixed. *)
let enterprise_credentials_messages =
  [ "enterprise IdP login did not return an OIDC identity assertion";
    "enterprise IdP returned an invalid OIDC identity assertion" ]

(* resolve_enterprise_authorization_manager: IdP manager
   behind the resource-stripping client; with a secret,
   advertised methods are pinned to the registered one;
   endpoints validated + authorization endpoint policy. *)
let enterprise_manager_steps =
  [ "resolve_ema_idp_authorization_manager (stripping client)";
    "pin token_endpoint_auth_methods_supported if secret";
    "validate_authorization_server_endpoints";
    "validate authorization endpoint" ]

(* enterprise_authorization_url: drop resource+prompt
   query pairs, append prompt=consent, preserve order. *)
let enterprise_authorization_query pairs =
  List.filter (fun (k, _) -> k <> "resource" && k <> "prompt") pairs
  @ [ ("prompt", "consent") ]

(* EnterpriseOAuthHttpClient: only form-urlencoded POST
   authorization_code grants lose the resource field
   (and content-length); everything else verbatim. *)
let strip_resource_from_token_body ~method_is_post ~content_type
    ~grant_type =
  method_is_post
  && String.lowercase_ascii (trim content_type)
     = "application/x-www-form-urlencoded"
  && grant_type = Some "authorization_code"

(* ---------- codex-mcp EMA ---------- *)

(* ema_account account_configuration_issue
   (ema_account.rs:92): no token data -> None; a
   missing login owner whose provenance issuer matches
   the IdP issuer (or whose ID token hints at it) ->
   sign in again; otherwise a provenance issuer that
   differs from the IdP issuer only by trailing
   slashes -> align the issuer strings; anything else
   (owner present, unrelated issuer, no provenance)
   -> None. *)
let account_configuration_issue ~has_token_data ~has_login_owner
    ~provenance_issuer ~idp_issuer ~oidc_issuer_hint =
  let trim_trailing_slashes s =
    let rec last i = if i >= 0 && s.[i] = '/' then last (i - 1) else i in
    String.sub s 0 (last (String.length s - 1) + 1)
  in
  if not has_token_data then None
  else if
    (not has_login_owner)
    && (provenance_issuer = Some idp_issuer || oidc_issuer_hint)
  then
    Some "Sign in to your Codex account again to enable this enterprise MCP server"
  else
    match provenance_issuer with
    | Some issuer
      when issuer <> idp_issuer
           && trim_trailing_slashes issuer
              = trim_trailing_slashes idp_issuer ->
        Some
          "Codex sign-in and enterprise MCP issuer strings differ by a \
           trailing slash; align their OIDC issuer configuration"
    | _ -> None

let ema_state_debug = "EmaState { .. }"

(* codex-mcp ema_auth: account owner required, enabled
   directly-configured server required, registration
   required, stored credentials read sanitized, exchange
   client revocation wording. *)
let codex_mcp_ema_messages =
  [ "enterprise MCP requires an account owner";
    "enterprise MCP account credential validation failed";
    "enterprise MCP requires an enabled, directly configured server";
    "enterprise MCP registration is missing";
    "failed to read enterprise credentials";
    "enterprise credential read task failed";
    "enterprise MCP authorization was revoked" ]

(* ema_token_source: account vs keyring source selection,
   lease held through exchange, one retry after clearing
   rejected credentials, sign-in prompt fallback. *)
let token_source_messages =
  [ "enterprise MCP account credential read failed";
    "Complete enterprise sign-in to use this MCP server";
    "enterprise MCP account credential validation failed";
    "failed to clear rejected enterprise credentials" ]

type token_source_attempt = Attempt_first | Attempt_retry_after_clear

let token_source_retry_decision ~rejected ~attempt =
  match (rejected, attempt) with
  | true, Attempt_first -> `Clear_and_retry_once
  | _ -> `Propagate

let registered_byte_verify =
  [ "JWT segment base64url edge cases"; "is_non_public_ip table";
    "RMCP enterprise exchange wire bodies"; "SSE framing bytes" ]
