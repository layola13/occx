#!/usr/bin/env bash
# Build the independent plugin tarball:
# kilomodel-plugin-<version>-linux-x64.tgz containing
# kilomodel/{server,tui,kilomodel,README.md,sources}.
set -euo pipefail
cd "$(dirname "$0")"
VERSION="${1:?usage: package.sh <version>}"
./build.sh
stage="$(mktemp -d)"
trap 'rm -rf "$stage"' EXIT
mkdir -p "$stage/kilomodel"
cp server tui kilomodel README.md build.sh package.sh \
   kilomodel_common.ml server.ml tui.ml kilomodel.ml "$stage/kilomodel/"
chmod +x "$stage/kilomodel/server" "$stage/kilomodel/tui" "$stage/kilomodel/kilomodel"
tar czf "kilomodel-plugin-$VERSION-linux-x64.tgz" -C "$stage" kilomodel
echo "kilomodel-plugin-$VERSION-linux-x64.tgz"
