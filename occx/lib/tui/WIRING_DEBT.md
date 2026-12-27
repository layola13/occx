# TUI wiring debt — approval / composer scope

Close round B (2026-12-28), base d4c11a43. Scope: approval- and
composer-named state modules in `occx/lib/tui/` excluding
`*_checks`, `*_census` and occurrence/transcription census
surfaces. Pin = decision surface transcribed and exercised only
by selftest checks. Live = reached from the real dispatch/paint
entries (`Codex_blocking_prompts.request_approval`,
`Codex_composer.handle_key`, `Codex_render` paint). Counts are
per module cluster in this scope only; no cross-scope total.

## Connected this round (3 clusters)

1. `codex_approval_overlay_surface` — live
   `Codex_approval.handle_key` delegates shortcut dispatch
   (`try_handle_shortcut`: fullscreen/open-thread arms, list
   cancel, option shortcuts), selection application
   (`apply_selection`), cancel (`cancel_current_request`) and
   queue advance (`advance_queue`, pop-from-back) to the overlay
   state machine; approval paint footer hint is composed by
   `approval_footer_hint` via `Codex_approval.footer_hint_text`.
   Registered partials: live request carries no thread label /
   environment / permissions profile (labels None, profile is an
   internal sentinel distinguishing grant from deny in the
   effect stream); network-policy amendment encoded by action
   (live decision has no amendment id); file-change amendment
   decisions (never produced by `options_for`) fall back to the
   local advance; enqueue stays live (first prompt surfaces
   immediately); fullscreen/open-thread effects have no live
   surface yet and decide nothing; navigation/enter/digits stay
   host-side (ListSelectionView side upstream).
2. `codex_composer_history_search_state` (with
   `codex_composer_history_recall` matching) — live Ctrl+R
   session in `Codex_composer.handle_key` delegates open/query/
   step/accept/cancel and footer text to the session state
   machine. Registered partial: paste-into-query
   (`paste_query`) not wired; the live paste path does not route
   through history search yet. Matching is now the transcribed
   unicode case-insensitive match instead of the previous
   ascii-only live match (toward upstream).
3. `codex_composer_inline_status` (warning forms only) —
   session warning label and narrow-width hint-row shortening
   pick among `warning_labels` forms. Registered partial:
   `show_warning_notice` gating, status surface, inline input
   and popup-state parts not wired; live gate remains
   `visible_warnings` plus hint-row layout.

Verification: `codex_approval_composer_live_wiring_checks`
(8 pins) drives representative transitions through
`Codex_approval.handle_key`, `Codex_composer.handle_key`,
`Codex_approval_render.render_lines`,
`Codex_composer.history_search_footer` and
`Codex_render.hint_line_of_app` from the tui selftest.

## Still owed in scope (15 modules, pin only)

- `codex_approval_elicitation_link_state` — duplicates the
  overlay/elicitation/link decision layer over its own request
  shape; live elicitation form is `Codex_elicitation_surface`
  with separate state. Needs the elicitation form unified
  before routing, not a second overlay.
- `codex_approval_options_mentions_picker_links_title_surface`
  — mixed surface (approval events, async-question viewport,
  mention candidates, picker rows, title setup); no single
  live seam, split by owner first.
- `codex_root_approval_terminal_tools_surface` — root-level
  conversions/terminal/tool helpers, not bottom-pane approval;
  belongs to cli/appserver wiring, out of this round's seam.
- `codex_chatwidget_composer_side_state` — side-conversation
  submission gating; live session has no side-thread state to
  gate.
- `codex_composer_completion_paste` — completion-token/paste
  arbitration over the edit-completion state representation;
  live composer popup/paste uses its own token state.
- `codex_composer_config_catalog` — catalog gating/effect list
  over host callbacks; live slash visibility is supplied at
  session construction, not decided per keystroke.
- `codex_composer_draft_attachments` — draft/attachment
  bookkeeping over text-element ids; live composer tracks
  image count and paste placeholders without element ids.
- `codex_composer_draft_submission` — full draft lifecycle
  over `Codex_textarea_core_state`; live composer state
  representation differs, wholesale swap is its own round.
- `codex_composer_edit_completion_state` — edit/history/
  completion state machine under the vim layer; same
  representation gap as draft submission.
- `codex_composer_edit_history` — draft-wide undo snapshots;
  live undo is textarea-local, wiring changes undo semantics
  and needs its own verification round.
- `codex_composer_hints_mouse` — two-row passive-hint collapse
  and mouse/copy ownership; live hint row is single-line with
  different layout, wiring would change paint layout.
- `codex_composer_layout_rows` — composer geometry solver;
  live layout is computed in `Codex_render` screen assembly,
  needs layout unification first.
- `codex_composer_popup_render` — popup key handling over the
  edit-completion `Sub` state; representation gap as above.
- `codex_composer_reconnect_mentions_surface` — restricted
  (disconnected/unavailable) input and mentions-v2 sessions;
  live session has no disconnected composer mode.
- `codex_composer_vim_key_state` — vim dispatch over the
  edit-completion state; live vim is `Codex_vim` over the
  textarea, representation gap as above.

Already live before this round in scope: `codex_approval`,
`codex_approval_render`, `codex_composer` (the host modules
themselves).
