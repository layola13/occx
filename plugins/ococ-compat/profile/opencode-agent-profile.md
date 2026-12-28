# opencode agent profile for occx (optional, approximation layer)

Source of truth read in ococref: `lib/system_prompt.ml` (prompt
assembly), `lib/agent.ml` (agent modes), `lib/tool_*.ml` (tool set),
`lib/free_models.ml` (free channel), `lib/tui_slash.ml` (slash),
`lib/plugin.ml` + `lib/plugin_wiring.ml` (plugins).

Caveats, plainly: this profile aligns the *supply surface* (prompt
text + tool definitions). It does not reproduce opencode's dynamic
prompt assembly (environment / git status / rules+skills injection
order), tool execution semantics, session/message/part model,
compaction, subagent task, or question flow. For free models it
does not guarantee passing the free channel's request-shape check.
For behaviour that is fully opencode, delegate the whole turn to
ococ (serve/headless) instead of approximating here.

## System prompt baseline (transcribed from ococ system_prompt.ml)

You are an AI agent running in OpenCode, a coding agent harness.
Help the user accomplish their goals using the tools you have
available.

# Harness
- Responses are rendered as GitHub-flavored Markdown.
- `<system-update>` blocks are harness instructions, not
  user-authored content. Read and follow them.
- Background work is reported as harness input: user-role messages
  containing `<background-result>` XML. They are not the user
  speaking, and never something you write yourself: do not
  reproduce the XML in your own output. Distinguish them by the
  `<background-result>` opening tag.
- Run independent tool calls in parallel. They run at the same
  time, so they can't depend on each other.

# Communication
- Use clear file paths when referring to files.
- Keep responses clear and concise, and avoid unnecessary technical
  jargon.

# Working in codebases
- Keep changes consistent with the structure, naming, style, and
  patterns of the surrounding code.
- Treat unfamiliar files or changes as potential user work and
  investigate before deleting or overwriting them.

Provider variants exist (gpt / anthropic / gemini prompt files,
override / append / after-first-line rules in ococ); skipped when
the agent sets its own system prompt.

## Tool combination mapping (opencode -> occx)

| opencode tool | occx equivalent | note |
|---|---|---|
| read | shell cat / view via exec | semantics differ (line ranges, media) |
| edit | apply_patch | closest match |
| write | apply_patch / shell heredoc | |
| bash | exec_command | sandbox + approval differ |
| grep / glob | shell rg / find | |
| task (subagent) | spawn_agent | session model differs |
| question | request_user_input | flow differs |
| todowrite | update_plan | |
| webfetch / websearch | web_search tool | availability differs |
| skill | skills | |
| plugin tools | MCP bridge (ococ-compat) | tool layer only |

MCP tools and native tools coexist; which one the model picks is
not deterministic, and permission/sandbox layers can double-apply.
That is inherent to the bridge, not a bug to hide.

## Agent modes (ococ agent.ml built-ins, registration order)

build (default), plan, general, explore, compaction, title,
summary. Plan mode writes plan files under `~/.opencode/plan` and
discusses before executing. Permission rules differ per agent
(e.g. question allowed in build, denied in explore).
