(* Unit-test surface, tui support round 11 line A census
   (2026-12-28).  Assigned cluster: upstream
   codex-rs/tui/src/app/** and its tests, supplemented in
   order by src/agents* and src/onboarding* only if the app
   domain ran short.  Census first, exact-name, against the
   established registration corpus (every prior
   codex_unit_test_* census/checks module, the verdicts
   registry, codex_tui_selftest and COVERAGE.md; a name
   counts registered when its exact underscore form or its
   spaced check-name form appears there): app/** 1,409
   tests, 0 unregistered; src/app*.rs 64, 0 unregistered;
   src/agents* does not exist upstream, the agent files
   src/multi_agents.rs + src/multi_agents_history.rs carry
   7 tests, 0 unregistered; src/onboarding/** 49 tests, 0
   unregistered.  No duplicate names inside the cluster
   either (1,409 unique of 1,409 in the app tree), so there is no
   same-name second instance to claim.  Round 10 line A
   already exhausted the app domain; this census confirms
   the supplement domains are exhausted too.  Net new
   claimed: 0.  Re-claiming registered names to reach a
   quota would repeat the round-10 duplicate-claim error
   (42 names), so nothing is claimed.  Lion four-way:
   A 0, B 0, D 0, C 0 (no platform-blocked arm found,
   skip count visible: 0, nothing fake-cleared).  Dual
   caliber, never mixed: A+B semantic pins 0 versus D
   snapshot entries 0.  Pin/live double count: 0 pins,
   live-wired 0, wiring debt 0 added.  Accounting note
   for integration: name-level unregistered across all of
   src is 122 (ui_tree_tests 88, table_detect 12, pets 13,
   session_logs 4, wrapping_reuse 2, reactive 2,
   render/highlight 1) plus 19 in tests/, which does not
   reconcile with the accounting residual 495; that gap is
   registered here, not papered over by re-claims. *)

type domain = {
  upstream_scope : string;
  upstream_tests : int;
  unregistered : int;
}

let domains =
  [ { upstream_scope = "src/app/**"; upstream_tests = 1_409;
      unregistered = 0 };
    { upstream_scope = "src/app*.rs"; upstream_tests = 64;
      unregistered = 0 };
    { upstream_scope =
        "src/multi_agents.rs + src/multi_agents_history.rs";
      upstream_tests = 7; unregistered = 0 };
    { upstream_scope = "src/onboarding/**";
      upstream_tests = 49; unregistered = 0 } ]

let net_new_claimed = 0
let semantic_pins = 0 (* A+B *)
let snapshot_frozen = 0 (* D *)
let platform_blocked = 0 (* C, skip-counted *)
let live_wired = 0
let wiring_debt_added = 0

let census_pin =
  List.length domains = 4
  && List.fold_left (fun acc d -> acc + d.unregistered) 0 domains
     = 0
  && net_new_claimed = 0
  && semantic_pins + snapshot_frozen = net_new_claimed
  && platform_blocked = 0
  && live_wired = 0
  && wiring_debt_added = 0
