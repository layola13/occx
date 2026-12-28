# codex-skin plugin for opencode-fast (ococ)

An independent plugin (not part of the main program): it ships as
its own tarball, `codex-skin-plugin-<version>-linux-x64.tgz`,
containing the `server` and `tui` executables plus sources.

Skin only: it never rewrites the system prompt or tool
descriptions. It adds two slash commands:

- `/codex-skin` — switch the whole TUI to the Codex CLI
  layout: session header (`>_ Muse`, directory, model),
  transcript cells (user `›`, assistant/tool `•`), composer
  (`›` prompt, "Ask Codex to do anything" placeholder),
  footer (`? for shortcuts` + model · directory), Working
  status line with elapsed timer and shimmer, exec/exploring/
  plan/patch/approval cells, pending-input preview,
  context-left statusline, ctrl+t transcript pager with
  search and vim selection, ctrl+l prompt rail (cxu
  ChatFloorRail semantics: Prompts floors click/enter jump
  to the user message with flash, Scheduled (n) tab from
  `~/.config/opencode/codex-scheduled-tasks.json`, Requests
  count chip for the running turn + queued prompts, collapse
  shrink, vertical-only header drag, j/k + wheel list scroll
  on Scheduled/Requests, live-turn prompt included as a floor; prefs in
  `~/.config/opencode/codex-prompt-rail.json`), and the Codex theme (dark accent
  `#63A8F8`, light `#1C64C8`). Full item table:
  `CODEX-TUI-PARITY.md`.
  Same session, same slash commands. `/opencode` (or
  `/codex-skin` again, or `/codex-off`) switches back to the
  original opencode frontend.
Toggle state lives in `~/.config/opencode/codex-skin.json`
(`{"skin":bool}`), shared by the plugin's server and tui
processes. It defaults to off; installing the plugin changes
nothing until you run the slash command. Legacy state files
with a `"prompt"` field are ignored. To back up and remove
legacy codex state entirely, run `opencode --clean-codex`.

## Install

Download the plugin tarball from the release page (separate from
the main program assets), then:

```bash
mkdir -p ~/.config/opencode/plugin
tar xzf codex-skin-plugin-<version>-linux-x64.tgz -C ~/.config/opencode/plugin
ls ~/.config/opencode/plugin/codex-skin   # server  tui  frontend  README.md  ...
chmod +x ~/.config/opencode/plugin/codex-skin/server \
         ~/.config/opencode/plugin/codex-skin/tui \
         ~/.config/opencode/plugin/codex-skin/frontend
```

Project-local install works the same way into
`<project>/.opencode/plugin/` instead of the global config dir.

From source (inside the ococ repo):

```bash
cd plugins/codex-skin && ./build.sh
mkdir -p ~/.config/opencode/plugin
cp -r ../codex-skin ~/.config/opencode/plugin/
```

## Activate

Restart opencode-fast (plugins load at startup), then in the TUI:

```
/codex-skin     # enter the Codex CLI layout
/opencode       # back to the original opencode frontend
```

Verify it loaded: `opencode plugin list` shows `codex-skin`, and
the sidebar shows the `codex-skin: /codex-skin /codex-off`
slot line.

## Disable

Any of these, in increasing strength:

1. Switch back with `/opencode` (or `/codex-off` in the TUI).
   The plugin stays installed but inert.
2. Disable the plugin in the TUI plugins dialog (it stops
   loading its hooks/commands), or remove/rename its directory
   so discovery skips it:

   ```bash
   mv ~/.config/opencode/plugin/codex-skin \
      ~/.config/opencode/plugin/codex-skin.disabled
   ```

   Restart opencode-fast. Rename back to re-enable.

## Uninstall

```bash
rm -rf ~/.config/opencode/plugin/codex-skin
rm -f ~/.config/opencode/codex-skin.json
```

Restart opencode-fast. No other files are touched; the main
program has no codex-specific logic to remove.

## How it works

- Server part (`server`): inert. No hooks, no commands; the
  plugin never touches prompt assembly.
- TUI part (`tui`): registers the slash commands.
  `/codex-skin` answers with a `dispatch_result` mode request
  (`"codex"`) plus a `layout.frontendRenderer` pointing at the
  plugin's own `frontend` renderer process and a theme
  request; the host forwards state snapshots to that process
  and paints the lines it returns, on the same session.
  `/codex-off` restores the previous theme and returns to the
  original frontend.
- Both parts are plain NDJSON plugin processes (see
  `docs/PLUGIN-OCAML.md`); the host only gained generic hooks
  (plugin theme/mode/frontend-renderer requests, modal keys,
  clipboard and older-history actions).

License: theme material adapted from openai/codex under
Apache-2.0; see `NOTICE`.
