# cxu-theme plugin

The cxu (codex-react-ui) theme pack for opencode, as an
independent plugin. All 19 cxu themes with their exact
palettes (`theme-config.ts` catalogue + `core/palette.ts`):

Official Light, Codex, Codex Light, Codex Dark, Official
Black, Claude Warm, Cursor Minimal, Atmospheric Codex,
Dollar Green, Sakura Pink, Developer (Hidden Leaf), Violet
Night, Midnight Cyan, Neon Terminal, Clean Dawn, Dream
Rose, Studio Black Gold, Glass Blue, ChatGPT.

Each palette is mapped to an opencode v1 theme document
(primary/secondary/accent, text, backgrounds, borders,
diff, markdown, syntax). Applying a theme repaints the
running TUI immediately (host theme request), installs
`themes/cxu-<id>.json` under the config directory so the
native `/themes` dialog lists it, and persists
`theme.name`/`theme.mode` in `cli.json`. No hooks: the
system prompt and tool descriptions are never touched.

## Install / 安装

Unpack into the plugin directory:

```sh
mkdir -p ~/.config/opencode/plugin
tar xzf cxu-theme-plugin-<version>-linux-x64.tgz -C ~/.config/opencode/plugin
```

(or project-local: `.opencode/plugin/`). Restart opencode.

## Activate / 激活

Active by default once installed. Commands:

- `/cxu-theme` — quick theme switcher list (✓ Current,
  preview colours, descriptions; terminal CLI default /
  Follow WEB state)
- `/cxu-theme <id>` — apply, e.g. `/cxu-theme sakura-pink`
  (name and unique prefix also work: `Sakura Pink`, `sakura`)
- `/cxu-theme-list`, `/cxu-theme-show <id>`,
  `/cxu-theme-use <id>`
- `/cxu-theme-install [id|all]` — write `themes/cxu-*.json`
  without applying
- `/cxu-theme-remove [id|all]` — delete installed theme files
- `/cxu-theme-restore` — back to the previous theme
  (CLI default)
- `/cxu-theme-mode cli|web` — terminal toggle from cxu:
  `cli` = CLI default colours, `web` = follow the cxu theme
- `/cxu-theme-status`, `/cxu-theme-help`
- `/cxu-theme-system [dark|light]` (or `/cxu-theme system`) —
  cxu `theme-provider` system mode: dark preference ->
  Official Black, light -> Official Light; preference from
  the argument, `CXU_THEME_SYSTEM`, or `COLORFGBG`
- `/cxu-theme-import <path>` — import user-defined themes
  (cxu `ThemePlugin` JSON, object or array: id, name,
  description, `dark`, `preview.primary/secondary/
  background`); the palette is derived with the exact
  `themePaletteFromPlugin` blends, installed as
  `themes/cxu-<id>.json`, listed/applied like builtins,
  persisted in the store. Builtin-id collisions rejected
- `/cxu-theme-export <id|all> <path>` — export ThemePlugin
  JSON (round-trips through import)
- `/cxu-theme-delete <id>` — delete a user-defined theme
  (file removed; restores previous theme if it was
  current). Builtins cannot be deleted

The standalone `cxu-theme` CLI takes the same commands
(`cxu-theme list`, `cxu-theme use codex-dark`, ...).

State: `~/.config/opencode/cxu-theme.json` (current theme,
terminal mode, previous theme, user-defined themes).

## Disable / 禁用

Remove or rename the plugin directory, or run
`/cxu-theme-restore` to return to the previous theme while
keeping the plugin installed.

## Uninstall / 卸载

```sh
rm -rf ~/.config/opencode/plugin/cxu-theme
rm -f ~/.config/opencode/themes/cxu-*.json \
      ~/.config/opencode/cxu-theme.json
```

and set `theme.name` in `~/.config/opencode/cli.json` back
to `opencode` if it still points at a `cxu-*` theme.
