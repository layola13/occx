# ococ 分析 D：存储 / 平台 / 构建发布 / 测试体系（供 occx 复刻 Codex 参考）

- 范围：只读分析 `~/workspace/ococ`（`occx` 分支，HEAD `bdf186a1`），不依赖 Codex 克隆；凡涉及 Codex 侧具体格式/路径之处，均标注「待对照确认」，不预设结论。
- 复用评级定义：**直接**＝原样或仅改名/改常量即可用；**改造**＝引擎/骨架保留、语义层按 Codex 重接；**重写**＝opencode 专属语义，occx 应新写（可借鉴写法）。

## 1. 模块/设施清单表

### 1.1 存储层

| 路径 | 行数 | 职责 | 复用评级 | 说明 |
|---|---:|---|---|---|
| `lib/sqlite_store.ml` | 3745 | SQLite 持久化总层：以系统 `sqlite3` CLI 长驻子进程为后端（零 OCaml 依赖），hex 字面量 `CAST(x'..' AS TEXT)` 传参防注入、结果 hex 编码回传、30s 超时、错误后文件库自动重连、0600 收紧、WAL 等 PRAGMA；内嵌 opencode 全量 schema（33 表，`full_tables`/`schema_sql`，约 L340 起）及 session/message/part/credential/project 等类型化 CRUD | **改造** | CLI 后端引擎（spawn/脚本执行/编码/重连/超时）与 Codex 无关，可整段保留；33 表 schema 与 CRUD 语义是 opencode 专属，occx 须按 Codex 的存储模型（待对照确认：rollout/会话文件、state DB 等）重写 schema 层。若 Codex 以文件（JSONL 等）为主存、SQLite 为辅，则本模块降为辅助存储，仍可复用引擎 |
| `lib/store_wiring.ml` | 627 | 打开库的接线层：路径解析（`OPENCODE_DB`/XDG）、migration journal 校验与原地升级、legacy `auth.json` 导入、credential 缓存加载、session 懒加载 backend（打开不载历史、按需物化、写穿透） | **改造** | 「懒加载 + 写穿透 + 打开时迁移/拒绝未知库」的骨架与内存约束强相关，值得保留；migration id 链、表名校验、legacy 导入全是 opencode 语义，须换成 Codex 的版本/迁移规则（待对照） |
| `lib/migrations.ml` | ~86KB | opencode 78/78 迁移体移植（旧库原地升级） | **重写** | 内容不可复用；「每条迁移独立事务 + journal 表」的机制可借鉴 |
| `lib/kv.ml` | 191 | KV 服务：JSON 值存 `kv` 表、无效 JSON 视为 miss、前缀扫描按 key 序分页（含 Unicode 前缀上界计算） | **直接/改造** | 前缀上界算法与分页语义通用；是否保留取决于 Codex 是否有对应 KV 需求，无则可作内部缓存用，但注意「原版没有的不加」原则——内部使用不露面则无妨 |
| `lib/session_store.ml` | ~33KB | 内存 session store + backend 抽象（`store_wiring` 给它装 SQLite backend） | **改造** | backend 抽象与懒物化模式可留；session 数据模型是 opencode 的，occx 换 Codex thread/rollout 模型 |
| `lib/blob_store.ml` | ~22KB | blob 外置存储（media 内容外置、引用计数式 `blob_ref`） | **改造** | 若 Codex 有附件/图片落盘需求可改造复用；否则暂置 |
| `lib/snapshot.ml` | 837 | 文件系统快照：独立 snapshot git 仓库（`<data>/snapshot/<projectID>/<hash(worktree)>`）做 content-addressed capture/files/diff/restore，best-effort、过宽目录拒绝 | **改造** | git plumbing 封装（capture/tree/diff/restore、ignored paths）通用且成熟；触发时机、目录布局、与 revert 的绑定是 opencode 语义，Codex 若无等价功能则只保留 plumbing 供内部用或删除 |
| `lib/project_id.ml` | 301 | 项目标识：`sha1("git-remote:<host>/<path>")`，否则缓存 id（`<git-dir>/opencode`），否则 `sha1("directory:<dir>")`；自带 SHA-1 实现 | **改造** | SHA-1 与 remote 归一化可直接用；id 规则与缓存文件名须按 Codex 对照（待确认 Codex 是否有项目 id 概念） |
| `lib/repository.ml` | 343 | 仓库引用解析（host/path/segments/branch 校验、错误类型） | **直接/改造** | 解析逻辑基本通用，错误文案按 Codex 改 |
| `lib/repository_cache.ml` | 225 | 仓库物化缓存：缺失/过期则 clone、每日最多 refresh 一次（时间戳存 KV）、同路径并发串行化（per-path lock） | **改造** | clone/refresh/锁机制通用；缓存目录与 KV key 前缀改名即可。Codex 若无此功能则不启用 |

### 1.2 平台 / 文件系统层

| 路径 | 行数 | 职责 | 复用评级 | 说明 |
|---|---:|---|---|---|
| `lib/platform.ml` | 2441 | 统一平台接口，全部平台判断收口于此。子模块：`Android`（Termux 检测/linker64）、`Ca`（CA 策略）、`Paths`（home/data/cache/config/state/tmp/bin/log/repos/db 根目录，XDG + Win32 APPDATA/LOCALAPPDATA 双布局）、`Which`（PATH/PATHEXT/伴随 exe 发现）、`Process`（spawn/fork_detached/kill_tree、pipe+console 安全 select、random_bytes）、`Terminal`（raw/console mode）、`Shell`（pwsh/gitbash/zsh/posix 解析）、`Deps`（系统依赖发现与安装提示）、`Git`、`Open`、`Clipboard` | **直接（Paths/Deps 改造）** | 这是 occx 最值钱的资产之一：Process/Terminal/Shell/Which/Git/Open/Clipboard/Android 与产品语义无关，原样保留。`Paths` 的布局算法（XDG/Win32 双根、env 覆盖、mkdir_p、ensure_directories）保留，但根目录名与 env 名（`OPENCODE_CONFIG_DIR`/`OPENCODE_DB`/`OPENCODE_TEST_HOME` 等）须换 Codex 对应物（待对照）；`Deps` 的依赖清单（required: sqlite3；optional: curl/zstd/gzip/ffmpeg/git/openssl/rg）按 occx 实际运行时依赖重列 |
| `lib/fs_util.ml` | 69 | 安全读/路径 resolve 的失败回退语义（NotFound/EPERM 回退、其余致命；win32 大小写保留） | **直接** | 纯通用工具，错误形状标签按需改名 |
| `lib/fs_search.ml` | 319 | 文件索引搜索：FFF 层（VCS 目录内、.gitignore 感知、子序列模糊匹配）+ ripgrep 层（`rg --files --hidden` 建索引、10s 缓存、无 rg 时纯 walk 回退、上限 10 万条/深度 32） | **改造** | 索引与缓存机制可直接服务 Codex 的文件提及/搜索类功能（待对照确认形态）；env 开关 `OPENCODE_DISABLE_FFF` 改名，排序/打分语义按 Codex 对照调整 |
| `lib/worktree.ml` + `lib/worktree_wire.ml` | 1596+447 | worktree/workspace 子系统：schema 类型、create/remove/list/refresh、stored-row claim、slug 生成、git worktree plumbing、事件 JSON、错误映射 | **改造** | git worktree plumbing 与 slug 生成通用；schema/事件/错误文案是 opencode 协议面，Codex 若有 worktree 类功能则按其语义重接，无则只留 plumbing |
| `lib/gc_policy.ml` + `lib/mem_stubs.c` | ~15KB+169 | 低内存策略：GC 参数分档（`--mem`/`OPENCODE_MEM`）、idle compaction、glibc `mallopt` 调优（固定 mmap threshold、限制 arena）使堆块释放即 unmap | **直接** | 与 RSS 红线绑定，occx 原样继承；env 名改名 |
| `lib/pty_stubs.c` | 962 | PTY spawn/resize（forkpty；Windows ConPTY 全套）、uname、mem_total、unsetenv、glibc 2.31 符号垫片（dlvsym 转发 `__isoc23_strtol`、pthread/dl/util 并入 libc 的符号等） | **直接** | 平台底座，与产品无关；符号垫片是 glibc 地板的关键，勿动 |
| `lib/spawn_stubs.c` | 440 | Windows pipe/console 就绪检测（PeekNamedPipe/PeekConsoleInput）、random_bytes（bcrypt）、process_alive/wait | **直接** | 同上 |
| `lib/term_stubs.c` | 236 | 信号/崩溃时 C 层恢复终端模式（鼠标跟踪、bracketed paste、alt screen、kitty 键盘栈），OCaml handler 来不及跑的场景兜底 | **直接** | TUI 只要还在就必须留 |
| `sqrequest/`（独立程序） | — | 纯 OCaml 传输程序（TLS/HTTP、DNS、CA），与主程序同目录伴随发布；主程序侧发现顺序见 `lib/sqrequest.ml`：`$OPENCODE_SQREQUEST` → exe 同目录 `sqrequest` → `sqrequest-*` 变体名等 | **直接/改造** | 传输本身与产品无关，可原样伴随 occx；但注意其 TLS 指纹是为 opencode free 网关复刻的 Bun 形状，Codex 后端是否需要/接受该指纹须对照验证；env 名改名。`sqrequest/sq_platform.ml` 是 platform 契约的镜像（独立二进制不能 link 主库），改 platform 时两边同步 |

### 1.3 构建 / 发布设施

| 路径 | 职责 | 复用评级 |
|---|---|---|
| `dune-project` | `(lang dune 3.0)`、`(name ocaml_opencode)`，极简 | 直接（改名） |
| `ocaml_opencode.opam` | 依赖仅 ocaml ≥4.14 <5.4、dune ≥3.0（build）、uutf ≥1.0；`dune build/install -p name` | 直接（改名；注意实际用 dune 3.25 构建，见 §3） |
| `lib/dune` | 单 library `ocaml_opencode_lib`，依赖 unix/threads/notty/notty.unix，foreign_stubs 四个 C 文件，OS 条件 C flags（Win32 无 -fPIC、非 Win32 `-lutil`） | 直接（改名） |
| `bin/dune` + `bin/main.ml` + `bin/link_flags.ml` | 两个 executable：`main`（public_name `opencode`）与 `pty_daemon_main`（public_name `opencode-pty`）；link_flags 由 OCaml 程序按 env（`OCC_NO_PIE`/`OCC_NO_EXPORT_DYNAMIC`/`OCC_STATIC` 等）生成 sexp；`main.ml` 做 SIGPIPE 忽略、Windows 二进制模式、`--mem` 剥离、pty daemon argv0 分发 | 直接/改造（改名 + 入口分发按 Codex 改） |
| `vendor/notty/` | vendored notty 0.2.3（Win32 console 支持），独立 dune project scope，唯一外部依赖 uutf | 直接 |
| `release/build.sh` | release 打包：`OCC_NO_EXPORT_DYNAMIC=1 dune build --profile release bin/main.exe sqrequest/sqrequest.exe`，glibc 地板校验（objdump，超 2.31 失败），strip + debug 分离，产 `cli-<target>-<version>.tgz`（包内 `package/bin/opencode`+`sqrequest`+web/）与 standalone archive、checksums、latest.txt；12 个 target 命名表（linux/darwin/windows × x64/arm64 + baseline/musl），但只构建宿主 target，交叉需对应工具链 | 改造（命名/包形状按 Codex 发布形态对照后决定；strip/glibc 校验/伴随 sqrequest 的机制保留） |
| `release/install.sh` | 安装器：`-v/-b/--no-modify-path`，装到 `~/.opencode/bin`，建 `opencode2` shim，按 shell 写 PATH，校验 checksums，下载源由 `OPENCODE_RELEASE_BASE_URL` 指定（无默认源） | 改造（同上） |
| `lib/release.ml` | channel/version/target/pack/install 形状的纯逻辑（升级通道 URL、Rosetta/ARM 模拟/baseline/musl 探测、npm 包名迁移等） | 重写（opencode 发布语义；target 探测部分可摘） |
| `.github/workflows/test.yml` | ubuntu-22.04，OCaml 4.14.1，`opam install . --deps-only --with-test`，build 后全量 `dune runtest` | 直接（改名/改路径） |
| `.github/workflows/macos.yml` | 矩阵 macos-15 arm64 / ubuntu-24.04-arm / ubuntu-22.04 x64 原生构建，release profile + 平台测试，stage 后跑真实门禁 `bench/windows_gate.py`（mock hi、shell 工具轮、PTY TUI、free 模型 hi），打 tarball artifact（`opencode-fast`+`sqrequest` 并排） | 直接/改造（门禁脚本的 mock 形态按 Codex 协议改，骨架保留） |
| `.github/workflows/windows.yml` | windows-latest mingw OCaml，捆绑 sqlite3.exe/zstd.exe 进 zip，strip，ConPTY 门禁 | 直接/改造（同上） |
| `.github/workflows/android.yml` | Termux arm64：复用 linux-arm64 artifact patchelf 到 Termux glibc loader；musl-static 正式包（Alpine 构建、static-pie、捆绑 sqlite3/zstd/CA）；termux-docker 与模拟器门禁 | 直接/改造（occx 是否要 Android 面待决策；要则整套可继承） |
| `bench/` | `perf.py`/`compare.sh`/`charts.py`（性能对照）、`windows_gate.py`（真实门禁）、`android_sim_gate.py`、`stabcheck.py`、`hangbisect.py` | 改造（对照对象换 Codex 二进制） |
| `conformance/run.sh` | 与原版二进制逐字对照 harness（见 §2） | 直接（换对照对象与用例表） |

## 2. ococ 对齐 opencode 的方法论，及向 Codex 的迁移

证据：`docs/ALIGNMENT.md`、`docs/CONFORMANCE.md`、`docs/GAP-AUDIT.md`、`docs/UPSTREAM-2.6.4.md`、`conformance/run.sh`、`AGENTS.md`。

### 2.1 方法论要点

1. **对齐规范先行**（`docs/ALIGNMENT.md`）：开工即写死「1:1 语义复刻」的定义——内部实现是 OCaml，但一切可观察语义与原版一致：命令/参数/默认值、配置路径与格式、数据模型与 JSON 字段、API/协议、provider/model 命名与凭据、session/message/part 行为、流式事件、工具名/schema/permission/输出、错误信息与退出码、TUI 布局/键位/主题/交互。「原版没有的不加，原版有的逐段补齐；差异即缺陷。」
2. **双对照源**：原版源码（浅克隆，记录 HEAD hash）读作纯文本核对 + 已安装原版二进制作行为对照（记录版本与体积）。每段先核对行为，再实现、测试、本地 commit、汇报，自动继续下一段。
3. **逐字一致性 harness**（`conformance/run.sh`，615 行）：只跑无副作用调用（help/version/debug paths/未知 flag 与子命令/completions/参数校验错误），每例比较 stdout、stderr、退出码三者逐字一致才 PASS，单例 10s 超时；已知未覆盖差异写在脚本头部（不藏）。用例数从 73（46 PASS）长到 421，再到 **461/461 字节一致、46/46 help 一致**（`README_CN.md`、`docs/GAP-AUDIT.md`）。状态/网络依赖面（api、upgrade、stats 内容等）明确排除并注明理由；带时间戳/run id 的输出改走单元测试而非逐字比。
4. **差距审计**（`docs/GAP-AUDIT.md`，843 行）：全表面普查 lib 模块中的 stub/TODO/FIXME/not-implemented/approximation 标记（结论：无 TODO/FIXME、无命令 stub），与原版源码和各批报告交叉核对；给出证据化进度估计（可观察行为约 97%、深层语义约 91%），剩余差距逐条列明（handler stack trace 未复刻、kitty/sixel 图片协议、真交叉编译/签名等），不粉饰。`ALIGNMENT.md` 尾部同样维护「已知差距（摘要）」与后续顺序。
5. **原版单元测试移植**：把原版 ai+core 的单元测试成组移植为 OCaml 测试（session/permission/tool/tui/provider/server/config 组），与自写测试一起进 `test/dune` 注册表；未移植部分（624 个中只移植子集）在差距清单中明示。
6. **批次化并发 + 串行集成**：8 线并发小节、串行集成/测试/提交/推送/汇报；「禁止原创、禁止误删原版功能（grep 不到不等于原版没有，先核对再动）」。
7. **上游版本跟随**（`docs/UPSTREAM-2.6.4.md`，885 行）：目标从 v2.5.1 升到 v2.6.6 时，先做 diff 规模普查（11221 文件、按包分类），再「按表面分批吸收，不整体合并」，每批记录原版做法、已吸收项、未完项。
8. **真实门禁而非只编译**：CI stage 后跑 `bench/windows_gate.py`——隔离 profile 下 mock provider 真实回合、shell 工具真执行、PTY/ConPTY 下 TUI 渲染+输入回显+回复上屏、真实 free 模型回合；超时/无输出即 FAIL。成功标准曾定为「官方 free 模型真实推理答对」并达成。
9. **性能/内存对照**（`docs/BENCH.md`、`docs/LOWMEM-512M.md`）：同机同法测启动、RSS、体积，标注口径与限制，输的指标也写（如待命 CPU 官方赢）。

### 2.2 可原样用于对齐 Codex 的部分

- 全部流程骨架：对齐规范文档（换目标为 Codex 并记录其源码 HEAD 与二进制版本）、双对照源、批次并发+串行集成、差距审计与已知差距清单、证据化进度估计。
- `conformance/run.sh` 机制原样保留：换对照二进制与用例表（Codex 的 help/version/未知参数/校验错误面），三者逐字比、无副作用原则、已知差异写头部、状态依赖面排除并注明。注意 Codex 若在 help 中带版本/路径等动态内容，需像 ococ 处理内部版本后缀那样先探明并只剥离已核对的差异行。
- 原版单元测试移植策略：Codex 是 Rust 工程，其测试以 Rust 单测/快照为主（待对照确认形态）；移植时断言语义照抄、harness 用 OCaml 重写，快照类（TUI 渲染快照等）可直接作对照金标。
- 真实门禁骨架：mock provider 回合 + 工具真执行 + PTY TUI + 真实模型回合，mock 协议换 Codex 的（待对照）。
- 性能/内存对照口径与 RSS 红线（见 §3）。
- 一条需调整的经验：ococ 曾因 free 网关的传输指纹被迫复刻 Bun TLS 形状；occx 应在早期就验证 Codex 后端对 sqrequest 传输的接受度，避免后期返工。

## 3. 构建发布现状

- **工具链**：OCaml 4.14.1（CI `ocaml/setup-ocaml@v3` 固定），opam 只装依赖（实际仅 dune + uutf，notty 已 vendored）。上游实际使用 dune 3.25（`docs/BENCH.md`/`README.md` 记录）；本机 apt dune 3.14 构建时 `sqrequest/dune` 的 test stanza 模块共享会报错，需临时移除再还原——occx 若继续用旧 dune 须注意，或直接对齐 3.25。
- **二进制命名**：主程序 public_name `opencode`（构建产物 `_build/default/bin/main.exe`），另有 `opencode-pty`（pty daemon，同一二进制也可按 argv0 自分发，见 `bin/main.ml`），伴随程序 `sqrequest` 必须与主程序同目录（发现顺序见 `lib/sqrequest.ml`）。CI artifact 里主程序改名 `opencode-fast` 与 `sqrequest` 并排打包；release 包内为 `package/bin/opencode`。
- **版本语义**：`--version` 跟随对齐的原版版本（现 `opencode v2.6.6`），内部版本 0.1.x 显示在 `--help` 与 release tag（`v2.6.6-0.1.x`）。版本源在 `lib/cli_wire.ml`，`release/build.sh` 从中 sed 提取。
- **平台支持**：Linux x64/arm64、macOS arm64、Windows x64（mingw）、Android/Termux arm64（glibc 复用包 + musl-static 正式包）。12 个 release target 命名（baseline/musl 变体）已对版，但只原生构建宿主 target，真交叉编译未做；签名/公证未做（`docs/ALIGNMENT.md` 已知差距）。
- **glibc 地板**：2.31（Ubuntu 20.04 / Debian 11）。靠 `lib/pty_stubs.c` 的符号垫片 + release 链接 DT_NEEDED libdl/libpthread/libutil 实现，`release/build.sh` 构建后 objdump 校验、超限失败；实测产物最高 GLIBC_2.29。aarch64 构建可用 `GLIBC_FLOOR` 覆盖（垫片是 x86_64 专属）。
- **体积/链接**：release profile + `OCC_NO_EXPORT_DYNAMIC=1`（不用 Dynlink，去掉约 7.7MB dynsym）+ strip（debug 分离为 `.debug` 文件）+ 保留 PIE。Linux strip 强制，残留 `.symtab` 即失败。
- **运行时依赖**：不捆绑（Windows/Android 包除外，捆 sqlite3/zstd 等）。required 仅系统 `sqlite3`；optional：curl（sqrequest 缺失时回退）、zstd/gzip、ffmpeg、git、openssl、rg。首次启动列出缺失依赖并提示安装（`Platform.Deps`，按 apt/brew/pacman/dnf 给命令）。系统不需要 Bun/Node。
- **内存约束**（`AGENTS.md` 红线）：轻量快速、低配机优先，**总 RSS 禁止超过 1G**，推荐最低内存 512 MiB；实测最坏峰值 134MB（`docs/LOWMEM-512M.md`）。实现靠 `lib/gc_policy.ml` 分档 + `lib/mem_stubs.c` malloc 调优 + session 懒加载（`store_wiring`）+ 流式不全量缓冲等。occx 应原样继承红线与测量口径。
- **测试体系现状**：`test/` 共 1062 个 `test_*.ml`（约 248k 行），`test/dune` 单 stanza 注册 1058 个（4 个未注册：`test_cxu_gitplugin`、`test_ocamlfetch`、`test_sqhttp`、`test_sqprobe`），libraries 为 `str ocaml_opencode_lib`。命名以功能名 + 大量 `test_parNNN`（parity 批次）为主。全量 `dune runtest` 只在 GitHub Actions 跑（本地机器弱，`AGENTS.md` 明文），本地只跑改动相关测试；全量曾耗时 13–32 分钟（并行负载下）。另有 `conformance/`（逐字对照）、`bench/`（性能与真实门禁）两套外层验证。

## 4. occx 改名 / 双二进制共存预计要动的地方

前提决策（须先定，本文不预设）：occx 的用户可见名是 1:1 照抄 Codex（即二进制就叫 `codex`、配置/数据目录照 Codex 的，如 `~/.codex` 一类，待对照确认）还是叫 `occx`。1:1 原则指向前者，但与原版 Codex 同机安装会冲突；与 ococ 的 `opencode` 共存则无冲突。以下按「二进制名 X、内部工程名 occx」列改动面：

1. **dune 层**：`dune-project` 的 `(name ocaml_opencode)`、`lib/dune` 的 library 名 `ocaml_opencode_lib`（连带所有 `Ocaml_opencode_lib.` 引用与 `test/dune` 的 libraries）、`bin/dune` 两个 public_name（`opencode`→X、`opencode-pty`→X 对应名或取消 daemon 形态，取决于 Codex 是否有等价物）、`sqrequest/dune`（名字可保留 `sqrequest`，它是内部伴随程序、不露面；但与 ococ 同目录共存时若共用一份 sqrequest 须确认版本兼容，建议各带一份）。
2. **opam 层**：`ocaml_opencode.opam` 改名（如 `occx.opam`）、synopsis；依赖大概率不变（ocaml/dune/uutf）。
3. **入口与自识别**：`bin/main.ml` 的 `--mem`/`OPENCODE_MEM`、pty daemon 的 argv0 名与 `OPENCODE_PTY_DAEMON_CHILD` 标记、at_exit 日志等改名；`lib/cli_wire.ml` 的版本源与 `--version` 格式按 Codex 对照。
4. **env 命名空间**：lib 中 `OPENCODE_*` 出现约 284 处、60+ 个不同变量（`OPENCODE_CONFIG_DIR`/`OPENCODE_DB`/`OPENCODE_SQREQUEST`/`OPENCODE_RIPGREP_PATH` 等）。occx 应整体换成 Codex 的 env 面（待对照清单），内部专用变量（如 mem 分档）可用 `OCCX_*` 前缀避免与原版/ococ 串扰。这一项是改名工作量大头，建议先做 env 普查表再动手。
5. **配置/数据目录隔离**：`Platform.Paths` 的根目录名（data/cache/config/state/log/bin/repos 均为 `opencode` 子目录，db 为 `opencode.db`）换成 Codex 布局（待对照）；项目级配置发现（`opencode.json(c)`、`.opencode/` 目录等，属配置层分析范围）同步换。隔离原则：occx 不得读写 ococ 的 `~/.local/share/opencode` 等目录，反之亦然；若二进制名取 `codex` 且目录照原版，则与原版 Codex 是「同名同目录」——这正是 1:1 复刻的预期（可互换使用），但测试时须用隔离 HOME/目录覆盖变量，避免污染真实数据（ococ 的 conformance 已有此教训：原版侧状态挂起导致假失败）。
6. **release 脚本**：`release/build.sh` 的 `APP=opencode`、包名 `@opencode/cli-<target>`、`cli-<target>-<version>.tgz`、standalone archive 名、debug 文件名、web bundle 伴随（Codex 若无 web UI 则去掉 `web/` 与 `release/embed_web.ml`）；`release/install.sh` 的 `INSTALL_DIR=~/.opencode/bin`、`opencode2` shim（Codex 无此物则删）、banner 文案、`OPENCODE_RELEASE_BASE_URL`。CI 四个 workflow 的 artifact 名（`special-opencode-fast-*`）、stage 改名（`opencode-fast`）、门禁脚本路径同步改。
7. **C 层符号**：`lib/*stubs.c` 中 `ocaml_opencode_*` 前缀符号（malloc_tune/trim/dlvsym 等）可保留不改（内部符号，不露面），改名纯属整洁，优先级低；但若 occx 与 ococ 未来要同进程/同库共存则必须改——当前双二进制形态无此需要。
8. **文档与规范**：新建 occx 版 `docs/ALIGNMENT.md`（目标 Codex 版本/HEAD）、`AGENTS.md` 方向段改写（保留 RSS 红线、工具调用语言、glibc 地板、凭据不入仓等通用条目；删 opencode 专属条目如 free 模型测试模型名、sqrequest 指纹目标等，换 Codex 对应约束）。
9. **测试注册表**：`test/dune` 是单行巨型 names 列表（1058 个），occx 新测试继续往里加会与 ococ 旧测试混杂；建议 occx 测试用统一前缀（如 `test_cx_*`）或拆 stanza，并决定 ococ 旧测试在 occx 分支的去留（保留作回归 vs 逐步删除——删测试等于删复用模块的保护网，建议随模块去留同步处理）。

## 5. 关键证据（文件路径）

- 对齐方法论：`docs/ALIGNMENT.md`、`docs/CONFORMANCE.md`、`docs/GAP-AUDIT.md`、`docs/UPSTREAM-2.6.4.md`、`conformance/run.sh`、`AGENTS.md`
- 存储：`lib/sqlite_store.ml`（schema 约 L340 起、后端说明在文件头）、`lib/store_wiring.ml`（文件头即接线契约）、`lib/kv.ml`、`docs/SQLITE.md`（注意：该文档写于五表阶段，现已 33 表，细节以代码为准）
- 平台：`lib/platform.ml`（文件头子模块总览；`Paths` L227、`Which` L588、`Process` L683、`Terminal` L1477、`Shell` L1678、`Deps` L1938）、`docs/PLATFORM.md`
- 内存：`AGENTS.md`（RSS<1G 红线）、`lib/gc_policy.ml`、`lib/mem_stubs.c`、`docs/LOWMEM-512M.md`、`docs/BENCH.md`
- 构建发布：`dune-project`、`ocaml_opencode.opam`、`lib/dune`、`bin/dune`、`bin/main.ml`、`bin/link_flags.ml`、`release/build.sh`、`release/install.sh`、`docs/RELEASE.md`、`.github/workflows/{test,macos,windows,android}.yml`、`bench/windows_gate.py`
- 测试：`test/dune`（1058 注册）、`test/`（1062 文件/约 248k 行）
- sqrequest 伴随与发现：`lib/sqrequest.ml`（文件头发现顺序）、`sqrequest/sq_platform.ml`（platform 镜像契约）
