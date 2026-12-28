# occx

OCaml 1:1 复刻 [openai/codex](https://github.com/openai/codex)（无 Rust），
二进制名为 `codex`。当前版本 **v1.0.0-codex-0.164.0-alpha.9**
（occx 版本 + 参考 codex 版本），收官标准为原版可用单元测试语义
全量登记并真跑通过（snapshot 类冻结登记、windows/macOS 原生臂
blocked 登记，未假清）。

基准：上游源码 `52baeae`（2026-12-23），oracle 二进制
codex-cli 0.164.0-alpha.9。Linux x64 优先。

## 下载

GitHub Release 提供 linux-x64 包（`codex` + `sqrequest` 传输伴侣，
须同目录放置）：

https://github.com/layola13/occx/releases

## 构建

OCaml 4.14.1 + dune（apt `ocaml ocaml-dune ocaml-findlib
libuutf-ocaml-dev`）：

    dune build -j 2 bin/main.exe ococref/sqrequest/sqrequest.exe
    dune runtest test

八线自测（config/protocol/cli/provider/tools/sandbox/tui/appserver）
见 `.github/workflows/occx-test.yml`；发版走 tag 触发的
`.github/workflows/occx-release.yml`（资产由 GitHub Actions 生成）。

## 使用

配置与原版一致，`~/.codex/config.toml` 示例（API key 只经
`env_key` 环境变量注入，不写进配置文件）：

```toml
model = "qwen/qwen4-35b-a3b"
model_provider = "nvidia"
web_search = "disabled"
sandbox_mode = "workspace-write"
approval_policy = "on-request"

[sandbox_workspace_write]
network_access = true

[model_providers.nvidia]
name = "NVIDIA"
base_url = "https://integrate.api.nvidia.com/v1"
env_key = "NVIDIA_API_KEY"
wire_api = "responses"
```

    ./codex            # TUI
    ./codex exec "hi"  # 非交互

沙箱为 bubblewrap + seccomp（与原版一致），工具执行先入沙箱，
沙箱拒绝后经授权弹窗批准才沙箱外重试。

## 仓库结构

本仓库主体即 occx：

- `lib/` — 八线实现（config/protocol/cli/provider/tools/sandbox/
  tui/appserver，`codex_*` 模块）
- `bin/` — 入口（public_name `codex`）
- `test/`、`fixtures/golden/`、`conformance/` — 测试与差分 harness
- `CONTRACT.md` / `P0.md` / `ALIGNMENT.md` / `OCOC-OVERLAP.md` —
  冻结契约、状态与对齐记录；各线 `lib/<track>/COVERAGE.md` 为
  登记账，接线债清单见 `lib/tui/WIRING_DEBT*.md`
- `ococref/` — 原 ococ（opencode 的 OCaml 复刻）代码，作为复用
  参考保留：occx 以抄写式复用其已验证代码（sqrequest 传输、
  权限弹窗、TUI 基础等），不直接链接其库。`ococref/sqrequest/`
  仍是 occx 的运行时传输伴侣，随 Release 一同打包。
  ococ 的 GitHub workflows 在 `.github/workflows-disabled-backup/`
  保持屏蔽，与 occx 无关。
