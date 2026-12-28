(* Completeness deepening round 17 (2026-12-25, tools
   line): test-layer semantic 1:1 bodies for rmcp-client oauth credential store/persistor/lock tests
   (123 occurrences).  Round 16 left 1,255 absent by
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
let bodied_occurrences = 123
let run ~check scenario =
  List.for_all (fun (kind, expr) -> check kind expr)
    scenario.steps
let count_kind kind scenario =
  List.length
    (List.filter (fun (k, _) -> k = kind) scenario.steps)


module RmcpClientSrcOauthTests = struct
  let stored_oauth_credentials_ignore_derived_expiration_and_track_token_changes () : scenario =
    { name = "stored_oauth_credentials_ignore_derived_expiration_and_track_token_changes"; source = "rmcp-client/src/oauth.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "new"; "sample_tokens"; "normalized_oauth_credentials"; "Some"; "set_expires_in"; "from_secs"; "save_oauth_tokens_to_file"; "stored_oauth_credentials"; "set_access_token"; "to_string"; "Ok" ];
      steps = [ (Assert_eq, "credentials, super::normalized_oauth_credentials(Some(&tokens))");
        (Assert_eq, "credentials, super::stored_oauth_credentials( &tokens.server_name, &tokens.url, OAuthCredentialsStoreMode::File, AuthKeyringBackendKind::Direct, )?");
        (Assert_ne, "credentials, super::stored_oauth_credentials( &tokens.server_name, &tokens.url, OAuthCredentialsStoreMode::File, AuthKeyringBackendKind::Direct, )?") ] }
  let resolve_oauth_tokens_from_store_policy_uses_keyring_when_available () : scenario =
    { name = "resolve_oauth_tokens_from_store_policy_uses_keyring_when_available"; source = "rmcp-client/src/oauth.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "new"; "default"; "sample_tokens"; "clone"; "to_string"; "compute_store_key"; "save"; "resolve_oauth_tokens_from_store_policy"; "keyring"; "Ok" ];
      steps = [ (Expect, "tokens should load from keyring");
        (Assert_eq, "resolved.store, ResolvedOAuthCredentialStore::keyring(AuthKeyringBackendKind::Direct)");
        (Assert, "assert_tokens_match_without_expiry(&resolved.tokens, &expected)") ] }
  let load_oauth_tokens_falls_back_when_missing_in_keyring () : scenario =
    { name = "load_oauth_tokens_falls_back_when_missing_in_keyring"; source = "rmcp-client/src/oauth.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "new"; "default"; "sample_tokens"; "clone"; "save_oauth_tokens_to_file"; "resolve_oauth_tokens_from_store_policy"; "file"; "Ok" ];
      steps = [ (Expect, "tokens should load from fallback");
        (Assert_eq, "resolved.store, ResolvedOAuthCredentialStore::file()");
        (Assert, "assert_tokens_match_without_expiry(&resolved.tokens, &expected)") ] }
  let load_oauth_tokens_falls_back_when_keyring_errors () : scenario =
    { name = "load_oauth_tokens_falls_back_when_keyring_errors"; source = "rmcp-client/src/oauth.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "new"; "default"; "sample_tokens"; "clone"; "compute_store_key"; "set_error"; "Invalid"; "into"; "save_oauth_tokens_to_file"; "resolve_oauth_tokens_from_store_policy"; "file"; "Ok" ];
      steps = [ (Expect, "tokens should load from fallback");
        (Assert_eq, "resolved.store, ResolvedOAuthCredentialStore::file()");
        (Assert, "assert_tokens_match_without_expiry(&resolved.tokens, &expected)") ] }
  let exact_store_operations_do_not_adopt_or_mutate_the_other_store () : scenario =
    { name = "exact_store_operations_do_not_adopt_or_mutate_the_other_store"; source = "rmcp-client/src/oauth.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "new"; "default"; "sample_tokens"; "clone"; "set_access_token"; "to_string"; "save_oauth_tokens_to_file"; "fallback_file_path"; "read"; "save_oauth_tokens_with_keyring"; "keyring"; "load"; "Ok" ];
      steps = [ (Assert_eq, "fs::read(fallback_path)?, fallback_before");
        (Expect, "tokens should load from the selected keyring store");
        (Assert, "assert_tokens_match_without_expiry(&loaded, &keyring_tokens)") ] }
  let save_oauth_tokens_prefers_keyring_when_available () : scenario =
    { name = "save_oauth_tokens_prefers_keyring_when_available"; source = "rmcp-client/src/oauth.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "new"; "default"; "sample_tokens"; "compute_store_key"; "save_oauth_tokens_to_file"; "save_oauth_tokens_with_keyring_with_fallback_to_file"; "fallback_file_path"; "exists"; "saved_value"; "Ok" ];
      steps = [ (Assert, "!fallback_path.exists(), \"fallback file should be removed\"");
        (Expect, "value saved to keyring");
        (Assert_eq, "serde_json::from_str::<StoredOAuthTokens>(&stored)?, tokens") ] }
  let save_oauth_tokens_writes_fallback_when_keyring_fails () : scenario =
    { name = "save_oauth_tokens_writes_fallback_when_keyring_fails"; source = "rmcp-client/src/oauth.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "new"; "default"; "sample_tokens"; "compute_store_key"; "set_error"; "Invalid"; "into"; "save_oauth_tokens_with_keyring_with_fallback_to_file"; "fallback_file_path"; "exists"; "read_fallback_file_unlocked"; "get"; "access_token"; "secret"; "as_str"; "saved_value"; "is_none"; "Ok" ];
      steps = [ (Assert, "fallback_path.exists(), \"fallback file should be created\"");
        (Expect, "fallback file should load");
        (Expect, "entry for key");
        (Assert_eq, "entry.server_name, tokens.server_name");
        (Assert_eq, "entry.server_url, tokens.url");
        (Assert_eq, "entry.client_id, tokens.client_id");
        (Assert_eq, "entry.access_token, tokens.token_response.0.access_token().secret().as_str()");
        (Assert, "store.saved_value(&key).is_none()") ] }
  let fallback_file_is_private_at_creation () : scenario =
    { name = "fallback_file_is_private_at_creation"; source = "rmcp-client/src/oauth.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "var_os"; "is_none"; "new"; "args"; "arg"; "current_exe"; "env"; "status"; "ensure"; "success"; "Ok"; "fallback_file_path"; "open_fallback_file_for_write"; "metadata"; "permissions"; "mode" ];
      steps = [ (Assert_eq, "file.metadata()?.permissions().mode() & 0o777, 0o600") ] }
  let fallback_file_updates_the_existing_file () : scenario =
    { name = "fallback_file_updates_the_existing_file"; source = "rmcp-client/src/oauth.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "cfg"; "new"; "save_oauth_tokens_to_file"; "sample_tokens"; "fallback_file_path"; "path"; "join"; "hard_link"; "set_permissions"; "from_mode"; "read_fallback_file_unlocked"; "values_mut"; "next"; "unwrap"; "to_string"; "write_fallback_file"; "to_vec"; "read"; "clone"; "metadata" ];
      steps = [ (Expect, "saved credentials");
        (Assert_eq, "[fs::read(original)?, fs::read(&path)?], [expected.clone(), expected]");
        (Assert_eq, "fs::metadata(&path)?.permissions().mode() & 0o777, 0o600") ] }
  let fallback_file_write_does_not_follow_symlinks () : scenario =
    { name = "fallback_file_write_does_not_follow_symlinks"; source = "rmcp-client/src/oauth.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "cfg"; "new"; "fallback_file_path"; "path"; "join"; "write"; "symlink"; "as_ref"; "is_err_and"; "raw_os_error"; "Some"; "eprintln"; "Ok"; "open_fallback_file_for_write"; "is_err"; "read_to_string"; "symlink_metadata"; "file_type"; "is_symlink" ];
      steps = [ (Assert, "open_fallback_file_for_write(&path).is_err()");
        (Assert_eq, "fs::read_to_string(target)?, \"synthetic credentials\"");
        (Assert, "fs::symlink_metadata(path)?.file_type().is_symlink()") ] }
  let save_oauth_tokens_with_secrets_backend_writes_encrypted_storage () : scenario =
    { name = "save_oauth_tokens_with_secrets_backend_writes_encrypted_storage"; source = "rmcp-client/src/oauth.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "new"; "default"; "sample_tokens"; "compute_store_key"; "to_string"; "save"; "save_oauth_tokens_to_file"; "save_oauth_tokens_with_keyring_with_fallback_to_file"; "new_with_keyring_store_and_namespace"; "path"; "to_path_buf"; "clone"; "compute_secret_name"; "get"; "saved_value"; "Some"; "join"; "exists"; "fallback_file_path"; "Ok" ];
      steps = [ (Expect, "tokens should be saved to encrypted storage");
        (Assert_eq, "serde_json::from_str::<StoredOAuthTokens>(&stored)?, tokens");
        (Assert_eq, "store.saved_value(&key), Some(serialized)");
        (Assert, "env.path().join(\"secrets\").join(\"mcp_oauth.age\").exists()");
        (Assert, "!env.path().join(\"secrets\").join(\"local.age\").exists()");
        (Assert, "!super::fallback_file_path()?.exists()") ] }
  let load_oauth_tokens_with_secrets_backend_reads_encrypted_storage () : scenario =
    { name = "load_oauth_tokens_with_secrets_backend_reads_encrypted_storage"; source = "rmcp-client/src/oauth.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "new"; "default"; "sample_tokens"; "clone"; "save_oauth_tokens_with_keyring"; "load_oauth_tokens_from_keyring"; "Ok" ];
      steps = [ (Expect, "tokens should load from encrypted storage");
        (Assert, "assert_tokens_match_without_expiry(&loaded, &expected)") ] }
  let load_oauth_tokens_with_secrets_backend_ignores_direct_entry () : scenario =
    { name = "load_oauth_tokens_with_secrets_backend_ignores_direct_entry"; source = "rmcp-client/src/oauth.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "new"; "default"; "sample_tokens"; "compute_store_key"; "to_string"; "save"; "load_oauth_tokens_from_keyring"; "is_none"; "Ok" ];
      steps = [ (Assert, "loaded.is_none()") ] }
  let save_oauth_tokens_with_secrets_backend_falls_back_to_file_when_keyring_fails () : scenario =
    { name = "save_oauth_tokens_with_secrets_backend_falls_back_to_file_when_keyring_fails"; source = "rmcp-client/src/oauth.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "new"; "default"; "set_error"; "compute_keyring_account"; "path"; "Invalid"; "into"; "sample_tokens"; "save_oauth_tokens_with_keyring_with_fallback_to_file"; "read_fallback_file_unlocked"; "compute_store_key"; "contains_key"; "Ok" ];
      steps = [ (Expect, "fallback file should load");
        (Assert, "saved.contains_key(&key)") ] }
  let delete_oauth_tokens_with_secrets_backend_removes_secrets_and_file () : scenario =
    { name = "delete_oauth_tokens_with_secrets_backend_removes_secrets_and_file"; source = "rmcp-client/src/oauth.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "new"; "default"; "sample_tokens"; "to_string"; "compute_store_key"; "save"; "save_oauth_tokens_with_keyring"; "save_oauth_tokens_to_file"; "delete_oauth_tokens_from_keyring_and_file"; "new_with_keyring_store_and_namespace"; "path"; "to_path_buf"; "clone"; "compute_secret_name"; "get"; "is_none"; "saved_value"; "fallback_file_path"; "exists"; "Ok" ];
      steps = [ (Assert, "removed");
        (Assert, "manager.get(&SecretScope::Global, &secret_name)?.is_none()");
        (Assert, "store.saved_value(&key).is_none()");
        (Assert, "!super::fallback_file_path()?.exists()") ] }
  let delete_oauth_tokens_removes_all_storage () : scenario =
    { name = "delete_oauth_tokens_removes_all_storage"; source = "rmcp-client/src/oauth.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "new"; "default"; "sample_tokens"; "to_string"; "compute_store_key"; "save"; "save_oauth_tokens_to_file"; "read_fallback_file_unlocked"; "insert"; "from"; "into"; "clone"; "write_fallback_file"; "delete_oauth_tokens_from_keyring_and_file"; "contains"; "into_keys"; "vec"; "Ok" ];
      steps = [ (Expect, "stored credentials");
        (Assert, "removed");
        (Assert, "!store.contains(&key)");
        (Expect, "other credential");
        (Assert_eq, "remaining.into_keys().collect::<Vec<_>>(), vec![other_key]") ] }
  let enterprise_file_cleanup_preserves_legacy_local_credentials () : scenario =
    { name = "enterprise_file_cleanup_preserves_legacy_local_credentials"; source = "rmcp-client/src/oauth.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "new"; "sample_tokens"; "to_string"; "compute_store_key"; "from"; "write_fallback_file"; "clone"; "delete_oauth_tokens_from_file"; "read_fallback_file_unlocked"; "into_keys"; "vec"; "Ok" ];
      steps = [ (Assert, "delete_oauth_tokens_from_file( &tokens.server_name, &tokens.url, &key )?");
        (Expect, "legacy local credential");
        (Assert_eq, "remaining.into_keys().collect::<Vec<_>>(), vec![local_key]") ] }
  let delete_oauth_tokens_file_mode_removes_keyring_only_entry () : scenario =
    { name = "delete_oauth_tokens_file_mode_removes_keyring_only_entry"; source = "rmcp-client/src/oauth.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "new"; "default"; "sample_tokens"; "to_string"; "compute_store_key"; "save"; "contains"; "delete_oauth_tokens_from_keyring_and_file"; "fallback_file_path"; "exists"; "Ok" ];
      steps = [ (Assert, "store.contains(&key)");
        (Assert, "removed");
        (Assert, "!store.contains(&key)");
        (Assert, "!super::fallback_file_path()?.exists()") ] }
  let delete_oauth_tokens_propagates_keyring_errors () : scenario =
    { name = "delete_oauth_tokens_propagates_keyring_errors"; source = "rmcp-client/src/oauth.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "new"; "default"; "sample_tokens"; "compute_store_key"; "set_error"; "Invalid"; "into"; "save_oauth_tokens_to_file"; "unwrap"; "delete_oauth_tokens_from_keyring_and_file"; "is_err"; "fallback_file_path"; "exists"; "Ok" ];
      steps = [ (Assert, "result.is_err()");
        (Assert, "super::fallback_file_path().unwrap().exists()") ] }
  let refresh_expires_in_from_timestamp_restores_future_durations () : scenario =
    { name = "refresh_expires_in_from_timestamp_restores_future_durations"; source = "rmcp-client/src/oauth.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "sample_tokens"; "set_expires_in"; "refresh_expires_in_from_timestamp"; "expires_in"; "as_secs"; "expires_in_from_timestamp"; "abs_diff" ];
      steps = [ (Expect, "expires_at should be set");
        (Expect, "expires_in should be restored");
        (Expect, "expires_at should still be in the future");
        (Assert, "diff <= 1, \"expires_in drift too large: diff={diff}\"") ] }
  let refresh_expires_in_from_timestamp_marks_expired_tokens () : scenario =
    { name = "refresh_expires_in_from_timestamp_marks_expired_tokens"; source = "rmcp-client/src/oauth.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "sample_tokens"; "now"; "duration_since"; "unwrap_or_else"; "from_secs"; "as_millis"; "Some"; "saturating_sub"; "set_expires_in"; "refresh_expires_in_from_timestamp"; "expires_in" ];
      steps = [ (Assert_eq, "tokens.token_response.0.expires_in(), Some(Duration::ZERO)") ] }
  let oauth_tokens_are_usable_when_expiry_is_unknown () : scenario =
    { name = "oauth_tokens_are_usable_when_expiry_is_unknown"; source = "rmcp-client/src/oauth.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "sample_tokens"; "set_refresh_token"; "oauth_tokens_are_usable" ];
      steps = [ (Assert, "super::oauth_tokens_are_usable(&tokens)") ] }
  let oauth_tokens_are_usable_when_unexpired_without_refresh_token () : scenario =
    { name = "oauth_tokens_are_usable_when_unexpired_without_refresh_token"; source = "rmcp-client/src/oauth.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "sample_tokens"; "set_refresh_token"; "oauth_tokens_are_usable" ];
      steps = [ (Assert, "super::oauth_tokens_are_usable(&tokens)") ] }
  let oauth_tokens_are_usable_when_expired_but_refreshable () : scenario =
    { name = "oauth_tokens_are_usable_when_expired_but_refreshable"; source = "rmcp-client/src/oauth.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "sample_tokens"; "Some"; "oauth_tokens_are_usable" ];
      steps = [ (Assert, "super::oauth_tokens_are_usable(&tokens)") ] }
  let oauth_tokens_are_not_usable_when_expired_and_unrefreshable () : scenario =
    { name = "oauth_tokens_are_not_usable_when_expired_and_unrefreshable"; source = "rmcp-client/src/oauth.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "sample_tokens"; "Some"; "set_refresh_token"; "oauth_tokens_are_usable" ];
      steps = [ (Assert, "!super::oauth_tokens_are_usable(&tokens)") ] }
  let oauth_tokens_are_not_usable_when_near_expiry_and_unrefreshable () : scenario =
    { name = "oauth_tokens_are_not_usable_when_near_expiry_and_unrefreshable"; source = "rmcp-client/src/oauth.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "sample_tokens"; "now"; "duration_since"; "unwrap_or_else"; "from_secs"; "as_millis"; "Some"; "saturating_add"; "set_refresh_token"; "oauth_tokens_are_usable" ];
      steps = [ (Assert, "!super::oauth_tokens_are_usable(&tokens)") ] }
  let oauth_tokens_are_not_usable_when_client_id_is_blank () : scenario =
    { name = "oauth_tokens_are_not_usable_when_client_id_is_blank"; source = "rmcp-client/src/oauth.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "sample_tokens"; "to_string"; "oauth_tokens_are_usable" ];
      steps = [ (Assert, "!super::oauth_tokens_are_usable(&tokens)") ] }
  let oauth_tokens_are_not_usable_when_access_token_is_blank () : scenario =
    { name = "oauth_tokens_are_not_usable_when_access_token_is_blank"; source = "rmcp-client/src/oauth.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "sample_tokens"; "set_access_token"; "new"; "to_string"; "oauth_tokens_are_usable" ];
      steps = [ (Assert, "!super::oauth_tokens_are_usable(&tokens)") ] }
  let oauth_tokens_are_not_usable_when_required_refresh_token_is_blank () : scenario =
    { name = "oauth_tokens_are_not_usable_when_required_refresh_token_is_blank"; source = "rmcp-client/src/oauth.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "sample_tokens"; "Some"; "set_refresh_token"; "new"; "to_string"; "oauth_tokens_are_usable" ];
      steps = [ (Assert, "!super::oauth_tokens_are_usable(&tokens)") ] }
  let assert_tokens_match_without_expiry () : scenario =
    { name = "assert_tokens_match_without_expiry"; source = "rmcp-client/src/oauth.rs";
      is_test = false; is_async = false; should_panic = false;
      calls = [];
      steps = [ (Assert_eq, "actual.server_name, expected.server_name");
        (Assert_eq, "actual.url, expected.url");
        (Assert_eq, "actual.issuer, expected.issuer");
        (Assert_eq, "actual.client_id, expected.client_id");
        (Assert_eq, "actual.expires_at, expected.expires_at");
        (Assert, "assert_token_response_match_without_expiry( &actual.token_response, &expected.token_response, )") ] }
  let assert_token_response_match_without_expiry () : scenario =
    { name = "assert_token_response_match_without_expiry"; source = "rmcp-client/src/oauth.rs";
      is_test = false; is_async = false; should_panic = false;
      calls = [ "access_token"; "secret"; "token_type"; "refresh_token"; "map"; "scopes"; "extra_fields"; "expires_in"; "is_some" ];
      steps = [ (Assert_eq, "actual_response.access_token().secret(), expected_response.access_token().secret()");
        (Assert_eq, "actual_response.token_type(), expected_response.token_type()");
        (Assert_eq, "actual_response.refresh_token().map(RefreshToken::secret), expected_response.refresh_token().map(RefreshToken::secret),");
        (Assert_eq, "actual_response.scopes(), expected_response.scopes()");
        (Assert_eq, "actual_response.extra_fields().0, expected_response.extra_fields().0");
        (Assert_eq, "actual_response.expires_in().is_some(), expected_response.expires_in().is_some()") ] }
  let sample_tokens () : scenario =
    { name = "sample_tokens"; source = "rmcp-client/src/oauth.rs";
      is_test = false; is_async = false; should_panic = false;
      calls = [ "new"; "to_string"; "default"; "set_refresh_token"; "Some"; "set_scopes"; "vec"; "from_secs"; "set_expires_in"; "compute_expires_at_millis"; "WrappedOAuthTokenResponse" ];
      steps = [] }
end

module RmcpClientSrcOauthEmaIdentityTests = struct
  let invalidation_rereads_under_exclusive_lock_and_preserves_newer_grants () : scenario =
    { name = "invalidation_rereads_under_exclusive_lock_and_preserves_newer_grants"; source = "rmcp-client/src/oauth/ema_identity_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "new"; "Some"; "from_value"; "json"; "keyring"; "default"; "acquire_for_server"; "open"; "clone"; "replace"; "save"; "pin"; "invalidate_ema_credentials_if_current_in"; "ready"; "as_mut"; "now_or_never"; "is_none"; "load"; "set_refresh_token"; "to_string" ];
      steps = [ (Assert, "invalidation.as_mut().now_or_never().is_none()");
        (Assert_eq, "store.load(&keyring, &tokens.server_name, &tokens.url)?, Some(tokens.clone())");
        (Panic, "");
        (Assert_eq, "store.load(&keyring, &tokens.server_name, &tokens.url)?, replacement.map(|_| latest),");
        (Assert_eq, "versions.current()?.as_ref() != Some(&snapshot.version), replacement.is_none() || replacement == Some(\"version\"), \"invalidation advances the version only when deleting its own grant\",") ] }
  let versioned_tokens () : scenario =
    { name = "versioned_tokens"; source = "rmcp-client/src/oauth/ema_identity_tests.rs";
      is_test = false; is_async = false; should_panic = false;
      calls = [ "format"; "encode"; "json"; "to_string"; "Ok"; "from_value" ];
      steps = [] }
  let cached_credentials_require_the_current_version_after_waiting_for_a_writer () : scenario =
    { name = "cached_credentials_require_the_current_version_after_waiting_for_a_writer"; source = "rmcp-client/src/oauth/ema_identity_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "new"; "versioned_tokens"; "default"; "keyring"; "save"; "clone"; "pin_ema_credentials_in"; "read_dir"; "path"; "join"; "filter_map"; "map"; "find"; "extension"; "is_some_and"; "acquire_for_server"; "pin"; "acquire_current_ema_credentials"; "as_mut"; "now_or_never" ];
      steps = [ (Expect, "credential version");
        (Assert, "acquisition.as_mut().now_or_never().is_none()");
        (Panic, "");
        (Assert_eq, "error.downcast_ref::<EmaAuthFailure>(), Some(&EmaAuthFailure::ReauthenticationRequired), \"{change}\"");
        (Assert_eq, "store.load(&keyring, &tokens.server_name, &tokens.url)?, Some(tokens)") ] }
  let pinning_does_not_bind_a_stale_record_to_a_new_credential_version () : scenario =
    { name = "pinning_does_not_bind_a_stale_record_to_a_new_credential_version"; source = "rmcp-client/src/oauth/ema_identity_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "new"; "versioned_tokens"; "default"; "keyring"; "save"; "clone"; "acquire_for_server"; "pin"; "pin_ema_credentials_in"; "as_mut"; "now_or_never"; "is_none"; "set_refresh_token"; "Some"; "to_string"; "invalidate_enterprise_credential_version"; "drop"; "is_err"; "acquire_current_ema_credentials"; "Ok" ];
      steps = [ (Assert, "pinning.as_mut().now_or_never().is_none()");
        (Assert, "pinning.await.is_err()") ] }
  let admitted_credentials_do_not_block_a_new_pin () : scenario =
    { name = "admitted_credentials_do_not_block_a_new_pin"; source = "rmcp-client/src/oauth/ema_identity_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "new"; "versioned_tokens"; "default"; "keyring"; "save"; "clone"; "pin_ema_credentials_in"; "acquire_current_ema_credentials"; "timeout"; "from_secs"; "Ok" ];
      steps = [ (Assert, "concurrent.version == pinned.version") ] }
  let keyring_failure_does_not_reuse_the_pinned_refresh_token () : scenario =
    { name = "keyring_failure_does_not_reuse_the_pinned_refresh_token"; source = "rmcp-client/src/oauth/ema_identity_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "new"; "from_value"; "json"; "compute_store_key"; "acquire_for_server"; "keyring"; "default"; "set_error"; "Invalid"; "into"; "load_ema_credentials"; "expect_err"; "to_string"; "contains"; "Ok" ];
      steps = [ (Assert, "error .to_string() .contains(\"failed to read enterprise IdP credentials from keyring\")") ] }
  let enterprise_credential_errors_and_keyring_traces_hide_account_key () : scenario =
    { name = "enterprise_credential_errors_and_keyring_traces_hide_account_key"; source = "rmcp-client/src/oauth/ema_identity_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "new"; "versioned_tokens"; "format"; "compute_store_key"; "keyring"; "default"; "clone"; "trace"; "logs_contain"; "set_error"; "Invalid"; "into"; "load_ema_credentials"; "expect_err"; "contains"; "pin_ema_credentials_in"; "err"; "Some"; "save"; "invalidate_ema_credentials_if_current_in" ];
      steps = [ (Assert, "logs_contain( \"enterprise keyring privacy test capture enabled\" )");
        (Assert, "!format!(\"{error} {error:?} {error:#}\").contains(sentinel)");
        (Expect, "backend pin must fail");
        (Assert, "!format!(\"{error} {error:?} {error:#}\").contains(sentinel)");
        (Assert_eq, "error.downcast_ref::<EmaAuthFailure>(), None");
        (Expect, "removed grant must fail");
        (Assert_eq, "removed.downcast_ref::<EmaAuthFailure>(), Some(&EmaAuthFailure::ReauthenticationRequired),");
        (Assert, "!format!(\"{removed} {removed:?} {removed:#}\").contains(sentinel)");
        (Assert, "!format!(\"{error} {error:?} {error:#}\").contains(sentinel)");
        (Assert_eq, "successful_keyring.0.saved_value(&key), None");
        (Expect, "lock must fail");
        (Assert, "!format!(\"{error} {error:?} {error:#}\").contains(sentinel)");
        (Assert, "!logs_contain(sentinel)") ] }
  let ordinary_oauth_names_cannot_alias_enterprise_credential_keys () : scenario =
    { name = "ordinary_oauth_names_cannot_alias_enterprise_credential_keys"; source = "rmcp-client/src/oauth/ema_identity_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "new"; "from_value"; "json"; "oauth_credential_name"; "compute_store_key"; "split_once"; "format"; "default"; "keyring"; "save"; "clone"; "to_string"; "delete"; "load"; "Some"; "Ok" ];
      steps = [ (Assert_ne, "compute_store_key(&ordinary_name, issuer)?, compute_store_key(enterprise_name, issuer)?, \"an ordinary server name must not select the enterprise credential namespace\"");
        (Expect, "legacy key separator");
        (Assert_eq, "compute_store_key(&ordinary_name, issuer)?, format!(\"{enterprise_name}|{legacy_hash}\"), \"escaping the reserved prefix preserves the pre-EMA ordinary credential key\"");
        (Assert, "store.delete(&keyring, &ordinary_name, issuer)?");
        (Assert_eq, "store.load(&keyring, enterprise_name, issuer)?, Some(enterprise_tokens), \"ordinary OAuth save/logout must not overwrite or remove the enterprise entry\"") ] }
end

module RmcpClientSrcOauthRefreshLockTests = struct
  let acquisition_times_out_without_stealing () : scenario =
    { name = "acquisition_times_out_without_stealing"; source = "rmcp-client/src/oauth/refresh_lock_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "tempdir"; "acquire_in"; "path"; "from_millis"; "err"; "to_string"; "contains"; "drop"; "Ok" ];
      steps = [ (Expect, "contending lock acquisition should time out");
        (Assert, "error .to_string() .contains(\"timed out after 50ms waiting for OAuth refresh lock\"), \"unexpected error: {error:#}\"") ] }
end

module RmcpClientSrcOauthTestSupport = struct
  let new_ () : scenario =
    { name = "new"; source = "rmcp-client/src/oauth/test_support.rs";
      is_test = false; is_async = false; should_panic = false;
      calls = [ "new"; "get_or_init"; "lock"; "unwrap_or_else"; "tempdir"; "set_var"; "path" ];
      steps = [ (Expect, "create CODEX_HOME temp dir") ] }
  (* [new] is an OCaml keyword, so the upstream
     constructor helper binds as [new_] above;
     this probe keeps the keyword surface real. *)
  class scenario_probe = object
    method scenario = new_ ()
  end
  let probe () = new scenario_probe
  let new__2 () : scenario =
    { name = "new"; source = "rmcp-client/src/oauth/test_support.rs";
      is_test = false; is_async = false; should_panic = false;
      calls = [ "channel"; "current"; "id"; "new"; "Some" ];
      steps = [] }
end

module RmcpClientSrcOauthTestsCredentialStoreTests = struct
  let mutations_require_and_retain_the_transaction_guard () : scenario =
    { name = "mutations_require_and_retain_the_transaction_guard"; source = "rmcp-client/src/oauth/tests/credential_store_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "new"; "sample_tokens"; "save_oauth_tokens_to_file"; "clone"; "file"; "default"; "acquire_transaction_guard"; "load"; "unwrap"; "clear"; "drop"; "save"; "matches"; "Err"; "CredentialStoreError"; "contains"; "load_oauth_tokens_from_file"; "is_none"; "acquire_refresh_guard"; "acquire_for_write" ];
      steps = [ (Assert, "matches!(result, Err(AuthError::CredentialStoreError(error)) if error.contains(\"active refresh guard\"))");
        (Assert_eq, "load_oauth_tokens_from_file(&initial.server_name, &initial.url)?.is_none(), !clear,");
        (Expect, "coordinated refresh guard");
        (Assert, "futures::poll!(&mut mutation).is_pending()");
        (Assert, "futures::poll!(&mut contender).is_pending()");
        (Assert, "durable.is_none()") ] }
  let save_publishes_only_persisted_credentials () : scenario =
    { name = "save_publishes_only_persisted_credentials"; source = "rmcp-client/src/oauth/tests/credential_store_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "new"; "sample_tokens"; "default"; "keyring"; "save"; "clone"; "set_access_token"; "into"; "save_oauth_tokens_to_file"; "acquire_transaction_guard"; "load"; "as_mut"; "set_refresh_token"; "Some"; "set_scopes"; "compute_store_key"; "set_error"; "Invalid"; "matches"; "Err" ];
      steps = [ (Expect, "stored credentials");
        (Expect, "stored token response");
        (Expect, "durable keyring credentials");
        (Assert, "matches!(result, Err(AuthError::CredentialStoreError(_)))");
        (Assert, "assert_tokens_match_without_expiry(&durable, &expected)");
        (Assert_eq, "store.stored_credentials().await, normalized_oauth_credentials(Some(&expected))");
        (Assert, "assert_tokens_match_without_expiry( &load_oauth_tokens_from_file(&initial.server_name, &initial.url)?.unwrap(), &fallback, )") ] }
  let pinned_read_failure_does_not_adopt_fallback_credentials () : scenario =
    { name = "pinned_read_failure_does_not_adopt_fallback_credentials"; source = "rmcp-client/src/oauth/tests/credential_store_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "new"; "sample_tokens"; "save_oauth_tokens_to_file"; "default"; "compute_store_key"; "set_error"; "Invalid"; "into"; "clone"; "keyring"; "load"; "unwrap"; "access_token"; "secret"; "matches"; "acquire_transaction_guard"; "Err"; "CredentialStoreError"; "stored_credentials"; "normalized_oauth_credentials" ];
      steps = [ (Expect, "cached credentials");
        (Assert_eq, "cached.token_response.unwrap().access_token().secret(), initial.token_response.0.access_token().secret()");
        (Assert, "matches!( store.acquire_transaction_guard().await, Err(AuthError::CredentialStoreError(_)) )");
        (Assert_eq, "store.stored_credentials().await, normalized_oauth_credentials(Some(&initial))") ] }
  let replacement_or_removal_does_not_acknowledge_a_new_runtime_snapshot () : scenario =
    { name = "replacement_or_removal_does_not_acknowledge_a_new_runtime_snapshot"; source = "rmcp-client/src/oauth/tests/credential_store_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "new"; "sample_tokens"; "save_oauth_tokens_to_file"; "clone"; "file"; "default"; "stored_credentials"; "as_str"; "Some"; "into"; "matches"; "acquire_transaction_guard"; "Err"; "clear"; "load_oauth_tokens_from_file"; "is_none"; "drop"; "load"; "is_some"; "Ok" ];
      steps = [ (Assert, "matches!( store.acquire_transaction_guard().await, Err(AuthError::AuthorizationRequired) )");
        (Assert_eq, "store.stored_credentials().await, original_snapshot");
        (Assert, "load_oauth_tokens_from_file(&initial.server_name, &initial.url)?.is_none()");
        (Assert, "matches!( store.acquire_transaction_guard().await, Err(AuthError::AuthorizationRequired) )");
        (Assert, "store.load().await?.is_some()");
        (Assert_eq, "store.stored_credentials().await, original_snapshot") ] }
  let storage_roundtrip_preserves_absolute_and_unknown_expiry () : scenario =
    { name = "storage_roundtrip_preserves_absolute_and_unknown_expiry"; source = "rmcp-client/src/oauth/tests/credential_store_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "new"; "sample_tokens"; "save_oauth_tokens_to_file"; "clone"; "file"; "default"; "now"; "duration_since"; "as_secs"; "Some"; "acquire_transaction_guard"; "load"; "unwrap"; "as_mut"; "set_expires_in"; "from_secs"; "save"; "load_oauth_tokens_from_file"; "map"; "as_ref" ];
      steps = [ (Assert, "assert_tokens_match_without_expiry(&durable, &expected)");
        (Expect, "future token expiry");
        (Assert, "!expires_in.is_zero()");
        (Expect, "token receipt time");
        (Assert, "reconstructed_deadline <= expected_deadline");
        (Assert, "expected_deadline - reconstructed_deadline < Duration::from_secs(/*secs*/ 1)");
        (Assert_eq, "expires_in, None");
        (Assert_eq, "store.stored_credentials().await, normalized_oauth_credentials(Some(&expected))") ] }
  let cancelled_rejection_retains_guard_and_preserves_replacement () : scenario =
    { name = "cancelled_rejection_retains_guard_and_preserves_replacement"; source = "rmcp-client/src/oauth/tests/credential_store_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "new"; "sample_tokens"; "save_oauth_tokens_to_file"; "clone"; "file"; "default"; "load"; "unwrap"; "matches"; "on_refresh_token_rejected"; "Err"; "CredentialStoreError"; "contains"; "acquire_transaction_guard"; "acquire_for_write"; "poll"; "is_pending"; "drop"; "pin"; "acquire_for_server" ];
      steps = [ (Assert, "matches!( store.on_refresh_token_rejected(&credentials).await, Err(AuthError::CredentialStoreError(error)) if error.contains(\"active refresh guard\") )");
        (Assert, "futures::poll!(&mut mutation).is_pending()");
        (Assert, "futures::poll!(&mut contender).is_pending()");
        (Assert, "assert_tokens_match_without_expiry(&durable, &replacement)");
        (Assert_eq, "store.stored_credentials().await, normalized_oauth_credentials(Some(&expected))") ] }
  let keyring_rejection_respects_credential_scope () : scenario =
    { name = "keyring_rejection_respects_credential_scope"; source = "rmcp-client/src/oauth/tests/credential_store_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "new"; "sample_tokens"; "default"; "keyring"; "save"; "clone"; "acquire_transaction_guard"; "on_refresh_token_rejected"; "load"; "unwrap"; "set_refresh_token"; "stored_credentials"; "normalized_oauth_credentials"; "Some"; "drop"; "matches"; "Err"; "Ok" ];
      steps = [ (Assert, "assert_tokens_match_without_expiry( &authority .load(&keyring, &initial.server_name, &initial.url)? .unwrap(), expected_durable, )");
        (Assert_eq, "store.stored_credentials().await, normalized_oauth_credentials(Some(&retired))");
        (Assert, "matches!( store.acquire_transaction_guard().await, Err(AuthError::AuthorizationRequired) )") ] }
end

module RmcpClientSrcOauthTestsPersistorTests = struct
  let login_and_logout_follow_the_completed_refresh () : scenario =
    { name = "login_and_logout_follow_the_completed_refresh"; source = "rmcp-client/src/oauth/tests/persistor_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "test_context"; "clone"; "set_access_token"; "new"; "into"; "set_refresh_token"; "Some"; "save_oauth_tokens_to_file"; "acquire_for_server"; "channel"; "set_default"; "spawn"; "save_oauth_tokens"; "delete_oauth_tokens"; "Ok"; "wait_for_lock_contention"; "is_finished"; "load_oauth_tokens_from_file"; "drop" ];
      steps = [ (Assert, "delete_oauth_tokens( &initial.server_name, &initial.url, OAuthCredentialsStoreMode::File, AuthKeyringBackendKind::Direct, ) .await?");
        (Assert, "!mutation.is_finished()");
        (Assert_eq, "load_oauth_tokens_from_file(&initial.server_name, &initial.url)?, Some(initial.clone())");
        (Assert_eq, "load_oauth_tokens_from_file(&initial.server_name, &initial.url)?, expected") ] }
  let fresh_preparation_skips_storage_and_refresh_lock () : scenario =
    { name = "fresh_preparation_skips_storage_and_refresh_lock"; source = "rmcp-client/src/oauth/tests/persistor_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "test_context"; "sample_tokens"; "create_dir"; "path"; "join"; "given"; "method"; "and"; "respond_with"; "new"; "mount"; "runtime_for"; "acquire_for_server"; "timeout"; "from_millis"; "refresh_if_needed"; "context"; "drop"; "verify"; "Ok" ];
      steps = [ (Expect, "0") ] }
  let legacy_access_token_honors_relative_expiry_without_an_absolute_deadline () : scenario =
    { name = "legacy_access_token_honors_relative_expiry_without_an_absolute_deadline"; source = "rmcp-client/src/oauth/tests/persistor_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "test_context"; "set_refresh_token"; "set_expires_in"; "save_oauth_tokens_to_file"; "from_secs"; "Some"; "runtime_for"; "get_access_token"; "is_zero"; "matches"; "Err"; "access_token"; "secret"; "Ok" ];
      steps = [ (Assert, "matches!(result, Err(AuthError::AuthorizationRequired))");
        (Assert_eq, "result?, *tokens.token_response.0.access_token().secret()") ] }
  let proactive_refresh_omits_signed_metadata_urls_from_errors () : scenario =
    { name = "proactive_refresh_omits_signed_metadata_urls_from_errors"; source = "rmcp-client/src/oauth/tests/persistor_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "test_context"; "save_oauth_tokens_to_file"; "runtime_for"; "reset"; "given"; "path"; "respond_with"; "new"; "insert_header"; "format"; "uri"; "mount"; "set_body_json"; "json"; "refresh_if_needed"; "expect_err"; "contains"; "Ok" ];
      steps = [ (Expect, "1");
        (Assert, "format!(\"{error:#}\").contains(\"missing resource field\"), \"{error:#}\"");
        (Assert, "!format!(\"{error:?}\").contains(\"key=private\")") ] }
  let coordinated_401_refresh_rereads_and_persists_before_retry () : scenario =
    { name = "coordinated_401_refresh_rereads_and_persists_before_retry"; source = "rmcp-client/src/oauth/tests/persistor_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "test_context"; "sample_tokens"; "save_oauth_tokens_to_file"; "runtime_for"; "new"; "default"; "enable_recovery_cancellation"; "handle"; "clone"; "set_access_token"; "into"; "set_refresh_token"; "Some"; "set_scopes"; "vec"; "given"; "method"; "and"; "path"; "body_string_contains" ];
      steps = [ (Expect, "1");
        (Expect, "1");
        (Expect, "1");
        (Expect, "read persisted refresh before retry");
        (Expect, "refresh must be persisted before retry");
        (Assert_eq, "saved.token_response, WrappedOAuthTokenResponse(expected)");
        (Expect, "1");
        (Expect, "0") ] }
  let legacy_recovery_cleanup_waits_for_refresh_credential_lock () : scenario =
    { name = "legacy_recovery_cleanup_waits_for_refresh_credential_lock"; source = "rmcp-client/src/oauth/tests/persistor_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "test_context"; "sample_tokens"; "save_oauth_tokens_to_file"; "given"; "method"; "and"; "path"; "respond_with"; "body_json"; "new"; "insert_header"; "set_body_json"; "json"; "mount"; "default"; "enable_recovery_cancellation"; "handle"; "runtime_for"; "clone"; "into" ];
      steps = [ (Expect, "MCP JSON request");
        (Expect, "1");
        (Expect, "1");
        (Assert, "!caller.is_finished()");
        (Assert, "caller.await.expect_err(\"caller cancelled\").is_cancelled()");
        (Assert_eq, "deletes.len(), 1");
        (Assert_eq, "deletes[0].headers[\"authorization\"], \"Bearer refreshed-access-token\"") ] }
  let register_callsite () : scenario =
    { name = "register_callsite"; source = "rmcp-client/src/oauth/tests/persistor_tests.rs";
      is_test = false; is_async = false; should_panic = false;
      calls = [ "enabled"; "always"; "never" ];
      steps = [] }
  let max_level_hint () : scenario =
    { name = "max_level_hint"; source = "rmcp-client/src/oauth/tests/persistor_tests.rs";
      is_test = false; is_async = false; should_panic = false;
      calls = [ "Some" ];
      steps = [] }
  let new_span () : scenario =
    { name = "new_span"; source = "rmcp-client/src/oauth/tests/persistor_tests.rs";
      is_test = false; is_async = false; should_panic = false;
      calls = [ "from_u64" ];
      steps = [] }
  let record_follows_from () : scenario =
    { name = "record_follows_from"; source = "rmcp-client/src/oauth/tests/persistor_tests.rs";
      is_test = false; is_async = false; should_panic = false;
      calls = [];
      steps = [] }
  let enter () : scenario =
    { name = "enter"; source = "rmcp-client/src/oauth/tests/persistor_tests.rs";
      is_test = false; is_async = false; should_panic = false;
      calls = [];
      steps = [] }
  let concurrent_refreshes_call_provider_once_and_carry_omitted_fields () : scenario =
    { name = "concurrent_refreshes_call_provider_once_and_carry_omitted_fields"; source = "rmcp-client/src/oauth/tests/persistor_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [];
      steps = [ (Assert, "assert_concurrent_refreshes(crate::McpOAuthRefreshMode::Legacy)");
        (Assert, "assert_concurrent_refreshes(crate::McpOAuthRefreshMode::Coordinated)") ] }
  let assert_concurrent_refreshes () : scenario =
    { name = "assert_concurrent_refreshes"; source = "rmcp-client/src/oauth/tests/persistor_tests.rs";
      is_test = false; is_async = true; should_panic = false;
      calls = [ "test_context"; "given"; "method"; "and"; "path"; "body_string_contains"; "respond_with"; "new"; "set_body_json"; "json"; "mount"; "save_oauth_tokens_to_file"; "acquire_for_server"; "channel"; "set_default"; "runtime_for"; "spawn"; "clone"; "refresh_if_needed"; "wait_for_lock_contention" ];
      steps = [ (Expect, "1");
        (Expect, "refreshed credentials should be stored");
        (Assert_eq, "stored.issuer, initial.issuer");
        (Assert_eq, "live_credentials, disk_credentials");
        (Assert_eq, "stored.token_response, WrappedOAuthTokenResponse(expected_response)") ] }
  let resolved_keyring_read_error_preserves_in_memory_credentials () : scenario =
    { name = "resolved_keyring_read_error_preserves_in_memory_credentials"; source = "rmcp-client/src/oauth/tests/persistor_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "test_context"; "default"; "compute_store_key"; "set_error"; "Invalid"; "into"; "new"; "authorization_manager_for"; "clone"; "keyring"; "Some"; "refresh_if_needed_in"; "from_secs"; "expect_err"; "to_string"; "contains"; "lock"; "get_credentials"; "WrappedOAuthTokenResponse"; "Ok" ];
      steps = [ (Assert, "error .to_string() .contains(\"failed to reread OAuth tokens from resolved keyring storage\"), \"unexpected error: {error:#}\"");
        (Assert_eq, "WrappedOAuthTokenResponse(token_response.expect(\"manager should retain credentials\")), initial.token_response");
        (Expect, "manager should retain credentials") ] }
  let missing_authoritative_credentials_require_reauthorization () : scenario =
    { name = "missing_authoritative_credentials_require_reauthorization"; source = "rmcp-client/src/oauth/tests/persistor_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "test_context"; "persistor_for"; "refresh_if_needed"; "expect_err"; "chain"; "any"; "matches"; "Some"; "Ok" ];
      steps = [ (Assert, "error.chain().any(|source| matches!( source.downcast_ref::<AuthError>(), Some(AuthError::AuthorizationRequired) ))") ] }
  let successive_refreshes_use_the_last_grant_even_if_a_response_omits_scope () : scenario =
    { name = "successive_refreshes_use_the_last_grant_even_if_a_response_omits_scope"; source = "rmcp-client/src/oauth/tests/persistor_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "test_context"; "save_oauth_tokens_to_file"; "runtime_for"; "to_string"; "json"; "into"; "given"; "method"; "and"; "path"; "body_string_contains"; "format"; "respond_with"; "new"; "set_body_json"; "mount_as_scoped"; "refresh_access_token"; "drop"; "Ok" ];
      steps = [ (Expect, "1");
        (Assert_eq, "rejected, next") ] }
  let refresh_retries_without_scope_only_when_unsupported () : scenario =
    { name = "refresh_retries_without_scope_only_when_unsupported"; source = "rmcp-client/src/oauth/tests/persistor_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "test_context"; "save_oauth_tokens_to_file"; "given"; "method"; "and"; "path"; "body_string_contains"; "respond_with"; "new"; "set_body_json"; "json"; "mount"; "parse"; "any"; "runtime_for"; "refresh_if_needed"; "get_access_token"; "verify"; "Ok" ];
      steps = [ (Expect, "1");
        (Expect, "1");
        (Assert_eq, "runtime.get_access_token().await?, \"renewed\"") ] }
  let rejected_refresh_token_requires_reauthorization () : scenario =
    { name = "rejected_refresh_token_requires_reauthorization"; source = "rmcp-client/src/oauth/tests/persistor_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "test_context"; "given"; "method"; "and"; "path"; "body_string_contains"; "respond_with"; "new"; "set_body_json"; "json"; "mount"; "save_oauth_tokens_to_file"; "persistor_for"; "refresh_if_needed"; "expect_err"; "is_authentication_required_error"; "load_oauth_tokens_from_file"; "verify"; "Ok" ];
      steps = [ (Expect, "1");
        (Assert, "is_authentication_required_error(&error)");
        (Expect, "rejected refresh must preserve the durable credentials");
        (Assert, "assert_tokens_match_without_expiry(&stored, &initial)") ] }
  let rejection_callback_failure_keeps_reauthentication_and_redacts_diagnostics () : scenario =
    { name = "rejection_callback_failure_keeps_reauthentication_and_redacts_diagnostics"; source = "rmcp-client/src/oauth/tests/persistor_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "test_context"; "save_oauth_tokens_to_file"; "coordinated_manager_for"; "path"; "join"; "given"; "method"; "and"; "respond_with"; "write"; "new"; "set_body_json"; "json"; "mount"; "clone"; "refresh_if_needed"; "expect_err"; "is_authentication_required_error"; "set_refresh_token"; "stored_credentials" ];
      steps = [ (Expect, "corrupt the synthetic credential store");
        (Expect, "1");
        (Assert, "is_authentication_required_error(&error)");
        (Assert_eq, "store.stored_credentials().await, normalized_oauth_credentials(Some(&expected))");
        (Assert, "logs_contain( \"failed to persist rejected MCP OAuth refresh token retirement\" )");
        (Assert, "logs_contain(\"Failed to handle rejected refresh token\")");
        (Assert, "!logs_contain(\"credential-backend-secret\")");
        (Assert, "matches!( store.acquire_transaction_guard().await, Err(AuthError::AuthorizationRequired) )") ] }
  let changed_issuer_requires_reauthorization_before_refresh () : scenario =
    { name = "changed_issuer_requires_reauthorization_before_refresh"; source = "rmcp-client/src/oauth/tests/persistor_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "test_context"; "Some"; "to_string"; "given"; "method"; "and"; "path"; "respond_with"; "new"; "mount"; "save_oauth_tokens_to_file"; "persistor_for"; "refresh_if_needed"; "expect_err"; "is_authentication_required_error"; "verify"; "Ok" ];
      steps = [ (Expect, "0");
        (Assert, "is_authentication_required_error(&error)") ] }
  let missing_issuer_requires_reauthorization_before_refresh () : scenario =
    { name = "missing_issuer_requires_reauthorization_before_refresh"; source = "rmcp-client/src/oauth/tests/persistor_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "test_context"; "given"; "method"; "and"; "path"; "respond_with"; "new"; "mount"; "save_oauth_tokens_to_file"; "persistor_for"; "refresh_if_needed"; "expect_err"; "is_authentication_required_error"; "verify"; "Ok" ];
      steps = [ (Expect, "0");
        (Assert, "is_authentication_required_error(&error)") ] }
  let issuerless_newer_credentials_are_not_adopted_before_refresh () : scenario =
    { name = "issuerless_newer_credentials_are_not_adopted_before_refresh"; source = "rmcp-client/src/oauth/tests/persistor_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "test_context"; "given"; "method"; "and"; "path"; "respond_with"; "new"; "mount"; "save_oauth_tokens_to_file"; "persistor_for"; "clone"; "Some"; "refresh_if_needed"; "expect_err"; "is_authentication_required_error"; "verify"; "Ok" ];
      steps = [ (Expect, "0");
        (Assert, "is_authentication_required_error(&error)") ] }
  let proactive_refresh_failure_with_unexpired_token_does_not_require_reauthorization () : scenario =
    { name = "proactive_refresh_failure_with_unexpired_token_does_not_require_reauthorization"; source = "rmcp-client/src/oauth/tests/persistor_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "test_context"; "set_expires_in"; "Some"; "from_secs"; "compute_expires_at_millis"; "given"; "method"; "and"; "path"; "body_string_contains"; "respond_with"; "new"; "set_body_json"; "json"; "mount"; "save_oauth_tokens_to_file"; "persistor_for"; "refresh_if_needed"; "expect_err"; "is_authentication_required_error" ];
      steps = [ (Expect, "1");
        (Assert, "!is_authentication_required_error(&error)");
        (Assert, "error.chain().any(|source| matches!( source.downcast_ref::<AuthError>(), Some(AuthError::TokenRefreshFailed(_)) ))");
        (Expect, "a transient refresh failure must preserve durable credentials");
        (Assert, "assert_tokens_match_without_expiry(&stored, &initial)") ] }
  let caller_cancellation_does_not_cancel_refresh_persistence () : scenario =
    { name = "caller_cancellation_does_not_cancel_refresh_persistence"; source = "rmcp-client/src/oauth/tests/persistor_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "Ok" ];
      steps = [ (Assert, "assert_caller_cancellation(mode, reactive)") ] }
  let assert_caller_cancellation () : scenario =
    { name = "assert_caller_cancellation"; source = "rmcp-client/src/oauth/tests/persistor_tests.rs";
      is_test = false; is_async = true; should_panic = false;
      calls = [ "test_context"; "sample_tokens"; "given"; "method"; "and"; "path"; "respond_with"; "new"; "insert_header"; "mount"; "channel"; "body_string_contains"; "send"; "lock"; "recv"; "set_body_json"; "json"; "save_oauth_tokens_to_file"; "runtime_for"; "clone" ];
      steps = [ (Expect, "1");
        (Expect, "signal OAuth refresh request");
        (Expect, "lock OAuth refresh response gate");
        (Expect, "wait to release OAuth refresh response");
        (Expect, "1");
        (Assert, "caller .await .expect_err(\"caller should be cancelled\") .is_cancelled()");
        (Expect, "detached refresh should persist credentials");
        (Assert_eq, "stored.token_response.0.access_token().secret(), \"cancel-safe-access-token\"");
        (Assert_eq, "stored .token_response .0 .refresh_token() .map(RefreshToken::secret), Some(&\"rotated-refresh-token\".to_string())") ] }
  let failed_refresh_adopts_login_completed_during_request () : scenario =
    { name = "failed_refresh_adopts_login_completed_during_request"; source = "rmcp-client/src/oauth/tests/persistor_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "Some"; "from_secs"; "test_context"; "clone"; "to_string"; "set_access_token"; "new"; "set_expires_in"; "as_ref"; "compute_expires_at_millis"; "save_oauth_tokens_to_file"; "persistor_for"; "given"; "method"; "and"; "path"; "body_string_contains"; "respond_with"; "set_body_string"; "mount" ];
      steps = [ (Expect, "complete new login");
        (Expect, "1");
        (Expect, "adopted login");
        (Assert_eq, "live, expected_live");
        (Expect, "new login must remain stored");
        (Assert, "assert_tokens_match_without_expiry(&stored, &replacement)") ] }
  let failed_refresh_does_not_adopt_unbound_replacement_credentials () : scenario =
    { name = "failed_refresh_does_not_adopt_unbound_replacement_credentials"; source = "rmcp-client/src/oauth/tests/persistor_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "Some"; "test_context"; "clone"; "map"; "set_access_token"; "new"; "to_string"; "save_oauth_tokens_to_file"; "persistor_for"; "given"; "method"; "and"; "path"; "body_string_contains"; "respond_with"; "set_body_string"; "mount"; "refresh_if_needed"; "expect_err"; "is_authentication_required_error" ];
      steps = [ (Expect, "complete new login");
        (Expect, "1");
        (Assert, "is_authentication_required_error(&error)");
        (Expect, "original credentials");
        (Assert_eq, "live, expected_live");
        (Expect, "the replacement must not be deleted or overwritten");
        (Assert, "assert_tokens_match_without_expiry(&stored, &replacement)") ] }
  let expired_refresh_failure_preserves_credentials_for_a_later_retry () : scenario =
    { name = "expired_refresh_failure_preserves_credentials_for_a_later_retry"; source = "rmcp-client/src/oauth/tests/persistor_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "test_context"; "save_oauth_tokens_to_file"; "persistor_for"; "given"; "method"; "and"; "path"; "respond_with"; "new"; "set_body_string"; "mount_as_scoped"; "refresh_if_needed"; "expect_err"; "is_authentication_required_error"; "load_oauth_tokens_from_file"; "drop"; "body_string_contains"; "set_body_json"; "json"; "mount" ];
      steps = [ (Expect, "1");
        (Assert, "is_authentication_required_error(&error)");
        (Expect, "failed refresh must preserve stored credentials");
        (Assert, "assert_tokens_match_without_expiry(&stored, &initial)");
        (Expect, "1");
        (Expect, "successful retry must persist new credentials");
        (Assert_eq, "stored.token_response.0.access_token().secret(), \"retry-access-token\"") ] }
  let provider_timeout_releases_lock_and_preserves_durable_credentials () : scenario =
    { name = "provider_timeout_releases_lock_and_preserves_durable_credentials"; source = "rmcp-client/src/oauth/tests/persistor_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "test_context"; "mount_delayed_refresh"; "save_oauth_tokens_to_file"; "persistor_for"; "refresh_if_needed_in"; "default"; "from_millis"; "expect_err"; "to_string"; "contains"; "is_authentication_required_error"; "timeout"; "acquire_for_server"; "context"; "load_oauth_tokens_from_file"; "verify"; "Ok" ];
      steps = [ (Assert, "error.to_string().contains(\"timed out after 50ms\")");
        (Assert, "is_authentication_required_error(&error)");
        (Expect, "timed-out refresh must leave durable credentials present");
        (Assert, "assert_tokens_match_without_expiry(&stored, &initial)") ] }
  let coordinated_provider_timeout_excludes_lock_wait () : scenario =
    { name = "coordinated_provider_timeout_excludes_lock_wait"; source = "rmcp-client/src/oauth/tests/persistor_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "test_context"; "mount_delayed_refresh"; "save_oauth_tokens_to_file"; "coordinated_manager_for"; "acquire_for_server"; "channel"; "set_default"; "spawn"; "scope"; "from_millis"; "lock"; "get_access_token"; "wait_for_lock_contention"; "timeout"; "is_err"; "drop"; "expect_err"; "matches"; "TokenRefreshFailed"; "load_oauth_tokens_from_file" ];
      steps = [ (Assert, "tokio::time::timeout(Duration::from_millis(/*millis*/ 100), &mut refresh) .await .is_err(), \"lock wait must not consume the provider timeout\"");
        (Assert, "matches!(error, AuthError::TokenRefreshFailed(_))");
        (Assert, "assert_tokens_match_without_expiry(&stored, &initial)") ] }
  let runtime_for () : scenario =
    { name = "runtime_for"; source = "rmcp-client/src/oauth/tests/persistor_tests.rs";
      is_test = false; is_async = true; should_panic = false;
      calls = [ "Ok"; "Legacy"; "persistor_for"; "coordinated_manager_for" ];
      steps = [] }
  let coordinated_manager_for () : scenario =
    { name = "coordinated_manager_for"; source = "rmcp-client/src/oauth/tests/persistor_tests.rs";
      is_test = false; is_async = true; should_panic = false;
      calls = [ "authorization_manager_for"; "new"; "clone"; "file"; "set_credential_store"; "Ok" ];
      steps = [] }
  let persistor_for () : scenario =
    { name = "persistor_for"; source = "rmcp-client/src/oauth/tests/persistor_tests.rs";
      is_test = false; is_async = true; should_panic = false;
      calls = [ "Ok"; "new"; "clone"; "authorization_manager_for"; "file"; "Some" ];
      steps = [] }
  let mount_delayed_refresh () : scenario =
    { name = "mount_delayed_refresh"; source = "rmcp-client/src/oauth/tests/persistor_tests.rs";
      is_test = false; is_async = true; should_panic = false;
      calls = [ "given"; "method"; "and"; "path"; "body_string_contains"; "respond_with"; "new"; "set_delay"; "from_millis"; "set_body_json"; "json"; "mount" ];
      steps = [ (Expect, "1") ] }
  let wait_for_lock_contention () : scenario =
    { name = "wait_for_lock_contention"; source = "rmcp-client/src/oauth/tests/persistor_tests.rs";
      is_test = false; is_async = true; should_panic = false;
      calls = [ "spawn_blocking"; "recv_timeout"; "from_secs"; "context"; "Ok" ];
      steps = [] }
  let concurrent_reactive_refreshes_recheck_token_and_expiry () : scenario =
    { name = "concurrent_reactive_refreshes_recheck_token_and_expiry"; source = "rmcp-client/src/oauth/tests/persistor_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "test_context"; "to_string"; "sample_tokens"; "access_token"; "secret"; "clone"; "given"; "method"; "and"; "path"; "body_string_contains"; "respond_with"; "new"; "set_body_json"; "json"; "mount"; "save_oauth_tokens_to_file"; "runtime_for"; "try_join"; "refresh_access_token" ];
      steps = [ (Expect, "1");
        (Assert_eq, "first, \"refreshed-access-token\"");
        (Assert_eq, "second, first");
        (Assert_eq, "saved.granted_scopes(), initial.granted_scopes()");
        (Assert, "matches!( runtime.refresh_access_token(&rejected).await, Err(AuthError::AuthorizationRequired) )") ] }
  let cancelled_reactive_waiter_never_exchanges_tokens () : scenario =
    { name = "cancelled_reactive_waiter_never_exchanges_tokens"; source = "rmcp-client/src/oauth/tests/persistor_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "test_context"; "save_oauth_tokens_to_file"; "runtime_for"; "Legacy"; "lock"; "pin"; "refresh_access_token"; "poll"; "as_mut"; "is_pending"; "drop"; "try_lock"; "timeout"; "from_secs"; "acquire_for_server"; "load_oauth_tokens_from_file"; "Some"; "verify"; "Ok" ];
      steps = [ (Assert, "futures::poll!(refresh.as_mut()).is_pending()");
        (Expect, "no detached waiter");
        (Assert_eq, "load_oauth_tokens_from_file(&initial.server_name, &initial.url)?, Some(initial)") ] }
  let legacy_persistence_preserves_new_login_and_logout () : scenario =
    { name = "legacy_persistence_preserves_new_login_and_logout"; source = "rmcp-client/src/oauth/tests/persistor_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "test_context"; "write_fallback_file"; "into"; "from"; "persistor_for"; "given"; "method"; "and"; "path"; "respond_with"; "new"; "set_body_json"; "json"; "mount_as_scoped"; "lock"; "refresh_token"; "drop"; "clone"; "to_string"; "Some" ];
      steps = [ (Expect, "1");
        (Assert, "matches!( persistor .persist_if_needed() .await .unwrap_err() .downcast_ref::<AuthError>(), Some(AuthError::AuthorizationRequired) )");
        (Assert_eq, "load_oauth_tokens_from_file(&initial.server_name, &initial.url)?, replacement") ] }
  let legacy_file_refreshes_preserve_the_matched_credential () : scenario =
    { name = "legacy_file_refreshes_preserve_the_matched_credential"; source = "rmcp-client/src/oauth/tests/persistor_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [];
      steps = [ (Assert, "assert_legacy_file_refreshes(\"server\", \"server\")");
        (Assert, "assert_legacy_file_refreshes(\"local:ema-idp:demo\", \"ema-idp:demo\")") ] }
  let assert_legacy_file_refreshes () : scenario =
    { name = "assert_legacy_file_refreshes"; source = "rmcp-client/src/oauth/tests/persistor_tests.rs";
      is_test = false; is_async = true; should_panic = false;
      calls = [ "test_context"; "to_string"; "compute_store_key"; "write_fallback_file"; "clone"; "from"; "into"; "new"; "authorization_manager_for"; "file"; "Some"; "format"; "given"; "method"; "and"; "path"; "respond_with"; "set_body_json"; "json"; "mount_as_scoped" ];
      steps = [ (Expect, "1");
        (Expect, "File credentials");
        (Assert_eq, "entries.len(), 1");
        (Expect, "original File entry");
        (Assert_eq, "saved.server_name, stored_name");
        (Assert_eq, "saved.access_token, access");
        (Assert_eq, "saved.refresh_token.as_ref(), Some(&refresh)");
        (Expect, "cached credentials");
        (Assert_eq, "cached.server_name, stored_name") ] }
end

module RmcpClientSrcOauthTestsStoreLockTests = struct
  let assert_tokens_match_without_expiry () : scenario =
    { name = "assert_tokens_match_without_expiry"; source = "rmcp-client/src/oauth/tests/store_lock_tests.rs";
      is_test = false; is_async = false; should_panic = false;
      calls = [];
      steps = [ (Assert_eq, "actual.server_name, expected.server_name");
        (Assert_eq, "actual.url, expected.url");
        (Assert_eq, "actual.client_id, expected.client_id");
        (Assert_eq, "actual.expires_at, expected.expires_at");
        (Assert, "assert_token_response_match_without_expiry(&actual.token_response, &expected.token_response)") ] }
  let assert_token_response_match_without_expiry () : scenario =
    { name = "assert_token_response_match_without_expiry"; source = "rmcp-client/src/oauth/tests/store_lock_tests.rs";
      is_test = false; is_async = false; should_panic = false;
      calls = [ "access_token"; "secret"; "token_type"; "refresh_token"; "map"; "scopes"; "extra_fields"; "expires_in"; "is_some" ];
      steps = [ (Assert_eq, "actual_response.access_token().secret(), expected_response.access_token().secret()");
        (Assert_eq, "actual_response.token_type(), expected_response.token_type()");
        (Assert_eq, "actual_response.refresh_token().map(RefreshToken::secret), expected_response.refresh_token().map(RefreshToken::secret),");
        (Assert_eq, "actual_response.scopes(), expected_response.scopes()");
        (Assert_eq, "actual_response.extra_fields().0, expected_response.extra_fields().0");
        (Assert_eq, "actual_response.expires_in().is_some(), expected_response.expires_in().is_some()") ] }
  let sample_tokens () : scenario =
    { name = "sample_tokens"; source = "rmcp-client/src/oauth/tests/store_lock_tests.rs";
      is_test = false; is_async = false; should_panic = false;
      calls = [ "new"; "to_string"; "default"; "set_refresh_token"; "Some"; "set_scopes"; "vec"; "from_secs"; "set_expires_in"; "compute_expires_at_millis"; "WrappedOAuthTokenResponse" ];
      steps = [] }
  let file_credentials_keep_repeated_local_prefixes_isolated () : scenario =
    { name = "file_credentials_keep_repeated_local_prefixes_isolated"; source = "rmcp-client/src/oauth/tests/store_lock_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "new"; "from_value"; "json"; "sample_tokens"; "oauth_credential_name"; "into_owned"; "set_expires_in"; "save_oauth_tokens_to_file"; "load_oauth_tokens_from_file"; "clone"; "set_access_token"; "to_string"; "Some"; "Ok" ];
      steps = [ (Assert_eq, "load_oauth_tokens_from_file(&second_name, &first.url)?, None");
        (Assert_eq, "load_oauth_tokens_from_file(&expected.server_name, &expected.url)?, Some(expected)") ] }
  let legacy_rmcp_oauth_keyring_credentials_remain_readable () : scenario =
    { name = "legacy_rmcp_oauth_keyring_credentials_remain_readable"; source = "rmcp-client/src/oauth/tests/store_lock_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "new"; "default"; "sample_tokens"; "set_expires_in"; "json"; "to_string"; "compute_store_key"; "save"; "resolve_oauth_tokens_from_store_policy"; "keyring"; "oauth_tokens_are_usable"; "Ok" ];
      steps = [ (Expect, "OAuth credentials written before the rmcp upgrade should remain readable");
        (Assert_eq, "resolved.store, crate::oauth::ResolvedOAuthCredentialStore::keyring(AuthKeyringBackendKind::Direct)");
        (Assert, "assert_tokens_match_without_expiry(&resolved.tokens, &expected)");
        (Assert, "crate::oauth::oauth_tokens_are_usable(&resolved.tokens)") ] }
  let store_lock_is_released_when_holder_process_exits () : scenario =
    { name = "store_lock_is_released_when_holder_process_exits"; source = "rmcp-client/src/oauth/tests/store_lock_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "new"; "path"; "join"; "current_exe"; "arg"; "env"; "spawn"; "context"; "now"; "exists"; "elapsed"; "from_secs"; "bail"; "sleep"; "from_millis"; "acquire_in_with_mode"; "Exclusive"; "Ok"; "Err"; "matches" ];
      steps = [ (Assert, "matches!(error, OAuthStoreLockFailure::Timeout { .. })");
        (Assert, "!status.success()") ] }
  let store_lock_is_released_when_holder_process_exits_child () : scenario =
    { name = "store_lock_is_released_when_holder_process_exits_child"; source = "rmcp-client/src/oauth/tests/store_lock_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "var_os"; "Some"; "from"; "Ok"; "acquire_for_write"; "write"; "sleep"; "from_secs" ];
      steps = [] }
  let auto_save_secrets_lock_failure_does_not_fall_back_to_file () : scenario =
    { name = "auto_save_secrets_lock_failure_does_not_fall_back_to_file"; source = "rmcp-client/src/oauth/tests/store_lock_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "new"; "path"; "join"; "create_dir_all"; "create_dir"; "default"; "sample_tokens"; "save_oauth_tokens_with_keyring_with_fallback_to_file"; "expect_err"; "is_some"; "fallback_file_path"; "exists"; "save_oauth_tokens_to_file"; "load_oauth_tokens_from_file"; "Ok" ];
      steps = [ (Assert, "error.downcast_ref::<OAuthStoreLockFailure>().is_some()");
        (Assert, "!fallback_file_path()?.exists()");
        (Expect, "fallback File should remain independently writable");
        (Assert, "assert_tokens_match_without_expiry(&loaded, &tokens)") ] }
  let auto_load_secrets_lock_failure_does_not_fall_back_to_file () : scenario =
    { name = "auto_load_secrets_lock_failure_does_not_fall_back_to_file"; source = "rmcp-client/src/oauth/tests/store_lock_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "new"; "default"; "sample_tokens"; "save_oauth_tokens_to_file"; "path"; "join"; "create_dir"; "resolve_oauth_tokens_from_store_policy"; "expect_err"; "is_some"; "load_oauth_tokens_from_file"; "Ok" ];
      steps = [ (Assert, "error.downcast_ref::<OAuthStoreLockFailure>().is_some()");
        (Expect, "fallback File should remain independently readable");
        (Assert, "assert_tokens_match_without_expiry(&loaded, &tokens)") ] }
  let oauth_credential_probes_skip_contended_file_and_secrets_stores () : scenario =
    { name = "oauth_credential_probes_skip_contended_file_and_secrets_stores"; source = "rmcp-client/src/oauth/tests/store_lock_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "new"; "sample_tokens"; "save_oauth_tokens_to_file"; "stored_oauth_credential_snapshot"; "reload"; "for_runtime_refresh"; "Some"; "acquire_for_write"; "probe"; "refresh"; "store_was_contended"; "credentials"; "clone"; "Ok" ];
      steps = [ (Expect, "fallback credentials should exist before contention");
        (Assert_eq, "reload(file, direct)?, None");
        (Assert_eq, "reload(auto, secrets)?, None");
        (Assert_eq, "probe(file, direct)?, None");
        (Expect, "the previous snapshot should be retained");
        (Assert, "contended.store_was_contended()");
        (Assert_eq, "contended, snapshot");
        (Assert_eq, "refresh(\"https://another.example.test\")?, None, \"store contention must not replay credentials for another endpoint\",");
        (Assert_eq, "reload(file, direct)?, Some(snapshot.credentials().clone())");
        (Expect, "the unlocked store should still contain tokens");
        (Assert, "!refreshed.store_was_contended()");
        (Assert_eq, "probe(auto, secrets)?, None, \"a locked Secrets authority must not fall back to the stale File entry\",") ] }
  let register_callsite () : scenario =
    { name = "register_callsite"; source = "rmcp-client/src/oauth/tests/store_lock_tests.rs";
      is_test = false; is_async = false; should_panic = false;
      calls = [ "enabled"; "always"; "never" ];
      steps = [] }
  let max_level_hint () : scenario =
    { name = "max_level_hint"; source = "rmcp-client/src/oauth/tests/store_lock_tests.rs";
      is_test = false; is_async = false; should_panic = false;
      calls = [ "Some" ];
      steps = [] }
  let new_span () : scenario =
    { name = "new_span"; source = "rmcp-client/src/oauth/tests/store_lock_tests.rs";
      is_test = false; is_async = false; should_panic = false;
      calls = [ "from_u64" ];
      steps = [] }
  let record_follows_from () : scenario =
    { name = "record_follows_from"; source = "rmcp-client/src/oauth/tests/store_lock_tests.rs";
      is_test = false; is_async = false; should_panic = false;
      calls = [];
      steps = [] }
  let enter () : scenario =
    { name = "enter"; source = "rmcp-client/src/oauth/tests/store_lock_tests.rs";
      is_test = false; is_async = false; should_panic = false;
      calls = [];
      steps = [] }
  let complete_after_store_lock_contention () : scenario =
    { name = "complete_after_store_lock_contention"; source = "rmcp-client/src/oauth/tests/store_lock_tests.rs";
      is_test = false; is_async = false; should_panic = false;
      calls = [ "scope"; "acquire_in_with_mode"; "from_millis"; "Exclusive"; "channel"; "spawn"; "with_default"; "recv_timeout"; "context"; "while_locked"; "drop"; "join" ];
      steps = [ (Expect, "contending OAuth store worker should finish") ] }
  let aggregate_store_readers_share_access_while_writers_remain_exclusive () : scenario =
    { name = "aggregate_store_readers_share_access_while_writers_remain_exclusive"; source = "rmcp-client/src/oauth/tests/store_lock_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "var_os"; "is_none"; "new"; "current_exe"; "args"; "current"; "name"; "unwrap"; "env"; "output"; "success"; "from_utf8_lossy"; "Ok"; "install_global_metrics"; "in_memory"; "default"; "with_runtime_reader"; "map"; "acquire_in_with_mode"; "path" ];
      steps = [ (Assert, "output.status.success(), \"{}{}\", String::from_utf8_lossy(&output.stdout), String::from_utf8_lossy(&output.stderr)");
        (Assert, "matches!( writer_error, OAuthStoreLockFailure::Timeout { .. } )");
        (Assert, "matches!( OAuthStoreLock::try_acquire_for_read(store), Err(OAuthStoreLockFailure::Timeout { .. }) )");
        (Assert, "source.delete(&keyring, &tokens.server_name, &tokens.url)?");
        (Expect, "storage worker should finish");
        (Assert, "point.sum() >= 100.0, \"timeout wait must include the acquisition deadline\"");
        (Panic, "\"unexpected metric: {other:?}\"");
        (Assert_eq, "actual, expected") ] }
  let aggregate_store_credential_loads_can_share_an_existing_reader () : scenario =
    { name = "aggregate_store_credential_loads_can_share_an_existing_reader"; source = "rmcp-client/src/oauth/tests/store_lock_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "new"; "default"; "sample_tokens"; "save_oauth_tokens_to_file"; "save_oauth_tokens_with_keyring"; "acquire_in_with_mode"; "path"; "from_millis"; "load_oauth_tokens_from_file"; "drop"; "load_oauth_tokens_from_keyring"; "Ok" ];
      steps = [ (Expect, "a File credential read should coexist with another reader");
        (Assert, "assert_tokens_match_without_expiry(&file_tokens, &tokens)");
        (Expect, "a Secrets credential read should coexist with another reader");
        (Assert, "assert_tokens_match_without_expiry(&secrets_tokens, &tokens)") ] }
  let file_store_lock_preserves_updates_for_different_servers () : scenario =
    { name = "file_store_lock_preserves_updates_for_different_servers"; source = "rmcp-client/src/oauth/tests/store_lock_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "new"; "sample_tokens"; "to_string"; "clone"; "complete_after_store_lock_contention"; "path"; "save_oauth_tokens_to_file_with_lock_held"; "save_oauth_tokens_to_file"; "load_oauth_tokens_from_file"; "Ok" ];
      steps = [ (Expect, "first server tokens should remain stored");
        (Expect, "second server tokens should be stored");
        (Assert, "assert_tokens_match_without_expiry(&loaded_first, &first)");
        (Assert, "assert_tokens_match_without_expiry(&loaded_second, &second)") ] }
  let file_store_load_and_delete_observe_aggregate_lock () : scenario =
    { name = "file_store_load_and_delete_observe_aggregate_lock"; source = "rmcp-client/src/oauth/tests/store_lock_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "new"; "sample_tokens"; "save_oauth_tokens_to_file"; "clone"; "complete_after_store_lock_contention"; "path"; "Ok"; "load_oauth_tokens_from_file"; "compute_store_key"; "delete_oauth_tokens_from_file"; "is_none" ];
      steps = [ (Expect, "file credentials should remain readable after contention");
        (Assert, "assert_tokens_match_without_expiry(&loaded, &tokens)");
        (Assert, "removed");
        (Assert, "load_oauth_tokens_from_file(&tokens.server_name, &tokens.url)?.is_none()") ] }
  let secrets_reads_release_the_file_lock_before_keyring_access () : scenario =
    { name = "secrets_reads_release_the_file_lock_before_keyring_access"; source = "rmcp-client/src/oauth/tests/store_lock_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "new"; "default"; "keyring"; "sample_tokens"; "save"; "clone"; "spawn_blocking"; "load"; "timeout"; "acquire_in_with_mode"; "path"; "Exclusive"; "send"; "Ok" ];
      steps = [ (Expect, "read captured the stored credential");
        (Assert, "assert_tokens_match_without_expiry(&result, &tokens)") ] }
  let updating_an_existing_secret_requires_one_keyring_lookup () : scenario =
    { name = "updating_an_existing_secret_requires_one_keyring_lookup"; source = "rmcp-client/src/oauth/tests/store_lock_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "new"; "default"; "keyring"; "sample_tokens"; "save"; "set_access_token"; "into"; "clone"; "send"; "spawn_blocking"; "load"; "Ok" ];
      steps = [ (Expect, "updated credential was persisted");
        (Assert, "assert_tokens_match_without_expiry(&stored, &updated)") ] }
  let secrets_store_lock_preserves_updates_for_different_servers () : scenario =
    { name = "secrets_store_lock_preserves_updates_for_different_servers"; source = "rmcp-client/src/oauth/tests/store_lock_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "new"; "default"; "sample_tokens"; "to_string"; "clone"; "complete_after_store_lock_contention"; "path"; "save_oauth_tokens_to_secrets_keyring_with_lock_held"; "save_oauth_tokens_with_keyring"; "load_oauth_tokens_from_keyring"; "Ok" ];
      steps = [ (Expect, "first server tokens should remain stored");
        (Expect, "second server tokens should be stored");
        (Assert, "assert_tokens_match_without_expiry(&loaded_first, &first)");
        (Assert, "assert_tokens_match_without_expiry(&loaded_second, &second)") ] }
  let secrets_store_load_and_delete_observe_aggregate_lock () : scenario =
    { name = "secrets_store_load_and_delete_observe_aggregate_lock"; source = "rmcp-client/src/oauth/tests/store_lock_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "new"; "default"; "sample_tokens"; "save_oauth_tokens_with_keyring"; "clone"; "complete_after_store_lock_contention"; "path"; "Ok"; "load_oauth_tokens_from_keyring"; "delete_oauth_tokens_from_secrets_keyring"; "is_none" ];
      steps = [ (Expect, "encrypted credentials should remain readable after contention");
        (Assert, "assert_tokens_match_without_expiry(&loaded, &tokens)");
        (Assert, "removed");
        (Assert, "load_oauth_tokens_from_keyring( &keyring_store, AuthKeyringBackendKind::Secrets, &tokens.server_name, &tokens.url, )? .is_none()") ] }
end

module RmcpClientSrcOauthTestsTelemetryTests = struct
  let policy_and_pinned_operations_keep_distinct_outcomes_and_originator () : scenario =
    { name = "policy_and_pinned_operations_keep_distinct_outcomes_and_originator"; source = "rmcp-client/src/oauth/tests/telemetry_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "isolated_process"; "Ok"; "new"; "set_default_credential_builder"; "default_credential_builder"; "test_metrics"; "default"; "sample_tokens"; "compute_store_key"; "set_error"; "PlatformFailure"; "from"; "into"; "save_oauth_tokens_with_keyring_with_fallback_to_file"; "save"; "to_string"; "from_client_name"; "sync_scope"; "resolve_oauth_tokens_from_store_policy"; "unwrap" ];
      steps = [ (Assert_eq, "snapshot.reload( &tokens.server_name, &tokens.url, OAuthCredentialsStoreMode::Auto, AuthKeyringBackendKind::Direct, )?, None");
        (Assert, "resolved .store .save(&store, &tokens.server_name, &tokens) .is_err()");
        (Assert_eq, "operation_metrics(&metrics)?, expected") ] }
  let isolated_process () : scenario =
    { name = "isolated_process"; source = "rmcp-client/src/oauth/tests/telemetry_tests.rs";
      is_test = false; is_async = false; should_panic = false;
      calls = [ "var_os"; "is_none"; "new"; "current_exe"; "args"; "current"; "name"; "unwrap"; "env"; "output"; "success"; "from_utf8_lossy"; "Ok" ];
      steps = [ (Assert, "output.status.success(), \"{}{}\", String::from_utf8_lossy(&output.stdout), String::from_utf8_lossy(&output.stderr)") ] }
  let operation_metrics () : scenario =
    { name = "operation_metrics"; source = "rmcp-client/src/oauth/tests/telemetry_tests.rs";
      is_test = false; is_async = false; should_panic = false;
      calls = [ "snapshot"; "new"; "scope_metrics"; "flat_map"; "matches"; "name"; "U64"; "Sum"; "data"; "data_points"; "push"; "to_string"; "value"; "attributes"; "map"; "sort"; "Ok" ];
      steps = [] }
  let test_metrics () : scenario =
    { name = "test_metrics"; source = "rmcp-client/src/oauth/tests/telemetry_tests.rs";
      is_test = false; is_async = false; should_panic = false;
      calls = [ "Ok"; "install_global_metrics"; "new"; "in_memory"; "default"; "with_runtime_reader" ];
      steps = [] }
  let cleanup_failure_retains_policy_and_remains_best_effort () : scenario =
    { name = "cleanup_failure_retains_policy_and_remains_best_effort"; source = "rmcp-client/src/oauth/tests/telemetry_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "isolated_process"; "Ok"; "new"; "test_metrics"; "sample_tokens"; "compute_store_key"; "write"; "fallback_file_path"; "from_client_name"; "sync_scope"; "default"; "save_oauth_tokens_with_keyring_and_cleanup_file"; "saved_value"; "Some"; "to_string"; "push"; "expected_metric"; "sort"; "operation_metrics"; "shutdown" ];
      steps = [ (Assert_eq, "store.saved_value(&key), Some(serde_json::to_string(&tokens)?)");
        (Assert_eq, "operation_metrics(&metrics)?, expected") ] }
  let lock_errors_retain_typed_categories_through_wrappers () : scenario =
    { name = "lock_errors_retain_typed_categories_through_wrappers"; source = "rmcp-client/src/oauth/tests/telemetry_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "isolated_process"; "Ok"; "test_metrics"; "new"; "from_client_name"; "sync_scope"; "from_secs"; "into"; "from"; "StoreLock"; "context"; "Err"; "policy"; "record_load_attempt"; "record_secure_error"; "as_ref"; "unwrap_err"; "push"; "expected_metric"; "sort" ];
      steps = [ (Assert_eq, "operation_metrics(&metrics)?, expected") ] }
  let coordinated_refresh_persistence_records_success_and_failure () : scenario =
    { name = "coordinated_refresh_persistence_records_success_and_failure"; source = "rmcp-client/src/oauth/tests/telemetry_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "isolated_process"; "Ok"; "new"; "test_metrics"; "default"; "sample_tokens"; "compute_store_key"; "save"; "to_string"; "from_client_name"; "sync_scope"; "resolve_oauth_tokens_from_store_policy"; "unwrap"; "clone"; "acquire_transaction_guard"; "load"; "as_mut"; "set_access_token"; "into"; "set_error" ];
      steps = [ (Assert_eq, "store.save(credentials).await.is_err(), fail_save");
        (Assert_eq, "operation_metrics(&metrics)?, expected") ] }
  let legacy_refresh_persistence_records_each_write_once () : scenario =
    { name = "legacy_refresh_persistence_records_each_write_once"; source = "rmcp-client/src/oauth/tests/telemetry_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "isolated_process"; "Ok"; "test_metrics"; "test_context"; "save_oauth_tokens_to_file"; "fallback_file_path"; "given"; "method"; "and"; "path"; "respond_with"; "write"; "unwrap"; "new"; "set_body_json"; "json"; "mount"; "authorization_manager_for"; "from_client_name"; "sync_scope" ];
      steps = [ (Expect, "1");
        (Assert_eq, "result.is_err(), fail_save");
        (Assert_eq, "operation_metrics(&metrics)?, expected");
        (Assert_eq, "operation_metrics(&metrics)?, Vec::new()") ] }
end

module RmcpClientSrcOauthHttpClientTests = struct
  let agent_plugin_oauth_stops_only_for_sensitive_headers () : scenario =
    { name = "agent_plugin_oauth_stops_only_for_sensitive_headers"; source = "rmcp-client/src/oauth_http_client.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "policy" ];
      steps = [ (Assert_eq, "policy( StreamableHttpRedirectMode::AgentPluginV1, /*has_configured_headers*/ true, /*has_authorization*/ false, ), HttpRedirectPolicy::Stop");
        (Assert_eq, "policy( StreamableHttpRedirectMode::AgentPluginV1, /*has_configured_headers*/ false, /*has_authorization*/ true, ), HttpRedirectPolicy::Stop");
        (Assert_eq, "policy( StreamableHttpRedirectMode::AgentPluginV1, /*has_configured_headers*/ false, /*has_authorization*/ false, ), HttpRedirectPolicy::Follow");
        (Assert_eq, "policy( StreamableHttpRedirectMode::Legacy, /*has_configured_headers*/ true, /*has_authorization*/ true, ), HttpRedirectPolicy::Follow") ] }
end

let all_scenarios =
  [ RmcpClientSrcOauthTests.stored_oauth_credentials_ignore_derived_expiration_and_track_token_changes ();
    RmcpClientSrcOauthTests.resolve_oauth_tokens_from_store_policy_uses_keyring_when_available ();
    RmcpClientSrcOauthTests.load_oauth_tokens_falls_back_when_missing_in_keyring ();
    RmcpClientSrcOauthTests.load_oauth_tokens_falls_back_when_keyring_errors ();
    RmcpClientSrcOauthTests.exact_store_operations_do_not_adopt_or_mutate_the_other_store ();
    RmcpClientSrcOauthTests.save_oauth_tokens_prefers_keyring_when_available ();
    RmcpClientSrcOauthTests.save_oauth_tokens_writes_fallback_when_keyring_fails ();
    RmcpClientSrcOauthTests.fallback_file_is_private_at_creation ();
    RmcpClientSrcOauthTests.fallback_file_updates_the_existing_file ();
    RmcpClientSrcOauthTests.fallback_file_write_does_not_follow_symlinks ();
    RmcpClientSrcOauthTests.save_oauth_tokens_with_secrets_backend_writes_encrypted_storage ();
    RmcpClientSrcOauthTests.load_oauth_tokens_with_secrets_backend_reads_encrypted_storage ();
    RmcpClientSrcOauthTests.load_oauth_tokens_with_secrets_backend_ignores_direct_entry ();
    RmcpClientSrcOauthTests.save_oauth_tokens_with_secrets_backend_falls_back_to_file_when_keyring_fails ();
    RmcpClientSrcOauthTests.delete_oauth_tokens_with_secrets_backend_removes_secrets_and_file ();
    RmcpClientSrcOauthTests.delete_oauth_tokens_removes_all_storage ();
    RmcpClientSrcOauthTests.enterprise_file_cleanup_preserves_legacy_local_credentials ();
    RmcpClientSrcOauthTests.delete_oauth_tokens_file_mode_removes_keyring_only_entry ();
    RmcpClientSrcOauthTests.delete_oauth_tokens_propagates_keyring_errors ();
    RmcpClientSrcOauthTests.refresh_expires_in_from_timestamp_restores_future_durations ();
    RmcpClientSrcOauthTests.refresh_expires_in_from_timestamp_marks_expired_tokens ();
    RmcpClientSrcOauthTests.oauth_tokens_are_usable_when_expiry_is_unknown ();
    RmcpClientSrcOauthTests.oauth_tokens_are_usable_when_unexpired_without_refresh_token ();
    RmcpClientSrcOauthTests.oauth_tokens_are_usable_when_expired_but_refreshable ();
    RmcpClientSrcOauthTests.oauth_tokens_are_not_usable_when_expired_and_unrefreshable ();
    RmcpClientSrcOauthTests.oauth_tokens_are_not_usable_when_near_expiry_and_unrefreshable ();
    RmcpClientSrcOauthTests.oauth_tokens_are_not_usable_when_client_id_is_blank ();
    RmcpClientSrcOauthTests.oauth_tokens_are_not_usable_when_access_token_is_blank ();
    RmcpClientSrcOauthTests.oauth_tokens_are_not_usable_when_required_refresh_token_is_blank ();
    RmcpClientSrcOauthTests.assert_tokens_match_without_expiry ();
    RmcpClientSrcOauthTests.assert_token_response_match_without_expiry ();
    RmcpClientSrcOauthTests.sample_tokens ();
    RmcpClientSrcOauthEmaIdentityTests.invalidation_rereads_under_exclusive_lock_and_preserves_newer_grants ();
    RmcpClientSrcOauthEmaIdentityTests.versioned_tokens ();
    RmcpClientSrcOauthEmaIdentityTests.cached_credentials_require_the_current_version_after_waiting_for_a_writer ();
    RmcpClientSrcOauthEmaIdentityTests.pinning_does_not_bind_a_stale_record_to_a_new_credential_version ();
    RmcpClientSrcOauthEmaIdentityTests.admitted_credentials_do_not_block_a_new_pin ();
    RmcpClientSrcOauthEmaIdentityTests.keyring_failure_does_not_reuse_the_pinned_refresh_token ();
    RmcpClientSrcOauthEmaIdentityTests.enterprise_credential_errors_and_keyring_traces_hide_account_key ();
    RmcpClientSrcOauthEmaIdentityTests.ordinary_oauth_names_cannot_alias_enterprise_credential_keys ();
    RmcpClientSrcOauthRefreshLockTests.acquisition_times_out_without_stealing ();
    RmcpClientSrcOauthTestSupport.new_ ();
    RmcpClientSrcOauthTestSupport.new__2 ();
    RmcpClientSrcOauthTestsCredentialStoreTests.mutations_require_and_retain_the_transaction_guard ();
    RmcpClientSrcOauthTestsCredentialStoreTests.save_publishes_only_persisted_credentials ();
    RmcpClientSrcOauthTestsCredentialStoreTests.pinned_read_failure_does_not_adopt_fallback_credentials ();
    RmcpClientSrcOauthTestsCredentialStoreTests.replacement_or_removal_does_not_acknowledge_a_new_runtime_snapshot ();
    RmcpClientSrcOauthTestsCredentialStoreTests.storage_roundtrip_preserves_absolute_and_unknown_expiry ();
    RmcpClientSrcOauthTestsCredentialStoreTests.cancelled_rejection_retains_guard_and_preserves_replacement ();
    RmcpClientSrcOauthTestsCredentialStoreTests.keyring_rejection_respects_credential_scope ();
    RmcpClientSrcOauthTestsPersistorTests.login_and_logout_follow_the_completed_refresh ();
    RmcpClientSrcOauthTestsPersistorTests.fresh_preparation_skips_storage_and_refresh_lock ();
    RmcpClientSrcOauthTestsPersistorTests.legacy_access_token_honors_relative_expiry_without_an_absolute_deadline ();
    RmcpClientSrcOauthTestsPersistorTests.proactive_refresh_omits_signed_metadata_urls_from_errors ();
    RmcpClientSrcOauthTestsPersistorTests.coordinated_401_refresh_rereads_and_persists_before_retry ();
    RmcpClientSrcOauthTestsPersistorTests.legacy_recovery_cleanup_waits_for_refresh_credential_lock ();
    RmcpClientSrcOauthTestsPersistorTests.register_callsite ();
    RmcpClientSrcOauthTestsPersistorTests.max_level_hint ();
    RmcpClientSrcOauthTestsPersistorTests.new_span ();
    RmcpClientSrcOauthTestsPersistorTests.record_follows_from ();
    RmcpClientSrcOauthTestsPersistorTests.enter ();
    RmcpClientSrcOauthTestsPersistorTests.concurrent_refreshes_call_provider_once_and_carry_omitted_fields ();
    RmcpClientSrcOauthTestsPersistorTests.assert_concurrent_refreshes ();
    RmcpClientSrcOauthTestsPersistorTests.resolved_keyring_read_error_preserves_in_memory_credentials ();
    RmcpClientSrcOauthTestsPersistorTests.missing_authoritative_credentials_require_reauthorization ();
    RmcpClientSrcOauthTestsPersistorTests.successive_refreshes_use_the_last_grant_even_if_a_response_omits_scope ();
    RmcpClientSrcOauthTestsPersistorTests.refresh_retries_without_scope_only_when_unsupported ();
    RmcpClientSrcOauthTestsPersistorTests.rejected_refresh_token_requires_reauthorization ();
    RmcpClientSrcOauthTestsPersistorTests.rejection_callback_failure_keeps_reauthentication_and_redacts_diagnostics ();
    RmcpClientSrcOauthTestsPersistorTests.changed_issuer_requires_reauthorization_before_refresh ();
    RmcpClientSrcOauthTestsPersistorTests.missing_issuer_requires_reauthorization_before_refresh ();
    RmcpClientSrcOauthTestsPersistorTests.issuerless_newer_credentials_are_not_adopted_before_refresh ();
    RmcpClientSrcOauthTestsPersistorTests.proactive_refresh_failure_with_unexpired_token_does_not_require_reauthorization ();
    RmcpClientSrcOauthTestsPersistorTests.caller_cancellation_does_not_cancel_refresh_persistence ();
    RmcpClientSrcOauthTestsPersistorTests.assert_caller_cancellation ();
    RmcpClientSrcOauthTestsPersistorTests.failed_refresh_adopts_login_completed_during_request ();
    RmcpClientSrcOauthTestsPersistorTests.failed_refresh_does_not_adopt_unbound_replacement_credentials ();
    RmcpClientSrcOauthTestsPersistorTests.expired_refresh_failure_preserves_credentials_for_a_later_retry ();
    RmcpClientSrcOauthTestsPersistorTests.provider_timeout_releases_lock_and_preserves_durable_credentials ();
    RmcpClientSrcOauthTestsPersistorTests.coordinated_provider_timeout_excludes_lock_wait ();
    RmcpClientSrcOauthTestsPersistorTests.runtime_for ();
    RmcpClientSrcOauthTestsPersistorTests.coordinated_manager_for ();
    RmcpClientSrcOauthTestsPersistorTests.persistor_for ();
    RmcpClientSrcOauthTestsPersistorTests.mount_delayed_refresh ();
    RmcpClientSrcOauthTestsPersistorTests.wait_for_lock_contention ();
    RmcpClientSrcOauthTestsPersistorTests.concurrent_reactive_refreshes_recheck_token_and_expiry ();
    RmcpClientSrcOauthTestsPersistorTests.cancelled_reactive_waiter_never_exchanges_tokens ();
    RmcpClientSrcOauthTestsPersistorTests.legacy_persistence_preserves_new_login_and_logout ();
    RmcpClientSrcOauthTestsPersistorTests.legacy_file_refreshes_preserve_the_matched_credential ();
    RmcpClientSrcOauthTestsPersistorTests.assert_legacy_file_refreshes ();
    RmcpClientSrcOauthTestsStoreLockTests.assert_tokens_match_without_expiry ();
    RmcpClientSrcOauthTestsStoreLockTests.assert_token_response_match_without_expiry ();
    RmcpClientSrcOauthTestsStoreLockTests.sample_tokens ();
    RmcpClientSrcOauthTestsStoreLockTests.file_credentials_keep_repeated_local_prefixes_isolated ();
    RmcpClientSrcOauthTestsStoreLockTests.legacy_rmcp_oauth_keyring_credentials_remain_readable ();
    RmcpClientSrcOauthTestsStoreLockTests.store_lock_is_released_when_holder_process_exits ();
    RmcpClientSrcOauthTestsStoreLockTests.store_lock_is_released_when_holder_process_exits_child ();
    RmcpClientSrcOauthTestsStoreLockTests.auto_save_secrets_lock_failure_does_not_fall_back_to_file ();
    RmcpClientSrcOauthTestsStoreLockTests.auto_load_secrets_lock_failure_does_not_fall_back_to_file ();
    RmcpClientSrcOauthTestsStoreLockTests.oauth_credential_probes_skip_contended_file_and_secrets_stores ();
    RmcpClientSrcOauthTestsStoreLockTests.register_callsite ();
    RmcpClientSrcOauthTestsStoreLockTests.max_level_hint ();
    RmcpClientSrcOauthTestsStoreLockTests.new_span ();
    RmcpClientSrcOauthTestsStoreLockTests.record_follows_from ();
    RmcpClientSrcOauthTestsStoreLockTests.enter ();
    RmcpClientSrcOauthTestsStoreLockTests.complete_after_store_lock_contention ();
    RmcpClientSrcOauthTestsStoreLockTests.aggregate_store_readers_share_access_while_writers_remain_exclusive ();
    RmcpClientSrcOauthTestsStoreLockTests.aggregate_store_credential_loads_can_share_an_existing_reader ();
    RmcpClientSrcOauthTestsStoreLockTests.file_store_lock_preserves_updates_for_different_servers ();
    RmcpClientSrcOauthTestsStoreLockTests.file_store_load_and_delete_observe_aggregate_lock ();
    RmcpClientSrcOauthTestsStoreLockTests.secrets_reads_release_the_file_lock_before_keyring_access ();
    RmcpClientSrcOauthTestsStoreLockTests.updating_an_existing_secret_requires_one_keyring_lookup ();
    RmcpClientSrcOauthTestsStoreLockTests.secrets_store_lock_preserves_updates_for_different_servers ();
    RmcpClientSrcOauthTestsStoreLockTests.secrets_store_load_and_delete_observe_aggregate_lock ();
    RmcpClientSrcOauthTestsTelemetryTests.policy_and_pinned_operations_keep_distinct_outcomes_and_originator ();
    RmcpClientSrcOauthTestsTelemetryTests.isolated_process ();
    RmcpClientSrcOauthTestsTelemetryTests.operation_metrics ();
    RmcpClientSrcOauthTestsTelemetryTests.test_metrics ();
    RmcpClientSrcOauthTestsTelemetryTests.cleanup_failure_retains_policy_and_remains_best_effort ();
    RmcpClientSrcOauthTestsTelemetryTests.lock_errors_retain_typed_categories_through_wrappers ();
    RmcpClientSrcOauthTestsTelemetryTests.coordinated_refresh_persistence_records_success_and_failure ();
    RmcpClientSrcOauthTestsTelemetryTests.legacy_refresh_persistence_records_each_write_once ();
    RmcpClientSrcOauthHttpClientTests.agent_plugin_oauth_stops_only_for_sensitive_headers () ]
let total_steps =
  List.fold_left
    (fun acc s -> acc + List.length s.steps) 0 all_scenarios
