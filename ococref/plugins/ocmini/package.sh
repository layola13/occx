#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
VERSION="${1:?usage: package.sh <version>}"
./build.sh
stage="$(mktemp -d)"; trap 'rm -rf "$stage"' EXIT
mkdir -p "$stage/ocmini"
cp server tui frontend README.md build.sh package.sh server.ml tui.ml frontend.ml "$stage/ocmini/"
# shared waterfall sources (single source in plugins/ocmini +
# plugins/muse-mode; copies ship in every waterfall package so
# each tarball builds standalone)
for f in ocmini_cmd.ml ocmini_tools.ml ocmini_error.ml muse_common.ml waterfall_actions.ml; do
  if [ -f "$f" ]; then cp "$f" "$stage/ocmini/"
  elif [ -f "../ocmini/$f" ]; then cp "../ocmini/$f" "$stage/ocmini/"
  else cp "../muse-mode/$f" "$stage/ocmini/"; fi
done
chmod +x "$stage/ocmini/server" "$stage/ocmini/tui" "$stage/ocmini/frontend"
tar czf "ocmini-plugin-$VERSION-linux-x64.tgz" -C "$stage" ocmini
echo "ocmini-plugin-$VERSION-linux-x64.tgz"
