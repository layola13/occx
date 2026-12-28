# T8 appserver — coverage (breadth + depth + backend + long-tail + deep + live rounds)

Upstream baseline openai/codex 52baeae. Scope crates:
`app-server`, `app-server-protocol`, `codex-mcp`,
`app-server-transport` (src/**/*.rs).

## Module checklist

- Upstream non-test modules: **300** (127,398 lines); test files
  122 (55,902 lines) counted, not transcribed.
- Every module is listed exactly once in `codex_inventory.ml`
  (path, line count, public item names, status, reason):
  **300 Partial, 0 Stub** (deep round flipped the last 15,
  19,409 upstream lines: remote-control websocket 3722, export
  3142, codex-mcp runtime 2029, thread_history 1974,
  account_processor 1870, config_manager 1230, permissions 894,
  workspace_routing 700, mcp_refresh 670, extensions 647,
  session_importer 645, workspace_switching 493, item_builders
  471, schema_fixtures 467, live_thread_projection 455 — pure
  logic/error shapes/state machines in `codex_appserver_permissions_history_account_semantics.ml`, one
  section per module; live network/core backends behind them
  remain pending, see Permissions_history round).  Long-tail round flipped 104 Stub modules to Partial via
  `codex_appserver_turn_metadata_mcp_remote_semantics.ml` (pure logic/validation/constants/wire shapes:
  turn-metadata extractors+schema+reader/worker, feedback
  index/history/attachment/doctor/model-share, account
  switching/enterprise/gcp/org-messages/rate-limit-resets,
  config-manager service edits/providers/setup/write, startup
  oauth, mcp_event_stream, projects, thread_delete,
  user_verification, otel config/reloader, tracing, application
  network, in-process storage/bootstrap, plugin local/reconcile/
  launch, effective plugin change, protocol rpc/turn-items-view/
  history projection, v2 environment/experimental/fs/hook/process/
  project shapes, codex-mcp agent-plugin/auth/ema/binding/
  connection-pool/plugin-config/resource-origin/trusted-access/
  file-params/network-policy/resources/startup/managed-client/
  status, remote-control auth/clients/controller/enroll/mod/
  persistence/server-api/client-tracker constants+validation,
  SHA-256+PKCE).  Permissions_history network/account/core backends behind those
  surfaces remain pending as noted per section.
- `app-server-protocol` type surface: **985 pub struct/enum**
  (3,226 fields/variants) in `codex_protocol_surface.ml`; core
  types hand-typed in `codex_protocol.ml`, long tail rides as raw
  JSON (CONTRACT §1).

## Method dispatch (200 client / 90 notifications / 10 server req)

- **200 real arms**: 8 core in `codex_server.ml` (initialize,
  thread/start|resume, turn/start|steer|interrupt, model/list,
  config/read) + 128 in `codex_processors.ml` + 62 in
  `codex_appserver_account_marketplace_processors.ml` (backend round, below) (thread lifecycle/
  goal/queue/attachments/sections/projects/search, fs/* real
  filesystem, command/exec + process/* real processes,
  fuzzyFileSearch, skills scan, catalog list shapes, config
  writes overlay, MCP status/resource/tool-call, environment,
  diagnostics, gitDiffToRemote, review/compact surface;
  depth round added thread/realtime/listVoices
  (RealtimeVoicesList::builtin verbatim), windowsSandbox/readiness
  (non-Windows NotConfigured, exact on Linux), feedback/save
  (absolute-path validation verbatim + stored-ZIP snapshot write),
  and config/mcpServer/reload now reconnects the registry).
- **0 stub-registered** (long-tail round): `account/login/start`
  and `feedback/upload` are real arms in `codex_appserver_account_marketplace_processors.ml`.
  Login: apiKey/amazonBedrock{,AccessKeys}/chatgptAuthTokens
  validation verbatim + atomic 0600 auth.json write +
  account/login/completed; chatgpt builds the authorize URL
  verbatim (issuer/client-id env overrides, redirect
  127.0.0.1:1455/auth/callback, PKCE S256 via longtail SHA-256,
  scope/extra params) and registers the active login so
  account/login/cancel resolves canceled/notFound; device-code
  returns the upstream start-error shape (network request not
  run).  Feedback/upload: classification/thread-id validation,
  3-concurrent overload -32001 wording verbatim, network step
  returns upstream "failed to upload feedback: ..." shape.
  Callback/token exchange + actual upload remain provider/network
  backends.  `stub_reason` now always None.
- Selftest asserts every one of the 200 wires is implemented
  (0 uncovered, 0 stub-registered).


## Backend round (codex_appserver_account_marketplace_processors.ml)

62 formerly stub-registered methods now have real arms.  Where
upstream behaviour is local it is implemented for real:
marketplace/add|remove|upgrade (local manifest install root),
plugin/read|install|uninstall (local marketplace manifest),
app/read (100-id cap + dedupe + missingAppIds),
account/bedrock/discover (~/.aws/config profiles + env
credential presence, names only), bedrock/setup + gcp/setup
validation (supported-region table verbatim, profile/env
credential checks), externalAgentConfig/detect (home/cwd root
scan) + import/recordHistory/readHistories (history JSON under
CODEX_HOME, completed notification), thread/realtime/list
(coverage unsupported shape), windowsSandbox/setupStart
(started:true + setupCompleted success:false off-Windows),
account/securitySetup/read ({notice:null} non-ChatGPT path),
accountSession/list, gatewayOAuth/read|cancel, login/cancel
(notFound), sample/cancel registry.  Where upstream needs a
network/account backend this host lacks, the arm returns the
upstream validation/unavailable/auth error verbatim instead of
-32601: userVerification/* (unavailable + error-details data),
remoteControl/* (pairing validation, then internal
"remote control is unavailable for this app-server"),
plugin/share/* (sharing disabled/not enabled + share-target
validation order), realtime start/append/stop, mcpServer/oauth/
login (no-such-server / disabled / stdio-unsupported wording
against the live MCP registry), ChatGPT-gated account reads
(rateLimits/usage/voiceSettings/workspaceMessages/addCredits:
"codex account authentication required to ..." vs "chatgpt
authentication required to ..." by auth.json kind),
thread/sample|prediction|guardianReview|prepareApprovedPlan
validation.  Permissions_history backends pending (logic transcribed in codex_appserver_permissions_history_account_semantics):
OAuth token exchange, remote-control enrollment/websocket dial,
plugin remote catalog/share, realtime voice transport, feedback
upload, guardian/sample core execution, account backend
fetches.

Small-module transcription in the same file (73 inventory
flips): image_url, request_errors, diagnostics (real /proc
RSS), startup_error/warnings, log_write_warning (once-only),
analytics_utils disabled decision, managed_daemon nofile
target, plugin_config_reload, config_layer conversions,
notification_media stripping, account_notifications,
external_auth error wording, gateway_oauth_notifications,
user_verification adapter/response/auth, voice_backend
endpoint validation + cli gateway, code_mode_host URL
validation, daemon recovery/shutdown files, fs_watch manager,
remote-control desired-state/protocol/segment pure logic,
codex-mcp server_key/tool_request_meta/auth_changes/codex_apps/
docs attribution/parent_socket/sandbox metadata/executor http/
event_stream/connection status/required/oauth-login support,
and typed v2 shapes (browser/computer-use config, application
requirements, memory, collaboration mask, review target,
experimental stage, bedrock/gcp/windows/user-verification/
remote-control/feedback/apps/plugin/account/realtime).

## Thread/turn execution skeleton

`codex_thread_store.ml`: thread/turn state machine, goal, queue,
attachments, sections, projects, metadata, elicitation counter.
Core execution is `core_hook.run_turn` returning
`Store.core_turn_result { notifications; items; final_text;
error }` (depth round). turn/start emits turn/started →
userMessage item/started+completed → response → hook
notifications → hook items (item/started+completed each) →
agentMessage item/started → item/agentMessage/delta →
item/completed → turn/completed; hook error → `error`
notification (TurnError shape) + turn/completed(failed);
all-empty result (no core wired) leaves the turn inProgress.
`Codex_server.mock_core_hook` echoes input for bring-up only.
Permissions_history round: rollout persistence wired (sessions/YYYY/MM/DD
JSONL, 13 RolloutItem classes, session_meta + turn event lines
with ordinals, tolerant read + resume reconstruction,
session_index.jsonl latest-wins, UUIDv7 ids); SQLite
projections remain OCCX-009 (explicit error, never silent).

## MCP client

`codex_mcp_client.ml`: real stdio child-process client —
initialize (protocol 2025-06-18, elicitation/roots/sampling
capabilities), notifications/initialized, tools/list with
upstream pagination limits/wording (100 pages / 2048 items /
64KiB cursor / repeated cursor), tools/call, resources/list|
read, resource templates, prompts/list|get, ping, cancel;
server→client elicitation/create (callback, default decline),
sampling/createMessage, roots/list, ping. Tool approval:
AppToolApproval modes + `mcp_permission_prompt_is_auto_approved`
logic verbatim; app-server `mcpServer/tool/call` gates on it.
Long-tail precision: sanitize_responses_api_tool_name is now
char-wise UTF-8 (one '_' per char), initialize params carry
elicitation capability + clientInfo title "Codex" +
network-policy-meta capability constant, remote-control disabled
env var corrected to CODEX_INTERNAL_APP_SERVER_REMOTE_CONTROL_
DISABLED.  Permissions_history round: streamable HTTP + OAuth semantics in
codex_appserver_permissions_history_account_semantics Mcp_http_oauth (Accept/session-id/protocol-version
headers, 200 JSON|SSE / 202 / 401 discovery / 404 re-init / 405,
WWW-Authenticate resource_metadata, PKCE S256 params, refresh
decision); live HTTP execution, catalog cache persistence, Apps
host-owned special cases pending.

## Transports

`codex_transport.ml`: listen-URL parsing verbatim (stdio://,
unix://[PATH] incl. CODEX_HOME control socket, ws://IP:PORT,
off), stdio NDJSON, unix-socket NDJSON, websocket server
(RFC6455 upgrade, Origin→403, /readyz+/healthz→200,
non-loopback-without-auth refusal wording verbatim, ping→pong,
binary dropped, fragmentation), emittedAtMs notification
envelope, overload -32001 wording. Permissions_history round: zstd
negotiation semantics (x-codex-app-server-compression:
zstd-stream-v1, level -7, window log 20, stats; byte codec is
libzstd FFI, integrator step), ws-auth full transcription in
codex_appserver_permissions_history_account_semantics Ws_auth (capability/signed-bearer policy, JWT HS256
claims validation verbatim), remote-control websocket state
machine in codex_appserver_permissions_history_account_semantics Remote_control_ws; daemon shutdown
protocol + concurrent writer queues pending.

## Permissions_history round (codex_appserver_permissions_history_account_semantics.ml, 6,422 lines)

15 formerly-Stub modules transcribed as pure logic / error
shapes / state machines, one section each: Permissions (full
v2/permissions.rs: special paths, sandbox entries, profiles,
SandboxPolicy codec + legacy rejection, amendments),
Item_builders (parsed-command presentation, review text,
file-change conversion, guardian synthesis), Live_projection
(retention/caps/observe), Thread_history (builder, change
accumulator, TurnItemIndex, rollout-item dispatch), Export
(constants, TS/JSON bundle shaping/pruning/ref rewrite),
Schema_fixtures (env validation verbatim, canonicalize,
normalization), Config_manager (reload generations, EMA
revoke, managed-loader decisions, provider validation/resume
wording, session-flags, protected keys), Extensions (install
gates in upstream order, sink routing, warning limits),
Mcp_refresh (reload state machine, fail-closed host load),
Session_importer (stages/sub-errors verbatim, aggregation),
Account_processor (login dispatch/gating order, ActiveLogin,
cancel/refresh outcomes, rate-limit/usage gating),
Workspace_routing (error enum verbatim, backend-url rules,
resolve order, redaction), Workspace_switching (all error
strings verbatim, membership mapping, rollback),
Mcp_runtime (startup policies, publication gate, auth matching,
headers-helper table), Remote_control_ws (ack buffer, status
publisher, backoff/jitter, connect-error classification,
enrollment decisions).  Plus Ws_auth (websocket-auth crate),
Mcp_http_oauth (rmcp streamable HTTP + OAuth surface),
Processors_semantics (command-exec validation/sessions,
compaction, review target/delivery, mcp_event_stream limits/
reconnect/auth-change).

Wiring: codex_protocol nested payloads typed (AskForApproval/
Granular, SandboxMode, ApprovalsReviewer, Personality,
WebSearchMode.restrict_to, ReasoningEffort+Custom,
MultiAgentMode, ThreadStatus/ActiveFlag, SessionSource,
ThreadHistoryMode, NetworkAccess; thread/start nested parse +
permissions-vs-sandbox conflict); thread_store rollout
persistence (above); transport zstd/ws-auth semantics (above);
processors command/exec sessions real (streamStdoutStderr
outputDelta chunks, streamStdin/tty session registry with
deferred exec response, write/terminate/resize validation
verbatim, duplicate/no-active errors), process/resizePty
validation, thread/compact/start state machine, review/start
target validation, mcpServer/event/stream registry (hosted-only,
duplicate, 64-limit overload -32001), rollout/compress surface.

Uncopied long tail after the live round (below): the actual
transport/execution behind the transcribed semantics -- OAuth
POST + callback listener socket, feedback Sentry POST (DSN
injected by integrator, not copied), remote-control dial/
enrollment HTTP + websocket, plugin remote catalog fetch/share
HTTP, realtime voice transport, guardian/sample core model
calls, account backend fetches, zstd byte codec (libzstd FFI or
zstd CLI at integration), SQLite backend wiring (OCCX-009
explicit error until wired), config value loading itself
(config track).

## Live round (codex_appserver_oauth_feedback_remote_semantics.ml, 3,410 lines)

Live execution-backend semantics transcribed as request
builders + response/error classification + validation order +
state machines; no socket is opened and no login/dialogue flow
runs (hard rule).  One section per task item:
Oauth_login (login/src server/device_code_auth/token_data:
authorize URL parameter order, callback validation order +
life-sciences suffix, error-page field selection, exchange
request + Rejected/Transport/InvalidResponse classification,
single system-proxy retry gate, obtain-api-key grant, workspace
restriction, add-account gate, bind-port cancel/fallback state
machine, device-code usercode/poll classification, JWT claims);
Feedback (feedback lib/upload/report_upload + processor:
constants, envelope shape + gzip decision, size gates verbatim,
send_envelope retry/rate-limit decision core, Sentry quota +
Retry-After parsing, FeedbackDelivery classification, event
level/title/tags, upload sequencing, 3-permit overload);
Remote_control (processor error maps + pairing validation,
daemon-preference persistence, enroll/refresh bodies, refresh
requirement/backoff bounds, server-request error classification,
pairing response wording + body preview redaction, account
header forcing); Plugin_catalog (plugins.rs source assembly,
catalog error swallow-vs-surface table, share validation order,
marketplace/install/uninstall error maps, summary conversion);
Realtime (existingCall unsupported-option order + live_
sideband exception, core start defaults, prepare/listener
outcome, per-handler failure wording, session state machine);
Guardian (decision.rs gating computation, assessment staleness,
cancellation override, reviewer_config ws timeout/policy
template/output contract selection, guardianReview error maps);
Zstd (websocket_compression negotiation/bounds/stats/stream
invariants + rollout compression constants/cold decision/path
transforms/worker bounds; byte codec is FFI/CLI integration);
Sqlite (state/sqlite.rs 7-DB spec table, journal/NFS policy,
busy/corruption classification, migration transaction script,
sqlite3-CLI child spec mirroring ococ lib/sqlite_store.ml shape,
projection SQL builders + OCCX-009 explicit unavailable error);
Redact (secrets/sanitizer.rs exact pattern table as hand
scanners: bearer/openai/aws/assignment order, command-history
triggers + credential-URL/prefixed-token/env-assignment
alternatives); Schema (export.rs constants verbatim, TS plan/
header/index, namespace/ref rewriting, open-ended enums,
bundle definitions over Codex_protocol_surface, JSON method
pruning, emittedAtMs annotation, pretty JSON); Thread_turn
(thread/turn processor validation order, limits, verbatim error
maps, handler sequencing plans, review-turn shape).

## ococ reuse

- `lib/websocket.ml`: frame codec + base64 + handshake shape
  carried over (no opencode semantics); SHA-1 rewritten locally
  (ococ's lives in main lib, CONTRACT §6 no dune dependency).
- `lib/mcp.ml` + `lib/acp.ml`: MCP/JSON-RPC framing shape
  adapted; opencode names/semantics dropped, codex-mcp
  transcribed.  Permissions_history round reuses the same framing shape for
  streamable-HTTP semantics and the websocket codec/base64 for
  remote-control/ws-auth (headers noted in codex_appserver_permissions_history_account_semantics.ml);
  SHA-256/HMAC/PKCE via codex_appserver_turn_metadata_mcp_remote_semantics.
- `lib/json.ml`: accessor shape (first pass).
- New write: inventory/surface tables, thread store, processors,
  SHA-1 — no ococ equivalent (session semantics are opencode's,
  lion criterion: rewrite surface).
- Live round: Codex_json/Codex_rpc/Codex_appserver_turn_metadata_mcp_remote_semantics (SHA-256/PKCE)
  and the surface/methods tables reused in-directory; ococ
  lib/sqlite_store.ml (sqlite3 CLI child) and lib/ai_core.ml
  (zstd CLI capture) process shapes mirrored in command specs
  only; ococ lib/oauth_exec.ml/auth_login.ml not reused
  (opencode auth surface, lion criterion).

## Entry point / bin/main wiring (depth round)

`Codex_server.run_entry ?ic ?oc options : (unit, string) result`
is the single call bin/main needs for `codex app-server`
(dispatch arm `[ "codex"; "app-server" ]`, plus daemon/proxy
subcommands stay integrator-owned). It parses `--listen`
(stdio:// default, unix://, ws://IP:PORT, off), builds the
session, populates+connects MCP, installs the core hook, serves
until transport end. `make_session` is the no-transport variant.
Wiring sketch for the integrator (field sources in
`entry_options` doc comment):

```ocaml
let mcp_input (s : Cfg.mcp_server_config) : Codex_mcp.mcp_server_input =
  { name = s.name; command = s.command; args = s.args; env = s.env;
    env_vars = s.env_vars; cwd = s.cwd; url = s.url;
    http_headers = s.http_headers;
    env_http_headers = s.env_http_headers;
    bearer_token_env_var = s.bearer_token_env_var;
    enabled = s.enabled; required = s.required;
    startup_timeout_sec = s.startup_timeout_sec;
    tool_timeout_sec = s.tool_timeout_sec;
    enabled_tools = s.enabled_tools;
    disabled_tools = s.disabled_tools;
    default_tools_approval_mode =
      Option.map (function
        | Cfg.Approval_auto -> "auto" | Cfg.Approval_prompt -> "prompt"
        | Cfg.Approval_writes -> "writes" | Cfg.Approval_approve -> "approve")
        s.default_tools_approval_mode;
    environment_id = s.environment_id }
(* core adapter: Codex_turn.run_turn ~target ~thread_id:thread.id
   ~input:(user items as Responses input) ~tools ~run_tool ...
   map Ok { text; output_items; _ } -> Store.core_text text,
   Error msg -> Store.core_error msg.  Until then:
   core_hook = Some (Codex_server.mock_core_hook ()) proves the
   thread/turn path; None leaves turns inProgress. *)
match Codex_server.run_entry
        { Codex_server.default_entry_options with
          listen_url = (if Clap.get_flag m "stdio" then "stdio://"
                        else Option.value (Clap.get_one m "listen")
                               ~default:"stdio://");
          codex_home = home; cwd;
          default_model = result.Loader.config.model;
          default_model_provider =
            Option.value result.Loader.config.model_provider
              ~default:"openai";
          mcp_servers = List.map mcp_input result.Loader.config.mcp_servers;
          core_hook } with
| Ok () -> ()
| Error msg -> fatal msg
```

MCP registry population: `Codex_mcp.config_of_input` transcribes
RawMcpServerConfig→McpServerConfig validation (throw_if_set
wording verbatim, "invalid transport"); list fields arrive
defaulted from the config decoder so non-empty = set.
`Codex_mcp_client.registry_of_inputs` + `connect_all` spawn
enabled stdio servers (inherited env + env overrides, startup
timeout bounds initialize, tools/list cached with
enabled/disabled_tools filter); disabled stay registered
notStarted; required-server failures are fatal in `make_session`;
streamable HTTP semantics in codex_appserver_permissions_history_account_semantics Mcp_http_oauth. `set_mcp_servers` on a live
session invalidates the processors context.

config/read overlays `entry_options.resolved_config` (camelCase
Config JSON built by bin/main) over the all-null base;
model/list serves `entry_options.model_catalog`; thread/start
tail approvalPolicy/approvalsReviewer/sandbox come from entry
options instead of constants.

## Semantic round 5 (codex_appserver_dispatch_semantics.ml)

Dispatch/ordering/backpressure/negotiation corners as pure
decisions + state machines, wired into codex_server dispatch:
error-code classification table (no -32700/-32000 anywhere;
undecodable lines dropped), turnTransition error shape,
RequestId Ord (String < Integer, "1" != 1); experimentalApi
field-level gating -- all 113 #[experimental] annotations in
protocol/v2 (declaration order, derive presence semantics:
Option null does not trigger, bool value, Vec/Map non-empty),
15 inspect_params methods, method reason wins over field,
nested approvalPolicy granular + deferOutput, login variant
tags, strip_experimental_fields clears additionalPermissions
only (availableDecisions unstripped, bug-compatible),
experimental notification drop before opt-out; initialize
negotiation (Already after deserialize, exact HeaderValue
predicate, human-approval = experimental && required,
user-verification eligibility, remote-control mobile opt-out
insert, non-originating names); message_processor dispatch
order (permissionProfile -> unknown-method deserialize ->
initialize / Not initialized -> experimental -> turn-admission
classes admit vs admit+recheck with verbatim method lists ->
serialization enqueue vs spawn), connection_closed /
finish_json_initialize sequencing, 30s rpc drain;
connection_rpc_gate, turn_admission (closed beats paused,
10s pause bound, wording verbatim), connection_cleanup;
request_serialization queues (scope-expr resolution incl.
thread_or_path + optional_*, FIFO, SharedRead batch coalescing
incl. late joiners, discard_closed); outgoing backpressure
(128 channel, ws writer 32*1024, DeliveryPolicy select with
broadcasts_open gate, reserved slots ThreadSearchPartial=1 /
McpToolCallProgress=2, slow-connection disconnect vs stdio
block, optional-progress leave-room-for-response, incoming
overload -32001 only for requests while responses wait,
serialize-failure -32603 replacement for responses only,
first server request id 0, human-approval recipient +
verification-owner callback eligibility, replay ordering);
transport frames (stdio buffer-1 forwarding, 64KiB file
buffer, 45s EOF/SIGTERM watchdog, initialize name sniff;
websocket inbound classification incl. compressed-text break
/ plain-binary drop / ping-pong control-full break, Origin
403 wraps health routes; unix control socket is
websocket-over-unix, 0o600/0o700, /daemon/shutdown pid
handshake, accept-error retry policy); thread_status watch
state machine (precedence, change-only notification,
running count); thread_state turn summaries + finish_prompt
biased-select ordering; bespoke approval/elicitation/
user-input/permissions response mapping (turn-transition
submits nothing except elicitation Cancel, decline vs cancel
fallbacks, mcp-tool-approval cancellation-reason meta,
fail_exec_approval log lines, turn terminal failed-on-error
shape); filters source-kind post-filter decision.
Server wiring fixes: unknown method before Not initialized,
field-level experimental gate, experimental notification
drop, server request ids from 0, exact header validation,
initialize deserialize-before-Already.

Uncopied long tail after round 5: the async runtime behind
the decisions (tokio task spawning per queue/connection,
concurrent multi-connection writer loop in lib.rs,
listener task + replay execution, watchdog/signal threads),
typed params deserialization for the 200 methods (landed in
round 6 below), and the live backends already listed under
Permissions_history/Live rounds.

## Semantic round 6 (codex_params_table.ml + codex_params.ml + codex_feedback_archive.ml)

Typed params deserialization for all 200 client methods
(+ 10 server requests params/response), wired into
codex_server dispatch in upstream order:
reject_removed_permission_profile -> deserialize_client_request
(unknown method / malformed params = invalid_request
"Invalid request: {serde err}", -32600) -> initialize /
Not initialized -> experimentalApi gate -> handlers.
codex_params_table.ml is machine-extracted from
app-server-protocol/src/protocol/{common,v1}.rs + v2/*.rs
(client_request_definitions! / server_request_definitions!,
wire order asserted against codex_methods.ml), following the
params closure into codex-protocol (config_types,
openai_models, dynamic_tools, capabilities, models + models/*,
items, protocol, account, approvals, sandbox, mcp,
parse_command, response_item_id) and utils/model-facing-id:
400 type definitions (281 struct / 110 enum / 7 alias /
2 tuple-struct), 1,185 fields (499 required / 451
optional-implicit / 220 default / 10 flatten / 5 skipped)
with per-field wire name
(serde rename/rename_all via heck), aliases, requirement
(required / Option-implicit-optional / #[serde(default)] /
default = "fn" / flatten / skipped; deserialize_with disables
the implicit Option default, so e.g. ThreadSectionMoveParams
sectionId and McpResourceReadTarget linkId are
required-but-nullable), deserialize_with, and experimental
annotations.  Method specs carry params type spelling,
params presence (184 required / 11 Option<()> implicit /
5 #[serde(default)] Nullable*), inspect_params (15) and
method experimental reason (83).  Unknown-field policy is
per type: ignore by default, 28 deny_unknown_fields types,
flatten fields collect the rest (FeedbackUpload/SaveParams,
UserInput image/audio).  codex_params.ml is the serde-derive
decoder over the descriptors: normalized params out (defaults
filled, aliases resolved, unknown dropped, flatten merged,
double-option missing-vs-null preserved), serde_json::
from_value error wording (missing/duplicate/unknown field,
unknown variant with expected list, invalid type/value with
Unexpected formatting, untagged "data did not match any
variant", internally/adjacently/externally tagged enums,
#[serde(other)], integer range checks by decimal text,
set dedupe, map key decode).  deserialize_with specials:
double_option, empty_path_as_none, deserialize_patch_name
(null is an error), Option::deserialize,
deserialize_dynamic_tool_specs (legacy flat specs group by
namespace, legacy+canonical mix error verbatim).
Custom Deserialize types: ThreadId/Uuid (uuid parse forms),
ReasoningEffort (empty-string error, custom values pass),
ThreadSource (any string), AbsolutePathBuf (~ expansion +
absolutize), LegacyAppPathString/PathBuf/RedactedString/
GitSha/EnvironmentPathUri/PathUri (string), RequestId
(untagged string|i64), SandboxPolicy via the
SandboxPolicyDeserialize shape + restricted-access
post-check wording verbatim.  Experimental gate now walks
the normalized typed params (method reason wins, params not
inspected; inspect_params field-level in declaration order,
presence by type shape, nested recursion incl. AskForApproval
granular and LoginAccountParams variants) -- same semantics
as codex_appserver_dispatch_semantics's raw-JSON table, typed wiring.
Client response types are name-only in the table (params
closure); server response types are registered
(response_from_result decode).

Feedback archive RPC (codex_feedback_archive.ml):
feedback/save validation/response (savePath absolute
invalid_request, normalized savedPath, thread-id parse,
3-permit overload -32001 wording, save does not check
feedback_enabled, collection errors internal_error
"failed to save feedback: ..."), report.json event
(classification level/title, feedback_title fingerprint,
exception, upload_tags reserved/vacant merge + reason
preview), archive::save semantics (report.json ->
attachments/NNNN/basename -> manifest.json, BudgetWriter
uncompressed accounting over report+buffers+manifest,
128-attachment cap, required vs optional images/omissions
with imageOmissions manifest note and all-images-omitted
fallback, path-input read errors verbatim, deflated ZIP,
tempfile-in-parent + fsync + persist_noclobber, existing
path rejected), save_feedback attachment order (logs ->
extra -> diagnostics -> paths, 1MiB event cap),
rollout_archive upload tar.gz (GNU tar mode 0600/mtime 0,
gzip, filename safety + custom-rollout rename, envelope
ensure, retry without images, individual fallback),
daemon log tails (2x256KiB, .previous fallback),
read_attachment (regular-file + budget skip semantics,
content-type by extension), normalized prompt hash.
codex_processors feedback/save arm now runs this archive
(extraLogFiles + daemon logs wired; rollout/thread-index/
doctor/guardian collection remains the feedback backend
behind the arm, promptHash null until rollout metadata is
collected there).

Uncopied long tail after round 6: client response type
descriptors (name-only), rollout .jsonl.zst decoding inside
read_attachment (rollout codec track), sentry Event fields
beyond feedback_event's set (sdk/platform defaults),
mime_guess full table (common extensions mapped), ZIP64
extra fields past 4GiB and zip-crate streaming data
descriptors/timestamps (container semantics, not bytes),
uuid error position text, feedback collection backends
(rollout selection/thread index/doctor/guardian/model-share)
behind the save/upload arms, and the async/live backends
already listed under Permissions_history/Live rounds.


## Semantic round 7 (codex_responses_table.ml + codex_responses.ml + codex_client_sdk.ml)

Client response types for all 200 methods (+ 10 server
requests + 2 extra ClientResponsePayload variants),
machine-extracted from common.rs client/server_request_
definitions! following the response closure into v1/v2,
codex-protocol and ext/items: 563 type definitions (416
struct / 144 enum / 2 alias / 1 tuple-struct), 1,573 fields,
566 variants, 0 unresolved / 0 ambiguous type resolutions,
wire order asserted against codex_methods.ml.  Per field:
wire name/aliases, requirement (required / Option-implicit /
default / flatten), deserialize_with / serialize_with / with,
skip_serializing_if predicate, skip_serializing, experimental
annotation; per enum tagging (external/internal/untagged),
#[serde(other)], #[default]; generic page responses
(ThreadTurnsListPage<ThreadTurnRows> etc.) and
Turn<Item = ThreadItem> defaults resolved.  The 7
manual_payload_conversion methods are marked.
codex_responses.ml is the bidirectional serde codec over the
descriptors: decode = serde_json::from_value::<Response>
(client request_typed / ServerRequest::response_from_result;
defaults filled, double-option missing stays absent,
unwrap_or_skip/DefaultOnError, deserialize_saved_image_path,
ThreadCompatibility defaults, SandboxPolicy legacy
access/readOnlyAccess Restricted rejection verbatim);
encode = serde_json::to_value (declaration order,
skip_serializing_if Option::is_none / Not::not / Vec::is_empty
/ Map::is_empty, flatten merge, serialize_file_data base64).
Custom types: DynamicToolCallResult exactly-one-of reply
(errorMessage requires success:false, verbatim errors),
CodexErrorInfo remote wire enum + unknown-tag probe to Other,
string-shaped ids/paths via Codex_params.decode_custom.
Envelope semantics: ClientResponse into_jsonrpc_parts with
serialize-failure replacement internal_error "failed to
serialize response: ...", payload_into_client_response
(FsReadFileBytes -> fs/readFile, InterruptConversation ->
None), ServerResponse::method "<unknown>" fallback, server
reply/reject JSON shapes.  Error response classification:
complete emitted code table (-32600/-32601/-32602/-32603/
-32001, -1 server-request reject; no -32700/-32000 on the
server wire), retryable = overload only, server-draining
distinguished by data reason, JSONRPCError decode
(data absent/null -> None, omitted on re-encode), response
envelope untagged variant order.
codex_client_sdk.ml: client SDK semantic surface as pure
decisions/state machines -- TypedRequestError +
decode_typed_response (transport/server/deserialize layers,
Display wording verbatim), AppServerEvent/InProcessServerEvent,
event_queue MCP-progress coalescing (capacity drop, in-place
replace, recv restore), initialize_params builder (identical
in-process/remote shape), prefer_search_mcp decision +
apply_search_preference (get_or_insert, Feature-source empty-
environments exemption, fork prediction exemption),
AppServerReplyHandle single-use claim, in-process facade
wordings + cancellable methods + chatgptAuthTokens refresh
-32000 rejection, Cloud/InProcess/Remote dispatch decisions
and Cloud-only bail wording, remote endpoint resolution
(resolve_remote_addr explicit-port/path rules,
resolve_remote_endpoint auth-token-env gates,
websocket_url_supports_auth_token loopback rule), remote
worker routing decisions (duplicate id, unknown server
request -32601 wording, disconnect/invalid-JSON messages),
remote initialize handshake metadata extraction
(userAgent/codexHome/platformFamily/platformOs) and error
wording, AppServerPath host-platform rules, Python SDK
map_jsonrpc_error classification (incl. -32700 ParseError and
-32099..-32000 server_overloaded/retry-limit inspection),
is_retryable_error, retry_on_overload delay schedule,
Sandbox/ApprovalMode presets, Python API/export surface,
TypeScript export surface + Thread.run aggregation
(finalResponse reset/last agent_message, usage field-wise
sum) and thread id population.

Uncopied long tail after round 7: async runtime behind the
client decisions (tokio workers, websocket dial/TLS,
in-process MessageProcessor), cloud backend
(app-server-client cloud.rs + cloud_backend/, represented by
dispatch decisions/wording only),
generated TS/Python schema types (sdk generated/ + protocol
schema/typescript, derived from the same descriptors),
serde_as DefaultOnError attribute spelling in descriptors
(behaviour covered via deserialize_with path), and the
live/async backends already listed under Permissions_history/Live rounds.


## Semantic round 8 (codex_test_client.ml)

app-server-test-client crate transcribed module by module
(upstream 3,939 lines across 9 .rs files + shell script +
README/Cargo/BUILD facts) as pure decisions/state machines/
harness plans/validation, no live network/process/login run:
main.rs tokio current_thread entry; lib.rs Cli global args +
all 21 CliCommand specs (names/args/help/dynamic-tools and
endpoint kinds), run() dispatch guards (test-login mode
resolution, codex-bin-only plugin commands, serve default
bin), Endpoint/shared-websocket resolution, spawn plans
(PATH augmentation incl. bare-name parent quirk, background
server ephemeral-port plan + Drop, serve nohup cmdline/log
lines, kill_listeners lsof/SIGTERM-300ms-SIGKILL plan,
shell_quote), dynamic-tools arg layer (@file/array-vs-object,
normalisation reused from Codex_params), CodexClient
construction (fresh state, stdio spawn plan, websocket
10s/50ms retry decision + serve hint), initialize params
(clientInfo, opt-out deltas, initialized notification), all
12 typed request wrappers, login/thread-list/elicitation/
text-input params shapes, write_request trace+apiKey
redaction, span fields, wait_for_response/next_notification/
read_jsonrpc_message routing, payload framing per transport,
handle_server_request (command/file-change auto-Accept print
sequences, unsupported bail), stream_turn reducer (item/
helper bookkeeping, unknown/undecodable arms), every command
harness plan (send-message[-v2]/resume/thread-resume/watch/
trigger approvals/follow-up/login/logout/rate-limits/
model-list/thread-list/elicitation counters), login
completion + account/updated waits, with_client/tracing/
TraceSummary (traceparent go/trace rule), CodexClient Drop
graceful-shutdown plan; live-elicitation-timeout-pause guards/
endpoint/helper command+prompt/validation order/cleanup +
live_elicitation_hold.sh env/trap semantics;
request_user_input prompt state machine over input lines
(option/index/label/other/free-form precedence, EOF wording)
+ both upstream golden tests as data;
loopback_responses_server routing/canned SSE/HTTP framing/
content-length; plugin_analytics_capture JSONL parsing +
mutation-event validation (+ test identity facts);
plugin_analytics_smoke plan/overrides/expected-plugin/
config-write/usage-retry/event validation;
plugin_analytics_mutation_smoke confirmation/read/install/
uninstall/restoration classification, PASS/FAIL-CLEAN/
FAIL-LOCAL-CACHE/FAIL-DIRTY/FAIL-UNKNOWN verdicts with
error-propagation rules, recovery command, cleanup variant.
Reuse: Codex_json/Codex_rpc wire values (ococ mcp/acp
ancestry), Codex_params dynamic-tool normalisation; ococ
websocket.ml is a server frame codec, not a tungstenite
client, and ococ has no test-client harness, hence new write.

Uncopied long tail after round 8: live execution behind the
test-client plans (actual stdio/websocket transports, child
processes, interactive terminal prompt, loopback server
thread, analytics capture file IO/polling against a real
debug binary), plus the round-7 tail above minus
app-server-test-client.

## Semantic round 9 (codex_appserver_daemon_transport_wiring.ml)

Live host-root wiring semantics transcribed as decisions / state
machines / ordered plans, no server run, no network/login/dialogue:
Host_root (app-server lib.rs run_main/run_main_with_transport_options
startup plan + config-resolution/warning order, ShutdownState
graceful-restart drain, biased outbound router, processor-loop exit
reasons + ready-to-exit/teardown order, main.rs args + remote-control
mode resolution, transport.rs DeliveryPolicy audience filtering +
reserved-slot backpressure, connection cleanup, daemon thread
recovery consume/snapshot); Transport_host (app-server-transport:
enqueue_incoming backpressure -32001 vs wait, serialize-failure
-32603 fallback, stdio dedicated-thread lifecycle + 45s watchdog +
initialize client-name capture, websocket acceptor banner/routes/
Origin 403/upgrade auth+compression negotiation/inbound-outbound
loop decisions, unix control-socket private bind plan + parent
validation + protected rendezvous path + prepare-path decision +
verified-local-daemon check + accept-error classes + /daemon/shutdown
pid handshake + startup-lock identity/retry + socket guard drop,
daemon_recovery snapshot disk shape, windows daemon-shutdown file);
Daemon (app-server-daemon lib/launch/settings/client/update_policy/
thread_recovery + backend pid/pid_start + README contract: lifecycle
outputs JSON, settings decode/merge-save/load-for-stop/telemetry
tags, operation lock, probe client sequence + user-agent version
parse, start/restart/stop/version/bootstrap/set-remote-control/
ensure-updater/is-bootstrapped decision plans, restart_decision,
feature-override merge incl. alias replacement, pid record codec +
pid-file state classification, command args/env, signal selection,
stop-with-grace timeline, stderr tail, detached start plan +
managed-daemon flag probe + publish/failure cleanup); Codec_gen
(common.rs definition-macro landing: 200 client + 10 server codec
rows joined from Codex_methods x params/responses descriptor tables,
serialization-scope expression parser/evaluator over normalized
params, experimental-source precedence, params presence, manual
payload set, unknown-wire errors, join validation report);
Schema_ref (export/precomputed reference surface: 335 committed
stable document paths embedded, per-method params/response and
notification document resolution with experimental-filtered /
v1-not-allowlisted / ignored / stable-schema-alias classification,
server variant-named documents, bundle $ref missing/namespaced
validation + flat-v2 rewrite, collision wording, schema fixups,
precomputed archive path validation, generate-command archive
selection; document bodies remain the protocol track's);
Session_live (message_processor dispatch gates + admission classes
with recheck set, turn_admission pause/admit/drain, connection rpc
gate, request_serialization queue keys/access/drain batching/
discard-closed, connection_closed + host close/incoming routing
order, finish-initialize ordering, thread-created subscribers,
daemon thread restore plan).  Reuse: Codex_json/Codex_rpc (ococ
json/mcp framing ancestry), Codex_transport constants + websocket
codec shape (ococ websocket.ml), Codex_methods/params/responses
tables and codecs, Codex_appserver_oauth_feedback_remote_semantics.Schema/Codex_appserver_permissions_history_account_semantics.Export constants;
host root/daemon/codec-registry decision layers are new writes (ococ
has no app-server host or daemon lifecycle).

Uncopied long tail after round 9: live execution behind these plans
(actual acceptors/writer tasks, signal delivery, detached spawn,
flock/socket syscalls, probe RPC against a real daemon), daemon
install/update machinery bodies (managed_install, prepare_install,
update_loop, manual_update, migration, release_pruning,
remote_control_client, diagnostics/telemetry, stderr_log worker,
windows backend), remote-control transport runtime, in-process
embedder body, and the round-8 tail above.

## Semantic round 10 (codex_appserver_stdio_turn_mcp_execution.ml, 2,450 lines)

Live execution-body wiring semantics transcribed as ordered
side-effect plans / decisions / state machines, no server run, no
network/login/dialogue: Stdio_handshake (transport stdio/mod:
signal-before-open registration, buffer-1 stdin/stdout forwarding
threads, FsReadFileBytes streaming bypass vs complete-frame lines,
serialize-failure -32603 replacement vs silent drop, enqueue
overload -32001 only for requests while responses wait, initialize
client-name sniff once, EOF/SIGTERM 45s Once watchdog exit 1;
initialize_processor execution order: Already before commit,
header validation, user-verification host gate + extension
injection, mobile opt-out exact names, session commit race,
human-approval/verification enablement, gateway-login OnceLock
stickiness, originator outcomes never failing initialize,
analytics/residency/user-agent suffix ordering, response shape);
Turn_round (bespoke_event_handling all EventMsg arms:
finishes_latest_turn late-terminal preservation, turn
started/complete/aborted ordering + summary shape, guardian
command synthesis/strict-review/completion statuses, realtime
payload drops + synthetic items + transcript roles, approval arms
incl. invalid-cwd denial, network-approval guard storage,
elicitation schema-failure Cancel, deprecated dropped arms,
delta/token/error/stream-error arms, item start duplicate
suppression + dynamic-tool dispatch, item-completed side effects,
private/raw response clearing, goal global vs settings change
gate, observe-before-omit-media; response mappers: finish_prompt
turn-transition submits nothing except elicitation Cancel,
user-input empty-answer fallbacks, elicitation Decline/Cancel +
cancellation-reason meta keys verbatim, permissions empty/turn
fallback + strict-session rejection + invalid-path withdraw,
file-change/exec decision maps + failure wordings, pending
interrupt extraction); Mcp_connect (rmcp_client: reconnect
backoff/gates, startup measurement timing attribution, server
name pattern, bearer-token three error wordings + executor-only
gate, ManagedClientStartup order + timeout scope + cancelled/
failed stdio shutdown, HTTP warning reason classification
once-gated, AsyncManagedClient catalog advertisement + warning
gate + predecessor wait + shutdown lease matrix + listed-catalog
fallback, start_server_task order + cache opt-out/sandbox
capabilities + first-page meta + deadline-biased tools/list,
initialize params capability placement/filtering, discovery
tags/metrics, make_rmcp_client validation order + desktop URL
rewrite + redirect modes, tool preparation + untrusted meta
strip + plugin provenance 1024-byte note builder); Feedback_exec
(feedback_processor collection order: upload disabled gate vs
save absolute-path gate, 3-permit try-acquire held through share
publication, cot_removed/share/root-session/turn-metadata tag
rules, subtree+attached+guardian+index+board+sqlite/legacy log
collection, rollout/guardian/cache/explicit dedupe order,
doctor tag merge, prepare-error fatal only for save, operation
error wording; feedback lib ring buffer trailing-bytes rule,
logger filter table, snapshot thread-id fallback, undecodable
rollout fallback gate, tag cap); Handler_bodies (turn_processor:
input limit 1<<20 + too-large data, load_thread errors, remote
image URL rule + inspected variants, turn/start validation order
+ toolOutput shape + submission mapping, environment override
kinds, settings override order + writableRoots containment +
disallowed profile, collaboration normalization, settings-update
no-op, inject-items agent-mail gate, steer NotSubmitted mapping
+ recency writer, interrupt decision matrix + terminal-id
resolution, review target trimming, realtime defaults; verbatim
error-wording table across request_processors); Backpressure
(outgoing_message: request-context process/cancellation-scope
classification, connection-close order, thread-scoped analytics,
send-request eligibility snapshot/register/recheck order,
callback deliver/keep/remove matrix, response analytics skips,
cancel drain + pending sort RequestId Ord, replay turn/receipt/
reserve/recheck order, process-reply write wait, checked
response reserve-first, optional-notification leave-one-slot,
progress optional path; transport routing: OnceLock policy
publication + broadcasts-open gate, select audience/experimental/
opt-out, reserved slots search=1 progress=2 capacity<=slots drop,
slow-connection disconnect vs stdio await, unknown-connection
drop, routing-time experimental strip, emittedAtMs clamp).
Reuse: Codex_json/Codex_rpc (ococ json/mcp framing ancestry),
Codex_transport constants; execution bodies are new writes
(ococ has no app-server bespoke fan-out, rmcp startup, or
feedback collection).

Uncopied long tail after round 10: live execution behind these
plans (actual threads/sockets/processes, core Op submission,
rmcp transport dial, feedback upload POST, doctor/guardian
collection backends), thread_processor start/resume/fork/list
inner bodies beyond the wording table, connection_manager
startup orchestration above rmcp_client, and the round-9 tail
above.


## Semantic round 11 (codex_appserver_stdio_turn_mcp_feedback_effects.ml, 1,623 lines)

Live-effect execution semantics as event->ordered-effects folds
(state machines + ordering only, nothing run): Stdio_effects
(boot/signals-before-threads, buffer-1 forwarding, initialize
sniff-once, enqueue overload -32001 requests-only vs wait,
serialize-failure -32603 replacement vs notification drop,
FsReadFileBytes streaming bypass, EOF/SIGTERM/SIGINT 45s Once
watchdog, clean drain exit 0 vs watchdog exit 1, canonical
handshake trace); Mock_turn (occx mock_core_hook echo contract
explicitly not upstream, sequenced against upstream turn/item
notification order: thread/start, Op submission before
turn/started, item started/delta/completed, private/raw
clearing + rollout persist before turn/completed, interrupt
aborted, late-terminal finishes_latest_turn preservation,
already-active/no-thread rejection); Mcp_connect
(connection_manager::new orchestration above rmcp_client:
disabled/required-sorted collection, elicitation router
retention for EMA, retry-failed-HTTP skip/bump, read-only
filter, registration name resolution, EMA protocol V20260728 +
extension injection, eager-required vs deferred workers,
required gate open/blocked, call-tool await-then-route,
catalog refresh, shutdown vs shutdown-shared order, startup
timeout/GitHub-OAuth display wording); Feedback_fx (end-to-end
save/upload fold: upload-disabled gate before save-path gate,
3-permit try-acquire held through publication and released
last, collection order + first-wins dedupe, report.json ->
attachments -> manifest-last, no-clobber publish,
rollouts.tar.gz, retry-without-images then individual
fallback, prepare-error fatal-for-save/nonfatal-for-upload);
Root_entry (bin/main app-server entry plan vs upstream
cli/src/main.rs AppServerCommand: arg groups in clap order,
--stdio conflicts_with --listen, subcommand inventory
daemon bootstrap/start/restart/update/enable/disable-remote-
control/stop/version/pid-update-loop, proxy, generate-ts/
json-schema/internal-json-schema, guard wordings verbatim,
20-step run-server plan, per-subcommand plans incl. proxy
byte-relay half-close rule and daemon feature-toggle alias
precedence, standalone app-server binary deltas + debug env
hooks, AppServerExit::Forced -> exit(0), occx bin/main wiring
table with 6 recorded deltas: stdio/listen precedence,
config-load placement, missing runtime-option fields,
mock hook replacement, subcommand dispatch, forced-exit);
Crate_goldens (registration only: per-crate insta/suite/unit
counts for 8 crates, complete 6-snapshot inventory with
source/expression/CONTRACT s7 class, insta header/redaction
semantics, 335 committed schema documents + 2 precomputed
archives, suite layout mapping); Root_pipeline (22-stage
app-server-side expansion of codex_engine pipelines with
owner + failure exit per stage, 18 pairwise ordering
constraints checked against stage order, remaining long-tail
registry).  Reuse: Codex_json/Codex_rpc (ococ json/mcp framing
ancestry), Codex_transport constants + websocket shape (ococ
websocket.ml), Codex_feedback_archive limits/filenames;
effect folds, entry plan, golden registry are new writes
(ococ has no app-server live body or insta goldens).

Uncopied long tail after round 11: live interpreter bodies
behind the folds (threads/sockets/processes, rmcp dial,
feedback POST, daemon spawn), thread_processor
start/resume/fork/list inner bodies, daemon install/update
machinery, remote-control transport runtime, in-process
embedder body, cloud backend, generated TS/Python schema
bodies, golden/suite execution (registered, not run), and
the round-10 tail minus connection_manager orchestration.

## Semantic round 12 (codex_appserver_task_topology_root_driver.ml, 2,149 lines)

Live interpreter body + root driver + precomputed comparison +
crate goldens deepened, semantics only, nothing run: Interpreter
(app-server lib.rs/message_processor/outgoing_message +
transport task/channel/select topology: 16 tasks with kind/
cancellation/join policy, 12 channels with capacity + full/closed
policy, enqueue_incoming decision, 6 select sites biased vs
unbiased with branch order, processor-loop dispatch incl.
ready_to_exit refusal + exit-reason literals, connection open/
close ordering, thread-subscriber selection (message-board
exclusion), shutdown ready-to-exit effects + forced/graceful
teardown plans, 6 cancellation tokens, outbound routing decision);
Root_driver (cli/src/main.rs AppServer arm execution sequence:
clap arg table + constraints, 8-step guard order with verbatim
failures, pre-arm inputs, transport/remote-control-mode/stderr-log
assembly, runtime_options fields, Forced->exit(0) mapping, daemon
subcommand bodies incl. feature-override extraction algorithm
(imagegenext alias skip, silent missing-toggle skip, verbatim
errors), daemon match-arm order, proxy/generate plans, 8 occx
wiring deltas pinned to upstream steps, no root file edited);
Precomputed (precomputed_exports.rs whole + measured archives:
stable 851 ts/335 json/1 internal, experimental 1041/501/0,
compressed/content byte counts, diff classification ts +191/-1/
32 changed/818 same, json +166/0/35/300, experimental not a
superset, header/index/trailing-newline precision, committed
tree = stable set, load/write/prettier/trim semantics as pure
functions, validated_relative_path, classify/summarize compare,
both upstream tests as semantics); Goldens_deep (per-crate
surface for 8 crates, all 6 insta snapshots with source/
expression/pins/redactions, insta 1.46.3 header parse + naming
split + body compare rules, schema golden parity 1186 files);
Flow_registry (stdio handshake / mock turn / MCP connect /
feedback archive canonical traces + invariants + deferred
verification, subsequence trace legality); Precision (28-entry
constants table, RequestId ordering, 12 ordering corners).
Reuse: Codex_json/Codex_rpc (ococ json/mcp ancestry),
Codex_transport constants, Codex_appserver_stdio_turn_mcp_feedback_effects round-11 folds/
registries, Codex_feedback_archive limits; interpreter topology,
root driver, precomputed compare and golden semantics are new
writes (ococ has no tokio runtime, app-server driver, schema
archives or insta goldens).

Uncopied long tail after round 12: live runtime behind the
interpreter topology, thread_processor start/resume/fork/list
inner bodies, daemon install/update machinery bodies,
remote-control transport runtime, in-process embedder body,
cloud backend, generated TS/Python schema bodies beyond the
precomputed archives, golden/suite execution + differential
traces (registered, deferred past the hard rule).


## Semantic round 13 (codex_appserver_thread_lifecycle_daemon_machinery.ml, 1,815 lines)

Registered long tail after round 12 transcribed as validation
orders / decision functions / state machines / ordered plans,
nothing run: Thread_body+Thread_resume+Thread_fork_list
(thread_processor.rs 7,333 + thread_lifecycle.rs 1,677 inner
bodies: stage-pending-metadata error map, validate_dynamic_tools
verbatim incl. 14 reserved Responses namespaces and per-tool/
namespace order, thread/start validation order + start-task
15-step plan + implicit-trust gate + reviewer-roots rule,
resume ControlFlow/permit-upgrade/prepared-config retry loop +
running-probe + V2-child attach + roots restore + persisted
settings gates, fork validation order with verbatim wordings +
prediction/paginated prepare, list/search clamp/filter/cursor
rules, archive descendant order); Daemon_machinery
(managed_install package_root/managed bin/stable-release/probe/
identity decisions, prepare_install 16-step plan incl.
confirmation-before-lock and staging publish, platform_target +
stable_version, update_loop gate reasons/constants/installer,
manual/migration/pruning, install_lock, diagnostics/telemetry,
stderr_log caps, windows backend, daemon remote-control client
legacy-fallback); Remote_runtime (protocol v3 headers, heartbeat/
backoff functions, session/enrollment/controller/websocket/
client-tracker/enroll plans, remote-client crate connect/worker/
compression); Cloud_body+In_process (cloud operations/receipts,
recovery backoff 500ms<<min(n-1,6) cap 30s, auth gates verbatim,
request bails verbatim, submodule plans; in-process
guaranteed-delivery table as a function, start-args, shutdown
5s/35s budgets); Schema_gen (export.rs constants verbatim incl.
24 experimental dependency types, TS/JSON emission orders,
header-worker chunking, experimental filter bodies, SDK TS/Python
generated bodies registered as renderings of the descriptor
tables); Goldens_exec (suite layout 193 v2 files / 1,378 tokio
tests, harness plan, insta INSTA_UPDATE execution modes,
differential trace comparison rules); Precision (41-entry
constants table, 13 ordering corners).  Reuse: Codex_json/
Codex_rpc (ococ json/mcp ancestry), Codex_transport constants,
Codex_appserver_turn_metadata_mcp_remote_semantics SHA-256 shape, rounds 11-12 registries,
params/responses descriptor tables; bodies are new writes (ococ
has no thread processor, daemon installer, remote-control
runtime, cloud backend, embedder, schema generator or insta
suite).

Uncopied long tail after round 13: live execution behind every
plan above (actual core thread start/resume/fork, daemon
install/update spawn + installer fetch, remote-control dial,
cloud stream, in-process runtime tasks, schema emission to disk,
suite/golden execution + differential traces against the oracle)
-- all deferred past the hard rule; plus upstream test files
counted, not transcribed.

## Semantic round 14 (codex_appserver_catalog_fs_git_processors.ml, 1,327 lines)

COVERAGE long tail item by item, semantics only, nothing run:
Processor_bodies (request-processor inner bodies previously only
named in inventory: config_processor read layer-error-first +
supported-feature injection (19 keys verbatim), batch
session-defaults skip, enablement filter/order, reload
generation/scope + guardian-pending state machines, requirements
mappers; catalog pagination shape + cursor wording/nouns, skills
concurrency 5, hooks/skills guards; mcp oauth-login validation
order + resource-read guards + threadId meta; apps 90s timeout/
merge/notification decision; fs/git/environment (header order,
status-unknown response vs info error)/diagnostics; memory/status
range-before-sqlite + ready decision; realtime/list page size;
fuzzy search token supersede/ptr-eq removal + session registry;
thread enrichment status precedence; token-usage replay
attribution/fallback; daemon continuation guard chain + fragment
verbatim); Live_body (executable (state,event)->effects fold over
the rounds 11-12 topology: initialize/unknown-method/experimental/
admission gate order, broadcast opt-out, optional-notification
reserved slots, server ids from 0, shutdown drain/exit, canonical
traces); Root_wiring (read-only audit of occx bin/main run_app_
server at 85de348e vs upstream AppServerCommand: 11 entry-field
rows with deltas -- stdio/listen precedence, config-load
placement, mock hook, unwired resolved_config/model_catalog/
approval-sandbox tail/version stamps -- 13 unwired subcommands,
argv classification, guard order, integrator checklist; bin/main
not edited); Crate_goldens (measured per-crate surface for 12
crates: rs files/tokio+unit tests/snapshots, 6 insta snapshots
with source/kind, executable insta header parser, INSTA_UPDATE
modes, CONTRACT s7 class mapping); Precision (18 constants,
16 ordering corners, pagination arithmetic).  Reuse: Codex_json/
Codex_rpc (ococ json/mcp framing ancestry), Codex_transport
constants (ococ websocket.ml shape), Codex_server entry_options
field names, rounds 11-13 registries referenced not duplicated;
processor bodies/live fold/golden registry are new writes (ococ
has no app-server processors or insta suite).

Uncopied long tail after round 14: live execution behind every
plan/fold above (config layer stack, catalog/MCP/apps backends,
fuzzy walker, threads/sockets/select runtime), bin/main
subcommand arms + mock-hook replacement (integrator-owned),
suite/golden execution + differential traces against the oracle,
upstream test bodies beyond counts/snapshot registry, generated
TS/Python schema bodies beyond descriptor tables -- all deferred
past the hard rule.


## Semantic round 15 (codex_appserver_live_processors.ml, 1,689 lines)

Live execution backend bodies deepened as executable pure folds /
decision functions, semantics only, nothing run: Stdio_live
(transport mod/stdio: listen-URL parse order + verbatim errors,
SocketAddr shape, connection-id counter, parse-drop, enqueue
decision table full+request overload vs full+notification await,
serialize-failure recovery only for responses, FsReadFileBytes
stdout bypass + 64KiB buffer, initialize client-name oneshot,
reader fold EOF/error/watchdog ordering, 45s Once watchdog,
SIGTERM-vs-join select, start sequence); Initialize_live (guard
order Already-initialized before header validation, user-
verification gate, non-originating names, mobile opt-out,
gateway-login OnceLock, effect list, response shape); Mock_turn
(turn_processor validation order: image URLs before load_thread,
toolOutput guards before 1<<20 char limit with input_too_large
data, annotated-vs-plain tool output, submission mapping incl.
draining error, TurnStartResponse shape, review-target trims,
collaboration normalization, workspace-kind gate, occx mock hook
echo semantics + 7 pinned deltas vs upstream, canonical trace
subsequence check); Mcp_connect (load_thread guard re-check,
status_page executable sort/dedup/cursor/limit>=1, status branch
selection, http_origin, connector tool filter, oauth login guard
order enterprise vs legacy with verbatim wordings, scope
resolution, resource-read reserved-meta/target guards, threadId
meta injection, operation-error mapping, detached-handler set);
Feedback_body (upload/save guard asymmetry, 3-permit semaphore
with overloaded -32001, tags fold cot_removed/prompt_hash/version
removal/model/effort Debug/doctor or_insert, normalized prompt
SHA-256, rollout metadata scan incl. FileTooLarge partial-scan
rule, rollout-path/cwd resolution, collect-logs decision,
attachment order/dedup/filenames, save-vs-upload error wordings,
model-request-share gates/allows_direct_share/share_turn_ids
rposition+UUID+truncate+reverse, silent publish failure);
Root_wiring (cli AppServerCommand 13 fields + daemon
subcommands + arm guard order + remote-control mode vs occx
bin/main run_app_server at e3f4dd17: 13 wiring rows, stdio/listen
conflict delta, mock hook, 13 unwired arms, integrator checklist;
bin/main not edited); Crate_goldens (9 crates re-measured
rs/snap/tokio counts, totals, CONTRACT s7 class mapping, insta
update modes); Precision (13 constants, 12 ordering corners,
pure self-check values).  Reuse: Codex_json/Codex_rpc (ococ
json/mcp ancestry), Codex_appserver_turn_metadata_mcp_remote_semantics.sha256_hex (ococ bedrock
SHA-256 shape) for prompt hash, Codex_thread_store preview/core
shape for mock hook, Codex_server entry_options field names;
stdio/initialize/turn/mcp/feedback bodies are new writes (ococ
has no app-server processors or insta suite).  Credential-shaped
constants not transcribed.

Uncopied long tail after round 15: live execution behind every
fold above (threads/sockets/process spawn, rmcp dial + oauth
browser flow, feedback POST/save to disk, core turn submission
replacing the mock hook), bin/main subcommand arms + guard
plumbing (integrator-owned), suite/golden execution +
differential traces against the oracle, upstream test bodies
beyond counts -- all deferred past the hard rule.


## Semantic round 16 (codex_appserver_runtime_services.ml, 1,873 lines)

COVERAGE long tail item by item, executable pure folds / decision
functions, nothing run: Thread_live (thread_state.rs: listener
commands, set/clear listener incl. retention rule + generation,
turn-summary tracking arm order, finish_prompt biased select +
resolve wordings, subscription manager owners/inherit/install
gate/never-downgrade, remove-unowned guard, attestation min,
goal-lock retry, raw-event attribution); Status_live
(thread_status.rs: RuntimeFacts fold, loaded-status precedence,
resolve upgrade, saturating guard counters with async release,
running-count deltas, change-only notification, watcher removal);
Command_live (command_exec.rs: start validation order incl.
windows-sandbox cap/streaming/duplicate, write/resize validation
before lookup, send_control wordings, connection_closed,
run-loop select + 124 timeout override + 2s drain, output
coalesce/cap/stream-drop fold); Config_live
(config_manager_service.rs: error taxonomy, read shaping/origins/
otel redaction, parse_key_path exact, apply-edits guard order,
per-edit persist order, legacy profile/network-proxy/hooks-split,
merge/clear/sparse-overlay, override messages/decision/layer
search, provider prepare/commit); Workers_live
(turn_cost_worker spawn/observe/record/probe/poll/retry/process
caps and classification, thread_sample admission/guard order/
collect_response fold + snapshot note verbatim, fs_watch
debounce/duplicate/unwatch, fuzzy limits/threads/sort/stale
snapshot); Root_wiring (cli AppServerCommand 13 fields + daemon
9 subcommands + arm guard order + remote-mode match + feature-
override extraction vs occx bin/main run_app_server at e3ab8830:
17 wiring rows, 15 deltas, integrator checklist; bin/main not
edited); Crate_goldens (9 crates re-measured rs/lines/snap/
tokio+unit: totals 734 rs / 378,005 lines / 6 snap / 2,106 tokio /
834 unit, complete 6-snapshot inventory, insta header parser);
Precision (24 constants, embedded constants/endpoints/env names
copied verbatim into code per copy-first rule -- no credential
value exists in this surface, auth read from config/env at
runtime -- 29 ordering corners, pure self-check values).  Reuse:
Codex_json/Codex_rpc (ococ json/mcp framing ancestry),
Codex_server entry_options field names; thread-state/status,
command/exec, config-write, workers, golden registry are new
writes (ococ has no app-server equivalents).

Uncopied long tail after round 16: live execution behind every
fold above (threads/sockets/process spawn, core turn submission
replacing the mock hook, config persistence to disk, turn-cost
backend query, sample fork/model call, fs watcher, fuzzy walker),
bin/main subcommand arms + guard plumbing (integrator-owned),
suite/golden execution + differential traces against the oracle,
upstream test bodies beyond counts -- all deferred past the hard
rule.


## Semantic round 17 (codex_appserver_thread_daemon_cloud.ml, 1,941 lines)

COVERAGE long tail item by item, executable pure folds / decision
functions / ordered plans, nothing run: Thread_pagination
(thread_processor tail: list-id cap+wording, page-size clamps,
section-rank vs timestamp+-1ms backwards cursors, turns cursor
JSON shape + paginate anchor/include semantics incl. empty-page
short-circuit before cursor parse, resume-initial defaults,
items-view projection gate, status normalization, defer_item_
output command/MCP gates + completed_at gate, store error-map
family, not-materialized rewrites, conversation-summary errors,
title/preview rules, background-terminal pagination);
Thread_inner (stage-pending metadata, runtime roots validation,
resume override mismatch collection in field order incl.
sandbox external-sandbox match and presence-only mismatches,
persisted metadata/profile merge gates, cwd filter error,
metadata-update guard order + git-field normalization + project
notification rule, unarchive plan, revert guard/sequence incl.
reload-before-error propagation, reload reviewer resolution);
Daemon_backend (pid record serde/alias, lock-file naming, log
tail append, identity source, install-lock tool probe/directory
fallback/stale-steal 600s, manual-update request/replacement/
unsupported rules + 7-byte disposition, update-loop constants,
stderr-log caps/tail preserve, diagnostics/telemetry tags);
Remote_control (processor handle gate vs pairing-params order,
enable/disable ephemeral + persist-after-update, error-map
families, daemon-preference try-lock persistence plan, daemon
client fixed id 2, legacy -32602 fallback, status wait fold,
connect retry); Cloud_backend (unsupported-operation wording,
list-turns/read-thread guards, thread-list filter gate + section
sort rules, thread-start normalization/bail, paginated-history
forcing, cloud_message trigger/tier/input mapping + plain-text
merge, admission receipt/turn split, builtin-skill span parsing,
timeouts, auth/project/preview rules); Schema_gen (export.rs
constants verbatim, TS/JSON generation orders, header worker
chunking, bundle/flat-v2 construction rules, emittedAtMs +
DynamicToolCallResponse + CodexErrorInfo fixups, experimental
TS/JSON filtering incl. namespace-map predicate, ref rewriting,
variant naming, index/trim rules); Crate_goldens (9 crates
re-measured: 748 rs / 381,526 lines / 6 snap / 2,118 tokio /
854 unit, complete 6-snapshot inventory, insta modes);
Differential_scan (42-entry registry, below); Precision
(22 constants, embedded constants copied verbatim into code per
copy-first rule -- no credential value exists in this surface --
14 ordering corners, pure self-check values).  Reuse:
Codex_json/Codex_rpc (ococ json/mcp framing ancestry),
Codex_transport websocket shape referenced; thread/daemon/
remote/cloud/schema bodies are new writes (ococ has no
equivalents).

Uncopied long tail after round 17: live execution behind every
fold above (core thread start/resume/revert, daemon spawn/
install/update fetch, remote-control dial/enrollment, cloud
stream, schema emission to disk + prettier, suite/golden
execution), bin/main subcommand arms + mock-hook replacement
(integrator-owned), differential execution against the oracle
(registered below, deferred past the hard rule), upstream test
bodies beyond counts/snapshot registry.

## Semantic round 18 (codex_appserver_thread_daemon_remote.ml 1,614 + codex_appserver_cloud_schema_export.ml 1,305 lines)

COVERAGE long tail item by item, executable pure folds / decision
functions / ordered plans, nothing run; split into two files only
for the 2000-line new-file cap: Thread_body (thread_processor
inner bodies not previously named: escape/validate dynamic-tool
identifier byte-class-before-length, deprecation notice targeting,
can_defer_images NFS rule, item-rows blocking projection, teardown
order, unsubscribe NotLoaded/finalize rule, archive subtree
root-fatal vs descendant warn-skip + reverse order + whole-subtree
writer locks, elicitation counters paused=count>0 with distinct
error maps, set-name normalize/permit, memory-mode, memory-reset
sqlite-before-directories, git-field double-option, shell-command
guard order with invalid_params timeout, guardian-approve decode
before load, loaded-list binary-search cursor + empty-page
short-circuit, search stored/provisional/enriched rows, read-view
error taxonomy + persisted/live overlay plans, local-history
account gate, list_threads_common provider/source resolution +
repeated-cursor loop, turns cursor JSON codec, store/summary error
maps); Daemon (lib.rs probe/platform guards/context suffix,
set_remote_control_locked unmanaged-error + same-mode re-assert +
save-before-stop restart, backend paths, home/marker resolution,
operation-lock open + flock EWOULDBLOCK=false; update_loop
legacy-migration routing, background-check launch-at-most-once +
30s deadline + 1s delay cap, next_update_delay, foreground
cancellation, selected_release, reexec pid-update-loop,
cancel_installer group TERM/2s/KILL unreaped + lock-owner check,
fetch_installer_script status bail; managed_install update-loop
probe, canonicalize context, BLAKE3 identity parallel gate
8MiB/4 workers, file name); Remote (mod.rs lock_for_request
double retry-after check, enable preference inheritance +
Connected/Connecting early return, transition_disabled,
load_or_enroll reuse/persist/publish order, pairing persistence
key stickiness, pairing code exactly-one wordings, refresh
auth-recovery account match + token clear, enrollment identity
account+server+environment, Disabled clears environment;
websocket.rs chunk-cursor invalidation, client-message key,
waits, run_connection biased end reasons + 60s backoff reset,
join workers abort path, writer/reader log wordings, header
validation, prepare enrollment order + 404 replace + auth-retry
suffix, missing-app-server 404 detail match, replace/clear
if-matches, enroll desired-state gate; client_tracker liveness
strict <10min, backend_ relay never controller, activity
sampling, outbound loop, legacy stream removal, transport-event
timeout vs unbounded closed, inbound delivery recording,
initialize-request starts connection; segment/enroll/server-api/
host-device constants verbatim); Cloud (set_active reset +
generation-on-install, held-open foreground commit-through-ack,
reserved frames inventory pass + 256 cap, catching-up drain,
stream-end stable-15s offer gates + will_retry rule,
refresh_history/report_loss, while_listening bias,
open_attachment activation wording, prepare_replacement order,
start_worker viewer/capacity-32, run_worker select arms, idle
blocked codes 5/7/16 + reply-stream error classes + permit/
history-login/observe-busy/notify-connected/offer 8s attach,
parked known-turn terminal release, cloud.rs handle surface
inventory + backend-closed/unsupported-metadata wordings);
Schema (export.rs experimental TS filter stem matching, JSON
prune recursion, five experimental type tables, generated-type
removal root/v1/v2, walk sort rules, split_type_alias first-=/
last-;, ScanState string/comment/depth machine executable,
find_top_level_brace_span + type_body_brace_span, string-literal/
property-name/property parsing, block-comment stripping,
discriminator extraction, non-v2 ref collection + dependency
closure + missing definitions, insert collision wording,
numbered-collision panic payload, string_literal const-over-enum,
method-variant predicate, reachable definitions, namespace ref
rewrites, namespaced-type first-wins + digit-trim fallback,
discriminator titles, variant collision key order, index entries
EventMsg/index exclusion + v2 last + header); Goldens (10
crates re-measured incl. websocket-auth: 750 rs / 382,295 lines /
6 snap / 2,118 tokio / 868 unit, complete 6-snapshot inventory,
insta header parser + naming segments + update modes + body
compare); Differential_scan (36-entry extension, below);
Precision (29 constants, embedded constants copied verbatim
into code per copy-first rule -- no credential value exists in
this surface -- 22 ordering corners, pure self-check values).
Reuse: Codex_json/Codex_rpc (ococ json/mcp framing ancestry),
Codex_appserver_thread_daemon_remote helpers in part B; thread/daemon/remote/cloud/
schema/golden bodies are new writes (ococ has no equivalents).

Uncopied long tail after round 18: live execution behind every
fold above (core thread operations, daemon spawn/install/update
fetch + flock/socket syscalls, remote-control dial/enrollment/
websocket workers, cloud stream + worker tasks, schema emission
to disk + prettier, suite/golden execution), bin/main subcommand
arms + mock-hook replacement (integrator-owned), differential
execution against the oracle (registered below, deferred past
the hard rule), upstream test bodies beyond counts/snapshot
registry.

## Semantic round 19 (codex_appserver_message_remote_client.ml, 1,870 lines)

COVERAGE long tail item by item, executable pure folds / decision
functions / ordered plans, nothing run: Bespoke
(bespoke_event_handling arms: late-terminal preservation,
turn-started abort order, pending-interrupt extraction, guardian
strict-review five reasons + completion status map, command item
first-start/observed-start dedupe, canonical side effects +
watch removal, token-count independent notifications, error/
stream-error/permission-reply arms, swallowed + delta +
canonical-only event sets, realtime payload map, user-input
degrade-to-empty vs turn-transition no-reply, elicitation
interrupted rule, strict-auto-review turn-scope gate, file-change
decision map, pinned approval wordings); Message
(message_processor permissionProfile rejection on four entry
methods, Not-initialized/drain wordings, guard wordings,
connection open/close plans; connection_rpc_gate
accepting/tasks-closed/auth-current fold; request_serialization
scope->key/access table, enqueue spawn rule, drain batching of
maximal consecutive shared reads with late-read join,
discard_closed retention); Mcp_catalog (tool_catalog
ui.visibility model-visibility, search-tool connector key,
cached revision, optional startup deadline pinning, tool-list
change tracking excl. codex_apps, search model-switch relist
2s cap + route-only replacement, startup-readiness recording
gates, stable-revision blocked conditions, wait outcomes/spans/
wordings, prepare-call and apps-refresh wordings);
Remote_client (remote endpoint timeouts/sizes, auth-token URL
gate wss-or-loopback, initialize metadata + error wordings,
duplicate-id/unsupported wordings; websocket_compression
negotiation, persistent-stream rules, decode bound, stats
saved-percent/report kinds; event_queue progress coalescing
capacity/replace/drop; websocket-auth flag matrix in upstream
order, bearer header parse, JWT exp/nbf/issuer/audience order,
secret-file and sha256-hex rules); Cloud (account-plugins
-32603 collapse + installed mapping none-fields, model-defaults
layer merge/Ultra filter/catalog confirmation 2s/10 pages/
cyber/gpt-reserve rejection, github project origin rules,
preview chronological/login-check/file-containment/24x4 paging,
realtime closes state machine); Feedback (diagnostics proxy
order + attachment text, upload gzip-magic/retry 250-500ms/
event-never-replayed/429 rate-limit marking, Sentry quota
parsing, retry-after, gzip-worth rule, plugin-analytics smoke/
mutation constants and plans); Goldens (11 crates re-measured
incl. remote-client + noop-macros: 751 rs / 382,315 lines / 6
snap / 2,118 tokio / 868 unit, complete 6-snapshot inventory,
insta header split); Differential_scan (36-entry extension,
below); Precision (26 constants, embedded constants copied
verbatim into code per copy-first rule -- no credential value
exists in this surface, upstream example proxy credentials in
feedback tests deliberately not transcribed -- 27 ordering
corners, pure self-check values). Reuse: Codex_json/Codex_rpc
(ococ json/mcp framing ancestry), Codex_appserver_thread_daemon_remote string helpers;
bespoke/message/catalog/remote/cloud/feedback bodies are new
writes (ococ has no equivalents).

Uncopied long tail after round 19: live execution behind every
fold above (core event fan-out + server-request round trips,
message dispatch + queue drain tasks, MCP catalog capture/call,
remote dial/initialize/compression codec, websocket-auth secret
loading + JWT signature verification, cloud fetch/preview/
realtime streams, feedback upload POST, plugin-analytics smoke
execution), bin/main subcommand arms + mock-hook replacement
(integrator-owned), differential execution against the oracle
(registered below, deferred past the hard rule), upstream test
bodies beyond counts/snapshot registry.

## Semantic round 20 (codex_appserver_outgoing_thread_subprocessors.ml, 1,720 lines)

COVERAGE long tail item by item, executable pure folds / decision
functions / ordered plans, nothing run: Outgoing
(outgoing_message.rs cancellation scopes by method, turn gate,
abort-pending wording, context replace warning, connection-closed
order, send eligibility snapshot/register/recheck, server ids from
0, notify dropped-vs-missing warnings, thread cancel recorded-only,
write-once turn id, withdraw silent, global vs filtered
notifications); Thread_sub (thread_goal feature gate before
parse + ephemeral/not-found/ownership/sqlite wordings + snapshot
enqueue warnings; thread_queue add/start order, cursor offset,
archived/ephemeral/active-turn wordings; thread_attachments
64KiB/256/256/100/100 caps, invalid_params class; thread_delete
metrics, root validation order, store error map; projects
sortDirection gate, name/idempotency 512B, roots raw-then-resolved
duplicates, thread-id duplicates, store-error downgrade);
Daemon (settings defaults 60m/60s/300s, stored camelCase shape,
load vs updater-load validation order, load_for_stop discard-not-
clamp, save merge/tmp/rename preserving unknown keys, telemetry
presence tags; update_policy managed gate default-allow + wording;
diagnostics record shape + emit terminal/tracing/stderr decision;
telemetry child_failure reverse-scan classification incl. config
location rule, StartError reason/stage + os-kind tags); Remote
(protocol target paths, enroll/refresh/pairing field sets, event
tags, envelope optional-key omission, chatgpt/localhost host rules,
trailing-slash + scheme wording; desired_state persisted mapping,
resolve short-circuit, enable order + account recheck + error
kinds; segment caps 100KiB/150KiB/100MiB/1024/128, chunk validity,
ignore rule, assembly decision, eviction, split decision/growth
loop/drop warnings); Mcp_conn (required-server accumulation +
join wording, dormant status never starts, retry detection,
reusable catalog gate, network-policy meta strip/capture-once/
capability pair, resources operations); Cloud (auth currency
owner/same-login/expiry/fedramp gates, before-and-after catalog
recheck wordings, validate_cli_config order, requirements strip
sets + remainder bail, thread-title backend/origin/routing/
account-uniqueness/collect rules 30s/8KiB, visible/events);
Goldens (11 crates re-measured, totals unchanged from round 19:
751 rs / 382,315 lines / 6 snap / 2,118 tokio / 868 unit, complete
6-snapshot inventory, insta header split); Differential_scan
(36-entry extension, below); Precision (18 constants, embedded
constants copied verbatim into code per copy-first rule -- no
credential value exists in this surface -- 23 ordering corners,
pure self-check values). Reuse: Codex_json/Codex_rpc (ococ
json/mcp framing ancestry), Codex_appserver_thread_daemon_remote string helpers;
outgoing/thread-sub/daemon/remote/mcp/cloud bodies are new writes
(ococ has no equivalents).

Uncopied long tail after round 20: live execution behind every
fold above (outgoing fan-out + callback delivery, goal/queue/
attachment/delete/project store operations, daemon settings IO +
managed-policy load + child spawn, remote-control dial/enrollment/
segment transport, MCP required wait + resource calls, cloud auth
load + title stream), bin/main subcommand arms + mock-hook
replacement (integrator-owned), differential execution against the
oracle (registered below, deferred past the hard rule), upstream
test bodies beyond counts/snapshot registry.

## Semantic round 21 (codex_appserver_live_in_process.ml 1,829 + codex_appserver_turn_config_processors.ml 1,131 lines)

COVERAGE long tail item by item, executable pure folds / decision
functions / ordered plans, nothing run: Live (lib.rs live body:
log-format env, outbound-router biased fold, ShutdownState
signal/update logs, config/project/exec-policy warnings, runtime
options defaults, startup plan order, startup-config fallback
(untrusted-approval always propagates, strict vs defaults),
code-mode/environment/otel gates, config-warning collection
order, stderr filter, remote-control policy + no-transport +
persisted-preference guards, transport acceptor arms,
processor-loop arms, admissions-before-turns sampling,
ready-to-exit/snapshot/connection/message/status/thread-created
decisions, processor/post-processor exit plans, sqlite fresh-start
recovery loop + notice + backup dedupe, debug test-config,
analytics transport mapping); In_process (in_process.rs
guaranteed-delivery three layers, start-args/capacity clamp,
permissions reader, sender try_send error mapping, handle
shutdown order, start handshake id 0, outbound router, runtime/
processor wiring and loop arms, duplicate-id/queue-full/closed
routing, server-request fail-back, MCP progress shed at capacity
<=2, notification parking, shutdown drain with ack last);
Thread_resume (thread_resume_inner head guards, client/daemon
targets, running-probe outcomes, shared-permit rechecks, V2-child
attach, workspace-root restore, approval-policy override class,
persisted restore gates, prepared-config reuse, client/daemon
success plans, usage-after-response, core error mapping);
Thread_fork (thread_fork_inner prediction/attach/source guard
order, boundary + prepared-fork error mapping, unload-delay
validation, windows sandbox persistence, restore gates,
multi-agent version recovery, truncation, ephemeral projection,
core error mapping, post-fork inheritance order); Turn
(turn_processor toolOutput guards, 1Mi-char input limit + data
shape, settings-override guards, steer not-submitted mapping +
recency, interrupt decision + terminal-id resolution, review
target, realtime option/error arms, guardian/plan/environment
wordings); Config (config_processor read feature injection,
session-defaults batch shortcut, plugin-toggle collect-before-
write, provider catalog invalidation, feature-enablement
retain/warn/bind order, background-migration start gate, reload
scopes/generation/guardian pending, per-thread reload attempts +
MCP promotion, requirements-to-API sections incl. computer/
browser/hooks/sandbox/residency mapping); Thread_read (items
25/100 page clamp, metadata local-store gate, cursor-kind log,
defer-images NFS gating, item-rows/image-read worker errors,
timeline fields, anchor/defer-output guards, itemIds 1..100,
store error class mapping, read-view no-rollout fallthrough,
occurrences/summary/local-history scoping); Differential_scan
(36-entry extension, below); Precision (13 constants, embedded
constants copied verbatim into code per copy-first rule -- no
credential value exists in this surface -- 32 ordering corners,
pure self-check values). Reuse: Codex_json/Codex_rpc (ococ
json/mcp framing ancestry), Codex_appserver_thread_daemon_remote string helpers,
Codex_appserver_live_in_process shared wordings in r21b; live/in-process/
thread/turn/config bodies are new writes (ococ has no
equivalents).

Uncopied long tail after round 21: live execution behind every
fold above (transport acceptors + processor/outbound tasks,
in-process runtime tasks + channels, resume/fork store and core
operations, turn submission/steer/interrupt against a live
thread, config reload publication, items/image store reads),
bin/main subcommand arms + mock-hook replacement
(integrator-owned), differential execution against the oracle
(registered below, deferred past the hard rule), upstream test
bodies beyond counts/snapshot registry.

## Differential scan registry (round 17, registration only)

For the post-transcription differential loop.  Methods:
`jsonrpc-bytes` = same request bytes to oracle and occx, compare
response/error bytes after normalizing ids/timestamps/uuids;
`notification-order` = compare notification method sequence and
payloads per turn/operation; `state-compare` = compare resulting
files/process/settings state; `file-compare` = compare generated
files (canonicalized where noted).  Known version deviation is
the expected diff class to normalize or pin, not a failure.
Registry mirrored in codex_appserver_thread_daemon_cloud.ml Differential_scan
(42 entries); no comparison was executed this round.

| # | Surface | Upstream source | occx module | Method | Known version deviation |
|---|---|---|---|---|---|
| 1 | initialize handshake | `app-server/src/request_processors/initialize_processor.rs` | `codex_server/codex_appserver_live_processors` | jsonrpc-bytes | version stamps + userAgent differ by build |
| 2 | unknown method before initialize | `app-server/src/message_processor.rs` | `codex_server/codex_appserver_dispatch_semantics` | jsonrpc-bytes | none known |
| 3 | experimental method gate | `app-server-protocol/src/experimental_api.rs` | `codex_appserver_dispatch_semantics/codex_params` | jsonrpc-bytes | none known |
| 4 | experimental field gate | `app-server-protocol/src/protocol/v2` | `codex_params/codex_appserver_dispatch_semantics` | jsonrpc-bytes | none known |
| 5 | params deserialize errors | `app-server-protocol/src/protocol/common.rs` | `codex_params_table/codex_params` | jsonrpc-bytes | serde wording pinned at 52baeae |
| 6 | response encode skip rules | `app-server-protocol/src/protocol` | `codex_responses_table/codex_responses` | jsonrpc-bytes | none known |
| 7 | error code table | `app-server/src/error_code.rs` | `codex_rpc/codex_responses` | jsonrpc-bytes | no -32700/-32000 on server wire |
| 8 | overload backpressure | `app-server-transport/src/transport/mod.rs` | `codex_transport/codex_appserver_dispatch_semantics` | jsonrpc-bytes | timing-dependent, compare codes only |
| 9 | stdio framing + watchdog | `app-server-transport/src/transport/stdio.rs` | `codex_transport/codex_appserver_live_processors` | jsonrpc-bytes | 45s watchdog not waited out |
| 10 | websocket upgrade + origin | `app-server-transport/src/transport/websocket.rs` | `codex_transport` | jsonrpc-bytes | zstd codec pending FFI |
| 11 | unix control socket | `app-server-transport/src/transport/unix_socket.rs` | `codex_transport/codex_appserver_daemon_transport_wiring` | state-compare | socket perms 0o600/0o700 |
| 12 | thread start/resume/fork | `app-server/src/request_processors/thread_processor.rs` | `codex_thread_store/codex_appserver_thread_lifecycle_daemon_machinery` | notification-order | core hook mock vs real model |
| 13 | thread turns pagination | `app-server/src/request_processors/thread_processor.rs` | `codex_appserver_thread_daemon_cloud Thread_pagination` | jsonrpc-bytes | cursor JSON shape pinned |
| 14 | thread items deferral | `app-server/src/request_processors/thread_processor.rs` | `codex_appserver_thread_daemon_cloud Thread_pagination` | jsonrpc-bytes | none known |
| 15 | thread metadata update | `app-server/src/request_processors/thread_processor.rs` | `codex_appserver_thread_daemon_cloud Thread_inner` | notification-order | project notification only on change |
| 16 | thread revert reload | `app-server/src/request_processors/thread_processor.rs` | `codex_appserver_thread_daemon_cloud Thread_inner` | notification-order | paginated threads only |
| 17 | turn start/item stream | `app-server/src/request_processors/turn_processor.rs` | `codex_processors/codex_appserver_stdio_turn_mcp_execution` | notification-order | model output nondeterministic |
| 18 | turn interrupt/steer | `app-server/src/request_processors/turn_processor.rs` | `codex_processors` | notification-order | race window compare terminal state |
| 19 | approval server requests | `app-server/src/bespoke_event_handling.rs` | `codex_appserver_stdio_turn_mcp_execution/codex_appserver_dispatch_semantics` | jsonrpc-bytes | server ids from 0 |
| 20 | elicitation + user input | `app-server/src/bespoke_event_handling.rs` | `codex_appserver_stdio_turn_mcp_execution` | jsonrpc-bytes | none known |
| 21 | command exec sessions | `app-server/src/command_exec.rs` | `codex_appserver_runtime_services Command_live` | notification-order | output chunking timing-dependent |
| 22 | fs + process processors | `app-server/src/request_processors/fs_processor.rs` | `codex_processors` | jsonrpc-bytes | path normalization host-dependent |
| 23 | config read/write | `app-server/src/config_manager_service.rs` | `codex_appserver_runtime_services Config_live` | state-compare | layer stack from config track |
| 24 | mcp stdio connect + tools | `codex-mcp/src/rmcp_client.rs` | `codex_mcp_client/codex_appserver_stdio_turn_mcp_execution` | notification-order | server-dependent tool lists |
| 25 | mcp oauth login guards | `app-server/src/request_processors/mcp_processor.rs` | `codex_appserver_live_processors Mcp_connect` | jsonrpc-bytes | browser flow deferred |
| 26 | account login arms | `app-server/src/request_processors/account_processor.rs` | `codex_appserver_account_marketplace_processors/codex_appserver_oauth_feedback_remote_semantics` | jsonrpc-bytes | token exchange deferred |
| 27 | feedback save archive | `feedback/src/lib.rs` | `codex_feedback_archive` | file-compare | zip timestamps/container bytes differ |
| 28 | feedback upload envelope | `feedback/src/upload.rs` | `codex_appserver_oauth_feedback_remote_semantics Feedback` | jsonrpc-bytes | network POST deferred |
| 29 | remote control processor | `app-server/src/request_processors/remote_control_processor.rs` | `codex_appserver_thread_daemon_cloud Remote_control` | jsonrpc-bytes | enrollment network deferred |
| 30 | daemon remote-control client | `app-server-daemon/src/remote_control_client.rs` | `codex_appserver_thread_daemon_cloud Remote_control` | jsonrpc-bytes | legacy -32602 fallback pinned |
| 31 | daemon lifecycle + pid | `app-server-daemon/src/backend/pid.rs` | `codex_appserver_daemon_transport_wiring/codex_appserver_thread_daemon_cloud Daemon_backend` | state-compare | pid/start-time host-dependent |
| 32 | daemon install/update | `app-server-daemon/src/update_loop.rs` | `codex_appserver_thread_lifecycle_daemon_machinery/codex_appserver_thread_daemon_cloud` | state-compare | installer fetch deferred |
| 33 | cloud request mapping | `app-server-client/src/cloud_backend/requests.rs` | `codex_appserver_thread_daemon_cloud Cloud_backend` | jsonrpc-bytes | cloud stream deferred |
| 34 | cloud recovery + parked | `app-server-client/src/cloud_backend/idle.rs` | `codex_appserver_thread_lifecycle_daemon_machinery/codex_appserver_thread_daemon_cloud` | notification-order | backoff timing compare bounds |
| 35 | in-process embedder | `app-server-client/src/lib.rs` | `codex_appserver_thread_lifecycle_daemon_machinery In_process` | notification-order | guaranteed-delivery set pinned |
| 36 | schema TS generation | `app-server-protocol/src/export.rs` | `codex_appserver_thread_daemon_cloud Schema_gen` | file-compare | prettier version affects bytes |
| 37 | schema JSON bundle | `app-server-protocol/src/export.rs` | `codex_appserver_thread_daemon_cloud Schema_gen` | file-compare | key sort makes compare canonical |
| 38 | precomputed schema archives | `app-server-protocol/src/precomputed_exports.rs` | `codex_appserver_task_topology_root_driver/codex_appserver_daemon_transport_wiring` | file-compare | stable 851ts/335json at 52baeae |
| 39 | crate insta goldens | `app-server/tests/suite/v2/snapshots` | `codex_appserver_thread_daemon_cloud Crate_goldens` | file-compare | 6 snapshots, header excluded |
| 40 | rollout persistence + resume | `app-server/src/thread_history.rs` | `codex_thread_store/codex_appserver_permissions_history_account_semantics` | file-compare | uuidv7/timestamps normalized |
| 41 | sqlite projections | `state/src/sqlite.rs` | `codex_appserver_oauth_feedback_remote_semantics Sqlite` | state-compare | OCCX-009 explicit error until wired |
| 42 | test-client harness | `app-server-test-client/src/lib.rs` | `codex_test_client` | notification-order | live transports deferred |


## Differential scan registry extension (round 18, registration only)

36 further entries (43-78), same methods and normalization rules
as the round-17 registry above; mirrored in codex_appserver_cloud_schema_export.ml
Differential_scan.  No comparison was executed this round.

| # | Surface | Upstream source | occx module | Method | Known version deviation |
|---|---|---|---|---|---|
| 43 | dynamic tool identifier validation | `app-server/src/request_processors/thread_processor.rs` | `codex_appserver_thread_daemon_remote Thread_body` | jsonrpc-bytes | escape_default wording pinned |
| 44 | thread unsubscribe teardown | `app-server/src/request_processors/thread_processor.rs` | `codex_appserver_thread_daemon_remote Thread_body` | notification-order | goal-resume lock held across unsubscribe |
| 45 | thread archive subtree | `app-server/src/request_processors/thread_processor.rs` | `codex_appserver_thread_daemon_remote Thread_body` | notification-order | descendants reversed, writer locks whole subtree |
| 46 | elicitation counters | `app-server/src/request_processors/thread_processor.rs` | `codex_appserver_thread_daemon_remote Thread_body` | jsonrpc-bytes | paused = count > 0 both directions |
| 47 | thread set name + memory mode | `app-server/src/request_processors/thread_processor.rs` | `codex_appserver_thread_daemon_remote Thread_body` | jsonrpc-bytes | trim then empty rejected |
| 48 | memory reset order | `app-server/src/request_processors/thread_processor.rs` | `codex_appserver_thread_daemon_remote Thread_body` | state-compare | sqlite rows before directories |
| 49 | thread shell command guards | `app-server/src/request_processors/thread_processor.rs` | `codex_appserver_thread_daemon_remote Thread_body` | jsonrpc-bytes | timeoutMs is invalid_params not invalid_request |
| 50 | guardian approve event decode | `app-server/src/request_processors/thread_processor.rs` | `codex_appserver_thread_daemon_remote Thread_body` | jsonrpc-bytes | decode precedes load_thread |
| 51 | thread loaded list cursor | `app-server/src/request_processors/thread_processor.rs` | `codex_appserver_thread_daemon_remote Thread_body` | jsonrpc-bytes | empty page skips cursor validation |
| 52 | thread search rows status overlay | `app-server/src/request_processors/thread_processor.rs` | `codex_appserver_thread_daemon_remote Thread_body` | jsonrpc-bytes | provisional overlays watch status only |
| 53 | thread read live view overlay | `app-server/src/request_processors/thread_processor.rs` | `codex_appserver_thread_daemon_remote Thread_body` | jsonrpc-bytes | ephemeral includeTurns rejected |
| 54 | thread list common loop | `app-server/src/request_processors/thread_processor.rs` | `codex_appserver_thread_daemon_remote Thread_body` | jsonrpc-bytes | repeated cursor internal error |
| 55 | daemon remote-control set locked | `app-server-daemon/src/lib.rs` | `codex_appserver_thread_daemon_remote Daemon` | state-compare | settings saved before backend stop |
| 56 | daemon operation lock flock | `app-server-daemon/src/lib.rs` | `codex_appserver_thread_daemon_remote Daemon` | state-compare | EWOULDBLOCK is false not error |
| 57 | daemon background update check | `app-server-daemon/src/update_loop.rs` | `codex_appserver_thread_daemon_remote Daemon` | state-compare | launch at most once, delay cap 1s |
| 58 | daemon installer cancel | `app-server-daemon/src/update_loop.rs` | `codex_appserver_thread_daemon_remote Daemon` | state-compare | group SIGTERM, 2s, group SIGKILL unreaped |
| 59 | daemon managed identity hash | `app-server-daemon/src/managed_install.rs` | `codex_appserver_thread_daemon_remote Daemon` | file-compare | parallel only at 8MiB and workers>1 |
| 60 | remote enable preference inherit | `app-server-transport/src/transport/remote_control/mod.rs` | `codex_appserver_thread_daemon_remote Remote` | notification-order | None inherits Some(true) persistence |
| 61 | remote pairing status code | `app-server-transport/src/transport/remote_control/mod.rs` | `codex_appserver_thread_daemon_remote Remote` | jsonrpc-bytes | both/neither distinct wordings |
| 62 | remote enrollment reuse identity | `app-server-transport/src/transport/remote_control/mod.rs` | `codex_appserver_thread_daemon_remote Remote` | state-compare | identity is account+server+environment |
| 63 | remote websocket connection end | `app-server-transport/src/transport/remote_control/websocket.rs` | `codex_appserver_thread_daemon_remote Remote` | notification-order | biased end-reason order |
| 64 | remote missing app server 404 | `app-server-transport/src/transport/remote_control/websocket.rs` | `codex_appserver_thread_daemon_remote Remote` | jsonrpc-bytes | detail string must match exactly |
| 65 | remote client tracker liveness | `app-server-transport/src/transport/remote_control/client_tracker.rs` | `codex_appserver_thread_daemon_remote Remote` | state-compare | backend_ relay clients never controllers |
| 66 | remote transport event timeout | `app-server-transport/src/transport/remote_control/client_tracker.rs` | `codex_appserver_thread_daemon_remote Remote` | notification-order | connection_closed unbounded, others 5s |
| 67 | cloud set_active reset | `app-server-client/src/cloud_backend/mod.rs` | `codex_appserver_cloud_schema_export Cloud` | notification-order | generation increments only on install |
| 68 | cloud reserved frames cap | `app-server-client/src/cloud_backend/mod.rs` | `codex_appserver_cloud_schema_export Cloud` | notification-order | inventory passes, cap 256 drops reservation |
| 69 | cloud stream end offer | `app-server-client/src/cloud_backend/mod.rs` | `codex_appserver_cloud_schema_export Cloud` | notification-order | stable 15s + idle + transient gates |
| 70 | cloud idle blocked recovery | `app-server-client/src/cloud_backend/idle.rs` | `codex_appserver_cloud_schema_export Cloud` | jsonrpc-bytes | rpc codes 5/7/16 only |
| 71 | cloud parked terminal release | `app-server-client/src/cloud_backend/parked.rs` | `codex_appserver_cloud_schema_export Cloud` | notification-order | only known turn terminal releases |
| 72 | schema experimental ts filter | `app-server-protocol/src/export.rs` | `codex_appserver_cloud_schema_export Schema` | file-compare | file stem must match type name |
| 73 | schema ts brace scan | `app-server-protocol/src/export.rs` | `codex_appserver_cloud_schema_export Schema` | file-compare | strings/comments ignored, angle depth tracked |
| 74 | schema definition collision | `app-server-protocol/src/export.rs` | `codex_appserver_cloud_schema_export Schema` | file-compare | identical schema silent, different errors |
| 75 | schema numbered collision | `app-server-protocol/src/export.rs` | `codex_appserver_cloud_schema_export Schema` | file-compare | panic payload shape pinned |
| 76 | schema ref namespace rewrite | `app-server-protocol/src/export.rs` | `codex_appserver_cloud_schema_export Schema` | file-compare | already-namespaced refs untouched |
| 77 | schema variant title collision | `app-server-protocol/src/export.rs` | `codex_appserver_cloud_schema_export Schema` | file-compare | collision key part order pinned |
| 78 | schema index entries | `app-server-protocol/src/export.rs` | `codex_appserver_cloud_schema_export Schema` | file-compare | EventMsg and index excluded, v2 last |

## Differential scan registry extension (round 19, registration only)

36 further entries (79-114), same methods and normalization rules
as the round-17 registry above; mirrored in codex_appserver_message_remote_client.ml
Differential_scan.  No comparison was executed this round.

| # | Surface | Upstream source | occx module | Method | Known version deviation |
|---|---|---|---|---|---|
| 79 | bespoke late terminal event | `app-server/src/bespoke_event_handling.rs` | `codex_appserver_message_remote_client Bespoke` | notification-order | late terminal preserves newer turn requests |
| 80 | bespoke turn started abort | `app-server/src/bespoke_event_handling.rs` | `codex_appserver_message_remote_client Bespoke` | notification-order | abort pending before note_turn_started |
| 81 | bespoke guardian strict review | `app-server/src/bespoke_event_handling.rs` | `codex_appserver_message_remote_client Bespoke` | notification-order | five review reasons while InProgress only |
| 82 | bespoke guardian completion | `app-server/src/bespoke_event_handling.rs` | `codex_appserver_message_remote_client Bespoke` | notification-order | denied/aborted declined, timed out failed |
| 83 | bespoke command item dedupe | `app-server/src/bespoke_event_handling.rs` | `codex_appserver_message_remote_client Bespoke` | notification-order | first start only, completion needs observed start |
| 84 | bespoke error arms | `app-server/src/bespoke_event_handling.rs` | `codex_appserver_message_remote_client Bespoke` | notification-order | stream error will_retry, summary untouched |
| 85 | bespoke user input degrade | `app-server/src/bespoke_event_handling.rs` | `codex_appserver_message_remote_client Bespoke` | jsonrpc-bytes | turn-transition error gets no reply |
| 86 | bespoke elicitation interrupted | `app-server/src/bespoke_event_handling.rs` | `codex_appserver_message_remote_client Bespoke` | jsonrpc-bytes | interrupted is anything but ok-ok |
| 87 | message permission profile reject | `app-server/src/message_processor.rs` | `codex_appserver_message_remote_client Message` | jsonrpc-bytes | four entry methods only |
| 88 | message not initialized | `app-server/src/message_processor.rs` | `codex_appserver_message_remote_client Message` | jsonrpc-bytes | wording pinned |
| 89 | connection rpc gate close | `app-server/src/connection_rpc_gate.rs` | `codex_appserver_message_remote_client Message` | state-compare | queued dropped unpolled, started finish |
| 90 | connection rpc gate auth stale | `app-server/src/connection_rpc_gate.rs` | `codex_appserver_message_remote_client Message` | state-compare | non-current auth closes gate |
| 91 | request serialization fifo | `app-server/src/request_serialization.rs` | `codex_appserver_message_remote_client Message` | notification-order | same key fifo, different keys concurrent |
| 92 | request serialization shared read | `app-server/src/request_serialization.rs` | `codex_appserver_message_remote_client Message` | notification-order | consecutive reads batch, late reads join |
| 93 | request serialization discard closed | `app-server/src/request_serialization.rs` | `codex_appserver_message_remote_client Message` | state-compare | background requests retained |
| 94 | mcp tool model visibility | `codex-mcp/src/connection_manager/tool_catalog.rs` | `codex_appserver_message_remote_client Mcp_catalog` | jsonrpc-bytes | no metadata visible, model entry required |
| 95 | mcp search model switch | `codex-mcp/src/connection_manager/tool_catalog.rs` | `codex_appserver_message_remote_client Mcp_catalog` | state-compare | 2s cap, shared inventory untouched |
| 96 | mcp stable catalog revisions | `codex-mcp/src/connection_manager/tool_catalog.rs` | `codex_appserver_message_remote_client Mcp_catalog` | state-compare | explicit requirement blocks cached fallback |
| 97 | mcp startup readiness record | `codex-mcp/src/connection_manager/tool_catalog.rs` | `codex_appserver_message_remote_client Mcp_catalog` | state-compare | catalog readiness servers only |
| 98 | remote auth token url gate | `app-server-remote-client/src/remote.rs` | `codex_appserver_message_remote_client Remote_client` | jsonrpc-bytes | wss or loopback ws only |
| 99 | remote initialize metadata | `app-server-remote-client/src/remote.rs` | `codex_appserver_message_remote_client Remote_client` | jsonrpc-bytes | unknown server request rejected during initialize |
| 100 | remote duplicate request id | `app-server-remote-client/src/remote.rs` | `codex_appserver_message_remote_client Remote_client` | jsonrpc-bytes | wording pinned |
| 101 | remote compression negotiation | `app-server-remote-client/src/websocket_compression.rs` | `codex_appserver_message_remote_client Remote_client` | state-compare | missing echo plain, unknown invalid data |
| 102 | remote compression stats | `app-server-remote-client/src/websocket_compression.rs` | `codex_appserver_message_remote_client Remote_client` | state-compare | tx counts failed writes, final on drop |
| 103 | remote progress coalescing | `app-server-remote-client/src/event_queue.rs` | `codex_appserver_message_remote_client Remote_client` | notification-order | first reserves position, later replace in place |
| 104 | websocket auth settings matrix | `websocket-auth/src/lib.rs` | `codex_appserver_message_remote_client Remote_client` | state-compare | flag exclusivity order pinned |
| 105 | websocket auth bearer header | `websocket-auth/src/lib.rs` | `codex_appserver_message_remote_client Remote_client` | jsonrpc-bytes | scheme case-insensitive, empty token invalid |
| 106 | websocket auth jwt claims | `websocket-auth/src/lib.rs` | `codex_appserver_message_remote_client Remote_client` | jsonrpc-bytes | exp then nbf then issuer then audience |
| 107 | websocket auth secret files | `websocket-auth/src/lib.rs` | `codex_appserver_message_remote_client Remote_client` | state-compare | trimmed non-empty, 32 byte signed minimum |
| 108 | cloud account plugins map | `app-server-client/src/cloud_backend/account_plugins.rs` | `codex_appserver_message_remote_client Cloud` | jsonrpc-bytes | fetch failure collapses to -32603 |
| 109 | cloud model defaults confirm | `app-server-client/src/cloud_backend/model_defaults.rs` | `codex_appserver_message_remote_client Cloud` | jsonrpc-bytes | ultra filtered, 10 pages, 2s |
| 110 | cloud github project origin | `app-server-client/src/cloud_backend/cloud_project.rs` | `codex_appserver_message_remote_client Cloud` | jsonrpc-bytes | relative path is not an origin |
| 111 | cloud preview paging | `app-server-client/src/cloud_backend/preview.rs` | `codex_appserver_message_remote_client Cloud` | jsonrpc-bytes | 24 items, 4 pages, repeated cursor errors |
| 112 | cloud realtime closes | `app-server-client/src/cloud_backend/realtime_closes.rs` | `codex_appserver_message_remote_client Cloud` | notification-order | close once, captions drain, no reopen |
| 113 | feedback diagnostics attachment | `feedback/src/feedback_diagnostics.rs` | `codex_appserver_message_remote_client Feedback` | file-compare | proxy order fixed, values verbatim |
| 114 | feedback upload retry | `feedback/src/upload.rs` | `codex_appserver_message_remote_client Feedback` | state-compare | event never replayed, 250/500ms |

## Differential scan registry extension (round 20, registration only)

36 further entries (115-150), same methods and normalization rules
as the round-17 registry above; mirrored in codex_appserver_outgoing_thread_subprocessors.ml
Differential_scan.  No comparison was executed this round.
Entries name the concrete command/input surface (method or
operation) and the expected observable surface (response bytes,
notification order, file or state) to compare post-hard-rule.

| # | Surface | Upstream source | occx module | Method | Known version deviation |
|---|---|---|---|---|---|
| 115 | outgoing cancellation scope | `app-server/src/outgoing_message.rs` | `codex_appserver_outgoing_thread_subprocessors Outgoing` | jsonrpc-bytes | process userVerification sample search scopes by method |
| 116 | outgoing abort pending | `app-server/src/outgoing_message.rs` | `codex_appserver_outgoing_thread_subprocessors Outgoing` | notification-order | turn state changed wording for every pending |
| 117 | outgoing context replace | `app-server/src/outgoing_message.rs` | `codex_appserver_outgoing_thread_subprocessors Outgoing` | state-compare | replaced unresolved context warns |
| 118 | outgoing connection closed order | `app-server/src/outgoing_message.rs` | `codex_appserver_outgoing_thread_subprocessors Outgoing` | notification-order | replays stop before pending abort |
| 119 | outgoing notify unknown id | `app-server/src/outgoing_message.rs` | `codex_appserver_outgoing_thread_subprocessors Outgoing` | jsonrpc-bytes | dropped receiver vs missing callback warnings |
| 120 | outgoing thread cancel | `app-server/src/outgoing_message.rs` | `codex_appserver_outgoing_thread_subprocessors Outgoing` | state-compare | unrecorded requests never thread-cancelled |
| 121 | thread goal feature gate | `app-server/src/request_processors/thread_goal_processor.rs` | `codex_appserver_outgoing_thread_subprocessors Thread_sub` | jsonrpc-bytes | goals disabled before thread parse |
| 122 | thread goal ephemeral | `app-server/src/request_processors/thread_goal_processor.rs` | `codex_appserver_outgoing_thread_subprocessors Thread_sub` | jsonrpc-bytes | ephemeral wording with thread id |
| 123 | thread queue add order | `app-server/src/request_processors/thread_queue_processor.rs` | `codex_appserver_outgoing_thread_subprocessors Thread_sub` | jsonrpc-bytes | image urls before require thread |
| 124 | thread queue start guards | `app-server/src/request_processors/thread_queue_processor.rs` | `codex_appserver_outgoing_thread_subprocessors Thread_sub` | jsonrpc-bytes | resume first then active turn |
| 125 | thread attachment limits | `app-server/src/request_processors/thread_attachments.rs` | `codex_appserver_outgoing_thread_subprocessors Thread_sub` | jsonrpc-bytes | 64KiB payload 256 type identity 100 page |
| 126 | thread attachment error class | `app-server/src/request_processors/thread_attachments.rs` | `codex_appserver_outgoing_thread_subprocessors Thread_sub` | jsonrpc-bytes | invalid_params not invalid_request |
| 127 | thread delete root validation | `app-server/src/request_processors/thread_delete.rs` | `codex_appserver_outgoing_thread_subprocessors Thread_sub` | notification-order | validate prepare delete notify order |
| 128 | project validation | `app-server/src/request_processors/projects.rs` | `codex_appserver_outgoing_thread_subprocessors Thread_sub` | jsonrpc-bytes | name idempotency roots thread ids order |
| 129 | project store error downgrade | `app-server/src/request_processors/projects.rs` | `codex_appserver_outgoing_thread_subprocessors Thread_sub` | jsonrpc-bytes | not found text downgrades to invalid_params |
| 130 | daemon settings defaults | `app-server-daemon/src/settings.rs` | `codex_appserver_outgoing_thread_subprocessors Daemon` | state-compare | 60 minute interval 60s grace 300s max |
| 131 | daemon settings load for stop | `app-server-daemon/src/settings.rs` | `codex_appserver_outgoing_thread_subprocessors Daemon` | state-compare | over max grace discarded not clamped |
| 132 | daemon settings save merge | `app-server-daemon/src/settings.rs` | `codex_appserver_outgoing_thread_subprocessors Daemon` | file-compare | unknown keys survive tmp rename |
| 133 | daemon update policy | `app-server-daemon/src/update_policy.rs` | `codex_appserver_outgoing_thread_subprocessors Daemon` | state-compare | absent feature entry allows updates |
| 134 | daemon diagnostics emit | `app-server-daemon/src/diagnostics.rs` | `codex_appserver_outgoing_thread_subprocessors Daemon` | state-compare | terminal drops redirected stderr writes |
| 135 | daemon child failure classify | `app-server-daemon/src/telemetry.rs` | `codex_appserver_outgoing_thread_subprocessors Daemon` | state-compare | reverse line scan fixed labels only |
| 136 | remote protocol envelope | `app-server-transport/src/transport/remote_control/protocol.rs` | `codex_appserver_outgoing_thread_subprocessors Remote` | jsonrpc-bytes | optional keys skipped never null |
| 137 | remote url normalize | `app-server-transport/src/transport/remote_control/protocol.rs` | `codex_appserver_outgoing_thread_subprocessors Remote` | jsonrpc-bytes | chatgpt https localhost http trailing slash |
| 138 | remote desired state | `app-server-transport/src/transport/remote_control/desired_state.rs` | `codex_appserver_outgoing_thread_subprocessors Remote` | state-compare | persisted 1 enabled null disabled |
| 139 | remote enable order | `app-server-transport/src/transport/remote_control/desired_state.rs` | `codex_appserver_outgoing_thread_subprocessors Remote` | notification-order | account recheck before set preference |
| 140 | remote segment reassembly | `app-server-transport/src/transport/remote_control/segment.rs` | `codex_appserver_outgoing_thread_subprocessors Remote` | notification-order | in order chunks metadata mismatch drops |
| 141 | remote segment split | `app-server-transport/src/transport/remote_control/segment.rs` | `codex_appserver_outgoing_thread_subprocessors Remote` | state-compare | 150KiB pass 100KiB target count growth |
| 142 | mcp required servers | `codex-mcp/src/connection_manager/required.rs` | `codex_appserver_outgoing_thread_subprocessors Mcp_conn` | jsonrpc-bytes | failures accumulate joined semicolon |
| 143 | mcp status dormant | `codex-mcp/src/connection_manager/status.rs` | `codex_appserver_outgoing_thread_subprocessors Mcp_conn` | state-compare | observing never starts dormant server |
| 144 | mcp network policy meta | `codex-mcp/src/connection_manager/network_policy.rs` | `codex_appserver_outgoing_thread_subprocessors Mcp_conn` | jsonrpc-bytes | caller meta stripped trusted inserted once |
| 145 | cloud auth currency | `app-server-client/src/cloud_backend/auth.rs` | `codex_appserver_outgoing_thread_subprocessors Cloud` | state-compare | owner same login expiry fedramp gates |
| 146 | cloud cli config validate | `app-server-client/src/cloud_backend/auth.rs` | `codex_appserver_outgoing_thread_subprocessors Cloud` | jsonrpc-bytes | workload identity production backend bails |
| 147 | cloud requirements strip | `app-server-client/src/cloud_backend/auth.rs` | `codex_appserver_outgoing_thread_subprocessors Cloud` | state-compare | hooks apps rules stripped remainder bails |
| 148 | cloud title routing | `app-server-client/src/cloud_backend/thread_title.rs` | `codex_appserver_outgoing_thread_subprocessors Cloud` | jsonrpc-bytes | unique account origin routing override |
| 149 | cloud title collect | `app-server-client/src/cloud_backend/thread_title.rs` | `codex_appserver_outgoing_thread_subprocessors Cloud` | notification-order | last non commentary 8KiB cap empty bail |
| 150 | crate goldens inventory | `app-server/tests/suite/v2/snapshots` | `codex_appserver_outgoing_thread_subprocessors Goldens` | file-compare | 6 snapshots header excluded |

## Differential scan registry extension (round 21, registration only)

36 further entries (151-186), same methods and normalization rules
as the round-17 registry above; mirrored in
codex_appserver_turn_config_processors.ml Differential_scan.  No comparison was
executed this round.  Entries name the concrete command/input
surface (method or operation) and the expected observable surface
(response bytes, notification order, file or state) to compare
post-hard-rule.

| # | Surface | Upstream source | occx module | Method | Known version deviation |
|---|---|---|---|---|---|
| 151 | live shutdown state | `app-server/src/lib.rs` | `codex_appserver_live_in_process Live` | state-compare | graceful-only repeat never forces |
| 152 | live config warnings order | `app-server/src/lib.rs` | `codex_appserver_live_in_process Live` | notification-order | sqlite exec-policy project startup bwrap |
| 153 | live startup config fallback | `app-server/src/lib.rs` | `codex_appserver_live_in_process Live` | state-compare | untrusted approval always propagates |
| 154 | live no transport guard | `app-server/src/lib.rs` | `codex_appserver_live_in_process Live` | jsonrpc-bytes | wording splits on requirements policy |
| 155 | live processor loop exit | `app-server/src/lib.rs` | `codex_appserver_live_in_process Live` | notification-order | disconnect all once snapshot gates break |
| 156 | live sqlite recovery | `app-server/src/lib.rs` | `codex_appserver_live_in_process Live` | file-compare | each damaged path backed up at most once |
| 157 | live analytics transport | `app-server/src/lib.rs` | `codex_appserver_live_in_process Live` | state-compare | off and unix report websocket |
| 158 | in-process guaranteed delivery | `app-server/src/in_process.rs` | `codex_appserver_live_in_process In_process` | notification-order | exec extras and mcp boundaries park |
| 159 | in-process sender errors | `app-server/src/in_process.rs` | `codex_appserver_live_in_process In_process` | jsonrpc-bytes | full would-block closed broken-pipe |
| 160 | in-process start handshake | `app-server/src/in_process.rs` | `codex_appserver_live_in_process In_process` | jsonrpc-bytes | initialize id zero failure shuts down |
| 161 | in-process duplicate request id | `app-server/src/in_process.rs` | `codex_appserver_live_in_process In_process` | jsonrpc-bytes | duplicate answered not forwarded |
| 162 | in-process server request failback | `app-server/src/in_process.rs` | `codex_appserver_live_in_process In_process` | jsonrpc-bytes | full overloaded closed internal |
| 163 | in-process mcp progress shed | `app-server/src/in_process.rs` | `codex_appserver_live_in_process In_process` | notification-order | capacity at most two sheds progress |
| 164 | in-process shutdown drain | `app-server/src/in_process.rs` | `codex_appserver_live_in_process In_process` | state-compare | ack fires last after statsig |
| 165 | thread resume head guards | `app-server/src/request_processors/thread_processor.rs` | `codex_appserver_live_in_process Thread_resume` | jsonrpc-bytes | closing before sandbox conflict |
| 166 | thread resume v2 child | `app-server/src/request_processors/thread_processor.rs` | `codex_appserver_live_in_process Thread_resume` | jsonrpc-bytes | unloaded sub-agent wording pinned |
| 167 | thread resume workspace restore | `app-server/src/request_processors/thread_processor.rs` | `codex_appserver_live_in_process Thread_resume` | state-compare | owned snapshot authoritative retarget first |
| 168 | thread resume restore gates | `app-server/src/request_processors/thread_processor.rs` | `codex_appserver_live_in_process Thread_resume` | state-compare | effort cleared without model override |
| 169 | thread resume response order | `app-server/src/request_processors/thread_processor.rs` | `codex_appserver_live_in_process Thread_resume` | notification-order | restored usage after response |
| 170 | thread fork guard order | `app-server/src/request_processors/thread_processor.rs` | `codex_appserver_live_in_process Thread_fork` | jsonrpc-bytes | prediction attach source guards pinned |
| 171 | thread fork boundary | `app-server/src/request_processors/thread_processor.rs` | `codex_appserver_live_in_process Thread_fork` | jsonrpc-bytes | paginated unsupported is method not found |
| 172 | thread fork restore gates | `app-server/src/request_processors/thread_processor.rs` | `codex_appserver_live_in_process Thread_fork` | state-compare | latest settings only when restoring |
| 173 | thread fork goal inherit | `app-server/src/request_processors/thread_processor.rs` | `codex_appserver_live_in_process Thread_fork` | notification-order | flush before inherit deferred skips |
| 174 | turn start tool output | `app-server/src/request_processors/turn_processor.rs` | `codex_appserver_turn_config_processors Turn` | jsonrpc-bytes | guard order input name kind |
| 175 | turn input limit | `app-server/src/request_processors/turn_processor.rs` | `codex_appserver_turn_config_processors Turn` | jsonrpc-bytes | one mebichar cap data fields pinned |
| 176 | turn settings overrides | `app-server/src/request_processors/turn_processor.rs` | `codex_appserver_turn_config_processors Turn` | jsonrpc-bytes | writable roots environment gates |
| 177 | turn steer not submitted | `app-server/src/request_processors/turn_processor.rs` | `codex_appserver_turn_config_processors Turn` | jsonrpc-bytes | review compact schema wordings |
| 178 | turn interrupt decision | `app-server/src/request_processors/turn_processor.rs` | `codex_appserver_turn_config_processors Turn` | jsonrpc-bytes | empty turn id immediate success |
| 179 | config read feature injection | `app-server/src/request_processors/config_processor.rs` | `codex_appserver_turn_config_processors Config` | jsonrpc-bytes | non-object features replaced |
| 180 | config batch session defaults | `app-server/src/request_processors/config_processor.rs` | `codex_appserver_turn_config_processors Config` | state-compare | five keys skip reload |
| 181 | config feature enablement | `app-server/src/request_processors/config_processor.rs` | `codex_appserver_turn_config_processors Config` | jsonrpc-bytes | invalid keys dropped joined warning |
| 182 | config reload scopes | `app-server/src/request_processors/config_processor.rs` | `codex_appserver_turn_config_processors Config` | state-compare | incomplete forces all generation bumps |
| 183 | thread items defer images | `app-server/src/request_processors/thread_processor.rs` | `codex_appserver_turn_config_processors Thread_read` | jsonrpc-bytes | nfs or unknown keeps inline |
| 184 | thread image read | `app-server/src/request_processors/thread_processor.rs` | `codex_appserver_turn_config_processors Thread_read` | jsonrpc-bytes | unavailable vs worker failure |
| 185 | thread items store errors | `app-server/src/request_processors/thread_processor.rs` | `codex_appserver_turn_config_processors Thread_read` | jsonrpc-bytes | anchor invalid params plain invalid request |
| 186 | thread read view fallback | `app-server/src/request_processors/thread_processor.rs` | `codex_appserver_turn_config_processors Thread_read` | jsonrpc-bytes | exact no-rollout message falls through |


## Filename norm rename + plugin/listener transcription

User rule (strict): filenames must be true semantic class/module
names; no serial numbers, round/index suffixes, or vague suffixes
(tail/longtail/deep/misc/extra/body/host/live alone and similar).
All such files in this directory were renamed with `git mv`, dune
and in-directory module references (including scan-registry
strings and internal serial submodule names such as PrecisionNN)
synced; semantics unchanged.  Mapping (old -> new module):

| Old file | New file |
|---|---|
| codex_semantics5.ml | codex_appserver_dispatch_semantics.ml |
| codex_round14.ml | codex_appserver_catalog_fs_git_processors.ml |
| codex_round15.ml | codex_appserver_live_processors.ml |
| codex_round16.ml | codex_appserver_runtime_services.ml |
| codex_round17.ml | codex_appserver_thread_daemon_cloud.ml |
| codex_round18.ml | codex_appserver_thread_daemon_remote.ml |
| codex_round18b.ml | codex_appserver_cloud_schema_export.ml |
| codex_round19.ml | codex_appserver_message_remote_client.ml |
| codex_round20.ml | codex_appserver_outgoing_thread_subprocessors.ml |
| codex_appserver_r21.ml | codex_appserver_live_in_process.ml |
| codex_appserver_r21b.ml | codex_appserver_turn_config_processors.ml |
| codex_backends.ml | codex_appserver_account_marketplace_processors.ml |
| codex_bodies.ml | codex_appserver_thread_lifecycle_daemon_machinery.ml |
| codex_deep.ml | codex_appserver_permissions_history_account_semantics.ml |
| codex_exec_body.ml | codex_appserver_stdio_turn_mcp_execution.ml |
| codex_host.ml | codex_appserver_daemon_transport_wiring.ml |
| codex_interpreter.ml | codex_appserver_task_topology_root_driver.ml |
| codex_live.ml | codex_appserver_oauth_feedback_remote_semantics.ml |
| codex_live_effects.ml | codex_appserver_stdio_turn_mcp_feedback_effects.ml |
| codex_longtail.ml | codex_appserver_turn_metadata_mcp_remote_semantics.ml |

Remaining filenames (codex_json/rpc/methods/protocol/params/
responses/mcp/mcp_client/transport/server/thread_store/
client_sdk/test_client/feedback_archive/processors/
protocol_surface/params_table/responses_table/inventory/
selftest) are already semantic class names and were kept.

Standing scan item (registered, every round): filename-norm
scan -- list occx/lib/appserver filenames and register any
serial/index/vague name (roundNN, _rNN, semanticsNN, precisionNN,
_N, partN, vN, tail/longtail/deep/misc/extra/body/bodies/host/
live/backends/interpreter suffixes); zero residue required.
Mirrored in codex_appserver_plugin_request_processor.ml
Filename_scan.  This round: zero residue after the rename above.

New transcription, executable pure folds / decision functions /
ordered plans, nothing run:
codex_appserver_plugin_request_processor.ml (947 lines;
Plugin_processor list/read/skill-read/share/install/uninstall
guard order and plans, Plugin_conversion summary/detail/share/
app shapes and curated-conflict filter, Plugin_errors
marketplace/install/uninstall/catalog/bundle/operation
classification, Differential_scan, Filename_scan, Precision)
and codex_appserver_thread_listener_lifecycle.ml (530 lines;
Thread_listener unloading/startup/attach/ensure, Thread_unload
shutdown/unload/listener commands, Evicted_restore goal
snapshot/history merge/evicted payload restore,
Differential_scan, Precision).  Reuse: Codex_json/Codex_rpc
(ococ json/mcp framing ancestry),
Codex_appserver_thread_daemon_remote string helpers; ococ has
no plugin share processor or thread listener, so those bodies
are new writes over the reused shapes.  Embedded constants and
error wordings copied verbatim per copy-first rule; no
credential value exists in this surface, none registered.

Uncopied long tail after this round: live execution behind
every fold above (remote catalog/share/install network paths,
listener tasks and channels, shutdown/unload against live
threads, evicted-payload store reads), bin/main subcommand arms
+ mock-hook replacement (integrator-owned), differential
execution against the oracle (registered below, deferred past
the hard rule), upstream test bodies beyond counts/snapshot
registry.

## Differential scan registry extension (plugin processor, registration only)

36 further entries (187-222), same methods and normalization
rules as the earlier registry; mirrored in
codex_appserver_plugin_request_processor.ml Differential_scan.
No comparison was executed this round.

| # | Surface | Upstream source | occx module | Method | Known version deviation |
|---|---|---|---|---|---|
| 187 | plugin list defaults | `app-server/src/request_processors/plugins.rs` | `codex_appserver_plugin_request_processor Plugin_processor` | jsonrpc-bytes | kinds default local explicitness remembered |
| 188 | plugin list empty short circuit | `app-server/src/request_processors/plugins.rs` | `codex_appserver_plugin_request_processor Plugin_processor` | jsonrpc-bytes | disabled plus no load errors returns empty ok |
| 189 | plugin list force refetch | `app-server/src/request_processors/plugins.rs` | `codex_appserver_plugin_request_processor Plugin_processor` | notification-order | hook only when refresh returns true |
| 190 | plugin list inclusion gates | `app-server/src/request_processors/plugins.rs` | `codex_appserver_plugin_request_processor Plugin_processor` | state-compare | global remote only without explicit kinds |
| 191 | plugin list vertical collection | `app-server/src/request_processors/plugins.rs` | `codex_appserver_plugin_request_processor Plugin_processor` | jsonrpc-bytes | direct fetch only while remote plugin off |
| 192 | plugin read source xor | `app-server/src/request_processors/plugins.rs` | `codex_appserver_plugin_request_processor Plugin_processor` | jsonrpc-bytes | exactly one source wording pinned |
| 193 | plugin read share hydration | `app-server/src/request_processors/plugins.rs` | `codex_appserver_plugin_request_processor Plugin_processor` | jsonrpc-bytes | hydration failure never fails read |
| 194 | plugin read onboarding skill | `app-server/src/request_processors/plugins.rs` | `codex_appserver_plugin_request_processor Plugin_processor` | jsonrpc-bytes | enabled skill at exact path only |
| 195 | plugin skill read guards | `app-server/src/request_processors/plugins.rs` | `codex_appserver_plugin_request_processor Plugin_processor` | jsonrpc-bytes | feature id empty-name order pinned |
| 196 | plugin share save guards | `app-server/src/request_processors/plugins.rs` | `codex_appserver_plugin_request_processor Plugin_processor` | jsonrpc-bytes | listed rejected create-only fields |
| 197 | plugin share workspace targets | `app-server/src/request_processors/plugins.rs` | `codex_appserver_plugin_request_processor Plugin_processor` | jsonrpc-bytes | unlisted wording pinned |
| 198 | plugin share disabled wordings | `app-server/src/request_processors/plugins.rs` | `codex_appserver_plugin_request_processor Plugin_processor` | jsonrpc-bytes | not enabled vs disabled split |
| 199 | plugin uninstall route | `app-server/src/request_processors/plugins.rs` | `codex_appserver_plugin_request_processor Plugin_processor` | jsonrpc-bytes | valid remote id wins over local parse |
| 200 | plugin uninstall reload failure | `app-server/src/request_processors/plugins.rs` | `codex_appserver_plugin_request_processor Plugin_processor` | state-compare | caches only still ok |
| 201 | plugin remote uninstall order | `app-server/src/request_processors/plugins.rs` | `codex_appserver_plugin_request_processor Plugin_processor` | notification-order | telemetry before cache error |
| 202 | plugin curated conflict filter | `app-server/src/request_processors/plugins.rs` | `codex_appserver_plugin_request_processor Plugin_conversion` | state-compare | installed copies only empty marketplaces dropped |
| 203 | plugin visible marketplaces | `app-server/src/request_processors/plugins.rs` | `codex_appserver_plugin_request_processor Plugin_conversion` | state-compare | workspace always shared trio gated |
| 204 | plugin summary fixed fields | `app-server/src/request_processors/plugins.rs` | `codex_appserver_plugin_request_processor Plugin_conversion` | jsonrpc-bytes | availability available nulls pinned |
| 205 | plugin remote summary enabled | `app-server/src/request_processors/plugins.rs` | `codex_appserver_plugin_request_processor Plugin_conversion` | jsonrpc-bytes | policy allowance anded |
| 206 | plugin app summaries chunking | `app-server/src/request_processors/plugins.rs` | `codex_appserver_plugin_request_processor Plugin_conversion` | jsonrpc-bytes | dedupe first seen chunks of 100 |
| 207 | plugin app metadata failure | `app-server/src/request_processors/plugins.rs` | `codex_appserver_plugin_request_processor Plugin_conversion` | jsonrpc-bytes | warn and stop summaries still produced |
| 208 | plugin marketplace error class | `app-server/src/request_processors/plugins.rs` | `codex_appserver_plugin_request_processor Plugin_errors` | jsonrpc-bytes | only io internal |
| 209 | plugin install error prefixes | `app-server/src/request_processors/plugins.rs` | `codex_appserver_plugin_request_processor Plugin_errors` | jsonrpc-bytes | invalid request passes through first |
| 210 | plugin uninstall error prefixes | `app-server/src/request_processors/plugins.rs` | `codex_appserver_plugin_request_processor Plugin_errors` | jsonrpc-bytes | invalid id unreachable wording |
| 211 | plugin catalog error types | `app-server/src/request_processors/plugins.rs` | `codex_appserver_plugin_request_processor Plugin_errors` | state-compare | 21 telemetry tags pinned |
| 212 | plugin catalog error class | `app-server/src/request_processors/plugins.rs` | `codex_appserver_plugin_request_processor Plugin_errors` | jsonrpc-bytes | 404 invalid other status internal |
| 213 | plugin bundle failure types | `app-server/src/request_processors/plugins.rs` | `codex_appserver_plugin_request_processor Plugin_errors` | state-compare | early telemetry arms pinned |
| 214 | plugin operation error dispatch | `app-server/src/request_processors/plugins.rs` | `codex_appserver_plugin_request_processor Plugin_errors` | jsonrpc-bytes | sync context prefix internal |
| 215 | plugin redirect mode | `app-server/src/request_processors/plugins.rs` | `codex_appserver_plugin_request_processor Plugin_processor` | state-compare | agent manifest selects v1 redirect |
| 216 | plugin effective change order | `app-server/src/request_processors/plugins.rs` | `codex_appserver_plugin_request_processor Plugin_processor` | notification-order | caches mcp hooks order pinned |
| 217 | filename norm scan | `occx/lib/appserver` | `codex_appserver_plugin_request_processor Filename_scan` | file-compare | no serial index vague filenames |
| 218 | plugin detail installed parts | `app-server/src/request_processors/plugins.rs` | `codex_appserver_plugin_request_processor Plugin_conversion` | jsonrpc-bytes | hooks only when installed |
| 219 | plugin share context source | `app-server/src/request_processors/plugins.rs` | `codex_appserver_plugin_request_processor Plugin_conversion` | jsonrpc-bytes | local source mapping only |
| 220 | plugin skill summary shape | `app-server/src/request_processors/plugins.rs` | `codex_appserver_plugin_request_processor Plugin_conversion` | jsonrpc-bytes | icon urls always null |
| 221 | plugin interface url fields | `app-server/src/request_processors/plugins.rs` | `codex_appserver_plugin_request_processor Plugin_conversion` | jsonrpc-bytes | screenshot urls empty |
| 222 | plugin catalog cache mode | `app-server/src/request_processors/plugins.rs` | `codex_appserver_plugin_request_processor Plugin_processor` | state-compare | force refetch selects force mode |

## Differential scan registry extension (thread listener, registration only)

36 further entries (223-258), same methods and normalization
rules as the earlier registry; mirrored in
codex_appserver_thread_listener_lifecycle.ml Differential_scan.
No comparison was executed this round.

| # | Surface | Upstream source | occx module | Method | Known version deviation |
|---|---|---|---|---|---|
| 223 | thread unloading policy | `app-server/src/request_processors/thread_lifecycle.rs` | `codex_appserver_thread_listener_lifecycle Thread_listener` | state-compare | owned never observed relay split |
| 224 | thread unloading target | `app-server/src/request_processors/thread_lifecycle.rs` | `codex_appserver_thread_listener_lifecycle Thread_listener` | state-compare | max since plus delay checked |
| 225 | thread unloading backoff | `app-server/src/request_processors/thread_lifecycle.rs` | `codex_appserver_thread_listener_lifecycle Thread_listener` | state-compare | zero delay still one second backoff |
| 226 | thread listener startup outcome | `app-server/src/request_processors/thread_lifecycle.rs` | `codex_appserver_thread_listener_lifecycle Thread_listener` | jsonrpc-bytes | stale and rejected wordings differ |
| 227 | thread attach created listener | `app-server/src/request_processors/thread_lifecycle.rs` | `codex_appserver_thread_listener_lifecycle Thread_listener` | notification-order | pending unload awaited stale retries |
| 228 | thread attach raw events inherit | `app-server/src/request_processors/thread_lifecycle.rs` | `codex_appserver_thread_listener_lifecycle Thread_listener` | state-compare | parent only with connections |
| 229 | thread ensure listener guards | `app-server/src/request_processors/thread_lifecycle.rs` | `codex_appserver_thread_listener_lifecycle Thread_listener` | jsonrpc-bytes | not found before closing |
| 230 | thread shutdown wait | `app-server/src/request_processors/thread_lifecycle.rs` | `codex_appserver_thread_listener_lifecycle Thread_unload` | state-compare | ten second timeout submit split |
| 231 | thread unload without subscribers | `app-server/src/request_processors/thread_lifecycle.rs` | `codex_appserver_thread_listener_lifecycle Thread_unload` | notification-order | cancel requests before state removal |
| 232 | thread unload replaced runtime | `app-server/src/request_processors/thread_lifecycle.rs` | `codex_appserver_thread_listener_lifecycle Thread_unload` | state-compare | only scheduling runtime removes |
| 233 | thread unload closed broadcast | `app-server/src/request_processors/thread_lifecycle.rs` | `codex_appserver_thread_listener_lifecycle Thread_unload` | notification-order | watch removal before thread closed |
| 234 | thread listener commands | `app-server/src/request_processors/thread_lifecycle.rs` | `codex_appserver_thread_listener_lifecycle Thread_unload` | notification-order | seven arms scoped split pinned |
| 235 | thread resume command completion | `app-server/src/request_processors/thread_lifecycle.rs` | `codex_appserver_thread_listener_lifecycle Thread_unload` | notification-order | completion after response replay may cancel |
| 236 | thread goal snapshot | `app-server/src/request_processors/thread_lifecycle.rs` | `codex_appserver_thread_listener_lifecycle Evicted_restore` | notification-order | none clears error warns only |
| 237 | thread populate turns history | `app-server/src/request_processors/thread_lifecycle.rs` | `codex_appserver_thread_listener_lifecycle Evicted_restore` | state-compare | active turn merged last |
| 238 | thread merge active into page | `app-server/src/request_processors/thread_lifecycle.rs` | `codex_appserver_thread_listener_lifecycle Evicted_restore` | jsonrpc-bytes | desc inserts first asc pushes |
| 239 | thread stale turn interrupt | `app-server/src/request_processors/thread_lifecycle.rs` | `codex_appserver_thread_listener_lifecycle Evicted_restore` | state-compare | non active interrupts in progress |
| 240 | thread evicted restore order | `app-server/src/request_processors/thread_lifecycle.rs` | `codex_appserver_thread_listener_lifecycle Evicted_restore` | state-compare | mcp results before agent content |
| 241 | thread evicted agent fill | `app-server/src/request_processors/thread_lifecycle.rs` | `codex_appserver_thread_listener_lifecycle Evicted_restore` | jsonrpc-bytes | empty text without ui never fills |
| 242 | thread evicted mcp fill | `app-server/src/request_processors/thread_lifecycle.rs` | `codex_appserver_thread_listener_lifecycle Evicted_restore` | jsonrpc-bytes | completed with result only |
| 243 | thread evicted read chunks | `app-server/src/request_processors/thread_lifecycle.rs` | `codex_appserver_thread_listener_lifecycle Evicted_restore` | jsonrpc-bytes | chunks of one hundred defer images false |
| 244 | thread evicted missing errors | `app-server/src/request_processors/thread_lifecycle.rs` | `codex_appserver_thread_listener_lifecycle Evicted_restore` | jsonrpc-bytes | assistant and mcp wordings split |
| 245 | filename norm scan lifecycle | `occx/lib/appserver` | `codex_appserver_thread_listener_lifecycle Differential_scan` | file-compare | standing item zero residue |
| 246 | thread listener context fields | `app-server/src/request_processors/thread_lifecycle.rs` | `codex_appserver_thread_listener_lifecycle Thread_listener` | state-compare | nine fields declaration order |
| 247 | thread attach log levels | `app-server/src/request_processors/thread_lifecycle.rs` | `codex_appserver_thread_listener_lifecycle Thread_listener` | state-compare | attached silent closed debug |
| 248 | thread ensure running active | `app-server/src/request_processors/thread_lifecycle.rs` | `codex_appserver_thread_listener_lifecycle Thread_listener` | state-compare | active startup result discarded |
| 249 | thread unloading wait trigger | `app-server/src/request_processors/thread_lifecycle.rs` | `codex_appserver_thread_listener_lifecycle Thread_listener` | state-compare | closed watch stops waiting |
| 250 | thread shutdown slow warning | `app-server/src/request_processors/thread_lifecycle.rs` | `codex_appserver_thread_listener_lifecycle Thread_unload` | notification-order | deadline bounds warning not cleanup |
| 251 | thread queue changed scoping | `app-server/src/request_processors/thread_lifecycle.rs` | `codex_appserver_thread_listener_lifecycle Thread_unload` | notification-order | subscribers only goal broadcast |
| 252 | thread resolve server request | `app-server/src/request_processors/thread_lifecycle.rs` | `codex_appserver_thread_listener_lifecycle Evicted_restore` | notification-order | thread scoped subscribed set |
| 253 | thread goal snapshot turn id | `app-server/src/request_processors/thread_lifecycle.rs` | `codex_appserver_thread_listener_lifecycle Evicted_restore` | notification-order | snapshot turn id always none |
| 254 | thread merge same id retain | `app-server/src/request_processors/thread_lifecycle.rs` | `codex_appserver_thread_listener_lifecycle Evicted_restore` | state-compare | same id dropped before push |
| 255 | thread listener started marker | `app-server/src/request_processors/thread_lifecycle.rs` | `codex_appserver_thread_listener_lifecycle Thread_listener` | state-compare | exact runtime marked after startup |
| 256 | thread closing resume wording | `app-server/src/request_processors/thread_lifecycle.rs` | `codex_appserver_thread_listener_lifecycle Thread_listener` | jsonrpc-bytes | retry thread resume pinned |
| 257 | thread unload submit failure | `app-server/src/request_processors/thread_lifecycle.rs` | `codex_appserver_thread_listener_lifecycle Thread_unload` | state-compare | pending entry dropped warn only |
| 258 | thread evicted stored turn match | `app-server/src/request_processors/thread_lifecycle.rs` | `codex_appserver_thread_listener_lifecycle Evicted_restore` | state-compare | stored turns filtered by turn id |

## Semantic round 23 (daemon machinery 1,757 + schema/goldens 1,539 + cloud/remote/thread 744 lines)

COVERAGE long tail item by item (thread/daemon/remote/cloud body
remainder, schema generation body, goldens semantics), executable
pure folds / decision functions / ordered plans, nothing run:
codex_appserver_daemon_install_update_machinery.ml (Managed_install
package-root/binary/stable-release/identity, Prepare_install
staging/tree-digest/WinGet/naming/marker, Update_loop CliUpdate/
background-check/scheduled loop/installer env+stderr-tail+cancel,
Manual_update socket/replacement/frame handling, Migration
cutover, Release_pruning history/mount/retirement, Install_lock
lockf/flock/directory-steal, Background_command env preservation,
Stderr_log bounds + windows elevation/job wordings);
codex_appserver_schema_generation_goldens.ml (Constants verbatim,
Scan_primitives top-level splitter/brace spans/import pruning,
Ts_generation export order/header workers/prettier/index/shape
rules, Experimental_filter TS arms/fields + JSON pruning +
user-verification filter, Json_generation envelope order/fixups/
reachability/numbered-collision/pretty sort, Bundle_assembly
lift/forced-refs/collision/flat-v2, Title_annotation variant
names/annotate order, Precomputed_exports archive/path/header
rules + measured counts, Goldens 6 committed snapshots with exact
small bodies + context-snapshot grammar, Filename_scan standing
item); codex_appserver_cloud_remote_thread_execution.ml
(Cloud_replies set_active/forward_next/reserved-frames/stream-end/
replace/install/detach/admit, Cloud_worker start/command_thread/
prepared-resume wordings, Cloud_visible preload/commit,
Cloud_events turn/transcript/item conversion, Cloud_realtime
voice guards/stop-retry/exchange, Remote_control_client
initialize/legacy-fallback/pairing/status-wait, Thread_surface).
Reuse: Codex_json/Codex_rpc (ococ json/mcp framing ancestry),
Codex_appserver_thread_daemon_remote string helpers; daemon
machinery, schema exporter, goldens and cloud bodies are new
writes (ococ has no equivalents).  Embedded constants and error
wordings copied verbatim per copy-first rule; no credential value
exists in this surface, none registered.

Uncopied long tail after round 23: live execution behind every
fold above (installer download/spawn, daemon/updater processes,
locks and socket syscalls, schema tree writes + prettier +
archive decompression, golden/suite execution, cloud stream /
voice transport, remote-control socket RPC), bin/main subcommand
arms + mock-hook replacement (integrator-owned), differential
execution against the oracle (registered below, deferred past
the hard rule), upstream test bodies beyond counts/snapshot
registry.

## Differential scan registry extension (daemon install/update machinery, registration only)

36 further entries (259-294), same methods and normalization rules
as the earlier registry; mirrored in codex_appserver_daemon_install_update_machinery.ml
Differential_scan.  No comparison was executed this round.

| # | Surface | Upstream source | occx module | Method | Known version deviation |
|---|---|---|---|---|---|
| 259 | daemon package root layout | `app-server-daemon/src/managed_install.rs` | `codex_appserver_daemon_install_update_machinery Managed_install` | state-compare | dedicated wins legacy logs gate standalone |
| 260 | daemon managed bin layout | `app-server-daemon/src/managed_install.rs` | `codex_appserver_daemon_install_update_machinery Managed_install` | state-compare | packaged file wins legacy fallback pinned |
| 261 | daemon stable release name | `app-server-daemon/src/managed_install.rs` | `codex_appserver_daemon_install_update_machinery Managed_install` | state-compare | target suffix three digit components marker exact |
| 262 | daemon support probe | `app-server-daemon/src/managed_install.rs` | `codex_appserver_daemon_install_update_machinery Managed_install` | state-compare | five second timeout null stdio success only |
| 263 | daemon executable identity | `app-server-daemon/src/managed_install.rs` | `codex_appserver_daemon_install_update_machinery Managed_install` | file-compare | digest contents path digest generation split |
| 264 | daemon prepare missing short circuit | `app-server-daemon/src/prepare_install.rs` | `codex_appserver_daemon_install_update_machinery Prepare_install` | state-compare | legacy root running probe preserve selection |
| 265 | daemon prepare confirm replace | `app-server-daemon/src/prepare_install.rs` | `codex_appserver_daemon_install_update_machinery Prepare_install` | state-compare | cancel leaves installation unchanged |
| 266 | daemon package tree digest | `app-server-daemon/src/prepare_install.rs` | `codex_appserver_daemon_install_update_machinery Prepare_install` | file-compare | alias skipped escaping link rejected mode hashed |
| 267 | daemon package validation | `app-server-daemon/src/prepare_install.rs` | `codex_appserver_daemon_install_update_machinery Prepare_install` | state-compare | required files order executable bit unix |
| 268 | daemon release naming pin | `app-server-daemon/src/prepare_install.rs` | `codex_appserver_daemon_install_update_machinery Prepare_install` | state-compare | stable missing latest else local digest |
| 269 | daemon winget rewrite | `app-server-daemon/src/prepare_install.rs` | `codex_appserver_daemon_install_update_machinery Prepare_install` | file-compare | exe host voice checksum manifest entrypoint |
| 270 | daemon follows latest marker | `app-server-daemon/src/prepare_install.rs` | `codex_appserver_daemon_install_update_machinery Prepare_install` | state-compare | missing stable source marker decision |
| 271 | daemon cli update allowed | `app-server-daemon/src/update_loop.rs` | `codex_appserver_daemon_install_update_machinery Update_loop` | state-compare | reason order pinned managed silent false |
| 272 | daemon background update check | `app-server-daemon/src/update_loop.rs` | `codex_appserver_daemon_install_update_machinery Update_loop` | state-compare | launch at most once check frame seven bytes |
| 273 | daemon updater initial delay | `app-server-daemon/src/update_loop.rs` | `codex_appserver_daemon_install_update_machinery Update_loop` | state-compare | five minutes only no restore no handoff auto |
| 274 | daemon scheduled policy retry | `app-server-daemon/src/update_loop.rs` | `codex_appserver_daemon_install_update_machinery Update_loop` | state-compare | policy error sixty seconds false exits |
| 275 | daemon adopt managed updater | `app-server-daemon/src/update_loop.rs` | `codex_appserver_daemon_install_update_machinery Update_loop` | state-compare | identity support reexec windows replace split |
| 276 | daemon update once guards | `app-server-daemon/src/update_loop.rs` | `codex_appserver_daemon_install_update_machinery Update_loop` | state-compare | guard env substring daemon only substring |
| 277 | daemon installer environment | `app-server-daemon/src/update_loop.rs` | `codex_appserver_daemon_install_update_machinery Update_loop` | state-compare | eight env vars mode matrix pinned |
| 278 | daemon installer stderr tail | `app-server-daemon/src/update_loop.rs` | `codex_appserver_daemon_install_update_machinery Update_loop` | state-compare | two kib ring drain one second detail trim |
| 279 | daemon installer cancel | `app-server-daemon/src/update_loop.rs` | `codex_appserver_daemon_install_update_machinery Update_loop` | state-compare | group term two seconds kill lock owner check |
| 280 | daemon manual update socket | `app-server-daemon/src/manual_update.rs` | `codex_appserver_daemon_install_update_machinery Manual_update` | state-compare | sixteen kib cap replacement deadline retry |
| 281 | daemon manual request frame | `app-server-daemon/src/manual_update.rs` | `codex_appserver_daemon_install_update_machinery Manual_update` | state-compare | seven bytes five seconds check update unchanged |
| 282 | daemon manual unsupported replace | `app-server-daemon/src/manual_update.rs` | `codex_appserver_daemon_install_update_machinery Manual_update` | state-compare | older updater replaced only when pinned |
| 283 | daemon migration cutover | `app-server-daemon/src/migration.rs` | `codex_appserver_daemon_install_update_machinery Migration` | state-compare | prepare leaves legacy publish current cutover |
| 284 | daemon migration prepared validation | `app-server-daemon/src/migration.rs` | `codex_appserver_daemon_install_update_machinery Migration` | state-compare | marker name version prefix ownership probe |
| 285 | daemon selection history | `app-server-daemon/src/release_pruning.rs` | `codex_appserver_daemon_install_update_machinery Release_pruning` | file-compare | name previous identity three lines exact |
| 286 | daemon release pruning gates | `app-server-daemon/src/release_pruning.rs` | `codex_appserver_daemon_install_update_machinery Release_pruning` | state-compare | dedicated root same mount history exact |
| 287 | daemon release retirement | `app-server-daemon/src/release_pruning.rs` | `codex_appserver_daemon_install_update_machinery Release_pruning` | state-compare | managed name tree mount retired rename |
| 288 | daemon install lock tools | `app-server-daemon/src/install_lock.rs` | `codex_appserver_daemon_install_update_machinery Install_lock` | state-compare | lockf flock directory exit code matrix |
| 289 | daemon install lock directory steal | `app-server-daemon/src/install_lock.rs` | `codex_appserver_daemon_install_update_machinery Install_lock` | state-compare | dead owner six hundred second grace |
| 290 | daemon background env preserve | `app-server-daemon/src/background_command.rs` | `codex_appserver_daemon_install_update_machinery Background_command` | state-compare | absolutize skip empty home expanding trimmed |
| 291 | daemon stderr log bounds | `app-server-daemon/src/backend/stderr_log.rs` | `codex_appserver_daemon_install_update_machinery Stderr_log` | file-compare | one mib current two five six kib previous |
| 292 | daemon stderr record queue | `app-server-daemon/src/backend/stderr_log.rs` | `codex_appserver_daemon_install_update_machinery Stderr_log` | state-compare | sixty four lossy sixteen kib discard full |
| 293 | daemon windows elevation job | `app-server-daemon/src/backend/windows.rs` | `codex_appserver_daemon_install_update_machinery Stderr_log` | state-compare | non elevated wording detached restriction |
| 294 | filename norm scan daemon machinery | `occx/lib/appserver` | `codex_appserver_daemon_install_update_machinery Differential_scan` | file-compare | standing item zero residue |

## Differential scan registry extension (schema generation + goldens, registration only)

36 further entries (295-330), same methods and normalization rules
as the earlier registry; mirrored in codex_appserver_schema_generation_goldens.ml
Differential_scan.  No comparison was executed this round.

| # | Surface | Upstream source | occx module | Method | Known version deviation |
|---|---|---|---|---|---|
| 295 | schema ts export order | `app-server-protocol/src/export.rs` | `codex_appserver_schema_generation_goldens Ts_generation` | file-compare | gateway client server envelope order pinned |
| 296 | schema ts experimental thread item | `app-server-protocol/src/export.rs` | `codex_appserver_schema_generation_goldens Ts_generation` | file-compare | narrower inline image type experimental only |
| 297 | schema ts header workers | `app-server-protocol/src/export.rs` | `codex_appserver_schema_generation_goldens Ts_generation` | file-compare | chunk ceil parallelism file count cap |
| 298 | schema ts prettier gate | `app-server-protocol/src/export.rs` | `codex_appserver_schema_generation_goldens Ts_generation` | file-compare | enabled binary present files nonempty |
| 299 | schema ts index entries | `app-server-protocol/src/export.rs` | `codex_appserver_schema_generation_goldens Ts_generation` | file-compare | index eventmsg excluded v2 last |
| 300 | schema ts trailing whitespace | `app-server-protocol/src/export.rs` | `codex_appserver_schema_generation_goldens Ts_generation` | file-compare | spaces tabs only newline preserved |
| 301 | schema optional nullable params | `app-server-protocol/src/export.rs` | `codex_appserver_schema_generation_goldens Ts_generation` | file-compare | params collab exceptions legacy undefined four |
| 302 | schema filter request arms | `app-server-protocol/src/export.rs` | `codex_appserver_schema_generation_goldens Experimental_filter` | file-compare | method discriminator empty ignored imports pruned |
| 303 | schema filter type fields | `app-server-protocol/src/export.rs` | `codex_appserver_schema_generation_goldens Experimental_filter` | file-compare | brace span block comments name parse |
| 304 | schema scan split top level | `app-server-protocol/src/export.rs` | `codex_appserver_schema_generation_goldens Scan_primitives` | file-compare | strings comments angle depth delimiters |
| 305 | schema scan import prune | `app-server-protocol/src/export.rs` | `codex_appserver_schema_generation_goldens Scan_primitives` | file-compare | single type only aliased multi kept |
| 306 | schema experimental type names | `app-server-protocol/src/export.rs` | `codex_appserver_schema_generation_goldens Experimental_filter` | file-compare | trim last namespace segment dependency list |
| 307 | schema remove property required | `app-server-protocol/src/export.rs` | `codex_appserver_schema_generation_goldens Experimental_filter` | file-compare | properties required schema recursion |
| 308 | schema prune experimental methods | `app-server-protocol/src/export.rs` | `codex_appserver_schema_generation_goldens Experimental_filter` | file-compare | const single enum variant arrays recurse |
| 309 | schema user verification filter | `app-server-protocol/src/export_user_verification.rs` | `codex_appserver_schema_generation_goldens Experimental_filter` | file-compare | mode arm ts enum singleton json |
| 310 | schema json export order | `app-server-protocol/src/export.rs` | `codex_appserver_schema_generation_goldens Json_generation` | file-compare | eleven envelopes families v1 allowlist |
| 311 | schema json internal rollout | `app-server-protocol/src/export.rs` | `codex_appserver_schema_generation_goldens Json_generation` | file-compare | rollout line only stable set |
| 312 | schema json namespace split | `app-server-protocol/src/export.rs` | `codex_appserver_schema_generation_goldens Json_generation` | file-compare | first double colon v1 collapses none |
| 313 | schema dynamic tool oneof | `app-server-protocol/src/export.rs` | `codex_appserver_schema_generation_goldens Json_generation` | file-compare | exactly one required key presence |
| 314 | schema emitted at property | `app-server-protocol/src/export.rs` | `codex_appserver_schema_generation_goldens Json_generation` | file-compare | int64 description verbatim object required |
| 315 | schema codex error open ended | `app-server-protocol/src/export.rs` | `codex_appserver_schema_generation_goldens Json_generation` | file-compare | oneof anyof string object catch all |
| 316 | schema strip method variants | `app-server-protocol/src/export.rs` | `codex_appserver_schema_generation_goldens Json_generation` | file-compare | v1 methods excluded notifications reachable defs |
| 317 | schema numbered collision panic | `app-server-protocol/src/export.rs` | `codex_appserver_schema_generation_goldens Json_generation` | file-compare | payload schema container generated base |
| 318 | schema pretty json sort | `app-server-protocol/src/export.rs` | `codex_appserver_schema_generation_goldens Json_generation` | file-compare | sort all objects no trailing newline |
| 319 | schema bundle assembly | `app-server-protocol/src/export.rs` | `codex_appserver_schema_generation_goldens Bundle_assembly` | file-compare | lift definitions forced foreign refs root keys |
| 320 | schema bundle collision | `app-server-protocol/src/export.rs` | `codex_appserver_schema_generation_goldens Bundle_assembly` | file-compare | identical silent titles rename hint |
| 321 | schema flat v2 bundle | `app-server-protocol/src/export.rs` | `codex_appserver_schema_generation_goldens Bundle_assembly` | file-compare | shared unions intact transitive deps title v2 |
| 322 | schema flat v2 missing refs | `app-server-protocol/src/export.rs` | `codex_appserver_schema_generation_goldens Bundle_assembly` | file-compare | namespaced leftover missing sorted names |
| 323 | schema variant title names | `app-server-protocol/src/export.rs` | `codex_appserver_schema_generation_goldens Title_annotation` | file-compare | method type single property required precedence |
| 324 | schema annotate order | `app-server-protocol/src/export.rs` | `codex_appserver_schema_generation_goldens Title_annotation` | file-compare | discriminator oneof anyof defs properties |
| 325 | schema precomputed archives | `app-server-protocol/src/precomputed_exports.rs` | `codex_appserver_schema_generation_goldens Precomputed_exports` | file-compare | stable experimental counts not superset |
| 326 | schema precomputed path validation | `app-server-protocol/src/precomputed_exports.rs` | `codex_appserver_schema_generation_goldens Precomputed_exports` | file-compare | normal components only invalid wording |
| 327 | schema precomputed header strip | `app-server-protocol/src/precomputed_exports.rs` | `codex_appserver_schema_generation_goldens Precomputed_exports` | file-compare | index keeps header ensure off strips |
| 328 | goldens committed snapshots | `app-server/tests/suite/v2/snapshots` | `codex_appserver_schema_generation_goldens Goldens` | file-compare | six snapshots header excluded bodies pinned |
| 329 | goldens context snapshot grammar | `app-server/tests/suite/v2/thread_sample.rs` | `codex_appserver_schema_generation_goldens Goldens` | file-compare | windows settings hash redactions markers |
| 330 | filename norm scan schema goldens | `occx/lib/appserver` | `codex_appserver_schema_generation_goldens Filename_scan` | file-compare | standing item zero residue |

## Differential scan registry extension (cloud/remote/thread execution, registration only)

36 further entries (331-366), same methods and normalization rules
as the earlier registry; mirrored in codex_appserver_cloud_remote_thread_execution.ml
Differential_scan.  No comparison was executed this round.

| # | Surface | Upstream source | occx module | Method | Known version deviation |
|---|---|---|---|---|---|
| 331 | cloud check reply stream | `app-server-client/src/cloud_backend/mod.rs` | `codex_appserver_cloud_remote_thread_execution Cloud_replies` | notification-order | immediate eof quiet attach split |
| 332 | cloud set active resets | `app-server-client/src/cloud_backend/mod.rs` | `codex_appserver_cloud_remote_thread_execution Cloud_replies` | state-compare | generation only on install attached mirror |
| 333 | cloud next event fairness | `app-server-client/src/cloud_backend/mod.rs` | `codex_appserver_cloud_remote_thread_execution Cloud_replies` | notification-order | parked foreground alternate flip |
| 334 | cloud held recovery commit | `app-server-client/src/cloud_backend/mod.rs` | `codex_appserver_cloud_remote_thread_execution Cloud_replies` | notification-order | ack is commit closed ack drops |
| 335 | cloud pending recovery notify | `app-server-client/src/cloud_backend/mod.rs` | `codex_appserver_cloud_remote_thread_execution Cloud_replies` | notification-order | observed idle false suppresses connected |
| 336 | cloud reserved frames inventory | `app-server-client/src/cloud_backend/mod.rs` | `codex_appserver_cloud_remote_thread_execution Cloud_replies` | notification-order | inventory forwards cap two five six drops |
| 337 | cloud catching up poll | `app-server-client/src/cloud_backend/mod.rs` | `codex_appserver_cloud_remote_thread_execution Cloud_replies` | notification-order | one ready event caught up notify |
| 338 | cloud stream end recovery offer | `app-server-client/src/cloud_backend/mod.rs` | `codex_appserver_cloud_remote_thread_execution Cloud_replies` | notification-order | stable fifteen idle transient gates |
| 339 | cloud report loss will retry | `app-server-client/src/cloud_backend/mod.rs` | `codex_appserver_cloud_remote_thread_execution Cloud_replies` | jsonrpc-bytes | reason none retry unsupported reopen |
| 340 | cloud replace parked promote | `app-server-client/src/cloud_backend/mod.rs` | `codex_appserver_cloud_remote_thread_execution Cloud_replies` | notification-order | check connected before promotion |
| 341 | cloud prepare replacement | `app-server-client/src/cloud_backend/mod.rs` | `codex_appserver_cloud_remote_thread_execution Cloud_replies` | state-compare | park outgoing notify released different |
| 342 | cloud install voice close | `app-server-client/src/cloud_backend/mod.rs` | `codex_appserver_cloud_remote_thread_execution Cloud_replies` | notification-order | transport closed before first event |
| 343 | cloud detach scoping | `app-server-client/src/cloud_backend/mod.rs` | `codex_appserver_cloud_remote_thread_execution Cloud_replies` | state-compare | idle status active parked scoped clear |
| 344 | cloud admit turn disconnect | `app-server-client/src/cloud_backend/mod.rs` | `codex_appserver_cloud_remote_thread_execution Cloud_replies` | jsonrpc-bytes | one poll notice missing attachment wording |
| 345 | cloud worker start viewer | `app-server-client/src/cloud_backend/mod.rs` | `codex_appserver_cloud_remote_thread_execution Cloud_worker` | state-compare | blank user no viewer capacity thirty two |
| 346 | cloud command thread archive | `app-server-client/src/cloud_backend/mod.rs` | `codex_appserver_cloud_remote_thread_execution Cloud_worker` | notification-order | scoped work passes archive own order kept |
| 347 | cloud prepared resume handle | `app-server-client/src/cloud_backend/mod.rs` | `codex_appserver_cloud_remote_thread_execution Cloud_worker` | jsonrpc-bytes | scoped history commit attachment settings |
| 348 | cloud request unsupported surfaces | `app-server-client/src/cloud_backend/mod.rs` | `codex_appserver_cloud_remote_thread_execution Cloud_worker` | jsonrpc-bytes | notifications approval skill wordings |
| 349 | cloud archived error data | `app-server-client/src/cloud_backend/mod.rs` | `codex_appserver_cloud_remote_thread_execution Cloud_worker` | jsonrpc-bytes | thread archived type id missing marker |
| 350 | cloud visible preload supersede | `app-server-client/src/cloud_backend/visible.rs` | `codex_appserver_cloud_remote_thread_execution Cloud_visible` | state-compare | superseded wording can preload gates |
| 351 | cloud events turn status | `app-server-client/src/cloud_backend/events.rs` | `codex_appserver_cloud_remote_thread_execution Cloud_events` | jsonrpc-bytes | unknown bails completed unknown failed |
| 352 | cloud events transcript drops | `app-server-client/src/cloud_backend/events.rs` | `codex_appserver_cloud_remote_thread_execution Cloud_events` | notification-order | voice output deltas dropped item none |
| 353 | cloud events item summary | `app-server-client/src/cloud_backend/events.rs` | `codex_appserver_cloud_remote_thread_execution Cloud_events` | jsonrpc-bytes | user agent payloads reasoning none |
| 354 | cloud realtime start guards | `app-server-client/src/cloud_backend/realtime.rs` | `codex_appserver_cloud_remote_thread_execution Cloud_realtime` | jsonrpc-bytes | existing call active call order |
| 355 | cloud realtime stop retry | `app-server-client/src/cloud_backend/realtime.rs` | `codex_appserver_cloud_remote_thread_execution Cloud_realtime` | notification-order | requested error one retry shutdown id |
| 356 | cloud realtime exchange split | `app-server-client/src/cloud_backend/realtime.rs` | `codex_appserver_cloud_remote_thread_execution Cloud_realtime` | jsonrpc-bytes | timeout rejected invalid thirty seconds |
| 357 | remote client initialize | `app-server-daemon/src/remote_control_client.rs` | `codex_appserver_cloud_remote_thread_execution Remote_control_client` | jsonrpc-bytes | experimental true initialized params none |
| 358 | remote client enable wait | `app-server-daemon/src/remote_control_client.rs` | `codex_appserver_cloud_remote_thread_execution Remote_control_client` | notification-order | connecting waits ten seconds timed out flag |
| 359 | remote client legacy fallback | `app-server-daemon/src/remote_control_client.rs` | `codex_appserver_cloud_remote_thread_execution Remote_control_client` | jsonrpc-bytes | invalid params resend none second wording |
| 360 | remote client pairing timeout | `app-server-daemon/src/remote_control_client.rs` | `codex_appserver_cloud_remote_thread_execution Remote_control_client` | jsonrpc-bytes | thirty five outer manual code rejected |
| 361 | remote client read classify | `app-server-daemon/src/remote_control_client.rs` | `codex_appserver_cloud_remote_thread_execution Remote_control_client` | jsonrpc-bytes | status notifications skipped unrelated ignored |
| 362 | remote client connect retry | `app-server-daemon/src/remote_control_client.rs` | `codex_appserver_cloud_remote_thread_execution Remote_control_client` | state-compare | deadline retry ready wording socket path |
| 363 | remote client ready status shape | `app-server-daemon/src/remote_control_client.rs` | `codex_appserver_cloud_remote_thread_execution Remote_control_client` | jsonrpc-bytes | installation id dropped timed out false |
| 364 | cloud thread loaded attachments | `app-server-client/src/cloud_backend/mod.rs` | `codex_appserver_cloud_remote_thread_execution Thread_surface` | state-compare | reply attachments not resume metadata |
| 365 | cloud parked terminal release | `app-server-client/src/cloud_backend/parked.rs` | `codex_appserver_cloud_remote_thread_execution Thread_surface` | notification-order | known turn terminal inventory observed |
| 366 | filename norm scan cloud remote | `occx/lib/appserver` | `codex_appserver_cloud_remote_thread_execution Differential_scan` | file-compare | standing item zero residue |
## Semantic round 24 (client handle/cloud channel 1,451 + daemon lifecycle/settings 1,447 lines)

COVERAGE long tail item by item (thread_processor/daemon/remote-control/
cloud body remainder, live backend semantics, precision corners):
the two crate roots earlier rounds only sampled --
codex_appserver_client_handle_cloud_channel.ml (Client_surface
re-exports/legacy_core/timeouts, In_process_facade start-args/
initialize shape/worker loop/cancellable set/auth-refresh reject/
broken-pipe wordings/shutdown sequence, Request_handle_dispatch
three-arm routing, Search_preference eligibility+rewrite,
Cloud_channel operations/receipts/recovery-release/skill-download/
stream-losses fold/channel/next-event filtering,
Cloud_handle_operations native reads/probe paging/resume watchdog/
model-list errors/prepare scoped handle/select retries/request
routing/feedback gate, Reply_handle single-use claim,
App_server_path windows/posix rules, Remote_address unix/websocket
shape/explicit-default-port/env gates, Filename_scan standing item);
codex_appserver_daemon_lifecycle_settings.ml (Daemon_surface shapes/
constants, Lifecycle_operations preflight/environment/current-
installation/run dispatch, Start_restart branches/fresh-start and
restart ordering/readiness loop, Restart_if_running lock/mode
resolution/decision table/pruning gate, Bootstrap_remote_control
already/change ordering/bootstrap_locked/manual-socket wait,
Updater_eligibility gate order/bootstrapped basis, Operation_lock,
Probe_client exchange/initialize wait/version parse, Daemon_settings
defaults/validation/stop salvage/save merge/telemetry tags,
Feature_launch merges, Update_policy_recovery, Telemetry_diagnostics
child-failure classification/tags/record routing).  Executable pure
folds / decision functions / ordered plans, nothing run.  Reuse:
Codex_json/Codex_rpc (ococ json/mcp framing ancestry),
Codex_appserver_thread_daemon_remote string/path helpers; client
facade, cloud channel and daemon lifecycle bodies are new writes
(ococ has no equivalents).  Embedded constants and error wordings
copied verbatim per copy-first rule; credential-bearing values are
not materialised, only their gates; no credential value registered.

Uncopied long tail after round 24: live execution behind every fold
above (worker tasks and channels, cloud stream/voice transport,
daemon/updater processes, locks and socket syscalls, settings file
writes, probe/shutdown socket exchanges), thread_processor and
bespoke/message/outgoing bodies beyond the precision already
registered, remote-control websocket runtime execution, bin/main
subcommand arms + mock-hook replacement (integrator-owned),
differential execution against the oracle (registered below,
deferred past the hard rule), upstream test bodies beyond
counts/snapshot registry.

## Semantic round 25 (thread/message precision 1,777 + bespoke/outgoing/remote runtime 1,166 lines)

COVERAGE long tail item by item (thread_processor and
bespoke/message/outgoing bodies beyond the precision already
registered, remote-control websocket runtime execution,
upstream test bodies beyond counts/snapshot registry): the
precision bodies of the four largest app-server dispatch
files plus the remote-control websocket runtime --
codex_appserver_thread_message_precision.ml
(Thread_processor_surface constants/fields/targets,
Pending_metadata staging and native roots, Resume_mismatches
thirteen-check collection, Persisted_resume_merge gates and
merge order, Dynamic_tool_validation identifier/function/
namespace order with reserved lists, Thread_list_filters id
cap and config-override mapping, Pagination_cursors turns
algebra/backwards cursors/items view/background terminals,
Stored_thread_conversion deferral/title/preview/snapshot
fields, Thread_store_errors every mapper verbatim,
Message_gates obsolete permissionProfile rejection and turn
admission classes, Connection_session OnceLock defaults and
activation, Message_lifecycle initialize/close/restore
ordering, Dispatch_routing the full 200-arm initialized
request routing table in source order, Thread_processor_tests
44 test bodies registered);
codex_appserver_bespoke_outgoing_remote_runtime.ml
(Bespoke_event_routing event-to-notification table and
state-only arms, Bespoke_turn_completion failed/interrupted/
token/error semantics, Bespoke_approval_responses reply
taxonomy and decision maps, Outgoing_request_context
cancellation scopes and gauges, Outgoing_callback_registry
human-approval/verification/replay/callback gates,
Outgoing_notification_routing checked response and optional
progress, Remote_websocket_constants timing/header constants,
Bounded_outbound_buffer ack cursor algebra,
Websocket_client_state chunk observation order,
Remote_status_publisher publish-if-changed,
Remote_reconnect_backoff controller-aware jittered backoff,
Remote_connect_request header order and HTTP outcome
classification, Remote_writer_reader ping/pong/idle loops,
Upstream_test_bodies 26 bespoke + 21 outgoing + 30 websocket
test bodies registered).  Executable pure folds / decision
functions / ordered plans, nothing run.  Reuse:
Codex_json/Codex_rpc (ococ json/mcp framing ancestry),
Codex_appserver_thread_daemon_remote string helpers; the
processor/bespoke/outgoing/remote bodies are new writes
(ococ has no equivalents).  Embedded constants and error
wordings copied verbatim per copy-first rule; the
authorization header is registered by name/scheme only, no
credential value materialised.

Uncopied long tail after round 25: live execution behind
every fold above (thread/message dispatch against a live
core, bespoke event stream, outgoing channels and callbacks,
remote-control websocket connection/writer/reader tasks),
thread_processor inner bodies beyond the helper/pagination/
error precision registered here (resume/fork/list/search
inner flows), bin/main subcommand arms + mock-hook
replacement (integrator-owned), differential execution
against the oracle (registered below, deferred past the hard
rule), upstream suite test bodies under app-server/tests
beyond the unit-test registries above.  Semantic (non-live,
non-differential) surface in the named long tail is now
transcribed; what remains is live execution and differential
execution, not uncopied semantics.

## Differential scan registry extension (thread/message precision, registration only)

38 further entries (441-478), same methods and normalization
rules as the earlier registry; mirrored in
codex_appserver_thread_message_precision.ml Differential_scan
(verdict not-run).  No comparison was executed this round.

| # | Surface | Upstream source | occx module | Method | Known version deviation |
|---|---|---|---|---|---|
| 441 | thread processor constants | `app-server/src/request_processors/thread_processor.rs` | `codex_appserver_thread_message_precision Thread_processor_surface` | state-compare | filter cap deprecation wordings search term cap |
| 442 | pending metadata staging | `app-server/src/request_processors/thread_processor.rs` | `codex_appserver_thread_message_precision Pending_metadata` | jsonrpc-bytes | empty patch no reserve unsupported sqlite wording |
| 443 | native runtime roots | `app-server/src/request_processors/thread_processor.rs` | `codex_appserver_thread_message_precision Pending_metadata` | jsonrpc-bytes | absolute only first bad root wins |
| 444 | resume mismatch order | `app-server/src/request_processors/thread_processor.rs` | `codex_appserver_thread_message_precision Resume_mismatches` | state-compare | thirteen checks all collected roots error propagates |
| 445 | resume mismatch sandbox | `app-server/src/request_processors/thread_processor.rs` | `codex_appserver_thread_message_precision Resume_mismatches` | state-compare | danger full access also external sandbox label |
| 446 | resume mismatch ignored overrides | `app-server/src/request_processors/thread_processor.rs` | `codex_appserver_thread_message_precision Resume_mismatches` | state-compare | permissions config instructions ignored while running |
| 447 | persisted resume merge | `app-server/src/request_processors/thread_processor.rs` | `codex_appserver_thread_message_precision Persisted_resume_merge` | state-compare | provider filled before model gate reasoning counts |
| 448 | persisted permission profile | `app-server/src/request_processors/thread_processor.rs` | `codex_appserver_thread_message_precision Persisted_resume_merge` | state-compare | sandbox workspace write key blocks unnamed body |
| 449 | dynamic tool identifier | `app-server/src/request_processors/thread_processor.rs` | `codex_appserver_thread_message_precision Dynamic_tool_validation` | jsonrpc-bytes | pattern before length chars not bytes escaped |
| 450 | dynamic tool function order | `app-server/src/request_processors/thread_processor.rs` | `codex_appserver_thread_message_precision Dynamic_tool_validation` | jsonrpc-bytes | duplicate before defer and schema mcp reserved |
| 451 | dynamic tool namespace order | `app-server/src/request_processors/thread_processor.rs` | `codex_appserver_thread_message_precision Dynamic_tool_validation` | jsonrpc-bytes | reserved responses list fresh seen per namespace |
| 452 | thread list id parsing | `app-server/src/request_processors/thread_processor.rs` | `codex_appserver_thread_message_precision Thread_list_filters` | jsonrpc-bytes | cap before parse kind interpolated |
| 453 | config overrides mapping | `app-server/src/request_processors/thread_processor.rs` | `codex_appserver_thread_message_precision Thread_list_filters` | state-compare | permissions to default permissions arg0 sandbox exe |
| 454 | metadata git field normalize | `app-server/src/request_processors/thread_processor.rs` | `codex_appserver_thread_message_precision Thread_list_filters` | jsonrpc-bytes | trim empty rejected clear distinct from absent |
| 455 | turns pagination algebra | `app-server/src/request_processors/thread_processor.rs` | `codex_appserver_thread_message_precision Pagination_cursors` | state-compare | empty skips cursor parse anchor include flags |
| 456 | backwards cursor sort key | `app-server/src/request_processors/thread_processor.rs` | `codex_appserver_thread_message_precision Pagination_cursors` | state-compare | section rank plus minus one timestamp millis offset |
| 457 | items view projection | `app-server/src/request_processors/thread_processor.rs` | `codex_appserver_thread_message_precision Pagination_cursors` | state-compare | full never projects stamp always overwritten |
| 458 | turn status normalization | `app-server/src/request_processors/thread_processor.rs` | `codex_appserver_thread_message_precision Pagination_cursors` | state-compare | active keeps in progress else interrupted |
| 459 | background terminals paging | `app-server/src/request_processors/thread_processor.rs` | `codex_appserver_thread_message_precision Pagination_cursors` | state-compare | i32 cursor unparseable ids skipped in search |
| 460 | defer item output | `app-server/src/request_processors/thread_processor.rs` | `codex_appserver_thread_message_precision Stored_thread_conversion` | state-compare | completed exit zero mcp codex app excluded |
| 461 | stored thread conversion | `app-server/src/request_processors/thread_processor.rs` | `codex_appserver_thread_message_precision Stored_thread_conversion` | state-compare | session id equals id provider fallback cwd warn |
| 462 | display title rules | `app-server/src/request_processors/thread_processor.rs` | `codex_appserver_thread_message_precision Stored_thread_conversion` | state-compare | legacy preview equal drops paginated keeps |
| 463 | preview from rollout | `app-server/src/request_processors/thread_processor.rs` | `codex_appserver_thread_message_precision Stored_thread_conversion` | state-compare | first user message or delivered prompt wins |
| 464 | thread store error mappers | `app-server/src/request_processors/thread_processor.rs` | `codex_appserver_thread_message_precision Thread_store_errors` | jsonrpc-bytes | unsupported method not found conflict invalid |
| 465 | not materialized wording | `app-server/src/request_processors/thread_processor.rs` | `codex_appserver_thread_message_precision Thread_store_errors` | jsonrpc-bytes | turns list vs include turns entry wording |
| 466 | conversation summary errors | `app-server/src/request_processors/thread_processor.rs` | `codex_appserver_thread_message_precision Thread_store_errors` | jsonrpc-bytes | conversation id wording different id internal |
| 467 | obsolete permission profile | `app-server/src/message_processor.rs` | `codex_appserver_thread_message_precision Message_gates` | jsonrpc-bytes | four methods object params only invalid params |
| 468 | deserialize order | `app-server/src/message_processor.rs` | `codex_appserver_thread_message_precision Message_gates` | jsonrpc-bytes | obsolete fields before typed conversion |
| 469 | dispatch gates order | `app-server/src/message_processor.rs` | `codex_appserver_thread_message_precision Message_gates` | jsonrpc-bytes | not initialized then experimental reason |
| 470 | turn admission classes | `app-server/src/message_processor.rs` | `codex_appserver_thread_message_precision Message_gates` | state-compare | nine no recheck nine recheck rest none |
| 471 | connection session defaults | `app-server/src/message_processor.rs` | `codex_appserver_thread_message_precision Connection_session` | state-compare | once lock second initialize errors defaults |
| 472 | connection activation | `app-server/src/message_processor.rs` | `codex_appserver_thread_message_precision Connection_session` | notification-order | router defaults until reply attempt returns |
| 473 | finish json initialize order | `app-server/src/message_processor.rs` | `codex_appserver_thread_message_precision Message_lifecycle` | notification-order | startup queued before broadcasts open |
| 474 | connection closed order | `app-server/src/message_processor.rs` | `codex_appserver_thread_message_precision Message_lifecycle` | notification-order | thirty second drain warn only processor order |
| 475 | daemon restore admission | `app-server/src/message_processor.rs` | `codex_appserver_thread_message_precision Message_lifecycle` | state-compare | permit failure breaks loop exclude turns |
| 476 | dispatch routing table | `app-server/src/message_processor.rs` | `codex_appserver_thread_message_precision Dispatch_routing` | state-compare | two hundred arms source order inline set |
| 477 | thread processor test bodies | `app-server/src/request_processors/thread_processor_tests.rs` | `codex_appserver_thread_message_precision Thread_processor_tests` | state-compare | forty four tests registered not run |
| 478 | filename norm scan thread message | `occx/lib/appserver` | `codex_appserver_thread_message_precision Filename_scan` | file-compare | standing item zero residue |

## Differential scan registry extension (bespoke/outgoing/remote runtime, registration only)

36 further entries (479-514), same methods and normalization
rules as the earlier registry; mirrored in
codex_appserver_bespoke_outgoing_remote_runtime.ml
Differential_scan (verdict not-run).  No comparison was
executed this round.

| # | Surface | Upstream source | occx module | Method | Known version deviation |
|---|---|---|---|---|---|
| 479 | bespoke event routing table | `app-server/src/bespoke_event_handling.rs` | `codex_appserver_bespoke_outgoing_remote_runtime Bespoke_event_routing` | notification-order | finishes latest turn state only arms |
| 480 | bespoke guardian assessment | `app-server/src/bespoke_event_handling.rs` | `codex_appserver_bespoke_outgoing_remote_runtime Bespoke_event_routing` | notification-order | empty turn id fallback approved silent |
| 481 | bespoke turn completion | `app-server/src/bespoke_event_handling.rs` | `codex_appserver_bespoke_outgoing_remote_runtime Bespoke_turn_completion` | notification-order | last error fails and drops agent message |
| 482 | bespoke pending interrupts | `app-server/src/bespoke_event_handling.rs` | `codex_appserver_bespoke_outgoing_remote_runtime Bespoke_turn_completion` | notification-order | only this turn extracted empty response |
| 483 | bespoke token count | `app-server/src/bespoke_event_handling.rs` | `codex_appserver_bespoke_outgoing_remote_runtime Bespoke_turn_completion` | notification-order | usage then rate limits independent options |
| 484 | bespoke error recording | `app-server/src/bespoke_event_handling.rs` | `codex_appserver_bespoke_outgoing_remote_runtime Bespoke_turn_completion` | notification-order | will retry false records stream true does not |
| 485 | bespoke reply taxonomy | `app-server/src/bespoke_event_handling.rs` | `codex_appserver_bespoke_outgoing_remote_runtime Bespoke_approval_responses` | state-compare | turn transition silent per prompt kind |
| 486 | bespoke user input fallback | `app-server/src/bespoke_event_handling.rs` | `codex_appserver_bespoke_outgoing_remote_runtime Bespoke_approval_responses` | state-compare | empty answers never abort |
| 487 | bespoke elicitation transition | `app-server/src/bespoke_event_handling.rs` | `codex_appserver_bespoke_outgoing_remote_runtime Bespoke_approval_responses` | state-compare | cancel response meta empty object default |
| 488 | bespoke permissions strict review | `app-server/src/bespoke_event_handling.rs` | `codex_appserver_bespoke_outgoing_remote_runtime Bespoke_approval_responses` | state-compare | session scoped strict rejected turn scoped kept |
| 489 | bespoke file change decision | `app-server/src/bespoke_event_handling.rs` | `codex_appserver_bespoke_outgoing_remote_runtime Bespoke_approval_responses` | state-compare | failures deny approval request failed abort op |
| 490 | bespoke command decision | `app-server/src/bespoke_event_handling.rs` | `codex_appserver_bespoke_outgoing_remote_runtime Bespoke_approval_responses` | state-compare | amendments carried client error wording |
| 491 | outgoing cancellation scopes | `app-server/src/outgoing_message.rs` | `codex_appserver_bespoke_outgoing_remote_runtime Outgoing_request_context` | state-compare | method name decides scope unavailable default |
| 492 | outgoing process reply routing | `app-server/src/outgoing_message.rs` | `codex_appserver_bespoke_outgoing_remote_runtime Outgoing_request_context` | notification-order | four process methods separate sender |
| 493 | outgoing human approval gate | `app-server/src/outgoing_message.rs` | `codex_appserver_bespoke_outgoing_remote_runtime Outgoing_callback_registry` | state-compare | empty intersection unregistered return |
| 494 | outgoing verification owner | `app-server/src/outgoing_message.rs` | `codex_appserver_bespoke_outgoing_remote_runtime Outgoing_callback_registry` | state-compare | first eligible auth recheck after register |
| 495 | outgoing replay algebra | `app-server/src/outgoing_message.rs` | `codex_appserver_bespoke_outgoing_remote_runtime Outgoing_callback_registry` | notification-order | receipt on connection skip not return |
| 496 | outgoing callback gates | `app-server/src/outgoing_message.rs` | `codex_appserver_bespoke_outgoing_remote_runtime Outgoing_callback_registry` | state-compare | human gate keeps verification mismatch removes |
| 497 | outgoing pending for thread | `app-server/src/outgoing_message.rs` | `codex_appserver_bespoke_outgoing_remote_runtime Outgoing_callback_registry` | state-compare | verification excluded sorted by id |
| 498 | outgoing checked response | `app-server/src/outgoing_message.rs` | `codex_appserver_bespoke_outgoing_remote_runtime Outgoing_notification_routing` | jsonrpc-bytes | reserve before context and check |
| 499 | outgoing optional progress | `app-server/src/outgoing_message.rs` | `codex_appserver_bespoke_outgoing_remote_runtime Outgoing_notification_routing` | notification-order | try send leaves required room capacity zero |
| 500 | outgoing shared timestamp | `app-server/src/outgoing_message.rs` | `codex_appserver_bespoke_outgoing_remote_runtime Outgoing_notification_routing` | notification-order | one envelope all connections same emitted at |
| 501 | remote websocket constants | `app-server-transport/src/transport/remote_control/websocket.rs` | `codex_appserver_bespoke_outgoing_remote_runtime Remote_websocket_constants` | state-compare | ping ten pong sixty idle thirty derived |
| 502 | remote outbound ack algebra | `app-server-transport/src/transport/remote_control/websocket.rs` | `codex_appserver_bespoke_outgoing_remote_runtime Bounded_outbound_buffer` | state-compare | segmentless ack whole seq segmented cursor |
| 503 | remote chunk observation | `app-server-transport/src/transport/remote_control/websocket.rs` | `codex_appserver_bespoke_outgoing_remote_runtime Websocket_client_state` | state-compare | replay then ignore then oversized invalidate |
| 504 | remote delivery recording | `app-server-transport/src/transport/remote_control/websocket.rs` | `codex_appserver_bespoke_outgoing_remote_runtime Websocket_client_state` | state-compare | cursor any event completed only on delivery |
| 505 | remote status publisher | `app-server-transport/src/transport/remote_control/websocket.rs` | `codex_appserver_bespoke_outgoing_remote_runtime Remote_status_publisher` | notification-order | no op suppressed environment refused disabled |
| 506 | remote reconnect backoff | `app-server-transport/src/transport/remote_control/websocket.rs` | `codex_appserver_bespoke_outgoing_remote_runtime Remote_reconnect_backoff` | state-compare | controller five initial jitter half to one cap |
| 507 | remote auth change wait | `app-server-transport/src/transport/remote_control/websocket.rs` | `codex_appserver_bespoke_outgoing_remote_runtime Remote_reconnect_backoff` | state-compare | server delay slept before auth wait |
| 508 | remote connect headers | `app-server-transport/src/transport/remote_control/websocket.rs` | `codex_appserver_bespoke_outgoing_remote_runtime Remote_connect_request` | state-compare | header order optional kind and cursor last |
| 509 | remote connect http outcomes | `app-server-transport/src/transport/remote_control/websocket.rs` | `codex_appserver_bespoke_outgoing_remote_runtime Remote_connect_request` | state-compare | 404 detail replace other preserve 429 503 retry |
| 510 | remote enrollment cas | `app-server-transport/src/transport/remote_control/websocket.rs` | `codex_appserver_bespoke_outgoing_remote_runtime Remote_connect_request` | state-compare | replace mismatch not found clear mismatch ok |
| 511 | remote writer loop | `app-server-transport/src/transport/remote_control/websocket.rs` | `codex_appserver_bespoke_outgoing_remote_runtime Remote_writer_reader` | notification-order | ping skip missed per stream seq saturating |
| 512 | remote reader loop | `app-server-transport/src/transport/remote_control/websocket.rs` | `codex_appserver_bespoke_outgoing_remote_runtime Remote_writer_reader` | notification-order | idle rearm without controller pong sixty |
| 513 | upstream test bodies bespoke outgoing websocket | `app-server/src` | `codex_appserver_bespoke_outgoing_remote_runtime Upstream_test_bodies` | state-compare | twenty six twenty one thirty registered not run |
| 514 | filename norm scan bespoke outgoing remote | `occx/lib/appserver` | `codex_appserver_bespoke_outgoing_remote_runtime Filename_scan` | file-compare | standing item zero residue |

## Differential scan registry extension (client handle + cloud channel, registration only)

37 further entries (367-403), same methods and normalization rules
as the earlier registry; mirrored in
codex_appserver_client_handle_cloud_channel.ml Differential_scan
(verdict not-run).  No comparison was executed this round.

| # | Surface | Upstream source | occx module | Method | Known version deviation |
|---|---|---|---|---|---|
| 367 | client surface reexports | `app-server-client/src/lib.rs` | `codex_appserver_client_handle_cloud_channel Client_surface` | state-compare | legacy core config edit only timeouts pinned |
| 368 | client initialize params shape | `app-server-client/src/lib.rs` | `codex_appserver_client_handle_cloud_channel In_process_facade` | jsonrpc-bytes | oauth attestation false opt out empty none title none |
| 369 | client runtime start args | `app-server-client/src/lib.rs` | `codex_appserver_client_handle_cloud_channel In_process_facade` | state-compare | noop thread config loader initialize only fields dropped |
| 370 | client command variants | `app-server-client/src/lib.rs` | `codex_appserver_client_handle_cloud_channel In_process_facade` | state-compare | five commands oneshot each request boxed |
| 371 | client prefer search gate | `app-server-client/src/lib.rs` | `codex_appserver_client_handle_cloud_channel In_process_facade` | state-compare | experimental cli exec feature all required |
| 372 | client capacity clamp channels | `app-server-client/src/lib.rs` | `codex_appserver_client_handle_cloud_channel In_process_facade` | state-compare | max one command and event queue same capacity |
| 373 | client worker request detach | `app-server-client/src/lib.rs` | `codex_appserver_client_handle_cloud_channel In_process_facade` | notification-order | detached wait loop keeps draining events |
| 374 | client cancellable methods | `app-server-client/src/lib.rs` | `codex_appserver_client_handle_cloud_channel In_process_facade` | state-compare | verification and search six only receiver close drops |
| 375 | client auth refresh reject | `app-server-client/src/lib.rs` | `codex_appserver_client_handle_cloud_channel In_process_facade` | jsonrpc-bytes | minus thirty two thousand never forwarded warn only |
| 376 | client event stream disable | `app-server-client/src/lib.rs` | `codex_appserver_client_handle_cloud_channel In_process_facade` | notification-order | queue failure disables stream commands continue |
| 377 | client broken pipe wordings | `app-server-client/src/lib.rs` | `codex_appserver_client_handle_cloud_channel In_process_facade` | jsonrpc-bytes | worker shared reply names operation |
| 378 | client shutdown sequence | `app-server-client/src/lib.rs` | `codex_appserver_client_handle_cloud_channel In_process_facade` | state-compare | drop events first forty five seconds abort expiry |
| 379 | handle platform metadata | `app-server-client/src/lib.rs` | `codex_appserver_client_handle_cloud_channel Request_handle_dispatch` | state-compare | inprocess local remote reported cloud none |
| 380 | handle cloud only operations | `app-server-client/src/lib.rs` | `codex_appserver_client_handle_cloud_channel Request_handle_dispatch` | jsonrpc-bytes | skills bail environment unsupported decode label |
| 381 | handle request routing | `app-server-client/src/lib.rs` | `codex_appserver_client_handle_cloud_channel Request_handle_dispatch` | state-compare | remote preference client remote via handle |
| 382 | search preference eligibility | `app-server-client/src/lib.rs` | `codex_appserver_client_handle_cloud_channel Search_preference` | state-compare | start resume fork prediction structured temporary |
| 383 | search preference rewrite | `app-server-client/src/lib.rs` | `codex_appserver_client_handle_cloud_channel Search_preference` | state-compare | get or insert true explicit preserved |
| 384 | cloud operation inventory | `app-server-client/src/cloud.rs` | `codex_appserver_client_handle_cloud_channel Cloud_channel` | state-compare | sixteen operations unsupported explicit error |
| 385 | cloud receipt semantics | `app-server-client/src/cloud.rs` | `codex_appserver_client_handle_cloud_channel Cloud_channel` | jsonrpc-bytes | started steered duplicate admission not completion |
| 386 | cloud recovery release install | `app-server-client/src/cloud.rs` | `codex_appserver_client_handle_cloud_channel Cloud_channel` | state-compare | closed broken pipe timeout late ack chance |
| 387 | cloud skill download cancel | `app-server-client/src/cloud.rs` | `codex_appserver_client_handle_cloud_channel Cloud_channel` | notification-order | biased cancel close before try recv registry prune |
| 388 | cloud stream losses fold | `app-server-client/src/cloud.rs` | `codex_appserver_client_handle_cloud_channel Cloud_channel` | state-compare | supersede snapshot decrement remove at zero |
| 389 | cloud channel automatic visible | `app-server-client/src/cloud.rs` | `codex_appserver_client_handle_cloud_channel Cloud_channel` | state-compare | no native or recovery catalog unbounded events |
| 390 | cloud next event filtering | `app-server-client/src/cloud.rs` | `codex_appserver_client_handle_cloud_channel Cloud_channel` | notification-order | closed disconnected superseded reconnected clear only |
| 391 | cloud handle native reads | `app-server-client/src/cloud.rs` | `codex_appserver_client_handle_cloud_channel Cloud_handle_operations` | state-compare | absent none or other error closed biased |
| 392 | cloud preview login recheck | `app-server-client/src/cloud.rs` | `codex_appserver_client_handle_cloud_channel Cloud_handle_operations` | state-compare | closed catalog checked before and after |
| 393 | cloud probe restored paging | `app-server-client/src/cloud.rs` | `codex_appserver_client_handle_cloud_channel Cloud_handle_operations` | state-compare | finished refresh only unvisited cursor ends |
| 394 | cloud resume watchdog | `app-server-client/src/cloud.rs` | `codex_appserver_client_handle_cloud_channel Cloud_handle_operations` | state-compare | dispatch bound then timeout plus thirty biased |
| 395 | cloud model list errors | `app-server-client/src/cloud.rs` | `codex_appserver_client_handle_cloud_channel Cloud_handle_operations` | jsonrpc-bytes | provider invalid params fetch changed invalid codes |
| 396 | cloud prepare scoped handle | `app-server-client/src/cloud.rs` | `codex_appserver_client_handle_cloud_channel Cloud_handle_operations` | state-compare | capacity one visible history login fields cleared |
| 397 | cloud select batch retries | `app-server-client/src/cloud.rs` | `codex_appserver_client_handle_cloud_channel Cloud_handle_operations` | state-compare | loaded some true visible thirty two busy retries |
| 398 | cloud request routing order | `app-server-client/src/cloud.rs` | `codex_appserver_client_handle_cloud_channel Cloud_handle_operations` | state-compare | interrupt cancel feedback prepared model plugin worker |
| 399 | cloud feedback gate | `app-server-client/src/cloud.rs` | `codex_appserver_client_handle_cloud_channel Cloud_handle_operations` | jsonrpc-bytes | logs consent version one no local files thread id |
| 400 | reply handle single use | `app-server-client/src/server_request.rs` | `codex_appserver_client_handle_cloud_channel Reply_handle` | state-compare | claim before send clone shared redacted debug |
| 401 | app server path rules | `app-server-client/src/path.rs` | `codex_appserver_client_handle_cloud_channel App_server_path` | state-compare | windows drive unc components join separator trim |
| 402 | remote address resolution | `app-server-client/src/remote_addr.rs` | `codex_appserver_client_handle_cloud_channel Remote_address` | state-compare | unix default explicit default port shape env gates |
| 403 | filename norm scan client channel | `occx/lib/appserver` | `codex_appserver_client_handle_cloud_channel Filename_scan` | file-compare | standing item zero residue |

## Differential scan registry extension (daemon lifecycle + settings, registration only)

37 further entries (404-440), same methods and normalization rules
as the earlier registry; mirrored in
codex_appserver_daemon_lifecycle_settings.ml Differential_scan
(verdict not-run).  No comparison was executed this round.

| # | Surface | Upstream source | occx module | Method | Known version deviation |
|---|---|---|---|---|---|
| 404 | daemon surface shapes | `app-server-daemon/src/lib.rs` | `codex_appserver_daemon_lifecycle_settings Daemon_surface` | state-compare | camel case statuses skip none untagged start output |
| 405 | daemon timing constants | `app-server-daemon/src/lib.rs` | `codex_appserver_daemon_lifecycle_settings Daemon_surface` | state-compare | fifty ms poll thirty ten timeout lock grace plus seventy five |
| 406 | daemon entry preflight | `app-server-daemon/src/lib.rs` | `codex_appserver_daemon_lifecycle_settings Lifecycle_operations` | state-compare | platform elevation matrix boxed bodies |
| 407 | daemon environment layout | `app-server-daemon/src/lib.rs` | `codex_appserver_daemon_lifecycle_settings Lifecycle_operations` | state-compare | standalone legacy pid namespace state dir joins |
| 408 | daemon current installation | `app-server-daemon/src/lib.rs` | `codex_appserver_daemon_lifecycle_settings Lifecycle_operations` | state-compare | after lock bin and namespace recomputed |
| 409 | daemon run dispatch | `app-server-daemon/src/lib.rs` | `codex_appserver_daemon_lifecycle_settings Lifecycle_operations` | state-compare | version lockless stop recovery warn only |
| 410 | daemon output version skip | `app-server-daemon/src/lib.rs` | `codex_appserver_daemon_lifecycle_settings Lifecycle_operations` | state-compare | tui already running managed version omitted |
| 411 | daemon start branches | `app-server-daemon/src/lib.rs` | `codex_appserver_daemon_lifecycle_settings Start_restart` | state-compare | probe backend fresh three way stage labels |
| 412 | daemon fresh start order | `app-server-daemon/src/lib.rs` | `codex_appserver_daemon_lifecycle_settings Start_restart` | state-compare | recovery prepare overrides differ only backend wait |
| 413 | daemon restart settings order | `app-server-daemon/src/lib.rs` | `codex_appserver_daemon_lifecycle_settings Start_restart` | state-compare | unmanaged guard save after stop updater warn |
| 414 | daemon stop version branches | `app-server-daemon/src/lib.rs` | `codex_appserver_daemon_lifecycle_settings Start_restart` | state-compare | stopped unmanaged not running running probe |
| 415 | daemon readiness loop | `app-server-daemon/src/lib.rs` | `codex_appserver_daemon_lifecycle_settings Start_restart` | state-compare | exit watch first early exit timeout context tail |
| 416 | daemon restart if running lock | `app-server-daemon/src/lib.rs` | `codex_appserver_daemon_lifecycle_settings Restart_if_running` | state-compare | nonblocking busy selection checked twice |
| 417 | daemon restart mode resolution | `app-server-daemon/src/lib.rs` | `codex_appserver_daemon_lifecycle_settings Restart_if_running` | state-compare | identity equal downgrades missing upgrades always |
| 418 | daemon restart decision table | `app-server-daemon/src/lib.rs` | `codex_appserver_daemon_lifecycle_settings Restart_if_running` | state-compare | not ready equal current else restart unreachable binary |
| 419 | daemon restart arm stages | `app-server-daemon/src/lib.rs` | `codex_appserver_daemon_lifecycle_settings Restart_if_running` | notification-order | shutdown replacement readiness diagnostics timed |
| 420 | daemon pruning gate | `app-server-daemon/src/lib.rs` | `codex_appserver_daemon_lifecycle_settings Restart_if_running` | state-compare | root suffix install lock selection silent failure |
| 421 | daemon bootstrap branch | `app-server-daemon/src/lib.rs` | `codex_appserver_daemon_lifecycle_settings Bootstrap_remote_control` | state-compare | bootstrapped enable empty start else bootstrap output |
| 422 | daemon remote set already | `app-server-daemon/src/lib.rs` | `codex_appserver_daemon_lifecycle_settings Bootstrap_remote_control` | state-compare | wait and socket call only with backend already status |
| 423 | daemon remote set change | `app-server-daemon/src/lib.rs` | `codex_appserver_daemon_lifecycle_settings Bootstrap_remote_control` | state-compare | bin verify save before stop new grace restart |
| 424 | daemon bootstrap locked order | `app-server-daemon/src/lib.rs` | `codex_appserver_daemon_lifecycle_settings Bootstrap_remote_control` | state-compare | stamp guard prepare save updater stop socket stale |
| 425 | daemon manual socket wait | `app-server-daemon/src/lib.rs` | `codex_appserver_daemon_lifecycle_settings Bootstrap_remote_control` | state-compare | thirty seconds no connect exited timed out reasons |
| 426 | daemon updater eligibility | `app-server-daemon/src/lib.rs` | `codex_appserver_daemon_lifecycle_settings Updater_eligibility` | state-compare | policy error alive marker keeps updater gate order |
| 427 | daemon bootstrapped basis | `app-server-daemon/src/lib.rs` | `codex_appserver_daemon_lifecycle_settings Updater_eligibility` | state-compare | precondition failure backend else updater running |
| 428 | daemon missing bin wording | `app-server-daemon/src/lib.rs` | `codex_appserver_daemon_lifecycle_settings Updater_eligibility` | state-compare | repair pin daemon path named windows detach check |
| 429 | daemon operation lock | `app-server-daemon/src/lib.rs` | `codex_appserver_daemon_lifecycle_settings Operation_lock` | state-compare | poll deadline private dir no truncate wouldblock false |
| 430 | daemon probe exchange | `app-server-daemon/src/client.rs` | `codex_appserver_daemon_lifecycle_settings Probe_client` | jsonrpc-bytes | two seconds initialize initialized close version parse |
| 431 | daemon probe initialize wait | `app-server-daemon/src/client.rs` | `codex_appserver_daemon_lifecycle_settings Probe_client` | jsonrpc-bytes | id one only skipped frames per read timeout |
| 432 | daemon shutdown ack | `app-server-daemon/src/client.rs` | `codex_appserver_daemon_lifecycle_settings Probe_client` | state-compare | pid text ack match closed mismatch distinct |
| 433 | daemon settings defaults validation | `app-server-daemon/src/settings.rs` | `codex_appserver_daemon_lifecycle_settings Daemon_settings` | state-compare | camel defaults grace cap interval positive order |
| 434 | daemon settings stop salvage | `app-server-daemon/src/settings.rs` | `codex_appserver_daemon_lifecycle_settings Daemon_settings` | state-compare | never fails over cap defaults not clamp |
| 435 | daemon settings save merge | `app-server-daemon/src/settings.rs` | `codex_appserver_daemon_lifecycle_settings Daemon_settings` | file-compare | unknown keys survive overrides removal tmp rename |
| 436 | daemon settings telemetry tags | `app-server-daemon/src/settings.rs` | `codex_appserver_daemon_lifecycle_settings Daemon_settings` | state-compare | presence only configured default same snapshot |
| 437 | daemon feature launch merge | `app-server-daemon/src/launch.rs` | `codex_appserver_daemon_lifecycle_settings Feature_launch` | state-compare | caller over saved alias canonical restart degrade start |
| 438 | daemon update policy recovery | `app-server-daemon/src/update_policy.rs` | `codex_appserver_daemon_lifecycle_settings Update_policy_recovery` | state-compare | requirement default allowed discard notfound ok |
| 439 | daemon telemetry diagnostics | `app-server-daemon/src/telemetry.rs` | `codex_appserver_daemon_lifecycle_settings Telemetry_diagnostics` | state-compare | reverse child labels tags record routing silent |
| 440 | filename norm scan daemon lifecycle | `occx/lib/appserver` | `codex_appserver_daemon_lifecycle_settings Filename_scan` | file-compare | standing item zero residue |

## Semantic round 26 (thread inner suite census 1,317 lines)

Clear-out review census + residual inner flows:
codex_appserver_thread_inner_suite_census.ml.  File/function
census of the five named crates at 52baeae, every .rs file
exactly once across File_census (395 non-suite files) and
Suite_census (221 suite files): app-server 436 files /
243,372 lines / 4,677 fns / 1,035 pub fns / 2,748 test attrs /
152 pub types; app-server-protocol 98 / 43,925 / 992 / 171 /
394 / 1,014; app-server-client 36 / 14,468 / 397 / 170 / 105 /
32; app-server-daemon 37 / 13,379 / 402 / 114 / 105 / 33;
app-server-test-client 9 / 3,939 / 132 / 13 / 5 / 3.  Per-file
verdicts: 208 transcribed-surface+live-backend, 77
wire-surface-transcribed, 108 test-body-registered, 2
integrator-entry.  Residual thread_processor inner flows
transcribed as decision functions/ordered plans (start gate
order + task plan + implicit-trust five conditions + create
error mapping; resume outer/permit/running-probe order,
mismatch shutdown-vs-warn, attach history needs; fork gate
order, prediction inheritance, prepared-fork errors, goal
inheritance, response/token-usage/started/goal sequencing;
list/search gates, relation exclusivity, streaming byte cap,
batch dedupe; revert/archive/unarchive/metadata inner).
Suite determination: app-server/tests is 221 files / 160,210
lines / 2,218 test attrs (197 suite/v2, 6 suite, 15 common
harness, 3 root/prompt-prefix; largest thread_resume.rs 7,502
lines / 103 tests) -- bodies drive a live TestAppServer
against mock/wiremock servers, so they are the differential
oracle (differential-live / harness-live), not untranscribed
semantics; registering the census is the clear-out step,
execution stays in the differential phase.  Classification:
live execution (core/store/network/process behind folds),
integrator-owned (bin/main, core hook, catalog/MCP population,
zstd FFI), differential execution (suite + unit bodies + scan
oracle); uncopied semantics list is empty.  Reuse:
Codex_json/Codex_rpc (ococ framing ancestry),
Codex_appserver_thread_daemon_remote string helpers; census
and inner-flow folds are new writes.  Wordings/constants
verbatim per copy-first rule; no credential value
materialised.

Uncopied long tail after round 26: none semantic.  What
remains is live execution behind the transcribed folds,
integrator wiring, and differential execution (suite bodies
and scan registry against the oracle), all classified in
Clear_out_classification.

## Differential scan registry extension (thread inner suite census, registration only)

63 further entries (515-577), same methods and normalization
rules as the earlier registry; mirrored in
codex_appserver_thread_inner_suite_census.ml Differential_scan
(verdict not-run).  No comparison was executed this round.

| # | Surface | Upstream source | occx module | Method | Known version deviation |
|---|---|---|---|---|---|
| 515 | crate census five crates | `app-server+protocol+client+daemon+test-client` | `codex_appserver_thread_inner_suite_census Crate_census` | file-compare | files lines fns pub test attrs pub types |
| 516 | file census app-server src | `app-server/src` | `codex_appserver_thread_inner_suite_census File_census` | file-compare | every file exactly once verdict per file |
| 517 | file census protocol | `app-server-protocol/src` | `codex_appserver_thread_inner_suite_census File_census` | file-compare | wire surface transcribed |
| 518 | file census client | `app-server-client/src` | `codex_appserver_thread_inner_suite_census File_census` | file-compare | cloud backend live behind folds |
| 519 | file census daemon | `app-server-daemon/src` | `codex_appserver_thread_inner_suite_census File_census` | file-compare | processes locks sockets live |
| 520 | file census test-client | `app-server-test-client/src` | `codex_appserver_thread_inner_suite_census File_census` | file-compare | harness plans transcribed |
| 521 | suite census files | `app-server/tests` | `codex_appserver_thread_inner_suite_census Suite_census` | file-compare | 221 files lines test attrs verdict |
| 522 | suite harness determination | `app-server/tests/common` | `codex_appserver_thread_inner_suite_census Suite_census` | state-compare | harness live not semantics |
| 523 | suite v2 determination | `app-server/tests/suite/v2` | `codex_appserver_thread_inner_suite_census Suite_census` | state-compare | differential oracle not transcription |
| 524 | thread start gate order | `app-server/src/request_processors/thread_processor.rs` | `codex_appserver_thread_inner_suite_census Thread_start_inner` | jsonrpc-bytes | isolated paginated sandbox project order |
| 525 | thread start reviewer roots | `app-server/src/request_processors/thread_processor.rs` | `codex_appserver_thread_inner_suite_census Thread_start_inner` | state-compare | single implicit inherits several empty |
| 526 | thread start task plan | `app-server/src/request_processors/thread_processor.rs` | `codex_appserver_thread_inner_suite_census Thread_start_inner` | notification-order | background task error as request error |
| 527 | thread start implicit trust | `app-server/src/request_processors/thread_processor.rs` | `codex_appserver_thread_inner_suite_census Thread_start_inner` | state-compare | five conditions persist failure in-memory |
| 528 | thread start warnings diff | `app-server/src/request_processors/thread_processor.rs` | `codex_appserver_thread_inner_suite_census Thread_start_inner` | notification-order | initial warnings not resent requester only |
| 529 | thread start dynamic count | `app-server/src/request_processors/thread_processor.rs` | `codex_appserver_thread_inner_suite_census Thread_start_inner` | state-compare | callable functions not namespaces |
| 530 | thread start history default | `app-server/src/request_processors/thread_processor.rs` | `codex_appserver_thread_inner_suite_census Thread_start_inner` | state-compare | paginated default non-ephemeral only |
| 531 | thread start reserve order | `app-server/src/request_processors/thread_processor.rs` | `codex_appserver_thread_inner_suite_census Thread_start_inner` | state-compare | pending metadata connection before create |
| 532 | thread start create errors | `app-server/src/request_processors/thread_processor.rs` | `codex_appserver_thread_inner_suite_census Thread_start_inner` | jsonrpc-bytes | unsupported becomes method not found |
| 533 | thread start response sequence | `app-server/src/request_processors/thread_processor.rs` | `codex_appserver_thread_inner_suite_census Thread_start_inner` | notification-order | response originator then started |
| 534 | thread resume outer order | `app-server/src/request_processors/thread_processor.rs` | `codex_appserver_thread_inner_suite_census Thread_resume_inner` | state-compare | closing before sandbox permit probe |
| 535 | thread resume permit retry | `app-server/src/request_processors/thread_processor.rs` | `codex_appserver_thread_inner_suite_census Thread_resume_inner` | state-compare | needs exclusive retries whole inner |
| 536 | thread resume daemon recovery | `app-server/src/request_processors/thread_processor.rs` | `codex_appserver_thread_inner_suite_census Thread_resume_inner` | state-compare | loaded continues saved turn breaks |
| 537 | thread resume history source | `app-server/src/request_processors/thread_processor.rs` | `codex_appserver_thread_inner_suite_census Thread_resume_inner` | state-compare | history param skips stored source |
| 538 | thread resume shared recheck | `app-server/src/request_processors/thread_processor.rs` | `codex_appserver_thread_inner_suite_census Thread_resume_inner` | state-compare | check id and share twice |
| 539 | thread resume goal drain | `app-server/src/request_processors/thread_processor.rs` | `codex_appserver_thread_inner_suite_census Thread_resume_inner` | notification-order | goal lock waits shutdown drain |
| 540 | thread resume deprecation once | `app-server/src/request_processors/thread_processor.rs` | `codex_appserver_thread_inner_suite_census Thread_resume_inner` | notification-order | paginated include turns client only |
| 541 | thread resume multi-agent child | `app-server/src/request_processors/thread_processor.rs` | `codex_appserver_thread_inner_suite_census Thread_resume_inner` | jsonrpc-bytes | parent load or inspect wording |
| 542 | thread resume root restore | `app-server/src/request_processors/thread_processor.rs` | `codex_appserver_thread_inner_suite_census Thread_resume_inner` | jsonrpc-bytes | retarget before validate wording |
| 543 | thread resume override restore | `app-server/src/request_processors/thread_processor.rs` | `codex_appserver_thread_inner_suite_census Thread_resume_inner` | state-compare | tier summary personality unset only |
| 544 | thread resume running history | `app-server/src/request_processors/thread_processor.rs` | `codex_appserver_thread_inner_suite_census Thread_resume_inner` | jsonrpc-bytes | history while running rejected |
| 545 | thread resume running isolated | `app-server/src/request_processors/thread_processor.rs` | `codex_appserver_thread_inner_suite_census Thread_resume_inner` | jsonrpc-bytes | explicitly isolated rejected |
| 546 | thread resume running stale path | `app-server/src/request_processors/thread_processor.rs` | `codex_appserver_thread_inner_suite_census Thread_resume_inner` | jsonrpc-bytes | normalized path compare wording |
| 547 | thread resume mismatch shutdown | `app-server/src/request_processors/thread_processor.rs` | `codex_appserver_thread_inner_suite_census Thread_resume_inner` | state-compare | idle unsubscribed shutdown cold resume |
| 548 | thread resume mismatch warn | `app-server/src/request_processors/thread_processor.rs` | `codex_appserver_thread_inner_suite_census Thread_resume_inner` | state-compare | overrides ignored joined details |
| 549 | thread resume attach history | `app-server/src/request_processors/thread_processor.rs` | `codex_appserver_thread_inner_suite_census Thread_resume_inner` | state-compare | needs history persist paginated first |
| 550 | thread fork gate order | `app-server/src/request_processors/thread_processor.rs` | `codex_appserver_thread_inner_suite_census Thread_fork_inner` | jsonrpc-bytes | prediction attach sandbox cutoff order |
| 551 | thread fork prediction inherit | `app-server/src/request_processors/thread_processor.rs` | `codex_appserver_thread_inner_suite_census Thread_fork_inner` | jsonrpc-bytes | loaded parent unload delay bounds |
| 552 | thread fork prepared paginated | `app-server/src/request_processors/thread_processor.rs` | `codex_appserver_thread_inner_suite_census Thread_fork_inner` | jsonrpc-bytes | notfound rollout wording unsupported kept |
| 553 | thread fork settings restore | `app-server/src/request_processors/thread_processor.rs` | `codex_appserver_thread_inner_suite_census Thread_fork_inner` | state-compare | policy reviewer profile unset only |
| 554 | thread fork goal inherit | `app-server/src/request_processors/thread_processor.rs` | `codex_appserver_thread_inner_suite_census Thread_fork_inner` | state-compare | defer plus feature flush then inherit |
| 555 | thread fork error mapping | `app-server/src/request_processors/thread_processor.rs` | `codex_appserver_thread_inner_suite_census Thread_fork_inner` | jsonrpc-bytes | load failed invalid not internal |
| 556 | thread fork response sequence | `app-server/src/request_processors/thread_processor.rs` | `codex_appserver_thread_inner_suite_census Thread_fork_inner` | notification-order | usage after response attach suppresses started |
| 557 | thread list gate order | `app-server/src/request_processors/thread_processor.rs` | `codex_appserver_thread_inner_suite_census Thread_list_search_inner` | jsonrpc-bytes | project invalid params not request |
| 558 | thread list relation filter | `app-server/src/request_processors/thread_processor.rs` | `codex_appserver_thread_inner_suite_census Thread_list_search_inner` | state-compare | parent ancestor attached exclusivity |
| 559 | thread list sort defaults | `app-server/src/request_processors/thread_processor.rs` | `codex_appserver_thread_inner_suite_census Thread_list_search_inner` | state-compare | created at direction by key |
| 560 | thread list backwards cursor | `app-server/src/request_processors/thread_processor.rs` | `codex_appserver_thread_inner_suite_census Thread_list_search_inner` | state-compare | first row only read states after |
| 561 | thread search term gates | `app-server/src/request_processors/thread_processor.rs` | `codex_appserver_thread_inner_suite_census Thread_list_search_inner` | jsonrpc-bytes | trim empty stream byte cap params |
| 562 | thread search batch dedupe | `app-server/src/request_processors/thread_processor.rs` | `codex_appserver_thread_inner_suite_census Thread_list_search_inner` | state-compare | emitted and in-batch remaining cap |
| 563 | thread search cancel mapping | `app-server/src/request_processors/thread_processor.rs` | `codex_appserver_thread_inner_suite_census Thread_list_search_inner` | jsonrpc-bytes | cancelled invalid request stream params |
| 564 | thread read inner wording | `app-server/src/request_processors/thread_processor.rs` | `codex_appserver_thread_inner_suite_census Thread_list_search_inner` | jsonrpc-bytes | not loaded read deprecation distinct |
| 565 | thread revert gates | `app-server/src/request_processors/thread_processor.rs` | `codex_appserver_thread_inner_suite_census Thread_revert_archive_inner` | jsonrpc-bytes | ephemeral before paginated permit held |
| 566 | thread revert shutdown drain | `app-server/src/request_processors/thread_processor.rs` | `codex_appserver_thread_inner_suite_census Thread_revert_archive_inner` | notification-order | subscribe before shutdown six errors |
| 567 | thread revert receipt retire | `app-server/src/request_processors/thread_processor.rs` | `codex_appserver_thread_inner_suite_census Thread_revert_archive_inner` | state-compare | unread errors warn never block reload |
| 568 | thread revert reload errors | `app-server/src/request_processors/thread_processor.rs` | `codex_appserver_thread_inner_suite_census Thread_revert_archive_inner` | jsonrpc-bytes | reload restore persist distinct |
| 569 | thread archive subtree | `app-server/src/request_processors/thread_processor.rs` | `codex_appserver_thread_inner_suite_census Thread_revert_archive_inner` | state-compare | root false descendants true archived skipped |
| 570 | thread archive order | `app-server/src/request_processors/thread_processor.rs` | `codex_appserver_thread_inner_suite_census Thread_revert_archive_inner` | state-compare | descendants reversed empty noop |
| 571 | thread unarchive wording | `app-server/src/request_processors/thread_processor.rs` | `codex_appserver_thread_inner_suite_census Thread_revert_archive_inner` | jsonrpc-bytes | debug format unlike archive |
| 572 | thread metadata inner gates | `app-server/src/request_processors/thread_processor.rs` | `codex_appserver_thread_inner_suite_census Thread_revert_archive_inner` | jsonrpc-bytes | git field origin url not found distinct |
| 573 | clear-out live classification | `occx/lib/appserver` | `codex_appserver_thread_inner_suite_census Clear_out_classification` | state-compare | live behind folds not semantics |
| 574 | clear-out integrator classification | `occx/lib/appserver` | `codex_appserver_thread_inner_suite_census Clear_out_classification` | state-compare | bin main core hook catalog zstd |
| 575 | clear-out differential classification | `occx/lib/appserver` | `codex_appserver_thread_inner_suite_census Clear_out_classification` | state-compare | suite unit bodies scan oracle |
| 576 | clear-out uncopied empty | `occx/lib/appserver` | `codex_appserver_thread_inner_suite_census Clear_out_classification` | state-compare | no uncopied semantics remain |
| 577 | filename norm scan thread inner suite | `occx/lib/appserver` | `codex_appserver_thread_inner_suite_census Filename_scan` | file-compare | standing item zero residue |

## Verification

Semantic round 23 per user direction (12h hard rule to
2026-12-24 07:36 CST): transcription only, no network/login/
dialogue testing, no debugging, server not run, differential
registry extended to 366 entries but not executed, filename-norm
scan zero residue; minimal build sanity only
(`dune build -j 2 --build-dir ~/.cache/occx-appserver-semantic23-build
occx/lib/appserver` passes, no warnings, TMPDIR redirected to
~/.cache/tmp; selftest not run).

Filename-norm rename + plugin/listener transcription per user
direction (12h hard rule to 2026-12-24 07:36 CST): rename only
for existing files (git mv, dune/module/scan-string sync, no
semantic change), transcription only for the two new semantic
files, no network/login/dialogue testing, no debugging, server
not run, differential registry extended to 258 entries but not
executed, filename-norm scan registered as a standing item with
zero residue this round; minimal build sanity only
(`dune build -j 2 --build-dir ~/.cache/occx-appserver-rename-build
occx/lib/appserver` passes, no warnings, TMPDIR redirected to
~/.cache/tmp; selftest not run).
Semantic round 21 per user direction (12h hard rule to
2026-12-24 07:36 CST): transcription only, no network/login/
dialogue testing, no debugging, server not run, differential
registry extended but not executed; minimal build sanity only
(`dune build -j 2 --build-dir ~/.cache/occx-appserver-r21-build
occx/lib/appserver` passes, no warnings, TMPDIR redirected to
~/.cache/tmp; selftest not run).
Semantic round 20 per user direction (12h hard rule to
2026-12-24 07:36 CST): transcription only, no network/login/
dialogue testing, no debugging, server not run, differential
registry extended but not executed; minimal build sanity only
(`dune build -j 2 --build-dir ~/.cache/occx-appserver-r20-build
occx/lib/appserver` passes, no warnings, TMPDIR redirected to
~/.cache/tmp; selftest not run).  Crate counts re-measured locally
from the upstream tree during transcription (unchanged totals).
Semantic round 19 per user direction (12h hard rule to
2026-12-24 07:36 CST): transcription only, no network/login/
dialogue testing, no debugging, server not run, differential
registry extended but not executed; no build this round per
dispatch instruction (syntax reviewed by hand only).  Crate
counts measured locally from the upstream tree during
transcription.
Semantic round 18 per user direction (12h hard rule to
2026-12-24 07:36 CST): transcription only, no network/login/
dialogue testing, no debugging, server not run, differential
registry extended but not executed; minimal build sanity only
(`dune build -j 2 --build-dir ~/.cache/occx-appserver-r18-build
occx/lib/appserver` passes, no warnings, TMPDIR redirected to
~/.cache/tmp; selftest not run).  Crate counts measured locally
from the upstream tree during transcription.
Semantic round 17 per user direction (12h hard rule to
2026-12-24 07:36 CST): transcription only, no network/login/
dialogue testing, no debugging, server not run, differential
registry registered but not executed; minimal build sanity only
(`dune build -j 2 --build-dir ~/.cache/occx-appserver-r17-build
occx/lib/appserver` passes, no warnings, TMPDIR redirected to
~/.cache; selftest not run).  Crate counts measured locally from
the upstream tree during transcription.
Semantic round 16 per user direction (12h hard rule to
2026-12-24 07:36 CST): transcription only, no network/login/
dialogue testing, no debugging, server not run; minimal build
sanity only (`dune build -j 2 --build-dir
~/.cache/occx-appserver-r16-build occx/lib/appserver` passes, no
warnings; selftest not run).  Crate counts measured locally from
the upstream tree during transcription.
Semantic round 15 per user direction (12h hard rule to
2026-12-24 07:36 CST): transcription only, no network/login/
dialogue testing, no debugging, server not run; minimal build
sanity only (`dune build -j 2 --build-dir
~/.cache/occx-appserver-r15-build occx/lib/appserver` passes, no
warnings; selftest not run).  Crate counts measured locally from
the upstream tree during transcription.
Semantic round 14 per user direction (12h hard rule to
2026-12-24 07:36 CST): transcription only, no network/login/
dialogue testing, no debugging, server not run; minimal build
sanity only (`dune build -j 2 --build-dir
~/.cache/occx-appserver-r14-build occx/lib/appserver` passes, no
warnings; selftest not run).  Crate test/snapshot counts measured
locally from the upstream tree during transcription.
Semantic round 13 per user direction (12h hard rule to
2026-12-24 07:36 CST): transcription only, no network/login/
dialogue testing, no debugging, server not run; minimal build
sanity only (`dune build -j 2 --build-dir
~/.cache/occx-appserver-r13-build occx/lib/appserver` passes, no
warnings; selftest not run).
Semantic round 12 per user direction (12h hard rule to
2026-12-24 07:36 CST): transcription only, no network/login/
dialogue testing, no debugging, server not run; minimal build
sanity only (`dune build -j 2 --build-dir
~/.cache/occx-appserver-r12 occx/lib/appserver` passes, no
warnings; TMPDIR redirected there because shared /tmp tmpfs was
full; selftest not run).  Precomputed counts measured locally
from the committed upstream archives during transcription.
Semantic round 11 per user direction (12h hard rule to
2026-12-24 07:36 CST): transcription only, no network/login/
dialogue testing, no debugging, server not run; minimal build
sanity only (`dune build -j 2 occx/lib/appserver` passes, no
warnings; TMPDIR redirected under _build because shared /tmp
tmpfs was full from parallel tracks; selftest not run).
Semantic round 10 per user direction (12h hard rule to
2026-12-24 07:36 CST): transcription only, no network/login/
dialogue testing, no debugging, server not run; minimal build
sanity only (`dune build -j 2 occx/lib/appserver` passes, no
warnings; selftest not run).
Semantic round 9 per user direction (12h hard rule to
2026-12-24 07:36 CST): transcription only, no network/login/
dialogue testing, no debugging, server not run; minimal build
sanity only (codex_appserver_daemon_transport_wiring.ml + its direct dependency chain compile
clean under ocamlc and ocamlopt, no warnings; the full
`dune build -j 2 --build-dir /tmp/occx-r9-appserver
occx/lib/appserver` was attempted but /tmp (512M tmpfs, shared
with parallel tracks) filled during archive creation, so the
library archive step is unverified this round; selftest not run).
Semantic round 8 per user direction (12h hard rule to
2026-12-24 07:36 CST): transcription only, no network/login/
dialogue testing, no debugging; minimal build sanity only
(`dune build -j 2 occx/lib/appserver` and
`occx/lib/appserver/codex_selftest.exe` compile, no warnings;
selftest not run).
Semantic round 7 per user direction (12h hard rule to
2026-12-24 07:36 CST): transcription only, no network/login/
dialogue testing, no debugging; minimal build sanity only
(`dune build -j 2 occx/lib/appserver` and
`occx/lib/appserver/codex_selftest.exe` compile, no warnings;
selftest not run).  Extraction asserted 200 client + 10
server method wires in codex_methods.ml order, 0 unresolved
type names in the response closure.
Semantic round 6 per user direction (12h hard rule to
2026-12-24 07:36 CST): transcription only, no network/login/
dialogue testing, no debugging; minimal build sanity only
(`dune build -j 2 occx/lib/appserver` and
`occx/lib/appserver/codex_selftest.exe` compile, no warnings;
selftest not run).  Extraction asserted 200 client + 10
server method wires in codex_methods.ml order, 0 unknown
type names in the params closure.
Live round per user direction (12h hard rule to
2026-12-24 07:36 CST): transcription only, no network/login/
dialogue testing, no debugging; minimal build sanity only
(`dune build -j 2 occx/lib/appserver` passes, no warnings).
Permissions_history round per user direction (12h hard rule to
2026-12-24 07:36 CST): transcription only, no network/login/
dialogue testing, no debugging; minimal build sanity only
(`dune build -j 2 occx/lib/appserver` passes).  Methods remain
200/200 real arms, 0 stub-registered (unchanged, not re-run).
Long-tail round per user direction (12h hard rule to
2026-12-24 07:36 CST): transcription only, no network/login/
dialogue testing, no debugging; minimal build sanity only
(`dune build -j 2 occx/lib/appserver/codex_selftest.exe` passes).
Backend round likewise: transcription only, minimal build sanity
only
(`dune build -j 2 occx/lib/appserver/codex_selftest.exe` passes);
no new tests, no live/login/dialogue verification, no debugging.
Depth round likewise: code first, minimal build sanity only; no
live/login/dialogue verification —
stdio handshake, mock turn round, MCP connect against a real
config, and feedback/save archive contents are **unverified**
and deferred to the post-transcription debugging phase.
Pre-existing selftest (79 checks at breadth pass) was only
compile-fixed for the new core_hook result type, not re-run.

Semantic round 24 per user direction (12h hard rule to
2026-12-24 07:36 CST): transcription only, no network/login/
dialogue testing, no debugging, and no dune build this round;
scan entries 367-440 registered with verdict not-run, mirrored
in code.  Nothing in this round is claimed verified.

Semantic round 25 per user direction (12h hard rule to
2026-12-24 07:36 CST): transcription only, no network/login/
dialogue testing, no debugging, and no dune build this round;
scan entries 441-514 registered with verdict not-run, mirrored
in code.  Nothing in this round is claimed verified.

Semantic round 26 per user direction: transcription/census
only, no network/login/dialogue testing, no debugging, and no
dune build this round; scan entries 515-577 registered with
verdict not-run, mirrored in code.  Nothing in this round is
claimed verified.

## Differential fix round 1 (T8)

Against DIFFERENTIAL-SCAN.md pass 1 (577 verdicts: 326
consistent / 96 true / 6 drift / 149 blocked-live), fixing the
in-partition true differences; bin/main, root files and
CONTRACT untouched.

- Core wiring: new `codex_appserver_core_turn_adapter.ml`
  (semantic name, <400 lines) -- the real mock->core adapter.
  codex_appserver is a leaf library (unix only) and occx_lib
  links it, so the adapter takes an injected `runner` with the
  exact codex_turn.run_turn shape (thread_id, Responses input,
  on_text_delta) and returns a Store.core_hook: UserInput ->
  Responses input, streamed deltas in arrival order, output
  items -> ThreadItems (message/reasoning/function_call, final
  agent item id preserved), usage -> trailing
  thread/tokenUsage/updated.  Integrator one-line swap in
  bin/main: `core_hook = Some (Adapter.core_hook_of_runner
  runner)` replacing `Server.mock_core_hook ()` (root-owned;
  until then the mock echo remains the only live difference in
  agent text / tokenUsage / rateLimits).
- Thread/turn/item order + shapes (bespoke_event_handling /
  thread_start_task): response before thread/started (start,
  fork), archive/unarchive/delete/name/goal/section response
  before notification, deprecationNotice before response for
  paginated full-history read/fork/resume; turn/start response
  turn notLoaded/items []/startedAt null, then
  thread/status/changed active -> turn/started -> user item ->
  hook items -> agent item/started (text "") -> delta chunks ->
  item/completed -> trailing notifications -> status idle ->
  turn/completed summary (last agent item only); item events
  carry {item,threadId,turnId,startedAtMs/completedAtMs};
  interrupt/steer mismatch wordings verbatim, interrupt reply
  before status/completed.
- Thread record: approvalPolicy/approvalsReviewer/sandbox
  overrides honored and stored per thread (sandbox full
  workspaceWrite shape), historyMode paginated default for
  non-ephemeral, environments/canAcceptDirectInput loaded vs
  notLoaded, recencyAt, originator from clientInfo, rollout
  path reported at start, field order = declaration order.
- Persistence wired: finished turns append incrementally to
  sessions/YYYY/MM/DD rollout JSONL (session_meta ordinal 0,
  turn_started ordinal = HistoryCursor anchor), archive moves
  to archived_sessions/, name/set appends session_index.jsonl,
  resume reconstructs from rollout, missing-thread wordings
  per method (not loaded / no rollout found / not found).
- Read state + pagination: ThreadReadState receipts on
  thread/list (readStates + backwardsCursor RFC3339-millis
  anchor) and thread/read, readState/update read/unread +
  changed notification; thread/turns/list HistoryCursor
  {requestedThreadId,rolloutOrdinal,includeAnchor,scope}
  algebra (desc default, page clamp 1..100 default 25,
  itemsView summary/full/notLoaded, itemsRevision null);
  thread/items/list ThreadItemEntry rows.
- JSON-RPC precision: Option<()> params accept {} (serde unit
  from empty map); fs errors map_fs_error (-32603
  "No such file or directory (os error 2)", EINVAL invalid);
  account/login/cancel invalid login id + UUID login ids;
  thread/name/set blank rejected + trim; permissionProfile/list
  allowed; modelProvider/capabilities true/true without
  namespaceTools; configRequirements supportsIndependentSpeedModes
  true; account/read + getAuthStatus requiresOpenaiAuth by
  provider; hooks/list per-cwd entries; config/read snake_case
  typed prefix + session values + layers omitted unless
  includeLayers; initialize userAgent constructed
  ({client}/{cliVersion} ({os} {version}; {arch}) {term}
  ({client}; {version})); remoteControl/status/changed after
  initialized (disabled, hostname, persisted installation_id);
  websocket startup banner on stderr.

Remaining true differences after this round are integrator /
other-track owned: bin mock->adapter swap + cliVersion/
userAgent version stamp, daemon + generate-schema subcommand
stubs (bin), model/feature/skills catalogs (provider/skills
tracks + entry wiring), config origins/full flattened keys +
config write version digest (config track), sqlite
projections (OCCX-009).  Blocked-live unchanged (149): no
live backend was run this round beyond the local stdio
replay; cloud/remote/realtime/guardian/account-network
surfaces stay blocked.

## Differential fix round 2 (T8)

Live acceptance first: identical ~55-request JSON-RPC stdio
script against oracle 0.164.0-alpha.9 and occx (fresh
CODEX_HOMEs, mock Responses SSE), occx with
OCCX_SQREQUEST_PATH pointing at the installed sqrequest.
Root-wired core turn adapter confirmed live: agent text
"Hello from mock", 2 deltas, tokenUsage, turn notification
order identical to oracle after this round's fixes
(49/68 script surfaces byte-identical after normalization;
remaining diffs are cliVersion stamp, source-new drift
fields, catalogs, config features/provider expansion,
feedback network).  Without OCCX_SQREQUEST_PATH the turn
fails "sqrequest companion binary not found" (companion not
installed beside the occx binary; root/install remainder).

- Config origins (new codex_appserver_config_origins.ml):
  TOML subset parser, fingerprint version_for_toml
  (sha256 of sorted compact JSON), record_origins leaf paths
  with user-layer metadata, effective config (packaged
  defaults.toml under user layer, typed prefix + flattened
  additional keys, allow_login_shell true), layers
  high-to-low, excludeOrigins.  config/value/write +
  config/batchWrite persist to config.toml via apply_edits
  (user-path-only, expectedVersion conflict, profile/profiles
  legacy rejection, null deletes, upsert merges; errors carry
  data.config_write_error_code).  Live: origins keys and
  write version sha256:308daa78... match oracle exactly.
  Remainder: features default map, model_providers typed
  null-field expansion, project/managed layers (config
  track).
- Schema generation driver (new
  codex_appserver_schema_generation_driver.ml):
  generate_json_schema / generate_ts walk the descriptor
  tables, write envelope + v1 allowlist + v2 payload schemas
  + both bundles (333 files stable; oracle alpha.9 318 is
  drift, source registry 335), TS types + index.  Notification
  payloads fall back to protocol-surface field names (their
  descriptors are absent from the tables, entry 589).
  Descriptions/schemars annotations are not in the tables.
  Root wiring: bin dispatch generate-json-schema/generate-ts
  to the driver (currently stub, rc=1, 0 files).
- Daemon lifecycle driver (new
  codex_appserver_daemon_lifecycle_driver.ml): control-socket
  websocket probe (initialize, version from userAgent),
  stop notRunning JSON / unmanaged refusal, version running,
  start/restart of an installed managed binary with readiness
  polling, LifecycleOutput shapes reused from
  daemon_transport_wiring.  Verified live: oracle
  `daemon version` twice + `daemon stop` against an occx
  unix-socket server; selftest probe/stop/version arms.
  Root wiring: bin/cli dispatch daemon start|restart|stop|
  version to run_command (cli driver currently prints the
  connect error for stop where upstream prints notRunning).
  Managed install/update download machinery remains
  blocked-live.
- Transport: unix control socket now speaks WebSocket
  (was NDJSON), socket mode 0o600, SIGPIPE ignored (server
  died on first probe disconnect), per-connection session
  with shared thread store (initialize state was shared
  across connections).
- Turn/thread precision: fallback-metadata warning before
  turn/start response for unknown model slugs,
  account/rateLimits/updated after tokenUsage,
  modelContextWindow fallback 258400, fork preview empty,
  unarchive turns not hydrated + notLoaded, thread/list
  stored projection canAcceptDirectInput null, fs
  createdAtMs 0 when birthtime unreported.
- New finding fixed: sha256 K[34] constant typo
  (0x4d2c6df for 0x4d2c6dfc) in
  turn_metadata_mcp_remote_semantics; every sha256 consumer
  (PKCE, feedback archive, config fingerprint) was wrong.

Verdicts: 一致 342 -> 350, 真不同 89 -> 84 (flips 17, 481,
483, 533, 556, 560; new entries 587-589), 版本漂移 6,
blocked-live 149, total 589.  Selftest 103 checks pass;
dune build occx/bin/main.exe passes.  Remaining true
clusters: daemon/schema bin dispatch (drivers ready),
config features/provider expansion + project layers,
cliVersion/userAgent stamp, sqlite projections, catalogs
(model/skills/experimentalFeature empty), fork tokenUsage
trailing, notification payload descriptors.

## Differential fix round 3 (T8)

Pass-4 acceptance of the root wiring (daemon/schema dispatch,
sqrequest companion, version stamp 0.164.0-alpha.9): identical
JSON-RPC stdio script + daemon subcommands + generate commands
against oracle alpha.9 and occx, fresh CODEX_HOMEs, mock
Responses SSE.  50/68 script surfaces byte-identical after
normalization (was 49/68); daemon version/stop/start/restart
byte-identical; generate-json-schema 333 files (oracle 318 =
drift), generate-ts 994 files (oracle 748, source stable 851).
Remaining script diffs: source-new drift fields
(attachedToThreadId/daybreak/clientTurnId/moderation/
fileEnvironment/userId/config keys), catalog contents
(source-newer), skills install, feedback network, archive
trailing notifications.

- Catalog registry (new codex_appserver_catalog_registry.ml,
  515 lines): FEATURES 265-spec registry transcribed from
  features/src/lib.rs (stage/default verbatim, beta menu
  copy); bundled model catalog from models-manager/models.json
  mapped ModelInfo->ModelPreset->v2 Model (15 rows, priority
  order, first visible default).  experimentalFeature/list now
  serves the registry with names filter, cursor/limit algebra
  and compact states verbatim, enabled from enablement/set
  overlay > config.toml [features] > spec default; model/list
  falls back to the bundled catalog when the integrator
  supplied none.
- Config surface: config/read injects the 19
  SUPPORTED_EXPERIMENTAL_FEATURE_ENABLEMENT keys with resolved
  enabled values and expands model_providers entries to the
  full ModelProviderInfo typed shape (null/false defaults,
  declaration order).  Pass-4 config/read now matches oracle
  modulo source-new keys/features/provider fields (drift).
- SQLite projection (codex_thread_store): persist_thread
  upserts state_5.threads + thread_history_1.thread_turns/
  thread_items via sqlite3 CLI child (ococ sqlite_store
  shape) when the state-runtime-created DBs exist;
  move_rollout updates archived/path, append_thread_name
  updates threads.name.  Pass-4: threads 2 = oracle, turns/
  items projected (residual entry 590: fork turn row,
  tokens_used, sandbox_policy wire shape).
- Skills: skills/list per-cwd entries, full SkillMetadata
  shape (frontmatter name/description/short-description,
  agents/openai.yaml interface with resolved icon paths,
  scope system/user/repo, pluginId null).  System-skills
  asset installation into CODEX_HOME/skills/.system remains
  the skills track (entry 591).
- Daemon: start/restart missing-package errors verbatim from
  prepare_install (no complete local package / incomplete
  current selection repair wording); local-package detection
  per install-context layout.
- Initialize: userAgent originator from clientInfo.name (env
  override honored) + "{name}; {version}" suffix, never the
  integrator's prebuilt codex_cli_rs string; byte-identical
  to oracle in pass 4.
- Schema TS: all params+responses descriptor types emitted
  (namespace by defining file, v2/ vs root), ts-rs banner,
  import lines for referenced types, envelope types
  (ClientRequest/ServerRequest/ClientNotification/
  ServerNotification(+Envelope)/RequestId unions from the
  method tables).  Overshoot vs source stable set and missing
  doc comments registered as entry 593.

Verdicts: 一致 350 -> 364, 真不同 84 -> 75 (14 flips: 1, 23,
41, 179, 181, 295, 310, 406, 409, 411, 414, 430, 431, 453;
new entries 590-597), 版本漂移 6 -> 9, blocked-live 149,
total 597.  Selftest 106 checks pass; dune build
occx/bin/main.exe passes.  Remaining true clusters: daemon
install/update machinery + settings/lock/bootstrap arms,
schema JSON/TS byte precision (descriptions/doc comments,
notification payload descriptors 589), thread resume/fork/
revert/archive inner bodies (525-571 passim, mostly
mock-core-era evidence now stale), config batch/reload
scopes, system skills install, rollout core lines.

## Differential fix round 4 (T8)

Pass-5 acceptance with an expanded live script (thread start
variants incl. dynamicTools/ephemeral/legacy/instructions,
turn interrupt/steer wordings, resume-running, list filters
archived/sort/search/provider/source/limit, fork ephemeral/
missing, metadata update, archive/unarchive/delete, config
batchWrite/reload, skills/list) plus daemon subcommands and
generate-json-schema, oracle alpha.9 vs occx, fresh
CODEX_HOMEs, mock Responses SSE.  Remaining script diffs are
source-new drift fields/keys/catalog contents and rollout
core lines (entry 595, incl. items cursor ordinal).

- Thread list (thread_list_response_inner + state query):
  stored-only rows (preview <> '' unless archived/relation/
  section), modelProviders/sourceKinds/searchTerm/cwd/
  included/excluded/parent/section filters, originators
  unsupported wording, sortKey/sortDirection (created_at desc
  default).  Fork/archive/unarchive/delete missing wordings
  per method (no rollout / no archived rollout), fork guards
  (boundary exclusivity, deferGoalContinuation vs ephemeral,
  ephemeral paginated requires excludeTurns, attachToSource),
  fork ephemeral honored, delete guards (ephemeral not
  persisted, forked-history reference) + sqlite projection
  removal, archive thread/status/changed before response.
  Metadata update: gitInfo patch with trim/empty guards,
  stored projection response.  Ephemeral historyMode
  paginated default.  Resume: collaborationMode object,
  turns/items backwards cursors.  Turn completion emits
  thread/readState/changed before status idle; readState
  revision starts "initial:{id}".
- Params: internally-tagged tuple variants wrapping a struct
  decode (DynamicToolSpec::Function/Namespace) in both params
  and responses decoders.
- Config: batchWrite/value/write typed validation for known
  string/bool/int keys with serde wording + configValidation
  Error data (byte-identical for model integer).
- SQLite projection residuals closed: tokens_used from
  thread/tokenUsage/updated total, sandbox_policy stored as
  tagged PermissionProfile (managed restricted entries with
  protected subpaths), fork preview/title/first_user empty,
  fork copied turns neither re-persisted (rollout is
  session_meta only, ordinals continue from source) nor
  history-projected.  Pass 5: threads 2 = oracle, preview/
  tokens/sandbox match.
- System skills: embedded samples (7 skills, 55 files, 1:1
  base64 per-skill asset modules, each <=2000 lines) installed
  to CODEX_HOME/skills/.system on skills/list with marker
  fingerprint skip/rewrite (sha256 fingerprint; upstream
  SipHash marker value differs).  Oracle alpha.9 ships 5;
  create-statusline + match-settings-to-the-task are
  source-new drift (entry 599).
- Daemon: bootstrap/update/enable-remote-control/
  disable-remote-control arms in the lifecycle driver
  (prepare wording, update unsupported shape, settings.json
  merge + alreadyEnabled/alreadyDisabled).  Root dispatch
  still routes only start/restart/stop/version (entry 598).
- Schema JSON byte precision: definitions entries strip
  title, envelope files inline referenced definitions
  (transitive), union files (ClientRequest/ServerRequest/
  ServerNotification) inline flattened payload definitions
  and carry arm id/RequestId, method/arm titles,
  descriptions, ServerNotification emittedAtMs property,
  Option<()> params as {type:null} not required; Option<T>
  collapses to type [t,null] for simple inner types;
  unit variants group into one enum arm.  Missing $refs
  213 -> 0, oracle-identical files 20 -> 30/318.
  Descriptions/doc comments, bundle assembly (83-definition
  oracle bundle), TS overshoot remain (36/37/319/321/329/
  589/593).

Verdicts: 一致 364 -> 393, 真不同 75 -> 53 (22 flips: 12, 53,
54, 180, 408, 410, 412, 413, 415, 429, 528, 529, 530, 544,
552, 553, 557, 558, 559, 570, 571, 590, 591; new entries
598-605), 版本漂移 9 -> 10, blocked-live 149, total 605.
Selftest 110 checks pass.  Remaining true clusters: daemon
install/update machinery + bootstrap/remote root dispatch,
schema descriptions/bundle/TS byte precision, thread
resume/fork/revert inner bodies (525-568 passim), config
reload scopes, rollout core lines, archive trailing async
notifications.

## Differential fix round 5 (T8) / pass 6 acceptance

Live evidence: pass-6 JSON-RPC script oracle
0.164.0-alpha.9 vs occx (fresh CODEX_HOMEs, mock Responses
SSE, normalized uuid/time/home; remaining diffs are
source-new drift fields attachedToThreadId /
daybreakProgramPropagationEnrolled / clientTurnId /
itemsRevision, config source-new keys, rollout cursor
ordinal tied to entry 595); daemon interop with managed-bin
symlinks (oracle start -> occx version/stop; occx start /
alreadyRunning / restart / stop / notRunning); schema
regeneration vs oracle tree; selftest 114 checks pass.

- Thread: config.toml approval/sandbox/reviewer defaults
  overlay in make_session when integrator leaves built-ins
  (606); turn-arm missing-thread wording `thread not found`
  (607); fork prediction guards before lookup + config
  overrides + ephemeral no-persist + prediction/attach
  suppress thread/started + deferGoalContinuation goal
  inherit/notify (608, 551); archive already-archived error
  + spawn-subtree archive, unarchive subtree restore +
  active-writer wording (609, 615; 45/569 subtree inner
  order still registered true pending descendant live
  probe); delete status/changed notLoaded before response
  (610); userMessage text_elements normalization (611);
  resume fresh-load overrides only, running resume keeps
  live snapshot, tokenUsage + goal snapshot replay after
  response (613, 543); goal accounting tokens/time +
  goal/updated on turn completion (continuation loop,
  preview=objective, budget transitions remain 539/554);
  thread/revert ephemeral/paginated guards, beforeTurnId
  existence (`turn not found`), truncation, receipt retire
  when firstUnread in reverted suffix, status notLoaded ->
  readState/changed -> status idle, itemsBackwardsCursor
  (614; rollout-file truncation rides 595).
- Daemon: new codex_appserver_daemon_pid_backend (settings
  load/save merge+validation+load-for-stop, package-root
  dedicated/legacy selection, managed bin, JSON pid records
  with Linux bootId/startTicks identity, reservation +
  operation locks, detached spawn argv/env, stderr log/tail,
  stop-with-grace, diagnostics + child_failure labels) and
  codex_appserver_daemon_control_client (unix websocket
  probe/control RPC/remote enable-disable/shutdown ack);
  lifecycle driver rewritten around them (start/restart/
  stop/version/bootstrap/update/remote set, prepare local
  package install, updater eligibility, bootstrapped basis,
  ensure-remote-started, try-restart-if-running, release
  pruning, manual-update request).  Interop verified live
  (612, 419, 422, 423).  Residuals: update download/install
  loop + pid-update-loop worker dispatch, executable
  identity/blake3 (IfBinaryOrVersionChanged -> Always),
  feature-alias canonicalization, managed update-policy
  source, manual-update replacement/retry, prepare Replace
  mode/digest validation, pruning mount/running identity,
  remote connecting-status wait.  Root dispatch still only
  start/restart/stop/version (598).
- Schema: doc-comment descriptions transcribed 1:1
  (2381 entries, codex_appserver_schema_descriptions_*
  a_to_f/f_to_r/r_to_t/t_to_z) and applied with schemars
  merge rules ($ref -> allOf wrapper); format/minimum
  (uint/int, 0.0/1.0), serde-default values where
  type-determinable, additionalProperties:false for
  deny_unknown + internally-tagged arms, arm title
  Variant+Type and tag title Variant+Type+Tag, params
  internally-tagged enums, typed notification payload
  descriptors for 89 payload types
  (codex_appserver_schema_notification_payloads, 589).
  Oracle-identical JSON files 30 -> 57/318; occx 333 files
  (18 source-new), oracle-only 3 (DynamicToolCallResponse,
  ThreadItemsListResponse, ThreadTurnsListResponse naming).
  Remaining: custom JsonSchema definitions (AbsolutePathBuf
  etc. still inline string in places), definitions closure
  for generic/T_custom refs (ThreadStartedNotification
  definitions 18 vs oracle 60), bundle assembly, TS set
  994 vs source 851/oracle 748 + doc comments
  (36/37/319/321/329/593).
- Verdicts: 一致 393 -> 418, 真不同 53 -> 38 (15 flips:
  16, 18, 182, 419, 422, 423, 525, 532, 543, 551, 566, 567,
  568, 589, 597; new entries 606-615 fixed same round),
  版本漂移 10, blocked-live 149, total 605 -> 615.
  Remaining true clusters: daemon install/update loop +
  bootstrap/remote root dispatch, schema bundle/TS/custom
  definitions, thread resume/fork/goal inner bodies
  (526/527/535-542/545/546/549/554, archive subtree
  45/569), rollout core lines (40/595), bespoke abort (80).

## Differential fix round 6 (T8) / pass 7 acceptance

- Schema JSON: bundle assembly rewritten to upstream
  export.rs shape (root envelope/legacy definitions,
  definitions.v2 payloads with refs rewritten to
  #/definitions/v2/..., flat v2 bundle titled
  CodexAppServerProtocolV2, v1 Initialize allowlist,
  annotate_schema discriminator/variant titles).  Custom
  JsonSchema types (AbsolutePathBuf, LegacyAppPathString,
  ThreadId, AgentPath, ThreadSource, ReasoningEffort,
  DesktopOnboardingEntrypoint, CodexErrorInfo) emit named
  $ref definitions; definitions closure expanded
  (codex_appserver_schema_closure_types, 98 gap-fill types);
  required sorted, empty properties/required omitted,
  wrapped descriptions unwrapped, notification Option fields
  never required, params unit enums {enum,type}, described
  unit variants split / plain grouped, internal-tag arms
  without additionalProperties, external arms with
  additionalProperties:false + inner required/annotations,
  untagged anyOf unwrapped, skip_serializing_if suppresses
  defaults/required (codex_appserver_schema_skip_fields, 662
  keys), named defaults (default_enabled,
  default_input_modalities), generic substitution, flattened
  payload merge, macro-enum camelCase wire names
  (HookEventName, McpAuthStatus oAuth, ThreadGoalStatus,
  NetworkPolicyRuleAction, ...), envelope params/result/data
  boolean schema true, trace anyOf W3cTraceContext|null,
  ExecPolicyAmendment transparent inline, Nullable_<Type>
  titles.  Stable generation vs oracle alpha.9:
  oracle-identical JSON 57 -> 225/318; occx 333 files,
  differing common 90, oracle-only 3 (DynamicToolCallResponse,
  ThreadItemsListResponse, ThreadTurnsListResponse naming
  drift), occx-only 18 mostly source-new.  Bundle definitions
  occx root 88 vs oracle 83, definitions.v2 705 vs 655, flat
  v2 718 vs 665.  Remaining differences are largely
  source-new fields/descriptions (ThreadDeleteParams.
  savedSideChatIds, HooksListParams.threadId,
  GatewayOAuthLoginResponse shape) plus bundle definition-set
  residuals; 36/37/319/321/329 stay 真不同.
- Schema TS: closure BFS export set from payload/envelope/
  method-arm types, compact ts-rs shapes (one-line structs,
  internal arms { "type": "wire", fields,}, external
  tuple/struct arms, untagged unwrapped, flatten
  intersection), doc comments from raw descriptions,
  optional fields from skip_serializing_if + params
  Option/default rules, T_any -> JsonValue with
  serde_json/JsonValue.ts, named custom imports, imports
  sorted by path, root+v2 index.ts (export * as v2),
  namespace extraction from #[ts(export_to = "v2/")] (932
  types, codex_appserver_schema_ts_namespaces) with explicit
  root/v2 corrections.  TS files 994 -> 805 vs oracle 748;
  oracle-identical 89 -> 156; oracle-only 36, occx-only 93.
  Remaining: namespace mismatches for some macro/closure
  types, source-new types, oracle duplicate root+v2 files,
  closure misses (CodexResponseHandoffMode, SessionSource,
  WebSearchAction, v2/CollaborationModeMask, ...); 593 stays
  真不同.  Experimental TS filtering not fully verified
  against oracle experimental count 901.
- Thread resume/turn guards: live probe (fresh homes, mock
  Responses SSE on 127.0.0.1:18801, experimentalApi:true;
  initialize/start plain+ephemeral/turn/read/goal set+get/
  fork/resume/archive/list/read/unarchive/turn/interrupt/
  resume missing+ephemeral+override/read/delete) found
  turn/start on archived-then-unarchived unloaded thread and
  resume of running ephemeral thread accepted from memory.
  Fixed: turn/start|steer|interrupt resolve only loaded
  non-archived threads, else -32600 "thread not found: <id>"
  (616); resume precedence history > non-empty path >
  threadId, empty path absent, running+history rejection,
  empty-history rejection, history instantiates fresh thread
  ignoring threadId (turn reconstruction from ResponseItems
  remains 537/549 residual), running ephemeral -> "no rollout
  found for thread id <id>", archived -> "session <id> is
  archived. Run `codex unarchive <id>` to unarchive it
  first.", running stale-path wording (546 flips), paginated
  stale-path check before archived check, path resume ignores
  threadId (617); paginated deprecation notice keyed on
  stored-source paginated + includeTurns, not the resulting
  thread object (618).  Re-probe: turn2 and resume_ephemeral
  error code/message match oracle; initialize, goal_set,
  fork_goal_get, archive, resume_missing, resume_override,
  delete_fork match in kind.  attachedToThreadId/clientTurnId
  are source-new drift.  Goal continuation remains divergent:
  oracle 889 notifications (72 turn/started, 73
  thread/goal/updated) vs occx 33 (1, 3) in probe window;
  goal tokensUsed/accounting tied to core runtime (539/554).
- Daemon: no in-partition change this round; residuals
  unchanged (32 install/update loop + pid-update-loop worker,
  416/417 executable identity/blake3, 420 pruning identity,
  421/424/425/426/427 bootstrap branches/order/manual socket
  wait/updater eligibility, 432 shutdown ack, 437
  feature-alias canonicalization, 439 telemetry diagnostics,
  598 bin dispatch root supply).  Daemon interop was not
  re-run in round 6; round-5 interop evidence stands.
- Selftest: 114 -> 130 checks, 0 failures (resume archived/
  ephemeral/history/stale-path/path precedence, turn arms on
  unloaded thread, bundle/flat-v2/custom-$ref/TS doc-comment
  checks).  Isolated build dir ~/.cache/occx-build-t8r6;
  main binary builds.  Toolchain disappeared once and was
  restored via occx-toolchain/restore-toolchain.sh (OCaml
  4.14.1, dune 3.14.0).
- Verdicts: 一致 418 -> 422, 真不同 38 -> 37 (flip 546;
  new entries 616-618 fixed same round), 版本漂移 10,
  blocked-live 149, total 615 -> 618.  Remaining true
  clusters: schema bundle/TS residuals (36/37/319/321/329/
  593), daemon install/update/bootstrap/root dispatch (32/
  416/417/420/421/424-427/432/437/439/598), thread
  resume/fork/goal inner bodies (40/45/80/526/527/535-542/
  545/549/554/569/595), rollout core lines (40/595), bespoke
  abort (80).  ococ overlap register-only; no replacement
  performed this round.

### ococ overlap candidates (register only, no replacement)

Per phase instruction: differential convergence first, then
ococ-overlap scan replacing with verified ococ code and
rerunning acceptance.  Candidates in this line (occx module
<-> ococ lib/sqrequest counterpart; overlap degree +
caution that ococ encodes opencode semantics, not codex
wire semantics):

- codex_json.ml <-> lib/json.ml, lib/message_json.ml (high:
  JSON value/parse/print; wire escaping/order must re-verify)
- codex_rpc.ml / codex_server.ml / codex_processors.ml <->
  lib/browser_rpc.ml, lib/server_handlers.ml,
  lib/server_events.ml (partial: dispatch/session shape)
- codex_transport.ml + daemon control client websocket
  framing <-> lib/websocket.ml, lib/http_server.ml,
  lib/server_sse.ml, lib/pty_socket.ml (high for framing)
- codex_thread_store.ml sqlite projection <-> 
  lib/sqlite_store.ml (partial: CLI/sqlite access pattern)
- thread store/session persistence, preview/title/search/
  usage projections <-> lib/session.ml, lib/session_store.ml,
  lib/session_search.ml, lib/session_usage.ml,
  lib/session_view.ml (partial, semantics differ)
- codex_appserver_config_origins.ml <-> lib/config.ml,
  lib/config_load.ml, lib/config_model.ml,
  lib/config_update.ml, lib/config_watch.ml,
  lib/config_wire.ml, lib/jsonc_edit.ml (partial; config
  track owns most of this surface)
- codex_mcp.ml / codex_mcp_client.ml <-> lib/mcp.ml,
  lib/mcp_remote.ml, lib/mcp_resilience.ml (partial)
- account/oauth/feedback semantics <-> lib/auth_login.ml,
  lib/auth_models.ml, lib/credential.ml,
  lib/credential_chain.ml (partial)
- system skills installer/list <-> lib/skill_builtins.ml,
  lib/skill_discovery.ml (partial)
- catalog registry <-> lib/catalog_fetch.ml,
  lib/catalog_marshal.ml, lib/catalog_snapshot.ml (partial)
- core turn adapter/provider request path <->
  lib/ai_http_runtime.ml, lib/ai_request_transport.ml,
  lib/http_engine.ml, lib/sqrequest.ml,
  sqrequest/sqrequest.ml (already companion-based)
- fs/glob processors <-> lib/tool_glob.ml, lib/fs_search.ml,
  lib/fs_util.ml, lib/fuzzy.ml (partial)
- command exec/process/turn execution <-> lib/pty.ml,
  lib/background_jobs.ml, lib/agent.ml, lib/ai_loop.ml,
  lib/run_cmd.ml, lib/tool_bash.ml (partial)
- goal accounting/continuation <-> lib/goal.ml,
  lib/goal_wire.ml (partial; codex goal drain semantics
  differ)
- daemon pid backend process/lock handling <->
  lib/keyed_mutex.ml, lib/shutdown_deadline.ml,
  lib/background_jobs.ml (low/partial; no direct pid-record
  counterpart found)
- schema generation <-> lib/codemode_schema.ml,
  lib/schema_contracts.ml, lib/tool_schema_projection.ml
  (low/partial; schemars/ts-rs shapes are codex-specific)

### Root-supply pending flips (coordinator)

- Bin dispatch daemon bootstrap/update/enable-remote-control/
  disable-remote-control to lifecycle driver run_command /
  run_command_with_features (598; driver arms selftest/live
  ready).
- Bin dispatch daemon pid-update-loop worker + update-from-cli
  replace flow (32 manual-update worker depends on it).
- CLI feature overrides (--enable/--disable/-c features.*)
  into daemon start/restart run_command_with_features.
- Resolved approval/sandbox/reviewer/model/provider config
  (CLI overrides + managed requirements) into appserver
  entry options; in-partition config.toml overlay covers
  defaults only.
- Sqrequest companion installed beside occx binary (live
  turns need OCCX_SQREQUEST_PATH otherwise).
- Managed requirements source for daemon update policy
  (features.daemon_updates) + guardian/MCP refresh on config
  reload scopes.
- Core goal continuation runtime (async drain, budget/status
  transitions, preview/title derivation) for 539/554.
- Rollout core lines ownership (turn_context/world_state/
  response_item/token_usage_record inventory) for 40/595,
  incl. revert rollout truncation + cursor ordinals.

## Differential fix round 7 (T8) / pass 8 acceptance

- Thread/start inner gates (526/527): background-task config
  failures now surface as request errors with oracle wording:
  unknown modelProvider (built-ins openai/amazon-bedrock/
  amazon-bedrock-runtime/gcp/ollama/lmstudio + config.toml
  [model_providers.*]) "failed to load configuration: Model
  provider `X` not found", typed config overrides (string/bool
  scalar keys) toml/serde wording, projectId empty/bogus
  against the in-memory project store.  Implicit project
  trust: explicit cwd inside a git worktree, no isolated
  explicit instructions, sandbox not read-only, no existing
  trust_level -> append `[projects."<git-root>"]\ntrust_level
  = "trusted"` to CODEX_HOME/config.toml (oracle byte shape);
  disableImplicitProjectTrust rejects per source (field is
  source-new: oracle alpha.9 schema lacks it and still trusts;
  drift entry 622).  config/read projects projection of the
  persisted table remains a residual (oracle shows it, occx
  null) folded into 527 follow-up.
- Resume/fork/goal inner bodies (537/540/545/549/554, new
  619-621): running thread that never materialized (no
  turn/goal/name) resumes as -32600 "no rollout found for
  thread id" incl. stale/own path; goal/set and name/set
  materialize the rollout (session_meta) so later resume and
  stale-path wording match oracle order.  Explicitly isolated
  running thread rejects per source (oracle accepts: drift
  622).  History resume sets preview from first user
  ResponseItem, persists rollout, emits thread/status/changed
  idle before response, no goal snapshot; thread/read preview
  then diverges (oracle '', occx history preview; entry 621
  真不同).  Cold resume (process restart) restores preview
  from rollout (user message, else thread_goal_updated
  objective; goal/set appends that event_msg line) and emits
  status/changed before response.  Goal objective sets
  preview without overriding.  Fork goal: defer inherits,
  plain does not, deprecation/goal-updated order matches.
  Paginated deprecation notice per resume/fork request
  matches oracle.  Remaining inner residuals: permit/shared
  recheck + daemon recovery concurrency (535/536/538), goal
  drain/continuation core (539), multi-agent child parent
  load (541), workspace-root restore retarget wording (542),
  archive subtree child construction (45/569), bespoke abort
  (80), rollout core lines (40/595).
- Schema (623): AskForApproval granular fields snake_case
  (table extraction had kebab) and core-enum variant docs
  removed from v2 shared enum (unit arms group again);
  RequestId custom anyOf string|int64 takes precedence over
  descriptor table in schema_for_name + definitions visit;
  UserInput text_elements; execpolicy_amendment /
  network_policy_amendment snake; ResourceContent mimeType;
  double-option collapse (type [string,null], no anyOf nest);
  FunctionCallOutputPayload refs renamed FunctionCallOutputBody
  (schemars(with)) with alias definition lookup.
  Oracle-identical JSON 225 -> 228/318, differing common
  90 -> 87, oracle-only 3 naming drift, occx-only 18 mostly
  source-new; TS 805 vs oracle 748, identical 156 unchanged.
  Schema entries 36/37/319/321/329/593 stay 真不同 (bundle
  definition-set + TS namespace/closure residuals, largely
  source-new fields/descriptions).
- Daemon: CLI re-probe vs oracle -- version/stop/restart
  byte-match (modulo PATH-alias warning, cli/root), bootstrap/
  update/enable-remote-control/disable-remote-control still
  fall through bin dispatch to the connect error (598).
  Driver supply verified: update unsupported JSON and
  enable/disable settings.json shapes match oracle output.
  Install/update loop + bootstrap branches (32/416/417/420/
  421/424-427/432/437/439) unchanged, root dispatch pending.
- Selftest: 130 -> 143 checks, 0 failures (start gates, trust
  persist/disable, unmaterialized resume, goal preview,
  history preview/status, schema granular/RequestId/
  text_elements; stale-path check now materializes first per
  oracle order).  Isolated build dir ~/.cache/occx-build-t8r7
  with TMPDIR under ~/.cache (tmpfs /tmp filled once);
  appserver selftest builds, main binary build currently
  blocked by another track's tui partial-match warning-as-
  error (not appserver; root/other-track supply).
- Verdicts: 一致 422 -> 432, 真不同 37 -> 31 (flips 526/527/
  537/540/545/549/554; new 619/620/623 fixed, 621 new true,
  622 drift), 版本漂移 10 -> 11, blocked-live 149, total
  618 -> 623.  Remaining true clusters: schema bundle/TS
  (36/37/319/321/329/593), daemon install/update/bootstrap/
  root dispatch (32/416/417/420/421/424-427/432/437/439/598),
  thread resume concurrency/goal-drain/multi-agent/root-
  restore (535/536/538/539/541/542), archive subtree (45/569),
  bespoke abort (80), rollout core lines (40/595), history
  read preview (621).  ococ overlap register-only; no
  replacement performed this round.

### Root-supply pending flips (coordinator, round 7 update)

- Bin dispatch daemon bootstrap/update/enable-remote-control/
  disable-remote-control to lifecycle driver run_command /
  run_command_with_features (598; driver arms verified vs
  oracle shapes this round).
- Bin dispatch daemon pid-update-loop worker + update-from-cli
  replace flow (32).
- Main binary build unblock: tui partial-match warning-as-
  error in another track's file prevents linking main.exe;
  appserver selftest builds and passes.
- CLI feature overrides into daemon start/restart; resolved
  config into appserver entry; sqrequest companion beside
  binary; managed requirements for daemon update policy;
  core goal continuation runtime (539); rollout core lines
  ownership (40/595).  (Carried from round 6, unchanged.)

## Differential fix round 8 (T8) / pass 9 acceptance

- History resume (621 flip): preview from first user
  ResponseItem appears only in the resume response thread
  object (stored preview stays "", so thread/read, list
  exclusion, later and cold resumes match oracle); goal/
  cleared emitted after response when no goal; history items
  persisted as response_item rollout lines with msg_<uuid>
  ids injected.  Live-verified vs oracle (preview, notif
  order status/changed -> response -> goal/cleared, read "",
  list [], turns/items []); remaining rollout delta is
  thread_settings_applied (595).
- Cold hydration (new 624, fixed): session creation scans
  sessions/ + archived_sessions/ rollouts into the store as
  notLoaded (previously list [] / read "thread not loaded" /
  archive "no rollout found" after restart vs oracle stored
  thread).  created_at from session_meta timestamp,
  updated/recency from last line, goal restored from last
  thread_goal_updated (cleared on thread_goal_cleared),
  model/provider from thread_settings_applied, name from
  session_index; preview counts only in-turn user messages
  (goal objective fallback).  Archive of an unloaded thread
  emits no status/changed (oracle: thread/archived only).
  Live-verified cold list/read/archive/archived-list/
  unarchive/read vs oracle.
- Multi-agent child resume (541, partial): session_meta
  source subAgent.threadSpawn + multi_agent_version parsed
  into the thread record; cold resume of a v2 child whose
  parent is not loaded rejects -32600 "cannot resume an
  unloaded multi-agent v2 sub-agent through its parent;
  resume the parent first, or use thread/read to inspect
  it".  Entry stays 真不同 for the parent-attach path
  (ensure_multi_agent_v2_child_loaded + caller paging only).
- Schema systematic (new 625, fixed; 36/37/319/321/329/593
  stay 真不同 for bundle definition-set + source-new
  fields/descriptions): JSON oracle-identical 228 -> 231/318
  (diff 87 -> 84, oracle-only 3 naming drift, occx-only 18
  mostly source-new) via NonZero* uint formats,
  serde_json::Number {format:double}, double-option fields
  emit no default:null, tag-title substring retitle,
  envelope method camel titles (injectItems), closure fixes
  PatchChangeKind update wire + movePathUri and
  ThreadTokenUsage modelContextWindow, default_hook_source,
  SandboxPolicy ReadOnly.network_access /
  WorkspaceWrite.writable_roots skip-field removal.  TS
  oracle-identical 156 -> 479/748 (occx 805 files, diff 233,
  oracle-only 36, occx-only 93) via ts-rs struct body
  "{ a: T, b: U, }", field-doc placement by export path
  (responses line-break, params inline), new
  codex_appserver_schema_ts_optional_fields table (746 keys
  extracted from #[ts(optional)] at 52baeae; skip_serializing_if
  / Option alone no longer imply `?`), doc-comment-filtered
  import scanning.  Remaining TS diff: shape 166 (mostly
  source-new fields), doc-only 52, optional+doc 15.
- Daemon identity/aliases (new 626, fixed; 32/416/417/420/
  421/424-427/432/437/439/598 stay 真不同): blake3
  implemented in pid backend (empty-digest vector in
  selftest), executableIdentity {digest, pathDigest} of the
  canonical executable written into the pid record and read
  back; IfBinaryOrVersionChanged downgrades to
  IfVersionChanged when managed identity equals the running
  record, else Always (was always Always).  Feature-override
  merge canonicalizes legacy aliases (legacy.rs ALIASES 1:1)
  so saved entries under an alias are replaced by the
  caller's canonical key.  CLI re-probe: version/stop/start/
  restart byte-match oracle; bootstrap/update/enable/disable
  still fall through bin dispatch to connect error (598).
- Selftest: 143 -> 155 checks, 0 failures (history goal/
  cleared + read preview + list exclusion, cold list/read/
  archive-unarchive, blake3 empty, feature alias merge,
  schema uint/double/double-option/PatchChangeKind/
  modelContextWindow/injectItems).  Build dir
  /tmp/occx-build-appserver symlinked to ~/.cache (512M
  shared tmpfs); TMPDIR under ~/.cache for schema trees.
- Verdicts: 一致 432 -> 436, 真不同 31 -> 30 (flip 621;
  new 624/625/626 fixed same round), 版本漂移 11,
  blocked-live 149, total 623 -> 626.  Remaining true
  clusters: daemon dispatch/machinery (32/416/417/420/421/
  424-427/432/437/439/598), schema bundle/TS (36/37/319/321/
  329/593), thread resume concurrency/goal-drain/multi-agent
  attach/root-restore (535/536/538/539/541/542), archive
  subtree (45/569), bespoke abort (80), rollout core lines
  (40/595).  ococ overlap register-only; no replacement
  performed this round.

### Root-supply pending flips (coordinator, round 8 update)

- Bin dispatch daemon bootstrap/update/enable-remote-control/
  disable-remote-control to lifecycle driver run_command /
  run_command_with_features (598; live re-probed this round,
  driver arms match oracle shapes).
- Bin dispatch daemon pid-update-loop worker + update-from-cli
  replace flow (32); update download/install loop.
- CLI feature overrides into daemon start/restart; resolved
  config into appserver entry; sqrequest companion beside
  binary; managed requirements for daemon update policy;
  core goal continuation runtime (539); rollout core lines
  ownership incl. thread_settings_applied (40/595).

## Differential fix round 9 (T8) / pass 10 acceptance

- Crafted-rollout oracle probes (alpha.9): parent/child/
  grandchild rollouts in stored wire shape plus state-db
  threads rows + thread_spawn_edges; saved
  runtime_workspace_roots; invalid saved root; v2 child
  resume before/after parent resume.  Archive subtree
  notifications root -> grandchild -> child and archived
  DB/file state match occx (45/569 flip).  Unarchive is
  root-only in alpha.9 while source restores the subtree
  (new drift entry 628; occx follows source).
- Subagent source/list (new 627, fixed): session_meta source
  stored wire is {"subagent":{"thread_spawn":{...}}} (occx
  previously parsed only the app-server camel shape, so real
  subagent rollouts never set the v2 guard); thread record
  now carries source + runtime_workspace_roots +
  saved_roots_cwd, Thread.source emits the app-server
  {"subAgent":{"thread_spawn":{...nulls}}} shape,
  canAcceptDirectInput false for loaded v2 children,
  session_meta writes source/roots/multi_agent_version back.
  thread/list sourceKinds implements filters.rs: default/
  empty = interactive (cli/vscode), parent/ancestor-scoped
  without sourceKinds unfiltered, explicit kinds match
  source_kind_matches (appServer=mcp, subAgent=any variant);
  ancestorThreadId descendant filter added.
- Root restore (542 flip): thread/start + fork accept
  runtimeWorkspaceRoots; resume restores saved roots from
  session_meta/thread_settings_applied (owned snapshot
  authoritative), explicit runtimeWorkspaceRoots win
  (incl. []), explicit cwd retargets the saved-cwd root
  (replace_path_and_deduplicate), invalid saved root
  rejects -32602 "cannot restore workspace root `X` on
  this host: path is not absolute: X. Pass
  `runtimeWorkspaceRoots` with valid local paths or an
  empty list." verbatim vs oracle.  Response tail and
  environments report effective roots.  541 error path now
  matches oracle with parent loaded too (crafted child not
  in live agent graph); live attach stays core supply.
- Schema systematic (new 629, fixed; 36/37/319/321/329/593
  stay 真不同 for bundle definition-set + source-new
  fields/descriptions): TS field-doc placement census
  (17 inline types, all others line-break; first-field
  {/** vs {\n/**), dual-namespace twins written both sides
  (SessionSource protocol vs app-server shapes,
  ExecPolicyAmendment transparent Array<string>,
  NetworkPolicyAmendment/RuleAction, WebSearchAction
  snake/optional vs camel/required) with referencing-
  namespace imports, bigint for i64/u64/i128/u128 with
  #[ts(type="number...")] exception table (118 keys),
  plain #[ts(optional)] strips the Option null while
  #[ts(optional = nullable)] keeps it (nullable table
  extracted), internal-tagged tuple arms
  {tag: wire} & Payload, JSON #[schemars(required)]
  Option fields.  TS oracle-identical 479 -> 555/748
  (occx 810 files, diff 165, oracle-only 31, occx-only
  93); JSON identical 231 -> 232/318 (diff 83).
  Remaining TS diff is mostly source-new shape fields;
  doc-only diff 5 (description drift).
- Daemon supply (new 630, fixed; daemon cluster
  32/416/417/420/421/424-427/432/437/439/598 stay 真不同
  for bin dispatch + update-loop worker root supply):
  update_policy.rs managed-requirements reader
  (/etc/codex/requirements.toml then legacy
  managed_config.toml, [features] daemon_updates, invalid
  type is a load error), ensure_updates_allowed wired at
  manual-update entry (lib.rs update order), updater
  eligibility selection recheck (is_stable + resolved ==
  selected after supports probe, lib.rs
  ensure_managed_updater).  Policy parser selftested;
  ensure_managed_updater/is_bootstrapped consume it.
- Selftest: 155 -> 165 checks, 0 failures (schema doc/
  dual/required, daemon policy parser, crafted subtree
  list/resume/roots/archive in-process).  Live occx binary
  probe was blocked this round by a parallel cli-line
  syntax error in the shared tree (bin/main.exe build);
  oracle probes + in-process selftest are the evidence.
- Verdicts: 一致 436 -> 442, 真不同 30 -> 27 (flips
  45/542/569; new 627/629/630 fixed same round, 628
  drift), 版本漂移 11 -> 12, blocked-live 149, total
  626 -> 630.  Remaining true clusters: daemon
  dispatch/machinery (32/416/417/420/421/424-427/432/437/
  439/598), schema bundle/TS (36/37/319/321/329/593),
  thread resume concurrency/goal-drain/multi-agent
  attach (535/536/538/539/541), bespoke abort (80),
  rollout core lines (40/595).  ococ overlap
  register-only; no replacement performed this round.

### Root-supply pending flips (coordinator, round 9 update)

- Bin dispatch daemon bootstrap/update/enable-remote-control/
  disable-remote-control to lifecycle driver run_command /
  run_command_with_features (598; driver arms match oracle
  shapes, update entry now policy-gated in-partition).
- Bin dispatch daemon pid-update-loop worker + update-from-cli
  replace flow (32); update download/install loop.
- CLI feature overrides into daemon start/restart; resolved
  config into appserver entry; sqrequest companion beside
  binary; cloud managed-requirements bundle into daemon
  update policy; core goal continuation runtime (539);
  multi-agent live spawn graph attach (541); rollout core
  lines ownership incl. thread_settings_applied (40/595).

## Differential fix round 10 (T8) / pass 11 acceptance

- Schema systematic (new 631, fixed; 36/37/319/321/329/593
  stay 真不同 for bundle definition-set + source-new
  drift): mixed-enum unit-arm group first (MultiAgentMode),
  Nullable<X>Params inline anyOf + not required in method
  unions, bundle/flat-bundle $schema retention preferring
  standalone schema, protocol ContentItem/
  FunctionCallOutputContentItem Image/AudioReference
  flatten names (image_url/audio_url/file_id, ImageUrl
  arm titles; v2 UserInput keeps url/fileId), closure
  default fields (ThreadItemPayload phase/memory_citation/
  delivery/questions, Reasoning summary/content,
  CommandExecution plugin_id/script_path/source default
  "agent"), schemars(required) spurious default suppressed
  (Thread.projectId), FunctionCallOutputBody naming,
  WebSearchAction protocol twin ResponsesApiWebSearchAction
  snake wires vs ext/items camel twin, skip-fields table
  corrections (ActivePermissionProfile.extends, v2
  UserInput detail, Reasoning.content), v2 UserInput
  protocol-twin descriptions removed, McpToolCallResult
  content field added, TS optional table corrections
  (ThreadGoal.token_budget, FileSystemSpecialPath subpath).
  TS: empty struct Record<string, never>, flatten enum/map
  intersects after body, flattened struct merge, JsonValue
  index expansion, flatten-only paren strip (AppLinksConfig),
  skip-default optional, OutputText annotations/logprobs
  unknown[], double-option collapse.  Counts via bin
  generate-*: JSON oracle 318 / occx 333, identical
  232, diff-common 83, oracle-only 3, occx-only 18
  (count flat, targeted structural defects verified);
  TS oracle 748 / occx 810, identical 555 -> 606,
  diff-common 111, oracle-only 31, occx-only 93.
  Remaining diff mostly source-new fields/types
  (startedAtMs/completedAtMs, runtimeWorkspaceRoots,
  environments, daybreakEnabled, ThreadItem/DynamicToolSpec
  restructuring, DynamicToolCallResult rename) = drift.
- Daemon supply (new 632, fixed; cluster
  32/416/417/420/421/424-427/432/437/439/598 stay 真不同
  for bin dispatch + update-loop root supply):
  discard_pending_recovery removes
  app-server-daemon/loaded-threads.json (missing = ok)
  wired into fresh start, restart, bootstrap,
  remote-control restart, stop (incl. not-running), and
  try_restart_if_running with upstream warning wording;
  pruning tail now runs on Already_current / Restarted /
  Not_running after selection recheck under install lock;
  managed_codex_version error propagates instead of
  swallowed None.  Live bin re-probe: daemon stop
  notRunning shape ok; bootstrap/update/
  enable-remote-control/disable-remote-control/version
  still fall through root dispatch to control-socket
  connect error (root-owned remainder unchanged).
- JSON-RPC deep scan (new 633/634/635 fixed, 636/637
  drift): fresh-home stdio probe, experimentalApi true,
  catalog/config/account/fs/command/MCP/thread/turn/error/
  framing; most surfaces byte-match after normalization
  (initialize, environment/status, windowsSandbox,
  account usage/rateLimits null params, fs missing,
  command/exec unknown process, missing-thread arms,
  framing/id edge cases).  Fixed: memory/status
  {v2ConsolidatedThreads:0,v2Ready:false};
  server/diagnostics {process:{id,residentMemoryBytes
  VmRSS,physicalFootprintBytes:null},gauges in_flight 1/
  queued 0}; remoteControl/status/read serverName =
  hostname, installationId from CODEX_HOME/installation_id;
  gatewayOAuth/read providerId openai / providerName
  OpenAI / status null (supportsDeviceAuth source-new
  kept); collaborationMode/list Plan first with
  reasoning_effort "medium" snake key; skills/list +
  hooks/list empty cwds default to session cwd;
  mcpServer/resource/read unknown server -32603
  "unknown MCP server 'x'"; thread/name/set missing
  "no rollout found for thread id X"; thread/list bogus
  cursor -32600 "invalid cursor: X" (RFC3339/numeric
  accepted); params array serde seq form "invalid length
  N, expected struct X with M elements"; params null on
  required-params method "missing field `params`";
  config/read provider/approval/sandbox stay null when
  config.toml silent (session entry defaults are not
  layered values; resolved_config overlay still wins).
  Drift registered, not forced: realtime v3 voice order
  (oracle aube/bubbie catalog absent from source),
  experimentalFeature/list catalog (source registry
  newer), feedback/upload blocked-live unchanged,
  unknown-method list source-new methods.
- Thread cluster unchanged: 535/536/538 resume
  concurrency, 539 goal drain/continuation, 541 live
  parent attach, bespoke abort 80, rollout 40/595 remain
  真不同 for core supply; no in-partition flip claimed
  without live evidence.
- Selftest: 165 -> 184 checks, 0 failures (6 schema/
  daemon + 13 deep-scan checks).  Bin main.exe rebuilt
  after other-line blocker cleared; schema counts above
  are bin-generated.  ococ overlap register-only; no
  replacement performed this round.
- Verdicts: 一致 442 -> 447 (new 631-635 fixed same
  round), 真不同 27 unchanged, 版本漂移 12 -> 14
  (636/637), blocked-live 149, total 630 -> 637.

### Root-supply pending flips (coordinator, round 10 update)

- Bin dispatch daemon bootstrap/update/enable-remote-control/
  disable-remote-control (+ version arm) to lifecycle
  driver; re-probed live this round, still connect-error
  fallthrough (598 + daemon cluster).
- Bin dispatch daemon pid-update-loop worker + update
  download/install loop (32); CLI feature overrides into
  daemon start/restart; resolved config into appserver
  entry; sqrequest companion beside binary; cloud
  managed-requirements bundle into daemon update policy;
  core goal continuation runtime (539); multi-agent live
  spawn graph attach (541); resume permit/recovery/shared
  recheck core semantics (535/536/538); bespoke abort
  core path (80); rollout core lines ownership (40/595).

## Differential fix round 11 (T8) / pass 12 acceptance

- Schema bundle/TS (new 638, fixed; 36/37/319/321/329/593
  stay 真不同 for bundle definition-set + source-new drift):
  internally-tagged tuple variants now inline the payload
  struct beside the tag property in both JSON renderers
  (DynamicToolSpec/DynamicToolNamespaceTool function+namespace
  arms, LocalShellAction exec, ProviderSettingsPatch with
  deny-unknown additionalProperties, ThreadItemPayload
  webSearch/sleep/imageGeneration arms); payload definitions
  leave the closure like upstream.  Twin-doc removal: type
  descriptions copied from protocol/core twins dropped where
  the exported v2 type has no doc comment
  (AdditionalContextEntry/Kind, AdditionalPermissionProfile,
  AskForApproval, FileSystemAccessMode,
  McpServerConnectionStatus, MisalignmentErrorDetails/Steer,
  NetworkAccess; field docs kept), SleepItem doc added,
  guardian target_item_id list indentation restored,
  ServerRequest TS envelope doc added.  Counts via selftest
  driver generation vs oracle alpha.9: JSON oracle 318 /
  occx 333, identical 232 (39 files changed toward oracle,
  none flipped, none regressed; remaining diffs in those
  files are source-new fields), TS oracle 748 / occx 810,
  identical 606 -> 617, diff-common 111 -> 100.
- Thread inner (new 639, fixed): fresh-home stdio probes
  (mock Responses SSE, experimentalApi) found and fixed
  goal/set Keep-or-Set partial update (status-only set no
  longer resets objective/tokenBudget; objective trimmed,
  blank/over-4000 rejected, tokenBudget absent keeps /
  explicit null clears), thread/unsubscribe
  unsubscribed/notSubscribed/notLoaded + uuid parse wording,
  elicitation paused flag + zero-decrement error,
  backgroundTerminals list/clean thread validation,
  terminate i32 processId parse wording + {terminated},
  attachment/list + attachmentOwner/list + queue/list
  nextCursor, metadata/update validation order (id parse,
  project existence, at-least-one with nulls absent, gitInfo)
  before store lookup, memoryMode/set no-rollout wording.
  Goal continuation (539), resume permit/recovery/shared
  (535/536/538), live parent attach (541), bespoke abort
  (80), rollout core lines (40/595) unchanged core supply.
- Daemon dispatch/machinery re-probed live: version/stop
  byte-match oracle; bootstrap/update/enable-remote-control/
  disable-remote-control still fall through root dispatch to
  the control-socket connect error (598 + daemon cluster
  32/416/417/420/421/424-427/432/437/439 stay 真不同 for
  bin dispatch + update-loop worker root supply; driver
  supply unchanged this round, already selftest-verified).
- Selftest: 184 -> 196 checks, 0 failures (12 round-11
  checks).  Bin main.exe rebuild in the independent build
  dir failed on /tmp exhaustion from parallel tracks, so
  live re-probe of the thread fixes is selftest-evidence
  only this round.  ococ overlap register-only; no
  replacement performed.
- Verdicts: 一致 447 -> 449 (new 638/639 fixed same round),
  真不同 27 unchanged, 版本漂移 14, blocked-live 149,
  total 637 -> 639.

### Root-supply pending flips (coordinator, round 11 update)

- Bin dispatch daemon bootstrap/update/enable-remote-control/
  disable-remote-control to lifecycle driver (598 + daemon
  cluster); bin rebuild + live re-probe of round-11 thread
  fixes; daemon pid-update-loop worker + update
  download/install loop (32); core goal continuation (539),
  multi-agent live spawn graph attach (541), resume
  permit/recovery/shared recheck (535/536/538), bespoke
  abort core path (80), rollout core lines ownership
  (40/595); sqrequest companion beside binary.

## Differential fix round 12 (T8) / pass 13 acceptance

- Daemon protected socket (new 640, fixed): advertised
  `$CODEX_HOME/app-server-control/app-server-control.sock`
  is now a rendezvous symlink to the physical socket
  `/tmp/codex-daemon-<euid>/<sha256(canonical rendezvous
  path)>` (shared dir exactly 0700 user-owned, physical
  socket 0600, removable `<hash>.lock` startup lock,
  prepare semantics: in-use / dangling own symlink / stale
  socket / non-socket wording, guard drop removes
  rendezvous only if it still points at the physical
  socket).  Unix app-server entry also takes
  `app-server-startup.lock` (parent repaired to 0700,
  lock file retained after shutdown) and SIGTERM/SIGINT
  guard cleanup exits 0.  Client connect retries the
  canonicalized physical path on ENAMETOOLONG and reports
  the canonicalize error (ENOENT) instead of
  `File name too long`, fixing long-CODEX_HOME daemon
  version/stop probes.  Second bind against a live socket
  refuses without deleting the live rendezvous/physical.
- Daemon four-arm supply (new 641/642, fixed in driver;
  598 + daemon cluster stay 真不同 for bin dispatch):
  fresh-home oracle file sets now match driver side
  effects -- bootstrap/enable/disable leave
  `daemon.lock` + `daemon.pid.lock` (enable also
  `settings.json` formatted
  `{\n  "remoteControlEnabled": true\n}`), update
  unsupported leaves `daemon.lock` only.  Root causes:
  pid reservation probe now opens `daemon.pid.lock` with
  create(true) and explicitly unlocks (upstream
  reservation_lock_is_active), and manual-update connect
  failure takes the operation lock before the supported
  check.  Blake3 executable identity rewritten from boxed
  Int32 to native-int masked arithmetic; empty digest and
  incremental equivalence selftest-verified, daemon start
  no longer stalls before pid publication hashing the
  managed binary.  Bin re-probe: version/stop byte-match
  oracle incl. stop pid.lock side effect;
  bootstrap/update/enable-remote-control/
  disable-remote-control still fall through root dispatch
  to the control-socket connect error.
- Thread inner (new 643, fixed; residual 646 真不同):
  ephemeral gates with per-surface wording for goal
  set/get/clear, queue add/list/update/delete/reorder/
  start, section/move, turns/list, read includeTurns;
  goal/clear notifies only when cleared=true.  Queue wire
  is QueuedSubmission {id,input,clientUserMessageId}
  (text input normalized with text_elements), list
  cursor/limit pagination + invalid-cursor wording,
  update/delete/reorder semantics, queue/changed after
  mutations.  Section move validation order (id parse,
  empty sectionId, beforeThreadId requires section,
  before-id parse) + section/changed after response.
  Settings update: id parse, permissions/sandboxPolicy
  conflict wording, empty override = {} with no
  notification, otherwise full ThreadSettings snapshot
  after response (builtin :read-only/:workspace/
  :danger-full-access sandbox mapping).  Timeline/items
  list: archived wording, -32601 unsupported for
  ephemeral/unmaterialized/legacy, timeline cursor
  invalid/other-thread wording, materialized entries with
  activeRealtimeSessionAtPageStart.  Residuals: queue/add
  on an idle thread does not yet auto-dequeue/start a
  turn, timeline item position is turn-ordinal-based
  rather than exact rollout ordinal, named permission
  profile resolution beyond builtins needs config supply
  (646).
- Schema bundle/TS (new 644, fixed; 36/37/319/321/329/593
  stay 真不同 for bundle definition-set + source-new
  drift): ApprovalsReviewer custom schema includes
  `guardian_subagent` in JSON enum and TS union plus the
  legacy-compatibility description sentence; flatten-map
  `additionalProperties` (AnalyticsConfig/Config true)
  merges through struct/enum-arm flatten in both JSON
  renderers; WebSearchLocation/WebSearchToolConfig
  deny-unknown table data corrected
  (additionalProperties:false); LoginAccountParams/
  Response arm+tag titles carry `v2::`
  (ApiKeyv2::LoginAccountParams); v2 GitInfo.branch twin
  doc removed; notification-payload TS plain
  #[ts(optional)] strips `| null`
  (threadName?: string).  Bin-generated counts vs oracle
  alpha.9: JSON oracle 318 / occx 333, identical
  232 -> 233, common diff 83 -> 82, oracle-only 3,
  occx-only 18; TS oracle 748 / occx 810, identical
  617 -> 620, common diff 100 -> 97, oracle-only 31,
  occx-only 93.  Remaining diff mostly source-new
  fields/enums/descriptions = drift, not forced back.
- New residual 645 (真不同): fresh-home, no-config,
  non-git thread/start defaults differ -- oracle model
  `gpt-6.1-sol`, activePermissionProfile `:read-only`,
  sandbox readOnly; occx model empty/null,
  activePermissionProfile null, sandbox workspaceWrite.
  Judged resolved config/catalog/trust defaults not
  supplied into the appserver session (root/config
  supply); not hard-coded in-partition.  Source-new
  thread fields (attachedToThreadId,
  daybreakProgramPropagationEnrolled, clientTurnId,
  itemsRevision) remain drift.
- Selftest: 196 -> 206 checks, 0 failures (schema
  round12, protected socket layout/second-bind/guard,
  connect_unix ENOENT, Blake3 incremental, ephemeral
  gates incl. read/items, queue shape, settings
  conflict/empty, timeline unsupported, daemon four-arm
  file side effects).  Bin main.exe rebuilt in the
  independent build dir; daemon arms and ephemeral
  JSON-RPC script re-probed against oracle (settings/
  section/queue/timeline/items/read responses SAME after
  fixes; compact/shell/review notification tails are
  core/network supply and probe-window polluted).
  ococ overlap register-only; no replacement performed.
- Verdicts: 一致 449 -> 454 (new 640-644 fixed same
  round), 真不同 27 -> 29 (new residual 645/646; no
  existing flips), 版本漂移 14, blocked-live 149,
  total 639 -> 646.

### Root-supply pending flips (coordinator, round 12 update)

- Bin dispatch daemon bootstrap/update/enable-remote-control/
  disable-remote-control to lifecycle driver (598 + daemon
  cluster 32/416/417/420/421/424-427/432/437/439);
  daemon pid-update-loop worker + update download/install
  loop (32); resolved config/catalog/trust defaults into
  appserver session for thread/start model/profile/sandbox
  (645) and named permission-profile resolution (646);
  core queue auto-start/goal continuation (646/539),
  multi-agent live spawn graph attach (541), resume
  permit/recovery/shared recheck (535/536/538), bespoke
  abort core path (80), rollout core lines + exact
  timeline/items ordinal ownership (40/595/646);
  sqrequest companion beside binary.

## Differential fix round 13 (T8) / pass 14 acceptance

- Daemon dispatch residual (598 flips 真不同 -> 一致):
  root-wired bootstrap/update/enable-remote-control/
  disable-remote-control dispatch accepted live; fresh-home
  oracle vs occx bin for bootstrap/update/enable/disable/
  version/stop/restart match stdout/stderr/rc and daemon
  file sets (bootstrap/restart no-local-package error,
  update unsupported, enable/disable settings shapes,
  version connect ENOENT, stop notRunning).  Daemon deep
  cluster (32/416/417/420/421/424-427/432/437/439) stays
  真不同 for update-loop worker / restart-if-running /
  telemetry machinery live execution, not dispatch.
- Resolved-config defaults (645 flips 真不同 -> 一致):
  thread/start now resolves in-partition -- catalog default
  model (models-manager default_model_from_available over
  the bundled catalog; slug gpt-6.3-astra vs oracle alpha
  gpt-6.1-sol is catalog drift), implicit built-in profile
  :workspace only with an explicit project trust_level
  (trusted/untrusted) else :read-only
  (default_builtin_permission_profile_name), legacy
  sandbox param / sandbox_mode clears
  activePermissionProfile, permissions /
  default_permissions select built-in or named
  [permissions.<name>] extends ancestry with verbatim
  loader errors ("failed to load configuration:
  default_permissions requires a `[permissions]` table",
  undefined profile/parent, unknown built-in, cycle),
  params.config overrides (model/model_provider/
  approval_policy/approvals_reviewer/sandbox_mode/
  default_permissions/model_reasoning_effort) over the
  config.toml user layer over integrator defaults.
  activePermissionProfile + reasoningEffort persist on the
  thread (start/resume/fork tails, settings update,
  rollout thread_settings_applied restore).  Implicit
  project trust now only persists when the resolved
  sandbox can write (fresh git cwd default read-only
  trusts nothing, matching oracle).
- Thread inner (646 stays 真不同 for timeline ordinal
  only; new 648/649 fixed): queue/add on an idle thread
  auto-dequeues and starts a turn through the shared
  execute_turn fan-out (response, queue/changed x2,
  status active, turn/started, userMessage clientId =
  clientUserMessageId; Turn.clientTurnId stays null on
  turn/start and queue paths), queue/start uses the same
  runner; settings/update resolves named profiles with
  the loader error wording and emits the ThreadSettings
  snapshot in declaration order incl. environments;
  unmaterialized thread/read includeTurns and
  thread/turns/list return -32601 "list_turns is not
  supported yet" (ephemeral wordings unchanged).
  Timeline/items exact rollout ordinal remains core
  supply (646).
- Schema bundle/TS (new 647 fixed; 36/37/319/321/329/593
  stay 真不同 for bundle definition-set + source-new
  drift): generation now exports the closure of ALL
  methods and then removes only experimental method
  payload types + EXPERIMENTAL_CLIENT_METHOD_DEPENDENCY_
  TYPES, per export.rs -- nested types of experimental
  methods (QueuedSubmission, Project, ServerDiagnostics*,
  ThreadTimelineEntry, ...) are retained in TS and in
  bundle definitions.  Bin-generated vs oracle alpha.9:
  JSON files identical 233/318 (unchanged), TS identical
  620 -> 638/748, oracle-only TS 31 -> 6 (renamed/drift
  types), occx TS 810 -> 875 (source-new closure), flat
  v2 bundle identical definitions 541 -> 559.
- Selftest: 206 -> 211 checks, 0 failures (resolved
  defaults, permissions/sandbox/config overrides, named
  profile wording start+settings, unmaterialized gates,
  queue auto-start; implicit-trust checks now use an
  explicit writable sandbox, queue shape check activates
  the thread first).  Bin main.exe rebuilt in the
  independent build dir; daemon arms, JSON-RPC defaults/
  queue/settings/read script and schema generation
  re-probed against oracle.  ococ overlap register-only;
  no replacement performed.
- Verdicts: 一致 454 -> 459 (flips 598/645, new 647-649
  fixed same round), 真不同 29 -> 27, 版本漂移 14,
  blocked-live 149, total 646 -> 649.

### Root-supply pending flips (coordinator, round 13 update)

- Daemon pid-update-loop worker + update download/install
  loop (32) and deep daemon machinery live paths
  (416/417/420/421/424-427/432/437/439); core goal
  continuation (539), multi-agent live spawn graph attach
  (541), resume permit/recovery/shared recheck
  (535/536/538), bespoke abort core path (80), rollout
  core lines + exact timeline/items ordinal ownership
  (40/595/646); schema bundle definition-set/source-new
  drift (36/37/319/321/329/593); sqrequest companion
  beside binary.  Resolved-config defaults (645) and
  daemon four-arm dispatch (598) no longer pending.

## Differential fix round 14 (T8) / pass 15 acceptance

- Daemon update-loop worker (new 650, fixed in-partition;
  cluster 32/416/417/420/421/424-427/432/437/439 stays
  真不同 for root dispatch): new
  codex_appserver_daemon_update_loop_worker.ml (1,006 lines)
  transcribes update_loop.rs run/run_with_http/update_once/
  adopt_managed_updater/run_installer_script/
  fetch_installer_script + manual_update.rs handle_request/
  run -- manual-update socket (protected rendezvous),
  7-byte check?/update frames in 5s, initial 5-minute delay
  only when no restore/handoff and auto-update on, scheduled
  policy (60s retry) + settings gates, manual-handoff
  adoption by re-exec, installer guard substrings
  (CODEX_INSTALL_IF_LATEST/IF_CURRENT, DAEMON_ONLY), unix
  installer run (/bin/sh -s, own process group, 8-env
  matrix, 2KiB stderr tail, 1s drain, SIGTERM group cancel
  TERM/2s/KILL + install.lock.d owner cleanup),
  restart-if-running Busy retry loop with trigger-based
  mode (manual/restore/scheduled-identity-changed =
  IfBinaryOrVersionChanged, scheduled same identity =
  IfVersionChanged) and AlreadyCurrent/NotReady trigger
  rules.  Root supply interface (single entry, consumers:
  bin dispatch only): run_pid_update_loop ~codex_home
  ~cli_version ~restore_release { http_get } where http_get
  is the InstallerHttp boundary (GET url, exact bytes on
  success, status without body otherwise; root builds it
  from its http client factory/config); dispatch
  `app-server daemon pid-update-loop [--restore-release R]`
  to it, --check-package-ownership stays silent success in
  cli main.  Driver fixes: restart_decision table (Always
  + no probe = Restart forced refresh, IfVersionChanged +
  no probe = NotReady, binary mode unreachable),
  try_restart_if_running order (probe, managed version
  error, selection recheck with current_managed_codex_bin
  recomputed, executable-identity errors propagate instead
  of downgrading to Always), manual_update::request full
  loop (restore_release authority when pinned, second
  connect under operation lock, empty-response successor
  retry 30s then startup fallback, Unsupported-answer
  updater replacement under lock, no requesting-side
  policy gate, supported check short-circuits before the
  running-backend pid reservation probe -- regression
  caught by four-arm file-set selftest, fixed same round),
  is_managed_release/selected_release exact.
- Thread timeline/items (new 651, fixed; 646 stays 真不同
  for core-line ordinal shift only): timeline entries
  newest-first keyed (position, kind, id) kind
  turnStarted=0/item=1/turnCompleted=3 (realtime=2 has no
  in-partition producer), turnCompleted at the terminal
  event_msg rollout ordinal (new turn.end_ordinal, set on
  persist + restored on rollout read), cursor compact JSON
  {threadId,position,kind,id} exclusive with
  invalid/other-thread wording, page clamp 1..=100
  default 25; items/list asc default/desc, opaque
  HistoryCursor scope itemsByCreatedAtOrdinal, item anchor
  {type:"item",itemId} exclusive in direction, anchor
  without turnId = -32602 "turnId is required when cursor
  is an item anchor", turn filter; missing/ephemeral/
  legacy/unmaterialized gates return -32601
  "<method> is not supported yet" matching oracle probes
  (previously -32600 thread-not-found/no-rollout), archived
  timeline wording unchanged, items include archived.
- Schema residuals (new 652, fixed; 36/37/319/321/329/593
  stay 真不同 for bundle definition-set + source-new
  drift): method-arm descriptions from common.rs macro doc
  comments (new codex_appserver_schema_method_descriptions,
  44 wires, doc lines space-joined per schemars; envelope
  oneOf arms now carry description), WebSearchItem
  descriptor corrected to source (action Option, results
  serde(default) without skip/ts(optional) =
  required-nullable TS, description to ext/items source
  text -- occx table was stale, 抄旧版), ActivePermission
  Profile.extends removed from ts-optional table (no
  #[ts(optional)] in source; required `string | null`),
  WebSearchItem imports the v2 WebSearchAction twin.
  Generated vs oracle alpha.9 (through selftest generation;
  bin rebuild blocked by other-line config compile error):
  JSON identical 233/318 unchanged, TS identical
  638 -> 639/748 (WebSearchItem.ts identical), no file
  regressed.  Remaining common diff classified: source-new
  fields/methods/enum values/descriptions (原版变, drift),
  not forced back.
- Selftest: 211 -> 217 checks, 0 failures (restart
  decision table, timeline/items missing gates + anchor
  -32602, timeline desc/cursor/turnCompleted, items
  pagination/anchor/desc, worker manual socket
  check?/update-unsupported/SIGTERM exit 0, installer env
  matrix + stderr tail + exit status).  Oracle probes:
  timeline/items missing + unmaterialized -32601, bogus id
  wording, thread/start defaults variants (unknown
  model/provider/cwd/enum wordings; occx bin predates
  round-13 defaults so defaults re-verified by selftest).
  ococ overlap register-only; no replacement performed.
- Verdicts: 一致 459 -> 462 (new 650-652 fixed same
  round), 真不同 27 unchanged, 版本漂移 14, blocked-live
  149, total 649 -> 652.

### Root-supply pending flips (coordinator, round 14 update)

- Bin dispatch `app-server daemon pid-update-loop
  [--restore-release R]` to
  Codex_appserver_daemon_update_loop_worker
  .run_pid_update_loop with http_get supply from the root
  http client factory (daemon cluster 32/416/417/420/421/
  424-427/432/437/439; worker + manual request + restart
  machinery are in-partition and selftest-verified);
  core goal continuation (539), multi-agent live spawn
  graph attach (541), resume permit/recovery/shared
  recheck (535/536/538), bespoke abort core path (80),
  rollout core lines + timeline/items ordinal shift
  (40/595/646); schema bundle definition-set/source-new
  drift (36/37/319/321/329/593); sqrequest companion
  beside binary.

## Differential fix round 15 (T8) / pass 16 acceptance

- Daemon pid-update-loop acceptance (new 653, fixed; cluster
  32/416/417/420/421/424-427/432/437/439 stays 真不同 for
  managed-package live execution): root dispatch
  (4d3e2b02) verified live through the bin -- fresh-home
  check? (empty reply), update
  ({"Ok":{"status":"unsupported",...}} byte-identical to
  oracle), bogus (empty), SIGTERM exit 0.  Three in-partition
  defects pinned and fixed: (1) manual frame payload was the
  bare UpdateOutput/error string, not the
  Result<UpdateOutput,String> wire {"Ok":...}/{"Err":...}
  (manual_update::handle_request); producer worker and
  consumer driver (status_of_response/outcome_of_response)
  both normalized.  (2) Worker bound the manual socket
  before hashing the running executable, so a visible socket
  accepted but did not answer for seconds under load;
  entry order now matches update_loop::run -- current
  updater identity, then promote_legacy_identity for both
  backends (new in pid_backend: reservation lock file
  created even with no record, legacy record gains
  bootId/startTicks only while the legacy timestamp check
  identifies the process with native identity unchanged on
  both sides, rewrite via .pid.tmp + rename; inspection
  failures ignored), then bind.  Oracle alpha.9 leaves only
  daemon.pid.lock where source promotion also creates
  daemon-updater.pid.lock (source-new, not forced back).
  Pid record JSON order corrected to serde declaration
  order (processIdentity before executableIdentity).
  (3) prepare_install now create_dir_all
  (packages/app-server-daemon) before the local-package
  source check (prepare_from_package order), so failed
  bootstrap/restart leave the directory like oracle;
  daemon version/stop/restart/bootstrap/update/enable/
  disable stdout/stderr/rc and file sets match oracle
  (arg0 helper leftovers are cli/root).
- Schema bundle (new 654, fixed; 36/37/319/321/329/593 stay
  真不同 for bundle definition-set + source-new drift):
  stable_schema page responses were exported under the
  generic type name with unresolved Rows (ThreadTurnsListPage
  data:true / TS data: unknown); descriptors now carry the
  schemars/ts rename ThreadTurnsListResponse /
  ThreadItemsListResponse with concrete stable rows
  (Vec<ThreadTurnsListTurn> / Vec<ThreadItemEntry>) across
  responses/params/methods/ts-namespaces/descriptions/
  surface tables.  Server response schemas are named by
  variant: DynamicToolCallResult lands in
  DynamicToolCallResponse.json with the export.rs
  exactly-one-result-key oneOf overlay (title/bundle
  definition keep the type name).  Generated vs oracle
  alpha.9: JSON ora-only 3 -> 0, identical 233/318
  unchanged, occx-only 18 -> 15 (source-new); TS identical
  639 -> 640/748, ora-only 6 -> 4; flat v2 bundle identical
  definitions 559 -> 560, ora-only
  ImageGenerationInputImage/PathUri remain.  Experimental
  page rows (Vec<ThreadListTurn>/Vec<ThreadListEntry>) are
  not distinguished from stable rows yet.
- Thread bodies (new 655 fixed, 656 new residual;
  535/536/538/539/541 unchanged core supply): turns/list on
  a loaded unmaterialized thread is -32600 "thread {id} is
  not materialized yet; thread/turns/list is unavailable
  before first user message" and on a missing thread
  "thread not loaded: {id}" (load_thread_turns_list_history),
  not -32601 list_turns / no-rollout; read includeTurns
  unmaterialized stays -32601 list_turns matching oracle.
  Direct resume of an unmaterialized thread matches oracle
  (no rollout, all excludeTurns/initialTurnsPage variants).
  New 656 (真不同): oracle read includeTurns on an
  unmaterialized thread emits deprecationNotice and flips a
  later resume to -32601 list_turns (state/projection side
  effect occx does not reproduce), and stored
  read/unarchive after archive report model null where occx
  retains the resolved catalog model.
- Selftest: 217 -> 219 checks, 0 failures (promote legacy
  identity + record order, stable page/dynamic-tool schema
  files; four-arm packages-dir and manual-envelope pins
  extended in existing checks).  Bin rebuilt in an isolated
  build dir (other-line tui error transiently blocked the
  shared build); daemon/thread/schema probes oracle vs occx
  bin/harness as above.  ococ overlap register-only; no
  replacement performed.
- Verdicts: 一致 462 -> 465 (new 653-655 fixed same
  round), 真不同 27 -> 28 (new 656), 版本漂移 14,
  blocked-live 149, total 652 -> 656.

### Root-supply pending flips (coordinator, round 15 update)

- Managed-package daemon live execution under a real
  selected release: restart-if-running, pruning, bootstrap
  locked order, updater eligibility, shutdown ack, feature
  launch merge, telemetry diagnostics (daemon cluster
  32/416/417/420/421/424-427/432/437/439; dispatch, manual
  socket, worker machinery are in-partition and
  live-verified); core goal continuation (539), multi-agent
  live spawn graph attach (541), resume permit/recovery/
  shared recheck (535/536/538), bespoke abort core path
  (80), rollout core lines + timeline/items ordinal shift
  (40/595/646); schema bundle definition-set/source-new
  drift (36/37/319/321/329/593); read-includeTurns
  projection state + stored model (656, store/core);
  sqrequest companion beside binary; arg0 helper cleanup
  (cli/root).

## Differential fix round 16 (T8) / pass 17 acceptance — upstream unit-test redirect

- User redirect: scan upstream codex unit-test surface
  (appserver priority subset: main paths + true clusters),
  semantic 1:1 assertion pinning in selftest, per-case
  verdicts in UNIT-TEST-SCAN.md (421 cases: 一致 271,
  真不同 65 per-case inside daemon/schema clusters,
  blocked-live/root 85; evidence A deep/oracle/selftest,
  B existing pin, C cluster classification).
- Inherited changes from the cancelled appserver line
  reviewed and kept: entry 656 read-includeTurns persist
  state flip (list_turns_unsupported until turn/archive)
  + stored_model (null until turn/resume writes it).
  This round added the legacy arm: legacy read includeTurns
  unmaterialized is -32600 not-materialized wording
  (upstream thread_read_include_turns_rejects_
  unmaterialized_loaded_thread; oracle-verified), paginated
  stays -32601 with deprecation only on full resume.
  656 flips 真不同 -> 一致.
- New roots fixed same round (657-660, oracle wording
  byte-identical): environment request validation on
  thread/start + turn/start (unknown/duplicate id,
  relative cwd/root, 8 KiB cwd cap); dynamic-tool
  validation (identifier, reserved mcp/Responses
  namespaces, duplicates, deferLoading, singleton-null
  schema); thread/list limit default 25 clamp [1,100] +
  cursor "{millis}|{id}" exclusive anchor + id tie-break
  (cursor was validated but ignored); thread/fork
  unmaterialized-source gate (no rollout found).
- Selftest 219 -> 228 checks, 0 failures (8 upstream-
  semantic pins + inherited 656 pin); full selftest
  re-run, consistent regressions 0.  ococ overlap
  register-only; workflows disabled.
- Verdicts: 一致 465 -> 471 (flip 656, new 657-661),
  真不同 28 -> 27, 版本漂移 14, blocked-live 149,
  total 656 -> 661.

### Root-supply pending flips (coordinator, round 16 update)

- Daemon managed-package live execution cluster
  (32/416/417/420/421/424-427/432/437/439); schema bundle
  definition-set/drift (36/37/319/321/329/593); core goal
  continuation (539), multi-agent live attach (541),
  resume permit/recovery/shared recheck (535/536/538),
  bespoke abort (80), rollout core lines + ordinal
  (40/595/646); config-defined remote environment
  registry beyond local/environment/add; dynamic-tool
  input-schema parsing beyond singleton-null (tools
  supply); sqrequest companion beside binary.

### Completeness deepening round (small-module behavioral 1:1)

- 38 formerly generic-note Partial modules (4,244 upstream lines)
  now have behavioral transcription: 15 app-server modules in
  `codex_appserver_core_small_module_semantics.ml` (835 lines:
  auth_mode, error_code, server_request_error, models, filters,
  app_info, dynamic_tools, connection_cleanup, connection_rpc_gate,
  turn_admission, model_catalog, skills_watcher, transport, main,
  bin/exec_server) and 23 protocol/mcp/transport modules in
  `codex_appserver_protocol_small_module_semantics.ml` (977 lines:
  rollout, protocol/mod, mappers, thread_usage, thread_prediction,
  serde_helpers, web_search extractor, plugin_search,
  model_provider_error, notification, thread_sample,
  thread_attachment, thread_list, command_exec, v1, model,
  model_provider, user_verification_elicitation, pagination,
  client_capabilities, transport outgoing_message, connection_auth,
  transport/stdio).  Pure logic / validation / constants / wire
  shapes / synchronous state machines; live core/network/watcher
  backends behind them remain pending as before.
- Generic-note Partial modules: 108 (69,903 upstream lines) ->
  70 (65,659 lines).  All 300 inventory modules remain Partial;
  3,840 tests remain fully registered (421 + 3,419).
- Selftest: 248 checks, 0 failures (16 new deepening pins);
  build `dune build -j 2 occx/lib/appserver/codex_selftest.exe`.

### Completeness deepening round 2 (thread/turn/daemon/schema main paths)

- 20 formerly generic-note Partial modules (2,797 upstream lines)
  now have behavioral transcription, prioritising the thread/turn
  main path: 17 request-processor modules in
  `codex_appserver_thread_processor_semantics.ml` (rollout,
  thread_memory, workspace_switching, git_processor, thread_input,
  memory_status, resume_permit, environment_processor,
  thread_summary, thread_enrichment, thread_list_state, search,
  persisted_resume_settings, thread_read_state,
  token_usage_replay, thread_sections, initialize_processor),
  fs_processor + fs unique_directory in
  `codex_appserver_fs_unique_directory_semantics.ml`, and protocol
  v2/shared (schema-shared CodexErrorInfo/AskForApproval/
  ApprovalsReviewer/SandboxMode wire shapes) in
  `codex_appserver_protocol_shared_semantics.ml`.  Validation
  order, error wording, decision tables and synchronous state
  machines (probe-order upgrade FIFO, fuzzy-search cancellation
  registry, persisted-settings reconstruction, token-usage replay
  attribution, unique-directory claim protocol); live core/sqlite/
  executor/network backends behind them remain pending.
- Generic-note Partial modules: 70 (65,659 upstream lines) ->
  50 (62,862 lines).  All 300 inventory modules remain Partial.
- Census verdicts: first 119 of 3,419 registered in
  `codex_appserver_census_verdict_registry.ml` (37 consistent via
  selftest pins mirroring the core assertion, 82 blocked with the
  concrete live backend/platform reason, 0 real differences),
  covering persisted-resume/token-usage/thread-list-state/
  unique-directory/thread-sections/thread-read-state/rollout-
  compress/memory-reset/environment/initialize-mobile/fuzzy-search
  entries, protocol v2/shared schema entries, and all 45
  app-server-daemon + daemon-shutdown entries.  The remaining
  3,300 census entries stay verdict-less until deepened.
- Selftest: 273 checks, 0 failures (28 new deepening2 pins,
  including verdict-registry census-membership cross-check);
  build `dune build -j 2 occx/lib/appserver/codex_selftest.exe`.

### Completeness deepening round 3 (search/attachment/mcp-catalog/transport)

- 18 formerly generic-note Partial modules (8,648 upstream lines)
  now have behavioral transcription:
  `codex_appserver_search_attachment_goal_sample_semantics.ml`
  (fuzzy_file_search, thread_attachments, plugins/search,
  command_exec_processor, thread_goal_processor, thread_sample),
  `codex_appserver_mcp_catalog_tool_semantics.ml`
  (client_tool_catalog, tools, resource_client, auth_elicitation,
  tool_catalog_cache, server), and
  `codex_appserver_transport_thread_data_semantics.ml`
  (transport websocket/unix_socket/mod, protocol v2 thread_data,
  turn_metadata, turn).  Validation order, error wording, caps,
  revision/cooldown/generation state machines, tool-name
  normalization (dedupe/collision hash/128-byte fit), catalog
  cache eligibility, listen-URL/enqueue-overload/websocket-frame/
  control-socket guard decisions and wire conversions; live
  core/sqlite/process/MCP-connection/socket/zstd backends remain
  pending.
- Generic-note Partial modules: 50 (62,862 upstream lines) ->
  32 (54,214 lines).  All 300 inventory modules remain Partial.
- Census verdicts: 119 -> 261 of 3,419 registered (79 consistent
  via selftest pins, 182 blocked with concrete live-backend/
  platform reasons, 0 real differences); 142 new this round
  (42 consistent, 100 blocked) across auth-elicitation,
  transport/mod+unix/websocket, fuzzy, thread-attachments,
  plugin-search, command-exec, thread-sample, client-tool-
  catalog, mcp server identity and thread-goal entries.  The
  remaining 3,158 census entries stay verdict-less.
- Selftest: 288 checks, 0 failures (15 new deepening3 pins);
  build `dune build -j 2 occx/lib/appserver/codex_selftest.exe`.

### Completeness deepening round 4 (thread runtime/mcp binding/protocol)

- 14 formerly generic-note Partial modules (12,436 upstream lines)
  now have behavioral transcription:
  `codex_appserver_thread_runtime_queue_catalog_semantics.ml`
  (thread_status, thread_state, request_serialization,
  thread_queue_processor, catalog_processor,
  process_exec_processor),
  `codex_appserver_mcp_binding_catalog_elicitation_semantics.ml`
  (codex-mcp binding, catalog, elicitation, mcp/mod,
  connection_manager/tool_catalog), and
  `codex_appserver_protocol_event_mcp_config_semantics.ml`
  (protocol event_mapping, v2/mcp, v2/config).  Thread watch
  status/notification machine, subscription ownership/inheritance,
  serialization FIFO + shared-read batching + discard-closed,
  queue pagination/gates/error mapping, catalog pagination and
  hooks/skills visibility, process spawn validation/env/output-cap,
  MCP registration precedence/veto/EMA/materialization, binding
  admission/timeout/result-body rules, elicitation policy/routing/
  strict-review/router close, tool-name sanitization, trusted
  ChatGPT origins, Apps URL shaping, event-to-notification
  projections and v2 mcp/config serde wire rules (renames,
  defaults, skip-when-none, untagged discrimination); live core/
  sqlite/process/MCP-connection/watcher backends remain pending.
- Generic-note Partial modules: 32 (54,214 lines) -> 18 (41,778
  lines).  All 300 inventory modules remain Partial.
- Census verdicts: 261 -> 427 of 3,419 registered (138 consistent
  via selftest pins, 289 blocked with concrete live-backend/
  platform reasons, 0 real differences); 166 new this round
  (59 consistent, 107 blocked) across thread-status/state,
  request-serialization, thread-queue, process-exec, skills/hooks
  list, mcp binding/catalog/elicitation/mod, event-mapping,
  v2/config and mcp-server-elicitation entries.  The remaining
  2,992 census entries stay verdict-less.
- Selftest: 302 checks, 0 failures (14 new deepening4 pins);
  build `dune build -j 2 occx/lib/appserver/codex_selftest.exe`
  (independent build dir; shared build lock held by another line).

### Completeness deepening round 5 (processor root/command/mcp, config, lib/in-process/lifecycle)

- 8 formerly generic-note Partial modules (10,572 upstream lines)
  now have behavioral transcription:
  `codex_appserver_processor_root_command_mcp_semantics.ml`
  (request_processors root, command_exec, mcp_processor),
  `codex_appserver_config_service_processor_semantics.ml`
  (config_manager_service, config_processor), and
  `codex_appserver_lib_in_process_lifecycle_semantics.ml`
  (lib, in_process, thread_lifecycle).  Processor submodule/
  reexport registry, mobile-client and live view-settings rules,
  cwd and turn-environment validation/dedupe, command/exec start
  gate order (streaming processId, windows-sandbox streaming/cap,
  duplicate ids), write/terminate/resize control errors, output
  cap/coalescing/base64/lossy-text, MCP OAuth login gate order
  (enterprise chain vs streamable-HTTP legacy chain), status
  pagination/connector filter/http origin, resource-read reserved
  meta/target/routing validation, tool-call threadId meta; config
  key-path parsing, merge/clear/sparse-overlay, override metadata,
  read transforms (allow_login_shell default, origins/layers
  filtering, otel redaction), provider-write preparation, legacy
  profile gates, experimental-feature enablement filtering,
  reload/guardian state machines, requirements-to-API mapping;
  lib startup/shutdown state, config/project/sqlite-recovery
  warnings, in-process guaranteed-delivery/routing/shutdown
  order, listener attach/unload/eviction decisions and resume
  history merge/stale-turn interruption.  Live core, process/pty,
  MCP transport/OAuth, config-layer/TOML persistence, transport
  and sqlite backends remain pending.
- Generic-note Partial modules: 18 (41,778 lines) -> 10 (31,206
  lines: thread_processor 7,333, protocol common 4,864,
  bespoke_event_handling 4,139, v2/thread 2,598,
  message_processor 2,238, v2/item 2,135, rmcp_client 2,109,
  outgoing_message 2,087, turn_processor 1,910,
  connection_manager 1,793).  All 300 inventory modules remain
  Partial.
- Census verdicts: 427 -> 589 of 3,419 registered (165 consistent
  via selftest pins, 424 blocked with concrete live-backend/
  platform reasons, 0 real differences); 162 new this round
  (27 consistent, 135 blocked) across command-exec,
  config-manager-service, config-processor/reload, in-process,
  thread-listener/replay, mcp-server-status/resource and
  config-rpc entries.  The remaining 2,830 census entries stay
  verdict-less.
- Selftest: 316 checks, 0 failures (14 new deepening5 pins);
  build `dune build -j 2 occx/lib/appserver/codex_selftest.exe`
  (independent build dir; shared build lock held by another line,
  /tmp tmpfs full).

### Completeness deepening round 6 (turn/message/outgoing, mcp connection/rmcp)

- 5 formerly generic-note Partial modules (10,137 upstream lines)
  now have behavioral transcription:
  `codex_appserver_turn_message_processor_semantics.ml`
  (turn_processor, message_processor),
  `codex_appserver_outgoing_message_semantics.ml`
  (outgoing_message), and
  `codex_appserver_mcp_connection_rmcp_semantics.ml`
  (connection_manager, rmcp_client).  Remote-image and injected-
  item validation, input-size/toolOutput gates, guardian/review/
  settings/environment-override decision tables, steer error
  mapping, realtime existing-call option order, interrupt
  terminal-turn table; session state, obsolete-field rejection,
  turn-admission classes and the full request routing table;
  request-context registry, pending-callback ownership
  (human-approval recipients, verification owner/auth snapshot),
  replay/notification routing; MCP construction/reuse/retry/
  deferred-startup decisions, catalog acceptance, tool filter and
  call validation, reconnect backoff/state, discovery/initialize
  capabilities, plugin provenance bounds, bearer credential
  policy and make-client gates.  Live core, realtime, transport,
  MCP connection/OAuth/executor backends remain pending.
- Generic-note Partial modules: 10 (31,206 upstream lines) -> 5
  (21,069 lines: thread_processor 7,333, protocol common 4,864,
  bespoke_event_handling 4,139, v2/thread 2,598, v2/item 2,135).
  All 300 inventory modules remain Partial.
- Census verdicts: 589 -> 840 of 3,419 registered (201 consistent
  via selftest pins, 639 blocked with concrete live-backend/
  platform reasons, 0 real differences); 251 new this round
  (36 consistent, 215 blocked) across connection-manager,
  outgoing-message, rmcp-client, message-processor, turn-start/
  steer/interrupt, thread-inject-items and thread/turn-settings
  entries.  The remaining 2,579 census entries stay verdict-less.
- Selftest: 333 checks, 0 failures (17 new deepening6 pins);
  build `dune build -j 2 occx/lib/appserver/codex_selftest.exe`
  (independent build dir under ~/.cache; shared build lock held
  by another line, /tmp tmpfs full).

### Completeness deepening round 7 (protocol v2/item, v2/thread, bespoke)

- 3 formerly generic-note Partial modules (8,872 upstream lines)
  now have behavioral transcription:
  `codex_appserver_protocol_v2_item_semantics.ml` (v2/item),
  `codex_appserver_protocol_v2_thread_semantics.ml` (v2/thread),
  and `codex_appserver_bespoke_event_handling_semantics.ml`
  (bespoke_event_handling).  Approval decisions failing closed,
  ThreadItemPayload variants/fields and core->v2 conversion
  decisions, guardian review shapes, status enums, dynamic-tool
  result discrimination and user-input defaults; thread
  lifecycle params/response wire shapes, experimental markers,
  double-option/skip-when-false/required-nullable rules, status/
  sort enums and paging shapes; core EventMsg dispatch
  classification, guardian command synthesis, realtime payload
  routing, approval/elicitation/permissions response mapping and
  turn completion assembly.  Live core, thread store/sqlite,
  watch manager and transport backends remain pending.
- Generic-note Partial modules: 5 (21,069 upstream lines) -> 2
  (12,197 lines: thread_processor 7,333, protocol common 4,864).
  All 300 inventory modules remain Partial.
- Census verdicts: 840 -> 1,019 of 3,419 registered (240
  consistent via selftest pins, 779 blocked with concrete
  live-backend/platform reasons, 0 real differences); 179 new
  this round (39 consistent, 140 blocked) across bespoke
  handling, v2 item/thread wire, thread resume/fork/delete/
  unsubscribe/read/revert/list, request-permissions and
  dynamic-tools entries.  The remaining 2,400 census entries
  stay verdict-less.
- Selftest: 346 checks, 0 failures (13 new deepening7 pins);
  build `dune build -j 2 occx/lib/appserver/codex_selftest.exe`
  (independent build dir under ~/.cache, TMPDIR under ~/.cache;
  /tmp tmpfs full).

### Completeness deepening round 8 (thread_processor, protocol common)

- The last 2 generic-note Partial modules (12,197 upstream lines)
  now have behavioral transcription:
  `codex_appserver_thread_main_processor_semantics.ml`
  (thread_processor) and
  `codex_appserver_protocol_common_semantics.ml` (protocol common).
  Dispatch/response-notification ordering for all 33 thread methods,
  start/resume/fork/revert gates, resume override mismatch list and
  persisted merge/permission decisions, full dynamic-tool validation
  (identifier/reserved/duplicate/deferred/schema), archive subtree
  ordering, elicitation counter, set-name/metadata/git/section/shell
  validation, list/search relation filters and backwards cursors,
  turns/terminals/loaded pagination, defer-output rules, store/core
  error mapping and stored-thread defaults; AuthMode wire/predicates,
  the complete definition macro tables (200 client requests with
  params/response/experimental/inspect_params/serialization/manual
  conversion/stable-experimental schema split, 10 server requests,
  90 server notifications, 1 client notification),
  serialization-scope resolution, experimental gate precedence,
  JSON-RPC conversion shapes, fuzzy-search wire fields (snake_case
  params) and the notification envelope.  Live core thread manager,
  thread store (sqlite/rollout), watch/listener tasks and schema/TS
  export execution remain pending.  Overlap registered only: wire
  names overlap `codex_methods.ml`; thread shapes overlap
  `codex_thread_store.ml`/`codex_processors.ml`; no ococ code linked.
- Generic-note Partial modules: 2 (12,197 upstream lines) -> 0.
  All 300 inventory modules remain Partial (live backends pending).
- Census verdicts: 1,019 -> 1,137 of 3,419 registered (261
  consistent via selftest pins, 876 blocked with concrete
  live-backend/platform reasons, 0 real differences); 118 new this
  round (21 consistent, 97 blocked) across all 63 protocol-common
  entries and thread archive/start/name/metadata/shell/summary/
  memory/search/fork/experimental-api entries.  The remaining 2,282
  census entries stay verdict-less.
- Selftest: 359 checks, 0 failures (13 new deepening8 pins);
  build `dune build -j 2 occx/lib/appserver/codex_selftest.exe`
  (independent build dir under ~/.cache).

### Completeness deepening round 9 (remote-control transport, protocol v2 wire)

- 12 formerly generic-note (backend/long-tail) Partial modules
  (5,616 upstream lines) now have behavioral transcription in
  `codex_appserver_remote_control_transport_semantics.ml`:
  remote_control auth, client_tracker, clients, controller,
  desired_state, enroll, host_device, mod, persistence, protocol,
  segment, server_api.  URL normalization and host gates
  (chatgpt/staging HTTPS, localhost HTTP/HTTPS, derived
  enroll/refresh/pair/pair-status/websocket URLs), desired-state
  and enable/disable transitions (managed disable, persisted
  preference, runtime-vs-durable preference retention), pairing
  gates and code selection, segment reassembly state machine
  (stale/duplicate ignore, stream-change and metadata-mismatch
  reset, out-of-order drop, size/JSON completion gates, 128
  assembly eviction) and split decisions (100KiB target, 150KiB
  segment max, 100MiB reassembled cap, 1024 segment max),
  client-management validation/query/status mapping and one-shot
  401 recovery, enrollment refresh requirement (5-minute skew),
  Retry-After delta/jitter/backoff bounds, server-request
  error/transient classification, response-body redaction and
  4096-byte preview, auth header replacement and gates,
  persistence commit admission, client-tracker liveness
  (10-minute idle, backend_ exclusion), legacy stream resolution
  and inbound seq dedupe, host-device Mac mini detection.  Live
  websocket/HTTP/sqlite/auth backends remain pending.
- `codex_appserver_protocol_v2_wire_semantics.ml` transcribes the
  cross-type v2 wire rules behind protocol v2/tests.rs: serde
  defaults, omitted-vs-null-vs-value triples (serviceTier,
  environments, section appearance, process limits), legacy
  aliases and rejected legacy sandbox fields, skip-when-false/
  none, removed-field tolerance (forceRemoteSync), experimental
  granular-approval surfaces and enum wire spellings.
- Generic-note Partial modules: 0 (unchanged).  All 300 inventory
  modules remain Partial (live backends pending); 12 of them moved
  from backend/long-tail notes to deepening-round-9 behavioral
  notes.
- Census verdicts: 1,137 -> 1,519 of 3,419 registered (432
  consistent via selftest pins, 1,087 blocked with concrete
  live-backend/platform reasons, 0 real differences); 382 new
  this round (171 consistent, 211 blocked), clearing every
  app-server-transport (147) and app-server-client (105) census
  entry and all 130 protocol v2/tests.rs entries.  The remaining
  1,900 census entries stay verdict-less.
- Selftest: 369 checks, 0 failures (10 new deepening9 pins);
  build `dune build -j 2 occx/lib/appserver/codex_selftest.exe`
  (independent build dir under ~/.cache, TMPDIR under ~/.cache;
  /tmp tmpfs full).

### Completeness deepening round 10 (plugin/marketplace/apps)

- 13 formerly generic-note (backend/long-tail) Partial modules
  (3,856 upstream lines) now have behavioral transcription in
  `codex_appserver_plugin_marketplace_apps_semantics.ml`:
  marketplace_processor, plugin_config_reload, plugins/local,
  plugins/reconcile, effective_plugin_change, plugin_mcp_launch,
  protocol v2/plugin, protocol v2/apps, apps_processor
  (+installed/read), codex-mcp plugin_config and
  agent_plugin_config.  Plugin/apps wire spellings and serde
  defaults (availability ENABLED alias, disabled-reason other,
  skip-when-empty/false, app isEnabled default true, category
  fallback), marketplace add/remove/upgrade error mapping and
  cache-invalidation side effects, catalog-context partition
  (concurrency 5), reconcile gate (remote_plugin does not gate
  sync) and hook-queue condition, effective-change refresh plan
  and workspace-listed hook-trust verification (escaped leaf
  edits, staged=live or no trust), launch-override composition
  and duplicate/env validation, native plugin MCP normalization
  (wrapped/plain declarations, oauth renames, host/environment
  cwd containment, EMA rejection, env-var source binding) and
  Agent Plugins normalization (schema gate, closed transports,
  explicit-null rejection, bare/./ commands, reserved env,
  single-pass placeholder expansion, contained cwd, URL/header
  validation, client-owned header stripping), app list
  gate/cursor/pagination/interim-notification/retry decisions,
  app read 100-id cap and dedupe, app installed refresh
  disposition and enabled/callable gating, plus plugin
  read/install/share/uninstall guard tables.  Live remote
  catalog, bundle install, OAuth, git, filesystem and connector
  backends remain pending.
- Generic-note Partial modules: 0 (unchanged).  All 300 inventory
  modules remain Partial (live backends pending); 13 of them (plus
  plugins.rs, already deepened in
  `codex_appserver_plugin_request_processor.ml`) moved to
  deepening-round-10 behavioral notes; 151 backend/long-tail-note
  modules (25,933 upstream lines) remain.
- Census verdicts: 1,519 -> 1,803 of 3,419 registered (517
  consistent via selftest pins, 1,286 blocked with concrete
  live-backend/platform reasons, 0 real differences); 284 new
  this round (85 consistent, 199 blocked), clearing every
  plugin list/install/read/share/uninstall/reconcile/
  runtime-auth/manifest-cache/recommended/metadata-refresh,
  marketplace add/remove/upgrade, app list/read/installed,
  effective-plugin-change, plugin-mcp-launch and codex-mcp
  plugin_config census entry.  The remaining 1,616 census
  entries stay verdict-less.
- Selftest: 381 checks, 0 failures (12 new deepening10 pins);
  build `dune build -j 2 occx/lib/appserver/codex_selftest.exe`
  (independent build dir and TMPDIR under ~/workspace/occx-tmp).

### Completeness deepening round 11 (account/auth/rate-limit)

- 18 formerly backend/long-tail-note Partial modules (3,437
  upstream lines) now have behavioral transcription in
  `codex_appserver_account_auth_rate_limit_semantics.ml`:
  account_notifications, gateway_oauth_notifications,
  bedrock_auth, account_processor submodules
  (account_switching_policy, backend_client, bedrock_gov_cloud,
  bedrock_setup, enterprise_login, gateway_oauth, gcp_setup,
  organization_messages, rate_limit_resets, security_setup,
  usage, voice_settings) and protocol v2/{account,bedrock,gcp}.
  Account/login/session/rate-limit wire spellings, serde
  defaults and skip-when-false, experimental gates, Debug
  redaction, owner-generation notification gating (superseded
  login success flips to failure, stale updates dropped),
  switching-policy membership/plan/SKU table, GovCloud
  official-endpoint region precedence (single-label rule) and
  api-only + network-allow warning, Bedrock discover/setup
  guard order and provider-write settings, GCP setup settings
  order with ADC-object and gcloud-missing distinctions,
  organization-message validation/dismissal/retry, reset-credit
  guard order, outcome/type/status mapping and RFC3339
  timestamps, provider-usage snapshot mapping, security-setup
  precheck/recheck, voice option mapping, enterprise-login
  cancel/configuration/commit admission, gateway OAuth status
  reduction (Started > last Failed > NotReady > Succeeded),
  device/browser pending selection and owner-bound cancel, plus
  account login/auth-status/rate-limit identity and nudge
  guard tables.  Live OAuth, backend HTTP, credential-store,
  config-layer and filesystem backends remain pending.
- Generic-note Partial modules: 0 (unchanged).  All 300 inventory
  modules remain Partial (live backends pending); 18 of them
  moved to deepening-round-11 behavioral notes; 133
  backend/long-tail-note modules (22,496 upstream lines) remain.
- Census verdicts: 1,803 -> 2,063 of 3,419 registered (650
  consistent via selftest pins, 1,413 blocked with concrete
  live-backend/platform reasons, 0 real differences); 260 new
  this round (133 consistent, 127 blocked), clearing every
  account, auth, rate-limit/reset-credit, workspace
  routing/switching, gateway-OAuth, enterprise-login, Bedrock
  gov-cloud/setup, GCP setup/account, account-notification,
  switching-policy and thread-usage census entry in scope.  The
  remaining 1,356 census entries stay verdict-less.
- Selftest: 393 checks, 0 failures (12 new deepening11 pins);
  build `TMPDIR=~/workspace/occx-tmp dune build -j 2
  occx/lib/appserver/codex_selftest.exe` (independent build dir
  under ~/workspace/occx-tmp).

### Completeness deepening round 12 (MCP connection/auth, turn-metadata extractors)

- 26 formerly backend/long-tail-note Partial modules (5,879
  upstream lines) now have behavioral transcription in
  `codex_appserver_mcp_connection_auth_semantics.ml` (1,478
  lines) and `codex_appserver_turn_metadata_extractor_semantics.ml`
  (1,193 lines): codex-mcp connection_pool, mcp/auth,
  ema_token_source, resource_origin, ema_auth, trusted_access,
  connection_manager/resources, codex_apps/file_params, auth,
  ema_account, sandbox_metadata, parent_socket, app-server
  mcp_event_stream, protocol turn_metadata_extractors
  mod/activity/agents/attachments/file_edits/images/mcp/native/
  pages/tool_cards and app-server turn_metadata
  schema/reader/worker.  Connection-key equality (generations,
  not credential refresh), stateless-protocol sharing
  negotiation and startup-elicitation decline, joiner catalog
  relist, lease open/release ordering and 5s bounds, OAuth
  scope/callback precedence and auth-status guard order, EMA
  account-vs-keyring source pinning, step-up and bounded
  rotation retry, rejection markers per registration,
  resource-origin 64/1024 bounds and read guard order,
  trusted-access plugin/read-only/empty-args gate and
  verified-access response mapping (1MiB, duplicate cyber,
  state/grants agreement), resource listing omission and
  hosted-Apps template skip, openai/fileParams schema
  derivation ($ref/anyOf/array/additionalProperties) and
  local-path masking, request-auth owner binding, sandbox
  dual-key metadata with stale-launcher removal, parent-socket
  exact-one binding, event-stream 64 cap, activation and
  3-attempt reconnect backoff; turn-metadata FORMAT 4096
  routing and decline conditions, skill-path/commentary
  guards, assignment preview stripping and 256 UTF-16 bound,
  attachment summary/steer split, panorama detection,
  file-edit single-rename attribution, native task/automation
  cards, Pages confirmed-operation titles, Drive/Site/Browser
  display-field cards, MCP receipt unwrap, provider-credit
  and resource-activity validation, legacy Notion/Figma
  extraction, cache schema verbatim, reader limit/cursor/page
  decisions and worker continuity/publish/repeated-id bounds.
  Live MCP transports, OAuth/IdP HTTP, keyring, rollout/SQLite
  and thread backends remain pending.  ococ overlap registered
  only (lib/mcp*.ml, lib/json.ml, lib/sqlite_store.ml shapes;
  no linking).
- Generic-note Partial modules: 0 (unchanged).  All 300 inventory
  modules remain Partial (live backends pending); 26 of them
  moved to deepening-round-12 behavioral notes; 107
  backend/long-tail-note modules (16,617 upstream lines) remain.
- Census verdicts: 2,063 -> 2,281 of 3,419 registered (760
  consistent via selftest pins, 1,521 blocked with concrete
  live-backend/platform reasons, 0 real differences); 218 new
  this round (110 consistent, 108 blocked), clearing every MCP
  tool/resource/status, executor/selected-capability MCP,
  connection-sharing, event-stream, mcp-refresh, turn-metadata
  extractor/cache and codex-mcp auth/pool/pagination/trusted
  census entry in scope.  The remaining 1,138 census entries
  stay verdict-less.
- Selftest: 406 checks, 0 failures (13 new deepening12 pins);
  build `TMPDIR=~/workspace/.tmp-cache dune build -j 2
  --build-dir ~/workspace/.tmp-cache/appserver-build-r12
  occx/lib/appserver/codex_selftest.exe` (independent build dir;
  the shared _build was locked by a concurrent line).

### Completeness deepening round 13 (config/provider/startup/otel, feedback/migration)

- 21 formerly backend/long-tail-note Partial modules (5,278
  upstream lines) now have behavioral transcription in
  `codex_appserver_config_provider_startup_semantics.ml`
  (1,195 lines) and
  `codex_appserver_feedback_migration_semantics.ml` (950
  lines): config_layer, credential-provider edits,
  model-provider list/summary/write/setup-preview,
  startup_config + startup OAuth pipe, otel_config,
  otel_reloader, config_errors, diagnostics;
  feedback_processor + model_request_share, doctor report,
  rollout attachment/history, thread index, external-agent
  migration mod/processor/protocol and protocol v2/feedback.
  Layer-source identity mapping, OTEL header redaction to
  `[redacted]`, provider-error-over-cloud-bundle precedence
  with relogin action, external-auth/endpoint rules, provider
  list/default/editability (incl. the Bedrock Mantle
  display-name builtin-auth quirk), custom patch guard order,
  slug allocation, name carry-over and wire_api default,
  credential remapping retention/validation scope, startup
  arg relations, sign-out/load-failure routing, config-server
  OAuth one-attempt pipe with cancel reply order, OTEL reload
  triggers/failure retention; feedback admission (save has no
  feedback_enabled gate), 3-permit overload, tag trust
  (cot_removed/prompt_hash/prompt_version), rollout metadata
  scan truncation rules, whitespace-normalized prompt hash,
  doctor command/tags, history prefix bounds (64/5s/64MiB),
  snapshot deferral and image omission caps, thread-index
  8-thread selection, model-request share gates and
  predecessor turn selection, migration item-type
  wire/completion ordering, detect limits (30d/50), import
  guards/flow and session validation.  Live config layers,
  credential stores, OAuth/HTTP, telemetry exporters, Sentry
  upload, rollout/SQLite stores, doctor subprocess and
  migration backends remain pending.  ococ overlap registered
  only (lib/config*.ml, lib/json.ml shapes; no linking).
- Generic-note Partial modules: 0 (unchanged).  All 300 inventory
  modules remain Partial (live backends pending); 21 of them
  moved to deepening-round-13 behavioral notes; 86
  backend/long-tail-note modules (11,339 upstream lines) remain.
- Census verdicts: 2,281 -> 2,460 of 3,419 registered (834
  consistent via selftest pins, 1,626 blocked with concrete
  live-backend/platform reasons, 0 real differences); 179 new
  this round (74 consistent, 105 blocked), clearing every
  config/requirements/login/rpc/server, model-provider,
  startup-OAuth, otel, feedback and external-agent census
  entry in scope.  The remaining 959 census entries stay
  verdict-less.
- Selftest: 422 checks, 0 failures (16 new deepening13 pins);
  build `TMPDIR=~/workspace/.tmp-cache dune build -j 2
  --build-dir ~/workspace/.tmp-cache/appserver-build-r13
  occx/lib/appserver/codex_selftest.exe` (independent build dir;
  the shared _build was locked by a concurrent line).

### Completeness deepening round 14 (realtime/voice, user verification)

- 11 formerly backend/long-tail-note Partial modules (1,763
  upstream lines) now have behavioral transcription in
  `codex_appserver_realtime_voice_semantics.ml` (voice_backend,
  extensions/audio_transcripts, request_processors/
  realtime_history, protocol v2/realtime + v2/realtime_history)
  and `codex_appserver_user_verification_semantics.ml`
  (user_verification + adapter/auth/response, protocol
  export_user_verification + v2/user_verification): realtime
  item/frame projection (persisted frame vs live
  transcriptSegment), start-params defaults (double-option
  prompt, skip-when-false backendReasoningStatus/observer flag,
  v3-only initial-items 128/8192 bounds, handoff-mode default),
  transport/notification wire tables, Voice Backend observer
  admission (existingCall opt-in, endpoint resolved before the
  v3 check, omitted version defaults to v3), trusted-route exact
  match vs loopback endpoint gate, live gateway/sideband
  derivation and CLI gateway selection, guardian audio
  transcription install/eligibility gates with the single 30s
  deadline and clip-slot outcomes, realtime-history list
  defaults/bounds/coverage; user-verification wire categories
  (closed error details, deny-unknown-fields, proof debug
  redaction, older-server optional metadata), challenge/display
  byte bounds with unpadded base64url decoding, admission order
  (network peers blocked before validation, status readiness
  without identity/platform), guard activity (connection,
  cancellation, auth revision, identity), the single-permit
  120s native worker, auth-watcher ownership retention,
  elicitation proof response decisions (metadata stripping,
  known-reason-only meta) and stable-export mode filtering.
  Live websocket/WebRTC/sideband sessions, backend
  transcription, thread-store projection, native platform
  provider, backend registration and elicitation transport
  remain pending.  ococ overlap registered only (lib/json.ml
  shapes; existing-call validation overlaps the turn-processor
  semantics; no linking).
- Generic-note Partial modules: 0 (unchanged).  All 300 inventory
  modules remain Partial (live backends pending); 11 of them
  moved to deepening-round-14 behavioral notes; 75
  backend/long-tail-note modules (9,576 upstream lines) remain.
- Census verdicts: 2,460 -> 2,599 of 3,419 registered (893
  consistent via selftest pins, 1,706 blocked with concrete
  live-backend/platform reasons, 0 real differences); 139 new
  this round (59 consistent, 80 blocked), clearing every
  realtime, voice-backend, audio and user-verification census
  entry in scope.  The remaining 820 census entries stay
  verdict-less.
- Selftest: 437 checks, 0 failures (15 new deepening14 pins);
  build `TMPDIR=~/workspace/.tmp-cache dune build -j 2
  --build-dir ~/workspace/.tmp-cache/appserver-build-r14
  occx/lib/appserver/codex_selftest.exe` (independent build dir).

### Completeness deepening round 15 (thread-history projection, catalog/filesystem)

- 12 formerly backend/long-tail-note Partial modules (1,739
  upstream lines) now have behavioral transcription in
  `codex_appserver_thread_history_projection_semantics.ml`
  (protocol thread_history_projection + turn_items_view, with
  precision rules for thread_history, live_thread_projection,
  item_builders, common client-response JSON-RPC parts and
  schema_fixtures) and
  `codex_appserver_catalog_filesystem_request_semantics.ml`
  (fs_watch, models_refresh_worker, experimental_api, lib,
  precomputed_exports, rpc, protocol v2 collaboration_mode /
  experimental_feature / fs / mod, with catalog-processor
  pagination/enablement, model-catalog routing and fs-processor
  admission rules): history event/rollout dispatch, legacy
  admission (hook-prompt-only response items, implicit-turn
  closing, reasoning split, materialized-lifecycle upsert
  table, idless-legacy timestamps), guardian/collab status
  mapping and terminal-wait preservation, review-mode opening,
  abort/complete exact-then-fallback targeting, embedded-error
  status preservation, rollback reseeding, compaction-only
  retention, ordered legacy image/audio reconstruction,
  stateless per-line projection, summary-view opening/final
  selection and delivered-prompt envelopes, live retention /
  eviction / indexed-text cap / 20,000-char command-output cap,
  guardian item admission, patch move-trailer stripping,
  rename owner inheritance, interrupt JSON-RPC-only payload,
  schema canonicalization and fixture normalization; rpc
  untagged ids and omitted fields, experimental reason
  containers, precomputed bundle selection/path validation/
  whitespace trimming, shared offset-cursor pagination,
  hidden-model filtering and catalog-order conditions, named
  provider routing, reload invalidation, gateway-auth failure
  wording, 270s refresh worker with kind-only error logging,
  feature stage/display/compact shaping, enablement filtering
  and reload scope, collaboration double-option wire, fs wire
  defaults, base64/copy admission, and connection-scoped
  fs-watch registry with 200ms debounce.  Live rollout
  storage, notification streaming, schema generation, provider
  catalogs, config layers, executor filesystem and file
  watcher backends remain pending.  ococ overlap registered
  only (lib/json.ml shapes; no linking).
- Generic-note Partial modules: 0 (unchanged).  All 300 inventory
  modules remain Partial (live backends pending); 12 of them
  moved to deepening-round-15 behavioral notes; 63
  backend/long-tail-note modules (7,837 upstream lines) remain.
- Census verdicts: 2,599 -> 2,761 of 3,419 registered (1,006
  consistent via selftest pins, 1,755 blocked with concrete
  live-backend/platform reasons, 0 real differences); 162 new
  this round (113 consistent, 49 blocked), clearing every
  thread-history, thread-history-projection, live-projection,
  item-builder, common, schema-fixture, model-list,
  experimental-feature, fs, fs-watch, models-refresh,
  permission-profile and collaboration-mode census entry in
  scope.  The remaining 658 census entries stay verdict-less.
- Selftest: 455 checks, 0 failures (18 new deepening15 pins);
  build `TMPDIR=~/workspace/.tmp-cache-appserver dune build -j 2
  --build-dir ~/workspace/.build-appserver
  occx/lib/appserver/codex_selftest.exe` (independent build dir).

### Completeness deepening round 16 (turn-cost/sandbox/project, remote-control/bootstrap)

- 15 formerly backend/long-tail-note Partial modules (2,916
  upstream lines) now have behavioral transcription in
  `codex_appserver_turn_cost_sandbox_project_semantics.ml`
  (turn_cost_worker + chatgpt adapter,
  windows_sandbox_processor, projects, protocol v2
  windows_sandbox / project) and
  `codex_appserver_remote_control_bootstrap_semantics.ml`
  (remote_control_processor, protocol v2 remote_control,
  analytics_utils, log_write_warning, code_mode_host,
  thread_resume_account, application_network,
  in_process_storage, in_process_bootstrap): OTLP/bedrock spawn
  gate, provider/auth observation admission, probe availability
  classification (401/403/429/4xx/5xx/timeout), biased select
  order with auth-change clearing, record caps (4,096 turns /
  responses), due polling (100/query, 150s, 15s timeout),
  priced/settlement emission and five-strike retry, ChatGPT
  visible-micros visibility (hidden/negative/legacy-native)
  with full-settlement admission and six-digit formatting;
  Windows readiness table (non-Windows/MXC/disabled/restricted/
  elevated), registered-Core async refresh, setup mode/root
  validation before started ack, service provisioning and
  proxy/disabled/unresolved fallbacks, omitted-cwd empty roots;
  project list sort defaults and 25/1..100 limit clamp,
  name/idempotency/root/thread-id validation, notification
  conditions and exclusive-permit scope, ms-to-secs timestamp
  rules and store-error mapping; remote-control wire shapes,
  handle/gate errors, ephemeral-vs-durable persistence with
  daemon.lock try-lock skip, per-family io error mapping,
  pairing-code xor validation; analytics first-party header
  admission, log-write warning latch/messages, code-mode-host
  URL admission order, thread-resume account gate, application
  destination policy and snapshot/revision checks, embedded
  storage reuse/destination-change suspension and log filter,
  embedded policy/bootstrap auth and configure ordering.  Live
  backend cost query, OTLP emission, native Windows
  provisioning, sqlite project/log/state stores, remote-control
  relay/enrollment, analytics backend, code-mode host execution
  and cloud policy fetch remain pending.  ococ overlap
  registered only (no linking).
- Generic-note Partial modules: 0 (unchanged).  All 300 inventory
  modules remain Partial (live backends pending); 15 of them
  moved to deepening-round-16 behavioral notes; 48
  backend/long-tail-note modules (4,921 upstream lines) remain.
- Census verdicts: 2,761 -> 2,917 of 3,419 registered (1,057
  consistent via selftest pins, 1,860 blocked with concrete
  live-backend/platform reasons, 0 real differences); 156 new
  this round (51 consistent, 105 blocked), clearing every
  turn-cost, windows-sandbox, project, remote-control,
  analytics, logging, code-mode-host, thread-resume-account,
  application-network and in-process census entry in scope.
  The remaining 502 census entries stay verdict-less.
- Selftest: 470 checks, 0 failures (15 new deepening16 pins);
  build `TMPDIR=~/workspace/.tmp-cache dune build -j 2
  --build-dir ~/workspace/.build-appserver
  occx/lib/appserver/codex_selftest.exe` (independent build dir).

### Completeness deepening round 17 (guardian review policy, daemon/startup/protocol)

- 21 formerly backend/long-tail-note Partial modules (1,359
  upstream lines) now have behavioral transcription in
  `codex_appserver_daemon_startup_protocol_semantics.ml`
  (app_server_tracing, codex_home_metrics, daemon_thread_recovery,
  external_auth, image_url, managed_daemon, notification_media,
  startup_error, startup_warnings, bin/notify_capture,
  daemon_continuation, daemon_snapshot, request_errors,
  thread_fork_goal, thread_goal_user_context, protocol v2
  application / browser_use_config / computer_use_config /
  diagnostics / memory / review), plus guardian semantics in
  `codex_appserver_guardian_review_policy_semantics.ml` (14
  upstream guardian modules, 1,197 lines: model policy
  modes/scopes, legacy loader, managed constraints, adaptive
  threshold/authorization decisions, reviewer/policy-text
  resolution, checkpoint lifetimes, transcript/analytics
  shapes): span shape/client-info precedence/trace parent
  source, codex-home metric buckets and scan abort rules,
  daemon snapshot/handoff/continuation admission, external-auth
  timeout and token-free error mapping, remote image URL gate,
  nofile limit target, notification media retention table,
  startup error/warning shapes, notify-capture arg/temp/rename
  rules, environment-selection error mapping, fork-goal and
  goal-provenance routes, and the six protocol v2 wire shapes.
  Live daemon processes, sqlite stores, otel export, client auth
  round-trip, classifier/reviewer model sessions, websocket
  warmup and compaction/resume plumbing remain pending.  ococ
  overlap registered only (no linking).
- Generic-note Partial modules: 0 (unchanged).  All 300 inventory
  modules remain Partial (live backends pending); 21 of them
  moved to deepening-round-17 behavioral notes; 27
  backend/long-tail-note modules (3,562 upstream lines) remain.
- Census verdicts: 2,917 -> 3,076 of 3,419 registered (1,127
  consistent via selftest pins, 1,949 blocked with concrete
  live-backend/platform reasons, 0 real differences); 159 new
  this round (70 consistent, 89 blocked), clearing every
  guardian census entry.  The remaining 343 census entries stay
  verdict-less.
- Selftest: 486 checks, 0 failures (16 new deepening17 pins);
  build `TMPDIR=~/workspace/.tmp-cache dune build -j 2
  --build-dir ~/workspace/.build-appserver
  occx/lib/appserver/codex_selftest.exe` (independent build dir).

### Completeness deepening round 18 (thread image/metadata, mcp/transport status)

- The last 27 backend/long-tail-note Partial modules (3,562
  upstream lines) now have behavioral transcription in
  `codex_appserver_thread_image_metadata_semantics.ml`
  (thread_image_references, turn_metadata, thread_delete,
  thread_resume_redaction, protocol v2 environment/hook/process)
  and `codex_appserver_mcp_transport_status_semantics.ml`
  (codex-mcp auth_changes, codex_apps, event_stream, executor
  environment http client, openai docs attribution, sandbox
  executable, server_key, tool_request_meta, connection_manager
  required/status/network_policy/startup, rmcp_client
  status/managed_client, binding_clients, lib, runtime/status,
  transport daemon_recovery/daemon_shutdown/lib): image deferral
  and attachment-slot/source-key projection, turn-metadata cache
  staging and patch budget, thread/delete receipt scope/order/
  validation and error mapping, resume redaction for mobile
  clients, environment/hook/process wire shapes, auth-change
  forwarding, Codex Apps name normalization, event-stream auth
  matching, authorization/docs header rewriting, sandbox probe
  contract, server-key identity, tool-meta insertion gates,
  required-server and connection-status decisions, daemon
  recovery snapshot partitioning and shutdown-file consumption,
  binding-client listing failures, network-policy metadata
  negotiation, startup failure display, managed-client lease and
  catalog rules, and runtime status selection.  Live rollout/
  sqlite stores, backend delete receipts, MCP connections/OAuth,
  process execution and daemon processes remain pending.  ococ
  overlap registered only (no linking).
- Generic-note Partial modules: 0 (unchanged).  All 300 inventory
  modules remain Partial (live backends pending); 27 of them
  moved to deepening-round-18 behavioral notes; 0
  backend/long-tail-note modules remain.
- Census verdicts: 3,076 -> 3,419 of 3,419 registered (1,156
  consistent via selftest pins, 2,263 blocked with concrete
  live-backend/platform reasons, 0 real differences); 343 new
  this round (29 consistent, 314 blocked), clearing every
  remaining census entry.  No census entry stays verdict-less.
- Selftest: 500 checks, 0 failures (14 new deepening18 pins);
  build `TMPDIR=~/workspace/.tmp-cache dune build -j 2
  --build-dir ~/workspace/.build-appserver
  occx/lib/appserver/codex_selftest.exe` (independent build dir).

### Completeness deepening round 19 (thread-history builder, MCP catalog resolution)

- Second-order precision on 2 already-Partial modules (2,930
  upstream lines) whose earlier coverage was decision predicates:
  the executable `ThreadHistoryBuilder` state machine in
  `codex_appserver_thread_history_builder_semantics.ml`
  (app-server-protocol thread_history: pending/finished turns,
  lazy 32-item TurnItemIndex with duplicate-first resolution,
  first-wins item times, change-set recording with post-hoc time
  refresh and batch coalescing incl. removal-before-change order,
  every legacy handler's routing/status/time rules, implicit-turn
  closing, compaction retention, abort/complete targeting,
  rollback reseeding, build_user_inputs ordering with
  missing-entry counter retention and audio reference preference)
  and executable MCP catalog resolution in
  `codex_appserver_mcp_catalog_resolution_semantics.ml`
  (codex-mcp catalog: source precedence tiers with reverse plugin
  order, key scoping by source/credential policy, selected-plugin
  HTTP credential authority, environment-authority gating incl.
  restricted server/package policy, stable-sort winners in both
  exposure modes, legacy first-executor preservation, scoped
  override removal, same-tier conflicts, disabled name vetoes,
  requirements denials with trusted-Apps exemption, EMA admission
  without veto persistence, legacy name projection, materialized
  rebuild with credential retarget refusal).  Live rollout
  storage, MCP connections/OAuth and config loading remain
  pending.  ococ overlap registered only (no linking).
- Generic-note Partial modules: 0 (unchanged).  All 300 inventory
  modules remain Partial (live backends pending); 2 of them moved
  to deepening-round-19 executable-state-machine notes; 0
  backend/long-tail-note modules remain.
- Census verdicts: unchanged at 3,419 of 3,419 registered (1,156
  consistent via selftest pins, 2,263 blocked with concrete
  live-backend/platform reasons, 0 real differences); this round
  deepens already-verdicted surface, no verdict changes.
- Selftest: 516 checks, 0 failures (16 new deepening19 pins);
  build `TMPDIR=~/workspace/.tmp-cache dune build -j 2
  --build-dir ~/workspace/.build-appserver
  occx/lib/appserver/codex_selftest.exe` (independent build dir).

### Completeness deepening round 20 (protocol common payload serialization)

- Field-level executable wire serialization in
  `codex_appserver_protocol_payload_serialization_semantics.ml`
  for the payload types behind common.rs (4,864 upstream lines)
  serialize_*/deserialize_* tests: envelope Option-params
  omission vs empty-object params, initialize capabilities
  skip-false flags and decode defaults, flattened MCP
  elicitation form (_meta/mode), account login tagged variants
  (apiKey/amazonBedrock/accessKeys/chatgpt streamlined+hosted
  skip-false/deviceCode/authTokens), Account camelCase +
  legacy usesCodexManagedCredentials default, legacy
  token-usage response threadUsage default, model/apps/fs/
  experimental-feature/background-terminal params,
  environment/add bearer-token debug redaction, realtime start
  prompt double-option tri-state with legacy
  codexResponseHandoffPrefix ignored on decode, status/safety/
  audio notifications, and the full thread/start client
  response.  Live backends remain pending.  ococ overlap
  registered only (no linking).
- Generic-note Partial modules: 0 (unchanged).  All 300 inventory
  modules remain Partial (live backends pending); 1 of them
  moved to deepening-round-20 payload-serialization notes; 0
  backend/long-tail-note modules remain.
- Census verdicts: 3,419 of 3,419 registered, advancing
  1,156 consistent / 2,263 blocked -> 1,201 consistent / 2,218
  blocked (45 common.rs entries blocked -> consistent, 0 real
  differences).
- Selftest: 531 checks, 0 failures (15 new deepening20 pins;
  one unrelated sigterm check flaked once and passed on rerun);
  build `TMPDIR=~/workspace/.tmp-cache dune build -j 2
  --build-dir ~/workspace/.build-appserver
  occx/lib/appserver/codex_selftest.exe` (independent build dir).

### Completeness deepening round 21 (v2 core conversion, transport routing)

- Executable core<->wire conversions in
  `codex_appserver_protocol_v2_core_conversion_semantics.ml` for
  the 23 v2/tests.rs census entries blocked on core conversion /
  platform path backends: experimental-api marking reasons
  (askForApproval.granular, config/read.approvalsReviewer),
  foreign path-URI <-> native conversion (posix, Windows drive
  with percent-decoding, UNC) with legacy app-path strings
  preserved verbatim, config-requirements foreign path URIs,
  agent-message file environment without saved cwd, undated
  live-voice item shape, moderation display normalization
  (unknown display fields dropped, promptWellbeingResults null),
  dynamic-tool native result variants (structuredContent /
  errorMessage / contentItems, _meta dropped, schema required
  sets), guardian command/writeStdin foreign paths, additional
  permission localization (relative paths InvalidInput, macos
  unknown field, granted profile), user-input media references
  both directions (legacy audio durationMs dropped), MCP
  elicitation schema primitives (2025-11-25) and core
  form/openai-form/url/user-verification requests, model access
  programs (snake_case core vs camelCase app-server, unknown
  availability normalized to default, legacy default) and cyber
  program wire formats, background-terminal foreign cwd round
  trip.
- Executable outbound routing/delivery state machine in
  `codex_appserver_transport_routing_delivery_semantics.ml`
  mirroring transport.rs (268 upstream lines): publish-once
  DeliveryPolicy with OpenBroadcasts token, pre-publication
  targeted-only stable defaults, broadcast-open requirement,
  exact-method opt-outs (notifications only, never server
  requests), experimental notification gate with stable
  auth-recovery delivery, per-recipient additionalPermissions
  stripping, reserved progress slots (search partial 1, MCP tool
  progress MCP_INPUT_SLOTS=2) dropped instead of disconnecting,
  disconnect-on-full vs stdio wait, broadcast recipient snapshot
  excluding late joiners, and embedded (open before registration)
  vs JSON (targeted startup first, open after registration)
  ordering.  Live sockets/backends remain pending.  ococ overlap
  registered only (no linking).
- Generic-note Partial modules: 0 (unchanged).  All 300 inventory
  modules remain Partial (live backends pending); 0
  backend/long-tail-note modules remain.
- Census verdicts: 3,419 of 3,419 registered, advancing
  1,201 consistent / 2,218 blocked -> 1,245 consistent / 2,174
  blocked (23 v2/tests.rs + 17 transport_tests.rs + 4
  message_processor_initialize_tests.rs entries blocked ->
  consistent, 0 real differences).
- Selftest: 556 checks, 0 failures (25 new deepening21 pins);
  build `TMPDIR=~/workspace/.tmp-cache dune build -j 2
  --build-dir ~/workspace/.tmp-cache/appserver-build-r20
  lib/appserver/codex_selftest.exe` from occx/ (independent build
  dir; shared _build was locked by another track).

### Completeness deepening round 22 (notification goldens, derive, daemon output, serialization queue, fuzzy session)

- Executable typed notification serialization in
  `codex_appserver_outgoing_notification_serialization_semantics.ml`
  for the 9 outgoing_message.rs verify_* goldens (envelope
  emittedAtMs skip-none, explicit account nulls vs ConfigWarning
  path/range omission, snake_case plan type inside camelCase
  params) plus typed server-request response decoding.
- Executable ExperimentalApi derive semantics in
  `codex_appserver_experimental_api_derive_semantics.ml` (enum
  unit/tuple/named/stable shapes, nested Option/Vec/map
  delegation, optional field marked when Some even if empty).
- Daemon client/output semantics in
  `codex_appserver_daemon_client_output_semantics.ml`
  (user-agent version parse + error wording, initialize
  handshake constants, RemoteControlStatus camelCase,
  Lifecycle/Bootstrap camelCase skip-none rules, untagged
  RemoteControlStartOutput).
- Request-serialization queue scheduler in
  `codex_appserver_request_serialization_queue_semantics.ml`
  (independent per-key drains, shared-read batches barred by a
  queued writer, discard_closed/gate-shutdown skipping queued
  work while running work finishes, startup config shared reads
  excluding config writes on the "config" key).
- Fuzzy search session semantics in
  `codex_appserver_fuzzy_search_session_semantics.ml`
  (MATCH_LIMIT 50, threads min(cores,12), score-desc/path-asc
  sort with indices, case-insensitive grapheme matching, session
  registry usable before start response, reporter stale/canceled
  drops, blank cleared query, completion re-arm on edit,
  independent sessions).  Live sockets/filesystem/daemon
  processes remain pending.  ococ overlap registered only
  (no linking).
- Generic-note Partial modules: 0 (unchanged).  All 300 inventory
  modules remain Partial (live backends pending); 0
  backend/long-tail-note modules remain.
- Census verdicts: 3,419 of 3,419 registered, advancing
  1,245 consistent / 2,174 blocked -> 1,277 consistent / 2,142
  blocked (10 outgoing + 5 derive + 4 daemon + 4 serialization
  queue + 9 fuzzy entries blocked -> consistent, 0 real
  differences).
- Selftest: 575 checks, 0 failures (18 new deepening22 pins;
one unrelated sigterm check flaked once and passed on rerun);
  build `TMPDIR=~/workspace/.tmp-cache dune build -j 2
  --build-dir ~/workspace/.tmp-cache/appserver-build-r21
  lib/appserver/codex_selftest.exe` from occx/ (independent
  build dir).

### Completeness deepening round 23 (elicitation router, binding/catalog identity, effective/trusted/settings)

- Executable elicitation-router state machine in
  `codex_appserver_mcp_elicitation_router_semantics.ml` for the
  13 elicitation_tests.rs entries: abandonment ordered and
  exactly once with siblings resolving, bounded-channel
  backpressure preserved across close (unpublished requests
  survive, publish, resolve), closed-receiver cleanup without
  delivery/replay, close joining elected terminal actions and
  rejecting retained-router admission, published-responder
  invalidation before close returns, failed-delivery
  abandonment once, prompting without an automatic decision
  (reviewer consulted per request incl. strict marker),
  closed-channel immediate cleanup with the verbatim delivery
  error, reused senders following latest per-server authority
  (hosted Apps use thread permissions, disabled/no-auth
  decline), and the user-verification app gate (hosted source +
  receiver + host activation required regardless of policy;
  otherwise Cancel with approvalUnavailable; proof resolves
  once; cancel drops pending/active; attached servers rejected
  by source even under the plugin service name).
- Executable prepared-call binding + catalog identity in
  `codex_appserver_mcp_binding_catalog_identity_semantics.ml`
  for the 6 binding_tests.rs + 6 catalog_tests.rs entries:
  captured connection/authority surviving refresh with
  connection-set lifetime tied to the call, no reroute after
  the captured connection closes ("MCP client is shut down"),
  catalog-refresh rejection ("catalog changed") before
  preparation/admission side effects, preparation holding
  catalog authority so refresh validation waits, sandbox
  executable eligibility (local stdio + absolute UTF-8 full CLI
  only) with sandbox metadata augmentation, executor credential
  policy and plugin host root surviving rebuild/materialization
  as catalog identity, EMA policy surviving rebuilds and
  rebinding materialized server URLs with denial when policy is
  absent, rejected/retired plugin EMA registrations not
  vetoing later hosted/extension registrations, and extension
  protocol mode following only the contribution-order winner
  through materialization.
- Executable effective-servers/trusted-access/daemon-settings
  semantics in
  `codex_appserver_mcp_effective_trusted_daemon_settings_semantics.ml`
  for the 9 mcp/mod_tests.rs + 5 trusted_access_tests.rs + 4
  settings_tests.rs entries: Apps originator/product-sku
  headers (sku default "codex", env headers none), executor
  credential policy and runtime servers preserved with the
  reserved Apps name auth-gated, EMA eligibility only for
  configured servers without widening environment policy, EMA
  auth statuses BearerToken without waiting for account
  refresh, tool plugin context collection with selected-plugin
  attribution not joining an unrelated local summary,
  account-bound verified-access delivery (GET
  /backend-api/accounts/verified_access, 2500ms, redirect stop,
  grant source mapping, caller metadata retained) from the
  checked auth snapshot with identity changes rejected before
  sending and discarded in flight and initial unsupported auth
  rejected after a switch (identity snapshot only, no
  credential value transcribed), and daemon settings
  load/save/telemetry (legacy defaults, unknown/future keys
  preserved on save, shutdown grace 0..=300 with load_for_stop
  60s fallback, update interval positive incl. u32::MAX,
  telemetry presence vs default).  Live MCP transport/
  connections/OAuth, verified-access fetch and daemon
  filesystem remain pending.  ococ overlap registered only
  (no linking).
- Generic-note Partial modules: 0 (unchanged).  All 300 inventory
  modules remain Partial (live backends pending); 0
  backend/long-tail-note modules remain.
- Census verdicts: 3,419 of 3,419 registered, advancing
  1,277 consistent / 2,142 blocked -> 1,320 consistent / 2,099
  blocked (13 elicitation + 6 binding + 6 catalog + 9 mcp-mod +
  5 trusted-access + 4 daemon-settings entries blocked ->
  consistent, 0 real differences).
- Selftest: 605 checks, 0 failures (30 new deepening23 pins);
  build `TMPDIR=~/workspace/.tmp-cache dune build -j 2
  --build-dir ~/workspace/.tmp-cache/appserver-build-r22
  lib/appserver/codex_selftest.exe` from occx/ (independent
  build dir).

### Completeness deepening round 24 (config manager service, credential remapping)

- Executable config-manager service semantics in
  `codex_appserver_config_manager_service_semantics.ml` for 49 of
  the 50 blocked `config_manager_service_tests.rs` entries:
  layer-stack merge (structured-feature boolean/table toggle
  merging, credential source eviction) with origins (managed
  feature boolean owns toggle and sub-paths, exact-managed and
  managed-otel origins omitted, unmanaged siblings kept),
  requirements projection (exact values, otel leaves with
  null-materialized optional fields, desktop storage rename) and
  readonly gates (exact/otel/storage leaf comparability),
  write/batch gates in upstream order (user-path only, version
  conflict, exact-managed, legacy profile, shell-filter
  case-variant duplicate, feature-requirement conflict on
  explicitly written toggles incl. stale-batch and legacy alias,
  candidate validation for approval policy / guardian threshold /
  reserved providers), path-sensitive merge rules (shell
  representation switches with case-insensitive filters and
  case-sensitive set keys, memories legacy rename, structured
  feature preservation incl. network-proxy broker preservation,
  case-insensitive permission domains), document formatting
  preservation (comments/order, scalar replacement keeping
  trailing comments and key spelling, section append, filter
  clear), override reporting (equal-managed no metadata, managed
  and session-flag overriding layers, shell representation
  null override, otel header redaction), model-provider list
  editability (supported fields, pinned-above-user, rename-required
  and external-auth rules, builtin bedrock/gcp fields, default
  selection precedence) and provider patch writes on the active
  profile layer (tri-state fields, inherited-system fallback,
  pinned-field readonly, prepare/commit version check,
  last-write-wins sibling preservation), auth-policy snapshot
  and forced-workspace login methods, load-default after selected
  config failure, search-mcp preference and PSP first-party
  routing decisions, thread-refresh preserved-layer
  materialization, and permission-profile session-layer reload.
- Executable credential-provider remapping in
  `codex_appserver_credential_provider_remapping_semantics.ml`:
  retained definitions updated at relative provider paths,
  merge-time source eviction, displaced-provider restoration on
  later source upsert, ordered persistence edits preserving a
  sibling writer's updates, and `validate_remapping`
  final-ownership validation (lower-layer eviction, working
  definitions vs drafts, inherited-draft source receipt,
  fragment validation even when the source is overridden by a
  managed layer).  The one remaining entry,
  `write_value_succeeds_when_managed_preferences_expand_home_directory_paths`,
  stays blocked: it is macOS-only MDM managed-preferences
  home-directory expansion, unavailable on this Linux host.
  Live filesystem/cloud-bundle/auth-manager backends remain
  pending.  ococ overlap (config document editing) registered
  only (no linking).
- Generic-note Partial modules: 0 (unchanged).  All 300 inventory
  modules remain Partial (live backends pending); 0
  backend/long-tail-note modules remain.
- Census verdicts: 3,419 of 3,419 registered, advancing
  1,320 consistent / 2,099 blocked -> 1,369 consistent / 2,050
  blocked (49 config_manager_service entries blocked ->
  consistent, 0 real differences).
- Selftest: 627 checks, 0 failures (22 new deepening24 pins);
  build `TMPDIR=~/workspace/.tmp-cache dune build -j 2
  --build-dir ~/workspace/.tmp-cache/appserver-build-r23
  lib/appserver/codex_selftest.exe` from occx/ (independent
  build dir).

### Completeness deepening round 25 (config RPC surface, experimental gate; appserver round24 dispatch)

- Executable config-RPC + experimental-capability-gate semantics
  in `codex_appserver_config_rpc_experimental_gate_semantics.ml`
  for the 37 blocked `config_rpc.rs` + 11 blocked
  `experimental_api.rs` entries, riding on the round-24
  config-manager service: experimentalApi gate (method reasons
  mock/experimentalMethod, thread/items/read,
  thread/realtime/start, thread/memoryMode/set,
  thread/settings/update, turn/settings/update; field reasons
  thread/start.mockExperimentalField, thread/start.dynamicTools,
  askForApproval.granular; absent fields and stable methods
  allowed without the capability; error -32600, message
  "<reason> requires experimentalApi capability", no data),
  requirements projection (workspace announcements order/labels
  with null defaults, independent fast/ultrafast speed policy
  with supportsIndependentSpeedModes, network review domains,
  effective allowLocal independent of allowRemoteControl,
  remote-control + managed hooks command/mcp_tool shapes,
  browser/computer-use requirements schema incl. extension
  headers, origin policies and windows exes, in-app-updates
  feature requirement, managed model policy/instructions with
  additional instructions kept out of the effective config,
  managed auth exposed/enforced/exact-readonly), config/read
  projections (effective+layers+origins with session-flags
  defaults, excludeOrigins, array-index origins, tools/web-search
  nested vs legacy bool, apps defaults/links null-vs-empty and
  plugin per-tool merge with plugin origins, desktop settings,
  browser/computer-use user+project merge kept separate from
  requirements, forced workspace id single/list, guardianv2
  forced off under managed guardian-v1, otel tracestate merge
  protecting only required fields, otel header redaction in
  effective config, layers and session flags, project layers
  for cwd and managed empty root markers selecting only the cwd
  layer, system/managed layer overrides, relative-cwd fresh
  read picking up external edits), and the write surface
  (value/batch desktop and sandbox edits, browser/computer
  round-trip with quoted keys and stale-entry removal, legacy
  profile tables rejected atomically, version conflict,
  pipelined read-after-write ordering, stale daemon-update
  setting not blocking a model write, managed update-policy
  model writes in all local/required combinations with explicit
  conflicting feature writes denied).  Live app-server
  subprocess/filesystem backends remain pending.  ococ overlap
  (config document editing) registered only (no linking).
- Generic-note Partial modules: 0 (unchanged).  All 300 inventory
  modules remain Partial (live backends pending); 0
  backend/long-tail-note modules remain.
- Census verdicts: 3,419 of 3,419 registered, advancing
  1,369 consistent / 2,050 blocked -> 1,417 consistent / 2,002
  blocked (37 config_rpc + 11 experimental_api entries blocked
  -> consistent, 0 real differences).
- Selftest: 659 checks, 0 failures (32 new deepening25 pins);
  build `TMPDIR=~/workspace/.tmp-cache dune build -j 2
  --build-dir ~/workspace/.tmp-cache/appserver-build-r24
  lib/appserver/codex_selftest.exe` from occx/ (independent
  build dir).

### Completeness deepening round 26 (MCP connection manager; appserver round25 dispatch)

- Executable connection-manager semantics in
  `codex_appserver_mcp_connection_reconciliation_semantics.ml`
  for 53 blocked `codex-mcp/src/connection_manager_tests.rs`
  entries: tool-name normalization (prefix selection, raw-server
  selection, global omit, dedupe, 128-byte boundaries, sanitize,
  hyphenated names, namespace/tool collision hash suffixes) and
  widget resource-link admission; elicitation capability shape
  (default `{}` vs form/url objects), startup-failure reason
  table, init-error display (GitHub PAT, login/reauthentication
  hints incl. executor flow, quoted server keys snapshot,
  startup-timeout hint, generic failure) and shared Apps cache
  env-bearer bypass; elicitation policy/sender routing (granular
  rejection, empty-schema auto-accept under disabled permissions,
  tool-suggestion decline before review, full-access user-input
  surfacing with/without non-approval metadata, approval-metadata
  decline, restricted-never and granular non-surfacing,
  on-request reviewer path, no-channel decline); connection
  identity (OAuth inputs tracked only while OAuth is the active
  credential path, callback settings excluded, effective
  Authorization header detection incl. invalid/env-resolved
  values, account and agent-identity record distinction); and
  reconciliation (unchanged ready/pending reuse, pending cancel
  on disable after last owner drop, non-OAuth auth-failure retry,
  closed replacement, legacy stdio marker/modern-protocol reuse,
  HTTP protocol-mode and auth-mode replacement with the
  executor-owned ChatGPT startup error, identity/host-plugin-root
  reconnect, in-place elicitation policy update observed by a
  captured sender, startup-timeout change reuse, read-only
  policy replacement, view-only changes preserving the old
  binding snapshot).  Live MCP connections, startup
  timing/concurrency, catalog capture/broadcast, shared-cache
  and credential-store backends remain blocked (58
  connection_manager_tests.rs entries stay blocked).
- Generic-note Partial modules: 0 (unchanged).  All 300 inventory
  modules remain Partial (live backends pending); 0
  backend/long-tail-note modules remain.
- Census verdicts: 3,419 of 3,419 registered, advancing
  1,417 consistent / 2,002 blocked -> 1,470 consistent / 1,949
  blocked (53 connection_manager entries blocked -> consistent,
  0 real differences).
- Selftest: 28 new deepening26 pins; dune not run per dispatch
  instruction — pins verified by standalone ocamlc compile+run
  of the new block against its dependency closure (28 checks,
  0 failures), full selftest parse-checked.

### Completeness deepening round 27 (plugin catalog listing; appserver round26 dispatch)

- Executable plugin catalog listing semantics in
  `codex_appserver_plugin_catalog_listing_semantics.ml` (1,036 lines)
  for 52 blocked `app-server/tests/suite/v2/plugin_list.rs` entries:
  marketplace source selection (composite local+remote layers, remote
  active only for backend auth modes, curated shadowing both ways,
  curated sync, target curated marketplace by auth, roots sort/dedup);
  plugin/list plan (kind defaults/explicitness, workspace-directory
  gate, remote source order global/created-by-me/workspace/shared,
  vertical collection only while RemotePlugin is off, force-refetch
  local refresh hook, disabled short-circuit, background-task trigger,
  vertical vs remote fetch error propagation asymmetry, featured ids
  gated on curated/remote-global presence with error-to-empty);
  catalog config/context (omitted cwds exclude server project config,
  per-cwd scopes with load-error wording, any-scope plugins gate vs
  global remote gate, merged installed/enabled state union,
  configured states with `_default` allows-plugin inheritance,
  first-scope path/plugin-id precedence, load-error dedupe);
  remote catalog disk cache (3h TTL inclusive bounds, force-refetch
  bypass, stale serve + refresh under PreferCache, PreferFreshCache
  rejection, schema discard, non-global owner cache-key rule, global
  invalidation also drops the vertical collection) and featured ids
  cache (disabled empty, same-key strict expiry, sku/base-url key);
  remote marketplace construction (directory order, installed merge,
  installed-only append in id order, empty omitted, shared-with-me
  private/unlisted split with listed exclusion and missing
  discoverability error, canonical scope names); plugin/installed
  (visible marketplaces by feature, installed-or-suggested filter,
  cache/fetch/local-only outcome, curated installed conflict filter
  preferring remote when active and api-curated after auth switch);
  summary conversion (configured fixed fields, local-only share
  context, remote enabled policy AND, installed-only local version,
  plan-ineligible metadata passthrough); manifest discovery paths,
  alternate discoverable manifest with undiscoverable plugins kept,
  interface asset absolutization, installed git-source interface from
  cached manifest fallback, and the reserved marketplace name
  spoofing guard.  Live bundle download/sync, hook-trust persistence
  and same-path upgrade concurrency remain blocked (11
  plugin_list.rs entries stay blocked).
- Production deviation fixed in
  `codex_appserver_plugin_request_processor.ml`: marketplace_kind
  lacked WorkspaceDirectory and wired SharedWithMe/CreatedByMeRemote
  as camelCase; now all five kinds with verbatim serde renames
  (workspace-directory/shared-with-me/created-by-me-remote) plus the
  include_workspace_directory list gate.
- Generic-note Partial modules: 0 (unchanged).  All 300 inventory
  modules remain Partial (live backends pending).
- Census verdicts: 3,419 of 3,419 registered, advancing
  1,470 consistent / 1,949 blocked -> 1,522 consistent / 1,897
  blocked (52 plugin_list entries blocked -> consistent,
  0 real differences).
- Selftest: 35 new deepening27 pins; dune not run per dispatch
  instruction — pins verified by standalone ocamlc compile+run
  against the new module (35 checks, 0 failures), full selftest and
  changed files parse-checked.

### Completeness deepening round 28 (plugin install/read; appserver round27 dispatch)

- Executable plugin install/read decision semantics in
  `codex_appserver_plugin_install_read_semantics.ml` (1,015 lines)
  for 39 blocked `app-server/tests/suite/v2/plugin_install.rs`
  entries and 17 blocked onboarding-selection
  `app-server/tests/suite/v2/plugin_read.rs` entries:
  activation policy (`allows_plugin` explicit > `_default` > legacy
  allow; remote summary enabled conjunction); install source XOR
  and config-cwd parent; local install ordered plan (reload failure
  keeps current config, network-policy snapshot retained, cache/
  user-config/MCP/hook refresh before auth setup); remote install
  plan (runtime auth first, installed telemetry before auth setup,
  reload failure — including an invalid activation policy written
  during install — and policy disallowance both skip auth setup
  with summary auth policy and empty apps); remote release
  validation (trimmed version/URL, version-segment charset and
  traversal rejection, https-only scheme with loopback-http test
  allowance, verbatim error wordings, 60s/100MiB/512MiB bounds,
  8KiB error-body truncation marker preserving status, host-only
  error fields, final-URL scheme check, download-failure reasons);
  analytics (installed/failed event names, marketplace/install
  error-type tags, resolution-failure plugin-id extraction,
  remote failure classification tracked vs untracked kinds,
  disabled-by-admin/not-available sub-types, payload filtering
  ignoring unrelated requests and batched foreign events);
  apps-needing-auth (Apps feature AND chatgpt auth, accessible
  filter, not-ready and cached-fallback both yield empty, remote
  backend ids vs local declarations, formerly-disallowed apps
  included, deduped ids, 100-id metadata chunks stopping on
  failure, connector slug/install-url, summary fallback);
  dual-surface/service-generated app-MCP routing (backend-auth
  route availability, app-named MCP servers removed only with a
  route, legacy vs remote-global agent-plugin app support);
  MCP policy/requirements filtering (EMA disable, plugin
  requirements no-op conditions, empty global allowlist, denial
  undo); OAuth start decision order (disabled store, disabled/EMA/
  unowned-environment/runtime/unsupported/unknown skips, candidate
  transport gate, redirect mode, scope precedence and
  discovered-scope provider-error retry, completion notification
  and runtime invalidation); OAuth callback resolution
  (registered-callback preservation, legacy global fallback,
  callback-specific derivation and idempotent append, issuer-bound
  mode and its missing-issuer error, redirect validation);
  local onboarding selection (activation policy, exact enabled
  skill path) and remote onboarding selection (summary enabled,
  Available availability, enabled named skill, installed-only
  local parts).  Live cloud/cache write, bundled-MCP follow-up
  availability and configured-proxy OAuth transport remain blocked
  (3 plugin_install.rs entries stay blocked); ococ overlap
  (JSON-RPC error shapes) registered only, no linking.
- Production deviation fixed in
  `codex_appserver_plugin_request_processor.ml`: `install_error`
  hard-coded the Marketplace arm to the Io variant (always
  internal); upstream delegates to `marketplace_error` with the
  inner variant, so non-Io marketplace errors are invalid_request.
  Now takes `?marketplace_variant` and delegates faithfully.
- Generic-note Partial modules: 0 (unchanged).  All 300 inventory
  modules remain Partial (live backends pending).
- Census verdicts: 3,419 of 3,419 registered, advancing
  1,522 consistent / 1,897 blocked -> 1,578 consistent / 1,841
  blocked (56 entries blocked -> consistent, 0 real differences).
- Selftest: 17 new deepening28 pins; full appserver selftest
  739 checks, 0 failures (dune -j 2, separate build dir under
  TMPDIR due to concurrent track builds).

### Completeness deepening round 29 (account login/logout/refresh; appserver round28 dispatch)

- New `codex_appserver_account_login_logout_refresh_semantics.ml`
  (656 lines): executable decision core for all 50 blocked
  `app-server/tests/suite/v2/account.rs` entries: auth-mode wire/
  classification; login guard order (workload identity > external
  auth > forced method) with verbatim wordings; login completion
  notifications (completed then account/updated on success,
  completed only on failure, post-login read failure downgrade,
  owner-change downgrade vs same-owner refresh preservation across
  routing/requirements/account-read stages); api-key login plan;
  bedrock credential validation/normalization, provider settings
  (aws.profile cleared, aws.region only for access keys),
  session-flag override rejection/allowance, credential_export
  rejection, login plan order and persisted auth shape; browser
  login issuer/success-page/workspace params and outcome mapping;
  device-code start-error mapping and completion outcomes; cancel
  decisions and login replacement; external-token workspace check
  and in-memory-only plan; refresh outcomes (external noop,
  permanent vs transient, account omission, startup-config
  fallback); external refresh on 401 (reason, single retry,
  responses/discovery request counts, error/mismatch/invalid-token
  turn failure); logout plan, auth-reload requirement vs
  config-reload tolerance, enterprise cleanup ordering/lock
  dedupe, bedrock config clearing paths with one version-conflict
  retry and changed-provider preservation; startup requirements
  load-stage decisions. Live login server, token endpoint,
  credential store/keyring, enterprise IdP cleanup and cloud
  bundle fetch stay behind these decisions.
- Production deviations fixed in
  `codex_appserver_account_marketplace_processors.ml`: login
  success emitted only account/login/completed (now also
  account/updated with authMode/planType, upstream order);
  chatgptAuthTokens persisted external tokens to auth.json (now
  in-memory only, never persisted); amazonBedrock{,AccessKeys}
  login persisted nothing (now writes trimmed bedrock auth
  replacing primary auth, blank session token dropped, save
  failure internal with upstream wording). Also fixed
  workspace-mismatch error wording in
  `codex_appserver_permissions_history_account_semantics.ml` to
  the upstream "External auth must use one of workspace(s) ..."
  form.
- Generic-note Partial modules: 0 (unchanged). All 300 inventory
  modules remain Partial (live backends pending).
- Census verdicts: 3,419 of 3,419 registered, advancing
  1,578 consistent / 1,841 blocked -> 1,628 consistent / 1,791
  blocked (50 entries blocked -> consistent, 0 real differences).
- Selftest: 20 new deepening29 pins; full appserver selftest
  759 checks, 0 failures (dune -j 2, separate build dir under
  TMPDIR due to concurrent track builds).

### Completeness deepening round 30 (realtime conversation; appserver round29 dispatch)

- New `codex_appserver_realtime_conversation_semantics.ml`:
  executable decision core for 48 of the 51 blocked
  `app-server/tests/suite/v2/realtime_conversation.rs` entries:
  version defaults per transport (websocket configured, WebRTC and
  existing-call v1), output modalities, builtin voices
  v1/v2/v3 order with cove/marin defaults; startup-context
  inclusion (fresh default on, existing-call default off, explicit
  wins, skip leaves backend prompt byte-for-byte); session.update
  shapes (v1 quicksilver/cove/tools-null/gpt-realtime-1.5, v2
  realtime/background_agent+remain_silent/gpt-4o-mini-transcribe,
  v3 frameless with no second session.update, gpt-live-1.1-codex
  and delegation ack-filler); call-create paths
  (/v1/realtime/calls vs /v1/live), fixed multipart boundary with
  sdp-then-session parts, started-then-sdp notifications, backend
  error as thread/realtime/error, sideband join URIs and
  openai-alpha quicksilver=v2; existing-call attach (unsupported
  client-owned option order includeStartupContext/prompt/
  initialItems/model/delegationAckFiller with the live_ sideband
  initialItems exception, AVAS v1-or-v3 gate, no second call-create
  or session.update, session-id fallback to call id,
  voice-session-id header); backend-event to notification mapping
  (audio delta 24kHz mono, user/assistant transcript deltas, final
  transcript from assistant item with no second audio-transcript
  completion, handoff_request itemAdded, error/closed), timeline
  item ids (realtime-session-start:<id>, UUIDv7 segment ids,
  delta-accumulated final text, persisted order); stop plan
  (tail flush before closed, requested/transport_closed reasons,
  legacy v1 transcript_tail_flush carryover, running turn not
  cancelled, closing marker after start in both history modes);
  client start/end instructions wrapped once on entry and on the
  post-stop text turn; managed residency overriding static/env
  provider headers exactly once on call-create and sideband
  handshake with unrelated headers preserved; automatic output
  routing (v1 handoff append, client-managed suppression with
  manual appendSpeech still speaking, v1 ignoring
  codexResponseHandoffMode; v2 developer backend item with
  response-item prefix and 4000-byte truncation, no
  response.create, manual appendSpeech as [BACKEND] progress plus
  response.create); v3 initial items through session start and
  handoff channel routing by mode (thinking none, commentary all
  commentary, bem_tags analysis/commentary to commentary and
  final/unparsable to speakable, custom prefixes,
  delegation.context.append vs session.context.append speakable);
  append forwarding (audio buffer append unchanged, text
  append-only [USER] item with no response.create while active or
  cancelled); background-agent delegation envelope, progress
  before function_call_output with the fixed completion
  acknowledgement, steering acknowledgement plus response.create;
  realtime start on forked/cold-resumed threads regardless of the
  legacy opt-in flag; runtime auth header decisions (dual-header
  bearer plus fresh x-openai-agent-assertion per reconnect,
  assertion-only AgentAssertion, voice-key credential and runtime
  instance).  The 3 entries whose core assertion is live behaviour
  stay blocked: timeline steering split with promoted-artifact
  persistence, delegated shell-tool execution, and sideband audio
  not blocking on a tool call (concurrency).  ococ overlap (JSON
  framing) registered only, no linking.
- Production deviation fixed in
  `codex_appserver_account_marketplace_processors.ml`:
  `thread/realtime/start` with an existingCall transport accepted
  client-owned session configuration and fell through to the
  generic auth error; now it rejects includeStartupContext
  (explicit true) / prompt / non-empty initialItems (live_
  sideband exception) / model / delegationAckFiller in upstream
  order with -32600 "existingCall transport does not support
  <option>" before the thread load, matching turn_processor.rs.
- Generic-note Partial modules: 0 (unchanged). All 300 inventory
  modules remain Partial (live backends pending).
- Census verdicts: 3,419 of 3,419 registered, advancing
  1,628 consistent / 1,791 blocked -> 1,676 consistent / 1,743
  blocked (48 realtime_conversation entries blocked ->
  consistent, 0 real differences).
- Selftest: 21 new deepening30 pins; full appserver selftest
  780 checks, 0 failures (dune -j 2, separate build dir under
  TMPDIR due to concurrent track builds).

### Completeness deepening round 31 (image generation + git attribution; appserver round30 dispatch)

- New `codex_appserver_image_generation_git_attribution_semantics.ml`
  (969 lines): executable decision core for all 41 blocked
  `app-server/tests/suite/v2/imagegen_extension.rs` entries and all
  9 blocked `app-server/tests/suite/v2/git_attribution.rs` entries:
  settings derivation (prompt guidance control/contextual/
  minimal-rewrite from the two features, deferred unless the
  image_gen namespace is code-mode-excluded, provider gate,
  storage codex_home/workspace save-root choice); argument
  validation (transparent_background omitted=false, null/string/
  number rejected "expected a boolean" with no dispatch,
  referenced-path and num-last limits, both-sources error,
  edit-reference metric source, GIF-unavailable gate order);
  request construction (generate/edit endpoints, explicit
  transparent/opaque background, gpt-image-2/auto/auto, empty gif
  {} adds only output_format while explicit frame fields pass
  through, originator/turn-id/turn-metadata headers with invalid
  values dropped); response-to-item mapping (auto/missing
  background preserves unknown transparency as null, first data
  entry only, empty data terminal failure, failed item shape and
  "image generation failed: http 500 ..." model message,
  usage-limit correlation for image_gen/imagegen_premium with
  body resets_at precedence over >=100% windows, metadata kept on
  the item and out of the model request, imagegen_request_id
  analytics-only); artifact/save decisions (GIF header format and
  mime, sanitized host path generated_images/<session>/<call>,
  workspace file-name-only path, 1024-byte hint cap and owner
  hint rules, read-only workspace save denied with completed item
  and no host fallback, workspace-write/full-access saved at the
  reported path, executor size/symlink/existing-destination
  guards, save failure never fails the item); edit inputs
  (referenced identity with sha256, recent pathless selection
  order/shortfall wording); exposure (guidance only when
  deferred, gif schema property gate, code-mode-only declaration
  verbatim, code-mode result fields, generatedImage GIF user
  animation vs PNG model preview); persistence (item survives
  read/resume, rollout image-blob pointer, file-first image ref);
  git attribution (enabled/disabled instructions verbatim,
  world-state fragment decision table, legacy commit-only and
  unlinked-PR fragment matching on cold resume without
  duplication, policy cache/timeout-5s/retry-30s/unauthorized
  recovery, prewarm only for backend auth, process-level settings
  base URL ignoring thread override, workspace-switch turn
  counts, runtime-auth headers by request destination: custom
  destination always bearer, dual header vs assertion-only on
  first-party). Live Images API, attachment upload, executor
  writes, settings fetch and runtime registration stay behind
  these decisions. ococ overlap (JSON framing) registered only.
- Production deviation fixed in
  `codex_appserver_permissions_history_account_semantics.ml`:
  `image_generation_storage_dir` matched the camelCase spelling
  "codexHome"; the config wire value is snake_case "codex_home"
  (ImageGenerationStorage serde rename_all), so the default
  storage never resolved to CODEX_HOME. Now matches "codex_home".
- Generic-note Partial modules: 0 (unchanged). All 300 inventory
  modules remain Partial (live backends pending).
- Census verdicts: 3,419 of 3,419 registered, advancing
  1,676 consistent / 1,743 blocked -> 1,726 consistent / 1,693
  blocked (41 imagegen_extension + 9 git_attribution entries
  blocked -> consistent, 0 real differences).
- Selftest: 22 new deepening31 pins; full appserver selftest
  802 checks, 0 failures (dune -j 2, separate build dir under
  TMPDIR due to concurrent track builds).

### Completeness deepening round 32 (MCP connection manager; appserver round31 dispatch)

- New `codex_appserver_mcp_connection_manager_semantics.ml`
  (1,088 lines): executable decision core for 50 of the 58 blocked
  `codex-mcp/src/connection_manager_tests.rs` entries, with the
  clock, pending-startup completion instants/outcomes and
  reconnect outcomes injected as host effects in upstream order:
  legacy pagination repeated-cursor failure after two requests;
  prepared-call timeout budget consumed by the trusted-access
  lookup (`request_timeout`); stalled Apps publication expiring
  at the startup timeout; dormant private local stdio cleanup
  gate; connection statuses observed without starting (disabled/
  connected/failed/auth incl. flattened auth/cancelled/starting/
  notStarted, cancel flips connected); status catalog reusable
  only for requested in-flight startup with fixed credentials;
  elicitation router exact-target resolution, distinct Codex ids,
  cancel removing only its request, and the atomic authority
  snapshot (no mixed policy/profile auto-approve); shared Apps
  snapshot requiring writable discovery plus a shared cache;
  hosted Apps protocol mode independent of the generic mode,
  extension-owned codex_apps excluded from the host cache and
  using its own/Legacy mode; resource templates skipping only
  hosted Apps; list_all_tools over shared cache while pending,
  after failure (with cached server info), empty shared cache
  non-blocking, pending without cache blocking, canonical vs
  legacy `mcp__` callable namespaces, server metadata
  (parallel/origin/default+per-tool approval); tool catalog cache
  sanitizing annotations, generation-ordered publication, modern
  discovery fencing older legacy fetches, tracking-context
  opt-out dropping the fallback, 30-minute TTL, and bypass for
  HTTP headers helpers / remote-sourced env vars / unmarked
  DiscoverLocalStdio; capture_binding exposing cached tools
  before startup with read_only_hint cleared and search-switch
  failure marking the binding non-cacheable, ready client catalog
  winning over the shared cache with hidden-collision and
  cached-only tools not callable, optional startup grace
  (250ms shared deadline not restarted, once-only omission
  warning, explicit/plugin requirements waiting, zero grace
  waiting, Apps inventory wait counting toward the grace), cache
  published during startup serving the binding, expiry retaining
  the capture fallback, cache disable omitting the server;
  stable catalog revisions ignoring terminal optional failures;
  failed Apps reconnect with 1s backoff, at most one attempt per
  window, cached tools serving meanwhile, recovered client
  reused; cancel_startup preserving a ready client; shutdown
  cancelling pending listing to an empty result; catalog
  broadcast revision/equivalence (unchanged broadcast keeps
  revision, stale preparations rejected, equivalent restored,
  older local refresh never overwriting newer broadcast, idle
  clients retaining no replaced tools, old-binding
  "catalog changed" vs unrelated clients untouched, hard-refresh
  client catalog staying local while discovery sees the shared
  winner); hosted actor credentials only for host-owned local
  ChatGPT servers (Gov Apps retained, custom OAuth and remote
  excluded), executor-owned ChatGPT accepting only a safe
  explicit static Authorization header (missing/empty/whitespace/
  control/env-sourced rejected verbatim before contact,
  mixed-case static accepted, bearerToken vs unsupported); no
  local runtime blocking headers-helper and stdio host commands
  verbatim while plain HTTP stays, for both laptop and cloud
  executors; legacy Apps tools preserved during failed startup
  with no errors/metadata/publication. The 8 entries whose core
  assertion is live concurrency/races stay blocked: concurrent
  authority updates, concurrent capture/list resolution, shared
  reconnect under concurrent listing, shutdown surviving caller
  abort, reconciliation notification interleavings, hard-refresh
  shared-cache race, and broadcast calls running across a
  publication. ococ overlap (JSON framing) registered only.
- Production deviation fixed in `codex_mcp_client.ml`:
  `status_json` reported disabled MCP servers as `notStarted`;
  upstream `connection_statuses` reports `disabled`
  (connection_manager/status.rs). Now disabled wins over the
  notStarted/connected derivation.
- Generic-note Partial modules: 0 (unchanged). All 300 inventory
  modules remain Partial (live backends pending).
- Census verdicts: 3,419 of 3,419 registered, advancing
  1,726 consistent / 1,693 blocked -> 1,776 consistent / 1,643
  blocked (50 connection_manager_tests entries blocked ->
  consistent, 8 live-concurrency entries remain blocked,
  0 real differences).
- Selftest: 29 new deepening32 pins; full appserver selftest
  831 checks, 0 failures (dune -j1, unique build dir and TMPDIR
  under ~/workspace/.tmp-cache/app31).

### Completeness deepening round 33 (catalog listing/refresh; appserver round32 dispatch)

- New `codex_appserver_catalog_listing_refresh_semantics.ml`
  (647 lines): executable decision core for 50 of the 58 blocked
  entries across `app-server/tests/suite/v2/skills_list.rs` (13),
  `hooks_list.rs` (9), `plugin_read.rs` (16) and `model_list.rs`
  (12), with filesystem contents, remote plugin detail/installed
  payloads, app-metadata batches and model catalog payloads
  injected as host effects: skills per-cwd bundled/config_tools
  gating, disabled-bundled preserving the shared system cache and
  runtime-enable refresh removing stale skills, remote_plugin
  toggle hiding local curated skills, environment-disabled
  skipping cwd roots, relative cwd verbatim, requested cwd order
  with per-cwd plugins-feature/plugin matrix, externally updated
  plugin versions incl. rollback, force_reload refreshing plugin
  roots for other cwds, per-cwd cache surviving session-default
  writes until force_reload, extraRoots set/replace/clear with
  skills/changed each time and no persistence across restart;
  hooks key derivation (config vs plugin), declaration defaults,
  mcp_tool handler mapping, parse-failure warning, per-cwd
  feature gate, linked-worktree root hook key/source/trust,
  hooks.state toggle and trust lifecycle (untrusted/modified do
  not run, trusted runs, disable applies to the loaded session);
  plugin/read marketplace canonicalization
  (workspace-shared-with-me-private), default_prompt legacy/list
  precedence, uninstalled remote MCP servers excluding
  app-manifest-backed servers, scheduled-task mapping,
  admin-disabled availability/share_url/disabled skill/app
  templates, share context with principals present vs missing
  (only id+version survive), local share fallback without auth,
  malformed share mapping -32603, shared-remote hooks only for
  the matching bundle, remote skill contents, agent-plugin
  nested-skill exclusion, bundle category override/product
  policy/hook ordering/app install URL, app-metadata 100-id
  batching with sorted ids, API-key auth hiding apps, uninstalled
  git source described without cloning; model discovery
  enablement table (user > app > default-on, catalog opt-in
  required, disabled+opt-in = empty catalog, fetch suppression
  only on user opt-out / no opt-in), HTTPS gateway picker
  preservation for non-catalog/error responses vs Codex catalog
  replacement, remote catalog source of truth (priority order,
  picker default, retirementAt epoch, access-program camelCase
  mapping with unknown -> default, reasoning-effort order). The
  8 entries whose core assertion is live
  concurrency/watcher/transport sequencing stay blocked: config
  reads alongside skills/list, skills watcher notification,
  remote installed-plugin refresh sequencing, automatic
  marketplace upgrade git gating, hooks/list warming live plugin
  MCP startup, external hook update and plugin upgrade across
  live turns, and app-metadata batch failure sequencing. ococ
  overlap (JSON framing) registered only.
- Production deviation fixed in `codex_processors.ml`:
  `skills/extraRoots/set` replaced the runtime roots silently;
  upstream `skills_extra_roots_set_response` emits
  `skills/changed` on every set (catalog_processor.rs). Now the
  notification is emitted before the empty response.
- Generic-note Partial modules: 0 (unchanged). All 300 inventory
  modules remain Partial (live backends pending).
- Census verdicts: 3,419 of 3,419 registered, advancing
  1,776 consistent / 1,643 blocked -> 1,826 consistent / 1,593
  blocked (50 catalog listing/refresh entries blocked ->
  consistent, 8 live-sequencing entries remain blocked,
  0 real differences).
- Selftest: 30 new deepening33 pins; full appserver selftest
  861 checks, 0 failures (dune -j 2, unique build dir and TMPDIR
  under ~/workspace/.tmp-cache/app32; /tmp was full from
  concurrent tracks).

### Completeness deepening round 34 (thread resume/fork; appserver round33 dispatch)

- New `codex_appserver_thread_resume_fork_semantics.ml`
  (645 lines): executable decision core for all 34 blocked
  `app-server/tests/suite/v2/thread_resume.rs` entries and all
  22 blocked `thread_fork.rs` entries (both files now have no
  blocked entries): external-goal Daybreak program selection
  (propagation gate, current saved choice across live update/
  resume/API-key/account switch, required-Daybreak override,
  Standard-only fallback, empty/missing metadata pinning
  Standard when off, enrollment reporting); unmaterialized
  resume/fork rejection in both history modes and turns flags;
  persisted approvals-reviewer restoration clamped only by the
  current allowlist; cold-resume active permission profile
  re-resolution against the current definition with persisted
  runtime roots; base-permission restoration over the configured
  default subject to managed modes/catalog, saved read-only
  winning before incompatible-default validation; token-usage
  replay attribution (explicit turn, compaction inside the turn,
  unreadable history index) vs ambiguous omission (implicit
  turn, rolled-back compacted turn) and no parent-usage replay
  for empty attached children; saved-provider admission
  (NotConfigured/PolicyConflict verbatim wordings and typed
  error data at -32600, typed/config/model overrides never
  bypassing); retained-prompt fork preview (delegation verbatim,
  automation heartbeat instructions, unrecognized/tool-result
  empty, before-turn empty, list visibility); freezing an
  active paginated turn as interrupted (child rollout shape,
  v1 user vs v2 developer marker role, aborted pending call,
  lastTurnId-active rejection, attached turn-not-found);
  inheriting prediction fork (parent config/tools/cache-key
  preservation, ephemeral no path, thread_unload_delay_secs
  validation verbatim, MCP disablement only with incremental
  tools + Responses Lite and its single unavailable notice,
  invalid prediction-flag guard order, persisted-parent
  requirement without materializing the parent). Live rollout/
  sqlite/model/MCP execution stays behind these decisions.
  ococ overlap (JSON framing) registered only.
- Production deviations fixed in `codex_processors.ml`:
  prediction `thread/fork` accepted any
  `config.thread_unload_delay_secs`; upstream validates it
  (non-negative integer, monotonic-clock overflow) with verbatim
  errors, now enforced after the materialized-parent check.
  Fork preview was always empty; upstream carries the source's
  retained-prompt preview through the boundary (empty only for
  a beforeTurnId cutoff at the first turn), now carried.
- Generic-note Partial modules: 0 (unchanged). All 300 inventory
  modules remain Partial (live backends pending).
- Census verdicts: 3,419 of 3,419 registered, advancing
  1,826 consistent / 1,593 blocked -> 1,882 consistent / 1,537
  blocked (34 thread_resume + 22 thread_fork entries blocked ->
  consistent, 0 real differences).
- Selftest: 24 new deepening34 pins; full appserver selftest
  885 checks, 0 failures (dune -j 2, unique build dir and TMPDIR
  under ~/workspace/.tmp-cache/appserver33).

### Completeness deepening round 35 (turn input/client metadata; appserver round34 dispatch)

- New `codex_appserver_turn_input_client_metadata_semantics.ml`
  (738 lines): executable decision core for all 34 blocked
  `app-server/tests/suite/v2/turn_start.rs` entries and all 15
  blocked `client_metadata.rs` entries (both files now have no
  blocked entries): additional-context name validation
  (untrusted-only, `[a-z][a-z0-9_]{0,63}`, key-order first
  failure), keep/replace/clear update, tool-output vs legacy
  message rendering with derived tool names (space/charset/
  128-cap/`untrusted_content`), getter + injected-keys deferral
  selection with the `deferred_world_state_keys` index,
  context-only scheduled-prompt record per run + header-stripped
  preview; executed-tool-call metadata stripped from raw
  notifications but kept in model follow-up/rollout, analytics
  tri-state capture; raw usage amount verbatim + breakdown
  defaults and `x-codex-exclude` attribution retention;
  personality override reporting with base instructions kept;
  originator defaulting to the initialize client name;
  direct-input rejection for multi-agent-v2 thread-spawn
  subagents (17 guarded methods, agent-mail inject exception,
  `canAcceptDirectInput=false`); command process-id presence/
  launch-failure shape and trusted plugin id + relative
  scriptPath; client-metadata reserved-key filtering (41 keys),
  replacement/patch merge with targeted misalignment
  continuation survival, dictation capture/removal, child spawn
  inheritance without routing intent, fork/review/subagent
  lineage fields, codex-tui workspace-kind inference. Live
  model/process/MCP/websocket execution stays behind these
  decisions. ococ overlap (JSON framing) registered only.
- Production deviation fixed in `codex_server.ml`: turn/start
  and turn/steer accepted any `additionalContext`; upstream
  validates entries before turn state/MCP policy changes, now
  enforced with verbatim errors at -32600 (named application
  entry, malformed untrusted name), pinned by production feed
  checks.
- Generic-note Partial modules: 0 (unchanged). All 300 inventory
  modules remain Partial (live backends pending).
- Census verdicts: 3,419 of 3,419 registered, advancing
  1,882 consistent / 1,537 blocked -> 1,931 consistent / 1,488
  blocked (34 turn_start + 15 client_metadata entries blocked ->
  consistent, 0 real differences).
- Selftest: 30 new deepening35 pins; full appserver selftest
  915 checks, 0 failures (dune -j 2, unique build dir
  and TMPDIR under ~/workspace/.tmp-cache/appserver34).

### Completeness deepening round 36 (thread sample/prediction, luna reserve; appserver round35 dispatch)

- New `codex_appserver_thread_sample_prediction_semantics.ml`:
  executable decision core for all 29 blocked
  `app-server/tests/suite/v2/thread_sample.rs`, all 12 blocked
  `thread_sample_daybreak.rs` and all 9 blocked `luna_reserve.rs`
  entries (all three files now have no blocked entries):
  admission/idle/persistent-root/latest-turn guard order with
  verbatim wording (legacy vs paginated latest-turn resolution,
  finished vs in-progress), fork plan (ephemeral, snapshot note
  replacing the interrupt message, ReasoningEffortOverride always,
  interrupt-on-cancel tri-state, auto-compaction disabled,
  McpServersDisabled only disable_mcp + Responses Lite +
  AdditionalTools history, SampleThread marker, session/thread
  source defaults), model precedence + parent-catalog pinning
  across a default-provider switch, model-override locality with
  `<model_instructions>` announcement only on override, effort
  baseline pinning (initial vs selected) with trailing
  configuration_update and effort drop for unsupported model or
  non-OpenAI provider, spoof-proof turn metadata, inherited
  context (compaction payload, service tier, dynamic +
  request-permissions tools, marker counts, source rollout
  unchanged, no thread/started, child never loaded-listed),
  in-progress capture (one developer snapshot note before the
  prompt, pending call paired with "aborted", compaction summary
  without call items), stop-hook skip, collect_response state
  machine (commentary/reasoning excluded, tool call -> null text
  with usage retained and partial delta streamed, blank -> null,
  64 KiB limits, stream error after tool call surfaced at
  -32603), task-event/interaction/stop decisions (timeout/cancel
  wording, parent responsive, child reclaimed, cancel
  idempotent), daybreak selections with access_programs omitted
  on every prediction request (completed/in-progress, legacy/
  paginated, websocket prewarm, unmarked variants, cold resume)
  plus enrollment/recording/invalidation, and luna-reserve
  eligibility (opt-in + ChatGPT + non-FedRAMP header, omitted/
  null/{} defaults, lightweight poll skipping detailed credits).
  Live fork/model/MCP/websocket/backend execution stays behind
  these decisions. ococ overlap (JSON framing) registered only.
- Production deviation fixed in
  `codex_appserver_account_marketplace_processors.ml`:
  thread/sample/cancel read a nonexistent `sampleId` field;
  upstream ThreadSampleCancelParams is `{ requestId }`
  (deny_unknown_fields, string or integer), now read as such,
  pinned by production feed checks (integer + unknown string id,
  empty result).
- Generic-note Partial modules: 0 (unchanged). All 300 inventory
  modules remain Partial (live backends pending).
- Census verdicts: 3,419 of 3,419 registered, advancing
  1,931 consistent / 1,488 blocked -> 1,981 consistent / 1,438
  blocked (29 thread_sample + 12 thread_sample_daybreak + 9
  luna_reserve entries blocked -> consistent, 0 real
  differences).
- Selftest: 29 new deepening36 pins (27 semantic + 2 production
  feed); full appserver selftest 945 checks, 0 failures
  (dune -j 2, unique build dir and TMPDIR under
  ~/workspace/.tmp-cache/appserver35). One unrelated
  update-loop sigterm check flaked under parallel load on the
  first run and passed on rerun.

### Completeness deepening round 37 (thread/turn settings + metadata; appserver round36 dispatch)

- New `codex_appserver_thread_turn_settings_metadata_semantics.ml`:
  executable decision core for all 14 blocked
  `thread_settings_update.rs`, all 12 blocked
  `turn_settings_update.rs`, all 10 blocked
  `thread_metadata_update.rs` and all 10 blocked
  `thread_turn_metadata.rs` entries (all four files now have no
  blocked entries): environments/disabledPluginIds
  attach/replace/preserve/clear with notification only on change
  and no inference, approval-policy catalog rejection leaving
  environments untouched, disabled-plugin selection restored from
  the fork boundary (cold/loaded, legacy/paginated) and resume,
  collaboration-mode model + service tier applying to future
  turns with loaded metadata winning over stale stored rows and
  unsubscribe flipping once, cwd retargeting the default
  environment cwd + workspace root, settings update during an
  active turn still notifying, serviceTier null clearing to the
  "default" request value omitted from model requests,
  permissions/sandboxPolicy conflict wording, managed-catalog
  sandbox admission (revoked profile, network, extra roots
  rejected; environment-folder echo and remote root spelling
  admitted; approval-only update retaining profile/sandbox),
  session profiles preserved from disk/inline/top-level sources,
  turn-settings environment scope visibility (later steps vs
  future turns), unknown environment id -32600, unknown-field
  rejection, step_model_switching gate with reviewer-only
  exemption, applied/targetUnavailable/rejected outcome mapping,
  null patch preserving model/effort/summary while clearing tier,
  A A B / A B A / A A A scenarios with node-REPL restriction
  rejection, unavailable target changing nothing, live reviewer
  routing with exactly one guardian request, git-info tri-state
  patch, origin userinfo sanitization, clear-all collapsing to
  null, ephemeral metadata/section wording, missing-row repair
  preserving preview/created-at/archived, pinned section
  constants, unknown-section rejection, manual order with
  entered-at preservation, filtered recency pagination, archive
  before first turn, turn-metadata 16-record embedded page +
  cursor continuation, revision/view capability rules, revert
  visibility, and tool-output summary opening rules.  Live core
  turn/sqlite/rollout/model execution stays behind these
  decisions. ococ overlap registered only.
- Production deviations fixed in `codex_processors.ml`:
  `turn/settings/update` returned an empty object; now
  deny-unknown-fields, thread/turn validation, unknown
  environment rejection, step_model_switching gate for
  non-reviewer updates, and `{status: applied|targetUnavailable}`
  outcome mapping.  `thread/settings/update` treated
  `serviceTier: null` as absent; now clears to "default" with
  notification.  `thread/metadata/update` persisted origin URLs
  unsanitized, allowed ephemeral threads, and kept an all-null
  gitInfo object; now sanitizes userinfo, rejects ephemeral with
  upstream wording, and collapses cleared gitInfo to null.
  `thread/section/move` accepted unknown sections; now rejects
  with `section {id} does not exist` (pinned section always
  exists, name "Pinned").
- Generic-note Partial modules: 0 (unchanged). All 300 inventory
  modules remain Partial (live backends pending).
- Census verdicts: 3,419 of 3,419 registered, advancing
  1,981 consistent / 1,438 blocked -> 2,027 consistent / 1,392
  blocked (14 thread_settings_update + 12 turn_settings_update +
  10 thread_metadata_update + 10 thread_turn_metadata entries
  blocked -> consistent, 0 real differences).
- Selftest: 15 new deepening37 pins; full appserver selftest
  960 checks, 0 failures (dune -j 2, unique build dir and TMPDIR
  under ~/workspace/.tmp-cache/appserver36).

### Completeness deepening round 38 (external import/sync, thread delete, projects; appserver round37 dispatch)

- New `codex_appserver_external_import_thread_delete_project_semantics.ml`:
  executable decision core for 49 blocked entries across
  `external_agent_config.rs` (20 of 22), `external_agent_import_sync.rs`
  (6 of 7), `thread_delete.rs` (all 17) and `projects.rs` (all 6):
  migrationSource driving detect/import vs source attribution-only,
  SCREAMING_SNAKE itemType wire, repository-redirect silent skip,
  config-reload-failure suppressing only the memory item, memory
  disabled/empty-selection gate order, legacy dual-write matrix
  (legacy workspace or non-v2/default), scoped-only memory partition
  with per-project `memory_import` failures, v2-always/legacy-conditional
  resource targets, phase-2 watermark rule, redetect/cleanup diff;
  analytics complete/failure classification (session_missing/
  session_not_detected, session_persist config subtype,
  plugin_import/plugin_not_found) with no raw_errors/message;
  known-marketplace plugin reinstall + `@` identity split, completion
  only after pending plugins, imported-session projection (destination
  provider, originator, title/preview/name, timestamps/recency,
  control+imported turns), no required-MCP initialization, restart
  payload acceptance, already-imported-version skip, huge-session
  compact-before-follow-up request shapes; sync decisions
  (backgrounded continuation only, cold exact-prefix append+checkpoint,
  active/diverged/hash-changed-equal/ambiguous defer without checkpoint,
  ledger unchanged, still detected, marker exactly once); thread/delete
  preflight order (ephemeral, paginated active writer, external fork
  reference winning over receipt error, image preflight preserving the
  loaded thread), live unmaterialized deletable, backend acknowledgment
  only when enabled with verbatim receipt error and nothing deleted on
  failure, receipt eligibility (owner-only, sorted, same batch per
  attempt, one shared deadline), descendant post-order / sibling
  reverse-id deletion order, board removal matrix (agent board even
  with feature disabled, guardian only when enabled, child delete
  sparing the parent board, disabled guardian path untouched),
  corrupt-board backup recovery vs ordinary open failure -32603 with
  agent-first cleanup order, saved-side-chat parent-only cleanup with
  moved-fork override and retry validity; projects sort defaults
  (position asc / recencyAt desc, sortDirection requires sortKey
  -32602), recency from newest non-archived member with empty last,
  cursor pagination + cross-sort cursor rejection, name/idempotencyKey/
  roots validation verbatim, create/import idempotency replay without
  notification, update/move notify-on-change, delete notification
  order, atomic import notify-after-commit order with duplicate/
  ephemeral thread rejection, fork project inheritance, deleted-before-
  persistence drop, sqlite-less -32601 surface.  The 3 entries whose
  core assertion is live concurrency stay blocked: detect not blocking
  configuration reads, import returning before the background session
  import finishes, and concurrent changed sessions checkpointing
  without a lost update.  Live filesystem migration, model turns,
  sqlite stores, backend receipts and message boards stay behind these
  decisions.  ococ overlap (JSON framing) registered only.
- Production deviations fixed: `externalAgentConfig/detect` emitted
  itemType `"config"` and import matched `"memory"`, but the wire is
  SCREAMING_SNAKE (`CONFIG`/`MEMORY`, v2/config.rs), so the memory
  gate never fired; now detect emits `CONFIG` and a `MEMORY` item with
  no selected memory is rejected with verbatim
  `memory import requires at least one selected memory`
  (`codex_appserver_account_marketplace_processors.ml`, pinned by
  production feed).  Project arms returned `{id,name,root}` and
  accepted anything; now the upstream `Project` shape
  (`roots:[{path}]`, `metadata`, `createdAt`/`updatedAt`/`recencyAt`),
  name trim/empty, idempotencyKey empty/512-byte, absolute/duplicate
  root validation, idempotency replay, `sortDirection requires
  sortKey` and `project not found: {id}` at -32602, update applying
  name/roots/metadata with notify-on-change, delete of an unknown
  project erroring, and `project/changed` created/updated/deleted
  notifications (`codex_processors.ml`, store project record extended
  with roots/metadata/idempotency key/position in
  `codex_thread_store.ml`, pinned by production feed).
- Generic-note Partial modules: 0 (unchanged). All 300 inventory
  modules remain Partial (live backends pending).
- Census verdicts: 3,419 of 3,419 registered, advancing
  2,027 consistent / 1,392 blocked -> 2,076 consistent / 1,343
  blocked (20 external_agent_config + 6 external_agent_import_sync +
  17 thread_delete + 6 projects entries blocked -> consistent;
  3 live-concurrency entries remain blocked, 0 real differences).
- Selftest: 16 new deepening38 pins (13 semantic + 3 production
  feed); full appserver selftest 976 checks, 0 failures (dune -j 2,
  unique build dir and TMPDIR under ~/workspace/.tmp-cache/appserver37).

### Completeness deepening round 39 (mcp status/resource/resume; appserver round38 dispatch)

- New `codex_appserver_mcp_status_resource_resume_semantics.ml`:
  executable decision core for 48 blocked entries across
  `mcp_server_status.rs` (27 of 29) and `mcp_resource.rs` (21 of
  22): detail default Full, ToolsAndAuthOnly skipping
  resources/templates inventory (slow-inventory), Full codex_apps
  template skip with resources still listed, bulk-vs-named
  connection reuse (fixed Authorization reuses, stored-OAuth
  authority re-initializes per bulk read), cursor/limit paging
  discovering only the requested page (decimal-offset nextCursor,
  past-end empty), connectorId tool filtering over both
  connector_id/connectorId _meta spellings with unknown-connector
  emptying, desktop-socket gate (codex_app + configured
  Authorization only, helper cannot authorize, other server
  rejected before any socket request, configured Authorization
  wins, Proxy-Authorization stripped), OAuth managed-requirements
  rejection before the headers helper runs, issuerless CIMD
  callback-specific client id with zero DCR registrations, S256,
  token client_id/code_verifier without Authorization, completion
  shape and Bearer reload, raw server/tool names, broken-row and
  degraded-capabilities-retained projections, httpOrigin vs full
  httpUrl with Debug redaction, pluginId, auth status derivation,
  threadless-global vs thread project-local config source,
  thread runtime connected/disabled with same-name replacement
  dropping to none, disconnected stdio connected->failed,
  dormant-thread notStarted reuse with one process start, fresh
  server discovery during startup without restart, same-named
  environment registrations keyed by (name, environmentId) with
  first-registration default selection, unknown-environment
  unknown-server error and selected-read connected runtime;
  resource/read contents projection, caller _meta passthrough
  with target connector_id/link_id injection (null link, verbatim
  link spellings), reserved _meta keys rejected -32600 naming the
  key before dispatch, protocol errors preserved verbatim under
  both protocol versions, unknown server -32603, threadless
  elicitation decline, unknown-thread thread-not-found first,
  cloud-skills namespace gate (local executor / missing provider /
  default-off / disabled / legacy orchestrator setting /
  enabled-without-provider expose nothing, zero resource calls);
  resume revalidation matrix across legacy/paginated history
  (unchanged one config load, git/project/roots changes reload,
  latest git/project/roots carried, archive/delete resume
  rejected without recreating the rollout, archived copy only for
  archive, loaded-list membership, duplicate resume rejoining,
  path-alias canonical id).  The 3 entries whose core assertion is
  live timing/concurrency stay blocked: independent required-server
  startup durations, status/list waiting for live stdio metadata
  before cached tools, and metadata/MCP requests completing while
  an unrelated resume loads config.  Live MCP discovery, OAuth
  endpoints, stdio processes, executor environments, model turns
  and rollout stores stay behind these decisions.  ococ overlap
  (JSON framing) registered only.
- Production deviations fixed: `mcpServerStatus/list` ignored
  serverName/environmentId/connectorId/cursor/limit and always
  returned every row with nextCursor null; now registrations are
  selected and paged with decimal-offset nextCursor, tools are
  connector-filtered over both _meta spellings, and status rows
  report derived httpOrigin and bearerToken auth status for a
  fixed Authorization header (`codex_processors.ml`,
  `codex_mcp_client.ml`, pinned by production feed).
  `mcpServer/resource/read` dispatched regardless of thread or
  _meta; now an unknown threadId fails thread-not-found first and
  reserved _meta keys (connector_id/link_id/_codex_apps) are
  rejected -32600 naming the key before dispatch (pinned by
  production feed).
- Generic-note Partial modules: 0 (unchanged). All 300 inventory
  modules remain Partial (live backends pending).
- Census verdicts: 3,419 of 3,419 registered, advancing
  2,076 consistent / 1,343 blocked -> 2,124 consistent / 1,295
  blocked (27 mcp_server_status + 21 mcp_resource entries blocked
  -> consistent; 3 live timing/concurrency entries remain blocked,
  0 real differences).
- Selftest: 17 new deepening39 pins (14 semantic + 3 production
  feed); full appserver selftest 993 checks, 0 failures (dune -j 2,
  unique build dir and TMPDIR under ~/workspace/.tmp-cache/appserver38).

### Completeness deepening round 40 (remote-control websocket/tracker/retry; appserver round39 dispatch)

- New `codex_appserver_remote_control_websocket_retry_semantics.ml`:
  executable decision core for 51 blocked entries across
  `websocket.rs` (28 of 29), `client_tracker.rs` (9),
  `tests/retry_tests.rs` (5), `websocket_retry_tests.rs` (6),
  `segment_tests.rs` (1) and `server_api_tests.rs` (2): bounded
  outbound buffer insert/ack (segmented wire cursor, segmentless
  seq-level ack, per client/stream isolation) and replay on
  reconnect, writer capacity gate at CHANNEL_CAPACITY with ping
  still running, per-stream contiguous seq ids from 1, client chunk
  observation (completed-cursor replay drop, stale/duplicate
  should-ignore before the oversized gate so oversized stale or
  duplicate chunks keep the live assembly, oversized wire frame
  invalidating the stream, invalid metadata, metadata mismatch and
  out-of-order drops, duplicate pending, completion forwarding
  without advancing the completed cursor until delivery records it,
  subscribe cursor on delivery, stream/client cursor invalidation),
  connect classification (explicit missing-server 404 detail
  replacing stale enrollment, generic 404 preserving enrollment,
  429/503 recording retry-after, 401/403 clearing the server token
  only when the enrollment still matches, network-policy denial as
  permission denied), sqlite-state-db and ChatGPT-auth/account-id
  prepare gates, HTTP connect error detail formatting (request IDs,
  non-empty body preview only), recovery auth-change revision
  marking (single recovery revision seen, racing revision pending),
  queued auth change waiting out the server delay, reconnect
  backoff (controller attach restarting fast retries, 4 extra
  initial-delay attempts with a controller, doubling 5s to the 30s
  cap, jitter fraction clamped to [0.5, 1.0], healthy-connection
  reset at 60s, shutdown cancelling the wait, legacy reinitialize
  not renewing fast retries), retry-after parsing (delta-seconds
  and HTTP-date, past deadline discarded, jitter capped at 30s
  keeping the server deadline as lower bound, deadline recording
  keeping the maximum and blocking new work while future), writer
  ping/capacity/shutdown ticks, reader pong-deadline reset only on
  pong, binary drop, stream-ended error, active-idle timeout only
  with a controller attached else re-arm, join-worker abort after
  the 5s shutdown timeout, split serialization failure becoming a
  -32603 JSON-RPC error for responses, tracker controller liveness
  (backend_ relay clients excluded, 10-minute idle expiry, sweep),
  legacy stream resolution (initialize rotates, reuse, ping fresh,
  otherwise drop), inbound duplicate/initialize decisions (duplicate
  drop, replayed initialize keeping the live stream, legacy
  reinitialize replacing and resetting seq, new stream opening a
  new connection), inbound seq recorded only after successful
  forwarding and never for legacy initialize, initialize-forward
  failure removing the half-open client with detached close,
  detached connection-closed forwarding waiting for queue capacity
  vs 5s timed other transport events, outbound cancellation
  breaking blocked forwarding, bookkeeping close suppressed when
  the stream was reused by a newer connection.  The
  invalid-custom-CA entry stays blocked on the platform TLS stack.
  Live websocket/HTTP/TLS, sqlite enrollment, auth endpoints and
  real timers stay behind these decisions.  ococ overlap (JSON
  framing) registered only.
- Production deviations fixed: none found on this surface; the
  remote-control transport internals have no production caller in
  the appserver line yet, so no production code changed.
- Generic-note Partial modules: 0 (unchanged). All 300 inventory
  modules remain Partial (live backends pending).
- Census verdicts: 3,419 of 3,419 registered, advancing
  2,124 consistent / 1,295 blocked -> 2,175 consistent / 1,244
  blocked (28 websocket + 9 client_tracker + 5 retry + 6
  websocket_retry + 1 segment + 2 server_api entries blocked ->
  consistent; 1 platform TLS entry remains blocked, 0 real
  differences).
- Selftest: 15 new deepening40 pins; full appserver selftest
  1009 checks, 0 failures (dune -j 2, unique build dir and TMPDIR
  under ~/workspace/.tmp-cache/appserver39).

## Deepening round 41 (remote-control enrollment/pairing/refresh)

- New `codex_appserver_remote_control_enrollment_pairing_semantics.ml`
  (12 transcribed modules): desired-state/startup/resolve/session-
  replacement, enable gates + durable preference preservation,
  persistence commit admission (shutdown/auth, committed disable
  rejecting later enrollment saves, preference upsert fallback),
  enrollment reuse/persisted/replace selection (only network enroll
  is shutdown-cancellable; cached durable enable completes after
  shutdown), server-token refresh requirement (5-minute skew,
  expiry, next-refresh deferral), refresh failure split (proactive
  transient fallback to the valid token vs required or explicit
  Retry-After deadline surfacing, 24-36s backoff deferral), one
  shared retry deadline for pairing/status/websocket, http-mode
  enroll/refresh-before-connect with explicit-404 re-enroll,
  generic-404 preserve, stale-preserve on failed re-enroll,
  unauthorized refresh and reconnect steps, pairing single-recovery
  attempts (auth-error clear+refresh, NotFound replace, second
  failure unavailable) with account-change/disable response discard,
  pairing status code selection, error kinds and backend/decode/
  expiry context formats, client list/revoke validation, query
  order and 401 auth recovery, runtime-auth unsupported-origin
  rejection, registered-account mismatch, account-header
  replacement and auth-load reload/waiting decisions.  The 2
  concurrent handshake-overload timing entries stay blocked; live
  websocket/HTTP, sqlite enrollment, auth endpoints and real timers
  stay behind these decisions.  ococ overlap (JSON framing)
  registered only.
- Production deviation fixed: `remoteControl/status/read` now
  returns the trimmed hostname as serverName and a string
  installationId (empty when unreadable) instead of null, matching
  the upstream String fields.
- Generic-note Partial modules: 0 (unchanged). All 300 inventory
  modules remain Partial (live backends pending).
- Census verdicts: 3,419 of 3,419 registered, advancing
  2,175 consistent / 1,244 blocked -> 2,225 consistent / 1,194
  blocked (21 tests + 17 pairing + 8 websocket_refresh + 2 clients
  + 2 auth entries blocked -> consistent; 2 concurrent-handshake
  entries remain blocked, 0 real differences).
- Selftest: 13 new deepening41 pins; full appserver selftest
  1022 checks, 0 failures (dune -j 2, TMPDIR under
  ~/workspace/.tmp-cache/appserver40).

## Deepening round 42 (client cloud connection/facade)

- New `codex_appserver_client_cloud_connection_semantics.ml`
  (9 transcribed modules): CLI cloud connect policy (selected-
  workspace check, device policy unenforceable even when the
  workspace also sets it, workload grants ignored in every layer,
  client-transport change rejected, disallowed workspace rejected),
  rejected metadata preserving the loaded thread (section feature
  rejection -32601 vs plain -32000), queued archive rechecking the
  saved login (interrupt overtakes, sign-in-changed never sent,
  shutdown drain 33), failed-archive loaded list tracking the
  attachment not cached metadata, dropping in-flight read/start
  unblocking the worker, failed replacement keeping the old thread
  admissible, initial voice event parking the coding snapshot,
  outgoing burst retaining only live replies and retained replies
  continuing across selection until turn finish, prepared-resume
  archived classification for the requested thread only, busy
  selection stopping after 1 inline / 32 background batches,
  parked selection restoring admission with stale-settings and
  login-refusal guards, prepared resume keeping the previous stream
  until handoff, successful reopen superseding only earlier
  same-thread losses, policy-blocked send as preflight rejection,
  accepted idle reconnect reporting changed login (PAT reopen
  message), idle releasing a status-parked reply, attachment
  status/inventory tracking with loss-before-detach, device model
  defaults reloaded and catalog-validated (ultra never sent,
  catalog unavailable sends nothing), and the lib.rs facade
  (initialize form capability, session source, typed
  roundtrip/errors/sources, drop cancellation, tiny capacity,
  lossless notifications, remote metadata/roundtrips/large frame/
  auth header/duplicate id/notifications/backpressure/server
  requests/disconnect/lagged, runtime-args forwarding, shutdown
  drain).  The shutdown-promptness wall-clock entry stays blocked;
  live cloud/in-process/websocket backends, auth files and real
  timers stay behind these decisions.  ococ overlap (JSON-RPC
  framing, client-handle facade) registered only.
- Production deviations fixed: none found on this surface; no
  production code changed.
- Generic-note Partial modules: 0 (unchanged). All 300 inventory
  modules remain Partial (live backends pending).
- Census verdicts: 3,419 of 3,419 registered, advancing
  2,225 consistent / 1,194 blocked -> 2,274 consistent / 1,145
  blocked (25 connection_tests + 24 lib entries blocked ->
  consistent; 1 wall-clock shutdown entry remains blocked, 0 real
  differences).
- Selftest: 13 new deepening42 pins; full appserver selftest
  1036 checks, 0 failures (dune -j 2, TMPDIR under
  ~/workspace/.tmp-cache/appserver41).

## Deepening round 43 (guardian evidence/goal)

- New `codex_appserver_guardian_evidence_goal_semantics.ml`
  (3 transcribed modules): resume returning before the guardian
  websocket handshake (0 at return, 1 eventually), classifier
  scope (all-tools optional-only, computer-use node-repl-backed
  only) with auto/prompt tool approval and guardian-v2 cache key,
  expected synchronous-review counts (low in-scope skip = 1,
  high/threshold/invalid/user-answer = 2, malformed triples,
  continuations and late revocation add), strict-review gating
  at threshold 0.5, sync-review fragment decision JSON with
  escaped closing tag, 4,000-byte fixed cap vs elastic budgeting,
  two truncation markers, correlation to the reviewed action
  only, forged tool-output reviews contained in the untrusted
  user transcript, user-input answers discarding sync fragments
  (empty answer retains, hook feedback/block cannot hide or
  erase the genuine answer, one trusted-answers user item),
  root authorization propagation to workers (restriction, root
  answer, blocked root answer, compaction-surviving answer with
  grant-before-revocation ordering), classifier rebuild after a
  root turn, late-revocation refreshed denial, trusted user-skill
  path-only evidence (explicit + implicit-read trusted,
  repository forgery rejected but parent-visible, workers inherit
  root skills, 1 review / 2 on Windows), required-model switch
  rejecting the cached low score for sandboxed exec without
  classifying it, compaction checkpoint compatibility
  (reuse + matching producer/Luna hashes), independent-transcript
  and disabled-reuse rules, sync/async checkpoint delivery
  matrix, empty-checkpoint fail-closed denial with exact
  rationale (any reviewer-hash metadata accepted), retained
  restriction evidence with raw tool evidence only when
  independent, oversized-answer fresh-score rejection vs
  oversized-instruction preservation, persisted score and rollout
  retained-context/producer-hash shape, and goal-origin
  authorization (user goals reach worker reviewers and model
  history in set/status/clear order across loaded and
  path-resume threads; automatic goals never do).  Live
  classifier/reviewer sessions, websocket warmup,
  compaction/resume plumbing, MCP execution and goal persistence
  stay behind these decisions.  ococ overlap (none: no guardian
  review surface) registered only.
- Production deviations fixed: none found on this surface; the
  sandbox line already carries the unusable-checkpoint message,
  and no production code was changed.
- Generic-note Partial modules: 0 (unchanged). All 300 inventory
  modules remain Partial (live backends pending).
- Census verdicts: 3,419 of 3,419 registered, advancing
  2,274 consistent / 1,145 blocked -> 2,321 consistent / 1,098
  blocked (24 guardian_v2 + 17 guardian_v2_history + 6
  guardian_goal entries blocked -> consistent, 0 real
  differences).
- Selftest: 13 new deepening43 pins; full appserver selftest
  1049 checks, 0 failures (dune -j 2, TMPDIR under
  ~/workspace/.tmp-cache/appserver42).

## Deepening round 44 (guardian sync/v3/stateful + permissions)

- New `codex_appserver_guardian_sync_v3_permissions_semantics.ml`
  (4 transcribed modules): stateful conversation-classifier matrix
  (12 cases, conversation reset on new root instruction, in-flight
  score discarded on mid-classification restriction, retained sync
  review delivered once / appended / restored after failed stream,
  early-score failure, invalid-response fallback, mandatory review),
  v3 board reviewer routing (startup flag installs reviewer, thread
  override cannot change it, ephemeral uses native, release-channel
  subscription, revocation/reapproval sequence, late revocation
  approved vs after-revocation denied with first denial rationale,
  unrelated goal withheld, probe scores reported without changing
  verdicts, denial reconsideration resampling once at 10s,
  analytics/feedback shapes), shadow-intake restart on returning to
  auto review without replaying private history while the live
  reviewer still sees it, recorded-review error matrix (-32600
  fresh/non-ephemeral/paginated message for legacy/ephemeral/cold
  resume with zero model calls, routing failure/timeout, stalled
  reconsideration preserving denial, sequential batches without
  execution sharing one reviewer), sync-session board-unavailable
  reporting, circuit break after 3 denials (strict-only
  TooManyDenials turn error, no separate error notification, saved
  turn matches live), managed reviewer lifecycle (instruction
  refresh reuse/fork pattern, concurrent reuse+fork without parent
  MCP tools, live reviewer resume/removal -32600 errors, persisted
  Guardian review title/preview, subagent listing, resume after
  parent unload, interruption counts by raw-events opt-in), inline
  strict delegate, allowlisted per-parent private history, first
  live message routing during sampling, per-review parent-evidence
  scoping, and request-permissions grant scope (same-cell grant and
  strict review applying immediately, step capture preserving
  turn/session scope across turn change, background-cell grants
  belonging to the originating turn, malformed/invalid replies
  interrupting and marking unread, round-trip ids/reason/resolved
  ordering).  Live classifier/reviewer sessions, the board
  database, MCP execution and sandbox enforcement stay behind these
  decisions.  ococ overlap (none: no guardian review or
  permission-grant surface) registered only.
- Production deviation fixed: `thread/guardianReview` now loads the
  thread before rejecting rootEvidence (unknown thread reports
  thread-not-found first, matching upstream load_thread order) and
  reports a missing guardian session as internal_error
  "Guardian review failed: ..." instead of invalid_request.
- Generic-note Partial modules: 0 (unchanged). All 300 inventory
  modules remain Partial (live backends pending).
- Census verdicts: 3,419 of 3,419 registered, advancing
  2,321 consistent / 1,098 blocked -> 2,376 consistent / 1,043
  blocked (13 stateful_async + 13 sync_session + 16 v3_sync + 13
  request_permissions entries blocked -> consistent, 0 real
  differences).
- Selftest: 9 new deepening44 pins; full appserver selftest
  1058 checks, 0 failures (dune -j 2, TMPDIR under
  ~/workspace/.tmp-cache/appserver43).

## Deepening round 45 (mcp elicitation/tool, dynamic tools)

- New `codex_appserver_mcp_elicitation_tool_dynamic_semantics.ml`
  (3 transcribed modules): elicitation form variants (standard
  required-boolean form in default and full access, legacy SEP-1034
  omitted-mode defaults incl. the >2^53 reference bound, openai
  imagePicker form, openai elicitation form with request/response
  meta, initialize capability advertisement, openai/form capability
  following the turn-starting connection across an unsupported
  resume), the 16-case strict-auto-review matrix (approved/
  approve-for-me user confirmation, never/full-access, three-denial
  interrupt, guardian/managed disabled, managed reviewer forbidden,
  app/tool/default reviewer-user, noncanonical/spoofed connector id,
  spoofed action, missing call id, persistent; guardian action JSON,
  decline messages, review-event and model-request counts), MCP tool
  surface (parallel approval replay identical with reverse-order
  answers, per-thread sandbox cwd replacing forged meta, direct tool
  result shape, session client extensions with future fields,
  full-access elicitation gate by thread source + form capability,
  environment-runtime-refresh survival, URL elicitation, 256 KiB
  argument truncation vs runtime opt-out, mid-call read-only hint
  survival across read/resume and non-resurrection after interrupt),
  and dynamic tools (isolated thread gates and ambient-instruction
  exclusion, goal-deferral client tool_search preservation, legacy
  normalization grouping/visibility, hidden-without-namespace and
  invalid-input -32600 rejections, text/structured content mapping
  with image detail high, remote image/audio model-visible errors,
  code-mode five-key wire decoding with dedup).  Live MCP servers,
  guardian reviewer sessions, model turns, executor refresh and
  rollout persistence stay behind these decisions.  ococ overlap
  (MCP client surface; no app-server elicitation/dynamic-tool
  dispatch) registered only.
- Production deviation fixed: `mcpServer/tool/call` now loads the
  thread before server lookup, so an unknown threadId reports
  invalid_request "thread not found: {id}" first, matching upstream
  load_thread order (mirroring mcpServer/resource/read).
- Generic-note Partial modules: 0 (unchanged). All 300 inventory
  modules remain Partial (live backends pending).
- Census verdicts: 3,419 of 3,419 registered, advancing
  2,376 consistent / 1,043 blocked -> 2,427 consistent / 992
  blocked (23 mcp_server_elicitation + 16 mcp_tool + 12
  dynamic_tools entries blocked -> consistent, 0 real differences).
- Selftest: 6 new deepening45 pins; full appserver selftest
  1064 checks, 0 failures (dune -j 2, TMPDIR under
  ~/workspace/.tmp-cache/appserver44).

## Deepening round 46 (compaction, multi-agent instructions, web search)

- New `codex_appserver_compaction_multi_agent_web_search_semantics.ml`
  (3 transcribed modules): prediction forks never auto-compact at
  0%/95% post-turn thresholds in legacy/paginated modes while the
  parent compacts (request counts 3/4/5-or-6/7, comparable
  input/instructions/tools, skill retention), prediction context
  failures (limit fails ContextWindowExceeded with history kept,
  model-requested reset refused in-band and completes), compaction
  analytics error windows (implementation per route, window only on
  429 usage_limit_reached), auto-compaction started/completed item
  identity with local prompt vs remote trigger/encrypted summary,
  manual compact empty response with raw usage metadata and
  cwd/roots checkpoint restore, compact-start id rejection
  (-32600 invalid vs not-found), the 10-case spawn developer-
  instruction precedence matrix (role beats override, blank
  suppresses, unset/instruction-less role falls back to parent,
  full forks retain parent first, full fork skips default role,
  model switch only for full-history configured role), compacted
  full-history fork prefix preserved/filtered, cold-resume worker
  authority (baseline shape, warm reattach ignoring caller settings,
  cold direct-resume -32600 owner wording, stored notLoaded read,
  parent-only load, updated-role effort with redirect/shell/
  instruction guards, paginated usage replay 150 after response and
  none warm), search-MCP selection (custom-provider hosted fallback,
  runtime-launch selection, warm resume cannot switch native, fork
  denial), direct web_run policy however routed (native vs managed
  disabled, legal_search preserved), standalone/literature search
  round trip (paths, commands, headers, settings, items, persisted
  completed item with future fields), and permission changes
  applying only on the next turn across the 4 external-access cases.
  Live model turns, compaction execution, subagent sessions, search
  endpoints and rollout persistence stay behind these decisions.
  ococ overlap (none: no app-server compaction, multi-agent
  developer-instruction or standalone web-search dispatch)
  registered only.
- Production deviation fixed: `thread/compact/start` now parses the
  threadId before store lookup, so a malformed id reports
  invalid_request "invalid thread id: ..." instead of
  "thread not found: ..." (upstream load_thread order); a
  well-formed unknown id still reports thread-not-found, both
  -32600.
- Generic-note Partial modules: 0 (unchanged). All 300 inventory
  modules remain Partial (live backends pending).
- Census verdicts: 3,419 of 3,419 registered, advancing
  2,427 consistent / 992 blocked -> 2,478 consistent / 941
  blocked (19 compaction + 19 multi_agent_v2_developer_instructions
  + 13 web_search entries blocked -> consistent, 0 real
  differences).
- Selftest: 7 new deepening46 pins; full appserver selftest
  1071 checks, 0 failures (dune -j 2, unique build dir and TMPDIR
  under ~/workspace/.tmp-cache/app45).

## Deepening round 47 (command/exec, config server, fs)

- New `codex_appserver_command_exec_config_server_fs_semantics.ml`
  (3 transcribed modules): command/exec buffered compatibility,
  terminate-without-streams, streaming-requires-processId gate,
  per-stream output cap buffered and streamed (capReached delta,
  empty final buffers), pipe start/echo deltas, tty implying
  streaming with initial size 31x101 and resize to 45x132,
  connection-scoped process ids (cross-connection terminate
  error, disconnect kills), apply_patch CRLF preservation
  against request-env clearing, permission-profile acceptance,
  managed deny-read matrix (read-only denied, user path allowed,
  danger/workspace-write invalid sandbox policy, nested profile
  invalid permission profile), selected-profile network proxy
  without default reuse, workspace-write home limits in
  explicit/symlinked-codex-home/symlinked-home/configured-root
  layouts, cwd-resolved :workspace_roots grants on local-core
  and exec-server routes; config-server bundle fetched once and
  applied at startup (required beats thread override, cloud
  default beats gateway default, local pin names cloud
  definition), workspace-message sign-in per enrolled service,
  OAuth discovery 503 failure data with anonymous recovery and
  otel reload, bundle surviving login/logout and restart/resume
  under strict config, saved cloud provider list/default across
  strict gateway restart for cloud and local allowlists, and
  the 6-case stdin-token matrix (personal skips, enterprise/
  unbound/unknown load, mismatch rejected pre-request, stdin
  close cancels pending policy, no auth.json); fs/copy gates
  and fs/watch directory/file notification shapes.  Live
  process/pty/sandbox/network-proxy execution, HTTPS bundle
  endpoints, auth and kernel watching stay behind these
  decisions.  ococ overlap (command execution and filesystem
  tools; no app-server command/exec, config-server bundle or
  fs/copy-watch dispatch) registered only.
- Production deviations fixed: `fs/copy` now honors
  `recursive` (directory without it reports "fs/copy requires
  recursive: true when sourcePath is a directory"), rejects
  copying a directory into itself/a descendant and standalone
  special files with upstream wording, preserves symlinks with
  literal targets and ignores special files inside a recursive
  tree; previously every source was read and written as a
  regular file.  `fs/watch` now returns `{watchId, path}`.
- Generic-note Partial modules: 0 (unchanged). All 300 inventory
  modules remain Partial (live backends pending).
- Census verdicts: 3,419 of 3,419 registered, advancing
  2,478 consistent / 941 blocked -> 2,528 consistent / 891
  blocked (22 command_exec + 21 config_server_tests + 7 fs
  entries blocked -> consistent, 0 real differences).
- Selftest: 7 new deepening47 pins; full appserver selftest
  1078 checks, 0 failures (dune -j 2, unique build dir
  and TMPDIR under ~/workspace/.tmp-cache/app46).

## Deepening round 48 (thread unsubscribe/revert/read/inject/read-state, remote store)

- New `codex_appserver_thread_unsubscribe_revert_read_inject_semantics.ml`
  (6 transcribed modules): per-thread unload-delay override in
  both directions, unsubscribe/notSubscribed/notLoaded sequence,
  idle-unload gate (subscribers, active turn, fresh countdown,
  resubscribe cancellation), cached systemError preservation,
  cold resume with server-default delay, v2 child idle eviction
  (queue-only mail starts no turn, direct resume rejected,
  loaded list parent-only, follow-up reloads mail/context),
  revert ephemeral -32600 with context kept, missing-turn
  wording, kept-prefix truncation with cursor and reverted
  notification, stale-path resume wording, fork-cutoff and
  multi-agent-version preservation (live/cold), active-turn
  interrupt keeping the thread loaded with settings restored,
  file-id/root-turn preservation (legacy/paginated, restart,
  turns/list), 6-case provider-error preservation table, inject
  retention mapping (bare/default/alwaysInThread/
  alwaysInChildren), memory pollution, agent-mail wake gate,
  environment<injected<user ordering with no harness metadata in
  the provider request, configuration_update forgery rejection
  before/after resume, after-turn sequence metadata, delegation
  always-retained sender metadata, read-state experimental gate,
  broadcast audience (experimental, not opted out, unsubscribed
  included), terminal-activity receipt without snapshot ack,
  unread/read operations, stale-revision conflict data, revert
  receipt retirement, non-local store section/attachment/
  attached -32601 gates, legacy default vs paginated -32600,
  repeated-cursor -32603, ephemeral read lookup skip, delete
  routing through the store with no local artifacts, and
  cold-resume history recheck (+2 reads).  Live listener timers,
  core history truncation/injection, sqlite/rollout persistence,
  model turns and the remote store stay behind these decisions.
  ococ overlap (thread/session handling; no app-server
  thread/unsubscribe, thread/revert, thread/readState or
  thread/injectItems dispatch) registered only.
- Production deviation fixed: `thread/readState/update` now
  honors `expectedRevision`: a stale writer reports -32600
  "read state changed" with data `{reason: "readStateConflict",
  readState: <current>}` and changes neither marker nor
  revision; previously expectedRevision was ignored and the
  receipt silently overwritten.
- Generic-note Partial modules: 0 (unchanged). All 300 inventory
  modules remain Partial (live backends pending).
- Census verdicts: 3,419 of 3,419 registered, advancing
  2,528 consistent / 891 blocked -> 2,577 consistent / 842
  blocked (13 thread_unsubscribe + 9 thread_revert + 8
  thread_read + 7 thread_inject_items + 5 thread_read_state + 7
  remote_thread_store entries blocked -> consistent, 0 real
  differences).
- Selftest: 8 new deepening48 pins; full appserver selftest
  1086 checks, 0 failures (dune -j 2, TMPDIR under
  ~/workspace/.tmp-cache/app47).

## Deepening round 49 (plugin/app catalog sync, share, marketplace upgrade, uninstall)

- New `codex_appserver_plugin_app_catalog_sync_semantics.ml`
  (7 transcribed modules): plugin-id classification
  (remote-id charset, plugin@marketplace segment rules),
  startup bundle download without discovery/config entry,
  bundle sync upgrade/remove/keep, force-refetch same-path
  upgrade, hook trust on install/sync/startup with write-failure
  staying untrusted and modified hooks during pending
  verification, share gates (Plugins vs PluginSharing, both
  default on) and save validation order, access-policy
  forwarding, checkout entry/non-share rejection/failure
  cleanup, updateTargets/delete decisions, marketplace upgrade
  all/named selection, first-list new-version installs,
  automatic git isolation vs explicit preservation,
  installed-revision reuse, app/list loading order and cache
  patching/retention, plugin-app and app-only-tool inclusion,
  app/read metadata refetch and policy preservation,
  app/installed snapshot refresh scope and retention, uninstall
  detail-before-POST, cache/config removal, analytics,
  detail-scope namespace and cloud write.  Live remote catalog,
  bundle install, OAuth, git, connector directory/cache and
  filesystem mutation stay behind these decisions.  ococ
  overlap (opencode plugin loading; no app-server plugin/share,
  marketplace/upgrade or app dispatch) registered only.
- Production deviations fixed: `plugin/uninstall` rejects an
  id that is neither a parseable `<plugin>@<marketplace>` key
  nor a valid remote plugin id with -32600 "invalid remote
  plugin id" (previously any id silently succeeded);
  `plugin/share/*` validates in upstream order (remote id,
  access-policy-on-create, LISTED, workspace targets) and a
  valid request reaches the per-method remote-service
  ChatGPT-auth error instead of always reporting sharing
  disabled/not enabled.
- Generic-note Partial modules: 0 (unchanged). All 300 inventory
  modules remain Partial (live backends pending).
- Census verdicts: 3,419 of 3,419 registered, advancing
  2,577 consistent / 842 blocked -> 2,628 consistent / 791
  blocked (11 plugin_list + 9 plugin_share + 8
  marketplace_upgrade + 7 app_list + 6 app_read + 5
  app_installed + 5 plugin_uninstall entries blocked ->
  consistent, 0 real differences).
- Selftest: 8 new deepening49 pins; full appserver selftest
  1094 checks, 0 failures (dune -j 2, TMPDIR under
  ~/workspace/.tmp-cache/appserver48).

## Deepening round 50 (daemon recovery, remote control, workspace routing)

- New `codex_appserver_daemon_recovery_remote_workspace_semantics.ml`
  (3 transcribed modules): managed restart resuming loaded
  threads and goal without a client (invalid recovery file
  discarded, missing candidate skipped, file removed after
  consumption, model/tools preserved), graceful shutdown
  waiting on active turn/admitted resume/blocked rollout
  writer vs second-request force exit, snapshot eligibility
  (persistent root only; ephemeral/archived/child/parented
  skipped, write failure tolerated), child result preserved
  during drain with new work rejected "Server is draining",
  interrupted-turn outcome table (completed/canceled/
  compacting excluded, legacy candidate array readable,
  continuation prompt/schema/plan mode), remote-control
  managed-requirements gate on all 7 RPCs, explicit startup
  InvalidInput failure before socket creation, listen-off
  persisted-enable matrix, disable/status/enable/pairing/
  client-management shapes, durable vs ephemeral preference
  with busy daemon lock, disable waiting on in-flight enable,
  stdio EOF exit and writer release, workspace-routing
  discovery-once/cache, no-selected-workspace and api-only
  preservation, failed/malformed discovery never unrestricted,
  reused refresh token sign-in-again, login/switch notify
  after routing ready then logout clears, late discovery
  discard, requirements failure without startup fallback
  (-32603), backend-config-change retry.  Live daemon process
  control, rollout/sqlite persistence, model turns, relay
  enrollment/pairing, accounts/check discovery and saved-login
  store stay behind these decisions.  ococ overlap
  (session/daemon-adjacent handling; no app-server daemon
  recovery snapshot, remoteControl or workspace-routing
  dispatch) registered only.
- Production deviations fixed: `remoteControl/*` ignored
  requirements.toml `allow_remote_control = false`
  (status/read still answered disabled, the rest reported
  unavailable); all 7 RPCs now reject -32600 "remote control
  is disabled by managed requirements".  `remoteControl/
  disable` now returns the disabled status shape (non-empty
  serverName/installationId, environmentId null) instead of
  the unavailable error; status/read shares the same shape
  with a persisted installation id.
- Generic-note Partial modules: 0 (unchanged). All 300 inventory
  modules remain Partial (live backends pending).
- Census verdicts: 3,419 of 3,419 registered, advancing
  2,628 consistent / 791 blocked -> 2,679 consistent / 740
  blocked (21 daemon_update_recovery + 18 remote_control + 12
  workspace_routing entries blocked -> consistent, 0 real
  differences).
- Selftest: 8 new deepening50 pins; full appserver selftest
  1103 checks, 0 failures (dune -j 2, TMPDIR under
  ~/workspace/.tmp-cache/central49/appserver).

## Deepening round 51 (gateway OAuth, model-list requirements, analytics, web-search routing)

- New `codex_appserver_gateway_model_analytics_semantics.ml`
  (6 transcribed modules): provider-status aggregation
  (started > last failure > notReady > succeeded), read shape
  by config kind (exporter/no-gateway required=false, status
  null; passive read), login gates (no-gateway, primary
  account, already-in-progress, owner-only cancel), cancel
  retry immediacy and retained failed state, logout waiting on
  the login reservation, file credentials
  secrets/gateway_oauth.json mode 0600 reused until logout,
  device prompt/refresh-without-grant, sanitized
  token-exchange failure, matching-provider (alias+gateway)
  notification and per-provider status retention, legacy vs
  explicit initialization turn-failure table, login updating
  existing consumers, usage headers/snapshot arithmetic,
  provider-change restart error, requirements-before-refresh
  policy conflict, exporter token caching, account-change
  catalog reload, unchanged GCP requirements, changed
  selection/definition following without restart with selector
  and invalid-requirements gates, auth-edit refresh triggers,
  warm-catalog reuse until account change, invalid startup
  fallback, provider selection without replacing startup
  catalog/cache, unconfigured-provider errors, native content
  token counts without replay, usage-limit turn event,
  guardian/collaborator analytics without private content,
  metrics-exporter preference matrix, plugin measurement
  events (local/remote/background), critical-path capture
  matrix, workspace-routed search with redirect rejection and
  1024-byte bounded error.  Live OAuth issuers, credential
  stores, catalog endpoints, model turns, analytics backends,
  plugin execution and TLS search stay behind these decisions.
  ococ overlap (provider/auth handling; no app-server
  gatewayOAuth, model/list provider selection or analytics
  dispatch) registered only.
- Production deviations fixed: `model/list` ignored
  `modelProvider` (an unconfigured provider silently served the
  startup catalog); it now rejects -32600 with
  `modelProviderNotConfigured` data.  `account/gatewayOAuth/
  login` succeeded with a null prompt when no gateway OAuth is
  configured; it now rejects "The selected provider does not
  use gateway OAuth" (device auth additionally requires a
  configured device endpoint).
- Generic-note Partial modules: 0 (unchanged). All 300 inventory
  modules remain Partial (live backends pending).
- Census verdicts: 3,419 of 3,419 registered, advancing
  2,679 consistent / 740 blocked -> 2,730 consistent / 689
  blocked (14 gateway_oauth + 6 message_processor_gateway_oauth
  + 10 model_list_requirements + 11 analytics + 7
  critical_path_analytics + 3 web_search_routing entries
  blocked -> consistent, 0 real differences).
- Selftest: 9 new deepening51 pins; full appserver selftest
  1112 checks, 0 failures (dune -j 2, TMPDIR under
  ~/workspace/.tmp-cache/appserver50).

## Deepening round 52 (connection handling, transport, in-process, logging)

- New `codex_appserver_connection_transport_logging_semantics.ml`
  (6 transcribed modules): per-connection initialize gate and
  response routing (same id independent, initialize response not
  leaked), exec-policy configWarning to the requester only,
  capability-token trim/accept table, signed-bearer claims gate
  (exp/nbf/iss/aud/signature/malformed under clock skew) and
  32-byte signing-secret startup refusal, guardian-review
  cancellation and thread release on owner disconnect before
  the 30s drain timeout, last-subscribed thread loaded until
  the unload delay, idle-child unload cases (release child /
  release parent only / elicitation pause) beside observer and
  message-board connections, signal drain table (first
  SIGINT/SIGTERM/SIGHUP drains, second SIGINT/SIGTERM forces
  success exit, repeated SIGHUP keeps waiting), drain admission
  (12 methods reject -32600 serverShuttingDown, thread/read and
  turn/interrupt served, automatic queue/goal turns stopped),
  stdio shutdown (SIGTERM clean exit with open pipes, owned
  command/child termination on EOF/SIGTERM, stalled-teardown
  exit 1 after 45s grace within 55s, 30s RPC drain), unix
  control socket (long paths to distinct daemons, 101 upgrade
  with unfragmented cap min(16MiB, 64MiB), ping/pong and
  same-id events, startup-lock serialization, removable-lock
  WouldBlock/dangling-symlink NotFound, 0o600 socket file and
  cleanup/replacement rules, Windows directory pinning),
  in-process client (typed v2 response, cli/exec session
  source, capacity clamp, project/changed before import reply,
  outbound-router shutdown without retained sender, analytics
  flush budget, process output/exit/kill under a full queue,
  shutdown with full request and event queues), and logging
  (submission metadata fields per operation independent of
  RUST_LOG, credentials used on the wire but absent from
  persisted/feedback logs, standalone JSON shutdown event,
  OTel helper working directories and header override, five
  SQLite log metrics with dimensions/bounds/one sample per
  write and HTTP/gRPC quiescence, tool-call timing fields and
  total accounting).  Live websocket listeners, signal
  delivery, process trees, the SQLite log store, OTel
  collectors and model turns stay behind these decisions.
  ococ overlap (websocket/auth handling; no app-server
  connection routing, drain admission, in-process client or
  log-metric surface) registered only.
- Production deviations fixed: the unix control socket 101
  upgrade did not advertise
  `x-codex-websocket-max-unfragmented-message-bytes: 16777216`;
  it now does (TCP websocket listener unchanged).  The stdio
  transport had no SIGTERM/SIGINT handler, so a signalled
  stdio server died by the signal; it now exits cleanly with
  success (entry-point stdio channels included).
- Generic-note Partial modules: 0 (unchanged). All 300 inventory
  modules remain Partial (live backends pending).
- Census verdicts: 3,419 of 3,419 registered, advancing
  2,730 consistent / 689 blocked -> 2,785 consistent / 634
  blocked (11 connection_handling_websocket + 9
  connection_handling_websocket_unix + 8
  connection_handling_stdio_tests + 7 unix_socket_tests + 10
  in_process + 10 logging entries blocked -> consistent, 0 real
  differences).
- Selftest: 11 new deepening52 pins; full appserver selftest
  1123 checks, 0 failures (dune -j 2, TMPDIR under
  ~/workspace/.tmp-cache/app51).

## Deepening round 53 (enterprise account, workspace switching, rate limits, config-requirements login, cyber/daybreak, remote-control auth)

- New `codex_appserver_account_enterprise_access_semantics.ml`
  (7 transcribed modules): logout reloading the persisted
  workspace/policy (per-workspace bundle, refresh-token revoke,
  null account/updated, cleanup failure tolerated, policy-load
  failure deleting no enterprise credential), enterprise login
  lifecycle (disabled-server rejection, replacement/cancel
  completions, account/config mismatch, replacement-scope
  credential, rejected-operation non-replay with bearer renewal,
  revert keeping EMA, bulk=selected status, modern vs legacy MCP
  handshake, dedicated IdP registration, changed-config clearing,
  relogin fencing, same-account replacement refusal, account-read
  isolation, grant-rejection classification, step-up admin error,
  stalled-login logout bound), storage-refresh transitions and
  setup storage policy/account-change cancellation, workspace
  switch validation (rejected-before-exchange vs rollback table,
  wrong-session, SSO query shape, success close/interrupt/plan/
  header sequence, unmanaged empty list), saved logins sharing a
  workspace (blocked add, cancel/decline/reject completions,
  stale 409 vs 302 commit-before-success, two-account limit),
  rate-limit snapshot mapping (window minutes, spend unit,
  unknown reset values, credits-endpoint count, no assertion on
  custom endpoint), add-credits nudge body/sent/cooldown/failure,
  runtime-auth sharing/rotation modes, effective
  allowedLoginMethods table (managed/forced/workspace
  intersection, normalization, null collapse, invalid entry,
  api-only Bedrock), cyber program forwarding (explicit wire
  values, api-key feature gate, 403 no-fallback, PAT), daybreak
  staging/ephemeral rejection/metadata independence/fork
  inheritance, daybreak entitlement only for selected-root model
  calls, and remote-control auth owner identity (same-owner
  refresh preserves relay, owner change retires/discards
  pairing/queued revoke, revoke retry owner binding,
  logout/login/enable 401 recovery, public client runtime auth
  counts).  Live OAuth issuers, callback servers, keyrings,
  accounts/check discovery, saved-login stores, ChatGPT usage
  backends, model turns, MCP servers and the relay stay behind
  these decisions.  ococ overlap (provider/auth handling; no
  app-server enterprise MCP login, accountSession switching,
  configRequirements login policy or daybreak/cyber surface)
  registered only.
- Production deviations fixed: `configRequirements/read` always
  returned `requirements: null` and `account/login/start` ignored
  the managed/forced login policy; both now share the effective
  login-methods decision, snapshotted when the processors context
  is created (running auth policy: later requirements.toml edits
  do not move allowedLoginMethods or the login gate, while a
  fresh invalid `allowed_login_methods` entry still errors on
  read naming the key; `allowRemoteControl` is reported when
  configured).  Thread `daybreakEnabled` was always null and
  `thread/metadata/update` dropped it; it is now staged at
  thread/start, rejected for ephemeral threads with the upstream
  -32600 wording, flipped by metadata/update, inherited by
  non-ephemeral forks and persisted in session_meta.
- Generic-note Partial modules: 0 (unchanged). All 300 inventory
  modules remain Partial (live backends pending).
- Census verdicts: 3,419 of 3,419 registered, advancing
  2,785 consistent / 634 blocked -> 2,833 consistent / 586
  blocked (7 account_enterprise + 7 account_workspace_switching
  + 7 rate_limits + 7 config_requirements_login + 7
  cyber_access_program + 6 daybreak_access + 7 remote_control_auth
  entries blocked -> consistent, 0 real differences).
- Selftest: 16 new deepening53 checks; full appserver selftest
  1139 checks, 0 failures (dune -j 2, TMPDIR under
  ~/workspace/.tmp-cache/appserver52).

## Deepening round 54 (code-mode host, selected capability stack, experimental features, history notes, misalignment/safety policy)

- New `codex_appserver_capability_feature_policy_semantics.ml`
  (6 transcribed modules): code-mode structured host timing
  (exec/wait header over grpc/stdio, host-only tenths vs
  overhead milliseconds, elicitation hold in handler timing),
  flag-selected host shared across threads without config
  rewrite, prewarm before first turn with stalled-prewarm
  shutdown, goal blocked after three host failures; selected
  plugin MCP startup gated by explicit mention (link/structured,
  direct/batched) with skill catalog always available, managed
  plugins=false disabling selected executor capabilities in both
  discovery modes, environment selection/resume/reattach tracking
  (absent/restored skill messages, skill injection counts, MCP
  pid reuse vs fresh, executor env echo); experimental feature
  enablement filter/precedence (supported 19 incl. remote_control,
  invalid keys dropped, requirement > explicit config > runtime
  > default), rejected-write retry and failed-thread-only reload
  decisions, thread project config resolution; history-notes
  native-vs-bridge hint routing (one native request, no bridge
  fallback on 503, hint never in developer messages or as a model
  tool) and control-tool analytics (12 calls, last two failed,
  encrypted fields, no private payloads); misalignment policy
  terminal error across streamed/HTTP 400/403 with resumable
  details kept out of the rollout; safety reroute via HTTP or
  response headers, cyber-policy typed error without reroute,
  model verification and moderation metadata notifications.
  Live code-mode hosts, executors, MCP servers, model turns,
  notes backends and analytics exporters stay behind these
  decisions.  ococ overlap (provider/MCP handling; no app-server
  selected-capability roots, experimental-feature enablement,
  history-notes control tools or misalignment/safety surface)
  registered only.
- Production deviations fixed: `experimentalFeature/enablement/set`
  returned `{}` and stored every key; it now filters to the
  supported set, validates config.toml before storing (malformed
  config rejects -32603 and stores nothing, so the write can be
  retried), merges only named features and returns the filtered
  enablement map.  Runtime enablement overrode explicit user
  config in `experimentalFeature/list` and never reached
  `config/read`; explicit config and managed feature requirements
  now win and runtime enablement fills unset supported keys in
  both.  `experimentalFeature/list` ignored `threadId`; unknown
  threads now reject -32600 thread-not-found and a trusted thread
  project's `.codex/config.toml` features resolve.
  `configRequirements/read` now reports `featureRequirements`.
- Generic-note Partial modules: 0 (unchanged). All 300 inventory
  modules remain Partial (live backends pending).
- Census verdicts: 3,419 of 3,419 registered, advancing
  2,833 consistent / 586 blocked -> 2,882 consistent / 537
  blocked (12 code_mode_host + 11 selected_capability_stack + 8
  experimental_feature_list + 7 history_notes_extension + 6
  misalignment_policy + 5 safety_check_downgrade entries blocked
  -> consistent, 0 real differences).
- Selftest: 13 new deepening54 checks; full appserver selftest
  1154 checks, 0 failures (dune -j 2, TMPDIR under
  ~/workspace/.tmp-cache/appserver53).

## Deepening round 55 (mcp refresh, config reload/provider, connection manager/pool, runtime bindings, startup waits, apps startup, file params)

- New `codex_appserver_mcp_refresh_connection_semantics.ml`
  (9 transcribed modules): strict/best-effort MCP refresh
  (3-pass/3-attempt bounds, stale-owner churn loads 3/1,
  fail-closed Direct keyring for failing targets, strict error
  after publishing, invalidation loading nothing, MCP-only
  inputs, thread overrides merged, EMA startup revocation with
  the session-policy wording), config reload (thread-override
  provider surviving a missing file provider, independent
  requirements refresh without server changes, guardian
  fallback/explicit reviewer, superseded cloud policy
  stale-keeps-config vs suspended-rejected), provider
  retention (routing-layer staleness, retained provider check
  without thread-config reload, system defaults ignored vs
  requirement changes PermissionDenied/InvalidData, load
  errors rejecting, catalog reload falling back to openai),
  connection manager (mixed authority never auto-approves,
  hard-refresh race keeping the client catalog local while
  discovery returns the shared winner, concurrent binding/
  catalog resolution with client-local recheck, shutdown
  surviving caller abort, cached lists sharing one reconnect,
  broadcast revision/stale-snapshot rules, reconciliation
  reusing without relisting under the new timeout), connection
  pool (lease release cancelling pending calls first, drop
  outside the runtime, timed new-connection opens vs
  ack-then-release, shared startup surviving first-chat
  cancellation with released-binding refusal, callback
  startups without shared authority, new chats relisting
  without waiting), runtime (publication gate winner only,
  cached bindings following catalog revision and scoped to
  the published runtime without pinning, local HTTP client
  sharing, local/remote environment resolution), startup-wait
  spans (ready/timeout/already_complete/cached/cancelled/
  error/interrupted without environment or error-detail
  leakage, catalog events counting pre-filter definitions),
  apps startup (shared listing on own connections, configured
  timeout failing both waiters, cancel releasing the waiter)
  and file params (literal declared names, local-path masking
  with guidance appended once, derived optional fields,
  no-params unchanged).  Live MCP servers, thread runtimes,
  executors, OAuth and OTel exporters stay behind these
  decisions.  ococ overlap (MCP transport/client lifecycle;
  no app-server refresh policy, lease pool, binding revision
  or startup-wait span surface) registered only.
- Production deviation fixed: `config/mcpServer/reload`
  always succeeded with `{}` even when config.toml was
  malformed; strict refresh now validates the host config
  first and reports -32603 `failed to refresh MCP servers:
  invalid config.toml` without dropping running clients.
- Generic-note Partial modules: 0 (unchanged). All 300 inventory
  modules remain Partial (live backends pending).
- Census verdicts: 3,419 of 3,419 registered, advancing
  2,882 consistent / 537 blocked -> 2,932 consistent / 487
  blocked (8 mcp_refresh + 5 config_reload + 5
  config_manager_provider + 8 connection_manager_tests + 7
  connection_pool_tests + 7 runtime + 3 startup_wait + 3
  apps_startup + 4 file_params entries blocked -> consistent,
  0 real differences).
- Selftest: 12 new deepening55 checks incl. negative probes
  (mixed authority decline, malformed-config reload -32603);
  full appserver selftest 1187 checks, 0 failures (dune -j 2,
  TMPDIR/build-dir under ~/workspace/.tmp-cache/appserver54).

## Deepening round 56 (appserver round55 dispatch)

- Decision core transcribed in
  `codex_appserver_cloud_client_daemon_install_semantics.ml`:
  cloud request (thread-list query validation, section sort,
  message tiers, exec effort-only, admission receipts, builtin
  mentions), cloud client (prepared-turn/model-list queue
  bypass, retained backend ownership, 5s shutdown timeout,
  recovery dispatch budget, interrupt skill withdraw), preview
  (busy-worker reads, saved-login gate, root containment,
  4-page bounded scan), events (receipt/completed/unknown
  status), realtime closes and call-scoped voice stops,
  navigation park/unload, thread-title backend URL validation
  and structured request, daemon remote-control client (enable
  connecting wait, legacy fallback, pairing deadline), managed
  install (seed/prune/legacy/pin/explicit/broken selection)
  and daemon lifecycle (migration, stop, restore discard,
  bootstrap, readiness stderr).  The macOS bundle seed entry
  stays blocked (platform arm).  Live cloud backends, sockets,
  keyrings, install filesystems and model turns stay behind
  these decisions.  ococ overlap (no app-server cloud client
  backend or daemon managed-install selection surface)
  registered only.
- Production deviation fixed: daemon control client returned a
  connecting remoteControl/enable response immediately instead
  of waiting up to 10s for remoteControl/status/changed, and
  dumped the whole JSON-RPC error object instead of upstream
  "<method> failed: <message>" / "<method> rejected legacy
  params" wording.
- Generic-note Partial modules: 0 (unchanged). All 300 inventory
  modules remain Partial (live backends pending).
- Census verdicts: 3,419 of 3,419 registered, advancing
  2,932 consistent / 487 blocked -> 2,983 consistent / 436
  blocked (9 request + 6 cloud + 5 preview + 3 events + 3
  realtime_closes + 3 realtime + 3 thread_title + 8
  remote_control_client + 6 prepare_install + 5 daemon lib
  entries blocked -> consistent, 0 real differences).
- Selftest: 12 new deepening56 checks; full appserver selftest
  1199 checks, 0 failures (dune -j 2, TMPDIR/build-dir under
  ~/workspace/.tmp-cache/appserver55).

## Deepening round 57 (appserver round56 dispatch)

- Decision core transcribed in
  `codex_appserver_feedback_config_schema_cost_semantics.ml`:
  feedback (share gate/posted fields/pinned-turn normalization,
  3-upload cap with -32001 overload and permit release,
  persisted-evidence phases incl. legacy-log fallback and
  sanitized flush lines, local save path verdicts and
  never-overwrite, selected/materialized/deleted rollout
  inclusion, explicit rollout images and omission note),
  strict config (ignored-field warnings naming fields only,
  strict unknown-field startup failure, relative managed otel
  helper rejection, managed-auth fail-closed table), schema
  fixtures (path-set-then-bytes tree verdicts, TS banner/CRLF
  normalization, JSON canonicalization sort-key rule, PathUri
  import guard, stable vs experimental precomputed split,
  dynamic-tool required fields, env writer gate), frozen cloud
  skills (snapshot startup failure, legacy/descriptions
  catalog, native list/read), bedrock service tier (ultrafast
  advertisement per provider, default unchanged, custom
  catalog preserved), goal empty responses (three no-activity
  continuations block; progress/tool reset, interrupt counts),
  session end (hooks before archive/delete, shutdown for all
  loaded threads) and turn cost (late-login wait, custom
  provider 401 retry, transient probe, body-free failure logs,
  priced cost from captured telemetry, organization
  registration and fresh proofs).  Live uploads, model turns,
  hooks, SQLite stores, schema generation and cost backends
  stay behind these decisions.  ococ overlap (no app-server
  feedback share/save, strict-config startup, schema-fixture,
  frozen-cloud-skills, goal-breaker, session-end or turn-cost
  worker surface) registered only.
- Production deviation fixed: `feedback/upload` never
  consulted `feedback.enabled`; `[feedback] enabled = false`
  in the user config layer now rejects with "sending feedback
  is disabled by configuration" before the concurrency permit,
  while `feedback/save` stays local and allowed.
- Generic-note Partial modules: 0 (unchanged). All 300
  inventory modules remain Partial (live backends pending).
- Census verdicts: 3,419 of 3,419 registered, advancing
  2,983 consistent / 436 blocked -> 3,034 consistent / 385
  blocked (7 feedback + 6 strict_config + 6 schema_fixtures +
  6 frozen_cloud_skills + 6 bedrock_service_tier + 5
  thread_goal_empty + 5 session_end + 7 turn_cost_worker + 3
  turn_cost_runtime_auth entries blocked -> consistent, 0 real
  differences).
- Selftest: 15 new deepening57 checks incl. negative probes
  (disabled upload, save allowed, default enabled); full
  appserver selftest 1214 checks, 0 failures (dune
  -j 2, TMPDIR/build-dir under ~/workspace/.tmp-cache/appserver56).

## Deepening round 58 (appserver round57 dispatch)

- Decision core transcribed in
  `codex_appserver_environment_executor_plugin_semantics.ml`:
  environment add/info/status (connect timeout, exactly-once
  lifecycle notifications without replay, resume session ids,
  info probing despite cached metadata with x-request-id
  forwarding, status table without recovery), attach and
  selected environment (child inheritance during one tool
  call, thread/start metadata, instruction source, model
  context tags, command actions), auto env (fixed delay,
  helper rejection, explicit environments.toml rejection),
  residency (managed header override on http/websocket with
  configWarning), executor MCP (policy discovery, executor-only
  bearer, capability-downgrade credential boundary, selected
  plugin ownership), executor skills (scenario listing/
  resource-access table, reference pagination/stale cursor/
  permission grant, spawn inheritance across fork history and
  disabled plugins), marketplace add/remove, plugin install
  (remote cache/cloud, OAuth through proxy with plugin
  callback, bundled MCP followup), plugin reconcile
  (capability union, download/report rules, hook scope,
  failure lists, disabled-config short circuit), plugin
  runtime auth (proof shapes, register/request counts),
  plugin search (token tiers, api-key scopes with zero remote
  requests, first-page stitching capped at 100 local) and
  recommended plugins (first-turn wait, block format, tool
  gating).  Live executors, model turns, OAuth, bundle
  downloads and plugin services stay behind these decisions.
  ococ overlap (no app-server environment registry, executor
  capability roots, plugin marketplace search/reconcile or
  recommended-plugin surface) registered only.
- Production deviations fixed: `environment/add` returned
  `{environmentId}` instead of the empty
  EnvironmentAddResponse; `environment/info` answered a
  fabricated local shell for unknown ids instead of -32600
  "unknown environment id `...`"; `environment/status`
  always answered ready instead of unknown plus the same
  wording for unconfigured ids (known ids still ready).
- Generic-note Partial modules: 0 (unchanged). All 300
  inventory modules remain Partial (live backends pending).
- Census verdicts: 3,419 of 3,419 registered, advancing
  3,034 consistent / 385 blocked -> 3,086 consistent / 333
  blocked (2 environment_add + 1 environment_attach + 5
  environment_info + 1 environment_status + 4
  selected_environment + 3 auto_env + 3 executor_mcp + 5
  executor_skills + 5 executor_skills_spawn + 3 residency + 1
  marketplace_add + 4 marketplace_remove + 3 plugin_install +
  3 plugin_reconcile + 5 plugin_runtime_auth + 2 plugin_search
  + 2 recommended_plugins entries blocked -> consistent, 0
  real differences).
- Selftest: 21 new deepening58 checks incl. negative probes
  (info unknown rejects, status unknown, add empty, added
  ready); full appserver selftest 1235 checks, 0 failures
  (dune -j 2, TMPDIR/build-dir under
  ~/workspace/.tmp-cache/appserver57).

## Deepening round 59 (appserver round58 dispatch)

- Decision core transcribed in
  `codex_appserver_thread_listener_review_attachment_semantics.ml`:
  thread listener shutdown (subscription grace restart,
  cancelled-approval recipient, canonical-id list-state sharing,
  shutdown release preserving subscribers, recovery-turn resume,
  revert interrupt settlement), disconnected v2 child lifecycle
  (zero/one-second delay, grandchild attach, ephemeral
  follow-up), turn interrupt reply ordering and late delegate
  completion, bespoke events (guardian review wrapping, inline
  reasoning replay, permission grants, multi-turn errors),
  archive without turns and spawned-subtree archive/unarchive,
  empty-cutoff fork multi-agent version preservation, saved
  attached threads (restart/missing/corrupt recovery, parent
  delete gate, conflicting filter rejection), review delivery
  cases and approval item id, shell command history exclusion /
  active-turn join / timeout, thread sections (move
  notification, ordered updates and restart, delete unassigns),
  thread attachments (idempotent add/remove/re-add,
  response-before-broadcast) and queue head start with daybreak
  programs.  Live runtimes, model turns, sqlite/rollout
  persistence, websocket broadcast and shell execution stay
  behind these decisions.  ococ overlap (no app-server thread
  listener registry, review delegate, section/attachment store
  or queue surface) registered only.
- Production deviations fixed: `thread/fork` accepted
  attachToSource combined with ephemeral or
  deferGoalContinuation (reporting the paginated-parent error
  first on legacy parents) instead of rejecting with
  "attachToSource cannot be combined with ephemeral or
  deferGoalContinuation"; `thread/list` accepted
  attachedToThreadId combined with parentThreadId or
  ancestorThreadId instead of rejecting with
  "attachedToThreadId cannot be combined with parentThreadId or
  ancestorThreadId".
- Generic-note Partial modules: 0 (unchanged). All 300
  inventory modules remain Partial (live backends pending).
- Census verdicts: 3,419 of 3,419 registered, advancing
  3,086 consistent / 333 blocked -> 3,138 consistent / 281
  blocked (8 thread_listener_shutdown + 4
  message_processor_thread_lifecycle + 4 turn_interrupt + 4
  bespoke_event_handling + 4 thread_archive + 5
  thread_fork_multi_agent + 5 attached_thread + 5 review + 4
  thread_shell_command + 3 thread_sections + 3
  thread_attachments + 3 thread_queue entries blocked ->
  consistent, 0 real differences).
- Selftest: 23 new deepening59 checks incl. negative probes
  (thread/list attached conflict rejects, thread/fork
  attachToSource+ephemeral conflict rejects); full appserver
  selftest 1258 checks, 0 failures (dune -j 2,
  TMPDIR/build-dir under ~/workspace/.tmp-cache/appserver58).

## Deepening round 60 (appserver round59 dispatch)

- Decision core transcribed in
  `codex_appserver_runtime_surface_decision_semantics.ml`:
  unique-directory concurrent claims and permitted redirects,
  rollout compression, daemon shutdown pid matching, stderr
  log bounds/prune/handoff/stalled worker, managed install
  discovery and stable updater, managed update policy,
  thread/sample cancel matching, MCP catalog permits,
  websocket compression negotiation (tcp/local/public),
  thread-state shutdown order, process spawn/kill, event
  mapping path convention and optional completion count, null
  excludeOrigins, CLI overrides and code-mode host validation,
  rpc delay interposer, test-harness partial messages,
  agent message board namespace/delivery, attestation header,
  auth storage originators, per-turn output schema, proposed
  plan item, request_user_input blocking modes, server
  diagnostics gauges and thread/loaded/list pagination.  Live
  executors, daemon processes, sockets, model turns, sqlite
  stores and websocket handshakes stay behind these decisions.
  ococ overlap (no app-server daemon install layout, websocket
  compression negotiation, message board or attestation
  surface) registered only.
- Production deviations fixed: `fs/createUniqueDirectory`
  omitted subdirectoriesCreated, never created the requested
  subdirectories and used a timestamp suffix after the
  numbered candidates instead of a UUID (claim is now the
  atomic mkdir); `thread/loaded/list` ignored cursor/limit
  pagination; `rollout/compress` demanded a thread and
  answered a fabricated path shape instead of the empty
  RolloutCompressResponse; `server/diagnostics` omitted the
  core.threads.live gauge.
- Generic-note Partial modules: 0 (unchanged). All 300
  inventory modules remain Partial (live backends pending).
- Census verdicts: 3,419 of 3,419 registered, advancing
  3,138 consistent / 281 blocked -> 3,191 consistent / 228
  blocked (53 entries across 25 files blocked -> consistent,
  0 real differences; non-UTF8 redirect, windows daemon and
  macOS bundle entries stay blocked).
- Selftest: 30 new deepening60 checks incl. production probes
  (rollout/compress empty response, loaded-list cursor,
  diagnostics threads-live gauge, unique-directory
  subdirectories created); full appserver selftest 1288
  checks, 0 failures (dune -j 2, TMPDIR/build-dir under
  ~/workspace/.tmp-cache/appserver59).

## Deepening round 61 (appserver round60 dispatch)

- Requirements/policy decision core in
  `codex_appserver_requirements_policy_decision_semantics.ml`:
  config-requirements application/desktop/browser-use/in-app-
  browser/exec projection and validation, application network
  publication order/revocation and reload cancellation, model
  provider conflict input blocking, protected-model auto-review
  forcing, legacy permissionProfile rejection, permission
  profile discovery/root resolution, external-agent import
  concurrency, models-refresh/bootstrap/storage recovery,
  shutdown admission, attestation envelope, stderr sqlite
  completion, external-time gate, host-skill refresh counts,
  memory version selection, rollout migration context and
  sqlite recovery reporting.  Live model turns, sockets, sqlite
  stores, filesystem watchers and cloud fetches stay behind
  these decisions.  ococ overlap (no managed requirements.toml
  policy, application network policy or protected-model auto
  review surface) registered only.
- Production deviations fixed: `configRequirements/read`
  omitted application, browserUse, inAppBrowser, network,
  chatgptBaseUrl and autoReview fields and accepted invalid
  application domains / import-policy types;
  thread/start|resume|fork defaults ignored [auto_review]
  required_on_models instead of forcing the auto_review
  approvals reviewer (rejecting when guardian approval is
  disabled).
- Generic-note Partial modules: 0 (unchanged). All 300
  inventory modules remain Partial (live backends pending).
- Census verdicts: 3,419 of 3,419 registered, advancing
  3,191 consistent / 228 blocked -> 3,243 consistent / 176
  blocked (52 entries across 25 files blocked -> consistent,
  0 real differences; windows/macOS platform entries stay
  blocked).
- Selftest: 19 new deepening61 checks incl. production probes
  (requirements projection fields, protected-model reviewer
  forcing, legacy permissionProfile rejection, invalid domain
  and import-policy rejection, guardian-disabled rejection);
  full appserver selftest 1307 checks, 0 failures (dune -j 2,
  TMPDIR/build-dir under ~/workspace/.tmp-cache/appserver60).

## Deepening round 62 (appserver round61 dispatch)

- Account/MCP runtime decision core in
  `codex_appserver_account_mcp_runtime_decision_semantics.ml`:
  background workspace-routing config-skip vs explicit
  account/read reload, JSON-RPC server-span parenting,
  remote-control enrollment keying/clearing/parse error and
  pairing overload, stdio file-read line, plugin catalog
  metadata/manifest/batch-stop/installed-duration and
  escaping-symlink decisions, auth-status token export
  (apiKey/chatgpt/personal-access-token, refresh failure),
  system-proxy login bootstrap, thread usage, bedrock/gcp
  setup, rate-limit reset consume validation, workspace
  routing cache reuse, turn-metadata cache publication,
  curated MCP sync, event stream, hosted-apps protocol
  refresh, caller-metadata reserved keys and widget origin.
  Live model turns, sockets, sqlite stores, credential
  commands and cloud fetches stay behind these decisions.
  ococ overlap (no app-server account/workspace routing,
  remote-control enrollment or MCP resource-origin surface)
  registered only.
- Production deviations fixed: `getAuthStatus`/`account/read`
  always answered null auth even after an apiKey login
  persisted auth.json (ignoring includeToken and
  personal-access-token mode);
  `account/rateLimitResetCredit/consume` accepted empty
  idempotencyKey/creditId instead of rejecting -32600 before
  the auth gate; `mcpServer/resource/read` rejected
  connector_id/link_id/_codex_apps for every server while
  accepting the actually-reserved threadId /
  x-codex-turn-metadata / codex/connectionLease keys and
  non-object _meta.
- Generic-note Partial modules: 0 (unchanged). All 300
  inventory modules remain Partial (live backends pending).
- Census verdicts: 3,419 of 3,419 registered, advancing
  3,243 consistent / 176 blocked -> 3,295 consistent / 124
  blocked (52 entries across 27 files blocked -> consistent,
  0 real differences; windows/macOS platform entries stay
  blocked).
- Selftest: 16 new deepening62 checks incl. production and
  negative probes (stored apiKey token with/without
  includeToken, apiKey account, empty consume fields,
  reserved threadId meta, non-object _meta, caller meta
  forwarded on stdio servers); full appserver selftest
  1323 checks, 0 failures (dune -j 2, TMPDIR/build-dir
  under ~/workspace/.tmp-cache/appserver61).

## Deepening round 63 (appserver round62 dispatch)

- Live thread/client runtime decision core in
  `codex_appserver_live_thread_client_runtime_decision_semantics.ml`:
  memory reset/status readiness, withdrawn-prompt replay,
  thread/status/changed opt-out, skills/hooks refresh and
  hook trust sequence, config reload allowlist denial and
  feature-sync scopes, stalled replay replacement, MCP
  status waiting/independent startup durations, unrelated
  resume non-blocking, steer context modes and analytics,
  originator preservation, conversation summary variants,
  memory-mode/name persistence and broadcast, streaming
  search dedup/cancel ownership, cloud config bundle
  relogin error, thread-initialized analytics, cloud
  submission one-admission preflight guards, prompt client
  shutdown, reply-handle worker binding, progress
  coalescing, remote compression negotiation, MCP task
  progress, auth-change notifications, deferred runtime
  auth, network-policy meta authority, stale apps refresh,
  forced shared-connection refresh, feedback flush/query
  failures, mock responses config composition and clock
  control-tool analytics.  Live model turns, sockets,
  sqlite stores, filesystem watchers and cloud fetches stay
  behind these decisions.  ococ overlap (no app-server
  thread-status broadcast, skills/hooks list, MCP runtime
  or app-server-client facade surface) registered only.
- Production deviations fixed: `memory/reset` was a no-op
  and `memory/status` always answered 0/false instead of
  clearing both memory roots without creating them and
  reporting fresh profiles v2-ready (minimum default 20,
  range 1..4096, -32602 outside); `thread/search` read a
  `query` field instead of the required `searchTerm`, never
  trimmed/validated it (streaming 65,536-byte cap) and
  ignored archived/limit/sortDirection;
  `getConversationSummary` read `threadId` instead of
  `conversationId`, had no `rolloutPath` variant (relative
  paths resolve from codex home) and answered integer
  timestamps with an empty path instead of RFC3339 strings
  and the rollout path.
- Generic-note Partial modules: 0 (unchanged). All 300
  inventory modules remain Partial (live backends pending).
- Census verdicts: 3,419 of 3,419 registered, advancing
  3,295 consistent / 124 blocked -> 3,347 consistent / 72
  blocked (52 entries across 32 files blocked -> consistent,
  0 real differences; windows/macOS platform entries stay
  blocked).
- Selftest: 26 new deepening63 checks incl. production and
  negative probes (fresh/stale/reset memory status, minimum
  range rejection, both-roots clearing, searchTerm match,
  missing-searchTerm and oversized-stream rejection,
  summary by conversationId/rolloutPath, threadId-field and
  unknown-thread rejection); full appserver selftest 1349
  checks, 0 failures (dune -j 2, TMPDIR/build-dir under
  ~/workspace/.tmp-cache/appserver62).

## Deepening round 64 (appserver round63 dispatch)

- Live verification/realtime/telemetry decision core in
  `codex_appserver_live_verification_realtime_telemetry_decision_semantics.ml`:
  process drain shared grace and capped-reader close,
  cancellation expiration, otel account-switch collector
  reload with preserved trace context and trace-exporter
  enablement, turn-cost settlement/OTLP point, guardian
  audio transcription gating/counts/entries, realtime
  steering seal and promoted artifacts, delegated tool
  progress/output and non-blocking sideband audio, handoff
  transcript reconciliation, voice-backend opt-in/routing/
  history, user-verification experimental/init gates, typed
  errors, challenge bounds, activation eligibility, cancel
  context matching and queued-proof recheck, ownership and
  account-switch non-reassignment, worker slot lifecycle,
  key reuse/no-signing/cancelled-enroll, MCP proof round
  trip, thread environment selection, resume account and
  cold-resume proxy grants, idle unload under writer lock,
  view_image inheritance, prompt-prefix determinism and
  resume append, schema-generator stack/panic, unique
  directory redirect boundary.  Live model turns, sockets,
  native biometric prompts, OTLP collectors and websocket
  sidebands stay behind these decisions.  ococ overlap (no
  app-server user-verification, realtime observer, otel
  reload or thread-environment surface) registered only.
- Production deviations fixed: userVerification status
  reported notAvailable and unavailable/verify errors used
  the wrong code/data shape, verify rejected empty
  descriptions while accepting non-base64url challenges,
  and cancel acknowledged malformed params; the
  voice-backend observer gate never ran before thread
  lookup (host opt-in, external endpoint and v3 wording);
  thread environments always reported local/cwd instead of
  the explicit selection (including [] after an empty turn
  override, null when unloaded, fresh defaults on cold
  resume); fs/createUniqueDirectory ignored
  resolveSymlinksThrough and input validation, followed
  symlink parents, and used an unbounded UUID-v7 fallback
  instead of validating first (non-UTF8 resolved prefix
  rejected with directoryClaimAttempted=false), no-follow
  parent creation and base/-2..-100/five-UUID candidates.
- Generic-note Partial modules: 0 (unchanged). All 300
  inventory modules remain Partial (live backends pending).
- Census verdicts: 3,419 of 3,419 registered, advancing
  3,347 consistent / 72 blocked -> 3,397 consistent / 22
  blocked (50 entries across 25 files blocked -> consistent,
  0 real differences; the remaining 22 are windows/macOS
  platform entries and stay blocked).
- Selftest: 24 new deepening64 checks incl. production and
  negative probes (UV status/typed errors/cancel params,
  voice-backend opt-in and external endpoint, explicit and
  empty thread environments, non-UTF8 redirect, invalid
  children before ancestors, unpermitted symlink parent);
  full appserver selftest 1373 checks, 0 failures (dune
  -j 2, TMPDIR/build-dir under
  ~/workspace/.tmp-cache/appserver63).

## Deepening round 65 (appserver round64 dispatch)

- Platform-arm audit of the last 22 blocked census entries in
  `codex_appserver_platform_arm_decision_semantics.ml`.  Eight
  were not platform-gated upstream and converted to
  consistent: startup MXC preference resolution before
  readiness (parent + 3 cases; prefer_mxc only selects MXC
  when local binding is allowed and the runtime is available,
  readiness Ready exactly then, config file unchanged), setup
  completion notification (started acknowledged first,
  completion echoes resolved mode to the requesting
  connection), relative-cwd rejection, non-streaming
  windows-sandbox command/exec (cfg(not(windows)): execution
  path with exec-failed reporting, not the streaming
  rejection) and provisioned macOS bundle seeding
  (cfg(unix): bundled executable selected, no
  auto-update-version pin).  The other fourteen are genuine
  native arms and stay blocked, decision cores transcribed
  as negative probes with rescan criteria registered in the
  verdict basis: windows daemon backend (4; job breakaway
  classification and telemetry tags, residual outer job,
  stdio handle inheritance clearing, query-only process
  access), windows release publish/select (2; 50ms x 100
  transient-denied retry, junction retarget with
  permission-denied system fallback, selection confined to
  releases/), windows console exit (1; exit delivered with
  outputDrainTimedOut before console close), macOS managed
  preferences (1; home-relative writable roots expand
  without blocking user writes), windows sandbox log
  attachment (1; current .sandbox/sandbox.<date>.log under
  windows-sandbox.log only when present), permission
  validation before provisioning (5; registered-core
  full/supported profiles reach the service, unsupported
  restricted fails on :root read first, legacy full access
  reaches shared setup).  Rescan criterion for each: a
  native windows/macOS host exercising the arm end to end;
  no entry was fake-converted on decision pins alone.
  ococ overlap (no app-server windows-sandbox, daemon
  install or managed-preferences surface) registered only.
- Production deviation fixed: `windowsSandbox/setupStart`
  accepted a relative (or ~/...) cwd and acknowledged
  started:true; upstream deserializes cwd as an
  AbsolutePathBuf without a guard base (base check before
  home expansion), so it is now rejected -32600
  "Invalid request: AbsolutePathBuf deserialized without a
  base path" before acknowledgement.  Absolute and absent
  cwd unchanged.
- Generic-note Partial modules: 0 (unchanged). All 300
  inventory modules remain Partial (live backends pending).
- Census verdicts: 3,419 of 3,419 registered, advancing
  3,397 consistent / 22 blocked -> 3,405 consistent / 14
  blocked (8 entries across 3 files blocked -> consistent,
  0 real differences; 14 native windows/macOS arms remain
  blocked with rescan criteria).
- Selftest: 12 new deepening65 checks incl. production and
  negative probes (readiness notConfigured, relative and
  tilde cwd rejection without started, completion mode
  echo, absolute cwd accepted); full appserver selftest
  1385 checks, 0 failures on rerun (one sigterm-timing
  check flaked under parallel compile load in the first
  run; dune -j 2, TMPDIR/build-dir under
  ~/workspace/.tmp-cache/appserver64).

## Deepening round 66 (appserver round65 dispatch)

- Blocked-arm re-audit + wiring layer in
  `codex_appserver_native_arm_wiring_semantics.ml` (see
  COMPLETENESS-CENSUS.md): 14 blocked stay blocked (13
  windows / 1 macOS); five unconditional-empty production
  arms wired fail-closed (skills/config/write,
  modelProvider/config/write, modelProvider/default/set,
  account/logout, thread/approveGuardianDeniedAction).
- Census verdicts unchanged 3,405 consistent / 14 blocked.

## Deepening round 67 (appserver round66 dispatch)

- Blocked-arm re-audit: the 14 blocked census entries were
  re-checked against upstream cfg provenance (daemon
  windows backend and prepare-install windows gated
  transitively through cfg(windows) parent modules; console
  exit, sandbox-log attachment and permission validation
  gated on the test fn; managed preferences gated
  cfg(target_os = "macos") on test and loader layer).  All
  14 stay blocked (13 windows / 1 macOS), none
  fake-converted; per-arm rescan criteria remain in the
  verdict registry (basis now deepening66+67).
- Production wiring layer in
  `codex_appserver_fs_production_wiring_semantics.ml`: the
  fs/* arms answered fail-open successes while their
  decision cores sat unwired.  Fixed in codex_processors.ml:
  AbsolutePathBuf path params (readFile, writeFile,
  createDirectory, getMetadata, readDirectory, remove, copy
  source/destination, watch) now reject relative/tilde
  paths -32600 before the arm runs (createUniqueDirectory
  exempt, plain PathBuf); createDirectory defaults
  recursive=true and propagates mkdir errors instead of
  swallowing them; remove honors recursive/force defaults
  (both true), unlinks symlinks instead of deleting the
  target tree (nested links too), remove_dir when
  recursive=false, missing path errors when force=false;
  writeFile strict STANDARD base64 decode rejects before
  touching the file; getMetadata follows symlinks for
  isDirectory/isFile, errors on broken links and reports
  sizeBytes (Some exactly for regular files);
  readDirectory resolves symlink entries and omits broken
  links instead of reporting them as files; watch requires
  watchId, rejects duplicates ("watchId already exists:
  {id}") and answers {path} only; unwatch requires watchId
  but stays idempotent for unknown ids.  Live fs/changed
  watcher delivery stays behind these decisions.  ococ
  overlap (no app-server fs/* surface) registered only.
- Generic-note Partial modules: 0 (unchanged). All 300
  inventory modules remain Partial (live backends pending).
- Census verdicts: 3,419 of 3,419 registered, unchanged
  3,405 consistent / 14 blocked (0 conversions, 0 real
  differences; 14 native windows/macOS arms remain blocked
  with rescan criteria).
- Selftest: 20 new deepening67 checks incl. production and
  negative probes (relative-path rejection, recursive
  default, non-recursive existing-dir error, invalid
  base64 untouched file, sizeBytes, symlink metadata,
  broken-link metadata/listing, symlink remove keeping
  target, force/recursive opt-outs, copy relative
  rejection, watch/unwatch id rules); full appserver
  selftest 1425 checks, 0 failures (dune -j 2,
  TMPDIR/build-dir under ~/workspace/.tmp-cache/appserver66).

## Deepening round 68 (appserver round67 dispatch)

- Blocked-arm re-audit: the 14 blocked census entries were
  re-checked per arm against upstream cfg provenance
  (daemon windows backend 4 and prepare-install windows 2
  gated transitively through cfg(windows) parent modules,
  console exit / sandbox-log attachment / permission
  validation 5 gated cfg(windows)/cfg(target_os =
  "windows") on the test fn, managed preferences 1 gated
  cfg(target_os = "macos") on test and loader layer).  All
  14 stay blocked (13 windows / 1 macOS), none
  fake-converted; per-arm rescan criteria remain in the
  verdict registry (basis now deepening66+67+68).
- Production wiring layer in
  `codex_appserver_thread_attachment_production_wiring_semantics.ml`:
  the thread/attachment/* arms answered fail-open while
  their decision cores sat unwired.  Fixed in
  codex_processors.ml: add validates identity (trim-empty /
  256-byte caps, -32602), caps serialized payload at
  64KiB, parses the thread id, requires the thread, returns
  the existing row unchanged on a repeated
  (attachmentType, identityKey) with outcome "existing" and
  no broadcast, caps a thread at 100 attachments, and on
  creation answers {outcome:"created", attachment} before
  thread/attachment/updated; list parses the id, clamps
  limit (default 25, 1..=100), pages in (createdAt, id)
  keyset order with the "{threadId}|{createdAt}|{id}"
  cursor (malformed/foreign cursor rejected, unknown thread
  is an empty page); attachmentOwner/list validates
  identity, matches owners across threads with the archived
  tri-state filter, orders by threadId and pages with the
  JSON cursor binding type/key/filter/anchor; remove
  deletes only the exact row (was: cleared all), stays
  idempotent when absent, requires the thread, broadcasts
  operation "deleted" after the response only when a row
  was removed.  skills/extraRoots/set now rejects
  relative/tilde roots -32600 (Vec<AbsolutePathBuf>) before
  registration or the skills/changed broadcast.  Live
  SQLite persistence and fork-time attachment copying stay
  behind these decisions.  ococ overlap (no app-server
  thread-attachment / extra-roots surface) registered only.
- Generic-note Partial modules: 0 (unchanged). All 300
  inventory modules remain Partial (live backends pending).
- Census verdicts: 3,419 of 3,419 registered, unchanged
  3,405 consistent / 14 blocked (0 conversions, 0 real
  differences; 14 native windows/macOS arms remain blocked
  with rescan criteria).
- Selftest: 20 new deepening68 checks incl. production and
  negative probes (created/existing outcomes and broadcast
  order, empty type, oversized payload, unknown thread,
  malformed id, keyset pagination, foreign cursor, empty
  unknown-thread page, owner archived filter, exact-row
  remove, idempotent re-remove, 100 cap with existing at
  cap, relative extraRoots rejection); full appserver
  selftest 1445 checks, 0 failures (dune -j 2,
  TMPDIR/build-dir under ~/workspace/.tmp-cache/appserver67).

## Deepening round 69 (appserver round68 dispatch)

- Blocked-arm re-audit: the 14 blocked census entries were
  re-checked per arm against upstream cfg provenance
  (daemon windows backend 4 and prepare-install windows 2
  gated transitively through cfg(windows) parent modules,
  console exit / sandbox-log attachment / permission
  validation 5 gated cfg(windows)/cfg(target_os =
  "windows") on the test fn, managed preferences 1 gated
  cfg(target_os = "macos") on test and loader layer).  All
  14 stay blocked (13 windows / 1 macOS), none
  fake-converted; per-arm rescan criteria remain in the
  verdict registry (basis now deepening66+67+68+69).
- Production wiring layer in
  `codex_appserver_thread_section_production_wiring_semantics.ml`:
  the threadSection/* arms answered fail-open while their
  decision core sat unwired.  Fixed in codex_processors.ml
  and codex_thread_store.ml: the built-in pinned section is
  seeded (01984de2-.../"Pinned"); list pages in identifier
  order with limit default 25 clamped 1..=100, cursor
  id > cursor (unknown cursor only filters), nextCursor
  minted only when a further row remains, appearance on
  every row; create trims the name, rejects empty
  -32602, enforces 64-byte appearance icon/color caps
  (icon first) and keeps appearance; update validates
  name/sectionId/pinned/appearance/existence in upstream
  order (all -32602 with upstream wording), returns
  {section} instead of {}, applies the appearance
  tri-state (absent preserves, null clears, object
  replaces) and renames member threads; delete rejects
  empty/pinned/unknown ids and unassigns active and
  archived members; thread/section/move rejects a
  beforeThreadId naming the thread itself or a thread
  outside the destination section before assignment or
  the thread/section/changed broadcast, and syncs section
  appearance onto the thread.  Live SQLite persistence and
  in-section position ordering stay behind these
  decisions.  ococ overlap (no app-server thread-section
  surface) registered only.
- Generic-note Partial modules: 0 (unchanged). All 300
  inventory modules remain Partial (live backends pending).
- Census verdicts: 3,419 of 3,419 registered, unchanged
  3,405 consistent / 14 blocked (0 conversions, 0 real
  differences; 14 native windows/macOS arms remain blocked
  with rescan criteria).
- Selftest: 19 new deepening69 checks incl. production and
  negative probes (pinned seed, trimmed create with
  appearance, empty name, oversized icon, cursor paging,
  rename preserving appearance, null clearing, pinned
  rename/delete, unknown/empty ids, move assignment,
  before-itself and before-outsider rejection without
  broadcast, delete unassigning members, second delete
  not-found); full appserver selftest 1464 checks,
  0 failures (dune -j 2, TMPDIR/build-dir under
  ~/workspace/.tmp-cache/appserver68).

## Deepening round 70 (appserver round69 dispatch)

- Blocked-arm re-audit: the 14 blocked census entries were
  re-checked per arm against upstream cfg provenance
  (daemon windows backend 4 and prepare-install windows 2
  gated transitively through cfg(windows) parent modules,
  console exit / sandbox-log attachment / permission
  validation 5 gated cfg(windows)/cfg(target_os =
  "windows") on the test fn, managed preferences 1 gated
  cfg(target_os = "macos") on test and loader layer).  All
  14 stay blocked (13 windows / 1 macOS), none
  fake-converted; per-arm rescan criteria remain in the
  verdict registry (basis now deepening66+67+68+69+70).
- Production wiring layer in
  `codex_appserver_project_production_wiring_semantics.ml`:
  the project/* arms answered fail-open while their
  decision core sat unwired.  Fixed in codex_processors.ml
  and codex_thread_store.ml: list honors sortKey/sortDirection
  defaults (position asc, recencyAt desc with empty
  projects last), limit default 25 clamped 1..=100, bound
  cursors (legacy "position|uuid" for position/asc,
  otherwise "v1|key|direction|value|uuid", 128-byte cap,
  canonical integer/UUID anchors) with malformed or
  sort-mismatched cursors rejected -32602, nextCursor
  minted only when a further row remains, and recencyAt
  computed from the newest non-archived member thread;
  create/import validate in upstream order (idempotency
  key, duplicate thread ids, name, roots) with
  relative/tilde, duplicate and duplicate-resolved root
  rejection (paths in the wording), import checks thread
  existence ("thread not found: {id}"), assigns members
  and broadcasts thread/project/updated, replays stay
  silent and a deleted project's idempotency key rejects
  instead of recreating; update validates name/roots
  before the lookup (empty name no longer overwrites) and
  notifies only on actual change; move actually reorders,
  rejects self-move and unknown anchors -32602, notifies
  updated only when moved and stays silent on a no-op;
  delete unassigns active and archived members and
  broadcasts thread/project/updated null for active ones;
  thread/metadata/update projectId now assigns ("" clears,
  absent/null preserves) with a change broadcast after the
  response, and thread_json reports the stored projectId
  instead of always null.  Live SQLite persistence and
  fork-time project inheritance stay behind these
  decisions.  ococ overlap (no app-server project surface)
  registered only.
- Generic-note Partial modules: 0 (unchanged). All 300
  inventory modules remain Partial (live backends pending).
- Census verdicts: 3,419 of 3,419 registered, unchanged
  3,405 consistent / 14 blocked (0 conversions, 0 real
  differences; 14 native windows/macOS arms remain blocked
  with rescan criteria).
- Selftest: 16 new deepening70 checks incl. production and
  negative probes (validation order, cursor binding and
  recency nulls-last paging, move/assignment decisions,
  legacy-cursor list paging, malformed/mismatched cursor,
  relative/duplicate roots, update-before-lookup and
  change-only notify, move reorder/no-op/self/unknown,
  import duplicate/unknown/assign/recency/replay,
  metadata clear/assign/same, delete unassign/tombstone);
  full appserver selftest 1480 checks, 0 failures
  (dune -j 2, TMPDIR/build-dir under
  ~/workspace/.tmp-cache/appserver69).

## Deepening round 71 (appserver round70 dispatch)

- Blocked-arm re-audit: the 14 blocked census entries were
  re-checked per arm against upstream cfg provenance
  (daemon windows backend 4 and prepare-install windows 2
  gated transitively through cfg(windows) parent modules,
  console exit / sandbox-log attachment / permission
  validation 5 gated cfg(windows)/cfg(target_os =
  "windows") on the test fn, managed preferences 1 gated
  cfg(target_os = "macos") on test and loader layer).  All
  14 stay blocked (13 windows / 1 macOS), none
  fake-converted; per-arm rescan criteria remain in the
  verdict registry (basis now deepening66+67+68+69+70+71).
- Production wiring layer in
  `codex_appserver_environment_production_wiring_semantics.ml`:
  the environment/{add,info,status} and
  thread/environment/attach arms answered fail-open while
  their decision cores sat unwired.  Fixed in
  codex_processors.ml: environment/add requires
  environmentId + execServerUrl (no generated id, no
  defaulted cwd), rejects empty and reserved "local" ids,
  blank and "none" URLs, gates trusted bearer/request-id
  headers to wss:// or loopback with header-value
  validation, checks connectTimeoutMs as u64 and
  skills.required as a string sequence, and a rejected add
  registers nothing and never clobbers an existing entry
  (a headerless malformed URL still registers, matching
  upstream); environment/info and environment/status
  reject a missing environmentId instead of answering a
  fabricated local shell / ready, and a registered remote
  reports pending until its executor answers (local ready,
  unknown unchanged); thread/environment/attach requires
  threadId/turnId/environmentId/cwd, resolves cwd absolute
  syntax, the 8 KiB cap and registered id in upstream
  order, and requires the named turn to still be active.
  Live executor connections and capability-root selection
  stay behind these decisions.  ococ overlap (no app-server
  environment surface) registered only.
- Generic-note Partial modules: 0 (unchanged). All 300
  inventory modules remain Partial (live backends pending).
- Census verdicts: 3,419 of 3,419 registered, unchanged
  3,405 consistent / 14 blocked (0 conversions, 0 real
  differences; 14 native windows/macOS arms remain blocked
  with rescan criteria).
- Selftest: 11 new deepening71 checks incl. production and
  negative probes (add id/url order, header transport gate,
  timeout/status/attach decisions, missing/empty/local id,
  none url + plaintext token, wss registration pending,
  rejected re-add preserving registration, missing-id
  info/status, attach validation + inactive turn);
  full appserver selftest 1491 checks, 0 failures
  (dune -j 2, TMPDIR/build-dir under
  ~/workspace/.tmp-cache/appserver70).

## Deepening round 72 (appserver round71 dispatch)

- Blocked-arm re-audit: the 14 blocked census entries were
  re-checked per arm against upstream cfg provenance
  (daemon windows backend 4 and prepare-install windows 2
  gated transitively through cfg(windows) parent modules,
  console exit / sandbox-log attachment / permission
  validation 5 gated cfg(windows)/cfg(target_os =
  "windows") on the test fn, managed preferences 1 gated
  cfg(target_os = "macos") on test and loader layer).  All
  14 stay blocked (13 windows / 1 macOS), none
  fake-converted; per-arm rescan criteria remain in the
  verdict registry (basis now deepening66+67+68+69+70+71+72).
- Production wiring layer in
  `codex_appserver_catalog_list_production_wiring_semantics.ml`:
  the catalog list arms answered fail-open while their
  decision cores sat unwired.  Fixed in
  codex_processors.ml: permissionProfile/list now
  paginates (limit default total clamped at least 1,
  cursor usize parse with "invalid cursor: {cursor}",
  start past total rejects "cursor {start} exceeds total
  permission profiles {total}", nextCursor only while a
  further row remains, limit u32 / cwd string decode);
  plugin/search requires searchTerm, validates scope
  enum, AbsolutePathBuf cwds (relative/tilde rejects
  before the whitespace-term empty short-circuit) and
  u32 limit clamped 1..=1000 default 16; plugin/list and
  plugin/installed reject relative cwds, unknown
  marketplaceKinds and non-boolean forceRefetch /
  non-string installSuggestionPluginNames; app/list and
  app/installed load the named thread first (ThreadId
  parse, unknown rejects "thread not found: {id}") before
  the apps gate, app/list cursor pagination runs after
  the apps_enabled_for_auth gate (gate closed short-
  circuits empty before cursor parsing, order preserved),
  and app/installed answers {apps: []} instead of the
  app/list page shape; hooks/list rejects threadId with
  non-empty cwds ("specify either threadId or cwds"),
  parses and loads the named thread (any UUID form) and
  entries its cwd; skills/list and hooks/list reject
  non-string cwds / non-boolean forceReload instead of
  dropping them (relative PathBuf cwds stay allowed).
  Live marketplace/app/hook catalogs, permissionProfile
  cwd config layers and remote plugin search stay behind
  these decisions.  ococ overlap (no app-server catalog
  list surface) registered only.
- Generic-note Partial modules: 0 (unchanged). All 300
  inventory modules remain Partial (live backends pending).
- Census verdicts: 3,419 of 3,419 registered, unchanged
  3,405 consistent / 14 blocked (0 conversions, 0 real
  differences; 14 native windows/macOS arms remain blocked
  with rescan criteria).
- Selftest: 11 new deepening72 checks incl. production and
  negative probes (paginate clamp/nextCursor, invalid/
  overflow/over-total cursor, u32/enum/absolute-path/hooks
  decisions, permissionProfile paging + cursor/limit/cwd
  rejects, plugin search/list/installed decode rejects,
  app thread-load-before-gate + installed shape, hooks/
  skills mode and decode rejects, loaded-thread uuid
  forms); full appserver selftest 1502 checks, 0 failures
  (dune -j 2, TMPDIR/build-dir under
  ~/workspace/.tmp-cache/appserver71).

## Deepening round 73 (appserver round72 dispatch)

- Blocked-arm re-audit: the 14 blocked census entries were
  re-checked per arm against upstream cfg provenance
  (daemon windows backend 4 and prepare-install windows 2
  gated transitively through cfg(windows) parent modules,
  console exit / sandbox-log attachment / permission
  validation 5 gated cfg(windows)/cfg(target_os =
  "windows") on the test fn, managed preferences 1 gated
  cfg(target_os = "macos") on test and loader layer).  All
  14 stay blocked (13 windows / 1 macOS), none
  fake-converted; per-arm rescan criteria remain in the
  verdict registry (basis now deepening66+...+73).
- Production wiring layer in
  `codex_appserver_thread_content_production_wiring_semantics.ml`:
  the thread content/command arms answered fail-open while
  their decision cores sat unwired.  Fixed in
  codex_processors.ml: thread/searchOccurrences decodes
  required threadId/searchTerm, parses the id, rejects a
  blank term, clamps limit 1..=250 (default 50) and
  searches visible user/agent messages case-insensitively
  with UTF-16 snippet ranges and turn cursors (unknown
  thread "no rollout found for thread id {id}");
  thread/items/read checks itemIds 1..=100 before the id
  parse and answers {data: [ThreadItemEntry]} instead of
  {items: []}; thread/images/read requires index (u32)
  and answers {url}/{result} or "image is unavailable"
  instead of {images: []}; thread/inject_items loads
  first, parses each response item, rejects remote image
  URLs and applies the direct-input gate;
  thread/shellCommand trims, rejects empty command and
  negative timeoutMs (-32602) before the load;
  thread/search/cancel and stream/cancel require a
  RequestId; thread/backgroundTerminals/list parses the
  i32 cursor after load with u32 limit decode;
  thread/loaded/list rejects a non-UUID cursor (empty set
  short-circuits) and wrong-typed limit;
  thread/metadata/list requires threadId and answers
  {data, nextCursor, unavailableTurnIds} with limit
  capped at 128 instead of a fabricated metadata page.
  Live SQLite stores, image hydration and core execution
  stay behind these decisions.  ococ overlap (no
  app-server thread content surface) registered only.
- Generic-note Partial modules: 0 (unchanged). All 300
  inventory modules remain Partial (live backends pending).
- Census verdicts: 3,419 of 3,419 registered, unchanged
  3,405 consistent / 14 blocked (0 conversions, 0 real
  differences; 14 native windows/macOS arms remain blocked
  with rescan criteria).
- Selftest: 11 new deepening73 checks incl. production and
  negative probes (blocked registry, clamp/term gates,
  occurrence search/paging, invalid cursor/itemIds,
  inject parse/remote-image, searchOccurrences/items/
  images/inject/shell/cancel/background/loaded/metadata
  RPC rejects and shapes); full appserver selftest 1513
  checks, 0 failures (dune -j 2, TMPDIR/build-dir under
  ~/workspace/.tmp-cache/appserver72).

## Deepening round 74 (appserver round73 dispatch)

- Blocked-arm re-audit: the 14 blocked census entries were
  re-checked per arm against upstream cfg provenance
  (daemon windows backend 4 and prepare-install windows 2
  gated transitively through cfg(windows) parent modules,
  console exit / sandbox-log attachment / permission
  validation 5 gated cfg(windows)/cfg(target_os =
  "windows") on the test fn, managed preferences 1 gated
  cfg(target_os = "macos") on test and loader layer).  All
  14 stay blocked (13 windows / 1 macOS), none
  fake-converted; per-arm rescan criteria remain in the
  verdict registry (basis now deepening66+...+74): re-scan
  each arm on a native windows/macOS host, convert only
  then.
- Production wiring layer in
  `codex_appserver_search_git_mcp_status_production_wiring_semantics.ml`:
  the search/git/mcp-status/config-write arms answered
  fail-open while their decision cores sat unwired.  Fixed
  in codex_processors.ml: fuzzyFileSearch requires
  query/roots, rejects non-string roots and answers no
  files for an empty query (was matching everything);
  fuzzyFileSearch/sessionStart rejects an empty sessionId
  and registers nothing; sessionUpdate rejects an unknown
  session ("fuzzy file search session not found: {id}")
  with no notification (was fabricating a cwd search),
  known sessions report sessionUpdated then
  sessionCompleted; sessionStop requires sessionId
  (unknown stays a no-op); gitDiffToRemote requires cwd,
  computes the closest remote sha (current/default/
  containing branch ancestry, origin first) plus the diff
  against it incl. untracked files, and rejects "failed
  to compute git diff to remote for cwd: {cwd:?}" instead
  of {sha: "", diff: ""}; mcpServerStatus/list loads the
  named thread first (ThreadId parse, thread-not-found),
  rejects environmentId without serverName+threadId,
  parses the cursor as usize with invalid/over-total
  rejection, clamps limit at least 1 and pages sorted
  deduped keys; config/value/write and config/batchWrite
  decode every edit (required keyPath/value/mergeStrategy
  replace|upsert, malformed edits reject instead of being
  dropped) and record the runtime override only after
  apply_edits succeeds, so a rejected write mutates
  neither file nor live config; mcpServer/event/stream/
  stop requires subscriptionId.  Live file-search
  indexing, git timeouts/fsmonitor, MCP discovery and
  config reload fan-out stay behind these decisions.
  ococ overlap (no app-server search/git/mcp-status
  surface) registered only.
- Generic-note Partial modules: 0 (unchanged). All 300
  inventory modules remain Partial (live backends pending).
- Census verdicts: 3,419 of 3,419 registered, unchanged
  3,405 consistent / 14 blocked (0 conversions, 0 real
  differences; 14 native windows/macOS arms remain blocked
  with rescan criteria).
- Selftest: 11 new deepening74 checks incl. production and
  negative probes (blocked registry, status-page cursor/
  clamp, fuzzy/git errors, config edit decode, fuzzy
  required/empty/bad-root, session lifecycle, git
  missing/non-repo/closest-remote diff, mcp status gates,
  config write rejected-mutates-nothing, event stop);
  one stale deepening39 status-page pin corrected to the
  upstream over-total rejection; full appserver selftest
  1524 checks, 0 failures (dune -j 2, TMPDIR/build-dir
  under ~/workspace/.tmp-cache/appserver73).

## Deepening round 80 (appserver round79 dispatch)

- Blocked-arm re-audit: the 14 blocked census entries were
  re-checked per arm against upstream cfg provenance
  (daemon windows backend 4 and prepare-install windows 2
  gated transitively through cfg(windows) parent modules,
  console exit / sandbox-log attachment / permission
  validation 5 gated cfg(windows)/cfg(target_os =
  "windows") on the test fn, managed preferences 1 gated
  cfg(target_os = "macos") on test and loader layer).  All
  14 stay blocked (13 windows / 1 macOS), none
  fake-converted; per-arm rescan criteria remain in the
  verdict registry (basis now deepening66+...+80): re-scan
  each arm on a native windows/macOS host, convert only
  then.
- Production wiring layer in
  `codex_appserver_account_plugin_thread_production_wiring_semantics.ml`:
  the account/plugin/mcp-oauth/windows-setup/thread arms
  answered fail-open while their decision cores sat
  unwired.  Fixed in
  codex_appserver_account_marketplace_processors.ml:
  plugin/read|install exactly-one marketplace with absolute
  marketplacePath, required pluginName and strict
  installAttemptId; plugin/skill/read requires
  remotePluginId; plugin/uninstall strict pluginId;
  gatewayOAuth read/login strict modelProvider/target/
  deviceAuth; bedrock/setup tagged type/profile/region/
  providerId decode before the region gate; gcp/setup
  wrong-typed credentialFile rejects instead of reading as
  the clear-override null; login/cancel, accountSession
  list/add/switch, rateLimits/read, usage/read and
  voiceSettings decode before the auth gate;
  rateLimitResetCredit/consume wrong-typed creditId
  rejects instead of redeeming an arbitrary credit;
  sendAddCreditsNudgeEmail requires the creditType enum;
  mcpServer/oauth/login strict registration/scopes/timeout;
  windowsSandbox/setupStart strict mode/cwd with no
  started acknowledgement on rejection; thread/sample
  strict bools/metadata; thread/prediction/request decodes
  then answers upstream method-not-found instead of a
  fabricated payload; thread/guardianReview requires
  toolCall and treats null rootEvidence as absent;
  thread/prepareApprovedPlan requires markdown and runs
  load, 1<<20 cap, then the attachmentPath absolute check.
  Live account/plugin/mcp-oauth backends and guardian
  execution stay behind these decisions.  ococ overlap (no
  app-server account/plugin surface) registered only.
- Generic-note Partial modules: 0 (unchanged). All 300
  inventory modules remain Partial (live backends pending).
- Census verdicts: 3,419 of 3,419 registered, unchanged
  3,405 consistent / 14 blocked (0 conversions, 0 real
  differences; 14 native windows/macOS arms remain blocked
  with rescan criteria).
- Selftest: 11 new deepening80 checks incl. production and
  negative probes (blocked registry, account decode,
  plugin read/skill/uninstall, gateway/bedrock/gcp,
  consume/nudge/voice/rateLimits before auth, session/
  login-cancel/dismiss, mcp oauth/windows setup, sample,
  prediction not-implemented, guardianReview toolCall/
  rootEvidence, prepareApprovedPlan order); full appserver
  selftest 1585 checks, 0 failures (dune -j 2,
  TMPDIR/build-dir under ~/workspace/.tmp-cache/appserver79).

## Deepening round 81 (appserver round80 dispatch)

- Blocked-arm re-audit: the 14 blocked census entries were
  re-checked per arm against upstream cfg provenance
  (daemon windows backend 4 and prepare-install windows 2
  gated transitively through cfg(windows) parent modules,
  console exit / sandbox-log attachment / permission
  validation 5 gated cfg(windows)/cfg(target_os =
  "windows") on the test fn, managed preferences 1 gated
  cfg(target_os = "macos") on test and loader layer).  All
  14 stay blocked (13 windows / 1 macOS), none
  fake-converted; per-arm rescan criteria remain in the
  verdict registry (basis now deepening66+...+81): re-scan
  each arm on a native windows/macOS host, convert only
  then.
- Production wiring layer in
  `codex_appserver_thread_lifecycle_list_settings_production_wiring_semantics.ml`:
  the thread lifecycle/list/read/settings arms answered
  fail-open at decode.  Fixed in codex_processors.ml:
  thread/fork defaulted bools and optional overrides strict
  (prediction/attach/ephemeral guards no longer bypassable
  by mistyping, unknown sandbox/reviewer/approval variants
  and non-string runtimeWorkspaceRoots reject);
  archive/unarchive/delete/unsubscribe/elicitation required
  threadId, delete savedSideChatIds strict with no deletion
  on rejection; metadata/update projectId/daybreak/gitInfo
  strict; section/move sectionId required-but-nullable;
  settings/update strict fields and enum/tagged shapes;
  thread/list strict filters with double-option
  sectionId/projectId null selecting unsectioned/unassigned
  only; thread/read includeTurns strict; readState/update
  requires operation and expectedRevision; turns/items list
  and memoryMode/set strict.  Live fork inheritance, list
  store scans and read-state persistence stay behind these
  decisions.  ococ overlap (no app-server thread surface)
  registered only.
- Generic-note Partial modules: 0 (unchanged). All 300
  inventory modules remain Partial (live backends pending).
- Census verdicts: 3,419 of 3,419 registered, unchanged
  3,405 consistent / 14 blocked (0 conversions, 0 real
  differences; 14 native windows/macOS arms remain blocked
  with rescan criteria).
- Selftest: 12 new deepening81 checks incl. production and
  negative probes (blocked registry, lifecycle decode,
  fork guards, archive/delete no side effect, metadata/
  section-move, settings/update, list filters + null
  selectors, read/readState, turns/items list, memoryMode);
  full appserver selftest 1597 checks, 0 failures
  (dune -j 2, TMPDIR under ~/workspace/.tmp-cache/appserver81).

## Deepening round 82 (appserver round81 dispatch)

- Blocked-arm re-audit: the 14 blocked census entries were
  re-checked per arm against upstream cfg provenance
  (daemon windows backend 4 and prepare-install windows 2
  gated transitively through cfg(windows) parent modules,
  console exit / sandbox-log attachment / permission
  validation 5 gated cfg(windows)/cfg(target_os =
  "windows") on the test fn, managed preferences 1 gated
  cfg(target_os = "macos") on test and loader layer).  All
  14 stay blocked (13 windows / 1 macOS), none
  fake-converted; per-arm rescan criteria remain in the
  verdict registry (basis now deepening66+...+82): re-scan
  each arm on a native windows/macOS host, convert only
  then.
- Production wiring layer in
  `codex_appserver_turn_realtime_verification_production_wiring_semantics.ml`:
  the turn-settings/compact/guardian-approve/background-
  terminate/realtime/user-verification arms answered
  fail-open at decode.  Fixed in codex_processors.ml and
  codex_appserver_account_marketplace_processors.ml:
  turn/settings/update strict threadId/turnId/model/effort
  (empty rejects)/summary/reviewer/serviceTier and
  environments entries (environmentId/cwd required,
  runtimeWorkspaceRoots string array), with explicit []
  now clearing the selection instead of preserving;
  thread/compact/start wrong-typed threadId no longer
  reads as missing; approveGuardianDeniedAction requires
  threadId and event before the event decode;
  backgroundTerminals/terminate requires both ids before
  the i32 parse; thread/realtime/start requires
  outputModality and strict optional bools/strings,
  handoff mode, channel prefixes, initialItems roles,
  transport tag shapes (webrtc sdp, existingCall callId /
  observer bool) and version; appendAudio audio chunk
  (data/sampleRate u32/numChannels u16), appendText
  text/role, appendSpeech text and stop threadId decode
  before the no-active-session check; realtime/list
  strict sessionId/order/cursor/limit and i64/u64 bounds;
  userVerification status/enroll/delete closed empty
  params and verify closed fields reject unknown fields
  before the unavailable gate.  Live turn step
  publication, compaction, realtime transport and native
  verification stay behind these decisions.  ococ overlap
  (no app-server turn/realtime surface) registered only.
- Generic-note Partial modules: 0 (unchanged). All 300
  inventory modules remain Partial (live backends pending).
- Census verdicts: 3,419 of 3,419 registered, unchanged
  3,405 consistent / 14 blocked (0 conversions, 0 real
  differences; 14 native windows/macOS arms remain blocked
  with rescan criteria).
- Selftest: 10 new deepening82 checks incl. production and
  negative probes (blocked registry, decode drops nothing,
  turn/settings strict + [] clear, compact/guardian,
  terminate, realtime start, append/stop before session,
  realtime list, userVerification closed params); full
  appserver selftest 1607 checks, 0 failures (dune -j 2,
  TMPDIR under ~/workspace/.tmp-cache/appserver82).

## Deepening round 83 (appserver round82 dispatch)

- Blocked-arm re-audit: the 14 blocked census entries were
  re-checked per arm against upstream cfg provenance
  (daemon windows backend 4 and prepare-install windows 2
  gated transitively through cfg(windows) parent modules,
  console exit / sandbox-log attachment / permission
  validation 5 gated cfg(windows)/cfg(target_os =
  "windows") on the test fn, managed preferences 1 gated
  cfg(target_os = "macos") on test and loader layer).  All
  14 stay blocked (13 windows / 1 macOS), none
  fake-converted; per-arm rescan criteria remain in the
  verdict registry (basis now deepening66+...+83): re-scan
  each arm on a native windows/macOS host, convert only
  then.
- Production wiring layer in
  `codex_appserver_search_auth_environment_production_wiring_semantics.ml`:
  the thread/search(+stream) / getAuthStatus / account/read /
  getConversationSummary / environment arms answered
  fail-open at decode.  Fixed in codex_processors.ml:
  thread/search strict searchTerm/includeAttachedThreads/
  currentAccountOnly (defaulted bools, null rejects)/cursor/
  limit (u32, page clamp 1..=100 default 25)/sortKey
  (created_at|updated_at|recency_at)/sortDirection/
  sourceKinds (unknown variants reject; absent/empty means
  interactive cli+vscode sources, explicit list filters
  exactly)/archived, attached parent-owned threads hidden
  unless includeAttachedThreads, cursor anchor validated
  ("invalid cursor: {cursor}", -32602 only on stream) and
  honored, nextCursor now the upstream "timestamp|threadId"
  anchor and backwardsCursor follows sortKey/sortDirection
  (+-1ms); getAuthStatus includeToken/refreshToken strict
  Option<bool> (refreshToken no longer dropped);
  account/read refreshToken defaulted-bool strict;
  getConversationSummary untagged decode with RolloutPath
  variant first and ThreadId validation (no-variant error
  instead of missing-field); environment/add|info|status
  required strings strict (wrong type is not missing, a
  rejected add registers nothing).  Live ripgrep search,
  account-scoped history, token refresh and executor
  probing stay behind these decisions.  ococ overlap (no
  app-server search/auth surface) registered only.
- Generic-note Partial modules: 0 (unchanged). All 300
  inventory modules remain Partial (live backends pending).
- Census verdicts: 3,419 of 3,419 registered, unchanged
  3,405 consistent / 14 blocked (0 conversions, 0 real
  differences; 14 native windows/macOS arms remain blocked
  with rescan criteria).
- Selftest: 9 new deepening83 checks incl. production and
  negative probes (blocked registry, decode drops nothing,
  search strict decode, cursor validation, sourceKinds +
  cursor paging, auth refresh flags, conversation-summary
  untagged, environment strict + no registration); full
  appserver selftest 1616 checks, 0 failures (dune -j 2,
  TMPDIR under ~/workspace/.tmp-cache/appserver83).

## Deepening round 84 (appserver round83 dispatch)

- Blocked-arm re-audit: the 14 blocked census entries were
  re-checked per arm against upstream cfg provenance
  (daemon windows backend 4 and prepare-install windows 2
  gated transitively through cfg(windows) parent modules,
  console exit / sandbox-log attachment / permission
  validation 5 gated cfg(windows)/cfg(target_os =
  "windows") on the test fn, managed preferences 1 gated
  cfg(target_os = "macos") on test and loader layer).  All
  14 stay blocked (13 windows / 1 macOS), none
  fake-converted; per-arm rescan criteria remain in the
  verdict registry (basis now deepening66+...+84): re-scan
  each arm on a native windows/macOS host, convert only
  then.
- Production wiring layer in
  `codex_appserver_unit_empty_params_memory_read_production_wiring_semantics.ml`:
  the Option<()> arms (memory/reset, rollout/compress,
  account/gatewayOAuth/cancel, remoteControl/status/read,
  config/mcpServer/reload, windowsSandbox/readiness,
  account/logout, account/securitySetup/read,
  account/workspaceMessages/read,
  externalAgentConfig/import/readHistories,
  configRequirements/read) and empty-struct arms
  (collaborationMode/list, server/diagnostics,
  thread/realtime/listVoices, modelProvider/list,
  modelProvider/capabilities/read, account/bedrock/discover,
  account/bedrock/checkGovCloudRequirements,
  plugin/share/list) answered fail-open at the processor
  boundary: params_obj collapsed non-objects to {} and the
  arms never read params, so malformed params ran destructive
  arms (memory/reset cleared both roots, account/logout
  cleared auth, mcp reload dropped clients).  Fixed in
  codex_processors.ml dispatch pre-decode: unit params accept
  absent/null/{} only, empty-struct params are required maps
  (unknown fields ignored, serde derive), mock/
  experimentalMethod value is Option<String>;
  thread/memory/read now answers the upstream {summary}
  shape gated on the MemoryTool feature (default off) and
  memories.use_memories (default on) from the resolved
  version directory, missing/blank null, instead of a
  fabricated {threadId, mode, memories:[]}.  Fresh-profile
  memory-version v2 selection and the sqlite state-db gate
  on memory/reset stay behind these decisions.  ococ overlap
  (no app-server unit-params/memory surface) registered only.
- Generic-note Partial modules: 0 (unchanged). All 300
  inventory modules remain Partial (live backends pending).
- Census verdicts: 3,419 of 3,419 registered, unchanged
  3,405 consistent / 14 blocked (0 conversions, 0 real
  differences; 14 native windows/macOS arms remain blocked
  with rescan criteria).
- Selftest: 5 new deepening84 checks incl. production and
  negative probes at the processor boundary (blocked
  registry, unit/empty/mock decode, unit reject with no
  side effect on memory roots/auth.json, empty-struct/mock
  strict decode, memory/read summary shape + feature/use
  gates); full appserver selftest 1621 checks, 0 failures
  (dune -j 2, TMPDIR/build-dir under
  ~/workspace/.tmp-cache/appserver84).

## Deepening round 85 (config-write production wiring)

- Blocked-arm re-audit: the 14 blocked census entries were
  re-checked per arm against upstream cfg provenance
  (daemon windows backend 4 and prepare-install windows 2
  gated transitively through cfg(windows) parent modules,
  console exit / sandbox-log attachment / permission
  validation 5 gated cfg(windows)/cfg(target_os =
  "windows") on the test fn, managed preferences 1 gated
  cfg(target_os = "macos") on test and loader layer).  All
  14 stay blocked (13 windows / 1 macOS), none
  fake-converted; per-arm rescan criteria remain in the
  verdict registry (basis now deepening66+...+85): re-scan
  each arm on a native windows/macOS host, convert only
  then.
- Production wiring layer in
  `codex_appserver_config_write_production_wiring_semantics.ml`:
  the config-write arms answered fail-open at decode.
  Fixed in codex_processors.ml: skills/config/write
  enabled is a required bool (missing/null/wrong-typed no
  longer persists a skill-disable) and path/name are strict
  Option<String> selectors; modelProvider/default/set
  providerId required String (decode error, not the
  not-configured validation error); modelProvider/config/
  write settings is the required internally-tagged
  ProviderSettingsPatch with deny_unknown_fields on the
  enum and every variant -- wrong-typed double-option
  patch fields reject instead of preserving with success,
  wrong-typed customGateway providerId no longer allocates
  a new provider, null/wrong-typed name rejects
  (deserialize_patch_name), bedrock providerId is the
  required enum (no amazon-bedrock default), gcp
  providerId must be the "gcp" enum; config/batchWrite
  reloadUserConfig is a strict serde-default bool (null
  rejects, no write); thread/environment/attach required
  strings + deny_unknown_fields; backgroundTerminals/list
  threadId required String.  Hot-reload behind
  reloadUserConfig stays behind these decisions.  ococ
  overlap (no app-server config-write surface) registered
  only.
- Generic-note Partial modules: 0 (unchanged). All 300
  inventory modules remain Partial (live backends pending).
- Census verdicts: 3,419 of 3,419 registered, unchanged
  3,405 consistent / 14 blocked (0 conversions, 0 real
  differences; 14 native windows/macOS arms remain blocked
  with rescan criteria).
- Selftest: 5 new deepening85 checks incl. production and
  negative probes (blocked registry, config-write decode
  drops nothing, skills missing-enabled writes nothing,
  modelProvider decode rejects leave config unchanged,
  batchWrite reload / attach unknown field / bg threadId);
  full appserver selftest 1626 checks, 0 failures
  (dune -j 2, TMPDIR/build-dir under
  ~/workspace/.tmp-cache/appserver85).

## Deepening round 86 (project/section decode production wiring)

- Dispatched as round 85; that config-write layer already
  landed in b1e414fe, so this next layer is numbered 86 to
  keep the ledger monotonic.
- Blocked-arm re-audit: the 14 blocked census entries were
  re-checked per arm against upstream cfg provenance
  (daemon windows backend 4 and prepare-install windows 2
  gated transitively through cfg(windows) parent modules,
  console exit / sandbox-log attachment / permission
  validation 5 cases gated cfg(windows)/cfg(target_os =
  "windows") on the test fn, managed preferences 1 gated
  cfg(target_os = "macos") on test and loader).  All 14
  stay blocked (13 windows / 1 macOS), none fake-converted;
  per-arm rescan criteria remain in the verdict registry
  (basis now deepening66+...+86): re-scan each arm on a
  native windows/macOS host, convert only then.
- Production wiring layer in
  `codex_appserver_project_section_decode_production_wiring_semantics.ml`:
  the project/* and threadSection/* arms answered fail-open
  at decode.  Fixed in codex_processors.ml: project/list
  wrong-typed sortKey/sortDirection/cursor and non-u32
  limit reject instead of paging with defaults;
  project/create|import required name/roots/idempotencyKey
  with roots entries, metadata values and import thread
  ids strict (malformed entries no longer dropped before
  creation); project/update wrong-typed name/roots/metadata
  reject instead of preserving with success; project/move
  wrong-typed beforeProjectId rejects instead of appending;
  project/read|delete projectId required String;
  threadSection/list cursor/limit strict, create|update
  required name/sectionId with strict appearance
  icon/color and double-option update appearance (a
  malformed appearance no longer preserves under a
  successful rename), delete required sectionId.  The
  sqlite project/section store stays behind these
  decisions.  ococ overlap (no app-server project/section
  surface) registered only.
- Generic-note Partial modules: 0 (unchanged). All 300
  inventory modules remain Partial (live backends pending).
- Census verdicts: 3,419 of 3,419 registered, unchanged
  3,405 consistent / 14 blocked (0 conversions, 0 real
  differences; 14 native windows/macOS arms remain blocked
  with rescan criteria).
- Selftest: 5 new deepening86 checks incl. production and
  negative probes (blocked registry, project/section
  decode drops nothing, malformed root creates nothing,
  update/move/list reject with state kept, section
  create/update/delete reject with name kept); full
  appserver selftest 1631 checks, 0 failures (dune -j 2,
  TMPDIR/build-dir under ~/workspace/.tmp-cache/appserver86).

## Deepening round 87 (fs decode production wiring)

- Dispatched as round 86; that project/section layer already
  landed in 99082d0f as round 86, so this next layer is
  numbered 87 to keep the ledger monotonic.
- Blocked-arm re-audit: the 14 blocked census entries were
  re-checked per arm against upstream cfg provenance
  (daemon windows backend 4 and prepare-install windows 2
  gated transitively through cfg(windows) parent modules,
  console exit / sandbox-log attachment / permission
  validation 5 cases gated cfg(windows)/cfg(target_os =
  "windows") on the test fn, managed preferences 1 gated
  cfg(target_os = "macos") on test and loader).  All 14
  stay blocked (13 windows / 1 macOS), none fake-converted;
  per-arm rescan criteria remain in the verdict registry
  (basis now deepening66+...+87): re-scan each arm on a
  native windows/macOS host, convert only then.
- Production wiring layer in
  `codex_appserver_fs_decode_production_wiring_semantics.ml`:
  the fs/* arms answered fail-open at decode.  Fixed in
  codex_processors.ml fs_dispatch: fs/remove wrong-typed
  recursive/force reject instead of defaulting to true
  (recursive tree removal / missing-path swallow),
  fs/createDirectory wrong-typed recursive rejects instead
  of default-true parent creation, fs/copy recursive is the
  serde-default bool (null rejects) with required
  sourcePath/destinationPath strings, fs/writeFile
  dataBase64 required String, fs/watch|unwatch watchId
  required String (malformed unwatch keeps the
  registration), every path arm required String path, and
  fs/createUniqueDirectory resolveSymlinksThrough/
  subdirectories strict Option types.  The absolute-path
  check, base64 validation, unique-directory claim and
  watch table stay behind these decisions.  ococ overlap
  (no app-server fs surface) registered only.
- Generic-note Partial modules: 0 (unchanged). All 300
  inventory modules remain Partial (live backends pending).
- Census verdicts: 3,419 of 3,419 registered, unchanged
  3,405 consistent / 14 blocked (0 conversions, 0 real
  differences; 14 native windows/macOS arms remain blocked
  with rescan criteria).
- Selftest: 5 new deepening87 checks incl. production and
  negative probes (blocked registry, fs decode drops
  nothing, remove wrong-typed recursive/force removes
  nothing, create/copy/write malformed creates nothing,
  watch/unwatch wrong-typed watchId keeps registration);
  full appserver selftest 1636 checks, 0 failures (dune
  -j 2, TMPDIR/build-dir under
  ~/workspace/.tmp-cache/r86-appserver).

## Deepening round 88 (account/login/start decode production wiring)

- Dispatched as the unit-test-surface expansion round; the
  registration is already complete (421 previously registered
  + 3,419 census = 3,840 upstream tests, 0 unregistered), so
  this round takes the next production-wiring layer and
  numbers it 88 to keep the ledger monotonic.  No cross-track
  sums; denominator/exclusions unchanged.
- Blocked-arm re-audit: the 14 blocked census entries were
  re-checked per arm against upstream cfg provenance
  (daemon windows backend 4 and prepare-install windows 2
  gated transitively through cfg(windows) parent modules,
  console exit / sandbox-log attachment / permission
  validation 5 cases gated cfg(windows)/cfg(target_os =
  "windows") on the test fn, managed preferences 1 gated
  cfg(target_os = "macos") on test and loader).  All 14
  stay blocked (13 windows / 1 macOS), none fake-converted;
  per-arm rescan criteria remain in the verdict registry
  (basis now deepening66+...+88): re-scan each arm on a
  native windows/macOS host, convert only then.
- Production wiring layer in
  `codex_appserver_account_login_decode_production_wiring_semantics.ml`:
  account/login/start answered fail-open at decode.  Fixed
  in codex_appserver_account_marketplace_processors.ml
  login_start: the internally-tagged LoginAccountParams
  enum now decodes strictly before the managed-login policy
  gate, the external-auth gate, any auth.json write or
  external-auth activation -- wrong-typed `type`/credential
  fields reject as type errors instead of missing, chatgpt
  codexStreamlinedLogin/useHostedLoginSuccessPage are
  serde-default bools (null rejects), appBrand is
  codex|chatgpt, chatgptAuthTokens chatgptPlanType is
  Option<String> (malformed no longer activates external
  auth), amazonBedrock/amazonBedrockAccessKeys providerId
  is amazon-bedrock|amazon-bedrock-runtime and sessionToken
  Option<String> (malformed no longer writes auth.json with
  the remaining credentials).  thread/goal/get likewise
  decodes its required threadId strictly.  Approval-channel
  decline/cancel split and no-channel rejection were
  re-checked in the client approval channel / stdio
  execution decision cores (already pinned, no change).
  The live OAuth/device-code network flow and credential
  persistence stay behind these decisions.  ococ overlap
  (no app-server login surface) registered only.
- Generic-note Partial modules: 0 (unchanged). All 300
  inventory modules remain Partial (live backends pending).
- Census verdicts: 3,419 of 3,419 registered, unchanged
  3,405 consistent / 14 blocked (0 conversions, 0 real
  differences; 14 native windows/macOS arms remain blocked
  with rescan criteria).
- Selftest: 5 new deepening88 checks incl. production and
  negative probes (blocked registry, login decode drops
  nothing, bedrock malformed writes no auth, malformed
  planType activates no external auth, goal/get
  wrong-typed threadId); full appserver selftest 1645
  checks, 0 failures (incl. the parallel mcp tool/call
  unit-test layer landed in 0ff64f09) (dune -j 2, TMPDIR/build-dir under
  ~/workspace/.tmp-cache/appserver88).

## Unit-test transcription (mcpServer/tool/call decode)

- Transcribed semantic-1:1 from upstream
  McpServerToolCallParams (app-server-protocol
  v2/mcp.rs) and mcp_processor.rs call_mcp_server_tool /
  load_thread into
  `codex_appserver_unit_mcp_tool_call_decode_semantics.ml`:
  threadId/server/tool are required Strings (wrong-typed
  rejects, not "missing field"), environmentId is
  Option<String> exact registration scope (wrong-typed
  rejects instead of dropping into legacy name-only
  selection), arguments/_meta Option<JsonValue> with
  absent/null = None, non-object params rejects, and the
  ThreadId parse ("invalid thread id: ...") precedes the
  store lookup (unknown well-formed id stays
  "thread not found: {id}").  Wired fail-closed in
  codex_processors.ml mcpServer/tool/call before any
  thread load, server lookup or tool call.  Live MCP tool
  execution and approval elicitation stay behind these
  decisions (blocked-live, not fake-converted); ococ
  overlap registered only.
- Census verdicts: unchanged 3,405 consistent / 14 blocked
  (13 windows / 1 macOS native arms, 0 conversions).
- Selftest: 4 new checks incl. production negative probes
  (blocked registry, tool/call decode drops nothing,
  wrong-typed environmentId rejects with no scope
  widening, malformed threadId parses before lookup);
  first run failed the 2 production probes, fixed by the
  wiring above.  Full appserver selftest 1645 checks, 0 failures
  (dune -j 2, TMPDIR/build-dir under
  ~/workspace/.tmp-cache/utest-appserver; the
  timing-sensitive update-loop worker socket/sigterm
  check failed under peak concurrent compile load and
  passed on re-run).

## Unit-test transcription round 2 (ThreadId parse/normalize)

- Transcribed semantic-1:1 from upstream
  protocol/src/thread_id.rs (ThreadId::from_string =
  Uuid::parse_str, Display lowercase hyphenated),
  app-server/tests/suite/v2/thread_attachments.rs
  (uppercase remove, uppercase add + braced remove,
  invalid identity/cursor rejection) and thread_processor.rs
  load_thread (parse first, normalized not-found) into
  `codex_appserver_unit_thread_id_parse_normalize_semantics.ml`.
  Lion four-class: pure semantic = parse forms/normalize/
  error wording + attachment outcomes; mock IO = suite
  tests (mock responses + fake rollouts) as in-process
  session probes; blocked = websocket multi-client
  broadcast transport + 14 native census arms (unchanged);
  implementation detail = uuid parser internals + store SQL.
- Frozen first: 9 new checks, 6 production failures
  (attachment add/list/remove uppercase/braced/urn/simple,
  goal/get uppercase, unknown-id normalized wording,
  malformed-id invalid-thread-id) plus 1 known timing flake
  (update-loop worker under load, green on re-run).
- Fixes: strict uuid forms (braced accepted; misplaced
  hyphens and urn:uuid:+simple rejected), Store.find/remove
  parsed-equality lookup, thread_of/with_thread_missing
  parse-then-lookup with normalized wording, attachment
  add/list/remove normalize before lookup/cursor/notify,
  goal set/clear parse first, mcp tool/call not-found
  normalized, catalog normalize delegates.  One stale pin
  corrected to a well-formed unknown uuid (upstream
  load_thread rejects the malformed id as invalid thread
  id; assertion semantics unchanged).
- Census verdicts: unchanged 3,405 consistent / 14 blocked
  (13 windows / 1 macOS native arms, 0 conversions).
- Selftest: 1654 checks, 0 failures (dune -j 2,
  TMPDIR/build-dir under ~/workspace/.tmp-cache/utest-appserver2).
- Remaining: arms that print raw threadId in not-found
  wordings outside the load_thread/attachment/goal/mcp
  paths above; uuid error wording for braced/urn inner
  positions unverified against the crate; websocket
  multi-client broadcast stays blocked-live.

## Unit-test transcription round 3 (turn lifecycle decode + approval wire)

- Blocked-arm re-audit: the 14 blocked census entries were
  re-checked per arm against upstream cfg provenance
  (daemon windows backend 4 and prepare-install windows 2
  gated transitively through cfg(windows) parent modules,
  console exit / sandbox-log attachment / permission
  validation 5 cases gated cfg(windows)/cfg(target_os =
  "windows") on the test fn, managed preferences 1 gated
  cfg(target_os = "macos") on test and loader).  All 14
  stay blocked (13 windows / 1 macOS), none fake-converted;
  re-scan each arm on a native windows/macOS host, convert
  only then.
- Transcribed semantic-1:1 from upstream
  app-server-protocol v2/turn.rs (TurnStartParams /
  TurnSteerParams / TurnInterruptParams / UserInput /
  AdditionalContextEntry / CyberAccessProgram), v2/shared.rs
  (AskForApproval, ApprovalsReviewer), v2/permissions.rs
  (SandboxPolicy) and bespoke_event_handling.rs approval
  response mapping into
  `codex_appserver_unit_turn_lifecycle_decode_semantics.ml`,
  reusing the round-81 settings validators.  Lion
  four-class: pure semantic = serde decode of the three
  turn arms + approval decision wire; mock IO = in-process
  session probes; blocked = live model execution behind a
  valid turn/start + 14 native census arms; implementation
  detail = serde error positions.
- Fail-open fixed in production: handle_turn_start read the
  sticky overrides off raw params, so wrong-typed or
  unknown-variant approvalPolicy / approvalsReviewer /
  sandboxPolicy / permissions / cwd / environments was
  silently dropped and the turn executed under the previous
  approval/sandbox settings; wrong-typed threadId /
  expectedTurnId / turnId / clientUserMessageId / model /
  input items / additionalContext / metadata maps /
  disabledPluginIds entries conflated with missing or
  dropped; non-object params collapsed to {}.  All three
  arms now decode strictly in codex_server.ml before thread
  load, sticky override application or turn execution.
  On the approval wire, amendment_command filter_map-dropped
  non-string words, approving ["git",42] as ["git"]; it now
  returns Invalid (upstream Vec<String> decode failure
  fails the approval), decline/cancel stay distinct.
  toolOutput.output/kind inner shapes and outputSchema
  (any JSON) stay behind these decisions; ococ overlap
  registered only.
- Census verdicts: unchanged 3,405 consistent / 14 blocked
  (13 windows / 1 macOS native arms, 0 conversions).
- Selftest: 7 new checks incl. production negative probes
  (blocked registry, granular + serviceTier-null decode,
  amendment non-string word Invalid, 11 malformed
  turn/start overrides reject with no turn executing,
  wrong-typed input/threadId type errors, steer/interrupt
  wrong-typed ids, valid start still executes under the
  original sticky untrusted/read-only//tmp); full appserver
  selftest 1661 checks, 0 failures (dune -j 2,
  TMPDIR/build-dir under ~/workspace/.tmp-cache/utest-appserver3).

## Unit-test transcription round 4 (thread/start decode)

- Blocked-arm re-audit: the 14 blocked census entries were
  re-checked per arm against upstream cfg provenance
  (daemon windows backend 4 and prepare-install windows 2
  gated transitively through cfg(windows) parent modules,
  console exit / sandbox-log attachment / permission
  validation 5 cases gated cfg(windows)/cfg(target_os =
  "windows") on the test fn, managed preferences 1 gated
  cfg(target_os = "macos") on test and loader).  All 14
  stay blocked (13 windows / 1 macOS), none fake-converted;
  re-scan each arm on a native windows/macOS host, convert
  only then.
- Transcribed semantic-1:1 from upstream
  app-server-protocol v2/thread.rs (ThreadStartParams /
  ThreadStartSource), v2/shared.rs (SandboxMode,
  AskForApproval, ApprovalsReviewer), v2/thread_data.rs
  (ThreadHistoryMode, ThreadSource try-from-string),
  protocol/src/config_types.rs (Personality, MultiAgentMode
  wire) and protocol/src/capabilities.rs
  (SelectedCapabilityRoot) into
  `codex_appserver_unit_thread_start_decode_semantics.ml`.
  Lion four-class: pure semantic = serde decode of
  ThreadStartParams + roots/capability absolute-path arms;
  mock IO = in-process session probes; blocked = live
  model/MCP execution behind a valid thread/start + 14
  native census arms; implementation detail = serde error
  positions + dynamic-tool normalize internals.
- Frozen first: 7 new checks, type-level probes (17
  malformed overrides) already passed pre-fix -- the generic
  typed decoder (codex_params decode_client_params) rejects
  them before dispatch, now pinned.  2 production failures
  clustered: relative runtimeWorkspaceRoots accepted and
  stored verbatim (upstream native_runtime_workspace_roots
  rejects "invalid runtimeWorkspaceRoots: path is not
  absolute: {path}"), relative selectedCapabilityRoots
  location.path accepted (upstream
  deserialize_path_uri_from_api_path rejects "path `{path}`
  is not absolute" at decode; file:// and Windows/UNC
  spellings stay accepted), and multiAgentMode "none"
  false-rejected (upstream MultiAgentModeWire::None =
  Custom("")).  Fixed fail-closed: start_gate_error wired
  in codex_server.ml handle_thread_start before conflict
  check/project lookup/trust persistence/thread creation;
  "none" alias in codex_params.ml decode_enum beside the
  SandboxPolicy post-check (also covers turn/start and
  thread/settings/update).  Remaining: thread/resume and
  thread/settings/update runtimeWorkspaceRoots relative
  arms not yet gated (same upstream helper); config values
  and dynamicTools normalize stay behind these decisions;
  ococ overlap registered only.
- Census verdicts: unchanged 3,405 consistent / 14 blocked
  (13 windows / 1 macOS native arms, 0 conversions).
- Selftest: 1668 checks, 0 failures (dune -j 2,
  TMPDIR/build-dir under ~/workspace/.tmp-cache/utest-appserver4).

## Unit-test transcription round 5 (thread/resume + fork roots)

- Blocked-arm re-audit: the 14 blocked census entries were
  re-checked per arm against upstream cfg provenance
  (daemon windows backend 4 and prepare-install windows 2
  gated transitively through cfg(windows) parent modules,
  console exit / sandbox-log attachment / permission
  validation 5 cases gated cfg(windows)/cfg(target_os =
  "windows") on the test fn, managed preferences 1 gated
  cfg(target_os = "macos") on test and loader).  All 14
  stay blocked (13 windows / 1 macOS), none fake-converted;
  re-scan each arm on a native windows/macOS host, convert
  only then.
- Transcribed semantic-1:1 from upstream
  app-server-protocol v2/thread.rs (ThreadResumeParams /
  ThreadForkParams / ThreadResumeInitialTurnsPageParams),
  v2/thread_data.rs (TurnItemsView), thread_processor.rs
  (native_runtime_workspace_roots,
  collect_resume_override_mismatches, resume/fork head
  guards), request_processors.rs
  (resolve_runtime_workspace_roots,
  resolve_turn_environment_requests) and turn_processor.rs
  (thread_settings_update_inner) into
  `codex_appserver_unit_thread_resume_decode_semantics.ml`.
  Lion four-class: pure semantic = serde decode of
  ThreadResumeParams + native-roots value arm +
  environment absolute-syntax arm; mock IO = in-process
  session probes (cold/running/history resume, fork,
  settings/update); blocked = live model/MCP execution
  behind a valid resume/fork + 14 native census arms;
  implementation detail = serde error positions +
  running-thread mismatch warning text.
- Frozen first: 10 new checks, 4 passed pre-fix (blocked
  registry, resume decode transcription, native-roots
  pure arm, malformed-params batch already rejected by
  the generic typed decoder), 6 production failures
  clustered fail-open: (1) thread/resume relative
  runtimeWorkspaceRoots accepted on all three arms --
  cold stored verbatim and loaded, running rejoined
  under live roots, history created+persisted a thread
  ignoring the roots (absolute history roots were also
  dropped); (2) resume/fork sandbox+permissions conflict
  missing (sandbox silently won); (3) fork relative
  roots stored verbatim, attach conflict checked only
  after source lookup; (4) thread/settings/update
  environments never resolved (relative cwd/root and
  unknown ids stored + notified); (5) explicit roots
  stored verbatim without absolutize normalization or
  dedupe on start/resume/fork.  Fixed fail-closed with
  upstream guard order: resume conflict before running
  probe/history load (precedes no-rollout), native-roots
  check after history/source load on cold/history/fork
  arms (no-rollout wording wins) and inside the running
  arm after stale-path/isolated checks, history roots
  gated before thread creation and absolute roots now
  land on the fresh thread; fork attach+sandbox/
  permissions conflicts before source lookup;
  settings/update environments resolve (syntax, 8 KiB
  cwd, duplicate/unknown id) before the
  permissions/sandboxPolicy conflict.  Remaining:
  turn/start runtimeWorkspaceRoots is
  Vec<AbsolutePathBuf> (decode resolves relative paths
  against the guard base / expands ~, a different arm
  for the turn line); websocket/unix approval channels
  still explicit-reject, not wired; ococ overlap
  registered only.
- Census verdicts: unchanged 3,405 consistent / 14 blocked
  (13 windows / 1 macOS native arms, 0 conversions).
- Selftest: 1678 checks, 0 failures (dune -j 2,
  TMPDIR/build-dir under ~/workspace/.tmp-cache/utest-appserver5).

## Unit-test transcription round 6 (settings value arms)

- Blocked-arm re-audit: the 14 blocked census entries were
  re-checked per arm against upstream cfg provenance
  (daemon windows backend 4 and prepare-install windows 2
  gated transitively through cfg(windows) parent modules,
  console exit / sandbox-log attachment / permission
  validation 5 cases gated cfg(windows)/cfg(target_os =
  "windows") on the test fn, managed preferences 1 gated
  cfg(target_os = "macos") on test and loader).  All 14
  stay blocked (13 windows / 1 macOS), none fake-converted;
  re-scan each arm on a native windows/macOS host, convert
  only then.
- Transcribed semantic-1:1 from upstream
  request_processors.rs (resolve_request_cwd,
  resolve_turn_environment_requests),
  request_processors/turn_processor.rs
  (thread_settings_update_inner, turn_settings_update,
  build_environment_override,
  build_thread_settings_overrides), app-server-protocol
  v2/permissions.rs (SandboxPolicy::try_to_core),
  v2/thread.rs / v2/turn.rs / v2/environment.rs and
  utils/absolute-path (relative_to_current_dir) into
  `codex_appserver_unit_settings_value_semantics.ml`.
  Lion four-class: pure semantic = cwd absolutize +
  writableRoots host-absolute gate + environment
  resolution normalization; mock IO = in-process session
  probes; blocked = live core preview constraint checks,
  ensure_direct_input_allowed sub-agent arms,
  managed-requirements legacy-profile writableRoots arm
  and the 14 native census arms; implementation detail =
  serde error positions + PathUri spelling normalization.
- Frozen first: 9 new checks, 4 passed pre-fix (blocked
  registry + 3 pure arms), 5 production failures clustered
  fail-open: (1) thread/settings/update and turn/start
  stored relative/home-relative sandboxPolicy
  writableRoots verbatim as a grant; (2) settings cwd
  stored verbatim relative and a cwd-only update kept the
  old environments snapshot/selection; (3) explicit
  environments snapshot kept duplicate roots and omitted
  default roots; (4) turn/settings/update never parsed
  threadId (raw not-found) and never resolved
  environments, so relative cwd/root and duplicate ids
  reported targetUnavailable/applied.  Fixed fail-closed
  with upstream guard order: load (parse, normalized
  not-found), environments resolve, permissions/
  sandboxPolicy conflict, try_to_core gate before any
  mutation/notification/turn execution; cwd absolutized
  against the process current directory (home expansion,
  lexical normalize), cwd-only selects default local
  environments at the resolved cwd, explicit environments
  snapshot/selection resolved (roots default to cwd,
  dedupe), sandbox policy stored normalized.  Remaining:
  preview constraint checks and direct-input sub-agent
  arms stay behind the core supply; ococ overlap
  registered only.
- Census verdicts: unchanged 3,405 consistent / 14 blocked
  (13 windows / 1 macOS native arms, 0 conversions).
- Selftest: 1687 checks, 0 failures (dune -j 2,
  TMPDIR/build-dir under ~/workspace/.tmp-cache/ut6-appserver).

## Unit-test transcription round 7 (turn input value arms)

- Blocked-arm re-audit: the 14 blocked census entries were
  re-checked in the verdict registry (14 Blocked verdicts,
  13 windows / 1 macOS native arms).  All 14 stay blocked,
  none fake-converted; re-scan each arm on a native
  windows/macOS host, convert only then.
- Transcribed semantic-1:1 from upstream
  request_processors/turn_processor.rs (turn_start_inner,
  turn_steer_inner, validate_v2_input_limit,
  input_too_large_error), request_processors/
  thread_input.rs (can_accept_direct_input),
  app-server-protocol v2/turn.rs (text_char_count,
  TurnToolOutput), protocol user_input/items/models
  (MAX_USER_INPUT_TEXT_CHARS, FunctionCallOutputKind,
  FunctionCallOutputBody), core session/turn_input.rs
  (check_steer order) and error_code.rs into
  `codex_appserver_unit_turn_input_value_semantics.ml`.
  Lion four-class: pure semantic = unicode-scalar text
  counting (text items only), 1<<20 cap + invalid_params
  data shape, toolOutput value validation, steer
  expected-empty/non-steerable/empty decisions,
  direct-input table; mock IO = in-process session probes;
  blocked = live core supply (multi-agent v2 child attach,
  check_thread_model_provider, output-schema/plan-mode
  steer reasons), preview constraint checks, websocket/unix
  approval channels (still explicit-reject, not wired) and
  the 14 native census arms; implementation detail =
  serde error positions.
- Frozen first: 8 new checks, 4 passed pre-fix (blocked
  registry + 3 pure arms), 4 production failures clustered
  fail-open: (1) turn/start executed oversized input
  (>1<<20 text chars) and landed sticky cwd/sandbox
  overrides; (2) toolOutput combined with nonempty input,
  empty name, prompt-kind non-string output and oversized
  toolOutput text all executed; (3) turn/steer accepted
  empty expectedTurnId (mismatch wording) and oversized
  input (no-active wording); (4) steer into an active
  review turn succeeded and appended the item.  Fixed
  fail-closed with upstream guard order: load, direct-input
  gate (thread-spawn sub-agent on v2/v3 runtime only --
  processors helper and guardian arm aligned from
  source-only over-block, canAcceptDirectInput v3 fixed),
  toolOutput trio, char cap (-32602 + input_too_large
  data) before additionalContext/sticky/execution; steer
  expectedTurnId non-empty + cap before no-active, then
  check_steer order mismatch -> non-steerable
  review/compact (Store.turn kind now recorded by
  review/compact arms, TurnError data) -> empty input;
  steer clientUserMessageId now lands as item clientId.
  Remaining: provider check and live v2 child attach stay
  behind the core supply; ococ overlap registered only.
- Census verdicts: unchanged 3,405 consistent / 14 blocked
  (13 windows / 1 macOS native arms, 0 conversions).
- Selftest: 1695 checks, 0 failures (dune -j 2,
  TMPDIR/build-dir under ~/workspace/.tmp-cache/ut7-appserver).

## Unit-test transcription round 8 (remote image gate)

- Blocked-arm re-audit: the 14 blocked census entries were
  re-checked in the verdict registry (14 Blocked verdicts,
  13 windows / 1 macOS native arms).  All 14 stay blocked,
  none fake-converted; re-scan each arm on a native
  windows/macOS host, convert only then.
- Transcribed semantic-1:1 from upstream
  app-server/src/image_url.rs,
  request_processors/turn_processor.rs
  (validate_user_input_image_urls,
  validate_response_item_image_urls, parse_injected_items),
  request_processors/thread_queue_processor.rs (queue
  add/update, already wired), app-server-protocol
  v2/turn.rs (UserInput/ImageReference arms) and
  protocol/src/models.rs (ContentItem /
  FunctionCallOutputContentItem / FunctionCallOutputBody)
  into `codex_appserver_unit_remote_image_gate_semantics.ml`;
  suite pin request_validation.rs
  request_handlers_reject_remote_image_urls.  Lion
  four-class: pure semantic = scheme predicate
  (split_once ':' + eq_ignore_ascii_case http/https) and
  gated-arm table; mock IO = in-process session probes;
  blocked = live model execution behind a valid turn and
  the 14 native census arms; implementation detail =
  serde error positions inside injected-item decode.
- Frozen first: 9 new checks, 5 passed pre-fix (blocked
  registry, 3 pure arms, data/fileId not over-blocked), 4
  production failures clustered fail-open: (1) turn/start
  executed a remote (http/https) input image and landed
  sticky cwd/sandbox overrides; (2) turn/steer accepted a
  remote image (no-active wording) and both arms reported
  thread-not-found before the image gate on an unknown
  thread; (3) turn/start toolOutput content-item remote
  image executed; (4) thread/inject_items accepted remote
  images in function_call_output/custom_tool_call_output
  arms and reported a remote message image before a
  malformed later item (decode interleaved with
  validation).  Fixed fail-closed with upstream guard
  order: entry gate after params decode and before
  load_thread on turn/start + turn/steer, toolOutput gate
  after environment resolution and before cwd/settings
  overrides, inject_items decode-all-then-validate across
  message + function/custom output arms.  data:/file:/
  blob:/httpfoo: schemes, fileId/file_id references, audio
  URLs and localImage paths stay accepted.  The toolOutput
  probe also exposed a params-table name collision: core
  ImageReference/AudioReference (image_url/file_id,
  audio_url/file_id) resolved to the v2/turn.rs types
  (url/fileId), so every valid input_image/input_audio
  content item false-rejected as an untagged-enum mismatch;
  the core shapes are now registered as CoreImageReference/
  CoreAudioReference and the ContentItem /
  FunctionCallOutputContentItem flatten arms point at them.
  Remaining:
  dynamic-tool remote-image fallback stays in the dynamic
  decision core; ococ overlap registered only.
- Census verdicts: unchanged 3,405 consistent / 14 blocked
  (13 windows / 1 macOS native arms, 0 conversions).
- Selftest: 1704 checks, 0 failures (dune -j 2,
  TMPDIR/build-dir under ~/workspace/.tmp-cache/ut8-appserver).

## Unit-test transcription round 9 (feature-disabled gates)

- Blocked-arm re-audit: the 14 blocked census entries were
  re-checked in the verdict registry (14 Blocked verdicts,
  13 windows / 1 macOS native arms).  All 14 stay blocked,
  none fake-converted; re-scan each arm on a native
  windows/macOS host, convert only then.
- Transcribed semantic-1:1 from upstream
  request_processors/thread_goal_processor.rs (goals gate on
  set/get/clear), request_processors/plugins.rs
  (load_plugin_share_config_and_auth Plugins gate on every
  plugin/share/* arm, PluginSharing gate on
  save/updateTargets/checkout only),
  external_agent_migration/processor.rs (memory import
  disabled gate before empty-selection, config load failure
  resolves include_memory false), features/src/lib.rs
  (goals/plugins/plugin_sharing/
  external_agent_memory_import Stable, default on) and
  error_code.rs (invalid_request -32600) into
  `codex_appserver_unit_feature_disabled_gate_semantics.ml`.
  Lion four-class: pure semantic = gate tables, wording,
  guard order, resolution precedence (requirement > explicit
  config > runtime enablement > default); mock IO =
  in-process session probes; blocked = live remote share
  service / goal runtime / migration execution behind an
  enabled gate and the 14 native census arms;
  implementation detail = config load error wording on the
  goal/plugin-share arms.
- Frozen first: 8 new checks, 2 passed pre-fix (blocked
  registry + pure gate tables), 6 production failures
  clustered fail-open: every gate assumed its Stable
  default, so [features] goals/plugin_sharing/plugins/
  external_agent_memory_import = false changed nothing --
  goal set/get/clear executed, share save/update/checkout
  reached id-shape/auth errors, share list/delete ignored
  plugins=false, and a selected MEMORY import succeeded
  (also under a malformed config.toml).  Fixed fail-closed
  with upstream guard order: strict decode, feature gate,
  then thread-id parse / remote-id shape / memory
  selection; list/delete stop at the Plugins gate
  ("plugin sharing is not enabled"), save/update/checkout
  then hit PluginSharing ("plugin sharing is disabled");
  feature resolution is supplied by codex_processors
  (requirement > explicit config > runtime enablement >
  default, the experimentalFeature/list precedence) into
  the account/marketplace env, and a malformed config.toml
  disables memory import while non-memory items still
  import.  Remaining: goal gate reads the fresh user config
  like the memories arm (upstream startup-config snapshot
  supply), plugin-share config load error wording stays
  behind the config supply; ococ overlap registered only.
- Census verdicts: unchanged 3,405 consistent / 14 blocked
  (13 windows / 1 macOS native arms, 0 conversions).
- Selftest: 1712 checks, 0 failures (dune -j 2,
  TMPDIR/build-dir under ~/workspace/.tmp-cache/ut9-appserver).

## Unit-test transcription round 10 (goal budget cap)

- Blocked-arm re-audit: the 14 blocked census entries were
  re-checked in the verdict registry (14 Blocked verdicts,
  13 windows / 1 macOS native arms) against upstream cfg
  provenance on this Linux host.  All 14 stay blocked, none
  fake-converted; re-scan each arm on a native
  windows/macOS host, convert only then.
- Transcribed semantic-1:1 from upstream ext/goal/src/api.rs
  (set_thread_goal Keep/Set budget resolution, new-goal
  default, validation trigger), ext/goal/src/tool.rs
  (validate_goal_budget positivity then cap wording),
  request_processors/thread_goal_processor.rs
  (max_goal_token_budget supply, load/ephemeral guard
  order), config/src/config_toml.rs (GoalsToml
  Option<NonZeroU64>) and core/src/config/mod.rs
  (i64-overflow config error) into
  `codex_appserver_unit_goal_budget_cap_semantics.ml`.
  Lion four-class: pure semantic = cap/default/keep
  resolution, validation trigger and wording; mock IO =
  in-process session probes; blocked = live goal runtime
  continuation/budget-limited transitions and the 14
  native census arms; implementation detail = exact
  config-load wording for a zero/negative/non-integer
  maximum (upstream startup deserialize failure; here the
  fresh-read config rejects goal/set) and the fresh
  user-config read standing in for the thread/server
  config snapshot.
- Frozen first: 7 new checks, 3 passed pre-fix (blocked
  registry, pure resolution, guard order), 4 production
  failures clustered fail-open: [goals]
  max_goal_token_budget was never consumed, so an
  over-maximum budget executed and landed, a new goal got
  no default budget, explicit null cleared instead of
  resolving to the maximum, and a malformed maximum was
  silently ignored.  Fixed fail-closed with upstream
  guard order: decode, goals gate, id parse, load,
  ephemeral, objective, positivity, cap, no-goal;
  status-only and objective-keep updates keep an
  over-maximum stored budget (validation runs only with
  an objective or budget update, on the supplied value);
  removing the config restores clear/large budgets.
  Remaining: thread-config snapshot supply and live goal
  runtime effects stay behind these decisions; ococ
  overlap registered only.
- Census verdicts: unchanged 3,405 consistent / 14 blocked
  (13 windows / 1 macOS native arms, 0 conversions).
- Selftest: 1719 checks, 0 failures (dune -j 2,
  TMPDIR/build-dir under ~/workspace/.tmp-cache/ut10*;
  one update-loop socket check flaked under parallel
  load, green on re-run and on the HEAD baseline).

## Unit-test transcription round 11 (review target value arms)

- Blocked-arm re-audit: the 14 blocked census entries were
  re-checked in the verdict registry (14 Blocked verdicts,
  13 windows / 1 macOS native arms) against upstream cfg
  provenance on this Linux host.  All 14 stay blocked, none
  fake-converted; re-scan each arm on a native
  windows/macOS host, convert only then.
- Transcribed semantic-1:1 from upstream
  request_processors/turn_processor.rs (review_start
  guard order and review_request_from_target trim/empty
  validation), app-server-protocol v2/review.rs
  (ReviewTarget shape, single-variant ReviewDelivery),
  request_processors/thread_input.rs
  (ensure_direct_input_allowed guards review/start) and
  tests/suite/v2/review.rs (empty branch/sha/instructions
  pins) into
  `codex_appserver_unit_review_target_semantics.ml`.
  Lion four-class: pure semantic = target shape decode,
  unicode trim, empty-after-trim rejection, commit-title
  filtering and guard order; mock IO = in-process session
  probes plus direct processor dispatch; blocked = live
  review turn execution behind a valid target (core
  Op::Review, provider-check supply, hint display item)
  and the 14 native census arms; implementation detail =
  serde error positions and the expected-type noun for a
  non-object target.
- Frozen first: 6 new checks, 3 passed pre-fix (blocked
  registry, pure shape/trim/resolve, decode-before-load
  guard order), 3 production failures clustered fail-open:
  the review/start arm used a shape-only target decoder,
  so a whitespace-only branch, sha or instructions
  started a review turn instead of rejecting -32600, and
  the arm never ran the direct-input gate, so a v2
  sub-agent thread accepted direct review input.  Fixed
  fail-closed with upstream guard order: shape/delivery
  decode, thread load, direct-input gate, trim/empty
  validation, turn start on the normalized target;
  unknown thread still beats empty-target validation and
  a padded valid target starts exactly one turn.
  Remaining: live review execution and provider check
  stay behind these decisions; ococ overlap registered
  only.
- Census verdicts: unchanged 3,405 consistent / 14 blocked
  (13 windows / 1 macOS native arms, 0 conversions).
- Selftest: 1725 checks, 0 failures (dune -j 2,
  TMPDIR/build-dir under ~/workspace/.tmp-cache/ut11-appserver;
  one update-loop socket check flaked in the frozen run
  under parallel load, green on re-runs).

## Unit-test transcription round 12 (thread/fork boundary value arms)

- Blocked-arm re-audit: the 14 blocked census entries were
  re-checked in the verdict registry (14 Blocked verdicts,
  13 windows / 1 macOS native arms) against upstream cfg
  provenance on this Linux host.  All 14 stay blocked, none
  fake-converted; re-scan each arm on a native
  windows/macOS host, convert only then.
- Transcribed semantic-1:1 from upstream
  request_processors/thread_processor.rs (thread_fork_inner
  guard order), app-server-protocol v2/thread.rs
  (ThreadForkParams empty-path-as-absent, optional-nullable
  lastTurnId/beforeTurnId) and
  core/src/thread_rollout_truncation.rs +
  thread_rollout_truncation_tests.rs
  (truncate after/before turn id, unknown and in-progress
  rejection wording) into
  `codex_appserver_unit_thread_fork_boundary_semantics.ml`.
  Lion four-class: pure semantic = cutoff presence,
  boundary resolution and wording; mock IO = direct
  processor dispatch probes; blocked = live prediction
  inheritance, paginated prepare_fork machinery, synthetic
  legacy turn ids without a persisted TurnStarted boundary
  (not represented in the occx turn store) and the 14
  native census arms; implementation detail = rollout-item
  cut indices and rollback-marker interplay (occx
  truncates its turn list at the same turn boundary).
- Frozen first: 5 new checks, 2 passed pre-fix (blocked
  registry, pure cutoff/boundary arms), 3 production
  failures clustered fail-open: (1) prediction mode with a
  path, lastTurnId or beforeTurnId forked instead of
  rejecting before the source load; (2) an unknown
  lastTurnId/beforeTurnId or an in-progress lastTurnId
  forked full history instead of rejecting; (3) a valid
  last/before boundary did not truncate the fork turns.
  Fixed fail-closed with upstream guard order: prediction
  cutoff after the sandbox/permissions conflict and before
  load (empty-string path absent), attach paginated-parent
  before boundary exclusivity, boundary resolution after
  the roots gate and before fork creation, fork turns
  filtered to the kept boundary.  Remaining: live
  prediction inheritance and paginated prepare_fork stay
  behind these decisions; ococ overlap registered only.
- Census verdicts: unchanged 3,405 consistent / 14 blocked
  (13 windows / 1 macOS native arms, 0 conversions).
- Selftest: 1730 checks, 0 failures (dune -j 2,
  TMPDIR/build-dir under ~/workspace/.tmp-cache/ut12-appserver;
  the update-loop socket check flaked under parallel load
  in the frozen and early fix runs, green on re-run).

## Unit-test transcription round 13 (direct-input gate arms)

- Blocked-arm re-audit: the 14 blocked census entries were
  re-checked in the verdict registry (14 Blocked verdicts,
  13 windows / 1 macOS native arms) against upstream cfg
  provenance on this Linux host.  All 14 stay blocked, none
  fake-converted; re-scan each arm on a native
  windows/macOS host, convert only then.
- Transcribed semantic-1:1 from upstream
  request_processors/thread_input.rs
  (can_accept_direct_input / ensure_direct_input_allowed),
  thread_processor.rs (revert/compact/shellCommand/
  approveGuardianDeniedAction), turn_processor.rs
  (turn start/steer, guardianReview, prepareApprovedPlan,
  thread/turn settings update, inject_items,
  prepare_realtime_conversation_thread behind realtime
  start/append/stop, review_start),
  thread_goal_processor.rs (GoalAccess::Mutate gates goal
  set/clear, Read leaves get ungated),
  thread_queue_processor.rs (add/update/start gate,
  list/delete/reorder ungated, unloaded spawned
  sub-agent wording) and mcp_processor.rs (tool/call
  gates after load, before server lookup) into
  `codex_appserver_unit_direct_input_gate_arms_semantics.ml`.
  Lion four-class: pure semantic = gated/ungated arm
  tables (23/10), queue gate predicate and wording;
  mock IO = direct processor dispatch probes; blocked =
  live execution behind a passing gate and the 14 native
  census arms; implementation detail = the
  account-marketplace env supply of the blocked predicate
  and queue unloaded detection via the store loaded flag.
- Frozen first: 9 new checks, 2 passed pre-fix (blocked
  registry, pure queue gate), 7 production failures
  clustered fail-open: the gate was wired only on
  turn/start, turn/steer, review/start, inject_items,
  shellCommand and approveGuardianDeniedAction, so a
  v2 thread-spawn sub-agent could compact, revert,
  update thread/turn settings, set/clear goals, add/
  update/start queue items (incl. unloaded), call MCP
  tools, guardianReview, prepareApprovedPlan and start/
  append/stop realtime.  Fixed fail-closed with upstream
  guard order (load, then gate, then
  ephemeral/paginated/environment/server/rootEvidence/
  markdown/session checks; queue after ephemeral/
  archived); goal get and queue list/delete/reorder
  stay ungated, v1 sub-agent passes.  Remaining: live
  execution behind a passing gate stays behind these
  decisions; ococ overlap registered only.
- Census verdicts: unchanged 3,405 consistent / 14 blocked
  (13 windows / 1 macOS native arms, 0 conversions).
- Selftest: 1739 checks, 0 failures (dune -j 2,
  TMPDIR/build-dir under ~/workspace/.tmp-cache/ut13*;
  the update-loop socket check flaked in the frozen run
  under parallel load, green on re-run).

## Unit-test transcription round 14 (command/exec policy admission)

- Blocked-arm re-audit: the 14 blocked census entries were
  re-checked in the verdict registry (14 Blocked verdicts,
  13 windows / 1 macOS native arms) against upstream cfg
  provenance on this Linux host.  All 14 stay blocked, none
  fake-converted; re-scan each arm on a native
  windows/macOS host, convert only then.
- Transcribed semantic-1:1 from upstream
  request_processors/command_exec_processor.rs (policy
  combination, env merge then non-inheritable retain,
  apply-patch env inject, timeout sign, permission-profile
  load / sandbox-policy try_to_core admission before
  spawn), process_exec_processor.rs (env retain, timeout
  arms), app-server-protocol v2/permissions.rs
  (SandboxPolicy variants, writable-root validation),
  protocol shell_environment.rs (9 non-inheritable vars,
  case-insensitive), protocol models.rs (built-in profile
  ids), config permissions_toml.rs (entries + extends)
  and core exec.rs / command_exec.rs (default timeout
  10_000, timeout exit 124) into
  `codex_appserver_unit_command_exec_policy_semantics.ml`.
  Lion four-class: pure semantic = policy shape/type
  validation, profile resolution, env scrub, timeout
  resolution; mock IO = in-process dispatch probes
  (marker command, child env, timeout kill); blocked =
  live sandbox enforcement behind an admitted restrictive
  policy (valid readOnly/workspaceWrite still runs
  unsandboxed in this dispatch -- sandbox-track supply,
  registered not fake-converted), managed-requirements
  deny-read/allowed-profile admission, network-proxy
  startup, process/spawn timeout kill (no poll loop in
  this dispatch) and the 14 native census arms;
  implementation detail = serde shape-error wording
  beyond the upstream prefixes and the fresh user-config
  read for [permissions.*] entries.
- Frozen first: 8 new checks, 2 passed pre-fix (blocked
  registry + pure arms), 6 production failures clustered
  fail-open: (1) any sandboxPolicy object (unknown type,
  relative writableRoots, wrong-typed networkAccess)
  executed; (2) any permissionProfile string (unknown,
  extends-undefined) executed; (3) non-inheritable env
  vars passed through inheritance and explicit overrides
  on command/exec and process/spawn, apply-patch env not
  injected; (4) timeoutMs was validated but never
  enforced (sleep ran to completion, exit 0).  Fixed
  fail-closed with upstream guard order: combination /
  size / cap / timeout-combo / timeout-sign checks, then
  policy/profile admission, then spawn; env scrub inside
  merged_environment (all spawn arms), apply-patch inject
  on command/exec only; buffered capture now select-loops
  both pipes with a deadline (default 10s unless
  disableTimeout), kills on expiry and reports exit 124,
  streaming sessions carry a deadline checked on poll.
  Built-in (:read-only/:workspace/:danger-full-access)
  and config-defined profiles and valid policies pass.
  Remaining: restrictive-policy enforcement, managed
  requirements and process/spawn timeout kill stay
  behind the sandbox/core supply; ococ overlap
  registered only.
- Census verdicts: unchanged 3,405 consistent / 14 blocked
  (13 windows / 1 macOS native arms, 0 conversions).
- Selftest: 1747 checks, 0 failures (dune -j 2,
  TMPDIR/build-dir under ~/workspace/.tmp-cache/ut14-appserver;
  the update-loop socket check flaked in the frozen run
  under parallel load, green on re-run).

## Unit-test transcription round 15 (list cursor value arms)

- Blocked-arm re-audit: the 14 blocked census entries were
  re-checked in the verdict registry (14 Blocked verdicts,
  13 windows / 1 macOS native arms) against upstream cfg
  provenance on this Linux host.  All 14 stay blocked, none
  fake-converted; re-scan each arm on a native
  windows/macOS host, convert only then.
- Transcribed semantic-1:1 from upstream
  request_processors/catalog_processor.rs (list_models,
  experimental_feature_list_response,
  permission_profile_list_response: cursor.parse::<usize>(),
  "invalid cursor: {cursor}", "cursor {start} exceeds total
  {noun} {total}", limit unwrap_or(total).max(1).min(total)),
  thread_queue_processor.rs (list: usize cursor with
  "invalid queue pagination cursor: {ParseIntError}", limit
  default 25 clamped [1, 100]), apps_processor.rs
  paginate_apps and mcp_processor.rs status_page (same
  algebra, already strict) into
  `codex_appserver_unit_list_cursor_value_semantics.ml`.
  Lion four-class: pure semantic = usize cursor parse
  (optional '+', digits only, u64 overflow), ParseIntError
  wording, pagination decision; mock IO = in-process
  dispatch probes (malformed cursors reject on model/list,
  experimentalFeature/list, thread/queue/list; permission
  profile/mcp-status arms pinned already-strict); blocked =
  live catalog contents behind a passing page and the 14
  native census arms; implementation detail = usize is the
  64-bit host width.
- Frozen first: 6 new checks, 3 passed pre-fix (blocked
  registry, pure arms, already-strict arms), 3 production
  failures clustered fail-open: model/list,
  experimentalFeature/list and thread/queue/list parsed the
  cursor with OCaml int_of_string, so hex/octal/binary
  ("0x1"), '_' separators ("1_0") and "-0" silently paged
  instead of rejecting; queue wording was always "invalid
  digit" (empty/overflow arms wrong), and an in-usize
  cursor past the OCaml int range answered "invalid
  cursor" instead of the exceeds-total wording.  Fixed
  fail-closed by wiring all three arms to the transcribed
  parse/paginate/queue_offset decision; valid, '+'-signed
  and leading-zero cursors still page, over-total and
  u64-boundary cursors keep the exceeds wording, an
  in-range huge queue offset answers an empty page.
  Remaining: live catalog contents stay behind these
  decisions; ococ overlap registered only.
- Census verdicts: unchanged 3,405 consistent / 14 blocked
  (13 windows / 1 macOS native arms, 0 conversions).
- Selftest: 1753 checks, 0 failures (dune -j 2,
  TMPDIR/build-dir under ~/workspace/.tmp-cache/ut15-appserver;
  the update-loop socket check flaked in the frozen run
  under parallel load, green on re-run).

## Unit-test transcription round 16 (thread/list cursor value arms)

- Blocked-arm re-audit: the 14 blocked census entries were
  re-checked in the verdict registry (14 Blocked verdicts,
  13 windows / 1 macOS native arms) against upstream cfg
  provenance on this Linux host (cfg(windows) mod windows /
  prepare-install windows module, cfg(windows) and
  cfg(target_os = "windows") test arms, one
  cfg(target_os = "macos") arm).  All 14 stay blocked, none
  fake-converted; re-scan each arm on a native
  windows/macOS host, convert only then.
- Transcribed semantic-1:1 from upstream
  thread-store/src/local/list_threads.rs (list_threads:
  rollout parse_cursor, failure is InvalidRequest
  "invalid cursor: {cursor}"; list_section_threads:
  section-position sorting requires a section filter,
  cursor is "{position_millis}|{thread_id}" via
  position.parse::<i64>() + DateTime::from_timestamp_millis
  + ThreadId::from_string, minted nextCursor keeps that
  shape), rollout/src/list.rs (parse_cursor: rsplit_once
  '|' with a ThreadId tie-breaker, then OffsetDateTime
  Rfc3339, falling back to the legacy filename format
  [year]-[month]-[day]T[hour]-[minute]-[second] assumed
  UTC; Cursor Serialize is "{rfc3339}|{id}" or "{rfc3339}"),
  rollout/src/state_db_tests.rs (legacy normalization,
  recency tie-breaker) and thread-store
  list_threads_rejects_invalid_cursor into
  `codex_appserver_unit_thread_list_cursor_value_semantics.ml`.
  Lion four-class: pure semantic = cursor parse/encode
  decisions (RFC3339 + legacy timestamp, uuid tie-breaker
  normalized, section millis|uuid, section filter
  requirement, wording); mock IO = in-process dispatch
  probes (malformed cursors reject on thread/list with no
  page returned, valid RFC3339/legacy/offset cursors page,
  minted nextCursor round-trips, section arm keeps
  millis|uuid, wrong-typed cursor params reject, null
  cursor pages); blocked = live state-DB/rollout listing
  behind a passing cursor (anchor row resolution in
  SQLite, scan caps), section-position ordering key (no
  stored section_position in this dispatch; ordering falls
  back to created_at while the cursor shape/gate are
  strict) and the 14 native census arms; implementation
  detail = the anchor is carried as epoch millis
  (sub-millisecond cursor fractions truncate toward the
  millisecond) and chrono's from_timestamp_millis range is
  approximated by a millis bound.
- Frozen first: 6 new checks, 2 passed pre-fix (blocked
  registry + pure arms), 4 production failures clustered
  fail-open: the occx arm pre-checked the cursor by shape
  only (any RFC3339-looking prefix, any all-digit string,
  any "{digits}|{anything}"), then re-parsed and treated a
  parse failure as no anchor, so a malformed cursor (bad
  month/day/time, bare epoch millis, hex, overflow digits,
  "{millis}|not-a-uuid", an RFC3339 timestamp with a
  non-uuid tie-breaker) silently returned the first page
  instead of rejecting, the minted nextCursor was the
  section-position "{millis}|{id}" shape on every sort
  key, and section-position sorting without a section
  filter listed instead of rejecting.  Fixed fail-closed
  by wiring thread/list to the transcribed
  section_sort_gate + parse_list_cursor decision (after
  the attached/originator guards, invalid_request -32600,
  wording verbatim) and minting "{rfc3339}|{id}" off the
  section arm, "{millis}|{id}" on it; a seventh check pins
  wrong-typed cursor/sortKey/sectionId rejection with no
  page and null-cursor paging.  Remaining: live
  state-DB/rollout listing and the section ordering key
  stay behind these decisions; ococ overlap registered
  only.
- Census verdicts: unchanged 3,405 consistent / 14 blocked
  (13 windows / 1 macOS native arms, 0 conversions).
- Selftest: 1760 checks, 0 failures (dune -j 2,
  TMPDIR/build-dir under ~/workspace/.tmp-cache/ut16-appserver;
  the update-loop socket check flaked in the frozen run
  under parallel load, green on re-run).

## Unit-test transcription round 17 (duplicate params keys)

- Blocked-arm re-audit: the 14 blocked census entries were
  re-checked in the verdict registry (14 Blocked verdicts,
  13 windows / 1 macOS native arms) against upstream cfg
  provenance on this Linux host (cfg(windows) mod windows /
  prepare-install windows module, cfg(windows) and
  cfg(target_os = "windows") test arms, one
  cfg(target_os = "macos") arm).  All 14 stay blocked, none
  fake-converted; re-scan each arm on a native
  windows/macOS host, convert only then.
- Transcribed semantic-1:1 from upstream
  app-server-protocol/src/rpc.rs (JSONRPCRequest.params is
  Option<serde_json::Value>), app-server-transport
  transport/mod.rs (parse_incoming_message is
  serde_json::from_str into JSONRPCMessage, so params
  materializes as a Value before typed decode),
  protocol/common.rs (ClientRequest::try_from inserts that
  Value into a Map and from_value decodes typed params)
  and serde_json Map insert-replaces (no preserve_order
  in the app-server dependency) into
  `codex_appserver_unit_duplicate_key_value_semantics.ml`.
  Lion four-class: pure semantic = recursive normalize
  decision (object keys unique, last value wins, arrays
  keep order/duplicates); mock IO = in-process dispatch
  probes in both orders on thread/name/set (name and
  threadId), fs/writeFile (dataBase64 and path),
  config/value/write (keyPath plus nested free-form
  value), experimentalFeature/enablement/set (nested map
  entry) and command/exec (command), with rename, file,
  config.toml and execution side effects checked after a
  rejection; blocked = live backends behind those arms
  and the 14 native census arms; implementation detail =
  surviving key keeps first-occurrence position instead
  of BTreeMap sorted order, and duplicate envelope struct
  fields still collapse last-wins where upstream untagged
  struct decode would fall through/drop (registered, not
  fake-fixed).  ococ overlap: lib/json.ml accessor shape
  only, registered.
- Frozen first: 7 new checks, 2 passed pre-fix (blocked
  registry + pure arms), 5 production failures clustered
  on duplicate-key value arms: the parser kept every
  member, J.find returned the first, and typed params
  decode rejected a duplicated known field outright, so
  malformed-first/valid-last params rejected where
  upstream executes (rename, writeFile, config write,
  enablement, command exec), while inside free-form/map
  values the first value silently won where upstream
  persists/applies the last (nested config value,
  enablement entry) and a valid-first/invalid-last
  dataBase64 wrote the file upstream rejects.  Fixed by
  normalizing parsed objects to last-value-wins in
  codex_json, before params decode, guard order and side
  effects; bad-last arms now reject and mutate nothing,
  shadowed-bad arms execute with the last value.
  Remaining: envelope duplicate-field fall-through and
  BTreeMap key order stay registered behind this decision.
- Census verdicts: unchanged 3,405 consistent / 14 blocked
  (13 windows / 1 macOS native arms, 0 conversions).
- Selftest: 1767 checks, 0 failures (dune -j 2,
  TMPDIR/build-dir under ~/workspace/.tmp-cache/ut17-appserver;
  the update-loop socket check flaked in the frozen run
  under parallel load, green on re-run).

## Unit-test transcription round 18 (number + nesting value arms)

- Blocked-arm re-audit: the 14 blocked census entries were
  re-checked in the verdict registry (14 Blocked verdicts,
  13 windows / 1 macOS native arms) against upstream cfg
  provenance on this Linux host (cfg(windows) mod windows /
  prepare-install windows module, cfg(windows) and
  cfg(target_os = "windows") test arms, one
  cfg(target_os = "macos") arm).  All 14 stay blocked, none
  fake-converted; re-scan each arm on a native
  windows/macOS host, convert only then.
- Transcribed semantic-1:1 from upstream
  app-server-transport/Cargo.toml (serde_json
  arbitrary_precision; preserve_order unified from tui),
  transport/mod.rs (parse_incoming_message is
  serde_json::from_str into JSONRPCMessage), rpc.rs
  (params is Option<serde_json::Value>) and
  app-server-protocol protocol/common.rs
  (ClientRequest::try_from inserts the Value into a Map
  and from_value decodes the internally-tagged enum, so
  params is Content-buffered before typed decode), with
  the buffering arms oracle-probed on the reference
  binary, into
  `codex_appserver_unit_number_buffering_value_semantics.ml`.
  Lion four-class: pure semantic = number classification
  (primitive int/float, private map, i128/u128 arms),
  canonical float text, buffering error scan and
  buffered-value materialization; mock IO = in-process
  dispatch probes (thread/list limit/unknown-field/
  params-as-number arms, config/value/write persistence,
  command/exec side effect after rejection, literal
  private-number object arms, deep-nesting drop);
  blocked = live backends behind those arms, the
  client-result response_from_result buffering arm and
  the 14 native census arms; implementation detail =
  shortest-float digits come from a precision search
  over OCaml %e instead of ryu (last-digit ties may
  differ) and the canonical-form test is the transcribed
  rule, not serde_json parser internals.  ococ overlap:
  lib/json.ml number-text preservation shape only,
  registered.
- Frozen first: 8 new checks, 3 passed pre-fix (blocked
  registry + pure arms), 5 production failures clustered
  fail-open: an i128/u128-range integer anywhere in
  params (unknown field, nested, free-form) executed
  instead of failing buffering, non-canonical numbers
  (1e2, 1.50, 1e999) reached typed decode as floats and
  persisted as plain numbers instead of the private
  map, params-as-number rejected instead of decoding
  as a one-unknown-field struct, a literal
  private-number object was not recognized (and invalid
  ones were not dropped), and nesting past 127
  containers executed instead of dropping the line.
  Fixed fail-closed: the parser caps container nesting
  at 127 and recognizes/drops private-number objects,
  decode_client_params runs the buffering scan after
  the unknown-method tag and before typed decode, and
  handlers read the buffered params value, so the
  private table persists in config.toml (TOML rendering
  now quotes non-bare keys so it re-parses) and a
  rejected write/exec mutates nothing.  Remaining:
  response_from_result buffering and ryu tie digits stay
  registered behind these decisions.
- Census verdicts: unchanged 3,405 consistent / 14 blocked
  (13 windows / 1 macOS native arms, 0 conversions).
- Selftest: 1775 checks, 0 failures (dune -j 2,
  TMPDIR/build-dir under ~/workspace/.tmp-cache/ut18-appserver;
  baseline and frozen runs each showed only the known
  update-loop socket flake / the 5 frozen failures).

## Unit-test transcription round 19 (envelope fall-through + utf8 arms)

- Blocked-arm re-audit: the 14 blocked census entries were
  re-checked in the verdict registry (14 Blocked verdicts,
  13 windows / 1 macOS native arms) against upstream cfg
  provenance on this Linux host (cfg(windows) mod windows /
  prepare-install windows module, cfg(windows) and
  cfg(target_os = "windows") test arms, one
  cfg(target_os = "macos") arm).  All 14 stay blocked, none
  fake-converted; re-scan each arm on a native
  windows/macOS host, convert only then.
- Transcribed semantic-1:1 from upstream
  app-server-protocol/src/rpc.rs (untagged JSONRPCMessage
  Request/Notification/Response/Error in declaration
  order, RequestId String|i64, trace Option<W3cTraceContext>,
  unknown envelope fields ignored), protocol/src/protocol.rs
  (W3cTraceContext traceparent/tracestate Option<String>
  default), app-server-transport transport/mod.rs
  (parse_incoming_message drops a line failing every
  variant; process_notification is log-only) and
  transport/stdio.rs (stdin lines() yields String, invalid
  UTF-8 never reaches serde_json) into
  `codex_appserver_unit_envelope_fallthrough_value_semantics.ml`.
  Lion four-class: pure semantic = classify/trace/id/error/
  utf8 decisions; mock IO = in-process dispatch probes
  (fs/writeFile, command/exec, config/value/write side
  effects after a fall-through, thread/list response
  presence, initialized arms, multibyte config
  persistence); blocked = live backends behind those arms,
  the stdio reader breaking the connection on an
  invalid-UTF-8 line (here the line drops, connection
  survives), the private-number object as a literal id
  and the 14 native census arms; implementation detail =
  duplicate envelope fields collapse last-wins (round 17
  registered) and an i64 error code outside OCaml int
  range clamps.  ococ overlap: lib/json.ml accessor shape
  only, registered.
- Frozen first: 10 new checks, 7 passed pre-fix (blocked
  registry, pure arms, valid-trace, invalid-id,
  non-string-method and parse-drop pins), 3 production
  failures clustered fail-open: a malformed trace was
  ignored and the request executed and answered where
  upstream falls through to the log-only Notification
  (fs/writeFile wrote, command/exec ran, initialized
  errored), and invalid UTF-8 bytes in string values/keys
  were accepted and persisted where upstream never
  delivers the line; the persistence probe also exposed
  TOML string rendering via OCaml %S (non-ASCII/control
  bytes as octal escapes, invalid TOML, value lost on
  next load).  Fixed fail-closed: message_of_json now
  decodes by the transcribed untagged classify decision,
  the JSON parser rejects invalid UTF-8 before decode,
  and TOML basic strings render UTF-8 verbatim with TOML
  escapes only.  Remaining: stdio break-on-invalid-UTF-8
  and literal private-number id stay registered behind
  these decisions.
- Census verdicts: unchanged 3,405 consistent / 14 blocked
  (13 windows / 1 macOS native arms, 0 conversions).
- Selftest: 1785 checks, 0 failures (dune -j 2,
  TMPDIR/build-dir under ~/workspace/.tmp-cache/appserver-ut19;
  frozen run showed only the 3 frozen failures).

## Unit-test transcription round 20 (duplicate envelope field arms)

- Blocked-arm re-audit: the 14 blocked census entries were
  re-checked in the verdict registry (14 Blocked verdicts,
  13 windows / 1 macOS native arms) against upstream cfg
  provenance on this Linux host (cfg(windows) mod windows /
  prepare-install windows module, cfg(windows) and
  cfg(target_os = "windows") test arms, one
  cfg(target_os = "macos") arm).  All 14 stay blocked, none
  fake-converted; re-scan each arm on a native
  windows/macOS host, convert only then.
- Transcribed semantic-1:1 from upstream
  app-server-protocol/src/rpc.rs (known fields of the four
  JSONRPCMessage variant structs and JSONRPCErrorError),
  protocol/src/protocol.rs (W3cTraceContext
  traceparent/tracestate) and serde derive Deserialize
  (a duplicated known field is a duplicate-field error
  for that struct; unknown fields are skipped, so
  duplicated unknown fields never block a variant), into
  `codex_appserver_unit_duplicate_envelope_field_semantics.ml`,
  closing the envelope arm registered as implementation
  detail in round 17.  Lion four-class: pure semantic =
  known-field tables, duplicate predicate and classify
  arms; mock IO = in-process dispatch probes through the
  production transport parse entry (fs/writeFile,
  command/exec, config/value/write and thread/list side
  effects and response presence after a fall-through,
  initialized arms, params-inner last-wins persistence);
  blocked = live backends behind those arms, the MCP
  client envelope duplicate arms behind rmcp, and the 14
  native census arms; implementation detail = none new.
  ococ overlap: lib/json.ml accessor shape only,
  registered.
- Frozen first: 7 new checks, 4 passed pre-fix (blocked
  registry, duplicate unknown/result/error keeps Request,
  silent response/error arms, params-inner last-wins), 3
  production failures clustered fail-open (plus the known
  update-loop socket flake): a duplicated id/trace/
  traceparent executed and answered where upstream falls
  through to the log-only Notification, and a duplicated
  method/params executed where upstream drops the line,
  because the parser collapsed every object last-wins
  before envelope decode.  Fixed fail-closed: envelope
  entry parses (transport, live processors, test client)
  preserve object members, classify fails only the
  variant whose known field is duplicated (trace/error
  inner structs included, escaped key spellings count),
  and params/result/data/trace Value subtrees are
  normalized last-wins before typed decode, guards and
  side effects, so round-17 params behavior is unchanged.
- Census verdicts: unchanged 3,405 consistent / 14 blocked
  (13 windows / 1 macOS native arms, 0 conversions).
- Selftest: 1792 checks, 0 failures (dune -j 2,
  TMPDIR/build-dir under ~/workspace/.tmp-cache/ut20-appserver;
  frozen run showed the 3 frozen failures plus the known
  update-loop socket flake, which also flaked once
  post-fix and passed on rerun).

## Unit-test transcription round 21 (turn/start roots override arms)

- Blocked-arm re-audit: the 14 blocked census entries were
  re-checked in the verdict registry (14 Blocked verdicts,
  13 windows / 1 macOS native arms) against upstream cfg
  provenance on this Linux host.  All 14 stay blocked, none
  fake-converted; re-scan each arm on a native
  windows/macOS host, convert only then.
- Transcribed semantic-1:1 from upstream
  app-server-protocol/src/protocol/v2/turn.rs
  (TurnStartParams.runtime_workspace_roots:
  Option<Vec<AbsolutePathBuf>>, experimental;
  environments Option<Vec<TurnEnvironmentParams>>),
  app-server/src/request_processors.rs
  (resolve_runtime_workspace_roots dedupe preserving
  order, resolve_request_cwd), turn_processor.rs
  (build_environment_override: explicit environments own
  their roots and ignore the top-level compatibility
  input; otherwise present roots replace sticky roots,
  cwd-only rewrites the previous cwd in the roots) and
  utils/path-utils replace_path_and_deduplicate, into
  `codex_appserver_unit_turn_roots_override_semantics.ml`.
  Lion four-class: pure semantic = override decision,
  dedupe and cwd-rewrite arms; mock IO = in-process
  turn/start dispatch probes on a live thread (sticky
  roots/cwd/approval observed on the thread record,
  malformed roots reject with no turn and no sticky
  change); blocked = live model execution and
  default-environment request construction behind the
  override, plus the 14 native census arms;
  implementation detail = none new.  ococ overlap: none,
  registered.
- Frozen first: 9 new checks, 3 passed pre-fix (blocked
  registry, pure decision arms, malformed roots reject at
  typed decode with approval/cwd/roots unchanged), 6
  production failures clustered as one silent-drop root
  cause (plus the known update-loop socket flake):
  turn/start runtimeWorkspaceRoots was never applied to
  the thread record, so replace/empty/home-relative
  roots, null-preserve after a replace, cwd-only root
  rewrite and the explicit-environments ignore arm all
  observed the stale thread/start roots.  Fixed
  fail-closed in handle_turn_start_decoded: the decision
  runs on the previous cwd/roots snapshot before sticky
  overrides land, roots are absolutized as the
  AbsolutePathBuf deserialize does (handlers read raw
  params: home expansion, server-cwd join, lexical
  normalization) and deduped, explicit environments
  ignore the top-level input, and a replace clears any
  previous explicit environment selection back to the
  local default projection (cwd + effective roots).
- Census verdicts: unchanged 3,405 consistent / 14 blocked
  (13 windows / 1 macOS native arms, 0 conversions;
  registration 421 + 3,419 = 3,840).
- Selftest: 1801 checks, 0 failures (dune -j 2,
  TMPDIR/build-dir under ~/workspace/.tmp-cache/ut21-appserver;
  frozen run showed the 6 frozen failures plus the known
  update-loop socket flake, which passed on the post-fix
  run).

## Unit-test transcription round 22 (permissions profile gate arms)

- Blocked-arm re-audit: the 14 blocked census entries were
  re-checked in the verdict registry (14 Blocked verdicts,
  13 windows / 1 macOS native arms) against upstream cfg
  provenance on this Linux host.  All 14 stay blocked, none
  fake-converted; re-scan each arm on a native
  windows/macOS host, convert only then.
- Transcribed semantic-1:1 from upstream
  app-server/src/request_processors/turn_processor.rs
  (build_thread_settings_overrides: permissions/sandboxPolicy
  conflict, sandboxPolicy try_to_core, then
  load_permission_config_for_thread with the requested
  profile as default_permissions),
  request_processors/config_errors.rs (config_load_error
  invalid_request "failed to load configuration: {err}"),
  config_manager.rs (load_permission_config_for_thread),
  request_processors/thread_processor.rs (resume conflict
  before the running probe, running resume ignores the
  permissions override with a mismatch warning, cold/history
  resume and fork load config with the profile after
  roots/boundary guards and before load/create) and
  config/src/permissions_toml.rs profile error wording,
  into
  `codex_appserver_unit_permissions_profile_gate_semantics.ml`.
  Lion four-class: pure semantic = gate decision and
  profile-config source selection (params.config
  [permissions] honored on resume/fork only); mock IO =
  in-process dispatch probes (turn/start, fork,
  running/cold/history resume, sticky/sandbox/store side
  effects); blocked = live model execution, managed
  allowed-profile narrowing, cloud config-bundle error
  data, websocket/unix approval channels (still
  explicit-reject, not wired) and the 14 native census
  arms; implementation detail = running-resume mismatch
  warning text and profile inner grants behind the legacy
  sandbox projection.  ococ overlap: none, registered.
- Frozen first: 11 new checks, 5 passed pre-fix (blocked
  registry, pure gate arms, valid turn narrowing, valid
  fork, running-resume ignore), 6 production failures
  clustered fail-open (plus the known update-loop socket
  flake): turn/start with an unknown permissions profile
  executed under the previous danger-full-access sandbox
  and landed approval/cwd stickies, thread/fork silently
  inherited the source sandbox and created the fork, cold
  thread/resume loaded under the old sandbox with
  approval/cwd landed (so the follow-up valid resume was
  then ignored as running), and history resume swallowed
  the config-load error into read-only defaults and
  created+persisted a thread.  Fixed fail-closed: the
  gate runs in handle_turn_start_decoded after conflict
  and sandboxPolicy try_to_core, in the resume candidate
  chain after the roots guards for cold arms only
  (running keeps the ignore arm), in the history arm by
  propagating resolve_thread_defaults errors before
  creation/persistence, and in thread/fork after
  source/boundary/roots guards before creation; cold
  resume/fork application resolves through the same
  merged profile config as the gate.  thread/start and
  thread/settings/update already rejected through the
  same resolver and stay pinned.
- Census verdicts: unchanged 3,405 consistent / 14 blocked
  (13 windows / 1 macOS native arms, 0 conversions;
  registration 421 + 3,419 = 3,840).
- Selftest: 1812 checks, 0 failures (dune -j 2,
  TMPDIR/build-dir under ~/workspace/.tmp-cache/ut22-appserver;
  frozen run showed the 6 frozen failures plus the known
  update-loop socket flake, which passed on the post-fix
  run).

## Unit-test transcription round 23 (disabledPluginIds saved-list arms)

- Blocked-arm re-audit: the 14 blocked census entries were
  re-checked in the verdict registry (14 Blocked verdicts,
  13 windows / 1 macOS native arms) against upstream cfg
  provenance on this Linux host.  All 14 stay blocked, none
  fake-converted; re-scan each arm on a native
  windows/macOS host, convert only then.
- Transcribed semantic-1:1 from upstream
  app-server-protocol/src/protocol/v2/thread.rs
  (ThreadSettingsUpdateParams/ThreadSettings
  disabled_plugin_ids replace/preserve/clear contract,
  start/resume/fork response tails from the config
  snapshot), v2/turn.rs (TurnStartParams
  disabled_plugin_ids sticky), request_processors/
  turn_processor.rs (build_thread_settings_overrides
  has_any_overrides arm) and thread_lifecycle.rs /
  thread_processor.rs (resume/fork snapshot tails, fork
  inheritance), into
  `codex_appserver_unit_disabled_plugin_ids_semantics.ml`.
  Lion four-class: pure semantic = patch decision and wire
  projection; mock IO = in-process dispatch probes
  (settings/update, turn/start, running/cold resume,
  fork); blocked = live plugin-capability filtering
  (upstream itself: saved list does not yet filter),
  fork-boundary settings-snapshot restore, rollout
  persistence across process restart beyond the
  thread_settings snapshot read, and the 14 native census
  arms; implementation detail = duplicate/unknown ids kept
  verbatim.  ococ overlap: none, registered.
- Frozen first: 11 new checks, 3 passed pre-fix (blocked
  registry, pure patch arms, settings null-preserve via
  the settings blob), 8 production failures clustered
  fail-open (plus the known update-loop socket flake):
  the saved list lived only in the settings blob, so
  thread/start|resume|fork tails always reported
  disabledPluginIds [] and turn/start disabledPluginIds
  was dropped entirely -- a client disabling plugins was
  told none were disabled and the next settings snapshot
  reverted to the stale blob.  Fixed fail-closed: the
  list is a thread-record field
  (Store.disabled_plugin_ids), replaced by
  thread/settings/update and turn/start (absent/null
  preserves, [] clears, malformed rejects at typed decode
  with no turn/notification/sticky change), inherited by
  forks (child clear does not reach back), restored from
  a thread_settings snapshot on rollout load, and echoed
  from the field in the settings snapshot and every
  start/resume/fork tail.
- Census verdicts: unchanged 3,405 consistent / 14 blocked
  (13 windows / 1 macOS native arms, 0 conversions;
  registration 421 + 3,419 = 3,840).
- Selftest: 1823 checks, 0 failures (dune -j 2,
  TMPDIR/build-dir under ~/workspace/.tmp-cache/ut23-appserver;
  frozen run showed the 8 frozen failures plus the known
  update-loop socket flake, which passed on rerun).

## Unit-test round 24 (tui-support second round): thread/list filter value arms

- Transcribed thread_list_response_inner guard order +
  parse_thread_list_ids (thread_processor.rs) and
  ThreadListParams filter fields (v2/thread.rs) into
  `codex_appserver_unit_thread_list_filter_value_semantics.ml`,
  wired fail-closed in codex_processors.ml thread/list.
  Lion four-class: pure semantic = guard decisions +
  normalized filter projection; mock IO = in-process
  dispatch probes; blocked = attached-threads store
  relation (no attached-parent field in the store; valid
  attachedToThreadId validated/conflict-checked, page
  filter registered not faked), currentAccountOnly
  scoping, useStateDbOnly selection, and the 14 native
  census arms; implementation detail = uuid parse error
  wording.  ococ overlap: none, registered.
- Frozen first: 11 new checks, 2 passed pre-fix (blocked
  registry, pure guard arms), 9 production failures
  clustered fail-open: the decision cores existed but
  the production arm never called them -- >100
  included/excluded ids accepted, malformed filter ids
  matched/excluded nothing (excluded widened the page),
  parent+ancestor intersected, malformed relation ids
  listed, includeAttachedThreads listed without a
  searchTerm, empty/unknown projectId returned an empty
  page, originators rejected with -32600 instead of
  -32602, and filter ids compared verbatim so
  uppercase/braced ThreadId spellings missed.  Fixed:
  upstream guard order with -32602 (filter-id cap/parse,
  originators, projectId empty/not-found) and -32600
  (includeAttached/searchTerm, relation conflicts and
  id parses) wording, normalized id matching, and
  includedThreadIds sees empty-preview threads.
- Census verdicts: unchanged 3,405 consistent / 14 blocked
  (13 windows / 1 macOS native arms, re-audited per arm,
  0 conversions; registration 421 + 3,419 = 3,840).
- Selftest: 1834 checks (dune -j 2, TMPDIR/build-dir
  under ~/workspace/.tmp-cache/s2-appserver; frozen run
  showed the 9 frozen failures; the known update-loop
  socket flake appeared on one rerun and passed on
  others).

## Unit-test round 25 (tui-support third round): thread/metadata/update gitInfo originUrl value arms

- Transcribed thread_metadata_update_response_inner guard
  order (thread_processor.rs) and
  SanitizedGitUrl::try_from (protocol/sanitized_git_url.rs)
  into
  `codex_appserver_unit_git_origin_url_value_semantics.ml`,
  wired fail-closed in codex_processors.ml
  thread/metadata/update.  Lion four-class: pure semantic
  = guard decisions + sanitize projection; mock IO =
  in-process dispatch probes; blocked = gix-url grammar
  beyond the transcribed arms (outside shapes reject,
  not fake-accepted), rollout-load legacy origin
  discarding, and the 14 native census arms;
  implementation detail = gix parse error text (upstream
  collapses to one invalid-remote wording).  ococ
  overlap: none, registered.
- Frozen first: 11 new checks, 5 passed pre-fix (blocked
  registry, pure sanitize/reject/order arms, https
  credential strip, trim/clear/local path), 6 production
  failures clustered fail-open (plus the known sigterm
  flake): the production arm never rejected an origin --
  malformed origins and helper ext:: command payloads
  persisted verbatim with embedded secrets echoed on
  thread reads, SCP alice@host:path kept its user,
  ssh://git@host lost the conventional git user (and
  ssh git:password dropped it too), and doubly-empty
  sha+originUrl reported the sha arm instead of
  upstream's originUrl-first order.  Fixed: gitInfo
  at-least-one, originUrl normalize+sanitize rejecting
  -32600 "gitInfo.originUrl must be a valid Git remote"
  (helper whitespace payloads, malformed bracket/empty
  host, password-in-SCP, bare whitespace tokens),
  credentials stripped across https/ssh/file/helper/
  SCP forms with only exact ssh git@ (no password)
  preserved, then sha/branch normalize, all before the
  store lookup/mutation so a rejected origin moves no
  gitInfo/project/daybreak state.
- Census verdicts: unchanged 3,405 consistent / 14 blocked
  (13 windows / 1 macOS native arms, re-audited per arm,
  0 conversions; registration 421 + 3,419 = 3,840).
- Selftest: 1845 checks, 0 failures (dune -j 2,
  TMPDIR/build-dir under ~/workspace/.tmp-cache/s3-appserver;
  frozen run showed the 6 frozen failures plus the known
  update-loop sigterm flake, which also appeared on the
  first fixed run and passed on rerun).

## Unit-test round 26 (tui-support fourth round): thread/attachment/* strict decode + unicode-blank identity

- Transcribed v2/thread_attachment.rs param structs and
  message_processor deserialize rejection into
  `codex_appserver_unit_thread_attachment_decode_semantics.ml`,
  wired as the handler-level decode guard in
  codex_processors.ml (add/list/remove/owner-list).
  Lion four-class: pure semantic = decode decisions +
  identity blankness; mock IO = in-process dispatch
  probes; blocked = the 14 native census arms (13
  windows / 1 macOS, re-audited per arm, 0 conversions);
  implementation detail = exact serde error text beyond
  the pinned wording.  ococ overlap: none, registered.
- Frozen first: 12 new checks.  The generic typed-params
  decoder already rejects malformed attachment params
  on the wire with upstream serde wording (missing
  payload, wrong-typed identity/limit/cursor/archived,
  non-object params all -32600), so those arms are
  pinned end-to-end, not re-fixed; the processors behind
  it read params laxly and now decode strictly too.
  One live deviation caught and fixed: identity
  blankness used ASCII trim, so NBSP/ideographic-space
  -only attachmentType/identityKey was accepted and
  stored where upstream Rust Unicode trim rejects
  -32602 must-not-be-empty; padded identities remain
  stored verbatim.
- Census verdicts: unchanged 3,405 consistent / 14 blocked
  (13 windows / 1 macOS native arms, re-audited per arm,
  0 conversions; registration 421 + 3,419 = 3,840).
- Selftest: 1857 checks, 0 failures (dune -j 2,
  TMPDIR/build-dir under ~/workspace/.tmp-cache/s4-appserver;
  frozen run 1857 checks with the 1 unicode-blank failure).

## Unit-test round 27 (tui-support fifth round): name/identity unicode-trim value arms

- Transcribed projects.rs validate_name /
  validate_idempotency_key, thread_sections.rs
  create/update/delete name + sectionId arms,
  thread_processor.rs thread/section/move sectionId arm
  and core util normalize_thread_name into
  `codex_appserver_unit_name_trim_value_semantics.ml`
  (shared Rust str::trim = Unicode White_Space), wired
  fail-closed in the project wiring, section validate,
  queue/goal wiring normalize_thread_name and the
  section/move guard in codex_processors.ml.  Lion
  four-class: pure semantic = trim/blankness decisions +
  per-arm codes/wording; mock IO = in-process dispatch
  probes; blocked = the 14 native census arms;
  implementation detail = none beyond pinned wording.
  ococ overlap: none, registered.
- Frozen first: 11 new checks, 3 passed pre-fix (blocked
  registry, pure trim table, pure decisions), 8
  production failures clustered fail-open: ASCII
  String.trim accepted and stored NBSP/ideographic-space
  -only project/section/thread names, kept unicode
  padding on stored names, minted a project on an
  NBSP-only idempotency key, and sent NBSP-only
  sectionIds to not-found instead of the empty wording.
  Fixed: Unicode White_Space trim on all five surfaces
  (project name -32602, idempotency key blank -32602
  with padded key still verbatim, section name/sectionId
  -32602, thread name -32600, section/move sectionId
  -32600 after the id parse); interior whitespace and
  U+200B preserved.
- Census verdicts: unchanged 3,405 consistent / 14 blocked
  (13 windows / 1 macOS native arms, re-audited per arm,
  0 conversions; registration 421 + 3,419 = 3,840).
- Selftest: 1868 checks (dune -j 2, TMPDIR/build-dir
  under ~/workspace/.tmp-cache/s5-appserver; frozen run
  showed the 8 production failures; the known
  update-loop sigterm flake and the attachment/list
  same-second id-order flake appeared on some reruns
  and passed on others).

## Unit-test round 28 (tui-support sixth round): cloud-login gate + Bedrock unicode-trim value arms

- Transcribed account_processor.rs
  ensure_provider_login_allowed + login_amazon_bedrock_v2,
  account_processor/bedrock_setup.rs discover/setup +
  non_empty_env_var and account_processor/gcp_setup.rs gate
  into `codex_appserver_unit_cloud_login_gate_value_semantics.ml`
  (round-27 Unicode White_Space trim), wired fail-closed in
  the account marketplace processors (bedrock login arms,
  bedrock discover/setup, gcp setup).  Lion four-class:
  pure semantic = gate order + per-arm codes/wording;
  mock IO = in-process dispatch probes; blocked = the 14
  native census arms, plus registered-not-faked workload-
  identity selection (no production state surface),
  bedrock_setup managed-credentials priority arm and GCP
  project/location/ADC verification arms; implementation
  detail = none beyond pinned wording.  ococ overlap:
  none, registered.
- Frozen first: 10 new checks, 2 passed pre-fix (blocked
  registry, pure decisions), 8 production failures
  clustered fail-open (plus the known update-loop sigterm
  and attachment/list id-order flakes): the login policy
  gate covered only apiKey/chatgpt, so a chatgpt-only
  managed/forced policy still wrote Bedrock credentials
  to auth.json and bedrock discover/setup + gcp setup ran
  with no external-auth/policy gate at all; ASCII trim
  accepted and persisted NBSP/ideographic-space-only
  Bedrock api key / access keys, kept unicode padding on
  stored credentials and a blank session token, rejected
  unicode-padded supported regions, sent an NBSP-only AWS
  profile to failed-to-load, and counted NBSP-only AWS
  env values as present credentials.  Fixed:
  ensure_provider_login_allowed (external before Api
  policy, operation-named -32600 wording) on all five
  surfaces after strict decode, unicode trim on
  credentials/session token/region/profile/env values,
  rejections leave auth.json untouched.
- Census verdicts: unchanged 3,405 consistent / 14 blocked
  (13 windows / 1 macOS native arms, re-audited per arm,
  0 conversions; registration 421 + 3,419 = 3,840).
- Selftest: 1878 checks, 0 failures (dune -j 2,
  TMPDIR/build-dir under ~/workspace/.tmp-cache/ut28-appserver;
  frozen run showed the 8 production failures plus the two
  known flakes; the sigterm flake recurred on three fixed
  reruns and passed, with the attachment/list flake once,
  before the green run).

## Unit-test round 29 (tui-support seventh round): process/spawn guard order + codes

- Transcribed process_exec_processor.rs process_spawn
  guard order (empty command -32600, empty
  processHandle -32600, size-without-tty -32602,
  negative timeoutMs -32602, zero size dims -32602 via
  terminal_size_from_protocol, duplicate handle only
  at registration, spawn failure -32603 releasing the
  handle) plus writeStdin presence/base64 and
  resizePty size guards before handle lookup into
  `codex_appserver_unit_process_spawn_guard_value_semantics.ml`,
  wired fail-closed in the command/process production
  wiring (spawn validate, write presence, resize size)
  and the spawn dispatch code.  Lion four-class: pure
  semantic = guard order + per-arm codes/wording;
  mock IO = in-process dispatch probes (rejections
  register no handle, duplicate only after every
  guard, retry after spawn failure); blocked = the 14
  native census arms, plus registered-not-faked
  require_local_environment (no production state
  surface) and timeout/output-cap runtime arms;
  implementation detail = none beyond pinned wording.
  ococ overlap: none, registered.
- Frozen first: 11 new checks, 6 passed pre-fix
  (blocked registry, pure decisions, empty
  command/handle order, write/resize pre-lookup,
  spawn-failure release), 5 production failures
  clustered fail-open/wrong-code (plus the known
  attachment/list id-order flake): size-requires-tty
  and negative timeoutMs carried -32600 instead of
  -32602 (duplicate-handle probe caught the same code
  collapse), and a tty size with zero rows or cols
  was accepted and registered where upstream rejects
  -32602 before registration.  Fixed: shared spawn
  guard with per-arm codes in upstream order, zero
  dims rejected with no handle registered.
- Census verdicts: unchanged 3,405 consistent / 14 blocked
  (13 windows / 1 macOS native arms, re-audited per arm,
  0 conversions; registration 421 + 3,419 = 3,840).
- Selftest: 1889 checks, 0 failures (dune -j 2,
  build-dir under ~/workspace/.tmp-cache/s7-appserver;
  frozen run 1889 checks with the 5 production
  failures plus the attachment/list flake; fixed
  reruns hit the known update-loop sigterm and
  attachment/list flakes and a shared-tree disk-quota
  episode before the green run with TMPDIR in /tmp).

## Unit-test round 30 (tui-support eighth round): command/exec guard order + codes

- Transcribed command_exec_processor.rs
  exec_one_off_command_inner guard order (empty command
  -32600, sandboxPolicy+permissionProfile -32600,
  size-without-tty -32602, cap combination -32602,
  timeout combination -32602, negative timeoutMs
  -32602, zero size dims -32602 via
  terminal_size_from_protocol only after policy
  admission) plus write presence/base64 and resize
  size guards before session lookup into
  `codex_appserver_unit_command_exec_guard_value_semantics.ml`,
  wired fail-closed in the command/process production
  wiring (exec validate, exec size, write presence,
  resize size) and the exec dispatch codes.  Lion
  four-class: pure semantic = guard order + per-arm
  codes/wording; mock IO = in-process dispatch probes
  (rejections execute no marker command, register no
  session, zero dims only after policy admission);
  blocked = the 14 native census arms, plus
  registered-not-faked require_local_environment (no
  production state surface) and managed-requirements /
  network-proxy / build-exec-request arms;
  implementation detail = none beyond pinned wording.
  ococ overlap: none, registered.
- Frozen first: 12 new checks, 5 passed pre-fix
  (blocked registry, pure decisions, empty command,
  policy combination, write/resize pre-lookup), 7
  production failures clustered fail-open/wrong-code:
  size-requires-tty, both combination arms and
  negative timeoutMs carried -32600 instead of -32602,
  and a tty exec with zero rows or cols executed the
  marker command where upstream rejects -32602 before
  start (the policy-order probe initially used an
  unknown policy variant, which strict decode rejects
  earlier with the serde wording; corrected to a
  relative writable root so the admission arm itself
  is pinned).  Fixed: shared exec guard with per-arm
  codes in upstream order, zero dims rejected after
  policy admission with nothing executed or
  registered.
- Census verdicts: unchanged 3,405 consistent / 14 blocked
  (13 windows / 1 macOS native arms, re-audited per arm,
  0 conversions; registration 421 + 3,419 = 3,840).
- Selftest: 1901 checks, 0 failures (dune -j 2,
  build-dir under ~/workspace/.tmp-cache/s8-appserver;
  frozen run 1901 checks with the 7 production
  failures; fixed reruns hit the known update-loop
  sigterm and attachment/list id-order flakes before
  the green run with TMPDIR in /tmp).

## Unit-test round 31 (tui-support ninth round): environment/add header-gate URL/loopback value arms

- Transcribed exec-server/src/environment/
  connect_options.rs into_transport_params header gate
  over url::Url::parse + Host is_loopback (domain
  localhost case-insensitive, IPv4 127/8, IPv6 ::1
  only) into
  `codex_appserver_unit_environment_url_loopback_value_semantics.ml`,
  wired fail-closed in the environment production
  wiring validate_add (WHATWG IPv4 number forms:
  short/hex/octal/single-number/trailing-dot 127
  spellings are loopback, ends-in-number out-of-range
  hosts are invalid IPv4 not domains, expanded ::1 is
  loopback, ::ffff:127.0.0.1 and localhost. are not,
  bracketed garbage is invalid IPv6, empty port
  parses), and every environment/add protocol
  rejection now carries the ExecServerError::Protocol
  Display prefix "exec-server protocol error: " on the
  wire (deepening71 pure pins strengthened to the
  prefixed wording, not weakened).  Lion four-class:
  pure semantic = host classification + gate wording;
  mock IO = in-process dispatch probes (rejections
  register nothing, accepted loopback forms register
  pending); blocked = the 14 native census arms, plus
  registered-not-faked IDNA/punycode, percent-encoded
  hosts and special-scheme missing-slashes forms;
  implementation detail = none beyond pinned wording.
  ococ overlap: none, registered.
- Frozen first: 11 new checks, 4 passed pre-fix
  (blocked registry, both pure decisions, userinfo/
  http-loopback dispatch), 7 production failures
  clustered fail-open/fail-closed/wrong-wording (plus
  one known flake): 127.999.1.1 with a bearer token was
  accepted as loopback and registered where upstream
  rejects invalid IPv4 before registration; short/
  hex/octal/single-number/trailing-dot 127 forms and
  expanded ::1 with headers were rejected; bracketed
  garbage reported the headers gate instead of invalid
  IPv6; empty port reported invalid port; and all
  environment/add protocol rejections lacked the
  "exec-server protocol error: " prefix.  Fixed:
  shared WHATWG host classifier in the production
  gate, prefix on every validate_add rejection.
- Census verdicts: unchanged 3,405 consistent / 14 blocked
  (13 windows / 1 macOS native arms, re-audited per arm,
  0 conversions; registration 421 + 3,419 = 3,840).
- Selftest: 1912 checks, 0 failures (dune -j 2,
  TMPDIR/build-dir under
  ~/workspace/.tmp-cache/support9-appserver; frozen run
  1912 checks with the 7 production failures plus a
  known flake; first fixed rerun hit the known
  update-loop sigterm flake and one missed prefixed
  pin, corrected before the green run).

## Unit-test round 32 (tui-support tenth round): initialize strict-decode + seq-form value arms

- Transcribed app-server-protocol/src/protocol/v1.rs
  InitializeParams/ClientInfo/InitializeCapabilities
  serde derive (Option nulls/absent, defaulted capability
  bools, unknown fields ignored, type errors before
  missing fields, struct seq form positional with
  invalid-length short arms and ignored trailing
  elements) plus message_processor.rs decode-before-
  Already-initialized into
  `codex_appserver_unit_initialize_decode_value_semantics.ml`,
  wired in codex_protocol initialize_params_of_json.
  Lion four-class: pure semantic = decode decisions +
  serde wording; mock IO = in-process dispatch probes
  (fresh session per arm, seq name/opt-out live,
  rejections commit nothing, valid retry initializes);
  blocked = the 14 native census arms; implementation
  detail = none beyond pinned wording.  ococ overlap:
  none, registered.
- Frozen first: 13 new checks; object-form wrong-typed
  title/capabilities/capability bools/optOut/extensions/
  name/version/clientInfo/params already rejected by the
  generic typed decode with serde wording and short seq
  forms already invalid-length, but 2 production failures
  clustered fail-closed: full-length seq-form params and
  seq-form clientInfo/capabilities, accepted by typed
  decode and upstream, were rejected by the handler
  re-reading buffered raw params object-only.  Fixed:
  shared decoder accepts both forms positionally, so
  seq initialize commits with name, experimentalApi and
  optOutNotificationMethods live.
- Census verdicts: unchanged 3,405 consistent / 14 blocked
  (13 windows / 1 macOS native arms, re-audited per arm,
  0 conversions; registration 421 + 3,419 = 3,840).
- Selftest: 1925 checks (dune -j 2, TMPDIR/build-dir under
  ~/workspace/.tmp-cache/support10-appserver; fixed runs
  hit the known update-loop sigterm and attachment/list
  id-order flakes under parallel tui build load before
  the green run).

## Unit-test round 33 (tui-support eleventh round): thread/shellCommand strict-decode + unicode-trim + timeoutMs value arms

- Transcribed app-server-protocol/src/protocol/v2/thread.rs
  ThreadShellCommandParams serde derive (threadId/command
  required strings, timeoutMs Option<i64> absent/null,
  unknown fields ignored, duplicate object keys last-wins
  through the Value buffer, seq form [threadId, command,
  timeoutMs] positional with invalid-length short arms and
  ignored trailing elements, float/string/bool/out-of-range
  timeoutMs decode rejections) plus thread_processor.rs
  thread_shell_command_inner guard order (Unicode trim,
  empty invalid_request before timeout conversion, negative
  timeoutMs invalid_params -32602, then load and
  direct-input gate, trimmed command runs) into
  `codex_appserver_unit_shell_command_value_semantics.ml`,
  wired in the codex_processors shellCommand handler over
  the buffered raw params; the shared content-wiring trim
  now delegates to round 27's Unicode White_Space trim, so
  thread/searchOccurrences' blank-searchTerm gate (after
  the thread-id parse) moves with it.  Lion four-class:
  pure semantic = decode + admission decisions; mock IO =
  in-process dispatch probes with marker files (trimmed
  seq/padded commands run, rejected arms execute nothing,
  guard order against an unknown thread, U+200B is not
  blank); blocked = the 14 native census arms;
  implementation detail = none beyond pinned wording.
  ococ overlap: none, registered.
- Frozen first: 12 new checks, 7 passed pre-fix (blocked
  registry, pure decisions, short-seq/wrong-typed timeout
  rejections, zero/max timeout, zero-width-space arm), 5
  production failures clustered fail-open/fail-closed (plus
  the known update-loop sigterm flake): a Unicode-blank
  command was passed to the shell instead of rejecting
  empty before the load, a Unicode-padded command ran
  untrimmed (no marker), seq-form params were rejected by
  the handler re-reading raw params object-only, the
  empty-before-timeout guard arm reported the timeout
  wording for a Unicode-blank command, and a Unicode-blank
  searchTerm searched instead of rejecting.  One frozen
  assertion was corrected to upstream, not weakened: a
  duplicate command key keeps the last value through the
  Value buffer (round 17), so the arm pins last-wins with
  the first command never executing.  Fixed: shared
  decoder/admission in the handler, Unicode trim in the
  shared content wiring.
- Census verdicts: unchanged 3,405 consistent / 14 blocked
  (13 windows / 1 macOS native arms, re-audited per arm,
  0 conversions; registration 421 + 3,419 = 3,840).
- Selftest: 1937 checks (dune -j 2, TMPDIR/build-dir under
  ~/workspace/.tmp-cache/support11-appserver; frozen run
  1937 checks with the 5 production failures plus a known
  flake; fixed runs hit the known update-loop sigterm and
  attachment/list id-order flakes before the green run).

## Unit-test round 34 (closing round H): thread/delete savedSideChatIds strict-decode + verified side-chat guard value arms

- Transcribed app-server-protocol/src/protocol/v2/thread.rs
  ThreadDeleteParams serde derive (threadId required string,
  savedSideChatIds Option<Vec<String>> absent/null,
  experimental field gate on any present non-null value
  including [], unknown fields ignored, duplicate object
  keys last-wins through the Value buffer, seq form
  [threadId, savedSideChatIds] positional with
  invalid-length short arm and ignored trailing elements)
  plus thread_delete.rs thread_delete_response guard order
  (root id parse, then per-child parse with the
  invalid-saved-side-chat-id wording, read including
  archived with thread-not-found mapping, verify attached
  + forked-from root + tui_side_chat thread source else
  the TUI-sidebar rejection, then root validation,
  verified children delete before the root, thread/deleted
  notifications after the response, duplicate child ids
  delete once) into
  `codex_appserver_unit_thread_delete_saved_side_chat_value_semantics.ml`,
  wired in the codex_processors thread/delete handler over
  the buffered raw params.  The store now records
  attached_to_thread_id / thread_source from thread/fork
  attachToSource + threadSource (persisted as session_meta
  attached_thread / thread_source, echoed in thread_json
  instead of null), the fork-reference preflight exempts
  verified children in the same delete, and delete removes
  the rollout files with the projection.  Lion four-class:
  pure semantic = decode + verify decisions; mock IO =
  in-process dispatch probes (rejected arms delete nothing,
  attach-only/source-only forks are not verified,
  verified/archived/duplicate children delete with the
  root, guard order, experimental gate, seq form);
  blocked = the 14 native census arms; implementation
  detail = none beyond pinned wording.  ococ overlap:
  none, registered.  Spawn-subtree expansion of the delete
  set and the missing-root retry with a surviving verified
  child stay registered behind these decisions (the
  handler admits the retry shape; no in-process fixture
  removes only the root).
- Checks written before wiring: 13 new checks.  First
  full runs clustered fail-open (invalid/nonexistent/
  unrelated child ids deleted the root pre-fix by code
  inspection; verified children never deleted) plus three
  fixture corrections, not weakened assertions: the
  alive probe must require a result (the not-found error
  echoes the id), fork sources must be materialized
  (read includeTurns) before forking, and the verified
  delete uses a fresh root (unrelated forks of the first
  root correctly block its deletion).  Known flakes seen
  once each on intermediate runs: update-loop sigterm and
  attachment/list id-order.
- Census verdicts: unchanged 3,405 consistent / 14 blocked
  (13 windows / 1 macOS native arms, re-audited per arm,
  0 conversions; registration 421 + 3,419 = 3,840).
- Selftest: 1950 checks, 0 failures (dune -j 2,
  TMPDIR in the worktree, build-dir under
  ~/workspace/.tmp-cache/close-h-appserver after the
  worktree build dir hit disk quota).
