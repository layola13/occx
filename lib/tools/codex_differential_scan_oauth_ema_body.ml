(* Differential-loop scan registry expansion: rmcp OAuth
   store/login and enterprise-managed authorization
   surfaces (tools side).  Registration only: no
   comparison is executed here; every entry verdict is
   not-run.  Extends the mcp/catalog/http registry with
   the surfaces transcribed in Codex_rmcp_oauth_store_body,
   Codex_rmcp_oauth_login_body and Codex_rmcp_ema_auth_body.
   Classification per CONTRACT section 7.
   ococ reuse (copy-style): Codex_differential_scan_body
   entry type, Codex_differential_scan_diagnostics_policy_body
   detailed_entry, and Codex_differential_scan_mcp_catalog_http
   combined count reused unchanged. *)

module Scan = Codex_differential_scan_body
module Scan_diagnostics_policy =
  Codex_differential_scan_diagnostics_policy_body
module Scan_mcp_catalog_http = Codex_differential_scan_mcp_catalog_http

let detailed = Scan_diagnostics_policy.detailed
let store_module = "codex_rmcp_oauth_store_body"
let login_module = "codex_rmcp_oauth_login_body"
let ema_module = "codex_rmcp_ema_auth_body"

let oauth_ema_scan_entries =
  [
    detailed "oauth storage disabled gate"
      "rmcp-client/src/oauth.rs ensure_oauth_storage_enabled" store_module
      Scan.Error_wording "none-known"
      "harness: each store mode into login/save/delete/status"
      "disabled, auto, file, keyring"
      "disabled wording identical; delete disabled returns false";
    detailed "stored token usability and status"
      "rmcp-client/src/oauth.rs oauth_tokens_are_usable" store_module
      Scan.State_compare "none-known"
      "harness: blank client, skew window, issuer/refresh matrix"
      "expiry at now, now+30s, absent; blank access"
      "missing/usable/authorization-required identical";
    detailed "expiry computation and normalization"
      "rmcp-client/src/oauth.rs compute/refresh/normalized" store_module
      Scan.State_compare "none-known"
      "harness: expires_in absent/zero/overflow, expired timestamp"
      "file vs keyring normalization of same response"
      "expires_at, explicit zero, Bearer/extra/scope rules identical";
    detailed "store policy resolution fallback"
      "rmcp-client/src/oauth/resolved_store.rs resolve policy" store_module
      Scan.State_compare "none-known"
      "harness: auto keyring found/missing/backend-error/lock-failure"
      "file present/absent/error in each branch"
      "authority choice and chained context identical; lock never falls back";
    detailed "snapshot contention and reload"
      "rmcp-client/src/oauth.rs StoredOAuthCredentialSnapshot" store_module
      Scan.State_compare "none-known"
      "harness: zero-timeout contention, mismatched previous, file+auto"
      "runtime refresh and reload in each state"
      "kept-contended flag, absence and re-resolve identical";
    detailed "keyring direct and secrets plans"
      "rmcp-client/src/oauth.rs keyring load/save/delete" store_module
      Scan.State_compare "none-known"
      "harness: direct vs secrets backend, delete migration cleanup"
      "deserialize failure, snapshot missing, entry missing"
      "step order, contexts and removed boolean identical";
    detailed "save fallback and delete tolerance"
      "rmcp-client/src/oauth.rs save/delete with lock held" store_module
      Scan.Error_wording "none-known"
      "harness: auto/keyring/file x keyring failure kinds"
      "store-lock failure vs backend failure"
      "fallback, cleanup warning and propagate/tolerate identical";
    detailed "fallback file matching and removal"
      "rmcp-client/src/oauth.rs fallback file entry" store_module
      Scan.State_compare "none-known"
      "harness: legacy/local/executor/ema-idp rows sharing name+url"
      "load, save conflict, delete conflict, remove"
      "first-match, conflict wording and retained rows identical";
    detailed "fallback file write plan"
      "rmcp-client/src/oauth.rs write_fallback_file" store_module
      Scan.State_compare "none-known"
      "harness: empty store, symlink path, non-regular path"
      "path exists/absent, parent missing"
      "delete-on-empty, 0600, nofollow and wording identical";
    detailed "store key and secret name derivation"
      "rmcp-client/src/oauth.rs compute_store_key/secret_name" store_module
      Scan.Wire_bytes "none-known"
      "harness: ordinary/local/executor/ema-idp names"
      "same url across homes for enterprise name"
      "payload order, separator, 16-hex and MCP_OAUTH_32 identical";
    detailed "persistor guard and persist decision"
      "rmcp-client/src/oauth.rs OAuthPersistor" store_module
      Scan.State_compare "none-known"
      "harness: changed store, same token, omitted scopes, cleared grant"
      "file vs keyring expected normalization"
      "guard errors, expiry/scope retention and staging identical";
    detailed "coordinated credential store guard"
      "rmcp-client/src/oauth/credential_store.rs" store_module
      Scan.State_compare "none-known"
      "harness: save/clear/reject without guard, connection mismatch"
      "direct-keyring rejection ordinary vs ema-idp"
      "guard wording, runtime-only retirement identical";
    detailed "legacy refresh transaction"
      "rmcp-client/src/oauth/refresh_transaction.rs" store_module
      Scan.State_compare "none-known"
      "harness: adopt-newer, removed, issuer change, timeout, persist fail"
      "provider reject vs transport failure vs 45s timeout"
      "step order, wordings and recovery adoption identical";
    detailed "runtime call with auth retry"
      "rmcp-client/src/oauth/runtime.rs + transport.rs" store_module
      Scan.State_compare "none-known"
      "harness: 401 once/twice, cleanup during refresh"
      "post/get/delete session operations"
      "single forced-refresh retry and task wordings identical";
    detailed "aggregate and refresh locks"
      "rmcp-client/src/oauth/store_lock.rs + refresh_lock.rs" store_module
      Scan.Error_wording "none-known"
      "harness: shared/exclusive/try contention, timeout"
      "file vs secrets store, per-server identity"
      "filenames, 60s/50ms, contention and failure wordings identical";
    detailed "issuer binding endpoints and refresh"
      "rmcp-client/src/oauth/issuer_binding.rs" store_module
      Scan.Error_wording "none-known"
      "harness: iss-supported cross-origin, same-origin, missing issuer"
      "non-http authorization endpoint, changed refresh issuer"
      "accept/reject and wordings identical";
    detailed "enterprise generation file"
      "rmcp-client/src/oauth/enterprise_generation.rs" store_module
      Scan.State_compare "none-known"
      "harness: missing, 32-byte, truncated generation files"
      "login-attempt vs credential kind, ordinary save"
      "filename, invalid wording, ema-idp-only invalidation identical";
    detailed "stored ema subject and pinning"
      "rmcp-client/src/oauth/ema_identity.rs" store_module
      Scan.Error_wording "none-known"
      "harness: no id_token, expired, changed under lock"
      "pin, acquire-current, invalidate-if-current"
      "reauthentication wordings and sanitization identical";
    detailed "refresh telemetry outcome"
      "rmcp-client/src/oauth_refresh_telemetry.rs" store_module
      Scan.State_compare "none-known"
      "harness: 200, invalid_grant body, adapter timeout, deadline"
      "dropped request future"
      "outcome labels identical, no identifiers recorded";
    detailed "auth status determination"
      "rmcp-client/src/auth_status.rs" store_module Scan.State_compare
      "none-known"
      "harness: header/env bearer, disabled store, discovery outcomes"
      "blank scopes, discovery error"
      "state, login requirement, scopes and context identical";
    detailed "provider error display"
      "rmcp-client/src/perform_oauth_login.rs OAuthProviderError"
      login_module Scan.Error_wording "none-known"
      "harness: error/description presence matrix" "callback error pairs"
      "four display forms identical";
    detailed "discovery error sanitization"
      "rmcp-client/src/perform_oauth_login.rs login_discovery_error"
      login_module Scan.Error_wording "none-known"
      "harness: signed-url sources, status, redirect, policy denial"
      "protected-resource invalid reasons"
      "fixed diagnostics identical, no URL leakage";
    detailed "callback mode and callback id"
      "rmcp-client/src/oauth_callback.rs" login_module Scan.Wire_bytes
      "none-known"
      "harness: iss advertised with/without issuer, fragment urls"
      "append id twice, trailing slash paths"
      "mode, 12-char id, idempotent append identical";
    detailed "client credentials resolution"
      "rmcp-client/src/oauth_client_credentials.rs" login_module
      Scan.Error_wording "none-known"
      "harness: blank id/secret, secret without id, stored mismatch"
      "refresh configure with/without secret"
      "wordings and application_type clearing identical";
    detailed "client registration cimd decision"
      "rmcp-client/src/oauth_client_registration.rs" login_module
      Scan.State_compare "none-known"
      "harness: auto/cimd/dcr x advertised/native/public-auth"
      "shared vs specific callback paths"
      "offer decision, bail wordings, metadata URL identical";
    detailed "metadata discovery scopes"
      "rmcp-client/src/oauth_discovery.rs" login_module Scan.State_compare
      "none-known"
      "harness: discovered, synthesized, no-support, error"
      "invalid scope tokens in initial scopes"
      "none vs metadata+filtered scopes identical";
    detailed "callback parse outcomes"
      "rmcp-client/src/perform_oauth_login.rs parse_oauth_callback"
      login_module Scan.State_compare "none-known"
      "harness: route/query/code/state/error/iss matrix"
      "bad percent-encoding, duplicates, unknown keys"
      "success/provider/invalid and last-wins identical";
    detailed "redirect and bind resolution"
      "rmcp-client/src/perform_oauth_login.rs redirect/bind" login_module
      Scan.State_compare "none-known"
      "harness: loopback explicit/implicit port, localhost, forwarder host"
      "port zero, https callback, mismatched advertised port"
      "redirect form and bind ip identical";
    detailed "login flow construction order"
      "rmcp-client/src/perform_oauth_login.rs OauthLoginFlow::new"
      login_module Scan.State_compare "none-known"
      "harness: registered vs registration, legacy fallback, enterprise"
      "bind addr-in-use retry window, timeout clamp"
      "step order, fallback choice and timeout identical";
    detailed "login completion messages"
      "rmcp-client/src/perform_oauth_login.rs complete" login_module
      Scan.Render_bytes "none-known"
      "harness: emit/silent x browser open success/failure"
      "timeout, cancelled, provider error, missing credentials"
      "stdout/stderr lines and contexts identical";
    detailed "callback input validation"
      "rmcp-client/src/oauth_callback_input.rs" login_module
      Scan.Error_wording "none-known"
      "harness: oversized, duplicate, state/issuer mismatch pasted urls"
      "code+error, redirect query change, credentials/fragment"
      "validation order and wordings identical";
    detailed "oauth http adapter policy"
      "rmcp-client/src/oauth_http_client.rs" login_module
      Scan.State_compare "none-known"
      "harness: metadata fallback candidates, redirect policies"
      "scope-not-supported refresh rejection, body cap"
      "candidate order, retry decision and error wordings identical";
    detailed "ema failure taxonomy display"
      "rmcp-client/src/ema_auth_policy.rs" ema_module Scan.Error_wording
      "none-known"
      "harness: credential kind x failure matrix"
      "sdk error shapes into error detail"
      "authentication-required and display lines identical";
    detailed "ema client auth resolution"
      "rmcp-client/src/ema_auth_policy.rs resolve_ema_client_auth"
      ema_module Scan.State_compare "none-known"
      "harness: secret/public x advertised absent/malformed/methods"
      "basic vs post registered method"
      "authentication choice and bail wordings identical";
    detailed "ema endpoint and resource policy"
      "rmcp-client/src/ema_auth_policy.rs validate resource" ema_module
      Scan.Error_wording "none-known"
      "harness: https/http-loopback/userinfo/fragment destinations"
      "resource origin/query/path containment"
      "accept/reject wordings identical";
    detailed "oidc assertion binding"
      "rmcp-client/src/ema_claims.rs" ema_module Scan.Error_wording
      "none-known"
      "harness: segment/alg/aud/azp/exp matrix"
      "multiple audiences with/without azp"
      "binding decisions and wordings identical";
    detailed "id-jag exchange order and scopes"
      "rmcp-client/src/ema_exchange.rs" ema_module Scan.State_compare
      "none-known"
      "harness: refresh vs id-token subject, scope widening"
      "invalid_grant by stage, client rejection codes"
      "lease release point, subset check, failure mapping identical";
    detailed "ema resource discovery"
      "rmcp-client/src/ema_resource.rs" ema_module Scan.State_compare
      "none-known"
      "harness: modern/legacy probe, challenge pointer, redirect hops"
      "private issuer, issuer cap, expected issuer filter"
      "candidate order, hop decisions and acceptance identical";
    detailed "ema authorization server selection"
      "rmcp-client/src/ema_auth.rs" ema_module Scan.State_compare
      "none-known"
      "harness: issuer list with skip/break/error candidates"
      "profile/grant advertisement, origin pinning"
      "selected server or final bail identical";
    detailed "ema idp identity resolution"
      "rmcp-client/src/ema_identity.rs" ema_module Scan.Error_wording
      "none-known"
      "harness: account vs stored identity, capability advertisement"
      "synthesized metadata, issuer mismatch, reread change"
      "prechecks, steps and wordings identical";
    detailed "ema authenticated http client"
      "rmcp-client/src/ema_http_client.rs" ema_module Scan.State_compare
      "none-known"
      "harness: revoked/pending authority, stale cache, 401, redirect"
      "foreign destination, existing authorization header"
      "header plan, clear-rejected and wordings identical";
    detailed "enterprise login staged commit"
      "rmcp-client/src/enterprise_oauth_login.rs" ema_module
      Scan.State_compare "none-known"
      "harness: logout during login, authority change, setup failure"
      "callback settings port/host matrix"
      "generation invalidation, commit order, wordings identical";
    detailed "enterprise url and body stripping"
      "rmcp-client/src/enterprise_oauth_login.rs url/http client"
      ema_module Scan.Wire_bytes "none-known"
      "harness: resource/prompt query pairs, form grant bodies"
      "non-form and non-authorization-code posts"
      "prompt=consent form and resource stripping identical";
    detailed "codex-mcp ema account and token source"
      "codex-mcp/src/ema_account.rs + ema_auth.rs + ema_token_source.rs"
      ema_module Scan.State_compare "none-known"
      "harness: trailing-slash issuer, rejected credential retry"
      "account vs keyring source selection"
      "configuration issue, single retry and wordings identical";
  ]

let oauth_ema_scan_entry_count = List.length oauth_ema_scan_entries

let oauth_ema_scan_method_counts =
  let count method_ =
    List.length
      (List.filter
         (fun e -> e.Scan_diagnostics_policy.base.Scan.method_ = method_)
         oauth_ema_scan_entries)
  in
  List.map
    (fun method_ -> (Scan.compare_method_name method_, count method_))
    [
      Scan.Tool_round_bytes;
      Scan.State_compare;
      Scan.Golden_snapshot;
      Scan.Wire_bytes;
      Scan.Render_bytes;
      Scan.Score_order;
      Scan.Error_wording;
    ]

let combined_scan_entry_count =
  Scan_mcp_catalog_http.combined_scan_entry_count + oauth_ema_scan_entry_count

let oauth_ema_scan_surfaces_unique =
  let surfaces =
    List.map
      (fun e -> e.Scan_diagnostics_policy.base.Scan.surface)
      oauth_ema_scan_entries
  in
  List.length surfaces = List.length (List.sort_uniq compare surfaces)

let oauth_ema_scan_all_detailed =
  List.for_all
    (fun e ->
      e.Scan_diagnostics_policy.command <> ""
      && e.Scan_diagnostics_policy.input <> ""
      && e.Scan_diagnostics_policy.expected <> "")
    oauth_ema_scan_entries

(* Verdict registry: registration only, nothing executed. *)
let oauth_ema_scan_verdicts =
  List.map
    (fun e -> (e.Scan_diagnostics_policy.base.Scan.surface, "not-run"))
    oauth_ema_scan_entries
