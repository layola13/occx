# T7 tui coverage (second pass, breadth)

Upstream: `codex-rs/tui` at 52baeae. Counting口径: `.rs`
files under `codex-rs/tui/` (src + tests; `.snap` snapshot
files excluded).

| class | files |
|---|---|
| total .rs | 1529 |
| upstream test files (golden source) | 589 |
| non-test | 940 |
| surface transcribed (types/constants/pure logic in a named occx module) | 936 |
| stub-registered in `codex_inventory.ml` | 0 |

Every file is classified in `codex_inventory.ml`
(machine-generated manifest: path -> occx module -> status
surface/stub/test). "Surface" means the file's area has
transcribed types/constants/pure logic; deep wiring inside
those areas may still be STUB (see module headers). The
866 stub files are mostly `app/` (332 files), `chatwidget/`
(195), `bottom_pane/` (181) submodules: breadth pass
registers them; depth pass transcribes per area.

## Modules (33 .ml incl. selftest + 2 generated)

First pass (12): app, approval, chatwidget, composer,
history_cell, key, keymap (187 bindings), render, slash
(68 commands), status, status_items (33), textarea.

Second pass new handwritten (18, 2,958 lines): style
(color/blend/perceptual/status tone/ANSI), text
(width/wrap/truncate/token format), markdown (blocks/
inline/tables), diff (parse/gutter/colors/summary),
picker (list selection/fuzzy/window/toggles), mentions
(slash/@/$ popup triggers), slash_dispatch (68 actions +
gating), approval_render (hybrid Once/Always/Reject +
codex labels/keys), statusline (items + 25 title items +
sanitize), key_hint (Linux labels), terminal (inline
viewport paint/OSC9/777/BEL/OSC52/frame limiter),
paste_burst, vim, streaming (commit/holdback), exec_cell,
history_render, surfaces (onboarding/resume/pager),
theme (32 embedded + 6 model themes).

Generated (2): app_event (391 AppEvent variant names),
inventory (1529 entries).

## STUB registry (remaining, by area)

- Rendering depth: syntax highlighting/.tmTheme parsing
  (render/highlight.rs), mermaid/math, word-level diff
  highlighting, full unicode-width table (width.rs).
- Wiring: real tty IO + resize reflow (tui.rs,
  transcript_reflow.rs), slash action execution
  (chatwidget/slash_dispatch.rs bodies), thread switching
  (app/), git/PR/rate-limit statusline providers
  (statusline_provider/), async file search
  (codex-file-search), auth/trust/session loading
  (onboarding/, app/session_lifecycle.rs).
- Composer: image chips, voice strip, text elements
  atomic ranges, grapheme clusters (textarea.rs; ococ
  tui_input.ml is the engine), vim text objects/counts.
- Keymap: chords/leader/vim_search defaults, config spec
  parser + conflict validation (keymap.rs, keymap/).
- ChatWidget: plan mask, multi-agent, voice, pets,
  realtime (chatwidget/).

## ococ reuse

No dune dependency on ococ main library (CONTRACT §6).
Engine-layer reuse targets named in module headers:
mini/mini_live/mini_service (scrollback/footer/loop),
tui_notty (paint/events), tui_message (markdown/diff
kernel), tui_dialog (picker), tui_input (editor/grapheme),
permission.ml (hybrid gate interaction, wired in
occx/lib/codex_permission.ml). Codex-surface modules
(slash, keymap, approval wording, statusline/title items,
theme names, onboarding/resume) are new-written per lion
criterion. Estimate: ~85% of second-pass lines are new
codex-surface transcription; ~15% reimplement generic
engine shapes (ANSI/width/wrap/base64) as pure functions
for goldens, to be delegated to ococ engines at wiring.

## Verification

`dune build -j 2 occx/lib/tui/codex_tui_selftest.exe` OK;
selftest 112 checks ok (50 first pass + 62 second pass).
Not verified: pty screen capture vs upstream binary
(OCCX-001), byte-exact rendering goldens.

## Depth pass (vertical, 2026-12-23 evening)

Transcription only per user hard rule (no online/network
testing, no login/dialogue testing, no debugging; pty
oracle capture cancelled this round, deferred).
Build sanity only: `dune build -j 2
occx/lib/tui/codex_tui_selftest.exe` passes.

New code (2,110 insertions / 188 deletions, 21 files
incl. this file; lib/tui now 9,210 lines .ml incl.
generated inventory/app_event):

- codex_textarea: grapheme-cluster movement/deletion
  (combining/ZWJ/RI-pair/skin-tone/VS/keycap/CRLF),
  atomic text elements (paste/image/mention/skill chips
  move+delete as one, ranges shift across edits, undo
  restores elements), selection anchor + shift-arrow
  extension + replace-on-type, width-aware visual lines,
  cursor row/col, visual up/down.
- codex_composer: popup state machine (slash/@/$ open,
  fuzzy filter, Up/Down/Ctrl+P/Ctrl+N, Tab completes,
  Enter accepts file/skill and dispatches slash per
  slash_input.rs, Esc dismisses + DismissedToken so the
  same token does not reopen), Ctrl+R reverse history
  search (query/preview/accept/Esc-restore), [Image #N]
  atomic chips, large-paste label as atomic element,
  shell-mode sync, popup row rendering (MAX_POPUP_ROWS=8).
- codex_chatwidget: Esc routing (popup/history-search
  first, then interrupt, then backtrack), double-Esc
  backtrack restores last user message into composer.
- codex_render: width-aware frame (composer wrap with
  ›/continuation, popup rows, approval overlay replacing
  composer, history-search footer, narrow truncation,
  cursor row/col), session header lines, resize
  reflow_scrollback rewrap.
- codex_terminal: real tty IO (raw mode enter/restore,
  bracketed paste/focus/kitty/mouse modes), winsize
  (stty + COLUMNS/LINES fallback), SIGWINCH flag, input
  parser (CSI/SS3/kitty CSI-u/Alt/bracketed paste/focus/
  SGR mouse marker), blocking read_event with lone-Esc
  poll.
- codex_app: Clear_and_redraw + Reflow(width) effects,
  same-size resize no-op.
- codex_diff: word-level intra-line diff (token LCS,
  bold changed tokens). codex_markdown: code-block
  highlighting scanner (keyword/string/comment/number,
  6 language keyword sets). codex_text: truncate_middle
  tail fixed for wide chars.
- codex_keymap: spec parser (ctrl/alt/shift/super,
  aliases, ctrl-z reserved error) + conflict validation.
- codex_mentions: local file-search core (recursive
  walk, ignore dirs/hidden, fuzzy rank, cap).
- codex_vim: text objects iw/aw/quotes/brackets,
  operator application, counts, register type.
- codex_status: shortcut overlay rows + styled footer
  spans. codex_onboarding_resume_pager: welcome/auth/trust rendering
  (trust wording vs trust_directory.rs) + trust config
  entry shape. codex_approval_render: full detail lines
  (shell-quoted command, host, additional permissions,
  MCP required-fields note).
- codex_slash: skill/preset popup entries merged after
  built-ins. codex_slash_dispatch: execute/
  execute_decision effect mapping with args.
- codex_statusline: git branch/dirty providers,
  rate-limit label. codex_theme: .tmTheme plist parsing
  (global settings + scope rules) + loader.

STUB markers: 33 -> 5 (excluding inventory manifest).
Remaining named STUBs: app_event payload types/dispatch,
MCP elicitation required-fields form, history-cell
activity-group display details, fuzzy-matcher exact
scoring weights, full unicode-width table. Plus
inventory-registered stub files (866) unchanged: app/,
chatwidget/, bottom_pane/ submodule depth is the long
tail. Other registered gaps in module headers: voice
strip/pets/realtime/multi-agent, mentions_v2 connector
sources, image protocols, mermaid/math, thread
switching wiring, vim repeat/search.

ococ reuse (unchanged criterion, no dune dep per
CONTRACT §6): mini/mini_live scrollback+footer model,
tui_notty paint/winsize, tui_input grapheme/editor
kernel shape, tui_message markdown/diff kernel,
tui_dialog picker, permission.ml hybrid Once/Always/
Reject interaction, tui.ml raw-terminal field set +
terminal_size fallback order. Codex-surface semantics
(popup rules, slash dispatch, approval wording,
keymap, statusline, onboarding/trust) transcribed new.

Not verified (deferred by instruction): pty screen
capture vs upstream binary, byte-exact rendering
goldens, selftest run, login/dialogue flows.

## Stub-clearing round (2026-12-23 night, T7 continuation)

Transcription only per user hard rule (19:36 CST, 12h: no
online/network testing, no login/dialogue testing, no
debugging, no pty capture). Build sanity only:
`dune build -j 2 occx/lib/tui/` passes clean. No new
tests written, selftest not run. Only `occx/lib/tui/`
touched; no git commit/push by this round.

Result: inventory stub 866 -> 170 (-696: 694 flipped to
surface, 2 misclassified `chatwidget/realtime_tests/*`
flipped to test; surface 76 -> 770, test 587 -> 589).
13 new modules, 10,731 lines; lib/tui now 46 .ml files,
19,941 lines incl. generated inventory/app_event.
Method: per upstream file, types/state machines/constants/
verbatim wording/pure logic transcribed; ratatui Buffer
painting represented as plain string lines (styled spans
stay in codex_style/codex_history_render). Deep wiring
(event dispatch bodies, async providers, app-server calls)
remains pending in the flipped areas — "surface" per the
manifest definition above, not full behavioral parity.

New modules (upstream area -> files covered):
- codex_history_cell_variants (1,232): history_cell/* all 29.
- codex_streaming_chunking_holdback (625): streaming/* 8.
- codex_exec_cell_render (575): exec_cell/* 7.
- codex_notifications (315): notifications/{mod,bel,osc}
  + render/{mod,line_utils,renderable}.
- codex_status_card (656): status/* 8.
- codex_keymap_chords_leader (671): keymap/{bindings (full
  184-action table),chords,chords/leader_defaults (29
  implicit chords),leader,navigation,vim_search}.
- codex_onboarding_auth_trust (539): onboarding/* 13.
- codex_bottom_pane_small_views (788): bottom_pane small files, 54.
- codex_chatwidget_state (991): chatwidget small, 65.
- codex_app_info_backend_cli (967): top-level small files, 90.
- codex_app_state (764): app small files, 85.
- codex_analytics_backtrack_panels (1,246): other-area small files, 164
  (analytics/app_backtrack/app_server_session/backend_
  banners/clipboard/config_panel/dot/empty_state_animation/
  keymap_setup/markdown_render/pets/recap/resume_picker/
  session_lock/statusline_provider/terminal_capabilities/
  terminal_hyperlinks/thread_transcript/transcript_image/
  transcript_view/tui/ui_tree etc.).
- codex_analytics_agent_panels (1,362): 261-450-line files, 158
  (analytics 10, app ~44, bottom_pane ~23, chatwidget 15,
  dot/external_*/ide_context/markdown_render/pets/recap/
  style/transcript_view/tui/ui_tree etc.).

STUB markers: 5 named STUBs remain (unchanged from depth
pass; +1 header mention in codex_inventory.ml): app_event
payload types/dispatch, MCP elicitation required-fields
form, history-cell activity-group display details,
fuzzy-matcher exact scoring weights, full unicode-width
table.

Remaining long tail: 170 stub files, ~162,459 upstream
lines, all >450 lines. By area: app 55, chatwidget 35,
top-level 25, bottom_pane 18, transcript_view 10,
app_server_session 4, pets/recap/ui_tree 3 each, rest
small. Largest: app_server_session.rs (6,677),
bottom_pane/request_user_input/mod.rs (3,997),
bottom_pane/mcp_server_elicitation.rs (3,039),
app/event_dispatch.rs (2,981), lib.rs (2,851),
app/thread_routing.rs (2,651), app/startup.rs (2,583),
app/session_lifecycle.rs (2,520),
app/event_dispatch/legacy.rs (2,445),
app/config_persistence.rs (2,286), chatwidget/realtime.rs
(2,283), dynamic_tools.rs (2,088),
chatwidget/plugin_catalog.rs (2,078),
app/agents_overview.rs (1,953), app/owned_transcript.rs
(1,952), app/background_requests.rs (1,843),
bottom_pane/app_link_view.rs (1,801),
app/thread_events.rs (1,784), terminal_hyperlinks.rs
(1,765), bottom_pane/hooks_browser_view.rs (1,696),
app/sidebar_document.rs (1,604), debug_config.rs (1,495),
transcript_view/text.rs (1,480),
chatwidget/status_surfaces.rs (1,424), app_backtrack.rs
(1,389). These are mostly wiring-heavy (event dispatch,
session lifecycle, realtime, elicitation forms); next
round should transcribe them by importance, app/ first.

Compile fixes made this round (minimal, registered):
unicode char literals -> string repeat helpers
(history_cell_variants/status_card/onboarding_auth_trust);
codex_notifications flex_allocate ref scope;
codex_streaming_chunking_holdback unused var; codex_onboarding_auth_trust
gateway_lines parenthesization. One incident: a regex
fix script briefly touched 6 pre-existing tui files; all
restored via `git checkout --` immediately, verified clean
apart from this round's own files.

ococ reuse (header-named, no dune dep per CONTRACT §6):
mini/mini_live/mini_service scrollback+footer+loop,
tui_notty paint/events/OSC, tui_message markdown/diff
kernel, tui_dialog picker, tui_input editor/grapheme,
permission.ml hybrid Once/Always/Reject interaction.
Codex-surface semantics (slash, keymap, approval wording,
statusline, onboarding/trust, analytics/recap/pets
wording) transcribed new per lion criterion.

Not verified (deferred by instruction): pty screen
capture vs upstream binary, byte-exact rendering
goldens, selftest run, login/dialogue flows, network
behavior of flipped areas.

## Long-tail round (2026-12-23 night, T7 continuation 2)

Transcription only per user hard rule (19:36 CST, 12h: no
online/network testing, no login/dialogue testing, no
debugging, no pty capture). Only `occx/lib/tui/` touched;
no git commit/push by this round.

Result: inventory stub 170 -> 0. 166 flipped to surface
(surface 770 -> 936), 4 misclassified
`chatwidget/realtime_tests/{lifecycle,transcripts,
speech_recovery,handoff_privacy}.rs` flipped to test
(test 589 -> 593). 5 new modules, 14,820 lines; lib/tui
now 51 .ml files, 34,761 lines incl. generated
inventory/app_event. All 170 were >450-line files
(~162k upstream lines), priority app > chatwidget > rest.

New modules (upstream files covered):
- codex_app_event_thread_session (4,895): app/* 55, incl.
  event_dispatch(+legacy), thread_routing, startup,
  session_lifecycle, config_persistence, agents_overview*,
  owned_transcript, background_requests, thread_events,
  sidebar*, side*, dots/*, input, reconnect, root_view.
- codex_chatwidget_realtime_plugins (2,573): chatwidget/* 31,
  incl. realtime, plugin_catalog, status_surfaces,
  user_messages, input_restore, plugins, streaming,
  interaction, protocol, settings, rate_limits.
- codex_bottom_pane_request_input (1,699): bottom_pane/* 18, incl.
  request_user_input/mod+render, mcp_server_elicitation,
  app_link_view, hooks_browser_view, chat_composer/*.
- codex_app_server_session_startup (2,713): top-level 25 +
  app_server_session{,.rs,/history,/models,/fs} 4, incl.
  lib.rs, dynamic_tools{,_mcp}, terminal_hyperlinks,
  debug_config, app_backtrack, multi_agents.
- codex_transcript_pets_recap (2,940): transcript_view 10,
  pets/recap/ui_tree 3 each, config_panel/dot/
  keymap_setup/terminal_capabilities 2 each,
  clipboard_copy, external_agent_config_migration,
  ide_context, markdown_render/math, pager_overlay, tui.

Method (same surface definition as prior rounds): per
upstream file, module doc, constants (319), enum variants
(222 enums; state machines), struct fields (367 structs),
function order (4,443; event-handling order), match-arm
order (3,337; dispatch order, uncapped for app/
chatwidget), AppEvent/KeyCode first-use order, UI wording
verbatim (3,029 strings, capped 56/file). Plus
hand-transcribed core semantics: app dispatch prelude +
offline gate + thread-queue ready/pop +
ignore_same_thread_resume + session presentation +
startup phases; chatwidget realtime phase machine +
bounds, title blink, marketplace labels/tabs, protocol/
streaming order; bottom request-user-input focus/submit
+ elicitation approval values; top JSON-RPC codes, fork
enums, lib.rs targets/timeouts.

Remaining long tail: no stub-registered files. Depth
still pending inside flipped areas (per surface
definition): async wiring/event-dispatch bodies,
app-server calls, ratatui Buffer painting, realtime
WebRTC, elicitation form execution. Named STUB markers
unchanged (5): app_event payload types/dispatch, MCP
elicitation required-fields form, history-cell
activity-group details, fuzzy-matcher scoring, full
unicode-width table.

ococ reuse (header-named, no dune dep per CONTRACT
section 6): mini/mini_live/mini_service scrollback+
footer+loop, tui_notty paint/events/OSC, tui_input
editor/grapheme kernel, tui_dialog picker, permission.ml
hybrid Once/Always/Reject interaction. Codex-surface
semantics/wording transcribed new per lion criterion.

Build: `dune build -j 2 occx/lib/tui/` could NOT run
this round: OCaml/dune toolchain absent from this
machine (apt layer gone, ~/workspace/lion-relay/opam-root
missing; installing would need network, barred by the
hard rule). Substitute sanity: scripted bracket/string/
comment balance + duplicate-module check over the 5 new
files, all clean; generated code uses only string-list
literals (escapes only \" and \\). Parent/integrator
should run the dune build where the toolchain exists.
Not verified (deferred by instruction): pty capture,
byte-exact goldens, selftest run, login/dialogue flows.

## Surface-depth round 3 (2026-12-23 night, T7 continuation 3)

Transcription only per user hard rule (until 2026-12-24
07:36 CST: no online/network testing, no login/dialogue
testing, no debugging, no pty capture). Only
`occx/lib/tui/` touched; no git commit/push by this round.
Build sanity: `dune build -j 2 occx/lib/tui/` passes clean
(toolchain present this round; one syntax fix: empty
event-sequence lists in codex_chatwidget_event_flow).

Result: 8 new modules, 4,994 lines; lib/tui now 59 .ml
files, 39,755 lines. All 5 named STUB markers eliminated
(`STUB:` count 5 -> 0; headers in codex_app_event /
codex_approval / codex_history_cell / codex_picker /
codex_text now point at the depth modules). Inventory
unchanged (936 surface / 593 test / 0 stub).

New modules (task area -> semantics):
- codex_app_event_payload (1,102): async wiring — all 391
  AppEvent variants with verbatim payload specs (unit /
  tuple types / struct fields) + 682 dispatch arms
  (file:handler_fn -> variant, source order) from
  app/event_dispatch.rs + legacy.rs.
- codex_chatwidget_event_flow (~595): chatwidget event-flow
  order — fn/enum/match-arm order + event-variant
  first-use sequences for chatwidget.rs, protocol (105
  sequence entries), interaction, input_flow,
  input_submission, streaming, notifications,
  protocol_requests.
- codex_buffer (~330, hand): Buffer/cell model +
  diff_buffers 1:1 from custom_terminal.rs (VS16 pair
  repaint, clear-to-end tail rules, wide-overwrite exposed
  blanks, ForcedWidth shrink, bullet swap, last-nonblank
  filter) over ratatui diff_iter substrate (Skip /
  AlwaysUpdate / multi-width invalidation).
- codex_history_display (1,417): history_cell/* per-cell
  display fns/enums/structs/verbatim display strings +
  activity_groups/activity_presentation/dynamic_activity.
- codex_realtime_voice (340): realtime.rs + realtime/*
  + realtime_navigation + bottom_pane/voice_strip —
  bounds consts, phase/end/origin enums, UI-state
  structs, fn/transition order, wording.
- codex_elicitation_form (310): mcp_server_elicitation
  required-fields form — consts (approval field/values,
  F6 decline, placeholders, limits), field/answer structs,
  response modes, fn/key order, wording; approval values
  mapped to hybrid Once/Always/Reject gate.
- codex_fuzzy_match (~170, hand): utils/fuzzy-match 1:1
  exact weights — window score, -100 prefix bonus, empty
  needle i32::MAX, lowered->original index mapping,
  fold_char (İ expansion, ſ/Σ/ς folds, ß unexpanded).
- codex_unicode_width (763): full table generated from
  local Unicode data (121 wide + 359 zero-width + 179
  ambiguous ranges, binary-search lookup) + width.rs
  semantics (AmbiguousWidth widens excl. U+2500..259F,
  FF9E/FF9F +1, physical_row_count).

ococ reuse (header-named, no dune dep per CONTRACT
section 6): mini/mini_live/mini_service scrollback+
footer+loop, tui_notty paint/events/OSC, tui_input
editor/grapheme kernel, tui_message markdown/diff
kernel, tui_dialog picker, tui_util width engine,
permission.ml hybrid Once/Always/Reject interaction.
Codex-surface semantics/wording transcribed new.

Remaining long tail (depth, not stub-registered):
dispatch handler bodies (async wiring execution),
diff_iter substrate byte-exactness vs ratatui, grapheme
clustering in set_stringn (codepoints only), emoji/ZWJ
sequence width rules vs unicode_width crate, full nucleo
fold table in fuzzy_match, realtime WebRTC/audio
transport, elicitation form execution/validation bodies,
history-cell styled painting bodies. Not verified
(deferred by instruction): pty capture, byte-exact
goldens, selftest run, login/dialogue flows.

## Handler-body round 4 (2026-12-23 night, T7 continuation 4)

Transcription only per user hard rule (until 2026-12-24
07:36 CST: no online/network testing, no login/dialogue
testing, no debugging, no pty capture). Only
`occx/lib/tui/` touched; no git commit/push by this round.
Build sanity: `dune build -j 2 occx/lib/tui/` passes clean
first try. No tests run.

Result: 6 new modules, 6,113 lines; lib/tui now 65 .ml
files, 45,868 lines. All 8 remaining-long-tail items from
round 3 addressed:

- codex_app_event_dispatch (2,023): dispatch handler bodies
  -- 14 handler fns + 382 match-arm bodies from
  app/event_dispatch.rs + legacy.rs, per body the ordered
  cond/effect/text sequence (decisions + early returns,
  send/send_when_ready/submit_op/spawn/await async wiring
  order, verbatim wording); Dispatch Done/Legacy +
  SHUTDOWN_FIRST_EXIT_TIMEOUT=2s semantics in header.
- codex_history_paint (745): history-cell styled painting
  bodies -- 111 paint fns across history_cell/*.rs
  (non-test), ordered verbatim Span/Line/style/prefix/
  set_string lines.
- codex_buffer_grapheme_diff (820): diff_iter substrate exact
  (to_skip continuation skip + invalidated forced repaint,
  codex Skip/AlwaysUpdate/ForcedWidth extensions),
  grapheme clustering in set_stringn (whole-cluster symbol,
  zero-width cluster skipped, covered cells reset),
  set_spans, emoji/ZWJ sequence width (ZWJ pictographic,
  RI pair/lone, keycap, VS16/VS15, skin-tone, tag flag)
  over codex_unicode_width char widths + FF9E/FF9F.
- codex_nucleo_fold (1,527): nucleo fold full table --
  1,426 simple-fold pairs generated from local Unicode
  15.0.0 data (multi-char full folds = identity, ß/ligatures
  unexpanded), fold_char with U+0130 expansion, matcher
  over full fold with codex_fuzzy_match exact scoring.
- codex_elicitation_exec (577, hand): elicitation form
  execution/validation bodies -- approval option
  construction (verbatim labels/descriptions/order),
  parse_field shapes, numeric_answer (i64/u64/JSON number,
  min/max, verbatim errors), reset/save-draft committed
  rules, field_value, required_unanswered_count,
  submit_answers decision+persist mapping, dismiss/
  go_next_or_submit, placeholders, footer tips, option
  rows, display-param formatting (limit 3, 60 graphemes).
- codex_realtime_transport (421, hand): realtime WebRTC/
  audio transport semantic surface -- toggle/start/offer/
  accept/activate/connected/stop/stop-submitted decision
  order + verbatim wording, attempt guards, bounds,
  audio-meter segments (floor 512/full 8192/5), transcript
  caps, transport crate handle/client/protocol API surface
  as driven by the TUI. Media IO itself is the
  codex-realtime-webrtc crate track, not TUI.

ococ reuse (header-named, no dune dep per CONTRACT
section 6): codex_buffer_grapheme_diff carries lib/tui_util.ml
UAX #29 grapheme engine verbatim (in_ranges + extend/
spacing-mark/prepend/extended-pictographic tables,
is_control, virama, jamo, graphemes GB1-GB13, ~660 of its
820 lines = moved engine); elicitation approval values map
onto permission.ml hybrid Once/Always/Reject; mini/
mini_live scrollback+footer+loop, tui_notty paint,
tui_message markdown/diff kernel, tui_dialog picker,
tui_input editor, ai_speech shape are wiring targets.
New-written (codex surface per lion criterion): dispatch
bodies, history painting, elicitation execution, realtime
decisions, nucleo table, emoji-width/set_stringn/diff_iter
deltas. Estimate: ~11% moved ococ engine lines, ~89%
codex-surface transcription (generated sequences/tables
included).

Remaining long tail (depth, not stub-registered): actual
async execution of dispatch arms (app-server calls),
ratatui painting execution vs Buffer goldens, WebRTC media
IO (realtime-webrtc crate), elicitation overlay rendering
execution, nucleo fold vs crate table byte-diff (Unicode
version skew), grapheme/width vs unicode-segmentation/
unicode_width crate goldens. Not verified (deferred by
instruction): pty capture, byte-exact goldens, selftest
run, login/dialogue flows, network/audio behavior.

## Corner-semantics round 5 (2026-12-23 night, T7 continuation 5)

Transcription only per user hard rule (until 2026-12-24
07:36 CST: no online/network testing, no login/dialogue
testing, no debugging, no pty capture). Only
`occx/lib/tui/` touched; no git commit/push by this round.
Build sanity: `dune build -j 2 occx/lib/tui/` passes
clean (run with `--build-dir /tmp/occx-t7-build` because
the shared `_build` lock was held by another track;
same target, -j 2). No tests run.

Result: 6 new modules, 3,095 lines; lib/tui now 71 .ml
files, 52,058 lines. No new STUB markers (0 in the new
modules; named STUB count stays 0). Inventory unchanged
(936 surface / 593 test / 0 stub) -- this round deepens
already-surface areas at their corners.

New modules (task area -> semantics):
- codex_width_line_truncation (435): grapheme/width precision
  -- width.rs widens (first-char, box/block exclusion,
  display_width=1 gate), measure/line_width, exact
  physical_row_count (promoted vs narrow-first-char
  cluster straddle: ｶﾞ/क्ष no gap, wide/promoted gap),
  usable_content_width strict-positive; line_truncation
  per-grapheme span_width (lam-alef), truncate spans
  (zero-width spans kept, wide grapheme dropped whole),
  ellipsis style inheritance, document/filename/middle
  labels; live_wrap RowBuilder (buffered fit, indivisible
  grapheme row, boundary empty explicit row, set_width
  rewrap, drain_commit_ready) + take_prefix_by_width.
- codex_markdown_table_diff_render (514): table_detect
  (escaped pipes, outer-pipe rule, delimiter segment,
  fence tracker incl. blockquoted close rules, 4-space/
  tab indent), DecodedTextMerge, task-list marker
  rewrite (ordered numbering kept), UniformList
  separator removal, web-link hide rule; diff
  compact_change_label byte budgets (72/160/40, char
  boundaries), display_path_for, add/remove counts
  (unparsable = 0,0), background resolution
  (ANSI-16 none, scope RGB override, terminal-default
  disables one side).
- codex_picker_scroll_theme_status (546): scroll_state
  (wheel 3 rows, scroll_offset clamps, wrap vs page
  clamp, ensure_visible resets), picker_rows geometry
  (+2 height, 24-cell description floor, layout
  insets), theme preview rows/centered_offset/subtitle
  fit rule/effective-name+initial index, status_line
  height/wrap budget (non-whitespace cells, lookahead
  row, cache height max 4), picker_items ordering
  (alias keeps first position), rate-limit preview
  copy prefixes, title separators/all-or-nothing parse,
  sanitize_terminal_title (240 cap, pending-space rule,
  bidi ranges, cloud VS16 exception, ASCII spinner map).
- codex_composer_completion_paste (652): completion_target
  full @/$ arbitration (separator affinity, bound vs
  editable atomic ranges, cross-sigil rules, allow-empty
  early return + fallthrough), dollar_query_kind
  (env-var/definite/ambiguous shell), mention_codec
  terminators, DismissedToken occurrence identity,
  paste classification (blockquote continuation before
  collapse, >1000 collapse, 2..=1000 image gate,
  placeholder suffix numbering), shell '!' sync rules,
  paste-window/typing-preview holds.
- codex_slash_prompt_args (561): shlex split/quote,
  parse_slash_name + element clipping, settings table,
  named-argument parse with verbatim errors (duplicate,
  boolean pair, missing/extra value, unknown), argument
  choices/popup matches+rows+empty messages, restricted
  gating, key actions, option_names, MCP environment
  parse + hidden-login/collapsed blocks.
- codex_keymap_conflict_validation (387): validate_unique/
  shadow/reserved/approval-overlay with verbatim errors,
  normalized Ctrl+5=Ctrl+] (reserved uses raw parts),
  MAIN_RESERVED_BINDINGS, special guards in order
  (vim digits, consent ASCII, Ctrl+Space scroll,
  printable, Ctrl-Z, AltGr, agents backspace), side-
  toggle legacy Ctrl+7, full pass-order + allowed-
  overlap inventory.

ococ reuse (header-named, no dune dep per CONTRACT
section 6): grapheme/emoji width via Codex_buffer_grapheme_diff
(carries ococ lib/tui_util.ml UAX #29 engine), width
table Codex_unicode_width; tui_dialog picker,
tui_input editor/paste folding, tui_message markdown/
diff kernel, tui_keybind structure are wiring targets.
New-written (codex surface per lion criterion): all
corner policy above; shlex reimplemented pure (no ococ
counterpart, Rust crate semantics). Estimate: ~0 lines
moved this round (engine reuse is by reference to
already-carried modules), 100% codex-surface
transcription.

Remaining long tail (depth, not stub-registered):
named-setting target probe scan (named.rs used/pending
walk) and MCP server target range walk are transcribed
at guard/parse level, not the full cursor walk;
calculate_add_remove parse validity is a hunk-shape
approximation of diffy; title sanitize whitespace set
is the White_Space table, char::is_whitespace exactness
pinned for oracle round; ratatui painting execution,
async wiring, pty/byte-exact goldens, selftest run,
login/dialogue flows -- all deferred by instruction.

## Feedback/guardian round 6 (2026-12-23 night, T7 continuation 6)

Transcription only per user hard rule (until 2026-12-24
07:36 CST: no online/network testing, no login/dialogue
testing, no debugging, no pty capture). Only
`occx/lib/tui/` touched; no git commit/push by this round.
Build sanity: `dune build -j 2 occx/lib/tui/` passes clean
(one fix: shlex_try_quote returns result, not option).
No tests run. Inventory unchanged (936 surface / 593
test / 0 stub); this round deepens feedback + guardian
presentation and closes round 5's two cursor walks.

Result: 3 new modules, 1,989 lines; lib/tui now 74 .ml
files, 50,952 lines.

New modules (task area -> semantics):
- codex_feedback_archive (781): feedback archive TUI
  presentation -- selection popup (5 categories, order/
  wording, OpenFeedbackConsent), consent disclosure
  header (attachment list order incl. doctor report/
  apps-tools/directory caches/guardian message board/
  windows sandbox log/rollout/auto-review rollouts/
  connectivity diagnostics, can_save ZIP wording,
  Yes keeps share / No drops share), note form (titles/
  placeholders, employee/external/disabled disclosure,
  hyperlink targets, Ctrl+S save gate, PageUp/Down
  disclosure scroll, Esc cancel, Enter paste-burst/
  modified/upload-enabled + share-only-on-Press rules,
  trimmed reason, geometry: 4-row disclosure-only,
  input clamp 1..8+1, footer reserve, hint short-label
  fallback), cloud consent (paged disclosure unlock
  state machine, resize note, choices geometry),
  success cell (audience x category issue URL, Sentry
  vs GitHub vs thread-id bodies, cloud Feedback ID
  rule), open gates (Remote/Cloud disabled, cloud no
  thread, can_save=Embedded only), submit guards
  (LocalZip remote info, consent/thread/enabled match
  error), build_feedback_params (extra_log_files,
  tags, include_logs), share-target eligibility,
  delivery staging (1 MiB client-log tail, staging dir,
  omission note append, partial tui-log removal for
  LocalZip), ZIP save naming/errors, archive shape
  (report.json/attachments/<NNNN>/<basename>/manifest
  order, basename fallback, required vs optional
  append/drop decisions, count/byte limits verbatim
  errors, images-omitted note), guardian failures
  attachment (auto-review-failures.jsonl), receipt
  cells + cloud flush gate + receipt routing.
- codex_guardian_transcript (677): guardian transcript
  cell rendering -- PendingGuardianReviewStatus
  aggregation (1 = detail/1 line, many = 3 bullets +
  "+N more"/4 lines, header count, is_guardian_review
  header-text test), action_summary (WriteStdin debug-
  quoted 80-grapheme stdin, execve shlex join fallback,
  patch/network/MCP/permission wording),
  guardian_command argv extraction, approval decision
  cells exact span/style model for all 7 decisions x
  command/network subjects x User/Guardian actors
  (supersedes approximate guardian lines in
  codex_history_cell_variants), guardian denied/timed-out
  patch/action cells, review status accent line,
  on_guardian_assessment full effect order (footer
  ownership, terminal finish/restore, Approved silent,
  TimedOut/Denied cells, denial recorded before cell,
  Aborted footer-only), recent-denials ring (10, dedup,
  newest first, take), notification status mapping +
  localization error, clear/streaming gates.
- codex_slash_argument_walk (531): remaining long tail --
  named.rs probe scan full walk (token/editable-end
  quote rejection, probe word-count guard, Mcp login
  subcommand removal, tail/terminator bounds, used/
  pending/positional two-sided scan, Title/Statusline
  --clear, value_target occupied/own-use, Model
  --speed tiers, option_names boolean pairs) and
  mcp.rs server target full range walk (hidden-login
  collapsed detection, trailing partial --environment
  scan, option-before-name + "--" separator, line
  clamp, shell-quoted prefix join/quote-strip, atomic
  overlap collapsed), over slash_command_settings
  tables. Closes round 5's named/MCP walk remainder.

ococ reuse (header-named, no dune dep per CONTRACT
section 6): tui_dialog picker + tui_input editor +
permission.ml hybrid confirm shape for feedback forms;
mini/mini_live scrollback + tui_message cell shape for
guardian cells; grapheme truncation via
Codex_buffer_grapheme_diff (ococ tui_util UAX #29 engine);
shlex via Codex_slash_prompt_args; paste-burst via
Codex_paste_burst. New-written (codex surface per lion
criterion): all feedback/guardian wording, gating,
aggregation, archive presentation, cursor walks.
Estimate: 0 lines moved, 100% codex-surface
transcription over already-carried engines.

Remaining long tail (depth, not stub-registered):
ratatui painting execution of the note/cloud views
(geometry transcribed, Buffer goldens deferred),
word-wrap of disclosure paragraphs (wrap engine is
Codex_text/Codex_width_line_truncation), unicode
char::is_whitespace in mcp.rs approximated ASCII,
feedback upload/save RPC execution + ZIP writing
(app-server/feedback crate tracks), guardian review
execution itself (core track), pty/byte-exact goldens,
selftest run, login/dialogue flows -- deferred by
instruction.

## Unicode CONTEXTO round 7 (2026-12-23 night, T7 continuation 7)

Transcription only per user hard rule (until 2026-12-24
07:36 CST: no online/network testing, no login/dialogue
testing, no debugging, no pty capture). Only
`occx/lib/tui/` touched; no git commit/push by this round.
Build sanity: `dune build -j 2 occx/lib/tui/` passes clean.
No tests run. Inventory unchanged (936 surface / 593
test / 0 stub); this round transcribes the Unicode
contextual-joining substrate under width/cursor/bidi.

Result: 2 new modules, 2,534 lines; lib/tui now 76 .ml
files, 53,486 lines.

New modules (task area -> semantics):
- codex_unicode_context (1,473): CONTEXTJ/CONTEXTO +
  Joining_Type + bidi classes. Generated tables from
  local UCD 15.1.0: Joining_Type (506 merged ranges,
  default Non_Joining; ZWJ=Join_causing vs ZWNJ=
  Join_non asymmetry), Bidi_Class (1,530 ranges + the
  @missing RTL-block defaults R/AL/ET/L), BidiMirroring
  pairs (428), Scripts Greek/Hebrew/Hiragana/Katakana/
  Han/Arabic, ccc=Virama ranges. Evaluation: RFC 5892
  Appendix A contextual rules A.1-A.8 (ZWNJ virama /
  (L|D) T* ZWNJ T* (R|D) regexp over transparent
  skipping, ZWJ virama-only, middle-dot between 'l's,
  Greek numeral, Hebrew geresh, Katakana dot script
  presence, Arabic-Indic digit set exclusion both
  ways) + label_contextual_ok; cursive joining
  (pair_joins, isolated/initial/medial/final/transparent
  forms skipping T, deletion_changes_joining for
  ZWNJ/ZWJ/bridge letters, joined-vs-per-grapheme width
  pair for lam-alef); bidi consumers verbatim
  (contains_rtl_or_arabic_number, get_base_direction
  Ltr/Rtl/Mixed, Level 0..125 raise-fails, reorder_visual
  UAX #9 L2, disguising-zero-width guard where CONTEXTJ
  BN passes, shell-operator + resolve gate); visual
  projection (per-grapheme level, zero-width skip,
  RTL mirroring of first cp keeping cluster tail,
  per-cell logical byte offsets) and cursor walking
  (logical index <-> visual column, visual step landing
  on logically-previous grapheme in RTL runs, grapheme
  boundaries never splitting CONTEXTJ from its base,
  textarea position_at_display_col straddle rule +
  display_col_of_pos via ambiguous measure).
- codex_grapheme_emoji_sequence (1,061): grapheme/emoji
  sequence corners. Generated UCD 15.1 tables:
  GraphemeBreakProperty (1,371 ranges), Indic_Conjunct_
  Break (201), emoji-data properties (Emoji 151 /
  Presentation 81 / Modifier 1 / Modifier_Base 40 /
  Component 10 / Extended_Pictographic 78 merged
  ranges), variation-sequence bases (371). Evaluation:
  UAX #29 GB1-GB13 break_before with rule names incl.
  exact GB9c InCB conjunct scan (replacing carried
  virama-list approximation) and GB11/GB12-13, exact
  graphemes + engine-delta vs Codex_buffer_grapheme_diff;
  emoji sequence classification (keycap, RI pair/lone,
  subdivision flag vs orphan tags, modifier vs orphan
  skin tone, ZWJ emoji vs non-emoji, VS16/VS15,
  presentation vs text-default) and sequence width
  corners (keycap 2 without VS16, lone RI 2, orphan
  tags per-cp sum, non-emoji ZWJ per-cp sum, VS16
  forcing only on pictographic/variation bases) +
  display_width_exact with FF9E/FF9F bump and width
  delta; cursor walking over exact clusters
  (delete backward/forward whole-cluster ranges,
  move_by_clusters clamped, byte_at_column wide-
  trailing-cell maps to cluster start, column_of_byte,
  truncate_to_cells keeping zero-width tails with base).

ococ reuse (header-named, no dune dep per CONTRACT
section 6): grapheme engine + display_width are
Codex_buffer_grapheme_diff (ococ lib/tui_util.ml UAX #29 carried
verbatim; tui_input editor, mini/notty paint at wiring),
per-codepoint width Codex_unicode_width, ambiguous
measure Codex_width_line_truncation, codepoints/encode_cp
Codex_fuzzy_match, in_ranges carried engine helper.
New-written: joining/bidi/contextual/emoji tables and
all evaluation (codex surface per lion criterion;
upstream has no CONTEXTJ/CONTEXTO consumer -- these
classes are transcribed because width/cursor/bidi
behaviour observes them). Estimate: 0 lines moved.

Remaining long tail (depth, not stub-registered):
full UAX #9 paragraph level resolution (X/W/N/I rules
behind ParagraphBidiInfo::new; this round has classes,
base direction, L2 reorder, guards, projection --
levels are an input), URL/literal masking + colour-
prose checks inside resolve_paragraphs (source model),
UCD version delta vs unicode-bidi 0.3.18 / unicode-
width 0.2.1 / segmentation 1.12 tables (pinned 15.1),
emoji ZWJ sequence validity list (emoji-zwj-sequences
RGI set; classification here is structural), ratatui
painting execution, pty/byte-exact goldens, selftest
run, login/dialogue flows -- deferred by instruction.

## Bidi-paragraph / RGI-emoji round 8 (2026-12-23 night, T7 continuation 8)

Transcription only per user hard rule (until 2026-12-24
07:36 CST: no online/network testing, no login/dialogue
testing, no debugging, no pty capture). Only
`occx/lib/tui/` touched; no git commit/push by this round.
Build sanity: `dune build -j 2 occx/lib/tui/` passes clean
(run with `--build-dir /tmp/occx-t7-build8` because the
shared `_build` lock was held by another track; same
target, -j 2). No tests run. Inventory unchanged (936
surface / 593 test / 0 stub); this round closes round 7's
two named remainders: full UAX #9 paragraph level
resolution and the emoji RGI/ZWJ validity list.

Result: 2 new modules, 6,264 lines (hand-written ~1,144,
mechanically generated tables ~5,120); lib/tui now 78 .ml
files, 59,750 lines.

New modules (task area -> semantics):
- codex_bidi_paragraph (929; hand 799 + generated
  BidiBrackets table 130): unicode-bidi 0.3.18 surface as
  consumed by terminal_hyperlinks/bidi.rs
  (ParagraphBidiInfo::new levels per byte + reorder_visual
  + Level ltr/rtl/raise), markdown_render
  (get_base_direction, round 7) and text_formatting
  (bidi_class). UAX #9 (Unicode 15.1) in full: P1
  paragraph splitting (BidiInfo::new shape, separator
  belongs to the paragraph it ends, no trailing empty
  paragraph), P2 first-strong scan skipping isolate
  contents (distinct from get_base_direction's Mixed
  scan) / P3 default, X1 status stack (max level 125,
  overflow isolate/embedding + valid isolate counters),
  X2-X5 embeddings/overrides, X5a/X5b isolates, X5c FSI
  direction by P2/P3 on its contents, X6 override
  application, X6a PDI (overflow/unmatched/matched,
  embedding reset), X7 PDF, X8 B reset, X9 removal of
  RLE/LRE/RLO/LRO/PDF/BN, X10/BD13 isolating run
  sequences with sos/eos (incl. unmatched-initiator eos
  rule), W1-W7, N0 bracket pairs via BD16 (63-opener
  stack, canonical-equivalent brackets U+2329/3008 and
  U+232A/3009, opener-order processing, NSM followers of
  changed brackets, EN/AN as R), N1/N2 neutrals
  (initiators/PDI neutral for N but level-fixed by X),
  I1/I2 implicit levels, L1 reset (S/B and preceding or
  trailing WS) per paragraph and per line
  (reorder_line), L2 visual order (round-7
  reorder_visual), L4 mirroring projection with
  drop_removed option, and bidi.rs's resolve shape
  (force-LTR base for '&', heading bytes filled LTR).
  X9-removed characters have no level in UAX #9
  (BidiTest 'x'); byte-level convention pinned in code:
  initiators/BN take the embedding level in effect
  before them, PDF/PDI the level after their pop.
- codex_emoji_rgi (5,335; hand ~345 + generated ~4,990):
  emojis 0.9.1 surface as consumed by dot/reactions.rs
  (get/iter/skin_tones/name) and dot/typing.rs (get
  validity gate). Tables mechanically extracted from
  local UCD 15.1.0 emoji data: emoji-test.txt
  fully-qualified RGI set (3,773 sequences, CLDR order,
  CLDR name, 10 groups / 101 subgroups) + sorted index
  for exact get, minimally-qualified (1,009),
  unqualified (243), component (9); emoji-sequences.txt
  Basic_Emoji (1,386), keycap (12), RGI flag (258), RGI
  tag (3), RGI modifier (655, ranges expanded);
  emoji-zwj-sequences.txt RGI ZWJ sequences (1,468).
  Generator consistency check: RGI set is exactly the
  union of the sequence-type sets minus the 9
  components. Evaluation: get/is_rgi exact lookup,
  iter() CLDR order, qualification status
  (fully/minimally/unqualified/component),
  qualify() VS16-insertion to RGI form (ED-18a
  relationship), per-type membership, ZWJ components
  split + status (RGI / qualifiable / structural-only /
  not-emoji) with width fallback to per-component sum
  for non-RGI combinations, skin_tone_variants
  (same-tone on every modifier base, RGI-filtered;
  mixed tones are separate iter() entries),
  without_skin_tones, longest-RGI-prefix scan and
  scan_rgi segmentation over exact graphemes, rgi_width.

ococ reuse (header-named, no dune dep per CONTRACT
section 6): ococ lib has no bidi engine and no emoji
table (tui_util/tui_input/mini/tui_notty carry grapheme,
editor, paint only), so both algorithms are new-written;
they reuse Codex_unicode_context bidi_class/mirroring/
reorder_visual/level helpers and
Codex_grapheme_emoji_sequence properties/sequence width
(both over the ococ lib/tui_util.ml UAX #29 engine
carried verbatim in Codex_buffer_grapheme_diff) and
Codex_fuzzy_match codepoints/encode_cp. Estimate: 0
lines moved this round.

Remaining long tail (depth, not stub-registered):
X9-removed byte-level convention and L1-in-paragraph
behaviour vs unicode-bidi 0.3.18 crate goldens (BidiTest
x positions; pinned choices in module header), UCD
version delta (tables pinned 15.1; unicode-bidi 0.3.18 /
emojis 0.9.1 carry newer data -- newer RGI sequences
absent, shortcodes from emojis crate have no local UCD
source), URL/literal masking + colour-prose checks inside
resolve_paragraphs (source model, round 7), ratatui
painting execution, pty/byte-exact goldens, selftest run,
login/dialogue flows -- deferred by instruction.

## Masking / painting / UCD-delta round 9 (2026-12-23 night, T7 continuation 9)

Transcription only per user hard rule (until 2026-12-24
07:36 CST: no online/network testing, no login/dialogue
testing, no debugging, no pty capture). Only
`occx/lib/tui/` touched; no git commit/push by this round.
Build sanity: `dune build -j 2 --build-dir
/tmp/occx-r9-tui occx/lib/tui` passes clean (stale T7
build dirs in /tmp removed first; /tmp tmpfs was full).
No tests run. Inventory unchanged (936 surface / 593
test / 0 stub); this round closes round 8's named
remainders: resolve_paragraphs masking/colour checks,
ratatui painting execution, X9/L1 conventions, and the
UCD version-delta registry.

Result: 3 new modules, 2,178 lines (hand-written ~1,955,
mechanically generated Alphabetic/numeric tables 223);
lib/tui now 81 .ml files, 61,928 lines.

New modules (task area -> semantics):
- codex_bidi_masking (1,006): terminal_hyperlinks/bidi.rs
  resolve_paragraphs in full + terminal_hyperlinks.rs
  web_link_ranges/web_destination/sanitized_destination/
  trailing_url_end. Paragraph grouping by shared source
  text identity (Arc::ptr_eq model), RTL-table grid
  branch (level-1 grid, cell levels nested +2, trimmed
  fragment skip, raise-overflow abandons paragraph),
  gate in upstream order (message, code/table/
  code_source, shell operators, RTL-or-Arabic-number,
  disguising zero-width NSM/BN exception), URL masking
  to 'a' per byte (offsets preserved, strong-L token;
  token trim: leading punctuation set, trailing closer
  balances, '?' rule; destination: 8KiB cap, control
  strip, http/https + host shape -- WHATWG Url::parse
  approximated, registered below), heading slice
  (suppressed under labelled_body), body '&' skip,
  colour-prose checks (check_colors on masked body,
  labelled-body colour skip, per-word NSM/alphanumeric
  check over generated UCD 15.1 Alphabetic + Nd/Nl/No
  tables, literal ranges must be complete #hex colours
  of length 3/4/6/8 between RTL-prose runs with space
  boundaries and attached trailing punctuation folded
  into the mask, tail rtl_prose), '&'-in-source forced
  LTR base, heading bytes filled LTR, levels written to
  every group line; skip reasons named per continue.
  Plus project() colour row guards (first-literal '#',
  wrap-boundary space rule, first-body-cell comment
  preservation) and push_styled_content/push_link_range
  merging.
- codex_paint_exec (591): custom_terminal.rs painting
  execution. draw() state machine 1:1 (OSC 8 close
  before move on destination change, MoveTo unless
  last_pos=(x-1,y), wide cell resets last_pos,
  ModifierDiff then single SetColors fg+bg together,
  colour-disabled suppression, OSC 8 open, one Print
  per Put with no symbol coalescing, ClearToEnd reset
  + UntilNewLine, final close + unconditional fg/bg/
  attribute reset even when empty), ModifierDiff::queue
  exact order (removed then added, SGR22 intensity
  re-add; HIDDEN has no arm upstream -- registered),
  osc8_hyperlink_parts packing, crossterm byte
  rendering of every command, flush order (ClearToEnd
  row order before sorted Puts), last-Put cursor
  bookkeeping, draw_with_size frame plan (resize,
  render, image deletion, diff, conditional hide,
  flush, image move/redraw after text, cursor
  style/position/show or hide+IME anchor, swap before
  single backend flush), image redraw trigger,
  swap/invalidate/mark-AlwaysUpdate/resize buffer
  lifecycle, clear family byte shapes, style-merge run
  accounting.
- codex_ucd_delta (581): UCD version-difference
  semantics. Crate pins from Cargo.toml/lock
  (unicode-bidi 0.3.18, emojis 0.9.1, unicode-width
  0.2.1+0.1.14, unicode-segmentation 1.12.0,
  unicode-linebreak 0.1.5, icu_properties 2.2.0,
  ratatui 0.30.2) with crate Unicode versions honestly
  None (not vendored, network banned, never guessed);
  table-pin inventory (8 generated tables, source
  files, 15.1.0/15.0.0 pins); delta registry by kind
  (new codepoint defaults, property change, new RGI,
  shortcode, requalification, width-rule change) with
  pinned vs crate behaviour and locally_decidable=false
  throughout; newer-emoji surface as honest absence
  (Absent_at_pin refuses to distinguish non-emoji from
  newer RGI, typing gate rejects newer payloads,
  shortcodes empty, picker search-value construction
  transcribed with empty alias tail, iter CLDR-order
  delta); upgrade path with gates (regenerate, diff,
  classify, re-pin, oracle validation) and generic
  range_diff/sequence_set_diff machinery; X9-removed
  convention formalised (initiators before push, PDF/
  PDI after pop, BN current embedding, B paragraph;
  byte-expansion invariant checker; display treatment)
  and L1-in-paragraph convention (paragraph L1 yes,
  per-row L1 no in bidi.rs; contiguous-WS scan with
  skip_removed alternative modelled; idempotence and
  per-line delta functions); convention registry naming
  the golden that decides each pinned choice.

ococ reuse (header-named, no dune dep per CONTRACT
section 6): ococ lib has no bidi/masking/emoji-table
engine; mini/mini_live + tui_notty are the paint engine
at wiring, tui_util grapheme engine carried in
Codex_buffer_grapheme_diff. Reused: Codex_unicode_context
classes/guards/levels, Codex_bidi_paragraph levels +
removed flags, Codex_emoji_rgi get/counts,
Codex_buffer cells/diff, Codex_terminal escape
constants, Codex_fuzzy_match codepoints. Estimate: 0
lines moved this round.

Remaining long tail (depth, not stub-registered):
crate-data goldens for X9/L1 conventions and UCD delta
(needs crate sources / post-hard-rule oracle runs;
conventions and deciding goldens registered in
codex_ucd_delta), newer RGI sequences + GitHub
shortcodes (no local source, registered not invented),
WHATWG Url::parse exactness inside web_destination
(config-track surface), Modifier::HIDDEN painting
(upstream ModifierDiff has no arm), synchronized-output
frame wrapping in tui.rs loop, pty/byte-exact goldens,
selftest run, login/dialogue flows -- deferred by
instruction.

## Long-tail semantics round 10 (2026-12-23 night, T7 continuation 10)

Transcription only per user hard rule (until 2026-12-24
07:36 CST: no online/network testing, no login/dialogue
testing, no debugging, no pty capture). Only
`occx/lib/tui/` touched; no git commit/push by this round.
Build sanity: `dune build -j 2 occx/lib/tui` passes clean
(default `_build`; /tmp tmpfs was full with other tracks'
build dirs, left untouched). No tests run. Inventory
unchanged (936 surface / 593 test / 0 stub); this round
closes round 9's named remainders as far as local sources
allow: X9/L1 conventions + UCD delta, newer RGI/GitHub
shortcode registration, WHATWG Url::parse in
web_destination, Modifier::HIDDEN painting, and
synchronized-output frame wrapping.

Result: 4 new modules, 2,263 lines; codex_bidi_masking
web_destination now delegates to the WHATWG parser
(-45 net lines there); lib/tui now 85 .ml files, 64,146
lines.

New modules (task area -> semantics):
- codex_url_whatwg (1,271): url 2.5.9 Url::parse as
  consumed by terminal_hyperlinks.rs web_destination /
  markdown_destination / osc8_hyperlink /
  trusted_file_destination. WHATWG basic URL parser (no
  base): C0/space trim, tab/LF/CR removal, scheme state,
  special schemes + default ports, missing-slashes as
  validation error only ("http:example.com" accepts),
  backslash separators in special URLs, authority/
  userinfo (last '@' wins), host parsing (percent-decode,
  domain-to-ASCII subset, forbidden host/domain code
  points, empty-host failure, ends-in-a-number IPv4 with
  decimal/octal/hex parts + overflow rules, bracketed
  IPv6 with :: compression + IPv4 tail + canonical
  serializer), port state (empty none, >65535/non-digit
  failure, default elided), file state (empty/localhost
  host, drive letters), path dot-segment shortening incl.
  %2e spellings, cannot-be-a-base opaque paths,
  query/fragment/path/userinfo percent-encode sets,
  serialization, host_str/path accessors, ParseError
  classification with upstream Display wording, validation
  errors collected by name. web_destination gate exact:
  8 KiB cap + Cc strip, parse, http/https, host present,
  sanitized input returned unchanged. Registered delta:
  domain-to-ASCII implements label splitting (incl.
  U+3002/U+FF0E/U+FF61), ASCII/fullwidth folding,
  deviation code points kept, small ignored set,
  forbidden-domain rejection, length limits, xn--
  validation, RFC 3492 punycode; full UTS #46 mapping/
  NFC/RFC 5893/CONTEXTJ tables are the config track's
  codex_config_idna -- wiring to it is the integration
  step (no cross-library dune dep this round).
- codex_frame_sync (344): synchronized-output wrapping.
  DECSET 2026 alphabet, crossterm SynchronizedUpdate::
  sync_update pinned semantics (queue Begin, run closure,
  queue End even on closure error, flush, return closure
  value; Begin failure skips closure, End failure skips
  flush -- fork source not vendored, deciding golden
  registered), all 9 wrap sites with inside/outside work
  split (tui.rs draw/draw_with_resize_reflow/pet images/
  flush_history_before_draw deferred-only/paused-input
  KeepScreen, lib.rs policy switch, startup_draft::new,
  recap manual frame), unwrapped look-alikes
  (draw_with_size itself, clear_ambient_pet_image,
  enter/leave alt screen, plain history flush, clear
  family), uncounted nesting (inner End commits outer
  frame; reachable via draw->enter_alt_screen->flush and
  redraw_if_visible->draw), PTY completeness predicate
  (last marker is End, from daemon_startup/worktree_stack
  tests), recap frame prefix/suffix + drop recovery
  bytes, wrapped frame plan over round-9 frame_plan.
  Modifier::HIDDEN painting: no upstream setters in tree,
  ModifierDiff has no arm either direction (crossterm
  SGR 8/28 alphabet modelled, never emitted), draw()
  state still tracks the bit and the symbol prints
  visibly, only ClearToEnd/final Reset would clear a real
  SGR 8; diff_buffers interactions (equality includes
  modifier so HIDDEN toggle Puts, blank HIDDEN cell is
  nonblank for clear-tail, HIDDEN excluded from
  visible_on_blank), modifier algebra.
- codex_emoji_registry (323): newer RGI / GitHub
  shortcode registration without invention. reactions.rs
  CHOICES verbatim (supersedes Codex_analytics_backtrack_panels older
  list), picker construction in full (common list with
  current-reaction insert/remove rules, choice search
  values with " :{alias}:" tokens, items vs search_items
  with iter + skin_tones skip(1) and dedup-against-common
  only so tone variants can duplicate, initial selection
  only when unconfirmed, set_reaction), typing.rs gate
  (image emoji precedence, canonical as_str, heartbeat
  lifetimes 6/30/8). Shortcode registry contains only
  in-tree evidence: :thumbsup: and :+1: for U+1F44D from
  dot_tests.rs; ":sparkles: :tada:" fixture text and
  "rocket" name search explicitly not registered. Newer
  RGI: candidate classification (RGI at pin / known
  non-RGI / absent-may-be-newer), per-surface consequences,
  empty registration form an upgrade fills in.
- codex_bidi_conventions (325): X9/L1 convention
  semantics as checkable functions. BidiTest 'x'
  projection + levels-field parser + mismatch
  classification (removed-position-only = convention
  delta, visible = resolution delta), flip alternatives
  (initiators at pushed level, PDF at pre-pop, BN at
  paragraph level) with affected positions provably
  inside removed set, L1 decomposed into its three
  sub-rules (separators, preceding WS, trailing WS; WS
  is Bidi_WS only, scan stops at BN/initiator under the
  pin) with composition = round-9 l1_reset and
  skip-removed alternative delta, paragraph-vs-row L1
  (bidi.rs slices paragraph byte levels, never
  reorder_line), UCD-delta crate consumer inventory
  (unicode-bidi/emojis/width/segmentation/linebreak/icu
  APIs + upstream files + pinned tables) and observation/
  diff classification into delta kinds.

ococ reuse (header-named, no dune dep per CONTRACT
section 6): ococ lib has no URL parser, bidi engine or
emoji table; mini/mini_live + tui_notty are the paint
engine at wiring, permission the popup, tui_util the
grapheme engine under Codex_buffer_grapheme_diff. Reused:
Codex_fuzzy_match codepoints/encode_cp, Codex_buffer
cells/modifier bits, Codex_paint_exec draw/modifier_diff/
frame_plan, Codex_terminal sync constants,
Codex_emoji_rgi get/iter/skin_tone_variants/qualification,
Codex_ucd_delta registry/l1_reset/picker_search_value,
Codex_bidi_paragraph levels/removed, Codex_unicode_context
classes. Estimate: 0 lines moved this round.

Remaining long tail (depth, not stub-registered):
crate-data goldens for X9/L1 conventions, UCD delta and
sync_update error-path byte order (needs crate sources /
post-hard-rule oracle runs; alternatives and deciding
goldens registered), newer RGI sequences + full GitHub
shortcode list (no local source, registered not invented;
only thumbsup/+1 evidenced in-tree), full UTS #46
domain-to-ASCII wiring to config track's
codex_config_idna, pty/byte-exact goldens, selftest run,
login/dialogue flows -- deferred by instruction.

## Long-tail semantics round 11 (2026-12-23 night, T7 continuation 11)

Transcription only per user hard rule (until 2026-12-24
07:36 CST: no online/network testing, no login/dialogue
testing, no debugging, no pty capture). Only
`occx/lib/tui/` touched; no git commit/push by this round.
Build sanity: `dune build -j 2 occx/lib/tui` passes clean
(run with `--build-dir _build_t11_tui` + TMPDIR under the
repo because /tmp tmpfs was full with other tracks' build
dirs, left untouched; own build dirs removed after). No
tests run. Inventory unchanged (936 surface / 593 test /
0 stub); this round closes round 10's named remainders as
registration/wiring semantics: crate-data deciding goldens
(X9/L1, UCD delta, sync_update error-path byte order),
newer RGI + GitHub shortcode registration, UTS #46
domain-to-ASCII wiring to config idna, pty/byte-exact
golden registration, root-engine pipeline tui-side wiring.

Result: 4 new modules, 1,957 lines; lib/tui now 89 .ml
files, 66,103 lines.

New modules (task area -> semantics):
- codex_golden_registry (776): deciding-golden
  registration semantics. Capture sources (crate source
  data / oracle pty 0.164.0-alpha.9 / upstream insta
  snapshots / own-binary pty, never interchangeable),
  hard-rule gate (no capture decides before deadline),
  provenance record + completeness (oracle version,
  baseline 52baeae, surface, terminal size). X9 cases:
  six locally constructible probes (RLE/LRE/RLO/LRO/PDF/
  BN-nested; BN only distinguishes nested in an LRE
  embedding), pinned levels computed by the transcribed
  engine, alternative levels exact for initiators
  (least odd/even greater) and BN (paragraph level),
  constraint-only for PDF pre-pop, capture classifier
  (pin / alternative / visible-diff resolution delta),
  probe-distinguishes registration check. L1 cases:
  class-array probes (WS BN S, trailing WS BN, WS
  initiator S) with pinned contiguous-scan vs
  skip-removed expectations + classifier; L1 scope
  stays source-decided. UCD delta: one deciding case
  per round-9 registry entry, observation intake into
  registered delta kinds (never point-patched).
  sync_update error paths: four alternatives (pinned,
  End skipped on closure error, flush skipped, closure
  runs after Begin failure) x five injections, expected
  byte templates, byte-visibility honesty (flush order
  is not byte-visible, needs write-chunking trace ->
  Inconclusive), capture classifier, user-visible
  consequence per alternative (DECSET 2026 left set).
  pty/byte-exact classes from the upstream tree
  (1,670 .snap / 1,919 assert sites, VT100Backend,
  PtyCodex focus_palette, openpty unit tests, 5 suite
  snapshots; whole-frame byte fixtures are occx
  conformance, upstream byte assertions are targeted),
  normalization rules with forbidden list (never strip
  sync markers / collapse SGR / trim raw trailing
  spaces), capture-ready gate (provenance + last-marker
  End), CONTRACT three-way diff classification, full
  registry with unique ids and convention coverage.
- codex_emoji_registration (465): newer-RGI / GitHub
  shortcode registration without invention. Evidence
  taxonomy (upstream test at baseline / crate source /
  UCD emoji-test / oracle observation) with what each
  may register (UCD never shortcodes; a search hit
  never sequences), rejected-evidence list (sparkles/
  tada fixture, rocket CLDR-name match, recalled alias
  lists). Shortcode intake gates (hard-rule timing,
  alias shape from the " :alias:" token, ASCII, emoji
  at pin or sequence registered first, duplicate alias
  rejected so get_by_shortcode stays a function,
  idempotent re-registration); multiplicity/order from
  the evidenced thumbsup/+1 pair. Sequence intake
  (already-RGI and known-non-RGI rejections route to
  requalification records, CLDR name/group/order
  required -- iter interleaves, never appends,
  skin-tone variant weak-form plausibility only).
  Registry-as-data consumer flow (typing gate, search
  value tokens, CLDR-order iter insertion with
  missing-neighbour error), per-surface effects,
  upgrade audit against sequence_set_diff (added/
  removed/aliases all need intake), deciding cases,
  shipped-registry honesty predicate (2 aliases, 0
  newer).
- codex_idna_domain_ascii (372): UTS #46 wiring semantics.
  The two signatures (tui cps -> (ascii, parse_error);
  config url_domain_to_ascii string -> (ascii, unit))
  and the adapter: empty input -> Ok "" without calling
  config (preserves Empty_host / file Empty_host_value;
  bare wiring breaks file:/// and the http:// error
  kind), unit error -> Idna_error, nothing else
  normalised at the boundary; host pipeline order
  restated (percent-decode, strict UTF-8, domain-to-
  ASCII, empty-host, forbidden post-check, ends-in-
  number). Divergence registry subset vs full, subset
  outcomes computed by round-10 code: uppercase
  non-ASCII mapping and NFC composition (serialization
  only), leading combining mark / disallowed U+FFFD /
  CONTEXTJ ZWJ / RFC 5893 mixed label / xn-- mapped-
  stability (acceptance flips), empty domain (adapter
  rule), percent error-kind change to upstream
  Invalid_domain_character, STD3 underscore no-
  divergence guard. WHATWG parameters pinned both
  sides, same 15.1.0 pin (no new UCD delta), wiring
  options (inject from root recommended over tui->
  config dune edge; acyclic but contradicts CONTRACT
  section 6 track separation), four integration steps
  with gates, deciding cases per probe.
- codex_root_engine_pipeline (344): root-engine pipeline tui
  side. body10 stage order restated with tui seventh
  of eight, proposed body11 Tui_golden_registration
  stage and eight proposed Codex_integration aliases
  (round-10 leftovers + round-11 modules, established
  pattern; data for the integrator, no root file
  edited). Startup sequence from lib.rs (enter
  terminal, startup-draft paint during bootstrap,
  config/session resolution, screen-policy sync_update
  switch, final settings after last reload, App::run,
  unconditional TerminalRestoreGuard restore with
  result precedence). Injected-effect boundary (stdin,
  stdout+flush, size, clock, app-server channel, config
  snapshot, domain_to_ascii injection, OSC 52, external
  editor) with ococ engine per effect. Event-loop
  iteration (drain app events/notifications, terminal
  event, coalesced frame request, history flush, frame
  limiter 8_333_334 ns, wrapped draw), TuiEvent shape,
  draw predicate (resize/resume always, focus-lost
  never), frame bytes contract = round-10 wrapped plan,
  hybrid approval reply across the boundary, wiring
  well-formedness predicate, integrator followups.

ococ reuse (header-named, no dune dep per CONTRACT
section 6): mini/mini_live scrollback+footer+loop,
tui_notty paint/events/OSC/winsize, tui_input editor/
grapheme kernel, tui_dialog picker, permission.ml hybrid
Once/Always/Reject popup, tui_util engine under
Codex_buffer_grapheme_diff. Reused in code: Codex_bidi_paragraph
levels/removed, Codex_bidi_conventions alternatives/L1,
Codex_ucd_delta registry/diff, Codex_frame_sync markers/
wrapped plan, Codex_paint_exec frame_plan, Codex_terminal
limiter/alphabet, Codex_emoji_rgi/registry, Codex_url_
whatwg subset, Codex_fuzzy_match codepoints. Estimate:
0 lines moved this round.

Remaining long tail (depth, not stub-registered):
actual captures behind every registered deciding case
(crate sources for X9/L1/UCD/shortcode/newer-RGI data,
sync_update write-trace, oracle pty byte-exact frames --
all post-hard-rule by instruction; inputs, expectations
and classifiers are registered), integrator steps
(parameterise url parse + inject config domain_to_ascii,
add proposed aliases/stage, connect mini/notty effects),
selftest run, login/dialogue flows -- deferred by
instruction.

## Long-tail semantics round 12 (2026-12-23 night, T7 continuation 12)

Transcription only per user hard rule (until 2026-12-24
07:36 CST: no online/network testing, no login/dialogue
testing, no debugging, no pty capture). Only
`occx/lib/tui/` touched; no git commit/push by this round.
Build sanity: `TMPDIR=~/.cache/occx-tui-r12-tmp dune build
-j2 --build-dir ~/.cache/occx-tui-r12 occx/lib/tui` passes
clean (/tmp tmpfs full with other tracks' build dirs, left
untouched). No tests run. Inventory unchanged (936 surface
/ 593 test / 0 stub); this round turns round 11's
registrations into executable semantics: live interpreter
body, precomputed comparison, crate-golden deciding-case
matrices, integrator steps, precision corners.

Result: 5 new modules, 1,963 lines, plus url
parameterisation (+33 net in codex_url_whatwg); lib/tui
now 94 .ml files, 68,099 lines.

New modules (task area -> semantics):
- codex_precomputed_compare (416): precomputed比对语义.
  Byte comparison with first-diff offset/common
  prefix+suffix, escaped diff context (ESC/space never
  raw in a report), fingerprint for dedup only,
  normalisation pipeline (fixed order, applied steps
  recorded, forbidden rules -- strip DECSET 2026,
  collapse SGR, trim raw trailing spaces -- rejected at
  construction against the round-11 registry), BidiTest
  'x' level projection comparison, level constraints
  (Exactly/Greater_than/At_most/Unconstrained; PDF
  pre-pop stays a constraint, never upgraded), frame
  comparison gated on last-marker-End completeness
  (incomplete = inconclusive, never different), frame
  sequence splitting at End markers (uncounted nesting),
  verdict summary, CONTRACT three-way diff
  classification (version skew only with complete
  oracle provenance).
- codex_crate_goldens (411): crate goldens deciding
  cases深化. X9 matrix 16 cells (initiator x paragraph
  direction x nesting, PDF matched/unmatched, BN
  plain/in-embedding/after-pop; deciding computed by
  the transcribed engine, non-deciding cells kept and
  labelled; isolate initiators RLI/LRI/FSI/PDI
  registered as not X9-removed), L1 matrix 11 cells
  (rule2/rule3 WS scans x BN/initiator/PDF interrupters
  plus visible-ON and direct-separator controls, RTL
  paragraph form), UCD cell per delta-registry surface,
  sync_update full 4 alternatives x 5 injections matrix
  (flush-skipped byte-invisible in every cell, routed
  to write trace), shortcode intake deciding cases
  (timing gate, UCD-cannot-register, colon/space alias,
  duplicate same-emoji idempotent vs other-emoji
  rejected, absent emoji; synthetic records labelled,
  no alias invented), coverage proof (3 X9 alternatives
  + 2 L1 scan sub-rules each with a deciding cell, UCD
  surfaces complete, sync 20 cells), all deciding cases
  aggregated with unique ids.
- codex_golden_interpreter (386): live interpreter本体.
  Pure state machine over precomputed captures: payload
  families (levels/bytes/observation/intake) checked
  against case family, gating (hard-rule deadline,
  decided_by source, own-binary never oracle,
  provenance completeness, known-diff cases not
  decidable), per-family classification reusing round
  10/11 classifiers (X9/L1 levels, sync byte templates,
  UCD observation intake with surface derived from case
  id, intake counts), decide-at-most-once with replay
  semantics (agreeing replay no-op, disagreeing replay
  reopens as Resolution_delta), unknown case ids
  collected not dropped, refusals recorded with reasons,
  run summary/completeness/cleanliness, replay
  determinism over stored capture sets.
- codex_integrator_followups (440): integrator steps语义.
  (1) url parse参数化 done tui-side: Codex_url_whatwg
  parse_with/parse_host_with/web_destination_with/
  osc8_hyperlink_with/trusted_file_destination_with
  take ~domain_to_ascii; unparameterised names are the
  subset by construction. Injection record +
  injection_of_config via Codex_idna_domain_ascii.adapt;
  invariants for any injected function (empty-host /
  file:/// preserved, hostile output still passes
  forbidden-domain post-check, subset equivalence
  probes). (2) aliases: round-11 proposed aliases +
  5 round-12 aliases validated as data (uniqueness,
  Tui_ shape, Codex_tui. target in module list), body11
  stage insertion order predicate. (3) mini/notty
  effects: effect program over the round-11 boundary
  with ococ engine per effect, recording interpreter
  with scripted stdin/size/clock/approval inputs and
  failure injection; frames sync-wrapped, history
  flush unwrapped, OSC 52/9 byte shapes, restore
  unconditional via guard on injected failure with
  original failure precedence, trace well-formedness
  (restore last, frames complete, stdout = trace
  bytes), startup program from round-11 pipeline.
  Checklist state per integrator step.
- codex_precision_numeric_edges (310): 精度边角, 18 corners as
  checkable predicates: frame limiter 8_333_334 ns
  (rounds up, never exceeds 120 fps; ms model 333_334
  ns early; due boundary exact; clock step-back not
  due), 8 KiB destination cap boundary + pre-strip
  byte counting, port 65535/65536/default-elision/0/
  leading-zero decimal, IPv4 256.x / 2^32-1 / 2^32,
  bidi level cap 125 with capped least-odd/even raise
  (overflow, never wrap), u16 coordinate saturation,
  max-cells fits 64-bit int, token count and percent
  truncation (never rounding), heartbeat lifetime
  boundary (>= expires), sync marker split across
  chunks, label 63/64 boundary, width sums without
  u16 wrap.

ococ reuse (header-named, no dune dep per CONTRACT
section 6): mini/mini_live scrollback+footer+loop,
tui_notty paint/events/OSC/winsize, tui_input editor/
grapheme kernel, tui_dialog picker, permission.ml
hybrid Once/Always/Reject popup, tui_util engine under
Codex_buffer_grapheme_diff. Reused in code: Codex_golden_
registry classifiers/gates/normalisation, Codex_bidi_
paragraph levels, Codex_bidi_conventions alternatives,
Codex_ucd_delta registry, Codex_emoji_registration
intake, Codex_url_whatwg parser/caps, Codex_idna_
wiring adapt, Codex_root_engine_pipeline aliases/effects/
approval, Codex_frame_sync markers/wrap, Codex_
terminal limiter. Estimate: 0 lines moved this round.

Remaining long tail (depth, not stub-registered):
actual captures behind every deciding case (crate
sources for X9/L1/UCD/shortcode/newer-RGI data,
sync_update write-trace, oracle pty byte-exact frames
-- all post-hard-rule by instruction; interpreter,
comparison and matrices are ready to consume them),
integrator root edits (inject config domain_to_ascii,
add aliases/stage, connect mini/notty/permission
effects to the trace contract), selftest run,
login/dialogue flows -- deferred by instruction.

## Long-tail semantics round 13 (2026-12-23 night, T7 continuation 13)

Transcription only per user hard rule (until 2026-12-24
07:36 CST: no online/network testing, no login/dialogue
testing, no debugging, no pty capture). Only
`occx/lib/tui/` touched; no git commit/push by this round.
Build sanity: `TMPDIR=~/.cache/occx-tui-r13-tmp dune build
-j 2 --build-dir ~/.cache/occx-tui-r13 occx/lib/tui` passes
clean. No tests run. Inventory unchanged (936 surface /
593 test / 0 stub); this round transcribes the live
execution backend body, daemon/remote-control presentation,
backend banners, and bidi/width/emoji precision corners
with crate-golden deciding cases.

Result: 5 new modules, 2,593 lines; lib/tui now 99 .ml
files, 70,692 lines.

New modules (task area -> semantics):
- codex_custom_terminal_paint (767): live painting/frame本体.
  custom_terminal.rs Terminal state machine as a value:
  construction (size fatal, CPR probe failure defaults to
  origin with warning, supplied cursor never re-probed,
  viewport anchored (0,cursor.y) zero-size), get_frame
  defaults, cursor primitives with state flipping only on
  backend success, first-override style latch +
  STDOUT_CURSOR_STYLED, Drop restore order (style then
  show, stderr on failure, both attempted),
  invalidate_cursor_state, JediTerm cursor repair
  (cursor.rs: anchor search stepping by cell width over
  non-Skip positive-width fitting cells, unchanged style
  no-op, hide/move/DECSCUSR/repaint anchor, no anchor =
  command omitted), resize records size only,
  set_viewport_area (cursor invalidation on change, both
  buffers resize, history clamp), saturating history rows,
  pet placeholders, clear family state effects + empty-
  viewport gates, macOS fd winsize fallback, flush_updates
  last-Put cursor belief before write, image retention
  algorithm in exact order (virtual truncate, exact-match
  adoption or viewport invalidate, native-kitty move
  detection, kitty delete/sixel invalidate drain, free-id
  assignment skipping in-frame ids, redraw on text touch),
  executable draw_with_size with failure short-circuit
  order (failed flush leaves buffers unswapped, swap
  before final flush), clear_frame_images, frame-plan
  projection agreement with Codex_paint_exec.
- codex_daemon_menu_presentation (645): daemon呈现语义.
  daemon_menu.rs: verify_managed_daemon probe gate (online
  + local + unverified, only on view open, managed =
  probe ok + backend reported), menu status/unavailable
  precedence (remote/cloud beats missing CLI), header
  order, update items (policy removes, unavailable
  disables, ThisCli no-package reason-without-disable
  quirk), restart item gating + unverified reason,
  confirm restart/update guards and exact wording,
  execution ordering (restart reconnects, update after
  terminal restore). daemon_startup.rs: exclusion
  precedence + wording constants, config_exclusion
  override shapes, WSL DrvFS predicate (0x01021997),
  compatibility requested-feature filtering
  (PreferSearchMcp/removed dropped, managed layers retain,
  unreported = disabled), mismatch reason + restart map,
  fallback downgrades only without restart features.
  daemon_recovery.rs: recovery view (3-feature cap + "and
  N more", Cancel initial selection, recommended suffix,
  disabled reasons), selection mapping (run-without /
  restart+exactly-one-recheck / fail), non-tty gate.
  daemon_telemetry.rs: record-once Launch, outcome tags,
  codex.daemon.start counter tags.
- codex_remote_control (509): remote-control呈现语义.
  backend_id.rs identity (process-local BackendId,
  ThreadKey, ThreadViewId allocation equality + parked
  return address, FOREIGN_SESSION). Action/Outcome with
  Debug redaction (pairing/info/error payloads never in
  diagnostics). pairing/menu views (enabled, retry_disable
  saved-preference logic, Enable (disabled) label,
  subtitle variants, 1-item truncation without connection,
  Add-device reason). local_daemon resolution (LocalDaemon
  selected backend, Cloud searches settings, Unix socket +
  live session required). handle dispatch: finished clears
  pending always but presents only on backend match,
  no-daemon wording split Menu vs actions, pending gate.
  bounded 30s timeout wordings. verified_daemon_session
  gate order (probe, protected socket, endpoint equality,
  connect, version 0.0.0 or >=0.163.0-alpha.2 with
  DaemonUpdates-dependent guidance, settings path).
  run() request mapping + outcome mapping, mutation_error
  dedicated wordings, saved-preference reconciliation
  (expected true/false, settings read rules, may-revert
  error), verification-failure Menu->Unavailable split.
- codex_backend_banner (294): backend banner呈现语义.
  Payload + bounded parse (byte/line caps, valid_slug,
  fallback cap 16, CTA cap 8, defaults), CTA action
  resolution in exact order (notify/contact, request_
  increase URL gate with reserialization and no fallback
  on invalid URL, reset_usage, destination table with
  workspace/member-usage/pricing-dialog variants,
  /admin/ account_id append-or-drop), render scrub
  (control chars except newline, {time} replace-all only
  with valid reset timestamp), CTA label filter,
  dismissal mapping, fallback order preservation.
- codex_precision_width_emoji_bidi (378): 精度边角 + crate goldens扩展.
  21 checkable corners over transcribed tables: width
  control None boundaries, FF9E/FF9F bonus, ambiguous
  widening guards (box/block never widen), sequence atoms,
  physical rows, no u16 wrap; emoji RGI width 2 (flag/
  keycap/tone/heart), qualification distinctness, skin
  tones, RI/tag parity, VS15/VS16/keycap bases, property
  nesting samples, longest-prefix; bidi paragraph level,
  number levels, X9 removed set exactness, level cap,
  byte levels, P1 paragraphs, bracket pairs. 20 deciding
  cases (width 4, emoji 4, bidi 3, presentation 9) with
  capture source, probe, pinned expectation, alternative;
  upstream snapshot names copied from tree (daemon_menu
  x6, rc_menu), pty cases for cursor repair / image
  retention.

ococ reuse (header-named, no dune dep per CONTRACT
section 6): mini/mini_live live loop, tui_notty paint
engine, tui_dialog picker, permission.ml hybrid popup,
tui_util width/grapheme engine -- ococ has no daemon,
remote control, or backend banners, so those presentation
state machines are new-written. Reused in code:
Codex_buffer cells/diff, Codex_paint_exec frame ops/
resize/invalidate/image redraw, Codex_url_whatwg parse/
serialize, Codex_fuzzy_match codepoints/encode,
Codex_unicode_width, Codex_emoji_rgi, Codex_grapheme_
emoji_corners, Codex_bidi_paragraph. Estimate: 0 lines
moved this round.

Remaining long tail (depth, not stub-registered):
actual captures behind every deciding case (crate sources,
oracle pty frames for cursor repair/image retention,
upstream snapshot diffs -- all post-hard-rule; inputs,
expectations and classifiers registered), integrator root
edits (aliases/stage for round-13 modules, inject config
domain_to_ascii, connect mini/notty/permission effects),
daemon lifecycle + app-server session bodies (other
tracks' surfaces; tui presentation pinned here), selftest
run, login/dialogue flows -- deferred by instruction.

## Live-body / precision round 14 (2026-12-23 night, T7 continuation 14)

Transcription only per user hard rule (until 2026-12-24
07:36 CST: no online/network testing, no login/dialogue
testing, no debugging, no pty capture). Only
`occx/lib/tui/` touched; no git commit/push by this round.
Build sanity: `TMPDIR=~/.cache/occx-tui-r14-tmp dune build
-j 2 --build-dir ~/.cache/occx-tui-r14 occx/lib/tui` passes
clean (one syntax fix: list-concat bracket in
codex_clipboard_editor run_editor_plan). No tests run.
Inventory unchanged (936 surface / 593 test / 0 stub);
this round transcribes the live Tui object body, clipboard
routing + external editor, /diff command semantics, and
clock/color/goal/token precision corners, each with
registered deciding goldens (not run).

Result: 4 new modules, 2,513 lines; lib/tui now 103 .ml
files, 73,205 lines. New-file cap review: tui_event_loop 967,
clipboard_editor 684, git_diff_command 403, precision_clock_color_goal 459
-- all <= 2000. Stock over-cap files untouched.

New modules (task area -> semantics):
- codex_tui_event_loop (967): live本体. tui.rs as value state
  machine: set_modes order, restore_common first-error
  precedence + KeepScreen release-input branch + drain/
  keep-raw variants, restore_after_exit broker/panicking
  raw-mode choice, init gates/probe defaults (cursor
  origin, enhanced/prefer-inline/kitty), Tui::new
  defaults, owned-screen prepare/set/error re-record,
  mouse capture retention + refresh policy, shortcut-
  guide modifier latch (partial enable records), notify
  gate + backend-drop on error, pending-history batch
  merge/finalized, deferred clear slot (ThreadSwitch
  wins over Replay, empty replay still clears), flush
  viewport-preservation + image-clear + dequeue-before-
  insert, enter/leave alt screen step order (flush
  before disabled check, partial-entry flag re-read,
  sixel forget), pending-viewport cursor heuristic,
  resize-reflow viewport update (no grow-scroll on
  shrink), draw vs draw_with_resize_reflow step order,
  suspend cursor-y, pet draw shortcuts (ambient default
  no-op, clear unwrapped), HUD dismissal coverage,
  panic recovery, input discard (transition TimedOut
  stays paused), with_restored/run_with_paused_input
  handoff protocol incl. KeepScreen visible-frame
  repaint and Picker tail discard. 6 goldens.
- codex_clipboard_editor (684): clipboard_copy routing
  decision-for-decision (empty error, PreferTerminal
  early return + large-copy native, WSL Windows-first,
  native-before-forward SelectionClear order, Fallback
  skip, combined error wording, lease store), OSC 52
  construction (100_000 cap pre-encode, base64, tmux
  escaped DCS, screen 252-byte chunked DCS, /dev/tty
  fallback), paste search/path normalization (quote
  strip vs original shlex, unmatched-quote spelling,
  Windows/UNC bypass, WSL mountinfo default-mount rule
  with .. escape rejection, wslpath deadline/output
  shape), image format inference, external editor
  (VISUAL>EDITOR, empty VISUAL no fallthrough, editor-
  directory writable/symlink rejection walk with
  writable-error precedence, run_editor candidate homes
  + .md tempfile + status wording). 7 goldens + corners.
- codex_git_diff_command (403): get_git_diff.rs. argv/env
  pinning (GIT_NO_LAZY_FETCH, GIT_ALLOW_PROTOCOL="",
  root_args splice at index 1, 30s timeout, cap off),
  profile resolution (custom checked once, ':' builtin
  unchecked), worktree probe (profile diagnostic
  preservation, root/git-dir field rules, -C pinning),
  filter-driver override discovery (NUL keys, sort/dedup,
  clean/process/required triple via GIT_CONFIG env),
  capture exit-code classes (diff 1 ok, stdout strict),
  collection order + staged/untracked warning wording,
  format_diff headers. 6 goldens.
- codex_precision_clock_color_goal (459): 精度边角 + crate goldens.
  clock_format (LC_ALL>LC_TIME>LANG non-empty, C-locale
  24h, parse_strftime flags/modifiers/neutral set/%X
  unknown, native pattern quoting/';' stop/symbol sets),
  color (luma >128 strict, blend truncation, CIE76
  Lab constants), goal elapsed/labels/summary,
  format_tokens_compact (999_500 promotion, decimal
  tiers, zero stripping), token_usage (12_000 baseline
  percent rounding, blended/non-cached clamps, Display
  suffix gates). Boundary predicates + 5 goldens
  (glibc T_FMT, musl unknown, f32 perceptual, half-even
  compact, percent half).

ococ reuse (header-named, no dune dep per CONTRACT
section 6): mini/mini_live live loop + scrollback/footer,
tui_notty paint/events/OSC, tui_input editor/paste,
tui_dialog picker, permission.ml hybrid Once/Always/
Reject popup, tui_message diff kernel, tui_util width
engine under Codex_buffer_grapheme_diff. ococ has no alt-screen
ownership, clipboard routing, editor-directory policy,
/diff surface, or these exact thresholds; all new-written
codex surface. Estimate: 0 lines moved this round.

Remaining long tail (depth, not stub-registered):
actual captures behind every deciding case (oracle pty
frames for handoff/enter-alt/sixel, GNU-screen OSC 52,
glibc/musl locale data, f32 colour pairs -- all
post-hard-rule; inputs, expectations and classifiers
registered), integrator root edits (aliases/stage for
round-14 modules, connect mini/notty/clipboard/editor
effects), arboard/Wayland/X11 backend bodies and
clipboard worker/primary submodules at execution level,
fsmonitor probe policy (git-utils track), selftest run,
login/dialogue flows -- deferred by instruction.

## Clipboard-backend / emoji-data / fsmonitor round 15 (2026-12-23 night, T7 continuation 15)

Transcription only per user hard rule (until 2026-12-24
07:36 CST: no online/network testing, no login/dialogue
testing, no debugging, no pty capture). Only
`occx/lib/tui/` touched; no git commit/push by this round.
Build sanity: `TMPDIR=~/.cache/occx-tui-r15-tmp dune build
-j 2 --build-dir ~/.cache/occx-tui-r15 occx/lib/tui` passes
clean (one unused-variable fix in codex_clipboard_backend
arboard_copy). No tests run. Inventory unchanged (936
surface / 593 test / 0 stub); this round clears the
round-14 remaining items that are transcribable offline:
arboard/Wayland/X11 backend bodies, clipboard worker/
primary execution level, fsmonitor probe policy,
emoji-data table semantics, crate-golden/oracle-pty
registration aggregation, integrator root wiring data.

Result: 5 new modules, 2,854 lines; lib/tui now 108 .ml
files, 76,059 lines. New-file cap review:
clipboard_backend 892, clipboard_paste_image 697,
emoji_data 480, fsmonitor_probe 415, integrator_alias_registry
370 -- all <= 2000. Stock over-cap files untouched.

New modules (task area -> semantics):
- codex_clipboard_backend (892): arboard/Wayland/X11
  backend本体. ClipboardCapabilities::detect precedence
  (dev-container PreferTerminal with Linux+Wayland
  native-for-large, tmux ClientBuffer, ssh/attachable
  Osc52, Rex Osc52 else Fallback; forwarded_x11 =
  ssh+DISPLAY), Osc52Target detect, eager vs WSL-deferred
  native construction + begin_delivery gate order,
  arboard_copy HTML-fallback + Linux/OpenBSD lease
  retention, PRIMARY detection gates (ssh/tmux/wsl/
  terminal-owned/inherited WAYLAND_SOCKET constant
  false; no-Wayland synchronous DISPLAY presence;
  Wayland async probe pending false), DISPLAY number
  parsing (host ""/"unix/" only, u16), wl-clipboard-rs
  wayland_primary_available decision table
  (MissingProtocol -> same-listener fallback, other
  errors false), same_listener credential verdict
  (pid>0, abstract-before-filesystem X11 socket,
  XDG_RUNTIME_DIR resolution), primary copy step order
  + error wordings, worker Setup phase machine
  (5s deadline, Abandoned sticky, Delivering immune,
  owner-scope abort, frame re-arm), destinations/
  primary_text, copy/select/read admission (busy is a
  status, empty checked after busy, id consumed on send
  failure, Busy retains only PRIMARY, CLIPBOARD read
  never queues, PRIMARY read waits), advance() idle-
  boundary order, take_text_result deadline/owner
  rules, thread loop (separate CLIPBOARD/PRIMARY lease
  slots, primary-first, primary-only Unconfirmed,
  unavailable PRIMARY discarded for combined, leases
  drop before disconnect), poll timeout-drain + OSC52
  write failure precedence, bounded 250ms drop drain,
  WSL writers (clip_input graphic-ASCII + even-length
  NUL, adapter > clip.exe 1s > PowerShell precedence,
  exact PowerShell signature, read_only_setup single-
  outstanding cache with timeout-reuse, write_command
  process-group/null-stdio/deadline-recheck/reap).
  5 goldens.
- codex_clipboard_paste_image (697): paste执行本体.
  Text reader construction (worker-thread, WSL reader
  thread + bound-1 channel, SSH gate per read, WSL
  never falls back to Linux clipboard), Windows reader
  loop (expired skip, lazy child restart, drop child
  on error, sticky runtime failure), length framing
  (u32 LE, 4*1M cap from header, UTF-8), native_result
  (ContentNotAvailable = empty, other errors generic),
  validate deadline-before-size + char cap 1<<20,
  PasteImageError wordings + allows_text_fallback,
  PastedImages staging (prefix/suffix, guard-before-
  write, 1GiB+1 cap, basename-only publish, batch
  budget), file-list-then-bitmap-if-none, bitmap error
  mapping per platform/error class, RGBA verdict,
  macOS pasteboard order (PNG preferred per item,
  TIFF-first defers whole pasteboard), Windows
  CF_DIBV5 gate + mask-offset repair + hard vs defer
  errors, WSL image fallback eligibility/candidate
  order/limit read, image job (busy refusal, late-Ok
  timeout, poll deadline-first, 250ms drop), clipboard
  HTML event filter (raw HTML escaped, image alt only,
  web-policy links with destination text). 5 goldens.
- codex_emoji_data (480): emoji-data表语义. emojis
  0.9.1 pin (phf exact-key), API shape get/iter/
  get_by_shortcode/Emoji{name,shortcodes,skin_tones
  base+5,group,subgroup,index} over UCD 15.1 table +
  evidenced shortcodes, picker choice/search-value
  construction, common-list insertion + remove row +
  initial selection, search_items iter+variants dedup-
  vs-common-only, typing validity gate order, table
  invariants as computed predicates (sequential index,
  uniqueness, get/iter roundtrip, skin-tone shape,
  qualification partition, sequence-type counts,
  CHOICES known, evidenced shortcodes), delta registry
  (newer RGI, full GitHub shortcodes, name spelling,
  iter order) with non-delta surfaces named. 5 goldens.
- codex_fsmonitor_probe (415): fsmonitor probe语义.
  FsmonitorOverride + git_config_arg, probe runner
  contract (stdout only on success, fail-closed),
  no-caching rule, raw-first config query (shadowed
  helper rationale), NUL/UTF-8 validation, spelling
  classes (true/yes/on, false/no/off local; else
  --type=bool --fixed-value typed query, exact
  "true\0"), capability feature-line exactness
  (old-git hook-pathname rationale), lazy probe
  sequence as pure detect(), local runner argv
  (safe.bareRepository=explicit, 5s), local_git_command
  override order + GIT_OPTIONAL_LOCKS, caller policies
  (metadata always Disabled vs probe-once-thread-
  through for diff//diff), upstream 8-case test matrix
  transcribed + info.rs layered/helper cases. 4 goldens.
- codex_integrator_alias_registry (370): integrator root接线
  + goldens/oracle登记. Root state as read at e3f4dd17
  (9 Tui aliases present, body10_pipeline), cumulative
  proposed aliases rounds 11-15 (27, shape/uniqueness/
  no-collision validated as data), stage proposals
  11-15 with insertion rule, effect connections for
  all 9 injected effects with round-13-15 bodies and
  ococ engines, approval hybrid restated, crate-golden/
  oracle-pty registry aggregating rounds 14+15 golden
  cases with capture-route classification (crate data /
  oracle pty frame / upstream snapshot / platform /
  host library) and provenance gate, updated checklist
  (7 done tui-side, 4 awaiting integrator, 3 post-hard-
  rule).

ococ reuse (header-named, no dune dep per CONTRACT
section 6): mini/mini_live live loop + frame scheduling,
tui_notty paint/events/OSC/winsize, tui_input editor/
paste folding, tui_dialog picker, permission.ml hybrid
Once/Always/Reject popup. ococ has no clipboard backend/
worker/PRIMARY, emoji table, fsmonitor policy, or
pasteboard/DIB readers; those are codex surface,
new-written. Reused in code: Codex_clipboard_editor
routing/status, Codex_emoji_rgi/registry/registration,
Codex_grapheme_emoji_sequence, Codex_git_diff_command
vocabulary, Codex_root_engine_pipeline/integrator_followups/
golden_registry. Estimate: 0 lines moved.

Remaining long tail (depth, not stub-registered):
actual captures behind every deciding case (crate
sources for emojis/arboard/wl-clipboard-rs data,
oracle pty frames for worker timeout/lease handoff/
picker search, Wayland/X11/WSL/macOS/Windows platform
oracles, git-version fsmonitor oracles -- all
post-hard-rule; inputs, expectations, routes and
classifiers registered), integrator root edits
(cumulative aliases/stages, inject config
domain_to_ascii, connect mini/notty/permission/
clipboard effects -- data ready in
codex_integrator_alias_registry), daemon lifecycle + app-server
session bodies (other tracks), selftest run,
login/dialogue flows -- deferred by instruction.

## Live-body / goldens / precision round 16 (2026-12-23 night, T7 continuation 16)

Transcription only per user hard rule (until 2026-12-24
07:36 CST: no online/network testing, no login/dialogue
testing, no debugging, no pty capture). Only
`occx/lib/tui/` touched by this round (other tracks'
parallel changes in the tree are not this round's); no
git commit/push. Build sanity: `dune build -j 2
--build-dir ~/.cache/occx-tui-r16 occx/lib/tui` passes
clean (one constructor-arity fix in codex_transcript_reflow_motion).
No tests run. Inventory unchanged (936 surface / 593
test / 0 stub); this round transcribes live execution
bodies that prior rounds held at surface level only
(transcript reflow, insert history, rendered/text
selection, motion/shimmer, screen-reader/system-motion,
thread colour, statusline metrics, terminal palette),
plus their deciding goldens and precision corners.

Result: 4 new modules, 1,945 lines; lib/tui now 112 .ml
files, 78,004 lines. New-file cap review: transcript_reflow_motion
988, precision_palette_motion 574, goldens_reflow_motion 252,
integrator_reflow_stage 131 -- all <= 2000. Stock over-cap
files untouched.

New modules (task area -> semantics):
- codex_transcript_reflow_motion (988): live执行本体.
  transcript_reflow state machine (75ms trailing
  debounce always-false return, height-only keeps width
  target, first-width baseline, reflow-needed vs actual
  rebuilt width + pending target, immediate post-
  consolidation, stream-finish draining read, visible
  rows max(1), 13 upstream test names);
  insert_history escape plan (wrap policy cap strictly
  below width, URL-intact vs adaptive vs source-wrap
  decision, leading-whitespace prefix, Standard scroll-
  region sequence with reverse-index pre-scroll vs
  FullScreen clear/raw/CRLF/height empty rows, u16
  wrapping cast of wrapped_lines, write_buffered error
  no-drain, write_history_line continuation clear,
  write_spans modifier/colour diff + unconditional
  final reset, scroll-region ANSI verbatim + WinAPI
  panic wording); text_selection (unit of clicks,
  floor_char_boundary, character/word/line ranges,
  400ms strict multi-click cycle, is_copy_key exact
  modifier sets); rendered_selection (register/
  invalidate exact-area, render snapshot lifecycle,
  event routing, mouse capture/click-replay/scroll-
  clear/drag clamp, surface_lines trim); motion/shimmer
  (loading frames + delay scheduling, reduced glyph,
  600ms blink, RTL dim, shimmer geometry/levels,
  summary_shimmer fade/reveal/sweep geometry + cell
  alpha); screen_reader seeding (marker any-value skip,
  450ms probe, re-read race, animations=false gates,
  session default on persist failure, AT-SPI/Orca/
  VoiceOver/Narrator surfaces, invalid-TOML wording) +
  system_motion (portal 1=Reduced, 250ms cap);
  thread_color (FNV-1a 64, theme-accents filter/dedup,
  revision cache); statusline_metrics (Statsig
  eligibility gates + env keys verbatim, consent
  capture, first-prompt once-per-visit modes);
  ui_consts (LIVE_PREFIX_COLS=2, transcript hint).
- codex_precision_palette_motion (574): 精度边角. terminal_palette
  (XTERM_COLORS 256 copied 1:1, fixed colours skip(16),
  OSC 10/11 query bytes, ColorReplies slots, cache
  attempted latch, blend truncation, CIE76 Lab
  perceptual distance, best_color per level) + 15
  checkable corner predicates (debounce boundary/
  reschedule, multi-click, loading glyph, blink,
  shimmer thresholds, summary fade/reveal, detection
  budgets, history cap, wrapped-lines cast, standard-
  bottom/fullscreen clamp, FNV vectors incl. canonical
  "a"/"foobar", thread colour, best colour).
- codex_goldens_reflow_motion (252): crate goldens. 19
  deciding cases with route (crate data / oracle pty /
  upstream snapshot / platform / host library), probe,
  pinned expectation, alternative, classifier
  (pin/convention/resolution/inconclusive); tree counts
  with method (1,670 .snap under tui, 1,665 under src,
  2,002 insta assert sites); insert_history 33 upstream
  test names verbatim + per-file test counts; pinned
  values recomputed by transcribed engines. Registered
  delta: word-boundary segments are an alphanumeric-run
  approximation of UAX #29 WB (unicode-segmentation
  crate surface), named in the deciding case.
- codex_integrator_reflow_stage (131): integrator接线数据.
  Cumulative aliases rounds 11-16 (+4) validated as
  data, stage 16 Tui_reflow_history_selection_motion,
  effect notes for clock/mouse/palette/config, golden
  aggregation, checklist (4 done tui-side / 4 awaiting
  integrator / 3 post-hard-rule).

照抄登记 (copied 1:1, masking later per user rule):
XTERM_COLORS table (256 RGB triples), scroll-region /
reverse-index / OSC 10-11 query escape bytes, loading
frame glyphs, FNV-1a constants, Statsig env-gate key
names, AT-SPI/Orca/portal identifiers, upstream test
names, invalid-TOML and WinAPI panic wordings. No
credential values in this round's sources.

ococ reuse (header-named, no dune dep per CONTRACT
section 6): mini/mini_live scrollback+footer+loop+
frame scheduling, tui_notty paint/events/OSC/winsize,
tui_input editor/grapheme, tui_dialog picker,
permission.ml hybrid Once/Always/Reject popup,
tui_util width engine under Codex_buffer_grapheme_diff. ococ
has no reflow debounce, scroll-region history
insertion, rendered-region selection, motion modes,
screen-reader seeding, thread colours, statusline
metrics or palette quantisation; all new-written codex
surface. Estimate: 0 lines moved.

Remaining long tail (depth, not stub-registered):
actual captures behind every deciding case (oracle pty
frames for reflow/insert/selection/motion, AT-SPI/
portal/VoiceOver platform oracles, unicode-segmentation
WB table for exact word segments -- all post-hard-rule;
inputs, expectations, routes and classifiers
registered), integrator root edits (cumulative aliases
rounds 11-16, stages, inject config domain_to_ascii,
connect mini/notty/permission/clock/mouse/palette
effects -- data ready in codex_integrator_reflow_stage),
daemon lifecycle + app-server session bodies (other
tracks), selftest run, login/dialogue flows -- deferred
by instruction.

## Live-body / precision / differential-scan round 17 (2026-12-23 night, T7 continuation 17)

Transcription + registration only per user hard rule
(until 2026-12-24 07:36 CST: no online/network
testing, no login/dialogue testing, no debugging, no
pty capture, no differential execution). Only
`occx/lib/tui/` touched; no git commit/push. Build
sanity: `TMPDIR=~/.cache/occx-tui-r17-tmp dune build
-j 2 --build-dir ~/.cache/occx-tui-r17 occx/lib/tui`
passes clean. No tests run. Inventory unchanged (936
surface / 593 test / 0 stub); this round transcribes
terminal title/program-status live bodies, capability
verdicts, size-telemetry buckets, system-sleep state,
thread label/turn tip/transcript mode, workspace
headline, subscription labels, update version/cache,
user-prompt heading, table/fence detection, text
formatting, line truncation/labels, markdown text
merge, live-wrap row builder -- plus the differential
scan list below (registered, not executed).

Result: 5 new modules, 3,178 lines; lib/tui now 117
.ml files, 81,182 lines. New-file cap review:
terminal_title_status 1180, precision_table_text 1252, goldens_title_table
230, diff_scan_registry 385, integrator_title_stage 131 -- all
<= 2000. Stock over-cap files untouched.

New modules (task area -> semantics):
- codex_terminal_title_status (1180): live本体. terminal_title
  sanitizer (240 cap, pending-space visible-char wins,
  disallowed bidi/invisible ranges, cloud VS16
  retention, Screen ASCII spinner/bullet mapping, OSC 0
  BEL, non-tty Applied / empty NoVisibleContent split),
  terminal_capabilities verdict slice (title encoding
  via screen_active, web-link display matrix, program-
  status support with VTE>=5400 gate + direct-iTerm2
  21337 rule, pointer reset, telemetry labels,
  notification caps incl. Ghostty 255/focused notice,
  dumb warning), terminal_program_status (cache
  dedupe/invalidate, emit-before-commit, detail
  sanitize+escape only under 21337, dialog child
  records never touching root/iTerm, OSC 7501/21337
  byte shapes, WinAPI error wordings),
  terminal_size_telemetry buckets + record gate,
  system_sleep mailbox state (replace re-send, begin
  clears, publish first-wins + always wake, macOS
  observe shape), thread_label prefix budget, turn_tip
  exposure-on-draw, transcript_mode resolve, workspace
  headline pick, subscription label matrix (Status vs
  Analytics), updates_cache dismiss repair + JSON line,
  update_versions (loose triple vs strict semver,
  daemon search-mcp, server notice Older/Different),
  user_prompt heading apply/extract with range shift.
- codex_precision_table_text (1252): 精度边角. table_detect
  (segments/escaped pipe/outer-pipe rules, delimiter
  segment colon rules, fence open/close/blockquote/
  indent, FenceTracker query-before-advance),
  text_formatting (RTL probe ranges, capitalize,
  format_json_compact via strict JSON parse + serde
  pretty + compaction walk, key sorting transcribed,
  truncate_text grapheme budget, center_truncate_path
  combo search/suffix priority/front-truncate order,
  proper_join no Oxford comma), line_truncation
  (per-grapheme span width, zero-width span rules,
  ellipsis style inheritance, document/filename/middle
  labels), markdown_text_merge range semantics,
  live_wrap RowBuilder (fragmentation invariance,
  boundary empty explicit row, indivisible grapheme,
  set_width rewrap, drain_commit_ready).
- codex_goldens_title_table (230): 32 deciding cases with
  route/probe/pinned/alternative/classifier, 15
  recomputed pins from the transcribed engines,
  upstream inline test counts by grep (terminal_title
  6, table_detect 30, text_formatting 18,
  update_versions 11, live_wrap 6). Registered deltas:
  grapheme segmentation approximation, bidi class
  ranges, Unicode trim/case tables, serde key order.
- codex_diff_scan_registry (385): differential scan list as
  data (48 entries, validators: unique surfaces,
  method+deviation present) -- see registry section
  below, generated from the same entries.
- codex_integrator_title_stage (131): cumulative aliases
  rounds 11-17 (+5) validated as data, stage 17
  Tui_title_status_table_text_scan, effect notes for
  stdout/probe/clock/fs/sleep/metrics/stdin, scan +
  golden aggregation, checklist (5 done tui-side / 4
  awaiting integrator / 3 post-hard-rule).

照抄登记 (copied 1:1, masking later per user rule):
OSC 0/7501/21337 byte shapes and indicator colours,
startup dialog ids, telemetry bucket labels and counter
name, subscription/plan label strings, update tag
prefix and error wording, request heading, notification
focused notice, WinAPI error wordings, upstream test
counts. No credential values in this round's sources.

ococ reuse (header-named, no dune dep per CONTRACT
section 6): mini/mini_live loop+footer+scrollback,
tui_notty paint/events/OSC/winsize, tui_input
editor/grapheme/paste, tui_dialog picker, permission.ml
hybrid Once/Always/Reject popup (Blocked(Permission)
producer), tui_util width engine under
Codex_unicode_width (reused in code). ococ has no OSC
7501/21337, title sanitizer, sleep observation,
subscription labels, update ordering, table holdback,
centre-truncate search or row builder; new-written
codex surface. Estimate: 0 lines moved.

Remaining long tail (depth, not stub-registered):
actual captures behind every deciding case and every
scan entry below (all post-hard-rule), platform
submodule bodies for system_sleep (logind/IOKit/
Windows power), terminal_hyperlinks full body,
tooltips/empty-state animation bodies, integrator
root edits (cumulative aliases rounds 11-17, stages,
inject config domain_to_ascii, connect effects -- data
ready in codex_integrator_title_stage), daemon lifecycle +
app-server session bodies (other tracks), selftest
run, login/dialogue flows -- deferred by instruction.

## Differential scan registry (round 17, registered not executed)

Method key: Pty_screen = final frame + scrollback at
fixed size; Pty_narrow_resize = widths 20/40/80/120
with resize mid-stream; Pty_key_sequence = scripted
keys, frame after each; Byte_stream = raw escape bytes
off the pty master; Golden_snapshot = upstream .snap /
fixture diff; Platform_oracle = OS/terminal probe.
Global known deviations for every entry: oracle binary
codex-cli 0.164.0-alpha.9 vs transcribed source 52baeae
(workspace version 0.0.0, captures in
~/workspace/occx-oracle/) -- classify oracle-version
drift before transcription bug; permission gate is the
user-decided hybrid (opencode Once/Always/Reject
interaction, codex wording/keys); copy-style ococ reuse
(mini/notty/input/dialog engines, frame timing may
differ, final frames must match); registered
approximations (UAX #29 grapheme/word, bidi ranges,
Unicode trim/case, emoji shortcodes). 48 entries,
mirrored as data in codex_diff_scan_registry:

1. startup first frame / onboarding | upstream: tui/src/lib.rs, onboarding/, app/startup.rs | occx: codex_onboarding_auth_trust, codex_app_state | method: Pty_screen, Pty_narrow_resize, Pty_key_sequence; input: launch in empty dir; Enter/Esc through trust+login prompts (post-hard-rule only) | known deviation: login flow deferred by instruction; oracle alpha may differ in banner copy
2. composer editing basics | upstream: bottom_pane/chat_composer.rs, bottom_pane/textarea.rs | occx: codex_composer, codex_textarea, codex_composer_completion_paste | method: Pty_key_sequence, Pty_narrow_resize; input: type/wrap/backspace/Ctrl-A/E/K/U/W, Alt-B/F, multiline paste | known deviation: ococ tui_input engine under codex state machine; grapheme approximation
3. paste burst / bracketed paste folding | upstream: bottom_pane/paste_burst.rs, clipboard_paste.rs | occx: codex_paste_burst, codex_clipboard_paste_image | method: Pty_key_sequence, Byte_stream; input: bracketed paste 1k/100k chars, image paste, file-list paste | known deviation: platform clipboard oracles (Wayland/X11/WSL/macOS/Windows) not on this host
4. slash command popup + dispatch | upstream: chatwidget/slash_dispatch.rs, slash_command.rs | occx: codex_slash, codex_slash_dispatch, codex_slash_prompt_args | method: Pty_key_sequence, Pty_narrow_resize; input: /, /mo, Tab, Enter, Esc; unknown command; args with spaces | known deviation: command set may drift with oracle alpha version
5. file mention popup + fuzzy ranking | upstream: bottom_pane/file_search_popup.rs, file_search.rs | occx: codex_mentions, codex_fuzzy_match, codex_nucleo_fold | method: Pty_key_sequence; input: @query variants, case/diacritic queries, Enter/Esc | known deviation: nucleo fold table approximated; ranking ties are deciding cases
6. approval overlay (exec/patch/mcp) | upstream: bottom_pane/approval_overlay.rs, approval_events.rs | occx: codex_approval, codex_approval_render | method: Pty_key_sequence, Pty_narrow_resize; input: y/a/n, arrows, Esc; long command wrap at width 40 | known deviation: HYBRID by user decision: opencode Once/Always/Reject interaction, codex wording/keys
7. request_user_input / elicitation form | upstream: bottom_pane/request_user_input/, mcp_server_elicitation.rs | occx: codex_elicitation_form, codex_elicitation_exec | method: Pty_key_sequence, Pty_narrow_resize; input: Tab/Shift-Tab, typing, Enter, Esc, multi-question paging | known deviation: none known beyond grapheme approximation
8. history cells: user/assistant/reasoning | upstream: history_cell/, chatwidget.rs | occx: codex_history_cell_variants, codex_history_display, codex_history_paint | method: Pty_screen, Pty_narrow_resize, Golden_snapshot; input: seeded transcript fixture; widths 20/40/80/120 | known deviation: markdown render width corners; bidi range approximation
9. exec cell rendering + truncation | upstream: exec_cell/, history_cell/exec.rs | occx: codex_exec_cell, codex_exec_cell_render, codex_paint_exec | method: Pty_screen, Pty_narrow_resize; input: short/long/ANSI-coloured output, exit codes, running spinner | known deviation: spinner frame timing is wall-clock; compare settled frames
10. diff rendering | upstream: diff_render.rs, get_git_diff.rs | occx: codex_diff, codex_git_diff_command, codex_markdown_table_diff_render | method: Pty_screen, Pty_narrow_resize, Golden_snapshot; input: /diff in repo with staged/untracked/binary files | known deviation: git version on host vs oracle environment
11. markdown streaming + table holdback | upstream: markdown_stream.rs, streaming/, table_detect.rs | occx: codex_streaming_chunking_holdback, codex_precision_table_text | method: Pty_screen, Pty_narrow_resize; input: streamed table/fence/list tokens at chunk boundaries | known deviation: pulldown-cmark event splitting; text-merge ranges transcribed
12. status line / status card / token usage | upstream: statusline*.rs, token_usage.rs, goal_display.rs | occx: codex_statusline, codex_status_card, codex_precision_clock_color_goal | method: Pty_screen, Pty_narrow_resize; input: model/context/goal states; narrow widths drop items in order | known deviation: Statsig eligibility gates copied 1:1; consent state differs per home
13. terminal title sanitization | upstream: terminal_title.rs, terminal_capabilities.rs | occx: codex_terminal_title_status | method: Byte_stream, Platform_oracle; input: thread rename with control/bidi/emoji text; GNU Screen TERM | known deviation: Screen ASCII mapping transcribed; needs screen/tmux pty harness
14. program status OSC 7501/21337 | upstream: terminal_program_status.rs | occx: codex_terminal_title_status | method: Byte_stream, Platform_oracle; input: idle->working->blocked(permission)->done; dialog open/close; handoff invalidate | known deviation: iTerm2/VTE version gates; oracle alpha may add states
15. insert history / scrollback + reflow | upstream: insert_history.rs, transcript_reflow.rs, tui.rs | occx: codex_transcript_reflow_motion, codex_tui_event_loop | method: Pty_screen, Pty_narrow_resize, Byte_stream; input: long transcript, resize 120->40->120 during stream, alt-screen toggle | known deviation: 75ms debounce timing; compare after settle, not per-frame
16. rendered/text selection + copy | upstream: rendered_selection.rs, text_selection.rs, clipboard_copy/ | occx: codex_transcript_reflow_motion, codex_clipboard_backend | method: Pty_key_sequence, Byte_stream; input: mouse drag, double/triple click, copy key, OSC52 under tmux/screen/ssh | known deviation: clipboard backend platform oracles; 400ms multi-click window
17. external editor handoff | upstream: external_editor.rs, tui.rs (with_restored) | occx: codex_clipboard_editor, codex_tui_event_loop | method: Pty_key_sequence, Byte_stream; input: Ctrl-G with VISUAL/EDITOR set/unset/failing; KeepScreen repaint | known deviation: editor is host program; use scripted fake editor
18. keymap setup + conflict detection | upstream: keymap.rs, keymap_setup/ | occx: codex_keymap, codex_keymap_chords_leader, codex_keymap_conflict_validation | method: Pty_key_sequence, Golden_snapshot; input: rebind flows, chord conflicts, vim mode toggles | known deviation: none known
19. vim composer mode | upstream: bottom_pane/textarea.rs (vim), vim_search.rs | occx: codex_vim | method: Pty_key_sequence; input: Esc/i/a, motions, operators, /search, undo | known deviation: word-motion UAX #29 approximation
20. picker: resume/model/theme/skills | upstream: resume_picker.rs, bottom_pane/list_selection_view.rs, theme_picker.rs | occx: codex_picker, codex_picker_scroll_theme_status, codex_theme | method: Pty_key_sequence, Pty_narrow_resize; input: type-to-filter, PgUp/PgDn, preview pane, Enter/Esc | known deviation: resume data depends on seeded sessions fixture
21. emoji picker + shortcodes | upstream: bottom_pane/emoji_picker.rs (emojis crate) | occx: codex_emoji_data, codex_emoji_rgi, codex_emoji_registry | method: Pty_key_sequence, Golden_snapshot; input: search by name/shortcode, skin-tone variants, common list | known deviation: emojis 0.9.1 table completeness is a crate-data deciding case
22. notifications OSC9 / bell | upstream: notifications/, terminal_capabilities.rs | occx: codex_notifications, codex_terminal_title_status | method: Byte_stream, Platform_oracle; input: turn complete focused/unfocused under Ghostty/tmux/plain | known deviation: Ghostty 255-byte cap + focused suppression; terminal oracle
23. motion: shimmer/spinner/reduced | upstream: motion.rs, shimmer.rs, summary_shimmer.rs, screen_reader.rs | occx: codex_transcript_reflow_motion | method: Pty_screen, Platform_oracle; input: working state frames; animations off; screen-reader seeding | known deviation: frame timing wall-clock; AT-SPI/Orca/VoiceOver platform oracles
24. terminal palette / colour quantisation | upstream: terminal_palette.rs, color.rs | occx: codex_precision_palette_motion, codex_precision_clock_color_goal | method: Byte_stream, Golden_snapshot; input: OSC 10/11 replies, 256/16-colour TERM, theme switch | known deviation: f32 Lab distance recomputed; terminal reply fixtures needed
25. hyperlinks OSC8 + web link display | upstream: terminal_hyperlinks.rs, terminal_capabilities.rs | occx: codex_terminal_title_status (display verdict), codex_url_whatwg | method: Byte_stream, Pty_screen; input: markdown links, file links, bare URLs per terminal name | known deviation: direct vs multiplexer detection; WHATWG URL corners
26. image rendering / transcript images | upstream: transcript_image.rs, image_decode/, pets/ | occx: codex_history_display, codex_tui_event_loop | method: Pty_screen, Byte_stream, Platform_oracle; input: kitty/sixel/iTerm image protocols, resize retention, pet draw | known deviation: graphics protocol support is terminal oracle; sixel forget on alt-screen
27. pager overlay / transcript view | upstream: pager_overlay/, transcript_view.rs, app_backtrack/ | occx: codex_onboarding_resume_pager, codex_analytics_backtrack_panels | method: Pty_key_sequence, Pty_narrow_resize; input: Ctrl-T transcript, scroll/search, Esc restore | known deviation: owned vs terminal transcript mode (transcript_mode.rs)
28. session lifecycle: new/resume/fork/archive | upstream: app/session_lifecycle.rs, session_*.rs | occx: codex_app_state, codex_app_event_dispatch | method: Pty_key_sequence, Golden_snapshot; input: /new /resume /fork /archive with seeded sessions | known deviation: app-server session bodies are other tracks' surfaces
29. thread routing / multi-agent overview | upstream: app/thread_routing.rs, multi_agents*.rs | occx: codex_app_event_thread_session, codex_chatwidget_realtime_plugins | method: Pty_screen, Pty_key_sequence; input: agent switch keys, overview list, thread colour assignment | known deviation: FNV-1a thread colour transcribed; seed data fixture
30. realtime voice surface | upstream: realtime_call.rs, live_call.rs, system_sleep.rs | occx: codex_realtime_voice, codex_realtime_transport, codex_terminal_title_status | method: Pty_screen, Platform_oracle; input: call start/stop UI states; system sleep during call | known deviation: audio/transport not exercised; sleep monitor platform oracle
31. update prompt / version notice | upstream: updates.rs, update_versions.rs, updates_cache.rs | occx: codex_terminal_title_status | method: Pty_screen, Golden_snapshot; input: seeded version.json: newer/dismissed/source-build; daemon version mismatch | known deviation: network check deferred; cache-file fixtures only
32. workspace headline / backend banners | upstream: workspace_messages.rs, backend_banners/ | occx: codex_terminal_title_status, codex_backend_banner | method: Pty_screen, Pty_narrow_resize; input: headline present/archived/disabled; banner rotation | known deviation: 5min refresh timer; compare settled frame
33. subscription / account labels | upstream: subscription.rs, status card account row | occx: codex_terminal_title_status, codex_status_card | method: Golden_snapshot, Pty_screen; input: each PlanType x status/analytics surface | known deviation: KnownPlan display names from protocol crate
34. goal display + elapsed | upstream: goal_display.rs, goal_files.rs | occx: codex_precision_clock_color_goal, codex_app_info_backend_cli | method: Pty_screen, Golden_snapshot; input: goal active/paused/complete, elapsed boundaries | known deviation: clock injection needed for boundary frames
35. clock format locale | upstream: clock_format.rs | occx: codex_precision_clock_color_goal | method: Golden_snapshot, Platform_oracle; input: LC_ALL/LC_TIME/LANG matrix, C locale, %X patterns | known deviation: glibc vs musl locale data is host-library oracle
36. width: CJK/emoji/combining/ambiguous | upstream: width.rs, wrapping.rs, line_truncation.rs | occx: codex_unicode_width, codex_width_line_truncation, codex_precision_table_text | method: Pty_narrow_resize, Golden_snapshot; input: mixed-width transcript at widths 20/21/40; ambiguous-width probe | known deviation: unicode-width crate table; per-grapheme cell width
37. bidi / RTL layout | upstream: render/ (bidi), text_formatting.rs | occx: codex_bidi_paragraph, codex_bidi_masking, codex_precision_table_text | method: Pty_screen, Golden_snapshot; input: Hebrew/Arabic mixed lines, lam-alef, RTL shimmer | known deviation: unicode-bidi class ranges approximated
38. centre-truncate path / document labels | upstream: text_formatting.rs, line_truncation.rs | occx: codex_precision_table_text | method: Golden_snapshot, Pty_narrow_resize; input: long paths in header/tabs at widths 10..40 | known deviation: combo-order search transcribed; grapheme approximation
39. JSON compact formatting in cells | upstream: text_formatting.rs (format_json_compact) | occx: codex_precision_table_text | method: Golden_snapshot; input: nested/empty/primitive JSON tool args | known deviation: serde_json Value sorts keys (BTreeMap) unless preserve_order; number formatting
40. feedback / diagnostics surfaces | upstream: feedback_archive.rs, debug_config.rs | occx: codex_feedback_archive, codex_analytics_backtrack_panels | method: Pty_key_sequence, Golden_snapshot; input: /feedback flow, debug config dump | known deviation: archive contents include host paths; normalize before diff
41. daemon present / remote control banners | upstream: daemon_*.rs, remote_control.rs | occx: codex_daemon_menu_presentation, codex_remote_control | method: Pty_screen; input: daemon connected/stale/version-mismatch states | known deviation: daemon lifecycle is another track; tui presentation only
42. guardian / auto-review transcript | upstream: guardian transcript surfaces, auto_review_denials.rs | occx: codex_guardian_transcript | method: Pty_screen, Golden_snapshot; input: denial rows, expanded reasoning | known deviation: none known
43. empty-state animation / turn tip / tooltips | upstream: empty_state_animation/, turn_tip.rs, tooltips.rs | occx: codex_terminal_title_status, codex_analytics_agent_panels | method: Pty_screen, Pty_narrow_resize; input: empty composer frames, tip row fits/clips at narrow width | known deviation: animation timing wall-clock; tip exposure recorded on draw only
44. shortcut help overlay | upstream: shortcut_help.rs, footer_hint.rs | occx: codex_app_info_backend_cli, codex_bottom_pane_small_views | method: Pty_key_sequence, Pty_narrow_resize; input: ? overlay, footer hint rotation, modifier latch | known deviation: none known
45. terminal size telemetry buckets | upstream: terminal_size_telemetry.rs | occx: codex_terminal_title_status | method: Golden_snapshot; input: width/height boundary matrix 0/39/40/79/80/239/240/479/480 | known deviation: counter emission itself is metrics-track surface
46. panic / restore paths | upstream: tui.rs, tui_panic_tests.rs | occx: codex_tui_event_loop, codex_frame_sync | method: Byte_stream, Pty_screen; input: panic during draw, Ctrl-C, suspend/resume (SIGTSTP) | known deviation: restore order transcribed; signal timing races
47. mouse capture / scroll / click replay | upstream: tui.rs, rendered_selection.rs, app event dispatch | occx: codex_transcript_reflow_motion, codex_app_event_payload | method: Pty_key_sequence, Byte_stream; input: wheel scroll, click focus, drag select, capture toggle | known deviation: mouse protocol is terminal oracle
48. config panel / settings popups | upstream: config_panel/, chatwidget popups | occx: codex_chatwidget_realtime_plugins, codex_bottom_pane_request_input | method: Pty_key_sequence, Pty_narrow_resize; input: open each settings popup, change value, Esc/Enter | known deviation: config persistence is config-track surface

## Live-body / daemon / hyperlink / scan round 18 (2026-12-23 night, T7 continuation 18)

Transcription + registration only per user hard rule
(until 2026-12-24 07:36 CST: no online/network
testing, no login/dialogue testing, no debugging, no
pty capture, no differential execution). Only
`occx/lib/tui/` touched; no git commit/push. Build
sanity: `TMPDIR=~/.cache/tmp dune build -j 2
--build-dir ~/.cache/occx-tui-r18 occx/lib/tui` passes
clean (one comment-lexing fix in codex_precision_hyperlink_diff).
No tests run. Inventory unchanged (936 surface / 593
test / 0 stub); this round closes round 17's named
remainders: system_sleep platform bodies,
terminal_hyperlinks full body, tooltips/empty-state
animation bodies -- plus markdown-copy clipboard
semantics, daemon/remote-control presentation, /diff
precision, crate goldens, scan expansion.

Result: 7 new modules, 3,145 lines; lib/tui now 124
.ml files, 84,327 lines. New-file cap review:
sleep_blossom_tooltip 900, markdown_copy_selection 701,
daemon_remote_presentation 490, precision_hyperlink_diff 511, diff_scan_sleep_daemon 219,
goldens_sleep_tooltip 200, integrator_sleep_stage 124 -- all
<= 2000. Stock over-cap files untouched.

New modules (task area -> semantics):
- codex_sleep_blossom_tooltip (900): live本体. system_sleep
  mailbox (replace re-send, begin clears, publish
  first-wins+always wake) + linux logind body
  (generation invalidation, held-fd drop, denied names,
  acquire retry 1..30s, PrepareForSleep transition,
  1s cleanup, 250ms job-control wait, monitor active
  gate) + macos powerd (capabilities-zero, kernel
  last_sleep ticks/timebase, observe >=started,
  notify registration plan) + windows callback
  (PBT_APMSUSPEND only, unregister iff nonzero) +
  fallback; empty-state blossom (eligible/spin/fade
  visible-time clock, replay click gate, first-screen
  stage geometry 21/14 rows, paint colour plan
  Ansi256 4-bit cache/dim rule, sequence smootherstep/
  static opacity, policy startup-cell allowlist,
  lighting terminal+shade formula, geometry/renderer
  constants + frame plan morph/spin/bevel/scale-fit/
  pose cache); tooltips (57-tip pool verbatim from
  assets/tooltips.txt, app tooltip platform gates,
  preferred 8/10 promotion, {key:context.action}
  padded-code-span render + skip rules, announcement
  parse/select last-matching/date/version/plan/os,
  prewarm cache plan, 2s fetch timeout).
- codex_markdown_copy_selection (701): clipboard/editor.
  markdown_copy (quote_content, SelectionOutput prefix/
  dedent/checkbox, Inline order + from_event link gate,
  CopyLine push depth-64/literal/formatted-path/run
  merge, render code-fence padding/delimiter/link
  destination escaping/heading/escape, append_inline
  entity boundary, has_visible_markup, block ancestry
  stack cap, selection gates literal/quote/rich/table/
  code, separator hard-break rule, table plan) +
  clipboard_html event transform (raw HTML escaped,
  image alt only, rejected link dest appended) +
  editor error vocabulary.
- codex_daemon_remote_presentation (490): daemon/remote呈现.
  daemon_startup exclusions + config-override allowlist
  + WSL DrvFS magic + compatibility feature-keep rule/
  wordings; daemon_telemetry outcome/tags/launch
  unconfirmed; daemon_recovery decide/header/feature
  lines (3+more)/items/initial-Cancel; daemon_menu
  status/unavailable/items/confirm headers; remote
  control menu/retry-disable/pairing view (code runtime,
  Debug redacted), local-daemon plan, pending/timeout/
  saved-preference/mutation-error wordings, minimum
  version + settings path/key.
- codex_precision_hyperlink_diff (511): 精度边角. terminal_hyperlinks
  full non-bidi body (origin/source equality, reader
  destination location suffix, safe extensions + trusted
  lexical gate, preview/reader/file-url verdicts,
  viewed-image gate, destination sanitized 8KiB/web/
  trusted/markdown policy, sidebar/interaction gates,
  source_text_width per-grapheme, clip/prefix/project
  columns, detected-link overlap + truncated token,
  push_link_range merge, web_link_ranges +
  trailing_url_end balances incl ?-closer rule, OSC8/
  strip, decorate transition, buffer-mark plan) +
  /diff precision (exit-1 acceptance, vanished
  untracked, warnings, format_diff headings, probe
  errors). Registered approximations: C1 control byte
  filter, grapheme-index suffix scan byte-level.
- codex_goldens_sleep_tooltip (200): 25 deciding cases,
  17 recomputed pins, upstream test counts (tooltips
  14, hyperlinks 18, empty-state 8, linux sleep 5,
  macos sleep 2).
- codex_diff_scan_sleep_daemon (219): 24 NEW scan entries
  (49-72 cumulative), validators incl. disjoint from
  round-17 surfaces; see registry below.
- codex_integrator_sleep_stage (124): cumulative aliases
  rounds 11-18 (+7) validated as data, stage 18
  Tui_sleep_blossom_tooltip_daemon_hyperlink_scan,
  effect notes, scan/golden aggregation, checklist
  (4 done tui-side / 4 awaiting integrator / 3
  post-hard-rule).

照抄登记 (copied 1:1, masking later per user rule):
logind destination/path/interface/signal + inhibit
args, macOS notify name + power key + sysctl name,
blossom constants/lighting coefficients/path bounds,
57 tooltip strings + app-tooltip/announcement URL,
daemon/remote wording + exclusion strings + settings
key/path + minimum version, safe workspace extensions,
OSC8 byte shape, /diff warning/heading strings,
upstream test counts. No credential values in this
round's sources (pairing code is a runtime value,
redacted upstream, not recorded).

ococ reuse (header-named, no dune dep per CONTRACT
section 6): mini/mini_live loop+footer+scrollback,
tui_notty paint/events/OSC/mouse, tui_input
editor/selection/grapheme, tui_dialog picker,
permission.ml hybrid Once/Always/Reject confirmation
shape, tui_util width/grapheme engine carried in
Codex_buffer_grapheme_diff (reused in precision_hyperlink_diff). ococ has
no logind/powerd/Win32 sleep, blossom renderer,
announcement tips, semantic copy annotations,
daemon/remote control, or hyperlink trust policy;
new-written codex surface. Estimate: 0 lines moved.

Remaining long tail (depth, not stub-registered):
actual captures behind every deciding case and scan
entry (post-hard-rule), blossom SVG path strings +
geometry field raster byte-exactness (bounds/constants
pinned, path capture registered), markdown_copy table
grid geometry exactness, hyperlink paragraph/source
submodule depth beyond bidi masking, integrator root
edits (aliases/stages/effects data ready in
codex_integrator_sleep_stage), daemon lifecycle +
app-server session bodies (other tracks), selftest
run, login/dialogue flows -- deferred by instruction.

## Differential scan registry additions (round 18, registered not executed)

Method key and global deviations as round 17 registry
above. 24 new entries (49-72 cumulative), mirrored as
data in codex_diff_scan_sleep_daemon:

49. system sleep linux logind inhibitor | upstream: system_sleep/linux.rs, system_sleep.rs | occx: codex_sleep_blossom_tooltip | method: Platform_oracle, Byte_stream; input: voice call + PrepareForSleep true/false, denied inhibit, Ctrl-Z during acquire | known deviation: logind/D-Bus host oracle; 1s cleanup, 250ms job-control wait
50. system sleep macos powerd observation | upstream: system_sleep/macos.rs | occx: codex_sleep_blossom_tooltip | method: Platform_oracle; input: capabilities 0/non-zero, kernel sleep before/after start, coalesced wake | known deviation: IOKit/notify + mach clock macOS oracle
51. system sleep windows suspend callback | upstream: system_sleep/windows.rs | occx: codex_sleep_blossom_tooltip | method: Platform_oracle; input: PBT_APMSUSPEND vs other, register failure, drop | known deviation: Win32 power oracle
52. empty-state blossom settled pose | upstream: empty_state_animation.rs, renderer.rs | occx: codex_sleep_blossom_tooltip | method: Pty_screen, Pty_narrow_resize, Golden_snapshot; input: fresh thread widths 40/80/120 settled frame | known deviation: Braille raster + lighting floats; .snap decides
53. empty-state blossom replay click | upstream: empty_state_animation.rs handle_mouse | occx: codex_sleep_blossom_tooltip | method: Pty_key_sequence, Pty_narrow_resize; input: click stage/outside/drafting, resize mid-replay | known deviation: 50ms frame wall-clock
54. empty-state fade static mark | upstream: sequence.rs, policy.rs | occx: codex_sleep_blossom_tooltip | method: Pty_screen, Golden_snapshot; input: Animated/Faded/hidden transitions, startup cells | known deviation: 400ms smootherstep fade
55. tooltip pool + key placeholder | upstream: tooltips.rs, assets/tooltips.txt | occx: codex_sleep_blossom_tooltip | method: Pty_screen, Pty_narrow_resize, Golden_snapshot; input: seeded pick, unbound {key:...}, leader label, narrow wrap | known deviation: RNG seed injection; keymap labels config track
56. announcement tip selection | upstream: tooltips.rs announcement | occx: codex_sleep_blossom_tooltip | method: Golden_snapshot, Platform_oracle; input: TOML matrix date/version/plan/os, last matching | known deviation: network prewarm deferred; fixtures only
57. desktop app tooltip platform gate | upstream: tooltips.rs app_tooltip | occx: codex_sleep_blossom_tooltip | method: Platform_oracle, Pty_narrow_resize; input: OS/display/WSL matrix, 8/10 promotion | known deviation: DISPLAY/WAYLAND/WSL env oracle
58. markdown copy selection markup | upstream: markdown_copy.rs | occx: codex_markdown_copy_selection | method: Pty_key_sequence, Golden_snapshot; input: select bold/link/code/heading, partial, nested | known deviation: balanced markup, entity boundary
59. markdown copy quote/table/task | upstream: markdown_copy.rs, table.rs, block.rs | occx: codex_markdown_copy_selection | method: Pty_key_sequence, Pty_narrow_resize, Golden_snapshot; input: quote-only, table rectangle, checkbox, code in quote | known deviation: table grid golden
60. clipboard html rich copy | upstream: clipboard_html.rs | occx: codex_markdown_copy_selection | method: Golden_snapshot, Platform_oracle; input: raw HTML, image alt, rejected dest, nested links | known deviation: pulldown-cmark HTML shape
61. daemon startup exclusion matrix | upstream: daemon_startup.rs | occx: codex_daemon_remote_presentation | method: Golden_snapshot, Pty_screen; input: no-daemon/oss/profile/overrides/loader/strict/bypass | known deviation: config-track parsing; order pinned
62. daemon compatibility restart prompt | upstream: daemon_startup.rs, daemon_recovery.rs | occx: codex_daemon_remote_presentation | method: Pty_key_sequence, Pty_narrow_resize; input: feature mismatch, managed/unmanaged, Cancel default, restart+recheck | known deviation: daemon lifecycle other track
63. daemon menu + confirmations | upstream: app/daemon_menu.rs | occx: codex_daemon_remote_presentation | method: Pty_key_sequence, Pty_narrow_resize; input: remote/no-cli/policy states, confirm Esc/Enter | known deviation: package/policy verdicts injected
64. daemon telemetry outcome tags | upstream: daemon_telemetry.rs | occx: codex_daemon_remote_presentation | method: Golden_snapshot, Platform_oracle; input: lifecycle outcomes, drop unrecorded | known deviation: counter metrics-track
65. remote control menu states | upstream: app/remote_control.rs menu/pairing | occx: codex_daemon_remote_presentation | method: Pty_key_sequence, Pty_narrow_resize; input: disabled/enabled/retry/no-daemon, Add device gating | known deviation: pairing code runtime, redacted
66. remote control operation errors | upstream: app/remote_control.rs handle/run | occx: codex_daemon_remote_presentation | method: Pty_screen, Golden_snapshot; input: pending, timeout, auth/managed, saved-pref mismatch | known deviation: 30s timeout; verification other track
67. hyperlink destination policy | upstream: terminal_hyperlinks.rs destinations | occx: codex_precision_hyperlink_diff | method: Byte_stream, Golden_snapshot; input: http/https/file/thread, 8KiB cap, controls, hostless | known deviation: WHATWG corners; only web/trusted OSC8
68. trusted workspace file links | upstream: terminal_hyperlinks.rs TrustedWorkspaceFile | occx: codex_precision_hyperlink_diff | method: Platform_oracle, Byte_stream; input: dot components, symlink escape, ext change, image symlink | known deviation: canonicalize/filesystem oracle
69. bare URL detection trailing punctuation | upstream: terminal_hyperlinks.rs web_link_ranges | occx: codex_precision_hyperlink_diff | method: Pty_screen, Golden_snapshot; input: balanced parens, ? closer, leading punct, lam-alef | known deviation: per-grapheme source width
70. hyperlink wrap remap fragments | upstream: terminal_hyperlinks.rs remap_* | occx: codex_precision_hyperlink_diff | method: Pty_narrow_resize, Byte_stream; input: link split widths 20/40, prefix, repeated labels | known deviation: legacy vs source-range projection
71. hyperlink buffer marking wide cells | upstream: terminal_hyperlinks.rs mark_buffer/decorate | occx: codex_precision_hyperlink_diff | method: Byte_stream, Pty_narrow_resize; input: wide glyph, dakuten, Skip cells, scroll, cyan-underlined | known deviation: ForcedWidth vs ratatui diff
72. git diff warnings + headings | upstream: get_git_diff.rs | occx: codex_precision_hyperlink_diff, codex_git_diff_command | method: Pty_screen, Pty_narrow_resize, Golden_snapshot; input: staged/unstaged/vanished/unavailable/subdir | known deviation: git host oracle; warnings before headings

## Blossom/table/worker/hyperlink/daybreak/vis round 19 (2026-12-23 night, T7 continuation 19)

Transcription + registration only (hard rule until
2026-12-24 07:36 CST; no network/login/debug/pty/
differential/build). Only `occx/lib/tui/`; no commit/
push. Inventory unchanged (936/593/0); closes r18
remainders (blossom paths/field, table grid, hyperlink
paragraph/source) + worker/wsl/primary, daybreak, vis.
Result: 6 new modules, 2,893 lines; lib/tui 130 .ml.
Cap review: clipboard_copy_grid 1002 (max), precision_hyperlink_daybreak
870, blossom_geometry 565, diff_scan_blossom_clipboard 209, goldens_blossom_daybreak 134,
integrator_blossom_stage 113 -- all <= 2000; stock untouched.

New modules:
- codex_blossom_geometry (565): live本体. paths.rs CODEX
  (1030 chars) + OPENAI (3912 chars) verbatim + bounds;
  geometry GRID 160/EXTENT 1.08/STEP, Path number
  scanner, segments M/L/H/V/Z/C normalisation,
  crossings half-open winding, blossom_coverage
  8-sample ink, field chamfer signed distance,
  FIELDS lazy; lighting terminal light/dark + shade
  diffuse/bounce/edge/gloss; sequence smootherstep/
  static opacity/spin; policy startup-cell allowlist.
- codex_clipboard_copy_grid (1002): clipboard/editor.
  markdown_copy block stack (kind/labels, depth-64
  link cap, ancestry) + table (cell_at grid/record,
  cell_range, grid_cell_column, append projection,
  render merge/standalone-literal/rectangle-escape/
  pipe-table); clipboard worker (5s setup, busy
  PRIMARY retain, read queueing, timeout/stopped
  vocabulary), WSL clip/PowerShell writer plans +
  error vocabulary, PRIMARY local-only plans.
- codex_precision_hyperlink_daybreak (870): 精度边角. hyperlink
  source (LogicalLineSource, from_spans, styled_range
  patch order, wrapped prefix accounting) + paragraph
  (HyperlinkText/Paragraph trim=false scroll, Rows
  clip/height, mark_cells clamp, OSC8 cell marking
  8192 cap/Skip/ForcedWidth); daybreak (program per
  turn, side-chat Standard, notice switch exclusions,
  availability); inline visualization (directive/
  content-reference parse, resolve/link gates,
  needs_viewer, rewrite, labels/placeholder) + viewer
  (CSP/shell verbatim, escape_html, render_fragment,
  materialize gates/errors).
- codex_goldens_blossom_daybreak (134): 20 deciding cases,
  7 recomputed pins, upstream test counts
  (empty-state 8, table 1, worker 12, wsl 2,
  daybreak 4, inline-vis 20).
- codex_diff_scan_blossom_clipboard (209): 24 NEW scan entries
  (73-96 cumulative), validators incl. disjoint from
  rounds 17-18 surfaces; see registry below.
- codex_integrator_blossom_stage (113): cumulative aliases
  rounds 11-19 (+6) validated as data, stage 19
  Tui_blossom_table_worker_hyperlink_daybreak_vis_scan,
  effect notes, scan/golden aggregation, checklist
  (4 done tui-side / 4 awaiting integrator / 3
  post-hard-rule).

照抄登记 (copied 1:1, masking later per user rule):
CODEX/OPENAI SVG path strings + bounds, blossom/
lighting coefficients, daybreak wording + excluded
model names + gpt-reserve, inline-vis prefixes/
placeholder/unavailable wording, viewer FRAME_CSP +
SHELL_STYLE + sandbox shape, PowerShell writer
signature, clipboard/worker/wsl/primary error
wording, OSC8 byte shape, upstream test counts.
No credential values in this round's sources.

ococ reuse (header-named, no dune dep per CONTRACT
section 6): mini/mini_live loop+footer+scrollback,
tui_notty paint/events/OSC/mouse, tui_input
editor/selection/grapheme, tui_dialog picker,
permission.ml hybrid Once/Always/Reject confirmation
shape, tui_util width/grapheme. ococ has no vector
logo field, semantic table copy, clipboard worker
leases/WSL/PRIMARY routing, hyperlink source
projection, Daybreak, or inline-vis; new-written
codex surface. Estimate: 0 lines moved. Registered
approximations: f32 storage via explicit rounding,
Arc identity as int/text equality, ratatui Style as
tags, bidi levels/Url/UUID/pulldown ranges injected.

Remaining long tail: captures behind deciding cases/
scan entries (post-hard-rule), sidebar chooser/file/
tab/image, device_login, blossom Braille raster
byte-exactness, integrator root edits (data in
root19), daemon/app-server (other tracks), selftest,
login/dialogue -- deferred.

## Differential scan registry additions (round 19, registered not executed)

Method/deviations as r17. 24 new (73-96), in scan19:
73-76 blossom coverage/field/lighting/sequence;
77-80 markdown copy block/table hit/rectangle/merge;
81-86 clipboard worker busy/setup/read, wsl clip/
powershell, primary local; 87-90 hyperlink paragraph
scroll/rows/source/cell marking; 91-93 daybreak turn/
side-chat/notice; 94-96 inline-vis rewrite/viewer/
resolve. (Full upstream/occx/
method/input/deviation per entry in codex_diff_scan_blossom_clipboard.)

## Braille/device/sidebar/file/image round 20 (2026-12-23 night, T7 continuation 20)

Transcription + registration only (hard rule until
2026-12-24 07:36 CST; no network/login/debug/pty/
differential). Only `occx/lib/tui/`; no commit/push.
Build sanity: `TMPDIR=~/.cache/tmp dune build -j 2
--build-dir ~/.cache/occx-tui-r20 occx/lib/tui` passes
clean. Inventory unchanged (936/593/0); closes r19
remainders (sidebar chooser/file/tab/image,
device_login, blossom Braille raster byte-exactness).
Result: 6 new modules, 2,580 lines; lib/tui 136 .ml,
92,380 lines incl selftest. Cap review: sidebar_chooser_tabstrip
1011 (max), precision_sidebar_file_image 628, braille_device_login 476,
diff_scan_braille_sidebar 212, goldens_braille_sidebar 139, integrator_braille_stage
114 -- all <= 2000; stock untouched.

New modules:
- codex_braille_device_login (476): live本体. renderer.rs
  Braille frame (60x24 cap, DOT_BITS, mulberry32
  constants, smooth spin/morph/blend, wobble/tilt,
  bevel, 800x550 pixel fit + HiDPI, pose cache,
  f32 shape blend/depth, surface warp + normal
  renormalise, rotations, perspective 4.4, front/
  back + side-wall layers, per-cell dot mask + rgb
  averaging) reusing blossom_geometry fields/lighting;
  device_login.rs (should/needs gate, config method,
  resume provider selection, read outcome + older-
  server probe, cancel 1s, event handling incl
  -32000 reject, lagged/disconnect wording).
- codex_sidebar_chooser_tabstrip (1011): sidebar_chooser.rs +
  file_list.rs + sidebar_tab_strip.rs. Tab targets
  (add/hide reserve, preferred clamp 12..22, gap,
  overflow gutters, spare-width close cells, style
  plan, glyphs); chooser index layout (new/chats/
  retry/agents/files), ChoiceRows geometry/headers/
  subtitles, scroll top/wheel, navigate_rows (page/
  jump/disabled skip), row/footer targets, footer
  hint plan, file-path areas/wrap/scroll/paint,
  paint strings, scroll arrows; Directory (returning/
  replace restore-by-name/navigate/wheel/visible/
  hints/symbols).
- codex_precision_sidebar_file_image (628): 精度边角. sidebar_file.rs
  default/transcript action extension matrix,
  LocalFile matches/actions labels, from_metadata
  viewer table + safe extensions + 50MiB image
  Preview + exec/control clearing, for_preview;
  macOS perform plan (viewer allowlist, alias,
  identity/cancel, installed-viewer prefixes);
  linux portal plan (guarded open errors, version>=3,
  method/ask, outcome codes, watch-end close rule,
  120s/1s); windows plan (component rules, 8MiB
  SidebarOnly/Default, pin gate, reveal/notepad/
  browser/shell-open, 5s idle wait); sidebar_image.rs
  supports/decode label/768 thumbnail, paint geometry
  (rows cap 6 tmux, cell default (8,16) non-sixel,
  KittyLocalFile direct, sixel 160x80 box, scale/
  ceil/centre, fitted cache key).
- codex_goldens_braille_sidebar (139): 22 deciding cases,
  6 recomputed pins, upstream test counts
  (sidebar_image 3, device_login 6, linux 3,
  windows 4, macos 3).
- codex_diff_scan_braille_sidebar (212): 24 NEW scan entries
  (97-120 cumulative), PTY size/keys named per TUI
  entry, validators incl disjoint from r17-19.
- codex_integrator_braille_stage (114): cumulative aliases
  rounds 11-20 (+6) validated as data, stage 20
  Tui_braille_device_sidebar_file_image_scan, effect
  notes, scan/golden aggregation, checklist
  (4 done tui-side / 4 awaiting integrator /
  3 post-hard-rule).

照抄登记 (copied 1:1, masking later per user rule):
Braille constants/DOT_BITS/coefficients, device-login
wording + reject code, chooser/tab/directory strings
+ glyphs + thresholds, file extension matrices +
safe extensions, macOS viewer paths, portal names/
wording/timeouts, windows labels/caps, image label
shape + protocol boxes, upstream test counts. No
credential values in this round's sources.

ococ reuse (header-named, no dune dep per CONTRACT
section 6): mini/mini_live loop+footer+scrollback,
tui_notty paint/events/OSC/mouse/image lifecycle,
tui_input editor/selection/grapheme, tui_dialog
picker, permission.ml hybrid Once/Always/Reject
confirmation shape, tui_util width/grapheme. ococ
has no Braille logo renderer, gateway device login,
sidebar chooser/tab strip, desktop file handoff, or
sidebar image document; new-written codex surface.
Estimate: 0 lines moved. Registered approximations:
f32 storage via explicit rounding, Style as tags,
ThreadId/Uuid/PathUri as strings, keymap hints and
metadata/image decode injected, textwrap separator
wrap approximated, platform calls as plans.

Remaining long tail: captures behind deciding cases/
scan entries (post-hard-rule), app/sidebar*.rs
orchestration bodies (document/subagents/visibility/
loading/input, ~7k lines upstream), integrator root
edits (data in root20), daemon/app-server (other
tracks), selftest, login/dialogue -- deferred.

## Differential scan registry additions (round 20, registered not executed)

Method/deviations as r17. 24 new (97-120), in scan20:
97-100 blossom braille settled/morph/pixel-fit/colour;
101-104 device login gate/provider/probe/events;
105-113 chooser layout/waiting/discovery/footer/path/
mouse, tab overflow/styles, directory list;
114-120 file action/viewer/macos/linux/windows,
image paint/decode. (Full upstream/occx/method/
PTY-size+keys/deviation per entry in codex_diff_scan_braille_sidebar.)

## App/sidebar orchestration round 21 (2026-12-23 night, T7 continuation 21)

Transcription + registration only (hard rule until
2026-12-24 07:36 CST; no network/login/debug/pty/
differential). Only `occx/lib/tui/`; no commit/push.
Build sanity: `TMPDIR=~/.cache/tmp dune build -j 2
--build-dir ~/.cache/occx-tui-r21 occx/lib/tui` passes
clean. Inventory unchanged (936/593/0); closes r20
remainder app/sidebar*.rs orchestration bodies
(document/subagents/visibility/loading/input).
Result: 7 new modules, 3,900 lines; lib/tui 143 .ml,
93,700 lines incl selftest. Cap review: sidebar_document
1131 (max), sidebar_orchestration 1116, sidebar_input_files 693,
sidebar_subagents 469, diff_scan_sidebar_document 214, goldens_sidebar_document 162,
integrator_sidebar_stage 115 -- all <= 2000; stock untouched.

New modules:
- codex_sidebar_orchestration (1116): sidebar.rs +
  sidebar_visibility.rs + sidebar_close.rs +
  sidebar_model_documents.rs. Pane state (content/
  focus/hidden/tabs/visits/choices/discovery/opening/
  creation/close/documents), show vs restore_content,
  reset/restore choice, set/invalidate discovery,
  update_saved_chats order, document_title depth +
  collision numbering, hide/dismiss/remove_chat/
  remove_choice/chat_ready, parent/focus/panel gates,
  paint/content layout decisions (MIN_SPLIT_WIDTH
  100, GAP 1), link follow origin/settle + return
  steps, hide/restore decisions, model-document
  queue gate, close/archive losses + confirmation
  geometry/keys + execute destination + notification
  reconciliation, defer-side-startup + title tracking.
- codex_sidebar_document (1131): sidebar_document.rs
  + desktop_request/diff/footer/image_actions/
  open_error/path_actions/watch. Document/source/
  access/state, navigate folder visits/back, loaded
  limits (1MiB, 10000 lines, MAX_MODEL_DOCUMENTS 8),
  source_target, decode/model-load decisions, open
  existing/compatible/cap/remember, refresh snapshot,
  paint plan + footer rows, reading hints, image
  unavailable layout (BUTTON_WIDTH 21), open-error
  headings/hints, desktop request deadline/advance
  (10s/4s), diff chunks (128 lines) + reuse/finish,
  path actions copy feedback (5s)/labels/guards,
  watch status/folder caps (2048, 1MiB, 3s)/cloud/
  windows poll (5s/3s), document input dispatch order.
- codex_sidebar_subagents (469): sidebar_subagents.rs
  + sidebar_agent_status.rs. State active/done/
  supersedes/labels, thread/turn/collab mapping,
  observe + visit_item, parked child confirmation,
  chooser_rows sort/selectable/status, docked input,
  close/open rollback, link root, register/confirm,
  restore outcomes, seed discovered, discovery queue,
  collab receiver decisions.
- codex_sidebar_input_files (693): sidebar_input.rs +
  sidebar_input_chooser.rs + sidebar_files.rs +
  sidebar_loading.rs. Pointer press/release equality
  + strip wheel + target actions, chooser decode
  (wheel +-3, p path, waiting gate) + execute guards
  (invisible/stale revision+choice) + open target
  resolution + creation execute, files inventory
  (LINK_SCAN_WIDTH 100, page limit 100, valid path
  4096, extend/promote/merge_history confirmed/cached,
  patch/image rows, preview-unavailable wording,
  scan/notice gates), saved-chat flights (cap 2,
  preparing/created/abandon/observe, wants/waiting,
  open/finish/close-check/release decisions).
- codex_goldens_sidebar_document (162): 26 deciding cases,
  7 recomputed pins, upstream test counts
  (agent_status 4, document 9, files 9,
  open_in_codex 1, windows_preview 2, cloud 2,
  diff 2, path_actions 8, chooser_hover 1,
  file_path 7).
- codex_diff_scan_sidebar_document (214): 24 NEW scan entries
  (121-144 cumulative), PTY size/keys named per TUI
  entry, validators incl disjoint from r17-20.
- codex_integrator_sidebar_stage (115): cumulative aliases
  rounds 11-21 (+7) validated as data, stage 21
  Tui_sidebar_app_document_subagents_input_scan,
  effect notes, scan/golden aggregation, checklist
  (4 done tui-side / 4 awaiting integrator /
  3 post-hard-rule).

照抄登记 (copied 1:1, masking later per user rule):
MIN_SPLIT_WIDTH/GAP, close/archive loss + message
wording + labels + hints, model-document warning,
document limits + Snapshot/open-live/back/close/
refreshing wording, image unavailable messages +
button width, open-error headings/hints + fs method
names, desktop/copy error + feedback wording +
timeouts, diff empty/not-repo/runner wording + chunk
size, agent state glyphs/labels + loading/unavailable
wording, file preview-unavailable wording + scan
width/page limit/path cap, saved-chat closing/
switching/failed wording + flight cap, upstream test
counts. No credential values in this round's sources.

ococ reuse (header-named, no dune dep per CONTRACT
section 6): mini/mini_live loop+footer+scrollback,
tui_notty paint/events/mouse/image lifecycle,
tui_input editor/selection/search, tui_dialog
picker, permission.ml hybrid Once/Always/Reject
confirmation shape, tui_util width/grapheme,
tui_message markdown/diff kernel. ococ has no
per-parent sidebar pane/link history/document tab/
watch/desktop request/subagent overview/file
inventory/saved-chat flights; new-written codex
surface reusing sidebar_chooser_tabstrip/precision_sidebar_file_image shapes.
Estimate: 0 lines moved. Registered approximations:
ThreadId/Uuid/BackendId/PathUri as strings, Style
as tags, PaneMotion/TranscriptView/navigation/
markdown-link extraction injected, async fs/watch/
desktop/app-server calls as decision plans, textwrap
greedy approximation, grapheme column via UTF-8
lead bytes.

Remaining long tail: captures behind deciding cases/
scan entries (post-hard-rule), integrator root edits
(data in integrator_sidebar_stage), daemon/app-server/other
app orchestration bodies beyond sidebar (other
tracks / later rounds), selftest, login/dialogue
-- deferred.

## Differential scan registry additions (round 21, registered not executed)

Method/deviations as r17. 24 new (121-144), in scan21:
121-129 pane show/visits/title/discovery, link
follow/hide-restore, model queue, close confirm/
archive; 130-138 document loaded/folder/open-cap/
paint/input/path-copy/desktop/diff/watch/open-error;
139-140 subagent status/overview; 141-144 pointer,
chooser execute, files+flights. (Full upstream/occx/
method/PTY-size+keys/deviation per entry in
codex_diff_scan_sidebar_document.)

## Semantic filename rename + app orchestration (round 22)

Transcription only per user hard rule (until 2026-12-24
07:36 CST: no network/login/dialogue/debug/pty).
Build sanity only: `TMPDIR=~/.cache/tmp dune build -j 2
occx/lib/tui/` passes. Only `occx/lib/tui/` touched;
no commit/push by this round.

Rename (74 files, git mv, semantics unchanged; dune,
in-directory module references, inventory occx_module
strings and this file synchronised): all serial names
(round/index digits: clipboard_editor18/19,
crate_goldens16-20, daemon_remote18, diff_scan17-21,
integrator_root15-20, live_body16-20, precision13/14/
16-20, sidebar20, tui_longtail6, tui_r21_*) and all
non-semantic suffix names (app/bottom/chatwidget/misc/
top longtail, misc/medium/top areas+misc, buffer/exec/
keymap/onboarding/streaming depth, composer/grapheme/
keymap-conflict/markdown-diff/picker-theme-status/
precision/slash/width corners, git-diff/paint/tui live,
clipboard-paste/dispatch body/bodies, idna/root wiring,
integrator steps, bottom views, chatwidget flow,
surfaces, daemon_present, history_cells,
app_event_typed) renamed to semantic class/module
names from file headers/upstream modules, e.g.
live_body16->transcript_reflow_motion,
precision18->precision_hyperlink_diff,
diff_scan21->diff_scan_sidebar_document,
tui_r21_sidebar->sidebar_orchestration,
app_longtail->app_event_thread_session,
misc_longtail->transcript_pets_recap,
paint_live->custom_terminal_paint,
surfaces->onboarding_resume_pager.  Full old->new
mapping is in the round report; `ls occx/lib/tui/*.ml`
now contains no digit and no longtail/misc/depth/
corners/live/areas/body/wiring/steps filename.
Root rename debt (integrator-owned
occx/lib/codex_integration.ml, registered in
codex_integrator_app_stage.root_alias_retargets):
Tui_grapheme_emoji must retarget to
Codex_tui.Codex_grapheme_emoji_sequence; other root
Tui_* targets unchanged.  Proposed Tui_* alias names
in integrator stages updated to the new module names.

Standing scan item (registered in
codex_diff_scan_app_orchestration as entry 165 and
filename_norm_standing_check): filename-norm scan
every round -- list occx/lib/tui filenames and reject
any serial/index/non-semantic name residue.

New modules (1,326 lines, all <= 2000; stock over-cap
untouched):
- codex_app_account_activity (262): account_status
  (30s timeout, stale-identity snapshot, Chatgpt-only
  event), activity_groups (pending reverse search,
  complete/join/fold plans, replace order),
  archived_thread (read-only reasons, archive/unarchive
  transitions, resume flag rules), backend_preferences
  (marker layer pick, CLI env precedence, scope user
  key), composer_hints (gate + width-2).
- codex_app_config_feedback (295): config_toggles
  (edit shapes, queue/finish/notify routing),
  experimental_features (labels, legacy memory key,
  notices, write lock), feedback_upload (1MiB tail,
  staging order, ZIP name/wording), file_change_
  approvals (diff recovery gate), footer_selection
  (selection routing gate/actions), history_completion
  (group_turn_items).
- codex_app_agent_status_message (274):
  agent_status_feed (caps 3/6/240/4, activity summaries
  per item kind, dedupe/collect, header/empty/title),
  agent_message_consolidation (fragment grouping,
  append-table gate, replace/reflow plans).
- codex_goldens_app_orchestration (148): 25 deciding
  cases, 6 recomputed pins, upstream test counts
  (activity_groups 4, composer_hints 4,
  experimental_features 4, history_completion 3,
  agent_status_feed 2).
- codex_diff_scan_app_orchestration (230): 25 new scan
  entries (145-169 cumulative, incl. standing
  filename-norm entry), validators disjoint from prior.
- codex_integrator_app_stage (117): cumulative aliases
  (+6), stage 22, effect notes, scan/golden
  aggregation, root grapheme retarget debt, checklist.

Inventory: 13 upstream app files remapped to the three
new body modules (status surface unchanged).

照抄登记 (copied 1:1, masking later per user rule):
account-status/feedback request-id prefixes, 30s
timeout, warning/error/notice wording (account email,
hook toggle, feature saved/overridden/failed/in-
progress, feedback staging/ZIP), toggle edit key paths
+ upsert, feature labels + legacy memory_tool key,
feedback caps/dir/file names/ZIP name shape, selection
copy format, /subagents header/empty/title/activity
wording + caps, consolidation reflow modes.  No
credential values in this round's sources.

ococ reuse (header-named, no dune dep per CONTRACT
section 6): mini/mini_live loop+footer+scrollback,
tui_notty paint/mouse, tui_input editor/selection,
tui_dialog picker, permission.ml hybrid Once/Always/
Reject shape, tui_util width/grapheme, tui_message
markdown kernel.  Estimate: 0 lines moved.  Registered
approximations: Uuid/BackendId/ThreadId strings, Style
tags, async app-server/fs calls as decision plans,
grapheme truncation via codepoints, textwrap greedy.

Remaining long tail: captures behind deciding cases/
scan entries (post-hard-rule), integrator root edits
(aliases/stage/grapheme retarget in
integrator_app_stage), daemon/app-server/other app
orchestration bodies beyond sidebar + this round's
account/config/agent slice (agent_navigation,
backend_selection, conversation_workspace, config_panel
and peers; other tracks / later rounds), selftest,
login/dialogue -- deferred.

## Differential scan registry additions (round 22, registered not executed)

Method/deviations as registry. 25 new (145-169), in
codex_diff_scan_app_orchestration: 145-150 account/
activity/archive/preference/hint; 151-159 toggle/
feature/feedback/approval/selection/grouping; 160-163
agent status/consolidation; 164 rename aliases; 165
STANDING filename-norm scan (every round); 166-169
goldens/registry disjointness.  (Full upstream/occx/
method/PTY-size+keys/deviation per entry in module.)

## Navigation/workspace/backend/config (round 23)

Transcription + registration only (hard rule until
2026-12-24 07:36 CST; no network/login/debug/pty/
differential). Only `occx/lib/tui/`; no commit/push.
Build sanity: `TMPDIR=~/.cache/tmp dune build -j 2
--build-dir ~/.cache/occx-tui-navigation occx/lib/tui`
passes clean. Inventory: 4 upstream app files remapped
(agent_navigation, conversation_workspace,
config_panel, backend_selection; status surface
unchanged). Result: 6 new modules, 1,938 lines;
lib/tui 155 .ml, 96,964 lines incl selftest.
Cap review: app_agent_navigation_workspace 657 (max),
app_backend_selection_switch 486,
app_config_panel_preferences 283,
diff_scan_navigation_backend_config 226,
goldens_navigation_backend_config 170,
integrator_navigation_stage 116 -- all <= 2000;
stock over-cap untouched. Filename-norm standing
scan rechecked: no digit/round/index/longtail/misc/
depth/corners/live/areas/body/wiring/steps filename.

New modules:
- codex_app_agent_navigation_workspace (657):
  agent_navigation.rs + conversation_workspace.rs +
  multi_agents naming/shortcuts slice. Spawn-order
  state (threads/order/stopped/parent-owned/excluded/
  pending approvals/refresh), begin_visit/refresh
  coalesce+stale finish, upsert path/running carry,
  activity no-revive, mark running/stopped/closed,
  remove/clear, visible/path-backed/pending threads,
  visibility hidden tracking, adjacent wrap-skip,
  active label + picker subtitle; workspace split
  (CENTER 36, GUTTER 2, MIN_CHAT 48, MIN_SPLIT 86,
  center clamp 24..), draft command center, divider
  area, hide-sidebars gate, areas/chat-area fallback,
  key dispatch order (voice, focus, hide, view),
  view-key ctrl-c/select/complete, mouse press-owner,
  paint center plan.
- codex_app_config_panel_preferences (283):
  config_panel.rs. Local-settings cwd (remote launch
  dir), prefer_search_mcp carry-over, raw-reasoning
  opt-out guard, reasoning summary (5s, offline/
  unsupported/timeout wording, batch-write-then-read,
  launch-layer projection, overridden/cached/saved
  notices, error clear+fallback), preference save
  order + failure notices, adoption effects
  (notifications clear, status colors, condition
  push), effective matrix per preference kind,
  save notice/refresh plan, notification test
  (5s, wrapping generation, stale no-op, focused
  notice, panel/info fallback).
- codex_app_backend_selection_switch (486):
  backend_selection.rs. Blank-release readiness/
  queue/guards/discard clears, host-project remember,
  host/cloud preference lookups, blank-editor/draft,
  switch gates in order, responsive-cloud/carry-draft/
  fresh payload plans, clipboard handoff, bootstrap
  environment, trust failure, cloud start, claim/
  handoff, adopt presentation, staged settings move,
  draft restore, replaced-blank discard, default
  host/cloud-environment edit paths + mirror/prune,
  wrapper finish-failed, claim/accept, switch-context
  effect order + staging/bind-pending, bind-account
  statusline policy, inventory-refresh cancel, resume
  gates/warm-root/bootstrap-cancel/docked selection.
- codex_goldens_navigation_backend_config (170):
  30 deciding cases, 6 recomputed pins, upstream
  test counts (agent_navigation 6 inline,
  config_panel_tests 44 fns by grep).
- codex_diff_scan_navigation_backend_config (226):
  25 NEW scan entries (170-194 cumulative, incl.
  standing filename-norm entry), PTY size/keys named
  per TUI entry, validators disjoint from prior 169.
- codex_integrator_navigation_stage (116): cumulative
  aliases (+6) validated as data, stage 23
  Tui_navigation_workspace_backend_config_scan,
  effect notes, scan/golden aggregation, checklist
  (6 done tui-side / 2 awaiting integrator /
  3 post-hard-rule).

照抄登记 (copied 1:1, masking later per user rule):
picker naming (Main [default]/Agent), alt+Left/Right
subtitle + no-agents wording, workspace widths
36/2/48/86/24, config-panel notices (overridden/
cached/new chats/new composers/could-not-save/reload),
reasoning-summary key + offline/unsupported/timeout
wording, notification-test title/wording + 5s,
backend unavailable/voice/settings/prepare/defaults/
start/open/save-default wording + warn strings,
default host/cloud-environment edit paths, upstream
test counts. No credential values in this round's
sources.

ococ reuse (header-named, no dune dep per CONTRACT
section 6): mini/mini_live loop+footer+scrollback,
tui_notty paint/events/mouse/notifications, tui_input
editor/draft/selection, tui_dialog picker,
permission.ml hybrid Once/Always/Reject shape,
tui_util width/grapheme. ococ has no spawn-order
agent picker, docked Command Center, config-panel
preference adoption, multi-backend registry, cloud
switch handoff, or blank-session release; new-written
codex surface. Estimate: 0 lines moved. Registered
approximations: ThreadId/BackendId/Uuid strings,
Rect tuples, key/mouse tags, async app-server/config/
cloud calls as decision plans, settings injected,
Style tags, error formatting injected.

Remaining long tail: captures behind deciding cases/
scan entries (post-hard-rule), integrator root edits
(aliases/stage/grapheme retarget in
integrator_navigation_stage), daemon/app-server/other
app orchestration bodies beyond sidebar + account/
config/agent + navigation/workspace/backend/config
slices (agents_overview*, backend_registry/sessions/
threads/events, cloud_*, config_persistence,
background_requests and peers; other tracks / later
rounds), selftest, login/dialogue -- deferred.

## Differential scan registry additions (round 23, registered not executed)

Method/deviations as registry. 25 new (170-194), in
codex_diff_scan_navigation_backend_config: 170-172
agent navigation order/refresh/adjacent; 173-177
workspace split/key/view-key/mouse/draft; 178-182
config cwd/summary/save/effective/notification test;
183-191 blank release/discard, switch gates, carry
draft, fresh trust, adopt/restore, defaults, switch
context, resume; 192 aliases; 193 STANDING
filename-norm scan; 194 goldens/disjointness.
(Full upstream/occx/method/PTY-size+keys/deviation
per entry in module.)

## Backend/cloud registry threads switch (round 24)

Transcription + registration only (hard rule until
2026-12-24 07:36 CST; no network/login/debug/pty/
differential; no dune build this round per task).
Only `occx/lib/tui/`; no commit/push. Inventory:
8 upstream app files remapped (backend_registry,
backend_sessions, backend_threads, backend_events,
cloud_environments, cloud_open, cloud_switch_wait,
cloud_task_reads; status surface unchanged).
Result: 6 new modules, 2,260 lines; lib/tui 161 .ml,
99,224 lines incl selftest. Cap review:
app_backend_threads_events 587 (max),
app_backend_registry_sessions 583,
app_cloud_open_switch_reads 556,
diff_scan_backend_cloud 231, goldens_backend_cloud
185, integrator_backend_cloud_stage 118 -- all
<= 2000; stock over-cap untouched. Filename-norm
standing scan rechecked: no digit/round/index/
longtail/misc/depth/corners/live/areas/body/wiring/
steps/tail/extra/part filename.

New modules:
- codex_app_backend_registry_sessions (583):
  backend_registry.rs + backend_sessions.rs.
  Ownership first-wins + warn, connect/disconnect
  routing flag, label/path-convention gates, cloud
  skills ready/lookup single-flight, login check
  frame-interval fast path + 15s slow spawn, finish/
  discard/bind/visible, retire order (docs, epoch +
  search clear, skills publish), invalidate keeping
  checking, finish stale/access/rows-changed, publish
  editor gate, discovered-cloud replace vs register;
  sessions initial/singleton, candidate + confirm
  login, append-only slots, picker/displayed names
  (Cloud/Local/Connection N), preference-key shape/
  uniqueness, preferred/next listening, local slot,
  accepts-requests, side-startup replay/defer, resume
  rediscovery, fair poll queue/resolved-purge/clear,
  reconnect-first update, shutdown first error.
- codex_app_backend_threads_events (587):
  backend_threads.rs + backend_events.rs. Retained
  field inventory, parked subscription, side/live/
  retains gates, prune/retire/forget, capture/restore
  agents, unsubscribe idle cloud pending, detach
  channel guard, release sweep exclusions + warm slot
  + agent-after-root + outcomes, parked-root event
  routing (inventory gap, lagged forget, untargeted
  account/rate-limit, stream-affects, invalidate
  kinds), parked observe truncated/retire/received,
  disconnect steps, side invalidation, background
  side store/gap/retire, polled pre-pass + selected/
  foreign/background routing, lifecycle/inventory
  gates, overview track + structured/voice plans,
  tail refresh, cloud inventory invalidate/visible/
  poll gates.
- codex_app_cloud_open_switch_reads (556):
  cloud_environments.rs + cloud_open.rs +
  cloud_switch_wait.rs + cloud_task_reads.rs.
  Loading view + picker (Default first, workspace/
  personal, error subtitle, searchable), preview
  reader gate, history noop/keep/rebuild, phase
  footers, finish/begin open, event chord/cancel/
  navigation plans, wait error committing rule;
  switch mode/hint/clear, paste invalidation + CRLF
  normalize, ctrl-c exit gate, vim escape, mouse
  gate, draw/failed/drain deadlines, fork/switch/
  handoff outcomes; task reads record/confirm/
  observe/refresh, receipts root/save/retained gates
  + page limits/cursor, receipts availability,
  resolve order + route/reconnect wording.
- codex_goldens_backend_cloud (185): 33 deciding
  cases, 6 recomputed pins, upstream test fn counts
  by grep (backend_sessions 5, cloud_environments 2,
  cloud_open 3, cloud_task_reads 1). Verdict not-run.
- codex_diff_scan_backend_cloud (231): 25 NEW scan
  entries (195-219 cumulative, incl. standing
  filename-norm entry 219), PTY size/keys named per
  TUI entry, verdict not-run per entry, validators
  disjoint from prior 194.
- codex_integrator_backend_cloud_stage (118):
  cumulative aliases (+6) validated as data, stage 24
  Tui_backend_cloud_registry_threads_scan, effect
  notes, scan/golden aggregation, checklist
  (6 done tui-side / 2 awaiting integrator /
  3 post-hard-rule).

照抄登记 (copied 1:1, masking later per user rule):
ownership/foreign-event/unsubscribe/receipt warn
wording, preference key "cloud", Cloud/Local/
Connection names, registered-slot unreachable text,
15s login-check limit, environment picker titles/
descriptions/error suffix/search placeholder/view
id, Canceled + cloud-thread + phase footer wording,
switch hints (forking/connecting/did-not-open/draft
kept), size/render/committing warn wording,
reconnect-to-read wording, receipts dir/prefix,
upstream test counts. No credential values in this
round's sources.

ococ reuse (header-named, no dune dep per CONTRACT
section 6): mini/mini_live loop+footer+scrollback,
tui_notty paint/events/mouse/image, tui_input
editor/draft/selection, tui_dialog picker,
permission.ml hybrid Once/Always/Reject shape
(unchanged), tui_util width/grapheme. ococ has no
multi-backend registry/session collection, parked
subscription stores, cloud skills/discovery/open/
switch handoff, or mention receipts; new-written
codex surface. Estimate: 0 lines moved. Registered
approximations: BackendId/ThreadId/Uuid/ThreadKey
strings/pairs, handles/notifications as tags, async
app-server/cloud/fs/tokio polling as decision plans,
catalog/cells/rows injected, SHA-256 hex injected,
frame interval injected, error formatting injected.

Remaining long tail: captures behind deciding cases/
scan entries (post-hard-rule), integrator root edits
(aliases/stage/grapheme retarget in
integrator_backend_cloud_stage), agents_overview*,
cloud_rows*, config_persistence, background_requests
and peer app orchestration bodies (other tracks /
later rounds), selftest, login/dialogue -- deferred.

## Differential scan registry additions (round 24, registered not executed)

Method/deviations as registry; verdict not-run for
all 25. 25 new (195-219), in
codex_diff_scan_backend_cloud: 195-203 registry/
skills/login/retire/discovered, sessions names/
preference/fair-poll/discovery; 204-211 capture/
restore, unsubscribe, release warm slot, parked
routing/observe, disconnect, polled routing, cloud
inventory; 212-217 environment picker, cloud open
phases/events, switch hint/drain/fork; 218-219 task
reads/receipts + STANDING filename-norm scan.
(Full upstream/occx/method/PTY-size+keys/deviation
per entry in module.)

## Overview/cloud/config/background (round 25)

Transcription + registration only (no network/login/
debug/pty/differential; no dune build this round per
task). Only `occx/lib/tui/`; no commit/push. Inventory:
19 upstream app files remapped (agents_overview* 15,
cloud_rows + selection, config_persistence,
background_requests; status surface unchanged).
Result: 8 new modules, 2,712 lines; lib/tui 169 .ml,
101,936 lines incl selftest. Cap review:
agents_overview_rows_grouping 590 (max), all <= 2000;
stock over-cap untouched. Filename-norm standing scan
rechecked: no digit/round/index/longtail/misc/depth/
corners/live/areas/body/wiring/steps/tail/extra/part
filename. Census: COVERAGE round-24 remainder
(agents_overview*, cloud_rows*, config_persistence,
background_requests) is now body-transcribed; semantic
untranscribed remainder in this slice is none named --
what remains is PTY/differential execution (scan
not-run), integrator root edits, and peer app
orchestration bodies outside this slice.

New modules:
- codex_app_agents_overview_rows_grouping (590):
  agents_overview.rs + view + grouping + selection +
  loading + errors. Group for_thread/labels/styles,
  task content/title, PendingArchive protects/blocks,
  blank release retry, retain/draft/listed/startup,
  open dock/pane/offline/selection successor, view
  state search/filter/more/blocked, project/directory
  groups, workspace workers cap 4, grouping persisted
  (Directory view-local), visible_indices pinned/
  grouping/status/archived order, same_group, persist
  edit path, loading/error/attach wording+order.
- codex_app_agents_overview_actions_discovery (450):
  actions + threads + discovery + new + pins + usage +
  details + archive + preload. Visibility/root/pinning
  support, pinned paging params/cursor/unsupported
  codes, source merge/dedupe/search match, shared/
  device pin target/ids/update/check/resolve batch 8
  deadline 2s retry 10 recheck 60, confirm/action
  wording, threads refresh/detail cap 10, usage lines
  60s, detail preview 512, worktree gates/wording,
  cloud preview bind.
- codex_app_cloud_rows_selection (449): cloud_rows.rs
  + selection.rs. Caps 128/32, row cancel/retry backoff
  1..30, manages/sign-in/access wording, observe
  reset/stream/notification routing, eligible row,
  wanted editing-front cap, selecting gate, preload/
  capacity probe, finish drain batch 8 + progress
  plans + install order, admission drop revokes,
  retry prompt, focus gates/dock close/cross-backend
  clear, archived open 15s verify, install order.
- codex_app_config_persistence_permissions (400):
  config_persistence.rs. Runtime-worker build panic/
  join, resume explicit-only, rebuild cwd/profile,
  apply/select permission profile (builtin shortcut,
  custom always server, retain intent), pending
  rejects, adopt attached/server/inherited, refresh
  disk/live preferences/best-effort, overridden
  effective read, resume fallback, runtime override
  carry scopes, feature flags + guardian companions +
  overridden sync, memory settings/reset, reasoning
  ultra clear, theme/pet sync, effective keys.
- codex_app_background_requests_catalog (294):
  background_requests.rs. Timeouts 65/15/2000ms,
  request-id prefixes, failure wording, MCP login/
  inventory/names filter sort-dedup, rate-limit source/
  origin/timeout/params, thread usage/reset/headline,
  skills/connectors/hooks/trust, plugin remote section
  labels + error next-step classification, hidden
  openai-bundled, marketplace source resolve, feedback
  ZIP/params gates, spawn shape.
- codex_goldens_overview_cloud_config (172): 35
  deciding cases, 8 recomputed pins, upstream test
  counts by grep (overview 75, actions 22, discovery
  34, pins 4, usage 2, cloud_rows 12, config inline
  21, background inline 10). Verdict not-run.
- codex_diff_scan_overview_cloud_config (229): 25 NEW
  scan entries (220-244 cumulative, incl. standing
  filename-norm entry 244), PTY size/keys named per
  TUI entry, verdict not-run per entry, validators
  disjoint from prior 219.
- codex_integrator_overview_cloud_config_stage (128):
  cumulative aliases (+8) validated as data, stage 25
  Tui_overview_cloud_config_background_scan, effect
  notes, scan/golden aggregation, checklist (8 done
  tui-side / 2 awaiting integrator / 3 post-hard-rule).

照抄登记 (copied 1:1, masking later per user rule):
view/action ids, group labels, Untitled/Loading/
Dots/error/attach wording, grouping config path,
archive sign-in/reconnect/pin notices, confirm titles,
discovery page/pinned limits + cursor/state-DB
wording, pin file/lock names + batch/deadline/retry,
usage/detail wording, worktree wording, cloud caps
128/32 + sign-in/connection/attachment/retry/focus
wording, config keys (model/effort/provider/reviewer/
policy/sandbox/memories) + permission/feature/memory
wording + Approve for me/Ask for approval, background
timeouts/request prefixes/failure/plugin next-step
wording + openai-bundled. No credential values in
this round's sources.

ococ reuse (header-named, no dune dep per CONTRACT
section 6): mini/mini_live loop+footer+scrollback,
tui_notty paint/events/mouse, tui_input editor/draft/
search, tui_dialog picker/confirm/retry, permission.ml
hybrid Once/Always/Reject shape (unchanged),
tui_util width/grapheme. ococ has no Command Center
overview/pins/discovery, cloud row admission,
permission profiles/effective-config sync, or
background catalog; new-written codex surface.
Estimate: 0 lines moved. Registered approximations:
ThreadId/BackendId/Uuid strings, Thread/Config/handle
tags, async RPC/fs/worktree/config writes as decision
plans, SHA-256 hex injected, error formatting injected.

Remaining long tail: semantic -- none named in the
round-24 remainder slice (agents_overview/cloud_rows/
config_persistence/background_requests bodies done);
PTY/differential -- captures behind deciding cases/
scan entries 220-244 (not-run, post-transcription
loop), integrator root edits (aliases/stage/grapheme
retarget), peer app orchestration bodies outside this
slice (other tracks / later rounds), selftest,
login/dialogue -- deferred. Not cleared: scan verdict
stays not-run until differential loop; do not treat
registration as parity.

## Differential scan registry additions (round 25, registered not executed)

Method/deviations as registry; verdict not-run for
all 25. 25 new (220-244), in
codex_diff_scan_overview_cloud_config: 220-225
overview group/archive/open/grouping/workers/search;
226-231 discovery/pins/actions/threads/new; 232-237
cloud rows access/observe/finish/admission/focus/
archived; 238-242 config rebuild/permission/adopt/
feature/memory; 243 background catalog; 244 STANDING
filename-norm scan. (Full upstream/occx/method/
PTY-size+keys/deviation per entry in module.)

## Census / peer orchestration / selftest (round 26)

Transcription + census + registration only (no
network/login/debug/pty/differential; no dune build
this round per task). Only `occx/lib/tui/`; no
commit/push. Result: 8 new modules, 1,682 lines;
lib/tui 177 .ml, 103,618 lines incl selftest. Cap
review: peer dispatch 333 (max), all <= 2000; stock
over-cap untouched (7 files). Filename-norm standing
scan rechecked: no digit/round/index/longtail/misc/
depth/corners/live/areas/body/wiring/steps/tail/
extra/part filename.

Census (codex_census_tui_crate, 149): upstream
codex-rs/tui at 52baeae, 53 areas, 1,529 .rs files,
678,520 lines, 20,582 fn definitions (grep-shaped),
7,407 #[test]/#[tokio::test] attrs. Largest: app
332 files/200,047 lines/3,914 fns, root src 262/
125,355/4,297, chatwidget 195/104,751/3,343,
bottom_pane 181/92,945/3,725. Inventory cross-check:
1,529 entries = surface 936 + test 593 + stub 0.
Residual classification (9 items): semantic
transcribed 2, PTY/differential not-run 2,
integrator root wiring 2, live runtime effect 3.
Semantic cleared; parity NOT claimed.

New modules:
- codex_app_peer_orchestration_dispatch (333):
  event_dispatch + thread_routing + input +
  view_routing. Dot separate path, exit arm 2s,
  archive/delete guards + Archiving hint, keymap
  capture/clear config key, owner first-claim/foreign
  read-only, channel activation order, drain budget
  8, same-thread resume ignore, interactive queue cap
  8, op routing, turn-permissions profile/legacy,
  voice stop 1s, paused-goal gate, key route order
  (overlay/chord/voice/side/app/composer), side
  backtrack Esc reject, view-event deferral.
- codex_app_peer_orchestration_lifecycle (275):
  startup + session_lifecycle + resume_preparation +
  new_session + thread_views. Fresh-config order,
  cyber Approve-for-me vs explicit override, protected
  modal discard, shutdown 3s+3s order, thread-read
  error routes (terminal/transient/include-turns),
  picker attach live/discovered, selection commit
  order, adjacent wrap, cloud resume interrupt,
  default-source order, park/retain/stream-gap.
- codex_app_peer_orchestration_events (288):
  thread_events + app_server_events/requests +
  reconnect + side + working_directory. Replay skip
  routes, parked turn, MCP progress last-only, recap
  merge monotonic, server-event routing, resolution
  own-thread/auth-refresh/unlocalizable, reconnect
  overview routes, side start/retention/discard
  keep-visible, working-directory idle/worktree gates.
- codex_selftest_semantics_registry (129): occx
  selftest harness (412 lines, 120 checks, 16
  sections, fail-fast FAIL/exit 1, success format),
  upstream test census (593 files, 7,407 attrs, 1,670
  .snap, suite 25 files/23 areas), test-route mapping
  (selftest/goldens/snapshot/PTY/live), verdict
  not-run with blocker named.
- codex_goldens_census_peer_orchestration (152): 30
  deciding cases, 8 recomputed pins, upstream fn/test
  counts by grep. Verdict not-run.
- codex_diff_scan_census_peer_orchestration (231):
  25 NEW scan entries (245-269 cumulative, incl.
  standing filename-norm entry 269), PTY size/keys
  named per TUI entry, verdict not-run per entry,
  validators disjoint from prior 244.
- codex_integrator_census_stage (125): cumulative
  aliases (+8) validated as data, stage 26
  Tui_census_peer_orchestration_scan, effect notes,
  scan/golden aggregation, checklist (8 done tui-side
  / 2 awaiting integrator / 3 post-hard-rule).

照抄登记 (copied 1:1, masking later per user rule):
shutdown 2s / voice-stop 1s / daybreak 5s / side+
app-server shutdown 3s, pending cap 8, Thread ID /
open-task / nothing-to-copy / read-only / already-
viewing / archive-delete / Archiving wording, request
prefixes voice-stop-/mcp-login-/tui-plugins-, keymap
config key shape, cyber Approve-for-me, analytics/
plugin/MCP/voice/cloud-speed wording, worktree/
directory wording, feedback reconnect hint, selftest
FAIL/success formats, census counts. No credential
values in this round's sources.

ococ reuse (header-named, no dune dep per CONTRACT
section 6): mini/mini_live loop+footer+scrollback,
tui_notty paint/events/mouse, tui_input editor/
draft/selection, tui_dialog picker, permission.ml
hybrid Once/Always/Reject shape (unchanged), tui_util
width/grapheme. ococ has no AppEvent dispatch table,
thread channel routing, startup bootstrap, parked
views/turns, server-request correlation, reconnect
overview, side retention, or census registry;
new-written codex surface. Estimate: 0 lines moved.
Registered approximations: ThreadId/BackendId/
RequestId strings, AppEvent/notifications as tags,
channels/handles/config injected, async app-server/
fs/transport as decision plans, error formatting
injected.

清零状态: semantic transcription cleared for the tui
crate census (inventory stub 0; peer orchestration +
selftest semantics bodies done). NOT cleared: PTY/
differential execution (scan 1-269 not-run, goldens
not-run), integrator root edits (aliases/stage/
grapheme retarget), live runtime (login/dialogue/
voice/cloud, transport/fs/clipboard/tty, selftest
run). Registration is not parity.

## Differential scan registry additions (round 26, registered not executed)

Method/deviations as registry; verdict not-run for
all 25. 25 new (245-269), in
codex_diff_scan_census_peer_orchestration: 245-246
census totals/inventory; 247-256 dispatch/routing/
input; 257-264 startup/lifecycle/resume/defaults/
views; 265-268 events/requests/reconnect/side;
269 STANDING filename-norm scan. (Full upstream/
occx/method/PTY-size+keys/deviation per entry in
module.)

## Differential scan verdicts (first pass, 2026-12-23)

Executed PTY/source/golden scan of registry entries
1-269 at head 34a5b8f7: consistent 30, version-drift
0, true-diff 102, blocked-live 137. Root true-diff:
interactive TUI not wired in occx binary (stub exit
1 at all widths vs oracle onboarding/composer/popup/
picker/mock-turn/approval frames). Hybrid permission
registered per user decision, not a true diff.
Full per-entry verdicts, density order, drift notes
and evidence paths: DIFFERENTIAL_SCAN_VERDICTS.md
in this directory. Evidence captures:
~/workspace/occx-scan-home/tui/evidence/ (isolated
CODEX_HOME, mock provider 127.0.0.1:18701, no real
login). No semantic code changed; no commit/push.

## Differential fix round one (2026-12-24, T7)

Only `occx/lib/tui/` touched; no commit/push. Root R1
(interactive TUI unwired, 102 true-diff) addressed
tui-side with a real closed loop; verdict counts
unchanged until the wired binary is PTY re-scanned
(44 entries loop-wired pending re-scan, 58 still
true-diff, blocked-live unchanged 137; full split and
new findings F1-F6 in DIFFERENTIAL_SCAN_VERDICTS.md).

New module:
- codex_interactive_session (787): run loop injected
  with options + callbacks (run_turn with
  emit_delta/emit_cell/request_approval/poll_input/
  interrupted, run_shell, run_slash -> done/quit/clear/
  picker/unhandled), local slash (quit/exit/clear/
  status/pwd), generic picker + onboarding sign-in/trust
  sub-loops, approval sub-loop, title/spinner, OSC 7501
  idle/working/blocked:permission, OSC 9 unfocused,
  panic restore + Session ID exit line.

Changed modules:
- codex_terminal: enter/restore in oracle byte order
  (2004, modify-other-keys reset, kitty push, focus,
  CPR + OSC 10/11 queries, kitty/DA queries, sync,
  1049, 1007 off, mouse); buffered reader (coalesced
  burst bytes kept, timeout tick for resize/spinner,
  EOF -> Ctrl-D); OSC/DCS/APC reply skip; kitty release
  drop; SGR mouse decode + wheel; winsize via stty with
  the tty as stdin.
- codex_render: screen_of_app full-screen frame
  (header top, transcript, popup above composer,
  composer/blank/status/hint bottom-anchored),
  paint_screen sync-bracketed paint, shell/slash
  composer display shapes, hint line states.
- codex_chatwidget: `!cmd` submit and queued shell ->
  Run_shell (was model prompt/turn); queued slash
  drains as dispatch; footer mode follows draft;
  Esc/quit arming resets on other keys.
- codex_composer: popup description column dynamic
  (longest visible label + 2) with wrapped descriptions;
  injected slash_visible feature gate.
- codex_mentions: slash popup stable enum order on
  equal fuzzy scores.
- codex_approval_render: oracle overlay shape
  (Environment/Reason blocks, wrapped options,
  confirm/cancel hint).
- codex_app: Esc closes overlay before chat Esc arm.
- codex_history_render: Session_info verbatim (status
  card), no cell prefix.
- codex_tui_selftest: +13 checks (133 total) (shell effect, queue
  drain, footer, OSC skip, kitty release, mouse, popup
  column/order, screen frame rows, approval shape,
  local slash, onboarding).

ococ reuse (copy-style, no dune dep): mini/mini_live
loop+footer shape, tui_notty paint/events, tui_input
editor keys, permission.ml hybrid Once/Always/Reject
interaction. New-written codex surface: frame layout,
slash/picker/onboarding/approval presentation, title/
program-status sequences (照抄 oracle byte order and
wording, masking later per user rule; no credentials).

### Root wiring checklist (coordinator, bin/main + lib)

1. occx/lib/codex_integration.ml: alias
   `module Tui_session = Codex_tui.Codex_interactive_session`
   (occx_lib already links codex_tui; no dune change).
2. occx/bin/main.ml dispatch: `[ "codex" ]` and the
   positional-prompt fallback call
   `Tui_session.run options callbacks` instead of the
   vertical-slice stub; exit with its return code.
   options from loaded config: version
   (Codex_version), cwd + ~-display, model_label
   ("<model> <reasoning>"), session_id (rollout id),
   initial_prompt (positional), status_lines (status
   card from config/session), file_candidates (file
   search), skill_candidates, slash_visible_commands
   (feature/config gate, finding F1), onboarding spec
   when auth/trust missing (choice callback performs
   login/trust persistence; never log credentials).
3. callbacks.run_turn: provider streaming round
   (sqrequest) -> ctx.emit_delta per token chunk,
   tool cells via ctx.emit_cell, approvals via
   ctx.request_approval (map decision through
   Codex_approval_render.hybrid_of_decision for the
   permission gate), call ctx.poll_input periodically
   and stop when ctx.interrupted (Esc/Ctrl-C).
4. callbacks.run_shell: tools/sandbox exec, return
   (combined output, exit code).
5. callbacks.run_slash: model/permissions/theme/resume/
   experimental/keymap/vim etc. via Slash_picker /
   Slash_done; Slash_unhandled falls back to local
   quit/clear/status/pwd, anything else gets an explicit
   not-wired notice (never silent).
6. After wiring: PTY re-scan registry 1-269 against the
   oracle captures in ~/workspace/occx-scan-home/tui/
   evidence/ and re-verdict the 44 loop-wired entries.

## Differential fix round two (2026-12-24, T7)

PTY re-scan of root-wired binary vs oracle (evidence
~/workspace/occx-scan-home/tui2/evidence/): consistent
30->45, true-diff 102->87, blocked-live 137. Flips:
2,3,4,5,10,12,13,14,15,19,20,24,36,38,44. Turn hang
(root callback never reaches provider / never polls),
onboarding/status_lines/slash_visible/resume/history
root supply, and SGR styling remain; full record in
DIFFERENTIAL_SCAN_VERDICTS.md fix round two. Selftest
138 checks ok; dune build occx/bin/main.exe passes
(toolchain restored from cached debs after VM restart).

## Differential fix round three (2026-12-24, T7)

Only `occx/lib/tui/` touched; no commit/push. SGR
styling cluster closed: codex_render styled screen
twin (screen_styled_lines, plain projection byte-
identical, selftest-asserted), history/exec/session
span styling, picker/onboarding/diff/approval/
shortcut-overlay styling, Mentions trigger+columns,
Esc-overlay routing, user/agent cell leading blank,
exec Ran/You ran/Running header. PTY pass four vs
oracle (evidence ~/workspace/occx-scan-home/tui3/):
consistent 45, true-diff 87, blocked-live 137
(flips 1,8; root-supply regressions 4,12; full record
in DIFFERENTIAL_SCAN_VERDICTS.md fix round three).
Selftest 155 checks ok; dune build occx/bin/main.exe
passes (toolchain restored from cached debs after VM
restart). Remaining main clusters: bash-highlight
RGB spans, root supply (slash_visible, status card
provider/directory, warning/f2), blossom/tooltip,
hyperlinks/images, bidi/markdown-copy, internal
dispatch unmeasured.

## Differential fix round four (2026-12-24, T7)

Only `occx/lib/tui/` touched; no commit/push. Root
status/slash supply (721ecc94) PTY-accepted: entries
4/12 flipped back to consistent. Bash highlighting
cluster closed (new codex_bash_highlight, catppuccin
RGB spans), exec/markdown/link/table/list rendering,
selected-row and matched-prefix styling, shell-mode
popup suspension, shift-uppercase textarea input,
wrap-after-slash, local /goal + /feedback. PTY pass
five vs oracle (evidence ~/workspace/occx-scan-home/
tui4/): consistent 45 -> 52, true-diff 87 -> 80,
blocked-live 137 (flips 4,9,11,12,25,34,40,48;
regression 20 theme/resume picker; full record in
DIFFERENTIAL_SCAN_VERDICTS.md fix round four).
Selftest 161 checks ok; dune build occx/bin/main.exe
passes. Root supply still needed: warning cell/f2
hint state, resume session list, theme/keymap picker
data or dispatch. Remaining clusters: dedicated
pickers, blossom/tooltip, hyperlinks/images residual,
bidi/markdown-copy, internal dispatch unmeasured.

## Differential fix round five (2026-12-24, T7)

Only `occx/lib/tui/` touched; no commit/push/relay.
PTY pass six vs oracle (evidence
~/workspace/occx-scan-home/tui5/): consistent
52 -> 61, version-drift 0 -> 1, true-diff 80 -> 70,
blocked-live 137 (flips 52,54,67,68,69,70,73,97,99
to consistent; 18 keymap to version-drift, catalog
165/8 upstream vs oracle 154/6; full record in
DIFFERENTIAL_SCAN_VERDICTS.md fix round five).
Selftest 174 checks ok; dune build
occx/lib/tui/codex_tui_selftest.exe and
occx/bin/main.exe pass (main build briefly blocked by
a concurrent appserver-track syntax error, then green;
no tui-external files touched).

New modules (semantic names, each <= 2000 lines):
- codex_keymap_catalog (240): upstream 52baeae
  visible keymap catalog, 165 actions / 8 unbound,
  Common order, context tabs; oracle skew registered
  in the header.
- codex_blossom_render (225): deterministic
  empty-state blossom projection/Braille raster,
  settled phase, static opacity, stage geometry.
- codex_picker_surfaces (394): pure line builders
  for theme/keymap/resume/warnings dedicated
  surfaces.
Changed: codex_interactive_session (surface state
machines theme/keymap/menu/capture/resume/warnings,
/skills local picker, F2 warnings, Ctrl-O copy,
Ctrl-G external editor, vim modal basics, blossom
startup/replay, supply options warnings/
resume_sessions/current_theme/first_run/tooltip;
callbacks record unchanged, supply reported via
run_slash synthetic commands), codex_render (warning
hint label, hide_warnings, blossom overlay, picker
title/placeholder/hint styling, header scroll under
picker overrides), codex_history_render (warning
cell), codex_composer (skill popup fallback/footer/
truncation), codex_markdown (autolink/image/bare-URL/
file-link rendering, styled spans across wrap),
codex_tui_selftest (+13 checks), dune (3 modules).

Root supply checklist (integrator): options.warnings
(model-metadata warning), options.resume_sessions +
run_slash "resume" <id> session switch,
options.current_theme + run_slash "theme" <name>
config persistence, run_slash "keymap"
"<context>.<action>=<spec>" tui.keymap.* persistence,
options.first_run/tooltip/skill_candidates. Until
then resume/warning/tooltip frames differ by supply,
not by tui surface; do not flip 20/27/28/43/55.

### ococ overlap candidates (registered only, no replacement this round)

Per the staged instruction, differential convergence
first; the ococ-overlap replacement scan runs after.
Candidates for the coordinator summary
(occx/OCOC-OVERLAP.md), occx tui module <-> ococ
lib/sqrequest counterpart, verified filenames:
- codex_interactive_session <-> lib/mini.ml +
  lib/mini_live.ml (loop/footer/scrollback shape;
  already copy-style reference, candidate for deeper
  reuse of the event loop skeleton).
- codex_terminal / codex_render <-> lib/tui_notty.ml
  (paint, events, mouse, image protocols).
- codex_composer / codex_textarea <-> lib/tui_input.ml
  (editor, draft, selection).
- codex_picker_surfaces / codex_picker <->
  lib/tui_dialog.ml + lib/tui_dialogs.ml (picker/
  dialog surfaces) and lib/fuzzy.ml (filter ranking).
- approval hybrid surface <-> lib/permission.ml
  (Once/Always/Reject interaction; user-decided
  hybrid, replace only the mechanics, keep codex
  wording/keys).
- codex_markdown / codex_history_render <->
  lib/tui_message.ml (markdown/diff rendering kernel;
  codex table/link constants stay occx-side).
- codex_text / unicode width modules <->
  lib/tui_util.ml + lib/unicode_norm.ml (width,
  grapheme, truncation).
- codex_theme / theme picker <-> lib/tui_theme.ml +
  lib/tui_themes.ml (theme tables; opencode theme
  semantics do not transfer directly).
- codex_keymap_catalog / key routing <->
  lib/tui_keybind.ml (binding parsing/conflicts).
- image rendering <-> lib/tui_graphics.ml +
  lib/tui_pixel.ml + lib/image_resize.ml.
- session/resume surfaces <-> lib/session*.ml
  (session store/search/view; codex rollout format
  stays occx-side).
- sqrequest/: no direct tui overlap (TLS/HTTP
  transport); not applicable to this line.
No replacement performed this round; each candidate
needs its own differential re-run after any swap.

## Differential fix round six (2026-12-24, T7)

Only `occx/lib/tui/` touched; no commit/push/relay.
PTY pass seven vs oracle (evidence
~/workspace/occx-scan-home/tui6/): consistent
61 -> 71, version-drift 1, true-diff 70 -> 60,
blocked-live 137 (flips 21,28,29,153,158,182,247,
249,251,262; full record in
DIFFERENTIAL_SCAN_VERDICTS.md fix round six).
Selftest 184 checks ok; dune build
occx/lib/tui/codex_tui_selftest.exe and
occx/bin/main.exe pass (main build briefly blocked
by a concurrent appserver-track warning-as-error,
then green; no tui-external files touched).

New modules (semantic names, each <= 2000 lines):
- codex_dispatch_surfaces (1645): internal-dispatch
  panels (/config + child editors, /hooks, /title,
  /statusline, /plugins, /presets, /memories,
  /archive, /delete, /new, /fork, /worktree, /review,
  /export, /agents, /subagents, /daemon, /tui, /pets,
  /rename, skills toggle), notice-only commands,
  gated-unrecognized set, dispatch state.
- codex_local_dispatch (445): generic picker/slash
  outcome types + local slash outcomes, picker/
  onboarding line builders, /diff pager, Ctrl-O copy
  (split out of the session loop for the line cap).
Changed: codex_interactive_session (panel surface +
above-composer views, dispatch_local, queue typing
during turns on a worker thread + Working indicator,
copy footer picker, model/permissions/cd args,
archive/delete exit labels, test-notification timer;
1999 lines), codex_render (above_composer/
footer_override, running hint), codex_composer +
codex_chatwidget (Unknown_command/Unrecognized_
command), codex_text (hyphen wrap breaks), dune
(2 modules + threads library), selftest (+10 checks).

Root supply checklist (integrator): options.warnings,
options.resume_sessions + resume switch, run_slash
persistence reports (config/theme/keymap/title/
statusline/tui/memories/skills/experimental),
slash_visible gated set, archive/delete/rename/new/
fork session effects, logout exit, /mcp format,
/debug-config layers, /goal pursuit, /review turn,
first_run/tooltip. Until then those frames differ by
supply, not by tui surface.

### ococ overlap candidates (registered only)

Unchanged from round five, plus: dispatch panels <->
lib/tui_dialog.ml + lib/tui_dialogs.ml (already
registered for picker surfaces); queue-during-turn
worker/poll shape <-> lib/mini_live.ml. No
replacement performed; differential convergence
first per standing instruction.

## Differential fix round seven (2026-12-24, T7)

Only `occx/lib/tui/` touched; no commit/push/relay.
PTY pass eight vs oracle (evidence
~/workspace/occx-scan-home/tui7/): consistent
71 -> 84, version-drift 1 -> 2, true-diff 60 -> 46,
blocked-live 137 (flips 16,17,20,27,37,72,151,154,
180,239,248,255,268; drift 179; full record in
DIFFERENTIAL_SCAN_VERDICTS.md fix round seven).
Selftest 191 checks ok; dune build
occx/lib/tui/codex_tui_selftest.exe and
occx/bin/main.exe pass.

New modules (semantic names, each <= 2000 lines):
- codex_session_supply (705): CODEX_HOME supply
  fallback (config deprecation + model-metadata
  warnings, resume rows/transcript from rollouts,
  theme/skills/first-run, /mcp + /debug-config
  surfaces, config.toml persistence for dispatch
  reports, archive/delete/rename file effects).
- codex_elicitation_surface (260): request_user_input
  question form state/lines/keys + answered cell.
- codex_selection_surface (111): rendered mouse-drag
  selection, highlight, selected-text extraction.
- codex_session_state (581) + codex_session_entry
  (317): session record/paint and entry loop split
  out of codex_interactive_session (1834) for the
  line cap; integrator types re-exported.
Changed: codex_interactive_session (elicitation
sub-loop + turn_context.request_user_input, goal
pursuit, review turn, side/browsing modes, selection
keys/toast, mcp/debug/logout/goal/rename intercepts,
warnings dismiss semantics), codex_render (raw mode,
hide-header/status-cwd for side, review lead blank,
status label truncation, header-only top anchor with
hidden warnings), codex_composer (stateful popup
window), codex_picker_surfaces (structured warnings,
panel geometry, resume truncation),
codex_dispatch_surfaces (current theme in config
panel), codex_local_dispatch (experimental initial
state from config, permission notice, search-row
picker spacing), codex_history_cell (agent trailing
newline trim), dune (5 modules), selftest (+7 checks).

Root supply checklist (integrator): wire
request_user_input/MCP elicitation to
turn_context.request_user_input (flips 7); explicit
options supply still wins over tui derivation
(warnings/resume/theme/skills/first_run/tooltip);
adopt or replace tui config.toml persistence writes
(serialize queue/overridden/lock notices); slash_
visible gated set; session registry/thread switch +
exit token-usage line + goal tokens; goal/review/
side thread semantics. Until then those frames
differ by supply, not by tui surface.

### ococ overlap candidates (registered only)

Unchanged from round six, plus: session supply scan
<-> lib session-file listing in mini loop; selection
drag shape <-> tui_input mouse handling. No
replacement performed; differential convergence
first per standing instruction.

## Differential fix round eight (2026-12-24, T7)

Only `occx/lib/tui/` touched; no commit/push/relay.
PTY pass nine vs oracle (evidence
~/workspace/occx-scan-home/tui8/): consistent
84 -> 91, version-drift 2, true-diff 46 -> 39,
blocked-live 137 (flips 26,47,58,59,87,88,89; full
record in DIFFERENTIAL_SCAN_VERDICTS.md fix round
eight). Selftest 196 checks ok; dune build
occx/lib/tui/codex_tui_selftest.exe and occx/bin/main.exe
pass with --build-dir ~/workspace/occx-scan-home/tui8/build
(/tmp tmpfs filled by eight concurrent tracks).

New module (semantic name, <= 2000 lines):
- codex_copy_mode_surface (244): transcript copy-mode
  targets (whole/code/blockquote/user), navigation,
  footer, target row spans, reveal-scroll margin rule.
Changed: codex_render (composer gap row, transcript
cell spans, explicit scroll + bold-reverse highlight,
status/warning/hint colours, narrow warning label),
codex_session_state (copy-mode paint, wheel scroll_back
with centred follow control, worked-separator blanking
when scrolled), codex_interactive_session (copy
begin/nav/Enter-stays, wheel, esc/enter latest,
unrecognized draft), codex_markdown (block row spans,
task ☑/☐, blockquote green, colour palette),
codex_composer + codex_mentions (slash no-matches
popup, usage/gated popup filter, selected clamp),
codex_text (URL wrap breaks after '/'),
codex_bash_highlight (coldark palette),
codex_session_supply (config toggle initial state),
codex_session_entry (dispatch toggles, panic backtrace),
dune (1 module), selftest (+5 checks, status colours).

Root supply checklist (integrator): wire
request_user_input/MCP elicitation to
turn_context.request_user_input (flips 7); emit exec
tool cells + function_call_output feedback (157);
explicit options supply still wins over tui derivation;
slash_visible hide usage/gated/daybreak; session
registry/thread switch + exit token usage + goal
tokens. Until then those frames differ by supply, not
by tui surface.

### ococ overlap candidates (registered only)

Unchanged from round seven, plus: copy-mode navigation
<-> lib/tui_input selection shape; wheel scroll/follow
<-> lib/mini_live scrollback. No replacement performed;
differential convergence first per standing instruction.

## Differential fix round nine (2026-12-24, T7)

Only `occx/lib/tui/` touched; no commit/push/relay.
PTY pass ten vs oracle (evidence
~/workspace/occx-scan-home/tui9/): consistent
91 -> 104, version-drift 2, true-diff 39 -> 26,
blocked-live 137 (flips 22,23,31,71,77,90,94,148,
152,242,252,253,260; full record in
DIFFERENTIAL_SCAN_VERDICTS.md fix round nine).
Selftest 201 checks ok; dune build
occx/lib/tui/codex_tui_selftest.exe and occx/bin/main.exe
pass with --build-dir ~/workspace/occx-scan-home/tui9/build.

New module (semantic name, <= 2000 lines):
- codex_update_prompt_surface (200): version parse/
  is_newer, version.json cache + dismiss, install-method
  env actions, prompt lines/selection.
Changed: codex_markdown (inline-vis directive rewrite
+ thread-dir link labels, recursive blockquote render,
nested list indent 4), codex_session_supply
(notification settings, resume entries all-cwd +
created age, archived restore, project-config override
+ effective toggle state), codex_picker_surfaces
(resume filter state/rows, archived/search empty
shapes), codex_interactive_session (resume refresh +
Already-viewing + archived restore, slash dispatch and
picker keys during turns, picker wrap, config
overridden notice, agent-text notification, MCP
elicitation callback), codex_session_state
(notify_user, request_elicitation in turn_context,
reduced-motion Working line), codex_render (Working
shimmer/reduced styling), codex_terminal (notification
auto method + tmux passthrough), codex_session_entry
(update prompt sub-loop before onboarding, vis context,
test notification via configured method),
codex_elicitation_surface (MCP elicitation request/
outcome types), dune (1 module), selftest (+5 checks).

Root supply checklist (integrator): wire
request_user_input/MCP elicitation to
turn_context.request_user_input/request_elicitation
(flips 7); emit exec/apply_patch tool cells +
function_call_output feedback (157, 146/147); explicit
options supply still wins over tui derivation; session
registry/thread switch + exit token usage + goal
tokens. Until then those frames differ by supply, not
by tui surface.

### ococ overlap candidates (registered only)

Unchanged from round eight, plus: update prompt picker
<-> lib/tui_dialog.ml option list; notification method
selection <-> lib/tui_notty.ml OSC emission. No
replacement performed; differential convergence first
per standing instruction.

## Differential fix round ten (2026-12-24, T7)

Only `occx/lib/tui/` touched; no commit/push/relay.
PTY pass eleven vs oracle (evidence
~/workspace/occx-scan-home/tui10/): consistent
104 -> 115, version-drift 2, true-diff 26 -> 15,
blocked-live 137 (flips 43,53,55,74,75,76,78,79,98,
100,254; full record in DIFFERENTIAL_SCAN_VERDICTS.md
fix round ten). Selftest 206 checks ok; dune build
occx/lib/tui/codex_tui_selftest.exe and
occx/bin/main.exe pass with --build-dir
~/workspace/occx-scan-home/tui10/build.

New modules (semantic names, each <= 2000 lines):
- codex_tooltip_pool (338): 57 tooltip templates +
  2 experimental announcements, {key:...} placeholder
  resolution via catalog primary labels, desktop-app
  preferred tip gate, turn-tip frequency state
  machine (working 30s, completion every 3/max 2).
- codex_usage_notice (78): quota notice line builder
  + composer-hints gate, options.usage_notice supply.
Changed: codex_blossom_render (sequence fade/replay
phase+opacity, 50ms frame interval), codex_render
(blossom opacity ink, turn-tip trailing-blank
suppression), codex_session_state (blossom overlay
width+opacity, reduced-motion hide, turn-tip state,
leader footer, usage notice above composer,
turn_context emit_exec/emit_patch/emit_mcp_tool_call
supply), codex_interactive_session (ctrl-z suspend
restore/kill(0,SIGTSTP)/SIGCONT park, ctrl-x leader
chord routing, completion turn tip commit/remove),
codex_selection_surface (markdown table grid
detection, cell hit, rectangle highlight, markdown
table payload), codex_elicitation_surface (JSON
parse of request_user_input args, answers/outcome
JSON serializers), codex_history_render (turn-tip
line styling), codex_session_entry (50ms replay
poll, Random seed), dune (3 modules incl. codex_blocking_prompts split
out of codex_interactive_session for the line cap),
selftest (+5 checks).

Root supply checklist (integrator): wire
request_user_input/MCP elicitation to
turn_context.request_user_input/request_elicitation
(request_of_args_json/answers_to_json boundary,
flips 7); call ctx.emit_exec/emit_patch +
function_call_output feedback (157, 146/147);
options.usage_notice rate-limit data (150);
explicit options supply still wins over tui
derivation; session registry/thread switch + exit
token usage + goal tokens. Until then those frames
differ by supply, not by tui surface.

### ococ overlap candidates (registered only)

Unchanged from round nine, plus: tooltip pool/turn
tips <-> lib/tui_dialog.ml option list shape (no
pool counterpart); table grid selection <->
lib/tui_input mouse selection shape; leader chord
routing <-> lib/tui_keybind.ml chord handling;
suspend/resume <-> lib/tui_notty.ml terminal
restore shape. No replacement performed;
differential convergence first per standing
instruction.


### Differential fix round eleven (PTY pass twelve)

Only occx/lib/tui/ changed; no commit, no push.
Scan home ~/workspace/occx-scan-home/tui11 (mock
Responses 127.0.0.1:18721, fake key only; oracle
0.164.0-alpha.9 --no-daemon). Build:
TMPDIR=<scan>/tmp dune build --build-dir
/tmp/occx-build-tui (symlink into the scan home;
512M /tmp tmpfs cannot hold the ~800M build)
occx/lib/tui/codex_tui_selftest.exe occx/bin/main.exe.
Selftest 206 -> 210 checks ok. Counts: consistent
115 -> 117, version-drift 2, true-diff 15 -> 13,
blocked-live 137 (flips 80, 46; full record in
DIFFERENTIAL_SCAN_VERDICTS.md fix round eleven).

Changed (all <= 2000 lines, semantic names):
- codex_markdown: table column metrics/kind/floors/
  priority shrink/wrap/alignment transcription,
  pipe fallback at extreme widths.
- codex_selection_surface: wrapped table fragments
  merge across visual rows; highlight clamped to
  terminal width.
- codex_session_state: selection footer first-fitting
  candidates; copy toast replaces trailing blank;
  highlight width passed through.
- codex_exec_cell / codex_history_cell /
  codex_history_render: parsed exploration labels,
  Exec_group cell + styled render, exec connector.
- codex_session_supply: resume_replay reconstruction
  (exec/exploration/patch/MCP/web-search cells, plan
  mode, model+effort, spaced-JSON tolerance,
  item_completed precedence) and permission_state
  config derivation.
- codex_interactive_session: emit_exec exploration
  grouping; resume picker applies replay cells/plan/
  model.
- codex_local_dispatch: /permissions picker from
  permission_state (guardian row gate, current marker,
  selected index); status fallback Permissions row.
- codex_render: transcript lead-blank rules, YOLO
  header line, usage-notice warning style, copy-toast
  trailing-blank suppression.
- codex_usage_notice: UsageNoticeState machine,
  reset-date format, spend thresholds.
- codex_chatwidget: esc backtrack hint only on empty
  composer.
- codex_tui_selftest: +4 checks (narrow table wrap,
  wrapped fragment merge, exploration grouping,
  usage state machine).

Root supply checklist (integrator): wire
request_user_input/MCP elicitation to
turn_context.request_user_input/request_elicitation
(flips 7); call ctx.emit_exec/emit_patch/
emit_mcp_tool_call + function_call_output feedback
(157, live 146/147); UsageNoticeState snapshot supply
(150); status_lines Permissions from permission_state;
explicit options supply still wins over tui
derivation; session registry/thread switch + exit
token usage + goal tokens + cyber specialty remain
root data.

### ococ overlap candidates (registered only)

Unchanged from round ten, plus: markdown table
width/wrap <-> lib/tui_message.ml markdown kernel;
exec exploration grouping <-> lib/mini.ml tool entry
rendering; resume replay projection <-> lib/mini.ml
session-file scan; selection footer candidates <->
lib/tui_dialog.ml hint shape; permission picker <->
lib/tui_dialog.ml option list shape. No replacement
performed; differential convergence first per
standing instruction.

### Fix round twelve (pass thirteen)

- codex_exec_cell: tool preview last-3 + expand line,
  Exited (status N) header, middle-truncation ellipsis
  inside budget with transcript hint, user-shell
  Show details.
- codex_elicitation_surface: notes editor state
  machine (None-row Enter/Tab opens, esc/tab clears,
  j/k typing), user_note: encoding, answered-cell
  answer/note/unanswered/secret lines.
- codex_render: Mentions fixed 9-row results area,
  file row parent/kind columns, dim query row,
  dim+italic theme "no matches".
- codex_chatwidget: esc backtrack arm requires a
  previous user cell.
- codex_history_render: failed bullet bold/no-fg,
  Exited title parse.
- codex_picker_surfaces: theme no-match text.
- codex_tui_selftest: +2 checks (212 total).

### Fix round thirteen (pass fourteen)

- codex_local_dispatch: model/reasoning/advanced
  picker chain (per-row hints, current markers),
  permissions picker + indented full-access
  confirmation, picker_selected_hints/picker_indent,
  Slash_model_change/Slash_permission_requested.
- codex_interactive_session: nested picker back stack,
  s = session-only reasoning, experimental esc save,
  session model/permission state in /status + picker
  current marker, config persistence on default.
- codex_elicitation_surface: wrap navigation, h/l +
  ctrl-p/n question move with draft restore, space
  commit, backspace clear selection/answer, digit
  select-and-advance, cleared-selection hint.
- codex_session_state: blossom dismiss on non-startup
  transcript content, wheel-up clamp when transcript
  fits (no follow pill).
- codex_picker_surfaces: resume footer archive/esc
  clear conditionals.
- codex_tui_selftest: +4 checks.

### Fix round fourteen (pass fifteen)

- codex_root_supply (new, 542 lines): single-entry
  root consumption contract -- on_command exec feed,
  tool call/output pairing feed (patch/plan/search/
  MCP, no double exec/elicitation cells),
  request_user_input_arguments + MCP schema
  elicitation adapters, approval routing, session
  registry/usage snapshot -> options. Consumers and
  exact wiring in the module header.
- codex_elicitation_surface: legacy missing
  isBlocking defaults true (upstream unwrap_or(true)).
- codex_tui_selftest: +1 check (217 total) pinning
  the root-supply contract with a fake turn_context;
  --pty-harness prompt-sensitive through the adapters
  (ask/exec/failexec/emptyexec/filechange).

### Fix round fifteen (pass sixteen)

- codex_history_render: render_cell_detailed +
  format_duration_ms (detailed exec "$ cmd" / full
  output / check-cross result line).
- codex_history_cell: Exec/User_shell duration_ms.
- codex_render: overlay Transcript routes to detailed
  cell lines. codex_session_state/entry:
  browsing_origin_detailed. codex_interactive_session:
  esc detailed -> Browsing (origin detailed), esc
  Browsing restores origin, ctrl-t toggles details
  inside Browsing, user-shell duration measured,
  emit_exec ~duration_ms.
- codex_root_supply: on_command ?duration_ms.
- codex_local_dispatch: reasoning/advanced picker
  initial selection = current effort row.
- codex_tui_selftest: +1 check (218 total); harness
  exec branches pass ~duration_ms:707 supply.


### Unit-test surface scan (tui line)

Upstream 52baeae: 7,407 tests / 717 files. Selected
main-path pure clusters + true clusters (elicitation,
exec, table, fuzzy); 61 upstream tests mapped
semantically onto 16 new selftest checks (218 -> 234),
verdicts in `codex_unit_test_verdicts.ml` (13 clusters:
2 consistent, 8 true-diff-fixed, 3 not-mapped).
True roots fixed: wrap leading spaces + subsequent-indent
re-wrap; table escaped pipe + delimiter >=3 dashes
(markdown + streaming); paste-burst idle timeout 8ms
non-Windows, suppression deadline from last burst char,
flush_before_modified_input/decide_begin_buffer added;
chunking empty-queue immediate Smooth; history search
case-insensitive; textarea replace_range cursor/boundary;
keymap f13-f24/page-up/minus/alt--; elicitation OTHER
label kept (prior uncommitted fix reviewed and kept,
stale check updated). Not mapped: mention_codec history
encode/decode (21), diff_render detect_lang/snapshots,
chatwidget/app snapshot+suite (PTY/differential route).
ococ overlap registered only (tui_input, tui_dialog,
tui_message, mini); no replacement.

### Transcription completeness registry (tui line)

User redirect: completeness before correctness; stop
fixing/acceptance. Declaration scan of upstream
codex-rs/tui at 52baeae (1,529 .rs files): 25,710
declarations (fn/struct/enum/trait/type/const/static/
mod); 12,060 names already present in occx/lib/tui
text; remaining 13,650 registered semantically (kind,
source file:line, signature / const-type body / struct
fields / enum variants / trait members) in 20
`codex_transcription_residual_*` modules grouped by
area, plus all 1,789 non-.rs files (1,670 .snap
goldens, themes, fixtures, docs, scripts) in
`codex_transcription_residual_snapshots_assets`.
Summary/pins in `codex_transcription_residual_registry`
(unregistered = 0 under the name-presence metric;
registry presence does not claim bodies implemented
or correct). ococ overlap registry only.

### Body-implementation round (tui line, 2026-12-24)

Declaration registry is not body implementation: 189 of
the 13,650 registered residual declarations moved to
semantic 1:1 bodies (main-path first, completeness before
correctness), registry entries removed; residual 13,461
of 25,710 (12,060 name-present before + 189 body +
13,461 residual). New modules (semantic names, each
<= 2000 lines):

- codex_mention_history_codec (mention_codec.rs whole
  file, 49 decls incl. 21 inline tests as executable
  checks; dependency bodies: mention_sections,
  valid_thread_path/inert_title, is_cloud_skill_uri,
  is_valid_remote_plugin_id, PluginId::parse).
- codex_composer_history_recall (chat_composer_history.rs
  + search_batch.rs + tests, 68 decls: navigation,
  Ctrl+R unique-match search, pending entry/batch,
  bounded retry, stale-log rejection).
- codex_streaming_chunking_policy (streaming/chunking.rs,
  25 decls: adaptive drain hysteresis).
- codex_markdown_table_fence_checks (table_detect.rs
  30 inline tests over the existing detection body).
- codex_activation_key_guard (8+1 decls),
  codex_additional_dirs_warning (8 decls).
- selftest +7 checks (all upstream test lists + registry
  pins); dune +6 modules.

Remaining residual by kind: fn 11,796, const 662,
struct 608, enum 245, mod 55, type 45, static 43,
trait 7. Largest remaining main-path clusters:
bottom_pane/chat_composer.rs, resume_picker.rs,
bottom_pane/textarea.rs, bottom_pane/mod.rs,
markdown_render.rs, keymap.rs,
bottom_pane/list_selection_view.rs, app_server_session.rs,
wrapping.rs, diff_render.rs. ococ overlap registered
only; no replacement.

### Body-implementation round two (tui line, 2026-12-24)

257 more registered declarations moved to semantic 1:1
bodies (main-path whole files first, completeness before
correctness, no test-form copying: inline-test declarations
stay registered); registry entries removed, residual
13,461 -> 13,204 of 25,710 (12,060 name-present before +
446 body + 13,204 residual). New modules (semantic names,
each <= 2000 lines, 4,722 lines total):

- codex_safety_buffering_state (chatwidget/
  safety_buffering.rs, 20), codex_interrupt_queue
  (chatwidget/interrupts.rs body, 15),
  codex_turn_lifecycle_state (chatwidget/turn_lifecycle.rs
  body, 16), codex_async_question_state (chatwidget/
  questions.rs, 19), codex_service_tier_state (chatwidget/
  service_tiers.rs, 18), codex_model_popup_state
  (chatwidget/model_popup_state.rs, 17).
- codex_composer_edit_history (bottom_pane/chat_composer/
  edit_history.rs, 17), codex_composer_layout_rows
  (bottom_pane/chat_composer/composer_layout.rs, 13),
  codex_bottom_pane_view_contract (bottom_pane/
  bottom_pane_view.rs trait defaults, 18),
  codex_effort_status_line_transition (bottom_pane/
  effort_status_line.rs, 18), codex_shortcut_hud_layout
  (bottom_pane/shortcut_hud.rs, 13).
- codex_app_history_ui (app/history_ui.rs, 27, incl.
  platform desktop-launch variants),
  codex_markdown_table_key_value (markdown_render/
  table_key_value.rs, 19), codex_style_semantic_surface
  (style.rs body, 27, plus contrast foreground/selection
  dependency bodies).

Host/widget effects are explicit state records plus ordered
effect lists; guard order, wording, constants and state
transitions follow upstream. selftest +14 body checks.
Remaining residual by kind: fn 11,592, const 630, struct
597, enum 236, mod 55, type 45, static 43, trait 6.
Largest remaining main-path clusters: bottom_pane/
chat_composer.rs, resume_picker.rs, bottom_pane/textarea.rs,
bottom_pane/mod.rs, markdown_render.rs, keymap.rs,
bottom_pane/list_selection_view.rs, app_server_session.rs,
wrapping.rs, diff_render.rs. ococ overlap registered only
(tui_dialog/tui_input/tui_message/mini/tui_theme shapes
named in module headers); no replacement.

### Body-implementation round three (tui line, 2026-12-24)

Completeness deepening round two, main clusters
chat_composer / resume_picker / textarea: 320 more
registered declarations moved to semantic 1:1 bodies
(no test-form copying; inline-test declarations stay
registered); registry entries removed, residual
13,204 -> 12,884 of 25,710 (12,060 name-present before +
766 body + 12,884 residual). New modules (semantic
names, each <= 2000 lines, 4,687 lines total):

- codex_textarea_vim_objects (textarea/vim.rs +
  vim_counts.rs, 25), codex_textarea_core_state
  (textarea.rs 86-520 + editing/single_line/register/
  paste_anchor, 42), codex_textarea_mouse_wrap
  (mouse/wrapping/hyperlinks/vim_search, 26).
- codex_composer_draft_attachments (draft_state/
  attachment_state/image_paste/history_search_draft,
  27), codex_composer_inline_status (inline_input/
  status_surface/warning_notice/popup_state, 26),
  codex_composer_hints_mouse (passive_hints/
  agents_navigation/mouse/vim_register/vim_search/
  sparkle_field, 25), codex_composer_config_catalog
  (chat_composer.rs 562-1550, 51).
- codex_resume_picker_pagination (page_loading/catalog/
  layout/sources, 17), codex_resume_picker_archive_preview
  (archive + transcript_preview, 15),
  codex_resume_picker_surface (resume_picker.rs
  104-520 + 2619-2740 + 2891-3335 + 4137-4230, 66).

Host/widget effects are explicit state records plus
ordered effect lists; guard order, wording, constants
and state transitions follow upstream. selftest +10
body checks. Remaining residual by kind: fn 11,354,
const 611, struct 561, enum 211, mod 55, type 43,
static 43, trait 6. Largest remaining clusters:
bottom_pane/chat_composer.rs 327, resume_picker.rs 222,
app/tests.rs 208, chatwidget/tests/status_and_layout.rs
203, bottom_pane/mod.rs 195, bottom_pane/textarea.rs
185, chatwidget/tests/slash_commands.rs 176,
markdown_render.rs 139, keymap.rs 124,
bottom_pane/list_selection_view.rs 117. ococ overlap
registered only (tui_input/tui_dialog/tui_message/mini
shapes named in module headers); no replacement.

### Body-implementation round four (tui line, 2026-12-24)

Completeness deepening round three, main-path clusters:
419 more registered declarations moved to semantic 1:1
bodies -- the non-test bodies of the four largest
residual clusters (no test-form copying; inline-test
module declarations stay registered); registry entries
removed, residual 12,884 -> 12,465 of 25,710 (12,060
name-present before + 1,185 body + 12,465 residual).
New modules (semantic names, each <= 2000 lines, 7,768
lines total):

- codex_textarea_editing_surface (textarea.rs 538-2629,
  79 fn: element-aware boundaries, replace-range family,
  cursor geometry, word boundaries, kill/yank register,
  atomic elements, vim operator/motion/text-object, key
  routing, scroll and masked/styled render plans).
- codex_composer_draft_submission (chat_composer.rs
  draft lifecycle, completion tokens, mention targets,
  submission guards and slash dispatch, 63) and
  codex_composer_popup_render (file/skill/mentions-v2
  popup routing, footer precedence, render paint plan,
  27); chat_composer.rs non-test body complete (90).
- codex_resume_picker_run_state (resume_picker.rs entry
  points, page loading, picker state machine, search,
  pagination, transcript overlay, 72) and
  codex_resume_picker_row_render (toolbar, dense/
  comfortable rows, footer packing, expanded details,
  transcript preview lines, 42); resume_picker.rs
  non-test body complete (114).
- codex_bottom_pane_view_stack (bottom_pane/mod.rs
  params, composer catalog delegates, status
  indicator/timer, view stack, delayed prompts, 83) and
  codex_bottom_pane_render_dispatch (selection-view
  replacement, dismissal, pending previews, interrupt
  routing, clipboard/history delegates, renderable
  layout plan, 53); bottom_pane/mod.rs non-test body
  complete (136).

Host/widget effects are explicit state records plus
ordered effect lists; guard order, wording, constants
and state transitions follow upstream (paste-burst
flush delay 9ms = 8ms char interval + 1ms; prompt idle
delay and quit-shortcut timeout 1s). selftest +8 body
checks, 273 checks ok. Remaining residual by kind:
fn 10,958, const 604, struct 554, enum 203, mod 54,
type 43, static 43, trait 6. Largest remaining
clusters: bottom_pane/chat_composer.rs 237 and
resume_picker.rs 108 and bottom_pane/textarea.rs 106
and bottom_pane/mod.rs 59 (all inline tests now),
app/tests.rs 208, chatwidget/tests/status_and_layout.rs
203, chatwidget/tests/slash_commands.rs 176,
markdown_render.rs 139, keymap.rs 124,
bottom_pane/list_selection_view.rs 117. ococ overlap
registered only (tui_input/tui_dialog/mini shapes named
in module headers); no replacement. Only occx/lib/tui/
files changed; not committed, not pushed.

### Body-implementation round five (tui line, 2026-12-24)

Completeness deepening round four: chat_composer /
resume_picker / textarea non-test bodies were already
complete (residual there is inline tests only), so this
round whole-file body-implements the next largest
non-test clusters: 354 more registered declarations
moved to semantic 1:1 bodies (no test-form copying;
cfg(test) question_math_ranges and TEST_THEME statics
plus inline-test modules stay registered); registry
entries removed, residual 12,465 -> 12,111 of 25,710
(12,060 name-present before + 1,539 body + 12,111
residual). New modules (semantic names, each <= 2000
lines, 8,288 lines total):

- codex_markdown_render_writer + codex_markdown_event_parser
  + codex_markdown_table_render (markdown_render.rs
  non-test body, 99: styles from theme scopes, writer
  event handlers, list/task markers, link label/target
  policy, table metrics/width allocation/shrink
  priority, row/separator/pipe rendering, spillover
  detection).
- codex_list_selection_surface
  (bottom_pane/list_selection_view.rs, 65: side layout
  geometry, toggle prefixes, tabs/search filtering,
  disabled skipping, key handling, footer reserve,
  desired-height/render plan).
- codex_wrapping_url_surface (wrapping.rs, 55:
  grapheme projection placeholders, URL detection,
  mixed-URL packing, adaptive/standard wrap with source
  ranges).
- codex_diff_render_surface (diff_render.rs, 51:
  palette constants, background resolution, summary/
  preview blocks, hunk walking, hard wrap, gutter/sign/
  content styles).
- codex_highlight_theme_surface (render/highlight.rs,
  44: singletons, theme name resolution/validation
  wording, alpha decoding, scope backgrounds,
  guardrails 512KiB/10k lines/4KiB, bash token cap).
- codex_stream_controller_core (streaming/controller.rs,
  40: StreamCore stable/tail partitioning, holdback
  tail budget, resize/mode recompute, agent/plan
  controllers and plan display lines).

Host effects are explicit state records, hooks and
ordered effect lists; guard order, wording, constants
and state transitions follow upstream. selftest +8 body
checks, 281 checks ok. Remaining residual by kind:
fn 10,679, const 570, struct 530, enum 196, mod 54,
type 38, static 39, trait 5. Largest remaining
clusters: bottom_pane/chat_composer.rs 237,
app/tests.rs 208, chatwidget/tests/status_and_layout.rs
203, chatwidget/tests/slash_commands.rs 176,
history_cell/tests.rs 132, keymap.rs 124,
ui_tree_tests.rs 120, markdown_render_tests.rs 118,
resume_picker.rs 108, bottom_pane/textarea.rs 106,
app_server_session.rs 104 (mostly inline tests now).
ococ overlap registered only (tui_input/tui_dialog/
tui_message/mini shapes named in module headers); no
replacement. Only occx/lib/tui/ files changed.

### Body-implementation round six (tui line, 2026-12-24)

Completeness deepening round five: 356 more registered
declarations moved to semantic 1:1 bodies -- whole
non-test bodies of the largest remaining main-path
clusters (inline-test modules stay registered); registry
entries removed, residual 12,111 -> 11,755 of 25,710
(12,060 name-present before + 1,895 body + 11,755
residual). New modules (semantic names, each <= 2000
lines, 7,054 lines total):

- codex_keymap_chord_context_surface (keymap/chords.rs,
  67: context-set flags/gating incl. contains_action and
  voice-toggle conflicts, chord construction from config
  with g g defaults and leader cap, hints, pending
  visibility 350ms/1s, dispatch tokens F25..F255, reserved
  stroke validation wording).
- codex_app_server_session_surface (app_server_session.rs,
  55: typed thread/turn/goal/review/skills request
  wrappers with upstream error wrapping, automatic naming
  gates, start/resume/fork params, permission-profile
  projection, session-state decoding, rate-limit
  snapshots).
- codex_onboarding_auth_surface (onboarding/auth.rs, 43:
  sign-in states/options, pick-mode/success/api-key render
  copy, api-key entry/paste handling, login lifecycle and
  notifications) and codex_onboarding_screen_surface
  (onboarding/onboarding_screen.rs, 28: step state,
  animation suppression, event-loop transitions, trust
  persistence).
- codex_keymap_runtime_surface (keymap.rs, 40: per-context
  binding tables in upstream field order, hint lookup,
  list dispatch, base-layout fallback, image-paste gating,
  binding-spec resolution) and
  codex_app_event_routing_surface (app.rs, 33: collab
  probes, default exec decisions, begin/prepare/route/
  dispatch event pipeline, frame rendering plan).
- codex_approval_overlay_surface (bottom_pane/
  approval_overlay.rs, 31: request records, LIFO queue,
  decision dispatch, header/options/permission-rule copy),
  codex_slash_dispatch_surface (chatwidget/
  slash_dispatch.rs, 31: bare/inline dispatch tables,
  active-task blocking, queued drain policy) and
  codex_selection_popup_common_surface (bottom_pane/
  selection_popup_common.rs, 28: column derivation, menu
  inset, window/wrapped-viewport math, render plans).

Host effects are explicit state records, hooks and
ordered effect lists; guard order, wording, constants and
state transitions follow upstream. selftest +9 body
checks. Remaining residual by kind: fn 10,407, const 531,
struct 496, enum 188, mod 54, type 38, static 38,
trait 3. Largest remaining clusters are inline tests
(bottom_pane/chat_composer.rs 237, app/tests.rs 208,
chatwidget/tests/status_and_layout.rs 203,
chatwidget/tests/slash_commands.rs 176); largest
remaining non-test clusters: bottom_pane/footer.rs 27,
bottom_pane/chat_composer/sparkle.rs 24, chatwidget/
tool_lifecycle.rs 23, status/card.rs 22, tui/
windows_console.rs 21, pager_overlay.rs 21, bottom_pane/
multi_select_picker.rs 21, keymap_setup.rs 20. ococ
overlap registered only (tui_input/tui_dialog/
tui_message/mini shapes named in module headers); no
replacement. Only occx/lib/tui/ files changed.

### Body-implementation round seven (tui line, 2026-12-24)

Completeness deepening round six: 358 more registered
declarations moved to semantic 1:1 bodies -- whole non-test
bodies of the largest remaining main-path clusters
(inline-test modules stay registered; cfg(test) non-module
declarations included as registered, as before); registry
entries removed, residual 11,755 -> 11,397 of 25,710
(12,060 name-present before + 2,253 body + 11,397
residual). New modules (semantic names, each <= 2000
lines, 6,408 lines total):

- codex_footer_surface (bottom_pane/footer.rs, 27: mode
  transitions, single-line collapse order, mode/goal/right
  indicators, side-context line, right-aligned geometry,
  hint items, passive status composition),
  codex_sparkle_surface (chat_composer/sparkle.rs, 24:
  draft/phase, arming gates, key/paste/replaced tracking,
  render gate/fade), codex_tool_lifecycle_surface
  (chatwidget/tool_lifecycle.rs, 23: patch/image/MCP/web/
  collab/sub-agent routing, pending MCP, computer grouping).
- codex_status_card_surface (status/card.rs, 22: report
  state, token/context spans, rate-limit rows, permission
  label, tab/full-report assembly, copy text),
  codex_multi_select_picker_surface (21: items/builder,
  reorder guards, preview, match_item),
  codex_bedrock_onboarding_surface (onboarding/bedrock.rs,
  20: wizard state/methods/confirm, GovCloud guidance,
  discovery/setup plans), codex_status_indicator_surface
  (19: header sample timing, details/inline/hook updates,
  wrapped details).
- codex_app_command_sender_surface (app_command.rs 15 +
  app_event_sender.rs 18: redacted realtime payloads, cloud
  intent, view routing/scoping, parked-voice allowance,
  migration), codex_chatwidget_constants_paste_burst_surface
  (chatwidget.rs constants/init 18 + paste_burst.rs 18),
  codex_activity_rate_limit_surface (analytics/
  activity_chart.rs 18 + status/rate_limits.rs 18: 52-week
  bucketing/levels, snapshot display, compose-many ordering/
  staleness, USD/credit formatting).
- codex_markdown_links_surface (markdown_render/
  local_links.rs 18 + markdown.rs 15: location suffixes,
  sidebar/bare links, display shortening, entry points,
  md-fence table unwrapping), codex_popup_catalog_surface
  (skill_popup.rs 16 + command_popup.rs 16: cloud-skill
  preparation, mention tiers/frequency order, command
  filtering/availability/rows), codex_launch_statusline_surface
  (app/model_welcome/launch.rs 16 + chatwidget/
  statusline_state.rs 16: launch gates, upgrade/save plans,
  statusline projection types/run state).

Host effects are explicit state records, hooks and ordered
effect lists; guard order, wording, constants and state
transitions follow upstream. selftest +13 body checks.
Remaining residual by kind: fn 10,162, const 487, struct
457, enum 166, mod 54, type 32, static 36, trait 3.
ococ overlap registered only (tui_input/tui_dialog/
tui_message/mini shapes named in module headers); no
replacement. Only occx/lib/tui/ files changed; not
committed, not pushed.

### Body-implementation round eight (tui line, 2026-12-24)

Completeness deepening round seven: 364 more registered
declarations moved to semantic 1:1 bodies -- whole non-test
bodies of the largest remaining main-path clusters
(inline-test modules stay registered; keymap_setup.rs 17
non-test deferred, 2,181 lines with 61 inline-test
residual); registry entries removed, residual
11,397 -> 11,033 of 25,710 (12,060 name-present before +
2,617 body + 11,033 residual). New modules (semantic
names, each <= 2000 lines, 5,682 lines total):

- codex_pager_sixel_surface (pager_overlay.rs 21: overlay
  routing, key/navigation hints, header/content/bottom-bar
  paint plans, cached renderable, history state, static
  overlay events; pets/sixel.rs 20: RGB332 palette, band
  encoding, run compression, byte-exact DCS output) and
  codex_windows_console_ui_tree_surface (tui/
  windows_console.rs 20: VT/reporting session state,
  probe/framed/handoff guards; ui_tree.rs 18: element,
  icon/badge/list/text/link/row props, href validation).
- codex_image_protocol_submission_surface
  (terminal_capabilities/images.rs 15: Orca/iTerm2/Kitty/
  Sixel detection, version gate; user_message_submission.rs
  15: admission/failure classification, cloud settings
  staging/toggle, steer-race parsing) and
  codex_async_question_picker_usage_surface (async_questions/
  state.rs 15: append/skip/confirm/reconcile/retire/restore;
  picker_usage.rs 14: bounded history, lock/merge persist).
- codex_clipboard_permission_surface (chatwidget/
  clipboard.rs 14: image-paste lifecycle, repeat suppression,
  copy feedback; permission_discovery.rs 14: arg parsing,
  inline selection, discovery cache/retry) and
  codex_statusline_reader_asset_pack_surface (statusline_
  reader.rs 14: selection gates, debounce/refresh/retry
  timing, failure wording; pets/asset_pack.rs 14: CDN URL
  policy, download limit, staging/install fallback).
- codex_windows_probe_dot_upload_surface (terminal_probe/
  windows.rs 14: peek/replay record preservation, OSC vs
  console palette; dot/upload.rs 14: MIME/ID checks,
  download-location policy, preview retry, upload guards/
  multipart/reuse) and codex_effort_ignition_surface
  (effort_ignition.rs 14 + styles 13: tiers/hues/durations,
  bands/crest/ease/envelope, tint/glyph paint plans).
- codex_local_settings_reflow_surface (local_settings.rs
  13: feature pins, host-only audio/analytics, live-setting
  preservation, copy-on-select, reflow config;
  transcript_reflow.rs 13: width/pending/stream-repair
  state) and codex_agent_navigation_voice_owner_surface
  (agent_center/navigation.rs 13: row layout, visible page,
  section/page jumps, mouse/click; voice_owner.rs 13:
  background owner routing, control/retire/restore/detach).
- codex_mcp_startup_exec_model_surface (mcp_startup.rs 13:
  diagnostic dedup, header, summary warnings, lag finish;
  exec_cell/model.rs 13: output line counts, exploring
  grouping, completion routing) and
  codex_thread_usage_session_recovery_surface (status/
  thread_usage.rs 13: labels, grouped percentages, credit/
  USD formatting; session_state.rs 12: confirmed
  permissions, roots retargeting; startup_recovery.rs 12:
  draft/migration-hint stages, unsent-draft escaping).

Host effects are explicit state records, hooks and ordered
effect lists; guard order, wording, constants and state
transitions follow upstream. selftest +12 body checks.
Remaining residual by kind: fn 9,916, const 438, struct
414, enum 144, mod 54, type 30, static 34, trait 3.
ococ overlap registered only (tui_dialog/tui_message/mini
shapes named in module headers); no replacement. Only
occx/lib/tui/ files changed.

### Body-implementation round nine (tui line, 2026-12-24)

Completeness deepening round eight: 357 more registered
declarations moved to semantic 1:1 bodies -- whole non-test
bodies of the largest remaining main-path clusters (inline-test
modules stay registered; git_action_directives.rs inline test
fn stays registered, so 10 of its 11); registry entries
removed, residual 11,033 -> 10,676 of 25,710 (12,060
name-present before + 2,974 body + 10,676 residual). New
modules (semantic names, each <= 2000 lines, 5,222 lines
total):

- codex_side_thread_surface (app/side.rs 31: parent-status
  labels/changes, sync label composition, focus/target
  routing, discard/interrupt-for-close, fork config, start
  guards/wording, creation apply; app_server_session/
  side_chat_history.rs 12: boundary checkpoint, inherited
  name, prompt preview, attached query/list/delete/prompt
  paging).
- codex_terminal_handoff_exec_render_surface (tui.rs 21:
  initialized terminal, alternate-scroll ANSI, raw/keyboard/
  handoff restore order, deferred clear, pending history
  merge, notification settings, discard-after-transition,
  shortcut HUD, Windows VT enable; exec_cell/render.rs 12:
  output params, active command, dimmed lines, ellipsis
  text/rows, prefixed-block layout).
- codex_keymap_setup_capture_surface (keymap_setup.rs 19:
  action/replace/conflict menus, capture view, edit intents
  with stale-binding guard, active specs with partial-leader
  expansion, config key specs; keymap_setup/debug.rs 12:
  inspector lines, delayed hint 3s, modifier labels;
  onboarding/keys.rs 11 fixed shortcuts).
- codex_theme_status_style_surface (status_line_style.rs 12:
  accents/scopes/fallbacks, segment assembly, soften math
  85%/100%; ui_tree/theme.rs 12: render theme, inline-code,
  semantic/badge tint 0.15, HexRgb, TextWeight;
  theme_picker.rs 11: preview rows, diff kinds, subtitle
  width, picker params).
- codex_startup_misalignment_warnings_surface
  (startup_submission.rs 12: target, restore gate pipeline,
  key handling, cloud confirm/bind, hint; misalignment_
  policy.rs 12: precaution view, continuation bound,
  op rejection, review identity, clear-for-new-turn;
  warnings.rs 11: dedup state, fallback-metadata slug,
  discovery warning, event handling).
- codex_bottom_startup_questions_banner_surface
  (bottom_pane/startup.rs 12: submit/action/cursor/editor
  key sets, undo/recovery, paste-burst flush; questions.rs
  12: editor lifecycle, summary gating, surface/accent/
  panel hint; actionable_banner.rs 12: banner/inline types,
  hint matrix, dismissal and key guards).
- codex_backend_agent_thread_settings_surface
  (backend_sessions.rs 12: discovered cloud types, initial/
  entry/slot, from_initial, listening; agent_picker.rs 12:
  view/page/max constants, collab refresh, picker paging
  100/1000, apply/visibility/notification; thread_settings
  .rs 11: model/reasoning/plan/override params, cyber
  profile gating, retained-blank apply, has-changes).
- codex_git_goal_status_format_surface
  (git_action_directives.rs 10: directive enum, markdown
  parse/strip/code-comment rewrite, integer/priority;
  goal_files.rs 11: prefix/suffix/name, materialize order,
  objective path/reference bounds, append section, image
  extension; status/format.rs 11: field id/field/row/tab,
  formatter geometry, wrapped row, push_label).
- codex_transcript_select_keyboard_surface (select_mode/
  table.rs 11: table mark/kind, hit, start cells/text,
  cell-text cursor, move/sync; blocks.rs 11: block mark,
  expansion target, hints wording, toggle/install/sync,
  level change, sibling move; shortcut_overlay/keyboard.rs
  11: geometry constants, for_width/nav_start, unshift,
  keyboard styles).
- codex_realtime_exec_mentions_surface
  (realtime_split_flap.rs 11: durations 675/180/135ms,
  sample window, cell, animate/flap glyph math; exec_state
  .rs 11: running command, process summary recent lines,
  wait state/streak, source/tool-call predicates;
  mentions_v2/render.rs 11: popup height, popup/rows plan,
  build/content/primary/highlighted/secondary/path spans,
  primary width, file-name start).

Host effects are explicit state records, hooks and ordered
effect lists; guard order, wording, constants and state
transitions follow upstream. selftest +10 body checks.
Remaining residual by kind: fn 9,663, const 388, struct
378, enum 129, mod 54, type 27, static 34, trait 3.
ococ overlap registered only (mini/tui_input/tui_dialog/
tui_message shapes named in module headers); no
replacement. Only occx/lib/tui/ files changed; not
committed, not pushed.

### Body-implementation round ten (tui line, 2026-12-24)

Completeness deepening round nine: 356 more registered
declarations moved to semantic 1:1 bodies -- whole non-test
bodies of the largest remaining main-path clusters
(chat_composer reconnect/slash_argument/completion_target
and mentions_v2 first, per main-path priority; textarea
residual is inline tests only, resume_picker likewise);
cfg(test) and inline-test declarations stay registered
(terminal_palette test palette, terminal_stderr macOS test
module, pets catalog test spritesheet, inline_visualization
counters, app_server_event_targets tests).  Registry
entries removed, residual 10,676 -> 10,320 of 25,710
(12,060 name-present before + 3,330 body + 10,320
residual).  New modules (semantic names, each <= 2000
lines, 5,435 lines total):

- codex_composer_reconnect_mentions_surface
  (chat_composer/reconnect.rs 10: restricted modes,
  disconnected selection carry, handoff key routing;
  slash_argument.rs 6 + mcp COLLAPSED + named PROBE:
  choices, target gates, popup sync/key handling;
  completion_target.rs 2: dollar-query classification and
  token arbitration; mentions_v2/popup.rs 10 and
  search_catalog.rs 10: popup/file-search state, skill/
  plugin/task catalog; file_search.rs 9: session manager).
- codex_terminal_palette_stderr_alternate_surface
  (terminal_palette.rs 9: rgb/indexed, xterm fixed colors,
  OSC 10/11 replies, attempted cache; tui/terminal_stderr
  .rs 7: macOS suppression state; tui/alternate_screen.rs
  9: pointer/mouse/keyboard pairing; terminal_program_
  status.rs 9: OSC 7501/21337 status cache and ANSI).
- codex_pets_catalog_preview_protocol_surface (pets/
  catalog.rs 8: frame geometry and 8 built-in pets;
  image_protocol.rs 10: Kitty transmit/move/delete, Sixel
  cache; preview.rs 10: picker preview state/render).
- codex_recap_inline_visualization_surface (recap/mod.rs
  10: season/invitation/idle/offer; recap/display.rs 9:
  viewport, blossom composite, quadrant cells;
  inline_visualization.rs 10: directive constants, context
  resolution, rewrite decisions, trusted links).
- codex_app_event_link_provider_surface (app/app_server_
  event_targets.rs 2: request/notification thread routing
  tables; app/link_hover.rs 10: hover gates, preview,
  painted link, passive drag; app/provider.rs 10: provider
  list/item/hint/details wording).
- codex_app_terminal_resume_star_statusline_surface (app/
  terminal_resume.rs 10: OSC 7577 launch/write-access/
  reporter publish; app/model_welcome/star.rs 10: palette,
  star shape, Braille digits verbatim, glyphs/unpack/pairs;
  app/statusline_picker.rs 9: discovery failures, rows,
  applies-to, open/choose gates).
- codex_bottom_async_questions_verification_surface
  (async_questions/input.rs 10 and layout.rs 2: Other
  routing, prefix/input geometry, section layout;
  user_verification.rs 10: decision/state/shortcuts/details;
  status_surface_preview.rs 10: preview values, rate-limit
  copy, picker rows).
- codex_chatwidget_config_image_transcript_surface
  (config_panel.rs 10: editor routing, preference apply,
  refresh; image_submission.rs 10: serialized preparation,
  32MiB budget, restore/requeue; transcript.rs 10: layout
  cache key, cloud replay, copy/turn resets;
  input_receipts.rs 9: admission, hold/requeue/restore).
- codex_windows_sandbox_pipe_snapshot_surface
  (windows_sandbox_prompts.rs 10: enable/fallback items,
  counters, setup status; ide_context/windows_pipe.rs 10:
  overlapped completion, owner validation, timeout;
  transcript_view/snapshot.rs 10: capture/hold/release/
  rewrap retention).
- codex_analytics_report_sections_client_surface
  (report_data.rs 10: projection records; models.rs 9:
  account kind, credit groupings, history types;
  sections.rs 9: section order, range groups, start/change
  range; client.rs 9: trust gate, identity, grouping
  coercion, route table, error wording).
- codex_app_dynamic_tools_view_history_surface
  (app/dynamic_tool_tasks.rs 9: archive wait, stale
  cancellation, backend generations, reply; app/
  view_history.rs 9: history output, reflow, fragment
  discard/correction; app_backtrack/browsing.rs 9: origin
  retention, primed cancel, details).

Host effects are explicit state records, hooks and ordered
effect lists; guard order, wording, constants and state
transitions follow upstream.  selftest +11 body checks,
336 checks ok.  Remaining residual by kind: fn 9,418,
const 350, struct 329, enum 113, mod 52, type 26,
static 29, trait 3.  ococ overlap registered only
(tui_input/tui_dialog/tui_message/mini shapes named in
module headers); no replacement.  Only occx/lib/tui/ files
changed; not committed, not pushed.

### Body-implementation round eleven (tui line, 2026-12-24)

Completeness deepening round ten: 352 more registered
declarations moved to semantic 1:1 bodies -- whole
non-test bodies of the largest remaining main-path
clusters (chat_composer/resume_picker/textarea residual
is inline tests only, so the next 9/8/7-declaration
files); registry entries removed, residual 10,320 ->
9,968 of 25,710 (12,060 name-present before + 3,682 body
+ 9,968 residual).  New modules (semantic names, each
<= 2000 lines, 5,648 lines total):

- codex_structured_session_live_image_surface
  (temporary_structured_request.rs 9: isolation config,
  profile/read-only verdicts, bounded collect, interrupt/
  unsubscribe; session_logs/files.rs 9: segment naming,
  retention cleanup, feedback budget; exec_cell/
  live_output.rs 9: 50+50 head/tail bounds, line head/tail
  omission render; transcript_image.rs 9: fit geometry,
  Sixel pixel/band budgets, pad_to_cells).
- codex_migration_workspace_worktree_surface
  (external_agent_config_migration/flow.rs 9: detection
  outcomes, started/finished lines, handoff;
  workspace_command.rs 8: argv command, gh requirements
  gate, command/exec plan; worktree_startup.rs 8: trust
  checks both spellings, recovery message;
  app/managed_worktree_creation.rs 7: background-terminal
  blockers, start/finish guard order, retained error).
- codex_palette_agent_status_remote_overview_surface
  (analytics/activity_chart/palette.rs 8: blend alphas,
  glyph policy; app/agent_status_feed.rs 8: bounded
  previews, activity summaries; status/remote_connection
  .rs 7: address/version, notice key identity parts;
  app/agents_overview_details.rs 7: 512-char previews,
  reasoning tracking, request previews).
- codex_dots_images_account_links_sending_surface
  (app/dots/images.rs 8: 64-preview cache, upload
  progress; account.rs 7: close/revoke/restart/recheck/
  forget; links.rs 7: automation/link refresh policy;
  sending.rs 7: retry reconcile/restore, confirm,
  ordered send decisions).
- codex_pets_platform_paste_tab_strip_surface
  (app/pets.rs 8: render-error taxonomy, selection
  lifecycle; app/platform_actions.rs 8: sandbox host/
  setup guards and wording, side-return shortcut;
  app/right_click_paste.rs 8: environment status reasons,
  target/guard/invalidate/finish; sidebar_tab_strip.rs 8:
  strip_targets geometry, paint control/toggle).
- codex_async_questions_layout_selection_turn_end_surface
  (async_questions/mod.rs 8: draft answers, save-visible
  choice, Other placeholder; request_user_input/layout.rs
  8: spacer/layout arithmetic; selection_row_layout.rs 8:
  narrow description policy, full-line build;
  turn_end_questions.rs 8: container name/markers,
  indent checks, body validation).
- codex_hook_keymap_model_status_surface
  (chatwidget/hook_lifecycle.rs 8: cell lifecycle, timer
  scheduling; keymap_picker.rs 8: picker open/return,
  apply-update invariant; model_command.rs 8: effort/
  tier resolution, Persistent toggle; status_state.rs 8:
  guardian entries, status state, retry header).
- codex_worktree_picker_config_bindings_cli_surface
  (chatwidget/worktree_picker.rs 8: checkout/managed
  pickers, actions, updated-ago; config_panel/input.rs 8:
  setting index, handoff observation; keymap/bindings.rs
  8: contexts, overlap rules, full action inventory,
  configured/runtime binding lookup; cli.rs 8: shared
  options delegation, mark_tui_args conflicts/help).
- codex_gateway_welcome_resume_tier_surface
  (onboarding/gateway.rs 8: step machine, key handling;
  onboarding/welcome.rs 8: fixed animation stage, step
  state; resume_permissions.rs 8: direct-choice tracking,
  fork guards, initial resume update;
  service_tier_resolution.rs 8: server constraints,
  configured/launch/effective tier resolution).
- codex_startup_replay_document_history_surface
  (terminal_probe/startup_replay.rs 8: pending color
  replies, frame end, startup input filtering;
  transcript_view/document.rs 8: position/target,
  gutter/highlight/scroll indicators;
  app/history_page_view.rs 7: page target, hidden-prompt
  removal, prepend/backtrack indices; app/native_history
  .rs 7: pending cells, printed sources, replay/flush).
- codex_exit_attachment_rename_tips_chooser_surface
  (app/exit_summary.rs 7: resume candidate, disconnect
  info, exit message formatting; app/thread_attachment
  .rs 7: selection/close states, prepare/install;
  app/thread_rename.rs 7: shared queue observe/restore/
  settle; app/turn_tips.rs 7: final-answer, completion
  frequency, template choice; app/sidebar_input_chooser
  .rs 7: chooser context/input/target, decode/execute/
  guard).

Host effects are explicit state records, hooks and
ordered effect lists; guard order, wording, constants
and state transitions follow upstream.  selftest +11
body checks, 347 checks ok.  Remaining residual by kind:
fn 9,184, const 306, struct 273, enum 97, mod 52,
type 24, static 29, trait 3.  ococ overlap registered
only (tui_input/tui_dialog/tui_message/mini shapes named
in module headers); no replacement.  Only occx/lib/tui/
files changed; not committed, not pushed.

### Body-implementation round twelve (tui line, 2026-12-24)

Completeness deepening round eleven: 357 more registered
declarations moved to semantic 1:1 bodies -- whole
non-test bodies of the largest remaining main-path
clusters (chat_composer/resume_picker/textarea residual
is inline tests only, so the next 7/6-declaration files;
the read_only cfg(test) helper stays registered);
registry entries removed, residual 9,968 -> 9,611 of
25,710 (12,060 name-present before + 4,039 body + 9,611
residual).  New modules (semantic names, each <= 2000
lines, 5,843 lines total):

- codex_terminal_input_launch_directive_prompt_surface
  (app/terminal_input.rs 7: dispatch precedence, vim
  escape recovery, passive focus; launch_overrides.rs 7:
  launch sources, capture/disable-goals/into-request,
  for_launch/for_session, tier; assistant_directives.rs
  7: budgeted directive parser with labels and quote
  escaping; custom_prompt_view.rs 7 + picker.rs 6:
  child flow, suggestion correlation, picker geometry).
- codex_cloud_ide_permissions_plan_readonly_surface
  (cloud_plugins.rs 7: loading/list/detail params,
  sign-in change; ide_context.rs 7: toggle/args, fetch
  warning once; permissions_menu.rs 7: preset copy,
  reviewer resolution, profile selection gates, popup
  order; plan_implementation.rs 7 constants + prompt;
  read_only.rs 6: blocked view, reserved keys, freeze
  plan).
- codex_safety_status_export_usage_compaction_surface
  (safety_recourse.rs 7: metadata gates, defer/render
  failure; status_view.rs 7: heading/gaps, tab width,
  copy-all key, header; transcript_export.rs 7: live
  snapshot fragment replacement, popups, checkpoint
  naming; usage_notice.rs 7: 70/85 thresholds, identity,
  stale reads; compaction.rs 6: duplicate-id gate,
  duration only on live completion).
- codex_empty_migration_keyhint_motion_collaboration_surface
  (empty_state_animation.rs 7: settled blossom, stage
  geometry 21/14, 4096 color cache; migration/model.rs
  7: groups, labels, counts, counted details;
  key_hint.rs 7: physical key, non-ASCII fold, C0 map,
  hint style, AltGr; motion.rs 7: 100ms frames, shimmer,
  blink; collaboration_modes.rs 6: visible presets,
  default/next masks).
- codex_queue_statusline_commit_contrast_timer_surface
  (session_queue_commands.rs 7: daemon gates, queue
  action, resume-if-unloaded, unsupported detection;
  statusline_provider.rs 7: 5s lookup, project-field
  recursion; commit_tick.rs 7: scopes, snapshot, drain
  plans; contrast.rs 7: 4.5 target, 512 cache, selection
  fill, code ranges; timer.rs 6: pause-aware elapsed,
  tick delay).
- codex_thread_copy_tabs_palette_selection_surface
  (thread_transcript.rs 7: grouping over reasoning,
  item projection; copy_mode.rs 7: key routing, target
  movement, matching code, literal ranges; text_tabs.rs
  7: eight-column stops, link projection, run/tab
  append; palette_source.rs 7: OSC 2031 phases, handoff;
  selection_clipboard.rs 7: destinations and owner).
- codex_decode_updates_chrome_center_backend_surface
  (ui_tree/decode.rs 7: 64KiB/depth-16/256-node/16KiB
  limits, token/gap validation; updates.rs 7: 20h cache,
  brew/npm/GitHub sources, dismissal; analytics/chrome.rs
  6: scroll ownership, help lines; agent_center/render.rs
  6: visible suffix, center layout, header ladder;
  backend_registry.rs 6: cloud skills revalidate/
  discard/bind/invalidate/publish).
- codex_welcome_provider_recap_resume_backtrack_surface
  (model_welcome/target.rs 6: Astra superseded/smaller/
  announced/trial effort; provider/rpc.rs 6: unconfirmed
  writes, override reason, unsupported method;
  recap_history.rs 6: 8 turns, completed history,
  exchanges, excerpt; resume_config.rs 6: cwd context,
  config stages, trust consent; legacy_input.rs 6:
  owned/legacy routing, history requests, preview keys).
- codex_startup_reply_reasoning_model_usage_surface
  (startup_launch.rs 6: from_launch, model/tier defaults,
  permission selection, provider fallback;
  async_question_reply.rs 6: 512-byte fields, model-field
  escaping, editable/display text; reasoning_shortcuts.rs
  6: direction, bound messages, choices, stepping;
  session_model_selection.rs 6: picker scope, Astra
  events, session shortcut; usage_history.rs 6:
  insertion barriers and requests).
- codex_ide_insert_onboarding_pets_surface
  (ide_context/prompt.rs 6: 40k selection, 100 tabs/20k
  chars, section rendering; insert_history.rs 6: modes,
  wrap paths, scroll regions; onboarding/gcp.rs 6: view
  state machine and key handling; trust_directory.rs 6:
  disclosure, options, step state, trust/quit;
  pets/picker.rs 6: merged entries, preselection,
  custom pet scan).
- codex_session_resume_start_footer_scroll_surface
  (session_resume.rs 6: cwd context/prompt, Guardian
  gate, resolution outcomes; session_start.rs 6: action/
  config, archived recovery, guidance; transcript_view/
  footer.rs 6: mark hint, footer precedence, status
  line, navigation styling; history_scroll.rs 6: 240ms
  reveal, waiting/pending; mutations.rs 6: live revision
  rebind, tail sync, regroup retention, hide prompts,
  snapshot extension).

Host effects are explicit state records, hooks and
ordered effect lists; guard order, wording, constants
and state transitions follow upstream.  selftest +11
body checks.  Remaining residual by kind: fn 8,931,
const 260, struct 239, enum 78, mod 52, type 22,
static 27, trait 2.  ococ overlap registered only
(tui_input/tui_dialog/tui_message/mini shapes named in
module headers); no replacement.  Only occx/lib/tui/
files changed; not committed, not pushed.

### Body-implementation round thirteen (tui line, 2026-12-24)

Completeness deepening round twelve: 351 more registered
declarations moved to semantic 1:1 bodies -- whole
non-test bodies of the largest remaining main-path
clusters (the 6/5/4-declaration files; chat_composer /
resume_picker / textarea residual is inline tests only,
and the frame_requester cfg(test) test_dummy stays
registered); registry entries removed, residual
9,611 -> 9,260 of 25,710 (12,060 name-present before +
4,390 body + 9,260 residual).  New modules (semantic
names, each <= 2000 lines, 4,272 lines total):

- codex_gitdiff_npm_renderable_screenreader_inventory_sleep_surface
  (get_git_diff.rs 6: 30s timeout, hooks/probe/untracked
  argv, filter pattern, DiffCommands env/root splice;
  npm_registry.rs 6: package URL, dist-tag/root-dist
  readiness; render/renderable.rs 6: render_scrolled
  default/forward/inset, RenderableItem, FlexChild,
  RenderableExt; screen_reader.rs 6: 450ms detection,
  animation default, probe plan, read_config, windows
  module; statusline inventory 6: try_from tools errors,
  page/global cursor guard, local_server stdio gate;
  system_sleep/linux.rs 6: cleanup/retry bounds,
  start_voice, suspend/resume, 3s bus_call, monitor).
- codex_resize_history_preview_tile_job_analytics_surface
  (resize_reflow_cap.rs 6: 1000/9001/3500/10000 caps,
  auto/disabled/limit; thread_transcript/tools.rs 6:
  historical fallback labels, shlex replay gate,
  Command/McpHistory into_cell; tool_output.rs 6: 16KiB
  preview bound, 3-line preview, omitted summary;
  transcript_image/composer.rs 6: 6x3 tile, style/size/
  make_tile; tui/job_control.rs 6: cursor/resume
  pending, Resume/Prepared actions, JOB_RESUMED;
  analytics/data.rs 5: groupings/labels, timeout
  wording, compact/credit amounts).
- codex_center_pins_usage_plugins_provider_ratelimit_surface
  (agent_center/input.rs 5: rename accept/cancel/editor
  ownership, hint policy, Shift-Tab sort cycle;
  agents_overview_pins.rs 5: SharedPins, device file/
  read, 60s recheck/10s retry; agents_overview_usage.rs
  5: 60s refresh guards, backend-switch reset, finish
  matching; plugin_mentions.rs 5: fetch plan,
  eligibility, cloud/local mention summary, display
  name; provider/editor.rs 5: form/layout, active
  input, visible scroll; rate_limit_refresh.rs 5:
  state/recovery/status, poll deadline, invalidate).
- codex_picker_sidebar_buffer_threadopen_appinfo_account_surface
  (session_picker.rs 5: reconcile, ready gate, backend
  open, archive-parked resume, picker error;
  sidebar_loading.rs 5: Flight/Openings, cycle gate/
  footer, saved release; thread_event_buffer.rs 5:
  4KiB coalesce/256KiB buffer caps, push/evict;
  thread_open.rs 5: history error, restriction,
  from_error/read/prepare; app_info.rs 5: orphan-rule
  conversions; account.rs 5: SessionAccount, thread
  account, local identity, auth/rate-limit reads).
- codex_approval_options_mentions_picker_links_title_surface
  (approval_events.rs 5: exec/patch events, effective
  id/decisions incl. network/additional branches;
  async_questions/options.rs 5: viewport paging, page
  content, fully-seen, render plan; mentions candidate
  5: tag width/type/filesystem, search result;
  picker_option.rs 5: numbered row/list; selection row
  links 5: hyperlink span, column/two-column/standard
  wrap; title_setup.rs 5: preview item/separator/line,
  all-or-nothing parse, picker setup).
- codex_empty_goal_realtime_recourse_status_cd_surface
  (empty_state_policy.rs 5: welcome models, dismiss
  paths; goal_menu.rs 5: summary/edit/resume prompts,
  cleared, edited status; realtime_settings.rs 5: back
  item, audio settings, settings/voices/device picker;
  safety_recourse/metadata.rs 5: wire structs, valid
  text, lead/concern tables, suggestion gates;
  status_surface_commands.rs 5: command struct, title/
  status handlers, restore overrides, parse_item
  ambiguity; working_directory.rs 5: idle message,
  background terminal, blocker, change request).
- codex_clipboard_dot_catalog_jpeg_copy_math_surface
  (clipboard_paste.rs 5: 1GiB cap, register, format
  labels, WSL script/path; dot/live.rs 5: topic,
  activity from thread, AddedMessage payload, listen
  commands; dot catalog 5: automation gate, personal
  room, primary/page cursor, latest message; jpeg.rs 5:
  scaled decode plan, Decoder/Plane, scan skip, pixel
  YCbCr; markdown_copy.rs 5: SourceBlock, push_prose,
  MarkdownImage, block/literal selection; math
  structured.rs 5: annotation position/layout, compact
  argument, display operator limits, structured
  commands).
- codex_stream_devicecode_lock_portal_header_shimmer_surface
  (markdown_stream.rs 5: collector commit/committed/
  pending/finalize; headless_chatgpt_login.rs 5: start,
  banners/prompt, active-attempt state/error;
  session_lock/linux.rs 5: login1 service/session,
  unique graphical session, proxy, local X display;
  sidebar_file/linux.rs 5: 120s chooser, monitoring/
  portal/object/OpenURI constants; header.rs 5: status
  header/reasoning line, from_summary, is_reasoning,
  heading_text; summary_shimmer.rs 5: 600ms start,
  sweep/interval/reveal/soft-edge constants).
- codex_macos_replay_tmux_gap_frame_painting_surface
  (system_sleep/macos.rs 5: SCDynamicStore FFI, Timebase,
  notify_cancel/mach_timebase_info, monitor;
  windows_replay.rs 5: 1024-byte OSC cap, paste markers,
  response ranges, default colors; tmux.rs 5: 1s probe,
  in-flight flag, sample_mouse preservation, options
  format/read; composer_gap.rs 5: rendered hint, gap
  content/fitting hint, copy feedback, render plan;
  frame_requester.rs 4: frame_now, schedule_frame_in,
  FrameScheduler, one-year deadline; plot/painting.rs
  4: row_y, partial glyph, bar geometry, axis).
- codex_summary_task_hints_preload_archived_cloudswitch_surface
  (analytics/summary.rs 4: views, select/load/action;
  task_panel.rs 4: metrics, task metric/rows/lines;
  agent_center/hints.rs 4: list/filter/help/footer
  hints; agents_overview_preload.rs 4: PreviewKey,
  preload/bind/open preview; archived_thread.rs 4:
  show/update/resume/cached read-only; cloud_switch_
  wait.rs 4: clipboard handoff, progress, hint show/
  clear).
- codex_reactions_loaded_realtime_reconnect_safety_path_surface
  (dots/reactions.rs 4: latest target, key handling,
  start/finish; loaded_threads.rs 4: LoadedSubagent
  Thread, spawn-tree walk, agent path/parent;
  realtime_settings.rs 4: 15s voice timeout, request,
  audio/voice persist; reconnect/replacement.rs 4:
  clear overview, recover fork, install/register;
  safety_buffering.rs 4: retry record/turn, branch
  failure, fork point; path_actions.rs 4: file action,
  desktop actions/key, scroll path).
- codex_sidebar_verify_import_preview_provider_readstate_surface
  (sidebar_input.rs 4: SidebarPress, PointerResult,
  SidebarAction, handle input; user_verification_
  requests.rs 4: pending/attempt, note/cancel;
  external_agent_config.rs 4: detect/import/in-progress/
  consume completion; windows_preview.rs 4: PreviewError
  wording, WindowsPreview, can_start, read_pinned;
  provider_selection.rs 4: explicit/client-override/
  explicit-model/history provider; read_state.rs 4:
  remember/freeze/viewed/acknowledge).

Host effects are explicit state records, hooks and
ordered effect lists; guard order, wording, constants
and state transitions follow upstream.  selftest +12
body checks.  Remaining residual by kind: fn 8,700,
const 211, struct 188, enum 64, mod 51, type 21,
static 24, trait 1.  ococ overlap registered only
(tui_input/tui_dialog/tui_message/mini shapes named in
module headers); no replacement.  Only occx/lib/tui/
files changed; not committed, not pushed.

### Body-implementation round fourteen (tui line, 2026-12-24)

Completeness deepening round thirteen: 332 more registered
declarations moved to semantic 1:1 bodies -- whole
non-test bodies of the remaining 4-declaration files and
the main-path 3-declaration files (recap/analytics/
empty-state decorative clusters deferred; the
terminal_stderr residual is cfg(test)-only and stays
registered, as do inline-test declarations); registry
entries removed, residual 9,260 -> 8,928 of 25,710
(12,060 name-present before + 4,722 body + 8,928
residual).  New modules (semantic names, each <= 2000
lines, 2,875 lines total):

- codex_agent_center_overview_ownership_connector_surface
  (agent_center dot_rows/mod, agents_overview actions/
  errors/loading, thread ownership, connector mentions,
  file-change approvals; 3 each).
- codex_legacy_key_provider_replay_reconnect_surface
  (input/legacy, provider/write, reasoning_replay,
  reconnect/background, replay_filter, safety_recourse,
  server_version_notice, sidebar image_actions; 3 each).
- codex_worktree_cloudpreview_realtime_attachment_surface
  (app_event 3, cloud_preview 3, realtime 4, statusline
  policy 4, attachment_files 4, backend banner actions 3,
  config_panel 4, file_search_popup 4).
- codex_hooks_mentions_picker_tabs_statusline_surface
  (hooks_browser_render 3, mentions filter 4, picker
  rows/style 3+3, selection_tabs 4, status_line 3,
  status_line_setup 4, view_stack 4).
- codex_warnings_hooks_queue_provider_review_surface
  (warnings 3, hooks 3, input_queue 4, provider_error 3,
  review_popups 4, security_setup 4, side 4,
  slash_command_args 4).
- codex_title_statusline_clipboard_dot_daemon_surface
  (status_surfaces 4, statusline resource 3,
  clipboard_copy 3, clipboard_paste/windows 3,
  command_output 4, daemon_startup 3, dot replies/
  transport 4+4).
- codex_migration_footer_hook_ide_jpeg_viewer_surface
  (migration source 3, footer_hint 4, hook_cell 4,
  ide_context 3, jpeg entropy 3, inline viewer 4,
  markdown streaming 4, multi_agents_history 4).
- codex_named_session_osc_gateway_oss_projectless_surface
  (named_session_lookup 3, osc 3, gateway_login 3,
  provider_setup 3, open_in_codex 3, oss_selection 3,
  projectless 3, realtime_call 3).
- codex_selection_lock_shimmer_skills_streaming_surface
  (rendered_selection 4, session_lock/macos 3, shimmer 3,
  skills_helpers 3, statusline discovery 3, streaming
  mod/prose_preview/render 4+4+4).
- codex_tableholdback_sleep_keyboard_groups_tooltip_surface
  (table_holdback 3, system_sleep 3, keyboard_modes 3,
  terminal_identity 3, computer_groups 4,
  exploration_groups 3, tooltips 4, image background 3).
- codex_transcript_search_yank_blocks_images_input_surface
  (search_presentation 3, yank 3, text_blocks 4,
  text_images 4, frame_rate_limiter 3, image_cells 3,
  input_boundary 4, link_pointer 4).
- codex_screen_size_monitor_windowskey_uitree_surface
  (screen_size 3, size_monitor 3, windows_key_sequence 3,
  ui_tree constraints 4/flex 4/output 3, unarchive 4).
- codex_update_action_prompt_windows_sandbox_surface
  (update_action 3, update_prompt 4, windows_sandbox 4).

Host effects are explicit state records, hooks and
ordered effect lists; guard order, wording, constants
and state transitions follow upstream.  selftest +13
body checks.  Remaining residual by kind: fn 8,497,
const 169, struct 126, enum 42, mod 51, type 20,
static 22, trait 1.  ococ overlap registered only
(tui_input/tui_dialog/tui_message/mini shapes named in
module headers); no replacement.  Only occx/lib/tui/
files changed.

### Body-implementation round fifteen (tui line, 2026-12-24)

Completeness deepening round fourteen: 307 more registered
declarations moved to semantic 1:1 bodies -- every remaining
main-path true non-test declaration (the 1- and
2-declaration files across app/bottom_pane/chatwidget/root/
app_server_session/dot/markdown_render/streaming/render/
terminal_capabilities/history_cell/transcript_view, plus
terminal_probe.rs 7, custom_terminal.rs 6,
markdown_render/preferences.rs 6 and backend_banners.rs 4;
the decorative analytics/recap/empty-state clusters and
inline-test declarations stay registered); registry entries
removed, residual 8,928 -> 8,621 of 25,710 (12,060
name-present before + 5,029 body + 8,621 residual).  New
modules (semantic names, each <= 2000 lines, 3,313 lines
total):

- codex_pets_status_agents_dots_surface (pets frames,
  status helpers, statusline provider descriptor, account
  status, agent consolidation, agents overview
  archive/grouping/selection, backend banner fallback,
  clipboard, cloud open/rows, dots directory/panel/reply
  history; 32).
- codex_app_submission_sidebar_startup_surface (empty-state
  policy, experimental features, feedback upload, footer
  selection, select mode, misalignment review, provider
  fields, user-turn submission, verification errors,
  reconnect, remote control, sidebar close/documents/
  visibility, startup bootstrap, status-line settings,
  task agents; 37).
- codex_bottom_chatwidget_goal_permission_surface
  (action-required title, apply-patch header, async-question
  tip, pending approvals/input, popup hints, request-user-
  input paging, picker layout, unified-exec footer,
  warnings view, completion cell, connector mentions, copy
  picker, gateway notice, goal status, Luna reserve popup,
  permission shortcuts, remote marketplace sections; 31).
- codex_chatwidget_statusline_keymap_trust_surface (quick
  dials, rate-limit thresholds, recap loading, reset
  credits, review/session header, settings popups,
  statusline account/usage, thread-usage delays, TUI mode
  picker, prompt navigation, clipboard paste, config panel,
  vim navigation/search keymaps, keymap capture, directory
  trust; 34).
- codex_root_approval_terminal_tools_surface (approval
  conversions, auto-review denials, backend banners/id,
  clock format, custom terminal accessors, delegation
  tools, dynamic-tools truncation, exec command quoting,
  experimental fetch, gateway notice, hooks RPC, image
  decode, live call, local ChatGPT auth, TopCli; 35).
- codex_root_startup_thread_usage_surface (managed
  defaults, permission discovery error, reactive bounds,
  Narrator/session, security setup, session logs, sidebar
  file/image, slash settings, startup draft
  handoff/input/layout/preflight/presentation, statusline
  metrics, terminal title/visualization instructions; 33).
- codex_root_selection_session_server_surface (text
  selection, thread color FNV-1a, token usage, transcript
  mode, daemon update args, version cache, user prompt,
  vim search ranges, cloud fork, Daybreak compat, network
  policy, thread discovery, web-search override, migration
  render, IDE stream, pager scrolling, Windows session
  lock/sleep; 33).
- codex_dot_markdown_streaming_notify_surface (dot typing/
  automation labels, markdown copy blocks, inline
  directives, math/mermaid, rendering/document-links
  preferences, bare-link styling, streaming fence/queue,
  ui-tree cache/trace, notifications, reactive task,
  streaming highlighter; 32).
- codex_render_terminal_history_transcript_surface (line
  utils, insets, model themes, chooser/file windows,
  ambiguous-width cursor probe, terminal probe OSC parsing,
  tmux clipboard target, event source, notification
  preview, SGR style prefixes, history approval/message/
  patch/session cells, activity folding, transcript
  follow control/image cache/prompt header/logical lines/
  turn tip; 40).

Host effects are explicit state records, hooks and ordered
effect lists; guard order, wording, constants and state
transitions follow upstream.  selftest +9 body checks, 392
checks ok.  Remaining residual by kind: fn 8,326, const
128, struct 66, enum 27, mod 49, type 8, static 17, trait
0 -- of which the true non-test remainder is the decorative
analytics/recap/empty-state clusters; the rest is inline
tests.  ococ overlap registered only (mini/tui_input/
tui_dialog/tui_message/tui_notty/permission shapes named in
module headers); no replacement.  Only occx/lib/tui/ files
changed; not committed, not pushed.

### Body-implementation round sixteen (tui line, 2026-12-25)

Completeness deepening round fifteen: 57 more registered
declarations moved to semantic 1:1 bodies -- every remaining
true non-test declaration, the decorative analytics/recap/
empty-state clusters; registry entries removed, residual
8,621 -> 8,564 of 25,710 (12,060 name-present before +
5,086 body + 8,564 residual), now entirely inline-test
declarations.  New modules (semantic names, each <= 2000
lines, 2,618 lines total):

- codex_analytics_dashboard_plot_surface (chart day/history
  lines, chat panel lines/window, thread list params,
  controls available/activate/render, mouse invalidation,
  attribution completeness, plan Period/action, plot
  axis_max/Chart and missing/selection/calendar annotations,
  join_columns, series/secondary styles, select_row; 21).
- codex_analytics_dashboard_summary_surface (dashboard card
  grid, summary panel, count_value, task descendants
  discovery/validation, token filtered_history; 5).
- codex_recap_empty_state_animation_surface (audio
  SAMPLE_RATE/build_output/mixer, Film/quantity/goal_time,
  Stats/should_invite/visit_rollouts, compact Call, ocean
  WIDTH/HEIGHT/Canvas/bezier, colony Picture/STROKES/PAIRS,
  jelly SILK/PEARL/TUCK_PEAK_SECONDS, score NOTES/ARC/
  compose synthesis, image_succeeded, empty-state
  HALF_DEPTH/WOBBLE/GRAIN_PHASE/STATIC_FADE/STATIC_OPACITY/
  LOOP_SECONDS/SPIN_DURATION; 31).

Host effects are explicit state records, hooks and ordered
effect lists; guard order, wording, constants and state
transitions follow upstream.  selftest +3 body checks, 395
checks ok.  Remaining residual by kind: fn 8,293, const
111, struct 59, enum 27, mod 49, type 8, static 17, trait
0 -- all inline-test declarations; no true non-test
declaration remains registered.  ococ overlap registered
only (mini/tui_input/tui_dialog/tui_message/tui_notty/
permission shapes named in module headers); no replacement.
Only occx/lib/tui/ files changed.

### Body-implementation round seventeen (tui line, 2026-12-25)

Completeness deepening round sixteen: 371 more registered
declarations moved to semantic 1:1 bodies -- whole
inline-test files, transcribed as ordered step scenarios /
input-size-expected cases over the already-transcribed
bodies (inputs, key/byte sequences, widths, offsets,
snapshot names and asserted text/styles follow upstream);
registry entries removed, residual 8,564 -> 8,193 of
25,710 (12,060 name-present before + 5,457 body + 8,193
residual), still entirely inline-test declarations.  New
modules (semantic names, each <= 2000 lines, 3,416 lines
total):

- codex_ui_tree_render_checks (ui_tree_tests.rs 120:
  parse/tree/text_item/painted_rows/linked_columns/
  paint_semantic_samples helpers, element/code/preserved/
  clamp/box limits, colors, chords of layout: row/col/
  between/center/end, spacer, badge, list, icon and
  positional-array rejection, bounded-work depths).
- codex_markdown_render_checks (markdown_render_tests.rs
  118: helpers, reply_colors submodule, links/file-links,
  blockquote/list/heading/code/table rendering and
  fallbacks, narrow-table link columns).
- codex_keymap_chords_checks (keymap/chords_tests.rs 32:
  binding/bindings/key_event, reserved/duplicate/alias
  rejection, vim gg, matcher cancel/timeout, activity/
  warning/cloud contexts; cfg unix/windows included).
- codex_status_surface_preview_checks
  (status_surface_previews.rs 29: preview helpers, live/
  hardcoded/mixed/rate-limit/thread-usage snapshots,
  hostname, truncation).
- codex_live_palette_checks (live_palette_tests.rs 26:
  9 byte consts, idle_escape submodule, PTY harness
  helpers, Orca/refocus/editor-handoff/timeout scenarios).
- codex_vim_register_checks (vim_register_tests.rs 23:
  rich_composer plus yank/paste/delete/count/dot/undo
  rich-payload scenarios).
- codex_transcript_text_checks (transcript_view/
  text_tests.rs 23: copy/selection/hit-testing, hyperlink
  and RTL reflow, markdown/exec copy).

Host effects are explicit ordered steps; guard order,
wording, constants and asserted outcomes follow upstream.
selftest +7 body checks.  Remaining residual by kind:
fn 7,933, const 101, struct 59, enum 27, mod 48, type 8,
static 17, trait 0 -- all inline-test declarations.
ococ overlap registered only (mini/tui_input/tui_dialog/
tui_message/tui_notty/permission shapes named in module
headers); no replacement.  Only occx/lib/tui/ files
changed; not committed, not pushed.

### Body-implementation round eighteen (tui line, 2026-12-25)

Completeness deepening round seventeen: 362 more registered
declarations moved to semantic 1:1 bodies -- whole
inline-test files, transcribed as ordered setup/act/check/
snapshot step scenarios over the already-transcribed
history-cell/transcript bodies (inputs, widths, keys,
snapshot names and asserted text/styles follow upstream);
registry entries removed, residual 8,193 -> 7,831 of
25,710 (12,060 name-present before + 5,819 body + 7,831
residual), still entirely inline-test declarations.  New
modules (semantic names, each <= 2000 lines, 5,789 lines
total):

- codex_history_cell_checks (history_cell/tests.rs 132:
  SMALL_PNG_BASE64/WIDTH consts, server-version notices,
  streaming tail, session header, exec/patch/message
  cells, wrapping and snapshot rendering).
- codex_transcript_view_select_checks
  (transcript_view_tests.rs 54 incl. TestCell/
  MutableHistoryCell structs, transcript_view/
  select_mode_tests.rs 50: scroll indicators, layout,
  selection, copy and mouse/key routing).
- codex_transcript_search_copy_checks
  (transcript_view/search_tests.rs 49 incl. TestCell,
  transcript_view/markdown_copy_tests.rs 31: literal
  search anchors/scanning, dot-message find, markdown
  copy ranges).
- codex_transcript_input_copy_mode_checks
  (transcript_view/input_tests.rs 25,
  transcript_view/copy_mode_tests.rs 21: mouse scroll
  scaling, key input, copy-mode selection/yank).

Host effects are explicit ordered steps; guard order,
wording, constants and asserted outcomes follow upstream.
selftest +4 body checks, 406 checks ok.  Remaining residual
by kind: fn 7,576, const 99, struct 56, enum 27, mod 48,
type 8, static 17, trait 0 -- all inline-test declarations.
ococ overlap registered only (mini/tui_input/tui_dialog/
tui_message/tui_notty/permission shapes named in module
headers); no replacement.  Only occx/lib/tui/ files
changed; not committed, not pushed.

### Body-implementation round nineteen (tui line, 2026-12-25)

Completeness deepening round eighteen: 379 more registered
declarations moved to semantic 1:1 bodies -- whole
inline-test files, transcribed as ordered setup/act/check/
snapshot step scenarios over the already-transcribed
chatwidget/status/slash bodies (inputs, keys, widths,
snapshot names and asserted text/styles follow upstream);
registry entries removed, residual 7,831 -> 7,452 of
25,710 (12,060 name-present before + 6,198 body + 7,452
residual), still entirely inline-test declarations.  New
modules (semantic names, each <= 2000 lines, 6,610 lines
total):

- codex_chatwidget_status_indicator_checks
  (chatwidget/tests/status_and_layout.rs declarations
  1-102: voice/status-line/pet/rate-limit/program-status
  scenarios, WidthCell struct).
- codex_chatwidget_footer_layout_checks
  (status_and_layout.rs declarations 103-203: pet-width/
  status-cost/hook/footer/metrics/layout scenarios,
  FooterCommandRunner struct).
- codex_chatwidget_slash_queue_goal_checks
  (chatwidget/tests/slash_commands.rs declarations 1-88:
  slash helpers, queueing, goal, usage and logout).
- codex_chatwidget_slash_picker_session_checks
  (slash_commands.rs declarations 89-176: copy, keymap,
  resume/pets pickers, cd and service-tier commands).

Host effects are explicit ordered steps; guard order,
wording, constants and asserted outcomes follow upstream.
selftest +4 body checks, 410 checks ok.  Remaining residual by kind:
fn 7,199, const 99, struct 54, enum 27, mod 48, type 8,
static 17, trait 0 -- all inline-test declarations.
ococ overlap registered only (mini/tui_input/tui_dialog
shapes named in module headers); no replacement.  Only
occx/lib/tui/ files changed.

### Body-implementation round twenty (tui line, 2026-12-25)

Completeness deepening round nineteen: 351 more registered
declarations moved to semantic 1:1 bodies -- whole
inline-test files, transcribed as ordered setup/act/check/
snapshot step scenarios over the already-transcribed
chatwidget/composer/permission bodies (inputs, keys, widths,
snapshot names and asserted text/styles follow upstream);
registry entries removed, residual 7,452 -> 7,101 of
25,710 (12,060 name-present before + 6,549 body + 7,101
residual), still entirely inline-test declarations.  New
modules (semantic names, each <= 2000 lines, 6,868 lines
total):

- codex_chatwidget_test_helpers_checks
  (chatwidget/tests/helpers.rs 102: fn 101 scenarios --
  test config/project paths, chatwidget constructors,
  event/history draining, snapshot normalization and
  assertion helpers -- plus static COMPLETION_FOOTER
  pattern).
- codex_chatwidget_popups_model_checks
  (chatwidget/tests/popups_and_settings.rs declarations
  1-51: model/reasoning/service-tier popups).
- codex_chatwidget_settings_panel_checks
  (popups_and_settings.rs declarations 52-102:
  settings/keymap/config panels).
- codex_chatwidget_composer_submission_checks
  (chatwidget/tests/composer_submission.rs 91: submit/
  queue/steer, paste and mention payloads, history recall).
- codex_chatwidget_permissions_checks
  (chatwidget/tests/permissions.rs 56: approval/permissions
  popups, sandbox/network policy, guardian review).

Host effects are explicit ordered steps; guard order,
wording, constants and asserted outcomes follow upstream.
selftest +5 body checks, 415 checks ok.  Remaining
residual by kind: fn 6,849, const 99, struct 54, enum 27, mod 48, type 8,
static 16, trait 0 -- all inline-test declarations.
ococ overlap registered only (mini/tui_input/tui_dialog
shapes named in module headers); no replacement.  Only
occx/lib/tui/ files changed.

### Body-implementation round twenty-one (tui line, 2026-12-25)

Completeness deepening round twenty: 377 more registered
declarations moved to semantic 1:1 bodies -- whole
inline-test files, transcribed as ordered setup/act/check/
snapshot step scenarios over the already-transcribed
chatwidget/composer/status bodies (inputs, keys, widths,
snapshot names and asserted text/styles follow upstream);
registry entries removed, residual 7,101 -> 6,724 of
25,710 (12,060 name-present before + 6,926 body + 6,724
residual), still entirely inline-test declarations.  New
modules (semantic names, each <= 2000 lines, 7,322 lines
total):

- codex_chatwidget_startup_status_checks
  (chatwidget/tests/sparkle_submission_tests.rs 1,
  startup_submission_tests.rs 13, status_command_tests.rs
  20, status_surface_command_tests.rs 5,
  statusline_state_tests.rs 3).
- codex_chatwidget_activity_terminal_checks
  (subagent_activity_tests.rs 9: fn 5, const
  PREFIX/SUFFIX/ACTIVITY, enum FinalizedEvent;
  terminal_program_status.rs 2, terminal_title.rs 7,
  tool_activity_tests.rs 10, worktree_picker_tests.rs 5).
- codex_chatwidget_usage_checks (usage.rs 46: fn 45,
  const TEST_OVERLAY_VIEW_ID; usage_notice_tests.rs 13).
- codex_chatwidget_thread_usage_checks
  (thread_usage_tests.rs 23, transcript.rs 1,
  turn_lifecycle.rs 2).
- codex_chatwidget_plan_mode_checks
  (chatwidget/tests/plan_mode.rs 70).
- codex_chatwidget_exec_flow_checks
  (chatwidget/tests/exec_flow.rs 54).
- codex_chatwidget_questions_checks
  (chatwidget/tests/questions_tests.rs 48).
- codex_chatwidget_review_mode_checks
  (chatwidget/tests/review_mode.rs 45: fn 44, const
  TINY_PNG_BYTES).

The sparkle..worktree_picker residual registry module is
emptied (0 entries).  Host effects are explicit ordered
steps; guard order, wording, constants and asserted
outcomes follow upstream.  selftest +8 body checks, 423
checks ok.  Remaining residual by kind: fn 6,478, const
94, struct 54, enum 26, mod 48, type 8, static 16, trait
0 -- all inline-test declarations.  ococ overlap
registered only (mini/tui_input/tui_dialog shapes named in
module headers); no replacement.  Only occx/lib/tui/
files changed.

### Body-implementation round twenty-two (tui line, 2026-12-25)

Completeness deepening round twenty-one: 356 more registered
declarations moved to semantic 1:1 bodies -- the whole
chatwidget clipboard..composer_submission registry cluster,
transcribed as ordered setup/act/check/snapshot step
scenarios over the already-transcribed chatwidget/realtime/
statusline bodies (inputs, keys, widths, snapshot names and
asserted text/styles follow upstream); registry entries
removed, residual 6,724 -> 6,368 of 25,710 (12,060
name-present before + 7,282 body + 6,368 residual), still
entirely inline-test declarations.  New modules (semantic
names, each <= 2000 lines, 5,942 lines total):

- codex_chatwidget_goal_statusline_checks (clipboard_tests
  1, goal_status 9, input_queue 2, interrupts 5, pets_tests
  6, read_only 1, reasoning_shortcuts 6, skills 4,
  slash_command_args_tests 2, status_state 2,
  statusline_contract_tests 2, statusline_reader_tests 21
  incl. struct Reader, statusline_state mod contract_tests;
  62).
- codex_chatwidget_realtime_controls_checks
  (realtime/recording_controls_tests 13,
  realtime/session_metrics_tests 9, realtime_settings_tests
  6 incl. type OpenMenu, realtime_split_flap_tests 13 incl.
  struct PlainTranscriptCell; 41).
- codex_chatwidget_realtime_lifecycle_checks
  (realtime_tests 9, realtime_tests/caption_replay 8,
  handoff_privacy 13, handoffs 9, lifecycle 33; 72).
- codex_chatwidget_realtime_transcript_checks
  (realtime_tests/speech_recovery 16, transcripts 30; 46).
- codex_chatwidget_rendering_approval_checks
  (rendering_tests 18 incl. struct CountingHistoryCell/
  PresentationCell, tests.rs 5 incl. mod
  completion_styling/config_errors/subagent_activity and
  the full 62-module test tree, approval_requests 10,
  backend_banners_tests 13; 46).
- codex_chatwidget_app_server_checks (tests/app_server 59:
  fn 58, const SAFETY_BUFFERING_HEADER_TEXT).
- codex_chatwidget_compaction_completion_checks
  (bedrock_catalog_tests 3, cloud_skill_tests 5,
  collaboration_catalog_tests 2, compaction_tests 9,
  completion_styling_tests 11 incl. const COMPLETED_AT; 30).

The clipboard..composer_submission residual registry module
is emptied (0 entries).  Host effects are explicit ordered
steps; guard order, wording, constants and asserted
outcomes follow upstream.  selftest +7 body checks, 430
checks ok.  Remaining residual by kind: fn 6,133, const
92, struct 50, enum 26, mod 44, type 7, static 16, trait
0 -- all inline-test declarations.  ococ overlap
registered only (mini/tui_input/tui_dialog shapes named in
module headers); no replacement.  Only occx/lib/tui/
files changed; not committed, not pushed.

### Body-implementation round twenty-three (tui line, 2026-12-25)

Completeness deepening round twenty-two: 352 more registered
declarations moved to semantic 1:1 bodies -- the whole
remaining chatwidget computer_activity_tests..
skills_summary_tests registry cluster plus the bottom_pane
unified_exec_footer..warnings_view_tests and root
update_versions..wrapping_reuse_tests tails, transcribed as
ordered setup/act/check/snapshot step scenarios over the
already-transcribed chatwidget/bottom-pane/wrapping bodies
(inputs, keys, widths, snapshot names and asserted
text/styles follow upstream); registry entries removed,
residual 6,368 -> 6,016 of 25,710 (12,060 name-present
before + 7,634 body + 6,016 residual), still entirely
inline-test declarations.  New modules (semantic names,
each <= 2000 lines, 6,050 lines total):

- codex_chatwidget_activity_copy_goal_checks
  (computer_activity_tests 6, config_errors_tests 1,
  copy_export_picker_tests 5, dynamic_activity_tests 4,
  gateway_organization_notice_tests 1, goal_menu 12,
  goal_validation 11; 40).
- codex_chatwidget_guardian_history_checks (guardian 18,
  history_projection 9, history_replay 37; 64).
- codex_chatwidget_mcp_model_checks (home_cleanup 1,
  list_spacing 1, luna_reserve_usage 5, mcp_startup 34,
  misalignment_policy 7 incl. const ERROR_MESSAGE,
  model_display_name 3, model_picker 10; 61).
- codex_chatwidget_permission_plugin_question_checks
  (permission_picker 2, permission_shortcuts 4,
  plugin_catalog 9, program_status 2,
  question_notifications 4, question_turn_end 12 incl. enum
  MainInput, quick_dials 4 incl. const DRAFT,
  rate_limit_recovery 2; 39).
- codex_chatwidget_reasoning_session_side_checks
  (reasoning_status 10, replay_render 3, review_picker 1,
  security_setup 7, session_model_selection 9, side 14,
  skills_summary 1; 45).
- codex_bottom_pane_exec_voice_warnings_checks
  (unified_exec_footer 3, user_verification_tests 11,
  view_stack_tests 2 incl. struct TestPane, voice_strip 5,
  warnings_view 6; 27).
- codex_root_update_width_wrapping_checks
  (update_versions 11, updates_cache 1, user_prompt 1,
  width 5, windows_sandbox 1, workspace_messages 2,
  worktree_startup 4, wrapping 49 incl. mod reuse_tests,
  wrapping_reuse_tests 2; 76).

The computer_activity..slash_commands,
unified_exec_footer..warnings_view and
update_versions..wrapping_reuse residual registry modules
are emptied (0 entries).  Host effects are explicit ordered
steps; guard order, wording, constants and asserted
outcomes follow upstream.  selftest +7 body checks, 437
checks ok.  Remaining residual by kind: fn 5,786, const
90, struct 49, enum 25, mod 43, type 7, static 16, trait
0 -- all inline-test declarations.  ococ overlap
registered only (mini/tui_input/tui_dialog shapes named in
module headers); no replacement.  Only occx/lib/tui/
files changed; not pushed.

### Body-implementation round twenty-four (tui line, 2026-12-25)

Completeness deepening round twenty-three: 350 more registered
declarations moved to semantic 1:1 bodies -- the whole
terminal_render registry cluster, transcribed as ordered
setup/act/check/snapshot step scenarios over the
already-transcribed bodies (inputs, keys, widths, snapshot
names and asserted text/styles follow upstream), plus
executable semantic pins for the pure-logic assertions
(notification capability/OSC sequences, contrast ratio,
resize-reflow caps, keyboard env parsing, probe colour
components, frame-rate clamp); registry entries removed,
residual 6,016 -> 5,666 of 25,710 (12,060 name-present
before + 7,984 body + 5,666 residual), still entirely
inline-test declarations.  New modules (semantic names, each
<= 2000 lines, 5,053 lines total):

- codex_custom_terminal_notification_contrast_checks
  (custom_terminal cursor 8/shading 5, notifications mod 4/
  osc 5, reactive edits 2, sidebar_file linux 3/macos 3/
  windows 4, style contrast 7; 41).
- codex_render_highlight_renderable_checks (render/highlight
  52 incl. statics TEST_THEME/TEST_THEME_REVISION and mod
  model_tests, highlight_model 1, highlight_streaming 4,
  renderable 6 incl. structs HeightRenderable/
  CountingRenderable; 63).
- codex_terminal_capability_image_keyboard_checks
  (images 13 incl. struct EnvVarGuard, keyboard_modes 16,
  primary 1, resize_reflow_cap 6, terminal_identity 4; 40).
- codex_terminal_probe_tmux_replay_checks (terminal_probe 15,
  exit_report 1, startup_replay 9, windows_replay 9, windows
  12, tmux_clipboard 4, tmux 6, windows_term_program 5; 61).
- codex_tui_alternate_event_frame_checks (alternate_screen
  15 incl. structs KeyboardScreens/FailOnce/PartialFailure,
  event_stream 18 incl. FakeEventSource/
  FakeEventSourceHandle/type SetupState, frame_rate_limiter
  2, frame_requester 11; 46).
- codex_tui_image_owned_screen_checks (image_cells 1,
  inline_image_history 8, link_pointer 6 incl. const CHILD/
  struct Fails, notification_preview 1, owned_screen 9 incl.
  consts CHILD_ENV/SIXEL_RESIZE_MODE_ENV, screen_size 5,
  scrollback 8, size_monitor 10 incl. KeySource/Harness,
  terminal_stderr 4 incl. CapturedStderr, test_support 3;
  55).
- codex_tui_windows_console_input_checks (windows_console 12
  incl. const CHILD_ENV/struct InputConsole/mod
  startup_handoff_tests, windows_input_session 16 incl. enum
  Win32InputMode/const VT_INPUT/struct ReportingOutput,
  windows_key_sequence 9, windows_startup_handoff 7; 44).

The terminal_render residual registry module is emptied
(0 entries).  Production deviation fixed in
codex_notifications (found via notifications tests): OSC 9
supported-terminal table narrowed from
alacritty/windows_terminal/vscode/rio/contour-inclusive to
exactly ghostty/iterm2/kitty/warp/wezterm, explicit
Notify_osc777 method and backend_method Osc777 arm added,
OSC 777 ';' -> fullwidth and C1-control sanitization added,
ghostty 255-byte body cap / focused notice and
osc_backend_for_terminal added, auto detection no longer
treats tmux alone as OSC 9 capable.  Host effects are
explicit ordered steps; guard order, wording, constants and
asserted outcomes follow upstream.  selftest +7 body checks,
444 checks ok.  Remaining residual by kind: fn 5,461, const
85, struct 35, enum 24, mod 41, type 6, static 14, trait
0 -- all inline-test declarations.  ococ overlap registered
only (mini/tui_input/tui_dialog/tui_notty shapes named in
module headers); no replacement.  Only occx/lib/tui/ files
changed; not pushed.

### Body-implementation round twenty-five (tui line, 2026-12-25)

Completeness deepening round twenty-four: 340 more registered
declarations moved to semantic 1:1 bodies -- the whole root
resume_picker_color_tests..update_prompt registry cluster,
transcribed as ordered setup/act/check/snapshot step scenarios
over the already-transcribed bodies (inputs, keys, widths,
snapshot names and asserted text/styles follow upstream), plus
executable semantic pins for the pure-logic assertions (slash
clean/pet/approve aliases and during-task availability,
terminal-title sanitization/truncation/OSC 0, text-formatting
grapheme truncation/JSON compacting/centre-truncated path/
proper_join, panic/startup child markers); registry entries
removed, residual 5,666 -> 5,326 of 25,710 (12,060 name-present
before + 8,324 body + 5,326 residual), still entirely
inline-test declarations.  New modules (semantic names, each
<= 2000 lines, 6,194 lines total):

- codex_resume_session_archive_checks
  (resume_picker_color 5, pagination_error 1,
  transcript_preview 14, screen_reader 7, security_setup 1,
  session_archive_commands 11, session_logs 1, session_queue
  1, session_resume 3, session_start 3, sidebar_image 3; 50).
- codex_startup_draft_hooks_checks (slash_command 5,
  startup_draft 1 incl. mod submission_tests, draft_layout 3,
  draft_submission 5, draft_tests 27, hooks_review 7,
  hooks_review_layout 1, orchestration 3 incl. static
  RECORDED, preflight 5, presentation 3, recovery 6; 66).
- codex_status_style_shimmer_checks (status_indicator_widget
  12, statusline_metrics 3 incl. struct Collector,
  statusline_provider 5, style 7 incl. const CHILD,
  summary_shimmer 4, task_mentions 6, temporary_structured_
  request 9; 46).
- codex_terminal_hyperlink_palette_checks
  (terminal_capabilities 9 incl. const CHILD x3,
  terminal_hyperlinks 19 incl. mod regression_tests,
  hyperlinks_tests 5, terminal_palette 7 incl. type
  TestPalette/static TEST_PALETTE, terminal_title 6; 46).
- codex_test_support_text_theme_checks (test_backend 5,
  test_support 14 incl. statics/const COMMAND_AUTH_PROXY,
  text_formatting 18, theme_picker 13 incl. mod model_tests,
  theme_picker_model 1, thread_color 3, thread_links 2; 56).
- codex_tooltip_tool_tui_startup_checks (tool_output 8,
  tooltips 14, transcript_image 2, transcript_reflow 1, tui 9
  incl. mod panic_tests/startup_tests, tui_panic 6 incl. consts
  BEFORE_PANIC/BEFORE_RECOVERY/BEFORE_VISIBLE_FRAME/
  AFTER_VISIBLE_FRAME, tui_startup 7 incl. consts
  STARTUP_INPUT_CHILD_TEST/PASTE_BOUNDARY/UNREAD_ACTION; 47).
- codex_turn_end_unarchive_update_checks (turn_end_questions
  11, unarchive_prompt 7, update_action 3, update_prompt 8;
  29).

The resume_picker_color_tests..update_prompt residual registry
module is emptied (0 entries).  Production deviation fixed in
codex_text (found via text_formatting tests):
center_truncate_path was a simplified balanced head/tail
search whose long-single-segment fallback was middle
truncation; it now delegates to the exact combo-search body
in codex_precision_table_text (desired two-segment suffix,
front-truncate suffix then prefix, whole-path fallback), and
the stale centre-truncate selftest expectation was corrected
to the upstream result (~/.../tui/workdir at width 15).
Second production deviation fixed in
codex_precision_table_text (same tests): format_json_compact
sorted object keys (BTreeMap assumption), but the tui crate
enables serde_json preserve_order, so keys now keep insertion
order with duplicate keys keeping first position / last value;
the stale goldens pin was corrected to match.  Host
effects are explicit ordered steps; guard order, wording,
constants and asserted outcomes follow upstream.  selftest +7
body checks, 451 checks ok.  Remaining residual by kind: fn
5,145, const 74, struct 34, enum 24, mod 36, type 5, static
8, trait 0 -- all inline-test declarations.  ococ overlap
registered only (mini/tui_input/tui_dialog/tui_notty shapes
named in module headers); no replacement.  Only occx/lib/tui/
files changed; not pushed.

### Body-implementation round twenty-six (tui line, 2026-12-25)

Completeness deepening round twenty-five: 370 more registered
declarations moved to semantic 1:1 bodies -- the whole
bottom_pane chat_composer slash_argument..mod registry cluster,
transcribed as ordered setup/act/check/snapshot step scenarios
over the already-transcribed bodies (inputs, keys, widths,
snapshot names and asserted text/styles follow upstream), plus
executable semantic pins for the pure-logic assertions
(command-popup alias/debug/apps filtering and exact-before-prefix
order, effort tier/envelope/animation gating, feedback issue-url
availability, popup row cap); registry entries removed,
residual 5,326 -> 4,956 of 25,710 (12,060 name-present
before + 8,694 body + 4,956 residual), still entirely
inline-test declarations.  New modules (semantic names, each
<= 2000 lines, 6,786 lines total):

- codex_composer_slash_argument_sparkle_checks
  (slash_argument_tests 18, slash_input 20, snapshot_tests 5,
  sparkle_tests 19; 62).
- codex_composer_status_surface_effort_checks
  (status_surface_tests 31, test_support 1, vim_search_tests 4,
  warning_notice_tests 4, chat_composer_effort_tests 7,
  chat_composer_enter_tests 3; 50).
- codex_command_popup_effort_ignition_checks (command_popup 17,
  custom_prompt_view_tests 14, effort_ignition_tests 19 incl.
  consts WIDTH/HEIGHT/DRAFT, effort_status_line_tests 8; 58).
- codex_experimental_feedback_footer_checks
  (experimental_features_view_tests 7, feedback_note_view_tests
  14, feedback_view 10, file_search_popup 3, footer 11; 45).
- codex_hooks_browser_mentions_checks
  (hooks_browser_render_tests 2, hooks_browser_view 30,
  mcp_server_elicitation_consent_tests 1,
  memories_settings_view_tests 1, mentions_v2/render_tests 6,
  mentions_v2/search_catalog 4; 44).
- codex_list_selection_view_checks (list_selection_view 52
  incl. structs MarkerRenderable/StyledMarkerRenderable; 52).
- codex_bottom_pane_view_stack_checks (bottom_pane/mod 59 incl.
  mod question_tests and structs DismissibleView/CoveredEvents/
  TrackingView/CompletingView/EscRoutingView/CountingView/
  BlockingView/PasteCompletesView; 59).

The bottom_pane chat_composer..mod residual registry module is
emptied (0 entries).  Production deviation fixed in codex_slash
(found via command_popup tests): filter_prefix included the
Quit/Btw alias commands in the empty-filter popup list and
debug*/Apps at every prefix, in plain presentation order; it now
hides Quit/Btw when the filter is empty (ALIAS_COMMANDS in
command_popup.rs), excludes debug* commands and Apps from the
popup entirely (commands_for_popup in slash_commands.rs), and
orders exact matches before prefix matches.  Host effects are
explicit ordered steps; guard order, wording, constants and
asserted outcomes follow upstream.  selftest +7 body checks
(458 total; central dune build pending at writing).
Remaining residual by kind: fn 4,789, const
71, struct 24, enum 24, mod 35, type 5, static 8, trait
0 -- all inline-test declarations.  ococ overlap registered
only (mini/tui_input/tui_dialog/tui_notty shapes named in
module headers); no replacement.  Only occx/lib/tui/ files
changed; not pushed.

### Body-implementation round twenty-seven (tui line, 2026-12-25)

Completeness deepening round twenty-six: 355 more registered
declarations moved to semantic 1:1 bodies -- the bottom_pane
multi_select_picker..textarea.rs cluster, transcribed as
ordered setup/act/check/snapshot step scenarios over the
already-transcribed bodies (inputs, keys, widths, snapshot
names and asserted text/styles follow upstream), plus
executable semantic pins for the pure-logic assertions
(multi-select reorder/section rows/filter ordering, the five
upstream paste-burst tests, request-user-input placeholder
and submit-tip selection, scroll wrap/page clamps, status-line
canonical ids/aliases, textarea edit/cursor semantics);
registry entries removed, residual 4,956 -> 4,601 of 25,710
(12,060 name-present before + 9,049 body + 4,601 residual),
still entirely inline-test declarations.  New modules
(semantic names, each <= 2000 lines, 6,822 lines total):

- codex_multi_select_pending_picker_checks
  (multi_select_picker 8, paste_burst 5,
  pending_input_preview 13, pending_thread_approvals 4,
  picker_usage_tests 5, questions_tests 7; 42).
- codex_request_user_input_form_checks
  (request_user_input/mod declarations 1-44; 44).
- codex_request_user_input_question_checks
  (request_user_input/mod declarations 45-88, render_tests 2,
  tests/long_question_tests 12; 58).
- codex_selection_skill_slash_checks (scroll_state 2,
  selection_picker_tests 7, selection_popup_common 9,
  selection_row_links_tests 1, selection_tabs_tests 4,
  shortcut_overlay_tests 7, skill_popup 12,
  skills_toggle_view 7, slash_commands 17; 66).
- codex_status_line_banner_checks (status_line_setup 15,
  status_line_style 10 incl. const CHILD, status_line_tests 6,
  tests/actionable_banner_tests 6, tests/picker_hint_tests 2;
  39 declarations, 38 scenarios + const).
- codex_textarea_editing_checks (textarea.rs declarations
  1-53; 53).
- codex_textarea_cursor_wrap_checks (textarea.rs declarations
  54-106; 53).

The multi_select_picker..title_setup residual registry module
keeps its tail (textarea subtests + title_setup, 107 entries).
Production deviations fixed: codex_paste_burst on_plain_char
appended the current char itself and had no Begin_buffer
retro decision -- it now follows the upstream caller-append
contract (Begin_buffer_from_pending buffers only the held
char, Buffer_char/Begin_buffer callers append via the new
append_char_to_buffer, which does not refresh the flush
clock), clear_window_after_non_char preserves the buffer
instead of clearing it, and decide_begin_buffer treats the
full Unicode White_Space set as paste-like, not just ASCII;
codex_multi_select_picker_surface apply_filter sorted scores
descending -- upstream is ascending score with name tie-break
-- and build_rows (selected prefix, [x]/[ ] marker,
21-grapheme truncation, section-break rows, visible-to-row
state mapping) is implemented; notes_placeholder_for /
submit_tip_label (codex_bottom_pane_request_input) and
canonical_enabled_ids (codex_status_items, alias resolution
keeping first configured position) added.  Host effects are
explicit ordered steps; guard order, wording, constants and
asserted outcomes follow upstream.  selftest +7 body checks
(465 total; central dune build pending at writing).
Remaining residual by kind: fn 4,435, const 70, struct 24,
enum 24, mod 35, type 5, static 8, trait 0 -- all inline-test
declarations.  ococ overlap registered only (mini/tui_input/
tui_dialog/tui_notty shapes named in module headers); no
replacement.  Only occx/lib/tui/ files changed; not committed,
not pushed.

### Body-implementation round twenty-eight (tui line, 2026-12-25)

Completeness deepening round twenty-seven: 357 more registered
declarations moved to semantic 1:1 bodies -- the bottom_pane
textarea subtests + title_setup tail (107) plus app_link_view
26, approval_overlay 45 + clipping 1, async_questions
state_tests 28 and chat_composer.rs declarations 1-150,
transcribed as ordered setup/act/check/snapshot step scenarios
over the already-transcribed bodies (inputs, keys, widths,
snapshot names and asserted text/styles follow upstream), plus
executable semantic pins for the pure-logic assertions (atomic
image element move/delete, vim counted motions/operators and
text-object ranges, wrapping visual lines, terminal-title item
parsing, external-url validation, approval decision mapping,
async-question truncation, composer shell submit, mention
trigger detection, current_at_token bare-@/mid-word/second-@
semantics); registry entries removed, residual 4,601 -> 4,244
of 25,710 (12,060 name-present before + 9,406 body + 4,244
residual), still entirely inline-test declarations.  New
modules (semantic names, each <= 2000 lines, 6,974 lines
total):

- codex_textarea_image_hyperlink_mouse_checks (editing_tests 4,
  hyperlinks_tests 17 incl. type LinkedCell, mouse_tests 6,
  single_line_tests 2; 29 declarations, 28 scenarios + type).
- codex_textarea_vim_motion_operator_checks
  (vim_commands_tests declarations 1-24; 24).
- codex_textarea_vim_text_object_checks (vim_commands_tests
  declarations 25-48; 24).
- codex_textarea_wrapping_title_setup_checks (wrapping_tests
  18, title_setup 12; 30).
- codex_app_link_view_checks (app_link_view 26; 26).
- codex_approval_overlay_checks (approval_overlay 45,
  clipping_tests 1; 46).
- codex_async_question_state_checks (state_tests 28; 28).
- codex_composer_footer_shell_vim_checks (chat_composer.rs
  declarations 1-47 incl. mod effort_tests/enter_tests; 47
  declarations, 45 scenarios + 2 mod).
- codex_composer_skill_plugin_mention_checks (chat_composer.rs
  declarations 48-99; 52).
- codex_composer_at_token_paste_submit_checks (chat_composer.rs
  declarations 100-150 incl. const LARGE_MIXED_PAYLOAD; 51
  declarations, 50 scenarios + const).

The multi_select_picker..title_setup residual registry module
is emptied (0 entries); the action_required..chat_composer
registry keeps its tail (259 entries).  Production gaps fixed:
parse_terminal_title_items added to codex_statusline
(all-or-nothing parsing over the title-item table, canonical
ids and legacy aliases spinner/project/thread/status/
model-name/context-usage/session-id, order preserved, any
unknown id rejects the whole list); validate_external_url and
is_allowed_chatgpt_auth_host added to
codex_bottom_pane_request_input (https only, host required, no
embedded credentials, ChatGPT host gate chatgpt.com /
chatgpt-staging.com + subdomains case-insensitive).  Host
effects are explicit ordered steps; guard order, wording,
constants and asserted outcomes follow upstream.  selftest +10
body checks (475 total).  Remaining residual by kind: fn 4,082,
const 69, struct 24, enum 24, mod 33, type 4, static 8, trait
0 -- all inline-test declarations.  ococ overlap registered
only (mini/tui_input/tui_dialog/tui_notty shapes named in
module headers); no replacement.  Only occx/lib/tui/ files
changed; not pushed.

### Body-implementation round twenty-nine (tui line, 2026-12-25)

Completeness deepening round twenty-eight: 350 more registered
declarations moved to semantic 1:1 bodies -- the bottom_pane
action_required..chat_composer tail (259) plus onboarding_keymap
declarations 1-91, transcribed as ordered
setup/act/check/snapshot step scenarios over the
already-transcribed bodies (inputs, keys, widths, snapshot
names and asserted text/styles follow upstream), plus
executable semantic pins for the pure-logic assertions (slash
queueing/parsing, large-paste placeholder numbering and CRLF
normalization, blockquote paste continuation, dollar-query
shell/skill classification, history-search match ranges, paste
classification gates, OSC 52 sequence construction, consent
ASCII guard); registry entries removed, residual 4,244 -> 3,894
of 25,710 (12,060 name-present before + 9,756 body + 3,894
residual), still entirely inline-test declarations.  New
modules (semantic names, each <= 2000 lines, 7,298 lines
total):

- codex_composer_queue_slash_completion_checks
  (chat_composer.rs declarations 1-45; 45).
- codex_composer_paste_image_external_edit_checks
  (chat_composer.rs declarations 46-87; 42).
- codex_composer_agents_blockquote_edit_checks
  (agents_navigation 12, blockquote_paste 7,
  completion_target 13, edit_history declarations 1-21; 53).
- codex_composer_edit_history_search_checks (edit_history
  declarations 22-47, embedded_input 4, footer_state 3,
  history_search 20; 53).
- codex_composer_history_mouse_reconnect_checks
  (history_search_paste 8, image_completion 2,
  mentions_layout 6, mouse 7, paste 12, popup_state 3,
  reconnect 22, skill_completion 6; 66).
- codex_clipboard_copy_paste_config_checks (clipboard_copy
  routing 12, worker_test_support 3 incl. struct
  MemoryClipboard, worker 12, wsl 2; clipboard_paste macos 2,
  text 2, windows 1, wsl_image 2; config_panel 17 incl. const
  STATUS; 53 declarations, 51 scenarios + struct + const).
- codex_keymap_conflict_unicode_voice_checks (keymap conflict
  10, consent 2, global_find 2, navigation 1,
  select_transcript 4, unicode 8, voice 8; keymap_setup
  capture helpers 3; 38).

The action_required..chat_composer residual registry module
is emptied (0 entries); the onboarding_keymap registry keeps
its tail (70 entries).  Production gap fixed:
case_insensitive_match_ranges added to
codex_composer_history_recall (history_search.rs highlight
ranges: grapheme-bounded case-insensitive folding with
U+0130 expansion, prefix_len grapheme split so the shell
prompt cannot share a grapheme with the textarea,
non-overlapping matches mapped back to original byte ranges,
adjacent duplicates deduped, empty query matches nothing).
Host effects are explicit ordered steps; guard order,
wording, constants and asserted outcomes follow upstream.
selftest +7 body checks (482 total).  Remaining residual by
kind: fn 3,734, const 68, struct 23, enum 24, mod 33, type 4,
static 8, trait 0 -- all inline-test declarations.  ococ
overlap registered only (mini/tui_input/tui_dialog/tui_notty
shapes named in module headers); no replacement.  Only
occx/lib/tui/ files changed; not committed, not pushed.

### Body-implementation round thirty (tui line, 2026-12-25)

Completeness deepening round twenty-nine: 350 more
registered declarations moved to semantic 1:1 bodies --
the onboarding_keymap tail (70), the whole
transcript_history cluster (233) and streaming_markdown
declarations 1-47, transcribed as ordered
setup/act/check/snapshot step scenarios over the
already-transcribed bodies (inputs, keys, widths,
snapshot names and asserted text/styles follow upstream),
plus executable semantic pins for the pure-logic
assertions (welcome animation breakpoints/key action,
live-output byte-budget retention, ellipsis wording,
CRLF line splitting, tab stops, local-link trailing
separator root preservation); registry entries removed,
residual 3,894 -> 3,544 of 25,710 (12,060 name-present
before + 10,106 body + 3,544 residual), still entirely
inline-test declarations.  New modules (semantic names,
each <= 2000 lines, 7,463 lines total):

- codex_keymap_setup_onboarding_auth_checks (keymap_setup
  capture 8/debug 1/menu 4/picker 1, onboarding auth 19
  incl. const PRODUCTION_LENGTH_AUTH_URL, activation 1,
  headless 4, bedrock 6, gateway 3, gcp 1; 48
  declarations, 47 scenarios + const).
- codex_onboarding_screen_trust_exec_checks (onboarding
  screen 8, trust_directory 10, welcome 4, exec_cell
  live_output 8, render 15, transcript 2; 47).
- codex_history_cell_activity_mcp_checks (history_cell
  base 2, computer_activity 5, dynamic 2, mcp 13,
  messages 16, patches 6, plans 2, request_user_input 1,
  search 4; 51).
- codex_history_separator_transcript_follow_checks
  (separators 9, session_transcript 2, warnings 2,
  thread_transcript 13, transcript_view activity 3,
  bookmark 3, composer_gap 4, copy_on_select 4,
  diff_source 3, follow_control 10; 53).
- codex_transcript_view_layout_footer_checks (footer 12
  incl. struct ActivityCell, layout 15, markdown_element_
  copy 7, mutations 12, prompt_header 5, prompt_style 3;
  54 declarations, 53 scenarios + struct).
- codex_transcript_view_selection_table_checks
  (right_click_copy 2, selection 17, source_cell 8,
  table_copy 16 incl. const TABLE, text mod tab_tests,
  text_tabs 5, turn_details 1; 50 declarations, 48
  scenarios + const + mod).
- codex_dot_markdown_render_checks (dot 25, markdown_copy
  table 1, markdown_render file_citations 12, followups
  6, list_spacing 2, local_links 1; 47).

The onboarding_keymap and transcript_history residual
registry modules are emptied (0 entries); the
streaming_markdown registry keeps its tail (218 entries).
Production deviation fixed in codex_exec_cell_render
(found via exec_cell/live_output_tests): live output
retained only 25 head + 25 tail lines, excluded the
partial line from retained_lines, kept a sliding
full_output window past the byte cap, put the omission
marker in lines() and kept CRLF carriage returns; it now
retains all output until the byte budget, then first/last
50 completed lines plus the partial line, drops
full_output when truncated, counts retained as upstream,
marker only in live_output_transcript_lines (full lines
when untruncated), CRLF stripped.  Host effects are
explicit ordered steps; guard order, wording, constants
and asserted outcomes follow upstream.  selftest +7 body
checks (489 total).  Remaining residual by kind: fn
3,388, const 66, struct 22, enum 24, mod 32, type 4,
static 8, trait 0 -- all inline-test declarations.  ococ
overlap registered only (mini/tui_input/tui_dialog/
tui_notty shapes named in module headers); no
replacement.  Only occx/lib/tui/ files changed; not
committed, not pushed.

### Body-implementation round thirty-one (tui line, 2026-12-25)

Completeness deepening round thirty: 350 more
registered declarations moved to semantic 1:1 bodies --
the streaming_markdown tail (218) plus session_backend
declarations 1-132, transcribed as ordered
setup/act/check/snapshot step scenarios over the
already-transcribed bodies (inputs, keys, widths,
snapshot names and asserted text/styles follow upstream),
plus executable semantic pins for the pure-logic
assertions (sidebar/sandbox link guards and location
ranges, table-holdback fence rules, ui_tree allocate
cumulative-edge rounding, advancing_cursor repeated-
cursor rejection, IDE prompt ranges/tab budget/char
truncation, resume archive shortcut/current/failure);
registry entries removed, residual 3,544 -> 3,194 of
25,710 (12,060 name-present before + 10,456 body +
3,194 residual), still entirely inline-test
declarations.  New modules (semantic names, each
<= 2000 lines, 6,514 lines total):

- codex_markdown_math_mermaid_link_checks (853;
  markdown_render local_links tail 4, math 1,
  math_display 16, math_tests 8, mermaid 10,
  preferences 2 statics + 4 tests, task_list 2,
  web_links 11; 58 declarations, 55 scenarios).
- codex_streaming_controller_fence_checks (1,046;
  streaming code_fence_render 5, code_fence 3,
  controller 52; 60 declarations, 59 scenarios).
- codex_streaming_render_table_checks (946; streaming
  controller_preview 16, inline_math 1, math 5,
  mermaid 3, mod 2, render 21,
  rendering_preferences 4, table_holdback 2; 54
  declarations, 53 scenarios).
- codex_ui_tree_visual_fixture_checks (782; ui_tree
  generated 1, render allocate 1, constraints 3,
  output 5, prepare 1, text 2, visual_fixture 33; 46
  declarations, 41 scenarios).
- codex_app_server_session_catalog_checks (1,345;
  app_server_session cloud_project 1,
  collaboration_catalog 1, external_agent_config 1,
  fs 1, fs/cloud_preview 1, fs_preview 3, history 4,
  models 8, network_policy 2, prompt_history 1,
  provider_selection 5, reasoning_defaults 2,
  rollout_history 10, thread_list 1, web_search 7,
  workspace_roots 4; 52 declarations, 49 scenarios).
- codex_external_agent_ide_pager_checks (717;
  external_agent_config_migration flow 8, mod 20,
  source 4, ide_context prompt 7, windows_pipe 1,
  pager_overlay scrolling 3; 43 declarations, 42
  scenarios).
- codex_pager_transcript_resume_archive_checks (825;
  pager_overlay transcript 30, resume_picker archive
  declarations 1-7; 37 declarations, 36 scenarios).

The streaming_markdown residual registry module is
emptied (0 entries); the session_backend registry keeps
its tail (139 entries, resume_picker archive tail..
tests/suite).  Production deviations fixed:
sidebar_file_link in codex_markdown_render_writer was a
simplified local parse (sandbox paths accepted outside
the cloud reader shape, //host, ~, ?query, control
characters and percent-encoded backslashes accepted,
location column dropped) -- it now delegates to the
exact local_links body in codex_markdown_links_surface
with the markdown_render.rs sandbox wrapper (cloud
only, absolute, decoded-backslash rejection);
codex_markdown_links_surface parse_source_location
raised Failure on overflowing coordinates instead of
rejecting, and looks_like_url only recognised
scheme:// so sandbox:/mailto: destinations passed as
local paths -- overflow now rejects and any scheme is
a URL; table holdback in
codex_streaming_chunking_holdback trimmed lines before
fence detection (indented fence text hid tables), closed
long fences on a shorter marker, hid markdown-fence and
blockquoted tables -- fence tracking now follows
table_detect.rs (<=3-space indent, tab is content,
>= marker closer with empty info, blockquoted fences
close only on blockquoted lines, markdown-fence and
blockquoted tables hold back, other-fence tables are
code); IDE prompt context in
codex_ide_insert_onboarding_pets_surface skipped an
oversized open tab and rendered later smaller tabs and
truncated the selection by bytes -- it now breaks at
the first tab over the 20,000-char budget (100-tab cap
unchanged) and truncates after 40,000 characters.
Host effects are explicit ordered steps; guard order,
wording, constants and asserted outcomes follow
upstream.  selftest +7 body checks (496 total).
Remaining residual by kind: fn 3,053, const 63, struct
16, enum 24, mod 29, type 4, static 5, trait 0 -- all
inline-test declarations.  ococ overlap registered only
(mini/tui_input/tui_dialog/tui_notty shapes named in
module headers); no replacement.  Only occx/lib/tui/
files changed; not committed, not pushed.

### Body-implementation round thirty-two (tui line, 2026-12-25)

Completeness deepening round thirty-one: 350 more
registered declarations moved to semantic 1:1 bodies --
the session_backend tail (139) plus analytics_status
declarations 1-211 (analytics account_layout..pets
preview), transcribed as ordered
setup/act/check/snapshot step scenarios over the
already-transcribed bodies (inputs, keys, widths,
snapshot names and asserted text/styles follow upstream),
plus executable semantic pins for the pure-logic
assertions (resume catalog source independence / error
cursor-and-mode retry / reset stale-completion rejection,
session-log budgets and sleep retry backoff, activity
palette blending, resize-reflow terminal caps, analytics
activity geometry and work_ label stripping, section
range/timeout/cursor/group rules, axis_max readable
intervals and attribution completeness, summary count
grouping and pets spritesheet geometry, pets preview
centering and protocol selection); registry entries
removed, residual 3,194 -> 2,844 of 25,710 (12,060
name-present before + 10,806 body + 2,844 residual),
still entirely inline-test declarations.  New modules
(semantic names, each <= 2000 lines, 7,796 lines total):

- codex_resume_picker_sources_catalog_checks (903;
  resume_picker archive 4, catalog 4, page_loading 1,
  sources 12; 21 declarations, 21 scenarios).
- codex_session_logs_sleep_daemon_checks (561;
  session_lock 1, session_logs files 4, system_sleep
  linux 5 + macos 2, manager dependency 2, suite
  daemon_compatibility 7, directory_trust 1,
  external_editor 1; 23 declarations, 22 scenarios +
  enum).
- codex_suite_focus_palette_startup_checks (969;
  suite focus_palette 32, gov_cloud_guidance 1,
  job_control 3, live_palette_idle_escape 3,
  oss_startup 1, provider_defaults 3; 43 declarations,
  40 scenarios + 3 consts).
- codex_suite_resize_vt100_worktree_checks (1,339;
  suite reconnect 1, resize_reflow 17, screen_reader 1,
  sixel_geometry 4, startup_color_replay 6,
  startup_idle_escape 5, status_indicator 1,
  statusline_provider 3, thread_title 1,
  tui_mode_picker 1, vt100_history 9, vt100_live_commit
  1, worktree_stack 2; 52 declarations, 50 scenarios +
  2 structs).
- codex_analytics_account_activity_chat_checks (828;
  analytics account_layout 15, account_plan 2,
  activity_chart palette 6, activity_chart 9,
  chat_panel 7, chats 3; 42 declarations, 42 scenarios).
- codex_analytics_client_connection_data_checks (863;
  analytics client 21, compact 1, connection 4,
  consumer_refresh 2, dashboard 3, data 6, mouse 4; 41
  declarations, 39 scenarios + struct + mod).
- codex_analytics_navigation_plan_plot_checks (894;
  analytics navigation 9, normalize 10, plan 8, plot 15;
  42 declarations, 42 scenarios).
- codex_analytics_recovery_summary_pets_catalog_checks
  (710; analytics profile_identity 1, recovery 3,
  redesign 3, report_data 2, styles 2, summary 5,
  tasks 1, test_fixtures 4, tokens 4, tool_panel 3,
  pets ambient 4, asset_pack 4, catalog 2, frames 1; 39
  declarations, 35 scenarios + 3 consts + static).
- codex_pets_image_model_picker_checks (729; pets
  image_protocol 8, mod 8, model 24, picker 6, preview
  1; 47 declarations, 45 scenarios + const + struct).

The session_backend residual registry module is emptied
(0 entries); the analytics_status registry keeps its tail
(103 entries, pets sixel..tooltips).  Production
deviation fixed: has_complete_attribution in
codex_analytics_dashboard_plot_surface accepted
impossible calendar dates (2026-13-09, 2026-02-30) as
valid %Y-%m-%d because valid_date only checked shape and
digits -- month/day ranges with leap years are now
checked, matching the upstream NaiveDate parse error
"Analytics returned an invalid date.".  Host effects are
explicit ordered steps; guard order, wording, constants
and asserted outcomes follow upstream.  selftest +9 body
checks (505 total).  Remaining residual by kind: fn
2,717, const 56, struct 12, enum 23, mod 28, type 4,
static 4, trait 0 -- all inline-test declarations.  ococ
overlap registered only (mini/tui_input/tui_dialog/
tui_notty shapes named in module headers); no
replacement.  Only occx/lib/tui/ files changed; not
committed, not pushed.

### Body-implementation round thirty-three (tui line, 2026-12-25)

Completeness deepening round thirty-two: 350 more
registered declarations moved to semantic 1:1 bodies --
the analytics_status tail (103, pets sixel..tooltips
keybinding) plus root_activation declarations 1-247
(analytics_tests..diff_render snapshot_lines_text),
transcribed as ordered setup/act/check/snapshot step
scenarios over the already-transcribed bodies (inputs,
keys, widths, snapshot names and asserted text/styles
follow upstream), plus executable semantic pins for the
pure-logic assertions (sixel encoder exact bytes and
plan-label remapping, status token/credit/permission
wording, thread-usage grouping percentages and credit
rounding, realtime redaction and backtrack preview-key
plan, assistant-directive parsing and the ten-denial
cap, OSC 52 sequence/tmux wrap/size cap and clock
locale/strftime precedence, terminal rect geometry and
trust-entry quoting, daybreak program selection and
side-chat exclusion); registry entries removed,
residual 2,844 -> 2,494 of 25,710 (12,060 name-present
before + 11,156 body + 2,494 residual), still entirely
inline-test declarations.  New modules (semantic names,
each <= 2000 lines, 6,954 lines total):

- codex_pets_sixel_recap_status_helpers_checks (597;
  pets sixel 6 incl. const, recap 9, status helpers 8,
  rate_limits 2, remote_connection 4; 29 declarations,
  28 scenarios + const).
- codex_status_card_permissions_limits_checks (1,143;
  status tests 48; 48 scenarios).
- codex_status_usage_indicator_provider_tooltip_analytics_checks
  (849; status thread_usage 3, status_indicator
  effects 3 + timer 2, statusline_provider discovery 9
  incl. enum, inventory 3, test_support 2 incl. type,
  tooltips keybinding 4, analytics_tests 19 incl. 5
  mods; 45 declarations, 38 scenarios).
- codex_backtrack_command_approval_session_bootstrap_checks
  (938; app_backtrack 13, app_command 2,
  app_server_approval_conversions 3, app_server_session
  declarations 1-27; 45 scenarios).
- codex_session_lifecycle_directives_questions_branch_checks
  (1,061; app_server_session tail 22,
  assistant_directives 6, async_question_reply 5,
  auto_review_denials 2, backend_banners 1,
  branch_summary 8 incl. 2 structs; 44 declarations,
  42 scenarios).
- codex_clipboard_copy_html_paste_clock_checks (633;
  clipboard_copy 22, clipboard_html 5, clipboard_paste
  13 incl. 2 mods, clipboard_paste_tests 2,
  clock_format 4; 46 declarations, 44 scenarios).
- codex_config_terminal_cwd_daemon_checks (948;
  config_update 5, custom_terminal 23 incl. mod +
  struct, custom_terminal_test_support 2 incl. static,
  cwd_prompt 12, daemon_recovery 1, daemon_startup 8;
  51 declarations, 48 scenarios).
- codex_daybreak_debug_config_device_login_diff_checks
  (785; daybreak 4, debug_config 19, device_login 10,
  diff_render declarations 1-9; 42 scenarios).

The analytics_status residual registry module is
emptied (0 entries); the root_activation registry keeps
its tail (275 entries, diff_render gallery..keymap).
Production deviations fixed: plan_type_display_name in
codex_status_card was a simplified label table
(business read "Business", team/edu_plus/edu_pro/sci/
sci_plus missing, invented enterprise_automation /
business_premium keys) -- it now follows
SubscriptionDisplay::Status over PlanType raw values
(team/self-serve usage-based Business, business
Enterprise, self-serve prolite Business Premium,
edu/sci detail kept, else Unknown), and
subscription_label in codex_app_info_backend_cli now
follows the Analytics collapse (business plans
Business, automation Enterprise, edu plans Education,
unknown Account) instead of leaking Edu Plus/Edu Pro;
format_credit_micros / format_estimated_usd_micros in
codex_status_card were one plain USD formatter --
credits now clamp negatives and round to one decimal
with K/M/B/T units, estimated USD is None when
negative, keeps sub-cent precision below a cent and
~$ cent rounding otherwise, matching thread_usage.rs.
Host effects are explicit ordered steps; guard order,
wording, constants and asserted outcomes follow
upstream.  selftest +8 body checks (513 total).
Remaining residual by kind: fn 2,382, const 55, struct
9, enum 22, mod 20, type 3, static 3, trait 0 -- all
inline-test declarations.  ococ overlap registered only
(mini/tui_input/tui_dialog/tui_notty shapes named in
module headers); no replacement.  Only occx/lib/tui/
files changed; not committed, not pushed.

### Body-implementation round thirty-four (tui line, 2026-12-25)

Completeness deepening round thirty-three: 350 more
registered declarations moved to semantic 1:1 bodies --
the root_activation tail (275, diff_render gallery..
keymap defaults) plus root_keymap_setup declarations
1-75 (keymap_setup helpers..lib_tests session target
label), transcribed as ordered
setup/act/check/snapshot step scenarios over the
already-transcribed bodies (inputs, keys, widths,
snapshot names and asserted text/styles follow
upstream), plus executable semantic pins for the
pure-logic assertions (diff language detection and
tab/wide-char wrapping, dynamic-tool response JSON
budgeting, shlex quoting and shell-wrapper stripping,
editor resolution/directory policy and footer hint
wrapping, git diff argv/exit codes/filter overrides,
goal elapsed/summary wording, inline-visualization
directives, iTerm session-status encoding and protocol
selection, key-hint shifted/C0 matching, keymap spec
parsing and defaults, keymap-setup menus, key-capture
serialization and alternate-screen startup); registry
entries removed, residual 2,494 -> 2,144 of 25,710
(12,060 name-present before + 11,506 body + 2,144
residual), still entirely inline-test declarations.
New modules (semantic names, each <= 2000 lines, 6,137
lines total):

- codex_diff_gallery_theme_wrap_checks (680;
  diff_render 43; 43 scenarios).
- codex_dynamic_tools_empty_state_exec_checks (861;
  dynamic_tools_response 2, dynamic_tools 19,
  empty_state_animation 8, exec_command 4,
  experimental_features 2; 35 scenarios).
- codex_external_editor_footer_checks (584;
  external_editor 6 incl. struct + mod,
  external_editor_tests 17 incl. struct, footer_hint 3,
  footer_selection 3; 29 declarations, 26 scenarios).
- codex_git_diff_directives_goal_image_checks (692;
  get_git_diff 23 incl. 2 consts + 3 structs,
  git_action_directives 6, goal_display 3, ide_context
  1, image_decode 4; 37 declarations, 32 scenarios).
- codex_inline_visualization_iterm_key_hint_checks
  (837; inline_visualization 2 statics,
  inline_visualization_tests 22, insert_history 1,
  iterm_session_status 7, key_hint 13 incl. mod,
  key_hint_label 2; 47 declarations, 44 scenarios).
- codex_keymap_shadowing_pruning_checks (649; keymap
  declarations 1-47; 47 scenarios).
- codex_keymap_conflict_fixed_parse_checks (533;
  keymap declarations 48-84; 37 scenarios).
- codex_keymap_setup_picker_debug_checks (725;
  keymap_setup declarations 1-43; 43 scenarios).
- codex_key_capture_replacement_startup_checks (576;
  keymap_setup declarations 44-59, lib_tests 1-16; 32
  scenarios).

The root_activation residual registry module is emptied
(0 entries); the root_keymap_setup registry keeps its
tail (327 entries, lib_tests daemon auto-connect..
resume_picker).  Production deviations fixed:
detect_lang_for_path in codex_diff_render_surface
accepted ".rs" as an extension and rejected "foo.rs/"
-- it now follows Path::extension (final component,
leading-dot names have none, trailing dot is Some ""),
and wrap_styled_spans counted bytes and could split
UTF-8 -- it now wraps by codepoint display width (tab
4, wide chars 2, combining marks 0);
truncate_dynamic_response in
codex_app_info_backend_cli cut JSON at 8,000 bytes and
appended a truncated suffix -- it now implements
dynamic_tools_response::serialize (structural reduction
of turns/polls/threads keeping every entry and cursor
fields, truncated markers, binary-searched per-field
character limits for text/title/summary/message, and
the metadata-over-budget error); shell_quote and
strip_bash_lc were simplified (extra argv still
stripped, no -c or PowerShell form, glob characters
unquoted) -- they now follow shlex try_join quoting
and extract_shell_command (exactly [shell, -lc|-c,
script] or PowerShell -NoLogo/-NoProfile before
-Command/-c), with split_command_string round-trip
rules added; preview_size truncated scaled dimensions
instead of rounding with a 1px floor; parse_spec in
codex_keymap accepted aliases (return/pgup/control),
uppercase modifiers and surrounding whitespace -- it
now follows parse_keybinding exactly (exact lowercase
modifiers, named keys, f1..f24, single-scalar literals,
ctrl-z reserved); matches_binding in codex_key had no
terminal compatibility normalization -- BackTab/shift
-tab, bare C0 control chars as ctrl chords (ESC/DEL
stay literal), uppercase letters gaining shift and
legacy ctrl-5 as ctrl-] now follow normalize_key_parts,
and is_plain_text_key_event/has_ctrl_or_alt were added
to codex_key_hint; key capture in
codex_keymap_setup_capture_surface rejected C0 control
characters as unprintable -- they now serialize as
their ctrl chords (LF -> ctrl-j); determine_alt_screen
_mode was missing -- it now lives in codex_terminal
(no-alt-screen wins, Always/Never follow config, Auto
yields to the inline preference).  Host effects are
explicit ordered steps; guard order, wording,
constants and asserted outcomes follow upstream.
selftest +9 body checks (522 total).  Remaining
residual by kind: fn 2,043, const 53, struct 4, enum
22, mod 18, type 3, static 1, trait 0 -- all
inline-test declarations.  ococ overlap registered
only (mini/tui_input/tui_dialog/tui_notty shapes named
in module headers); no replacement.  Only
occx/lib/tui/ files changed; not committed, not
pushed.

### Body-implementation round thirty-five (tui line, 2026-12-25)

Completeness deepening round thirty-four: 350 more
registered declarations moved to semantic 1:1 bodies --
the root_keymap_setup tail (327, lib_tests daemon
auto-connect..resume_picker esc-with-query) plus app
declarations 1-23 (activity_groups..agent_center
rename), transcribed as ordered
setup/act/check/snapshot step scenarios over the
already-transcribed bodies (inputs, keys, widths,
snapshot names and asserted text/styles follow
upstream), plus executable semantic pins for the
pure-logic assertions (live-wrap halfwidth sound marks
and fragmentation invariance, markdown fence
unwrapping, table column classification/floors and
spillover, reduced-motion fallbacks, multi-agent
shortcut matching and sub-agent liveness, npm
readiness, OSS picker key handling, resume footer
hints/progress/search/truncation and relative time,
agent picker naming); registry entries removed,
residual 2,144 -> 1,794 of 25,710 (12,060 name-present
before + 11,856 body + 1,794 residual), still entirely
inline-test declarations.  New modules (semantic names,
each <= 2000 lines, 5,105 lines total):

- codex_daemon_lookup_live_wrap_auth_checks (638;
  lib_tests 29, line_truncation 1, live_wrap 6,
  local_chatgpt_auth 7; 43 scenarios).
- codex_local_settings_managed_markdown_copy_checks
  (553; local_settings 8, managed_new_thread 7,
  managed_worktree 5 incl. mod, markdown 19;
  39 declarations, 38 scenarios).
- codex_markdown_copy_render_table_checks (608;
  markdown_copy 4, markdown_render 40; 44 scenarios).
- codex_markdown_stream_migration_motion_checks (549;
  markdown_stream 30, model_migration 6, motion 2;
  38 scenarios).
- codex_multi_agents_named_lookup_oss_checks (544;
  multi_agents 11, named_session_lookup 11,
  npm_registry 5, oss_selection 4 incl. const + mod,
  oss_selection_tests 3; 34 declarations,
  32 scenarios).
- codex_pager_permission_reactive_resume_footer_checks
  (531; pager_overlay 8, permission_discovery 2,
  reactive 4, realtime_call 6 incl. 2 consts,
  resume_permissions 1, resume_picker 21 incl. 2 mods;
  42 declarations, 38 scenarios).
- codex_resume_hint_progress_transcript_checks (663;
  resume_picker hint/progress/transcript 42;
  42 scenarios).
- codex_resume_density_navigation_checks (497;
  resume_picker density/paging/navigation 33;
  33 scenarios).
- codex_resume_transcript_activity_agent_center_checks
  (522; resume_picker transcript/scrolling 12,
  activity_groups 5 incl. enum, agent_center 18 incl.
  const; 35 declarations, 33 scenarios).

The root_keymap_setup residual registry module is
emptied (0 entries); the app_account registry keeps
its tail (472 entries, agent_center navigation..
provider_tests).  Production deviations fixed: table
column metrics in codex_markdown_table_render split
tokens on ' ' only -- they now follow Rust
split_whitespace (Unicode White_Space: tabs, newlines,
NBSP, ideographic space) for longest-token, body-token
and header word counts, looks_like_html_label_line
strips every trailing colon with Unicode trimming and
split_whitespace, and spillover label detection trims
Unicode whitespace instead of spaces only; the OSS
provider picker had only key lists -- oss_handle_key_event
in codex_named_session_osc_gateway_oss_projectless_surface
now implements handle_key_event exactly (Press only,
ctrl-c cancel, Left/ctrl-h/Up/k and Right/ctrl-l/Down/j
wrap without confirming, Enter/Esc/1/2/l/o selection,
raw C0 ctrl-h/ctrl-l through is_press normalization);
multi-agent shortcut matching and sub-agent activity
display were name-only -- previous/next_agent_shortcut_
matches (alt+arrow is_press, macOS-only alt+b/alt+f
word-motion fallback gated by the caller) and
sub_agent_activity_display (Interacted hidden, Started
running hint, Interrupted/Completed stop liveness,
Uuid::parse_str thread ids) now live in
codex_app_agent_navigation_workspace; resume picker
footer in codex_resume_picker_surface retained hints
count-first instead of Compact-before-KeyOnly, fitted
the transcript-loading row through the dropping path,
labelled ctrl hints "ctrl-c" instead of the Linux "^c"
display label and measured hint/progress widths in
bytes -- retention order, loading-row Wide/Compact/
KeyOnly fit, ^ labels and display-width measurement
now follow upstream, search_line said "Search"/bare
query instead of "Type to search"/"Search: {query}",
and truncate_text cut bytes instead of graphemes with
the limit-3 + "..." ellipsis rule.  Host effects are
explicit ordered steps; guard order, wording,
constants and asserted outcomes follow upstream.
selftest +9 body checks (531 total).  Remaining
residual by kind: fn 1,702, const 49, struct 4, enum
21, mod 14, type 3, static 1, trait 0 -- all
inline-test declarations.  ococ overlap registered
only (mini/tui_input/tui_dialog/tui_notty shapes named
in module headers); no replacement.  Only
occx/lib/tui/ files changed; not committed, not
pushed.

### Body-implementation round thirty-six (tui line, 2026-12-25)

Completeness deepening round thirty-five: 350 more
registered declarations moved to semantic 1:1 bodies --
app declarations 24-373 of the app_account registry
(agent_center navigation..loaded_threads
thread_spawn_source), transcribed as ordered
setup/act/check/snapshot step scenarios over the
already-transcribed bodies (inputs, keys, widths,
snapshot names and asserted text/styles follow
upstream), plus executable semantic pins for the
pure-logic assertions (agent navigation spawn order,
adjacent wrap, picker subtitle and active label,
overview discovery dedupe/merge/search/pin order,
grouping persistence and directory keys, overview
usage group sums, notification thread targeting,
marketplace add-source resolution and plugin
remote-section errors, config reasoning ephemeral
clearing, dots preview/automation gates and desktop
history wording); registry entries removed,
residual 1,794 -> 1,444 of 25,710 (12,060 name-present
before + 12,206 body + 1,444 residual), still entirely
inline-test declarations.  New modules (semantic names,
each <= 2000 lines, 4,902 lines total):

- codex_agent_center_navigation_overview_actions_checks
  (685; agent_center 13, agent_navigation 7,
  agent_status_feed 2, action_progress 2,
  agents_overview_actions mod, actions_tests 22;
  47 declarations, 46 scenarios).
- codex_overview_discovery_pins_preload_checks (548;
  discovery 34, pins 3, preload 1; 38 scenarios).
- codex_overview_rows_details_refresh_checks (515;
  agents_overview_tests 39 incl. static;
  39 declarations, 38 scenarios).
- codex_overview_grouping_command_usage_checks (585;
  agents_overview_tests 38 incl. enum, usage 2;
  40 declarations, 39 scenarios).
- codex_event_targets_requests_background_cloud_checks
  (514; app_server_event_targets 8, app_server_requests
  10, background_requests 10, cloud_environments 2,
  cloud_open 2, cloud_task_reads 1, composer_hints 4;
  37 scenarios).
- codex_config_panel_persistence_connector_daemon_checks
  (585; config_panel 10, config_persistence 21,
  connector_mentions 4 incl. enum, daemon_menu 4;
  39 declarations, 38 scenarios).
- codex_dots_automation_directory_checks (431; dots
  automation 8, directory 18, history 1, images 1;
  32 scenarios).
- codex_dots_reader_reply_history_checks (494; dots
  reader 31, replies 1, reply 3; 35 scenarios).
- codex_dots_reply_empty_history_input_checks (545;
  dots reply 10, sending 1, empty_state_animation 6,
  experimental_features 5, history_completion 3,
  history_pagination 8, history_ui 4, input mod +
  ownership 3, loaded_threads 2; 43 declarations,
  42 scenarios).

The app_account registry keeps its tail (122 entries,
loaded_threads subagent tree..provider_tests).
Production deviations fixed: plugin remote-section
error classification in
codex_app_background_requests_catalog required
access+mismatch instead of workspace+(access|mismatch),
missed the request/status unavailable catch, applied
the plugin-disabled step to every section instead of
Shared with me only, and invented a generic
enable-sharing next step -- it now follows
plugin_remote_section_error_next_step exactly (empty
next step leaves the bare error), with the
sharing-disabled error tuple added;
marketplace_add_source_plan just joined cwd and source
-- marketplace_add_source_for_request now splits the
last #ref/@ref suffix, resolves only ./ ../ .\\ ..\\
and bare ./.. bases against cwd with lexical
absolutize, and leaves owner/repo and ~/ sources
unchanged; agent picker naming in
codex_app_agent_navigation_workspace trimmed only
space/tab/newline and trimmed the agent_path label --
trim is now Rust Unicode White_Space and the label
keeps the raw path when its trim is non-empty;
overview usage in
codex_app_agents_overview_actions_discovery was a
fixed two-line formatter -- usage_lines_of_groups now
follows usage_lines (tokens record wins, group sums
are None on empty/missing/negative counts so partial
totals never show, compact in/out joined by the
middle dot, credits suppressed for native-USD plans
and negative micros, USD cost appended when
formattable, member usage hidden), and preview_truncate
cut bytes instead of 512 chars.  Host effects are
explicit ordered steps; guard order, wording,
constants and asserted outcomes follow upstream.
selftest +9 body checks (540 total).  Remaining
residual by kind: fn 1,357, const 49, struct 4, enum
19, mod 12, type 3, static 0, trait 0 -- all
inline-test declarations.  ococ overlap registered
only (mini/tui_input/tui_dialog/tui_notty shapes named
in module headers); no replacement.  Only
occx/lib/tui/ files changed; not committed, not
pushed.

### Body-implementation round thirty-seven (tui line, 2026-12-25)

Completeness deepening round thirty-six: 350 more
registered declarations moved to semantic 1:1 bodies --
the app_account tail (122, loaded_threads subagent
tree..provider_tests) plus app declarations 1-228 of
the realtime registry (recap_tests..app/tests
open_agent_picker terminal read errors), transcribed as
ordered setup/act/check/snapshot step scenarios over
the already-transcribed bodies (inputs, keys, widths,
snapshot names and asserted text/styles follow
upstream), plus executable semantic pins for the
pure-logic assertions (loaded subagent BFS tree, Esc
binding match, side-return ctrl-c/ctrl-d and plugin
mention eligibility/description, recap excerpt UTF-8
boundaries and budgeted recap history, right-click
paste status guard order, sidebar path labels,
statusline picker/terminal resume constants, paste
line-ending normalization); registry entries removed,
residual 1,444 -> 1,094 of 25,710 (12,060 name-present
before + 12,556 body + 1,094 residual), still entirely
inline-test declarations.  New modules (semantic names,
each <= 2000 lines, 4,311 lines total):

- codex_loaded_welcome_native_owned_browsing_input_checks
  (538; loaded_threads 1, model_welcome 9,
  native_history 3, owned_transcript mod, browsing 8,
  follow 1, input 17; 40 declarations, 39 scenarios).
- codex_owned_transcript_details_search_scroll_checks
  (509; owned_transcript_tests 40; 40 scenarios).
- codex_pending_replay_plugin_provider_checks (519;
  pending_interactive_replay 17, platform_actions 1,
  plugin_mentions 4, provider editor 4, provider_tests
  16; 42 scenarios).
- codex_recap_history_caps_deadline_checks (483;
  recap_tests 39; 39 scenarios).
- codex_recap_remote_resize_reply_paste_safety_checks
  (478; recap 10, remote_control 4, resize_reflow 11,
  retained_reply 5, right_click_paste 7 incl. 4 consts,
  safety_buffering 2; 39 declarations, 35 scenarios).
- codex_session_side_sidebar_document_checks (487;
  session_lifecycle 3, side 4, sidebar_agent_status 4,
  sidebar_document mod + cloud 2 + diff 2 +
  path_actions 8, sidebar_document_tests 13,
  sidebar_files 1; 38 declarations, 37 scenarios).
- codex_sidebar_files_startup_statusline_resume_checks
  (469; sidebar_files 7, open_in_codex 2,
  windows_preview 4, startup_prompts 8,
  status_line_settings 3, statusline_picker 6,
  terminal_resume 7 incl. const, test_support 1;
  38 declarations, 37 scenarios).
- codex_test_support_app_replay_checks (396;
  test_support 15, app/tests 24 incl. 6 mods +
  2 structs; 39 declarations, 31 scenarios).
- codex_app_replay_agent_picker_checks (432; app/tests
  35 incl. struct; 35 declarations, 34 scenarios).

The app_account residual registry module is emptied
(0 entries); the realtime registry keeps its tail
(470 entries, app/tests open_agent_picker loaded
threads..navigation_reconnect_tests).  Production
deviations fixed: recap excerpt in
codex_welcome_provider_recap_resume_backtrack_surface
split UTF-8 scalars at byte offsets -- head/tail now
land on floor/ceil char boundaries, and the budgeted
recap_history algorithm (labelled blocks, drop oldest
whole blocks behind the omitted marker keeping the
newest answer/unanswered correction, fair-share field
excerpts reserving room for later fields) was missing
-- recap_history_budgeted now implements it;
right-click paste in codex_analytics_agent_panels had
only the inline/SSH strings -- right_click_paste_status
now follows PasteEnvironment::status exactly (Off
always Ok false, then inline, SSH, terminal-owner
reason, WSL Auto unknown-owner, Android On, Auto
platform default); side_return_shortcut_matches was
missing -- it now matches fresh ctrl-c/ctrl-d presses
in either case only; plugin mention eligibility in
codex_app_state ignored DisabledByAdmin and its
description invented a "marketplace · name" join --
both now follow plugin_is_eligible_for_mentions and
plugin_mention_description (trimmed non-empty short
description, else trimmed marketplace, else None).
Host effects are explicit ordered steps; guard order,
wording, constants and asserted outcomes follow
upstream.  selftest +9 body checks (549 total).
Remaining residual by kind: fn 1,023, const 44,
struct 1, enum 19, mod 4, type 3, static 0, trait 0
-- all inline-test declarations.  ococ overlap
registered only (mini/tui_input/tui_dialog/tui_notty
shapes named in module headers); no replacement.
Only occx/lib/tui/ files changed; not pushed.

### Body-implementation round thirty-eight (tui line, 2026-12-25)

Completeness deepening round thirty-seven: 350 more
registered declarations moved to semantic 1:1 bodies --
app declarations 229-578 of the realtime registry
(app/tests open_agent_picker loaded threads..key_chords
show_passive_sidebar), transcribed as ordered
setup/act/check/snapshot step scenarios over the
already-transcribed bodies (inputs, keys, widths,
snapshot names and asserted text/styles follow
upstream), plus executable semantic pins for the
pure-logic assertions (guardian label/memory edits,
closed-agent return target guard order, active-turn
interrupt race extraction, paste line-ending
normalization, side block wording, sparkle frame
cycle); registry entries removed, residual
1,094 -> 744 of 25,710 (12,060 name-present before +
12,906 body + 744 residual), still entirely
inline-test declarations.  New modules (semantic names,
each <= 2000 lines, 3,932 lines total):

- codex_agent_picker_memory_guardian_approval_checks
  (381; app/tests agent picker/side/memory/guardian/
  inactive approval 39 incl. 10 consts + enum;
  28 scenarios).
- codex_inactive_approval_side_fork_discard_checks
  (457; app/tests inactive approval/side fork/discard/
  closed-agent return 39; 39 scenarios).
- codex_goal_reflow_feedback_turn_race_checks (438;
  app/tests goal/reflow/feedback/turn race 39;
  39 scenarios).
- codex_backtrack_resume_cyber_reconnect_checks (437;
  app/tests backtrack/resume/cyber/clear 37 + 2 mods;
  37 scenarios).
- codex_reconnect_navigation_backend_banner_checks
  (456; active_reconnect/advanced_reasoning/agents
  navigation/archived/backend banner fallback 38 +
  enum; 38 scenarios).
- codex_banner_recovery_backend_ownership_exit_checks
  (464; banner recovery/backend event/ownership/
  sessions/background exit 39; 39 scenarios).
- codex_background_exit_task_defaults_buffered_replay_checks
  (464; background exit/reconnect/task defaults/
  browsing/buffered replay 39; 39 scenarios).
- codex_cloud_rows_config_connector_width_disconnect_checks
  (417; cloud feedback/rows/command-auth/config
  toggles/connector policy/conversation width/copy/
  disconnect 37 + enum + mod; 37 scenarios).
- codex_disconnect_fork_sparkle_history_hydration_checks
  (418; disconnect/dynamic tool/external writer fork/
  fork roots/fresh sparkle/history hydration/home
  cleanup/key chords 35 + 3 consts; 35 scenarios).

The realtime registry keeps its tail (120 entries,
key_chords RUSSIAN_CTRL_C..navigation_reconnect_tests);
the app_new_session registry (624) is untouched.
Production deviations fixed: closed_agent_return_target
in codex_app_peer_orchestration_dispatch was a bare
parent/root fallback -- it now follows upstream exactly
(only ThreadClosed, active and root both present,
pending shutdown exit for the same active thread
suppresses the return, primary-thread shutdown returns
None, otherwise Some (active, root)); side_fork_config
in codex_side_thread_surface trimmed the parent model
with OCaml String.trim (ASCII only) -- it now uses Rust
Unicode White_Space trim, so a model name wrapped in
NBSP/ideographic space is treated as empty exactly as
upstream.  Host effects are explicit ordered steps;
guard order, wording, constants and asserted outcomes
follow upstream.  selftest +9 body checks (558 total).
Remaining residual by kind: fn 692, const 31, struct 1,
enum 16, mod 1, type 3, static 0, trait 0 -- all
inline-test declarations.  ococ overlap registered
only (mini/tui_input/tui_dialog/tui_notty shapes named
in module headers); no replacement.  Only
occx/lib/tui/ files changed; not committed, not pushed.

### Body-implementation round thirty-nine (tui line, 2026-12-25)

Completeness deepening round thirty-eight: the final
744 registered declarations moved to semantic 1:1
bodies -- the whole remaining realtime registry tail
(120, app/tests key_chords RUSSIAN_CTRL_C..
navigation_reconnect_tests) plus the whole
new_session registry (624, app/tests
new_session_tests..warnings_tests) -- transcribed as
ordered setup/act/check/snapshot step scenarios over
the already-transcribed bodies (inputs, keys, widths,
snapshot names and asserted text/styles follow
upstream), with const/enum/struct/type/mod
declarations as verbatim detail pins; registry
entries removed, residual 744 -> 0 of 25,710
(12,060 name-present before + 13,650 body + 0
residual).  The tui inline-test residual is cleared
to zero.  New modules (semantic names, each
<= 2000 lines, 8,064 lines total):

- codex_key_chords_layout_vim_sidebar_checks
  (564; 50 declarations: const 2, fn 48;
  48 scenarios).
- codex_local_command_mcp_model_catalog_checks
  (802; 70 declarations: fn 70;
  70 scenarios).
- codex_new_session_pagination_patch_permission_checks
  (824; 74 declarations: const 2, fn 72;
  72 scenarios).
- codex_plugin_projectless_rate_limits_realtime_checks
  (762; 68 declarations: enum 1, fn 66, mod 1;
  66 scenarios).
- codex_reasoning_recap_safety_buffering_saved_chat_checks
  (622; 65 declarations: const 11, enum 3, fn 50, type 1;
  50 scenarios).
- codex_session_lifecycle_cloud_recovery_question_checks
  (525; 56 declarations: const 8, enum 5, fn 41, type 2;
  41 scenarios).
- codex_session_lifecycle_resume_archive_pagination_checks
  (588; 55 declarations: const 4, enum 1, fn 50;
  50 scenarios).
- codex_side_chat_sidebar_startup_checks
  (804; 74 declarations: enum 3, fn 70, struct 1;
  70 scenarios).
- codex_startup_defaults_warnings_transcript_turn_checks
  (777; 69 declarations: const 1, fn 68;
  68 scenarios).
- codex_unavailable_verification_view_routing_thread_events_checks
  (879; 80 declarations: const 3, fn 77;
  77 scenarios).
- codex_thread_goal_title_export_verification_warnings_checks
  (917; 83 declarations: enum 3, fn 80;
  80 scenarios).

Both residual registries are now empty (entry_count
0); residual by kind: fn 0, const 0, struct 0,
enum 0, mod 0, type 0, static 0, trait 0.
selftest +11 body checks (569 total).  ococ overlap
registered only (mini/tui_input/tui_dialog/tui_notty
shapes named in module headers); no replacement.
Only occx/lib/tui/ files changed.

### Attribute-occurrence round one (tui line, 2026-12-25)

Completeness deepening round thirty-nine.  Residual
re-verified at zero first: all 20 transcription residual
registry modules have empty entries, the registry summary
pins hold (25,710 declarations = 12,060 name-present
before + 13,650 body-implemented + 0 residual, snapshots/
assets 1,789), and an independent re-scan under the same
definition (fn/struct/enum/trait/type/const/static/mod at
line start, pub/async/unsafe/const prefixes) recounts
exactly 25,710 over 1,529 .rs files (the two extern fn
lines fall outside the prefix definition).  Next uncensused layer opened: attribute
occurrences, which the declaration scan never counted
(cfg gating, derive trait sets, serde directives, path
redirects, default variants, error/debug formats,
must_use, lint allow/expect, test-harness flavours).
Counting definition: a #[...] or #![...] at line start
after whitespace, plus the four inline variant-field
attributes (two #[from], two #[cfg_attr(..)] in
ui_tree.rs); one comment mention of #[path] in
custom_terminal.rs is excluded; a multi-line attribute
counts once at its head line, whitespace-collapsed.
Census: 11,877 occurrences (139 inner) -- test 4,225,
tokio::test 3,182, cfg 1,786, derive 1,430, path 583,
serde 169, cfg_attr 131, allow 77, default 62, error 51,
inline 42, strum 26, serial 26, expect 20, clap 18,
ignore 10, debug/arg/should_panic 6 each, must_use 5,
repr 3, rustfmt::skip/from/recursion_limit/deny/link 2
each, serial_test::serial/track_caller/command 1 each.
Raw occurrences: test-harness attributes and cfg(test)/
path test-module gates on already-embodied test scenarios
are included with no equivalent deduction, so the
residual is an occurrence remainder, not a claim those
tests are unimplemented.  Production-semantic eligible
occurrences (non-test file, non-harness head, not a pure
test gate) number 2,675.

First chunk embodied: the first 350 production-semantic
occurrences in path order (activation_key_guard.rs
derive .. app_event.rs; derive 227, cfg 69, path 14,
default 10, allow 9, error 5, debug 3, expect 3,
cfg_attr 3, serde 3, must_use 2, rustfmt::skip 2) in
codex_attribute_activation_to_app_event_surface (622
lines), with an executable effect classifier (cfg gate,
cfg_attr gate, derive trait list, serde directives, path
redirect, default variant, error/debug format, must_use,
allow/expect lint, rustfmt skip), a cfg expression
evaluator (all/any/not over bare flags and key = "value"
facts, unknown names false), top-level directive
splitting, and the chunk's ten #[default] variants pinned
in source order (Queued, Relevance, Project, Unknown,
Idle, Conversation, Chooser, Idle, Open,
UserRequested) -- occx previously had no explicit
default constructor for several of these enums.  The
remaining 11,527 occurrences are registered verbatim
(source, line, head, full attribute, target line) in
eight codex_attribute_residual_* modules (each
<= 2000 lines), summarised with live entry-count pins in
codex_attribute_census_registry.  Remaining
production-semantic eligible: 2,325 of 2,675.

Production deviation fixed: Codex_async_question_state
.trim trimmed ASCII space/tab/newline/CR only -- it now
follows Rust str::trim (Unicode White_Space) via
Codex_markdown_table_render.trim_whitespace, matching
both call sites (async-question notification title in
chatwidget/questions.rs and PowerShell stderr in
app/history_ui.rs open_desktop_thread_url), so NBSP /
ideographic-space padding is removed exactly as
upstream.  selftest +2 checks (attribute surface pin,
attribute census pins; 571 total).  ococ overlap
registered only; no replacement.  Only occx/lib/tui/
files changed; not pushed.

### Attribute-occurrence round two (tui line, 2026-12-25)

Completeness deepening round forty.  Next chunk embodied:
the next 700 production-semantic attribute occurrences in
path order after round thirty-nine's first 350
(app_event.rs HistoryLookupResponse derive .. cli.rs
no_daemon arg; derive 431, cfg 63, serde 60, error 27,
default 27, allow 17, cfg_attr 16, strum 16, clap 15,
path 9, arg 6, inline 5, expect 4, debug 2, from 1,
command 1) in codex_attribute_app_event_to_cli_surface
(875 lines), entries moved verbatim out of the
codex_attribute_residual_* registry.  The effect
classifier gained the new heads this chunk introduces --
strum/clap/arg/command directive lists, inline hint,
thiserror from-conversion (plus repr/deny/
recursion_limit/link/track_caller/serial/ignore/
should_panic for later chunks) -- and the chunk pins its
27 #[default] variants in source order (Server ..
Default), the 14 strum to_string canonical ids and 15
serialize aliases (status-line and title items), the 13
clap(skip) and 2 clap(flatten) Cli fields, and the 5 arg
long names (strict-config, ask-for-approval, search,
no-alt-screen, and bare-long no_daemon -> no-daemon).
Attribute residual 11,527 -> 10,827 of 11,877 (1,050
embodied); remaining production-semantic eligible
2,325 -> 1,625 of 2,675.  Census registry pins updated
(embodied/residual by head, residual module counts
1600/1352/1225/1523/1600/1600/1600/327).

Production deviation fixed: Codex_composer submit /
shell-command / slash-accept trimming used OCaml
String.trim (ASCII whitespace only) -- it now follows
Rust str::trim (Unicode White_Space) via
Codex_markdown_table_render.trim_whitespace, matching
chat_composer.rs trim_submission, so NBSP /
ideographic-space padding around a submission is
removed exactly as upstream.  selftest +1 check
(attribute app event cli surface).  ococ overlap
registered only; no replacement.  Only occx/lib/tui/
files changed; not pushed.

### Attribute-occurrence round three (tui line, 2026-12-25)

Completeness deepening round forty-one.  Next chunk
embodied: the next 350 production-semantic attribute
occurrences in path order after round forty's cli.rs
no_daemon arg (cli.rs config_overrides clap skip ..
history_cell/patches.rs PendingGeneratedImages derive;
derive 185, cfg 107, serde 25, path 7, error 7, allow 5,
cfg_attr 5, expect 4, default 2, serial 2, clap 1) in
codex_attribute_cli_to_history_cell_surface (541 lines),
entries moved verbatim out of the
codex_attribute_residual_* registry.  This chunk is the
first to embody #[serial]: the two external-editor tests
(resolve_editor_prefers_visual /
resolve_editor_errors_when_unset) that serial_test runs
one at a time because they mutate VISUAL/EDITOR.  It
also pins its 2 #[default] variants (NotStarted, Typed),
the last Cli clap(skip) field (config_overrides), the 7
path redirects, the 7 thiserror formats, the 5 cfg_attr
allow(dead_code) gates (not(test) x3, debug_assertions
x2), and the serde directive census (skip 6, default 6,
rename_all 10, deny_unknown_fields 9, tag 1, other 1;
rename Rich->standard / Raw->raw; deserialize_with
deserialize_attachments + optional_file_field x2).
Attribute residual 10,827 -> 10,477 of 11,877 (1,400
embodied); remaining production-semantic eligible
1,625 -> 1,275 of 2,675.  Census registry pins updated
(embodied/residual by head, residual module counts
1600/1352/1225/1402/1371/1600/1600/327).  selftest +1
check (attribute cli history cell surface).  ococ
overlap registered only; no replacement.  Only
occx/lib/tui/ files changed; not pushed.

### Attribute-occurrence round four (tui line, 2026-12-25)

Completeness deepening round forty-two.  Next chunk
embodied: the next 700 production-semantic attribute
occurrences in path order after round forty-one's
history_cell/patches.rs PendingGeneratedImages derive
(history_cell/plans.rs StreamingPlanTailCell derive ..
system_sleep.rs macos cfg; derive 340, cfg 205, allow
36, inline 29, serde 25, error 12, path 11, strum 10,
default 8, expect 7, serial 4, recursion_limit 2, deny
2, clap 2, repr 2, link 2, must_use 1, cfg_attr 1,
from 1) in codex_attribute_history_cell_to_system_sleep_surface
(1,012 lines), entries moved verbatim out of the
codex_attribute_residual_* registry.  This chunk is the
first to embody the crate-root inner attributes
(recursion_limit 256 in lib.rs/main.rs and the lib.rs
clippy deny lints), repr(u8)/repr(C), the macOS
framework link directives (CoreGraphics,
SystemConfiguration), and the slash-command strum ids
(serialize_all kebab-case, 5 to_string ids, 8 serialize
aliases); it exhausts the residual error, strum, clap,
from, deny, link and recursion_limit heads.  It also
pins its 8 #[default] variants (AfterMultiline ..
Smooth), the 11 path redirects, the 12 thiserror
formats (last transparent), the single cfg_attr
not(test) allow(dead_code) gate, the 4 serial pet
image-protocol tests, the 2 clap(flatten) Cli fields,
the 6 serde rename pairs, the serde directive census
(default 11, rename_all 6, rename 6,
deny_unknown_fields 5, flatten/alias/tag/
deserialize_with 1 each), and the inline hints (plain
21, never 8).  Attribute residual 10,477 -> 9,777 of
11,877 (2,100 embodied).  Census registry pins updated
(embodied/residual by head, residual module counts
1600/1352/1225/1402/1106/1165/1600/327).

Recount correction (registered separately from
embodiment): production-semantic eligible under the
selection definition (non-test file, non-harness head,
not a pure test gate incl. path to *_tests.rs/tests.rs/
*_test_support.rs) recounts to 2,656, not the round
thirty-nine census figure 2,675 -- a 19 overcount in
the original census, occurrence totals unchanged.
Remaining production-semantic eligible: 556 of 2,656
(2,100 embodied).

Production deviation fixed: Codex_slash.parse_input
trimmed slash-command args with OCaml String.trim
(ASCII whitespace only) -- it now follows Rust
str::trim (Unicode White_Space) via
Codex_markdown_table_render.trim_whitespace, matching
chat_composer.rs try_dispatch_slash_command_with_args /
prepare_inline_args_submission trimmed_rest, so NBSP /
ideographic-space padding around slash args is removed
exactly as upstream.  selftest +1 check (attribute
history cell system sleep surface).  ococ overlap
registered only; no replacement.  Only occx/lib/tui/
files changed; not pushed.

### Attribute-occurrence round five (tui line, 2026-12-25)

Completeness deepening round forty-three.  Next chunk
embodied: 700 attribute occurrences in
codex_attribute_system_sleep_to_wrapping_surface
(1,030 lines), entries moved verbatim out of the
codex_attribute_residual_* registry.  The chunk first
exhausts the production-semantic layer: the remaining
556 production-semantic occurrences in path order after
round forty-two's system_sleep.rs macos cfg
(system_sleep.rs:67 cfg .. wrapping.rs:1420
allow(private_bounds); cfg 251, derive 207, serde 51,
default 15, inline 8, path 8, allow 8, serial 2,
must_use 2, debug 1, repr 1, expect 1, cfg_attr 1), so
remaining production-semantic eligible goes 556 -> 0 of
2,656.  It then opens the next layer, the test-harness /
test-gate occurrences, with its first 144 in path order
(activation_key_guard.rs cfg(test) ..
analytics/plot_tests.rs:400 #[test]; test 78,
tokio::test 41, cfg 13, path 12); the effect classifier
gained the Test_harness effect (kind plus runtime
arguments -- the head's single start_paused tokio test).
The chunk exhausts the residual default, inline,
must_use, debug and repr heads; it also pins its 15
#[default] variants (Enabled .. Narrow, incl. the
discriminant Default = 1), the 20 path redirects (8
production, 12 test-module), the 2 serial
terminal-stderr tests, the single cfg_attr
not(windows) allow(dead_code) gate, repr(u8), the
TaskMention debug format, the 2 bare must_use wrapping
entry points, the 8 plain inline table_detect
classifiers, the serde rename pairs
(preserve_whitespace/max_lines/row_gap) and directive
census (skip_serializing_if 19, default 16,
deserialize_with 12, rename_all 11, remote 9,
deny_unknown_fields 9, untagged 5, tag/rename 3 each,
try_from 2, into/other 1 each -- the ui_tree
remote-derive surface), the 119 harness fn names
(suppresses_activation_until_release_and_bounds_legacy_presses
.. tiny_segments_keep_their_series_color_beside_a_large_day)
and the 13 cfg(test) gates.  Attribute residual
9,777 -> 9,077 of 11,877 (2,800 embodied).  Census
registry pins updated (embodied/residual by head,
residual module counts
1456/1352/1225/1402/1106/1148/1119/269).

Production deviation fixed:
Codex_wrapping_url_surface.is_decorative_marker_token
trimmed with OCaml String.trim (ASCII whitespace only)
-- it now follows Rust str::trim (Unicode White_Space)
via a local Unicode trim over
Codex_bidi_masking.is_whitespace, matching wrapping.rs is_decorative_marker_token, so an
NBSP-padded bullet is a decorative marker rather than
substantive text.  selftest +1 check (attribute system
sleep wrapping surface).  ococ overlap registered only;
no replacement.  Only occx/lib/tui/ files changed; not
pushed.

### Attribute-occurrence round six (tui line, 2026-12-25)

Completeness deepening round forty-four.  Next chunk
embodied: the next 700 test-harness / test-gate
attribute occurrences in path order after round
forty-three's analytics/plot_tests.rs:400 #[test]
(analytics/plot_tests.rs:441 #[test] ..
app/right_click_paste_tests.rs:73 #[tokio::test];
tokio::test 384, test 138, cfg 100, path 61, cfg_attr
13, derive 4) in
codex_attribute_analytics_plot_to_right_click_paste_surface
(898 lines), entries moved verbatim out of the
codex_attribute_residual_* registry.  It pins the 522
harness fn names
(duplicate_message_dates_render_the_full_other_remainder
.. pending_primary_paste_survives_release_but_not_other_input),
the 19 tokio runtime arguments (10 start_paused, 1
multi_thread with worker_threads = 2, 1 current_thread,
7 current_thread with start_paused), the cfg census
(95 cfg(test) of which 18 inner #![cfg(test)], plus
unix / windows / not(windows) / linux and
all(test, not(windows)) platform gates on individual
tests), the 61 path redirects, the 13 cfg_attr(test, ..)
gates (10 derive(serde::Deserialize) and 1
serde(default) on the analytics report_data structs, 2
derive(Clone) on the model_welcome structs) and the 4
derive trait lists on test-local helper enums.
Attribute residual 9,077 -> 8,377 of 11,877 (3,500
embodied).  Census registry pins updated
(embodied/residual by head, residual module counts
756/1352/1225/1402/1106/1148/1119/269).

Production deviation fixed:
Codex_analytics_agent_panels.editor_command fell
through from a blank VISUAL to EDITOR (and trimmed with
OCaml String.trim, ASCII whitespace only) -- it now
follows external_editor.rs resolve_editor_command,
where VISUAL wins by env::var presence only and a
set-but-blank value (blank by Rust str::trim, Unicode
White_Space, via
Codex_markdown_table_render.trim_whitespace) is the
empty-command error, not a fallthrough.  selftest +1
check (attribute analytics plot right click paste
surface; 576 checks ok).  ococ overlap registered only;
no replacement.  Only occx/lib/tui/ files changed; not
pushed.

### Attribute-occurrence round seven (tui line, 2026-12-25)

Completeness deepening round forty-five.  Next chunk
embodied: the next 350 test-harness / test-gate
attribute occurrences in path order after round
forty-four's app/right_click_paste_tests.rs:73
#[tokio::test] (app/right_click_paste_tests.rs:107
#[cfg(not(target_os = "android"))] ..
app/tests/key_chords.rs:1753 #[tokio::test];
tokio::test 218, cfg 73, test 47, path 12) in
codex_attribute_right_click_paste_to_key_chords_surface
(509 lines), entries moved verbatim out of the
codex_attribute_residual_* registry.  It pins the 265
harness fn names
(keyboard_guide_modifier_preserves_pending_right_click_paste
.. pane_direction_without_neighbor_preserves_fresh_typing),
the 6 tokio runtime arguments (all start_paused), the
cfg census (32 cfg(test) of which 17 inner
#![cfg(test)], plus the platform gates this chunk is
rich in: unix 18, target_os linux 6, not(linux) 6,
not(windows) 4 of which 1 inner, macos 2, windows 2,
not(android) 1, all(test, windows) 1, not(unix) 1;
18 inner in total) and the 12 path redirects.
Attribute residual 8,377 -> 8,027 of 11,877 (3,850
embodied).  Census registry pins updated
(embodied/residual by head, residual module counts
406/1352/1225/1402/1106/1148/1119/269).

Production deviation fixed:
Codex_sidebar_document.diff_chunks tested emptiness
with OCaml String.trim (ASCII whitespace only) -- it
now follows sidebar_document/diff.rs cells, where text
empty after Rust str::trim (Unicode White_Space, via
Codex_markdown_table_render.trim_whitespace) is a
single empty chunk, so an NBSP-only or
ideographic-space-only diff is not chunked as content.
selftest +1 check (attribute right click paste key
chords surface; 577 checks ok).  ococ overlap
registered only; no replacement.  Only occx/lib/tui/
files changed; not pushed.

### Attribute-occurrence round eight (tui line, 2026-12-25)

Completeness deepening round forty-six.  Next chunk
embodied: the next 700 test-harness / test-gate
attribute occurrences in path order after round
forty-five's app/tests/key_chords.rs:1753
#[tokio::test] (app/tests/key_chords.rs:1784
#[tokio::test] .. app/thread_events.rs:1659 #[test];
tokio::test 549, path 70, test 44, cfg 24, derive 10,
cfg_attr 1, expect 1, serial_test::serial 1) in
codex_attribute_key_chords_to_thread_events_surface
(937 lines), entries moved verbatim out of the
codex_attribute_residual_* registry.  The chunk
exhausts the first residual module
(activation_key_guard_to_transcript_composer, now
empty and kept so the census table keeps its shape)
and takes the first 294 entries of the
transcript_composer_to_feedback_view module; it also
exhausts the residual expect and serial_test::serial
heads.  It pins the 593 harness fn names
(conversation_only_preserves_vim_commands_and_inactive_shortcuts
.. thread_event_store_rebase_preserves_mcp_startup_notifications;
two harness targets are the continuation line of a
multi-line attribute), the 32 tokio runtime arguments
(26 multi_thread with worker_threads = 2, 5
start_paused, 1 multi_thread with worker_threads = 4),
the cfg census (7 cfg(test) of which 5 inner
#![cfg(test)], plus not(windows) 9, unix 5, target_os
windows 2, target_os linux 1), the 70 path redirects
(the app/tests.rs submodule table in the main), the
single cfg_attr gate (target_os windows ignore, the
clear-ui snapshot test), the 10 derive trait lists on
test-local helper enums and one counting history cell,
the single expect lint (clippy::await_holding_invalid_type
with its reason, the quiet-cloud-recovery test) and
the single fully-qualified serial_test::serial (the
external-editor writable-directory snapshot test).
Attribute residual 8,027 -> 7,327 of 11,877 (4,550
embodied).  Census registry pins updated
(embodied/residual by head, residual module counts
0/1058/1225/1402/1106/1148/1119/269).

Production deviation fixed:
Codex_app_state.plugin_mention_description trimmed
with OCaml String.trim (ASCII whitespace only) -- it
now follows plugin_mentions.rs
plugin_mention_description, where Rust str::trim
(Unicode White_Space, via
Codex_markdown_table_render.trim_whitespace) decides
emptiness, so an NBSP-only short description falls
through to the marketplace name and NBSP /
ideographic-space padding is removed exactly as
upstream.  selftest +1 check (attribute key chords
thread events surface; 578 checks ok).  ococ overlap
registered only; no replacement.  Only occx/lib/tui/
files changed; not pushed.

### Attribute-occurrence round nine (tui line, 2026-12-25)

Completeness deepening round forty-seven.  Next chunk
embodied: the next 700 test-harness / test-gate
attribute occurrences in path order after round
forty-six's app/thread_events.rs:1659 #[test]
(app/thread_events.rs:1689 #[test] ..
bottom_pane/chat_composer/warning_notice.rs:104
#[cfg(test)]; test 444, tokio::test 113, cfg 98,
path 43, derive 2) in
codex_attribute_thread_events_to_warning_notice_surface
(910 lines), entries moved verbatim out of the
codex_attribute_residual_* registry (the
transcript_composer_to_feedback_view module goes
1,058 -> 358).  It pins the 557 harness fn names
(buffered_voice_handoff_retains_only_preexisting_typed_reasoning
.. empty_vim_normal_slash_opens_commands), the 12 tokio
runtime arguments (all start_paused, no multi_thread in
this chunk), the cfg census (80 cfg(test) of which 9
inner #![cfg(test)], plus unix 10, all(test, windows) 4,
windows 3 and all(test, not(windows)) 1), the 43 path
redirects and the 2 derive trait lists on the
thread-title / user-verification scenario enums.
Attribute residual 7,327 -> 6,627 of 11,877 (5,250
embodied).  Census registry pins updated
(embodied/residual by head, residual module counts
0/358/1225/1402/1106/1148/1119/269).

Production deviation fixed:
Codex_feedback_archive.note_submit_reason trimmed with
OCaml String.trim (ASCII whitespace only) -- it now
follows feedback_note_view.rs submit, where Rust
str::trim (Unicode White_Space, via
Codex_markdown_table_render.trim_whitespace) decides
emptiness, so an NBSP-only feedback note omits the
reason and NBSP / ideographic-space padding is removed
exactly as upstream.  selftest +1 check (attribute
thread events warning notice surface; 579 checks ok).
ococ overlap registered only; no replacement.  Only
occx/lib/tui/ files changed; not pushed.

### Attribute-occurrence round ten (tui line, 2026-12-25)

Completeness deepening round forty-eight.  Next chunk
embodied: the next 700 test-harness / test-gate
attribute occurrences in path order after round
forty-seven's
bottom_pane/chat_composer/warning_notice.rs:104
#[cfg(test)]
(bottom_pane/chat_composer/warning_notice.rs:105
#[path = "warning_notice_tests.rs"] ..
bottom_pane/request_user_input/tests/long_question_tests.rs:1
#![cfg(test)]; test 594, cfg 77, path 26,
tokio::test 3) in
codex_attribute_warning_notice_to_long_question_surface
(900 lines), entries moved verbatim out of the
codex_attribute_residual_* registry.  The chunk
exhausts the second residual module
(transcript_composer_to_feedback_view, now empty and
kept so the census table keeps its shape) and takes
the first 342 entries of the
feedback_view_to_copy_export_picker_tests module
(1,225 -> 883).  It pins the 597 harness fn names
(warning_notice_styles ..
halfwidth_sound_marks_are_truncated_and_rendered_at_a_grapheme_boundary),
the single tokio runtime argument (start_paused), the
cfg census (76 cfg(test) of which 2 inner
#![cfg(test)], plus unix 1) and the 26 path redirects
(the warning-notice and chat_composer test tables in
the main, then the bottom_pane view test modules
through the request_user_input render tests).
Attribute residual 6,627 -> 5,927 of 11,877 (5,950
embodied).  Census registry pins updated
(embodied/residual by head, residual module counts
0/0/883/1402/1106/1148/1119/269).

Production deviation fixed:
Codex_terminal_input_launch_directive_prompt_surface
.custom_prompt_submit trimmed only space / tab /
newline / carriage return -- it now follows
custom_prompt_view.rs submit, where Rust str::trim
(Unicode White_Space, via
Codex_markdown_table_render.trim_whitespace) decides
emptiness and the submitted text, so an NBSP-only
custom prompt does not submit and NBSP /
ideographic-space padding is removed exactly as
upstream.  selftest +1 check (attribute warning
notice long question surface; 580 checks ok).  ococ
overlap registered only; no replacement.  Only
occx/lib/tui/ files changed; not pushed.

### Attribute-occurrence round eleven (tui line, 2026-12-25)

Completeness deepening round forty-nine.  Next chunk
embodied: the next 700 test-harness / test-gate
attribute occurrences in path order after round
forty-eight's
bottom_pane/request_user_input/tests/long_question_tests.rs:1
#![cfg(test)]
(bottom_pane/request_user_input/tests/long_question_tests.rs:56
#[test] .. chatwidget/tests/app_server.rs:544
#[tokio::test]; test 374, tokio::test 177, cfg 70,
cfg_attr 45, path 31, derive 3) in
codex_attribute_long_question_to_app_server_surface
(950 lines), entries moved verbatim out of the
codex_attribute_residual_* registry (the
feedback_view_to_copy_export_picker_tests module goes
883 -> 183).  It pins the 551 harness fn names
(long_question_can_be_read_and_answered_in_a_short_terminal
.. safety_buffering_retry_confirmation_closes_when_response_starts),
the 16 tokio runtime arguments (all start_paused), the
cfg census (65 cfg(test) of which 5 inner
#![cfg(test)], plus target_os linux 3, not(windows) 1
and windows 1), the 31 path redirects, the 45 cfg_attr
gates (all test-gated ts_rs TypeScript exports for the
status-line accent and statusline_state shapes, 22
deriving ts_rs::TS with an export_to .d.ts) and the 3
derive trait lists (all Debug, on test-local history
cells).  Attribute residual 5,927 -> 5,227 of 11,877
(6,650 embodied).  Census registry pins updated
(embodied/residual by head, residual module counts
0/0/183/1402/1106/1148/1119/269).

Production deviation fixed:
Codex_onboarding_auth_trust.provider_input_value
trimmed with OCaml String.trim (ASCII whitespace only)
-- it now follows onboarding/provider_setup.rs
ProviderInput::value, where Rust str::trim (Unicode
White_Space, via
Codex_markdown_table_render.trim_whitespace) decides
emptiness, so an NBSP-only provider value returns None
and NBSP / ideographic-space padding is removed
exactly as upstream.  selftest +1 check (attribute
long question app server surface; 581 checks ok).
ococ overlap registered only; no replacement.  Only
occx/lib/tui/ files changed; not pushed.

### Attribute-occurrence round twelve (tui line, 2026-12-25)

Completeness deepening round fifty.  Next chunk
embodied: the next 700 test-harness / test-gate
attribute occurrences in path order after round
forty-nine's chatwidget/tests/app_server.rs:544
#[tokio::test]
(chatwidget/tests/app_server.rs:587 #[tokio::test] ..
chatwidget/tests/questions_tests.rs:1625
#[tokio::test]; tokio::test 658, cfg 30, test 9,
track_caller 1, serial 1, derive 1) in
codex_attribute_app_server_to_questions_surface
(910 lines), entries moved verbatim out of the
codex_attribute_residual_* registry (the
feedback_view_to_copy_export_picker_tests module goes
183 -> 0, exhausted, and the
copy_export_picker_tests_to_daybreak module goes
1402 -> 885).  It pins the 667 harness fn names
(safety_buffering_without_retry_shows_short_app_message
.. question_next_waits_for_a_new_frame_even_when_the_footer_is_clipped),
the 3 tokio runtime arguments (one start_paused, two
multi_thread), the cfg census (2 inner #![cfg(test)]
file gates plus the Windows permission-test gates:
target_os = "windows" 26, not(target_os = "windows")
2), the single #[track_caller] helpers assertion, the
single keyless #[serial] Windows degraded-sandbox
snapshot, and the single derive trait list (Debug, on
the questions_tests Path enum).  Attribute residual
5,227 -> 4,527 of 11,877 (7,350 embodied).  Census
registry pins updated (embodied/residual by head,
residual module counts 0/0/0/885/1106/1148/1119/269;
the residual track_caller head is exhausted).

Production deviation fixed:
Codex_dispatch_surfaces Rename_thread panel Enter
trimmed with OCaml String.trim (ASCII whitespace
only) -- it now follows chatwidget.rs
normalize_thread_name, where Rust str::trim (Unicode
White_Space, via
Codex_markdown_table_render.trim_whitespace) decides
emptiness, so an NBSP-only thread name stays in the
panel instead of renaming, and NBSP / ideographic-space
padding is removed exactly as upstream.  selftest +1
check (attribute app server questions surface; 582
checks ok).  ococ overlap registered only; no
replacement.  Only occx/lib/tui/ files changed; not
pushed.

### Attribute-occurrence round thirteen (tui line, 2026-12-25)

Completeness deepening round fifty-one.  Next chunk
embodied: the next 700 test-harness / test-gate
attribute occurrences in path order after round
fifty's chatwidget/tests/questions_tests.rs:1625
#[tokio::test]
(chatwidget/tests/questions_tests.rs:1655
#[tokio::test] .. clipboard_copy/worker.rs:580
#[cfg(test)]; tokio::test 575, path 44, cfg 32, test
29, serial 16, derive 2, cfg_attr 1, ignore 1) in
codex_attribute_questions_to_clipboard_worker_surface
(934 lines), entries moved verbatim out of the
codex_attribute_residual_* registry (the
copy_export_picker_tests_to_daybreak module goes
885 -> 185).  It pins the 604 harness fn names
(question_footer_tracks_streaming_plan_delivery ..
screen_forwards_one_complete_osc52_across_bounded_passthrough_strings),
the single tokio runtime argument (multi_thread, the
pending-steer local-image test), the cfg census (30
cfg(test) of which 2 inner #![cfg(test)], plus the
Windows serial_test-import gate and the linux/openbsd
native-clipboard gate), the 44 path redirects (the
chatwidget/tests.rs submodule table in the main,
ending at the clipboard worker test-support module),
the 16 keyless #[serial] tests, the 2 derive trait
lists, the single cfg_attr windows-ignore gate and
the single ignore reason (the X11 clipboard test).
Attribute residual 4,527 -> 3,827 of 11,877 (8,050
embodied).  Census registry pins updated
(embodied/residual by head, residual module counts
0/0/0/185/1106/1148/1119/269).

Production deviation fixed:
Codex_app_server_session_surface.workspace_display
trimmed with OCaml String.trim (ASCII whitespace
only) -- it now follows app_server_session.rs
workspace_display, where Rust str::trim (Unicode
White_Space, via
Codex_markdown_table_render.trim_whitespace) decides
emptiness, so an NBSP-only workspace name falls
through to the routing account id and NBSP /
ideographic-space padding is removed exactly as
upstream.  selftest +1 check (attribute questions
clipboard worker surface; 583 checks ok).  ococ
overlap registered only; no replacement.  Only
occx/lib/tui/ files changed; not pushed.

### Attribute-occurrence round fourteen (tui line, 2026-12-25)

Completeness deepening round fifty-two.  Next chunk
embodied: the next 700 test-harness / test-gate
attribute occurrences in path order after round
fifty-one's clipboard_copy/worker.rs:580 #[cfg(test)]
(clipboard_copy/worker.rs:581 #[path] ..
ide_context/ipc.rs:1081 #[test]; test 473, cfg 114,
tokio::test 66, path 45, cfg_attr 2) in
codex_attribute_clipboard_worker_to_ide_context_surface
(909 lines), entries moved verbatim out of the
codex_attribute_residual_* registry.  The chunk
exhausts the copy_export_picker_tests_to_daybreak
residual module (185 -> 0, kept empty so the census
table keeps its shape) and takes the first 515 entries
of the daybreak_to_markdown_render module (1,106 ->
591).  It pins the 539 harness fn names
(test_tuis_paste_their_own_clipboard_and_primary_selections
.. fetch_ide_context_does_not_fall_back_after_primary_timeout),
the 7 tokio runtime arguments (five start_paused, two
multi_thread with two worker threads), the cfg census
(91 cfg(test) of which 13 inner #![cfg(test)], plus
unix 13, windows 4, all(test, unix) 2 and the android /
linux-gnu / linux-macos platform gates), the 45 path
redirects (the clipboard, dot, exec-cell,
external-agent-config and history-cell test-module
tables) and the 2 cfg_attr gates (the test-gated ts_rs
TypeScript export for the history render mode and the
windows-ignore session-header snapshot).  Attribute
residual 3,827 -> 3,127 of 11,877 (8,750 embodied).
Census registry pins updated (embodied/residual by
head, residual module counts 0/0/0/0/591/1148/1119/269).

Production deviation fixed:
Codex_composer_reconnect_mentions_surface
.optional_skill_description trimmed with OCaml
String.trim (ASCII whitespace only) -- it now follows
mentions_v2/search_catalog.rs
optional_skill_description, where Rust str::trim
(Unicode White_Space, via
Codex_markdown_table_render.trim_whitespace) decides
emptiness, so an NBSP-only skill description returns
None and NBSP / ideographic-space padding is removed
exactly as upstream.  selftest +1 check (attribute
clipboard worker ide context surface; 584 checks ok).
ococ overlap registered only; no replacement.  Only
occx/lib/tui/ files changed; not pushed.

### Attribute-occurrence round fifteen (tui line, 2026-12-25)

Completeness deepening round fifty-three.  Next chunk
embodied: the next 700 test-harness / test-gate
attribute occurrences in path order after round
fifty-two's ide_context/ipc.rs:1081 #[test]
(ide_context/ipc.rs:1105 #[test] ..
markdown_render_tests.rs:1397 #[test]; test 523, cfg 92,
tokio::test 48, path 36, cfg_attr 1) in
codex_attribute_ide_context_to_markdown_render_surface
(893 lines), entries moved verbatim out of the
codex_attribute_residual_* registry.  The chunk
exhausts the daybreak_to_markdown_render residual module
(591 -> 0, kept empty so the census table keeps its
shape) and takes the first 109 entries of the
markdown_render_to_table_detect module (1,148 -> 1,039).
It pins the 571 harness fn names
(fetch_ide_context_does_not_fall_back_after_primary_protocol_error
.. file_link_preserves_the_label_and_formats_the_target_location),
the single tokio runtime argument (start_paused), the
cfg census (83 cfg(test) of which 6 inner #![cfg(test)],
plus windows 4, unix 3 and the linux / linux-macos
platform gates), the 36 path redirects (the ide-context,
image, inline-visualization, keymap and markdown
test-module tables) and the single cfg_attr gate (the
test-gated Clone derive on the runtime keymap data).
Attribute residual 3,127 -> 2,427 of 11,877 (9,450
embodied).  Census registry pins updated
(embodied/residual by head, residual module counts
0/0/0/0/0/1039/1119/269).

Production deviation fixed:
Codex_welcome_provider_recap_resume_backtrack_surface
.recent_exchanges trimmed with OCaml String.trim (ASCII
whitespace only) -- it now follows app/recap_history.rs
recent_exchanges, where Rust str::trim (Unicode
White_Space, via
Codex_markdown_table_render.trim_whitespace) decides
emptiness and the kept content, so an NBSP-only cell is
skipped and NBSP / ideographic-space padding is removed
exactly as upstream.  selftest +1 check (attribute ide
context markdown render surface; 585 checks ok).  ococ
overlap registered only; no replacement.  Only
occx/lib/tui/ files changed; not pushed.

### Attribute-occurrence round sixteen (tui line, 2026-12-25)

Completeness deepening round fifty-four.  Next chunk
embodied: the next 700 test-harness / test-gate
attribute occurrences in path order after round
fifty-three's markdown_render_tests.rs:1397 #[test]
(markdown_render_tests.rs:1423 #[test] ..
startup_draft_tests.rs:700 #[tokio::test]; test 366,
tokio::test 169, cfg 124, path 39, derive 1,
cfg_attr 1) in
codex_attribute_markdown_render_to_startup_draft_surface
(913 lines), entries moved verbatim out of the
codex_attribute_residual_* registry (the
markdown_render_to_table_detect module goes
1,039 -> 339).  It pins the 535 harness fn names
(file_link_keeps_absolute_paths_outside_cwd ..
startup_draft_does_not_turn_a_standalone_enter_into_a_newline_at_handoff),
the 13 tokio runtime arguments (eight start_paused,
five multi_thread with two worker threads), the cfg
census (121 cfg(test) of which 16 inner #![cfg(test)],
plus unix 2 and the all(test, target_os = "macos")
gate), the 39 path redirects (the named-session,
onboarding, pets, recap, resume-picker, session,
sidebar and startup-draft test-module tables), the
single derive trait list (Debug, on the pager-overlay
transcript TestCell) and the single cfg_attr gate
(the test-gated Debug/PartialEq derive on the
resume-picker Row).  Attribute residual
2,427 -> 1,727 of 11,877 (10,150 embodied).  Census
registry pins updated (embodied/residual by head,
residual module counts 0/0/0/0/0/339/1119/269).

Production deviation fixed:
Codex_pets_status_agents_dots_surface
.compose_model_display trimmed the reasoning-summaries
value with OCaml String.trim (ASCII whitespace only)
-- it now follows status/helpers.rs
compose_model_display, where Rust str::trim (Unicode
White_Space, via
Codex_markdown_table_render.trim_whitespace) decides
the none/off and emptiness checks, so an NBSP-only
summaries value is dropped and NBSP / ideographic-space
padding around none yields summaries off exactly as
upstream.  selftest +1 check (attribute markdown
render startup draft surface; 614 checks ok).  ococ
overlap registered only; no replacement.  Only
occx/lib/tui/ files changed; not pushed.

### Attribute-occurrence round seventeen (tui line, 2026-12-25)

Completeness deepening round fifty-five.  Next chunk
embodied: the next 700 test-harness / test-gate
attribute occurrences in path order after round
fifty-four's startup_draft_tests.rs:700 #[tokio::test]
(startup_draft_tests.rs:730 #[test] ..
transcript_view/copy_mode_tests.rs:27 #[test]; test
432, tokio::test 88, cfg 125, path 52, derive 1,
serial 1, cfg_attr 1) in
codex_attribute_startup_draft_to_copy_mode_surface
(934 lines), entries moved verbatim out of the
codex_attribute_residual_* registry.  The chunk
exhausts the markdown_render_to_table_detect residual
module (339 -> 0, kept empty so the census table keeps
its shape) and takes the first 361 entries of the
table_detect_to_ui_tree_tests module (1,119 -> 758).
It pins the 520 harness fn names
(startup_draft_allows_local_editor_shortcuts_without_startup_actions
.. navigate_copy_resize_and_exit), the 13 tokio
runtime arguments (all start_paused), the cfg census
(111 cfg(test) of which 16 inner #![cfg(test)], plus
unix 10, all(test, unix) 3 and the windows AltGr
gate), the 52 path redirects (the startup, status,
statusline, streaming, style, summary-shimmer,
system-sleep, task-mentions, terminal-capabilities,
theme-picker, thread, tool-output, tooltips and
transcript-view test-module tables, ending at the
copy-mode tests), the single keyless #[serial] (the
WezTerm ambient-pet kitty-graphics image test), the
single derive trait list (Debug, on the
statusline-provider discovery-tests Call enum) and
the single cfg_attr gate (the test-gated
allow(dead_code) on the terminal-probe imp module).
Attribute residual 1,727 -> 1,027 of 11,877 (10,850
embodied).  Census registry pins updated
(embodied/residual by head, residual module counts
0/0/0/0/0/0/758/269; the residual serial head is
exhausted).

Production deviation fixed:
Codex_analytics_dashboard_summary_surface.summary_lines
trimmed the identity display name and username with
OCaml String.trim (ASCII whitespace only) -- it now
follows analytics/summary_panel.rs summary_lines,
where Rust str::trim (Unicode White_Space, via
Codex_markdown_table_render.trim_whitespace) decides
the non-blank filter and the rendered text, so an
NBSP-only identity name is dropped and NBSP /
ideographic-space padding around a username is
removed exactly as upstream.  selftest +1 check
(attribute startup draft copy mode surface; 615
checks ok).  ococ overlap registered only; no
replacement.  Only occx/lib/tui/ files changed; not
pushed.

### Attribute-occurrence round eighteen (tui line, 2026-12-25)

Completeness deepening round fifty-six.  Next chunk
embodied: the next 700 test-harness / test-gate
attribute occurrences in path order after round
fifty-five's transcript_view/copy_mode_tests.rs:27
#[test] (transcript_view/copy_mode_tests.rs:130 #[test]
.. ui_tree_tests.rs:1 #![cfg(test)]; test 432,
tokio::test 64, cfg 88, path 45, cfg_attr 40, derive 15,
should_panic 6, ignore 5, serde 5) in
codex_attribute_copy_mode_to_ui_tree_surface (1,008
lines), entries moved verbatim out of the
codex_attribute_residual_* registry (the
table_detect_to_ui_tree_tests module goes 758 -> 58).
It pins the 496 harness fn names
(copy_reveals_offscreen_block_with_context ..
styled_clamp_preserves_whole_graphemes_and_marker_style),
the 36 tokio runtime arguments (22 current_thread, ten
current_thread with start_paused, four plain
start_paused), the cfg census (71 cfg(test) of which 12
inner #![cfg(test)], plus unix 6, not(windows) 4,
all(test, unix) 3 and the macos / not-windows / windows
test gates), the 45 path redirects (the transcript-view,
tui and ui_tree test-module tables, ending at the
ui_tree visual-fixture tests), the 40 cfg_attr gates
(all test-gated ts_rs TypeScript export directives on
the ui_tree types), the 15 derive trait lists, the six
should_panic expectations, the five ignore gates and
the five serde directives on the visual-fixture
CellStyle.  Attribute residual 1,027 -> 327 of 11,877
(11,550 embodied).  Census registry pins updated
(embodied/residual by head, residual module counts
0/0/0/0/0/0/58/269; the residual cfg_attr, serde and
should_panic heads are exhausted).

Production deviation fixed:
Codex_copy_mode_surface.targets_of_cells and
block_targets decided copy-target emptiness with OCaml
String.trim (ASCII whitespace only) -- they now follow
transcript_view/copy_mode.rs, where Rust str::trim
(Unicode White_Space, via
Codex_markdown_table_render.trim_whitespace) decides
emptiness, so an NBSP-only user message or response
yields no copy target and an NBSP-only blockquote
payload is skipped exactly as upstream.  selftest +1
check (attribute copy mode ui tree surface; 616 checks
ok).  ococ overlap registered only; no replacement.
Only occx/lib/tui/ files changed; not pushed.

### Attribute-occurrence round nineteen (tui line, 2026-12-25)

Completeness deepening round fifty-seven.  Final chunk
embodied: the last 327 test-harness / test-gate
attribute occurrences in path order after round
fifty-six's ui_tree_tests.rs:1 #![cfg(test)]
(ui_tree_tests.rs:14 #[test] .. tests/test_backend.rs:1
#[path]; test 242, tokio::test 29, cfg 31, path 18,
ignore 4, allow 2, derive 1) in
codex_attribute_ui_tree_to_test_backend_surface (558
lines), entries moved verbatim out of the
codex_attribute_residual_* registry.  The chunk
exhausts both remaining residual modules
(table_detect_to_ui_tree_tests 58 -> 0 and
ui_tree_tests_to_test_backend 269 -> 0, both kept
empty so the census table keeps its shape), so the
attribute-occurrence residual clears to zero.
It pins the 271 harness fn names
(ui_extensions_reference_matches_renderer ..
picker_side_worktree_fork_and_cd_run_on_the_production_stack),
the 19 tokio runtime arguments (all multi_thread with
two worker threads, the integration-suite runtime; ten
bare tokio::test), the cfg census (16 cfg(test) of
which four inner #![cfg(test)], plus unix 11,
not(unix), the two macos gates and the linux
job-control gate), the 18 path redirects (the
unarchive, updates-cache, user-prompt,
windows-sandbox, workspace-messages, worktree-startup
and wrapping test modules, the nine focus-palette
suite modules and the live-palette idle-escape tests,
ending at the test-backend inner module), the four
ignore gates (the tmux resize-reflow smoke tests), the
two inner clippy::expect_used allow lints on the
integration test binaries and the single derive trait
list (Clone, Copy, Debug, PartialEq, Eq on the
statusline-provider Setup enum).  Attribute residual
327 -> 0 of 11,877 (11,877 embodied).  Census registry
pins updated (embodied/residual by head, residual
module counts all zero; the residual test, tokio::test,
cfg, path, ignore, allow and derive heads are
exhausted).

Production deviation fixed:
Codex_update_prompt_surface.parse_version trimmed the
version string with OCaml String.trim (ASCII
whitespace only) -- it now follows update_versions.rs
parse_version, where Rust str::trim (Unicode
White_Space, via
Codex_markdown_table_render.trim_whitespace) decides,
so an NBSP / ideographic-space padded version parses
and can show the update prompt exactly as upstream.
selftest +1 check (attribute ui tree test backend
surface; 617 checks ok).  ococ overlap registered
only; no replacement.  Only occx/lib/tui/ files
changed; not pushed.

### Key-code occurrence round one (tui line, 2026-12-25)

Completeness deepening round fifty-eight.  The
attribute-occurrence residual cleared to zero in round
fifty-seven, so this round opens the next census layer:
key-event branch occurrences.  Definition: every
named-variant occurrence of crossterm KeyCode (regex
(?<![A-Za-z0-9_])KeyCode::([A-Za-z]+); ModifierKeyCode::
and glob imports KeyCode::* excluded) in .rs files under
upstream codex-rs/tui (src + tests) at 52baeae, ordered
by path, then line, then column: 7,416 occurrences in
399 files across 24 variants (Char 2,893, Enter 1,357,
Esc 837, Down 352, Tab 323, Up 323, F 287, Left 208,
Right 203, Backspace 137, Home 91, End 90, PageDown 86,
BackTab 66, PageUp 62, Delete 42, Insert 23, Modifier
19, Null 12, CapsLock/Menu/PrintScreen/ScrollLock/Pause
1 each).  First chunk embodied: the first 700
(src/activation_key_guard_tests.rs:8 KeyCode::Enter ..
src/app/dots/reader_tests.rs:2031 KeyCode::Char('u');
Char 268, Enter 103, Esc 93, Tab 42, Down 42, Right 23,
F 23, BackTab 20, Left 18, Home 15, End 12, Up 12,
PageDown 12, Backspace 10, PageUp 5, Delete 1, Modifier
1) across 39 files in
codex_key_code_activation_to_dots_reader_surface (926
lines), each entry carrying source, line, variant,
parenthesised argument and trimmed source line, with a
semantic category classifier (character/confirm/cancel/
navigation/editing/focus/function/modifier/system/
placeholder) and a mapping onto Codex_key.code.
codex_key_code_census_registry pins the per-variant
ledger: embodied 700, residual 6,716 of 7,416 (next
occurrence src/app/dots/reader_tests.rs:2034
KeyCode::Char(ch)); no cross-track sums.

Gap found and fixed by opening the census: Null,
Modifier, CapsLock, Menu, PrintScreen, ScrollLock and
Pause (36 upstream occurrences: Null is the placeholder
key synthesised for restricted/reconnect input, Modifier
drives the app.rs modifier-only ignore and the shortcut
overlay keyboard caps, the rest are overlay caps) had no
variant in Codex_key.code at all; all seven are now
modelled there.

Production deviation fixed:
Codex_async_question_picker_usage_surface
.advance_or_submit trimmed freeform draft text and choice
labels with OCaml String.trim (ASCII whitespace only) --
it now follows bottom_pane/async_questions/state.rs
advance_or_submit, where Rust str::trim (Unicode
White_Space, via
Codex_markdown_table_render.trim_whitespace) decides, so
NBSP / ideographic-space padding around an answer is
removed in the submitted reply exactly as upstream.
selftest +2 checks (key code activation dots reader
surface; key code census registry pins; 619 checks ok).
ococ overlap registered only; no replacement.  Only
occx/lib/tui/ files changed; not pushed.

### Key-code occurrence round two (tui line, 2026-12-25)

Completeness deepening round fifty-nine.  Next chunk
embodied: occurrences 701..1,400 of the key-event
branch census in path-component order
(src/app/dots/reader_tests.rs:2034 KeyCode::Char(ch)
.. src/app/tests/background_exit_tests.rs:822
KeyCode::Char('x'); Char 231, Esc 128, Enter 123,
Left 31, Tab 31, F 31, Right 20, Down 19, Up 18,
End 15, Home 13, PageUp 9, Backspace 8, PageDown 8,
Insert 5, BackTab 5, Delete 3, Null 1, Modifier 1)
across 47 files in
codex_key_code_dots_reader_to_background_exit_surface
(819 lines), each entry carrying source, line, variant,
parenthesised argument and trimmed source line, reusing
the round fifty-eight semantic category classifier and
Codex_key.code mapping.  Census registry pins updated:
embodied 1,400, residual 6,016 of 7,416 (85 embodied
files; next occurrence
src/app/tests/background_task_defaults_tests.rs:1246
KeyCode::Up); no cross-track sums.

Production deviation fixed:
Codex_bottom_async_questions_verification_surface
.other_label trimmed the saved draft with OCaml
String.trim (ASCII whitespace only) -- it now follows
bottom_pane/async_questions/input.rs other_label, where
Rust str::trim (Unicode White_Space, via
Codex_markdown_table_render.trim_whitespace) decides,
so an NBSP-only draft falls back to the placeholder and
ideographic-space padding is removed from the Other
label exactly as upstream.  Working spinner and
approval overlay semantics untouched.  selftest +1
check (key code dots reader background exit surface;
620 checks ok).  ococ overlap registered only; no
replacement.  Only occx/lib/tui/ files changed; not
pushed.

### Key-code occurrence round three (tui line, 2026-12-26)

Completeness deepening round sixty.  Next chunk
embodied: occurrences 1,401..2,100 of the key-event
branch census in path-component order
(src/app/tests/background_task_defaults_tests.rs:1246
KeyCode::Up .. src/app/tests.rs:4419
KeyCode::Char('x'); Char 243, Enter 182, Esc 117,
Tab 25, F 25, Up 19, Left 17, Down 15, Right 14,
Home 10, Backspace 10, End 7, PageUp 6, PageDown 4,
Modifier 2, BackTab 2, Delete 2) across 48 files in
codex_key_code_background_task_app_tests_surface
(833 lines), each entry carrying source, line, variant,
parenthesised argument and trimmed source line, reusing
the round fifty-eight semantic category classifier and
Codex_key.code mapping.  Census registry pins updated:
embodied 2,100, residual 5,316 of 7,416 (133 embodied
files; next occurrence src/app/tests.rs:4425
KeyCode::Char('-')); no cross-track sums.

Production deviations fixed:
Codex_async_questions_layout_selection_turn_end_surface
.save_visible_choice and .classify_saved_draft tested
blankness with OCaml String.trim (ASCII whitespace
only) -- both now follow
bottom_pane/async_questions/mod.rs (save_visible_choice
line 284, save_current_draft line 262), where Rust
str::trim (Unicode White_Space, via
Codex_markdown_table_render.trim_whitespace) decides,
so an NBSP-only option label is not saved as a choice
and an ideographic-space-only draft classifies Empty
exactly as upstream.  selftest +1 check (key code
background task app tests surface; 621 checks ok).
ococ overlap
registered only; no replacement.  Only occx/lib/tui/
files changed; not pushed.

### Key-code occurrence round four (tui line, 2026-12-26)

Completeness deepening round sixty-one.  Next chunk
embodied: occurrences 2,101..2,800 of the key-event
branch census in path-component order
(src/app/tests.rs:4425 KeyCode::Char('-') ..
src/bottom_pane/chat_composer/slash_input.rs:843
KeyCode::Tab; Char 278, Enter 102, Esc 67, Tab 64,
Down 31, Left 30, Up 30, F 25, Backspace 18, Right 17,
End 8, Insert 6, PageDown 6, Null 5, Delete 5,
PageUp 3, Home 2, BackTab 2, Modifier 1) across 41
files in codex_key_code_app_tests_to_slash_input_surface
(823 lines), each entry carrying source, line, variant,
parenthesised argument and trimmed source line, reusing
the round fifty-eight semantic category classifier and
Codex_key.code mapping.  Census registry pins updated:
embodied 2,800, residual 4,616 of 7,416 (173 embodied
files; next occurrence
src/bottom_pane/chat_composer/slash_input.rs:855
KeyCode::Tab); no cross-track sums.

Production deviation fixed:
Codex_async_questions_layout_selection_turn_end_surface
.split_option_text trimmed the option label and detail
lines with OCaml String.trim (ASCII whitespace only) and
dropped empty detail lines -- it now follows
turn_end_questions.rs parse_body (lines 260-265),
text.trim_end().split_once('\n'), label.trim() and
detail.lines().map(str::trim).join(" "), where Rust
str::trim (Unicode White_Space, via
Codex_markdown_table_render.trim_whitespace /
trim_end_whitespace) decides, so NBSP / ideographic-space
padding is removed from label and detail and a blank
detail line survives the join as an extra space exactly
as upstream.  Working spinner and approval overlay
semantics untouched.  selftest +1 check (key code app
tests slash input surface; 622 checks ok).  ococ overlap
registered only; no replacement.  Only occx/lib/tui/
files changed; not pushed.

### Key-code occurrence round five (tui line, 2026-12-26)

Completeness deepening round sixty-two.  Next chunk
embodied: occurrences 2,801..3,500 of the key-event
branch census in path-component order
(src/bottom_pane/chat_composer/slash_input.rs:855
KeyCode::Tab ..
src/bottom_pane/mcp_server_elicitation.rs:2307
KeyCode::Char('3'); Char 286, Enter 150, Esc 86,
Tab 42, Backspace 34, Up 22, Down 19, F 14, Left 10,
Delete 10, PageDown 9, Home 5, PageUp 5, Right 4,
End 3, Null 1) across 23 files in
codex_key_code_slash_input_to_mcp_elicitation_surface
(841 lines), each entry carrying source, line, variant,
parenthesised argument and trimmed source line, reusing
the round fifty-eight semantic category classifier and
Codex_key.code mapping.  Census registry pins updated:
embodied 3,500, residual 3,916 of 7,416 (195 embodied
files; next occurrence
src/bottom_pane/mcp_server_elicitation.rs:2311
KeyCode::Char('n')); no cross-track sums.

Production deviations fixed, all in
Codex_async_questions_layout_selection_turn_end_surface
against turn_end_questions.rs (Rust Unicode White_Space
trim / trim_start / trim_end and char-count columns, via
Codex_markdown_table_render trim helpers):
container_name trimmed the attribute suffix on both ends
with OCaml String.trim, accepting ":::other {x} " and
rejecting an NBSP before the attributes -- upstream is
suffix.trim_start() only; content_indent / check_indent
skipped only ASCII space/tab and counted indent bytes,
so NBSP padding mis-measured the content column and an
NBSP-only continuation line was not skipped as blank;
parse_body_valid tested prompt / label blankness with
ASCII trim, so an NBSP-only prompt or ideographic-space
label passed.  selftest +1 check (key code slash input
mcp elicitation surface; 623 checks ok).  ococ overlap
registered only; no replacement.  Only occx/lib/tui/
files changed; not pushed.

### Key-code occurrence round six (tui line, 2026-12-26)

Completeness deepening round sixty-three.  Next chunk
embodied: occurrences 3,501..4,200 of the key-event
branch census in path-component order
(src/bottom_pane/mcp_server_elicitation.rs:2311
KeyCode::Char('n') ..
src/chatwidget/tests/app_server.rs:1533 KeyCode::Right;
Char 323, Esc 73, Enter 65, F 35, Backspace 29, Tab 29,
Down 26, Left 17, PageDown 17, Modifier 14, Right 13,
Up 11, End 11, Delete 9, Home 8, Insert 5, PageUp 5,
Null 3, BackTab 2, CapsLock/Menu/PrintScreen/ScrollLock/
Pause 1 each) across 52 files in
codex_key_code_mcp_elicitation_to_app_server_tests_surface
(836 lines), each entry carrying source, line, variant,
parenthesised argument and trimmed source line, reusing
the round fifty-eight semantic category classifier and
Codex_key.code mapping.  This chunk exhausts the
Modifier (19/19), CapsLock, Menu, PrintScreen,
ScrollLock and Pause heads.  Census registry pins
updated: embodied 4,200, residual 3,216 of 7,416 (246
embodied files; next occurrence
src/chatwidget/tests/app_server.rs:1540 KeyCode::Esc);
no cross-track sums; key-code sequence kept separate
from the cleared attribute sequence.

Production deviation fixed:
Codex_cloud_ide_permissions_plan_readonly_surface
.plan_implementation_items tested approved-plan
blankness with OCaml String.trim (ASCII whitespace
only) -- it now follows chatwidget/plan_implementation.rs
line 51, where Rust str::trim (Unicode White_Space, via
Codex_markdown_table_render.trim_whitespace) decides, so
an NBSP-only or ideographic-space-only plan keeps the
clear-context item disabled with the no-approved-plan
reason, while an NBSP-padded real plan still enables it
exactly as upstream.  Working spinner, approval overlay
and bottom-pane semantics untouched.  selftest +1 check
(key code mcp elicitation app server tests surface; 624
checks ok).  ococ overlap registered only; no
replacement.  Only occx/lib/tui/ files changed; not
pushed.

### Key-code occurrence round seven (tui line, 2026-12-26)

Completeness deepening round sixty-four.  Next chunk
embodied: occurrences 4,201..4,900 of the key-event
branch census in path-component order
(src/chatwidget/tests/app_server.rs:1540 KeyCode::Esc ..
src/chatwidget/tests/review_mode.rs:304 KeyCode::Esc;
Enter 232, Char 114, Up 87, Esc 83, Down 68, F 40,
Tab 33, Right 15, Left 14, BackTab 5, Backspace 3,
End 2, PageDown 2, Null 1, Delete 1) across 30 files in
codex_key_code_app_server_to_review_mode_tests_surface
(819 lines), each entry carrying source, line, variant,
parenthesised argument and trimmed source line, reusing
the round fifty-eight semantic category classifier and
Codex_key.code mapping.  Census registry pins updated:
embodied 4,900, residual 2,516 of 7,416 (275 embodied
files; next occurrence
src/chatwidget/tests/review_mode.rs:505 KeyCode::Enter);
no cross-track sums; key-code sequence kept separate
from the cleared attribute sequence.

Production deviation fixed:
Codex_exit_attachment_rename_tips_chooser_surface
.is_final_answer tested agent-message blankness with
OCaml String.trim (ASCII whitespace only) -- it now
follows app/turn_tips.rs line 51, where Rust str::trim
(Unicode White_Space, via
Codex_markdown_table_render.trim_whitespace) decides, so
an NBSP-only or ideographic-space-only final answer no
longer counts as a final answer for completion tips,
while an NBSP-padded real answer still counts in both
accepted phases and a commentary-phase answer never
does.  Working spinner, approval overlay and
bottom-pane semantics untouched.  selftest +1 check
(key code app server review mode tests surface; 625
checks ok).  ococ overlap registered only; no
replacement.  Only occx/lib/tui/ files changed; not
pushed.

### Key-code occurrence round eight (tui line, 2026-12-26)

Completeness deepening round sixty-five.  Next chunk
embodied: occurrences 4,901..5,600 of the key-event
branch census in path-component order
(src/chatwidget/tests/review_mode.rs:505 KeyCode::Enter ..
src/keymap/chords_tests.rs:514 KeyCode::Home;
Char 252, Enter 192, Esc 75, Down 46, Up 39, F 20,
Right 19, Tab 17, BackTab 8, Left 8, Home 6, Insert 5,
Backspace 4, End 3, PageDown 2, PageUp 2, Delete 1,
Null 1) across 34 files in
codex_key_code_review_mode_to_keymap_chords_surface
(822 lines), each entry carrying source, line, variant,
parenthesised argument and trimmed source line, reusing
the round fifty-eight semantic category classifier and
Codex_key.code mapping.  This chunk exhausts the Null
head (12/12).  Census registry pins updated:
embodied 5,600, residual 1,816 of 7,416 (308 embodied
files; next occurrence
src/keymap/chords_tests.rs:541 KeyCode::Char('x'));
no cross-track sums; key-code sequence kept separate
from the cleared attribute sequence.

Production deviation fixed:
Codex_git_goal_status_format_surface
.materialize_goal_draft tested goal-objective blankness
and trimmed the expanded objective with OCaml
String.trim (ASCII whitespace only) -- it now follows
goal_files.rs materialize_goal_draft (blank check line
46, trim line 84), where Rust str::trim (Unicode
White_Space, via
Codex_markdown_table_render.trim_whitespace) decides,
so an NBSP-only or ideographic-space-only objective is
rejected as empty and Unicode padding is stripped from
a real objective exactly as upstream.  Working spinner,
approval overlay and bottom-pane semantics untouched.
selftest +1 check (key code review mode keymap chords
surface; 626 checks ok).  ococ overlap registered only;
no replacement.  Only occx/lib/tui/ files changed; not
pushed.

### Key-code occurrence round nine (tui line, 2026-12-26)

Completeness deepening round sixty-six.  Next chunk
embodied: occurrences 5,601..6,300 of the key-event
branch census in path-component order
(src/keymap/chords_tests.rs:541 KeyCode::Char('x') ..
src/oss_selection.rs:86 KeyCode::Left; Char 374, F 52,
Enter 49, Esc 41, Down 34, Up 24, Right 23, Left 21,
Backspace 17, Home 11, Tab 11, PageUp 9, PageDown 9,
BackTab 8, End 8, Delete 8, Insert 1) across 29 files
in codex_key_code_keymap_chords_to_oss_selection_surface
(865 lines), each entry carrying source, line, variant,
parenthesised argument and trimmed source line, reusing
the round fifty-eight semantic category classifier and
Codex_key.code mapping.  Census registry pins updated:
embodied 6,300, residual 1,116 of 7,416 (336 embodied
files; next occurrence src/oss_selection.rs:87
KeyCode::Char('h')); no cross-track sums; key-code
sequence kept separate from the cleared attribute
sequence.

Production deviations fixed, all in
Codex_git_goal_status_format_surface against
git_action_directives.rs (Rust Unicode White_Space
trim / trim_start / trim_end via
Codex_markdown_table_render trim helpers):
rewrite_code_comment_line trimmed title / body / file
with OCaml String.trim (ASCII whitespace only), so an
NBSP-only title was kept instead of rejecting the
directive and Unicode padding survived; directive_
integer ASCII-trimmed, stripped only one leading P/p
where upstream trim_start_matches(['P', 'p']) strips
them all, and parsed via int_of_string_opt, accepting
0x.. and underscores that Rust i64::from_str rejects;
title_has_priority skipped only space/tab where
upstream trim_start is Unicode; parse_assistant_
markdown trim_end and trailing-blank test were
ASCII-only.  Negative probes pin each, including an
unchanged line keeping its trailing NBSP exactly as
upstream.  Working spinner, approval overlay and
bottom-pane semantics untouched.  selftest +1 check
(key code keymap chords oss selection surface; 627
checks ok).  ococ overlap registered only; no
replacement.  Only occx/lib/tui/ files changed; not
pushed.

### Key-code occurrence round ten (tui line, 2026-12-26)

Completeness deepening round sixty-seven.  Next chunk
embodied: occurrences 6,301..7,000 of the key-event
branch census in path-component order
(src/oss_selection.rs:87 KeyCode::Char('h') ..
src/transcript_view/select_mode_tests.rs:479
KeyCode::Char(key); Char 349, Enter 101, Esc 41,
Up 39, Right 29, Left 25, Down 22, Home 18, End 17,
PageUp 15, PageDown 13, F 11, Tab 10, Backspace 4,
BackTab 3, Delete 2, Insert 1) across 46 files in
codex_key_code_oss_selection_to_transcript_select_mode_
surface (835 lines), each entry carrying source, line,
variant, parenthesised argument and trimmed source
line, reusing the round fifty-eight semantic category
classifier and Codex_key.code mapping.  This chunk
exhausts the Backspace (137/137), Delete (42/42) and
Insert (23/23) heads.  Census registry pins updated:
embodied 7,000, residual 416 of 7,416 (381 embodied
files; next occurrence
src/transcript_view/select_mode_tests.rs:482
KeyCode::Char('y')); no cross-track sums; key-code
sequence kept separate from the cleared attribute
sequence.

Production deviations fixed, all in
Codex_history_cell_variants: non_empty_exec_snippet
tested blankness with OCaml String.trim where
history_cell/approvals.rs lines 20-23 test is_empty
only, so a whitespace-only command snippet was
dropped instead of shown; user_has_visible_content
and normalize_whitespace_lines trimmed with OCaml
String.trim (ASCII whitespace only) where
history_cell/messages.rs has_visible_content (lines
162-168) and the trailing-line span test (line 357)
use Rust str::trim (Unicode White_Space, via
Codex_markdown_table_render.trim_whitespace), so an
NBSP-only user message counted as visible and an
ideographic-space-only line was not normalised.
Working spinner, approval overlay and bottom-pane
semantics untouched.  selftest +1 check (key code oss
selection transcript select mode surface; 628 checks
ok).  ococ overlap registered only; no replacement.
Only occx/lib/tui/ files changed; not pushed.

### Key-code occurrence round eleven, census closed (tui line, 2026-12-26)

Completeness deepening round sixty-eight.  Final chunk
embodied: occurrences 7,001..7,416 of the key-event
branch census in path-component order
(src/transcript_view/select_mode_tests.rs:482
KeyCode::Char('y') .. src/update_prompt.rs:372
KeyCode::Esc; Char 175, Enter 58, Esc 33, Down 30,
Right 26, Up 22, Tab 19, Left 17, BackTab 11, F 11,
End 4, PageDown 4, Home 3, PageUp 3) across 19 files in
codex_key_code_transcript_select_mode_to_update_prompt_
surface (544 lines), each entry carrying source, line,
variant, parenthesised argument and trimmed source line,
reusing the round fifty-eight semantic category
classifier and Codex_key.code mapping.  Census registry
pins updated: embodied 7,416, residual 0 of 7,416 (399
embodied files; every one of the 24 variant heads
exhausted); the key-code census sequence is closed and
kept separate from the cleared attribute sequence; no
cross-track sums.  Any later census opens as a new
caliber with its own sequence, not as residual of this
one.

Production deviations fixed, both in
Codex_sleep_blossom_tooltip against tooltips.rs:
parse_raw_tips trimmed each raw tip line with OCaml
String.trim (ASCII whitespace only) where the TOOLTIPS
lazy static (line 32) maps Rust str::trim (Unicode
White_Space, via Codex_markdown_table_render
.trim_whitespace) before dropping empty and comment
lines, so an NBSP-only line survived as a tip and an
NBSP-prefixed comment was kept; announcement_from_raw
likewise ASCII-trimmed content where AnnouncementTip::
from_raw (line 311) uses str::trim, so an NBSP-only
announcement was accepted and Unicode padding survived
in the stored content.  Working spinner, approval
overlay and bottom-pane semantics untouched.  selftest
+1 check (key code transcript select mode update prompt
surface; 629 checks ok).  ococ overlap registered only;
no replacement.  Only occx/lib/tui/ files changed; not
pushed.

### AppEvent occurrence round one, new census opened (tui line, 2026-12-26)

Completeness deepening round sixty-nine.  The
inline-test, attribute (11,877) and key-code (7,416)
sequences are closed; this round opens a new caliber
with its own sequence, not mixed with them: every
named-variant AppEvent occurrence (regex
(?<![A-Za-z0-9_])AppEvent::([A-Za-z]+)) in .rs files
under upstream codex-rs/tui (src + tests) at 52baeae,
ordered by path components, then line, then column.
Denominator 3,599 occurrences in 393 files across all
391 variants of the app_event.rs enum (every variant
occurs at least once; no occurrence names a
non-variant, checked against
Codex_app_event.variant_names).  First chunk embodied:
occurrences 1..700 (src/app/account_status.rs:54
AppEvent::AccountEmailLoaded ..
src/app/event_dispatch.rs:1258
AppEvent::StartMcpLogin; struct-payload 409,
tuple-payload 202, unit/reference 89; Dot 54,
SelectAgentsOverviewThread 23, SearchAgentsOverview
14) across 52 files in
codex_app_event_occurrence_account_status_to_event_
dispatch_surface (876 lines), each entry carrying
source, line, variant, payload-form head character and
trimmed source line; registry in
codex_app_event_occurrence_census_registry with the
full 391-variant ledger.  Embodied 700, residual 2,899
of 3,599; next occurrence
src/app/event_dispatch.rs:1276
AppEvent::McpInventoryLoaded.  No cross-track sums.

Production deviations fixed: Codex_app_state
.model_version_parts against model_welcome/target.rs
version() (gpt- prefix required, first hyphen segment
only, dot-separated u32s, trailing zeros popped; the
replica took every numeric segment of any name and
accepted 0x../underscores/negatives/above-u32 via
int_of_string_opt); Codex_app_info_backend_cli
.parse_version against update_versions.rs parse_version
(Unicode trim, first three dot components as u64,
further components ignored; the replica stripped
rust-/v, cut at '-', rejected a fourth component) and
.server_version_notice_kind against the semver-based
upstream (local/prerelease-other-line identity compare,
Older only for build-free non-0.0.0 older server; the
replica compared loose triples and reported Different
for newer/unparsable servers), now delegating to
Codex_update_prompt_surface /
Codex_terminal_title_status; Codex_update_prompt_
surface.parse_version likewise strict u64 (0x.. and
underscores rejected).  Negative probes pin each.
Working spinner, approval overlay and bottom-pane
semantics untouched.  selftest +2 checks (app event
occurrence surface + census registry; 631 checks ok).
ococ overlap registered only; no replacement.  Only
occx/lib/tui/ files changed; not pushed.

### AppEvent occurrence round two (tui line, 2026-12-26)

Completeness deepening round seventy.  Second chunk of
the AppEvent occurrence census opened round sixty-nine
(denominator 3,599 occurrences in 393 files across all
391 variants, path-component order): occurrences
701..1,400 embodied (src/app/event_dispatch.rs:1276
AppEvent::McpInventoryLoaded ..
src/app/tests/mcp_login_tests.rs:297
AppEvent::McpLoginStarted; struct-payload 439,
tuple-payload 185, unit/reference 76; InsertHistoryCell
45, CodexOp 19, RateLimitsLoaded 15) across 83 files in
codex_app_event_occurrence_event_dispatch_to_mcp_login_
tests_surface (835 lines), each entry carrying source,
line, variant, payload-form head character and trimmed
source line.  Census registry pins updated: embodied
1,400 (134 files), residual 2,199 of 3,599; next
occurrence src/app/tests/mcp_login_tests.rs:315
AppEvent::InsertHistoryCell.  No cross-track sums.

Production deviations fixed, all OCaml String.trim
(ASCII whitespace only) where upstream uses Rust
str::trim (Unicode White_Space, via
Codex_markdown_table_render.trim_whitespace):
Codex_stream_controller_core.push_delta against
streaming/controller.rs line 154 (an NBSP/ideographic-
space-only first delta counted as text instead of
returning false with has_text unset);
Codex_markdown_table_render.first_non_empty_only_text
against markdown_render.rs lines 2419/2424 (NBSP-only
first cell counted as content, NBSP-only rest cell
blocked the spillover verdict);
Codex_markdown_render_writer.style_link_label and
pop_link has_label against markdown_render.rs lines
2510/2563 (NBSP-only link label counted as visible,
suppressing the target-label fallback).  Negative
probes pin the first two.  Working spinner, approval
overlay and bottom-pane semantics untouched.  selftest
+1 check (app event occurrence event dispatch mcp login
tests surface; 632 checks ok).  ococ overlap registered
only; no replacement.  Only occx/lib/tui/ files changed;
not pushed.

### AppEvent occurrence round three (tui line, 2026-12-26)

Completeness deepening round seventy-one.  Third chunk of
the AppEvent occurrence census opened round sixty-nine
(denominator 3,599 occurrences in 393 files across all
391 variants, path-component order): occurrences
1,401..2,100 embodied (src/app/tests/mcp_login_tests.rs:315
AppEvent::InsertHistoryCell ..
src/app/view_routing.rs:297
AppEvent::StatusLineGitSummaryUpdated; struct-payload
383, tuple-payload 250, unit/reference 67;
InsertHistoryCell 123, CodexOp 64, SubmitThreadOp 31)
across 55 files in
codex_app_event_occurrence_mcp_login_tests_to_view_
routing_surface (832 lines), each entry carrying source,
line, variant, payload-form head character and trimmed
source line.  Census registry pins updated: embodied
2,100 (188 files), residual 1,499 of 3,599; next
occurrence src/app/view_routing.rs:300
AppEvent::StatusLineWorkspaceHeadlineUpdated.  No
cross-track sums.

Production deviations fixed, both OCaml String.trim
(ASCII whitespace only) where upstream uses Rust
str::trim (Unicode White_Space, via
Codex_markdown_table_render.trim_whitespace):
Codex_guardian_transcript.permission_request_summary
against chatwidget/tool_requests.rs line 41 (an
NBSP/ideographic-space-only reason was appended after
the subject instead of dropped, Unicode padding
survived); Codex_interactive_session /rename handling
against chatwidget/slash_dispatch.rs lines 949/1104
(NBSP-only rename args accepted as a thread name
instead of falling through to the empty-args dispatch,
Unicode padding survived in the name).  Negative probes
pin the guardian summary and the shared trim predicate.
Working spinner, approval overlay and bottom-pane
semantics untouched.  selftest +1 check (app event
occurrence mcp login tests view routing surface; 633
checks ok).  ococ overlap registered only; no
replacement.  Only occx/lib/tui/ files changed; not
pushed.

### AppEvent occurrence round four (tui line, 2026-12-26)

Completeness deepening round seventy-two.  Fourth chunk
of the AppEvent occurrence census opened round sixty-nine
(denominator 3,599 occurrences in 393 files across all
391 variants, path-component order): occurrences
2,101..2,800 embodied (src/app/view_routing.rs:300
AppEvent::StatusLineWorkspaceHeadlineUpdated ..
src/chatwidget/tests/composer_submission.rs:694
AppEvent::InsertHistoryCell; struct-payload 371,
tuple-payload 213, unit/reference 116; InsertHistoryCell
91, SubmitThreadOp 40, CodexOp 24) across 116 files in
codex_app_event_occurrence_view_routing_to_composer_
submission_surface (872 lines), each entry carrying
source, line, variant, payload-form head character and
trimmed source line.  Census registry pins updated:
embodied 2,800 (303 files), residual 799 of 3,599; next
occurrence src/chatwidget/tests/composer_submission.rs:942
AppEvent::SubmitThreadOp.  No cross-track sums.

Production deviations fixed in Codex_chatwidget against
chatwidget/input_submission.rs submit_shell_command
(line 63, cmd = command.trim(), Rust Unicode White_Space
trim; empty cmd inserts the USER_SHELL_COMMAND_HELP info
cell, chatwidget.rs lines 490-491, QueueDrain::Continue,
no shell op; queued empty bang reports help on dequeue
and drains the next input, tests/slash_commands.rs):
the replica used OCaml String.trim (ASCII only),
required length > 1 so a bare "!" fell through as a
model prompt, ran an empty/Unicode-space-only command
as a shell command, and ignored shell_commands_enabled
at the chatwidget layer.  Now the command is trimmed via
Codex_markdown_table_render.trim_whitespace, gated on
the composer config (disabled means plain prompt), an
empty command commits the help Notice cell (immediately
when idle, on dequeue when queued, then drains the next
queued input), and never starts a turn or shell.
Negative probes pin bare/Unicode-only bang, Unicode
padding, the disabled gate and queued drain.  Working
spinner, approval overlay and bottom-pane semantics
untouched.  selftest +1 check (app event occurrence
view routing composer submission surface; 634 checks
ok).  ococ overlap registered only; no replacement.
Only occx/lib/tui/ files changed; not pushed.

### AppEvent occurrence round five, census closed (tui line, 2026-12-26)

Completeness deepening round seventy-three.  Final chunk
of the AppEvent occurrence census opened round sixty-nine
(denominator 3,599 occurrences in 393 files across all
391 variants, path-component order): occurrences
2,801..3,599 embodied (src/chatwidget/tests/
composer_submission.rs:942 AppEvent::SubmitThreadOp ..
src/worktree_browser.rs:114
AppEvent::ManagedWorktreesLoaded; struct-payload 445,
tuple-payload 236, unit/reference 118; InsertHistoryCell
84, RefreshThreadUsage 52, CodexOp 31) across 91 files
in codex_app_event_occurrence_composer_submission_to_
worktree_browser_surface (957 lines), each entry carrying
source, line, variant, payload-form head character and
trimmed source line.  Census registry pins updated:
embodied 3,599 (393 files), residual 0 of 3,599; every
one of the 391 variant heads exhausted; the AppEvent
occurrence census sequence is closed and kept separate
from the cleared inline-test, attribute and key-code
sequences; no cross-track sums.  Any later census opens
as a new caliber with its own sequence, not as residual
of this one.

Production deviations fixed in
Codex_empty_goal_realtime_recourse_status_cd_surface
against chatwidget/safety_recourse/metadata.rs:
valid_text (lines 188-191) trimmed with OCaml String.trim
(ASCII whitespace only) and bounded byte length where
upstream uses Rust str::trim (Unicode White_Space, via
Codex_markdown_table_render.trim_whitespace) and
chars().count(), so an NBSP-only label/prompt passed and
an 80-char multibyte label was rejected; prompt
uniqueness trimmed ASCII-only; the offered gate keyed
labels by ASCII trim/lowercase where upstream uses
trim().to_lowercase() (now Codex_nucleo_fold.fold_string
after Unicode trim), trimmed the prompt ASCII-only
before the 1,000-byte bound and !// prefix tests (an
NBSP-prefixed "!ls" was offered), and its control test
missed C1 controls (U+0080..U+009F, char::is_control)
and the U+2028/U+2029 separators upstream rejects
explicitly (lines 163-166).  Negative probes pin each.
Working spinner, approval overlay and bottom-pane
semantics untouched.  selftest +1 check (app event
occurrence composer submission worktree browser surface;
635 checks ok).  ococ overlap registered only; no
replacement.  Only occx/lib/tui/ files changed; not
pushed.

### Render-style occurrence round one, new census (tui line, 2026-12-26)

Completeness deepening round seventy-four.  New caliber
opened after the AppEvent occurrence census closed, kept
as its own sequence and not spliced onto the closed
inline-test, attribute, key-code or AppEvent curves:
every textual occurrence matching regex
(?<![A-Za-z0-9_])(Style|Span|Modifier|Color)::([A-Za-z_]+)
in .rs files under upstream codex-rs/tui (src + tests) at
52baeae, ordered by path components, then line, then
column.  Denominator 1,348 occurrences in 218 files
across 45 kind::head pairs (Color 459, Style 326,
Modifier 289, Span 274).  Exclusions: method-chain
styling (.fg/.bg/.add_modifier/.remove_modifier),
Line/Paragraph/Layout/Constraint/Rect/Block/Alignment
construction, and style values built without a named
head; comment/string matches and same-named local enums
count (textual caliber).  First chunk embodied
occurrences 1..700 (src/analytics/activity_chart/
palette.rs:79 Style::default ..
src/history_cell/spoken_artifacts.rs:103
Modifier::UNDERLINED; Color 251, Style 190, Modifier
159, Span 100; Style::default 180, Color::Reset 62,
Span::from 55) across 125 files in
codex_render_style_occurrence_analytics_palette_to_
spoken_artifacts_surface (830 lines), each entry carrying
source, line, kind, head and trimmed source line, with
the head ledger in
codex_render_style_occurrence_census_registry.
Embodied 700, residual 648 of 1,348; next occurrence
src/history_cell/spoken_artifacts.rs:108 Span::styled.
No cross-track sums.

Production deviations fixed in
Codex_center_pins_usage_plugins_provider_ratelimit_surface
against app/plugin_mentions.rs lines 104/115/119 and
app/provider/editor.rs line 110: plugin display name,
description/marketplace fallback and the provider-form
displayed-value comparison trimmed with OCaml String.trim
(ASCII whitespace only) where upstream uses Rust
str::trim (Unicode White_Space, via
Codex_markdown_table_render.trim_whitespace), so an
NBSP/ideographic-space-only plugin name or description
rendered blank instead of falling back, Unicode padding
survived in labels, and a provider form differing only
by Unicode padding reported a spurious change.
Negative probes pin each (empty-state / phantom-dirty
journey).  Working spinner, approval overlay and
bottom-pane semantics untouched.  selftest +2 checks
(render style occurrence surface + census registry;
637 checks ok).  ococ overlap registered only; no
replacement.  Only occx/lib/tui/ files changed; not
pushed.

### Render-style occurrence round two, census closed (tui line, 2026-12-26)

Completeness deepening round seventy-five.  Final chunk
of the render-style occurrence census opened round
seventy-four (denominator 1,348 occurrences in 218 files
across 45 kind::head pairs, regex
(?<![A-Za-z0-9_])(Style|Span|Modifier|Color)::([A-Za-z_]+)
in .rs files under upstream codex-rs/tui at 52baeae,
path-component order): occurrences 701..1,348 embodied
(src/history_cell/spoken_artifacts.rs:108 Span::styled
.. src/wrapping.rs:1674 Color::Red; Color 208, Span
174, Style 136, Modifier 130; Style::default 118,
Color::Reset 86, Span::from 83) across 94 files in
codex_render_style_occurrence_spoken_artifacts_to_
wrapping_surface (772 lines), each entry carrying
source, line, kind, head and trimmed source line.
Census registry pins updated: embodied 1,348 (218
files), residual 0 of 1,348; every one of the 45
kind::head pairs exhausted; the render-style occurrence
census sequence is closed and kept separate from the
cleared inline-test, attribute, key-code and AppEvent
sequences; no cross-track sums.  Any later census opens
as a new caliber with its own sequence, not as residual
of this one.

Production deviations fixed: (1) Codex_interactive_
session /goal handling against chatwidget/
slash_dispatch.rs lines 949 and 1162-1175: args trimmed
with OCaml String.trim (ASCII whitespace only) and
clear/pause matched case-sensitively where upstream
uses trimmed = args.trim() (Rust Unicode White_Space,
via Codex_markdown_table_render.trim_whitespace) and
trimmed.to_ascii_lowercase(), so an NBSP/ideographic-
space-only /goal was accepted as a goal objective
instead of falling through to the empty-args
usage/status dispatch, Unicode padding survived in the
objective, and /goal CLEAR or /goal Pause set a goal
named CLEAR/Pause instead of clearing/pausing.  (2)
Codex_history_cell_variants.proposed_plan_lines against
history_cell/plans.rs lines 162-168: the "(empty)" body
keyed on OCaml String.trim, so an NBSP/ideographic-
space-only plan markdown rendered as a blank body
instead of "(empty)"; now keyed on the Unicode trim.
Negative probes pin each (empty-state journey).
Working spinner, approval overlay and bottom-pane
semantics untouched.  selftest +1 check (render style
occurrence spoken artifacts wrapping surface; 638
checks ok).  ococ overlap registered only; no
replacement.  Only occx/lib/tui/ files changed; not
pushed.

### Widget-layout occurrence round one, new census (tui line, 2026-12-26)

Completeness deepening round seventy-six.  New caliber
opened after the render-style occurrence census closed,
kept as its own sequence and not spliced onto the closed
inline-test, attribute, key-code, AppEvent or render-style
curves; this is the widget construction / layout surface
the render-style census explicitly excluded: every textual
occurrence matching regex
(?<![A-Za-z0-9_])(Line|Paragraph|Layout|Constraint|Rect|
Block|Alignment)::([A-Za-z_]+) in .rs files under upstream
codex-rs/tui (src + tests) at 52baeae, ordered by path
components, then line, then column.  Denominator 2,998
occurrences in 443 files across 35 kind::head pairs
(Line 1,510, Rect 1,094, Paragraph 221, Constraint 79,
Layout 57, Alignment 25, Block 12).  Exclusions:
Style/Span/Modifier/Color heads (closed render-style
sequence), method-chain widget styling/layout without a
named head, and widget values built without a named head;
comment/string matches and same-named local types (diff
Line::Insert, Layout::text) count (textual caliber).
First chunk embodied occurrences 1..700
(src/analytics/activity_chart.rs:96 Line::default ..
src/bottom_pane/feedback_view.rs:254 Line::from; Line 327,
Rect 290, Paragraph 39, Constraint 29, Layout 11, Block 4,
Alignment 0; Rect::new 270, Line::from 268,
Line::default 56) across 139 files in
codex_widget_layout_occurrence_analytics_to_feedback_view_
surface (845 lines), each entry carrying source, line,
kind, head and trimmed source line, with the head ledger
in codex_widget_layout_occurrence_census_registry.
Embodied 700, residual 2,298 of 2,998; next occurrence
src/bottom_pane/feedback_view.rs:255 Line::from.
No cross-track sums.

Production deviation fixed in
Codex_history_cell_variants against
history_cell/request_user_input.rs lines 200-213 and
83-118/155-176: split_request_user_input_answer splits
per answer entry (exact "user_note: " prefix becomes the
note, last wins, untrimmed; other entries are options
verbatim) and a secret question renders one masked line
with no options/note.  The replica searched for the marker
as a suffix inside one string, trimmed with OCaml
String.trim, never applied the split in
request_user_input_lines (user_note rendered as an answer)
and masked once per answer.  Now split_answer takes the
entry list, lines apply it (pre-separated note field still
renders when no user_note entry is present), secret
renders one masked line.  Negative probes pin
suffix-marker non-splitting, untrimmed note, last-note-
wins, Unicode padding verbatim and secret masking.
Working spinner, approval overlay and bottom-pane
semantics untouched.  selftest +2 checks (widget layout
occurrence surface + census registry; 640 checks ok).
ococ overlap registered only; no replacement.  Only
occx/lib/tui/ files changed; not pushed.

### Widget-layout occurrence round two (tui line, 2026-12-26)

Completeness deepening round seventy-seven.  Second
chunk of the widget-layout occurrence census opened
round seventy-six (denominator 2,998 occurrences in
443 files across 35 kind::head pairs, regex
(?<![A-Za-z0-9_])(Line|Paragraph|Layout|Constraint|
Rect|Block|Alignment)::([A-Za-z_]+) in .rs files under
upstream codex-rs/tui at 52baeae, path-component
order): occurrences 701..1,400 embodied
(src/bottom_pane/feedback_view.rs:255 Line::from ..
src/config_panel/config_panel_tests.rs:49 Rect::new;
Rect 295, Line 293, Paragraph 63, Constraint 29,
Layout 14, Block 6, Alignment 0; Rect::new 294,
Line::from 262, Paragraph::new 63) across 104 files
in codex_widget_layout_occurrence_feedback_view_to_
config_panel_surface (885 lines), each entry carrying
source, line, kind, head and trimmed source line.
Census registry pins updated: embodied 1,400,
residual 1,598 of 2,998; next occurrence
src/config_panel/config_panel_tests.rs:257 Rect::new.
Kept separate from the cleared inline-test, attribute,
key-code, AppEvent and render-style sequences; no
cross-track sums.

Production deviation fixed in
Codex_slash_dispatch_surface against
chatwidget/slash_dispatch.rs lines 838, 949,
1030/1058 and 1418-1420, plus chatwidget.rs lines
185-188 (normalize_thread_name): all six args/name
trims there are Rust str::trim (Unicode White_Space),
where the replica used OCaml String.trim (ASCII
whitespace only) -- prepared-args emptiness/value,
/mcp login name emptiness/value, /rename name, live
dispatch emptiness and queued trimmed_rest -- so an
NBSP/ideographic-space-only /model argument was
dispatched as a model name instead of falling through
to the bare picker, Unicode padding survived in
model/rename/mcp-login values, and an NBSP-only mcp
login name started a login instead of the usage
error.  Now all six use
Codex_markdown_table_render.trim_whitespace.
Negative probes pin empty-args fallthrough, padded
model/rename values and the mcp login gate.  Working
spinner, approval overlay and bottom-pane semantics
untouched.  selftest +1 check (widget layout
occurrence feedback view config panel surface; 641
checks ok).  ococ overlap registered only; no
replacement.  Only occx/lib/tui/ files changed; not
pushed.

### Widget-layout occurrence round three (tui line, 2026-12-26)

Completeness deepening round seventy-eight.  Third
chunk of the widget-layout occurrence census opened
round seventy-six (denominator 2,998 occurrences in
443 files across 35 kind::head pairs, regex
(?<![A-Za-z0-9_])(Line|Paragraph|Layout|Constraint|
Rect|Block|Alignment)::([A-Za-z_]+) in .rs files under
upstream codex-rs/tui at 52baeae, path-component
order): occurrences 1,401..2,100 embodied
(src/config_panel/config_panel_tests.rs:257 Rect::new
.. src/markdown_render_tests.rs:765 Line::from_iter;
Line 486, Rect 104, Paragraph 53, Layout 30,
Alignment 18, Constraint 9, Block 0; Line::from 350,
Rect::new 100, Line::from_iter 59) across 75 files
in codex_widget_layout_occurrence_config_panel_to_
markdown_render_surface (874 lines), each entry
carrying source, line, kind, head and trimmed source
line.  Census registry pins updated: embodied 2,100,
residual 898 of 2,998; next occurrence
src/markdown_render_tests.rs:773 Line::from_iter.
Kept separate from the cleared inline-test, attribute,
key-code, AppEvent and render-style sequences; no
cross-track sums.

Production deviation fixed in
Codex_onboarding_auth_surface against
onboarding/auth.rs lines 942 and 986: the API-key
confirm trim and the paste trim are Rust str::trim
(Unicode White_Space), where the replica used OCaml
String.trim (ASCII whitespace only) -- so an
NBSP/ideographic-space-only key was saved instead of
reporting "API key cannot be empty", a Unicode-only
paste was accepted into the field, and Unicode padding
survived into the saved credential.  Now both use
Codex_markdown_table_render.trim_whitespace.
Negative probes pin the empty-key gate, the padded
saved value, the rejected Unicode-only paste and
trimmed paste append/replace.  Working spinner,
approval overlay and bottom-pane semantics untouched.
selftest +1 check (widget layout occurrence config
panel markdown render surface; 642 checks ok).  ococ
overlap registered only; no replacement.  Only
occx/lib/tui/ files changed; not pushed.

### Widget-layout occurrence round four (tui line, 2026-12-26)

Completeness deepening round seventy-nine.  Fourth
chunk of the widget-layout occurrence census opened
round seventy-six (denominator 2,998 occurrences in
443 files across 35 kind::head pairs, regex
(?<![A-Za-z0-9_])(Line|Paragraph|Layout|Constraint|
Rect|Block|Alignment)::([A-Za-z_]+) in .rs files under
upstream codex-rs/tui at 52baeae, path-component
order): occurrences 2,101..2,800 embodied
(src/markdown_render_tests.rs:773 Line::from_iter ..
src/transcript_view/text_tests.rs:153 Rect::new;
Line 326, Rect 293, Paragraph 58, Constraint 12,
Alignment 7, Layout 2, Block 2; Rect::new 287,
Line::from 254, Paragraph::new 58) across 104 files
in codex_widget_layout_occurrence_markdown_render_to_
transcript_view_surface (897 lines), each entry
carrying source, line, kind, head and trimmed source
line.  Census registry pins updated: embodied 2,800,
residual 198 of 2,998; next occurrence
src/transcript_view/text_tests.rs:179 Rect::new.
Kept separate from the cleared inline-test, attribute,
key-code, AppEvent and render-style sequences; no
cross-track sums.

Production deviations fixed, all Rust str::trim
(Unicode White_Space) where the replica used OCaml
String.trim (ASCII whitespace only), now
Codex_markdown_table_render.trim_whitespace:
(1) Codex_root_startup_thread_usage_surface against
terminal_visualization_instructions.rs line 23 -- an
NBSP/ideographic-space-only existing instruction was
kept and appended to instead of the terminal
instructions standing alone.  (2)
Codex_startup_misalignment_warnings_surface against
chatwidget/misalignment_policy.rs lines 20 and 78-80
plus chatwidget/startup_submission.rs lines 84-88 --
NBSP-only steer continuation and detailed
explanation text were accepted instead of filtered,
and an NBSP-only model let a queued startup
submission flush instead of staying gated.  Negative
probes pin each (empty-state / gated-flush journey),
including padded-but-nonblank values staying
verbatim.  Working spinner, approval overlay and
bottom-pane semantics untouched.  selftest +1 check
(widget layout occurrence markdown render transcript
view surface; 643 checks ok).  ococ overlap
registered only; no replacement.  Only occx/lib/tui/
files changed; not pushed.

### Widget-layout occurrence round five, closed (tui line, 2026-12-26)

Completeness deepening round eighty.  Fifth and
final chunk of the widget-layout occurrence census
opened round seventy-six (denominator 2,998
occurrences in 443 files across 35 kind::head pairs,
regex (?<![A-Za-z0-9_])(Line|Paragraph|Layout|
Constraint|Rect|Block|Alignment)::([A-Za-z_]+) in
.rs files under upstream codex-rs/tui at 52baeae,
path-component order): occurrences 2,801..2,998
embodied (src/transcript_view/text_tests.rs:179
Rect::new .. tests/suite/vt100_live_commit.rs:10
Rect::new; Rect 112, Line 78, Paragraph 8;
Rect::new 103, Line::from 75, Paragraph::new 8)
across 25 files in
codex_widget_layout_occurrence_transcript_view_to_
vt100_surface (332 lines), each entry carrying
source, line, kind, head and trimmed source line.
Census registry pins updated: embodied 2,998,
residual 0 of 2,998; sequence closed.  Kept separate
from the cleared inline-test, attribute, key-code,
AppEvent and render-style sequences; no cross-track
sums.

Production deviations fixed, all Rust str::trim /
trim_end (Unicode White_Space) where the replica
used OCaml String.trim / ASCII trim_end, now
Codex_markdown_table_render.trim_whitespace /
trim_end_whitespace: (1)
Codex_thread_copy_tabs_palette_selection_surface
against thread_transcript.rs line 355 and
transcript_view/copy_mode.rs lines 349-356 -- an
NBSP/ideographic-space-only reasoning text produced
a cell instead of dropping, and copy-mode matching
kept Unicode padding.  (2)
Codex_warnings_hooks_queue_provider_review_surface
against chatwidget/provider_error.rs line 12 and
chatwidget/review_popups.rs lines 148-153 -- an
NBSP-only configured provider name shadowed the
provider id, and an NBSP-only custom review prompt
started a review instead of being ignored.  Negative
probes pin each, including padded-but-nonblank
values staying verbatim where upstream keeps them.
Working spinner, approval overlay and bottom-pane
semantics untouched.  selftest +1 check (widget
layout occurrence transcript view vt100 surface; 644
checks ok).  ococ overlap registered only; no
replacement.  Only occx/lib/tui/ files changed; not
pushed.

### Buffer-text occurrence round one, new census (tui line, 2026-12-26)

Completeness deepening round eighty-one.  New caliber
opened after the widget-layout occurrence census closed
round eighty, kept as its own sequence and not spliced
onto the closed inline-test, attribute, key-code,
AppEvent, render-style or widget-layout curves; this is
the ratatui buffer / text / geometry surface the
widget-layout census explicitly excluded (it counted
only Line/Paragraph/Layout/Constraint/Rect/Block/
Alignment heads): every textual occurrence matching
regex (?<![A-Za-z0-9_])(Text|Buffer|Frame|Borders|
Direction|Margin|Position|Size)::([A-Za-z_]+) in .rs
files under upstream codex-rs/tui (src + tests) at
52baeae, ordered by path components, then line, then
column.  Denominator 1,404 occurrences in 258 files
across 29 kind::head pairs (Buffer 686, Size 430,
Text 116, Position 110, Direction 43, Frame 8,
Margin 7, Borders 4).  Exclusions: Style/Span/
Modifier/Color, Line/Paragraph/Layout/Constraint/
Rect/Block/Alignment, KeyCode and AppEvent heads
(closed sequences), method-chain construction without
a named head, and values built without a named head;
comment/string matches, qualified paths such as
ratatui::text::Text::from and same-named local types
(Direction::Older/Newer, Position::Reading/Latest,
Frame::Card/Text) count (textual caliber).  First
chunk embodied occurrences 1..700
(src/analytics/mouse.rs:23 Position::new ..
src/markdown_render.rs:1817 Direction::Rtl; Buffer
369, Size 233, Text 59, Position 18, Direction 9,
Margin 7, Borders 3, Frame 2; Buffer::empty 366,
Size::new 232, Text::from 59) across 182 files in
codex_buffer_text_occurrence_analytics_mouse_to_
markdown_render_surface (836 lines), each entry
carrying source, line, kind, head and trimmed source
line, with the head ledger in
codex_buffer_text_occurrence_census_registry.
Embodied 700, residual 704 of 1,404; next occurrence
src/markdown_render_tests.rs:146 Text::default.
No cross-track sums.

Production deviation fixed in both replica copies of
normalize_pasted_search_query against
clipboard_paste.rs lines 371-374
(pasted.split_whitespace().join(" "), empty is None;
split_whitespace is Unicode White_Space):
Codex_list_selection_surface trimmed with OCaml
String.trim (ASCII only) and split only on newlines,
so tabs / repeated spaces survived in the picker
search query and an NBSP/ideographic-space-only paste
became a query instead of None;
Codex_clipboard_editor split only on ASCII
space/tab/newline/CR, so Unicode-whitespace-only
paste likewise survived.  Both now use
Codex_markdown_table_render.split_whitespace.
Negative probes pin tab/NBSP/ideographic collapsing
and the whitespace-only None gate in both copies.
Working spinner, approval overlay and bottom-pane
semantics untouched.  selftest +2 checks (buffer
text occurrence surface + census registry; 646
checks ok).  ococ overlap registered only; no
replacement.  Only occx/lib/tui/ files changed; not
pushed.

### Buffer-text occurrence round two, closed (tui line, 2026-12-26)

Completeness deepening round eighty-two.  Second
and final chunk of the buffer-text occurrence census
opened round eighty-one (denominator 1,404
occurrences in 258 files across 29 kind::head pairs,
regex (?<![A-Za-z0-9_])(Text|Buffer|Frame|Borders|
Direction|Margin|Position|Size)::([A-Za-z_]+) in .rs
files under upstream codex-rs/tui at 52baeae, path-
component order): occurrences 701..1,404 embodied
(src/markdown_render_tests.rs:146 Text::default ..
src/ui_tree_tests.rs:2422 Size::new; Buffer 317,
Size 197, Position 92, Text 57, Direction 34, Frame
6, Borders 1; Buffer::empty 313, Size::new 192,
Position::Reading 56) across 76 files in
codex_buffer_text_occurrence_markdown_render_to_
ui_tree_surface (839 lines), each entry carrying
source, line, kind, head and trimmed source line.
Census registry pins updated: embodied 1,404,
residual 0 of 1,404; sequence closed.  Kept separate
from the cleared inline-test, attribute, key-code,
AppEvent, render-style and widget-layout sequences;
no cross-track sums.  No new census opened this
round.

Production deviation fixed in
Codex_startup_reply_reasoning_model_usage_surface
strip_ide_prefix against async_question_reply.rs
lines 71 and 75: both the whole-text trim and the
request trim after the last IDE context marker are
Rust str::trim (Unicode White_Space), where the
replica used OCaml String.trim (ASCII whitespace
only) -- so NBSP/ideographic-space padding kept the
IDE prefix from matching at all and survived around
the extracted request and around plain text.  Both
now use Codex_markdown_table_render.trim_whitespace.
Negative probes pin the padded IDE-prefix journey,
the padded plain text, the whitespace-only empty
result and the missing-marker None gate.  Working
spinner, approval overlay and bottom-pane semantics
untouched.  selftest +1 check (buffer text
occurrence markdown render ui tree surface; 647
checks ok).  ococ overlap registered only; no
replacement.  Only occx/lib/tui/ files changed; not
pushed.

### Time occurrence round one, new census (tui line, 2026-12-26)

Completeness deepening round eighty-three.  New caliber
opened after the buffer-text occurrence census closed
round eighty-two, kept as its own sequence and not
spliced onto the closed inline-test, attribute,
key-code, AppEvent, render-style, widget-layout or
buffer-text curves; this is the timing / animation /
timeout surface those censuses explicitly excluded
(they counted only their named heads): every textual
occurrence matching regex
(?<![A-Za-z0-9_])(Duration|Instant|SystemTime)::
([A-Za-z_]+) in .rs files under upstream
codex-rs/tui (src + tests) at 52baeae, ordered by
path components, then line, then column.
Denominator 2,160 occurrences in 426 files across
13 kind::head pairs (Duration 1,311, Instant 838,
SystemTime 11).  Exclusions: all heads of the closed
sequences, method-chain time arithmetic without a
named head (elapsed(), checked_add, saturating_sub),
chrono / time-crate types (DateTime, NaiveDate), and
values built without a named head; comment/string
matches, qualified paths such as
std::time::Duration::from_secs, chrono Duration
heads (days/hours/minutes/seconds/weeks) and
same-named local types count (textual caliber).
Head names are the regex capture, so from_secs_f64
records as from_secs_f.  First chunk embodied
occurrences 1..700
(src/activation_key_guard.rs:12 Duration::from_secs
.. src/bottom_pane/chat_composer/sparkle_tests.rs:
593 Instant::now; Duration 464, Instant 235,
SystemTime 1; Duration::from_secs 373, Instant::now
234, Duration::from_millis 56) across 174 files in
codex_time_occurrence_activation_key_guard_to_
sparkle_surface (835 lines), each entry carrying
source, line, kind, head and trimmed source line,
with the head ledger in
codex_time_occurrence_census_registry.
Embodied 700, residual 1,460 of 2,160; next
occurrence src/bottom_pane/chat_composer/
sparkle_tests.rs:639 Instant::now.
No cross-track sums.

Production deviations fixed, both Rust str::trim
(Unicode White_Space) where the replica used OCaml
String.trim (ASCII whitespace only), now
Codex_markdown_table_render.trim_whitespace:
(1) Codex_picker_sidebar_buffer_threadopen_appinfo_
account_surface.local_chatgpt_identity against
app_server_session/account.rs line 151 -- an NBSP/
ideographic-space-only user or workspace id was
accepted as a ChatGPT identity instead of None
(values still returned untrimmed, as upstream).
(2) Codex_palette_agent_status_remote_overview_
surface.agent_status_display_lines against
app/agent_status_feed.rs line 129 -- a Unicode-
whitespace-only wrapped activity line survived the
preview filter and could push real lines out of the
last-3 window.  Negative probes pin each, including
padded-but-nonblank ids staying verbatim.  Working
spinner, approval overlay and bottom-pane semantics
untouched.  selftest +2 checks (time occurrence
surface + census registry; 649 checks ok).  ococ
overlap registered only; no replacement.  Only
occx/lib/tui/ files changed; not pushed.

### Time occurrence round two (tui line, 2026-12-26)

Completeness deepening round eighty-four.  Second
chunk of the time occurrence census opened round
eighty-three (denominator 2,160 occurrences in 426
files across 13 kind::head pairs, regex
(?<![A-Za-z0-9_])(Duration|Instant|SystemTime)::
([A-Za-z_]+) in .rs files under upstream
codex-rs/tui at 52baeae, path-component order):
occurrences 701..1,400 embodied
(src/bottom_pane/chat_composer/sparkle_tests.rs:639
Instant::now .. src/ide_context/ipc.rs:1137
Instant::now; Duration 369, Instant 331;
Instant::now 331, Duration::from_secs 179,
Duration::from_millis 133, Duration::ZERO 50)
across 122 files in
codex_time_occurrence_sparkle_to_ide_context_surface
(866 lines), each entry carrying source, line, kind,
head and trimmed source line.  Census registry pins
updated: embodied 1,400, residual 760 of 2,160; next
occurrence src/ide_context/ipc.rs:1137
Duration::from_millis.  Kept separate from the
closed inline-test, attribute, key-code, AppEvent,
render-style, widget-layout and buffer-text
sequences; no cross-track sums.

Production deviations fixed, both Rust str::trim
(Unicode White_Space) where the replica used OCaml
String.trim (ASCII whitespace only), now
Codex_markdown_table_render.trim_whitespace:
(1) Codex_composer_reconnect_mentions_surface.
handle_draft_handoff_key against
bottom_pane/chat_composer/reconnect.rs line 147 --
an NBSP/ideographic-space-only draft confirmed a
handoff submit instead of requiring non-blank text
or attachments.  (2)
Codex_realtime_exec_mentions_surface.animate_lines
against chatwidget/realtime_split_flap.rs lines
152-166 -- a Unicode-whitespace-only line was
animated as content and counted as the final line
instead of being skipped as blank.  Negative probes
pin each, including padded-but-nonblank draft text
confirming, attachments confirming a blank draft,
and a padded content line still animating.  Working
spinner, approval overlay and bottom-pane semantics
untouched.  selftest +1 check (time occurrence
sparkle ide context surface; 650 checks ok).  ococ
overlap registered only; no replacement.  Only
occx/lib/tui/ files changed; not pushed.

### Time occurrence round three (tui line, 2026-12-26)

Completeness deepening round eighty-five.  Third
chunk of the time occurrence census opened round
eighty-three (denominator 2,160 occurrences in 426
files across 13 kind::head pairs, regex
(?<![A-Za-z0-9_])(Duration|Instant|SystemTime)::
([A-Za-z_]+) in .rs files under upstream
codex-rs/tui at 52baeae, path-component order):
occurrences 1,401..2,100 embodied
(src/ide_context/ipc.rs:1137 Duration::from_millis
.. tests/suite/startup_color_replay_tests.rs:171
Instant::now; Duration 445, Instant 245,
SystemTime 10; Instant::now 244,
Duration::from_millis 230, Duration::from_secs
158, Duration::ZERO 33) across 126 files in
codex_time_occurrence_ide_context_to_startup_color_
surface (828 lines), each entry carrying source,
line, kind, head and trimmed source line.  Census
registry pins updated: embodied 2,100, residual 60
of 2,160 (Instant::now 27, Duration::from_millis
28, Duration::from_secs 5, all other heads 0);
next occurrence tests/suite/
startup_color_replay_tests.rs:191
Duration::from_millis.  Kept separate from the
closed inline-test, attribute, key-code, AppEvent,
render-style, widget-layout and buffer-text
sequences; no cross-track sums.

Production deviations fixed, both Rust str::trim
(Unicode White_Space) where the replica used OCaml
String.trim (ASCII whitespace only), now
Codex_markdown_table_render.trim_whitespace:
(1) Codex_dots_images_account_links_sending_
surface.dot_caption against app/dots/images.rs
line 232 -- NBSP/ideographic-space padding survived
in the caption instead of being trimmed (including
after placeholder stripping).  (2)
Codex_analytics_backtrack_panels.
status_header_of_reasoning against
status_indicator_widget/header.rs line 63 -- a
Unicode-whitespace-padded bold heading was not
recognised instead of being trimmed before the
bold strip.  Negative probes pin each, including
ASCII-padded caption/heading still working and a
padded non-bold line staying None.  Working
spinner, approval overlay and bottom-pane semantics
untouched.  selftest +1 check (time occurrence
ide context startup color surface; 651 checks ok).
ococ overlap registered only; no replacement.  Only
occx/lib/tui/ files changed; not pushed.

### Time occurrence round four, closed (tui line, 2026-12-26)

Completeness deepening round eighty-six.  Fourth
and final chunk of the time occurrence census
opened round eighty-three (denominator 2,160
occurrences in 426 files across 13 kind::head pairs,
regex (?<![A-Za-z0-9_])(Duration|Instant|SystemTime)::
([A-Za-z_]+) in .rs files under upstream
codex-rs/tui at 52baeae, path-component order):
occurrences 2,101..2,160 embodied
(tests/suite/startup_color_replay_tests.rs:191
Duration::from_millis ..
tests/suite/worktree_stack.rs:271
Duration::from_millis; Duration 33, Instant 27;
Duration::from_millis 28, Instant::now 27,
Duration::from_secs 5) across 7 files in
codex_time_occurrence_startup_color_to_worktree_
surface (195 lines), each entry carrying source,
line, kind, head and trimmed source line.  Census
registry pins updated: embodied 2,160, residual 0
of 2,160; sequence closed.  Kept separate from the
closed inline-test, attribute, key-code, AppEvent,
render-style, widget-layout and buffer-text
sequences; no cross-track sums.

Production deviations fixed, both Rust str::trim
(Unicode White_Space) where the replica used OCaml
String.trim (ASCII whitespace only), now
Codex_markdown_table_render.trim_whitespace:
(1) Codex_side_thread_surface.first_line_trimmed
against app_server_session/side_chat_history.rs
line 118 -- NBSP/ideographic-space padding survived
in the side-chat prompt preview.  (2)
Codex_macos_replay_tmux_gap_frame_painting_surface
mouse_capture_parse and the extended-keys format
trim against terminal_capabilities/tmux.rs lines
31 and 147 -- a Unicode-padded mouse value parsed
as None (defaulting Enabled) and a Unicode-
whitespace-only format survived as Some instead of
None.  Negative probes pin each, including
ASCII-padded values still working and a padded
invalid mouse value staying None.  Working spinner,
approval overlay and bottom-pane semantics
untouched.  selftest +1 check for this chunk (time
occurrence startup color worktree surface; path
census below adds 2 more, 654 checks ok in total).
ococ overlap registered only; no replacement.  Only
occx/lib/tui/ files changed; not pushed.

### Path occurrence round one, new census closed (tui line, 2026-12-26)

Completeness deepening round eighty-six, second
part.  New caliber opened after the time occurrence
census closed above, kept as its own sequence and
not spliced onto the closed inline-test, attribute,
key-code, AppEvent, render-style, widget-layout,
buffer-text or time curves; this is the filesystem-
path construction surface those censuses explicitly
excluded (they counted only their named heads):
every textual occurrence matching regex
(?<![A-Za-z0-9_])(Path|PathBuf)::([A-Za-z_]+) in
.rs files under upstream codex-rs/tui (src + tests)
at 52baeae, ordered by path components, then line,
then column.  Denominator 662 occurrences in 157
files across 11 kind::head pairs (PathBuf 398,
Path 264; PathBuf::from 373, Path::new 237,
PathBuf::new 24, Path::to_path_buf 16, rest 12).
Exclusions: all heads of the closed sequences,
method-chain path manipulation without a named head
(join, parent, file_name, display on a value),
PathBuf values built by collect / From / Into
without a named head, and other path types
(AbsolutePathBuf, Component, OsStr) under their own
names; comment/string matches, qualified paths such
as std::path::Path::new and same-named local types
(Path::Recall/Send/Complete) count (textual
caliber).  Single chunk embodied occurrences
1..662 (src/additional_dirs.rs:63 PathBuf::from ..
tests/suite/job_control_tests.rs:85 Path::new)
across 157 files in
codex_path_occurrence_additional_dirs_to_job_
control_surface (754 lines), each entry carrying
source, line, kind, head and trimmed source line,
with the head ledger in
codex_path_occurrence_census_registry.  Embodied
662, residual 0 of 662; sequence opened and closed
this round.  No cross-track sums.  Production
deviations are the Unicode-trim fixes recorded in
the time-closure section above; no further
production change in this part.  Working spinner,
approval overlay and bottom-pane semantics
untouched.  selftest +2 checks (path occurrence
surface + census registry; 654 checks ok in total
for the round).  ococ overlap registered only; no
replacement.  Only occx/lib/tui/ files changed; not
pushed.

### Unit-test surface expansion (tui line, 2026-12-26)

Denominator 7,407 tests in 717 files (#[test] 4,225 +
#[tokio::test...] 3,182 over codex-rs/tui at 52baeae).
Registered 61 -> 131 (parallel cluster +11 landed
first; this round +63 gross across 13 clusters, 4
clock_format overlapping it, net +59), residual 7,276; no cross-track sums.  Pins in
codex_unit_test_expansion_checks (semantic 1:1, form not
copied): clock_format 4, motion 2, scroll_state 2,
goal_display 2, status_state 2, width 5, terminal_title
6, notifications/osc 5, status/helpers 7, key_hint 12,
live_wrap 6, additional_dirs 6, exec_command 4.
Consistent: clock/motion/scroll/goal/title/live_wrap/
additional_dirs/exec_command.  True differences fixed:
OSC777 ST terminator + control/semicolon sanitization +
max-body ellipsis truncation (codex_terminal);
usable_content_width + ambiguous-promotion/cluster
physical_row_count_mode (codex_unicode_width);
compose_agents_summary cwd/home/foreign relativization +
format_directory_display max_width=0 (codex_status_card);
guardian aggregate + retry-header take-once surface
(codex_status_indicator_surface); is_press/
bindings_is_pressed/ctrl_alt surface (codex_key_hint).
Exclusions / long-tail truncation: tests/suite vt100/PTY
64 with PTY+differential routes, 1,890 assert_snapshot!
call sites with the golden census, tokio app/chatwidget
integration residual registered by category in
codex_unit_test_verdicts (not enumerated), windows/macos
cfg arms not fake-mapped on Linux.  Closed completeness
occurrence sequences not re-counted.
Journey criteria pinned in-process: empty state composer
anchor + no approval rows, error state esc-cancel queue
clear, approval overlay bottom-anchored and frame-stable
across re-renders with no Working row, Working spinner
10-frame 100ms cycle + delay blank + reduced static,
option-3 = Accept_for_session decision; PTY harness
probe verified empty composer, overlay, option 3 and
second-turn no-ask (Working row not captured: mock turn
is instant, spinner pinned in-process).  selftest +18
checks this round (654 -> 672 before parallel lines).
ococ overlap registered only; no replacement.  Only
occx/lib/tui/ files changed; not pushed.

### Unit-test surface second expansion (tui line, 2026-12-26)

Denominator 7,407 tests in 717 files.  Registered
131 -> 171 (+40 across 15 clusters), residual 7,236;
no cross-track sums.  Pins in
codex_unit_test_consent_version_surface_checks (808
lines, semantic 1:1, form not copied), fail-open
first: keymap consent 2 + unicode consent boundary 1,
security_setup 1, safety_buffering 2, backend_banners
2, workspace_messages 2, session_queue_commands 1,
assistant_directives 6, terminal_hyperlinks 2,
notifications 3, clipboard_html 2, app_command 2,
app_server_approval_conversions 2, network_policy 1,
update_versions 11.  Lion four-way classification:
pure semantic 40 pinned; mock IO frozen (network
shared-client revocation 1, MCP elicitation consent
overlay 1, resume_permissions config build 1);
blocked/platform windows/macos cfg arms not
fake-mapped on Linux; implementation detail / golden
frozen (clipboard_html snapshots 2 + table-fence
preference 1, hyperlink 50k-token perf 2, decorated
emoji buffer marking 1, cursor-sentinel remap 1).
PTY frame-sequence criteria remain the first
expansion journey pins (approval overlay
bottom-anchored/frame-stable, Working spinner cycle,
option-3 session decision); none counted here.
True differences fixed (assertions not weakened):
consent non-ASCII validation had no executable
surface, added validate_consent_bindings over resolved
strokes incl. chord/leader prefixes
(codex_keymap_runtime_surface);
safety_retry_fork_point accepted an in-progress
previous turn; backend banner blank checks were
ASCII-trim where upstream is Unicode trim (NBSP-only
title/slug accepted); session queue unknown-variant
prefix compared at 46 bytes and never matched the
51-byte upstream prefix; security_notice_valid,
workspace headline selection, granted permission
profile conversion (Deny/special entries never
downgraded to legacy read/write), network
destinations (missing field grants nothing, server
rules cannot widen local restrictions) and
app-command debug redaction had types/plans but no
executable semantics, now transcribed.  Consistent:
assistant_directives grammar/budget, hyperlink
oversized/delimiter, notifications table, clipboard
HTML event policy, update_versions semver/notice.
selftest 707 checks ok (dune build -j 2, separate
build dir; +18 checks this round).  ococ overlap
registered only; no replacement.  Only
occx/lib/tui/ files changed; not pushed.

### Unit-test surface third expansion (tui line, 2026-12-26)

Largest remaining pure cluster src/bottom_pane (1,293
of 7,407; chatwidget 1,473 and app 1,409 are larger but
tokio-integration/snapshot dominated).  Census chunk =
first 720 bottom_pane tests in path order
(app_link_view.rs .. hooks_browser_view.rs, 43 files
with tests), each classified in
codex_unit_test_bottom_pane_census (814 lines): pure
semantic 445, snapshot golden 182, mock IO 50, render
frame 42, platform blocked 1.  Census classification
alone does not reduce the residual.  Executable
semantic pins this round: 136 (124 pure semantic + 8
mock-IO + 4 snapshot tests pinned on their state-machine
assertion semantics only), in
codex_unit_test_bottom_pane_checks (1,539 lines,
semantic 1:1, form not copied), fail-open first:
approval overlay 16, app-link trust rejection 12,
hooks-browser trust 10, parent-owned input gate 2,
slash shutdown completion 10, command popup 12, history
search 8, composer plain semantics 38 + agents
navigation 2 + blockquote paste 4 + embedded 1 + popup
dismissed-token identity 3, history dedupe/search 2,
custom prompt prefill 7, feedback view/note 7, effort
ignition 4.  Registered 171 -> 307, residual
7,236 -> 7,100; no cross-track sums.  Honest count:
the 700 target was the census chunk, not pins; 584 of
the chunk stay frozen by category (snapshot golden /
mock IO / render frame / platform blocked) or as
unpinned pure semantic (321), registered in
codex_unit_test_verdicts bottom_pane_clusters, not
fake-cleared.  New production state machines:
codex_app_link_view (https-only, host required, no
embedded credentials, codex_apps auth URL must be a
chatgpt host), codex_hooks_browser_view
(untrusted/modified hooks never active or toggleable,
trust records current hash without changing enablement,
managed hooks not toggleable), codex_feedback_view,
codex_custom_prompt_view (background prefill never
overwrites typing/paste, even after deletion).
True differences fixed (assertions not weakened):
shutdown commands had an implicit popup selection and
Enter dispatched from a prefix; slash completion
tail/cursor rules (inline-arg keeps draft tail, others
drop it, shutdown keeps tail without adding a space);
Esc/Tab/Enter dispatch (empty shell Esc exit,
exact-shutdown Tab submit/queue, queue_submissions
respected, menu dispatch keeps draft, paste-placeholder
edit cleanup); unknown slash with a path or leading
space was a command error instead of literal text;
history search lost draft/cursor on Esc/Ctrl+C and
no-match; blockquote paste unimplemented; quit/btw
shown in the empty slash filter; parent-owned threads
had no input gate (now fail-closed, local commands
only); DuringTask::Disable commands dispatched while a
task ran; large-paste numbering reused suffixes and
pending-paste cleanup substring-matched (deleted first
paste stayed alive via the surviving #2 label); Tab
submitted bang shell commands while idle and refused
to queue them while running; slash-led queue validated
unknown commands; leading-space/exposed bang queued as
shell instead of Literal; bash mode recomputed from
text so deleting a prefix exposed a bang as shell mode
(now stateful, entered only by typing ! first); image
numbering did not reuse freed numbers; cursor inside an
atomic element edited its interior (now nearest-edge
semantics).  Journey/empty/error states covered by the
approval, parent-owned, history-search and custom
prompt pins; PTY frame pins remain the first-expansion
set, none re-counted.  selftest 845 checks ok (707
baseline + 136 pins + census registry + verdicts
registry; dune build -j 2, separate build dir).
ococ overlap registered only; no replacement.  Only
occx/lib/tui/ files changed; not pushed.

### Unit-test surface fourth expansion (tui line, 2026-12-26)

Second/final bottom_pane census chunk: remaining 573
tests in path order (list_selection_view.rs ..
warnings_view_tests.rs, 43 files with tests), classified
in codex_unit_test_bottom_pane_tail_census (670 lines):
pure semantic 371, snapshot golden 148, render frame 47,
mock IO 7, platform blocked 0.  With round three the
bottom_pane census closes at 1,293 of the 7,407
denominator.  Census classification alone does not
reduce the residual.  Executable semantic pins this
round: 123 in codex_unit_test_bottom_pane_tail_checks
(1,682 lines, semantic 1:1, form not copied), fail-open
first: MCP elicitation 16 + consent 1 (ambiguous
non-ASCII control binding cannot accept, persist meta,
exact integer numeric bounds, FIFO queue, resolved
dismissal without events), request_user_input 34
(uncommitted/highlighted/draft answers submit empty,
queue/dismiss/interrupt discarding queue,
auto-resolution 60s+60s expiry empty answer map, notes
focus rules, is_other row), slash_commands gating 16
(disabled worktree/dot/voice/goal do not resolve;
side-conversation and token-activity lookup rules),
user_verification 3 (cancel before/during, matching
dismissal only, fullscreen without deciding), warnings
3 (copy current only, unvisited pages never dismissed,
keep owns k), status_line_setup 11, title_setup 11,
list_selection_view 11, textarea 10,
multi_select_picker 3, mentions search_catalog 3,
pending_thread_approvals 1.  Already registered inside
this chunk from earlier rounds (paste_burst 5,
scroll_state 2, request_user_input 3, textarea 6) not
re-counted.  Registered 307 -> 430, residual
7,100 -> 6,977; no cross-track sums.  Rest of chunk
stays frozen by census category (snapshot golden /
render frame / mock IO) or as unpinned pure semantic,
registered in codex_unit_test_verdicts
bottom_pane_tail_clusters, not fake-cleared.
New production state machines:
codex_slash_command_gating (BuiltinCommandFlags gating
was missing: disabled commands resolved for dispatch),
codex_mcp_elicitation_view (schema parse with BTreeMap
field order, approval-action fallback, tool
suggestion/display params, numeric validation,
submit/decline/cancel with persist meta, queue/dismiss,
consent binding validation),
codex_request_user_input_overlay (FIFO queue, committed
flags, auto-resolution, resolved dismissal),
codex_user_verification_view, codex_warnings_view.
True differences fixed (assertions not weakened):
option_rows always appended "None of the above" even
when is_other=false; status-line item ids had no parse
surface (legacy aliases, task-progress, picker alias
first-position, preview placeholders); textarea
set_text_clearing_elements (cursor clamp, not end) and
home/end move-up/down variants missing; list keymap
defaults were wrong (plain h/l horizontal, g/G jump,
ctrl+c cancel; upstream Left/Right+Ctrl-H/L, Home/End,
Esc) and number-shortcut accept never fired
(dangling-else in select_shortcut, last-selected lost
on dismiss-on-select).  selftest 970 checks ok (845
baseline + 123 pins + census registry + verdicts
registry; dune build -j 2, separate build dir).
ococ overlap registered only; no replacement.  Only
occx/lib/tui/ files changed; not pushed.

### Unit-test surface fifth expansion (tui line, 2026-12-26)

Main-path chunk after bottom_pane closed: chatwidget
composer_submission 88 + approval_requests 10 +
input_queue 2 + interrupts 3 + slash_command_args 2 =
105 of 7,407, classified in
codex_unit_test_chatwidget_main_path_census: pure
semantic 73, mock IO 19 (cloud/dot/reconnect handoff),
render frame 8, snapshot golden 5, platform blocked 0.
Census alone does not reduce the residual.  Executable
semantic pins this round: 58 in
codex_unit_test_chatwidget_main_path_checks (semantic
1:1, form not copied), fail-open first: parent-owned
blocks direct input/slash/shell/settings shortcuts and
preserves queued input + initial prompt, archived view
preserves pending steer and initial prompt, hidden-shell
paste stays literal through history/queue/queue-edit/
interrupt/image-rejection/unavailable-model restores
and colliding draft paste, approval write-stdin subject
never leaks terminal input, network approval target /
session / one-time / canceled wording, queue preview
categories, clear, drain pause after pending compact,
edit-most-recent with unbound no-fallback, placeholder
remap by label and byte range, mention selection
(selected duplicate skill, plugin does not suppress
skill, inaccessible app ignored), display flattening
with IDE context hidden, provider-error steer/initial
recovery.  Snapshot/render entries pinned on wording/
state assertion only (lion D).  Registered 430 -> 488,
residual 6,977 -> 6,919; no cross-track sums.  Rest of
chunk stays frozen by census category or as unpinned
pure semantic, not fake-cleared.  New production state
machine codex_chatwidget_submission_queue_state
(queue categories/drain gate/enter gate/interrupt
restore/remap/mention/display/approval subject).
True differences fixed (assertions not weakened):
history-cell approval decision line space-joined the
command (leaked bash -lc wrapper + embedded newlines,
no 80-grapheme truncation), network one-time approval
said "this request" vs upstream "this time", denied
wording and empty-command fallback missing, network
policy amendment wording invented; aligned to
approvals.rs.  Journey criteria: empty/error states via
empty-enter, modal/disabled/shift-enter remote-image
gates and parent-owned/archived journey pins; PTY
spinner/overlay frame pins remain the first-expansion
set, none re-counted.  selftest 1034 checks ok (58 pins + census +
verdicts registry this round; dune
build -j 2, separate build dir).  ococ overlap
registered only; no replacement.  Only occx/lib/tui/
files changed; not pushed.

### Unit-test surface sixth expansion (tui line, 2026-12-26)

Main-path chunk after chatwidget composer submission:
slash_commands 160 + permissions 54 = 214 of 7,407,
classified in
codex_unit_test_chatwidget_slash_permission_census:
pure semantic 116, mock IO 10, render frame 26,
snapshot golden 48, platform blocked 14 (windows
sandbox arms, not fake-mapped on Linux).  Census alone
does not reduce the residual.  Executable semantic pins
this round: 72 in
codex_unit_test_chatwidget_slash_permission_checks,
fail-open first: disabled pets silent (typed + queued
alias), side-conversation / review-mode / task-blocked
dispatch rejected with verbatim messages, session-switch
blocking (pending submission, unresumable busy),
live-queue blocking (parent-owned, persistent turn,
review draft images), queued slash submit classification
(unknown info + continue, path-name literal, persistent
unavailable, no-inline-args literal, service-tier) and
the full queued drain table (continue set, modal/pending
stop with status-view exception, cd/worktree/goal-side),
local recall (recognized recorded, unrecognized not),
ctrl-D modal gate, goal controls/objective/no-thread
queue, usage availability messages + views, raw/pwd/rc/
keymap/voice/mcp/pets/export/resume/rename inline arms
with verbatim usage errors, archive/delete/logout
confirmations, parent-owned compact, permission
selection (unknown/disabled/auto-review rejected,
ask/approve aliases, custom/server-only named, full
access always confirms), popup order + empty catalog,
preset matching, disabled-row navigation/shortcut,
diff-profile local-daemon workspace matching and PR
lookup skip.  Registered 488 -> 560, residual
6,919 -> 6,847; no cross-track sums.  Rest of chunk
stays frozen by census category or as unpinned pure
semantic (persistent-mode catalog, copy-picker
navigation/clipboard, rename suggestion race), not
fake-cleared.  New production state machine
codex_chatwidget_slash_permission_state (dispatch gates,
queued drain, goal/usage/inline arms, permission
selection/popup/preset, workspace permissions).
True differences fixed (assertions not weakened):
dispatch had no executable gate, queued slash had no
drain table, inline arms had no usage-error surface,
permission selection had no rejection path.  Journey
criteria: empty/error states via goal/usage/mcp
no-thread and invalid-arg pins, modal gate via ctrl-D
and queued-drain modal stop; PTY spinner/overlay frame
pins remain the first-expansion set, none re-counted.
selftest 1108 checks ok (1034 baseline + 72 pins +
census + verdicts registry; dune build -j 2, separate
build dir).  ococ overlap registered only; no
replacement.  Only occx/lib/tui/ files changed; not
pushed.

### Unit-test surface seventh expansion (tui line, 2026-12-26)

Main-path chunk after chatwidget slash + permissions:
plan_mode 65 + exec_flow 54 + review_mode 44 = 163 of
7,407, classified in
codex_unit_test_chatwidget_plan_exec_review_census:
pure semantic 106, mock IO 0, render frame 14,
snapshot golden 43, platform blocked 0 (no windows
arm in this chunk; plugin-link/catalog entries classify
on their state assertion, the fetch itself stays
unpinned, not fake-cleared).  Census alone does not
reduce the residual.  Executable semantic pins this
round: 81 in
codex_unit_test_chatwidget_plan_exec_review_checks
(plan 35, exec 23, review 23), fail-open first: plan
popup gating (replay, queued, no proposed plan, steer
after plan, rate-limit pending, duplicate shown),
clear-context disabled without default mode or a
non-blank approved plan, mode switch blocked mid-turn
with verbatim error, unavailable model blocks submit,
reasoning scope prompt rules (no-change / matching-plan
different-global / shortcut / model switch), orphan
exec end uses event command and never flushes a running
exploring cell (completed exploring flushes first,
overlap not orphan), multiline prefix hides the
execpolicy option, patch modal omits command line and
diff summary, untrusted patch shows approval modal,
review prompt item never rendered, esc with review
queued steers warns without interrupting, empty custom
review prompt never sends, budget-limited completion
restores queued input without submitting, ctrl-C
caps-lock / double-press-disabled / draft recovery.
Snapshot/render entries pinned on wording/state
assertion only (lion D).  Registered 560 -> 641,
residual 6,847 -> 6,766; no cross-track sums.  Rest of
chunk stays frozen by census category (frame/golden
format) or as unpinned pure semantic (plugin link
catalog, replay rendering, copy adjacency), not
fake-cleared.  New production state machine
codex_chatwidget_plan_exec_review_state (plan popup
items/gate, mode submit/cycle, reasoning scope,
notification merge, exec lifecycle/orphan/wait status,
review banner/steer routing/interrupt restore).
True differences fixed (assertions not weakened): plan
popup had no executable gate, clear-context had no
disabled-reason surface, mode switch had no mid-turn
block, orphan exec end had no exploring-cell
protection, review steer routing and interrupt restore
ordering had no executable state.  Journey criteria:
empty/error states via unavailable-model, no-plan and
empty custom prompt pins; overlay gate via plan popup
and approval modal pins; PTY spinner/overlay frame
pins remain the first-expansion set, none re-counted.
ococ overlap registered only; no replacement.  Only
occx/lib/tui/ files changed; not pushed.
selftest 1191 checks ok (1108 baseline + 81 pins +
census + verdicts registry; dune build -j 2, separate
build dir).

### Unit-test surface eighth expansion (tui line, 2026-12-26)

Main-path chunk after chatwidget plan + exec + review:
questions 45 + question turn-end 10 + question
notifications 4 + guardian 15 + MCP startup 32 = 106 of
7,407, classified in
codex_unit_test_chatwidget_question_guardian_mcp_census:
pure semantic 83, mock IO 4 (reconnect/desktop/mention
lookup/snapshot replay harness), render frame 8,
snapshot golden 11, platform blocked 0 (no windows/
macOS arm in this chunk).  Census alone does not reduce
the residual.  Executable semantic pins this round: 91
in codex_unit_test_chatwidget_question_guardian_mcp_checks
(questions 41, turn-end 8, notifications 4, guardian 12,
MCP startup 26), fail-open first: unavailable/blocked/
disconnected send keeps the answer and skip obeys the
delivery lock, blank answers never submit, oversized
replies rejected whole with JSON-escaped length counting
toward the 1<<20 limit, question titles never attach
skills and empty-title recall never queues a command,
blocked/archived views never recall over a draft,
receipt cannot turn visible next into send, guardian
approval silent vs denial/timeout surfacing with
recent-denial ring (dedup, cap 10, newest first), and
pending MCP startup neither blocks queued follow-up/
slash/compaction nor unblocks foreground review/shell/
compaction, with lag settlement (explicit cancellation,
failure-after-lag incomplete-not-interrupted, identical
failure recheck, late/completed failure no reopen/no
carry-over, next start reactivates).  Snapshot/render
entries pinned on state/wording only (lion D).
Registered 641 -> 732, residual 6,766 -> 6,675; no
cross-track sums.  Rest of chunk stays frozen by census
category (frame/golden format, vim/history editor
rendering, spacing layout) or as unpinned pure semantic
(markdown transcript equality), not fake-cleared.  New
production state machine
codex_chatwidget_question_guardian_mcp_state.  True
difference fixed (assertions not weakened):
Codex_async_question_state.truncate_text kept a bare
30-grapheme prefix for async-question notification
titles where upstream text_formatting::truncate_text
keeps max-3 graphemes + "..." (27 + "..." at limit 30;
"he..." at limit 5); now delegates to
Codex_precision_table_text.truncate_text and the prior
wrong pin corrected to the upstream value.  Journey
criteria: empty/error states via blank/oversized/
disconnected/blocked question pins and MCP lag arms;
overlay gate via archived/blocked recall pins; PTY
spinner/overlay frame pins remain the first-expansion
set, none re-counted.  ococ overlap registered only; no
replacement.  Only occx/lib/tui/ files changed; not
pushed.
selftest 1284 checks ok (1191 baseline + 91 pins + census
+ verdicts registry; dune build -j 2, separate build
dir).

### Unit-test surface ninth expansion (tui line, 2026-12-26)

Main-path chunk after chatwidget questions + guardian +
MCP startup: app_server 53 + usage 35 +
startup_submission 13 = 101 of 7,407, classified in
codex_unit_test_chatwidget_appserver_usage_startup_census:
pure semantic 85, mock IO 5 (image-prep/voice/cloud/
connecting/hidden-member harness), snapshot golden 10,
platform blocked 1 (windows path arm in thread
settings, not fake-mapped on Linux).  Census alone does
not reduce the residual.  Executable semantic pins this
round: 101 in
codex_unit_test_chatwidget_appserver_usage_startup_checks
(app_server 53, usage 35, startup 13), fail-open first:
invalid install/elicitation URLs declined (file/http/
custom/credentialed/not-a-URL; only clean https opens),
safety-buffering retry never enables Daybreak, never
offered in side conversation, confirmation closes on
turn completion/response start/hidden update while
keep-waiting preserves retry, hidden/stale/historical
updates ignored, reset redemption idempotent
(AlreadyRedeemed success, retry reuses idempotency key,
wrong key never starts consumption, only one pending
confirmation), in-flight redemption undismissable yet
Ctrl-C quits, no-credit clears stale count, failed
post-consume refresh drops stale count, account change
invalidates pending reset requests and usage-menu
refresh, clearing pending hint preserves in-flight
redemption, results update popup beneath overlay, and
confirmed startup draft submits exactly once only when
session/model/destination/protected-view gates clear,
with edit/disconnect/parent-owned/merged destination
cancelling without losing the draft, escape/voice
cancelling before dispatch, initial-prompt recall
preceding cross-session history (slash recall
space-prefixed, rejected initial not recorded).
Snapshot entries pinned on state/wording only (lion D);
golden format and the windows path arm stay frozen, not
fake-cleared.  Registered 732 -> 833, residual
6,675 -> 6,574; no cross-track sums.  New production
state machine
codex_chatwidget_appserver_usage_startup_state, reusing
Codex_safety_buffering_state wording/learn-more URL and
Codex_app_link_view.validate_external_url (https-only,
host required, no embedded credentials) rather than
duplicating them.  No true difference found in the
reused production code this round (assertions not
weakened); the missing executable surface was the
app-server/usage/startup decision layer itself, now
transcribed.  Journey criteria: empty/error states via
known-zero reset, no-credit, invalid URL and rejected
initial prompt pins; overlay gate via protected-view
startup wait and beneath-overlay reset pins; PTY
spinner/overlay frame pins remain the first-expansion
set, none re-counted.  ococ overlap registered only; no
replacement.  Only occx/lib/tui/ files changed; not
pushed.
selftest 1387 checks ok (1284 baseline + 101 pins +
census + verdicts registry; dune build -j 2, separate
build dir).

### Unit-test surface tenth expansion (tui line, 2026-12-26)

Main-path chunk after chatwidget app_server + usage +
startup_submission: popups_and_settings 99 of 7,407,
classified in
codex_unit_test_chatwidget_popups_settings_census:
pure semantic 47, mock IO 2 (tempdir config harness),
snapshot golden 50, platform blocked 0 (no
windows/macOS arm in this chunk).  Census alone does
not reduce the residual.  Executable semantic pins this
round: 99 in
codex_unit_test_chatwidget_popups_settings_checks,
fail-open first: experimental plan mode ignored on
startup, disabled plugins never open (check
disabled/failed/stale arms), marketplace upgrade/remove
exactly-once events with backend failure wording,
admin-disabled plugins never install or toggle,
admin-installed has no uninstall, remote plugins
without an uninstall identity never uninstall, local
share context read-only, description fallback blank
suppresses later fields, search/tab/toggle interaction
(space never toggles uninstalled or during search,
configured Tab hides hint, stale toggle results
ignored, failed toggle reverts), apps partial snapshots
never replace the full cache, failure keeps full /
falls back to installed / generic failure without
leaking backend status, inaccessible or disabled apps
never callable mentions, stale-account connector and
model replies rejected whole, model refresh rejects
obsolete/account-boundary/error/empty/identical
replies while preserving highlight by slug, dismissal,
reasoning submenu and service-tier controls, reasoning
shortcuts raise/lower one step, reach Max in default
and plan modes, never silently enter Ultra (verbatim
notice), clear armed quit, ignored with model popup
open, advanced-only requires explicit selection while
single non-advanced applies automatically, Ultra warns
only at >=8 multi-agent threads, and feedback never
shares before every disclosure page renders or when no
destination exists (verbatim notices).  Snapshot
entries pinned on state/wording only (lion D); golden
format stays frozen, not fake-cleared.  Registered
833 -> 932, residual 6,574 -> 6,475; no cross-track
sums.  New production state machine
codex_chatwidget_popups_settings_state.  No true
difference found in reused production code this round
(assertions not weakened); the missing executable
surface was the popups/settings decision layer itself,
now transcribed.  Journey criteria: empty/error states
via no-match search, empty marketplace, apps failure
and empty model choices pins; overlay gate via
admin-disabled, protected feedback consent and
model-popup reasoning shortcut pins; PTY
spinner/overlay frame pins remain the first-expansion
set, none re-counted.  ococ overlap registered only;
no replacement.  Only occx/lib/tui/ files changed; not
pushed.
selftest 1488 checks ok (1387 baseline + 99 pins +
census + verdicts registry; dune build -j 2, separate
build dir).

### Unit-test surface eleventh expansion (tui line, 2026-12-27)

Main-path chunk after chatwidget popups + settings:
composer_submission 88 + side 13 = 101 of 7,407,
classified in
codex_unit_test_chatwidget_composer_side_census:
pure semantic 79, mock IO 5 (clipboard/tempdir/image
preparation harness), snapshot golden 17, platform
blocked 0 (no windows/macOS arm in this chunk).
Census alone does not reduce the residual.  Executable
semantic pins this round: 101 in
codex_unit_test_chatwidget_composer_side_checks,
fail-open first: hidden-shell paste stays literal on
direct/history-recall/queued/queue-edit/interrupt/
image-rejection/unavailable-model/pre-session/handoff
paths and a rejected paste preserves a colliding draft
paste, parent-owned threads block every direct input
and settings entry point without submitting and
preserve queued/initial input, modal/disabled/
shift-enter never submit remote-only drafts,
inaccessible app mentions never bind, image
preparation failure restores the full input without
submitting and preparation preserves pending input
across cloud-loss/model-change/escape/parent-owned/
interrupt/disconnect arms, unconfirmed reconnect
submissions are never resent (verbatim notice) and a
pending compact keeps the queue paused, cloud recovery
fills gaps without replacing the active copy, and side
threads reject rename/non-side slash/review-mode
aliases/pre-session btw with verbatim wording and no
op while bare aliases start empty (Reuse) and forked
questions start New.  Snapshot entries pinned on
state/wording only (lion D); golden format stays
frozen, not fake-cleared.  Registered 932 -> 1,033,
residual 6,475 -> 6,374; no cross-track sums.  New
production state machine
codex_chatwidget_composer_side_state.  No true
difference found in reused production code this round
(assertions not weakened); the missing executable
surface was the composer-submission/side decision
layer itself, now transcribed.  Journey criteria:
empty/error states via empty-enter, disconnected
/exit, image-prep failure and unconfirmed-reconnect
pins; overlay gate via modal/parent-owned/archived
pins; PTY spinner/overlay frame pins remain the
first-expansion set, none re-counted.  ococ overlap
registered only; no replacement.  Only occx/lib/tui/
files changed; not pushed.
selftest 1591 checks ok (1488 baseline + 101 pins +
census + verdicts registry; dune build -j 2, separate
build dir).

### Unit-test surface twelfth expansion (tui line, 2026-12-27)

Main-path chunk after chatwidget composer submission +
side: history_replay 37 + status_surface_previews 23 +
thread_usage 21 + status_command 20 = 101 of 7,407,
classified in
codex_unit_test_chatwidget_history_status_census:
pure semantic 71, mock IO 6 (hostname / billing-refresh /
remote-auth harness), snapshot golden 24, platform
blocked 0 (no windows/macOS cfg arm in this chunk; the
D:\ path arm is a plain string).  Census alone does not
reduce the residual.  Executable semantic pins this
round: 101 in
codex_unit_test_chatwidget_history_status_checks,
fail-open first: replayed review/delegated/explicit/
nested prompts never seed composer history, failed turns
preserve overload warnings between retries, retryable
replay keeps Working with no history insert, thread-
closed replay never exits the TUI, reasoning raw hidden
unless enabled, MCP stays Calling until completion,
stale billing/status replies rejected whole (replacement
widget, rolling quota, account update), transient zero
cost/credits never erase fresh estimates, settlement
waits for every selected surface and requires a request
started after turn completion, bounded retry/settlement
polling stops, deselect cancels polling but preserves
the status cache, and account/thread change dismisses
the status modal and rejects its in-flight refresh.
Snapshot entries pinned on state/wording only (lion D);
golden format stays frozen, not fake-cleared.
Registered 1,033 -> 1,134, residual 6,374 -> 6,273; no
cross-track sums.  New production state machine
codex_chatwidget_history_status_state, reusing
Codex_status_card cost/credit formatting (verified
identical to upstream status/thread_usage.rs, incl.
sub-cent and negative-None arms).  No true difference
found in reused production code this round (assertions
not weakened); the missing executable surface was the
history-replay/status decision layer itself, now
transcribed.  Journey criteria: empty/error states via
stream-error Idle, unavailable rate-limit/USD omission
and unsupported-plan omission pins; overlay gate via
status-modal dismiss/copy/shortcut pins; Working header
pinned in-process, PTY spinner/overlay frame pins remain
the first-expansion set, none re-counted.  ococ overlap
registered only; no replacement.  Only occx/lib/tui/
files changed; not pushed.
selftest 1694 checks ok (1591 baseline + 101 pins +
census + verdicts registry; dune build -j 2, separate
build dir).

### Unit-test surface thirteenth expansion (tui line, 2026-12-27)

Next high-risk cluster after history/status: realtime
voice handoff_privacy 12 + handoffs 9 + lifecycle 32 +
transcripts 29 + speech_recovery 15 + caption_replay 8
= 105 of 7,407, classified in
codex_unit_test_chatwidget_realtime_voice_census:
pure semantic 59, mock IO 24 (lifecycle peer/offer/
audio/session-lock harness), snapshot golden 22,
platform blocked 0 (no windows/macOS cfg arm in this
chunk).  Census alone does not reduce the residual.
Executable semantic pins this round: 105 in
codex_unit_test_chatwidget_realtime_voice_checks,
fail-open first: private voice commentary/reasoning/
analysis never renders or speaks, stale handoffs never
revive via late/duplicate/over-limit transcripts,
delegated work speaks only its completed final answer
once, voice cannot start in a side conversation, on a
parent-owned thread, or under a session lock, startup
retry happens at most once and only for a pre-peer
transport close (never other errors or active
sessions), queued speech is bounded (16 deliveries,
64 KiB item, 512-byte turn id, upstream constants) and
invalidated by newer input, and old/done-only captions
cannot retire a newer answer.  Snapshot entries pinned
on state/wording only (lion D); golden format stays
frozen, not fake-cleared.  Registered 1,134 -> 1,239,
residual 6,273 -> 6,168; no cross-track sums.  New
production state machine
codex_chatwidget_realtime_voice_state.  No true
difference found in reused production code this round
(assertions not weakened; existing realtime files are
constant inventories with no decision layer to
diverge); the missing executable surface was the
realtime voice decision layer itself, now transcribed.
Journey criteria: empty/error states via empty late
completion, audio/startup failure wording and bounded
queue overflow pins; overlay gate via reduced-motion
caption and empty-completion overlay invalidation
pins; PTY spinner/overlay frame pins remain the
first-expansion set, none re-counted.  ococ overlap
registered only; no replacement.  Only occx/lib/tui/
files changed; not pushed.
selftest 1801 checks ok (1694 baseline + 105 pins +
census + verdicts registry; dune build -j 2, separate
build dir).

### Unit-test surface fourteenth expansion (tui line, 2026-12-27)

Fail-open cluster after chatwidget realtime voice: app
session_lifecycle_requests 66 + safety_buffering 14 +
side_chat_policy 13 + permission_selection 6 +
patch_approval 5 = 104 of 7,407, classified in
codex_unit_test_app_lifecycle_safety_census: pure
semantic 1, mock IO 73 (app-server/cloud/daemon
harness), snapshot golden 30, platform blocked 0 (no
windows/macOS cfg arm in this chunk).  Census alone
does not reduce the residual.  Executable semantic
pins this round: 104 in
codex_unit_test_app_lifecycle_safety_checks, fail-open
first: approve-for-me and permission selections apply
only to their confirmed thread, dynamic/MCP tools
dispatch only their own namespace with approval gating
and a verified caller (401/forged rejected, managed
requirements and taken names disable injection),
safety retry rejects unsupported permissions before
interrupting and preserves unconfirmed permissions,
patch approval accepts exactly once for its turn+item
identity, settled/replayed turns never reopen,
admitted input is never resent, side delete removes
only verified saved chats, and delete/archive/
directory change never take effect on failure (trust,
profile, MCP-loading and background-terminal blockers
verbatim).  Snapshot entries pinned on state/wording
only (lion D); golden format stays frozen, not
fake-cleared.  Registered 1,239 -> 1,343, residual
6,168 -> 6,064; no cross-track sums.  New production
state machine codex_app_lifecycle_safety_state.  No
true difference found in reused production code this
round (assertions not weakened); the missing
executable surface was the app lifecycle/safety
decision layer itself, now transcribed.  Journey
criteria: empty/error states via cloud recovery,
lost-access, provider-error and branch-failure pins;
overlay gate via patch-approval modal, deferred
startup protection and protected-reset pins; PTY
spinner/overlay frame pins remain the first-expansion
set, none re-counted.  ococ overlap registered only;
no replacement.  Only occx/lib/tui/ files changed; not
pushed.
selftest 1907 checks ok (1801 baseline + 104 pins +
census + verdicts registry; dune build -j 2, separate
build dir).

### Unit-test surface fifteenth expansion (tui line, 2026-12-27)

Main-path chunk after app lifecycle/safety: app
key_chords 47 + startup 39 + view_routing 29 = 115 of
7,407, classified in
codex_unit_test_app_key_startup_routing_census: pure
semantic 38, mock IO 63 (app-server/cloud/daemon/
clipboard harness), snapshot golden 13, platform
blocked 1 (macOS-only legacy agent-shortcut arm,
frozen and skip-counted, not fake-cleared).  Census
alone does not reduce the residual.  Executable
semantic pins this round: 114 + 1 visible skip pin in
codex_unit_test_app_key_startup_routing_checks,
fail-open first: physical Ctrl-C cancels an approval
but can never confirm full access or approve a
guardian denial through a list binding (non-ASCII
ctrl bindings rejected at keymap load), startup
protected requests block terminal input and draft
restore until drained, remotely resolved approvals
release the draft only after the last request,
auto-declined elicitations disarm quarantine,
another thread's buffered events are discarded and
resolved approvals never replay, subagent approvals
respect root ownership, activation presents only
ledger-pending requests, and parked views never leak
callbacks, account updates, history stores or queued
input across backends (unsubscribe only after child
and request finish, failed unsubscribe survives until
stream replacement).  Snapshot entries pinned on
state/wording only (lion D); golden format stays
frozen, not fake-cleared.  Registered executable
1,343 -> 1,457 (mapped 115 incl. 1 blocked frozen),
residual 6,064 -> 5,950; no cross-track sums.  New
production state machine
codex_app_key_startup_routing_state.  No true
difference found in reused production code this round
(assertions not weakened); the missing executable
surface was the app key/startup/routing decision
layer itself, now transcribed.  Journey criteria:
empty/error states via empty-thread chord draft,
sandbox setup lost/timeout verbatim notices,
thread-start failure and provider-error history pins;
overlay gate via approval/list modal, conversation-
only, sidebar chooser and startup protected-view
pins; PTY spinner/overlay frame pins remain the
first-expansion set, none re-counted.  ococ overlap
registered only; no replacement.  Only occx/lib/tui/
files changed; not pushed.
selftest 2024 checks ok (1907 baseline + 115 pins +
census + verdicts registry; dune build -j 2, separate
build dir).

### Unit-test surface sixteenth expansion (tui line, 2026-12-27)

Main-path chunk after app key chords + startup + view
routing: agents_overview 63 + agents_overview_discovery
23 = 86 of 7,407, classified in
codex_unit_test_app_agents_overview_discovery_census:
pure semantic 2, mock IO 51 (app-server/cloud harness),
snapshot golden 33, platform blocked 0 (the one
cfg(unix) symlink arm runs on this Linux host, nothing
skip-counted).  Census alone does not reduce the
residual.  Executable semantic pins this round: 86 in
codex_unit_test_app_agents_overview_discovery_checks,
fail-open first: overview actions route to the row's
owning backend never the selected one and colliding ids
are not adopted, stale reads never overwrite replayed
changes (lag restarts refresh), archived rows stay out
of browse and delayed dashboard pages until explicit
restore and an ambiguous archived resume never repeats,
resume never reapplies launch permissions (reviewer
override stays unset), restored permission profile
survives cd with no turn override, attach conflict
opens read-only and only explicit retry re-attaches,
failed root switch keeps background requests on the
active session with nothing dispatched, hidden
system/title threads never refresh, worktree-busy
swallows task action keys, cloud search filters every
page before title matching, canceled parked pages are
ignored, and revealed cloud tasks share the 32 cap with
explicit opens prioritized.  Snapshot entries pinned on
state/wording only (lion D); golden format stays
frozen, not fake-cleared.  Registered 1,457 -> 1,543,
residual 5,950 -> 5,864; no cross-track sums.  New
production state machine
codex_app_agents_overview_discovery_state, reusing
rows-grouping has_more/grouping-persistence/directory-
key and actions-discovery root-visibility/title-rank/
page-size rules rather than duplicating them.  One true
difference caught against the upstream model-grouping
navigation order (legacy no-model rows group last,
order 3/1/2/4) and fixed in the new state machine;
assertions not weakened.  First selftest run froze
1 failure (delayed-page archive inclusion after
unarchive inverted in the new state machine; root
fixed in production, pin unchanged), then green.
Journey criteria:
empty/error states via empty command center, resume/
refresh/action failure and older-server notice pins;
overlay gate via rename/offline vim-l, attach-conflict
read-only and worktree-busy pins; PTY spinner/overlay
frame pins remain the first-expansion set, none
re-counted.  ococ overlap registered only; no
replacement.  Only occx/lib/tui/ files changed; not
pushed.
selftest 2112 checks ok (2024 baseline + 86 pins +
census + verdicts registry; dune build -j 2, separate
build dir).

### Unit-test surface seventeenth expansion (tui line, 2026-12-27)

Main-path chunk after agents overview + discovery:
agent_center 29 + agents_overview_actions 20 + pins 3
+ preload 1 + usage 2 + action_progress 1 +
activity_groups 4 + agent_status_feed 2 +
agent_navigation 6 + sidebar_agent_status 4 = 72 of
7,407, classified in
codex_unit_test_app_agent_center_actions_census: pure
semantic 8, mock IO 35 (app-server/cloud harness),
snapshot golden 29, platform blocked 0 (no cfg
platform arms in this chunk, nothing skip-counted).
Census alone does not reduce the residual.  Executable
semantic pins this round: 72 in
codex_unit_test_app_agent_center_actions_checks,
fail-open first: modal delete consumes dashboard input
while archive progress accepts more archives, cloud
archive requires its connected login (no removal
without it), metadata editing swallows lifecycle
shortcuts, backspace edits text and never deletes,
fixed shortcuts yield to configured actions, rename
draft never transfers to a neighbour and rename target
survives leaving the filter, hidden tasks stay hidden
through activity/seed until explicit resume, preview
preload is owner/thread scoped and discarded on
discovery reset, usage discarded on account change or
reconnect, pin errors never leak the invalid id and a
failed save leaves the invalid file untouched, raw
reasoning never renders in the bounded status feed,
idle never overwrites an explicit sidebar outcome and
a delayed spawn never disables a running transcript.
Pure navigation pins (first-seen order, parent-owned
removal, picker-refresh generation rejecting pre-clear
responses, adjacent wrap, subtitle, active label) run
against the existing navigation module as-is; usage
incomplete-billing pin runs the existing
usage_lines_of_groups.  Snapshot entries pinned on
state/wording only (lion D); golden format stays
frozen, not fake-cleared.  Registered 1,543 -> 1,615,
residual 5,864 -> 5,792; no cross-track sums.  New
production state machine
codex_app_agent_center_actions_state, reusing
rows-grouping group ranks, actions-discovery pin/usage
rules and the navigation module rather than
duplicating them.  No true difference found in reused
production code this round (pin target Listed +
not-on-device = Shared verified against upstream
agents_overview_pins.rs; assertions not weakened).
First selftest run froze 1 failure (picker-refresh pin
discarded the finished state before the visibility
probe, so the outstanding refresh tracked the unknown
id; pin sequencing fixed to the upstream order,
production unchanged), then green.  Journey criteria:
empty/error states via no-matching-tasks, failed
worker, rejected delete and archive-failure wording
pins; overlay gate via modal delete, archive
confirmation number keys and metadata-editing pins;
spinner via starting/opening progress footer pins,
PTY frame pins remain the first-expansion set, none
re-counted.  ococ overlap registered only; no
replacement.  Only occx/lib/tui/ files changed; not
pushed.
selftest 2186 checks ok (2112 baseline + 72 pins +
census + verdicts registry; dune build -j 2, separate
build dir).

### Unit-test surface eighteenth expansion (tui line, 2026-12-27)

Input-gate cluster after agent center + overview
actions: resume_picker 95 + startup_draft 24 = 119 of
7,407, classified in
codex_unit_test_resume_picker_startup_draft_census:
pure semantic 45, mock IO 49 (app-server/cloud/tempdir
harness), snapshot golden 24, platform blocked 1
(windows AltGr cfg arm, frozen and skip-counted, not
fake-cleared).  Census alone does not reduce the
residual.  Executable semantic pins this round: 118 +
1 visible skip pin in
codex_unit_test_resume_picker_startup_draft_checks,
fail-open first: transcript loading consumes every
picker key except Esc (cancel/restore) and Ctrl-C
(exit), Enter/Ctrl-T on a row without a resolvable
thread id never resumes/opens (verbatim inline
errors), raw reasoning hidden unless enabled, remote
rows never locally cwd-filtered and remote params omit
the provider filter, an empty later db page ends the
listing without restart while an empty initial page
falls back once, density toggle survives persistence
failure with a visible error, search loads until match
or scan cap, and the startup draft never submits,
opens popups, attaches images or accepts input before
onboarding / the session picker own the screen while
cancellation always works and literal slash/@/$ text
is preserved.  Snapshot entries pinned on
state/wording only (lion D); golden format stays
frozen, not fake-cleared.  Registered executable
1,615 -> 1,733 (mapped 119 incl. 1 blocked frozen),
residual 5,792 -> 5,674; no cross-track sums.  New
production state machine
codex_resume_picker_startup_draft_state, reusing
run-state row display/search rather than duplicating
them.  No true difference found in reused production
code this round (assertions not weakened); the missing
executable surface was the resume/startup input-gate
decision layer itself, now transcribed.  Journey
criteria: empty/error states via metadata/transcript/
persistence inline-error and failed-new-session pins;
overlay gate via transcript-loading consumption and
protected onboarding/session-picker pins; spinner via
loading-transcript hint pin, PTY frame pins remain the
first-expansion set, none re-counted.  ococ overlap
registered only; no replacement.  Only occx/lib/tui/
files changed; not pushed.
selftest 2307 checks ok (2186 baseline + 119 pins +
census + verdicts registry; dune build -j 2, separate
build dir).

### Unit-test surface nineteenth expansion (tui line, 2026-12-27)

Keymap input-gate cluster after resume picker +
startup draft: keymap_setup 49 + keymap/chords 32
= 81 of 7,407, classified in
codex_unit_test_keymap_setup_chords_census: pure
semantic 58, mock IO 4 (bottom-pane stack /
paused-clock harness), snapshot golden 18, platform
blocked 1 (windows AltGr cfg arm, frozen and
skip-counted; the unix Ctrl-Z arm runs on this Linux
host).  Census alone does not reduce the residual.
Executable semantic pins this round: 80 + 1 visible
skip pin in codex_unit_test_keymap_setup_chords_checks,
fail-open first: Ctrl-C/Esc/Ctrl-Z/copy/quit strokes
never enter a chord (incl. base-layout non-ASCII
quit fallback and ctrl-shift-d), plain printable
prefixes outside Vim never intercept text input,
duplicate/shadowing/alias-equivalent chords are
rejected naming the conflicting action, the
conversation-only chord cannot silently replace
undo/voice while implicit leader defaults yield
instead of invalidating an existing keymap, leader
expansion is capped at 1024 with implicit defaults
filling the budget in registration order, dispatch
tokens never clear a pending chord, and context
change/timeout/Esc discards the prefix before the
next stroke routes (activity/warning local list
chords win over global copy).  Snapshot entries
pinned on state/wording only (lion D); golden format
stays frozen, not fake-cleared.  Registered
executable 1,733 -> 1,813 (mapped 81 incl. 1 blocked
frozen), residual 5,674 -> 5,594; no cross-track
sums.  New production state machine
codex_keymap_setup_chords_state, reusing capture
surface menu/edit/serialization/debug lines, catalog
summaries and chords-leader contexts/defaults/
inventory.  True differences caught against reused
production code and fixed in the new state machine:
catalog held 165 of 183 actions (18 feature-gated
rows missing), composer undo/redo defaults stale
(u/ctrl-r vs alt-z/f7, alt-shift-z/shift-f7), chord
matcher ignored contexts/timeout/persistence and
swallowed non-matching completions, list reserved
bindings held 2 of 4, action overlap missed composer
undo/redo-vs-Vim and side-pane-vs-list/pager
exceptions; assertions not weakened.  First
selftest runs froze 4 failures in sequence (redo row
selection in the pin, ctrl-shift-d copy/quit
reservation, side-toggle yield scope, activity
pending-actions pin stronger than upstream), each
root-fixed in production or pin sequencing, then
green.  Journey criteria: empty/error states via
unbound tab, stale replace-one, unknown action and
F25 capture error pins; overlay gate via picker
stays-open, action-menu dismiss flags, capture
Esc/Ctrl-C and submenu-drop pins; PTY spinner/overlay
frame pins remain the first-expansion set, none
re-counted.  ococ overlap registered only; no
replacement.  Only occx/lib/tui/ files changed; not
pushed.
selftest 2390 checks ok (2307 baseline + 81 pins +
census + verdicts registry; dune build -j 2, separate
build dir).

### Unit-test surface twentieth expansion (tui line, 2026-12-27)

Onboarding trust/auth + config cluster after keymap
setup + chords: onboarding auth 16 + trust_directory
10 + onboarding_screen 8 + welcome 3 + bedrock 4 +
gateway 3 + gcp 1 + activation_key 1 +
headless_chatgpt_login 3 = 49, plus
app/config_persistence 21 +
config_panel/config_panel_tests 16 +
app/config_panel_tests 8 = 45; total 94 of 7,407,
classified in
codex_unit_test_onboarding_config_census: pure
semantic 28, mock IO 46 (app-server/tempdir/
config-file/paused-clock harness), snapshot golden
20, platform blocked 0 (no windows/macOS cfg test
arm in this chunk; windows sandbox hint and gcp
windows command arm are data branches, nothing
skip-counted, nothing fake-cleared).  Census alone
does not reduce the residual.  Executable semantic
pins this round: 94 in
codex_unit_test_onboarding_config_checks, fail-open
first: directory trust never granted by release/
repeat/fragmented terminal response or buffered
Enter (digit fragment only highlights, Enter still
required), restricted acceptance/cancellation never
persists trust and persistence failure keeps the
step in progress with the error visible, forced
ChatGPT login disables API-key entry and save,
stale device-code attempts never update state or
error, held Enter needs a fresh confirmation to
save a prefilled key, AWS secrets masked (focused
reveals last char only), gateway creation only
highlights until explicit selection, cloud
requirements and the live application network
policy survive config reloads/rebuilds, an
overridden disabled guardian applies no auto-review
companions, resume keeps only explicit launch/
profile model overrides, and a config editor
handoff blocks panel input until acknowledged.
Snapshot entries pinned on state/wording only
(lion D); golden format stays frozen, not
fake-cleared.  Registered executable 1,813 ->
1,907 (mapped 94, blocked 0), residual 5,594 ->
5,500; no cross-track sums.  New production state
machine codex_onboarding_trust_config_state,
reusing auth surface options/cancel/suppress rules
and onboarding auth/trust keys/welcome constants
rather than duplicating them.  One true difference
caught against reused production code and fixed:
has_chatgpt_account omitted PersonalAccessToken, so
an existing non-OAuth ChatGPT login counted as not
signed in; assertions not weakened.  First selftest
runs froze 4 failures in sequence (narrow-link pin
harness filter, trust disclosure not wrapped at
picker width, gateway paste CRLF/tab sanitization,
leaving-ultra ephemeral plan effort), each
root-fixed in production or pin harness, then
green.  Journey criteria: empty/error states via
empty API-key/project entry, trust/gateway/gcp/
config save error wording pins; overlay gate via
stable panel height across groups, editor handoff
blocking and refresh-without-rebuild pins; spinner
via device-code animation-suppression and welcome
fixed-stage pins, PTY frame pins remain the
first-expansion set, none re-counted.  ococ overlap
registered only; no replacement.  Only
occx/lib/tui/ files changed; not pushed.
selftest 2486 checks ok (2390 baseline + 94 pins +
census + verdicts registry; dune build -j 2,
separate build dir).

### Unit-test surface twenty-first expansion (tui line, 2026-12-27)

App-server session + launch cluster after onboarding
trust/config: app_server_session 47 + lib_tests 42
= 89 of 7,407, classified in
codex_unit_test_app_server_session_launch_census:
pure semantic 30, mock IO 52 (app-server/cloud
channel, tempdir, socket, rollout harness),
snapshot golden 6, platform blocked 1 (windows
elevated-listener daemon probe arm, frozen and
skip-counted).  Dual caliber: A+B semantic pins 82
and D snapshot entries 6 reported separately, never
mixed; snapshot entries pinned on state/wording
only, golden format stays frozen, not fake-cleared.
Census alone does not reduce the residual.
Executable semantic pins this round: 88 + 1 visible
skip pin in
codex_unit_test_app_server_session_launch_checks,
fail-open first: legacy permission projection
rejects non-cwd write roots and any read/deny/glob
restriction it would discard, sandbox mode downgrades
non-cwd write to read-only and .git metadata write
is unsafe, remote/cloud thread params never carry
local paths or local settings, cloud turns leave
approval/permissions/model server-owned, workload
identity requires an embedded app server, Guardian
resume is rejected with the parent resume command,
remote current-cwd resume requires an explicit
override, session cwd without metadata is rejected,
and provider setup wizards never show for
custom-provider, forced-ChatGPT, authenticated,
remote or cloud setups (local daemon: bedrock only).
Registered executable 1,907 -> 1,995 (mapped 89
incl. 1 blocked frozen), residual 5,500 -> 5,412;
no cross-track sums.  New production state machine
codex_app_server_session_launch_state.  No true
difference found in reused production code this
round (no prior executable surface for these
decisions; assertions not weakened).  First builds
froze 4 compile errors in the new state machine
(record field-name inference, or-pattern binding,
canonicalize option shape), each root-fixed in
production, then green.  Journey criteria:
empty/error states via empty-catalog, account-error,
guardian, cwd and embedded-start failure pins;
overlay/isolation gate via picker-view namespace
and shutdown pins; history paging past hidden pages
at the 100-item limit, PTY frame pins remain the
first-expansion set, none re-counted.  ococ overlap
registered only; no replacement.  Only
occx/lib/tui/ files changed; not pushed.
selftest 2577 checks ok (2486 baseline + 89 pins +
census + verdicts registry; dune build -j 2,
separate build dir).

### Unit-test surface twenty-second expansion (tui line, 2026-12-27)

Approval-gate cluster after app-server session +
launch: approval_overlay 37 + mcp_server_elicitation
23 + app_link_view 23 = 83 of 7,407, classified in
codex_unit_test_approval_elicitation_link_census:
pure semantic 26, mock IO 35 (overlay key/channel
harness), snapshot golden 22, platform blocked 0
(windows foreign-path arm is a data branch; the
Linux arm runs, nothing skip-counted).  Dual
caliber: A+B semantic pins 61 and D snapshot
entries 22 reported separately, never mixed;
snapshot entries pinned on state/wording only,
golden format stays frozen, not fake-cleared.
Census alone does not reduce the residual.
Executable semantic pins this round: 83 in
codex_unit_test_approval_elicitation_link_checks,
fail-open first: list-cancel/Esc/Ctrl-C never
approve (Esc cancels elicitation even when decline
also binds Esc), hidden network-deny-forever
shortcut unbound, plain non-ASCII key never
approves, untrusted auth URLs (http, userinfo,
chatgpt.com suffix lookalikes) and generic URLs
(http, userinfo) rejected, resolved-elsewhere
dismissals emit nothing and non-matching dismissals
keep the view, generic external action resolves
without connector refresh while codex_apps install
refreshes.  Registered executable 1,995 -> 2,078
(mapped 83, blocked 0), residual 5,412 -> 5,329;
no cross-track sums.  New production state machine
codex_approval_elicitation_link_state, reusing
Codex_approval option labels, overlay-surface
permission-rule formatting and elicitation_exec
approval options.  True difference caught and
fixed in reused production code: elicitation
numeric_answer compared bounds as float, losing
precision above 2^53 (accepted 9007199254740992
against a 9007199254740993 minimum) and accepting
integer text beyond u64; now exact i128 less_than
1:1 with i64/u64 parse range and JSON number
grammar, assertions not weakened.  First selftest
runs froze 2 failures (apply-patch header dropped
the reason URL; history-cell wrap did not break
path tokens after '/'), each root-fixed in
production or pin construction, then green.
Journey criteria: empty/error states via empty
command, no-changes destination and numeric
validation pins; overlay gate via cancel/Esc/
fullscreen/open-thread pins; PTY frame pins remain
the first-expansion set, none re-counted.  ococ
overlap registered only; no replacement.  Only
occx/lib/tui/ files changed; not pushed.
selftest 2662 checks ok (2577 baseline + 83 pins +
census + verdicts registry; dune build -j 2,
separate build dir).

### Unit-test surface tui-support A-line expansion (2026-12-27)

App backend cluster (only src/app/tests/**, no
bottom_pane/chatwidget/history/transcript/analytics/
sidebar/top-level clusters touched): active_reconnect
9 + backend_banner_fallback 6 + backend_banner_
recovery 9 + backend_banner_startup 1 + backend_event
3 + backend_ownership 10 + backend_sessions 4 +
disconnect 7 + background_reconnect 1 +
navigation_reconnect 1 + background_exit 19 +
background_task_defaults 9 + archived_thread 3 = 82
of 7,407, classified in
codex_unit_test_app_backend_reconnect_exit_census:
pure semantic 5, mock IO 46 (app-server/cloud/daemon
harness), snapshot golden 30, platform blocked 1
(cfg(windows) disconnect editor arm, frozen and
skip-counted; windows sandbox/shell arms are data
branches, Linux arms run).  Dual caliber: A+B
semantic pins 51 and D snapshot entries 30 reported
separately, never mixed; snapshot entries pinned on
state/wording only (lion D), golden format stays
frozen, not fake-cleared.  Census alone does not
reduce the residual.  Executable semantic pins this
round: 81 + 1 visible skip pin in
codex_unit_test_app_backend_reconnect_exit_checks,
fail-open first: foreign backend never resumes,
unarchives or emits requests (same-id collision not
adopted, selected view reserves before registration,
release frees only unclaimed subscriptions), lost
mutation/initial replies never resubmit and queued/
unconfirmed work is held offline, stale banner
recovery is rejected by account/reset/rolling epoch
and fallback is generation/current-task gated with
permissions preserved, voice/editor retire before
reconnect, parked requests never hide disconnect,
background-exit menu never shows over draft, paste
burst, MCP startup, queued follow-up or a running
background side thread and detach never interrupts,
new-task defaults read the actual destination, fail
closed on read error and never widen to
danger-full-access/never, archived view blocks input
and retains the draft on recovery failure/writer
conflict.  Registered executable 2,078 -> 2,159
(mapped 82 incl. 1 blocked frozen), residual
5,329 -> 5,248; no cross-track sums.  New production
state machine codex_app_backend_reconnect_exit_state,
reusing registry first-owner-wins observe/owner_of
rather than duplicating it.  No true difference
found in reused production code this round
(assertions not weakened); the missing executable
surface was the backend reconnect/ownership/banner/
exit decision layer itself, now transcribed.
Journey criteria: empty/error states via unknown
initial thread, settings/read failure and archived
recovery-failure pins; overlay gate via background-
exit menu gating and disconnected command-center/
config pins; spinner/PTY frame pins remain the
first-expansion set, none re-counted.  ococ overlap
registered only; no replacement.  First selftest
run froze 1 failure (poll rotation selected a paused
source; root fixed in the new state machine, pin
unchanged), then green.  Only occx/lib/tui/
files changed; not pushed.
selftest 2746 checks ok (2662 baseline + 82 pins +
census + verdicts registry; dune build -j 2,
separate build dir).

### Unit-test surface tui support B expansion (config line supporting tui, 2026-12-27)

Bottom-pane list-selection / picker cluster after
approval gate: list_selection_view 43 +
multi_select_picker 7 + selection_popup_common 9 +
selection_picker_tests 6 + selection_tabs_tests 3 +
picker_usage_tests 5 + picker_hint_tests 2 +
selection_row_links_tests 1 + questions_tests 6 +
shortcut_overlay_tests 7 + skill_popup 7 +
skills_toggle_view 6 = 102 of 7,407, classified in
codex_unit_test_list_picker_selection_census: pure
semantic 56, mock IO 5 (tempdir/lock/channel harness),
snapshot golden 33, render frame 8, platform blocked 0
(cfg(not(windows)) palette and WSL paste arms are data
branches; Linux arms run, nothing skip-counted).  Dual
caliber: A+B semantic pins 61, D snapshot entries 33
and render-frame entries 8 reported separately, never
mixed; snapshot/frame entries pinned on state/wording
only (lion D), golden/frame format stays frozen, not
fake-cleared.  Census alone does not reduce the
residual.  Executable semantic pins this round: 102 in
codex_unit_test_list_picker_selection_checks, fail-open
first: disabled rows never accept or take number
shortcuts, secondary/toggle actions never fire while
search owns the key, configured cancel/move bindings
win over toggle keys, unbound C0 Ctrl-P/N never
navigate or type, enter with no matches cancels, and a
contended picker-usage lock never blocks later
selections.  Of the 102, 14 were already registered in
the fourth expansion (list_selection_view 11 +
multi_select_picker 3) and are not re-counted: net new
mapped 88.  Registered executable 2,078 -> 2,166
(mapped 102, prior 14, blocked 0), residual
5,329 -> 5,241; no cross-track sums.  New production
state machine codex_list_picker_selection_state,
reusing list-selection, multi-select reorder/rows and
picker-usage history surfaces.  True difference caught
and fixed in the new state machine: C0 Ctrl-P/Ctrl-N
bytes were matched raw against binding names, so a
remapped ctrl-p move-down never fired; now normalized
to ctrl bindings before dispatch, assertions not
weakened.  First isolated pin runs froze 12 failures in
sequence (theme subtitle threshold, wrap prefix
retention, multi page-vs-horizontal precedence, popup
truncation budget, emoji grapheme width, two-column
sound-mark cell padding, tiny-viewport scroll
mutation, short-browser chrome retention, tab-strip
wording, question-preview table/code/ellipsis,
short-pane queued bound, lowercase-expansion
highlights), each root-fixed in production or pin
wording, then green.  Journey criteria: empty/
no-matches, tiny/shrinking viewports, narrow widths,
overflow/clipping and lock-contention error states;
PTY frame pins remain the first-expansion set, none
re-counted.  ococ overlap registered only; no
replacement.  Only occx/lib/tui/ files changed; not
pushed.
selftest 2766 checks ok (2662 baseline + 102 pins +
census + verdicts registry; dune build -j 2, separate
build dir).

### Unit-test surface tui support round F (protocol line, 2026-12-27)

Top-level text cluster, net-new only after checking
COVERAGE/census against the first unit-test pass:
wrapping remaining 37 (47 minus 10 counted) +
mention_codec 21 + table_detect remaining 18 (30
minus 12 counted) + text_formatting 18 = 94 of 7,407,
classified in codex_unit_test_top_level_text_census:
pure semantic 94, mock IO 0, snapshot golden 0,
platform blocked 0 (windows-path center-truncate is a
data branch; the Linux arm runs, nothing
skip-counted).  Dual caliber: A+B semantic pins 94 and
D snapshot entries 0 reported separately, never mixed;
snapshot D caliber stays frozen.  Census alone does
not reduce the residual.  Executable semantic pins
this round: 94 in
codex_unit_test_top_level_text_checks, fail-open
first: malformed mention links rejected, saved links
in code stay literal, @-tokens never steal a later
tool binding, invalid URL ports rejected, borrowed
slices from another allocation rejected,
mismatched/nested fence markers never close a fence,
invalid JSON -> None.  Registered executable
2,078 -> 2,172 (mapped 94, blocked 0), residual
5,329 -> 5,235; no cross-track sums.  New production
state codex_top_level_text_state (borrowed-slice
identity, custom word splitter, grapheme-correct
wrap ranges, adaptive mixed URL packing) over reused
wrapping, mention codec, table fence and precision
text bodies.  True differences caught and fixed in
the new state file (assertions not weakened): reused
borrowed_slice_range searched by content and would
accept a verbatim copy from another allocation;
compound graphemes (ZWJ chains, skin tones, halfwidth
sound marks) were split; CRLF line-ending mode was
ignored; adaptive mixed URL/non-URL packing did not
terminate when a non-URL word needed splitting or
leading spaces were present.  Journey criteria:
empty/error states via empty table segments, malformed
links and invalid JSON pins; overlay/PTY frame pins
remain the first-expansion set, none re-counted.
ococ overlap registered only; no replacement.  Only
occx/lib/tui/ files changed; not pushed.
selftest 2758 checks ok (2662 baseline + 94 pins +
census + verdicts registry; dune build -j 2,
separate build dir).

### Unit-test surface support round C (tools line supporting tui, 2026-12-27)

Chatwidget goal/model/permission/usage cluster:
goal_menu 10 + goal_status 8 + goal_validation 6 +
model_picker 10 + session_model_selection 8 +
reasoning_shortcuts 6 + model_display_name 3 +
luna_reserve_usage 4 + permission_shortcuts 4 +
permission_picker 2 + rate_limit_recovery 2 +
usage_notice 12 + backend_banners 12 = 87 of 7,407,
classified in
codex_unit_test_chatwidget_goal_model_usage_census:
pure semantic 21, mock IO 40 (channel/key/catalog
harness), snapshot golden 26, platform blocked 0
(windows arms inside permission tests are data
branches; the Linux arm runs, nothing
skip-counted, nothing fake-cleared).  Dual caliber:
A+B semantic pins 61 and D snapshot entries 26
reported separately, never mixed; snapshot entries
pinned on state/wording only, golden format stays
frozen, not fake-cleared.  Census alone does not
reduce the residual.  Executable semantic pins this
round: 87 in
codex_unit_test_chatwidget_goal_model_usage_checks,
fail-open first: permission cancellation and
ambiguous non-ASCII control bindings never select
a mode, managed requirements submit nothing,
full-access cancel applies nothing and clipped
confirmation discloses hidden warning text,
unconfirmed provider switch blocks cached model
choices in old and new chats, rate-limit recovery
holds submissions until a model change, banner CTA
never implies recovery and owner-notification
completion cannot cross an account change, stale
catalog replies are ignored and never release
queued input, terminal goal edit restarts while
resumable stopped statuses are preserved, and
leave-paused emits nothing.  Registered executable
2,078 -> 2,165 (mapped 87, blocked 0), residual
5,329 -> 5,242; no cross-track sums.  New
production state machine
codex_chatwidget_goal_model_permission_usage_state,
reusing goal token/elapsed formatting and
usage-notice sparse-update state rather than
duplicating them.  Difference caught against the
older usage line builder: it always rendered
12-hour reset times and accepted overflowing reset
timestamps; the new state omits invalid, past and
present resets and pins the 24-hour wording;
assertions not weakened.  Journey criteria:
empty/error states via empty catalog, oversized
goal objective, invalid banner content and
no-alternative permission notice pins; overlay gate
via luna selector Esc, permission picker cancel
and unconfirmed-switch blocking pins; PTY frame
pins remain the first-expansion set, none
re-counted.  ococ overlap registered only; no
replacement.  Only occx/lib/tui/ files changed; not
pushed.
Build green (dune build -j 2, separate build dir)
and the 87 pins plus census verified green in
isolation; the full tui selftest binary does not
terminate in the shared tree because the already
committed top-level-text checks loop at module
initialisation (support round F, outside this
cluster), so no full-selftest count is claimed
here.

### Unit-test surface tui support round D (cli line, 2026-12-27)

History-cell auxiliary + transcript-view auxiliary
cluster: history_cell base 2 + computer_activity 5 +
dynamic 2 + hook_cell 7 + mcp 12 + messages 15 +
patches 6 + plans 2 + request_user_input 1 + search
4 + separators 9 + session_transcript 2 + warnings 2
= 69, plus transcript_view activity 3 + bookmark 3 +
composer_gap 4 + copy_on_select 4 + diff_source 3
= 17; total 86 of 7,407, classified in
codex_unit_test_history_transcript_aux_census: pure
semantic 32, mock IO 19 (tempdir/mouse-key/clock
harness), snapshot golden 35, platform blocked 0
(cfg windows/unix arms in patches_tests are data
branches; the Linux arm runs, nothing skip-counted,
nothing fake-cleared).  Checked against every prior
unit-test census: none of the 86 names was mapped
before.  Dual caliber: A+B semantic pins 51 and D
snapshot entries 35 reported separately, never
mixed; snapshot entries pinned on state/wording
only, golden format stays frozen, not fake-cleared.
Census alone does not reduce the residual.
Executable semantic pins this round: 86 in
codex_unit_test_history_transcript_aux_checks,
fail-open first: hook context entries hidden on
display/transcript/raw, foreign-machine and UNC
generated images never linked and never local,
sanitizer strips CSI/OSC/C1 sequences, copy feedback
never claims host delivery when unconfirmed, stale
copy completions ignored and newer completions clear
pending, selection cleared only after confirmed
delivery, Escape closes selection then search then
returns to latest, session header hidden until older
pages complete, warning dedup merges MCP details.
Registered executable 2,078 -> 2,164 (mapped 86,
blocked 0), residual 5,329 -> 5,243; no cross-track
sums.  New production state machine
codex_history_transcript_aux_state.  No true
difference found in reused production code this
round (no prior executable surface for these
decisions; assertions not weakened).  Journey
criteria: empty/error states via empty diagnostics,
missing web details, unavailable dynamic output and
interrupted questions; overlay gate via Escape
ordering, tip-target release and bookmark restore;
PTY frame pins remain the first-expansion set, none
re-counted.  ococ overlap registered only; no
replacement.  Only occx/lib/tui/ files changed; not
pushed.
selftest 3034 checks ok (86 pins + census +
verdicts registry; dune build -j 2, separate build
dir, isolated worktree).  First pin runs froze 4
failures in sequence (code-mode omission hint not
truncated at narrow width, sanitizer bare ESC ate
the next character, completion label wrap exceeded
tiny widths, busy-feedback label pin), each
root-fixed in production or pin construction, then
green.
### Unit-test surface support round E (sandbox line supporting tui, 2026-12-27)

Analytics + sidebar + dots cluster: analytics 52
(normalize 10, data 6, tokens 4, plan 8, summary 5,
styles 2, compact 1, profile_identity 1, recovery 3,
redesign 3, report_data 2, tasks 1, tool_panel 3,
chats 3) + sidebar 35 (document 9, files 9,
path_actions 8, cloud 2, diff 2, open_in_codex 1,
windows_preview 4) + dots 4 = 91 of 7,407,
classified in
codex_unit_test_analytics_sidebar_dots_census:
pure semantic 32, mock IO 34 (load/channel/HTTP
harness), snapshot golden 25, platform blocked 0
(windows arms simulate paths as data on Linux,
nothing skip-counted).  sidebar_agent_status 4 was
already mapped in the agent-center round and is
excluded.  Dual caliber: A+B semantic pins 66 and
D snapshot entries 25 reported separately, never
mixed; snapshot entries pinned on state/wording
only, golden format stays frozen, not fake-cleared.
Census alone does not reduce the residual.
Executable semantic pins this round: 91 in
codex_unit_test_analytics_sidebar_dots_checks,
fail-open first: RPC diagnostics and stats errors
never exposed, account change rejects in-flight
profile data (success or error), unsupported
message groupings and invalid plan history fail
closed with safe errors, missing attribution/token
components stay unavailable and are never invented
as zero, network shares and NUL stay display-only,
remote edits are not local proof, stale sidebar
fallbacks never steal focus, markdown preview is
read-only only with workspace and a plain click,
windows editor rejects replacements, and a late
dots download failure cannot erase a recovered
upload.  Registered executable 2,078 -> 2,169
(mapped 91, blocked 0), residual 5,329 -> 5,238;
no cross-track sums.  New production state machine
codex_analytics_sidebar_dots_state.  No true
difference found in reused production code this
round (no prior executable surface for these
decisions; assertions not weakened).  Journey
criteria: empty/error states via no-history,
empty-vs-zero plan, binary/permission/too-large
preview pins; overlay gate via plan
Esc-collapse-before-close and sidebar focus-restore
pins; PTY frame pins remain the first-expansion
set, none re-counted.  ococ overlap registered
only; no replacement.  Only occx/lib/tui/ files
changed; not pushed.
selftest 2755 checks ok (2662 baseline + 91 pins +
census + verdicts registry; dune build -j 2,
separate build dir).


### Unit-test surface tui support round integration summary (2026-12-27)

Six parallel support lines integrated on the round-22
base (registered 2,078, residual 5,329, denominator
7,407): A app backend reconnect/exit 82, B list
picker selection 102 gross (88 net new, 14 already
registered in the fourth expansion), C chatwidget
goal/model/permission/usage 87, D history/transcript
aux 86, E analytics/sidebar/dots 91, F top-level text
94.  Gross mapped 542; net new registered 527 after
the B prior-registered 14 and the single A
platform-blocked arm (cfg(windows) disconnect,
skip-counted, not fake-cleared).  Registered total
2,605, residual 4,802.  (An earlier expectation of
2,606/4,801 double-counted that blocked arm; the A
line registry arithmetic already deducts it.)  No
upstream file is claimed by two support lines; B and
F overlaps with earlier passes are netted inside
their mapped counts.  Each line's standalone
registered-after figure in the verdicts file is
computed from the shared 2,078 base and must not be
summed; the integrated total is pinned by
support_integration_registry_pin.

Dual caliber, never mixed: A+B semantic pins 384
(A 51, B 61, C 61, D 51, E 66, F 94) versus D
snapshot-golden entries 149 plus B render-frame 8,
frozen format with state/wording pinned; C blocked
count 1.  384 + 149 + 8 + 1 = 542 gross mapped.

F checks initialisation hang allegation (raised in
the C section above) does not reproduce at the
integrated head: the full tui selftest terminates
green under timeout (see integration commit), so no
root fix was needed and no assertion was weakened.
Central verification: dune build -j 2 (separate build
dir, TMPDIR in workspace) of occx/bin/main.exe plus
tui/provider/appserver selftests; counts in the
integration commit message.  Not pushed.

### Unit-test surface tui support round 2 A-line: app recap/title/tips (2026-12-27)

Config line supporting tui. Census chunk
codex_unit_test_app_recap_title_tips_census: recap_tests
45 + tests/recap_generation_tests 8 + thread_title_tests
23 + turn_tips_tests 5 = 81 of 7,407, checked name by
name against every prior codex_unit_test_*census*.ml and
the verdicts registry first; none was already mapped, so
gross = net new = 81 (earlier recap/title scenario
transcriptions in checks modules were never
census-registered and do not count). Lion four-way:
pure semantic A 35, mock IO B 27, snapshot golden D 19,
platform blocked C 0 (the windows remote-cwd arm is a
data branch simulated on this host, nothing
skip-counted). Dual caliber: A+B semantic pins 62 and D
snapshot entries 19 reported separately, never mixed;
snapshot entries pinned on state/wording only, golden
format frozen, not fake-cleared. Census alone does not
reduce the residual.

Executable semantic pins this round: 81 in
codex_unit_test_app_recap_title_tips_checks against new
production state machine codex_app_recap_title_tips_state,
fail-open first: opt-out/cloud/stale/obsolete recap work
discarded without clearing a newer owner, temporary
structured threads reject tool/input requests (-32000)
and disable memories/remote MCP with read-only sandbox,
malformed/extra-field/oversized generated recap/title
metadata rejected, manual rename beats automatic title
and cancels pending generation, private realtime text
never enters a title prompt, duplicate/failed/interrupted
turns never spend turn-tip exposure, hidden tip
candidates spend nothing. Registered executable
2,605 -> 2,686 (mapped 81, blocked 0), residual
4,802 -> 4,721; no cross-track sums.

Registered unwired gap: the live app loop does not yet
call this state machine for recap scheduling/generation,
thread-title generation, or turn tips; no prior
executable surface for these decisions was found, so no
true difference in reused production code this round and
no assertion was weakened. Journey criteria: empty/error
states via empty-history, cloud-unavailable, opt-out and
failure-retry pins; overlay gate via modal/queued/read-only
tip suppression pins. ococ overlap registered only; no
replacement. Only occx/lib/tui/ files changed; not pushed.
selftest 3300 checks ok (81 pins + census + verdicts
registry; dune build -j 2, separate build dir,
TMPDIR=~/workspace/.tmp-cache/s2-a).
### Unit-test surface tui support round two B: composer edit completion (2026-12-27)

Bottom-pane composer cluster, cli line supporting
tui: chat_composer/completion_target_tests 13 +
edit_history_tests 45 + paste_tests 12 +
slash_argument_tests 17 = 87 gross. The four files
were classified in the bottom_pane census (720) but
left unpinned, carry no earlier verdict cluster, and
none of the 87 names appears in any other census;
list_picker_selection files are disjoint, so prior
registered = 0. One cfg(windows) AltGr delete-word
arm is platform-blocked (C = 1), skip-counted, never
fake-cleared; net new registered 86. Registered
2,605 -> 2,691, residual 4,802 -> 4,716 of 7,407.
Dual caliber, never mixed: A+B semantic pins 69
(A 56 + B 13) versus D snapshot entries 17 (golden
format frozen, state/wording pinned); 69 + 17 + 1
blocked = 87 gross.

Executable pins in
codex_unit_test_composer_edit_completion_checks over
new production surfaces
codex_composer_edit_completion_state and
codex_composer_vim_key_state, reusing prefixed-token
arbitration, named/MCP target walks, paste-burst
timing and the 1 GiB image cap. Fail-open first:
bound mentions and shell parameters never complete,
invalid/oversized image paths copy nothing and stay
exact text, stale MCP results never reopen a
dismissed picker, argument acceptance revalidates
the draft, parent-owned/restricted modes never
accept by accident, exposed bang/slash stays
literal, history preview never leaks into the stored
draft. Registered wiring gap: Codex_composer does
not yet delegate its Vim edit-history transactions,
slash argument popup or paste-burst tab handling to
the new state modules.

### Unit-test surface tui support round 2 line C chatwidget activity/rendering aux (2026-12-27)

Protocol line supporting tui.  Chunk: tool_activity 8 +
computer_activity 5 + dynamic_activity 3 +
subagent_activity 3 + rendering 14 +
completion_styling 6 + history_projection 7 +
replay_render 3 + terminal_title 7 + program_status 2 +
terminal_program_status 2 + list_spacing 1 +
sparkle_submission 1 + compaction 6 + pets 6 +
copy_export_picker 5 + worktree_picker 5 = 84 gross,
all net new (each name checked against every
codex_unit_test_*census*.ml and the verdicts registry;
none previously mapped; already-done chatwidget
subclusters avoided).  Lion four-way: A pure semantic
39, B mock IO 8, D snapshot golden 37 (frozen format,
state/wording pinned), C platform blocked 0.  Dual
caliber, never mixed: A+B = 47 versus D = 37.
Registered executable 2,605 -> 2,689, residual
4,802 -> 4,718; no cross-track sums.  New production
state machine codex_chatwidget_activity_rendering_aux_state
with 84 executable pins, fail-open first (owning
call/turn only, stale pet/worktree completions
rejected, replay inert, failed/interrupted never
success, terminal drain opens no queued question,
current checkout protected).  Registered unwired gap:
the new decision layer has no live chatwidget caller
yet outside selftest; wiring is follow-up work, not
fake-claimed.  No true difference found in reused
production code this round (no prior executable
surface for these decisions; assertions not
weakened).  ococ overlap registered only; no
replacement.  Only occx/lib/tui/ files changed; not
pushed.
selftest 3303 checks ok (3217 baseline + 84 pins +
census + verdicts registry; dune build -j 2,
separate build dir _build-s2-c).
### Unit-test surface tui support round 2 line D (tools line supporting tui, 2026-12-27)

Diff / exec-cell / git-diff render cluster:
diff_render 45 + exec_cell live_output 8 + exec_cell
render 14 + exec_cell transcript 1 + get_git_diff 12
= 80 of 7,407, classified in
codex_unit_test_diff_exec_render_census: pure
semantic 48, mock IO 12 (fake git runner / tempdir
harness mocked, argv/env/metadata and result
assembly pinned), snapshot golden 20, platform
blocked 0 (cfg(windows) display-path and hooks-path
arms simulated as data on Linux, nothing
skip-counted).  Checked by name against every prior
codex_unit_test_*census*.ml and the verdicts file:
none of the 80 was mapped before (the
history_transcript_aux 86 shares no name), so gross
= net new 80.  Dual caliber: A+B semantic pins 60
and D snapshot entries 20 reported separately, never
mixed; snapshot entries pinned on state/wording
only, golden format stays frozen, not fake-cleared.
Census alone does not reduce the residual.
Executable pins: 80 in
codex_unit_test_diff_exec_render_checks, fail-open
first: /diff never executes configured filter,
fsmonitor or hook helpers and never fetches missing
blobs (GIT_NO_LAZY_FETCH=1, GIT_ALLOW_PROTOCOL="",
hooks path disabled, filter drivers overridden
empty, dirty submodules not inspected), profiled
worktree discovery errors are preserved instead of
downgrading to not-a-repo, unknown extensions get
no syntax highlighting, oversized diffs skip the
highlighter, ansi16 paints no background, truncated
ANSI never hides the retained tail, and overwritten
progress colors do not consume the preview budget.
Registered executable 2,605 -> 2,685 (mapped 80,
blocked 0), residual 4,802 -> 4,722; no cross-track
sums.

True differences found in reused production code and
fixed in codex_exec_cell_render (assertions not
weakened): live output now implements bounded
storage (full retention to the 1MiB budget, then
head/tail 50 completed lines plus the in-progress
row, per-line head/tail abbreviation with truncated
ANSI closed before the omission marker) and
progress-row resolution (CR column overwrite, CSI
K/2K erase, SGR state including final cursor style
restored for later overwrites, wide-glyph blanking);
pending rows no longer drop the current line on
chunk boundaries without a newline; output_lines
keeps line_limit rows at EACH end with the transcript
hint in the ellipsis and counts omitted against
total/retained; limit_lines_from_start appends a
bare ellipsis without the hint; truncate_lines_middle
budgets viewport rows, carries the logical omitted
count plus hint, and never collapses blank prefixed
lines; interaction summaries escape newlines and
backticks and cap by characters; streamed appends
feed the live output instead of unbounded
concatenation.  New production state
codex_diff_exec_render_state (diff theme/background
resolution incl. scope override, terminal-default
disable and ansi256 quantization, syntax colors
following the actual background, styled-span
wrapping, diff summary/gallery rendering, language
detection and highlight guardrails, exec display
row caps and URL-token preservation, git collection
assembly).  Registered unwired gap: the new state
and the fixed exec surface are not yet called from
the live TUI paint path, and real git execution
stays with the workspace-command track; the pins
cover the decision surfaces, not end-to-end PTY
frames.  Journey criteria: empty/error states via
not-a-repo, staged-unavailable, vanished/unsupported
untracked and empty diff pins; overlay gate via
screen-row cap with ellipsis and transcript hint.
ococ overlap registered only; no replacement.  Only
occx/lib/tui/ files changed; not pushed.
selftest 3299 checks ok (80 pins + census + verdicts
registry; dune build -j 2, separate build dir,
TMPDIR in workspace, isolated worktree).  First pin
runs froze failures in sequence (wrap loop on a wide
glyph narrower than its cell, pending row dropped at
chunk boundaries, cursor style lost across CR
overwrites), each root-fixed in production, then
green.

### Unit-test surface tui support round 2 E top-level misc (2026-12-27)

Top-level files only (no app/ overlap; top_level_text,
analytics_sidebar_dots, onboarding_config avoided):
clipboard_copy 18 + clipboard_html 5 + clipboard_paste
11 + clipboard_paste_tests 2 + config_update 5 +
cwd_prompt 11 + dynamic_tools_response 2 +
dynamic_tools 15 + experimental_features 2 +
daemon_recovery 1 + daemon_startup 8 + device_login 6
+ backend_banners 2 = 88 gross, 0 already mapped by
name against all prior censuses/verdicts, net new 88.
Lion four-way: A pure semantic 35, B mock IO 39,
D snapshot golden 12 (format frozen, state/wording
pinned), C platform blocked 2 (cfg(windows) WSL image
helper, cfg(windows) unprotected socket; skip-counted,
never fake-cleared).  Dual caliber never mixed:
A+B semantic pins 74 versus D snapshot 12; executable
pins 86 (blocked arms have no pin).  Registered
executable 2,605 -> 2,691 (net 86 after blocked 2),
residual 4,802 -> 4,716; no cross-track sums.  New
production state machine codex_top_level_misc_state.
No true difference found in reused production code
this round (no prior executable surface for these
decisions; assertions not weakened).  Fail-open pins:
empty copy touches no backend, terminal-only copy
unconfirmed, unsafe destinations/images inert,
untrusted repository not overridden by subdirectory,
self/duplicate wait and self-archive rejected, daemon
fallback implicit-only, restart defaults to cancel,
banner bounds enforced.  Unwired gap registered: new
state decisions not yet wired into live clipboard/
daemon/dynamic-tool execution paths.  ococ overlap
registered only; no replacement.  Only occx/lib/tui/
files changed; not pushed.
selftest 3305 checks ok (3217 baseline + 86 pins +
census + verdicts registry; dune build -j 2,
separate build dir).
### Unit-test surface tui support round 2 F-line (2026-12-27)

Terminal/theme/statusline render-foundation cluster:
custom_terminal 15 + cursor 8 + shading 4 +
terminal_capabilities 7 + terminal_identity 4 + tmux 6
+ tmux_clipboard 4 + terminal_hyperlinks 5 +
terminal_title 6 + terminal_palette 2 + theme_picker 9
+ model themes 1 + statusline_reader 16 + width 5 +
clock_format 4 = 96 gross of 7,407, classified in
codex_unit_test_terminal_theme_statusline_census: pure
semantic 44, mock IO 34 (capture backend/env/probe/
channel/clock harness), snapshot golden 17, platform
blocked 1 (cfg macos pty size, skip-counted, not
fake-cleared).  Checked by name against every prior
unit-test census and verdicts at 122098bc: none of the
96 was mapped before; keymap_setup_chords and
resume_picker_startup_draft excluded, no overlap with
D-line history/exec/diff/markdown.  Dual caliber: A+B
semantic pins 78 and D snapshot entries 17 reported
separately, never mixed; snapshot entries pinned on
state/wording only, golden format frozen, no
auto-accept, normalization list unchanged.  Census
alone does not reduce the residual.  Executable pins:
96 in codex_unit_test_terminal_theme_statusline_checks,
fail-open first: oversized hyperlink destinations stay
plain text, title controls/bidi stripped and Screen
titles stay ASCII, unknown tmux mouse policy never
disables capture, clipboard forwarding fails closed
without Ms capability or attached client, stale
statusline replies discarded and private provider
errors never reach the footer.  Registered executable
2,605 -> 2,700 (gross 96, blocked 1, net new 95),
residual 4,802 -> 4,707; no cross-track sums.  New
production state machine
codex_terminal_theme_statusline_render_state, reusing
terminal_title/width/palette production surfaces.
Pin-freeze failures root-fixed in production, assertions
not weakened: tmux virtual image id is the base itself
(8388864), diff never paints inside the next glyph
continuation, invalid-UTF8 tmux probe output falls back
to keyboard query preserving mouse policy.  Registered
unwired gaps: real pty/VT100 frame painting, live
env/clock/channel wiring of the reader and capability
probes, and syntax-highlight preview styling remain
surface/state only.  Journey criteria: empty/error
states via empty footer, failed/timed-out statusline
wording and no-client clipboard error; overlay gate
via image removal for overlays and cursor-hide frames.
ococ overlap registered only; no replacement.  Only
occx/lib/tui/ files changed; not pushed.
selftest 3315 checks ok (3217 baseline + 96 pins +
census + verdicts registry; dune build -j 2, separate
build dir, isolated worktree).

### Unit-test surface tui support round 2 integration summary (2026-12-27)

Six parallel support lines integrated on the round-1
base (registered 2,605, residual 4,802, denominator
7,407): A app recap/title/tips 81, B composer
edit/completion 87 gross (86 net, 1 windows blocked),
C chatwidget activity/rendering aux 84, D diff/exec
render 80, E top-level misc 88 gross (86 net,
2 windows blocked), F terminal/theme/statusline 96
gross (95 net, 1 macOS blocked).  Gross mapped 516;
net new registered 512 after the 4 platform-blocked
arms (skip-counted, not fake-cleared).  Registered
total 3,117, residual 4,290.  Each line standalone
registered-after figure is computed from the shared
2,605 base and must not be summed; the integrated
total is pinned by
support_round_two_integration_registry_pin.

Dual caliber, never mixed: A+B semantic pins 390
(A 62, B 69, C 47, D 60, E 74, F 78) versus D
snapshot-golden entries 122, frozen format with
state/wording pinned; blocked 4.  390 + 122 + 4 = 516
gross.  Provider (round 24, +36, remaining 214) and
appserver (round 24, thread/list filter fail-closed,
blocked 14 unchanged) integrated in the same stack.
Central verification: dune build -j 2 (separate build
dir, TMPDIR in workspace) of occx/bin/main.exe plus
tui/provider/appserver selftests; counts in the
integration commit message.  Not pushed.
### Unit-test surface tui support round 3 line C: history-cell main render (2026-12-27)

Protocol line supporting tui. Cluster checked by name
against COVERAGE, every prior census and verdicts:
exec_cell proper was already claimed by support round 2
line D and history_cell aux by support round 1 line D, so
this line claims the unclaimed history_cell/tests.rs main
render chunk, first 87 of 123 (notices, raw/source cells,
plan/composite links, exec interaction/processes, session
info/header, cyber/safety/error, mcp/web-search/update,
coalesced reads, ran-command/stderr; remaining 36
user/plan/reasoning/agent-markdown tests stay residual).
Gross = net new 87 of 7,407. Lion four-way: A pure
semantic 24, B mock IO 5 (config/home harness), D snapshot
golden 58 (format frozen, state/wording pinned), C
platform blocked 0 (windows-ignored yolo header arm runs
on Linux). Dual caliber, never mixed: A+B semantic pins
29 versus D snapshot entries 58. Registered executable
3,117 -> 3,204, residual 4,290 -> 4,203; no cross-track
sums.

Executable pins: 87 in
codex_unit_test_history_cell_main_render_checks against
new production state codex_history_cell_main_render_state,
fail-open first: external sandbox never counts as yolo,
first session event commits only the header, disabled
tooltips stay hidden, raw lines unprefixed and unstyled,
failure details retained in transcript, URL-like tokens
never split. True differences found in reused
codex_history_cell_variants and fixed (assertions not
weakened): interaction header/wait wording with full
stdin retention (was truncated preview), /ps header and
empty wording with 16-process cap (was 5), web-search
empty detail drops the dangling for tail, update cell
release-notes lines replace daemon lines, safety block
body is the biological-research text (was conflated with
cyber/Daybreak), session header blank/title/directory/
permissions format. Registered unwired gap: live paint
path does not yet delegate to the new state module.
Journey criteria: empty/error states via empty /ps, empty
agent, error-event and safety pins; overlay gate via
preview truncation with transcript tail pins. ococ
overlap registered only; no replacement. Only
occx/lib/tui/ files changed; not pushed.

### Unit-test surface tui support round 3 B: bottom_pane popup/preview/status (2026-12-27)

Cli line supporting tui. The assigned bottom_pane
list/selection/popup cluster was already claimed in
support round 1 B (list_picker_selection, 102 gross), so
this round took the adjacent unclaimed cluster:
pending_input_preview 13 + async_questions/state_tests 25
+ mentions_v2/render_tests 6 + file_search_popup 2 +
tests/actionable_banner_tests 6 + status_line_style 9 +
status_line_tests 6 + effort_status_line_tests 8 +
footer 4 + unified_exec_footer 3 + voice_strip_tests 4 =
86 gross of 7,407. Checked name by name against
COVERAGE, every codex_unit_test_*census*.ml, checks
modules and the verdicts registry: all 86 names appear
only in the bottom_pane census/tail classification
(720 + 573) and were never pinned, so gross = net new =
86, blocked 0 (no cfg windows/macos arm in these files).
Lion four-way: A pure semantic 39, B mock IO 6
(channel/palette/env/tempdir-search/layout-counter
harness), D snapshot golden 41 (format frozen,
state/wording pinned), C platform blocked 0. Dual
caliber, never mixed: A+B semantic pins 45 versus D
snapshot entries 41. Registered executable 3,117 ->
3,203, residual 4,290 -> 4,204; no cross-track sums.

Executable pins: 86 in
codex_unit_test_bottom_pane_popup_preview_status_checks
over new production state machine
codex_bottom_pane_popup_preview_status_state, fail-open
first: unpainted/clipped/task-hidden banner actions and
clipped or unread question choices never submit, stale
file-search results never replace the current query,
handled questions never reopen, whitespace-only paste
queues nothing, oversized question ids are not echoed,
and hyperlink destinations stay complete while visible
text clips. No true difference found in reused production
code (no prior executable surface for these decisions;
assertions not weakened). Registered unwired gap: the
live bottom pane does not yet delegate painting to the
new state module; pins cover decision surfaces, not PTY
frames. Journey criteria: empty/error states via empty
preview/footer/status, no-matches/loading popup and
persistent-vs-dismissible banner pins; overlay gate via
hidden/clipped banner and clipped-choice pins. ococ
overlap registered only; no replacement. Only
occx/lib/tui/ files changed; not pushed.

### Unit-test surface tui support round 3 F-line keymap config resolution (2026-12-27)

Top-level keymap cluster: every test in src/keymap.rs
= 83 gross of 7,407. Onboarding (49) and
keymap_setup/chords (81) were already claimed by
earlier unit-test censuses, so F-line claims the
adjacent unclaimed top-level keymap.rs semantic
cluster; each name checked against every prior
codex_unit_test_*census*.ml and the verdicts registry:
0 already mapped, gross = net new 83. Lion four-way:
A pure semantic 76, B mock IO 7 (TOML/JSON config and
workspace-session harness mocked), D snapshot golden
0, C platform blocked 0 whole tests (cfg(windows)
AltGr and ctrl-alt permission sub-arms skip-counted,
never fake-cleared; cfg(unix) suspend arms run on
Linux). Dual caliber, never mixed: A+B semantic pins
83 versus D 0. Standalone registered 3,117 -> 3,200,
residual 4,290 -> 4,207 from the round-2 integrated
base; parallel round-3 lines must not sum standalone
figures. New production state machine
codex_keymap_config_resolution_state (context ->
global fallback -> defaults, canonical parsing,
explicit unbinding, new-default yield/pruning,
shadowing validation, reserved-key guards), 83
executable pins, fail-open first: ambiguous keys
error naming both actions, printable permission keys
and Vim count digits reserved, fixed
interrupt/paste/backtrack keys unshadowable, agents
backspace reserved for task input. True differences
found in reused production code and fixed in
codex_keymap defaults (assertions not weakened):
chat.skip_question was unbound (upstream ctrl-]),
vim_normal.toggle_case and the whole vim_search
context (forward/backward/next/previous) were
missing. Registered unwired gap: live TUI dispatch
does not yet delegate to the new resolution state;
pins cover the decision surface, not PTY frames.
Journey criteria: empty/error states via explicit
unbinding, invalid-spec paths and conflict errors;
overlay gate via approval/list shadowing pins. ococ
overlap registered only; no replacement. Only
occx/lib/tui/ files changed; not pushed.

### Unit-test surface tui support round 3 E widgets/markdown/text (2026-12-27)

Sandbox line supporting tui. Census chunk
codex_unit_test_widgets_markdown_text_census:
markdown 18 + markdown_stream 24 +
status_indicator_widget 12 + effects 2 + timer 2 +
transcript_view/text_tests 23 + text_tabs_tests 5
= 86 of 7,407, checked name by name against every
prior codex_unit_test_*census*.ml, the verdicts
registry and this file first; none was already
registered, so gross = net new = 86 (earlier
scenario transcriptions in checks modules were
never census-registered and do not count). Lion
four-way: pure semantic A 63, mock IO B 9, snapshot
golden D 14, platform blocked C 0. Dual caliber:
A+B semantic pins 72 and D snapshot entries 14
reported separately, never mixed; snapshot entries
pinned on state/wording only, golden format frozen,
not fake-cleared. Census alone does not reduce the
residual.

Executable semantic pins this round: 86 in
codex_unit_test_widgets_markdown_text_checks against
new production state machine
codex_widgets_markdown_text_state, reusing the
verified markdown fence-unwrap surface, fail-open
first: directive-only blockquotes yield no copy
target, non-markdown and non-table fences are never
unwrapped, the stream collector never commits an
incomplete line and streamed output equals the full
render without duplication, file link targets are
interactive only inside the workspace/document view,
bidi paint never reorders shell command boundaries,
padding and synthetic gutters are never selectable
source text, and a partial stream fragment never
copies unseen source. Registered executable
3,117 -> 3,203 (mapped 86, blocked 0), residual
4,290 -> 4,204; no cross-track sums.

Pin-freeze failures root-fixed in production,
assertions not weakened: table column pitch
(max 7, widest cell + 4), ordered-list renumbering
per indent level (deep nested marker stays 1),
trailing blank suppression in the renderer, forced
details ellipsis when lines are dropped, visible
plaintext trailing-space trim, and link hits on a
grapheme crossing the link boundary. Registered
unwired gap: the new decision surfaces are not yet
called from the live TUI paint path; pins cover the
decision surfaces, not end-to-end PTY frames.
Journey criteria: empty/error states via empty
collector, empty logical lines, empty fence and
partial-line finalize pins; overlay gate via hook
status reflow and compact interrupt hint pins. ococ
overlap registered only; no replacement. Only
occx/lib/tui/ files changed; not pushed.
selftest 3832 checks ok (3744 baseline + 86 pins +
census + verdicts registry; dune build -j 2,
separate build dir).

### Unit-test surface tui support round 3 line D (tools line supporting tui, 2026-12-27)

App thread/session/routing cluster: app_server_event_targets
7 + app_server_requests 10 + background_requests 9 +
loaded_threads 1 + pending_interactive_replay 13 +
session_lifecycle 3 + side 4 + thread_event_buffer 1 +
thread_events 13 + thread_goal_actions 6 + thread_routing
3 + thread_session_state 4 + tests/thread_usage 3 +
tests/resume_shutdown_tests 2 + tests/saved_chat_loading_tests
6 = 85 of 7,407, classified in
codex_unit_test_app_thread_session_routing_census: pure
semantic 63, mock IO 18 (app/server/channel harness mocked,
request order and outcome assembly pinned), snapshot golden
4, platform blocked 0 (cfg(windows) cwd arms simulated as
data on Linux, nothing skip-counted).  Checked by name
against every prior codex_unit_test_*census*.ml and the
verdicts file: none of the 85 was census-registered before
(earlier scenario transcriptions were never
census-registered), so gross = net new 85.  Dual caliber:
A+B semantic pins 81 and D snapshot entries 4 reported
separately, never mixed; snapshot entries pinned on
state/wording only, golden format stays frozen, not
fake-cleared.  Census alone does not reduce the residual.
Executable pins: 85 in
codex_unit_test_app_thread_session_routing_checks, fail-open
first: approvals resolve only on their own thread
(colliding ids, upper-case/dashless wire ids normalized),
unlocalizable permissions rejected as unsupported, resolved
prompts never replay on thread switch, turn completion and
thread close drop pending approvals, oversized and
replay-irrelevant notifications never evict approvals,
coalescing never crosses the attachment boundary, private
voice reasoning never surfaces, stale thread closes never
exit, usage replies land only in the open status modal.
Registered executable 3,117 -> 3,202 (mapped 85, blocked
0), residual 4,290 -> 4,205; no cross-track sums.

New production state machine
codex_app_thread_session_routing_state (notification
routing, pending app-server requests, background request
assembly, loaded subagent tree, thread event store with
bounded coalescing/rebase, session lifecycle and side
wording, goal errors, turn permission routing, session
sync, status-modal usage, resume shutdown, saved-chat
loading).  Pin-freeze failures root-fixed in production,
assertions not weakened: record-field ambiguity in
contains_server_request, delta coalescing across the
attachment boundary.  Registered unwired gap: the live
app loop does not yet call this state machine; pins cover
the decision surfaces, not end-to-end PTY frames.  Journey
criteria: empty/error states via transient thread-read,
ephemeral goal, dismissed modal and failed close-read
pins; overlay gate via open-modal-only usage reply.
ococ overlap registered only; no replacement.  Only
occx/lib/tui/ files changed; not pushed.
selftest 3831 checks ok (3744 baseline + 85 pins + census
+ verdicts registry; dune build -j 2, separate build dir,
isolated worktree).
### Unit-test surface tui support round 3 line A chatwidget turn/session (2026-12-27)

Config line supporting tui. Already-claimed chatwidget
composer_submission / approval / app_server /
session_model_selection / startup / side clusters were
checked by name against every census and the verdicts
registry and avoided; the adjacent unclaimed turn/session
main-path segment of status_and_layout.rs (lines
2829-6058, streaming final answer through reasoning-delta
header restore) = 87 gross, all net new. Lion four-way:
A pure semantic 29, B mock IO 32 (backend thread-usage
refresh channel, workspace-headline request ownership,
hostname probe, draw channel), D snapshot golden 26
(format frozen, state/wording pinned), C platform
blocked 0. Dual caliber, never mixed: A+B = 61 versus
D = 26. Registered executable 3,117 -> 3,204 standalone
from the round-2 integrated base, residual 4,290 ->
4,203 of 7,407; parallel round-3 lines must not sum
standalone figures.

Executable pins in
codex_unit_test_chatwidget_turn_session_checks over new
production state codex_chatwidget_turn_session_state,
reusing the footer goal-indicator wording surface.
Fail-open first: a streamed final answer never ends the
turn or emits interrupt, interrupt pauses an active goal
exactly once, stale thread-usage and workspace-headline
completions are rejected, unsupported/disabled usage
features never request or retry, other threads' goal
updates are ignored, session reconfiguration clears goal
footer and budget-limited turns. No true difference found
in reused production code (goal wording already matched);
assertions not weakened. Registered unwired gap: the live
chatwidget loop does not yet delegate turn/session,
usage-refresh or headline decisions to the new state
machine. ococ overlap registered only; no replacement.
Only occx/lib/tui/ files changed; not pushed.
selftest 3833 checks ok (3744 baseline + 87 pins +
census + verdicts registry; dune build -j 2, separate
build dir, isolated worktree). First pin run froze one
failure (idle usage refresh re-polled after completion),
root-fixed in production: maybe_request only fires while
a wanted value is missing, turn-end settlement forces.

### Unit-test surface tui support round 3 integration summary (2026-12-27)

Six parallel support lines integrated on the round-2
base (registered 3,117, residual 4,290, denominator
7,407): A chatwidget turn/session 87, B bottom_pane
popup/preview/status 86, C history-cell main render
87, D app thread/session/routing 85, E widgets/
markdown/text 86, F keymap config resolution 83.
Gross mapped 514, all net new, blocked 0 whole-test
(platform sub-arms skip-counted inside lines, not
fake-cleared).  Registered total 3,631, residual
3,776.  Each line standalone registered-after figure
is computed from the shared 3,117 base and must not
be summed; the integrated total is this summary.

Dual caliber, never mixed: A+B semantic pins 371
(A 61, B 45, C 29, D 81, E 72, F 83) versus D
snapshot-golden entries 143, frozen format with
state/wording pinned.  371 + 143 = 514 gross.
Provider (round 25, +40, remaining 174) and
appserver (round 25, gitInfo originUrl fail-closed,
blocked 14 unchanged) integrated in the same stack.
Central verification: dune build -j 2 of
occx/bin/main.exe plus tui/provider/appserver
selftests; counts in the integration commit message.
Not pushed.

### Unit-test surface tui support round 4 line A (2026-12-27)

App thread/event/lifecycle cluster: first 85 tests of
src/app/tests.rs (lines 291-8306), contiguous, checked by
name against every codex_unit_test_*census*.ml and the
verdicts registry with zero prior census claims, so gross
= net new 85.  Lion four-way: A pure semantic 40, B mock
IO 31, D snapshot-golden 14 (format frozen, state/wording
pinned), C platform-blocked 0 (windows-sandbox-host fields
are data branches simulated on Linux).  Dual caliber,
never mixed: A+B semantic 71 versus D 14.  Standalone
from the round-3 integrated base 3,631/7,407 (residual
3,776): registered 3,716, residual 3,691; parallel
round-4 lines must not sum standalone figures.
Fail-open pins: resolved/foreign-thread approvals never
become actionable, invalid URL elicitation is declined,
duplicate named resume keeps the live session, replay
never submits queued input before catch-up, side fork
guardrails forbid mutation and escalation.  Registered
unwired gap: the live app loop does not yet call
codex_app_thread_event_lifecycle_state end to end; pins
cover decision surfaces, not PTY frames.  ococ overlap
registered only.
### Unit-test surface tui support round 4 line B composer/history/search (2026-12-27)

Bottom_pane composer/history/search adjacent unclaimed
cluster, avoiding claimed list/picker, popup/preview/
status and composer edit/completion: agents_navigation
10 + blockquote_paste 3 + embedded_input 3 +
footer_state (find) 3 + history_search 11 +
history_search_paste 6 + mouse 7 + reconnect 22 +
vim_search 4 + chat_composer_enter 3 + search_batch 5 +
chat_composer_history 9 = 86 gross of 7,407. Checked
name by name against every prior census, the verdicts
registry and codex_unit_test_bottom_pane_checks: the 17
names in these files already registered by the
bottom_pane round (parent-owned 2, blockquote 4,
plain-text 1, history_search 8, history 2) are
excluded, so gross = net new 86, blocked 0. Lion
four-way: A pure semantic 44, B mock IO 12
(channel/timer/tempdir-image/clipboard harness mocked),
D snapshot/render 30 (golden format frozen,
state/wording pinned), C platform blocked 0. Dual
caliber, never mixed: A+B semantic pins 56 versus D 30.
Standalone registered 3,631 -> 3,717, residual
3,776 -> 3,690 from the round-3 integrated base;
parallel round-4 lines must not sum standalone figures.

Executable pins: 86 in
codex_unit_test_composer_history_search_checks over new
production state codex_composer_history_search_state,
reusing history recall/batch and slash availability
surfaces (14 history/batch pins run the recall upstream
test bodies directly), fail-open first: restricted
modes never dispatch outside their allowed set or
retarget a highlighted row (export never becomes exit,
cursor-split names never submit, pending-paste submits
expand without dispatching), blocked drafts and
attachments are preserved, unavailable/no-match search
never replaces the saved draft, stale-bounds and
stale-generation copies never clear a fresh selection,
and agents navigation never steals a key from a
non-empty, attached, plain-text, operator-pending or
insert-mode prompt. True difference found in reused
production code and fixed in codex_composer
history_search_footer (assertions not weakened): match
action hints (enter accept / esc cancel) were missing,
the display query did not show newline/tab separators,
and no-match wording was wrong. Registered unwired
gap: the live composer does not yet delegate
agents/history-search/mouse/restricted decisions to the
new state module; pins cover decision surfaces, not
PTY frames. Journey criteria: empty/error states via
empty prompt, empty/ANSI paste, unavailable search,
validation-error and blocked-draft pins; overlay gate
via find-footer focus and retained-suggestion pins.
ococ overlap registered only; no replacement. Only
occx/lib/tui/ files changed; not pushed.
selftest 4358 checks ok (4270 baseline + 86 pins + census + verdicts registry; dune build -j 2, separate build dir, isolated sparse worktree).
### Unit-test surface tui support round 4 line C chatwidget status/rate/hook (2026-12-27)

Adjacent unclaimed segments of
chatwidget/tests/status_and_layout.rs lines 17-2759
(context/safety notices, git summary, raw output, stream
flush, pets, rate-limit warnings/snapshots, usage-limit
prompts, workspace nudges) plus hook segment 6098-6704
= 85 gross, all net new, checked by name against every
prior census and verdicts; claimed composer_submission /
approval / app_server / session / startup / side /
turn-session status-layout segment (2829-6058) avoided.
Lion four-way: A pure semantic 39, B mock IO 21
(channel/task/nudge-send/hook harness), D snapshot
golden 25 (format frozen, state/wording pinned), C
platform blocked 0. Dual caliber, never mixed: A+B = 60
versus D = 25. Standalone registered 3,631 -> 3,716,
residual 3,776 -> 3,691 of 7,407; parallel round-4 lines
must not sum standalone figures.

Executable pins: 85 in
codex_unit_test_chatwidget_status_rate_hook_checks over
new production state codex_chatwidget_status_rate_hook_state,
reusing Codex_usage_notice label/threshold surface.
Fail-open first: stale git summaries and stale credit
state never apply, sparse rolling snapshots never clear
a workspace hard stop or spend control, authoritative
snapshots clear stale credits, missing reached-type
never prompts or refreshes, hidden notices still track
monthly usage, default-No nudge dismisses without
sending and in-flight nudges never double-send, blocked
hook feedback retained, context-only hook output before
reveal stays out of history, running hooks never
displace exec or add transcript lines. Pin-freeze root
fixes in production, assertions not weakened: context
percent uses upstream BASELINE_TOKENS 12,000 (12,700 of
13,000 = 30% left; 40,000 of 68,000 = 50% used), legacy
limit items fall back to matching/non-weekly windows
(monthly 65% left). Registered unwired gap: live
chatwidget loop does not yet delegate to the new state
module. Journey criteria: empty/error states via unknown
token usage, no-changes git, missing reached-type and
failed nudge pins; overlay gate via prompt
pending/shown/recovering and hook activity pins. ococ
overlap registered only. Only occx/lib/tui/ changed;
not pushed.
selftest 4357 checks ok (4270 baseline + 85 pins + census + verdicts registry; dune build -j 2, separate build dir, isolated sparse worktree).
### Unit-test surface tui support round 4 line D (2026-12-27)

History-cell tail (remaining 36 of history_cell/tests.rs:
user/plan/reasoning/agent-markdown) + transcript image 2 +
thread-transcript computer/tools 8 + transcript-view
follow/footer/layout/prompt-header/turn-details/right-click
39 = 85 gross, all net new (checked by name against every
prior census and the verdicts registry; round-3 main render
and diff/exec/git-diff render avoided), blocked 0.  Lion
four-way: A pure semantic 68, B mock IO 14, D snapshot
golden 3, C platform blocked 0.  Dual caliber, never mixed:
A+B semantic pins 82 versus D snapshot entries 3 (golden
format frozen, state/wording pinned).  Standalone from the
round-3 integrated base 3,631: registered 3,716, residual
3,691 of 7,407; parallel round-4 lines must not sum
standalone figures.

Executable pins: 85 in
codex_unit_test_history_transcript_adjacent_checks over new
production state codex_history_transcript_adjacent_state.
Fail-open first: visible items and cross-turn joins never
merge computer groups, failed commands stay failed with
missing/zero exit, unconfirmed/error copies retain the
selection and reading position, foreign-workspace images
never load, hidden follow controls never consume clicks,
reasoning stays transcript-only.  Assertions not weakened.
Registered unwired gap: live paint/view loops do not yet
delegate to the new state module; pins cover decision
surfaces, not end-to-end PTY frames.  Journey criteria:
empty/error states via empty viewport, loading/failed
footer and empty-comment reasoning pins; overlay gate via
follow-control visibility pins.  ococ overlap registered
only; no replacement.  Only occx/lib/tui/ files changed;
not pushed.

selftest 4357 checks ok (4270 baseline + 85 pins +
census + verdicts registry; dune build -j 2,
separate build dir, isolated worktree).  First pin
run froze one failure (unclosed reasoning header
lost its literal bold markers), root-fixed in
production, assertion not weakened.

### Unit-test surface tui support round 4 integration summary (2026-12-27)

Four of six support lines integrated on the round-3
base (registered 3,631, residual 3,776, denominator
7,407): A app thread/event/lifecycle 85, B composer
history/search 86, C chatwidget status/rate/hook 85,
D history/transcript adjacent 85. Gross/net 341,
blocked 0. Dual caliber, never mixed: A+B semantic
269 versus D snapshot-golden frozen 72 (state/wording
pinned, no auto-accept); 269 + 72 = 341. Registered
total 3,972, residual 3,435. Each line standalone
figure is from the shared 3,631 base and must not be
summed; this summary is the integrated total, pinned
by support_round_four_integration_registry_pin.

Lines E (widgets/markdown/text-render) and F
(keymap/terminal/theme/statusline) were stopped
before any code change by an execution-risk check on
their worktree checkouts; they need explicit user
approval to continue in those worktrees and are not
counted or fake-cleared. Provider round 26 (+36,
remaining 138) and appserver round 26 (attachment
strict decode, blocked 14 unchanged) integrated in
the same stack. Not pushed.

### Unit-test surface tui support round 5 line A app tail/replay (2026-12-27)

App tail / buffered-replay cluster: remaining 70
unclaimed tests of src/app/tests.rs (lines 8349-13385)
+ all 14 of src/app/tests/buffered_replay.rs + first
unclaimed test of src/app/tests/new_session_tests.rs
= 85 gross, all net new, checked by name against every
prior census and the verdicts registry; E
widgets/markdown/text-render, F
keymap/terminal/theme/statusline and the other
round-5 lines avoided. Lion four-way by primary
assertion surface: A pure semantic 25, B mock IO 41
(embedded app-server/channel/fs/rollout harness),
D snapshot golden 19 (format frozen, state/wording
pinned), C platform blocked 0 (remote/windows fields
are data branches simulated on Linux). Dual caliber,
never mixed: A+B semantic pins 66 versus D 19.
Standalone registered 3,972 -> 4,057, residual
3,435 -> 3,350 of 7,407 from the round-4 integrated
base; parallel round-5 lines must not sum standalone
figures.

Executable pins: 85 in
codex_unit_test_app_tail_replay_checks over new
production state codex_app_tail_replay_state, reusing
the existing steer-race, interrupt-race, cyber-reviewer
and feedback-saved surfaces (all passed as-is; no true
difference found in reused production code this round,
assertions not weakened). Fail-open first: child MCP
notifications never render in the primary thread, a
failed server close keeps local side state,
abandoned-side late events/approvals never become
actionable, private voice reasoning stays suppressed
after its delegation marker is evicted while typed
output survives, local feedback saves only consented
logs and never turns into an upload, server-only cwd
never enters local config, cyber auto-review falls
back to the user reviewer when unavailable or
forbidden, and a misalignment replay whose turn start
was evicted blocks. Registered unwired gap: the live
app loop does not yet delegate to the new state
module; pins cover decision surfaces, not PTY frames.
Journey criteria: empty/error states via missing goal,
missing/unreadable rollout, invalid feedback thread,
no-active-turn interrupt/steer and empty-transcript
resize pins; overlay gate via fullscreen-overlay
restore-once and copy-picker no-reflow pins. ococ
overlap registered only; no replacement. Only
occx/lib/tui/ files changed; not pushed.
selftest 4706 checks ok (4619 baseline + 85 pins + census + verdicts registry; dune build -j 2, separate build dir, isolated worktree).
### Unit-test surface tui support round 5 line B bottom_pane vim/register/wrapping (2026-12-27)

Cluster: bottom_pane/textarea/vim_commands_tests.rs 47 +
bottom_pane/chat_composer/vim_register_tests.rs 22 +
bottom_pane/textarea/wrapping_tests.rs 18 = 87 gross, all
net new (names previously only in the bottom_pane
classification censuses / scenario transcription, never
census-registered; E/F clusters and other round-5 lines
avoided), blocked 0.  Lion four-way: A pure semantic 66,
B mock IO 1 (paused-clock bare-count expiry), D snapshot
golden 19 + render frame 1 = 20, C platform blocked 0
whole tests; one cfg(windows) AltGr sub-arm inside
replace_character_preserves_normal_mode_and_grapheme_boundaries
skip-counted, not fake-green.  Dual caliber, never mixed:
A+B semantic pins 67 versus D snapshot entries 20 (golden
frozen, state/wording/labels pinned, no auto-accept);
67 + 20 = 87.  Standalone from the round-4 integrated
base 3,972: registered 4,059, residual 3,348 of 7,407;
parallel round-5 lines must not sum standalone figures.

Executable pins: 87 in
codex_unit_test_bottom_pane_vim_wrap_checks over new
production state codex_bottom_pane_wrap_state (grapheme/
width wrapping, hanging spaces, cursor rows, masking,
desired-column vertical nav), codex_bottom_pane_vim_
register_state (elements, register capture/paste,
operator ranges) and codex_bottom_pane_vim_wrap_state
(vim modes, counts, find/search, replace mode and its
backspace recovery stack, semantic dot-repeat, undo,
remapped bindings, rich composer payloads).  Fail-open
first: empty linewise captures never replace the live
register, untrusted/ineffective dot replays abort without
mutating, search/find never split graphemes or enter
element labels, register debug output is redacted, rich
paste relabels image/paste payloads uniquely.  Assertions
not weakened; first pin runs froze failures root-fixed in
production (dot count replacement and last-change update
only on change, operator-w line cap only for counts above
one, dd versus dG trailing-newline range, search operator
line-start linewise range, multiline charwise paste-before
cursor, sequential rich label renumbering, Devanagari
vowel-sign grapheme segmentation in codex_textarea).
Two D snapshot pins transcribe frozen state rather than
golden frames (duplicate mention label retained while
image/paste labels are unique; prose preview rows checked
for width bound and space-insensitive content equality).
Modeled semantics registered: insert-mode Ctrl-W after a
rich yank in the same session is popup-owned on the draft
(recorded, not executed) while replace-mode Ctrl-W
executes; counted dot above one over a rich capture is a
no-op reconciliation guard.  Registered unwired gap: live
composer/textarea loops do not yet delegate to the new
state machine; pins cover decision surfaces, not
end-to-end PTY frames.  ococ overlap registered only; no
replacement.  Only occx/lib/tui/ files changed; not
pushed.

selftest 4708 checks ok (4619 baseline + 87 pins +
census + verdicts registry; dune build -j 2, separate
build dir, isolated worktree).
### Unit-test surface tui support round 5 line C chatwidget remainder (2026-12-27)

Last unclaimed chatwidget segments after round 4:
recording controls 13, split-flap 11, reasoning
status 9, plugin catalog 9, status_and_layout tail
(ambient pet 8, stopped hook 1, vt100 3) 12, realtime
settings 5, session metrics 5, security setup 5,
cloud skill 4, misalignment policy 4, skills mentions
4, bedrock catalog 3, clipboard image job 1 = 85
gross, all net new, checked by name against every
prior census and the verdicts registry; statusline
segments (F territory) and widgets/markdown (E)
deliberately avoided. Lion four-way: A pure semantic
32, B mock IO 30 (channel/event/metrics/title
harness), D snapshot golden 23 (format frozen,
state/wording pinned), C platform blocked 0. Dual
caliber, never mixed: A+B = 62 versus D = 23.
Standalone from the round-4 integrated base 3,972:
registered 4,057, residual 3,350 of 7,407; parallel
round-5 lines must not sum standalone figures.

Executable pins: 85 in
codex_unit_test_chatwidget_remainder_checks over new
production state codex_chatwidget_remainder_state.
Fail-open first: ambiguous device names never persist
a selection, stale image-paste completions are
discarded and staged files deleted, misalignment
blocks every op except voice stop and a late
turn-started never clears it, present-but-invalid
review findings withdraw authorization, inaccessible
or disabled apps never resolve as mentions, quoted
questions are inert, a dismissed security notice
stays dismissed for the same account across widgets
and usage-banner replacement, settings never start
audio, a queued terminal outcome precedes system
sleep. Upstream constants pinned 1:1: audio meter
noise floor 512, full scale 8,192, 5 segments, 12
frames, 100 ms sampling with 92 ms early-redraw
re-arm; ambient pet 9x5, wrap reserve 11 (69/80).
Registered unwired gap: live chatwidget loop does not
yet delegate to the new state module. Journey
criteria: empty/error states via empty channel
confirmation, catalog-unavailable, timeout and
no-image pins; overlay gate via beneath-modal picker,
pet modal/HUD suppression and misalignment popup
pins. ococ overlap registered only. Only
occx/lib/tui/ changed; not pushed.
selftest 4706 checks ok (4619 baseline + 85 pins +
census + verdicts registry; dune build -j 2, separate
build dir, isolated worktree). Pin-freeze failures
root-fixed in production, assertions not weakened:
meter/flap drop off-by-one, flap retention in rendered
glyphs not byte offsets, split bold opener waits,
cloud alias trailing bracket dash, image insert point
fixed at paste point.
### Unit-test surface tui support round 5 line E (2026-12-27)

Widgets/markdown/text-render adjacent cluster on the
round-4 integrated base (registered 3,972, residual
3,435 of 7,407; worktree fast-forwarded to a8465e07
before starting): markdown_render subclusters 74
(file citations 11, followups 6, list spacing 2,
local links 5, math display 16, math 8, mermaid 9,
preferences 4, task list 2, web links 11) + markdown
copy 5 + renderable flex 3 + highlight streaming 4
= 86 gross, all net new, checked by name against
every prior census and the verdicts registry;
round-3 E widgets/markdown/text avoided, blocked 0.
Lion four-way: A pure semantic 30, B mock IO 22
(cwd/terminal/theme/stream/native-renderer harness),
D snapshot golden 34, C platform blocked 0. Dual
caliber, never mixed: A+B = 52 versus D = 34 (golden
format frozen, state/wording pinned, never
auto-accepted). Registered 4,058, residual 3,349.

Executable pins: 86 in
codex_unit_test_markdown_text_render_adjacent_checks
over new production state
codex_markdown_text_render_adjacent_state, reusing
the exact local_links body. Fail-open first:
malformed/nested/escaped/code-span/HTML/existing-link
directives stay literal and never expand, sandbox
links are documents only in the cloud reader (host,
query, encoded slash/backslash and NUL reject),
unknown/ambiguous/oversized math and unsupported or
unclosed mermaid stay source, destinations hide only
behind a visible label on a supporting direct
terminal (multiplexer/unknown keep destinations),
malformed/reversed/overflowing file ranges reject.
Pin-freeze root fixes in production, assertions not
weakened: a full range-shaped but invalid location
suffix (e.g. :42:8-42:3) no longer resurrects as a
different valid range via a later colon in
codex_markdown_links_surface. Registered unwired
gap: live paint loop does not yet delegate to the
new state module; pins cover decision surfaces, not
end-to-end PTY frames. Journey criteria: empty/error
states via empty labels, malformed directives, empty
and unknown-language fences and oversized math pins;
overlay gate via label-only versus fallback link
presentation pins. ococ overlap registered only; no
replacement. Only occx/lib/tui/ files changed; not
pushed.
selftest 4707 checks ok (4619 baseline + 86 pins +
census + verdicts registry; dune build -j 2, separate
build dir, isolated worktree).
### Unit-test surface tui support round 5 line F (2026-12-27)

Keymap/terminal/theme/statusline cluster on the round-4
integrated base (registered 3,972, residual 3,435 of
7,407; worktree rebased to a8465e07 before starting):
key_hint 12 + labels 2 + keymap conflict 10 + consent 2
+ global find 2 + navigation 1 + select transcript 3 +
unicode 8 + voice 8 + keymap_setup capture 8 + menu 2 +
picker 1 + terminal keyboard modes 15 + style/theme 6 +
statusline metrics 2 + status-line settings 3 = 85 gross,
all net new (checked by name against every prior census
and the verdicts registry; round-2 terminal/theme/
statusline and round-3 keymap.rs clusters avoided),
blocked 0 whole tests. Lion four-way: A pure semantic
63, B mock IO 16 (channel/capture harness, chord
dispatch, child-process colour depth, metrics collector,
config save/reload), D snapshot golden 6 (capture/menu/
picker/hint frames, format frozen, state/wording pinned),
C platform blocked 0 (cfg(windows) AltGr arms inside
has_ctrl_or_alt and voice_toggle_reserves_text_input
skip-counted, never fake-cleared; cfg(unix) ctrl-z arm
runs on Linux). Dual caliber, never mixed: A+B = 79
versus D = 6. Registered 3,972 -> 4,057, residual
3,435 -> 3,350 of 7,407; parallel round-5 lines must not
sum standalone figures.

Executable pins: 85 in
codex_unit_test_keymap_terminal_theme_statusline_checks
over new production state
codex_keymap_terminal_theme_statusline_state. Fail-open
first: consent actions reject ambiguous Unicode strokes
(incl. chords and every expanded leader), ctrl-space and
shift-tab reservations reject configured chords, new
defaults yield to existing keys/prefixes while explicit
conflicts fail, voice shortcuts never intercept text
input and yield to overlay bindings, capture emits
nothing on cancel/auto-repeat/formatting characters/
physical Ctrl+C, unknown tmux format and inconclusive
WSL/VS Code detection keep keyboard enhancement
conservative, custom OTEL resources/headers suppress
builtin statusline reporting, failed provider writes
preserve file and live selection, remote sessions save
to the active local profile. Assertions not weakened.
Registered unwired gap: live TUI loops do not yet
delegate to the new state module; pins cover decision
surfaces, not PTY frames. Journey criteria: empty/error
states via unbound hints, malformed config, formatting-
character and unsupported-key capture pins; overlay gate
via voice-toggle overlay yield and picker geometry pins.
ococ overlap registered only; no replacement. Only
occx/lib/tui/ files changed; not pushed.
selftest 4706 checks ok (4619 baseline + 85 pins + census
+ verdicts registry; dune build -j 2, separate build dir,
isolated worktree; first pin run froze one failure,
page-up spec parsing, root-fixed in production,
assertion not weakened).

### Unit-test surface tui support round 6 line A app session/catalog (2026-12-27)

App session/catalog cluster on the round-5 integrated
base (registered 4,400, residual 3,007 of 7,407):
new_session_tests.rs remaining 38 (first test already
registered round 5 A) + realtime_requests.rs 25 +
model_catalog.rs 15 + rate_limits.rs 11 = 89 gross,
all net new, checked by name against every prior
census and the verdicts registry (none census-named
before); other round-6 lines avoided. Lion four-way
by primary assertion surface: A pure semantic 18,
B mock IO 53 (app-server/channel/fs harness),
D snapshot golden 18 (format frozen, state/wording
pinned, no auto-accept), C platform blocked 0 whole
tests (windows voice-snapshot path is a data branch
simulated on Linux). Dual caliber, never mixed:
A+B semantic pins 71 versus D 18. Standalone
registered 4,400 -> 4,489, residual 3,007 -> 2,918
of 7,407; parallel round-6 lines must not sum
standalone figures.

Executable pins: 89 in
codex_unit_test_app_session_catalog_checks over new
production state codex_app_session_catalog_state.
Fail-open first: quota/account/catalog/rate-limit
data scoped to active provider/account/thread/
generation, stale or mismatched completions never
actionable and never dismiss hard stops/advisories;
replacement failure keeps current task, draft,
config and policy with no unsubscribe; resume
requires the exact requested id; voice captions and
delegated speech delivered once to the owning thread
only, cancelled/stale attempts rejected, inactive
replay bounded at 16; migration/NUX only for
eligible deprecated/newest-announcement models with
visible existing targets; cloud-switch wait never
submits to the local thread and first Ctrl+C clears
the draft before quitting. Assertions not weakened;
pin-freeze fix in production: NUX selection now
takes the newest announcement first, so an exhausted
newest model yields none instead of falling back to
an older announcement. Registered unwired gap: live
app loop does not yet delegate to the new state
module; pins cover decision surfaces, not PTY
frames. Journey criteria: empty/error states via
unopened cloud resume, unavailable plan attachment,
replacement/handoff errors, failed voice save and
failed rate-limit read pins; overlay gate via
approval-pending named-resume and cloud-wait pins.
ococ overlap registered only; no replacement. Only
occx/lib/tui/ files changed; not pushed.
selftest 5149 checks ok (5058 baseline + 89 pins +
census + verdicts registry; dune build -j 2,
isolated worktree at this commit; shared-tree build
was blocked by a concurrent line syntax error and a
disk-quota failure, both outside this line).
### Unit-test surface tui support round 6 line C (2026-12-27)

Chatwidget tail + adjacent unclaimed A/B clusters on
the round-5 integrated base (registered 4,400,
residual 3,007 of 7,407): chatwidget small tail 11
(statusline contract, collaboration catalog, config
error, gateway notice, home cleanup, quick dials,
review picker, skills summary) + inline visualization
20 + external editor 15 + turn-end questions 11 +
temporary structured request 7 + task mentions 6 +
local settings 8 + tool output 8 = 86 gross, all net
new (checked by name against every prior census, the
verdicts registry and this file), 1 cfg(windows)
external-editor test platform blocked, never
fake-cleared, net 85. Lion four-way: A pure semantic
30, B mock IO 44, D snapshot golden 11, C platform
blocked 1. Dual caliber, never mixed: A+B = 74 versus
D = 11 (golden frozen, state/wording pinned, never
auto-accepted), plus C = 1. Pin/live dual count:
executable pins 85, live-wired 0. Standalone
registered 4,485, residual 2,922; parallel round-6
lines must not sum standalone figures.

Executable pins: 85 in
codex_unit_test_chatwidget_tail_adjacent_checks over
new production state
codex_chatwidget_tail_adjacent_state. Fail-open first:
parent-path/non-HTML/missing/oversized (2 MiB cap)
visualizations fall back explicitly and the viewer
sandbox is allow-scripts without allow-same-origin,
writable/symlinked/alias editor homes and read-only
carveouts under writable parents reject, malformed
turn-end question batches stay inline whole and never
renumber, temporary structured threads enforce
read-only and the 8,192-byte response cap, task search
uses indexed title listing only (never thread/search)
and the cloud title query stays local, managed
analytics consent beats launch flags and project
opt-in, tool preview keeps 3 rows with partially
displayed logical lines counted hidden and partial
URLs inventing no destination. Registered unwired
gap: live TUI loops do not yet delegate to the new
state module; pins cover decision surfaces, not PTY
frames. Journey criteria: empty/error states via
unavailable visualization, malformed question,
failed/oversized structured turn and no-change skills
summary pins; overlay gate via gateway notice,
review picker parent/draft restoration and quick-dial
menu pins. ococ overlap registered only. Only
occx/lib/tui/ files changed; not pushed.
selftest 5145 checks ok (5058 baseline + 85 pins +
census + verdicts registry; dune build -j 2, separate
build dir, isolated worktree at bfd7481a; first pin
run froze two failures, bullet display width and
stream-preview label, root-fixed in production,
assertions not weakened).
### Unit-test surface tui support round 6 line F (2026-12-27)

Terminal probe/event/frame cluster on the round-5
integrated base (registered 4,400, residual 3,007 of
7,407): terminal_probe 14 + startup_replay 8 +
exit_report 1 + images 10 + resize_reflow 5 + primary 1
+ iterm_session_status 7 + screen_reader 7 +
event_stream 14 + frame_requester 9 + frame_rate 2 +
link_pointer 4 + screen_size 5 = 87 gross, all net new
(checked by name against every prior census at
bfd7481a; windows probe/input arms not claimed),
blocked 0 whole tests. Lion four-way: A pure semantic
42, B mock IO 41 (socket/queue harness, env guard,
config seeding, fake event source, paused clock,
failing writer, backend size harness), D snapshot
golden 4 (deadline fill colour, iTerm status fields,
persisted status header, pointer sequences; format
frozen, state/wording pinned, never auto-accepted),
C platform blocked 0. Dual caliber, never mixed:
A+B = 83 versus D = 4. Registered 4,400 -> 4,487,
residual 3,007 -> 2,920 of 7,407 standalone; parallel
round-6 lines must not sum standalone figures.

Executable pins: 87 in
codex_unit_test_terminal_event_frame_checks over new
production state codex_terminal_event_frame_state.
Fail-open first: partial/malformed terminal replies
never become capabilities, oversized OSC payloads are
bounded without exposure, paste is never consumed as
a reply, Escape never overtakes queued Enter/paste,
queued gestures without mouse capture are dropped,
failed pointer writes keep cleanup armed, malformed
config edits never expose contents, detected screen
reader reduces motion even when persistence fails.
Pin-freeze root fix in production, assertion not
weakened: status header padding counts display width,
not bytes. Registered unwired gap: live TUI loops do
not yet delegate to the new state module; pins cover
decision surfaces, not PTY frames. Journey criteria:
empty/error states via empty probe replies, malformed
OSC/config and stream error pins; overlay gate via
capture-release pointer restore and selection-escape
ordering pins. ococ overlap registered only; no
replacement. Only occx/lib/tui/ files changed; not
pushed.
selftest 5325 checks ok on A+C+F head (dune build -j 2,
isolated tui tree; F pins 87 + census + registry).
### Unit-test surface tui support round 6 line E (2026-12-27)

Streaming text adjacent cluster on the round-5
integrated base (registered 4,400, residual 3,007 of
7,407): streaming/controller 45 + render_tests 17 +
chunking 9 + controller_preview_tests 16 = 87 gross,
all net new (checked by name against every prior
census and the verdicts registry; round-3/5 E
widgets/markdown/text-render clusters avoided),
blocked 0. Lion four-way: A pure semantic 25, B mock
IO 53 (controller/render/preview harness), D snapshot
golden 9 (format frozen, state/wording pinned, never
auto-accepted), C platform blocked 0. Dual caliber,
never mixed: A+B = 78 versus D = 9. Registered
4,400 -> 4,487, residual 3,007 -> 2,920 of 7,407
standalone; parallel round-6 lines must not sum
standalone figures.

Executable pins: 87 in
codex_unit_test_streaming_text_adjacent_checks over
new production state
codex_streaming_text_adjacent_state, reusing the
exact chunking policy and table holdback bodies.
Fail-open first: uncommitted table cells and partial
markdown structures stay newline-gated, unfinished
followup prompts and link destinations never expand
the preview, pipe prose without a delimiter is never
held back, already-emitted lines never re-queue on
resize, zero batch drains nothing, severe backlog
bypasses re-entry hold, directives/reference
definitions force canonical full render. Assertions
not weakened. Registered unwired gap: live stream
controller does not yet delegate to the new state
module; pins cover decision surfaces, not PTY frames.
Journey criteria: empty/error states via zero batch,
empty queue, unfinished link/followup and partial
structure pins; overlay gate via preview holdback
versus resumed prose pins. ococ overlap registered
only; no replacement. Only occx/lib/tui/ files
changed; not pushed.
selftest 5414 checks ok live in shared tree
(5058 round-5 baseline + 87 pins + census + verdicts
registry standalone = 5147; live count includes
parallel round-6 A/C/F lines; pin/live dual count,
dune build -j 2, separate build dir; first pin runs
froze failures in table-tail gating, pipe-prose
release, wrapped remainder, stable prefix, followup
quote boundaries and link destination balance,
root-fixed in production, assertions not weakened).

### Unit-test surface tui support round 6 line B transcript input/selection/copy (2026-12-27)

Input-adjacent unclaimed cluster after bottom_pane was
cleared in round 5 B, on the round-5 integrated base
(registered 4,400, residual 3,007 of 7,407):
transcript_view input 24 + selection 16 + copy_mode 21
+ follow_control 10 + copy_on_select 4 +
right_click_copy 2 + mutations 12 = 89 gross, all net
new, checked by name against every prior census and
the verdicts registry (names only in scenario
transcription, never census-registered), blocked 0.
Lion four-way: A pure semantic 53, B mock IO 8
(clipboard delivery / input guard), D snapshot golden
28, C platform blocked 0 whole tests (cfg(unix) mux
arm inside terminal_file_links runs on Linux).
Dual caliber, never mixed: A+B semantic pins 61 versus
D snapshot entries 28 (golden frozen, state/wording
pinned, never auto-accepted); 61 + 28 = 89.
Pin/live dual count: executable pins 89, live-loop
delegation 0 (registered unwired gap: live transcript
loop does not yet delegate to the new state module;
pins cover decision surfaces, not PTY frames).
Standalone registered 4,489, residual 2,918;
parallel round-6 lines must not sum standalone figures.

Executable pins: 89 in
codex_unit_test_transcript_input_selection_copy_checks
over new production state
codex_transcript_input_selection_copy_state
(fractional scroll accumulator, unit selection text,
link activation, document destinations, copy delivery,
follow control, page-join/mutation holds).  Fail-open
first: dragged/scrolled/released-elsewhere and
selection-mouse gestures never open links, modified
clicks open immediately, a selection clears only after
confirmed delivery of that same selection and a pending
copy finishes only the original, empty selections never
copy or reach the composer, copy-on-select waits for
release and never publishes primary, right-click
requires nonempty selection inside the transcript,
hidden follow control never consumes clicks, deliberate
pause survives empty click and height changes,
installers/archives never become terminal file links
while html/source/extensionless/pdf resolve without
reading files, copy payload is always original source
(mermaid, raw markdown, CRLF, disabled fenced table),
regrouping/hydration never fabricate unseen activity
and page joins hold only readers inside the replaced
group.  Assertions not weakened.  Journey criteria:
empty/error states via empty viewport, empty selection,
empty copy and empty drag pins; overlay gate via
selection-mouse, select-mode Enter and hidden-control
pins.  ococ overlap registered only; no replacement.
Only occx/lib/tui/ files changed; not pushed.
selftest 5149 checks ok (5058 baseline + 89 pins +
census + verdicts registry; dune build -j 2, separate
build dir, isolated worktree; first pin run froze one
failure, decimal scroll float drift, root-fixed with
milli-row accumulation, assertion not weakened).

### Unit-test surface tui support round 6 line D (2026-12-27)

App/history owned-transcript cluster on the round-5
integrated base (registered 4,400, residual 3,007 of
7,407; worktree fast-forwarded to bfd7481a before
starting): owned_transcript 37 + owned_transcript_input
15 + owned_transcript_browsing 8 + history_pagination 8
+ history_completion 3 + native_history 3 + history_ui
4 + history_hydration 4 + owned_transcript_follow 1 +
transcript_selection 2 = 85 gross, all net new, checked
by name against every prior census and the verdicts
registry; blocked 0. Lion four-way: A pure semantic 5,
B mock IO 48 (embedded app-server/clipboard/fs/terminal
harness), D snapshot golden 32 (format frozen,
state/wording pinned, never auto-accepted), C platform
blocked 0 (remote/SSH locality simulated as data branch
on Linux). Dual caliber, never mixed: A+B = 53 versus
D = 32. Pin/live double count: 85 executable pins,
live-wired 0. Registered 4,485, residual 2,922
standalone; parallel round-6 lines must not sum
standalone figures.

Executable pins: 85 in
codex_unit_test_app_history_owned_checks over new
production state codex_app_history_owned_state.
Fail-open first: terminal/viewed-image links never
resolve for foreign, remote, SSH or metadata-less
threads, paged yank copies only for the focused thread,
copy never escapes popup bounds or copy-on-select=Never
for automatic copies, incomplete history blocks
copy/save/export replacement with the upstream wording
and leaves any previous export untouched, stale
hydration completions never clobber the newer request,
escape is consumed by search/selection/find/details/
browsing before backtrack or quit, fresh-press-only
empty-enter/escape navigation, and no transcript
interaction edits the composer draft. Registered
unwired gap: live app loop does not yet delegate to the
new state module (live-wired 0); pins cover decision
surfaces, not PTY frames. Journey criteria: empty/error
states via empty draft, incomplete-history export,
provider-error and desktop-open-error pins; overlay
gate via plan-menu/slash-picker bounds and
escape-priority pins. ococ overlap registered only; no
replacement. Only occx/lib/tui/ files changed; not
pushed.
selftest 5145 checks ok (5058 baseline + 85 pins + census + verdicts registry; dune build -j 2, separate build dir removed after run, isolated worktree).

### Unit-test surface tui support round 6 integration (2026-12-27)

All six round-6 lines integrated on the round-5 base
(registered 4,400, residual 3,007 of 7,407): A 89 +
B 89 + C 85 net (86 gross, 1 blocked) + D 85 + E 87 +
F 87 = 522 net new. Dual caliber, never mixed: A+B
semantic pins 420 (71+61+74+53+78+83) versus D
snapshot frozen 102 (18+28+11+32+9+4); 420 + 102 =
522. Pin/live dual count: executable pins 522,
live-loop delegation 0 (registered unwired gap: live
loops do not yet delegate to the new state modules;
pins cover decision surfaces, not PTY frames).
Registered 4,400 -> 4,922, residual 3,007 -> 2,485.
Provider round twenty-seven login/local (37 mapped,
residual 138 -> 101) and appserver round28 integrated
alongside, separate calibers, never summed with tui.
Central dune build -j 2 bin/main.exe ok; tui selftest
5593 checks ok (5058 baseline + 522 pins + 6 census +
6 verdicts registries + integration pin); provider
selftest all self-checks passed; appserver selftest
1878 checks 0 failures on rerun (first run one timing
flake in attachment/list, not weakened, not hidden).
Not pushed.

### Unit-test surface tui support round 7 line E (2026-12-27)

Widgets/markdown/text remaining cluster on the
round-6 integrated base (registered 4,922, residual
2,485 of 7,407): markdown_render core 35 (wrap/list/
quote/code, table metrics/floors/bulk shrink,
spillover, web-link annotation) + render highlight
44 (guards, style conversion, syntax lookup, theme
registry, diff scopes) + live_wrap 6 = 85 gross, all
net new, checked by name against COVERAGE, every
prior census and the verdicts registry; blocked 0.
Lion four-way: A pure semantic 66, B mock IO 17
(theme fs/thread harness, link-annotation render
harness), D snapshot golden 2 (blank table
continuations, ANSI palette; format frozen, state
pinned, never auto-accepted), C platform blocked 0.
Dual caliber, never mixed: A+B = 83 versus D = 2.
Pin/live double count: 85 executable pins,
live-wired 0. Registered 5,007, residual 2,400
standalone; parallel round-7 lines must not sum
standalone figures.

Executable pins: 85 in
codex_unit_test_markdown_highlight_live_wrap_checks
over new production state
codex_markdown_highlight_live_wrap_state. Fail-open
first: code blocks and long URL-like tokens never
split, code-contained and non-web links never gain
web annotations while wrapped fragments keep the
complete destination, oversized/unknown-language
highlight input falls back to plain text (line-count
guard counts actual lines, not newline bytes),
invalid custom themes are excluded and warned about
with the upstream wording, spillover keeps sparse
pipe-syntax rows and non-HTML labels in the table,
bulk column shrink equals one-cell-at-a-time over
the full 64-case sweep. Registered unwired gap:
live render/highlight/live-wrap loops do not yet
delegate to the new state module (live-wired 0);
pins cover decision surfaces, not PTY frames.
Journey criteria: empty/error states via empty
highlight, unknown language/theme and missing custom
theme pins. ococ overlap registered only; no
replacement. Only occx/lib/tui/ files changed; not
pushed. Pins/census/registry verified standalone
(85 pins all ok; first run froze one failure, bash
long-token plain fallback, root-fixed with the
256-byte shell-token guard, assertion not weakened);
full tui selftest build blocked by disk quota and
the central build lock under parallel lines,
integrator to rerun (expected 5593 + 87 = 5680
standalone).

### Unit-test surface tui support round 7 line D (2026-12-27)

Transcript search/copy cluster on the round-6 integrated
base (registered 4,922, residual 2,485 of 7,407):
history_cell tests checked first and already fully
census-registered, so this line claims the remaining
transcript A/B semantic cluster transcript_view
search_tests 46 + markdown_copy_tests 29 +
table_copy_tests 13 = 88 gross, all net new, checked by
name against every prior census and the verdicts
registry (earlier scenario transcriptions of these files
were never census-registered), blocked 0. Lion four-way:
A pure semantic 35, B mock IO 35 (transcript/clipboard/
mouse harness), D snapshot golden 18 (format frozen,
state/wording pinned, never auto-accepted), C platform
blocked 0. Dual caliber, never mixed: A+B = 70 versus
D = 18. Pin/live double count: 88 executable pins,
live-wired 0. Standalone registered 5,010, residual
2,397; parallel round-7 lines must not sum standalone
figures.

Executable pins: 88 in
codex_unit_test_transcript_search_copy_checks over new
production state codex_transcript_search_copy_state.
Fail-open first: literal search never wraps past either
end and never fabricates a match in unloaded or failed
history (failed waits for explicit retry, empty query
cancels loading), jump-to-beginning waits for the oldest
page and skips the room header, partial copy never adds
unselected text (table cells, hidden destinations,
markup balanced around exactly the selection), whole
copy strips terminal controls while raw mode exposes
markdown, hard breaks survive only when selected,
entities never decode twice, leaving a match restores
presentation positions and collapses hidden expansion
while manual disclosures persist. Assertions not
weakened. Registered unwired gap: live transcript loop
does not yet delegate to the new state module
(live-wired 0); pins cover decision surfaces, not PTY
frames. Journey criteria: empty/error states via empty
query, failed history, whitespace answer and empty-cell
pins; overlay gate via selection-keys-precede-find and
dot footer/link-hint pins. ococ overlap registered only;
no replacement. Only occx/lib/tui/ files changed; not
pushed.
selftest: 88 pins + census ok standalone (ocamlc);
full dune selftest blocked in shared tree by disk quota
and a parallel line E compile error outside this line,
not weakened, not hidden; integration must rerun.

### Unit-test surface tui support round 7 line B bottom_pane request_user_input (2026-12-27)

Bottom_pane request-user-input cluster on the round-6
integrated base (registered 4,922, residual 2,485 of
7,407): request_user_input/mod.rs 77 + render_tests.rs 2
+ tests/long_question_tests.rs 10 = 89 gross, all net
new, checked name by name against COVERAGE, every prior
codex_unit_test_*census*.ml, checks modules and the
verdicts registry (names occur only in the bottom_pane
census/tail classification, never pinned); blocked 0.
Lion four-way: A pure semantic 50, B mock IO 18
(channel/timer/pane/paste harness), D snapshot golden 21
(format frozen, state/wording pinned, never
auto-accepted), C platform blocked 0. Dual caliber,
never mixed: A+B semantic pins 68 versus D snapshot
frozen 21; 68 + 21 = 89. Pin/live dual count: 89
executable pins, live-wired 0. Registered 5,011,
residual 2,396 standalone; parallel round-7 lines must
not sum standalone figures.

Executable pins: 89 in
codex_unit_test_bottom_pane_request_input_checks over
new production state
codex_bottom_pane_request_input_state (FIFO queue,
auto-resolution 60s hidden grace + 60s visible countdown
with snooze/expiry/reset, commit rules, esc/tab/
backspace focus transitions, footer tips, long-question
paging, grapheme truncation). Fail-open first:
highlighted or skipped options and uncommitted freeform
drafts submit empty, esc/interrupt drops committed
answers and queued requests, expiry emits only an empty
answer, stale resolved requests emit nothing, number
keys never steal composer text while typing or while a
chord is pending, custom submit binding wins over
paging/navigation. Registered unwired gap: live bottom
pane does not yet delegate to the new state module;
pins cover decision surfaces, not PTY frames. Journey
criteria: empty/error states via unanswered/empty
freeform/expiry pins; overlay gate via nonblocking-over-
picker and chord-pending pins. ococ overlap registered
only; no replacement. Only occx/lib/tui/ files changed;
not pushed.
selftest 6036 checks ok in shared tree (includes parallel round-7 lines; dune build -j 2, separate build dir).
### Unit-test surface tui support round 7 line C (2026-12-27)

Chatwidget status-surface remainder + adjacent
status/statusline clusters on the round-6 integrated
base (registered 4,922, residual 2,485 of 7,407):
chatwidget status surface 3 + statusline state 3 +
transcript 1 + turn lifecycle 2 = 9 (the only
unregistered chatwidget tests left; the two
chatwidget/status_state tests were already counted in
the expansion round and are not re-claimed) + status
card 39 + rate limits 2 + remote connection 4 +
thread usage 3 + statusline-provider discovery 7 +
inventory 3 + provider 4 + branch summary 6 + summary
shimmer 4 + thread color 3 = 84 gross, all net new
(checked by name against every prior census and by
file against the verdicts registry), blocked 0. Lion
four-way: A pure semantic 37, B mock IO 26, D snapshot
golden 21, C platform blocked 0. Dual caliber, never
mixed: A+B = 63 versus D = 21 (golden frozen,
state/wording pinned, never auto-accepted). Pin/live
dual count: executable pins 84, live-wired 0.
Standalone registered 5,006, residual 2,401; parallel
round-7 lines must not sum standalone figures.

Executable pins: 84 in
codex_unit_test_chatwidget_status_surface_checks over
new production state
codex_chatwidget_status_surface_state. Fail-open
first: ambiguous/conflicting inline status-surface
commands are atomic no-ops and session-only, cache
counts exceeding reported input hide totals, stale
monthly limits mark the snapshot stale, cached limits
hide credits without the flag, refreshing empty limits
stay unavailable, a visible project registration
blocks a discovered provider, targeted inventory
rejects another server, repeated inventory cursors
fail, only OPEN pull requests show, full-disk
permissions label danger-full-access/external-sandbox
unsoftened, websocket credentials never reach the
status card. Registered unwired gap: live TUI loops
do not yet delegate to the new state module; pins
cover decision surfaces, not PTY frames. Journey
criteria: empty/error states via missing/unavailable/
refreshing-empty limits, empty provider entries and
measured-zero totals pins; overlay gate via second-
Enter statusline setup and editor-save override pins.
ococ overlap registered only. Only occx/lib/tui/
files changed; not pushed.
selftest 6036 checks ok in shared tree (dune build
-j 2; includes parallel round-7 lines, standalone
84 pins + census + registry over the 5593 round-6
baseline = 5679; first pin runs froze failures in
monthly-spend decimal rounding and alpha version
comparison, root-fixed in production, assertions not
weakened).
### Unit-test surface tui support round 7 line F (2026-12-27)

Top-level misc / terminal hyperlink / tooltip cluster
on the round-6 integrated base (registered 4,922,
residual 2,485 of 7,407; keymap/terminal/theme
subdirectories already fully registered in earlier
rounds, checked by name against every prior census
and this file): terminal_hyperlinks 18 + debug_config
14 + tooltips 14 + update_versions 11 +
additional_dirs 6 + branch_summary 6 +
git_action_directives 6 + exec_command 4 +
external_editor 3 + npm_registry 3 = 85 gross, all
net new, 1 blocked.  Lion four-way: A pure semantic
56, B mock IO 19 (config-layer rendering, fake git/gh
runner, env/fs editor harness, trusted-file fs
checks), D snapshot golden 9 (format frozen,
state/wording pinned, never auto-accepted), C
platform blocked 1 (cfg(windows) device/pipe
hyperlink arm, skip-counted, never fake-cleared).
Dual caliber, never mixed: A+B semantic pins 75
versus D snapshot entries 9; 75 + 9 = 84 net.
Pin/live dual count: 84 executable pins, live-wired
0 (registered unwired gap: live loops do not yet
delegate to the new state module).  Registered
4,922 -> 5,006, residual 2,485 -> 2,401 standalone;
parallel round-7 lines must not sum standalone
figures.

Executable pins: 84 in
codex_unit_test_top_misc_terminal_theme_checks over
new production state codex_top_misc_terminal_theme_state.
Fail-open first: only web destinations receive OSC 8
and plain file links never promote, trusted workspace
files require confined regular inert sources (escape,
disguised-extension, hidden, missing and directory
candidates rejected), malformed git directives hide
without materializing actions, unknown or malformed
versions never produce notices, stale npm dist-tags
and missing root dist never read as ready, debug
config rendering never surfaces secret-looking values
or deny-read-blocked sandbox modes, add-dir warnings
fire exactly when the profile cannot write the cwd.
Assertions not weakened; first pin run froze 5
failures (balanced-parenthesis punctuation, repeated
label occurrence identity, scrolled-row viewport,
linked-cell diff, trusted-file fs mock entries),
root-fixed in the state/checks harness.  ococ overlap
registered only; no replacement.  Only occx/lib/tui/
files changed; not pushed.  selftest 5679 checks ok
(5593 baseline + 84 pins + census + verdicts
registry; dune build -j 2, separate build dir,
isolated worktree; first build hit disk quota under
parallel contention, rerun green).
### Unit-test surface tui support round 7 line A (2026-12-27)

App remaining cluster on the round-6 integrated base
(registered 4,922, residual 2,485 of 7,407): dots
reader 25 + dots directory 13 + dots reply 13 +
provider 14 + startup_defaults 12 + model_defaults 10
= 87 gross, all net new, checked by name against every
prior census, the verdicts registry and COVERAGE;
blocked 0. Lion four-way: A pure semantic 6, B mock IO
59 (embedded app-server/account/fs harness), D snapshot
golden 22 (format frozen, state/wording pinned, never
auto-accepted), C platform blocked 0. Dual caliber,
never mixed: A+B = 65 versus D = 22. Pin/live double
count: 87 executable pins, live-wired 0. Registered
5,009, residual 2,398 standalone; parallel round-7
lines must not sum standalone figures.

Executable pins: 87 in
codex_unit_test_app_dots_provider_defaults_checks over
new production state
codex_app_dots_provider_defaults_state. Fail-open
first: login change forgets visible and parked rooms
and never restores the previous draft, queued dot sends
recheck the account after waiting, deleted/hidden
messages never reappear through paging/quotes/read
targets, delayed confirmation clears only the original
draft, provider fallback requires a missing pin plus a
reliable non-blank default, only ambiguous or
may-have-committed writes invalidate the catalog,
startup read failure exits before thread creation, and
default-save errors never leak private config contents.
Assertions not weakened. Registered unwired gap: live
app loop does not yet delegate to the new state module
(live-wired 0); pins cover decision surfaces, not PTY
frames. Journey criteria: empty/error states via
404-recheck, discovery-warning, unsupported-list and
startup-failure pins; overlay gate via replies/room/
command-center escape-ownership pins. ococ overlap
registered only; no replacement. Only occx/lib/tui/
files changed; not pushed.
selftest 5682 checks ok (5593 baseline + 87 pins +
census + verdicts registry; dune build -j 2, separate
build dir, isolated worktree).

Support round 7 integration: A-F unified registry 5439/1968
(517 net, A+B semantic 424 vs D snapshot frozen 93, pin/live
517/0, wiring debt registered per cluster; provider residual
66, appserver blocked 14 pure native arms).
### Tui support round 8 line B: bottom_pane shell/status/slash (2026-12-27)

Bottom_pane remaining unclaimed cluster claimed by
unique registry ID: bottom_pane/mod.rs 44 +
chat_composer/status_surface_tests.rs 29 +
slash_commands.rs 16 = 89 gross, all net new (checked
name by name against COVERAGE, every prior census and
checks module and the verdicts registry; names only
in bottom_pane census/tail classification), blocked
0. Lion four-way: A pure semantic 40, B mock IO 25
(channel/timer/paste/view harness), D snapshot golden
24 (format frozen, state/wording pinned, never
auto-accepted), C platform blocked 0. Dual caliber,
never mixed: A+B = 65 versus D = 24. Pin/live double
count: 89 executable pins, live-wired 0. Registered
5,528, residual 1,879 standalone on the round-7
integrated base (5,439/1,968); parallel round-8 lines
must not sum standalone figures.

Executable pins: 89 in
codex_unit_test_bottom_pane_shell_status_checks over
new production state
codex_bottom_pane_shell_status_state. Fail-open
first: typed approval shortcuts during the 1s
typing-idle delay stay composer text and never
submit an approval, continued typing pushes the idle
deadline, dismissed delayed approvals never
resurface, esc dismisses skill/slash popups and
keeps agent-command editing instead of interrupting,
esc release after picker dismissal is ignored,
feature-gated slash commands never resolve while
dispatch-enforced gates still resolve for a specific
error, status rows yield to the draft and hints show
only whole. Assertions not weakened. Registered
unwired gap: live bottom pane does not yet delegate
to the new state module (live-wired 0); pins cover
decision surfaces, not PTY frames. ococ overlap
registered only; no replacement. Only occx/lib/tui/
files changed; not pushed.
selftest 6214 checks ok (6123 baseline + 89 pins +
census + verdicts registry; dune build -j 2, isolated
worktree on round-7 integrated base).

### Unit-test surface tui support round 8 line D (2026-12-27)

Widgets/markdown/text remaining cluster on the round-7
integrated base (registered 5,439, residual 1,968 of
7,407): markdown_render_tests.rs first 86 tests (bare/
table links, paragraphs, headings, blockquotes, lists,
inline code, reply colors, web/file links, code blocks,
horizontal rule) = 86 gross, all net new, checked by
file and name against COVERAGE, every prior census and
the verdicts registry; remaining 37 markdown_render_
tests (complex/html/table tail) stay residual, blocked
0. Lion four-way: A pure semantic 68, B mock IO 6
(reply-color palette/stream harness), D snapshot golden
12 (format frozen, state/wording pinned, never
auto-accepted), C platform blocked 0. Dual caliber,
never mixed: A+B = 74 versus D = 12. Pin/live double
count: 86 executable pins, live-wired 0. Registered
5,525, residual 1,882 standalone; parallel round-8
lines must not sum standalone figures.

Executable pins: 86 in
codex_unit_test_markdown_render_text_checks over new
production state codex_markdown_render_text_state.
Fail-open first: tilde/entity URLs keep complete
destinations and link columns survive styled fragments,
file destinations stay visible beside unrelated labels
while label-identical destinations suppress, invalid
percent escapes stay literal and percent decoding never
lossy-decodes, malformed file:// destinations stay
literal, unknown/no-language code stays plain, code
colors meeting no contrast fall back with a non-color
cue and never match the quote foreground silently.
First pin run froze 5 failures (quote foreground on
gray, windows-drive file URL slash, malformed file
destination, table row separator, snapshot label
percent form), root-fixed in production/pin harness,
assertions not weakened. Registered unwired gap: live
markdown/reply loops do not yet delegate to the new
state module (live-wired 0); pins cover decision
surfaces, not PTY frames. Journey criteria: empty/
error states via empty document, empty list items,
invalid percent and malformed destination pins; overlay
gate via wrapped reply emphasis and list file-link wrap
pins. ococ overlap registered only; no replacement.
Only occx/lib/tui/ files changed; not pushed.
selftest: 86 pins + census ok standalone (ocamlc);
full dune selftest to be rerun at integration under
parallel lines.
### Unit-test surface tui support round 8 line C (2026-12-27)

History/transcript remaining unclaimed clusters on the
round-7 integrated base (registered 5,439, residual
1,968 of 7,407; history_cell/* already fully
registered in earlier rounds, checked by file against
every prior verdicts cluster and by name against prior
census modules): select_mode 48 + transcript_reflow 13
+ markdown_element_copy 7 + source_cell 7 +
turn_details 1 = 76 gross, all net new, blocked 0.
transcript_view_tests.rs (47) remains unclaimed for a
later line; prompt_style already sits inside the
earlier follow/footer/layout/header 39. Lion four-way:
A pure semantic 49, B mock IO 15 (link open, configured
bindings, find/history paging, mouse, stream revision,
debounce clock), D snapshot golden 12 (format frozen,
state/wording pinned, never auto-accepted), C platform
blocked 0. Dual caliber, never mixed: A+B semantic
pins 64 versus D snapshot entries 12; 64 + 12 = 76
net. Pin/live dual count: 76 executable pins,
live-wired 0 (registered unwired gap: live transcript
loop does not yet delegate to
codex_transcript_select_reflow_state; wiring debt).
Standalone registered 5,515, residual 1,892; parallel
round-8 lines must not sum standalone figures.

Executable pins: 76 in
codex_unit_test_transcript_select_reflow_checks over
new production state codex_transcript_select_reflow_state
(grapheme document, caret/mark motions with counts,
yank operator over logical lines, find accept/cancel/
repeat, history paging, mouse units, table rectangle
and in-cell text marks, markdown block/section/list
marks, exact transcript_reflow scheduling port, copy
reconstruction for quote/table/task/link/image/math,
source-cell text builders, turn-details label).
Fail-open first: secret answers mask, hidden task
prompts never copy, empty yank preserves the caret,
passive mouse never re-anchors, delayed copy
confirmation never cancels a count, stale reflow width
never reads as repaired, mermaid copies as plain code
without the flowchart source. Assertions not weakened.
ococ overlap registered only; no replacement. Only
occx/lib/tui/ files changed; not pushed.

### Unit-test surface tui support round 8 line E (2026-12-27)

Keymap/terminal/theme/statusline remainder cluster on
the round-7 integrated base (registered 5,439, residual
1,968 of 7,407; the keymap/terminal/theme/statusline
subdirectories proper were already registered in rounds
2/3/5/7, so this line claims the remaining adjacent
unclaimed clusters, every name checked against all prior
censuses, checks modules, the verdicts registry and this
file): contrast 7 + resume-picker colour 5 + statusline
picker 6 + terminal resume 5 + prompt style 3 + windows
term-program 4 + windows colour-reply replay 8 + startup
colour replay 4 + statusline provider 1 + tooltip
keybinding 4 + OSC notifications 5 + alternate screen 11
+ scrollback 8 + size monitor 7 + analytics palette 6 +
composer hints 4 = 88 gross, 87 net new, 1 blocked.
The cfg(windows)-only terminal_probe/windows_tests.rs 9
stay unclaimed platform arms, not fake-cleared. Lion
four-way: A pure semantic 33, B mock IO 40, D snapshot
golden 14 (format frozen, state/wording pinned, never
auto-accepted), C platform blocked 1 (cfg(not(unix))
terminal-resume arm, skip-counted). Dual caliber, never
mixed: A+B semantic pins 73 versus D snapshot frozen 14;
73 + 14 = 87. Pin/live dual count: 87 executable pins,
live-wired 0. Registered 5,526, residual 1,881
standalone; parallel round-8 lines must not sum
standalone figures.

Executable pins: 87 in
codex_unit_test_terminal_theme_statusline_remainder_checks
over new production state
codex_terminal_theme_statusline_remainder_state (real
WCAG contrast resolution with bounded cache, OSC
10/11 colour-reply replay ranges, OSC 9/777 notification
encoding, alternate-screen mouse/keyboard-stack state,
scrollback strategy and size-monitor sampling). Fail-open
first: unknown palette/level falls back to terminal
defaults, paste-embedded/malformed/oversized colour
replies are preserved as user input, notification bodies
cannot inject control sequences, stale/dismissed
statusline actions never contact the server or start a
reader, discovery warnings carry no RPC details, resume
tokens are validated and redacted and side grants
withdraw the parent record until both profiles are safe,
cleanup write failures stay retryable without popping
the wrong screen's stack, stale resize/mouse samples
never redraw. Assertions not weakened; first standalone
pin run froze 3 failures (census A/B count, viewport row
offset, scroll-restore cleanup state), root-fixed in
production/census. Registered unwired gap: live TUI
loops do not yet delegate to the new state module; pins
cover decision surfaces, not PTY frames. Journey
criteria: empty/error states via unknown-palette,
failed-probe, discovery-warning and unavailable-provider
pins; overlay gate via picker focus, escape-ownership
and shortcut-guide paste pins. ococ overlap registered
only; no replacement. Only occx/lib/tui/ files changed;
not pushed.
selftest: 87 pins + census ok standalone (ocamlc);
full dune selftest blocked by parallel line D
codex_markdown_render_text_state.ml:846 warning-39
error in shared tree, not this partition.
### Unit-test surface tui support round 8 line C (2026-12-27)

History/transcript remaining unclaimed clusters on the
round-7 integrated base (registered 5,439, residual
1,968 of 7,407; history_cell/* already fully
registered in earlier rounds, checked by file against
every prior verdicts cluster and by name against prior
census modules): select_mode 48 + transcript_reflow 13
+ markdown_element_copy 7 + source_cell 7 +
turn_details 1 = 76 gross, all net new, blocked 0.
transcript_view_tests.rs (47) remains unclaimed for a
later line; prompt_style already sits inside the
earlier follow/footer/layout/header 39. Lion four-way:
A pure semantic 49, B mock IO 15 (link open, configured
bindings, find/history paging, mouse, stream revision,
debounce clock), D snapshot golden 12 (format frozen,
state/wording pinned, never auto-accepted), C platform
blocked 0. Dual caliber, never mixed: A+B semantic
pins 64 versus D snapshot entries 12; 64 + 12 = 76
net. Pin/live dual count: 76 executable pins,
live-wired 0 (registered unwired gap: live transcript
loop does not yet delegate to
codex_transcript_select_reflow_state; wiring debt).
Standalone registered 5,515, residual 1,892; parallel
round-8 lines must not sum standalone figures.

Executable pins: 76 in
codex_unit_test_transcript_select_reflow_checks over
new production state codex_transcript_select_reflow_state
(grapheme document, caret/mark motions with counts,
yank operator over logical lines, find accept/cancel/
repeat, history paging, mouse units, table rectangle
and in-cell text marks, markdown block/section/list
marks, exact transcript_reflow scheduling port, copy
reconstruction for quote/table/task/link/image/math,
source-cell text builders, turn-details label).
Fail-open first: secret answers mask, hidden task
prompts never copy, empty yank preserves the caret,
passive mouse never re-anchors, delayed copy
confirmation never cancels a count, stale reflow width
never reads as repaired, mermaid copies as plain code
without the flowchart source. Assertions not weakened.
ococ overlap registered only; no replacement. Only
occx/lib/tui/ files changed; not pushed.
selftest: 76 pins + census ok standalone (ocamlc
runner, dune -j 2 build of the three modules ok);
full tui selftest blocked in shared tree by a
warning-as-error in the parallel round-8 D line
file codex_markdown_render_text_state.ml, not this
line.

### Unit-test surface tui support round 8 line A (2026-12-27)

App startup-frame/transcript cluster on the round-7
integrated base (registered 5,439, residual 1,968 of
7,407): fresh_sparkle 11 + startup_frame 7 +
startup_prompts 5 + startup_warnings 5 + model_welcome
7 + empty_state_animation 5 + conversation_width 7 +
local_command_scroll 10 + resize_reflow 9 +
transcript_export 7 + transcript_composer 7 +
statusline_picker 6 = 86 gross, all net new, checked
by name against every prior census, checks module, the
verdicts registry and this file (chatwidget remainder
is only the two status_state tests already counted in
the expansion round, not re-claimed); blocked 0. Lion
four-way: A pure semantic 16, B mock IO 51, D snapshot
golden 19 (format frozen, state/wording pinned, never
auto-accepted), C platform blocked 0. Dual caliber,
never mixed: A+B = 67 versus D = 19. Pin/live double
count: 86 executable pins, live-wired 0, wiring debt
registered (live app loop does not yet delegate to
codex_app_startup_frame_transcript_state). Registered
5,525, residual 1,882 standalone; parallel round-8
lines must not sum standalone figures.

Executable pins: 86 in
codex_unit_test_app_startup_frame_transcript_checks
over new production state
codex_app_startup_frame_transcript_state. Fail-open
first: sparkle/logo only on a confirmed empty
untouched task and typed/inserted/paste/mention/real
work or disconnected routed input consumes it, picker
arming only on confirmed application, startup warnings
deduplicate without swallowing recurrence after
clearing, keymap validates before saving or applying,
export excludes hidden review prompts and nested
duplicates, transcript replacement needs explicit
consent for the exact resolved path and rejects a
redirected directory or changed file, discovery starts
a reader only on explicit selection and its bounded
warning never carries RPC details, dismissed setup
never contacts the server. Assertions not weakened.
Journey criteria: empty/error states via
empty-resume/fork/replay, save-failure reveal and
disconnected-feedback pins; overlay gate via
overlay/chord-untouched and modal-anchor pins. ococ
overlap registered only; no replacement. Only
occx/lib/tui/ files changed; not pushed.
selftest: 86 pins + census + registry ok standalone (ocamlc); full dune selftest blocked by parallel round-8 D warning 39 in codex_markdown_render_text_state.ml:846, not this partition.

### Unit-test surface tui support round 8 line F (2026-12-27)

Top-level startup/session/misc remainder cluster on
the round-7 integrated base (registered 5,439,
residual 1,968 of 7,407): hooks review 8 + recovery
6 + preflight 5 + presentation 3 + orchestration 2
+ archive commands 7 + unarchive prompt 7 + named
lookup 5 + managed defaults 6 + worktree startup 4
+ session start 2 + draft submission 5 + draft
layout 3 + pagination error 1 + session logs 1 +
sidebar image 3 + reactive 4 + realtime call 2 +
thread links 2 + image decode 2 + line truncation 1
+ footer selection 3 = 82 gross, all net new,
checked name by name against every prior census,
checks module, the verdicts registry and this file;
blocked 0.  Lion four-way: A pure semantic 18,
B mock IO 51 (fs/config/sqlite/server/pane/async
harness), D snapshot golden 13 (format frozen,
state/wording pinned, never auto-accepted),
C platform blocked 0.  Dual caliber, never mixed:
A+B semantic pins 69 versus D snapshot entries 13;
69 + 13 = 82 net.  Pin/live dual count: 82
executable pins, live-wired 0 (registered unwired
gap: live loops do not yet delegate to the new
state module).  Registered 5,439 -> 5,521, residual
1,968 -> 1,886 standalone; parallel round-8 lines
must not sum standalone figures.

Executable pins: 82 in
codex_unit_test_top_startup_session_misc_checks over
new production state
codex_top_startup_session_misc_state.  Fail-open
first: fragmented terminal replies and layout-mapped
ctrl-c never grant hook trust and picker progress
blocks selection, ambiguous or stale session names
refuse archive/delete/queue, archived sessions need
an explicit accept key (esc/n/2 cancel, ctrl-c/d
quit, release ignored), websocket credentials and
payloads never reach logs even at trace, realtime
calls require ChatGPT auth despite provider
credentials and permits die on account switch, only
exact codex://threads/<uuid> links navigate,
untrusted worktree sources recheck on reload,
private log spans stay off disk, oversized images
reject before decode.  Assertions not weakened.
ococ overlap registered only; no replacement.  Only
occx/lib/tui/ files changed; not pushed.
selftest 6207 checks ok (6123 baseline + 82 pins +
census + verdicts registry; dune build -j 2, separate
build dir, isolated worktree).

### Unit-test surface tui support round 9 line F (2026-12-27)

Resume-picker sources/archive/preview, MCP startup/login,
session resume, agents navigation, keymap gate and
first-screen animation remainder on the round-8
integrated base (registered 5,945, residual 1,462 of
7,407; keymap/onboarding/agents_overview proper already
fully census-registered, checked name by name against
every prior census, this file and the verdicts
registry): sources 11 + catalog 3 + page loading 1 +
archive 9 + transcript preview 9 + mcp startup 6 + mcp
login 5 + startup typeahead 1 + session resume 3 +
resume permissions 1 + reasoning resume 2 + cloud rows
3 + rollout history 5 + startup models 2 + saved
gateway 1 + keymap gate 2 + startup warning/flag 2 +
empty-state animation 8 + agents navigation 12 = 86
net new; gross 92 with 6 blocked (5 cfg(windows)
startup-handoff arms + 1 ignored PTY child, C,
skip-counted, not fake-cleared).  Lion four-way: A pure
semantic 16, B mock IO 52, D snapshot golden 18 (format
frozen, state/wording pinned, never auto-accepted), C
platform blocked 6.  Dual caliber, never mixed: A+B
semantic pins 68 versus D snapshot entries 18; 68 + 18
= 86 net.  Pin/live dual count: 86 executable pins,
live-wired 0, wiring debt 86 (registered unwired gap:
live loops do not yet delegate to
codex_resume_startup_agents_remainder_state).
Registered 5,945 -> 6,031, residual 1,462 -> 1,376
standalone; parallel round-9 lines must not sum
standalone figures.

Executable pins: 86 in
codex_unit_test_resume_startup_agents_remainder_checks
over new production state
codex_resume_startup_agents_remainder_state.
Fail-open first: directory filters query only the
owning backend, stale listing generations and old login
completions/browser opens are rejected, missing session
cwd metadata rejects instead of guessing, cloud history
installs only after login recheck, archive rejects the
current session and fires once, preview scan falls back
on rollback-in-tail/oversized records/budget exhaustion
instead of guessing, app-scoped MCP notifications never
render in the active thread, keymap view disables app
shortcuts while capturing, pending sandbox setup blocks
thread replacement, missing thread links preserve the
draft.  Assertions not weakened; standalone pin run
froze 1 type error in collab name resolution, root-fixed
in production state.  ococ overlap registered only; no
replacement.  Only occx/lib/tui/ files changed; not
pushed.

### Unit-test surface tui support round 9 line E (2026-12-27)

Widgets/top-level misc remainder cluster
(clipboard/theme/terminal/statusline/analytics/
sidebar class) on the round-8 integrated base
(registered 5,945, residual 1,462 of 7,407):
analytics activity_chart 8 + chat_panel 7 + client
17 + navigation 9 + clipboard routing 11 + worker
12 + wsl 2 + paste text 2 + paste macos 2 + paste
windows 1 + paste wsl_image 2 + sidebar linux 3 +
macos 3 + windows 4 + terminal_stderr 2 = 85 gross,
all net new, checked name by name against every
prior census, checks module, the verdicts registry
and this file (two names appear only in occurrence
harness-name pins, not unit registration).  Lion
four-way: A pure semantic 11, B mock IO 64
(server/fs/process/pane/async harness), D snapshot
golden 9 (chart/panel/wording snapshots; format
frozen, state/wording pinned, never auto-accepted),
C platform blocked 1 (ignored X11 native-copy test,
skip counted visible, never fake-green).  Dual
caliber, never mixed: A+B semantic pins 75 versus
D snapshot entries 9; 75 + 9 = 84 executable pins,
+1 blocked = 85 gross.  Pin/live dual count: 84
executable pins, live-wired 0, wiring debt balance
84 (live loops do not yet delegate to
codex_widgets_clipboard_analytics_sidebar_state).
Registered 5,945 -> 6,029, residual 1,462 -> 1,378
standalone; parallel round-9 lines must not sum
standalone figures.

Executable pins: 84 in
codex_unit_test_widgets_clipboard_analytics_sidebar_checks
over new production state
codex_widgets_clipboard_analytics_sidebar_state.
Fail-open first: account/user changes reject
analytics before requests and mid-response (incl.
plan history, every status), unknown plans expose
no credit breakdowns and make no request, invalid
ranges fail without requesting, expired clipboard
work is never copied/pasted and late completions
discard, empty copy touches no clipboard,
unavailable chat titles never render or open
details, guarded sidebar files refuse
renamed/replaced/symlink-aliased replacements and
executable transcript files refuse open, stderr
suppresses only while the terminal is owned and
already-redirected stderr is preserved.  Real
deviation caught and fixed in production code:
bar-level ratio overflowed at saturated extreme
totals (value * 4 wrap), now ratio-based.
Assertions not weakened.  ococ overlap registered
only; no replacement.  Only occx/lib/tui/ files
changed; not pushed.
selftest 6728 checks ok (6642 baseline + 84 pins +
census + verdicts registry; dune build -j 2,
separate build dir, TMPDIR isolated).

### Unit-test surface tui support round 9 line B (2026-12-27)

Picker/popup/list remainder cluster on the round-8
integrated base (registered 5,945, residual 1,462 of
7,407).  Assigned bottom_pane remaining surface was
verified by name against every prior census, checks
module, the verdicts registry and this file:
bottom_pane proper (composer/popup/picker/list) is
already census- and pin-complete (its only unpinned
census names are the mcp elicitation 23 already
claimed by the approval-elicitation expansion), so
this line takes the remaining census-unregistered
picker/popup/list-class surfaces: backtrack prompt
list 13 + external-agent migration picker/flow/source
22 + pets picker/model/ambient/asset/render 37 +
slash-command list 5 + update popup 7 = 84 gross, all
net new (prompt_snapshot is a distinct occurrence
from the bottom_pane one of the same name); blocked
0.  Lion four-way: A pure semantic 33, B mock IO 41,
D snapshot golden 10 (format frozen, state/wording
pinned, never auto-accepted), C platform blocked 0.
Dual caliber, never mixed: A+B = 74 versus D = 10.
Pin/live double count: 84 executable pins, live-wired
0, wiring debt balance 84 registered (live loops do
not yet delegate to
codex_picker_popup_backtrack_pets_state).  Registered
6,029, residual 1,378 standalone; parallel round-9
lines must not sum standalone figures.

Executable pins: 84 in
codex_unit_test_picker_popup_backtrack_pets_checks
over new production state
codex_picker_popup_backtrack_pets_state.  Fail-open
first: steer, in-progress, missing, stale and hidden
review/nested prompts never become editable, empty
migration selection never proceeds and numeric
shortcuts follow only visible actions, escape/ctrl
exits skip rather than import, pet manifests escaping
their directory or violating frame/animation bounds
are rejected, oversized downloads refuse without
mutating the buffer, ctrl-c/esc on the update popup
skip rather than update.  True deviation caught by a
frozen pin and fixed in production state: in the
migration customize view a numeric proceed shortcut
only proceeds when the actions area has focus;
from items focus it returns to summary.  Assertions
not weakened.  ococ overlap registered only; no
replacement.  Only occx/lib/tui/ files changed; not
pushed.


### Unit-test surface tui support round 9 line C (2026-12-27)

Chatwidget status/usage/permission/goal/model/activity
remaining cluster on the round-8 integrated base
(registered 5,945, residual 1,462 of 7,407):
multi_agents 7 + model_migration 6 + model catalog 6 +
permission_discovery 2 + footer_hint 3 + oss_selection 5
+ update_action 3 + local_chatgpt_auth 5 + recap 8 +
provider_selection 3 + reasoning_defaults 2 + analytics
account/connection/consumer 6 + dot live 3 +
stream_animation 2 + warning_notice 2 + tui_mode picker
3 + user_verification_requests 5 + analytics 14 = 85
gross, all net new, checked name by name against this
file, DIFFERENTIAL_SCAN_VERDICTS.md, every prior census,
checks module and the verdicts registry (update_prompt 7
excluded as already unit-pinned; prompt_snapshot is a
distinct occurrence); blocked 0.  Lion four-way: A pure
semantic 27, B mock IO 38 (server/fs/channel/clock
harness), D snapshot golden 20 (format frozen,
state/wording pinned, never auto-accepted), C platform
blocked 0.  Dual caliber, never mixed: A+B semantic pins
65 versus D snapshot entries 20; 65 + 20 = 85 net.
Pin/live dual count: 85 executable pins, live-wired 0,
wiring debt 85 (registered unwired gap: live loops do
not yet delegate to
codex_chatwidget_status_usage_model_activity_state).
Standalone registered 6,030, residual 1,377; parallel
round-9 lines must not sum standalone figures.

Executable pins: 85 in
codex_unit_test_chatwidget_status_usage_checks over new
production state
codex_chatwidget_status_usage_model_activity_state.
Fail-open first: interacted activity never changes
liveness, cloud permission discovery sends nothing and
reports server-selected permissions, background model
discovery never falls back to the default provider,
scoped-discovery version gate rejects old/unknown hosts,
api-key and missing local auth rejected with verbatim
wording, cancelled/discarded/reconnected user
verification never accepts a proof, failed tui-mode save
preserves the preference, hidden analytics rows never
leak, signed small credits keep exact precision.
Assertions not weakened.  ococ overlap registered only;
no replacement.  Only occx/lib/tui/ files changed; not
pushed.  selftest: 85 pins + census ok standalone
(ocamlc runner); dune build -j 2 of the full selftest
exe ok in a separate build dir, full run blocked by a
parallel round-9 D pin failure
(code_block_inside_unordered_list_item_is_indented),
not this line.

### Unit-test surface tui support round 9 line A (2026-12-27)

App thread/session/event/lifecycle remainder cluster
on the round-8 integrated base (registered 5,945,
residual 1,462 of 7,407): the still-unregistered
src/app/tests files turn_submission 9 +
pagination_completion 7 + browsing_pagination 1 +
external_writer_fork 3 + fork_workspace_roots 2 +
reasoning_resume 2 + projectless 3 + home_cleanup 1 +
transcript_selection 3 + cloud_rows 9 + cloud_feedback
2 + realtime_start 8 + realtime_handoff 1 +
luna_reserve_recovery 5 + advanced_reasoning 3 +
config_toggles 3 + connector_policy 3 +
unavailable_commands 4 + user_verification_routes 5 +
command_auth_daybreak 2 + approvals_reviewer_error 1 +
mcp_login 5 + quick_dials 3 = 85 gross, all net new,
checked by name against every prior census, checks
module, the verdicts registry and this file
(src/app/tests.rs itself already fully claimed
85 + 70 = 155, not re-claimed); blocked 0. Lion
four-way: A pure semantic 12, B mock IO 49, D snapshot
golden 24 (format frozen, state/wording pinned, never
auto-accepted), C platform blocked 0. Dual caliber,
never mixed: A+B = 61 versus D = 24. Pin/live double
count: 85 executable pins, live-wired 0, wiring debt
registered (live app loop does not yet delegate to
codex_app_thread_session_lifecycle_state). Registered
6,030, residual 1,377 standalone; parallel round-9
lines must not sum standalone figures.

Executable pins: 85 in
codex_unit_test_app_thread_session_lifecycle_checks
over new production state
codex_app_thread_session_lifecycle_state. Fail-open
first: untrusted worktree source or running
agent/terminal rejects before allocation,
misalignment stops queued turns/goals/forks and the
active side conversation, server-owned constrained
permissions never widened by launch overrides, stale
pagination/connector/login completions never displace
current state, external-writer fork never takes the
source lease and failure keeps the locked view/draft,
cloud history installs only after login recheck and
archived cloud tasks open read-only, rejected voice
start leaves no local capture and lifecycle actions
stop parked voice before removing its owner, private
delegated output stays hidden, luna recovery requires
permission and no remaining blocker and never
overrides manual choice or account change, feedback
shares only the consented thread, discarded-side
verification proofs ignored, failed quick-dial write
leaves file and memory unchanged. Assertions not
weakened. ococ overlap registered only; no
replacement. Only occx/lib/tui/ files changed; not
pushed.

### Unit-test surface tui support round 9 line D (2026-12-27)

History-cell/transcript/markdown/diff rendering
remainder cluster on the round-8 integrated base
(registered 5,945, residual 1,462 of 7,407):
markdown_render_tests 37 + insert_history 33 +
thread_transcript/other_items 3 + transcript_view 12
= 85 gross, all net new, checked name by name against
every prior census, checks module, the verdicts
registry and this file; blocked 0.  Lion four-way:
A pure semantic 39, B mock IO 30 (vt100 terminal/
palette/config harness), D snapshot golden 16 (format
frozen, state/wording pinned, never auto-accepted),
C platform blocked 0 (skip count visible: 0).  Dual
caliber, never mixed: A+B semantic pins 69 versus D
snapshot entries 16; 69 + 16 = 85 net.  Pin/live dual
count: 85 executable pins, live-wired 0, wiring debt
85 (live terminal/markdown/transcript loops do not
yet delegate to the new state module; registered, not
fake-wired).  Registered 5,945 -> 6,030, residual
1,462 -> 1,377 standalone; parallel round-9 lines
must not sum standalone figures.

Executable pins: 85 in
codex_unit_test_history_markdown_transcript_render_checks
over new production state
codex_history_markdown_transcript_render_state plus
the live Codex_markdown renderer.  Fail-open first:
untrusted control bytes in history text are stripped
and never emitted (screen-clear/clipboard OSC payload
cannot reach the terminal), link destinations carrying
controls are dropped to plain text, unfinished or
rejected patches keep their outcome wording instead of
rendering as completed diffs, hidden transcript entries
add no separator, unbound page keys are not consumed.
Assertions not weakened.  ococ overlap registered
only; no replacement.  Only occx/lib/tui/ files
changed; not pushed.

### Unit-test surface tui support round 9 integration (2026-12-27)

Six lines A-F unified registry on the round-8 base
(registered 5,945, residual 1,462 of 7,407): A app
thread/session/lifecycle 85, B picker/popup/backtrack/
pets 84, C chatwidget status/usage/model/activity 85,
D history/markdown/transcript render 85, E widgets/
clipboard/analytics/sidebar 84, F resume/startup/agents
remainder 86 = 509 net new, no overlap between lines.
Dual caliber, never mixed: A+B semantic pins 412 versus
D snapshot frozen 97; C platform blocked 7 skip-counted.
Pin/live double count: 509 pins, live-wired 0, wiring
debt 509 registered. Registered 6,454/7,407, residual
953. Integration pin
support_round_nine_integration_registry_pin in verdicts.

### Unit-test surface tui support round 10 line F (2026-12-28)

Keymap/terminal/theme/statusline/resume/startup
remainder cluster on the round-9 integrated base
(registered 6,454, residual 953 of 7,407):
windows_input_session 12 + focus_palette 12 +
live_palette 11 + terminal_probe windows 9 +
windows_key_sequence 9 + tui.rs 6 + inline_image_history
5 + owned_screen 5 + windows_console 4 + resize_reflow 4
+ tui_panic 2 + live/startup idle-escape 4 + activation
guard 1 + updates cache 1 + image cells 1 + notification
preview 1 + oss startup 1 = 88 gross, all net new,
checked name by name against this file,
DIFFERENTIAL_SCAN_VERDICTS.md, every prior census,
checks module and the verdicts registry (neighbouring
status_line_setup/title_setup/startup_submission/
mcp_startup clusters already claimed, not re-claimed);
blocked 3 PTY-child arms skip-counted, not fake-cleared.
Lion four-way: A pure semantic 16, B mock IO 60, D
snapshot golden 9 (format frozen, state/wording pinned,
never auto-accepted), C platform blocked 3.  Dual
caliber, never mixed: A+B semantic pins 76 versus D
snapshot entries 9; 76 + 9 = 85 net.  Pin/live dual
count: 85 executable pins, live-wired 0, wiring debt 85
(live loops do not yet delegate to
codex_keymap_terminal_startup_remainder_state).
Standalone registered 6,539, residual 868; parallel
round-10 lines must not sum standalone figures.

Executable pins: 85 in
codex_unit_test_keymap_terminal_startup_remainder_checks
over new production state
codex_keymap_terminal_startup_remainder_state.
Fail-open first: unprobed reporting never changed,
failed enable rollback retried without selecting framed
input, stale palette markers never close newer queries,
interleaved handoff Enter never submits the draft,
ctrl-c at directory trust writes no config, oversized
image cells never allocate, activation guard bounds
legacy presses.  Registered deviation: the pre-existing
activation guard surface in codex_app_info_backend_cli
models only a 1000ms block window without the
repeat/release/legacy-bound distinctions pinned here;
not edited (another line's file), wiring debt
registered.  Assertions not weakened.  ococ overlap
registered only; no replacement.  Only occx/lib/tui/
files changed; not pushed.

### Unit-test surface tui support round 10 line A (2026-12-28)

App-domain remainder cluster on the round-9 integrated
base (registered 6,454, residual 953 of 7,407): every
still-unregistered upstream app test (src/app/** plus
app_*.rs), checked by exact name against every prior
census, checks module, the verdicts registry and this
file = 76 gross, all net new; the app domain is
exhausted by this cluster (76 is the true remainder,
not padded to 85 from other domains).  Files:
app_command 2, app_server_approval_conversions 2,
cloud_environments 2, cloud_open 2, cloud_task_reads 1,
connector_mentions 2, daemon_menu 4,
experimental_features 3, input_ownership 2,
platform_actions 1, plugin_mentions 2, remote_control
4, retained_reply 3, right_click_paste 3,
safety_buffering 2, user_verification_errors 2,
user_verification 5, warnings 4, dots/automation 6,
provider/editor 4, tests copy_mode 1,
marketplace_upgrade 1, math_interruption 1,
misalignment_policy 1, permission_shortcuts 2,
plugin_catalog 1, security_setup 2,
sidebar_chooser_hover 1, sidebar_file_path 7,
streaming_interleave 1, voice_merge 1,
worktree_background_terminals 1 = 76.  Lion four-way:
A pure semantic 17, B mock IO 46, D snapshot golden 13
(format frozen, state/wording pinned, never
auto-accepted), C platform blocked 0 (skip count
visible: 0).  Dual caliber, never mixed: A+B = 63
versus D = 13.  Pin/live double count: 76 executable
pins, live-wired 0, wiring debt 76 registered (live app
loop does not yet delegate to
codex_app_remainder_state).  Registered 6,530,
residual 877 standalone; parallel round-10 lines must
not sum standalone figures.

Executable pins: 76 in
codex_unit_test_app_remainder_checks over new
production state codex_app_remainder_state.  Fail-open
first: realtime offer credentials and speech redacted
in diagnostics yet preserved for signaling, granted
permissions never widen the request, cloud task reads
require device selection plus retained message for the
same account and caller (fork/replay grant nothing),
managed policy removes daemon update actions, stale or
in-progress safety retries rejected, typed verification
reasons never leak raw provider diagnostics, late
proofs after cancellation suppressed, permission
shortcuts confirm without persisting and rejections
leave state unchanged, security setup skips
unavailable or mismatched notices, embedded deletions
revoke off-page replies, closed reply origins consume
without falling through.  Assertions not weakened.
ococ overlap registered only; no replacement.  Only
occx/lib/tui/ files changed; not pushed.

### Unit-test surface tui support round 10 line B (2026-12-28)

bottom_pane proper (composer/picker/popup/list) was
verified census- and pin-complete by name in round 9
line B, so this line takes the adjacent unregistered
overlay/menu/mention/question popup surfaces on the
round-9 integrated base (registered 6,454, residual 953
of 7,407): pager overlay 32 + daemon menu 4 + chooser
hover 1 + plugin catalog 1 + tui-mode picker 1 +
IDE-context prompt 7 + connector/plugin mentions 4 +
experimental features 3 + notifications 4 + async
question replies 5 + assistant directives 6 + app
command 2 + goal display 2 + motion 2 + permission
shortcuts 2 + copy mode 1 + right-click paste 1 +
marketplace upgrade 1 + security setup 2 + warnings
overlay 4 = 85 gross, all net new, checked name by name
against this file, DIFFERENTIAL_SCAN_VERDICTS.md and
every prior census/checks module (names absent as quoted
pins anywhere in occx/lib/tui); blocked 0.  Lion
four-way: A pure semantic 51, B mock IO 18, D snapshot
golden 16 (format frozen, state/wording pinned, never
auto-accepted), C platform blocked 0.  Dual caliber,
never mixed: A+B = 69 versus D = 16.  Pin/live double
count: 85 executable pins, live-wired 0, wiring debt 85
registered (live loops do not yet delegate to
codex_overlay_menu_mention_popup_state).  Standalone
registered 6,539, residual 868; parallel round-10 lines
must not sum standalone figures.

Executable pins: 85 in
codex_unit_test_overlay_menu_mention_popup_checks over
new production state
codex_overlay_menu_mention_popup_state.  Fail-open
first: stale copy/security-setup results and permission
rejections never mutate state, malformed or embedded
question envelopes and ambiguous directives stay
ordinary text, directive scan budget fails closed,
realtime credentials/speech never reach diagnostics,
managed policy and unavailable daemons offer no update
actions, disabled/uninstalled/admin-disabled plugins
and failed-batch connectors are never mentionable as
enabled, IDE selection/tab caps truncate with visible
notices.  Assertions not weakened.  ococ overlap
registered only; no replacement.  Only occx/lib/tui/
files changed; not pushed.

### Unit-test surface tui support round 10 line D (2026-12-28)

History-cell/transcript/markdown/diff rendering
remainder cluster on the round-9 integrated base
(registered 6,454, residual 953 of 7,407):
transcript_view_tests 34 + ui_tree_tests
26 + wrapping 10 + vt100_history 7 +
streaming/code_fence_render 5 + streaming/mermaid 3
= 85 gross, all net new, checked name by name against
every prior unit-test census, checks module, the
verdicts registry, this file and
DIFFERENTIAL_SCAN_VERDICTS.md; blocked 0.  Lion
four-way: A pure semantic 52, B mock IO 18 (vt100
terminal/palette/link-cell harness), D snapshot
golden 15 (format frozen, state/wording pinned, never
auto-accepted), C platform blocked 0 (skip count
visible: 0).  Dual caliber, never mixed: A+B semantic
pins 70 versus D snapshot entries 15; 70 + 15 = 85
net.  Pin/live dual count: 85 executable pins,
live-wired 0, wiring debt 85 (live transcript/render-tree/
streaming loops do not yet delegate to the new state
module; registered, not fake-wired).  Registered
6,454 -> 6,539, residual 953 -> 868 standalone;
parallel round-10 lines must not sum standalone
figures.

Executable pins: 85 in
codex_unit_test_transcript_render_tree_streaming_checks
over new production state
codex_transcript_render_tree_streaming_state (real
word-wrap with indents/hyphen/wide-unicode, prepend
anchors, beginning-wait cancellation, selection
autoscroll pause, mutable-history caching, tool-group
disclosure, inline-code/clamp/link-cell rendering,
tree limits, fence/mermaid holdback).  Fail-open first: stale pagination
results ignored, tree limits reject rather than
truncate, web links emitted only for http/https destinations
without controls (javascript:/control destinations
drop to plain text), ANSI/OSC sequences stripped from
history rows, hidden prompts and legacy progress
never render as completed content, unbound transcript
keys not consumed.  Assertions not weakened.  ococ
overlap registered only; no replacement.  Only
occx/lib/tui/ files changed; not pushed.

### Unit-test surface tui support round 10 line C (2026-12-28)

Chatwidget remainder cluster on the round-9 integrated
base (registered 6,454, residual 953 of 7,407): the
chatwidget directory itself is exhausted by prior
censuses except status_state 2, so this line takes the
chatwidget-adjacent remainder it drives:
chatwidget/status_state 2 + daybreak 4 + dot 20 +
ide_context 10 + managed_worktree 1 + session_lock 1 +
streaming 14 + system_sleep 7 + workspace_messages 2 +
app_server_session 26 = 87 gross, 85 net new, 2
platform-blocked, checked name by name against this
file, DIFFERENTIAL_SCAN_VERDICTS.md, every prior
census, checks module and the verdicts registry,
including parallel round-10 lines landed in the shared
tree (26 first-selected directives/async-question/
ide-prompt/code-fence-render/mermaid names dropped on
overlap with lines B/D, replaced by
app_server_session; body-transcription checks are not
unit registration).  Lion four-way: A pure semantic
23, B mock IO 41 (server/socket/channel/clock harness),
D snapshot golden 21 (format frozen, state/wording
pinned, never auto-accepted), C platform blocked 2
(windows pipe impersonation, macOS session lock;
skip-counted, never fake-green).  Dual caliber, never
mixed: A+B semantic pins 64 versus D snapshot entries
21; 64 + 21 = 85 net.  Pin/live double count: 85
executable pins, live-wired 0, wiring debt 85
(registered unwired gap: live loops do not yet
delegate to codex_chatwidget_dot_ide_streaming_state).
Standalone registered 6,539, residual 868; parallel
round-10 lines must not sum standalone figures.

Executable pins: 85 in
codex_unit_test_chatwidget_dot_ide_streaming_checks
over new production state
codex_chatwidget_dot_ide_streaming_state.  Fail-open
first: a different login or viewer never reuses a dot
room, rotated membership matters in workspaces,
download credentials stay scoped to backend content
(foreign/protocol-relative/userinfo links rejected),
unsafe world-writable socket parents rejected, IDE
fallback never after primary timeout/protocol error,
missing network rules grant nothing, repeated history
cursors and stale sleep results rejected, side chats
never request daybreak and automatic turns never
override an explicit off.  Assertions not weakened.
ococ overlap registered only; no replacement.  Only
occx/lib/tui/ files changed; not pushed.

### Unit-test surface tui support round 10 line E (2026-12-28)

Widgets/analytics/ui-tree/top-level misc remainder
cluster on the round-9 integrated base (registered
6,454, residual 953 of 7,407): analytics
account_layout 14 + dashboard 3 + mouse 3 + plot 14,
pager_overlay 4 + scrolling 2, ui_tree generated 1 +
allocate 1 + output 4 + prepare 1 + text 2 +
visual_fixture 15, status helpers 7, notifications 3,
motion 2, goal_display 2, top-level misc
activation/auto-review/security/queue/updates/
prompt/windows-sandbox 7 = 85 gross, all net new,
checked name by name against every prior census,
checks module, the verdicts registry, this file and
DIFFERENTIAL_SCAN_VERDICTS.md (four names appear only
in occurrence harness-name pins, not unit
registration).  Lion four-way: A pure semantic 22,
B mock IO 40 (server/fs/terminal/fixture harness),
D snapshot golden 22 (chart/dashboard/pager/fixture
snapshots; format frozen, state/wording pinned,
never auto-accepted), C platform blocked 1 (ignored
react-input export, skip counted visible, never
fake-green).  Dual caliber, never mixed: A+B
semantic pins 62 versus D snapshot entries 22;
62 + 22 = 84 executable pins, +1 blocked = 85 gross.
Pin/live double count: 84 executable pins, live-wired
0, wiring debt 84 (live loops do not yet delegate to
codex_widgets_analytics_ui_tree_misc_state).
Registered 6,454 -> 6,538, residual 953 -> 869
standalone; parallel round-10 lines must not sum
standalone figures.

Executable pins: 84 in
codex_unit_test_widgets_analytics_ui_tree_misc_checks
over new production state
codex_widgets_analytics_ui_tree_misc_state.
Fail-open first: unknown/unsupported/education plans
hide top chats and billing reports and skip loading,
pending/error accounts start no reports, clipped or
obsolete-frame mouse targets and stale refresh
targets act on nothing, wheel scrolls only the
painted body within bounds, unsafe security-setup
URLs (http, lookalike host, userinfo, nonstandard
port, javascript:) and terminal controls in titles
are rejected, unknown windows-sandbox policy allows
nothing and empty allowed list disables setup,
unclosed OSC 8 hyperlinks and cell geometry spilling
past the row are rejected instead of painted,
oversized retained runs are rejected even when paint
hides them, fixture regeneration requires explicit
opt-in and invalid settings are rejected, activation
guard suppresses until release with bounded legacy
presses.  Assertions not weakened.  ococ overlap
registered only; no replacement.  Only occx/lib/tui/
files changed; not pushed.
selftest: 84 pins + census ok standalone (ocamlc
runner); dune build -j 2 of the full selftest exe ok
in a separate build dir, full run blocked only by a
parallel round-10 D pin failure
(indent_consumes_width_leaving_one_char_space),
not this line.

### Unit-test surface tui support round 10 integration (2026-12-28)

Six lines A-F on the round-9 base (registered 6,454,
residual 953 of 7,407): A app remainder 76 (app domain
exhausted), B overlay/menu/mention popup-adjacent 85,
C chatwidget dot/ide/streaming/app-server-session 85,
D transcript/render-tree/streaming 85, E widgets/
analytics/ui-tree/misc 84, F keymap/terminal/startup
remainder 85.  Claimed net sum 500, but name-level union
across the six censuses found 42 duplicate names claimed
by two lines (A/B 26, B/E 13, B/F 1, E/F 2); unified net
new is 458, standalone figures never summed.  Dual
caliber, never mixed: A+B semantic pins 372 versus D
snapshot frozen 86; C platform blocked 6 skip-counted.
Pin/live double count: 458 pins, live-wired 0, wiring
debt 458 registered.  Registered 6,912/7,407, residual
495.  Integration pin
support_round_ten_integration_registry_pin in verdicts.

### Close round E wiring debt: chatwidget status/streaming/activity live (2026-12-28)

Base d4c11a43 (registered 7,024/7,407, residual 383,
tui selftest 7,974).  Audit: the chatwidget status
(codex_chatwidget_status_surface_state), streaming
(codex_chatwidget_dot_ide_streaming_state +
stream_tick_due) and activity
(codex_chatwidget_activity_rendering_aux_state) decision
modules were referenced only by their checks/selftest
registry; live dispatch (codex_chatwidget /
codex_interactive_session) and paint (codex_render /
codex_session_state) did not delegate to them.
Main-path clusters now live-wired (pin/live double
count: existing pins unchanged, live clusters 3,
representative live checks +13, selftest 7,987):
(1) status: inline /title and /statusline arguments
apply session-only via apply_inline in
handle_input_result and queued-slash drain (conflict
fail-closed with a notice cell, surface unchanged;
bare command still opens the setup picker);
status_line_items syncs; turn start/finish/interrupt
delegate to turn_start/turn_finish (begin_turn also
used by interactive queued-next and session-entry
initial prompt); paint projects the override items in
status_screen_line/status_styled_line (project_items,
run-state Working/Ready, use_colors honoured,
unavailable items omitted, --clear blanks the line);
terminal title projects the /title override and
approval Action Required via terminal_title, set on
approval entry/exit in blocking prompts.
(2) streaming: on_agent_delta tracks the unclosed
fence via fence_detect/possible_closing_line in
streaming_fence (tail text verbatim, cleared on close
and turn finish); the interactive repaint tick gates
on stream_repaint_due/stream_tick_due (stopped stream
never repaints).
(3) activity: on_activity_started/progress/completed/
recovered delegate to mk_row/apply_progress/
complete_row/recover_row (owning id/turn only);
pending rows paint above the composer in both
bottom_block_lines and bottom_styled_lines
(truncate_status, plain projection identical);
emit_exec/emit_patch/emit_mcp_tool_call register
started+completed rows; turn finish interrupts
still-pending rows; Working label delegates to
session_status.
Registered not-connected remainder (not fake-wired):
the root turn runner supplies only completed tool
results, so no live tool-start/progress supply exists
yet -- pending activity paint is reachable through
on_activity_started but not yet driven by a root
event; monthly-limit ambiguity is not supplied to
apply_inline (ambiguous_monthly:false, no live
rate-limit snapshot in chatwidget); status items
without a live value source (limits, tokens, branch,
provider, etc.) are omitted from the override paint,
not invented; all other functions in the three
modules remain pin-only wiring debt.  Assertions not
weakened; no new files; touched production files
under 2,000 lines except pre-existing
codex_interactive_session (2,172 -> 2,181) and the
selftest.  dune build -j 2 selftest exe ok, selftest
7,987 checks ok (TMPDIR inside worktree).  Not pushed.
### Closing round F wiring debt: keymap/terminal/theme/statusline (2026-12-28)

Live callers now delegate to the pinned decision
surfaces via
codex_keymap_terminal_theme_statusline_wiring:
leader chord dispatch (ctrl-x pending, p completes
presets, unknown passes through) and the /keymap
single-key capture gate (esc cancels, formatting /
F25+ / unmappable keys rejected fail-closed, ordinary
keys accepted with existing spec spelling) in
codex_interactive_session; terminal enter/restore
keyboard-enhancement push/reset in codex_terminal
(plain env flags 7 byte-identical, iTerm/Ghostty/tmux
flags 5, CODEX_TUI_DISABLE_KEYBOARD_ENHANCEMENT
suppresses the push); theme picker subtitle (tilde
custom-theme path vs fallback by width) and narrow
preview rows in codex_picker_surfaces fed by
codex_session_state bottom_override; statusline
default items (model-with-reasoning, current-dir,
thread-name) plain + styled in codex_render.
Representative transitions pinned in
codex_keymap_terminal_theme_statusline_wiring_checks
(23 pins) plus PTY harness drive of the real session
entry.  Pin/live: 23 live-wired transition pins;
registered remaining debt: tmux modifyOtherKeys
format probe (unknown format conservative flags 5),
statusline MCP reader lifecycle (no live provider
IO), keymap chord/leader capture modes beyond
single-key, theme side-by-side wide preview geometry.
Assertions not weakened; not pushed.

### Close-out integration: name-level 29 -> 0, wiring debt three buckets (2026-12-28)

User approved continuing in occx-close-a.  Line A
registered the last name-unregistered pool (ui_tree_tests
tail 17 + table_detect 12 name-registered, already in
arithmetic; A 21 / B 0 / D 8 / C 0, A+B 21 vs D 8 dual
caliber, pin/live 29/0, new wiring debt 17) and corrected
the ui-tree node cap pin 127 -> 256 per upstream decode.rs.
Dual ledger per lion: old arithmetic sequence frozen
unrevised at registered 7,024 / residual 383; bridge
383 = name-level 29 + arithmetic-only inflation 354 is one
sealed bucket, neither true residual nor cleared work, and
no cleared-354 may be reported by differencing; new
sequence is name-level only, 29 -> 0, trends not connected.
Name-level zero proves names registered, not connected:
decision numbers stay name-level unregistered 0 /
pin-only wiring debt (below) / journey-unverified, side by
side; 29 -> 0 is not tui cleared.

Wiring debt three buckets (lion), audited per domain with
bucket 1 cleared live this round: B approval/composer
(WIRING_DEBT.md: bucket1 side slash/no-shell gate and
paste-into-history-query connected, catalog gate early,
12 bucket2, bucket3 platform sub-arms only); C
history/transcript/bottom_pane
(WIRING_DEBT_HISTORY_BOTTOM_PANE.md: bucket1 5 clusters
live -- delayed approval/question typing-idle surfacing,
queued preview paint, ctrl-o copy strip+cap, copy
confirmed-delivery, /export clipboard+file no-overwrite;
bucket2/3 ledgered); D chatwidget/keymap/terminal/theme/
statusline/markdown/widgets
(WIRING_DEBT_CHATWIDGET_MARKDOWN.md: 81 modules audited,
23 reachable, 58 pin-only; bucket1 keymap config
resolution and statusline/title config readback connected
-- persisted rebinds/setup were silent no-ops; bucket2 48
modules + partials, bucket3 9 D/blocked/artifact).
Integration merge priority: inline /statusline and /title
override over config readback over defaults (defaults
byte-identical).  Bucket 2 is the registered first batch
after closing; bucket 3 (D snapshot frozen, blocked native
arms) stays separate and outside the closing criterion.
The debt list must be shown to the user before any closing
claim; the user unit-tests-pass criterion then stands with
caliber labelled.  Central dune build -j 2 ok, tui
selftest 8,108 checks ok.  Not pushed by workers.
