(* Completeness deepening round 26 (2026-12-25, tools
   line): named/fn/non-fn/impl/module-declaration/
   re-export/derive/serde/cfg/allow layers are closed,
   so this round opens the next sibling-attribute
   layer -- every #[expect(...)] lint expectation, the
   surface each owning-crate fn, statement, expression,
   field and module declares.  Masked census over the
   18 owning crates (upstream 52baeae;
   string/comment/char-literal masked) finds 45 expect
   attributes (all outer, no inner, 22 source files;
   lints clippy::expect_used 24,
   clippy::await_holding_invalid_type 16,
   clippy::too_many_arguments 2,
   clippy::unwrap_used 2, dead_code 1; owners
   statement 20, fn 18, expression 4, field 2,
   module 1; 20 carry a reason, 25 do not; 19 are
   multiline at line start after indent, 26
   single-line; all 45 headers absent verbatim from
   prior body text; 3 duplicate (source, header,
   owner) triples bodied as separate bindings).
   This module bodies the rmcp-client share
   (rmcp-client 31; 31 occurrences,
   10 files; owners statement 17, fn 13, expression 1;
   lints clippy::expect_used 18, clippy::await_holding_invalid_type 13; 13 with a reason)
   semantic 1:1: each expectation is a real binding
   returning its source, header verbatim (whitespace
   collapsed), ordered expected lints, optional
   reason, owner kind and owner declaration line
   verbatim (whitespace collapsed).  [suppresses] is
   the lint-level decision rustc/clippy makes at that
   scope, [fulfilled]/[warns_unfulfilled] the
   expectation check #[allow] does not make; host
   effects stay with the caller via [run]'s check
   callback.  ococ overlap: ococ has no
   expect-attribute surface; registered only, no
   replacement.  error/from/source (thiserror),
   instrument and cfg_attr attributes and private
   [use] imports are later layers, not claimed. *)

type expect_attr = {
  source : string; header : string; lints : string list;
  reason : string option; owner_kind : string; owner : string; }
let bodied_occurrences = 31
let run ~check attr = check attr
let count_kind kind attrs =
  List.length (List.filter (fun a -> a.owner_kind = kind) attrs)
let has_lint lint attr = List.mem lint attr.lints
let count_lint lint attrs =
  List.length (List.filter (has_lint lint) attrs)
let total_lints_of attrs =
  List.fold_left (fun acc a -> acc + List.length a.lints) 0 attrs
let is_inner attr =
  String.length attr.header >= 2
  && String.sub attr.header 0 2 = "#!"
let scope attr = if is_inner attr then "file" else attr.owner_kind
let suppresses ~lint attr = has_lint lint attr
let expects ~lint attr = has_lint lint attr
(* #[expect] differs from #[allow]: the suppression is
   fulfilled only when the lint actually fires at the
   scope; otherwise rustc warns the expectation is
   unfulfilled. *)
let fulfilled ~lint ~triggered attr =
  has_lint lint attr && triggered
let warns_unfulfilled ~lint ~triggered attr =
  has_lint lint attr && not triggered
let is_clippy_lint lint =
  String.length lint > 8 && String.sub lint 0 8 = "clippy::"
let clippy_lints attr = List.filter is_clippy_lint attr.lints
let has_reason attr = attr.reason <> None
let count_reason attrs =
  List.length (List.filter has_reason attrs)


module RmcpClientSrcBinRmcpTestServer = struct
  let expect_schema () : expect_attr =
    { source = "rmcp-client/src/bin/rmcp_test_server.rs";
      header = "#[expect(clippy::expect_used)]";
      lints = ["clippy::expect_used"]; reason = None;
      owner_kind = "statement";
      owner = "let schema: JsonObject = serde_json::from_value(json!({" }
  let expect_output_schema () : expect_attr =
    { source = "rmcp-client/src/bin/rmcp_test_server.rs";
      header = "#[expect(clippy::expect_used)]";
      lints = ["clippy::expect_used"]; reason = None;
      owner_kind = "statement";
      owner = "let output_schema: JsonObject = serde_json::from_value(json!({" }
  let all = [
    expect_schema ();
    expect_output_schema ();
  ]
end

module RmcpClientSrcBinTestStdioServer = struct
  let expect_sandbox_meta_schema () : expect_attr =
    { source = "rmcp-client/src/bin/test_stdio_server.rs";
      header = "#[expect(clippy::expect_used)]";
      lints = ["clippy::expect_used"]; reason = None;
      owner_kind = "statement";
      owner = "let sandbox_meta_schema: JsonObject = serde_json::from_value(serde_json::json!({" }
  let expect_thread_hint_schema () : expect_attr =
    { source = "rmcp-client/src/bin/test_stdio_server.rs";
      header = "#[expect(clippy::expect_used)]";
      lints = ["clippy::expect_used"]; reason = None;
      owner_kind = "statement";
      owner = "let thread_hint_schema: JsonObject = serde_json::from_value(json!({" }
  let expect_encrypted_output_schema () : expect_attr =
    { source = "rmcp-client/src/bin/test_stdio_server.rs";
      header = "#[expect(clippy::expect_used)]";
      lints = ["clippy::expect_used"]; reason = None;
      owner_kind = "statement";
      owner = "let encrypted_output_schema: JsonObject = serde_json::from_value(json!({" }
  let expect_schema () : expect_attr =
    { source = "rmcp-client/src/bin/test_stdio_server.rs";
      header = "#[expect(clippy::expect_used)]";
      lints = ["clippy::expect_used"]; reason = None;
      owner_kind = "statement";
      owner = "let schema: JsonObject = serde_json::from_value(json!({" }
  let expect_schema_2 () : expect_attr =
    { source = "rmcp-client/src/bin/test_stdio_server.rs";
      header = "#[expect(clippy::expect_used)]";
      lints = ["clippy::expect_used"]; reason = None;
      owner_kind = "statement";
      owner = "let schema: JsonObject = serde_json::from_value(json!({" }
  let expect_output_schema () : expect_attr =
    { source = "rmcp-client/src/bin/test_stdio_server.rs";
      header = "#[expect(clippy::expect_used)]";
      lints = ["clippy::expect_used"]; reason = None;
      owner_kind = "statement";
      owner = "let output_schema: JsonObject = serde_json::from_value(json!({" }
  let expect_schema_3 () : expect_attr =
    { source = "rmcp-client/src/bin/test_stdio_server.rs";
      header = "#[expect(clippy::expect_used)]";
      lints = ["clippy::expect_used"]; reason = None;
      owner_kind = "statement";
      owner = "let schema: JsonObject = serde_json::from_value(json!({" }
  let expect_output_schema_2 () : expect_attr =
    { source = "rmcp-client/src/bin/test_stdio_server.rs";
      header = "#[expect(clippy::expect_used)]";
      lints = ["clippy::expect_used"]; reason = None;
      owner_kind = "statement";
      owner = "let output_schema: JsonObject = serde_json::from_value(json!({" }
  let expect_schema_4 () : expect_attr =
    { source = "rmcp-client/src/bin/test_stdio_server.rs";
      header = "#[expect(clippy::expect_used)]";
      lints = ["clippy::expect_used"]; reason = None;
      owner_kind = "statement";
      owner = "let schema: JsonObject = serde_json::from_value(serde_json::json!({" }
  let expect_schema_5 () : expect_attr =
    { source = "rmcp-client/src/bin/test_stdio_server.rs";
      header = "#[expect(clippy::expect_used)]";
      lints = ["clippy::expect_used"]; reason = None;
      owner_kind = "statement";
      owner = "let schema: JsonObject = serde_json::from_value(json!({" }
  let expect_output_schema_3 () : expect_attr =
    { source = "rmcp-client/src/bin/test_stdio_server.rs";
      header = "#[expect(clippy::expect_used)]";
      lints = ["clippy::expect_used"]; reason = None;
      owner_kind = "statement";
      owner = "let output_schema: JsonObject = serde_json::from_value(json!({" }
  let expect_schema_6 () : expect_attr =
    { source = "rmcp-client/src/bin/test_stdio_server.rs";
      header = "#[expect(clippy::expect_used)]";
      lints = ["clippy::expect_used"]; reason = None;
      owner_kind = "statement";
      owner = "let schema: JsonObject = serde_json::from_value(serde_json::json!({" }
  let expect_schema_7 () : expect_attr =
    { source = "rmcp-client/src/bin/test_stdio_server.rs";
      header = "#[expect(clippy::expect_used)]";
      lints = ["clippy::expect_used"]; reason = None;
      owner_kind = "statement";
      owner = "let schema: JsonObject = serde_json::from_value(serde_json::json!({" }
  let all = [
    expect_sandbox_meta_schema ();
    expect_thread_hint_schema ();
    expect_encrypted_output_schema ();
    expect_schema ();
    expect_schema_2 ();
    expect_output_schema ();
    expect_schema_3 ();
    expect_output_schema_2 ();
    expect_schema_4 ();
    expect_schema_5 ();
    expect_output_schema_3 ();
    expect_schema_6 ();
    expect_schema_7 ();
  ]
end

module RmcpClientSrcBinTestStreamableHttpServer = struct
  let expect_response_builder () : expect_attr =
    { source = "rmcp-client/src/bin/test_streamable_http_server.rs";
      header = "#[expect(clippy::expect_used)]";
      lints = ["clippy::expect_used"]; reason = None;
      owner_kind = "expression";
      owner = "Response::builder()" }
  let expect_schema () : expect_attr =
    { source = "rmcp-client/src/bin/test_streamable_http_server.rs";
      header = "#[expect(clippy::expect_used)]";
      lints = ["clippy::expect_used"]; reason = None;
      owner_kind = "statement";
      owner = "let schema: JsonObject = serde_json::from_value(json!({" }
  let expect_output_schema () : expect_attr =
    { source = "rmcp-client/src/bin/test_streamable_http_server.rs";
      header = "#[expect(clippy::expect_used)]";
      lints = ["clippy::expect_used"]; reason = None;
      owner_kind = "statement";
      owner = "let output_schema: JsonObject = serde_json::from_value(json!({" }
  let all = [
    expect_response_builder ();
    expect_schema ();
    expect_output_schema ();
  ]
end

module RmcpClientSrcBoundedStdioTransport = struct
  let expect_send () : expect_attr =
    { source = "rmcp-client/src/bounded_stdio_transport.rs";
      header = "#[expect( clippy::await_holding_invalid_type, reason = \"complete JSON-RPC frames must hold the stdin lock across writes\" )]";
      lints = ["clippy::await_holding_invalid_type"]; reason = Some "complete JSON-RPC frames must hold the stdin lock across writes";
      owner_kind = "fn";
      owner = "fn send(" }
  let all = [
    expect_send ();
  ]
end

module RmcpClientSrcOauth = struct
  let expect_persist_if_needed () : expect_attr =
    { source = "rmcp-client/src/oauth.rs";
      header = "#[expect( clippy::await_holding_invalid_type, reason = \"AuthorizationManager async access must be serialized through its mutex\" )]";
      lints = ["clippy::await_holding_invalid_type"]; reason = Some "AuthorizationManager async access must be serialized through its mutex";
      owner_kind = "fn";
      owner = "pub(crate) async fn persist_if_needed(&self) -> Result<()> {" }
  let all = [
    expect_persist_if_needed ();
  ]
end

module RmcpClientSrcOauthRefreshTransaction = struct
  let expect_refresh_transaction () : expect_attr =
    { source = "rmcp-client/src/oauth/refresh_transaction.rs";
      header = "#[expect( clippy::await_holding_invalid_type, reason = \"AuthorizationManager async access must be serialized through its Tokio mutex\" )]";
      lints = ["clippy::await_holding_invalid_type"]; reason = Some "AuthorizationManager async access must be serialized through its Tokio mutex";
      owner_kind = "fn";
      owner = "async fn refresh_transaction<K: KeyringStore + Clone + 'static>(" }
  let all = [
    expect_refresh_transaction ();
  ]
end

module RmcpClientSrcOauthRuntime = struct
  let expect_cleanup_access_token () : expect_attr =
    { source = "rmcp-client/src/oauth/runtime.rs";
      header = "#[expect( clippy::await_holding_invalid_type, reason = \"cleanup must follow an in-flight refresh under the manager lock\" )]";
      lints = ["clippy::await_holding_invalid_type"]; reason = Some "cleanup must follow an in-flight refresh under the manager lock";
      owner_kind = "fn";
      owner = "pub(crate) async fn cleanup_access_token(&self) -> Option<String> {" }
  let expect_refresh_if_needed () : expect_attr =
    { source = "rmcp-client/src/oauth/runtime.rs";
      header = "#[expect( clippy::await_holding_invalid_type, reason = \"AuthorizationManager access follows RMCP's manager-before-credential lock order\" )]";
      lints = ["clippy::await_holding_invalid_type"]; reason = Some "AuthorizationManager access follows RMCP's manager-before-credential lock order";
      owner_kind = "fn";
      owner = "pub(crate) async fn refresh_if_needed(&self) -> Result<()> {" }
  let all = [
    expect_cleanup_access_token ();
    expect_refresh_if_needed ();
  ]
end

module RmcpClientSrcOauthTestsPersistorTests = struct
  let expect_resolved_keyring_read_error_preserves_in_memory_credentials () : expect_attr =
    { source = "rmcp-client/src/oauth/tests/persistor_tests.rs";
      header = "#[expect( clippy::await_holding_invalid_type, reason = \"AuthorizationManager async access must be serialized through its Tokio mutex\" )]";
      lints = ["clippy::await_holding_invalid_type"]; reason = Some "AuthorizationManager async access must be serialized through its Tokio mutex";
      owner_kind = "fn";
      owner = "async fn resolved_keyring_read_error_preserves_in_memory_credentials() -> Result<()> {" }
  let expect_coordinated_provider_timeout_excludes_lock_wait () : expect_attr =
    { source = "rmcp-client/src/oauth/tests/persistor_tests.rs";
      header = "#[expect( clippy::await_holding_invalid_type, reason = \"AuthorizationManager async access must be serialized through its Tokio mutex\" )]";
      lints = ["clippy::await_holding_invalid_type"]; reason = Some "AuthorizationManager async access must be serialized through its Tokio mutex";
      owner_kind = "fn";
      owner = "async fn coordinated_provider_timeout_excludes_lock_wait() -> Result<()> {" }
  let expect_cancelled_reactive_waiter_never_exchanges_tokens () : expect_attr =
    { source = "rmcp-client/src/oauth/tests/persistor_tests.rs";
      header = "#[expect( clippy::await_holding_invalid_type, reason = \"hold the manager to exercise cancellable admission\" )]";
      lints = ["clippy::await_holding_invalid_type"]; reason = Some "hold the manager to exercise cancellable admission";
      owner_kind = "fn";
      owner = "async fn cancelled_reactive_waiter_never_exchanges_tokens() -> Result<()> {" }
  let expect_legacy_persistence_preserves_new_login_and_logout () : expect_attr =
    { source = "rmcp-client/src/oauth/tests/persistor_tests.rs";
      header = "#[expect( clippy::await_holding_invalid_type, reason = \"exercise the existing manager-locked refresh before the persistence hook\" )]";
      lints = ["clippy::await_holding_invalid_type"]; reason = Some "exercise the existing manager-locked refresh before the persistence hook";
      owner_kind = "fn";
      owner = "async fn legacy_persistence_preserves_new_login_and_logout() -> Result<()> {" }
  let expect_assert_legacy_file_refreshes () : expect_attr =
    { source = "rmcp-client/src/oauth/tests/persistor_tests.rs";
      header = "#[expect( clippy::await_holding_invalid_type, reason = \"exercise the existing manager-locked refresh before the persistence hook\" )]";
      lints = ["clippy::await_holding_invalid_type"]; reason = Some "exercise the existing manager-locked refresh before the persistence hook";
      owner_kind = "fn";
      owner = "async fn assert_legacy_file_refreshes(requested_name: &str, stored_name: &str) -> Result<()> {" }
  let all = [
    expect_resolved_keyring_read_error_preserves_in_memory_credentials ();
    expect_coordinated_provider_timeout_excludes_lock_wait ();
    expect_cancelled_reactive_waiter_never_exchanges_tokens ();
    expect_legacy_persistence_preserves_new_login_and_logout ();
    expect_assert_legacy_file_refreshes ();
  ]
end

module RmcpClientSrcOauthTestsTelemetryTests = struct
  let expect_legacy_refresh_persistence_records_each_write_once () : expect_attr =
    { source = "rmcp-client/src/oauth/tests/telemetry_tests.rs";
      header = "#[expect( clippy::await_holding_invalid_type, reason = \"The legacy authorization manager serializes refresh through its Tokio mutex\" )]";
      lints = ["clippy::await_holding_invalid_type"]; reason = Some "The legacy authorization manager serializes refresh through its Tokio mutex";
      owner_kind = "fn";
      owner = "async fn legacy_refresh_persistence_records_each_write_once() -> Result<()> {" }
  let all = [
    expect_legacy_refresh_persistence_records_each_write_once ();
  ]
end

module RmcpClientSrcUserVerificationCancellationTests = struct
  let expect_shutdown_wins_over_a_coalesced_recovery_waiter () : expect_attr =
    { source = "rmcp-client/src/user_verification_cancellation_tests.rs";
      header = "#[expect( clippy::await_holding_invalid_type, reason = \"hold the state lock while queuing recovery and shutdown in a deterministic order\" )]";
      lints = ["clippy::await_holding_invalid_type"]; reason = Some "hold the state lock while queuing recovery and shutdown in a deterministic order";
      owner_kind = "fn";
      owner = "async fn shutdown_wins_over_a_coalesced_recovery_waiter() -> anyhow::Result<()> {" }
  let expect_blocked_oauth_persistence_does_not_retain_the_installed_service () : expect_attr =
    { source = "rmcp-client/src/user_verification_cancellation_tests.rs";
      header = "#[expect( clippy::await_holding_invalid_type, reason = \"hold the OAuth manager lock to simulate blocked persistence during shutdown\" )]";
      lints = ["clippy::await_holding_invalid_type"]; reason = Some "hold the OAuth manager lock to simulate blocked persistence during shutdown";
      owner_kind = "fn";
      owner = "async fn blocked_oauth_persistence_does_not_retain_the_installed_service() -> anyhow::Result<()> {" }
  let all = [
    expect_shutdown_wins_over_a_coalesced_recovery_waiter ();
    expect_blocked_oauth_persistence_does_not_retain_the_installed_service ();
  ]
end

let all_attrs =
  RmcpClientSrcBinRmcpTestServer.all @ RmcpClientSrcBinTestStdioServer.all @ RmcpClientSrcBinTestStreamableHttpServer.all @ RmcpClientSrcBoundedStdioTransport.all @ RmcpClientSrcOauth.all @ RmcpClientSrcOauthRefreshTransaction.all @ RmcpClientSrcOauthRuntime.all @ RmcpClientSrcOauthTestsPersistorTests.all @ RmcpClientSrcOauthTestsTelemetryTests.all @ RmcpClientSrcUserVerificationCancellationTests.all
let total_lints = total_lints_of all_attrs
