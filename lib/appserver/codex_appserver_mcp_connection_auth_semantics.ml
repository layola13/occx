(* Completeness deepening round 12 (overall round 11, appserver
   line): behavioral 1:1 transcription of the MCP connection /
   auth / resource Partial modules that earlier rounds only noted
   generically (backend/long-tail notes): codex-mcp
   connection_pool, mcp/auth, ema_token_source, resource_origin,
   ema_auth, trusted_access, connection_manager/resources,
   codex_apps/file_params, auth, ema_account, sandbox_metadata,
   parent_socket and app-server mcp_event_stream
   (openai/codex 52baeae).  Sharing/lease decisions, OAuth scope
   and auth-status guard order, EMA account/keyring source
   pinning and recovery, resource-origin bounds, trusted-access
   gating and response mapping, file-param schema masking,
   request-auth owner binding, sandbox/parent-socket metadata
   and event-stream reconnect decisions; live MCP transports,
   OAuth/IdP HTTP, keyring and thread backends stay in
   COVERAGE.md.  Overlap registered only: ococ lib/mcp.ml,
   lib/mcp_remote.ml, lib/mcp_resilience.ml, lib/mcp_wiring.ml
   and lib/json.ml overlap in MCP/JSON framing shape; no ococ
   code linked or copied (opencode session semantics differ). *)

module J = Codex_json

let transcribed_modules =
  [
    ("codex-mcp/src/connection_pool.rs", 595);
    ("codex-mcp/src/mcp/auth.rs", 579);
    ("codex-mcp/src/ema_token_source.rs", 426);
    ("codex-mcp/src/resource_origin.rs", 391);
    ("codex-mcp/src/ema_auth.rs", 349);
    ("codex-mcp/src/trusted_access.rs", 328);
    ("codex-mcp/src/connection_manager/resources.rs", 297);
    ("codex-mcp/src/codex_apps/file_params.rs", 219);
    ("codex-mcp/src/auth.rs", 204);
    ("codex-mcp/src/ema_account.rs", 115);
    ("codex-mcp/src/sandbox_metadata.rs", 112);
    ("codex-mcp/src/parent_socket.rs", 83);
    ( "app-server/src/request_processors/mcp_event_stream.rs",
      335 );
  ]

(* ---------- shared helpers ---------- *)

let trim s =
  let n = String.length s in
  let i = ref 0 and j = ref (n - 1) in
  while
    !i < n
    && (s.[!i] = ' ' || s.[!i] = '\t' || s.[!i] = '\n' || s.[!i] = '\r')
  do
    incr i
  done;
  while
    !j >= !i
    && (s.[!j] = ' ' || s.[!j] = '\t' || s.[!j] = '\n' || s.[!j] = '\r')
  do
    decr j
  done;
  if !j < !i then "" else String.sub s !i (!j - !i + 1)

let starts_with prefix s =
  String.length s >= String.length prefix
  && String.sub s 0 (String.length prefix) = prefix

let ends_with suffix s =
  String.length s >= String.length suffix
  && String.sub s (String.length s - String.length suffix)
       (String.length suffix)
     = suffix

let trim_end_matches c s =
  let j = ref (String.length s - 1) in
  while !j >= 0 && s.[!j] = c do
    decr j
  done;
  if !j < 0 then "" else String.sub s 0 (!j + 1)

let contains_sub needle s =
  let nn = String.length needle and ns = String.length s in
  let rec go i =
    i + nn <= ns && (String.sub s i nn = needle || go (i + 1))
  in
  nn = 0 || go 0

let nonempty_trimmed = function
  | Some s -> trim s <> ""
  | None -> false

(* ---------- connection_pool.rs ---------- *)

let lease_capability = "codex/connection-lease"
let lease_meta_key = "codex/connectionLease"
let lease_request_timeout_secs = 5
let lease_open_method = "codex/connection/open"
let lease_release_method = "codex/connection/release"
let shared_protocol_version = "2026-07-28"

(* ConnectionKey equality: name, identity, account, startup
   timeout and catalog limit, plus auth state by manager identity
   and the three generations; credential refresh alone (same
   generations) keeps the key, an owner change does not. *)
type connection_key = {
  server_name : string;
  identity : string;
  account : string;
  auth_manager_id : int option;
  owner_generation : int;
  source_generation : int;
  login_generation : int;
  startup_timeout_ms : int;
  catalog_item_limit : int;
}

let connection_key_equal a b =
  a.server_name = b.server_name && a.identity = b.identity
  && a.account = b.account
  && a.startup_timeout_ms = b.startup_timeout_ms
  && a.catalog_item_limit = b.catalog_item_limit
  &&
  match (a.auth_manager_id, b.auth_manager_id) with
  | None, None -> true
  | Some x, Some y ->
      x = y && a.owner_generation = b.owner_generation
      && a.source_generation = b.source_generation
      && a.login_generation = b.login_generation
  | _ -> false

type sharing = Private | Negotiated | Owned | Shared

(* SharingNegotiation::finish: only the stateless 2026-07-28
   protocol with no startup input request negotiates; finishing
   detaches the startup elicitation callback either way, and a
   private outcome cancels sharing_declined to wake joiners. *)
let sharing_finish ~protocol_version ~sharing_declined =
  if protocol_version = shared_protocol_version && not sharing_declined
  then (Negotiated, `Detach_callback)
  else (Private, `Cancel_sharing_declined)

(* While attached, a startup elicitation binds the connection to
   its first chat (declines sharing, forwards); once detached the
   callback answers Cancel with no content/meta. *)
let negotiation_elicitation ~callback_attached =
  if callback_attached then `Decline_sharing_and_forward
  else `Cancel_empty

(* Only a Shared lease exposes a server lease id in request meta;
   Private/Negotiated/Owned chats carry none. *)
let server_lease_visible = function Shared -> true | _ -> false

let server_tracks_leases capabilities =
  match capabilities with
  | Some caps -> (
      match J.find "extensions" caps with
      | Some ext -> J.find lease_capability ext <> None
      | None -> false)
  | None -> false

type acquire_outcome =
  | Acquire_cancelled (* retired slot *)
  | Acquire_joiner
  | Acquire_creator
  | Acquire_retry_closed

(* acquire(): a retired slot is Cancelled; an existing entry is
   joinable only with an equal key, sharing not declined, a live
   owner, and a pending-or-negotiated client; otherwise this chat
   creates the entry (startup spawned independently of its own
   cancellation).  A peeked-closed client is removed and the
   acquire loop retries instead of handing out the dead entry. *)
let acquire_decision ~slot_retired ~existing_joinable ~peeked_closed =
  if slot_retired then Acquire_cancelled
  else if peeked_closed then Acquire_retry_closed
  else if existing_joinable then Acquire_joiner
  else Acquire_creator

let entry_joinable ~key_equal ~sharing_declined ~owner_live
    ~client_state =
  key_equal && not sharing_declined && owner_live
  &&
  match client_state with
  | `Pending -> true
  | `Ready sharing -> sharing = Negotiated
  | `Failed -> false

type connect_outcome =
  | Connect_shared
  | Connect_owned
  | Connect_private_fallback
  | Connect_cancelled

(* connect(): the creator keeps its result (timed from creation);
   a joiner shares only a Negotiated client; a declined/failed/
   legacy outcome drops the lease and starts privately with the
   chat's own elicitation authority (timed from the fallback).
   A negotiated client that is not Shared (creator of a private
   server) becomes Owned and leaves the pool. *)
let connect_decision ~role ~outcome ~client_sharing =
  match (role, outcome) with
  | _, `Cancelled -> Connect_cancelled
  | `Creator, `Ready ->
      if client_sharing = Negotiated then Connect_shared
      else Connect_owned
  | `Joiner, `Ready ->
      if client_sharing = Negotiated then Connect_shared
      else Connect_private_fallback
  | `Joiner, `Sharing_declined -> Connect_private_fallback
  | `Creator, `Sharing_declined -> Connect_private_fallback
  | _, `Failed -> Connect_private_fallback

(* Only new connections are timed, through lease registration
   even if it fails; joiners of a ready entry are not timed. *)
let connect_measurement ~role ~outcome =
  match connect_decision ~role ~outcome ~client_sharing:Negotiated with
  | Connect_shared -> role = `Creator
  | Connect_owned | Connect_private_fallback -> true
  | Connect_cancelled -> role = `Creator

(* tool_catalog_for_chat: the creator reads its startup snapshot;
   a joiner relists uncached (never waiting on or mutating
   another chat's catalog), publishing to the cache only as the
   newest fetch and stamping the tool-list revision only when
   change tracking is on.  The shared definition is replaced
   only when tools or meta actually differ; each chat gets its
   own catalog object with no update stream. *)
let catalog_source = function
  | `Creator -> `Startup_snapshot
  | `Joiner -> `Relist_uncached

let catalog_publish ~is_joiner ~track_changes =
  if is_joiner then
    if track_changes then `Publish_if_newest_with_revision
    else `Publish_if_newest
  else `No_publish

let catalog_replace ~tools_equal ~meta_equal =
  not (tools_equal && meta_equal)

(* open_on_server: the lease future is published under the owner
   lock before awaiting, so a racing release waits for the open;
   an already-released owner is Cancelled.  The 5s bound removes
   the entry from the pool but preserves the actual reply. *)
let lease_open_decision ~owner_present ~timed_out =
  if not owner_present then Error "Cancelled"
  else if timed_out then
    Error
      "timed out waiting for the MCP server to open a connection \
       lease"
  else Ok ()

type lease_release =
  | Release_last_owner_shutdown
  | Release_server_lease
  | Release_already_released

(* release(): cancelling the chat scope first; the last owner
   cancels entry startup, leaves the pool and shuts the physical
   client down; earlier owners release only their server lease
   (pending calls cancelled and awaited before the release
   request, whose failure removes the entry from the pool).
   Release is idempotent and also runs on Drop, outside any
   runtime.  A release that exceeds 5s still completes in the
   background after the entry leaves the pool. *)
let lease_release_decision ~owner_present ~is_last_owner
    ~has_server_lease =
  if not owner_present then Release_already_released
  else if is_last_owner then Release_last_owner_shutdown
  else if has_server_lease then Release_server_lease
  else Release_already_released

let server_lease_release_steps ~opened_ok =
  if not opened_ok then []
  else [ "cancel_and_wait_requests"; lease_release_method ]

(* Slot retire removes an acquired entry from the pool and makes
   later acquires Cancelled; shutdown waits close the task
   tracker before awaiting tracked releases. *)
let slot_retire ~state =
  match state with
  | `Acquired -> (`Retired, true)
  | `Available | `Retired -> (`Retired, false)

(* ---------- mcp/auth.rs ---------- *)

(* resolve_oauth_callback: a per-server callback URL wins
   verbatim; without a (non-blank) registered client id the
   global callback is the legacy redirect; with one, the
   callback-specific resolution ties it to that client. *)
let oauth_callback_decision ~server_callback ~client_id
    ~global_callback =
  match server_callback with
  | Some url -> `Server url
  | None ->
      if nonempty_trimmed client_id then `Callback_specific
      else `Global global_callback

(* oauth_login_candidate: only streamable-HTTP transports
   without a bearer-token env var can do OAuth login; the
   candidate starts callback-specific with no discovered scopes. *)
let oauth_login_candidate ~transport ~bearer_token_env_var =
  transport = "streamableHttp" && bearer_token_env_var = None

let oauth_login_support ~candidate ~discovery =
  if not candidate then `Unsupported
  else
    match discovery with
    | `Found -> `Supported
    | `None_found -> `Unsupported
    | `Error -> `Unknown

(* discover_supported_scopes collapses Unsupported and Unknown
   to None; only Supported carries discovered scopes. *)
let discovered_scopes_of_support = function
  | `Supported scopes -> scopes
  | `Unsupported | `Unknown -> None

type scopes_source = Explicit | Configured | Discovered | Empty

(* resolve_oauth_scopes precedence: explicit, then configured
   (an explicitly empty configured list is preserved), then a
   non-empty discovered list, else empty. *)
let resolve_oauth_scopes ~explicit ~configured ~discovered =
  match explicit with
  | Some scopes -> (scopes, Explicit)
  | None -> (
      match configured with
      | Some scopes -> (scopes, Configured)
      | None -> (
          match discovered with
          | Some (_ :: _ as scopes) -> (scopes, Discovered)
          | _ -> ([], Empty)))

(* Retrying without scopes is only for discovered scopes
   rejected by the provider (OAuthProviderError), never for
   explicit/configured scopes or transport errors. *)
let should_retry_without_scopes ~source ~provider_error =
  source = Discovered && provider_error

type auth_state =
  | Auth_unsupported
  | Auth_unknown
  | Auth_bearer_token
  | Auth_oauth
  | Auth_logged_out_login
  | Auth_logged_out_reauthentication

(* compute_auth_statuses: a request-auth provider short-circuits
   to Unsupported without storage work; per-server errors warn
   and become Unknown; the EMA account grant read is shared
   across servers; agent plugins use the AgentPluginV1 redirect
   mode, everything else Legacy. *)
let auth_status_entry ~has_request_auth_provider ~computed =
  if has_request_auth_provider then Auth_unsupported
  else match computed with Ok s -> s | Error () -> Auth_unknown

let oauth_redirect_mode ~is_agent_plugin =
  if is_agent_plugin then "AgentPluginV1" else "Legacy"

(* compute_auth_status guard order: disabled -> Unsupported;
   EMA registration/transport/scope/owner checks, then usable
   account grant -> BearerToken, else stored EMA identity ->
   OAuth / Reauthentication / Login; ChatGPT auth on a
   non-local environment -> BearerToken only with an explicit
   Authorization header, else Unsupported; runtime ChatGPT auth
   (codex backend, HTTP, no bearer env) -> BearerToken; stdio
   -> Unsupported; an HTTP headers helper is never executed for
   status (credentials only, else Unknown); otherwise discovery
   with LOCAL timeout locally, Requested remotely. *)
let auth_status_decision ~enabled ~auth_kind ~ema_registration
    ~ema_scope ~ema_owner_ok ~ema_account_usable ~ema_stored
    ~is_local_environment ~explicit_authorization ~runtime_auth
    ~transport ~headers_helper ~discovery =
  if not enabled then Auth_unsupported
  else if auth_kind = "ema_auth" then
    if not ema_registration then Auth_unsupported
    else if not ema_scope || not ema_owner_ok then
      Auth_logged_out_login
    else if ema_account_usable then Auth_bearer_token
    else
      match ema_stored with
      | `Usable -> Auth_oauth
      | `Unusable -> Auth_logged_out_reauthentication
      | `Absent -> Auth_logged_out_login
  else if auth_kind = "chatgpt" && not is_local_environment then
    if explicit_authorization then Auth_bearer_token
    else Auth_unsupported
  else if runtime_auth then Auth_bearer_token
  else if transport = "stdio" then Auth_unsupported
  else if headers_helper then
    match discovery with
    | `Credentials state -> state
    | `None -> Auth_unknown
  else
    match discovery with
    | `Credentials state -> state
    | `None -> Auth_unknown

let oauth_discovery_timeout ~is_local_environment =
  if is_local_environment then "LOCAL" else "Requested"

let runtime_auth_applies ~auth_kind ~uses_codex_backend ~transport
    ~bearer_token_env_var =
  auth_kind = "chatgpt" && uses_codex_backend
  && transport = "streamableHttp" && bearer_token_env_var = None

(* ---------- ema_account.rs ---------- *)

(* EmaState remembers a rejected account credential per
   registration only; rejecting again replaces that
   registration's marker (bounding refresh/rejection cycles)
   and never touches other registrations.  Debug is
   non-exhaustive: no tokens are retained or shown. *)
type ema_rejection = { registration : string; revision : string }

let ema_reject markers registration revision =
  List.filter (fun m -> m.registration <> registration) markers
  @ [ { registration; revision } ]

let ema_requires_sign_in markers registration revision =
  List.exists
    (fun m -> m.registration = registration && m.revision = revision)
    markers

type account_grant_facts = {
  provenance_issuer : string option;
  provenance_client_id : string;
  idp_issuer : string;
  idp_client_id : string;
  idp_has_client_secret : bool;
  login_owner_id : string option;
  refresh_token : string;
  chatgpt_user_id : string option;
  account_id : string option;
  id_token_account_id : string option;
  oidc_identity_usable : bool;
}

(* account_grant_is_usable: provenance issuer must equal the IdP
   issuer; a provisioned IdP secret binds the grant to the
   configured client; owner, refresh token, user and account
   ids must be present (refresh non-blank after trim), the ID
   token account must match, and the OIDC identity must verify
   for that issuer/client. *)
let account_grant_is_usable f =
  match f.provenance_issuer with
  | None -> false
  | Some issuer ->
      issuer = f.idp_issuer
      && ((not f.idp_has_client_secret)
         || f.provenance_client_id = f.idp_client_id)
      && nonempty_trimmed f.login_owner_id
      && trim f.refresh_token <> ""
      && nonempty_trimmed f.chatgpt_user_id
      && nonempty_trimmed f.account_id
      && f.id_token_account_id = f.account_id
      && f.oidc_identity_usable

let ema_account_is_usable ~auth_kind ~grant_usable ~requires_sign_in =
  auth_kind = "chatgpt" && grant_usable && not requires_sign_in

(* account_configuration_issue wording, in order: a legacy grant
   without an owner id from this issuer (provenance or issuer
   hint) asks for a fresh Codex sign-in; an issuer differing
   only by trailing slash asks to align configuration. *)
let account_configuration_issue ~has_tokens ~login_owner_id
    ~provenance_issuer ~issuer_hint ~idp_issuer =
  if not has_tokens then None
  else if
    login_owner_id = None
    && (provenance_issuer = Some idp_issuer || issuer_hint)
  then
    Some
      "Sign in to your Codex account again to enable this \
       enterprise MCP server"
  else
    match provenance_issuer with
    | Some issuer
      when issuer <> idp_issuer
           && trim_end_matches '/' issuer
              = trim_end_matches '/' idp_issuer ->
        Some
          "Codex sign-in and enterprise MCP issuer strings \
           differ by a trailing slash; align their OIDC issuer \
           configuration"
    | _ -> None

(* ---------- ema_auth.rs ---------- *)

(* ema_auth_scope needs both the ChatGPT user id and account id. *)
let ema_auth_scope ~user_id ~account_id =
  match (user_id, account_id) with
  | Some u, Some a -> Some (u, a)
  | _ -> None

(* EmaAuth::new admission: scope, an account owner (manager),
   and the cached auth still matching that scope at the same
   login generation; the authority then checks before any
   request.  Revocation fires on EMA cancellation, delivered
   policy invalidation, or a login-generation change. *)
let ema_owner_admission ~scope ~has_manager ~cached_scope_matches
    ~generation_matches =
  if scope = None then Error "ReauthenticationRequired"
  else if not has_manager then
    Error "enterprise MCP requires an account owner"
  else if not (cached_scope_matches && generation_matches) then
    Error "ReauthenticationRequired"
  else Ok ()

let ema_revocation_trigger ~cancelled ~policy_invalidated
    ~login_generation_changed =
  cancelled || policy_invalidated || login_generation_changed

(* check_account: authority, then the account login must still
   be current (failure revokes and is ReauthenticationRequired
   for the Account credential kind), then authority again. *)
let ema_check_account ~authority_ok ~login_current =
  if not authority_ok then `Authority_revoked
  else if not login_current then `Revoke_and_reauthenticate
  else `Current

(* for_storage_change: no new connection when the disabled-ness
   is unchanged, nor for a ready account-pinned connection
   (authenticated without the keyring) even if storage is
   enabled; otherwise a child authority with the new store mode
   sharing the pinned local grant. *)
let ema_storage_change ~was_disabled ~now_disabled ~ready
    ~has_local_grant =
  let using_account = ready && (was_disabled || not has_local_grant) in
  not (was_disabled = now_disabled || using_account)

(* pin_local_grant keeps the first pinned generation across
   storage policy changes; a resumed connection never adopts a
   replacement login.  Authority is checked before and after
   pinning. *)
let ema_pin_decision ~already_pinned =
  if already_pinned then `Keep_pinned else `Pin_snapshot

(* connect gate: authority, EMA transport validation, XAA
   enabled and a directly configured (Config-source) catalog
   registration equal to the server's, else the verbatim
   refusal; a missing registration is its own context. *)
let ema_connect_gate ~xaa_enabled ~catalog_source ~registration_equal
    ~has_registration =
  if not (xaa_enabled && catalog_source = "config" && registration_equal)
  then Error "enterprise MCP requires an enabled, directly configured server"
  else if not has_registration then
    Error "enterprise MCP registration is missing"
  else Ok ()

(* stored_ema_credentials: Disabled store reads nothing; other
   modes read the keyring snapshot for the IdP credential name
   under the scope, with read/task failures as fixed details. *)
let ema_stored_credentials_decision ~store_mode =
  if store_mode = "disabled" then `No_read else `Keyring_snapshot

let ema_credential_read_error = "failed to read enterprise credentials"
let ema_credential_task_error = "enterprise credential read task failed"
let ema_account_read_error = "enterprise MCP account credential read failed"

let ema_account_validation_error =
  "enterprise MCP account credential validation failed"

(* EnterpriseExchangeHttpClient checks authority at dispatch and
   after the response; cancellation wins the biased select with
   the revoked wording, and streamed bodies cancel with it. *)
let ema_exchange_dispatch ~authority_ok ~cancelled =
  if not authority_ok then `Authority_revoked
  else if cancelled then
    `Revoked "enterprise MCP authorization was revoked"
  else `Dispatch

(* ---------- ema_token_source.rs ---------- *)

type credential_source = Account_source | Keyring_source

(* Source selection at construction: a usable, non-rejected
   account grant with provenance pins Account(client_id);
   otherwise the pinned local (keyring) grant; with neither,
   ReauthenticationRequired carrying the configuration issue or
   the enterprise sign-in prompt. *)
let ema_source_selection ~account_usable ~requires_sign_in
    ~has_provenance ~has_local_snapshot =
  if account_usable && not requires_sign_in && has_provenance then
    Ok Account_source
  else if has_local_snapshot then Ok Keyring_source
  else Error `Reauthentication_required

let ema_sign_in_prompt issue =
  match issue with
  | Some s -> s
  | None -> "Complete enterprise sign-in to use this MCP server"

(* initial_access_token step-up: only an Account source failing
   authentication-required, whose grant is now marked rejected,
   may switch once to a saved enterprise login (after rechecking
   the account); a live connection never silently changes
   source otherwise, and the original error is returned. *)
let ema_initial_step_up ~source ~auth_required ~rejected
    ~has_local_snapshot =
  source = Account_source && auth_required && rejected
  && has_local_snapshot

(* account_grant revalidation: usable grant, same provenance
   client, not rejected; rejection is
   InsufficientUserAuthentication(EnterpriseIdentity), the rest
   ReauthenticationRequired. *)
let ema_account_grant_decision ~has_lease ~usable ~client_matches
    ~requires_sign_in =
  if not has_lease then Error "ReauthenticationRequired"
  else if not (usable && client_matches) then
    Error "ReauthenticationRequired"
  else if requires_sign_in then
    Error "InsufficientUserAuthentication(EnterpriseIdentity)"
  else Ok ()

(* Exchange identity: Account resolves IdP identity without
   blocking ordinary refresh, then re-leases and requires the
   same revision, usability and non-rejection; Keyring resolves
   from the pinned snapshot credentials.  The receipt is
   revalidated after exchange (account still usable and not
   rejected, keyring snapshot still current) before the bearer
   is kept; the account is checked again last. *)
let ema_exchange_receipt_ok ~source ~still_usable ~requires_sign_in
    ~snapshot_current =
  match source with
  | Account_source -> still_usable && not requires_sign_in
  | Keyring_source -> snapshot_current

(* idp_rejected: InvalidGrant / InsufficientUserAuthentication
   from the enterprise identity, or IdentityClientRejected. *)
let ema_idp_rejected = function
  | "InvalidGrant(EnterpriseIdentity)"
  | "InsufficientUserAuthentication(EnterpriseIdentity)"
  | "IdentityClientRejected" ->
      true
  | _ -> false

type ema_acquire_step =
  | Ema_token_ready
  | Ema_retry_rotated
  | Ema_unexpected_rotation
  | Ema_publish_rejection
  | Ema_return_error

(* Account acquire: at most two exchange attempts.  On IdP
   rejection or ReauthenticationRequired, a rotated credential
   retries once; repeated rotation is a transient Unexpected
   (Account).  An unchanged rejected credential publishes the
   rejection marker only at the same revision (a refresh
   rotation in between is Unexpected, never a stale marker). *)
let ema_acquire_decision ~attempt ~idp_rejected ~reauth_required
    ~credential_changed ~revision_changed =
  if not (idp_rejected || reauth_required) then Ema_return_error
  else if credential_changed then
    if attempt = 0 then Ema_retry_rotated
    else Ema_unexpected_rotation
  else if idp_rejected && revision_changed then
    Ema_unexpected_rotation
  else if idp_rejected then Ema_publish_rejection
  else Ema_return_error

(* Keyring acquire: an InvalidGrant(EnterpriseIdentity) clears
   the pinned credentials only if still current and the account
   check passes; a clear failure only warns. *)
let ema_keyring_invalidate ~invalid_grant_enterprise ~still_current
    ~account_ok =
  invalid_grant_enterprise && still_current && account_ok

(* access_token: EMA cancellation wins the biased select as
   ReauthenticationRequired; errors keep an existing
   EmaTokenSourceError, wrap EmaAuthFailure with the credential
   kind, map authentication-required to Reauthentication, and
   anything else to Unexpected with its detail. *)
let ema_error_classification ~cancelled ~already_token_error
    ~auth_failure ~authentication_required =
  if cancelled then `Reauthentication_required
  else if already_token_error then `Preserve
  else if auth_failure then `Wrap_with_kind
  else if authentication_required then `Reauthentication_required
  else `Unexpected_detail

let ema_credential_kind = function
  | Account_source -> "Account"
  | Keyring_source -> "Keyring"

(* ---------- resource_origin.rs ---------- *)

let max_origins = 64
let max_origin_bytes = 1024
let codex_apps_server_name = "codex_apps"

(* set_resource_target always writes both meta keys, link_id as
   JSON null when absent, bypassing catalog discovery. *)
let resource_target_meta ~connector_id ~link_id =
  [
    ("connector_id", J.String connector_id);
    ( "link_id",
      match link_id with Some id -> J.String id | None -> J.Null );
  ]

type resource_origin = {
  call_id : string;
  turn_id : string option;
  tool : string;
  connector_id : string;
  link_id : string option;
  uri : string;
  ambiguous_account : bool;
}

let origin_bytes o =
  String.length o.call_id
  + (match o.turn_id with Some t -> String.length t | None -> 0)
  + String.length o.tool + String.length o.connector_id
  + (match o.link_id with Some l -> String.length l | None -> 0)
  + String.length o.uri

(* insert: oversized origins are dropped; a same call+uri entry
   is replaced (moved to the back); the deque is capped at 64
   by evicting the front. *)
let origin_insert origins origin =
  if origin_bytes origin > max_origin_bytes then origins
  else
    let kept =
      List.filter
        (fun o -> o.call_id <> origin.call_id || o.uri <> origin.uri)
        origins
    in
    let kept =
      if List.length kept >= max_origins then
        match kept with _ :: rest -> rest | [] -> []
      else kept
    in
    kept @ [ origin ]

(* checkpoint exists only with widgets; restore rejects (to the
   empty default) more than 64 origins/turns, any origin over
   1024 bytes or with a blank connector, or oversized turn ids;
   links never survive a checkpoint. *)
let origin_checkpoint ~widgets ~turns ~current_turn_id =
  if widgets = [] then None else Some (widgets, turns, current_turn_id)

let origin_restore_valid ~origins ~turns ~current_turn_id =
  List.length origins <= max_origins
  && List.for_all
       (fun o ->
         origin_bytes o <= max_origin_bytes
         && trim o.connector_id <> "")
       origins
  && List.length turns <= max_origins
  && List.for_all (fun t -> String.length t <= max_origin_bytes) turns
  &&
  match current_turn_id with
  | Some t -> String.length t <= max_origin_bytes
  | None -> true

(* observe: TurnStarted (id within bound) becomes current and is
   appended once consecutively, capped at 64; completed MCP
   items and successful McpToolCallEnd events are remembered;
   rollback pops turns, retaining only origins from other known
   turns, and exhausting the turn list resets everything. *)
let origin_observe_turn ~turns ~turn_id =
  if String.length turn_id > max_origin_bytes then turns
  else if turns <> [] && List.nth turns (List.length turns - 1) = turn_id
  then turns
  else
    let turns = turns @ [ turn_id ] in
    if List.length turns > max_origins then
      match turns with _ :: rest -> rest | [] -> []
    else turns

let origin_rollback origins ~turn_id =
  List.filter
    (fun o -> o.turn_id <> None && o.turn_id <> Some turn_id)
    origins

(* remember: only codex_apps calls with a non-blank connector;
   blank link ids become absent; an arguments link_id differing
   from the recorded one marks the account ambiguous.  Widgets
   key by call id; links additionally need a link id, a
   non-error result, resource_link blocks with parseable
   non-plugin/non-skill URIs. *)
let origin_remember_gate ~server ~connector_id =
  server = codex_apps_server_name && nonempty_trimmed connector_id

let origin_ambiguous ~argument_link_id ~link_id =
  match argument_link_id with
  | Some id when trim id <> "" -> Some id <> link_id
  | _ -> false

let origin_link_scheme_ok scheme = scheme <> "plugin" && scheme <> "skill"

let origin_link_remembered ~has_link_id ~result_is_error ~block_type
    ~scheme =
  has_link_id && not result_is_error && block_type = "resource_link"
  && origin_link_scheme_ok scheme

(* find_widget takes the newest match; find_link the first exact
   call+uri match; annotate_links strips any provider-supplied
   origin_call_id and re-adds it only for a known link. *)
let find_widget origins call_id =
  List.find_opt (fun o -> o.call_id = call_id) (List.rev origins)

let find_link origins call_id uri =
  List.find_opt (fun o -> o.call_id = call_id && o.uri = uri) origins

let widget_not_found_error =
  "originating MCP tool call was not found or did not complete \
   successfully"

let link_not_found_error =
  "resource link expired or does not match the originating call"

(* read_for_origin guard order and wording: uri match,
   unambiguous account, originating tool available, connector
   match, link allowed, app policy enabled; then threadId meta
   plus either the exact resource target (with link) or the
   legacy selected-connector turn metadata (without). *)
let read_for_origin_guard ~uri_matches ~ambiguous ~tool_available
    ~connector_matches ~link_allowed ~policy_enabled =
  if not uri_matches then
    Error "originating MCP tool call does not match the requested resource"
  else if ambiguous then
    Error "originating MCP tool call has ambiguous account selection"
  else if not tool_available then
    Error "originating MCP tool is unavailable"
  else if not connector_matches then
    Error "originating MCP tool connector does not match its app context"
  else if not link_allowed then
    Error "originating MCP tool link does not match its app context"
  else if not policy_enabled then
    Error "originating MCP tool is disabled by app configuration"
  else Ok ()

let read_for_origin_routing ~link_id =
  match link_id with
  | Some _ -> `Exact_target
  | None -> `Legacy_selected_connector

(* ---------- trusted_access.rs ---------- *)

let entitlement_context_key = "openai/entitlementContext"
let requested_entitlements_key = "openai/requestedEntitlements"
let cyber_entitlement = "cyber_trusted_access"
let max_verified_access_response_bytes = 1024 * 1024
let trusted_access_timeout_ms = 2500

(* Advisory entitlement metadata is attached only when the tool
   requests cyber_trusted_access among all-string entitlements,
   belongs to an installed/task-selected plugin, is called with
   no/empty-object arguments, on the default environment over
   stdio, is read-only, and a trusted context exists. *)
let trusted_access_gate ~requested ~plugin_id ~arguments_empty
    ~default_environment ~origin_stdio ~read_only ~has_context =
  (match requested with
   | Some items ->
       List.for_all (fun i -> i <> None) items
       && List.exists (fun i -> i = Some cyber_entitlement) items
   | None -> false)
  && plugin_id <> None && arguments_empty && default_environment
  && origin_stdio && read_only && has_context

(* The context exists only for ChatGPT / ChatGPT-auth-tokens
   auth with a manager; runtime auth is bound only for OpenAI
   destinations (not Other). *)
let trusted_context_available ~auth_mode ~has_manager =
  (auth_mode = "chatgpt" || auth_mode = "chatgptAuthTokens")
  && has_manager

let trusted_runtime_auth_bound ~destination =
  destination <> "other"

let trusted_unknown_status =
  J.Object
    [
      ("schemaVersion", J.Number "1");
      ("status", J.String "unknown");
      ("grants", J.Array []);
      ("stale", J.Bool false);
    ]

(* add_context: a non-object meta is returned untouched;
   otherwise caller entitlement metadata is replaced by the
   fresh verified result, unknown on timeout/failure, wrapped
   as schemaVersion 1 + entitlements.cyber_trusted_access. *)
let trusted_add_context_decision ~meta_is_object ~meta_present =
  if meta_present && not meta_is_object then `Return_untouched
  else `Replace_entitlement

let trusted_status_or_unknown = function
  | Some status -> status
  | None -> trusted_unknown_status

let trusted_entitlement_wrap status =
  J.Object
    [
      ("schemaVersion", J.Number "1");
      ( "entitlements",
        J.Object [ (cyber_entitlement, status) ] );
    ]

(* fetch_status identity: both the captured and current auth
   must be ChatGPT modes with the same non-blank account, user,
   workspace and FedRAMP flags, checked before sending and
   again (cached) after the response; no credentials are sent
   for API-key or mismatched identity. *)
let trusted_identity_ok ~captured_mode ~current_mode ~captured_account
    ~current_account ~same_user ~same_workspace ~same_fedramp =
  (captured_mode = "chatgpt" || captured_mode = "chatgptAuthTokens")
  && (current_mode = "chatgpt" || current_mode = "chatgptAuthTokens")
  && nonempty_trimmed captured_account
  && captured_account = current_account && same_user && same_workspace
  && same_fedramp

let trusted_access_url base =
  trim_end_matches '/' base ^ "/accounts/verified_access"

(* Response mapping: HTTP 200 only, body at most 1MiB, exactly
   one cyber program, and state/grants must agree (active with
   grants = granted, inactive without = not_granted,
   unavailable without = unknown; any other pairing, duplicate
   program or malformed body is unknown).  Grant sources map
   individual->user, organization->current_account; levels keep
   their snake_case wire spelling. *)
let trusted_response_status ~http_status ~body_bytes ~cyber_programs
    ~state ~grant_count =
  if http_status <> 200 then None
  else if body_bytes > max_verified_access_response_bytes then None
  else if cyber_programs <> 1 then None
  else
    match (state, grant_count) with
    | "active", n when n > 0 -> Some "granted"
    | "inactive", 0 -> Some "not_granted"
    | "unavailable", 0 -> Some "unknown"
    | _ -> None

let trusted_grant_source = function
  | "individual" -> Some "user"
  | "organization" -> Some "current_account"
  | _ -> None

let trusted_level_wire = function
  | "Tac1" -> Some "tac1"
  | "Tac2" -> Some "tac2"
  | "Tac3" -> Some "tac3"
  | "Government" -> Some "government"
  | _ -> None

(* ---------- connection_manager/resources.rs ---------- *)

(* list_all_*: only included servers with a ready client are
   queried (paginated, per-server tool timeout); failures and
   task panics warn and omit that server, never fail the whole
   listing.  Templates additionally skip host-owned Apps, which
   always returns an empty list. *)
let resource_list_outcome ~included ~client_ready ~result =
  if not included then `Skipped
  else if not client_ready then `Skipped
  else
    match result with
    | `Ok -> `Included
    | `Error | `Panic -> `Warn_and_omit

let skips_resource_templates ~server_known ~host_owned_apps =
  server_known && host_owned_apps

let resources_list_context server =
  Printf.sprintf "resources/list failed for `%s`" server

let resource_templates_context server =
  Printf.sprintf "resources/templates/list failed for `%s`" server

let resource_read_context server uri =
  Printf.sprintf "resources/read failed for `%s` (%s)" server uri

let unknown_mcp_server_error name =
  Printf.sprintf "unknown MCP server '%s'" name

(* client(): unknown server, then startup failure is logged and
   wrapped as "failed to get client"; the view tool timeout
   rides along. *)
let resource_client_decision ~server_known ~client_ready =
  if not server_known then `Unknown_server
  else if not client_ready then `Failed_to_get_client
  else `Ready

(* early_apps_discovery: only with early discovery enabled, an
   initialized Apps attempt, and startup not yet complete. *)
let early_apps_discovery ~enabled ~has_apps ~initialized
    ~startup_complete =
  enabled && has_apps && initialized && not startup_complete

(* with_early_apps_client guards: registration present, same
   connection, startup not cancelled/failed, and the cache key
   plus auth scope unchanged after the page; otherwise the page
   is discarded with the verbatim reason. *)
let early_apps_guard ~registration_present ~same_connection ~cancelled
    ~startup_failed ~key_unchanged ~auth_unchanged =
  if not registration_present then Error "Apps registration was removed"
  else if not same_connection then Error "Apps connection was replaced"
  else if cancelled then Error "Apps startup cancelled"
  else if startup_failed then Error "startup failed"
  else if not (key_unchanged && auth_unchanged) then
    Error "Apps connection changed during catalog discovery"
  else Ok ()

let early_apps_client_error ~discovery_enabled ~timed_out =
  if not discovery_enabled then Some "Apps discovery is disabled"
  else if timed_out then
    Some "timed out waiting for the initialized Apps client"
  else None

(* ---------- codex_apps/file_params.rs ---------- *)

let meta_openai_file_params = "openai/fileParams"

let file_path_guidance =
  "This parameter expects an absolute local file path. If you \
   want to upload a file, provide the absolute path to that file \
   here."

(* Declared names: the meta array's non-empty strings, in order,
   duplicates kept; anything else declares nothing. *)
let declared_file_params meta =
  match meta with
  | None -> []
  | Some fields -> (
      match J.find meta_openai_file_params (J.Object fields) with
      | Some (J.Array items) ->
          List.filter_map
            (function J.String s when s <> "" -> Some s | _ -> None)
            items
      | _ -> [])

(* Local $ref resolution: "#/..." JSON pointer with ~1/~0
   unescaping, through objects and array indices; non-local or
   dangling refs resolve to nothing. *)
let resolve_local_ref root ref_ =
  if not (starts_with "#/" ref_) then None
  else
    let pointer = String.sub ref_ 2 (String.length ref_ - 2) in
    let unescape s =
      let buf = Buffer.create (String.length s) in
      let rec go i =
        if i < String.length s then
          if s.[i] = '~' && i + 1 < String.length s && s.[i + 1] = '1'
          then (
            Buffer.add_char buf '/';
            go (i + 2))
          else if
            s.[i] = '~' && i + 1 < String.length s && s.[i + 1] = '0'
          then (
            Buffer.add_char buf '~';
            go (i + 2))
          else (
            Buffer.add_char buf s.[i];
            go (i + 1))
      in
      go 0;
      Buffer.contents buf
    in
    let segments =
      List.map unescape (String.split_on_char '/' pointer)
    in
    List.fold_left
      (fun acc segment ->
        match acc with
        | None -> None
        | Some (J.Object fields) ->
            List.find_map
              (fun (k, v) -> if k = segment then Some v else None)
              fields
        | Some (J.Array items) -> (
            match int_of_string_opt segment with
            | Some i -> List.nth_opt items i
            | None -> None)
        | Some _ -> None)
      (Some (J.Object root))
      segments

(* Schema info walk: $refs (each once), anyOf/oneOf/allOf
   variants and array items are traversed; an object schema
   accepts mime_type/file_name when additionalProperties is not
   false/object, or the property is declared.  Array schemas do
   not themselves count as object schemas. *)
let file_schema_info root schema =
  let accepts_mime = ref false and accepts_name = ref false in
  let visited = ref [] in
  let rec walk = function
    | J.Object fields as node ->
        (match J.find "$ref" node with
         | Some (J.String r) when not (List.mem r !visited) ->
             visited := r :: !visited;
             (match resolve_local_ref root r with
              | Some target -> walk target
              | None -> ())
         | _ -> ());
        List.iter
          (fun keyword ->
            match J.find keyword node with
            | Some (J.Array variants) -> List.iter walk variants
            | _ -> ())
          [ "anyOf"; "oneOf"; "allOf" ];
        let is_array =
          J.find "type" node = Some (J.String "array")
          || J.find "items" node <> None
        in
        if is_array then
          match J.find "items" node with
          | Some items -> walk items
          | None -> ()
        else
          let properties = J.find "properties" node in
          let is_object =
            J.find "type" node = Some (J.String "object")
            || properties <> None
            || J.find "additionalProperties" node <> None
          in
          if is_object then
            let accepts_additional =
              match J.find "additionalProperties" node with
              | Some (J.Bool false) | Some (J.Object _) -> false
              | _ -> true
            in
            let has key =
              match properties with
              | Some (J.Object props) ->
                  List.exists (fun (k, _) -> k = key) props
              | _ -> false
            in
            ignore fields;
            if accepts_additional || has "mime_type" then
              accepts_mime := true;
            if accepts_additional || has "file_name" then
              accepts_name := true
    | _ -> ()
  in
  walk schema;
  (!accepts_mime, !accepts_name)

(* Optional fields per declared param, mime_type before
   file_name; a param absent from properties supports neither.
   Preparation derives these from the raw schema first, then
   masks; with no declared params the tool is unchanged. *)
let supported_file_optional_fields root properties file_params =
  List.map
    (fun name ->
      let fields =
        match properties with
        | Some props -> (
            match
              List.find_map
                (fun (k, v) -> if k = name then Some v else None)
                props
            with
            | Some schema ->
                let mime, file_name = file_schema_info root schema in
                (if mime then [ "mime_type" ] else [])
                @ if file_name then [ "file_name" ] else []
            | None -> [])
        | None -> []
      in
      (name, fields))
    file_params

(* Masking a property: keep/extend the description with the
   guidance exactly once, drop every other keyword, and present
   a string (or array of strings when the raw schema was an
   array/items schema).  Non-object schemas are left alone. *)
let rewrite_file_property schema =
  match schema with
  | J.Object _ ->
      let description =
        match J.find "description" schema with
        | Some (J.String s) -> s
        | _ -> ""
      in
      let description =
        if description = "" then file_path_guidance
        else if contains_sub file_path_guidance description then
          description
        else description ^ " " ^ file_path_guidance
      in
      let is_array =
        J.find "type" schema = Some (J.String "array")
        || J.find "items" schema <> None
      in
      if is_array then
        J.Object
          [
            ("description", J.String description);
            ("type", J.String "array");
            ("items", J.Object [ ("type", J.String "string") ]);
          ]
      else
        J.Object
          [
            ("description", J.String description);
            ("type", J.String "string");
          ]
  | other -> other

(* ---------- auth.rs (request auth) ---------- *)

(* Provider identity is pointer identity; Debug shows only the
   type name, never credentials.  Binding captures the owner
   lookup, preserving a failure so startup reports it without
   fallback auth. *)
let request_auth_debug = "McpRequestAuthProvider"
let request_auth_session_debug_fields = [ "provider" ]

let request_auth_session_equal ~same_provider ~owner_a ~owner_b =
  same_provider && owner_a = owner_b

(* needs_owner_refresh: availability or owner changed since the
   captured lookup; repeated failures stay unavailable. *)
let needs_owner_refresh ~captured ~current = captured <> current

(* add_auth_headers: a captured failure replays; headers are
   added only for the same owner snapshot, else the verbatim
   Build error and nothing is sent on the session. *)
let request_auth_headers_decision ~captured_owner ~request_owner =
  match captured_owner with
  | Error e -> Error e
  | Ok owner ->
      if request_owner = owner then Ok ()
      else Error "MCP request auth owner changed"

(* Runtime auth: destination validated, slot must be
   initialized, client auth built once, each request selects
   fresh auth but must keep the connection's bound network
   policy factory, else the verbatim Build error.  Credentials
   providers resolve to themselves with the context unchanged. *)
let runtime_auth_resolve_decision ~kind ~slot_initialized =
  match kind with
  | `Credentials -> Ok `Self
  | `Runtime ->
      if slot_initialized then Ok `Runtime_resolver
      else Error "runtime authentication is not initialized"

let runtime_auth_policy_decision ~factory_unchanged =
  if factory_unchanged then Ok ()
  else
    Error
      "runtime authentication changed the MCP connection's \
       network policy"

(* ---------- sandbox_metadata.rs ---------- *)

let sandbox_state_capability = "codex/sandbox-state"
let sandbox_state_meta_capability = "codex/sandbox-state-meta"
let sandbox_launcher_meta_key = "codex/sandbox-launcher"

(* SandboxState wire fields (camelCase); the two booleans
   default false.  The policy object is opaque: unknown fields
   are preserved, never reconstructed. *)
let sandbox_state_fields =
  [
    "permissionProfile";
    "codexLinuxSandboxExe";
    "sandboxCwd";
    "useLegacyLandlock";
    "useMxc";
  ]

let sandbox_state_defaults = [ ("useLegacyLandlock", false); ("useMxc", false) ]

(* A launcher is offered only for a local-environment stdio
   server in the default environment whose self-exe is an
   absolute UTF-8 path verified to support sandbox state;
   absence never authorizes PATH search or unsandboxed fallback. *)
let sandbox_executable_gate ~default_environment ~local_environment
    ~transport ~exe_absolute_utf8 ~supports_state =
  default_environment && local_environment && transport = "stdio"
  && exe_absolute_utf8 && supports_state

(* augment_metadata: identical state under both capability keys;
   any stale launcher key is removed first and reinserted only
   with a verified executable; non-object meta is left alone. *)
let rec augment_sandbox_metadata meta state executable =
  match meta with
  | Some (J.Object fields) ->
      let fields =
        List.filter
          (fun (k, _) ->
            k <> sandbox_state_capability
            && k <> sandbox_state_meta_capability
            && k <> sandbox_launcher_meta_key)
          fields
      in
      let fields =
        fields
        @ [
            (sandbox_state_capability, state);
            (sandbox_state_meta_capability, state);
          ]
      in
      let fields =
        match executable with
        | Some path ->
            fields
            @ [
                ( sandbox_launcher_meta_key,
                  J.Object [ ("codexExecutable", J.String path) ] );
              ]
        | None -> fields
      in
      Some (J.Object fields)
  | Some other -> Some other
  | None ->
      augment_sandbox_metadata (Some (J.Object [])) state executable

(* ---------- parent_socket.rs ---------- *)

let parent_pid_env = "CODEX_MCP_PARENT_PID"
let parent_binding_env = "CODEX_MCP_PARENT_BINDING"
let parent_binding_id_env = "CODEX_MCP_PARENT_BINDING_ID"

(* Bindings are honored only from the immediate launcher parent
   with parseable JSON; anything else is no bindings. *)
let parent_bindings_gate ~pid_is_launcher ~json_parses =
  pid_is_launcher && json_parses

(* One binding object or an array; entries that fail to decode
   (plugin_id/server_name/id plus flattened socket) are dropped. *)
let parent_binding_entries = function
  | J.Array entries -> entries
  | single -> [ single ]

type parent_binding = {
  plugin_id : string;
  server_name : string;
  binding_id : string;
}

(* for_registration: plugin source, stdio transport with env,
   local environment, and exactly one binding matching plugin,
   server name and the declaration's binding id; zero or
   duplicate matches yield none. *)
let parent_binding_match bindings ~source_is_plugin ~transport_stdio
    ~has_env ~local_environment ~plugin_id ~server_name ~binding_id =
  if
    not
      (source_is_plugin && transport_stdio && has_env
     && local_environment)
  then None
  else
    match binding_id with
    | None -> None
    | Some id -> (
        let matches =
          List.filter
            (fun b ->
              b.plugin_id = plugin_id && b.server_name = server_name
              && b.binding_id = id)
            bindings
        in
        match matches with [ only ] -> Some only | _ -> None)

(* ---------- mcp_event_stream.rs ---------- *)

let max_event_streams_per_connection = 64
let max_event_stream_reconnect_attempts = 3
let event_stream_reconnect_delay_secs = 1
let event_stream_startup_timeout_secs = 90
let hosted_apps_server_name = codex_apps_server_name
let event_active_method = "notifications/events/active"
let event_terminated_method = "notifications/events/terminated"

type stream_error = Invalid_request of string | Internal of string
  | Overloaded of string

(* start guard order: hosted-apps server only, thread id parse,
   finished tasks pruned, duplicate subscription, then the
   64-per-connection overload cap. *)
let event_stream_start_guard ~server ~thread_id_error ~subscription_id
    ~duplicate ~active =
  if server <> hosted_apps_server_name then
    Error
      (Invalid_request
         "MCP event subscriptions are only supported for hosted apps")
  else if thread_id_error <> None then
    Error
      (Invalid_request
         (Printf.sprintf "invalid thread id: %s"
            (match thread_id_error with Some e -> e | None -> "")))
  else if duplicate then
    Error
      (Invalid_request
         (Printf.sprintf "MCP event subscription '%s' already exists"
            subscription_id))
  else if active >= max_event_streams_per_connection then
    Error
      (Overloaded
         (Printf.sprintf
            "MCP event subscription limit of %d reached"
            max_event_streams_per_connection))
  else Ok ()

let event_stream_duplicate_error subscription_id =
  Printf.sprintf "MCP event subscription '%s' already exists"
    subscription_id

(* Startup inside the task: an auth change during startup, an
   unsubscribed connection, and a start failure are distinct
   verbatim errors. *)
let event_stream_open_decision ~auth_changed ~subscribed ~thread_id
    ~start_error ~server =
  if auth_changed then
    Error
      (Internal
         "MCP event subscription authentication changed during \
          startup")
  else if not subscribed then
    Error
      (Invalid_request
         (Printf.sprintf "connection is not subscribed to thread '%s'"
            thread_id))
  else
    match start_error with
    | Some error ->
        Error
          (Internal
             (Printf.sprintf
                "failed to start MCP event stream for '%s': %s" server
                error))
    | None -> Ok ()

let event_stream_unsubscribed_error thread_id =
  Printf.sprintf "connection is not subscribed to thread '%s'" thread_id

(* wait_for_activation: the ready result, an ended stream, or
   the 90s timeout (which also stops the subscription). *)
let event_stream_activation ~ready ~timed_out =
  if timed_out then
    ( `Stop_subscription,
      Error (Internal "MCP event stream startup timed out") )
  else
    match ready with
    | Some (Ok ()) -> (`Keep, Ok ())
    | Some (Error e) -> (`Keep, Error e)
    | None ->
        ( `Keep,
          Error
            (Internal "MCP event stream ended before becoming active")
        )

(* forward_events: auth change or thread termination breaks;
   a clean end after activation reconnects up to 3 times with
   1s/2s/4s backoff inside one 90s deadline, resetting attempts
   on any non-active notification; active completes readiness,
   terminated returns without a synthetic event, and a break
   before readiness errors readiness while a break after sends
   the synthetic terminated notification.  Missing params
   become an empty object. *)
let event_stream_reconnect_delay attempts =
  event_stream_reconnect_delay_secs * (1 lsl (attempts - 1))

let event_stream_reconnect_decision ~ready_pending ~attempts =
  (not ready_pending)
  && attempts < max_event_stream_reconnect_attempts

let event_stream_notification_decision ~method_ ~ready_pending =
  if method_ = event_active_method then
    if ready_pending then `Complete_ready else `Forward
  else if method_ = event_terminated_method then `Forward_and_return
  else `Forward_and_reset_reconnect

let event_stream_break_outcome ~ready_pending =
  if ready_pending then `Error_ready_ended
  else `Send_synthetic_terminated

(* Auth-change watcher: a principal (account,user) change fires
   immediately; a closed watch or an anonymous principal fires;
   a revision jump of more than one fires, single steps are
   tracked. *)
let event_stream_auth_changed ~principal_changed ~watch_closed
    ~anonymous_principal ~revision_delta =
  principal_changed || watch_closed || anonymous_principal
  || revision_delta > 1
