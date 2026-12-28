#!/usr/bin/env bash
# Build the cxu-lang plugin executables (server + tui +
# cxu-lang CLI) against the host plugin SDK.
set -euo pipefail
cd "$(dirname "$0")"
LIB="${OCOC_LIB:-../../lib}"
stage="$(mktemp -d)"
trap 'rm -rf "$stage"' EXIT
cp "$LIB/json.ml" "$LIB/plugin_sdk.ml" cxu_lang_common.ml server.ml tui.ml cxu_lang.ml "$stage/"
for part in server tui; do
  (cd "$stage" && ocamlopt -thread -o "$OLDPWD/$part" unix.cmxa threads.cmxa \
    json.ml plugin_sdk.ml cxu_lang_common.ml "$part.ml")
  chmod +x "$part"
done
(cd "$stage" && ocamlopt -thread -o "$OLDPWD/cxu-lang" unix.cmxa threads.cmxa \
  json.ml cxu_lang_common.ml cxu_lang.ml)
chmod +x cxu-lang
echo "built: server tui cxu-lang"
