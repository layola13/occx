(* Completeness deepening round 31 (2026-12-25, tools
   line): body-level error-construction macros
   [bail!]/[anyhow!]/[ensure!] (391 occurrences over
   the 18 owning crates; see
   codex_body_error_macro_semantics for the census
   definition, the 64,250 primary-lens total and the
   shared semantic core).  This module bodies the
   rmcp-client share: 216 occurrences
   (bail 109, anyhow 90, ensure 17, qualified 80, test-file 52, in 45 files)
   semantic 1:1, each occurrence a record of source,
   line, kind, path-qualified flag and invocation
   text verbatim with whitespace outside string
   literals collapsed, in source order; nested
   invocations are separate occurrences.  ococ
   overlap: none (OCaml has no Rust anyhow macro
   surface); registered only, no replacement. *)

open Codex_body_error_macro_semantics

let bodied_occurrences = 216

let all_occurrences : error_macro list = [
  { source = "rmcp-client/src/bin/test_mcp_2026_discovery_stdio_server.rs"; line = 56; kind = "bail"; qualified = true; text = "anyhow::bail!(\"unexpected modern stdio discovery method: {method:?}\")" };
  { source = "rmcp-client/src/bin/test_mcp_2026_stdio_server.rs"; line = 77; kind = "anyhow"; qualified = true; text = "anyhow::anyhow!(\"unexpected server-request response\")" };
  { source = "rmcp-client/src/bin/test_mcp_2026_stdio_server.rs"; line = 390; kind = "bail"; qualified = true; text = "anyhow::bail!(\"unexpected MCP method {other}\")" };
  { source = "rmcp-client/src/ema_auth.rs"; line = 83; kind = "anyhow"; qualified = false; text = "anyhow!( \"ema_auth requires the OAuth client ID registered with the MCP authorization server\" )" };
  { source = "rmcp-client/src/ema_auth.rs"; line = 92; kind = "bail"; qualified = false; text = "bail!(\"confidential ema_auth requires a configured authorization server issuer\")" };
  { source = "rmcp-client/src/ema_auth.rs"; line = 106; kind = "anyhow"; qualified = false; text = "anyhow!(\"MCP authorization metadata is missing an issuer\")" };
  { source = "rmcp-client/src/ema_auth.rs"; line = 186; kind = "bail"; qualified = false; text = "bail!(EmaErrorDetail::new( \"enterprise authorization metadata issuer does not match its advertised issuer\" ))" };
  { source = "rmcp-client/src/ema_auth.rs"; line = 197; kind = "bail"; qualified = false; text = "bail!(\"enterprise MCP authorization server token endpoint changed origin\")" };
  { source = "rmcp-client/src/ema_auth.rs"; line = 228; kind = "bail"; qualified = false; text = "bail!( \"enterprise MCP discovery found no authorization server supporting the configured client authentication and ID-JAG JWT bearer grant\" )" };
  { source = "rmcp-client/src/ema_auth_policy.rs"; line = 255; kind = "bail"; qualified = false; text = "bail!(\"{issuer_description} client secret must not be empty\")" };
  { source = "rmcp-client/src/ema_auth_policy.rs"; line = 269; kind = "bail"; qualified = false; text = "bail!( \"{issuer_description} does not support the registered token endpoint authentication method\" )" };
  { source = "rmcp-client/src/ema_auth_policy.rs"; line = 284; kind = "bail"; qualified = false; text = "bail!(\"{issuer_description} token endpoint authentication method requires a client secret\")" };
  { source = "rmcp-client/src/ema_auth_policy.rs"; line = 287; kind = "anyhow"; qualified = false; text = "anyhow!( \"{issuer_description} does not explicitly advertise public-client token endpoint authentication\" )" };
  { source = "rmcp-client/src/ema_auth_policy.rs"; line = 292; kind = "anyhow"; qualified = false; text = "anyhow!(\"{issuer_description} advertised malformed token endpoint authentication methods\")" };
  { source = "rmcp-client/src/ema_auth_policy.rs"; line = 295; kind = "bail"; qualified = false; text = "bail!(\"{issuer_description} does not support public-client token endpoint authentication\")" };
  { source = "rmcp-client/src/ema_auth_policy.rs"; line = 313; kind = "bail"; qualified = false; text = "bail!(\"{description} must use HTTPS or an HTTP loopback address\")" };
  { source = "rmcp-client/src/ema_auth_policy.rs"; line = 316; kind = "bail"; qualified = false; text = "bail!(\"{description} contains disallowed credentials or a URL fragment\")" };
  { source = "rmcp-client/src/ema_auth_policy.rs"; line = 330; kind = "anyhow"; qualified = false; text = "anyhow!(\"{description} is malformed\")" };
  { source = "rmcp-client/src/ema_auth_policy.rs"; line = 346; kind = "bail"; qualified = false; text = "bail!( \"enterprise MCP resource indicator must match the configured MCP server origin and query\" )" };
  { source = "rmcp-client/src/ema_auth_policy.rs"; line = 357; kind = "bail"; qualified = false; text = "bail!(\"enterprise MCP resource indicator path must contain the configured MCP server path\")" };
  { source = "rmcp-client/src/ema_auth_tests.rs"; line = 43; kind = "bail"; qualified = false; text = "bail!(\"identity resolver reached\")" };
  { source = "rmcp-client/src/ema_auth_tests.rs"; line = 136; kind = "bail"; qualified = false; text = "bail!(\"identity resolver reached\")" };
  { source = "rmcp-client/src/ema_claims.rs"; line = 33; kind = "bail"; qualified = false; text = "bail!(\"identity assertion is not a compact signed JWT\")" };
  { source = "rmcp-client/src/ema_claims.rs"; line = 36; kind = "bail"; qualified = false; text = "bail!(\"identity assertion contains an empty JWT segment\")" };
  { source = "rmcp-client/src/ema_claims.rs"; line = 39; kind = "anyhow"; qualified = false; text = "anyhow!(\"invalid identity assertion JWT header\")" };
  { source = "rmcp-client/src/ema_claims.rs"; line = 41; kind = "bail"; qualified = false; text = "bail!(\"identity assertion is unsigned\")" };
  { source = "rmcp-client/src/ema_claims.rs"; line = 44; kind = "anyhow"; qualified = false; text = "anyhow!(\"invalid identity assertion JWT claims\")" };
  { source = "rmcp-client/src/ema_claims.rs"; line = 63; kind = "bail"; qualified = false; text = "bail!(\"OIDC identity assertion requires a non-empty expected issuer and client\")" };
  { source = "rmcp-client/src/ema_claims.rs"; line = 67; kind = "bail"; qualified = false; text = "bail!(\"OIDC identity assertion issuer or subject does not match the enterprise IdP\")" };
  { source = "rmcp-client/src/ema_claims.rs"; line = 83; kind = "bail"; qualified = false; text = "bail!(\"OIDC identity assertion audience or authorized party does not match the IdP client\")" };
  { source = "rmcp-client/src/ema_claims.rs"; line = 102; kind = "bail"; qualified = false; text = "bail!(\"OIDC identity assertion is expired\")" };
  { source = "rmcp-client/src/ema_http_client_regression_tests.rs"; line = 239; kind = "anyhow"; qualified = true; text = "anyhow::anyhow!(\"temporary network failure\")" };
  { source = "rmcp-client/src/ema_http_client_regression_tests.rs"; line = 430; kind = "anyhow"; qualified = true; text = "anyhow::anyhow!(\"exchange refused after policy changed\")" };
  { source = "rmcp-client/src/ema_identity.rs"; line = 88; kind = "bail"; qualified = false; text = "bail!(\"enterprise IdP client secret does not belong to the account OAuth client\")" };
  { source = "rmcp-client/src/ema_identity.rs"; line = 156; kind = "bail"; qualified = false; text = "bail!(EmaErrorDetail::new( \"enterprise IdP must publish authorization metadata\" ))" };
  { source = "rmcp-client/src/ema_identity.rs"; line = 162; kind = "bail"; qualified = false; text = "bail!(EmaErrorDetail::new( \"enterprise IdP authorization metadata issuer does not match configuration\" ))" };
  { source = "rmcp-client/src/ema_identity.rs"; line = 191; kind = "bail"; qualified = false; text = "bail!(\"ema_auth requires a non-empty enterprise IdP issuer and client ID\")" };
  { source = "rmcp-client/src/ema_identity.rs"; line = 198; kind = "bail"; qualified = false; text = "bail!(\"stored enterprise IdP credentials do not match the configured issuer and client\")" };
  { source = "rmcp-client/src/ema_identity.rs"; line = 219; kind = "anyhow"; qualified = false; text = "anyhow!(EmaErrorDetail::new(\"failed to lock enterprise credentials\"))" };
  { source = "rmcp-client/src/ema_identity.rs"; line = 236; kind = "anyhow"; qualified = false; text = "anyhow!(EmaErrorDetail::new( \"enterprise IdP credential reread task failed\" ))" };
  { source = "rmcp-client/src/ema_identity.rs"; line = 273; kind = "bail"; qualified = false; text = "bail!( \"enterprise IdP does not advertise the required ID-JAG token exchange capability\" )" };
  { source = "rmcp-client/src/ema_identity_tests.rs"; line = 200; kind = "bail"; qualified = false; text = "bail!(\"credential reread completed before its gate was released\")" };
  { source = "rmcp-client/src/ema_resource.rs"; line = 109; kind = "anyhow"; qualified = false; text = "anyhow!(\"enterprise metadata discovery timed out\")" };
  { source = "rmcp-client/src/ema_resource.rs"; line = 120; kind = "anyhow"; qualified = false; text = "anyhow!(\"enterprise metadata discovery request failed: {error}\")" };
  { source = "rmcp-client/src/ema_resource.rs"; line = 130; kind = "bail"; qualified = false; text = "bail!( \"enterprise metadata discovery returned HTTP {}\", response.status() )" };
  { source = "rmcp-client/src/ema_resource.rs"; line = 143; kind = "bail"; qualified = false; text = "bail!(\"enterprise metadata discovery refused a cross-origin redirect\")" };
  { source = "rmcp-client/src/ema_resource.rs"; line = 147; kind = "bail"; qualified = false; text = "bail!(\"enterprise metadata discovery exceeded its redirect limit\")" };
  { source = "rmcp-client/src/ema_resource.rs"; line = 191; kind = "bail"; qualified = false; text = "bail!(\"enterprise authorization server issuer must not contain a query\")" };
  { source = "rmcp-client/src/ema_resource.rs"; line = 218; kind = "bail"; qualified = false; text = "bail!(\"enterprise discovery refused a private authorization-server metadata destination\")" };
  { source = "rmcp-client/src/ema_resource.rs"; line = 378; kind = "bail"; qualified = false; text = "bail!(\"enterprise MCP protected-resource metadata is missing or invalid\")" };
  { source = "rmcp-client/src/ema_resource.rs"; line = 381; kind = "bail"; qualified = false; text = "bail!(\"enterprise MCP protected-resource identifier is empty\")" };
  { source = "rmcp-client/src/ema_resource.rs"; line = 388; kind = "bail"; qualified = false; text = "bail!( \"configured enterprise MCP resource does not match the RFC 9728 protected-resource metadata\" )" };
  { source = "rmcp-client/src/ema_resource.rs"; line = 397; kind = "bail"; qualified = false; text = "bail!( \"enterprise MCP protected-resource metadata advertises too many authorization servers\" )" };
  { source = "rmcp-client/src/ema_resource.rs"; line = 404; kind = "bail"; qualified = false; text = "bail!(\"enterprise MCP authorization server issuer does not match configured issuer\")" };
  { source = "rmcp-client/src/enterprise_oauth_login.rs"; line = 81; kind = "anyhow"; qualified = false; text = "anyhow!(\"failed to lock enterprise credentials\")" };
  { source = "rmcp-client/src/enterprise_oauth_login.rs"; line = 88; kind = "anyhow"; qualified = false; text = "anyhow!(\"failed to open enterprise login generation\")" };
  { source = "rmcp-client/src/enterprise_oauth_login.rs"; line = 105; kind = "anyhow"; qualified = false; text = "anyhow!(\"failed to invalidate pending enterprise sign-ins\")" };
  { source = "rmcp-client/src/enterprise_oauth_login.rs"; line = 117; kind = "anyhow"; qualified = false; text = "anyhow!(\"failed to delete enterprise credentials\")" };
  { source = "rmcp-client/src/enterprise_oauth_login.rs"; line = 166; kind = "anyhow"; qualified = false; text = "anyhow!(EmaErrorDetail::new(\"enterprise IdP authorization failed\"))" };
  { source = "rmcp-client/src/enterprise_oauth_login.rs"; line = 200; kind = "anyhow"; qualified = false; text = "anyhow!(EmaErrorDetail::new( \"failed to read enterprise login generation\" ))" };
  { source = "rmcp-client/src/enterprise_oauth_login.rs"; line = 205; kind = "bail"; qualified = false; text = "bail!(EmaErrorDetail::new( \"enterprise sign-in was invalidated by logout\" ))" };
  { source = "rmcp-client/src/enterprise_oauth_login.rs"; line = 210; kind = "bail"; qualified = false; text = "bail!(EmaErrorDetail::new( \"enterprise sign-in no longer matches the active account or configuration\" ))" };
  { source = "rmcp-client/src/enterprise_oauth_login.rs"; line = 224; kind = "anyhow"; qualified = false; text = "anyhow!(EmaErrorDetail::new( \"failed to store enterprise credentials\" ))" };
  { source = "rmcp-client/src/enterprise_oauth_login.rs"; line = 248; kind = "anyhow"; qualified = false; text = "anyhow!(\"failed to read enterprise login generation\")" };
  { source = "rmcp-client/src/enterprise_oauth_login.rs"; line = 299; kind = "anyhow"; qualified = false; text = "anyhow!(\"failed to read enterprise login generation\")" };
  { source = "rmcp-client/src/enterprise_oauth_login.rs"; line = 301; kind = "bail"; qualified = false; text = "bail!(\"enterprise login changed during replacement setup\")" };
  { source = "rmcp-client/src/enterprise_oauth_login.rs"; line = 306; kind = "anyhow"; qualified = false; text = "anyhow!(\"failed to start enterprise login generation\")" };
  { source = "rmcp-client/src/enterprise_oauth_login.rs"; line = 333; kind = "bail"; qualified = false; text = "bail!(\"enterprise IdP login requires its registered client ID\")" };
  { source = "rmcp-client/src/enterprise_oauth_login.rs"; line = 342; kind = "bail"; qualified = false; text = "bail!(\"enterprise IdP callback URL must use an HTTP loopback address\")" };
  { source = "rmcp-client/src/enterprise_oauth_login.rs"; line = 352; kind = "bail"; qualified = false; text = "bail!(\"enterprise IdP callback URL and listener specify different ports\")" };
  { source = "rmcp-client/src/enterprise_oauth_login.rs"; line = 365; kind = "anyhow"; qualified = false; text = "anyhow!(\"enterprise IdP login did not return an OIDC identity assertion\")" };
  { source = "rmcp-client/src/enterprise_oauth_login.rs"; line = 371; kind = "anyhow"; qualified = false; text = "anyhow!(\"enterprise IdP returned an invalid OIDC identity assertion\")" };
  { source = "rmcp-client/src/http_client_adapter_tests.rs"; line = 578; kind = "bail"; qualified = true; text = "anyhow::bail!(\"unexpected elicitation\")" };
  { source = "rmcp-client/src/http_client_adapter_tests.rs"; line = 841; kind = "bail"; qualified = true; text = "anyhow::bail!(\"request lost its JSON-RPC error\")" };
  { source = "rmcp-client/src/http_headers.rs"; line = 59; kind = "ensure"; qualified = true; text = "anyhow::ensure!( is_absolute_helper_executable(&helper.command), \"MCP HTTP headers helper with http_headers_helper_env_vars requires {}\", if cfg!(windows) { \"an absolute .exe path on Windows\" } else { \"an absolute executable path\" } )" };
  { source = "rmcp-client/src/http_headers.rs"; line = 388; kind = "anyhow"; qualified = false; text = "anyhow!(\"MCP HTTP {err}\")" };
  { source = "rmcp-client/src/http_headers.rs"; line = 413; kind = "anyhow"; qualified = false; text = "anyhow!( \"MCP HTTP headers helper returned a reserved header\" )" };
  { source = "rmcp-client/src/oauth.rs"; line = 1158; kind = "bail"; qualified = true; text = "anyhow::bail!(\"executor OAuth credential key conflicts with a host-owned credential\")" };
  { source = "rmcp-client/src/oauth.rs"; line = 1202; kind = "bail"; qualified = true; text = "anyhow::bail!(\"executor OAuth credential key conflicts with a host-owned credential\")" };
  { source = "rmcp-client/src/oauth.rs"; line = 1356; kind = "ensure"; qualified = true; text = "anyhow::ensure!( file.metadata()?.is_file(), \"credentials path is not a regular file\" )" };
  { source = "rmcp-client/src/oauth.rs"; line = 1633; kind = "ensure"; qualified = true; text = "anyhow::ensure!(status.success(), \"creation-permissions test failed\")" };
  { source = "rmcp-client/src/oauth/ema_identity.rs"; line = 103; kind = "bail"; qualified = false; text = "bail!(\"enterprise credentials require the enterprise namespace\")" };
  { source = "rmcp-client/src/oauth/ema_identity.rs"; line = 111; kind = "anyhow"; qualified = false; text = "anyhow!(EmaErrorDetail::new(\"failed to lock enterprise credentials\"))" };
  { source = "rmcp-client/src/oauth/ema_identity.rs"; line = 134; kind = "anyhow"; qualified = false; text = "anyhow!(EmaErrorDetail::new( \"enterprise credential pinning task failed\" ))" };
  { source = "rmcp-client/src/oauth/ema_identity.rs"; line = 153; kind = "anyhow"; qualified = false; text = "anyhow!(EmaErrorDetail::new(\"failed to lock enterprise credentials\"))" };
  { source = "rmcp-client/src/oauth/ema_identity.rs"; line = 176; kind = "anyhow"; qualified = false; text = "anyhow!(EmaErrorDetail::new( \"enterprise credential validation task failed\" ))" };
  { source = "rmcp-client/src/oauth/ema_identity.rs"; line = 205; kind = "anyhow"; qualified = false; text = "anyhow!(EmaErrorDetail::new(\"failed to lock enterprise credentials\"))" };
  { source = "rmcp-client/src/oauth/ema_identity.rs"; line = 249; kind = "anyhow"; qualified = false; text = "anyhow!(\"enterprise credential invalidation task failed\")" };
  { source = "rmcp-client/src/oauth/ema_identity.rs"; line = 263; kind = "bail"; qualified = false; text = "bail!(\"enterprise IdP credentials require keyring storage\")" };
  { source = "rmcp-client/src/oauth/ema_identity.rs"; line = 271; kind = "anyhow"; qualified = false; text = "anyhow!(\"failed to read enterprise IdP credentials from keyring\")" };
  { source = "rmcp-client/src/oauth/enterprise_generation.rs"; line = 62; kind = "ensure"; qualified = false; text = "ensure!( file.metadata()?.is_file(), \"invalid enterprise generation file\" )" };
  { source = "rmcp-client/src/oauth/enterprise_generation.rs"; line = 79; kind = "bail"; qualified = true; text = "anyhow::bail!(\"invalid enterprise generation file\")" };
  { source = "rmcp-client/src/oauth/issuer_binding.rs"; line = 17; kind = "bail"; qualified = false; text = "bail!(\"OAuth authorization endpoint must use HTTP or HTTPS\")" };
  { source = "rmcp-client/src/oauth/issuer_binding.rs"; line = 34; kind = "bail"; qualified = false; text = "bail!(\"OAuth issuer-bound callbacks require an authorization server issuer\")" };
  { source = "rmcp-client/src/oauth/issuer_binding.rs"; line = 65; kind = "bail"; qualified = false; text = "bail!( \"OAuth authorization endpoint origin does not match the authorization server origin without issuer-bound callbacks\" )" };
  { source = "rmcp-client/src/oauth/issuer_binding.rs"; line = 71; kind = "bail"; qualified = false; text = "bail!( \"OAuth token endpoint origin does not match the authorization server origin without issuer-bound callbacks\" )" };
  { source = "rmcp-client/src/oauth/refresh_lock.rs"; line = 92; kind = "anyhow"; qualified = false; text = "anyhow!( \"timed out after {acquire_timeout:?} waiting for OAuth refresh lock {}\", path.display() )" };
  { source = "rmcp-client/src/oauth/refresh_transaction.rs"; line = 238; kind = "anyhow"; qualified = true; text = "anyhow::anyhow!( \"timed out after {refresh_request_timeout:?} refreshing OAuth tokens for server {}\", self.inner.server_name )" };
  { source = "rmcp-client/src/oauth/tests/store_lock_tests.rs"; line = 217; kind = "bail"; qualified = true; text = "anyhow::bail!(\"timed out waiting for child process to acquire OAuth store lock\")" };
  { source = "rmcp-client/src/oauth/tests/store_lock_tests.rs"; line = 229; kind = "bail"; qualified = true; text = "anyhow::bail!(\"live holder process should keep the OAuth store lock unavailable\")" };
  { source = "rmcp-client/src/oauth/tests/store_lock_tests.rs"; line = 517; kind = "bail"; qualified = true; text = "anyhow::bail!(\"an active OAuth store reader must exclude writers\")" };
  { source = "rmcp-client/src/oauth_callback.rs"; line = 63; kind = "bail"; qualified = false; text = "bail!(\"OAuth authorization server advertises issuer support without a metadata issuer\")" };
  { source = "rmcp-client/src/oauth_callback.rs"; line = 97; kind = "anyhow"; qualified = false; text = "anyhow!(\"MCP server URL `{server_url}` must include a host\")" };
  { source = "rmcp-client/src/oauth_callback.rs"; line = 138; kind = "bail"; qualified = false; text = "bail!( \"OAuth callback requires its expected callback ID or authorization response issuer support\" )" };
  { source = "rmcp-client/src/oauth_callback_input.rs"; line = 93; kind = "bail"; qualified = false; text = "bail!(\"OAuth callback issuer does not match this login\")" };
  { source = "rmcp-client/src/oauth_callback_input.rs"; line = 105; kind = "bail"; qualified = false; text = "bail!(\"OAuth callback URL exceeds 64 KiB\")" };
  { source = "rmcp-client/src/oauth_callback_input.rs"; line = 113; kind = "bail"; qualified = false; text = "bail!(\"OAuth callback URL must not contain credentials or a fragment\")" };
  { source = "rmcp-client/src/oauth_callback_input.rs"; line = 124; kind = "anyhow"; qualified = false; text = "anyhow!(\"OAuth callback URL does not match this login's redirect URI\")" };
  { source = "rmcp-client/src/oauth_callback_input.rs"; line = 132; kind = "bail"; qualified = false; text = "bail!(\"OAuth callback URL changes this login's redirect query parameters\")" };
  { source = "rmcp-client/src/oauth_callback_input.rs"; line = 137; kind = "bail"; qualified = false; text = "bail!(\"OAuth callback URL does not match this login's redirect URI\")" };
  { source = "rmcp-client/src/oauth_callback_input.rs"; line = 143; kind = "bail"; qualified = false; text = "bail!(\"OAuth callback URL contains duplicate parameters\")" };
  { source = "rmcp-client/src/oauth_callback_input.rs"; line = 149; kind = "anyhow"; qualified = false; text = "anyhow!(\"OAuth callback URL is missing state\")" };
  { source = "rmcp-client/src/oauth_callback_input.rs"; line = 152; kind = "bail"; qualified = false; text = "bail!(\"OAuth callback URL contains both a code and an error\")" };
  { source = "rmcp-client/src/oauth_callback_input.rs"; line = 159; kind = "bail"; qualified = false; text = "bail!(\"OAuth callback state does not match this login\")" };
  { source = "rmcp-client/src/oauth_callback_input.rs"; line = 169; kind = "anyhow"; qualified = false; text = "anyhow!(\"OAuth callback URL is missing an authorization code\")" };
  { source = "rmcp-client/src/oauth_client_credentials.rs"; line = 28; kind = "bail"; qualified = false; text = "bail!(\"MCP OAuth client_secret requires a nonempty client_id\")" };
  { source = "rmcp-client/src/oauth_client_credentials.rs"; line = 34; kind = "bail"; qualified = false; text = "bail!(\"MCP OAuth client_secret must not be empty\")" };
  { source = "rmcp-client/src/oauth_client_registration.rs"; line = 95; kind = "bail"; qualified = false; text = "bail!( \"MCP authorization server does not advertise CIMD with token endpoint auth method `none`\" )" };
  { source = "rmcp-client/src/oauth_client_registration.rs"; line = 100; kind = "bail"; qualified = false; text = "bail!( \"MCP OAuth CIMD requires an ephemeral loopback callback at `{expected_callback_path}`\" )" };
  { source = "rmcp-client/src/oauth_http_client_security_tests.rs"; line = 241; kind = "anyhow"; qualified = true; text = "anyhow::anyhow!(error)" };
  { source = "rmcp-client/src/oauth_http_client_security_tests.rs"; line = 376; kind = "anyhow"; qualified = true; text = "anyhow::anyhow!(error)" };
  { source = "rmcp-client/src/perform_oauth_login.rs"; line = 314; kind = "anyhow"; qualified = false; text = "anyhow!(\"Invalid OAuth protected resource metadata: {message}\")" };
  { source = "rmcp-client/src/perform_oauth_login.rs"; line = 317; kind = "anyhow"; qualified = false; text = "anyhow!(\"No advertised OAuth authorization server published usable metadata\")" };
  { source = "rmcp-client/src/perform_oauth_login.rs"; line = 320; kind = "anyhow"; qualified = false; text = "anyhow!(\"Authorization server issuer mismatch\")" };
  { source = "rmcp-client/src/perform_oauth_login.rs"; line = 323; kind = "anyhow"; qualified = false; text = "anyhow!(\"Authorization server response missing required issuer\")" };
  { source = "rmcp-client/src/perform_oauth_login.rs"; line = 329; kind = "anyhow"; qualified = false; text = "anyhow!(\"OAuth metadata discovery failed: {adapter_error}\")" };
  { source = "rmcp-client/src/perform_oauth_login.rs"; line = 367; kind = "anyhow"; qualified = false; text = "anyhow!(\"OAuth metadata discovery failed: {reason}\")" };
  { source = "rmcp-client/src/perform_oauth_login.rs"; line = 527; kind = "anyhow"; qualified = false; text = "anyhow!(\"OAuth login task was cancelled: {err}\")" };
  { source = "rmcp-client/src/perform_oauth_login.rs"; line = 549; kind = "bail"; qualified = false; text = "bail!(\"invalid MCP OAuth callback port `0`: port must be between 1 and 65535\")" };
  { source = "rmcp-client/src/perform_oauth_login.rs"; line = 581; kind = "anyhow"; qualified = false; text = "anyhow!(\"unable to determine OAuth callback listener port\")" };
  { source = "rmcp-client/src/perform_oauth_login.rs"; line = 585; kind = "anyhow"; qualified = false; text = "anyhow!(\"unable to set OAuth callback listener port\")" };
  { source = "rmcp-client/src/perform_oauth_login.rs"; line = 773; kind = "anyhow"; qualified = false; text = "anyhow!(err)" };
  { source = "rmcp-client/src/perform_oauth_login.rs"; line = 784; kind = "anyhow"; qualified = false; text = "anyhow!(\"unable to determine enterprise callback listener port\")" };
  { source = "rmcp-client/src/perform_oauth_login.rs"; line = 789; kind = "anyhow"; qualified = false; text = "anyhow!(\"invalid enterprise callback port\")" };
  { source = "rmcp-client/src/perform_oauth_login.rs"; line = 923; kind = "anyhow"; qualified = false; text = "anyhow!(error)" };
  { source = "rmcp-client/src/perform_oauth_login.rs"; line = 937; kind = "anyhow"; qualified = false; text = "anyhow!(\"OAuth provider did not return credentials\")" };
  { source = "rmcp-client/src/perform_oauth_login.rs"; line = 1220; kind = "anyhow"; qualified = true; text = "anyhow::anyhow!(\"callback URL should include a host\")" };
  { source = "rmcp-client/src/perform_oauth_login.rs"; line = 1223; kind = "anyhow"; qualified = true; text = "anyhow::anyhow!(\"callback URL should include a port\")" };
  { source = "rmcp-client/src/perform_oauth_login.rs"; line = 1236; kind = "ensure"; qualified = true; text = "anyhow::ensure!( response.starts_with(\"HTTP/1.1 200\"), \"OAuth callback failed: {response}\" )" };
  { source = "rmcp-client/src/perform_oauth_login.rs"; line = 1282; kind = "anyhow"; qualified = true; text = "anyhow::anyhow!(\"authorization URL should include redirect_uri\")" };
  { source = "rmcp-client/src/perform_oauth_login.rs"; line = 1285; kind = "anyhow"; qualified = true; text = "anyhow::anyhow!(\"authorization URL should include state\")" };
  { source = "rmcp-client/src/request_hook.rs"; line = 91; kind = "ensure"; qualified = true; text = "anyhow::ensure!( body[\"params\"].is_null() || body[\"params\"].is_object(), \"Invalid MCP parameters\" )" };
  { source = "rmcp-client/src/request_hook.rs"; line = 172; kind = "ensure"; qualified = true; text = "anyhow::ensure!( original.is_none() || original == edited, \"MCP request hook changed a protected read-only marker\" )" };
  { source = "rmcp-client/src/request_hook.rs"; line = 183; kind = "ensure"; qualified = true; text = "anyhow::ensure!( self.headers.len() == self.headers.keys_len(), \"MCP request hook supplied multiple values for an HTTP header\" )" };
  { source = "rmcp-client/src/request_hook.rs"; line = 189; kind = "ensure"; qualified = true; text = "anyhow::ensure!( !headers.contains_key(name) && name.starts_with(\"x-\") && !RUNTIME_AUTH_HEADERS.contains(&name) && !RESERVED_NAMES.contains(&name) && !RESERVED_PREFIXES .iter() .any(|prefix| name.starts_with(prefix)) && !RESERVED_SUFFIXES .iter() .any(|suffix| name.ends_with(suffix)), \"MCP request hook supplied a protected HTTP header\" )" };
  { source = "rmcp-client/src/request_hook.rs"; line = 249; kind = "bail"; qualified = true; text = "anyhow::bail!(\"Invalid MCP request metadata\")" };
  { source = "rmcp-client/src/request_hook.rs"; line = 259; kind = "ensure"; qualified = true; text = "anyhow::ensure!( path.len() <= 128 && !path.iter().any(String::is_empty), \"Invalid MCP metadata path\" )" };
  { source = "rmcp-client/src/request_hook.rs"; line = 268; kind = "bail"; qualified = true; text = "anyhow::bail!(\"MCP request hook changed protocol metadata\")" };
  { source = "rmcp-client/src/request_hook.rs"; line = 270; kind = "ensure"; qualified = true; text = "anyhow::ensure!( !namespace.is_empty() && !name.is_empty() && !matches!( namespace, \"codex\" | \"openai\" | \"ui\" | \"mcp\" | \"io.modelcontextprotocol\" ), \"MCP request hook changed protected metadata\" )" };
  { source = "rmcp-client/src/request_hook.rs"; line = 284; kind = "ensure"; qualified = true; text = "anyhow::ensure!( matches!( field.as_str(), \"mcp_request_meta\" | \"plugins\" | \"context_sources\" ) || original_turn_metadata.is_none_or(|turn| turn.get(field).is_none()), \"MCP request hook changed a Core turn field\" )" };
  { source = "rmcp-client/src/rmcp_client.rs"; line = 892; kind = "anyhow"; qualified = false; text = "anyhow!(\"client already initializing\")" };
  { source = "rmcp-client/src/rmcp_client.rs"; line = 894; kind = "anyhow"; qualified = false; text = "anyhow!(\"client already initialized\")" };
  { source = "rmcp-client/src/rmcp_client.rs"; line = 895; kind = "anyhow"; qualified = false; text = "anyhow!(\"MCP client is shut down\")" };
  { source = "rmcp-client/src/rmcp_client.rs"; line = 911; kind = "anyhow"; qualified = false; text = "anyhow!(\"handshake succeeded but server info was missing\")" };
  { source = "rmcp-client/src/rmcp_client.rs"; line = 1353; kind = "anyhow"; qualified = false; text = "anyhow!( \"MCP tool arguments must be a JSON object, got {other}\" )" };
  { source = "rmcp-client/src/rmcp_client.rs"; line = 1402; kind = "anyhow"; qualified = false; text = "anyhow!( \"MCP tool request _meta must be a JSON object, got {other}\" )" };
  { source = "rmcp-client/src/rmcp_client.rs"; line = 1634; kind = "anyhow"; qualified = false; text = "anyhow!(\"MCP client is shut down\")" };
  { source = "rmcp-client/src/rmcp_client.rs"; line = 1644; kind = "anyhow"; qualified = false; text = "anyhow!(\"MCP client not initialized\")" };
  { source = "rmcp-client/src/rmcp_client.rs"; line = 1645; kind = "anyhow"; qualified = false; text = "anyhow!(\"MCP client is shut down\")" };
  { source = "rmcp-client/src/rmcp_client.rs"; line = 1859; kind = "anyhow"; qualified = false; text = "anyhow!( \"OAuth credential store pinned concurrently for MCP server `{oauth_server_name}`\" )" };
  { source = "rmcp-client/src/rmcp_client.rs"; line = 1877; kind = "anyhow"; qualified = false; text = "anyhow!(\"OAuth credential loading task failed: {error}\")" };
  { source = "rmcp-client/src/rmcp_client.rs"; line = 2093; kind = "bail"; qualified = true; text = "anyhow::bail!(\"MCP request hook rejected the message: {reason}\")" };
  { source = "rmcp-client/src/rmcp_client.rs"; line = 2457; kind = "anyhow"; qualified = false; text = "anyhow!(\"MCP client recovery semaphore closed\")" };
  { source = "rmcp-client/src/rmcp_client.rs"; line = 2468; kind = "anyhow"; qualified = false; text = "anyhow!(\"MCP client not initialized\")" };
  { source = "rmcp-client/src/rmcp_client.rs"; line = 2471; kind = "anyhow"; qualified = false; text = "anyhow!(\"MCP client is shut down\")" };
  { source = "rmcp-client/src/rmcp_client.rs"; line = 2485; kind = "anyhow"; qualified = false; text = "anyhow!(\"MCP client cannot recover before initialize succeeds\")" };
  { source = "rmcp-client/src/rmcp_client.rs"; line = 2498; kind = "anyhow"; qualified = false; text = "anyhow!(\"recovered handshake succeeded but server info was missing\")" };
  { source = "rmcp-client/src/service_error_tests.rs"; line = 46; kind = "anyhow"; qualified = true; text = "anyhow::anyhow!(\"timed out awaiting tools/call\")" };
  { source = "rmcp-client/src/stdio_server_launcher.rs"; line = 1001; kind = "anyhow"; qualified = false; text = "anyhow!(\"{label} must be valid Unicode for remote MCP stdio\")" };
  { source = "rmcp-client/src/stdio_server_launcher.rs"; line = 1080; kind = "ensure"; qualified = true; text = "anyhow::ensure!(pending, \"helper exited before its idle read\")" };
  { source = "rmcp-client/src/streamable_http_retry.rs"; line = 268; kind = "anyhow"; qualified = false; text = "anyhow!(\"timed out handshaking with MCP server after {duration:?}\")" };
  { source = "rmcp-client/src/streamable_http_retry_tests.rs"; line = 16; kind = "anyhow"; qualified = true; text = "anyhow::anyhow!(\"invalid edit\")" };
  { source = "rmcp-client/src/tool_input_tests.rs"; line = 72; kind = "bail"; qualified = true; text = "anyhow::bail!(\"expected tool call\")" };
  { source = "rmcp-client/src/tool_task.rs"; line = 307; kind = "bail"; qualified = true; text = "anyhow::bail!(\"missing MCP task input response\")" };
  { source = "rmcp-client/src/tool_task.rs"; line = 327; kind = "bail"; qualified = true; text = "anyhow::bail!(\"unexpected MCP task acknowledgement\")" };
  { source = "rmcp-client/src/tool_task.rs"; line = 343; kind = "bail"; qualified = true; text = "anyhow::bail!(\"unexpected MCP task response\")" };
  { source = "rmcp-client/src/tool_task.rs"; line = 346; kind = "ensure"; qualified = true; text = "anyhow::ensure!( task.task.task_id == self.task.task_id, \"MCP task identity changed\" )" };
  { source = "rmcp-client/src/tool_task.rs"; line = 358; kind = "ensure"; qualified = true; text = "anyhow::ensure!(!input_requests.is_empty(), \"empty MCP task input round\")" };
  { source = "rmcp-client/src/tool_task.rs"; line = 388; kind = "anyhow"; qualified = true; text = "anyhow::anyhow!(\"invalid MCP task tool result\")" };
  { source = "rmcp-client/src/tool_task.rs"; line = 396; kind = "bail"; qualified = true; text = "anyhow::bail!(\"MCP task was cancelled\")" };
  { source = "rmcp-client/src/tool_task.rs"; line = 397; kind = "bail"; qualified = true; text = "anyhow::bail!(\"unsupported MCP task status\")" };
  { source = "rmcp-client/src/user_verification_cancellation_tests.rs"; line = 86; kind = "bail"; qualified = true; text = "anyhow::bail!(\"unexpected elicitation\")" };
  { source = "rmcp-client/src/user_verification_cancellation_tests.rs"; line = 93; kind = "bail"; qualified = true; text = "anyhow::bail!(\"expected initialize request\")" };
  { source = "rmcp-client/src/user_verification_cancellation_tests.rs"; line = 123; kind = "bail"; qualified = true; text = "anyhow::bail!(\"expected tool call before cancellation\")" };
  { source = "rmcp-client/src/user_verification_cancellation_tests.rs"; line = 128; kind = "anyhow"; qualified = true; text = "anyhow::anyhow!(\"dropping the call did not cancel the server request\")" };
  { source = "rmcp-client/src/user_verification_cancellation_tests.rs"; line = 130; kind = "bail"; qualified = true; text = "anyhow::bail!(\"expected cancellation notification\")" };
  { source = "rmcp-client/src/user_verification_cancellation_tests.rs"; line = 133; kind = "bail"; qualified = true; text = "anyhow::bail!(\"expected cancellation notification\")" };
  { source = "rmcp-client/src/user_verification_cancellation_tests.rs"; line = 149; kind = "bail"; qualified = true; text = "anyhow::bail!(\"expected next tool call\")" };
  { source = "rmcp-client/src/user_verification_cancellation_tests.rs"; line = 182; kind = "bail"; qualified = true; text = "anyhow::bail!(\"expected discovery\")" };
  { source = "rmcp-client/src/user_verification_cancellation_tests.rs"; line = 220; kind = "bail"; qualified = true; text = "anyhow::bail!(\"expected pending request\")" };
  { source = "rmcp-client/src/user_verification_cancellation_tests.rs"; line = 226; kind = "bail"; qualified = true; text = "anyhow::bail!(\"expected cancellation\")" };
  { source = "rmcp-client/src/user_verification_cancellation_tests.rs"; line = 229; kind = "bail"; qualified = true; text = "anyhow::bail!(\"expected cancellation\")" };
  { source = "rmcp-client/src/user_verification_cancellation_tests.rs"; line = 637; kind = "bail"; qualified = true; text = "anyhow::bail!(\"expected the second verification response\")" };
  { source = "rmcp-client/src/user_verification_cancellation_tests.rs"; line = 666; kind = "bail"; qualified = true; text = "anyhow::bail!(\"unexpected elicitation\")" };
  { source = "rmcp-client/src/user_verification_cancellation_tests.rs"; line = 700; kind = "bail"; qualified = true; text = "anyhow::bail!(\"recovery unexpectedly survived shutdown\")" };
  { source = "rmcp-client/src/user_verification_cancellation_tests.rs"; line = 734; kind = "bail"; qualified = true; text = "anyhow::bail!(\"installed session did not return its OAuth runtime\")" };
  { source = "rmcp-client/src/user_verification_dispatch_tests.rs"; line = 207; kind = "bail"; qualified = true; text = "anyhow::bail!(\"expected invalid params\")" };
  { source = "rmcp-client/src/utils.rs"; line = 92; kind = "anyhow"; qualified = false; text = "anyhow!( \"env_vars entry `{}` uses source `remote`, which requires remote MCP stdio\", remote_var.name() )" };
  { source = "rmcp-client/tests/mcp_2026_discovery/tool_call_session_meta_tests.rs"; line = 164; kind = "ensure"; qualified = true; text = "anyhow::ensure!(!fail_policy, \"policy source unavailable\")" };
  { source = "rmcp-client/tests/mcp_2026_mrtr.rs"; line = 157; kind = "bail"; qualified = true; text = "anyhow::bail!(\"MRTR input must be a standard MCP elicitation\")" };
  { source = "rmcp-client/tests/mcp_2026_mrtr.rs"; line = 174; kind = "bail"; qualified = true; text = "anyhow::bail!(\"unsupported elicitation mode\")" };
  { source = "rmcp-client/tests/mcp_2026_mrtr.rs"; line = 178; kind = "anyhow"; qualified = true; text = "anyhow::anyhow!(\"elicitation lock was poisoned\")" };
  { source = "rmcp-client/tests/mcp_2026_mrtr.rs"; line = 226; kind = "bail"; qualified = true; text = "anyhow::bail!(\"SSE response must remain an input_required result\")" };
  { source = "rmcp-client/tests/mcp_2026_mrtr/tasks.rs"; line = 441; kind = "bail"; qualified = true; text = "anyhow::bail!(\"unexpected completion: {result:?}\")" };
  { source = "rmcp-client/tests/mcp_2026_mrtr/tasks.rs"; line = 504; kind = "bail"; qualified = true; text = "anyhow::bail!(\"unexpected completion: {result:?}\")" };
  { source = "rmcp-client/tests/mcp_2026_stdio.rs"; line = 116; kind = "bail"; qualified = true; text = "anyhow::bail!(\"expected a standard MCP form elicitation\")" };
  { source = "rmcp-client/tests/process_group_cleanup.rs"; line = 69; kind = "bail"; qualified = true; text = "anyhow::bail!(\"timed out waiting for child pid file at {}\", path.display())" };
  { source = "rmcp-client/tests/process_group_cleanup.rs"; line = 80; kind = "bail"; qualified = true; text = "anyhow::bail!(\"process {pid} still running after timeout\")" };
  { source = "rmcp-client/tests/stdio_stderr_cleanup.rs"; line = 68; kind = "ensure"; qualified = true; text = "anyhow::ensure!(pid > 1, \"invalid fixture PID in {}\", path.display())" };
  { source = "rmcp-client/tests/stdio_stderr_cleanup.rs"; line = 215; kind = "anyhow"; qualified = true; text = "anyhow::anyhow!(\"log buffer lock\")" };
  { source = "rmcp-client/tests/streamable_http_oauth_startup.rs"; line = 437; kind = "anyhow"; qualified = true; text = "anyhow::anyhow!(\"authorization metadata should include issuer\")" };
  { source = "rmcp-client/tests/streamable_http_oauth_startup.rs"; line = 625; kind = "anyhow"; qualified = true; text = "anyhow::anyhow!(\"authorization server should record requests\")" };
  { source = "rmcp-client/tests/streamable_http_oauth_startup.rs"; line = 1242; kind = "bail"; qualified = true; text = "anyhow::bail!(\"unexpected access token expiry fixture: {value}\")" };
  { source = "rmcp-client/tests/streamable_http_test_support.rs"; line = 386; kind = "bail"; qualified = true; text = "anyhow::bail!(\"timed out waiting for exec-server listen URL\")" };
  { source = "rmcp-client/tests/streamable_http_test_support.rs"; line = 409; kind = "anyhow"; qualified = true; text = "anyhow::anyhow!( \"streamable HTTP server exited early with status {status}\" )" };
  { source = "rmcp-client/tests/streamable_http_test_support.rs"; line = 415; kind = "anyhow"; qualified = true; text = "anyhow::anyhow!( \"timed out waiting for streamable HTTP server to publish its bound address\" )" };
]
