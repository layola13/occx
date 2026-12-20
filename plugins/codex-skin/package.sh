#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
VERSION="${1:?usage: package.sh <version>}"
./build.sh
stage="$(mktemp -d)"; trap 'rm -rf "$stage"' EXIT
mkdir -p "$stage/codex-skin"
cp server tui frontend README.md NOTICE CODEX-TUI-PARITY.md codex_skin_common.ml build.sh package.sh server.ml tui.ml frontend.ml "$stage/codex-skin/"
# shared waterfall sources (single source in plugins/ocmini +
# plugins/muse-mode; copies ship in every waterfall package so
# each tarball builds standalone)
for f in ocmini_cmd.ml ocmini_tools.ml ocmini_error.ml muse_common.ml waterfall_actions.ml; do
  if [ -f "$f" ]; then cp "$f" "$stage/codex-skin/"
  elif [ -f "../ocmini/$f" ]; then cp "../ocmini/$f" "$stage/codex-skin/"
  else cp "../muse-mode/$f" "$stage/codex-skin/"; fi
done
chmod +x "$stage/codex-skin/server" "$stage/codex-skin/tui" "$stage/codex-skin/frontend"
tar czf "codex-skin-plugin-$VERSION-linux-x64.tgz" -C "$stage" codex-skin
echo "codex-skin-plugin-$VERSION-linux-x64.tgz"
