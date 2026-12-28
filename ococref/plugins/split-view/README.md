# split-view plugin for opencode-fast (ococ)

An independent plugin (not part of the main program): it ships
as its own tarball, `split-view-plugin-<version>-linux-x64.tgz`,
containing the `server`, `tui` and `frontend` executables plus sources.

It adds a split view: two sessions side by side in one
terminal. The live pane owns the composer; the other pane is a
live view of the second session — its transcript tail keeps
refreshing while it works (streaming output, tool activity,
queued prompts), with a `Working…` spinner and elapsed time
while it is busy, including turns driven from another
terminal. Click the other pane (or run `/splitview focus`) to
swap focus — the other session becomes live and the outgoing
one becomes the other pane, still working in view, so both
sessions stay editable and neither freezes at the swap. You
can start a long turn in one pane, swap, and keep typing in
the other while watching the first finish.

Open it either way, following the cxu (codex-react-ui)
pane flow:

- Right-click a session tab (or anywhere on the session
  surface) and choose **Split left / Split right / Split up /
  Split down**. That opens the **Search conversations**
  picker: the full history catalog, sessions already in a
  pane excluded, running sessions first (green dot, Running
  subtitle) then most recent, at most 40 rows, searchable by
  title/id/directory. The chosen conversation opens in a new
  pane on that side of the right-clicked session and takes
  focus; the base session stays in its pane. The same menu
  carries **Maximize pane** (live pane takes the whole
  frame; **Restore pane** or F8 brings the split back),
  **Close pane** (the other session takes the frame),
  **Reverse Views**, **Close Left View** / **Close Right
  View** (the other side keeps the frame and focus; disabled
  semantics on a rows layout, as in cxu), **Two columns** /
  **Two rows** presets (live session first, peer running-first
  then most recent, equal sizes), **Focus other pane**,
  **Separate View**, grow/shrink and other-pane scroll.
- Slash commands (namespaced, no clash with built-ins):
  `/splitview` toggles the split on/off,
  `/splitview left|right|up|down` splits with a fresh
  session, `/splitview pick [left|right|up|down]` opens the
  Search conversations picker, and `/splitview
  maximize|restore|reverse|close-left|close-right|columns|
  rows|focus|close-live`; `/opencode`
  switches back to the original single-pane opencode layout
  at any time. F6 swaps pane focus, F8 maximizes/restores,
  alt+arrows resize, alt+PgUp/PgDn scroll the other pane.

Splitting with a direction keeps the current session in the
other pane and starts a fresh session in the live pane;
splitting through the picker keeps the base session in its
pane and focuses the chosen one. Re-running a split
direction while already split only changes the direction.
Switching tabs onto the other session swaps the pane the
same way focus does; drafts, scroll position, and in-flight
output survive every swap. While the live pane itself is
busy, click the other pane to swap immediately (a typed
`/splitview focus` applies when the live turn settles).
Dialogs and panels render full-screen over the split, as
usual.

Known gap vs cxu: cxu keeps a recursive layout tree of up
to 6 panes with preset layouts (columns/rows/grid) and
drag-resize handles; this plugin is two panes (picking a
third conversation replaces the other pane), resize is
alt+arrows, and the layout is not persisted across
restarts.

## Install

Download the plugin tarball from the release page (separate
from the main program assets), then:

```bash
mkdir -p ~/.config/opencode/plugin
tar xzf split-view-plugin-<version>-linux-x64.tgz -C ~/.config/opencode/plugin
ls ~/.config/opencode/plugin/split-view   # server  tui  frontend  README.md  ...
chmod +x ~/.config/opencode/plugin/split-view/server \
         ~/.config/opencode/plugin/split-view/tui \
         ~/.config/opencode/plugin/split-view/frontend
```

Project-local install works the same way into
`<project>/.opencode/plugin/` instead of the global config dir.

From source (inside the ococ repo):

```bash
cd plugins/split-view && ./build.sh
mkdir -p ~/.config/opencode/plugin
cp -r ../split-view ~/.config/opencode/plugin/
```

## Activate

Restart opencode-fast (plugins load at startup), then either
right-click a session tab, pick a Split entry and choose a
conversation, or type:

```
/splitview            # toggle split on/off
/splitview right      # or left / up / down (fresh session)
/splitview pick right # Search conversations picker
/splitview maximize   # or restore (F8), reverse, focus
/opencode             # back to original single-pane opencode
```

Verify it loaded: `opencode plugin list` shows `split-view`,
and the sidebar shows the `split-view: /splitview ...` slot line.

## Disable

Any of these, in increasing strength:

1. Close the split (`/opencode`, `/splitview` toggle, or the context menu) and
   simply don't open it again. The plugin stays installed but
   inert.
2. Disable the plugin in the TUI plugins dialog (it stops
   loading its commands and menu entries), or remove/rename
   its directory so discovery skips it:

   ```bash
   mv ~/.config/opencode/plugin/split-view \
      ~/.config/opencode/plugin/split-view.disabled
   ```

   Restart opencode-fast. Rename back to re-enable.

## Uninstall

```bash
rm -rf ~/.config/opencode/plugin/split-view
```

Restart opencode-fast. No other files are touched; the main
program has no split-view-specific logic to remove (only the
generic plugin context-menu and layout hooks).

## How it works

- TUI part (`tui`): registers the `/splitview` and `/opencode` slash commands and
  context-menu entries (`contextMenu` in the plugin ready
  line, cxu order: Split left/right/up/down, Maximize pane,
  Restore pane, Close pane, Reverse Views, Close Left/Right
  View, Two columns, Two rows, Focus other pane, Separate
  View, ...). Each command answers with a
  generic layout request in `dispatch_result`:
  `{"layout": {"split":
  "left|right|up|down|pick-*|maximize|restore|reverse|
  close-left|close-right|preset-columns|preset-rows|focus|
  close|close-live", "session": "<right-clicked tab>",
  "frontendRenderer": "<plugin>/frontend"}}`, and records
  the split state in `~/.config/opencode/split-view.json`.
  The host owns the Search conversations picker and pane
  session state; the plugin never touches the prompt.
- Frontend part (`frontend`): the layout renderer process.
  It owns all split rendering -- pane geometry, separator,
  other-pane header/status, transcript-tail wrapping and
  frame composition. The host is a generic frame client: it
  sends the terminal size, direction/ratio/scroll, its live
  pane's rendered lines and the other session's raw
  tail/title/status, and paints the returned full-frame
  lines. The host keeps the other pane live (refresh on the
  other session's stream events and on the tick; store
  reload for turns driven by another terminal), routes pane
  clicks to focus swaps through ordinary session activation,
  and appends plugin context-menu entries to the tab
  right-click menu. See `docs/PLUGIN-OCAML.md`.
- Server part (`server`): a `session/context` hook that
  tracks the live session while the split is on (shared
  state file) and returns the event unchanged -- split view
  never alters the prompt or tool surface -- plus
  `splitview`/`split-close` commands mirroring the tui
  actions for serve/API callers.
