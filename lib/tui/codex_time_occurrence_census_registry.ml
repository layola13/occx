(* Time occurrence census registry (opened round
   eighty-three, new caliber with its own sequence;
   not residual of the closed inline-test, attribute,
   key-code, AppEvent, render-style, widget-layout or
   buffer-text occurrence sequences, and not spliced
   onto their curves).  Definition: every textual
   occurrence matching regex
   (?<![A-Za-z0-9_])(Duration|Instant|SystemTime)::
   ([A-Za-z_]+) in .rs files under upstream
   codex-rs/tui (src + tests) at 52baeae, ordered by
   path components, then line, then column.
   Denominator 2,160 occurrences in 426 files across
   13 kind::head pairs.  Exclusions: all heads of the
   closed sequences, method-chain time arithmetic
   without a named head, chrono / time-crate types,
   and values built without a named head; comment/
   string matches, qualified paths, chrono Duration
   heads and same-named local types count (textual
   caliber).  Head names are the regex capture, so
   from_secs_f64 records as from_secs_f.
   Round eighty-three embodied occurrences 1..700 in
   codex_time_occurrence_activation_key_guard_to_
   sparkle_surface (src/activation_key_guard.rs:12 ..
   src/bottom_pane/chat_composer/sparkle_tests.rs:
   593); round eighty-four embodied 701..1,400 in
   codex_time_occurrence_sparkle_to_ide_context_
   surface (src/bottom_pane/chat_composer/
   sparkle_tests.rs:639 .. src/ide_context/ipc.rs:
   1137); round eighty-five embodied 1,401..2,100
   in codex_time_occurrence_ide_context_to_startup_
   color_surface (src/ide_context/ipc.rs:1137 ..
   tests/suite/startup_color_replay_tests.rs:171);
   round eighty-six embodied 2,101..2,160 in
   codex_time_occurrence_startup_color_to_worktree_
   surface (tests/suite/
   startup_color_replay_tests.rs:191 ..
   tests/suite/worktree_stack.rs:271).
   Embodied 2,160, residual 0 of 2,160; sequence
   closed.
   No cross-track sums; this ledger counts time
   branch occurrences only and says nothing about
   correctness, which the differential re-scan
   verifies.  ococ overlap registered only; no
   replacement. *)

module S =
  Codex_time_occurrence_activation_key_guard_to_sparkle_surface

module T =
  Codex_time_occurrence_sparkle_to_ide_context_surface

module U =
  Codex_time_occurrence_ide_context_to_startup_color_surface

module V =
  Codex_time_occurrence_startup_color_to_worktree_surface

(* (kind::head, upstream total, embodied, residual),
   ordered by total descending, then name. *)
let head_ledger =
  [
    ("Instant::now", 836, 836, 0);
    ("Duration::from_secs", 715, 715, 0);
    ("Duration::from_millis", 447, 447, 0);
    ("Duration::ZERO", 103, 103, 0);
    ("Duration::days", 13, 13, 0);
    ("Duration::hours", 12, 12, 0);
    ("SystemTime::now", 11, 11, 0);
    ("Duration::seconds", 6, 6, 0);
    ("Duration::from_nanos", 5, 5, 0);
    ("Duration::minutes", 5, 5, 0);
    ("Duration::from_secs_f", 4, 4, 0);
    ("Instant::from_std", 2, 2, 0);
    ("Duration::weeks", 1, 1, 0);
  ]

let census_pins_hold =
  List.length head_ledger = 13
  && List.fold_left (fun acc (_, t, _, _) -> acc + t) 0
       head_ledger
     = 2160
  && List.fold_left (fun acc (_, _, e, _) -> acc + e) 0
       head_ledger
     = 2160
  && List.fold_left (fun acc (_, _, _, r) -> acc + r) 0
       head_ledger
      = 0
  && List.for_all
       (fun (_, t, e, r) -> e + r = t)
       head_ledger
  && List.length S.embodied_entries = 700
  && List.length T.embodied_entries = 700
  && List.length U.embodied_entries = 700
  && List.length V.embodied_entries = 60
  && S.time_activation_key_guard_sparkle_pin
  && T.time_sparkle_ide_context_pin
  && U.time_ide_context_startup_color_pin
  && V.time_startup_color_worktree_pin
