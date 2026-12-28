# cxu-lang plugin for opencode-fast (ococ)

An independent plugin (not part of the main program): it ships
as its own tarball, `cxu-lang-plugin-<version>-linux-x64.tgz`,
containing the `server`, `tui` and `cxu-lang` executables,
the locale packs in `locales/`, plus sources.

UI language switching with cxu (codex-react-ui) semantics:
ten locales in cxu picker order — English, 简体中文,
繁體中文, 日本語, 한국어, Tiếng Việt, Deutsch, Français,
Español, Português — storage key `codex-ultra.locale`,
aliases `tc`/`zh-Hant`/`zh-HK` → `zh-TW` and
`cn`/`zh-Hans` → `zh`, unsupported or unset → English, and
per-key fallback `pack[locale] ?? pack[en] ?? key` with
`{name}` interpolation. The packs in `locales/` are cxu's
own translation tables (`cn.json` renamed `zh.json`,
`tc.json` renamed `zh-TW.json`), loaded lazily (chosen pack
plus English only).

The choice persists in `~/.config/opencode/cxu-lang.json`,
shared with the host: host TUI chrome copy follows it on
next start (see `docs/I18N.md` for the host/plugin i18n
standard), plugin copy follows immediately. UI copy only —
no hooks, the system prompt and tool surface are never
touched.

## Commands

```
/cxu-lang              list languages (● = current)
/cxu-lang zh           switch (code or native label, e.g. 简体中文)
/cxu-lang-list         same list
/cxu-lang-status       current language + pack coverage
/cxu-lang-t app.language        translate a cxu i18n key
/cxu-lang-t app.currentRelay provider=foo   {name} interpolation
/cxu-lang-help
```

The sidebar shows the current language (`cxu-lang: 简体中文
(/cxu-lang)`; refreshed on restart). A standalone `cxu-lang`
CLI shares the same commands and store:
`cxu-lang [code|label|list|status|help]`,
`cxu-lang t <key> [name=value ...]`.

## Install

Download the plugin tarball from the release page (separate
from the main program assets), then:

```bash
mkdir -p ~/.config/opencode/plugin
tar xzf cxu-lang-plugin-<version>-linux-x64.tgz -C ~/.config/opencode/plugin
ls ~/.config/opencode/plugin/cxu-lang   # server  tui  cxu-lang  locales/  ...
chmod +x ~/.config/opencode/plugin/cxu-lang/server \
         ~/.config/opencode/plugin/cxu-lang/tui \
         ~/.config/opencode/plugin/cxu-lang/cxu-lang
```

Project-local install works the same way into
`<project>/.opencode/plugin/` instead of the global config
dir. From source (inside the ococ repo):
`cd plugins/cxu-lang && ./build.sh`, then copy the directory
into `~/.config/opencode/plugin/`.

## Activate

Restart opencode-fast (plugins load at startup), then
`/cxu-lang` and pick a code, e.g. `/cxu-lang zh`. Verify it
loaded: `opencode plugin list` shows `cxu-lang`.

## Disable

Remove or rename `~/.config/opencode/plugin/cxu-lang`
(or toggle it off in `/plugins`) and restart. The stored
locale in `~/.config/opencode/cxu-lang.json` remains, so
host copy keeps the language; delete that file to return
to English.

## Uninstall

```bash
rm -rf ~/.config/opencode/plugin/cxu-lang
rm -f ~/.config/opencode/cxu-lang.json
```

## Boundaries

Host core strings follow the locale through the host
catalog (`lib/i18n_catalog.ml`) from the next start;
long-tail copy without a catalog entry falls back to
English. The embedded Web UI bundle and CLI `--help`
remain English, as in the original. Pack coverage per
locale is reported by `/cxu-lang-status` (cxu's non-Chinese
packs are partial; missing keys fall back to English,
exactly as in cxu).
