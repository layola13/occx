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
   2,656 by recount under the selection definition in
   round forty-two (the round thirty-nine census figure
   2,675 overcounted by 19; the correction is registered
   separately from embodiment, occurrence totals are
   unchanged); the first 350 in path order are embodied
   in codex_attribute_activation_to_app_event_surface,
   the next 700 (round forty, app_event.rs .. cli.rs) in
   codex_attribute_app_event_to_cli_surface, the next
   350 (round forty-one, cli.rs .. history_cell) in
   codex_attribute_cli_to_history_cell_surface and the
   next 700 (round forty-two, history_cell/plans.rs ..
   system_sleep.rs) in
   codex_attribute_history_cell_to_system_sleep_surface,
   and the next 700 (round forty-three: the remaining
   556 production-semantic, system_sleep.rs ..
   wrapping.rs, exhausting that layer, plus the first
   144 test-harness / test-gate occurrences,
   activation_key_guard.rs .. analytics/plot_tests.rs)
   in codex_attribute_system_sleep_to_wrapping_surface,
   and the next 700 (round forty-four, the test-harness /
   test-gate layer continued, analytics/plot_tests.rs ..
   app/right_click_paste_tests.rs) in
   codex_attribute_analytics_plot_to_right_click_paste_surface,
   and the next 350 (round forty-five, the test-harness /
   test-gate layer continued, app/right_click_paste_tests.rs
   .. app/tests/key_chords.rs) in
   codex_attribute_right_click_paste_to_key_chords_surface,
   and the next 700 (round forty-six, the test-harness /
   test-gate layer continued, app/tests/key_chords.rs ..
   app/thread_events.rs, exhausting the first residual
   module and the residual expect and serial_test::serial
   heads) in
   codex_attribute_key_chords_to_thread_events_surface,
   and the next 700 (round forty-seven, the test-harness /
   test-gate layer continued, app/thread_events.rs ..
   bottom_pane/chat_composer/warning_notice.rs) in
   codex_attribute_thread_events_to_warning_notice_surface,
   and the next 700 (round forty-eight, the test-harness /
   test-gate layer continued,
   bottom_pane/chat_composer/warning_notice.rs ..
   bottom_pane/request_user_input/tests/long_question_tests.rs,
   exhausting the second residual module) in
   codex_attribute_warning_notice_to_long_question_surface,
   and the next 700 (round forty-nine, the test-harness /
   test-gate layer continued,
   bottom_pane/request_user_input/tests/long_question_tests.rs
   .. chatwidget/tests/app_server.rs) in
   codex_attribute_long_question_to_app_server_surface,
   and the next 700 (round fifty, the test-harness /
   test-gate layer continued,
   chatwidget/tests/app_server.rs ..
   chatwidget/tests/questions_tests.rs, exhausting the
   third residual module) in
   codex_attribute_app_server_to_questions_surface,
   and the next 700 (round fifty-one, the test-harness /
   test-gate layer continued,
   chatwidget/tests/questions_tests.rs ..
   clipboard_copy/worker.rs) in
   codex_attribute_questions_to_clipboard_worker_surface,
   and the next 700 (round fifty-two, the test-harness /
   test-gate layer continued, clipboard_copy/worker.rs ..
   ide_context/ipc.rs, exhausting the fourth residual
   module) in
   codex_attribute_clipboard_worker_to_ide_context_surface,
   and the next 700 (round fifty-three, the test-harness /
   test-gate layer continued, ide_context/ipc.rs ..
   markdown_render_tests.rs, exhausting the fifth
   residual module) in
   codex_attribute_ide_context_to_markdown_render_surface,
   and the next 700 (round fifty-four, the test-harness /
   test-gate layer continued, markdown_render_tests.rs ..
   startup_draft_tests.rs) in
   codex_attribute_markdown_render_to_startup_draft_surface,
   and the next 700 (round fifty-five, the test-harness /
   test-gate layer continued, startup_draft_tests.rs ..
   transcript_view/copy_mode_tests.rs, exhausting the
   sixth residual module and the residual serial head) in
   codex_attribute_startup_draft_to_copy_mode_surface,
   and the next 700 (round fifty-six, the test-harness /
   test-gate layer continued,
   transcript_view/copy_mode_tests.rs ..
   ui_tree_tests.rs, exhausting the residual cfg_attr,
   serde and should_panic heads) in
   codex_attribute_copy_mode_to_ui_tree_surface, and
   the final 327 (round fifty-seven, the test-harness /
   test-gate layer concluded, ui_tree_tests.rs ..
   tests/test_backend.rs, exhausting both remaining
   residual modules and the residual test, tokio::test,
   cfg, path, ignore, allow and derive heads) in
   codex_attribute_ui_tree_to_test_backend_surface;
   no occurrences remain registered in the
   codex_attribute_residual_* modules below, so the
   attribute-occurrence residual is zero.
   Remaining production-semantic eligible: 0.
   ococ overlap: registry only, no replacement. *)

let upstream_attribute_occurrences = 11877
let attribute_inner_occurrences = 139
let production_semantic_eligible = 2656
let attribute_occurrences_embodied = 11877
let attribute_occurrences_registered_residual = 0
let attribute_occurrences_unregistered = 0

let occurrences_by_head =
  [ ("test", 4225); ("tokio::test", 3182); ("cfg", 1786); ("derive", 1430); ("path", 583); ("serde", 169); ("cfg_attr", 131); ("allow", 77); ("default", 62); ("error", 51); ("inline", 42); ("strum", 26); ("serial", 26); ("expect", 20); ("clap", 18); ("ignore", 10); ("debug", 6); ("arg", 6); ("should_panic", 6); ("must_use", 5); ("repr", 3); ("rustfmt::skip", 2); ("from", 2); ("recursion_limit", 2); ("deny", 2); ("link", 2); ("serial_test::serial", 1); ("track_caller", 1); ("command", 1) ]

let embodied_by_head =
  [ ("derive", 1430); ("cfg", 1786); ("serde", 169); ("test", 4225); ("allow", 77); ("default", 62); ("path", 583); ("error", 51); ("inline", 42); ("tokio::test", 3182); ("strum", 26); ("cfg_attr", 131); ("expect", 20); ("clap", 18); ("serial", 26); ("arg", 6); ("debug", 6); ("must_use", 5); ("repr", 3); ("rustfmt::skip", 2); ("from", 2); ("recursion_limit", 2); ("deny", 2); ("link", 2); ("serial_test::serial", 1); ("command", 1); ("track_caller", 1); ("ignore", 10); ("should_panic", 6) ]

let residual_by_head = []

let residual_modules =
  [ ("codex_attribute_residual_activation_key_guard_to_transcript_composer", 0); ("codex_attribute_residual_transcript_composer_to_feedback_view", 0); ("codex_attribute_residual_feedback_view_to_copy_export_picker_tests", 0); ("codex_attribute_residual_copy_export_picker_tests_to_daybreak", 0); ("codex_attribute_residual_daybreak_to_markdown_render", 0); ("codex_attribute_residual_markdown_render_to_table_detect", 0); ("codex_attribute_residual_table_detect_to_ui_tree_tests", 0); ("codex_attribute_residual_ui_tree_tests_to_test_backend", 0) ]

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
     + List.length
         Codex_attribute_app_event_to_cli_surface
         .embodied_entries
     + List.length
         Codex_attribute_cli_to_history_cell_surface
         .embodied_entries
     + List.length
         Codex_attribute_history_cell_to_system_sleep_surface
         .embodied_entries
     + List.length
         Codex_attribute_system_sleep_to_wrapping_surface
         .embodied_entries
     + List.length
         Codex_attribute_analytics_plot_to_right_click_paste_surface
         .embodied_entries
     + List.length
         Codex_attribute_right_click_paste_to_key_chords_surface
         .embodied_entries
     + List.length
         Codex_attribute_key_chords_to_thread_events_surface
         .embodied_entries
     + List.length
         Codex_attribute_thread_events_to_warning_notice_surface
         .embodied_entries
     + List.length
         Codex_attribute_warning_notice_to_long_question_surface
         .embodied_entries
     + List.length
         Codex_attribute_long_question_to_app_server_surface
         .embodied_entries
     + List.length
         Codex_attribute_app_server_to_questions_surface
         .embodied_entries
     + List.length
         Codex_attribute_questions_to_clipboard_worker_surface
         .embodied_entries
     + List.length
         Codex_attribute_clipboard_worker_to_ide_context_surface
         .embodied_entries
     + List.length
         Codex_attribute_ide_context_to_markdown_render_surface
         .embodied_entries
     + List.length
         Codex_attribute_markdown_render_to_startup_draft_surface
         .embodied_entries
     + List.length
         Codex_attribute_startup_draft_to_copy_mode_surface
         .embodied_entries
     + List.length
         Codex_attribute_copy_mode_to_ui_tree_surface
         .embodied_entries
     + List.length
         Codex_attribute_ui_tree_to_test_backend_surface
         .embodied_entries
     = attribute_occurrences_embodied
  && attribute_occurrences_unregistered = 0
