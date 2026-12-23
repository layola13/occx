# Codex 分析 D：整体架构规模 / 存储 / 构建发布 / 测试（供 occx 任务清单）

- 对照仓：`~/workspace/codex`，HEAD `52baeae2e1fde193e0f879f33ba5c5e39d385686`（2026-12-23，浅克隆）
- ococ 对照：`~/workspace/occx-analysis/ococ-D-storage-build-test.md`（occx 分支 `bdf186a1`）
- 口径：行数按文件换行符计（含空行/注释/内联测试）；`src/` 行数含 `#[cfg(test)]` 内联测试，与 `tests/` 目录行数分开标注，不可直接相加当「纯生产代码」。

## 1. 全仓规模

### 1.1 总量

| 指标 | 数值 |
|---|---:|
| 全仓文件 | 11,456 |
| 全仓总行数 | 3,232,518 |
| Rust 文件 / 行数（全仓） | 6,742 / 2,756,275 |
| 其中 `codex-rs/` Rust 行数 | 2,754,127 |
| `codex-rs/**/src/**` Rust 行数（含内联测试） | 2,223,384（7,551 文件） |
| `codex-rs/**/tests/**` Rust 行数 | 725,369（1,524 文件） |
| JSON 行数 | 196,268（396 文件，多为 schema/fixture） |
| Python 行数 | 70,852（224 文件，SDK/脚本） |
| insta 快照 `.snap` | 1,991 文件 / 59,620 行 |
| TypeScript 行数 | 16,531（893 文件，`sdk/typescript` 等） |
| Markdown 行数 | 20,315（250 文件） |
| 仓库体积（浅克隆） | 178 MB |

对比 ococ：`lib/` 约 300 个 `.ml`、约 44.8 万行，`test/` 约 24.8 万行。**Codex 的 Rust 代码量约为 ococ 全部 OCaml 代码的 4–5 倍**，且这还没算它把大量功能拆在 app-server / exec-server / ext 扩展里。occx 不可能逐 crate 镜像，必须按「用户可见面优先级」分层复刻（见 §5）。

### 1.2 Workspace 结构

- `codex-rs/Cargo.toml`：单一 Cargo workspace，**177 个 members**，edition 2024，license Apache-2.0，`[workspace.package] version = "0.0.0"`（占位，发布时由 tag 注入并校验，见 §3.3）。
- 顶层带 `Cargo.toml` 的 crate 目录 **126 个**；其余 members 在嵌套目录：`ext/*`（15 个扩展 crate）、`utils/*`（约 30 个工具 crate）、`memories/{read,write}`，以及若干 `tests/support`、`tests/common` 测试支撑 crate。全仓 `Cargo.toml` 共 182 个。
- `[workspace.dependencies]` 共 375 条：内部 crate 172 条、外部依赖 **203 个**。关键外部依赖：
  - 异步/网络：`tokio`、`reqwest`、`hyper`、`axum`、`tonic`（gRPC）、`tokio-tungstenite`/`tungstenite`、`rustls`、`aws-lc-rs`、`openssl-sys`
  - 序列化/配置：`serde`/`serde_json`、`toml`/`toml_edit`、`schemars`、`ts-rs`（生成 TS 类型）
  - TUI：`ratatui`、`crossterm`、`pulldown-cmark`（markdown）、`syntect` 类高亮（经 ratatui 生态）、`unicode-*` 一组、`vt100`/`vtparse`
  - 存储：`sqlx`/`sqlx-sqlite`/`libsqlite3-sys`（bundled SQLite，要求 ≥3.54，见 §2.3）、`zstd`
  - 沙箱/系统：`seccompiler`（seccomp）、`rustix`、`windows-sandbox-*`、`keyring`、`arboard`（剪贴板）
  - 其它重量级：`v8`/`deno_core_icudata`（code-mode 的 JS 运行时）、`tree-sitter`（bash/powershell 解析）、`gix`（git）、`image`、`symphonia`（音频）、`starlark`（execpolicy 规则）、`rmcp`（MCP）、`opentelemetry*`（otel）
  - 测试：`insta` 1.46.3、`assert_cmd`、`pretty_assertions`、`wiremock`、`tempfile`
- 顶层非 Rust 部分：`codex-cli/`（npm 包 `@openai/codex`，`bin/codex.js` 启动器）、`sdk/typescript`、`sdk/python`、`docs/`（14 篇）、`scripts/`（打包/安装/格式化）、`bazel/` + 根 `BUILD.bazel`/`MODULE.bazel`（Bazel 与 Cargo 双构建，见 §3.1）、`patches/`、`third_party/`、`tools/`。

### 1.3 各层占比（按 `codex-rs` 顶层目录归组，Rust 行数）

| 层 | 行数 | 占比 | 主要 crate |
|---|---:|---:|---|
| TUI + CLI + exec | 745,488 | 27.1% | `tui` 678,520；`cli` 49,133；`exec` 17,835 |
| core + protocol + tools + history | 663,039 | 24.1% | `core` 604,310；`protocol` 38,353；`tools`、`history`、`prompts` |
| app-server 族 | 340,718 | 12.4% | `app-server` 243,372；`app-server-protocol` 43,925；transport/daemon/client |
| exec-server 族 | 88,075 | 3.2% | `exec-server` 81,423 |
| 存储 | 127,831 | 4.6% | `thread-store` 45,671；`state` 32,402；`rollout` 22,520；`memories`、`rollout-trace` |
| provider / api / login | 103,514 | 3.8% | `codex-api` 24,037；`login` 31,209；`model-provider`、`models-manager` |
| MCP | 95,461 | 3.5% | `rmcp-client` 52,599；`codex-mcp` 36,538 |
| sandbox / policy | 131,551 | 4.8% | `windows-sandbox-rs` 31,209；`linux-sandbox` 19,793；`network-proxy` 42,272；`sandboxing`、`execpolicy` |
| plugins / skills / hooks | 85,922 | 3.1% | `core-plugins` 49,016；`hooks` 19,798；`skills`、`plugin*` |
| ext 扩展 | 104,457 | 3.8% | `ext/*` 15 个（goal/guardian/memories/mcp/skills/web-search 等） |
| config | 53,041 | 1.9% | `config` 42,279；`cloud-config`、`features` |
| code-mode | 32,580 | 1.2% | `code-mode-{host,runtime,protocol}`、`v8-poc` |
| utils | 31,321 | 1.1% | `utils/*` 约 30 个小 crate |
| 其余长尾（54 个目录） | 151,129 | 5.5% | `analytics`、`otel`、`chatgpt`、`connectors`、`worktree`、`feedback` 等 |

最大单 crate：`tui`（678,520 行，1,529 文件）、`core`（604,310 行，1,086 文件）、`app-server`（243,372 行）。三者合计占全仓 Rust 的 55%。

### 1.4 全部顶层 crate 列表（126 个）

```
agent-graph-store agent-identity agent-message-board-client agent-message-board-host
agent-roles analytics ansi-escape app-server app-server-client app-server-daemon
app-server-protocol app-server-protocol-noop-macros app-server-remote-client
app-server-test-client app-server-transport apply-patch arg0 async-utils
attachment-store aws-auth backend-client build-info bwrap chatgpt cli cloud-client
cloud-config code-mode code-mode-host code-mode-protocol code-mode-runtime codex-api
codex-backend-openapi-models codex-client codex-experimental-api-macros codex-home
codex-mcp collaboration-mode-templates config config-schema connectors
context-fragments core core-api core-plugin-common core-plugins diagnostics
direct-tool-timing environment-id exec exec-server exec-server-cli
exec-server-protocol execpolicy execpolicy-rules external-agent-migration features
feedback file-search file-system file-watcher git-utils guardian-context history hooks
http-client http-headers-helper install-context keyring-store linux-sandbox lmstudio
login memories mermaid message-board message-board-mcp model-provider
model-provider-info models-manager mxc-sandbox network-policy-types network-proxy
ollama otel otel-trace-websocket plugin plugin-archive-verification plugin-host
plugin-materialization process-hardening prompts protocol realtime-webrtc
response-debug-context responses-api-proxy rmcp-client rollout rollout-trace
runtime-agent-instance sandboxing secrets shell-command skills state statsig
tcp-tunnel terminal-detection test-binary-support thread-context-ids
thread-manager-sample thread-store tool-call-id tools tui turn-milestones uds
user-input user-verification v8-poc voice-host websocket-auth websocket-client
windows-sandbox-rs windows-sandbox-service workload-identity worktree
```

嵌套 members：`ext/{agent-message-board,connectors,extension-api,multi-env-copy-file,goal,git-attribution,guardian-reviewer,guardian-v2,guardian-v3,history-notes,image-generation,items,mcp,memories,queue,skills,web-search}`、`utils/{absolute-path,approval-presets,audio,cache,cached-str,cargo-bin,cli,critical-path,elapsed,fuzzy-match,git-discovery,head-tail-buffer,home-dir,image,json-equality,json-to-toml,model-facing-id,oss,output-truncation,path-uri,path-utils,plugins,process,pty,redacted-string,rustls-provider,sandbox-summary,sleep-inhibitor,stream-parser,string,template}`、`memories/{read,write}` 及各 `tests/support`。

二进制入口（`[[bin]]` 共 27 处）：主二进制 `codex`（`cli/src/main.rs`），另有 `codex-app-server`、`codex-code-mode-host`、`bwrap`（Linux 沙箱 helper）、`codex-command-runner`（Windows 沙箱）等辅助二进制，arg0 多路分发（`arg0` crate）让同一二进制按 argv0 扮演不同角色。

## 2. 存储与路径

### 2.1 CODEX_HOME

- 解析：`utils/home-dir/src/lib.rs` 的 `find_codex_home()`。`CODEX_HOME` 环境变量优先；**若设置则必须已存在且为目录**，会被 canonicalize，否则直接报错（错误文案逐字可对照）；未设置则默认 `~/.codex`，且不校验存在性。
- 这是 occx 目录隔离的天然开关：对照测试全部用临时 `CODEX_HOME`，与原版同机互不污染（ococ 的 `OPENCODE_*` 隔离经验可迁移，但变量名只有一个，比 ococ 的 60+ 个 env 简单得多）。

### 2.2 CODEX_HOME 内布局（代码实证）

| 路径 | 内容 | 证据 |
|---|---|---|
| `config.toml` | 用户配置层 | `config/src/loader/mod.rs`：user 层 `${CODEX_HOME}/config.toml` |
| `<name>.config.toml` | profile 配置层 | 同上，profile 选中时 |
| `requirements.toml` / `managed_config.toml`（已弃用，Windows 改 `%ProgramData%\OpenAI\Codex\requirements.toml`） | 管理员强制配置 | `config/src/loader/layer_io.rs` |
| `auth.json` | 凭据（文件模式） | `config/src/types.rs`：`Persist credentials in CODEX_HOME/auth.json` |
| `.credentials.json` | 凭据（keyring 回退文件） | 同上 |
| `AGENTS.md` | 用户级指令 | `codex-home/src/instructions.rs`、`docs/agents_md.md` |
| `sessions/YYYY/MM/DD/rollout-<ts>-<thread_id>.jsonl` | **会话正史：rollout JSONL**，按日期嵌套 | `rollout/src/recorder.rs` `precompute_new_rollout_path`；`SESSIONS_SUBDIR="sessions"` |
| `archived_sessions/` | 归档会话（扁平布局） | `ARCHIVED_SESSIONS_SUBDIR` |
| `session_index.jsonl`（+ `.lock`） | 会话名索引（兼容旧/SQLite-less 读取） | `rollout/src/session_index.rs` |
| `history.jsonl` | 输入历史（TUI prompt 历史） | `message-history/src/lib.rs`：`~/.codex/history.jsonl` 一行一 JSON |
| `state_5.sqlite` 等 7 个 DB | SQLite 状态镜像，见 §2.3 | `state/src/sqlite.rs` |
| `log/`（含 `log/tui/`） | 日志；TUI 每次启动写 plaintext diagnostics，保留最近 2 个、单文件 ≤1 MiB、72 小时清理 | `docs/install.md` Tracing 节 |
| `memories/` | 记忆文件（另有 memories DB） | `memories/{read,write}`、`ext/memories` |
| `skills/`、`plugins/`、`.tmp/plugins.sha` | 用户 skills / 插件 | `skills`、`core-plugins` |
| `rules/` | execpolicy 规则 | `execpolicy` |
| `themes/`、`pets/<id>/pet.json` | 自定义主题 / 宠物 | `config/src/types.rs` |
| `models_cache.json`、`models.json` | 模型目录缓存 | `models-manager` |
| `worktrees/` | worktree 检出 | `worktree` crate |
| `.sandbox/`、`.sandbox-bin/` | 沙箱状态与 helper 二进制 | `linux-sandbox`、`windows-sandbox-rs` |
| `packages/standalone/`（`releases/`、`current`、`install.lock`、`auto-update-version`） | standalone 安装器布局 | `scripts/install/install.sh` |
| `packages/app-server-daemon/` | app-server daemon 包 | 同上 |
| `mcp-oauth-locks/`、`secrets/`、`db-backups/`、`.tmp/` | 锁/密钥/DB 备份/临时 | 各 crate join 点 |
| 项目内 `.codex/` | 项目级配置/skills/hooks（`hooks.json` 等） | `config` loader 的 project 层 |

### 2.3 存储模型：JSONL 正史 + SQLite 镜像

这是与 ococ 最大的存储差异，occx 必须照此分工：

1. **Rollout JSONL 是 canonical history**。`thread-store/README.md` 明文：`ThreadStore::append_items` 是 raw canonical history append API，不从内容推断 metadata；`LocalThreadStore` 通过 `codex-rollout` JSONL 持久化历史，SQLite 只存可查询 metadata；显式 metadata 变更同时维护 JSONL/name-index 兼容，SQLite 不可用时仍可读旧存储。
2. **Rollout 行格式**：每行一个 JSON 对象，含 `timestamp`、可选 `ordinal`、可选 `images` 信封，其余为 tagged `RolloutItem`（`rollout/src/lib.rs` 的 `decode_rollout_line`，含 serde arbitrary_precision 的浮点 workaround 说明）。文件名 `rollout-<filename_timestamp>-<thread_id>.jsonl`（`rollout_file_name.rs`）。支持 **zstd 压缩**：`.jsonl.zst` 透明读、append 前物化回明文（`compression.rs`），有压缩 worker、writer lock、reverse JSONL scanner、seekable reader、bounded reader——大文件/低内存读法已成体系。
3. **SQLite 是镜像 + 辅助库，共 7 个 runtime DB**（`state/src/sqlite.rs` 的 `RUNTIME_DBS`），文件名带代际后缀：
   - `state_5.sqlite`（threads metadata 主镜像，64 个 migration）
   - `logs_2.sqlite`（日志，2 个 migration；另有 legacy 路径兼容）
   - `goals_1.sqlite`（2）、`memories_1.sqlite`（2，另有 v2）、`queue_1.sqlite`（持久化用户消息队列，2）、`thread_history_1.sqlite`（分页历史，11）、rollout images DB（1）
   - migration 文件总计 **84 个**（64+2+2+2+2+11+1），sqlx migrate 机制。
   - 位置：`sqlite_home` 配置，默认 `$CODEX_SQLITE_HOME`，否则 `$CODEX_HOME`（`config/src/config_toml.rs`）；`log_dir` 可单独挪日志。
   - 引擎要求：bundled SQLite **≥3.54.0**（编译期断言，WAL-reset 与 WAL page-size 修复）；WAL 为默认 journal，NFS 上探测后降级 rollback/delete journal（`journal_mode_policy`）；有 corruption 检测/备份恢复（`db-backups`）、backfill（从 JSONL 回填镜像，`extract.rs` 把 rollout item 投影成 metadata）、fallback 指标。
4. **ThreadStore 抽象**：`LiveThread` 是活跃会话的优选 API（per-thread metadata sync + rollout persistence policy）；`ThreadManager` 统一路由 loaded/cold thread 的 metadata 变更。core 不感知底层是文件还是其它 store——occx 在 OCaml 侧应保留同样的边界（`session_store` 的 backend 抽象可改造承接）。

### 2.4 与 ococ 存储的对照结论

- ococ 是「SQLite 单库 33 表为正史」；Codex 是「JSONL 为正史、SQLite 为镜像」。occx 若照抄 ococ 的单库模型，resume/互操作（原版读 occx 的 sessions、occx 读原版的）必然破裂——**rollout JSONL 读写必须新写且逐字段对齐，SQLite 层降为镜像**。
- ococ `sqlite_store.ml` 的 CLI 后端引擎可复用，但系统 `sqlite3` CLI 版本不受控（Codex 要求 bundled ≥3.54）：occx 须在启动时校验 `sqlite3 --version` 并在过低时降级为 JSONL-only 模式（正好对应 Codex 的 SQLite-less 兼容路径），或捆绑 sqlite3 二进制（Windows/Android 包已有先例）。
- ococ 的 snapshot git 仓库、blob_store、kv 在 Codex 无直接对应物：snapshot plumbing 可留作内部用，kv/blob 按需改造，不露面。

## 3. 构建发布与测试

### 3.1 构建方式：Cargo + Bazel 双轨，justfile 统一入口

- **Cargo**：`cd codex-rs && cargo build`，`cargo run --bin codex`。`[profile.release]`：thin LTO、line-tables-only debug、codegen-units=4、strip=false（打包阶段才 strip 并归档 sidecar symbols）。
- **Bazel**：根 `BUILD.bazel`/`MODULE.bazel`（lock 文件 1.8 MB）、每 crate 一个 `BUILD.bazel`；CI 有 `bazel.yml`，release 也有 bazel 构建变体（与 cargo 产物并存，注释明言「Preserve Cargo names while teams opt into the additional Bazel artifacts」）。
- **justfile**（根目录，默认工作目录 `codex-rs`）：`just codex`/`just exec`/`just fmt`/`just fix -p <crate>`/`just test`（cargo-nextest，`RUST_MIN_STACK=8MiB`，`--no-fail-fast`）/`just bench`/`just assemble-codex-package` 等。开发工具经 DotSlash 固定版本。
- 工具链：rustup + rustfmt + clippy + just + dotslash + cargo-nextest（`docs/install.md`）。

### 3.2 发布渠道与二进制命名

| 渠道 | 形态 |
|---|---|
| standalone 安装器 | `curl -fsSL https://chatgpt.com/codex/install.sh \| sh`（Windows `install.ps1`）；默认从 `releases.openai.com/codex` 下载，失败回退 GitHub Releases（`CODEX_INSTALLER_USE_RELEASES_OPENAI_COM=false` 强制 GitHub）；装到 `$CODEX_HOME/packages/standalone/{releases,current}`，可见 bin 目录默认 `~/.local/bin`（`CODEX_INSTALL_DIR` 可改），带 install.lock、旧版 prune、auto-update |
| GitHub Releases | 每平台一个 tar.gz，内含**单个**带平台后缀的二进制，如 `codex-x86_64-unknown-linux-musl`，用户自行改名 `codex`；另有 DotSlash 文件 `codex` |
| npm | `@openai/codex`，`bin/codex.js`（Node ≥16）按平台拉取对应原生包 |
| Homebrew | `brew install --cask codex` |
| winget | `scripts/build_winget_package.py` 生成包 |
| SDK | `sdk/typescript`、`sdk/python` 独立发布（各自 workflow） |

Release 构建矩阵（`.github/workflows/rust-release.yml`，另有 windows/provisioned-macos/r2 等 workflow）：
- target：`aarch64-apple-darwin`、`x86_64-apple-darwin`、`x86_64-unknown-linux-musl`、`aarch64-unknown-linux-musl`，Windows 走单独 workflow。
- bundle：`primary`（CLI）与 `app-server` 两套 artifact；cargo 与 bazel 两种 build-system 并行。
- Linux 用 **musl 静态**（zig + musl 工具链，hermetic CARGO_HOME），并单独构建 `bwrap` 沙箱 helper 并校验 digest；x86_64 产物要过「无 AVX/BMI2 也能启动」的检查。
- symbols archive 与 strip 分离（同 ococ 的 `.debug` 分离思路）。

### 3.3 版本信息

- 仓库内版本是占位符：workspace `version = "0.0.0"`，npm 包 `0.0.0-dev`；`rust-release.yml` 有「Validate tag matches Cargo.toml version」步骤，真实版本由发布 tag 注入。
- `CHANGELOG.md` 只有指针（指向 GitHub Releases 页）+ Unreleased 一条。**浅克隆无 tag，无法从本仓确定当前发布版本号**——occx 对齐基线必须另行取得原版二进制并记录其 `--version`（双对照源的第一步，见 §4）。
- `announcement_tip.toml`、doctor 的 update 检查（`cli/src/doctor/updates.rs`）表明二进制自带版本与更新通道逻辑。

### 3.4 平台支持

- `docs/install.md`：macOS 12+、Ubuntu 20.04+/Debian 10+、Windows 11（源码构建经 WSL2；发布有原生 Windows 包与 windows-sandbox）；Git 2.23+ 可选；RAM 4 GB 最低、8 GB 推荐。
- 与 ococ 对照：ococ 的 glibc 地板 2.31（Ubuntu 20.04）与 Codex 的 Ubuntu 20.04 下限一致；但 Codex Linux 是 musl 静态、零 glibc 依赖，occx 的 OCaml 产物是 glibc PIE + sqrequest 伴随——**单文件静态形态无法照抄**，发布包必然多一个伴随文件，这是要在对齐规范里明示的已知差异（或探索 OCC_STATIC musl 路径，ococ 已有 android musl-static 先例）。

### 3.5 测试组织与规模

| 指标 | 数值 |
|---|---:|
| `#[test]` | 12,357 |
| `#[tokio::test]` | 13,697 |
| `#[cfg(test)]` 模块 | 2,666 |
| insta 快照文件 | 1,991（tui 1,670、core 264、cli 27、ext 14、其余零星） |
| `assert_snapshot` 调用 | 2,210 |
| `tests/` 目录 Rust 行数 | 725,369 |

- 组织：内联单元测试（`*_tests.rs` 与源文件并排是主流风格）+ crate 级集成测试（`core/tests/suite`、`tui/tests/suite`、`app-server/tests`）+ 测试支撑 crate（`tests/common`、`test-binary-support`）。
- 运行：`just test` = cargo-nextest 全量；CI 有 `rust-ci.yml`/`rust-ci-full.yml`/nextest 平台矩阵、bazel 测试、cargo-deny、blob-size-policy、repo-checks 等约 30 个 workflow。
- 快照是 TUI 对齐的金矿：1,670 个 tui `.snap` 文件就是原版渲染的逐字期望，occx 可直接拿来做对照金标（同 ococ 移植原版单测的策略）。

## 4. 与 ococ D 报告对照：occx 落地方式

1. **二进制命名**：1:1 原则下用户可见名就是 **`codex`**（public_name `codex`），内部工程名 occx；`--version` 跟随对齐的原版发布版本，内部版本另行显示（沿用 ococ 的双版本语义，但格式按 Codex 对照）。辅助二进制按 arg0 分发（Codex 的 `arg0` crate 模式），ococ 的 pty daemon argv0 分发经验可复用；`sqrequest` 伴随文件是与原版单文件形态的已知差异，写入对齐规范。
2. **目录隔离**：照抄 `CODEX_HOME`（默认 `~/.codex`）+ `CODEX_SQLITE_HOME`，与原版同名同目录、可互换读写是目标；与 ococ 的 `~/.local/share/opencode` 等目录天然隔离。`Platform.Paths` 的 XDG 双根布局**不适用**——Codex 是单根 `~/.codex`，Paths 须按单根重接，Process/Terminal/Shell/Which/Git 等子模块原样保留。env 面从 ococ 的 60+ 个 `OPENCODE_*` 收缩为 Codex 的 env 清单（`CODEX_HOME`、`CODEX_SQLITE_HOME`、`CODEX_INSTALL_DIR`、`RUST_LOG` 等，须做普查表），内部变量用 `OCCX_*`。
3. **构建发布**：保留 dune 单 library 结构（不镜像 177 crate），新模块用 `codex_*` 前缀分层；release 沿用 ococ 的 strip + debug 分离 + glibc 地板校验，包名/归档名按 Codex 形态（`codex-<target>.tar.gz`，内含 `codex` + `sqrequest` 两个文件，明示差异）；target 先做 linux-x64/arm64 + macos-arm64 + windows-x64 原生构建（ococ CI 四 workflow 骨架可复用），musl 静态与签名/公证列已知差距。安装器按 Codex 的 standalone 布局（`packages/standalone/current` + `~/.local/bin`）改造 ococ 的 `release/install.sh`，下载源无默认（不冒充官方源）。
4. **对照测试方法论**：ococ 的整套方法原样迁移——对齐规范先行（记录 Codex HEAD `52baeae` + 原版二进制版本）、双对照源、conformance 逐字 harness（help/version/未知参数/校验错误三者逐字比，`CODEX_HOME` 指向临时目录）、差距审计、原版测试移植（优先 tui 快照金标与 core suite 的断言语义）、真实门禁（mock Responses 回合 + 工具真执行 + PTY TUI + 真实模型回合）、性能/RSS 对照（红线 RSS<1G 不变；注意原版推荐 8 GB RAM，occx 的低内存是差异化而非缺陷，但要在规范里写明）。
5. **存储落地**：新写 rollout JSONL 读写（行格式/文件名/日期目录/zstd 物化/writer lock）+ session_index + history.jsonl；SQLite 镜像按 7 库 84 migration 的 schema 逐个落地（先 state_5，其余按功能批次），复用 ococ 的 sqlite3 CLI 引擎并加版本校验与 JSONL-only 降级；backfill（JSONL→镜像投影）与 corruption 恢复按 Codex 语义实现。ococ 的 33 表 schema、migrations、store_wiring 的 opencode 语义全部退役，骨架（懒加载/写穿透/打开时迁移）保留。

## 5. 任务清单条目（D 范围）

### P0（地基，先于功能批次）

| # | 任务 | 验收方式 |
|---|---|---|
| D-P0-1 | 取得原版 Codex 二进制，记录版本/体积/平台，冻结对齐基线（HEAD `52baeae` + 二进制版本写入 occx 版 `docs/ALIGNMENT.md`） | 文档中双对照源齐备；`codex --version` 输出存档 |
| D-P0-2 | 二进制改名与入口：public_name `codex`、arg0 分发骨架、`--version`/`--help` 逐字对照起步 | conformance harness 首批用例（help/version/未知 flag）三者逐字一致 |
| D-P0-3 | `CODEX_HOME` 解析（含设置时必须存在/为目录/canonicalize 的错误文案）+ 单根目录布局 + `CODEX_SQLITE_HOME` | 与原版同场景对照测试（缺失/文件/正常三例）逐字一致 |
| D-P0-4 | env 普查表：Codex 全部 `CODEX_*`/`RUST_LOG` 等变量清单，内部变量 `OCCX_*` 定名 | 清单文档 + grep 仓内无 `OPENCODE_*` 残留（内部兼容除外并注明） |
| D-P0-5 | rollout JSONL 读写：行格式（timestamp/ordinal/images 信封/RolloutItem）、文件名、日期目录、append/flush、resume 读取 | 原版生成的 rollout 能被 occx 读并 resume；occx 生成的能被原版读（互操作双向测试） |
| D-P0-6 | session_index.jsonl + history.jsonl 读写 | 与原版同目录互读，格式逐行对照 |
| D-P0-7 | SQLite 引擎改造：sqlite3 CLI 版本校验（≥3.54 目标）、WAL/NFS journal 策略、JSONL-only 降级路径 | 低版本 sqlite3 环境下自动降级且会话可用；降级行为与原版 SQLite-less 路径对照 |
| D-P0-8 | state_5.sqlite schema + 64 migration 落地（threads 镜像）+ backfill 投影 | 用原版 rollout 目录启动 occx，threads 列表与原版一致；migration 可重复执行 |
| D-P0-9 | conformance harness 迁移：换对照二进制与用例表，临时 CODEX_HOME 隔离 | harness 可跑，用例数与 PASS 数入差距审计 |
| D-P0-10 | 构建骨架：dune 改名（project/library/opam）、release strip/glibc 校验保留、CI test workflow 换名 | 本机 release 构建产出 `codex`+`sqrequest`，`--version` 正确 |

### P1（随功能批次）

| # | 任务 | 验收方式 |
|---|---|---|
| D-P1-1 | 其余 6 个 SQLite 库（logs_2/goals_1/memories_1/queue_1/thread_history_1/rollout images）schema+migration | 各库用原版数据目录互读；migration 计数与原版一致（84） |
| D-P1-2 | rollout zstd 压缩：`.jsonl.zst` 透明读、append 物化、压缩 worker、writer lock | 原版压缩文件 occx 可 resume；并发 append 不损坏 |
| D-P1-3 | DB corruption 检测/备份恢复、db-backups、integrity check | 注入损坏 DB 后行为与原版对照（恢复或明确报错） |
| D-P1-4 | 日志体系：`log/` + `log/tui/` 轮转（2 文件/1 MiB/72h）、`log_dir`、`RUST_LOG` 等价物 | 目录形态与保留策略对照测试 |
| D-P1-5 | tui 快照金标移植：1,670 个 `.snap` 转 occx 对照用例（分批） | 快照对照 PASS 数入差距审计，差异逐条登记 |
| D-P1-6 | core/app-server 集成测试断言移植（suite 目录） | 移植用例进 `test/dune`（`test_cx_*` 前缀），CI 全量跑 |
| D-P1-7 | release 包形态：`codex-<target>.tar.gz`（codex+sqrequest）、checksums、symbols 分离；macos/windows CI 矩阵 | 三平台 artifact 可下载运行，门禁脚本通过 |
| D-P1-8 | standalone 安装器：`packages/standalone/{releases,current}` + `~/.local/bin` + install.lock/prune | 隔离 HOME 下安装/升级/回滚对照原版布局 |
| D-P1-9 | 真实门禁迁移：mock Responses 回合 + 工具真执行 + PTY TUI + 真实模型回合 | CI stage 后门禁 PASS，超时即 FAIL |
| D-P1-10 | 性能/RSS 对照基线：启动、help、TUI 首帧、长会话峰值，同机同法测原版与 occx | `docs/BENCH.md` 式报告，输的指标也写 |

### P2（长尾/已知差距）

| # | 任务 | 验收方式 |
|---|---|---|
| D-P2-1 | musl 静态单文件形态探索（OCC_STATIC 路径）或明示伴随文件差异 | 结论写入对齐规范已知差距 |
| D-P2-2 | npm `@openai/codex` 式启动器 / Homebrew cask / winget 包形态（自有渠道，不冒充官方） | 包可安装运行，命名不与官方冲突 |
| D-P2-3 | DotSlash 文件、app-server bundle 独立 artifact | 与原版 release 资产清单对照 |
| D-P2-4 | SDK（typescript/python）对照：协议生成物（ts-rs/schemars 等价物） | SDK 样例对 occx app-server 可跑 |
| D-P2-5 | 签名/公证、真交叉编译 | 列已知差距，逐项销账 |
| D-P2-6 | Bazel 双构建的等价物评估（大概率不做，记录理由） | 决策记录入文档 |
| D-P2-7 | otel/analytics/statsig 等遥测面存储与开关对照 | 默认行为与原版一致，开关逐项对照 |

## 6. 关键证据（文件路径）

- 规模/workspace：`codex-rs/Cargo.toml`（177 members、203 外部依赖、version 0.0.0、profile.release）
- 存储：`utils/home-dir/src/lib.rs`（CODEX_HOME）、`thread-store/README.md`（JSONL 正史/SQLite 镜像）、`rollout/src/lib.rs`（行格式、SESSIONS_SUBDIR）、`rollout/src/recorder.rs`（日期目录路径）、`rollout/src/compression.rs`（zstd）、`rollout/src/session_index.rs`、`message-history/src/lib.rs`（history.jsonl）、`state/src/lib.rs`（bundled SQLite ≥3.54）、`state/src/sqlite.rs`（7 库文件名）、`state/*migrations/`（84 文件）、`config/src/loader/mod.rs`（config 层）、`config/src/types.rs`（auth.json/themes/pets）
- 构建发布：`justfile`、`docs/install.md`、`README.md`（安装渠道/资产命名）、`scripts/install/install.sh`（standalone 布局）、`codex-cli/package.json`（npm）、`.github/workflows/rust-release.yml`（target/bundle 矩阵）、`CHANGELOG.md`（版本指针）
- 测试：`insta` 依赖与 1,991 个 `.snap`（tui 1,670）、`core/tests/suite`、`tui/tests/suite`、`.github/workflows/rust-ci*.yml`
- ococ 对照：`~/workspace/occx-analysis/ococ-D-storage-build-test.md` 全文
