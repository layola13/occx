(* Completeness deepening round 36 (2026-12-25): login
   default-client + token-data + revoke + auth-env-telemetry +
   outbound-proxy execution本体, semantic 1:1 at 52baeae.
   Transcribes the executing layer earlier rounds left as
   shaping helpers over supplied state —
   login/src/auth/default_client.rs whole (USER_AGENT_SUFFIX
   cell, Originator + ORIGINATOR once-cell with env override
   winning over the provided value and invalid header values
   falling back to codex_cli_rs, set_default_originator
   InvalidHeaderValue/AlreadyInitialized arms, originator()
   env-caching arm, add_originator_header non-default valid
   override, first-party / first-party-chat originator sets,
   get_codex_user_agent prefix/suffix composition with the
   trimmed parenthesized suffix, sanitize_user_agent
   candidate -> per-char underscore sanitized -> fallback ->
   originator ladder, create_client / with_chatgpt_cookies /
   without_request_logging builder plans, create_client_for_
   route{,_with_settings,_async} legacy-fallback + managed /
   sensitive-header pool ladder with sandboxed and
   ReqwestDefault arms, ClientRedirectPolicy,
   create_transport_for_routes_async direct-client vs pool
   ladder, the single build permit held across spawn_blocking,
   default_http_client_builder default headers + Cloudflare
   cookie store, build_default_client sandboxed direct vs
   transport-default-proxy, raw/default auth clients,
   default_headers originator/User-Agent/residency, and
   is_sandboxed seatbelt gate), outbound_proxy.rs whole
   (AuthRouteConfig from factory, application policy,
   local bootstrap factory, authentication_factory endpoint
   restriction, bootstrap factory fallback,
   http_client_factory_for_bootstrap restrict_to_endpoints),
   auth_env_telemetry.rs whole (presence probes with
   NotUnicode counting present, provider env-key name bucketed
   to "configured", otel metadata projection),
   token_data.rs whole (TokenData serde with id_token
   deserialize/serialize through raw_jwt, provenance /
   login_owner_id skip_serializing_if, managed_session_id
   owner-or-user ladder, AccountOAuthProvenance,
   IdTokenInfo plan display/raw/workspace/fedramp,
   IdClaims profile-email fallback and auth-claims user_id
   fallback with strict typed fields, decode_jwt_payload
   first-three-segments + URL_SAFE_NO_PAD + JSON arms,
   parse_jwt_expiration exp range arm,
   parse_chatgpt_account_user_id account gate + exact-three
   segments + membership filter), auth/revoke.rs whole
   (RevokeTokenKind hint/client_id arms, request JSON with
   client_id only for refresh, revocable_token managed-
   ChatGPT + refresh-before-access ladder, resolved auth
   mode defaulting, collect_logout_grant distinct grants,
   revoke_oauth_token POST JSON + 10s timeout + success /
   "failed to revoke {kind}: {status}: {message}" arms with
   try_parse_error_message, revoke_token_endpoint override /
   derived / default ladder and derive_revoke_token_endpoint
   set_path + clear-query normalization).
   Env/HTTP/clock are host callbacks with the same ordering;
   credentials are never logged or persisted here.
   Overlap registered only: originator/UA/JWT shaping from
   Codex_auth, revocable/endpoint shaping from
   Codex_auth_modes, residency from Codex_provider_info;
   nothing replaced.  ococ overlap unchanged. *)

module J = Codex_json
module A = Codex_auth
module M = Codex_auth_modes
module I = Codex_provider_info
module U = Codex_encoding_utilities

let registry =
  [ "user_agent_suffix cell trim/paren";
    "get_originator_value env wins";
    "get_originator_value invalid fallback";
    "set_default_originator invalid arm";
    "set_default_originator already-initialized";
    "originator env caching arm";
    "originator no-env uncached default";
    "add_originator_header default no-op";
    "add_originator_header invalid ignored";
    "add_originator_header override insert";
    "is_first_party_originator set";
    "is_first_party_chat_originator set";
    "get_codex_user_agent composition";
    "sanitize_user_agent valid candidate";
    "sanitize_user_agent per-char underscore";
    "sanitize_user_agent fallback ladder";
    "create_client builder plan";
    "create_client_with_chatgpt_cookies pool gate";
    "create_client_without_request_logging plan";
    "create_client_for_route legacy fallback";
    "create_client_for_route managed pool";
    "create_client_for_route sandboxed arms";
    "create_client_for_route reqwest-default arm";
    "create_client_for_route respecting proxy";
    "redirect policy builder arms";
    "route async permit + spawn_blocking";
    "create_transport direct-client gate";
    "create_transport pool fallback arms";
    "default builder headers + cookie store";
    "build_default_client sandboxed direct";
    "raw auth client no default headers";
    "default auth client route class auth";
    "default_headers residency arm";
    "is_sandboxed seatbelt gate";
    "auth_route_config bootstrap factory";
    "auth_route_config endpoint restriction";
    "auth env telemetry presence probes";
    "auth env telemetry configured bucket";
    "token_data serde id_token raw_jwt";
    "token_data skip_serializing_if arms";
    "managed_session_id owner-or-user";
    "id_token plan display/raw";
    "id_token workspace/fedramp gates";
    "decode_jwt_payload segment arms";
    "parse_jwt_expiration exp arms";
    "parse_chatgpt_account_user_id gates";
    "parse_chatgpt_jwt_claims fallbacks";
    "revoke kind hint/client_id";
    "revocable_token ladder";
    "collect_logout_grant distinct";
    "revoke request json shape";
    "revoke send success/error wording";
    "revoke endpoint override ladder";
    "derive_revoke endpoint normalization" ]

let registry_count = List.length registry

(* ---------- default_client originator state ---------- *)

type client_state = {
  mutable originator_cell : string option;
  mutable suffix_cell : string option;
}

let client_state_create () = { originator_cell = None; suffix_cell = None }

let get_originator_value ~getenv provided =
  let value =
    match getenv A.internal_originator_override_env_var with
    | Some v -> v
    | None -> Option.value provided ~default:A.default_originator
  in
  if A.header_value_valid value then value else A.default_originator

type set_originator_error = Invalid_header_value | Already_initialized

let set_default_originator state ~getenv value =
  if not (A.header_value_valid value) then Error Invalid_header_value
  else if state.originator_cell <> None then Error Already_initialized
  else begin
    state.originator_cell <- Some (get_originator_value ~getenv (Some value));
    Ok ()
  end

let originator state ~getenv =
  match state.originator_cell with
  | Some value -> value
  | None ->
      if getenv A.internal_originator_override_env_var <> None then begin
        let value = get_originator_value ~getenv None in
        match state.originator_cell with
        | Some existing -> existing
        | None ->
            state.originator_cell <- Some value;
            value
      end
      else get_originator_value ~getenv None

let add_originator_header state ~getenv headers originator_value =
  if originator_value = originator state ~getenv then headers
  else if A.header_value_valid originator_value then
    ("originator", originator_value)
    :: List.filter
         (fun (name, _) -> String.lowercase_ascii name <> "originator")
         headers
  else headers

(* ---------- user agent ---------- *)

(* sanitize_user_agent: chars outside ' '..='~' become one
   underscore per Unicode scalar, not per byte. *)
let sanitize_user_agent state ~getenv candidate fallback =
  if A.header_value_valid candidate then candidate
  else
    let buf = Buffer.create (String.length candidate) in
    let rec go i =
      if i < String.length candidate then begin
        let c = candidate.[i] in
        let code = Char.code c in
        if code < 128 then begin
          Buffer.add_char buf (if c >= ' ' && c <= '~' then c else '_');
          go (i + 1)
        end
        else begin
          Buffer.add_char buf '_';
          let step =
            if code >= 0xf0 then 4
            else if code >= 0xe0 then 3
            else if code >= 0xc0 then 2
            else 1
          in
          go (min (String.length candidate) (i + step))
        end
      end
    in
    go 0;
    let sanitized = Buffer.contents buf in
    if sanitized <> "" && A.header_value_valid sanitized then sanitized
    else if A.header_value_valid fallback then fallback
    else originator state ~getenv

let get_codex_user_agent state ~getenv ~os_type ~os_version ~arch
    ~terminal_token =
  let prefix =
    Printf.sprintf "%s/%s (%s %s; %s) %s"
      (originator state ~getenv)
      A.build_version os_type os_version arch terminal_token
  in
  let suffix =
    match state.suffix_cell with
    | Some value ->
        let value = U.trim value in
        if value = "" then "" else Printf.sprintf " (%s)" value
    | None -> ""
  in
  sanitize_user_agent state ~getenv (prefix ^ suffix) prefix

let default_headers state ~getenv ~user_agent ~residency =
  let headers =
    [ ("originator", originator state ~getenv) ]
    @ (if A.header_value_valid user_agent then [ ("user-agent", user_agent) ]
       else [])
  in
  match residency with
  | Some req ->
      headers
      @ [ (I.residency_header_name, I.residency_requirement_to_string req) ]
  | None -> headers

let is_sandboxed ~getenv = getenv "CODEX_SANDBOX" = Some "seatbelt"

(* ---------- client construction plans ---------- *)

type redirect_policy = Default_redirect | Reject_redirect

type client_plan =
  | Direct_default (* build_default_client *)
  | Direct_no_logging
  | Pool of {
      route_class : string;
      legacy_fallback : bool;
      sandboxed_arm : string;
      custom_ca_fallback : bool;
      without_redirects : bool;
      without_request_logging : bool;
      chatgpt_cookies : bool;
    }
  | Respecting_proxy of { route_class : string }

let builder_plan ~redirect_policy ~without_request_logging =
  ( redirect_policy = Reject_redirect,
    without_request_logging,
    (* default_http_client_builder always adds default headers
       and the ChatGPT Cloudflare cookie store *)
    true )

let create_client_plan ~sandboxed =
  ignore sandboxed;
  Direct_default

let create_client_without_request_logging_plan () = Direct_no_logging

let create_client_with_chatgpt_cookies_plan ~managed
    ~protects_sensitive_headers ~sandboxed ~reqwest_default =
  if (not managed) && not protects_sensitive_headers then Direct_no_logging
  else
    Pool
      {
        route_class = "api";
        legacy_fallback = true;
        sandboxed_arm =
          (if sandboxed then "legacy_direct_proxy_and_custom_ca"
           else if reqwest_default then "legacy_custom_ca"
           else "none");
        custom_ca_fallback = sandboxed || reqwest_default;
        without_redirects = false;
        without_request_logging = true;
        chatgpt_cookies = true;
      }

let create_client_for_route_plan ~managed ~protects_sensitive_headers
    ~sandboxed ~reqwest_default ~route_class ~redirect_policy =
  let legacy_fallback =
    redirect_policy = Default_redirect || not protects_sensitive_headers
  in
  if managed || protects_sensitive_headers || not legacy_fallback then
    Pool
      {
        route_class;
        legacy_fallback;
        sandboxed_arm =
          (if sandboxed then
             if legacy_fallback then "legacy_direct_proxy_and_custom_ca"
             else "direct_proxy"
           else if legacy_fallback && reqwest_default then "legacy_custom_ca"
           else "none");
        custom_ca_fallback =
          sandboxed || (legacy_fallback && reqwest_default);
        without_redirects = redirect_policy = Reject_redirect;
        without_request_logging = false;
        chatgpt_cookies = true;
      }
  else if reqwest_default || sandboxed then Direct_default
  else Respecting_proxy { route_class }

let create_transport_plan ~managed ~protects_sensitive_headers ~sandboxed
    ~reqwest_default ~route_class ~redirect_policy =
  if
    redirect_policy = Default_redirect && (not managed)
    && (not protects_sensitive_headers)
    && (reqwest_default || sandboxed)
  then Direct_default
  else
    Pool
      {
        route_class;
        legacy_fallback = redirect_policy = Default_redirect;
        sandboxed_arm =
          (if sandboxed then
             match redirect_policy with
             | Default_redirect -> "legacy_direct_proxy_and_custom_ca"
             | Reject_redirect -> "direct_proxy"
           else if reqwest_default && redirect_policy = Default_redirect
           then "legacy_custom_ca"
           else "none");
        custom_ca_fallback =
          sandboxed
          || (reqwest_default && redirect_policy = Default_redirect);
        without_redirects = redirect_policy = Reject_redirect;
        without_request_logging = false;
        chatgpt_cookies = true;
      }

(* The single build permit is held across the blocking build;
   a second concurrent build waits rather than racing. *)
type build_permit = { mutable held : bool }

let with_build_permit permit build =
  if permit.held then Error "route-aware client build already in progress"
  else begin
    permit.held <- true;
    Fun.protect ~finally:(fun () -> permit.held <- false) build
  end

let raw_auth_client_plan endpoint =
  (endpoint, "auth", (* without request logging, no default headers *) true)

let default_auth_client_plan ~managed ~protects_sensitive_headers ~sandboxed
    ~reqwest_default endpoint =
  ignore endpoint;
  create_client_for_route_plan ~managed ~protects_sensitive_headers
    ~sandboxed ~reqwest_default ~route_class:"auth"
    ~redirect_policy:Default_redirect

(* ---------- outbound_proxy AuthRouteConfig ---------- *)

type auth_route_config = {
  factory_policy : string;
  application_policy : string;
  local_bootstrap_policy : string option;
}

let auth_route_config_of_factory factory_policy =
  {
    factory_policy;
    application_policy = factory_policy;
    local_bootstrap_policy = None;
  }

let with_application_network_policy cfg policy =
  { cfg with application_policy = policy }

let with_local_bootstrap_factory cfg policy =
  { cfg with local_bootstrap_policy = Some policy }

let bootstrap_policy cfg =
  Option.value cfg.local_bootstrap_policy ~default:cfg.factory_policy

(* authentication_factory: without a local bootstrap factory
   the plain factory is used; with one, the bootstrap policy
   restricted to the single endpoint. *)
let authentication_factory cfg endpoint =
  match cfg.local_bootstrap_policy with
  | None -> (cfg.factory_policy, [])
  | Some _ -> (bootstrap_policy cfg, [ endpoint ])

let http_client_factory_for_bootstrap cfg endpoints =
  (bootstrap_policy cfg, endpoints)

(* ---------- auth_env_telemetry ---------- *)

type env_probe = Present_value of string | Not_unicode | Not_present

let env_var_present = function
  | Present_value value -> U.trim value <> ""
  | Not_unicode -> true
  | Not_present -> false

type auth_env_telemetry = {
  openai_api_key_env_present : bool;
  codex_api_key_env_present : bool;
  codex_api_key_env_enabled : bool;
  provider_env_key_name : string option;
  provider_env_key_present : bool option;
  refresh_token_url_override_present : bool;
}

let collect_auth_env_telemetry ~probe (provider : I.t)
    ~codex_api_key_env_enabled =
  {
    openai_api_key_env_present = env_var_present (probe "OPENAI_API_KEY");
    codex_api_key_env_present = env_var_present (probe "CODEX_API_KEY");
    codex_api_key_env_enabled;
    provider_env_key_name =
      Option.map (fun _ -> "configured") provider.env_key;
    provider_env_key_present =
      Option.map (fun name -> env_var_present (probe name)) provider.env_key;
    refresh_token_url_override_present =
      env_var_present (probe A.refresh_token_url_override_env_var);
  }

(* ---------- token_data ---------- *)

let managed_session_id (tokens : A.token_data) =
  match tokens.id_token.chatgpt_user_id with
  | Some user_id when user_id <> "" -> (
      match tokens.login_owner_id with
      | Some owner when owner <> "" -> Some owner
      | _ -> Some user_id)
  | _ -> None

let token_data_to_json = A.token_data_to_json
let token_data_of_json = A.token_data_of_json
let parse_chatgpt_jwt_claims = A.parse_chatgpt_jwt_claims

(* parse_jwt_expiration: exp must be an i64 when present;
   out-of-range timestamps collapse to None. *)
let parse_jwt_expiration jwt =
  match A.decode_jwt_payload jwt with
  | Error e -> Error e
  | Ok claims -> (
      match J.get "exp" claims with
      | None | Some J.Null -> Ok None
      | Some (J.Num n) -> (
          match Int64.of_string_opt n with
          | None -> Error "invalid type: expected i64 for field `exp`"
          | Some exp ->
              (* DateTime::from_timestamp range *)
              if exp < -62167219200L || exp > 253402300799L then Ok None
              else Ok (Some exp))
      | Some _ -> Error "invalid type: expected i64 for field `exp`")

let parse_chatgpt_account_user_id jwt account_id =
  if account_id = "" || U.trim account_id <> account_id then Ok None
  else if List.length (String.split_on_char '.' jwt) <> 3 then
    Error "invalid ID token format"
  else
    match A.decode_jwt_payload jwt with
    | Error e -> Error e
    | Ok claims -> (
        match J.get "https://api.openai.com/auth" claims with
        | None | Some J.Null -> Ok None
        | Some auth ->
            let strict_string name =
              match J.get name auth with
              | None | Some J.Null -> Ok None
              | Some (J.Str s) -> Ok (Some s)
              | Some _ ->
                  Error
                    (Printf.sprintf "invalid type for field `%s`" name)
            in
            let ( let* ) = Result.bind in
            let* claimed_account = strict_string "chatgpt_account_id" in
            if claimed_account <> Some account_id then Ok None
            else
              let* user_id = strict_string "chatgpt_account_user_id" in
              Ok
                (match user_id with
                | Some id when id <> "" && U.trim id = id -> Some id
                | _ -> None))

(* ---------- revoke ---------- *)

let revoke_timeout_seconds = M.revoke_http_timeout_seconds
let revocable_token = M.revocable_token
let revoke_request_json = M.revoke_request_json
let derive_revoke_token_endpoint = M.derive_revoke_token_endpoint

let collect_logout_grant grants auth =
  match M.revocable_token auth with
  | None -> grants
  | Some token ->
      if List.exists (fun g -> M.revocable_token g = Some token) grants
      then grants
      else grants @ [ auth ]

let revoke_token_endpoint_with_env ~getenv =
  match getenv A.revoke_token_url_override_env_var with
  | Some endpoint -> endpoint
  | None -> (
      match getenv A.refresh_token_url_override_env_var with
      | Some refresh_endpoint -> (
          match M.derive_revoke_token_endpoint refresh_endpoint with
          | Some endpoint -> endpoint
          | None -> A.revoke_token_url)
      | None -> A.revoke_token_url)

type revoke_response = { status : int; status_text : string; body : string }

(* revoke_oauth_token over an injected send: POST JSON with
   the default-client headers and the 10s timeout; success is
   any 2xx; failure wording is verbatim. *)
let revoke_oauth_token ~send ~headers ~endpoint ~token ~kind =
  let request_headers =
    ("content-type", "application/json") :: headers
  in
  match
    send ~endpoint ~headers:request_headers
      ~body:(J.to_string (M.revoke_request_json ~token ~kind))
      ~timeout_seconds:revoke_timeout_seconds
  with
  | Error msg -> Error msg
  | Ok resp ->
      if resp.status >= 200 && resp.status < 300 then Ok ()
      else
        Error
          (Printf.sprintf "failed to revoke %s: %d %s: %s"
             (M.revoke_token_kind_hint kind)
             resp.status resp.status_text
             (M.try_parse_error_message resp.body))

let revoke_auth_tokens ~send ~headers ~getenv auth =
  match auth with
  | None -> Ok ()
  | Some auth -> (
      match M.revocable_token auth with
      | None -> Ok ()
      | Some (token, kind) ->
          revoke_oauth_token ~send ~headers
            ~endpoint:(revoke_token_endpoint_with_env ~getenv)
            ~token ~kind)
