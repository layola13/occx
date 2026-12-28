#!/usr/bin/env bash
# Build the cxu-theme plugin executables (server + tui +
# cxu-theme CLI) against the host plugin SDK.
set -euo pipefail
cd "$(dirname "$0")"
LIB="${OCOC_LIB:-../../lib}"
stage="$(mktemp -d)"
trap 'rm -rf "$stage"' EXIT
cp "$LIB/json.ml" "$LIB/plugin_sdk.ml" cxu_theme_common.ml server.ml tui.ml cxu-theme.ml "$stage/"
for part in server tui; do
  (cd "$stage" && ocamlopt -thread -o "$OLDPWD/$part" unix.cmxa threads.cmxa \
    json.ml plugin_sdk.ml cxu_theme_common.ml "$part.ml")
  chmod +x "$part"
done
(cd "$stage" && ocamlopt -thread -o "$OLDPWD/cxu-theme" unix.cmxa threads.cmxa \
  json.ml cxu_theme_common.ml cxu-theme.ml)
chmod +x cxu-theme
echo "built: server tui cxu-theme"
