(* occx version / baseline identity.

   Dual freeze (ALIGNMENT.md 8-2): upstream source baseline
   openai/codex HEAD 52baeae (2026-12-23) + upstream binary
   codex-cli 0.164.0-alpha.9 captured on this machine
   (/opt/hatch-image/bin/codex; surface captures frozen in
   fixtures/golden/oracle/).  The binary predates the source
   baseline, so some help/spec text differs by version skew;
   those diffs are registered in
   conformance/oracle_known_diffs.txt.  --version itself is
   byte-identical to the oracle. *)

let upstream_baseline = "52baeae"
let occx_version = "0.164.0-alpha.9"

(* User-visible binary name is [codex] (upstream bin_name is fixed
   to "codex"); internal project name is occx. *)
let bin_name = "codex"

let version_line = "codex-cli " ^ occx_version
