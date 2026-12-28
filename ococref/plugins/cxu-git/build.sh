#!/usr/bin/env bash
# Build the cxu-git plugin executables (server + tui +
# frontend panel renderer + cxu-git CLI) against the host
# plugin SDK.
set -euo pipefail
cd "$(dirname "$0")"
LIB="${OCOC_LIB:-../../lib}"
stage="$(mktemp -d)"
trap 'rm -rf "$stage"' EXIT
cp "$LIB/json.ml" "$LIB/plugin_sdk.ml" cxu_git_common.ml server.ml tui.ml frontend.ml cxu_git.ml "$stage/"
for part in server tui frontend; do
  (cd "$stage" && ocamlopt -thread -o "$OLDPWD/$part" unix.cmxa threads.cmxa \
    json.ml plugin_sdk.ml cxu_git_common.ml "$part.ml")
  chmod +x "$part"
done
(cd "$stage" && ocamlopt -thread -o "$OLDPWD/cxu-git" unix.cmxa threads.cmxa \
  cxu_git_common.ml cxu_git.ml)
chmod +x cxu-git
echo "built: server tui frontend cxu-git"
