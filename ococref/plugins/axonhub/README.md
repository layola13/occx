# axonhub plugin for opencode-fast (ococ)

An independent plugin (not part of the main program): it ships
as its own tarball, `axonhub-plugin-<version>-linux-x64.tgz`,
containing the `server`, `tui` and `frontend` executables plus
sources.

Request statistics and request detail in the style of
[looplj/axonhub](https://github.com/looplj/axonhub)'s
dashboard/analytics, over opencode's own session store
(read-only; nothing is written back):

- **Overview KPI** — total/failed requests, success rate, cost,
  tokens (input/output/reasoning/cache), cache hit %, tool
  calls, retries, latency avg/p50/p95, TTFT, throughput
  (aggregate: summed output tokens over summed latency minus
  TTFT, completed requests only, as axonhub computes it),
  today / 7d / 30d counts.
- **By model / by channel / by api key / by agent** — requests,
  failure %, tokens, cost, TTFT, tok/s with a volume bar.
  Channel = provider, api key = credential ID (masked; the
  secret itself is never read).
- **Daily trend** — 30 days of requests / cached-input /
  uncached-input / output / cost; calendar today / this week
  (Monday) / this month with vs-last-week delta; hourly today.
- **Fastest models/channels** — throughput ranking with
  axonhub's sample-confidence levels (low <100 requests,
  medium/high by median ratio), 30-day throughput/TTFT trend.
- **Channel success rates** — by volume (axonhub order),
  rate over completed+failed only, warnings under 90%.
- **Analytics** — dimension table (model/channel/api key/
  agent/session) with request/token/cost distribution shares
  and an "other" rollup past the top 10, cached vs uncached
  input split.
- **Errors** — failure breakdown by error type/status.
- **Top sessions / projects**, metric-colour tiers on cache
  hit / TTFT / throughput (axonhub default cuts), request
  status (completed/failed/processing/canceled).
- **Request list + detail** — latest requests with status,
  model, tokens, cost, latency, TTFT, retries; one request in
  full, including its error.
- **Export** — CSV/JSON of every request to the config dir.

One request = one assistant message (one model step) in
`~/.local/share/opencode/opencode.db` (`XDG_DATA_HOME` /
`OPENCODE_DB` honoured), read through the system `sqlite3`
CLI in `-readonly` mode — the same backend the host uses.
The plugin never touches the system prompt or tool surface
(the free-model gateway judges prompt shape; see the server
part).

## Commands

- `/axonhub` — open the dashboard frontend (same session,
  composer stays live; `tab`/`shift+tab` switch tab, wheel
  scrolls, `ctrl+t` toggles the dashboard keyboard: `1`-`8`
  tabs, `j`/`k` scroll/select, `enter` request detail, `esc`
  back, `r` refresh). `/opencode` switches back.
- `/axonhub-stats [today|7d|30d|all] [filter]` — overview.
- `/axonhub-models|channels|keys|agents [period] [filter]`
- `/axonhub-daily` — 30-day trend.
- `/axonhub-fastest|success|hourly|performance [period]`
- `/axonhub-analytics [model|channel|key|agent|session]`
- `/axonhub-errors|sessions|projects [period]`
- `/axonhub-requests [n|failed|ok|text]` — latest requests.
- `/axonhub-detail <#n|id-prefix>` — one request in full.
- `/axonhub-export [csv|json]` — write export, report path.
- `/axonhub-help`

Filters match provider/model/agent/session/error text.

## Install

Download the plugin tarball from the release page (separate
from the main program assets), then:

```bash
mkdir -p ~/.config/opencode/plugin
tar xzf axonhub-plugin-<version>-linux-x64.tgz -C ~/.config/opencode/plugin
ls ~/.config/opencode/plugin/axonhub   # server  tui  frontend  README.md  ...
chmod +x ~/.config/opencode/plugin/axonhub/server \
         ~/.config/opencode/plugin/axonhub/tui \
         ~/.config/opencode/plugin/axonhub/frontend
```

Project-local install works the same way into
`<project>/.opencode/plugin/` instead of the global config dir.

From source (inside the ococ repo):

```bash
cd plugins/axonhub && ./build.sh        # server tui frontend
./package.sh <version>                  # release tarball
```

## Activate / disable / uninstall

Installed under a plugin directory it is active on next start
(`/plugins` toggles it in the TUI). Disable by toggling it off
there or moving the directory aside; uninstall by deleting
`~/.config/opencode/plugin/axonhub`. Exports it wrote
(`axonhub-requests-*.csv/json`, `axonhub-stats.txt` in the
config dir) are plain files you can delete any time.
