# occx 分析 B：ococ 的 agent 核心 / session / 工具 / 权限 / MCP / skills / plugins

> 只读盘点，基于 `~/workspace/ococ` 的 `occx` 分支现状（源自 main `bdf186a1`）。
> 本范围文件合计约 **94,658 行**（见下表逐项 wc -l）。
> Codex 一侧的工具名/格式为**预计对应**（凭 Codex 公开形态推断），克隆完成后必须以
> `~/workspace/codex` 的实际版本逐项核对，尤其是 multi-agent 工具名、rollout 条目类型、
> approval/sandbox 枚举值。ococ 一侧均为实测证据（路径+符号名）。

## 0. 总体判断

ococ 不是"有个 agent 雏形"，而是已经把 opencode 的核心链 1:1 复刻完：
agent 注册表、session/message 模型、runner（inbox/steer/queue/retry）、
provider 中立的 ai loop、工具注册表+执行循环、权限规则引擎、MCP 客户端
（stdio+remote+OAuth+elicitation）、skills 发现、plugin hooks、compaction
（本地摘要+provider 原生）、snapshot（git tree 捕获/恢复）、PTY、shell 静态分析。

对 occx 的含义：**执行引擎层（loop/tool 执行/权限求值/MCP 传输/PTY/shell 分析/
patch 应用）大面积可复用；语义层（session/message 的 JSON 形状、agent 定义、
system prompt 文本、工具名/schema/描述、权限动作名、存储格式）与 opencode
深度耦合，需要按 Codex 形态重写或加一层 Codex 语义外壳。**

一个特别有利的事实：ococ 的 `patch` 工具已经是 Codex 风格的
`*** Begin Patch` 语法 + freeform Lark grammar 声明（`lib/tool_patch.ml`，
`lib/tool_loop.ml:registry` 中 `~freeform:(Ai_freeform.Lark {grammar = Tool_patch.grammar})`），
且已有 OpenAI Responses 协议适配（`lib/provider_responses.ml` 2270 行、
`lib/responses_ws.ml` 1147 行，不在本范围但与核心强相关）——Codex 的
apply_patch 与 Responses 传输恰好是两块最难啃的骨头，ococ 都已有。

耦合程度定义：**高**=类型/JSON 形状/文案逐字对齐 opencode，换 Codex 语义需改结构；
**中**=机制通用但命名/默认值/事件名是 opencode 的；**低**=基本 provider/产品中立。

## 1. 模块清单表

### 1.1 Agent / 系统提示 / 指令

| 路径 | 职责 | 行数 | opencode 耦合 |
|---|---|---:|---|
| lib/agent.ml | Agent 注册表：`info`（id/model/system/instructions/mode/permissions/steps）、内置 build/plan/general/explore/compaction/title/summary、config overlay、默认权限 | 828 | 高（内置 agent 名、prompt 原文、`default_id="build"`） |
| lib/system_prompt.ml | 系统提示组装：baseline + 按 provider 的 prompt 变体（gpt/anthropic/kimi/meta/trinity…）、工具 guidance 注入 | 876 | 高（prompt 文本逐字 opencode，含 "running in OpenCode"） |
| lib/instructions.ml | AGENTS.md/CLAUDE.md 发现与合并、skills 扫描（SKILL.md）、`<available_skills>` guidance 渲染、skill 工具执行 | 3621 | 中（AGENTS.md 机制与 Codex 同源；CLAUDE.md 兼容、.opencode/.claude 根、guidance 格式是 opencode 的） |
| lib/instruction_builtins.ml | 内置指令片段（日期/环境等） | —（未单独计） | 中 |

### 1.2 Session / Message / 存储

| 路径 | 职责 | 行数 | opencode 耦合 |
|---|---|---:|---|
| lib/session.ml | `Session.t`：id/parentID/fork/revert/projectID/agent/model/cost/tokens/title/location/messages_rev | 531 | 高（字段名即 opencode Session.Info） |
| lib/message.ml | `Message.t` 变体：User/Assistant/System/Synthetic/AgentSelected…；`assistant_content`（Text/Reasoning/Compaction_part/Tool）、`tool_state` 四态 | 575 | 高（opencode session-message schema） |
| lib/message_json.ml | Message 的 JSON 编解码 | 1177 | 高 |
| lib/session_store.ml | 内存 store + backend 回调（load/list/save/remove）、懒加载、hydrate LRU（32 会话/~96MB）、list 过滤/排序/搜索 | 816 | 中（机制通用；过滤语义对齐 opencode Session.list） |
| lib/session_deep.ml | 深层 session 操作：admit/compaction 准入、revert、form、JSON 往返 | 1812 | 高 |
| lib/session_runner.ml | Runner：inbox（steer/queue）、prompt 准入/提升、step 循环、retry、title 生成触发、idle 标记 | 1064 | 中高（事件名/顺序对齐 opencode core runner；循环骨架通用） |
| lib/session_cmd.ml | session 命令面（create/fork/revert 等服务层） | 823 | 高 |
| lib/session_search.ml | session 全文/标题搜索 | 1404 | 中 |
| lib/session_asset.ml / session_blob.ml | 附件与 blob 存储（hash 内容寻址、只读发布） | 950 / 248 | 中 |
| lib/session_claim.ml | 跨进程 session 认领/锁 | 221 | 低中 |
| lib/session_diff.ml | session 文件 diff 汇总 | 201 | 中 |
| lib/session_execution.ml | 活跃执行登记（is_active，防 evict/中断） | 127 | 低 |
| lib/session_usage.ml / session_view.ml / session_environment.ml | 用量统计 / 视图投影 / 环境 | 185 / 182 / 20 | 中 |
| lib/sqlite_store.ml（范围外，强相关） | 以系统 sqlite3 CLI 子进程为后端的持久化（session/message 行+JSON 列） | ~2000+ | 高（schema 是 opencode 的；Codex 是 rollout JSONL，见 §4） |
| lib/snapshot.ml | git tree 快照：独立 snapshot 仓库 capture/files/diff/restore，支撑 revert | 837 | 中（机制可复用；Codex 无等价用户面，见 §4） |

### 1.3 Turn / AI loop / Runner 接线

| 路径 | 职责 | 行数 | opencode 耦合 |
|---|---|---:|---|
| lib/turn.ml | 单轮流式事件折叠：`event`、`finish_reason`、`usage`、text/reasoning slot、compaction 表示 | 859 | 中（provider 中立事件；字段对齐 opencode） |
| lib/ai_loop.ml | ai 包 loop 移植：pendingCalls/stepAssistant/stepMessages/nextRequest、tool 增删（tool_changes） | 826 | 中（`message`/`tool_call` 形状是 opencode ai schema） |
| lib/ai_core.ml | 纯决策核心：usage/cost、tool result 值、history 折叠、错误分类 | 3060 | 中 |
| lib/ai_executor.ml / ai_http_runtime.ml / ai_request_transport.ml / ai_llm_request.ml | 请求执行、HTTP 运行时、传输抽象、LLM 请求组装 | 532 / 808 / 106 / 205 | 中 |
| lib/ai_freeform.ml | OpenAI freeform/custom tool 编码（text/lark/regex grammar） | 562 | **低**（直接对 Codex apply_patch 有用） |
| lib/ai_tool_stream.ml / ai_async_tools.ml | 工具流式参数、异步工具 | 196 / 502 | 中 |
| lib/ai_media_jobs.ml / ai_media_outcomes.ml / ai_speech.ml / ai_job_outcomes.ml | 媒体/语音 job（Codex 基本不需要） | 2190 / 257 / 399 / 213 | 高（opencode 媒体面） |
| lib/runner_provider.ml | session runner 的真实 provider 接线：model_tools 过滤、工具注册表→模型声明、权限接线 | 6130 | 高（本范围最大接线文件，opencode 服务拆分） |
| lib/runner_routing.ml | 协议路由（多 provider、Responses socket 池等） | 4533 | 中高 |
| lib/runner_multistep.ml | 多步运行控制 | 223 | 中 |

### 1.4 工具层

| 路径 | 职责 | 行数 | opencode 耦合 |
|---|---|---:|---|
| lib/tool_loop.ml | 工具注册表（`definition`/`registry`/`find`）、执行循环、输入解码/校验、权限 authorize、结果 settle、codemode 分档 | 2848 | 中高（注册表机制通用；codemode/pinned/描述不可改写等是 opencode 语义） |
| lib/tool_bash.ml | `shell` 工具（bash 为旧权限别名）：超时（默认 2min/上限 10min）、persistent 进程、输出捕获/截断 | 1336 | 中（参数/文案 opencode；执行核通用） |
| lib/tool_edit.ml | `edit`/`write`/`patch` 三工具 + FileDiff、文件变更锁 | 1356 | 中高 |
| lib/tool_patch.ml | `patch`：`*** Begin Patch` 语法解析与应用、grammar、formatter 注入 | 1270 | **低中**（语法本就是 Codex apply_patch 同源） |
| lib/tool_read.ml | `read`：文本（行号前缀/分页 2000 行 50KB）/目录/图片/PDF | 1719 | 中（输出格式 opencode；图片/PDF 读取核可复用） |
| lib/tool_grep.ml / tool_glob.ml | `grep`/`glob`：委托 ripgrep 二进制，JSON 输出解析 | 627 / 449 | 低中（Codex 无此工具，但核可留作内部/可选） |
| lib/tool_task.ml | `subagent`（子 session、深度上限默认 2）/`question`/`todowrite` | 984 | 中高（子 agent 机制通用；工具形状 opencode） |
| lib/tool_web.ml | `webfetch`（逐跳权限检查的重定向）/`websearch`（provider 回调） | 2644 | 中 |
| lib/tool_hooks.ml | `skill`/`wait`/`cancel`/`request_secret` host-hook 工具 | 2202 | 高 |
| lib/tool_media.ml | `generate_image`/`generate_video` | 519 | 高 |
| lib/tool_namespace.ml / tool_namespace_wire.ml | 命名空间工具定义与 wire 编码（`namespace.name` 限定路径） | 1462 / 2850 | 中高（Codex 也有 namespace/MCP 命名，但规则不同） |
| lib/tool_schema_projection.ml | 工具 schema 投影（按 provider 裁剪） | 392 | 中 |
| lib/tool_output.ml | 工具输出截断/落盘 | 481 | 低中 |
| lib/tool_cd_classify.ml | `cd`/`classify`（机器/决策模型专用） | 603 | 高（Codex 无） |
| lib/tool_model_policy.ml / tool_updates.ml / tool_wire.ml | 模型工具策略 / 工具增删条目 / wire 小件 | 40 / 91 / 33 | 中 |
| lib/shell_analysis.ml | shell 静态分析：扫描每条简单命令（含嵌套替换/heredoc/重定向）→权限资源；POSIX+PowerShell；Opaque 判定 | 3516 | 中（机制极有价值；资源命名/策略对齐 opencode permissions.ts） |
| lib/shell_registry.ml / shell_result.ml / shell_cleanup.ml | shell 进程注册表/结果/清理 | 491 / 259 / 101 | 低中 |
| lib/pty.ml | PTY 会话（Unix forkpty + Windows ConPTY）、进程/job 管理 | 4407 | 低中（1:1 opencode PTY 语义，但 PTY 核通用） |
| lib/pty_socket.ml / pty_protocol.ml / pty_info.ml | PTY socket 协议 | 555 / 67 / 57 | 中 |

### 1.5 权限 / MCP / Skills / Plugins / Compaction

| 路径 | 职责 | 行数 | opencode 耦合 |
|---|---|---:|---|
| lib/permission.ml | 规则引擎：`effect=Allow/Deny/Ask`、`rule{action,resource,effect}`、通配匹配、reply Once/Always/Reject、saved approvals、managed policy、事件/store | 1237 | 中高（引擎通用；action 名/默认规则/文案 opencode） |
| lib/mcp.ml | MCP 客户端核：配置解码（oauth camelCase）、JSON-RPC stdio、tools/list+call、prompts/resources、elicitation（form+url）、roots、工具命名 `server_tool` | 4348 | 中（协议核通用；命名/配置形状 opencode） |
| lib/mcp_remote.ml | 远程 MCP（streamable HTTP/SSE、OAuth） | 3321 | 中 |
| lib/mcp_wiring.ml | MCP 接线：工具注册进 registry、prompt 命令、权限、重连 | 3028 | 中高 |
| lib/mcp_resilience.ml / mcp_skill.ml | 重连韧性 / MCP 与 skill 桥 | 224 / 421 | 中 |
| lib/skill_discovery.ml | 远程 skill 拉取（index.json→cache/skills/<sha1>） | 371 | 高（opencode 远程 skill 机制，Codex 无） |
| lib/skill_builtins.ml | 内置 skill 文本（opencode.md 等原文） | 1964 | 高（内容需全换） |
| lib/plugin.ml | Plugin 系统：发现/配置条目/模块解析（Node exports 语义）、hook 点表（aisdk/session/permission/push/shell/tool）、registry/trigger | 1316 | 高（opencode plugin 模型；Codex plugin 是 marketplace 包+hooks.json，完全不同） |
| lib/plugin_wiring.ml | plugin 加载接线：发现→OCaml plugin 进程（NDJSON RPC）→hook 分发 | 1366 | 高 |
| lib/plugin_js.ml / plugin_ocaml.ml / plugin_sdk.ml / plugin_transform.ml | JS plugin 迁移错误面 / OCaml plugin / SDK / transform | 742 / 90 / 1580 / 1174 | 高 |
| lib/compaction.ml | Compaction 决策：settings（auto/keep 15000/background）、token 估算、split/plan、触发原因 | 2253 | 中高 |
| lib/compaction_exec.ml | Compaction 执行：admission wake、摘要流式、原生 compaction（provider 加密 checkpoint）、后台预计算 | 1765 | 中高 |
| lib/goal.ml / goal_wire.ml（相邻） | /goal 目标循环（idle 续跑、verdict） | 744 / 454 | 中（Codex 亦有 goals 概念，形态待核对） |

## 2. 已有工具清单与 Codex 工具的预计对应

ococ 模型面工具（`lib/tool_loop.ml:registry` 实测注册表）：
`read, glob, grep, edit, write, patch, shell, question, subagent, todowrite,
webfetch, websearch, skill, wait, cancel, request_secret, generate_image,
generate_video, cd, classify` + namespace 工具 + MCP 工具。

| Codex 工具（预计，需核对版本） | ococ 对应 | 对应质量与改造点 |
|---|---|---|
| `exec_command`（unified exec：cmd/workdir/yield_time_ms/max_output_tokens/tty/login/shell） | `shell`（tool_bash.ml）+ pty.ml + shell_registry | **核可复用，面重写**：参数名/默认值/输出格式（Chunk ID/Wall time/Process exited with code/Original token count）、会话式增量输出都不同 |
| `write_stdin`（向 exec 会话写 stdin/轮询输出） | pty.ml 会话 + shell persistent 进程 | 机制有（PTY 会话、persistent marker），但无"按 session_id 轮询增量输出"的工具面，需新写薄层 |
| `shell`（旧版，非 unified exec 时） | `shell` 同名 | 名字巧合相同，参数（command 数组/timeout_ms/workdir/with_escalated_permissions/justification）与审批语义不同 |
| `apply_patch`（freeform，`*** Begin Patch`） | `patch`（tool_patch.ml）+ ai_freeform.ml Lark grammar | **最高复用**：语法同源、freeform 声明已有；改名、描述文本、grammar 细节、成功输出文案（`Success. Updated the following files:`）、审批 diff 呈现需对齐 |
| `update_plan`（plan 列表，status pending/in_progress/completed） | `todowrite`（tool_task.ml Todo） | 概念对应；schema（explanation+plan[{step,status}]）、"同一时刻至多一个 in_progress"、TUI 呈现需改 |
| `view_image`（path+detail） | `read` 的图片分支（tool_read.ml） | 图片读取/附件核可复用；独立工具面+detail 参数新写 |
| `request_user_input`（plan 模式提问） | `question`（tool_task.ml Question，form 回调） | 机制对应（表单/选项）；schema 与仅 plan 模式可用的门控需改 |
| `spawn_agent` / `send_input` / `resume_agent` / `wait_agent` / `close_agent`（multi-agent，名字随版本变） | `subagent`（tool_task.ml Subagent：子 session、深度上限、后台+`<background-result>`） | **机制大半有，面全改**：Codex 是多工具协作面（fork_context、agent_type/role、nickname、mailbox 式 send_input、wait 超时语义），ococ 是单工具同步/后台二选一 |
| `web_search`（hosted 工具） | `websearch`（tool_web.ml，本地 provider 回调）+ provider 层 hosted 声明 | Codex 是模型侧 hosted 工具（声明+流事件），ococ 是本地执行工具；靠 provider_responses 的 hosted 通道更对路 |
| `image_generation`（hosted） | `generate_image`（tool_media.ml） | 同上，hosted vs 本地执行之别 |
| MCP 工具 `mcp__<server>__<tool>` | mcp.ml `tool_name` = `<server>_<tool>`（单下划线、点转下划线） | 传输/调用核全复用；**命名规则必须改**（双下划线前缀、sanitize 规则、namespace 声明方式） |
| `list_mcp_resources` / `read_mcp_resource` | mcp.ml prompts/resources 客户端（resources/list、templates、read） | 协议核有；模型面工具（Codex 把它们做成工具）需新写 |
| `tool_search` / deferred 工具发现（新版） | tool_namespace + ai_loop tool_changes（工具增删） | 有工具动态增删的底子；Codex 的 deferred 声明/搜索语义待核对后新写 |
| （Codex 无）read/edit/write/grep/glob/webfetch/skill 工具 | ococ 有 | Codex 模型靠 shell+apply_patch 干活；这些工具**不应出现在 occx 模型面**，但核可留作内部实现（如 view_image、审批 diff、@文件提及） |
| （Codex 无）wait/cancel/request_secret/cd/classify/generate_video | tool_hooks/tool_cd_classify/tool_media | occx 不注册；代码可留仓不接线 |

## 3. 复用评级

### 直接复用（至多改名/改文案常量）
- `lib/ai_freeform.ml`：freeform custom tool 编码，apply_patch 直接用。
- `lib/tool_patch.ml` 的解析/应用核：`*** Begin Patch` 全语法（Add/Delete/Update/Move to/@@）。
- `lib/tool_grep.ml`/`tool_glob.ml` 的 ripgrep 委托核（内部用）。
- `lib/pty.ml` PTY 核、`lib/shell_registry.ml`/`shell_result.ml` 进程管理。
- `lib/mcp.ml` 的 JSON-RPC stdio 客户端核、`lib/mcp_remote.ml` 远程传输核。
- `lib/session_claim.ml`、`lib/session_execution.ml` 等小件机制。
- `lib/tool_output.ml` 截断核（阈值按 Codex 改）。

### 改造复用（机制留、语义换）
- **权限引擎** `lib/permission.ml`：Allow/Deny/Ask+通配+saved approvals 可作
  Codex approval 的求值底座；但 action/resource 模型要映射到
  sandbox_mode×approval_policy（见 §4），默认规则、reply 选项
  （Codex: approve/approve for session/deny + execpolicy amendment）全改。
- **shell 静态分析** `lib/shell_analysis.ml`（3516 行）：命令扫描→资源提取
  正是 Codex execpolicy/审批前缀匹配需要的；输出要改成 Codex 的
  command prefix 规则形态，且要补"已知安全命令"判定。
- **工具执行循环** `lib/tool_loop.ml`：registry/校验/settle/中断收尾
  （`Message.fail_unsettled_tools`）可留；definition 字段
  （codemode/pinned/permission_action）换 Codex 工具声明模型
  （function/freeform/hosted/namespace/deferred）。
- **ai loop / turn** `lib/ai_loop.ml`、`lib/turn.ml`、`lib/ai_core.ml`：
  step 折叠、usage、工具调用配对可留；message/part 形状换 Responses items。
- **session runner** `lib/session_runner.ml`：inbox/steer/queue/retry 骨架可留；
  事件集换 Codex 的 turn/item 事件（turn_started、item_started/completed…）。
- **MCP 接线** `lib/mcp_wiring.ml`：注册/权限/elicitation 流程可留；
  配置来源换 TOML `[mcp_servers.*]`，命名换 `mcp__`，审批换 Codex elicitation 形态。
- **instructions/skills 发现** `lib/instructions.ml`：目录向上遍历、SKILL.md 扫描
  可留；根目录集合、合并顺序、注入格式（Codex 是 developer/user 消息注入而非
  `<available_skills>` 工具 guidance）要改。
- **compaction 决策** `lib/compaction.ml`：token 估算/触发阈值可留；
  执行换 Codex 的 remote compact + rollout 中的 compacted 条目。
- **subagent 机制** `lib/tool_task.ml` Subagent + session parentID：
  子 session 创建/深度限制/后台完成通知可留；协作工具面全改（见 §2）。
- **snapshot** `lib/snapshot.ml`：Codex 无 revert/snapshot 用户面；
  可降级为内部 diff/审批预览支撑，或不接线。

### 基本重写
- **session/message 模型与存储**：`lib/session.ml`、`lib/message.ml`、
  `message_json.ml`、`session_deep.ml`、`sqlite_store.ml` 的 schema——
  Codex 是 rollout JSONL 事件日志（见 §4），模型层需按
  session_meta/turn_context/response_item/event_msg 重建；
  `session_store.ml` 的懒加载/LRU 机制可迁移到新模型上。
- **agent 定义** `lib/agent.ml`：内置 agent、mode、permissions 字段全是
  opencode 概念；Codex 是 collaboration mode（default/plan）+ agent roles
  （`.codex/agents/*.toml`）+ personality，另起炉灶（registry 骨架可借）。
- **system prompt** `lib/system_prompt.ml`：文本全换 Codex 的
  （含权限/sandbox 说明注入、AGENTS.md 注入位置）；组装管线可借。
- **plugin 系统** `lib/plugin*.ml`（约 6,300 行）：opencode 的 JS/OCaml plugin
  + hook 域与 Codex 的 plugin（marketplace 包、`.codex-plugin/plugin.json`、
  内含 skills/MCP/hooks）是两种东西；仅 hook 分发的小核（`Plugin.registry/trigger`）
  可借给 Codex hooks（PreToolUse/PostToolUse/SessionStart 等事件+命令执行）。
- **runner 接线** `lib/runner_provider.ml`（6130 行）：opencode 服务拆分
  （model_tools 过滤、flag 门控）大半不适用，按 Codex 工具集重接。
- **媒体/语音/codemode 相关** ai_media_*/tool_media/tool_cd_classify：
  occx 不接线（留仓或删，待定）。

## 4. 预计差距（重点）

1. **Sandbox（最大空白）**：在 permission/tool_bash/shell_*/agent/session* 中
   grep `sandbox|seatbelt|landlock|seccomp|bubblewrap|workspace-write|danger-full`
   **零命中**——ococ 只有"问不问"的权限，没有 OS 级隔离。Codex 的核心面恰是
   `sandbox_mode = read-only | workspace-write | danger-full-access` +
   writable_roots + network_access，Linux 靠 Landlock+seccomp（或 bubblewrap）、
   macOS 靠 Seatbelt。occx 需从零实现 Linux sandbox（本机平台优先），
   这是纯新增子系统，无 ococ 代码可复用（shell_analysis 只能帮审批侧）。
2. **审批模式**：Codex `approval_policy = untrusted | on-failure | on-request | never`
   （及 granular/auto_review 变体）与 sandbox 正交组合，另有 execpolicy
   前缀规则文件（`.codex/rules/*.rules`，Starlark 风格 `prefix_rule`）、
   "approve for session"、命令提权（with_escalated_permissions+justification）。
   ococ 的 ruleset 是 action×resource 通配，与之不是同一模型，需设计映射层
   或按 Codex 模型重写求值（引擎的通配/存储可借）。
3. **Rollout/session 文件格式**：Codex 会话是
   `$CODEX_HOME/sessions/YYYY/MM/DD/rollout-<ts>-<uuid>.jsonl` 追加式事件日志
   （session_meta、turn_context、response_item、event_msg、compacted…），
   resume/fork 靠重放日志，另有 archived_sessions、session_index。
   ococ 是 sqlite 行存储+内存对象（`sqlite_store.ml`、`Session.t.messages_rev`）。
   occx 需新写 rollout 写入/重放/索引；这是 session 层重写的主因。
   好消息：`Message.assistant_content` 已有 Compaction_part（加密 checkpoint），
   与 Codex compacted 条目的 encrypted_content 概念相通。
4. **AGENTS.md 指令**：ococ 已有向上遍历+全局 AGENTS.md（instructions.ml:57,156），
   但 Codex 规则不同：`$CODEX_HOME/AGENTS.md`（及 AGENTS.override.md）、
   项目根→cwd 逐级拼接、project_doc_max_bytes 截断、注入为 user 角色的
   `# AGENTS.md instructions for <dir>` 块。发现核可复用，合并/注入重写。
   CLAUDE.md 兼容是 opencode 特有，occx 应去掉。
5. **Compaction**：Codex 以 remote compact（Responses compact 端点/原生
   encrypted summary）为主、本地摘要为辅，触发阈值与 rollout 记录
   （compacted 条目+replacement history）都有固定形态。ococ 的
   compaction_exec 已有"原生加密 checkpoint+本地摘要+后台预计算"三条路，
   机制对得上，但触发点（Codex: token limit 百分比/手动 /compact）、
   摘要 prompt、历史替换形态需按 Codex 改。
6. **子 agent / multi-agent**：Codex 是协作面（spawn/send_input/wait/close、
   agent roles、max_threads/max_depth、fork_context、子 agent 的
   sandbox/approval 继承与昵称），ococ 是单 `subagent` 工具+子 session。
   深度限制（tool_task.ml `default_depth_limit=2`）与子 session 存储可复用，
   工具面与状态机（running/completed/errored、mailbox）基本新写。
7. **Plan 模式**：Codex collaboration mode 的 plan（只读探索+update_plan+
   request_user_input+最终 `<proposed_plan>`）与 opencode 的 plan agent
   （agent.ml 内置 plan + permission ruleset）形态完全不同，需按模式重做，
   不能靠换 agent prompt 糊弄。
8. **Hooks**：Codex hooks（hooks.json：SessionStart/UserPromptSubmit/
   PreToolUse/PostToolUse/Stop…，外部命令+JSON stdin/stdout、信任审查）
   在 ococ 无对应物；plugin.ml 的 hook registry 仅是分发小核。
9. **Skills**：Codex skills 在 `$CODEX_HOME/skills` 与 `.agents/skills`，
   以 `$skill-name` 显式提及+隐式触发，注入方式与 opencode 的 skill 工具+
   `<available_skills>` guidance 不同；SKILL.md 扫描核（instructions.ml
   `scan_skills`）可复用，触发/注入重写。远程 skill 拉取（skill_discovery.ml）
   Codex 无对应，不接线。
10. **MCP 细节**：命名 `mcp__server__tool`、配置 TOML、per-server
    enabled_tools/disabled_tools、tool approval（auto/prompt/writes）、
    elicitation 审批形态、resources 作为工具暴露——传输核全有，
    配置/命名/审批面要改。ococ 的 executor.sh 特判、camelCase oauth 键
    等 opencode 痕迹需清除。
11. **工具输出形态**：Codex exec 输出有固定头（Chunk ID/Wall time/退出码/
    Original token count）与 token 预算截断；apply_patch 成功/失败文案固定；
    这些"模型可见文本"都要逐字对齐，ococ 现有文案基本全换。
12. **Goal/memories**：Codex 有 goals 与 memories（`$CODEX_HOME/memories`）
    等面，ococ 的 goal.ml 是 opencode /goal 插件形态，仅概念相邻，待核对版本后定。

## 5. 关键证据（路径 + 符号）

- 工具注册表全貌：`lib/tool_loop.ml:80` `registry`（20 个内置 + namespace 工具），
  `definition` 类型在 `lib/tool_loop.ml:29`，`find`/`names` 在 :192-194。
- apply_patch 同源：`lib/tool_patch.ml:11` `name="patch"`、
  `codemode_description` 中的 `*** Begin Patch` 语法；
  `lib/tool_loop.ml` registry 中 patch 的
  `~freeform:(Ai_freeform.Lark { grammar = Tool_patch.grammar; field = None })`；
  `lib/ai_freeform.ml` `type format = Text | Lark | Regex`。
- shell 工具：`lib/tool_bash.ml:8` `name="shell"`（bash 为旧别名）、
  `default_timeout_ms=120_000`；权限别名归一在
  `lib/permission.ml:583` `normalize_action`（write/patch/apply_patch→edit、
  task→subagent、bash→shell）。
- 权限引擎：`lib/permission.ml:9` `type effect = Allow | Deny | Ask`、
  :19 `type rule = {action; resource; effect}`、:22 `type reply = Once | Always | Reject`、
  `explore_permissions` 默认规则集（:560 起）。
- sandbox 缺失证据：对 lib/permission.ml、tool_bash.ml、shell_*.ml、agent.ml、
  session*.ml grep `sandbox|seatbelt|landlock|seccomp|bubblewrap|workspace-write`
  零命中（仅 approval 字样命中权限审批语境）。
- agent 模型：`lib/agent.ml:42` `type info`、:11 `type mode = Subagent | Primary | All`、
  `default_id="build"`、内置 prompt_explore/prompt_title 等原文。
- session/message 模型：`lib/session.ml:31` `type t`（parentID/fork/revert/projectID…）、
  `lib/message.ml:350` `type t` 变体、:211 `assistant_content`（含 Compaction_part）、
  :184 `tool_state` 四态、:323 `compaction_status`。
- runner：`lib/session_runner.ml:15` `type delivery = Steer | Queue`、
  `type provider = request -> (Turn.event list, provider_error) result`；
  `lib/ai_loop.ml` 文件头注明移植自 opencode packages/ai/src/loop.ts。
- 子 agent：`lib/tool_task.ml:74` `Subagent.name="subagent"`、
  `default_depth_limit=2`、input 字段 agent/description/prompt/model/sessionID。
- MCP：`lib/mcp.ml:758` `tool_name server tool`（单下划线拼接）、
  文件头 :12-26 列明 stdio/tools/prompts/resources/elicitation 覆盖面；
  `lib/mcp_wiring.ml:1935` `effective_name`。
- skills/指令：`lib/instructions.ml:57` `filenames`（AGENTS.md/CLAUDE.md）、
  :592 `scan_skills`（SKILL.md 深度 6 扫描）、:2947 `render_guidance`
  （`<available_skills>`）、:3055 `execute_tool`（skill 工具执行）。
- compaction：`lib/compaction.ml:17` `type settings`（auto/keep/background）、
  `lib/compaction_exec.ml` 文件头（原生加密 checkpoint、后台预计算、摘要流式）。
- snapshot：`lib/snapshot.ml` 文件头（独立 snapshot git 仓库 capture/diff/restore）。
- plugin hooks：`lib/plugin.ml:1244` `hook_points`（aisdk/session/permission/
  push/shell/tool 域）、:1275 `hook_may_fail`（仅 tool execute.before 可失败）。
- 存储：`lib/session_store.ml` 文件头（backend 回调+hydrate LRU）、
  `lib/sqlite_store.ml:5`（sqlite3 CLI 子进程后端）——与 Codex rollout JSONL 对照。
- Responses 底子（范围外）：`lib/provider_responses.ml:10` `adapter="openai-responses"`、
  `lib/responses_ws.ml`（Responses WebSocket）。

## 6. 给开发清单的建议切分（本范围）

1. **先定语义骨架**：rollout 条目类型 + Responses items 模型（替代 Message.t），
   再把 session_store 的懒加载机制迁过去；不要试图把 sqlite schema 改名冒充。
2. **工具面按 Codex 注册表重建**：exec_command/write_stdin/apply_patch/
   update_plan/view_image/request_user_input 先行，全部复用现有执行核；
   read/edit/grep/glob 等不进模型面。
3. **sandbox 单独立项**：Linux Landlock+seccomp（或 bubblewrap 探测）是
   本范围唯一从零子系统，尽早做可行性验证；approval 映射层与之配套设计。
4. **MCP 改名+改配置**是低风险高收益项，可与工具面并行。
5. **multi-agent/plan/hooks/skills 注入**放第二批，依赖 rollout 与事件模型定型。
