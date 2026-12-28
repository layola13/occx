# Provider unit-test surface scan — verdict registry (2026-12-24)

Upstream baseline openai/codex 52baeae; occx head 4512af83.
Scope rule: main-path + true-difference clusters only; semantic
1:1 against upstream assertion semantics, pinned in occx
selftest form (no upstream test-code shape copied, synthetic
tokens only). Upstream provider-related test census: 1,254
cases in 19 crates (login 320, codex-api 294, model-provider
153, http-client 149, models-manager 67, backend-client 57,
model-provider-info 47, responses-api-proxy 33,
workload-identity 23, websocket-client 18, ollama 16,
agent-identity 16, websocket-auth 14, secrets 12, aws-auth 11,
keyring-store 9, lmstudio 8, chatgpt 7). This scan selects the
118-case subset below; the rest is async/live/concurrency,
platform-native, or already covered by the differential
registry (DIFFERENTIAL-VERDICT.md, 174 entries) and the 178
pre-existing selftest checks.

Verdicts: consistent = occx matches upstream assertion
semantics (pinned); true-diff-fixed = was a real difference,
fixed in this line and pinned; drift = registered version
skew, not a defect; blocked = cannot be decided by a unit
probe here (live credentials, async stream timing, native
keyring, root-owned rendering, TLS environment).

Selftest: 178 -> 196 checks, all pass; the 178 baseline check
names are unchanged and still pass (no regression). New pins
are the 18 `unit ...` checks in codex_provider_selftest.ml.

## True-difference roots found and fixed (this line only)

- R1 retry-delay parser (codex_api_error.try_parse_retry_delay):
  hand-rolled scan accepted a leading-dot number, stopped at a
  malformed first "try again in" occurrence, and treated only
  space/tab as regex \s. Now regex search semantics: first full
  match wins, \d+(\.\d+)?, full \s class.
- R2 secret redaction (codex_backend.redact_secrets): bearer
  match lacked the \b word boundary (NotABearer false
  positive), AWS key match lacked both \b boundaries, and the
  secret-assignment pattern (api key/token/secret/password
  assignments) was missing entirely. All three restored;
  keyword/separator/quote preserved on assignment redaction.
- R3 gateway OAuth validation (codex_provider_info.
  validate_gateway_oauth): secondary delivery header was never
  checked (reserved/invalid names accepted), duplicate
  http_headers/env_http_headers collisions were accepted,
  model_catalog_url/usage_url origin enforcement for
  gateway-origin credentials was missing,
  device_authorization_url was not validated, and the
  openai_delivery gate was missing. Endpoint URL validation
  now delegates to the Codex_http_client transcription
  (userinfo/fragment/host checks, verbatim wording, URL never
  echoed) instead of the weaker local prefix check.

## Per-case verdicts (118 selected)

### login token_data + access_token (15) — consistent
legacy_account_token_record_has_no_inferred_oauth_provenance,
id_token_info_parses_email_and_plan, _go_plan,
_hc_plan_as_enterprise, _ent26_plan,
_usage_based_business_plans, _enterprise_cbp_automation_plan,
_self_serve_business_prolite_plan, _handles_missing_fields,
_parses_fedramp_account_claim, jwt_expiration_parses_exp_claim,
_handles_missing_exp, _rejects_malformed_jwt,
workspace_account_detection_matches_workspace_plans,
classifies_personal_access_tokens_by_prefix.
Note: "hc" is a serde alias of Enterprise upstream, so the raw
value normalizes to "enterprise" on both sides.

### model-provider-info gateway_oauth (8)
parses_header_and_cookie_delivery consistent;
a_remote_device_authorization_url_requires_https
true-diff-fixed (R3); rejects_unsafe_endpoints_and_delivery_
collisions true-diff-fixed (R3);
credential_export_rejects_oauth_settings consistent
(expecting wording; TOML decode itself is config-line overlap,
registered only); gateway_bearer_requires_the_model_catalog_
to_share_its_origin true-diff-fixed (R3);
omitted_delivery_rejects_an_existing_provider_bearer
consistent; usage_url_follows_the_gateway_credential_origin_
policy true-diff-fixed (R3); usage_url_rejects_builtin_
providers consistent.

### model-provider-info main path (14) — consistent
test_deserialize_chat_wire_api_shows_helpful_error,
test_deserialize_websocket_connect_timeout (default 15s),
test_personal_access_token_uses_chatgpt_codex_base_url,
test_header_auth_uses_chatgpt_codex_base_url,
codex_backend_routes_require_codex_base_url,
test_uses_openai_actor_authorization,
test_built_in_model_providers_include_amazon_bedrock_
endpoints, _include_amazon_bedrock_runtime,
test_merge_configured_model_providers_adds_custom_provider,
test_validate_provider_aws_rejects_websockets,
test_deserialize_provider_auth_config_allows_zero_refresh_
interval, cyber_access_program_capability_uses_provider_
identity_and_explicit_overrides, request/stream retry caps
(100) and defaults (4/5) from the deserialize cases.
TOML-shape deserialize cases (ollama/azure/example/aws) are
config-line overlap: registered only, not re-pinned here.

### codex-api SSE + error parser (17)
parses_items_and_completed, parses_reasoning_summary_done,
parses_tool_call_input_deltas (custom-tool delta emitted,
function-call-arguments delta ignored), context_window_error_
is_fatal, context_window_error_with_newline_is_fatal,
quota_exceeded_error_is_fatal, cyber_policy_error_uses_
fallback_for_empty_message, malformed_failed_responses_use_
stream_error, test_try_parse_retry_delay,
test_try_parse_retry_delay_no_delay (seconds form),
test_try_parse_retry_delay_azure — consistent, except the
retry-delay edge semantics beyond the three upstream cases
are true-diff-fixed (R1). error_when_missing_completed and
emits_completed_without_stream_end: blocked (async stream
timing surface, root transport; stream-closed wording itself
is pinned in the baseline selftest). Safety-buffering and
model-verification metadata cases: consistent via baseline
pins (sse metadata events order).

### codex-api api_bridge (8) — consistent
map_api_error_maps_server_overloaded,
map_api_error_distinguishes_http_quota_errors_from_rate_
limits (incl. spend-limit scopes via terminal provider
error, slow_down as retry-limit),
only_an_explicit_workspace_403_stops_retries (detail/error
code and x-error-json arms; empty/other 403 stays
unexpected), map_api_error_maps_cloudflare_blocked_response_
to_user_message, 429 quota ladder baseline pin. Spend-scope
protocol mapping (CodexErrorInfo) is protocol-line overlap:
registered only.

### models-manager (9) — consistent
get_model_info_matches_namespaced_suffix,
_matches_hyphenated_provider_namespace_suffix,
_rejects_multi_segment_namespace_suffix_matching,
refresh_available_models_sorts_by_priority (visible sort),
build_available_models_picks_default_after_hiding_hidden_
models (visibility filter), bundled_models_json_roundtrips
(all bundled slugs round-trip). Cache TTL/etag/refresh
concurrency cases: blocked for unit probe (manager async
surface; refresh-strategy gate pinned in baseline).

### ollama + secrets (6)
supports_responses_for_dev_zero,
does_not_support_responses_before_cutoff,
supports_responses_at_or_after_cutoff,
test_base_url_to_host_root — consistent.
redacts_supported_bearer_tokens, avoids_bearer_false_
positives — true-diff-fixed (R2).

### websocket-auth (7) — consistent
capability_token_args_require_token_file_or_hash,
_reject_multiple_token_sources, _reject_malformed_token_hash,
capability_token_hash_policy_authorizes_matching_bearer_
token (401 on mismatch),
signed_bearer_args_default_clock_skew_and_trim_optional_
claims (30s default, trim-to-none),
validate_signed_bearer_secret_rejects_short_secret
(InvalidInput, 32-byte floor),
detects_unauthenticated_non_loopback_listener.
Signed-bearer JWT verify cases: consistent via baseline
websocket pins; not re-pinned.

### http-client outbound proxy (6) — consistent
no_proxy_matches_exact_suffix_wildcard_and_port (bare parent
domain does not match), parses_pac_proxy_tokens,
reports_direct_and_unsupported_proxy_tokens,
proxy_env_value casing precedence (baseline pin),
parse_proxy_list directive/socks/key-token (baseline pins).

### aws-auth + agent-identity (7) — consistent
sign_adds_sigv4_headers_and_preserves_existing_headers
(baseline sigv4 vector), sign_includes_session_token_when_
credentials_have_one, credentials_provider_failures_are_
retryable, deterministic_aws_auth_errors_are_not_retryable,
agent_registration_url_appends_to_authapi_base_url,
retryable_registration_error_accepts_429_and_5xx,
_rejects_hard_failures. IMDS/SSO/STS network-policy cases:
blocked-live.

### model-provider auth (4) — consistent
unauthenticated_auth_provider_adds_no_headers,
header_auth_adds_predefined_headers (bearer header shape),
openai_provider_enables_remote_compaction and account-state
cases via baseline provider pins. Ambient-auth inheritance
and bootstrap-cooldown cases: blocked (auth-manager async
surface, root wiring).

### True-difference clusters from the differential registry
#8/#153 root render/gates: blocked here, root-owned (provider
supply complete; no unit surface in this line can flip them).
#28/#53 TLS fingerprint: blocked, environment-bound
(OpenSSL version), unchanged.

## Counts

Selected 118: consistent 104, true-diff-fixed 6 cases across
3 roots (R1/R2/R3), drift 0 new, blocked 8 (2 SSE stream
timing, 3 models cache/refresh async, 2 auth-manager async,
1 aws network-policy group counted as one cluster case) plus
the 4 pre-registered differential true differences carried
as blocked/root above. No previously-consistent case flipped
to true-diff; baseline 178 checks all still pass.

## Overlap registered only (not replaced)

Config-line TOML provider decode; protocol-line plan-type
serde and CodexErrorInfo spend mapping; tools/protocol
config resolution already registered in
DIFFERENTIAL-VERDICT.md. ococ overlap unchanged.

## Root list for the coordinator

- Root render/gates #8/#153: still needs root consumption of
  codex_exec_root_supply; provider side unchanged.
- TLS #28/#53: environment-bound, unchanged.
- No new root-owned root found in this scan; R1/R2/R3 were
  provider-line and are fixed in place.

## Expansion scan (2026-12-26, provider unit surface round)

Denominator re-censused at upstream 52baeae: 1,254 cases in 18
crates (login 320, codex-api 294, model-provider 153,
http-client 149, models-manager 67, backend-client 57,
model-provider-info 47, responses-api-proxy 33,
workload-identity 23, websocket-client 18, ollama 16,
agent-identity 16, websocket-auth 14, secrets 12, aws-auth 11,
keyring-store 9, lmstudio 8, chatgpt 7). No cross-track sums.

Registered: 118 -> 196 in this round (+78 new cases, pinned as
probes in codex_provider_unit_surface_expansion.ml,
registry_count 78, plus one extra negative pin); with the
parallel api_bridge round (+26, see below) the cumulative
registry is 222. Remaining unregistered: 1,032,
all in the exclusion classes below; completeness long tail is
registered only, not fake-pinned.

New clusters (78):
- model-provider auth/bearer/capabilities (11):
  custom_provider_does_not_inherit_ambient_auth_headers,
  _does_not_inherit_ambient_bedrock_auth,
  _uses_explicit_bearer_instead_of_ambient_auth,
  api_key_fedramp_routing_follows_the_selected_provider_credential,
  custom_provider_uses_command_resolved_auth,
  openai_provider_preserves_ambient_auth_headers,
  openai_provider_rejects_bedrock_api_key_auth,
  bearer_auth_provider_reports_when_auth_header_will_attach,
  _adds_auth_headers,
  _adds_fedramp_routing_header_for_fedramp_accounts,
  capability_overrides_preserve_unspecified_provider_defaults.
- model-provider-info merge/validate (19): managed residency,
  create bedrock/runtime (+aws configuration), mantle client
  agent header, merge aws override, runtime overrides
  independently, bedrock transport overrides, gcp transport
  overrides, gcp endpoint override, gcp relative
  credential_file rejection, bedrock non-default field
  rejection, bedrock default fields allowed, aws conflicting
  auth, aws auth_refresh command, aws credential_export
  command (+profile conflict), builtin openai catalog override
  preserves inference/identity, rejects untrusted
  destinations, accepts existing chatgpt hosts.
- chatgpt connectors (5): batch_app missing optional metadata,
  excludes/keeps accessible connectors by all-loaded flag,
  connectors_for_plugin_apps requested-only and
  formerly-disallowed preservation.
- keyring-store (9): typed-cause classification without
  message guessing, length error redaction, macOS keychain
  kinds, native backend classification, unavailable secret
  service, dbus io kind, read-only keychain, payload-bearing
  redaction, debug native details. Platform cfg arms pinned
  through the typed classify functions on Linux.
- secrets (4): environment_id cwd fallback, manager local
  round-trip, newer schema version rejection, set fails when
  keyring unavailable.
- ollama (3): pull decoder status/success, pull decoder
  progress, line-buffer partial-line scan.
- websocket-auth (7): capability token hash acceptance,
  signed-bearer mode-required flags, signed bearer valid /
  tampered / multiple audiences / alg-none / missing-exp.
- gcp vertex (8): global default, explicit location, missing
  project wording, path-component rejection, independent field
  resolution, empty configured project no fallback, configured
  project+location endpoint, configured base_url bypass.
- bedrock mantle/runtime/error (12): region endpoint,
  unsupported region, profile+mantle service, configured
  region, runtime endpoint, bedrock service, expired
  signature guidance, retry deadline preservation, generic
  401, generic other-status signature error, refreshable
  classification ladder, credential-export config vs retryable.

True-difference roots found and fixed this round:
- R4 resolve_provider_auth wiring gap: production had bearer /
  ambient header pieces but no resolve_provider_auth entry, so
  ambient inheritance, explicit-bearer priority, command-auth
  fallthrough, Bedrock-ambient rejection and fedramp routing
  by selected credential were unpinned at the production seam.
  Added bearer_auth_for_provider (env_key api_key first, then
  experimental_bearer_token; missing env var fails closed,
  never falls through to the literal), resolve_provider_auth_
  headers and uses_fedramp_api_key in codex_provider_runtime.
- R5 keyring BadEncoding wording: was "The stored credential
  is not valid UTF-8", upstream Display is "Data is not UTF-8
  encoded" (payload never echoed). Fixed in production and
  the semantics model.
- R6 bedrock mantle unsupported-region wording: missing the
  "Fatal error: " prefix upstream carries. Fixed in
  production, semantics models, and the old selftest pin that
  had encoded the wrong wording.

Negative probes folded in: wrong/tampered JWT and alg-none
401 fail-closed, missing env_key with literal token present
errors instead of using the literal, malformed pull wire
(non-string status, negative total) yields no events,
untrusted catalog hosts (userinfo, lookalike suffix, http)
rejected, relative credential_file rejected. Wiring
reachability: every probe drives production entry points
(resolve_provider_auth_headers, merge_configured_model_
providers, ws_auth_authorize_upgrade, backend set/get/delete,
vertex_base_url, map_bedrock_api_error), not local models.
Synthetic credentials only.

Exclusions (remaining unregistered, by class): async/live/
concurrency and stream-timing cases (auth-manager refresh,
models cache/refresh, gateway/runtime/shared-state,
websocket-client dialer, lmstudio/ollama server probes);
platform-native arms beyond typed classification (macOS/
Windows keyring and proxy, native TLS); config-line TOML
decode overlap (provider/auth/aws deserialize shapes);
protocol-line overlap (plan-type serde, CodexErrorInfo
mapping); backend-client/codex-api/login long tail already
covered by the differential registry or completeness rounds
and truncated here as registered-only. ococ overlap:
registered only, unchanged.

## api_bridge transcription (2026-12-26, provider utest round)

Source: codex-api/src/api_bridge_tests.rs (29 test fns at
52baeae). Transcribed 26 fns semantic 1:1 as 12 checks in
codex_provider_utest_api_bridge.ml, wired into
codex_provider_selftest: content_filter + typed-error
preservation, http provider-code classification table, cyber
policy 400/wrapped-websocket/missing-message fallback,
http+wrapped typed errors (5 codes x wrapped/plain x
present/missing/empty/blank message), catalog-miss and
unsupported-value subreasons, misalignment 400/403 + details
403 + wrapped details + other-400-generic, request
authorization denied attribution, quota-vs-rate-limit table,
route_rate_limit subreason arm, gateway spend-limit guidance
and optional snapshot, usage-limit window/limit_name/
no-limit-id-fallback/reached-type snapshot copy/unparseable
reached-type, explicit workspace-403 full table, identity
auth header extraction, runtime auth denials (body and
x-error-json arms). Negative probes are the upstream
negative rows, permanent in the same checks. First run: all
12 checks passed, no production fix needed; no true
difference found in this cluster. Already pinned earlier and
not re-counted: server_overloaded, cloudflare blocked
message.

Blocked (3 fns + 1 arm): http_policy_capacity_preserves_
retry_advice_and_terminal_behavior, map_api_error_preserves_
retry_delay, http_retry_deadline_survives_mapping_and_
respects_terminal_errors, and the RetryAfter advice arm of
route_rate_limit_subreason_preserves_the_429_error_and_
retry_advice. These assert paused-clock RetryAfter deadline
and elapsed-advice semantics; occx map_transport_http /
map_api_error expose retry_after as remaining seconds only,
no deadline surface at this boundary, so they cannot be
decided by a unit probe here without inventing semantics.

## Round two expansion (2026-12-26, provider unit surface)

Denominator unchanged 1,254. Registered 222 -> 257 (+35 new
cases pinned in codex_provider_unit_surface_round_two.ml,
registry_count 35, plus 2 safety-buffering re-pins already
counted in the first 118 and not re-counted). Remaining
unregistered: 997, same exclusion classes as the expansion
round (async/live/concurrency, platform-native, config-line
TOML overlap, protocol-line overlap, differential/completeness
long tail registered only). No cross-track sums.

Lion four-class split this round: pure semantic 25
(models-manager model_info 7, collaboration_mode_presets 2,
chatgpt_hosts 1, openai_endpoints 2, header_map 2,
retry_after 2 with explicit epoch-ms clock instead of the
paused tokio clock, rate_limits 5, azure provider detection
1, oauth error 2 + diagnostics 1); mock IO 10 (offline
model_info overrides 2 via construct_model_info seams,
responses-api-proxy read_api_key 8 via chunk reader);
blocked 0 new; implementation detail 2 arms only (header_map
sensitive-bit omission and Debug-format summary have no occx
header representation; unreadable-value, unrelated-header,
empty-primary fallback arms pin in production).

First real run: 34/37 probes passed; failure cluster frozen
at 3 (collaboration presets 2, sanitize_url 1), fail-open
checked first (no credential leak in either cluster; the
sanitize deviation was encoding-only). Assertions were not
changed; production was fixed:

- R7 collaboration bundled supply missing:
  builtin_collaboration_mode_presets required caller-supplied
  texts and provider had no bundled template supply; feeding
  it from catalog collaboration_modes rows fails (plan is
  null, default is a shorter variant missing the plain-text
  question instruction). Added
  codex_collaboration_mode_templates.ml (verbatim upstream
  collaboration-mode-templates plan/default) and
  bundled_collaboration_mode_presets in
  codex_gateway_discovery, matching
  ResolvedModelMessages::bundled() fallback semantics.
- R8 sanitize_url already-redacted value: upstream
  diagnostics assertion preserves TOKEN=<redacted> literally
  while a freshly redacted code=abc encodes to
  code=%3Credacted%3E; occx encoded both. Production now
  keeps an already-redacted sensitive value literal and
  still form-encodes fresh redactions; non-sensitive keys
  keep encoding. No secret survives either form.

Negative probes permanent in the same checks: host suffix
tricks, unsupported-vs-other origins, userinfo/port/http
credential origins, invalid retry-after advice (negative,
signed, fractional, overflow), invalid API key bytes and
UTF-8, buffer-filled key, oauth secret redaction in plain
and JSON-escaped forms. Wiring: every probe drives
production entries (with_config_overrides,
bundled_collaboration_mode_presets, construct_model_info,
classify_openai_api_url, parse_rate_limit_for_limit,
parse_token_error_detail, read_auth_header_with), not local
models. Synthetic credentials only.

Selftest: dune build -j 2 green; full provider selftest
742 ok checks, all self-checks passed, including the new
unit surface round two registry check; no previously passing
check flipped.

## Round three expansion (2026-12-26, provider unit surface)

Denominator unchanged 1,254. Registered 257 -> 304 (+47 new
cases pinned in codex_provider_unit_surface_round_three.ml,
registry_count 47). Remaining unregistered: 950, same
exclusion classes as round two. No cross-track sums.

Cluster: codex-api realtime_websocket methods.rs (51 upstream
cases, the largest remaining pure-semantic cluster). Lion
four-class split: pure semantic 43 (v1 event parsing 13, v2
event parsing 13, terminal sideband statuses + handshake
status mapping 2, merge_request_headers precedence 1,
websocket URL shaping 13 incl. frameless live rewrite,
intent omission per parser/mode, call-id join, traversal
encoding and dot-only rejection, webrtc sideband ignoring
provider base; v1 transcription treated as conversational
1); mock IO 4 (transcript tail-after-handoff and
reconnect-reconcile via in-process message channel driving
events_next_event/take_transcript_tail 2, v2 and
transcription session-update shape via production outbound
shaping 2); blocked 4 (writer_policy_failure_reaches_
realtime_events, websocket_termination_classification_
preserves_protocol_behavior, e2e_connect_and_exchange_
events_against_mock_ws_server, send_does_not_block_while_
next_event_waits_for_inbound_data: async socket timing /
mock-server surface, not decidable by a unit probe here;
their session/message shape arms are pinned in the mock-IO
probes above); implementation detail 0.

First real run: all 47 probes passed, no production fix
needed, no true difference in this cluster (fail-open arms
checked first: dot-only call ids rejected with upstream
wording, traversal call id percent-encoded as one segment,
intent query override ignored, unsupported scheme errors,
v1 audio missing shape dropped not defaulted, malformed /
unknown payloads parse to None). Negative probes permanent
in the same checks. Wiring: every probe drives production
entries (parse_realtime_event, events_next_event,
websocket_url_from_api_url(_for_call),
client_webrtc_sideband_url, merge_request_headers,
session_update_message), not local models. Synthetic
values only.

Selftest: dune build -j 2 green; full provider selftest
743 ok checks, all self-checks passed, including the new
unit surface round three registry check; no previously
passing check flipped.

## Round four expansion (2026-12-26, provider unit surface)

Denominator unchanged 1,254. Registered 304 -> 344 (+40 new
cases pinned in codex_provider_unit_surface_round_four.ml,
registry_count 40). Remaining unregistered: 910, same
exclusion classes as round three. No cross-track sums.

Cluster: codex-api SSE responses remainder (responses.rs
tests 24 unregistered of 44; the other 20 were registered in
round one or blocked there) plus responses_error_tests.rs
(16). Lion four-class split: pure semantic 31, mock IO 9
(decoder sequences: terminal ends stream, advisory hold +
matching terminal, keep-open forms, safety notifications),
blocked 1 arm (the 3s advisory-hold timer expiry inside
cyber_fallback_requires_the_matching_terminal: async clock
surface, sequence/flush arms pinned, deadline registered
here; the SSE transport poll is capped at the deadline
through the idle activity clock, the websocket loop flushes
on next frame/EOF), implementation detail 2 arms (budget
units ride Completed usage_metadata JSON; spawn request id
reads through preferred_request_id).

First real run: 33/40 probes passed, baseline 743 ok checks
unchanged; failure cluster frozen at 7, fail-open first:
cyber fallback 3 (hint survived ambiguous/partially-executed
failures and the advisory was emitted immediately instead of
held for its matching terminal), incomplete partial output
1, header-event shape 3 (probe assertions stricter than
upstream, which filters RateLimits / reads the first event;
aligned to the upstream assertion shape, not weakened).
Assertions otherwise unchanged; production was fixed:

- R9 cyber envelope binding missing: process_event error arm
  never called bind_cyber_failure, so a daybreak_recovery /
  response beside the error kept the fallback hint; HTTP arm
  used the bare terminal parse instead of
  parse_http_provider_error, same gap. Both bound now.
- R10 cyber terminal gating + refusal wiring missing:
  response.failed cyber errors bound no id/usage/program and
  kept the hint for missing id, non-failed status, envelope
  mismatch, non-standard program, daybreak_recovery, or
  non-empty/missing output; and the CyberRefusal hold state
  machine existed only in the semantics model, so production
  SSE/websocket emitted a hinted advisory immediately.
  process_event now gates/binds exactly as upstream, and
  codex_sse carries the refusal state machine wired into the
  SSE decoder (observe/handle/pending, EOF + deadline flush
  in transport) and the websocket loop.
- R11 incomplete partial output dropped: Response_incomplete
  had no partial_output/token_usage fields. Added both;
  process_event retains output items explicitly marked
  incomplete and the validated usage object.

Negative probes permanent in the same checks: ambiguous and
partially-executed cyber failures lose the hint, foreign
terminals bind no usage/program, output before the advisory
withholds it, retry headers never revive terminal errors,
malformed misalignment details keep the fatal error, invalid
retry-after header values fall back to plaintext advice.
Wiring: every probe drives production entries
(parse_sse_text/feed, usage_of_json, header_events,
model_refresh_hint, map_api_error, map_transport_http,
retry_delay_ms), not local models. Synthetic values only.

Selftest: dune build -j 2 green; full provider selftest
744 ok checks, all self-checks passed, including the new
unit surface round four registry check; no previously
passing check flipped.

## Round five expansion (2026-12-26, provider unit surface)

Denominator unchanged 1,254. Registered 344 -> 384 (+40 new
cases pinned in codex_provider_login_auth_unit_surface.ml,
registry_count 40). Remaining unregistered: 870, same
exclusion classes as round four. No cross-track sums.

Cluster: login auth main path — account_user_id_tests.rs
(6), bedrock_api_key_tests.rs (6), source_tests.rs (7),
change_state_tests.rs (6 of 7), storage_tests.rs
file/ephemeral/compare-commit subset (15; the keyring/
secrets-backend storage cases and storage_policy_tests.rs
remain for a later round). Lion four-class split: pure
semantic 18, mock IO 22 (tempdir file storage and manager
reload/logout/external-source sequences), blocked 1 case
(captured_credentials_are_revoked_if_account_changes_
before_client_construction: http-client network-policy
client construction/send surface; the owner-generation
invalidation it rides on pins in the generation table) plus
the network-policy permit arms inside two change_state
cases (owner-invalidation counts pin here, permit
enforcement is http-client surface), implementation
detail 0.

First real run: 38/40 probes passed, baseline 744 ok checks
unchanged; failure cluster frozen at 2 (legacy identity
persistence, reload read failure), both harness-shape
alignments to the upstream assertions (on-disk tokens
compared against the on-disk snapshot, cached tokens
compared against the loaded snapshot), assertions not
weakened. True-difference roots found and fixed in
production before the run:

- R12 auth manager generation state missing: production had
  same_owner/same_source predicates but no AuthManager
  cached-auth state, so generation/owner/source/login
  retirement, auth_change_state_for source binding,
  preference-key currency, publish-reloaded fencing,
  logout invalidation, external-source outage retention and
  explicit-api-key reload isolation were unwired. Added
  auth_manager_state in codex_auth_modes (set_cached_auth
  generation bookkeeping, reload/logout/external arms,
  from_external_chatgpt_tokens, get_chatgpt_account_user_id,
  from_auth_dot_json dispatch, login_with_api_key store
  mode, persist_agent_identity_record without credential
  reload).
- R13 api workload identity not carried: Api_key_auth held
  only the key string, so same_owner/same_source could not
  retire a changed service account and the platform-WIF
  source-continuity branch never fired. Api_key_auth now
  carries ApiTokenMetadata; workload changes retire owner
  and source, a same-family WIF refresh preserves source.
- R14 get_account_id fell back to the retained ID token:
  token-backed auth now exposes only the selected
  account_id, matching upstream (the retained ID token may
  describe the previous workspace).
- R15 compare-and-save refresh commit missing: a stale
  refresh could overwrite another writer, and a ChatGPT
  root refresh dropped other_sessions/unknown fields.
  compare_and_save_auth(_file) generation-checks the stored
  grant and preserves the document tail on ChatGPT roots.
- R16 agent-identity record email shape: empty email loaded
  as a present empty string and a missing email was written
  omitted; upstream loads empty as None and writes missing
  as "". Both normalized, task_id null likewise.
- R17 stored-credential error echoed the offending value:
  an unknown auth_mode variant was interpolated into the
  deserialize error, leaking credential material into
  reload/refresh errors. The variant value is no longer
  echoed and stored agent-identity JWT material is
  validated without echoing claims.

Negative probes permanent in the same checks: malformed/
unscoped account-user claims yield None without breaking
ordinary auth, a returning login never revives a retired
source, sessionless tokens claim no continuity, corrupt
stored credentials neither leak values nor clear cached
identity/generations, read-only and hard-linked credential
files are never replaced, symlink cycles are rejected, and
a stale compare-commit never overwrites another writer.
Wiring: every probe drives production entries
(auth_manager_* state, from_external_chatgpt_tokens,
codex_auth_chatgpt_account_user_id, login_with_bedrock_*,
save/load/delete auth storage, compare_and_save_auth),
not local models. Synthetic credentials only.

Selftest: dune build -j 2 green; full provider selftest
745 ok checks, all self-checks passed, including the new
unit surface round five registry check; no previously
passing check flipped.

## Round six expansion (2026-12-26, provider unit surface)

Denominator unchanged 1,254. Registered 384 -> 423 (+39 new
cases pinned in codex_provider_http_proxy_cookie_unit_surface.ml,
registry_count 39). Remaining unregistered: 831, same
exclusion classes as round five. No cross-track sums.

Cluster: http-client transport/auth surface —
outbound_proxy_tests remainder (17 of 23; proxy_env/PAC/
direct/no_proxy registered in round one), outbound_proxy_
redirect_coverage_tests (6), route_aware_redirect_tests (4),
chatgpt_cloudflare_cookies tests (12). Lion four-class split:
pure semantic 27, mock IO 12 (loopback proxy/origin listeners
driving the production route-aware pool and native sending
engine with absolute-form proxy requests, single-flight
resolver threads), blocked 2 (async_resolution_uses_cached_
route_before_global_permit and async_resolution_yields_while_
cache_is_locked are windows/macOS cfg arms; the cached-route
decision pins through the cache probes, permit/lock yielding
is platform async surface), implementation detail 0.

First real run: all 39 probes passed, baseline 745 ok checks
unchanged, no assertion weakened. True-difference roots
found and fixed in production before the run (fail-open
first: credential scope):

- R18 chatgpt cookie store missing: production had only a
  builder flag, so configured cookies, the shared
  infrastructure-only store, path/domain/expiry scoping and
  the https/wss factory header were unwired; a session cookie
  had no production barrier against entering a shared store.
  Added the cookie jar, allowlist, factory configured-cookie
  store (clone shares, equality by value), sensitive-bit
  propagation and response-cookie retention in
  codex_http_client. Session/account cookie names are refused
  by allowlist; configured cookies go only to https ChatGPT
  hosts and never enter the shared store.
- R19 route-aware pool execution missing: redirect execution
  existed without per-hop route resolution, route-change
  Proxy-Authorization stripping, final-outcome-only logging
  or transport error classification, and the native engine
  could not pin a resolved route for a hop. Added
  route_aware_pool_execute/stream in codex_http_engine
  (exact-URL route per hop, invalid/socks proxy as build
  error carrying only the route class, cross-origin
  credential strip, route-change proxy-auth drop, sanitized
  errors/logs with initial URL only) and a route override +
  redirect switch in codex_native_http so the resolved route
  is the route actually dialed; a concrete route is never
  silently dropped to the fallback engine.
- R20 system-proxy single-flight was only a comment: the
  decision cache had no lock, so concurrent resolvers could
  both run platform resolution. The cache mutex is now held
  across resolution and waiters re-check the cache.
- R21 macOS configuration entry missing: only the entry-list
  classifier existed; an invalid destination now yields
  Unavailable without reading settings or executing PAC.

Negative probes permanent in the same checks: credentials
stripped cross-origin and on route change, session cookies
refused from the shared store, plain-http/non-ChatGPT cookie
URLs rejected, invalid and socks proxies are build errors,
logs and connection errors carry no redirect target, query
secret or error text, cache keys retain no raw URL.
Wiring: every probe drives production entries
(resolve_proxy_route_with, route_aware_pool_execute/stream,
redirect_request, factory cookie header/store), not local
models. Synthetic values only.

Selftest: dune build -j 2 green; full provider selftest
746 ok checks, all self-checks passed, including the new
unit surface round six registry check; no previously
passing check flipped.

## Round seven expansion (2026-12-26, provider unit surface)

Denominator unchanged 1,254. Registered 423 -> 473 (+50 new
cases pinned in codex_provider_models_manager_unit_surface.ml,
registry_count 50). Remaining unregistered: 781, same
exclusion classes as round six. No cross-track sums.

Cluster: models-manager catalog main path — manager_tests.rs
remainder (42 of 48; namespaced-suffix 3, priority sort,
build_available_models and bundled round-trip were registered
in round one) plus api_key_discovery_tests (3),
cache_identity_tests (2) and catalog_origin_tests (3). Lion
four-class split: pure semantic 14 (static default/info,
origin selection, access-program matching), mock IO 36
(tempdir file cache + typed mock endpoint queue driving the
production manager load/refresh/etag/invalidate entries),
blocked arms only: catalog lookup metric tuples and the
try-lock busy row (process-wide metrics/lock surface; catalog
behavior and outcome sources pin here), implementation
detail 0. Harness adaptations, assertions unchanged: the
injected in-memory cache becomes the file cache (TTL renewal
therefore pins file semantics past half-TTL; zero-TTL drops
pin via an expired entry), and auth modes are the manager's
endpoint predicates.

First real run: all 50 probes passed, baseline 746 ok checks
unchanged, no assertion weakened. True-difference roots found
and fixed in production before the run (fail-open first:
another identity's catalog and rejected credentials):

- R22 bundled seed identity missing: create_manager seeded an
  empty entry with no identity, so snapshot selection and etag
  baselines saw no endpoint identity before the first refresh
  (a catalog-etag hint against the seed could not classify as
  mismatch, and the seeded catalog was only a fallback). The
  entry now seeds the endpoint identity and the bundled
  catalog, cleared for explicit provider catalogs and
  skip_bundled_seed, matching with_settings/with_provider_
  catalog.
- R23 credentials-rejected fetch errors had no producer:
  fetch_error.credentials_rejected existed but every producer
  set it false, so RefreshTokenFailed/GatewayLoginRequired
  from the endpoint/auth layer could never invalidate an
  authoritative catalog (only HTTP 401/403 could). Added the
  typed sender seam (fetch_models_with_typed,
  fetch_and_update_typed, load/refresh/initialize _typed);
  plain transport string errors remain never credential
  rejections.
- R24 manager-level get_model_info/catalog origins unassembled:
  construct/origin/matching pieces existed but no production
  entry applied selection, explicit-catalog exact-only
  matching, bundled recovery gating (omitted bundled slug
  stays synthetic without bundled auth; unknown ChatGPT slug
  inherits bundled-default metadata as synthetic) or the
  tool-search fallback. Added manager_get_model_info,
  manager_catalog_with_origins, manager_list_models,
  manager_confirms_access_programs and static get/list in
  codex_gateway_discovery, fresh/refreshed catalog accessors
  in codex_models_refresh, and the Explicit_config_origin
  model origin (static catalogs could not record their
  supplied origin).

Negative probes permanent in the same checks: another
identity's cached catalog is never served and survives a
failed discovery untouched, access rejection (401/403/
refresh-token/gateway-login) invalidates snapshot and cache
until a successful refresh while timeout/429/503/404/
malformed/login-in-progress preserve snapshot, freshness,
etag and cache, discovery opt-out hides fetched and cached
catalogs and blocks fetches, explicit catalogs match exact
ids only, model-etag hints for bundled/absent/namespaced slugs
never fetch, matching etag cannot renew another identity's
or version's cache entry. Wiring: every probe drives
production entries (refresh/initialize typed load, snapshot,
etag hints, cache store/load/TTL, manager/static get_model_
info and origins), not local models. Synthetic values only.

Selftest: dune build -j 2 green; full provider selftest
747 ok checks, all self-checks passed, including the new
unit surface round seven registry check; no previously
passing check flipped.

## Round eight expansion (2026-12-26, provider unit surface)

Denominator unchanged 1,254. Registered 473 -> 509 (+36 new
cases pinned in codex_provider_model_provider_unit_surface.ml,
registry_count 36). Remaining unregistered: 745, same
exclusion classes as round seven. No cross-track sums.

Cluster: model-provider auth/provider main path —
provider_tests.rs remainder (16 of 23; remote-compaction
enablement and the six account-state cases were registered
in round one), auth_tests.rs async remainder (8 of 17; the
nine synchronous cases were registered earlier),
models_identity_tests.rs (5), workspace_routing_tests.rs
(3), request_preparation_tests.rs (1), and
models_endpoint_tests.rs tool-search/command-auth cases
(3). Lion four-class split: pure semantic 15 (capabilities,
approval model, identity digest, endpoint predicates),
mock IO 21 (manager snapshots/owner binding, bootstrap
registration counter, workspace-routing resolver, AWS
refresh/export commands, catalog fetch), blocked arms only:
Arc strong-count and weak-release timing in the
shared-bedrock case (sharing and configuration keying pin
here), implementation detail 0. Harness adaptations,
assertions unchanged: async manager/external-auth surfaces
drive the production auth-provider and configured-provider
records over snapshot/owner seams, and the wiremock
registration endpoint becomes a counting bootstrap seam
(three attempts per bootstrap).

First real run: all 36 probes passed, baseline 747 ok
checks unchanged, no assertion weakened. True-difference
roots found and fixed in production before the run
(fail-open first: credential scope):

- R25 first-party auth path ignored command auth:
  provider_uses_first_party_auth_path checked requires/
  env-key/bearer/aws but not auth, so a command-auth
  provider entered the ChatGPT agent-identity bootstrap
  scope, workspace routing and tool-search fallback paths
  upstream reserves for first-party credentials. Fixed in
  all three copies (provider_runtime, gateway_discovery,
  configured-provider execution).
- R26 default OpenAI route was a string compare:
  is_default_openai_route rejected the Url-normalized
  spellings upstream accepts (explicit :443, trailing
  dot-segment), so tool-search fallback and bundled-model
  auth silently turned off for the default route spelled
  that way. Both copies now compare the normalized
  scheme/host/port/path and reject userinfo/query/fragment
  and non-default ports.
- R27 workspace routing carried no account identity: the
  routing record dropped chatgpt_account_id, so routing
  discovered for another workspace would reroute this
  session's credentials instead of failing closed. The
  record now carries the account id and the configured
  provider validates it against the selected auth before
  applying the origin rewrite.
- R28 bootstrap failure cooldown was unwired: the
  cooldown field existed but nothing recorded or consulted
  it, so every new session re-ran agent registration
  against a failing endpoint. The auth-manager seam now
  records BootstrapUnavailable per account for the
  upstream one-hour cooldown, suppresses re-registration
  across sessions on the same manager, and clears on any
  other outcome; a different account is not suppressed.
- R29 command-auth manager was indistinguishable: the
  provider built a plain manager for command auth with no
  external-auth marker, so has_external_auth could not be
  observed at the production seam. The manager record now
  carries the flag and command-auth construction sets it.

Negative probes permanent in the same checks: a switched
account never revives a bound provider (even when its
token is selected again), a permanent refresh failure
never reuses the failed credential on a late rejection,
policy denial never retries, another workspace's routing
and a dropped routing owner fail closed, credentials
never gain a build version on non-OpenAI destinations,
explicit provider tokens survive a workspace switch
during setup in one attempt, and catalog identity tracks
account/email/user/plan/catalog URL while ignoring token
rotation and unused logins. Wiring: every probe drives
production entries (configured/bedrock provider records,
auth_provider_from_auth{,_manager},
resolve_provider_auth_for_scope, models identity,
workspace routing, prepare_provider_request, endpoint
predicates), not local models. Synthetic values only.

Selftest: dune build -j 2 green; full provider selftest
748 ok checks, all self-checks passed, including the new
unit surface round eight registry check; no previously
passing check flipped.

## Round nine expansion (2026-12-26, provider unit surface)

Denominator unchanged 1,254. Registered 509 -> 547 (+38 new
cases pinned in codex_provider_backend_client_unit_surface.ml,
registry_count 38). Remaining unregistered: 707, same
exclusion classes as round eight. No cross-track sums.

Cluster: backend-client main path — client.rs (13), types.rs
workspace messages (1), analytics_tests.rs (4),
chatgpt_turn_cost_tests.rs (4), plan_history_tests.rs (1),
profile_tests.rs (1), rate_limit_resets_tests.rs (2),
task_usage_tests.rs (2), thread_usage_tests.rs (8) and
turn_usage.rs tests (2). Lion four-class split: pure
semantic 14 (plan/reached mapping, snapshot preference,
paths and payloads, visible totals, decimal credit
ordering, workspace-message and reset payload decoding),
mock IO 24 (injected transport seam driving the production
client entries, the wiremock role upstream), blocked 0,
implementation detail 0. client_request_tests.rs (12) and
runtime_auth_tests.rs (7) remain for a later round, with the
bootstrap-fallback and runtime-auth credential-scope arms
still unregistered there.

First real run: all 38 probes passed, baseline checks
unchanged, no assertion weakened. True-difference roots
found and fixed in production before the run (fail-open
first: credential scope and billing-shape acceptance):

- R30 backend client execution missing: production had URL
  helpers and mapping fragments but no client entry, so
  header precedence (client auth and the selected account
  replace provider-supplied authorization/account headers),
  provider-scope filtering (only openai-organization/project
  forwarded to the API-key turn-cost endpoint), analytics
  host rewrite, user-settings cache revalidation headers,
  thread/task batch validation before HTTP, response
  ownership rejection (duplicate or unrequested rows, another
  thread's totals), ordinary-usage permission from the
  backend allowed flag rather than the display percent, and
  plan-history 404-as-undeployed were unwired. Added
  codex_backend_client.ml and codex_backend_analytics.ml
  with an injected transport seam.
- R31 analytics decode accepted any JSON: the semantics
  verdict returned the report arm for every parseable body,
  so another report's billing shape would be accepted and
  could surface in diagnostics. Each report now decodes
  only its own contract and failures carry the fixed
  "Invalid analytics response." wording without the body;
  profile, task and thread decode errors likewise never
  echo the payload.
- R32 backend plan mapping passed unknown values through:
  upstream PlanType serde has an other-arm, so an
  unrecognized raw plan decodes as Unknown; occx returned
  the raw string. map_backend_plan_type now maps every
  unrecognized value to "unknown" (education still maps to
  "edu", known variants keep their spelling).

Negative probes permanent in the same checks: provider
authorization/account headers never override client auth,
non-scope provider headers are not forwarded, another
report's analytics shape and another thread's usage are
rejected without body echo, invalid thread/task batches
fail before any HTTP, duplicate and unrequested response
rows are rejected even when amounts are absent, a missing
ordinary-usage decision is not permission, explicit-null
native USD hides the visible total while omitted native USD
is legacy zero, and invalid decimal credits are rejected.
Wiring: every probe drives production entries (make_client,
headers, get_user_settings, list_workspace_messages,
rate_limit_snapshots_from_payload, preferred_snapshot,
get_rate_limits_with_reset_credits, get_account_analytics,
get_plan_limit_history, get_account_profile,
query_chatgpt_turn_costs, get_thread(s)_usage, get_task_usage,
query_api_key_turn_costs{,_at}), not local models. Synthetic
values only.

Selftest: dune build -j 2 green; full provider selftest
749 ok checks, all self-checks passed, including the new
unit surface round nine registry check; no previously
passing check flipped.

## Round ten expansion (2026-12-26, provider unit surface)

Denominator unchanged 1,254. Registered 547 -> 573 (+26 new
cases pinned in
codex_provider_backend_request_unit_surface.ml,
registry_count 26). Remaining unregistered: 681, same
exclusion classes as round nine. No cross-track sums.

Cluster: backend-client remainder + chatgpt crate —
client_request_tests.rs (12), client/runtime_auth_tests.rs
(7), chatgpt connectors.rs merge/batch (5) and
chatgpt_client_runtime_auth_tests.rs (2). This closes the
backend-client (57/57) and chatgpt (7/7) crates. Lion
four-class split: pure semantic 6 (fedramp claim gating,
connector merge/batch shaping), mock IO 20 (injected
transport + registration seams driving the production
request/runtime/helper entries, the wiremock role
upstream), blocked 0, implementation detail 0. The stalled
body and post-connect proxy cases pin at the transport
classification seam (Body_timeout / Route_error connect),
not real sockets or timers.

First real run: 25/26 passed; one failure clustered and
fixed in production (R35), no assertion weakened.
True-difference roots (fail-open first: credential scope):

- R33 backend request execution missing: production had
  fragments (multipart body, delete verdict, bootstrap
  decision) but no client entries, so transcribe, statsig
  bootstrap, thread-delete acknowledgment, accounts/config
  bootstrap GETs, fedramp bearer validation and identity
  error recovery were unwired. Added
  codex_backend_request_runtime.ml: only 204 acknowledges a
  delete, data-shaped JWT claims bail while opaque tokens
  pass and a refreshed token drops fedramp routing,
  bootstrap retries only connect/timeout/request route
  errors or the elapsed budget through the system-proxy
  route resolved per destination with headers preserved,
  any HTTP status returns without proxy retry, policy
  denial is typed and never retries, and a terminal
  identity error code makes a 401 non-recoverable.
- R34 runtime-auth client binding missing: no production
  entry signed per request or bound a credential source.
  The same module now registers per resource selection
  (cached), mints a fresh proof per request in both modes,
  strips authorization/assertion across redirect origins
  (without-redirect clients surface the 307), rejects
  unsupported OpenAI destinations before registration, keeps
  a custom backend on its own credential without
  registering, refuses credential replacement and session
  or workspace switches on a bound client, captures the
  selected account transport policy (revoked vs destination
  denial), and chatgpt helpers sign with the captured
  snapshot while connector metadata stays bearer-only.
- R35 selector header lookup was first-wins: a duplicated
  organization header with an invalid later value would
  have validated against the earlier valid value and
  registered the wrong resource. Header lookup now follows
  HeaderMap insert semantics (last wins), so invalid
  selectors fail before registration.

Negative probes permanent in the same checks: credentials
never cross a redirect origin, another origin turn-cost
query and a switched workspace fail closed, stale
authorization/assertion never survive signing, invalid
selectors never fall back to the default resource, policy
denial touches neither origin nor proxy, non-204 never
acknowledges a delete, and unsupported connector
destinations reject before any request. Wiring: every probe
drives production entries (make_client, with_bearer_token,
transcribe_audio, statsig_bootstrap,
record_local_thread_delete_requests, get_accounts_check,
get_config_bundle, exec_bootstrap_get,
from_auth_with_{selected_,}runtime{,_without_redirects},
query_api_key_turn_costs_at, get_rate_limits,
chatgpt_helper_{client,request}, connector_runtime_gate,
merge_connectors_with_accessible, connectors_for_plugin_apps,
batch_app_to_metadata), not local models. Synthetic values
only.

Selftest: dune build -j 2 green; full provider selftest
750 ok checks, all self-checks passed, including the new
unit surface round ten registry check; no previously
passing check flipped.

## Round eleven expansion (2026-12-26, provider unit surface)

Denominator unchanged 1,254. Registered 573 -> 597 (+24 new
cases pinned in codex_provider_responses_proxy_unit_surface.ml,
registry_count 24). Remaining unregistered: 657, same
exclusion classes as round ten, including the 1 blocked case
below. No cross-track sums.

Cluster: responses-api-proxy remainder — auth_tests.rs (14 of
15), github_oidc_tests.rs (8) and dump.rs tests (2);
read_api_key (8) was registered in round two. This closes the
responses-api-proxy crate except the blocked case. Lion
four-class split: pure semantic 6 (debug redaction, CLI
relations, unsafe OIDC settings, stdin credential bounds and
read-error wording, dump shaping), mock IO 18 (injected
transport queue driving the production federated exchange,
forward, subject-token and dump entries, the tiny_http role
upstream; real threads for concurrent exchange, concurrent
renewal failure and the in-flight-401 case), blocked 1
(shared_oidc_transport_honors_custom_ca_in_cli_blocking_
context: subprocess CA-environment transport surface, not
decidable at this seam; fail-closed token errors pin here),
implementation detail 1 arm (header sensitive-bit has no occx
header representation).

First real run: all 24 probes passed, baseline 750 ok checks
unchanged, no assertion weakened. True-difference roots found
and fixed in production before the run (fail-open first:
credential scope):

- R36 federated exchange was not serialized: auth_header had
  no lock, so concurrent callers could each run an exchange
  and each retry a failing renewal instead of sharing the
  cached credential or the backoff. federated_state now
  carries the Auth mutex (federated_state_create); the whole
  cache-check/exchange/backoff sequence runs under it, while
  invalidation stays a per-issuance flag so a 401 forwards
  before an in-flight renewal finishes.
- R37 debug/clock/stdin seams missing: Auth had no redacted
  debug rendering, renewal backoff could not be pinned
  against an injected clock (upstream header(clock)), and the
  GitHub stdin credential reader was stdin-only. Added
  auth_debug (both formats redact), auth_header_at with the
  backoff measured from exchange completion on the injected
  clock, and read_github_request_auth_with; production
  entries delegate unchanged.

Negative probes permanent in the same checks: credentials
never render in debug, errors or dumps, a federated
credential never follows a redirect (302 on exchange or
subject fetch) or replays after 401, 403 keeps the token,
expired/oversized/unsupported exchanges are never cached or
echoed, invalid subjects reject before any exchange, a late
rejection never invalidates a newer credential, concurrent
renewal failure produces one 503 and shared backoff
(1/2/4/8/16/30 cap, reset after success), and unsafe OIDC
URLs reject without echoing input. Wiring: every probe drives
production entries (auth_header{,_at}, forward_request,
github_subject_token, github_oidc_request_url_with_audience,
read_github_request_auth_with, parse_args, run_main,
dump_request/dump_response via forward), not local models.
Synthetic values only.

Selftest: dune build -j 2 green; full provider selftest
751 ok checks, all self-checks passed, including the new
unit surface round eleven registry check; no previously
passing check flipped.

## Round twelve expansion (2026-12-27, provider unit surface)

Denominator unchanged 1,254. Registered 597 -> 610 (+13 new
cases pinned in codex_provider_models_endpoint_unit_surface.ml,
registry_count 13, plus 2 extra permanent negative probes not
counted in the registry). Remaining unregistered: 644, same
exclusion classes as round eleven. No cross-track sums.

Cluster: models catalog main path — models_endpoint_tests.rs
remainder (10 of 13; tool-search fallback and command-auth
reporting were registered in round eight),
models_endpoint_timeout_tests.rs (1) and
models_originator_tests.rs (2). Lion four-class split: pure
semantic 2 (cold-resume dispatch-target matching, including
builder-appended query values), mock IO 11 (injected
transport/builder queue driving the production endpoint,
manager, originator and disk-cache entries, the wiremock
role upstream; rotating external auth for the command-auth
refresh sequence), blocked 0, implementation detail 1 arm
(the redirect error's Debug rendering has no occx
counterpart; its Display redaction pins here). Harness
adaptations, assertions unchanged: the request-time
HttpClientFactory is its policy identity string, the catalog
deadline runs on a shortened injected timeout against a
delayed mock transport, and originator catalogs load
sequentially instead of joined.

First real run: all 13 probes and both extra negative probes
passed, baseline 751 ok checks unchanged, no assertion
weakened. True-difference roots found and fixed in
production before the run (fail-open first: credential scope
and stale catalog):

- R38 endpoint-to-manager wiring missing: the models
  endpoint had no ModelsEndpointClient impl and no manager
  constructors, so catalog fetch, identity, originator
  partitioning and discovery policy were never wired
  together at a production seam; the manager client also
  snapshotted auth_requires_resolution and
  supports_tool_search_fallback as bools and derived
  uses_api_key_auth from the trait default only, so the
  endpoint override (gateway/requires-openai-auth arm) and
  rotating-credential resolution were unobservable. Added
  models_endpoint_client and models_manager_new{,_without_
  cache} in the endpoint module delegating every trait arm
  to the endpoint entries, made the dynamic arms functions
  in the manager client record, and carried
  uses_api_key_auth as a client field defaulting to the
  trait formula.
- R39 catalog error detail dropped: the endpoint error was
  a bare message string, so the HTTP status and the
  credentials-rejected detail (RefreshTokenFailed /
  GatewayLoginRequired) the manager needs to invalidate a
  provider catalog on 401/403 or rejected credentials could
  never reach it; a denied catalog would keep serving the
  stale snapshot. Api_mapped now carries status and
  credentials_rejected, and the adapter maps them into the
  manager fetch_error (extra negative probe: a 401 explicit
  catalog invalidates the snapshot and the error body never
  echoes).
- R40 redirect policy not handed to the transport builder:
  builder_build received no policy, an injected builder
  kept whatever policy it was constructed with, and the
  route-aware Reject arm only dropped request logging, so a
  3xx success response would be decoded instead of
  rejected. The endpoint now stamps its computed policy,
  builder_build receives it, and the route-aware Reject
  transport converts 3xx to an HTTP error without logging,
  so provider credentials never reach a redirect target.

Negative probes permanent in the same checks: a provider
catalog redirect rejects without forwarding credentials or
echoing catalog/query/bearer secrets, ambiguous or blank
slugs reject with the upstream wording, managed residency
overrides the provider header without mutating provider
info, api-key discovery routing never fetches for
unsupported routes and fedramp routing follows the selected
provider credential, command-auth rotation invalidates the
snapshot until refetched for the current credentials,
explicit catalogs reuse auth headers and query parameters
across a cache hit and detect external-auth rotation,
discovery opt-out hides fetched catalogs for every
originator scope, originator catalogs stay isolated on disk
across restarts with unknown originators rejected, a
missing env_key fails closed without using the literal
experimental bearer token (extra probe), and the catalog
deadline returns RequestTimeout. Wiring: every probe drives
production entries (catalog_dispatch_target,
models_catalog_request_url, list_models, raw_model_catalog,
needs_initialization, refresh_after_auth_change,
get_remote_models, try_get_remote_models, get_model_info,
for_originator, refresh_if_new_etag,
set_api_key_model_discovery_enabled, provider_api_provider),
not local models. Synthetic values only.

Registered residuals, not fake-fixed: the configured
provider's models_manager_with_settings still returns a
kind descriptor instead of a real manager (the endpoint
manager constructors above are the wired path), the gateway
OAuth identity field is a placeholder string rather than
the serialized config, and Info.api_key reads the process
environment directly instead of the endpoint getenv seam.

Selftest: dune build -j 2 green; full provider selftest
752 ok checks, all self-checks passed, including the new
unit surface round twelve registry check; no previously
passing check flipped.

## Round thirteen expansion (2026-12-27, provider unit surface)

Denominator unchanged 1,254. Registered 610 -> 633 (+23 new
cases pinned in codex_provider_workload_identity_unit_surface.ml,
registry_count 23, plus 2 extra permanent negative probes not
counted in the registry). Remaining unregistered: 621, same
exclusion classes as round twelve. No cross-track sums.

Cluster: workload-identity crate whole surface —
workload_identity_tests.rs (12), spiffe_tests.rs (5),
exchange/grant_tests.rs (4) and the inline cases in
exchange.rs and exchange/grant.rs (2). Lion four-class split:
pure semantic 5 (TLS classification, permission wording,
configuration validation, named-field token objects, grant
window), mock IO 18 (injected send driving the production
exchange and grant entries, a local unix-socket SPIFFE
Workload API speaking HTTP/2 gRPC framing with recorded
metadata and protobuf fields, assertion files, network-policy
controllers, real threads for the single-flight cases),
blocked 0, implementation detail 2 arms (token/grant Debug
and grant Serialize renderings pin through the production
debug/serialization entries; the stalled-connection bound
runs on a shortened injected timeout, the paused-clock role
upstream, with the production 10s bound pinned).

First real run: all 23 probes and both extra negative probes
passed, baseline 752 ok checks unchanged, no assertion
weakened. True-difference roots found and fixed in
production before the run (fail-open first: identity
ambiguity and credential exchange duplication):

- R41 single-flight missing: exchange resolve/refresh had no
  lock and no observed-attempt sharing, so concurrent
  callers each exchanged (duplicate credential issuance,
  assertion rotation races) and a waiter re-exchanged after
  another caller's failure instead of sharing its outcome.
  The exchange now holds a mutex across the exchange and
  shares the completed attempt's token or recorded error,
  for both resolve and refresh; invalidate locks too.
- R42 TLS classification lost at the send seam: the send
  error was an opaque string flattened to
  ExchangeUnavailable, so a TLS/CA failure never produced
  the certificate guidance. The seam now carries the route
  failure class and classify_exchange_request_error maps
  TlsError to ExchangeTlsFailure, wired through post_form.
- R43 pending SPIFFE fetch not cancellable: a broker or WIF
  permit revocation during assertion acquisition only took
  effect after the fetch timed out (10s) and then surfaced
  as SpiffeUnavailable instead of Policy Revoked. The fetch
  now polls revocation and its deadline while reading, and
  both permits are threaded into acquisition, so revocation
  abandons the pending fetch before any token request.
- R44 empty JwtSvid message dropped: jwt_response_decode
  filtered out SVID messages without the svid field, so a
  second empty identity vanished and an ambiguous response
  could be accepted as a sole identity. Empty messages now
  decode to the empty string and count toward ambiguity
  (extra negative probe).

Negative probes permanent in the same checks: unknown or
null products and incomplete/blank API identity reject,
oversized assertions reject before any send, managed policy
denies before the assertion file is read or anything is
sent, revocation discards an active token response and
cancels a pending SPIFFE fetch before the WIF hop, empty /
wrong-audience / wrong-subject SVIDs refuse, multiple SVIDs
are ambiguous, agent error detail never echoes and only
Unavailable is transient, invalid first grants (23 mutation
rows) never contact the broker or the advertised untrusted
endpoint, redirects and 503s are never retried or followed
on either grant hop, wrong or overlong broker claims
reject, and no assertion or token appears in any error or
debug rendering. Wiring: every probe drives production
entries (classify_exchange_request_error, workload_config_
create, workload_exchange_create, exchange_resolve,
exchange_refresh, fetch_spiffe_assertion, workload_grant,
decode_object, valid_window), not local models. Synthetic
values only.

Selftest: dune build -j 2 green; full provider selftest
753 ok checks, all self-checks passed, including the new
unit surface round thirteen registry check; no previously
passing check flipped.

## Round fourteen expansion (2026-12-27, provider unit surface)

Denominator unchanged 1,254. Registered 633 -> 652 (+19 new
cases pinned in codex_provider_agent_secrets_unit_surface.ml,
registry_count 19, plus 3 extra permanent negative probes not
counted in the registry). Remaining unregistered: 602, same
exclusion classes as round thirteen. No cross-track sums.

Cluster: the remaining agent-identity cases (13 of 16;
registration URL and retryable-status arms were pinned in the
first scan) and the remaining secrets cases (6 of 12;
redaction, environment id, manager round-trip, schema
version and keyring-unavailable arms were pinned earlier),
closing both crates. Lion four-class split: pure semantic 10
(task request shape, assertion envelope, JWT claims,
environment mapping, JWKS URLs), mock IO 9 (injected send
for task registration, temp homes with a mock keyring for
the secrets cache/file arms, real threads for concurrent
cold reads), blocked 0, implementation detail 3 arms (cache
snapshot physical identity is the upstream Arc::ptr_eq
assertion; the RS256 signatures are precomputed over fixed
synthetic payloads so no private key material lives in the
tree; namespace loops run on representative shared/gateway
arms and two setups seed age ciphertext at a reduced scrypt
work factor, which the age format carries in-band, because
the pure-OCaml scrypt at the production factor costs
seconds per file while every assertion still drives the
production decrypt/cache/commit entries).

True-difference roots found and fixed in production
(fail-open first: identity verification and stale-plaintext
serving):

- R45 missing email rejected: claims_of_json required the
  email field, but serde treats a missing Option field as
  None. Missing email now decodes to None; the r80 pin that
  encoded the wrong behavior was corrected.
- R46 plan alias not normalized: claims kept the raw hc
  spelling instead of the AuthPlanType canonical enterprise
  (education likewise to edu); exact known spellings and
  unknown values pass through.
- R47 atomic-commit failure stage: a failed rename in
  write_file_atomically reported file_write instead of the
  upstream file_replace stage and wording; create/write
  (file_write) and sync (file_sync) stages were also split
  out verbatim, in production and the proxy-secrets
  semantics model.
- R48 wrong-passphrase reason: scrypt unwrap failure
  surfaced as key_decryption_failed, but the age crate's
  scrypt identity reports DecryptionFailed; the decrypt
  entry now maps it, and the r67 decrypt-level pins were
  corrected (the internal unwrap pin is unchanged).
- Perf: the salsa20/8 core ran on boxed Int32 arithmetic
  (about 14s per production-factor scrypt); native-int
  masked arithmetic plus int64 block xors cut it to about
  5.5s, cross-verified by old/new ciphertexts decrypting
  under both implementations.

Negative probes permanent in the same checks: untrusted
kid, missing issuer/audience, custom environment URLs
(lookalike host, non-443 port, userinfo, custom path,
plain http), removed file and removed/rotated/erroring
keyring keys never serve cached plaintext, invalid
ciphertext rejects, a failed atomic commit retains the
committed snapshot, and (extra) tampered RS256 signature,
validly signed wrong-issuer and expired tokens reject.
Wiring: every probe drives production entries
(register_agent_task, authorization_header_for_agent_task,
decode_agent_identity_jwt, environment_of_chatgpt_base_url,
agent_task_registration_url, agent_identity_jwks_url, and
the secrets backend set/get/list/delete/read_snapshot/
snapshot_get/save_file over a mock keyring), not local
models. Synthetic values only.

Selftest: dune build -j 2 green; full provider selftest
754 ok checks, all self-checks passed, including the new
unit surface round fourteen registry check; the only
previously passing checks that flipped were the r67/r80
pins encoding R45/R48, corrected to upstream semantics.

## Round fifteen expansion (2026-12-27, provider unit surface)

Denominator unchanged 1,254. Registered 652 -> 698 (+46 new
cases pinned: 30 in codex_provider_storage_unit_surface.ml,
registry_count 30, and 16 in
codex_provider_websocket_unit_surface.ml, registry_count 16,
plus 2 extra permanent negative probes not counted in the
registry). Remaining unregistered: 556, same exclusion
classes as round fourteen. No cross-track sums.

Cluster: the login credential-storage remainder
(storage_policy_tests 9 of 10, storage_tests keyring/secrets
remainder 7, storage_error_tests 3, storage_commit_tests 5,
saved_sessions_tests 6) and the websocket-client crate (16 of
18). Lion four-class split: pure semantic 8, mock IO 38
(mock keyring with one-shot typed errors, temp homes, forked
lock holders, loopback echo websocket server, CONNECT proxy
tunnel, openssl s_server TLS termination with synthetic
certificates), blocked 3 (the storage metrics OTel subprocess
aggregation case and the two websocket subprocess wrapper
cases; their in-process scenario arms are pinned, exact
metric aggregation and subprocess env isolation are not
claimed, and they stay in the remaining count),
implementation detail 3 arms (serde JSON line/column exact
spelling, secrets io-kind collapse to Other, TLS-socket
nodelay inside the openssl helper; credential redaction,
cause display, plain routed TCP nodelay and the connector
nodelay flag are pinned).

True-difference roots found and fixed in production
(fail-open first: credential storage and routing):

- R49 keyring platform-failure kind/cause loss: platform
  secure-storage failures collapsed to a generic error,
  losing the typed io kind and cause. A Platform_failure
  variant now carries both; display is the upstream
  platform secure storage failure wording with the cause.
- R50 secrets cause-chain loss: passphrase load errors
  discarded the underlying keyring cause; the cause is now
  appended, matching the anyhow context-chain rendering, so
  secure-storage errors display the cause without ever
  showing a credential value.
- R51 missing OPENAI_API_KEY rejected: the auth document
  decoder required the field, but serde treats a missing
  Option field as None; saved-session documents carrying
  only tokens now decode.
- R52 websocket connector/dialer missing: the connector
  layer did not exist in production. Added loopback-direct
  resolution filtering with the upstream refusal wording,
  proxy endpoint parsing (https default port 443, explicit
  port preserved, invalid input redacted, socks refused),
  happy-eyeballs TCP connect with family interleaving,
  routed TCP nodelay, TLS modes (explicit Codex TLS,
  rustls CA file, tungstenite default ignoring custom-CA
  env) with native trust selection threaded through the
  openssl channel, routing-affinity cookie capture/replay
  scoped to the same secure ChatGPT origin and endpoint
  path with unrelated cookies preserved, factory cookie
  injection only without an explicit Cookie header, cookie
  storage on HTTP-error handshakes, and network-policy
  revocation enforced in both directions with reader wake.
  TransportDefault now resolves the proxy environment with
  NO_PROXY bypass like the tungstenite default dialer.
- R53 last_refresh fractional truncation: the RFC 3339
  serializer dropped fractional seconds, so a refreshed
  credential document did not round-trip equal. It now
  emits chrono AutoSi fractional groups; the encoding
  strictness pin that encoded the truncation was corrected.

Negative probes permanent in the same checks: Auto load
falls back only on empty/erroring keyring while
load_account_grant fails closed, compare-and-save never
promotes a fallback over an unread keyring, a recovered
keyring newer generation is never overwritten by a fallback
refresh, an absent fallback never selects a plaintext
destination, stale and logout commits reject, reauth aborts
on keyring read failure, malformed credentials recover only
on explicit sign-in, non-loopback websocket destinations
reject, loopback-direct bypasses proxy env (extra), and the
routing-affinity pin never crosses endpoint or scheme
(extra). Wiring: every probe drives production entries
(committed storage load/save/delete/compare-and-save/
edit-sessions/sessions, persist_tokens, the secrets backend
over a mock keyring, and the websocket connector connect
paths over real loopback sockets), not local models.
Synthetic values only.

Selftest: dune build -j 2 green; full provider selftest
756 ok checks, all self-checks passed, including the two
new unit surface round fifteen registry checks; the only
previously passing check that flipped was the encoding
strictness pin encoding R53, corrected to upstream
semantics.

## Round sixteen expansion (2026-12-27, provider unit surface)

Denominator unchanged 1,254. Registered 698 -> 750 (+52 new
cases pinned: 34 in
codex_provider_oauth_session_unit_surface.ml, registry_count
34, and 18 in codex_provider_oauth_device_unit_surface.ml,
registry_count 18, plus 2 extra permanent negative probes
not counted in the registry). Remaining unregistered: 504,
same exclusion classes as round fifteen. No cross-track
sums.

Cluster: the login gateway OAuth session surface
(oauth_session_tests 21, oauth_session_login_tests 13,
oauth_session_device_tests 8, oauth_session_storage_tests 3,
oauth_session_request_tests 2, oauth/client_tests 4,
oauth/authorization_tests 1). Lion four-class split: pure
semantic 5 (loopback endpoint validation, reserved
authorization parameters, config/manager Debug redaction,
callback state-before-code, insecure/credentialed endpoint
rejection), mock IO 47 (mock token/device send seam with
recorded grant parameters, mock keyring with one-shot gates
and failures, temp homes, real loopback callback listener,
concurrent refresh/login/cancel threads, age-encrypted
gateway file), blocked 0, implementation detail 4 arms
(mid-body policy revocation and body-read failure pinned at
the production decode/rejection seams because the transport
send seam has no streaming body channel; readiness keyring
read on the probe thread instead of a spawn_blocking pool;
most arms use the plaintext File credential store where
upstream defaults to the encrypted Keyring store, while arms
pinning encrypted storage, keyring failure or store identity
use Keyring).

True-difference roots found and fixed in production
(fail-open first: credential locking, device grant,
cancellation):

- R54 credential/login locks did not exclude within the
  process: Unix.lockf fcntl locks never conflict in one
  process, so a duplicate sign-in, a second configuration's
  refresh, and blocked-refresh readiness were all fail-open
  in-process. Locks are now a per-path in-process mutex plus
  lockf for other occx processes, with clone refcounting
  where only the final release unlocks. Residual: an
  external flock(2) holder (upstream codex) is not excluded,
  because the fcntl and flock domains do not interact; a
  flock(1) helper deadlocks under the runtime's own threads
  and was rejected on evidence.
- R55 device authorization was not wired: the manager's
  device hook defaulted to Unsupported, so device sign-in
  never performed the RFC 8628 grant. The manager now runs
  the device challenge and token poll itself: exact-endpoint
  network-policy permits for both endpoints, user-code
  control-character and verification-URL validation before
  the prompt is shown, authorization_pending/slow_down
  pacing, access_denied/expired_token wording,
  unsupported_grant_type/unauthorized_client browser
  fallback only on opt-in, the body-clearing rule that a
  non-200/400/401/403 response without a supported error
  code never falls back, deadline and cancellation in the
  poll loop, and issuer error bodies never reaching the
  returned error.
- R56 cancellation was not wired: login checked the cancel
  flag only at entry, the callback wait ignored it, queueing
  on the cache mutex was uninterruptible, and a blocking
  keyring read/save retained the login locks. The callback
  wait now polls cancellation and the listener socket is
  shut down on close so the port is released; queueing
  cancels without publishing Started; the login body runs on
  a worker thread and an abandoned worker checks the flag
  before consuming a code, presenting a prompt or
  persisting, while a pending rotation already recorded
  stays for the next request to reconcile.
- R57 login-control registry evicted a live control: the
  retention filter kept only controls with more than one
  reference, so a second manager for the same home and
  factory got a different control and session, and logout
  was not observed by it. Retention is now any live
  reference.
- R58 manager construction and Debug shape: construction
  rejected credentialed/insecure token URLs that upstream
  only rejects at resolve/login, and manager Debug exposed
  the client id in a non-upstream shape. Construction now
  fails only on an unparseable URL, validate_config owns
  endpoint policy, and config/manager Debug render the
  upstream non-exhaustive redacted forms.

Negative probes permanent in the same checks: logout never
revives a rejected credential (extra), a denied device poll
never shows the device secret (extra), reserved parameters
reject before login starts, mismatched callback state is
ignored even for provider errors, query credentials and
refresh tokens never appear in endpoint errors, token grants
do not follow redirects to another origin, and insecure
verification links and terminal controls in the user code
reject before the prompt. Wiring: every probe drives
production entries (manager resolve/refresh/login/logout/
status/device, the credential store locks, the callback
listener over real loopback HTTP, and the oauth client
exchange/rejection seams), not local models. Synthetic
values only.

Selftest: dune build -j 2 green; full provider selftest
758 ok checks, all self-checks passed, including the
two new unit surface round sixteen registry checks.

## Round seventeen expansion (2026-12-27, provider unit surface)

Denominator unchanged 1,254. Registered 750 -> 798 (+48 new
cases pinned: 24 in
codex_provider_http_transport_unit_surface.ml, registry_count
24, and 24 in codex_provider_http_policy_unit_surface.ml,
registry_count 24, plus 2 extra permanent negative probes
not counted in the registry). Remaining unregistered: 456,
same exclusion classes as round sixteen. No cross-track
sums.

Cluster: the http-client transport/policy surface
(transport_limit_tests 11, transport_tests 4, request.rs
tests 5, request_builder_tests 2, client_builder_tests 2,
network_policy_tests 6, route_aware_policy_tests 4,
custom_ca.rs tests 5, native_roots_tests 2,
tls_backend_fallback_tests 7). Lion four-class split: pure
semantic 23 (request body preparation/debug/trace, draft
header replay, policy publication/binding/host matching, CA
env selection, TLS fallback classification and cache
scoping), mock IO 25 (loopback HTTP fixtures driving the
production transport, pool and native engine, temp CA
files, concurrent root loader threads, zstd CLI as
reference decoder), blocked 0, implementation detail 4 arms
(HeaderMap Debug exact spelling inside PreparedRequestBody
Debug; tracing target/level filtering around request logs,
with log content and suppression pinned; schannel raw OS
error code enters as its Display text; rustls client
identity is the shared route-client count, not a reqwest
Client handle).

True-difference roots found and fixed in production
(fail-open first: policy revocation, secret echo, body
limits):

- R59 network policy was not enforced at the pool/transport
  boundary: no controller/permit/account-binding surface
  existed, so an unavailable or revoked policy could not
  stop a connect, a redirect hop, or redirect route
  selection, and credential binding could not intersect
  endpoint restrictions. The policy controller, permits,
  publication/revocation, account binding and change
  tracking now live in codex_http_client, and the route-aware
  pool acquires a permit for the exact URL of every hop
  before route resolution, cancels route selection on
  revocation, and rechecks before sending.
- R60 transport response-body limits, stream deadline and
  revocation semantics were missing: oversized declared or
  chunked bodies, interrupted bounded/unbounded error and
  success bodies, and stalled streams did not preserve the
  upstream typed errors, HTTP status/headers, text decoding
  or secret-free diagnostics. The production transport in
  codex_http_engine now enforces the per-request limit
  (declared length rejected at the response head, chunked
  bytes counted across chunks, oversized chunk never
  delivered), the setup deadline through error bodies
  without expiring an open successful stream, and policy
  revocation polling in the native reader; connection
  failures never carry the request URL.
- R61 encoded/private/omitted JSON body surface was
  missing: private bodies could not be prepared for reuse,
  omitted bodies were not redacted from trace/Debug, and
  prepare_body_for_send did not reject private JSON or
  pre-set content-encoding with the upstream wording.
  EncodedJsonBody, into_prepared reuse, trace redaction and
  Debug redaction are now wired through request preparation.
- R62 request draft/builder semantics were missing:
  header append-vs-replace precedence, Authorization
  sensitivity marking, URL-auth Basic derivation only when
  Authorization is absent, and the same-origin redirect
  protection gate now match upstream.
- R63 custom CA selection was incomplete: env precedence,
  empty-value fallback, rustls config construction, invalid
  bundle errors, and builder fallback preserving default
  headers/logging are now production behavior.
- R64 native roots loading had no concurrency semantics:
  concurrent loads now share one in-flight generation,
  completed loads are never reused, and a panicking load
  does not poison later loads.
- R65 zstd sequence emission produced frames the reference
  decoder rejects for some inputs (found by the private-JSON
  probe; also a words pattern): blocks whose symbol kinds
  chose the predefined FSE distributions were corrupt, while
  RLE and FSE-described blocks decode. The encoder now
  always describes its FSE tables when it can, a valid
  format choice with a small size cost bounded by the
  per-block raw fallback; verified against the zstd CLI on
  empty/small/private-JSON/words/repeated/large-JSON/random/
  mixed/>128KiB inputs. The predefined distribution tables
  themselves remain registered as a residual: their exact
  divergence from libzstd was not isolated this round, and
  no probe was weakened to accept the corrupt frames.

Negative probes permanent in the same checks: oversized
errors never echo the URL secret (extra), restricted policy
rejects credentialed lookalike hosts (extra), unavailable
policy never connects, credential binding cannot widen or
revive a previous account, revocation stops a stalled
bounded stream, private/omitted bodies stay out of trace
and Debug, and certificate errors never enable TLS
fallback. Wiring: every probe drives production entries
(transport execute/stream, route-aware pool, native loopback
engine, policy controller, request builder, CA config,
roots loader, TLS fallback cache), not local models.
Synthetic values only.

Selftest: dune build -j 2 green; full provider selftest
760 ok checks, all self-checks passed, including the
two new unit surface round seventeen registry checks.

## Round eighteen expansion (2026-12-27, provider unit surface)

Denominator unchanged 1,254. Registered 798 -> 832 (+34 new
cases pinned in codex_provider_bedrock_gcp_unit_surface.ml,
registry_count 34, plus 2 extra permanent negative probes
not counted in the registry). Remaining unregistered: 422,
same exclusion classes as round seventeen. No cross-track
sums.

Cluster: the model-provider Bedrock/GCP auth and catalog
surface (amazon_bedrock/auth.rs tests 6, catalog.rs tests 7,
mod.rs tests 9, runtime_catalog_tests 2, gcp_tests
remainder 4, provider_tests account-state 6). Lion
four-class split: pure semantic 30 (auth-source precedence,
bearer region resolution, Mantle header stripping, static
and runtime catalog shaping, provider capabilities and
preferred models, account state), mock IO 4 (command-auth
managers, GCP credential-file scoped token caches over temp
files), blocked 0, implementation detail 2 arms
(auth-manager identity is the shared manager value;
unauthorized-recovery refresh is the refresher refresh).

True-difference roots found and fixed in production
(fail-open first: credential routing and exposure):

- R66 Bedrock auth-source precedence was missing: only the
  bearer env var was consulted, so a configured profile,
  credential export or command auth could be shadowed by
  ambient env or managed credentials, and static env access
  keys were not distinguished from the SDK chain. The full
  upstream ladder (command, credential export, configured
  profile, managed bearer, managed access keys, env bearer,
  env access keys, SDK) now lives in codex_bedrock, with
  bearer-token region resolution (configured, AWS_REGION,
  AWS_DEFAULT_REGION, fatal wording) and Mantle snake_case
  header stripping before SigV4 signing.
- R67 the Bedrock provider object did not exist: auth
  manager exposure, auth selection, account state,
  capabilities, preferred background models, runtime base
  URL and api-auth headers are now production behavior, so
  OpenAI ambient auth is never exposed to Bedrock and a
  configured profile hides managed credentials while
  enabling AWS auth recovery.
- R68 the static Bedrock catalogs did not exist: Mantle,
  GovCloud and Runtime catalogs are built from the bundled
  models with upstream slug/display/priority order, context
  windows, visibility, tier normalization (ultrafast only
  on the listed slugs, no priority/default tiers) and
  configured-catalog normalization (persistent effort and
  audio removal, text-only web search).
- R69 GCP command auth was not scoped: each GCP provider
  now owns a command-auth manager whose
  GOOGLE_APPLICATION_CREDENTIALS is scoped to its
  credential_file, with per-provider token caches and
  refresh; construction never runs the command
  (external_bearer_only lazy manager in codex_auth_modes).
- R70 typed provider account state was missing: configured
  providers now report ApiKey/Chatgpt(email, plan)/
  AmazonBedrock/Gcp account kinds, Bedrock credentials on a
  configured provider error instead of silently accounting,
  and the requires_openai_auth gate hides ambient auth.

Negative probes permanent in the same checks: command auth
never yields to profile/export/env (extra), env bearer
never shadows managed access keys (extra), OpenAI ambient
auth is not exposed to Bedrock, and snake_case headers
never reach SigV4 signing. Wiring: every probe drives
production entries (bedrock auth source/region/provider/
catalogs, GCP provider catalog and command-auth cache,
configured account state), not local models. Synthetic
values only.

Selftest: dune build -j 2 green; full provider selftest
761 ok checks, all self-checks passed, including the new
unit surface round eighteen registry check.

## Round nineteen expansion (2026-12-27, provider unit surface)

Denominator unchanged 1,254. Registered 832 -> 879 (+47 new
cases pinned in codex_provider_api_endpoint_unit_surface.ml,
registry_count 47, plus 2 extra permanent negative probes
not counted in the registry). Remaining unregistered: 375,
same exclusion classes as round eighteen, including the 1
blocked case below. No cross-track sums.

Cluster: the codex-api endpoint surface
(endpoint/responses_websocket.rs tests 13 of 14,
endpoint/realtime_call.rs tests 15, engine_timing_tests.rs
8, endpoint/models.rs tests 6, endpoint/images.rs tests 5).
Lion four-class split: pure semantic 29 (wrapped-error
mapping and cyber binding, direct request serialization,
safety buffering, engine timing parse/correlation, catalog
URL shaping, local-voice answer and location decoding, image
metadata gates), mock IO 18 (capturing transport driving the
production endpoint-session clients for realtime call,
models and images, auth-retry body-limit sequence), blocked
1 (websocket_config_enables_permessage_deflate: the native
websocket client does not offer the permessage-deflate
extension, a backend capability gap registered here and left
in the remaining count, not fake-green), implementation
detail 3 arms (tracing log capture pinned at the
without-request-logging seam, local-voice deadline pinned at
the timeout seam with one POST and no replay, image metadata
past the raised 4096 recursion limit still fails where
upstream RawValue would accept).

True-difference roots found and fixed in production
(fail-open first: cyber fallback binding, credential-adjacent
request shaping):

- R71 wrapped websocket errors dropped headers, Retry-After
  and cyber binding: map_wrapped_websocket_error_event
  collapsed the frame to a generic Api error, so rate-limit
  headers and retry advice never reached the bridge ladder
  and a cyber-policy refusal on the websocket path never
  bound its response id or cleared a stale fallback on a
  reused socket. A Transport_http variant now carries
  status/headers/body/retry-after through map_api_error into
  the transport ladder, bind_websocket_error converts a 400
  cyber frame and clears fallback/program/usage when reused
  and unbound, and the stream loop binds every wrapped
  error. merge_request_headers is canonical in
  codex_responses_websocket (provider, extra replaces,
  default fills vacant).
- R72 request_country missing from Responses requests: the
  trusted-host country (omitted vs explicit-unknown null vs
  known code/T1) was not modelled, so an explicit unknown
  could fall back to server provenance. RequestCountry now
  rides the request record and serializes last on both HTTP
  and websocket shapes; websocket generate moved to its
  upstream field position (after text, before
  client_metadata).
- R73 image metadata depth dropped whole responses: the
  JSON parser recursion limit rejected image responses whose
  metadata nested past 128, where upstream RawValue keeps
  the images and collapses only the metadata. Image body
  decode now parses with a raised limit and the existing
  depth/byte gates collapse the metadata; missing-data
  wording matches upstream, and a typed image-edit entry
  sends untagged references instead of bare strings.

Negative probes permanent in the same checks: a stale or
anonymous cyber fallback on a reused socket never authorizes
recovery (fresh socket keeps it, extra), malformed request
country rejects while the Tor marker normalizes (extra), a
v2 session call is rejected before sending, and the SDP
offer is omitted from log shape without changing the wire
body. Wiring: every probe drives production entries
(map/bind wrapped error, ws_request_to_json, safety
treatment, realtime call client over capturing transport,
engine timing tracker, models/images clients), not local
models. Synthetic values only.

Selftest: dune build -j 2 green; full provider selftest
762 ok checks, all self-checks passed, including the new
unit surface round nineteen registry check; the only
previously passing check that flipped was the r78 strictness
pin encoding the old generic Api shape, corrected to the
Transport_http shape.

## Round twenty expansion (2026-12-27, provider unit surface)

Denominator unchanged 1,254. Registered 879 -> 928 (+49 new
cases pinned in codex_provider_auth_login_unit_surface.ml,
registry_count 49, plus 2 extra permanent negative probes
not counted in the registry). Remaining unregistered: 326,
same exclusion classes as round nineteen. No cross-track
sums.

Cluster: the login auth main path in
login/src/auth/auth_tests.rs (49 of 77: header account id,
login_with_api_key/access_token agent-identity and
personal-access-token arms with staging endpoint overrides,
stored/missing/pro/api-key loads, logout,
unauthorized-recovery names, auth config preservation,
workload-identity preference over an explicit access token,
env access-token loads and workspace rejection, login
restriction enforcement, plan-type mapping, failed logout
keeping the external identity). Lion four-class split: pure
semantic 14 (header account id, endpoint-override
validation, auth config preservation, plan mapping, recovery
names), mock IO 35 (capturing send seam in the wiremock role
for JWKS, task registration and whoami; temp homes; injected
env; an openssl-generated RS256 signing key whose private
half never enters the tree), blocked 0, implementation
detail 2 arms (the saved-account single-login gate pins
through the manager policy surface; the workload-identity
process-session registry conflict is not modelled, while a
selected partial configuration still fails closed before any
other credential source).

True-difference roots found and fixed in production
(fail-open first: agent-identity verification, credential
source selection):

- R74 agent-identity JWT verification was decode-only: the
  default hydration never fetched JWKS or checked the RS256
  signature, so an unsigned or tampered JWT yielded a usable
  record, and task registration never ran on stored, env or
  from-JWT loads. Verification now decodes first, selects
  the JWKS base without letting an override bypass ChatGPT
  environment validation, fetches JWKS and verifies RS256;
  from-record loads validate the private key and register a
  missing/blank task id with retryable-failure retries,
  while login_with_access_token still verifies without
  registering, matching upstream.
- R75 stored ChatGPT tokens without an account_id field were
  rejected: both token decoders required the field where
  serde treats a missing Option field as None, so legacy
  auth.json records could not load. A missing account_id now
  decodes as None; a wrong-typed one still fails.
- R76 header account id and plan mapping leaked raw values:
  a non-UTF-8 chatgpt-account-id header was exposed where
  upstream drops it, and an unrecognized plan spelling was
  carried where the account plan type is the Unknown
  variant. Both now normalize at the production getters.
- R77 shared manager construction ignored workload
  identity: there was no auth_config_from or
  shared_from_config entry, the marker set named the wrong
  variables, and an explicit access token could win over a
  partial workload-identity configuration. Markers are the
  upstream five, resolve_config validation fails closed on
  partial configuration before any other credential source,
  and a complete configuration installs the workload
  external-auth provider (exchange, subject binding,
  session-claim gate for API metadata).
- R78 the saved-account single-login gate had no manager
  surface and authapi derivation ignored the injected env:
  supports_saved_accounts/saved_accounts and the manager
  policy accessor now exist, and config load, restriction
  enforcement and manager construction derive the agent
  authapi base through the same env they load with.

Negative probes permanent in the same checks: a tampered
agent JWT never writes auth.json (extra), a stored agent
record with a bad private key fails before any registration
request (extra), unsigned JWTs and workspace mismatches
reject before persistence, endpoint overrides never bypass
environment validation, rejected access tokens and agent
identities never reach hydration, and a failed logout never
drops the selected external identity. Wiring: every probe
drives production entries (login_with_api_key/access_token,
load_auth and config load, from_agent_identity_jwt,
verified_record_from_jwt, enforce_login_restrictions,
shared_from_config, manager auth/logout/recovery), not local
models. Synthetic values only.

Selftest: dune build -j 2 green; full provider selftest
763 ok checks, all self-checks passed, including the new
unit surface round twenty registry check; the only
previously passing check that flipped was the r70 strictness
pin encoding the missing-account_id rejection, corrected to
upstream serde Option semantics.

## Round twenty-one expansion (2026-12-27, provider unit surface)

Denominator unchanged 1,254. Registered 928 -> 948 (+20 new
cases pinned in codex_provider_external_auth_unit_surface.ml,
registry_count 20, plus 2 extra permanent negative probes not
counted in the registry). Remaining unregistered: 306, same
exclusion classes as round twenty. No cross-track sums.

Cluster: the external-auth remainder of
login/src/auth/auth_tests.rs (20 cases: refresh-failure
snapshot scoping, provider credentials under the primary
network policy, command-backed external bearer caching,
zero-interval, command failure and unauthorized-recovery
retry/external-refresh arms, initial external auth policy
preservation, permanent and transient reload-failure
retention, workspace-policy change rejecting a pending
fallback, disallowed credentials never reused after a
transient failure, failed storage reload preserving cached
identity, replacing external auth clearing permanent
failure, runtime provider error classification, header
installation, header workspace policy on install and
refresh, workload identity immutability). Lion four-class
split: pure semantic 3, mock IO 17 (scripted provider auth
commands, in-memory external providers, temp homes, injected
network-policy controller), blocked 0, implementation
detail 0.

True-difference root found and fixed in production
(fail-open first: network policy revocation):

- R79 the auth manager never revoked application network
  policy on account-owner change: owns_network_policy was a
  dead flag and no policy object rode the manager, so a
  primary login switch left outstanding permits and the
  restricted destination policy valid for the next account,
  and provider credentials had no shared-policy runtime.
  The manager now carries the application network policy,
  the owning manager invalidates it exactly on owner change
  in set_cached_auth, auxiliary/external-bearer managers
  share the primary policy without owning it
  (external_bearer_with_runtime over runtime_config),
  http_client_factory_policy binds the current account,
  auth_owner/auth_owner_for track owner generation, and
  with_initial_external_auth suspends ownership during
  startup hydration so initial credentials do not revoke
  policy composed for them (shared workload-identity
  installation now routes through it). Manager auth-mode
  getters, change-state accessors and the optional/home
  testing constructors were added on the same surface.

Negative probes permanent in the same checks: a disallowed
header workspace never installs and leaves no external auth
(extra), an auxiliary provider manager refresh never
invalidates the primary policy (extra), provider command
stderr never reaches the refresh error, a transient failure
never resurrects disallowed credentials, a failed storage
reload never publishes a logout, and workload identity auth
cannot be replaced, cleared, or logged out. Wiring: every
probe drives production entries (manager_auth, refresh_token,
refresh_token_from_authority, unauthorized_recovery,
set/install/clear external auth, publish_reloaded_auth,
reload/reload_with_cached_auth, manager_logout,
external_bearer_with_runtime), not local models. Synthetic
values only.

Selftest: dune build -j 2 green; full provider selftest
764 ok checks, all self-checks passed, including the new
unit surface round twenty-one registry check; no previously
passing check flipped.

## Round twenty-two expansion (2026-12-27, provider unit surface)

Denominator unchanged 1,254. Registered 948 -> 964 (+16 new
cases pinned in codex_provider_workload_login_unit_surface.ml,
registry_count 16, plus 2 extra permanent negative probes not
counted in the registry). Remaining unregistered: 290, same
exclusion classes as round twenty-one. No cross-track sums.

Cluster: the login workload-identity surface
(login/src/auth/workload_identity_tests.rs, all 16 cases: API
platform assertion rotation through unauthorized recovery,
runtime-family requirement with re-exchange, marker selection
and partial-configuration fail-closed, ambient SPIFFE endpoint
neutrality, explicit complete SPIFFE configuration, active
SPIFFE session conflicts, app-environment enforcement, context
redaction, compatible-adapter exchange sharing, incompatible
process-session rejection, refresh identity/product preservation
with re-exchange, resolved-product login/workspace restrictions,
concurrent-refresh exchange sharing, exchange-error retry
classification). Lion four-class split: pure semantic 6
(markers, ambient endpoint, SPIFFE configuration, app
environment, context redaction, error classification), mock IO
9 (capturing send seam in the wiremock role, temp homes,
injected env, fresh session registries; the concurrent refresh
runs in sequential form over the shared exchange cache),
blocked 1 (the cfg(not(unix)) SPIFFE unsupported-platform arm
cannot run on Linux; registered blocked, not fake-green),
implementation detail 0.

True-difference roots found and fixed in production
(fail-open first: credential-source selection, retry
classification, identity-change eviction):

- R80 there was no workload-identity session registry and
  error classification guessed from message text: a second,
  different process configuration silently coexisted with the
  active one, compatible adapters never shared an exchange,
  and classify_error treated every non-policy error as
  transient (a 400 exchange rejection and even foreign errors
  retried instead of failing permanently; any message
  containing the policy substring classified as policy).
  Sessions now live in a weak-entry registry keyed by the
  upstream fingerprint (assertion source, environment, trimmed
  federation rule, token URL, context; route excluded so a
  route change reuses the session), shared_from_auth_config
  installs through the process registry, and typed workload
  errors ride the io_error stage/reason fields so classification
  is policy first, then transient workload errors, else
  permanent. The session-config Debug shape redacts the
  workload context value.
- R81 an identity- or product-changing refresh token was not
  evicted: subject/account mismatch returned an error without
  invalidating the cached exchange, so the next resolve served
  the same rejected token instead of re-exchanging. Any
  validation failure now invalidates the current token version,
  matching build_validated_auth upstream.
- R82 environment classification rejected a trailing slash on
  the ChatGPT base URL (upstream trims trailing slashes), and a
  SPIFFE endpoint carrying a query string was accepted as a
  socket path. Both now match upstream.

Negative probes permanent in the same checks: a foreign error
whose message mentions policy and unavailability still
classifies permanent (extra), a typed policy denial classifies
policy with its message preserved (extra), partial workload
configuration never falls back, a missing or blank runtime
family never installs and is re-exchanged, identity/product
changes on refresh are permanent, and a rejected product never
installs credentials. Wiring: every probe drives production
entries (workload_resolve_session_config,
workload_adapter_from_registry, manager set_external_auth and
unauthorized recovery, shared_from_auth_config restrictions,
ext_resolve/ext_refresh/ext_classify), not local models.
Synthetic values only.

Selftest: dune build -j 2 green; full provider selftest
765 ok checks, all self-checks passed, including the new
unit surface round twenty-two registry check; no previously
passing check flipped.

## Round twenty-three expansion (2026-12-27, provider unit surface)

Denominator unchanged 1,254. Registered 964 -> 1,004 (+40 new
cases pinned in codex_provider_login_misc_unit_surface.ml,
registry_count 40, plus 2 extra permanent negative probes not
counted in the registry). Remaining unregistered: 250, same
exclusion classes as round twenty-two, including the 2 blocked
cases below. No cross-track sums.

Cluster: the login misc remainder (default_client_tests.rs 13,
success_page_tests.rs 4, device_code_auth_tests.rs 1,
auth_env_telemetry.rs 1, auth/util.rs 2, auth/revoke.rs 2,
personal_access_token_tests.rs 2, server.rs error page 2, the
auth_tests.rs remainder 2, tests/suite/logout.rs 4,
auth/agent_identity.rs 4, the change_state_tests.rs
captured-credentials remainder 1, the storage_policy_tests.rs
metrics remainder 1, the windows storage DACL case 1). Lion
four-class split: pure semantic 19 (originator tables and
header insertion, user-agent sanitization, success URL
composition, device prompt, env telemetry bucketing, error
message parsing, revoke URL derivation, error page escaping
and entitlement copy), mock IO 18 (capturing send seam in the
wiremock role, temp homes, injected env, scripted
refresh/revoke/agent-registration handlers, an
openssl-generated RS256 signing key whose private half never
enters the tree, in-memory keyring stores, injected
network-policy controller), blocked 2 (test_macos is
cfg(target_os = "macos") and the storage DACL case is
windows-only; registered blocked, not fake-green),
implementation detail 5 arms (OS discovery subprocess call
counts pinned at the cache/override seam, raw-auth log capture
pinned at the request-logging pool seam, the revoke deadline
pinned at the send seam, the storage metric tag matrix pinned
at the telemetry-sink distinction seam, Arc identity pinned at
the shared record seam).

True-difference roots found and fixed in production
(fail-open first: residency enforcement, refresh cancellation,
revoke wiring):

- R83 default_headers dropped the managed residency header:
  the residency requirement lived in codex_provider_info while
  codex_auth.default_headers never read it, so default-client
  requests (revoke, responses, transport) went out without
  x-openai-internal-codex-residency even when a US residency
  requirement was set. The process global is now canonical in
  codex_auth, codex_provider_info delegates to it, and
  default_headers carries the header when set (and omits it
  when unset, extra probe).
- R84 a cancelled refresh exchange wedged the refresh lock:
  the refresh and cached-auth mutex wrappers unlocked only on
  the success path, so a send seam raising (the synchronous
  form of a dropped refresh future) left mgr_refresh_mutex
  locked forever and every later refresh deadlocked, even
  though the started exchange correctly stayed unsettled. The
  wrappers now unlock via Fun.protect; the unsettled marking
  itself is unchanged, so a later known failure still cannot
  resolve the cancelled exchange and a completed refresh
  settles its own generation.
- R85 revoke ignored the injected environment: logout revoke
  read the endpoint override and client id only from the
  process environment, so a manager constructed with an
  injected env revoked against the production endpoint with
  the production client id. oauth_client_id, revoke_oauth_token,
  revoke_auth_tokens, revoke_removed_grants and
  logout_with_revoke now take the injected getenv, and manager
  logout passes mgr_getenv through.

Negative probes permanent in the same checks: default headers
omit residency when unset (extra), access-token revoke omits
client_id and api-key auth is not revocable (extra), an invalid
originator never reaches headers, a provider originator is
never replaced by the default, dynamic error-page fields never
reach HTML unescaped, the entitlement description never
renders, a stale refresh commit never overwrites newer tokens,
captured credentials are revoked when the account changes
before client construction, logout still removes auth when
revoke fails, and storage telemetry never carries credential
values. Wiring: every probe drives production entries
(default_headers, add_originator_header, compose_success_url,
hydrate_personal_access_token, render_login_error_page,
refresh_token_from_authority, persist_tokens,
logout_with_revoke, manager_logout_with_revoke,
agent_identity_auth_of_record, from_agent_identity_jwt,
http_client_factory_policy, committed_save), not local models.
Synthetic values only.

Selftest: dune build -j 2 green; full provider selftest
766 ok checks, all self-checks passed, including the new
unit surface round twenty-three registry check; no previously
passing check flipped.

## Round twenty-four expansion (2026-12-27, provider unit surface)

Denominator unchanged 1,254. Registered 1,004 -> 1,040 (+36 new
cases pinned in
codex_provider_login_refresh_workspace_unit_surface.ml,
registry_count 36, plus 2 extra permanent negative probes not
counted in the registry). Remaining unregistered: 214, same
exclusion classes as round twenty-three. No cross-track sums.

Cluster: the login refresh/workspace remainder
(tests/suite/auth_refresh.rs 22,
auth/manager/workspace_switching_tests.rs 11,
tests/suite/login_proxy_fallback.rs 3). Lion four-class
split: pure semantic 5 (refresh-window and fresh-token
decisions, recovery eligibility, one-time-code retry
decisions), mock IO 31 (capturing send seam in the wiremock
role, temp homes, injected env, scripted token and
workspace-exchange handlers, a refresh thread excluded by the
account-grant lease), blocked 0, implementation detail 4 arms
(system-proxy route selection pinned at the send seam, lease
wake pinned by refresh-thread completion, redirect method
rewriting pinned at the transport seam, child-process env
isolation pinned through injected getenv).

True-difference roots found and fixed in production
(fail-open first: credential persistence, one-time-code
replay, stale-grant revival):

- R86 a fresh access token still refreshed on schedule:
  proactive_refresh_reason fell through to the scheduled arm
  whenever the expiry was outside the refresh window, so a
  token with a parseable future expiry and a stale
  last_refresh rotated anyway. A parseable expiry now decides
  alone, matching upstream.
- R87 a non-object refresh response merged as an empty
  rotation: the refresh decode accepted any JSON value and
  treated missing fields as absent, so a bare-string body
  persisted a last_refresh bump and reported success. The
  decode now requires a serde-struct object and rejects
  duplicated known fields.
- R88 refresh ignored the injected client-id override: the
  endpoint override rode the injected environment but the
  client id read the process environment, so a staging
  refresh went out with the production client id. Both now
  ride the injected getenv; recorded provenance still wins.
- R89 the account-grant lease did not exist: inspection,
  lease exclusion of refresh, same-credential revision
  comparison, current-tokens recheck (login generation plus
  stored revision, storage failure is an error), and the
  owner preference key are now production behavior, so a
  rotated, replaced, legacy-dropped, or logged-out grant
  never revives and logout completes under a held lease.
- R90 workspace switching was not wired to the manager: the
  execution本体 carried a disconnected host record, so a
  switch never published through set_cached_auth (owner
  generation, saved-account policy clearing, external-auth
  invalidation of a pending add were unobservable). The
  manager now hands the本体 its live snapshot, shared
  committed storage and policy, effective workspace
  allowlist, external-auth presence, and auth/reload hooks;
  persist_managed_chatgpt_agent_identity_record fails closed
  when the account changed during registration instead of
  attaching the record to the switched workspace.
- R91 the one-time-code system-proxy fallback was a decision
  without wiring: exchange_code_for_tokens_with_send now
  retries through the proxy seam only on a connect failure
  with fallback allowed and no redirect observed; an HTTP
  response, a timeout, or a transport failure after the POST
  was sent never replays the code (extra probe: the connect
  arm retries exactly once, and never without fallback).

Negative probes permanent in the same checks: a permanent
refresh failure is never retried (401 reused, 400 reused,
400 invalid_grant with a credential overlapping the error
code), other 400 failures are not cached, credentials survive
refresh and storage failures without the refresh token
reaching the error, a stale grant never revives after a
login change or logout (extra: grant storage failure is an
error, not a valid grant), a workspace exchange for another
user or workspace never persists, a logged-out session is
never restored by a switch, an agent-identity record never
lands on a switched account, external tokens invalidate a
pending add, and a one-time code is never replayed after an
HTTP response or a sent POST. Wiring: every probe drives
production entries (manager_auth, refresh_token,
refresh_token_from_authority, unauthorized_recovery,
lease_account_oauth_grant, account_oauth_grant_handle,
grant_current_tokens, manager_switch_workspace,
manager_rollback_workspace_switch, manager_workspace_login,
manager_add_account_login, commit_external_auth,
persist_managed_chatgpt_agent_identity_record,
exchange_code_for_tokens_with_send), not local models.
Synthetic values only.

Selftest: dune build -j 2 green; full provider selftest
767 ok checks, all self-checks passed, including the new
unit surface round twenty-four registry check; no previously
passing check flipped.

## Round twenty-five expansion (2026-12-27, provider unit surface)

Denominator unchanged 1,254. Registered 1,040 -> 1,080 (+40 new
cases pinned in codex_provider_api_client_unit_surface.ml,
registry_count 30, and
codex_provider_api_file_upload_unit_surface.ml, registry_count
10, plus 6 extra permanent negative probes not counted in the
registry). Remaining unregistered: 174, same exclusion classes
as round twenty-four. No cross-track sums.

Cluster: the codex-api client integration remainder
(tests/clients.rs 14, tests/models_integration.rs 4,
tests/sse_end_to_end.rs 4, endpoint/search.rs 3,
endpoint/memories.rs 2, endpoint/usage_tests.rs 2,
common_tests.rs 1, files.rs 6, files_retry_tests.rs 4).
Lion four-class split: pure semantic 9 (search response
defaults, memories path, usage decode pair, nested call-id
wire budget, retry-delay header ladder, websocket host
tracking, models decode metadata), mock IO 31 (capturing /
scripted transports in the wiremock role driving the
production endpoint-session clients and the file-upload send
seam, scripted auth providers, fixture SSE bodies), blocked
0, implementation detail 5 arms (header-wait deadline pinned
at the transport deadline seam, zstd wire bytes pinned by
content-encoding plus the shared prepared body instead of
allocation identity, client-pool reuse pinned through one
shared send seam, stream-closure reopen pinned through a
body-error send failure, shared upload deadline pinned
through the injected blob-timeout seam).

True-difference roots found and fixed in production
(fail-open first: private tool results across redirects,
credential forwarding, SAS leakage, typed-decode bypass):

- R92 private tool results could cross a redirect and
  credentials forwarded with them: the stream transport had
  no redirect policy, so a 307/308 surfaced for every body
  and the canonical restart never reached the destination.
  The session stream now follows 307/308 with a Location
  (body preserved, at most ten hops, authorization / cookie /
  proxy-authorization / www-authenticate stripped
  cross-origin) and refuses to forward a private body, whose
  redirect still surfaces so the caller restarts canonical;
  a redirect without a Location surfaces unchanged (extra).
- R93 zstd request compression was a label without wire
  semantics: into_prepared stored the plain JSON and left
  compression set, so retries re-sent uncompressed bytes
  under a zstd claim. Prepare now compresses once, inserts
  content-encoding zstd and the JSON content type when
  absent, resets compression, and a preset content-encoding
  or a raw body is a build error before anything is sent
  (extra); prepare_body_for_send refuses private JSON.
- R94 models decode errors echoed no bounded metadata: the
  error was a fixed Syntax column 1 or a Data column at the
  body end regardless of fault. A scanner now reports the
  serde category (Data / Syntax / Eof), line, column and body
  length only, duplicate models keys fail as Data, and body
  bytes never echo (extra).
- R95 search and memories responses bypassed typed decode:
  search_search returned raw JSON (a missing output passed)
  and memories_summarize returned raw output items (a bad
  item passed). Both now decode through the strict
  SearchResponse / SummarizeResponse shapes, and
  summarize_input encodes the typed input (traces rename);
  two older selftest fixtures that encoded the pass-through
  were corrected to valid typed responses, assertions
  unchanged (extras: missing output and a bad item fail).
- R96 blob transport diagnostics carried the signed upload
  URL: the raw send error was stored verbatim, SAS included.
  The source now goes through without_url (the upload URL
  and any sig= value are redacted), matching the status arm
  which never carried the body.
- R97 reopening could extend the shared upload deadline:
  the deadline was checked only before open_contents, so a
  stalled reopen still sent another PUT. The deadline is
  rechecked after reopen and times out before sending; the
  blob timeout is an injected seam defaulting to the
  upstream 300s.
- R98 websocket host tracking had no production entry:
  connect header assembly (provider / extra / default merge,
  auth last) and uses_url_host are now production behavior
  wired through probe_handshake, so an explicit Host from
  async auth is never mistaken for URL-host tracking.
- R99 the sqrequest stream ignored the head deadline: a
  slow response head waited unbounded. The default transport
  now rides send_streaming_idle with the remaining deadline
  as the idle budget and maps idle expiry to Timeout.
- R100 ToolResultBody construction was caller-assembled:
  compact_bytes could omit the nested call-id JSON, letting
  the pair exceed the wire budget together. from_mcp_result
  projection (text blocks only, encrypted / non-text / error
  results rejected, 1MiB bound), set_nested_call_id with
  compact accounting, and the redacted Debug shape are now
  production behavior.

Negative probes permanent in the same checks: partial
authentication is never sent, terminal auth errors are never
retried, private tool results never cross a redirect and
authorization never reaches the destination, malformed usage
never becomes uncapped spend, unusable guardian metadata
never dispatches, auth failure before transport is not a
models attempt, blob diagnostics never carry the SAS or the
response body, non-transient upload statuses are never
retried, and an oversized file is never sent (extra).
Wiring: every probe drives production entries
(responses_stream, responses_stream_request_with_observer,
models_list_models, search_search, memories_summarize_input,
decode_usage, with_tool_results, upload_openai_file,
responses_websocket_uses_url_host), not local models.
Synthetic values only.

Selftest: dune build -j 2 green; full provider selftest
769 ok checks, all self-checks passed, including the new
unit surface round twenty-five registry checks; no
previously passing check flipped (one round-fifteen storage
probe flaked once under parallel-build load at baseline and
passed on both subsequent runs).

## Round twenty-six expansion (2026-12-27, provider unit surface)

Denominator unchanged 1,254. Registered 1,080 -> 1,116 (+36 new
cases pinned in
codex_provider_model_provider_runtime_unit_surface.ml,
registry_count 18, and
codex_provider_model_provider_shared_unit_surface.ml,
registry_count 18, plus 3 extra permanent negative probes not
counted in the registry). Remaining unregistered: 138, same
exclusion classes as round twenty-five. No cross-track sums.

Cluster: the model-provider runtime/gateway remainder
(auth_refresh_tests.rs 3, gateway_runtime_tests.rs 6,
models_endpoint_refresh_tests.rs 3,
models_endpoint_runtime_auth_tests.rs 6, runtime_auth_tests.rs
5, shared_state_tests.rs 9,
amazon_bedrock/credential_export_tests.rs 3,
tests/runtime_catalog.rs 1).
Lion four-class split: pure semantic 7 (destination
eligibility, selector validation, denial classification,
credential-output decoding, setup errors), mock IO 29
(scripted token/registration/catalog transports in the
wiremock role driving the production auth manager, configured
provider, models endpoint/manager, gateway OAuth session and
credential exporter; real threads for concurrent refresh,
catalog timeout and logout races; temp homes and a real
export command), blocked 0, implementation detail 5 arms
(runtime registration itself is the runtime-agent-instance
host seam, scripted here with credential/project keying and
per-apply assertion minting; the catalog deadline is shortened
through the production timeout parameter; the
production-catalog TLS/proxy child process is pinned at the
endpoint transport seam with originator and provider
isolation; login-in-progress is pinned through a held
browser-login attempt; the stream retry after logout is
pinned by re-applying auth on the retry arm).

True-difference roots found and fixed in production
(fail-open first: cross-gateway catalog reuse, logout not
invalidating queued work, login-required losing its typed
class, denial substring classification):

- R101 models cache identity ignored the gateway OAuth
  configuration: a constant placeholder was fielded, so a
  catalog fetched under one gateway resource could be reused
  for another. The whole gateway config (oauth settings or
  credential-export arm, delivery and openai delivery) is now
  serialized into the identity.
- R102 request auth owner carried the static gateway session
  id, so logout/revocation never changed the owner and queued
  work keyed on it stayed valid. Gateway sessions now expose
  a generation-scoped binding identity; request_auth_owner and
  the resolved request owner both carry the current binding,
  so logout invalidates queued work without touching the
  primary account.
- R103 gateway login-required lost its typed class: the
  classifier only recognized sentinel strings, so the real
  full sign-in-required messages collapsed to a generic
  gateway failure and catalog invalidation / retry stop never
  fired. Full login-required and login-in-progress messages
  are now classified, issuer errors still collapse to the
  generic safe message (extra: login-required never reaches
  the catalog as a generic failure).
- R104 runtime denial classification was substring/prefix
  based: it missed invalid_agent_instance_assertion and could
  false-positive on a message substring. It now matches the
  exact terminal code set from the identity error code or the
  structured /error/code body field only, gated on 401/403
  (extra: a denial code inside a message is not terminal).
- R105 selector validation pinned the project for platform
  actors: a configured openai-project differing from the
  registered actor was rejected, although upstream authorizes
  project access per request. ChatGPT actors still pin
  account and forbid organization/project; platform actors
  pin organization and forbid the account selector only.
- R106 command auth resolved through an empty manager: the
  configured provider hardcoded a no-auth manager for command
  credentials, losing the command output as the selected
  credential. It now resolves through the bearer refresher
  with its refresh-interval cache.
- R107 credential-export process errors collapsed every io
  kind to Other. Validation is InvalidInput, a missing
  command NotFound, timeout TimedOut, oversized output
  InvalidData, nonzero exit Other; messages never quote the
  exported secret and the cache stays empty after failure.

Negative probes permanent in the same checks: a late
rejection never re-refreshes, credentials never follow a
redirect or an unsupported destination, a revoked login never
reaches usage, logout blocks handshake and retry, gateway
issuer errors never echo secrets, a catalog never survives a
login-required invalidation, and a denial substring is never
terminal (extra).
Wiring: every probe drives production entries (auth manager
refresh/reload/external auth, configured provider
resolve_request/provider_api_auth/read_provider_usage, models
endpoint list_models and manager raw_model_catalog, gateway
OAuth session resolve/refresh/logout, credential exporter and
bedrock recovery), not local models. Synthetic values only.

Selftest: dune build -j 2 green; full provider selftest
771 ok checks, all self-checks passed, including the new
unit surface round twenty-six registry checks; no
previously passing check flipped.

## Round twenty-seven expansion (2026-12-27, provider unit surface)

Denominator unchanged 1,254. Registered 1,116 -> 1,153 (+37 new
cases pinned in codex_provider_login_local_unit_surface.ml,
registry_count 37, plus 2 extra permanent negative probes not
counted in the registry). Remaining unregistered: 101, same
exclusion classes as round twenty-six. No cross-track sums.

Cluster: the login/local remainder (auth_tests.rs agent-identity
registration 6, tests/suite/device_code_login.rs 5,
tests/suite/login_server_e2e.rs 9, ollama client/lib 9,
lmstudio client 8), closing the login, ollama and lmstudio
crates. Lion four-class split: pure semantic 4
(forced-workspace query shaping, find_lms fallback shaping,
proxy-policy and custom-CA policy decisions), mock IO 33
(scripted send seam in the wiremock role, real loopback login
server, temp homes, openssl-generated RS256 signing key),
blocked 0 (the fallback-port case skips only when 1455/1457
are already occupied, as upstream), implementation detail 3
arms (connect timeout pinned as connect-only through a slow
scripted response, proxy routing pinned at the send seam with
the policy carried on the client, custom-CA validity injected
at the connect seam).

True-difference roots found and fixed in production
(fail-open first: managed identity registration, credential
provenance, callback error classification):

- R108 managed agent-identity registration was a stub: the
  default hydration returned "agent identity registration is
  unavailable" and CodexAuth::agent_identity_auth had no
  production entry, so ChatGPT auth could never register,
  reuse or persist a managed identity and JwtOnly was
  unobservable. The hydration now registers with fresh key
  material, retries retryable failures three attempts,
  classifies exhaustion as BootstrapUnavailable
  (fallback-eligible) under "agent identity registration" /
  "agent task registration", and agent_identity_auth applies
  the policy ladder (existing identity is itself, non-ChatGPT
  modes yield None, JwtOnly registers nothing, stored records
  matching the binding are reused and only re-persisted when
  task registration was needed). The registration HTTP error
  now carries its status, without which retryable
  classification could never fire.
- R109 login persistence dropped provenance and owner:
  persist_tokens wrote oauth_provenance and login_owner_id as
  None, so a completed browser/device login lost its issuer,
  client id and stable login identity. Server and device
  completion now persist both (owner freshly generated, as
  upstream).
- R110 the login server had no send seam, no typed error
  kind, and reported port 0: token exchange and api-key
  obtain always rode sqrequest, terminal errors were bare
  strings (PermissionDenied workspace/entitlement denials and
  Interrupted cancellation were unobservable), and a port-0
  bind returned 0 as the actual port, corrupting the redirect
  URI. Send-seam and typed variants now thread through the
  server and device flows, and the bound port is read back
  from the socket.
- R111 ollama/lmstudio clients were verdict-only: no
  production entry connected, probed, fetched, pulled or
  located lms, so proxy-policy preservation, invalid-CA
  handling by policy, connect-only timeout and pull error
  events were unwired. Client execution now drives the
  verdicts through an injected send seam; an invalid custom
  CA under RespectSystemProxy fails naming the CA env var
  before any request, the reqwest-default route falls back,
  and find_lms searches PATH then the home fallback on the
  real filesystem.

Negative probes permanent in the same checks: workspace
mismatch and entitlement denial never persist credentials,
unrecognized state metadata is rejected before code or
provider-error processing with the stale auth file untouched,
a non-retryable registration is a hard failure with no stored
record, JWT task-registration exhaustion stays strict (not
bootstrap-unavailable), a missing ollama server yields the
exact connection error, and an in-stream pull error fails the
pull (extra). Wiring: every probe drives production entries
(agent_identity_auth, run_device_code_login_with_send_typed,
run_login_server + block_until_done_with_send_typed,
ollama_connect/fetch/pull/ensure, lmstudio_connect/fetch/
check/find_lms_real), not local models. Synthetic values only.

Selftest: dune build -j 2 green; full provider selftest
772 ok checks, all self-checks passed, including the new
unit surface round twenty-seven registry check; no previously
passing check flipped.

## Round twenty-eight expansion (2026-12-27, provider unit surface)

Denominator unchanged 1,254. Registered 1,153 -> 1,188 (+35 new
cases pinned in codex_provider_route_pool_unit_surface.ml,
registry_count 35, plus 2 extra permanent negative probes not
counted in the registry). Remaining unregistered: 66, same
exclusion classes as round twenty-seven. No cross-track sums.

Cluster: the http-client route-aware pool remainder
(route_aware_client_pool_tests.rs 24,
route_aware_tls_fallback_tests.rs 8,
route_aware_redirect_integration_tests.rs 1,
chatgpt_routing_affinity_tests.rs 1,
custom_ca_tls_tests.rs 1). Lion four-class split: pure
semantic 3 (builder Debug redaction, routing-affinity
scope/expiry/merge, without_url redaction), mock IO 32
(loopback HTTP/proxy/unix/TLS fixtures and scripted
send/resolver seams in the wiremock role driving the
production pool, transport, builder and affinity entries;
openssl EC certificates whose private halves never enter the
tree), blocked 0, implementation detail 5 arms (the rustls
backend is the pool send seam; queued transport construction
is the build-hook seam; the legacy-CA subprocess matrix pins
through the injected getenv at construction; the streaming
body pins as its collected wire body; direct vs routed
equivalence pins at builder-build plus pool wire capture).

True-difference roots found and fixed in production
(fail-open first: credential scope, log leakage, CA trust):

- R112 route-aware pool execution was redirect-only: no
  request timeout (route selection, queued construction and
  redirect hops were unbounded), no client cache wiring, no
  no-redirect or private-body surface, no TLS-backend
  fallback retry/cache, no custom-CA construction gate, no
  unix-socket pool, and pool logs carried the initial URL
  verbatim (userinfo and query secrets included). The pool
  now runs every stage under one shared deadline, caches
  clients by resolved route with the bounded eviction,
  retries a native TLS protocol failure once through the
  rustls seam and remembers only successful destinations,
  rejects an invalid custom CA at construction except on the
  legacy reqwest-default fallback, reuses one authenticated
  unix connection until the listener identity changes, and
  logs only the sanitized initial URL. URL authentication is
  built once from the initial URL and retained only on
  same-origin hops.
- R113 ChatGptRoutingAffinity was capture-only: no scoped
  pin, merge or expiry semantics, so a session cookie or a
  wrong-path/domain/deleted/duplicate routing cookie had no
  production barrier. The affinity now retains only the
  __oailb/__cflb pin in its own jar scoped to the exact
  origin and path, rejects ambiguous or invalid pins whole,
  and merges as a sensitive header.
- R114 native TLS and CONNECT failures collapsed to a bare
  error-sending-request, so untrusted-certificate and
  proxy-authentication classification was unobservable, and
  an intermediate-only CA bundle could not anchor trust.
  CONNECT failures keep their status, https connect failures
  carry the TLS handshake class, and custom CA bundles anchor
  with partial-chain verification (hostname validation
  unchanged).
- R115 the fixed transport rejected userinfo URLs outright
  and URL
  authentication now becomes Basic only when no explicit
  Authorization rides and userinfo never reaches the wire.
- R116 a redirect to an unsupported absolute scheme was
  resolved as a relative path and followed. Absolute-scheme
  locations now surface verbatim and are rejected as
  unsupported before any send.

Negative probes permanent in the same checks: credentials
never cross origins, route changes or a replaced unix
listener, sensitive headers never cross origins under
protection, a private body never follows a redirect, a
non-replayable or cached-rustls failure never retries, an
invalid custom CA never sends on a strict route (extra), and
enabled logging never carries URL credentials or query
secrets (extra). Wiring: every probe drives production
entries (route_aware_pool_execute/stream/client_for_url/
retry_with_rustls, transport_execute, builder_build,
routing_affinity_from_response/cookie_header/merge,
maybe_build_rustls_client_config), not local models.
Synthetic values only.

Selftest: dune build -j 2 green; full provider selftest
773 ok checks, all self-checks passed, including the new
unit surface round twenty-eight registry check; no
previously passing check flipped.

## Round twenty-nine expansion (2026-12-27, provider unit surface)

Denominator unchanged 1,254. Registered 1,188 -> 1,206 (+18 new
cases pinned in codex_provider_ws_upload_unit_surface.ml,
registry_count 18, plus 2 extra permanent negative probes not
counted in the registry). Remaining unregistered: 48, same
exclusion classes as round twenty-eight. No cross-track sums.

Cluster: the codex-api responses websocket upload surface
(responses_websocket_upload_tests.rs 18). Lion four-class
split: pure semantic 1 (request framing), mock IO 17
(scripted poll transport in the Stream+Sink/wiremock role
driving the production upload pump, response-stream core and
connection slot; real threads for waiter/retirement),
blocked 0, implementation detail 3 arms (cooperative-budget
starvation pins through the receive-batch limit, read-ahead
byte budget pins through queued-message count, scripted
socket replaces duplex/tokio-test IO with every
outcome/error/precedence assertion upstream's).

True-difference roots found and fixed in production
(fail-open first: policy revocation, peer-error masking,
stale-socket reuse):

- R117 the upload pump did not exist: stream_response sent
  one unfragmented frame synchronously and only then read,
  so a large turn was one oversized message, ping was never
  answered during upload, a size close or peer error during
  a backpressured upload was masked by the local write
  failure or never seen, and read-ahead was unbounded.
  WsPump is now production behavior in
  codex_responses_websocket (request_frames fragmentation,
  receive-batch limit, 1MiB read-ahead budget, pong queueing
  with batch cap, started/not-started classification,
  recovery drain where only a policy revocation replaces the
  send error), wired into stream_response through native
  (fragmented wire frames, send_frame_fin) and sqrequest
  (fragment-accumulating) adapters. The response-stream core
  preserves buffered peer errors and size closes over local
  write failures, drains stale replies after a not-started
  send (idle size close is not an upload rejection and
  nothing is sent), binds cyber fallback against the active
  response id and reused flag, carries exactly one matching
  engine measurement, and preserves completion usage across
  close-before-interrupt.
- R118 network-policy denial had no typed ApiError arm:
  TransportError::Policy collapsed into generic strings, so
  a revocation during upload was indistinguishable from an
  ordinary stream error and could be masked by a buffered
  peer error. ApiError now carries Transport_policy with the
  typed denial, surfaces immediately ahead of buffered peer
  errors, and bridges to Fatal with upstream wording (extra
  probe); the semantics JSON projection gained the Policy
  arm instead of a partial match.
- R119 the connection slot did not exist: no waiter queue,
  so a queued request could not time out independently, an
  abandoned in-flight request could not retire the socket
  before its cleanup deadline, and is_closed could not
  observe reuse vs retirement. The slot now serializes turns
  over the pump, queued cancel deadlines time out draining
  without retiring the active socket, abandonment retires
  it, and completion is delivered even on retirement.

Negative probes permanent in the same checks: credentials
and policy revocation are never masked by buffered peer
errors, an idle size close sends nothing, a size close
before the first frame is not-started, cyber fallback needs
the matching failure on fresh and reused sockets, and an
idle transport error sends nothing (extra). Wiring: every
probe drives production entries (request_frames,
pump_send_frames, pump_run_idle, run_upload_response_stream,
connection_stream_request/is_closed), not local models.
Synthetic values only.

Selftest: dune build -j 2 green; full provider selftest
774 ok checks, all self-checks passed, including the new
unit surface round twenty-nine registry check; no previously
passing check flipped.

## Round thirty expansion (2026-12-27, provider unit surface)

Denominator unchanged 1,254. Registered 1,206 -> 1,225 (+19 new
cases pinned in codex_provider_realtime_remainder_unit_surface.ml,
registry_count 19, plus 2 extra permanent negative probes not
counted in the registry). Remaining unregistered: 29, same
exclusion classes as round twenty-nine. No cross-track sums.

Cluster: the codex-api realtime_websocket remainder
(methods_auth_tests.rs 2, methods_common_tests.rs 4,
methods_frameless_bidi_tests.rs 3,
protocol_frameless_bidi_tests.rs 2, transcript_tests.rs 2,
methods/sideband_tests.rs 6). Lion four-class split: pure
semantic 9 (frameless session-update ack filler, context-append
channel gating, standalone handoff shape, v1-only final-message
prefix, 500-byte context-append chunking, session JSON initial
items, legacy/frameless delegation equivalence, frameless
transcript/audio events), mock IO 10 (loopback websocket
handshake server in the accept_hdr_async role for fresh-auth
retry/reconnect and rejected-auth, production events/transcript
state for interleaved and repeated utterances, bounded caller
channels in the mpsc role driving the production from_sideband
loops), blocked 0, implementation detail 3 arms (caller-channel
drop pins as channel close, the reserved permit pins as one
withheld capacity slot, commands.recv() = None pins as outgoing
closed and drained).

First real run: 17/19 probes passed, baseline 774 ok checks
unchanged; failure cluster frozen at 2, fail-open first:
input half-close and oversized payloads left the outgoing
caller channel open, so a dead attachment still accepted
commands. Assertions unchanged; production was fixed:

- R120 sideband transport lifecycle was open-ended: the read
  and write loops ended independently without closing the
  caller-owned outgoing channel or the command channel, so
  after input half-close, an oversized payload in either
  direction, or a non-text command (extra probe), the caller's
  commands receiver never observed the end and late writer
  sends could still queue. The transport now finishes as one
  task exactly as upstream: write-loop end seals input and the
  read loop drains accepted messages (including a frame blocked
  on parser capacity and a queued final transcript) before the
  outgoing, command and incoming channels all close.
- R121 the Codex_realtime transcript copy kept a single
  current speaker, flushing partial utterances on every switch,
  so interleaved frameless transcripts fragmented and finals
  landed out of order (extra probe; the events-layer state
  already reconciled). The copy now carries the same
  ActiveTranscriptState semantics: per-role most-recent entry
  updated in place, new-entry flags seal completed utterances,
  an empty delta never reopens one, and a delayed final
  preserves accumulated speech unless it extends it.

Negative probes permanent in the same checks: stale bearer and
agent-assertion headers never reach the wire on retry or
reconnect, rejected auth sends no handshake at all, a
delegation to another target never becomes a handoff, an empty
delta never reopens a completed utterance, oversized payloads
close both directions, and a non-text sideband command fails
closed (extra). Wiring: every probe drives production entries
(realtime_client_connect_existing_call_sideband/connect,
session_update_message, conversation_handoff_append_message,
standalone_handoff_message,
conversation_function_call_output_message, context_append_chunks,
frameless_session_json, parse_realtime_event,
events_update_active_transcript/take_transcript_tail,
connection_from_sideband/next_event, writer_send_payload/
close_sideband_input), not local models. Synthetic values only.

Selftest: dune build -j 2 green; full provider selftest
775 ok checks, all self-checks passed, including the new
unit surface round thirty registry check; no previously
passing check flipped.

## Round thirty-one expansion (2026-12-27, provider unit surface)

Denominator unchanged 1,254. Registered 1,225 -> 1,252 (+27 new
cases pinned in codex_provider_integration_remainder_unit_surface.ml,
registry_count 27, plus 1 extra permanent negative probe not
counted in the registry). Remaining unregistered: 2, both
blocked below. No cross-track sums.

Cluster: the integration remainder (http-client/tests/ca_env.rs
10, codex-api/tests/realtime_websocket_e2e.rs 9,
realtime_websocket_tls.rs 1, responses_websocket_logging.rs 1,
responses_websocket_probe.rs 2, websocket-client dialer
subprocess probes 2, responses-api-proxy shared OIDC custom-CA
1, http-client WinHTTP proxy-bypass 1). Lion four-class split:
pure semantic 1 (WinHTTP bypass), mock IO 26 (loopback
websocket/TLS/proxy fixtures, openssl certificates with private
halves only in temp dirs, production realtime client / probe /
pool / dialer / proxy-auth entries), blocked 2
(platform_tls_rejects_a_self_signed_server needs the Windows
platform TLS verifier, curl_supports_windows_proxy_authentication
needs curl SSPI/NTLM/SPNEGO features; registered, not
fake-green on Linux), implementation detail 4 arms (subprocess
env isolation pins as in-process env scrubbing with restore,
log-facade frame records pin as the encoded-body/tool-result
debug projections, custom_ca_probe pins as pool build/execute,
python ssl fixtures stand in for rustls servers).

First real run: 20/27 probes passed, baseline 775 ok checks with
one pre-existing check flipped by the PEM strictness below
(root-store section counting, restored); failure cluster frozen
at 7, fail-open first. Assertions unchanged; production fixed:

- R122 custom-CA PEM loading counted BEGIN lines: a malformed
  or unterminated CERTIFICATE section, garbage base64, or a
  non-DER body loaded as a usable bundle. parse_pem_certificates
  now requires matching labels, valid base64 and one DER
  SEQUENCE per certificate (TRUSTED may carry X509_AUX tail),
  well-formed CRL/other sections are ignored, malformed
  sections fail the whole load with the upstream
  failed-to-parse-PEM wording and hint (extra probe).
- R123 the responses websocket probe masked post-upgrade
  failures: a malformed frame collapsed to a clean probe with
  immediate_close 1002, a rejected upgrade dropped its body,
  and Debug/Display surfaces did not exist. Protocol failures
  and abnormal 1006 now fail the probe retaining the 101 status
  and allowlisted tracking headers, rejected upgrades retain
  status/headers/body, and probe/probe-error Debug hides every
  wire value with the fixed Display wording.
- R124 wss handshake TLS failures collapsed to a bare EOF, so
  an untrusted certificate was indistinguishable from an IO
  close and realtime system-trust rejection carried no
  certificate evidence. The openssl helper stderr is captured
  bounded on the channel and certificate-verification failures
  classify as TLS with certificate wording; plain closes stay
  Unknown/IO.

Negative probes permanent in the same checks: system trust
rejects the generated CA while custom trust accepts it,
rejected auth/CA sends nothing, private connector results and
call ids never enter diagnostics plaintext or hex, probe Debug
never carries fixture secrets, stale NO_PROXY mismatch still
proxies, and malformed PEM sections fail closed (extra).
Wiring: every probe drives production entries
(maybe_build_rustls_client_config, route_aware_pool_execute,
realtime_client_connect/connect_webrtc_sideband/
connect_existing_call_sideband, probe_handshake,
connect_detailed, auth_header over the production pool,
proxy_bypass_matches_origin), not local models. Synthetic
values only.

Selftest: dune build -j 2 green; full provider selftest
776 ok checks, all self-checks passed, including the new
unit surface round thirty-one registry check; no previously
passing check flipped.
