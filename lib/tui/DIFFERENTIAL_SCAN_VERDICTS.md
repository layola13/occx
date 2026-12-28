# T7 tui differential scan verdicts (first pass, 2026-12-23)

Head 34a5b8f7. Scan registry 2,758 total; this line 269
entries (rounds 17-26, `codex_diff_scan_*.ml` in this
directory, surfaces extracted 1-269 in registry order).
Verdict per entry below; registration only, no semantic
code changed in this pass.

## Method / evidence

- Oracle: `/opt/hatch-image/bin/codex` codex-cli
  0.164.0-alpha.9, `--no-daemon` (default mode errors
  "no complete local package"; `agents` requires a
  shared server). Transcribed source: `~/workspace/codex`
  52baeae. occx: `_build/default/occx/bin/main.exe`
  (prebuilt, no dune build this pass).
- Isolation: `CODEX_HOME=~/workspace/occx-scan-home/tui/`
  (oracle-home / occx-home / oracle-mock-home /
  occx-mock-home / oracle-approval-home sub-homes),
  workdir `.../tui/workdir` (git seed), mock Responses
  provider on 127.0.0.1:18701 (assigned 18701-18720),
  fake env key only, no real login, no credential
  recorded (mock log: path + auth presence + length).
- PTY: tmux capture-pane (plain + escape) at
  20/40/80/120 cols, resize 120->40->80, scripted keys
  (typing, Ctrl-A/K/C/T, slash/mention popups, pickers,
  /status /diff /model /resume /theme /permissions
  /keymap /experimental /vim, mock turns: text,
  markdown table/code, long-narrow, exec tool +
  require_escalated approval overlay, Esc cancel),
  plus raw pty byte capture (oracle-raw-startup.raw
  2,560B: alt-screen 1049, bracketed paste 2004,
  mouse 1006, kitty-u, sync 2026, OSC10/11 query,
  OSC0 title, OSC7501 idle->working; occx-raw-startup
  .raw 134B, 0 ESC). Evidence dir:
  `~/workspace/occx-scan-home/tui/evidence/`
  (498 files incl. verdicts.json; oracle-*/occx-*
  .txt/.esc.txt per scenario).
- Source/golden: upstream 52baeae vs occx modules
  spot-checked (slash popup order/descriptions
  codex_slash.ml:42-51 = oracle frame; onboarding and
  approval wording codex_onboarding_auth_trust.ml /
  codex_approval.ml:79-133 = oracle frames; census
  recount 1,529 .rs / 1,670 .snap; filename-norm clean;
  prebuilt codex_tui_selftest.exe: 112 checks ok).
  Golden deciding-case execution beyond selftest was
  not run (no dune build per task); consistent below
  means source/golden-data level, not binary parity.

## Verdict rules

- consistent: deciding evidence offline (golden/data/
  pure function) matches source; or hybrid permission
  surface matches the user decision (entry 6).
- version-drift: oracle demonstrably differs from
  52baeae source while occx follows source. None
  confirmed this pass (see drift notes).
- true-diff: oracle surface reachable offline
  (onboarding / mock-provider main TUI / byte stream)
  and occx binary does not render it; or internal
  surface whose binary wiring is absent. Registered
  only, density-ordered below, not fixed here.
- blocked-live: oracle frame not capturable on this
  host without live daemon package / cloud account /
  desktop app / voice / non-Linux platform / real
  login. occx library transcription exists in the
  named module; binary wiring absence (root R1) is a
  secondary note, not double-counted as true-diff.

Permission hybrid (user decision): opencode
Once/Always/Reject interaction with codex wording/keys
is registered as decided, not a true diff (entry 6;
related 157/239/253/256 carry the same note where
applicable). Oracle approval frame wording matches
occx codex_approval.ml; occx TUI approval wiring is
absent under root R1, exec-path hybrid exists
(occx/conformance/pty_approval.py).

## Counts

- consistent: 30
- version-drift: 0
- true-diff: 102
- blocked-live: 137
- total: 269

By registry range (consistent/drift/true/blocked):
1-48: 4/0/39/5; 49-72: 0/0/12/12; 73-96: 0/0/13/11;
97-120: 1/0/4/19; 121-144: 1/0/0/23; 145-169:
11/0/10/4; 170-194: 6/0/3/16; 195-219: 3/0/0/22;
220-244: 1/0/5/19; 245-269: 3/0/16/6.

## True-diff density order (register only)

R1 (root, 102 entries): interactive TUI not wired in
occx binary. `occx/bin/main.ml` dispatch: interactive
TUI (and most commands) prints "occx vertical slice:
interactive TUI parsed and config loaded (N layers),
execution not yet implemented (upstream baseline
52baeae)" to stderr and exits 1, at every width
(20/40/80/120), for onboarding, composer, popups,
pickers, mock turns, approval, diff pager, resize.
Library tui modules (177 .ml, 103,618 lines) are
transcribed but not driven by the binary; integrator
aliases/stage remain pending per COVERAGE.md. Every
true-diff entry below is an instance of R1 unless
noted; fixing R1 (TUI loop + integrator wiring) is
the single highest-density item, ahead of any
per-surface frame diff, which cannot be measured
until frames exist.

Density within R1 by reachable surface class:
(1) startup/onboarding/composer/popups/pickers/help
(1-5,18-21,27,28,44,48); (2) turn rendering:
history/exec/diff/markdown/status/goal/feedback
(8-12,34,40,72,146-148,150-154,157,158);
(3) terminal byte surface: title/OSC7501/OSC9/
palette/hyperlink/mouse/panic/selection/editor
(13-17,22-26,46,47,67-71,87-90,94);
(4) text layout: width/bidi/truncate/copy-markup
(36-38,58,59,77-80); (5) blossom/empty-state/tooltip
(43,52-55,73-76,97-100); (6) config/settings/internal
dispatch-lifecycle reachable in main TUI
(179-182,238-242,247-249,251-258,260,262,264,266,268);
(7) misc reachable (7,31,35 is consistent,42 blocked).
No per-entry transcription bug was confirmed beyond
R1 this pass; frame-level diffs are unmeasurable
until R1 lands, then this registry should be re-run.

## Version drift: none confirmed

Candidates examined and rejected: model picker
GPT-6.1-Sol/GPT-6-Astra names exist in 52baeae
source; mention tabs, /presets, Approve-for-me,
f2-warning, Collaboration-mode status row all in
source; approval_policy="untrusted" rejection is in
source (core/src/config/mod.rs) -- occx config
accepting it is a config-track true diff, not drift;
oracle banner v0.164.0-alpha.9 vs source workspace
0.0.0 is a version label occx already copies
(--version identical both sides). Oracle alpha is
close to 52baeae on every captured frame.

## Blocked-live summary

137 entries: sidebar 105-144 (40, agents-overview/
daemon surface; oracle `agents` requires shared
server), backend/cloud/overview 183-191+195-216+
220-237 (49), agent-navigation/conversation-workspace
170-177 (8), daemon/remote 41+61-66 (7), clipboard
platform 60+81-86 (7), device login 101-104 (4,
real login not attempted), sleep/platform 49-51,
daybreak 91-93, vis viewer 95-96, voice 30,
headline 32, subscription 33, guardian 42,
announcement/desktop-tip 56-57, account/multi-agent
145+160+162+163, background account 243, parked/
reconnect/foreign/discovered/cloud-resume
250+259+261+263+265+267. Each needs a live daemon
package, cloud/account, desktop, voice, or
non-Linux platform oracle; re-run when available.

Consistent entries: 6, 35, 39, 45, 102, 140, 149, 155, 156, 159, 161, 164, 165, 166, 167, 168, 169, 178, 181, 189, 192, 193, 194, 217, 218, 219, 244, 245, 246, 269

True-diff entries: 1, 2, 3, 4, 5, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19, 20, 21, 22, 23, 24, 25, 26, 27, 28, 29, 31, 34, 36, 37, 38, 40, 43, 44, 46, 47, 48, 52, 53, 54, 55, 58, 59, 67, 68, 69, 70, 71, 72, 73, 74, 75, 76, 77, 78, 79, 80, 87, 88, 89, 90, 94, 97, 98, 99, 100, 146, 147, 148, 150, 151, 152, 153, 154, 157, 158, 179, 180, 182, 238, 239, 240, 241, 242, 247, 248, 249, 251, 252, 253, 254, 255, 256, 257, 258, 260, 262, 264, 266, 268

Blocked-live entries: 30, 32, 33, 41, 42, 49, 50, 51, 56, 57, 60, 61, 62, 63, 64, 65, 66, 81, 82, 83, 84, 85, 86, 91, 92, 93, 95, 96, 101, 103, 104, 105, 106, 107, 108, 109, 110, 111, 112, 113, 114, 115, 116, 117, 118, 119, 120, 121, 122, 123, 124, 125, 126, 127, 128, 129, 130, 131, 132, 133, 134, 135, 136, 137, 138, 139, 141, 142, 143, 144, 145, 160, 162, 163, 170, 171, 172, 173, 174, 175, 176, 177, 183, 184, 185, 186, 187, 188, 190, 191, 195, 196, 197, 198, 199, 200, 201, 202, 203, 204, 205, 206, 207, 208, 209, 210, 211, 212, 213, 214, 215, 216, 220, 221, 222, 223, 224, 225, 226, 227, 228, 229, 230, 231, 232, 233, 234, 235, 236, 237, 243, 250, 259, 261, 263, 265, 267

## Per-entry verdicts

| # | surface | verdict | methods | evidence |
|---|---|---|---|---|
| 1 | startup first frame / onboarding | true-diff | Pty_screen,Pty_narrow_resize,Pty_key_sequence | oracle-onboard-80x24/down/up + onboard-40/20 + oracle-mock-startup-80x24 vs occx-onboard-* (stub exit1) |
| 2 | composer editing basics | true-diff | Pty_key_sequence,Pty_narrow_resize | oracle-composer-type-80x24-typed/ctrla/ctrlk + narrow-40/20 vs occx-composer-* stub |
| 3 | paste burst / bracketed paste folding | true-diff | Pty_key_sequence,Byte_stream | oracle-paste-burst-pasted (300ch) vs occx-paste-burst stub; bracketed-paste mode in oracle-raw-startup.raw |
| 4 | slash command popup + dispatch | true-diff | Pty_key_sequence,Pty_narrow_resize | oracle-slash-popup-slash/mo (order+descriptions = occx codex_slash.ml:42-51) vs occx-slash-popup stub |
| 5 | file mention popup + fuzzy ranking | true-diff | Pty_key_sequence | oracle-mention-popup-at (Mentions tabs/skills) vs occx-mention-popup stub |
| 6 | approval overlay (exec/patch/mcp) | consistent | Pty_key_sequence,Pty_narrow_resize | oracle-turn-tool-approval5-approval (Would you like.../Yes, proceed (y)/don't ask again/No, and tell Codex...) = occx codex_approval.ml:79-133 wording; HYBRID by user decision, not a true diff; TUI wiring absence counted under root R1/#1, exec-path hybrid in occx/conformance/pty_approval.py |
| 7 | request_user_input / elicitation form | true-diff | Pty_key_sequence,Pty_narrow_resize | PTY class: oracle main-TUI frame reachable offline (mock provider 127.0.0.1:18701/onboarding captures in evidence/) vs occx binary stub 'interactive TUI ... execution not yet implemented' exit1 (occx-*-final.txt, occx-raw-startup.raw); library transcription in named module unwired (root R1) |
| 8 | history cells: user/assistant/reasoning | true-diff | Pty_screen,Pty_narrow_resize,Golden_snapshot | oracle-turn-hello/markdown-final vs occx-turn-* stub |
| 9 | exec cell rendering + truncation | true-diff | Pty_screen,Pty_narrow_resize | oracle-turn-tool-approval4-approval (Ran .../output cell) vs occx stub |
| 10 | diff rendering | true-diff | Pty_screen,Pty_narrow_resize,Golden_snapshot | oracle-diff-cmd-enter (pager, staged+untracked) vs occx-diff-cmd stub |
| 11 | markdown streaming + table holdback | true-diff | Pty_screen,Pty_narrow_resize | oracle-turn-markdown-final (table/code/list) vs occx stub |
| 12 | status line / status card / token usage | true-diff | Pty_screen,Pty_narrow_resize | oracle-status-cmd-enter (Model/provider/Permissions/Session/Token usage) vs occx stub |
| 13 | terminal title sanitization | true-diff | Byte_stream,Platform_oracle | oracle-raw-startup.raw OSC0 title x4 vs occx-raw-startup.raw 134B 0 ESC |
| 14 | program status OSC 7501/21337 | true-diff | Byte_stream,Platform_oracle | oracle-raw-startup.raw OSC7501 idle->working vs occx raw none |
| 15 | insert history / scrollback + reflow | true-diff | Pty_screen,Pty_narrow_resize,Byte_stream | oracle-resize-120-40-80-40/80 + turn-long-narrow vs occx stub |
| 16 | rendered/text selection + copy | true-diff | Pty_key_sequence,Byte_stream | PTY class: oracle main-TUI frame reachable offline (mock provider 127.0.0.1:18701/onboarding captures in evidence/) vs occx binary stub 'interactive TUI ... execution not yet implemented' exit1 (occx-*-final.txt, occx-raw-startup.raw); library transcription in named module unwired (root R1) |
| 17 | external editor handoff | true-diff | Pty_key_sequence,Byte_stream | PTY class: oracle main-TUI frame reachable offline (mock provider 127.0.0.1:18701/onboarding captures in evidence/) vs occx binary stub 'interactive TUI ... execution not yet implemented' exit1 (occx-*-final.txt, occx-raw-startup.raw); library transcription in named module unwired (root R1) |
| 18 | keymap setup + conflict detection | true-diff | Pty_key_sequence,Golden_snapshot | oracle-keymap-setup-enter (154 actions) vs occx stub; occx codex_keymap source |
| 19 | vim composer mode | true-diff | Pty_key_sequence | oracle-vim-toggle-enter (Vim mode enabled/Vim: Normal) vs occx stub |
| 20 | picker: resume/model/theme/skills | true-diff | Pty_key_sequence,Pty_narrow_resize | oracle-model-picker-enter/resume-picker-enter/theme-picker-enter vs occx stub |
| 21 | emoji picker + shortcodes | true-diff | Pty_key_sequence,Golden_snapshot | PTY class: oracle main-TUI frame reachable offline (mock provider 127.0.0.1:18701/onboarding captures in evidence/) vs occx binary stub 'interactive TUI ... execution not yet implemented' exit1 (occx-*-final.txt, occx-raw-startup.raw); library transcription in named module unwired (root R1) |
| 22 | notifications OSC9 / bell | true-diff | Byte_stream,Platform_oracle | PTY class: oracle main-TUI frame reachable offline (mock provider 127.0.0.1:18701/onboarding captures in evidence/) vs occx binary stub 'interactive TUI ... execution not yet implemented' exit1 (occx-*-final.txt, occx-raw-startup.raw); library transcription in named module unwired (root R1) |
| 23 | motion: shimmer/spinner/reduced | true-diff | Pty_screen,Platform_oracle | PTY class: oracle main-TUI frame reachable offline (mock provider 127.0.0.1:18701/onboarding captures in evidence/) vs occx binary stub 'interactive TUI ... execution not yet implemented' exit1 (occx-*-final.txt, occx-raw-startup.raw); library transcription in named module unwired (root R1) |
| 24 | terminal palette / colour quantisation | true-diff | Byte_stream,Golden_snapshot | oracle-raw-startup.raw OSC10/11 query vs occx raw none |
| 25 | hyperlinks OSC8 + web link display | true-diff | Byte_stream,Pty_screen | oracle-turn-markdown-final bare URL vs occx stub |
| 26 | image rendering / transcript images | true-diff | Pty_screen,Byte_stream,Platform_oracle | PTY class: oracle main-TUI frame reachable offline (mock provider 127.0.0.1:18701/onboarding captures in evidence/) vs occx binary stub 'interactive TUI ... execution not yet implemented' exit1 (occx-*-final.txt, occx-raw-startup.raw); library transcription in named module unwired (root R1) |
| 27 | pager overlay / transcript view | true-diff | Pty_key_sequence,Pty_narrow_resize | oracle-ctrl-t-transcript-ctrlt vs occx stub |
| 28 | session lifecycle: new/resume/fork/archive | true-diff | Pty_key_sequence,Golden_snapshot | oracle-resume-picker-enter (7 seeded mock sessions) vs occx stub |
| 29 | thread routing / multi-agent overview | true-diff | Pty_screen,Pty_key_sequence | oracle-agents-cmd-agents (agents requires shared server) + occx stub |
| 30 | realtime voice surface | blocked-live | Pty_screen,Platform_oracle | oracle frame not capturable here without live daemon/cloud/account/desktop/platform/voice (oracle default: 'no complete local package' w/o --no-daemon; agents: requires shared server); occx library transcription in named module, binary TUI wiring also absent (root R1 secondary) |
| 31 | update prompt / version notice | true-diff | Pty_screen,Golden_snapshot | PTY class: oracle main-TUI frame reachable offline (mock provider 127.0.0.1:18701/onboarding captures in evidence/) vs occx binary stub 'interactive TUI ... execution not yet implemented' exit1 (occx-*-final.txt, occx-raw-startup.raw); library transcription in named module unwired (root R1) |
| 32 | workspace headline / backend banners | blocked-live | Pty_screen,Pty_narrow_resize | oracle frame not capturable here without live daemon/cloud/account/desktop/platform/voice (oracle default: 'no complete local package' w/o --no-daemon; agents: requires shared server); occx library transcription in named module, binary TUI wiring also absent (root R1 secondary) |
| 33 | subscription / account labels | blocked-live | Golden_snapshot,Pty_screen | oracle frame not capturable here without live daemon/cloud/account/desktop/platform/voice (oracle default: 'no complete local package' w/o --no-daemon; agents: requires shared server); occx library transcription in named module, binary TUI wiring also absent (root R1 secondary) |
| 34 | goal display + elapsed | true-diff | Pty_screen,Golden_snapshot | PTY class: oracle main-TUI frame reachable offline (mock provider 127.0.0.1:18701/onboarding captures in evidence/) vs occx binary stub 'interactive TUI ... execution not yet implemented' exit1 (occx-*-final.txt, occx-raw-startup.raw); library transcription in named module unwired (root R1) |
| 35 | clock format locale | consistent | Golden_snapshot,Platform_oracle | source/golden-data: occx module vs upstream 52baeae; prebuilt codex_tui_selftest.exe 112 checks ok; golden execution beyond selftest not run (no dune build per task) |
| 36 | width: CJK/emoji/combining/ambiguous | true-diff | Pty_narrow_resize,Golden_snapshot | oracle-cjk-emoji-composer-cjk (40col) vs occx stub |
| 37 | bidi / RTL layout | true-diff | Pty_screen,Golden_snapshot | PTY class: oracle main-TUI frame reachable offline (mock provider 127.0.0.1:18701/onboarding captures in evidence/) vs occx binary stub 'interactive TUI ... execution not yet implemented' exit1 (occx-*-final.txt, occx-raw-startup.raw); library transcription in named module unwired (root R1) |
| 38 | centre-truncate path / document labels | true-diff | Golden_snapshot,Pty_narrow_resize | oracle-resize-120-40-80-40 path centre-truncate vs occx stub |
| 39 | JSON compact formatting in cells | consistent | Golden_snapshot | source/golden-data: occx module vs upstream 52baeae; prebuilt codex_tui_selftest.exe 112 checks ok; golden execution beyond selftest not run (no dune build per task) |
| 40 | feedback / diagnostics surfaces | true-diff | Pty_key_sequence,Golden_snapshot | PTY class: oracle main-TUI frame reachable offline (mock provider 127.0.0.1:18701/onboarding captures in evidence/) vs occx binary stub 'interactive TUI ... execution not yet implemented' exit1 (occx-*-final.txt, occx-raw-startup.raw); library transcription in named module unwired (root R1) |
| 41 | daemon present / remote control banners | blocked-live | Pty_screen | oracle frame not capturable here without live daemon/cloud/account/desktop/platform/voice (oracle default: 'no complete local package' w/o --no-daemon; agents: requires shared server); occx library transcription in named module, binary TUI wiring also absent (root R1 secondary) |
| 42 | guardian / auto-review transcript | blocked-live | Pty_screen,Golden_snapshot | oracle frame not capturable here without live daemon/cloud/account/desktop/platform/voice (oracle default: 'no complete local package' w/o --no-daemon; agents: requires shared server); occx library transcription in named module, binary TUI wiring also absent (root R1 secondary) |
| 43 | empty-state animation / turn tip / tooltips | true-diff | Pty_screen,Pty_narrow_resize | oracle-startup-120x40 blossom braille vs occx stub (absent at 80x24 oracle too) |
| 44 | shortcut help overlay | true-diff | Pty_key_sequence,Pty_narrow_resize | oracle-shortcuts-help-q vs occx stub |
| 45 | terminal size telemetry buckets | consistent | Golden_snapshot | source/golden-data: occx module vs upstream 52baeae; prebuilt codex_tui_selftest.exe 112 checks ok; golden execution beyond selftest not run (no dune build per task) |
| 46 | panic / restore paths | true-diff | Byte_stream,Pty_screen | oracle-ctrlc-ctrlc (Session ID, exit0) vs occx stub exit1 |
| 47 | mouse capture / scroll / click replay | true-diff | Pty_key_sequence,Byte_stream | oracle-raw-startup.raw mouse1006/alt1049/paste2004/kitty-u/sync2026 vs occx raw 0 ESC |
| 48 | config panel / settings popups | true-diff | Pty_key_sequence,Pty_narrow_resize | oracle-permissions-picker-enter/experimental-enter vs occx stub |
| 49 | system sleep linux logind inhibitor | blocked-live | Platform_oracle,Byte_stream | oracle frame not capturable here without live daemon/cloud/account/desktop/platform/voice (oracle default: 'no complete local package' w/o --no-daemon; agents: requires shared server); occx library transcription in named module, binary TUI wiring also absent (root R1 secondary) |
| 50 | system sleep macos powerd observation | blocked-live | Platform_oracle | oracle frame not capturable here without live daemon/cloud/account/desktop/platform/voice (oracle default: 'no complete local package' w/o --no-daemon; agents: requires shared server); occx library transcription in named module, binary TUI wiring also absent (root R1 secondary) |
| 51 | system sleep windows suspend callback | blocked-live | Platform_oracle | oracle frame not capturable here without live daemon/cloud/account/desktop/platform/voice (oracle default: 'no complete local package' w/o --no-daemon; agents: requires shared server); occx library transcription in named module, binary TUI wiring also absent (root R1 secondary) |
| 52 | empty-state blossom settled pose | true-diff | Pty_screen,Pty_narrow_resize,Golden_snapshot | oracle-startup-120x40 blossom vs occx stub |
| 53 | empty-state blossom replay click | true-diff | Pty_key_sequence,Pty_narrow_resize | PTY class: oracle main-TUI frame reachable offline (mock provider 127.0.0.1:18701/onboarding captures in evidence/) vs occx binary stub 'interactive TUI ... execution not yet implemented' exit1 (occx-*-final.txt, occx-raw-startup.raw); library transcription in named module unwired (root R1) |
| 54 | empty-state fade static mark | true-diff | Pty_screen,Golden_snapshot | PTY class: oracle main-TUI frame reachable offline (mock provider 127.0.0.1:18701/onboarding captures in evidence/) vs occx binary stub 'interactive TUI ... execution not yet implemented' exit1 (occx-*-final.txt, occx-raw-startup.raw); library transcription in named module unwired (root R1) |
| 55 | tooltip pool + key placeholder | true-diff | Pty_screen,Pty_narrow_resize,Golden_snapshot | PTY class: oracle main-TUI frame reachable offline (mock provider 127.0.0.1:18701/onboarding captures in evidence/) vs occx binary stub 'interactive TUI ... execution not yet implemented' exit1 (occx-*-final.txt, occx-raw-startup.raw); library transcription in named module unwired (root R1) |
| 56 | announcement tip selection | blocked-live | Golden_snapshot,Platform_oracle | oracle frame not capturable here without live daemon/cloud/account/desktop/platform/voice (oracle default: 'no complete local package' w/o --no-daemon; agents: requires shared server); occx library transcription in named module, binary TUI wiring also absent (root R1 secondary) |
| 57 | desktop app tooltip platform gate | blocked-live | Platform_oracle,Pty_narrow_resize | oracle frame not capturable here without live daemon/cloud/account/desktop/platform/voice (oracle default: 'no complete local package' w/o --no-daemon; agents: requires shared server); occx library transcription in named module, binary TUI wiring also absent (root R1 secondary) |
| 58 | markdown copy selection markup | true-diff | Pty_key_sequence,Golden_snapshot | PTY class: oracle main-TUI frame reachable offline (mock provider 127.0.0.1:18701/onboarding captures in evidence/) vs occx binary stub 'interactive TUI ... execution not yet implemented' exit1 (occx-*-final.txt, occx-raw-startup.raw); library transcription in named module unwired (root R1) |
| 59 | markdown copy quote/table/task | true-diff | Pty_key_sequence,Pty_narrow_resize,Golden_snapshot | PTY class: oracle main-TUI frame reachable offline (mock provider 127.0.0.1:18701/onboarding captures in evidence/) vs occx binary stub 'interactive TUI ... execution not yet implemented' exit1 (occx-*-final.txt, occx-raw-startup.raw); library transcription in named module unwired (root R1) |
| 60 | clipboard html rich copy | blocked-live | Golden_snapshot,Platform_oracle | oracle frame not capturable here without live daemon/cloud/account/desktop/platform/voice (oracle default: 'no complete local package' w/o --no-daemon; agents: requires shared server); occx library transcription in named module, binary TUI wiring also absent (root R1 secondary) |
| 61 | daemon startup exclusion matrix | blocked-live | Golden_snapshot,Pty_screen | oracle frame not capturable here without live daemon/cloud/account/desktop/platform/voice (oracle default: 'no complete local package' w/o --no-daemon; agents: requires shared server); occx library transcription in named module, binary TUI wiring also absent (root R1 secondary) |
| 62 | daemon compatibility restart prompt | blocked-live | Pty_key_sequence,Pty_narrow_resize | oracle frame not capturable here without live daemon/cloud/account/desktop/platform/voice (oracle default: 'no complete local package' w/o --no-daemon; agents: requires shared server); occx library transcription in named module, binary TUI wiring also absent (root R1 secondary) |
| 63 | daemon menu + confirmations | blocked-live | Pty_key_sequence,Pty_narrow_resize | oracle frame not capturable here without live daemon/cloud/account/desktop/platform/voice (oracle default: 'no complete local package' w/o --no-daemon; agents: requires shared server); occx library transcription in named module, binary TUI wiring also absent (root R1 secondary) |
| 64 | daemon telemetry outcome tags | blocked-live | Golden_snapshot,Platform_oracle | oracle frame not capturable here without live daemon/cloud/account/desktop/platform/voice (oracle default: 'no complete local package' w/o --no-daemon; agents: requires shared server); occx library transcription in named module, binary TUI wiring also absent (root R1 secondary) |
| 65 | remote control menu states | blocked-live | Pty_key_sequence,Pty_narrow_resize | oracle frame not capturable here without live daemon/cloud/account/desktop/platform/voice (oracle default: 'no complete local package' w/o --no-daemon; agents: requires shared server); occx library transcription in named module, binary TUI wiring also absent (root R1 secondary) |
| 66 | remote control operation errors | blocked-live | Pty_screen,Golden_snapshot | oracle frame not capturable here without live daemon/cloud/account/desktop/platform/voice (oracle default: 'no complete local package' w/o --no-daemon; agents: requires shared server); occx library transcription in named module, binary TUI wiring also absent (root R1 secondary) |
| 67 | hyperlink destination policy | true-diff | Byte_stream,Golden_snapshot | PTY class: oracle main-TUI frame reachable offline (mock provider 127.0.0.1:18701/onboarding captures in evidence/) vs occx binary stub 'interactive TUI ... execution not yet implemented' exit1 (occx-*-final.txt, occx-raw-startup.raw); library transcription in named module unwired (root R1) |
| 68 | trusted workspace file links | true-diff | Platform_oracle,Byte_stream | PTY class: oracle main-TUI frame reachable offline (mock provider 127.0.0.1:18701/onboarding captures in evidence/) vs occx binary stub 'interactive TUI ... execution not yet implemented' exit1 (occx-*-final.txt, occx-raw-startup.raw); library transcription in named module unwired (root R1) |
| 69 | bare URL detection trailing punctuation | true-diff | Pty_screen,Golden_snapshot | PTY class: oracle main-TUI frame reachable offline (mock provider 127.0.0.1:18701/onboarding captures in evidence/) vs occx binary stub 'interactive TUI ... execution not yet implemented' exit1 (occx-*-final.txt, occx-raw-startup.raw); library transcription in named module unwired (root R1) |
| 70 | hyperlink wrap remap fragments | true-diff | Pty_narrow_resize,Byte_stream | PTY class: oracle main-TUI frame reachable offline (mock provider 127.0.0.1:18701/onboarding captures in evidence/) vs occx binary stub 'interactive TUI ... execution not yet implemented' exit1 (occx-*-final.txt, occx-raw-startup.raw); library transcription in named module unwired (root R1) |
| 71 | hyperlink buffer marking wide cells | true-diff | Byte_stream,Pty_narrow_resize | PTY class: oracle main-TUI frame reachable offline (mock provider 127.0.0.1:18701/onboarding captures in evidence/) vs occx binary stub 'interactive TUI ... execution not yet implemented' exit1 (occx-*-final.txt, occx-raw-startup.raw); library transcription in named module unwired (root R1) |
| 72 | git diff warnings + headings | true-diff | Pty_screen,Pty_narrow_resize,Golden_snapshot | PTY class: oracle main-TUI frame reachable offline (mock provider 127.0.0.1:18701/onboarding captures in evidence/) vs occx binary stub 'interactive TUI ... execution not yet implemented' exit1 (occx-*-final.txt, occx-raw-startup.raw); library transcription in named module unwired (root R1) |
| 73 | blossom path raster coverage | true-diff | Pty_screen,Golden_snapshot | PTY class: oracle main-TUI frame reachable offline (mock provider 127.0.0.1:18701/onboarding captures in evidence/) vs occx binary stub 'interactive TUI ... execution not yet implemented' exit1 (occx-*-final.txt, occx-raw-startup.raw); library transcription in named module unwired (root R1) |
| 74 | blossom signed distance field morph | true-diff | Pty_screen,Pty_narrow_resize,Golden_snapshot | PTY class: oracle main-TUI frame reachable offline (mock provider 127.0.0.1:18701/onboarding captures in evidence/) vs occx binary stub 'interactive TUI ... execution not yet implemented' exit1 (occx-*-final.txt, occx-raw-startup.raw); library transcription in named module unwired (root R1) |
| 75 | blossom studio lighting palette | true-diff | Pty_screen,Byte_stream | PTY class: oracle main-TUI frame reachable offline (mock provider 127.0.0.1:18701/onboarding captures in evidence/) vs occx binary stub 'interactive TUI ... execution not yet implemented' exit1 (occx-*-final.txt, occx-raw-startup.raw); library transcription in named module unwired (root R1) |
| 76 | blossom sequence fade timing | true-diff | Pty_screen,Pty_key_sequence | PTY class: oracle main-TUI frame reachable offline (mock provider 127.0.0.1:18701/onboarding captures in evidence/) vs occx binary stub 'interactive TUI ... execution not yet implemented' exit1 (occx-*-final.txt, occx-raw-startup.raw); library transcription in named module unwired (root R1) |
| 77 | markdown copy block ancestry depth | true-diff | Pty_key_sequence,Golden_snapshot | PTY class: oracle main-TUI frame reachable offline (mock provider 127.0.0.1:18701/onboarding captures in evidence/) vs occx binary stub 'interactive TUI ... execution not yet implemented' exit1 (occx-*-final.txt, occx-raw-startup.raw); library transcription in named module unwired (root R1) |
| 78 | markdown copy table grid cell hit | true-diff | Pty_key_sequence,Pty_narrow_resize | PTY class: oracle main-TUI frame reachable offline (mock provider 127.0.0.1:18701/onboarding captures in evidence/) vs occx binary stub 'interactive TUI ... execution not yet implemented' exit1 (occx-*-final.txt, occx-raw-startup.raw); library transcription in named module unwired (root R1) |
| 79 | markdown copy table rectangle render | true-diff | Pty_key_sequence,Golden_snapshot | PTY class: oracle main-TUI frame reachable offline (mock provider 127.0.0.1:18701/onboarding captures in evidence/) vs occx binary stub 'interactive TUI ... execution not yet implemented' exit1 (occx-*-final.txt, occx-raw-startup.raw); library transcription in named module unwired (root R1) |
| 80 | markdown copy table fragment merge | true-diff | Pty_key_sequence,Pty_narrow_resize,Golden_snapshot | PTY class: oracle main-TUI frame reachable offline (mock provider 127.0.0.1:18701/onboarding captures in evidence/) vs occx binary stub 'interactive TUI ... execution not yet implemented' exit1 (occx-*-final.txt, occx-raw-startup.raw); library transcription in named module unwired (root R1) |
| 81 | clipboard worker busy primary retain | blocked-live | Pty_key_sequence,Platform_oracle | oracle frame not capturable here without live daemon/cloud/account/desktop/platform/voice (oracle default: 'no complete local package' w/o --no-daemon; agents: requires shared server); occx library transcription in named module, binary TUI wiring also absent (root R1 secondary) |
| 82 | clipboard worker setup abandon | blocked-live | Platform_oracle,Byte_stream | oracle frame not capturable here without live daemon/cloud/account/desktop/platform/voice (oracle default: 'no complete local package' w/o --no-daemon; agents: requires shared server); occx library transcription in named module, binary TUI wiring also absent (root R1 secondary) |
| 83 | clipboard worker read queueing | blocked-live | Pty_key_sequence,Platform_oracle | oracle frame not capturable here without live daemon/cloud/account/desktop/platform/voice (oracle default: 'no complete local package' w/o --no-daemon; agents: requires shared server); occx library transcription in named module, binary TUI wiring also absent (root R1 secondary) |
| 84 | clipboard wsl clip writer choice | blocked-live | Platform_oracle | oracle frame not capturable here without live daemon/cloud/account/desktop/platform/voice (oracle default: 'no complete local package' w/o --no-daemon; agents: requires shared server); occx library transcription in named module, binary TUI wiring also absent (root R1 secondary) |
| 85 | clipboard wsl powershell fallback | blocked-live | Platform_oracle,Byte_stream | oracle frame not capturable here without live daemon/cloud/account/desktop/platform/voice (oracle default: 'no complete local package' w/o --no-daemon; agents: requires shared server); occx library transcription in named module, binary TUI wiring also absent (root R1 secondary) |
| 86 | clipboard primary local only | blocked-live | Platform_oracle,Pty_key_sequence | oracle frame not capturable here without live daemon/cloud/account/desktop/platform/voice (oracle default: 'no complete local package' w/o --no-daemon; agents: requires shared server); occx library transcription in named module, binary TUI wiring also absent (root R1 secondary) |
| 87 | hyperlink paragraph scroll alignment | true-diff | Pty_screen,Pty_narrow_resize,Byte_stream | PTY class: oracle main-TUI frame reachable offline (mock provider 127.0.0.1:18701/onboarding captures in evidence/) vs occx binary stub 'interactive TUI ... execution not yet implemented' exit1 (occx-*-final.txt, occx-raw-startup.raw); library transcription in named module unwired (root R1) |
| 88 | hyperlink rows prewrapped clip | true-diff | Pty_narrow_resize,Byte_stream | PTY class: oracle main-TUI frame reachable offline (mock provider 127.0.0.1:18701/onboarding captures in evidence/) vs occx binary stub 'interactive TUI ... execution not yet implemented' exit1 (occx-*-final.txt, occx-raw-startup.raw); library transcription in named module unwired (root R1) |
| 89 | hyperlink source wrapped projection | true-diff | Pty_narrow_resize,Golden_snapshot | PTY class: oracle main-TUI frame reachable offline (mock provider 127.0.0.1:18701/onboarding captures in evidence/) vs occx binary stub 'interactive TUI ... execution not yet implemented' exit1 (occx-*-final.txt, occx-raw-startup.raw); library transcription in named module unwired (root R1) |
| 90 | hyperlink cell marking skip wide | true-diff | Byte_stream,Pty_narrow_resize | PTY class: oracle main-TUI frame reachable offline (mock provider 127.0.0.1:18701/onboarding captures in evidence/) vs occx binary stub 'interactive TUI ... execution not yet implemented' exit1 (occx-*-final.txt, occx-raw-startup.raw); library transcription in named module unwired (root R1) |
| 91 | daybreak program per turn | blocked-live | Golden_snapshot,Pty_screen | oracle frame not capturable here without live daemon/cloud/account/desktop/platform/voice (oracle default: 'no complete local package' w/o --no-daemon; agents: requires shared server); occx library transcription in named module, binary TUI wiring also absent (root R1 secondary) |
| 92 | daybreak side chat standard only | blocked-live | Pty_key_sequence,Golden_snapshot | oracle frame not capturable here without live daemon/cloud/account/desktop/platform/voice (oracle default: 'no complete local package' w/o --no-daemon; agents: requires shared server); occx library transcription in named module, binary TUI wiring also absent (root R1 secondary) |
| 93 | daybreak notice switch target | blocked-live | Pty_screen,Golden_snapshot | oracle frame not capturable here without live daemon/cloud/account/desktop/platform/voice (oracle default: 'no complete local package' w/o --no-daemon; agents: requires shared server); occx library transcription in named module, binary TUI wiring also absent (root R1 secondary) |
| 94 | inline vis directive rewrite | true-diff | Pty_screen,Golden_snapshot | PTY class: oracle main-TUI frame reachable offline (mock provider 127.0.0.1:18701/onboarding captures in evidence/) vs occx binary stub 'interactive TUI ... execution not yet implemented' exit1 (occx-*-final.txt, occx-raw-startup.raw); library transcription in named module unwired (root R1) |
| 95 | inline vis viewer materialize | blocked-live | Platform_oracle,Golden_snapshot | oracle frame not capturable here without live daemon/cloud/account/desktop/platform/voice (oracle default: 'no complete local package' w/o --no-daemon; agents: requires shared server); occx library transcription in named module, binary TUI wiring also absent (root R1 secondary) |
| 96 | inline vis context resolve gates | blocked-live | Golden_snapshot,Platform_oracle | oracle frame not capturable here without live daemon/cloud/account/desktop/platform/voice (oracle default: 'no complete local package' w/o --no-daemon; agents: requires shared server); occx library transcription in named module, binary TUI wiring also absent (root R1 secondary) |
| 97 | blossom braille raster settled | true-diff | Pty_screen,Golden_snapshot | oracle-startup-120x40 braille blossom vs occx stub |
| 98 | blossom braille morph phases | true-diff | Pty_screen,Pty_narrow_resize | PTY class: oracle main-TUI frame reachable offline (mock provider 127.0.0.1:18701/onboarding captures in evidence/) vs occx binary stub 'interactive TUI ... execution not yet implemented' exit1 (occx-*-final.txt, occx-raw-startup.raw); library transcription in named module unwired (root R1) |
| 99 | blossom braille pixel fit | true-diff | Platform_oracle,Pty_screen | PTY class: oracle main-TUI frame reachable offline (mock provider 127.0.0.1:18701/onboarding captures in evidence/) vs occx binary stub 'interactive TUI ... execution not yet implemented' exit1 (occx-*-final.txt, occx-raw-startup.raw); library transcription in named module unwired (root R1) |
| 100 | blossom braille colour averaging | true-diff | Golden_snapshot,Byte_stream | PTY class: oracle main-TUI frame reachable offline (mock provider 127.0.0.1:18701/onboarding captures in evidence/) vs occx binary stub 'interactive TUI ... execution not yet implemented' exit1 (occx-*-final.txt, occx-raw-startup.raw); library transcription in named module unwired (root R1) |
| 101 | device login needs gate | blocked-live | Golden_snapshot,Platform_oracle | oracle frame not capturable here without live daemon/cloud/account/desktop/platform/voice (oracle default: 'no complete local package' w/o --no-daemon; agents: requires shared server); occx library transcription in named module, binary TUI wiring also absent (root R1 secondary) |
| 102 | device login provider selection | consistent | Golden_snapshot | source/golden-data: occx module vs upstream 52baeae; prebuilt codex_tui_selftest.exe 112 checks ok; golden execution beyond selftest not run (no dune build per task) |
| 103 | device login older server probe | blocked-live | Golden_snapshot,Platform_oracle | oracle frame not capturable here without live daemon/cloud/account/desktop/platform/voice (oracle default: 'no complete local package' w/o --no-daemon; agents: requires shared server); occx library transcription in named module, binary TUI wiring also absent (root R1 secondary) |
| 104 | device login event handling | blocked-live | Pty_key_sequence,Golden_snapshot | oracle frame not capturable here without live daemon/cloud/account/desktop/platform/voice (oracle default: 'no complete local package' w/o --no-daemon; agents: requires shared server); occx library transcription in named module, binary TUI wiring also absent (root R1 secondary) |
| 105 | sidebar chooser layout wide narrow | blocked-live | Pty_screen,Pty_narrow_resize | oracle frame not capturable here without live daemon/cloud/account/desktop/platform/voice (oracle default: 'no complete local package' w/o --no-daemon; agents: requires shared server); occx library transcription in named module, binary TUI wiring also absent (root R1 secondary) |
| 106 | sidebar chooser waiting state | blocked-live | Pty_screen,Pty_narrow_resize | oracle frame not capturable here without live daemon/cloud/account/desktop/platform/voice (oracle default: 'no complete local package' w/o --no-daemon; agents: requires shared server); occx library transcription in named module, binary TUI wiring also absent (root R1 secondary) |
| 107 | sidebar chooser discovery states | blocked-live | Pty_screen,Pty_key_sequence | oracle frame not capturable here without live daemon/cloud/account/desktop/platform/voice (oracle default: 'no complete local package' w/o --no-daemon; agents: requires shared server); occx library transcription in named module, binary TUI wiring also absent (root R1 secondary) |
| 108 | sidebar chooser footer hints | blocked-live | Pty_key_sequence,Pty_narrow_resize | oracle frame not capturable here without live daemon/cloud/account/desktop/platform/voice (oracle default: 'no complete local package' w/o --no-daemon; agents: requires shared server); occx library transcription in named module, binary TUI wiring also absent (root R1 secondary) |
| 109 | sidebar chooser file path view | blocked-live | Pty_key_sequence,Pty_narrow_resize | oracle frame not capturable here without live daemon/cloud/account/desktop/platform/voice (oracle default: 'no complete local package' w/o --no-daemon; agents: requires shared server); occx library transcription in named module, binary TUI wiring also absent (root R1 secondary) |
| 110 | sidebar chooser row targets mouse | blocked-live | Pty_key_sequence | oracle frame not capturable here without live daemon/cloud/account/desktop/platform/voice (oracle default: 'no complete local package' w/o --no-daemon; agents: requires shared server); occx library transcription in named module, binary TUI wiring also absent (root R1 secondary) |
| 111 | sidebar tab strip overflow | blocked-live | Pty_screen,Pty_narrow_resize,Pty_key_sequence | oracle frame not capturable here without live daemon/cloud/account/desktop/platform/voice (oracle default: 'no complete local package' w/o --no-daemon; agents: requires shared server); occx library transcription in named module, binary TUI wiring also absent (root R1 secondary) |
| 112 | sidebar tab strip styles hover | blocked-live | Pty_screen,Byte_stream | oracle frame not capturable here without live daemon/cloud/account/desktop/platform/voice (oracle default: 'no complete local package' w/o --no-daemon; agents: requires shared server); occx library transcription in named module, binary TUI wiring also absent (root R1 secondary) |
| 113 | sidebar directory file list | blocked-live | Pty_key_sequence,Pty_narrow_resize | oracle frame not capturable here without live daemon/cloud/account/desktop/platform/voice (oracle default: 'no complete local package' w/o --no-daemon; agents: requires shared server); occx library transcription in named module, binary TUI wiring also absent (root R1 secondary) |
| 114 | sidebar file default action matrix | blocked-live | Golden_snapshot,Pty_key_sequence | oracle frame not capturable here without live daemon/cloud/account/desktop/platform/voice (oracle default: 'no complete local package' w/o --no-daemon; agents: requires shared server); occx library transcription in named module, binary TUI wiring also absent (root R1 secondary) |
| 115 | sidebar file viewer eligibility | blocked-live | Golden_snapshot,Platform_oracle | oracle frame not capturable here without live daemon/cloud/account/desktop/platform/voice (oracle default: 'no complete local package' w/o --no-daemon; agents: requires shared server); occx library transcription in named module, binary TUI wiring also absent (root R1 secondary) |
| 116 | sidebar file macos handoff | blocked-live | Platform_oracle | oracle frame not capturable here without live daemon/cloud/account/desktop/platform/voice (oracle default: 'no complete local package' w/o --no-daemon; agents: requires shared server); occx library transcription in named module, binary TUI wiring also absent (root R1 secondary) |
| 117 | sidebar file linux portal handoff | blocked-live | Platform_oracle | oracle frame not capturable here without live daemon/cloud/account/desktop/platform/voice (oracle default: 'no complete local package' w/o --no-daemon; agents: requires shared server); occx library transcription in named module, binary TUI wiring also absent (root R1 secondary) |
| 118 | sidebar file windows handoff | blocked-live | Platform_oracle | oracle frame not capturable here without live daemon/cloud/account/desktop/platform/voice (oracle default: 'no complete local package' w/o --no-daemon; agents: requires shared server); occx library transcription in named module, binary TUI wiring also absent (root R1 secondary) |
| 119 | sidebar image paint geometry | blocked-live | Pty_screen,Pty_narrow_resize,Byte_stream | oracle frame not capturable here without live daemon/cloud/account/desktop/platform/voice (oracle default: 'no complete local package' w/o --no-daemon; agents: requires shared server); occx library transcription in named module, binary TUI wiring also absent (root R1 secondary) |
| 120 | sidebar image decode label | blocked-live | Golden_snapshot,Pty_screen | oracle frame not capturable here without live daemon/cloud/account/desktop/platform/voice (oracle default: 'no complete local package' w/o --no-daemon; agents: requires shared server); occx library transcription in named module, binary TUI wiring also absent (root R1 secondary) |
| 121 | sidebar pane show restore history | blocked-live | Pty_screen,Pty_key_sequence | oracle frame not capturable here without live daemon/cloud/account/desktop/platform/voice (oracle default: 'no complete local package' w/o --no-daemon; agents: requires shared server); occx library transcription in named module, binary TUI wiring also absent (root R1 secondary) |
| 122 | sidebar pane tab visits adjacent | blocked-live | Pty_key_sequence,Pty_narrow_resize | oracle frame not capturable here without live daemon/cloud/account/desktop/platform/voice (oracle default: 'no complete local package' w/o --no-daemon; agents: requires shared server); occx library transcription in named module, binary TUI wiring also absent (root R1 secondary) |
| 123 | sidebar document title collisions | blocked-live | Golden_snapshot,Pty_screen | oracle frame not capturable here without live daemon/cloud/account/desktop/platform/voice (oracle default: 'no complete local package' w/o --no-daemon; agents: requires shared server); occx library transcription in named module, binary TUI wiring also absent (root R1 secondary) |
| 124 | sidebar discovery saved chats reorder | blocked-live | Golden_snapshot,Pty_key_sequence | oracle frame not capturable here without live daemon/cloud/account/desktop/platform/voice (oracle default: 'no complete local package' w/o --no-daemon; agents: requires shared server); occx library transcription in named module, binary TUI wiring also absent (root R1 secondary) |
| 125 | sidebar link follow return | blocked-live | Pty_key_sequence,Pty_narrow_resize | oracle frame not capturable here without live daemon/cloud/account/desktop/platform/voice (oracle default: 'no complete local package' w/o --no-daemon; agents: requires shared server); occx library transcription in named module, binary TUI wiring also absent (root R1 secondary) |
| 126 | sidebar hide restore agent mismatch | blocked-live | Pty_key_sequence | oracle frame not capturable here without live daemon/cloud/account/desktop/platform/voice (oracle default: 'no complete local package' w/o --no-daemon; agents: requires shared server); occx library transcription in named module, binary TUI wiring also absent (root R1 secondary) |
| 127 | sidebar model document queue gate | blocked-live | Golden_snapshot,Pty_screen | oracle frame not capturable here without live daemon/cloud/account/desktop/platform/voice (oracle default: 'no complete local package' w/o --no-daemon; agents: requires shared server); occx library transcription in named module, binary TUI wiring also absent (root R1 secondary) |
| 128 | sidebar close confirmation geometry | blocked-live | Pty_screen,Pty_narrow_resize,Pty_key_sequence | oracle frame not capturable here without live daemon/cloud/account/desktop/platform/voice (oracle default: 'no complete local package' w/o --no-daemon; agents: requires shared server); occx library transcription in named module, binary TUI wiring also absent (root R1 secondary) |
| 129 | sidebar archive execute forget | blocked-live | Pty_key_sequence,Golden_snapshot | oracle frame not capturable here without live daemon/cloud/account/desktop/platform/voice (oracle default: 'no complete local package' w/o --no-daemon; agents: requires shared server); occx library transcription in named module, binary TUI wiring also absent (root R1 secondary) |
| 130 | sidebar document loaded limits | blocked-live | Golden_snapshot,Pty_screen | oracle frame not capturable here without live daemon/cloud/account/desktop/platform/voice (oracle default: 'no complete local package' w/o --no-daemon; agents: requires shared server); occx library transcription in named module, binary TUI wiring also absent (root R1 secondary) |
| 131 | sidebar document folder navigate back | blocked-live | Pty_key_sequence,Pty_narrow_resize | oracle frame not capturable here without live daemon/cloud/account/desktop/platform/voice (oracle default: 'no complete local package' w/o --no-daemon; agents: requires shared server); occx library transcription in named module, binary TUI wiring also absent (root R1 secondary) |
| 132 | sidebar document open existing model cap | blocked-live | Golden_snapshot,Pty_key_sequence | oracle frame not capturable here without live daemon/cloud/account/desktop/platform/voice (oracle default: 'no complete local package' w/o --no-daemon; agents: requires shared server); occx library transcription in named module, binary TUI wiring also absent (root R1 secondary) |
| 133 | sidebar document paint footer states | blocked-live | Pty_screen,Pty_narrow_resize,Byte_stream | oracle frame not capturable here without live daemon/cloud/account/desktop/platform/voice (oracle default: 'no complete local package' w/o --no-daemon; agents: requires shared server); occx library transcription in named module, binary TUI wiring also absent (root R1 secondary) |
| 134 | sidebar document input dispatch | blocked-live | Pty_key_sequence | oracle frame not capturable here without live daemon/cloud/account/desktop/platform/voice (oracle default: 'no complete local package' w/o --no-daemon; agents: requires shared server); occx library transcription in named module, binary TUI wiring also absent (root R1 secondary) |
| 135 | sidebar document path actions copy | blocked-live | Pty_key_sequence,Golden_snapshot | oracle frame not capturable here without live daemon/cloud/account/desktop/platform/voice (oracle default: 'no complete local package' w/o --no-daemon; agents: requires shared server); occx library transcription in named module, binary TUI wiring also absent (root R1 secondary) |
| 136 | sidebar document desktop request advance | blocked-live | Platform_oracle,Golden_snapshot | oracle frame not capturable here without live daemon/cloud/account/desktop/platform/voice (oracle default: 'no complete local package' w/o --no-daemon; agents: requires shared server); occx library transcription in named module, binary TUI wiring also absent (root R1 secondary) |
| 137 | sidebar document diff tab refresh | blocked-live | Pty_screen,Golden_snapshot | oracle frame not capturable here without live daemon/cloud/account/desktop/platform/voice (oracle default: 'no complete local package' w/o --no-daemon; agents: requires shared server); occx library transcription in named module, binary TUI wiring also absent (root R1 secondary) |
| 138 | sidebar document watch folder symlink | blocked-live | Platform_oracle,Golden_snapshot | oracle frame not capturable here without live daemon/cloud/account/desktop/platform/voice (oracle default: 'no complete local package' w/o --no-daemon; agents: requires shared server); occx library transcription in named module, binary TUI wiring also absent (root R1 secondary) |
| 139 | sidebar document open error headings | blocked-live | Golden_snapshot,Pty_narrow_resize | oracle frame not capturable here without live daemon/cloud/account/desktop/platform/voice (oracle default: 'no complete local package' w/o --no-daemon; agents: requires shared server); occx library transcription in named module, binary TUI wiring also absent (root R1 secondary) |
| 140 | sidebar subagent status retention | consistent | Golden_snapshot | source/golden-data: occx module vs upstream 52baeae; prebuilt codex_tui_selftest.exe 112 checks ok; golden execution beyond selftest not run (no dune build per task) |
| 141 | sidebar subagent overview rows open | blocked-live | Pty_screen,Pty_key_sequence | oracle frame not capturable here without live daemon/cloud/account/desktop/platform/voice (oracle default: 'no complete local package' w/o --no-daemon; agents: requires shared server); occx library transcription in named module, binary TUI wiring also absent (root R1 secondary) |
| 142 | sidebar input pointer press release | blocked-live | Pty_key_sequence,Pty_narrow_resize | oracle frame not capturable here without live daemon/cloud/account/desktop/platform/voice (oracle default: 'no complete local package' w/o --no-daemon; agents: requires shared server); occx library transcription in named module, binary TUI wiring also absent (root R1 secondary) |
| 143 | sidebar chooser input execute guards | blocked-live | Pty_key_sequence | oracle frame not capturable here without live daemon/cloud/account/desktop/platform/voice (oracle default: 'no complete local package' w/o --no-daemon; agents: requires shared server); occx library transcription in named module, binary TUI wiring also absent (root R1 secondary) |
| 144 | sidebar files inventory loading flights | blocked-live | Golden_snapshot,Pty_key_sequence | oracle frame not capturable here without live daemon/cloud/account/desktop/platform/voice (oracle default: 'no complete local package' w/o --no-daemon; agents: requires shared server); occx library transcription in named module, binary TUI wiring also absent (root R1 secondary) |
| 145 | account email refresh stale | blocked-live | Pty_screen,Pty_key_sequence | oracle frame not capturable here without live daemon/cloud/account/desktop/platform/voice (oracle default: 'no complete local package' w/o --no-daemon; agents: requires shared server); occx library transcription in named module, binary TUI wiring also absent (root R1 secondary) |
| 146 | activity group complete background | true-diff | Pty_screen,Pty_key_sequence | PTY class: oracle main-TUI frame reachable offline (mock provider 127.0.0.1:18701/onboarding captures in evidence/) vs occx binary stub 'interactive TUI ... execution not yet implemented' exit1 (occx-*-final.txt, occx-raw-startup.raw); library transcription in named module unwired (root R1) |
| 147 | activity group join older page | true-diff | Pty_screen,Pty_key_sequence | PTY class: oracle main-TUI frame reachable offline (mock provider 127.0.0.1:18701/onboarding captures in evidence/) vs occx binary stub 'interactive TUI ... execution not yet implemented' exit1 (occx-*-final.txt, occx-raw-startup.raw); library transcription in named module unwired (root R1) |
| 148 | archived thread freeze resume | true-diff | Pty_screen,Pty_key_sequence | PTY class: oracle main-TUI frame reachable offline (mock provider 127.0.0.1:18701/onboarding captures in evidence/) vs occx binary stub 'interactive TUI ... execution not yet implemented' exit1 (occx-*-final.txt, occx-raw-startup.raw); library transcription in named module unwired (root R1) |
| 149 | backend preference scope cloud env | consistent | Golden_snapshot | source/golden-data: occx module vs upstream 52baeae; prebuilt codex_tui_selftest.exe 112 checks ok; golden execution beyond selftest not run (no dune build per task) |
| 150 | composer usage hint gate | true-diff | Pty_screen,Pty_narrow_resize,Pty_key_sequence | PTY class: oracle main-TUI frame reachable offline (mock provider 127.0.0.1:18701/onboarding captures in evidence/) vs occx binary stub 'interactive TUI ... execution not yet implemented' exit1 (occx-*-final.txt, occx-raw-startup.raw); library transcription in named module unwired (root R1) |
| 151 | config toggle serialize queue | true-diff | Pty_screen,Pty_key_sequence | PTY class: oracle main-TUI frame reachable offline (mock provider 127.0.0.1:18701/onboarding captures in evidence/) vs occx binary stub 'interactive TUI ... execution not yet implemented' exit1 (occx-*-final.txt, occx-raw-startup.raw); library transcription in named module unwired (root R1) |
| 152 | config toggle overridden notify | true-diff | Pty_screen,Pty_key_sequence | PTY class: oracle main-TUI frame reachable offline (mock provider 127.0.0.1:18701/onboarding captures in evidence/) vs occx binary stub 'interactive TUI ... execution not yet implemented' exit1 (occx-*-final.txt, occx-raw-startup.raw); library transcription in named module unwired (root R1) |
| 153 | experimental feature enable notice | true-diff | Pty_screen,Pty_key_sequence | PTY class: oracle main-TUI frame reachable offline (mock provider 127.0.0.1:18701/onboarding captures in evidence/) vs occx binary stub 'interactive TUI ... execution not yet implemented' exit1 (occx-*-final.txt, occx-raw-startup.raw); library transcription in named module unwired (root R1) |
| 154 | experimental feature fetch save lock | true-diff | Pty_screen,Pty_key_sequence | PTY class: oracle main-TUI frame reachable offline (mock provider 127.0.0.1:18701/onboarding captures in evidence/) vs occx binary stub 'interactive TUI ... execution not yet implemented' exit1 (occx-*-final.txt, occx-raw-startup.raw); library transcription in named module unwired (root R1) |
| 155 | feedback staging logs zip | consistent | Golden_snapshot | source/golden-data: occx module vs upstream 52baeae; prebuilt codex_tui_selftest.exe 112 checks ok; golden execution beyond selftest not run (no dune build per task) |
| 156 | feedback zip name unsupported | consistent | Golden_snapshot | source/golden-data: occx module vs upstream 52baeae; prebuilt codex_tui_selftest.exe 112 checks ok; golden execution beyond selftest not run (no dune build per task) |
| 157 | file change approval recovery | true-diff | Pty_screen,Pty_key_sequence | PTY class: oracle main-TUI frame reachable offline (mock provider 127.0.0.1:18701/onboarding captures in evidence/) vs occx binary stub 'interactive TUI ... execution not yet implemented' exit1 (occx-*-final.txt, occx-raw-startup.raw); library transcription in named module unwired (root R1) |
| 158 | footer rendered selection routing | true-diff | Pty_screen,Pty_key_sequence | PTY class: oracle main-TUI frame reachable offline (mock provider 127.0.0.1:18701/onboarding captures in evidence/) vs occx binary stub 'interactive TUI ... execution not yet implemented' exit1 (occx-*-final.txt, occx-raw-startup.raw); library transcription in named module unwired (root R1) |
| 159 | history turn item grouping | consistent | Golden_snapshot | source/golden-data: occx module vs upstream 52baeae; prebuilt codex_tui_selftest.exe 112 checks ok; golden execution beyond selftest not run (no dune build per task) |
| 160 | agent status feed preview | blocked-live | Pty_screen,Pty_narrow_resize,Pty_key_sequence | oracle frame not capturable here without live daemon/cloud/account/desktop/platform/voice (oracle default: 'no complete local package' w/o --no-daemon; agents: requires shared server); occx library transcription in named module, binary TUI wiring also absent (root R1 secondary) |
| 161 | agent status activity summaries | consistent | Golden_snapshot | source/golden-data: occx module vs upstream 52baeae; prebuilt codex_tui_selftest.exe 112 checks ok; golden execution beyond selftest not run (no dune build per task) |
| 162 | agent message consolidation fragments | blocked-live | Pty_screen,Pty_narrow_resize,Pty_key_sequence | oracle frame not capturable here without live daemon/cloud/account/desktop/platform/voice (oracle default: 'no complete local package' w/o --no-daemon; agents: requires shared server); occx library transcription in named module, binary TUI wiring also absent (root R1 secondary) |
| 163 | agent message table suffix append | blocked-live | Pty_screen,Pty_key_sequence | oracle frame not capturable here without live daemon/cloud/account/desktop/platform/voice (oracle default: 'no complete local package' w/o --no-daemon; agents: requires shared server); occx library transcription in named module, binary TUI wiring also absent (root R1 secondary) |
| 164 | app orchestration rename aliases | consistent | Golden_snapshot | source/golden-data: occx module vs upstream 52baeae; prebuilt codex_tui_selftest.exe 112 checks ok; golden execution beyond selftest not run (no dune build per task) |
| 165 | filename norm standing scan | consistent | Golden_snapshot | source/golden-data: occx module vs upstream 52baeae; prebuilt codex_tui_selftest.exe 112 checks ok; golden execution beyond selftest not run (no dune build per task) |
| 166 | app account activity goldens | consistent | Golden_snapshot | source/golden-data: occx module vs upstream 52baeae; prebuilt codex_tui_selftest.exe 112 checks ok; golden execution beyond selftest not run (no dune build per task) |
| 167 | app config feedback goldens | consistent | Golden_snapshot | source/golden-data: occx module vs upstream 52baeae; prebuilt codex_tui_selftest.exe 112 checks ok; golden execution beyond selftest not run (no dune build per task) |
| 168 | app agent status goldens | consistent | Golden_snapshot | source/golden-data: occx module vs upstream 52baeae; prebuilt codex_tui_selftest.exe 112 checks ok; golden execution beyond selftest not run (no dune build per task) |
| 169 | scan registry disjoint app entries | consistent | Golden_snapshot | source/golden-data: occx module vs upstream 52baeae; prebuilt codex_tui_selftest.exe 112 checks ok; golden execution beyond selftest not run (no dune build per task) |
| 170 | agent navigation spawn order upsert | blocked-live | Pty_screen,Pty_key_sequence | oracle frame not capturable here without live daemon/cloud/account/desktop/platform/voice (oracle default: 'no complete local package' w/o --no-daemon; agents: requires shared server); occx library transcription in named module, binary TUI wiring also absent (root R1 secondary) |
| 171 | agent navigation picker refresh visibility | blocked-live | Pty_screen,Pty_key_sequence | oracle frame not capturable here without live daemon/cloud/account/desktop/platform/voice (oracle default: 'no complete local package' w/o --no-daemon; agents: requires shared server); occx library transcription in named module, binary TUI wiring also absent (root R1 secondary) |
| 172 | agent navigation adjacent label subtitle | blocked-live | Pty_screen,Pty_key_sequence | oracle frame not capturable here without live daemon/cloud/account/desktop/platform/voice (oracle default: 'no complete local package' w/o --no-daemon; agents: requires shared server); occx library transcription in named module, binary TUI wiring also absent (root R1 secondary) |
| 173 | conversation workspace split divider | blocked-live | Pty_screen,Pty_narrow_resize,Pty_key_sequence | oracle frame not capturable here without live daemon/cloud/account/desktop/platform/voice (oracle default: 'no complete local package' w/o --no-daemon; agents: requires shared server); occx library transcription in named module, binary TUI wiring also absent (root R1 secondary) |
| 174 | conversation workspace key dispatch | blocked-live | Pty_screen,Pty_key_sequence | oracle frame not capturable here without live daemon/cloud/account/desktop/platform/voice (oracle default: 'no complete local package' w/o --no-daemon; agents: requires shared server); occx library transcription in named module, binary TUI wiring also absent (root R1 secondary) |
| 175 | conversation workspace view key ctrl-c | blocked-live | Pty_screen,Pty_key_sequence | oracle frame not capturable here without live daemon/cloud/account/desktop/platform/voice (oracle default: 'no complete local package' w/o --no-daemon; agents: requires shared server); occx library transcription in named module, binary TUI wiring also absent (root R1 secondary) |
| 176 | conversation workspace mouse owner | blocked-live | Pty_screen,Pty_key_sequence | oracle frame not capturable here without live daemon/cloud/account/desktop/platform/voice (oracle default: 'no complete local package' w/o --no-daemon; agents: requires shared server); occx library transcription in named module, binary TUI wiring also absent (root R1 secondary) |
| 177 | conversation workspace draft paint | blocked-live | Pty_screen,Pty_narrow_resize | oracle frame not capturable here without live daemon/cloud/account/desktop/platform/voice (oracle default: 'no complete local package' w/o --no-daemon; agents: requires shared server); occx library transcription in named module, binary TUI wiring also absent (root R1 secondary) |
| 178 | config panel local settings cwd | consistent | Golden_snapshot | source/golden-data: occx module vs upstream 52baeae; prebuilt codex_tui_selftest.exe 112 checks ok; golden execution beyond selftest not run (no dune build per task) |
| 179 | config panel reasoning summary save | true-diff | Pty_screen,Pty_key_sequence | PTY class: oracle main-TUI frame reachable offline (mock provider 127.0.0.1:18701/onboarding captures in evidence/) vs occx binary stub 'interactive TUI ... execution not yet implemented' exit1 (occx-*-final.txt, occx-raw-startup.raw); library transcription in named module unwired (root R1) |
| 180 | config panel preference save adopt | true-diff | Pty_screen,Pty_key_sequence | PTY class: oracle main-TUI frame reachable offline (mock provider 127.0.0.1:18701/onboarding captures in evidence/) vs occx binary stub 'interactive TUI ... execution not yet implemented' exit1 (occx-*-final.txt, occx-raw-startup.raw); library transcription in named module unwired (root R1) |
| 181 | config panel preference effective matrix | consistent | Golden_snapshot | source/golden-data: occx module vs upstream 52baeae; prebuilt codex_tui_selftest.exe 112 checks ok; golden execution beyond selftest not run (no dune build per task) |
| 182 | config panel notification test timer | true-diff | Pty_screen,Pty_key_sequence | PTY class: oracle main-TUI frame reachable offline (mock provider 127.0.0.1:18701/onboarding captures in evidence/) vs occx binary stub 'interactive TUI ... execution not yet implemented' exit1 (occx-*-final.txt, occx-raw-startup.raw); library transcription in named module unwired (root R1) |
| 183 | backend blank session release | blocked-live | Pty_screen,Pty_key_sequence | oracle frame not capturable here without live daemon/cloud/account/desktop/platform/voice (oracle default: 'no complete local package' w/o --no-daemon; agents: requires shared server); occx library transcription in named module, binary TUI wiring also absent (root R1 secondary) |
| 184 | backend blank discard guards | blocked-live | Pty_screen,Pty_key_sequence | oracle frame not capturable here without live daemon/cloud/account/desktop/platform/voice (oracle default: 'no complete local package' w/o --no-daemon; agents: requires shared server); occx library transcription in named module, binary TUI wiring also absent (root R1 secondary) |
| 185 | backend new session gates | blocked-live | Pty_screen,Pty_key_sequence | oracle frame not capturable here without live daemon/cloud/account/desktop/platform/voice (oracle default: 'no complete local package' w/o --no-daemon; agents: requires shared server); occx library transcription in named module, binary TUI wiring also absent (root R1 secondary) |
| 186 | backend carry draft cloud switch | blocked-live | Pty_screen,Pty_key_sequence | oracle frame not capturable here without live daemon/cloud/account/desktop/platform/voice (oracle default: 'no complete local package' w/o --no-daemon; agents: requires shared server); occx library transcription in named module, binary TUI wiring also absent (root R1 secondary) |
| 187 | backend fresh session trust bootstrap | blocked-live | Pty_screen,Pty_key_sequence | oracle frame not capturable here without live daemon/cloud/account/desktop/platform/voice (oracle default: 'no complete local package' w/o --no-daemon; agents: requires shared server); occx library transcription in named module, binary TUI wiring also absent (root R1 secondary) |
| 188 | backend adopt draft restore replaced blank | blocked-live | Pty_screen,Pty_key_sequence | oracle frame not capturable here without live daemon/cloud/account/desktop/platform/voice (oracle default: 'no complete local package' w/o --no-daemon; agents: requires shared server); occx library transcription in named module, binary TUI wiring also absent (root R1 secondary) |
| 189 | backend default host environment persist | consistent | Golden_snapshot | source/golden-data: occx module vs upstream 52baeae; prebuilt codex_tui_selftest.exe 112 checks ok; golden execution beyond selftest not run (no dune build per task) |
| 190 | backend switch context bind account | blocked-live | Pty_screen,Pty_key_sequence | oracle frame not capturable here without live daemon/cloud/account/desktop/platform/voice (oracle default: 'no complete local package' w/o --no-daemon; agents: requires shared server); occx library transcription in named module, binary TUI wiring also absent (root R1 secondary) |
| 191 | backend resume session gates warm root | blocked-live | Pty_screen,Pty_key_sequence | oracle frame not capturable here without live daemon/cloud/account/desktop/platform/voice (oracle default: 'no complete local package' w/o --no-daemon; agents: requires shared server); occx library transcription in named module, binary TUI wiring also absent (root R1 secondary) |
| 192 | navigation backend config rename aliases | consistent | Golden_snapshot | source/golden-data: occx module vs upstream 52baeae; prebuilt codex_tui_selftest.exe 112 checks ok; golden execution beyond selftest not run (no dune build per task) |
| 193 | filename norm standing scan navigation round | consistent | Golden_snapshot | source/golden-data: occx module vs upstream 52baeae; prebuilt codex_tui_selftest.exe 112 checks ok; golden execution beyond selftest not run (no dune build per task) |
| 194 | navigation backend config goldens disjoint | consistent | Golden_snapshot | source/golden-data: occx module vs upstream 52baeae; prebuilt codex_tui_selftest.exe 112 checks ok; golden execution beyond selftest not run (no dune build per task) |
| 195 | backend registry ownership label routing | blocked-live | Pty_screen,Pty_key_sequence | oracle frame not capturable here without live daemon/cloud/account/desktop/platform/voice (oracle default: 'no complete local package' w/o --no-daemon; agents: requires shared server); occx library transcription in named module, binary TUI wiring also absent (root R1 secondary) |
| 196 | cloud account skills lookup publish | blocked-live | Pty_screen,Pty_key_sequence | oracle frame not capturable here without live daemon/cloud/account/desktop/platform/voice (oracle default: 'no complete local package' w/o --no-daemon; agents: requires shared server); occx library transcription in named module, binary TUI wiring also absent (root R1 secondary) |
| 197 | cloud login check slow hide | blocked-live | Pty_screen,Pty_key_sequence | oracle frame not capturable here without live daemon/cloud/account/desktop/platform/voice (oracle default: 'no complete local package' w/o --no-daemon; agents: requires shared server); occx library transcription in named module, binary TUI wiring also absent (root R1 secondary) |
| 198 | cloud state retire epoch search | blocked-live | Pty_screen,Pty_key_sequence | oracle frame not capturable here without live daemon/cloud/account/desktop/platform/voice (oracle default: 'no complete local package' w/o --no-daemon; agents: requires shared server); occx library transcription in named module, binary TUI wiring also absent (root R1 secondary) |
| 199 | discovered cloud register replace | blocked-live | Pty_screen,Pty_key_sequence | oracle frame not capturable here without live daemon/cloud/account/desktop/platform/voice (oracle default: 'no complete local package' w/o --no-daemon; agents: requires shared server); occx library transcription in named module, binary TUI wiring also absent (root R1 secondary) |
| 200 | backend sessions slots names preference | blocked-live | Pty_screen,Pty_key_sequence | oracle frame not capturable here without live daemon/cloud/account/desktop/platform/voice (oracle default: 'no complete local package' w/o --no-daemon; agents: requires shared server); occx library transcription in named module, binary TUI wiring also absent (root R1 secondary) |
| 201 | backend sessions preferred next listening | blocked-live | Pty_screen,Pty_key_sequence | oracle frame not capturable here without live daemon/cloud/account/desktop/platform/voice (oracle default: 'no complete local package' w/o --no-daemon; agents: requires shared server); occx library transcription in named module, binary TUI wiring also absent (root R1 secondary) |
| 202 | backend sessions fair poll queue | blocked-live | Pty_screen,Pty_key_sequence | oracle frame not capturable here without live daemon/cloud/account/desktop/platform/voice (oracle default: 'no complete local package' w/o --no-daemon; agents: requires shared server); occx library transcription in named module, binary TUI wiring also absent (root R1 secondary) |
| 203 | cloud discovery confirm login | blocked-live | Pty_screen,Pty_key_sequence | oracle frame not capturable here without live daemon/cloud/account/desktop/platform/voice (oracle default: 'no complete local package' w/o --no-daemon; agents: requires shared server); occx library transcription in named module, binary TUI wiring also absent (root R1 secondary) |
| 204 | backend threads capture restore agents | blocked-live | Pty_screen,Pty_key_sequence | oracle frame not capturable here without live daemon/cloud/account/desktop/platform/voice (oracle default: 'no complete local package' w/o --no-daemon; agents: requires shared server); occx library transcription in named module, binary TUI wiring also absent (root R1 secondary) |
| 205 | backend threads unsubscribe idle cloud | blocked-live | Pty_screen,Pty_key_sequence | oracle frame not capturable here without live daemon/cloud/account/desktop/platform/voice (oracle default: 'no complete local package' w/o --no-daemon; agents: requires shared server); occx library transcription in named module, binary TUI wiring also absent (root R1 secondary) |
| 206 | backend threads release idle warm slot | blocked-live | Pty_screen,Pty_key_sequence | oracle frame not capturable here without live daemon/cloud/account/desktop/platform/voice (oracle default: 'no complete local package' w/o --no-daemon; agents: requires shared server); occx library transcription in named module, binary TUI wiring also absent (root R1 secondary) |
| 207 | parked root event routing | blocked-live | Pty_screen,Pty_key_sequence | oracle frame not capturable here without live daemon/cloud/account/desktop/platform/voice (oracle default: 'no complete local package' w/o --no-daemon; agents: requires shared server); occx library transcription in named module, binary TUI wiring also absent (root R1 secondary) |
| 208 | parked notification observe retire | blocked-live | Pty_screen,Pty_key_sequence | oracle frame not capturable here without live daemon/cloud/account/desktop/platform/voice (oracle default: 'no complete local package' w/o --no-daemon; agents: requires shared server); occx library transcription in named module, binary TUI wiring also absent (root R1 secondary) |
| 209 | backend disconnect invalidate side | blocked-live | Pty_screen,Pty_key_sequence | oracle frame not capturable here without live daemon/cloud/account/desktop/platform/voice (oracle default: 'no complete local package' w/o --no-daemon; agents: requires shared server); occx library transcription in named module, binary TUI wiring also absent (root R1 secondary) |
| 210 | polled backend event background routing | blocked-live | Pty_screen,Pty_key_sequence | oracle frame not capturable here without live daemon/cloud/account/desktop/platform/voice (oracle default: 'no complete local package' w/o --no-daemon; agents: requires shared server); occx library transcription in named module, binary TUI wiring also absent (root R1 secondary) |
| 211 | cloud inventory invalidate poll | blocked-live | Pty_screen,Pty_key_sequence | oracle frame not capturable here without live daemon/cloud/account/desktop/platform/voice (oracle default: 'no complete local package' w/o --no-daemon; agents: requires shared server); occx library transcription in named module, binary TUI wiring also absent (root R1 secondary) |
| 212 | cloud environment picker default error | blocked-live | Pty_screen,Pty_key_sequence | oracle frame not capturable here without live daemon/cloud/account/desktop/platform/voice (oracle default: 'no complete local package' w/o --no-daemon; agents: requires shared server); occx library transcription in named module, binary TUI wiring also absent (root R1 secondary) |
| 213 | cloud open preview reader phases | blocked-live | Pty_screen,Pty_key_sequence | oracle frame not capturable here without live daemon/cloud/account/desktop/platform/voice (oracle default: 'no complete local package' w/o --no-daemon; agents: requires shared server); occx library transcription in named module, binary TUI wiring also absent (root R1 secondary) |
| 214 | cloud open event cancel navigation | blocked-live | Pty_screen,Pty_key_sequence | oracle frame not capturable here without live daemon/cloud/account/desktop/platform/voice (oracle default: 'no complete local package' w/o --no-daemon; agents: requires shared server); occx library transcription in named module, binary TUI wiring also absent (root R1 secondary) |
| 215 | cloud switch restricted input hint | blocked-live | Pty_screen,Pty_key_sequence | oracle frame not capturable here without live daemon/cloud/account/desktop/platform/voice (oracle default: 'no complete local package' w/o --no-daemon; agents: requires shared server); occx library transcription in named module, binary TUI wiring also absent (root R1 secondary) |
| 216 | cloud switch drain fork handoff | blocked-live | Pty_screen,Pty_narrow_resize,Pty_key_sequence | oracle frame not capturable here without live daemon/cloud/account/desktop/platform/voice (oracle default: 'no complete local package' w/o --no-daemon; agents: requires shared server); occx library transcription in named module, binary TUI wiring also absent (root R1 secondary) |
| 217 | cloud task reads record confirm | consistent | Golden_snapshot | source/golden-data: occx module vs upstream 52baeae; prebuilt codex_tui_selftest.exe 112 checks ok; golden execution beyond selftest not run (no dune build per task) |
| 218 | cloud task receipts retained proof | consistent | Golden_snapshot | source/golden-data: occx module vs upstream 52baeae; prebuilt codex_tui_selftest.exe 112 checks ok; golden execution beyond selftest not run (no dune build per task) |
| 219 | backend cloud filename norm standing | consistent | Golden_snapshot | source/golden-data: occx module vs upstream 52baeae; prebuilt codex_tui_selftest.exe 112 checks ok; golden execution beyond selftest not run (no dune build per task) |
| 220 | overview status group labels title | blocked-live | Pty_screen,Pty_key_sequence | oracle frame not capturable here without live daemon/cloud/account/desktop/platform/voice (oracle default: 'no complete local package' w/o --no-daemon; agents: requires shared server); occx library transcription in named module, binary TUI wiring also absent (root R1 secondary) |
| 221 | overview archive blank startup guards | blocked-live | Pty_screen,Pty_key_sequence | oracle frame not capturable here without live daemon/cloud/account/desktop/platform/voice (oracle default: 'no complete local package' w/o --no-daemon; agents: requires shared server); occx library transcription in named module, binary TUI wiring also absent (root R1 secondary) |
| 222 | overview open dock offline selection | blocked-live | Pty_screen,Pty_key_sequence | oracle frame not capturable here without live daemon/cloud/account/desktop/platform/voice (oracle default: 'no complete local package' w/o --no-daemon; agents: requires shared server); occx library transcription in named module, binary TUI wiring also absent (root R1 secondary) |
| 223 | overview grouping pinned status order | blocked-live | Pty_screen,Pty_key_sequence | oracle frame not capturable here without live daemon/cloud/account/desktop/platform/voice (oracle default: 'no complete local package' w/o --no-daemon; agents: requires shared server); occx library transcription in named module, binary TUI wiring also absent (root R1 secondary) |
| 224 | overview workspace group workers | blocked-live | Pty_screen,Pty_key_sequence | oracle frame not capturable here without live daemon/cloud/account/desktop/platform/voice (oracle default: 'no complete local package' w/o --no-daemon; agents: requires shared server); occx library transcription in named module, binary TUI wiring also absent (root R1 secondary) |
| 225 | overview search sort filter more | blocked-live | Pty_screen,Pty_key_sequence | oracle frame not capturable here without live daemon/cloud/account/desktop/platform/voice (oracle default: 'no complete local package' w/o --no-daemon; agents: requires shared server); occx library transcription in named module, binary TUI wiring also absent (root R1 secondary) |
| 226 | overview discovery pinned paging | blocked-live | Pty_screen,Pty_key_sequence | oracle frame not capturable here without live daemon/cloud/account/desktop/platform/voice (oracle default: 'no complete local package' w/o --no-daemon; agents: requires shared server); occx library transcription in named module, binary TUI wiring also absent (root R1 secondary) |
| 227 | overview discovery merge search cursor | blocked-live | Pty_screen,Pty_key_sequence | oracle frame not capturable here without live daemon/cloud/account/desktop/platform/voice (oracle default: 'no complete local package' w/o --no-daemon; agents: requires shared server); occx library transcription in named module, binary TUI wiring also absent (root R1 secondary) |
| 228 | overview pins shared device resolve | blocked-live | Pty_screen,Pty_key_sequence | oracle frame not capturable here without live daemon/cloud/account/desktop/platform/voice (oracle default: 'no complete local package' w/o --no-daemon; agents: requires shared server); occx library transcription in named module, binary TUI wiring also absent (root R1 secondary) |
| 229 | overview actions archive delete pin | blocked-live | Pty_screen,Pty_key_sequence | oracle frame not capturable here without live daemon/cloud/account/desktop/platform/voice (oracle default: 'no complete local package' w/o --no-daemon; agents: requires shared server); occx library transcription in named module, binary TUI wiring also absent (root R1 secondary) |
| 230 | overview threads refresh usage details | blocked-live | Pty_screen,Pty_key_sequence | oracle frame not capturable here without live daemon/cloud/account/desktop/platform/voice (oracle default: 'no complete local package' w/o --no-daemon; agents: requires shared server); occx library transcription in named module, binary TUI wiring also absent (root R1 secondary) |
| 231 | overview new worktree preload archive | blocked-live | Pty_screen,Pty_key_sequence | oracle frame not capturable here without live daemon/cloud/account/desktop/platform/voice (oracle default: 'no complete local package' w/o --no-daemon; agents: requires shared server); occx library transcription in named module, binary TUI wiring also absent (root R1 secondary) |
| 232 | cloud rows access wanted capacity | blocked-live | Pty_screen,Pty_key_sequence | oracle frame not capturable here without live daemon/cloud/account/desktop/platform/voice (oracle default: 'no complete local package' w/o --no-daemon; agents: requires shared server); occx library transcription in named module, binary TUI wiring also absent (root R1 secondary) |
| 233 | cloud rows observe notification retry | blocked-live | Pty_screen,Pty_key_sequence | oracle frame not capturable here without live daemon/cloud/account/desktop/platform/voice (oracle default: 'no complete local package' w/o --no-daemon; agents: requires shared server); occx library transcription in named module, binary TUI wiring also absent (root R1 secondary) |
| 234 | cloud rows finish prepared selected | blocked-live | Pty_screen,Pty_key_sequence | oracle frame not capturable here without live daemon/cloud/account/desktop/platform/voice (oracle default: 'no complete local package' w/o --no-daemon; agents: requires shared server); occx library transcription in named module, binary TUI wiring also absent (root R1 secondary) |
| 235 | cloud selection admission retry prompt | blocked-live | Pty_screen,Pty_key_sequence | oracle frame not capturable here without live daemon/cloud/account/desktop/platform/voice (oracle default: 'no complete local package' w/o --no-daemon; agents: requires shared server); occx library transcription in named module, binary TUI wiring also absent (root R1 secondary) |
| 236 | cloud focus editor gates install | blocked-live | Pty_screen,Pty_key_sequence | oracle frame not capturable here without live daemon/cloud/account/desktop/platform/voice (oracle default: 'no complete local package' w/o --no-daemon; agents: requires shared server); occx library transcription in named module, binary TUI wiring also absent (root R1 secondary) |
| 237 | cloud archived open verify timeout | blocked-live | Pty_screen,Pty_key_sequence | oracle frame not capturable here without live daemon/cloud/account/desktop/platform/voice (oracle default: 'no complete local package' w/o --no-daemon; agents: requires shared server); occx library transcription in named module, binary TUI wiring also absent (root R1 secondary) |
| 238 | config rebuild resume fallback | true-diff | Pty_screen,Pty_key_sequence | PTY class: oracle main-TUI frame reachable offline (mock provider 127.0.0.1:18701/onboarding captures in evidence/) vs occx binary stub 'interactive TUI ... execution not yet implemented' exit1 (occx-*-final.txt, occx-raw-startup.raw); library transcription in named module unwired (root R1) |
| 239 | config permission select pending | true-diff | Pty_screen,Pty_key_sequence | PTY class: oracle main-TUI frame reachable offline (mock provider 127.0.0.1:18701/onboarding captures in evidence/) vs occx binary stub 'interactive TUI ... execution not yet implemented' exit1 (occx-*-final.txt, occx-raw-startup.raw); library transcription in named module unwired (root R1) |
| 240 | config adopt attached server inherited | true-diff | Pty_screen,Pty_key_sequence | PTY class: oracle main-TUI frame reachable offline (mock provider 127.0.0.1:18701/onboarding captures in evidence/) vs occx binary stub 'interactive TUI ... execution not yet implemented' exit1 (occx-*-final.txt, occx-raw-startup.raw); library transcription in named module unwired (root R1) |
| 241 | config feature guardian overridden | true-diff | Pty_screen,Pty_key_sequence | PTY class: oracle main-TUI frame reachable offline (mock provider 127.0.0.1:18701/onboarding captures in evidence/) vs occx binary stub 'interactive TUI ... execution not yet implemented' exit1 (occx-*-final.txt, occx-raw-startup.raw); library transcription in named module unwired (root R1) |
| 242 | config memory reasoning theme pet | true-diff | Pty_screen,Pty_key_sequence | PTY class: oracle main-TUI frame reachable offline (mock provider 127.0.0.1:18701/onboarding captures in evidence/) vs occx binary stub 'interactive TUI ... execution not yet implemented' exit1 (occx-*-final.txt, occx-raw-startup.raw); library transcription in named module unwired (root R1) |
| 243 | background rate mcp plugin feedback | blocked-live | Pty_screen,Pty_key_sequence | oracle frame not capturable here without live daemon/cloud/account/desktop/platform/voice (oracle default: 'no complete local package' w/o --no-daemon; agents: requires shared server); occx library transcription in named module, binary TUI wiring also absent (root R1 secondary) |
| 244 | overview cloud config filename norm standing | consistent | Golden_snapshot | source/golden-data: occx module vs upstream 52baeae; prebuilt codex_tui_selftest.exe 112 checks ok; golden execution beyond selftest not run (no dune build per task) |
| 245 | census area totals | consistent | Golden_snapshot | source/golden-data: occx module vs upstream 52baeae; prebuilt codex_tui_selftest.exe 112 checks ok; golden execution beyond selftest not run (no dune build per task) |
| 246 | census inventory status split | consistent | Golden_snapshot | source/golden-data: occx module vs upstream 52baeae; prebuilt codex_tui_selftest.exe 112 checks ok; golden execution beyond selftest not run (no dune build per task) |
| 247 | dispatch dot separate path | true-diff | Pty_key_sequence | PTY class: oracle main-TUI frame reachable offline (mock provider 127.0.0.1:18701/onboarding captures in evidence/) vs occx binary stub 'interactive TUI ... execution not yet implemented' exit1 (occx-*-final.txt, occx-raw-startup.raw); library transcription in named module unwired (root R1) |
| 248 | dispatch exit arm window | true-diff | Pty_key_sequence | oracle-ctrlc-ctrlc vs occx stub |
| 249 | dispatch archive delete guards | true-diff | Pty_screen,Pty_key_sequence | oracle-resume-picker-enter archive hint vs occx stub |
| 250 | routing owner claim foreign | blocked-live | Pty_screen | oracle frame not capturable here without live daemon/cloud/account/desktop/platform/voice (oracle default: 'no complete local package' w/o --no-daemon; agents: requires shared server); occx library transcription in named module, binary TUI wiring also absent (root R1 secondary) |
| 251 | routing drain budget queue | true-diff | Pty_key_sequence | PTY class: oracle main-TUI frame reachable offline (mock provider 127.0.0.1:18701/onboarding captures in evidence/) vs occx binary stub 'interactive TUI ... execution not yet implemented' exit1 (occx-*-final.txt, occx-raw-startup.raw); library transcription in named module unwired (root R1) |
| 252 | routing same thread resume ignore | true-diff | Pty_screen,Pty_key_sequence | PTY class: oracle main-TUI frame reachable offline (mock provider 127.0.0.1:18701/onboarding captures in evidence/) vs occx binary stub 'interactive TUI ... execution not yet implemented' exit1 (occx-*-final.txt, occx-raw-startup.raw); library transcription in named module unwired (root R1) |
| 253 | routing turn permissions profile | true-diff | Pty_screen | oracle-permissions-picker-enter vs occx stub (hybrid note #6) |
| 254 | input key route overlay chord | true-diff | Pty_key_sequence | PTY class: oracle main-TUI frame reachable offline (mock provider 127.0.0.1:18701/onboarding captures in evidence/) vs occx binary stub 'interactive TUI ... execution not yet implemented' exit1 (occx-*-final.txt, occx-raw-startup.raw); library transcription in named module unwired (root R1) |
| 255 | input side backtrack esc reject | true-diff | Pty_key_sequence | PTY class: oracle main-TUI frame reachable offline (mock provider 127.0.0.1:18701/onboarding captures in evidence/) vs occx binary stub 'interactive TUI ... execution not yet implemented' exit1 (occx-*-final.txt, occx-raw-startup.raw); library transcription in named module unwired (root R1) |
| 256 | startup permission default cyber | true-diff | Pty_screen | PTY class: oracle main-TUI frame reachable offline (mock provider 127.0.0.1:18701/onboarding captures in evidence/) vs occx binary stub 'interactive TUI ... execution not yet implemented' exit1 (occx-*-final.txt, occx-raw-startup.raw); library transcription in named module unwired (root R1) |
| 257 | startup protected modal discard | true-diff | Pty_key_sequence | PTY class: oracle main-TUI frame reachable offline (mock provider 127.0.0.1:18701/onboarding captures in evidence/) vs occx binary stub 'interactive TUI ... execution not yet implemented' exit1 (occx-*-final.txt, occx-raw-startup.raw); library transcription in named module unwired (root R1) |
| 258 | lifecycle thread read error routes | true-diff | Pty_screen | PTY class: oracle main-TUI frame reachable offline (mock provider 127.0.0.1:18701/onboarding captures in evidence/) vs occx binary stub 'interactive TUI ... execution not yet implemented' exit1 (occx-*-final.txt, occx-raw-startup.raw); library transcription in named module unwired (root R1) |
| 259 | lifecycle attach live discovered | blocked-live | Pty_screen,Pty_key_sequence | oracle frame not capturable here without live daemon/cloud/account/desktop/platform/voice (oracle default: 'no complete local package' w/o --no-daemon; agents: requires shared server); occx library transcription in named module, binary TUI wiring also absent (root R1 secondary) |
| 260 | lifecycle adjacent wrap backfill | true-diff | Pty_key_sequence | PTY class: oracle main-TUI frame reachable offline (mock provider 127.0.0.1:18701/onboarding captures in evidence/) vs occx binary stub 'interactive TUI ... execution not yet implemented' exit1 (occx-*-final.txt, occx-raw-startup.raw); library transcription in named module unwired (root R1) |
| 261 | resume cloud interrupt navigation | blocked-live | Pty_screen,Pty_key_sequence | oracle frame not capturable here without live daemon/cloud/account/desktop/platform/voice (oracle default: 'no complete local package' w/o --no-daemon; agents: requires shared server); occx library transcription in named module, binary TUI wiring also absent (root R1 secondary) |
| 262 | new session default source order | true-diff | Pty_screen | PTY class: oracle main-TUI frame reachable offline (mock provider 127.0.0.1:18701/onboarding captures in evidence/) vs occx binary stub 'interactive TUI ... execution not yet implemented' exit1 (occx-*-final.txt, occx-raw-startup.raw); library transcription in named module unwired (root R1) |
| 263 | thread views park retain reset | blocked-live | Pty_screen | oracle frame not capturable here without live daemon/cloud/account/desktop/platform/voice (oracle default: 'no complete local package' w/o --no-daemon; agents: requires shared server); occx library transcription in named module, binary TUI wiring also absent (root R1 secondary) |
| 264 | events replay skip routes | true-diff | Pty_screen | PTY class: oracle main-TUI frame reachable offline (mock provider 127.0.0.1:18701/onboarding captures in evidence/) vs occx binary stub 'interactive TUI ... execution not yet implemented' exit1 (occx-*-final.txt, occx-raw-startup.raw); library transcription in named module unwired (root R1) |
| 265 | events parked turn mcp progress | blocked-live | Pty_screen | oracle frame not capturable here without live daemon/cloud/account/desktop/platform/voice (oracle default: 'no complete local package' w/o --no-daemon; agents: requires shared server); occx library transcription in named module, binary TUI wiring also absent (root R1 secondary) |
| 266 | requests resolution own thread | true-diff | Pty_screen,Pty_key_sequence | PTY class: oracle main-TUI frame reachable offline (mock provider 127.0.0.1:18701/onboarding captures in evidence/) vs occx binary stub 'interactive TUI ... execution not yet implemented' exit1 (occx-*-final.txt, occx-raw-startup.raw); library transcription in named module unwired (root R1) |
| 267 | reconnect offline overview retry | blocked-live | Pty_screen,Pty_key_sequence | oracle frame not capturable here without live daemon/cloud/account/desktop/platform/voice (oracle default: 'no complete local package' w/o --no-daemon; agents: requires shared server); occx library transcription in named module, binary TUI wiring also absent (root R1 secondary) |
| 268 | side discard cleanup keep visible | true-diff | Pty_screen,Pty_key_sequence | PTY class: oracle main-TUI frame reachable offline (mock provider 127.0.0.1:18701/onboarding captures in evidence/) vs occx binary stub 'interactive TUI ... execution not yet implemented' exit1 (occx-*-final.txt, occx-raw-startup.raw); library transcription in named module unwired (root R1) |
| 269 | census peer filename norm standing | consistent | Golden_snapshot | source/golden-data: occx module vs upstream 52baeae; prebuilt codex_tui_selftest.exe 112 checks ok; golden execution beyond selftest not run (no dune build per task) |

Upstream/occx module/input/deviation per entry: see
the `codex_diff_scan_*.ml` registry modules (unchanged
this pass) and COVERAGE.md registry sections.

## Fix round one (2026-12-24, T7)

Root R1 addressed tui-side: new
`codex_interactive_session.ml` (787 lines) is the closed
loop the binary never had -- raw-mode enter/restore in
oracle byte order, alternate-screen full-frame paint
(sync 2026, header top, popup above composer, composer /
blank / status / hint anchored bottom), buffered input
reader, key dispatch through app/chatwidget/composer,
slash popup + dispatch, generic picker, onboarding
sign-in/trust sub-loops, approval overlay sub-loop
(hybrid decision unchanged), paste, resize reflow,
OSC 0 title + spinner, OSC 7501 idle/working/blocked,
OSC 9 on unfocused turn completion, panic restore +
`Session ID:` exit line. Provider/tools/config stay
injected via callbacks; bin/main wiring is the
coordinator's (checklist in COVERAGE.md), so no entry is
re-verdicted consistent until the wired binary is
re-scanned under PTY. Counts therefore unchanged this
round (30/0/102/137); entries below move from
"unwired stub" to "loop-wired, frame re-scan pending".

Loop-wired pending re-scan (44): 1 startup/onboarding,
2 composer, 3 paste, 4 slash popup/dispatch, 5 mention
popup (candidates injected), 8 history cells, 9 exec
cell, 11 markdown streaming, 12 status, 13 title,
14 OSC 7501, 15 resize reflow, 20 pickers (generic,
entries injected), 22 OSC 9, 24 palette query,
27 transcript overlay, 28 resume picker (generic),
36 width, 38 centre-truncate, 44 shortcut overlay,
46 panic/restore, 47 mouse capture/wheel, 48 config
pickers (generic), 150 composer usage hint, 157 file
change approval, 158 footer selection routing,
179-180 config panel save (picker + callback),
182 notification test (OSC 9 path), 238-242 config
adopt/feature/memory/theme (callback surface),
247-249 dispatch dot/exit-arm/archive guards (exit arm
in loop), 251 drain/queue, 252 same-thread resume,
253 turn permissions (approval sub-loop), 254 key route
overlay-first, 255 side backtrack Esc, 256 startup
permission default, 257 protected modal, 258 thread
read errors (callback), 260 adjacent wrap, 262 new
session, 264 event replay, 266 request resolution
(approval), 268 side discard.

Still true-diff, not wired this round (58): 7 elicitation
form, 10 diff pager (slash callback only), 16 selection/
copy, 17 external editor, 18 keymap setup, 19 vim mode,
21 emoji picker, 23 shimmer/spinner frame, 25/67-71/
87-90 hyperlinks, 26 images, 29 multi-agent overview,
31 update prompt, 34 goal display, 37 bidi layout,
40 feedback, 43/52-55/73-76/97-100 blossom/tooltip,
58-59/77-80 markdown copy, 72 git diff warnings,
94 vis directive, 146-148 activity groups/archive,
151-154 config toggle/experimental queue, and the
per-surface frame diffs inside every loop-wired entry
above (styling/colour, exact spacing, blossom art)
until the PTY re-scan measures them.

Blocked-live: unchanged at 137 (no live daemon/cloud/
desktop/voice/platform oracle appeared this round);
the loop gives those surfaces a driver once an oracle
exists, which does not unblock the verdict.

New findings registered this round:
- F1 slash popup visible set is feature-gated upstream
  (oracle first rows model/presets/ide/permissions/
  keymap/vim/experimental/approve; daybreak and
  setup-default-sandbox hidden). Composer now takes an
  injected `slash_visible` gate; integrator must supply
  it from config/features. Empty-query popup order was
  also unstable (fuzzy sort without tiebreak); fixed to
  enum order.
- F2 oracle paints alternate-screen full frames, not
  the inline viewport the first-pass render model
  assumed; `screen_of_app` now models the oracle frame.
  Inline `frame_of_app` remains for scrollback consumers.
- F3 input reader dropped coalesced bytes (typing burst
  lost text) and decoded OSC 10/11 colour replies as
  Alt+']' keystrokes; both fixed (buffered reader,
  string-sequence skip, kitty release drop).
- F4 shell-mode submit (`!cmd`) was routed as a model
  prompt and queued shell commands drained as turns;
  fixed to Run_shell. Footer mode never followed the
  draft; fixed. Approval overlay lacked
  Environment/Reason blocks and oracle hint; fixed.
- F5 composer typing during a running turn (queued
  message editing) needs the async app-server loop; the
  blocking callback loop only polls Esc/Ctrl-C
  interrupt. Registered, not faked.
- F6 shortcut overlay content is the transcribed row
  list, not the oracle two-column layout; vim mode,
  keymap setup, emoji picker, external editor, diff
  pager and selection/copy have state machines in the
  library but no loop surface yet.

## Fix round two (2026-12-24, T7) PTY re-scan

Root wiring landed (58c99f3c); wired binary PTY re-scanned
against oracle 0.164.0-alpha.9, same scripted scenarios,
isolated homes under ~/workspace/occx-scan-home/tui2/
(mock Responses 127.0.0.1:18711, fake env key, no real
login; evidence/ oracle2*/occx2* frames + raw startup
captures). Fresh-session frame diff (28 frames/side)
converged to: turn completion (root, below), history
persistence across sessions, warning line, session ids,
clock. Counts: consistent 30 -> 45, true-diff 102 -> 87,
blocked-live 137 unchanged, drift 0. Net -15 true.

Flipped to consistent (15, frame-measured): 2 composer,
3 paste wrap, 4 slash popup/dispatch (prefix match,
default hidden set), 5 mention panel, 10 diff pager
(new local pager), 12 status card, 13 title, 14 OSC
7501, 15 resize reflow (word wrap), 19 vim toggle,
20 pickers (model/permissions frames byte-equal text),
24 palette query (raw), 36 width, 38 centre-truncate
path, 44 shortcut overlay (upstream 3-col snapshot).

Fixed this round (tui only): slash prefix-only matching
(/mo = /model only) + default feature-gated hidden set;
cwd ~-abbreviation + segment centre-truncate; model
"default" collaboration label; shell "! echo" composer,
"You ran"/└ user-shell cell, Worked-for clock line;
Ctrl-C empty quits in one press; narrow placeholder
hard-clip + status drop at 20 cols; paste wrap width-3;
word-wrap composer; Mentions panel (bundled skills,
file scan of cwd); local /model /permissions
/experimental pickers, /vim toggle + Vim: Normal,
/diff pager; fuller /status card; shortcut overlay
upstream layout; restore 1007l/1015l. Selftest 138 ok.

Still true / root-blocked (not tui-fixable):
- Turn execution hangs: occx run_turn callback never
  reaches the mock provider (mock log empty), never
  polls input, Esc/Ctrl-C/resize dead during turn.
  Blocks 8/9(agent exec)/11/22/157/253/266 frame flips.
  Root: provider turn must emit_delta/poll_input and
  actually issue the request (or error) promptly.
- Onboarding not supplied by root: empty CODEX_HOME
  occx goes straight to composer (default model
  gpt-6.3-astra) vs oracle sign-in frame. Entry 1 stays
  true; tui sub-loop exists, root must pass onboarding
  spec + trust/auth decision. Same for status_lines
  (provider row), slash_visible set, file/skill
  candidates, resume sessions (28), theme/keymap
  pickers, history persistence (oracle Up recalls
  prior-session prompt), warning/f2 line.
- SGR styling: occx paints plain text (no 0m/39m/49m
  per-row resets, no dim/bold spans) vs oracle styled
  frames; text frames match, byte frames do not.
- Oracle '?' did not open the shortcut overlay under
  tmux PTY in either pass while upstream snapshot +
  footer hint say it toggles; occx opens it. Registered
  as measured divergence, kept upstream behaviour.
- Remaining true clusters: blossom/tooltip (43,52-55,
  73-76,97-100), hyperlinks/images (25,26,67-71,87-90),
  bidi/markdown-copy (37,58,59,77-80), elicitation/
  editor/keymap/emoji/update/goal/feedback (7,17,18,
  21,31,34,40), activity/config toggles (146-148,
  151-154), internal dispatch entries unmeasured
  (179-182,238-242,247-249,251-258,260,262,264,268),
  transcript overlay/mouse/panic (27,46,47 partial).

## Fix round three (2026-12-24, T7) PTY pass four

Root wiring landed turn provider loop + onboarding
(55f03edb). Re-scanned wired binary vs oracle
0.164.0-alpha.9, isolated homes
~/workspace/occx-scan-home/tui3/ (mock Responses
127.0.0.1:18713, fake env key, no real login; evidence/
oracle3*/occx3* 164 frames: main/status/turn/shell/
narrow-resize/model/diff/help/onboard at 80x24, resize
80->40->20->80). SGR styling cluster closed tui-side:
styled screen twin (plain projection unchanged),
header accent 38;5;75/bold/dim-version, dim cwd,
bold prompt + dim placeholder, reverse+bold popup/
picker/approval selection, dim descriptions, status
theme colors 223/151, bold hint keys, user prefix
bold+dim / agent dim, exec bullet green/red+bold +
bold Ran/You ran/Running title (was "$ cmd"), session
card dim labels/plain values, slash echo magenta,
onboarding cyan selection, diff pager colors, shortcut
overlay list layout at 80 cols (Compose/Session,
accent keys, resize note) + status line kept, Esc
closes overlay without arming backtrack, Mentions
panel column widths + "/ @" trigger, user/agent cell
leading blank. Selftest 155 checks ok.

Frame results (normalised session id/clock): startup,
typed, Ctrl-A/K, slash-esc, mention text, narrow
20/40/80 text, model text, diff text, help text,
onboarding text+esc, turn text all match oracle;
esc frames match or differ only in tmux reset/indent
normalisation on those surfaces.

Verdict changes: consistent 45 -> 45, true-diff
87 -> 87, blocked-live 137, drift 0 (net zero by
entry, SGR subcluster closed across 1/2/5/8/10/20/44).
Flipped to consistent: 1 onboarding (root supply +
cyan styling, startup/down/up text+esc match),
8 history cells (turn user/agent/worked text+SGR
match; warning line below is root supply).
Regressed to true (root supply, tui defaults are
correct): 4 slash popup (root slash_visible includes
daybreak/setup-default-sandbox, excludes
experimental/approve; label column widens), 12 status
card (root status_lines omit Model provider row,
Directory absolute instead of ~-abbreviated).

New findings / remaining clusters:
- Bash command highlighting in exec cells: oracle
  RGB theme spans (137;180;250 etc.), occx plain
  command text. Entry 9 stays true.
- Warning/f2 hint line after turn (oracle
  "1 warning · f2 to view") not supplied by root.
- Slash popup matched-prefix bold in unselected rows
  (oracle /statusline with bold "status").
- Shortcut overlay at keyboard widths: upstream
  keyboard diagram / Tab heading; occx wide list.
- Narrow resize 40 esc frame: one blank-row offset.
- Unchanged true clusters: blossom/tooltip
  (43,52-55,73-76,97-100), hyperlinks/images
  (25,26,67-71,87-90), bidi/markdown-copy
  (37,58,59,77-80), elicitation/editor/keymap/emoji/
  update/goal/feedback (7,17,18,21,31,34,40),
  activity/config toggles (146-148,151-154),
  internal dispatch unmeasured (179-182,238-242,
  247-249,251-258,260,262,264,268), transcript
  overlay/mouse/panic (27,46,47 partial), markdown
  streaming table/code (11, not re-measured: mock
  reply was plain text this pass).

## Fix round four (2026-12-24, T7) PTY pass five

Root supply from fix3 record (721ecc94: status Model
provider row + ~ directory, slash_visible feature gate)
accepted by PTY re-scan vs oracle 0.164.0-alpha.9,
isolated homes ~/workspace/occx-scan-home/tui4/ (mock
Responses 127.0.0.1:18713, fake env key, no real login;
evidence/ oracle4*/occx4* ~170 frames: main/status/
turn/shell/shell-highlight/narrow-resize/model/diff/
help/onboard/goal/feedback/permissions/theme/
experimental/keymap/vim/resume/markdown-turn/
transcript at 80x24). Status card text+esc identical
modulo session id; slash popup text identical, esc
differs only in tmux reset placement. Flips 4 and 12
back to consistent.

Tui-side fixes this round: bash highlighting
(codex_bash_highlight, catppuccin-mocha RGB spans in
exec headers + markdown bash fences), exec header exit
suffix removed (red bullet only) + "(no output)" line,
selected-row label bold+reverse / description reverse
(popup/picker/approval, incl. wrapped continuations),
slash matched-prefix bold, markdown link "(url)" +
OSC 8 target, table min column width 3 + header color
+ separator between rows only, list bullet, heading/
bold/code colors, shell-mode popup suspension,
uppercase shift-key text input (textarea dropped
shift+Char: "$HOME" lost its name), wrap break after
'/', vim label alignment/magenta, info-cell dim bullet,
local /goal usage cell and /feedback picker,
experimental subtitle dim + footer blank. Selftest
161 checks ok; dune build occx/bin/main.exe passes.

Verdict changes: consistent 45 -> 52, true-diff
87 -> 80, blocked-live 137, drift 0.
Flipped to consistent: 4 slash popup (root gate +
styling), 12 status card (root provider/~ supply),
9 exec cell (bash highlight frames text-identical),
11 markdown (markdown-turn frame text-identical modulo
warning/clock), 25 hyperlinks (OSC 8 link spans),
34 goal (usage cell text+esc identical), 40 feedback
(picker text-identical), 48 config panel
(permissions/experimental text-identical).
Regressed to true: 20 picker (measured this pass:
theme and resume pickers are not wired; model picker
matches).

New findings / remaining clusters:
- Dedicated picker surfaces not wired: /theme
  (filter + live preview), /keymap (154-action table),
  /resume (session list; needs root session supply).
  Entries 20/18/28 stay true.
- Warning cell + "1 warning - f2 to view" hint after a
  turn: oracle text is "Model metadata for `gpt-mock`
  not found. Defaulting to fallback metadata; this can
  degrade performance and cause issues." Root must
  supply warning state; tui has no warning_line option
  yet.
- Transcript overlay (27): oracle ctrl-t frame stayed
  on main view with warning cell; occx opens overlay
  without header. Partial, stays true.
- Unchanged true clusters: blossom/tooltip
  (43,52-55,73-76,97-100), images (26,67-71,87-90),
  bidi/markdown-copy (37,58,59,77-80),
  elicitation/editor/emoji/update (7,17,21,31),
  activity/config toggles (146-148,151-154), internal
  dispatch unmeasured (179-182,238-242,247-249,
  251-258,260,262,264,268), mouse/panic (46,47 partial).

## Fix round five (2026-12-24, T7) PTY pass six

Only `occx/lib/tui/` touched; no commit/push/relay.
PTY acceptance vs oracle 0.164.0-alpha.9, isolated
homes ~/workspace/occx-scan-home/tui5/ (mock Responses
127.0.0.1:18713, fake env key, no real login; evidence/
oracle5*/occx5* text+esc frames). Scenarios: theme,
keymap (enter/right/search), skills + skills list,
link/image turn, tall 80x40 blossom, copy Ctrl-O,
external editor Ctrl-G (no $VISUAL/$EDITOR), vim,
resume, warning/F2/Ctrl-T. Session id/clock/age and
Worked-for duration normalised when diffing.

Verdict changes: consistent 52 -> 61, version-drift
0 -> 1, true-diff 80 -> 70, blocked-live 137
(total 269; net -10 true-diff).
Flipped to consistent (9): 52 blossom settled pose,
54 blossom fade static mark, 67 hyperlink destination
policy, 68 trusted workspace file links, 69 bare URL
trailing punctuation, 70 hyperlink wrap remap,
73 blossom raster coverage, 97 blossom braille raster
settled, 99 blossom braille pixel fit. Evidence:
tallwait 80x40 text+esc identical (settled braille ink,
dim-only runs, stage x=10 60x21); linkturn2 text+esc
identical modulo warning hint/clock (bare URL OSC 8
with trailing comma outside, www plain, file link
label plain + destination underlined/no OSC 8,
autolink duplicated, image alt paragraph, email plain,
link spans survive wrap).
Flipped to version-drift (1): 18 keymap setup.
Layout/tabs/search/binding column match oracle; the
only frame diff is catalog size: occx follows upstream
52baeae visible catalog (165 actions, 8 unbound) vs
oracle 0.164.0-alpha.9 (154 actions, 6 unbound).
Per CONTRACT section 7 this is registered drift, not
rolled back. Keymap capture/conflict detection is
local; config persistence is root supply below.
No regressions measured in the re-run scenarios.

Measured same but entry kept true-diff (partial /
root-supply, not flipped): 20 picker (theme enter/up/
up2/filter and skills/skills-list text identical;
resume rows empty until root supplies sessions),
17 external editor (no-editor error cell identical;
suspend/re-enter with a real editor not PTY-measured),
26 images (alt-text paragraph identical; terminal
graphics surface unmeasured), 27 transcript overlay
(header/composer retained, warning cell modelled;
root does not supply warnings yet, so F2 hint/panel/
overlay warning frame still differs), 16 selection/copy
(Ctrl-O notices identical modulo warning hint;
rendered selection itself unmeasured), 43/55
empty-state/tooltip (blossom settled identical;
getting-started/tooltip need first-run supply),
53 blossom replay click (implemented, not PTY-clicked),
74/75/76/98/100 blossom morph/palette/timing/colour
(settled phase only measured), 71/87-90 hyperlink
wide-cell/scroll/clip residuals (unmeasured).

New findings registered this round:
- Keymap catalog version skew: upstream 52baeae
  visible actions 165/8 unbound vs oracle 154/6;
  binding column is max(42, 17 + longest visible
  label + 2) over filtered rows; tab strip overflow
  arrows at col 2 and width-3.
- Warning surface shape: main view hides the warning
  cell, hint right-aligns "1 warning - f2 to view";
  F2 opens a bottom warnings panel; Ctrl-T overlay
  shows the warning cell. All modelled tui-side;
  root supply is the blocker.
- Theme picker: 38 embedded+model themes sorted,
  8-row stateful window (up does not scroll until the
  selection leaves the window), filter shrinks the
  panel bottom-anchored, preview diff rows; esc diff
  residual is theme-specific syntax colours only.
- Skills: /skills generic picker, List opens the $
  skill popup with bundled fallback, single-line
  truncated "[Skill] ..." rows, enter/esc footer.
- Markdown links: autolink renders "url (url)",
  image renders alt only, bare https URL underlined +
  OSC 8 with trailing punctuation excluded, styled
  spans remapped across wrap.

Root supply pending flips (integrator, outside tui):
1. options.warnings: supply model-metadata warning
   when the model is absent from the catalog; flips
   warning hint/F2 panel/Ctrl-T warning cell (27 and
   the warning parts of 20/16 frames).
2. options.resume_sessions + run_slash "resume" <id>
   actually switching session; flips 20/28.
3. options.current_theme + run_slash "theme" <name>
   persisting config theme; completes 20.
4. run_slash "keymap" "<context>.<action>=<spec>"
   persisting tui.keymap.* (customized counts,
   conflict policy); completes 18 beyond drift.
5. options.first_run / options.tooltip /
   skill_candidates supply; flips 43/55 tooltip parts.
Remaining true clusters: elicitation/emoji/update
(7,21,31), notifications/motion (22,23), bidi (37),
selection/markdown-copy (16,58,59,77-80), hyperlink/
image residuals (26,71,87-90,94), mouse/panic
(46,47), activity/config/internal dispatch
(146-148,150-154,157,158,179,180,182,238-242,
247-249,251-258,260,262,264,266,268).

## Fix round six (2026-12-24, T7) PTY pass seven

Only `occx/lib/tui/` touched; no commit/push/relay.
PTY acceptance vs oracle 0.164.0-alpha.9, isolated
homes ~/workspace/occx-scan-home/tui6/ (mock Responses
127.0.0.1:18714, fake env key, no real login; evidence/
oracle6*/occx6* text+esc frames, ~90 scenarios: every
slash command enter/down/esc, config tabs/search/child
editors, hooks/title/statusline scroll+toggle+filter,
experimental/skills space-toggle, archive/delete/new/
fork/rename/memories/tui/plugins/presets flows, queue
typing during a slow turn, copy picker, unknown and
feature-gated commands, model/permissions/cd args).
Session id/clock/age, Worked-for and Working elapsed,
and the root-supplied warning hint normalised when
diffing. Oracle homes mutated by /tui scrollback and
config toggles during probing were reset/freshened
(oracle2-home/occx2-home) before acceptance diffs.

Verdict changes: consistent 61 -> 71, version-drift 1,
true-diff 70 -> 60, blocked-live 137 (total 269;
net -10 true-diff).
Flipped to consistent (10): 21 emoji (oracle :smile
opens no popup and :smile: submits unexpanded; occx
matches), 28 session lifecycle (/new /fork worktree
picker, /archive /delete confirms, /rename input +
status thread name, new-current fresh frame,
archive/delete exit labels), 29 multi-agent overview
(/agents shared-unavailable panel, /subagents panel),
153 experimental enable (space toggles in place,
enter/esc saves with no notice cell), 158 footer
selection routing (panel/copy-footer key routing),
182 notification test timer (config Test notification:
"Test scheduled in 5s" -> "Test sent" subtitle + OSC 9),
247 dispatch dot (/dot and the gated set render the
unrecognized-command notice with "/ name" draft),
249 archive/delete guards (default No, esc back,
yes exits with Session archived/deleted label),
251 drain/queue (typing during a turn edits the
composer, tab queues, Queued follow-up inputs cell,
drain into the next turn; Working indicator),
262 new session (/new picker default current-worktree
order + fresh frame).
No regressions in re-run main/turn/model/help/status/
queue/copy scenarios (diffs only warning hint, tip
cell, session id, clock).

Measured same but entry kept true-diff (partial /
root-supply, not flipped): 20 picker (theme/skills/
skills-toggle/model/permissions frames match; resume
rows still root supply), 27 warnings (/warnings empty
panel matches; retained-warning supply root),
16 selection/copy (copy footer picker + Ctrl-O;
rendered selection unmeasured), 23 motion (Working
spinner/elapsed measured; shimmer/reduced unmeasured),
148 archived freeze (archive confirm only),
150 usage hint (/usage notice only), 151/152/154
config toggle queue/overridden/lock (toggle-in-place
+ run_slash report measured; serialize/adopt/lock
root), 179 reasoning summary (source row + editor;
oracle catalog lacks the row, drift below; save root),
180/238/239/240/241 config adopt/rebuild/permission/
guardian (surface + report only), 242 memory/
reasoning/theme/pet (memories/theme/pets surfaces
match; reasoning row drift + persistence root),
254 overlay chord (panel routing measured; chord
matrix unmeasured), 255 side (unavailable notice;
backtrack root), 17 editor, 22 notifications,
26/71/87-90/94 hyperlink/image/vis, 31 update,
37 bidi, 43/53/55 blossom/tooltip, 46/47 mouse/panic,
58/59/77-80 markdown copy, 72 diff warnings,
74/75/76/98/100 blossom phases, 146/147 activity,
157 file-change approval, 248 exit arm, 252/253/
256/257/258/260/264/266/268 internal routing.

New findings registered this round:
- Feature-gated dispatch set under default features:
  apps/rc/dot/persistent/voice/setup-default-sandbox/
  rollout/test-approval/debug-m-* are unrecognized
  (notice + "/ name" retained draft, never a model
  prompt -- occx previously submitted unknowns as
  turns, fixed); daybreak is popup-hidden but
  recognized. Root slash_visible must hide the gated
  set from the popup (currently supplies them).
- Config catalog drift: upstream 52baeae has Mouse
  scroll speed (Input) and Model providers + Reasoning
  summary (Sessions) rows the oracle lacks; occx
  follows source (keymap precedent). Hooks drift:
  source inserts Pre/PostModelRequest before
  SessionStart; oracle omits them in the first window.
- Config panel: fixed 13-row height (15 searching),
  label column max(22, longest+2), value column 21,
  search across sections with "Section - desc",
  child editors return to the same tab/selection,
  theme/keymap esc returns to config.
- Archive/delete exit labels are "Session archived:"/
  "Session deleted:", not "Session ID:".
- Queue: hint is "? for shortcuts" idle-running,
  "tab to queue message" with a draft; Working line
  sits two blanks above the composer.
- Skills toggle: search panel, space/enter toggle,
  esc notice "0 skills enabled, N skills disabled".
- Args: /model <id> sets "GPT-.. medium" + notice,
  /permissions <unknown> error notice, /cd <path>
  changes header/status cwd; /export with no content
  errors; /raw on/off notices (raw header repaint
  "OpenAI Codex/model:/directory:" not yet modelled).
- Oracle /goal <objective> pursues with repeated
  turns + "Pursuing goal" status; /review runs a turn
  with >> Code review started/finished markers;
  /logout exits the TUI. All root-supply semantics.

Root supply pending flips (integrator, outside tui):
1. options.warnings (model-metadata warning) -- 27
   and warning parts of most frames.
2. options.resume_sessions + run_slash "resume" <id>
   session switch -- 20/28 persistence.
3. run_slash persistence for config/theme/keymap/
   title/statusline/tui/memories/skills/experimental
   reports (synthetic commands already emitted).
4. slash_visible: hide apps/rc/dot/persistent/voice/
   setup-default-sandbox/rollout/test-approval/
   debug-m-*; keep daybreak hidden-but-recognized.
5. run_slash "archive"/"delete"/"rename"/"new"/"fork"
   actually switching/archiving the session;
   "logout" exiting; /mcp server list format
   (codex_worktrees connected + verbose hint);
   /debug-config layer stack; /goal pursuit;
   /review turn; options.first_run/tooltip.
Remaining true clusters: elicitation (7), selection/
markdown-copy (16,58,59,77-80), editor (17), picker/
warnings root supply (20,27), notifications/motion
(22,23), hyperlink/image/vis (26,71,87-90,94),
update (31), bidi (37), blossom/tooltip (43,53,55,
74-76,98,100), mouse/panic (46,47), activity/archive
(146-148), usage hint (150), config internal
(151,152,154,179,180,238-242), file-change approval
(157), internal routing (248,252,253,254,255,256,
257,258,260,264,266,268).

## Fix round seven (2026-12-24, T7) PTY pass eight

Only `occx/lib/tui/` touched; no commit/push/relay.
PTY acceptance vs oracle 0.164.0-alpha.9, isolated
homes ~/workspace/occx-scan-home/tui7/ (mock Responses
127.0.0.1:18715, fake env key, no real login; evidence/
oracle7*/occx7* text+esc frames, ~45 scenarios:
warnings panel/k/esc, resume rows+enter, raw on/turn/
off, mcp/debug-config/logout, goal pursuit+card,
review presets/branch/uncommitted, theme+config+
experimental persistence with reopen, archive/rename
effects, mouse drag selection (SGR injection), editor
handoff (fake $EDITOR, empty $VISUAL), esc browsing,
side enter/esc/close, ctrl-c arm, diff/usage/ps,
slash popup window, mention panel, fresh-home startup,
plan-mode elicitation). Session id/clock/age and
Worked-for duration normalised when diffing. Homes'
config.toml synced (memory_tool deprecation, theme)
so warning/config frames compare like for like.

Verdict changes: consistent 71 -> 84, version-drift
1 -> 2, true-diff 60 -> 46, blocked-live 137
(total 269; net -14 true-diff).
Flipped to consistent (13): 16 selection/copy (mouse
drag reverse highlight, "^c copy / enter copy & follow
/ esc clear" hint, release OSC52 + "Copy sent to
terminal" toast, Ctrl-O), 17 external editor (real
$EDITOR handoff edits draft, no-editor and empty-
editor error cells), 20 picker (theme/skills/model/
permissions frames plus resume rows now supplied
tui-side from rollout files, cwd-filtered, titled,
age-labelled; resume enter replays transcript),
27 warnings (deprecation warning derived from config,
model-metadata warning retained at first turn, hint
count, F2//warnings panel geometry+category, k keep,
esc dismiss removes from hint), 37 bidi (mixed
Hebrew/Arabic turn frame identical), 72 diff
warnings/headings (/diff pager frame identical incl.
untracked new-file diff), 151 config toggle serialize
(toggle persists to config.toml, reopen frame +
file match oracle), 154 experimental save (initial
state from [features], space toggle + enter save
persists, reopen identical), 180 config preference
save/adopt (theme/config/experimental writes adopted
on reopen, config panel shows current theme),
239 permission select pending (picker select commits
"Permission selection requested: ..." notice),
248 exit arm (ctrl-c clears draft, second ctrl-c
exits with Session ID), 255 side backtrack esc
reject (side esc commits "Editing previous prompts
is unavailable in side conversations."), 268 side
discard cleanup (ctrl-c closes side, main transcript
restored visible, warning count back to startup set).
Flipped to version-drift (1): 179 reasoning summary
save. Save now persists model_reasoning_summary
tui-side; the only frame diff is the row itself,
present in upstream 52baeae, absent in oracle
(keymap/config-catalog precedent, CONTRACT section 7).
No regressions in re-run main/status/turn/model/help/
pickers/slash/mention scenarios (frames identical
modulo clock/session id).

Measured same but entry kept true-diff (partial /
root-supply, not flipped): 7 elicitation (oracle
plan-mode form captured; occx form surface +
turn_context.request_user_input callback implemented
and selftested, but root tools runtime still returns
unsupported for request_user_input, so the binary
frame does not show the form -- root supply below),
22 notifications (OSC9 test/turn-complete measured;
condition/method matrix unmeasured), 23 motion
(Working spinner/elapsed; shimmer/reduced
unmeasured), 26/71/87-90/94 hyperlink/image/vis
residuals, 31 update, 43/53/55 blossom/tooltip
(fresh-home startup identical; tooltip pool and
replay click timing unmeasured), 46 panic (restore
path exercised by an accidental List.nth panic,
fixed; oracle panic frame unmeasured), 47 mouse
(drag selection + blossom click measured; wheel
scroll of transcript still paint-only), 58/59/77-80
markdown copy (copy picker + whole-response measured;
block-level selection routing unmeasured), 74-76/
98/100 blossom phases (settled only), 146/147
activity (/ps frame identical; background group
join/complete unmeasured), 148 archived freeze
(archive confirm+exit label+archived_sessions file
measured; archived resume freeze unmeasured),
150 usage hint (/usage notice identical; composer
usage gate unmeasured), 152/238/240/241 config
overridden/rebuild/adopt/guardian (persist+adopt
measured; override/lock notices unmeasured),
157 file-change approval, 242 memory/reasoning/
theme/pet (theme+memories persist measured;
reasoning row drift + pet unmeasured), 252/253/254
same-thread resume / turn permissions / overlay
chord (resume switch, permission notice, browsing+
selection routing measured; full matrices
unmeasured), 256/257/258/260/264/266 startup/
modal/thread-read/adjacent/replay/own-thread.

New findings registered this round:
- Elicitation wire shape: tool name is plain
  request_user_input (no namespace; namespaced call
  returns "unsupported call: message_userrequest_
  user_input"); form appends "None of the above" even
  when isOther=false; description column at 26;
  answered cell "Questions n/n answered" with
  per-question answer rows.
- Warnings: startup hint counts config deprecations
  only; fallback model-metadata warning is retained
  at first turn (hint 1 -> 2); esc dismiss removes
  that warning from the hint, k keep does not; panel
  is 12 rows with source category in the title;
  warning hint is suppressed while the slash popup
  is open.
- Resume: default Cwd/Active/Updated filter excludes
  empty startup sessions; title is thread_name or
  first user message; resume replays user/assistant
  cells plus Worked separator from task_complete.
- Raw mode: plain header (model:/directory:), user
  and agent text bare, notices keep bullet; review
  markers are ">> Code review started: <label> <<"
  and "<< Code review finished >>" committed before
  the agent message, no lead blank after finished.
- Goal: /goal <objective> commits "Goal active
  Objective: ..." and pursues repeated turns with
  right-aligned "Pursuing goal (Ns)" status (cwd
  centre-truncated); esc pauses pursuit without an
  interruption cell; /goal card shows Status/
  Objective/Time/Tokens/Commands (tokens root data).
- Side: header hidden, placeholder "Ask a follow-up
  question", status suffix "· Agent", hint "Side
  from main thread · ^/ to switch · ^c to close",
  warning set resets to startup warnings.
- Selection: release copies immediately (copy-on-
  select Auto) and toasts; hint replaces shortcuts
  line while a selection is active.
- Slash popup window is stateful (scrolls only when
  selection leaves the 8-row window), not centred.
- Archive exit also prints "Token usage: total=...
  input=... output=..." before Session archived
  (root usage data, not yet supplied tui-side).
- /rename <name> applies directly (no panel);
  /permissions select notice is "Permission
  selection requested: X"; empty $VISUAL errors
  "Failed to open editor: editor command is empty"
  even when $EDITOR is set.

Root supply pending flips (integrator, outside tui;
tui supply side done and registered):
1. Wire tools-runtime request_user_input handler to
   turn_context.request_user_input (plan mode) and
   MCP elicitation to the same form; flips 7.
2. options.warnings/resume_sessions/current_theme/
   skill_candidates/first_run/tooltip explicit supply
   (tui derives from CODEX_HOME when empty; explicit
   supply still wins and would flip first-run/tooltip
   parts of 43/55).
3. run_slash persistence reports now also written
   tui-side to config.toml (config/theme/keymap/
   title/statusline/tui/memories/experimental);
   root should adopt the same writes or supply its
   own so config serialize queue/overridden/lock
   notices (152/154-lock/238/240/241) can flip.
4. slash_visible gated set now filtered tui-side;
   root list should still hide apps/rc/dot/
   persistent/voice/setup-default-sandbox/rollout/
   test-approval/debug-m-* and daybreak.
5. Session effects: archive/delete/rename/resume
   now applied to rollout files tui-side; root
   session registry/thread-id switch + exit token
   usage line + goal tokens remain root data
   (148/252/goal card).
6. /goal pursuit turns, /review turn, /mcp,
   /debug-config, /logout exit, /side are driven
   tui-side; root goal/review/side thread semantics
   (separate thread ids, token accounting) pending.
Remaining true clusters: elicitation root wiring
(7), notifications/motion (22,23), hyperlink/image/
vis (26,71,87-90,94), update (31), blossom/tooltip
(43,53,55,74-76,98,100), mouse/panic (46,47),
markdown copy blocks (58,59,77-80), activity/
archive/usage (146-148,150), config internal
residuals (152,238,240-242), file-change approval
(157), internal routing (252-254,256-258,260,264,
266).

## Fix round eight (2026-12-24, T7) PTY pass nine

Only `occx/lib/tui/` touched; no commit/push/relay.
PTY acceptance vs oracle 0.164.0-alpha.9, isolated
homes ~/workspace/occx-scan-home/tui8/ (mock Responses
127.0.0.1:18718, fake env key, no real login; evidence/
oracle8*/occx8* text+esc frames, ~35 scenarios:
copynav/copyquote/copyenter2, linknarrow 80/40/120,
wheelgo, blossomclick 120x40, planask, execgo,
imagego, cfggo, slashxyz/slashus/slashupd/updatego,
main/status/model/pickers/turn2/usage/ps/side/escback/
resume regression). Session id/clock/age and Worked-for
duration normalised when diffing. Build note: /tmp is a
512M tmpfs shared by eight tracks and filled during the
round, so builds used --build-dir
~/workspace/occx-scan-home/tui8/build; main.exe build
was transiently blocked by concurrent appserver/cli
mid-edit states, then green. Selftest 196 checks ok.

Verdict changes: consistent 84 -> 91, version-drift 2,
true-diff 46 -> 39, blocked-live 137 (total 269;
net -7 true-diff).
Flipped to consistent (7): 26 image rendering (inline
image alt + local image placeholder frame identical),
47 mouse capture/scroll/click (wheel one row per notch,
centred follow control, enter/esc latest hint, drag
selection from round seven, blossom click replay),
58 markdown copy selection markup (copy-mode whole/
code/blockquote/user targets, footer label, bold-reverse
highlight, reveal scroll, Enter copies and stays with
gap toast), 59 markdown copy quote/table/task
(blockquote target + green quote body, task ☑/☐
rendering, table frame identical), 87 hyperlink
paragraph scroll alignment, 88 hyperlink rows
prewrapped clip, 89 hyperlink source wrapped projection
(link turn identical at 80/40/120 incl. URL break after
'/' and OSC 8 spans).
No regressions in re-run main/status/model/pickers/
turn/usage/ps/side/escback/resume/config frames
(identical modulo session id/clock/age; config panel
now exact incl. Tips Off from show_tooltips=false).

Measured same but entry kept true-diff (partial /
root-supply, not flipped): 7 elicitation (oracle plan
form captured again; occx turn completes without the
form -- root tools runtime still does not call
turn_context.request_user_input, tui supply done),
22 notifications, 23 motion, 31 update (unrecognized
+ no-matches popup now identical; update prompt itself
unmeasured), 43/53/55 blossom/tooltip (settled pose
and click replay trigger identical; tooltip pool is
random/announcement-gated, headless oracle shows no
tip), 46 panic (restore + backtrace; oracle panic
frame unmeasured), 71/90 hyperlink wide cells,
74-76/98/100 blossom morph phases (replay raster
differs from oracle at matched elapsed times),
77 markdown copy ancestry depth, 78-80 table grid/
rectangle/fragment copy, 94 inline vis, 146/147
activity group join/complete (/ps identical),
148 archived freeze, 150 composer usage gate
(/usage identical), 152/238/240/241 config overridden/
rebuild/adopt/guardian, 157 file-change approval
(exec_command turn: oracle commits Ran cell, occx
commits no exec cell -- root/tools supply), 242 pet,
252-254/256-258/260/264/266 internal routing.

New findings registered this round:
- Composer gap: one blank row above the composer when
  no popup/panel occupies it; full-transcript frames
  scroll one row further than occx did. Copy-mode and
  scrolled frames reserve the gap/follow row.
- Copy mode: targets are whole response, code blocks,
  blockquotes and user messages only (no table/list
  targets); Enter copies and stays in copy mode with
  the gap toast; worked separator blanks when the
  reveal position is not the latest.
- Slash popup no-matches: shown when the query has no
  visible prefix match but is a subsequence of a catalog
  command and not an exact catalog command (/x, /upd,
  /update show it; /xy and /usage do not). Usage and
  the gated set are hidden from the popup even when
  root supplies them. Unrecognized draft is "/name"
  (displayed "/ name") and retains the no-matches popup.
- Markdown colours (coldark-dark): bold plain, link
  underline 186, heading 74, inline code 102/204/204,
  table header 108/184/230, blockquote green indexed 2,
  bash highlight palette; status model 74 / path 150;
  warning hint amber count + bold f2.
- Config panel toggle initial state derives from
  config.toml tui-side (tips/status-line-colors/
  notifications/vim/paste/recaps/animations/deselect).
- Wheel: one row per notch from the normal latest
  position; follow control centred in the gap row.

Root supply pending flips (integrator, outside tui;
tui supply side done and registered):
1. Wire tools-runtime request_user_input handler to
   turn_context.request_user_input (plan mode) and
   MCP elicitation to the same form; flips 7.
2. Exec/tool cells: root turn runner must emit exec
   cells (oracle "Ran echo ..." + output) and feed
   function_call_output back; flips 157 class.
3. options.warnings/resume_sessions/current_theme/
   skill_candidates/first_run/tooltip explicit supply
   (tui derives from CODEX_HOME when empty).
4. slash_visible: hide usage + gated set + daybreak
   (tui filters defensively now).
5. Session registry/thread switch + exit token usage
   + goal tokens; goal/review/side thread semantics.
Remaining true clusters: elicitation root wiring (7),
notifications/motion (22,23), update prompt (31),
blossom/tooltip/phases (43,53,55,74-76,98,100),
panic (46), hyperlink wide cells (71,90), markdown
copy ancestry/table grid (77-80), inline vis (94),
activity/archive/usage (146-148,150), config internal
residuals (152,238,240-242), file-change approval
(157), internal routing (252-254,256-258,260,264,266).

## Fix round nine (2026-12-24, T7) PTY pass ten

Only `occx/lib/tui/` touched; no commit/push/relay.
PTY acceptance vs oracle 0.164.0-alpha.9, isolated
homes ~/workspace/occx-scan-home/tui9/ (mock Responses
127.0.0.1:18719, fake env key, no real login; evidence/
oracle9*/occx9* text+esc frames + raw .bin captures,
~30 scenarios: wide/vis/nested-copy/resume-current/
archive-picker/slow-animations/update-prompt-seeded/
picker-wrap/pets/config-project-override/permissions-
during-turn/main/turn regression, raw notification
turns osc9-always/osc9-unfocused/bel-always).
Session id/clock/age and Worked-for duration normalised
when diffing. Selftest 201 checks ok; dune build
occx/lib/tui/codex_tui_selftest.exe and occx/bin/main.exe
pass with --build-dir ~/workspace/occx-scan-home/tui9/build
(main build transiently blocked by concurrent cli-track
syntax error, then green).

Verdict changes: consistent 91 -> 104, version-drift 2,
true-diff 39 -> 26, blocked-live 137 (total 269;
net -13 true-diff).
Flipped to consistent (13): 22 notifications (config
method/condition/enabled; raw PTY: osc9+always emits
ESC]9;<agent text>BEL both, osc9+unfocused focused
emits none both, bel method both; test notification
uses configured method), 23 motion (animations=false:
no glyph, plain Working, frozen 0s elapsed, dim tail
with bold esc, frame identical; animated glyph blink +
dim shimmer word), 31 update prompt (seeded
version.json 9.9.9 + CODEX_MANAGED_BY_NPM=1 +
check_for_update_on_startup=true: neither prompts --
plain x.y.z parse rejects the alpha running version
upstream too; prompt screen/keys/dismiss transcribed
1:1 from update_prompt.rs + snapshot, selftested),
71 hyperlink wide cells + 90 hyperlink cell marking
skip wide (CJK link text + CJK URL frame and esc
OSC8 spans identical at 80/40/120), 77 markdown copy
block ancestry depth (nested quote is one blockquote
target, inner list renders bullet, table/list are not
targets; target walk whole/code/blockquote/user
identical), 94 inline vis directive rewrite
(::codex-inline-vis{file=...} unavailable italic line
identical, code-fence untouched, thread-dir link
labels transcribed), 148 archived thread freeze
resume (resume picker Tab/Right Status=Archived rows,
enter restore moves rollout back to sessions/ and
replays transcript, identical shape), 152 config
toggle overridden notify (project .codex/config.toml
wins: initial Tips On from project, toggle saves user
false, row stays On with "Saved · overridden by config
or system setting", identical), 242 config memory/
reasoning/theme/pet (memory/theme persist measured
round seven, reasoning row drift registered, /pets
tmux-unavailable panel identical), 252 routing same
thread resume ignore (current session listed on
refresh, select commits "Already viewing <rollout
path>."), 253 routing turn permissions profile
(/permissions picker opens during a running turn,
selection commits "Permission selection requested:
Approve for me"; slash commands dispatch during turns
instead of queueing as model prompts), 260 lifecycle
adjacent wrap backfill (model picker Up wraps to last
row, Down wraps to first; generic/theme/resume pickers
wrap).
No regressions in re-run main/turn startup frames
(identical), nested-copy target labels, resume rows.

Measured same but entry kept true-diff (partial /
root-supply, not flipped): 7 elicitation (tui supply
extended: turn_context.request_elicitation MCP form
callback + notify; root tools runtime still does not
call request_user_input/request_elicitation, plan-ask
turn completes without the form), 43/53/55 blossom/
tooltip (settled/click identical; tooltip pool random
+ announcement network-gated, headless oracle no tip),
46 panic (restore+backtrace; oracle panic frame
unmeasured), 74-76/98/100 blossom morph phases
(replay raster timing), 78-80 markdown copy table
grid/rectangle/fragment (no table target in copy
mode; selection-rectangle payload unmeasured), 146/
147 activity group join/complete, 150 composer usage
gate, 157 file-change approval (exec/apply_patch turn:
oracle commits tool cell, occx root emits none),
238/240/241 config rebuild/adopt/guardian internal,
254/256/257/258/264/266 internal routing residuals.

New findings registered this round:
- Notification body is the agent message text, not a
  fixed "Turn complete"; oracle alpha
  notification_method enum is auto/osc9/bel only
  (osc777 in 52baeae source is drift; occx follows
  source and accepts it).
- Update prompt cannot appear on the alpha oracle:
  parse_version("0.164.0-alpha.9") fails, is_newer is
  None for any cached latest_version.
- Reduced motion Working line has no activity glyph
  and its elapsed stays 0s (no animation tick repaint).
- Resume picker: Tab cycles Filter/Status/Sort focus,
  Right selects All/Archived/Created; archived hint is
  "enter restore", empty archived "No sessions yet",
  search line "Search: <q>", no-results line
  "No results for your search".
- Config panel initial toggle state is the effective
  (project-over-user) value; toggling an overridden
  key saves the user value and shows the overridden
  notice with the effective row unchanged.
- Blockquote inner markdown renders recursively
  (list bullets, nested markers); nested list indent
  is 4 columns per level.

Root supply pending flips (integrator, outside tui;
tui supply side done and registered):
1. Wire tools-runtime request_user_input and MCP
   elicitation handlers to turn_context.request_user_input
   / request_elicitation; flips 7.
2. Exec/tool cells: root turn runner must emit exec
   and apply_patch cells and feed function_call_output
   back; flips 157 class and activity 146/147.
3. Explicit options supply still wins over tui
   derivation (warnings/resume/theme/skills/tooltip);
   session registry/thread switch + exit token usage
   + goal tokens remain root data.
Remaining true clusters: elicitation root wiring (7),
blossom/tooltip/phases (43,53,55,74-76,98,100), panic
(46), markdown copy table grid (78-80), activity/
usage (146,147,150), file-change approval (157),
config internal residuals (238,240,241), internal
routing (254,256,257,258,264,266).

## Fix round ten (2026-12-24, T7) PTY pass eleven

Only `occx/lib/tui/` touched; no commit/push/relay.
PTY acceptance vs oracle 0.164.0-alpha.9, isolated
homes ~/workspace/occx-scan-home/tui10/ (mock Responses
127.0.0.1:18720, fake env key, no real login; evidence/
oracle10*/occx10* text+esc frames, scenarios blossom10
(settled/click/mid/late/fade/done at 120x40, plus
animations=false homes), tip3turns (show_tooltips on),
leaderp/leaderoverlay/leaderunknown/leaderbracket,
tablemouse (drag alpha->beta across the grid), ctrlz,
main11/turn11 regression, exec10/planask11/
filechange11 root-supply probes). Selftest 206 checks
ok; dune build occx/lib/tui/codex_tui_selftest.exe and
occx/bin/main.exe pass with --build-dir
~/workspace/occx-scan-home/tui10/build.

Verdict changes: consistent 104 -> 115, version-drift
2, true-diff 26 -> 15, blocked-live 137 (total 269;
net -11 true-diff).
Flipped to consistent (11): 43 empty-state/turn tip
(settled blossom identical; completion tip after the
3rd turn at the oracle position agent -> "  └ Tip: ..."
-> blank -> Worked, dim prefix + bold Tip: + markdown
code spans; working tip 30s rule selftested), 53
blossom replay click (stage-bounded, no-modifier left
Down, empty composer; replay ink plain at full
opacity, dim settled/fade-end, 50ms frame interval;
settled and done frames byte-identical), 55 tooltip
pool + key placeholder (57 templates + 2 experimental
announcements transcribed 1:1, {key:context.action}
resolves via catalog primary labels, unbound tips
skipped, desktop-app preferred tip gated on
DISPLAY/WAYLAND + non-WSL; startup tip hidden in
fullscreen both sides; announcement cache is
network-prewarmed and stays empty offline), 74
blossom SDF morph, 75 studio lighting palette, 76
sequence fade timing (400ms fade in/out, 7.2s replay
spin from the settled pose), 78 markdown copy table
grid cell hit (padding hits resolve by grid column
boundaries), 79 table rectangle render (drag
alpha->beta highlight spans match oracle esc:
alpha 3..14, separator full grid, beta 2..14;
payload "|  |  | / |---|---| / | alpha | 1 | /
| beta | 22 |" selftested), 98 braille morph phases,
100 braille colour averaging (frame() averaging 1:1;
paint discards RGB at the unknown colour level like
the oracle, dim below 0.5 opacity), 254 input key
route overlay chord (ctrl-x leader: footer "^x then
· p presets · esc cancel", p opens presets, esc
cancels, unknown completions fall through typed in
the main view and are swallowed by overlays --
leaderoverlay frame identical to oracle).
No regressions: main11 startup/slash and turn11
frames identical (normalised clock/duration);
animations=false hides the blossom both sides.

Measured same but entry kept true-diff (partial /
root-supply, not flipped): 7 elicitation (tui supply
extended again: request_of_args_json parses the tool
arguments, answers_to_json/outcome_to_json serialize
the function_call_output; root tools runtime still
does not call request_user_input/request_elicitation,
planask11 turn completes without the form), 46 panic
(ctrl-z suspend now measured: restore, kill(0,
SIGTSTP), park for SIGCONT, blank normal screen then
repaint -- occx ctrlz frame blank like oracle; panic
frame itself still unmeasured), 80 markdown copy
table fragment merge (unwrapped grid done; wrapped
cell fragments across visual rows not merged),
146/147 activity group join/complete, 150 composer
usage hint gate (codex_usage_notice line builder +
composer_hints gate + options.usage_notice supply;
no rate-limit data offline to PTY-measure), 157
file-change approval (exec10: oracle commits "• Ran
echo hello-exec" cell, occx root emits none;
turn_context.emit_exec/emit_patch/emit_mcp_tool_call
supply added; filechange11 oracle also commits no
patch cell), 238/240/241 config rebuild/adopt/
guardian internal, 256/257/258/264/266 internal
routing residuals (startup cyber default, protected
modal, thread read errors, replay skip, request
resolution -- app-server/root data).

New findings registered this round:
- Replay opacity is observable in esc frames: settled
  and fade-end ink dim, mid-replay ink plain (unknown
  colour level, opacity >= 0.5); click-immediate
  capture is still dim during the 400ms fade-in.
- Startup tooltip is hidden in the fullscreen owned
  screen even with show_tooltips=true (oracle
  tip-home frame has no Tip line); the visible tip
  surface is the turn tip (completion every 3 starts,
  max 2; working after 30s).
- Oracle alpha tooltip pool differs from 52baeae
  (turn tip "You can resume a previous conversation
  by running codex resume" is not in the source
  pool); occx follows source, skew registered.
- Leader hint lists only "p presets" in the oracle
  (other leader defaults workspace/alpha-gated);
  ctrl-x [ falls through as typed text.
- Ctrl-Z in an orphaned process group: the stop
  signal is discarded, oracle blanks for ~2s
  (palette handoff + park) then repaints; occx parks
  2s for SIGCONT and matches the blank frame.
- Table drag highlight pads the first cell row one
  column past its last fragment and the separator
  row one column past the grid; occx matches the
  cell rows, separator trailing pad is one column
  short (plain line has no trailing space).

Root supply pending flips (integrator, outside tui;
tui supply side done and registered):
1. Wire tools-runtime request_user_input and MCP
   elicitation handlers to turn_context.request_user_input
   / request_elicitation (request_of_args_json +
   answers_to_json at the boundary); flips 7.
2. Exec/tool cells: root turn runner must call
   ctx.emit_exec/emit_patch (or emit_cell) and feed
   function_call_output back; flips 157 class and
   activity 146/147.
3. options.usage_notice rate-limit supply flips 150;
   explicit options supply still wins over tui
   derivation (warnings/resume/theme/skills/tooltip);
   session registry/thread switch + exit token usage
   + goal tokens remain root data.
Remaining true clusters: elicitation root wiring (7),
panic frame (46), markdown copy table fragment merge
(80), activity/usage (146,147,150), file-change
approval (157), config internal residuals
(238,240,241), internal routing (256,257,258,264,266).


## Fix round eleven — PTY pass twelve (2026-12-24)

Method: fresh scan home ~/workspace/occx-scan-home/tui11
(mock Responses on 127.0.0.1:18721, fake env key only;
oracle /opt/hatch-image/bin/codex --no-daemon
0.164.0-alpha.9 vs occx main.exe built with
--build-dir /tmp/occx-build-tui, a symlink to the scan
home build dir because /tmp is a 512M tmpfs and a full
dune build is ~800M; TMPDIR also pointed at the scan
home). Evidence: tui11/evidence/{oracle,occx}11-*.txt
(+ .esc.txt), normalised only for clock/Worked/age/
session id. Selftest 206 -> 210 checks ok.

Counts: consistent 115 -> 117, version-drift 2,
true-diff 15 -> 13, blocked-live 137 (total 269).
Convergence (true-diff): pass11 15 -> pass12 13.

Flips to consistent:
- 80 markdown copy table fragment merge. Root cause
  was render, not copy: occx tables did not shrink or
  wrap at narrow width (truncation ellipsis). Transcribed
  markdown_render.rs column metrics/kind classification/
  preferred floors/priority shrink/wrap_cell/alignment
  (TABLE_COLUMN_GAP=2, TABLE_CELL_PADDING=1) into
  codex_markdown; selection surface now treats all
  visual rows between separator rows as one table row
  and merges wrapped fragments with a single space
  (markdown_copy/table.rs). wrapped40 press/drag/rel/
  copy plain frames identical to oracle (40-col table:
  Name 5 + Description 27 content widths, 3 visual
  rows); selection footer candidates now follow
  transcript_view/footer.rs first-fitting rule
  (40 cols: "enter copy & follow · esc clear").
  Highlight clamp: separator highlight no longer pads
  past the terminal width (41-col line wrapped and
  duplicated the beta row); copy toast replaces the
  transcript trailing blank instead of shifting it.
  Residual esc-only: table header style starts at the
  indent in oracle, separator highlight is dim+reverse
  in oracle vs reverse-only in occx, footer key spans
  bold-only in occx. Records (key-value) fallback for
  extreme token-heavy tables not transcribed; pipe
  fallback only.
- 46 panic / restore paths. External SIGTERM/SIGABRT/
  SIGINT frames and exit codes (143/134/130) are
  near-verbatim identical: neither side restores the
  terminal on signal death, shell output lands on the
  alt-screen residue. Ctrl-C exit and ctrl-Z suspend
  measured identical in earlier rounds; internal exn
  panic path restores before printing (tui.rs
  set_panic_hook order transcribed in
  codex_session_entry). Caveat: an oracle panic frame
  itself still cannot be induced live; flip rests on
  signal/ctrl-c/ctrl-z measurement plus transcribed
  restore order.

Measured same / improved but kept true-diff:
- 7 elicitation: planask12 form frame, answered cell
  and answers JSON shape all match occx supply; occx
  turn still completes without the form because root
  run_turn discards tool calls (on_tool_call noop) and
  never calls request_user_input/request_elicitation.
- 146/147/157 exec/tool cells: exploration grouping
  transcribed (exec_cell model/render: Read/List/Search
  parsed commands group into "• Explored" + connector
  rows + "+ Show details", label indexed-75, " in "
  dim); emit_exec merges exploring commands into a
  trailing Exec_group; exec output connector corrected
  to " └ " for tool exec too; transcript lead-blank
  rules fixed (activity -> agent has no extra blank).
  Crafted-rollout resume replay now reconstructs exec/
  exploration/patch/MCP/web-search cells, plan mode and
  model+effort label (execresume/askresume/explore/
  explore1b sel frames identical). Live cells still
  need root emit_* + function_call_output feedback.
- 150 usage hint: UsageNoticeState transcribed
  (sparse rolling retain, threshold 75 / Plus-Team 5h
  50, credits suppression, spend-vs-rolling max with
  spend winning ties, turn-only flag), reset timestamp
  gains the "on D Mon" form, notice line paints
  warning colour RGB(196,167,103), bold at >=90% used.
  Kept true-diff: no root rate-limit supply, and the
  alpha oracle does not apply provider usage_url data
  (see findings).
- 241 guardian overridden: permission_state derivation
  from config (approval_policy/sandbox_mode/
  default_permissions/approvals_reviewer/
  features.guardian_approval) drives the /permissions
  picker: guardian_approval=false hides the Approve
  for me row (guardian enter frame identical),
  default_permissions=:read-only marks Read Only
  current (permro enter identical), never +
  danger-full-access marks Full Access current and
  paints "permissions: YOLO mode" under the header
  (permnever enter identical). /status Permissions row
  still differs: status_lines is root supply.
- 257 protected modal: keys typed immediately at
  startup land in the composer on both sides
  (earlybird frame identical); protected-modal discard
  route itself not exercised, kept.
- 258 thread read errors: crafted rollout with a
  broken JSON line resumes identically both sides
  (corrupt sel identical); missing-ordinal error route
  seen on oracle earlier, occx error frame unmeasured.
- 264 replay skip: developer/system/reasoning/
  environment_context/event-reasoning items inserted
  into a rollout are skipped by both sides (skip sel
  identical, no leaked text).
- 238 config rebuild: broken config.toml makes the
  oracle exit 1 with a config parse error before the
  TUI; occx checks stdin-is-a-terminal first (root/cli
  load order), PTY frames blank both sides. Kept.
- 240/256/266: attached-server inherited config,
  cyber-model startup default (specialty comes from
  the model catalog, root/app-server), colliding
  request resolution: no tui-side surface reached,
  kept as root supply.
- Blossom/tooltip regression: blossom12 done frame
  identical (mid frame differs only by animation
  phase at capture time); tip12 e1/e2 identical, e3
  differs by one transcript scroll-anchor line at the
  top after the third turn (registered residual).
- main12 startup/typed/slash/esc and turn12 frames
  identical; esc with a non-empty draft no longer arms
  the backtrack hint (main12 esc frame fixed).

New findings registered this round:
- Alpha oracle provider usage_url: turn triggers
  GET /usage without Authorization (env_key not sent),
  monthly-spend/rate-limit payload is not applied
  (no composer notice, /status Limits still
  unavailable). Source 52baeae expects authenticated
  account/rateLimits/read data. Registered as alpha
  drift; occx deliberately does not fetch usage_url,
  so frames match the oracle.
- guardian_approval is Stable/default-true and absent
  from /experimental; its observable surface is the
  /permissions picker row and approvals_reviewer.
- Oracle alpha answers function_call apply_patch with
  "unsupported call: apply_patch"; neither side commits
  a patch cell for it (filechange12 frames identical).
- Crafted rollouts need per-line ordinal and
  item_completed items for replay; oracle resume
  appends to the resumed rollout file (re-seed before
  re-measuring); spaced JSON must be tolerated by the
  replay scanner (fixed).
- Resume replay previously dropped exec cells, plan
  mode and reasoning effort entirely; now reconstructed
  tui-side from the rollout.

Root supply pending flips (integrator, outside tui;
tui supply side done and registered):
1. Wire tools-runtime request_user_input and MCP
   elicitation handlers to turn_context.request_user_input
   / request_elicitation (request_of_args_json +
   answers_to_json/outcome_to_json boundary); flips 7.
2. Root turn runner must call ctx.emit_exec/emit_patch/
   emit_mcp_tool_call (or emit_cell) and feed
   function_call_output back; flips 157 and live
   146/147.
3. options.usage_notice / UsageNoticeState snapshot
   supply (rolling windows, credits, monthly spend,
   plan) flips 150; explicit options supply still wins
   over tui derivation.
4. status_lines Permissions row should use the same
   permission_state derivation (profile + reviewer
   labels); session registry/thread switch, exit token
   usage, goal tokens, model-catalog cyber specialty
   remain root data (240/256/266).
Remaining true clusters: elicitation root wiring (7),
activity/usage (146,147,150), file-change approval
(157), config internal residuals (238,240,241),
internal routing (256,257,258,264,266).


## Fix round twelve — PTY pass thirteen (2026-12-24)

Method: fresh scan home ~/workspace/occx-scan-home/tui12
(mock Responses on 127.0.0.1:18722, fake env key only;
oracle /opt/hatch-image/bin/codex --no-daemon
0.164.0-alpha.9 vs occx main.exe, build dir
tui12/build). Evidence tui12/evidence/{oracle,occx}12-*
(+ .esc.txt), normalised only for clock/Worked.
Selftest 210 -> 212 checks ok. One main build failed
mid-round on another track's appserver WIP type error
(codex_transport.ml); retry after that track moved
built clean. tui true-diff stays 13 (no flips: every
remaining entry is root-consumption), supply density
down on 7/146/147/157 and picker/blossom/tooltip
residuals closed tui-side.

Exec/tool cells (146/147/157 supply):
- Tool exec preview is the LAST 3 output lines plus
  "    + N line(s) (^t to expand)" (oracle seq 1 20:
  18/19/20 + 17 lines; seq 1 4: + 1 line singular;
  empty: "(no output)"). occx previously head/tail 5.
  preview_output in codex_exec_cell, DETAIL_PREVIEW=3.
- Failed tool exec header "• Exited (status N) <cmd>",
  bullet bold with no fg (esc frame); success bullet
  green+bold unchanged. Title parser handles the
  multi-word Exited title before bash highlighting.
- User shell (!seq 1 60 at 80x60): 24 head + "    …
  +11 lines (^t to view transcript)" + 25 tail = 50
  rows, then "    + Show details". truncate_output
  now keeps the ellipsis row inside the budget
  (head (max-1)/2, tail rest) with the transcript
  hint; render appends Show details when truncated.
  shelltall-wait plain frame identical to oracle.
  Esc residual: bash highlight colours bare numbers
  (occx number orange vs oracle teal args) and output
  dim span splitting differs in tmux esc capture.
- Live cells still need root emit_* +
  function_call_output feedback; kept true-diff.

Elicitation (7 supply):
- Enter on "None of the above" opens the notes editor
  instead of submitting; Tab opens it from any row.
  Editor frame: blank, "  › Add notes" placeholder
  (typed text replaces it), blank, "  tab or esc to
  clear notes | enter to submit answer/all"; no esc
  line while editing (oracle planask13/planasknotes).
- Esc/Tab inside the editor clear notes (not turn
  interrupt); printable keys incl. j/k type into
  notes/free text (j/k navigation suppressed there).
- Notes encode as "user_note: <text>" answer entries;
  answered cell renders "    answer: <label>" plus a
  separate "    note: <text>" line (oracle: Red /
  note: hello), "(unanswered)" suffix on missing
  answers, secret answers masked. Typing letters on
  option rows is ignored both sides; esc on the form
  interrupts with the ■ cell (oracle planaskesc).
- Root wiring still missing (run_turn discards tool
  calls); kept true-diff, supply now frame-exact.

Picker / blossom / tooltip residuals:
- /model, /permissions (enter/down), /theme (enter)
  plain frames identical. Theme filter no-match row
  is bare dim+italic "no matches" at column 0 (was
  "  No themes match"); tfilter frame now identical.
- Mentions panel: results area fixed at 9 rows so the
  panel covers the header cwd row; file rows render
  "› README.md  ./<pad>File" (parent dir, kind column
  at width-6); typed query row dim. mention13
  at/typed/wait/esc plain frames identical. Oracle
  shows "  loading..." while file search is in flight
  (slash13 mention after C-u, which also left "/ @READ"
  in the oracle composer); occx answers synchronously
  from root candidates — registered residual.
- Blossom: click/esc/done frames identical; esc on a
  fresh session no longer arms the backtrack hint
  (arm requires a previous user cell).
- Tooltip/scroll anchor (tip13 e3/e4): oracle top row
  is the first user message with its agent line
  compressed out (inline scrollback insertion), occx
  tail-window shows a blank then Worked. Registered
  residual, unchanged; not a tail-window off-by-one.
- Slash filter ("/ mod" + /model row) identical.

New findings registered:
- Alpha exec preview wording is "(^t to expand)" for
  tool cells but "(^t to view transcript)" for the
  user-shell middle ellipsis; source 52baeae uses
  transcript_hint in both places (drift noted).
- Answered-cell note is a separate line and the wire
  encoding is the user_note: prefix, not a second
  plain answer value.

Root supply pending flips (unchanged): elicitation
callback wiring (7), emit_exec/emit_patch/
emit_mcp_tool_call + function_call_output (157, live
146/147), usage_notice snapshot (150), status_lines
Permissions, session registry/thread switch, exit
token usage, goal tokens, cyber specialty
(238/240/241/256/257/258/264/266 root surfaces).
Remaining true clusters unchanged: elicitation root
wiring (7), activity/usage (146,147,150), file-change
approval (157), config internal residuals
(238,240,241), internal routing (256,257,258,264,266).

## Fix round thirteen — PTY pass fourteen (2026-12-24)

Method: fresh scan home ~/workspace/occx-scan-home/tui13
(mock Responses on 127.0.0.1:18723, fake env key only;
oracle /opt/hatch-image/bin/codex --no-daemon
0.164.0-alpha.9 vs occx main.exe, build dir tui13/build,
TMPDIR pointed at the scan home because /tmp was full
and the oracle sandbox died registering /tmp/.git).
Evidence tui13/evidence/{oracle,occx}13-* (+ .esc.txt),
normalised only for clock/Worked/session id/duration.
Scenarios: pick14/perm14/theme14/exp14/keymap14/
resume14/ask14/ask14b/exec14/shell14/blossom14/tip14
plus model14/model14s/model14more2/perm14full/
perm14full2/perm14ro. Selftest full run + consistent
regression recheck below (user rule: no silent
consistent -> true-diff regression).

Counts: consistent 117, version-drift 2, true-diff 13,
blocked-live 137 (total 269). No flips: every remaining
true entry is still root consumption. Regressions
(consistent -> true-diff): 0. Supply density down on
7 (elicitation keys), 241 (permission session state),
picker/blossom/tooltip residuals.

Picker fixes (new findings, fixed tui-side):
- /model select previously closed with "Model set to X";
  oracle opens Select Reasoning Level for <model>
  (Low (default)/Medium/High/Extra high/More
  reasoning...), enter = default (persists config model
  + model_reasoning_effort, notice "Model changed to
  <id> <effort>", footer/status updated), s = session
  only ("... for this session only", no config write),
  esc back to the model list. More reasoning... opens
  Advanced Reasoning (warning subtitle; Max hint
  "enter default", Ultra hint "enter apply"); the More
  row hint is "enter select". (current) markers from
  config model/effort. Nested picker back stack added.
- /permissions Full Access opens the indented
  "Enable full access?" confirmation (Yes, continue
  anyway / Cancel; Cancel/esc return to presets).
  Preset choice is session state: /status Permissions
  becomes Workspace (Approve for me) / Read Only (Ask
  for approval) / Full Access, and the picker current
  marker follows the session choice. Config unchanged,
  matching oracle.
- /experimental esc is save/close: toggled features now
  persist on esc as well as enter (oracle exp14 wrote
  login_shell_package_path on esc).
- /resume footer: "^a archive" only when a row exists;
  esc label is "clear" with a non-empty search, else
  "exit" (oracle resume14 0/0 frames).
- /model picker typing is ignored (no filter), keymap
  counts stay 165/8 vs oracle alpha 154/6 (registered
  version drift, unchanged, not a regression).

Elicitation supply (7, kept true-diff root wiring):
- Option navigation wraps (k from Red -> None of the
  above, j wraps back); h/l and left/right and
  ctrl-p/n/page keys move between questions with wrap
  (Left on Q1 -> Q2); per-question drafts (selection,
  notes, free text) restore on return.
- Space commits the answer in place (unanswered count
  drops, form stays); backspace clears selection +
  answer (marker gone, hint collapses to "enter to
  submit answer | left/right to navigate questions |
  esc to interrupt"); digit keys select and advance.
- Root wiring still missing (run_turn discards tool
  calls); supply now matches ask14/ask14b oracle frames
  at the state-machine level (selftest).

Exec cells / shell (146/147/157 kept true-diff):
- shell14 user-shell cells identical for seq/false;
  stderr line dropped by occx ("echo out; echo err >&2"
  shows only out) — run_shell callback is root-supplied,
  registered for root: merge stderr into output.
- exec14 oracle transcript (ctrl-t) shows raw output
  tail + check + duration; esc from detailed transcript
  lands in Browsing footer, not the composer. Live
  cells still need root emit_* + function_call_output;
  transcript browsing after esc registered residual.
- Scroll-anchor extra header line on shell14 enter3
  remains the registered tooltip/scroll residual.

Blossom / tooltip:
- Blossom was still eligible after a turn (occx showed
  the stage at 120x40 after "say hi", oracle blank);
  non-startup transcript content now dismisses it on
  every paint (empty_state_policy.rs), covering turn
  cells that bypass commit_cell.
- Wheel-up on a transcript that fits no longer enters
  the scrolled state (no Back-to-bottom pill / enter-esc
  latest footer; oracle tip14 wheelup identical target).
  PageUp/PageDown/wheel-down frames were identical.

New findings registered:
- Reasoning picker hint is per-row (default/apply/
  select); Advanced Reasoning is a third picker level.
- Full Access confirmation is an indented modal picker;
  permission preset choice is session-only state that
  /status and the picker marker reflect.
- Elicitation space/backspace/digit/h-l semantics and
  cleared-selection hint shape (above).
- User-shell stderr merge is root run_shell supply;
  detailed-transcript esc -> Browsing residual.

Root supply pending flips (unchanged): elicitation
callback wiring (7), emit_exec/emit_patch/
emit_mcp_tool_call + function_call_output (157, live
146/147), usage_notice snapshot (150), run_shell
stderr merge, session registry/thread switch, exit
token usage, goal tokens, cyber specialty
(238/240/256/257/258/264/266 root surfaces; 241
status Permissions now tui-side session state, entry
kept for the remaining config-internal residual).
Remaining true clusters unchanged: elicitation root
wiring (7), activity/usage (146,147,150), file-change
approval (157), config internal residuals
(238,240,241), internal routing (256,257,258,264,266).

Pass-fourteen verification addendum: selftest full run
216 checks ok (212 + 4 new). PTY recheck used the
selftest --pty-harness mode (local callbacks) because
the root main.exe link OOM-killed repeatedly under
parallel-track memory pressure; harness frames:
pick14/model14/model14s/model14more2/perm14/
perm14full2/perm14ro/theme14/exp14/resume14/
blossom14/tip14/shell14 identical to oracle except
harness supply rows (status provider/session) and
config-state footer labels. exp14 esc persisted
login_shell_package_path=true; model14 enter persisted
model=gpt-6.1-sol + effort=medium, model14s s wrote
nothing. Consistent regression recheck vs pass-thirteen
oracle frames: pick13 13/13, mention13 6/6, blossom13
6/6 frames identical; slash13 diffs are the registered
oracle loading.../C-u timing residual, not a
regression. Regressions consistent -> true-diff: 0.

## Fix round fourteen — PTY pass fifteen (2026-12-24)

Method (lion scan techniques applied): frozen list =
the 13 pass-fourteen true entries, clustered by root
before fixing: A elicitation callback (7), B exec/tool
cell feed (146,147,157), C session registry / usage /
config-internal root supply (150,238,240,241,256,257,
258,264,266). One root at a time, contract first:
single entry module codex_root_supply with all
consumers listed in its header (bin/main run_turn,
tools runtime host hooks, MCP elicitation handler,
Session.run options). Failing case pinned before the
fix as a selftest check (fake turn_context capturing
emit/elicitation/registry); post-freeze findings are
registered for the next pass, not fixed here.
Fresh scan home ~/workspace/occx-scan-home/tui14
(mock Responses 127.0.0.1:18724, fake env key only;
oracle --no-daemon 0.164.0-alpha.9 vs occx selftest
--pty-harness, now prompt-sensitive through the same
root-supply adapters the integrator adopts).
Evidence tui14/evidence/{oracle,occx}14-* (+.esc.txt),
normalised only clock/Worked/session id/duration/
warning count. Scenarios ask15/exec15(b)/failexec15(b)/
emptyexec15(b)/filechange15(b)/shell15/resume15/new15
plus consistent-regression pick14/perm14full2/
blossom14/tip14/resume14/model14.

Counts: consistent 117, version-drift 2, true-diff 13,
blocked-live 137 (total 269). No flips: every
remaining true entry is still root consumption; the
tui-side supply density is now a one-call adapter per
consumer (below). Regressions consistent -> true-diff:
0 (regression frames below). Drift check: keymap
165/8 vs oracle alpha 154/6 remains the registered
version drift (oracle alpha older than 52baeae source;
occx follows source, not a copied-old-version bug);
no new drift candidate this pass.

Root supply contract (codex_root_supply, new):
- on_command ctx: tools-runtime observation hook
  (command, aggregated_output, exit_code option) ->
  emit_exec, stripping "Process exited with code N" /
  "Output:" framing, exit code recovered from framing
  when the hook passes None. Consumers: root
  on_command (currently discarding in bin/main).
- create_tool_feed / note_tool_call / note_tool_output:
  call/output pairing by call_id for apply_patch
  (Edited <file> per Add/Update/Delete), update_plan
  (Plan_update cell), web_search, MCP namespace tools
  (text content extracted from the JSON envelope);
  exec/write_stdin/request_user_input deliberately not
  re-emitted (exec via on_command, elicitation answered
  cell via the blocking loop) so no double cells.
  Consumers: root on_tool_call + run_tool wrapper.
- request_user_input_arguments ctx ~arguments:
  tool-arguments JSON -> form -> answers JSON
  function_call_output; esc = Error
  "request_user_input cancelled". Legacy missing
  isBlocking now defaults true (request_user_input.rs
  unwrap_or(true); was false tui-side, fixed + pinned).
  Consumer: tools runtime request_user_input host hook
  (currently a raw terminal prompt).
- elicitation_request_of_schema / elicitation_outcome_
  json: MCP requestedSchema -> fields (string text,
  boolean True/False select, legacy enum/enumNames,
  required list, format=password secret; message-only
  schema = Allow/Deny/Cancel approval form, per
  mcp_server_elicitation.rs parse_field) -> accept
  content / decline / cancel JSON. Consumer: MCP
  elicitation handler.
- approve_exec / approve_patch / approve_mcp ctx:
  hybrid overlay routing with prefix amendment option;
  decision_accepted for the root permission session.
- apply_session_registry options ~current_id ~entries
  ~usage: registry snapshot -> resume_sessions +
  session_id + usage_notice + Token-usage status row
  refresh (root status_lines are static at startup;
  oracle ask15/resume15 status shows 30/15 total after
  turns). Thread switch remains a run_slash report
  (resume <id>/new/fork/archive/delete/rename); tui
  replays the rollout locally when unhandled, root
  only moves its thread pointer (Slash_done [] keeps
  local replay; Slash_unhandled takes over painting).

PTY evidence (pass fifteen):
- ask15: oracle form Question 1/2 -> 2/2 (1
  unanswered) -> "Questions 2/2 answered / answer: Red
  / answer: Small" -> "Got your answer, thanks.";
  occx harness through request_user_input_arguments
  renders the same form/answered cell (first-run
  guidance scroll + status reasoning label are harness
  supply rows, not form diffs).
- exec15b enter frame IDENTICAL normalised (Ran echo
  hello-exec / └ hello-exec / Got your answer);
  emptyexec15b enter/startup/typed IDENTICAL (Ran true
  / └ (no output)); failexec15b identical except
  output order: oracle err-line before out-line
  (sandbox stderr aggregation order, root exec supply,
  registered), occx harness merged order out/err.
- shell15: You ran echo out; echo err >&2 with both
  lines (stderr merged, root run_shell already 2>&1);
  seq 1 20 user-shell output untruncated both sides
  (esc2 tails identical); tool exec truncation is the
  exec-cell path, not user shell.
- filechange15b: oracle frame blank below the prompt
  for 25s+ (apply_patch approval/sandbox stall under
  parallel-track load; hello.txt not created) --
  timing-blocked oracle capture, not a new diff; occx
  Edited hello.txt cell via the tool feed matches the
  registered patch-cell shape. Re-capture next pass.
- resume15/new15 oracle: "'/resume' is disabled while
  a task is in progress." / "'/new' is disabled while
  a task is in progress." (slow mock turn still
  running at slash time); occx harness turn completes
  instantly so the picker/worktree prompt opens.
  Timing, registered; disabled-while-task wording is
  the supply-side behaviour to keep.

New findings registered for next pass (post-freeze,
not fixed here):
- ctrl-t detailed transcript: oracle exec15b ctrlt
  shows "$ echo hello-exec / hello-exec / ✓ • <dur>"
  and esc lands in Browsing footer; occx ctrlt keeps
  the Ran cell and esc returns to shortcuts footer
  (same residual family as pass fourteen).
- failexec stderr-before-stdout aggregation order is
  root exec supply.
- filechange oracle capture stall (above).

Three numbers (lion report): new findings 3
(severity: 1 medium ctrlt/Browsing residual family,
2 low timing/aggregation); source: 0 new coverage
surface, 3 recurrence/known-family (ctrlt residual
recurs from pass 14, aggregation + stall are root-
supply timing); same-root recurrence: root-consumption
cluster recurs for the 14th fix round (13 entries,
3 roots), tui-side supply now complete per consumer.

Root supply pending flips (unchanged list, wiring now
one call each): elicitation host hook (7), on_command
+ tool feed (146,147,157), registry/usage snapshot
(150), config-internal + routing surfaces
(238,240,241,256,257,258,264,266). ococ overlap:
root-supply feed shape copies ococ mini tool-event
pattern; registered only, no replacement.

Pass-fifteen verification addendum: selftest full run
217 checks ok (216 + 1 root-supply contract check).
Consistent regression recheck (oracle vs occx harness,
normalised): pick14 8/8, tip14 7/7 identical;
perm14full2 7/8, model14 6/8 (status senter diffs are
the harness supply rows: Model provider row + scroll
offset); blossom14 8/9 (typed frame timing);
resume14 3/5 (oracle rows are its accumulated scan
sessions, occx harness registry empty -- the session
registry root supply itself). Regressions consistent
-> true-diff: 0; no frame that was identical in pass
fourteen diverged.

## Fix round fifteen — PTY pass sixteen (2026-12-24)

Method (lion): frozen list = the 13 pass-fifteen true
entries (7,146,147,150,157,238,240,241,256,257,258,
264,266), clustered A elicitation callback (7),
B exec/tool cell feed (146,147,157), C registry/usage/
config-internal root supply (rest). Post-freeze
recurrence family from pass fifteen (ctrl-t detailed
transcript + Browsing esc, cluster B) pinned first as
PTY failing frames (oracle vs occx exec16/browse16 in
fresh scan home ~/workspace/occx-scan-home/tui15, mock
Responses 127.0.0.1:18725, fake env key only; oracle
--no-daemon 0.164.0-alpha.9 vs occx selftest
--pty-harness through the root-supply adapters), then
fixed one root at a time. Acceptance scenarios:
exec16/browse16/shell16/longexec16/failexec16/ask16/
filechange16/model16/permfull16 plus consistent
regression pick14/blossom14. Normalised only clock/
Worked/duration/model-label supply rows.

Counts: consistent 117, version-drift 2, true-diff 13,
blocked-live 137 (total 269). No flips: every remaining
true entry is still root consumption; do not flip
before root wiring. Regressions consistent ->
true-diff: 0 (pick14/blossom14 diffs vs pass fifteen
are the reasoning-selection fix below, fresh-home
guidance rows, and clock).

Detailed transcript / Browsing (pass-15 residual,
closed tui-side):
- State machine pinned by oracle frames: ctrl-t toggles
  detailed presentation; esc in detailed enters
  Browsing in the non-detailed presentation; esc in
  Browsing restores the origin presentation (detailed
  when entered from ctrl-t, normal for esc-esc), even
  if ctrl-t toggled details inside Browsing (browse16:
  Browsing + ctrl-t shows detailed cells with Browsing
  footer, esc exits to normal). session.
  browsing_origin_detailed (app_backtrack/browsing.rs
  BrowsingOrigin); detailed = app.overlay Transcript.
- Detailed exec/user-shell cells (exec_cell/
  transcript.rs): "$ <cmd>" magenta $, full
  untruncated output (trailing newline row dropped),
  result line when duration known or exit non-zero:
  green bold check / red bold cross "(code)", dim
  " • <duration>" (utils/elapsed format_duration:
  707ms / 2.14s / 1m 05s). Other cells keep display
  lines; warning cells show in place (existing overlay
  hide_warnings gate). render_cell_detailed in
  codex_history_render; codex_render routes overlay
  Transcript to it.
- Duration supply: Exec/User_shell cells gain
  duration_ms; user-shell duration measured tui-side
  around run_shell; tool exec duration is root supply
  via Codex_root_supply.on_command ?duration_ms ->
  turn_context.emit_exec ~duration_ms:int option
  (required label; no root consumers yet, signature
  for the integrator). Without duration a successful
  exec shows no result line, matching upstream.
- PTY: exec16 ctrlt/tesc/esc2/ctrlt2, browse16
  ctrlt/tesc, shell16 ctrlt (identical modulo duration/
  model label), longexec16/failexec16 ctrlt detailed
  lines match oracle (scroll offset differs by warning
  supply rows above). Selftest +1 check (218 total)
  pinning detailed lines + duration format.

Model picker / Full Access acceptance:
- New finding, fixed: reasoning picker initial
  selection is the current effort row when the model
  is current (oracle model16: Medium (current)
  selected, enter keeps medium); occx selected Low
  (default) and enter persisted low. Advanced
  Reasoning same rule for max/ultra. Non-current
  model keeps the default row. model16 msel/rsel now
  match oracle modulo fresh-home guidance rows;
  permfull16 confirmation/yes/status match modulo
  guidance + model/session supply rows (status
  Permissions Full Access both sides).

Elicitation / exec root supply acceptance:
- ask16 form/answered cell match oracle through
  request_user_input_arguments modulo guidance/
  plan-model notice supply rows. Entry 7 stays
  true-diff until the tools host hook is wired.
- filechange16 oracle: turn completes with no Edited
  cell and no file created (silent apply_patch no-op
  in this scan env; workdir not oracle-writable).
  Recurrence of the pass-15 filechange capture
  problem in a new shape; occx Edited cell via tool
  feed unchanged. Registered, not a tui diff.

New findings registered (3): reasoning initial
selection (new picker-acceptance surface, fixed
above); filechange silent no-cell (recurrence,
root/sandbox supply); oracle code-mode-host startup
warning vs occx model-metadata warning in detailed
frames (environment supply rows, recurrence family).
Source: 1 new coverage surface, 2 recurrence/known
family. Same-root recurrence: root-consumption
cluster recurs for the 15th fix round (13 entries,
3 roots).

Root supply pending flips (unchanged): elicitation
host hook (7), on_command ?duration_ms + tool feed
(146,147,157), registry/usage snapshot (150),
config-internal + routing surfaces (238,240,241,256,
257,258,264,266). ococ overlap: detailed exec lines
<-> lib/mini.ml tool entry rendering; registered
only, no replacement.
