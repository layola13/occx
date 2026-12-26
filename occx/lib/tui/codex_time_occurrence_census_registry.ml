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
   593).
   Embodied 700, residual 1,460 of 2,160; next
   occurrence src/bottom_pane/chat_composer/
   sparkle_tests.rs:639 Instant::now.
   No cross-track sums; this ledger counts time
   branch occurrences only and says nothing about
   correctness, which the differential re-scan
   verifies.  ococ overlap registered only; no
   replacement. *)

module S =
  Codex_time_occurrence_activation_key_guard_to_sparkle_surface

(* (kind::head, upstream total, embodied, residual),
   ordered by total descending, then name. *)
let head_ledger =
  [
    ("Instant::now", 836, 234, 602);
    ("Duration::from_secs", 715, 373, 342);
    ("Duration::from_millis", 447, 56, 391);
    ("Duration::ZERO", 103, 20, 83);
    ("Duration::days", 13, 9, 4);
    ("Duration::hours", 12, 1, 11);
    ("SystemTime::now", 11, 1, 10);
    ("Duration::seconds", 6, 2, 4);
    ("Duration::from_nanos", 5, 0, 5);
    ("Duration::minutes", 5, 0, 5);
    ("Duration::from_secs_f", 4, 2, 2);
    ("Instant::from_std", 2, 1, 1);
    ("Duration::weeks", 1, 1, 0);
  ]

let census_pins_hold =
  List.length head_ledger = 13
  && List.fold_left (fun acc (_, t, _, _) -> acc + t) 0
       head_ledger
     = 2160
  && List.fold_left (fun acc (_, _, e, _) -> acc + e) 0
       head_ledger
     = 700
  && List.fold_left (fun acc (_, _, _, r) -> acc + r) 0
       head_ledger
      = 1460
  && List.for_all
       (fun (_, t, e, r) -> e + r = t)
       head_ledger
  && List.length S.embodied_entries = 700
  && S.time_activation_key_guard_sparkle_pin
