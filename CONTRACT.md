# occx shared contract (frozen 2026-12-23, integrator-owned)

Per lion's guidance (relay 86489, adopted): before integrating the
8 first-pass transcription tracks, freeze the shared contract.
Only the integrator edits this file. A track that needs more than
the contract provides reports the gap; it does not privately
extend shared types. Each track's checklist is locked to upstream
modules, ticked off item by item; no original invention.
Acceptance means really running, not only help alignment.

Upstream baseline: openai/codex 52baeae (see ALIGNMENT.md).
Binary name: codex, fully 1:1. Linux x64 first.

## 1. Core types (owner: protocol track, occx/lib/protocol)

- Session/thread identity: ThreadId (UUIDv7); conversation_id is
  ThreadId (upstream removed ConversationId). SessionId distinct.
- Turn/item: ResponseItem (17 variants, serde tags verbatim),
  ContentItem, UserInput, Event/EventMsg, Op. All 88 EventMsg
  variants are typed (ratified 2026-12-23 semantic round, T2);
  nested payload structs are typed (ratified 2026-12-23 semantic
  round 3, T2); Raw_event remains only for unknown future tags,
  and JSON Value fields stay opaque where upstream uses
  serde_json::Value.
- Tool call: function_call / custom_tool_call items and their
  outputs (string or array wire) as in protocol models.rs.
- Approval: AskForApproval four states (untrusted / on-request
  with on-failure alias / granular / never), GranularApprovalConfig,
  ReviewDecision eight states with opaque strings. Sandbox and
  approval semantics are transcribed from upstream, never adapted
  from ococ.
- Config-facing enums (SandboxMode, ReasoningEffort incl. Custom,
  WebSearchMode restrict_to, Personality, ApprovalsReviewer) live
  in protocol config_types; config track decodes into the same
  spellings. One spelling table, no per-track variants.

## 2. Event stream order (owner: provider + protocol)

- Responses SSE order transcribed from codex-api sse/responses.rs:
  created, output_item.added, output_text.delta /
  custom_tool_call_input.delta / reasoning deltas,
  output_item.done, completed / incomplete / failed / error.
  function_call_arguments.delta is unhandled upstream (trace only)
  and stays unhandled here.
- No top-level instructions field in the request at this baseline;
  base instructions travel as a developer message input item.
- Exec JSONL events and app-server notifications keep upstream
  names and ordering; app-server wire has no jsonrpc 2.0 field.

## 3. Error classification

- CLI parse errors: clap 4 shape, exit code 2, stderr.
- Provider/API errors: codex-api error.rs classification and
  Display wording verbatim (incl. rate-limit retry delay parsing).
- App-server errors: -32600/-32601/-32602/-32603/-32001 with
  upstream wording; unknown method is the serde unknown-variant
  message; unimplemented registered methods return -32601
  "{wire} is not implemented yet" until implemented.
- Config errors: serde-shaped decode errors, diagnostics rendered
  path:line:col with gutter and caret; strict mode reports
  unknown configuration field with upstream migration hints.

## 4. Config discovery order (owner: config track)

packaged defaults (-10) < MDM (0) < system /etc/codex (10) <
enterprise (15) < user $CODEX_HOME/config.toml (20) <
user+profile <name>.config.toml (21) < project .codex/config.toml
(25, disabled when untrusted, denylist stripped when trusted) <
session flags (30) < legacy file (40) < legacy MDM (50).
Environment variables do not carry config values; CODEX_HOME only
locates. config.toml shape is transcribed from upstream, never
adapted from ococ config.

## 5. Persistence format (owner: protocol track)

- Rollout JSONL is canonical history: tagged envelope
  {"type":...,"payload":...}, 13 RolloutItem classes, timestamp /
  ordinal / images envelope, sessions/YYYY/MM/DD paths,
  session_index.jsonl latest-wins, history.jsonl.
- Persistence carries version awareness from day one: old
  CODEX_HOME, old config, old sessions are tested from the first
  integration round, not retrofitted. SQLite projections are a
  stub (OCCX-009) and must error explicitly, never silently drop.
- auth.json: upstream AuthDotJson fields, atomic write, 0600.

## 6. Reuse criterion (lion)

If ococ code carries opencode names and semantics, drop or
rewrite it; only code without opencode semantics may be carried
over. Rollout, app-server protocol, sandbox/approval semantics
and config.toml shape are re-transcribed from upstream, never
fitted onto ococ shapes. First pass: tracks reference ococ assets
in module headers only, no dune dependency on the ococ main
library; wiring sqrequest/PTY/mini/notty is a later, explicit
integration step per module, with the checklist asked to lion
when unsure.

## 7. Differential testing (lion)

- Oracle: upstream codex binary codex-cli 0.164.0-alpha.9
  (OCCX-001 captured 2026-12-23; captures in
  fixtures/golden/oracle/, byte-diff enforced by
  conformance/oracle_diff.py with registered known diffs --
  the binary predates source baseline 52baeae, so most diffs
  are version skew, not renderer behaviour).
- Version-skew policy (lion, relay 86654): never roll the spec
  back to the older oracle binary (that would reintroduce
  source-deleted surfaces like apply/cloud and drop newer
  flags). Classify diffs three ways: (1) version-skew known
  diffs -- register per case with binary version, source
  baseline and diff surface, mark xfail/known-diff, not a
  defect; re-capture goldens once binary and source are the
  same version and converge in one pass. (2) Version-independent
  rendering/interaction diffs -- fix immediately, do not wait
  for version parity. (3) User-visible wording/flags -- only if
  the release target is that older binary version does that
  surface align to the binary first; internal semantics still
  follow the source spec, no wholesale rollback.
- Compare help/version byte-for-byte, argument errors, exit
  codes, stdout and stderr separately.
- Golden classes: (a) CLI output, (b) config parsing,
  (c) provider local mock SSE replay, (d) TUI pty screen capture.
  Stateful comparisons included. Goldens update only on upstream
  evidence.
- Reports separate "transcribed" from "personally verified" and
  give conformance case/pass counts. Release gate: real TUI,
  send hi, real inference plus one tool-call round.
- TUI gets pty real-terminal verification as early as possible.

## 8. Integration order (vertical slice first)

Serial per track: integrate -> test -> commit -> report to muse;
questions to lion. No batching. Priority is the vertical slice:
CLI entry, config, provider one streaming round, one read-only
tool, session persistence, TUI minimal loop, end to end.
Track order for first-pass integration: cli, config, protocol,
provider, tools, sandbox, tui, appserver.

## 9. Stage-1 known deviations (user decision 2026-12-23, revisitable)

- Sandbox execution layer deferred: exec_command runs directly,
  no bwrap/seccomp containment, regardless of sandbox_mode.
  SUPERSEDED same day by user decision: sandbox is done 1:1
  (bwrap mount planner, seccomp installation,
  PR_SET_NO_NEW_PRIVS, workspace-write/read-only tiers,
  .git/.codex protection, network off by default) by the
  8-track full-transcription effort; until that lands the
  direct-run behaviour above is the current known deviation.
- Permission gate is a hybrid: opencode popup interaction
  (ococ lib/permission.ml Allow/Deny/Ask ruleset, last-match,
  wildcard patterns) with codex approval overlay wording and
  keybindings (y/a/p/d/esc/n). Mapping: AskForApproval +
  execpolicy prefix_rule evaluation become a permission
  ruleset; Once = approve; For_session =
  ApprovedForSession exact-key cache (command+cwd+tty+
  sandbox_permissions+additional_permissions); Amendment =
  ApprovedExecpolicyAmendment persisted to
  $CODEX_HOME/rules/default.rules; Reject = deny. The gate
  never opens /dev/tty: exec rejects approval requests
  immediately (upstream approval_warning.rs), app-server
  asks the client (item/commandExecution/requestApproval,
  stdio transport; websocket/unix not yet wired = explicit
  reject), TUI uses the overlay. (Lion severity fix
  2026-12-25; negative probes in occx/test + tools selftest.)
- apply_patch/MCP sandbox (checked vs upstream 2026-12-25):
  apply_patch runs under a FileSystemSandboxContext upstream
  (runtimes/apply_patch.rs) — occx enforces workspace-write /
  read-only / protected-metadata (.git/.agents/.codex/.aws)
  in the assembly handler with escalated-approval retry.
  MCP tool calls have NO OS sandbox wrapper upstream
  (mcp_tool_call.rs only augments request _meta with
  sandbox_state when the server advertises the capability);
  occx adds none — 1:1, do not invent one.
