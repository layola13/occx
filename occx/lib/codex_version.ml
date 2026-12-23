(* occx P0 skeleton: version / baseline identity.

   Baseline is the upstream source commit inventoried in
   docs/analysis/ (openai/codex shallow clone, HEAD 52baeae,
   2026-12-23).  The upstream workspace version in-tree is a
   placeholder (0.0.0 / 0.0.0-dev), so no release version is
   claimed here; a real --version alignment needs an upstream
   binary to diff against (see P0.md, open items). *)

let upstream_baseline = "52baeae"
let occx_version = "0.0.0-p0"

(* User-visible binary name is [codex] (upstream bin_name is fixed
   to "codex"); internal project name is occx. *)
let bin_name = "codex"

let version_line =
  Printf.sprintf "codex-cli %s (occx, upstream baseline %s)" occx_version
    upstream_baseline
