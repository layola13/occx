# ococplugin

Use ococ (opencode) plugins already installed on this machine from
occx. The bridge discovers global (`~/.config/opencode`) and project
(`.opencode`) plugins; only hash-pinned trusted plugins execute.

- `ococplugin_doctor` MCP tool: discovery, trust state, supported /
  unsupported surfaces. If a plugin is untrusted, tell the user to
  run `ococplugin trust <name>` — never work around it.
- Plugin tools appear as `<plugin>__<tool>` MCP tools. They run
  unsandboxed (MCP caliber); approval is occx-side.
- `ococplugin_command` MCP tool runs plugin server commands.
- `ococplugin_hooks` MCP tool lists every ococ hook point with its
  occx mapping or explicit unsupported reason. Constraint hooks
  (tool execute.before, shell create.before, permission evaluate,
  session prompt) fail closed; unsupported hooks never silently pass.
- TUI/sidebar/panel/transform surfaces are explicitly unsupported;
  say so instead of approximating them.
