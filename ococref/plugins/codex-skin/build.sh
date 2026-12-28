#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
LIB="${OCOC_LIB:-../../lib}"
stage="$(mktemp -d)"; trap 'rm -rf "$stage"' EXIT
cp "$LIB/json.ml" "$LIB/plugin_sdk.ml" codex_skin_common.ml server.ml tui.ml frontend.ml "$stage/"
SHARED="ocmini_cmd.ml ocmini_tools.ml ocmini_error.ml muse_common.ml waterfall_actions.ml"
for f in $SHARED; do
  if [ -f "$f" ]; then cp "$f" "$stage/"
  elif [ -f "../ocmini/$f" ]; then cp "../ocmini/$f" "$stage/"
  elif [ -f "../muse-mode/$f" ]; then cp "../muse-mode/$f" "$stage/"
  else echo "missing shared plugin source: $f" >&2; exit 1; fi
done
for part in server tui frontend; do
  (cd "$stage" && ocamlopt -thread -o "$OLDPWD/$part" unix.cmxa threads.cmxa json.ml plugin_sdk.ml codex_skin_common.ml $SHARED "$part.ml")
  chmod +x "$part"
done
echo "built: server tui frontend"
