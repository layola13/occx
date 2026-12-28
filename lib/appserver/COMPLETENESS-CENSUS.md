# T8 appserver — completeness census (redirect, completeness first)

User redirect (2026-12-24): correctness/fixes/acceptance paused;
register and transcribe the entire remaining uncopied upstream
surface on the appserver line, semantic 1:1.  No verdicts, no
test code copied: each remaining upstream test is registered by
(file, name, name-derived assertion class); parametrized
`test_case`/`test_matrix` attributes are registered per case as
`fn::label`.  Upstream baseline `~/workspace/codex` (52baeae).

Scope (six line crates): `app-server`, `app-server-protocol`,
`codex-mcp`, `app-server-transport`, `app-server-daemon`,
`app-server-client` — every `.rs` file under each crate.

## Totals

| crate | files | lines | tests (fn+cases) | previously registered | registered here |
|---|---|---|---|---|---|
| app-server | 436 | 243,372 | 2,757 | 348 | 2,409 |
| app-server-protocol | 98 | 43,925 | 394 | 11 | 383 |
| codex-mcp | 73 | 36,538 | 309 | 0 | 309 |
| app-server-transport | 37 | 19,692 | 170 | 0 | 170 |
| app-server-daemon | 37 | 13,379 | 105 | 62 | 43 |
| app-server-client | 36 | 14,468 | 105 | 0 | 105 |
| **total** | **717** | **371,374** | **3,840** | **421** | **3,419** |

Test count = 2,923 test fns + 917 parametrized cases.
Previously registered = UNIT-TEST-SCAN.md subset (421 fns; their
parametrized cases, where any, are enumerated here).

Assertion classes (name-derived, remaining 3,419): Behavior 907,
Rejection_or_error 551, Gate_or_policy 477,
Persistence_or_restore 390, Preservation_or_noop 315,
Notification_or_stream 246, Ordering_or_pagination 228,
Serialization_or_wire 205, Fallback_or_compat 100.

## Transcription modules (all ≤2,000 lines, semantic names)

- `codex_appserver_upstream_census_types.ml` — entry types, totals.
- `codex_appserver_upstream_census_app_server_suite_tests.ml` — 1,921
- `codex_appserver_upstream_census_app_server_src_tests.ml` — 488
- `codex_appserver_upstream_census_protocol_tests.ml` — 383
- `codex_appserver_upstream_census_mcp_tests.ml` — 309
- `codex_appserver_upstream_census_transport_tests.ml` — 170
- `codex_appserver_upstream_census_daemon_client_tests.ml` — 148
- `codex_appserver_upstream_census_files_app_server.ml` — 358 files
- `codex_appserver_upstream_census_files_rest.ml` — 359 files
  (every upstream `.rs`: path, lines, test count, status
  inventory/test_file/module_census)
- `codex_appserver_upstream_census_modules_daemon_client.ml` — 48
  non-test modules absent from `codex_inventory.ml`, with public
  items: app-server attestation + user_verification_test_support +
  bin/test_notify_capture, protocol v2/attestation, all 25
  app-server-daemon modules, all 18 app-server-client modules.
- `codex_appserver_upstream_census.ml` — aggregator; selftest pins
  3,419 / 717 / 48 and 421 + 3,419 = 3,840.

## Remaining (not transcribed as behavior)

Registration is now complete for the six crates: 0 unregistered
tests, 0 unregistered files, 0 unregistered non-test modules.
What remains is behavioral depth behind already-registered
surface.  Deepening round (after this census): 38 generic-note
Partial modules (4,244 upstream lines) received behavioral 1:1
transcription in `codex_appserver_core_small_module_semantics.ml`
+ `codex_appserver_protocol_small_module_semantics.ml`; generic-note
modules 108 (69,903 lines) -> 70 (65,659 lines).  Deepening
round 2 (thread/turn/daemon/schema main paths): 20 more
generic-note modules (2,797 lines) transcribed in
`codex_appserver_thread_processor_semantics.ml` +
`codex_appserver_fs_unique_directory_semantics.ml` +
`codex_appserver_protocol_shared_semantics.ml`; generic-note
modules 70 (65,659 lines) -> 50 (62,862 lines).  Deepening
round 3 (search/attachment/goal/sample, mcp catalog/tool,
transport/thread-data): 18 more generic-note modules (8,648
lines) transcribed in
`codex_appserver_search_attachment_goal_sample_semantics.ml` +
`codex_appserver_mcp_catalog_tool_semantics.ml` +
`codex_appserver_transport_thread_data_semantics.ml`;
generic-note modules 50 (62,862 lines) -> 32 (54,214 lines).
Deepening round 4 (thread runtime/queue/catalog/process, mcp
binding/catalog/elicitation/mod/tool-catalog, protocol
event-mapping/v2-mcp/v2-config): 14 more generic-note modules
(12,436 lines) transcribed in
`codex_appserver_thread_runtime_queue_catalog_semantics.ml` +
`codex_appserver_mcp_binding_catalog_elicitation_semantics.ml` +
`codex_appserver_protocol_event_mcp_config_semantics.ml`;
generic-note modules 32 (54,214 lines) -> 18 (41,778 lines).
Deepening round 5 (overall round 4; processor root/command/mcp,
config service/processor, lib/in-process/thread-lifecycle): 8 more
generic-note modules (10,572 lines) transcribed in
`codex_appserver_processor_root_command_mcp_semantics.ml` +
`codex_appserver_config_service_processor_semantics.ml` +
`codex_appserver_lib_in_process_lifecycle_semantics.ml`;
generic-note modules 18 (41,778 lines) -> 10 (31,206 lines:
thread_processor, protocol common, bespoke_event_handling,
v2/thread, message_processor, v2/item, rmcp_client,
outgoing_message, turn_processor, connection_manager).

Deepening round 7 (protocol v2/item, v2/thread,
bespoke_event_handling): 3 more generic-note modules (8,872
lines) transcribed in
`codex_appserver_protocol_v2_item_semantics.ml` +
`codex_appserver_protocol_v2_thread_semantics.ml` +
`codex_appserver_bespoke_event_handling_semantics.ml`;
generic-note modules 5 (21,069 lines) -> 2 (12,197 lines:
thread_processor, protocol common).

- 300 inventory modules stay Partial (deep/live backends pending
  per COVERAGE.md); the 48 module-census modules are registered
  with public-item surface only.
Deepening round 8 (thread_processor, protocol common): the last
2 generic-note modules (12,197 lines) transcribed in
`codex_appserver_thread_main_processor_semantics.ml` +
`codex_appserver_protocol_common_semantics.ml`; generic-note
modules 2 (12,197 lines) -> 0.

- The 3,419 tests registered here have assertion class only;
  deepening rounds 2-18 registered all 3,419 verdicts in
  `codex_appserver_census_verdict_registry.ml` (1,156 consistent via
  selftest pins, 2,263 blocked with concrete live-backend/platform
  reasons, 0 real differences; round 18 added the last 343: 29
  consistent, 314 blocked).  No census entry remains verdict-less.
Deepening round 9 (remote-control transport, protocol v2 wire):
12 backend/long-tail-note Partial modules (5,616 lines)
transcribed in
`codex_appserver_remote_control_transport_semantics.ml`, plus
cross-type v2 wire rules in
`codex_appserver_protocol_v2_wire_semantics.ml`; generic-note
modules stay 0, all 300 inventory modules stay Partial.
Deepening round 10 (plugin/marketplace/apps): 13 backend/
long-tail-note Partial modules (3,856 lines) transcribed in
`codex_appserver_plugin_marketplace_apps_semantics.ml`
(marketplace processor, plugin config reload, plugins local/
reconcile, effective plugin change, plugin MCP launch, protocol
v2 plugin/apps, apps processor + installed/read, codex-mcp
plugin_config + agent_plugin_config), plus plugin guard tables;
generic-note modules stay 0, all 300 inventory modules stay
Partial, 151 backend/long-tail-note modules (25,933 lines)
remain.
Deepening round 11 (account/auth/rate-limit): 18 backend/
long-tail-note Partial modules (3,437 lines) transcribed in
`codex_appserver_account_auth_rate_limit_semantics.ml`
(account/gateway notifications, bedrock auth, account-processor
switching-policy/backend-client/gov-cloud/bedrock-setup/
enterprise-login/gateway-oauth/gcp-setup/organization-messages/
rate-limit-resets/security-setup/usage/voice-settings, protocol
v2 account/bedrock/gcp); generic-note modules stay 0, all 300
inventory modules stay Partial, 133 backend/long-tail-note
modules (22,496 lines) remain.
Deepening round 12 (MCP connection/auth, turn-metadata
extractors): 26 backend/long-tail-note Partial modules (5,879
lines) transcribed in
`codex_appserver_mcp_connection_auth_semantics.ml` (codex-mcp
connection_pool, mcp/auth, ema_token_source, resource_origin,
ema_auth, trusted_access, connection_manager/resources,
codex_apps/file_params, auth, ema_account, sandbox_metadata,
parent_socket, app-server mcp_event_stream) +
`codex_appserver_turn_metadata_extractor_semantics.ml`
(turn_metadata_extractors mod/activity/agents/attachments/
file_edits/images/mcp/native/pages/tool_cards, turn_metadata
schema/reader/worker); generic-note modules stay 0, all 300
inventory modules stay Partial, 107 backend/long-tail-note
modules (16,617 lines) remain.
- Non-`.rs` upstream assets (fixtures/goldens/schemas) are out of
  this census; schema goldens remain tracked in DIFFERENTIAL-SCAN.
Deepening round 13 (config/provider/startup/otel,
feedback/external-agent migration): 21 backend/long-tail-note
Partial modules (5,278 lines) transcribed in
`codex_appserver_config_provider_startup_semantics.ml` +
`codex_appserver_feedback_migration_semantics.ml`;
generic-note modules stay 0, all 300 inventory modules stay
Partial, 86 backend/long-tail-note modules (11,339 lines)
remain.
Deepening round 14 (realtime/voice, user verification): 11
backend/long-tail-note Partial modules (1,763 lines) transcribed
in `codex_appserver_realtime_voice_semantics.ml` +
`codex_appserver_user_verification_semantics.ml`; generic-note
modules stay 0, all 300 inventory modules stay Partial, 75
backend/long-tail-note modules (9,576 lines) remain.
Deepening round 15 (thread-history projection, catalog/filesystem):
12 backend/long-tail-note Partial modules (1,739 lines) transcribed
in `codex_appserver_thread_history_projection_semantics.ml` +
`codex_appserver_catalog_filesystem_request_semantics.ml`;
generic-note modules stay 0, all 300 inventory modules stay
Partial, 63 backend/long-tail-note modules (7,837 lines) remain.

Deepening round 16 (turn-cost/sandbox/project,
remote-control/bootstrap): 15 backend/long-tail-note Partial
modules (2,916 lines) transcribed in
`codex_appserver_turn_cost_sandbox_project_semantics.ml` +
`codex_appserver_remote_control_bootstrap_semantics.ml`;
generic-note modules stay 0, all 300 inventory modules stay
Partial, 48 backend/long-tail-note modules (4,921 lines) remain.

Deepening round 17 (guardian review policy, daemon/startup/
protocol): 21 backend/long-tail-note Partial modules (1,359
lines) transcribed in
`codex_appserver_daemon_startup_protocol_semantics.ml`, plus
guardian policy/scope/threshold/authorization semantics in
`codex_appserver_guardian_review_policy_semantics.ml` (14
upstream guardian modules, 1,197 lines); generic-note modules
stay 0, all 300 inventory modules stay Partial, 27
backend/long-tail-note modules (3,562 lines) remain.

Deepening round 18 (thread image/metadata, mcp/transport
status): the last 27 backend/long-tail-note Partial modules
(3,562 lines) transcribed in
`codex_appserver_thread_image_metadata_semantics.ml` +
`codex_appserver_mcp_transport_status_semantics.ml`;
generic-note modules stay 0, all 300 inventory modules stay
Partial, 0 backend/long-tail-note modules remain.  Census
verdicts are complete at 3,419/3,419.
Deepening round 19 (thread-history builder, MCP catalog
resolution): second-order executable state machines for
thread_history.rs (1,974 lines) and codex-mcp catalog.rs (956
lines) in `codex_appserver_thread_history_builder_semantics.ml` +
`codex_appserver_mcp_catalog_resolution_semantics.ml`;
generic-note modules stay 0, all 300 inventory modules stay
Partial, 0 backend/long-tail-note modules remain, census
verdicts unchanged at 3,419/3,419.
Deepening round 20 (protocol common payload serialization):
field-level executable serializers for the 45 common.rs
serialize_*/deserialize_* census entries previously blocked on
v2/v1 payload types, in
`codex_appserver_protocol_payload_serialization_semantics.ml`
(envelope params omission, initialize capabilities skip-false
flags + decode defaults, flattened elicitation form, account
login/account tagged variants + legacy bedrock default, legacy
token-usage threadUsage default, catalog/apps/fs/experimental
params, environment/add debug redaction, background terminals,
realtime start prompt tri-state + legacy handoff-prefix ignore,
notifications, thread/start client response); generic-note
modules stay 0, all 300 inventory modules stay Partial, census
verdicts advance 1,156 consistent / 2,263 blocked -> 1,201
consistent / 2,218 blocked (45 blocked -> consistent, 0 real
differences).
Deepening round 21 (protocol v2 core conversion, transport
routing/delivery): executable core<->wire conversions for the 23
v2/tests.rs entries blocked on core conversion/platform paths in
`codex_appserver_protocol_v2_core_conversion_semantics.ml`
(experimental marking reasons, foreign path-URI/native conversion,
elicitation schema primitives + core requests, media references,
moderation display normalization, dynamic-tool variants, guardian
actions, permission localization/macos rejection, model access
programs, background-terminal foreign cwds, undated voice item,
file environment without saved cwd), plus the transport.rs
outbound routing state machine in
`codex_appserver_transport_routing_delivery_semantics.ml`
(publish-once delivery policy, broadcast open token, exact-method
opt-outs, experimental gate, per-recipient approval stripping,
reserved progress slots, disconnect-on-full vs stdio wait,
broadcast recipient snapshot, embedded vs JSON registration
order) covering transport_tests.rs (17) and
message_processor_initialize_tests.rs registration cases (4);
generic-note modules stay 0, all 300 inventory modules stay
Partial, census verdicts advance 1,201 consistent / 2,218
blocked -> 1,245 consistent / 2,174 blocked (44 blocked ->
consistent, 0 real differences).
Deepening round 22 (outgoing notification goldens, experimental
derive, daemon client/output, request-serialization queue, fuzzy
search session): executable semantics in
`codex_appserver_outgoing_notification_serialization_semantics.ml`
(9 verify_* serialization goldens + typed response decoding),
`codex_appserver_experimental_api_derive_semantics.ml` (5 derive
shapes), `codex_appserver_daemon_client_output_semantics.ml`
(user-agent version parse, camelCase/untagged daemon outputs),
`codex_appserver_request_serialization_queue_semantics.ml`
(per-key drain scheduler, writer-barred shared reads, gate
shutdown discard, startup config shared reads) and
`codex_appserver_fuzzy_search_session_semantics.ml` (session
registry/reporter gates, blank cleared query, completion
re-arm, case-insensitive grapheme indices, score/path sort);
generic-note modules stay 0, all 300 inventory modules stay
Partial, census verdicts advance 1,245 consistent / 2,174
blocked -> 1,277 consistent / 2,142 blocked (32 blocked ->
consistent, 0 real differences).
Deepening round 23 (elicitation router, binding/catalog identity,
effective/trusted/daemon settings): executable semantics in
`codex_appserver_mcp_elicitation_router_semantics.ml`
(abandonment/backpressure/close-join/authority/user-verification
gate), `codex_appserver_mcp_binding_catalog_identity_semantics.ml`
(captured call authority, stale rejection, preparation-held
catalog authority, sandbox executable, catalog identity across
rebuild/materialization) and
`codex_appserver_mcp_effective_trusted_daemon_settings_semantics.ml`
(Apps headers, effective servers, EMA eligibility/status,
tool plugin context, trusted-access identity snapshot, daemon
settings load/save/telemetry); generic-note modules stay 0, all
300 inventory modules stay Partial, census verdicts advance
1,277 consistent / 2,142 blocked -> 1,320 consistent / 2,099
blocked (43 blocked -> consistent, 0 real differences).
Deepening round 24 (config manager service, credential
remapping): executable layer/origin/requirements/write-gate/
path-sensitive-merge/document-formatting/override semantics and
model-provider list/write editability in
`codex_appserver_config_manager_service_semantics.ml`, plus
credential-provider retained-definition/source-eviction/
restoration/ordered-persistence/`validate_remapping` semantics
in `codex_appserver_credential_provider_remapping_semantics.ml`,
covering 49 of the 50 blocked config_manager_service_tests.rs
entries (the macOS-only managed-preferences entry stays blocked
on platform); generic-note modules stay 0, all 300 inventory
modules stay Partial, census verdicts advance 1,320 consistent /
2,099 blocked -> 1,369 consistent / 2,050 blocked (49 blocked ->
consistent, 0 real differences).
Deepening round 25 (config RPC surface, experimental gate):
executable config-RPC + experimental-capability-gate semantics in
`codex_appserver_config_rpc_experimental_gate_semantics.ml`
covering the 37 blocked config_rpc.rs and 11 blocked
experimental_api.rs entries; generic-note modules stay 0, all 300
inventory modules stay Partial, census verdicts advance 1,369
consistent / 2,050 blocked -> 1,417 consistent / 2,002 blocked
(48 blocked -> consistent, 0 real differences).
Deepening round 26 (MCP connection manager): executable
normalization/widget-link, startup display/failure-reason,
elicitation policy/sender routing, connection identity and
reconciliation reuse/replace semantics in
`codex_appserver_mcp_connection_reconciliation_semantics.ml`,
covering 53 blocked connection_manager_tests.rs entries (live
connection/startup timing, catalog capture/broadcast and
credential-store entries in that file stay blocked);
generic-note modules stay 0, all 300 inventory modules stay
Partial, census verdicts advance 1,417 consistent / 2,002
blocked -> 1,470 consistent / 1,949 blocked (53 blocked ->
consistent, 0 real differences).
Deepening round 27 (plugin catalog listing): executable
marketplace source selection, plugin/list plan, catalog
config/context merge, remote catalog/featured caches, remote
marketplace construction, plugin/installed conflicts and summary
conversion in `codex_appserver_plugin_catalog_listing_semantics.ml`,
covering 52 blocked plugin_list.rs entries; generic-note modules
stay 0, all 300 inventory modules stay Partial, census verdicts
advance 1,470 consistent / 1,949 blocked -> 1,522 consistent /
1,897 blocked (52 blocked -> consistent, 0 real differences).
Deepening round 28 (plugin install/read): executable activation
policy, install source/plans, remote release validation and
download bounds, analytics classification and payload filtering,
apps-needing-auth, dual-surface/service-generated app-MCP
routing, MCP policy/requirements filtering, OAuth start/scope/
callback decisions and local/remote onboarding-skill selection in
`codex_appserver_plugin_install_read_semantics.ml`, covering 39
blocked plugin_install.rs entries (live cloud/cache write,
bundled-MCP follow-up and proxy OAuth stay blocked) and 17
blocked plugin_read.rs onboarding entries; generic-note modules
stay 0, all 300 inventory modules stay Partial, census verdicts
advance 1,522 consistent / 1,897 blocked -> 1,578 consistent /
1,841 blocked (56 blocked -> consistent, 0 real differences).
Deepening round 29 (account login/logout/refresh): executable
guard/notification/bedrock-login/browser-device/external-token/
refresh/logout/startup-stage decision core in
`codex_appserver_account_login_logout_refresh_semantics.ml`,
covering all 50 blocked account.rs entries (live login server,
token endpoint, credential store and enterprise IdP cleanup stay
behind the decisions); generic-note modules stay 0, all 300
inventory modules stay Partial, census verdicts advance 1,578
consistent / 1,841 blocked -> 1,628 consistent / 1,791 blocked
(50 blocked -> consistent, 0 real differences).
Deepening round 34 (thread resume/fork): executable decision
core for all 34 blocked thread_resume.rs and all 22 blocked
thread_fork.rs entries in
`codex_appserver_thread_resume_fork_semantics.ml` (external-goal
Daybreak selection, unmaterialized rejection, approvals-reviewer
and permission-profile/base restoration, token-usage replay
attribution, saved-provider admission, retained-prompt fork
preview, active-turn freeze, inheriting prediction fork incl.
unload-delay validation and MCP disablement); generic-note
modules stay 0, all 300 inventory modules stay Partial, census
verdicts advance 1,826 consistent / 1,593 blocked -> 1,882
consistent / 1,537 blocked (56 blocked -> consistent, 0 real
differences).
Deepening round 35 (turn input, client metadata): executable
decision core for all 34 blocked turn_start.rs and all 15
blocked client_metadata.rs entries in
`codex_appserver_turn_input_client_metadata_semantics.ml`
(additional-context validation/rendering/deferral selection,
scheduled-prompt records, tool-call metadata stripping, raw
usage amount + x-codex-exclude, personality override,
originator, direct-input rejection for v2 subagents, command
process-id/plugin attribution, client-metadata reserved-key
filtering, replacement/patch/dictation capture, child spawn
inheritance, lineage and workspace-kind inference); generic-note
modules stay 0, all 300 inventory modules stay Partial, census
verdicts advance 1,882 consistent / 1,537 blocked -> 1,931
consistent / 1,488 blocked (49 blocked -> consistent, 0 real
differences).
Deepening round 36 (thread sample/prediction, luna reserve):
executable decision core for all 29 blocked thread_sample.rs, all
12 blocked thread_sample_daybreak.rs and all 9 blocked
luna_reserve.rs entries in
`codex_appserver_thread_sample_prediction_semantics.ml` (admission/
idle/persistent-root/latest-turn guards, fork plan with ephemeral/
snapshot-note/auto-compaction/MCP-disable gates, model-override
locality + announcement, effort baseline + trailing
configuration_update, effort drop for unsupported model/provider,
parent-catalog pinning, inherited context/compaction/service-tier/
tool surface, in-progress capture with snapshot note and aborted
pending call, stop-hook skip, collect_response text/tool/delta/
usage/limit state machine, stream-error surfacing, timeout/cancel
+ child reclaim, daybreak program omission on every prediction
request, luna-reserve header eligibility + lightweight polling);
generic-note modules stay 0, all 300 inventory modules stay
Partial, census verdicts advance 1,931 consistent / 1,488 blocked
-> 1,981 consistent / 1,438 blocked (50 blocked -> consistent, 0
real differences).  Live fork/model/MCP/websocket/backend
execution stays behind these decisions.
Deepening round 37 (thread/turn settings, thread/turn metadata):
executable decision core for all 14 blocked
thread_settings_update.rs, all 12 blocked turn_settings_update.rs,
all 10 blocked thread_metadata_update.rs and all 10 blocked
thread_turn_metadata.rs entries in
`codex_appserver_thread_turn_settings_metadata_semantics.ml`
(tri-state list/service-tier patches with notify-on-change,
disabled-plugin fork-boundary restoration, cwd retargeting the
default environment, managed permission catalog admission,
session-profile preservation, turn-settings scope/unknown-field/
feature-gate/outcome mapping, git-info patch + origin
sanitization + clear-to-null, section pin/manual-order/recency
pagination, turn-metadata embedded paging/views/revert
visibility/tool-output summary); generic-note modules stay 0,
all 300 inventory modules stay Partial, census verdicts advance
1,981 consistent / 1,438 blocked -> 2,027 consistent / 1,392
blocked (46 blocked -> consistent, 0 real differences).  Live
core turn/sqlite/rollout/model execution stays behind these
decisions.
Deepening round 39 (mcp status/resource/resume): executable
decision core for 27 of 29 blocked mcp_server_status.rs and 21 of
22 blocked mcp_resource.rs entries in
`codex_appserver_mcp_status_resource_resume_semantics.ml` (detail/
inventory calls, connection reuse, page-only discovery, connector
filtering, desktop-socket and OAuth/CIMD gates, raw-name/origin/
auth/degraded row projection, config source, runtime replacement/
disconnect/dormant/fresh-server rules, same-named environment
selection, resource meta/target/reserved-key/protocol-error/
elicitation/thread gates, cloud-skills gate, resume revalidation
matrix); generic-note modules stay 0, all 300 inventory modules
stay Partial, census verdicts advance 2,076 consistent / 1,343
blocked -> 2,124 consistent / 1,295 blocked (48 blocked ->
consistent, 0 real differences).  The 3 live timing/concurrency
entries (independent startup durations, live-stdio metadata wait,
metadata/MCP during unrelated resume config load) stay blocked;
live MCP/OAuth/stdio/executor/model/rollout execution stays behind
these decisions.
Deepening round 40 (remote-control websocket/tracker/retry):
executable decision core for 28 of 29 blocked websocket.rs, all 9
blocked client_tracker.rs, all 5 blocked tests/retry_tests.rs, all
6 blocked websocket_retry_tests.rs, the blocked segment_tests.rs
invalid-response entry and both blocked server_api_tests.rs
retry-after entries in
`codex_appserver_remote_control_websocket_retry_semantics.ml`
(bounded outbound buffer ack cursors segmented/segmentless and
replay, per-stream contiguous seq, client chunk
completed-cursor/should-ignore/oversized/metadata/out-of-order
gates with replay-before-delivery, connect classification
explicit-404 replace vs generic-404 preserve vs 429/503
retry-after vs 401/403 token clear vs network-policy denial,
sqlite/ChatGPT-auth prepare gates, HTTP error detail formatting,
recovery revision marking, queued auth-change server delay,
controller fast-retry backoff doubling to the 30s cap with jitter
bounds and healthy reset, retry-after delta/HTTP-date parsing with
past-deadline discard and 30s jitter cap, writer ping/capacity and
reader pong/idle decisions, join-worker abort timeout, split
serialization-failure JSON-RPC error, tracker controller liveness,
legacy stream resolution, duplicate/initialize inbound decisions,
seq recording only after forwarding, detached connection-closed
forwarding vs timed transport events, outbound cancellation and
bookkeeping stream-reuse guard, expiry sweep); generic-note
modules stay 0, all 300 inventory modules stay Partial, census
verdicts advance 2,124 consistent / 1,295 blocked -> 2,175
consistent / 1,244 blocked (51 blocked -> consistent, 0 real
differences).  The invalid-custom-CA entry stays blocked on the
platform TLS stack; live websocket/HTTP/TLS, sqlite enrollment,
auth endpoints and real timers stay behind these decisions.
Deepening round 41 (remote-control enrollment/pairing/refresh;
appserver round40 dispatch): executable decision core for all 21
blocked remote_control/tests.rs, all 17 blocked
tests/pairing_tests.rs, 8 of 10 blocked websocket_refresh_tests.rs,
both blocked tests/clients_tests.rs and both blocked auth.rs
entries in `codex_appserver_remote_control_enrollment_pairing_semantics.ml`
(desired-state persisted/startup/resolve/replacement rules, enable
gates with durable-preference preservation, persistence commit
admission and committed-disable rejection, enrollment
reuse/persisted/replace selection with shutdown-cancellable network
enroll only, refresh requirement skew/expiry/next-refresh gates,
proactive-fallback vs required/explicit-deadline refresh failure,
shared retry deadline across pairing/status/websocket, http-mode
enroll/refresh-before-connect and 404/unauthorized/disconnect
steps, pairing auth-error/NotFound single-recovery attempts with
account-change/disable discard, pairing error kinds and
backend/decode/expiry context formats, client list/revoke
validation/query/401-recovery, runtime-auth origin/account/header
and auth-load reload decisions); generic-note modules stay 0, all
300 inventory modules stay Partial, census verdicts advance 2,175
consistent / 1,244 blocked -> 2,225 consistent / 1,194 blocked (50
blocked -> consistent, 0 real differences).  The 2 concurrent
handshake-overload timing entries stay blocked; live
websocket/HTTP, sqlite enrollment, auth endpoints and real timers
stay behind these decisions.
Deepening round 42 (client cloud connection/facade; appserver
round41 dispatch): executable decision core for all 25 blocked
cloud_backend/connection_tests.rs and 24 of 25 blocked lib.rs
entries in `codex_appserver_client_cloud_connection_semantics.ml`
(CLI cloud policy for the workspace selected at connect with
device-policy rejection, workload-grant ignoring and
client-transport change rejection, rejected-metadata loaded-thread
preservation with section feature-rejection codes, queued-archive
saved-login recheck and shutdown drain counts, failed-archive
loaded list tracking attachment not cached metadata, dropping
in-flight read/start unblocking the worker, failed replacement
keeping the old thread, voice snapshot parking, burst/retained
native reply retention, prepared-resume archived classification,
busy-selection budgets, parked selection restoring admission,
prepared handoff generation/settings reuse, reopen superseding
only earlier same-thread losses, policy preflight rejection,
accepted idle reconnect reporting changed login, idle release on
status alone, attachment status/inventory tracking, device model
defaults reload/catalog validation, initialize form capability,
session source, typed roundtrip/errors/sources, drop cancellation,
tiny-capacity and lossless-notification rules, remote platform
metadata, websocket/unix roundtrips, large-frame acceptance, auth
header, duplicate-id original waiter, notifications/backpressure
transcript preservation, server-request resolution including
during initialize, unknown-request rejection, disconnect and
lagged events, runtime-args forwarding, shutdown drain wait);
generic-note modules stay 0, all 300 inventory modules stay
Partial, census verdicts advance 2,225 consistent / 1,194 blocked
-> 2,274 consistent / 1,145 blocked (49 blocked -> consistent, 0
real differences).  The shutdown-promptness wall-clock entry stays
blocked; live cloud/in-process/websocket backends, auth files and
real timers stay behind these decisions.
Deepening round 43 (guardian evidence/goal; appserver round42
dispatch): executable decision core for all 24 blocked
guardian_v2.rs, all 17 blocked guardian_v2_history_tests.rs and
all 6 blocked guardian_goal_tests.rs entries in
`codex_appserver_guardian_evidence_goal_semantics.ml`
(resume-before-websocket-warmup handshake, classifier scope and
expected-review/strict-review counts with threshold 0.5,
sync-review fragment decision/escaping/truncation/forgery
containment, user-input answer invalidation with empty-answer
retention and hook visibility, root authorization propagation
incl. blocked/compaction cases and late-revocation denial,
trusted user-skill path evidence vs repository forgery and worker
inheritance, required-model cached-score rejection for skipped
exec, compaction checkpoint compatibility/requires-sync matrix,
empty-checkpoint fail-closed denial, retained-evidence and
oversized answer/instruction rules, rollout retained-context and
producer-hash shape, goal-origin authorization and user goal
history lines across loaded/unloaded resume); generic-note
modules stay 0, all 300 inventory modules stay Partial, census
verdicts advance 2,274 consistent / 1,145 blocked -> 2,321
consistent / 1,098 blocked (47 blocked -> consistent, 0 real
differences).  Live classifier/reviewer sessions, websocket
warmup, compaction/resume plumbing, MCP execution and goal
persistence stay behind these decisions.
Deepening round 44 (guardian sync/v3/stateful + permissions;
appserver round43 dispatch): executable decision core for all 13
blocked guardian_stateful_async_tests.rs, all 13 blocked
guardian_sync_session_tests.rs, all 16 blocked
guardian_v3_sync_tests.rs and all 13 blocked
request_permissions.rs entries in
`codex_appserver_guardian_sync_v3_permissions_semantics.ml`
(conversation-classifier approval matrix, v3 board routing with
revocation/reapproval/probe/reconsideration, shadow-intake restart
without history replay, recorded-review error matrix and
sequential no-execution batches, board-unavailable and
circuit-break reporting, managed reviewer reuse/fork/resume
lifecycle, inline strict delegate, allowlisted private history,
first-message routing, per-review evidence scoping, permission
grant scope capture across same-cell/step/background cells);
generic-note modules stay 0, all 300 inventory modules stay
Partial, census verdicts advance 2,321 consistent / 1,098 blocked
-> 2,376 consistent / 1,043 blocked (55 blocked -> consistent, 0
real differences).  Production deviation fixed:
thread/guardianReview load-thread-before-rootEvidence ordering and
internal_error wrapping.  Live classifier/reviewer sessions, board
database, MCP execution and sandbox enforcement stay behind these
decisions.
Deepening round 45 (mcp elicitation/tool, dynamic tools;
appserver round44 dispatch): executable decision core for all 23
blocked mcp_server_elicitation.rs, all 16 blocked mcp_tool.rs and
all 12 blocked dynamic_tools.rs entries in
`codex_appserver_mcp_elicitation_tool_dynamic_semantics.ml`
(standard/legacy-SEP1034/openai-form/openai-elicitation-form round
trips with capability advertisement and turn-starting-connection
capability, 16-case strict-auto-review matrix with spoofed/
disabled/forbidden/persistent decline, guardian action shape,
review/event/request counts and three-denial interrupt, parallel
approval replay, per-thread sandbox cwd, tool result and session
extension shapes, full-access elicitation gate, environment-refresh
survival, URL elicitation, oversized-argument truncation, mid-call
hint survival, isolated dynamic tools, goal-deferral tool search,
legacy normalization, hidden/invalid rejection, structured content
mapping, remote-media errors, code-mode wire decoding with dedup);
generic-note modules stay 0, all 300 inventory modules stay
Partial, census verdicts advance 2,376 consistent / 1,043 blocked
-> 2,427 consistent / 992 blocked (51 blocked -> consistent, 0 real
differences).  Production deviation fixed: mcpServer/tool/call now
loads the thread before server lookup (unknown threadId reports
thread-not-found first).  Live MCP servers, guardian reviewer
sessions, model turns, executor refresh and rollout persistence
stay behind these decisions.
Deepening round 46 (compaction, multi-agent developer instructions,
web search; appserver round45 dispatch): executable decision core
for all 19 blocked compaction.rs, all 19 blocked
multi_agent_v2_developer_instructions.rs and all 13 blocked
web_search.rs entries in
`codex_appserver_compaction_multi_agent_web_search_semantics.ml`
(prediction forks/failures, analytics error windows, auto/manual
compaction items and id rejection, 10-case spawn instruction
precedence, compacted-fork prefix, cold-resume authority and
paginated usage replay, search-MCP selection and direct-call
policy, standalone/literature round trip, next-turn permission
application); generic-note modules stay 0, all 300 inventory
modules stay Partial, census verdicts advance 2,427 consistent /
992 blocked -> 2,478 consistent / 941 blocked (51 blocked ->
consistent, 0 real differences).  Production deviation fixed:
thread/compact/start parses threadId before lookup (malformed id
reports invalid-thread-id, not thread-not-found).  Live model
turns, compaction execution, subagent sessions, search endpoints
and rollout persistence stay behind these decisions.
Deepening round 47 (command/exec, config server, fs; appserver
round46 dispatch): executable decision core for all 22 blocked
command_exec.rs, all 21 blocked config_server_tests.rs and all
7 blocked fs.rs entries in
`codex_appserver_command_exec_config_server_fs_semantics.ml`
(buffered/terminate/cap/streaming gates, pipe and tty sessions
with resize, connection-scoped process ids, apply_patch CRLF
preservation, permission-profile and managed deny-read gates,
selected network proxy, workspace-write home limits across
explicit/symlinked/configured roots, cwd project roots on local
and exec-server routes, bundle fetch-once startup under
required/default/local-pin policy, workspace-message sign-in
routing, discovery-failure recovery, login/logout and
restart/resume cache, saved cloud provider under strict
gateway, 6-case stdin-token startup matrix, fs/copy recursive/
descendant/symlink/special-file gates, fs/watch shapes);
generic-note modules stay 0, all 300 inventory modules stay
Partial, census verdicts advance 2,478 consistent / 941 blocked
-> 2,528 consistent / 891 blocked (50 blocked -> consistent, 0
real differences).  Production deviations fixed: fs/copy now
honors recursive, rejects descendant and standalone special
sources, preserves symlinks and ignores special files inside a
recursive tree (previously every source was copied as a regular
file); fs/watch now returns the path field.  Live
process/pty/sandbox/network-proxy execution, HTTPS bundle
endpoints, auth and kernel file watching stay behind these
decisions.
Deepening round 48 (thread unsubscribe/revert/read/inject/
read-state, remote thread store; appserver round47 dispatch):
executable decision core for all 13 blocked
thread_unsubscribe.rs, all 9 blocked thread_revert.rs, all 8
blocked thread_read.rs, all 7 blocked thread_inject_items.rs,
all 5 blocked thread_read_state.rs and all 7 blocked
remote_thread_store.rs entries in
`codex_appserver_thread_unsubscribe_revert_read_inject_semantics.ml`
(per-thread unload-delay override both directions, unsubscribe
status sequence, idle-unload gate with active-turn and
resubscribe cancellation, cached-status preservation, v2 child
idle eviction with queue-only mail and direct-resume rejection,
revert ephemeral/missing-turn rejection, kept-prefix truncation,
fork-cutoff and multi-agent-version preservation, active-turn
interrupt with settings restore, file-id/root-turn preservation
across restart and turns/list, 6-case provider-error table,
inject retention mapping, wake gate, input ordering,
configuration_update forgery rejection, delegation sender
metadata, read-state experimental gate/broadcast audience/
terminal receipts/revision conflicts/revert retirement,
non-local store section/attachment/attached gates, legacy
default vs paginated rejection, repeated-cursor internal error,
ephemeral read lookup skip, delete without local persistence,
cold-resume history recheck); generic-note modules stay 0, all
300 inventory modules stay Partial, census verdicts advance
2,528 consistent / 891 blocked -> 2,577 consistent / 842
blocked (49 blocked -> consistent, 0 real differences).
Production deviation fixed: thread/readState/update now honors
expectedRevision (stale writers get -32600 "read state changed"
with readStateConflict data and change nothing; previously the
receipt was silently overwritten).  Live listener timers, core
history truncation/injection, sqlite/rollout persistence, model
turns and the remote store stay behind these decisions.
Deepening round 49 (plugin/app catalog sync, plugin share,
marketplace upgrade, app list/read/installed, plugin uninstall;
appserver round48 dispatch): executable decision core for all
11 blocked plugin_list.rs, all 9 blocked plugin_share.rs, all 8
blocked marketplace_upgrade.rs, all 7 blocked app_list.rs, all
6 blocked app_read.rs, all 5 blocked app_installed.rs and all 5
blocked plugin_uninstall.rs entries in
`codex_appserver_plugin_app_catalog_sync_semantics.ml` (startup
bundle download without discovery or config entry, remote
bundle sync upgrade/remove/keep, force-refetch waiting on a
same-path local upgrade to 1.1.0, hook trust hashes on install
with disabled hooks staying disabled, trust-write failure
staying untrusted, pending-hook trust on sync in 3 cases with
no changed plugins or skills/changed, startup executor-hook
verification, modified hook listed during pending verification,
share feature gates with both features default on, save
validation order sharing-gate/remote-id/access-policy-on-create/
LISTED/workspace-target, access-policy forwarding, checkout
personal marketplace entry with non-share rejection and cleanup
on marketplace-update failure, updateTargets replace/publish,
delete empty response, marketplace upgrade all/named selection
with config preserved, first-list new-version-only installs,
automatic-upgrade git isolation in user-config and
invalid-config-fallback cases vs explicit-install preservation,
installed-revision reuse without private revision, app/list
both-lists loading order with directory updates after accessible
data, force-refetch cache patching and failure retention,
plugin apps for ChatGPT and external ChatGPT auth, app-only
tools accessible, app/read display names without MCP,
metadata-only refetch, fresh-cache failure retention, network
and account policy preservation, effective thread config,
installed tools-snapshot-only force refresh with failure
retention and thread/threadless live-tool updates, uninstall
plugin-id classification, detail-fetch failure before POST,
cache/config removal, analytics, detail-scope cache namespace,
cloud write when remote plugins enabled); generic-note modules
stay 0, all 300 inventory modules stay Partial, census verdicts
advance 2,577 consistent / 842 blocked -> 2,628 consistent /
791 blocked (51 blocked -> consistent, 0 real differences).
Production deviations fixed: plugin/uninstall now rejects ids
that are neither a parseable plugin@marketplace key nor a valid
remote plugin id with -32600 "invalid remote plugin id"
(previously any id silently succeeded); plugin/share/* now
validates in upstream order and, both sharing features
defaulting on, a valid request reaches the remote-service
ChatGPT-auth error instead of always reporting sharing
disabled/not enabled.  Live remote catalog, bundle install,
OAuth, git clone/upgrade, connector directory/cache and
filesystem mutation stay behind these decisions.
Deepening round 50 (daemon recovery, remote control, workspace
routing; appserver round49 dispatch): census verdicts advance
2,628 consistent / 791 blocked -> 2,679 consistent / 740
blocked (51 blocked -> consistent, 0 real differences; detail
in COVERAGE.md).
Deepening round 51 (gateway OAuth, model-list requirements,
analytics, workspace-routed web search; appserver round50
dispatch): executable decision core for all 14 blocked
gateway_oauth_tests.rs, all 6 blocked
message_processor_gateway_oauth_tests.rs, all 10 blocked
model_list_requirements_tests.rs, all 11 blocked analytics.rs,
all 7 blocked critical_path_analytics_tests.rs and all 3
blocked web_search_routing.rs entries in
`codex_appserver_gateway_model_analytics_semantics.ml`
(provider-status aggregation, read/login/cancel/logout gates,
file credentials, device refresh, sanitized failure,
matching-provider notification, legacy/explicit init table,
usage snapshot, restart/policy/exporter catalog gates,
requirements/auth-edit/warm-catalog/selection decisions,
unconfigured provider, native token counts, usage-limit and
guardian/collaborator analytics, exporter matrix, plugin
measurements, critical-path matrix, routed search redirect
bound); generic-note modules stay 0, all 300 inventory modules
stay Partial, census verdicts advance 2,679 consistent / 740
blocked -> 2,730 consistent / 689 blocked (51 blocked ->
consistent, 0 real differences).  Production deviations fixed:
model/list unconfigured modelProvider now rejects -32600 with
modelProviderNotConfigured data; gatewayOAuth/login without a
configured gateway now rejects instead of a null prompt.  Live
OAuth, credential stores, catalog endpoints, model turns,
analytics backends and TLS search stay behind these decisions.
Deepening round 52 (connection handling, transport, in-process,
logging; appserver round51 dispatch): executable decision core
for all 11 blocked connection_handling_websocket.rs, all 9
blocked connection_handling_websocket_unix.rs, all 8 blocked
connection_handling_stdio_tests.rs, all 7 blocked
unix_socket_tests.rs, all 10 blocked in_process.rs and all 10
blocked logging.rs entries in
`codex_appserver_connection_transport_logging_semantics.ml`
(per-connection routing, configWarning to requester,
capability/signed-bearer auth, disconnect guardian release,
idle unload cases, signal drain admission and automatic-turn
stop, stdio shutdown bounds and owned-process termination,
control-socket upgrade/locks/privacy/cleanup, in-process
capacity/router/flush/process-queue/shutdown decisions,
submission metadata, credential log exclusion, OTel helper
directories, SQLite log-metric quiescence, tool-call timing);
generic-note modules stay 0, all 300 inventory modules stay
Partial, census verdicts advance 2,730 consistent / 689 blocked
-> 2,785 consistent / 634 blocked (55 blocked -> consistent, 0
real differences).  Production deviations fixed: control
socket 101 upgrade now advertises the unfragmented-message cap
header; stdio SIGTERM/SIGINT now exits cleanly instead of
dying by the signal.  Live listeners, signal delivery, process
trees, SQLite log store, OTel collectors and model turns stay
behind these decisions.
Deepening round 53 (enterprise account, workspace switching,
rate limits, config-requirements login, cyber/daybreak,
remote-control auth; appserver round52 dispatch): executable
decision core for all 7 blocked account_enterprise_tests.rs, all
7 blocked account_workspace_switching.rs, all 7 blocked
rate_limits.rs, all 7 blocked config_requirements_login.rs, all
7 blocked cyber_access_program.rs, all 6 blocked
daybreak_access.rs and all 7 blocked remote_control_auth.rs
entries in `codex_appserver_account_enterprise_access_semantics.ml`
(logout persisted-workspace reload and policy-load failure,
enterprise login replacement/cancel/mismatch/storage/setup
decisions, grant-rejection classification, switch
rejected-before-exchange vs rollback table and SSO shape, saved
logins sharing a workspace, rate-limit snapshot/nudge/runtime-auth
mapping, effective allowedLoginMethods with running-policy
snapshot and invalid-entry rejection, cyber forwarding gates and
403 no-fallback, daybreak staging/metadata/fork and selected-root
entitlement provenance, relay owner identity and queued
pairing/revoke discard); generic-note modules stay 0, all 300
inventory modules stay Partial, census verdicts advance 2,785
consistent / 634 blocked -> 2,833 consistent / 586 blocked (48
blocked -> consistent, 0 real differences).  Production
deviations fixed: configRequirements/read no longer always
returns requirements:null and account/login/start now honors the
managed/forced login policy (snapshot at processors-context
creation, fresh invalid allowed_login_methods still errors);
thread daybreakEnabled is staged/flipped/fork-inherited/
session_meta-persisted instead of always null, with the upstream
ephemeral -32600 rejection.  Live OAuth, keyrings, discovery,
saved-login stores, usage backends, model turns, MCP servers and
the relay stay behind these decisions.
Deepening round 54 (code-mode host, selected capability stack,
experimental features, history notes, misalignment/safety
policy; appserver round53 dispatch): executable decision core
for all 12 blocked code_mode_host.rs, all 11 blocked
selected_capability_stack.rs, all 8 blocked
experimental_feature_list.rs, all 7 blocked
history_notes_extension.rs, all 6 blocked misalignment_policy.rs
and all 5 blocked safety_check_downgrade.rs entries in
`codex_appserver_capability_feature_policy_semantics.ml`
(structured host timing header, shared/prewarmed flag host, goal
block after repeated failures, explicit-mention MCP gate,
managed plugins disable, environment resume/reattach tracking,
enablement filter/precedence/retry, native-vs-bridge notes hint,
control-tool analytics, misalignment terminal error, safety
reroute/cyber/verification/moderation notifications);
generic-note modules stay 0, all 300 inventory modules stay
Partial, census verdicts advance 2,833 consistent / 586 blocked
-> 2,882 consistent / 537 blocked (49 blocked -> consistent, 0
real differences).  Production deviations fixed:
experimentalFeature/enablement/set now filters, validates config
before storing and returns the enablement map; runtime
enablement no longer overrides explicit user config and reaches
config/read; experimentalFeature/list honors threadId (unknown
rejects, trusted project config resolves); configRequirements/
read reports featureRequirements.  Live code-mode hosts,
executors, MCP servers, model turns, notes backends and
analytics exporters stay behind these decisions.
Deepening round 55 (mcp refresh, config reload/provider,
connection manager/pool, runtime bindings, startup waits,
apps startup, file params; appserver round54 dispatch):
executable decision core for all 8 blocked mcp_refresh.rs, all
5 blocked config_reload_tests.rs, all 5 blocked
config_manager_provider_tests.rs, all 8 blocked
connection_manager_tests.rs, all 7 blocked
connection_pool_tests.rs, all 7 blocked runtime.rs, all 3
blocked startup_wait_tests.rs, all 3 blocked
apps_startup_tests.rs and all 4 blocked file_params_tests.rs
entries in `codex_appserver_mcp_refresh_connection_semantics.ml`
(strict/best-effort bounded refresh with fail-closed keyring,
thread-override provider and independent requirements reload,
superseded policy stale/suspended, retained-provider checks,
mixed-authority decline, hard-refresh local catalog, concurrent
resolution, shared reconnect, broadcast/reconciliation rules,
lease release/cancel ordering, shared/callback startup,
publication gate and binding cache scoping, startup-wait span
outcomes without private detail, apps listing sharing/timeout/
cancel, file-param masking and optional fields); generic-note
modules stay 0, all 300 inventory modules stay Partial, census
verdicts advance 2,882 consistent / 537 blocked -> 2,932
consistent / 487 blocked (50 blocked -> consistent, 0 real
differences).  Production deviation fixed:
config/mcpServer/reload now rejects a malformed config.toml
with -32603 instead of always succeeding.  Live MCP servers,
thread runtimes, executors, OAuth and OTel exporters stay
behind these decisions.
Deepening round 56 (cloud client backend, daemon remote-control
client, managed install; appserver round55 dispatch):
executable decision core for all 9 blocked request_tests.rs, all
6 blocked cloud_tests.rs, all 5 blocked preview_tests.rs, all 3
blocked events_tests.rs, all 3 blocked realtime_closes_tests.rs,
all 3 blocked realtime_tests.rs, all 3 blocked
thread_title_tests.rs, all 8 blocked remote_control_client.rs,
6 of 7 blocked prepare_install_tests.rs (macOS bundle seed stays
blocked, platform arm) and all 5 blocked daemon lib.rs entries
in `codex_appserver_cloud_client_daemon_install_semantics.ml`
(cloud thread-list query validation and section sort, cloud
message tiers/exec-effort/admission/builtin mentions, queue
bypass and retained-backend ownership, shutdown/recovery
budgets, bounded preview scan with saved-login gate, transcript
receipt/unknown-status mapping, voice close lifecycle and
call-scoped stops, navigation park/unload, title backend URL
validation and structured request, enable connecting wait with
legacy no-params fallback and fixed pairing deadline, package
seed/prune/legacy/pin/explicit/broken-selection decisions,
daemon lifecycle migration/stop/restore/bootstrap/readiness);
generic-note modules stay 0, all 300 inventory modules stay
Partial, census verdicts advance 2,932 consistent / 487 blocked
-> 2,983 consistent / 436 blocked (51 blocked -> consistent, 0
real differences).  Production deviation fixed: the daemon
control client returned a connecting remoteControl/enable
response immediately instead of waiting up to 10s for
remoteControl/status/changed, and dumped the whole JSON-RPC
error object instead of the upstream "<method> failed:
<message>" / "<method> rejected legacy params" wording.  Live
cloud backends, sockets, keyrings, install filesystems and
model turns stay behind these decisions.
Deepening round 57 (feedback, strict config, schema fixtures,
frozen cloud skills, bedrock service tier, goal empty
responses, session end, turn cost; appserver round56
dispatch): executable decision core for all 7 blocked
feedback.rs, all 6 blocked strict_config.rs, all 6 blocked
schema_fixtures_tests.rs, all 6 blocked frozen_cloud_skills.rs,
all 6 blocked bedrock_service_tier_tests.rs, all 5 blocked
thread_goal_empty_responses.rs, all 5 blocked session_end.rs,
all 7 blocked turn_cost_worker_tests.rs and all 3 blocked
turn_cost_worker_runtime_auth_tests.rs entries in
`codex_appserver_feedback_config_schema_cost_semantics.ml`
(model-request share gate and posted shape, upload cap/release,
persisted evidence phases, local save never overwrites,
selected/materialized rollout and explicit images, ignored
field warnings without values, strict unknown field, relative
otel helper, managed auth fail-closed, fixture tree verdicts,
JSON canonicalization, precomputed stable/experimental split,
dynamic-tool branch, env writer gate, frozen snapshot layouts,
bedrock ultrafast advertisement with custom preservation, goal
no-activity breaker in every recovery shape, session-end
ordering, turn-cost probe/login/retry/sanitized logs/priced
telemetry and organization registration); generic-note modules
stay 0, all 300 inventory modules stay Partial, census
verdicts advance 2,983 consistent / 436 blocked -> 3,034
consistent / 385 blocked (51 blocked -> consistent, 0 real
differences).  Production deviation fixed: feedback/upload
never consulted feedback.enabled, so [feedback] enabled=false
still attempted the upload instead of rejecting with "sending
feedback is disabled by configuration" before the concurrency
permit (feedback/save stays allowed).  Live uploads, model
turns, hooks, SQLite stores, schema generation and cost
backends stay behind these decisions.
Deepening round 58 (environment, executor, plugin,
marketplace; appserver round57 dispatch): executable decision
core for all 2 blocked environment_add.rs, 1 blocked
environment_attach.rs, all 5 blocked environment_info.rs, 1
blocked environment_status.rs, all 4 blocked
selected_environment.rs, all 3 blocked auto_env.rs, all 3
blocked executor_mcp.rs, all 5 blocked executor_skills.rs,
all 5 blocked executor_skills_spawn_tests.rs, all 3 blocked
residency.rs, 1 blocked marketplace_add.rs, all 4 blocked
marketplace_remove.rs, all 3 blocked plugin_install.rs, all
3 blocked plugin_reconcile.rs, all 5 blocked
plugin_runtime_auth.rs, all 2 blocked plugin_search.rs and
all 2 blocked recommended_plugins.rs entries in
`codex_appserver_environment_executor_plugin_semantics.ml`
(connect timeout and exactly-once lifecycle notifications
without replay, info probing despite cached metadata with
x-request-id forwarding and wrapped executor errors, status
ready/pending/disconnected/unknown without recovery, child
attach inheritance, selected-environment metadata/instruction
source/model context/command actions, auto-env delay/helper/
explicit-config rejection, executor MCP policy discovery and
capability-downgrade credential boundary, selected plugin
MCP ownership, executor skill scenarios with reference
pagination and spawn inheritance across history modes,
managed residency header override on both transports,
marketplace add/remove config and snapshot rules, remote
install cache/cloud/OAuth-proxy/bundled-MCP decisions,
reconcile capability union/download/hook/failure rules,
runtime-auth proof shapes, plugin search local ranking/
stitching cap/api-key scopes, recommended-plugin first-turn
wait); generic-note modules stay 0, all 300 inventory modules
stay Partial, census verdicts advance 3,034 consistent / 385
blocked -> 3,086 consistent / 333 blocked (52 blocked ->
consistent, 0 real differences).  Production deviations
fixed: environment/add returned {environmentId} instead of
the empty EnvironmentAddResponse, environment/info answered
a fabricated local shell for unknown ids instead of -32600
"unknown environment id", and environment/status always
answered ready instead of unknown plus the same wording for
unconfigured ids.  Live executors, model turns, OAuth, bundle
downloads and plugin services stay behind these decisions.
Deepening round 59 (thread listener/lifecycle, turn interrupt,
bespoke review events, archive, fork multi-agent, attached
threads, review, shell command, sections, attachments, queue;
appserver round58 dispatch): executable decision core for all
8 blocked thread_listener_shutdown_tests.rs, all 4 blocked
message_processor_thread_lifecycle_tests.rs, all 4 blocked
turn_interrupt_tests.rs, all 4 blocked bespoke_event_handling.rs,
all 4 blocked thread_archive.rs, all 5 blocked
thread_fork_multi_agent_tests.rs, all 5 blocked
attached_thread_tests.rs, all 5 blocked review.rs, all 4
blocked thread_shell_command.rs, all 3 blocked
thread_sections.rs, all 3 blocked thread_attachments.rs and
all 3 blocked thread_queue.rs entries in
`codex_appserver_thread_listener_review_attachment_semantics.ml`
(subscription grace restart, cancelled-approval recipient,
canonical-id list-state sharing, listener shutdown release,
recovery-turn resume, revert interrupt settlement, disconnected
v2 child lifecycle, interrupt reply ordering, guardian review
wrapping, reasoning replay, permission grants, multi-turn
errors, subtree archive/unarchive, empty-cutoff fork version
preservation, attached recovery and filter conflicts, review
delivery cases, shell history/active-turn/timeout, section
moves/ordering/delete, attachment idempotence/broadcast order,
queue head start with daybreak programs); generic-note modules
stay 0, all 300 inventory modules stay Partial, census
verdicts advance 3,086 consistent / 333 blocked -> 3,138
consistent / 281 blocked (52 blocked -> consistent, 0 real
differences).  Production deviations fixed: thread/fork
accepted attachToSource combined with ephemeral or
deferGoalContinuation instead of rejecting with the upstream
wording before the paginated-parent check, and thread/list
accepted attachedToThreadId combined with parentThreadId or
ancestorThreadId instead of rejecting.  Live runtimes, model
turns, sqlite/rollout persistence, websocket broadcast and
shell execution stay behind these decisions.
Deepening round 60 (daemon, transport, process, runtime
surface; appserver round59 dispatch): executable decision
core for 2 blocked fs/unique_directory.rs, all 2 blocked
rollout_compress_tests.rs, all 2 blocked
daemon_shutdown_tests.rs, all 4 blocked stderr_log_tests.rs,
all 3 blocked managed_install_path_tests.rs, 1 blocked
update_policy_tests.rs, 1 blocked
thread_sample_cancel_context_tests.rs, 2 blocked
client_tool_catalog_tests.rs, all 2 blocked
websocket_compression_tests.rs, 1 blocked
connection_handling_websocket_compression_tests.rs, 1 blocked
thread_state.rs, 3 blocked process_exec.rs, all 2 blocked
event_mapping.rs, 1 blocked v2/config_tests.rs, all 3 blocked
main_tests.rs, all 4 blocked rpc_delay_tests.rs, 1 blocked
test_app_server_tests.rs, all 3 blocked
agent_message_board.rs, all 3 blocked attestation.rs, all 2
blocked auth_storage_originator_tests.rs, all 2 blocked
output_schema.rs, all 2 blocked plan_item.rs, all 2 blocked
request_user_input.rs, all 2 blocked server_diagnostics.rs
and all 2 blocked thread_loaded_list.rs entries in
`codex_appserver_runtime_surface_decision_semantics.ml`
(concurrent directory claims and permitted redirects,
rollout compression empty response and experimental gate,
pid-matched shutdown consumption, stderr log bounds/prune/
handoff/stalled worker, managed install discovery and stable
updater, managed update policy, sample-cancel matching,
catalog permits, websocket compression negotiation on three
listeners, listener shutdown order, process spawn/kill handle
rules, executor path convention and optional completion
count, null excludeOrigins, CLI overrides and code-mode host
validation, rpc delay deadlines, partial-message harness,
message-board namespace and delivery, attestation header,
auth storage originators, per-turn output schema, proposed
plan extraction, user-input blocking modes, diagnostics
gauges, loaded-list cursor pagination); generic-note modules
stay 0, all 300 inventory modules stay Partial, census
verdicts advance 3,138 consistent / 281 blocked -> 3,191
consistent / 228 blocked (53 blocked -> consistent, 0 real
differences).  Production deviations fixed:
fs/createUniqueDirectory omitted subdirectoriesCreated, never
created the requested subdirectories and used a timestamp
suffix after the numbered candidates instead of a UUID (claim
is now the atomic mkdir); thread/loaded/list ignored
cursor/limit pagination; rollout/compress demanded a thread
and answered a fabricated path shape instead of the empty
RolloutCompressResponse; server/diagnostics omitted the
core.threads.live gauge.  Live executors, daemon processes,
sockets, model turns, sqlite stores and websocket handshakes
stay behind these decisions; the non-UTF8 redirect, windows
daemon and macOS bundle entries stay blocked.
Deepening round 61 (requirements/policy, application network,
model provider/auto-review, external import, refresh/bootstrap/
storage, attestation/stderr, memory/rollout/recovery; appserver
round60 dispatch): executable decision core for all 3 blocked
config_requirements_application.rs, the blocked
config_requirements_desktop.rs, the blocked
config_requirements_browser_use_tests.rs, all 3 blocked
config_requirements_in_app_browser.rs, the blocked
config_requirements_exec_tests.rs, all 4 blocked
application_network_tests.rs, both blocked
application_network.rs, all 4 blocked
model_provider_enforcement_tests.rs, all 4 blocked
model_auto_review.rs, both blocked request_validation.rs,
both blocked permission_profile_list.rs, 2 blocked
external_agent_config.rs, the blocked
external_agent_import_sync.rs, the blocked
external_agent_memory_concurrency.rs, all 3 blocked
models_refresh_worker_tests.rs, both blocked
in_process_bootstrap_tests.rs, all 3 blocked
in_process_storage_tests.rs, both blocked lib_tests.rs, both
blocked attestation.rs, all 3 blocked stderr_logging_tests.rs,
the blocked current_time.rs, the blocked host_skills.rs, the
blocked memory_read.rs, the blocked rollout_migration.rs and
both blocked sqlite_recovery.rs entries in
`codex_appserver_requirements_policy_decision_semantics.ml`
(application/browser/import policy projection and validation,
managed exec tool surface, embedded policy publication order
and revocation, provider-conflict input blocking, protected
model auto-review forcing, legacy permissionProfile rejection,
project profile discovery, external import concurrency,
refresh/bootstrap/storage recovery, attestation envelope,
stderr sqlite completion, external-time gate, host-skill
refresh counts, memory version selection, rollout migration
context, sqlite recovery reporting); generic-note modules
stay 0, all 300 inventory modules stay Partial, census
verdicts advance 3,191 consistent / 228 blocked -> 3,243
consistent / 176 blocked (52 blocked -> consistent, 0 real
differences).  Production deviations fixed:
configRequirements/read omitted application, browserUse,
inAppBrowser, network, chatgptBaseUrl and autoReview fields
and accepted invalid application domains / import-policy
types; thread/start|resume|fork defaults ignored
[auto_review] required_on_models instead of forcing the
auto_review approvals reviewer (rejecting when guardian
approval is disabled).  Live model turns, sockets, sqlite
stores, filesystem watchers and cloud fetches stay behind
these decisions; windows/macOS platform entries stay blocked.
Deepening round 62 (workspace routing/tracing, remote
enrollment/pairing, plugin catalog/apps, account auth,
bedrock/gcp setup, rate-limit reset, routing cache,
turn-metadata cache, MCP runtime; appserver round61
dispatch): executable decision core for all 3 blocked
message_processor_workspace_routing_tests.rs, both blocked
message_processor_tracing_tests.rs, all 3 blocked enroll.rs,
the blocked runtime_auth_tests.rs, the blocked websocket.rs,
both blocked websocket_refresh_tests.rs, the blocked
stdio_tests.rs, the blocked plugin_metadata_refresh.rs, the
blocked plugin_manifest_cache.rs, the blocked plugin_read.rs,
both blocked installed_tests.rs, the blocked
plugin_config_tests.rs, all 6 blocked auth.rs, the blocked
account_gcp.rs, the blocked account_system_proxy_tests.rs,
both blocked account_thread_usage.rs, both blocked
bedrock_gov_cloud_tests.rs, both blocked bedrock_setup.rs,
all 4 blocked gcp_setup_tests.rs, all 3 blocked
rate_limit_reset_credits.rs, all 3 blocked
workspace_routing_tests.rs, all 3 blocked
turn_metadata/cache_tests.rs, the blocked
curated_mcp_sync.rs, the blocked mcp_event_stream.rs, the
blocked mcp_protocol_default.rs, both blocked
caller_metadata.rs and the blocked mcp_resource_origin.rs
entries in
`codex_appserver_account_mcp_runtime_decision_semantics.ml`
(background routing config-skip and account/read reload,
JSON-RPC span parenting, enrollment keying/clearing/parse
error, pairing overload, stdio file-read line, plugin
metadata/manifest/batch/installed decisions, escaping
symlink rejection, auth-status token export, provider
setup, consume validation, routing-cache reuse,
turn-metadata cache publication, curated/event/protocol
MCP refresh, caller-metadata reserved keys, widget origin);
generic-note modules stay 0, all 300 inventory modules stay
Partial, census verdicts advance 3,243 consistent / 176
blocked -> 3,295 consistent / 124 blocked (52 blocked ->
consistent, 0 real differences).  Production deviations
fixed: getAuthStatus/account/read always answered null auth
even after an apiKey login persisted auth.json (ignoring
includeToken and personal-access-token mode);
account/rateLimitResetCredit/consume accepted empty
idempotencyKey/creditId instead of rejecting -32600 before
the auth gate; mcpServer/resource/read rejected
connector_id/link_id/_codex_apps for every server while
accepting the actually-reserved threadId /
x-codex-turn-metadata / codex/connectionLease keys and
non-object _meta.  Live model turns, sockets, sqlite
stores, credential commands and cloud fetches stay behind
these decisions; windows/macOS platform entries stay
blocked.
Deepening round 63 (memory, thread status/name/search,
skills/hooks, config reload, replay, MCP status/resource/
runtime, steer, originator, summary, client facade,
feedback logs, mock config, clock tools; appserver round62
dispatch): executable decision core for both blocked
memory_reset.rs, the blocked thread_state.rs, both blocked
thread_status.rs, all 3 blocked skills_list.rs, all 4
blocked hooks_list.rs, all 3 blocked config_processor.rs,
the blocked thread_replay_tests.rs, both blocked
mcp_server_status.rs, the blocked mcp_resource.rs, both
blocked turn_steer.rs, the blocked thread_list.rs, all 3
blocked conversation_summary.rs, both blocked
thread_memory_mode_set.rs, the blocked
thread_name_persistence.rs, both blocked
thread_name_websocket.rs, both blocked
thread_search_streaming_tests.rs, all 3 blocked
thread_start.rs, the blocked submission_tests.rs, the
blocked lib.rs, the blocked server_request_tests.rs, both
blocked progress_tests.rs, the blocked reply_tests.rs, the
blocked remote_compression.rs, the blocked task_progress.rs,
the blocked auth_changes_tests.rs, the blocked
auth_tests.rs, the blocked network_policy_tests.rs, the
blocked apps_tool_refresh_tests.rs, the blocked
runtime_shared_connection_tests.rs, the blocked
feedback_log_snapshot_tests.rs, both blocked config_tests.rs
and the blocked sleep.rs entries in
`codex_appserver_live_thread_client_runtime_decision_semantics.ml`
(memory reset/status readiness, withdrawn prompt replay,
status opt-out, skills/hooks refresh and trust, config
reload denial and feature-sync scopes, stalled replay
replacement, MCP status waiting and startup durations,
unrelated-resume non-blocking, steer context/analytics,
originator preservation, summary variants, memory-mode and
name persistence/broadcast, streaming search dedup/cancel
ownership, cloud bundle relogin error, initialized
analytics, cloud submission preflight, prompt shutdown,
reply/progress coalescing, compression negotiation, task
progress item stability, auth notifications, deferred
runtime auth, network-policy meta, stale apps refresh,
forced shared-connection refresh, feedback flush/query
failures, mock config composition, clock control-tool
analytics); generic-note modules stay 0, all 300 inventory
modules stay Partial, census verdicts advance 3,295
consistent / 124 blocked -> 3,347 consistent / 72 blocked
(52 blocked -> consistent, 0 real differences).  Production
deviations fixed: memory/reset was a no-op and
memory/status always answered 0/false instead of clearing
both memory roots (without creating them) and reporting
fresh profiles v2-ready with the 1..4096 minimum gate;
thread/search read a query field instead of the required
searchTerm, never trimmed/validated it and ignored
archived/limit/sortDirection; getConversationSummary read
threadId instead of conversationId, had no rolloutPath
variant and answered integer timestamps with an empty
path.  Live model turns, sockets, sqlite stores, filesystem
watchers and cloud fetches stay behind these decisions;
windows/macOS platform entries stay blocked.
Deepening round 64 (process drain, otel/cost, guardian audio,
realtime timeline/transcript/voice backend, user
verification, schema generator, thread
environments/resume/unload, view image, prompt prefix, fs
unique directory; appserver round63 dispatch): executable
decision core for 3 blocked process_exec_processor_tests.rs,
the blocked command_exec.rs, both blocked otel.rs, all 4
blocked dynamic_tool_audio_tests.rs, 3 blocked
realtime_conversation.rs, all 3 blocked
realtime_transcript_tests.rs, all 5 blocked
realtime_voice_backend_tests.rs, both blocked
user_verification.rs, the blocked user_verification_mcp.rs,
the blocked user_verification_activation_tests.rs, both
blocked user_verification_cancel_context_tests.rs, all 3
blocked user_verification_cancel_tests.rs, 4 blocked
user_verification_ownership_tests.rs, both blocked
user_verification_rpc_tests.rs, both blocked
user_verification_tests.rs, the blocked schema_generator.rs,
the blocked thread_resume_account_tests.rs, the blocked
turn_cost_otel.rs, the blocked prompt_prefix.rs, the blocked
prompt_prefix/resume_tests.rs, both blocked
thread_environments.rs, the blocked
thread_resume_network_tests.rs, the blocked thread_unload.rs,
both blocked view_image.rs and the blocked
fs/unique_directory.rs entries in
`codex_appserver_live_verification_realtime_telemetry_decision_semantics.ml`
(shared drain grace, collector reload, transcript gating,
steering seal, handoff reconciliation, observer routing,
verification eligibility/cancel/ownership/lifecycle,
environment selection, proxy grants, unload, prefix
retention, redirect boundary); generic-note modules stay 0,
all 300 inventory modules stay Partial, census verdicts
advance 3,347 consistent / 72 blocked -> 3,397 consistent /
22 blocked (50 blocked -> consistent, 0 real differences).
Production deviations fixed: userVerification
status/error/verify/cancel shapes, voice-backend observer
gate ordering, thread environment selection projection,
fs/createUniqueDirectory validation and redirect boundary.
Live model turns, sockets, native prompts, OTLP collectors
and sidebands stay behind these decisions; the remaining
22 blocked entries are windows/macOS platform arms.
Deepening round 65 (platform-arm audit; appserver round64
dispatch): audited the last 22 blocked entries against their
upstream cfg gates in
`codex_appserver_platform_arm_decision_semantics.ml`.  Eight
were not platform-blocked and converted (startup MXC
preference parent + 3 cases, setup completion, relative-cwd
rejection, non-streaming windows-sandbox exec under
cfg(not(windows)), provisioned bundle seeding under
cfg(unix))); fourteen genuine native windows/macOS arms stay
blocked with decision cores transcribed (daemon job/handle
semantics, junction publish/select, console exit drain,
managed-preferences home expansion, sandbox log attachment,
permission validation before provisioning) and per-arm
rescan criteria in the verdict registry.  Generic-note
modules stay 0, all 300 inventory modules stay Partial,
census verdicts advance 3,397 consistent / 22 blocked ->
3,405 consistent / 14 blocked (8 blocked -> consistent, 0
real differences).  Production deviation fixed:
windowsSandbox/setupStart accepted relative/tilde cwd
instead of rejecting -32600 before acknowledgement.
Deepening round 66 (blocked-arm re-audit + wiring layer;
appserver round65 dispatch): re-audited the 14 blocked
entries against upstream cfg provenance, including transitive
module inclusion (daemon windows backend and prepare-install
windows are gated only through their parent cfg(windows)
modules; the publish-retry test carries no cfg of its own;
the macOS managed-preferences layer is inert off macOS in the
loader).  All 14 stay blocked (13 windows / 1 macOS), none
fake-converted; per-arm cfg gate and rescan criteria are
registered in
`codex_appserver_native_arm_wiring_semantics.ml` and the
verdict-registry basis strings corrected per arm (the
prepare-install pair previously carried daemon job/handle
wording).  Next layer (wiring reachability / negative
probes): five production arms answered an unconditional empty
success while their decision cores sat unwired --
skills/config/write, modelProvider/config/write,
modelProvider/default/set, account/logout and
thread/approveGuardianDeniedAction.  All five now run
fail-closed in codex_processors.ml (exactly-one skill
selector with -32602/-32600 split and [[skills.config]]
upsert/remove persistence; provider patch validation,
custom-id allocation, requirements gate and summary shapes;
unknown-provider default rejection; logout credential
removal, external-auth clear, bedrock-default clear,
host-owned workload-identity refusal and account/updated
after the response; guardian event decode before thread
load).  Resident negative probes in codex_selftest.ml.
Generic-note modules stay 0, all 300 inventory modules stay
Partial, census verdicts unchanged 3,405 consistent / 14
blocked (0 conversions, 0 real differences).  Live model
turns, sockets, keyring/enterprise grants and native
windows/macOS arms stay behind these decisions.
Deepening round 67 (blocked-arm re-audit + fs production
wiring; appserver round66 dispatch): re-audited the 14
blocked entries against upstream cfg provenance; all stay
blocked (13 windows / 1 macOS), none fake-converted,
rescan criteria unchanged in the verdict registry (basis
deepening66+67).  Next wiring layer: the fs/* production
arms in
`codex_appserver_fs_production_wiring_semantics.ml` --
AbsolutePathBuf relative/tilde rejection, createDirectory
recursive default + error propagation, remove
recursive/force defaults with symlink unlink (never target
tree), writeFile strict base64 before touching the file,
getMetadata followed-metadata + sizeBytes + broken-link
error, readDirectory symlink resolution with broken links
omitted, watch watchId required/duplicate rejection/{path}
response, unwatch watchId required but idempotent.  Wired
fail-closed in codex_processors.ml with resident negative
probes.  Generic-note modules stay 0, all 300 inventory
modules stay Partial, census verdicts unchanged 3,405
consistent / 14 blocked (0 conversions, 0 real
differences).  Live fs/changed watcher delivery and native
windows/macOS arms stay behind these decisions.
Deepening round 68 (blocked-arm re-audit + thread-attachment
production wiring; appserver round67 dispatch): re-audited
the 14 blocked entries per arm against upstream cfg
provenance; all stay blocked (13 windows / 1 macOS), none
fake-converted, rescan criteria unchanged in the verdict
registry (basis deepening66+67+68).  Next wiring layer: the
thread/attachment/* production arms in
`codex_appserver_thread_attachment_production_wiring_semantics.ml`
-- identity/payload validation order, existing-row outcome
without broadcast, 100-per-thread cap, (createdAt, id)
keyset list pagination with foreign-cursor rejection and
empty unknown-thread page, owner listing with archived
tri-state filter and bound JSON cursor, exact-row remove
with deleted broadcast after the response; plus
skills/extraRoots/set relative-root rejection -32600.
Wired fail-closed in codex_processors.ml with resident
negative probes.  Generic-note modules stay 0, all 300
inventory modules stay Partial, census verdicts unchanged
3,405 consistent / 14 blocked (0 conversions, 0 real
differences).  Live SQLite persistence, fork-time
attachment copying and native windows/macOS arms stay
behind these decisions.
Deepening round 69 (blocked-arm re-audit + thread-section
production wiring; appserver round68 dispatch): re-audited
the 14 blocked entries per arm against upstream cfg
provenance; all stay blocked (13 windows / 1 macOS), none
fake-converted, rescan criteria unchanged in the verdict
registry (basis deepening66+67+68+69).  Next wiring layer:
the threadSection/* production arms in
`codex_appserver_thread_section_production_wiring_semantics.ml`
-- pinned section seeded, identifier-order list paging with
limit clamp and cursor/nextCursor, create trim + empty-name
and appearance-cap rejection, update validation order with
{section} response and appearance tri-state plus member
rename, delete pinned/unknown rejection with member
unassignment; plus thread/section/move before-thread guards
(self / outside-section) with no broadcast on rejection.
Wired fail-closed in codex_processors.ml with resident
negative probes.  Generic-note modules stay 0, all 300
inventory modules stay Partial, census verdicts unchanged
3,405 consistent / 14 blocked (0 conversions, 0 real
differences).  Live SQLite persistence, in-section position
ordering and native windows/macOS arms stay behind these
decisions.
Deepening round 70 (blocked-arm re-audit + project
production wiring; appserver round69 dispatch): re-audited
the 14 blocked entries per arm against upstream cfg
provenance; all stay blocked (13 windows / 1 macOS), none
fake-converted, rescan criteria unchanged in the verdict
registry (basis deepening66+67+68+69+70).  Next wiring
layer: the project/* production arms in
`codex_appserver_project_production_wiring_semantics.ml`
-- list sort defaults (position asc / recencyAt desc,
empty last) with limit clamp, bound cursor formats
(legacy position|uuid, v1 key/direction/value/uuid) and
malformed/mismatched cursor rejection, member recencyAt;
create/import validation order (idempotency key,
duplicate thread ids, name, roots) with relative/tilde,
duplicate and duplicate-resolved root rejection, import
thread existence/assignment/broadcasts and deleted-key
tombstone; update validation before lookup with
change-only notification; move reorder with self/unknown
anchor rejection and silent no-op; delete member
unassignment with active-thread null broadcasts; plus
thread/metadata/update projectId tri-state assignment
("" clears) with change broadcast and thread_json
projectId.  Wired fail-closed in codex_processors.ml /
codex_thread_store.ml with resident negative probes.
Generic-note modules stay 0, all 300 inventory modules
stay Partial, census verdicts unchanged 3,405 consistent
/ 14 blocked (0 conversions, 0 real differences).  Live
SQLite persistence, fork-time project inheritance and
native windows/macOS arms stay behind these decisions.
Deepening round 71 (blocked-arm re-audit + environment
production wiring; appserver round70 dispatch): re-audited
the 14 blocked entries per arm against upstream cfg
provenance; all stay blocked (13 windows / 1 macOS), none
fake-converted, rescan criteria unchanged in the verdict
registry (basis deepening66+67+68+69+70+71).  Next wiring
layer: the environment/{add,info,status} and
thread/environment/attach production arms in
`codex_appserver_environment_production_wiring_semantics.ml`
-- add required-field decode, empty/reserved-local id
rejection, blank/"none" execServerUrl rejection, trusted
bearer/request-id headers gated to wss:// or loopback with
header-value validation, connectTimeoutMs u64 and
skills.required shape checks, rejected adds registering
nothing and never clobbering; info/status missing-id
rejection with remote status pending until the executor
answers (local ready, unknown unchanged); attach four-field
decode, cwd absolute-syntax/8 KiB/registered-id resolution
and active-turn requirement.  Wired fail-closed in
codex_processors.ml with resident negative probes.
Generic-note modules stay 0, all 300 inventory modules
stay Partial, census verdicts unchanged 3,405 consistent
/ 14 blocked (0 conversions, 0 real differences).  Live
executor connections, capability-root selection and native
windows/macOS arms stay behind these decisions.
Deepening round 72 (blocked-arm re-audit + catalog list
production wiring; appserver round71 dispatch): re-audited
the 14 blocked entries per arm against upstream cfg
provenance; all stay blocked (13 windows / 1 macOS), none
fake-converted, rescan criteria unchanged in the verdict
registry (basis deepening66+67+68+69+70+71+72).  Next wiring
layer: the catalog list production arms in
`codex_appserver_catalog_list_production_wiring_semantics.ml`
-- permissionProfile/list cursor/limit pagination with
invalid/over-total cursor rejection and nextCursor minting;
plugin/search required searchTerm, scope enum,
AbsolutePathBuf cwds and clamped u32 limit; plugin/list and
plugin/installed relative-cwd, marketplaceKinds and
forceRefetch decode; app/list and app/installed thread load
before the apps gate (unknown rejects), app/list cursor
pagination after the gate, app/installed {apps} shape;
hooks/list threadId/cwds exclusivity with thread load;
skills/hooks cwds and forceReload decode.  Wired fail-closed
in codex_processors.ml with resident negative probes.
Generic-note modules stay 0, all 300 inventory modules stay
Partial, census verdicts unchanged 3,405 consistent / 14
blocked (0 conversions, 0 real differences).  Live
marketplace/app/hook catalogs, permissionProfile cwd config
layers, remote plugin search and native windows/macOS arms
stay behind these decisions.
Deepening round 73 (blocked-arm re-audit + thread content/
command production wiring; appserver round72 dispatch):
re-audited the 14 blocked entries per arm against upstream
cfg provenance; all stay blocked (13 windows / 1 macOS),
none fake-converted, rescan criteria unchanged in the
verdict registry (basis deepening66+67+68+69+70+71+72+73).
Next wiring layer: the thread content/command production
arms in
`codex_appserver_thread_content_production_wiring_semantics.ml`
-- thread/searchOccurrences required fields, blank-term
rejection, limit clamp 1..=250 and visible-message
occurrences with UTF-16 ranges; thread/items/read itemIds
1..=100 before id parse with {data} entry shape;
thread/images/read required index with {url}/{result} or
"image is unavailable"; thread/inject_items response-item
parse, remote-image rejection and direct-input gate;
thread/shellCommand trim/empty and negative-timeout
rejection before load; search cancel required requestId;
backgroundTerminals/list i32 cursor after load;
loaded/list UUID cursor and u32 limit decode;
metadata/list required threadId with
{data,nextCursor,unavailableTurnIds} shape.  Wired
fail-closed in codex_processors.ml with resident negative
probes.  Generic-note modules stay 0, all 300 inventory
modules stay Partial, census verdicts unchanged 3,405
consistent / 14 blocked (0 conversions, 0 real
differences).  Live SQLite item/metadata stores, image
hydration, core shell/inject execution and native
windows/macOS arms stay behind these decisions.
Deepening round 74 (blocked-arm re-audit + search/git/
mcp-status/config-write production wiring; appserver
round73 dispatch): re-audited the 14 blocked entries per
arm against upstream cfg provenance; all stay blocked (13
windows / 1 macOS), none fake-converted, rescan criteria
unchanged in the verdict registry (basis
deepening66+67+68+69+70+71+72+73+74).  Next wiring layer:
the search/git/mcp-status/config-write production arms in
`codex_appserver_search_git_mcp_status_production_wiring_semantics.ml`
-- fuzzyFileSearch required query/roots with empty-query
no-files, sessionStart empty-sessionId rejection,
sessionUpdate unknown-session rejection with no
notification, sessionStop required id; gitDiffToRemote
required cwd with closest-remote-sha diff incl. untracked
files and failure rejection instead of empty sha/diff;
mcpServerStatus/list thread load, environmentId gate,
usize cursor with over-total rejection and limit clamp;
config write per-edit decode with the runtime override
recorded only after a successful apply; event stream
stop required subscriptionId.  Wired fail-closed in
codex_processors.ml with resident negative probes.
Generic-note modules stay 0, all 300 inventory modules
stay Partial, census verdicts unchanged 3,405 consistent
/ 14 blocked (0 conversions, 0 real differences).  Live
file-search indexing, git timeouts/fsmonitor, MCP
discovery, config reload fan-out and native windows/macOS
arms stay behind these decisions.
Deepening round 75 (blocked-arm re-audit + provider catalog
production wiring; appserver round74 dispatch): re-audited
the 14 blocked entries per arm against upstream cfg
provenance; all stay blocked (13 windows / 1 macOS), none
fake-converted, rescan criteria unchanged in the verdict
registry (basis deepening66+67+68+69+70+71+72+73+74+75).
Next wiring layer: the provider catalog production arms in
`codex_appserver_provider_catalog_production_wiring_semantics.ml`
-- modelProvider/list configured ids (OSS built-ins excluded)
plus openai with requirements filter and sorted order,
default pin > config > session, canChangeDefault, summary
canEdit (builtin/bedrock-auth/requirements gates), openai
baseUrl from openai_base_url, external-auth detection
(credential URL, header tables, reserved names) with
credential URLs never displayed, malformed config rejection;
modelProvider/capabilities/read effective-provider
capabilities (bedrock image off, web mantle-only, gcp both
off); strict decode for skills/extraRoots/set,
experimentalFeature/list and enablement/set (missing or
wrong-typed entries reject instead of silent drops or empty
success, no skills/changed broadcast on rejection).  Wired
fail-closed in codex_processors.ml with resident negative
probes.  Generic-note modules stay 0, all 300 inventory
modules stay Partial, census verdicts unchanged 3,405
consistent / 14 blocked (0 conversions, 0 real
differences).  Live config layer stack (project/managed
layers), provider auth backends and native windows/macOS
arms stay behind these decisions.
Deepening round 76 (blocked-arm re-audit + review/feedback/
memory production wiring; appserver round75 dispatch):
re-audited the 14 blocked entries per arm against upstream
cfg provenance; all stay blocked (13 windows / 1 macOS),
none fake-converted, rescan criteria unchanged in the
verdict registry (basis deepening66+67+68+69+70+71+72+73+74
+75+76).  Next wiring layer: the review/feedback/memory
production arms in
`codex_appserver_review_feedback_memory_production_wiring_semantics.ml`
-- feedback/save and feedback/upload flattened FeedbackParams
strict decode (required classification, Option reason/
threadId, defaulted includeLogs rejecting null/wrong type,
extraLogFiles/tags entries no longer filter_map-dropped,
modelRequestShare required userId/chatgptAccountId, no
archive written on rejection); review/start threadId/target/
delivery decode before thread load with delivery inline-only
(unknown variants reject instead of starting a turn);
memory/status minConsolidatedThreads Option<u32> strict;
thread/timeline/list cursor/limit strict; thread/revert
beforeTurnId required decode before load and guards;
thread/backgroundTerminals/clean threadId required String.
Wired fail-closed in codex_processors.ml and
codex_appserver_account_marketplace_processors.ml with
resident negative probes.  Generic-note modules stay 0, all
300 inventory modules stay Partial, census verdicts
unchanged 3,405 consistent / 14 blocked (0 conversions, 0
real differences).  Live feedback upload network, review
core execution, memory consolidation store and native
windows/macOS arms stay behind these decisions.
Deepening round 77 (blocked-arm re-audit + command/process
production wiring; appserver round76 dispatch): re-audited
the 14 blocked entries per arm against upstream cfg
provenance; all stay blocked (13 windows / 1 macOS), none
fake-converted, rescan criteria unchanged in the verdict
registry (basis deepening66+...+77).  Next wiring layer:
the command/exec and process/* production arms in
`codex_appserver_command_process_production_wiring_semantics.ml`
-- strict argv (non-string entries reject instead of
filter_map-truncating the executed command), processId /
processHandle required-field decode (process/spawn no
longer invents a handle, answers {} and rejects duplicate
handles and relative cwd; write/kill/resize read
processHandle with the upstream no-active wording),
defaulted-bool / usize / i64 / double-option cap+timeout /
env-map / u16-size strict decode, upstream validation
order (empty command, sandbox+permission, size-tty,
cap/timeout combinations, timeout sign), cwd resolved
against the server cwd with nonexistent cwd rejecting
instead of running in the server cwd, env set/null-unset
actually applied at spawn, strict base64 delta with the
delta/close requirement and stdin-streaming gate before
session lookup, resize size conversion before lookup.
Wired fail-closed in codex_processors.ml with resident
negative probes.  Generic-note modules stay 0, all 300
inventory modules stay Partial, census verdicts unchanged
3,405 consistent / 14 blocked (0 conversions, 0 real
differences).  Timeout enforcement, PTY allocation,
sandbox/permission-profile resolution, non-inheritable
env stripping and native windows/macOS arms stay behind
these decisions.
Deepening round 78 (blocked-arm re-audit + thread
queue/goal/name and mcp resource/event production wiring;
appserver round77 dispatch): re-audited the 14 blocked
entries per arm against upstream cfg provenance; all stay
blocked (13 windows / 1 macOS), none fake-converted, rescan
criteria unchanged in the verdict registry (basis
deepening66+...+78).  Next wiring layer: the thread
queue/goal/name and mcp resource/event production arms in
`codex_appserver_thread_queue_goal_mcp_production_wiring_semantics.ml`
-- queue add/update strict UserInput decode (unknown
variants and wrong-typed fields reject, remote image URLs
before thread lookup, empty-content and 1<<20 text-cap
gates after it, responsesapiClientMetadata strict and
echoed, update metadata merge), list cursor/limit u32
strict, delete/update/reorder required ids with reorder
exactly-once, start honoring queuedSubmissionId selection
with queue-empty/unknown wording; goal/set status/origin
enums, objective string, tokenBudget double-option i64
with positivity and no-goal-no-objective rejection,
goal/clear origin decode; name/set decode + id parse +
normalize before load; mcpServer/resource/read strict
optional fields and target shape with upstream gate order
(origin/environment, reserved _meta, target, thread load);
mcpServer/event/stream/start required name/arguments with
hosted/parse/duplicate/limit before load.  Wired
fail-closed in codex_processors.ml / codex_thread_store.ml
with resident negative probes.  Generic-note modules stay
0, all 300 inventory modules stay Partial, census verdicts
unchanged 3,405 consistent / 14 blocked (0 conversions, 0
real differences).  Live queue persistence/attachment
staging, goal runtime/max-budget config, hosted-apps
routing/event forwarding and native windows/macOS arms
stay behind these decisions.
Deepening round 79 (blocked-arm re-audit + marketplace /
plugin-share / app-read / remote-control / external-agent
migration / sample-cancel production wiring; appserver
round78 dispatch): re-audited the 14 blocked entries per arm
against upstream cfg provenance; all stay blocked (13
windows / 1 macOS), none fake-converted, rescan criteria
unchanged in the verdict registry (basis
deepening66+...+79).  Next wiring layer: the marketplace,
plugin-share, app-read, remote-control, external-agent
migration and sample-cancel production arms in
`codex_appserver_marketplace_share_remote_migration_production_wiring_semantics.ml`
-- marketplace/add strict source/refName/sparsePaths,
remove validate_plugin_segment with the installed root and
user-config section actually removed and unknown names
rejecting "not configured or installed", upgrade named
non-Git marketplace rejection with configured-Git selection;
plugin/reconcile reason decode; plugin/share/save required
absolute pluginPath with discoverability/share-target enum
decode, updateTargets required discoverability/targets,
checkout/delete missing-id decode; app/read required
appIds string array with the raw 100 cap, thread load and
dedupe; remoteControl ephemeral/manualCode defaulted-bool,
client/list+revoke required fields with u32 limit and
asc|desc order, pairing/status code decode, all before the
requirements/unavailable gates; externalAgentConfig detect
includeHome/cwds/u32 caps, import required migrationItems
with itemType/details decode writing no history or
completion on rejection, recordHistory strict results
writing nothing on rejection; thread/sample/cancel required
RequestId with deny-unknown-fields.  Wired fail-closed in
codex_appserver_account_marketplace_processors.ml with
resident negative probes.  Generic-note modules stay 0, all
300 inventory modules stay Partial, census verdicts
unchanged 3,405 consistent / 14 blocked (0 conversions, 0
real differences).  Live git marketplace upgrade, remote
share service, connector metadata, remote-control transport,
migration execution and native windows/macOS arms stay
behind these decisions.
Deepening round 80 (blocked-arm re-audit + account / plugin /
mcp-oauth / windows-setup / thread sample-prediction-guardian-
plan production wiring; appserver round79 dispatch):
re-audited the 14 blocked entries per arm against upstream
cfg provenance; all stay blocked (13 windows / 1 macOS), none
fake-converted, rescan criteria unchanged in the verdict
registry (basis deepening66+...+80).  Next wiring layer: the
account/plugin/mcp-oauth/windows-setup/thread arms in
`codex_appserver_account_plugin_thread_production_wiring_semantics.ml`
-- plugin read/install exactly-one marketplace with absolute
path and required pluginName (installAttemptId strict),
skill/read required remotePluginId, uninstall strict id;
gatewayOAuth read/login strict modelProvider/target/deviceAuth,
bedrock tagged setup with providerId, gcp credentialFile
wrong-type no longer clearing the override; login cancel,
accountSession list/add/switch, rateLimits/usage/voice
decode before the auth gate, consume wrong-typed creditId
rejecting instead of redeeming an arbitrary credit, nudge
required creditType enum; mcp oauth registration/scopes/
timeout strict, windows setup mode/cwd strict with no
started acknowledgement on rejection; thread/sample strict
bools/metadata, prediction decode then upstream
method-not-found instead of a fabricated payload,
guardianReview required toolCall with null rootEvidence
absent, prepareApprovedPlan required markdown with
load-then-cap-then-absolute order.  Wired fail-closed in
codex_appserver_account_marketplace_processors.ml with
resident negative probes.  Generic-note modules stay 0, all
300 inventory modules stay Partial, census verdicts
unchanged 3,405 consistent / 14 blocked (0 conversions, 0
real differences).  Live account/plugin/mcp-oauth backends,
guardian execution and native windows/macOS arms stay
behind these decisions.
Deepening round 81 (blocked-arm re-audit + thread lifecycle /
list / read / settings / metadata / section-move / memory /
read-state / turns-list / items-list production wiring;
appserver round80 dispatch): re-audited the 14 blocked
entries per arm against upstream cfg provenance; all stay
blocked (13 windows / 1 macOS), none fake-converted, rescan
criteria unchanged in the verdict registry (basis
deepening66+...+81).  Next wiring layer: the thread
lifecycle/list/read/settings arms in
`codex_appserver_thread_lifecycle_list_settings_production_wiring_semantics.ml`
-- fork defaulted bools (ephemeral/prediction/attach/
excludeTurns/deferGoalContinuation) and optional overrides
strict so guards cannot be bypassed by mistyping, unknown
sandbox/reviewer/approval variants and non-string
runtimeWorkspaceRoots rejecting; archive/unarchive/delete/
unsubscribe/elicitation required threadId with delete
savedSideChatIds strict; metadata/update projectId/
daybreak/gitInfo double-option fields strict; section/move
sectionId required-but-nullable; settings/update strict
model/cwd/permissions/effort/serviceTier, summary/
personality/reviewer enums, disabledPluginIds,
environments, sandboxPolicy/approvalPolicy/
collaborationMode/multiAgentMode shapes; list strict
filters (defaulted bools, u32 limit, id/provider/originator
arrays, sort/source enums, archived, cwd) with the
double-option sectionId/projectId null now selecting
unsectioned/unassigned only instead of every thread; read
includeTurns defaulted-bool; readState/update required
operation + expectedRevision; turns/items list strict
deferImages/cursor/limit/sortDirection/itemsView/
deferOutput; memoryMode/set required enabled|disabled mode.
Wired fail-closed in codex_processors.ml with resident
negative probes.  Generic-note modules stay 0, all 300
inventory modules stay Partial, census verdicts unchanged
3,405 consistent / 14 blocked (0 conversions, 0 real
differences).  Live fork inheritance, list store scans,
read-state persistence and native windows/macOS arms stay
behind these decisions.
Deepening round 82 (blocked-arm re-audit + turn-settings /
compact / guardian-approve / background-terminate /
realtime / user-verification production wiring; appserver
round81 dispatch): re-audited the 14 blocked entries per
arm against upstream cfg provenance; all stay blocked (13
windows / 1 macOS), none fake-converted, rescan criteria
unchanged in the verdict registry (basis
deepening66+...+82).  Next wiring layer: the
turn/realtime/verification arms in
`codex_appserver_turn_realtime_verification_production_wiring_semantics.ml`
-- turn/settings/update strict ids/model/effort (empty
rejects)/summary/reviewer/serviceTier/environments with
explicit [] clearing instead of preserving; compact/start
wrong-typed threadId; approveGuardianDeniedAction required
threadId+event; backgroundTerminals/terminate required ids
before the i32 parse; realtime/start required
outputModality with strict guard bools, handoff
mode/prefixes, initialItems, transport shapes and version;
appendAudio/appendText/appendSpeech/stop decode before the
no-active-session check; realtime/list strict
order/limit/i64/u64 bounds; userVerification closed params
rejecting unknown fields before the unavailable gate.
Wired fail-closed in codex_processors.ml and
codex_appserver_account_marketplace_processors.ml with
resident negative probes.  Generic-note modules stay 0,
all 300 inventory modules stay Partial, census verdicts
unchanged 3,405 consistent / 14 blocked (0 conversions, 0
real differences).  Live turn publication, compaction,
realtime transport, native verification and native
windows/macOS arms stay behind these decisions.
Deepening round 83 (blocked-arm re-audit + thread/search /
getAuthStatus / account/read / getConversationSummary /
environment production wiring; appserver round82 dispatch):
re-audited the 14 blocked entries per arm against upstream
cfg provenance; all stay blocked (13 windows / 1 macOS),
none fake-converted, rescan criteria unchanged in the
verdict registry (basis deepening66+...+83).  Next wiring
layer: the search/auth/environment arms in
`codex_appserver_search_auth_environment_production_wiring_semantics.ml`
-- thread/search(+stream) strict defaulted bools, u32 limit
with 25/100 page clamp, sortKey/sortDirection/sourceKinds
enums with interactive-source default and exact explicit
filtering, attached threads hidden unless requested, cursor
anchor validated and honored with timestamp|threadId
nextCursor and sort-aware backwardsCursor; getAuthStatus
includeToken/refreshToken and account/read refreshToken
strict; getConversationSummary untagged RolloutPath-first
with ThreadId validation; environment/add|info|status
required strings strict with no registration on rejection.
Wired fail-closed in codex_processors.ml with resident
negative probes.  Generic-note modules stay 0, all 300
inventory modules stay Partial, census verdicts unchanged
3,405 consistent / 14 blocked (0 conversions, 0 real
differences).  Live ripgrep search, account-scoped history,
token refresh, executor probing and native windows/macOS
arms stay behind these decisions.
Deepening round 85 (blocked-arm re-audit + config-write
production wiring): re-audited the 14 blocked entries per
arm against upstream cfg provenance; all stay blocked (13
windows / 1 macOS), none fake-converted, rescan criteria
unchanged in the verdict registry (basis
deepening66+...+85).  Next wiring layer: the config-write
arms in
`codex_appserver_config_write_production_wiring_semantics.ml`
-- skills/config/write required enabled bool and strict
path/name selectors (no persisted disable on malformed
params), modelProvider/default/set required providerId,
modelProvider/config/write required tagged
ProviderSettingsPatch with deny_unknown_fields, strict
double-option patch fields, patch-name, required bedrock
and gcp providerId enums, config/batchWrite strict
reloadUserConfig, thread/environment/attach required
strings with deny_unknown_fields, backgroundTerminals/list
required threadId.  Wired fail-closed in
codex_processors.ml with resident negative probes.
Generic-note modules stay 0, all 300 inventory modules
stay Partial, census verdicts unchanged 3,405 consistent /
14 blocked (0 conversions, 0 real differences).  Hot-reload
behind reloadUserConfig and native windows/macOS arms stay
behind these decisions.
Deepening round 86 (blocked-arm re-audit + project/
threadSection decode production wiring; dispatched as
round 85, already landed): re-audited the 14 blocked
entries per arm against upstream cfg provenance; all stay
blocked (13 windows / 1 macOS), none fake-converted, rescan
criteria unchanged in the verdict registry (basis
deepening66+...+86).  Next wiring layer: the project and
threadSection arms in
`codex_appserver_project_section_decode_production_wiring_semantics.ml`
-- project/list strict sortKey/sortDirection/cursor and
u32 limit; create|import required name/roots/
idempotencyKey with strict roots entries, metadata values
and import thread ids; update strict name/roots/metadata
(no preserve-with-success); move strict beforeProjectId
(no append on malformed anchor); read|delete required
projectId; threadSection list/create/update/delete strict
cursor/limit/name/sectionId and appearance icon/color
with double-option update appearance.  Wired fail-closed
in codex_processors.ml with resident negative probes.
Generic-note modules stay 0, all 300 inventory modules
stay Partial, census verdicts unchanged 3,405 consistent /
14 blocked (0 conversions, 0 real differences).  The
sqlite project/section store and native windows/macOS
arms stay behind these decisions.
Deepening round 87 (blocked-arm re-audit + fs decode
production wiring; dispatched as round 86, already landed):
re-audited the 14 blocked entries per arm against upstream
cfg provenance; all stay blocked (13 windows / 1 macOS),
none fake-converted, rescan criteria unchanged in the
verdict registry (basis deepening66+...+87).  Next wiring
layer: the fs/* arms in
`codex_appserver_fs_decode_production_wiring_semantics.ml`
-- fs/remove strict Option<bool> recursive/force (no
default-true on malformed input), fs/createDirectory
strict recursive, fs/copy serde-default recursive bool
with required source/destination strings, fs/writeFile
required dataBase64, fs/watch|unwatch required watchId,
required path strings, createUniqueDirectory strict
Option resolveSymlinksThrough/subdirectories.  Wired
fail-closed in codex_processors.ml fs_dispatch with
resident negative probes.  Generic-note modules stay 0,
all 300 inventory modules stay Partial, census verdicts
unchanged 3,405 consistent / 14 blocked (0 conversions,
0 real differences).  The unique-directory claim machinery
and native windows/macOS arms stay behind these decisions.

Deepening round 88 (blocked-arm re-audit + account/login/
start decode production wiring; unit-test-surface dispatch):
registration already complete (421 + 3,419 = 3,840, 0
unregistered; denominator/exclusions unchanged, no
cross-track sums).  Re-audited the 14 blocked entries per
arm against upstream cfg provenance; all stay blocked (13
windows / 1 macOS), none fake-converted, rescan criteria
unchanged in the verdict registry (basis
deepening66+...+88).  Next wiring layer: the login arms in
`codex_appserver_account_login_decode_production_wiring_semantics.ml`
-- internally-tagged LoginAccountParams strict decode
(wrong-typed tag/credentials, chatgpt defaulted bools and
appBrand enum, chatgptAuthTokens planType, bedrock
providerId enum and sessionToken) before the policy/
external-auth gates, auth.json writes and external-auth
activation; thread/goal/get required threadId strict.
Wired fail-closed in
codex_appserver_account_marketplace_processors.ml and
codex_processors.ml with resident negative probes.
Generic-note modules stay 0, all 300 inventory modules
stay Partial, census verdicts unchanged 3,405 consistent /
14 blocked (0 conversions, 0 real differences).  The live
OAuth/device-code network flow and native windows/macOS
arms stay behind these decisions.

Unit-test transcription (mcpServer/tool/call decode):
McpServerToolCallParams + mcp_processor load_thread
semantics in
codex_appserver_unit_mcp_tool_call_decode_semantics.ml --
required threadId/server/tool strings, Option<String>
environmentId exact scope (no drop into legacy name-only
selection), Option<JsonValue> arguments/_meta absent/null
= None, non-object params reject, ThreadId parse before
lookup.  Wired fail-closed in codex_processors.ml with
resident negative probes.  Census verdicts unchanged
3,405 consistent / 14 blocked (0 conversions, 0 real
differences).  Live MCP execution/elicitation and native
windows/macOS arms stay behind these decisions.
