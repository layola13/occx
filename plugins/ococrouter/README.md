# ococrouter — occx plugin for openairouter (OCaml)

Occx-side half of lion's openairouter (spec:
ococ `plugins/openairouter/docs/OCCX-PLUGIN-SPEC.md`). Written in OCaml
(`src/ococrouter.ml`, dune build), codex plugin shape, occx core untouched.

## Use

```sh
export OCOCROUTER_URL=http://127.0.0.1:<port>/v1   # port from openairouter
export OCOCROUTER_TOKEN=<router-local-token>
bin/ococrouter models                              # all relays + free
bin/ococrouter connect                             # /connect: list
bin/ococrouter connect relay:myrelay/default/some-model --effort high
bin/ococrouter connect free:iceman --effort xhigh
bin/ococrouter effort                              # /effort: show current + levels
bin/ococrouter effort high                         # set thinking depth only
bin/ococrouter status
bin/ococrouter off                                 # byte-restore config
```

`connect` health-checks (`GET /v1/health`), discovers (`GET /v1/relays`),
refuses non-positive model metadata, verifies the model exists, backs up
`$CODEX_HOME/config.toml` to `config.toml.openairouter.bak` (never
overwrites an existing backup), then writes only `model`,
`model_provider`, `model_reasoning_effort` (none/minimal/low/medium/
high/xhigh, codex vocabulary) and `[model_providers.openairouter]`
(`wire_api="responses"`, `requires_openai_auth=false`, bearer token).
Other user config is preserved. `off` byte-restores from backup and
removes it; no alias/env is ever installed, so current and new shells
need no cleanup. Token is masked in all output. Effort semantics:
the `--effort` picked at connect time restores away with `off`, but
an explicit `effort <level>` change made while connected is mirrored
into the restore backup and survives `off`. `effort` is a config
write like `connect`: it refuses (nothing written) while ococ-compat
owns `config.toml` or in conflict state; it works while
openairouter is connected or no plugin owns the config.
Connected detection accepts TOML literal strings too
(`model_provider = 'openairouter'`).

Dual-plugin conflict: `config.toml` has a single owner. `connect`
writes an ococrouter ownership marker and refuses (nothing written,
no backup made) while an ococ-compat managed block is present —
compat's static models/catalog/profile would double-source free
labeling and double-inject prompt/tools against the router. `off`
likewise refuses to byte-restore over a compat block added after
connect. Conflict-state remediation order is fixed and identical in
both plugins' errors: 1) `ococ-compat uninstall` 2) `ococrouter
off` 3) retry — never `off` first in conflict state. `off` also
strips any compat block left inside its backup, so uninstall never
revives it. While connected, ococ-compat's static surface refuses
on its side and router discovery is the single free-labeling
source. `status` reports the config owner (none / ococrouter /
ococ-compat / CONFLICT).

Build: `dune build --root . -j 2` in this directory; binary at
`_build/default/src/ococrouter.exe` (copy/symlink to `bin/ococrouter`).

## Honest status

- Verified: fixture selftest (`test/selftest.sh`) with a mock router —
  discovery, connect+effort, config preservation, off byte-restore,
  idempotent off, bad effort/model rejection, zero-metadata refusal.
- Not yet verified: live openairouter + occx real-entry journey
  (discover → select → real inference → tool round → off restore),
  free-model upstream. Mock pass does not count as通.
