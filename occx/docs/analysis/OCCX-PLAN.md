# OCCX 开发计划任务清单

> 目标：像 lion 用 OCaml 重构 opencode（ococ）那样，用 OCaml 重构 openai/codex 本体；与原版 1:1 差分对拍，最大限度复用 ococ 已有代码，不用 Rust。
> 对照基线：`~/workspace/codex` 浅克隆 HEAD `52baeae`（2026-12-23）；ococ 基线：`~/workspace/ococ` 的 `occx` 分支（源自 main `bdf186a1`）。
> 依据：同目录八份盘点报告（ococ-A/B/C/D、codex-A/B/C/D）。本文数字均来自报告并注明口径；报告间冲突在 §1.3 单列，不自行调和成假数。
> 状态：计划稿，待用户/muse 拍板 §8 决策点后装配。首个大节点见 §7。

## 1. 结论先行

### 1.1 规模对照（带口径）

| 对象 | 规模 | 口径 |
|---|---:|---|
| Codex 全仓 | 3,232,518 行 / 11,456 文件 / 浅克隆 178 MB | 全文件类型换行计数 |
| Codex Rust | 2,756,275 行（`codex-rs/` 内 2,754,127 行） | 含内联测试；`src/` 2,223,384 行含 `#[cfg(test)]`，`tests/` 725,369 行，两者不可直接相加当纯生产代码 |
| Codex workspace | 177 个 Cargo members；顶层 crate 目录 126 个；外部依赖 203 个 | D 报告口径（见 §1.3 与 A 报告 132 目录的差异） |
| Codex 最大三 crate | `tui` 678,520 行、`core` 604,310 行（src 320,127）、`app-server` 243,372 行，合计约占 Rust 55% | 含测试 |
| Codex 本范围生产代码感 | TUI 约 399k + app-server 族约 126k + exec 约 6.7k + exec-server 约 45k ≈ 577k 行 | C 报告剔除测试文件后的粗估 |
| ococ `lib/` | 约 300 个 `.ml`、约 44.8 万行；`test/` 1,062 文件、约 24.8 万行、注册 1,058 个 | D 报告口径；任务书所称约 46 万行与此同量级（含 bin/sqrequest 等） |
| ococ B 范围（核心/工具） | 约 94,658 行 | B 报告逐项 wc 合计 |
| ococ TUI+mini | 106,955 行，其中 `tui_app.ml` 30,961 行 | C 报告；预计可直接/改造复用约 25–35%（对 ococ 资产的利用率） |
| ococ 可复用内核对 Codex C 范围覆盖 | 约 20–30k 行量级，覆盖率约 5% | C 报告修正口径：排期按「新写主体 + 内核复用」算 |

结论：**Codex 的 Rust 代码量约为 ococ 全部 OCaml 代码的 4–5 倍**（D 报告），且 2026 年底版本已远超早期形态：25+ 可见子命令、66 个 slash 命令、8 种 AuthMode、app-server 200 个 client request + 89 个 notification + 8 个 server request、7 个 runtime SQLite 库、177 个 workspace members。逐 crate 镜像不可行，也无必要；正确路径是**行为面 1:1、内部实现复用 ococ**，并先冻结 feature 面（§1.2）。

好消息同样明确：最难的三块 ococ 已有——纯 OCaml 传输 `sqrequest/`（TLS 1.3/1.2 + HTTP + 代理 + 解压 + WebSocket）、Responses 协议层（`provider_responses.ml` 2,270 行 + `responses_ws.ml` 1,147 行）、与 Codex 同源的 ChatGPT 登录（`oauth_exec.ml` 的 1455/1457 loopback、`codex_cli_simplified_flow`、device 流，及 `runner_provider.ml` 已有的 `chatgpt.com/backend-api/codex` 改道）。`apply_patch` 语法亦同源（`tool_patch.ml` 已是 `*** Begin Patch` + freeform Lark grammar）。最大空白是 **sandbox**（ococ grep 零命中）和 **rollout JSONL 语义层**、**TOML**（仓内无解析器）、**app-server 方法层**。

### 1.2 总体策略

1. **冻结默认 feature 面**：1:1 的对象是「默认配置下用户可见面 + 已稳定契约面」（CLI/help/错误、config.toml、auth.json、exec JSONL、rollout、app-server 非 experimental 方法、TUI 核心对话面）。experimental/realtime/apps/marketplace/guardian 等先占位对齐可见行为（help、报错、协商拒绝），实现后置到 P2/P3。feature 开关本身（`--enable/--disable`、`features` 子命令、initialize 的 experimentalApi 协商）必须先行，因为暴露面由 feature flags + model 能力决定（`spec_plan`），不是固定注册表。
2. **行为 1:1，内部不镜像**：不复制 177 crate 结构；保留 ococ 单 dune library，新模块用 `codex_*` 前缀分层。内部类型直接采用 Codex 形态（thread/turn/item、RolloutItem、SandboxPolicy、AskForApproval），翻译只发生在 provider 边界，避免三表面（TUI/exec/app-server）各多一层映射丢语义。
3. **Linux x64 先行**：本机平台、bwrap+seccomp sandbox、glibc 2.31 地板（与原版 Ubuntu 20.04 下限一致）、RSS < 1G 红线原样继承（ococ 实测最坏峰值 134MB，口径见 ococ-D；原版推荐 8GB RAM，低内存是差异化，写进对齐规范明示）。macOS/Windows/arm64 在 P2，Android/musl 在 P3。
4. **二进制命名建议：用户可见名就叫 `codex`**，内部工程名 occx。理由：1:1 原则、bin_name 在原版固定为 `codex`、help/usage 逐字对照的前提。与原版同机冲突靠安装目录与 `CODEX_HOME` 隔离解决（对照测试一律临时 `CODEX_HOME`）。若用户更看重与原版并存，备选名 `occx`，但 help 首行等处将系统性偏离，须在对齐规范登记。此项待拍板（§8-1），计划默认按 `codex` 写。
5. **CODEX_HOME 完全兼容**：照抄解析规则（设置时必须存在且为目录、canonicalize、错误文案逐字；未设默认 `~/.codex`）、单根布局（config.toml、auth.json、sessions/ 日期目录、archived_sessions、session_index.jsonl、history.jsonl、skills/plugins/rules/themes、models_cache.json、log/ 等）、`CODEX_SQLITE_HOME`。目标是与原版同名同目录、可互换读写：occx 写的 rollout 能被原版 resume，反之亦然。ococ 的 XDG 多根 `Platform.Paths` 不适用，须按单根重接；Process/Terminal/Shell/Which/Git 等子模块原样保留。env 面从 ococ 的 60+ 个 `OPENCODE_*`（约 284 处）收缩为 Codex env 清单，内部变量用 `OCCX_*`。
6. **sqrequest 伴随与单文件差异**：原版 Linux 是 musl 静态单文件；occx 是 glibc PIE 主程序 + `sqrequest` 伴随文件（同目录发现，机制现成）。处理方式：发布包 `codex-<target>.tar.gz` 内含 `codex` + `sqrequest` 两个文件，在对齐规范登记为已知差异；安装器保证两者同目录；`sqrequest` 缺失时的 curl 回退与报错行为单独对照。P3 再探索 OCC_STATIC musl/内嵌路径（ococ 有 Android musl-static 先例），不阻塞主线。传输形状注意：sqrequest 的 TLS 指纹是为 opencode free 网关复刻的 Bun 形状，请求层 header（originator、User-Agent、beta features）按 Codex 本 commit 逐字段覆盖，TLS 形状本身除非实测被拒不改；早期验证 ChatGPT 后端接受度（OCCX-014）。
7. **版本基线冻结**：源码基线 HEAD `52baeae`；仓内版本是占位符（workspace `0.0.0`、npm `0.0.0-dev`），真实发布版本必须另行取得原版二进制记录 `--version`（双对照源）。`--version` 跟随对齐的原版版本，内部版本另行显示（沿用 ococ 双版本语义，格式按 Codex 对照）。上游跟随按 ococ 经验：diff 普查后按表面分批吸收，不整体合并（OCCX-073）。
8. **工具链对齐**：OCaml 4.14.1 不变；dune 对齐上游实际使用的 3.25（本机 apt 3.14 建 `sqrequest` 时 test stanza 模块共享报错，需临时处理——occx 开发环境应直接装 3.25，避免长期绕路）。依赖保持极简：ocaml + dune（build）+ uutf，notty 已 vendored；运行时 required 仅系统 `sqlite3`（版本校验见 OCCX-009），bwrap 为 sandbox 依赖（§8-5）。

### 1.3 报告间冲突与口径差异（注明，不调和）

- **crate 数**：A 报告称 `codex-rs/` 下 132 个目录（crate 级）；D 报告称顶层带 Cargo.toml 的 crate 目录 126 个、workspace members 177 个、全仓 Cargo.toml 182 个。差异是计数口径（目录数 vs 顶层 crate vs members 含嵌套 ext/utils/tests 支撑）。计划以 D 的 177/126 为准。
- **login 行数**：A 表 31,029 行，D 分层表 31,209 行；hooks：B 表 19,879 行，D 表 19,798 行。均为盘点时点 wc 差异，不影响排期判断。
- **SQLite 库数**：B 报告称 state/logs/goals/memories 四库；D 报告实证 7 个 runtime DB（state_5、logs_2、goals_1、memories_1、queue_1、thread_history_1、rollout images），migration 共 84 个。以 D 为准，B 的四库是子集。
- **ococ 模型目录行数**：A 报告称 models_catalog + catalog_fetch/snapshot/marshal 合计约 24,000 行含数据；其中 snapshot 原始 JSON 约 11MB、332 provider。occx 剔除该组不链接，体积收益以实测为准。
- **复用率两种口径**：ococ-C 估 25–35%（对 ococ TUI 资产的利用率）；codex-C 修正为对 Codex C 范围生产代码覆盖约 5%。两者不矛盾，排期用后者。
- **wire_api**：ococ-A 预估 Chat Completions 作后备；codex-A 实证 `wire_api = "chat"` 已移除并有迁移报错文案，`provider_openai.ml` 对 occx 基本无用（仅报错文案对照）。以 codex-A 为准。
- **sandbox 实现**：ococ-B 预估 Landlock 为主；codex-B 实证 Linux 现行是 bubblewrap + seccomp + PR_SET_NO_NEW_PRIVS，Landlock 仅 legacy 模式。以 codex-B 为准。
- **命令面**：ococ-A 预估含 `apply`/`cloud` 顶层命令；codex-A 实证此版本顶层无此二者，新增 agents/queue/archive/delete/unarchive/doctor/update/plugin/marketplace/remote-control/exec-server/migrate-* 等。以 codex-A 为准。

## 2. 复用总表

### 2.1 直接复用（原样或仅改名/env 前缀）

| 模块 | 用途 |
|---|---|
| `sqrequest/` 整程序（sqrequest/sq_tls/sq_dns/sq_platform/sq_stubs.c/bear_*） | 网络底座：TLS 1.3/1.2、HTTP/1.1、代理 env（http/https/socks5）、gzip/deflate 纯 OCaml 解压、br/zstd dlopen、WebSocket 模式 |
| `vendor/notty/` 全部 + `lib/tui_graphics.ml` | TUI 渲染/输入引擎、Kitty/Sixel/halfblock 图片协议选择 |
| `lib/platform.ml` 的 Process/Terminal/Shell/Which/Git/Open/Clipboard/Android 子模块（2441 行中的大半） | 平台底座；Paths/Deps 改造（见 2.2） |
| `lib/pty_stubs.c`（962）、`spawn_stubs.c`（440）、`term_stubs.c`（236）、`mem_stubs.c` | PTY/ConPTY、glibc 2.31 符号垫片、崩溃恢复终端、malloc 调优；勿动垫片 |
| `lib/gc_policy.ml` | 低内存 GC 分档，RSS 红线实现 |
| `lib/ai_freeform.ml`（562） | freeform/custom tool 编码，apply_patch 直接用 |
| `lib/tool_patch.ml` 解析/应用核（1270） | `*** Begin Patch` 全语法（Add/Delete/Update/Move to/@@） |
| `lib/pty.ml` 核（4407）、`shell_registry.ml`、`shell_result.ml` | PTY 会话与进程管理（exec_command/write_stdin 底座） |
| `lib/mcp.ml` JSON-RPC stdio 核、`lib/mcp_remote.ml` 远程传输核 | MCP client 传输 |
| `lib/websocket.ml`（182）、`lib/json.ml`（857）、`bin/link_flags.ml` | RFC6455 codec、JSON、链接 flag 生成 |
| `lib/tool_grep.ml`/`tool_glob.ml` ripgrep 委托核 | 内部文件搜索（不进模型面） |
| `lib/fs_util.ml`、`lib/repository.ml` 解析逻辑、`lib/kv.ml` 前缀分页算法 | 通用工具（内部用，不露面） |
| `conformance/run.sh` 机制、CI 四 workflow 骨架、`release/` 的 strip/debug 分离/glibc 校验机制 | 差分对拍与构建发布骨架（换对照对象与命名） |
| `lib/session_claim.ml`、`session_execution.ml`、`tool_output.ml` 截断核 | 小件机制（阈值按 Codex 改） |

### 2.2 改造复用（保留机制，换表面语义）

| 模块 | 改造点 |
|---|---|
| `lib/provider_responses.ml`（2270）+ `responses_ws.ml`（1147）+ `provider_compact.ml`（769） | 核心改造：输入换 Codex conversation item 模型；补 instructions/store=false/reasoning/text.verbosity/encrypted_content 回放/prompt_cache_key/service_tier/hosted tools；事件消费换 TUI/exec/app-server 事件；WS beta 头与帧字段核对本 commit |
| `lib/oauth_exec.ml` OpenAI 段（4766 中的浏览器/device 流）+ `provider_plugins.ml` 的 Chatgpt 段 + `runner_provider.ml` Codex 后端改道段 | 协议同源；换 auth.json 落盘、文案、originator 等 header 值；其余 provider OAuth 不链接 |
| `lib/provider_transport.ml`（2127）+ `http_engine.ml` + `lib/sqrequest.ml` | 重试/超时骨架保留，数值按 Codex 重标定（stream_idle_timeout、429/退避）；env 名换 Codex 面 |
| `lib/config_load.ml` 分层/诊断骨架（5001） | 格式换 TOML、路径换 CODEX_HOME、层级换 system/user/profile 文件/project trusted/-c/flag；schema 全换 |
| `lib/permission.ml` 引擎（1237）+ `shell_analysis.ml`（3516） | 求值底座与命令扫描保留；模型换 AskForApproval 四态×SandboxPolicy、execpolicy prefix_rule 输出、known-safe 判定 |
| `lib/tool_loop.ml`（2848）、`ai_loop.ml`、`turn.ml`、`ai_core.ml` | registry/校验/settle/step 折叠保留；工具声明模型换 function/freeform/hosted/namespace/deferred，message 形状换 Responses items |
| `lib/session_runner.ml`（1064）、`session_store.ml` 懒加载/LRU | inbox/steer/queue/retry 骨架与懒物化迁移到 thread/rollout 模型 |
| `lib/tool_bash.ml`（1336）、`tool_read.ml` 图片分支、`tool_task.ml`（todowrite/question/subagent 机制） | 执行核保留；面换 exec_command/write_stdin、view_image、update_plan、request_user_input、multi-agent 协作面 |
| `lib/mcp_wiring.ml`（3028） | 注册/权限/elicitation 流程保留；命名换 `mcp__server__tool`、配置换 TOML、resources 三工具新写面 |
| `lib/instructions.ml`（3621）发现/扫描核 | AGENTS.md 逐级+override+预算截断+注入格式重写，去掉 CLAUDE.md；SKILL.md 扫描保留，触发/注入重写 |
| `lib/compaction.ml`/`compaction_exec.ml`（2253/1765） | token 估算/触发保留；执行换 remote compact v2 + rollout compacted 记录 |
| `lib/mini.ml`+`mini_live.ml`+`mini_service.ml`（约 9.8k） | TUI 地基：entry 模型换 Codex cells、footer/statusline/slash/queue 键位（Enter steer/Tab queue）/approval 语义全换 |
| `lib/tui_notty.ml` 能力探测/raw mode/SGR/OSC8（2337）、`tui_input.ml` 编辑器（2864）、`tui_dialog.ml` select 机制（4380）、`tui_message.ml` markdown/高亮内核、`tui_feature.ml` diff 解析/文件树、`tui_live.ml` permission footer/fold、`tui_pixel.ml` cell 手法 | 引擎与组件内核保留；默认不进 alt-screen、不捕获鼠标；markdown 先抽独立模块再按 Codex 快照校准；picker 从居中 dialog 改底部 overlay |
| `lib/run_cmd.ml`（1604） | exec 骨架：输入合并、附件、目标解析、双格式渲染结构；flag 面/JSONL schema/退出码重写 |
| `lib/acp.ml` framing/分发/错误骨架（3536）、`http_server.ml` 骨架、`completions.ml` 机制 | app-server 骨架；方法集/通知/approval server request 新写；补全脚本按 clap_complete 形状重生成 |
| `lib/sqlite_store.ml` CLI 后端引擎（3745 中的引擎段）、`store_wiring.ml` 懒加载骨架、`snapshot.ml` git plumbing、`fs_search.ml` 索引、`worktree.ml` plumbing、`project_id.ml` SHA-1 | 引擎保留、schema/语义全换；sqlite3 版本校验与 JSONL-only 降级新增 |
| `lib/oauth_refresh.ml` 锁/expiring 机制、`auth_login.ml` 状态机手法、`cli.ml` 解析/help/Did-you-mean 手法、`bin/main.ml` 入口骨架 | 手法保留，表面全换 |

### 2.3 新写（无 ococ 对应物或语义全换）

- TOML 解析器 + 带注释保留的 TOML 编辑器（config 写回 trust/mcp/plugin/marketplace）。
- Codex 语义类型层：SandboxMode/SandboxPolicy/AskForApproval（含 granular）/ModeKind/Op/EventMsg/ResponseItem 信封/RolloutItem 13 类条目。
- Rollout JSONL 写入/重放/索引/zstd 物化/writer lock；session_index、history.jsonl；7 个 SQLite 库 schema + 84 migration + backfill 投影。
- CLI 命令面内容（25+ 子命令 help/分发/校验）与 clap 行为解析层；66 个 slash 命令的注册表内容与后端。
- Linux sandbox：bwrap 探测/调用 + seccomp C stubs + WritableRoot 保护（.git/.codex）+ 网络命名空间/代理接入；macOS Seatbelt、Windows sandbox 后置。
- execpolicy `.rules` 解析（Starlark 子集 prefix_rule）/求值/amend；permission profiles；guardian 自动审批（P3）。
- app-server 方法层（200 client request / 89 notification / 8 server request 的实现子集）、序列化域、approval replay、experimental 协商、schema/TS 生成；exec-server JSON-RPC 执行器。
- 模型目录模块（内置目录数据 + 远程刷新 etag/缓存/RefreshStrategy + model_catalog_json）；rate_limits/usage 数据面。
- auth.json/keyring 存储、8 种 AuthMode 中超出 ChatGPT/API key 的部分、forced login/workspace 约束。
- multi-agent 协作面（v1/v2 二选一先行）、plan 模式（collaboration mode）、hooks 9 事件引擎、skills 触发/注入、plugin manifest/marketplace、memories、goals 工具面。
- TUI 新表面：overlay 体系、transcript_view、agents overview、side conversation、config panel、onboarding 等（按阶段取舍）。
- system/developer prompt 全文与组装（instructions 注入位置、sandbox/权限说明注入）。

### 2.4 弃用（不进 occx，明确标注防误算复用率）

- opencode 命令面内容：`lib/cli.ml` 内容层（33,030 行）、`cli_wire.ml`、serve/service/machine/pair 等子命令。
- REST/Web 表面整组：`protocol.ml` 217 路由、`server_*.ml`（约 27k 行，除骨架零件）、`web/` + `web_bundle.ml`（约 3.8k）、`server_auth.ml` 的 opencode 鉴权。Codex 无 serve Web 面。
- models.dev 目录组：`models_catalog.ml` + `catalog_fetch/snapshot/marshal`（约 24k 行含 11MB 快照数据），不链接进 occx 二进制控体积。
- 其余厂商适配器：anthropic/bedrock/gemini/alibaba/cohere/mistral/meta/zai_venice/media 等（Codex 只支持 responses wire；Bedrock/GCP 是 Codex 内置 provider，属新写而非复用这些适配器，见 OCCX-047）。
- opencode 专属表面：`tui_app.ml` 状态机主体（30,961 行，只摘局部逻辑）、sidebar/tabs/automations/TUI 插件/slot、32 个主题数据、254 条 keybind 表内容、提示音数据、OSC 7501。
- plugin 系统旧模型（`plugin*.ml` 约 6,300 行，JS/OCaml plugin + hook 域与 Codex marketplace 包是两种东西，仅 hook 分发小核可借）、远程 skill 拉取、媒体/语音/codemode 的 opencode 形态（code-mode 完整面 P3 专项核对）、`--proxy` 自创 flag（Codex 无此 flag，带入即偏离 1:1，默认不带）、ACP 表面（默认不做，只作骨架来源；保留与否待拍板 §8-4 附带项）。
- 模型面不注册的 ococ 工具：read/edit/write/grep/glob/webfetch/skill/wait/cancel/request_secret/cd/classify/generate_video（核可留作内部实现，不出现在 occx 模型面）。


## 3. 分阶段任务清单总览

| 阶段 | 目标 | 任务编号 | 出口标准 |
|---|---|---|---|
| P0 骨架与差分地基 | 能以 `codex` 名启动、读 config/auth、跑通 exec 与 TUI 最小闭环、rollout 与原版互读、sandbox/approval v1、app-server 最小闭环 | OCCX-001 – 022 | 首个大节点（§7）验收通过 |
| P1 核心链路与完整对话面 | 默认 feature 面下日常使用无缺口：MCP/skills/hooks/plan/multi-agent/compaction、picker 家族、app-server 扩面 | OCCX-023 – 044 | 默认配置全表面差分对照通过率达标（差距审计登记剩余项） |
| P2 完整表面 | plugin/marketplace、Bedrock/GCP、其余 AuthMode、memories、跨平台、安装渠道、隐藏命令 | OCCX-045 – 062 | 非 experimental 表面基本齐全，三平台可发布 |
| P3 长尾 | guardian/realtime/voice/pets/code-mode/apps、单文件形态、签名、Android、上游跟随与销账 | OCCX-063 – 074 | 已知差距清单逐项销账或明示不做 |

规模标记：S = 小件（单模块内）、M = 中等（跨数模块）、L = 大（子系统级）、XL = 特大（多子系统/长尾集合）。只标相对规模，不编造工期。

## 4. P0 骨架与差分地基（OCCX-001 – 022）

| 编号 | 任务（做什么） | 复用 ococ | 新写 | 验收（差分对拍） | 依赖 |
|---|---|---|---|---|---|
| OCCX-001 [P0/XL] | 基线冻结：取得原版二进制记录版本/体积/平台；写 occx 版 ALIGNMENT（HEAD 52baeae + 二进制版本、默认 feature 面清单、已知差异登记）；feature 开关面（--enable/--disable、features 子命令、experimental 协商）定版 | ococ 对齐方法论整套（ALIGNMENT/GAP-AUDIT/双对照源） | feature 面清单与占位策略 | 文档双对照源齐备；feature 列表与原版 `features` 输出对照 | 无 |
| OCCX-002 [P0/L] | 差分对拍地基：conformance harness 迁移（临时 CODEX_HOME 隔离、三者逐字比、已知差异写头部）；golden fixtures 目录与录制工具（help/argv 错误/JSONL/JSON-RPC/PTY 截图四类，见 §9） | `conformance/run.sh` 机制、bench 门禁骨架 | Codex 用例表与录制脚本 | harness 可跑，首批用例 PASS 数入差距审计 | 001 |
| OCCX-003 [P0/M] | 入口与命名：public_name `codex`（待 §8-1 拍板）、arg0 分发骨架（主程序/app-server/exec-server/bwrap helper 角色）、--version/--help 起步、env 普查表（CODEX_* 全清单、内部 OCCX_*）、dune project/library/opam 改名与 codex_* 模块分层 | `bin/main.ml` argv0 分发先例、`bin/link_flags.ml` | env 清单、arg0 角色表 | help/version/未知 flag 首批逐字一致；仓内无 OPENCODE_* 残留（内部兼容注明） | 001 |
| OCCX-004 [P0/M] | CODEX_HOME 解析与单根布局：设置时必须存在/为目录/canonicalize 错误文案、默认 ~/.codex、CODEX_SQLITE_HOME、目录创建策略、log/history 路径 | `platform.ml` 非 Paths 子模块 | 单根 Paths 重接 | 缺失/文件/正常三场景与原版逐字对照 | 003 |
| OCCX-005 [P0/L] | TOML 解析器：表/数组表/点分键/字符串/数字/布尔/日期时间/内联表；重复键与语法错误位置/文案定标 | `json.ml` 经验（代码不复用） | 解析器本体 | 同一 config.toml 两边 dump 有效配置一致；错误信息对照用例集 | 001 |
| OCCX-006 [P0/L] | config 分层 loader 核心子集：system/user/profile 文件（v2 文件式）/project trusted/-c 覆盖（TOML 值解析失败按字面）/flag 优先级、strict-config 未知字段报错、核心 schema（model/provider/approval/sandbox/projects trust/features/tui/history 等 P0 键） | `config_load.ml` 分层/诊断骨架 | schema 与合并规则（标量覆盖/表深合并/数组替换逐项核对） | config 解析对照测试；有效配置 dump 对照 | 005、004 |
| OCCX-007 [P0/L] | 语义类型层：SandboxMode/SandboxPolicy（含 WritableRoot 保护）/AskForApproval 四态+granular/ModeKind/Op/EventMsg 子集/ResponseItem 信封/RolloutItem 13 类，OCaml variant + JSON 编解码 | `message.ml` Compaction_part 等概念 | 类型与编解码本体 | 与 Codex 序列化样本 golden JSON 往返逐字对照 | 001 |
| OCCX-008 [P0/XL] | Rollout JSONL：sessions 日期目录、行格式（timestamp/ordinal/images 信封/tagged item）、append/flush、session_index.jsonl、history.jsonl、resume/fork 重放（session_meta/turn_context/response_item/event_msg/compacted 五类先行） | `session_store.ml` 懒加载/LRU 机制迁移 | 读写/重放/索引本体 | 互操作双向：occx 写的原版能 resume，原版写的 occx 能 resume；逐行结构对照 | 007、004 |
| OCCX-009 [P0/L] | SQLite 镜像 v1：sqlite3 CLI 版本校验（目标 ≥3.54）、WAL/NFS journal 策略、JSONL-only 降级、state_5 schema + 64 migration、backfill 投影（rollout→threads metadata） | `sqlite_store.ml` CLI 引擎、`store_wiring.ml` 骨架 | schema/migration/降级逻辑 | 原版数据目录启动 occx 线程列表一致；低版本 sqlite3 自动降级且会话可用；migration 可重复执行 | 008 |
| OCCX-010 [P0/L] | CLI 解析层：clap 行为（help 排版、错误文案与 tip、退出码、global flag 混排、-- 处理、短 flag 组合）+ 全局 flag（-c/--enable/--disable/-i/-m/--oss/--local-provider/-p/-s/--approve-for-me/--yolo/-C/--worktree/--add-dir/--remote 等）+ 子命令分发骨架（exec/review/login/logout/resume/fork/mcp/completion/features/sandbox/debug 先行，其余占位） | `cli.ml` 解析/help/Did-you-mean 手法 | 解析层与命令面内容 | help 快照（cli/src/snapshots 作 golden）+ argv 错误对照全绿 | 003、006 |
| OCCX-011 [P0/M] | help/completion 表面：全部可见+隐藏子命令 help 抓取为 golden、completion 脚本（bash/zsh/fish/powershell/elvish）按 clap_complete 形状生成 | `completions.ml` 静态脚本机制 | 脚本内容 | help 字节对照；各 shell 脚本字节对照；隐藏命令不可见性对照 | 010 |
| OCCX-012 [P0/L] | auth v1：auth.json file 存储（0600、原子写、tokens/last_refresh/OPENAI_API_KEY 形状）、login 浏览器流/device 流/--with-api-key（stdin）、login status、logout、刷新触发与 401 强制刷新、多进程竞态锁 | `oauth_exec.ml` OpenAI 段、`oauth_refresh.ml` 机制、`auth_login.ml` 状态机手法 | 存储格式、文案、success page | auth.json 形状/权限对照；mock issuer 全流程测试；真实账号登录冒烟 | 004、010 |
| OCCX-013 [P0/M] | 模型目录最小版：内置目录、model_catalog_json 覆盖、debug models [--bundled] 输出、模型元数据（effort 档位/context window/apply_patch 类型/截断策略） | 无（models.dev 组弃用） | 目录模块与数据来源决策落地（§8-8 附带：内置 models.json 数据照抄的许可/更新方式） | debug models 与原版 JSON 结构对照 | 006 |
| OCCX-014 [P0/XL] | Responses 主线：provider_responses 改造为 Codex item 模型（instructions/store=false/reasoning.effort+summary/text.verbosity/encrypted_content 回放/prompt_cache_key/service_tier/hosted tools 声明）、ChatGPT 后端与 API key 双路 header 装配逐字段核对、流事件消费、错误/限流措辞、WS 通道核对、超时/重试重标定 | `provider_responses.ml`、`responses_ws.ml`、`runner_provider.ml` 改道段、sqrequest | item 映射层、header 装配、措辞表 | 录制请求体对照、流事件回放对照、真实账号 hi 一轮；后端接受 sqrequest 传输实证 | 007、012、013 |
| OCCX-015 [P0/L] | exec 非交互：flag 面（--json/-o/--output-schema/--ephemeral/--ignore-user-config/--ignore-rules/--skip-git-repo-check/--color/--strict-config）、stdin 合并、resume/fork/review 子命令、JSONL 8 事件/13 item 序列化、human 输出、退出码 | `run_cmd.ml` 骨架 | JSONL schema 实现与 flag 面 | 同 prompt JSONL 逐字段对照（mock provider 固定输出）；schema 用原版 TS 类型校验；help 字节对照 | 008、014、016 |
| OCCX-016 [P0/XL] | 工具注册表与核心工具：exec_command/write_stdin（输出头 Chunk ID/Wall time/退出码/Original token count 逐字）、apply_patch（改名/描述/grammar/成功文案）、update_plan、view_image、request_user_input；工具声明模型（function/freeform/hosted/namespace/deferred 占位） | `tool_bash.ml`+`pty.ml`+`shell_registry`、`tool_patch.ml`+`ai_freeform.ml`、`tool_read.ml` 图片分支、`tool_task.ml` 机制、`tool_loop.ml` 循环 | 工具面与输出文案 | mock provider 下工具调用 golden 对照；apply_patch 成功/失败文案逐字 | 007、014 |
| OCCX-017 [P0/XL] | Linux sandbox v1：bwrap 探测/调用（read-only/workspace-write 两档、writable_roots、.git/.codex 保护、network 默认关）、seccomp 最小集 C stubs、no_new_privs、danger-full-access 直通、external-sandbox 占位、bwrap 缺失时行为对照 | 无（从零；shell_analysis 只帮审批侧） | 整个子系统 | 沙箱内写区外失败/写区内成功/网络默认不通三组脚本与原版对照；sandbox 子命令行为对照 | 007、016；bwrap 依赖决策 §8-5 |
| OCCX-018 [P0/L] | 审批 v1：AskForApproval 四态×SandboxPolicy 矩阵、execpolicy prefix_rule 解析/求值/amend（approve-for-session 追加 allow）、known-safe 判定、提权路径（require_escalated+justification、additional_permissions）、patch diff 审批 | `permission.ml` 引擎、`shell_analysis.ml` 扫描 | 求值模型、.rules 解析 | 命令矩阵用例表与原版对照；amend 落盘格式对照 | 017、006 |
| OCCX-019 [P0/M] | 指令组装：AGENTS.md 全局+逐级+override 优先+project_doc_max_bytes 截断+注入格式、system/developer instructions、personality/verbosity 注入点 | `instructions.ml` 发现核 | 合并/注入与 prompt 全文 | 多级目录 fixture 注入文本逐字对照；prompt-input debug 输出对照 | 006、014 |
| OCCX-020 [P0/XL] | TUI 最小闭环：mini 地基 inline viewport、composer（编辑/历史/paste 折叠/@ 文件// 命令/$ skill/! shell/图片 chip 基础）、history cells（user/agent/exec/patch/reasoning/plan/notice）、statusline/footer、ctrl+c/esc/tab/enter 语义、slash 框架按 66 命令顺序注册+高频命令（model/permissions/diff/status/new/resume/compact/review/init/plan/quit）其余占位、approval overlay 基础 | mini 三件套、tui_notty 探测、tui_input、tui_dialog 机制、markdown/diff 内核（先抽模块） | cell 模型、overlay 基础、slash 内容 | PTY 截图同尺寸对照（80x24/120x40）；scrollback 原生选择可用；弹窗截图对照 | 016、018、019 |
| OCCX-021 [P0/XL] | app-server 最小闭环：stdio transport、initialize+experimentalApi 协商、thread/start、turn/start/steer/interrupt、thread/turn/item 通知、server request approval 三件套（commandExecution/fileChange/permissions）+ requestUserInput | `acp.ml` framing/分发、`websocket.ml` | 方法层与通知模型 | 原版 TS SDK 直连 occx 跑通 startThread+runStreamed；JSON-RPC 录制回放对照 | 008、014、016 |
| OCCX-022 [P0/M] | 构建发布骨架：release profile + no-export-dynamic + strip/debug 分离 + glibc 校验、包 codex+sqrequest、CI test workflow、真实门禁（mock Responses 回合+工具真执行+PTY TUI） | ococ release/CI/bench 骨架 | 命名与包形状 | 本机 release 产出可运行；门禁 PASS，超时即 FAIL | 003、015、020 |

## 5. P1 核心链路与完整对话面（OCCX-023 – 044）

| 编号 | 任务 | 复用 ococ | 新写 | 验收 | 依赖 |
|---|---|---|---|---|---|
| OCCX-023 [P1/L] | config 全 schema 与写回：全部配置大类（model_providers/mcp_servers/sandbox_workspace_write/permissions/history/tui/tools/agents/goals/memories/skills/hooks/plugins/features/analytics/otel/windows/notice/realtime/browser_use/cloud/desktop 等）、requirements/managed 约束层基础、TOML 编辑器保留注释写回（trust/mcp/plugin/marketplace） | config_load 骨架、config_update 经验 | schema 全表、编辑器 | config 对照测试扩面；写回后 diff 最小化对照 | 006、005 |
| OCCX-024 [P1/L] | 自定义 model_providers 全字段与冲突校验文案（env_key/headers/query_params/retries/stream_idle_timeout/aws/gateway 占位）、--oss ollama/lmstudio 探测与模型拉取 | runner_provider 装配段、provider_openai 形状参考 | provider 运行时与校验 | config 对照 + 本地 mock 端点测试；wire_api=chat 迁移报错逐字 | 014、023 |
| OCCX-025 [P1/M] | 模型远程刷新：etag、models_cache.json、RefreshStrategy 四档、离线策略；rate_limits/usage 数据面与 /status 展示数据 | catalog_fetch 缓存经验（机制） | 刷新策略与后端调用 | 缓存文件形状对照；离线/在线策略测试 | 013、012 |
| OCCX-026 [P1/M] | auth 扩面：keyring 存储模式（Linux secret service）、cli_auth_credentials_store 切换、forced_login_method/forced_chatgpt_workspace_id、token 刷新竞态与轮换策略对齐 | oauth_refresh 机制、credential 模型参考 | keyring 后端、约束逻辑 | 存储模式切换与报错对照；并发刷新测试 | 012 |
| OCCX-027 [P1/L] | MCP 完整面：mcp__ 命名与 sanitize、TOML [mcp_servers.*]、enabled/disabled_tools、tool approval（auto/prompt/writes）、elicitation 形态、resources 三工具、mcp 子命令（add/list/remove/login/logout）、OAuth 远程 | mcp/mcp_remote/mcp_wiring 核（约 11k） | 配置/命名/审批面、resources 工具面 | 本地 stdio MCP server 工具列表/调用对照；elicitation 交互对照 | 016、023 |
| OCCX-028 [P1/L] | compaction：remote compact v2（恰一 compaction 项、retained messages 截断、speculative attempt）、手动 /compact、token budget 触发、rollout compacted 记录与 replacement history、本地摘要回退 | compaction/compaction_exec 机制、provider_compact | v2 形状与记录形态 | 长会话压缩后继续对话对照；rollout 条目结构对照 | 008、014 |
| OCCX-029 [P1/M] | plan 模式：collaboration mode Default/Plan 切换、只读门控、update_plan+request_user_input 门控、proposed_plan 呈现、plan_mode_reasoning_effort | todowrite/question 机制 | 模式状态机 | PTY 交互脚本对照；plan 下写操作被拒对照 | 016、020 |
| OCCX-030 [P1/M] | skills：$CODEX_HOME/skills（含 .system 资产打包）与项目 skills、frontmatter、$提及显式+隐式触发、注入格式、脚本执行审批（granular.skill_approval） | instructions scan_skills | 触发/注入/资产 | skill 提及与隐式触发 fixture 对照；.system 资产清单对照 | 019、023 |
| OCCX-031 [P1/L] | hooks：9 事件（SessionStart/UserPromptSubmit/PreToolUse/PostToolUse/Stop/SubagentStop/PreCompact/PostCompact/PermissionRequest）、外部命令 JSON stdin/stdout、信任审查、PreToolUse 可拦截、--dangerously-bypass-hook-trust | plugin hook registry 分发小核 | 事件引擎与信任模型 | hooks fixture 逐事件对照；拦截行为对照 | 016、023 |
| OCCX-032 [P1/L] | goals 与其余 SQLite 库：goals namespace 工具（get/create/update_goal）、goals_1/logs_2/queue_1/thread_history_1/memories_1/rollout images schema+migration（与 state_5 合计 84）、queue 持久化 | sqlite 引擎、goal.ml 概念 | schema 与工具面 | 各库用原版数据目录互读；migration 计数一致 | 009 |
| OCCX-033 [P1/XL] | multi-agent 一套（按默认 feature 选 v1 或 v2，决策 §8-3 附带）：spawn/send/wait/close（或 send_message/followup/interrupt/list）、agent roles（agents/*.toml）、max_depth/并发上限、fork_context、昵称、mailbox inter_agent_communication 入 rollout、子 agent sandbox/approval 继承 | tool_task subagent 机制、session parent 关系 | 协作工具面与状态机 | 子 agent 往返用例；rollout 条目对照；/subagents 呈现对照 | 008、016、020 |
| OCCX-034 [P1/L] | 工具扩面：tool_search/deferred、request_permissions、get_context_remaining/new_context/curr_time/environment_info/sleep 等上下文工具、hosted web_search/image_generation 声明与流事件、dynamic_tools 注入 | tool_namespace、ai_loop tool_changes、websearch/generate_image 概念 | deferred 语义、hosted 通道 | 工具 spec 列表与原版同 feature 集对照（spec_plan 输出对照） | 016、014 |
| OCCX-035 [P1/XL] | TUI picker 与配置面：model+effort、permissions、resume picker、theme（.tmTheme 解析）、statusline/title 可配置 items、keymap 重映射（/keymap）、vim 模式、experimental features picker、memories/hooks browser 基础 | tui_dialog select 机制、tui_keybind 结构、tui_theme token 手法 | picker 内容、tmTheme 解析、keymap 表 | 截图对照 + config 落盘对照 | 020、023 |
| OCCX-036 [P1/L] | markdown/diff 快照对齐：移植 Codex tui snapshot 对话相关子集（1670 中分批）、markdown 表格/代码块/链接/列表细节、/diff pager（git diff+untracked） | tui_message 内核、tui_feature diff 解析 | 校准与呈现 | snapshot 通过率报表，差异逐条登记 | 020 |
| OCCX-037 [P1/L] | approval overlay 完整语义：execpolicy 前缀记忆呈现、多 thread pending approvals 队列、auto-review denial 与 /approve 重试、request_user_input 与 MCP elicitation 弹层、human checkpoint | mini_service permission 状态机、tui_live footer | overlay 语义与队列 | PTY 交互脚本对照 | 018、020、027 |
| OCCX-038 [P1/XL] | app-server 方法扩面：thread 全生命周期/queue/goal/attachment/search、config 读写、model/modelProvider、account/login/rateLimits、fs 全套、command/exec+process、fuzzyFileSearch、skills/hooks/plugin 列表类、序列化域、approval replay、experimental 协商扩面 | acp 骨架、fs_search 索引 | 方法实现主体 | 方法覆盖率表（200 中已实现数）；原版 app-server-test-client 对照；录制回放 | 021 |
| OCCX-039 [P1/L] | app-server transport 扩面：unix socket、websocket（含压缩）、daemon 生命周期（/daemon）、proxy 子命令、--remote 客户端连接与 remote-auth-token-env | websocket.ml、http_server 骨架 | transport 与 daemon | 三种 transport 同一录制脚本结果一致 | 038 |
| OCCX-040 [P1/XL] | exec-server：JSON-RPC process/PTY/fs 执行器、arg0 分发、sandbox 接入、environment 语义 | pty/shell 零件 | 执行器本体 | 原版 client 连 occx exec-server 跑命令/PTY 对照 | 017、021 |
| OCCX-041 [P1/M] | onboarding 与信息面：首启登录/信任目录流、directory trust、/status /usage /warnings、doctor 基础检查、empty state/tooltips | tui_dialogs 机制 | 流程与文案 | 截图对照；doctor 输出对照 | 012、020 |
| OCCX-042 [P1/L] | 其余 CLI 子命令：agents/queue/archive/delete/unarchive/doctor/update/plugin 本地/sandbox（含 uninstall）/debug（models/app-server/prompt-input）/migrate-rollouts 基础 | cli 解析手法、session_search 机制 | 各命令后端 | help 快照 + 各命令行为对照 | 010、008 |
| OCCX-043 [P1/L] | 存储健壮性：rollout zstd 压缩透明读/append 物化/压缩 worker/writer lock、DB corruption 检测与 db-backups 恢复、日志轮转（log/tui 2 文件/1MiB/72h）、log_dir | sqlite 引擎、zstd 系统工具经验 | 压缩与恢复逻辑 | 原版压缩文件 occx 可 resume；注入损坏 DB 行为对照；并发 append 不损坏 | 008、009、032 |
| OCCX-044 [P1/M] | 互操作与性能基线：与原版同 CODEX_HOME 互换使用全场景、启动/help/TUI 首帧/长会话 RSS 同机同法对照、真实门禁扩面（真实模型回合） | bench/perf 口径、windows_gate 骨架 | 对照脚本 | BENCH 式报告，输的指标也写；RSS<1G 红线验证 | 022、015、020 |


## 6. P2 完整表面（OCCX-045 – 062）与 P3 长尾（OCCX-063 – 074）

### 6.1 P2

| 编号 | 任务 | 复用 ococ | 新写 | 验收 | 依赖 |
|---|---|---|---|---|---|
| OCCX-045 [P2/XL] | plugin 本地加载：.codex-plugin/plugin.json manifest、包内 skills/MCP/hooks/apps 注入、plugin 子命令本地部分、list_available_plugins_to_install/request_plugin_install 工具 | plugin hook 分发小核、skills/MCP 接线 | manifest/loader 本体（core-plugins 原版 49k 行，只做行为面） | 本地 plugin fixture 加载对照 | 027、030、031 |
| OCCX-046 [P2/L] | permission profiles：命名 profile（:read-only/:workspace）、[permissions.*] TOML（extends/filesystem/network/credentials）、default_permissions、granular 五子开关全量 | permission 引擎、config loader | profile 求值 | profile 矩阵用例对照 | 018、023 |
| OCCX-047 [P2/XL] | Bedrock/GCP provider：aws-auth 凭据链、Bedrock/GCP 端点与模型、bedrockApiKey/bedrockAccessKeys AuthMode | credential_chain 机制（AWS/ADC） | provider 本体 | mock 端点 + 报错文案对照 | 024、026 |
| OCCX-048 [P2/L] | 其余 AuthMode：chatgptAuthTokens（宿主供 token + refresh server request）、headers、agentIdentity、personalAccessToken；--with-access-token、CODEX_ACCESS_TOKEN | oauth 机制 | 各模式装配 | mock 宿主对照；login 表面对照 | 012、038 |
| OCCX-049 [P2/L] | memories：提取/引用/citation、memories 目录与 DB、/memories 设置面、debug clear-memories | home_memory 概念、sqlite 引擎 | 提取管线与引用形态 | 记忆写入/引用 fixture 对照 | 032、038 |
| OCCX-050 [P2/XL] | marketplace：add/upgrade/remove、远程目录、installed_marketplaces、plugin 安装/物化/校验 | repository_cache 机制 | marketplace 本体 | 本地 marketplace fixture 全流程对照 | 045 |
| OCCX-051 [P2/XL] | app-server 长尾方法：realtime、prediction、sample、project/threadSection、attachment、search stream、externalAgentConfig import、userVerification、attestation、bedrock/gcp setup 等 experimental 面 | acp 骨架 | 方法实现 | 方法覆盖率表更新；experimental 协商拒绝/接受对照 | 038 |
| OCCX-052 [P2/XL] | TUI 新表面：agents overview/command center、side conversation（/side /btw）、recap、export markdown、raw scrollback、worktree 会话、background terminals（/ps /stop）、config panel、warnings 面板、usage/analytics 面 | mini/dialog 机制、worktree plumbing | 各表面状态机 | 截图对照分批 | 035、033 |
| OCCX-053 [P2/L] | slash 66 命令全语义：inline args 25 个、side 可用 16 个、任务中 queue/disable 策略表、剩余命令后端补齐（presets/import/hooks/worktree/app/cd/pwd/title/rollout 等） | tui_slash 注册表结构 | 命令后端 | 弹窗顺序/描述截图对照；逐命令分发单测移植 | 020、052 |
| OCCX-054 [P2/L] | execpolicy 高级与网络策略：rules 目录层级、amend 冲突处理、network-proxy 策略接入 sandbox（域名/端口策略）、external-sandbox 形态 | shell_analysis、sqrequest 代理经验 | 策略引擎 | 网络策略矩阵对照 | 017、018 |
| OCCX-055 [P2/XL] | cloud/remote-control：--remote 全语义、remote-control experimental、daemon 远程面、cloud 选项（agents 内）、tcp-tunnel 基础 | websocket/http 骨架 | 远程协议面 | 录制回放对照；占位报错对照先行 | 039 |
| OCCX-056 [P2/L] | 安装与更新渠道：standalone 布局（packages/standalone/releases+current、~/.local/bin、install.lock、prune、auto-update）、update 子命令、CODEX_MANAGED_BY_* 探测、npm/homebrew/winget 自有渠道形态（不冒充官方） | release/install.sh 骨架 | 布局与更新逻辑 | 隔离 HOME 安装/升级/回滚对照原版布局 | 022 |
| OCCX-057 [P2/XL] | macOS arm64：原生构建、Seatbelt .sbpl sandbox、keyring、TUI 行为对照、app 子命令占位（仅 macOS/Windows） | platform/C stubs、CI macos 矩阵 | Seatbelt 策略生成 | macOS 门禁；sandbox 三组脚本对照 | 017、022 |
| OCCX-058 [P2/XL] | Windows x64：mingw 构建、ConPTY、windows sandbox、keyring、路径/凭据布局（ProgramData requirements）、TUI conhost/Windows Terminal 对照 | pty ConPTY、spawn/term stubs、CI windows 矩阵 | Windows sandbox 与表面 | Windows 门禁（ConPTY TUI+工具轮） | 017、022 |
| OCCX-059 [P2/M] | Linux arm64 原生构建与发布、glibc 地板 aarch64 校验（GLIBC_FLOOR 覆盖） | CI arm 矩阵 | 目标适配 | arm64 artifact 门禁 | 022 |
| OCCX-060 [P2/L] | SDK 兼容与 schema 生成：app-server generate-ts/generate-json-schema、原版 TS/Python SDK 全样例直连 occx 验证、SDK 文档 | openapi 生成思路 | schema 生成器 | 原版 SDK examples 对 occx 全跑；schema 文件结构对照 | 038、051 |
| OCCX-061 [P2/M] | 遥测面：analytics/otel/feedback/statsig 配置与默认行为、feedback 子命令面、notice 机制 | config 骨架 | 遥测装配 | 默认行为与开关逐项对照（默认不外发用户数据超出原版行为） | 023 |
| OCCX-062 [P2/M] | 隐藏命令：responses-api-proxy、execpolicy check、git-credential、debug trace-reduce、migrate-nfs-db、sandbox uninstall 全语义 | cli 解析手法 | 各命令本体 | 隐藏 help 不可见性 + 基本行为对照 | 042 |

### 6.2 P3

| 编号 | 任务 | 复用 ococ | 新写 | 验收 | 依赖 |
|---|---|---|---|---|---|
| OCCX-063 [P3/XL] | guardian 自动审批：审查员模型调用、allow/deny 终局、assessment 生命周期、guardian-context 组装 | 审批骨架、Responses 通道 | guardian 本体 | 审批场景矩阵对照 | 037、046 |
| OCCX-064 [P3/XL] | realtime/voice/pets/Dot/presets/daybreak/ide context/import from Claude Code：逐项评估后实现或明示不做 | ai_speech 等概念零件 | 各表面 | 逐项决策记录 + 已做项截图对照 | 052、053 |
| OCCX-065 [P3/XL] | code-mode 完整面：JS 运行时等价物评估（原版 v8/deno_core）、exec/wait 公共工具、与 ococ codemode 语义差异专项核 | codemode*.ml（形态待核） | 运行时等价层 | code-mode 用例对照；不做则登记差距 | 034 |
| OCCX-066 [P3/XL] | apps/connectors、browser_use/computer_use 配置与工具面 | browser_* 零件概念 | 连接器面 | 配置与占位行为对照先行 | 045、051 |
| OCCX-067 [P3/L] | network-proxy 完整策略、mxc-sandbox、external-sandbox 全形态、sandbox 网络代理命名空间细节 | sqrequest 代理 | 策略本体 | 网络矩阵扩面对照 | 054 |
| OCCX-068 [P3/XL] | ext 扩展剩余面（15 个 ext crate 对应行为：goal/guardian/memories/mcp/skills/web-search 等已覆盖外）与 memories v2 | 各对应机制 | 扩展行为面 | ext 清单逐项销账 | 049、063 |
| OCCX-069 [P3/L] | 单文件形态探索：OCC_STATIC musl 静态、sqrequest 内嵌/自解压、或明示伴随文件为永久已知差异 | android musl-static 先例 | 静态链接适配 | 结论写入对齐规范；若做成，单文件门禁 | 022 |
| OCCX-070 [P3/L] | 签名/公证、真交叉编译、DotSlash 文件、app-server bundle 独立 artifact | release 骨架 | 签名与交叉工具链 | release 资产清单与原版对照 | 056、057、058 |
| OCCX-071 [P3/L] | Android/Termux：glibc 复用包 patchelf 路径、musl-static 正式包、termux 门禁 | android.yml 整套 | Codex 表面适配 | termux-docker 门禁 | 069、059 |
| OCCX-072 [P3/S] | Bazel 双构建等价物评估（大概率不做） | 无 | 决策记录 | 理由入文档 | 001 |
| OCCX-073 [P3/L] | 上游跟随：新版本 diff 普查、按表面分批吸收、基线滚动（HEAD+二进制版本更新流程） | UPSTREAM 方法论 | 每批吸收工作 | 每批差距审计更新 | 001、002 |
| OCCX-074 [P3/L] | 差距销账：conformance 用例扩面、snapshot 通过率、方法覆盖率、已知差距清单逐条关闭或明示不做、证据化进度估计更新 | GAP-AUDIT 方法 | 审计本体 | 审计报告数字带口径发布 | 全部 |

任务总数：74 项（P0 22 项、P1 22 项、P2 18 项、P3 12 项）。

## 7. 首个大节点（可验收的最小闭环）

**定义**：在 Linux x64 上，一个名为 `codex`（待 §8-1 拍板）的 OCaml 二进制（+ `sqrequest` 伴随），在隔离 `CODEX_HOME` 下完成以下闭环，且每步有差分证据：

1. `--help`/`--version`/未知参数与原版逐字一致（首批 conformance 用例全绿）；
2. 读 `config.toml`（分层+profile 文件+项目 trusted+-c 覆盖）与 `auth.json`，`login` 三流之一真实登录成功（或 API key 路径），`login status` 输出对照；
3. `codex exec --json "hi"` 经 Responses 主线（ChatGPT 后端或 API key）完成一轮真实回合，JSONL 事件逐字段对照原版同场景结构，工具调用至少覆盖 `exec_command`（sandbox workspace-write 下写区内成功、区外被拒）与 `apply_patch` 各一次，审批走通 approve/deny；
4. 会话 rollout 写入标准目录，`exec resume` 可续；同一 `CODEX_HOME` 交给原版二进制能 resume 该会话，反之 occx 能 resume 原版会话；
5. 交互 TUI 最小面：inline viewport 启动、composer 输入、流式回复上屏、approval overlay、ctrl+c/esc/tab/enter 语义，PTY 截图与原版同尺寸对照；
6. `codex app-server` stdio 最小闭环：原版 TS SDK 直连 occx 跑通 startThread + runStreamed，approval server request 走通；
7. release 构建产出 `codex`+`sqrequest`，真实门禁（mock 回合+工具真执行+PTY TUI）PASS，RSS 峰值记录在案且 < 1G。

对应任务：OCCX-001–022 的核心子集（001、002、003、004、005、006、007、008、010、012、013、014、015、016、017、018、019、020、021、022；009 的 state_5 可在节点内只做最小镜像或 JSONL-only 降级先行，011 补全脚本可后置到节点验收后一周内补齐——此处不编造工期，仅标顺序）。节点验收材料：conformance 报告、JSONL/JSON-RPC 录制对照、PTY 截图对、互操作 resume 证据、门禁日志、差距清单更新。未达项如实登记，不以「能跑」代替对照。

## 8. 风险与决策点（需用户/muse 拍板）

| # | 决策点 | 选项与建议 | 不拍板的默认 |
|---|---|---|---|
| 8-1 | 二进制名 `codex` vs `occx` | 建议 `codex`（1:1、help 逐字）；`occx` 利并存但系统性偏离。安装目录与 CODEX_HOME 隔离方案随之定 | 按 `codex` 推进，改名成本集中在 OCCX-003/022 |
| 8-2 | 版本基线冻结方式 | 源码 HEAD 52baeae + 原版二进制版本双冻结；滚动节奏（每版跟随 vs 里程碑跳版）待定 | 冻结当前基线，P0 期间不滚动 |
| 8-3 | feature 面范围 | 默认 feature 集为 1:1 对象；experimental 占位。附带：multi-agent 选 v1 还是 v2 先行（按默认 feature 实测决定，OCCX-033 前确认）；code-mode/voice/pets 等是否进范围（P3 清单） | 默认面全做、experimental 占位、multi-agent 按默认实测选一套 |
| 8-4 | app-server/SDK 范围 | 建议 app-server 必做（SDK/桌面集成全靠它，原版 SDK 直连是验收捷径）；自研 SDK 降级为兼容验证。附带：ACP 表面做不做（默认不做，与完全照抄冲突） | app-server P0 最小+P1 扩面；不自研 SDK；不做 ACP |
| 8-5 | sandbox bwrap 依赖 | 外部依赖系统 bwrap（探测+缺失报错/降级对照原版）vs 自带 bwrap helper 二进制（原版 release 单独构建并校验 digest）vs 自研 Landlock 路径（legacy 形态，不推荐为主线）。seccomp 需 C stubs 无争议 | 先外部探测调用，发布包阶段评估自带 |
| 8-6 | auth 范围 | P0 只做 ChatGPT OAuth + API key + device；keyring P1；其余 6 种 AuthMode P2。ChatGPT 后端非公开 API，header 漂移风险靠录制对照+真实冒烟兜底 | 按此分期 |
| 8-7 | 平台范围 | Linux x64 先行；macOS/Windows/arm64 P2；Android/musl P3。Windows sandbox 与 Seatbelt 都是独立子系统，不提前承诺 | 按此分期 |
| 8-8 | 模型目录数据来源 | 内置 models.json 数据照抄（722K，许可 Apache-2.0 仓内文件）+ 远程刷新；还是自建目录靠远程拉取。影响 debug models 逐字对照可行性 | 照抄数据并注明来源，刷新策略照原版 |
| 8-9 | sqrequest 伴随差异 | 接受两文件发布包为已知差异（登记规范），还是投入单文件化（P3 OCCX-069）提前 | 先接受差异，P3 再议 |
| 8-10 | 与 ococ 共存方式 | 同分支新入口共存（codex_* 模块、双二进制）vs 分叉后删 opencode 表面。影响体积（单库链接带入全部表面）与旧测试去留 | 同分支共存起步，量测体积后再决定拆库/删减 |

主要风险（非决策、需工程兜底）：

- **TUI scrollback reflow**（最高风险）：notty 整屏 image 模型与 ratatui inline viewport 的 resize rewrap、active cell 增量更新、footer 高度变化光标定位无现成答案，须新写并在 tmux/kitty/wezterm/Windows Terminal 逐个验证（OCCX-020/036）。
- **事件模型翻译丢语义**：三表面共用 Codex 事件、翻译只在 provider 边界的决策（§1.2-2）若中途反悔，改造量翻倍，须 P0 定死。
- **ChatGPT 后端漂移**：非公开 API，originator/beta/session 头随版本变；录制对照 + 真实冒烟 + 基线冻结三件套兜底。
- **单库耦合体积**：新入口链接整库会带入 opencode 表面；先以死代码消除量测，再决定拆库粒度（OCCX-003/022 量测点）。
- **SQLite 版本**：系统 sqlite3 不受控，原版要求 bundled ≥3.54；版本校验 + JSONL-only 降级（OCCX-009），必要时捆绑二进制（Windows/Android 已有先例）。
- **HTTP/1.1 vs h2**：sqrequest 只做 HTTP/1.1（ALPN 仅 http/1.1），OpenAI/ChatGPT 端点已实证可用；长会话/并行工具下连接复用差异需在 OCCX-014/044 实测。
- **规模误判**：不要用 ococ 资产行数估排期；C 范围覆盖率约 5% 的口径提醒新写主体占比。所有阶段出口以差分证据为准，不以行数进度为准。

## 9. 差分对拍体系

沿用 ococ 已验证的方法论（461/461 用例字节一致、46/46 help 一致的 conformance 经验），换对照对象为 Codex：

1. **双对照源**：源码 HEAD `52baeae` 读作纯文本核对 + 原版二进制作行为对照（版本/体积存档，OCCX-001）。每段先核对行为，再实现、测试、汇报。
2. **conformance 目录组织**（建议布局，落在 occx 分支 `conformance/codex/`）：
   - `cases/`：无副作用 argv 用例表（help/version/未知 flag 与子命令/completions/参数校验错误/debug paths），每例比 stdout、stderr、退出码三者逐字，单例超时，临时 `CODEX_HOME` 隔离；
   - `golden/help/`：全部可见+隐藏子命令 help 快照（源头可对照 cli/src/snapshots）；
   - `golden/exec-jsonl/`：mock provider 固定输出下的 JSONL 录制（8 事件/13 item 逐字段）；
   - `golden/app-server/`：JSON-RPC 录制回放（initialize/thread/turn/approval 全流程脚本）；
   - `golden/pty/`：同终端尺寸（80x24/120x40）同 fixture 的 PTY 截图对（原版 vs occx）；
   - `golden/rollout/`：rollout 行样本与互操作 resume 证据；
   - `golden/config/`：config.toml 解析 dump 对照与写回 diff；
   - 已知未覆盖差异写在 harness 头部与差距审计，不藏；带时间戳/uuid 的输出走结构对照而非逐字比，并注明归一化规则。
3. **golden fixtures 冻结**：P0 先冻结 help/exec JSONL/app-server 最小脚本/rollout 样本四组，变更须走基线滚动流程（OCCX-073），不随手更新期望值迁就实现。
4. **原版测试资产移植**：tui 1,670 个 insta snapshot 分批转对照用例（OCCX-036）；core/app-server suite 断言语义移植为 OCaml 测试（`test_cx_*` 前缀）；cli 27 个 snapshot 作 help golden。未移植部分在差距清单明示。
5. **原版 SDK/test-client 直连**：TS/Python SDK 与 app-server-test-client 直接连 occx，是 app-server 协议 1:1 的最强验收（OCCX-021/038/060）；exec JSONL 用原版 TS 类型校验。
6. **真实门禁**：CI stage 后跑隔离 profile 的 mock Responses 回合 + shell 工具真执行 + PTY TUI 渲染/输入/回复上屏 + 真实模型回合；超时/无输出即 FAIL（OCCX-022/044）。
7. **差距审计与进度口径**：维护 GAP-AUDIT 式文档：conformance PASS 数、snapshot 通过率、app-server 方法覆盖率（200 中已实现数）、slash 命令覆盖（66 中已实现数）、已知差距逐条登记；进度估计必须带证据与口径，输的指标也写（如待命 CPU、体积、单文件差异）。
8. **批次化并发 + 串行集成**：按 A/B/C/D 四线并发小节、串行集成/测试/提交/汇报；禁止原创表面、禁止误删原版功能（grep 不到不等于原版没有，先核对再动）；本地只跑改动相关测试，全量 `dune runtest` 在 CI（继承 ococ 约束）。

---

附：八份盘点报告索引（同目录）：ococ-A-cli-config-provider.md、ococ-B-core-tools.md、ococ-C-tui-server.md、ococ-D-storage-build-test.md、codex-A-cli-config-provider.md、codex-B-core-tools.md、codex-C-tui-exec-appserver.md、codex-D-arch-storage-build.md。
