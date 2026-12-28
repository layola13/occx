#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
VERSION="${1:?usage: package.sh <version>}"
./build.sh
stage="$(mktemp -d)"; trap 'rm -rf "$stage"' EXIT
mkdir -p "$stage/muse-mode"
cp server tui frontend README.md build.sh package.sh server.ml tui.ml frontend.ml "$stage/muse-mode/"
# shared waterfall sources (single source in plugins/ocmini +
# plugins/muse-mode; copies ship in every waterfall package so
# each tarball builds standalone)
for f in ocmini_cmd.ml ocmini_tools.ml ocmini_error.ml muse_common.ml waterfall_actions.ml; do
  if [ -f "$f" ]; then cp "$f" "$stage/muse-mode/"
  elif [ -f "../ocmini/$f" ]; then cp "../ocmini/$f" "$stage/muse-mode/"
  else cp "../muse-mode/$f" "$stage/muse-mode/"; fi
done
chmod +x "$stage/muse-mode/server" "$stage/muse-mode/tui" "$stage/muse-mode/frontend"
tar czf "muse-mode-plugin-$VERSION-linux-x64.tgz" -C "$stage" muse-mode
echo "muse-mode-plugin-$VERSION-linux-x64.tgz"
