#!/usr/bin/env bash
# Build the independent plugin tarball:
# cxu-explorer-plugin-<version>-linux-x64.tgz containing
# cxu-explorer/{server,tui,frontend,README.md,sources}.
set -euo pipefail
cd "$(dirname "$0")"
VERSION="${1:?usage: package.sh <version>}"
./build.sh
stage="$(mktemp -d)"
trap 'rm -rf "$stage"' EXIT
mkdir -p "$stage/cxu-explorer"
cp server tui frontend README.md build.sh package.sh \
   explorer_common.ml server.ml tui.ml frontend.ml "$stage/cxu-explorer/"
chmod +x "$stage/cxu-explorer/server" "$stage/cxu-explorer/tui" "$stage/cxu-explorer/frontend"
tar czf "cxu-explorer-plugin-$VERSION-linux-x64.tgz" -C "$stage" cxu-explorer
echo "cxu-explorer-plugin-$VERSION-linux-x64.tgz"
