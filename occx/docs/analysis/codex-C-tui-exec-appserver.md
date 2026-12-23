# Codex 范围 C 分析：TUI / exec / app-server / SDK（对照 ococ C 报告）

> 对照仓 `~/workspace/codex` HEAD `52baeae`（2026-12-23，浅克隆）；ococ 侧见 `ococ-C-tui-server.md`。
> 行数为实测 `.rs` 行数；"prod~"为剔除 `*_tests.rs`/`tests/` 后的粗估。只读盘点，未改任何仓库。

## 0. 结论先行（对 ococ C 报告假设的修正）

1. **规模远超 ococ C 报告的预期**：`codex-rs/tui` 生产代码约 **399k 行**（总 678k，含 279k 测试、1670 个 snapshot 文件），是 ococ 全部 TUI+mini（107k）的近 4 倍。`app-server` 生产约 65k + `app-server-protocol` 32k + transport/client/daemon 约 29k；`exec` 本体反而小（生产 6.7k），因为它复用 app-server client。
2. **TUI 形态判断基本成立但已复杂化**：仍是 inline viewport + 历史进终端 scrollback（`tui/src/tui.rs:514` "inline viewport; history stays in normal scrollback"），ococ mini 路线仍是对的地基；但 overlay/owned transcript 会进 alternate screen，且新增 sidebar、agents overview、side conversation（/side /btw）、pets、voice、daemon/remote-control、config panel 等大量表面，mini 只能覆盖核心对话面。
3. **slash 命令 66 个**（`tui/src/slash_command.rs` enum，顺序即弹窗呈现顺序），远多于 ococ C 报告列的十余个；含 /presets /daybreak /ide /keymap /vim /memories /import /hooks /worktree /app /recap /voice /goal /agents /dot /export /raw /tui /daemon /rc /warnings /cd /pwd /usage /title /statusline /pets /apps /plugins /rollout /ps /stop 等新面。
4. **app-server 是主协议面且巨大**：client request **200** 个、server request **8** 个（approval/elicitation/dynamic tool/auth refresh/attestation）、server notification **89** 个（`app-server-protocol/src/protocol/common.rs` 四张定义表）；schema 目录 1188 个文件（JSON schema + TS 类型预生成）。TS/Python SDK 都已改为 **app-server 客户端**（TS `sdk/typescript/src/cli.ts` spawn `codex app-server`），不再是 exec --json 包装。occx 若只做 exec 而不做 app-server，SDK 与桌面端集成全断。
5. **exec JSONL schema 已冻结可照抄**：8 种顶层事件、13 种 item 类型（`exec/src/exec_events.rs`，带 TS 类型导出），是本范围最容易做到字段级 1:1 的部分。

## 1. Codex 侧清单表

| crate/路径 | 职责 | 规模（prod~/总行） |
|---|---|---:|
| `codex-rs/tui` | 交互 TUI：app 状态机、chatwidget、bottom_pane（composer/approval/picker）、history_cell、transcript、markdown、keymap、主题 | 399k / 679k，1529 文件，1670 snapshot |
| `codex-rs/exec` | `codex exec` 非交互：CLI、human/JSONL 双输出、resume/fork/review 子命令 | 6.7k / 17.8k |
| `codex-rs/app-server` | JSON-RPC 服务端：thread/turn/item、config、account、plugin、fs、command/exec、realtime 等 request processors | 65k / 243k |
| `codex-rs/app-server-protocol` | 协议类型与四张方法定义表、JSON schema/TS 生成（schema/ 1188 文件） | 32k / 44k |
| `codex-rs/app-server-transport` | stdio / unix socket / websocket（含压缩）/ remote-control transport | 11.5k / 19.7k |
| `codex-rs/app-server-client` | Rust 客户端（TUI/exec 共用，含 in-process 形态） | 8.9k / 14.5k |
| `codex-rs/app-server-daemon` | 本地后台 daemon 生命周期（/daemon、remote control） | 8.8k / 13.4k |
| `codex-rs/app-server-remote-client` / `-test-client` | 远程客户端 / 测试客户端 | 1.9k / 3.9k |
| `codex-rs/exec-server` + `-protocol` + `-cli` | `codex exec-server`：JSON-RPC 子进程/PTY/文件系统执行器（独立二进制 codex-exec-server，arg0 分发 sandbox） | 42k+2.9k / 88k |
| `codex-rs/protocol` | core 协议类型（models、items、approvals、config types 等，三表面共用） | 32k / 38k |
| `codex-rs/cli` | 顶层命令面分发（exec/app-server/exec-server/mcp-server 等入口） | 29k / 49k |
| `codex-rs/ansi-escape` | ANSI 转义小工具 | 66 / 142 |
| `codex-rs/terminal-detection` | 终端识别（TERM_PROGRAM 等） | 540 / 1.5k |
| `sdk/typescript` | @openai/codex-sdk：Codex/Thread/runStreamed，底层 spawn app-server | src 16 文件 |
| `sdk/python` | openai_codex：sync/async Codex、thread/turn、login、goal，generated 模型 | src/openai_codex 约 20 模块 |

TUI 内部大头：`src/app/` 200k（含测试）、`src/chatwidget/` 105k、`src/bottom_pane/` 93k（chat_composer.rs 单文件 12.8k、textarea.rs 5k）、`src/transcript_view/` 26k、`src/history_cell/` 14k、`src/markdown_render.rs` 3.7k、`src/keymap.rs` 5k、`src/resume_picker.rs` 8.6k。依赖 ratatui + crossterm（bracketed-paste、kitty keyboard base-layout-key）。

## 2. 用户可见面清单

### 2.1 TUI 布局与交互

- **形态**：inline viewport，历史 cells 追加进原生 scrollback（原生选择/滚动）；底部 bottom pane = composer + statusline/footer；overlay（picker/approval/transcript）可进 alternate screen（`tui.rs` alternate_screen、owned transcript）。
- **history cells**（`history_cell/`）：user/agent message、reasoning、exec（命令+输出折叠）、patch diff、MCP tool、plan、hook、approval、search、notices/warnings、session header 等约 20 类 cell。
- **composer**（`bottom_pane/chat_composer.rs`+`textarea.rs`）：多行编辑、vim 模式、paste burst 折叠、@ 文件 mention（mentions_v2）、/ 命令弹窗、$ skill、! shell、图片粘贴、历史、外部编辑器、queue/steer、pending input preview。
- **approval overlay**（`bottom_pane/approval_overlay.rs`）：命令/补丁/权限审批、pending thread approvals（多 thread 待批队列）、auto-review denial 重试（/approve）。
- **picker 家族**（list_selection_view/multi_select_picker）：model+effort、permissions、resume（8.6k 行）、theme、statusline、title、keymap、pets、experimental features、memories、hooks browser、plugins/apps、config panel。
- **statusline/footer**：可配置 items（/statusline、/title）、goal 状态、rate limits、token usage、effort 指示；/status 状态卡。
- **主题**：assets/themes 下 .tmTheme 语法主题（ada/babbage/curie/cushman/dali/davinci…）+ /theme 选择；styles.md 约定。
- **键位**：keymap.rs 5k 行、/keymap 可重映射、/vim 开关；ctrl+c/esc 中断、tab queue、enter steer 等（以 keymap 默认表为准逐项对照）。
- **新表面（ococ 无对应物）**：agents overview/command center（/agents、/subagents）、side conversation（/side /btw）、Dot（/dot）、voice（/voice、realtime）、pets（/pets）、daemon+remote control（/daemon /rc）、presets（/presets）、daybreak、ide context（/ide）、import from Claude Code（/import）、recap、export markdown、raw scrollback 模式、worktree 会话、background terminals（/ps /stop）、warnings 面板、usage/analytics。
- **onboarding**：`src/onboarding/` 7.2k（登录/信任目录等首启流）；empty state 动画、tooltips。

### 2.2 Slash 命令（66 个，弹窗顺序）

model, presets, daybreak, ide, permissions, keymap, vim, setup-default-sandbox, experimental, approve, memories, skills, import, hooks, review, rename, new, archive, delete, resume, fork, worktree, app, init, compact, config, recap, plan, voice, goal, persistent, agents, dot, side, btw, copy, export, raw, tui, diff, mention, status, daemon, rc(remote), warnings, cd, pwd(cwd), usage, debug-config, title, statusline, theme, pets(pet), mcp, apps, plugins, logout, quit, exit, feedback, rollout, ps, stop(clean), clear, test-approval, subagents, debug-m-drop, debug-m-update。支持 inline args 的 25 个、side conversation 内可用的 16 个、任务中 queue/disable 策略各有表（slash_command.rs）。

### 2.3 exec 输出

- CLI（`exec/src/cli.rs`）：prompt 参数 + stdin 合并、--json、-o/--output-last-message、--output-schema、--ephemeral、--ignore-user-config、--ignore-rules、--skip-git-repo-check、--color、-C/-m/-s/-a 等共享项；子命令 resume（id/--last/--all）、fork、review（--uncommitted/--base/--commit/--title）。
- JSONL 顶层事件（exec_events.rs）：`thread.started{thread_id}`、`turn.started{}`、`turn.completed{usage{input/cached/cache_write/output/reasoning tokens}}`、`turn.failed{error{message}}`、`item.started/updated/completed{item}`、`error{message}`。
- item 类型（13）：agent_message{text,phase?}、reasoning{text}、command_execution{command,aggregated_output,exit_code,status}、file_change{changes[{path,path_uri?,move_path_uri?,kind}],status}、mcp_tool_call{server,tool,arguments,progress?,result,error,status}、tool_call{tool}、function_call_output{name}、hook_prompt、sub_agent_activity{kind}、collab_tool_call{tool,sender/receiver ids,prompt,agents_states,status}、web_search{call_id,query,action,results?}、todo_list{items}、error{message,severity?}。
- human 输出：同事件流的人类 cell 渲染（event_processor_with_human_output.rs）。

### 2.4 app-server 方法面

- transport：stdio（默认）/ unix:// / ws:// / off；daemon 与 remote-control、proxy 子命令（cli main.rs AppServerCommand）。
- client request 200 个，按域：thread 全生命周期与 queue/goal/attachment/section/search/realtime/sample/prediction/memory（约 70）、account/login/rateLimits/usage（约 25）、plugin/marketplace/app/skills/hooks（约 25）、fs 全套（10）、config 读写（6）、model/modelProvider（7）、mcpServer（6）、command/exec + process（9）、environment/remoteControl（9）、project/threadSection（11）、turn（start/steer/interrupt/settings）、review/start、fuzzyFileSearch（4）、experimentalFeature、permissionProfile、collaborationMode、feedback、externalAgentConfig import、windowsSandbox、initialize、server/diagnostics、userVerification（5）等；大量标 experimental，需 initialize 时 experimentalApi 协商。
- server request 8 个：item/commandExecution/requestApproval、item/fileChange/requestApproval、item/permissions/requestApproval、item/tool/requestUserInput、mcpServer/elicitation/request、item/tool/call（dynamic tool）、account/chatgptAuthTokens/refresh、attestation/generate。另有 approval replay（重连重放待批）、humanCommand checkpoint 等语义（app-server/README.md）。
- server notification 89 个：thread/turn/item 生命周期与 delta（agentMessage/plan/reasoning/commandExecution output/fileChange patchUpdated）、tokenUsage、goal/queue/settings/status 变化、mcp startup/oauth、account/rateLimits、fs/changed、realtime 全套、warning/deprecation/configWarning 等。
- 序列化作用域：每方法声明 Global/GlobalSharedRead/Thread/ThreadPath/CommandExecProcess/Process/FuzzyFileSearchSession/FsWatch/McpOauth 等串行化域（common.rs ClientRequestSerializationScope）——并发语义是协议的一部分。
- schema 导出：app-server-protocol/schema 下 JSON schema + TS 类型预生成 1188 文件；SDK generated 模型由此来。

### 2.5 SDK

- TS：`new Codex().startThread()/resumeThread(id)`、`thread.run/runStreamed`（events/items 类型）、functionTools（实验）、appServer 相关选项；底层 spawn `codex app-server`。
- Python：sync/async 双 API、thread_start/list/resume/fork/archive、login（api key/ChatGPT/device code）、goal、structured output、generated 模型、17 个 examples。

## 3. 与 ococ C 报告对照映射

| Codex 面 | ococ 对应 | 复用评级 | 差距/风险 |
|---|---|---|---|
| inline viewport + scrollback cells | mini/mini_live/mini_service（9.8k） | 改造复用（地基） | Codex 有 overlay alt-screen、transcript_view 26k、resize reflow；mini 只覆盖核心对话，overlay 体系新写 |
| composer/textarea | tui_input（2.9k） | 改造复用 | Codex composer+textarea 约 18k：vim、mentions_v2、paste burst、effort 指示等逐项补 |
| approval overlay | mini_service permission 状态机 + tui_live footer | 改造复用 | 多 thread pending approvals、execpolicy 前缀、auto-review/human checkpoint 语义新写 |
| picker 家族 | tui_dialog select 机制（4.4k） | 改造复用 | picker 种类约 15 种、resume picker 单独 8.6k；内容全换 |
| markdown/diff 渲染 | tui_message 内核 + tui_feature diff | 改造复用（先抽模块） | Codex markdown_render 3.7k+子目录 5k、diff_render；快照级对齐需逐项校 |
| keymap/theme/statusline | tui_keybind 结构/tui_theme token | 基本重写 | /keymap 可重映射、.tmTheme 解析、statusline/title 可配置 items 全新 |
| slash 66 命令 | tui_slash 注册表结构 | 基本重写 | 命令集、inline args、during-task 策略、side 可用集全换；约半数命令后端功能 ococ 无对应（voice/pets/dot/daemon/rc/import/presets…） |
| agents/side/voice/pets/daemon 等新表面 | 无 | 新写或裁剪决策 | 严格 1:1 则全做；建议清单里单列 P2 并请用户裁剪范围 |
| exec CLI + human 输出 | run_cmd 骨架（1.6k） | 改造复用 | flag 面、resume/fork/review、退出码重写 |
| exec JSONL schema | run_cmd json 渲染结构 | 改造复用 | schema 照 exec_events.rs 逐字段实现；item 13 类与 core 事件映射是主要工作 |
| app-server 方法层（200+89+8） | acp.ml framing/分发骨架（3.5k） | 骨架改造、方法层新写 | 本范围最大净新增：thread/turn/item 模型、approval server request+replay、序列化域、experimental 协商、schema 生成 |
| app-server transport | websocket.ml + http_server 骨架 | 改造复用 | unix socket、ws 压缩、daemon/remote-control 新写 |
| exec-server（子进程执行器） | pty/shell 零件（B 范围） | 基本新写 | JSON-RPC process/fs/sandbox 分发、arg0 形态；与 core/sandbox 强耦合 |
| SDK TS/Python | 无（ococ 无 SDK） | 新写（或只保证协议兼容） | 若 app-server 协议 1:1，原版 SDK 可直接连 occx——这是验收捷径；自研 SDK 另列 |
| terminal 探测/ANSI | tui_notty 能力探测、tui_graphics | 直接/改造复用 | terminal-detection 仅 540 行，ococ 探测更厚；删 OSC7501 |
| REST server/Web UI（ococ 27k+3.8k） | — | 弃（同 C 报告） | Codex 无此面；app-server daemon 不是 Web UI |

复用率修正：ococ C 报告估 25–35% 是对 ococ 资产的利用率；对 Codex 本范围生产代码（TUI 399k + app-server 族约 126k + exec 7k + exec-server 45k ≈ 577k 行）而言，ococ 可复用内核（mini+input+dialog+markdown/diff 内核+acp 骨架+notty）约 20–30k 行量级，**覆盖率只有约 5%**。排期必须按"新写主体 + 内核复用"算，不能按复用率乐观估。好消息是 Codex 测试/snapshot 资产极厚（TUI 1670 snapshot、app-server 测试 178k 行），可作对照 oracle 移植。

## 4. 任务清单条目

### P0（骨架与契约，先行）
- C-P0-1 事件模型定版：三表面共用 Codex thread/turn/item 事件（protocol crate 类型为准），与 core 范围共同冻结；验收：类型清单与 protocol/src 对照表。
- C-P0-2 exec JSONL：按 exec_events.rs 实现 8 事件/13 item 序列化；验收：与原版同 prompt 的 JSONL 逐字段对照（mock provider 固定输出），schema 用原版 TS 类型校验。
- C-P0-3 exec CLI 面：flag/resume/fork/review/help 文案；验收：help 字节对照 + 参数错误对照。
- C-P0-4 app-server 最小闭环：stdio transport + initialize 协商 + thread/start、turn/start/steer/interrupt、item/turn/thread 通知、8 个 server request 中的 approval 三件套；验收：原版 TS SDK 连 occx 跑通 startThread+runStreamed；JSON-RPC 录制回放对照。
- C-P0-5 TUI 最小闭环：mini 地基上 inline viewport、composer、history cells（user/agent/exec/patch/reasoning）、statusline、ctrl+c/esc/tab/enter 语义；验收：PTY 截图与原版同尺寸对照（80x24/120x40）、scrollback 原生选择可用。
- C-P0-6 slash 框架 + 高频命令：注册表按 66 命令顺序与描述、/model /permissions /diff /status /new /resume /compact /review /init /plan /quit 先行，其余占位报错文案对照；验收：弹窗截图对照 + 命令分发单测移植。

### P1（完整对话面）
- C-P1-1 approval overlay 完整语义：execpolicy 前缀记忆、多 thread pending、auto-review denial、request_user_input、MCP elicitation 弹层；验收：PTY 交互脚本对照。
- C-P1-2 picker 家族：model/effort、permissions、resume、theme（.tmTheme 解析）、statusline/title 配置、keymap 重映射、vim 模式；验收：截图对照 + config 落盘对照。
- C-P1-3 markdown/diff 快照对齐：移植 Codex snapshot 用例（1670 中取对话相关子集）为 occx 对照测试；验收：snapshot 通过率报表。
- C-P1-4 app-server 方法扩面：thread 全生命周期、queue/goal、config、model、account、fs、command/exec、fuzzyFileSearch、skills/hooks/plugin 列表类；序列化域与 approval replay；验收：方法覆盖率表（200 中已实现数）+ 原版 app-server-test-client 对照。
- C-P1-5 transport 扩面：unix socket、websocket、daemon 生命周期；验收：三种 transport 同一录制脚本结果一致。
- C-P1-6 exec-server：process/fs JSON-RPC + arg0 分发（与 sandbox 范围联动）；验收：原版 client 连 occx exec-server 跑命令/PTY。
- C-P1-7 onboarding/首启流、directory trust、/status /usage /warnings 等信息面；验收：截图对照。

### P2（长尾与新表面，需用户裁剪确认）
- C-P2-1 agents overview/subagents、side conversation、Dot、voice/realtime、pets、presets、daybreak、ide context、import、recap、export、raw、daemon remote-control 全套、apps/plugins 市场面、memories 设置面。
- C-P2-2 app-server 长尾方法：realtime、prediction、sample、project/threadSection、attachment、search stream、externalAgentConfig、userVerification、attestation、bedrock/gcp setup 等 experimental 面。
- C-P2-3 自研 TS/Python SDK（若协议 1:1，原版 SDK 已可用，此项可降级为兼容性验证 + 文档）。
- C-P2-4 Windows TUI 行为对照（conhost/Windows Terminal、sandbox 提示）。

验收总原则：PTY 截图对照（同终端尺寸/同 fixture）、JSONL 与 JSON-RPC 录制回放逐字段对照、原版 SDK/test-client 直连 occx、snapshot 移植通过率；不以"能跑"代替对照。
