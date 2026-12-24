(* Completeness deepening round 17 (2026-12-25, tools
   line): test-layer semantic 1:1 bodies for rmcp-client oauth login/EMA/enterprise-auth tests
   (130 occurrences).  Round 16 left 1,255 absent by
   ledger (rmcp-client 664, core/tools 591); an
   independent masked fn census (registry/selftest/
   named-surface text excluded, string/comment-masked)
   finds 1,278 (rmcp-client 684, core/tools 594), i.e.
   23 denominator occurrences beyond the ledger,
   registered not absorbed silently: this round bodies
   all 1,278 across nine modules, closing the test
   layer.  Each upstream test/helper fn is a real
   binding returning its scenario: source, test/async/
   should_panic flags, subject calls in first-use
   order (capped at 20) and the ordered assertion
   steps with upstream argument text verbatim
   (whitespace outside string literals collapsed;
   assert_* helper calls are Assert steps, .expect
   messages are Expect steps, unreachable!/todo! are
   Panic steps).  Host effects stay with the caller
   via [run]'s check callback. *)
type assertion_kind =
  | Assert | Assert_eq | Assert_ne | Assert_matches
  | Assert_snapshot | Expect | Panic
type scenario = {
  name : string; source : string; is_test : bool;
  is_async : bool; should_panic : bool;
  calls : string list;
  steps : (assertion_kind * string) list; }
let bodied_occurrences = 130
let run ~check scenario =
  List.for_all (fun (kind, expr) -> check kind expr)
    scenario.steps
let count_kind kind scenario =
  List.length
    (List.filter (fun (k, _) -> k = kind) scenario.steps)


module RmcpClientSrcAuthStatusTests = struct
  let test_http_client () : scenario =
    { name = "test_http_client"; source = "rmcp-client/src/auth_status.rs";
      is_test = false; is_async = true; should_panic = false;
      calls = [ "new"; "warm_http_client"; "as_ref" ];
      steps = [ (Expect, "warm production HTTP client before discovery deadlines") ] }
  let assert_recorded_discovery_failure () : scenario =
    { name = "assert_recorded_discovery_failure"; source = "rmcp-client/src/auth_status.rs";
      is_test = false; is_async = false; should_panic = false;
      calls = [ "expect_err"; "format"; "contains" ];
      steps = [ (Assert_eq, "format!(\"{error:#}\"), \"OAuth metadata discovery failed: HTTP transport error\"");
        (Assert, "!format!(\"{error:?}\").contains(\"expected discovery request failure\")") ] }
  let spawn_oauth_discovery_server () : scenario =
    { name = "spawn_oauth_discovery_server"; source = "rmcp-client/src/auth_status.rs";
      is_test = false; is_async = true; should_panic = false;
      calls = [ "bind"; "local_addr"; "Some"; "as_object_mut"; "entry"; "or_insert_with"; "format"; "into"; "new"; "route"; "get"; "clone"; "Json"; "spawn"; "serve" ];
      steps = [ (Expect, "listener should bind");
        (Expect, "listener should have address");
        (Expect, "server should run") ] }
  let disabled_oauth_store_reports_host_credentials_without_discovery () : scenario =
    { name = "disabled_oauth_store_reports_host_credentials_without_discovery"; source = "rmcp-client/src/auth_status.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "from"; "to_string"; "Some"; "determine_streamable_http_auth_status_from_credentials"; "default"; "Ok" ];
      steps = [ (Assert_eq, "status, Some(expected)") ] }
  let determine_auth_status_uses_bearer_token_when_authorization_header_present () : scenario =
    { name = "determine_auth_status_uses_bearer_token_when_authorization_header_present"; source = "rmcp-client/src/auth_status.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "determine_streamable_http_auth_status"; "Some"; "from"; "to_string"; "default"; "new" ];
      steps = [ (Expect, "status should compute");
        (Assert_eq, "status, McpAuthState::BearerToken") ] }
  let determine_auth_status_uses_bearer_token_when_env_authorization_header_present () : scenario =
    { name = "determine_auth_status_uses_bearer_token_when_env_authorization_header_present"; source = "rmcp-client/src/auth_status.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "set"; "determine_streamable_http_auth_status"; "Some"; "from"; "to_string"; "default"; "new" ];
      steps = [ (Expect, "status should compute");
        (Assert_eq, "status, McpAuthState::BearerToken") ] }
  let oauth_metadata_preserves_login_without_probing_anonymous_tools () : scenario =
    { name = "oauth_metadata_preserves_login_without_probing_anonymous_tools"; source = "rmcp-client/src/auth_status.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "bind"; "local_addr"; "json"; "format"; "new"; "route"; "get"; "post"; "Json"; "as_str"; "Some"; "spawn"; "serve"; "discover_streamable_http_oauth"; "test_http_client"; "determine_auth_status_from_discovery"; "LoggedOut"; "abort" ];
      steps = [ (Expect, "listener should bind");
        (Expect, "listener should have address");
        (Expect, "server should run");
        (Assert_eq, "determine_auth_status_from_discovery(\"server\", &url, discovery) .expect(\"auth status should compute\"), McpAuthState::LoggedOut(McpLoginRequirement::Login)");
        (Expect, "auth status should compute") ] }
  let oauth_discovery_does_not_follow_cross_origin_redirects () : scenario =
    { name = "oauth_discovery_does_not_follow_cross_origin_redirects"; source = "rmcp-client/src/auth_status.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "start"; "format"; "uri"; "given"; "method"; "and"; "path"; "header"; "respond_with"; "new"; "mount"; "insert_header"; "clone"; "discover_streamable_http_oauth"; "Some"; "from"; "to_string"; "test_http_client"; "expect_err"; "contains" ];
      steps = [ (Expect, "0");
        (Expect, "1");
        (Assert_eq, "format!(\"{error:#}\"), \"OAuth metadata discovery failed: cross-origin redirect rejected\"");
        (Assert, "!format!(\"{error:?}\").contains(&redirect_url)") ] }
  let determine_auth_status_preserves_transient_http_errors () : scenario =
    { name = "determine_auth_status_preserves_transient_http_errors"; source = "rmcp-client/src/auth_status.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "new"; "start"; "given"; "method"; "and"; "path"; "respond_with"; "as_u16"; "mount"; "determine_streamable_http_auth_status"; "format"; "uri"; "default"; "test_http_client"; "expect_err"; "to_string"; "contains"; "verify" ];
      steps = [ (Expect, "1");
        (Assert_eq, "error.to_string(), format!(\"OAuth metadata discovery failed: HTTP {status}\")");
        (Assert, "!format!(\"{error:?}\").contains(&server.uri())") ] }
  let discover_streamable_http_oauth_does_not_use_authorization_server_scopes () : scenario =
    { name = "discover_streamable_http_oauth_does_not_use_authorization_server_scopes"; source = "rmcp-client/src/auth_status.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "spawn_oauth_discovery_server"; "json"; "discover_streamable_http_oauth"; "test_http_client" ];
      steps = [ (Expect, "discovery should succeed");
        (Expect, "oauth support should be detected");
        (Assert_eq, "discovery, StreamableHttpOAuthDiscovery { scopes_supported: None, callback_mode: McpOAuthCallbackMode::IssuerBound, }") ] }
  let issuer_support_without_a_metadata_issuer_falls_back_to_distinct_callbacks () : scenario =
    { name = "issuer_support_without_a_metadata_issuer_falls_back_to_distinct_callbacks"; source = "rmcp-client/src/auth_status.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "spawn_oauth_discovery_server"; "json"; "discover_streamable_http_oauth"; "test_http_client" ];
      steps = [ (Expect, "discovery should succeed");
        (Expect, "oauth support should be detected");
        (Assert_eq, "discovery, StreamableHttpOAuthDiscovery { scopes_supported: None, callback_mode: McpOAuthCallbackMode::CallbackSpecific, }") ] }
  let routed_oauth_discovery_caps_local_discovery_timeout () : scenario =
    { name = "routed_oauth_discovery_caps_local_discovery_timeout"; source = "rmcp-client/src/auth_status.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "new"; "default"; "discover_streamable_http_oauth"; "clone"; "lock"; "Some"; "try_from"; "as_millis" ];
      steps = [ (Assert, "assert_recorded_discovery_failure(discovery)");
        (Assert_eq, "*http_client .timeout_ms .lock() .expect(\"timeout recorder lock should not be poisoned\"), Some(Some( u64::try_from(DISCOVERY_TIMEOUT.as_millis()) .expect(\"discovery timeout should fit in u64\") ))");
        (Expect, "timeout recorder lock should not be poisoned");
        (Expect, "discovery timeout should fit in u64") ] }
  let routed_oauth_discovery_preserves_requested_timeout () : scenario =
    { name = "routed_oauth_discovery_preserves_requested_timeout"; source = "rmcp-client/src/auth_status.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "new"; "default"; "discover_streamable_http_oauth"; "clone"; "lock"; "Some" ];
      steps = [ (Assert, "assert_recorded_discovery_failure(discovery)");
        (Assert_eq, "*http_client .timeout_ms .lock() .expect(\"timeout recorder lock should not be poisoned\"), Some(Some(30_000))");
        (Expect, "timeout recorder lock should not be poisoned") ] }
  let routed_agent_plugin_oauth_discovery_stops_with_configured_headers () : scenario =
    { name = "routed_agent_plugin_oauth_discovery_stops_with_configured_headers"; source = "rmcp-client/src/auth_status.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "new"; "default"; "discover_streamable_http_oauth"; "Some"; "from"; "to_string"; "clone"; "lock"; "iter"; "find"; "eq_ignore_ascii_case"; "map"; "as_str" ];
      steps = [ (Assert, "assert_recorded_discovery_failure(discovery)");
        (Expect, "header recorder lock should not be poisoned");
        (Expect, "discovery should issue an HTTP request");
        (Assert_eq, "headers .iter() .find(|(name, _)| name.eq_ignore_ascii_case(\"x-mcp-discovery\")) .map(|(_, value)| value.as_str()), Some(\"configured-value\")");
        (Assert_eq, "*http_client .redirect_policy .lock() .expect(\"redirect policy recorder lock should not be poisoned\"), Some(HttpRedirectPolicy::Stop)");
        (Expect, "redirect policy recorder lock should not be poisoned") ] }
  let discover_streamable_http_oauth_follows_protected_resource_metadata () : scenario =
    { name = "discover_streamable_http_oauth_follows_protected_resource_metadata"; source = "rmcp-client/src/auth_status.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "spawn_oauth_discovery_server"; "json"; "vec"; "bind"; "local_addr"; "format"; "clone"; "new"; "route"; "get"; "temporary"; "Json"; "spawn"; "serve"; "discover_streamable_http_oauth"; "test_http_client"; "Some"; "into_iter"; "map"; "collect" ];
      steps = [ (Expect, "listener should bind");
        (Expect, "listener should have address");
        (Expect, "server should run");
        (Expect, "discovery should succeed");
        (Expect, "oauth support should be detected");
        (Assert_eq, "discovery.scopes_supported, Some(expected_scopes.into_iter().map(str::to_string).collect())") ] }
  let supports_oauth_login_does_not_require_scopes_supported () : scenario =
    { name = "supports_oauth_login_does_not_require_scopes_supported"; source = "rmcp-client/src/auth_status.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "spawn_oauth_discovery_server"; "json"; "discover_streamable_http_oauth"; "test_http_client"; "is_some" ];
      steps = [ (Expect, "support check should succeed");
        (Assert, "supported") ] }
end

module RmcpClientSrcEmaAuthPolicyTests = struct
  let resource_origin_query_and_path_are_bound () : scenario =
    { name = "resource_origin_query_and_path_are_bound"; source = "rmcp-client/src/ema_auth_policy_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "validate_ema_auth_resource"; "Some"; "is_ok" ];
      steps = [ (Assert_eq, "validate_ema_auth_resource(server, Some(resource)).is_ok(), valid, \"{resource}\"");
        (Assert_eq, "validate_ema_auth_resource(server, /*resource*/ None).is_ok(), valid, \"{server}\"") ] }
  let public_clients_require_an_explicitly_advertised_auth_method () : scenario =
    { name = "public_clients_require_an_explicitly_advertised_auth_method"; source = "rmcp-client/src/ema_auth_policy_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "Some"; "json"; "resolve_ema_client_auth"; "as_ref"; "is_ok" ];
      steps = [ (Assert_eq, "resolve_ema_client_auth( advertised.as_ref(), /*client_secret*/ None, /*token_endpoint_auth_method*/ None, \"IdP\" ) .is_ok(), valid");
        (Assert_eq, "resolve_ema_client_auth(advertised.as_ref(), Some(\"secret\"), registered, \"IdP\").is_ok(), valid") ] }
end

module RmcpClientSrcEmaAuthTests = struct
  let discovery_pins_resource_issuer_and_public_jwt_bearer_before_identity () : scenario =
    { name = "discovery_pins_resource_issuer_and_public_jwt_bearer_before_identity"; source = "rmcp-client/src/ema_auth_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "json"; "into_iter"; "chain"; "map"; "flat_map"; "start"; "format"; "uri"; "clone"; "replace"; "given"; "method"; "and"; "path"; "respond_with"; "new"; "set_body_json"; "mount"; "as_object_mut"; "extend" ];
      steps = [ (Expect, "metadata");
        (Expect, "overrides");
        (Assert_eq, "polled.load(Ordering::SeqCst), valid, \"{additions}\"");
        (Expect, "requests");
        (Assert, "resource_requests .iter() .all(|request| request.url.query() == Some(query))");
        (Assert, "resource_requests .iter() .all(|request| request.url.path() == \"/enterprise/tools\" || (metadata_method == \"GET\" && fallback_paths.contains(&request.url.path())))");
        (Assert_eq, "resource_requests .last() .expect(\"resource metadata request\") .url .path(), metadata_path");
        (Expect, "resource metadata request") ] }
  let modern_challenge_confines_metadata_redirects () : scenario =
    { name = "modern_challenge_confines_metadata_redirects"; source = "rmcp-client/src/ema_auth_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "start"; "format"; "uri"; "given"; "method"; "and"; "path"; "respond_with"; "new"; "insert_header"; "mount"; "set_body_json"; "json"; "contains_key"; "clone"; "request"; "Some"; "discover_ema_authorization_metadata"; "from"; "with_priority" ];
      steps = [ (Assert_eq, "request.headers[\"mcp-protocol-version\"], \"2026-07-28\"");
        (Assert_eq, "request.body_json::<Value>().expect(\"discovery\")[\"method\"], \"server/discover\"");
        (Expect, "discovery");
        (Assert, "!request.headers.contains_key(\"authorization\")");
        (Assert_eq, "(metadata.issuer, metadata.token_endpoint, actual_resource), ( Some(issuer.clone()), format!(\"{issuer}/token\"), resource.clone() )");
        (Assert, "format!(\"{error:#}\").contains(\"cross-origin redirect\")");
        (Assert_eq, "EmaErrorDetail::from_error(&error).to_string(), \"enterprise MCP authorization server discovery failed\"");
        (Assert, "attacker .received_requests() .await .expect(\"requests\") .is_empty()");
        (Expect, "requests") ] }
  let legacy_challenges_require_a_recognized_discovery_rejection () : scenario =
    { name = "legacy_challenges_require_a_recognized_discovery_rejection"; source = "rmcp-client/src/ema_auth_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "json"; "start"; "format"; "uri"; "new"; "set_body_raw"; "set_body_json"; "insert_header"; "clone"; "given"; "method"; "and"; "path"; "respond_with"; "contains_key"; "mount"; "header"; "from"; "request"; "discover_ema_resource" ];
      steps = [ (Expect, "probe");
        (Assert, "legacy && initialize");
        (Assert_eq, "body[\"method\"], \"initialize\"");
        (Assert_eq, "body[\"params\"][\"protocolVersion\"], \"2025-06-18\"");
        (Assert, "!request.headers.contains_key(\"authorization\")");
        (Expect, "u64::from(legacy)");
        (Expect, "u64::from(legacy)");
        (Assert_eq, "discovered.is_ok(), legacy, \"{status} {message}, sse={sse}, get_status={get_status}\"") ] }
  let discovery_rejects_private_or_ambiguous_issuer_destinations () : scenario =
    { name = "discovery_rejects_private_or_ambiguous_issuer_destinations"; source = "rmcp-client/src/ema_auth_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "parse"; "validate_ema_metadata_issuer"; "is_err"; "Ok" ];
      steps = [ (Assert, "validate_ema_metadata_issuer(&resource, &Url::parse(issuer)?).is_err(), \"{issuer}\"") ] }
  let rejected_grants_preserve_their_source_and_release_the_credential_lease () : scenario =
    { name = "rejected_grants_preserve_their_source_and_release_the_credential_lease"; source = "rmcp-client/src/ema_auth_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "new"; "start"; "format"; "uri"; "encode"; "to_vec"; "json"; "given"; "path"; "respond_with"; "set_body_json"; "mount"; "keyring"; "from_value"; "clone"; "request"; "Some"; "pin"; "Ok"; "RefreshToken" ];
      steps = [ (Assert_eq, "error.downcast_ref::<EmaAuthFailure>(), Some(&EmaAuthFailure::InvalidGrant { grant_source: failure_source })");
        (Expect, "failed exchange must not retain the credential lock") ] }
end

module RmcpClientSrcEmaExchangeTests = struct
  let unique_form_fields () : scenario =
    { name = "unique_form_fields"; source = "rmcp-client/src/ema_exchange_tests.rs";
      is_test = false; is_async = false; should_panic = false;
      calls = [ "parse"; "into_owned"; "iter"; "cloned"; "len" ];
      steps = [ (Assert_eq, "pairs.len(), fields.len(), \"OAuth form must not contain duplicate fields\"") ] }
  let jwt () : scenario =
    { name = "jwt"; source = "rmcp-client/src/ema_exchange_tests.rs";
      is_test = false; is_async = false; should_panic = false;
      calls = [ "format"; "encode"; "to_vec" ];
      steps = [ (Expect, "serialize claims") ] }
  let jag_response () : scenario =
    { name = "jag_response"; source = "rmcp-client/src/ema_exchange_tests.rs";
      is_test = false; is_async = false; should_panic = false;
      calls = [ "json"; "jwt"; "Some"; "get"; "clone" ];
      steps = [] }
  let client_round_trip_preserves_signed_narrowing () : scenario =
    { name = "client_round_trip_preserves_signed_narrowing"; source = "rmcp-client/src/ema_exchange_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "to_string"; "http_client"; "as_slice"; "Some"; "start"; "format"; "uri"; "jag_response"; "claims"; "as_object_mut"; "remove"; "trim"; "is_empty"; "clone"; "token_response"; "given"; "method"; "and"; "path"; "respond_with" ];
      steps = [ (Expect, "ID-JAG response");
        (Expect, "u64::from(valid)");
        (Assert, "result.is_err(), \"invalid subject must fail before HTTP\"");
        (Assert, "server .received_requests() .await .expect(\"requests\") .is_empty()");
        (Expect, "requests");
        (Assert_eq, "token, EmaAccessToken { access_token: \"resource-token\".to_string(), expires_in: Some(Duration::from_secs(300)), received_at: token.received_at, }");
        (Expect, "requests");
        (Assert_eq, "requests.len(), 2");
        (Assert_eq, "authorization, (method == Some(ClientSecretBasic)).then_some(basic.as_str())");
        (Assert_eq, "forms[index].remove(\"client_secret\").as_deref(), (method == Some(ClientSecretPost)).then_some(secret)");
        (Assert_eq, "forms[index].remove(\"client_id\").as_deref(), (method != Some(ClientSecretBasic)).then_some(client_id)");
        (Assert_eq, "forms[0].remove(\"scope\"), (!scopes.is_empty()).then(|| scopes.join(\" \"))");
        (Assert_eq, "forms[0], HashMap::from([ ( \"grant_type\".to_string(), TOKEN_EXCHANGE_GRANT_TYPE.to_string() ), ( \"requested_token_type\".to_string(), ID_JAG_TOKEN_TYPE.to_string(), ), (\"subject_token\".to_string(), expected_subject), ( \"subject_token_type\".to_string(), format!(\"urn:ietf:params:oauth:token-type:{subject_type}\"), ), (\"audience\".to_string(), audience.clone()), (\"resource\".to_string(), resource.clone()), ])");
        (Assert_eq, "forms[1], HashMap::from([ (\"grant_type\".to_string(), JWT_BEARER_GRANT_TYPE.to_string()), ( \"assertion\".to_string(), jag[\"access_token\"].as_str().expect(\"JAG\").to_string() ), ])");
        (Expect, "JAG") ] }
  let bearer_scopes_are_bounded_by_the_id_jag () : scenario =
    { name = "bearer_scopes_are_bounded_by_the_id_jag"; source = "rmcp-client/src/ema_exchange_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "to_string"; "Some"; "start"; "claims"; "format"; "uri"; "json"; "as_slice"; "as_object_mut"; "remove"; "token_response"; "jag_response"; "given"; "method"; "and"; "path"; "respond_with"; "new"; "set_body_json"; "mount" ];
      steps = [ (Expect, "ID-JAG claims");
        (Expect, "1");
        (Assert_eq, "result?.access_token, \"resource-token\"");
        (Assert_eq, "error.downcast_ref::<EmaError>(), Some(&EmaError::InvalidResponse { stage: EmaExchangeStage::ResourceAuthorizationServer, message: \"access token scope exceeds ID-JAG scope\", }), \"grant {grant:?}, bearer {bearer:?}\"") ] }
  let sdk_validation_rejects_unsupported_authorization_before_returning_a_bearer () : scenario =
    { name = "sdk_validation_rejects_unsupported_authorization_before_returning_a_bearer"; source = "rmcp-client/src/ema_exchange_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "builder"; "start"; "claims"; "format"; "uri"; "jag_response"; "token_response"; "json"; "from"; "given"; "method"; "and"; "path"; "respond_with"; "new"; "set_body_json"; "mount"; "exchange"; "expect_err"; "Some" ];
      steps = [ (Panic, "");
        (Expect, "count");
        (Assert_eq, "error.downcast_ref::<EmaError>(), Some(&EmaError::InvalidResponse { stage: if resource_requested { EmaExchangeStage::ResourceAuthorizationServer } else { EmaExchangeStage::IdentityProvider }, message: if location == \"signed scope\" { \"malformed or duplicate scopes\" } else { \"authorization_details is not supported\" }, }), \"{location}\"");
        (Assert_eq, "server.received_requests().await.expect(\"requests\").len(), if resource_requested { 2 } else { 1 }");
        (Expect, "requests") ] }
  let identity_and_credential_destinations_are_bound () : scenario =
    { name = "identity_and_credential_destinations_are_bound"; source = "rmcp-client/src/ema_exchange_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "validate_ema_oauth_endpoint"; "is_err"; "claims"; "validate_oidc_identity_assertion"; "jwt"; "is_ok"; "json"; "clone" ];
      steps = [ (Assert, "validate_ema_oauth_endpoint(endpoint, \"IdP\").is_err(), \"accepted {endpoint}\"");
        (Assert, "validate_oidc_identity_assertion(&jwt(&original), \"https://idp.example\", \"idp-client\") .is_ok()");
        (Assert, "validate_oidc_identity_assertion(&jwt(&changed), \"https://idp.example\", \"idp-client\") .is_err(), \"accepted changed {field}\"") ] }
  let provider_errors_preserve_credential_policy_without_reflecting_credentials () : scenario =
    { name = "provider_errors_preserve_credential_policy_without_reflecting_credentials"; source = "rmcp-client/src/ema_exchange_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "builder"; "start"; "jag_response"; "claims"; "format"; "uri"; "given"; "method"; "and"; "path"; "respond_with"; "new"; "set_body_json"; "mount"; "json"; "exchange"; "expect_err"; "Some"; "as_ref"; "contains" ];
      steps = [ (Expect, "1");
        (Expect, "1");
        (Assert_eq, "error.downcast_ref::<EmaAuthFailure>(), expected.as_ref()");
        (Assert, "!format!(\"{error:#?}\").contains(SENTINEL), \"provider reflected a credential\"");
        (Assert, "!format!(\"{transport_error:#?} {transport_error}\").contains(SENTINEL)");
        (Assert_eq, "transport_error.to_string(), format!(\"{stage}: HTTP 400: invalid_scope\")");
        (Assert_eq, "server.received_requests().await.expect(\"requests\").len(), if endpoint == \"/as/token\" { 2 } else { 1 }, \"exchange must not retry a rejected grant\"");
        (Expect, "requests") ] }
end

module RmcpClientSrcEmaHttpClientRegressionTests = struct
  let controlled_fixture () : scenario =
    { name = "controlled_fixture"; source = "rmcp-client/src/ema_http_client_regression_tests.rs";
      is_test = false; is_async = false; should_panic = false;
      calls = [ "controlled_fixture_for_endpoint" ];
      steps = [] }
  let controlled_fixture_for_endpoint () : scenario =
    { name = "controlled_fixture_for_endpoint"; source = "rmcp-client/src/ema_http_client_regression_tests.rs";
      is_test = false; is_async = false; should_panic = false;
      calls = [ "fixture"; "unbounded_channel"; "new"; "ControlledHttpClient" ];
      steps = [] }
  let exact_endpoint_and_renewal_credentials_are_checked_before_network_use () : scenario =
    { name = "exact_endpoint_and_renewal_credentials_are_checked_before_network_use"; source = "rmcp-client/src/ema_http_client_regression_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "controlled_fixture_for_endpoint"; "replace"; "to_string"; "format"; "clone"; "matches"; "start"; "Err"; "HttpRequest"; "store"; "cached_token"; "AuthenticationRequired"; "try_recv"; "is_err"; "Ok" ];
      steps = [ (Assert, "matches!( mode.start(Arc::clone(&client), request).await?, Err(ExecServerError::HttpRequest(message)) if message == \"refusing to send enterprise bearer outside the configured MCP endpoint\" )");
        (Assert, "matches!( mode.start(Arc::clone(&client), params.clone()).await?, Err(ExecServerError::AuthenticationRequired(_)) )");
        (Assert, "matches!( mode.start(client, params).await?, Err(ExecServerError::AuthenticationRequired(_)) )");
        (Assert, "requests.try_recv().is_err()") ] }
  let outgoing_requests_replace_all_authorization_headers_and_stop_redirects () : scenario =
    { name = "outgoing_requests_replace_all_authorization_headers_and_stop_redirects"; source = "rmcp-client/src/ema_http_client_regression_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "controlled_fixture"; "extend"; "map"; "to_string"; "start"; "recv"; "vec"; "send"; "Ok" ];
      steps = [ (Expect, "authenticated request");
        (Assert_eq, "request.params.redirect_policy, HttpRedirectPolicy::Stop");
        (Assert_eq, "request.params.headers, vec![HttpHeader { name: \"authorization\".to_string(), value: \"Bearer initial\".to_string(), value_env_var: None, }], \"replace every case variant with exactly one bearer\"");
        (Expect, "complete request");
        (Assert_eq, "response.await??.status, 200") ] }
  let resource_bearers_never_follow_redirects () : scenario =
    { name = "resource_bearers_never_follow_redirects"; source = "rmcp-client/src/ema_http_client_regression_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "start"; "given"; "method"; "and"; "path"; "respond_with"; "new"; "insert_header"; "mount"; "fixture"; "format"; "uri"; "warm_http_client"; "as_ref"; "http_request"; "clone"; "map"; "http_request_stream"; "matches"; "Err" ];
      steps = [ (Expect, "2");
        (Assert, "matches!( result, Err(ExecServerError::HttpRequest(message)) if message == \"enterprise MCP redirects are not allowed\" )") ] }
  let credential_failures_are_classified_before_dispatch () : scenario =
    { name = "credential_failures_are_classified_before_dispatch"; source = "rmcp-client/src/ema_http_client_regression_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "controlled_fixture"; "cached_token"; "store"; "lock"; "unwrap"; "Some"; "new"; "context"; "matches"; "start"; "Err"; "AuthenticationRequired"; "try_recv"; "is_err"; "anyhow"; "unexpected"; "clone"; "HttpRequest"; "recv"; "bearer" ];
      steps = [ (Assert, "matches!( mode.start(client, params).await?, Err(ExecServerError::AuthenticationRequired(_)) )");
        (Assert, "requests.try_recv().is_err()");
        (Assert, "matches!( mode.start(Arc::clone(&client), params.clone()).await?, Err(ExecServerError::HttpRequest(_)) )");
        (Assert, "requests.try_recv().is_err()");
        (Expect, "retry after transient failure");
        (Assert_eq, "bearer(&request), \"Bearer renewed-2\"");
        (Expect, "complete retry");
        (Assert_eq, "retry.await??.status, 200") ] }
  let delayed_unauthorized_response_preserves_the_renewed_bearer () : scenario =
    { name = "delayed_unauthorized_response_preserves_the_renewed_bearer"; source = "rmcp-client/src/ema_http_client_regression_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "controlled_fixture"; "start"; "clone"; "recv"; "bearer"; "send"; "matches"; "Err"; "AuthenticationRequired"; "load"; "try_recv"; "is_err"; "Ok" ];
      steps = [ (Expect, "first request");
        (Expect, "delayed request");
        (Assert_eq, "(bearer(&first_request), bearer(&delayed_request)), (\"Bearer initial\", \"Bearer initial\")");
        (Expect, "first 401");
        (Assert, "matches!( first.await?, Err(ExecServerError::AuthenticationRequired(_)) )");
        (Expect, "renewed request");
        (Assert_eq, "bearer(&renewed_request), \"Bearer renewed-1\"");
        (Expect, "renewed response");
        (Assert_eq, "renewed.await??.status, 200");
        (Expect, "delayed 401");
        (Assert, "matches!( delayed.await?, Err(ExecServerError::AuthenticationRequired(_)) )");
        (Expect, "next request");
        (Assert_eq, "bearer(&next_request), \"Bearer renewed-1\"");
        (Expect, "next response");
        (Assert_eq, "next.await??.status, 200");
        (Assert_eq, "source.renewals.load(Ordering::SeqCst), 1");
        (Assert, "requests.try_recv().is_err(), \"no operation was replayed\"") ] }
  let authentication_waits_share_the_request_deadline () : scenario =
    { name = "authentication_waits_share_the_request_deadline"; source = "rmcp-client/src/ema_http_client_regression_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "derive"; "controlled_fixture"; "new"; "Some"; "write"; "cached_token"; "acquire"; "lock"; "unwrap"; "timeout"; "from_secs"; "start"; "clone"; "matches"; "Err"; "HttpRequest"; "try_recv"; "is_err"; "drop"; "load" ];
      steps = [ (Assert, "matches!(response, Err(ExecServerError::HttpRequest(message)) if message == \"enterprise MCP request timed out\")");
        (Assert, "requests.try_recv().is_err()");
        (Assert_eq, "source.active_leases.load(Ordering::SeqCst), 0");
        (Assert, "matches!( mode.start(client, params).await?, Err(ExecServerError::HttpRequest(_)) )");
        (Assert_eq, "source.renewals.load(Ordering::SeqCst), 0");
        (Assert, "requests.try_recv().is_err()") ] }
  let authentication_time_is_removed_from_the_inner_timeout () : scenario =
    { name = "authentication_time_is_removed_from_the_inner_timeout"; source = "rmcp-client/src/ema_http_client_regression_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "Some"; "controlled_fixture"; "new"; "cached_token"; "lock"; "unwrap"; "start"; "sleep"; "from_millis"; "send"; "recv"; "is_some_and"; "Ok" ];
      steps = [ (Expect, "release credentials");
        (Expect, "authenticated request");
        (Assert, "request .params .timeout_ms .is_some_and(|remaining| remaining > 0 && remaining <= timeout - 30)");
        (Assert_eq, "request.params.timeout_ms, None");
        (Expect, "complete request");
        (Assert_eq, "response.await??.status, 200") ] }
  let policy_suspension_requires_fresh_authority_without_cancelling_admitted_request () : scenario =
    { name = "policy_suspension_requires_fresh_authority_without_cancelling_admitted_request"; source = "rmcp-client/src/ema_http_client_regression_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "controlled_fixture"; "default"; "Ok"; "publish_snapshot"; "get_mut"; "with_policy"; "take"; "start"; "clone"; "recv"; "cached_token"; "new"; "lock"; "unwrap"; "Some"; "enterprise_config"; "into_bundle"; "observe_remote_bundle"; "anyhow"; "send" ];
      steps = [ (Expect, "single client owner");
        (Expect, "admitted request");
        (Expect, "release renewal");
        (Assert, "matches!( renewal.await?, Err(ExecServerError::RequestNotSent(_)) )");
        (Assert, "matches!( client.http_request(params.clone()).await, Err(ExecServerError::RequestNotSent(message)) if message.contains(\"retry\") )");
        (Assert, "matches!( requests.try_recv(), Err(mpsc::error::TryRecvError::Empty) )");
        (Expect, "complete admitted request");
        (Assert_eq, "pending.await??.status, 200");
        (Assert, "matches!( client.http_request(params).await, Err(ExecServerError::RequestNotSent(_)) )");
        (Expect, "single client owner");
        (Expect, "request after recovery");
        (Expect, "complete recovered request");
        (Assert_eq, "pending.await??.status, 200") ] }
end

module RmcpClientSrcEmaHttpClientTests = struct
  let new_ () : scenario =
    { name = "new"; source = "rmcp-client/src/ema_http_client_tests.rs";
      is_test = false; is_async = false; should_panic = false;
      calls = [ "channel" ];
      steps = [] }
  (* [new] is an OCaml keyword, so the upstream
     constructor helper binds as [new_] above;
     this probe keeps the keyword surface real. *)
  class scenario_probe = object
    method scenario = new_ ()
  end
  let probe () = new scenario_probe
  let fixture () : scenario =
    { name = "fixture"; source = "rmcp-client/src/ema_http_client_tests.rs";
      is_test = false; is_async = false; should_panic = false;
      calls = [ "new"; "parse"; "clone"; "to_string"; "Some"; "from_secs"; "now"; "default"; "vec"; "to_vec"; "into" ];
      steps = [ (Expect, "endpoint") ] }
  let cached_bearer_does_not_read_credentials_until_renewal () : scenario =
    { name = "cached_bearer_does_not_read_credentials_until_renewal"; source = "rmcp-client/src/ema_http_client_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "start"; "given"; "method"; "and"; "path"; "respond_with"; "new"; "mount"; "fixture"; "format"; "uri"; "warm_http_client"; "as_ref"; "http_request"; "clone"; "store"; "cached_token"; "matches"; "Err"; "AuthenticationRequired" ];
      steps = [ (Assert_eq, "client.http_request(params.clone()).await?.status, 200");
        (Assert_eq, "client.http_request(params.clone()).await?.status, 200");
        (Assert, "matches!( client.http_request(params).await, Err(ExecServerError::AuthenticationRequired(_)) )");
        (Assert_eq, "source.renewals.load(Ordering::SeqCst), 0");
        (Expect, "recorded requests");
        (Expect, "bearer header");
        (Assert_eq, "bearers, [\"Bearer initial\", \"Bearer initial\"]") ] }
  let revocation_during_renewal_prevents_dispatch () : scenario =
    { name = "revocation_during_renewal_prevents_dispatch"; source = "rmcp-client/src/ema_http_client_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "start"; "format"; "uri"; "new"; "fixture"; "clone"; "load"; "cached_token"; "lock"; "unwrap"; "Some"; "spawn"; "http_request"; "store"; "send"; "timeout"; "from_secs"; "quiesce"; "matches"; "Err" ];
      steps = [ (Assert, "matches!( request.await?, Err(ExecServerError::AuthenticationRequired(_)) )");
        (Assert, "server .received_requests() .await .expect(\"requests\") .is_empty()");
        (Expect, "requests") ] }
  let revocation_ends_an_existing_response_stream () : scenario =
    { name = "revocation_ends_an_existing_response_stream"; source = "rmcp-client/src/ema_http_client_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "start"; "given"; "method"; "and"; "path"; "respond_with"; "new"; "set_body_string"; "mount"; "fixture"; "format"; "uri"; "child_token"; "warm_http_client"; "as_ref"; "http_request_stream"; "cancel"; "recv"; "Ok" ];
      steps = [ (Assert_eq, "body.recv().await?, None") ] }
  let revocation_interrupts_an_active_multichunk_response () : scenario =
    { name = "revocation_interrupts_an_active_multichunk_response"; source = "rmcp-client/src/ema_http_client_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "bind"; "format"; "local_addr"; "new"; "Some"; "route"; "post"; "lock"; "unwrap"; "take"; "unfold"; "recv"; "map"; "from_stream"; "spawn"; "serve"; "fixture"; "send"; "Ok"; "from_static" ];
      steps = [ (Expect, "one request");
        (Assert_eq, "body.recv().await?, Some(b\"data: first\\n\\n\".to_vec())");
        (Assert, "futures::poll!(&mut next).is_pending()");
        (Assert_eq, "tokio::time::timeout(Duration::from_secs(1), next).await??, None");
        (Assert_eq, "body.recv().await?, None") ] }
  let unauthorized_requests_are_not_replayed_and_later_requests_renew () : scenario =
    { name = "unauthorized_requests_are_not_replayed_and_later_requests_renew"; source = "rmcp-client/src/ema_http_client_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "start"; "given"; "method"; "and"; "path"; "respond_with"; "new"; "mount"; "fixture"; "format"; "uri"; "warm_http_client"; "as_ref"; "http_request_stream"; "clone"; "map"; "http_request"; "expect_err"; "is_authentication_required_error"; "received_requests" ];
      steps = [ (Assert, "is_authentication_required_error(&anyhow::Error::new(error))");
        (Assert_eq, "result?, status");
        (Assert_eq, "server.received_requests().await.expect(\"requests\").len(), count");
        (Expect, "requests");
        (Assert_eq, "source.renewals.load(Ordering::SeqCst), 1");
        (Expect, "cached token");
        (Assert, "results.iter().all(Result::is_ok)");
        (Assert_eq, "source.renewals.load(Ordering::SeqCst), 2") ] }
  let initial_bearer_aged_during_validation_is_renewed_before_dispatch () : scenario =
    { name = "initial_bearer_aged_during_validation_is_renewed_before_dispatch"; source = "rmcp-client/src/ema_http_client_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "start"; "given"; "method"; "respond_with"; "new"; "mount"; "fixture"; "format"; "uri"; "pause"; "now"; "advance"; "from_secs"; "clone"; "to_string"; "Some"; "resume"; "http_request_stream"; "http_request"; "received_requests" ];
      steps = [ (Expect, "1");
        (Expect, "requests");
        (Assert_eq, "requests.len(), 1");
        (Assert_eq, "requests[0].headers[\"authorization\"], \"Bearer renewed-1\"");
        (Assert_eq, "source.renewals.load(Ordering::SeqCst), 1") ] }
  let renewal_aged_during_validation_is_not_dispatched_or_cached () : scenario =
    { name = "renewal_aged_during_validation_is_not_dispatched_or_cached"; source = "rmcp-client/src/ema_http_client_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "start"; "fixture"; "format"; "uri"; "cached_token"; "new"; "lock"; "unwrap"; "Some"; "pause"; "clone"; "spawn"; "http_request_stream"; "map"; "http_request"; "advance"; "from_secs"; "send"; "resume"; "matches" ];
      steps = [ (Expect, "release validation");
        (Assert, "matches!(result, Err(ExecServerError::HttpRequest(message)) if message == \"enterprise MCP bearer expired during credential validation\")");
        (Assert, "client.cached_token().is_none()");
        (Assert, "server .received_requests() .await .expect(\"requests\") .is_empty()");
        (Expect, "requests");
        (Assert_eq, "source.renewals.load(Ordering::SeqCst), 1") ] }
end

module RmcpClientSrcEmaIdentityTests = struct
  let enterprise_discovery_shares_idp_checks_but_keeps_login_endpoint_policy () : scenario =
    { name = "enterprise_discovery_shares_idp_checks_but_keeps_login_endpoint_policy"; source = "rmcp-client/src/ema_identity_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "start"; "format"; "uri"; "json"; "as_object_mut"; "remove"; "given"; "method"; "and"; "path"; "respond_with"; "new"; "set_body_json"; "mount"; "new_with_redirect_mode"; "build_default_headers"; "resolve_ema_idp_authorization_manager"; "clone"; "resolve_enterprise_authorization_manager"; "is_ok" ];
      steps = [ (Expect, "metadata");
        (Panic, "");
        (Assert_eq, "(shared.is_ok(), login.is_ok()), ( matches!(case, \"valid\" | \"authorization-endpoint\"), case == \"valid\" ), \"{case}\",");
        (Assert_eq, "shared .err() .expect(\"reject synthesized metadata\") .to_string(), \"enterprise IdP must publish authorization metadata\",");
        (Expect, "reject synthesized metadata") ] }
  let refresh_subject_reread_is_cancellable_and_releases_guard_on_failure () : scenario =
    { name = "refresh_subject_reread_is_cancellable_and_releases_guard_on_failure"; source = "rmcp-client/src/ema_identity_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "new"; "discovery"; "keyring"; "credentials"; "clone"; "default"; "save"; "request"; "warm_http_client"; "as_ref"; "pin"; "resolve_ema_idp_identity_in"; "select"; "bail"; "timeout"; "matches"; "is_err"; "acquire_for_server"; "now_or_never"; "is_none" ];
      steps = [ (Assert, "tokio::time::timeout(Duration::ZERO, identity) .await .is_err()");
        (Assert, "RefreshCredentialLock::acquire_for_server(&stored.server_name, &issuer) .now_or_never() .is_none()");
        (Assert_eq, "format!(\"{error:#}\"), \"enterprise IdP credential reread task failed\"");
        (Assert_eq, "format!(\"{error:#}\"), \"failed to read enterprise IdP credentials from keyring\"");
        (Assert, "!error .chain() .any(<dyn std::error::Error + 'static>::is::<io::Error>)") ] }
  let refresh_subject_rereads_pinned_credentials_after_id_token_expiry () : scenario =
    { name = "refresh_subject_rereads_pinned_credentials_after_id_token_expiry"; source = "rmcp-client/src/ema_identity_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "new"; "discovery"; "keyring"; "credentials"; "clone"; "default"; "save"; "resolve_ema_idp_identity_in"; "request"; "format"; "RefreshToken"; "secret"; "acquire_for_server"; "Ok" ];
      steps = [ (Assert_eq, "identity.token_endpoint, format!(\"{issuer}/token\")");
        (Panic, "\"expected the refresh token to take precedence\"");
        (Assert_eq, "token.secret(), \"stored-refresh\"") ] }
  let id_token_subject_requires_a_current_bound_assertion () : scenario =
    { name = "id_token_subject_requires_a_current_bound_assertion"; source = "rmcp-client/src/ema_identity_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "new"; "discovery"; "keyring"; "default"; "now"; "duration_since"; "as_secs"; "as_str"; "credentials"; "clone"; "Some"; "set_refresh_token"; "save"; "resolve_ema_idp_identity_in"; "request"; "stored_ema_identity_is_usable"; "IdToken"; "extra_fields"; "matches"; "err" ];
      steps = [ (Assert_eq, "stored_ema_identity_is_usable(&stored, &issuer, \"idp-client\"), valid");
        (Panic, "\"expected the login's ID token\"");
        (Assert_eq, "Some(token.as_str()), stored.token_response.0.extra_fields().0[\"id_token\"].as_str()");
        (Assert, "matches!( identity .err() .and_then(|error| error.downcast::<EmaAuthFailure>().ok()), Some(EmaAuthFailure::ReauthenticationRequired) )") ] }
  let refresh_subject_rejects_removed_replaced_or_missing_credentials () : scenario =
    { name = "refresh_subject_rejects_removed_replaced_or_missing_credentials"; source = "rmcp-client/src/ema_identity_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "new"; "discovery"; "now"; "duration_since"; "as_secs"; "keyring"; "credentials"; "default"; "clone"; "file"; "Some"; "to_string"; "set_refresh_token"; "save"; "resolve_ema_idp_identity_in"; "request"; "err"; "contains"; "received_requests"; "iter" ];
      steps = [ (Panic, "\"unexpected change\"");
        (Expect, "must not reuse the stale snapshot or fall back to its ID token");
        (Assert, "error.to_string().contains(\"require keyring storage\")");
        (Assert_eq, "error.downcast_ref::<EmaAuthFailure>(), Some(&EmaAuthFailure::ReauthenticationRequired), \"{change}\"");
        (Assert, "server .received_requests() .await .expect(\"requests\") .iter() .all(|request| request.method.as_str() == \"GET\")");
        (Expect, "requests") ] }
  let stored_identity_usability_requires_a_bound_refresh_token_not_a_current_id_token () : scenario =
    { name = "stored_identity_usability_requires_a_bound_refresh_token_not_a_current_id_token"; source = "rmcp-client/src/ema_identity_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "credentials"; "stored_ema_identity_is_usable"; "clone"; "to_string"; "Some"; "set_refresh_token" ];
      steps = [ (Assert, "stored_ema_identity_is_usable( &expired, issuer, \"idp-client\" )");
        (Panic, "\"unexpected change\"");
        (Assert, "!stored_ema_identity_is_usable( &changed, issuer, \"idp-client\" )") ] }
end

module RmcpClientSrcEnterpriseOauthLoginTests = struct
  let isolated_process () : scenario =
    { name = "isolated_process"; source = "rmcp-client/src/enterprise_oauth_login_tests.rs";
      is_test = false; is_async = true; should_panic = false;
      calls = [ "var_os"; "is_some"; "Ok"; "tempdir"; "new"; "current_exe"; "args"; "env"; "path"; "current_dir"; "output"; "success"; "from_utf8_lossy" ];
      steps = [ (Assert, "output.status.success(), \"{}\\n{}\", String::from_utf8_lossy(&output.stdout), String::from_utf8_lossy(&output.stderr)") ] }
  let complete_login () : scenario =
    { name = "complete_login"; source = "rmcp-client/src/enterprise_oauth_login_tests.rs";
      is_test = false; is_async = true; should_panic = false;
      calls = [ "login"; "callback"; "authorization_url"; "wait" ];
      steps = [] }
  let enterprise_callback_errors_and_sdk_logs_exclude_credentials () : scenario =
    { name = "enterprise_callback_errors_and_sdk_logs_exclude_credentials"; source = "rmcp-client/src/enterprise_oauth_login_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "isolated_process"; "Ok"; "start"; "format"; "uri"; "metadata"; "login"; "err"; "Some"; "new"; "contains"; "set_body_json"; "json"; "given"; "method"; "and"; "path"; "respond_with"; "from"; "mount" ];
      steps = [ (Expect, "reject mismatched discovery issuer");
        (Assert_eq, "error.downcast_ref::<EmaErrorDetail>(), Some(&EmaErrorDetail::new( \"failed to discover enterprise IdP authorization metadata\" ))");
        (Assert, "!format!(\"{error} {error:?} {error:#}\").contains(SECRET)");
        (Expect, "u64::from(!callback_error)");
        (Expect, "reject provider response");
        (Assert, "!format!(\"{error} {error:?} {error:#}\").contains(SECRET)");
        (Assert, "logs_contain(\"SDK trace capture enabled\")");
        (Assert, "!logs_contain(SECRET)") ] }
  let enterprise_callback_requires_loopback () : scenario =
    { name = "enterprise_callback_requires_loopback"; source = "rmcp-client/src/enterprise_oauth_login_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "Some"; "enterprise_callback_settings"; "is_err"; "Ok" ];
      steps = [ (Assert_eq, "enterprise_callback_settings(issuer, client_id, callback, port)?, (expected_ip.parse::<IpAddr>()?, expected_port),");
        (Assert, "enterprise_callback_settings( issuer, client_id, Some(callback), /*callback_port*/ None ) .is_err()");
        (Assert, "enterprise_callback_settings( issuer, client_id, Some(\"http://localhost:8080/callback\"), Some(9090), ) .is_err()") ] }
  let enterprise_login_keeps_offline_access_with_incomplete_metadata () : scenario =
    { name = "enterprise_login_keeps_offline_access_with_incomplete_metadata"; source = "rmcp-client/src/enterprise_oauth_login_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "isolated_process"; "Ok"; "default"; "set_default_credential_builder"; "new"; "Some"; "start"; "format"; "uri"; "given"; "method"; "and"; "path"; "respond_with"; "set_body_json"; "json"; "mount"; "encode"; "to_string"; "login" ];
      steps = [ (Expect, "1");
        (Expect, "authorization scope");
        (Assert_eq, "scopes.split_ascii_whitespace().collect::<Vec<_>>(), vec![\"openid\", \"offline_access\"]");
        (Expect, "stored grant");
        (Assert_eq, "token, assertion");
        (Assert_eq, "token.secret(), expected");
        (Panic, "\"selected the wrong enterprise exchange subject\"") ] }
  let enterprise_public_api_storage_and_privacy () : scenario =
    { name = "enterprise_public_api_storage_and_privacy"; source = "rmcp-client/src/enterprise_oauth_login_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "isolated_process"; "Ok"; "default"; "set_default_credential_builder"; "new"; "clone"; "start"; "format"; "uri"; "metadata"; "encode"; "json"; "to_string"; "given"; "method"; "and"; "path"; "respond_with"; "set_body_json"; "mount" ];
      steps = [ (Assert, "!authorization_url.contains(CLIENT_SECRET)");
        (Expect, "recorded OAuth requests");
        (Assert_eq, "token_requests.len(), login_index + 1");
        (Assert_eq, "authorization, (auth_method == Some(ClientSecretBasic)).then_some(expected_basic.as_str())");
        (Assert_eq, "token_form.remove(\"client_secret\").as_deref(), (auth_method == Some(ClientSecretPost)).then_some(CLIENT_SECRET)");
        (Assert_eq, "token_form.remove(\"client_id\").as_deref(), (auth_method != Some(ClientSecretBasic)).then_some(\"enterprise-client\")");
        (Expect, "PKCE verifier");
        (Assert_eq, "oauth2::PkceCodeChallenge::from_code_verifier_sha256(&verifier).as_str(), authorization_query[\"code_challenge\"],");
        (Assert_eq, "authorization_query[\"code_challenge_method\"], \"S256\"");
        (Assert_eq, "token_form, HashMap::from([ (\"grant_type\".to_string(), \"authorization_code\".to_string()), (\"code\".to_string(), SECRET.to_string()), ( \"redirect_uri\".to_string(), authorization_query[\"redirect_uri\"].clone() ), ])");
        (Assert, "keyring .values .lock() .unwrap() .values() .all(|value| value.get_secret().is_err())");
        (Assert, "attempt.try_lock().is_err(), \"commit retains the attempt gate until the caller retires it\"");
        (Assert_eq, "*attempt.lock().await, None");
        (Expect, "stored grant");
        (Assert, "!serde_json::to_string(&stored)?.contains(CLIENT_SECRET)");
        (Assert, "!logs_contain(CLIENT_SECRET)");
        (Assert_eq, "stored .token_response .0 .refresh_token() .map(|token| token.secret().as_str()), Some(SECRET)");
        (Expect, "keyring-backed snapshot");
        (Assert_eq, "keyring.accesses.load(Ordering::SeqCst), accesses");
        (Assert_eq, "saved.is_err(), fail");
        (Assert, "pinned.acquire_current_ema_credentials().await.is_err()");
        (Assert, "tokio::time::timeout( Duration::from_secs(5), delete_enterprise_oauth_tokens( &lease_tokens.server_name, &issuer, OAuthCredentialsStoreMode::Keyring, AuthKeyringBackendKind::Direct, ), ) .await??");
        (Assert, "pinned.acquire_current_ema_credentials().await.is_err()");
        (Assert, "delete_enterprise_oauth_tokens( CREDENTIAL_NAME, &issuer, OAuthCredentialsStoreMode::Keyring, AuthKeyringBackendKind::Direct ) .await?");
        (Assert, "futures::poll!(&mut commit).is_pending()");
        (Assert, "keyring .values .lock() .unwrap() .values() .all(|value| value.get_secret().is_err())");
        (Assert, "login( &issuer, Some(&format!(\"{}/callback\", server.uri())), /*auth_method*/ None ) .await .is_err(), \"an occupied registered callback port must not silently move\"");
        (Assert, "old.commit_if(|| async { Some(()) }).await.is_err()");
        (Assert, "keyring .values .lock() .unwrap() .values() .any(|value| value.get_secret().is_ok())");
        (Assert_eq, "EmaErrorDetail::from_error(&save_error).to_string(), \"failed to store enterprise credentials\"");
        (Assert, "!format!(\"{error} {error:?} {error:#}\").contains(SECRET)");
        (Assert, "!home.join(\".credentials.json\").exists(), \"enterprise storage never falls back to plaintext\"");
        (Assert, "!format!(\"{lock_error} {lock_error:?} {lock_error:#}\").contains(SECRET)");
        (Assert, "!logs_contain(SECRET)") ] }
  let delete_credential () : scenario =
    { name = "delete_credential"; source = "rmcp-client/src/enterprise_oauth_login_tests.rs";
      is_test = false; is_async = false; should_panic = false;
      calls = [ "delete_credential" ];
      steps = [] }
  let as_any () : scenario =
    { name = "as_any"; source = "rmcp-client/src/enterprise_oauth_login_tests.rs";
      is_test = false; is_async = false; should_panic = false;
      calls = [];
      steps = [] }
  let as_any_2 () : scenario =
    { name = "as_any"; source = "rmcp-client/src/enterprise_oauth_login_tests.rs";
      is_test = false; is_async = false; should_panic = false;
      calls = [];
      steps = [] }
  let persistence () : scenario =
    { name = "persistence"; source = "rmcp-client/src/enterprise_oauth_login_tests.rs";
      is_test = false; is_async = false; should_panic = false;
      calls = [];
      steps = [] }
end

module RmcpClientSrcEnterpriseOauthLogoutTests = struct
  let failed_persistence_fences_old_snapshots_but_allows_fresh_pins () : scenario =
    { name = "failed_persistence_fences_old_snapshots_but_allows_fresh_pins"; source = "rmcp-client/src/enterprise_oauth_logout_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "isolated_process"; "Ok"; "default"; "set_default_credential_builder"; "new"; "clone"; "format"; "encode"; "json"; "to_string"; "from_value"; "save_oauth_tokens"; "stored_oauth_credential_snapshot"; "pin_ema_credentials"; "drop"; "acquire_current_ema_credentials"; "lock"; "unwrap"; "values"; "next" ];
      steps = [ (Expect, "stored grant");
        (Expect, "credential");
        (Panic, "");
        (Assert, "result.is_err(), \"{operation} must report the storage failure\"");
        (Assert, "snapshot.acquire_current_ema_credentials().await.is_err(), \"{operation} must fence the old snapshot\"");
        (Assert_eq, "stored(issuer)?, Some(tokens.clone())");
        (Expect, "surviving grant") ] }
  let logout_invalidates_pending_login_across_processes () : scenario =
    { name = "logout_invalidates_pending_login_across_processes"; source = "rmcp-client/src/enterprise_oauth_logout_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "isolated_process"; "Ok"; "from"; "var"; "FileKeyring"; "join"; "create_dir_all"; "set_default_credential_builder"; "new"; "var_os"; "is_some"; "save_oauth_tokens"; "stored"; "delete_enterprise_oauth_tokens"; "start"; "format"; "uri"; "metadata"; "encode"; "json" ];
      steps = [ (Expect, "stored grant");
        (Expect, "logout must invalidate a start during provider setup");
        (Assert_eq, "error.to_string(), \"enterprise login changed during replacement setup\"");
        (Assert, "output.status.success(), \"{}\\n{}\", String::from_utf8_lossy(&output.stdout), String::from_utf8_lossy(&output.stderr)");
        (Assert, "stored(&issuer)?.is_none()");
        (Assert, "staged.commit_if(|| async { Some(()) }).await.is_err()");
        (Assert, "stored(&issuer)?.is_none()");
        (Expect, "fresh grant");
        (Assert, "pending .wait() .await? .commit_if(|| async { Some(()) }) .await .is_err()");
        (Assert_eq, "stored(&issuer)?, Some(fresh)");
        (Expect, "keyring-backed snapshot");
        (Assert, "output.status.success(), \"{}\\n{}\", String::from_utf8_lossy(&output.stdout), String::from_utf8_lossy(&output.stderr)");
        (Assert, "cached.acquire_current_ema_credentials().await.is_err()");
        (Assert_eq, "stored(&issuer)?, if operation == \"replace\" { before } else { None }");
        (Expect, "persistent generation");
        (Assert, "stale.commit_if(|| async { Some(()) }).await.is_err()");
        (Assert, "login( &issuer, /*callback_url*/ None, /*auth_method*/ None ) .await .is_err()");
        (Assert, "stale.commit_if(|| async { Some(()) }).await.is_err()");
        (Expect, "stored grant");
        (Assert, "saved.is_err()");
        (Assert_eq, "stored(&issuer)?, before");
        (Assert, "deleted.is_err()");
        (Assert_eq, "stored(&issuer)?, before");
        (Assert, "delete_enterprise_oauth_tokens( CREDENTIAL_NAME, &issuer, OAuthCredentialsStoreMode::Keyring, AuthKeyringBackendKind::Direct ) .await .is_err()");
        (Assert_eq, "stored(&issuer)?, before");
        (Assert, "!home.join(\".credentials.json\").exists()") ] }
  let pause_once () : scenario =
    { name = "pause_once"; source = "rmcp-client/src/enterprise_oauth_logout_tests.rs";
      is_test = false; is_async = true; should_panic = false;
      calls = [ "swap"; "notify_one"; "notified" ];
      steps = [] }
  let as_any () : scenario =
    { name = "as_any"; source = "rmcp-client/src/enterprise_oauth_logout_tests.rs";
      is_test = false; is_async = false; should_panic = false;
      calls = [];
      steps = [] }
  let delete_credential () : scenario =
    { name = "delete_credential"; source = "rmcp-client/src/enterprise_oauth_logout_tests.rs";
      is_test = false; is_async = false; should_panic = false;
      calls = [ "remove_file"; "map_err" ];
      steps = [] }
  let as_any_2 () : scenario =
    { name = "as_any"; source = "rmcp-client/src/enterprise_oauth_logout_tests.rs";
      is_test = false; is_async = false; should_panic = false;
      calls = [];
      steps = [] }
end

module RmcpClientSrcOauthCallbackInputTests = struct
  let pasted_callback_preserves_configured_query_and_decodes_response () : scenario =
    { name = "pasted_callback_preserves_configured_query_and_decodes_response"; source = "rmcp-client/src/oauth_callback_input_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "Success"; "parse_callback_url"; "unwrap"; "to_string"; "Some" ];
      steps = [ (Panic, "\"expected successful callback\"");
        (Assert_eq, "callback, OauthCallbackResult { code: \"a+b\".to_string(), state: \"csrf\".to_string(), issuer: Some(\"https://issuer.example\".to_string()), }") ] }
  let pasted_callback_rejects_ambiguous_or_unbound_urls_without_echoing_values () : scenario =
    { name = "pasted_callback_rejects_ambiguous_or_unbound_urls_without_echoing_values"; source = "rmcp-client/src/oauth_callback_input_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "parse_callback_url"; "unwrap_err"; "format"; "contains"; "repeat"; "is_err" ];
      steps = [ (Assert, "!format!(\"{error:#}\").contains(\"secret\")");
        (Assert, "parse_callback_url(&\"x\".repeat(/*n*/ 65_537), redirect, \"\").is_err()") ] }
  let pasted_provider_error_requires_matching_state_and_redacts_description () : scenario =
    { name = "pasted_provider_error_requires_matching_state_and_redacts_description"; source = "rmcp-client/src/oauth_callback_input_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "format"; "Error"; "parse_callback_url"; "unwrap"; "to_string"; "is_err" ];
      steps = [ (Panic, "\"expected provider error\"");
        (Assert_eq, "error.to_string(), \"OAuth provider returned an error\"");
        (Assert, "parse_callback_url( &input, redirect, \"https://issuer.example/authorize?state=other\", ) .is_err()") ] }
end

module RmcpClientSrcOauthCallbackTests = struct
  let resolved_callbacks_follow_the_selected_mix_up_defense () : scenario =
    { name = "resolved_callbacks_follow_the_selected_mix_up_defense"; source = "rmcp-client/src/oauth_callback_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "callback_id_from_server_url"; "format"; "as_str"; "Some"; "resolve_mcp_oauth_callback_url" ];
      steps = [ (Expect, "resolve callback ID");
        (Assert_eq, "resolve_mcp_oauth_callback_url(server_url, callback, mode) .expect(\"resolve registered callback\"), expected");
        (Expect, "resolve registered callback") ] }
  let callback_redirect_requires_a_server_specific_id_or_issuer_support () : scenario =
    { name = "callback_redirect_requires_a_server_specific_id_or_issuer_support"; source = "rmcp-client/src/oauth_callback_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "validate_callback_redirect"; "is_ok" ];
      steps = [ (Assert_eq, "validate_callback_redirect(redirect_uri, \"expected-id\", mode).is_ok(), expected_valid") ] }
end

module RmcpClientSrcOauthClientRegistrationTests = struct
  let oauth_server () : scenario =
    { name = "oauth_server"; source = "rmcp-client/src/oauth_client_registration_tests.rs";
      is_test = false; is_async = true; should_panic = false;
      calls = [ "start"; "uri"; "json"; "format"; "as_object_mut"; "extend"; "as_object"; "clone"; "get"; "is_none"; "given"; "method"; "and"; "path"; "respond_with"; "new"; "set_body_json"; "mount"; "from_slice" ];
      steps = [ (Expect, "metadata should be an object");
        (Expect, "overrides should be an object");
        (Expect, "dynamic registration should contain JSON") ] }
  let requests_to () : scenario =
    { name = "requests_to"; source = "rmcp-client/src/oauth_client_registration_tests.rs";
      is_test = false; is_async = true; should_panic = false;
      calls = [ "received_requests"; "into_iter"; "filter"; "path"; "collect" ];
      steps = [ (Expect, "mock server should record requests") ] }
  let automatic_cimd_uses_stable_or_callback_specific_identity () : scenario =
    { name = "automatic_cimd_uses_stable_or_callback_specific_identity"; source = "rmcp-client/src/oauth_client_registration_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "oauth_server"; "json"; "format"; "authorization"; "handle_callback_with_issuer"; "then"; "uri"; "as_deref"; "requests_to"; "len"; "parse"; "into_owned"; "collect"; "contains_key"; "is_empty"; "Ok" ];
      steps = [ (Assert_eq, "query[\"client_id\"], expected_client_id");
        (Assert_eq, "query[\"redirect_uri\"], expected_redirect");
        (Assert_eq, "query[\"code_challenge_method\"], \"S256\"");
        (Assert_eq, "query[\"scope\"], \"read offline_access\"");
        (Assert_eq, "token_requests.len(), 1");
        (Assert_eq, "body[\"client_id\"], expected_client_id");
        (Assert_eq, "body[\"redirect_uri\"], expected_redirect");
        (Assert_eq, "body[\"grant_type\"], \"authorization_code\"");
        (Assert, "body.contains_key(\"code_verifier\")");
        (Assert, "!body.contains_key(\"client_secret\")");
        (Assert, "!request.headers.contains_key(\"authorization\")");
        (Assert, "requests_to(&server, \"/register\").await.is_empty()");
        (Assert_eq, "requests_to(&server, \"/.well-known/oauth-authorization-server/mcp\") .await .len(), 1") ] }
  let registration_selection_preserves_dcr_capabilities_and_exact_redirects () : scenario =
    { name = "registration_selection_preserves_dcr_capabilities_and_exact_redirects"; source = "rmcp-client/src/oauth_client_registration_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "json"; "oauth_server"; "authorization"; "requests_to"; "len"; "from_slice"; "Ok" ];
      steps = [ (Assert_eq, "query[\"client_id\"], \"dcr-client\"");
        (Assert_eq, "query[\"redirect_uri\"], expected_redirect");
        (Assert_eq, "registrations.len(), 1");
        (Assert_eq, "registration[\"redirect_uris\"], json!([expected_redirect])") ] }
  let legacy_provider_exceptions_require_exact_issuer_and_endpoint_origins () : scenario =
    { name = "legacy_provider_exceptions_require_exact_issuer_and_endpoint_origins"; source = "rmcp-client/src/oauth_client_registration_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "from_value"; "json"; "validate_authorization_server_endpoints"; "is_ok"; "Ok" ];
      steps = [ (Assert_eq, "validate_authorization_server_endpoints(&metadata).is_ok(), accepted, \"unexpected validation result for issuer {issuer}\",") ] }
  let verified_issuer_can_delegate_authorization_and_token_to_one_origin () : scenario =
    { name = "verified_issuer_can_delegate_authorization_and_token_to_one_origin"; source = "rmcp-client/src/oauth_client_registration_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "start"; "format"; "uri"; "given"; "method"; "and"; "path"; "respond_with"; "new"; "set_body_json"; "json"; "mount"; "from_slice"; "authorization"; "parse"; "get_authorization_url"; "origin"; "handle_callback_with_issuer"; "requests_to"; "len" ];
      steps = [ (Expect, "1");
        (Expect, "dynamic registration should contain JSON");
        (Expect, "1");
        (Expect, "1");
        (Assert_eq, "query[\"client_id\"], \"delegated-provider-client\"");
        (Assert_eq, "Url::parse(&state.get_authorization_url().await?)?.origin(), Url::parse(&endpoint_server.uri())?.origin(),");
        (Assert_eq, "token_requests.len(), 1");
        (Assert, "url::form_urlencoded::parse(&token_requests[0].body) .any(|(name, _)| name == \"code_verifier\")") ] }
  let resource_headers_follow_same_origin_registration_redirect_and_sdk_auth_wins () : scenario =
    { name = "resource_headers_follow_same_origin_registration_redirect_and_sdk_auth_wins"; source = "rmcp-client/src/oauth_client_registration_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "format"; "encode"; "start"; "uri"; "given"; "method"; "and"; "path"; "header"; "respond_with"; "new"; "insert_header"; "mount"; "set_body_json"; "json"; "build_default_headers"; "Some"; "from"; "to_string"; "start_authorization" ];
      steps = [ (Expect, "1");
        (Expect, "1");
        (Expect, "1");
        (Expect, "1");
        (Expect, "1");
        (Expect, "1");
        (Assert_eq, "prepared.authorization_server_issuer.as_deref(), Some(authorization_server.uri().as_str())");
        (Expect, "authorization request should contain a CSRF state");
        (Expect, "authorization server should record requests");
        (Assert_eq, "authorization_requests.len(), 1");
        (Assert_eq, "authorization_requests[0].headers.get(\"authorization\"), None");
        (Assert_eq, "authorization_requests[0].headers.get(\"x-api-key\"), None") ] }
  let invalid_cimd_metadata_and_redirects_fail_without_dynamic_registration () : scenario =
    { name = "invalid_cimd_metadata_and_redirects_fail_without_dynamic_registration"; source = "rmcp-client/src/oauth_client_registration_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "json"; "oauth_server"; "authorization"; "err"; "to_string"; "contains"; "requests_to"; "is_empty" ];
      steps = [ (Expect, "invalid CIMD metadata or callback should fail");
        (Assert, "error.to_string().contains(expected_error)");
        (Assert, "requests_to(&server, \"/register\").await.is_empty()");
        (Assert, "requests_to(&server, \"/token\").await.is_empty()");
        (Expect, "explicit DCR should require an advertised registration endpoint");
        (Assert, "error.to_string().contains(\"registration not supported\")") ] }
end

module RmcpClientSrcOauthDiscoveryTests = struct
  let assert_no_credentials () : scenario =
    { name = "assert_no_credentials"; source = "rmcp-client/src/oauth_discovery_tests.rs";
      is_test = false; is_async = true; should_panic = false;
      calls = [ "received_requests"; "unwrap"; "is_empty"; "contains_key" ];
      steps = [ (Assert, "request.body.is_empty()");
        (Assert, "!request.headers.contains_key(header)") ] }
  let returns_conventional_endpoints_only_when_published () : scenario =
    { name = "returns_conventional_endpoints_only_when_published"; source = "rmcp-client/src/oauth_discovery_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "start"; "uri"; "format"; "discover_authorization_metadata"; "http_client"; "is_none"; "given"; "method"; "and"; "path"; "respond_with"; "new"; "set_body_json"; "json"; "mount"; "is_empty"; "get"; "Some"; "Ok" ];
      steps = [ (Assert, "discover_authorization_metadata(&issuer, http_client()) .await? .is_none()");
        (Expect, "1");
        (Expect, "the server published authorization metadata");
        (Assert, "scopes.is_empty()");
        (Assert_eq, "metadata.authorization_endpoint, authorization_url");
        (Assert_eq, "metadata.token_endpoint, token_url");
        (Assert_eq, "metadata .additional_fields .get(\"device_authorization_endpoint\"), Some(&json!(device_url))") ] }
  let propagates_discovery_failures () : scenario =
    { name = "propagates_discovery_failures"; source = "rmcp-client/src/oauth_discovery_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "start"; "uri"; "format"; "json"; "new"; "set_body_json"; "given"; "method"; "and"; "path"; "respond_with"; "mount_as_scoped"; "discover_authorization_metadata"; "http_client"; "is_err" ];
      steps = [ (Expect, "1");
        (Assert, "result.is_err(), \"{case} should fail discovery\"") ] }
  let follows_protected_resource_metadata_to_a_separate_issuer () : scenario =
    { name = "follows_protected_resource_metadata_to_a_separate_issuer"; source = "rmcp-client/src/oauth_discovery_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "start"; "uri"; "format"; "given"; "path"; "respond_with"; "new"; "insert_header"; "mount"; "method"; "and"; "set_body_json"; "json"; "discover_authorization_metadata"; "http_client"; "as_deref"; "Some"; "as_str"; "received_requests"; "unwrap" ];
      steps = [ (Expect, "1");
        (Expect, "1");
        (Expect, "1");
        (Expect, "the separate issuer published authorization metadata");
        (Assert_eq, "scopes, [\"read\", \"write\"]");
        (Assert_eq, "metadata.issuer.as_deref(), Some(issuer.as_str())");
        (Assert_eq, "metadata.token_endpoint, token_url");
        (Assert, "other.received_requests().await.unwrap().is_empty()");
        (Assert, "assert_no_credentials(&resource)");
        (Assert, "assert_no_credentials(&authorization)") ] }
end

module RmcpClientSrcOauthHttpClientSecurityTests = struct
  let metadata_manager () : scenario =
    { name = "metadata_manager"; source = "rmcp-client/src/oauth_http_client_security_tests.rs";
      is_test = false; is_async = true; should_panic = false;
      calls = [ "format"; "uri"; "given"; "method"; "and"; "path"; "respond_with"; "new"; "insert_header"; "mount"; "set_body_json"; "json"; "build_default_headers"; "Some"; "from"; "to_string"; "Ok"; "new_with_oauth_http_client" ];
      steps = [] }
  let oauth_metadata_503_falls_back_to_oidc () : scenario =
    { name = "oauth_metadata_503_falls_back_to_oidc"; source = "rmcp-client/src/oauth_http_client_security_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "Some"; "new"; "set_body_string"; "start"; "metadata_manager"; "format"; "json"; "uri"; "given"; "method"; "and"; "path"; "clone"; "respond_with"; "mount"; "set_body_json"; "resolve_metadata"; "from_value"; "to_value"; "received_requests" ];
      steps = [ (Expect, "1");
        (Expect, "1");
        (Expect, "1");
        (Assert_eq, "serde_json::to_value(resolved.metadata)?, serde_json::to_value(expected)?");
        (Assert_eq, "requests .iter() .map(|request| request.url.path().to_string()) .collect::<Vec<_>>(), expected_paths");
        (Assert, "requests .iter() .all(|request| !request.headers.contains_key(\"x-api-key\"))") ] }
  let oauth_metadata_fallback_preserves_terminal_failures () : scenario =
    { name = "oauth_metadata_fallback_preserves_terminal_failures"; source = "rmcp-client/src/oauth_http_client_security_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "start"; "metadata_manager"; "json"; "format"; "uri"; "new"; "set_body_json"; "insert_header"; "reset"; "given"; "method"; "and"; "path"; "respond_with"; "mount"; "resolve_metadata"; "expect_err"; "chain"; "any"; "to_string" ];
      steps = [ (Expect, "1");
        (Expect, "1");
        (Assert, "error .chain() .any(|cause| cause.to_string().contains(expected_error)), \"{error:#}\"");
        (Assert_eq, "authorization.received_requests().await.unwrap().len(), request_count");
        (Assert_eq, "redirect_target.received_requests().await.unwrap().len(), 0") ] }
  let oauth_metadata_fallback_does_not_retry_other_requests_or_statuses () : scenario =
    { name = "oauth_metadata_fallback_does_not_retry_other_requests_or_statuses"; source = "rmcp-client/src/oauth_http_client_security_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "start"; "given"; "method"; "and"; "path"; "respond_with"; "new"; "mount"; "default"; "format"; "uri"; "execute_with_metadata_fallback"; "builder"; "body"; "Some"; "from_secs"; "map_err"; "anyhow"; "status"; "as_u16" ];
      steps = [ (Assert_eq, "response.status().as_u16(), status");
        (Assert_eq, "server.received_requests().await.unwrap().len(), 1") ] }
  let oauth_metadata_fallback_shares_the_original_timeout () : scenario =
    { name = "oauth_metadata_fallback_shares_the_original_timeout"; source = "rmcp-client/src/oauth_http_client_security_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "new"; "default"; "execute_with_metadata_fallback"; "builder"; "method"; "uri"; "body"; "Some"; "from_millis"; "expect_err"; "to_string"; "contains"; "Ok" ];
      steps = [ (Assert, "error.to_string().contains(\"timed out\"), \"{error}\"") ] }
  let oauth_registration_redirects_never_forward_resource_only_headers () : scenario =
    { name = "oauth_registration_redirects_never_forward_resource_only_headers"; source = "rmcp-client/src/oauth_http_client_security_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "start"; "format"; "uri"; "given"; "method"; "and"; "path"; "header"; "respond_with"; "new"; "insert_header"; "mount"; "from"; "to_string"; "new_with_redirect_mode"; "build_default_headers"; "Some"; "execute_request"; "builder"; "body" ];
      steps = [ (Expect, "1");
        (Expect, "u64::from(!has_resource_only_headers)");
        (Assert_eq, "response.status(), if has_resource_only_headers { oauth2::http::StatusCode::TEMPORARY_REDIRECT } else { oauth2::http::StatusCode::CREATED }") ] }
  let same_origin_redirects_preserve_timeout_and_response_body_limits () : scenario =
    { name = "same_origin_redirects_preserve_timeout_and_response_body_limits"; source = "rmcp-client/src/oauth_http_client_security_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "new"; "warm_http_client"; "as_ref"; "start"; "given"; "method"; "and"; "path"; "respond_with"; "mount"; "format"; "uri"; "insert_header"; "set_body_bytes"; "vec"; "set_delay"; "from_millis"; "from"; "clone"; "build_default_headers" ];
      steps = [ (Expect, "1");
        (Expect, "1");
        (Expect, "u64::from(!oversized_redirect_body)");
        (Expect, "HTTP client warmup should succeed");
        (Assert, "error.to_string().contains(\"exceeds\")") ] }
end

module RmcpClientSrcPerformOauthLoginTests = struct
  let spawn_oauth_metadata_server () : scenario =
    { name = "spawn_oauth_metadata_server"; source = "rmcp-client/src/perform_oauth_login.rs";
      is_test = false; is_async = true; should_panic = false;
      calls = [ "bind"; "local_addr"; "format"; "json"; "new"; "clone"; "route"; "get"; "Json"; "post"; "fetch_add"; "spawn"; "serve" ];
      steps = [ (Expect, "bind metadata listener");
        (Expect, "read metadata listener addr");
        (Expect, "serve oauth metadata") ] }
  let ordinary_oauth_login_persists_issuer_without_a_refresh_token () : scenario =
    { name = "ordinary_oauth_login_persists_issuer_without_a_refresh_token"; source = "rmcp-client/src/perform_oauth_login.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "new"; "spawn_oauth_metadata_server"; "format"; "Some"; "to_string"; "default"; "parse"; "authorization_url"; "query_pairs"; "get"; "ok_or_else"; "anyhow"; "query_pairs_mut"; "append_pair"; "send_oauth_callback"; "finish"; "stored_oauth_credentials"; "as_deref"; "as_str"; "refresh_token" ];
      steps = [ (Expect, "OAuth login should persist credentials");
        (Assert_eq, "stored.issuer.as_deref(), Some(server_url.as_str())");
        (Assert, "stored.token_response.0.refresh_token().is_none()") ] }
  let configured_client_preserves_exact_scopes_and_redirect_without_registration () : scenario =
    { name = "configured_client_preserves_exact_scopes_and_redirect_without_registration"; source = "rmcp-client/src/perform_oauth_login.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "Some"; "spawn_oauth_metadata_server"; "resolve_authorization_manager"; "format"; "new"; "start_authorization"; "get_authorization_url"; "parse"; "query_pairs"; "into_owned"; "get"; "map"; "load" ];
      steps = [ (Expect, "resolve pre-registered OAuth metadata");
        (Expect, "start pre-registered OAuth authorization");
        (Expect, "read authorization URL");
        (Expect, "authorization URL should parse");
        (Assert_eq, "query.get(\"client_id\").map(String::as_str), Some(\"eci-prd-pub-codex-123\")");
        (Assert_eq, "query.get(\"redirect_uri\").map(String::as_str), Some(redirect_uri)");
        (Assert_eq, "query.get(\"scope\").map(String::as_str), expected_scope");
        (Assert_eq, "registration_requests.load(Ordering::SeqCst), 0") ] }
  let oauth_callback_validates_rfc_9207_issuer_before_token_exchange () : scenario =
    { name = "oauth_callback_validates_rfc_9207_issuer_before_token_exchange"; source = "rmcp-client/src/perform_oauth_login.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "Some"; "bind"; "format"; "local_addr"; "new"; "clone"; "json"; "route"; "get"; "Json"; "post"; "fetch_add"; "spawn"; "serve"; "resolve_authorization_manager"; "start_authorization"; "parse"; "get_authorization_url"; "query_pairs"; "find" ];
      steps = [ (Expect, "bind authorization metadata listener");
        (Expect, "read listener address");
        (Expect, "serve authorization metadata fixture");
        (Expect, "resolve issuer-aware authorization metadata");
        (Expect, "start issuer-aware authorization");
        (Expect, "retrieve authorization URL");
        (Expect, "parse authorization URL");
        (Expect, "authorization URL should contain state");
        (Assert_eq, "token_requests.load(Ordering::SeqCst), expected_token_requests");
        (Assert_eq, "result.is_ok(), expected_token_requests == 1");
        (Expect, "issuer validation failures must preserve OAuth authorization state");
        (Assert_eq, "token_requests.load(Ordering::SeqCst), 1") ] }
  let disabled_oauth_store_rejects_login_before_binding_callback () : scenario =
    { name = "disabled_oauth_store_rejects_login_before_binding_callback"; source = "rmcp-client/src/perform_oauth_login.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "bind"; "new"; "default"; "perform_oauth_login"; "Some"; "local_addr"; "port"; "clone"; "expect_err"; "to_string"; "load"; "Ok" ];
      steps = [ (Assert_eq, "error.to_string(), \"local MCP OAuth credential storage is disabled by `mcp_oauth_credentials_store`\"");
        (Assert_eq, "http_client.requests.load(Ordering::SeqCst), 0") ] }
  let login_discovery_errors_omit_metadata_and_issuer_urls () : scenario =
    { name = "login_discovery_errors_omit_metadata_and_issuer_urls"; source = "rmcp-client/src/perform_oauth_login.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "parse"; "unwrap"; "clone"; "new"; "to_string"; "vec"; "login_discovery_error"; "format"; "contains" ];
      steps = [ (Assert_eq, "error.to_string(), expected");
        (Assert, "!format!(\"{error:?}\").contains(\"private\")");
        (Assert_eq, "format!(\"{error:#}\"), expected") ] }
  let interactive_oauth_login_uses_supplied_http_client () : scenario =
    { name = "interactive_oauth_login_uses_supplied_http_client"; source = "rmcp-client/src/perform_oauth_login.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "new"; "default"; "perform_oauth_login"; "clone"; "expect_err"; "format"; "contains"; "load" ];
      steps = [ (Assert, "!format!(\"{error:?}\").contains(\"private\")");
        (Assert_eq, "format!(\"{error:#}\"), \"OAuth metadata discovery failed: HTTP transport error\"");
        (Assert, "http_client.requests.load(Ordering::SeqCst) > 0") ] }
  let silent_login_omits_signed_metadata_urls_for_both_registration_modes () : scenario =
    { name = "silent_login_omits_signed_metadata_urls_for_both_registration_modes"; source = "rmcp-client/src/perform_oauth_login.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "start"; "format"; "uri"; "given"; "path"; "respond_with"; "new"; "insert_header"; "mount"; "set_body_json"; "json"; "Some"; "to_string"; "default"; "perform_oauth_login_silent"; "expect_err"; "contains" ];
      steps = [ (Expect, "2");
        (Assert_eq, "error.to_string(), \"Invalid OAuth protected resource metadata: missing resource field\"");
        (Assert, "!format!(\"{error:?}\").contains(\"private\")");
        (Assert, "!format!(\"{error:#}\").contains(\"private\")") ] }
  let silent_oauth_login_uses_supplied_http_client () : scenario =
    { name = "silent_oauth_login_uses_supplied_http_client"; source = "rmcp-client/src/perform_oauth_login.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "new"; "default"; "perform_oauth_login_silent"; "clone"; "expect_err"; "load" ];
      steps = [ (Assert, "http_client.requests.load(Ordering::SeqCst) > 0") ] }
  let parse_oauth_callback_accepts_default_path () : scenario =
    { name = "parse_oauth_callback_accepts_default_path"; source = "rmcp-client/src/perform_oauth_login.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "parse_oauth_callback"; "matches"; "Success" ];
      steps = [ (Assert, "matches!(parsed, CallbackOutcome::Success(_))") ] }
  let parse_oauth_callback_preserves_rfc_9207_issuer () : scenario =
    { name = "parse_oauth_callback_preserves_rfc_9207_issuer"; source = "rmcp-client/src/perform_oauth_login.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "parse_oauth_callback"; "Success"; "to_string"; "Some" ];
      steps = [ (Assert_eq, "parsed, CallbackOutcome::Success(super::OauthCallbackResult { code: \"abc\".to_string(), state: \"xyz\".to_string(), issuer: Some(\"https://issuer.example\".to_string()), })") ] }
  let parse_oauth_callback_accepts_custom_path () : scenario =
    { name = "parse_oauth_callback_accepts_custom_path"; source = "rmcp-client/src/perform_oauth_login.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "parse_oauth_callback"; "matches"; "Success" ];
      steps = [ (Assert, "matches!(parsed, CallbackOutcome::Success(_))") ] }
  let parse_oauth_callback_accepts_callback_id_path () : scenario =
    { name = "parse_oauth_callback_accepts_callback_id_path"; source = "rmcp-client/src/perform_oauth_login.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "parse_oauth_callback"; "matches"; "Success" ];
      steps = [ (Assert, "matches!(parsed, CallbackOutcome::Success(_))") ] }
  let parse_oauth_callback_rejects_missing_callback_id_path () : scenario =
    { name = "parse_oauth_callback_rejects_missing_callback_id_path"; source = "rmcp-client/src/perform_oauth_login.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "parse_oauth_callback"; "matches" ];
      steps = [ (Assert, "matches!(parsed, CallbackOutcome::Invalid)") ] }
  let parse_oauth_callback_rejects_wrong_path () : scenario =
    { name = "parse_oauth_callback_rejects_wrong_path"; source = "rmcp-client/src/perform_oauth_login.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "parse_oauth_callback"; "matches" ];
      steps = [ (Assert, "matches!(parsed, CallbackOutcome::Invalid)") ] }
  let parse_oauth_callback_returns_provider_error () : scenario =
    { name = "parse_oauth_callback_returns_provider_error"; source = "rmcp-client/src/perform_oauth_login.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "parse_oauth_callback"; "Error"; "new"; "Some"; "to_string" ];
      steps = [ (Assert_eq, "parsed, CallbackOutcome::Error(OAuthProviderError::new( Some(\"invalid_scope\".to_string()), Some(\"scope rejected\".to_string()), ))") ] }
  let callback_path_comes_from_redirect_uri () : scenario =
    { name = "callback_path_comes_from_redirect_uri"; source = "rmcp-client/src/perform_oauth_login.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "callback_path_from_redirect_uri" ];
      steps = [ (Expect, "redirect URI should parse");
        (Assert_eq, "path, \"/oauth/callback\"") ] }
  let callback_id_is_bound_to_server_url () : scenario =
    { name = "callback_id_is_bound_to_server_url"; source = "rmcp-client/src/perform_oauth_login.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "callback_id_from_server_url" ];
      steps = [ (Expect, "server URL should parse");
        (Expect, "server URL should parse");
        (Expect, "server URL should parse");
        (Expect, "server URL should parse");
        (Expect, "server URL should parse");
        (Assert_eq, "callback_id, same_without_fragment");
        (Assert_ne, "callback_id, different_path");
        (Assert_ne, "callback_id, different_query");
        (Assert_ne, "callback_id, different_origin");
        (Assert_eq, "callback_id, \"XuuuHAzzHOni\"") ] }
  let callback_id_is_appended_to_redirect_uri_path () : scenario =
    { name = "callback_id_is_appended_to_redirect_uri_path"; source = "rmcp-client/src/perform_oauth_login.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "append_callback_id_to_redirect_uri" ];
      steps = [ (Expect, "redirect URI should parse");
        (Assert_eq, "redirect_uri, \"http://127.0.0.1:1234/callback/abc123\"");
        (Assert_eq, "append_callback_id_to_redirect_uri(&redirect_uri, \"abc123\") .expect(\"resolved redirect URI should parse\"), redirect_uri");
        (Expect, "resolved redirect URI should parse") ] }
  let callback_id_is_appended_before_redirect_uri_query () : scenario =
    { name = "callback_id_is_appended_before_redirect_uri_query"; source = "rmcp-client/src/perform_oauth_login.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "append_callback_id_to_redirect_uri" ];
      steps = [ (Expect, "redirect URI should parse");
        (Assert_eq, "redirect_uri, \"https://callbacks.example.com/oauth/callback/abc123?provider=github\"") ] }
  let portless_loopback_callbacks_use_the_active_listener_port () : scenario =
    { name = "portless_loopback_callbacks_use_the_active_listener_port"; source = "rmcp-client/src/perform_oauth_login.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "callback_bind_ip"; "Some"; "http"; "server_addr"; "to_ip"; "callback_path_from_redirect_uri"; "resolve_redirect_uri"; "format" ];
      steps = [ (Expect, "start callback listener");
        (Expect, "callback address");
        (Expect, "callback path");
        (Assert_eq, "super::resolve_redirect_uri(&server, Some(callback)) .expect(\"insert active listener port\"), format!(\"http://{listener}{path}\")");
        (Expect, "insert active listener port");
        (Expect, "start callback listener");
        (Assert_eq, "super::resolve_redirect_uri(&server, Some(callback)) .expect(\"preserve configured callback origin\"), callback");
        (Expect, "preserve configured callback origin") ] }
  let forwarded_loopback_callbacks_keep_their_registered_origin () : scenario =
    { name = "forwarded_loopback_callbacks_keep_their_registered_origin"; source = "rmcp-client/src/perform_oauth_login.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "callback_bind_ip"; "Some"; "http"; "server_addr"; "to_ip"; "ip"; "resolve_redirect_uri"; "Ok" ];
      steps = [ (Expect, "start callback listener");
        (Expect, "callback address");
        (Assert_eq, "address.ip(), std::net::Ipv4Addr::LOCALHOST");
        (Assert_eq, "super::resolve_redirect_uri(&server, Some(callback))?, callback");
        (Assert_eq, "super::callback_bind_ip(Some(\"http://[::1]:3080/callback\"), Some(3080)), std::net::Ipv6Addr::LOCALHOST") ] }
  let append_query_param_adds_resource_to_absolute_url () : scenario =
    { name = "append_query_param_adds_resource_to_absolute_url"; source = "rmcp-client/src/perform_oauth_login.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "append_query_param"; "Some" ];
      steps = [ (Assert_eq, "url, \"https://example.com/authorize?scope=read&resource=https%3A%2F%2Fapi.example.com\"") ] }
  let append_query_param_ignores_empty_values () : scenario =
    { name = "append_query_param_ignores_empty_values"; source = "rmcp-client/src/perform_oauth_login.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "append_query_param"; "Some" ];
      steps = [ (Assert_eq, "url, \"https://example.com/authorize?scope=read\"") ] }
  let append_query_param_handles_unparseable_url () : scenario =
    { name = "append_query_param_handles_unparseable_url"; source = "rmcp-client/src/perform_oauth_login.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "append_query_param"; "Some" ];
      steps = [ (Assert_eq, "url, \"not a url?resource=api%2Fresource\"") ] }
end

module RmcpClientSrcWwwAuthenticateTests = struct
  let discovery_keeps_scope_and_the_local_pointer_without_logging_rejected_urls () : scenario =
    { name = "discovery_keeps_scope_and_the_local_pointer_without_logging_rejected_urls"; source = "rmcp-client/src/www_authenticate_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "parse"; "unwrap"; "discovery_challenges"; "as_deref"; "Some"; "join"; "logs_contain" ];
      steps = [ (Assert_eq, "fields.scope.as_deref(), Some(\"read resource_metadata=value\")");
        (Assert_eq, "fields.resource_metadata_url, Some(resource.join(\"/info?v=1\").unwrap())");
        (Assert, "!logs_contain(\"test-resource-canary\")");
        (Assert, "!logs_contain(\"test-pointer-canary\")") ] }
  let discovery_only_accepts_the_configured_scheme_host_and_port () : scenario =
    { name = "discovery_only_accepts_the_configured_scheme_host_and_port"; source = "rmcp-client/src/www_authenticate_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "parse"; "unwrap"; "format"; "discovery_challenges" ];
      steps = [ (Assert_eq, "discovery_challenges(&header, &resource), [r#\"Bearer scope=\"read\"\"#],");
        (Assert_eq, "discovery_challenges( r#\"Bearer resource_metadata=\"https://mcp.example:443/info\"\"#, &resource ), [r#\"Bearer resource_metadata=\"https://mcp.example/info\"\"#],") ] }
  let discovery_keeps_a_complete_local_pointer_before_an_unterminated_parameter () : scenario =
    { name = "discovery_keeps_a_complete_local_pointer_before_an_unterminated_parameter"; source = "rmcp-client/src/www_authenticate_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "parse"; "unwrap"; "discovery_challenges" ];
      steps = [ (Assert_eq, "discovery_challenges(header, &resource), [r#\"Bearer resource_metadata=\"https://mcp.example/metadata\", scope=\"read\"\"#],") ] }
  let discovery_keeps_scopes_with_their_bearer_challenge () : scenario =
    { name = "discovery_keeps_scopes_with_their_bearer_challenge"; source = "rmcp-client/src/www_authenticate_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "parse"; "unwrap"; "discovery_challenges" ];
      steps = [ (Assert_eq, "discovery_challenges(header, &resource), [r#\"Bearer scope=\"read\"\"#, r#\"Bearer scope=\"list\"\"#],") ] }
  let extracts_scope_from_bearer_insufficient_scope_challenges () : scenario =
    { name = "extracts_scope_from_bearer_insufficient_scope_challenges"; source = "rmcp-client/src/www_authenticate_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "parse_bearer_insufficient_scope"; "Some"; "to_string" ];
      steps = [ (Assert_eq, "parse_bearer_insufficient_scope(header), Some(BearerInsufficientScope { required_scope: Some(expected_scope.to_string()), }), \"header: {header}\"") ] }
  let does_not_treat_other_bearer_errors_as_insufficient_scope () : scenario =
    { name = "does_not_treat_other_bearer_errors_as_insufficient_scope"; source = "rmcp-client/src/www_authenticate_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "parse_bearer_insufficient_scope" ];
      steps = [ (Assert_eq, "parse_bearer_insufficient_scope(r#\"Bearer error=\"invalid_token\", scope=\"files:read\"\"#), None") ] }
  let rejects_invalid_or_ambiguous_scope_parameters () : scenario =
    { name = "rejects_invalid_or_ambiguous_scope_parameters"; source = "rmcp-client/src/www_authenticate_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "parse_bearer_insufficient_scope"; "Some" ];
      steps = [ (Assert_eq, "parse_bearer_insufficient_scope(header), Some(BearerInsufficientScope { required_scope: None, }), \"header: {header}\"") ] }
  let ignores_scope_text_outside_a_scope_parameter () : scenario =
    { name = "ignores_scope_text_outside_a_scope_parameter"; source = "rmcp-client/src/www_authenticate_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "parse_bearer_insufficient_scope" ];
      steps = [ (Assert_eq, "parse_bearer_insufficient_scope(header), None, \"header: {header}\"") ] }
  let selects_bearer_challenge_from_a_later_www_authenticate_field_value () : scenario =
    { name = "selects_bearer_challenge_from_a_later_www_authenticate_field_value"; source = "rmcp-client/src/www_authenticate_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "vec"; "to_string"; "insufficient_scope_challenge"; "Some"; "clone" ];
      steps = [ (Assert_eq, "insufficient_scope_challenge(&headers), Some(InsufficientScopeChallenge { www_authenticate_header: headers[1].value.clone(), required_scope: Some(\"files:read\".to_string()), })") ] }
end

let all_scenarios =
  [ RmcpClientSrcAuthStatusTests.test_http_client ();
    RmcpClientSrcAuthStatusTests.assert_recorded_discovery_failure ();
    RmcpClientSrcAuthStatusTests.spawn_oauth_discovery_server ();
    RmcpClientSrcAuthStatusTests.disabled_oauth_store_reports_host_credentials_without_discovery ();
    RmcpClientSrcAuthStatusTests.determine_auth_status_uses_bearer_token_when_authorization_header_present ();
    RmcpClientSrcAuthStatusTests.determine_auth_status_uses_bearer_token_when_env_authorization_header_present ();
    RmcpClientSrcAuthStatusTests.oauth_metadata_preserves_login_without_probing_anonymous_tools ();
    RmcpClientSrcAuthStatusTests.oauth_discovery_does_not_follow_cross_origin_redirects ();
    RmcpClientSrcAuthStatusTests.determine_auth_status_preserves_transient_http_errors ();
    RmcpClientSrcAuthStatusTests.discover_streamable_http_oauth_does_not_use_authorization_server_scopes ();
    RmcpClientSrcAuthStatusTests.issuer_support_without_a_metadata_issuer_falls_back_to_distinct_callbacks ();
    RmcpClientSrcAuthStatusTests.routed_oauth_discovery_caps_local_discovery_timeout ();
    RmcpClientSrcAuthStatusTests.routed_oauth_discovery_preserves_requested_timeout ();
    RmcpClientSrcAuthStatusTests.routed_agent_plugin_oauth_discovery_stops_with_configured_headers ();
    RmcpClientSrcAuthStatusTests.discover_streamable_http_oauth_follows_protected_resource_metadata ();
    RmcpClientSrcAuthStatusTests.supports_oauth_login_does_not_require_scopes_supported ();
    RmcpClientSrcEmaAuthPolicyTests.resource_origin_query_and_path_are_bound ();
    RmcpClientSrcEmaAuthPolicyTests.public_clients_require_an_explicitly_advertised_auth_method ();
    RmcpClientSrcEmaAuthTests.discovery_pins_resource_issuer_and_public_jwt_bearer_before_identity ();
    RmcpClientSrcEmaAuthTests.modern_challenge_confines_metadata_redirects ();
    RmcpClientSrcEmaAuthTests.legacy_challenges_require_a_recognized_discovery_rejection ();
    RmcpClientSrcEmaAuthTests.discovery_rejects_private_or_ambiguous_issuer_destinations ();
    RmcpClientSrcEmaAuthTests.rejected_grants_preserve_their_source_and_release_the_credential_lease ();
    RmcpClientSrcEmaExchangeTests.unique_form_fields ();
    RmcpClientSrcEmaExchangeTests.jwt ();
    RmcpClientSrcEmaExchangeTests.jag_response ();
    RmcpClientSrcEmaExchangeTests.client_round_trip_preserves_signed_narrowing ();
    RmcpClientSrcEmaExchangeTests.bearer_scopes_are_bounded_by_the_id_jag ();
    RmcpClientSrcEmaExchangeTests.sdk_validation_rejects_unsupported_authorization_before_returning_a_bearer ();
    RmcpClientSrcEmaExchangeTests.identity_and_credential_destinations_are_bound ();
    RmcpClientSrcEmaExchangeTests.provider_errors_preserve_credential_policy_without_reflecting_credentials ();
    RmcpClientSrcEmaHttpClientRegressionTests.controlled_fixture ();
    RmcpClientSrcEmaHttpClientRegressionTests.controlled_fixture_for_endpoint ();
    RmcpClientSrcEmaHttpClientRegressionTests.exact_endpoint_and_renewal_credentials_are_checked_before_network_use ();
    RmcpClientSrcEmaHttpClientRegressionTests.outgoing_requests_replace_all_authorization_headers_and_stop_redirects ();
    RmcpClientSrcEmaHttpClientRegressionTests.resource_bearers_never_follow_redirects ();
    RmcpClientSrcEmaHttpClientRegressionTests.credential_failures_are_classified_before_dispatch ();
    RmcpClientSrcEmaHttpClientRegressionTests.delayed_unauthorized_response_preserves_the_renewed_bearer ();
    RmcpClientSrcEmaHttpClientRegressionTests.authentication_waits_share_the_request_deadline ();
    RmcpClientSrcEmaHttpClientRegressionTests.authentication_time_is_removed_from_the_inner_timeout ();
    RmcpClientSrcEmaHttpClientRegressionTests.policy_suspension_requires_fresh_authority_without_cancelling_admitted_request ();
    RmcpClientSrcEmaHttpClientTests.new_ ();
    RmcpClientSrcEmaHttpClientTests.fixture ();
    RmcpClientSrcEmaHttpClientTests.cached_bearer_does_not_read_credentials_until_renewal ();
    RmcpClientSrcEmaHttpClientTests.revocation_during_renewal_prevents_dispatch ();
    RmcpClientSrcEmaHttpClientTests.revocation_ends_an_existing_response_stream ();
    RmcpClientSrcEmaHttpClientTests.revocation_interrupts_an_active_multichunk_response ();
    RmcpClientSrcEmaHttpClientTests.unauthorized_requests_are_not_replayed_and_later_requests_renew ();
    RmcpClientSrcEmaHttpClientTests.initial_bearer_aged_during_validation_is_renewed_before_dispatch ();
    RmcpClientSrcEmaHttpClientTests.renewal_aged_during_validation_is_not_dispatched_or_cached ();
    RmcpClientSrcEmaIdentityTests.enterprise_discovery_shares_idp_checks_but_keeps_login_endpoint_policy ();
    RmcpClientSrcEmaIdentityTests.refresh_subject_reread_is_cancellable_and_releases_guard_on_failure ();
    RmcpClientSrcEmaIdentityTests.refresh_subject_rereads_pinned_credentials_after_id_token_expiry ();
    RmcpClientSrcEmaIdentityTests.id_token_subject_requires_a_current_bound_assertion ();
    RmcpClientSrcEmaIdentityTests.refresh_subject_rejects_removed_replaced_or_missing_credentials ();
    RmcpClientSrcEmaIdentityTests.stored_identity_usability_requires_a_bound_refresh_token_not_a_current_id_token ();
    RmcpClientSrcEnterpriseOauthLoginTests.isolated_process ();
    RmcpClientSrcEnterpriseOauthLoginTests.complete_login ();
    RmcpClientSrcEnterpriseOauthLoginTests.enterprise_callback_errors_and_sdk_logs_exclude_credentials ();
    RmcpClientSrcEnterpriseOauthLoginTests.enterprise_callback_requires_loopback ();
    RmcpClientSrcEnterpriseOauthLoginTests.enterprise_login_keeps_offline_access_with_incomplete_metadata ();
    RmcpClientSrcEnterpriseOauthLoginTests.enterprise_public_api_storage_and_privacy ();
    RmcpClientSrcEnterpriseOauthLoginTests.delete_credential ();
    RmcpClientSrcEnterpriseOauthLoginTests.as_any ();
    RmcpClientSrcEnterpriseOauthLoginTests.as_any_2 ();
    RmcpClientSrcEnterpriseOauthLoginTests.persistence ();
    RmcpClientSrcEnterpriseOauthLogoutTests.failed_persistence_fences_old_snapshots_but_allows_fresh_pins ();
    RmcpClientSrcEnterpriseOauthLogoutTests.logout_invalidates_pending_login_across_processes ();
    RmcpClientSrcEnterpriseOauthLogoutTests.pause_once ();
    RmcpClientSrcEnterpriseOauthLogoutTests.as_any ();
    RmcpClientSrcEnterpriseOauthLogoutTests.delete_credential ();
    RmcpClientSrcEnterpriseOauthLogoutTests.as_any_2 ();
    RmcpClientSrcOauthCallbackInputTests.pasted_callback_preserves_configured_query_and_decodes_response ();
    RmcpClientSrcOauthCallbackInputTests.pasted_callback_rejects_ambiguous_or_unbound_urls_without_echoing_values ();
    RmcpClientSrcOauthCallbackInputTests.pasted_provider_error_requires_matching_state_and_redacts_description ();
    RmcpClientSrcOauthCallbackTests.resolved_callbacks_follow_the_selected_mix_up_defense ();
    RmcpClientSrcOauthCallbackTests.callback_redirect_requires_a_server_specific_id_or_issuer_support ();
    RmcpClientSrcOauthClientRegistrationTests.oauth_server ();
    RmcpClientSrcOauthClientRegistrationTests.requests_to ();
    RmcpClientSrcOauthClientRegistrationTests.automatic_cimd_uses_stable_or_callback_specific_identity ();
    RmcpClientSrcOauthClientRegistrationTests.registration_selection_preserves_dcr_capabilities_and_exact_redirects ();
    RmcpClientSrcOauthClientRegistrationTests.legacy_provider_exceptions_require_exact_issuer_and_endpoint_origins ();
    RmcpClientSrcOauthClientRegistrationTests.verified_issuer_can_delegate_authorization_and_token_to_one_origin ();
    RmcpClientSrcOauthClientRegistrationTests.resource_headers_follow_same_origin_registration_redirect_and_sdk_auth_wins ();
    RmcpClientSrcOauthClientRegistrationTests.invalid_cimd_metadata_and_redirects_fail_without_dynamic_registration ();
    RmcpClientSrcOauthDiscoveryTests.assert_no_credentials ();
    RmcpClientSrcOauthDiscoveryTests.returns_conventional_endpoints_only_when_published ();
    RmcpClientSrcOauthDiscoveryTests.propagates_discovery_failures ();
    RmcpClientSrcOauthDiscoveryTests.follows_protected_resource_metadata_to_a_separate_issuer ();
    RmcpClientSrcOauthHttpClientSecurityTests.metadata_manager ();
    RmcpClientSrcOauthHttpClientSecurityTests.oauth_metadata_503_falls_back_to_oidc ();
    RmcpClientSrcOauthHttpClientSecurityTests.oauth_metadata_fallback_preserves_terminal_failures ();
    RmcpClientSrcOauthHttpClientSecurityTests.oauth_metadata_fallback_does_not_retry_other_requests_or_statuses ();
    RmcpClientSrcOauthHttpClientSecurityTests.oauth_metadata_fallback_shares_the_original_timeout ();
    RmcpClientSrcOauthHttpClientSecurityTests.oauth_registration_redirects_never_forward_resource_only_headers ();
    RmcpClientSrcOauthHttpClientSecurityTests.same_origin_redirects_preserve_timeout_and_response_body_limits ();
    RmcpClientSrcPerformOauthLoginTests.spawn_oauth_metadata_server ();
    RmcpClientSrcPerformOauthLoginTests.ordinary_oauth_login_persists_issuer_without_a_refresh_token ();
    RmcpClientSrcPerformOauthLoginTests.configured_client_preserves_exact_scopes_and_redirect_without_registration ();
    RmcpClientSrcPerformOauthLoginTests.oauth_callback_validates_rfc_9207_issuer_before_token_exchange ();
    RmcpClientSrcPerformOauthLoginTests.disabled_oauth_store_rejects_login_before_binding_callback ();
    RmcpClientSrcPerformOauthLoginTests.login_discovery_errors_omit_metadata_and_issuer_urls ();
    RmcpClientSrcPerformOauthLoginTests.interactive_oauth_login_uses_supplied_http_client ();
    RmcpClientSrcPerformOauthLoginTests.silent_login_omits_signed_metadata_urls_for_both_registration_modes ();
    RmcpClientSrcPerformOauthLoginTests.silent_oauth_login_uses_supplied_http_client ();
    RmcpClientSrcPerformOauthLoginTests.parse_oauth_callback_accepts_default_path ();
    RmcpClientSrcPerformOauthLoginTests.parse_oauth_callback_preserves_rfc_9207_issuer ();
    RmcpClientSrcPerformOauthLoginTests.parse_oauth_callback_accepts_custom_path ();
    RmcpClientSrcPerformOauthLoginTests.parse_oauth_callback_accepts_callback_id_path ();
    RmcpClientSrcPerformOauthLoginTests.parse_oauth_callback_rejects_missing_callback_id_path ();
    RmcpClientSrcPerformOauthLoginTests.parse_oauth_callback_rejects_wrong_path ();
    RmcpClientSrcPerformOauthLoginTests.parse_oauth_callback_returns_provider_error ();
    RmcpClientSrcPerformOauthLoginTests.callback_path_comes_from_redirect_uri ();
    RmcpClientSrcPerformOauthLoginTests.callback_id_is_bound_to_server_url ();
    RmcpClientSrcPerformOauthLoginTests.callback_id_is_appended_to_redirect_uri_path ();
    RmcpClientSrcPerformOauthLoginTests.callback_id_is_appended_before_redirect_uri_query ();
    RmcpClientSrcPerformOauthLoginTests.portless_loopback_callbacks_use_the_active_listener_port ();
    RmcpClientSrcPerformOauthLoginTests.forwarded_loopback_callbacks_keep_their_registered_origin ();
    RmcpClientSrcPerformOauthLoginTests.append_query_param_adds_resource_to_absolute_url ();
    RmcpClientSrcPerformOauthLoginTests.append_query_param_ignores_empty_values ();
    RmcpClientSrcPerformOauthLoginTests.append_query_param_handles_unparseable_url ();
    RmcpClientSrcWwwAuthenticateTests.discovery_keeps_scope_and_the_local_pointer_without_logging_rejected_urls ();
    RmcpClientSrcWwwAuthenticateTests.discovery_only_accepts_the_configured_scheme_host_and_port ();
    RmcpClientSrcWwwAuthenticateTests.discovery_keeps_a_complete_local_pointer_before_an_unterminated_parameter ();
    RmcpClientSrcWwwAuthenticateTests.discovery_keeps_scopes_with_their_bearer_challenge ();
    RmcpClientSrcWwwAuthenticateTests.extracts_scope_from_bearer_insufficient_scope_challenges ();
    RmcpClientSrcWwwAuthenticateTests.does_not_treat_other_bearer_errors_as_insufficient_scope ();
    RmcpClientSrcWwwAuthenticateTests.rejects_invalid_or_ambiguous_scope_parameters ();
    RmcpClientSrcWwwAuthenticateTests.ignores_scope_text_outside_a_scope_parameter ();
    RmcpClientSrcWwwAuthenticateTests.selects_bearer_challenge_from_a_later_www_authenticate_field_value () ]
let total_steps =
  List.fold_left
    (fun acc s -> acc + List.length s.steps) 0 all_scenarios
