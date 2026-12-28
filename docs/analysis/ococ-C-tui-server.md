# ococ 范围 C 分析：TUI / 非交互运行 / server / 协议层

> 目的：为在 `~/workspace/ococ` 的 `occx` 分支上用 OCaml 1:1 复刻 openai/codex（工程名 occx，不要 Rust）盘点可复用资产。
> 方法：只读 `ls/grep/wc/head` 盘点，未改 ococ 仓库。行数为 2026-12-23 `occx` 分支（基于 main `bdf186a1`）实测。
> 说明：本文对 Codex 目标面的描述（inline viewport、history cells、`codex exec --json`、`codex app-server` JSON-RPC 等）是按 Codex 已知形态写的对照假设，开发清单定稿前必须与 `~/workspace/codex` 克隆逐项核对版本与细节。

## 0. 结论先行

1. **occx TUI 的地基应选 `lib/mini*.ml`，不是 `lib/tui_app.ml`。** Codex TUI 是 inline viewport：历史以不可变 cells 追加进终端 scrollback，底部 composer/statusline 重绘，原生鼠标选择/滚动可用。ococ 的 mini 正是这个形态（`lib/mini.ml` 头注："split-footer UI: immutable append-only scrollback above, a repainting footer below"），而主 TUI 是 alternate-screen 全屏应用（sidebar、tabs、dialog 叠层），形态与 Codex 相反。`tui_app.ml` 30,961 行是 opencode 界面的状态机总装，**基本重写**，只能从中摘组件逻辑。
2. **真正可直接复用的是引擎层**：`vendor/notty/`（渲染/输入引擎）、`lib/tui_notty.ml` 的终端能力探测与 raw mode 管理、`lib/tui_input.ml` 的编辑器内核、`lib/tui_dialog.ml` 的 select/palette 机制、`lib/tui_feature.ml` 的 diff 解析/文件树、`lib/tui_message.ml` 的 markdown/语法高亮内核、`lib/websocket.ml` 的 RFC6455 codec、`lib/acp.ml` 的 NDJSON JSON-RPC stdio 分发骨架。
3. **server 层协议形态对不上**：ococ 是 opencode 的 REST（`lib/protocol.ml` 217 条 `/api/...` 路由）+ SSE 事件流 + Web UI；Codex 对外是 `app-server` 的 JSON-RPC（thread/turn/item + 服务端发起的 approval 请求）和 `mcp-server`。`server_*.ml` 共 27,175 行里，**路由表、envelope、事件名、Web UI 基本弃用**，只保留 HTTP 骨架、SSE/WS 传输、auth 零件作 app-server 的 websocket transport 备件。
4. **非交互 exec 有现成对应物但事件 schema 要重写**：`lib/run_cmd.ml`（1,604 行）已有参数解析、stdin 合并、文件附件、session 目标解析、default/json 双格式流式渲染，骨架可改造复用；Codex `exec --json` 的 JSONL 事件（thread/turn/item 生命周期）与 opencode 的 message/part 事件完全不同，渲染层重写。
5. 规模感：TUI+mini 合计 **106,955 行**，但与 opencode 界面强耦合的占大头。对 occx 而言预计**可直接/改造复用约 25–35%**（引擎+组件内核），其余为按 Codex 形态新写的状态机与渲染。测试资产厚：`test/test_tui*.ml`、`test_mini*.ml`、`test_server*.ml`、`test_acp.ml`、`test_run_cmd.ml` 等本范围相关约 80 个文件，纯函数式 state/step/render 风格使新 TUI 可沿用同样的可测性套路。

## 1. 模块清单表

耦合程度 = 与 opencode 界面/协议的绑定（高：换 Codex 形态基本要重写；中：内核可摘、表层要换；低：近乎通用引擎）。

### 1.1 TUI 主应用（alternate-screen 全屏）

| 路径 | 行数 | 职责 | 耦合 |
|---|---:|---|---|
| `lib/tui_app.ml` | 30,961 | TUI 总装状态机：dialog 路由、sidebar/tabs、输入分发、connect 流程、渲染入口 `render_lines`/`step_input` | 高（`Session.`×212、`Message.`×122） |
| `lib/tui_wiring.ml` | 7,229 | 终端主循环 + 真实数据喂入（catalog/agent/session store 快照、effects 执行） | 高 |
| `lib/tui_message.ml` | 12,966 | transcript 渲染：message parts、reasoning、tool 行、markdown 内联/围栏高亮 | 高（`Message.`×340），但 markdown/高亮内核中耦合 |
| `lib/tui_screens.ml` | 5,254 | 其余屏幕：open/workspaces/pair/update/stash/image-preview/shell-output 等 dialog | 高 |
| `lib/tui_pixel.ml` | 4,561 | cell 精确渲染：dialog 布局、pair 双栏、image preview 等 ANSI 行模型表达不了的表面 | 中（布局常量是 opencode 的，cell 绘制手法通用） |
| `lib/tui_dialog.ml` | 4,380 | 命令面板 + select dialog 家族（model/agent/session-list、fuzzy 排序） | 中 |
| `lib/tui_util.ml` | 3,667 | 纯决策助手：path/locale/filetype/diff/permission 格式化、prompt parse | 中 |
| `lib/tui_sidebar.ml` | 3,335 | sidebar（宽 42）、session tabs、composer | 高（Codex 无 sidebar） |
| `lib/tui_data.ml` | 2,374 | TUI 真实数据源：session.list、server.info/pair、diff 数据（`Session_diff.turn`） | 高 |
| `lib/tui_feature.ml` | 2,548 | feature-plugin 表面：diff viewer（文件树/hunk 跳转/reviewed）、plugins 列表 | 中（diff 内核低耦合） |
| `lib/tui_live.ml` | 2,212 | live turn 接线：submit→`Turn.event` fold→渲染、spinner、两段 esc 中断、permission footer | 中（permission 状态机来自 `Mini_service`） |
| `lib/tui_themes.ml` | 2,208 | 32 个内置主题 + 自定义主题发现 + system theme 生成 | 高（主题数据是 opencode 的） |
| `lib/tui_input.ml` | 2,864 | prompt textarea 编辑：history、paste folding、@// autocomplete、mention/file chip、外部编辑器 | 中（编辑内核低耦合） |
| `lib/tui_notty.ml` | 2,337 | notty 适配层：行→image、事件→key、Term 主循环、终端能力探测 | 低–中 |
| `lib/tui_automations.ml` | 1,782 | automations dialog（opencode 独有功能） | 高（Codex 无对应物，弃） |
| `lib/tui_dialogs.ml` | 1,322 | help/settings/status/debug/variant/mcp/skill/rename/usage dialog | 中 |
| `lib/tui.ml` | 1,317 | 早期 TUI shell：纯 `render_lines`/`step`/`run`，布局镜像 opencode | 高（多为被 tui_app 取代的旧壳，`text_width/truncate/pad` 等工具仍被 mini 用） |
| `lib/tui_plugin_js.ml` | 1,070 | OCaml TUI 插件宿主（NDJSON RPC、keymap/slash 注册） | 高（Codex 无 TUI 插件面） |
| `lib/tui_effects.ml` | 1,056 | dialog 副作用：settings 写 config、MCP connect/disconnect 等 | 高 |
| `lib/tui_attention.ml` | 711 | 桌面通知 + attention 声音决策状态机 | 中 |
| `lib/tui_theme.ml` | 649 | 主题 token 模型与默认 "opencode" 主题、tint/expand/resolve | 中（token 模型可借，数据弃） |
| `lib/tui_keybind.ml` | 548 | keybind 定义表（254 条：name/default/description，leader=`ctrl+x`） | 高（表内容全弃，结构可借） |
| `lib/tui_attention_sounds.ml` | 414 | 内置提示音 base64 数据 | 高（弃） |
| `lib/tui_program_status.ml` | 413 | OSC 7501 program status 上报 | 中（Codex 无此协议，大概率弃） |
| `lib/tui_slash.ml` | 332 | slash 命令注册表（app/prompt/session/feature 四上下文） | 高（命令集全换，注册表结构可借） |
| `lib/tui_find.ml` | 231 | session 内文本查找计数 | 中 |
| `lib/tui_graphics.ml` | 220 | 终端图片协议选择：Kitty/Sixel/halfblock | 低 |
| `lib/tui_slot.ml` | 209 | 插件 slot 树解析 | 高（弃） |

### 1.2 Mini（split-footer / scrollback）——occx TUI 的首选地基

| 路径 | 行数 | 职责 | 耦合 |
|---|---:|---|---|
| `lib/mini.ml` | 3,574 | mini 前端：append-only scrollback entries、footer prompt/statusline、纯 render/step、`scrollback_lines`、replay | 中（形态对，文案/布局是 opencode 的） |
| `lib/mini_live.ml` | 3,727 | live 接线：submit→queue 决策→`Turn.event` fold→scrollback、permission/form blocker footer、durable pending queue、steer/queue 语义、esc 中断 | 中 |
| `lib/mini_service.ml` | 2,484 | 传输层逻辑：prompt queue 状态机、permission/form shared 状态机、session target 解析 | 中（permission 状态机可改造） |

### 1.3 渲染/输入引擎

| 路径 | 行数 | 职责 | 耦合 |
|---|---:|---|---|
| `vendor/notty/notty.ml` (+`.mli`) | 914 | notty 0.2.3 vendored：`I.t` image 组合（`<\|>`/`<->`/`</>`/crop/pad）、`A.t` attr、RGB 颜色 | 低（第三方，ISC） |
| `vendor/notty/unix/notty_unix.ml` | 241 | `Term.create ~mouse ~bpaste`、raw mode、Win32 守卫、winsize | 低 |
| `vendor/notty/no-uucp/*.ml` | 626 | grapheme cluster / uucp 数据（no-uucp 变体，依赖 uutf） | 低 |
| `vendor/notty/winsize.c` | — | ococ 自写：POSIX `ioctl(TIOCGWINSZ)` / Win32 console | 低 |

### 1.4 非交互运行 / CLI 表面

| 路径 | 行数 | 职责 | 耦合 |
|---|---:|---|---|
| `lib/run_cmd.ml` | 1,604 | `opencode run`：参数解析、`merge_input`、`prepare_files`（10MB 上限）、`resolve_target`（continue/session/fork）、default/json 流式渲染、`transport` 注入点 | 中 |
| `lib/cli_wire.ml` | 1,198 | CLI 表面接线：config/credential/mcp/plugin/goal 服务组装、server 启动迁移 | 高 |
| `lib/cli.ml`（参考，非本范围主项） | 33,030 | 全部子命令 help/解析/分发（`run`/`mini`/`serve`/`acp`/`attach` 等） | 高（occx 命令面全换，解析手法可借） |
| `lib/completions.ml` | 87 | shell completion 静态脚本（bash/zsh/fish/powershell/sh/pwsh） | 高（脚本内容全换，机制可借） |
| `lib/app.ml` | 16 | app 元信息（name/version/channel、user-agent） | 低（改默认值即可） |
| `bin/main.ml` | 67 | 入口 | 低 |

### 1.5 Server / 协议 / Web

| 路径 | 行数 | 职责 | 耦合 |
|---|---:|---|---|
| `lib/server_gap.ml` | 13,885 | protocol 路由中 handlers 未覆盖的长尾：pair/connect、machine、generate/voice/space 等 envelope 与 tagged error | 高（基本弃） |
| `lib/server_handlers.ml` | 6,943 | 核心 handlers：session/message/server/model/provider/agent/config，`{data:...}` envelope | 高 |
| `lib/http_server.ml` | 3,178 | HTTP 骨架：`parse_request`、路由分发、Basic/`auth_token` 鉴权、CORS、gzip/deflate、etag、SSE frame、web 资产服务 | 中（骨架低耦合，鉴权/路由表高耦合） |
| `lib/acp.ml` | 3,536 | ACP server：NDJSON JSON-RPC over stdio，`initialize/authenticate/session/{new,load,resume,fork,list,prompt,cancel,close,delete}`、`session/update` 通知、错误映射、framing（`result_json`/`error_json` 一带） | 中（framing/分发低耦合，方法集是 ACP 的） |
| `lib/server_events.ml` | 2,500 | 事件生产者：session/permission/message 事件 → SSE bus，schema 形状 1:1 opencode | 高 |
| `lib/server_media.ml` | 1,626 | generate/voice/space 路由与 space store | 高（弃） |
| `lib/server_seed.ml` | 1,065 | list 端点种子数据编码（command/skill/mcp/plugin/permission…） | 高（弃） |
| `lib/server_sse.ml` | 639 | `GET /api/event` SSE 长连接：`server.connected` 首帧、15s heartbeat | 中（传输手法可借） |
| `lib/protocol.ml` | 586 | 路由契约表：`routes` 217 条、`session_event_types` 等事件名表、`match_route` 模板匹配 | 高（表全弃，`match_template/match_route` 手法可借） |
| `lib/server9.ml` | 393 | asset 重试、automation race、stats SQL、web 路由杂项 | 高（弃） |
| `lib/websocket.ml` | 182 | RFC6455 codec：`accept_key`、`encode_frame`、增量 `feed` parser | 低 |
| `lib/server_auth.ml` | 124 | 固定用户名 "opencode"、HMAC session token、file ticket | 高（零件可借） |
| `lib/openapi.ml` / `lib/openapi_snapshot.ml` | 402 / 726 | OpenAPI 生成与快照 | 高（Codex app-server 用 JSON schema 生成，思路可借） |
| `lib/web_bundle.ml` + `web/` | 1,888 + 1,915 | 内嵌 Web UI（`web/assets/app.js` 1,615 行等），`serve` 时提供 | 高（Codex 无 Web UI，弃） |

相关文档：`docs/TUI.md`、`docs/MINI.md`、`docs/PROTOCOL.md`、`docs/RUN.md`、`docs/NOTTY-SPIKE.md`、`docs/TUI-LIBRARY.md`。

## 2. TUI 能力盘点（对 Codex TUI 的可用性）

### 2.1 渲染引擎

- **notty image 组合模型**（`vendor/notty/notty.ml`：`I.string/uchars/hcat/vcat/zcat/crop/pad`、`A.fg/bg/st`、RGB）：纯函数式、cell 精确，足够表达 Codex 的 history cells + composer。**直接复用。**
- **行模型→image 适配**（`lib/tui_notty.ml`：`image_of_line` 带 `line_image_cache`、`image_of_lines`、`dim_lines`、`osc8` 超链接、`link_at_lines`）：ANSI SGR 解析（`parse_sgr_params`/`sgr_apply`）让 shell/tool 输出原样进 scrollback，Codex 的 exec cell 输出正需要。**改造复用**（去掉 opencode 主题默认值）。
- **整屏重绘的代价**：`tui_notty.ml:594` 注明 `Notty_unix.Term.image` 是 whole-screen repaint。Codex/ratatui 是 cell diff + inline viewport 只重绘底部区域。occx 若走 mini 的 append-only scrollback + footer 重绘，重绘面积小，问题不大；但**流式输出时 footer 上方 active cell 的增量更新、resize 后 scrollback reflow** 是 notty 没有现成答案、需要新写的部分（见 §4 风险）。
- **cell 精确绘制手法**（`lib/tui_pixel.ml` 4,561 行）：dialog 边框/按钮行/双栏布局的像素级排版经验可用于 Codex 的 approval overlay、model picker 等底部弹层。**摘手法，不搬布局常量。**
- **图片渲染**（`lib/tui_graphics.ml`：Kitty/Sixel/halfblock 协议选择；`tui_feature.ml` 的 `diff_previewed`/`is_diff_image_file`）：Codex 有图片附件/粘贴图片预览。**改造复用。**

### 2.2 终端能力与输入

- **能力探测**（`lib/tui_notty.ml` 约 594–900 行）：DECRPM 模式查询（1016 SGR pixel mouse、2027、1004 focus、2004 bracketed paste）、XTGETTCAP RGB/Tc、XTVERSION、kitty keyboard flags/graphics、truecolor、同步输出（sync）、color scheme 上报，含 tmux/远程会话判断（`remote_session`/`multiplexer_session`）。这是多年踩坑的资产，Codex TUI 同样需要。**直接复用**（删 OSC 7501 program-status 相关，`lib/tui_program_status.ml`）。
- **raw mode 进出与恢复**（`create_term ~mouse`、`term_mouse_enabled`、退出时关 1003/1002/1000/1006/2004/1049、pop kitty keyboard、kill mid-turn 不留坏终端）：**直接复用**，但 occx 默认**不应进 alternate screen（1049）、不应默认捕获鼠标**——Codex 保留原生选择/滚动，这是与 ococ 主 TUI 的关键行为差异，`create_term` 已有 `~mouse` 开关，mini 路径需确认。
- **编辑器内核**（`lib/tui_input.ml`）：grapheme 级光标（`prev_grapheme/next_grapheme`）、word 跳转、visual row 折行、history（`history_previous/next`、上限 50）、undoable entry、paste folding（`paste`，≥3 行或 >150 字符折叠为 `[Pasted ~N lines]`）、mention/file chip 跟踪（`adjust_chips`）、selection。Codex composer 需要的几乎全有。**改造复用**：换 placeholder/文案、换 @ 补全数据源（Codex 是文件 fuzzy 搜索）、shell 模式触发符（Codex `!`）、图片粘贴 chip。
- **autocomplete 机制**（`tui_input.ml` 的 `autocomplete_mode = Reference | Command | Directory`、`completion_option`、`mention_trigger`/`slash_trigger`；`tui_dialog.ml` 的 fuzzysort 权重）：可支撑 Codex 的 `/` 命令补全与 `@` 文件补全。**改造复用。**

### 2.3 对话流渲染

- **markdown 内核**（`lib/tui_message.ml`：`inline_markdown` 约 1360 行起、围栏代码高亮 `syntax_keywords`/`normalize_syntax_lang` 约 2840 行起、conceal 语义）：Codex 的 agent message 是 markdown 渲染 + 代码高亮。**摘内核改造**：主题 token 换 Codex 配色，cell 前缀/边框换 Codex 的 `•`/`›` 风格，table/list/heading 规则按 Codex 对照重校。注意 `tui_message.ml` 整体与 opencode part 模型强耦合（`Message.`×340），**不能整文件搬**，要把 markdown 渲染抽成独立模块。
- **tool/exec cell 渲染经验**：`tui_message.ml` 的 InlineToolRow、`tui_util.ml` 的 collapse-tool-output、`mini.ml` 的 `entries_of_message`/`entry_of_message`/`scrollback_lines`（entry_kind 分类 + append-only）。Codex 的 exec cell（命令、输出折叠、exit code）、patch cell（apply_patch diff 摘要）、MCP tool cell 都可借这个 entry 模型。**改造复用。**
- **reasoning/thinking 展示**：`tui_message.ml` 的 Thinking/Thought header、`tui_live.ml`/`mini_live.ml` 的 spinner 与流式 fold。Codex 是 reasoning summary cell + "Working" 状态行。**改造复用 fold 逻辑，换呈现。**
- **流式 fold**（`lib/tui_live.ml`、`lib/mini_live.ml`：submit→`Turn.event` fold→渲染、两段 esc 中断 `interrupt_turn`）：事件源换成 Codex 的 item/turn 事件后，fold 骨架可留。**改造复用。**

### 2.4 审批 / 弹窗 / 选择器

- **permission footer 状态机**（`lib/mini_service.ml` 的 permission shared 状态机 + `lib/tui_live.ml` 的 `permission_footer`/`permission_options_of`/`permission_presentation`/`permission_edit_diff`）：已有 once/always/reject、always 二阶段、edit diff 预览、窄屏堆叠（<80 列）。Codex 的 approval overlay 是底部弹层：命令/补丁预览 + Yes / Yes-don't-ask-again（按命令前缀记规则）/ No + 键盘选择。**状态机改造复用，选项语义与文案重写**（Codex 的批准规则是 execpolicy 前缀规则，不是 opencode 的 permission pattern）。
- **select dialog / 命令面板**（`lib/tui_dialog.ml` 4,380 行：fuzzy 搜索、分组、footer hints、宽度档位）：Codex 的 model picker（模型+reasoning effort 二级）、resume picker、approvals/permissions picker、theme picker 都是底部 list 弹层。**机制改造复用，布局从居中 dialog 改为底部 overlay。**
- **diff viewer**（`lib/tui_feature.ml`：`parse_patch` 统一 diff 解析、`build_file_tree`/`flatten_file_tree`、`hunk_starts`、reviewed 集合、source 切换）：Codex `/diff` 是全屏 pager 式 diff（git diff + untracked）。**解析/文件树直接复用，呈现按 Codex 重写**；数据源换 git 工作区（ococ 的是 session snapshot diff，`lib/tui_data.ml:2095` `Session_diff.turn`）。
- **form/question 弹层**（`mini_service.ml` form blocker、`tui_live.ml` permission/form footer）：Codex 的 `request_user_input` / MCP elicitation 弹层可借 blocker 机制。**改造复用。**

### 2.5 Slash 命令 / keybind / 主题

- **slash 注册表结构**（`lib/tui_slash.ml`：`command` 记录含 aliases/arguments/conditional/context，autocomplete 排序与 padding 规则）：结构可借；**命令集全换**（Codex：`/model /approvals /permissions /diff /status /resume /new /compact /review /init /mention /plan /goal` 等，以克隆核对为准）。ococ 的 `/sessions /agents /variants /connect /pair /automations` 等无对应物。
- **keybind 表结构**（`lib/tui_keybind.ml`：254 条 definition + leader 机制）：Codex keymap 是另一套（`ctrl+c` 中断/退出、`esc` 中断、`ctrl+t` transcript、`ctrl+g` 外部编辑器、`tab` queue、`enter` steer 等，以克隆核对）。**表全换**；若 Codex 支持 keymap 配置文件，definition 结构可复用。
- **主题系统**（`lib/tui_theme.ml` token 模型 + `lib/tui_themes.ml` 32 主题数据）：Codex 主题是 syntax highlighting theme（.tmTheme 风格）+ 少量 UI 色。**token 解析手法可借，数据与发现路径全换。**
- **通知/声音**（`lib/tui_attention.ml`）：Codex 有 `tui.notifications` 配置。**决策状态机改造，声音数据弃。**
- **session 内查找**（`lib/tui_find.ml`）：Codex 无直接对应（有 transcript overlay 滚动）。低优先。

### 2.6 Queue / steer / 中断语义

`lib/mini_live.ml` 已有成熟实现：运行中 Enter = steer、leader+Enter = queue、queued→steer 提升、durable pending queue 状态行展示、esc 两段中断。Codex 是 Enter steer / Tab queue、esc 中断、ctrl+c 退出。**语义骨架改造复用，键位与文案换。** 这是 mini 路线相对 tui_app 的又一优势——tui_app 的 queue 语义埋在 31k 行状态机里，mini 的是独立状态机。

## 3. 非交互 exec / server / app-server / ACP 的现有对应物

### 3.1 非交互 exec（Codex `codex exec`）

对应物：`lib/run_cmd.ml`（`opencode run`）。

可改造复用的骨架：
- 参数解析与错误建议：`parse`、`unrecognized`（Levenshtein 拼写建议）、`validate` 的校验顺序；
- 输入合并：`merge_input`（message + piped stdin）——Codex exec 同样支持 stdin 追加 prompt；
- 文件附件：`prepare_files`/`prepare_file`（10MB 上限、mime 判断、base64）——对应 Codex `-i/--image`，需改图片专用语义；
- session 目标：`resolve_target`/`fork_session`——对应 `exec resume`/`fork`，ID 体系换 Codex thread id / rollout 文件；
- 传输注入点：`type transport = request -> (Turn.event -> unit) -> (unit, string) result`、`execute ~store ~transport ~sink`——occx 换成 core 的 turn 事件源即可；
- 双格式渲染：`type format = Default | Json`、`report_error`、`structured_error`。

必须重写的：
- 全部 flag 面（Codex：`-C/--cd`、`-m`、`-s/--sandbox`、`-a/--ask-for-approval`、`--json`、`-o/--output-last-message`、`--output-schema`、`--ephemeral`、`--ignore-user-config`、`resume/review` 子命令等）；
- JSONL 事件 schema（thread.started / turn.* / item.* 生命周期 vs opencode message/part 事件）；
- 人类可读输出的 cell 呈现（与 TUI 共用 entry 渲染，见 §2.3）；
- 退出码语义与 `--output-schema` 的结构化输出校验（ococ 无对应物）。

### 3.2 app-server（Codex `codex app-server`，JSON-RPC）

ococ **没有** app-server 对应物；最接近的零件拼图：

- **NDJSON JSON-RPC stdio 分发**：`lib/acp.ml` 全套——framing（约 3235 行起）、`initialize_result` 能力协商、方法分发、服务端通知（`update_notification`/`agent_message_chunk`/`tool_call_update`）、结构化错误（`rpc_error`、`invalid_params` 等）。app-server 的 thread/turn/item 方法集、approval 服务端请求（server→client request + 等待回复）需要在这套骨架上新写；注意 ACP 的通知模型与 app-server 的 item 生命周期通知不同，**翻译层重写，分发/framing 复用**。
- **websocket transport**：`lib/websocket.ml`（182 行 codec）+ `lib/http_server.ml` 的升级/鉴权骨架，可支撑 app-server 的 `--listen ws://` 形态；`lib/mcp.ml` 里也有 JSON-RPC over websocket client 先例（约 3424 行）。
- **事件生产者模式**：`lib/server_events.ml` 的"内部事件→线格式"生产者组织方式可借，事件名/形状全换。
- **schema 生成**：`lib/openapi.ml` 的生成思路可借作 app-server 的 JSON schema 导出（Codex 有 `generate-json-schema`），实现重写。

### 3.3 ACP / MCP server

- ococ 有 ACP server（`lib/acp.ml`，`opencode acp` 子命令）。Codex 主线**没有 ACP**（有 app-server + `mcp-server`）。若 occx 严格 1:1，ACP 表面**不做**，`acp.ml` 只作 §3.2 的骨架来源；是否保留 ACP 作为 occx 额外表面需用户拍板（与"完全照抄"原则冲突，默认不做）。
- Codex `mcp-server`（把 Codex 本身暴露为 MCP tool，如 `codex`/`codex-reply`）：ococ 的 MCP 是 client 侧（`lib/mcp.ml` 等，非本范围），server 侧只有 ACP 的 stdio JSON-RPC 经验可借，**基本新写**。

### 3.4 HTTP server / Web UI（Codex 无对应物）

`lib/protocol.ml` 217 条 REST 路由、`lib/server_handlers.ml`/`server_gap.ml`/`server_seed.ml`/`server_media.ml`/`server9.ml`、`lib/server_sse.ml` 的 `/api/event`、`web/` + `lib/web_bundle.ml` 的 Web UI、`lib/server_auth.ml` 的 opencode 鉴权——Codex 没有 `serve` Web 表面，**整组弃用**（仅 `http_server.ml` 骨架与 `websocket.ml` 留作 app-server transport）。这是本范围最大的"负资产"：约 27k 行 server + 3.8k 行 web 不进 occx，开发清单里应明确标注删除/不移植，避免误当复用率。

### 3.5 Completions / app 元信息

`lib/completions.ml` 的静态脚本机制可留，脚本内容按 Codex 命令面重生成（Codex 用 clap_complete 生成 bash/zsh/fish/powershell/elvish）；`lib/app.ml` 改名改版即可。

## 4. 复用评级汇总

| 资产 | 评级 | 改什么 / 说明 |
|---|---|---|
| `vendor/notty/` 全部 | **直接复用** | 引擎不变；注意 uutf 依赖与 Win32 守卫已就绪 |
| `lib/tui_notty.ml` 能力探测/raw mode/SGR/OSC8 | **直接复用**（删 OSC7501） | 默认不进 alt-screen、不捕获鼠标需在调用层改 |
| `lib/tui_graphics.ml` | 直接复用 | 图片协议选择 |
| `lib/websocket.ml` | 直接复用 | app-server ws transport |
| `lib/app.ml`、`bin/main.ml` | 直接复用 | 改名/版本 |
| `lib/mini.ml` + `mini_live.ml` + `mini_service.ml` | **改造复用（TUI 地基）** | entry 模型换 Codex cells；footer/statusline 换 Codex 布局与文案；slash 集换；permission 状态机换 approval 语义；queue/steer 键位换 Tab/Enter；config 换 TOML 键 |
| `lib/tui_input.ml` | 改造复用 | @ 数据源换文件 fuzzy；`!` shell 模式；图片 chip；placeholder/文案 |
| `lib/tui_dialog.ml` select/palette 机制 | 改造复用 | 居中 dialog → 底部 overlay；picker 内容全换 |
| `lib/tui_message.ml` markdown/高亮内核 | 改造复用（先抽模块） | 主题 token、cell 前缀、table/heading 规则按 Codex 重校 |
| `lib/tui_feature.ml` diff 解析/文件树 | 改造复用 | 数据源换 git diff；呈现换 Codex `/diff` pager |
| `lib/tui_live.ml` permission footer / 流式 fold | 改造复用 | approval 选项语义（execpolicy 前缀规则）重写 |
| `lib/tui_pixel.ml` cell 绘制手法 | 改造复用（摘手法） | 布局常量全弃 |
| `lib/tui_attention.ml` | 改造复用 | 通知决策留，声音数据弃 |
| `lib/run_cmd.ml` | 改造复用（exec 骨架） | flag 面、JSONL schema、输出呈现、退出码重写 |
| `lib/acp.ml` framing/分发/错误 | 改造复用（app-server 骨架） | 方法集、通知模型、approval 服务端请求新写 |
| `lib/http_server.ml` 骨架 | 改造复用 | 只留 parse/路由/升级；鉴权/CORS/web 资产弃 |
| `lib/completions.ml` 机制 | 改造复用 | 脚本重生成 |
| `lib/tui_app.ml`（31k） | **基本重写** | 只摘局部逻辑（如 connect 表单校验思路）；状态机按 Codex cell/composer 模型新写 |
| `lib/tui_wiring.ml`、`tui_data.ml`、`tui_sidebar.ml`、`tui_screens.ml`、`tui_effects.ml`、`tui_automations.ml`、`tui_plugin_js.ml`、`tui_slot.ml` | 基本重写/弃 | opencode 独有表面（sidebar/tabs/pair/automations/插件）Codex 无对应物 |
| `lib/tui_keybind.ml` 表、`tui_slash.ml` 命令集、`tui_themes.ml` 数据 | 基本重写 | 结构可借，内容全换 |
| `lib/protocol.ml` 路由表、`server_*.ml`（除骨架零件）、`web/`、`web_bundle.ml`、`server_auth.ml` | **弃** | Codex 无 REST/Web 表面；明确不移植 |
| `lib/cli_wire.ml`、`lib/cli.ml` 命令面 | 基本重写 | 服务组装思路可借，命令/flag/help 全换 |

粗估复用率（本范围）：引擎+组件内核直接/改造复用约 **25–35%** 的行数产生价值；TUI 状态机、exec 事件层、app-server 方法层为新写主体。**不要用 107k 行 TUI 总量误导排期**——真正省的是终端引擎、编辑器、markdown/diff 内核、queue/permission 状态机这些"难写对"的部分。

## 5. 预计差距与风险

1. **Inline viewport 与 scrollback reflow（最高风险）**：Codex 靠 ratatui inline viewport + 历史 cell 写入终端 scrollback，resize 时重排历史。notty 是整屏 image 模型，mini 的 append-only scrollback 已接近，但 resize 后已输出历史的 rewrap、active cell 原地增量更新、footer 高度变化时的光标定位，都需要新写并在真实终端（tmux/kitty/wezterm/Windows Terminal）逐个验证。ococ 现有 `tui_notty.ml` 的整屏重绘经验不能直接平移。
2. **原生选择/滚动 vs 鼠标捕获**：Codex 默认不捕获鼠标（保留终端原生选择），ococ 主 TUI 默认捕获。occx 必须改默认，且 approval overlay 等弹层不能依赖鼠标。
3. **Approval 语义不同**：opencode permission 是 pattern 规则（once/always/reject + save patterns）；Codex 是 sandbox 模式 × approval policy + execpolicy 前缀规则记忆。footer 状态机可借，规则模型与文案、"don't ask again" 的落盘格式全是新的（与 core/权限范围强耦合，需跨范围对齐）。
4. **事件模型翻译**：TUI/exec/app-server 三个表面共用同一套 Codex item/turn 事件。ococ 的 `Turn.event`/`Message` part 模型是 opencode 的；若 core 范围决定保留内部模型再翻译，三表面的 fold/渲染都要多一层映射且易丢语义（如 reasoning summary 分段、exec 输出增量、patch apply 进度）。建议三表面直接消费 Codex 形态事件，翻译只发生在 provider 边界——此决策影响本范围全部改造量，需尽早定。
5. **Markdown 渲染细节对齐**：Codex 的 markdown 表格、代码块、链接、列表缩进有大量细节与快照测试；`tui_message.ml` 内核是按 opencode/tree-sitter conceal 语义写的，抽出后仍需逐项对 Codex 快照校准，不能假设"有 markdown 就够"。
6. **Composer 细节**：Codex composer 有图片附件 chip、`@` 文件 fuzzy（带路径补全）、`!` shell、`$` skill 提及、粘贴长文本、外部编辑器、历史搜索等；`tui_input.ml` 覆盖大半，但每项的触发条件/呈现都不同，属"改造"而非"换皮"。
7. **app-server 是新协议面**：方法集大（thread/turn/model/config/mcp/fs/command 等）、有服务端发起请求（approval、elicitation）、通知顺序与背压语义。`acp.ml` 骨架能省 framing/分发，但协议本身是净新增工作量，且需与 core 的 thread/rollout 模型对齐。
8. **exec JSONL 与退出码是脚本契约**：`--json` 事件、 `--output-last-message`、`--output-schema` 被外部脚本依赖，1:1 要求字段级对齐，`run_cmd.ml` 的 json 渲染经验只能省结构、省不了 schema 工作。
9. **性能/内存**：ococ 定位低配（RSS 上限 1G）；notty 整屏重绘 + 大 transcript 时 `tui_message.ml` 的行缓存（`line_image_cache`）经验可借，但 occx 的 scrollback 模型下要重新测长会话流式帧成本。
10. **Windows**：notty vendored 版已带 Win32 守卫与 winsize stub，是优势；但 Codex Windows TUI 行为（conhost/Windows Terminal、sandbox 提示）需单独对照，不能默认 POSIX 结论成立。

## 6. 关键证据索引

- 形态地基：`lib/mini.ml` 头注与 `scrollback_lines`/`entries_of_message`；`lib/mini_live.ml` 的 queue/steer 注释（约 252 行）与 `interrupt_turn`；`lib/mini_service.ml` permission/form 状态机。
- 引擎：`vendor/notty/notty.mli` 的 `I`/`A` API；`vendor/notty/VENDOR.md`（0.2.3、Win32 守卫）；`lib/tui_notty.ml` 的 `create_term`（约 1325 行）、能力探测（约 594–900 行）、`image_of_line`/`osc8`。
- 输入：`lib/tui_input.ml` 的 `paste`、`history_previous/next`、`mention_trigger`/`slash_trigger`、`autocomplete_mode`。
- 审批：`lib/tui_live.ml` 的 `permission_footer`/`permission_options_of`/`permission_presentation`/`permission_edit_diff`。
- Diff：`lib/tui_feature.ml` 的 `parse_patch`/`build_file_tree`/`hunk_starts`；数据源 `lib/tui_data.ml:2095` `Session_diff.turn`。
- Markdown：`lib/tui_message.ml` 的 `inline_markdown`（约 1360 行）、`syntax_keywords`（约 2850 行）。
- Slash/keybind/主题：`lib/tui_slash.ml` 的 `registry`；`lib/tui_keybind.ml` 的 `definitions`（254 条）；`lib/tui_themes.ml` 头注（32 主题）。
- Exec：`lib/run_cmd.ml` 的 `type format`、`parse`、`merge_input`、`prepare_files`、`resolve_target`、`type transport`、`execute`。
- 协议：`lib/protocol.ml` 的 `routes`（217 条）与 `match_route`；`lib/acp.ml` 的方法集与 framing（约 3235 行）；`lib/websocket.ml` 的 `accept_key`/`encode_frame`/`feed`；`lib/http_server.ml` 的 `parse_request`/`handle_inner`；`lib/server_sse.ml` 的 `/api/event` 首帧与 heartbeat。
- 规模：TUI+mini 106,955 行（`tui_app.ml` 30,961 为最大单文件）；`server_*.ml` 27,175 行；本范围相关测试约 80 个文件（`test/test_tui*.ml`、`test_mini*.ml`、`test_server*.ml`、`test_acp.ml`、`test_run_cmd.ml`、`test_protocol.ml`、`test_http_server.ml`）。
