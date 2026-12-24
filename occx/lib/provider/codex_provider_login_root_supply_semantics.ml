(* Completeness deepening round 6 (2026-12-24): login root supply
   and provider-auth selection semantics the generic naming-contract
   engine (codex_provider_surface_semantics) only pinned as computed
   plans.  Each function transcribes the upstream body at baseline
   52baeae for the pure decision surface of:

   - login/src/auth/default_client.rs (originator resolution and
     caching, first-party originator predicates, user-agent compose
     and sanitize, default headers, and the create_client /
     create_client_for_route(_async) / create_transport_for_routes
     decision ladders over managed policy, sensitive-header
     protection, sandbox, outbound-proxy policy and redirect
     policy);
   - login/src/outbound_proxy.rs (AuthRouteConfig construction,
     mutators, bootstrap factory selection and endpoint
     restriction);
   - login/src/auth/account_grant.rs (grant revision digest,
     same_credential / same_account_grant / same_account_login,
     owner_is_current and current_tokens gates);
   - login/src/auth/change_state.rs (AuthOwner with_oauth /
     is_current / equality / Debug, chatgpt_preference_key,
     AuthChangeState::compare_for_request, same_owner / same_login);
   - login/src/auth/manager/saved_accounts.rs (safe_to_auto_logout,
     supports_saved_accounts, selected-login gate, inactive logout
     filtering, saved-account listing, add-account gates,
     cache_saved_workspaces gates);
   - login/src/oauth/authorization.rs (authorization URL pair
     order, callback parameter extraction and validate ladder,
     state generation shape);
   - login/src/oauth_session_login.rs (status publish dedup,
     needs_login, start_login_if_missing, start_reauth_if_required,
     shares_credentials_with, login-required republish,
     lock_cached_token WouldBlock gate, login-control and session
     sharing retain/find-or-create);
   - login/src/token_data.rs (managed_session_id, plan-type
     display/raw/workspace predicates, parse_chatgpt_account_user_id);
   - model-provider/src/auth.rs (agent-identity session fallback,
     ResolvedProviderAuth constructors/owner/pool binding, agent
     identity header plan, expected-auth matching, refresh-after-
     unauthorized ladder, auth-manager-for-provider, resolve
     provider auth / for-scope ladders, bearer precedence,
     fedramp api-key gate, auth-provider-for-request, selection
     telemetry labels, auth-provider dispatch);
   - model-provider/src/gateway_auth.rs (session check, retry
     preparation, oauth session listing, header resolution plan,
     gateway auth error mapping);
   - model-provider/src/shared_state.rs (weak-cache retain /
     find / upgrade-or-create for command credentials, gateway
     OAuth sessions, gateway exports and AWS export/recovery);
   - model-provider/src/provider.rs + request_setup.rs
     (first-party auth path predicate, provider construction
     dispatch, gateway manager eager-construction errors,
     resolve_request_auth ladder, request_auth_owner, redirect
     policy override, http transport plan, resolve_request
     revision/redirect selection).

   Typed functions carry the upstream decision; the *_json adapters
   at the end let the registered surface functions delegate here
   over the JSON boundary used across the provider line.  Copy
   complete first; literals and error wording verbatim.  Live
   effects (HTTP sends, browser/device login, storage I/O, token
   refresh) stay with their owners; this module is the decision
   logic those owners call.  Credentials are never logged here:
   token values appear only as opaque presence/shape inputs. *)

module J = Codex_json
module U = Codex_encoding_utilities

(* ---------- small string helpers ---------- *)

let starts_with prefix s =
  let lp = String.length prefix in
  String.length s >= lp && String.sub s 0 lp = prefix

let trim_ascii s =
  (* Rust str::trim also strips Unicode whitespace; the identity
     comparisons below only ever see ASCII ids, and the ASCII arm
     is exact for them. *)
  let is_space c =
    c = ' ' || c = '\t' || c = '\n' || c = '\r' || c = '\x0c'
  in
  let n = String.length s in
  let rec first i = if i < n && is_space s.[i] then first (i + 1) else i in
  let rec last i = if i > 0 && is_space s.[i - 1] then last (i - 1) else i in
  let a = first 0 and b = last n in
  if b <= a then "" else String.sub s a (b - a)

let hex_of_bytes bytes =
  let buf = Buffer.create (String.length bytes * 2) in
  String.iter
    (fun c -> Buffer.add_string buf (Printf.sprintf "%02x" (Char.code c)))
    bytes;
  Buffer.contents buf

let sha256_hex s = hex_of_bytes (U.sha256 s)

(* http::HeaderValue::from_str validity: visible ASCII, spaces and
   tabs, and obs-text (128..=255); other control bytes reject. *)
let header_value_valid s =
  let ok = ref true in
  String.iter
    (fun c ->
      let code = Char.code c in
      if not (code = 9 || (code >= 32 && code <= 126) || code >= 128) then
        ok := false)
    s;
  !ok

(* ---------- login/src/auth/default_client.rs ---------- *)

let default_originator = "codex_cli_rs"

let codex_internal_originator_override_env_var =
  "CODEX_INTERNAL_ORIGINATOR_OVERRIDE"

let residency_header_name = "x-openai-internal-codex-residency"

let sandbox_env_var = "CODEX_SANDBOX"

let sandbox_seatbelt_value = "seatbelt"

(* is_sandboxed: env var equals exactly "seatbelt". *)
let is_sandboxed env_value = env_value = Some sandbox_seatbelt_value

type originator = { originator_value : string }

type originator_resolution = {
  resolved_originator : originator;
  (* tracing::error! wording when the chosen value is not a valid
     header value and the default is substituted. *)
  originator_error_log : string option;
}

(* get_originator_value: env override wins over the provided value,
   which wins over DEFAULT_ORIGINATOR; an invalid header value
   falls back to the default originator (not to the provided one). *)
let get_originator_value ~env_override ~provided =
  let value =
    match env_override with
    | Some v -> v
    | None -> (
        match provided with Some v -> v | None -> default_originator)
  in
  if header_value_valid value then
    { resolved_originator = { originator_value = value };
      originator_error_log = None }
  else
    {
      resolved_originator = { originator_value = default_originator };
      originator_error_log =
        Some
          (Printf.sprintf
             "Unable to turn originator override %s into header value: \
              failed to parse header value"
             value);
    }

type set_originator_error = Invalid_header_value | Already_initialized

type originator_slot = {
  slot_originator : originator option;
  (* The ORIGINATOR RwLock write guard could not be taken. *)
  slot_poisoned : bool;
}

(* set_default_originator: the provided value is validated first
   (even though the env override may replace it), then a poisoned
   lock or an already-set slot is AlreadyInitialized. *)
let set_default_originator slot ~env_override ~provided =
  if not (header_value_valid provided) then Error Invalid_header_value
  else if slot.slot_poisoned then Error Already_initialized
  else if slot.slot_originator <> None then Error Already_initialized
  else
    let resolution =
      get_originator_value ~env_override ~provided:(Some provided)
    in
    Ok
      ( { slot with slot_originator = Some resolution.resolved_originator },
        resolution )

type originator_read =
  | Originator_cached of originator
  | Originator_env_cached of originator * originator_slot
  | Originator_uncached of originator

(* originator(): a cached slot wins; otherwise the env override is
   resolved once and cached (a racing cached value wins over the
   freshly resolved one); with no env override the value is
   resolved on every call and never cached, so a later
   set_default_originator still takes effect. *)
let originator_read slot ~env_override =
  match slot.slot_originator with
  | Some cached -> Originator_cached cached
  | None -> (
      match env_override with
      | Some _ ->
          let resolution =
            get_originator_value ~env_override ~provided:None
          in
          if slot.slot_poisoned then
            Originator_uncached resolution.resolved_originator
          else
            Originator_env_cached
              ( resolution.resolved_originator,
                { slot with
                  slot_originator = Some resolution.resolved_originator
                } )
      | None ->
          let resolution =
            get_originator_value ~env_override:None ~provided:None
          in
          Originator_uncached resolution.resolved_originator)

type originator_header_decision =
  | Originator_header_unchanged
  | Originator_header_insert of string
  | Originator_header_ignored_invalid of string

(* add_originator_header: equal to the process originator is a
   no-op; a valid differing value is inserted under "originator";
   an invalid one is ignored with a warning. *)
let add_originator_header ~process_originator ~thread_originator =
  if thread_originator = process_originator then
    Originator_header_unchanged
  else if header_value_valid thread_originator then
    Originator_header_insert thread_originator
  else
    Originator_header_ignored_invalid
      "ignoring invalid thread originator header value: failed to parse \
       header value"

let is_first_party_originator value =
  value = default_originator || value = "codex-tui"
  || value = "codex_vscode" || starts_with "Codex " value

let is_first_party_chat_originator value =
  value = "codex_atlas" || value = "codex_chatgpt_desktop"

(* sanitize_user_agent: a valid candidate passes verbatim; else
   non-printable-ASCII chars become '_', and the sanitized string
   is used when non-empty and valid; else a valid fallback; else
   the process originator value.  The warning wording travels
   with the arm taken. *)
type user_agent_sanitization = {
  user_agent : string;
  user_agent_warning : string option;
}

let sanitize_user_agent ~candidate ~fallback ~process_originator =
  if header_value_valid candidate then
    { user_agent = candidate; user_agent_warning = None }
  else
    let sanitized =
      String.map
        (fun c -> if c >= ' ' && c <= '~' then c else '_')
        candidate
    in
    if sanitized <> "" && header_value_valid sanitized then
      {
        user_agent = sanitized;
        user_agent_warning =
          Some
            "Sanitized Codex user agent because provided suffix contained \
             invalid header characters";
      }
    else if header_value_valid fallback then
      {
        user_agent = fallback;
        user_agent_warning =
          Some
            "Falling back to base Codex user agent because provided suffix \
             could not be sanitized";
      }
    else
      {
        user_agent = process_originator;
        user_agent_warning =
          Some
            "Falling back to default Codex originator because base user \
             agent string is invalid";
      }

(* get_codex_user_agent: "{originator}/{version} ({os} {os_version};
   {arch}) {terminal}", arch defaults to "unknown", plus a trimmed
   non-empty suffix as " ({suffix})", then sanitized against the
   prefix. *)
let compose_user_agent ~originator_value ~build_version ~os_type ~os_version
    ~architecture ~terminal_user_agent ~suffix =
  let prefix =
    Printf.sprintf "%s/%s (%s %s; %s) %s" originator_value build_version
      os_type os_version
      (match architecture with Some a -> a | None -> "unknown")
      terminal_user_agent
  in
  let suffix_part =
    match suffix with
    | None -> ""
    | Some raw ->
        let trimmed = trim_ascii raw in
        if trimmed = "" then "" else Printf.sprintf " (%s)" trimmed
  in
  sanitize_user_agent ~candidate:(prefix ^ suffix_part) ~fallback:prefix
    ~process_originator:originator_value

type residency_requirement = Residency_us

(* default_headers: originator always; User-Agent only when the
   composed value parses as a header value; residency header only
   when a managed requirement is set (Us -> "us"). *)
let default_headers ~originator_value ~user_agent ~residency =
  let headers = [ ("originator", originator_value) ] in
  let headers =
    if header_value_valid user_agent then
      headers @ [ ("user-agent", user_agent) ]
    else headers
  in
  match residency with
  | None -> headers
  | Some Residency_us -> headers @ [ (residency_header_name, "us") ]

(* default_http_client_builder: HttpClientBuilder::new with the
   default headers and the ChatGPT Cloudflare cookie store. *)
let default_http_client_builder_plan =
  [ "new"; "default_headers"; "with_chatgpt_cloudflare_cookie_store" ]

type outbound_proxy_policy = Reqwest_default | Respect_system_proxy

type client_redirect_policy = Redirect_default | Redirect_reject

let client_redirect_policy_to_string = function
  | Redirect_default -> "default"
  | Redirect_reject -> "reject"

(* build_default_client: sandboxed builds go direct with the
   custom-CA fallback; otherwise the transport-default-proxy
   custom-CA fallback terminal. *)
type default_client_terminal =
  | Build_direct_with_custom_ca_fallback
  | Build_with_transport_default_proxy_and_custom_ca_fallback

let build_default_client_terminal ~sandboxed =
  if sandboxed then Build_direct_with_custom_ca_fallback
  else Build_with_transport_default_proxy_and_custom_ca_fallback

(* create_client / create_client_without_request_logging: the
   default builder (plus without_request_logging) into
   build_default_client. *)
let create_client_plan ~sandboxed ~without_request_logging =
  ( default_http_client_builder_plan
    @ (if without_request_logging then [ "without_request_logging" ] else []),
    build_default_client_terminal ~sandboxed )

type pool_fallback =
  | Pool_no_fallback
  | Pool_legacy_direct_proxy_and_custom_ca_fallback
  | Pool_legacy_custom_ca_fallback
  | Pool_direct_proxy

type routed_client_decision =
  | Routed_default_client of default_client_terminal
  | Routed_pool of {
      route_class : string;
      pool_fallback : pool_fallback;
      builder_arms : string list;
    }
  | Routed_respecting_outbound_proxy_policy

(* create_client_with_chatgpt_cookies: builder gains ChatGPT
   cookies and loses request logging; an unmanaged factory that
   does not protect sensitive headers keeps the legacy default
   client, otherwise a route-aware Api pool with the sandbox /
   reqwest-default fallback arms. *)
let create_client_with_chatgpt_cookies_decision ~network_policy_managed
    ~protects_sensitive_headers ~sandboxed ~outbound_proxy_policy =
  let builder_arms =
    default_http_client_builder_plan
    @ [ "with_chatgpt_cookies"; "without_request_logging" ]
  in
  if (not network_policy_managed) && not protects_sensitive_headers then
    Routed_default_client (build_default_client_terminal ~sandboxed)
  else
    let pool_fallback =
      if sandboxed then Pool_legacy_direct_proxy_and_custom_ca_fallback
      else if outbound_proxy_policy = Reqwest_default then
        Pool_legacy_custom_ca_fallback
      else Pool_no_fallback
    in
    Routed_pool { route_class = "api"; pool_fallback; builder_arms }

(* legacy_fallback in create_client_for_route_with_settings and
   the async twin: default redirect policy, or a factory that
   does not protect sensitive headers. *)
let route_legacy_fallback ~redirect_policy ~protects_sensitive_headers =
  redirect_policy = Redirect_default || not protects_sensitive_headers

(* Builder arms for a routed default client: Reject adds
   without_redirects; captured settings add with_reuse_key. *)
let routed_builder_arms ~redirect_policy ~has_settings ~without_logging =
  default_http_client_builder_plan
  @ (match redirect_policy with
     | Redirect_default -> []
     | Redirect_reject -> [ "without_redirects" ])
  @ (if has_settings then [ "with_reuse_key" ] else [])
  @ (if without_logging then [ "without_request_logging" ] else [])

(* create_client_for_route_with_builder ladder, in upstream order:
   managed policy, sensitive-header protection, or no legacy
   fallback forces the route-aware pool (sandbox picks legacy
   direct+CA vs plain direct by legacy_fallback; otherwise a
   legacy reqwest-default factory gains the legacy custom-CA
   fallback); then reqwest-default and sandboxed both keep the
   legacy default client; only the remaining arm resolves the
   outbound proxy policy per route. *)
let create_client_for_route_decision ~network_policy_managed
    ~protects_sensitive_headers ~legacy_fallback ~sandboxed
    ~outbound_proxy_policy ~route_class ~builder_arms =
  if network_policy_managed || protects_sensitive_headers
     || not legacy_fallback
  then
    let pool_fallback =
      if sandboxed then
        if legacy_fallback then
          Pool_legacy_direct_proxy_and_custom_ca_fallback
        else Pool_direct_proxy
      else if legacy_fallback && outbound_proxy_policy = Reqwest_default
      then Pool_legacy_custom_ca_fallback
      else Pool_no_fallback
    in
    Routed_pool { route_class; pool_fallback; builder_arms }
  else if outbound_proxy_policy = Reqwest_default then
    Routed_default_client (build_default_client_terminal ~sandboxed)
  else if sandboxed then
    Routed_default_client (build_default_client_terminal ~sandboxed)
  else Routed_respecting_outbound_proxy_policy

(* The async constructors serialize route-aware builds through a
   one-permit semaphore and run the sync ladder on a blocking
   thread; create_client_for_route_without_request_logging_async
   pins legacy_fallback = true and the without-logging builder. *)
let route_aware_client_build_permit_count = 1

let create_client_for_route_async_plan ~redirect_policy
    ~protects_sensitive_headers =
  ( route_aware_client_build_permit_count,
    route_legacy_fallback ~redirect_policy ~protects_sensitive_headers,
    routed_builder_arms ~redirect_policy ~has_settings:false
      ~without_logging:false )

let create_client_for_route_without_request_logging_async_plan =
  ( route_aware_client_build_permit_count,
    true,
    default_http_client_builder_plan @ [ "without_request_logging" ] )

type transport_decision =
  | Transport_from_default_client
  | Transport_from_pool of {
      route_class : string;
      pool_fallback : pool_fallback;
      builder_arms : string list;
    }

(* create_transport_for_routes_async: the legacy default client
   transport only when redirect policy is Default, policy is
   unmanaged, sensitive headers are unprotected, and the factory
   is reqwest-default or the process is sandboxed; otherwise a
   route-aware pool whose sandbox arm splits on redirect policy
   (Default -> legacy direct+CA, Reject -> direct) and whose
   reqwest-default legacy arm needs Default redirects. *)
let create_transport_for_routes_decision ~redirect_policy
    ~network_policy_managed ~protects_sensitive_headers ~sandboxed
    ~outbound_proxy_policy ~route_class =
  let transport_default_proxy = outbound_proxy_policy = Reqwest_default in
  if redirect_policy = Redirect_default
     && not network_policy_managed
     && not protects_sensitive_headers
     && (transport_default_proxy || sandboxed)
  then Transport_from_default_client
  else
    let pool_fallback =
      if sandboxed then
        match redirect_policy with
        | Redirect_default ->
            Pool_legacy_direct_proxy_and_custom_ca_fallback
        | Redirect_reject -> Pool_direct_proxy
      else if transport_default_proxy
              && redirect_policy = Redirect_default
      then Pool_legacy_custom_ca_fallback
      else Pool_no_fallback
    in
    Transport_from_pool
      {
        route_class;
        pool_fallback;
        builder_arms =
          routed_builder_arms ~redirect_policy ~has_settings:false
            ~without_logging:false;
      }

(* create_raw_auth_client: no Codex default headers; the auth
   route factory builds without request logging, class Auth.
   create_default_auth_client: the default routed client, class
   Auth, redirect Default. *)
let create_raw_auth_client_plan =
  [ "authentication_factory"; "build_client_without_request_logging:auth" ]

let create_default_auth_client_plan =
  [ "authentication_factory"; "create_client_for_route:auth:default" ]

(* ---------- login/src/outbound_proxy.rs: AuthRouteConfig ---------- *)

(* A factory is carried as its policy identity string; equality is
   the upstream HttpClientFactory equality the config derives. *)
type auth_route_config = {
  route_http_client_factory : string;
  route_application_network_policy : string;
  route_local_bootstrap_factory : string option;
}

(* from_http_client_factory: the application policy starts as a
   clone of the factory's own network policy; no local bootstrap
   factory. *)
let auth_route_config_from_factory ~factory ~factory_network_policy =
  {
    route_http_client_factory = factory;
    route_application_network_policy = factory_network_policy;
    route_local_bootstrap_factory = None;
  }

let auth_route_config_with_application_network_policy config policy =
  { config with route_application_network_policy = policy }

let auth_route_config_with_local_bootstrap_factory config factory =
  { config with route_local_bootstrap_factory = Some factory }

let auth_route_config_http_client_factory config =
  config.route_http_client_factory

let auth_route_config_application_network_policy config =
  config.route_application_network_policy

(* bootstrap_http_client_factory: the local bootstrap factory when
   installed, else the main factory. *)
let auth_route_config_bootstrap_factory config =
  match config.route_local_bootstrap_factory with
  | Some factory -> factory
  | None -> config.route_http_client_factory

type bootstrap_factory_plan = {
  bootstrap_factory : string;
  (* Endpoints the bootstrap factory's policy is restricted to. *)
  bootstrap_restricted_endpoints : string list;
}

(* http_client_factory_for_bootstrap: clone the bootstrap factory
   with its policy restricted to the supplied endpoints. *)
let http_client_factory_for_bootstrap config ~endpoints =
  {
    bootstrap_factory = auth_route_config_bootstrap_factory config;
    bootstrap_restricted_endpoints = endpoints;
  }

(* authentication_factory: without a local bootstrap factory the
   main factory is used as-is; with one, the bootstrap factory is
   restricted to the parsed endpoint -- an unparseable endpoint
   parses to Err, whose IntoIterator yields nothing, so the
   restriction list is empty rather than an error. *)
let authentication_factory config ~endpoint ~endpoint_parses =
  match config.route_local_bootstrap_factory with
  | None ->
      { bootstrap_factory = config.route_http_client_factory;
        bootstrap_restricted_endpoints = [] }
  | Some _ ->
      http_client_factory_for_bootstrap config
        ~endpoints:(if endpoint_parses then [ endpoint ] else [])

(* ---------- login/src/auth/account_grant.rs ---------- *)

type account_token_identity = {
  login_owner_id : string option;
  account_id : string option;
  chatgpt_user_id : string option;
  oauth_issuer : string option;
  oauth_client_id : string option;
  (* Presence/shape only in this module; the digest input itself
     is supplied by the credential owner. *)
  refresh_token : string;
}

(* AccountOAuthGrantRevision::from: SHA-256 over, for each of
   [login_owner_id, account_id, chatgpt_user_id, issuer,
   client_id, refresh_token] with None as "", the u64 big-endian
   byte length followed by the bytes.  Access and ID token
   rotation therefore do not change the revision. *)
let account_oauth_grant_revision tokens =
  let buf = Buffer.create 128 in
  let add value =
    let value = match value with Some v -> v | None -> "" in
    let len = String.length value in
    for shift = 7 downto 0 do
      Buffer.add_char buf (Char.chr ((len lsr (shift * 8)) land 0xff))
    done;
    Buffer.add_string buf value
  in
  add tokens.login_owner_id;
  add tokens.account_id;
  add tokens.chatgpt_user_id;
  add tokens.oauth_issuer;
  add tokens.oauth_client_id;
  add (Some tokens.refresh_token);
  U.sha256 (Buffer.contents buf)

let account_oauth_grant_revision_hex tokens =
  hex_of_bytes (account_oauth_grant_revision tokens)

(* Debug is non-exhaustive for the grant, its lease and the
   revision: no credential material is ever printed. *)
let account_oauth_grant_debug = "AccountOAuthGrant { .. }"

let account_oauth_grant_lease_debug = "AccountOAuthGrantLease { .. }"

let account_oauth_grant_revision_debug = "AccountOAuthGrantRevision { .. }"

(* same_account_login: login owner, account and user all equal
   (None equals None). *)
let same_account_login a b =
  a.login_owner_id = b.login_owner_id && a.account_id = b.account_id
  && a.chatgpt_user_id = b.chatgpt_user_id

(* same_account_grant: same provenance (issuer + client) and same
   login. *)
let same_account_grant a b =
  a.oauth_issuer = b.oauth_issuer && a.oauth_client_id = b.oauth_client_id
  && same_account_login a b

(* same_credential: same login generation and same revision. *)
let same_credential ~generation_a ~tokens_a ~generation_b ~tokens_b =
  generation_a = generation_b
  && account_oauth_grant_revision tokens_a
     = account_oauth_grant_revision tokens_b

(* owner_is_current: the cached read must succeed, the login
   generation must still match, and the cached auth must be a
   ChatGPT login whose token data is the same grant. *)
let grant_owner_is_current ~cached_read_ok ~current_login_generation
    ~grant_login_generation ~cached_is_chatgpt ~cached_tokens ~grant_tokens =
  cached_read_ok
  && current_login_generation = grant_login_generation
  && cached_is_chatgpt
  &&
  match cached_tokens with
  | Some tokens -> same_account_grant grant_tokens tokens
  | None -> false

type current_tokens_decision =
  | Current_tokens_none
  | Current_tokens_storage_error
  | Current_tokens_some

(* current_tokens: a stale owner short-circuits to None without
   touching storage; a storage failure is an error, never proof
   the grant is valid; the stored tokens survive only when the
   owner is still current and the revision still matches. *)
let current_tokens_decision ~owner_current_before ~storage_ok
    ~stored_tokens ~owner_current_after ~grant_tokens =
  if not owner_current_before then Current_tokens_none
  else if not storage_ok then Current_tokens_storage_error
  else
    match stored_tokens with
    | Some tokens
      when owner_current_after
           && account_oauth_grant_revision grant_tokens
              = account_oauth_grant_revision tokens ->
        Current_tokens_some
    | _ -> Current_tokens_none

(* ---------- login/src/auth/change_state.rs ---------- *)

type auth_owner = {
  owner_manager_id : string;
  owner_generation : int64;
  (* OAuth session binding generations, in order. *)
  owner_oauth_generations : int64 list;
}

let auth_owner_new ~manager_id ~generation =
  { owner_manager_id = manager_id; owner_generation = generation;
    owner_oauth_generations = [] }

(* with_oauth replaces the binding set wholesale. *)
let auth_owner_with_oauth owner bindings =
  { owner with owner_oauth_generations = bindings }

(* is_current: owner generation still current and every OAuth
   binding still current. *)
let auth_owner_is_current owner ~current_owner_generation
    ~bindings_current =
  current_owner_generation = owner.owner_generation
  && List.for_all (fun current -> current) bindings_current

(* PartialEq: same manager (pointer), same generation, same
   bindings. *)
let auth_owner_equal a b =
  a.owner_manager_id = b.owner_manager_id
  && a.owner_generation = b.owner_generation
  && a.owner_oauth_generations = b.owner_oauth_generations

(* Debug prints only the generation, non-exhaustively. *)
let auth_owner_debug owner =
  Printf.sprintf "AuthOwner { generation: %Ld, .. }" owner.owner_generation

(* AuthMode serde names (protocol/src/auth.rs): rename_all
   lowercase, with explicit renames for the compound variants. *)
type auth_mode =
  | Auth_api_key
  | Auth_chatgpt
  | Auth_chatgpt_auth_tokens
  | Auth_headers
  | Auth_agent_identity
  | Auth_personal_access_token
  | Auth_bedrock_api_key
  | Auth_bedrock_access_keys

let auth_mode_serde_name = function
  | Auth_api_key -> "apikey"
  | Auth_chatgpt -> "chatgpt"
  | Auth_chatgpt_auth_tokens -> "chatgptAuthTokens"
  | Auth_headers -> "headers"
  | Auth_agent_identity -> "agentIdentity"
  | Auth_personal_access_token -> "personalAccessToken"
  | Auth_bedrock_api_key -> "bedrockApiKey"
  | Auth_bedrock_access_keys -> "bedrockAccessKeys"

(* chatgpt_preference_key: only for a current ChatGPT auth whose
   user and workspace are present and non-blank after trimming,
   whose owner generation matches this owner, and while this
   owner is current.  The key is the lowercase hex SHA-256 of the
   serde_json tuple [api_auth_mode, user, workspace]; login
   metadata is deliberately excluded so older clients dropping it
   on refresh keep the same key. *)
let chatgpt_preference_key ~is_chatgpt_auth ~api_auth_mode ~user_id
    ~workspace_id ~owner_generation_for_auth ~owner_generation ~is_current =
  if not is_chatgpt_auth then None
  else
    match (user_id, workspace_id) with
    | Some user, Some workspace ->
        if trim_ascii user = "" || trim_ascii workspace = ""
           || owner_generation_for_auth <> Some owner_generation
           || not is_current
        then None
        else
          let identity =
            J.to_string
              (J.arr
                 [ J.str (auth_mode_serde_name api_auth_mode); J.str user;
                   J.str workspace ])
          in
          Some (sha256_hex identity)
    | _ -> None

type auth_change_state = {
  change_generation : int64;
  change_owner_generation : int64;
  change_source_generation : int64;
  change_login_generation : int64;
}

let auth_change_state_default =
  { change_generation = 0L; change_owner_generation = 0L;
    change_source_generation = 0L; change_login_generation = 0L }

type request_auth_change =
  | Request_unchanged
  | Request_credentials_changed
  | Request_owner_changed

(* compare_for_request: owner change outranks credential change. *)
let compare_for_request current ~expected_owner ~prepared =
  if current.change_owner_generation <> expected_owner then
    Request_owner_changed
  else if current.change_generation <> prepared.change_generation then
    Request_credentials_changed
  else Request_unchanged

type owner_identity = {
  identity_api_auth_mode : auth_mode;
  identity_workload_subject : string option;
  identity_user_id : string option;
  identity_workspace_id : string option;
  identity_login_owner_id : string option;
}

(* same_owner: both present, same api auth mode; a workload
   identity subject decides alone; otherwise the previous user
   and workspace must be present and non-blank and equal the
   current ones, and the current login owner must be absent
   (metadata dropped on refresh) or equal to the previous. *)
let same_owner previous current =
  match (previous, current) with
  | Some prev, Some cur ->
      if prev.identity_api_auth_mode <> cur.identity_api_auth_mode then
        false
      else
        (match prev.identity_workload_subject with
         | Some subject -> cur.identity_workload_subject = Some subject
         | None -> (
             match (prev.identity_user_id, prev.identity_workspace_id) with
             | Some user, Some workspace ->
                 (cur.identity_login_owner_id = None
                  || prev.identity_login_owner_id
                     = cur.identity_login_owner_id)
                 && trim_ascii user <> "" && trim_ascii workspace <> ""
                 && cur.identity_user_id = Some user
                 && cur.identity_workspace_id = Some workspace
             | _ -> false))
  | _ -> false

(* same_login: same owner and exactly the same login owner id
   (dropped metadata no longer matches). *)
let same_login previous current =
  same_owner previous current
  &&
  let login_owner = function
    | Some identity -> identity.identity_login_owner_id
    | None -> None
  in
  login_owner previous = login_owner current

(* ---------- login/src/auth/manager/saved_accounts.rs ---------- *)

let missing_login_message = "This account is no longer signed in"

let saved_accounts_require_managed_message =
  "Saved accounts require a managed ChatGPT login"

let saved_accounts_disabled_message = "Saved accounts are disabled"

let account_change_login_changed_message =
  "The login that requested this account changed"

let account_sign_in_cancelled_message = "Account sign-in was cancelled"

let active_account_changed_message = "The active account changed"

let selected_workspace_changed_message = "The selected workspace changed"

let inactive_logout_read_failure_log =
  "Failed to read inactive enterprise logout identities"

(* safe_to_auto_logout: only a managed ChatGPT login without
   external auth consults storage; everything else is safe. *)
type auto_logout_decision =
  | Auto_logout_consult_storage
  | Auto_logout_safe

let safe_to_auto_logout_decision ~is_chatgpt ~has_external_auth =
  if is_chatgpt && not has_external_auth then Auto_logout_consult_storage
  else Auto_logout_safe

(* supports_saved_accounts: no external auth, ChatGPT login, and
   storage has saved accounts enabled. *)
let supports_saved_accounts ~has_external_auth ~is_chatgpt
    ~storage_saved_accounts_enabled =
  (not has_external_auth) && is_chatgpt && storage_saved_accounts_enabled

(* selected_login gate: a non-ChatGPT or externally-backed auth is
   Unsupported with the managed-login wording; a ChatGPT login
   without current token data is the missing-login error. *)
type selected_login_decision =
  | Selected_login_ok
  | Selected_login_unsupported
  | Selected_login_missing

let selected_login_decision ~is_chatgpt ~has_external_auth
    ~has_current_token_data =
  if (not is_chatgpt) || has_external_auth then Selected_login_unsupported
  else if not has_current_token_data then Selected_login_missing
  else Selected_login_ok

(* document_for: the stored active login must be the same login
   for persistence as the cached one, else Interrupted. *)
let saved_document_decision ~has_document ~stored_has_tokens
    ~same_login_for_persistence =
  if (not has_document) || not stored_has_tokens then
    Error missing_login_message
  else if not same_login_for_persistence then
    Error active_account_changed_message
  else Ok ()

(* accounts(): logins in order, index 0 is active; a login without
   tokens or without an id fails the whole listing with the
   missing-login error. *)
type saved_account_listing = {
  listing_id : string;
  listing_user_id : string option;
  listing_email : string option;
  listing_workspace_id : string option;
  listing_active : bool;
}

let saved_accounts_listing entries =
  let rec go index = function
    | [] -> Ok []
    | (id, has_tokens, user_id, email, workspace_id) :: rest -> (
        match (id, has_tokens) with
        | Some id, true -> (
            match go (index + 1) rest with
            | Ok tail ->
                Ok
                  ({
                     listing_id = id;
                     listing_user_id = user_id;
                     listing_email = email;
                     listing_workspace_id = workspace_id;
                     listing_active = index = 0;
                   }
                  :: tail)
            | Error e -> Error e)
        | _ -> Error missing_login_message)
  in
  go 0 entries

(* SavedAccount::active: needs a managed session id; metadata is
   fresh (now, no workspaces). *)
let saved_account_active ~managed_session_id ~user_id ~email ~workspace_id =
  match managed_session_id with
  | None -> None
  | Some id ->
      Some
        {
          listing_id = id;
          listing_user_id = user_id;
          listing_email = email;
          listing_workspace_id = workspace_id;
          listing_active = true;
        }

(* AccountChangeSource::check: source id must still be the
   document source, the active grant must be the same grant, and
   a dropped login owner additionally requires the same refresh
   token. *)
let account_change_source_check ~source_matches ~same_grant
    ~current_login_owner_present ~refresh_token_equal =
  if not source_matches then Error missing_login_message
  else if (not same_grant)
          || ((not current_login_owner_present)
              && not refresh_token_equal)
  then Error account_change_login_changed_message
  else Ok ()

(* AddAccountLogin::save: the one-shot callback flag is consumed
   after the source check; a second save is cancelled. *)
let add_account_save_decision ~source_check_ok ~callback_still_accepted =
  if not source_check_ok then Error account_change_login_changed_message
  else if not callback_still_accepted then
    Error account_sign_in_cancelled_message
  else Ok ()

(* add_account_login gates, in order: begin the account change,
   saved accounts enabled, document can add. *)
let add_account_login_decision ~saved_accounts_enabled ~can_add =
  if not saved_accounts_enabled then Error saved_accounts_disabled_message
  else if not can_add then Error missing_login_message
  else Ok ()

(* inactive_accounts_for_logout: refresh-lock failure, non-ChatGPT
   auth, or a grant read failure (with the warning log) all yield
   the empty list; only ChatGPT-mode grants are refreshed and
   collected, refresh failures are skipped. *)
type inactive_logout_plan = {
  inactive_logout_log : string option;
  inactive_logout_collect : bool list;
}

let inactive_accounts_for_logout_plan ~refresh_lock_ok ~is_chatgpt
    ~grants_read_ok ~grant_modes ~refresh_results =
  if (not refresh_lock_ok) || not is_chatgpt then
    { inactive_logout_log = None; inactive_logout_collect = [] }
  else if not grants_read_ok then
    { inactive_logout_log = Some inactive_logout_read_failure_log;
      inactive_logout_collect = [] }
  else
    {
      inactive_logout_log = None;
      inactive_logout_collect =
        List.map2
          (fun mode refreshed -> mode = Auth_chatgpt && refreshed)
          grant_modes refresh_results;
    }

(* cache_saved_workspaces: no other sessions, or the stored
   workspaces already equal the new ones, is an early Ok; inside
   the edit the source must still match and the login's workspace
   must equal the expected workspace. *)
type cache_workspaces_decision =
  | Cache_workspaces_noop
  | Cache_workspaces_write
  | Cache_workspaces_workspace_changed

let cache_saved_workspaces_decision ~has_other_sessions
    ~stored_workspaces_equal ~login_workspace ~expected_workspace =
  if (not has_other_sessions) || stored_workspaces_equal then
    Cache_workspaces_noop
  else if login_workspace <> expected_workspace then
    Cache_workspaces_workspace_changed
  else Cache_workspaces_write

(* ---------- login/src/oauth/authorization.rs ---------- *)

(* build_authorization_url pair order: response_type=code,
   client_id, redirect_uri, code_challenge,
   code_challenge_method=S256, state, then scope and resource
   when present, then caller extra parameters in order.  Pairs
   append to any query the endpoint already carries. *)
let authorization_query_pairs ~client_id ~redirect_uri ~code_challenge
    ~state ~scope ~resource ~extra_parameters =
  [ ("response_type", "code"); ("client_id", client_id);
    ("redirect_uri", redirect_uri); ("code_challenge", code_challenge);
    ("code_challenge_method", "S256"); ("state", state) ]
  @ (match scope with Some s -> [ ("scope", s) ] | None -> [])
  @ (match resource with Some r -> [ ("resource", r) ] | None -> [])
  @ extra_parameters

let build_authorization_url ~endpoint ~client_id ~redirect_uri
    ~code_challenge ~state ~scope ~resource ~extra_parameters =
  let pairs =
    authorization_query_pairs ~client_id ~redirect_uri ~code_challenge
      ~state ~scope ~resource ~extra_parameters
  in
  let separator =
    if String.contains endpoint '?' then
      if endpoint.[String.length endpoint - 1] = '?' then "" else "&"
    else "?"
  in
  endpoint ^ separator ^ U.encode_query pairs

(* generate_state: 32 random bytes, base64url without padding. *)
let generate_state_of_bytes bytes =
  if String.length bytes <> 32 then
    invalid_arg "generate_state_of_bytes: expected 32 bytes";
  U.base64url_encode bytes

type callback_parameters = {
  callback_code : string option;
  callback_state : string option;
  callback_error : string option;
  callback_error_description : string option;
}

let callback_parameters_default =
  { callback_code = None; callback_state = None; callback_error = None;
    callback_error_description = None }

(* CallbackParameters::from_url: only code/state/error/
   error_description are kept; a repeated name overwrites, so the
   last occurrence wins; unknown names are dropped. *)
let callback_parameters_from_pairs pairs =
  List.fold_left
    (fun params (name, value) ->
      match name with
      | "code" -> { params with callback_code = Some value }
      | "state" -> { params with callback_state = Some value }
      | "error" -> { params with callback_error = Some value }
      | "error_description" ->
          { params with callback_error_description = Some value }
      | _ -> params)
    callback_parameters_default pairs

type callback_validation =
  | Callback_code of string
  | Callback_state_mismatch
  | Callback_provider_error of string * string option
  | Callback_missing_code

(* validate: state is checked before accepting a code or a
   provider error; a provider error outranks a present code; an
   empty code counts as missing. *)
let callback_validate params ~expected_state =
  if params.callback_state <> Some expected_state then
    Callback_state_mismatch
  else
    match params.callback_error with
    | Some code ->
        Callback_provider_error (code, params.callback_error_description)
    | None -> (
        match params.callback_code with
        | Some code when code <> "" -> Callback_code code
        | _ -> Callback_missing_code)

(* ---------- login/src/oauth_session_login.rs ---------- *)

let gateway_login_failure_message =
  "Gateway sign-in failed; check the gateway configuration and credential \
   store."

let oauth_status_channel_capacity = 16

type oauth_session_status =
  | Status_not_ready
  | Status_started
  | Status_succeeded
  | Status_failed of string

let oauth_session_status_to_string = function
  | Status_not_ready -> "not_ready"
  | Status_started -> "started"
  | Status_succeeded -> "succeeded"
  | Status_failed _ -> "failed"

type oauth_status_publish = {
  publish_changed : bool;
  publish_notified : bool;
  publish_credential_retained : bool;
}

(* publish_status: Started drops the credential from the snapshot,
   every other status retains the supplied one; the snapshot is
   rewritten unless status and credential both match the previous
   snapshot, but subscribers are notified only on a status change.
   The return value is whether the status changed. *)
let publish_status_decision ~previous_status ~previous_credential_equal
    ~status =
  let credential_retained = status <> Status_started in
  let changed =
    match previous_status with
    | None -> true
    | Some previous -> previous <> status
  in
  let snapshot_rewritten =
    changed || not previous_credential_equal
  in
  {
    publish_changed = changed;
    publish_notified = changed && snapshot_rewritten;
    publish_credential_retained = credential_retained;
  }

(* login_required_error: publish NotReady; when that was
   deduplicated, still send the change so requests re-prompt. *)
let login_required_error_plan ~publish_changed =
  {
    publish_changed;
    publish_notified = true;
    publish_credential_retained = true;
  }

type needs_login_decision =
  | Needs_login_yes
  | Needs_login_no
  | Needs_login_error

(* needs_login: resolve without interactive login; success still
   needs login when the snapshot is Failed or NotReady (a denied
   reconnect can leave an unexpired rejected token); a
   login-required error is yes; any other error propagates so it
   does not trigger a login. *)
let needs_login_decision ~resolve_ok ~snapshot_status ~error_login_required =
  if resolve_ok then
    match snapshot_status with
    | Status_failed _ | Status_not_ready -> Needs_login_yes
    | Status_started | Status_succeeded -> Needs_login_no
  else if error_login_required then Needs_login_yes
  else Needs_login_error

type start_login_decision =
  | Start_login_reserve
  | Start_login_reuse_saved
  | Start_login_error

(* start_login_if_missing: under the store lock, a saved token
   with an authorization id is reused; anything else reserves a
   new login before the lock is released. *)
let start_login_if_missing_decision ~load_ok ~has_token
    ~has_authorization_id =
  if not load_ok then Start_login_error
  else if has_token && has_authorization_id then Start_login_reuse_saved
  else Start_login_reserve

type start_reauth_decision =
  | Reauth_none_resolved
  | Reauth_none_reconcile_pending
  | Reauth_none_other_error
  | Reauth_none_stale_credential
  | Reauth_reserve

(* start_reauth_if_required ladder: a successful resolve needs
   nothing; a non-login-required error only reconciles a pending
   save; a login-required error reserves sign-in only when the
   cached login-required credential is still exactly the stored
   one. *)
let start_reauth_decision ~resolve_ok ~error_login_required ~has_pending
    ~cached_login_required_present ~stored_matches_cached =
  if resolve_ok then Reauth_none_resolved
  else if not error_login_required then
    if has_pending then Reauth_none_reconcile_pending
    else Reauth_none_other_error
  else if (not cached_login_required_present) || not stored_matches_cached
  then Reauth_none_stale_credential
  else Reauth_reserve

(* shares_credentials_with: same credentials store and same
   credential/storage id, regardless of callback port. *)
let shares_credentials_with ~store_equal ~credential_id_equal =
  store_equal && credential_id_equal

(* lock_cached_token: a Started snapshot fails fast with
   WouldBlock / LoginInProgress instead of waiting. *)
type lock_cached_token_decision =
  | Lock_cached_token_acquire
  | Lock_cached_token_login_in_progress

let lock_cached_token_decision ~snapshot_status =
  match snapshot_status with
  | Some Status_started -> Lock_cached_token_login_in_progress
  | _ -> Lock_cached_token_acquire

let login_in_progress_message = "login in progress"

(* OAuthLoginControl::for_host sharing: controls are retained
   while another strong reference, a status sender, or a receiver
   exists; the first control matching (home, factory) is reused,
   else a fresh one is created and pushed. *)
type shared_lookup = Shared_reuse of int | Shared_create

let login_control_lookup entries ~home ~factory =
  let rec find index = function
    | [] -> Shared_create
    | (entry_home, entry_factory, retained) :: rest ->
        if retained && entry_home = home && entry_factory = factory then
          Shared_reuse index
        else find (index + 1) rest
  in
  find 0 entries

let login_control_retained ~strong_count ~sender_strong_count
    ~receiver_count =
  strong_count > 1 || sender_strong_count > 1 || receiver_count > 0

(* OAuthLoginControl::session sharing: dead sessions are dropped;
   the first live session matching (credential id, store) is
   reused -- redirect port is not part of the key. *)
let login_session_lookup entries ~credential_id ~store =
  let rec find index = function
    | [] -> Shared_create
    | (entry_id, entry_store, alive) :: rest ->
        if alive && entry_id = credential_id && entry_store = store then
          Shared_reuse index
        else find (index + 1) rest
  in
  find 0 entries

(* require_explicit_login / allow_automatic_login flip the one
   explicit-login flag. *)
let explicit_login_after ~require_explicit ~allow_automatic current =
  if require_explicit then true
  else if allow_automatic then false
  else current

(* authorization_id: the stored token's authorization id, else
   PermissionDenied / LoginRequired. *)
let authorization_id_decision ~has_token ~authorization_id =
  if has_token then authorization_id else None

(* ---------- login/src/token_data.rs ---------- *)

(* managed_session_id: the login owner id when non-empty, else
   the ChatGPT user id; no user id (or an empty one) is None. *)
let managed_session_id ~chatgpt_user_id ~login_owner_id =
  match chatgpt_user_id with
  | Some user when user <> "" -> (
      match login_owner_id with
      | Some owner when owner <> "" -> Some owner
      | _ -> Some user)
  | _ -> None

(* get_chatgpt_plan_type / _raw / is_workspace_account over the
   transcribed PlanType: known plans render display/raw names,
   unknown plans pass through verbatim and are never workspace
   accounts. *)
let chatgpt_plan_type_display plan =
  Option.map
    (function
      | Codex_auth.Known known -> Codex_auth.known_plan_display_name known
      | Codex_auth.Unknown raw -> raw)
    plan

let chatgpt_plan_type_raw plan =
  Option.map
    (function
      | Codex_auth.Known known -> Codex_auth.known_plan_raw_value known
      | Codex_auth.Unknown raw -> raw)
    plan

let chatgpt_plan_is_workspace_account plan =
  match plan with
  | Some (Codex_auth.Known known) ->
      Codex_auth.known_plan_is_workspace_account known
  | _ -> false

type account_user_id_result =
  | Account_user_id of string option
  | Account_user_id_invalid_format
  | Account_user_id_decode_error

(* parse_chatgpt_account_user_id: an empty or untrimmed account
   id is Ok(None) before the JWT is even split; a JWT without
   exactly three segments is InvalidFormat; the payload's
   https://api.openai.com/auth claims must name the same account,
   and the returned user id must be non-empty and already
   trimmed. *)
let parse_chatgpt_account_user_id ~jwt ~account_id =
  if account_id = "" || trim_ascii account_id <> account_id then
    Account_user_id None
  else
    match String.split_on_char '.' jwt with
    | [ _header; payload; _signature ] -> (
        match U.base64url_decode payload with
        | Error _ -> Account_user_id_decode_error
        | Ok decoded -> (
            match J.of_string decoded with
            | Error _ -> Account_user_id_decode_error
            | Ok claims -> (
                match J.get "https://api.openai.com/auth" claims with
                | None -> Account_user_id None
                | Some auth ->
                    if J.get_string "chatgpt_account_id" auth
                       <> Some account_id
                    then Account_user_id None
                    else
                      Account_user_id
                        (match
                           J.get_string "chatgpt_account_user_id" auth
                         with
                         | Some id
                           when id <> "" && trim_ascii id = id ->
                             Some id
                         | _ -> None))))
    | _ -> Account_user_id_invalid_format

(* ---------- model-provider/src/auth.rs ---------- *)

let bedrock_api_key_unsupported_message =
  "Bedrock API key auth is only supported by the Amazon Bedrock model \
   provider"

let managed_authentication_unavailable_message =
  "managed authentication is unavailable"

let runtime_transport_policy_mismatch_message =
  "runtime credentials and transport must share the application network \
   policy"

let agent_identity_bootstrap_unavailable_log =
  "agent identity bootstrap unavailable; using ChatGPT bearer auth for \
   this session"

(* AgentIdentitySessionFallback: engage swaps to true and reports
   whether this call newly engaged it. *)
let fallback_engage engaged = (true, not engaged)

type provider_auth_kind =
  | Provider_auth_bearer
  | Provider_auth_agent_identity
  | Provider_auth_header
  | Provider_auth_unauthenticated
  | Provider_auth_managed
  | Provider_auth_runtime

type resolved_provider_auth = {
  resolved_credential_present : bool;
  resolved_auth_kind : provider_auth_kind;
  resolved_agent_identity_telemetry : (string * string) option;
  resolved_runtime_present : bool;
  resolved_oauth_binding_count : int;
}

(* ResolvedProviderAuth::new: no credential, no telemetry, no
   runtime, no OAuth bindings. *)
let resolved_provider_auth_new kind =
  { resolved_credential_present = false; resolved_auth_kind = kind;
    resolved_agent_identity_telemetry = None;
    resolved_runtime_present = false; resolved_oauth_binding_count = 0 }

(* for_runtime: the selected runtime supplies both the credential
   and the auth provider; telemetry and OAuth stay empty. *)
let resolved_provider_auth_for_runtime =
  { resolved_credential_present = true;
    resolved_auth_kind = Provider_auth_runtime;
    resolved_agent_identity_telemetry = None;
    resolved_runtime_present = true; resolved_oauth_binding_count = 0 }

(* for_agent_identity: telemetry carries agent id and task id. *)
let resolved_provider_auth_for_agent_identity ~agent_id ~task_id =
  { resolved_credential_present = false;
    resolved_auth_kind = Provider_auth_agent_identity;
    resolved_agent_identity_telemetry = Some (agent_id, task_id);
    resolved_runtime_present = false; resolved_oauth_binding_count = 0 }

(* auth_owner: the runtime owner wins over the primary owner; the
   resolved OAuth bindings are attached either way; no owner at
   all stays None. *)
type auth_owner_source = Owner_from_runtime | Owner_from_primary | Owner_none

let resolved_auth_owner_source resolved ~has_primary_owner =
  if resolved.resolved_runtime_present then Owner_from_runtime
  else if has_primary_owner then Owner_from_primary
  else Owner_none

(* bind_http_client_pool: without a runtime the pool is cloned;
   with one, a failed account binding is the verbatim Build
   error.  bind_http_client_factory delegates to the runtime the
   same way. *)
type bind_pool_decision =
  | Bind_pool_clone
  | Bind_pool_bound
  | Bind_pool_error of string

let bind_http_client_pool_decision resolved ~account_binding_ok =
  if not resolved.resolved_runtime_present then Bind_pool_clone
  else if account_binding_ok then Bind_pool_bound
  else Bind_pool_error runtime_transport_policy_mismatch_message

(* validate_headers: selector validation only runs with a
   runtime. *)
let validate_headers_runs resolved = resolved.resolved_runtime_present

(* AgentIdentityAuthProvider::add_auth_headers: the signed
   authorization header is inserted only when signing succeeds
   and the value is a valid header; the account id header only
   when valid; FedRAMP adds X-OpenAI-Fedramp: true.  The call
   itself always succeeds. *)
let agent_identity_headers ~signing_ok ~authorization_value ~account_id
    ~is_fedramp =
  let headers = [] in
  let headers =
    if signing_ok && header_value_valid authorization_value then
      headers @ [ ("authorization", authorization_value) ]
    else headers
  in
  let headers =
    if header_value_valid account_id then
      headers @ [ ("chatgpt-account-id", account_id) ]
    else headers
  in
  if is_fedramp then headers @ [ ("X-OpenAI-Fedramp", "true") ] else headers

type expected_auth_identity = {
  expected_is_api_key : bool;
  expected_account_id : string option;
  expected_user_id : string option;
  expected_is_workspace : bool;
  expected_api_owner_present : bool;
  expected_api_owner_matches : bool;
}

(* AuthManagerAuthProvider::is_expected_auth: API-key auth matches
   only API-key auth whose owner equals the captured API owner
   (WIF renewal within the same service account); other auth must
   use the Codex backend with the same account, user and
   workspace-account shape. *)
let is_expected_auth expected ~candidate_is_api_key
    ~candidate_uses_codex_backend ~candidate_account_id ~candidate_user_id
    ~candidate_is_workspace =
  if expected.expected_is_api_key then
    candidate_is_api_key && expected.expected_api_owner_present
    && expected.expected_api_owner_matches
  else
    candidate_uses_codex_backend
    && candidate_account_id = expected.expected_account_id
    && candidate_user_id = expected.expected_user_id
    && candidate_is_workspace = expected.expected_is_workspace

(* add/apply auth headers: no current expected auth is the
   Transient managed-authentication-unavailable error. *)
let managed_auth_headers_decision ~has_current_auth =
  if has_current_auth then Ok ()
  else Error managed_authentication_unavailable_message

type refresh_after_unauthorized_decision =
  | Refresh_retry_with_current_headers
  | Refresh_attempt_token_refresh
  | Refresh_give_up

(* refresh_after_unauthorized, first ladder: no current auth, no
   headers, or empty headers gives up; headers that already
   differ from the rejected ones retry immediately when no
   refresh failure is recorded; otherwise the unauthorized
   recovery must have a next step before a token refresh is
   attempted. *)
let refresh_after_unauthorized_first ~has_current_auth ~headers_ok
    ~headers_empty ~headers_differ_from_rejected ~has_refresh_failure
    ~recovery_has_next =
  if (not has_current_auth) || (not headers_ok) || headers_empty then
    Refresh_give_up
  else if headers_differ_from_rejected && not has_refresh_failure then
    Refresh_retry_with_current_headers
  else if not recovery_has_next then Refresh_give_up
  else Refresh_attempt_token_refresh

(* Second ladder after the refresh attempt: retry only with a
   current auth, no recorded refresh failure, non-empty changed
   headers, and a result that is not a Policy rejection. *)
let refresh_after_unauthorized_second ~has_refreshed_auth
    ~has_refresh_failure ~refreshed_headers_ok ~refreshed_headers_empty
    ~refreshed_headers_changed ~result_is_policy_error =
  has_refreshed_auth && not has_refresh_failure && refreshed_headers_ok
  && not refreshed_headers_empty && refreshed_headers_changed
  && not result_is_policy_error

type auth_manager_for_provider_decision =
  | Manager_external_bearer_with_env of (string * string) list
  | Manager_shared_command_credentials
  | Manager_external_bearer_only
  | Manager_caller_supplied
  | Manager_none

(* auth_manager_for_provider: command auth on a GCP provider gets
   an external-bearer manager whose env carries
   GOOGLE_APPLICATION_CREDENTIALS only when a credential file is
   set; other command auth shares process command credentials
   when a base manager exists, else external-bearer-only; no
   command auth keeps the caller-supplied manager. *)
let auth_manager_for_provider_decision ~has_command_auth ~is_gcp
    ~credential_file ~has_base_manager =
  if not has_command_auth then
    if has_base_manager then Manager_caller_supplied else Manager_none
  else if is_gcp then
    Manager_external_bearer_with_env
      (match credential_file with
       | Some path -> [ ("GOOGLE_APPLICATION_CREDENTIALS", path) ]
       | None -> [])
  else if has_base_manager then Manager_shared_command_credentials
  else Manager_external_bearer_only

type resolve_provider_auth_decision =
  | Resolve_bearer
  | Resolve_unauthenticated
  | Resolve_from_auth
  | Resolve_bedrock_unsupported

(* resolve_provider_auth ladder: a provider bearer (api key or
   experimental token) wins first; a provider that needs no
   OpenAI auth and has no command auth is unauthenticated;
   Bedrock credentials on a non-Bedrock provider are the verbatim
   UnsupportedOperation; otherwise the supplied auth, or
   unauthenticated when there is none. *)
let resolve_provider_auth_decision ~has_bearer ~requires_openai_auth
    ~has_command_auth ~auth_is_bedrock ~has_auth =
  if has_bearer then Resolve_bearer
  else if (not requires_openai_auth) && not has_command_auth then
    Resolve_unauthenticated
  else if auth_is_bedrock then Resolve_bedrock_unsupported
  else if has_auth then Resolve_from_auth
  else Resolve_unauthenticated

(* should_bootstrap_chatgpt_agent_identity: ChatGptAuth policy and
   a ChatGPT login. *)
let should_bootstrap_chatgpt_agent_identity ~policy_is_chatgpt_auth
    ~auth_is_chatgpt =
  policy_is_chatgpt_auth && auth_is_chatgpt

type resolve_for_scope_decision =
  | Scope_agent_identity_direct
  | Scope_plain_resolve
  | Scope_bootstrap_agent_identity
  | Scope_bootstrap_fallback_engaged
  | Scope_bootstrap_error

(* resolve_provider_auth_for_scope ladder: agent-identity auth is
   used directly; no bootstrap (policy/auth mismatch or fallback
   already engaged) or no auth manager is the plain resolve; a
   bootstrap success is agent identity, Ok(None) is plain, a
   BootstrapUnavailable error engages the session fallback, logs
   the verbatim warning and resolves plain, and any other error
   propagates. *)
let resolve_provider_auth_for_scope_decision ~auth_is_agent_identity
    ~should_bootstrap ~fallback_engaged ~has_auth_manager
    ~bootstrap_outcome =
  if auth_is_agent_identity then Scope_agent_identity_direct
  else if (not should_bootstrap) || fallback_engaged then
    Scope_plain_resolve
  else if not has_auth_manager then Scope_plain_resolve
  else
    match bootstrap_outcome with
    | `Agent_identity -> Scope_bootstrap_agent_identity
    | `None_available -> Scope_plain_resolve
    | `Bootstrap_unavailable -> Scope_bootstrap_fallback_engaged
    | `Other_error -> Scope_bootstrap_error

type bearer_source = Bearer_from_api_key | Bearer_from_experimental_token
  | Bearer_none

(* bearer_auth_for_provider precedence: configured api key first,
   then the experimental bearer token. *)
let bearer_auth_source ~has_api_key ~has_experimental_token =
  if has_api_key then Bearer_from_api_key
  else if has_experimental_token then Bearer_from_experimental_token
  else Bearer_none

(* uses_fedramp_api_key: only the OpenAI provider without command
   auth; a provider bearer decides by its own FedRAMP flag;
   otherwise a required-auth ApiKey login's flag. *)
let uses_fedramp_api_key ~is_openai ~has_command_auth ~bearer_fedramp
    ~requires_openai_auth ~auth_is_api_key ~auth_is_fedramp =
  if (not is_openai) || has_command_auth then false
  else
    match bearer_fedramp with
    | Some fedramp -> fedramp
    | None ->
        requires_openai_auth && auth_is_api_key && auth_is_fedramp

type runtime_auth_mode = Runtime_dual_header | Runtime_assertion_only

(* observe_auth_selection labels: ordinary / dual_header /
   assertion_only, outcome success / error, metric names
   verbatim. *)
let auth_selection_mode_label = function
  | None -> "ordinary"
  | Some Runtime_dual_header -> "dual_header"
  | Some Runtime_assertion_only -> "assertion_only"

let auth_selection_metric_names =
  ("codex.auth.selection", "codex.auth.selection.duration")

let auth_selection_outcome_label ok = if ok then "success" else "error"

(* auth_provider_for_request: with a runtime, resource selection
   from headers then finish_runtime_selection into for_runtime;
   without, the auth's own provider with the credential pinned. *)
type auth_for_request_decision =
  | Request_auth_runtime
  | Request_auth_plain_with_credential

let auth_provider_for_request_decision ~has_runtime =
  if has_runtime then Request_auth_runtime
  else Request_auth_plain_with_credential

(* auth_provider_from_auth dispatch; Bedrock variants are
   unreachable with the verbatim message. *)
type auth_provider_dispatch =
  | Dispatch_agent_identity
  | Dispatch_header
  | Dispatch_bearer
  | Dispatch_bedrock_unreachable

let auth_provider_dispatch auth_mode =
  match auth_mode with
  | Auth_agent_identity -> Dispatch_agent_identity
  | Auth_headers -> Dispatch_header
  | Auth_bedrock_api_key | Auth_bedrock_access_keys ->
      Dispatch_bedrock_unreachable
  | Auth_api_key | Auth_chatgpt | Auth_chatgpt_auth_tokens
  | Auth_personal_access_token ->
      Dispatch_bearer

(* auth_provider_from_auth_manager: the expected API owner is
   captured only for API-key auth. *)
let expected_api_owner_captured ~expected_is_api_key = expected_is_api_key

(* ---------- model-provider/src/gateway_auth.rs ---------- *)

let gateway_sign_in_changed_message =
  "Gateway sign-in changed. Please retry the request."

let gateway_oauth_create_failure_message =
  "failed to create provider OAuth HTTP client"

let gateway_oauth_failure_message =
  "Gateway OAuth authentication failed; check the gateway configuration \
   and credential store."

(* GatewayHeaders::check_sessions: any stale binding is the
   verbatim retry error. *)
let gateway_check_sessions bindings_current =
  if List.exists (fun current -> not current) bindings_current then
    Error gateway_sign_in_changed_message
  else Ok ()

type gateway_source_kind = Gateway_export | Gateway_oauth

(* prepare_retry: export invalidates and recovers; OAuth is not
   configured for provider retry. *)
let gateway_prepare_retry = function
  | Gateway_export -> `Recovered
  | Gateway_oauth -> `Not_configured

(* oauth_sessions: exporters expose no sign-in sessions. *)
let gateway_oauth_session_count kind count =
  match kind with Gateway_export -> 0 | Gateway_oauth -> count

(* without_interactive_login keeps the source and sessions,
   flipping only the interactive flag. *)
let gateway_without_interactive_login ~allow_interactive_login =
  ignore allow_interactive_login;
  false

(* resolve_headers plan: export resolves one token into its
   delivery header with no bindings; OAuth resolves each sign-in
   (without interactive login when disallowed), pushes one
   binding per sign-in and one header per delivery, then
   re-checks every binding.  ensure_authenticated is the same
   resolution with the headers dropped. *)
type gateway_resolve_plan = {
  gateway_binding_count : int;
  gateway_header_count : int;
  gateway_checks_sessions : bool;
}

let gateway_resolve_headers_plan kind ~deliveries_per_sign_in =
  match kind with
  | Gateway_export ->
      { gateway_binding_count = 0; gateway_header_count = 1;
        gateway_checks_sessions = true }
  | Gateway_oauth ->
      {
        gateway_binding_count = List.length deliveries_per_sign_in;
        gateway_header_count =
          List.fold_left ( + ) 0 deliveries_per_sign_in;
        gateway_checks_sessions = true;
      }

type gateway_auth_error_kind =
  | Gateway_login_required
  | Gateway_device_login_required
  | Gateway_login_in_progress
  | Gateway_other_io

type gateway_error_mapping =
  | Gateway_error_login_required of string
  | Gateway_error_invalid_request of string
  | Gateway_error_bounded_io of string

(* gateway_auth_error: login/device-login required keep their
   message as GatewayLoginRequired; login-in-progress is an
   InvalidRequest with its message; every other issuer error is
   replaced by the bounded diagnostic (issuer errors may echo
   credentials), preserving the io kind. *)
let gateway_auth_error_mapping kind ~message =
  match kind with
  | Gateway_login_required | Gateway_device_login_required ->
      Gateway_error_login_required message
  | Gateway_login_in_progress -> Gateway_error_invalid_request message
  | Gateway_other_io -> Gateway_error_bounded_io gateway_oauth_failure_message

(* ---------- model-provider/src/shared_state.rs ---------- *)

(* The shared weak caches share one shape: retain live entries,
   reuse the first entry whose key matches and whose weak
   reference upgrades, else create, push and return the new
   value.  Entries are (key, alive) here. *)
let shared_state_lookup entries ~key =
  let rec find index = function
    | [] -> Shared_create
    | (entry_key, alive) :: rest ->
        if alive && entry_key = key then Shared_reuse index
        else find (index + 1) rest
  in
  find 0 entries

(* gateway_oauth_session config projection: only authorization
   url, device url, token url, client id, resource, scopes,
   redirect port and credentials store key the shared session;
   delivery and openai_delivery are dropped. *)
let gateway_oauth_session_key_fields =
  [ "authorization_url"; "device_authorization_url"; "token_url";
    "client_id"; "resource"; "scopes"; "redirect_port";
    "credentials_store" ]

(* gateway_export retention needs both the export and its owner
   alive; the key is (owner identity, provider). *)
let gateway_export_retained ~export_alive ~owner_alive =
  export_alive && owner_alive

(* aws_credential_export / aws_auth_recovery: absent config is
   None without touching the cache. *)
let aws_shared_lookup_decision ~has_config entries ~key =
  if not has_config then None else Some (shared_state_lookup entries ~key)

(* ---------- model-provider/src/provider.rs + request_setup.rs ---------- *)

(* provider_uses_first_party_auth_path: requires OpenAI auth and
   no env key, experimental bearer, command auth or AWS auth. *)
let provider_uses_first_party_auth_path ~requires_openai_auth ~has_env_key
    ~has_experimental_bearer ~has_command_auth ~has_aws =
  requires_openai_auth && not has_env_key && not has_experimental_bearer
  && not has_command_auth && not has_aws

type model_provider_kind =
  | Provider_amazon_bedrock
  | Provider_gcp
  | Provider_configured

(* create_model_provider_with_runtime dispatch: Bedrock first,
   then GCP, else the configured provider.  The plain
   create_model_provider passes no runtime; the local-config
   constructor enables no api-key env (enable_codex_api_key_env
   = false) and wraps the shared credentials. *)
let create_model_provider_kind ~is_amazon_bedrock ~is_gcp =
  if is_amazon_bedrock then Provider_amazon_bedrock
  else if is_gcp then Provider_gcp
  else Provider_configured

let create_model_provider_from_local_config_plan =
  [ "shared_from_config:enable_codex_api_key_env=false";
    "create_model_provider" ]

let gateway_oauth_requires_auth_runtime_message =
  "gateway_oauth requires auth runtime configuration"

(* ConfiguredModelProvider::new gateway arm: validate the info,
   require an auth manager, then construct the gateway manager;
   failures are captured eagerly and reported when auth is
   requested. *)
let configured_gateway_manager_decision ~has_gateway_oauth ~info_valid
    ~has_auth_manager ~gateway_construct_ok =
  if not has_gateway_oauth then Ok None
  else if not info_valid then Error "invalid provider info"
  else if not has_auth_manager then
    Error gateway_oauth_requires_auth_runtime_message
  else if not gateway_construct_ok then
    Error gateway_oauth_create_failure_message
  else Ok (Some ())

type resolve_request_auth_decision =
  | Request_auth_runtime_validated
  | Request_auth_provider_bearer
  | Request_auth_scope_first_party
  | Request_auth_plain

(* resolve_request_auth ladder (spawned so rotating credentials
   finish saving if the caller is cancelled; selection observed
   under operation "model"): a runtime validates destination and
   environment, selects the runtime provider, builds headers,
   selects runtime auth and validates headers; else a provider
   bearer pins an api-key credential; else the manager credential
   goes through the scope path only with a scope on the
   first-party auth path. *)
let resolve_request_auth_decision ~has_runtime ~has_bearer ~has_scope
    ~first_party_auth_path =
  if has_runtime then Request_auth_runtime_validated
  else if has_bearer then Request_auth_provider_bearer
  else if has_scope && first_party_auth_path then
    Request_auth_scope_first_party
  else Request_auth_plain

let resolve_request_auth_operation = "model"

let selected_runtime_authentication_log = "selected runtime authentication"

(* request_auth_owner: a runtime owner comes from selecting the
   runtime provider (failure is None); otherwise the credentials
   manager owner; a gateway manager then attaches its OAuth
   session bindings. *)
let request_auth_owner_decision ~has_runtime ~runtime_select_ok
    ~has_credentials ~has_gateway =
  let owner =
    if has_runtime then
      if runtime_select_ok then Some Owner_from_runtime else None
    else if has_credentials then Some Owner_from_primary
    else None
  in
  (owner, owner <> None && has_gateway)

let account_routing_header = "x-openai-account-routing-override"

(* http_redirect_policy: an account-routing header forces Reject
   over the stored policy. *)
let http_redirect_policy ~has_account_routing_header ~stored =
  if has_account_routing_header then Redirect_reject else stored

(* http_transport: url_for_path, create_client_for_route class
   Api with the effective redirect policy, ReqwestTransport from
   the client. *)
let http_transport_plan =
  [ "url_for_path"; "create_client_for_route:api";
    "from_http_client" ]

(* GatewayOAuthConfig::rejects_redirects: credential export or
   an OpenAI delivery. *)
let gateway_rejects_redirects ~uses_credential_export
    ~has_openai_delivery =
  uses_credential_export || has_openai_delivery

(* resolve_request selections: auth revision prefers the runtime
   change state over the prepared state; the redirect policy is
   forced to Reject when the gateway config rejects redirects;
   check_auth only without a runtime on the first-party path. *)
let resolve_request_auth_revision ~runtime_generation ~state_generation =
  match runtime_generation with
  | Some generation -> Some generation
  | None -> state_generation

let resolve_request_redirect_policy ~gateway_rejects ~routed_policy =
  if gateway_rejects then Redirect_reject else routed_policy

let resolve_request_check_auth ~has_runtime ~first_party_auth_path =
  (not has_runtime) && first_party_auth_path

(* ---------- JSON adapters for the registered surface ---------- *)

let routed_decision_json = function
  | Routed_default_client terminal ->
      J.obj
        [ ("kind", J.str "default_client");
          ( "terminal",
            J.str
              (match terminal with
               | Build_direct_with_custom_ca_fallback ->
                   "build_direct_with_custom_ca_fallback"
               | Build_with_transport_default_proxy_and_custom_ca_fallback
                 ->
                   "build_with_transport_default_proxy_and_custom_ca_fallback")
          ) ]
  | Routed_pool { route_class; pool_fallback; builder_arms } ->
      J.obj
        [ ("kind", J.str "route_aware_pool");
          ("route_class", J.str route_class);
          ( "pool_fallback",
            J.str
              (match pool_fallback with
               | Pool_no_fallback -> "none"
               | Pool_legacy_direct_proxy_and_custom_ca_fallback ->
                   "legacy_direct_proxy_and_custom_ca_fallback"
               | Pool_legacy_custom_ca_fallback ->
                   "legacy_custom_ca_fallback"
               | Pool_direct_proxy -> "direct_proxy") );
          ("builder_arms", J.arr (List.map J.str builder_arms)) ]
  | Routed_respecting_outbound_proxy_policy ->
      J.obj [ ("kind", J.str "respecting_outbound_proxy_policy") ]

let default_client_json ~without_request_logging =
  let arms, terminal =
    create_client_plan ~sandboxed:false ~without_request_logging
  in
  J.obj
    [ ("builder_arms", J.arr (List.map J.str arms));
      ("decision", routed_decision_json (Routed_default_client terminal)) ]

let auth_route_config_json config =
  J.obj
    [ ("http_client_factory", J.str config.route_http_client_factory);
      ( "application_network_policy",
        J.str config.route_application_network_policy );
      ( "local_bootstrap_factory",
        match config.route_local_bootstrap_factory with
        | Some factory -> J.str factory
        | None -> J.null ) ]

let bootstrap_factory_plan_json plan =
  J.obj
    [ ("factory", J.str plan.bootstrap_factory);
      ( "restricted_endpoints",
        J.arr (List.map J.str plan.bootstrap_restricted_endpoints) ) ]

let shared_lookup_json = function
  | Shared_reuse index ->
      J.obj [ ("kind", J.str "reuse"); ("index", J.int index) ]
  | Shared_create -> J.obj [ ("kind", J.str "create") ]

let codex_provider_login_root_supply_semantics_registry =
  [ "default_client_originator"; "default_client_user_agent";
    "default_client_headers"; "create_client_ladders";
    "create_transport_ladder"; "auth_route_config";
    "account_grant_revision"; "account_grant_current_tokens";
    "auth_owner_preference_key"; "auth_change_compare";
    "same_owner_same_login"; "saved_accounts_gates";
    "saved_accounts_listing"; "inactive_logout_filter";
    "authorization_url"; "callback_validate"; "oauth_status_publish";
    "needs_login"; "start_login_if_missing"; "start_reauth";
    "login_control_sharing"; "managed_session_id";
    "plan_type_rendering"; "parse_chatgpt_account_user_id";
    "resolved_provider_auth"; "agent_identity_headers";
    "expected_auth_matching"; "refresh_after_unauthorized";
    "auth_manager_for_provider"; "resolve_provider_auth";
    "resolve_provider_auth_for_scope"; "bearer_precedence";
    "uses_fedramp_api_key"; "auth_selection_telemetry";
    "gateway_auth_headers"; "gateway_auth_error_mapping";
    "shared_state_weak_caches"; "provider_construction_dispatch";
    "resolve_request_auth"; "request_auth_owner";
    "redirect_policy_override"; "resolve_request_selection" ]

let codex_provider_login_root_supply_semantics_registry_count =
  List.length codex_provider_login_root_supply_semantics_registry
