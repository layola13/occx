#!/usr/bin/env bash
# Build the independent plugin tarball (not part of the main
# program package): axonhub-plugin-<version>-linux-x64.tgz
# containing axonhub/{server,tui,frontend,README.md,sources}.
set -euo pipefail
cd "$(dirname "$0")"
VERSION="${1:?usage: package.sh <version>}"
./build.sh
stage="$(mktemp -d)"
trap 'rm -rf "$stage"' EXIT
mkdir -p "$stage/axonhub"
cp server tui frontend README.md build.sh package.sh \
   axonhub_common.ml server.ml tui.ml frontend.ml "$stage/axonhub/"
chmod +x "$stage/axonhub/server" "$stage/axonhub/tui" "$stage/axonhub/frontend"
tar czf "axonhub-plugin-$VERSION-linux-x64.tgz" -C "$stage" axonhub
echo "axonhub-plugin-$VERSION-linux-x64.tgz"
