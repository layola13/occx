# ococ-compat — use ococ (opencode) from occx (codex)

A codex-shaped plugin that bridges ococ configuration into occx.
Neither core changes: compatibility lives in this package
(lion layered scheme, 2026-12-28). Sources read first-hand in
`ococref/lib`: `config*.ml`, `models_catalog.ml`, `free_models.ml`,
`plugin.ml`, `plugin_wiring.ml`, `tui_slash.ml`, `system_prompt.ml`,
`agent.ml`, `tool_*.ml`, and `plugins/cxu`.

## Honest matrix

| surface | status |
|---|---|
| Paid / own-key models, openai-shaped providers | ✅ translated to `model_providers` + catalog |
| Cross-protocol providers (anthropic/gemini/chat), key rotation, aliases | ✅ via cxu gateway single entry (`gateway-config`), translation stays ococ-side |
| Model catalog (`model_catalog_json`) | ✅ generated, caps positive, free models marked |
| Plugin tools | ✅ over MCP bridge (`ococ_status/models/slash/profile/config`) |
| Hook layer | ⚠️ partial: constraint semantics map only where equivalent, fail closed, never silently skipped |
| Slash state commands | ✅ status/models/agents/mcps/plugins/connect/usage/sessions/help |
| Slash panel commands, sidebar, TUI plugins | ❌ incompatible — no equivalent surface in codex; explicit error, not faked |
| System prompt + tool combination + agent modes | ⚠️ optional profile (`profile/`), approximation layer |
| Free models | ⚠️ catalogued and marked, **not guaranteed**: the opencode free channel judges request shape (prompt/tool/header); a codex-shaped request may be refused with a free-usage-limit error. For guaranteed free inference, delegate the whole turn to ococ. |
| Session/message/part model, compaction, subagent internals | ❌ not portable; belongs to ococ runtime |

## Use

```sh
bin/ococ-compat doctor          # what ococ config was found
bin/ococ-compat models          # model list, free marked
bin/ococ-compat catalog > model_catalog.json
bin/ococ-compat config          # codex config.toml block (no secrets copied)
bin/ococ-compat gateway-config  # cxu gateway single-entry block
bin/ococ-compat slash models    # bridged slash state command
bin/ococ-compat profile         # opencode agent profile
bin/ococ-compat install         # write managed block into $CODEX_HOME/config.toml (backup kept)
bin/ococ-compat uninstall       # remove the managed block
bin/ococ-compat mcp             # MCP stdio server (wired via .mcp.json)
```

Secrets: `apiKey` values from ococ config are never copied by
default; an `env_key` name is emitted instead (`--inline-key`
opts in explicitly). Gateway mode keeps real keys on the ococ
side; only the gateway token reaches occx.

## Dual-plugin conflict (ococrouter)

`config.toml` has a single owner. While ococrouter is connected
(`model_provider = "openairouter"`, single-quoted literal string
detected too), openairouter discovery is the
single source for models/free labeling and it injects prompt/tools
itself, so this plugin's static `models`/`catalog`/`config`/
`gateway-config`/`profile`/`install` refuse explicitly (nothing
written) instead of double-sourcing or double-injecting. MCP/slash
state commands that do not duplicate router state keep working
(`ococ_status`, slash agents/mcps/plugins/…; `ococ_models`,
`ococ_profile`, `ococ_config`, slash models/connect refuse), and
`uninstall` always stays available as remediation. Symmetrically,
`ococrouter connect`/`off`/`effort` refuse while this plugin's
managed block is present. To switch owners: `ococ-compat
uninstall` then `ococrouter connect`, or `ococrouter off` then
`ococ-compat install`. In conflict state (both present) the
remediation order is fixed and identical in both plugins' errors:
1) `ococ-compat uninstall` 2) `ococrouter off` 3) retry — never
`off` first; `uninstall` removes only the block (never restores
its backup), and `off` strips any compat block left in the router
backup, so uninstall never revives the block.

## Test

```sh
python3 test/test_ococ_compat.py
```
