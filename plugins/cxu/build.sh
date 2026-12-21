#!/usr/bin/env bash
# Build the cxu plugin executables (server + tui + cxu CLI)
# against the host plugin SDK.
set -euo pipefail
cd "$(dirname "$0")"
LIB="${OCOC_LIB:-../../lib}"
stage="$(mktemp -d)"
trap 'rm -rf "$stage"' EXIT
cp "$LIB/json.ml" "$LIB/plugin_sdk.ml" cxu_console.ml cxu_common.ml server.ml tui.ml cxu.ml "$stage/"
for part in server tui; do
  (cd "$stage" && ocamlopt -thread -o "$OLDPWD/$part" unix.cmxa threads.cmxa str.cmxa \
    json.ml plugin_sdk.ml cxu_console.ml cxu_common.ml "$part.ml")
  chmod +x "$part"
done
(cd "$stage" && ocamlopt -thread -o "$OLDPWD/cxu" unix.cmxa threads.cmxa str.cmxa \
  json.ml cxu_console.ml cxu_common.ml cxu.ml)
chmod +x cxu
echo "built: server tui cxu"
