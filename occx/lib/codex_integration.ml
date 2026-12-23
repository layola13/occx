(* Integration wiring (integrator-owned, see occx/CONTRACT.md).
   Each first-pass track library is referenced here as it is
   integrated, serially, so occx_lib links it and the module path
   is proven reachable.  Behavioural wiring into bin/main follows
   the vertical-slice order in CONTRACT.md section 8. *)

module Cli_parse = Codex_cli_parse
