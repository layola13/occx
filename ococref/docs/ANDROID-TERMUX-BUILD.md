# Android Termux 编译教程（ococ / opencode-fast）

本文讲四条路，从易到难：

| 路线 | 适用 | 状态 |
|---|---|---|
| A. 已打包版零步运行 | 普通用户，Google Play 版 Termux | ✅ 真机验证（2026-12-22，用户手机 hi/TUI 通，性能好） |
| B. GitHub Actions 构建 | 维护者发版/复现正式包 | ✅ CI 验证（musl-static job + sim 门禁 + Termux gate 全绿） |
| C. 本地 Alpine arm64 复现 | 有 arm64 Linux/Docker 的开发者 | ✅ 与 B 同一脚本（`.github/scripts/android-musl-build.sh`） |
| D. 手机上源码编译 | 想在 Termux 里直接编 ococ | ⚠️ **未验证**（见文末，步骤为推导，未在真机跑通） |

背景原理见 `docs/ANDROID.md`，平台抽象见 `docs/PLATFORM.md`。
核心事实一句话：**正式包不是 bionic 程序，而是 musl
static-pie**；Play Termux 不能直接 exec 应用数据目录里的文件
（SELinux W^X），termux-exec 把启动改写成
`/system/bin/linker64 <elf>`，由 bionic 的 linker 加载我们的
musl 二进制。下面所有坑都来自这个组合。

---

## A. 已打包版：Play Termux 零步运行（已验证）

不需要 F-Droid Termux，不需要 `pkg install` 任何东西，
不需要 glibc-repo / glibc-runner / patchelf（那是已放弃的
POC 路线，Play 版 Termux 根本装不上 glibc-repo）。

包名：`opencode-fast-android-termux-musl-arm64.tar.gz`
（GitHub Release 资产或 Actions artifact
`special-opencode-fast-android-termux-musl-arm64`）。
包内结构：

```
opencode/
├── opencode            # 启动 wrapper（sh 脚本）
├── install.sh          # 可选：拷到 $PREFIX/bin，仍零 pkg
├── README-ANDROID.md
└── bin/
    ├── opencode-fast   # 主程序（musl static-pie）
    ├── sqrequest       # 独立请求程序（同上，勿删勿改名）
    ├── sqlite3         # 唯一必需依赖，随包
    ├── zstd            # 随包
    └── ca-certificates.crt
```

在 Termux 里（文件放 Termux home，不要放 `/sdcard`，
W^X 会挡 exec）：

```sh
cd ~
tar xzf opencode-fast-android-termux-musl-arm64.tar.gz
cd opencode
./opencode --version    # 应输出 opencode v2.6.6
./opencode              # 进 TUI
./opencode mini         # mini 前端
# 可选：装到 PATH（零 pkg）
./install.sh && opencode
```

注意：

- `bin/` 里五个文件必须同目录、别改名、别单独拷走
  `opencode-fast`。sqrequest 按同目录发现，sqlite3/zstd
  靠 wrapper 把 `bin/` 放到 PATH 前面。
- git / ripgrep / ffmpeg 是可选系统工具，想要对应功能再
  `pkg install git ripgrep`，不装只警告不挡启动。
- DNS：Android 没有 `/etc/resolv.conf`，musl 读不到。
  sqrequest 自动回退 UDP DNS（`$OCC_DNS_SERVERS` →
  `$PREFIX/etc/resolv.conf` → 1.1.1.1/8.8.8.8）。
  `OCC_DNS_FALLBACK=1` 可强制走回退路径测试。
- CA：随包 `ca-certificates.crt`，或
  `$PREFIX/etc/tls/cert.pem`，或 `SSL_CERT_FILE` 指定。
- 软键盘没有 Esc/Ctrl/Tab，建议在
  `~/.termux/termux.properties` 加 extra-keys 行
  （见 `docs/ANDROID.md`）。
- 启动日志：`~/.local/share/opencode/log/opencode.log`；
  详细日志 `OPENCODE_DEBUG_LOG=1 ./opencode --log-level debug`，
  日志在同目录 `opencode-debug-*.log`。

真机验收顺序（维护者每次发包照此验，别只验 `--version`）：

```sh
./opencode --version
./opencode mini --help
./opencode run -m opencode/iceman-free hi   # 真推理一轮
./opencode                                   # TUI 里发 hi
./opencode mini                              # mini 里发 hi
```

`--version`/`--help` 通不代表通：历史上 argv 坑（见下）
就是 `--help` 正常、所有子命令全挂。

---

## B. GitHub Actions 构建（已验证，正式发包路径）

工作流 `.github/workflows/android.yml`，三个 job：

- `musl-static`：**正式包**。`ubuntu-24.04-arm` 原生
  runner 上跑 Alpine 3.21 arm64 容器执行
  `.github/scripts/android-musl-build.sh`，产出
  `opencode-fast-android-termux-musl-arm64.tar.gz`
  artifact，随后在 `termux/termux-docker:aarch64` 里跑
  Play 风格 gate（零 pkg 依赖、44x24 手机 PTY、mock hi、
  工具轮次、TUI hi、免费模型 hi）。
- `package` + `gate`：旧 glibc POC（patchelf 复用
  linux-arm64 资产），仅保留对照，不是产品路径。
- `emulator-smoke`：API 34 模拟器冒烟，
  `continue-on-error`，未稳定，不作为发包依据。

触发方式：push 到 `android` 分支，或手动
`workflow_dispatch`。手动触发的 `version` 输入只影响
glibc POC 复用的 linux-arm64 资产版本，musl-static
不依赖它。

本地不要扛全量构建（弱机器）；改完代码推分支看
Actions，绿了下 artifact 推手机真机验。

---

## C. 本地复现正式包（Alpine arm64，与 CI 同脚本）

需要 arm64 机器 + Docker（x86_64 上模拟 arm64 未验证，
不推荐）。在仓库根目录：

```sh
docker run --rm -v "$PWD:/work" -w /work -e OCC_STATIC=1 \
  alpine:3.21 sh -e /work/.github/scripts/android-musl-build.sh
ls -lh opencode-fast-android-termux-musl-arm64.tar.gz
```

脚本内部做的事（改构建先读脚本，别另起一套）：

1. `apk add` 工具链：ocaml、dune、opam、musl-dev、gcc、
   build-base、linux-headers、curl、unzip、sqlite、zstd、
   git、python3、ca-certificates、brotli/zstd 静态库、
   **lld、clang**。
2. opam 建 switch：`ocaml-base-compiler.4.14.1`，
   装 `dune` + `uutf`（ococ 的全部 opam 依赖就这两个，
   notty 是 vendor 在仓库里的）。
3. brotli 从源码编 dec+common 成一个归档：Alpine 的
   `libbrotlidec.a` 在 lld 下解不出
   `BrotliDecoderCreateInstance`（CI 实证）。
4. 编 entry stub `.github/scripts/android-entry.S`
   （见坑 4），导出 `OCC_ENTRY_OBJ`、`OCC_CC_WRAPPER`、
   `SQ_DECODER_ARCHIVE`。
5. `opam exec -- dune build bin/main.exe sqrequest/sqrequest.exe`
   （`OCC_STATIC=1` 触发 `bin/link_flags.ml` /
   `sqrequest/link_flags.ml` 的 static-pie 链接形状）。
6. sqlite3 从 amalgamation 静态编、zstd 从源码静态编，
   同样带 entry stub；拷 CA bundle；strip。
7. **ELF 形状断言**（任一不过脚本直接失败）：每个随包
   二进制必须 ET_DYN、有 PT_PHDR 且在 PT_LOAD 内、
   无 INTERP、无 NEEDED、无 GNU_RELRO。
8. **linker64 模拟门禁**：`.github/scripts/bionic-linker-sim.c`
   模拟 bionic linker64 的加载（重定位 + RELRO mprotect +
   auxv + argv 插入），四个二进制逐个过；
   `bench/android_sim_gate.py` 在伪造的真 Android 环境
   （PREFIX/TERMUX_VERSION、`/system/build.prop`、
   `/system/bin/linker64`=模拟器、包在 `/data/data/...`）
   里跑两轮 mock hi（第二轮 DB 已存在，触发 sqlite3
   spawn——真机翻车点）+ 无参 TUI hi + mini hi
   （44x24 PTY）。
9. 生成 wrapper / install.sh，打 tar 包。

---

## 五个真机坑（全部 2026-12-22 真机实证，docker gate 当时全绿）

容器里直接 exec 能跑 ≠ 手机上能跑。Play Termux 的启动
链是：termux-exec 改写 → `/system/bin/linker64 <elf>` →
bionic linker 加载。以下每条都曾让真机挂掉而 CI 全绿。

### 坑 1：GNU ld static-pie 没有 PT_PHDR → abort

症状：`Could not find a PHDR: broken executable? Aborted`。
musl 自重定位靠 PT_PHDR 找自己的 program headers，
GNU ld 的 static-pie 不发这个段。**必须用 lld 链接**
（`-fuse-ld=lld`），它发 PT_PHDR。

### 坑 2：static ET_EXEC → 被拒

症状：`opencode-fast has unexpected e_type: 2`。
Android/termux-exec 只接受 PIE（ET_DYN）。所以不能用
普通 `-static`，必须是 `-static-pie`。

### 坑 3：GNU_RELRO → 启动 segfault

bionic linker64 先自己应用 RELATIVE 重定位，再把
GNU_RELRO 段 mprotect 成只读；然后 musl 的 rcrt1 入口
**再应用一遍重定位**，往已锁死的 RELRO 页里写 →
segfault（opencode-fast 有 63k 个重定位目标在 RELRO
页里）。解法：四个随包二进制全部 `-Wl,-z,norelro`，
去掉该段，musl 的重复重定位变成幂等写入。
本地用 linker 模拟器复现过：带 RELRO 段错误，
norelro 正常。

### 坑 4：linker64 给的 auxv/argv 是它自己的 → entry stub

两个子问题，同一个解法
（`.github/scripts/android-entry.S`，作为入口
`-Wl,-e,occ_android_entry` 链进全部四个二进制）：

- **AT_PHDR 指向 linker64 自己的 phdrs**，AT_BASE=0。
  musl `_dlstart` 据此算出错误 load base，重定位表
  读到镜像外 → segfault。stub 在跳 `_start` 前就地
  改写栈上 auxv：AT_PHDR=自己的 phdrs
  （`__ehdr_start + e_phoff`）、AT_PHENT=56、
  AT_PHNUM=e_phnum、AT_BASE=0。
- **argv 被插入 elf 路径**：实际 argv =
  `[原 argv0, elf 绝对路径, 真实参数...]`。
  `--version`/`--help` 在位置参数解析前处理所以看着
  正常，`mini` 等子命令全报
  `ERROR Unexpected positional argument: "mini"`
  （其实错位的是 elf 路径）。stub 检测到 AT_PHDR
  不是自己的（即经 linker64 启动）时，把 argv[1]
  摘掉（指针数组左移一位、argc-1）；直接 exec 时
  不动 argv。

### 坑 5：子进程 spawn 必须走 linker64（sqlite3 Permission denied）

主程序起来了不等于子进程能起来。我们是 musl 进程，
没有 termux-exec 的 LD_PRELOAD，直接 execve 应用数据
目录里的随包 sqlite3 被 SELinux 拒：
`cannot execute .../bin/sqlite3: Permission denied`，
表现为 `run hi` 报
`Standalone server exited before reporting readiness`
（serve 子进程开 DB 时死在 sqlite3 probe）。

解法在代码层，不在打包层：所有 spawn 统一走
`Platform.Process`（`spawn` / `create_process[_env]` /
`exec_self`），真 Android 上自动改写：

- 随包 musl 静态 helper（sqlite3/sqrequest/zstd/自重
  exec）：改走 `/system/bin/linker64 <elf>`，并剥掉
  bionic 的 LD_PRELOAD；
- bionic 的 Termux 工具（sh/git 等）与脚本：确保
  `LD_PRELOAD=libtermux-exec.so`，脚本经解释器 +
  linker64。

新代码禁止直接 `Unix.create_process`，一律
`Platform.Process`（平台外已清零，见
`docs/PLATFORM.md` 的 `Platform.Android` 节）。
真机判定（`Platform.Android.is_real`）看
`/system/build.prop` 或 Android 内核版本：
termux-docker 伪造了 PREFIX 但 execve 能直通，
改写不能在那里误触发。

---

## D. 手机上源码编译（⚠️ 未验证）

> 状态：**以下步骤没有在真机上跑通验证过**，是基于
> 上面已验证构建的依赖清单推导的路线。用户 2026-12-22
> 正在手机上用 opencode 免费模型自行尝试；跑通后请把
> 实测命令回填本节并去掉本警告。

已知事实（已验证部分）：

- ococ 的 opam 依赖只有 `ocaml >= 4.14`、`dune >= 3.0`、
  `uutf`；notty vendor 在仓库内。C 侧需要 C 编译器、
  sqlite3 CLI、zstd、brotli/zstd 解码库（sqrequest
  静态链接时）。
- 正式包的 ELF 形状要求（static-pie + lld + PT_PHDR +
  norelro + entry stub）是为「musl 二进制经 bionic
  linker64 加载」这条链准备的。**在 Termux 里原生编
  出来的 bionic 程序不走这条链**，不需要 entry stub
  和 norelro，但那是另一条从未验证的路线（NDK/bionic
  与 Termux-native 在 `docs/ANDROID.md` 里明确记为
  未采用：估时数周、无收益）。

推导的尝试顺序（未验证，逐项打勾后再信）：

1. 先确认 Termux 仓库里有没有现成 OCaml：
   `pkg search ocaml`。大概率没有可用的
   ocaml+dune+opam 组合（**未验证**），则要自己从
   源码编 OCaml 本体——bionic 下编 OCaml 工具链本身
   就是一个项目，glibc/musl 假设、路径、信号处理都
   可能要打补丁。
2. 若 OCaml 本体编通，再装 dune + uutf
   （opam 在 bionic 下能否工作同样**未验证**），
   然后在仓库里 `dune build bin/main.exe
   sqrequest/sqrequest.exe`（不带 `OCC_STATIC`，
   走 bionic 原生链接）。
3. sqrequest 的 brotli/zstd 解码：原生构建走 dlopen
   还是静态链接取决于 `sqrequest/c_flags.ml` 的
   `OCC_STATIC` 分支，非静态路径在 Termux 上的库
   发现**未验证**。
4. sqlite3/zstd 用 `pkg install sqlite zstd` 的
   bionic 版即可（deps gate 认 PATH），不需要随包版。
5. 编通后照 A 节的验收顺序真机验：`--version`、
   `mini --help`、`run hi`、TUI hi、mini hi，
   一项都不能少。

更现实的替代（已验证）：手机上只跑 A 节的打包版，
编译交给 B 节的 Actions；或在手机 Termux 里用
proot-distro 装 Debian/Ubuntu 后跑 linux-arm64 版
（`docs/ANDROID.md` 备选路线，数百 MB、多步，
非产品路径）。

---

## 故障速查

| 症状 | 原因 | 解法 |
|---|---|---|
| `Could not find a PHDR` abort | GNU ld static-pie 无 PT_PHDR | lld 链接（坑 1） |
| `unexpected e_type: 2` | ET_EXEC 非 PIE | `-static-pie`（坑 2） |
| 启动即 segfault，docker 里正常 | GNU_RELRO 被 bionic 锁死 | `-z norelro`（坑 3） |
| 启动即 segfault，norelro 已加 | AT_PHDR 是 linker64 的 | entry stub（坑 4） |
| `--help` 正常，子命令报 Unexpected positional | argv[1] 是插入的 elf 路径 | entry stub 摘 argv[1]（坑 4） |
| `run hi` 报 server exited before readiness，日志里 sqlite3 Permission denied | spawn 没走 linker64 | `Platform.Process`（坑 5） |
| `pkg install glibc-repo` 找不到包 | Play 版 Termux 无此仓库 | 用 musl 包（A 节），别走 glibc POC |
| 网络/DNS 失败 | musl 无 resolv.conf | sqrequest UDP 回退；`OCC_DNS_FALLBACK=1` 自测 |
| TLS 证书错误 | CA bundle 没找到 | 保持 bin/ 同目录，或设 `SSL_CERT_FILE` |

相关文档：`docs/ANDROID.md`（安装与原理）、
`docs/PLATFORM.md`（Platform.Android 抽象）、
`.github/workflows/android.yml`、
`.github/scripts/android-musl-build.sh`、
`.github/scripts/android-entry.S`、
`bench/android_sim_gate.py`。
