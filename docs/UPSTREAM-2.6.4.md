# Upstream 2.5.1 -> 2.6.4 alignment

User directed 2026-12-20: update the original reference to the
latest (2.6.4); the no-chasing-upstream rule is lifted. Note:
remote also has v2.6.5/v2.6.6 tags; this line aligns to 2.6.4 as
directed, next line should re-check.

## Scale

10924 files changed (+1.73M/-0.74M lines), mostly restructure:
desktop 5039, app 1493, gui-plugins 1303, ai 599, cli-rs 422
(new Rust CLI/TUI beside TS), core 414, session-ui 383,
ai-rs 302, tui 125, ui 72, server 48, plugin 46, data 44,
cli 31, schema 23, client 16, codemode 11, protocol 10,
util 8. Absorb in batches by surface, not wholesale.

## Batch 1 (this line): cache / subagents / footer mechanisms

How 2.6.4 implements it (TS TUI, packages/tui):

- `util/session.ts contextUsage`: last assistant with usage;
  tokens = input+output+reasoning+cache.read+cache.write;
  percent vs model limit.context; `promptTokens =
  input+cache.read+cache.write`; `hasCacheSupport` = last or
  any message cache.read/write > 0, or model cost tier prices
  cache; `coldStart` = support && promptTokens > 0 &&
  cache.read <= 0.
- `util/session-turn.ts cacheHitPercent`: read /
  (input+read+write) * 100; undefined without prompt tokens;
  one decimal (floor) between 99 and 100, else rounded.
- Sidebar (`feature-plugins/sidebar/context.tsx`): Context /
  "<tokens> tokens" / "<percent>% used" / "<hit>% cached" or
  "cold start · 0% cached" / "$<cost> spent" /
  "$<subagentCost> subagents" (family cost minus own, root
  only).
- Footer (`feature-plugins/prompt/footer.tsx`): live counts
  (busyCounts: scripts/images/videos/subagents/shells;
  subagents = family descendants running or owning running
  jobs) with session.child.first shortcut, goal, then core
  (usage, total cost) + extras (cache % hidden on cold start,
  "$<sub> sub"); `promptFooterLayout` sheds extras before
  core/shortcuts as width shrinks (available = width-8 -
  min(28, (width-8)/2)).
- Rust TUI (cli-rs) has a different footer (spinner pill
  "N working", context ring); TS TUI is the shipped surface
  matching user screenshots, align to TS.

Absorbed here: cacheHitPercent formula/precision, cold start
row + footer hide, hasCacheSupport (message-history part),
promptFooterLayout shedding, images/videos live counts.

Still open in this batch: model cost-tier cache support check,
sidebar/footer subagent cost (needs family cost in TUI data),
footer total-cost core item.

## Next batches (proposed order)

1. tui (125 files): routes/composer/dialogs/theme diffs.
2. core+server+protocol+schema+client: API/event changes.
3. ai+codemode+plugin: provider/tool/plugin surface.
4. cli commands/flags/help.
5. Web UI (app/session-ui) -- self-made bundle gap remains.
