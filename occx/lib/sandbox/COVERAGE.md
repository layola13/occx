# T6 sandbox coverage (second pass, 2026-12-23)

Upstream baseline openai/codex 52baeae. Non-test modules in scope:
linux-sandbox 25 (8,576 lines), sandboxing 24 (6,177),
execpolicy 7 (1,117), execpolicy-rules 6 (1,090) = 62 modules /
16,960 lines. Plus protocol SandboxPolicy/permissions and
shell-command dangerous-command surfaces already in this track.
Status: ✅ transcribed+exercised, ◐ surface/pure logic transcribed
with STUB deep water, ⏸ platform-deferred (P2, PLAN 8-7).

## linux-sandbox/src (25)
- ✅ seccomp.rs — rule table, BPF compiler, real install
  (sandbox_stubs.c prctl NO_NEW_PRIVS + SECCOMP), fork-verified
- ✅ mounts.rs — Op/Mount/render, memfd//dev/null backing fds
- ◐ bwrap.rs — full-read + restricted-read planners, synthetic
  masks, unreadable glob expand/mask; STUB fd-pinned verify_pin
  TOCTOU, daemon/credential/helper mounts, registry cleanup
- ◐ linux_run_main.rs — CLI surface parse/validate, bwrap launch
  + proc fallback, inner seccomp stage; STUB registry, signal
  forwarding, helper reuse (bin/main re-exec wiring: integrator)
- ◐ launcher.rs — system/bundled selection, capability probe,
  --as-pid-1; STUB sealed bundled exec
- ◐ bundled_bwrap.rs — candidates, digest wording/exit 8; STUB
  sealing + sha256 verify of bundled binary
- ◐ exec_util.rs — clear_cloexec/make inheritable ✅, argv cstrings n/a
- ◐ fd_mount.rs — verify markers parse/check; STUB attachment take
- ◐ wslg.rs — distro-root rejection surface; STUB mountinfo identity
- ◐ bazel_bwrap.rs, inner_exe.rs, lib.rs, main.rs — constants/surface
- ◐ credential_file.rs, credential_file_env.rs — constants; STUB
  sealed credential overlay (needs protocol launch binding)
- ◐ daemon_mounts.rs, helper_mounts.rs — STUB socket masking /
  mount verification (same binding dependency)
- ◐ proxy_lifecycle.rs — constants + fd helpers; STUB listener handoff
- ◐ proxy_routing.rs — env-key/port/loopback pure logic; STUB
  host bridges (managed proxy, OCCX-054/067)
- ◐ managed_tcp.rs, managed_tcp_dns.rs, managed_tcp_pending.rs,
  managed_tcp_stack.rs, tcp_namespace.rs, tcp_net_setup.rs —
  constants/surface; STUB transparent-TCP TUN stack + synthetic DNS

## sandboxing/src (24)
- ✅ violation.rs — denial detection, keywords, SIGSYS, path extract
- ✅ linux.rs + linux_pid_namespace.rs — helper argv construction
- ◐ manager.rs — types, selection, should_sandbox, error wording;
  STUB full transform (PreparedLaunchPolicy binding)
- ◐ bwrap.rs — warnings, PATH probe; STUB host-modifiable candidate
  rejection (needs FileSystemSandboxPolicy)
- ◐ policy_transforms.rs — SandboxPolicy-level merge/intersect/
  effective; STUB PermissionProfile entry algebra (protocol line)
- ◐ launch.rs, linux_policy.rs, linux_credential_files.rs,
  linux/route_reports.rs — STUB helper-policy binding/encoding
- ◐ sandbox_integrity/{mod,contents,finding,policy,request}.rs —
  surface only, STUB checker
- ◐ spawn.rs, terminal_queries.rs — surface; spawn is tools line
- ⏸ seatbelt.rs, seatbelt_credential_files.rs, seatbelt_daemon.rs,
  seatbelt_scratch.rs — macOS P2 (OCCX-057)
- ⏸ windows.rs, windows_mxc.rs — Windows P2 (OCCX-058)

## execpolicy/src (7) + execpolicy-rules/src (6)
- ✅ decision.rs, error.rs (both), executable_name.rs, rule.rs,
  policy.rs — evaluation, network domains, examples validation
- ✅ amend.rs — append + advisory lockf, idempotent
- ✅ execpolicycheck.rs — load_policies, format_matches_json
- ✅ sandbox_migration.rs — one-shot marker migration
- ◐ parser.rs — .rules call surface; STUB full Starlark eval
  (variables/comprehensions/f-strings), canonical_key ASCII-only
- ◐ lib.rs, main.rs — surface (CLI wiring is cli line)

## Real-run verification (this machine, bwrap 0.9.0)
- seccomp fork child: AF_INET socket EPERM, AF_UNIX ok, nnp=1 ✅
- bwrap workspace-write: inside write ✅, /etc write denied ✅,
  .git + missing-.codex (synthetic tmpfs mask) write denied ✅
- bwrap+seccomp network: python connect 1.1.1.1:53 denied ✅
- bwrap read-only: workspace write denied ✅
- danger-full-access: unwrapped ✅
- Note: fresh --proc mount is denied in this VM; proc-fallback
  retry (mount_proc=false) is what ran, matching upstream
  run_bwrap_with_proc_fallback. Interim deviation: filter is
  enforced via bwrap --seccomp fd until bin/main wires the
  codex-linux-sandbox inner stage (apply_seccomp_then_exec ready).
