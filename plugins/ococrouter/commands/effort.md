# /effort — set reasoning depth (ococ usage)

Same as ococ: `/effort` is the variant/thinking-depth picker
(ococ aliases: `/thinking`, `/variants`). Run the OCaml plugin binary:

    bin/ococrouter effort [<level>]

- No level: show the current `model_reasoning_effort` from config.toml
  (or unset/model default) and list the levels, marking the current one.
- With level: set `model_reasoning_effort` in `$CODEX_HOME/config.toml`,
  preserving the rest of the config. Takes effect for new occx
  sessions/turns reading config.toml.
- Levels (ococ OpenAI variant vocabulary): `none`, `minimal`, `low`,
  `medium`, `high`, `xhigh`. Anything else is rejected, nothing written.
- No router needed: this only edits config, unlike `/connect` which
  discovers models from openairouter first.
