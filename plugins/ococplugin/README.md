# ococplugin — occx host bridge for ococ plugins

Install this one plugin (written in OCaml, codex plugin form) and occx
reads the ococ (opencode) plugins already installed on the machine —
no reinstalling, no recompiling. ococ plugins are compiled OCaml
executables speaking NDJSON (`{id,method,params}` / `{id,result|error}`,
reverse `{reverse_id,method,params}`); the bridge spawns them unchanged.

## Discovery

- Global: `$OPENCODE_CONFIG_DIR`, else `$XDG_CONFIG_HOME/opencode`,
  else `~/.config/opencode` — `plugin/` and `plugins/` children.
- Project: `./.opencode` — same subdirectories.
- `opencode.json(c)` `"plugin"` entries in both places: strings or
  `{package, options}`; `"-target"` removes an earlier add, `./`/`../`
  resolve against the config directory, `file://` unwraps.
- npm/package specifiers are reported, never installed here: install
  via ococ first, then global discovery picks the plugin up.
- JS/TS entries fail explicitly with the ococ migration wording;
  `.ml` sources must be compiled first. Nothing is silently skipped.

## Trust (nothing runs untrusted)

Loading a plugin executes an arbitrary binary, so execution requires
an explicit hash pin:

```
ococplugin doctor          # discovery, trust, capability report
ococplugin trust <name>    # pin binary hash, allow execution
ococplugin untrust <name>  # revoke
```

State lives in `$CODEX_HOME/ococplugin/trust.json`. A changed byte
makes the plugin untrusted again until re-pinned. Untrusted plugins
are listed in doctor and skipped with a visible notice — their tools,
commands and hooks are NOT active (a skipped constraint hook does not
run; that is exactly what the notice warns about).

## Tools and commands

Trusted plugins' tools are exposed over MCP as `<plugin>__<tool>`
(schema straight through, `destructiveHint`/`openWorldHint` set so
occx approval applies). Server commands run via the
`ococplugin_command` MCP tool. Plugin processes have **no OS
sandbox** (same caliber as MCP servers); approval stays on the occx
side — configure `default_tools_approval_mode = "prompt"` for the
ococplugin MCP server if you want every call approved.

CLI equivalents require an explicit `--approve`:

```
ococplugin call --approve <plugin> <tool> '<json>'
ococplugin command --approve <plugin> <command> '<json>'
```

Reverse RPC subset served by the bridge: `storage.get/set`
(per-plugin store under `$CODEX_HOME/ococplugin/storage/`),
`session.list` (synthesized from the occx rollout index). Everything
else answers `rpc.unavailable` explicitly.

## Hooks — as full as the surface allows

Every ococ hook point is classified; none is silently dropped.
`ococplugin doctor` prints the full table. Mapped points dispatch
live; constraint hooks fail closed, observation-hook failures are
visible notices and the operation continues.

| ococ hook | codex event | class |
|---|---|---|
| tool execute.before | PreToolUse | constraint, fail-closed |
| shell create.before | PreToolUse (shell calls) | constraint, fail-closed |
| permission evaluate | PermissionRequest | constraint, fail-closed |
| session prompt | UserPromptSubmit | constraint, fail-closed |
| tool execute.after | PostToolUse | observation |
| session context | PreModelRequest | observation |
| session fork | SessionStart | observation |
| session compaction | PreCompact | observation |
| session experimental.idle | Stop | observation |
| aisdk sdk/language, session generate/title/model.resolve/model.request/http.*/ws.*/retry/experimental.step, push send | — | **unsupported, explicit** |

```
ococplugin install-hooks     # write $CODEX_HOME/hooks.json entries
ococplugin uninstall-hooks   # remove only our entries
ococplugin hook PreToolUse   # manual dispatch, payload JSON on stdin
```

PreToolUse/PostToolUse trigger from occx core tool dispatch (generic
hook runner in `lib/codex_hook_runner.ml`: matcher, payload on stdin,
exit 2 / `{decision:"block"}` / `permissionDecision:"deny"` blocks,
`updatedInput` rewrites). Other mapped events dispatch through the
same hook command when the core event fires; core trigger points for
those events are the remaining wiring debt, stated here rather than
faked. The core runner only executes handlers installed by
ococplugin by default (arbitrary hooks.json commands are skipped
with a visible notice; `OCCX_HOOKS_TRUSTED=1` opts into all).

Plugin tool calls through the bridge are also wrapped by
tool execute.before/after hooks of every trusted plugin.

## Explicitly unsupported

- TUI part: sidebar, slots, dialogs, pages, panels, frontend
  renderers — codex TUI has no such plugin surface. Doctor lists
  tui/frontend presence per plugin; nothing pretends to render.
- Transforms (agent/command/skill/provider/model snapshot edits):
  reported per plugin, not applied. Provider/model goes through
  ococrouter discovery instead.
- artifact/vcs/worktree providers: reported, not served.
- Native slash commands: occx has no custom slash dispatch surface
  yet; server commands go through MCP/skill (one grade below native).
- JS/TS plugins and npm installation (see Discovery).

## Selftest

```
sh test/selftest.sh   # 50 checks: discovery, trust three-state,
                      # approval negative probe, hook mapping,
                      # MCP, install-hooks merge/idempotent
```
