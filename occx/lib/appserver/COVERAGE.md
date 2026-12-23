# T8 appserver — coverage (breadth pass + vertical-depth round)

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

- **136 real arms**: 8 core in `codex_server.ml` (initialize,
  thread/start|resume, turn/start|steer|interrupt, model/list,
  config/read) + 128 in `codex_processors.ml` (thread lifecycle/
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
- **64 stub-registered**: return upstream `-32601 "{wire} is not
  implemented yet"`, reason in `codex_processors.stub_reason`
  (account/auth, plugin/marketplace/apps, realtime, remote
  control, windows sandbox, feedback, external-agent, MCP OAuth,
  accountSession, thread sample/prediction/guardian/plan).
- Selftest asserts every one of the 200 wires is implemented or
  stub-registered (0 uncovered).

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

Depth round per user direction: code first, minimal build
sanity only (`dune build occx/lib/appserver/codex_selftest.exe`
passes); no new tests, no live/login/dialogue verification —
stdio handshake, mock turn round, MCP connect against a real
config, and feedback/save archive contents are **unverified**
and deferred to the post-transcription debugging phase.
Pre-existing selftest (79 checks at breadth pass) was only
compile-fixed for the new core_hook result type, not re-run.
