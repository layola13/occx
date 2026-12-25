(* Attribute-occurrence census registry: summary.
   Upstream codex-rs/tui at 52baeae (1,529 .rs files).
   Next layer after the declaration residual cleared to
   zero (25,710 declarations: 12,060 name-present before
   the completeness pass + 13,650 body-implemented + 0
   residual, re-verified this round): attribute
   occurrences, which the declaration scan never counted.
   Counting definition: an attribute occurrence is a
   #[...] or #![...] at line start after whitespace, plus
   the four inline variant-field attributes (two #[from],
   two #[cfg_attr(..)] in ui_tree.rs); one comment mention
   of #[path] in custom_terminal.rs is excluded.  A
   multi-line attribute counts once, at its head line,
   with whitespace collapsed.  Raw occurrences: the
   7,407 test/tokio::test harness attributes and the
   cfg(test)/path test-module gates attached to already
   embodied test scenarios are included with no equivalent
   deduction, so the residual is an occurrence remainder,
   not a claim that those tests are unimplemented.
   Production-semantic eligible occurrences (non-test
   file, non-harness head, not a pure test gate) number
   2,675; the first 350 in path order are embodied in
   codex_attribute_activation_to_app_event_surface, the
   remaining 11,527 occurrences are registered verbatim
   in the codex_attribute_residual_* modules below.
   ococ overlap: registry only, no replacement. *)

let upstream_attribute_occurrences = 11877
let attribute_inner_occurrences = 139
let production_semantic_eligible = 2675
let attribute_occurrences_embodied = 350
let attribute_occurrences_registered_residual = 11527
let attribute_occurrences_unregistered = 0

let occurrences_by_head =
  [ ("test", 4225); ("tokio::test", 3182); ("cfg", 1786); ("derive", 1430); ("path", 583); ("serde", 169); ("cfg_attr", 131); ("allow", 77); ("default", 62); ("error", 51); ("inline", 42); ("strum", 26); ("serial", 26); ("expect", 20); ("clap", 18); ("ignore", 10); ("debug", 6); ("arg", 6); ("should_panic", 6); ("must_use", 5); ("repr", 3); ("rustfmt::skip", 2); ("from", 2); ("recursion_limit", 2); ("deny", 2); ("link", 2); ("serial_test::serial", 1); ("track_caller", 1); ("command", 1) ]

let embodied_by_head =
  [ ("derive", 227); ("cfg", 69); ("path", 14); ("default", 10); ("allow", 9); ("error", 5); ("debug", 3); ("expect", 3); ("cfg_attr", 3); ("serde", 3); ("must_use", 2); ("rustfmt::skip", 2) ]

let residual_by_head =
  [ ("test", 4225); ("tokio::test", 3182); ("cfg", 1717); ("derive", 1203); ("path", 569); ("serde", 166); ("cfg_attr", 128); ("allow", 68); ("default", 52); ("error", 46); ("inline", 42); ("strum", 26); ("serial", 26); ("clap", 18); ("expect", 17); ("ignore", 10); ("arg", 6); ("should_panic", 6); ("debug", 3); ("repr", 3); ("must_use", 3); ("from", 2); ("recursion_limit", 2); ("deny", 2); ("link", 2); ("serial_test::serial", 1); ("track_caller", 1); ("command", 1) ]

let residual_modules =
  [ ("codex_attribute_residual_activation_key_guard_to_transcript_composer", 1600); ("codex_attribute_residual_transcript_composer_to_feedback_view", 1600); ("codex_attribute_residual_feedback_view_to_copy_export_picker_tests", 1600); ("codex_attribute_residual_copy_export_picker_tests_to_daybreak", 1600); ("codex_attribute_residual_daybreak_to_markdown_render", 1600); ("codex_attribute_residual_markdown_render_to_table_detect", 1600); ("codex_attribute_residual_table_detect_to_ui_tree_tests", 1600); ("codex_attribute_residual_ui_tree_tests_to_test_backend", 327) ]

let registered_residual_total =
  List.fold_left (fun acc (_, n) -> acc + n) 0 residual_modules

let live_residual_total =
  Codex_attribute_residual_activation_key_guard_to_transcript_composer.entry_count + Codex_attribute_residual_transcript_composer_to_feedback_view.entry_count + Codex_attribute_residual_feedback_view_to_copy_export_picker_tests.entry_count + Codex_attribute_residual_copy_export_picker_tests_to_daybreak.entry_count + Codex_attribute_residual_daybreak_to_markdown_render.entry_count + Codex_attribute_residual_markdown_render_to_table_detect.entry_count + Codex_attribute_residual_table_detect_to_ui_tree_tests.entry_count + Codex_attribute_residual_ui_tree_tests_to_test_backend.entry_count

let census_pins_hold =
  attribute_occurrences_embodied
  + attribute_occurrences_registered_residual
  = upstream_attribute_occurrences
  && registered_residual_total
     = attribute_occurrences_registered_residual
  && live_residual_total
     = attribute_occurrences_registered_residual
  && List.fold_left (fun acc (_, n) -> acc + n) 0
       occurrences_by_head
     = upstream_attribute_occurrences
  && List.fold_left (fun acc (_, n) -> acc + n) 0
       embodied_by_head
     = attribute_occurrences_embodied
  && List.fold_left (fun acc (_, n) -> acc + n) 0
       residual_by_head
     = attribute_occurrences_registered_residual
  && List.length
       Codex_attribute_activation_to_app_event_surface
       .embodied_entries
     = attribute_occurrences_embodied
  && attribute_occurrences_unregistered = 0
