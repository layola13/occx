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

## Three-bucket triage of the 15 still-owed modules

Close round B follow-up (2026-12-28). Bucket 1 = must clear
before close (main-path entry unreachable / constraint
fail-open / content loss); bucket 2 = register, first batch
after close (secondary presentation / live fallback exists /
purely visual / producer absent so fail-closed); bucket 3 =
permanently separate (D snapshot frozen / platform blocked).
Classification is per module in this scope; sub-arms noted
where they differ.

### Bucket 1 — cleared this round (2 modules connected)

1. `codex_chatwidget_composer_side_state` — was fail-open:
   the live side conversation (`/side`, `/btw` in
   `Codex_interactive_session`) had no slash gate and no
   no-shell gate, so `/model`, `/new`, `/rename`, `/side`
   itself dispatched against the main session from inside
   side, and `!cmd` ran as a local shell command; a
   `/side <question>` argument was silently dropped, and
   main-thread draft state (pending pastes, image count,
   history index, popup) leaked into the side composer.
   Now: `Codex_composer.submit` rejects rename /
   non-side-available commands via `side_slash_decision`
   wording (`Side_unavailable`, draft retained, never
   queued — a queued `Parse_slash` would bypass at drain),
   the slash popup offers only side-available commands,
   shell mode cannot be entered in side and `!cmd` submits
   literally at composer, chatwidget and queue-drain
   entries, entering side clears draft-scoped state and
   preserves the question as the side draft. Registered
   partials: review-mode and pre-session `/btw` arms have
   no live state to gate (no review-mode flag; `/btw`
   before any committed cell still falls through to the
   generic slash outcome); the question is preserved as a
   draft, not auto-submitted as a forked side turn;
   cloud/dot/disconnected arms have no live producer.
2. `codex_composer_completion_paste` — was content loss:
   paste during Ctrl+R history search landed in the
   preview editor and the next search key overwrote it;
   `$HOME`-style shell variables could open the skill
   popup and be eaten on Enter. Now
   `Codex_composer.paste` classifies via `classify_paste`
   (history-search paste goes sanitized into the query via
   `paste_query`, closing the partial registered above;
   other pastes re-sync the popup so a stale popup cannot
   accept over pasted text) and `sync_popup` suppresses
   the skill popup for non-completable dollar queries
   (`dollar_query_is_completable`). Registered partials:
   token-range/dismissed-token arbitration and blockquote
   transform remain the live composer's own equivalent
   paths; image-candidate paste has no clipboard producer.

Verification: 7 new pins in
`codex_approval_composer_live_wiring_checks` drive the
side gate, side popup filter, side shell literal,
error-cell commit, paste-into-query, dollar-variable
popup suppression and the catalog parent gate through
`Codex_composer.handle_key` / `Codex_composer.paste` /
`Codex_chatwidget.handle_input_result`.

### Bucket 2 — register, first batch after close (13 modules, 1 cleared early)

- `codex_composer_config_catalog` — bucket 2 by the
  criteria (the live parent-owned allowlist was a correct
  local copy, so no fail-open), cleared early this round
  anyway: the catalog list was keyed by variant names
  (`multi-agents`, `elevate-sandbox`) that never match
  live command names (`subagents`,
  `setup-default-sandbox`); names fixed and
  `Codex_composer.parent_owned_command_is_allowed` now
  delegates to the catalog, one list only. Registered
  partials: the catalog's mutable config/effect-list
  surface (mention/plugin/connector catalogs,
  history-batch routing, vim bridges) is not wired; live
  slash visibility is still supplied at session
  construction and `blocks_direct_input` still has no
  live producer setting it, so the gate is fail-closed
  until a parent-owned thread entry lands.

- `codex_approval_elicitation_link_state` — live
  elicitation form is `Codex_elicitation_surface` and the
  approval overlay is already connected; no producer
  delivers resolved-elsewhere dismissals or auth-link
  opens into the live loop, so nothing decides stale or
  opens untrusted links (fail-closed). Unify the
  elicitation form before routing; do not add a second
  overlay.
- `codex_approval_options_mentions_picker_links_title_surface`
  — mixed secondary presentation (option viewport paging,
  mention tags, picker rows, title setup); live picker /
  popup / title paths exist, and exec available-decisions
  are already decided live by the protocol layer and the
  approval overlay options. Split by owner first.
- `codex_root_approval_terminal_tools_surface` — no live
  producer for permissions requests, dynamic tools or
  backend banners reaches these conversions, so the
  granted-profile conversion is unreachable and
  fail-closed; it must be wired before any
  request-permissions producer is enabled. Clock/terminal
  helpers are presentation. (Platform sub-arms — Windows
  program resolution, macOS fd size — are bucket 3.)
- `codex_composer_draft_attachments` — image attach has
  no clipboard producer and no submission channel, so it
  is absent rather than lossy; mention rebinding loss on
  history recall keeps the draft text. Prune/relabel must
  be wired before an image producer is enabled, else a
  deleted placeholder could still send.
- `codex_composer_draft_submission` — full draft lifecycle
  over a different state representation; the live
  composer covers submit/queue/shell/slash/history/popup
  main paths. Wholesale swap is its own round.
- `codex_composer_edit_completion_state` — same
  representation gap; live editing is
  `Codex_textarea` + composer popup/history state.
- `codex_composer_edit_history` — live undo/redo is
  textarea-local and consumes the keys even when empty;
  draft-wide snapshots change undo semantics and need
  their own verification round. No content is silently
  dropped by the current path.
- `codex_composer_hints_mouse` — two-row hint collapse is
  presentation over the live single-line hint row;
  mouse copy-on-release and selection already live in the
  session loop; agents-navigation is a secondary entry.
- `codex_composer_layout_rows` — geometry solver;
  live layout in `Codex_render` screen assembly is the
  fallback. Purely visual until layout unification.
- `codex_composer_popup_render` — popup key routing over
  the edit-completion representation; live popup
  navigate/accept/dismiss/dismissed-token paths exist in
  the composer. Slash-argument popup absence is secondary
  (manual typing works).
- `codex_composer_reconnect_mentions_surface` — no live
  disconnected/restricted composer mode exists to gate,
  so restricted-input rules are unreachable, not
  fail-open; mentions-v2 candidates are served by the
  live file/skill popup. Must be wired before a
  disconnected mode is enabled.
- `codex_composer_vim_key_state` — vim is opt-in; the live
  session subset (i/a/A/I/h/l/x, Esc, Enter/Ctrl+C routing)
  swallows unimplemented normal-mode printables
  fail-closed instead of inserting them. Full
  motions/operators/registers over the edit-completion
  representation are first-batch after close.

### Bucket 3 — permanently separate

No whole module in this scope is D-snapshot-frozen or
platform-blocked. Sub-arms only:
`codex_root_approval_terminal_tools_surface` Windows
program resolution and macOS terminal-size arms stay
ledgered until a native-host re-scan; they are not
fake-converted. D-class snapshot pins elsewhere in tui
remain frozen per the standing rule and are not counted
here.
