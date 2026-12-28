# TUI wiring debt — chatwidget / keymap / terminal / theme / statusline / markdown / widgets

Closing wiring-debt line D (2026-12-28). Audit base: main
`af1cad52` (close rounds B–G integrated: chatwidget
status/streaming/activity, keymap leader/capture, terminal
keyboard enhancement, theme subtitle/narrow preview, statusline
default items, markdown table records, Working line live).
This worktree's base is older (`dd43c645`, close D bottom_pane);
classification is against `af1cad52`, implementation lands on
the worktree base for the integrator to merge.

Method: every non-checks/census/verdicts/occurrence/attribute/
transcription module whose name carries
chatwidget/keymap/terminal/theme/statusline/markdown/widget
(81 modules) was tested for reachability from the real entries
(integrator roots `Codex_interactive_session` /
`Codex_session_entry` / `Codex_chatwidget` / `Codex_approval` /
`Codex_slash`, following module references, checks/census/
selftest excluded as conduits). 23 are reachable (at least one
representative transition live; partials below), 58 pin-only.

Buckets (lion): **1** = must clear before closing (main-path
entry unreachable / constraint fail-open / content loss);
**2** = first batch after closing (live fallback exists,
secondary presentation, missing supply with an honest notice);
**3** = D-frozen / blocked / transcription artifact, always
listed separately, never fake-connected. Counts are per module
in this scope only; no cross-scope total.

## Bucket 1 — cleared this round (2 clusters)

Audit rule applied: an entry that exists, reports success, and
silently does nothing is bucket 1; no entry / no supply with an
honest notice is bucket 2.

1. **Keymap config resolution was never read by dispatch**
   (`codex_keymap_config_resolution_state`, pin-only).
   `/keymap` capture persisted `tui.keymap.<ctx>.<action>` and
   reported "Shortcut set", hand-written config was accepted —
   and no live dispatch ever read it: every rebind was a silent
   no-op, and a conflicting/reserved config binding was silently
   ignored instead of erroring. Now live via
   `codex_keymap_statusline_config_wiring`: config entries parse
   in `Codex_session_supply`, resolve through the pinned
   `Resolution.resolve` (conflict/reserved = error naming both
   actions, defaults stay, warning cell shown — fail-closed),
   and in the main view a resolved binding of a representative
   global action (open_transcript, open_warnings,
   open_external_editor, copy, clear_terminal,
   toggle_raw_output, leader prefix) translates to the default
   key the existing live handlers dispatch on; the old default
   is suppressed once rebound or explicitly unbound. Capture
   reloads immediately; session start loads. Registered
   partials → bucket 2: editor/composer/vim/list/approval
   contexts, chord completions beyond leader-p (chord-only
   bindings do not suppress the default), printable bindings
   (typing arbitration), fixed keys enter/tab/esc/backspace,
   overlay/browsing contexts.
2. **Statusline / terminal-title config was never read back**
   (setup-picker persistence in `persist_report`; picker opened
   on hard-coded defaults). `tui.status_line` /
   `tui.terminal_title` were written and reported, then ignored:
   restart reverted to defaults, and the picker did not show the
   configured items. Now live: configured status-line items
   canonicalise through `Codex_status_items` (aliases, dedupe,
   unknown dropped; explicit `[]` blanks; unset/all-unknown
   keeps defaults) and seed `chat.status_line_items`; paint
   (`status_screen_line` / styled twin / footer) projects
   exactly those items, unavailable values omitted never
   invented, defaults byte-identical. Configured title items
   project in order in `set_title` (activity spinner /
   action-required, thread/project/model/run-state; unset keeps
   the historical title byte-for-byte). Setup pickers open on
   the configured items. Registered partial → bucket 2: items
   without a live value source (limits, tokens, branch,
   provider, credits, task-progress) stay omitted.

Representative true-entry pins (14) in
`codex_keymap_statusline_config_wiring_checks`: config text →
parse → pinned resolution → key decision → live
`Codex_app.handle_key` transitions (transcript overlay, clear
effect, raw toggle), leader rebind, unbind suppression,
chord-only/printable/fixed-key non-interception, conflict and
reserved errors, status-item canonicalisation,
`Codex_render.status_screen_line` paint (configured order,
default bytes, unavailable omitted, blank), title projection,
default-config identity.

No other bucket-1 item was found in scope: every other
pin-only surface either has a live fallback carrying the main
path (completed tool cells + Working line, narrow theme
preview, single-key capture with fail-closed gate, conservative
tmux flags 5, verbatim HTML/mermaid/math markdown, OSC 8
terminal-handled links), an honest notice instead of invented
data (/usage sign-in, /subagents main-thread row), or no live
entry offering the feature at all (MCP statusline provider,
analytics dashboard, sidebar documents). None is a constraint
fail-open: approval, sandbox and permission paths do not route
through these surfaces, and the one fail-closed gap found
(conflicting keymap config silently ignored) is cleared above.

## Registered partials from close rounds E/F/G

- Tool-start/progress supply (E) — **2**: root turn runner
  supplies only completed results; pending activity paint is
  reachable via `on_activity_started` but not root-driven.
  Working line + completed cells carry the main path; gated
  exec still passes the approval prompt first. Needs a root
  (outside `occx/lib/tui/`) event supply.
- Monthly-limit ambiguity not supplied to `apply_inline` (E)
  — **2**: the item has no live value source and is omitted;
  only the ambiguity notice is missing.
- Status items without a live value source (E) — **2**:
  omitted, never invented (see bucket-1 cluster 2 partial).
- tmux modifyOtherKeys format probe (F) — **2**: unknown
  format conservatively suppresses REPORT_EVENT_TYPES
  (flags 5); no content loss.
- Statusline MCP reader lifecycle (F) — **2**: no live entry
  offers an MCP statusline provider and no provider IO supply
  exists in the session loop; nothing silently no-ops.
- Keymap chord/leader capture beyond single-key (F) — **2**:
  single-key capture is fail-closed; a chord capture binds
  nothing harmful (leader key conflicts in-context, chord-only
  config does not suppress defaults after this round).
- Theme side-by-side wide preview geometry (F) — **2**:
  narrow preview + subtitle live; wide layout is visual only.
- Analytics dashboard/summary/load, compact amounts (G) —
  **2**: no account analytics supply; /usage is the honest
  sign-in notice.
- Sidebar document/chooser, subagent chooser rows (G) —
  **2**: no document/subagent supply or sidebar layout split;
  /subagents paints the main-thread row only.

## Bucket 2 — pin-only modules, first batch after closing (48)

Live equivalent exists over a different representation, or
supply/entry is missing with an honest fallback. Grouped;
reason is the blocker, not a promise of order within the batch.

Chatwidget (live `codex_chatwidget` + interactive session
carry the main path; these are duplicate decision surfaces
over their own shapes, unify representation first):
`codex_bottom_chatwidget_goal_permission_surface`,
`codex_chatwidget_appserver_usage_startup_state`,
`codex_chatwidget_composer_side_state` (no side-thread state
to gate; also close-B ledger),
`codex_chatwidget_config_image_transcript_surface`,
`codex_chatwidget_constants_paste_burst_surface` (live
paste-burst exists),
`codex_chatwidget_goal_model_permission_usage_state`,
`codex_chatwidget_history_status_state`,
`codex_chatwidget_plan_exec_review_state` (/plan, review
panel live),
`codex_chatwidget_popups_settings_state`,
`codex_chatwidget_question_guardian_mcp_state` (live
elicitation/approval separate),
`codex_chatwidget_remainder_state`,
`codex_chatwidget_slash_permission_state` (live slash +
permissions picker),
`codex_chatwidget_status_rate_hook_state` (no rate-limit
snapshot supply),
`codex_chatwidget_statusline_keymap_trust_surface`,
`codex_chatwidget_submission_queue_state` (live queue in
chatwidget/interactive),
`codex_chatwidget_tail_adjacent_state`,
`codex_chatwidget_turn_session_state`.

Keymap/terminal/theme/statusline:
`codex_app_terminal_resume_star_statusline_surface`
(OSC 7577 host supply + starfield visual),
`codex_hook_keymap_model_status_surface`,
`codex_hooks_mentions_picker_tabs_statusline_surface`,
`codex_keymap_conflict_validation` (resolution errors now
live via bucket-1 cluster 1; this module's own surface still
pin-only),
`codex_keymap_setup_capture_surface`,
`codex_keymap_setup_chords_state` (chord capture/dispatch),
`codex_keymap_terminal_startup_remainder_state`,
`codex_launch_statusline_surface`,
`codex_picker_scroll_theme_status` (theme wide preview),
`codex_queue_statusline_commit_contrast_timer_surface`,
`codex_render_terminal_history_transcript_surface`
(terminal probe / transcript image supply),
`codex_statusline_reader_asset_pack_surface` (MCP reader,
see partials),
`codex_terminal_event_frame_state`,
`codex_terminal_handoff_exec_render_surface`,
`codex_terminal_input_launch_directive_prompt_surface`,
`codex_terminal_theme_statusline_remainder_state`,
`codex_theme_status_style_surface`,
`codex_title_statusline_clipboard_dot_daemon_surface`,
`codex_top_misc_terminal_theme_state` (hyperlinks/debug
config/tooltips live equivalents partial).

Markdown/widgets (live `codex_markdown` carries agent text;
HTML/mermaid/math render verbatim, no content loss):
`codex_dot_markdown_streaming_notify_surface` (dot part
bucket 3, gated upstream; math/mermaid/link policy here),
`codex_highlight_theme_surface` (syntax theme registry,
visual),
`codex_markdown_copy_selection` (live copy mode separate),
`codex_markdown_event_parser`,
`codex_markdown_highlight_live_wrap_state`,
`codex_markdown_render_text_state`,
`codex_markdown_render_widgets_text_state`,
`codex_markdown_render_writer`,
`codex_markdown_table_diff_render`,
`codex_markdown_text_render_adjacent_state`,
`codex_widgets_analytics_ui_tree_misc_state` (analytics
supply),
`codex_widgets_clipboard_analytics_sidebar_state`
(analytics/sidebar supply).

## Bucket 3 — D-frozen / blocked / artifact, separate (9)

- `codex_key_code_keymap_chords_to_oss_selection_surface`,
  `codex_key_code_review_mode_to_keymap_chords_surface` —
  key-code occurrence census chunks; transcription artifact,
  never a dispatch caller.
- `codex_chatwidget_event_flow` — handler-order census.
- `codex_chatwidget_state`,
  `codex_chatwidget_realtime_plugins` — long-tail
  transcription inventories duplicating live modules.
- `codex_chatwidget_realtime_voice_state` — /voice is
  feature-gated unrecognized under upstream default features
  (measured); no live entry to wire until the gate lifts.
- `codex_custom_terminal_paint` — backend state machine
  duplicating live terminal/paint-exec; macOS fd arm blocked.
- `codex_root_approval_terminal_tools_surface` — root
  cli/appserver conversions, out of tui scope (also close-B
  ledger).
- `codex_terminal_palette_stderr_alternate_surface` —
  macOS palette/stderr arms blocked on native host.

## Reachable already (23, not debt as modules)

`codex_chatwidget`, `codex_chatwidget_activity_rendering_aux_state`,
`codex_chatwidget_dot_ide_streaming_state`,
`codex_chatwidget_status_surface_state`,
`codex_chatwidget_status_usage_model_activity_state`
(stream_tick_due only),
`codex_history_markdown_transcript_render_state`
(sanitize + OSC 8 policy),
`codex_keymap`, `codex_keymap_catalog`,
`codex_keymap_chord_context_surface`,
`codex_keymap_chords_leader`, `codex_keymap_runtime_surface`,
`codex_keymap_terminal_theme_statusline_state`,
`codex_keymap_terminal_theme_statusline_wiring`,
`codex_markdown`, `codex_markdown_links_surface`,
`codex_markdown_table_key_value`, `codex_markdown_table_render`,
`codex_statusline`, `codex_terminal`,
`codex_terminal_theme_statusline_render_state`,
`codex_terminal_title_status`, `codex_theme`,
`codex_widgets_markdown_text_state` (status indicator).
Reachability is per module, not per function: unexercised
functions inside these remain pin-only wiring debt under the
bucket-2 partials above, not cleared credit.
