# T6 sandbox coverage (depth round, 2026-12-23)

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
- ✅ linux_run_main.rs — run_main full sequence: clap parse
  (required --sandbox-policy-cwd, fd ranges, comma fds, help
  surfaces, clap error shape/exit 2), validation panics verbatim
  (exit 101), permission-profile JSON resolution (managed/
  disabled/external + legacy SandboxPolicy JSON) to policy +
  exact filesystem plan, inner stage (verify fd mounts, statm
  handoff, seccomp, supervisor fork + HUP/INT/QUIT/TERM
  forwarding + wait-status re-raise), full-write direct seccomp
  exec, outer stage (build_inner_seccomp_command order, launcher
  selection, proc preflight fallback, signal forwarding), legacy
  landlock path; STUB synthetic-mount registry, credential
  projection, proxy bridges/TUN (network-proxy track)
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
- ✅ bwrap.rs — warnings, PATH probe, host-modifiable candidate
  rejection (non-root cwd skip, policy-writable + host-writable
  candidate/ancestor replacement, sticky-bit rule) via
  find_executable_in_path_for_policy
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
  (variables/comprehensions/f-strings); canonical_key NFD + full
  case folding + NFD (Latin/Greek/Cyrillic tables)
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
  run_bwrap_with_proc_fallback.

## Depth round (2026-12-23, transcription only per user directive)
- Helper entry complete in codex_linux_sandbox.ml: arg0 dispatch
  predicates (alias + /proc/self/fd inner-exe-fd variant),
  run_main upstream order (outer bwrap -> inner helper seccomp ->
  supervisor/exec), so seccomp is applied by the helper stage,
  not bwrap --seccomp fd, once bin/main wires dispatch (below).
  run_sandboxed gains ?helper_program for the same order from
  in-process callers; without it the --seccomp fd interim remains.
- codex_domain_matcher.ml (new): network-proxy domain_matcher.rs
  transcription (DomainPatternSet, validated/canonical patterns,
  normalize_host, byte-glob match, IP-literal restriction incl.
  v4-mapped/NAT64 canonicalization) + connect decision (deny
  wins, allowlist must match) + compile_domain_lists over
  execpolicy compiled_network_domains. Proxy listeners/TLS/TUN
  stay network-proxy track (OCCX-054/067); no network testing
  this round per directive.
- bwrap filesystem_plan option: resolved profile entries drive
  exact read roots (full-read or restricted tmpfs-root), writable
  roots with protected subpaths, deny path/glob masks.
- Remaining STUBs: synthetic-mount registry/concurrent cleanup,
  sealed bundled-bwrap exec + sha256 verify, credential-file
  projection, daemon/helper socket mounts, managed-proxy bridges
  + transparent-TCP TUN/synthetic DNS, fd-pinned verify_pin
  TOCTOU, Starlark full eval, bash -lc literal lowering depth,
  windows/seatbelt backends (P2), spawn/PTY (tools line).

## Integrator wiring (bin/main, one dispatch)
At the very start of bin/main, before CLI parsing, dotenv, or
threads (arg0_dispatch_or_else order):

```ocaml
Codex_sandbox.Codex_linux_sandbox.dispatch_arg0 ();
(* normal CLI proceeds *)
```

- `dispatch_arg0 : unit -> unit` — returns unit for normal
  invocation; never returns when argv0 basename is
  `codex-linux-sandbox` or argv0 is `/proc/self/fd/<fd>` with a
  matching `--inner-exe-fd=<fd>` before `--`.
- `run_main : unit -> 'a` — the helper itself (also the entry a
  dedicated codex-linux-sandbox binary/symlink would call).
- `is_linux_sandbox_arg0 : string -> bool`,
  `is_inner_exe_fd_invocation : string list -> bool` — predicates
  if the integrator prefers to dispatch itself.
- Spawning sandboxed commands: pass the codex binary path as the
  helper executable with argv0 `codex-linux-sandbox`
  (Codex_sandbox_manager.prepare_linux already builds that argv
  and arg0); or in-process
  `Codex_linux_sandbox.run_sandboxed ~helper_program:<codex exe>
  ~policy ~sandbox_policy_cwd ~command_cwd command`.
- The helper must be readable/executable inside the bwrap
  filesystem view (upstream pins/mounts it; restricted-read
  profiles without a read root covering the binary will fail to
  exec the inner stage — same constraint upstream).
