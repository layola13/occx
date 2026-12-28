# TUI wiring debt — history / transcript / bottom_pane scope

Close round C audit (2026-12-28), worktree base 01728b3c
(close round C history/transcript 6 representative clusters)
on d4c11a43; main af1cad52 additionally has bottom_pane
6 representative clusters (close D, `codex_bottom_pane_live_dispatch`,
not in this worktree) and composer history-search (close B).
Audit method: every `*history*` / `*transcript*` /
`*bottom_pane*` production module in `occx/lib/tui/`
checked for a live caller outside `*_checks`, `*_census`,
selftest and occurrence/transcription/attribute census
surfaces; remaining pin-only modules classified per lion
three buckets. Counts are per cluster in this scope only;
no cross-scope total, no mixed caliber.

Already live before this audit (not debt): `codex_history_cell`,
`codex_history_render`, `codex_history_cell_variants`
(host modules); representative transitions of
`codex_history_cell_main_render_state` (87 pins),
`codex_history_markdown_transcript_render_state` (85),
`codex_history_transcript_adjacent_state` (85),
`codex_history_transcript_aux_state` (86),
`codex_transcript_render_tree_streaming_state` (85),
`codex_transcript_select_reflow_state` (76) — 504 pins,
6 live, remainder in bucket 2 below; bottom_pane picker/
popup 6 clusters live in main af1cad52 (list_selection
scroll wrap/clamp/ensure-visible, selection_popup_common
paint window, popup_catalog skill hint, list_picker
standard hint), its 8 registered pin-only clusters are
classified below; `codex_composer_history_search_state` +
`codex_composer_history_recall` live in main (close B),
`codex_mention_history_codec` reached via recall.

## Bucket 1 — must clear before closing: CLEARED this round (5 clusters)

Main-path entry unreachable, constraint fail-open, or
content loss. Each wired through the true live
dispatch/paint entry with a representative transition pin
in `codex_history_transcript_live_wiring_checks.bucket1_checks`
(6 pins). Cluster remainders stay in bucket 2.

1. `codex_bottom_pane_shell_status_state` delayed prompt
   surfacing (fail-open): approval/question prompts
   surfaced immediately, so a draft keystroke typed
   during a turn could decide an approval. Now editor
   activity is recorded (`record_composer_activity` in
   main-view key/paste handling and `poll_input`) and
   `request_approval` / `request_user_input` wait for
   the pinned 1s typing-idle placement
   (`approval_placement` via `prompt_placement`); keys
   during the delay stay composer/queued draft text,
   esc/ctrl-c interrupts and the prompt never surfaces.
2. `codex_bottom_pane_popup_preview_status_state`
   pending-input preview (content loss / frame break):
   queued follow-up paint put a multiline or overlong
   queued message on one frame row. Paint now delegates
   to pinned `preview_lines` (wrap, 3-row limit with
   ellipsis, header, edit hint) via
   `Codex_session_state.queued_preview_lines`; short
   single-line paint is byte-identical to before.
3. `codex_transcript_search_copy_state` whole-message
   copy (fail-open): ctrl-o copy sent raw terminal
   control bytes to the clipboard through an uncapped
   inline OSC 52 encoder. Now `strip_controls` plus the
   capped `Codex_terminal.osc52_copy`; oversized
   messages write nothing and notice instead.
4. `codex_transcript_input_selection_copy_state`
   confirmed delivery (false success / content loss):
   copy toast showed and the selection cleared even
   when the copy was too large to reach the terminal.
   Toast and clearing now gate on pinned
   `copy_clears_selection` with confirmed status at all
   three live sites (selection ctrl-c/enter, copy-mode
   enter, mouse-release copy-on-select).
5. `codex_app_startup_frame_transcript_state` transcript
   export (main-path action unreachable): the /export
   panel selection reported with no action — neither
   clipboard nor file export happened. Both arms now
   run in `Codex_local_dispatch.export_transcript`:
   clipboard via stripped, capped OSC 52; file writes
   the upstream default `codex-session[-id].md` in the
   session cwd and never overwrites an existing file
   (pinned `replacement_allowed` without explicit
   consent is false). Registered partial: no filename
   prompt / replace-conflict picker yet (bucket 2).

## Bucket 2 — first batch after closing (ledgered, not fake-connected)

Secondary presentation, a live fallback exists, or no
live supply/state to drive the pinned surface yet.

History / transcript:

- Six close-C clusters, remaining 498 of 504 pins:
  other cell-kind raw/detailed arms, markdown table/
  fence/link wrapping, disclosure/grouping, aux labels,
  streaming holdback, select-mode selection. Live paint
  already renders this content (sanitize + OSC 8 gate
  live); wire function-by-function with equivalence
  sweeps, not wholesale.
- `codex_app_history_owned_state`: owned-transcript
  browsing, history pagination/hydration, paged yank.
  Live ctrl-t detailed view, esc-esc browsing and copy
  mode are reachable and all cells are retained, so
  there is no incomplete/paged history state for the
  copy/export block to guard; needs history paging
  supply first.
- `codex_app_history_ui`: /clear and ctrl-l live via
  local dispatch / app clear-redraw; desktop-thread
  handoff and fresh-header variants have no live entry.
- `codex_app_startup_frame_transcript_state` remainder:
  sparkle/startup warnings, export filename prompt and
  replace-conflict picker, statusline discovery reader.
  Export itself is bucket-1-cleared above; the prompt
  surfaces are presentation on top of it.
- `codex_chatwidget_history_status_state`: history
  replay seeding, status previews, thread usage. Live
  resume replay commits cells without seeding composer
  history (the fail-open arm does not occur); status
  card paints from live supply. Wire when replay/status
  supply is unified.
- `codex_chatwidget_config_image_transcript_surface`,
  `codex_app_dynamic_tools_view_history_surface`,
  `codex_startup_replay_document_history_surface`,
  `codex_render_terminal_history_transcript_surface`,
  `codex_resize_history_preview_tile_job_analytics_surface`:
  mixed residual-declaration surfaces (config panel,
  image submission, view-history stream, startup replay
  filtering, terminal probe, reflow caps). No single
  live seam; split by owner first. Live fallbacks exist
  for each main path (config panel, image paste, resize
  reflow scheduling).
- `codex_guardian_transcript`: exact guardian
  denied/timed-out/review-status cells. No live
  guardian assessment supply reaches the session yet
  (auto-review config only), so nothing paints the
  approximate variant wording today; wire with the
  guardian event supply, not before.
- `codex_transcript_search_copy_state` remainder:
  in-transcript search navigation, markdown/table
  partial copy, yank motions. Ctrl-t detailed view and
  copy mode are reachable; search is an added
  interaction, not a constraint.
- `codex_transcript_input_selection_copy_state`
  remainder: link-click/drag arbitration, follow
  control, word/line selection units. Live mouse
  selection + copy-on-select work; link opening has no
  live transcript link hit-testing yet.
- `codex_transcript_select_keyboard_surface`,
  `codex_transcript_search_yank_blocks_images_input_surface`:
  select-mode table/block marks, yank, image cells.
  No live select-mode state to drive them.
- `codex_transcript_reflow_motion`: reflow scheduling
  representative already live via select/reflow state;
  insert-history escape plan, motion/shimmer, screen
  reader seeding are presentation with live fallbacks.
- `codex_transcript_pets_recap`: long-tail transcription
  (pets, recap, dot navigation, disclosure); no live
  pets/recap supply in the session.
- `codex_composer_edit_history`: draft-wide undo
  snapshots; live undo is textarea-local. Wiring
  changes undo semantics, needs its own round (also
  registered in close B scope).

Bottom pane (including close D's 8 registered clusters):

- `codex_bottom_pane_view_stack` +
  `codex_bottom_pane_render_dispatch` +
  `codex_bottom_pane_view_contract`: view-stack /
  render-dispatch pane state. Live session keeps
  picker/surface records; no bottom_pane record to
  push/pop. Wholesale host unification, not a seam.
- `codex_bottom_pane_request_input_state`: FIFO request
  queue, auto-resolution countdown, snooze. Live
  elicitation form is reachable and blocking-single;
  no queue or auto-resolution supply yet. (Delayed
  surfacing of the form itself is bucket-1-cleared.)
- `codex_bottom_pane_request_input`,
  `codex_bottom_pane_small_views`: long-tail view
  transcription (hooks browser, skills toggle, feedback,
  mentions-v2, async questions layout). Live equivalents
  are dispatch surfaces / elicitation surface; one
  small-views function (`mention_rank`) is referenced
  from the app-info surface only.
- `codex_bottom_pane_gap_state`: elicitation form queue,
  composer-history batch fetch, large-paste numbering.
  Live paste placeholders and history recall work with
  their own state; batch history fetch has no supply.
- `codex_bottom_pane_shell_status_state` remainder:
  slash-command feature gating (no live feature-flag
  supply in session options; gated commands resolve to
  panels/notices, none execute a gated capability),
  esc/ctrl-c routing table (live routing matches the
  main arms), status-surface row budget.
- `codex_bottom_pane_popup_preview_status_state`
  remainder: async-question editor, mentions/file-search
  popup decisions, actionable banner, voice strip.
  Queued preview is bucket-1-cleared; pending steers
  have no live supply (queued messages only).
- `codex_bottom_pane_vim_wrap_state` +
  `codex_bottom_pane_vim_register_state` +
  `codex_bottom_pane_wrap_state`: vim dispatch/register/
  textarea wrapping engines. Live vim is `Codex_vim`
  over the textarea; representation gap, own round.
- Close D registry remainders with no module above:
  model popup catalog/request state (no live catalog
  state; /model is a picker_spec), composer_popup_render
  (draft-submission record, not live composer),
  multi-select picker (toggle pickers reuse picker_spec,
  flip wired in main), overlay menu/mention popup
  (mention paint is composer-popup driven), chatwidget
  popups/settings (dispatch_surfaces panels),
  picker/popup/backtrack/pets (backtrack is esc
  browsing live; update/migration prompts no entry).

## Bucket 3 — D frozen / blocked, always separate

Never counted as wiring debt to clear, never fake-green.

- `codex_history_display`, `codex_history_paint`:
  per-cell display/paint transcription bodies; snapshot
  format frozen (lion D), wording already painted by
  live history render.
- Occurrence/transcription/attribute census surfaces in
  scope by name only: `codex_attribute_cli_to_history_cell_surface`,
  `codex_attribute_history_cell_to_system_sleep_surface`,
  `codex_attribute_residual_activation_key_guard_to_transcript_composer`,
  `codex_attribute_residual_transcript_composer_to_feedback_view`,
  `codex_key_code_oss_selection_to_transcript_select_mode_surface`,
  `codex_key_code_transcript_select_mode_to_update_prompt_surface`,
  `codex_widget_layout_occurrence_markdown_render_to_transcript_view_surface`,
  `codex_widget_layout_occurrence_transcript_view_to_vt100_surface`,
  and the `codex_transcription_residual_*` family
  (bottom_pane/transcript/history named chunks). These
  embody census occurrences, not decision surfaces.
- Platform-blocked arms inside the above clusters
  (windows/macOS native, desktop handoff openers,
  tmux clipboard variants) stay skip-counted in their
  censuses; no native-host claim is made here.

Verification: `dune build -j 2` selftest exe ok,
tui selftest 7,988 checks ok (7,982 + 6 bucket-1 pins)
(TMPDIR inside worktree). Assertions in copied checks
unchanged. Only `occx/lib/tui/` files changed;
`WIRING_DEBT.md` untouched (close B scope). Not pushed.
