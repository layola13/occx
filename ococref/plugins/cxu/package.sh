#!/usr/bin/env bash
# Build the independent plugin tarball:
# cxu-plugin-<version>-linux-x64.tgz containing
# cxu/{server,tui,cxu,README.md,sources}.
set -euo pipefail
cd "$(dirname "$0")"
VERSION="${1:?usage: package.sh <version>}"
./build.sh
stage="$(mktemp -d)"
trap 'rm -rf "$stage"' EXIT
mkdir -p "$stage/cxu"
cp server tui cxu README.md build.sh package.sh \
   cxu_console.ml cxu_common.ml server.ml tui.ml cxu.ml "$stage/cxu/"
chmod +x "$stage/cxu/server" "$stage/cxu/tui" "$stage/cxu/cxu"
tar czf "cxu-plugin-$VERSION-linux-x64.tgz" -C "$stage" cxu
echo "cxu-plugin-$VERSION-linux-x64.tgz"
