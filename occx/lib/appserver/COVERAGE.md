# T8 appserver — second full-transcription pass coverage

Upstream baseline openai/codex 52baeae. Scope crates:
`app-server`, `app-server-protocol`, `codex-mcp`,
`app-server-transport` (src/**/*.rs).

## Module checklist

- Upstream non-test modules: **300** (127,398 lines); test files
  122 (55,902 lines) counted, not transcribed.
- Every module is listed exactly once in `codex_inventory.ml`
  (path, line count, public item names, status, reason):
  **108 Partial** (hand-transcribed surface in this directory),
  **192 Stub** (surface inventoried + method registered, deep
  backend pending with reason: account/auth, plugin/marketplace/
  apps, realtime/voice, remote-control/daemon, windows, analytics/
  otel, feedback, guardian, external-agent migration,
  user-verification, config/model-catalog service, code-mode,
  schema export, thread-history projection, other core wiring).
- `app-server-protocol` type surface: **985 pub struct/enum**
  (3,226 fields/variants) in `codex_protocol_surface.ml`; core
  types hand-typed in `codex_protocol.ml`, long tail rides as raw
  JSON (CONTRACT §1).

## Method dispatch (200 client / 90 notifications / 10 server req)

- **133 real arms**: 8 core in `codex_server.ml` (initialize,
  thread/start|resume, turn/start|steer|interrupt, model/list,
  config/read) + 125 in `codex_processors.ml` (thread lifecycle/
  goal/queue/attachments/sections/projects/search, fs/* real
  filesystem, command/exec + process/* real processes,
  fuzzyFileSearch, skills scan, catalog list shapes, config
  writes overlay, MCP status/resource/tool-call, environment,
  diagnostics, gitDiffToRemote, review/compact surface).
- **67 stub-registered**: return upstream `-32601 "{wire} is not
  implemented yet"`, reason in `codex_processors.stub_reason`
  (account/auth, plugin/marketplace/apps, realtime, remote
  control, windows sandbox, feedback, external-agent, MCP OAuth,
  accountSession, thread sample/prediction/guardian/plan).
- Selftest asserts every one of the 200 wires is implemented or
  stub-registered (0 uncovered).

## Thread/turn execution skeleton

`codex_thread_store.ml`: thread/turn state machine, goal, queue,
attachments, sections, projects, metadata, elicitation counter.
Core execution is `core_hook.run_turn`; integrator wires
`codex_turn` (provider+tools) there. With a hook returning final
text, turn/start emits turn/started → response → item/started →
item/agentMessage/delta → item/completed → turn/completed.
Without a hook the turn stays inProgress (registered STUB).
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
STUB: streamable HTTP + OAuth, catalog cache persistence,
connection pool, Apps host-owned special cases, Auto-mode
approval verification against binding.rs.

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

## Verification

`codex_selftest.exe`: 79 checks, 0 failures — method tables,
handshake/gates, thread lifecycle, fs/command roundtrips, core
hook completion order, MCP fake-server roundtrip incl.
elicitation + pagination + approval, SHA-1/accept-key vectors,
live websocket + unix-socket initialize roundtrips.
