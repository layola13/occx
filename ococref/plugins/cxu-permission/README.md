# cxu-permission plugin for opencode-fast (ococ)

An independent plugin (not part of the main program): it
ships as its own tarball,
`cxu-permission-plugin-<version>-linux-x64.tgz`, containing
the `server`, `tui` and `cxu-permission` executables plus
sources.

Switch the permission mode mid-conversation, without
restarting. ococ has exactly two permission modes:

- **Ask** (`prompt`, the default) — permission requests ask
  you per action.
- **Full Access / Safe Bypass** (`autoaccept`) — no
  per-action prompts; non-required asks are auto-approved
  once, while explicit denies and required requests still
  prompt, so command safeguards remain active. This is the
  same mode as `--auto` / `--yolo` /
  `--dangerously-skip-permissions` at startup.

## Commands

- `/cxu-permission` — show the current mode
- `/cxu-permission full` — Full Access / Safe Bypass
- `/cxu-permission ask` — ask per action
- `/cxu-permission toggle` — switch between the two
- `/cxu-permission status` / `/cxu-permission help`
- Aliases: `/cxu-permission-full`, `/cxu-permission-ask`,
  `/cxu-permission-toggle`, `/cxu-permission-status`

Switching applies to the live session immediately (the
composer metadata shows `auto` in full-access mode) and is
stored in `cli.json` `session.permissions`, so it survives
restarts. Only that entry is touched; the rest of
`cli.json` is preserved. A standalone CLI with the same
commands ships in the package (`cxu-permission full`, …).

## Install

Download the plugin tarball from the release page (separate
from the main program assets), then:

```bash
mkdir -p ~/.config/opencode/plugin
tar xzf cxu-permission-plugin-<version>-linux-x64.tgz -C ~/.config/opencode/plugin
ls ~/.config/opencode/plugin/cxu-permission   # server  tui  cxu-permission  README.md  ...
chmod +x ~/.config/opencode/plugin/cxu-permission/server \
         ~/.config/opencode/plugin/cxu-permission/tui \
         ~/.config/opencode/plugin/cxu-permission/cxu-permission
```

Project-local install works the same way into
`<project>/.opencode/plugin/` instead of the global config
dir.

From source (inside the ococ repo):

```bash
cd plugins/cxu-permission
./build.sh
./package.sh <version>
```

## Activate / disable / uninstall

- Activate: installed plugins load automatically on
  startup; check with `/plugins`.
- Disable: toggle it off in `/plugins`, or move the
  `cxu-permission` directory out of the plugin dir.
- Uninstall: delete
  `~/.config/opencode/plugin/cxu-permission` (and the
  project-local copy if any). The stored mode stays in
  `cli.json` `session.permissions`; set it back to
  `"prompt"` there if you want the default.
