# kilomodel plugin for opencode-fast (ococ)

An independent plugin (not part of the main program): it ships
as its own tarball, `kilomodel-plugin-<version>-linux-x64.tgz`,
containing the `server`, `tui` and `kilomodel` executables plus
sources.

It provides the **KiloCode free models** (ratio x0), split out
of the cxu relay connector into its own plugin. Semantics are
copied from codex-react-ui (freehand branch)
`backends/relay-config/src/relay/omniRouteFree.ts`
(`buildKiloCodeGroup` / `fetchKiloCodeFreeModels` /
`eligibleKiloCodeFreeModels`) and `relayProtocolGateway.ts`
(`upstreamHeaders`):

- provider/group id `kilocode`, name `KiloCode`, ratio x0
- base URL `https://api.kilo.ai/api/openrouter`
- response protocol `openai-response` (fixed), i.e. the
  `@ai-sdk/openai` provider package in the opencode config
- `authType: none` — no `Authorization` header, no keys
  (an optional user api key can be set, see below)
- `User-Agent: opencode-kilo-provider` on every request,
  model fetch and inference alike
- a catalog model is eligible when it is marked `isFree` or
  its id ends in `:free` / `-free`
- default model preference: `kilo-auto/free`, then any
  `kilo-auto*`, then the first model
- catalog metadata is carried into the synced model
  entries: context + output limits (`context_length`,
  `top_provider.max_completion_tokens`), input modalities
  (`architecture.input_modalities` / `modality`), and
  `tool_call` / `reasoning` from `supported_parameters`,
  with zero cost (x0) — vision/tool models are not
  flattened to plain text in `/model`
- fetch uses the reference 10s timeout and reports
  `KiloCode Free models returned HTTP <status>` on a
  non-2xx catalog reply

## 安装 (install)

Unpack the tarball into the plugin directory:

```bash
mkdir -p ~/.config/opencode/plugin
tar xzf kilomodel-plugin-<version>-linux-x64.tgz \
  -C ~/.config/opencode/plugin
```

(or project-local: `.opencode/plugin/` in the project root).
Restart opencode; check with `opencode plugin list` — it
should show `kilomodel local`.

## 激活 (activate / use)

Slash commands (namespaced `/kilomodel-*`):

- `/kilomodel` — fetch the free catalog, sync, and show it
- `/kilomodel-fetch` — `GET <base>/models`, keep eligible
  free models, sync provider `kilocode` into the config
- `/kilomodel-list` — list stored free models (`*` = default)
- `/kilomodel-sync` — rewrite the `kilocode` provider entry
  in `~/.config/opencode/opencode.json` (only that entry is
  touched; the rest of the config is preserved)
- `/kilomodel-use [id]` — set the default model
  (`model: kilocode/<id>` in config; default `kilo-auto/free`)
- `/kilomodel-status` — base URL, protocol, auth, model
  count/source, default, whether synced into config
- `/kilomodel-key [key|clear]` — optional api key
  (default none; shown masked, stored 0600)
- `/kilomodel-remove` — remove the `kilocode` provider entry
  (and a `kilocode/*` default model) from the config
- `/kilomodel-test [id]` — real probe: `POST <base>/responses`
  with `hi`, same headers as inference; reports HTTP
  status, latency and the reply snippet
- `/kilomodel-help`

After fetch/sync the models are usable from `/model` like any
other provider, e.g. `kilocode/kilo-auto/free`.

If the catalog cannot be fetched and no earlier fetch is
stored, the bundled cxu pi-relay defaults are used
(`kilo-auto/free`, `stepfun/step-3.7-flash:free`,
`nvidia/nemotron-3.5-lightning:free`) and the status source
shows `fallback`. A previously fetched catalog is kept on
fetch failure.

State lives in `~/.config/opencode/kilomodel.json` (0600).
Env overrides: `KILOMODEL_BASE_URL`, `KILOMODEL_STORE`,
`OPENCODE_CONFIG`.

The standalone `kilomodel` CLI in the tarball runs the same
commands in a terminal: `kilomodel fetch|list|use|status|...`.

No hooks: the plugin never touches the system prompt or the
tool surface.

## 禁用 (disable)

`/kilomodel-remove` removes the provider from the config
(models disappear from `/model`); the plugin itself can also
be toggled off in `/plugins`.

## 卸载 (uninstall)

```bash
rm -rf ~/.config/opencode/plugin/kilomodel
rm -f ~/.config/opencode/kilomodel.json
```

and remove the `kilocode` entry under `provider` in
`~/.config/opencode/opencode.json` if present
(`/kilomodel-remove` does this before uninstalling).
