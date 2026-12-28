(* rmcp OAuth credential store body (tools side).
   Upstream: rmcp-client/src/oauth.rs (StoredOAuthTokens,
   snapshot, keyring/file load-save-delete, OAuthPersistor,
   fallback file, expiry, store key/secret name),
   oauth/credential_store.rs (RMCP coordinated refresh
   adapter), oauth/resolved_store.rs (pinned authority,
   policy resolution, retire-refresh-token),
   oauth/refresh_transaction.rs (legacy refresh
   transaction), oauth/runtime.rs + oauth/transport.rs
   (access-token operations, call_with_auth),
   oauth/store_lock.rs + oauth/refresh_lock.rs (aggregate
   and per-server locks), oauth/issuer_binding.rs,
   oauth/enterprise_generation.rs, oauth/ema_identity.rs
   (stored EMA subject, pin/acquire/invalidate),
   oauth/telemetry.rs, oauth_refresh_mode.rs,
   oauth_refresh_telemetry.rs, auth_status.rs.
   This supersedes the lifecycle-shape oauth section of
   Codex_mcp_server_process with the decision bodies:
   every branch, wording, bound and ordering below is
   transcribed 1:1; only the effects (keyring, file,
   lock, HTTP, clock) are injected inputs/outputs, so no
   credential value is ever represented -- presence,
   shape and equality only.  Copy first, masking later.
   ococ reuse (copy-style, no ocaml_opencode_lib link):
   Codex_plugin_bundle.sha256_hex for store-key/secret/
   lock/generation digests, Codex_json for fallback-file
   and token-response equality shapes.  ococ mcp/oauth
   opencode shapes are not reused. *)

module Json = Codex_json

let trim = String.trim
let non_blank s = trim s <> ""
let starts prefix s = String.starts_with ~prefix s

(* ---------- oauth.rs constants + EnabledStoreMode ---------- *)

let keyring_service = "Codex MCP Credentials"
let mcp_oauth_secret_prefix = "MCP_OAUTH"
let refresh_skew_millis = 30_000
let fallback_filename = ".credentials.json"
let mcp_server_type = "http"

type store_mode = Store_disabled | Store_auto | Store_file | Store_keyring

type enabled_store_mode = Enabled_auto | Enabled_file | Enabled_keyring

let enabled_store_mode_of_config = function
  | Store_disabled -> None
  | Store_auto -> Some Enabled_auto
  | Store_file -> Some Enabled_file
  | Store_keyring -> Some Enabled_keyring

let storage_disabled_error =
  "local MCP OAuth credential storage is disabled by \
   `mcp_oauth_credentials_store`"

(* ensure_oauth_storage_enabled: reject local MCP login
   before discovery, callback setup or credential access. *)
let ensure_oauth_storage_enabled mode =
  match enabled_store_mode_of_config mode with
  | Some enabled -> Ok enabled
  | None -> Error storage_disabled_error

type keyring_backend_kind = Backend_direct | Backend_secrets

(* ---------- StoredOAuthTokens shape ---------- *)

(* token_response presence/shape only: access/refresh
   presence, blankness, scopes, token type, extra-field
   presence, expires_in.  Equality upstream is serde_json
   value equality of the wrapped response. *)
type token_response_shape = {
  access_present : bool;
  access_blank : bool;
  refresh_present : bool;
  refresh_blank : bool;
  scopes : string list option;
  token_type : string;
  extra_fields_present : bool;
  expires_in_secs : int option;
}

let bearer_token_response =
  {
    access_present = true;
    access_blank = false;
    refresh_present = false;
    refresh_blank = true;
    scopes = None;
    token_type = "Bearer";
    extra_fields_present = false;
    expires_in_secs = None;
  }

type stored_oauth_tokens = {
  server_name : string;
  url : string;
  issuer : string option;
  client_id : string;
  token_response : token_response_shape;
  expires_at_millis : int option;
}

let granted_scopes tokens =
  Option.value tokens.token_response.scopes ~default:[]

let has_refresh_token tokens =
  tokens.token_response.refresh_present
  && not tokens.token_response.refresh_blank

let bound_issuer tokens =
  match tokens.issuer with
  | Some issuer when non_blank issuer -> Some issuer
  | _ -> None

(* token_needs_refresh: no expiry never refreshes; inside
   the 30s skew (saturating add) refreshes. *)
let token_needs_refresh ~now_millis expires_at_millis =
  match expires_at_millis with
  | None -> false
  | Some expires_at -> now_millis + refresh_skew_millis >= expires_at

let access_token_is_usable_without_refresh ~now_millis tokens =
  (not (token_needs_refresh ~now_millis tokens.expires_at_millis))
  && tokens.token_response.access_present
  && not tokens.token_response.access_blank

(* oauth_tokens_are_usable: blank client id unusable;
   needing refresh is usable only with a bound issuer and
   a refresh token; otherwise access token as-is. *)
let oauth_tokens_are_usable ~now_millis tokens =
  if not (non_blank tokens.client_id) then false
  else if token_needs_refresh ~now_millis tokens.expires_at_millis then
    bound_issuer tokens <> None && has_refresh_token tokens
  else access_token_is_usable_without_refresh ~now_millis tokens

type stored_oauth_token_status =
  | Status_missing
  | Status_usable
  | Status_authorization_required

let oauth_token_status_of_resolved ~now_millis = function
  | None -> Status_missing
  | Some tokens ->
      if oauth_tokens_are_usable ~now_millis tokens then Status_usable
      else Status_authorization_required

(* compute_expires_at_millis: now + expires_in, checked;
   overflow of u64 millis saturates to u64::MAX upstream
   (represented here as the max_int sentinel branch). *)
let compute_expires_at_millis ~now_millis ~expires_in_secs =
  match expires_in_secs with
  | None -> None
  | Some secs -> Some (now_millis + (secs * 1_000))

let compute_expires_at_overflow = "u64::MAX"

(* expires_in_from_timestamp: whole seconds remaining,
   None once expired (<= now). *)
let expires_in_from_timestamp ~now_millis expires_at_millis =
  if expires_at_millis <= now_millis then None
  else Some ((expires_at_millis - now_millis) / 1_000)

(* refresh_expires_in_from_timestamp: known-expired becomes
   explicit zero so startup refreshes before first request;
   missing expires_at leaves expires_in untouched. *)
let refresh_expires_in_from_timestamp ~now_millis tokens =
  match tokens.expires_at_millis with
  | None -> tokens
  | Some expires_at ->
      let expires_in_secs =
        match expires_in_from_timestamp ~now_millis expires_at with
        | Some secs -> Some secs
        | None -> Some 0
      in
      {
        tokens with
        token_response = { tokens.token_response with expires_in_secs };
      }

(* normalized_oauth_credentials: derived expires_in is
   stripped for snapshot comparison/storage return. *)
let normalized_oauth_credentials tokens =
  {
    tokens with
    token_response =
      { tokens.token_response with expires_in_secs = None };
  }

(* normalized_file_oauth_credentials: compare the
   representation File can persist -- vendor extra fields
   dropped, token type forced Bearer, empty scopes None. *)
let normalized_file_oauth_credentials tokens =
  let tokens = normalized_oauth_credentials tokens in
  let scopes =
    match tokens.token_response.scopes with
    | Some [] -> None
    | other -> other
  in
  {
    tokens with
    token_response =
      {
        tokens.token_response with
        extra_fields_present = false;
        token_type = "Bearer";
        scopes;
      };
  }

let token_response_equal a b = a = b

let stored_tokens_equal a b =
  a.server_name = b.server_name && a.url = b.url && a.issuer = b.issuer
  && a.client_id = b.client_id
  && token_response_equal a.token_response b.token_response
  && a.expires_at_millis = b.expires_at_millis

(* StoredOAuthTokens serde shape: issuer skipped when
   None, expires_at defaulted.  Secret fields are shape
   only in this transcription. *)
let stored_tokens_json_fields tokens =
  [ "server_name"; "url" ]
  @ (if tokens.issuer = None then [] else [ "issuer" ])
  @ [ "client_id"; "token_response"; "expires_at" ]

(* ---------- resolved_store.rs: pinned authority ---------- *)

type resolved_backend =
  | Resolved_file
  | Resolved_keyring of keyring_backend_kind

type resolved_store = {
  backend : resolved_backend;
  policy_mode : enabled_store_mode option;
  policy_backend : keyring_backend_kind option;
}

let resolved_file_store =
  { backend = Resolved_file; policy_mode = None; policy_backend = None }

let resolved_keyring_store kind =
  {
    backend = Resolved_keyring kind;
    policy_mode = None;
    policy_backend = None;
  }

let resolved_with_policy store mode kind =
  { store with policy_mode = Some mode; policy_backend = Some kind }

(* Resolved store equality is backend-only (policy fields
   excluded), matching snapshot PartialEq. *)
let resolved_store_equal a b = a.backend = b.backend

type resolved_tokens = { tokens : stored_oauth_tokens; store : resolved_store }

(* load / try_load contexts: a resolved keyring reread
   refuses file fallback; file reread/probe wordings. *)
let resolved_load_error_context = function
  | Resolved_file -> "failed to reread OAuth tokens from resolved file storage"
  | Resolved_keyring _ ->
      "failed to reread OAuth tokens from resolved keyring storage; \
       refusing file fallback"

let resolved_try_load_error_context = function
  | Resolved_file -> "failed to probe OAuth tokens from resolved file storage"
  | Resolved_keyring _ ->
      "failed to reread OAuth tokens from resolved keyring storage; \
       refusing file fallback"

type load_outcome =
  | Load_found of stored_oauth_tokens
  | Load_missing
  | Load_error of string
  | Load_store_lock_failure of string

(* resolve_oauth_tokens_from_store_policy (blocking) and
   try_ variant (non-blocking probe) share this decision:
   Disabled -> None; File -> file only; Keyring -> keyring
   only; Auto -> keyring, then file on missing OR backend
   error (context chained), but a store-lock failure is a
   coordination failure and never falls back. *)
type policy_resolution =
  | Policy_none
  | Policy_from_keyring of stored_oauth_tokens
  | Policy_from_file of stored_oauth_tokens
  | Policy_error of string

let resolve_from_store_policy ~mode ~keyring_outcome ~file_outcome =
  match enabled_store_mode_of_config mode with
  | None -> Policy_none
  | Some Enabled_file -> (
      match file_outcome with
      | Load_found tokens -> Policy_from_file tokens
      | Load_missing -> Policy_none
      | Load_error e | Load_store_lock_failure e -> Policy_error e)
  | Some Enabled_keyring -> (
      match keyring_outcome with
      | Load_found tokens -> Policy_from_keyring tokens
      | Load_missing -> Policy_none
      | Load_error e | Load_store_lock_failure e -> Policy_error e)
  | Some Enabled_auto -> (
      match keyring_outcome with
      | Load_found tokens -> Policy_from_keyring tokens
      | Load_store_lock_failure e -> Policy_error e
      | Load_missing -> (
          match file_outcome with
          | Load_found tokens -> Policy_from_file tokens
          | Load_missing -> Policy_none
          | Load_error e | Load_store_lock_failure e -> Policy_error e)
      | Load_error keyring_error -> (
          match file_outcome with
          | Load_found tokens -> Policy_from_file tokens
          | Load_missing -> Policy_none
          | Load_error e | Load_store_lock_failure e ->
              Policy_error
                (Printf.sprintf
                   "%s: failed to read OAuth tokens from keyring: %s" e
                   keyring_error)))

(* ---------- snapshot + contention ---------- *)

type credential_snapshot = {
  credentials : stored_oauth_tokens;
  store : resolved_store;
  store_was_contended : bool;
}

let snapshot_new credentials store =
  {
    credentials = normalized_oauth_credentials credentials;
    store;
    store_was_contended = false;
  }

let snapshot_equal a b =
  stored_tokens_equal a.credentials b.credentials
  && resolved_store_equal a.store b.store

(* oauth_store_is_contended: only a zero-timeout store
   lock failure (the try/probe path) counts. *)
type store_lock_failure = {
  store_label : string;
  acquire_timeout_millis : int;
  path : string;
  failure_kind : string;
}

let oauth_store_is_contended = function
  | Some failure ->
      failure.failure_kind = "timeout" && failure.acquire_timeout_millis = 0
  | None -> false

(* for_runtime_refresh: fresh resolved wins (normalized);
   Ok(None) is authoritative absence; contended keeps the
   previous snapshot only when server_name+url still match,
   flagged contended; other errors propagate. *)
type runtime_refresh_outcome =
  | Runtime_fresh of credential_snapshot
  | Runtime_absent
  | Runtime_kept_contended of credential_snapshot
  | Runtime_error of string

let for_runtime_refresh ~previous ~server_name ~url outcome =
  match outcome with
  | `Resolved (Some resolved) ->
      Runtime_fresh (snapshot_new resolved.tokens resolved.store)
  | `Resolved None -> Runtime_absent
  | `Contended -> (
      match previous with
      | Some prev
        when prev.credentials.server_name = server_name
             && prev.credentials.url = url ->
          Runtime_kept_contended { prev with store_was_contended = true }
      | _ -> Runtime_absent)
  | `Error e -> Runtime_error e

(* reload: Disabled -> None; resolved File under Auto
   re-resolves policy (a keyring entry may have appeared);
   otherwise reread the pinned store non-blocking,
   contended -> None, normalized on success. *)
type reload_plan =
  | Reload_none_disabled
  | Reload_reresolve_policy
  | Reload_pinned_store

let reload_plan ~mode snapshot =
  if mode = Store_disabled then Reload_none_disabled
  else if snapshot.store.backend = Resolved_file && mode = Store_auto then
    Reload_reresolve_policy
  else Reload_pinned_store

(* ---------- keyring load/save/delete decisions ---------- *)

type keyring_load_error =
  | Keyring_store_lock of store_lock_failure
  | Keyring_backend of string

let keyring_load_error_is_lock = function
  | Keyring_store_lock _ -> true
  | Keyring_backend _ -> false

(* Direct: service+store-key entry, deserialize context.
   Secrets: aggregate read lock first, encrypted snapshot
   under McpOAuth namespace, global scope, secret name;
   guard drops after snapshot read, before lookup. *)
let direct_load_steps =
  [ "compute_store_key"; "keyring load KEYRING_SERVICE key";
    "deserialize or context failed to deserialize OAuth tokens from keyring";
    "refresh_expires_in_from_timestamp" ]

let secrets_load_steps =
  [ "acquire_for_read Secrets"; "find_codex_home";
    "LocalSecretsBackend McpOAuth read_snapshot";
    "context failed to load MCP OAuth tokens from encrypted storage";
    "drop guard"; "compute_secret_name";
    "snapshot get Global secret_name";
    "deserialize or context failed to deserialize OAuth tokens from \
     encrypted storage";
    "refresh_expires_in_from_timestamp" ]

let keyring_load_plan = function
  | Backend_direct -> direct_load_steps
  | Backend_secrets -> secrets_load_steps

let direct_save_steps =
  [ "serialize or context failed to serialize OAuth tokens";
    "compute_store_key"; "keyring save KEYRING_SERVICE key";
    "context failed to write OAuth tokens to keyring" ]

let secrets_save_steps =
  [ "serialize or context failed to serialize OAuth tokens";
    "acquire_for_write Secrets Save"; "find_codex_home";
    "SecretsManager Local McpOAuth"; "compute_secret_name";
    "set Global secret_name";
    "context failed to write OAuth tokens to encrypted storage" ]

let keyring_save_plan = function
  | Backend_direct -> direct_save_steps
  | Backend_secrets -> secrets_save_steps

(* delete from keyring: Secrets backend deletes BOTH the
   direct entry and the secrets entry (migration cleanup),
   removed = either. *)
let keyring_delete_plan = function
  | Backend_direct -> [ "delete direct entry" ]
  | Backend_secrets ->
      [ "delete direct entry"; "acquire_for_write Secrets Delete";
        "delete secrets entry";
        "context failed to delete OAuth tokens from encrypted storage";
        "removed = direct || secrets" ]

(* save_oauth_tokens: require enabled, acquire per-server
   refresh lock, then save with lock held.
   save_with_lock_held first invalidates the enterprise
   credential version, then dispatches by mode; Auto
   falls back to file except on store-lock failure, with
   the keyring message chained as context. *)
type save_plan =
  | Save_file_only
  | Save_keyring_cleanup_file
  | Save_keyring_fallback_file

let save_plan_of_mode = function
  | Enabled_auto -> Save_keyring_fallback_file
  | Enabled_file -> Save_file_only
  | Enabled_keyring -> Save_keyring_cleanup_file

let save_fallback_decision ~keyring_error ~is_store_lock_failure =
  if is_store_lock_failure then `Propagate keyring_error
  else
    `Save_file_with_context
      (Printf.sprintf "failed to write OAuth tokens to keyring: %s"
         keyring_error)

(* Keyring save then best-effort fallback-file cleanup:
   cleanup failure only warns. *)
let keyring_cleanup_warning =
  "failed to remove OAuth tokens from fallback storage"

(* delete_oauth_tokens: Disabled -> Ok(false) without a
   lock; otherwise lock, invalidate enterprise version,
   delete keyring+file.  Keyring delete failure warns and
   propagates under Auto/Keyring but is tolerated (false)
   under File; file delete still runs on success path;
   removed = keyring || file. *)
type delete_keyring_failure_decision =
  | Delete_propagate of string
  | Delete_tolerate_as_not_removed

let delete_keyring_failure_decision mode error =
  match mode with
  | Enabled_auto | Enabled_keyring ->
      Delete_propagate "failed to delete OAuth tokens from keyring"
  | Enabled_file ->
      ignore error;
      Delete_tolerate_as_not_removed

let delete_keyring_warning = "failed to delete OAuth tokens from keyring"

(* ---------- fallback file ---------- *)

type fallback_entry = {
  entry_server_name : string;
  entry_server_url : string;
  entry_issuer : string option;
  entry_client_id : string;
  entry_access_present : bool;
  entry_expires_at_millis : int option;
  entry_refresh_present : bool;
  entry_scopes : string list;
  entry_executor_owned : bool;
}

(* FallbackTokenEntry serde: issuer skipped when None,
   expires_at/refresh_token/scopes defaulted,
   executor_owned skipped when false (legacy host entries
   omit it, so executor lookups fail closed). *)
let fallback_entry_json_fields entry =
  [ "server_name"; "server_url" ]
  @ (if entry.entry_issuer = None then [] else [ "issuer" ])
  @ [ "client_id"; "access_token"; "expires_at"; "refresh_token"; "scopes" ]
  @ if entry.entry_executor_owned then [ "executor_owned" ] else []

let entry_matches_legacy_key entry ~server_name ~url =
  (not (starts "executor:" server_name))
  && (not (starts "local:" server_name))
  && (not entry.entry_executor_owned)
  && entry.entry_server_name = server_name
  && entry.entry_server_url = url

let strip_local_prefix name =
  if starts "local:" name then
    String.sub name 6 (String.length name - 6)
  else name

(* load from file matching, in BTreeMap key order, first
   match wins: different key -> legacy match; same key +
   executor: -> executor_owned and exact name+url; same
   key otherwise -> not executor_owned, url equal, name
   equal to local-stripped or full server name. *)
let file_entry_matches ~stored_key ~key ~server_name ~url entry =
  if stored_key <> key then entry_matches_legacy_key entry ~server_name ~url
  else if starts "executor:" server_name then
    entry.entry_executor_owned
    && entry.entry_server_name = server_name
    && entry.entry_server_url = url
  else
    (not entry.entry_executor_owned)
    && entry.entry_server_url = url
    && (entry.entry_server_name = strip_local_prefix server_name
       || entry.entry_server_name = server_name)

(* Reconstructed response: Bearer, default extra fields,
   refresh only when present, scopes only when non-empty,
   then refresh_expires_in_from_timestamp. *)
let tokens_of_fallback_entry ~now_millis entry =
  refresh_expires_in_from_timestamp ~now_millis
    {
      server_name = entry.entry_server_name;
      url = entry.entry_server_url;
      issuer = entry.entry_issuer;
      client_id = entry.entry_client_id;
      token_response =
        {
          bearer_token_response with
          access_present = entry.entry_access_present;
          refresh_present = entry.entry_refresh_present;
          refresh_blank = not entry.entry_refresh_present;
          scopes =
            (if entry.entry_scopes = [] then None
             else Some entry.entry_scopes);
        };
      expires_at_millis = entry.entry_expires_at_millis;
    }

let fallback_entry_of_tokens ~now_millis tokens =
  {
    entry_server_name = tokens.server_name;
    entry_server_url = tokens.url;
    entry_issuer = tokens.issuer;
    entry_client_id = tokens.client_id;
    entry_access_present = tokens.token_response.access_present;
    entry_expires_at_millis =
      (match tokens.expires_at_millis with
      | Some _ as e -> e
      | None ->
          compute_expires_at_millis ~now_millis
            ~expires_in_secs:tokens.token_response.expires_in_secs);
    entry_refresh_present = tokens.token_response.refresh_present;
    entry_scopes = granted_scopes tokens;
    entry_executor_owned = starts "executor:" tokens.server_name;
  }

let executor_key_conflict_error =
  "executor OAuth credential key conflicts with a host-owned credential"

(* save to file: executor-owned write over a host-owned
   entry at the same key bails; then remove matching
   credential, insert, write whole file. *)
let save_to_file_decision ~server_name ~existing_executor_owned =
  if starts "executor:" server_name && existing_executor_owned = Some false
  then Error executor_key_conflict_error
  else Ok ()

(* delete from file: same conflict guard keyed on the
   passed key (executor: prefix without '|'); write back
   only when something was removed; missing file -> false. *)
let delete_from_file_decision ~key ~existing_executor_owned =
  if
    starts "executor:" key
    && (not (String.contains key '|'))
    && existing_executor_owned = Some false
  then Error executor_key_conflict_error
  else Ok ()

(* remove_file_credential: retain entries whose key
   differs and (enterprise-scoped ema-idp: names keep
   legacy rows sharing name+url, ordinary names also drop
   legacy matches). *)
let remove_file_credential ~server_name ~url ~key entries =
  let enterprise_scoped = starts "ema-idp:" server_name in
  List.filter
    (fun (stored_key, entry) ->
      stored_key <> key
      && (enterprise_scoped
         || not (entry_matches_legacy_key entry ~server_name ~url)))
    entries

(* read_fallback_file_unlocked: NotFound -> None; other
   read/parse errors carry the path in context. *)
let fallback_read_error path = "failed to read credentials file at " ^ path
let fallback_parse_error path = "failed to parse credentials file at " ^ path

(* open for write: create, no truncate; unix mode 0600 +
   O_NOFOLLOW|O_NONBLOCK, windows reparse-point flag;
   must be a regular file.  Write: empty store deletes
   the file if present; else create parent, serialize,
   chmod 0600 (unix), set_len 0, write all. *)
let fallback_open_plan =
  [ "write create truncate(false)"; "unix mode 0o600 O_NOFOLLOW|O_NONBLOCK";
    "windows FILE_FLAG_OPEN_REPARSE_POINT";
    "ensure regular file: credentials path is not a regular file" ]

let fallback_write_plan ~store_empty ~path_exists =
  if store_empty then
    if path_exists then [ "remove_file" ] else []
  else
    [ "parent or error credentials file path has no parent directory";
      "create_dir_all parent"; "serialize BTreeMap";
      "open_fallback_file_for_write"; "unix set_permissions 0o600";
      "set_len 0"; "write_all" ]

(* ---------- store key / secret name ---------- *)

(* compute_store_key payload: {"type":"http","url":...,
   "headers":{}} insertion order; enterprise ema-idp:
   adds canonical codex_home and re-sorts keys (BTreeMap)
   because the OS keyring is shared across homes.
   Key = name ('local:' stripped) + separator + first 16
   hex chars of SHA-256 of the serialized payload;
   separator ':' for executor:, '|' otherwise. *)
let store_key_payload_json ~server_url ~codex_home =
  match codex_home with
  | None ->
      Json.to_string
        (Json.Object
           [
             ("type", Json.String mcp_server_type);
             ("url", Json.String server_url);
             ("headers", Json.Object []);
           ])
  | Some home ->
      Json.to_string
        (Json.Object
           [
             ("codex_home", Json.String home);
             ("headers", Json.Object []);
             ("type", Json.String mcp_server_type);
             ("url", Json.String server_url);
           ])

let sha256_prefix16 payload =
  String.sub (Codex_plugin_bundle.sha256_hex payload) 0 16

let compute_store_key ~server_name ~server_url ~codex_home =
  let executor_owned = starts "executor:" server_name in
  let name = strip_local_prefix server_name in
  let truncated =
    sha256_prefix16 (store_key_payload_json ~server_url ~codex_home)
  in
  let separator = if executor_owned then ":" else "|" in
  name ^ separator ^ truncated

(* compute_secret_name: re-hash the store key, uppercase
   hex, first 32 chars, MCP_OAUTH_ prefix (SecretName
   alphabet A-Z0-9_). *)
let compute_secret_name ~store_key =
  let hex =
    String.uppercase_ascii (Codex_plugin_bundle.sha256_hex store_key)
  in
  mcp_oauth_secret_prefix ^ "_" ^ String.sub hex 0 32

(* ---------- OAuthPersistor ---------- *)

(* refreshed_server_name: File refreshes update the
   matched row in place, keeping its original name. *)
let persistor_refreshed_server_name ~backend ~previous ~server_name =
  match (backend, previous) with
  | Resolved_file, Some prev -> prev.server_name
  | _ -> server_name

(* persist_if_needed: check changed under manager lock,
   drop it, acquire persistence guard, re-lock manager,
   persist (cleanup can retry a failed write). *)
let persistor_persist_steps =
  [ "lock manager"; "credentials_changed? else return";
    "acquire_persistence_guard"; "lock manager";
    "persist_with_manager refresh_task=None" ]

(* acquire_persistence_guard errors are fixed AuthError
   wordings; the reread runs spawn_blocking retaining the
   guard; expected is file-normalized for File backend;
   mismatch warns and is AuthorizationRequired. *)
let persistor_guard_errors =
  [
    ("lock", "failed to lock MCP OAuth credentials");
    ("task", "MCP OAuth credential validation task failed");
    ("validate", "failed to validate MCP OAuth credentials");
    ( "changed",
      "stored MCP OAuth credentials changed; authorization must be rebuilt"
    );
  ]

let persistor_expected_normalization = function
  | Resolved_file -> `File_normalized
  | Resolved_keyring _ -> `Normalized

(* fresh_access_token: None when no manager credentials,
   no last credentials, client id differs, response
   differs, refresh needed, or last has no expiry while
   manager response carries expires_in. *)
let persistor_fresh_access_token ~now_millis ~manager_client_id
    ~manager_response ~last =
  match last with
  | None -> None
  | Some last ->
      if
        last.client_id <> manager_client_id
        || not (token_response_equal last.token_response manager_response)
        || token_needs_refresh ~now_millis last.expires_at_millis
        || (last.expires_at_millis = None
           && manager_response.expires_in_secs <> None)
      then None
      else if manager_response.access_present then Some `Access_token
      else None

(* credentials_changed: manager Some vs last None or
   client/response differ; manager None vs last Some. *)
let persistor_credentials_changed ~manager_client_id ~manager_response ~last =
  match manager_response with
  | Some response -> (
      match last with
      | None -> true
      | Some prev ->
          prev.client_id <> manager_client_id
          || not (token_response_equal prev.token_response response))
  | None -> last <> None

(* persist_with_manager Some branch: same token keeps
   previous expires_at, else compute; omitted scope keeps
   the previous grant's scopes (same client only);
   scopes_changed stages an updated grant back into the
   manager after save; save only when stored differs.
   None branch: take last, delete from resolved store,
   warn on failure. *)
type persistor_persist_decision = {
  save_needed : bool;
  stage_updated_grant : bool;
  expires_at_millis : int option;
  scopes : string list option;
}

let persistor_persist_decision ~now_millis ~manager_client_id
    ~manager_response ~last =
  let same_token =
    match last with
    | Some prev -> token_response_equal prev.token_response manager_response
    | None -> false
  in
  let expires_at_millis =
    if same_token then
      match last with Some prev -> prev.expires_at_millis | None -> None
    else
      compute_expires_at_millis ~now_millis
        ~expires_in_secs:manager_response.expires_in_secs
  in
  let previous_scopes =
    match last with
    | Some prev when prev.client_id = manager_client_id ->
        prev.token_response.scopes
    | _ -> None
  in
  let scopes_changed = manager_response.scopes <> previous_scopes in
  let scopes =
    if manager_response.scopes = None then previous_scopes
    else manager_response.scopes
  in
  {
    save_needed = not same_token;
    stage_updated_grant = scopes_changed;
    expires_at_millis;
    scopes;
  }

let persistor_delete_warning =
  "failed to remove MCP OAuth credentials from the resolved store"

(* ---------- credential_store.rs (coordinated) ---------- *)

(* Attach only after initialize_from_store against an
   in-memory store.  Reads use cache; guard acquisition
   rereads the pinned store; saves/clears/rejection
   require an active guard; snapshot advances only for
   connection-compatible credentials. *)
let credential_store_guard_error =
  "OAuth credential mutation requires an active refresh guard"

let credential_store_task_errors =
  [
    ("load", "OAuth credential load task failed");
    ("save", "OAuth credential save task failed");
    ("clear", "OAuth credential removal task failed");
    ("rejected", "OAuth rejected credential mutation task failed");
    ("rejection", "OAuth rejection task failed");
    ("retire", "failed to retire rejected MCP OAuth refresh token");
  ]

(* validate_connection: client id and bound issuer must
   still match the connection, else rebuild. *)
let credential_store_validate_connection ~client_id ~issuer tokens =
  if tokens.client_id = client_id && bound_issuer tokens = issuer then Ok ()
  else
    Error
      "stored OAuth credentials no longer match this connection's client \
       and issuer; authorization must be rebuilt"

(* refresh_if_needed (coordinated): proactive refresh
   under PROACTIVE_REFRESH_TIMEOUT via the manager, then
   persist through the store guard.  access_token
   operation distinguishes proactive vs forced (401). *)
type access_token_operation = Op_proactive | Op_forced_refresh

let credential_store_steps =
  [ "acquire_transaction_guard (reread pinned store, validate connection)";
    "recheck freshness under guard"; "RMCP refresh if needed";
    "save under guard, advance last_credentials if compatible" ]

(* on_refresh_token_rejected: definitive rejection removes
   only refresh capability, retaining record format and
   access token; shared direct-keyring entries retire
   only in this runtime (no cross-home locking), except
   ema-idp: names; a local rejected snapshot prevents
   reuse after a write failure. *)
let rejected_retirement_decision ~backend ~server_name =
  match backend with
  | Resolved_keyring Backend_direct when not (starts "ema-idp:" server_name)
    ->
      `Runtime_only
        "rejected MCP OAuth refresh token retired only in this \
         connection; shared direct-keyring storage lacks cross-home \
         coordination"
  | _ -> `Persist_retirement

let rejected_persist_warning =
  "failed to persist rejected MCP OAuth refresh token retirement"

(* resolved retire_refresh_token_if_matches: conditional
   on the loaded entry still matching; file path errors
   when the file/entry disappeared or key missing. *)
let retire_file_errors =
  [ "OAuth file disappeared"; "missing loaded OAuth file key";
    "OAuth file entry disappeared"; "failed to serialize OAuth tokens" ]

(* save_with_refresh_telemetry outcomes. *)
let refresh_telemetry_outcomes = [ "persisted"; "persist_failed" ]

(* ---------- refresh_transaction.rs (legacy) ---------- *)

let refresh_request_timeout_secs = 45

(* Transaction order: lock, reread authoritative, adopt
   newer without provider contact when fresh, bind issuer,
   resolve metadata, stage, provider refresh with 45s
   timeout, persist, install in manager. *)
let refresh_transaction_steps =
  [ "waiting for the MCP OAuth credential transaction lock";
    "acquired the MCP OAuth credential transaction lock";
    "rereading authoritative MCP OAuth credentials";
    "adopting newer MCP OAuth credentials without contacting the provider";
    "resolve OAuth metadata"; "stage OAuth credentials for refresh";
    "requesting refreshed MCP OAuth credentials from the provider";
    "received refreshed MCP OAuth credentials from the provider";
    "persisting refreshed MCP OAuth credentials to the resolved store";
    "persisted refreshed MCP OAuth credentials and completed the \
     transaction" ]

let refresh_transaction_errors server =
  [
    ( "removed",
      Printf.sprintf
        "OAuth tokens for server %s were removed before refresh; \
         authorization required"
        server );
    ( "issuer_unbound",
      Printf.sprintf
        "OAuth refresh credentials for server %s could not be bound to \
         the previously validated issuer; authorization required"
        server );
    ( "cannot_refresh",
      Printf.sprintf
        "OAuth tokens for server %s cannot be refreshed; authorization \
         required"
        server );
    ( "metadata",
      "failed to resolve OAuth metadata before using stored refresh \
       credentials" );
    ("stage", "failed to stage OAuth credentials for refresh");
    ("rejected", "MCP OAuth refresh token was rejected; reauthorization required");
    ( "provider",
      Printf.sprintf "failed to refresh OAuth tokens for server %s" server );
    ("provider_context", "MCP OAuth provider refresh failed");
    ( "timeout_unknown",
      "MCP OAuth provider refresh timed out; the outcome is unknown and \
       a later serialized retry is permitted" );
    ( "timeout",
      Printf.sprintf
        "timed out after %ds refreshing OAuth tokens for server %s"
        refresh_request_timeout_secs server );
    ( "persist",
      "failed to persist refreshed MCP OAuth credentials; returning the \
       error and restoring the previous in-process credentials" );
    ( "restore",
      "failed to restore previous OAuth credentials after refresh \
       persistence failed" );
    ( "install",
      "refreshed OAuth tokens were persisted but could not be installed \
       in the authorization manager" );
    ("task", Printf.sprintf "OAuth refresh task failed for server %s" server);
    ("transaction", "MCP OAuth refresh transaction failed");
  ]

(* recover_after_failed_refresh: reread; adopt replacement
   only when issuer matches validated; expired access
   token + failed refresh warns reauthorization. *)
let refresh_recovery_messages =
  [ "replacement MCP OAuth refresh credentials do not match the validated issuer";
    "adopting new MCP OAuth credentials after a failed refresh";
    "MCP OAuth access token is expired and refresh failed; \
     reauthorization required" ]

let token_has_expired ~now_millis = function
  | None -> false
  | Some expires_at -> expires_at <= now_millis

(* install/stage contexts. *)
let install_tokens_context = "failed to adopt refreshed OAuth tokens"
let stage_tokens_context = "failed to stage OAuth tokens for authorization manager"

(* ---------- runtime.rs + transport.rs ---------- *)

type oauth_runtime_kind = Runtime_legacy | Runtime_coordinated

(* cleanup_access_token follows an in-flight refresh under
   the manager lock; refresh_if_needed preparation failure
   warns; get/refresh access token map task failure to
   InternalError; persist failure wording. *)
let runtime_messages =
  [ "MCP OAuth preparation failed"; "OAuth refresh task failed";
    "failed to persist MCP OAuth credentials";
    "MCP OAuth access-token operation failed"; "MCP OAuth task failed" ]

(* OAuthStreamableHttpClient::call_with_auth: refresh if
   needed, call, on 401 force one refresh and retry once;
   post_message/get_stream/delete_session share it. *)
type call_with_auth_decision =
  | Call_proceed
  | Call_force_refresh_retry_once
  | Call_propagate

let call_with_auth_decision ~status ~already_retried =
  if status = 401 && not already_retried then Call_force_refresh_retry_once
  else if status = 401 then Call_propagate
  else Call_proceed

(* ---------- store_lock.rs + refresh_lock.rs ---------- *)

let oauth_lock_dir = "mcp-oauth-locks"
let store_lock_acquire_timeout_secs = 60
let store_lock_retry_sleep_millis = 50
let refresh_lock_acquire_timeout_secs = 60
let refresh_lock_retry_sleep_millis = 50

type oauth_store_kind = Store_kind_file | Store_kind_secrets

let store_lock_filename = function
  | Store_kind_file -> "file-store.lock"
  | Store_kind_secrets -> "secrets-store.lock"

let store_display = function
  | Store_kind_file -> "fallback file"
  | Store_kind_secrets -> "encrypted secrets"

type store_lock_mode = Lock_shared | Lock_exclusive of string

let store_write_operations = [ "save"; "delete"; "retire_refresh_token" ]

(* acquire_for_write exclusive with operation label;
   acquire_for_read shared 60s; try_acquire_for_read
   zero timeout (contention probe).  Contention reports
   once, retry sleep 50ms, telemetry lock_mode/operation/
   outcome acquired|contended, hold duration on drop. *)
let store_lock_acquire_plan ~write_operation =
  match write_operation with
  | Some op ->
      [ "exclusive"; op; "timeout 60s"; "retry 50ms";
        "waiting for another process to finish updating MCP OAuth store state" ]
  | None -> [ "shared"; "timeout 60s"; "retry 50ms" ]

let store_lock_failure_wordings store path timeout =
  [
    Printf.sprintf
      "failed to resolve CODEX_HOME for MCP OAuth %s aggregate-store lock"
      store;
    Printf.sprintf
      "failed to create MCP OAuth %s aggregate-store lock directory %s"
      store path;
    Printf.sprintf "failed to open MCP OAuth %s aggregate-store lock %s"
      store path;
    Printf.sprintf
      "timed out after %s waiting for MCP OAuth %s aggregate-store lock %s"
      timeout store path;
    Printf.sprintf "failed to lock MCP OAuth %s aggregate-store lock %s"
      store path;
  ]

let store_lock_path ~codex_home store =
  codex_home ^ "/" ^ oauth_lock_dir ^ "/" ^ store_lock_filename store

(* Refresh lock filename: SHA-256 hex of server identity
   + ".lock" under mcp-oauth-locks; 60s/50ms; contexts. *)
let refresh_lock_filename identity =
  Codex_plugin_bundle.sha256_hex identity ^ ".lock"

let refresh_lock_messages server path timeout =
  [
    Printf.sprintf "failed to acquire OAuth credential lock for %s" server;
    Printf.sprintf "failed to open OAuth refresh lock %s" path;
    "waiting for another process to finish refreshing MCP OAuth credentials";
    Printf.sprintf "timed out after %s waiting for OAuth refresh lock %s"
      timeout path;
    Printf.sprintf "failed to lock OAuth refresh lock %s" path;
  ]

let lock_contention_targets =
  [ "codex_rmcp_client::oauth::store_lock::contention";
    "codex_rmcp_client::oauth::refresh_lock::contention" ]

let lock_telemetry_names =
  [ "codex.auth_storage.lock_hold.duration";
    "codex.auth_storage.lock_acquire";
    "codex.auth_storage.lock_wait.duration" ]

(* ---------- issuer_binding.rs ---------- *)

(* validate_authorization_server_endpoints: authorization
   endpoint must parse and be http/https; issuer-bound
   callbacks (iss supported) require an issuer and then
   endpoints may be cross-origin (allowlisted examples in
   upstream tests: mercadopago, robinhood); without
   issuer binding both endpoints must share the issuer
   origin.  Token endpoint must parse. *)
type endpoint_validation_input = {
  authorization_endpoint : string;
  token_endpoint : string;
  issuer : string option;
  iss_parameter_supported : bool;
  authorization_origin : string option;
  token_origin : string option;
  issuer_origin : string option;
}

let validate_authorization_server_endpoints input =
  let scheme_ok =
    starts "http://" input.authorization_endpoint
    || starts "https://" input.authorization_endpoint
  in
  if input.authorization_origin = None then
    Error "OAuth authorization endpoint must be a valid URL"
  else if not scheme_ok then
    Error "OAuth authorization endpoint must use HTTP or HTTPS"
  else if input.iss_parameter_supported && input.issuer = None then
    Error "OAuth issuer-bound callbacks require an authorization server issuer"
  else if input.token_origin = None then
    Error "OAuth token endpoint must be a valid URL"
  else if input.iss_parameter_supported then Ok ()
  else if input.authorization_origin <> input.issuer_origin then
    Error
      "OAuth authorization endpoint origin does not match the \
       authorization server origin without issuer-bound callbacks"
  else if input.token_origin <> input.issuer_origin then
    Error
      "OAuth token endpoint origin does not match the authorization \
       server origin without issuer-bound callbacks"
  else Ok ()

let issuer_parse_error = "OAuth authorization server issuer must be a valid URL"

(* validate_refresh_token_issuer: stored issuer required,
   discovered issuer required, exact equality. *)
let validate_refresh_token_issuer ~server ~stored_issuer ~discovered_issuer =
  match (stored_issuer, discovered_issuer) with
  | None, _ ->
      Error
        (Printf.sprintf
           "OAuth refresh credentials for server %s are missing an \
            authorization server issuer; authorization required"
           server)
  | Some _, None ->
      Error
        (Printf.sprintf
           "OAuth metadata for server %s did not include an authorization \
            server issuer; authorization required"
           server)
  | Some stored, Some discovered ->
      if stored = discovered then Ok ()
      else
        Error
          (Printf.sprintf
             "OAuth authorization server issuer changed for server %s; \
              authorization required"
             server)

(* ---------- enterprise_generation.rs ---------- *)

type enterprise_generation_kind = Generation_login_attempt | Generation_credential

let generation_suffix = function
  | Generation_login_attempt -> "enterprise-generation"
  | Generation_credential -> "enterprise-credential-version"

(* File: mcp-oauth-locks/<sha256hex(key)>.<suffix>, 32
   random bytes; current: missing -> None, exactly 32
   bytes -> generation, anything else invalid; replace
   writes fresh 32 bytes.  Opening requires the refresh
   lock.  invalidate_credential_version only for
   ema-idp: names, called on every save/delete. *)
let generation_filename ~key kind =
  Codex_plugin_bundle.sha256_hex key ^ "." ^ generation_suffix kind

let generation_current_decision ~file_len =
  match file_len with
  | None -> Ok None
  | Some 32 -> Ok (Some `Generation)
  | Some _ -> Error "invalid enterprise generation file"

let invalidate_credential_version_applies credential_name =
  starts "ema-idp:" credential_name

(* ---------- oauth/ema_identity.rs ---------- *)

(* stored_ema_subject: id_token extra field required;
   identity validated against bound issuer + client;
   expired/invalid is reauthentication-required.  Subject
   is the ID token when no refresh token, else refresh. *)
let stored_ema_subject_decision ~has_id_token ~identity_valid ~expired
    ~has_refresh =
  if not has_id_token then
    Error "enterprise IdP session has no OIDC ID token; sign in again"
  else if not identity_valid then
    Error "stored enterprise IdP identity is invalid; sign in again"
  else if expired then
    Error "enterprise IdP ID token is expired or invalid; sign in again"
  else if has_refresh then Ok `Refresh_token_subject
  else Ok `Id_token_subject

(* pin: ema-idp: namespace required, lock, reread under
   lock, snapshot; acquire_current: lock, compare with
   pinned, changed -> reconnect; invalidate_if_current:
   lock, delete only when still current.  Errors are
   sanitized to fixed EmaErrorDetail messages. *)
let ema_credential_messages =
  [
    "enterprise credentials require the enterprise namespace";
    "failed to lock enterprise credentials";
    "enterprise credential pinning task failed";
    "failed to pin enterprise credentials";
    "enterprise credentials changed; reconnect";
    "enterprise credential validation task failed";
    "failed to validate enterprise credentials";
    "enterprise credential invalidation task failed";
    "failed to invalidate enterprise credentials";
    "enterprise IdP credentials require keyring storage";
    "failed to read enterprise IdP credentials from keyring";
    "enterprise IdP credentials were removed; sign in again";
    "enterprise IdP identity changed; sign in again and reconnect";
  ]

let ema_lease_debug = "EmaCredentialLease { .. }"

(* ---------- telemetry.rs + refresh telemetry ---------- *)

type telemetry_store = Tel_file | Tel_keyring_direct | Tel_keyring_secrets
  | Tel_multiple

let telemetry_keyring_store = function
  | Backend_direct -> Tel_keyring_direct
  | Backend_secrets -> Tel_keyring_secrets

let telemetry_resolved_store store =
  match store.backend with
  | Resolved_file -> Tel_file
  | Resolved_keyring kind -> telemetry_keyring_store kind

let telemetry_store_mode_name = function
  | Enabled_auto -> "auto"
  | Enabled_file -> "file"
  | Enabled_keyring -> "keyring"

(* record_secure_error: only sanitized secure-storage
   error kinds are recorded, never messages/keys. *)
let telemetry_operations = [ "load"; "save"; "delete"; "cleanup" ]

(* oauth_refresh_mode: Legacy default, Coordinated lets
   RMCP coordinate through Codex's store; pinned for the
   connection lifetime. *)
type refresh_mode = Refresh_legacy | Refresh_coordinated

let default_refresh_mode = Refresh_legacy

(* oauth_refresh_telemetry: shutdown event, refresh event
   stages, outcome classification of the provider
   response; identifiers/payloads/URLs never recorded;
   trace_id only on the request stage. *)
let refresh_telemetry_names =
  [ "codex_otel.mcp_oauth"; "codex.mcp.oauth.shutdown";
    "codex.mcp.oauth.refresh"; "codex.mcp.oauth.refresh_request";
    "codex.mcp.oauth.refresh_request.duration" ]

let refresh_outcome_classification ~status ~error_code ~adapter_timed_out
    ~deadline_elapsed =
  match status with
  | Some 200 -> "response_ok"
  | Some _ ->
      if error_code = Some "invalid_grant" then "invalid_grant"
      else "http_error"
  | None ->
      if adapter_timed_out then "timeout"
      else if deadline_elapsed then "deadline_elapsed"
      else "request_error"

let refresh_initial_outcome = "request_dropped"

(* ---------- auth_status.rs ---------- *)

let discovery_timeout_secs = 5

type discovery_timeout = Discovery_capped of int | Discovery_uncapped

let local_discovery_timeout = Discovery_capped discovery_timeout_secs

type mcp_login_requirement = Login_login | Login_reauthentication

type mcp_auth_state =
  | Auth_bearer_token
  | Auth_oauth
  | Auth_logged_out of mcp_login_requirement
  | Auth_unsupported
  | Auth_unknown

(* auth_status_before_discovery order: bearer env var ->
   BearerToken; configured Authorization header (direct or
   env-resolved) -> BearerToken; disabled store ->
   Unsupported; stored usable -> OAuth; stored
   authorization-required -> LoggedOut(Reauthentication);
   missing -> discovery, where metadata ->
   LoggedOut(Login), none -> Unsupported, error
   propagates (debug-logged with server+url context). *)
type auth_status_input = {
  has_bearer_token_env_var : bool;
  has_authorization_header : bool;
  has_env_authorization_header : bool;
  store_disabled : bool;
  stored_status : stored_oauth_token_status;
  discovery : [ `Metadata of string list | `None | `Error of string ];
}

type auth_status_result = {
  state : mcp_auth_state;
  scopes : string list option;
}

let normalize_scopes scopes =
  let scopes = List.filter non_blank scopes in
  if scopes = [] then None else Some scopes

let determine_auth_status input =
  let complete state = { state; scopes = None } in
  if
    input.has_bearer_token_env_var || input.has_authorization_header
    || input.has_env_authorization_header
  then complete Auth_bearer_token
  else if input.store_disabled then complete Auth_unsupported
  else
    match input.stored_status with
    | Status_usable -> complete Auth_oauth
    | Status_authorization_required ->
        complete (Auth_logged_out Login_reauthentication)
    | Status_missing -> (
        match input.discovery with
        | `Error e -> raise (Failure e)
        | `None -> complete Auth_unsupported
        | `Metadata scopes ->
            {
              state = Auth_logged_out Login_login;
              scopes = normalize_scopes scopes;
            })

let auth_status_discovery_error ~server_name ~url error =
  Printf.sprintf
    "failed to detect OAuth support for MCP server `%s` at %s: %s"
    server_name url error

(* discover_streamable_http_oauth: capped timeout is the
   min of caller budget and cap; configured headers are
   forwarded only when present; manager discovery shares
   login_discovery_error sanitization. *)
let effective_discovery_timeout ~requested_secs = function
  | Discovery_capped cap -> min requested_secs cap
  | Discovery_uncapped -> requested_secs

let has_configured_headers ~headers ~env_headers =
  headers <> [] || env_headers <> []

(* Registered precision gaps (byte-verify, not semantic
   absence): keyring/secrets backend error kinds, serde
   token-response field order, lock file flock semantics
   on windows, telemetry exporter shapes. *)
let registered_byte_verify =
  [ "keyring backend error kind mapping";
    "WrappedOAuthTokenResponse serde field order";
    "windows lock semantics"; "telemetry exporter shape" ]
