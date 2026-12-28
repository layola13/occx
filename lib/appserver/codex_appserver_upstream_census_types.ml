(* Completeness census (user redirect 2026-12-24: completeness
   before correctness; no verdicts/fixes in this round).
   Semantic 1:1 registration of the upstream appserver-line
   surface not yet registered: every remaining upstream test
   (file + name + name-derived assertion class; no test code
   copied), every source file in the six line crates, and the
   non-test modules absent from codex_inventory.ml with their
   public-item surface.  Upstream baseline ~/workspace/codex
   (52baeae).  Regeneration: re-walk the six crates, diff
   (file,name) pairs against UNIT-TEST-SCAN.md. *)

type assertion_class =
  | Rejection_or_error
  | Notification_or_stream
  | Persistence_or_restore
  | Serialization_or_wire
  | Ordering_or_pagination
  | Gate_or_policy
  | Fallback_or_compat
  | Preservation_or_noop
  | Behavior

type test_entry = { file : string; name : string; assertion : assertion_class }

type file_entry = {
  path : string;
  lines : int;
  tests : int;
  status : string; (* inventory | test_file | module_census *)
}

type module_entry = { path : string; lines : int; public_items : string list }

let upstream_test_total = 3840
let previously_registered = 421
let remaining_registered_here = 3419
let upstream_file_total = 717
let module_census_total = 48
