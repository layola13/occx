#!/usr/bin/env bash
# Build the independent plugin tarball:
# cxu-theme-plugin-<version>-linux-x64.tgz containing
# cxu-theme/{server,tui,cxu-theme,README.md,sources}.
set -euo pipefail
cd "$(dirname "$0")"
VERSION="${1:?usage: package.sh <version>}"
./build.sh
stage="$(mktemp -d)"
trap 'rm -rf "$stage"' EXIT
mkdir -p "$stage/cxu-theme"
cp server tui cxu-theme README.md build.sh package.sh \
   cxu_theme_common.ml server.ml tui.ml cxu-theme.ml "$stage/cxu-theme/"
chmod +x "$stage/cxu-theme/server" "$stage/cxu-theme/tui" "$stage/cxu-theme/cxu-theme"
tar czf "cxu-theme-plugin-$VERSION-linux-x64.tgz" -C "$stage" cxu-theme
echo "cxu-theme-plugin-$VERSION-linux-x64.tgz"
