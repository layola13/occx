# T8 appserver — coverage (breadth + depth + backend + long-tail rounds)

Upstream baseline openai/codex 52baeae. Scope crates:
`app-server`, `app-server-protocol`, `codex-mcp`,
`app-server-transport` (src/**/*.rs).

## Module checklist

- Upstream non-test modules: **300** (127,398 lines); test files
  122 (55,902 lines) counted, not transcribed.
- Every module is listed exactly once in `codex_inventory.ml`
  (path, line count, public item names, status, reason):
  **285 Partial** (hand-transcribed surface in this directory),
  **15 Stub** (19,409 upstream lines; constants/error wording in
  `codex_longtail.ml`, deep backend pending: remote-control
  websocket 3722, export 3142, codex-mcp runtime 2029,
  thread_history 1974, account_processor 1870, config_manager
  1230, permissions 894, workspace_routing 700, mcp_refresh 670,
  extensions 647, session_importer 645, workspace_switching 493,
  schema_fixtures 467, item_builders 471, live_thread_projection
  455).  Long-tail round flipped 104 Stub modules to Partial via
  `codex_longtail.ml` (pure logic/validation/constants/wire shapes:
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
  SHA-256+PKCE).  Deep network/account/core backends behind those
  surfaces remain pending as noted per section.
- `app-server-protocol` type surface: **985 pub struct/enum**
  (3,226 fields/variants) in `codex_protocol_surface.ml`; core
  types hand-typed in `codex_protocol.ml`, long tail rides as raw
  JSON (CONTRACT §1).

## Method dispatch (200 client / 90 notifications / 10 server req)

- **200 real arms**: 8 core in `codex_server.ml` (initialize,
  thread/start|resume, turn/start|steer|interrupt, model/list,
  config/read) + 128 in `codex_processors.ml` + 62 in
  `codex_backends.ml` (backend round, below) (thread lifecycle/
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
  and `feedback/upload` are real arms in `codex_backends.ml`.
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


## Backend round (codex_backends.ml)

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
validation.  Deep backends still STUB: OAuth login flows,
remote-control enrollment/websocket, plugin remote catalog/
share, realtime voice transport, feedback upload, guardian/
sample core execution, account backend fetches.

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
STUB: rollout persistence/resume-from-disk, SQLite, UUIDv7 ids.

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
DISABLED.  STUB: streamable HTTP + OAuth, catalog cache
persistence, Apps host-owned special cases.

## Transports

`codex_transport.ml`: listen-URL parsing verbatim (stdio://,
unix://[PATH] incl. CODEX_HOME control socket, ws://IP:PORT,
off), stdio NDJSON, unix-socket NDJSON, websocket server
(RFC6455 upgrade, Origin→403, /readyz+/healthz→200,
non-loopback-without-auth refusal wording verbatim, ping→pong,
binary dropped, fragmentation), emittedAtMs notification
envelope, overload -32001 wording. STUB: zstd compression,
ws-auth tokens, remote-control transport, daemon shutdown
protocol, concurrent writer queues.

## ococ reuse

- `lib/websocket.ml`: frame codec + base64 + handshake shape
  carried over (no opencode semantics); SHA-1 rewritten locally
  (ococ's lives in main lib, CONTRACT §6 no dune dependency).
- `lib/mcp.ml` + `lib/acp.ml`: MCP/JSON-RPC framing shape
  adapted; opencode names/semantics dropped, codex-mcp
  transcribed.
- `lib/json.ml`: accessor shape (first pass).
- New write: inventory/surface tables, thread store, processors,
  SHA-1 — no ococ equivalent (session semantics are opencode's,
  lion criterion: rewrite surface).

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
streamable HTTP remains STUB. `set_mcp_servers` on a live
session invalidates the processors context.

config/read overlays `entry_options.resolved_config` (camelCase
Config JSON built by bin/main) over the all-null base;
model/list serves `entry_options.model_catalog`; thread/start
tail approvalPolicy/approvalsReviewer/sandbox come from entry
options instead of constants.

## Verification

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
