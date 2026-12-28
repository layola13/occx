#!/usr/bin/env bash
# Build the cxu-permission plugin executables (server + tui
# + cxu-permission CLI) against the host plugin SDK.
set -euo pipefail
cd "$(dirname "$0")"
LIB="${OCOC_LIB:-../../lib}"
stage="$(mktemp -d)"
trap 'rm -rf "$stage"' EXIT
cp "$LIB/json.ml" "$LIB/plugin_sdk.ml" cxu_permission_common.ml server.ml tui.ml cxu_permission_cli.ml "$stage/"
for part in server tui; do
  (cd "$stage" && ocamlopt -thread -o "$OLDPWD/$part" unix.cmxa threads.cmxa \
    json.ml plugin_sdk.ml cxu_permission_common.ml "$part.ml")
  chmod +x "$part"
done
(cd "$stage" && ocamlopt -thread -o "$OLDPWD/cxu-permission" unix.cmxa threads.cmxa \
  json.ml cxu_permission_common.ml cxu_permission_cli.ml)
chmod +x cxu-permission
echo "built: server tui cxu-permission"
