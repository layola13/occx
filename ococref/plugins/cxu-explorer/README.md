# cxu-explorer plugin

Workspace Explorer for ococ, mirroring codex-react-ui (cxu)
`WorkspaceExplorerPanel` + `useWorkspaceFileMutations` semantics:
file tree (directories first, then name), "Search loaded files"
(path substring, case-insensitive, max 100, "No matching loaded
files."), Hidden toggle (dotfiles off by default), new file /
new folder (in root or in the selected folder; creating a file
opens it, creating a folder expands it), rename (F2), delete
with "Delete …? This cannot be undone." confirmation, copy /
paste, move, editor tabs with dirty ●, Saved / Unsaved changes ·
N lines header, language status bar, code view (editor full
width). Invalid names (empty, `.`, `..`, containing `..`) are
rejected, as in cxu `joinChildPath`.

All paths are confined to the workspace root (the directory ococ
was started in, or `CXU_EXPLORER_ROOT`): `..` escapes and
absolute paths outside the root are rejected. Saves are atomic
(temp file + rename). Files over 1 MiB or containing NUL bytes
are not opened for editing. No hooks: the plugin never touches
the system prompt or tool descriptions.

Differences from cxu, stated plainly: cxu search covers only
already-loaded directories; this plugin walks the workspace
(capped at 20000 entries) with the same result shape and limit.
cxu drag-and-drop move and the right-click menu map to keys
(`y` copy, `p` paste, `m` move into the search-named directory,
or `/cxu-explorer-move`). SSH workspaces are not supported.

## Install / activate / disable / uninstall

Install (global):

```sh
mkdir -p ~/.config/opencode/plugin
tar xzf cxu-explorer-plugin-<version>-linux-x64.tgz -C ~/.config/opencode/plugin
```

Or per project: extract into `.opencode/plugin/` instead.
The plugin is active by default once installed; check with
`opencode plugin list` (shows `cxu-explorer local`).

Disable: rename or remove `~/.config/opencode/plugin/cxu-explorer`
(or toggle it in `/plugins`). Uninstall: delete that directory.
Nothing else is written outside your workspace files themselves.

## Commands

- `/cxu-explorer [path]` — open the explorer frontend
  (tree top ~42%, editor below, like cxu). `/opencode` switches
  back to the original frontend, same session.
- `/cxu-explorer-tree [path] [--hidden]`
- `/cxu-explorer-search <query> [--hidden]`
- `/cxu-explorer-open <path>` — numbered preview
- `/cxu-explorer-new-file <path>` / `/cxu-explorer-new-folder <path>`
- `/cxu-explorer-rename <path> <new-name>`
- `/cxu-explorer-delete <path> --yes`
- `/cxu-explorer-copy <path> <dest-dir>` /
  `/cxu-explorer-move <path> <dest-dir>`
- `/cxu-explorer-help`

Frontend keys: `ctrl+e` claims/releases the keyboard (outside
modal the composer stays live). In the tree: `j`/`k` move,
`enter` expand/open, `h` collapse, `/` search, `.` Hidden,
`n` new file, `N` new folder, `F2` rename, `D` delete
(confirm), `y` copy, `p` paste, `m` move, `r` refresh,
`c` code view, `tab` next editor tab, `x` close tab.
In the editor: type to edit, `ctrl+s` save, `esc` back to the
tree (dirty files ask before discarding).
