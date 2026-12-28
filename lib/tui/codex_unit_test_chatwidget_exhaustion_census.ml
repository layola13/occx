(* Unit-test surface, tui support round 11 line C census
   audit (2026-12-28).  Assigned cluster: upstream
   codex-rs/tui/src/chatwidget/ and its tests, plus the
   src/status* / src/usage* supplement if chatwidget ran
   short of the ~70 net-new target, on the round-10
   integrated base (registered 6,912, residual 495 of
   7,407).

   Census method: every upstream #[test]/#[tokio::test]
   function name extracted from the assigned tree and
   compared name by name against (a) every name quoted
   in codex_unit_test_*_census.ml, the unit-test name
   registry, and (b) every snake_case name quoted
   anywhere under occx/lib/tui (verdicts, checks,
   selftest, coverage and occurrence registries).
   Both comparisons agree.

   Result: the assigned cluster is exhausted.
   - src/chatwidget/**: 1,473 upstream tests, 0 names
     unregistered under either comparison; no
     test_case/rstest/proptest/async_std test macros
     exist in the tree to hide further cases, and no
     duplicate test names occur inside it.
   - src/status supplement (incl. src/status tree):
     73 upstream tests, 0 unregistered.
   - src/usage prefix: no such top-level files upstream;
     every src file with status or usage in its name
     (465 tests, incl. token_usage.rs and the
     chatwidget usage modules) is likewise fully
     registered, 0 unregistered.

   Net new claimed by this line: 0.  Claiming ~70 here
   would repeat the round-10 duplicate-name error
   (42 names claimed twice), so none are claimed.
   Lion four-way for this line: A pure semantic 0,
   B mock IO 0, D snapshot frozen 0, C platform
   blocked 0 (skip count visible: 0).  Dual caliber,
   never mixed: A+B semantic pins 0 versus D snapshot
   entries 0.  Pin/live dual count: 0 new pins,
   live-wired 0, new wiring debt 0.
   Registered stays 6,912, residual stays 495
   standalone; parallel round-11 lines must not sum
   standalone figures.

   Context for the integrator (not claimed here, other
   lines' territory): name-level comparison over the
   whole tui crate finds only 126 unregistered quoted
   names (src/ui_tree_tests.rs 89, pets sixel/image
   protocol/frames 9, session_logs 4, suite daemon
   compatibility 4, provider defaults 3, and 17
   singletons/pairs), far below the arithmetic
   residual 495.  The gap is registry arithmetic from
   early cluster-count rounds without per-name census
   entries plus duplicate-name claims, not unclaimed
   chatwidget tests. *)

let chatwidget_upstream_tests = 1_473
let chatwidget_unregistered_names = 0
let status_supplement_upstream_tests = 73
let status_supplement_unregistered_names = 0
let status_or_usage_named_upstream_tests = 465
let status_or_usage_named_unregistered_names = 0

let net_new_claimed = 0
let pure_semantic = 0
let mock_io = 0
let snapshot_frozen = 0
let skipped_platform_blocked = 0
let semantic_pins = pure_semantic + mock_io
let live_wired = 0
let wiring_debt = 0

let whole_tui_unregistered_quoted_names = 126
let whole_tui_ui_tree_unregistered_names = 89

let census_pin =
  chatwidget_upstream_tests = 1_473
  && chatwidget_unregistered_names = 0
  && status_supplement_upstream_tests = 73
  && status_supplement_unregistered_names = 0
  && status_or_usage_named_upstream_tests = 465
  && status_or_usage_named_unregistered_names = 0
  && net_new_claimed = 0
  && semantic_pins = 0
  && snapshot_frozen = 0
  && skipped_platform_blocked = 0
  && semantic_pins + snapshot_frozen = net_new_claimed
  && live_wired = 0
  && wiring_debt = 0
  && whole_tui_unregistered_quoted_names = 126
  && whole_tui_ui_tree_unregistered_names = 89
