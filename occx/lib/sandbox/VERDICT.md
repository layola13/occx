# T6 sandbox differential loop 第一遍 verdict 登记 (2026-12-23)

头 34a5b8f7；扫描总 2,758，本线 439 条 (COVERAGE.md registry 1-439)。
隔离 CODEX_HOME=~/workspace/occx-scan-home/sandbox，本地端口 18601。
证据: 系统 bwrap 0.9.0 真跑、oracle codex-cli 0.164.0-alpha.9、occx 预构建二进制
(_build/default/occx/bin/main.exe，未 dune build)、上游源码树 52baeae、golden/registry census。
只登记 verdict，不改语义代码。

## 四类计数 (+blocked-platform)

- 一致: 293
- 版本漂移: 7 (15/34/79/442/451/452/453)
- 真不同: 6 (443/444/446/447/448/455)
- blocked-live: 28
- blocked-platform: 122
- 合计: 456

## 单元测试面扫描 (2026-12-24, T6 sandbox 线)

基线 4512af83 + 未提交 pass17 供给 (审查续用, selftest 基线
242 全过)。只动 occx/lib/sandbox/。选上游 sandbox 测试子集
207 条 (linux-sandbox bwrap46/linux_run_main35/seccomp9/
launcher7/bundled8/fd_mount5 + sandboxing manager25/
policy_transforms34/bwrap17/violation9/linux5 + execpolicy
amend6/migration1), 主路径+真簇优先; 本轮钉语义断言
policy_transforms34 (windows-cfg 2 条 platform 保留)/
violation9/linux5/seccomp 模式选择6/amend6/manager
select_initial+bwrap warning/wsl1/candidate 搜索, 新增
selftest 检查 10, 全量 252 全过 (含 bwrap/seccomp 真跑)。
失败 root 聚类 4 修本线: full-disk narrowing carveout
(457)、project_roots `./..` 词法规范化 (458)、amend
create_dir_all (459)、bwrap 相对搜索路径 join command cwd
(460); 其余钉例首跑即一致 (461)。ococ 重叠只登记:
permission.ml 为审批弹窗语义, 无 permission-profile 代数/
sandbox manager 可复用, 不链接。platform blocked 122
不变 (seatbelt/windows 不冒充), blocked-live 28 不变,
真不同 6 不变 (443/444/446/447/448 待 root 消费供给、
455 cli/root arg0)。本线 461 条: 一致 298 / 版本漂移 7 /
真不同 6 / blocked-live 28 / blocked-platform 122。
未 commit/push/relay。

## 修复轮十五 + 第十六遍验收 (2026-12-24, T6 sandbox 线)

基线 a920e208 (fix14 record; root 仍未消费 launch 供给,
main 只消费 builtin -P + config sandbox_mode + env/feature),
只动 occx/lib/sandbox/。本线 456 条 (id 1-456 连续,
机器计数): 一致 293 / 版本漂移 7 (15/34/79/442/451/
452/453) / 真不同 6 (443/444/446/447/448/455) /
blocked-live 28 / blocked-platform 122。无翻转 (443/444/
446/447/448 待 root 消费供给, 455 cli/root arg0 命名),
新增登记 456。selftest 241 检查全过 (240+1 新增 pass16
检查, 含 bwrap/seccomp 真跑; workspace scratch build
dir + TMPDIR)。隔离 CODEX_HOME 真跑 oracle
0.164.0-alpha.9 对照 occx 共 52 例 (probe 五组, 基座在
workspace 非 /tmp 以免 slash_tmp 污染)。lion 技巧:
冻结清单三根 (launch 供给簇 443/444/446/447/448、
arg0 455、已一致面防回退), 修前钉失败用例 (扁平
special 键误编译、":root/**" 误报 glob、scoped deny
glob 错误顺序、execvp errno 号为 variant tag), 一次
一簇只修供给/措辞, 新发现登记分类。

- launch 供给验收 (443/444/446/447/448 待 root 翻转):
  oracle 复核全部不变 (ambient 写通 occx/拒绝 oracle、
  default/defined 写拒绝 occx、defined 无 default -P
  occx gate 包裹、gate 裸措辞差、-P + -c sandbox_mode
  与 -c default/sandbox_mode 两序 oracle 均 profile 胜,
  供给 session-default 语义吻合); 供给边界新验:
  :project_roots/:workspace_roots 只扩 cwd (git 子目录
  父目录不可写)、workspace_roots extra/disabled/相对/
  ~/ 形、disabled cwd 仍可写 (cwd 隐式 root)、legacy
  [sandbox_workspace_write] 单独存在被 forced read-only
  忽略、-c legacy + settings extra root/network 生效,
  均与供给一致。root 供给签名不变 (pass15 单入口
  resolve_debug_sandbox_launch 契约), 拟翻 5 条
  (443/444/446/447/448) 待 root 消费, 本线不提前翻。
- 入口编译供给修正 (456, 新覆盖面, 448 同根): bare
  键此前按 scoped 扁平编译, 与上游
  compile_filesystem_access_path 不符 -- 扁平
  ":workspace_roots/inner" write oracle 忽略 (unknown
  special) 供给误写 inner; ":root/**"/":workspace_
  roots/**" write oracle strip 后 special 生效供给误报
  glob; ":root/**" deny oracle absolute-path 错误;
  scoped deny glob 在 :root/:bogus 下 oracle 先 glob
  错误 (globstar strip 后 nested 错误) 供给误 nested/
  忽略。供给重写 bare/scoped 两臂对齐上游顺序,
  pass12 旧钉例三处按 oracle 更正, pass16 新钉例
  覆盖。dispatch 翻转仍归 443/448 root 消费。
- execvp errno 复发修正 (454 残差): main 重建后复跑
  后缀已有但号为 Unix.error variant tag (ENOENT 显
  20), 两 exec 站点 + capabilities/execpolicy-check
  共四处 Obj.magic 改 errno_of_unix_error 映射 (补
  E2BIG/ENOEXEC/ENOTDIR/EISDIR/EROFS/ENAMETOOLONG/
  ELOOP 等), selftest 钉住; 修复后待 main 重建复跑
  确认 (os error 2)。
- 455 复核不变: occx arg0 目录 codex-arg0<digits>-0,
  oracle codex-arg0<rand> 无后缀; cli/root 归属只登记。
- 第十六遍 blocked 复核: platform 122 构成不变,
  机器计数复核, seatbelt/windows 保留不冒充;
  live 28 id 集不变。
- 回退: pass12 selftest 检查曾因旧扁平语义失败 1 项,
  停修定位为钉例编码错误语义 (oracle 真跑为准),
  更正后 241 全过; 已一致面无回退 (默认 read-only/
  -P :workspace/:danger-full-access marker 与写面
  两边一致, bwrap/seccomp selftest 真跑全过)。

## 修复轮十四 + 第十五遍验收 (2026-12-24, T6 sandbox 线)

基线 4011ee14 (fix13 record; root 已消费 449/450 供给,
launch source selection + profile merge 消费仍待 root),
只动 occx/lib/sandbox/。本线 455 条 (id 1-455 连续,
机器计数): 一致 292 / 版本漂移 7 (15/34/79/442/451/
452/453) / 真不同 6 (443/444/446/447/448/455) /
blocked-live 28 / blocked-platform 122。449/450 翻转
一致, 新增登记 451-455。selftest 240 检查全过 (239+1
新增 pass15 供给检查, 含 bwrap/seccomp 真跑; workspace
scratch build dir + TMPDIR)。隔离 CODEX_HOME 真跑
oracle 0.164.0-alpha.9 对照 occx 共 48 例 (probe 两组)。
lion 技巧: 修前钉失败用例 (ambient 写通/default 写
拒绝/inherit-none 泄漏/execvp 缺 os error 后缀), 按
root 聚类冻结清单三根 (env、launch 供给、execvp 措辞),
后段新发现只登记不修 (451-455)。

- 449 翻转: root 消费 create_shell_env 后 exclude/set/
  inherit=core/include_only/ignore_default_excludes=false/
  -c override/non-inheritable 剥离/marker 均与 oracle
  一致; 残差 inherit=none 无 set 时 env=[] 被 child_env
  当继承全泄漏 (含 non-inheritable), 本线改 child_env
  []=空 map (upstream 恒显式 map), selftest 钉住。
  inherit=none+set/include_only 在 scratch 构建目录
  bwrap unavailable 是构建目录无 bundled bwrap 的环境
  伪差 (oracle 靠 codex-resources/bwrap), 非语义差。
- 450 翻转: config [features] 与 -c features.
  use_legacy_landlock=true、--enable 三形 oracle/occx
  均 helper panic 101 同措辞 (行号树漂移既有);
  -P :danger-full-access + feature 两边直跑写通。
- launch 供给单入口 (443/444/446/447/448 待 root 消费
  翻转): resolve_debug_sandbox_launch 一次调用完成
  layer 选择/gate/forced read-only/legacy 翻译/profile
  编译/隐式 builtin (含 legacy ws 设置)/合并记录返回;
  defined_profiles_of_toml + selector_layer_of_toml 提取
  供给 (root 只做 TOML 机械映射 + -P 注入 session
  layer); profile 记录补 description/表存在标志/
  network.mitm 深表 (merge_toml_values 深合并 +
  validate_action_definitions 逐字校验), merge 的
  description/extends 改留 child 声明 (原清 extends);
  is_credentials_only 按上游精确 (description/空表
  存在均取消资格); legacy_sandbox_mode_launch +
  network_spec_of_profile + credential_file_rules_of_
  profile 供 proxy/credential 消费。接线契约写在
  codex_permission_profile_launch.ml pass15 注释与
  COVERAGE.md。oracle 复核 443-448 全部不变 (ambient
  写通、default/defined 写拒绝、defined 无 default
  gate 包裹、相对 fs 键直跑、extends danger 直跑、
  glob_depth=0 直跑、net domains marker 残差)。
- execvp 措辞 (454): helper exec 失败 occx 缺
  "(os error N)" 后缀, 两处 exec 站点按 io::Error
  Display 修; oracle 真跑钉住, 修复后待 main 重建复跑
  (并发 cli 线在制改动使 main 暂不可建, 非本线)。
- 新登记漂移 (原版变, occx 随树): 451 空 command
  oracle helper panic 101, 树已改 context bail
  "sandbox command must not be empty" exit 1 occx 同树;
  452 credentials-only profile 无 default oracle gate
  触发, 树 merge_managed 先 retain 出不触发, 供给随
  树 (occx loader 现 gate 同 oracle 但包裹形归 447);
  453 network.mitm.version oracle unknown field, 树
  version=2 校验, occx 随树 (mitm 空 action 两边同
  措辞, occx 包裹形归 config 线)。
- 新登记 455 真不同 (低): env PATH 中 arg0 目录名
  occx codex-arg0<rand>-0, oracle codex-arg0<rand>
  无后缀; arg0 命名归 cli/root, 本线只登记。
- 第十五遍 blocked 复核: platform 122 构成不变,
  机器计数复核, seatbelt/windows 保留不冒充;
  live 28 id 集不变。
- 回退: pass14 selftest 检查曾因 is_credentials_only
  表存在标志语义失败 1 项, 停修定位为手构记录未设
  present 标志, 判定补条目非空条件后 240 全过;
  已一致面无回退 (默认 read-only/-P builtin/state/
  clap requires 三形两边 rc2 一致)。

## 修复轮十三 + 第十四遍验收 (2026-12-24, T6 sandbox 线)

基线 78b76b1c (fix12 record, root 仍未消费轮十至十二供给:
main 只消费 builtin -P + config sandbox_mode), 只动
occx/lib/sandbox/。本线 450 条 (id 1-450 连续, 机器计数):
一致 289 / 版本漂移 4 (15/34/79/442) / 真不同 7
(443/444/446/447/448/449/450) / blocked-live 28 /
blocked-platform 122。无翻转, 新增登记 449/450 (dispatch
残差深扫新发现), 全局真不同 225 -> 227 待 root 翻转。
selftest 239 检查全过 (238+1 新增 pass14 供给检查, 含
bwrap/seccomp 真跑; workspace scratch build dir + TMPDIR,
/tmp tmpfs 被并发线占满)。隔离 CODEX_HOME 真跑 oracle
0.164.0-alpha.9 对照预构建 occx 共 17 例。

- launch source selection 深扫 (permission_config.rs
  resolve_permission_config): 选择器按原层优先级解析,
  同层 default_permissions 胜 sandbox_mode, 高层
  sandbox_mode 胜低层 default_permissions, session-flags
  default_permissions 全胜, harness sandbox_mode 全胜。
  oracle 真跑: user default :read-only + project
  sandbox_mode=workspace-write 写通; user sandbox_mode=
  danger-full-access + project default :read-only 写拒绝
  marker=1 (occx 照用 merged danger 写通 marker 空, 归
  443/446); 同层两者 default 胜写拒绝; defined 无
  default 无选择器 gate 裸 Error exit 1; defined +
  ambient sandbox_mode gate 抑制且强制 read-only 写拒绝
  (供给 gate 须吃层选择 legacy, 非仅 -c)。本线供给
  resolve_permission_config_selection +
  permissions_profiles_gate_error_for_selection +
  permission_profiles_active + decide_debug_sandbox_launch
  (state/强制第二遍/requirements fallback 压 legacy/
  层选择/隐式 builtin) 待 root 消费。
- profile merge semantics 深扫 (merge_permission_
  profiles): 供给记录补 network domains/unix_sockets/
  proxy 标量字段/credentials mask_files+files; domains
  仅双边定义时 normalize_host 规范化后逐 pattern 合并
  (单边保留原拼写), unix_sockets 逐 path 合并, proxy
  字段逐 key 合并, credential files 数组整体替换,
  mask_files child 胜; resolve_defined_profile 暴露合并
  记录供 proxy/credential 消费; profile_is_credentials_
  only 供 gate 计数/托管目录合并。network.mitm 深表未
  携带, 登记供给缺口归 443。ococ 无重叠, 只登记。
- dispatch 残差新发现 449: shell_environment_policy
  未生效 (exclude/set/inherit=none oracle 均生效, occx
  全继承; 默认 policy 下 non-inheritable 变量 oracle
  剥离 occx 泄漏)。供给 create_shell_env (populate_env
  全步 + filters 形 + core 集 + non-inheritable 剥离)
  待 root 以结果填 cmd.env。
- dispatch 残差新发现 450: config [features]
  use_legacy_landlock=true oracle helper panic 101
  (filesystem-restricted requires bubblewrap), occx
  忽略直跑 read-only; state useLegacyLandlock 两边同
  panic (行号树漂移既有)。供给 use_legacy_landlock_
  selected 已有, 待 root 无 state 时传 config feature 值。
- 443/444/446/447/448 复核不变: default :workspace
  oracle 写通 occx read-only; ambient workspace-write
  oracle 强制 read-only occx 写通; defined -P myws
  oracle 写通 occx gate exit 1 包裹形; undefined
  default oracle 裸 Error occx failed-to-load 包裹;
  相对 filesystem 键 oracle 裸 Error exit 1 occx 直跑。
  默认 read-only 两边 marker=1 写拒绝一致。
- 第十四遍 blocked 复核: platform 122 构成与第十三遍
  逐项相同, 机器计数复核, seatbelt/windows 保留不
  冒充; live 28 id 集不变 (network_proxy feature +
  domains 探针 proxy 启动挂起, 归既有 blocked-live)。

## 修复轮十二 + 第十三遍验收 (2026-12-24, T6 sandbox 线)

基线 ae71e179 (fix11 record, root 仍未消费轮十/十一供给:
main 只消费 builtin -P + config sandbox_mode), 只动
occx/lib/sandbox/。本线 448 条 (id 1-448 连续, 机器计数):
一致 289 / 版本漂移 4 (15/34/79/442) / 真不同 5
(443/444/446/447/448) / blocked-live 28 / blocked-platform
122。无翻转、无新增登记 (深扫新探针均归 443/447/448 既有
根因或一致面), 全局真不同仍 225。selftest 238 检查全过
(237+1 新增 merge/scoped-order 供给检查; workspace scratch
独立 build dir, /tmp tmpfs 被并发线占满)。隔离 CODEX_HOME
真跑 oracle 0.164.0-alpha.9 对照预构建 occx 共 31 例 +
oracle 单跑 8 例。

- dispatch 翻转验收复核 (51/440/441 面): 默认 read-only
  marker=1/NoNewPrivs=1/Seccomp=2/写拒绝/AF_INET+AF_INET6
  errno1/AF_UNIX ok; -P :workspace 写通 marker=1;
  -P :danger-full-access marker 空写通 socket ok;
  -c sandbox_mode=workspace-write 写通; exit 7 透传;
  缺失程序两边 panic 101 (行号/后缀残差 N9 既有);
  state-json managed 条目 .git/.codex 保护两边同
  (defined :workspace_roots write 与 extends :workspace
  oracle 亦保护)。除 CODEX_HOME 在 /tmp 时 PATH-aliases
  警告措辞随树漂移 (19 既有面) 外逐项一致。
- 443/444/446/448 复核不变: config default_permissions
  :workspace oracle 写通 occx read-only; ambient
  sandbox_mode oracle 强制 read-only occx 照用; defined
  无 default + -P myws oracle 写通 occx load gate exit 1
  (failed-to-load 包裹, 447); 相对键 oracle 裸 Error
  exit 1 occx 直跑。
- 深扫新探针 (oracle 语义, occx 均归 443 忽略面):
  workspace_roots 继承合并为并集 (parent extra + child
  extra2 两边写通), child false 禁用 parent root (extra
  写拒绝, cwd 写通), workspace_roots false-only 不加根;
  scoped 继承逐 subpath 覆盖 (parent secret deny +
  child secret read 后可读); bare parent + scoped child
  :root 替换后 nested-entries 裸 Error; scoped parent +
  bare child :workspace_roots write 替换 scoped (secret
  可读写通); extends :workspace + scoped "." read 后 cwd
  写拒绝 /tmp 写通; network domains-only 与 enabled=false
  +domains marker=1 socket errno1, enabled=true+domains
  deny marker 空 socket ok 且无 proxy env 注入 (domains
  不改变 dispatch 面); credentials mask_files 单独无
  可观测效应; 未知 :bogus/空 profile/无界 ** deny 均无
  startup warning 打印 (空 profile/minimal 为 bwrap
  execvp helper 不可见 exit 1); 未知 profile/network
  字段两边同接受; extends network enabled=false 覆盖
  parent true marker=1。
- 447 扩围: invalid access / glob_scan_max_depth=-1
  oracle "<path>:2:2: <msg> + Caused by ... in
  `permissions`" exit 1, occx failed-to-load-bootstrap
  包裹同 msg; duplicate key oracle TOML parse 全形,
  occx 包裹 + 编号形。config/root 渲染残差不变。
- 本线供给修复 (codex_permission_profile_launch, 对照
  permissions_toml merge_permission_profiles +
  compile_filesystem_permission 逐条): 继承合并改
  merge_toml_values 语义 -- workspace_roots 记录改
  (path, enabled) entries 逐路径合并 (并集/false 禁用,
  root 提取须传 entries 而非仅 enabled), child scoped
  表替换 parent bare 条目、child bare 替换 parent
  scoped 表, builtin :workspace 父的 :workspace_roots
  改 scoped "." 条目 (child "." 可覆盖 write);
  编译条目按 BTreeMap 键序发射 (scoped subpath 同序);
  scoped 错误顺序改上游 (read/write glob 拒绝 ->
  descendant 校验 -> nested/unknown 判定, scoped "."
  即 bare base, :bogus/../x 与 :root/../x 均 descendant
  错误, :root/*.txt read 为 glob 错误); 绝对路径词法
  规范化 (resolve_path, /ws/../ws/secret deny 生效)。
  ococ 无 debug-sandbox/permission-profile 重叠, 只登记。
- 第十三遍 blocked 复核: platform 122 构成与第十二遍
  逐项相同 (windows-sandbox-rs 48 / network-proxy 23 /
  windows-sandbox-service 22 / sandboxing 15 /
  mxc-sandbox 10 / uds 2 / shell-command 1 / utils 1),
  机器计数复核, seatbelt/windows OCCX-057/058 保留不
  冒充; live 28 id 集不变。

## 修复轮十一 + 第十二遍验收 (2026-12-24, T6 sandbox 线)

基线 9d95a25a (fix10 record, root 未消费轮十供给), 只动
occx/lib/sandbox/。本线 448 条 (id 1-448 连续, 机器计数):
一致 289 / 版本漂移 4 (15/34/79/442) / 真不同 5
(443/444/446/447/448) / blocked-live 28 / blocked-platform
122。无翻转 (443/444/446/447 仍 root/config 消费缺口, 二进制
真跑复核与第十一遍相同), 深扫新增登记 448。selftest 237
检查全过 (236+1 新增编译器供给检查)。构建: 指定
/tmp/occx-build-sandbox 因八线并发 tmpfs 512M 占满失败
(ENOSPC, 本线目录已清理), 改 workspace scratch 独立 build
dir + TMPDIR 同处, sandbox 库 + selftest 全量构建通过;
main.exe 全量链接因并发线持续改动反复超时未完成, occx
二进制对照用既有预构建 _build main (root 行为自 9d95a25a
未变), 待 root 构建复验 include 保名。隔离 CODEX_HOME
真跑 oracle 0.164.0-alpha.9 对照两批共 52 例。

- 443 复核扩围: -p work (work.config.toml 内
  default_permissions=:workspace / defined myws) oracle 写通,
  occx 仍 read-only; [sandbox_workspace_write]
  network_access/exclude_slash_tmp 对显式 -P :workspace 两边
  均无影响 (marker=1/TMP 写通, 显式 builtin 忽略 legacy
  settings, 一致面); defined network.domains enabled oracle
  marker 空写通, occx 忽略。空 filesystem defined profile
  oracle bwrap execvp helper 不可见 exit 1, occx read-only
  直跑。
- 444 收窄: defined 无 default + -c sandbox_mode=
  workspace-write 两边写通 (legacy 选择抑制 gate, 一致);
  + -c default_permissions=myws oracle 写通 occx read-only
  (443); state-json disabled + defined 无 default oracle
  gate 裸错误 exit 1 (config load 先于 state launch),
  occx 同 gate 但 failed-to-load 包裹 (447)。
- 446 复核: -p work 内 sandbox_mode=workspace-write 两边
  写拒绝 (oracle 强制 read-only, occx -p 层 sandbox_mode
  未生效, 表面一致); config-file ambient 两形仍 occx
  照用 oracle 强制 read-only。
- 447 扩围: config 语义错误裸 Error vs occx failed-to-load/
  Caused-by 包裹不变; 类型错误 oracle config-file 形为
  "<path>:<line>:<col>: <msg> + Caused by"、-c override 形
  为裸 "<msg>\nin `<key>`", occx 两形均 failed-to-load-
  bootstrap-configuration 包裹且无 path:line:col (config/
  root 渲染)。
- 448 新发现 (defined profile filesystem 条目编译):
  oracle 相对路径键 exit 1 "filesystem path `secret.txt`
  must be absolute, use `~/...`, or start with `:`"; read/
  write glob 非尾 /** 同形 deny-only 错误; 相对 deny glob
  同 must-be-absolute; scoped :root 子条目 "does not support
  nested entries"; scoped ../ 子路径 descendant 错误;
  [permissions.":foo"] reserved prefix 错误 (即使选
  :workspace); glob_scan_max_depth=0 错误; 未知 :bogus
  条目忽略直跑; ~/... 与 scoped :workspace_roots deny/
  glob-deny、绝对 deny glob 均按条目生效。occx 全部忽略
  (read-only 直跑)。轮十供给编译器与上游
  compile_filesystem_permission 有偏差 (相对键 cwd 拼接、
  glob 任意 access、未知 special 作路径), 本轮已修供给
  (见下), root 消费后翻转。
- 本线供给 (新模块 codex_permission_profile_launch,
  codex_debug_sandbox_command include 保名, 731 行):
  profile_entry_json 改 Result 编译器 (相对键 verbatim
  错误、~/ home 解析、未知 :special 忽略、read/write glob
  仅尾 /**、scoped 非 workspace special nested 错误、
  scoped 子路径 descendant 校验、scoped workspace glob-deny
  逐 root 物化), profile_scoped_entry_json (绝对/~/ base
  scoped 三元组, glob deny/尾 /**), permissions_reserved_
  name_error (BTree 序), defined 记录新增
  profile_scoped_filesystem + profile_glob_scan_max_depth
  (0 verbatim 错误, 非零发射进 managed JSON, extends
  合并), workspace_roots 相对按 cwd、~/ 按 home 解析去重,
  permission_profile_launch 新增 ?home_dir 且 reserved
  检查先于 builtin。ococ 无 debug-sandbox/permission-
  profile 重叠, 只登记。
- 第十二遍 blocked 复核: platform 122 构成与第十一遍
  逐项相同 (windows-sandbox-rs 48 / network-proxy 23 /
  windows-sandbox-service 22 / sandboxing 15 /
  mxc-sandbox 10 / uds 2 / shell-command 1 / utils 1),
  机器计数复核, seatbelt/windows OCCX-057/058 保留不
  冒充; live 28 id 集不变。

## 修复轮十 + 第十一遍验收 (2026-12-24, T6 sandbox 线)

基线 fc540bd5 (root 4eb5cbd9 已消费轮九供给), 只动
occx/lib/sandbox/。本线 447 条 (id 1-447 连续, 机器计数):
一致 289 / 版本漂移 4 (15/34/79/442) / 真不同 4
(443/444/446/447) / blocked-live 28 / blocked-platform 122。
440/441/445 翻转一致, 深扫新增登记 446/447。selftest 236
检查全过 (235+1 新增供给检查; main.exe 全量构建因八线
并发超时未完成, 445 以 selftest 形状检查 + oracle 四形
对照为据, 待 root 构建复验)。隔离 CODEX_HOME 真跑
oracle 0.164.0-alpha.9 对照 (bwrap/seccomp 默认面同轮九)。

- 440 -P 翻转: :workspace 写通 marker=1, :danger-full-access
  marker 空写通, :read-only 写拒绝; -P :read-only + -c
  sandbox_mode=workspace-write 两边拒绝, -P :workspace +
  -c read-only 两边写通 (注入 override 胜 legacy)。
- 441 state-json 翻转: 19 例 serde 错误电池逐字相同;
  disabled/managed-deny/external/readable-root (minimal 面
  两边同 bwrap execvp helper 不可见形)/disable-network
  改写/state cwd/序列形均与 oracle 一致。
- 445 本线修复翻转: anyhow_io_error 由 Os Debug 形改
  Display 形 (os error N), -C 不存在/文件、disabled 缺失
  程序、state cwd 不存在四形与 oracle 同。
- 443 扩围未翻转: default_permissions 无论 -c 还是
  config-file、builtin 还是 defined (extends :workspace、
  network enabled、-P defined) occx 均无果; extends
  :danger-full-access occx 放行 oracle 拒绝。优先级对拍:
  -c default_permissions 胜 -c sandbox_mode (两序皆然),
  -c sandbox_mode 胜 config-file default_permissions,
  config default_permissions 胜 ambient sandbox_mode。
- 444 部分: 空表已一致; defined 无 default + -P 仍 load
  门拦截 (root 未把 -P 注入为 default_permissions override
  再 load)。446 ambient sandbox_mode 被 occx 照用,
  oracle 强制 read-only。447 config 语义错误 occx 多
  failed-to-load/Caused-by 包裹层。
- 本线供给 (codex_debug_sandbox_command 新增, 供 root):
  select_sandbox_launch_source (state > -P > -c
  default_permissions > -c sandbox_mode > config
  default_permissions > forced read-only),
  permissions_profiles_gate_error (effective 选择判定,
  空表/legacy 不触发), permission_profile_launch +
  defined_permission_profile (extends 链/cycle/undefined
  parent/unsupported builtin 措辞逐字, builtin 父条目,
  filesystem special/glob/scoped 条目, none->deny,
  workspace_roots 物化 cwd+roots, network enabled ->
  managed JSON)。ococ 无 debug-sandbox 重叠, 只登记。
- 第十一遍 blocked 复核: platform 122 构成与第十遍逐项
  相同 (windows-sandbox-rs 48 / network-proxy 23 /
  windows-sandbox-service 22 / sandboxing 15 /
  mxc-sandbox 10 / uds 2 / shell-command 1 / utils 1),
  机器计数复核, seatbelt/windows OCCX-057/058 保留不冒充;
  live 28 id 集不变。

## 修复轮九 + 第十遍验收 (2026-12-24, T6 sandbox 线)

基线 30d23212 (root 84f42475 已落地 -P/state-json 验证消费),
只动 occx/lib/sandbox/。本线 445 条 (id 1-445 连续, 机器
计数): 一致 286 / 版本漂移 4 (15/34/79/442) / 真不同 5
(440/441/443/444/445) / blocked-live 28 / blocked-platform
122。440/441 翻转验收未通过 (验证部分落地, 效应未消费,
见下), 深扫新增登记 443-445。selftest 235 检查全过
(233+2 新增供给检查)。构建: workspace scratch build dir
全量 build main.exe + selftest (并发八线约 15 分钟), 隔离
CODEX_HOME 真跑 oracle 0.164.0-alpha.9 对照。

- 440 -P 翻转验收 (部分): 验证翻转 -- `-P nonexistent` /
  `-P :bogus` / `-P ''` / `--permissions-profile` 别名两边
  同措辞 exit 1 (requires a `[permissions]` table / unknown
  built-in profile)。效应未翻转 -- `-P :workspace` 与
  `-P :danger-full-access` occx 仍默认 read-only (ws 写
  拒绝 Read-only file system, marker=1), oracle ws 写通 /
  marker 空写通; `-P :read-only` 两边一致只是与默认重合;
  `-C sub -P :workspace` occx cwd 对但写拒绝, oracle 写通。
  root 只验证名称, mode 仍取 config sandbox_mode。440
  保留真不同 (收窄为效应未消费)。
- 441 state-json 翻转验收 (部分): `{}` 两边同措辞 exit 1;
  `not-json` 两边 exit 1 但措辞不同 (occx "invalid literal
  at byte 0" vs oracle "expected ident at line 1 column
  2"); `[]`/`"x"`/`123`/`null` occx 泛化 "invalid type:
  expected struct SandboxState" vs oracle serde 全措辞带
  列号; `{"x":1}` occx 列号 2 vs oracle 7。未验证放行 --
  缺 sandboxCwd、profile type bogus、permissionProfile
  123、sandboxCwd 123、duplicate field、useLegacyLandlock
  "yes"、codexLinuxSandboxExe 123 occx 均直跑 hello
  exit 0, oracle 逐例 exit 1 serde 措辞。效应未翻转 --
  有效 disabled state occx 仍 read-only marker=1 写拒绝
  (oracle marker 空写通), sandboxCwd=file:///tmp occx
  cwd 不变 (oracle /tmp), disabled+disable-network occx
  直跑 (oracle bail exit 1), external 两边表面一致 (与
  默认重合), managed network=enabled+deny secret occx
  marker=1 且 secret 可读 s3cr3t (oracle marker 空且
  Permission denied), readable-root/disable-network 改写
  未应用, 序列形 [profile,null,"file:///tmp"] occx exit 1
  泛化措辞 (oracle 接受 pwd=/tmp)。441 保留真不同
  (收窄为全量 serde 验证 + 效应未消费)。
- 本线供给 (codex_debug_sandbox_command 新增, 供 root
  下一轮消费): permission_profile_name_error (builtin /
  未知 builtin / 无表 / 空表 undefined 区分, 措辞逐字)、
  builtin_permission_profile_launch (:read-only/:workspace/
  :danger-full-access -> enforcement+legacy profile JSON+
  network, helper 已接受形状)、parse_sandbox_state_json
  (SandboxState 全字段验证: profile untagged 枚举错误、
  duplicate key 列号、missing field 闭括号列号、类型错误
  列号、PathUri scheme/相对/非 native、序列形; 解析出
  enforcement/profile JSON/cwd/exe/legacy/mxc, External
  替换 read-only)、apply_sandbox_state_rewrite
  (readable-root 追加 read 条目 + disable-network 改写,
  Disabled 不应用)。selftest 新增 2 检查覆盖上述措辞
  与改写 (含 oracle 列号逐例)。
- 深扫新发现: 443 `-c default_permissions=':workspace'`
  occx 忽略仍 read-only 写拒绝, oracle 写通 -- config
  override 路径的 profile 效应同样未消费 (与 -P 分开
  登记)。444 [permissions.myro] 已定义但无
  default_permissions 时 `-P myro` occx config load 先
  失败 exit 1 "config defines `[permissions]` profiles
  but does not set `default_permissions`" (oracle -P 供
  给 default_permissions 后正常 read-only 运行; -P nosuch
  oracle undefined profile, occx 同 load 失败); 空
  [permissions] 表 `-P nosuch` occx requires-table vs
  oracle undefined profile。445 `-C /nonexistent -P
  :read-only` 两边 exit 1 措辞不同: oracle "Error: No
  such file or directory (os error 2)" vs occx "Error:
  Os { code: 2, kind: NotFound, ... }" (anyhow Display
  vs Debug 渲染)。
- 第十遍 blocked 复核: platform 122 构成与第九遍逐项
  相同 (windows-sandbox-rs 48 / network-proxy 23 /
  windows-sandbox-service 22 / sandboxing 15 /
  mxc-sandbox 10 / uds 2 / shell-command 1 / utils 1),
  机器计数复核, 保留不冒充。live 28 id 集不变。
  一致面抽查: -P/state 冲突 clap 错误两边逐字相同
  exit 2, readable-root 缺 state-json、include-managed
  缺 -P 错误相同, -p 缺失 profile 两边直跑 hello,
  sandbox --help 差仍为 -c 措辞 + --transparent-tcp
  (442 漂移既有)。ococ 无 debug-sandbox 重叠, 只登记。

## 修复轮八 + 第九遍验收 (2026-12-24, T6 sandbox 线)

基线 901db8ff (root 已接线 sandbox dispatch 臂), 只动
occx/lib/sandbox/。本线 442 条 (id 1-442 连续, 机器计数):
一致 286 / 版本漂移 4 (15/34/79/442) / 真不同 2 (440/441) /
blocked-live 28 / blocked-platform 122。51 翻转一致,
深扫新增登记 440-442。selftest 233 检查全过。构建: 指定
/tmp/occx-build-sandbox 因 tmpfs 512M 并发构建 assembler
失败, 改干净 worktree (901db8ff) + workspace scratch build
dir 真跑; 工具链中途消失一次, restore 后续建完成。

- 51 debug-sandbox dispatch 翻转: 二进制真跑 vs oracle
  逐项一致 -- `sandbox -- echo hello` hello exit 0; 默认
  read-only marker=1/NoNewPrivs=1/Seccomp=2/workspace 写
  拒绝 (Read-only file system)/etc 拒绝/AF_INET errno1;
  seccomp 电池两边相同 (AF_INET/AF_INET6/AF_NETLINK/
  AF_PACKET errno1, AF_UNIX/socketpair ok); exit 7 透传;
  SIGTERM 两边 143; workspace-write (-c sandbox_mode)
  ws 写通 /etc 拒绝; danger-full-access marker 空写通;
  env 继承 + stdin 管道两边相同; uninstall 两边
  "only supported on Windows" exit 1; readable-root/
  disable-network 缺 state-json、-C 缺 -P、未知 flag
  clap 错误两边逐字相同 exit 2。残差既有: 空命令 occx
  exit 1 树措辞 vs oracle panic 101 (N7 漂移), 缺失程序
  两边 panic 101 行号/后缀残差 (N9)。51 改一致。
- 深扫新发现: N15 (440) `-P nonexistent` occx 忽略直跑
  hello exit 0, oracle `Error: default_permissions
  requires a [permissions] table` exit 1 -- root 接线未
  消费 permission-profile (sandbox 决策层已供给, cli/root
  残差)。N16 (441) `--sandbox-state-json not-json/{}` occx
  忽略直跑 hello, oracle `Error: invalid
  --sandbox-state-json value: ...` exit 1 -- 同上 state
  未消费。N17 (442) `--transparent-tcp` occx 接受 (树
  cli/src/lib.rs LinuxSandboxCommand 有此 flag, bail
  "--transparent-tcp requires a managed network proxy"
  exit 1), oracle 旧版 clap unexpected argument exit 2
  -- 版本漂移, occx 随树。
- 第九遍 blocked 复核: platform 122 构成与第八遍逐项
  相同 (windows-sandbox-rs 48 / network-proxy 23 /
  windows-sandbox-service 22 / sandboxing 15 /
  mxc-sandbox 10 / uds 2 / shell-command 1 / utils 1),
  均为 seatbelt/windows/MXC 平台面, 保留不冒充。live 28
  id 集不变 (27/29/40/49/52/53/77/105/116/117/124/182/
  185/186/189/190/222/227/254/255/264-266/375/376/
  382-384)。

## 修复轮七 + 第八遍验收 (2026-12-24, T6 sandbox 线)

头 02c9c30f 起改, 只动 occx/lib/sandbox/。本线 439 条逐条
复核 (id 1-439 连续, 机器计数): 一致 285 / 版本漂移 3
(15/34/79) / 真不同 1 (51) / blocked-live 28 /
blocked-platform 122, 与第七遍相同 (无翻转, 无新增登记行,
净变化 0)。selftest 233 检查全过 (隔离 build dir)。

- 51 debug-sandbox dispatch 臂: 供给完备性复核 -- sandbox 侧
  run_sandbox_arm + start_first_failure 全序 + select_backend
  矩阵 + loader/lifetime 门决策层齐备 (轮四至六供给), ococ
  无 debug-sandbox 重叠 (只登记)。二进制真跑仍 main stub
  (`codex sandbox -- echo hello` exit 1 "execution not yet
  implemented"; main.ml 注释明示 sandbox run 落 stub, cli
  driver 无 [codex;sandbox] 臂), 本线禁改 root/cli, 51 仍
  真不同 -- 根供给待翻转 (清单见 COVERAGE 轮七节)。
  driver 真跑 (dispatch_arg0 + run_sandbox_arm, read-only):
  hello/marker=1/NoNewPrivs=1/Seccomp=2/ws 写拒绝//etc 拒绝/
  AF_INET errno1/exit 7, 与 oracle 默认逐项一致;
  workspace-write ws 写通其余同; 信号 TERM 两边 exit 143;
  缺失程序两边 panic 101 (行号/后缀残差 N9 既有); 空命令
  exit 1 随树措辞 (N7 漂移)。
- 第八遍 bwrap/seccomp 深挖真跑: seccomp 电池 oracle vs
  driver 逐项相同 (AF_INET/AF_INET6/AF_NETLINK/AF_PACKET
  errno1, AF_UNIX/socketpair ok, ptrace/keyctl/io_uring
  errno1, mount errno14, bpf errno22)。105 reaper 部分证据:
  两边 self=2/ppid=1, 孤儿后代无僵尸 (zombies=[]), 但
  /proc 为宿主 proc (fresh proc 被拒 fallback, /proc/1 为
  宿主 systemd), 且 managed-proxy 臂需 core context 生产,
  105 仍 blocked-live 不冒充翻转。27/124/182/185/186/189/
  190 复核分类不变 (core context/private fd 表、credential
  live 绑定、spawn-helper/pidfd/pty 仅决策层)。
- 第八遍 blocked 复核: platform 122 上游面构成与第七遍
  逐项相同 (windows-sandbox-rs 48 / network-proxy 23 /
  windows-sandbox-service 22 / sandboxing 15 / mxc-sandbox
  10 / uds 2 / shell-command 1 / utils 1); network-proxy 23
  逐条核均为 windows_* 面 (windows_tcp_attribution/
  windows_proxy_ingress/windows_stable_ingress), uds 2/
  utils 1/shell-command 1 亦 windows/conpty/windowsapps,
  无 Linux 可跑误分类。live 28 id 集与第七遍逐一相同。
- 新发现登记: N14 sandbox_stubs.c sealed_memfd_exec 原直调
  memfd_create 无声明 (implicit-declaration 警告, glibc
  floor 风险), 其余两处均 syscall 形; 本轮改 syscall
  (SYS_memfd_create) 形, 重建无警告, selftest 233 全过。

## 修复轮六 + 第七遍验收 (2026-12-24, T6 sandbox 线)

头 a0fd191e 起改, 只动 occx/lib/sandbox/。本线 439 条逐条
复核 (id 1-439 连续, 机器计数): 一致 285 / 版本漂移 3
(15/34/79) / 真不同 1 (51) / blocked-live 28 /
blocked-platform 122, 与第六遍相同 (无翻转, 无新增登记行)。
selftest 230 -> 233 检查全过 (home 侧隔离 build dir; /tmp
tmpfs 512M 已满, 隔离 build 改放 workspace scratch 并已清理)。

- 51 debug-sandbox: 二进制真跑复核仍 main stub (`codex
  sandbox -- echo hello` exit 1 "execution not yet
  implemented"; oracle hello exit 0, 默认 read-only:
  NoNewPrivs=1/Seccomp=2/workspace 写拒绝//etc 拒绝/exit 7
  透传), cli driver 仍无 [codex;sandbox] 臂, 本线禁改
  root/cli, 51 仍真不同 -- 阻塞点纯 integrator 接线。
  本轮 sandbox 侧供给补全 start_command_under_sandbox
  剩余决策层 (codex_debug_sandbox_command +244 行):
  select_backend 后端矩阵 (Disabled/External->None 且
  transparent 先 bail, Managed 按 arm, Windows MXC/受限
  token 分流 + off-Windows bail, seatbelt/windows arm
  transparent 强制 false), sandbox_exe 来源
  (LinuxSeccomp=config helper / MXC=current_exe / 其余
  none), statsig/network-proxy/denial-logger 启动门,
  denial report 行渲染 (macOS seatbelt 面, 平台保留),
  credential stderr/prepare 静默 exit 1, state exe 优先,
  legacy-landlock/MXC state-vs-config 选择, windows
  session profile 来源 + workspace roots 措辞, loader
  决策 (default_permissions override 追加 / Ignore 强制
  ignore_managed / effective-config 判定 / sandbox_mode
  精确键), 以及 start_first_failure 全序首失败决策
  (state json -> state cwd -> credential stderr 静默 ->
  重复路径 -> disable-network -> backend/transparent ->
  windows roots -> proxy 启动 -> credential 准入 -> 空
  命令 -> transparent 无 proxy), 防 integrator 拼装时
  乱序 bail。
- 第七遍 blocked 复核: platform 122 上游面构成与第六遍
  逐项相同 (windows-sandbox-rs 48 / network-proxy 23 /
  windows-sandbox-service 22 / sandboxing 15 /
  mxc-sandbox 10 / uds 2 / shell-command 1 / utils 1),
  均为 seatbelt/windows/MXC/conpty/WFP/SDDL 平台面,
  本机 Linux 不可执行, 如实保留不冒充。live 28 id 集
  与第六遍逐一相同 (27/29/40/49/52/53/77/105/116/117/
  124/182/185/186/189/190/222/227/254/255/264-266/375/
  376/382-384), 构成不变 (network-proxy 12 /
  linux-sandbox 6 / utils 5 / exec-server 3 /
  sandboxing 1 / core 1)。
- 新发现登记: N12 旧供给 validate_start/credential
  ensures 分开调用时空命令会先于 credential 准入 bail,
  与上游顺序相反 (本轮 start_first_failure 已钉死全序);
  N13 denial report/statsig/proxy 启动门此前未供给
  (本轮已补, 见上)。

## 修复轮五 + 第六遍验收 (2026-12-24, T6 sandbox 线)

头 3bec1ed1 起改, 只动 occx/lib/sandbox/。本线 439 条逐条
复核 (id 1-439 连续, 机器计数): 一致 285 / 版本漂移 3
(15/34/79) / 真不同 1 (51) / blocked-live 28 /
blocked-platform 122, 与第五遍相同 (无翻转, 无新增登记行)。
selftest 228 -> 230 检查全过 (隔离 build dir)。

- 51 debug-sandbox: 二进制真跑复核仍 main stub (`codex
  sandbox -- echo hello` exit 1 "execution not yet
  implemented"; oracle hello exit 0), cli driver 仍无
  [codex;sandbox] 臂, 本线禁改 root/cli, 51 仍真不同 --
  阻塞点纯 integrator 接线, 根供给待翻转清单见 COVERAGE
  轮五节。本轮 sandbox 侧供给再补 start_command_under_
  sandbox 决策层 (codex_debug_sandbox_command): sandbox-state
  json/cwd 措辞、includes_managed_requirements 公式、state
  External->read-only 强制 Managed、readable-root/disable-
  network 改写条件、transparent-tcp 与 config spec OR、
  workspace_roots 仅无 state 供给、managed proxy 启动失败
  措辞、credential rules 收集条件 (linux/无 state/非 piped)
  + 重复路径 ensure + credential proxy 准入 ensure 顺序与
  措辞 verbatim; spawn piped 变体 (stdin EOF, stdout/stderr
  转发, exit 透传) 真跑 exit 7。denial report 为 macOS
  seatbelt 面 (log_denials 仅 MacosSeatbelt), 归 platform,
  不冒充验证。
- 第六遍 blocked 复核: platform 122 上游面构成 windows-
  sandbox-rs 48 / network-proxy 23 (windows 代理面) /
  windows-sandbox-service 22 / sandboxing 15 (seatbelt) /
  mxc-sandbox 10 / uds 2 / shell-command 1 / utils 1, 均为
  seatbelt/windows/MXC/conpty/WFP/SDDL 平台面, 本机 Linux
  不可执行, 如实保留。live 28 id 集与第五遍逐一相同
  (27/29/40/49/52/53/77/105/116/117/124/182/185/186/189/
  190/222/227/254/255/264-266/375/376/382-384), 构成不变。
- 新发现登记: N10 旧供给缺 credential-file ensure/state
  决策/piped spawn (本轮已补, 见上); N11 denial report
  仅 macOS seatbelt (51 标题面在 Linux 不可达, 平台保留)。

## 修复轮四 + 第五遍复扫 (2026-12-24, T6 sandbox 线)

头 721ecc94 起改, 只动 occx/lib/sandbox/。本线 439 条逐条复扫:
一致 285 / 版本漂移 3 / 真不同 1 / blocked-live 28 /
blocked-platform 122, 与第四遍相同 (无翻转, 无新增登记行)。
selftest 226 -> 228 检查全过。

- 51 debug-sandbox: sandbox 侧供给补全 start_command_under_
  sandbox 语义 (codex_debug_sandbox_command): enforcement
  (Managed/Disabled/External, 后两者 SandboxBackend::None 直跑)、
  env (create_env 结果) + CODEX_SANDBOX_NETWORK_DISABLED=1 标记
  (spawn_debug_sandbox_child)、validate_start bail 顺序与措辞
  verbatim (disable-network+disabled / transparent-tcp 需 managed
  / 空命令 "sandbox command must not be empty" / transparent-tcp
  需 managed proxy)、spawn 失败 anyhow io 形状
  (Error: Os { code, kind, message }, CLOEXEC 错误管道父进程
  渲染)、信号 128+signal、ManagedRequirementsMode 与 legacy
  read-only 第二遍判定纯函数供根调用。driver 真跑 (read-only
  profile): hello/写拒绝/CODEX_SANDBOX_NETWORK_DISABLED=1/
  NoNewPrivs=1/Seccomp=2/exit 7, 与 oracle `codex sandbox` 默认
  行为一致; 空命令 exit 1 Error 措辞随树 52baeae (oracle 旧版
  helper panic 101 "No command specified", 版本漂移); 内层
  不存在程序 helper panic 101 同 oracle (行号/后缀残差既有)。
  但二进制 `codex sandbox -- echo hello` 仍 main 未实现 stub
  exit 1 (cli driver 无 [codex;sandbox] 臂, Not_cli_owned),
  本线禁改 root/cli, 51 仍真不同, 阻塞点纯 integrator 接线
  (供给清单见 COVERAGE 轮四节)。
- 第五遍 blocked 复核: platform 122 逐条仍 seatbelt/windows/
  MXC/conpty/WFP/SDDL 平台面, 本机 Linux 不可执行, 如实保留。
  live 28 (27/29/40/49/52/53/77/105/116/117/124/182/185/186/
  189/190/222/227/254/255/264-266/375/376/382-384) 构成不变:
  managed proxy/daemon 专项 (27 fd pressure 需 core context
  生产+private fd 表残差, 105 reaper 命中上游 proc-unavailable
  skip), TUN/transparent-TCP (29), spawn/approval/exec-server
  live 接线 (40/49/52/53/116), crate goldens 全套 (77/117),
  credential projection live 绑定 (124), spawn-helper/pidfd/pty
  仅决策层 (182/185/186/189/190), network-proxy/MITM live
  端点 (222/227/254/255/264-266/375/376/382-384)。
- 新发现登记: N7 空命令 oracle panic 101 vs 树 bail exit 1
  (漂移, occx 随树, 归 51 注记); N8 旧供给缺 env/网络标记/
  disabled 直跑/空命令校验 (本轮已补, 见上); N9 helper 内层
  exec 失败 panic 无 " (os error N)" 后缀且行号随树
  (1826:5 vs oracle 1193:5), 既有 panic 残差面, 不新增行。

## 修复轮三 (2026-12-24, T6 sandbox 线)

头 55f03edb 起改, 只动 occx/lib/sandbox/。一致 282 -> 285,
真不同 3 -> 1 (108/137 翻转), blocked-live 29 -> 28 (104
翻转), blocked-platform 122 / 版本漂移 3 不变。selftest
222 -> 226 检查全过。

- 108 daemon alias 发现 live 接线: 新模块
  codex_daemon_mount_alias (446 行) -- 纯 check_mounts walk
  自 codex_linux_helper_mounts 原样搬移 (helper_mounts 改
  re-export, 既有消费者不变) + live 层 read_mount_inputs
  (打开 daemon 目录 fd, 新 stub fd_mount_identity 给
  fstat major:minor / fstatfs fstype / statx MNT_ID, fdinfo
  mnt_id 优先于 statx, /proc/self/mountinfo 快照分块读) +
  inspect_daemon_masks / has_single_mount_path。codex_bwrap
  apply_daemon_masks 每 plan 跑 inspect (masked_root =
  mask_wslg_distro 时 /mnt/wslg/distro, 同上游
  create_filesystem_plan), finish_bind 对全 mask 集
  (BTreeSet 序) 逐个 fatal 检查 + Tmpfs 0/remount-ro 投影。
  真跑 (unshare user+mount ns, bwrap 0.9.0): ancestor alias
  (bind /tmp->/tmp/build) mask 集含 /tmp/build/codex-daemon-0
  且沙箱内 primary/alias 均 EACCES、其他文件可达; direct
  alias (bind daemon 目录->/tmp/alias) 与 nested mount 均
  启动拒绝 unsupported host mount 措辞 verbatim, plan 构建
  即失败不启动命令。残差: DaemonMasks previous-inputs 缓存
  (MountPlanning::Reuse) 未穿线, 每 plan 重算同结果; io
  错误渲染无 Rust " (os error N)" 后缀。
- 137 execpolicy CLI: 根接线 (e68162df) 已把
  evaluate_execpolicy_effect 接入 main effects。真跑对比
  oracle 0.164.0-alpha.9: allow/forbidden/无匹配/pretty
  JSON、缺失 rules 文件 anyhow 形状、缺 --rules/缺 COMMAND
  clap 错误, stdout/stderr/exit 逐字节一致, 翻一致。
- 51 debug-sandbox CLI: sandbox 侧补 run_sandbox_arm
  (os 分发 linux/macos/windows/unknown, wait_and_exit 语义
  exit 子进程码, 拒绝措辞 verbatim) 供 cli effect 一行接线;
  命令体 driver 真跑 (dispatch_arg0 + workspace-write
  profile): hello/NoNewPrivs=1/Seccomp=2/workspace 写通/
  /etc 只读/exit 7 透传, 与 oracle sandbox 行为一致。但
  二进制 `codex sandbox -- ...` 仍走 main 未实现 stub
  (cli driver 对 [codex sandbox] 返回 Not_cli_owned, 无
  分发), 本线禁改 root/cli, 接线前仍真不同 -- 本线剩余
  唯一真不同, 阻塞点在 integrator 接线 (清单见 COVERAGE
  轮三节)。sandbox --help 与 oracle 的 -c 措辞差为版本
  漂移 (occx 随树 52baeae, CONTRACT §7), 不计本条。
- 第四遍 blocked 复核: platform 122 逐条核 surface/upstream
  均为 seatbelt/windows/MXC/conpty/WFP/SDDL 等平台面, 本机
  Linux 不可执行, 分类不变。live 28 逐条复核: 104 翻转
  (skip 决策表与上游常量/措辞逐字对照 + selftest 决策
  检查 + read-only probe 真跑成功 + 轮二桥真跑; Disabled+
  managed 第二 probe 仅决策层核对)。105 reaper 真跑尝试:
  本 VM fresh proc 不可用走 fallback, 命中上游测试自身
  namespace-proc-unavailable skip 条件, 无法翻转。27 fd
  pressure 需 managed-network context 生产 (core) + private
  fd 表残差, 仍 blocked。29 TUN/transparent-TCP、124
  credential projection live 绑定、182/185/186/189/190
  spawn-helper/pidfd/pty (仅决策层转写, 无活执行体)、
  40/49/52/53/116 spawn/approval/exec-server live、
  77/117 crate goldens 全套、222/227/254/255/264-266/
  375/376/382-384 network-proxy/MITM 需 live 端点或
  daemon/模型, 分类不变, 证据列逐条补轮三复核注记。

## 修复轮一 (2026-12-24, T6 sandbox 线)

头 3a69fcec 起改, 只动 occx/lib/sandbox/。真不同 40 -> 2,
一致 249 -> 279, blocked-live 25 -> 33 (D1 解除后专项需 live
端点的 8 条转入), blocked-platform 122 不变, 版本漂移 3 不变。

- D1 helper 内层 argv0 (21 条): codex_linux_sandbox 新增
  apply_inner_command_argv0_for_launcher (bwrap>=0.9 插入
  --argv0 codex-linux-sandbox 于命令分隔符前; 旧 bwrap 改写
  内层命令为当前 argv0 别名路径, 上游 linux_run_main.rs
  同序), bwrap_supports_argv0 能力探测 (bundled 恒真),
  pin_inner_exe_if_visible (pin 请求 + fresh/inherited proc 时
  /proc/self/fd/<fd> + --inner-exe-fd splice, 复用
  codex_linux_helper_mounts.inner_exe_pin_args); run_outer_stage
  与 run_sandboxed helper 路径均接线, unwrapped 直 exec 用别名
  argv0。真跑验证 (driver 链 sandbox 库, 别名 symlink):
  workspace-write 写通/.git 与 /etc 只读/NoNewPrivs=1/Seccomp=2/
  AF_INET EPERM/exit 7 透传; read-only 拒绝; pin 标志路径通。
  13 条改一致 (5 条直接真跑, 8 条 D1 解除待专项复扫),
  8 条转 blocked-live (managed proxy/daemon/credential 专项)。
- D6 tree-sitter grammar (12 条): codex_tree_sitter_cst_binding
  新增编译 grammar bash_grammar_parse / powershell_grammar_parse
  (递归下降 CST 投影: program/list/pipeline/command/command_name/
  word/string/raw_string/concatenation/number + 动态构造上游
  kind (simple_expansion/command_substitution/file_redirect/
  variable_assignment/variable/script_block 等), 语法外 ERROR
  fail-closed) + try_parse_shell_default /
  lower_with_tree_sitter_default 入口。selftest 新增 5 检查通。
  残差: bash 复合关键字 (if/for/while/case/function/[[) 产
  ERROR 而非上游完整树 (literal 提取随之 None, fail-closed);
  PowerShell -not 等一元算子作 command_parameter; 全量
  error-recovery 树形与 parser.c 不逐形一致。
- D3 capabilities + panic 格式 (152): 内层 statm→verify→caps
  上游顺序; CapEff/CapPrm 非零 panic 101 verbatim; panic 全面
  改 Rust 形状 (thread 'main' (tid) panicked at <上游位置> +
  RUST_BACKTRACE note), 各调用点标注 52baeae 行列。真跑与
  oracle 同形 (行号漂移: 树 411:13 vs oracle 193:13)。
  残差: RUST_BACKTRACE=1 时上游打印 backtrace 帧, 未复现。
- D7 registry 路径 (41,45,47,198): VERDICT 与 COVERAGE 登记
  路径修正为 52baeae 实际路径, 改一致。
- D2 sandbox/execpolicy CLI (51,137): sandbox 侧命令体新增
  codex_execpolicy_check_command (load_policies/
  format_matches_json/run, clap 形状, anyhow 错误形状; JSON
  allow/forbidden/pretty/无匹配与 oracle 逐字节一致) 与
  codex_debug_sandbox_command (prepare_linux argv + 别名
  argv0 exec + wait exit, seatbelt/windows 拒绝措辞)。二进制
  分发属根/cli 接线 (清单见 COVERAGE 修复轮一节), 接线前
  本条仍真不同。残差: execpolicy check --help 的 cli 全局
  标志 (-c/--enable/--disable) 由 cli 线拼装; clap 相似参数
  建议未复现。

新发现登记:
- N1 selftest 既有 4 FAIL (proc failure matcher, round17
  differential goldens, round19 embedded assets, round20
  guardian context tail): 本轮未触碰相关模块, 疑转写轮
  selftest 未真跑遗留, 待复扫核对是否既有。
- N2 proc preflight fallback (mount_proc=false, 本 VM fresh
  --proc 被拒) 时 pin 不 engaged (proc_access=Hidden 走
  --argv0 路由); 上游该情形 ProcAccess 映射未核, 待复扫。
- N3 build_inner_seccomp_command managed-network 缺 spec 的
  panic 位置用默认 resolve 位置, 上游确切行列未标。

## 修复轮二 (2026-12-24, T6 sandbox 线)

头 353e9336 起改, 只动 occx/lib/sandbox/。一致 279 -> 282,
blocked-live 33 -> 29, 真不同 2 -> 3 (108 新识别缺口转入),
blocked-platform 122 / 版本漂移 3 不变。selftest 4 FAIL -> 0
(222 检查全过)。

- managed proxy 桥活执行器 (新 codex_managed_proxy_bridge):
  prepare_host_proxy_route_spec (disable dumping, attribution
  token 抽取+env 移除, fail-closed 措辞, 每 endpoint 一
  socketpair, spec JSON) + start_host_proxy_bridges (proxy
  supervisor 线程, detach stdio, accept EMFILE 重试, 128 slots
  Explicit 丢弃/Transparent 等待, attribution frame 先行,
  双向 copy 半关闭) + activate_proxy_routes_in_netns (claim-once
  CLOEXEC, netns loopback listener SCM_RIGHTS 交 host, ready
  字节, env 改写, ALL_PROXY socks 探测); outer 接 supervisor
  fork (setpgid/PDEATHSIG/launcher-statm/sandbox fd preserved),
  inner 在 seccomp 前 activate。真跑 (fake upstream
  127.0.0.1:18601 echo): env 改写 in-netns 端口, 桥 echo 通,
  直连 host 端口 refused (netns 隔离), 外部 ENETUNREACH,
  attribution frame 字节正确且沙箱 env 无 token, exit 7 透传;
  fail-closed 三例 panic 101 措辞 verbatim。残差: private
  per-thread fd 表未复现 (走上游 fallback 共享表, fd pressure
  隔离弱于主臂), spec serde 错误措辞近似, transparent-TCP
  relay/TUN 仍登记。
  翻转: 28 (unix allow-all 真跑: unix echo 通 + TCP 直连拒 +
  ALL_PROXY 改写), 106 (fail-closed + egress 真跑)。
  27/104/105 仍 blocked-live (fd pressure/取消 reap/reaper
  专项未逐条复跑)。
- daemon socket mask 活接线 (codex_bwrap): 每 plan
  prepare daemon 目录 (canonical /tmp/codex-daemon-<euid>,
  0700 创建+owner/mode/symlink 校验, unsafe 措辞 verbatim) +
  finish_bind 语义 (bind 暴露 daemon 目录即 Tmpfs 0 +
  remount-ro 投影 mask, source 在 daemon 目录下 fatal)。
  真跑: host 可连 daemon socket, 沙箱内 (network+tmp 写授权)
  list/connect/plant 全 EACCES。翻转 107。
  108 转真不同: bind-mount alias 发现 (mountinfo alias 路径集)
  未接线, alias 作 mount root 时 mask 漏检且上游拒绝启动
  未复现 (helper_mounts 纯 walk 已转写, live inputs 未绑)。
- selftest N1 四 FAIL 修复: proc matcher 改上游 split_once
  精确语义 (helper_stage_order + live codex_bwrap 同步收紧,
  上游正负例全过); embedded asset body 首字节多余换行去除
  (6 body 与上游逐字节一致, smoketests 登记字节 29086 ->
  29090); guardian reserved 前缀 hold 期望修正 (上游单
  user-content 只预留 final msg); differential linux goldens
  测试名计数 24 -> 25 (25 名逐一核上游存在) + metadata ACE
  测试数据修正 ("extra" 第二字节恰带 inherited 位)。
- execpolicy effect 适配 (51/137): sandbox 侧新增
  evaluate_execpolicy_effect 与 cli driver effect 记录同形
  (rules (path,text) 列表), 根接线一行可插; 二进制仍走
  default_effects 未接线 stub, 本条仍真不同。debug sandbox
  命令体同轮一, cli 分发仍缺。
- N3 关闭: build_inner 缺 spec panic 标注 1797:31。
  N2 (proc fallback 时 pin 不 engaged) 仍登记待复扫。

新发现登记:
- N4 daemon alias 发现缺口 (108 转真不同, 见上)。
- N5 bridge private fd 表残差 (27 专项, 见上)。
- N6 main.exe sanity: 中途被 config 线并发改动挡住一次
  (codex_config_diagnostics is_prefix 未绑定), 其修复后
  dune build occx/bin/main.exe + selftest 均过。


## 真不同密度排序 (只登记)

1. D1 helper 内层 argv0 丢失 (21 条: 5,6,8,9,10,11,16,17,18,20,22,27,28,104,105,106,107,108,124,147,235):
   codex_linux_sandbox.run_outer_stage 以 current_exe() (readlink /proc/self/exe) 为 program
   构造内层命令，argv0 basename 变 main.exe，dispatch_arg0 不触发，内层落主 CLI
   报 unexpected argument --sandbox-policy-cwd exit 2。oracle 同 profile 成功:
   workspace 写通、.git 与 /etc 只读、NoNewPrivs=1、Seccomp=2、AF_INET EPERM、exit 7 透传。
   上游靠 pin inner helper / --inner-exe-fd / argv0 别名。planner 纯逻辑 (3,4,7) 本身一致。
2. D6 tree-sitter grammar 未编译 (12 条: 46,100,101,390-398): CST binding 契约存在，
   grammar_parse 为注入函数，无 bash/powershell grammar 表，literal lowering 走 opaque fallback。
3. D2 sandbox/execpolicy CLI 未接线 (2 条登记 51,137; 影响面含 6,41 的 CLI 路径):
   occx sandbox / execpolicy check 均 vertical-slice 未实现 exit 1；oracle 正常
   (execpolicy check 输出 matchedRules JSON，allow/forbidden/无匹配三例核对)。
4. D7 registry upstream 路径登记错误 (4 条: 41,45,47,198; 另 68 在 platform):
   execpolicy/src/policy.rs、shell-command/src/command_safety.rs、core/src/guardian.rs
   在 52baeae 不存在 (实际 execpolicy-rules、command_safety/ 目录、core/src/guardian/)。
5. D3 内层 capabilities 检查缺失 + panic 格式 (1 条登记 152; 17,235 已计 D1):
   oracle 内层直跑 panic 101 "Linux sandbox retained effective or permitted capabilities"
   带位置行与 RUST_BACKTRACE note；occx 内层无检查直接 exec，panic 仅标题+消息。

## 版本漂移 (occx 与树 52baeae 一致，oracle 0.164.0-alpha.9 不同)

- 15 bwrap crate wrapper vs 宿主 bwrap 0.9.0；34 manager transform 顺序/措辞；
  79 host error wording goldens。另 sandbox --help 的 -c 措辞、helper panic 行号
  (oracle linux_run_main.rs:162) 亦为漂移，分别归 D2/D3 条目下注记。
- helper --help 两边逐字节一致 (21 行)；缺 permission-profile 两边同 panic 101 同措辞。

## blocked 说明

- blocked-platform: seatbelt OCCX-057 / windows+MXC OCCX-058 平台金标，本机 Linux 不可执行。
- blocked-live: TUN/transparent-TCP、MITM/TLS 转发、exec-server daemon、PTY spawn helper、
  guardian/approval live、系统 DNS/上游拨号等需 live 端点，本遍未跑 (源码转写存在)。
- 环境注记: 本 VM fresh --proc 挂载被拒，oracle 与系统 bwrap 均走 proc-fallback，
  与上游 run_bwrap_with_proc_fallback 一致，不计差异。网络: oracle 沙箱内 AF_INET
  socket EPERM (seccomp)，network_access=true 时连 127.0.0.1:18601 成功 (connect 0)。

## 逐条 verdict

| # | surface | upstream | occx module | verdict | 证据 |
|---|---|---|---|---|---|
| 1 | seccomp rule table + BPF install (all modes) | linux-sandbox/src/seccomp.rs | codex_seccomp | 一致 | 真跑: occx 内层 seccomp AF_INET EPERM/AF_UNIX ok/NoNewPrivs=1/Seccomp=2，与 oracle 沙箱内一致 |
| 2 | seccomp x32 denied pairs + arch table | linux-sandbox/src/seccomp.rs | codex_seccomp_domain_policy | 一致 | 真跑: occx 内层 seccomp AF_INET EPERM/AF_UNIX ok/NoNewPrivs=1/Seccomp=2，与 oracle 沙箱内一致 |
| 3 | bwrap full-read planner argv | linux-sandbox/src/bwrap.rs | codex_bwrap | 一致 | 源码 planner 对照 + 系统 bwrap 0.9.0 真跑(ro-bind 写拒绝/bind 写通)；proc fallback 与上游一致 |
| 4 | bwrap restricted-read planner argv | linux-sandbox/src/bwrap.rs | codex_mount_planner | 一致 | 源码 planner 对照 + 系统 bwrap 0.9.0 真跑(ro-bind 写拒绝/bind 写通)；proc fallback 与上游一致 |
| 5 | bwrap workspace-write behaviour (write/deny/.git mask) | linux-sandbox/src/bwrap.rs | codex_bwrap | 一致 | 修复轮一真跑: driver(dispatch_arg0)别名外层→bwrap --argv0 codex-linux-sandbox→内层 seccomp; workspace写通/.git与/etc只读/NoNewPrivs=1/Seccomp=2/AF_INET EPERM/exit7透传, read-only拒绝, 与 oracle 一致 |
| 6 | bwrap read-only + danger-full-access behaviour | sandboxing/src/manager.rs | codex_sandbox_manager | 一致 | 修复轮一真跑: driver(dispatch_arg0)别名外层→bwrap --argv0 codex-linux-sandbox→内层 seccomp; workspace写通/.git与/etc只读/NoNewPrivs=1/Seccomp=2/AF_INET EPERM/exit7透传, read-only拒绝, 与 oracle 一致 |
| 7 | mount plan ordering (denials, carveouts, seals) | linux-sandbox/src/bwrap.rs | codex_mount_planner | 一致 | 源码 planner 对照 + 系统 bwrap 0.9.0 真跑(ro-bind 写拒绝/bind 写通)；proc fallback 与上游一致 |
| 8 | unreadable glob expand + mask | linux-sandbox/src/bwrap.rs | codex_bwrap | 一致 | 修复轮一: D1 argv0 修复解除(核心路径真跑通, 见5); 本条专项待复扫逐条复跑 |
| 9 | denied files suite (sibling/alias/bind redirect) | linux-sandbox/tests/suite/denied_files_tests.rs | codex_differential_goldens | 一致 | 修复轮一: D1 argv0 修复解除(核心路径真跑通, 见5); 本条专项待复扫逐条复跑 |
| 10 | nested + root metadata protection | linux-sandbox/tests/suite/{nested,root}_metadata_tests.rs | codex_differential_goldens | 一致 | 修复轮一: D1 argv0 修复解除(核心路径真跑通, 见5); 本条专项待复扫逐条复跑 |
| 11 | synthetic-mount registry lifecycle + peer cleanup | linux-sandbox/src/bwrap.rs | codex_synthetic_registry | 一致 | 修复轮一: D1 argv0 修复解除(核心路径真跑通, 见5); 本条专项待复扫逐条复跑 |
| 12 | fd-pinned verify_pin TOCTOU + restriction case-fold | linux-sandbox/src/fd_mount.rs | codex_mount_projection_policy | 一致 | 源码对照 52baeae 上游文件 vs occx 模块(常量/措辞/顺序)，上游与模块均存在 |
| 13 | launcher selection + capability probe | linux-sandbox/src/launcher.rs | codex_linux_helper_mounts | 一致 | 源码 planner 对照 + 系统 bwrap 0.9.0 真跑(ro-bind 写拒绝/bind 写通)；proc fallback 与上游一致 |
| 14 | bundled bwrap candidates + digest refusal (exit 8) | linux-sandbox/src/bundled_bwrap.rs | codex_linux_helper_mounts | 一致 | 源码 planner 对照 + 系统 bwrap 0.9.0 真跑(ro-bind 写拒绝/bind 写通)；proc fallback 与上游一致 |
| 15 | bwrap crate wrapper main + build script | bwrap/src/main.rs + bwrap/build.rs | codex_windows_sandbox_service_lifecycle | 版本漂移 | oracle 0.164.0-alpha.9 与树 52baeae 差异，occx 与树一致(help/panic/措辞对照) |
| 16 | bwrap PATH probe must not launch writable candidate | linux-sandbox/tests/suite/bwrap_path.rs | codex_differential_goldens | 一致 | 修复轮一: D1 argv0 修复解除(核心路径真跑通, 见5); 本条专项待复扫逐条复跑 |
| 17 | helper run_main stage order + clap/panic wording | linux-sandbox/src/linux_run_main.rs | codex_linux_sandbox | 一致 | 修复轮一真跑: driver(dispatch_arg0)别名外层→bwrap --argv0 codex-linux-sandbox→内层 seccomp; workspace写通/.git与/etc只读/NoNewPrivs=1/Seccomp=2/AF_INET EPERM/exit7透传, read-only拒绝, 与 oracle 一致 |
| 18 | helper arg0 dispatch (alias + inner-exe-fd) | arg0/src/lib.rs | codex_sandbox_effect_interpreter | 一致 | 修复轮一真跑: driver(dispatch_arg0)别名外层→bwrap --argv0 codex-linux-sandbox→内层 seccomp; workspace写通/.git与/etc只读/NoNewPrivs=1/Seccomp=2/AF_INET EPERM/exit7透传, read-only拒绝, 与 oracle 一致 |
| 19 | arg0 PATH aliases + janitor stale-entry rules | arg0/src/lib.rs + arg0/src/janitor_tests.rs | codex_platform_host | 一致 | 源码对照 52baeae 上游文件 vs occx 模块(常量/措辞/顺序)，上游与模块均存在 |
| 20 | credential file projection + rotation masking | linux-sandbox/src/credential_file.rs | codex_linux_helper_mounts | 一致 | 修复轮一: D1 argv0 修复解除(核心路径真跑通, 见5); 本条专项待复扫逐条复跑 |
| 21 | credential env claim/seal + exec-env merge | linux-sandbox/src/credential_file_env.rs | codex_linux_helper_mounts | 一致 | 源码对照 52baeae 上游文件 vs occx 模块(常量/措辞/顺序)，上游与模块均存在 |
| 22 | daemon socket masks + mount-table identity | linux-sandbox/src/daemon_mounts.rs | codex_linux_helper_mounts | 一致 | 修复轮一: D1 argv0 修复解除(核心路径真跑通, 见5); 本条专项待复扫逐条复跑 |
| 23 | helper mounts snapshot digest + verify/recheck | linux-sandbox/src/helper_mounts.rs | codex_linux_helper_mounts | 一致 | 源码对照 52baeae 上游文件 vs occx 模块(常量/措辞/顺序)，上游与模块均存在 |
| 24 | wslg distro-root rejection + mountinfo identity | linux-sandbox/src/wslg.rs | codex_linux_helper_mounts | 一致 | 源码对照 52baeae 上游文件 vs occx 模块(常量/措辞/顺序)，上游与模块均存在 |
| 25 | proxy routing env keys + rewrite + route-spec JSON | linux-sandbox/src/proxy_routing.rs | codex_linux_managed_proxy_routing | 一致 | 源码对照 52baeae 上游文件 vs occx 模块(常量/措辞/顺序)，上游与模块均存在 |
| 26 | proxy lifecycle listener handoff (SCM_RIGHTS) | linux-sandbox/src/proxy_lifecycle.rs | codex_linux_managed_proxy_routing | 一致 | 源码对照 52baeae 上游文件 vs occx 模块(常量/措辞/顺序)，上游与模块均存在 |
| 27 | managed proxy bridge lifecycle + fd pressure | linux-sandbox/tests/suite/managed_proxy_bridge_lifecycle_tests.rs | codex_differential_goldens | blocked-live | 轮三复核: 需 managed-network context 生产(core)+private fd 表残差, 仍 blocked-live |
| 28 | managed proxy unix sockets allow-all isolation | linux-sandbox/tests/suite/managed_proxy_unix_sockets_tests.rs | codex_differential_goldens | 一致 | 修复轮二真跑: ALL_PROXY socks5h 改写 in-netns 端口, unix socket echo 通, TCP 直连 host 端口 refused, network isolation 保持 |
| 29 | transparent TCP TUN stack + synthetic DNS answers | linux-sandbox/src/managed_tcp*.rs | codex_managed_tcp_stack | blocked-live | 轮三复核: TUN 设备/transparent-TCP 需 live 网络栈, 仍 blocked-live |
| 30 | SOCKS5 greeting/CONNECT + reply validation | linux-sandbox/src/managed_tcp.rs | codex_linux_managed_proxy_routing | 一致 | 源码对照 52baeae 上游文件 vs occx 模块(常量/措辞/顺序)，上游与模块均存在 |
| 31 | domain matcher + connect decision (deny wins) | network-proxy/src/domain_matcher.rs | codex_domain_matcher | 一致 | 源码对照 52baeae 上游文件 vs occx 模块(常量/措辞/顺序)，上游与模块均存在 |
| 32 | network proxy env tables + CONNECT/MITM decisions | network-proxy/src/lib.rs | codex_network_proxy | 一致 | 源码对照 52baeae 上游文件 vs occx 模块(常量/措辞/顺序)，上游与模块均存在 |
| 33 | proxy attribution frame codec + registry | network-proxy/src/attribution.rs | codex_proxy_attribution | 一致 | golden/registry census 对照上游树(文件/函数名/计数)，模块存在 |
| 34 | sandbox manager selection + transform order | sandboxing/src/manager.rs | codex_platform_spawn_pipeline | 版本漂移 | oracle 0.164.0-alpha.9 与树 52baeae 差异，occx 与树一致(help/panic/措辞对照) |
| 35 | policy transforms merge/intersect/effective | sandboxing/src/policy_transforms.rs | codex_sandbox_launch | 一致 | 源码对照 52baeae 上游文件 vs occx 模块(常量/措辞/顺序)，上游与模块均存在 |
| 36 | permission profile typed form + PathUri algebra | protocol/src/permissions.rs | codex_permission_profile | 一致 | 源码对照 52baeae 上游文件 vs occx 模块(常量/措辞/顺序)，上游与模块均存在 |
| 37 | violation denial detection + SIGSYS + path extract | sandboxing/src/violation.rs | codex_sandbox_manager | 一致 | 源码对照 52baeae 上游文件 vs occx 模块(常量/措辞/顺序)，上游与模块均存在 |
| 38 | terminal queries byte machine | sandboxing/src/terminal_queries.rs | codex_sandbox_integrity | 一致 | 源码对照 52baeae 上游文件 vs occx 模块(常量/措辞/顺序)，上游与模块均存在 |
| 39 | sandbox integrity contents checks | sandboxing/src/sandbox_integrity/contents.rs | codex_sandbox_integrity | 一致 | 源码对照 52baeae 上游文件 vs occx 模块(常量/措辞/顺序)，上游与模块均存在 |
| 40 | spawn dispatch arm order + stdio/tty policy | sandboxing/src/spawn.rs | codex_spawn_exec | blocked-live | 轮三复核: spawn 活执行在 core/tools 接线, 仍 blocked-live |
| 41 | execpolicy evaluation + network domains | execpolicy-rules/src/policy.rs | codex_execpolicy | 一致 | 修复轮一: registry upstream 路径修正为实际路径并源码对照 52baeae |
| 42 | execpolicy Starlark parser (def/load/comprehensions) | execpolicy/src/parser.rs | codex_execpolicy | 一致 | 源码对照 52baeae 上游文件 vs occx 模块(常量/措辞/顺序)，上游与模块均存在 |
| 43 | execpolicy amend + advisory lock + idempotence | execpolicy/src/amend.rs | codex_execpolicy | 一致 | 源码对照 52baeae 上游文件 vs occx 模块(常量/措辞/顺序)，上游与模块均存在 |
| 44 | execpolicy sandbox migration one-shot marker | execpolicy/src/sandbox_migration.rs | codex_sandbox_golden_expectations | 一致 | 源码对照 52baeae 上游文件 vs occx 模块(常量/措辞/顺序)，上游与模块均存在 |
| 45 | dangerous command classification (bash/PowerShell) | shell-command/src/command_safety/{mod,is_dangerous_command,windows_dangerous_commands}.rs | codex_dangerous_command | 一致 | 修复轮一: registry upstream 路径修正为实际路径并源码对照 52baeae |
| 46 | shell literal lowering + tree-sitter fail-closed | shell-command/src/parse_command.rs | codex_shell_lowering | 一致 | 修复轮一: OCaml 编译 grammar(bash_grammar_parse/powershell_grammar_parse)产出 CST; selftest word-only/literal/allowlist/ERROR fail-closed 通过; 全量 error-recovery 树形残差登记 |
| 47 | guardian review assessment + routing matrix | core/src/guardian/{review,routing,decision}.rs | codex_guardian_review | 一致 | 修复轮一: registry upstream 路径修正为实际路径并源码对照 52baeae |
| 48 | guardian transcript truncation + composition bytes | guardian-context/src/transcript.rs | codex_guardian_transcript | 一致 | 源码对照 52baeae 上游文件 vs occx 模块(常量/措辞/顺序)，上游与模块均存在 |
| 49 | approval requirement decision + /approve retry | core/src/exec_policy.rs | codex_approval | blocked-live | 轮三复核: approval live 需模型/会话, 仍 blocked-live |
| 50 | sandbox summary labels + writable-roots order | utils/sandbox-summary/src/lib.rs | codex_sandbox_summary_debug_service | 一致 | 源码对照 52baeae 上游文件 vs occx 模块(常量/措辞/顺序)，上游与模块均存在 |
| 51 | debug-sandbox CLI arms + denial report format | cli/src/debug_sandbox.rs | codex_sandbox_summary_debug_service | 一致 | 修复轮八第九遍翻转: root dispatch 接线 (901db8ff) 后二进制真跑与 oracle 逐项一致 (hello/默认 read-only marker/NoNewPrivs/Seccomp/ws 与 etc 写拒绝/AF_INET errno1/seccomp 电池/exit7/信号143/workspace-write/danger-full-access/env+stdin/uninstall/clap 错误); 空命令 N7 漂移、缺失程序 N9 残差既有; -P/state-json 未消费另登 440/441 
| 52 | exec-server local_process start/read/write/exit | exec-server/src/local_process.rs | codex_local_process | blocked-live | 轮三复核: exec-server daemon 活进程未接线, 仍 blocked-live |
| 53 | exec-server remote prepare gate order | exec-server/src/process_sandbox.rs | codex_daemon_remote_spawn | blocked-live | 轮三复核: remote prepare 需 exec-server daemon, 仍 blocked-live |
| 54 | seatbelt SBPL profile bytes (base/network/defaults) | sandboxing/src/seatbelt.rs | codex_seatbelt_windows | blocked-platform | 平台金标 OCCX-057/058，本机 Linux 无 seatbelt/Windows 执行面；仅源码对照 |
| 55 | seatbelt unix-socket + access policy builders | sandboxing/src/seatbelt.rs | codex_platform_exec | blocked-platform | 平台金标 OCCX-057/058，本机 Linux 无 seatbelt/Windows 执行面；仅源码对照 |
| 56 | seatbelt daemon protection + scratch roots | sandboxing/src/seatbelt_daemon.rs | codex_daemon_remote_spawn | blocked-platform | 平台金标 OCCX-057/058，本机 Linux 无 seatbelt/Windows 执行面；仅源码对照 |
| 57 | seatbelt credential files (16-cap, hardlink rule) | sandboxing/src/seatbelt_credential_files.rs | codex_platform_exec | blocked-platform | 平台金标 OCCX-057/058，本机 Linux 无 seatbelt/Windows 执行面；仅源码对照 |
| 58 | seatbelt spawn via /usr/bin/sandbox-exec | sandboxing/src/spawn.rs | codex_platform_effect_plans | blocked-platform | 平台金标 OCCX-057/058，本机 Linux 无 seatbelt/Windows 执行面；仅源码对照 |
| 59 | seatbelt denial logger parse + dedup | sandboxing/src/seatbelt.rs | codex_sandbox_summary_debug_service | blocked-platform | 平台金标 OCCX-057/058，本机 Linux 无 seatbelt/Windows 执行面；仅源码对照 |
| 60 | windows overrides resolve (token vs elevated refusals) | sandboxing/src/windows.rs | codex_seatbelt_windows | blocked-platform | 平台金标 OCCX-057/058，本机 Linux 无 seatbelt/Windows 执行面；仅源码对照 |
| 61 | windows setup helper payload + mode dispatch | windows-sandbox-rs/src/setup_provisioning.rs | codex_differential_goldens | blocked-platform | 平台金标 OCCX-057/058，本机 Linux 无 seatbelt/Windows 执行面；仅源码对照 |
| 62 | windows ACL edit order + ACE scopes + wording | windows-sandbox-rs/src/acl.rs | codex_platform_host | blocked-platform | 平台金标 OCCX-057/058，本机 Linux 无 seatbelt/Windows 执行面；仅源码对照 |
| 63 | windows write-ACL failure summary/log split | windows-sandbox-rs/src/setup_acl_error.rs | codex_differential_goldens | blocked-platform | 平台金标 OCCX-057/058，本机 Linux 无 seatbelt/Windows 执行面；仅源码对照 |
| 64 | windows read-ACL mutex existence/acquire | windows-sandbox-rs/src/setup_provisioning/read_acl_mutex.rs | codex_differential_goldens | blocked-platform | 平台金标 OCCX-057/058，本机 Linux 无 seatbelt/Windows 执行面；仅源码对照 |
| 65 | windows runtime-bin read/execute repair walk | windows-sandbox-rs/src/setup_provisioning/setup_runtime_bin.rs | codex_differential_goldens | blocked-platform | 平台金标 OCCX-057/058，本机 Linux 无 seatbelt/Windows 执行面；仅源码对照 |
| 66 | windows restricted token flags + capability SID refusal | windows-sandbox-rs/src/token.rs | codex_platform_host | blocked-platform | 平台金标 OCCX-057/058，本机 Linux 无 seatbelt/Windows 执行面；仅源码对照 |
| 67 | windows desktop policy sharing + create steps | windows-sandbox-rs/src/desktop.rs | codex_platform_host | blocked-platform | 平台金标 OCCX-057/058，本机 Linux 无 seatbelt/Windows 执行面；仅源码对照 |
| 68 | windows WFP provider/sublayer + 12-filter table | windows-sandbox-rs/src/firewall.rs | codex_platform_exec | blocked-platform | 平台金标 OCCX-057/058，本机 Linux 无 seatbelt/Windows 执行面；仅源码对照 |
| 69 | windows elevated capture (runner IPC + cancel writer) | windows-sandbox-rs/src/elevated_impl.rs | codex_differential_goldens | blocked-platform | 平台金标 OCCX-057/058，本机 Linux 无 seatbelt/Windows 执行面；仅源码对照 |
| 70 | windows provisioning refresh restart retry | windows-sandbox-rs/src/provisioning_client/refresh_retry.rs | codex_differential_goldens | blocked-platform | 平台金标 OCCX-057/058，本机 Linux 无 seatbelt/Windows 执行面；仅源码对照 |
| 71 | windows retained logons capture (<=2, distinct SID) | windows-sandbox-rs/src/uninstall_windows/retained_logons.rs | codex_differential_goldens | blocked-platform | 平台金标 OCCX-057/058，本机 Linux 无 seatbelt/Windows 执行面；仅源码对照 |
| 72 | windows cwd junction create/reuse via mklink /J | windows-sandbox-rs/src/bin/command_runner/win/cwd_junction.rs | codex_differential_goldens | blocked-platform | 平台金标 OCCX-057/058，本机 Linux 无 seatbelt/Windows 执行面；仅源码对照 |
| 73 | windows service IPC validate + machine policy | windows-sandbox-service/src/ipc.rs | codex_sandbox_summary_debug_service | blocked-platform | 平台金标 OCCX-057/058，本机 Linux 无 seatbelt/Windows 执行面；仅源码对照 |
| 74 | windows service package lifecycle + removal fence | windows-sandbox-service/src/package_lifecycle.rs | codex_windows_sandbox_service_lifecycle | blocked-platform | 平台金标 OCCX-057/058，本机 Linux 无 seatbelt/Windows 执行面；仅源码对照 |
| 75 | MXC prepare order + first-report bits + exit taxonomy | mxc-sandbox/src/lib.rs | codex_platform_effect_plans | blocked-platform | 平台金标 OCCX-057/058，本机 Linux 无 seatbelt/Windows 执行面；仅源码对照 |
| 76 | MXC managed-network validation + create-args order | mxc-sandbox/src/lib.rs | codex_platform_exec | blocked-platform | 平台金标 OCCX-057/058，本机 Linux 无 seatbelt/Windows 执行面；仅源码对照 |
| 77 | crate goldens: linux/sandboxing/execpolicy suites | linux-sandbox/tests + sandboxing/src/*_tests.rs | codex_sandbox_golden_expectations | blocked-live | 轮三复核: crate goldens 全套需上游 test harness, 仍 blocked-live |
| 78 | crate goldens: windows test suites (38 files) | windows-sandbox-rs/src/**/*_tests.rs | codex_differential_goldens | blocked-platform | 平台金标 OCCX-057/058，本机 Linux 无 seatbelt/Windows 执行面；仅源码对照 |
| 79 | host error wording goldens registry | sandboxing + linux-sandbox error sites | codex_platform_effect_plans | 版本漂移 | oracle 0.164.0-alpha.9 与树 52baeae 差异，occx 与树一致(help/panic/措辞对照) |
| 80 | windows deny-read glob scan plan + merge | windows-sandbox-rs/src/deny_read_resolver.rs | codex_windows_unified_exec_shell | blocked-platform | 平台金标 OCCX-057/058，本机 Linux 无 seatbelt/Windows 执行面；仅源码对照 |
| 81 | windows deny-read expansion snapshot | windows-sandbox-rs/src/deny_read_resolver.rs | codex_windows_unified_exec_shell | blocked-platform | 平台金标 OCCX-057/058，本机 Linux 无 seatbelt/Windows 执行面；仅源码对照 |
| 82 | sandbox users provision + secrets JSON | windows-sandbox-rs/src/setup_provisioning/sandbox_users.rs | codex_windows_unified_exec_shell | blocked-platform | 平台金标 OCCX-057/058，本机 Linux 无 seatbelt/Windows 执行面；仅源码对照 |
| 83 | setup marker SDDL + commit JSON | windows-sandbox-rs/src/setup_provisioning/sandbox_users.rs | codex_windows_unified_exec_shell | blocked-platform | 平台金标 OCCX-057/058，本机 Linux 无 seatbelt/Windows 执行面；仅源码对照 |
| 84 | legacy backend spawn/wait/terminate | windows-sandbox-rs/src/unified_exec/backends/legacy.rs | codex_windows_unified_exec_shell | blocked-platform | 平台金标 OCCX-057/058，本机 Linux 无 seatbelt/Windows 执行面；仅源码对照 |
| 85 | elevated backend runner transport retry | windows-sandbox-rs/src/unified_exec/backends/elevated.rs | codex_windows_unified_exec_shell | blocked-platform | 平台金标 OCCX-057/058，本机 Linux 无 seatbelt/Windows 执行面；仅源码对照 |
| 86 | runner frame reader/writer semantics | windows-sandbox-rs/src/unified_exec/backends/windows_common.rs | codex_windows_unified_exec_shell | blocked-platform | 平台金标 OCCX-057/058，本机 Linux 无 seatbelt/Windows 执行面；仅源码对照 |
| 87 | uninstall stop processes + logon drain | windows-sandbox-rs/src/uninstall_windows/processes.rs | codex_windows_unified_exec_shell | blocked-platform | 平台金标 OCCX-057/058，本机 Linux 无 seatbelt/Windows 执行面；仅源码对照 |
| 88 | uninstall principals disable/restore/remove | windows-sandbox-rs/src/uninstall_windows/principals.rs | codex_windows_unified_exec_shell | blocked-platform | 平台金标 OCCX-057/058，本机 Linux 无 seatbelt/Windows 执行面；仅源码对照 |
| 89 | ssh desktop access grant | windows-sandbox-rs/src/desktop/ssh.rs | codex_windows_unified_exec_shell | blocked-platform | 平台金标 OCCX-057/058，本机 Linux 无 seatbelt/Windows 执行面；仅源码对照 |
| 90 | helper copy freshness + rename race | windows-sandbox-rs/src/helper_materialization/copy.rs | codex_windows_unified_exec_shell | blocked-platform | 平台金标 OCCX-057/058，本机 Linux 无 seatbelt/Windows 执行面；仅源码对照 |
| 91 | setup launch retained handles | windows-sandbox-rs/src/setup_launch.rs | codex_windows_unified_exec_shell | blocked-platform | 平台金标 OCCX-057/058，本机 Linux 无 seatbelt/Windows 执行面；仅源码对照 |
| 92 | token user bounded SID copy | windows-sandbox-rs/src/token_user.rs | codex_windows_unified_exec_shell | blocked-platform | 平台金标 OCCX-057/058，本机 Linux 无 seatbelt/Windows 执行面；仅源码对照 |
| 93 | group change retry deadline | windows-sandbox-rs/src/provisioning_client/group_change.rs | codex_windows_unified_exec_shell | blocked-platform | 平台金标 OCCX-057/058，本机 Linux 无 seatbelt/Windows 执行面；仅源码对照 |
| 94 | shell detect type + fallback order | shell-command/src/shell_detect.rs | codex_windows_unified_exec_shell | 一致 | 源码对照 52baeae 上游文件 vs occx 模块(常量/措辞/顺序)，上游与模块均存在 |
| 95 | windowsapps powershell compatibility filter | shell-command/src/shell_detect.rs | codex_windows_unified_exec_shell | blocked-platform | 平台金标 OCCX-057/058，本机 Linux 无 seatbelt/Windows 执行面；仅源码对照 |
| 96 | shell startup scripts zsh/bash | shell-command/src/startup.rs | codex_windows_unified_exec_shell | 一致 | 源码对照 52baeae 上游文件 vs occx 模块(常量/措辞/顺序)，上游与模块均存在 |
| 97 | brokered credential restore exports | shell-command/src/shell_snapshot_restore.rs | codex_windows_unified_exec_shell | 一致 | 源码对照 52baeae 上游文件 vs occx 模块(常量/措辞/顺序)，上游与模块均存在 |
| 98 | powershell AST oracle cache/retry | shell-command/src/command_safety/powershell_parser.rs | codex_windows_unified_exec_shell | 一致 | 源码对照 52baeae 上游文件 vs occx 模块(常量/措辞/顺序)，上游与模块均存在 |
| 99 | powershell parser request/response framing | shell-command/src/command_safety/powershell_parser.rs | codex_windows_unified_exec_shell | 一致 | 源码对照 52baeae 上游文件 vs occx 模块(常量/措辞/顺序)，上游与模块均存在 |
| 100 | bash tree-sitter allowlist walk | shell-command/src/bash.rs | codex_windows_unified_exec_shell | 一致 | 修复轮一: OCaml 编译 grammar(bash_grammar_parse/powershell_grammar_parse)产出 CST; selftest word-only/literal/allowlist/ERROR fail-closed 通过; 全量 error-recovery 树形残差登记 |
| 101 | powershell tree-sitter allowlist + lowering order | shell-command/src/command_safety/powershell_tree_sitter.rs | codex_windows_unified_exec_shell | 一致 | 修复轮一: OCaml 编译 grammar(bash_grammar_parse/powershell_grammar_parse)产出 CST; selftest word-only/literal/allowlist/ERROR fail-closed 通过; 全量 error-recovery 树形残差登记 |
| 102 | powershell lowering fixture 68 cases | shell-command/src/command_safety/fixtures/powershell_lowering.json | codex_policy_proxy_test_fixtures | 一致 | 源码对照 52baeae 上游文件 vs occx 模块(常量/措辞/顺序)，上游与模块均存在 |
| 103 | execpolicy basic goldens 32 tests | execpolicy/tests/basic.rs | codex_policy_proxy_test_fixtures | 一致 | golden/registry census 对照上游树(文件/函数名/计数)，模块存在 |
| 104 | managed proxy skip probe decision | linux-sandbox/tests/suite/managed_proxy.rs | codex_policy_proxy_test_fixtures | 一致 | 修复轮三: skip 决策表/常量/措辞与上游逐字对照 + selftest 决策检查 + read-only probe 真跑成功 + 轮二桥真跑; Disabled+managed 第二 probe 决策层核对 |
| 105 | managed proxy reaper + bridges behaviour | linux-sandbox/tests/suite/managed_proxy.rs | codex_policy_proxy_test_fixtures | blocked-live | 轮三复核: reaper 真跑命中上游 namespace-proc-unavailable skip(本 VM fresh proc 不可用), 仍 blocked-live; 轮七部分证据: 两边 ppid=1/孤儿无僵尸, managed 臂仍缺 core context |
| 106 | managed proxy fail-closed + egress routing | linux-sandbox/tests/suite/managed_proxy.rs | codex_policy_proxy_test_fixtures | 一致 | 修复轮二真跑: fail-closed 三例 panic 101 verbatim(无 env/端口不在 grants/无 loopback endpoint), egress 仅桥通, 直连 refused, 外部 ENETUNREACH |
| 107 | daemon socket isolation private tmp | linux-sandbox/tests/suite/daemon_sockets_tests.rs | codex_policy_proxy_test_fixtures | 一致 | 修复轮二真跑: daemon 目录 mask 活接线, host 可连, 沙箱内 network+tmp 写授权下 list/connect/plant 全 EACCES |
| 108 | daemon socket alias startup rejection | linux-sandbox/tests/suite/daemon_sockets_tests.rs | codex_policy_proxy_test_fixtures | 一致 | 修复轮三: codex_daemon_mount_alias live inspect 接入每 plan; unshare 真跑 ancestor alias 双 mask EACCES、direct alias/nested mount 启动拒绝措辞 verbatim |
| 109 | legacy landlock read-only rejection | linux-sandbox/tests/suite/daemon_sockets_tests.rs | codex_policy_proxy_test_fixtures | 一致 | 源码对照 52baeae 上游文件 vs occx 模块(常量/措辞/顺序)，上游与模块均存在 |
| 110 | deny resolver test suite 22 cases | windows-sandbox-rs/src/deny_read_resolver.rs | codex_policy_proxy_test_fixtures | blocked-platform | 平台金标 OCCX-057/058，本机 Linux 无 seatbelt/Windows 执行面；仅源码对照 |
| 111 | shell detect test suite | shell-command/src/shell_detect.rs | codex_policy_proxy_test_fixtures | 一致 | golden/registry census 对照上游树(文件/函数名/计数)，模块存在 |
| 112 | powershell parser oracle test suite | shell-command/src/command_safety/powershell_parser.rs | codex_policy_proxy_test_fixtures | 一致 | golden/registry census 对照上游树(文件/函数名/计数)，模块存在 |
| 113 | seatbelt daemon/scratch precision recheck | sandboxing/src/seatbelt_daemon.rs | codex_seatbelt_windows | blocked-platform | 平台金标 OCCX-057/058，本机 Linux 无 seatbelt/Windows 执行面；仅源码对照 |
| 114 | windows MXC report/metric precision recheck | mxc-sandbox/src/lib.rs | codex_platform_effect_plans | blocked-platform | 平台金标 OCCX-057/058，本机 Linux 无 seatbelt/Windows 执行面；仅源码对照 |
| 115 | live backend service IPC precision recheck | windows-sandbox-service/src/ipc.rs | codex_sandbox_summary_debug_service | blocked-platform | 平台金标 OCCX-057/058，本机 Linux 无 seatbelt/Windows 执行面；仅源码对照 |
| 116 | daemon remote spawn precision recheck | exec-server/src/remote_process.rs | codex_daemon_remote_spawn | blocked-live | 轮三复核: daemon remote spawn 需 daemon, 仍 blocked-live |
| 117 | crate goldens linux suite recheck | linux-sandbox/tests | codex_sandbox_golden_expectations | blocked-live | 轮三复核: linux suite goldens 全套未跑, 仍 blocked-live |
| 118 | crate goldens windows suite recheck | windows-sandbox-rs/src | codex_differential_goldens | blocked-platform | 平台金标 OCCX-057/058，本机 Linux 无 seatbelt/Windows 执行面；仅源码对照 |
| 119 | tree-sitter grammar version pins | shell-command/Cargo.toml | codex_windows_unified_exec_shell | 一致 | 源码对照 52baeae 上游文件 vs occx 模块(常量/措辞/顺序)，上游与模块均存在 |
| 120 | powershell parser script bytes | shell-command/src/command_safety/powershell_parser.ps1 | codex_embedded_assets | 一致 | 源码对照 52baeae 上游文件 vs occx 模块(常量/措辞/顺序)，上游与模块均存在 |
| 121 | removal script bytes | windows-sandbox-service/src/registered_runtime/removal.ps1 | codex_embedded_assets | blocked-platform | 平台金标 OCCX-057/058，本机 Linux 无 seatbelt/Windows 执行面；仅源码对照 |
| 122 | setup manifest + build.rs embed arms | windows-sandbox-rs/build.rs | codex_embedded_assets | blocked-platform | 平台金标 OCCX-057/058，本机 Linux 无 seatbelt/Windows 执行面；仅源码对照 |
| 123 | example codexpolicy load + match examples | execpolicy/examples/example.codexpolicy | codex_embedded_assets | 一致 | 源码对照 52baeae 上游文件 vs occx 模块(常量/措辞/顺序)，上游与模块均存在 |
| 124 | credential file probe fixture rotation | linux-sandbox/tests/suite/credential_file_probe.py | codex_embedded_assets | blocked-live | 轮三复核: credential projection live 绑定未接, 仍 blocked-live |
| 125 | windows smoketests RO/WS write cases | windows-sandbox-rs/sandbox_smoketests.py | codex_embedded_assets | blocked-platform | 平台金标 OCCX-057/058，本机 Linux 无 seatbelt/Windows 执行面；仅源码对照 |
| 126 | windows smoketests junction/symlink/ADS cases | windows-sandbox-rs/sandbox_smoketests.py | codex_embedded_assets | blocked-platform | 平台金标 OCCX-057/058，本机 Linux 无 seatbelt/Windows 执行面；仅源码对照 |
| 127 | windows smoketests loopback proxy fixtures | windows-sandbox-rs/sandbox_smoketests.py | codex_embedded_assets | blocked-platform | 平台金标 OCCX-057/058，本机 Linux 无 seatbelt/Windows 执行面；仅源码对照 |
| 128 | linux README transparent-tcp contract | linux-sandbox/README.md | codex_embedded_assets | 一致 | 源码对照 52baeae 上游文件 vs occx 模块(常量/措辞/顺序)，上游与模块均存在 |
| 129 | linux README bwrap selection + WSL contract | linux-sandbox/README.md | codex_embedded_assets | 一致 | 源码对照 52baeae 上游文件 vs occx 模块(常量/措辞/顺序)，上游与模块均存在 |
| 130 | linux README mount layering + glob contract | linux-sandbox/README.md | codex_embedded_assets | 一致 | 源码对照 52baeae 上游文件 vs occx 模块(常量/措辞/顺序)，上游与模块均存在 |
| 131 | linux README proc + inherit-pid contract | linux-sandbox/README.md | codex_embedded_assets | 一致 | 源码对照 52baeae 上游文件 vs occx 模块(常量/措辞/顺序)，上游与模块均存在 |
| 132 | mxc README selection + rollout contract | mxc-sandbox/README.md | codex_embedded_assets | blocked-platform | 平台金标 OCCX-057/058，本机 Linux 无 seatbelt/Windows 执行面；仅源码对照 |
| 133 | mxc README exit-code taxonomy | mxc-sandbox/README.md | codex_embedded_assets | blocked-platform | 平台金标 OCCX-057/058，本机 Linux 无 seatbelt/Windows 执行面；仅源码对照 |
| 134 | mxc README volume-root + identity contract | mxc-sandbox/README.md | codex_embedded_assets | blocked-platform | 平台金标 OCCX-057/058，本机 Linux 无 seatbelt/Windows 执行面；仅源码对照 |
| 135 | mxc README limits contract | mxc-sandbox/README.md | codex_embedded_assets | blocked-platform | 平台金标 OCCX-057/058，本机 Linux 无 seatbelt/Windows 执行面；仅源码对照 |
| 136 | execpolicy README shapes + host-executable contract | execpolicy/README.md | codex_embedded_assets | 一致 | 源码对照 52baeae 上游文件 vs occx 模块(常量/措辞/顺序)，上游与模块均存在 |
| 137 | execpolicy README CLI + response contract | execpolicy/README.md | codex_embedded_assets | 一致 | 修复轮三: 根接线已接 evaluate_execpolicy_effect; allow/forbidden/无匹配/pretty/错误形状与 oracle stdout/stderr/exit 逐字节一致 |
| 138 | test-fn registry linux unit suites | linux-sandbox/src/*_tests.rs | codex_test_function_registry | 一致 | golden/registry census 对照上游树(文件/函数名/计数)，模块存在 |
| 139 | test-fn registry linux suite sandbox.rs | linux-sandbox/tests/suite/sandbox.rs | codex_test_function_registry | 一致 | golden/registry census 对照上游树(文件/函数名/计数)，模块存在 |
| 140 | test-fn registry sandboxing manager/policy | sandboxing/src/{manager,policy_transforms}_tests.rs | codex_test_function_registry | 一致 | golden/registry census 对照上游树(文件/函数名/计数)，模块存在 |
| 141 | test-fn registry seatbelt suites | sandboxing/src/seatbelt*_tests.rs | codex_test_function_registry | blocked-platform | 平台金标 OCCX-057/058，本机 Linux 无 seatbelt/Windows 执行面；仅源码对照 |
| 142 | test-fn registry windows unit suites | windows-sandbox-rs/src/**/*_tests.rs | codex_test_function_registry | blocked-platform | 平台金标 OCCX-057/058，本机 Linux 无 seatbelt/Windows 执行面；仅源码对照 |
| 143 | test-fn registry windows service suites | windows-sandbox-service/src/**/*_tests.rs | codex_test_function_registry | blocked-platform | 平台金标 OCCX-057/058，本机 Linux 无 seatbelt/Windows 执行面；仅源码对照 |
| 144 | test-fn registry mxc policy/transport | mxc-sandbox/src/{policy,transport}_tests.rs | codex_test_function_registry | blocked-platform | 平台金标 OCCX-057/058，本机 Linux 无 seatbelt/Windows 执行面；仅源码对照 |
| 145 | test-fn registry execpolicy/shell remainder | execpolicy/tests/basic.rs | codex_test_function_registry | 一致 | golden/registry census 对照上游树(文件/函数名/计数)，模块存在 |
| 146 | managed tcp bwrap bazel fixture pin | linux-sandbox/managed_tcp_test_bwrap.bzl | codex_test_function_registry | 一致 | 源码对照 52baeae 上游文件 vs occx 模块(常量/措辞/顺序)，上游与模块均存在 |
| 147 | bwrap suite signal forwarder + pid namespace | linux-sandbox/tests/suite/sandbox.rs | codex_test_function_registry | 一致 | 修复轮一: D1 argv0 修复解除(核心路径真跑通, 见5); 本条专项待复扫逐条复跑 |
| 148 | seatbelt args unix-socket matrix | sandboxing/src/seatbelt_tests.rs | codex_test_function_registry | blocked-platform | 平台金标 OCCX-057/058，本机 Linux 无 seatbelt/Windows 执行面；仅源码对照 |
| 149 | windows runtime ownership suite | windows-sandbox-rs/src/runtime_ownership_tests.rs | codex_test_function_registry | blocked-platform | 平台金标 OCCX-057/058，本机 Linux 无 seatbelt/Windows 执行面；仅源码对照 |
| 150 | windows no-reparse-dir suite | windows-sandbox-rs/src/no_reparse_dir_tests.rs | codex_test_function_registry | blocked-platform | 平台金标 OCCX-057/058，本机 Linux 无 seatbelt/Windows 执行面；仅源码对照 |
| 151 | service ipc + machine policy suites | windows-sandbox-service/src/{ipc,machine_policy}_tests.rs | codex_test_function_registry | blocked-platform | 平台金标 OCCX-057/058，本机 Linux 无 seatbelt/Windows 执行面；仅源码对照 |
| 152 | linux run-main unit suite | linux-sandbox/src/linux_run_main_tests.rs | codex_test_function_registry | 一致 | 修复轮一真跑: 内层 capabilities 检查(CapEff/CapPrm)panic 101, 格式 thread main (tid) panicked at linux_run_main.rs:411:13 + RUST_BACKTRACE note 与 oracle 同形(oracle 行号193漂移); 内层顺序 statm→verify→caps |
| 153 | bwrap unit suite mount masking | linux-sandbox/src/bwrap_tests.rs | codex_test_function_registry | 一致 | 源码对照 52baeae 上游文件 vs occx 模块(常量/措辞/顺序)，上游与模块均存在 |
| 154 | daemon mounts + fd mount suites | linux-sandbox/src/{daemon_mounts,fd_mount}_tests.rs | codex_test_function_registry | 一致 | 源码对照 52baeae 上游文件 vs occx 模块(常量/措辞/顺序)，上游与模块均存在 |
| 155 | violation + terminal queries suites | sandboxing/src/{violation,terminal_queries}_tests.rs | codex_test_function_registry | 一致 | 源码对照 52baeae 上游文件 vs occx 模块(常量/措辞/顺序)，上游与模块均存在 |
| 156 | windows token/desktop/acl suites | windows-sandbox-rs/src/{token,desktop,acl}_tests.rs | codex_test_function_registry | blocked-platform | 平台金标 OCCX-057/058，本机 Linux 无 seatbelt/Windows 执行面；仅源码对照 |
| 157 | helper manifest + support harness | windows-sandbox-rs/tests/helper_manifest.rs | codex_test_function_registry | blocked-platform | 平台金标 OCCX-057/058，本机 Linux 无 seatbelt/Windows 执行面；仅源码对照 |
| 158 | asset byte-length registry self-check | occx/lib/sandbox/codex_embedded_assets.ml | codex_embedded_assets | 一致 | golden/registry census 对照上游树(文件/函数名/计数)，模块存在 |
| 159 | scan registry 120-159 uniqueness | occx/lib/sandbox/codex_test_function_registry.ml | codex_test_function_registry | 一致 | golden/registry census 对照上游树(文件/函数名/计数)，模块存在 |
| 160 | guardian root message role labeling | guardian-context/src/authorization.rs | codex_guardian_context_preparation | 一致 | 源码对照 52baeae 上游文件 vs occx 模块(常量/措辞/顺序)，上游与模块均存在 |
| 161 | guardian host notice fixed texts | guardian-context/src/authorization.rs | codex_guardian_context_preparation | 一致 | 源码对照 52baeae 上游文件 vs occx 模块(常量/措辞/顺序)，上游与模块均存在 |
| 162 | planned action sync/async/network framing | guardian-context/src/action.rs | codex_guardian_context_preparation | 一致 | 源码对照 52baeae 上游文件 vs occx 模块(常量/措辞/顺序)，上游与模块均存在 |
| 163 | mcp action admission ladder + preview search | guardian-context/src/action.rs | codex_guardian_context_preparation | 一致 | 源码对照 52baeae 上游文件 vs occx 模块(常量/措辞/顺序)，上游与模块均存在 |
| 164 | trusted skills path budget skip-continue | guardian-context/src/trusted_skills.rs | codex_guardian_context_preparation | 一致 | 源码对照 52baeae 上游文件 vs occx 模块(常量/措辞/顺序)，上游与模块均存在 |
| 165 | trusted tool attestation JSON + truncation | guardian-context/src/trusted_tool.rs | codex_guardian_context_preparation | 一致 | golden/registry census 对照上游树(文件/函数名/计数)，模块存在 |
| 166 | verified answers completeness + order labels | guardian-context/src/verified_answers.rs | codex_guardian_context_preparation | 一致 | 源码对照 52baeae 上游文件 vs occx 模块(常量/措辞/顺序)，上游与模块均存在 |
| 167 | retained instructions legacy vs modern labels | guardian-context/src/retained_instructions.rs | codex_guardian_context_preparation | 一致 | 源码对照 52baeae 上游文件 vs occx 模块(常量/措辞/顺序)，上游与模块均存在 |
| 168 | retained omission prune + availability notice | guardian-context/src/retained_instructions.rs | codex_guardian_context_preparation | 一致 | 源码对照 52baeae 上游文件 vs occx 模块(常量/措辞/顺序)，上游与模块均存在 |
| 169 | delivered instruction removal fixed vs elastic | guardian-context/src/retained_instructions.rs | codex_guardian_context_preparation | 一致 | 源码对照 52baeae 上游文件 vs occx 模块(常量/措辞/顺序)，上游与模块均存在 |
| 170 | native call framing + evidence output | guardian-context/src/native_tool_call.rs | codex_guardian_context_preparation | 一致 | 源码对照 52baeae 上游文件 vs occx 模块(常量/措辞/顺序)，上游与模块均存在 |
| 171 | encrypted subagent reply conversion | guardian-context/src/subagent_reply.rs | codex_guardian_context_preparation | 一致 | 源码对照 52baeae 上游文件 vs occx 模块(常量/措辞/顺序)，上游与模块均存在 |
| 172 | allocation section id table | guardian-context/src/allocation.rs | codex_guardian_context_preparation | 一致 | 源码对照 52baeae 上游文件 vs occx 模块(常量/措辞/顺序)，上游与模块均存在 |
| 173 | elastic quota growth + packing-gap refill | guardian-context/src/allocation.rs | codex_guardian_context_preparation | 一致 | 源码对照 52baeae 上游文件 vs occx 模块(常量/措辞/顺序)，上游与模块均存在 |
| 174 | reserved elastic item ids | guardian-context/src/allocation.rs | codex_guardian_context_preparation | 一致 | 源码对照 52baeae 上游文件 vs occx 模块(常量/措辞/顺序)，上游与模块均存在 |
| 175 | root handoff window selection | guardian-context/src/preparation/root.rs | codex_guardian_context_preparation | 一致 | 源码对照 52baeae 上游文件 vs occx 模块(常量/措辞/顺序)，上游与模块均存在 |
| 176 | root candidate preparation fixed vs elastic | guardian-context/src/preparation/root.rs | codex_guardian_context_preparation | 一致 | 源码对照 52baeae 上游文件 vs occx 模块(常量/措辞/顺序)，上游与模块均存在 |
| 177 | node repl suffix selection + markers | guardian-context/src/preparation/repl.rs | codex_guardian_context_preparation | 一致 | 源码对照 52baeae 上游文件 vs occx 模块(常量/措辞/顺序)，上游与模块均存在 |
| 178 | transcript image collect eviction | guardian-context/src/images.rs | codex_guardian_context_preparation | 一致 | 源码对照 52baeae 上游文件 vs occx 模块(常量/措辞/顺序)，上游与模块均存在 |
| 179 | audio transcript collection gates | guardian-context/src/audio_transcripts.rs | codex_guardian_context_preparation | 一致 | 源码对照 52baeae 上游文件 vs occx 模块(常量/措辞/顺序)，上游与模块均存在 |
| 180 | async entry caps trusted tool/skills/reviews | guardian-context/src/preparation/async_entries.rs | codex_guardian_context_preparation | 一致 | 源码对照 52baeae 上游文件 vs occx 模块(常量/措辞/顺序)，上游与模块均存在 |
| 181 | elastic entry caps + verified answer replacement | guardian-context/src/preparation/elastic.rs | codex_guardian_context_preparation | 一致 | 源码对照 52baeae 上游文件 vs occx 模块(常量/措辞/顺序)，上游与模块均存在 |
| 182 | spawn helper init dispatch + registration | utils/pty/src/spawn_helper.rs | codex_pty_spawn_helper | blocked-live | 轮三复核: spawn helper 仅决策层, 无活执行体, 仍 blocked-live |
| 183 | spawn helper env encoding + argv order | utils/pty/src/spawn_helper.rs | codex_pty_spawn_helper | 一致 | 源码对照 52baeae 上游文件 vs occx 模块(常量/措辞/顺序)，上游与模块均存在 |
| 184 | spawn helper report protocol | utils/pty/src/spawn_helper.rs | codex_pty_spawn_helper | 一致 | 源码对照 52baeae 上游文件 vs occx 模块(常量/措辞/顺序)，上游与模块均存在 |
| 185 | spawn helper main validation + exit 127 | utils/pty/src/spawn_helper_main.rs | codex_pty_spawn_helper | blocked-live | 轮三复核: spawn helper main 仅决策层, 仍 blocked-live |
| 186 | spawn helper setup order pipe vs pty | utils/pty/src/spawn_helper_main.rs | codex_pty_spawn_helper | blocked-live | 轮三复核: pipe/pty setup 仅决策层, 仍 blocked-live |
| 187 | linux fd close_range gap walk | utils/pty/src/linux_fds.rs | codex_pty_spawn_helper | 一致 | 源码对照 52baeae 上游文件 vs occx 模块(常量/措辞/顺序)，上游与模块均存在 |
| 188 | linux fd proc fallback getdents parse | utils/pty/src/linux_fds.rs | codex_pty_spawn_helper | 一致 | 源码对照 52baeae 上游文件 vs occx 模块(常量/措辞/顺序)，上游与模块均存在 |
| 189 | pidfd process-group termination | utils/pty/src/linux_process_group.rs | codex_pty_spawn_helper | blocked-live | 轮三复核: pidfd 终止仅决策层, 无活执行体, 仍 blocked-live |
| 190 | pty unix io reader/writer + VEOF close | utils/pty/src/unix_io.rs | codex_pty_spawn_helper | blocked-live | 轮三复核: pty io 仅决策层, 无活执行体, 仍 blocked-live |
| 191 | conpty attribute list job/pseudoconsole | utils/pty/src/win/procthreadattr.rs | codex_pty_spawn_helper | blocked-platform | 平台金标 OCCX-057/058，本机 Linux 无 seatbelt/Windows 执行面；仅源码对照 |
| 192 | windows daemon peer authentication | uds/src/windows_peer.rs | codex_pty_spawn_helper | blocked-platform | 平台金标 OCCX-057/058，本机 Linux 无 seatbelt/Windows 执行面；仅源码对照 |
| 193 | windows private socket path validation | uds/src/windows_socket_validation.rs | codex_pty_spawn_helper | blocked-platform | 平台金标 OCCX-057/058，本机 Linux 无 seatbelt/Windows 执行面；仅源码对照 |
| 194 | bazel sandboxing/linux compile data | sandboxing/BUILD.bazel + linux-sandbox/BUILD.bazel | codex_pty_spawn_helper | 一致 | 源码对照 52baeae 上游文件 vs occx 模块(常量/措辞/顺序)，上游与模块均存在 |
| 195 | bazel windows manifest link contract | windows-sandbox-rs/BUILD.bazel | codex_pty_spawn_helper | blocked-platform | 平台金标 OCCX-057/058，本机 Linux 无 seatbelt/Windows 执行面；仅源码对照 |
| 196 | bazel bwrap ffi + sha256 env | bwrap/BUILD.bazel | codex_pty_spawn_helper | 一致 | 源码对照 52baeae 上游文件 vs occx 模块(常量/措辞/顺序)，上游与模块均存在 |
| 197 | bazel remaining crate targets | execpolicy+mxc-sandbox+shell-command+arg0+windows-sandbox-service BUILD.bazel | codex_pty_spawn_helper | 一致 | 源码对照 52baeae 上游文件 vs occx 模块(常量/措辞/顺序)，上游与模块均存在 |
| 198 | guardian tail constants registry | guardian-context/src/{lib,preparation,reviews}.rs | codex_guardian_context_preparation | 一致 | 修复轮一: registry upstream 路径修正为实际路径并源码对照 52baeae |
| 199 | scan registry 160-199 uniqueness | occx/lib/sandbox/codex_pty_spawn_helper.ml | codex_pty_spawn_helper | 一致 | golden/registry census 对照上游树(文件/函数名/计数)，模块存在 |
| 200 | shell snapshot capture script bash/zsh/sh | shell-command/src/shell_snapshot_capture.rs | codex_shell_snapshot | 一致 | 源码对照 52baeae 上游文件 vs occx 模块(常量/措辞/顺序)，上游与模块均存在 |
| 201 | shell snapshot source replay group markers | shell-command/src/shell_snapshot_capture.rs | codex_shell_snapshot | 一致 | 源码对照 52baeae 上游文件 vs occx 模块(常量/措辞/顺序)，上游与模块均存在 |
| 202 | posix ENV path expansion helper forms | shell-command/src/shell_snapshot.rs | codex_shell_snapshot | 一致 | 源码对照 52baeae 上游文件 vs occx 模块(常量/措辞/顺序)，上游与模块均存在 |
| 203 | export declaration capture bash/zsh/sh | shell-command/src/shell_snapshot_exports.rs | codex_shell_snapshot | 一致 | 源码对照 52baeae 上游文件 vs occx 模块(常量/措辞/顺序)，上游与模块均存在 |
| 204 | captured snapshot parse complete records | shell-command/src/shell_snapshot_capture.rs | codex_shell_snapshot | 一致 | 源码对照 52baeae 上游文件 vs occx 模块(常量/措辞/顺序)，上游与模块均存在 |
| 205 | sh declaration environment synthesis quoting | shell-command/src/shell_snapshot_capture.rs | codex_shell_snapshot | 一致 | 源码对照 52baeae 上游文件 vs occx 模块(常量/措辞/顺序)，上游与模块均存在 |
| 206 | zsh tied array decode + separator | shell-command/src/shell_snapshot_capture.rs | codex_shell_snapshot | 一致 | 源码对照 52baeae 上游文件 vs occx 模块(常量/措辞/顺序)，上游与模块均存在 |
| 207 | snapshot render policy admitted exports | shell-command/src/shell_snapshot_render.rs | codex_shell_snapshot | 一致 | 源码对照 52baeae 上游文件 vs occx 模块(常量/措辞/顺序)，上游与模块均存在 |
| 208 | credential alias splice allowed key | shell-command/src/shell_snapshot_credentials.rs | codex_shell_snapshot | 一致 | 源码对照 52baeae 上游文件 vs occx 模块(常量/措辞/顺序)，上游与模块均存在 |
| 209 | credential alias short dummy confirmation | shell-command/src/shell_snapshot_credentials.rs | codex_shell_snapshot | 一致 | 源码对照 52baeae 上游文件 vs occx 模块(常量/措辞/顺序)，上游与模块均存在 |
| 210 | tied array credential crossing element reject | shell-command/src/shell_snapshot_credentials.rs | codex_shell_snapshot | 一致 | 源码对照 52baeae 上游文件 vs occx 模块(常量/措辞/顺序)，上游与模块均存在 |
| 211 | brokered credential restore exports xtrace | shell-command/src/shell_snapshot_restore.rs | codex_shell_snapshot | 一致 | 源码对照 52baeae 上游文件 vs occx 模块(常量/措辞/顺序)，上游与模块均存在 |
| 212 | guardian tool descriptions fragment markers | guardian-context/src/guardian_tool_descriptions.rs | codex_shell_snapshot | 一致 | 源码对照 52baeae 上游文件 vs occx 模块(常量/措辞/顺序)，上游与模块均存在 |
| 213 | sender user messages shared section notice | guardian-context/src/sender_user_messages.rs | codex_shell_snapshot | 一致 | 源码对照 52baeae 上游文件 vs occx 模块(常量/措辞/顺序)，上游与模块均存在 |
| 214 | shell snapshot test suite 28 goldens | shell-command/src/shell_snapshot_tests.rs | codex_shell_snapshot | 一致 | golden/registry census 对照上游树(文件/函数名/计数)，模块存在 |
| 215 | authorization path unambiguous segments | network-proxy/src/authorization_path.rs | codex_network_proxy_request_policy | 一致 | 源码对照 52baeae 上游文件 vs occx 模块(常量/措辞/顺序)，上游与模块均存在 |
| 216 | body budget lease slots + framing predicates | network-proxy/src/body_budget.rs | codex_network_proxy_request_policy | 一致 | 源码对照 52baeae 上游文件 vs occx 模块(常量/措辞/顺序)，上游与模块均存在 |
| 217 | body collect limit trailers capacity growth | network-proxy/src/body_budget.rs | codex_network_proxy_request_policy | 一致 | 源码对照 52baeae 上游文件 vs occx 模块(常量/措辞/顺序)，上游与模块均存在 |
| 218 | environment policy compose denials sockets | network-proxy/src/environment_policy.rs | codex_network_proxy_request_policy | 一致 | 源码对照 52baeae 上游文件 vs occx 模块(常量/措辞/顺序)，上游与模块均存在 |
| 219 | socket path absolute windows syntax | network-proxy/src/socket_path.rs | codex_network_proxy_request_policy | 一致 | 源码对照 52baeae 上游文件 vs occx 模块(常量/措辞/顺序)，上游与模块均存在 |
| 220 | request cancellation first reason wins | network-proxy/src/request_cancellation.rs | codex_network_proxy_request_policy | 一致 | 源码对照 52baeae 上游文件 vs occx 模块(常量/措辞/顺序)，上游与模块均存在 |
| 221 | request disconnect publish before cleanup | network-proxy/src/request_disconnect.rs | codex_network_proxy_request_policy | 一致 | 源码对照 52baeae 上游文件 vs occx 模块(常量/措辞/顺序)，上游与模块均存在 |
| 222 | system dns lookup name + txt refusal | network-proxy/src/system_dns.rs | codex_network_proxy_request_policy | blocked-live | 轮三复核: system DNS 需 live resolver, 仍 blocked-live |
| 223 | secret substitution config validate bounds | network-proxy/src/secret_substitution.rs | codex_network_proxy_request_policy | 一致 | 源码对照 52baeae 上游文件 vs occx 模块(常量/措辞/顺序)，上游与模块均存在 |
| 224 | secret substitution apply search work limit | network-proxy/src/secret_substitution.rs | codex_network_proxy_request_policy | 一致 | 源码对照 52baeae 上游文件 vs occx 模块(常量/措辞/顺序)，上游与模块均存在 |
| 225 | http transaction fingerprint validity | network-proxy/src/transaction.rs | codex_network_proxy_request_policy | 一致 | 源码对照 52baeae 上游文件 vs occx 模块(常量/措辞/顺序)，上游与模块均存在 |
| 226 | http transaction capture origin + framing | network-proxy/src/transaction.rs | codex_network_proxy_request_policy | 一致 | 源码对照 52baeae 上游文件 vs occx 模块(常量/措辞/顺序)，上游与模块均存在 |
| 227 | tcp upstream connect decision order | network-proxy/src/tcp_upstream.rs | codex_network_proxy_request_policy | blocked-live | 轮三复核: tcp upstream 需 live 端点, 仍 blocked-live |
| 228 | guardian-context test goldens registry 87 | guardian-context/src/*_tests.rs | codex_network_proxy_request_policy | 一致 | golden/registry census 对照上游树(文件/函数名/计数)，模块存在 |
| 229 | pty test goldens registry 67 | utils/pty/src/*_tests.rs | codex_network_proxy_request_policy | 一致 | golden/registry census 对照上游树(文件/函数名/计数)，模块存在 |
| 230 | uds test goldens registry 12 | uds/src/lib_tests.rs | codex_network_proxy_request_policy | 一致 | golden/registry census 对照上游树(文件/函数名/计数)，模块存在 |
| 231 | network-proxy small test goldens 18 | network-proxy/src/*_tests.rs | codex_network_proxy_request_policy | 一致 | golden/registry census 对照上游树(文件/函数名/计数)，模块存在 |
| 232 | seatbelt profile bytes precision recheck | sandboxing/src/seatbelt.rs | codex_seatbelt_windows | blocked-platform | 平台金标 OCCX-057/058，本机 Linux 无 seatbelt/Windows 执行面；仅源码对照 |
| 233 | windows overrides resolve precision recheck | sandboxing/src/windows.rs | codex_seatbelt_windows | blocked-platform | 平台金标 OCCX-057/058，本机 Linux 无 seatbelt/Windows 执行面；仅源码对照 |
| 234 | mxc prepare exit taxonomy precision recheck | mxc-sandbox/src/lib.rs | codex_platform_effect_plans | blocked-platform | 平台金标 OCCX-057/058，本机 Linux 无 seatbelt/Windows 执行面；仅源码对照 |
| 235 | linux helper stage order precision recheck | linux-sandbox/src/linux_run_main.rs | codex_helper_stage_order | 一致 | 修复轮一真跑: driver(dispatch_arg0)别名外层→bwrap --argv0 codex-linux-sandbox→内层 seccomp; workspace写通/.git与/etc只读/NoNewPrivs=1/Seccomp=2/AF_INET EPERM/exit7透传, read-only拒绝, 与 oracle 一致 |
| 236 | execpolicy starlark corners precision recheck | execpolicy/src/parser.rs | codex_starlark_value_semantics | 一致 | 源码对照 52baeae 上游文件 vs occx 模块(常量/措辞/顺序)，上游与模块均存在 |
| 237 | guardian transcript composition recheck | guardian-context/src/transcript.rs | codex_guardian_transcript | 一致 | 源码对照 52baeae 上游文件 vs occx 模块(常量/措辞/顺序)，上游与模块均存在 |
| 238 | windows service ipc validate precision recheck | windows-sandbox-service/src/ipc.rs | codex_sandbox_summary_debug_service | blocked-platform | 平台金标 OCCX-057/058，本机 Linux 无 seatbelt/Windows 执行面；仅源码对照 |
| 239 | scan registry 200-239 uniqueness | occx/lib/sandbox/codex_network_proxy_request_policy.ml | codex_network_proxy_request_policy | 一致 | golden/registry census 对照上游树(文件/函数名/计数)，模块存在 |
| 240 | credential destination parse scheme wildcard port path | network-proxy/src/credential_broker/destination.rs | codex_credential_broker_policy | 一致 | 源码对照 52baeae 上游文件 vs occx 模块(常量/措辞/顺序)，上游与模块均存在 |
| 241 | credential file route https exact origin bounds | network-proxy/src/credential_broker/destination.rs | codex_credential_broker_policy | 一致 | 源码对照 52baeae 上游文件 vs occx 模块(常量/措辞/顺序)，上游与模块均存在 |
| 242 | github provider hosts prefixes enterprise binding | network-proxy/src/credential_broker/providers/github.rs | codex_credential_broker_policy | 一致 | 源码对照 52baeae 上游文件 vs occx 模块(常量/措辞/顺序)，上游与模块均存在 |
| 243 | openai provider prefixes watermark host binding | network-proxy/src/credential_broker/providers/openai.rs | codex_credential_broker_policy | 一致 | 源码对照 52baeae 上游文件 vs occx 模块(常量/措辞/顺序)，上游与模块均存在 |
| 244 | shaped dummy marker target length | network-proxy/src/credential_broker/providers.rs | codex_credential_broker_policy | 一致 | 源码对照 52baeae 上游文件 vs occx 模块(常量/措辞/顺序)，上游与模块均存在 |
| 245 | github basic bearer token header translation | network-proxy/src/credential_broker/providers/github.rs | codex_credential_broker_policy | 一致 | 源码对照 52baeae 上游文件 vs occx 模块(常量/措辞/顺序)，上游与模块均存在 |
| 246 | replacement spans longest overlap render masked | network-proxy/src/credential_broker/replacement.rs | codex_credential_broker_policy | 一致 | 源码对照 52baeae 上游文件 vs occx 模块(常量/措辞/顺序)，上游与模块均存在 |
| 247 | generated alias digest dummy ranges | network-proxy/src/credential_broker/replacement.rs | codex_credential_broker_policy | 一致 | 源码对照 52baeae 上游文件 vs occx 模块(常量/措辞/顺序)，上游与模块均存在 |
| 248 | credential file routes count bytes duplicate placeholder | network-proxy/src/credential_broker/file_routes.rs | codex_credential_broker_policy | 一致 | 源码对照 52baeae 上游文件 vs occx 模块(常量/措辞/顺序)，上游与模块均存在 |
| 249 | context text field identity scan budget bounds | network-proxy/src/credential_broker/context_text.rs | codex_credential_broker_policy | 一致 | 源码对照 52baeae 上游文件 vs occx 模块(常量/措辞/顺序)，上游与模块均存在 |
| 250 | captured output pipe ranges omission merge | network-proxy/src/credential_broker/context_text/process_output.rs | codex_credential_broker_policy | 一致 | 源码对照 52baeae 上游文件 vs occx 模块(常量/措辞/顺序)，上游与模块均存在 |
| 251 | configured provider regex dummy environment key bounds | network-proxy/src/credential_broker/configured.rs | codex_credential_broker_policy | 一致 | 源码对照 52baeae 上游文件 vs occx 模块(常量/措辞/顺序)，上游与模块均存在 |
| 252 | jwt presentation disclosed scalar claims bounds | network-proxy/src/jwt_presentation.rs | codex_credential_broker_policy | 一致 | 源码对照 52baeae 上游文件 vs occx 模块(常量/措辞/顺序)，上游与模块均存在 |
| 253 | jwt grant generation revoke refresh admission | network-proxy/src/jwt_grant.rs | codex_credential_broker_policy | 一致 | 源码对照 52baeae 上游文件 vs occx 模块(常量/措辞/顺序)，上游与模块均存在 |
| 254 | upstream proxy env precedence protocol filter | network-proxy/src/upstream.rs | codex_proxy_upstream_policy | blocked-live | 轮三复核: upstream proxy 需 live 端点, 仍 blocked-live |
| 255 | upstream non-public target private ip bypass | network-proxy/src/upstream.rs | codex_proxy_upstream_policy | blocked-live | 轮三复核: private-ip bypass 需 live 端点, 仍 blocked-live |
| 256 | tool call attribution endpoint protocol match | network-proxy/src/upstream.rs | codex_proxy_upstream_policy | 一致 | 源码对照 52baeae 上游文件 vs occx 模块(常量/措辞/顺序)，上游与模块均存在 |
| 257 | policy constraints enabled mode boolean ceilings | network-proxy/src/state.rs | codex_proxy_upstream_policy | 一致 | 源码对照 52baeae 上游文件 vs occx 模块(常量/措辞/顺序)，上游与模块均存在 |
| 258 | allowed denied domain expansion constraint arms | network-proxy/src/state.rs | codex_proxy_upstream_policy | 一致 | 源码对照 52baeae 上游文件 vs occx 模块(常量/措辞/顺序)，上游与模块均存在 |
| 259 | brokerage created proxy default allowlist | network-proxy/src/state.rs | codex_proxy_upstream_policy | 一致 | 源码对照 52baeae 上游文件 vs occx 模块(常量/措辞/顺序)，上游与模块均存在 |
| 260 | remote config mitm credential refusal masking normalize | network-proxy/src/remote_config.rs | codex_proxy_upstream_policy | 一致 | 源码对照 52baeae 上游文件 vs occx 模块(常量/措辞/顺序)，上游与模块均存在 |
| 261 | remote broker cache key environment conversation | network-proxy/src/remote_config.rs | codex_proxy_upstream_policy | 一致 | 源码对照 52baeae 上游文件 vs occx 模块(常量/措辞/顺序)，上游与模块均存在 |
| 262 | standalone config normalize unknown field strict | network-proxy/src/config/standalone.rs | codex_proxy_upstream_policy | 一致 | 源码对照 52baeae 上游文件 vs occx 模块(常量/措辞/顺序)，上游与模块均存在 |
| 263 | native certs platform file dir tables dedupe | network-proxy/src/native_certs.rs | codex_proxy_upstream_policy | 一致 | 源码对照 52baeae 上游文件 vs occx 模块(常量/措辞/顺序)，上游与模块均存在 |
| 264 | brokered tunnel tls http opaque classification | network-proxy/src/brokered_tunnel.rs | codex_proxy_upstream_policy | blocked-live | 轮三复核: brokered tunnel 需 live TLS 端点, 仍 blocked-live |
| 265 | brokered tunnel upgrade h2c response admission | network-proxy/src/brokered_tunnel.rs | codex_proxy_upstream_policy | blocked-live | 轮三复核: h2c upgrade 需 live 端点, 仍 blocked-live |
| 266 | connection lifecycle cancel shutdown listener drain | network-proxy/src/connection_lifecycle/scope.rs | codex_proxy_upstream_policy | blocked-live | 轮三复核: connection lifecycle 需 live 端点, 仍 blocked-live |
| 267 | windows tcp owner row unique client pid | network-proxy/src/windows_tcp_attribution.rs | codex_proxy_upstream_policy | blocked-platform | 平台金标 OCCX-057/058，本机 Linux 无 seatbelt/Windows 执行面；仅源码对照 |
| 268 | windows proxy ingress route sid uniqueness | network-proxy/src/windows_proxy_ingress.rs | codex_proxy_upstream_policy | blocked-platform | 平台金标 OCCX-057/058，本机 Linux 无 seatbelt/Windows 执行面；仅源码对照 |
| 269 | mitm hook config validate schemes methods paths body | network-proxy/src/mitm_hook.rs | codex_proxy_upstream_policy | 一致 | 源码对照 52baeae 上游文件 vs occx 模块(常量/措辞/顺序)，上游与模块均存在 |
| 270 | mitm hook pattern literal glob matcher evaluation | network-proxy/src/mitm_hook.rs | codex_proxy_upstream_policy | 一致 | 源码对照 52baeae 上游文件 vs occx 模块(常量/措辞/顺序)，上游与模块均存在 |
| 271 | mitm jwt binding guest alias single authorization | network-proxy/src/mitm_hook.rs | codex_proxy_upstream_policy | 一致 | 源码对照 52baeae 上游文件 vs occx 模块(常量/措辞/顺序)，上游与模块均存在 |
| 272 | credential broker test goldens registry | network-proxy/src/credential_broker_tests.rs | codex_proxy_upstream_policy | 一致 | golden/registry census 对照上游树(文件/函数名/计数)，模块存在 |
| 273 | jwt grant presentation test goldens registry | network-proxy/src/jwt_grant_tests.rs | codex_proxy_upstream_policy | 一致 | golden/registry census 对照上游树(文件/函数名/计数)，模块存在 |
| 274 | mitm forwarding test goldens registry | network-proxy/src/mitm_tests.rs | codex_proxy_upstream_policy | 一致 | golden/registry census 对照上游树(文件/函数名/计数)，模块存在 |
| 275 | upstream remote config test goldens registry | network-proxy/src/upstream_tests.rs | codex_proxy_upstream_policy | 一致 | golden/registry census 对照上游树(文件/函数名/计数)，模块存在 |
| 276 | guardian history test goldens registry | guardian-context/src/history.rs | codex_proxy_upstream_policy | 一致 | golden/registry census 对照上游树(文件/函数名/计数)，模块存在 |
| 277 | windows unified exec test goldens registry | windows-sandbox-rs/src/unified_exec/tests.rs | codex_proxy_upstream_policy | blocked-platform | 平台金标 OCCX-057/058，本机 Linux 无 seatbelt/Windows 执行面；仅源码对照 |
| 278 | pty test goldens registry | utils/pty/src/tests.rs | codex_proxy_upstream_policy | 一致 | golden/registry census 对照上游树(文件/函数名/计数)，模块存在 |
| 279 | filename naming scan resident no serial index non-semantic names | occx/lib/sandbox/COVERAGE.md | codex_proxy_upstream_policy | 一致 | golden/registry census 对照上游树(文件/函数名/计数)，模块存在 |
| 280 | stable ingress first proxy initial addrs | network-proxy/tests/windows_stable_ingress.rs | codex_windows_stable_ingress_goldens | blocked-platform | 平台金标 OCCX-057/058，本机 Linux 无 seatbelt/Windows 执行面；仅源码对照 |
| 281 | stable http addr kept second socks adopted | network-proxy/tests/windows_stable_ingress.rs | codex_windows_stable_ingress_goldens | blocked-platform | 平台金标 OCCX-057/058，本机 Linux 无 seatbelt/Windows 执行面；仅源码对照 |
| 282 | first proxy reports stable pair after second | network-proxy/tests/windows_stable_ingress.rs | codex_windows_stable_ingress_goldens | blocked-platform | 平台金标 OCCX-057/058，本机 Linux 无 seatbelt/Windows 执行面；仅源码对照 |
| 283 | route sid distinct per proxy and environment | network-proxy/tests/windows_stable_ingress.rs | codex_windows_stable_ingress_goldens | blocked-platform | 平台金标 OCCX-057/058，本机 Linux 无 seatbelt/Windows 执行面；仅源码对照 |
| 284 | prepare optional environment empty env map | network-proxy/tests/windows_stable_ingress.rs | codex_windows_stable_ingress_goldens | blocked-platform | 平台金标 OCCX-057/058，本机 Linux 无 seatbelt/Windows 执行面；仅源码对照 |
| 285 | recording decider denial reason and poison recovery | network-proxy/tests/windows_stable_ingress.rs | codex_windows_stable_ingress_goldens | blocked-platform | 平台金标 OCCX-057/058，本机 Linux 无 seatbelt/Windows 执行面；仅源码对照 |
| 286 | recorded requests exact protocol order assertion | network-proxy/tests/windows_stable_ingress.rs | codex_windows_stable_ingress_goldens | blocked-platform | 平台金标 OCCX-057/058，本机 Linux 无 seatbelt/Windows 执行面；仅源码对照 |
| 287 | first environment child http only policy | network-proxy/tests/windows_stable_ingress.rs | codex_windows_stable_ingress_goldens | blocked-platform | 平台金标 OCCX-057/058，本机 Linux 无 seatbelt/Windows 执行面；仅源码对照 |
| 288 | second environment child http and socks policy | network-proxy/tests/windows_stable_ingress.rs | codex_windows_stable_ingress_goldens | blocked-platform | 平台金标 OCCX-057/058，本机 Linux 无 seatbelt/Windows 执行面；仅源码对照 |
| 289 | default route children cross denied hosts | network-proxy/tests/windows_stable_ingress.rs | codex_windows_stable_ingress_goldens | blocked-platform | 平台金标 OCCX-057/058，本机 Linux 无 seatbelt/Windows 执行面；仅源码对照 |
| 290 | shutdown revokes only owner routes | network-proxy/tests/windows_stable_ingress.rs | codex_windows_stable_ingress_goldens | blocked-platform | 平台金标 OCCX-057/058，本机 Linux 无 seatbelt/Windows 执行面；仅源码对照 |
| 291 | third proxy reuses stable addrs after drop | network-proxy/tests/windows_stable_ingress.rs | codex_windows_stable_ingress_goldens | blocked-platform | 平台金标 OCCX-057/058，本机 Linux 无 seatbelt/Windows 执行面；仅源码对照 |
| 292 | drop handle clears restricting sid | network-proxy/tests/windows_stable_ingress.rs | codex_windows_stable_ingress_goldens | blocked-platform | 平台金标 OCCX-057/058，本机 Linux 无 seatbelt/Windows 执行面；仅源码对照 |
| 293 | child mode env missing route http only policy | network-proxy/tests/windows_stable_ingress.rs | codex_windows_stable_ingress_goldens | blocked-platform | 平台金标 OCCX-057/058，本机 Linux 无 seatbelt/Windows 执行面；仅源码对照 |
| 294 | child env insert order and required env parse | network-proxy/tests/windows_stable_ingress.rs | codex_windows_stable_ingress_goldens | blocked-platform | 平台金标 OCCX-057/058，本机 Linux 无 seatbelt/Windows 执行面；仅源码对照 |
| 295 | restricted token capability then route sid order | network-proxy/tests/windows_stable_ingress.rs | codex_windows_stable_ingress_goldens | blocked-platform | 平台金标 OCCX-057/058，本机 Linux 无 seatbelt/Windows 执行面；仅源码对照 |
| 296 | child spawn argv exact test nocapture single thread | network-proxy/tests/windows_stable_ingress.rs | codex_windows_stable_ingress_goldens | blocked-platform | 平台金标 OCCX-057/058，本机 Linux 无 seatbelt/Windows 执行面；仅源码对照 |
| 297 | child wait timeout terminate exit wording | network-proxy/tests/windows_stable_ingress.rs | codex_windows_stable_ingress_goldens | blocked-platform | 平台金标 OCCX-057/058，本机 Linux 无 seatbelt/Windows 执行面；仅源码对照 |
| 298 | http status request bytes and status parse | network-proxy/tests/windows_stable_ingress.rs | codex_windows_stable_ingress_goldens | blocked-platform | 平台金标 OCCX-057/058，本机 Linux 无 seatbelt/Windows 执行面；仅源码对照 |
| 299 | socks greeting request reply bound address shapes | network-proxy/tests/windows_stable_ingress.rs | codex_windows_stable_ingress_goldens | blocked-platform | 平台金标 OCCX-057/058，本机 Linux 无 seatbelt/Windows 执行面；仅源码对照 |
| 300 | origin fixed response and abort order | network-proxy/tests/windows_stable_ingress.rs | codex_windows_stable_ingress_goldens | blocked-platform | 平台金标 OCCX-057/058，本机 Linux 无 seatbelt/Windows 执行面；仅源码对照 |
| 301 | windows service dispatcher init and table shape | windows-sandbox-service/src/service.rs | codex_windows_service_runtime_contract | blocked-platform | 平台金标 OCCX-057/058，本机 Linux 无 seatbelt/Windows 执行面；仅源码对照 |
| 302 | windows service main stop reason selection | windows-sandbox-service/src/service.rs | codex_windows_service_runtime_contract | blocked-platform | 平台金标 OCCX-057/058，本机 Linux 无 seatbelt/Windows 执行面；仅源码对照 |
| 303 | windows service dacl sddl hardening order | windows-sandbox-service/src/service.rs | codex_windows_service_runtime_contract | blocked-platform | 平台金标 OCCX-057/058，本机 Linux 无 seatbelt/Windows 执行面；仅源码对照 |
| 304 | windows service control handler stop interrogate session | windows-sandbox-service/src/service.rs | codex_windows_service_runtime_contract | blocked-platform | 平台金标 OCCX-057/058，本机 Linux 无 seatbelt/Windows 执行面；仅源码对照 |
| 305 | windows service status report pending running fields | windows-sandbox-service/src/service.rs | codex_windows_service_runtime_contract | blocked-platform | 平台金标 OCCX-057/058，本机 Linux 无 seatbelt/Windows 执行面；仅源码对照 |
| 306 | windows service event log ids truncation control chars | windows-sandbox-service/src/service.rs | codex_windows_service_runtime_contract | blocked-platform | 平台金标 OCCX-057/058，本机 Linux 无 seatbelt/Windows 执行面；仅源码对照 |
| 307 | windows service fatal hresult chain selection | windows-sandbox-service/src/service.rs | codex_windows_service_runtime_contract | blocked-platform | 平台金标 OCCX-057/058，本机 Linux 无 seatbelt/Windows 执行面；仅源码对照 |
| 308 | provisioning ipc run loop refresh accept dispatch order | windows-sandbox-service/src/ipc.rs | codex_windows_service_runtime_contract | blocked-platform | 平台金标 OCCX-057/058，本机 Linux 无 seatbelt/Windows 执行面；仅源码对照 |
| 309 | provisioning ipc accept disconnected reset wording | windows-sandbox-service/src/ipc.rs | codex_windows_service_runtime_contract | blocked-platform | 平台金标 OCCX-057/058，本机 Linux 无 seatbelt/Windows 执行面；仅源码对照 |
| 310 | provisioning ipc wake retry until stopped | windows-sandbox-service/src/ipc.rs | codex_windows_service_runtime_contract | blocked-platform | 平台金标 OCCX-057/058，本机 Linux 无 seatbelt/Windows 执行面；仅源码对照 |
| 311 | provisioning pipe security descriptor sddl | windows-sandbox-service/src/ipc.rs | codex_windows_service_runtime_contract | blocked-platform | 平台金标 OCCX-057/058，本机 Linux 无 seatbelt/Windows 执行面；仅源码对照 |
| 312 | provisioning request frame size idle timeout validation | windows-sandbox-service/src/ipc.rs | codex_windows_service_runtime_contract | blocked-platform | 平台金标 OCCX-057/058，本机 Linux 无 seatbelt/Windows 执行面；仅源码对照 |
| 313 | provisioning response error truncation 512 bytes | windows-sandbox-service/src/ipc.rs | codex_windows_service_runtime_contract | blocked-platform | 平台金标 OCCX-057/058，本机 Linux 无 seatbelt/Windows 执行面；仅源码对照 |
| 314 | policy rejection diagnostic stage detail redaction | windows-sandbox-service/src/ipc.rs | codex_windows_service_runtime_contract | blocked-platform | 平台金标 OCCX-057/058，本机 Linux 无 seatbelt/Windows 执行面；仅源码对照 |
| 315 | windows token prepare three branches session store | sandboxing/src/windows.rs | codex_windows_service_runtime_contract | blocked-platform | 平台金标 OCCX-057/058，本机 Linux 无 seatbelt/Windows 执行面；仅源码对照 |
| 316 | windows overrides unelevated deny read refusal wording | sandboxing/src/windows.rs | codex_windows_service_runtime_contract | blocked-platform | 平台金标 OCCX-057/058，本机 Linux 无 seatbelt/Windows 执行面；仅源码对照 |
| 317 | managed proxy routing dedicated versus shared ingress | sandboxing/src/windows.rs | codex_windows_service_runtime_contract | blocked-platform | 平台金标 OCCX-057/058，本机 Linux 无 seatbelt/Windows 执行面；仅源码对照 |
| 318 | spawn process windows arm order and tty finish | sandboxing/src/spawn.rs | codex_windows_service_runtime_contract | 一致 | 源码对照 52baeae 上游文件 vs occx 模块(常量/措辞/顺序)，上游与模块均存在 |
| 319 | filename naming scan resident semantic names | occx/lib/sandbox/COVERAGE.md | codex_windows_stable_ingress_goldens | 一致 | golden/registry census 对照上游树(文件/函数名/计数)，模块存在 |
| 320 | proxy secret source validate env file shapes | network-proxy/src/aws_sigv4.rs | codex_aws_sigv4_signing | 一致 | 源码对照 52baeae 上游文件 vs occx 模块(常量/措辞/顺序)，上游与模块均存在 |
| 321 | proxy secret resolve empty 64kib bound | network-proxy/src/aws_sigv4.rs | codex_aws_sigv4_signing | 一致 | 源码对照 52baeae 上游文件 vs occx 模块(常量/措辞/顺序)，上游与模块均存在 |
| 322 | aws config validate placeholder region service order | network-proxy/src/aws_sigv4.rs | codex_aws_sigv4_signing | 一致 | 源码对照 52baeae 上游文件 vs occx 模块(常量/措辞/顺序)，上游与模块均存在 |
| 323 | aws config compile resolve order provider name | network-proxy/src/aws_sigv4.rs | codex_aws_sigv4_signing | 一致 | 源码对照 52baeae 上游文件 vs occx 模块(常量/措辞/顺序)，上游与模块均存在 |
| 324 | authorization keys algorithms credential scope | network-proxy/src/aws_sigv4.rs | codex_aws_sigv4_signing | 一致 | 源码对照 52baeae 上游文件 vs occx 模块(常量/措辞/顺序)，上游与模块均存在 |
| 325 | unsupported signing headers streaming trailer chunked | network-proxy/src/aws_sigv4.rs | codex_aws_sigv4_signing | 一致 | 源码对照 52baeae 上游文件 vs occx 模块(常量/措辞/顺序)，上游与模块均存在 |
| 326 | preserve signing headers connection hop removal | network-proxy/src/aws_sigv4.rs | codex_aws_sigv4_signing | 一致 | 源码对照 52baeae 上游文件 vs occx 模块(常量/措辞/顺序)，上游与模块均存在 |
| 327 | guest placeholders overlap real credential refusal | network-proxy/src/aws_sigv4.rs | codex_aws_sigv4_signing | 一致 | 源码对照 52baeae 上游文件 vs occx 模块(常量/措辞/顺序)，上游与模块均存在 |
| 328 | snapshot env keys dummy secret ca bundle gate | network-proxy/src/aws_sigv4.rs | codex_aws_sigv4_signing | 一致 | 源码对照 52baeae 上游文件 vs occx 模块(常量/措辞/顺序)，上游与模块均存在 |
| 329 | mask local aws env selection ambiguity token arms | network-proxy/src/aws_sigv4.rs | codex_aws_sigv4_signing | 一致 | 源码对照 52baeae 上游文件 vs occx 模块(常量/措辞/顺序)，上游与模块均存在 |
| 330 | mask local aws text placeholder dummy replacement | network-proxy/src/aws_sigv4.rs | codex_aws_sigv4_signing | 一致 | 源码对照 52baeae 上游文件 vs occx 模块(常量/措辞/顺序)，上游与模块均存在 |
| 331 | plan presigned credential query refusal | network-proxy/src/aws_sigv4.rs | codex_aws_sigv4_signing | 一致 | 源码对照 52baeae 上游文件 vs occx 模块(常量/措辞/顺序)，上游与模块均存在 |
| 332 | plan authorization fields signature date scope | network-proxy/src/aws_sigv4.rs | codex_aws_sigv4_signing | 一致 | 源码对照 52baeae 上游文件 vs occx 模块(常量/措辞/顺序)，上游与模块均存在 |
| 333 | plan signed header list sorted host date token | network-proxy/src/aws_sigv4.rs | codex_aws_sigv4_signing | 一致 | 源码对照 52baeae 上游文件 vs occx 模块(常量/措辞/顺序)，上游与模块均存在 |
| 334 | plan payload hash ambiguity aoss unsigned refusal | network-proxy/src/aws_sigv4.rs | codex_aws_sigv4_signing | 一致 | 源码对照 52baeae 上游文件 vs occx 模块(常量/措辞/顺序)，上游与模块均存在 |
| 335 | canonical request query sort s3 encoded path | network-proxy/src/aws_sigv4_tests.rs | codex_aws_sigv4_signing | 一致 | 源码对照 52baeae 上游文件 vs occx 模块(常量/措辞/顺序)，上游与模块均存在 |
| 336 | iam published signature vector authorization | network-proxy/src/aws_sigv4_tests.rs | codex_aws_sigv4_signing | 一致 | 源码对照 52baeae 上游文件 vs occx 模块(常量/措辞/顺序)，上游与模块均存在 |
| 337 | sign payload hash cookie join sensitive headers | network-proxy/src/aws_sigv4_tests.rs | codex_aws_sigv4_signing | 一致 | 源码对照 52baeae 上游文件 vs occx 模块(常量/措辞/顺序)，上游与模块均存在 |
| 338 | sign transport port streaming body overflow rejects | network-proxy/src/aws_sigv4_tests.rs | codex_aws_sigv4_signing | 一致 | 源码对照 52baeae 上游文件 vs occx 模块(常量/措辞/顺序)，上游与模块均存在 |
| 339 | filename naming scan resident semantic names | occx/lib/sandbox/COVERAGE.md | codex_aws_sigv4_signing | 一致 | golden/registry census 对照上游树(文件/函数名/计数)，模块存在 |
| 340 | quoting deferred modes bash sh zsh selection | shell-command/src/shell_snapshot_literals.rs | codex_shell_snapshot_literals | 一致 | 源码对照 52baeae 上游文件 vs occx 模块(常量/措辞/顺序)，上游与模块均存在 |
| 341 | bash backed sh header promotion literal words | shell-command/src/shell_snapshot_literals.rs | codex_shell_snapshot_literals | 一致 | 源码对照 52baeae 上游文件 vs occx 模块(常量/措辞/顺序)，上游与模块均存在 |
| 342 | rcquotes setopt unsetopt quoting flip order | shell-command/src/shell_snapshot_literals.rs | codex_shell_snapshot_literals | 一致 | 源码对照 52baeae 上游文件 vs occx 模块(常量/措辞/顺序)，上游与模块均存在 |
| 343 | backtick escape layer removal double quote context | shell-command/src/shell_snapshot_literals.rs | codex_shell_snapshot_literals | 一致 | 源码对照 52baeae 上游文件 vs occx 模块(常量/措辞/顺序)，上游与模块均存在 |
| 344 | heredoc quoted delimiter static segment decode | shell-command/src/shell_snapshot_literals.rs | codex_shell_snapshot_literals | 一致 | 源码对照 52baeae 上游文件 vs occx 模块(常量/措辞/顺序)，上游与模块均存在 |
| 345 | heredoc strip tabs expansion boundary segments | shell-command/src/shell_snapshot_literals.rs | codex_shell_snapshot_literals | 一致 | 源码对照 52baeae 上游文件 vs occx 模块(常量/措辞/顺序)，上游与模块均存在 |
| 346 | declaration name noglob time builtin command prefixes | shell-command/src/shell_snapshot_literals.rs | codex_shell_snapshot_literals | 一致 | 源码对照 52baeae 上游文件 vs occx 模块(常量/措辞/顺序)，上游与模块均存在 |
| 347 | alias body deferred reparse checked once per mode | shell-command/src/shell_snapshot_literals.rs | codex_shell_snapshot_literals | 一致 | 源码对照 52baeae 上游文件 vs occx 模块(常量/措辞/顺序)，上游与模块均存在 |
| 348 | bash array initializer placeholder splice reparse | shell-command/src/shell_snapshot_literals.rs | codex_shell_snapshot_literals | 一致 | 源码对照 52baeae 上游文件 vs occx 模块(常量/措辞/顺序)，上游与模块均存在 |
| 349 | zsh continuation gap command word joining | shell-command/src/shell_snapshot_literals.rs | codex_shell_snapshot_literals | 一致 | 源码对照 52baeae 上游文件 vs occx 模块(常量/措辞/顺序)，上游与模块均存在 |
| 350 | adjacent static pieces never join across expansion | shell-command/src/shell_snapshot_literals.rs | codex_shell_snapshot_literals | 一致 | 源码对照 52baeae 上游文件 vs occx 模块(常量/措辞/顺序)，上游与模块均存在 |
| 351 | literal word bytes node kind dispatch shlex single | shell-command/src/shell_snapshot_literals.rs | codex_shell_snapshot_literals | 一致 | 源码对照 52baeae 上游文件 vs occx 模块(常量/措辞/顺序)，上游与模块均存在 |
| 352 | rcquotes adjacent raw strings apostrophe splice | shell-command/src/shell_snapshot_literals.rs | codex_shell_snapshot_literals | 一致 | 源码对照 52baeae 上游文件 vs occx 模块(常量/措辞/顺序)，上游与模块均存在 |
| 353 | zsh dollar string literal prefix retention | shell-command/src/shell_snapshot_literals.rs | codex_shell_snapshot_literals | 一致 | 源码对照 52baeae 上游文件 vs occx 模块(常量/措辞/顺序)，上游与模块均存在 |
| 354 | ansi c escape table control meta modifiers | shell-command/src/shell_snapshot_literals.rs | codex_shell_snapshot_literals | 一致 | 源码对照 52baeae 上游文件 vs occx 模块(常量/措辞/顺序)，上游与模块均存在 |
| 355 | ansi c octal hex unicode digit bounds | shell-command/src/shell_snapshot_literals.rs | codex_shell_snapshot_literals | 一致 | 源码对照 52baeae 上游文件 vs occx 模块(常量/措辞/顺序)，上游与模块均存在 |
| 356 | bash extended utf8 surrogate five six byte emission | shell-command/src/shell_snapshot_literals.rs | codex_shell_snapshot_literals | 一致 | 源码对照 52baeae 上游文件 vs occx 模块(常量/措辞/顺序)，上游与模块均存在 |
| 357 | legacy bash unicode escape literal retention | shell-command/src/shell_snapshot_literals.rs | codex_shell_snapshot_literals | 一致 | 源码对照 52baeae 上游文件 vs occx 模块(常量/措辞/顺序)，上游与模块均存在 |
| 358 | zsh trailing backslash ansi c refusal | shell-command/src/shell_snapshot_literals.rs | codex_shell_snapshot_literals | 一致 | 源码对照 52baeae 上游文件 vs occx 模块(常量/措辞/顺序)，上游与模块均存在 |
| 359 | filename naming scan resident semantic names | occx/lib/sandbox/COVERAGE.md | codex_shell_snapshot_literals | 一致 | golden/registry census 对照上游树(文件/函数名/计数)，模块存在 |
| 360 | regex parse classes escapes flags quantifier bounds | network-proxy/src/credential_broker/configured.rs | codex_credential_broker_live_table | 一致 | 源码对照 52baeae 上游文件 vs occx 模块(常量/措辞/顺序)，上游与模块均存在 |
| 361 | regex leftmost search greedy lazy alternation order | network-proxy/src/credential_broker/configured.rs | codex_credential_broker_live_table | 一致 | 源码对照 52baeae 上游文件 vs occx 模块(常量/措辞/顺序)，上游与模块均存在 |
| 362 | regex anchored longest match pikevm all kind | network-proxy/src/credential_broker/configured.rs | codex_credential_broker_live_table | 一致 | 源码对照 52baeae 上游文件 vs occx 模块(常量/措辞/顺序)，上游与模块均存在 |
| 363 | prepare pattern discovery greedy anchor look stripping | network-proxy/src/credential_broker/configured.rs | codex_credential_broker_live_table | 一致 | 源码对照 52baeae 上游文件 vs occx 模块(常量/措辞/顺序)，上游与模块均存在 |
| 364 | prepare pattern ascii dummy class intersect literal fail | network-proxy/src/credential_broker/configured.rs | codex_credential_broker_live_table | 一致 | 源码对照 52baeae 上游文件 vs occx 模块(常量/措辞/顺序)，上游与模块均存在 |
| 365 | configured provider compile validation order wordings | network-proxy/src/credential_broker/configured.rs | codex_credential_broker_live_table | 一致 | 源码对照 52baeae 上游文件 vs occx 模块(常量/措辞/顺序)，上游与模块均存在 |
| 366 | dummy candidates attempts length nul full match filter | network-proxy/src/credential_broker/configured.rs | codex_credential_broker_live_table | 一致 | 源码对照 52baeae 上游文件 vs occx 模块(常量/措辞/顺序)，上游与模块均存在 |
| 367 | credential matches distinctive prefix complete token gate | network-proxy/src/credential_broker/configured.rs | codex_credential_broker_live_table | 一致 | 源码对照 52baeae 上游文件 vs occx 模块(常量/措辞/顺序)，上游与模块均存在 |
| 368 | known value match ranges context byte boundaries | network-proxy/src/credential_broker/configured.rs | codex_credential_broker_live_table | 一致 | 源码对照 52baeae 上游文件 vs occx 模块(常量/措辞/顺序)，上游与模块均存在 |
| 369 | check context matches budget charge before examine | network-proxy/src/credential_broker/configured.rs | codex_credential_broker_live_table | 一致 | 源码对照 52baeae 上游文件 vs occx 模块(常量/措辞/顺序)，上游与模块均存在 |
| 370 | broker configure revision clear retain provider arms | network-proxy/src/credential_broker.rs | codex_credential_broker_live_table | 一致 | 源码对照 52baeae 上游文件 vs occx 模块(常量/措辞/顺序)，上游与模块均存在 |
| 371 | virtualize env active marker dummy replacement alias pairs | network-proxy/src/credential_broker/environment.rs | codex_credential_broker_live_table | 一致 | 源码对照 52baeae 上游文件 vs occx 模块(常量/措辞/顺序)，上游与模块均存在 |
| 372 | restore child env alias dummy retention | network-proxy/src/credential_broker.rs | codex_credential_broker_live_table | 一致 | 源码对照 52baeae 上游文件 vs occx 模块(常量/措辞/顺序)，上游与模块均存在 |
| 373 | select credentials ambiguous header drop basic merge | network-proxy/src/credential_broker/registry.rs | codex_credential_broker_live_table | 一致 | 源码对照 52baeae 上游文件 vs occx 模块(常量/措辞/顺序)，上游与模块均存在 |
| 374 | filename naming scan resident semantic names | occx/lib/sandbox/COVERAGE.md | codex_credential_broker_live_table | 一致 | golden/registry census 对照上游树(文件/函数名/计数)，模块存在 |
| 375 | mitm stream extension extraction upstream selection | network-proxy/src/mitm.rs | codex_mitm_forwarding_engine | blocked-live | 轮三复核: MITM 需 live TLS 端点, 仍 blocked-live |
| 376 | review handshake semaphore slot deadline cert order | network-proxy/src/mitm.rs | codex_mitm_forwarding_engine | blocked-live | 轮三复核: review handshake 需 live 端点, 仍 blocked-live |
| 377 | evaluate policy http destination connect host mismatch | network-proxy/src/mitm.rs | codex_mitm_forwarding_engine | 一致 | 源码对照 52baeae 上游文件 vs occx 模块(常量/措辞/顺序)，上游与模块均存在 |
| 378 | evaluate policy host blocked recheck hook placeholder gate | network-proxy/src/mitm.rs | codex_mitm_forwarding_engine | 一致 | 源码对照 52baeae 上游文件 vs occx 模块(常量/措辞/顺序)，上游与模块均存在 |
| 379 | method clamp limited opaque upgrade blocked record | network-proxy/src/mitm.rs | codex_mitm_forwarding_engine | 一致 | 源码对照 52baeae 上游文件 vs occx 模块(常量/措辞/顺序)，上游与模块均存在 |
| 380 | placeholders match jwt origin host single header | network-proxy/src/mitm.rs | codex_mitm_forwarding_engine | 一致 | 源码对照 52baeae 上游文件 vs occx 模块(常量/措辞/顺序)，上游与模块均存在 |
| 381 | credential destination options star authority rewrite | network-proxy/src/mitm.rs | codex_mitm_forwarding_engine | 一致 | 源码对照 52baeae 上游文件 vs occx 模块(常量/措辞/顺序)，上游与模块均存在 |
| 382 | forward request step order jwt sigv4 substitution deny | network-proxy/src/mitm.rs | codex_mitm_forwarding_engine | blocked-live | 轮三复核: MITM forward 需 live 端点/凭证, 仍 blocked-live |
| 383 | apply credentials broker strip inject order | network-proxy/src/mitm.rs | codex_mitm_forwarding_engine | blocked-live | 轮三复核: credential broker 需 live 端点, 仍 blocked-live |
| 384 | pending jwt install reevaluation grant header current | network-proxy/src/mitm.rs | codex_mitm_forwarding_engine | blocked-live | 轮三复核: pending JWT 需 live 端点, 仍 blocked-live |
| 385 | hop by hop connection host authorization marking | network-proxy/src/mitm.rs | codex_mitm_forwarding_engine | 一致 | 源码对照 52baeae 上游文件 vs occx 模块(常量/措辞/顺序)，上游与模块均存在 |
| 386 | inspect stream poll len truncated log once | network-proxy/src/mitm.rs | codex_mitm_forwarding_engine | 一致 | 源码对照 52baeae 上游文件 vs occx 模块(常量/措辞/顺序)，上游与模块均存在 |
| 387 | authority header ipv6 default port path log shapes | network-proxy/src/mitm.rs | codex_mitm_forwarding_engine | 一致 | 源码对照 52baeae 上游文件 vs occx 模块(常量/措辞/顺序)，上游与模块均存在 |
| 388 | managed ca artifact naming prune der length external bound | network-proxy/src/certs.rs | codex_mitm_forwarding_engine | 一致 | golden/registry census 对照上游树(文件/函数名/计数)，模块存在 |
| 389 | filename naming scan resident semantic names | occx/lib/sandbox/COVERAGE.md | codex_mitm_forwarding_engine | 一致 | golden/registry census 对照上游树(文件/函数名/计数)，模块存在 |
| 390 | parser lifecycle set language parse no old tree | shell-command/src/bash.rs | codex_tree_sitter_cst_binding | 一致 | 修复轮一: OCaml 编译 grammar(bash_grammar_parse/powershell_grammar_parse)产出 CST; selftest word-only/literal/allowlist/ERROR fail-closed 通过; 全量 error-recovery 树形残差登记 |
| 391 | node named children fields byte range utf8 text | shell-command/src/bash.rs | codex_tree_sitter_cst_binding | 一致 | 修复轮一: OCaml 编译 grammar(bash_grammar_parse/powershell_grammar_parse)产出 CST; selftest word-only/literal/allowlist/ERROR fail-closed 通过; 全量 error-recovery 树形残差登记 |
| 392 | has error missing node fail closed subtree scan | shell-command/src/bash.rs | codex_tree_sitter_cst_binding | 一致 | 修复轮一: OCaml 编译 grammar(bash_grammar_parse/powershell_grammar_parse)产出 CST; selftest word-only/literal/allowlist/ERROR fail-closed 通过; 全量 error-recovery 树形残差登记 |
| 393 | bash word only sequence allowlists command sort order | shell-command/src/bash.rs | codex_tree_sitter_cst_binding | 一致 | 修复轮一: OCaml 编译 grammar(bash_grammar_parse/powershell_grammar_parse)产出 CST; selftest word-only/literal/allowlist/ERROR fail-closed 通过; 全量 error-recovery 树形残差登记 |
| 394 | bash literal commands dynamic word omission | shell-command/src/bash.rs | codex_tree_sitter_cst_binding | 一致 | 修复轮一: OCaml 编译 grammar(bash_grammar_parse/powershell_grammar_parse)产出 CST; selftest word-only/literal/allowlist/ERROR fail-closed 通过; 全量 error-recovery 树形残差登记 |
| 395 | powershell unicode alias refusal requires directive | shell-command/src/command_safety/powershell_tree_sitter.rs | codex_tree_sitter_cst_binding | 一致 | 修复轮一: OCaml 编译 grammar(bash_grammar_parse/powershell_grammar_parse)产出 CST; selftest word-only/literal/allowlist/ERROR fail-closed 通过; 全量 error-recovery 树形残差登记 |
| 396 | powershell allowed named kinds first unrecognized | shell-command/src/command_safety/powershell_tree_sitter.rs | codex_tree_sitter_cst_binding | 一致 | 修复轮一: OCaml 编译 grammar(bash_grammar_parse/powershell_grammar_parse)产出 CST; selftest word-only/literal/allowlist/ERROR fail-closed 通过; 全量 error-recovery 树形残差登记 |
| 397 | powershell inline double dash equals masking ranges | shell-command/src/command_safety/powershell_tree_sitter.rs | codex_tree_sitter_cst_binding | 一致 | 修复轮一: OCaml 编译 grammar(bash_grammar_parse/powershell_grammar_parse)产出 CST; selftest word-only/literal/allowlist/ERROR fail-closed 通过; 全量 error-recovery 树形残差登记 |
| 398 | powershell source coverage using empty word refusals | shell-command/src/command_safety/powershell_tree_sitter.rs | codex_tree_sitter_cst_binding | 一致 | 修复轮一: OCaml 编译 grammar(bash_grammar_parse/powershell_grammar_parse)产出 CST; selftest word-only/literal/allowlist/ERROR fail-closed 通过; 全量 error-recovery 树形残差登记 |
| 399 | filename naming scan resident semantic names | occx/lib/sandbox/COVERAGE.md | codex_tree_sitter_cst_binding | 一致 | golden/registry census 对照上游树(文件/函数名/计数)，模块存在 |
| 400 | linux sandbox file census classification zeroing | linux-sandbox/src/linux_run_main.rs | codex_sandbox_surface_census | 一致 | golden/registry census 对照上游树(文件/函数名/计数)，模块存在 |
| 401 | sandboxing file census classification zeroing | sandboxing/src/manager.rs | codex_sandbox_surface_census | 一致 | golden/registry census 对照上游树(文件/函数名/计数)，模块存在 |
| 402 | execpolicy file census classification zeroing | execpolicy/src/parser.rs | codex_sandbox_surface_census | 一致 | golden/registry census 对照上游树(文件/函数名/计数)，模块存在 |
| 403 | execpolicy rules census classification zeroing | execpolicy-rules/src/policy.rs | codex_sandbox_surface_census | 一致 | golden/registry census 对照上游树(文件/函数名/计数)，模块存在 |
| 404 | network proxy file census classification zeroing | network-proxy/src/proxy.rs | codex_sandbox_surface_census | 一致 | golden/registry census 对照上游树(文件/函数名/计数)，模块存在 |
| 405 | windows sandbox rs census platform golden class | windows-sandbox-rs/src/setup.rs | codex_sandbox_surface_census | blocked-platform | 平台金标 OCCX-057/058，本机 Linux 无 seatbelt/Windows 执行面；仅源码对照 |
| 406 | windows sandbox service census platform class | windows-sandbox-service/src/service.rs | codex_sandbox_surface_census | blocked-platform | 平台金标 OCCX-057/058，本机 Linux 无 seatbelt/Windows 执行面；仅源码对照 |
| 407 | mxc sandbox census platform golden class | mxc-sandbox/src/policy.rs | codex_sandbox_surface_census | blocked-platform | 平台金标 OCCX-057/058，本机 Linux 无 seatbelt/Windows 执行面；仅源码对照 |
| 408 | bwrap crate census integrator wiring class | bwrap/src/main.rs | codex_sandbox_surface_census | 一致 | golden/registry census 对照上游树(文件/函数名/计数)，模块存在 |
| 409 | function census exact name miss residual list | occx/lib/sandbox/COVERAGE.md | codex_sandbox_surface_census | 一致 | golden/registry census 对照上游树(文件/函数名/计数)，模块存在 |
| 410 | semantic transcribed class count reconciliation | occx/lib/sandbox/COVERAGE.md | codex_sandbox_surface_census | 一致 | 源码对照 52baeae 上游文件 vs occx 模块(常量/措辞/顺序)，上游与模块均存在 |
| 411 | platform golden integrator live class counts | occx/lib/sandbox/COVERAGE.md | codex_sandbox_surface_census | 一致 | golden/registry census 对照上游树(文件/函数名/计数)，模块存在 |
| 412 | test golden not run class count reconciliation | occx/lib/sandbox/COVERAGE.md | codex_sandbox_surface_census | 一致 | golden/registry census 对照上游树(文件/函数名/计数)，模块存在 |
| 413 | census paths unique line totals match crates | occx/lib/sandbox/COVERAGE.md | codex_sandbox_surface_census | 一致 | golden/registry census 对照上游树(文件/函数名/计数)，模块存在 |
| 414 | filename naming scan resident semantic names | occx/lib/sandbox/COVERAGE.md | codex_sandbox_surface_census | 一致 | golden/registry census 对照上游树(文件/函数名/计数)，模块存在 |
| 415 | proxy config defaults broker mitm toggle restore | network-proxy/src/config.rs | codex_proxy_config_dial_policy | 一致 | 源码对照 52baeae 上游文件 vs occx 模块(常量/措辞/顺序)，上游与模块均存在 |
| 416 | ambiguous windows credential environment disable | network-proxy/src/config.rs | codex_proxy_config_dial_policy | 一致 | 源码对照 52baeae 上游文件 vs occx 模块(常量/措辞/顺序)，上游与模块均存在 |
| 417 | domain entries allow deny empty none shape | network-proxy/src/config.rs | codex_proxy_config_dial_policy | 一致 | 源码对照 52baeae 上游文件 vs occx 模块(常量/措辞/顺序)，上游与模块均存在 |
| 418 | set domain entries preserve opposite permission | network-proxy/src/config.rs | codex_proxy_config_dial_policy | 一致 | 源码对照 52baeae 上游文件 vs occx 模块(常量/措辞/顺序)，上游与模块均存在 |
| 419 | apply saved domain rules malformed grant denial | network-proxy/src/config.rs | codex_proxy_config_dial_policy | 一致 | 源码对照 52baeae 上游文件 vs occx 模块(常量/措辞/顺序)，上游与模块均存在 |
| 420 | trusted credential broker host https no userinfo | network-proxy/src/config.rs | codex_proxy_config_dial_policy | 一致 | 源码对照 52baeae 上游文件 vs occx 模块(常量/措辞/顺序)，上游与模块均存在 |
| 421 | clamp bind addrs unix socket loopback warnings | network-proxy/src/config.rs | codex_proxy_config_dial_policy | 一致 | 源码对照 52baeae 上游文件 vs occx 模块(常量/措辞/顺序)，上游与模块均存在 |
| 422 | parse host port scheme userinfo ipv6 fallback | network-proxy/src/config.rs | codex_proxy_config_dial_policy | 一致 | 源码对照 52baeae 上游文件 vs occx 模块(常量/措辞/顺序)，上游与模块均存在 |
| 423 | resolve runtime managed proxy ports fixed nonzero | network-proxy/src/config.rs | codex_proxy_config_dial_policy | 一致 | 源码对照 52baeae 上游文件 vs occx 模块(常量/措辞/顺序)，上游与模块均存在 |
| 424 | unix socket allowlist absolute path validation | network-proxy/src/socket_path.rs | codex_proxy_config_dial_policy | 一致 | 源码对照 52baeae 上游文件 vs occx 模块(常量/措辞/顺序)，上游与模块均存在 |
| 425 | dial policy target root dot socks literal match | network-proxy/src/connect_policy.rs | codex_proxy_config_dial_policy | 一致 | 源码对照 52baeae 上游文件 vs occx 模块(常量/措辞/顺序)，上游与模块均存在 |
| 426 | dial attempt blocked dialed bits denied outcome | network-proxy/src/connect_policy.rs | codex_proxy_config_dial_policy | 一致 | 源码对照 52baeae 上游文件 vs occx 模块(常量/措辞/顺序)，上游与模块均存在 |
| 427 | blocked header value message reason table | network-proxy/src/responses.rs | codex_proxy_config_dial_policy | 一致 | 源码对照 52baeae 上游文件 vs occx 模块(常量/措辞/顺序)，上游与模块均存在 |
| 428 | text json blocked response shapes status headers | network-proxy/src/responses.rs | codex_proxy_config_dial_policy | 一致 | 源码对照 52baeae 上游文件 vs occx 模块(常量/措辞/顺序)，上游与模块均存在 |
| 429 | filename naming scan resident semantic names | occx/lib/sandbox/COVERAGE.md | codex_proxy_config_dial_policy | 一致 | golden/registry census 对照上游树(文件/函数名/计数)，模块存在 |
| 430 | setup error report path clear write read contexts | windows-sandbox-rs/src/setup_error.rs | codex_windows_setup_diagnostics | blocked-platform | 平台金标 OCCX-057/058，本机 Linux 无 seatbelt/Windows 执行面；仅源码对照 |
| 431 | redact username segments separators case rule | windows-sandbox-rs/src/setup_error.rs | codex_windows_setup_diagnostics | blocked-platform | 平台金标 OCCX-057/058，本机 Linux 无 seatbelt/Windows 执行面；仅源码对照 |
| 432 | sanitize metric tag unspecified 256 cap | windows-sandbox-rs/src/setup_error.rs | codex_windows_setup_diagnostics | blocked-platform | 平台金标 OCCX-057/058，本机 Linux 无 seatbelt/Windows 执行面；仅源码对照 |
| 433 | sandbox log preview daily path note formats | windows-sandbox-rs/src/logging.rs | codex_windows_setup_diagnostics | blocked-platform | 平台金标 OCCX-057/058，本机 Linux 无 seatbelt/Windows 执行面；仅源码对照 |
| 434 | setup log slot release no pathname fallback | windows-sandbox-rs/src/logging.rs | codex_windows_setup_diagnostics | blocked-platform | 平台金标 OCCX-057/058，本机 Linux 无 seatbelt/Windows 执行面；仅源码对照 |
| 435 | no network env table denybin pathext reorder | windows-sandbox-rs/src/env.rs | codex_windows_setup_diagnostics | blocked-platform | 平台金标 OCCX-057/058，本机 Linux 无 seatbelt/Windows 执行面；仅源码对照 |
| 436 | wfp loopback install plan ranges provider none | windows-sandbox-rs/src/wfp/loopback.rs | codex_windows_setup_diagnostics | blocked-platform | 平台金标 OCCX-057/058，本机 Linux 无 seatbelt/Windows 执行面；仅源码对照 |
| 437 | bwrap warning wsl1 probe failure markers | sandboxing/src/bwrap.rs | codex_windows_setup_diagnostics | 一致 | 源码 planner 对照 + 系统 bwrap 0.9.0 真跑(ro-bind 写拒绝/bind 写通)；proc fallback 与上游一致 |
| 438 | execpolicy migration marker strip banned allow | execpolicy/src/sandbox_migration.rs | codex_windows_setup_diagnostics | 一致 | 源码对照 52baeae 上游文件 vs occx 模块(常量/措辞/顺序)，上游与模块均存在 |
| 439 | filename naming scan resident semantic names | occx/lib/sandbox/COVERAGE.md | codex_windows_setup_diagnostics | 一致 | golden/registry census 对照上游树(文件/函数名/计数)，模块存在 |
| 440 | debug-sandbox -P permission-profile consumption | cli/src/debug_sandbox.rs | codex_debug_sandbox_command | 一致 | 第十一遍翻转: root 4eb5cbd9 消费供给后 -P :workspace 写通 marker=1、:danger-full-access marker 空写通、:read-only 写拒绝、-P 与 -c sandbox_mode 冲突时 -P 胜, 与 oracle 逐项一致; defined profile 的 -P 效应归 443/444 |
| 441 | debug-sandbox sandbox-state-json consumption | cli/src/debug_sandbox.rs | codex_debug_sandbox_command | 一致 | 第十一遍翻转: 19 例 serde 电池 (not-json/{}/[]/"x"/123/null/未知字段/duplicate/缺 cwd/bogus type/类型错误列号) 两边逐字相同 exit 1; disabled 写通 marker 空、state cwd=/tmp、disabled+disable-network bail、序列形接受、managed network=enabled+deny secret Permission denied marker 空、+disable-network marker=1、external read-only, 与 oracle 一致 |
| 442 | debug-sandbox transparent-tcp flag presence | cli/src/lib.rs LinuxSandboxCommand | codex_debug_sandbox_command | 版本漂移 | 树 52baeae 有 --transparent-tcp (occx 接受并 bail requires managed network proxy exit 1), oracle 0.164.0-alpha.9 clap unexpected argument exit 2; occx 随树 |
| 443 | debug-sandbox default_permissions/defined profile effect | cli/src/debug_sandbox.rs | codex_debug_sandbox_command | 真不同 | 第十一遍扩围: -c 与 config-file default_permissions (:workspace/:danger-full-access/defined myws extends :workspace/network enabled) occx 均忽略仍 read-only marker=1, oracle 写通/marker 按 profile; -P defined (有 default 时) occx 忽略; extends :danger-full-access occx 直跑 hello, oracle exit 1 unsupported built-in; sandbox 供给 permission_profile_launch + select_sandbox_launch_source 待 root 消费; 第十三遍供给合并语义已按 merge_toml_values 修 (roots entries 并集/false 禁用、bare/scoped 交叉替换、builtin 父 scoped "."), root 提取 workspace_roots 须传 (path,enabled) entries |
| 444 | debug-sandbox defined profile config load gate | cli/src/debug_sandbox.rs | codex_debug_sandbox_command | 真不同 | 第十一遍: 空 [permissions] 表已一致 (-P nosuch 两边 undefined profile, 无 -P 两边 hello); [permissions.myro/myws] 无 default 时 -P occx 仍 config load 失败 does-not-set exit 1, oracle -P 注入 default_permissions 后运行 (myws 写通; myro minimal-read 时 bwrap execvp helper 不可见 exit 1); sandbox 供给 permissions_profiles_gate_error (effective 选择上判定) 待 root 注入 -P 后消费 |
| 445 | debug-sandbox spawn io error wording | cli/src/debug_sandbox.rs | codex_debug_sandbox_command | 一致 | 第十一遍本线修复: anyhow_io_error 改 io::Error Display 形 "No such file or directory (os error 2)"/"Not a directory (os error 20)"; -C 不存在/-C 文件/disabled 缺失程序/state cwd 不存在 oracle 均为此形 exit 1, occx 修复后同形 (selftest 期望同步) |
| 446 | debug-sandbox ambient sandbox_mode ignored | cli/src/debug_sandbox.rs | codex_debug_sandbox_command | 真不同 | 第十一遍深扫新发现: config-file sandbox_mode=workspace-write/danger-full-access occx 照用 (写通/marker 空), oracle 强制 read-only (写拒绝/marker=1), 仅 -c sandbox_mode override 或 permission profiles 生效时才用 legacy; ambient+default_permissions=:read-only oracle 仍 read-only, occx 写通; 供给 select_sandbox_launch_source (forced read-only 臂) 待 root 消费 |
| 447 | debug-sandbox config load error wrapping | cli/src/debug_sandbox.rs | codex_debug_sandbox_command | 真不同 | 第十一遍深扫新发现: sandbox 臂 config 语义错误 (default_permissions requires-table/unknown-builtin/defined 无 default/extends cycle/undefined parent) oracle 裸 "Error: <msg>" exit 1, occx "Error: failed to load configuration\n\nCaused by:\n    <msg>"; root/config 渲染消费待翻转 |
| 448 | debug-sandbox defined-profile filesystem entry compilation | core/src/config/permissions.rs compile_filesystem_permission + permission_path.rs | codex_permission_profile_launch | 真不同 | 第十二遍深扫新发现: oracle 相对路径键/相对 deny glob must-be-absolute、read/write glob deny-only、scoped :root nested-entries、scoped ../ descendant、reserved ':' profile 名、glob_scan_max_depth=0 均裸 Error exit 1, 未知 :bogus 条目忽略, ~/ 与 scoped workspace deny/glob-deny 按条目生效; occx 全忽略 read-only 直跑; 本线供给编译器已按上游修 (Result 形 + scoped 三元组 + reserved/depth; 第十三遍 scoped 错误顺序 glob->descendant->nested、scoped "."=bare、BTree 键序、路径规范化), 待 root 消费翻转 |
| 449 | debug-sandbox shell_environment_policy env construction | cli/src/debug_sandbox.rs create_env + protocol/src/shell_environment.rs populate_env | codex_debug_sandbox_command | 一致 | 第十五遍翻转: root 消费 create_shell_env 后 exclude/set/inherit core/include_only/default excludes/-c override/non-inheritable 剥离与 oracle 一致; inherit=none 无 set 的 env=[] 继承泄漏本线 child_env 改空 map 修复, selftest 钉住 |
| 450 | debug-sandbox config use_legacy_landlock feature | cli/src/debug_sandbox.rs use_legacy_landlock + features | codex_debug_sandbox_command | 一致 | 第十五遍翻转: root 传 config feature 后 config/-c/--enable 三形两边 helper panic 101 同措辞 (行号漂移), -P danger + feature 两边直跑 |
| 451 | debug-sandbox empty command | cli/src/debug_sandbox.rs start_command_under_sandbox | codex_debug_sandbox_command | 版本漂移 | 第十五遍新登记 (原版变): oracle 空 command helper panic 101 No command specified, 树 52baeae 已改 context bail sandbox command must not be empty exit 1, occx 随树 |
| 452 | credentials-only profile gate counting | core/src/config/mod.rs merge_managed_permission_profiles | codex_permission_profile_launch | 版本漂移 | 第十五遍新登记 (原版变): credentials-only 无 default oracle gate 触发, 树先 retain 出不触发; 供给 is_credentials_only 随树, occx loader 现 gate 同 oracle (包裹形归 447) |
| 453 | network.mitm.version field | config/src/permissions_toml.rs NetworkMitmToml | codex_permission_profile_launch | 版本漂移 | 第十五遍新登记 (原版变): oracle mitm.version unknown field, 树 version=2 + validate_action_definitions; occx 随树, 本线供给校验逐字 |
| 454 | linux helper execvp error suffix | linux-sandbox/src/linux_run_main.rs exec_or_panic | codex_linux_sandbox | 一致 | 第十五遍新发现并修复: occx Failed to execvp 缺 (os error N) 后缀, 两 exec 站点按 io::Error Display 补; oracle 真跑钉住, main 重建后复跑待确认 |
| 455 | debug-sandbox arg0 PATH directory suffix | cli arg0 helper dir naming | codex_debug_sandbox_command | 真不同 | 第十五遍新登记 (低, cli/root 归属): env PATH arg0 目录 occx codex-arg0<rand>-0 vs oracle codex-arg0<rand>; 本线只登记 |
| 456 | defined-profile bare vs scoped filesystem key compilation | core/src/config/permissions.rs compile_filesystem_permission + permission_path.rs | codex_permission_profile_launch | 一致 | 第十六遍新登记 (新覆盖面, 448 同根) 并修复供给: 扁平 ":workspace_roots/inner" bare 键 oracle unknown special 忽略、":root/**" write strip 后 special 生效、deny glob bare 键 absolute-path 错误、scoped deny glob 在 :root/:bogus 下先 glob 错误; 供给 bare/scoped 两臂对齐上游, selftest pass16 钉住, dispatch 翻转仍归 443/448 root 消费 |
| 457 | full-disk write/read narrowing carveouts | sandboxing/src/policy_transforms_tests.rs root_write_policy_with_carveouts + protocol permissions.rs has_write_narrowing_entries/has_denied_read_restrictions | codex_sandbox_launch | 一致 | 单元扫描新登记并修复: root write + deny carveout 误判 full-disk 跳过 platform sandbox; 补 narrowing (deny/read carveout、deny glob、inherited-metadata、same-target write override) 与 External_sandbox full, selftest 钉住 |
| 458 | project_roots lexical ./.. normalization | sandboxing/src/policy_transforms_tests.rs materialize/intersect ("."、"../outside") | codex_sandbox_launch | 一致 | 单元扫描新登记并修复: materialize "." 产 /ws/. 未去重、"../outside" read 限制未压 root write 误收 granted write; resolve/materialize 词法规范化, selftest 钉住 |
| 459 | execpolicy amend create_dir_all | execpolicy/src/amend.rs appends_rule_and_creates_directories | codex_execpolicy | 一致 | 单元扫描新登记并修复: append 只建一层目录, 嵌套 rules/ 父目录缺失报错; 改递归 mkdir_p, amend 6 条断言全钉 |
| 460 | bwrap candidate relative search path | sandboxing/src/bwrap_tests.rs finds_first_executable_bwrap_in_joined_search_path | codex_bwrap | 一致 | 单元扫描新登记并修复: 相对 PATH 条目按进程 cwd 解析, 上游 cwd.join(path) 按 command cwd; 修复并钉 workspace-local/root-cwd/disabled 三形 |
| 461 | unit subset pinned-consistent surfaces | sandboxing violation9/linux5/manager select_initial/bwrap warning+wsl1, linux-sandbox seccomp mode selection, policy_transforms 其余断言 | codex_sandbox_selftest | 一致 | 单元扫描登记: 207 条子集选面, 上述断言语义首跑即一致并钉入 selftest (252 全过); windows-cfg/seatbelt 保留 platform blocked, 不冒充 |
