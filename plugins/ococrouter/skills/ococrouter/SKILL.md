# ococrouter

Use when the user wants occx to run on ococ relay/free models via
openairouter, or asks to switch model / thinking depth (/connect).
Run `bin/ococrouter connect` to list models, then
`bin/ococrouter connect <model> --effort <level>` to set model and
reasoning effort. For thinking depth alone (/effort, ococ usage):
`bin/ococrouter effort` shows current + levels, `bin/ococrouter effort
<level>` sets it (none/minimal/low/medium/high/xhigh).
`bin/ococrouter off` restores the original config.
Never invent a router port or model name; discovery is the source.
If connect refuses over an ococ-compat block, relay it and tell the
user to run ococ-compat uninstall first; never edit config.toml by
hand to bypass the single-owner check.
