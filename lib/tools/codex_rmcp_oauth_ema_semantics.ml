(* Completeness deepening round 6 (2026-12-24, tools line):
   semantic 1:1 bodies for 40 registry-only rmcp-client
   occurrences: ema_auth_policy 1, ema_http_client 1,
   ema_identity 6, enterprise_oauth_login 5, oauth.rs 4,
   oauth/credential_store 1, oauth/ema_identity 4,
   oauth/enterprise_generation 1, oauth/refresh_lock 1,
   oauth/refresh_transaction 3, oauth/resolved_store 1,
   oauth/runtime 2, oauth/test_support 1,
   oauth/tests/persistor_tests 2, oauth_callback 1,
   oauth_http_client 1, oauth_refresh_telemetry 1,
   parent_socket_windows 1, perform_oauth_login 3
   (upstream codex 52baeae).  Root-owned async/host effects
   (keyring, file locks, HTTP, browser callback listener,
   clocks, tracing) are parameters; decision sequence and
   error wording are upstream-verbatim.  Credential values
   are opaque presence/equality labels, never read; JWT
   decoding is a host input, claim validation is here.
   Existing verified bodies are reused, not duplicated:
   Codex_rmcp_oauth_store_body (token shape, normalization,
   snapshot, store policy shapes, generation kinds),
   Codex_mcp_binding_catalog_auth_semantics (callback-id
   path append). *)

module Json = Codex_json
module Store = Codex_rmcp_oauth_store_body
module Base = Codex_mcp_binding_catalog_auth_semantics

let trim = String.trim
let non_blank s = trim s <> ""

(* ============ ema_auth_policy.rs error shapes ============ *)

type grant_source = Enterprise_identity | Resource_authorization

type auth_failure =
  | Invalid_grant of grant_source
  | Insufficient_user_authentication of grant_source
  | Identity_client_rejected
  | Reauthentication_required

let auth_failure_display = function
  | Invalid_grant _ -> "invalid_grant"
  | Insufficient_user_authentication _ ->
      "insufficient_user_authentication"
  | Identity_client_rejected ->
      "enterprise identity rejected the OAuth client"
  | Reauthentication_required ->
      "enterprise identity requires authentication"

(* anyhow error with an optional context layer over either
   an EmaAuthFailure, an EmaErrorDetail, or a plain message.
   [is_detail] records an EmaErrorDetail in the chain, which
   enterprise login prefers over its own operation label. *)
type error = {
  context : string option;
  failure : auth_failure option;
  detail : string option;
  is_detail : bool;
}

let plain_error message =
  { context = None; failure = None; detail = Some message;
    is_detail = false }

let detail_error message =
  { context = None; failure = None; detail = Some message;
    is_detail = true }

let failure_error failure =
  { context = None; failure = Some failure; detail = None;
    is_detail = false }

let with_context context error = { error with context = Some context }

let error_display error =
  let base =
    match (error.failure, error.detail) with
    | Some failure, _ -> auth_failure_display failure
    | None, Some message -> message
    | None, None -> ""
  in
  match error.context with
  | Some context -> context ^ ": " ^ base
  | None -> base

(* ema_auth_policy.rs:240 ema_reauthentication_required:
   the static message is the anyhow context over the
   ReauthenticationRequired failure. *)
let ema_reauthentication_required message =
  with_context message (failure_error Reauthentication_required)

(* oauth/ema_identity.rs sanitize_ema_credential_error:
   discard storage/lock error chains (keyring diagnostics
   can include the account-scoped key); keep only an
   EmaAuthFailure classification under the fixed message,
   otherwise collapse to EmaErrorDetail(message). *)
let sanitize_ema_credential_error error message =
  match error.failure with
  | Some failure -> with_context message (failure_error failure)
  | None -> detail_error message

(* ============ ema_claims.rs (host decodes, we validate) ============ *)

let id_jag_token_type = "urn:ietf:params:oauth:token-type:id-jag"
let token_exchange_grant_type =
  "urn:ietf:params:oauth:grant-type:token-exchange"

(* signed_jwt failure wordings, in check order. *)
let signed_jwt_errors =
  [ "identity assertion is not a compact signed JWT";
    "identity assertion contains an empty JWT segment";
    "invalid identity assertion JWT header";
    "identity assertion is unsigned";
    "invalid identity assertion JWT claims" ]

type oidc_claims = {
  iss : string;
  sub : string;
  audience : [ `Single of string | `Multiple of string list ];
  azp : string option;
  exp : int;
}

(* oidc_identity: non-empty expected issuer/client first,
   then issuer+subject binding, then audience/azp rules
   (multiple audiences require azp = expected).  Expiry is
   deliberately not checked here. *)
let oidc_identity ~claims ~expected_issuer ~expected_audience =
  if trim expected_issuer = "" || trim expected_audience = "" then
    Error
      (plain_error
         "OIDC identity assertion requires a non-empty expected \
          issuer and client")
  else
    match claims with
    | Error _ as error -> error
    | Ok claims ->
        if claims.iss <> expected_issuer || trim claims.sub = "" then
          Error
            (plain_error
               "OIDC identity assertion issuer or subject does not \
                match the enterprise IdP")
        else
          let audience_matches, multiple_audiences =
            match claims.audience with
            | `Single value -> (value = expected_audience, false)
            | `Multiple values ->
                ( List.mem expected_audience values,
                  List.length values > 1 )
          in
          if
            (not audience_matches)
            || (match claims.azp with
               | Some party -> party <> expected_audience
               | None -> false)
            || (multiple_audiences
               && claims.azp <> Some expected_audience)
          then
            Error
              (plain_error
                 "OIDC identity assertion audience or authorized \
                  party does not match the IdP client")
          else Ok claims

(* oidc_issuer_hint: unverified issuer claim, explanatory
   only; never authority for refresh-token exchange. *)
let oidc_issuer_hint ~claims ~expected_issuer =
  match claims with
  | Ok claims -> claims.iss = expected_issuer
  | Error _ -> false

(* validate_oidc_identity_assertion: oidc_identity + expiry
   (exp <= now is expired). *)
let validate_oidc_identity_assertion ~claims ~expected_issuer
    ~expected_audience ~now_secs =
  match oidc_identity ~claims ~expected_issuer ~expected_audience with
  | Error _ as error -> error
  | Ok claims ->
      if claims.exp <= now_secs then
        Error (plain_error "OIDC identity assertion is expired")
      else Ok ()

(* ============ oauth/ema_identity.rs stored_ema_subject ============ *)

type subject_token_kind = Refresh_token_subject | Id_token_subject

(* Facts the host reads from the stored token response:
   decoded id_token claims (None when the extra field is
   absent or not a string) and whether a non-blank refresh
   token is present.  Values themselves never cross. *)
type stored_subject_facts = {
  id_token_claims : (oidc_claims, error) result option;
  refresh_present_nonblank : bool;
  now_secs : int;
}

(* stored_ema_subject: id_token required; with a refresh
   token the (possibly expired) ID token only corroborates
   the binding and the refresh token is the subject;
   without one the assertion itself must still be live. *)
let stored_ema_subject (tokens : Store.stored_oauth_tokens) facts =
  match facts.id_token_claims with
  | None ->
      Error
        (ema_reauthentication_required
           "enterprise IdP session has no OIDC ID token; sign in again")
  | Some claims ->
      if facts.refresh_present_nonblank then
        match
          oidc_identity ~claims ~expected_issuer:tokens.url
            ~expected_audience:tokens.client_id
        with
        | Ok _ -> Ok Refresh_token_subject
        | Error _ ->
            Error
              (ema_reauthentication_required
                 "stored enterprise IdP identity is invalid; sign in \
                  again")
      else
        match
          validate_oidc_identity_assertion ~claims
            ~expected_issuer:tokens.url
            ~expected_audience:tokens.client_id
            ~now_secs:facts.now_secs
        with
        | Ok () -> Ok Id_token_subject
        | Error _ ->
            Error
              (ema_reauthentication_required
                 "enterprise IdP ID token is expired or invalid; sign \
                  in again")

(* ============ ema_http_client.rs EmaRequestAuthority ============ *)

module Ema_request_authority = struct
  type t = {
    revoked : bool ref;
    is_current : unit -> bool;
    policy_current : bool option;
  }

  let make ~is_current =
    { revoked = ref false; is_current; policy_current = None }

  let with_policy t policy_current = { t with policy_current }

  (* child: own cancellation token, currency is the owner's
     is_revoked; response drain and policy are shared. *)
  let child t =
    {
      revoked = ref !(t.revoked);
      is_current = (fun () -> not (t.is_current ()));
      policy_current = t.policy_current;
    }

  let revoke t = t.revoked := true

  (* is_revoked (ema_http_client.rs:90): a stale authority
     revokes itself on first observation, then reports the
     token state.  An already-revoked authority does not
     re-run the currency check. *)
  let is_revoked t =
    if (not !(t.revoked)) && not (t.is_current ()) then revoke t;
    !(t.revoked)

  let revoked_authority_error =
    "enterprise MCP request authority was revoked"

  let check t =
    if is_revoked t then Error revoked_authority_error else Ok ()

  (* check_new_request: policy changes stop new dispatches
     without cancelling admitted responses. *)
  let check_new_request t =
    match check t with
    | Error _ as error -> error
    | Ok () -> (
        match t.policy_current with
        | Some false ->
            Error
              "enterprise MCP policy is updating or unavailable; \
               retry after it is applied"
        | Some true | None -> Ok ())
end

(* ============ ema_identity.rs ============ *)

type token_endpoint_auth_method =
  | Client_secret_basic
  | Client_secret_post

let token_endpoint_auth_method_name = function
  | Client_secret_basic -> "client_secret_basic"
  | Client_secret_post -> "client_secret_post"

(* McpEmaTokenEndpointAuthMethod default is Basic. *)
let default_token_endpoint_auth_method = Client_secret_basic

type client_authentication =
  | Auth_none
  | Auth_client_secret_basic
  | Auth_client_secret_post

type 'credentials ema_idp_identity = {
  token_endpoint : string;
  subject_token : subject_token_kind;
  credentials : 'credentials;
  client_authentication : client_authentication;
}

(* map_credentials (ema_identity.rs:57): only the lease is
   mapped; endpoint, subject and client auth carry over. *)
let map_credentials identity map =
  { identity with credentials = map identity.credentials }

(* ema_auth_policy resolve_ema_client_auth: a configured
   secret pins the registered method (RFC 8414 absent
   capabilities default to Basic; advertised capabilities
   validate, never select).  Without a secret, a method
   requires one, and public-client auth must be explicitly
   advertised as "none".  [secret] is presence+blankness
   only; [advertised] is None / malformed / method names. *)
let resolve_ema_client_auth ~advertised ~secret ~method_
    ~issuer_description =
  match secret with
  | Some secret_blank ->
      if secret_blank then
        Error
          (plain_error
             (issuer_description ^ " client secret must not be empty"))
      else
        let registered =
          Option.value method_
            ~default:default_token_endpoint_auth_method
        in
        let supported =
          match advertised with
          | None -> registered = Client_secret_basic
          | Some `Malformed -> false
          | Some (`Methods methods) ->
              List.mem
                (token_endpoint_auth_method_name registered)
                methods
        in
        if not supported then
          Error
            (plain_error
               (issuer_description
              ^ " does not support the registered token endpoint \
                 authentication method"))
        else
          Ok
            (match registered with
            | Client_secret_basic -> Auth_client_secret_basic
            | Client_secret_post -> Auth_client_secret_post)
  | None ->
      if method_ <> None then
        Error
          (plain_error
             (issuer_description
            ^ " token endpoint authentication method requires a \
               client secret"))
      else
        match advertised with
        | None ->
            Error
              (plain_error
                 (issuer_description
                ^ " does not explicitly advertise public-client \
                   token endpoint authentication"))
        | Some `Malformed ->
            Error
              (plain_error
                 (issuer_description
                ^ " advertised malformed token endpoint \
                   authentication methods"))
        | Some (`Methods methods) ->
            if not (List.mem "none" methods) then
              Error
                (plain_error
                   (issuer_description
                  ^ " does not support public-client token endpoint \
                     authentication"))
            else Ok Auth_none

(* validate_ema_oauth_endpoint / credential destination:
   HTTPS, or HTTP loopback; no userinfo or fragment.  URL
   parsing and host classification are host inputs. *)
type endpoint_facts = {
  parse_ok : bool;
  scheme : string;
  loopback : bool;
  has_username : bool;
  has_password : bool;
  has_fragment : bool;
}

let validate_ema_oauth_endpoint ~facts ~description =
  if not facts.parse_ok then
    Error (plain_error (description ^ " is not a valid URL"))
  else if
    facts.scheme <> "https"
    && not (facts.scheme = "http" && facts.loopback)
  then
    Error
      (plain_error
         (description ^ " must use HTTPS or an HTTP loopback address"))
  else if facts.has_username || facts.has_password || facts.has_fragment
  then
    Error
      (plain_error
         (description
        ^ " contains disallowed credentials or a URL fragment"))
  else Ok ()

(* advertised_capability: absent is unknown (None), a
   present non-array is malformed, otherwise membership. *)
let advertised_capability ~value ~expected ~description =
  match value with
  | None -> Ok None
  | Some `Malformed ->
      Error (plain_error (description ^ " is malformed"))
  | Some (`Values values) -> Ok (Some (List.mem expected values))

(* resolve_ema_idp_authorization_manager decision sequence
   over host discovery: endpoint validation, manager
   creation, allow_missing_issuer(false), metadata must be
   discovered (not synthesized), issuer must match exactly,
   token endpoint validated, then client-auth resolution. *)
type discovered_metadata = {
  metadata_issuer : string option;
  token_endpoint : string;
  token_endpoint_facts : endpoint_facts;
  auth_methods_advertised :
    [ `Malformed | `Methods of string list ] option;
  additional_fields : (string * [ `Malformed | `Values of string list ]) list;
}

let resolve_ema_idp_authorization_manager ~issuer ~issuer_facts
    ~create_manager ~resolve_metadata ~secret ~method_ =
  match
    validate_ema_oauth_endpoint ~facts:issuer_facts
      ~description:"enterprise IdP issuer"
  with
  | Error _ as error -> error
  | Ok () -> (
      match create_manager () with
      | Error message ->
          Error
            (with_context
               "failed to create enterprise IdP metadata discovery \
                client"
               (plain_error message))
      | Ok manager -> (
          match resolve_metadata manager with
          | Error error ->
              Error
                (with_context
                   "failed to discover enterprise IdP authorization \
                    metadata"
                   error)
          | Ok (`Synthesized _) ->
              Error
                (detail_error
                   "enterprise IdP must publish authorization \
                    metadata")
          | Ok (`Discovered metadata) ->
              if metadata.metadata_issuer <> Some issuer then
                Error
                  (detail_error
                     "enterprise IdP authorization metadata issuer \
                      does not match configuration")
              else
                match
                  validate_ema_oauth_endpoint
                    ~facts:metadata.token_endpoint_facts
                    ~description:"enterprise IdP token endpoint"
                with
                | Error _ as error -> error
                | Ok () -> (
                    match
                      resolve_ema_client_auth
                        ~advertised:metadata.auth_methods_advertised
                        ~secret ~method_
                        ~issuer_description:"enterprise IdP"
                    with
                    | Error _ as error -> error
                    | Ok authentication ->
                        Ok (manager, metadata, authentication))))

(* resolve_ema_idp_token_endpoint: adapter construction is
   host; then both ID-JAG capabilities must not be
   explicitly unadvertised (absent is tolerated). *)
let resolve_ema_idp_token_endpoint ~build_adapter ~discover ~secret
    ~method_ =
  match build_adapter () with
  | Error message -> Error (plain_error message)
  | Ok () -> (
      match discover ~secret ~method_ with
      | Error _ as error -> error
      | Ok (_manager, metadata, authentication) ->
          let capabilities =
            [ ( "identity_chaining_requested_token_types_supported",
                id_jag_token_type );
              ("grant_types_supported", token_exchange_grant_type) ]
          in
          let rec check = function
            | [] -> Ok (metadata.token_endpoint, authentication)
            | (name, expected) :: rest -> (
                match
                  advertised_capability
                    ~value:(List.assoc_opt name metadata.additional_fields)
                    ~expected ~description:name
                with
                | Error _ as error -> error
                | Ok (Some false) ->
                    Error
                      (plain_error
                         "enterprise IdP does not advertise the \
                          required ID-JAG token exchange capability")
                | Ok _ -> check rest)
          in
          check capabilities)

type idp_config = {
  idp_issuer : string;
  idp_client_id : string;
  idp_secret_blank : bool option;
  idp_method : token_endpoint_auth_method option;
}

(* resolve_ema_account_idp_identity (ema_identity.rs:73):
   blank refresh token is reauthentication; a configured
   secret must belong to the account client; ID-token
   claims corroborate; discovery failure is wrapped in the
   EmaErrorDetail context.  The refresh token is the
   subject; only its presence/blankness crosses here. *)
let resolve_ema_account_idp_identity ~idp ~client_id ~id_token_claims
    ~refresh_blank ~credentials ~resolve_token_endpoint =
  if refresh_blank then
    Error
      (ema_reauthentication_required
         "Codex account has no refresh token; sign in again")
  else if idp.idp_secret_blank <> None && client_id <> idp.idp_client_id
  then
    Error
      (plain_error
         "enterprise IdP client secret does not belong to the account \
          OAuth client")
  else
    match
      oidc_identity ~claims:id_token_claims
        ~expected_issuer:idp.idp_issuer ~expected_audience:client_id
    with
    | Error _ as error -> error
    | Ok _ -> (
        let secret =
          if client_id = idp.idp_client_id then idp.idp_secret_blank
          else None
        in
        match
          resolve_token_endpoint ~issuer:idp.idp_issuer ~secret
            ~method_:idp.idp_method
        with
        | Error error ->
            Error
              (with_context
                 "enterprise IdP discovery or validation failed" error)
        | Ok (token_endpoint, client_authentication) ->
            Ok
              {
                token_endpoint;
                subject_token = Refresh_token_subject;
                credentials;
                client_authentication;
              })

(* account_oidc_identity_is_usable (ema_identity.rs:113):
   expired ID tokens still corroborate the account record. *)
let account_oidc_identity_is_usable ~id_token_claims ~issuer ~client_id =
  match
    oidc_identity ~claims:id_token_claims ~expected_issuer:issuer
      ~expected_audience:client_id
  with
  | Ok _ -> true
  | Error _ -> false

(* account_oidc_issuer_hint (ema_identity.rs:118). *)
let account_oidc_issuer_hint ~id_token_claims ~issuer =
  oidc_issuer_hint ~claims:id_token_claims ~expected_issuer:issuer

(* stored_ema_identity_is_usable (ema_identity.rs:123):
   url, bound issuer and client must all match, and the
   stored subject must resolve. *)
let stored_ema_identity_is_usable
    (tokens : Store.stored_oauth_tokens) ~issuer ~client_id ~facts =
  tokens.url = issuer
  && Store.bound_issuer tokens = Some issuer
  && tokens.client_id = client_id
  &&
  match stored_ema_subject tokens facts with
  | Ok _ -> true
  | Error _ -> false

type 'lease ema_idp_identity_request = {
  request_issuer : string;
  request_client_id : string;
  request_secret_blank : bool option;
  request_method : token_endpoint_auth_method option;
  request_credentials : Store.stored_oauth_tokens;
  request_lease : 'lease;
}

(* resolve_ema_idp_identity (ema_identity.rs:180) over the
   _in body: non-empty issuer/client, stored record bound
   to both, subject resolvable, discovery, then under the
   credential lock a blocking reread whose subject is the
   one exchanged.  Lock failure and reread-task failure
   collapse to fixed details; reread errors propagate. *)
let resolve_ema_idp_identity ~request ~facts ~resolve_token_endpoint
    ~acquire_lock ~reread =
  if trim request.request_issuer = "" || trim request.request_client_id = ""
  then
    Error
      (plain_error
         "ema_auth requires a non-empty enterprise IdP issuer and \
          client ID")
  else
    let credentials = request.request_credentials in
    if
      credentials.url <> request.request_issuer
      || Store.bound_issuer credentials <> Some request.request_issuer
      || credentials.client_id <> request.request_client_id
    then
      Error
        (plain_error
           "stored enterprise IdP credentials do not match the \
            configured issuer and client")
    else
      match stored_ema_subject credentials facts with
      | Error _ as error -> error
      | Ok _ -> (
          match
            resolve_token_endpoint ~issuer:request.request_issuer
              ~secret:request.request_secret_blank
              ~method_:request.request_method
          with
          | Error error ->
              Error
                (with_context
                   "enterprise IdP discovery or validation failed"
                   error)
          | Ok (token_endpoint, client_authentication) -> (
              match
                acquire_lock ~server_name:credentials.server_name
                  ~url:request.request_issuer
              with
              | Error _ ->
                  Error
                    (detail_error "failed to lock enterprise credentials")
              | Ok _lock -> (
                  match reread () with
                  | `Task_failed ->
                      Error
                        (detail_error
                           "enterprise IdP credential reread task \
                            failed")
                  | `Done (Error _ as error) -> error
                  | `Done (Ok latest) -> (
                      match stored_ema_subject latest facts with
                      | Error _ as error -> error
                      | Ok subject_token ->
                          Ok
                            {
                              token_endpoint;
                              subject_token;
                              credentials = request.request_lease;
                              client_authentication;
                            }))))

(* ============ enterprise_oauth_login.rs ============ *)

(* Generation file host surface: current/replace over the
   32-byte generation record; labels stand for generations. *)
type generation_file = {
  generation_current : unit -> (string option, error) result;
  generation_replace : unit -> (string, error) result;
}

type enterprise_credential_guard = {
  guard_credential_name : string;
  guard_issuer : string;
  guard_keyring_backend : Store.keyring_backend_kind;
  guard_generation_file : generation_file;
  guard_lock : string;
}

(* EnterpriseOAuthCredentialGuard::acquire: refresh lock
   first (diagnostics suppressed), then open the
   login-attempt generation file under it. *)
let acquire_enterprise_guard ~credential_name ~issuer ~keyring_backend
    ~acquire_lock ~open_generation_file =
  match acquire_lock ~server_name:credential_name ~url:issuer with
  | Error _ -> Error (plain_error "failed to lock enterprise credentials")
  | Ok lock -> (
      match
        open_generation_file ~credential_name ~issuer
          ~kind:Store.Generation_login_attempt ~lock
      with
      | Error _ ->
          Error (plain_error "failed to open enterprise login generation")
      | Ok generation_file ->
          Ok
            {
              guard_credential_name = credential_name;
              guard_issuer = issuer;
              guard_keyring_backend = keyring_backend;
              guard_generation_file = generation_file;
              guard_lock = lock;
            })

(* acquire_for_logout (enterprise_oauth_login.rs:59):
   Disabled storage is a no-op guard; every other mode
   still locks (logout must invalidate pending logins). *)
let acquire_for_logout ~credential_name ~issuer ~store_mode
    ~keyring_backend ~acquire =
  if store_mode = Store.Store_disabled then Ok None
  else
    match acquire ~credential_name ~issuer ~keyring_backend with
    | Ok guard -> Ok (Some guard)
    | Error _ as error -> error

(* delete_tokens (enterprise_oauth_login.rs:100): persist a
   fresh generation before deletion so no successful logout
   admits an earlier login; keyring diagnostics (which
   include the account-scoped key) are discarded wholesale.
   Always the Keyring enabled mode. *)
let delete_tokens guard ~delete_with_lock_held =
  match guard.guard_generation_file.generation_replace () with
  | Error _ ->
      Error (plain_error "failed to invalidate pending enterprise sign-ins")
  | Ok _generation -> (
      match
        delete_with_lock_held ~lock:guard.guard_lock
          ~server_name:guard.guard_credential_name
          ~url:guard.guard_issuer ~store_mode:Store.Enabled_keyring
          ~keyring_backend:guard.guard_keyring_backend
      with
      | Ok deleted -> Ok deleted
      | Error _ ->
          Error (plain_error "failed to delete enterprise credentials"))

(* delete_enterprise_oauth_tokens (enterprise_oauth_login.rs:122):
   Disabled -> Ok(false) without touching storage. *)
let delete_enterprise_oauth_tokens ~credential_name ~issuer ~store_mode
    ~keyring_backend ~acquire ~delete_with_lock_held =
  match
    acquire_for_logout ~credential_name ~issuer ~store_mode
      ~keyring_backend ~acquire
  with
  | Error _ as error -> error
  | Ok None -> Ok false
  | Ok (Some guard) -> delete_tokens guard ~delete_with_lock_held

(* OAuth login flow host surface.  [callback_closed] is the
   captured future: awaiting it after drop proves the
   callback listener released its port. *)
type oauth_login_flow = {
  flow_authorization_url : string;
  flow_callback_closed : unit -> unit;
  flow_drop : unit -> unit;
  flow_spawn_completion : unit -> string;
}

type enterprise_login_handle = {
  handle_flow : oauth_login_flow;
  handle_keyring_backend : Store.keyring_backend_kind;
  handle_generation : string;
}

(* callback_closed (enterprise_oauth_login.rs:156):
   delegate to the flow's captured future. *)
let enterprise_callback_closed handle =
  handle.handle_flow.flow_callback_closed

type enterprise_login_request = {
  login_credential_name : string;
  login_issuer : string;
  login_client_id : string;
  login_secret_blank : bool option;
  login_method : token_endpoint_auth_method option;
  login_store_mode : Store.store_mode;
  login_keyring_backend : Store.keyring_backend_kind;
  login_callback_port : int option;
  login_callback_url : string option;
  login_timeout_secs : int option;
  login_redirect_mode : string;
}

(* The OauthLoginFlow::new argument bundle the enterprise
   start constructs: keyring-only storage, openid +
   offline_access scopes, host-registered client, Auto
   registration, no resource, no browser launch, no global
   callback URL. *)
type login_flow_request = {
  flow_server_name : string;
  flow_server_url : string;
  flow_store_mode : Store.store_mode;
  flow_keyring_backend : Store.keyring_backend_kind;
  flow_http_headers : (string * string) list option;
  flow_env_http_headers : (string * string) list option;
  flow_scopes : string list;
  flow_oauth_client_id : string option;
  flow_oauth_secret_blank : bool option;
  flow_oauth_method : token_endpoint_auth_method option;
  flow_purpose : [ `Mcp | `Enterprise_idp ];
  flow_registration : [ `Auto ];
  flow_oauth_resource : string option;
  flow_launch_browser : bool;
  flow_callback_port : int option;
  flow_callback_url : string option;
  flow_global_callback_url : string option;
  flow_timeout_secs : int option;
  flow_redirect_mode : string;
}

(* perform_enterprise_oauth_login_return_url
   (enterprise_oauth_login.rs:234): storage gate, observe
   the login generation, start the flow (detail errors keep
   their sanitized message, others gain the start label),
   then re-acquire and require the generation unchanged
   before replacing it; any failure there drops the flow
   and awaits callback closure before returning. *)
let perform_enterprise_oauth_login_return_url ~request ~acquire_guard
    ~new_flow =
  match Store.ensure_oauth_storage_enabled request.login_store_mode with
  | Error message -> Error (plain_error message)
  | Ok _enabled -> (
      let observed =
        match
          acquire_guard ~credential_name:request.login_credential_name
            ~issuer:request.login_issuer
            ~keyring_backend:request.login_keyring_backend
        with
        | Error _ as error -> error
        | Ok guard -> (
            match guard.guard_generation_file.generation_current () with
            | Ok generation -> Ok generation
            | Error _ ->
                Error
                  (plain_error
                     "failed to read enterprise login generation"))
      in
      match observed with
      | Error _ as error -> error
      | Ok observed_generation -> (
          let flow_request =
            {
              flow_server_name = request.login_credential_name;
              flow_server_url = request.login_issuer;
              flow_store_mode = Store.Store_keyring;
              flow_keyring_backend = request.login_keyring_backend;
              flow_http_headers = None;
              flow_env_http_headers = None;
              flow_scopes = [ "openid"; "offline_access" ];
              flow_oauth_client_id = Some request.login_client_id;
              flow_oauth_secret_blank = request.login_secret_blank;
              flow_oauth_method = request.login_method;
              flow_purpose = `Enterprise_idp;
              flow_registration = `Auto;
              flow_oauth_resource = None;
              flow_launch_browser = false;
              flow_callback_port = request.login_callback_port;
              flow_callback_url = request.login_callback_url;
              flow_global_callback_url = None;
              flow_timeout_secs = request.login_timeout_secs;
              flow_redirect_mode = request.login_redirect_mode;
            }
          in
          match new_flow flow_request with
          | Error error ->
              if error.is_detail then Error error
              else
                Error
                  (with_context
                     "failed to start enterprise IdP authorization"
                     error)
          | Ok flow -> (
              let generation =
                match
                  acquire_guard
                    ~credential_name:request.login_credential_name
                    ~issuer:request.login_issuer
                    ~keyring_backend:request.login_keyring_backend
                with
                | Error _ as error -> error
                | Ok guard -> (
                    match
                      guard.guard_generation_file.generation_current ()
                    with
                    | Error _ ->
                        Error
                          (plain_error
                             "failed to read enterprise login \
                              generation")
                    | Ok current ->
                        if current <> observed_generation then
                          Error
                            (plain_error
                               "enterprise login changed during \
                                replacement setup")
                        else
                          match
                            guard.guard_generation_file
                              .generation_replace ()
                          with
                          | Ok generation -> Ok generation
                          | Error _ ->
                              Error
                                (plain_error
                                   "failed to start enterprise login \
                                    generation"))
              in
              match generation with
              | Ok generation ->
                  Ok
                    {
                      handle_flow = flow;
                      handle_keyring_backend =
                        request.login_keyring_backend;
                      handle_generation = generation;
                    }
              | Error _ as error ->
                  let callback_closed = flow.flow_callback_closed in
                  flow.flow_drop ();
                  callback_closed ();
                  error)))

(* ============ oauth.rs stored snapshot / save / delete ============ *)

(* stored_oauth_credential_snapshot (oauth.rs:357): policy
   resolution, then pin tokens+store as a snapshot. *)
let stored_oauth_credential_snapshot ~server_name ~url ~store_mode
    ~keyring_backend ~resolve_policy =
  match
    resolve_policy ~server_name ~url ~store_mode ~keyring_backend
  with
  | Error _ as error -> error
  | Ok None -> Ok None
  | Ok (Some resolved) ->
      Ok
        (Some
           (Store.snapshot_new resolved.Store.tokens resolved.Store.store))

(* Telemetry observation host surface: attempts and secure
   errors are recorded by store label only. *)
type storage_observation = {
  record_save_attempt :
    Store.telemetry_store -> (unit, error) result -> unit;
  record_load_attempt :
    Store.telemetry_store -> (Store.stored_oauth_tokens option, error) result -> unit;
  record_secure_error : error -> unit;
}

let telemetry_keyring = Store.telemetry_keyring_store

(* invalidate_enterprise_credential_version
   (oauth/enterprise_generation.rs:99): only ema-idp:
   names carry a credential version; replace it under the
   caller's lock.  Runs on every save/delete. *)
let invalidate_enterprise_credential_version ~credential_name ~issuer
    ~lock ~open_generation_file =
  if Store.invalidate_credential_version_applies credential_name then
    match
      open_generation_file ~credential_name ~issuer
        ~kind:Store.Generation_credential ~lock
    with
    | Error _ as error -> error
    | Ok generation_file -> (
        match generation_file.generation_replace () with
        | Ok _generation -> Ok ()
        | Error _ as error -> error)
  else Ok ()

(* save_oauth_tokens_with_lock_held (oauth.rs:539):
   invalidate the enterprise version first, then dispatch
   on the enabled mode; File/Keyring record their attempt
   (Keyring also the secure error), Auto's fallback helper
   records internally. *)
let save_oauth_tokens_with_lock_held ~lock ~server_name ~tokens
    ~store_mode ~keyring_backend ~invalidate ~observation
    ~save_auto ~save_file ~save_keyring =
  match invalidate ~credential_name:server_name ~issuer:tokens.Store.url ~lock with
  | Error _ as error -> error
  | Ok () -> (
      match store_mode with
      | Store.Enabled_auto ->
          save_auto ~keyring_backend ~server_name ~tokens
      | Store.Enabled_file ->
          let result = save_file ~tokens in
          observation.record_save_attempt Store.Tel_file result;
          result
      | Store.Enabled_keyring ->
          let result =
            save_keyring ~store_mode ~keyring_backend ~server_name
              ~tokens
          in
          observation.record_save_attempt
            (telemetry_keyring keyring_backend)
            result;
          (match result with
          | Error error -> observation.record_secure_error error
          | Ok () -> ());
          result)

(* delete_oauth_tokens_with_lock_held (oauth.rs:719):
   invalidate first, then delete from keyring and file. *)
let delete_oauth_tokens_with_lock_held ~lock ~server_name ~url
    ~store_mode ~keyring_backend ~invalidate ~delete_from_stores =
  match invalidate ~credential_name:server_name ~issuer:url ~lock with
  | Error _ as error -> error
  | Ok () ->
      delete_from_stores ~store_mode ~keyring_backend ~server_name ~url

(* OAuthPersistor::stored_credentials (oauth.rs:865) and
   OAuthCredentialStore::stored_credentials
   (oauth/credential_store.rs:171): the cached record with
   derived expires_in stripped. *)
let persistor_stored_credentials last_credentials =
  Option.map Store.normalized_oauth_credentials last_credentials

let credential_store_stored_credentials last_credentials =
  Option.map Store.normalized_oauth_credentials last_credentials

(* ============ oauth/ema_identity.rs pin / acquire / invalidate / load ============ *)

type ema_credential_snapshot = {
  pinned_snapshot : Store.credential_snapshot;
  pinned_version : string;
}

type ema_credential_lease = {
  lease_snapshot : Store.credential_snapshot;
}

let ema_lease_debug = Store.ema_lease_debug

(* load_ema_credentials (oauth/ema_identity.rs:258): file
   storage refuses; reread only the pinned keyring
   authority, strip derived expires_in, and require the
   whole atomic login record unchanged plus a bound issuer
   equal to the url; then the subject must resolve. *)
let load_ema_credentials (snapshot : Store.credential_snapshot) ~facts
    ~load_from_store =
  if snapshot.store.backend = Store.Resolved_file then
    Error
      (plain_error "enterprise IdP credentials require keyring storage")
  else
    let previous = snapshot.credentials in
    match
      load_from_store ~store:snapshot.store
        ~server_name:previous.server_name ~url:previous.url
    with
    | Error _ ->
        Error
          (plain_error
             "failed to read enterprise IdP credentials from keyring")
    | Ok None ->
        Error
          (ema_reauthentication_required
             "enterprise IdP credentials were removed; sign in again")
    | Ok (Some latest) ->
        let latest = Store.normalized_oauth_credentials latest in
        if
          (not (Store.stored_tokens_equal latest previous))
          || Store.bound_issuer previous <> Some previous.url
        then
          Error
            (ema_reauthentication_required
               "enterprise IdP identity changed; sign in again and \
                reconnect")
        else
          match stored_ema_subject latest facts with
          | Error _ as error -> error
          | Ok _subject -> Ok latest

(* pin_ema_credentials (oauth/ema_identity.rs:94) over the
   _in body: enterprise namespace required, lock, blocking
   reread+validate, then read the credential version,
   creating it when absent.  Errors sanitize to the pin
   message; task failure is its own detail. *)
let pin_ema_credentials (snapshot : Store.credential_snapshot)
    ~acquire_lock ~blocking =
  if not (Store.starts "ema-idp:" snapshot.credentials.server_name) then
    Error
      (plain_error "enterprise credentials require the enterprise namespace")
  else
    match
      acquire_lock ~server_name:snapshot.credentials.server_name
        ~url:snapshot.credentials.url
    with
    | Error _ ->
        Error (detail_error "failed to lock enterprise credentials")
    | Ok lock -> (
        match blocking ~lock ~snapshot with
        | `Task_failed ->
            Error
              (detail_error "enterprise credential pinning task failed")
        | `Done result -> (
            match result with
            | Ok pinned -> Ok pinned
            | Error error ->
                Error
                  (sanitize_ema_credential_error error
                     "failed to pin enterprise credentials")))

(* The blocking pin step, for hosts wiring [blocking]:
   load_ema_credentials, open the credential generation
   file, current version or replace to create one. *)
let pin_blocking_step ~snapshot ~facts ~load_from_store
    ~open_generation_file ~lock =
  match load_ema_credentials snapshot ~facts ~load_from_store with
  | Error _ as error -> error
  | Ok _latest -> (
      match
        open_generation_file
          ~credential_name:snapshot.credentials.server_name
          ~issuer:snapshot.credentials.url
          ~kind:Store.Generation_credential ~lock
      with
      | Error _ as error -> error
      | Ok generation_file -> (
          match generation_file.generation_current () with
          | Error _ as error -> error
          | Ok (Some version) ->
              Ok { pinned_snapshot = snapshot; pinned_version = version }
          | Ok None -> (
              match generation_file.generation_replace () with
              | Error _ as error -> error
              | Ok version ->
                  Ok
                    {
                      pinned_snapshot = snapshot;
                      pinned_version = version;
                    })))

(* acquire_current_ema_credentials (oauth/ema_identity.rs:146):
   lock, then compare the current credential version with
   the pinned one without reading the keyring; a change is
   reauthentication.  Errors sanitize to validate. *)
let acquire_current_ema_credentials pinned ~acquire_lock ~blocking =
  let credentials = pinned.pinned_snapshot.credentials in
  match
    acquire_lock ~server_name:credentials.server_name
      ~url:credentials.url
  with
  | Error _ ->
      Error (detail_error "failed to lock enterprise credentials")
  | Ok lock -> (
      match blocking ~lock ~pinned with
      | `Task_failed ->
          Error
            (detail_error "enterprise credential validation task failed")
      | `Done result -> (
          match result with
          | Ok lease -> Ok lease
          | Error error ->
              Error
                (sanitize_ema_credential_error error
                   "failed to validate enterprise credentials")))

let acquire_blocking_step ~pinned ~open_generation_file ~lock =
  let credentials = pinned.pinned_snapshot.credentials in
  match
    open_generation_file ~credential_name:credentials.server_name
      ~issuer:credentials.url ~kind:Store.Generation_credential ~lock
  with
  | Error _ as error -> error
  | Ok generation_file -> (
      match generation_file.generation_current () with
      | Error _ as error -> error
      | Ok current ->
          if current <> Some pinned.pinned_version then
            Error
              (ema_reauthentication_required
                 "enterprise credentials changed; reconnect")
          else Ok { lease_snapshot = pinned.pinned_snapshot })

(* invalidate_ema_credentials_if_current
   (oauth/ema_identity.rs:186) over the _in body: lock,
   caller currency check, then blocking: version still
   pinned, stored record still identical, not cancelled ->
   invalidate version and delete.  Any drift is a no-op
   Ok.  Task failure wording is a plain anyhow message. *)
let invalidate_ema_credentials_if_current pinned ~is_current
    ~acquire_lock ~blocking =
  let credentials = pinned.pinned_snapshot.credentials in
  match
    acquire_lock ~server_name:credentials.server_name
      ~url:credentials.url
  with
  | Error _ ->
      Error (detail_error "failed to lock enterprise credentials")
  | Ok lock ->
      if not (is_current ()) then Ok ()
      else
        match blocking ~lock ~pinned with
        | `Task_failed ->
            Error
              (plain_error "enterprise credential invalidation task failed")
        | `Done result -> (
            match result with
            | Ok () -> Ok ()
            | Error error ->
                Error
                  (sanitize_ema_credential_error error
                     "failed to invalidate enterprise credentials"))

let invalidate_blocking_step ~pinned ~cancelled ~open_generation_file
    ~load_from_store ~invalidate_version ~delete_from_store ~lock =
  let snapshot = pinned.pinned_snapshot in
  let previous = snapshot.credentials in
  match
    open_generation_file ~credential_name:previous.server_name
      ~issuer:previous.url ~kind:Store.Generation_credential ~lock
  with
  | Error _ as error -> error
  | Ok generation_file -> (
      match generation_file.generation_current () with
      | Error _ as error -> error
      | Ok current ->
          if current <> Some pinned.pinned_version then Ok ()
          else
            match
              load_from_store ~store:snapshot.store
                ~server_name:previous.server_name ~url:previous.url
            with
            | Error _ as error -> error
            | Ok None -> Ok ()
            | Ok (Some latest) ->
                let latest = Store.normalized_oauth_credentials latest in
                if
                  Store.stored_tokens_equal latest previous
                  && not (cancelled ())
                then
                  match
                    invalidate_version
                      ~credential_name:previous.server_name
                      ~issuer:previous.url ~lock
                  with
                  | Error _ as error -> error
                  | Ok () ->
                      delete_from_store ~store:snapshot.store
                        ~server_name:previous.server_name
                        ~url:previous.url
                else Ok ())

(* ============ oauth/refresh_lock.rs ============ *)

let refresh_lock_dir = "mcp-oauth-locks"
let refresh_lock_acquire_timeout_secs =
  Store.refresh_lock_acquire_timeout_secs

let refresh_lock_retry_sleep_millis =
  Store.refresh_lock_retry_sleep_millis

let refresh_lock_contention_target =
  "codex_rmcp_client::oauth::refresh_lock::contention"

(* acquire_for_server (oauth/refresh_lock.rs:34): store
   key, CODEX_HOME, bounded acquire; failure context names
   the server. *)
let acquire_for_server ~server_name ~url ~compute_store_key
    ~find_codex_home ~acquire_in =
  match compute_store_key ~server_name ~url with
  | Error _ as error -> error
  | Ok store_key -> (
      match find_codex_home () with
      | Error _ as error -> error
      | Ok codex_home -> (
          match
            acquire_in ~codex_home ~store_key
              ~timeout_secs:refresh_lock_acquire_timeout_secs
          with
          | Ok lock -> Ok lock
          | Error error ->
              Error
                (with_context
                   (Printf.sprintf
                      "failed to acquire OAuth credential lock for %s"
                      server_name)
                   error)))

(* ============ oauth/refresh_transaction.rs ============ *)

let refresh_request_timeout_secs = Store.refresh_request_timeout_secs

(* refresh_if_needed_in (oauth/refresh_transaction.rs:45):
   cached expiry decides; the transaction runs in an owned
   task so caller cancellation cannot cancel persistence,
   its failure summary is logged inside the task, and a
   task failure gains the server context. *)
let refresh_if_needed_in ~server_name ~expires_at_millis ~now_millis
    ~spawn_transaction ~warn =
  if
    not
      (Store.token_needs_refresh ~now_millis expires_at_millis)
  then Ok ()
  else
    match spawn_transaction () with
    | `Task_failed ->
        Error
          (plain_error
             (Printf.sprintf "OAuth refresh task failed for server %s"
                server_name))
    | `Done result ->
        (match result with
        | Error error ->
            warn ~server_name ~refresh_reason:"expiry" ~error
              "MCP OAuth refresh transaction failed"
        | Ok () -> ());
        result

(* OAuthClientCredentials::resolve / validate /
   configure_for_refresh decision bodies (secret presence
   and blankness only). *)
type oauth_client_credentials = {
  credentials_client_id : string option;
  credentials_secret_blank : bool option;
}

let resolve_oauth_client_credentials ~config_client_id
    ~config_secret_blank =
  let client_id =
    match config_client_id with
    | Some id when non_blank id -> Some id
    | _ -> None
  in
  if config_secret_blank <> None && client_id = None then
    Error
      (plain_error "MCP OAuth client_secret requires a nonempty client_id")
  else if config_secret_blank = Some true then
    Error (plain_error "MCP OAuth client_secret must not be empty")
  else
    Ok
      {
        credentials_client_id = client_id;
        credentials_secret_blank = config_secret_blank;
      }

let validate_stored_client_id credentials ~stored_client_id =
  if
    credentials.credentials_secret_blank <> None
    && credentials.credentials_client_id <> Some stored_client_id
  then
    Error
      (with_context
         "Configured MCP OAuth client ID differs from stored \
          credentials; log in again"
         (plain_error "AuthorizationRequired"))
  else Ok ()

(* configure_for_refresh: validate again, then only a
   configured secret reconfigures the manager (application
   type cleared, stored client id + server url). *)
let configure_for_refresh credentials ~server_url ~stored_client_id
    ~configure_client =
  match validate_stored_client_id credentials ~stored_client_id with
  | Error _ as error -> error
  | Ok () -> (
      match credentials.credentials_secret_blank with
      | None -> Ok ()
      | Some _ ->
          configure_client ~client_id:stored_client_id ~server_url
            ~application_type:None)

(* stage_tokens_in_manager (oauth/refresh_transaction.rs:367):
   refresh scopes are set from the granted scopes first,
   then an in-memory store save (client id, token response,
   granted scopes, received-at secs, issuer) and only then
   the manager adopts the store. *)
let stage_tokens_in_manager ~tokens ~now_secs ~set_refresh_scopes
    ~save_to_memory_store ~set_credential_store =
  let granted_scopes = Store.granted_scopes tokens in
  set_refresh_scopes granted_scopes;
  match
    save_to_memory_store ~client_id:tokens.Store.client_id
      ~granted_scopes ~token_received_at:now_secs
      ~issuer:tokens.Store.issuer
  with
  | Error error ->
      Error (with_context Store.stage_tokens_context error)
  | Ok store ->
      set_credential_store store;
      Ok ()

(* install_tokens_in_manager (oauth/refresh_transaction.rs:349):
   resolve+validate configured credentials, stage, adopt
   from store, configure for refresh. *)
let install_tokens_in_manager ~tokens ~oauth_config ~stage
    ~initialize_from_store ~configure =
  match
    resolve_oauth_client_credentials
      ~config_client_id:(Option.bind oauth_config fst)
      ~config_secret_blank:(Option.bind oauth_config snd)
  with
  | Error _ as error -> error
  | Ok credentials -> (
      match
        validate_stored_client_id credentials
          ~stored_client_id:tokens.Store.client_id
      with
      | Error _ as error -> error
      | Ok () -> (
          match stage ~tokens with
          | Error _ as error -> error
          | Ok () -> (
              match initialize_from_store () with
              | Error error ->
                  Error (with_context Store.install_tokens_context error)
              | Ok () ->
                  configure credentials ~server_url:tokens.Store.url
                    ~stored_client_id:tokens.Store.client_id)))

(* ============ oauth/resolved_store.rs try policy ============ *)

(* try_resolve_oauth_tokens_from_store_policy
   (oauth/resolved_store.rs:481): Disabled -> None; each
   load attempt is observed, keyring errors also record
   the secure error; Auto falls back to file on missing or
   backend error (keyring context chained over a file
   failure) but never on a store-lock failure. *)
let try_resolve_oauth_tokens_from_store_policy ~server_name ~url
    ~store_mode ~keyring_backend ~observation ~try_load =
  match Store.enabled_store_mode_of_config store_mode with
  | None -> Ok None
  | Some enabled ->
      let load store =
        let store =
          Store.resolved_with_policy store enabled keyring_backend
        in
        let result = try_load ~store ~server_name ~url in
        observation.record_load_attempt
          (Store.telemetry_resolved_store store)
          (match result with
          | Ok tokens -> Ok tokens
          | Error error -> Error error);
        (match (store.Store.backend, result) with
        | Store.Resolved_keyring _, Error error ->
            observation.record_secure_error error
        | _ -> ());
        match result with
        | Ok (Some tokens) -> Ok (Some { Store.tokens; store })
        | Ok None -> Ok None
        | Error _ as error -> error
      in
      let keyring = Store.resolved_keyring_store keyring_backend in
      let file = Store.resolved_file_store in
      (match enabled with
      | Store.Enabled_file -> load file
      | Store.Enabled_keyring -> load keyring
      | Store.Enabled_auto -> (
          match load keyring with
          | Ok (Some _ as resolved) -> Ok resolved
          | Ok None -> load file
          | Error error when error.detail = Some "OAuthStoreLockFailure" ->
              Error error
          | Error keyring_error -> (
              match load file with
              | Ok _ as resolved -> resolved
              | Error file_error ->
                  Error
                    (with_context
                       (Printf.sprintf
                          "failed to read OAuth tokens from keyring: %s"
                          (error_display keyring_error))
                       file_error))))

(* ============ oauth/runtime.rs ============ *)

type oauth_runtime_kind = Legacy_runtime | Coordinated_runtime

type access_token_operation =
  | Get_access_token
  | Refresh_access_token of string (* rejected token label *)

type auth_error =
  | Auth_authorization_required
  | Auth_token_refresh_rejected
  | Auth_credential_store_error of string
  | Auth_internal_error of string
  | Auth_other of string

(* access_token body behind get/refresh: Legacy Get first
   tries the fresh cached token under the manager lock;
   otherwise Legacy takes the persistence guard before the
   manager lock (manager-before-credential order is kept
   for Coordinated).  Legacy Refresh compares the current
   token with the rejected one and only refreshes on a
   match.  TokenRefreshRejected collapses to
   AuthorizationRequired; Legacy persists under the manager
   lock before returning; the whole operation is an owned
   task under the proactive-refresh timeout scope. *)
let oauth_access_token ~kind ~operation ~fresh_access_token
    ~acquire_persistence_guard ~coordinated_access_token
    ~manager_get_access_token ~manager_current_token_label
    ~manager_refresh_token ~persist_with_manager ~spawn_scoped ~warn =
  let run () =
    let guard =
      match (kind, operation) with
      | Legacy_runtime, Get_access_token -> (
          match fresh_access_token () with
          | Error _ as error -> `Return error
          | Ok (Some token) -> `Return (Ok token)
          | Ok None -> `Guard)
      | _ -> `Guard
    in
    match guard with
    | `Return result -> result
    | `Guard -> (
        let persistence_guard =
          match kind with
          | Legacy_runtime -> acquire_persistence_guard ()
          | Coordinated_runtime -> Ok None
        in
        match persistence_guard with
        | Error _ as error -> error
        | Ok persistence_guard -> (
            let result =
              match (kind, operation) with
              | Coordinated_runtime, _ ->
                  coordinated_access_token operation
              | Legacy_runtime, Get_access_token ->
                  manager_get_access_token ()
              | Legacy_runtime, Refresh_access_token rejected -> (
                  match manager_current_token_label () with
                  | Error _ as error -> error
                  | Ok None -> Error Auth_authorization_required
                  | Ok (Some current) ->
                      if current <> rejected then
                        manager_get_access_token ()
                      else manager_refresh_token ())
            in
            match result with
            | Error Auth_token_refresh_rejected ->
                Error Auth_authorization_required
            | Error _ as error -> error
            | Ok token -> (
                match (kind, persistence_guard) with
                | Legacy_runtime, Some guard -> (
                    match persist_with_manager guard with
                    | Ok () -> Ok token
                    | Error _ ->
                        Error
                          (Auth_credential_store_error
                             "failed to persist MCP OAuth credentials"))
                | _ -> Ok token)))
  in
  match spawn_scoped run with
  | `Task_failed ->
      Error (Auth_internal_error "MCP OAuth task failed")
  | `Done result ->
      (match result with
      | Error _ -> warn "MCP OAuth access-token operation failed"
      | Ok _ -> ());
      result

(* get_access_token (oauth/runtime.rs:87). *)
let get_access_token ~access_token =
  access_token Get_access_token

(* refresh_access_token (oauth/runtime.rs:91): the rejected
   token label is carried for the compare-and-refresh. *)
let refresh_access_token ~access_token ~rejected_access_token =
  access_token (Refresh_access_token rejected_access_token)

(* cleanup_access_token: manager lock, then cached
   credentials only (Legacy persistor / Coordinated store);
   the access-token label is the host's. *)
let cleanup_access_token ~kind ~legacy_stored ~coordinated_stored
    ~access_token_label =
  let credentials =
    match kind with
    | Legacy_runtime -> legacy_stored ()
    | Coordinated_runtime -> coordinated_stored ()
  in
  Option.map access_token_label credentials

(* ============ perform_oauth_login.rs ============ *)

type oauth_login_handle = {
  login_authorization_url : string;
  login_completion : string;
}

(* callback_closed (perform_oauth_login.rs:871): clone of
   the cancellation token's owned future. *)
let oauth_flow_callback_closed flow = flow.flow_callback_closed

(* perform_oauth_login_silent (perform_oauth_login.rs:159):
   the browser-output variant with emit_browser_url=false;
   every other argument passes through in order. *)
let perform_oauth_login_silent ~server_name ~server_url ~store_mode
    ~keyring_backend ~http_headers ~env_http_headers ~scopes
    ~oauth_client_id ~oauth_secret_blank ~oauth_method
    ~client_registration ~oauth_resource ~callback_port ~callback_url
    ~global_callback_url ~redirect_mode
    ~perform_with_browser_output =
  perform_with_browser_output ~server_name ~server_url ~store_mode
    ~keyring_backend ~http_headers ~env_http_headers ~scopes
    ~oauth_client_id ~oauth_secret_blank ~oauth_method
    ~client_registration ~oauth_resource ~callback_port ~callback_url
    ~global_callback_url ~emit_browser_url:false ~redirect_mode

(* perform_oauth_login_return_url (perform_oauth_login.rs:245):
   Mcp purpose, no browser launch; capture the authorization
   URL, spawn completion, hand both back. *)
let perform_oauth_login_return_url ~server_name ~server_url ~store_mode
    ~keyring_backend ~http_headers ~env_http_headers ~scopes
    ~oauth_client_id ~oauth_secret_blank ~oauth_method
    ~client_registration ~oauth_resource ~timeout_secs ~callback_port
    ~callback_url ~global_callback_url ~redirect_mode ~new_flow =
  let flow_request =
    {
      flow_server_name = server_name;
      flow_server_url = server_url;
      flow_store_mode = store_mode;
      flow_keyring_backend = keyring_backend;
      flow_http_headers = http_headers;
      flow_env_http_headers = env_http_headers;
      flow_scopes = scopes;
      flow_oauth_client_id = oauth_client_id;
      flow_oauth_secret_blank = oauth_secret_blank;
      flow_oauth_method = oauth_method;
      flow_purpose = `Mcp;
      flow_registration = client_registration;
      flow_oauth_resource = oauth_resource;
      flow_launch_browser = false;
      flow_callback_port = callback_port;
      flow_callback_url = callback_url;
      flow_global_callback_url = global_callback_url;
      flow_timeout_secs = timeout_secs;
      flow_redirect_mode = redirect_mode;
    }
  in
  match new_flow flow_request with
  | Error _ as error -> error
  | Ok flow ->
      let authorization_url = flow.flow_authorization_url in
      let completion = flow.flow_spawn_completion () in
      Ok
        {
          login_authorization_url = authorization_url;
          login_completion = completion;
        }

(* ============ oauth_callback.rs / oauth_http_client.rs ============ *)

(* append_callback_id_to_redirect_uri (oauth_callback.rs:104):
   parse first (invalid URI context), idempotent when the
   last path segment already is the callback id, otherwise
   append with exactly one slash.  URL normalization is the
   host's [parse_url]; the path append reuses the verified
   binding-semantics body. *)
let append_callback_id_to_redirect_uri ~parse_url ~redirect_uri
    ~callback_id =
  match parse_url redirect_uri with
  | Error _ ->
      Error
        (plain_error
           (Printf.sprintf "invalid redirect URI `%s`" redirect_uri))
  | Ok normalized ->
      Ok
        (Base.Mcp_auth.append_callback_id_to_redirect_uri normalized callback_id)

type oauth_discovery_timeout =
  | Discovery_capped of int (* seconds *)
  | Discovery_uncapped

type oauth_http_client_adapter = {
  adapter_http_client : string;
  adapter_default_headers : (string * string) list;
  adapter_resource_origin : string;
  adapter_timeout : oauth_discovery_timeout;
  adapter_has_configured_headers : bool;
  adapter_redirect_mode : string;
}

(* new_with_max_timeout_and_redirect_mode
   (oauth_http_client.rs:200): resource origin is parsed
   from the resource URL (parse error propagates), timeout
   is capped at max_timeout. *)
let new_with_max_timeout_and_redirect_mode ~http_client
    ~default_headers ~resource_url ~max_timeout_secs
    ~has_configured_headers ~redirect_mode ~parse_origin =
  match parse_origin resource_url with
  | Error _ as error -> error
  | Ok resource_origin ->
      Ok
        {
          adapter_http_client = http_client;
          adapter_default_headers = default_headers;
          adapter_resource_origin = resource_origin;
          adapter_timeout = Discovery_capped max_timeout_secs;
          adapter_has_configured_headers = has_configured_headers;
          adapter_redirect_mode = redirect_mode;
        }

(* ============ oauth_refresh_telemetry.rs / parent_socket_windows.rs ============ *)

(* trace_mcp_oauth_shutdown (oauth_refresh_telemetry.rs:17):
   fixed target/event, pid and reason only. *)
let trace_mcp_oauth_shutdown ~pid ~reason ~emit =
  emit
    ~target:"codex_otel.mcp_oauth"
    ~event_name:"codex.mcp.oauth.shutdown" ~pid ~reason

(* binding_field (parent_socket_windows.rs:38): deserialize,
   falling back to Default on any failure (missing or
   malformed binding fields never fail the parent socket
   handshake). *)
let binding_field ~deserialize ~default =
  match deserialize () with Ok value -> value | Error _ -> default

(* ============ oauth/test_support.rs + persistor tests ============ *)

(* warm_http_client (oauth/test_support.rs:23): one GET to a
   fresh mock server root, stop-redirect, fixed request id,
   no body/headers/timeout/streaming. *)
let warm_http_client ~start_mock_server ~http_request =
  let server_uri = start_mock_server () in
  http_request ~method_:"GET" ~url:server_uri ~headers:[]
    ~body:None ~timeout_ms:None ~redirect_policy:"stop"
    ~request_id:"test-client-warmup" ~stream_response:false

(* test_context (oauth/tests/persistor_tests.rs:1302):
   temp home, mock server with OAuth metadata mounted,
   expired tokens bound to {server}/mcp. *)
let test_context ~new_temp_home ~start_mock_server
    ~mount_oauth_metadata ~expired_tokens =
  let env = new_temp_home () in
  let server_uri = start_mock_server () in
  mount_oauth_metadata server_uri;
  let tokens = expired_tokens (server_uri ^ "/mcp") in
  (env, server_uri, tokens)

(* authorization_manager_for (oauth/tests/persistor_tests.rs:1310):
   route-aware client with reqwest-default proxy policy,
   empty default headers, manager over the token url, then
   install tokens with no OAuth config. *)
let authorization_manager_for ~tokens ~new_oauth_http_client
    ~new_manager ~install_tokens =
  let oauth_http_client =
    new_oauth_http_client ~proxy_policy:"reqwest_default"
      ~default_headers:[] ~resource_url:tokens.Store.url
  in
  match new_manager ~url:tokens.Store.url ~oauth_http_client with
  | Error _ as error -> error
  | Ok manager -> (
      match install_tokens ~manager ~tokens ~oauth_config:None with
      | Error _ as error -> error
      | Ok () -> Ok manager)
