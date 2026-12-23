# occx 分析 B（Codex 侧）：agent 核心 / 工具 / sandbox / 审批 / MCP / skills / plugins / 多 agent

> 只读盘点，基于 `~/workspace/codex` HEAD `52baeae`（2026-12-23，浅克隆），
> 与 `ococ-B-core-tools.md` 对照。规模为 `find <crate> -name '*.rs'` 行数（含测试，
> 另注 src 行数）；core 的 604k 行含 284k 测试，src 320k——这是 2026 年底的
> Codex，远超早期版本，含 guardian 审批、code-mode、realtime、memories v2、
> permission profiles 等新面。1:1 目标必须先冻结 feature 面，否则无底洞。

## 0. 总体判断（对照 ococ B）

ococ B 的预计大体被证实，且有三处需要修正/加重：

1. **sandbox 不是 Landlock 为主**：Linux 现行实现是 **bubblewrap（文件系统隔离）
   + seccomp + PR_SET_NO_NEW_PRIVS**（`linux-sandbox/src/bwrap.rs`、
   `linux_run_main.rs:97`），Landlock 只是 legacy 模式
   （`--use-legacy-landlock`）。occx 从零做 sandbox 时应以 bwrap 探测/调用为
   主线（可外部依赖 bwrap 二进制或自带），seccomp 需 C stubs。
2. **审批模型比预计更复杂**：`AskForApproval` 四态
   （untrusted/on-request/granular/never，on-failure 已降为 on-request 别名），
   granular 有 5 个子开关；另有 guardian 自动审批审查、permission profiles
   （`:read-only`/`:workspace` 命名 profile + `[permissions.*]` TOML）、
   `request_permissions` 工具。ococ permission 引擎只能作求值底座。
3. **工具面与多 agent 面都已分叉**：multi-agent 有 v1（namespace
   `multi_agent_v1`：spawn_agent/send_input/resume_agent/wait_agent/close_agent）
   与 v2（spawn_agent/send_message/followup_task/interrupt_agent/list_agents/
   wait_agent）两套；另有 goals namespace 工具、code-mode（exec/wait 公共工具）、
   tool_search、request_permissions、get_context_remaining/new_context 等
   上下文管理工具。ococ 的 subagent/todowrite/question 机制可映射，但面全改。

持久化亦比预计重：rollout JSONL 之外还有 state/logs/goals/memories 四个
sqlite 库（`state_5.sqlite` 等，`state/src/sqlite.rs:54-58`）、rollout zstd
压缩、thread-store（45.7k 行）。ococ sqlite CLI 后端引擎可复用，schema 全换。

## 1. Codex 侧清单表（本范围 crate）

| crate/路径 | 职责 | rs 行数（src） | 对照 ococ |
|---|---|---:|---|
| core | agent 核心：session/turn/tasks/tools/agent/mcp/compaction/guardian/realtime | 604,310（320,127） | session_runner+ai_loop+runner_provider+tool_loop 等（~25k） |
| protocol | Op/EventMsg、SandboxPolicy、AskForApproval、permissions、items、models | 38,353 | message/turn/permission 类型层 |
| history | RolloutItem、ResponseItemEnvelope、retained context | ~5,952 | message.ml（重写） |
| tools | ToolSpec/ToolExecutor/tool_search/goal_spec/json_schema | 8,866（8,567） | tool_loop definition 层 |
| apply-patch | patch 解析/应用 + 独立二进制入口 | 5,665（4,891） | tool_patch.ml 1,270 |
| execpolicy (+rules) | prefix_rule 解析/求值/amend（Starlark 风格） | 2,261+1,090 | shell_analysis+permission（部分） |
| sandboxing | sandbox 管理、Seatbelt（macOS .sbpl 策略） | 14,739 | **无** |
| linux-sandbox | bwrap+seccomp+网络代理命名空间、helper 二进制 | 19,793（13,357） | **无** |
| windows-sandbox-rs | Windows 沙箱 | 31,209 | 无（P2/不做） |
| network-proxy | sandbox 网络出口代理/策略 | 42,272 | sqrequest/proxy_flag（概念相邻） |
| codex-mcp | MCP 客户端：连接池、catalog、elicitation、apps、auth | 36,538 | mcp*.ml ~11k |
| skills | SKILL.md 加载/提及/调用、系统 skills 资产 | 2,880 | instructions.ml scan_skills 部分 |
| plugin + core-plugins | plugin manifest/marketplace/安装/loader/hooks 注入 | 1,015+49,016 | plugin*.ml（模型完全不同） |
| hooks | hooks.json 事件引擎（命令执行、信任审查） | 19,879 | plugin hook registry 小核 |
| rollout | rollout JSONL 记录/列表/压缩/索引/session_index | 22,520 | sqlite_store+session_store（重写） |
| thread-store | thread 持久化抽象（local/in-memory/queue） | 45,671 | session_store |
| state | sqlite 状态库（state/logs/goals/memories）+迁移 | 32,402 | sqlite_store 引擎 |
| memories (read/write) | 长期记忆提取/引用 | 6,976 | home_memory（概念相邻） |
| agent-graph-store / agent-roles | 多 agent 图存储 / 角色定义 | 481 / 592 | tool_task subagent 部分 |
| guardian-context | guardian 自动审批上下文 | 17,198 | 无 |
| code-mode (+host/protocol/runtime) | JS code-mode 执行面 | 4,619+ | codemode*.ml（ococ 有，形态待核） |
| ext | 扩展（358 文件） | 104,457 | plugin/extension 面 |

注：core/src 183 个顶层条目，含 `agent/`、`session/`（90+ 文件）、`tools/`、
`unified_exec/`、`guardian/`、`realtime_conversation/`、`context_manager/` 等。

## 2. 核心语义清单

### 2.1 工具清单（模型面，按 handler/spec 实测）

- **执行**：`exec_command`（cmd 必填；workdir/tty/yield_time_ms/
  max_output_tokens/shell/login；审批扩展 sandbox_permissions/
  justification/prefix_rule/additional_permissions，见
  `core/src/tools/handlers/shell_spec.rs`）、`write_stdin`（会话增量输出/写 stdin）。
  输出头固定格式：Chunk ID / Wall time / Process exited with code /
  Original token count（`core/src/tools/context.rs:638` 等）。
- **编辑**：`apply_patch`（freeform，`*** Begin Patch`，handlers/apply_patch_spec.rs）。
- **计划/提问**：`update_plan`、`request_user_input`（+async 变体
  `request_user_input_async`、`send_message_to_user_async`）。
- **图片**：`view_image`（path+detail）。
- **权限**：`request_permissions`（运行时申请额外权限）。
- **MCP**：`mcp__<server>__<tool>`（legacy 前缀常量
  `handlers/mcp.rs:57`，现行 namespace 声明）、`list_mcp_resources`、
  `list_mcp_resource_templates`、`read_mcp_resource`。
- **发现/上下文**：`tool_search`（deferred 工具）、`get_context_remaining`、
  `new_context`、`curr_time`、`environment_info`、`sleep`、
  `wait_for_environment`、`list_agent_models`。
- **goals**（namespace `goals`）：`get_goal`/`create_goal`/`update_goal`
  （tools/src/goal_spec.rs，status complete/blocked/paused）。
- **plugins**：`list_available_plugins_to_install`、`request_plugin_install`。
- **multi-agent v1**（namespace `multi_agent_v1`）：spawn_agent、send_input、
  resume_agent、wait_agent、close_agent。
- **multi-agent v2**：spawn_agent、send_message、followup_task、
  interrupt_agent、list_agents、wait_agent（handlers/multi_agents_v2/）。
- **hosted**：web_search、image_generation（core/src/tools/hosted_spec.rs、
  web_search.rs，模型侧声明）。
- **code-mode**：公共 exec/wait 工具（core/src/tools/code_mode/）。
- 动态工具（dynamic_tools，app-server 注入）与 extension 工具。

暴露面由 feature flags + model 能力决定（core/src/tools/spec_plan.rs），
不是固定注册表——occx 需先冻结默认 feature 集再对齐 spec_plan 逻辑。

### 2.2 审批 × sandbox 矩阵

- `SandboxMode`（protocol/src/config_types.rs:116）：`read-only`（默认）/
  `workspace-write`/`danger-full-access`。
- `SandboxPolicy`（protocol/src/protocol.rs:1254）：danger-full-access /
  read-only{network_access} / external-sandbox{network_access} /
  workspace-write{writable_roots, network_access, exclude_tmpdir_env_var,
  exclude_slash_tmp}。WritableRoot 带 read_only_subpaths 与
  protected_metadata_names（.git/.codex 防提权，protocol.rs:1320 起）。
- `AskForApproval`（protocol.rs:1167）：`untrusted` / `on-request`（默认，
  alias on-failure）/ `granular`{sandbox_approval, rules, skill_approval,
  request_permissions, mcp_elicitations} / `never`。
- permission profiles：命名 profile（`:read-only`、`:workspace`）+
  `[permissions.<name>]` TOML（extends/filesystem/network/credentials），
  `default_permissions` 选择（config/src/permission_config.rs）。
- execpolicy：`.codex/rules/*.rules`，`prefix_rule(pattern=[...],
  decision="allow"|"prompt"|"deny")`，approve-for-session 通过 amend
  追加 allow 规则（execpolicy/src/amend.rs:65）。另有 known-safe 命令判定。
- guardian：自动审批审查员（allow/deny 终局、assessment 生命周期，
  protocol/src/approvals.rs），审批可由模型审查而非用户弹窗。
- 提权路径：exec 的 sandbox_permissions=require_escalated +
  justification，或 additional_permissions 增量授权；patch 审批走 diff 确认。
- Linux 实现：bwrap 文件系统隔离 + seccomp + no_new_privs + 网络命名空间/
  代理（linux-sandbox）；macOS Seatbelt .sbpl（sandboxing/src/seatbelt.rs）；
  Windows 独立沙箱。网络默认 restricted，network_access 开启或走 network-proxy。

### 2.3 事件/协议与持久化

- 核心协议：`Op`（提交：Interrupt/UserInput/ExecApproval/PatchApproval…，
  protocol.rs:703）与 `EventMsg`（protocol.rs:1545，数十变体：TurnStarted/
  ItemStarted/ExecCommandBegin/GuardianWarning/TokenCount…），
  app-server 另有 JSON-RPC 协议层（范围外）。
- Rollout：`$CODEX_HOME/sessions/YYYY/MM/DD/rollout-<ts>-<uuid>.jsonl`
  （rollout/src/list.rs:420），archived_sessions/、session_index.jsonl、
  可 zstd 压缩（.jsonl.zst）。条目类型 `RolloutItem`（history/src/lib.rs:464）：
  session_meta / dynamic_tools_updated / response_item（Responses items
  信封）/ inter_agent_communication(+metadata) / compacted / turn_context /
  token_usage_record / world_state / security_risk_score / retained_context /
  event_msg / realtime item。resume/fork 靠重放 + rollout_reconstruction。
- sqlite：state_5/logs_2/goals_1/memories_1（+memories_v2）四库并行，
  thread-store 做抽象；rollout 与 sqlite 双写/索引。
- AGENTS.md：全局 `$CODEX_HOME/AGENTS.md` + 项目内 AGENTS.md /
  AGENTS.override.md（优先，core/src/agents_md.rs:51）逐级拼接，
  project_doc_max_bytes 预算截断，untrusted 项目不加载。
- Compaction：remote compact v2 为主（compact_remote_v2.rs：恰一个
  compaction 输出项、retained messages 截断、speculative attempt），
  本地摘要为辅；compacted 条目 + replacement history 入 rollout；
  另有 async compaction、token budget 触发。
- Plan 模式：collaboration mode 仅 Default/Plan 对 TUI 可见
  （protocol/src/config_types.rs:689-701，ModeKind），plan 模板在
  collaboration-mode-templates；plan 下只读+update_plan+
  request_user_input+proposed_plan。
- Skills：`$CODEX_HOME/skills`（含 .system 系统 skills）与项目 skills，
  SKILL.md frontmatter、$提及显式调用+隐式触发、skill 脚本执行需审批
  （granular.skill_approval）。
- Plugins：`.codex-plugin/plugin.json` manifest、marketplace
  （installed_marketplaces/marketplace_add/upgrade/remove）、包内含
  skills/MCP/hooks/apps；core-plugins 49k 行是本范围第二大新面。
- Hooks 事件：SessionStart/UserPromptSubmit/PreToolUse/PostToolUse/Stop/
  SubagentStop/PreCompact/PostCompact/PermissionRequest（hooks/src），
  外部命令 JSON stdin/stdout + 信任审查。
- 多 agent 配置：`[agents]` max_concurrent_threads_per_session
  （alias max_threads）/max_depth、agent roles（config_file 指向
  agents/*.toml）、子 agent 继承 sandbox/approval、mailbox 通信
  （inter_agent_communication 入 rollout）。

## 3. 与 ococ B 对照映射

| Codex 面 | ococ 对应（B 报告） | 复用评级 | 差距要点 |
|---|---|---|---|
| exec_command/write_stdin | tool_bash+pty+shell_registry | 改造 | 参数/输出头/会话轮询面重写；sandbox 接入点全新 |
| apply_patch | tool_patch+ai_freeform | **直接/改造** | 改名+描述+grammar 细节+成功文案；审批 diff 接线 |
| update_plan/request_user_input | todowrite/question | 改造 | schema 与 plan 门控 |
| view_image | tool_read 图片分支 | 改造 | 独立工具面 |
| MCP 工具/resources | mcp/mcp_remote/mcp_wiring ~11k | 改造 | 命名 mcp__、TOML 配置、审批/elicitation 形态；codex-mcp 36k 含 apps/catalog 等新面不全做 |
| tool_search/deferred | tool_namespace+ai_loop tool_changes | 改造 | deferred 声明/搜索语义新写 |
| goals 工具 | goal.ml | 改造 | namespace 工具+sqlite goals 库+预算语义 |
| multi-agent v1/v2 | subagent 单工具 | 改造（面重写） | 两套协作面先选一套（建议 v2 或按默认 feature）；mailbox/roles/昵称 |
| hosted web_search/image | websearch/generate_image 本地执行 | 改造 | 改 hosted 声明+流事件，靠 provider_responses |
| code-mode | codemode*.ml | 待核对 | ococ codemode 是 opencode 形态，与 Codex code-mode 语义差异需专项核 |
| sandbox（bwrap+seccomp/Seatbelt） | **无** | **从零** | 最大空白；Linux 先行：bwrap 调用+seccomp C stubs+WritableRoot 保护规则 |
| 审批（四态+granular+guardian+profiles） | permission.ml 引擎 | 改造 | 求值模型重写；guardian P2；profiles TOML 解析依赖 A 范围 |
| execpolicy rules | shell_analysis 3516 行 | 改造 | 输出改 prefix_rule 形态；.rules 解析（Starlark 子集）新写；amend 追加 |
| rollout JSONL+重放 | sqlite session 模型 | **重写** | RolloutItem 13 类条目；session_store LRU 机制迁移；zstd 压缩可后置 |
| state/logs/goals/memories sqlite | sqlite_store CLI 后端 | 改造 | 引擎留、schema 全换；四库可先只做 state+goals |
| AGENTS.md | instructions.ml | 改造 | override 优先、预算截断、注入格式；去掉 CLAUDE.md |
| compaction remote v2 | compaction/compaction_exec | 改造 | 触发/retained 规则/rollout 记录形态；原生加密 checkpoint 概念通 |
| plan 模式 | plan agent | 重写 | collaboration mode 而非 agent 切换 |
| skills | scan_skills | 改造 | 触发/注入/脚本审批；.system skills 资产需随包 |
| plugins/marketplace | plugin*.ml | 重写 | manifest/marketplace/安装；P1 只做本地 plugin 加载，marketplace P2 |
| hooks | plugin hook registry 小核 | 重写 | 9 事件+命令执行+信任；分发核可借 |
| memories | home_memory | 重写 | 提取/引用/citation；P2 |
| guardian 审批 | 无 | 从零（P2） | 依赖审批骨架定型后做 |
| realtime/voice | ai_speech 等 | 不做/P2 | 非核心链 |

规模感：本范围 Codex src 合计约 55 万行（含 core 32 万），ococ 对应约 9.5 万行。
1:1 的现实路径是**行为面 1:1、内部实现复用**，且必须冻结 feature 面
（默认配置下用户可见面），realtime/apps/marketplace/guardian 等后置。

## 4. 任务清单条目（P0/P1/P2 + 验收）

### P0（核心链骨架，无此不能跑）
1. **语义类型层**：SandboxMode/SandboxPolicy/AskForApproval（含 granular）/
   ModeKind/Op/EventMsg 子集/ResponseItem 信封，OCaml variant+JSON 编解码。
   验收：与 Codex 序列化样本逐字对照（golden JSON 往返）。
2. **Rollout 写入/重放**：sessions 目录布局、session_meta/turn_context/
   response_item/event_msg/compacted 五类先行、session_index、resume 重放。
   验收：occx 写的 rollout 能被原版 codex resume（或反之），或逐行结构对照。
3. **工具注册表重建**：exec_command/write_stdin/apply_patch/update_plan/
   view_image/request_user_input，复用 tool_bash/pty/tool_patch/tool_read 核；
   输出头与文案逐字对齐。验收：mock provider 下工具调用 golden 对照。
4. **Linux sandbox v1**：bwrap 探测+调用（read-only/workspace-write 两档、
   writable_roots、.git/.codex 保护、network 默认关）、seccomp 最小集
   （C stubs）、danger-full-access 直通。验收：沙箱内写工作区外失败、
   写工作区内成功、网络默认不通，三组脚本对照原版行为。
5. **审批求值 v1**：四态策略×sandbox 矩阵、execpolicy prefix_rule
   解析/求值/amend、known-safe 判定（shell_analysis 改造）、
   approve/approve-for-session/deny。验收：命令矩阵用例表与原版对照。
6. **AGENTS.md 加载**：全局+逐级+override+预算截断+注入格式。
   验收：多级目录 fixture 注入文本逐字对照。
7. **MCP 改名改配置**：mcp__ 命名、TOML [mcp_servers.*]、resources 三工具。
   验收：本地 stdio MCP server 工具列表/调用对照。

### P1（完整用户面）
8. multi-agent 一套（按默认 feature 选 v1 或 v2）：spawn/send/wait/close、
   roles、max_depth/并发、mailbox 入 rollout。验收：子 agent 往返用例。
9. plan 模式：collaboration mode 切换、只读门控、proposed_plan。
10. compaction remote v2 + 手动 /compact + rollout compacted 记录。
11. skills：发现/提及/注入/脚本审批；.system skills 资产打包。
12. hooks：9 事件、命令执行、信任审查、PreToolUse 可拦截。
13. goals 工具 + goals sqlite；state sqlite（thread 索引/搜索）。
14. tool_search/deferred、request_permissions、get_context_remaining/
    new_context 等上下文工具。
15. 本地 plugin 加载（manifest+skills/MCP/hooks 注入），不含 marketplace。
16. permission profiles（命名 profile + [permissions.*]）。

### P2（后置/可选）
17. guardian 自动审批、memories（read/write/citation）、marketplace
    （add/upgrade/remove/远程目录）、rollout zstd 压缩、network-proxy
    完整策略、macOS Seatbelt、Windows sandbox、realtime/voice、
    code-mode 完整面、apps/connectors。

## 5. 关键证据索引

- 枚举：protocol/src/config_types.rs:116 SandboxMode、:689 ModeKind；
  protocol/src/protocol.rs:1167 AskForApproval、:1254 SandboxPolicy、:703 Op、
  :1545 EventMsg。
- 工具：core/src/tools/handlers/（shell_spec.rs 参数、apply_patch_spec.rs、
  multi_agents_spec.rs:14 v1 namespace、mcp.rs:57 mcp__ 前缀、
  mcp_resource_spec.rs:13-15 resources 工具名）、tools/src/goal_spec.rs:13-15。
- sandbox：linux-sandbox/src/bwrap.rs、linux_run_main.rs:97,126-130
  （bwrap+seccomp、legacy landlock）、sandboxing/src/seatbelt.rs。
- execpolicy：execpolicy/src/amend.rs:65,79（prefix_rule 追加）。
- rollout：history/src/lib.rs:464 RolloutItem、rollout/src/list.rs:420 目录布局、
  rollout/src/compression.rs（zstd）、state/src/sqlite.rs:54-58 四库文件名。
- AGENTS.md：core/src/agents_md.rs:51 override、config project_doc_max_bytes。
- compaction：core/src/compact_remote_v2.rs:126,563,569。
- 配置：config/src/config_toml.rs:860-882 agents 并发/深度/roles；
  config/src/permission_config.rs profiles。
