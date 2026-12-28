# occx 分析 A（Codex 侧）：CLI / 配置 / 认证 / provider / 模型

- 对照仓：`~/workspace/codex` 浅克隆 HEAD `52baeae`（2026-12-23）。`codex-rs/` 下 132 个目录（crate 级）；版本字段在仓内为 `0.0.0-dev`（发布时注入），1:1 基线以此 commit 为准，不以版本号为准。
- ococ 侧依据：`ococ-A-cli-config-provider.md`（下称 A 报告）。
- 方法：只读盘点（ls/grep/wc），行数含测试。注意：此版本 Codex 已远超早期形态——命令面、auth 模式、provider 种类都大幅扩张，A 报告的预估需按本文修正。

## 1. Codex 侧清单（本范围 crate）

| crate（codex-rs/） | .rs 文件 | 行数 | 职责 |
|---|---:|---:|---|
| cli | 119 | 49,133 | 命令面总入口 `src/main.rs`（MultitoolCli/Subcommand）、mcp/plugin/marketplace/doctor/queue/remote-control/login 接线、snapshots 帮助快照测试 |
| config | 126 | 42,279 | config.toml schema（`config_toml.rs`）、分层 loader（`loader/mod.rs` 2,230 行）、requirements/managed 约束、merge、project trust、mcp/plugin/marketplace 编辑写回、tui keymap 配置 |
| login | 88 | 31,029 | OAuth 浏览器流（server.rs loopback）、device code、PKCE、token 存储/刷新、success page、outbound proxy |
| codex-api | 68 | 24,037 | Responses API 客户端：endpoint/、requests/、sse/、rate_limits、images/files/search、错误映射 |
| model-provider | 55 | 14,521 | provider 运行时：auth 装配/刷新、models endpoint、Bedrock/GCP 子目录、gateway auth、chatgpt_base_url |
| http-client | 53 | 14,268 | HTTP 客户端层（reqwest 封装、代理、重试） |
| models-manager | 19 | 5,420 | 模型目录：内置 `models.json`（722K，`bundled_models_response` include_str）、远程刷新、etag、文件缓存 `models_cache.json`、RefreshStrategy |
| backend-client | 22 | 5,611 | ChatGPT 后端客户端 |
| responses-api-proxy | 8 | 2,815 | 隐藏子命令：Responses API 代理（内部） |
| model-provider-info | 6 | 2,706 | `ModelProviderInfo`：base_url/env_key/wire_api/headers/aws/auth 等 provider 描述与校验 |
| secrets | 5 | 1,433 | 凭据存储抽象 |
| aws-auth | 7 | 1,314 | Bedrock AWS 凭据 |
| ollama / lmstudio | 7 / 2 | 1,056 / 463 | `--oss` 本地 provider 探测与模型拉取 |
| chatgpt | 4 | 926 | ChatGPT 后端类型 |
| keyring-store | 5 | 564 | 系统 keyring 后端 |
| codex-home | 3 | 325 | CODEX_HOME 解析、用户指令文件 |
| codex-client | 5 | 311 | 客户端小件 |
| config-schema | 1 | 43 | 生成 config JSON Schema 的小工具 |

本范围合计约 19 万行（含测试）。对照 ococ A 范围约同量级，但 Codex 的 config+login+cli 三块（约 12 万行）表面语义全是新的。

## 2. 用户可见面清单

### 2.1 命令面（cli/src/main.rs Subcommand 枚举，bin_name 固定 `codex`，usage 两行式）

- 无子命令：`codex [OPTIONS] [PROMPT]` 进交互 TUI；全局 flag 可与子命令混排（clap global + subcommand_negates_reqs）。
- 可见子命令：`agents`（会话总览）、`exec`（别名 `e`）、`review`、`login`（含 `login status`）、`logout`、`mcp`、`plugin`（含 marketplace）、`app-server` [experimental]（含 daemon/proxy/generate-ts/generate-json-schema）、`remote-control` [experimental]、`app`（仅 macOS/Windows）、`completion [shell=bash]`、`update`、`doctor`、`sandbox`（含 uninstall）、`debug`（models/app-server/prompt-input）、`resume`、`queue`、`archive`、`delete`、`migrate-rollouts`、`migrate-nfs-db` [experimental]、`unarchive`、`fork`、`exec-server` [EXPERIMENTAL]、`features`。
- 隐藏子命令：`tcp-tunnel`、`git-credential`、`execpolicy check`、`responses-api-proxy`、`debug trace-reduce/clear-memories`。
- 与 A 报告预估的差异：新增 agents/queue/archive/delete/unarchive/doctor/update/plugin/marketplace/remote-control/exec-server/migrate-*，且 `apply`/`cloud` 不在此版本顶层命令表（cloud 选项在 agents 内）。occx 命令面工作量比预估大一截。

### 2.2 全局/共享参数（utils/cli shared_options + cli main）

- `-c/--config key=value`（可重复，global，值按 TOML 解析、失败按字面字符串；已标记 deprecated 提示优先专用 flag）
- `--enable FEATURE` / `--disable FEATURE`（可重复，global）
- `-i/--image FILE`（逗号分隔多值）、`-m/--model`、`--oss`、`--local-provider lmstudio|ollama`
- `-p/--profile`：新版语义为在 base user config 上叠 `$CODEX_HOME/<name>.config.toml`（profile v2 文件式，不再是 config 内 `[profiles.*]` 表的旧语义，两者并存需核对）
- `-s/--sandbox`、`--approve-for-me`（别名 `--not-so-yolo`，自动展开 approvals_reviewer/approval_policy/sandbox_mode 三条 override）、`--dangerously-bypass-approvals-and-sandbox`（别名 `--yolo`）、`--dangerously-bypass-hook-trust`
- `-C/--cd DIR`、`--worktree`（托管 git worktree）、`--add-dir DIR`（可重复）
- `--remote ADDR`（ws/wss/unix app-server）、`--remote-auth-token-env ENV_VAR`
- exec 专属（exec/src/cli.rs）：`--strict-config`、`--skip-git-repo-check`、`--ephemeral`、`--ignore-user-config`、`--ignore-rules`、`--output-schema FILE`、`--color`、`--json`、`-o/--output-last-message`、`--thread-source`、resume 子命令（`--last/--all`）、review 参数（`--uncommitted/--base/--commit/--title`）

### 2.3 配置（config crate）

- 路径：`$CODEX_HOME`（默认 `~/.codex`）下 `config.toml`；profile 文件 `$CODEX_HOME/<name>.config.toml`；项目层 `.codex/config.toml`（仅 trusted 项目，project_trust.rs）；系统层 `/etc/codex/config.toml`；managed/requirements 层（`requirements.toml`、MDM、cloud config bundle、legacy managed_config.toml）。
- 格式：TOML；`--strict-config` 时未知字段报错；配置写回（trust、mcp add、plugin、marketplace）有专用 edit 模块（mcp_edit/plugin_edit/marketplace_edit），要求保留用户文件结构。
- 配置项大类（config_toml.rs ConfigToml 字段）：model/review_model/model_provider/model_context_window/auto_compact、approval_policy/approvals_reviewer/auto_review、sandbox_mode/sandbox_workspace_write/default_permissions/permissions、shell_environment_policy/allow_login_shell、instructions/developer_instructions/model_instructions_file/compact_prompt、forced_chatgpt_workspace_id/forced_login_method/cli_auth_credentials_store、mcp_servers/mcp_oauth_*、model_providers、profiles/profile、history/sqlite_home/log_dir、tui/hide_agent_reasoning/model_reasoning_effort/plan_mode_reasoning_effort/model_reasoning_summary/model_verbosity/personality/service_tier、model_catalog_json、chatgpt_base_url/openai_base_url、responses/responses_api_metadata、projects（trust）、web_search/tools/tool_suggest/code_mode、agents/goals/memories/skills/hooks/plugins/marketplaces/features、analytics/feedback/otel、windows、notice、oss_provider、realtime/audio、browser_use/computer_use、cloud/orchestrator、desktop（不透明 JSON）。
- 环境变量（本范围 grep 实测）：`CODEX_HOME`、`CODEX_API_KEY`、`OPENAI_API_KEY`、`CODEX_ACCESS_TOKEN`、`CODEX_CA_CERTIFICATE`、`CODEX_SANDBOX`、`CODEX_MANAGED_BY_NPM/PNPM/BUN/VITE_PLUS`、`CODEX_INTERNAL_ORIGINATOR_OVERRIDE` 等；另有大量内部/测试用 CODEX_*（authapi/refresh/revoke URL override 等）不应进用户面。

### 2.4 认证（login crate + protocol/src/auth.rs）

- AuthMode 共 8 种：`apikey`、`chatgpt`（OAuth 托管）、`chatgptAuthTokens`（外部宿主供 token）、`headers`、`agentIdentity`、`personalAccessToken`、`bedrockApiKey`、`bedrockAccessKeys`。远超 A 报告预估的「ChatGPT + API key」两种。
- login 表面：默认浏览器 OAuth；`--device-auth`；`--with-api-key`（stdin）；`--with-access-token`（stdin，CODEX_ACCESS_TOKEN）；隐藏 `--api-key`（已弃用，报错引导 --with-api-key）、`--experimental_issuer`、`--experimental_client-id`；`login status`；`logout`。
- 存储：`cli_auth_credentials_store`（file/keyring 等模式，keyring-store crate）；forced_login_method / forced_chatgpt_workspace_id 约束；token 刷新与多进程竞态在 login/auth 与 oauth_session_* 系列文件。
- PlanType 已扩到 free/go/plus/pro/prolite/promax/team/business/ent26 等多档。

### 2.5 Provider / wire API / 模型

- **wire_api 只剩 responses**：model-provider-info 明言 `wire_api = "chat"` 已移除并给出迁移报错文案。A 报告「Chat Completions 作后备」的计划作废，`provider_openai.ml` 对 occx 基本无用（仅错误文案对照价值）。
- 内置 provider：OpenAI（API key 直连 api.openai.com / ChatGPT 后端 chatgpt.com/backend-api/codex）、Amazon Bedrock（aws-auth + model-provider/amazon_bedrock）、GCP（model-provider/gcp）、Ollama、LM Studio（--oss）；自定义 `model_providers.<id>`：base_url、env_key/env_key_instructions、http_headers、query_params、request_max_retries、stream_idle_timeout、aws.profile/region/credential_export、gateway oauth 等，且有冲突校验（env_key 与 auth 等互斥，报错文案需照抄）。
- 模型目录：内置 models.json（722K）+ 远程刷新（etag、models_cache.json 文件缓存、RefreshStrategy 四档：Offline/Online/OnlineIfUncached 等）+ `model_catalog_json` 自定义覆盖 + `debug models [--bundled]` 输出原始目录 JSON。模型元数据含 reasoning effort 档位、context window、apply_patch 类型、截断策略等（model_info.rs）。
- codex-api 另有 images/files/search/rate_limits/guardian_assessment 等端点，超出纯 Responses 流式。

## 3. 与 ococ A 报告的对照映射

| Codex 项 | ococ 对应模块 | 复用评级 | 差距 |
|---|---|---|---|
| cli 命令面（49k 行，25+ 子命令） | lib/cli.ml 33030（opencode 面） | 基本重写（借解析/help 手法） | 子命令集几乎不重叠；clap help/错误/退出码需对照快照（cli/src/snapshots 现成可作 golden） |
| config 分层+schema（42k 行） | config_load/config 等 JSONC 体系 | 改造（分层/诊断骨架）+ 重写 schema | 无 TOML 解析器（最大新建项）；profile v2 文件式、requirements/cloud/managed 约束层、strict-config、写回编辑全是新语义 |
| login OAuth 浏览器/device（31k 行） | oauth_exec.ml OpenAI 段 | 改造复用（协议同源） | auth.json/keyring 存储、8 种 AuthMode、forced login/workspace、success page 文案、刷新竞态策略 |
| codex-api Responses（24k 行） | provider_responses.ml 2270 + responses_ws.ml | 改造复用（核心） | item 模型、hosted tools、images/files/search/rate_limits 端点、错误/限流措辞、WS beta 头核对 |
| model-provider 运行时（14.5k 行） | runner_provider.ml 装配段 | 改造复用（ChatGPT 改道段） | Bedrock/GCP/gateway auth 全新；provider 冲突校验文案 |
| http-client（14k 行） | sqrequest/ + http_engine/provider_transport | 直接复用 sqrequest | HTTP/1.1 vs h2、超时/重试数值重标定、CODEX_CA_CERTIFICATE |
| models-manager（5.4k 行+722K JSON） | models_catalog 等约 24k 行 | 基本重写（小模块） | 目录形状无关；需内置目录数据来源决策（照抄 models.json 数据？许可/更新方式）、etag/缓存/刷新策略、debug models 输出 |
| ollama/lmstudio（1.5k 行） | provider_openai（Chat 形状） | 改造复用 | 本地探测/模型列表接口；wire 已统一 responses，本地端点形状需核对 |
| keyring-store/secrets（2k 行） | credential.ml（SQLite） | 基本重写 | Linux secret service 新建；先 file 模式对齐报错 |
| responses-api-proxy（隐藏） | 无 | P2 新写或暂缺 | 内部命令，优先级低但 help/隐藏行为要对齐 |

## 4. 任务清单条目（本范围）

### P0（骨架与主线，先行）
1. clap 行为对照基线：抓取本 commit 全部 help（含子命令/隐藏命令）、argv 错误、退出码为 golden 快照；验收：occx 对同一 argv 输出字节一致（沿用 ococ conformance 方法）。
2. CLI 解析层新写：全局 flag（-c/--enable/--disable/-m/-p/-s/-C/--add-dir/--image/--oss/--yolo 等）+ 子命令分发骨架（exec/review/login/logout/resume/fork/mcp/completion/features 先行）；验收：help 快照 + 参数错误对照测试全绿。
3. TOML 解析器 + config 分层 loader（system/user/profile 文件/项目 trusted/-c 覆盖/flag 优先级、strict-config 未知字段报错）；验收：config 解析对照测试（同一 config.toml 两边 dump 有效配置一致）、错误信息对照。
4. auth.json file 存储 + login 三流（浏览器/device/--with-api-key）+ login status/logout，复用 oauth_exec OpenAI 段；验收：auth.json 形状/权限 0600 对照、mock issuer 全流程测试。
5. Responses 主线接通：provider_responses 改造为 Codex item 模型 + ChatGPT 后端/API key 双路 header 装配（originator 等逐字段核对本 commit）；验收：录制请求体对照、流事件回放对照、真实账号冒烟（hi 一轮）。
6. 模型目录最小版：内置目录 + model_catalog_json 覆盖 + debug models 输出；验收：debug models 与原版 JSON 结构对照（数据来源决策先行）。

### P1（补齐表面）
7. 其余子命令：agents/queue/archive/delete/unarchive/doctor/update/plugin+marketplace/sandbox/debug 子集/app-server 骨架；验收：help 快照 + 各命令行为对照。
8. 自定义 model_providers 全字段 + 冲突校验文案 + env_key；--oss ollama/lmstudio；验收：config 对照 + 本地 mock 端点测试。
9. 远程模型刷新（etag/models_cache.json/RefreshStrategy）+ rate_limits 展示数据；验收：缓存文件形状对照、离线/在线策略测试。
10. keyring 存储模式 + forced_login_method/workspace 约束；验收：存储模式切换与报错对照。
11. config 写回编辑（trust/mcp/plugin/marketplace 保留注释）；验收：写回后 diff 最小化对照测试。
12. completion 脚本生成（clap_complete 形状照抄）；验收：各 shell 脚本字节对照。

### P2（长尾/内部）
13. Bedrock/GCP provider 与 aws-auth；agentIdentity/personalAccessToken/headers 等 AuthMode；验收：mock 端点 + 报错文案对照。
14. responses-api-proxy、execpolicy、tcp-tunnel、git-credential 等隐藏命令；验收：隐藏 help 不可见性 + 基本行为对照。
15. cloud config bundle / requirements / MDM 约束层；analytics/otel/feedback 配置面；验收：约束生效对照测试。
16. update 自更新与安装方式对齐（CODEX_MANAGED_BY_* 探测）；验收：update 提示文案与路径对照。

## 5. 关键证据索引

- 命令表：`codex-rs/cli/src/main.rs:142` Subcommand 枚举；bin_name/usage 在 MultitoolCli 定义；FeatureToggles 在 main.rs:1012；LoginCommand 在 main.rs 约 524 行起。
- 共享参数：`codex-rs/utils/cli/src/shared_options.rs`；-c 覆盖：`utils/cli/src/config_override.rs:20`。
- 配置 schema：`codex-rs/config/src/config_toml.rs:174` ConfigToml；分层：`config/src/loader/mod.rs`；trust：`config/src/project_trust.rs`。
- AuthMode 八种：`codex-rs/protocol/src/auth.rs:9`。
- wire_api chat 已移除：`codex-rs/model-provider-info/src/lib.rs:115` 报错常量。
- 模型目录：`codex-rs/models-manager/src/lib.rs:21` bundled_models_response；`models-manager/models.json` 722K；缓存：`manager.rs:47` models_cache.json。
- exec 参数：`codex-rs/exec/src/cli.rs`。
