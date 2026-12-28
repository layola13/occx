#!/usr/bin/env bash
# Build the independent plugin tarball:
# cxu-permission-plugin-<version>-linux-x64.tgz containing
# cxu-permission/{server,tui,cxu-permission,README.md,sources}.
set -euo pipefail
cd "$(dirname "$0")"
VERSION="${1:?usage: package.sh <version>}"
./build.sh
stage="$(mktemp -d)"
trap 'rm -rf "$stage"' EXIT
mkdir -p "$stage/cxu-permission"
cp server tui cxu-permission README.md build.sh package.sh \
   cxu_permission_common.ml server.ml tui.ml cxu_permission_cli.ml "$stage/cxu-permission/"
chmod +x "$stage/cxu-permission/server" "$stage/cxu-permission/tui" "$stage/cxu-permission/cxu-permission"
tar czf "cxu-permission-plugin-$VERSION-linux-x64.tgz" -C "$stage" cxu-permission
echo "cxu-permission-plugin-$VERSION-linux-x64.tgz"
