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
