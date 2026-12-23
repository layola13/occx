# T7 tui coverage (second pass, breadth)

Upstream: `codex-rs/tui` at 52baeae. Counting口径: `.rs`
files under `codex-rs/tui/` (src + tests; `.snap` snapshot
files excluded).

| class | files |
|---|---|
| total .rs | 1529 |
| upstream test files (golden source) | 587 |
| non-test | 942 |
| surface transcribed (types/constants/pure logic in a named occx module) | 76 |
| stub-registered in `codex_inventory.ml` | 866 |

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
  spans. codex_surfaces: welcome/auth/trust rendering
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
