#!/usr/bin/env bash
# Build the kilomodel plugin executables (server + tui +
# kilomodel CLI) against the host plugin SDK.
set -euo pipefail
cd "$(dirname "$0")"
LIB="${OCOC_LIB:-../../lib}"
stage="$(mktemp -d)"
trap 'rm -rf "$stage"' EXIT
cp "$LIB/json.ml" "$LIB/plugin_sdk.ml" kilomodel_common.ml server.ml tui.ml kilomodel.ml "$stage/"
for part in server tui; do
  (cd "$stage" && ocamlopt -thread -o "$OLDPWD/$part" unix.cmxa threads.cmxa \
    json.ml plugin_sdk.ml kilomodel_common.ml "$part.ml")
  chmod +x "$part"
done
(cd "$stage" && ocamlopt -thread -o "$OLDPWD/kilomodel" unix.cmxa threads.cmxa \
  json.ml kilomodel_common.ml kilomodel.ml)
chmod +x kilomodel
echo "built: server tui kilomodel"
