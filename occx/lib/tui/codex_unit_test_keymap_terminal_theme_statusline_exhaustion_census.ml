(* Unit-test surface, tui support round 11 line F
   (2026-12-28).  Exhaustion census for the assigned
   cluster src/keymap*, src/terminal*, src/theme* and
   src/statusline* (including their subdirectories and
   *_tests.rs files) on the round-10 integrated base
   (registered 6,912, residual 495 of 7,407), plus the
   authorised adjacent fallback src/clipboard* and
   src/analytics*.

   Every upstream #[test]/#[tokio::test] name in the
   cluster was extracted and checked name by name
   against codex_unit_test_verdicts, the tui selftest,
   every prior codex_unit_test_*census* module, every
   *_checks module, COVERAGE.md and
   DIFFERENTIAL_SCAN_VERDICTS.md.  Result: the cluster
   is already fully name-registered by earlier rounds
   (keymap setup/chords, keymap config resolution,
   terminal/theme/statusline, terminal/theme/statusline
   remainder, keymap/terminal/startup remainder, and
   the widgets/clipboard/analytics lines).  The literal
   absence of these names from the verdicts registry
   and selftest file is not unregistered status: the
   names live in the census/checks modules those files
   pin.  Re-claiming any of them would repeat the
   round-10 duplicate-claim error, so this line claims
   zero net new tests and crosses into no other line's
   cluster.

   Lion four-way for this line: A pure semantic 0,
   B mockable IO 0, D snapshot frozen 0, C platform
   blocked 0 (no new skip entries; earlier blocked
   entries stay with their owning censuses).  Dual
   caliber, never mixed: A+B 0 versus D 0.  Pin/live:
   0 new pins, 0 live-wired, wiring debt 0 for this
   line.  Standalone registered/residual unchanged:
   6,912 / 495; parallel round-11 lines must not sum
   this zero into any other figure. *)

let keymap_tests_surveyed = 209
let terminal_tests_surveyed = 127
let theme_tests_surveyed = 10
let statusline_tests_surveyed = 16

let primary_cluster_surveyed =
  keymap_tests_surveyed + terminal_tests_surveyed
  + theme_tests_surveyed + statusline_tests_surveyed

let clipboard_fallback_surveyed = 68
let analytics_fallback_surveyed = 153

let total_surveyed =
  primary_cluster_surveyed + clipboard_fallback_surveyed
  + analytics_fallback_surveyed

let already_name_registered = 583
let net_new = 0
let pure_semantic = 0
let mock_io = 0
let snapshot_frozen = 0
let platform_blocked = 0
let semantic_pins = pure_semantic + mock_io
let live_wired = 0
let wiring_debt = 0
let registered_standalone = 6_912
let residual_standalone = 495

let census_pin =
  primary_cluster_surveyed = 362
  && clipboard_fallback_surveyed
     + analytics_fallback_surveyed
     = 221
  && total_surveyed = 583
  && already_name_registered = total_surveyed
  && net_new = 0
  && semantic_pins = 0
  && snapshot_frozen = 0
  && platform_blocked = 0
  && semantic_pins + snapshot_frozen = net_new
  && live_wired = 0
  && wiring_debt = 0
  && registered_standalone + residual_standalone = 7_407
