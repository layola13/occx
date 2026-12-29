Run the ococplugin host bridge: `ococplugin doctor` lists ococ
plugins already installed globally/project-locally with trust state
and supported/unsupported surfaces; `ococplugin trust <name>` pins a
plugin binary hash so it may execute; trusted plugin tools are MCP
tools named `<plugin>__<tool>`, server commands go through the
ococplugin_command MCP tool, and `ococplugin install-hooks` wires
mapped hooks into codex hooks.json. Untrusted plugins never run.
