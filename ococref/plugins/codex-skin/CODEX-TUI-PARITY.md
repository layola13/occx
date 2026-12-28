# Codex TUI parity — item-by-item vs codex-rs/tui

Renderer: `frontend.ml` (the plugin's own TUI process; the host
only forwards state snapshots and paints returned lines).
Reference: openai/codex `codex-rs/tui/src/` (read-only checkout).

| Item | Codex (evidence) | Before (descriptor) | Now |
|---|---|---|---|
| Gutter | 2 cols everywhere (`ui_consts.rs:10-11`) | prefixes only | 2-col gutter all cells/composer |
| Header | blank, `  >_ OpenAI Codex (vX)`, dir 5-space dim, no border/model (`history_cell/session.rs:381-405`) | `>_ Muse` + model/agent line | exact; home-relative dir |
| Getting started | dim line + /init /status /permissions /model /review (`session.rs:238-270`) | missing | exact list |
| User cell | `› ` bold dim, filled block, blank rows above/below (`messages.rs:240-285`) | `› ` plain | filled block + blank rows |
| Assistant | `• ` dim, continuations 2 spaces (`messages.rs:539-560`) | same prefix | exact + blank separator |
| Reasoning | `• ` dim, whole cell dim+italic (`messages.rs:404-435`) | prefix only | dim+italic |
| Error | `■ `, continuations column 0, all red (`notices.rs:368-376`) | `■ ` + indent | exact |
| Tool/exec | bullet green/red bold, `  └ ` output dim, `… +n lines (ctrl+t…)` (`exec_cell/render.rs:517-646`) | `• ` plain | green bullet, └ output, truncation hint, ctrl+t expands |
| Composer | frameless filled, blank rows, `›` col 0 first row, text col 2, placeholder `Ask Codex to do anything` dim (`chat_composer.rs:4897-4965`) | `› ` + placeholder | exact; shell `!` light-red; multiline wrap, 6-row window |
| Footer | 1 row, 2-col margins, left hints / right statusline (`footer.rs:659-720`) | `? for shortcuts · /opencode to exit` | `? for shortcuts` / `tab to queue message` / `esc to interrupt` / `ctrl+c again to quit`; right `model · ~/dir` cyan/green |
| Working | `• Working (12s • esc to interrupt)`, parens dim, bullet blink 600ms (`status_indicator_widget.rs:315-410`, `motion.rs:105-116`) | static label, no elapsed | elapsed timer + blink + dim parens |
| Accent | dark `#63A8F8` (`style.rs:22-31`) | `#3b82f6` | `#63A8F8` |
| Shortcuts overlay | `?` overlay, `Keyboard shortcuts` (`shortcut_overlay.rs:236-333`) | missing | ctrl+p overlay (host owns `?` typing) |
| Keys | Enter steer, Tab queue, Esc interrupt, Ctrl+T transcript (`keymap.rs:2062-2145`) | host defaults | Enter/Tab/Esc via host engine semantics; ctrl+t transcript in renderer |

Parity round 2 (codexparity2) closed the former gap list:

| Item | Codex (evidence) | Now |
|---|---|---|
| Header shimmer | summary shimmer 600ms delay, 1s sweep/4s, fade 0.1s, reveal 0.74s, soft edge 2 (`summary_shimmer.rs:22-82`) | exact formula on working header; non-truecolor = dim |
| Reasoning working header | title extraction + 3.5s sampling, handoff fade/reveal (`status_indicator_widget.rs:52,146-195`, `header.rs`) | sampled title replaces Working; immediate when no palette |
| Exec continuations | `  │ ` rows capped 2 + `… +N lines`, output 3-row preview + `+N lines (⌃t…)` (`exec_cell/render.rs:562-620`) | exact; Ran/Running titles, green bullet |
| Exploring | adjacent Read/Search/List aggregate, `• Explored`, merged reads (`exec_cell/render.rs:372-507`) | exact aggregation in settled/live batches |
| Plan cell | `• Updated Plan`, ✔ crossed/dim, □ accent in-progress, □ dim pending (`history_cell/plans.rs:272-340`) | exact from todowrite detail |
| Approval cell | `✔ You approved codex to run {cmd} this time` (`history_cell/approvals.rs`) | rendered from host approval snapshot |
| Patch cell | `• Edited {path} (+N -M)`, diff rows with tint bg (`diff_render.rs:435-505`) | exact header/counts/rows (10-row preview) |
| Pending preview | steer/queued sections, `↳` entries, 3-line cap, edit hint (`pending_input_preview.rs:89-186`) | exact sections from pendingTexts snapshot |
| Context left | 12k baseline formula, `{p}% context left` (`token_usage.rs:54-68`, `footer.rs:950-968`) | exact formula in statusline |
| Ansi downgrade | Ansi256 = xterm 16..255 CIE76 nearest; Ansi16 = named/reset (`terminal_palette.rs:17-47`) | exact quantization; named-color fallback |
| Transcript pager | ctrl+t overlay `/ T R A N S C R I P T /`, body h-5, status+hints, ↑/↓/pgup/pgdn/home/end/q (`pager_overlay/transcript.rs:111-186`) | modal pager via generic host modal keys |

Parity round 3 (plugindeep-codex) closed the nine items above:

| Item | Codex (evidence) | Now |
|---|---|---|
| Bash syntax highlight | `highlight_bash_to_lines`, 256-byte token guardrail (`render/highlight.rs:763-787`), exec head + continuations (`exec_cell/render.rs:543-585`) | tokenizer: keywords/builtins, strings, `$var`/`${}`/`$()`, comments, numbers, flags, operators, command word accent; same guardrail; failed exec bullet red |
| Patch syntax highlight | per-extension `highlight_code_prefix`, hunk-block state (`diff_render.rs:483-505,627-660`) | per-extension tokenizer (keywords/strings/comments/numbers/types/calls) on add/delete tint rows |
| Exploring exit suffix | ` (exit N)` on last row, search exit 1 dim, nonzero breaks Read merge (`exec_cell/render.rs:393-488`) | exact, from generic `_metadata.exit` in tool detail |
| Plan proposed-block markdown | `• Proposed Plan`, markdown at width-4 on plan fill, `(empty)` (`history_cell/plans.rs:143-186`, `style.rs:340-345`) | `<proposed_plan>` block + plan-tool markdown field: headings, bold/italic/code/links, lists, tables, fences, blockquote on shaded fill; plan explanation as dim-italic note |
| Approval history persistence | decision cells ✔/✗ once/always/reject, snippet first line + ` ...`, 80 graphemes (`history_cell/approvals.rs:40-260`) | host records decisions (`Mini_live.permission_decisions`), snapshot `approvalDecisions`; renderer settles each decision once into scrollback (queued while pager open, replayed on reset) |
| Patch hunk ⋮ rows | spacer = gutter-width blanks + dim `⋮` between hunks (`diff_render.rs:608-625`) | exact; real old/new line numbers from `@@` headers, multi-file header/`└` rows, Added/Deleted verbs, apply_patch envelope sections |
| Pager search/select/copy | F3 find, `Find: ` footer, ctrl+p older/ctrl+n newer, enter accept, esc cancel (`transcript_view/search_footer.rs`, `keymap.rs:2100`); ctrl+space select (`keymap.rs:3239`), v/space/V mark, y copy, enter copy & latest (`transcript_view/footer.rs:142-148`) | `/`+F3 find with match count/highlight/jump, ctrl+space line selection with mark range, y/ctrl+c/enter copy via generic host `copy:` clipboard hook (OSC 52 + host tools), `Copied N lines` notice |
| Mouse-wheel scroll | wheel in transcript view (`transcript_view/input.rs:484-491`) | host decodes SGR wheel, enables mouse reporting only while a renderer modal is up (native selection preserved otherwise), 3 lines/notch in pager/search/select |
| Shimmer palette detection | OSC 10/11 probe, palette = probed fg/bg or dim fallback (`terminal_palette.rs:52-58,195-215`, `summary_shimmer.rs:87-97`) | host bounded probe (150ms) after raw mode, `terminalFg`/`terminalBg` snapshot; shimmer/fill/accent derive from probed colors (light-bg accent `#1C64C8`, shade fill), dim when unanswered; late OSC replies swallowed by input decoder |
| Context-left last-step usage | `last_token_usage.tokens_in_context_window()` (`chatwidget/statusline_state/usage.rs:118`, `token_usage.rs:52-68`) | host `contextUsed` = last assistant step input+cache+output (`Mini.last_context_used`), cumulative kept as `contextUsedTotal`; 12k baseline formula unchanged |

Parity round 4 (par222) closed the pager selection/search items:

| Item | Codex (evidence) | Now |
|---|---|---|
| Character selection | v/space character mark, V line mark, o swap ends, shift+arrows start+extend (`select_mode.rs:392-440`) | exact units over (line, codepoint column); caret cell, char/line counts + Ln/Col in status |
| Vim counts/motions | numeric prefix on next relative motion (`select_mode.rs:5,300-330`); h/l, j/k, w/b/e, 0/^/$, g/G, page/half-page | exact motions incl. count+G/g line jump; word classes word/punct/space across lines |
| Yank operator | y waits for a motion, yy/Y whole lines incl. count, exclusive h/l/w/b (`select_mode.rs:322-375`, `yank.rs`) | exact; yw keeps trailing space, esc cancels pending/count |
| Mouse-drag selection | drag extends selection (`transcript_view/input.rs` mouse mode) | host decodes SGR mouse (button/x/y/press-release) + shift-arrows, forwards while modal; press anchors char mark, drag extends, release keeps for y/enter |
| Search unloaded history | incremental literal search, bounded chunk per frame, oldest loaded entry asks history pager for another page, "Searching earlier history…" (`search.rs:1-5`, `search_footer.rs`) | host serves the pre-replay-window prefix in 50-message chunks via generic `load-older-history` action + `olderEntries`/`hasOlderHistory` snapshot fields; typing with no loaded match and ctrl+p past the oldest match scan chunk by chunk automatically; browse/select at the top load older and keep place |

Parity round 5 (par223) closed the approval-wording and
multi-line-string items:

| Item | Codex (evidence) | Now |
|---|---|---|
| Guardian/network approval wording | actor You/Auto-reviewer, subjects command/network/patch/action, decisions once/always/execpolicy-prefix/persist-allow/persist-deny/denied/timed-out/canceled (`history_cell/approvals.rs:40-351`, guardian cells in `chatwidget/tool_requests.rs`) | exact wording matrix in the renderer (network target = origin, patch = file / N files, empty command = this request); host records user decisions incl. interrupt-cancelled waiters as `cancel` and reports `actor` in the snapshot — guardian/timeout/persist render exactly when a host reports them (opencode core has no auto-reviewer source) |
| Multi-line string highlight | syntect parses the whole script (`highlight_bash_to_lines`, `render/highlight.rs:763-778`), styles survive line breaks and wrapping | lexer state (open quote / block comment) threaded across logical lines; exec head + continuations wrap styled spans, so a string wrapping mid-token keeps its color on continuation rows; 256-byte token guardrail scans the whole script |

Parity round 6 (codexlayout) closed the heredoc and
collapsed-output items:

| Item | Codex (evidence) | Now |
|---|---|---|
| Heredoc bodies | syntect bash grammar lexes heredoc body as string until delimiter (`render/highlight.rs:763-778`) | `<<[-]['"]DELIM['"]` opener state threaded across lines; body + delimiter rows string-colored, `<<-` strips leading tabs, `<<<` herestring excluded |
| Transcript full output | ctrl+t transcript shows full exec output/patch (`pager_overlay/transcript.rs`) | pager renders uncapped exec continuations/output, patch bodies and generic tool output; search/selection cover previously collapsed lines (settled preview caps unchanged) |

Parity round 7 (codexlayout deep pass):

| Item | Codex (evidence) | Now |
|---|---|---|
| Assistant markdown | `render_markdown_agent_with_list_spacing` (`history_cell/messages.rs:747`) | assistant prose renders markdown: heading levels (h1 accent/h2 bold/h4+ italic, `markdown_render.rs:198-207`), nested lists + checkbox ✔/□, fences wrap+highlight, tables column-aligned, blockquote, inline bold/italic/strike/code/links; user cell markdown only when markup visible |
| Approval overlay | title by kind, `$ cmd` bash highlight, options, enter/esc footer (`bottom_pane/approval_overlay.rs:284-333,679-704,879-963`) | renderer draws blocker itself (`serve_frontend_blockers`): kind titles, bash-highlighted command, Yes proceed / don't ask again / No tell differently, enter confirm · esc cancel |
| Question overlay | progress, options, notes, None of the above (`bottom_pane/request_user_input/render.rs:286-376`) | Question n/m progress, selection rows with descriptions, custom row = None of the above, notes composer `Add notes`, review page |
| Shortcuts overlay | Compose/Session/Transcript groups (`bottom_pane/shortcut_overlay.rs:237-333`) | three groups, ~20 rows, ctrl+p toggle/close (host owns `?` typing) |
| Pager footer | status + two hint rows always (`pager_overlay/transcript.rs:111-200`), title `/ T R A N S C R I P T` | hints retained when scrolled, title exact |
| Composer cursor | textarea cursor (`bottom_pane/chat_composer`) | snapshot codepoint cursor mapped through wrap; 6-row window follows cursor row |

Parity round 8 (audit-driven): footer state machine (queue
only running+draft, shortcuts only empty, ?/esc close),
context fallback (Xk used / 100%), shell mode no placeholder,
composer scroll ↑/↓ indicators, working narrow degradation
(esc to stop / esc: stop), header /status+/review wording
exact, home-relative boundary, plan single └ + wrapped steps
+ crossed ✔, exploring wrapped targets, diff hard-wrap +
tab=4 + dim gutter/colored sign + light-theme tint, link
label (url), snake_case underscore guard, heading # prefix
kept with level styles, blockquote > green with inline,
hr ———, reasoning markdown dim+italic, warning ⚠ / info
notice cells.

Parity round 9 (polish): approval option labels by kind
(network `Yes, just this once` / `allow this host for this
conversation` + `Do you want to approve network access to
"host"?` title, edits `don't ask again for these files`,
command `don't ask again for this command in this session`,
`approval_overlay.rs:284-333,879-963,1068-1078`); footer
statusline truncates directory/model with ellipsis instead
of overflowing (`footer.rs` truncation); composer
placeholder/scroll indicators fit the inner width; working
elapsed clamped at 0.

Still not claimed: syntect-exact grammar/theme colors (tokenizer
approximation), table/block/markdown selection scopes (needs
markdown structure in the snapshot; pager lines are plain),
model/slash pickers in codex style (host snapshot has no
dialog items/selected; host picker shows), approval header
reason/thread/environment and queue count (snapshot lacks
fields), elicitation server name / decline-vs-cancel.
