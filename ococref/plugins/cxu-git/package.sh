#!/usr/bin/env bash
# Build the independent plugin tarball:
# cxu-git-plugin-<version>-linux-x64.tgz containing
# cxu-git/{server,tui,frontend,cxu-git,README.md,sources}.
set -euo pipefail
cd "$(dirname "$0")"
VERSION="${1:?usage: package.sh <version>}"
./build.sh
stage="$(mktemp -d)"
trap 'rm -rf "$stage"' EXIT
mkdir -p "$stage/cxu-git"
cp server tui frontend cxu-git README.md build.sh package.sh \
   cxu_git_common.ml server.ml tui.ml frontend.ml cxu_git.ml "$stage/cxu-git/"
chmod +x "$stage/cxu-git/server" "$stage/cxu-git/tui" "$stage/cxu-git/frontend" "$stage/cxu-git/cxu-git"
tar czf "cxu-git-plugin-$VERSION-linux-x64.tgz" -C "$stage" cxu-git
echo "cxu-git-plugin-$VERSION-linux-x64.tgz"
