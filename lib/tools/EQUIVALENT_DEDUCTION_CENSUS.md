# T5 tools body equivalent-deduction recensus (2026-12-26)

User decision 2026-12-26: before deciding how to attack the tools
long tail, recount with equivalent deduction.  The old occurrence
series is sealed unchanged (round 30 opening, primary-lens total
64,250; remaining 40,974 after round 74); this document opens a
new caliber series beside it.  Numbers here are tools-track only
and must not be summed with other tracks' calibers.

## Headline

- Old caliber remaining (round 74): **40,974 / 64,250**.
- Equivalent deduction: **about 21,178** of that remaining is
  already embodied (inner occurrences inside bodied verbatim
  spans 15,390; assert-family test assertion steps about 5,608;
  assert_matches steps 12; closure approx-caliber difference
  168).
- **True residual: about 19,800 occurrences**
  (range 19,781-19,979; see uncertainty below), i.e. roughly
  half the old-caliber remaining.  At the recent pace of about
  500 family occurrences bodied per round this is on the order
  of 40 rounds if families stay let-binding sized; whole-lens
  families (if / .await / ? / closure) would absorb inner
  occurrences as their spans are bodied and can shorten that.

## Caliber definition

- Denominator: the round 30 primary-lens census, reproduced
  exactly by a fresh masked census over the same 18 owning
  crates, 636 .rs files, 235,882 lines (upstream 52baeae;
  string/comment/char-literal masked for detection).  Every
  lens reproduced its registered total exactly (let 21,822
  with mut 2,851 / if-let 1,036 / while-let 56 / let-else 643;
  macro 13,403 over 70 paths; if 4,867; match 1,502; for-loop
  1,233; while 117; loop 101; return 2,197; break 135;
  continue 304; [?] 5,795; [.await] 6,995; async block 719;
  unsafe block 48) except closure, registered as approx 5,012
  in round 30 and enumerated 4,844 by the recensus pipe-pair
  heuristic; the 168 difference is carried as uncertainty, not
  silently absorbed.  Enumerated total 64,082.
- Bodied heads: 23,276 occurrences bodied by family in rounds
  30-74 (let 18,001; macro 2,222; return 2,197; break 135;
  continue 304; async block 417), already deducted in the old
  series.  Registry extraction found 23,277 body records (one
  duplicate registration) with merged verbatim span coverage of
  73,235 source lines.
- Deduction tier 1, inner occurrences: an occurrence whose
  source line lies inside a bodied registry span
  (source, line, end_line) is already present verbatim in occx
  as part of that record's text.  38,666 occurrences lie inside
  body spans; minus 23,276 heads leaves **15,390 inner
  occurrences** deducted.  Earlier-era registries (private use
  imports and named surface, 11,601 single-line records)
  contain no primary-lens occurrence and deduct nothing.
  Caveat: span containment is line-granular; an occurrence on a
  span's first or last line but outside the verbatim text
  proper would be over-deducted.  Return/break/continue
  reconcile exactly (in-span equals heads, inner zero), which
  bounds this effect as small.
- Deduction tier 2, assert family: macro remaining contains
  the assert family 5,997 (assert_eq 3,755; assert 2,179;
  assert_ne 46; insta snapshot 7; pretty_assertions 5;
  debug_assert 5), of which 344 already lie inside bodied
  spans (tier 1) and 5,653 lie outside.  Rounds 13-17 bodied
  9,620 assertion steps in 26 test_semantics files (2,756
  scenarios; steps carry kind and verbatim argument text, no
  line numbers).  Per-file per-kind reconciliation against the
  upstream assert census shows at least 5,937 of 5,997 covered
  by steps and about 5,967 counting round 12 assertion tables;
  the true assert residual is about 30-60 (test-support helper
  asserts, a few true production asserts, scattered per-file
  gaps), registered here, not fake-deducted.  Tier 2 therefore
  deducts 5,653 outside-span asserts minus the 30-60 residual,
  plus assert_matches 12 (step-covered exactly; classified
  outside the assert family in round 30).
- Exclusions: secondary expression lenses (method calls, call
  expressions, semicolons, match arms, expect/unwrap/clone/
  to_string) and the unpartitioned expression-statement layer
  remain outside both calibers, as registered in round 30.
  Production semantics rewritten in OCaml do not deduct
  occurrences; only verbatim registry spans and assertion
  steps do.

## True residual distribution (19,751 + assert residual 30-60)

By lens: if 3,462; let 3,160 (plain 1,924; if-let 824; mut
358; while-let 54); [.await] 2,990; macro 2,836 (vec 1,019;
json 794 + serde_json::json 217; format 688; small families
about 118); [?] 2,448; closure 2,440 (plus up to 168 approx
uncertainty); for-loop 1,191; match 808; async block 186;
while 107; loop 78; unsafe block 45.  Return, break and
continue are zero in both calibers.

By file kind: production-file 10,816; test-file 8,935 (plus
the assert residual).  By crate, outside-span occurrences
concentrate in rmcp-client 7,039, core/src/tools 4,974 and
codex-mcp 3,734 of 25,416 outside-span total.

Inner deduction by lens (tier 1): [.await] 4,005; [?] 3,347;
macro 2,680; closure 2,404; if 1,405; match 694; let 661;
async block 116; for-loop 42; loop 23; while 10; unsafe
block 3.

## Registered findings (census only, no production change)

- Assert coverage is about 99%, not 100%: deducting the full
  5,997 would over-deduct by about 30-60.  Largest uncovered
  clusters were apply-patch parser asserts (23) and
  shell-command powershell parser asserts (7), both bodied as
  round 12 assertion tables rather than steps.
- assert_matches (12) sits outside the round 30 assert family
  but is step-covered; future macro family accounting should
  not recount it as uncovered.
- One duplicate body registration exists (23,277 records for
  23,276 bodied heads), consistent with the round 71 note of
  occurrences bodied twice across early let rounds.
- No production deviation was found by this census; it
  registers counts only.  Correctness rescan criteria
  (negative probes, wiring reachability, journey checks) are
  unchanged and still owed after completeness.

## How the residual will be verified

Each future tools round reports both calibers: old-series
remaining (sealed definition, unchanged arithmetic) and
true-residual estimate recomputed by the same span/step
deduction, until the correctness rescan replaces occurrence
accounting with differential verdicts.  The assert residual
30-60 and the closure 168 uncertainty stay visible until
individually resolved, never allocated away.

## Dual-caliber ledger sync, round 86 (2026-12-26)

Deduction rules above are frozen as registered;
this section only syncs the two series forward,
it does not re-census or re-define either
caliber.  The old occurrence series is the trend
caliber (sealed definition, unchanged
arithmetic); the equivalent-deduction true
residual is the decision caliber.  The two are
reported side by side and never mixed, summed or
ratioed against each other, and neither is summed
with other tracks' calibers.

- Old caliber remaining: 40,974 after round 74,
  40,521 (75), 40,065 (76), 39,623 (77), 39,182
  (78), 38,707 (79), 38,266 (80), 37,774 (81),
  37,264 (82), 36,720 (83), 36,212 (84),
  **35,701 / 64,250 after round 85**.
- Round 84 bodied the test-file captured-
  identifier-only [format!] family, 508 heads
  (the last [format!] partition; recount 1,541 =
  492 explicit-argument + 1,049 captured, of
  which 540 production-file bodied round 83, 508
  test-file bodied here, and 1 production-file
  hashless-raw residual at codex-mcp/src/
  agent_plugin_config.rs:490 registered, missed
  by round 83's 1,537 recount, not absorbed).
- Equivalent deduction for round 84: 252 of the
  508 heads already lay inside an earlier bodied
  registry span (span extraction reproduces round
  83's registered 342 exactly) and were already
  deducted; the literal-only invocation texts
  carry no inner primary-lens occurrences, so
  nothing further is deducted.
- **True residual after round 84: about 15,338**
  (range about 15,308-15,680; round 83 about
  15,594 less the 256 newly deducted heads), with
  the assert 30-60, closure 168 and
  unclassified-bucket about-180 uncertainties
  still explicit, never allocated away.

- Round 85 bodied the production-file [vec!]
  family, 511 heads (recount 1,588 reproducing
  round 30 exactly: 511 production-file bodied
  here, 1,077 test-file left for their own round;
  list 495, empty 13, repeat 3).
- Equivalent deduction for round 85: 142 of the
  511 heads already lay inside an earlier bodied
  registry span and were already deducted; the
  bodied texts carry 41 unique inner primary-lens
  occurrences beyond the heads (macro 38, [?] 2,
  [if] 1; nested [vec!] heads are this family's
  own heads, not counted again), of which 12 were
  not already inside an earlier span (macro 11,
  all [json!], and [if] 1; none assert-family)
  and are newly deducted with the other 369
  heads, 381 in all.
- **True residual after round 85: about 14,957**
  (range about 14,927-15,299; round 84 about
  15,338 less the 381 newly deducted), with the
  assert 30-60, closure 168 and
  unclassified-bucket about-180 uncertainties
  still explicit, never allocated away.

- Round 86 bodied the core/src/tools (311) and
  codex-mcp (212) share of the test-file [vec!]
  family, 523 heads (recount 1,588 reproducing
  round 30 and round 85's 511 production-file
  registry exactly as a multiset; 554 test-file
  heads in other crates left for their own
  partition; list 503, empty 17, repeat 3).
- Equivalent deduction for round 86: 288 of the
  523 heads already lay inside an earlier bodied
  registry span (span extraction reproduces round
  85's registered 142 exactly) and were already
  deducted; the bodied texts carry 39 unique inner
  primary-lens occurrences beyond the heads
  (macro 37, [?] 2; nested [vec!] heads are this
  family's own heads, not counted again), of
  which 8 were not already inside an earlier span
  (all [json!], none assert-family) and are newly
  deducted with the other 235 heads, 243 in all.
- **Old caliber remaining after round 86:
  35,178 / 64,250** (trend caliber).
- **True residual after round 86: about 14,714**
  (range about 14,684-15,056; round 85 about
  14,957 less the 243 newly deducted), with the
  assert 30-60, closure 168 and
  unclassified-bucket about-180 uncertainties
  still explicit, never allocated away.  The two
  calibers are reported side by side and never
  mixed, summed or ratioed against each other.
