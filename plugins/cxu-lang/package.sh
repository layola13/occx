#!/usr/bin/env bash
# Build the independent plugin tarball:
# cxu-lang-plugin-<version>-linux-x64.tgz containing
# cxu-lang/{server,tui,cxu-lang,locales/,README.md,sources}.
set -euo pipefail
cd "$(dirname "$0")"
VERSION="${1:?usage: package.sh <version>}"
./build.sh
stage="$(mktemp -d)"
trap 'rm -rf "$stage"' EXIT
mkdir -p "$stage/cxu-lang/locales"
cp server tui cxu-lang README.md build.sh package.sh \
   cxu_lang_common.ml server.ml tui.ml cxu_lang.ml "$stage/cxu-lang/"
cp locales/*.json "$stage/cxu-lang/locales/"
chmod +x "$stage/cxu-lang/server" "$stage/cxu-lang/tui" "$stage/cxu-lang/cxu-lang"
tar czf "cxu-lang-plugin-$VERSION-linux-x64.tgz" -C "$stage" cxu-lang
echo "cxu-lang-plugin-$VERSION-linux-x64.tgz"
