# cxu-git plugin

Git panel for opencode-fast (ococ), semantics copied from
codex-react-ui (cxu) `GitReviewPanel.tsx` +
`gitWorkspace.ts`: **Changes / History / Branches / Stash**
tabs, diff viewing, stage/unstage, discard, commit/amend,
fetch/pull/push, branch checkout/create/delete, stash
push/apply/pop/drop.

Independent plugin package — not embedded in the main
program. No hooks: it never touches the system prompt or
tool descriptions (free-model prompt shape stays intact).

## 安装 (install)

```bash
tar xzf cxu-git-plugin-<version>-linux-x64.tgz
mkdir -p ~/.config/opencode/plugin
cp -r cxu-git ~/.config/opencode/plugin/
# or project-local: cp -r cxu-git .opencode/plugin/
```

## 激活 (activate)

Active by default once installed. In the TUI:

- `/cxu-git` — open the Git panel frontend
  (tab/shift+tab switch tab, wheel scroll, `ctrl+t` modal
  panel keys: `1-4` tabs, `j/k` select, `enter`
  diff/show/checkout/apply, `a` stage, `u` unstage,
  `A`/`U` stage-all/unstage-all, `f` fetch, `p` pull,
  `P` push, `s` stash-push, `o` stash-pop, `r` refresh,
  `esc` back, `d` discard (Changes) / delete branch /
  drop stash — first `d` shows the panel's confirm text
  (`Discard changes in <path>? This cannot be undone.` /
  `Delete branch <name>?` / `Drop stash@{n}? ...`), second
  `d` on the same row runs it, any other key cancels).
  `/opencode` switches back, same session.
- `/cxu-git-changes|history|branches|stash` — panel tabs as text
- `/cxu-git-diff [path] [--staged]`, `/cxu-git-show <sha>`
- `/cxu-git-diff-remote` — cxu `gitDiffToRemote`: HEAD sha +
  `diff <upstream>...HEAD` (upstream falls back to
  `origin/HEAD`, diff falls back to `diff HEAD`)
- `/cxu-git-stage|unstage <path...>`, `/cxu-git-stage-all`,
  `/cxu-git-unstage-all`
- `/cxu-git-commit <message> [--amend]`
- `/cxu-git-fetch`, `/cxu-git-pull`, `/cxu-git-push [-u]`
- `/cxu-git-checkout <branch>`, `/cxu-git-branch-create <name>`,
  `/cxu-git-branch-delete <name> [--force] confirm`
- `/cxu-git-stash-push [-u] [message]`,
  `/cxu-git-stash-apply|pop [index]`,
  `/cxu-git-stash-drop [index] confirm`
- `/cxu-git-discard <path> confirm`

Destructive actions keep the cxu panel's confirm step:
discard, branch-delete and stash-drop require a trailing
`confirm`. Remote branches cannot be checked out directly
(the panel disables it); create a local branch instead.

Standalone CLI (same commands): `./cxu-git changes`,
`./cxu-git stage <path>`, `./cxu-git commit <message>`.
`CXU_GIT_CWD` overrides the repository directory.

Git invocations mirror cxu: `-c core.quotepath=false`,
`LC_ALL=C`, `GIT_OPTIONAL_LOCKS=0`, `status --porcelain=v1
-z --untracked-files=all`, `fetch --prune`, `pull --ff-only`.

## 禁用 (disable)

`/plugins` in the TUI toggles the plugin off, or rename the
directory: `mv ~/.config/opencode/plugin/cxu-git{,.disabled}`.

## 卸载 (uninstall)

```bash
rm -rf ~/.config/opencode/plugin/cxu-git
```

No state files are kept; removing the directory is complete.

## 已知边界

- Commit message / new branch name / stash message are
  entered via slash commands, not inline text fields.
- SSH-remote workspaces (cxu's ssh git runner) are not
  supported; local repositories only.
