---
name: ococ-compat
description: Use ococ (opencode) configuration from occx — models, providers, slash state commands, agent profile. Free models are shape-gated and UI panels incompatible; say so plainly.
---

# ococ-compat

When the user asks about ococ/opencode models, providers, plugins,
slash commands or agent behaviour inside occx:

1. Call `ococ_status` first for the real configuration state.
2. `ococ_models` lists models; free ones are marked — warn that
   the opencode free channel judges request shape and a
   codex-shaped request may be refused. Never present a
   free-usage-limit reply as a successful inference.
3. `ococ_slash` runs bridged state commands (status, models,
   agents, mcps, plugins, connect, usage, sessions, help). Panel
   commands return an explicit incompatibility error; relay it,
   do not improvise a panel.
4. `ococ_profile` gives the opencode prompt/tool/agent profile.
   It is an approximation layer, not opencode itself.
5. `ococ_config` shows the generated codex config block; secrets
   are never copied by default (env_key names instead).
6. If a tool refuses because openairouter is connected, relay it:
   router discovery owns models/free labeling and prompt/tool
   injection then; do not fall back to static compat answers.
   Switching owners is ococ-compat uninstall / ococrouter off.
