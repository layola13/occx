# occx 分析 A：ococ 的 CLI / 配置 / 认证 / provider / 网络传输层

- 范围：`~/workspace/ococ`（`occx` 分支，基于 main `bdf186a1`）中 CLI 入口、配置、认证/OAuth、provider/模型目录、HTTP/WebSocket 传输。
- 方法：只读盘点（`ls`/`wc -l`/`grep`/文件头注释），未改仓库、未逐行读大文件。行数为盘点时 `wc -l`。
- 对照对象：openai/codex 正在克隆、未依赖；下文 Codex 侧描述按其公开 CLI 形态（`codex [PROMPT]`、`exec`/`review`/`login`/`logout`/`resume`/`mcp`/`completion` 等子命令、`~/.codex/config.toml` + `CODEX_HOME`、ChatGPT OAuth / API key、`auth.json`、OpenAI Responses API 为主线）预估，**具体 flag/字段/默认值必须以克隆下来的版本逐项核对后才能定版**。
- 耦合程度定义：高 = 模块语义就是 opencode 的命令/配置/schema/文案，换 Codex 表面基本要重写该层；中 = 机制通用但夹带 opencode 命名/默认值/数据形状；低 = 与 opencode 无关的通用机制（TLS、HTTP、JSON、代理等）。
- 复用评级：**直接复用**（原样链接/调用，最多改名）／**改造复用**（保留骨架与机制，换表面语义）／**基本重写**（只借鉴思路或干脆弃用；弃用也算在这一档并注明）。

## 0. 总判断（先说结论）

1. **传输层是现成的，几乎不用动**：`sqrequest/`（纯 OCaml TLS 1.3/1.2 + HTTP/1.1 + 代理 + 解压 + WebSocket）+ `lib/sqrequest.ml`/`lib/http_engine.ml`/`lib/provider_transport.ml` 已经解决了"无 Rust、无 curl/Bun 依赖地发流式 HTTPS 请求"这个最难的问题。Codex 用 reqwest/rustls，occx 用 sqrequest 完全对位。
2. **Responses API 协议层已经有了**：`lib/provider_responses.ml`（2270 行）是完整的 OpenAI Responses 请求 lowering + 流式事件解析状态机；`lib/responses_ws.ml` 还有 Responses-over-WebSocket（`response.create`、`previous_response_id` 续传、sticky HTTP fallback）。Codex 的模型通信主线正是 Responses API，这是复用价值最高的一块。
3. **ChatGPT 登录也已经有了，而且就是 Codex 那套**：`lib/oauth_exec.ml` 里有 `openai_client_id = "app_EMoamEEZ73f0CkXaXp7hrann"`、`openai_issuer = "https://auth.openai.com"`、浏览器流本地端口 1455/1457、`/auth/callback`、authorize 参数 `codex_cli_simplified_flow=true`，以及 headless device 流（`/api/accounts/deviceauth/usercode`、`/codex/device`）。`lib/runner_provider.ml` 甚至已经把 ChatGPT OAuth 流量改道到 `https://chatgpt.com/backend-api/codex` 并带 `originator`/`chatgpt-account-id`/`x-codex-beta-features` 头。也就是说 occx 的"登录 + 打 Codex 后端"在 ococ 里已有可运行的先例，差的是 Codex 的存储格式与文案。
4. **CLI 表面和配置表面必须重写**：`lib/cli.ml` 33030 行是 opencode v2.6.6 命令面（help 文本、flag、分发、错误措辞）的 1:1 复刻，对 Codex 只有"手写参数解析 + help 拼装 + Did-you-mean"等手法可借，内容不可复用。配置是 JSONC（`opencode.json/jsonc`、XDG 路径、`{env:}`/`{file:}` 替换），Codex 是 TOML（`config.toml`、profiles、`-c key=value` 覆盖）；仓库里**没有 TOML 解析器**（`grep -rn toml lib/*.ml` 只有 formatter/语法高亮/plugin manifest 的提及），这是配置层最大的新建项。
5. **多 provider 体系对 Codex 是过剩的**：ococ 有 332 个 provider 的 models.dev 目录 + 十几个协议适配器（Anthropic/Bedrock/Gemini/…）。Codex 是 OpenAI 单厂商 + 自定义 `model_providers`（Responses/Chat wire API）+ `--oss` 本地模型。occx 只需要 Responses（+ 少量 Chat Completions 兼容），其余 provider 模块应留在树里不链接进 occx 二进制，或仅作 `--oss`/自定义 provider 的后备。
6. **架构建议**：不要改 `lib/cli.ml` 的 opencode 语义。新增 occx 自己的入口（`bin/occx_main.ml` 或同二进制 argv0 分发）+ 一组 `lib/codex_*.ml`（CLI 解析、config.toml、auth.json、模型目录、exec JSONL 事件），向下调用现有传输/Responses/OAuth/工具/TUI 机制。这样 ococ 与 occx 可在同一分支共存、共用 `_build`，也方便对照测试。`bin/main.ml` 已有 argv0 分发先例（`opencode-pty` daemon 模式）。

## 1. 模块清单

### 1.1 CLI 入口与命令面

| 路径 | 行数 | 职责 | opencode 耦合 |
|---|---:|---|---|
| `bin/main.ml` | 67 | 进程入口：SIGPIPE 忽略、binary mode、`--mem` 剥离、`Gc_policy.configure`、pty daemon argv0 分发、`Cli.run argv` | 中（机制通用，`OPENCODE_MEM`/`opencode-pty` 命名耦合） |
| `bin/link_flags.ml` | 99 | 生成链接 flag sexp（PIE/no-export-dynamic/static 等 env 开关） | 低 |
| `bin/pty_daemon_main.ml` | 4 | pty daemon 独立入口壳 | 低 |
| `lib/cli.ml` | 33030 | opencode 全部命令面：67 个 `*_help` 文本、通用 flag 解析（约 1413 行起）、子命令分发（文件尾 `dispatch`：run/mini/auth/login/models/session/debug/acp/stats/service/serve/mcp/plugin/upgrade/uninstall/api/reload/machine/pair）、TUI/run/auth 的实际接线 | 高（内容即 opencode v2.6.6 表面） |
| `lib/cli_wire.ml` | 1198 | CLI 接线层：config entries 汇总、flag 解析、serve DB attach、identity/connect 注册、`release_identity`（版本 2.6.6） | 高 |
| `lib/completions.ml` | 87 | shell 补全脚本（与原版 `--completions` 字节一致的静态脚本） | 高（脚本内容）；机制低 |
| `lib/proxy_flag.ml` | 1084 | ococ 自创 `--proxy`（显式 URL / 本地 sing-box），非 opencode 原版 | 中（occx 是否保留是产品决策，Codex 无此 flag） |

### 1.2 配置

| 路径 | 行数 | 职责 | opencode 耦合 |
|---|---:|---|---|
| `lib/config.ml` | 1083 | `Config.t` schema 解码与合并（未知字段丢弃、诊断、latest/拼接/overlay 合并规则） | 高（schema 即 opencode config） |
| `lib/config_load.ml` | 5001 | 配置文件加载全流程：entry 优先级（managed policies → global → explicit → direct → project `.opencode` → inline → managed settings）、`{env:VAR}`/`{file:path}` 替换、JSONC 解析 | 高（路径/优先级/格式）；分层加载机制中 |
| `lib/config_discovery.ml` | 193 | 配置发现：`opencode.json/jsonc`、system/global/project/claude/agents 来源 | 高 |
| `lib/config_model.ml` | 52 | `provider/model#variant` 模型选择字符串解码 | 高（Codex 是裸 model id + reasoning effort） |
| `lib/config_observers.ml` | 310 | 单键 config observer 注册与重放（shell/websearch/compaction 等） | 中高 |
| `lib/config_wire.ml` | 124 | observer 接线到各域服务、reload 入口 | 高 |
| `lib/config_update.ml` | 310 | 全局配置原地 patch（jsonc-parser modify 语义，保留注释） | 高（JSONC 编辑）；"保留注释改配置"需求 Codex 也有 |
| `lib/config_watch.ml` | 130 | 配置 watch 计划（监视哪些目录/条目） | 中 |
| `lib/json.ml` / `lib/jsonc_edit.ml` | 857 / 780 | JSON 解析/打印、JSONC 编辑 | 低（通用） |
| `lib/platform.ml`（相邻） | 2441 | 平台路径（XDG 等）、shell 发现等 | 中 |

### 1.3 认证 / OAuth / 凭据

| 路径 | 行数 | 职责 | opencode 耦合 |
|---|---:|---|---|
| `lib/auth_login.ml` | 2429 | `auth login/logout/export/import/switch` 流程状态机（Integration method/form 形状、回调注入、可 mock） | 高（命令与 Integration 模型）；状态机手法中 |
| `lib/auth_models.ml` | 198 | `auth list` / `models` 命令的纯输出逻辑 | 高 |
| `lib/oauth_exec.ml` | 4766 | 各 provider OAuth 执行器：loopback 回调、device code、PKCE、command method；**含 OpenAI/ChatGPT 浏览器流（1455/1457、`/auth/callback`、`codex_cli_simplified_flow`）与 headless device 流**，及 Copilot/xAI/GitLab/Google/Poe/Snowflake 等 | 中（OpenAI 段与 Codex 同源；其余 provider 过剩） |
| `lib/oauth_refresh.ml` | 334 | token 刷新：expiring 判断、文件锁 + 进程内 pending、invalid_grant 措辞 | 中（机制通用，措辞耦合） |
| `lib/oauth_page.ml` | 192 | 本地 OAuth 回调的品牌 HTML 页（OpenCode logo/配色） | 高（视觉）；结构低 |
| `lib/credential.ml` | 439 | 凭据值模型（Key/OAuth/External）、内存 store、legacy 解码 | 中高（形状是 opencode credential schema） |
| `lib/credential_chain.ml` | 855 | AWS 默认凭据链 + Google ADC（SDK 行为复刻） | 低机制 / 对 Codex 基本无关 |
| `lib/provider_plugins.ml` | 1152 | provider 插件描述：auth method 注册、settings/header 推导、模型发现解码；含 `module Chatgpt`（issuer/token/revoke URL、token-sharing） | 中高 |
| `lib/provider_env.ml` | 104 | provider 环境变量名表（`OPENAI_API_KEY` 等） | 中 |

### 1.4 Provider 协议与模型目录

| 路径 | 行数 | 职责 | opencode 耦合 |
|---|---:|---|---|
| `lib/provider_responses.ml` | 2270 | **OpenAI Responses 适配器**：`default_base_url=https://api.openai.com/v1`、`path=/responses`、请求 lowering（`body`/`lower_message`/`lower_tool`）、流解析状态机（`create_parser`，处理 `response.output_item.added/done`、`response.output_text.delta`、`response.reasoning_summary_text.delta`、`response.function_call_arguments.delta`、`response.completed/failed/incomplete` 等）、usage/finish 映射 | 中（协议本身是 OpenAI 的；输入输出类型是 opencode 的 `Message`/`Turn.native`） |
| `lib/provider_openai.ml` | 2581 | OpenAI Chat Completions 适配器（`/chat/completions`），同时是 Responses 共用的 tool/message/error 类型基座 | 中 |
| `lib/provider_compact.ml` | 769 | Responses compaction（`POST <responses>/compact`、compaction_trigger、checkpoint） | 中（Codex 也有 remote compaction，形状需核对） |
| `lib/provider_error.ml` | 835 | provider 错误分类（模式表 + 自带小 regex 引擎） | 中 |
| `lib/provider_transport.ml` | 2127 | provider HTTP 传输执行器：重试（max 10、Retry-After 上限）、分阶段超时（headers 300s/chunk 900s）、curl 子进程（密钥走 config pipe 不进 argv） | 中（超时/重试默认值是 opencode 的） |
| `lib/ai_request_transport.ml` | 106 | 单请求 header 合并、fetch 选择、URL 渲染 | 低中 |
| `lib/provider3_wire.ml` | 541 | 工具 schema 投影/去重、hosted tool 声明、effort 更新标记 | 中高 |
| `lib/models_catalog.ml` | 3708 | models.dev 目录：provider/model 规范化、config overlay、可用性、default/small/resolve；注意注释明言 `openai-codex/openai-chatgpt never become providers` | 高 |
| `lib/catalog_fetch.ml` | 1254 | models.dev 拉取/KV 缓存/内置快照优先级 | 高 |
| `lib/catalog_snapshot.ml` | 7865 | 内置 models.dev 快照（gzip+base64 嵌入，原始 11MB JSON） | 高（数据） |
| `lib/catalog_marshal.ml` | 11985 | 生成代码：目录 Marshal 嵌入、启动免解码 | 高（数据/生成物） |
| `lib/provider_anthropic.ml` | 1933 | Anthropic Messages 适配器 | 中（协议通用，对 Codex 过剩） |
| `lib/provider_bedrock.ml` | 2634 | Bedrock Converse + Vertex | 同上 |
| `lib/provider_gemini.ml` / `provider_google_inter.ml` | 1117 / 1889 | Gemini / Google Interactions + xAI Responses | 同上（xAI Responses 段有参考价值） |
| `lib/provider_alibaba.ml` / `cohere` / `mistral` / `meta` / `zai_venice` | 1040/1093/1299/735/1081 | 各厂商 Chat/Messages 方言适配器 | 同上 |
| `lib/provider_media.ml` | 3567 | 图像/语音/转写/embeddings 协议形状 | 中（Codex 只有 image 输入/生成子集） |
| `lib/provider_packages.ml` | 246 | `@opencode/ai` provider 入口表 | 高 |
| `lib/provider_options_v1.ml` | 72 | v1 provider options 拆分 | 高 |
| `lib/provider_gateway.ml` / `provider_refresh.ml` | 14 / 41 | gateway URL 助手 / provider 刷新钩子 | 高 |
| `lib/runner_provider.ml`（相邻胶水） | 6130 | 请求路由总装配：选 provider/model、base_url 改道（**含 ChatGPT OAuth → `chatgpt.com/backend-api/codex` + `originator`/`chatgpt-account-id` 头**）、header 合并 | 高（装配逻辑）；其中 Codex 后端段是现成证据 |

### 1.5 网络传输

| 路径 | 行数 | 职责 | opencode 耦合 |
|---|---:|---|---|
| `sqrequest/sqrequest.ml` | 2824 | 独立请求程序：host 模式（NDJSON 帧、多路复用）、`--curl-compat` one-shot、`--ws` WebSocket 模式；fetch 语义重定向、代理 env（http/https/socks5）、gzip/deflate 纯 OCaml 解压、br/zstd dlopen | 低（刻意模仿 Bun fetch 的 header 形状是唯一耦合点） |
| `sqrequest/sq_tls.ml` | 1975 | 纯 OCaml TLS 客户端：TLS 1.3 主 + 1.2 ECDHE+AEAD 回退、X25519MLKEM768+X25519、ALPN 仅 `http/1.1`、证书链+主机名严格校验、PSK resumption | 低（ClientHello 是 Bun 形状） |
| `sqrequest/bear_tls_server.ml` 等 | 4895+401+256 | TLS 服务端/MLKEM/ChaCha 组件 | 低 |
| `sqrequest/sq_dns.ml` / `sq_platform.ml` / `sq_stubs.c` | 240/60/— | DNS、平台、dlopen/系统调用 C 桩 | 低 |
| `lib/sqrequest.ml` | 882 | 传输引擎选择与发现：`OPENCODE_TRANSPORT`（auto/sqrequest/curl）、`OPENCODE_SQREQUEST`、exe 同目录发现、帧契约 | 中（env 名与 Bun 契约耦合） |
| `lib/http_engine.ml` | 691 | 通用 HTTP 子进程引擎：sqrequest 优先、curl 回退、统一 `curl -i` 形状响应 | 中低 |
| `lib/responses_ws.ml` | 1147 | Responses WebSocket 通道：`response.create` 帧、`previous_response_id` 续传、拒绝续传重试、sticky HTTP fallback、`openai-beta: responses_websockets=2026-02-06` 头 | 中（协议是 OpenAI 的，beta 头/日期需与 Codex 核对） |
| `lib/websocket.ml` | 182 | RFC 6455 编解码（握手 accept、帧编码、增量解析），原用于 PTY 路由 | 低 |
| `lib/http_server.ml` | 3178 | HTTP 服务端（opencode serve/API 用） | 中高（Codex 无 serve 对应物；OAuth 回调/MCP 场景可借） |

## 2. 复用评级与改造点

### 直接复用（原样或仅改名/env 前缀）

- `sqrequest/` 整个程序（`sqrequest.ml`/`sq_tls.ml`/`sq_dns.ml`/`sq_platform.ml`/`sq_stubs.c`/bear_*）：occx 的网络底座。唯一要议的是 header 形状：现在刻意复刻 Bun fetch（`User-Agent: Bun/1.4.4`、header 顺序、JA3），Codex 后端对 occx 的期望形状（originator、User-Agent）要在请求层覆盖，不要改 TLS 形状本身，除非实测被拒。
- `lib/websocket.ml`（RFC 6455 编解码）、`lib/json.ml`、`bin/link_flags.ml`：通用件。
- `lib/http_engine.ml` 的引擎选择骨架：改 env 名（`OPENCODE_TRANSPORT` → 是否保留同名是兼容决策）即可。
- `lib/oauth_refresh.ml` 的刷新锁/expiring 机制、`lib/credential_chain.ml`（若 occx 要支持 Bedrock 类自定义 provider 才需要，默认不链接）。

### 改造复用（保留机制，换表面）

- `lib/provider_responses.ml`：**核心改造项**。请求 lowering 与流解析状态机保留；要换的是 (a) 输入模型：opencode `Message`/`Turn` → Codex 的 conversation item 模型（message/function_call/function_call_output/reasoning/custom_tool_call 等 item 序列）；(b) Codex 特有字段：`instructions`、`store=false`（ChatGPT 后端）、`reasoning.effort/summary`、`text.verbosity`、`include: ["reasoning.encrypted_content"]`、`prompt_cache_key`、`service_tier`、工具形状（function/custom `apply_patch`/web_search 等 hosted tool）；(c) 事件消费端：opencode 的 Turn 事件 → Codex 的 TUI/exec JSONL 事件。`options` 记录（`store`/`reasoning_effort`/`text_verbosity`/`service_tier`/`truncation` 等字段已存在）说明大半字段已有落点。
- `lib/responses_ws.ml`：续传/fallback 机制保留；核对 Codex 是否默认走 WebSocket、beta 头值与 `response.create` 帧字段差异。
- `lib/provider_openai.ml`：作自定义 provider `wire_api = "chat"` 与 `--oss` 本地模型（Ollama/LM Studio 兼容端点）的后备；其 tool/message 类型被 Responses 共用，动它要小心。
- `lib/provider_transport.ml`：重试/超时/流式读取骨架保留；默认值（headers 300s、chunk 900s、max_retries 10、Retry-After 上限 15min）按 Codex 的 reqwest 行为重新标定；错误分类换 `provider_error.ml` 的 Codex 侧措辞（限流/额度/上下文超长等用户可见文案）。
- `lib/oauth_exec.ml` 的 OpenAI 段：浏览器流（1455/1457、`/auth/callback`、`codex_cli_simplified_flow`、PKCE、id_token 解析 `chatgpt_account_id`）与 device 流直接对位 Codex `login`/`login --device-auth`；要换的是凭据落盘格式（→ `~/.codex/auth.json` 形状）、成功/失败文案、浏览器打开与提示顺序。其余 provider 的 OAuth 执行器不链接。
- `lib/provider_plugins.ml` 的 `module Chatgpt` 与 `lib/runner_provider.ml` 的 Codex 后端改道段（`chatgpt.com/backend-api/codex`、`originator`、`chatgpt-account-id`、`x-codex-beta-features`）：抽成 occx 的 auth/header 装配，`originator` 值按 Codex 实际值改（现为 `"opencode"`）。
- `lib/config_load.ml` 的分层加载/诊断/变量替换机制：可借骨架，但格式换 TOML、路径换 `CODEX_HOME`、层级换 Codex 的（system → user → profile → project `.codex/`（仅 trusted）→ `-c` 覆盖 → flag）。`lib/config_update.ml` 的"保留注释原地改配置"需求在 Codex 侧同样存在（`/model`、trust 决策写回 config.toml），需要 TOML 版等价物。
- `lib/auth_login.ml` 的状态机手法（回调注入、可 mock）：流程形状换成 Codex `login/logout/login status`。
- `lib/cli.ml` 的手法：手写 flag 解析、help 文本拼装、Did-you-mean（`unknown_subcommand`）、`--help` 优先于错误等已验证的 CLI 行为模式；`lib/completions.ml` 的静态脚本模式（Codex `completion <shell>` 同理，但脚本内容全换）。
- `bin/main.ml`：入口骨架保留，`--mem`/`OPENCODE_*` 命名与 pty daemon 分发按 occx 决策改；argv0 分发可扩展为 occx 入口。

### 基本重写 / 弃用

- `lib/cli.ml` 内容层（33030 行 help/分发/接线）与 `lib/cli_wire.ml`：Codex 命令面全新写（预计数千行级，远小于 cli.ml，因为 Codex 子命令少且无 serve/service/machine/pair 等）。
- `lib/config.ml` schema、`lib/config_discovery.ml`、`lib/config_model.ml`、`lib/config_wire.ml`/`config_observers.ml` 的 opencode 键集：换 Codex config schema（model、model_provider、approval_policy、sandbox_mode、profiles、mcp_servers、projects trust、features、tui、history 等）。
- `lib/models_catalog.ml` + `catalog_fetch/snapshot/marshal`（合计约 24000 行含数据）：Codex 模型目录是 OpenAI 模型清单（内置 + 远程刷新 + `model_catalog_json` 自定义），形状完全不同，重写一个小得多的目录模块；models.dev 的 332 provider 数据对 occx 无用，且会显著增大二进制（快照原始 11MB），应从 occx 链接中剔除。
- `lib/auth_models.ml`、`lib/oauth_page.ml` 品牌页、`lib/provider_packages.ml`、`provider_options_v1.ml`、`provider_gateway.ml`、`provider_refresh.ml`：弃用或按 Codex 表面重写小件。
- 其余厂商适配器（anthropic/bedrock/gemini/alibaba/cohere/mistral/meta/zai_venice/media）：默认不进 occx；仅当决定支持"自定义 provider 任意协议"时才逐个启用（Codex 官方只支持 responses/chat 两种 wire_api）。

## 3. 对复刻 Codex 的差距与风险

### 3.1 CLI 参数面

- Codex 是 clap（Rust）生成的表面：help 排版、错误信息（`error: unexpected argument '--x' found` + tip）、退出码、flag 位置规则（全局 flag 可出现在子命令前后）、`--` 处理、短 flag 组合等，都与 ococ 手写解析的 opencode 表面不同。ococ 的解析器是为 opencode 语义调的，occx 需要一套以 clap 行为为准绳的新解析层，并用对照测试（同一 argv 跑原版 codex 与 occx 比 stdout/stderr/exit code）锁住。ococ 已有这种对照方法论（docs/ALIGNMENT.md、461/461 用例字节一致），可直接沿用流程。
- 子命令集合不同：Codex 有 `exec`（非交互，含 `--json` JSONL 事件流、`--output-last-message`、`--output-schema`）、`review`、`resume`/`fork`（会话选择器）、`login`/`logout`、`mcp`（add/list/remove/login/logout）、`completion`、`sandbox`、`debug`、`apply`（`codex apply` 落 patch）、`cloud` 等（以克隆版本为准）；ococ 对应物只有 mcp/login/debug 的概念重叠。`exec --json` 的事件 schema 是全新表面，且是脚本用户最依赖的稳定性面，风险高、需优先对照。
- 全局 flag 语义不同：`-m/--model`、`-C/--cd`、`--add-dir`、`-i/--image`、`-a/--ask-for-approval`、`-s/--sandbox`、`--full-auto`、`--dangerously-bypass-approvals-and-sandbox`、`-p/--profile`、`-c/--config key=value`、`--oss`/`--local-provider`、`--search`、`--no-alt-screen` 等，ococ 无对应解析与校验逻辑（校验错误措辞也要照抄 clap）。
- 版本/更新：Codex `--version` 形状、更新检查与提示、安装方式（npm/brew/standalone）与 ococ 的 release 机制不同；occx 的分发与自更新要单独决策（可复用 ococ 的 release/install 脚本骨架，见仓库 `release/`）。

### 3.2 config.toml

- **无 TOML 解析器**是硬缺口：需要新写 TOML 解析（表、数组表、点分键、字符串/数字/布尔/日期时间、内联表）+ 带注释保留的编辑器（写回 trust/profile/model 选择时不破坏用户注释）。ococ 的 `jsonc_edit.ml` 经验可借，但代码不可复用。工作量中等，风险在边角语义（重复键报错位置、错误信息格式要与 Codex 的 toml crate 报错对齐到什么程度，需定标）。
- 分层与信任模型不同：Codex 配置层（系统/用户/profile/项目 `.codex/config.toml` 仅在 trusted 项目加载/`-c` 覆盖/flag），且有 requirements/managed config 约束层；ococ 的 entry 优先级与 managed policies 机制概念相近但规则不同，需按 Codex 规则重写合并逻辑（标量覆盖、表深合并、数组替换等细节逐项核对）。
- schema 全换：`model_providers.<id>`（`base_url`/`env_key`/`wire_api`/`http_headers`/`query_params`/`request_max_retries`/`stream_idle_timeout_ms` 等）、`mcp_servers`、`sandbox_workspace_write`（writable_roots/network_access）、`approval_policy`、`profiles.<name>`、`features.*`、`projects.<path>.trust_level`、`history`、`tui`、`shell_environment_policy`、`tools.web_search` 等。ococ 的 `Config.t` 无一可直接映射。
- 环境变量面全换：`CODEX_HOME`、`CODEX_API_KEY`/`OPENAI_API_KEY`、代理 env 等；ococ 的 `OPENCODE_*`（盘点中 cli/config/auth/provider 范围内出现数十个）默认不应带入 occx，除非有意兼容。

### 3.3 auth / login

- 好消息：OAuth 协议段同源（见 0.3）。差距在存储与表面：Codex 凭据存 `~/.codex/auth.json`（`tokens: {id_token, access_token, refresh_token, account_id}`、`last_refresh`、`OPENAI_API_KEY` 字段）或系统 keyring（`cli_auth_credentials_store` 配置）；ococ 存 SQLite credential 表 + Integration 模型。occx 必须实现 auth.json 读写（0600 权限、原子写）、keyring 后端（Linux secret service 是新建项，可先只做 file 并对齐报错）、`login --with-api-key`（stdin 读 key）、`login status` 输出、logout 清理语义。
- 刷新策略：Codex 按 `last_refresh` 与 token 过期主动刷新、401 时强制刷新重试；ococ 的 `oauth_refresh.ml` 是"expiring 才刷 + 文件锁"，机制可借，触发条件与失败措辞要按 Codex 改。refresh token 轮换下多进程并发写 auth.json 的竞态是已知风险点，要照 Codex 的锁/重读策略做。
- 账号/计划信息：id_token claims 解析（`chatgpt_account_id`、plan type）ococ 已有（`oauth_exec.ml:openai_account_id`）；Codex 的用量/限流展示（`/status` 里的 rate limits）走 ChatGPT 后端接口，ococ 无对应调用，需新建。
- 风险：ChatGPT 后端（`chatgpt.com/backend-api/codex`）不是公开 API，header/字段要求随 Codex 版本漂移；ococ 现有改道逻辑是 opencode 视角的快照，occx 必须以克隆的 Codex 版本发出的请求为准逐字段核对（originator、User-Agent、beta features、session/thread id 头等）。

### 3.4 OpenAI Responses API 与流式传输

- 协议主体已具备（`provider_responses.ml` 流解析覆盖 `response.*` 主要事件）。差距：(a) Codex 的 item 模型与工具集（shell/apply_patch/custom tool、web_search、image_generation、MCP 工具命名空间）映射到请求 `tools` 与回放 `input` 的细节；(b) reasoning item 的 `encrypted_content` 回放与 `store=false` 下的上下文重建；(c) compaction 形状（`provider_compact.ml` 是 opencode 的 compact 契约，Codex 的 remote compaction v2 需核对）；(d) 错误/限流事件（`error` 事件、`response.failed` 的 code，如 usage_limit_reached、context_length_exceeded）的用户可见措辞与重试决策。
- 传输：sqrequest 只做 HTTP/1.1（ALPN 仅 `http/1.1`），Codex/reqwest 默认 HTTP/2。对 OpenAI/ChatGPT 端点 HTTP/1.1 可用（ococ 已实证），但连接复用、多路复用、h2 特有行为差异在长会话/并行工具下可能暴露；WebSocket 路径（`responses_ws.ml`）若 Codex 默认启用，则 sqrequest `--ws` 模式已对位，需核对握手头与帧字段。代理：sqrequest 已支持 http/https/socks5 代理 env 与 CONNECT，覆盖 Codex 的代理面；`--proxy` 自创 flag 是否带入 occx 是产品决策（Codex 无此 flag，带入即偏离 1:1）。
- 超时/重试标定：ococ 的分阶段超时与重试上限是 opencode 数值；Codex 的 `stream_idle_timeout_ms`、请求重试与退避、429 处理需重新对齐，否则长思考模型下会出现"occx 先超时/多重试"的行为差异。
- 模型目录：Codex 模型清单（slug、context window、reasoning effort 档位、apply_patch 工具类型、截断策略等元数据）与 models.dev 形状无关，需新建目录模块 + 远程刷新（Codex 会拉取模型列表并缓存）+ `model_catalog_json` 覆盖。ococ 的目录代码（约 24000 行含快照数据）帮不上忙，且必须确保不被链接进 occx 二进制以控制体积（ococ 现二进制 strip 后约 36MB，其中目录快照占可观部分）。

### 3.5 跨层风险

- **单库耦合**：ococ 是单 dune library（`lib/` 300 个模块同库），`cli.ml`/`runner_provider.ml` 等大模块把各层粘在一起。occx 新入口若直接链接整库，二进制会带入全部 opencode 表面（体积、启动、误触发）；若拆库（core/transport/responses/auth 独立 library），要动 dune 结构与模块依赖图。建议先以"同库新入口 + 链接器死代码消除"起步，量测体积后再决定拆分粒度。
- **类型模型分叉**：Responses 适配器的输入输出绑在 opencode `Message`/`Turn.native` 上；occx 的 conversation item 模型若与之强行共用，会把 opencode 语义污染进 Codex 表面。建议在适配器外加一层 Codex item ↔ 适配器类型的转换，或把适配器泛化为纯 JSON 进出（`body`/`create_parser` 已接近 JSON 边界，改造成本可控）。
- **对照基线漂移**：Codex 迭代快，1:1 的对象必须是克隆下来的具体 commit；CLI/config/auth/模型目录四面都要建对照测试（help 快照、argv 错误、config 解析、auth.json 形状、请求体录制回放），否则"照抄"会悄悄漂移。ococ 的 conformance 方法（docs/CONFORMANCE.md）可直接迁移。

## 4. 关键证据索引

- 入口分发先例：`bin/main.ml`（argv0 `opencode-pty` daemon 分发、`Cli.run argv`）。
- opencode 命令面规模：`lib/cli.ml` 33030 行、67 个 `*_help`、文件尾 `dispatch` 子命令表；`lib/cli_wire.ml:release_identity` 版本 2.6.6。
- 配置格式：`lib/config_discovery.ml:names = ["opencode.json"; "opencode.jsonc"]`；`lib/config_load.ml` 头注释的 entry 优先级与 `{env:}`/`{file:}` 替换；全仓无 TOML 解析（`grep -rn toml lib/*.ml` 仅 formatter/高亮/manifest 提及）。
- ChatGPT/Codex 登录同源：`lib/oauth_exec.ml:1274-1275` `openai_client_id`/`openai_issuer`；`oauth_exec.ml:2415-2493` 1455/1457 端口、`/auth/callback`、`codex_cli_simplified_flow`；`oauth_exec.ml:1349` device 流 `/api/accounts/deviceauth/usercode`；`lib/provider_plugins.ml:358` `module Chatgpt`。
- Codex 后端改道先例：`lib/runner_provider.ml:3708` `https://chatgpt.com/backend-api/codex`，及 `originator`/`x-codex-beta-features`/`chatgpt-account-id` 头装配（约 3768-3783 行）。
- Responses 适配器：`lib/provider_responses.ml:10-13` adapter/base_url/path；`body`（873 行）、`create_parser`（1271 行）及 `response.*` 事件处理函数族（`on_output_item_added/done`、`on_text_delta`、`on_reasoning_delta`、`on_arguments`）。
- Responses WebSocket：`lib/responses_ws.ml:websocket_protocol_header = "responses_websockets=2026-02-06"`、`with_openai_beta`、续传/fallback 头注释。
- 传输：`sqrequest/README.md` 帧契约与代理/解压契约；`sqrequest/sq_tls.ml:1-8` TLS 1.3/1.2、ALPN `http/1.1`；`sqrequest/sqrequest.ml:2809-2811` `--curl-compat`/`--ws` 模式分发；`lib/sqrequest.ml` 头注释的 `OPENCODE_TRANSPORT` 引擎选择与发现顺序；`lib/provider_transport.ml:17-21` 超时/重试默认值。
- 模型目录规模与无关性：`lib/catalog_snapshot.ml` 头注释（原始 10989488 字节、332 provider 见 `catalog_marshal.ml:provider_count`）；`lib/models_catalog.ml` 头注释明言 `openai-codex/openai-chatgpt never become providers`。
- 测试存量（复用信心）：`test/` 共 1062 个测试文件，本范围有 `test_cli*.ml`（十余个）、`test_config*.ml`、`test_auth_login.ml`、`test_oauth_exec.ml`、`test_provider_responses.ml`、`test_http_engine.ml`、`test_models_catalog.ml` 等；occx 新表面需新建对照测试，不能指望这些测试覆盖 Codex 语义。
