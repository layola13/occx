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

## Continuation round (2026-12-23, transcription only, 12h hard rule)
No network/login/dialogue testing, no debugging, no bwrap real-run
this round; minimum compile sanity only
(`dune build -j 2 occx/lib/sandbox/codex_sandbox.cma`, passes).
New modules in this directory only; dune module list extended.

- codex_sandbox_integrity.ml (new): sandbox_integrity/{mod,
  finding,policy,request,contents}.rs — IntegrityFinding,
  PreparedPolicy (glob-deny local subset), FileContentsChecker
  new/check with verbatim wording; terminal_queries.rs byte
  machine (3 fixed queries + DEC private-mode); linux/
  route_reports.rs marker counting + socketpair open guard;
  spawn.rs types + backend selection + off-Windows wording;
  seatbelt/windows/bwrap-crate registration (P2, wording kept).
  STUB: ReadDenyMatcher symbolic expansion (protocol), async
  PTY/pipe spawn (tools line), seatbelt/windows backends.
- codex_linux_helper_mounts.ml (new): fd_mount.rs verify/take
  (verbatim errors, close-after-check), wslg.rs is_duplicate_root
  + mountinfo identity + ensure_supported_path verbatim (supersedes
  satellite approximation in codex_linux_sandbox), exec_util.rs,
  bazel_bwrap.rs candidate/runfiles, inner_exe.rs pin decision +
  argv splice, daemon_mounts.rs check_mounts pure mount-table
  walk (btrfs device aliasing, hidden-branch walk, mask paths,
  mountinfo escape decoding), helper_mounts.rs ExpectedMount
  JSON, MountSnapshot from_plan/digest (pure sha256), VerifiedMounts
  verify/recheck via statx stub, credential_file.rs shape/stdio/
  masked validation + verify_procfs + restrict_descriptors,
  credential_file_env.rs claim/read-validation/exec-env merge,
  sandboxing linux_credential_files.rs path_allowed/valid_source/
  sealed_file/stderr_matches/prepare wording, bundled_bwrap.rs
  candidates/digest parse+verify/sealed copy (8MiB bound),
  launcher.rs capabilities-from-help, selection decision,
  --as-pid-1 insertion, insert_mount_verification.
  STUB: Projection::apply tmpfs tree splice (bwrap planner
  binding), HelperMounts::prepare plan creation, credential
  prepare async proxy extraction (network-proxy), RLIMIT_FSIZE /
  MFD_EXEC seal variants, openat2 intermediate-symlink semantics
  (stub is O_PATH|O_NOFOLLOW).
- codex_linux_managed_proxy_routing.ml (new): proxy_routing.rs env-key
  spellings (PROXY_ENV_KEYS/PROXY_URL_ENV_KEYS; two broker key
  spellings not guessed, registered), is_proxy_env_key exact-case
  rule (supersedes satellite approximation), plan/extract/
  rewrite, route-spec JSON, activate validation, ConnectionSlots
  policy, accept/bind retry policy; proxy_lifecycle.rs
  send/receive listener via SCM_RIGHTS stub + validation wording,
  detach stdio, move_fd_above_stdio; managed_tcp_dns.rs Names
  (append-only synthetic v4/v6) + DNS wire answer (one question,
  no compression, label charset, ServFail at capacity);
  managed_tcp_pending.rs proc tcp/tcp6 keys + find_inode;
  managed_tcp.rs SOCKS5 greeting/CONNECT framing + reply
  validation, accept backoff policy; managed_tcp_stack.rs
  tcp_endpoints packet admission (v4 auth option, v6 hop-by-hop),
  session/transfer/poll-timeout policy; tcp_namespace.rs
  constants/id-map/capability decision; tcp_net_setup.rs dispatch
  splice, descriptor receive validation, resolver readable/mount
  decision. STUB: smoltcp drive loop, TUN/unshare ioctl sequence
  (C batch), bridge thread spawn + bidirectional copy wiring,
  attribution frame (network-proxy).
- codex_sandbox_launch.ml (new): policy_transforms.rs normalize/
  merge/intersect/materialize/effective/should_require (entry
  algebra over the projection types), launch.rs
  WrappedSandboxCommand native/shell-snapshot/into_* decisions,
  PreparedLaunchPolicy validation + helper-policy entries,
  linux_policy.rs LinuxBinding for_policy/needs_encoding, root
  encoding decision, bind_linux_paths (TMPDIR/HOME/deny-glob
  freezing, implicit tmpdir root), bind_linux_policy_environment
  ceiling/legacy decisions, manager.rs SandboxManager builders,
  select_initial/should_sandbox, transform validation sequence
  (runtime readable paths, helper-network refusal, Auto->Require
  upgrade, inherited-metadata refusal, MXC wording), linux.rs
  mode resolve, WSL1 guard, helper argv order, prepare flag
  insertion order, pinned self-helper argv rewrite.
  STUB: PermissionProfile typed form + resolve_access precedence
  beyond deepest-covering entry (protocol), PathUri convention
  inference beyond Posix/drive-letter, windows/macOS arms (P2).
- codex_execpolicy.ml parser: Starlark subset extended —
  variables, assignment/augmented assignment, f-strings,
  comprehensions (for/if clauses), string/list concat+repeat,
  indexing/slicing, comparisons/in, and/or/not, conditional
  expressions, tuples/dicts, int literals, len/str/repr/list/
  tuple/int/bool/range builtins. STUB: def/lambda, load(),
  for/if statement suites, string methods, full standard globals.
- codex_dangerous_command.ml: extract_bash_command exact shape
  ([shell;-lc|-c;script], zsh/bash/sh), literal-word rule
  (expansion/glob/escape characters), dynamic-word and
  redirection omission, assignment-prefix skip, substitution
  inner commands, parse_shell_lc_plain_commands word-only
  validation. STUB: tree-sitter error recovery, heredoc bodies,
  windows_dangerous_commands (P2).
- sandbox_stubs.c: sealed memfd, get_seals, close_range CLOEXEC,
  disable_process_dumping, open O_PATH|O_NOFOLLOW, fcntl get/set,
  SCM_RIGHTS send/receive listener, listener_info, loopback-up
  ioctls, statx mount identity, lstat identity. Shape follows
  ococ lib/spawn_stubs.c; no ococ sandbox code exists to reuse.

Remaining long tail (registered, not transcribed this round):
synthetic-mount registry/concurrent cleanup, bwrap.rs fd-pinned
verify_pin TOCTOU, credential Projection::apply tree splice,
daemon/helper mount plan binding, smoltcp TUN stack + namespace
ioctl C batch, proxy bridge threads, Starlark def/load/suites,
tree-sitter heredoc/error recovery, seatbelt (OCCX-057) /
windows+MXC (OCCX-058) backends, spawn PTY (tools line),
PROXY_ENV_KEYS broker key spellings (network-proxy track).

## Long-tail round (2026-12-23, transcription only, 12h hard rule)
No network/login/dialogue testing, no debugging, no bwrap/TUN
real-run this round; minimum compile sanity only
(`dune build -j 2 occx/lib/sandbox/codex_sandbox.cma`, passes).
All 27 STUB mentions in sandbox .ml files cleared (grep STUB
*.ml = 0); remaining items below are registered cross-line/P2
wiring, not stubs. New modules in this directory only; dune
module list extended.

- codex_synthetic_registry.ml (new): synthetic-mount registry
  semantics complete — SyntheticMountTarget/kind/identity,
  FNV-1a hash_path, registry root (canonical /tmp, symlink
  refusal, OnceLock), ensure_registry (0o700, euid/world-write
  trust check, umask tightening), lock_registry (single-link
  lock file + flock), planning acquisition (register_targets +
  may_mask gate, EROFS-no-registry peerless fallback), legacy
  registry detection + symlink fatal, registry read-only
  protection binds, find_active_marker (pid/euid/active scan,
  invalid-dir panic wording), active_synthetic_target (object
  -registry authentication vs legacy nlink-1 marker borrow),
  has_legacy_owner, peer-ancestor lifetime sharing, mask_empty
  shared-target adoption, mount_parent (fd-pinned O_PATH walk,
  no symlink following), write_marker (unlink + create-new),
  register_mounts (path-ordered planning, rollback fd, parent
  pinning, exclusive placeholder creation 0o600/0o700,
  pre-existing inode match, lease-flock ownership adoption,
  original-name recovery, synthetic/existing markers, hard-link
  lease, rollback release), release_targets (reverse order,
  active-marker checks, name validation, empty/single-link
  leaf rule, statat identity before unlinkat),
  cleanup_synthetic_mount_targets (lock-or-refuse wording),
  with_registrations bracket.
- codex_managed_tcp_stack.ml (new): smoltcp TUN drive semantics
  — IP/TCP wire codec (v4/v6, checksums, fragment/auth/hop-by
  -hop admission, opening-SYN predicate), tcp::Socket state
  machine (Closed/Listen/SynReceived/Established/FinWait1/2/
  Closing/TimeWait/CloseWait/LastAck, rx assembler with
  out-of-order delivery, window flow control, MSS egress,
  retransmission with RTO backoff, inactivity timeout,
  close/abort), any_ip interface (192.0.2.2/32 + ::1/128,
  default routes, ISS), Session pump (Pending/Open half-close
  semantics, transfer WouldBlock rule), run() drive loop
  (MAX_FLOWS listener allocation, readiness-probe dst check +
  owner capture, permit-gated upstream connect, 25ms pending
  poll cap, EINTR retry), tcp_namespace create binding,
  Relay prepare/serve sequence, accept_with_backoff loop,
  SOCKS5 connect (domain/literal destination, approval-wait
  linger-0 abort, reply validation, nonblocking handoff).
- codex_seatbelt_windows.ml (new, P2 surface): seatbelt types
  (profile, preparation error, policy/path parameters, unix
  -socket policy, proxy inputs, access roots), SBPL templates
  verbatim (base/network/preferences/platform-defaults + TLS
  trust), unix-socket/network/access policy builders,
  protected-metadata regex, unreadable-glob -> Seatbelt regex
  translation + ancestor unlink denies, daemon protection
  policy, scratch paths/read roots, writable-root symlink
  validation wording, create_seatbelt_command_args assembly
  (section order, protected ancestors/entries, fcntl 80/110
  deny, TIOCSTI deny, -D parameter rendering), backend prepare
  profile selection, credential-file protection (16-file cap,
  single-hardlink rule, symlink-ancestor rejection with system
  alias exception, parameter collision wording); windows types
  (session policy, filesystem overrides, sandbox level/type,
  proxy routing), overrides resolve decision sequence
  (restricted-token vs elevated, refusal wording verbatim,
  reopened-descendant check), MXC report bits/first-report,
  helper-metadata outcome, prepare shape. Platform session
  spawn stays P2 (OCCX-057/058).
- codex_mount_projection_policy.ml (new): verify_pin + restriction
  case-fold kernel check + MountSources pinning;
  windows_dangerous_commands (PowerShell opaque/literal
  classification, independence predicate, CMD segments,
  GUI-launch, URL detection, force-delete cmdlet) + heredoc
  body stripping; ExecPolicyManager (layer policy-file load,
  current/snapshot, amendment/network persist-then-reload,
  approval-requirement decision); host-bridge bidirectional
  copy + spawn; spawn pipe/PTY; ReadDenyMatcher symbolic-root
  expansion + fail-closed prepared matcher; resolve_access
  precedence (deepest, most-restrictive-at-depth, deny-glob
  override); credential Projection::apply tmpfs tree splice;
  HelperMounts::prepare; credential-files prepare sequence;
  bundled seal RLIMIT_FSIZE + MFD_EXEC bound.
- codex_execpolicy.ml parser: def/lambda (defaults, recursion,
  captured env), load() (builder merge + symbol import),
  for/if/elif/else suites, return/break/continue/pass,
  string/list/dict methods, standard globals (sorted/reversed/
  min/max/abs/type/fail/print/zip/enumerate/all/any/dir).
- sandbox_stubs.c: openat/mkdirat/unlinkat/flock/fchmod/
  fstatat-identity/process-is-active/RLIMIT_FSIZE/MFD_EXEC
  sealed memfd, tcp_namespace_create (unshare NEWUSER|NEWNET,
  id maps, TUNSETIFF codextun, loopback up, ifaddr/netmask,
  v4+v6 default routes, DNS 127.0.0.53:53 binds, no_new_privs,
  capability drop to SETFCAP iff uid 0), openpty. Shape follows
  ococ spawn_stubs.c/pty_stubs.c; no ococ sandbox code exists
  to reuse (platform/which + JSON value shapes only, earlier
  rounds).

Remaining registered wiring (not sandbox transcription):
bin/main dispatch + helper_program wiring (integrator),
network-proxy attribution/bridge executor + credential proxy
extraction callbacks (OCCX-054/067), protocol PermissionProfile
typed form + PathUri convention inference beyond Posix/drive
-letter (protocol line), guardian review (core line),
tree-sitter error recovery + PowerShell tree-sitter lowering
(registered; opaque classification is the upstream fallback),
seatbelt/windows/MXC session spawn on platform (P2
OCCX-057/058), PROXY_ENV_KEYS broker key spellings
(network-proxy track).

## Round 3 (2026-12-23, transcription only, 12h hard rule)
No network/login/dialogue testing, no debugging, no bwrap real-run;
minimum compile sanity only
(`dune build -j 2 occx/lib/sandbox/codex_sandbox.cma`, passes).
Net +2,136 lines .ml in this directory; STUB mentions in sandbox
.ml remain 0. Guardian-review, network-proxy attribution and
platform session-spawn registrations from the list above are
transcribed below; what remains is host/platform execution.

- codex_guardian_review.ml (new): guardian automatic-review
  semantics — ApprovalsReviewer (auto_review/guardian_subagent
  alias), GuardianScope coverage mapping, assessment JSON parse
  (strict + prose-wrapper recovery, scored p_deny threshold arm,
  outcome defaults, verbatim errors), output schema + contract
  prompts, outcome/error taxonomy + failure reasons, session
  outcome into_assessment, ReviewDeadline, routing approval
  matrix (routes_approval_policy_to_guardian, require_fresh_review,
  contributor Reviewed/Allow/AskUser/None matrix, full-access and
  missing-action fail-closed arms, cached-approval gates,
  cancellation-forces-Abort), core host-constraint derivation
  (require_guardian, encrypted-MCP full-access carve-out,
  synchronous-review seed + serving-assessment freshness, timing
  call-id), validate wording, completion conversion with denial
  wording verbatim (render_guardian_rejection, review-failure /
  stale-authorization instructions, timeout / input-budget /
  failed-closed arms, warning line, analytics/terminal status),
  retry eligibility matrix (error-info + HTTP status family),
  backoff 200ms*2^n jitter + deadline cap + stale-auth yield,
  run_with_retry accumulation, denial reconsideration
  (provisional denial, recovered denial, disposition rollback),
  rejection circuit breaker (3/10 standard, 1/1 cyber, window 50),
  failed-review feedback status selection + 4MiB bound, blocking
  interval accounting, RecentAutoReviewDenials (denied-only,
  dedup, cap 10) + action_summary, /approve one-retry flow
  (popup wording, one-shot take, approve_guardian_denied_action
  injection shape; retry still goes through auto-review).
  Registered host execution: reviewer session inference/prompt
  assembly/evidence (core+provider lines), GuardianScope MCP
  connector resolution + CodexErrorInfo typed form (protocol).
- codex_proxy_attribution.ml (new): network-proxy attribution
  remaining — frame codec (magic \0CDXPXY1, u16 BE length
  1..=128, 3s timeout, peek-commit read semantics, verbatim
  errors + io kinds, UTF-8 validation), execution registry
  (register-once, unregister revokes file credentials,
  for_execution_token / for_environment_id bound state),
  BindConnectionAttribution decision (unknown token / environment
  mismatch PermissionDenied), for_execution decisions
  (already-scoped refusal, fallback decider fill,
  managed_allowed_domains_only drops decider), credential-file
  scope errors, process log metadata, reasons.rs constants,
  responses.rs blocked header/message wording + 403 shape.
  Registered: proxy listeners/TLS/MITM executor (OCCX-054/067).
- codex_session_spawn.ml (new): platform session spawn —
  spawn.rs completion (Windows session request construction from
  SpawnRequest, missing-request/codex_home/UTF-8 wording,
  unified_exec elevated-vs-legacy selection with managed-network
  / restricting-SID refusals), seatbelt session command surface
  (/usr/bin/sandbox-exec, P2 OCCX-057), MXC first-report bits +
  metric names/outcomes (P2 OCCX-058), linux helper session
  contract (outer/inner/full-write stages, supervisor signal set,
  seccomp-in-process rule), exec-server local_process semantics
  (retention/channel constants, start validation order + wording,
  telemetry tool-call-id filter, spawn-failure classification,
  already-exists/start-cancelled/unknown/starting wording,
  stdin_open rule, output-stream naming, accepted stdin write-id
  dedup bound 4096, write status matrix, retained-output read
  seq/byte-cap rule, watch_exit -1 default + metrics outcome +
  20ms drain + sandbox-denial classification gate, closed-once
  rule, method names process/exited|closed, network/policyDecision).
  Registered platform execution: seatbelt/windows/MXC session
  spawn on platform (P2), PTY/pipe spawn executor (tools line),
  exec-server RPC/session wiring (appserver/exec-server lines).

Remaining registered wiring (not sandbox transcription):
bin/main dispatch + helper_program wiring (integrator),
network-proxy listener/TLS/MITM executor + credential proxy
extraction callbacks (OCCX-054/067), protocol PermissionProfile
typed form + PathUri convention inference beyond Posix/drive
-letter + GuardianScope MCP resolution (protocol line), guardian
reviewer session inference/evidence (core+provider lines),
tree-sitter error recovery + PowerShell tree-sitter lowering,
seatbelt/windows/MXC session spawn on platform (P2
OCCX-057/058), PROXY_ENV_KEYS broker key spellings
(network-proxy track).

## Round 4 (2026-12-23, transcription only, 12h hard rule)
No network/login/dialogue testing, no debugging; minimum compile
sanity only (`dune build -j 2 occx/lib/sandbox/codex_sandbox.cma`,
passes). Net +3,652 lines .ml in this directory (6 new modules);
STUB mentions in sandbox .ml remain 0. Every registered long-tail
item from round 3 is transcribed below; what remains is host/
platform execution and integrator wiring, not semantics.

- codex_platform_spawn.ml (new): seatbelt/windows/MXC session
  spawn full semantics — spawn.rs decision incl. platform arms
  (session request construction, overrides defaults, verbatim
  missing-request/codex_home/UTF-8/off-platform wording),
  SandboxTransformError wording, seatbelt session argv
  (sandbox-exec -p/-f, -D parameters, --), unified-exec backend
  selection refusals (managed networking / restricting SID /
  restricted read-only / deny-read require elevated), legacy +
  elevated ConPTY/runner error wording, MXC argv + managed-network
  validation, env transport host keys, availability probe rule,
  spawn exit-code taxonomy (1_000_001..1_100_000+win32), policy
  error taxonomy, fs-policy stage order, off-platform prepare
  refusals. Linux-inert, wording verbatim.
- codex_network_proxy.ml (new): network-proxy executor semantics
  — PROXY_ENV_KEYS broker spellings resolved
  (CODEX_NETWORK_PROXY_CREDENTIAL_BROKER_ACTIVE,
  CODEX_NETWORK_PROXY_BROKERED_CREDENTIALS) + full env tables,
  is_managed/strip/apply overrides (incl. macOS GIT_SSH_COMMAND),
  config defaults + bind clamping, builder/listener reservation
  (ephemeral, Windows bounded-port fallback), run() plan +
  refusals, reasons, HTTP CONNECT validation order + MITM mode
  selection + mitm_required block, SOCKS5 reply/policy surface,
  MITM state bounds (inspect off, 4096, 32 review slots, 10s),
  upstream-client rule, credential destination + placeholder
  matching, managed-CA artifacts/CA env keys, credential-broker
  extraction bounds + verbatim errors + validation order, masking
  modes, shell-startup credential classification. No socket
  opened; decisions only.
- codex_shell_lowering.ml (new): tree-sitter error recovery
  fail-closed contract (ERROR/missing nodes -> opaque) with bash
  CST allowlists, word-only sequence scan (leading/doubled/
  trailing operator, empty pipeline segment, assignment prefix,
  control keywords, dynamic words reject), literal extraction,
  PowerShell lowering verbatim (unicode aliases, #requires,
  --flag=value masking positions, single/double/bare word rules,
  backtick escapes, attached-parameter + numeric rejections,
  using/empty-word refusals). ococ has no tree-sitter binding;
  grammar binding registered, shape semantics transcribed.
- codex_guardian_session.ml (new): GuardianScope MCP resolution
  (node_repl/cua_repl, codex_apps+browser connector, tool-name/
  namespace rules, multi-agent NativeTool), GuardianModelPolicy
  (review_mode, scoring, disable_scoring, initial CUA, legacy
  bit), reviewer session identity + cache-key override, review/
  planned action kinds, context mode/policy + parent-compaction
  decision, evidence retention bounds (trusted skills 16/2048,
  review bytes 4MiB, elastic vs fixed), evidence-change sequence,
  sender exchanges, prompt truncation bound.
- codex_permission_profile.ml (new): PermissionProfile typed form
  (Managed/Disabled/External, built-in ids, default, read-only/
  workspace-write constructors, intersect_with_read_only,
  materialize_project_roots, inherited-metadata/workspace-root
  predicates, legacy label/template error, tagged + legacy serde
  shapes) + PathUri (parse validation + error wording, opaque
  bad-path fallback, convention inference incl. UNC/drive/opaque,
  identity case-folding, parent/ancestors/starts_with/overlaps/
  relative/join/join_descendant, device names, home-relative).
- codex_local_process.ml (new): exec-server local_process
  remaining — process table, start validation order + RPC error
  kinds, telemetry id filter, spawn-failure classification,
  start-cancel race, child_env/metadata/policy projection,
  read/write/signal/terminate decisions, output append +
  retention eviction, exit/close publication rules, shutdown +
  prewarm decisions, audit protocol mapping.

Remaining registered wiring (not sandbox transcription):
bin/main dispatch + helper_program wiring (integrator), listener
task/PTY/RPC host execution for the decision surfaces above,
tree-sitter grammar binding, seatbelt/windows/MXC session spawn
on platform (P2 OCCX-057/058), reviewer inference (core/provider).

## Round 5 (2026-12-23, transcription only, 12h hard rule)
No network/login/dialogue testing, no debugging, no bwrap real-run;
minimum compile sanity only (`dune build -j 2
occx/lib/sandbox/codex_sandbox.cma` + selftest exe compile, pass;
selftest not run). Net +3,187 lines .ml in this directory (2 new
modules + selftest checks); STUB mentions in sandbox .ml remain 0.

- codex_mount_planner.ml (new): create_filesystem_plan ordering
  core with injected probe (no host fs access in the planner;
  host_probe supplied) — physical denials via resolve_denied_path/
  protected_link_paths (symlink chain Entry protection, cycle,
  40-link cap, missing-suffix retention, parent-traversal fatal,
  trailing-slash directory requirement), writable roots grouped
  by canonical mount root (aliases share one bind, BTree order),
  restricted-read bootstrap (missing skip, platform defaults,
  explicit "/" collapse, symlink-alias grant retention, alias
  denial copies, deny-covered/protected-metadata/replaced skips,
  overlay /dev/null reservation, finish_reads hidden-group drop),
  unreadable-ancestor masks before writable binds, per-root
  parent --dir recreation under masking ancestors, root-bind
  dev/shm recreate, ancestor pin binds, read-only carveouts
  (plan_read_only_mount first-missing synthesis, parents/
  missing_parents, nested-root deferral, writable-symlink fatal,
  transient empty metadata, source-moved/changed fatals),
  registry protection before deny masks, covered-deny skip with
  traversal exception, rootless masks, WSLg/WSL-interop/proc
  tail (fresh-proc deny fatal), synthetic-root remount-ro seals;
  plus ProcAccess::mask, SyntheticMountTarget identity/kind
  match, mask_denial synthesis (EmptyFile vs EmptyDirectory,
  peer adoption, live-bind exemption), append_existing_unreadable
  mode 0 vs 0o111 + parent dirs before seal, finish_bind daemon
  masks, validate_mount_source UTF-8/reopening, allows_reopening
  (deepest rule, Read<Write<Deny), check_restriction_case
  kernel-compare decision + hard-link exception, verify_pin
  decision, read_destination link resolution (41-expansion ELOOP,
  /dev/ptmx), expand_globs assembly (8192 cap, canonical target
  addition, split_glob_pattern root refusal, override spelling).
  Representation note: pinned binds carry canonical source path +
  probe identity; fd registry/lifetime stays in
  Codex_synthetic_registry/Codex_mount_projection_policy (no ococ mount
  planner exists to reuse).
- codex_seccomp_domain_policy.ml (new): seccomp architecture differences
  (aarch64 syscall table + AUDIT_ARCH, no x32 there, unsupported
  arch wording, BTreeMap insert-replace/sorted rule map, filter
  decision simulation incl. arch-mismatch EPERM and Dword
  truncation, mode unconditional-deny invariants); network
  domain-allow semantics (is_non_public_ip v4 CIDR fallbacks +
  v6/NAT64/v4-mapped canonicalization, is_private_network_ip,
  numeric_host_address WHATWG shortened/integer/octal/hex forms,
  loopback/local-literal/NO_PROXY bypass spellings, DomainPattern
  **./*./exact constraint algebra, DialPolicy for_target root-dot
  + SOCKS5 literal matching, non-public target gate + attempts
  BLOCKED/DIALED audit decision); execpolicy
  preserves_managed_requirements + can_weaken_fallback (overlap
  spellings, folded-coverage rule), shlex split byte-exact
  variant; dangerous-command precision table (forced-rm
  spellings, wrapper-depth boundary, rm force boundaries);
  platform spawn argv0/fd protocol (linux_pid_namespace parse,
  fd_mount FD:DEST claim-once/identity verification wording,
  exec_util panic wording, inner_exe pin_if_visible decision +
  argv splice); seatbelt daemon protection policy + scratch
  roots and windows MXC report/metric registration (P2).
- codex_sandbox_selftest.ml: pure round-5 checks appended
  (compile-checked only this round).

Remaining registered wiring (not sandbox transcription):
bin/main dispatch + helper_program wiring (integrator), fd
registry binding for planner pinned binds (synthetic registry),
listener task/PTY/RPC host execution, tree-sitter grammar
binding, seatbelt/windows/MXC session spawn on platform (P2
OCCX-057/058), reviewer inference (core/provider).

## Round 6 (2026-12-23, transcription only, 12h hard rule)
No network/login/dialogue testing, no debugging, no platform
real-run (macOS/Windows P2 semantics only); minimum compile
sanity only (`dune build -j 2 occx/lib/sandbox/codex_sandbox.cma`
+ selftest exe compile, pass; selftest not run). Net +3,823
lines .ml in this directory (2 new modules + selftest checks);
STUB mentions in sandbox .ml remain 0.

- codex_guardian_transcript.ml (new): guardian transcript
  semantics — TranscriptFormat (line/json) + TruncationPolicy
  approx accounting (4 bytes/token, ceil, saturating),
  truncate_text prefix/suffix + omission marker (marker returned
  whole under tiny budgets, UTF-8 boundaries), entry kinds /
  role / author attribution, TranscriptRecord rendering (JSON
  stable field order author/index/label/retained_source_order/
  text, line "[n] label: text", quoted audio/hook lines with
  escape_debug spelling incl. U+2028/2029, retained-source-order
  re-prefixed lines, sync framing/sync_bytes, replace-text
  refresh), TRANSCRIPT_JSON_INSTRUCTIONS verbatim, cursor
  full/delta selection with fallback, section registry order +
  history scopes + SectionError wording, collection attribution
  (developer approval vs hook parts, compaction-summary as
  assistant, protected assistant phase rule, proposed-call
  placeholder, native multi-agent namespace gate, tool-output
  selected-exec/node-repl/generic labels, enclosing-call
  promotion), sync/async profiles (5k/1k/20k/10k/40 and
  2k/1k/10k/10k/40), fixed entry caps + native omission rule +
  removed-byte accounting, prepare_transcript assembly (sync
  recent-retention, async TranscriptWindow chunked eviction
  pools, elastic deferral, omission note sync-only, newest-5
  tool promotion, per-item/holistic truncated-byte maps),
  heartbeat replay references, budget metrics/buckets/elastic
  section limits + synchronous elastic policy + validation
  wording, composition framing (sync/async full/delta intros +
  transcript markers), section position/id order, delivery
  coalescing rules, enforcement candidate removal order +
  request_budget errors, enclosing-call admission text,
  prior-review record format (fragment markers, intro,
  correlation/action/rationale/body caps 100/350/250/800,
  closing-tag escape, decision scope sentence), developer
  envelope wire bytes, failed-review retention (64/8/8MiB,
  per-thread + global eviction, JSONL attachment, merge/dedup),
  checkpoint envelope shape, guardian-v2 async config/profile
  derivation + classification truncation accounting, shadow
  transcript selection/skip-update/admission outcomes.
- codex_spawn_exec.ml (new): platform spawn execution
  semantics — sandboxing spawn dispatch (tty > stdin_open,
  windows restricted-token arm + off-platform wording, session
  request construction), core spawn_child (env construction
  order, CODEX_SANDBOX_NETWORK_DISABLED, stdio policy,
  kill_on_drop, pre_exec detach/parent-death/macOS fd sweep),
  child_command contract (process/descriptor/fallback/drop
  policies, NUL validation wording, preserve_fds filter,
  native-vs-Tokio selection per platform), posix_spawn
  parameters (SETSID linux 0x80/macOS 0x0400, SETPGROUP,
  SETSIGDEF SIGPIPE, CLOEXEC_DEFAULT, file-action order,
  fallback refusal taxonomy, child-PATH search + continue
  errnos, child_fd floor 3), exit semantics (128+signal, -1,
  portable status, pid ownership/ECHILD, reaper batch 64/10ms),
  process-group signaling (detach EPERM fallback, parent-death
  race, macOS member retry order, pidfd group termination),
  pipe spawn spec + Windows job race/warnings, PTY spawn
  (program resolution, portable-status rule, SHELL injection,
  openpty wording, configure_child_terminal signal set,
  close_inherited_fds_except linux close_range gaps/macOS
  proc_pidinfo/other-unix variants, PtyIo EOF bytes), Linux
  spawn helper (argv, 8MiB env transfer, report prefix/errno
  protocol, dispatch validation, exit 127 no diagnostics),
  ProcessHandle semantics (resize wording, graceful 50ms,
  driver exit -1), Windows input normalizer (CRLF collapse,
  BS->DEL), Job Object (limit flags, suspended spawn flags,
  assign/resume NTSTATUS wording, background fallback,
  terminate_and_wait rescan), ConPTY (build >= 17763, resize
  quirk, attribute list 0x2000D/0x20016, creation flags,
  cwd/ComSpec/PATHEXT resolution, env block, append_quoted
  command-line quoting, WinChild exit/preserve semantics),
  windows-sandbox spawn_prep order + capability-SID refusal,
  env.rs (null-device NUL, pager defaults, PATH inheritance,
  no-network defaults + denybin stubs + PATHEXT reorder),
  process.rs CreateProcessAsUser flags + pipe order/wording,
  proc_thread_attr handle/job/pseudoconsole/desktop-app,
  launch payload env threshold 24000 UTF-16, stdio bridge
  chunk 8KiB, macOS seatbelt + Linux helper execution arms.
  P2 arms are parameter semantics only, never executed here.

Remaining registered wiring (not sandbox transcription):
bin/main dispatch + helper_program + spawn-helper registration
wiring (integrator), host execution of the decision surfaces
above (history snapshots, reviewer inference, PTY/pipe tasks,
seatbelt/windows/MXC session spawn on platform OCCX-057/058),
tree-sitter grammar binding.

## Round 7 (2026-12-23, transcription only, 12h hard rule)
No network/login/dialogue testing, no debugging, no platform
real-run (macOS/Windows P2 semantics only); minimum compile
sanity only (`dune build -j 2 occx/lib/sandbox/codex_sandbox.cma`
+ selftest exe compile, pass; selftest not run). Net +3,252
lines .ml in this directory (2 new modules, execpolicy evaluator
corners, selftest checks); STUB mentions in sandbox .ml remain 0.

- codex_helper_stage_order.ml (new): platform spawn execution
  order deepened — run_main preamble validation order as a
  first-failure decision (descriptor distinctness/takes and
  inner-exe close before cwd identity; transparent-TCP shape
  before empty command; verify-fd-mount inner-only before
  inner/legacy incompatibility; credential procfs before profile
  resolution before legacy full-write before credential
  projection; panic 101 vs bwrap-build-error 1 vs plain 1 vs
  clap 2), stage selection (inner > full-write-direct, skipped
  under managed networking > outer bwrap > legacy), seccomp
  mode selection (managed forces filter, proxy-routed only with
  grants, VM-socket fallback) and timing anchors (outer: none,
  bwrap mounts first; inner: proxy activation before seccomp,
  Relay::prepare after, fork last so supervisor/relay/command
  all filtered; full-write/legacy: in-process before exec),
  inner stage step order (statm launcher-death 128+SIGKILL,
  fd-mount verify, capability emptiness, credential env before
  proxy claim, readiness byte, inherit-pid relay fork/setpgid/
  kill ordering vs in-supervisor serve), outer stage order
  (proxy prepare before argv, launcher selection before proc
  preflight, preflight gate + failure-text matcher + 64KiB cap,
  registry lock dropped before fork, EMFILE hint), supervisor
  chain proxy -> mount-cleanup -> bwrap with per-layer
  track_launcher statm accumulation and insertion index, inner
  argv construction + index-1 flag insertion order, argv0 splice
  vs overwrite, route marker P/F/R + host-access W/S/U bytes,
  signal forwarding (group then pid), exit_with_wait_status;
  managed proxy wiring (prepare decision order + wording/kinds,
  route planning per-entry outcomes, loopback endpoint/default
  ports, activate claim-once/fd/ready/env-rewrite/SOCKS-bridge
  decisions, bridge thread start + private-fd fallback, accept
  EMFILE retry, connection-slot try vs blocking by routing,
  attribution frame before bytes, copy shutdown 1s flush);
  domain allowlist wiring (execpolicy compiled domains ->
  configured decision deny > review-demotes-allow > allow incl.
  numeric-IP restriction, evaluate order with decider only on
  NotAllowed + Approved recheck demotion + audit source/reason +
  DialPolicy only on allow, dial-time resolved/non-public gate
  + attempts BLOCKED/DIALED audit condition, DialPolicy target
  matching); seatbelt/windows/MXC P2 registration table (stage
  order, enforcement timing analogue, off-platform wording,
  transcribed-in pointers; OCCX-057/058).
- codex_starlark_value_semantics.ml (new): execpolicy Starlark
  evaluation corners as pure semantics — floor div/mod, bitwise
  ops + precedence table, int literal forms/underscores,
  type-strict equality (True != 1), ordering comparability,
  hashability, membership, short-circuit and/or/conditional and
  chained-comparison evaluation order (thunk forms), codepoint
  string len/index/slice with step normalization, escape
  decoding table, repr escaping, percent-format and f-string
  format-spec/conversion, string method corners (split/rsplit
  maxsplit + multi-char sep, strip char set, replace count,
  startswith tuple, removeprefix/suffix, partition), list/dict
  mutation + frozen rules, dict upsert/pop/setdefault order,
  argument binding (positional/keyword/star-args/star-star,
  duplicate/unknown/missing) with the three policy builtin
  signatures, call unpacking, tuple unpack, augmented operator
  set, comprehension clause order + iterable forms, range/
  sorted/min/max/zip/enumerate corners, int base parsing, load
  spec + frozen/idempotent rules, PolicyParser::parse order
  (pending-validation snapshot, not_match before match) and
  per-builtin evaluation order.
- codex_execpolicy.ml evaluator corners backfilled: floor
  division/modulo, bitwise | ^ & << >> and unary ~, not-in,
  slice step (list/tuple/string codepoints), hex/octal/binary
  literals, triple-quoted strings, raw strings (no escape
  processing), extra escapes (a/b/f/v/x), codepoint len, method
  corners (multi-char split + maxsplit, strip chars, replace
  count, startswith/endswith tuple, removeprefix/suffix,
  partition/rpartition), augmented assignments (-= *= /= //=
  %= |= ^= &= <<= >>=), keyword arguments in user-function
  calls (duplicate/unknown/missing errors) and sorted(reverse=)/
  enumerate(start=).
- codex_sandbox_selftest.ml: pure round-7 checks appended
  (compile-checked only this round).

Remaining registered wiring (not sandbox transcription):
bin/main dispatch + helper_program + spawn-helper registration
wiring (integrator), host execution of the decision surfaces
above (fork/exec/supervisors, proxy bridges, PTY/pipe tasks,
seatbelt/windows/MXC session spawn on platform OCCX-057/058),
tree-sitter grammar binding, Starlark dict comprehension +
eager-branch evaluation in the interleaved parser (specified in
codex_starlark_value_semantics, parser restructure deferred).

## Round 8 (2026-12-23, transcription only, 12h hard rule)
No network/login/dialogue testing, no debugging, no platform
real-run (seatbelt/windows/MXC P2 semantics only, OCCX-057/058);
minimum compile sanity only (`dune build -j 2
occx/lib/sandbox/codex_sandbox.cma` + selftest exe compile,
pass; selftest not run). Net +1,770 lines .ml in this directory
(1 new module 1,705 + selftest checks 65); STUB mentions in
sandbox .ml remain 0. Only occx/lib/sandbox/ touched; bin/main
not edited (wiring table only), no git commit/push.

- codex_platform_spawn_pipeline.ml (new): live execution wiring
  semantics, sandbox side. (1) Helper-stage dispatch order
  table for bin/main (arg0/src/lib.rs): token scrub
  (OSC7577_TOKEN/PROGRAM_RESUME_TOKEN) -> Linux spawn-helper
  init -> inner-exe-fd -> argv0 linux-sandbox/apply_patch ->
  argv1 MXC/arg0-exec(unix)/fs/windows-wrapper(windows)/
  core-apply-patch -> dotenv (CODEX_ filtered) -> PATH aliases
  + guard -> register_self_helper -> codex-main thread/runtime
  -> CLI; classify_invocation decision, cfg gates (MXC/fs arms
  compiled everywhere, exec-helper unix-only, wrapper
  windows-only), never-returns arms, core-apply-patch exit
  semantics, Arg0DispatchPaths; integrator table marking only
  the linux helper arm + CLI present in bin/main today.
  (2) Platform selection (get_platform_sandbox/select_initial
  with MXC availability recorded first/should_sandbox) and
  SandboxManager::transform full step order as first-failure
  decision (fs-helper managed-network, route binding,
  policy resolve, backend select, inherited-metadata,
  fs-helper-no-backend, windows managed-network-elevated,
  native early return, backend dispatch gates incl. MXC
  availability-before-route and off-Windows token passthrough),
  SandboxTransformError Display/source/cfg verbatim (full
  prefixed wording), runtime-readable-paths, sandbox_exe/
  native_program candidates, prepare_native_sandbox order.
  (3) WrappedSandboxCommand spawn/into_command_request/
  into_direct_command refusal order + shell-snapshot gate;
  spawn_process arm order over Codex_platform_spawn plan.
  (4) Seatbelt live arm (OCCX-057): profile kind by operation,
  prepare -> /usr/bin/sandbox-exec argv -> plain spawn, no
  session object. (5) Windows token prepare three branches
  (fs-helper wrap / store session / caller-launcher no-op with
  its spawn-time missing-request consequence),
  wrap_windows_file_system_helper step order, wrapper setup-env
  allowlist + registered-core env rewrite. (6) Windows wrapper
  (OCCX-058): create-args argv order incl. desktop selection
  branches and conditional-flag order, env-transport threshold
  24,000 UTF-16 + --launch-payload-env, parse error/required-
  field order, wrapper main runtime/exit/stdio-forward
  semantics; unified-exec elevated/legacy refusal order and
  legacy dropped fields. (7) MXC live arm (OCCX-058): prepare
  order + first-report metrics, create_command_args order,
  run_main exit semantics (1000001 prepare / 1 wait / child
  code), spawn_exit_code diagnostic table + PSEC HRESULT
  shape. (8) Per-backend full pipeline table (transform ->
  wrapped exit -> spawn arm -> enforcement point -> helper
  re-entry arm) and per-upstream-module tick list.
  Reuse: Codex_platform_spawn (host_platform/spawn plan/session
  shape), Codex_sandbox_manager (sandbox_type),
  Codex_helper_stage_order (P2 registrations),
  Codex_seatbelt_windows/Codex_linux_sandbox shapes; ococ
  checked -- pty.ml/tool_bash.ml carry opencode semantics
  (CONTRACT section 6), no arg0/seatbelt/windows/MXC code to
  carry over, noted in module header.
- codex_sandbox_selftest.ml: pure round-8 checks appended
  (compile-checked only this round).
- dune: codex_platform_spawn_pipeline added to codex_sandbox modules.

Remaining registered wiring (not sandbox transcription):
bin/main section-1 table wiring (integrator), host execution
of the arms above on platform (macOS seatbelt OCCX-057,
Windows restricted-token/elevated/MXC OCCX-058),
windows-sandbox setup/ACL/token/desktop host mechanics, MXC
native/policy/transport internals, arg0 PATH-alias filesystem
mechanics, tree-sitter grammar binding.

## Round 9 (2026-12-23, transcription only, 12h hard rule)
No network/login/dialogue testing, no debugging, no platform
real-run (seatbelt/windows/MXC P2 semantics only, OCCX-057/058);
minimum compile sanity only (`dune build -j 2
--build-dir /tmp/occx-r9-sandbox occx/lib/sandbox`, pass;
selftest compile-checked, not run). Net +1,753 lines .ml in
this directory (1 new module 1,710 + selftest checks 43);
STUB mentions in sandbox .ml remain 0. Only occx/lib/sandbox/
touched; bin/main not edited (registration table only), no
git commit/push.

- codex_platform_host.ml (new): platform spawn host-execution
  semantics behind the round-8 arms. (1) Seatbelt host
  (OCCX-057): operation->profile/sockets, mem::take command
  semantics, SeatbeltPreparationError mapping, /usr/bin-only
  exec, plain-spawn handoff facts, off-macOS wording.
  (2) Windows setup (OCCX-058): sandbox/bin/secrets dirs,
  marker/users files, singleflight shared-error semantics,
  is_elevated wording, elevated setup + provisioning +
  refresh step orders, setup-exe launch/verify/clear-error
  wording, sensitive write-root filter, offline proxy ports,
  quote_arg, setup-exe candidates. (3) ACL: handle-based
  edit order, root refusal, ACE scopes, verbatim contexts/
  errors. (4) Token: restricted-token flags/access mask,
  world/LocalSid, token_groups bounds, logon SID extraction,
  capability-SID refusal, default-DACL OWNER RIGHTS rule,
  creation order. (5) Desktop: DesktopPolicy sharing key,
  elevated/legacy policy construction order, shared-cache
  poison/reuse/create, name validation + OpenDesktopW,
  participant access exclusions, create steps. (6) spawn_prep
  legacy/elevated order + capability refusals. (7) MXC
  internals: availability OnceLock probe, transport host-key
  pinning + decode scrub/clear, prepare phase-log order,
  volume roots mask/UNC, implicit-read remote rule,
  same_final_directory NT-name decision, platform roots
  COM/known-folder order + HRESULT wording, PolicyError
  taxonomy verbatim, temp-path materialization, deny-parent
  .chatgptcreated sentinel mechanics, build_request
  first-failure order, volume materialize/prune/expand
  rules, grant-collection retain rules, network/UI/
  containment assembly, env split, native launch/wait.
  (8) arg0 PATH-alias FS mechanics: non-fatal warning +
  fallback PATH order, temp-home validation wording,
  prepare_aliases_in_home order (per-OS tmp root, 0o700,
  janitor, codex-arg0 tempdir, .lock try_lock), alias names
  per platform, Windows .bat script + %~dp0 relative path,
  PATH prepend separators, janitor stale-entry rules
  (rename-while-locked unix / drop-handle windows, first
  error retained), try_lock_dir outcomes incl. sharing
  violation 32, guard lifetime. (9) tree-sitter grammar
  binding contract (bash/PowerShell crates, parser lifecycle,
  no-tree/ERROR fail-closed, C symbol surface; grammar tables
  registered for host injection). (10) bin/main section-1
  sandbox-side registration rows (arm/spelling/cfg/owner
  module/never-returns/exit/wired-today) + invariants.
  Reuse: Codex_platform_spawn host_platform, Codex_live_
  spawn_wiring helper_arm, seatbelt policy text in
  Codex_seatbelt_windows, lowering wording in
  Codex_shell_lowering; ococ checked -- no seatbelt/windows/
  MXC/arg0-alias/tree-sitter code to carry over (pty/tool_bash
  opencode semantics, CONTRACT section 6), noted in header.
- codex_sandbox_selftest.ml: pure round-9 checks appended
  (compile-checked only this round).
- dune: codex_platform_host added to codex_sandbox modules.

Remaining registered wiring (not sandbox transcription):
real platform execution of the arms above (macOS seatbelt
spawn OCCX-057; Windows setup helper/ACL/token/desktop/MXC
SDK calls OCCX-058), bin/main section-1 wiring (integrator),
tree-sitter C grammar binding + table extraction, host error
wording byte-verify on platform post-hard-rule.

## Round 10 (2026-12-23, transcription only, 12h hard rule)
No network/login/dialogue testing, no debugging, no platform
real-run (seatbelt/windows/MXC P2 semantics only, OCCX-057/058);
minimum compile sanity only (`dune build -j 2 occx/lib/sandbox`,
pass, build dir under ~/workspace because /tmp tmpfs was full
from concurrent tracks, removed after; selftest compile-checked,
not run). Net +2,500 lines .ml in this directory (1 new module
2,449 + selftest checks 51); STUB mentions in sandbox .ml remain
0. Only occx/lib/sandbox/ touched by this track; bin/main not
edited (registration only), no git commit/push.

- codex_platform_exec.ml (new): platform execution bodies
  behind the round-8/9 arms. (1) Seatbelt spawn body
  (OCCX-057): proxy_policy_inputs, normalize_path_for_sandbox
  + warn wording, unix_socket_policy builder (empty-restricted
  no-op, allow-all, sorted/deduped UNIX_SOCKET_PATH_<i>
  subpath rules), build_seatbelt_network_policy (restricted
  decision, local-binding block, per-port rules, TLS trust
  placement), nested-symlink/writable-root decision + verbatim
  symlink error, write_exclusions, access-policy builder
  (root-anchor unlink denies, literal+subpath exclusions,
  protected-metadata regex), unreadable-glob regex lowering
  (full seatbelt_regex_for_glob translator + ancestor unlink
  denies + global literal basename rule), daemon protection
  policy, scratch paths, credential-files decision + full
  error catalog, create-args section order + -p/-D/-- argv
  assembly, spawn handoff facts. (2) Windows setup helper
  bodies (OCCX-058): SetupErrorCode 30-code taxonomy verbatim,
  setup mutex contexts/timeout, identity logon step order,
  hide-users Winlogon best-effort, DPAPI wording, cap SIDs
  (load legacy/JSON/fresh decision, per-cwd/write-root keys),
  allow/deny existing-only, deny-read plan (lexical+canonical,
  root refusal, materialize+revoke-on-failure) + persistent
  state sync order, workspace .codex/.agents protection,
  path normalization keys. (3) ACL/token/desktop deepening:
  WFP provider/sublayer GUIDs + full 12-filter table
  (ICMP/DNS/SMB base + loopback UDP/TCP, conditions verbatim),
  install/remove transaction order, loopback count rule,
  wfp_setup metrics/panic handling, ConPTY-as-user facts,
  process pipes/env block, proc-thread-attr constants, env
  normalization, environment transport chunking (16KiB/16MiB,
  decode contexts, scrub), launch-payload 24,000 UTF-16
  threshold, framed IO (8MiB cap, 5ms poll), stdio bridge,
  atomic file write (NtCreateFile/rename class), no-reparse
  dir validation + NTSTATUS, helper materialization,
  runtime ownership/installation record/package identity/
  app package/service identity+diagnostics, logging
  (200-char preview, 90 files), winutil quote_windows_arg
  builder + well-known SIDs, cmd_script command line builder,
  git safe.directory env, ssh config dependencies (depth 32),
  uninstall order, resolved-permissions refusals.
  (4) Elevated runner: IPC v6 message tags/directions/
  SpawnRequest field order/error stages, runner pipe access
  + PID verify, runner client 15s timeouts/error-mode flags/
  wording, metrics outcome, provisioning protocol v1 + pipe
  name + client exchange/timeouts/verify wording.
  (5) MXC SDK calls: mxc-sdk 1.2.0 pin rev d666552e,
  validate_managed_network order/wording, create_command_args
  argv, prepare_file_system_policy order, native launch
  sequence (Inherit stdio, spawn/wait phase logs, TimedOut
  bail, advapi32 ETW link), spawn_exit_code builder
  (1100000+win32 / 1000002-1000006), run_main exits
  1000001/1/child + off-windows wording. (6) tree-sitter C
  grammar binding (pins 0.25.10/0.25/=0.26.4, full C symbol
  surface, parser lifecycle, PowerShell reject catalog in
  check order, --flag=value masking builder, bash/query
  consumption) + table-extraction contract (symbol/field/
  node-types/parse-table/scanner/ABI invariants).
  (7) Host error wording catalog (23 sites, byte-exact
  templates). (8) bin/main section-1 deepening: arg0_dispatch
  exact 13-step order, precedence decision builder (argv0
  arms > MXC > exec/fs-helper > wrapper > apply-patch),
  token scrub, guard drop order, alias warn-and-proceed.
  Reuse: Codex_platform_host host_platform/first_failure/
  seatbelt shapes, Codex_platform_spawn_pipeline helper_arm,
  Codex_shell_lowering allowed named kinds; ococ checked --
  no seatbelt/windows/MXC/WFP/tree-sitter code to carry over
  (pty/tool_bash opencode semantics, CONTRACT section 6),
  noted in module header.
- codex_sandbox_selftest.ml: pure round-10 checks appended
  (compile-checked only this round).
- dune: codex_platform_exec added to codex_sandbox modules.

Remaining registered wiring (not sandbox transcription):
real platform execution of the arms above (macOS seatbelt
spawn OCCX-057; Windows setup helper/ACL/token/desktop/WFP/
MXC SDK calls OCCX-058), bin/main section-1 wiring
(integrator), tree-sitter C grammar binding + table
extraction from parser.c, host error wording byte-verify
on platform post-hard-rule.

## Round 11 (2026-12-23, transcription only, 12h hard rule)
No network/login/dialogue testing, no debugging, no platform
real-run (seatbelt/windows/MXC P2 semantics only, OCCX-057/058);
minimum compile sanity only (`dune build -j 2 occx/lib/sandbox`,
pass, build dir under ~/workspace because /tmp tmpfs was full
from concurrent tracks, removed after; selftest compile-checked,
not run). Net +1,944 lines .ml in this directory (1 new module
1,855 + selftest checks 89); STUB mentions in sandbox .ml remain
0. Only occx/lib/sandbox/ touched by this track; bin/main not
edited (wiring plan only), no git commit/push.

- codex_platform_effect_plans.ml (new): live-effect execution
  semantics behind the round-8/9/10 arms, modelled as ordered
  effect plans over named step outcomes (first failure wins,
  RAII reverse cleanup, committed transactions never roll back).
  (1) Seatbelt spawn live effect (OCCX-057): no session object,
  transform argv -> plain pty/pipe spawn, spawn.rs arm matrix
  (windows-token first, tty/stdin_open), windows-arm wording
  order, inherited-fd merge, terminal_queries byte machine
  transcribed executable (3 query/response pairs, DEC private
  mode, pending flush, 128 channel), violation denial heuristic
  executable (keyword table/order, SIGSYS 128+31, path
  extraction, record lines), launch.rs native/snapshot-index/
  into_* decisions, PreparedLaunchPolicy resolve order,
  HelperPolicyKey spelling-sensitive eq/hash, windows deny-glob
  binding goldens, alias normalization. (2) Windows setup helper
  live effect (OCCX-058): setup version/usernames, helper-bin
  off-windows panics, singleflight shared-error, is_elevated
  wording, setup effect plan (mutex/UAC-1223/verify-after-exit),
  offline proxy env parsing, command_runner main order +
  pipe parse + error stages, managed_deny_probe oracle
  (exit 20/21, output lines), unified_exec dispatch refusals +
  legacy dropped overrides, capture wait loop (50ms slices,
  WAIT_TIMEOUT 0x102), stdio pipe setup order + leak fact,
  cancellation/provisioning shapes, spawn_prep wording.
  (3) ACL/token/desktop/WFP live effect: acl constants +
  acl_api_result funnel + mutation/write masks + refresh
  decision + handle-based edit plan, token flags/constructors/
  effect plan, desktop prefix/access exclusions/policy fields/
  elevated construction order/effect plan, WFP install/remove
  transaction plans (abort-on-drop, 1000ms remove wait, count
  rule) + wfp_setup metrics. (4) MXC SDK live effect: validate
  order, create-args order, transport host-key pinning
  (SystemDrive/LOCALAPPDATA/SystemRoot) + decode scrub/clear,
  availability probe decision, first-report bit machine
  (1/2/4) + helper-metadata outcomes + metric names,
  prepare_file_system_policy order, native launch effect plan
  + exit codes 1000001/1/child. (5) bin/main section-1 wiring
  plan: current-state survey (only linux-sandbox argv0 arm
  wired in occx/bin/main.ml), 13-row integrator table
  (arm/decision source/owner/status/invariant), landing
  sequence, wiring invariants. (6) tree-sitter C grammar
  binding + parser.c table extraction: pins, grammar crate
  artifacts (parser.c/scanner.c/grammar.json/node-types.json/
  parser.h/bindings), 10-stage fail-closed extraction pipeline,
  symbol classification, per-consumer load-failure wording,
  bash consumption gates over reused allowlists, bash extract
  decision, literal-command facts, PowerShell flags/extract/
  UTF-8 prefix executable, apply-patch query captures/
  predicates/error taxonomy/cd-path rules. (7) Host error
  wording goldens registry: 43 goldens (id/site/template/
  samples/rendered) with exact-substitution renderer,
  render-ok + id-uniqueness checks, round-10 catalog cross-ref.
  Reuse: Codex_platform_host host_platform/first_failure,
  Codex_platform_spawn_pipeline helper_arm, Codex_platform_exec
  arg0 decision/wording catalog/env_transport_is_key,
  Codex_shell_lowering bash allowlists unchanged; ococ checked
  -- no seatbelt/windows/MXC/WFP/tree-sitter code to carry over
  (pty/tool_bash opencode semantics, CONTRACT section 6),
  noted in module header.
- codex_sandbox_selftest.ml: pure round-11 checks appended
  (compile-checked only this round).
- dune: codex_platform_effect_plans added to codex_sandbox modules.

Remaining registered wiring (not sandbox transcription):
real platform execution of the arms above (macOS seatbelt
spawn OCCX-057; Windows setup helper/ACL/token/desktop/WFP/
MXC SDK calls OCCX-058), bin/main section-1 wiring execution
(integrator, plan in codex_platform_effect_plans section 5),
tree-sitter C grammar compile + parser.c table extraction
execution, host error wording goldens byte-verify on platform
post-hard-rule.

## Round 12 (2026-12-23, transcription only, 12h hard rule)
No network/login/dialogue testing, no debugging, no platform
real-run (seatbelt/windows/MXC/WFP P2 semantics only,
OCCX-057/058); minimum compile sanity only (`dune build -j2
--build-dir ~/.cache/occx-sandbox-r12 occx/lib/sandbox`, pass,
TMPDIR redirected under ~/.cache because /tmp tmpfs was full
from concurrent tracks; selftest compile-checked, not run).
Net +1,668 lines .ml in this directory (1 new module 1,507 +
selftest checks 161); STUB mentions in sandbox .ml remain 0.
Only occx/lib/sandbox/ touched; bin/main not edited (executable
dispatch for the integrator), no git commit/push.

- codex_sandbox_effect_interpreter.ml (new): live interpreter body +
  section-1 root wiring execution + platform spawn execution +
  parser.c table extraction + precomputed comparison + crate
  goldens + precision corners. (1) Interpreter本体:
  run_interpreter over injected host callbacks with the four
  upstream step dispositions (Fatal `?` first-failure +
  RAII reverse cleanup, Warn_and_proceed, Terminal_never_
  returns with no cleanup across exit, cfg Gated_fallthrough),
  commit points dropping pending cleanups (committed
  transactions never roll back), cleanup failures traced but
  never masking the primary error, full trace events;
  interp_of_effect_plan lifts round-11 plans unchanged and
  interp_agrees_with_effect_plan states the equivalence
  obligation vs run_effect_plan; rehearsal_host for dry-run
  wiring. (2) bin/main section-1 wiring plan deepened to
  executable dispatch: 15-step section1_plan (13 wiring rows +
  register_self_helper + codex-main thread/runtime, 16MiB
  stack), section1_steps_for_arm (helper arms run scrub/init
  + terminal step only; regular runs dotenv/aliases/register/
  thread/CLI), classify_section1 over spelled argv0 (basename/
  parent, args_before_separator take_while "--"), linux_
  startup_env scrub_value duplicate-environ-entry '*' overwrite
  + remove order, dotenv set_filtered exact (CODEX_ ASCII-
  uppercase prefix, resume-token case-insensitive exclusion,
  InvalidData continue vs other-io break, duplicate overwrite),
  PATH package-dir + alias warn-and-proceed with package path
  surviving failure, validate_codex_home_for_aliases release-
  only + component-wise starts_with + insta golden wording,
  alias names per platform + tmp/arg0-<OS> root + windows .bat
  script, Arg0DispatchPaths (wrapper exe always None, alias
  preferred over current_exe), guard drop lock-before-tempdir,
  janitor per-entry decision (no-lock/held/sharing-32/vanished
  skip, unix rename-while-locked vs windows drop+remove,
  first_error only), register_self_helper linux+current_exe
  gate, codex-main join/resume_unwind. (3) Platform spawn
  execution: spawn_process_execution exact arm order (windows
  restricted-token first, off-windows bail, missing-request/
  codex_home/UTF-8 wording order, finish_spawn tty wrap on
  both arms, timeout_ms None), seatbelt/windows-setup/ACL/
  token/desktop/WFP/MXC round-11 plans as interpreter
  instances (WFP commit-transaction and MXC spawn marked as
  commit points), failure-injection rehearsal traces, MXC
  exit taxonomy (1000001/1/child, 1100000+win32), WFP txn
  committed/aborted outcome. (4) tree-sitter parser.c table
  extraction: pure text extractor (integer #define counts,
  symbol enum id order + sym/aux/anon classification,
  ts_symbol_names/ts_field_names designated initializers with
  C-escape unescaping, ts_symbol_metadata visible/named/
  supertype positional flags, parse/small-parse/lex-mode/
  primary-state presence, entry + external-scanner symbols),
  ABI gate [13,15] for core 0.25.10 (bash 0.25, powershell
  =0.26.4), fail-closed validation in pipeline order (counts
  consistent, TOKEN<=SYMBOL, LARGE<=STATE, allowlisted kinds
  named / punct anonymous). (5) Precomputed比对: ordered exact
  (key,value) comparison with FNV-1a hash (reused hash_path),
  diff classes count/missing/extra/value-changed/reordered
  (reorder is a diff: ids/order are semantics)/hash, first-
  diff walk order, extraction_entries table shape for grammar
  pin bumps. (6) Crate goldens语义: insta 1.46.3 inline-
  snapshot byte-exact comparison (CRLF/trailing-newline
  significant, no normalization), INSTA_UPDATE modes
  auto/always/no/new/unseen + CI forces no, .snap.new /
  rewrite / new-accepted verdicts, first-diff byte/line/col,
  arg0 temporary-home golden verbatim, snapshot filename
  shape. (7) 精度边角: exit-status 8-bit truncation of MXC
  staged codes, 128+signal (SIGSYS 159), spawn_exit_code u32
  saturation, UTF-16 unit counting for the 24,000 launch-
  payload threshold (astral = 2), saturating backoff
  200ms*2^n capped by deadline, u16 port/symbol ceilings,
  approx-token ceiling division.
  Reuse: Codex_platform_effect_plans effect_step/plans/spawn
  wording/wiring plan, Codex_platform_spawn_pipeline helper_arm/
  classify_invocation, Codex_platform_exec arg0 decision +
  wording, Codex_platform_host host_platform,
  Codex_synthetic_registry hash_path; ococ checked -- no
  arg0/seatbelt/windows/MXC/WFP/tree-sitter/insta code to
  carry over (pty/tool_bash opencode semantics, CONTRACT
  section 6), noted in module header.
- codex_sandbox_selftest.ml: pure round-12 checks appended
  (compile-checked only this round).
- dune: codex_sandbox_effect_interpreter added to codex_sandbox modules.

Remaining registered wiring (not sandbox transcription):
bin/main section-1 wiring execution (integrator; executable
dispatch in codex_sandbox_effect_interpreter sections 1-2), real
platform execution (macOS seatbelt OCCX-057; Windows setup/
ACL/token/desktop/WFP/MXC SDK OCCX-058), tree-sitter C grammar
compile + parser.c extraction from the real generated files
(extractor ready), precomputed tables for the pinned grammar
versions (comparison ready; tables land with the grammar),
host error wording goldens byte-verify on platform
post-hard-rule.

## Round 13 (2026-12-23, transcription only, 12h hard rule)
No network/login/dialogue testing, no debugging, no platform
real-run (seatbelt/windows/MXC P2 semantics only,
OCCX-057/058); minimum compile sanity only (`dune build -j 2
--build-dir ~/.cache/occx-sandbox-r13 occx/lib/sandbox`, pass,
TMPDIR under ~/.cache; selftest compile-checked, not run).
Net +1,717 lines .ml in this directory (1 new module 1,600 +
selftest checks 117); STUB mentions in sandbox .ml remain 0.
Only occx/lib/sandbox/ touched by this track; bin/main not
edited (arm order registered), no git commit/push.

- codex_daemon_remote_spawn.ml (new): daemon/remote-control
  sandbox semantics + live spawn body deepening. (1) Shared
  daemon socket directory (uds daemon_directory): canonical
  /tmp + codex-daemon-<euid>, independent of HOME/TMPDIR/
  CODEX_HOME, 0o700 create-or-AlreadyExists then
  symlink_metadata is_dir/uid/mode&0o777==0o700 rejection
  (setuid bits masked out, umask can make prepare reject its
  own directory, no chmod repair), verbatim PermissionDenied
  wording, linux/seatbelt consumer registry. (2) DaemonMasks
  inspect layer over round-6 check_mounts: MountInputs
  full-field equality incl. raw mountinfo bytes (any host
  mount busts cache), previous Arc identity reuse without
  recomputing paths, MountInputs::read field order (fstat
  device major:minor glibc formula, fstatfs BTRFS magic
  0x9123683e with error collapsing to Other, fdinfo
  find_map parse-failure skip + trim + u64 overflow/+sign
  rules, statx MNT_ID mask-bit filter fallback, mountinfo
  read last), has_single_mount_path hard error "cannot
  identify file mount" vs inspect's tolerant None path,
  error-kind taxonomy. (3) Seatbelt daemon policy byte-exact:
  serde_json quoting (C0 \u00XX lowercase, DEL/non-ASCII raw),
  to_string_lossy maximal-subpart U+FFFD, Path::ancestors
  skip(1) incl. root unlink deny, join without trailing
  newline, emission after all grants incl.
  extra_allow_unix_sockets (daemon socket test golden).
  (4) Exec-server remote prepare (process_sandbox +
  sandbox_selection): gate order transparent-TCP -> MXC
  arg0-before-availability -> managed network -> native
  (cwd URI validation) -> runtime-paths -> argv split ->
  unix arg0 splice (capacity argv+2, inside sandbox) /
  windows pwsh fallback (Elevated/MXC only, file_stem ASCII
  fold edges) -> transform field assembly
  (additional_permissions None, environment_id None) ->
  SandboxUnavailable vs SandboxPreparation tagging ->
  integrity checks await; JSON-RPC codes -32600/-32601/
  -32602/-32004/-32603, ProcessStartErrorData kind wire,
  ProcessSandboxType wire, MXC Explicit+level Disabled vs
  Platform Require translation, validate_remote_mxc
  Unsupported wording, per-cfg manager builders. (5) Executor
  managed-network prepare: without_executor_proxy mandatory-
  TCP-upstream refusal shared by three exits, routing None
  only for native Windows (env stripped there, untouched
  when no launch config), remote launch config invalid_params
  vs proxy-config-read/start/prepare internal_error split,
  credential masking from original env, unmasked warn
  verbatim + proceed. (6) Arg0 exec-helper body: blind
  consume of program/mode, missing arg0/program exit-1
  wordings, exec-replaces-image, Debug-format failure line,
  non-unix wording, section-1 argv1 arm order/cfg gates
  (MXC everywhere, exec-helper unix, fs-helper everywhere,
  wrapper windows, core apply-patch). (7) Spawn body field
  assembly: windows session fields (timeout None, override
  defaults empty deny slices, context wordings), plain arm
  selection, TerminalSize default 24x80, finish_spawn iff
  tty on success only, upstream TODO(anp) snapshot gap.
  (8) Crate goldens registry: insta in exactly 1 file across
  sandbox-adjacent crates (arg0 inline, round 12), zero .snap
  files, pretty_assertions file counts per crate
  (sandboxing 14, linux-sandbox 27, windows-sandbox-rs 53,
  mxc 2, execpolicy 3, arg0 2, exec-server 99), four .sbpl
  templates with exact line/byte sizes, golden wording
  registry + test-expectation registry (daemon_mounts 324,
  daemon_sockets 380, seatbelt_daemon_socket 84,
  process_sandbox 860 test lines). (9) Precision corners:
  u64 mount-id spelling canonicalization, dev_t encoding
  ranges, mode/umask, euid decimal, splice capacity,
  file_stem/ancestors edges, lossy collapse.
  Reuse: Codex_linux_helper_mounts daemon_check_mounts/
  mount_path/socket_filesystem unchanged, Codex_platform_host
  host_platform, Codex_platform_spawn_pipeline helper_arm (header),
  Codex_sandbox_effect_interpreter golden_compare (registry),
  Codex_seatbelt_windows executor_managed_proxy_routing,
  Codex_synthetic_registry hash_path; ococ checked -- no
  daemon-directory/mountinfo-alias/seatbelt/exec-server/
  arg0-helper/MXC code to carry over (pty/tool_bash opencode
  semantics, CONTRACT section 6), noted in module header.
- codex_sandbox_selftest.ml: pure round-13 checks appended
  (compile-checked only this round).
- dune: codex_daemon_remote_spawn added to codex_sandbox
  modules.

Remaining registered wiring (not sandbox transcription):
host execution of prepare/inspect/spawn on the executor
(fork/exec, proxy start, socket bind), bin/main section-1
wiring execution (integrator; arm order in
codex_daemon_remote_spawn section 6), macOS seatbelt +
Windows/MXC platform execution (OCCX-057/058), daemon
listener lifecycle (app-server-daemon crate, appserver
line), remote-control transport enrollment/pairing
(app-server-transport line; only its sandbox-decision
surface is transcribed here), host error wording goldens
byte-verify on platform post-hard-rule.

## Round 14 (2026-12-23, transcription only, 12h hard rule)
No network/login/dialogue testing, no debugging, no platform
real-run (seatbelt/windows P2 goldens recorded, OCCX-057/058);
minimum compile sanity only (`dune build -j 2
--build-dir ~/.cache/occx-sandbox-r14 occx/lib/sandbox` +
selftest exe compile, pass; selftest not run). Net +1,199 lines
.ml in this directory (1 new module 1,167 + selftest checks 32);
STUB mentions in sandbox .ml remain 0. Only occx/lib/sandbox/
touched by this track; bin/main not edited, no git commit/push.

- codex_sandbox_golden_expectations.ml (new): upstream crate test suites
  as executable golden tables. (1) Registry: all 30 *_tests.rs
  in linux-sandbox/sandboxing/execpolicy (13,258 lines, 353
  test/test_case attributes at 52baeae) classified pure/host/
  platform-P2, four .sbpl templates (343 lines, 12,693 bytes),
  golden harness (all-verdict registry, id uniqueness,
  pretty_assertions first-diff). (2) seccomp_tests: request_key
  errno per mode (EPERM, VmSocketRestricted leaves ENOSYS),
  install/mode matrix, x32 denied (native,x32) pairs per mode
  (19/6/3) with all spellings incl. unflagged pre-5.4 alias,
  allowed probes + AF_VSOCK denial. (3) violation_tests: 7
  legacy keywords, backend normalization, shell-error cases
  (127/0/empty), network-policy marker on success, seatbelt
  path extraction incl. U+0130, aggregated cargo 101,
  first-stream rule, SIGSYS 159 linux-only, None never.
  (4) terminal_queries_tests: driver chunk/response/output
  bytes exact, direct tty script + CRLF expectation.
  (5) linux_tests: mode resolve managed-over-landlock, helper
  flag adjacency, WSL1 matrix. (6) launcher/bundled/fd_mount/
  exec_util: capability acceptance (--perms gate), help
  fixture, legacy fd-mount argv splice + untrusted-stage
  refusal, malformed/duplicate marker kinds (InvalidInput vs
  PermissionDenied, close-always), discovery fixtures, digest
  hex rules, FD_CLOEXEC clearing. (7) wslg mount_identity
  fixture (same-device roots, stacked ambiguity). (8)
  proxy_routing: exact-case keys, loopback endpoints, plan
  grant/reject-whole, attribution extraction, rewrite, default
  ports, route-spec JSON, bridge permit/drain outcomes.
  (9) managed_tcp/relay/lifecycle: DNS capacity 8192 +
  ServFail rcode 2 + malformed/MX allocation rules, SOCKS
  greeting/selection/denied-reply bytes, lifecycle rejections.
  (10) credential-env seal flags 0xF + reserved attribution
  key, helper-mount identity. (11) windows temp override
  (Read/Deny never grant write, Deny deny-path) + execpolicy
  migration one-shot filter executable (banned allow prefixes
  case-folded, marker "v1\n", input/expected verbatim).
  (12) platform spawn arm order + seatbelt P2 golden registry.
  (13) precision corners: errno/exit table, x32 bit 30, u16
  ports, DNS capacity arithmetic, registry totals.
  Reuse: Codex_seccomp, Codex_sandbox_manager violation
  classifier, Codex_sandbox_integrity terminal responder,
  Codex_linux_managed_proxy_routing, Codex_linux_helper_mounts
  (mount_identity/parse_sha256_hex/capabilities); ococ checked
  -- no such goldens to carry over, noted in header.
- codex_sandbox_selftest.ml: pure round-14 checks appended
  (compile-checked only this round).
- dune: codex_sandbox_golden_expectations added to codex_sandbox modules.

Remaining registered wiring (not sandbox transcription):
host execution of the golden suites themselves post-hard-rule
(fork/seccomp probes, bwrap runs, seatbelt/windows children
OCCX-057/058), bin/main section-1 wiring (integrator),
tree-sitter grammar compile, golden byte-verify on platform.

## Round 15 (2026-12-23, transcription only, 12h hard rule)
No network/login/dialogue testing, no debugging, no platform
real-run (seatbelt/windows/MXC P2 semantics only, OCCX-057/058);
minimum compile sanity only (`dune build -j 2
--build-dir ~/.cache/occx-sandbox-r15 occx/lib/sandbox`, pass,
TMPDIR under ~/.cache; selftest compile-checked, not run). Net
+1,558 lines .ml in this directory (1 new module 1,517 + selftest
checks 41); STUB mentions in sandbox .ml remain 0. Only
occx/lib/sandbox/ touched by this track; bin/main not edited
(registration table only), no git commit/push.

- codex_sandbox_summary_debug_service.ml (new): remaining sandbox-adjacent
  live-backend surfaces. (1) utils/sandbox-summary:
  summarize_permission_profile[_category] executable over projected
  entries (disabled/external early returns without network suffix,
  full-disk-write label pick, workspace/other/tmpdir/slash-tmp
  flags, opaque-cwd arm, writable-roots list order workdir,/tmp,
  $TMPDIR,extra roots, custom/read-only arms) + 14 test goldens
  (executor/UNC/drive/case-differing roots, opaque subpath).
  (2) core/src/sandboxing/mod.rs: ExecRequest::new defaults,
  direct_command token/no-program gates, prepare_local order
  (override stamped after transform), from_sandbox_exec_request
  first-failure order + wording + 900-token overrides truncation +
  env insertions (network-disabled, macos-cfg seatbelt), execute
  delegation/dropped exec_server fields. (3) cli debug_sandbox
  live arms: entry matrix (seatbelt macos-only wording, linux
  transparent-tcp, windows), ManagedRequirementsMode,
  includes_managed_requirements, base-profile External->read_only
  downgrade + disabled/disable-network bail + rebuild rule,
  transparent-tcp OR/gates, backend selection incl. windows
  session divert/MXC-first/off-windows bail, sandbox_exe source,
  25-step start order (credential stderr silent exit 1, statsig
  gate, proxy/credential gates, transform field assembly level
  Disabled), spawn-child env/piped/kill_on_drop, wait_and_exit
  order + denial report format, windows session request fields.
  (4) seatbelt denial logger (P2): log-stream predicate/argv,
  best-effort new, finish empty-pid early return (log not killed),
  parse_message executable (non-greedy name, i32 pid), dedup
  collect. (5) pid_tracker (P2): root<=0 None, stop ident 1,
  events cap 32, child-list capacity growth, kill-0/EPERM alive,
  watch ESRCH/other, add_pid_watch recursion rules,
  track_descendants loop order. (6) cloud_config bootstrap gate +
  steps (no credential values), two-pass config load (append
  default_permissions, legacy sandbox_mode, else rebuild
  ReadOnly, MXC requirement validation both builds).
  (7) windows-sandbox-service (P2): run-mode parse (debug-only
  foreground, verbatim errors), off-windows wording, ipc
  constants (4096/512/5s/pipe access), response error truncation
  executable, validate_request executable (size/one-frame/version/
  home/refresh/port normalize/listener subset, verbatim wording),
  machine_policy validate_requirements executable (elevated,
  network-disabled, local-binding, required/unclassified ports) +
  refresh short-circuit + contexts, uninstall clean policy,
  home pinning order/dirs (3 registered/4 legacy)/wordings,
  installation record (marker, 5s lock, restored-home decision),
  SCM event ids/status order/fatal-reason mapping, ipc run loop +
  write-response 1s/10ms timing. (8) tree-sitter grammar table:
  pins 0.25.10/0.25/=0.26.4, bash/powershell allowlist rows over
  round-7 tables, bash parse consumption steps; bin/main
  section-1 registration for debug-sandbox arms + helper re-entry.
  (9) crate goldens registry for round-15 test files + aggregate
  goldens_hold. Reuse: Codex_sandbox_manager sandbox_type,
  Codex_platform_host host_platform/first_failure,
  Codex_shell_lowering allowlists, Codex_sandbox_golden_expectations host
  classification; ococ checked -- no sandbox-summary/debug-
  sandbox/windows-service/denial-logger code to carry over
  (pty/tool_bash opencode semantics, CONTRACT section 6), noted
  in module header.
- codex_sandbox_selftest.ml: pure round-15 checks appended
  (compile-checked only this round).
- dune: codex_sandbox_summary_debug_service added to codex_sandbox modules.

Remaining registered wiring (not sandbox transcription):
host execution of the arms above (debug-sandbox child spawn,
seatbelt log stream/kqueue OCCX-057, Windows service SCM/pipe/
impersonation + MXC OCCX-058), bin/main section-1 + `codex
sandbox` CLI wiring (integrator; registration in
codex_sandbox_summary_debug_service section 8), tree-sitter C grammar
compile + parser.c table extraction execution, windows-sandbox-
service package_lifecycle/registered_runtime/provisioning bodies
beyond the decision surfaces above, golden byte-verify on
platform post-hard-rule.

## Round 16 (2026-12-23, transcription only, 12h hard rule)
No network/login/dialogue testing, no debugging, no platform
real-run (seatbelt/windows/MXC P2 semantics only, OCCX-057/058);
minimum compile sanity only (`dune build -j 2
--build-dir ~/.cache/occx-sandbox-r16 occx/lib/sandbox`, pass,
TMPDIR under ~/.cache; selftest compile-checked, not run). Net
+1,740 lines .ml in this directory (1 new module 1,711 +
selftest checks 29); STUB mentions in sandbox .ml remain 0.
Only occx/lib/sandbox/ touched by this track; bin/main not
edited (root-wiring survey/registration only), no git
commit/push.

- codex_windows_sandbox_service_lifecycle.ml (new): remaining live-backend
  bodies. (1) network-policy-types: domain permission precedence
  None<Allow<Deny, effective_entries first-seen order vs sorted
  wire map, unix-socket/decision/source spellings,
  EnvironmentNetworkPolicy skip-serializing fields + three-state
  allow_local_binding, CredentialProviderConfig deny-unknown +
  skip-none fields. (2) bwrap crate: main cfg matrix + panic
  wordings verbatim, argv CString NUL decision, build.rs rerun
  lines/source files/skip gates/source-dir resolution/config.h/
  cc shape (-idirafter, main->bwrap_main). (3) package_identity:
  authorize_client_process family matrix incl. debug foreground
  known families verbatim, authorize_client SID equality,
  authorize_setup_runtime arms, runtime client image names +
  ASCII-fold directory check. (4) ipc authentication/listener:
  scoped-thread + policy-applies rule, first-failure step order,
  session-0/sandbox-member bails, home disposition + final-path
  buffer growth, pipe SDDL builder executable + create shape,
  listener open/refresh generation decision. (5) provisioning:
  legacy dispatch/helper validation, registered transaction
  order, refresh admission + account gates, UF flag arithmetic,
  can_resume/ready/needs_refresh, admit_owner,
  credentials_need_repair + repair guards, legacy_bin ACL
  upgrade decision. (6) registered_runtime: validate_record/
  target (group bounds, admin exclusion, enabled sandbox
  membership), alias ready_for, provision order + receipt_current
  + persist-before-register, 50ms poll/shutdown-forget,
  known-folder bound, metadata grant/remove/edit-root-ACL/
  ACE scan/insert position/write-ACL preservation,
  registration_result check incl. privilege-error carve-out,
  AppX event filter/id join. (7) removal: prepare_cleanup,
  per-account disable/logon/restore durability order,
  restore_disabled_accounts, retirement fence, PowerShell child
  + command-line bound, plan field order, READY protocol,
  COMMIT/EOF semantics, removal.ps1 gate table. (8)
  package_lifecycle: new/preinstalled marker, register-owner
  arms + pin-failure-continues, restore session scan + token
  unavailable codes, cleanup order + log lines + per-op/empty-dir
  logging, on-uninstalling matrix, registered cleanup order,
  owner_allows/runtime_owner_removed, impersonation revert-abort.
  (9) service runtime_lifecycle: foreground_owner, run loop +
  stop-reason decision, retry_cleanup counts (5th SCM-stop
  failure, 30x1s wait), log dedup. (10) bin/main root wiring:
  survey at e3ab8830 (only linux dispatch_arg0 wired, first
  entry statement; 10-row arm table, 2 wired) + invariants.
  (11) crate goldens registry: 12 test files, 3,350 lines /
  91 test attributes, removal.ps1 191 lines. (12) precision
  corners: exit truncation, HRESULT_FROM_WIN32 (15731 ->
  0x80073D73), SID/ACE bounds, u16 ACL capacity, strict
  command-line bound, timing budgets. Reuse:
  Codex_platform_host host_platform/first_failure,
  Codex_sandbox_summary_debug_service ipc bounds/pipe access spelling;
  ococ checked -- no windows-service/package-lifecycle/bwrap-
  crate/network-policy-types code to carry over (pty/tool_bash
  opencode semantics, CONTRACT section 6), noted in header.
- codex_sandbox_selftest.ml: pure round-16 checks appended
  (compile-checked only this round).
- dune: codex_windows_sandbox_service_lifecycle added to codex_sandbox
  modules.

Remaining registered wiring (not sandbox transcription):
host execution of the arms above (Windows service SCM/pipe/
impersonation/package deployment + MXC OCCX-058, seatbelt
OCCX-057, bwrap binary run), bin/main section-1 + `codex
sandbox` CLI wiring (integrator; survey in
codex_windows_sandbox_service_lifecycle section 10), tree-sitter C grammar
compile + parser.c table extraction execution, golden
byte-verify on platform post-hard-rule.

## Round 17 (2026-12-23, transcription only, 12h hard rule)
No network/login/dialogue testing, no debugging, no platform
real-run (seatbelt/windows/MXC P2 semantics only, OCCX-057/058),
no differential check executed (registry below is registration
only); minimum compile sanity only (`dune build -j 2
--build-dir ~/.cache/occx-sandbox-r17 occx/lib/sandbox`, pass,
TMPDIR under ~/.cache; selftest compile-checked, not run).
Net +1,388 lines .ml in this directory (1 new module 1,377 +
selftest checks 11); STUB mentions in sandbox .ml remain 0.
Only occx/lib/sandbox/ touched; bin/main not edited, no git
commit/push.

- codex_differential_goldens.ml (new): (1) differential-loop
  scan registry, 79 surfaces (table below; executable copy in
  section 1 with uniqueness/nonempty checks). (2) Windows
  remaining non-test bodies not named by earlier rounds:
  setup_acl_error (summary pushed before log write, check/
  grant/deny wording split), read_acl_mutex
  (Local\CodexSandboxReadAcl, FILE_NOT_FOUND=absent,
  ALREADY_EXISTS=None, guard drop order), provisioning
  refresh_retry (<=2 restarts, response-side disconnects only
  incl. raw 109/232/233, 25ms reconnect poll, same-PID and
  SERVICE_START_PENDING refusal, deadline wording),
  retained_logons (<=2 tokens, distinct managed SID,
  TokenStatistics length), cwd_junction (SipHash-1-3 zero-key
  DefaultHasher name over lossy path + 0xff, reparse reuse /
  occupant recreate / mklink /J raw args), elevated_impl
  capture body (env normalise order, cap-SID selection +
  empty-write fatal, cancel writer 50ms, frame loop wording,
  off-Windows bail), setup_provisioning body (Payload field
  order/defaults, SetupMode kebab + provisions_accounts,
  real_main/run dispatch, read-ACL helper spawn
  CREATE_NO_WINDOW, apply_read_acls skip/grant order,
  workspace cap-SID fallback, lock_sandbox_dir policy matrix,
  metadata_policy_matches ACE-prefix rule, profile_access
  RevokeListing/AttributesOnly/Lookup), setup_runtime_bin
  (runtime paths, read/execute mask check/grant, tree walk
  ancestor gate + reparse/NotFound skips + >=500ms log).
  (3) Crate goldens: linux suite 9 files / 2,543 lines / 24
  tests classified pure/host-fs/host-bwrap; windows 38 test
  files / 5,252 lines registered platform-state.
  Reuse: Codex_platform_host host_platform/first_failure,
  Codex_windows_sandbox_service_lifecycle refresh/ipc vocabulary,
  Codex_sandbox_golden_expectations classification shape; ococ checked
  -- no seatbelt/windows/MXC/ACL/token/junction code to carry
  over (pty/tool_bash opencode semantics, CONTRACT section 6),
  noted in header.

Remaining registered wiring (not sandbox transcription):
executing the differential registry below post-hard-rule
(bwrap/seccomp probes on Linux; seatbelt OCCX-057 and
windows/MXC OCCX-058 on platform), bin/main section-1 +
`codex sandbox` CLI wiring (integrator), tree-sitter C grammar
compile + parser.c table extraction execution, golden
byte-verify on platform.

## Differential-loop scan registry (registration only, round 17)
79 surfaces. Methods: bwrap-behavior = same fixture tree under
both helpers, compare exit/stdout/stderr/filesystem state;
seccomp-behavior = probe child per filter, compare per-syscall
errno/kill; policy-bytes = identical inputs, compare emitted
argv/SBPL/JSON/env bytes order included; state-compare = same
operation sequence, compare registry/markers/wording/exit;
golden-bytes = upstream expectation table vs occx pure function
byte-exact; platform-state = state-compare on macOS/Windows
only (OCCX-057/058). Known deviation must be normalised or
recorded as expected before a diff counts as a defect.
Executable copy: codex_differential_goldens.differential_surfaces.

| # | surface | upstream | occx module | method | known deviation |
|---|---|---|---|---|---|

| 1 | seccomp rule table + BPF install (all modes) | linux-sandbox/src/seccomp.rs | codex_seccomp | seccomp-behavior | kernel-dependent (x32 alias pre-5.4, AF_VSOCK/landlock availability) |

| 2 | seccomp x32 denied pairs + arch table | linux-sandbox/src/seccomp.rs | codex_seccomp_domain_policy | seccomp-behavior | kernel-dependent (x32 alias pre-5.4, AF_VSOCK/landlock availability) |

| 3 | bwrap full-read planner argv | linux-sandbox/src/bwrap.rs | codex_bwrap | policy-bytes | host bwrap 0.9.0; fresh --proc denied in VM, proc-fallback path comparable |

| 4 | bwrap restricted-read planner argv | linux-sandbox/src/bwrap.rs | codex_mount_planner | policy-bytes | host bwrap 0.9.0; fresh --proc denied in VM, proc-fallback path comparable |

| 5 | bwrap workspace-write behaviour (write/deny/.git mask) | linux-sandbox/src/bwrap.rs | codex_bwrap | bwrap-behavior | host bwrap 0.9.0; fresh --proc denied in VM, proc-fallback path comparable |

| 6 | bwrap read-only + danger-full-access behaviour | sandboxing/src/manager.rs | codex_sandbox_manager | bwrap-behavior | host bwrap 0.9.0; fresh --proc denied in VM, proc-fallback path comparable |

| 7 | mount plan ordering (denials, carveouts, seals) | linux-sandbox/src/bwrap.rs | codex_mount_planner | policy-bytes | host bwrap 0.9.0; fresh --proc denied in VM, proc-fallback path comparable |

| 8 | unreadable glob expand + mask | linux-sandbox/src/bwrap.rs | codex_bwrap | bwrap-behavior | host bwrap 0.9.0; fresh --proc denied in VM, proc-fallback path comparable |

| 9 | denied files suite (sibling/alias/bind redirect) | linux-sandbox/tests/suite/denied_files_tests.rs | codex_differential_goldens | bwrap-behavior | host bwrap 0.9.0; fresh --proc denied in VM, proc-fallback path comparable |

| 10 | nested + root metadata protection | linux-sandbox/tests/suite/{nested,root}_metadata_tests.rs | codex_differential_goldens | bwrap-behavior | host bwrap 0.9.0; fresh --proc denied in VM, proc-fallback path comparable |

| 11 | synthetic-mount registry lifecycle + peer cleanup | linux-sandbox/src/bwrap.rs | codex_synthetic_registry | state-compare | host bwrap 0.9.0; fresh --proc denied in VM, proc-fallback path comparable |

| 12 | fd-pinned verify_pin TOCTOU + restriction case-fold | linux-sandbox/src/fd_mount.rs | codex_mount_projection_policy | state-compare | none known at 52baeae |

| 13 | launcher selection + capability probe | linux-sandbox/src/launcher.rs | codex_linux_helper_mounts | policy-bytes | host bwrap 0.9.0; fresh --proc denied in VM, proc-fallback path comparable |

| 14 | bundled bwrap candidates + digest refusal (exit 8) | linux-sandbox/src/bundled_bwrap.rs | codex_linux_helper_mounts | state-compare | none known at 52baeae |

| 15 | bwrap crate wrapper main + build script | bwrap/src/main.rs + bwrap/build.rs | codex_windows_sandbox_service_lifecycle | golden-bytes | host bwrap 0.9.0; fresh --proc denied in VM, proc-fallback path comparable |

| 16 | bwrap PATH probe must not launch writable candidate | linux-sandbox/tests/suite/bwrap_path.rs | codex_differential_goldens | state-compare | host bwrap 0.9.0; fresh --proc denied in VM, proc-fallback path comparable |

| 17 | helper run_main stage order + clap/panic wording | linux-sandbox/src/linux_run_main.rs | codex_linux_sandbox | state-compare | oracle 0.164.0-alpha.9 vs tree 52baeae HEAD; diff vs tree first |

| 18 | helper arg0 dispatch (alias + inner-exe-fd) | arg0/src/lib.rs | codex_sandbox_effect_interpreter | state-compare | oracle 0.164.0-alpha.9 vs tree 52baeae HEAD; diff vs tree first |

| 19 | arg0 PATH aliases + janitor stale-entry rules | arg0/src/lib.rs + arg0/src/janitor_tests.rs | codex_platform_host | state-compare | none known at 52baeae |

| 20 | credential file projection + rotation masking | linux-sandbox/src/credential_file.rs | codex_linux_helper_mounts | bwrap-behavior | host bwrap 0.9.0; fresh --proc denied in VM, proc-fallback path comparable |

| 21 | credential env claim/seal + exec-env merge | linux-sandbox/src/credential_file_env.rs | codex_linux_helper_mounts | policy-bytes | none known at 52baeae |

| 22 | daemon socket masks + mount-table identity | linux-sandbox/src/daemon_mounts.rs | codex_linux_helper_mounts | state-compare | host bwrap 0.9.0; fresh --proc denied in VM, proc-fallback path comparable |

| 23 | helper mounts snapshot digest + verify/recheck | linux-sandbox/src/helper_mounts.rs | codex_linux_helper_mounts | policy-bytes | none known at 52baeae |

| 24 | wslg distro-root rejection + mountinfo identity | linux-sandbox/src/wslg.rs | codex_linux_helper_mounts | golden-bytes | none known at 52baeae |

| 25 | proxy routing env keys + rewrite + route-spec JSON | linux-sandbox/src/proxy_routing.rs | codex_linux_managed_proxy_routing | policy-bytes | none known at 52baeae |

| 26 | proxy lifecycle listener handoff (SCM_RIGHTS) | linux-sandbox/src/proxy_lifecycle.rs | codex_linux_managed_proxy_routing | state-compare | none known at 52baeae |

| 27 | managed proxy bridge lifecycle + fd pressure | linux-sandbox/tests/suite/managed_proxy_bridge_lifecycle_tests.rs | codex_differential_goldens | state-compare | host bwrap 0.9.0; fresh --proc denied in VM, proc-fallback path comparable |

| 28 | managed proxy unix sockets allow-all isolation | linux-sandbox/tests/suite/managed_proxy_unix_sockets_tests.rs | codex_differential_goldens | bwrap-behavior | host bwrap 0.9.0; fresh --proc denied in VM, proc-fallback path comparable |

| 29 | transparent TCP TUN stack + synthetic DNS answers | linux-sandbox/src/managed_tcp*.rs | codex_managed_tcp_stack | state-compare | kernel-dependent (x32 alias pre-5.4, AF_VSOCK/landlock availability) |

| 30 | SOCKS5 greeting/CONNECT + reply validation | linux-sandbox/src/managed_tcp.rs | codex_linux_managed_proxy_routing | golden-bytes | none known at 52baeae |

| 31 | domain matcher + connect decision (deny wins) | network-proxy/src/domain_matcher.rs | codex_domain_matcher | golden-bytes | none known at 52baeae |

| 32 | network proxy env tables + CONNECT/MITM decisions | network-proxy/src/lib.rs | codex_network_proxy | policy-bytes | none known at 52baeae |

| 33 | proxy attribution frame codec + registry | network-proxy/src/attribution.rs | codex_proxy_attribution | golden-bytes | none known at 52baeae |

| 34 | sandbox manager selection + transform order | sandboxing/src/manager.rs | codex_platform_spawn_pipeline | policy-bytes | oracle 0.164.0-alpha.9 vs tree 52baeae HEAD; diff vs tree first |

| 35 | policy transforms merge/intersect/effective | sandboxing/src/policy_transforms.rs | codex_sandbox_launch | golden-bytes | none known at 52baeae |

| 36 | permission profile typed form + PathUri algebra | protocol/src/permissions.rs | codex_permission_profile | golden-bytes | none known at 52baeae |

| 37 | violation denial detection + SIGSYS + path extract | sandboxing/src/violation.rs | codex_sandbox_manager | golden-bytes | none known at 52baeae |

| 38 | terminal queries byte machine | sandboxing/src/terminal_queries.rs | codex_sandbox_integrity | golden-bytes | none known at 52baeae |

| 39 | sandbox integrity contents checks | sandboxing/src/sandbox_integrity/contents.rs | codex_sandbox_integrity | golden-bytes | none known at 52baeae |

| 40 | spawn dispatch arm order + stdio/tty policy | sandboxing/src/spawn.rs | codex_spawn_exec | state-compare | oracle 0.164.0-alpha.9 vs tree 52baeae HEAD; diff vs tree first |

| 41 | execpolicy evaluation + network domains | execpolicy-rules/src/policy.rs | codex_execpolicy | golden-bytes | none known at 52baeae |

| 42 | execpolicy Starlark parser (def/load/comprehensions) | execpolicy/src/parser.rs | codex_execpolicy | golden-bytes | none known at 52baeae |

| 43 | execpolicy amend + advisory lock + idempotence | execpolicy/src/amend.rs | codex_execpolicy | state-compare | none known at 52baeae |

| 44 | execpolicy sandbox migration one-shot marker | execpolicy/src/sandbox_migration.rs | codex_sandbox_golden_expectations | state-compare | none known at 52baeae |

| 45 | dangerous command classification (bash/PowerShell) | shell-command/src/command_safety/{mod,is_dangerous_command,windows_dangerous_commands}.rs | codex_dangerous_command | golden-bytes | none known at 52baeae |

| 46 | shell literal lowering + tree-sitter fail-closed | shell-command/src/parse_command.rs | codex_shell_lowering | golden-bytes | grammar tables not yet extracted; opaque \
                    classification is the upstream fallback |

| 47 | guardian review assessment + routing matrix | core/src/guardian/{review,routing,decision}.rs | codex_guardian_review | golden-bytes | oracle 0.164.0-alpha.9 vs tree 52baeae HEAD; diff vs tree first |

| 48 | guardian transcript truncation + composition bytes | guardian-context/src/transcript.rs | codex_guardian_transcript | golden-bytes | none known at 52baeae |

| 49 | approval requirement decision + /approve retry | core/src/exec_policy.rs | codex_approval | state-compare | oracle 0.164.0-alpha.9 vs tree 52baeae HEAD; diff vs tree first |

| 50 | sandbox summary labels + writable-roots order | utils/sandbox-summary/src/lib.rs | codex_sandbox_summary_debug_service | golden-bytes | none known at 52baeae |

| 51 | debug-sandbox CLI arms + denial report format | cli/src/debug_sandbox.rs | codex_sandbox_summary_debug_service | state-compare | oracle 0.164.0-alpha.9 vs tree 52baeae HEAD; diff vs tree first |

| 52 | exec-server local_process start/read/write/exit | exec-server/src/local_process.rs | codex_local_process | state-compare | oracle 0.164.0-alpha.9 vs tree 52baeae HEAD; diff vs tree first |

| 53 | exec-server remote prepare gate order | exec-server/src/process_sandbox.rs | codex_daemon_remote_spawn | policy-bytes | oracle 0.164.0-alpha.9 vs tree 52baeae HEAD; diff vs tree first |

| 54 | seatbelt SBPL profile bytes (base/network/defaults) | sandboxing/src/seatbelt.rs | codex_seatbelt_windows | policy-bytes | P2 platform (OCCX-057/058), not runnable on Linux |

| 55 | seatbelt unix-socket + access policy builders | sandboxing/src/seatbelt.rs | codex_platform_exec | policy-bytes | P2 platform (OCCX-057/058), not runnable on Linux |

| 56 | seatbelt daemon protection + scratch roots | sandboxing/src/seatbelt_daemon.rs | codex_daemon_remote_spawn | policy-bytes | P2 platform (OCCX-057/058), not runnable on Linux |

| 57 | seatbelt credential files (16-cap, hardlink rule) | sandboxing/src/seatbelt_credential_files.rs | codex_platform_exec | platform-state | P2 platform (OCCX-057/058), not runnable on Linux |

| 58 | seatbelt spawn via /usr/bin/sandbox-exec | sandboxing/src/spawn.rs | codex_platform_effect_plans | platform-state | P2 platform (OCCX-057/058), not runnable on Linux |

| 59 | seatbelt denial logger parse + dedup | sandboxing/src/seatbelt.rs | codex_sandbox_summary_debug_service | golden-bytes | P2 platform (OCCX-057/058), not runnable on Linux |

| 60 | windows overrides resolve (token vs elevated refusals) | sandboxing/src/windows.rs | codex_seatbelt_windows | golden-bytes | P2 platform (OCCX-057/058), not runnable on Linux |

| 61 | windows setup helper payload + mode dispatch | windows-sandbox-rs/src/setup_provisioning.rs | codex_differential_goldens | platform-state | P2 platform (OCCX-057/058), not runnable on Linux |

| 62 | windows ACL edit order + ACE scopes + wording | windows-sandbox-rs/src/acl.rs | codex_platform_host | platform-state | P2 platform (OCCX-057/058), not runnable on Linux |

| 63 | windows write-ACL failure summary/log split | windows-sandbox-rs/src/setup_acl_error.rs | codex_differential_goldens | golden-bytes | P2 platform (OCCX-057/058), not runnable on Linux |

| 64 | windows read-ACL mutex existence/acquire | windows-sandbox-rs/src/setup_provisioning/read_acl_mutex.rs | codex_differential_goldens | platform-state | P2 platform (OCCX-057/058), not runnable on Linux |

| 65 | windows runtime-bin read/execute repair walk | windows-sandbox-rs/src/setup_provisioning/setup_runtime_bin.rs | codex_differential_goldens | platform-state | P2 platform (OCCX-057/058), not runnable on Linux |

| 66 | windows restricted token flags + capability SID refusal | windows-sandbox-rs/src/token.rs | codex_platform_host | platform-state | P2 platform (OCCX-057/058), not runnable on Linux |

| 67 | windows desktop policy sharing + create steps | windows-sandbox-rs/src/desktop.rs | codex_platform_host | platform-state | P2 platform (OCCX-057/058), not runnable on Linux |

| 68 | windows WFP provider/sublayer + 12-filter table | windows-sandbox-rs/src/firewall.rs | codex_platform_exec | platform-state | P2 platform (OCCX-057/058), not runnable on Linux |

| 69 | windows elevated capture (runner IPC + cancel writer) | windows-sandbox-rs/src/elevated_impl.rs | codex_differential_goldens | platform-state | P2 platform (OCCX-057/058), not runnable on Linux |

| 70 | windows provisioning refresh restart retry | windows-sandbox-rs/src/provisioning_client/refresh_retry.rs | codex_differential_goldens | platform-state | P2 platform (OCCX-057/058), not runnable on Linux |

| 71 | windows retained logons capture (<=2, distinct SID) | windows-sandbox-rs/src/uninstall_windows/retained_logons.rs | codex_differential_goldens | platform-state | P2 platform (OCCX-057/058), not runnable on Linux |

| 72 | windows cwd junction create/reuse via mklink /J | windows-sandbox-rs/src/bin/command_runner/win/cwd_junction.rs | codex_differential_goldens | platform-state | P2 platform (OCCX-057/058), not runnable on Linux |

| 73 | windows service IPC validate + machine policy | windows-sandbox-service/src/ipc.rs | codex_sandbox_summary_debug_service | golden-bytes | P2 platform (OCCX-057/058), not runnable on Linux |

| 74 | windows service package lifecycle + removal fence | windows-sandbox-service/src/package_lifecycle.rs | codex_windows_sandbox_service_lifecycle | platform-state | P2 platform (OCCX-057/058), not runnable on Linux |

| 75 | MXC prepare order + first-report bits + exit taxonomy | mxc-sandbox/src/lib.rs | codex_platform_effect_plans | platform-state | P2 platform (OCCX-057/058), not runnable on Linux |

| 76 | MXC managed-network validation + create-args order | mxc-sandbox/src/lib.rs | codex_platform_exec | policy-bytes | P2 platform (OCCX-057/058), not runnable on Linux |

| 77 | crate goldens: linux/sandboxing/execpolicy suites | linux-sandbox/tests + sandboxing/src/*_tests.rs | codex_sandbox_golden_expectations | golden-bytes | host bwrap 0.9.0; fresh --proc denied in VM, proc-fallback path comparable |

| 78 | crate goldens: windows test suites (38 files) | windows-sandbox-rs/src/**/*_tests.rs | codex_differential_goldens | platform-state | P2 platform (OCCX-057/058), not runnable on Linux |

| 79 | host error wording goldens registry | sandboxing + linux-sandbox error sites | codex_platform_effect_plans | golden-bytes | oracle 0.164.0-alpha.9 vs tree 52baeae HEAD; diff vs tree first |

## Round 18 (2026-12-23, transcription only, 12h hard rule)
No network/login/dialogue testing, no debugging, no platform
real-run (seatbelt/windows/MXC P2 semantics only, OCCX-057/058),
no differential check executed (registry extension below is
registration only); minimum compile sanity only (`TMPDIR=~/.cache/tmp
dune build -j 2 --build-dir ~/.cache/occx-sandbox-r18
occx/lib/sandbox`, pass; selftest compile-checked, not run).
Net +2,719 lines .ml in this directory (2 new modules 1,870 + 824,
selftest checks 25); STUB mentions in sandbox .ml remain 0.
Only occx/lib/sandbox/ touched by this track; bin/main not
edited, no git commit/push.

- codex_windows_unified_exec_shell.ml (new): every windows-sandbox-rs
  non-test file not named by earlier rounds — deny_read_resolver
  (+ protocol windows_glob scan plan/merge/root refusal/expand
  decision), setup_provisioning/sandbox_users (provision order,
  ensure-local-user rotation, Users-group best-effort, secret
  shape, secrets/marker JSON + SDDL, retained-vs-reopen marker),
  unified_exec legacy/elevated/windows_common (refusals, ConPTY
  vs pipes, wait/terminate/finalize, runner frames),
  uninstall processes/principals (5s drain, PID-reuse recheck,
  logon blocker, disable/validate/restore/remove), desktop/ssh
  (gates, station/desktop masks, ACE scan), helper copy
  freshness/rename race, setup_launch retained handles,
  token_user bounded SID, group_change retry; shell-command
  shell_detect (type/stem, passwd buffer, WindowsApps filter,
  fallback order, desktop bundle gate), startup scripts,
  shell_snapshot_restore brokered exports, powershell_parser
  AST oracle contract (cache/retry/framing/base64-UTF16),
  tree-sitter tables (bash + PowerShell allowlists, version
  pins, inline --flag=value masking, #requires, backtick table,
  bare-word refusals, literal command lowering). Snapshot
  capture/render/literals + grammar tables stay tools track.
- codex_policy_proxy_test_fixtures.ml (new): execpolicy/tests/basic.rs
  32 goldens, linux managed_proxy.rs helpers/skip decisions +
  13 goldens, daemon_sockets_tests.rs 5 goldens, powershell
  parser oracle 6 + shell_detect 4 + deny-resolver 22 goldens,
  powershell_lowering.json 68 cases verbatim, differential
  scan extension entries 80-119 (40 surfaces, table below;
  executable copy in differential_surfaces_extension).
- codex_sandbox_selftest.ml: pure round-18 checks appended
  (compile-checked only this round).
- dune: codex_windows_unified_exec_shell + codex_policy_proxy_test_fixtures
  added to codex_sandbox modules.

Remaining registered wiring (not sandbox transcription):
executing the differential registry (1-119) post-hard-rule
(bwrap/seccomp/managed-proxy/daemon probes on Linux; seatbelt
OCCX-057 and windows/MXC OCCX-058 on platform), bin/main
section-1 + `codex sandbox` CLI wiring (integrator),
tree-sitter C grammar compile + parser.c table extraction
execution (tools track owns grammar modules), golden
byte-verify on platform, network-proxy credential-broker/MITM
executor bodies (network-proxy track, OCCX-054/067).

## Differential-loop scan registry extension (round 18)
Entries 80-119 extend the round-17 registry (1-79 above).
Methods and deviation rules as in the round-17 registry;
executable copy: codex_policy_proxy_test_fixtures.
differential_surfaces_extension. Registration only.

| # | surface | upstream | occx module |
|---|---|---|---|
| 80 | windows deny-read glob scan plan + merge | windows-sandbox-rs/src/deny_read_resolver.rs | codex_windows_unified_exec_shell |
| 81 | windows deny-read expansion snapshot | windows-sandbox-rs/src/deny_read_resolver.rs | codex_windows_unified_exec_shell |
| 82 | sandbox users provision + secrets JSON | windows-sandbox-rs/src/setup_provisioning/sandbox_users.rs | codex_windows_unified_exec_shell |
| 83 | setup marker SDDL + commit JSON | windows-sandbox-rs/src/setup_provisioning/sandbox_users.rs | codex_windows_unified_exec_shell |
| 84 | legacy backend spawn/wait/terminate | windows-sandbox-rs/src/unified_exec/backends/legacy.rs | codex_windows_unified_exec_shell |
| 85 | elevated backend runner transport retry | windows-sandbox-rs/src/unified_exec/backends/elevated.rs | codex_windows_unified_exec_shell |
| 86 | runner frame reader/writer semantics | windows-sandbox-rs/src/unified_exec/backends/windows_common.rs | codex_windows_unified_exec_shell |
| 87 | uninstall stop processes + logon drain | windows-sandbox-rs/src/uninstall_windows/processes.rs | codex_windows_unified_exec_shell |
| 88 | uninstall principals disable/restore/remove | windows-sandbox-rs/src/uninstall_windows/principals.rs | codex_windows_unified_exec_shell |
| 89 | ssh desktop access grant | windows-sandbox-rs/src/desktop/ssh.rs | codex_windows_unified_exec_shell |
| 90 | helper copy freshness + rename race | windows-sandbox-rs/src/helper_materialization/copy.rs | codex_windows_unified_exec_shell |
| 91 | setup launch retained handles | windows-sandbox-rs/src/setup_launch.rs | codex_windows_unified_exec_shell |
| 92 | token user bounded SID copy | windows-sandbox-rs/src/token_user.rs | codex_windows_unified_exec_shell |
| 93 | group change retry deadline | windows-sandbox-rs/src/provisioning_client/group_change.rs | codex_windows_unified_exec_shell |
| 94 | shell detect type + fallback order | shell-command/src/shell_detect.rs | codex_windows_unified_exec_shell |
| 95 | windowsapps powershell compatibility filter | shell-command/src/shell_detect.rs | codex_windows_unified_exec_shell |
| 96 | shell startup scripts zsh/bash | shell-command/src/startup.rs | codex_windows_unified_exec_shell |
| 97 | brokered credential restore exports | shell-command/src/shell_snapshot_restore.rs | codex_windows_unified_exec_shell |
| 98 | powershell AST oracle cache/retry | shell-command/src/command_safety/powershell_parser.rs | codex_windows_unified_exec_shell |
| 99 | powershell parser request/response framing | shell-command/src/command_safety/powershell_parser.rs | codex_windows_unified_exec_shell |
| 100 | bash tree-sitter allowlist walk | shell-command/src/bash.rs | codex_windows_unified_exec_shell |
| 101 | powershell tree-sitter allowlist + lowering order | shell-command/src/command_safety/powershell_tree_sitter.rs | codex_windows_unified_exec_shell |
| 102 | powershell lowering fixture 68 cases | shell-command/src/command_safety/fixtures/powershell_lowering.json | codex_policy_proxy_test_fixtures |
| 103 | execpolicy basic goldens 32 tests | execpolicy/tests/basic.rs | codex_policy_proxy_test_fixtures |
| 104 | managed proxy skip probe decision | linux-sandbox/tests/suite/managed_proxy.rs | codex_policy_proxy_test_fixtures |
| 105 | managed proxy reaper + bridges behaviour | linux-sandbox/tests/suite/managed_proxy.rs | codex_policy_proxy_test_fixtures |
| 106 | managed proxy fail-closed + egress routing | linux-sandbox/tests/suite/managed_proxy.rs | codex_policy_proxy_test_fixtures |
| 107 | daemon socket isolation private tmp | linux-sandbox/tests/suite/daemon_sockets_tests.rs | codex_policy_proxy_test_fixtures |
| 108 | daemon socket alias startup rejection | linux-sandbox/tests/suite/daemon_sockets_tests.rs | codex_policy_proxy_test_fixtures |
| 109 | legacy landlock read-only rejection | linux-sandbox/tests/suite/daemon_sockets_tests.rs | codex_policy_proxy_test_fixtures |
| 110 | deny resolver test suite 22 cases | windows-sandbox-rs/src/deny_read_resolver.rs | codex_policy_proxy_test_fixtures |
| 111 | shell detect test suite | shell-command/src/shell_detect.rs | codex_policy_proxy_test_fixtures |
| 112 | powershell parser oracle test suite | shell-command/src/command_safety/powershell_parser.rs | codex_policy_proxy_test_fixtures |
| 113 | seatbelt daemon/scratch precision recheck | sandboxing/src/seatbelt_daemon.rs | codex_seatbelt_windows |
| 114 | windows MXC report/metric precision recheck | mxc-sandbox/src/lib.rs | codex_platform_effect_plans |
| 115 | live backend service IPC precision recheck | windows-sandbox-service/src/ipc.rs | codex_sandbox_summary_debug_service |
| 116 | daemon remote spawn precision recheck | exec-server/src/remote_process.rs | codex_daemon_remote_spawn |
| 117 | crate goldens linux suite recheck | linux-sandbox/tests | codex_sandbox_golden_expectations |
| 118 | crate goldens windows suite recheck | windows-sandbox-rs/src | codex_differential_goldens |
| 119 | tree-sitter grammar version pins | shell-command/Cargo.toml | codex_windows_unified_exec_shell |

## Round 19 (2026-12-23, transcription only, 12h hard rule)
No network/login/dialogue testing, no debugging, no platform
real-run (seatbelt/windows/MXC P2 semantics only, OCCX-057/058),
no differential check executed (registry extension below is
registration only), no build this round per instruction;
selftest checks appended, not run. Net +2,959 lines .ml in
this directory (2 new modules 1,982 + 969, selftest checks 8);
STUB mentions in sandbox .ml remain 0. Only occx/lib/sandbox/
touched; bin/main not edited, no git commit/push.

- codex_embedded_assets.ml (new): every non-Rust sandbox asset
  not named by earlier rounds, copied 1:1 verbatim and
  byte-length pinned -- powershell_parser.ps1 (281 lines,
  include_str! oracle script; round 18 pinned the contract),
  removal.ps1 (191, include_str! SYSTEM removal script; round
  16 pinned the gate table), codex-windows-sandbox-setup.
  manifest (10, asInvoker/uiAccess=false) + windows-sandbox-rs
  build.rs embed arms (rerun line, non-Windows early return,
  msvc/gnu-llvm link args, wildcard silence, helper-only
  scope), execpolicy/examples/example.codexpolicy (78),
  credential_file_probe.py (89, rotation fixture),
  sandbox_smoketests.py (936, manual Windows suite) + its 58
  case-name registry + runner semantics (CLI resolution order,
  20s timeout, USERPROFILE roots, RO TEMP probe adaptation);
  documented contracts from linux-sandbox/README.md (helper
  shape, transparent TCP/DNS/relay/PID-mode, bwrap selection,
  WSL, landlock rejection, mount layering, glob scan,
  deny_read, proc/inherit-pid), mxc-sandbox/README.md (route,
  availability, precedence, volume-root identity, selection/
  rollout, exit-code taxonomy, reserved env, limits) and
  execpolicy/README.md (shapes, host-executable fallback, CLI,
  response, canonical matching) as 62 (topic, contract) pairs.
- codex_test_function_registry.ml (new): all 639 functions in 91
  upstream sandbox test files (linux-sandbox, sandboxing,
  windows-sandbox-rs, windows-sandbox-service, execpolicy,
  shell-command, arg0, bwrap, mxc-sandbox) whose names no
  earlier sandbox module mentions, registered (file, name,
  class) for the post-hard-rule differential loop;
  shell_snapshot_tests.rs excluded (tools track),
  network-proxy tests excluded (OCCX-054/067 track);
  managed_tcp_test_bwrap.bzl fixture pin (Ubuntu 24.04 bwrap
  0.9.0-1ubuntu0.3 deb URL + sha256 copied 1:1, usr/bin/bwrap
  export); differential scan extension entries 120-159
  (40 surfaces, table below; executable copy in
  differential_surfaces_round19).
- codex_sandbox_selftest.ml: pure round-19 checks appended
  (not run this round).
- dune: codex_embedded_assets + codex_test_function_registry added
  to codex_sandbox modules.

Remaining registered wiring (not sandbox transcription):
executing the differential registry (1-159) post-hard-rule
(bwrap/seccomp/managed-proxy/daemon probes on Linux; seatbelt
OCCX-057 and windows/MXC OCCX-058 on platform), bin/main
section-1 + `codex sandbox` CLI wiring (integrator),
tree-sitter C grammar compile + parser.c table extraction
execution (tools track owns grammar modules + shell_snapshot),
golden byte-verify on platform, network-proxy
credential-broker/MITM executor bodies (network-proxy track,
OCCX-054/067).

## Differential-loop scan registry extension (round 19)
Entries 120-159 extend the round-17 registry (1-79) and
round-18 extension (80-119). Methods and deviation rules as
in the round-17 registry; executable copy:
codex_test_function_registry.differential_surfaces_round19.
Registration only.

| # | surface | upstream | occx module |
|---|---|---|---|
| 120 | powershell parser script bytes | shell-command/src/command_safety/powershell_parser.ps1 | codex_embedded_assets |
| 121 | removal script bytes | windows-sandbox-service/src/registered_runtime/removal.ps1 | codex_embedded_assets |
| 122 | setup manifest + build.rs embed arms | windows-sandbox-rs/build.rs | codex_embedded_assets |
| 123 | example codexpolicy load + match examples | execpolicy/examples/example.codexpolicy | codex_embedded_assets |
| 124 | credential file probe fixture rotation | linux-sandbox/tests/suite/credential_file_probe.py | codex_embedded_assets |
| 125 | windows smoketests RO/WS write cases | windows-sandbox-rs/sandbox_smoketests.py | codex_embedded_assets |
| 126 | windows smoketests junction/symlink/ADS cases | windows-sandbox-rs/sandbox_smoketests.py | codex_embedded_assets |
| 127 | windows smoketests loopback proxy fixtures | windows-sandbox-rs/sandbox_smoketests.py | codex_embedded_assets |
| 128 | linux README transparent-tcp contract | linux-sandbox/README.md | codex_embedded_assets |
| 129 | linux README bwrap selection + WSL contract | linux-sandbox/README.md | codex_embedded_assets |
| 130 | linux README mount layering + glob contract | linux-sandbox/README.md | codex_embedded_assets |
| 131 | linux README proc + inherit-pid contract | linux-sandbox/README.md | codex_embedded_assets |
| 132 | mxc README selection + rollout contract | mxc-sandbox/README.md | codex_embedded_assets |
| 133 | mxc README exit-code taxonomy | mxc-sandbox/README.md | codex_embedded_assets |
| 134 | mxc README volume-root + identity contract | mxc-sandbox/README.md | codex_embedded_assets |
| 135 | mxc README limits contract | mxc-sandbox/README.md | codex_embedded_assets |
| 136 | execpolicy README shapes + host-executable contract | execpolicy/README.md | codex_embedded_assets |
| 137 | execpolicy README CLI + response contract | execpolicy/README.md | codex_embedded_assets |
| 138 | test-fn registry linux unit suites | linux-sandbox/src/*_tests.rs | codex_test_function_registry |
| 139 | test-fn registry linux suite sandbox.rs | linux-sandbox/tests/suite/sandbox.rs | codex_test_function_registry |
| 140 | test-fn registry sandboxing manager/policy | sandboxing/src/{manager,policy_transforms}_tests.rs | codex_test_function_registry |
| 141 | test-fn registry seatbelt suites | sandboxing/src/seatbelt*_tests.rs | codex_test_function_registry |
| 142 | test-fn registry windows unit suites | windows-sandbox-rs/src/**/*_tests.rs | codex_test_function_registry |
| 143 | test-fn registry windows service suites | windows-sandbox-service/src/**/*_tests.rs | codex_test_function_registry |
| 144 | test-fn registry mxc policy/transport | mxc-sandbox/src/{policy,transport}_tests.rs | codex_test_function_registry |
| 145 | test-fn registry execpolicy/shell remainder | execpolicy/tests/basic.rs | codex_test_function_registry |
| 146 | managed tcp bwrap bazel fixture pin | linux-sandbox/managed_tcp_test_bwrap.bzl | codex_test_function_registry |
| 147 | bwrap suite signal forwarder + pid namespace | linux-sandbox/tests/suite/sandbox.rs | codex_test_function_registry |
| 148 | seatbelt args unix-socket matrix | sandboxing/src/seatbelt_tests.rs | codex_test_function_registry |
| 149 | windows runtime ownership suite | windows-sandbox-rs/src/runtime_ownership_tests.rs | codex_test_function_registry |
| 150 | windows no-reparse-dir suite | windows-sandbox-rs/src/no_reparse_dir_tests.rs | codex_test_function_registry |
| 151 | service ipc + machine policy suites | windows-sandbox-service/src/{ipc,machine_policy}_tests.rs | codex_test_function_registry |
| 152 | linux run-main unit suite | linux-sandbox/src/linux_run_main_tests.rs | codex_test_function_registry |
| 153 | bwrap unit suite mount masking | linux-sandbox/src/bwrap_tests.rs | codex_test_function_registry |
| 154 | daemon mounts + fd mount suites | linux-sandbox/src/{daemon_mounts,fd_mount}_tests.rs | codex_test_function_registry |
| 155 | violation + terminal queries suites | sandboxing/src/{violation,terminal_queries}_tests.rs | codex_test_function_registry |
| 156 | windows token/desktop/acl suites | windows-sandbox-rs/src/{token,desktop,acl}_tests.rs | codex_test_function_registry |
| 157 | helper manifest + support harness | windows-sandbox-rs/tests/helper_manifest.rs | codex_test_function_registry |
| 158 | asset byte-length registry self-check | occx/lib/sandbox/codex_embedded_assets.ml | codex_embedded_assets |
| 159 | scan registry 120-159 uniqueness | occx/lib/sandbox/codex_test_function_registry.ml | codex_test_function_registry |

## Round 20 (2026-12-23, transcription only, 12h hard rule)
No network/login/dialogue testing, no debugging, no platform
real-run (seatbelt/windows/MXC P2 semantics only, OCCX-057/058),
no differential check executed (registry extension below is
registration only); minimum compile sanity only (`TMPDIR=~/.cache/tmp
dune build -j 2 --build-dir ~/.cache/occx-sandbox-r20
occx/lib/sandbox`, pass after one match-nesting fix; selftest
compile-checked, not run). Net +2,662 lines .ml in this
directory (2 new modules 1,854 + 803, selftest checks 5 lines;
dune modules list +2/-1, COVERAGE +116); STUB mentions in sandbox .ml remain 0. Only
occx/lib/sandbox/ touched; bin/main not edited, no git
commit/push.

- codex_guardian_context_preparation.ml (new): every guardian-context
  non-test file no earlier sandbox module named -- action
  (mcp description strip, kind debug, sync/async/network/
  terminal/native/encrypted framing, for_mcp pretty/compact/
  preview binary search), authorization (versions, root message
  role labeling + host notices, root/trusted-answers sections),
  allocation (section id table, candidate framing cost, demand
  allocate pinned/required-rev/optional-rev, quota headroom
  scaling + packing-gap refill, reserved item ids, enforce loop
  order), retained_instructions + verified_answers (legacy/
  modern order labels, scoped render, omission prune/availability,
  fixed vs elastic delivered removal, answer fits), trusted
  skills/tool/descriptions + sender messages (768/512 caps,
  attestation JSON), native_tool_call framing/evidence,
  subagent_reply conversion, preparation root (handoff window 3,
  900-token/16-message caps, legacy dedup, notice order), repl
  (32000-byte suffix selection, layouts/markers), images (4 /
  8MiB eviction), audio transcripts, async_entries + elastic
  entry caps. Truncation-policy arithmetic (4 bytes/token)
  pinned at module head.
- codex_pty_spawn_helper.ml (new): utils/pty spawn_helper +
  spawn_helper_main (init dispatch, env encoding 8MiB, helper
  argv order, report prefix/errno protocol, fallback taxonomy,
  setup order, exit 127), linux_fds (close_range gap walk,
  getdents64 proc fallback), linux_process_group (pidfd group
  termination), unix_io (reader/writer, VEOF close),
  win/procthreadattr (wezterm MIT attribution, job/pseudoconsole
  attribute values), uds windows_peer + windows_socket_validation
  (peer elevation refusal wording, pinned directory), BUILD.bazel
  registry for all 10 sandbox-crate files (compile_data, test
  tags, manifest link contract, bwrap-ffi/sha256 env), and
  differential scan extension entries 160-199 (40 surfaces with
  concrete command/input/expected; executable copy in
  differential_surfaces_round20).
- codex_sandbox_selftest.ml: pure round-20 checks appended
  (compile-checked only this round).
- dune: codex_guardian_context_preparation + codex_pty_spawn_helper
  added to codex_sandbox modules.

Remaining registered wiring (not sandbox transcription):
executing the differential registry (1-199) post-hard-rule
(bwrap/seccomp/managed-proxy/daemon/spawn-helper probes on
Linux; seatbelt OCCX-057 and windows/MXC OCCX-058 on platform),
bin/main section-1 + `codex sandbox` CLI wiring (integrator),
tree-sitter C grammar compile + parser.c table extraction
execution (tools track owns grammar modules + shell_snapshot),
golden byte-verify on platform, network-proxy
credential-broker/MITM executor bodies (network-proxy track,
OCCX-054/067), guardian-context test-file goldens (registered
in Codex_test_function_registry; bodies execute post-hard-rule).

## Differential-loop scan registry extension (round 20)
Entries 160-199 extend the round-17 registry (1-79), round-18
extension (80-119) and round-19 extension (120-159). Methods
and deviation rules as in the round-17 registry; executable
copy: codex_pty_spawn_helper.differential_surfaces_round20
(each entry also pins command/input/expected surface).
Registration only.

| # | surface | upstream | occx module |
|---|---|---|---|
| 160 | guardian root message role labeling | guardian-context/src/authorization.rs | codex_guardian_context_preparation |
| 161 | guardian host notice fixed texts | guardian-context/src/authorization.rs | codex_guardian_context_preparation |
| 162 | planned action sync/async/network framing | guardian-context/src/action.rs | codex_guardian_context_preparation |
| 163 | mcp action admission ladder + preview search | guardian-context/src/action.rs | codex_guardian_context_preparation |
| 164 | trusted skills path budget skip-continue | guardian-context/src/trusted_skills.rs | codex_guardian_context_preparation |
| 165 | trusted tool attestation JSON + truncation | guardian-context/src/trusted_tool.rs | codex_guardian_context_preparation |
| 166 | verified answers completeness + order labels | guardian-context/src/verified_answers.rs | codex_guardian_context_preparation |
| 167 | retained instructions legacy vs modern labels | guardian-context/src/retained_instructions.rs | codex_guardian_context_preparation |
| 168 | retained omission prune + availability notice | guardian-context/src/retained_instructions.rs | codex_guardian_context_preparation |
| 169 | delivered instruction removal fixed vs elastic | guardian-context/src/retained_instructions.rs | codex_guardian_context_preparation |
| 170 | native call framing + evidence output | guardian-context/src/native_tool_call.rs | codex_guardian_context_preparation |
| 171 | encrypted subagent reply conversion | guardian-context/src/subagent_reply.rs | codex_guardian_context_preparation |
| 172 | allocation section id table | guardian-context/src/allocation.rs | codex_guardian_context_preparation |
| 173 | elastic quota growth + packing-gap refill | guardian-context/src/allocation.rs | codex_guardian_context_preparation |
| 174 | reserved elastic item ids | guardian-context/src/allocation.rs | codex_guardian_context_preparation |
| 175 | root handoff window selection | guardian-context/src/preparation/root.rs | codex_guardian_context_preparation |
| 176 | root candidate preparation fixed vs elastic | guardian-context/src/preparation/root.rs | codex_guardian_context_preparation |
| 177 | node repl suffix selection + markers | guardian-context/src/preparation/repl.rs | codex_guardian_context_preparation |
| 178 | transcript image collect eviction | guardian-context/src/images.rs | codex_guardian_context_preparation |
| 179 | audio transcript collection gates | guardian-context/src/audio_transcripts.rs | codex_guardian_context_preparation |
| 180 | async entry caps trusted tool/skills/reviews | guardian-context/src/preparation/async_entries.rs | codex_guardian_context_preparation |
| 181 | elastic entry caps + verified answer replacement | guardian-context/src/preparation/elastic.rs | codex_guardian_context_preparation |
| 182 | spawn helper init dispatch + registration | utils/pty/src/spawn_helper.rs | codex_pty_spawn_helper |
| 183 | spawn helper env encoding + argv order | utils/pty/src/spawn_helper.rs | codex_pty_spawn_helper |
| 184 | spawn helper report protocol | utils/pty/src/spawn_helper.rs | codex_pty_spawn_helper |
| 185 | spawn helper main validation + exit 127 | utils/pty/src/spawn_helper_main.rs | codex_pty_spawn_helper |
| 186 | spawn helper setup order pipe vs pty | utils/pty/src/spawn_helper_main.rs | codex_pty_spawn_helper |
| 187 | linux fd close_range gap walk | utils/pty/src/linux_fds.rs | codex_pty_spawn_helper |
| 188 | linux fd proc fallback getdents parse | utils/pty/src/linux_fds.rs | codex_pty_spawn_helper |
| 189 | pidfd process-group termination | utils/pty/src/linux_process_group.rs | codex_pty_spawn_helper |
| 190 | pty unix io reader/writer + VEOF close | utils/pty/src/unix_io.rs | codex_pty_spawn_helper |
| 191 | conpty attribute list job/pseudoconsole | utils/pty/src/win/procthreadattr.rs | codex_pty_spawn_helper |
| 192 | windows daemon peer authentication | uds/src/windows_peer.rs | codex_pty_spawn_helper |
| 193 | windows private socket path validation | uds/src/windows_socket_validation.rs | codex_pty_spawn_helper |
| 194 | bazel sandboxing/linux compile data | sandboxing/BUILD.bazel + linux-sandbox/BUILD.bazel | codex_pty_spawn_helper |
| 195 | bazel windows manifest link contract | windows-sandbox-rs/BUILD.bazel | codex_pty_spawn_helper |
| 196 | bazel bwrap ffi + sha256 env | bwrap/BUILD.bazel | codex_pty_spawn_helper |
| 197 | bazel remaining crate targets | execpolicy/mxc-sandbox/shell-command/arg0/windows-sandbox-service \
       BUILD.bazel | codex_pty_spawn_helper |
| 198 | guardian tail constants registry | guardian-context/src/{lib,preparation,reviews}.rs | codex_guardian_context_preparation |
| 199 | scan registry 160-199 uniqueness | occx/lib/sandbox/codex_pty_spawn_helper.ml | codex_pty_spawn_helper |

## Round 21 (2026-12-23, transcription only, 12h hard rule)
No network/login/dialogue testing, no debugging, no platform
real-run (seatbelt/windows/MXC P2 semantics only, OCCX-057/058),
no differential check executed (registry extension below is
registration only); minimum compile sanity only (`TMPDIR=~/.cache/tmp
dune build -j 2 --build-dir ~/.cache/occx-sandbox-r21
occx/lib/sandbox`, pass after quoted-string delimiter + match
parenthesization fixes; selftest compile-checked, not run).
Net +3,035 lines .ml in this directory (2 new modules 1,767 +
1,261, selftest checks 7; dune modules +2); STUB mentions in
sandbox .ml remain 0. Only occx/lib/sandbox/ touched; bin/main
not edited, no git commit/push.

- codex_shell_snapshot.ml (new): every
  shell-command snapshot file no earlier sandbox module named
  -- shell_snapshot.rs (posix ENV expansion helper verbatim,
  SnapshotStartup), shell_snapshot_exports.rs (bash compgen/
  declare, zsh typeset readonly-skip, sh unset-export identity
  confirmation, NUL record framing), shell_snapshot_capture.rs
  (capture/source scripts with upstream replacement order,
  zsh/bash/sh templates verbatim, CapturedSnapshot::parse
  complete-record rejection, sh declaration-environment
  synthesis with shlex quoting, CODEX_THREAD_ID/
  CODEX_TOOL_CALL_ID retention drop, zsh tied-array literal
  decode + separator), shell_snapshot_render.rs (render_state,
  policy-admitted render_script, Value Literal/Credential
  parts, Assignment/Array/ArrayBinding rendering),
  shell_snapshot_credentials.rs (credential-alias detection
  incl. short-dummy broker confirmation, alias assignment
  splice to allowed key, tied-array crossing-element reject,
  invalid_export poisoning, readonly-alias metadata retention,
  literal-word final gate via injected literals callback),
  shell_snapshot_restore.rs full build_brokered_credential_
  exports (supersedes round-18 surface; xtrace suspend/restore,
  fail-closed exit 1, sorted copies/unsets);
  guardian-context guardian_tool_descriptions.rs (fragment
  kind/role/markers, capture-without-shortening) +
  sender_user_messages.rs (Shared scope, no-evidence notice);
  shell_snapshot_tests.rs 28 goldens registered.
  Reuse: shell_type + startup scripts from
  Codex_windows_unified_exec_shell, shlex quote shape from
  Codex_execpolicy; ococ has no snapshot equivalent.
- codex_network_proxy_request_policy.ml (new): network-proxy pure
  long tail no earlier sandbox module named --
  authorization_path.rs (segment safety, encoded-dot rule),
  body_budget.rs (8 slots, 5s reserve, lease reuse, eventstream/
  transfer-framing/content-length predicates, collect_body
  limit/trailers/capacity growth), environment_policy.rs
  (from_config projection, apply compose: review-selector union,
  denial preservation, socket retain/insert, both-grants rule,
  local-binding denial wins), socket_path.rs (windows absolute
  syntax incl. verbatim/device/UNC), request_cancellation.rs
  (first reason wins), request_disconnect.rs (publish-on-drop),
  system_dns.rs (windows absolute lookup name, TXT refusal,
  family filter), secret_substitution.rs (validate bounds
  16..256/32/16MiB, compile placeholder containment, header
  support gate, apply search-work 256MiB bound, 65536
  occurrences, overlap/expanded-size rejects, header rewrite),
  transaction.rs (HttpTransaction validity, capture origin/
  framing gates, sha256 fingerprints with length-prefixed
  header hashing, not-reviewable deny gate), tcp_upstream.rs
  (parse nonzero port, connect decision order, self-tunnel
  refusal, CONNECT request shape, peer/status wording);
  test goldens registered: guardian-context 87 (20 files),
  utils/pty 67 (18 files), uds 12, network-proxy small suites
  18; differential scan extension entries 200-239 (40 surfaces,
  table below; executable copy in
  differential_surfaces_network_proxy).
  Reuse: Codex_domain_matcher.normalize_host,
  Codex_seccomp_domain_policy IP predicates/numeric_host_address,
  Codex_linux_helper_mounts.sha256_hex; ococ has no
  network-proxy equivalent.
- codex_sandbox_selftest.ml: pure round-21 checks appended
  (compile-checked only this round).
- dune: codex_shell_snapshot +
  codex_network_proxy_request_policy added to codex_sandbox modules.

Remaining registered wiring (not sandbox transcription):
executing the differential registry (1-239) post-hard-rule
(bwrap/seccomp/managed-proxy/daemon/spawn-helper/snapshot
probes on Linux; seatbelt OCCX-057 and windows/MXC OCCX-058 on
platform), bin/main section-1 + `codex sandbox` CLI wiring
(integrator), shell_snapshot_literals.rs literal decoder body
+ tree-sitter grammar binding (tools track; injected callback
seam pinned here), network-proxy credential-broker/MITM-hook/
AWS-SigV4 executor bodies (network-proxy track, OCCX-054/067),
golden byte-verify on platform.

## Differential-loop scan registry extension (round 21)
Entries 200-239 extend the round-17 registry (1-79), round-18
extension (80-119), round-19 extension (120-159) and round-20
extension (160-199). Methods and deviation rules as in the
round-17 registry; executable copy:
codex_network_proxy_request_policy.differential_surfaces_network_proxy.
Registration only.

| # | surface | upstream | occx module |
|---|---|---|---|
| 200 | shell snapshot capture script bash/zsh/sh | shell-command/src/shell_snapshot_capture.rs | codex_shell_snapshot |
| 201 | shell snapshot source replay group markers | shell-command/src/shell_snapshot_capture.rs | codex_shell_snapshot |
| 202 | posix ENV path expansion helper forms | shell-command/src/shell_snapshot.rs | codex_shell_snapshot |
| 203 | export declaration capture bash/zsh/sh | shell-command/src/shell_snapshot_exports.rs | codex_shell_snapshot |
| 204 | captured snapshot parse complete records | shell-command/src/shell_snapshot_capture.rs | codex_shell_snapshot |
| 205 | sh declaration environment synthesis quoting | shell-command/src/shell_snapshot_capture.rs | codex_shell_snapshot |
| 206 | zsh tied array decode + separator | shell-command/src/shell_snapshot_capture.rs | codex_shell_snapshot |
| 207 | snapshot render policy admitted exports | shell-command/src/shell_snapshot_render.rs | codex_shell_snapshot |
| 208 | credential alias splice allowed key | shell-command/src/shell_snapshot_credentials.rs | codex_shell_snapshot |
| 209 | credential alias short dummy confirmation | shell-command/src/shell_snapshot_credentials.rs | codex_shell_snapshot |
| 210 | tied array credential crossing element reject | shell-command/src/shell_snapshot_credentials.rs | codex_shell_snapshot |
| 211 | brokered credential restore exports xtrace | shell-command/src/shell_snapshot_restore.rs | codex_shell_snapshot |
| 212 | guardian tool descriptions fragment markers | guardian-context/src/guardian_tool_descriptions.rs | codex_shell_snapshot |
| 213 | sender user messages shared section notice | guardian-context/src/sender_user_messages.rs | codex_shell_snapshot |
| 214 | shell snapshot test suite 28 goldens | shell-command/src/shell_snapshot_tests.rs | codex_shell_snapshot |
| 215 | authorization path unambiguous segments | network-proxy/src/authorization_path.rs | codex_network_proxy_request_policy |
| 216 | body budget lease slots + framing predicates | network-proxy/src/body_budget.rs | codex_network_proxy_request_policy |
| 217 | body collect limit trailers capacity growth | network-proxy/src/body_budget.rs | codex_network_proxy_request_policy |
| 218 | environment policy compose denials sockets | network-proxy/src/environment_policy.rs | codex_network_proxy_request_policy |
| 219 | socket path absolute windows syntax | network-proxy/src/socket_path.rs | codex_network_proxy_request_policy |
| 220 | request cancellation first reason wins | network-proxy/src/request_cancellation.rs | codex_network_proxy_request_policy |
| 221 | request disconnect publish before cleanup | network-proxy/src/request_disconnect.rs | codex_network_proxy_request_policy |
| 222 | system dns lookup name + txt refusal | network-proxy/src/system_dns.rs | codex_network_proxy_request_policy |
| 223 | secret substitution config validate bounds | network-proxy/src/secret_substitution.rs | codex_network_proxy_request_policy |
| 224 | secret substitution apply search work limit | network-proxy/src/secret_substitution.rs | codex_network_proxy_request_policy |
| 225 | http transaction fingerprint validity | network-proxy/src/transaction.rs | codex_network_proxy_request_policy |
| 226 | http transaction capture origin + framing | network-proxy/src/transaction.rs | codex_network_proxy_request_policy |
| 227 | tcp upstream connect decision order | network-proxy/src/tcp_upstream.rs | codex_network_proxy_request_policy |
| 228 | guardian-context test goldens registry 87 | guardian-context/src/*_tests.rs | codex_network_proxy_request_policy |
| 229 | pty test goldens registry 67 | utils/pty/src/*_tests.rs | codex_network_proxy_request_policy |
| 230 | uds test goldens registry 12 | uds/src/lib_tests.rs | codex_network_proxy_request_policy |
| 231 | network-proxy small test goldens 18 | network-proxy/src/*_tests.rs | codex_network_proxy_request_policy |
| 232 | seatbelt profile bytes precision recheck | sandboxing/src/seatbelt.rs | codex_seatbelt_windows |
| 233 | windows overrides resolve precision recheck | sandboxing/src/windows.rs | codex_seatbelt_windows |
| 234 | mxc prepare exit taxonomy precision recheck | mxc-sandbox/src/lib.rs | codex_platform_effect_plans |
| 235 | linux helper stage order precision recheck | linux-sandbox/src/linux_run_main.rs | codex_helper_stage_order |
| 236 | execpolicy starlark corners precision recheck | execpolicy/src/parser.rs | codex_starlark_value_semantics |
| 237 | guardian transcript composition recheck | guardian-context/src/transcript.rs | codex_guardian_transcript |
| 238 | windows service ipc validate precision recheck | windows-sandbox-service/src/ipc.rs | codex_sandbox_summary_debug_service |
| 239 | scan registry 200-239 uniqueness | occx/lib/sandbox/codex_network_proxy_request_policy.ml | codex_network_proxy_request_policy |

## Rename + credential-broker/upstream transcription (2026-12-23, transcription only, 12h hard rule)
No network/login/dialogue testing, no debugging, no platform
real-run, no differential check executed (registry extension
below is registration only); minimum compile sanity only
(`TMPDIR=~/.cache/tmp dune build -j 2 --build-dir
~/.cache/occx-sandbox-rename occx/lib/sandbox`, pass; selftest
compile-checked, not run). Only occx/lib/sandbox/ touched; no
git commit/push. Net +3,084 lines .ml in this directory
(2 new modules 1,521 + 1,563; selftest checks +2; dune modules
+2, 18 module names renamed in place); STUB mentions in sandbox
.ml remain 0. New files are each <= 2000 lines; pre-existing
files over 2000 lines unchanged in size by the rename.

Filename rename (serial/index/non-semantic suffixes removed;
git mv, dune + in-directory module references + this file
synchronized; semantics unchanged). Old -> new module:
codex_sandbox_r21_shell_snapshot -> codex_shell_snapshot;
codex_sandbox_r21_proxy_goldens ->
codex_network_proxy_request_policy;
codex_crate_goldens_live -> codex_sandbox_golden_expectations;
codex_crate_goldens_tail -> codex_policy_proxy_test_fixtures;
codex_execpolicy_extra -> codex_execpolicy_check_migration;
codex_guardian_context_tail -> codex_guardian_context_preparation;
codex_linux_mounts_extra -> codex_linux_helper_mounts;
codex_linux_proxy_extra -> codex_linux_managed_proxy_routing;
codex_live_backend_service ->
codex_sandbox_summary_debug_service;
codex_live_interpreter -> codex_sandbox_effect_interpreter;
codex_live_service_lifecycle ->
codex_windows_sandbox_service_lifecycle;
codex_live_spawn_wiring -> codex_platform_spawn_pipeline;
codex_platform_live_effect -> codex_platform_effect_plans;
codex_platform_spawn_tail -> codex_pty_spawn_helper;
codex_sandbox_edges -> codex_seccomp_domain_policy;
codex_sandbox_longtail -> codex_mount_projection_policy;
codex_starlark_corners -> codex_starlark_value_semantics;
codex_windows_shell_tail -> codex_windows_unified_exec_shell;
codex_testfn_registry -> codex_test_function_registry.
References outside this directory still naming
Codex_sandbox_effect_interpreter's predecessor
(Codex_live_interpreter in occx/lib/provider/*) and
Codex_starlark_corners / Codex_live_spawn_wiring
(occx/lib/codex_integration.ml) are integrator sync items;
this line writes only occx/lib/sandbox/.

Resident scan item (every round): filename naming scan --
re-check that no sandbox filename carries a round/serial/
index suffix or a non-semantic suffix (tail, longtail, extra,
edges, corners, live, misc, deep, part, v-number, r-number);
every filename must be a true semantic class/module name.
Executable form: codex_proxy_upstream_policy
.filename_naming_scan_hold over sandbox_module_filenames
(54 names, matching the directory), registered as scan
entry 279 below.

- codex_credential_broker_policy.ml (new): network-proxy
  credential-broker pure surfaces no earlier sandbox module
  named -- destination.rs (scheme/wildcard/port/path parse,
  file-route HTTPS bounds, matches_host/hostname/request,
  requires_mitm/http interception, local-binding bypass),
  providers.rs + providers/github.rs + providers/openai.rs
  (provider tables verbatim, host bindings, shaped dummy
  target length, github Basic/Bearer/Token and openai Bearer
  header translation, GH_HOST hint, openai host dedup order),
  replacement.rs (span masked/render longest-overlap order,
  generated-alias digest ranges, child-env replacement plan),
  file_routes.rs bounds, context_text.rs +
  context_text/process_output.rs bounds and captured-output
  pipe ranges, configured.rs/registry.rs/matching.rs bounds
  and environment-key/auth-method/builtin-shape surfaces,
  jwt_presentation.rs (16KiB/8-claim/128/256 bounds, alg/crit/
  b64 header gates, exp/nbf/iat/jti handling, disclosed scalar
  validation, alias shape), jwt_grant.rs (generation/revoke/
  invalidate, resolve decision, refresh admission, 30s bound).
  Reuse: Codex_domain_matcher.normalize_host,
  Codex_network_proxy_request_policy.is_safe_for_authorization,
  Codex_seccomp_domain_policy loopback/bypass predicates,
  Codex_linux_helper_mounts.sha256_hex; ococ has no
  credential-broker equivalent. Verbatim copy: prefixes, env
  names, host lists, bounds, error wordings; no secret value.
- codex_proxy_upstream_policy.ml (new): upstream.rs (proxy
  env precedence/protocol filter, non-public bypass, tool-call
  attribution match), state.rs (constraints validation field
  order, mode rank, domain expansion arms, brokerage-created
  default allowlist), remote_config.rs (masking normalize,
  remote refusal wording, broker cache key), config/
  standalone.rs (normalize, unknown-field rule, enabled
  precondition), native_certs.rs platform file/dir tables +
  dedupe + PKIX OID, brokered_tunnel.rs (TLS/HTTP/opaque
  classification, upgrade/h2c admission), connection_lifecycle
  scope/listeners state, windows_tcp_attribution.rs pure row
  decisions, windows_proxy_ingress.rs route-SID registry,
  mitm_hook.rs config validation + pattern/literal/glob
  matcher + evaluation + JWT guest binding; 230 test goldens
  registered (credential-broker, jwt, mitm, upstream, remote,
  guardian history, windows unified-exec, pty suites);
  differential scan extension entries 240-279 (table below;
  executable copy differential_surfaces_proxy_upstream).
  Reuse: Codex_domain_matcher.normalize_host,
  Codex_credential_broker_policy provider tables; ococ has no
  upstream-proxy/MITM-hook equivalent.

Remaining registered wiring (not sandbox transcription):
executing the differential registry (1-279) post-hard-rule,
integrator sync of out-of-directory references to renamed
modules (provider/*, codex_integration.ml), bin/main +
`codex sandbox` CLI wiring (integrator), credential-broker
live table / regex engine / MITM executor / AWS SigV4 signer
bodies (network-proxy track, OCCX-054/067), shell_snapshot_
literals decoder (tools track), seatbelt OCCX-057 and
windows/MXC OCCX-058 platform goldens, apply-patch/file-system
crates (tools track, not sandbox).

## Differential-loop scan registry extension (credential broker + upstream)
Entries 240-279 extend the registry (1-239). Registration
only; entry 279 is the resident filename-naming scan,
re-checked every round.

| # | surface | upstream | occx module |
|---|---|---|---|
| 240 | credential destination parse scheme wildcard port path | network-proxy/src/credential_broker/destination.rs | codex_credential_broker_policy |
| 241 | credential file route https exact origin bounds | network-proxy/src/credential_broker/destination.rs | codex_credential_broker_policy |
| 242 | github provider hosts prefixes enterprise binding | network-proxy/src/credential_broker/providers/github.rs | codex_credential_broker_policy |
| 243 | openai provider prefixes watermark host binding | network-proxy/src/credential_broker/providers/openai.rs | codex_credential_broker_policy |
| 244 | shaped dummy marker target length | network-proxy/src/credential_broker/providers.rs | codex_credential_broker_policy |
| 245 | github basic bearer token header translation | network-proxy/src/credential_broker/providers/github.rs | codex_credential_broker_policy |
| 246 | replacement spans longest overlap render masked | network-proxy/src/credential_broker/replacement.rs | codex_credential_broker_policy |
| 247 | generated alias digest dummy ranges | network-proxy/src/credential_broker/replacement.rs | codex_credential_broker_policy |
| 248 | credential file routes count bytes duplicate placeholder | network-proxy/src/credential_broker/file_routes.rs | codex_credential_broker_policy |
| 249 | context text field identity scan budget bounds | network-proxy/src/credential_broker/context_text.rs | codex_credential_broker_policy |
| 250 | captured output pipe ranges omission merge | network-proxy/src/credential_broker/context_text/process_output.rs | codex_credential_broker_policy |
| 251 | configured provider regex dummy environment key bounds | network-proxy/src/credential_broker/configured.rs | codex_credential_broker_policy |
| 252 | jwt presentation disclosed scalar claims bounds | network-proxy/src/jwt_presentation.rs | codex_credential_broker_policy |
| 253 | jwt grant generation revoke refresh admission | network-proxy/src/jwt_grant.rs | codex_credential_broker_policy |
| 254 | upstream proxy env precedence protocol filter | network-proxy/src/upstream.rs | codex_proxy_upstream_policy |
| 255 | upstream non-public target private ip bypass | network-proxy/src/upstream.rs | codex_proxy_upstream_policy |
| 256 | tool call attribution endpoint protocol match | network-proxy/src/upstream.rs | codex_proxy_upstream_policy |
| 257 | policy constraints enabled mode boolean ceilings | network-proxy/src/state.rs | codex_proxy_upstream_policy |
| 258 | allowed denied domain expansion constraint arms | network-proxy/src/state.rs | codex_proxy_upstream_policy |
| 259 | brokerage created proxy default allowlist | network-proxy/src/state.rs | codex_proxy_upstream_policy |
| 260 | remote config mitm credential refusal masking normalize | network-proxy/src/remote_config.rs | codex_proxy_upstream_policy |
| 261 | remote broker cache key environment conversation | network-proxy/src/remote_config.rs | codex_proxy_upstream_policy |
| 262 | standalone config normalize unknown field strict | network-proxy/src/config/standalone.rs | codex_proxy_upstream_policy |
| 263 | native certs platform file dir tables dedupe | network-proxy/src/native_certs.rs | codex_proxy_upstream_policy |
| 264 | brokered tunnel tls http opaque classification | network-proxy/src/brokered_tunnel.rs | codex_proxy_upstream_policy |
| 265 | brokered tunnel upgrade h2c response admission | network-proxy/src/brokered_tunnel.rs | codex_proxy_upstream_policy |
| 266 | connection lifecycle cancel shutdown listener drain | network-proxy/src/connection_lifecycle/scope.rs | codex_proxy_upstream_policy |
| 267 | windows tcp owner row unique client pid | network-proxy/src/windows_tcp_attribution.rs | codex_proxy_upstream_policy |
| 268 | windows proxy ingress route sid uniqueness | network-proxy/src/windows_proxy_ingress.rs | codex_proxy_upstream_policy |
| 269 | mitm hook config validate schemes methods paths body | network-proxy/src/mitm_hook.rs | codex_proxy_upstream_policy |
| 270 | mitm hook pattern literal glob matcher evaluation | network-proxy/src/mitm_hook.rs | codex_proxy_upstream_policy |
| 271 | mitm jwt binding guest alias single authorization | network-proxy/src/mitm_hook.rs | codex_proxy_upstream_policy |
| 272 | credential broker test goldens registry | network-proxy/src/credential_broker_tests.rs | codex_proxy_upstream_policy |
| 273 | jwt grant presentation test goldens registry | network-proxy/src/jwt_grant_tests.rs | codex_proxy_upstream_policy |
| 274 | mitm forwarding test goldens registry | network-proxy/src/mitm_tests.rs | codex_proxy_upstream_policy |
| 275 | upstream remote config test goldens registry | network-proxy/src/upstream_tests.rs | codex_proxy_upstream_policy |
| 276 | guardian history test goldens registry | guardian-context/src/history.rs | codex_proxy_upstream_policy |
| 277 | windows unified exec test goldens registry | windows-sandbox-rs/src/unified_exec/tests.rs | codex_proxy_upstream_policy |
| 278 | pty test goldens registry | utils/pty/src/tests.rs | codex_proxy_upstream_policy |
| 279 | filename naming scan resident no serial index non-semantic names | occx/lib/sandbox/COVERAGE.md | codex_proxy_upstream_policy |

## Round 23 (2026-12-23, transcription only, 12h hard rule)
No network/login/dialogue testing, no debugging, no platform
real-run (seatbelt/windows/MXC P2 semantics only, OCCX-057/058),
no differential check executed (registry extension below is
registration only); minimum compile sanity only
(`TMPDIR=~/.cache/tmp dune build -j 2 --build-dir
~/.cache/occx-sandbox-semantic23 occx/lib/sandbox`, pass;
selftest compile-checked, not run). Net +1,852 lines .ml in
this directory (2 new modules 827 + 1,018, selftest checks 7;
dune modules +2); STUB mentions in sandbox .ml remain 0. Only
occx/lib/sandbox/ touched; no git commit/push. New files are
each <= 2000 lines; pre-existing files over 2000 lines
unchanged. Filename naming scan re-checked (entry 319):
56 sandbox module filenames, all true semantic class/module
names, no round/serial/index or non-semantic suffix.

- codex_windows_stable_ingress_goldens.ml (new): the last
  unmentioned sandbox-adjacent upstream file,
  network-proxy/tests/windows_stable_ingress.rs (595) --
  env/mode/id constants verbatim, StaticReloader, build_proxy
  config + builder order, local_addrs/requested_addrs, stable
  address selection (first http kept, second socks adopted,
  first proxy reports stable pair, third proxy reuses stable
  pair after shutdown+drop), route-SID lifecycle (distinct per
  proxy/environment, shutdown/drop revokes only owner routes,
  dropped handle clears SID), recording decider + exact
  recorded-request assertions (Http then Http+Socks5Tcp, no
  cross-route leakage), restricted child env insert order /
  mode selection / argv / token construction order
  (capability SID literal copied 1:1, then route SID) / spawn
  + 30s wait/terminate/exit wording, child exercise matrix
  (missing-route both error, allowed 200, denied 403,
  http-only socks error, policy socks Connected/Denied),
  HTTP request/status wire shapes, SOCKS5 greeting/request/
  reply/bound-address shapes, origin fixed response, 45
  goldens; differential scan extension entries 280-319
  (table below; executable copy
  differential_surfaces_stable_ingress) and the resident
  filename-naming scan over all 56 module names.
  Reuse: route-SID decisions from Codex_proxy_upstream_policy,
  SOCKS5 framing shape from Codex_linux_managed_proxy_routing,
  restricted-token spawn shape from Codex_platform_spawn /
  Codex_spawn_exec; ococ has no shared-ingress equivalent.
  Verbatim copy: env keys, mode spellings, environment ids,
  denied host, capability SID test literal, timeouts, wire
  bytes, error wordings; no credential value.
- codex_windows_service_runtime_contract.ml (new): live
  service + platform spawn precision re-read --
  windows-sandbox-service service.rs (event ids 1000-1003/
  2000-2002/3002-3004, dispatcher OnceLock + table shape,
  foreground mode, service_main stop-reason selection,
  inner order, DACL SDDL verbatim + create/read/set contexts,
  fatal hresult chain selection without stringifying,
  control handler stop/shutdown/interrogate/sessionchange
  decisions, event-log source/truncation at 1024 UTF-16 units
  with control-char replacement, report_status field rules),
  ipc.rs (4096/512/5s bounds, pipe SDDL, run-loop
  refresh/accept/authorize/dispatch order, response mapping,
  write-response 1s close wait, accept disconnected reset,
  wake 25ms retry, single-frame validation, config-parse
  Unavailable deferral, policy-rejection diagnostic stage
  mapping + redaction), sandboxing windows.rs (WindowsToken
  prepare three branches, overrides resolve order incl.
  unelevated deny-read refusal wording verbatim + reason,
  managed routing dedicated/shared + executor None rule),
  spawn.rs (windows arm before tty, missing-request/
  codex_home/UTF-8 contexts, off-Windows bail, session
  request fields, finish_spawn terminal-query rule),
  seatbelt argv tail ("--" + command) and MXC
  managed-networking refusal verbatim; 47 goldens.
  Reuse: Codex_platform_spawn seatbelt shape,
  Codex_sandbox_manager type spellings,
  Codex_windows_sandbox_service_lifecycle decisions; ococ
  has no SCM/provisioning-pipe equivalent. Verbatim copy:
  SDDL strings, event messages, contexts, bounds.
- codex_sandbox_selftest.ml: pure round-23 checks appended
  (compile-checked only this round).
- dune: codex_windows_stable_ingress_goldens +
  codex_windows_service_runtime_contract added to
  codex_sandbox modules.

Remaining registered wiring (not sandbox transcription):
executing the differential registry (1-319) post-hard-rule
(bwrap/seccomp/managed-proxy/daemon/spawn-helper/snapshot
probes on Linux; seatbelt OCCX-057 and windows/MXC OCCX-058
on platform, incl. the stable-ingress restricted-token
scenario and SCM service/provisioning pipe on Windows),
integrator sync of out-of-directory renamed-module
references, bin/main + `codex sandbox` CLI wiring
(integrator), credential-broker live table / regex engine /
MITM executor / AWS SigV4 signer bodies (network-proxy
track, OCCX-054/067), shell_snapshot_literals decoder +
tree-sitter grammar binding (tools track), apply-patch/
file-system crates (tools track, not sandbox).

## Differential-loop scan registry extension (round 23)
Entries 280-319 extend the registry (1-279). Registration
only; entry 319 is the resident filename-naming scan,
re-checked every round.

| # | surface | upstream | occx module |
|---|---|---|---|
| 280 | stable ingress first proxy initial addrs | network-proxy/tests/windows_stable_ingress.rs | codex_windows_stable_ingress_goldens |
| 281 | stable http addr kept second socks adopted | network-proxy/tests/windows_stable_ingress.rs | codex_windows_stable_ingress_goldens |
| 282 | first proxy reports stable pair after second | network-proxy/tests/windows_stable_ingress.rs | codex_windows_stable_ingress_goldens |
| 283 | route sid distinct per proxy and environment | network-proxy/tests/windows_stable_ingress.rs | codex_windows_stable_ingress_goldens |
| 284 | prepare optional environment empty env map | network-proxy/tests/windows_stable_ingress.rs | codex_windows_stable_ingress_goldens |
| 285 | recording decider denial reason and poison recovery | network-proxy/tests/windows_stable_ingress.rs | codex_windows_stable_ingress_goldens |
| 286 | recorded requests exact protocol order assertion | network-proxy/tests/windows_stable_ingress.rs | codex_windows_stable_ingress_goldens |
| 287 | first environment child http only policy | network-proxy/tests/windows_stable_ingress.rs | codex_windows_stable_ingress_goldens |
| 288 | second environment child http and socks policy | network-proxy/tests/windows_stable_ingress.rs | codex_windows_stable_ingress_goldens |
| 289 | default route children cross denied hosts | network-proxy/tests/windows_stable_ingress.rs | codex_windows_stable_ingress_goldens |
| 290 | shutdown revokes only owner routes | network-proxy/tests/windows_stable_ingress.rs | codex_windows_stable_ingress_goldens |
| 291 | third proxy reuses stable addrs after drop | network-proxy/tests/windows_stable_ingress.rs | codex_windows_stable_ingress_goldens |
| 292 | drop handle clears restricting sid | network-proxy/tests/windows_stable_ingress.rs | codex_windows_stable_ingress_goldens |
| 293 | child mode env missing route http only policy | network-proxy/tests/windows_stable_ingress.rs | codex_windows_stable_ingress_goldens |
| 294 | child env insert order and required env parse | network-proxy/tests/windows_stable_ingress.rs | codex_windows_stable_ingress_goldens |
| 295 | restricted token capability then route sid order | network-proxy/tests/windows_stable_ingress.rs | codex_windows_stable_ingress_goldens |
| 296 | child spawn argv exact test nocapture single thread | network-proxy/tests/windows_stable_ingress.rs | codex_windows_stable_ingress_goldens |
| 297 | child wait timeout terminate exit wording | network-proxy/tests/windows_stable_ingress.rs | codex_windows_stable_ingress_goldens |
| 298 | http status request bytes and status parse | network-proxy/tests/windows_stable_ingress.rs | codex_windows_stable_ingress_goldens |
| 299 | socks greeting request reply bound address shapes | network-proxy/tests/windows_stable_ingress.rs | codex_windows_stable_ingress_goldens |
| 300 | origin fixed response and abort order | network-proxy/tests/windows_stable_ingress.rs | codex_windows_stable_ingress_goldens |
| 301 | windows service dispatcher init and table shape | windows-sandbox-service/src/service.rs | codex_windows_service_runtime_contract |
| 302 | windows service main stop reason selection | windows-sandbox-service/src/service.rs | codex_windows_service_runtime_contract |
| 303 | windows service dacl sddl hardening order | windows-sandbox-service/src/service.rs | codex_windows_service_runtime_contract |
| 304 | windows service control handler stop interrogate session | windows-sandbox-service/src/service.rs | codex_windows_service_runtime_contract |
| 305 | windows service status report pending running fields | windows-sandbox-service/src/service.rs | codex_windows_service_runtime_contract |
| 306 | windows service event log ids truncation control chars | windows-sandbox-service/src/service.rs | codex_windows_service_runtime_contract |
| 307 | windows service fatal hresult chain selection | windows-sandbox-service/src/service.rs | codex_windows_service_runtime_contract |
| 308 | provisioning ipc run loop refresh accept dispatch order | windows-sandbox-service/src/ipc.rs | codex_windows_service_runtime_contract |
| 309 | provisioning ipc accept disconnected reset wording | windows-sandbox-service/src/ipc.rs | codex_windows_service_runtime_contract |
| 310 | provisioning ipc wake retry until stopped | windows-sandbox-service/src/ipc.rs | codex_windows_service_runtime_contract |
| 311 | provisioning pipe security descriptor sddl | windows-sandbox-service/src/ipc.rs | codex_windows_service_runtime_contract |
| 312 | provisioning request frame size idle timeout validation | windows-sandbox-service/src/ipc.rs | codex_windows_service_runtime_contract |
| 313 | provisioning response error truncation 512 bytes | windows-sandbox-service/src/ipc.rs | codex_windows_service_runtime_contract |
| 314 | policy rejection diagnostic stage detail redaction | windows-sandbox-service/src/ipc.rs | codex_windows_service_runtime_contract |
| 315 | windows token prepare three branches session store | sandboxing/src/windows.rs | codex_windows_service_runtime_contract |
| 316 | windows overrides unelevated deny read refusal wording | sandboxing/src/windows.rs | codex_windows_service_runtime_contract |
| 317 | managed proxy routing dedicated versus shared ingress | sandboxing/src/windows.rs | codex_windows_service_runtime_contract |
| 318 | spawn process windows arm order and tty finish | sandboxing/src/spawn.rs | codex_windows_service_runtime_contract |
| 319 | filename naming scan resident semantic names | occx/lib/sandbox/COVERAGE.md | codex_windows_stable_ingress_goldens |

## Round 24 (2026-12-23, transcription only, 12h hard rule)
No network/login/dialogue testing, no debugging, no platform
real-run, no dune build this round (parent directive), no
differential check executed (registry extension below is
registration only, verdict not-run). Net +2,507 lines .ml in
this directory (2 new modules 1,290 + 1,209, selftest checks
+8; dune modules +2); STUB mentions in sandbox .ml remain 0.
Only occx/lib/sandbox/ touched; no git commit/push. New files
are each <= 2000 lines. Filename naming scan re-checked
(entries 339/359): 58 sandbox module filenames, all true
semantic class/module names, no round/serial/index or
non-semantic suffix.

- codex_aws_sigv4_signing.ml (new): the registered AWS SigV4
  executor body -- network-proxy/src/aws_sigv4.rs (656):
  ProxySecretSource validate/resolve (env name shape, absolute
  file path, empty/64KiB bound), AwsSigV4Config validate order
  (placeholder/region/service/port/body-limit/sources) +
  compile resolve order + provider name, signer Debug
  non-exhaustive shape, authorization_keys (both AWS4
  algorithms), unsupported_signing_headers (framing/eventstream/
  trailer/aws-chunked/STREAMING-), preserve_signing_headers
  Connection hop rule, guest placeholder overlap validation,
  snapshot_env_keys gate, mask_local_aws_env selection/
  ambiguity/token arms + mask_local_aws_text, plan validation
  order (presigned query, preserved keys, selection-or-None,
  field set, signature/date/scope, signed-header list,
  payload-hash/aoss), sign preparation order (HTTPS origin,
  unsigned vs buffered body + 30s/16MiB bounds, connection
  headers, cookie join, S3-family settings, payload-hash
  header, sensitive instruction headers, body-budget retain),
  plus the aws-sigv4 crate canonical request / string-to-sign /
  HMAC signing-key derivation under those settings and
  aws_sigv4_tests.rs (370) goldens (6 tests, IAM vector,
  payload hash). Reuse: Codex_linux_helper_mounts.sha256_hex,
  Codex_network_proxy_request_policy framing predicates +
  header shape; ococ has no AWS signing equivalent. Verbatim
  copy: error wordings, bounds, header/env names, dummy
  placeholder constants, test vectors; no real credential
  value (resolvers injected).
- codex_shell_snapshot_literals.ml (new): the registered
  shell_snapshot_literals decoder body --
  shell-command/src/shell_snapshot_literals.rs (715): Quoting
  deferred modes, bash-backed-sh header promotion, snapshot +
  LegacyBash passes, rcquotes flip tracking, backtick
  escape-layer removal + deferred reparse, heredoc quoted/
  strip-tabs segment decoding across expansions, declaration
  resolution through noglob/time/builtin/command, alias and
  bash array-initializer reparse with dynamic-placeholder
  splice, zsh continuation-gap joining, adjacent static-piece
  joining, literal_word_bytes dispatch, decode_ansi_c_bytes
  (zsh control/meta modifiers, bash \c and extended UTF-8,
  legacy-bash unicode retention). try_parse_shell tree-sitter
  binding is the injected CST seam. Reuse:
  Codex_seccomp_domain_policy.shlex_split_exact,
  Codex_shell_snapshot header shape; ococ has no literal
  decoder. Verbatim copy: escape tables, placeholder spelling,
  prefix sets, fail-closed arms.
- codex_sandbox_selftest.ml: pure round-24 checks appended
  (not compiled or run this round).
- dune: codex_aws_sigv4_signing + codex_shell_snapshot_literals
  added to codex_sandbox modules.

Remaining registered wiring (not sandbox transcription):
executing the differential registry (1-359) post-hard-rule
(Linux probes; seatbelt OCCX-057 and windows/MXC OCCX-058 on
platform), integrator sync of out-of-directory renamed-module
references, bin/main + `codex sandbox` CLI wiring
(integrator), credential-broker live table / regex engine /
MITM executor bodies (network-proxy track, OCCX-054/067),
tree-sitter grammar binding behind the CST seam above,
apply-patch/file-system crates (tools track, not sandbox).

## Differential-loop scan registry extension (round 24)
Entries 320-359 extend the registry (1-319). Registration
only, verdict not-run; entries 339/359 are the resident
filename-naming scan, re-checked every round. Executable
copies: codex_aws_sigv4_signing.differential_surfaces_aws_sigv4
(320-339), codex_shell_snapshot_literals
.differential_surfaces_snapshot_literals (340-359).

| # | surface | upstream | occx module |
|---|---|---|---|
| 320 | proxy secret source validate env file shapes | network-proxy/src/aws_sigv4.rs | codex_aws_sigv4_signing |
| 321 | proxy secret resolve empty 64kib bound | network-proxy/src/aws_sigv4.rs | codex_aws_sigv4_signing |
| 322 | aws config validate placeholder region service order | network-proxy/src/aws_sigv4.rs | codex_aws_sigv4_signing |
| 323 | aws config compile resolve order provider name | network-proxy/src/aws_sigv4.rs | codex_aws_sigv4_signing |
| 324 | authorization keys algorithms credential scope | network-proxy/src/aws_sigv4.rs | codex_aws_sigv4_signing |
| 325 | unsupported signing headers streaming trailer chunked | network-proxy/src/aws_sigv4.rs | codex_aws_sigv4_signing |
| 326 | preserve signing headers connection hop removal | network-proxy/src/aws_sigv4.rs | codex_aws_sigv4_signing |
| 327 | guest placeholders overlap real credential refusal | network-proxy/src/aws_sigv4.rs | codex_aws_sigv4_signing |
| 328 | snapshot env keys dummy secret ca bundle gate | network-proxy/src/aws_sigv4.rs | codex_aws_sigv4_signing |
| 329 | mask local aws env selection ambiguity token arms | network-proxy/src/aws_sigv4.rs | codex_aws_sigv4_signing |
| 330 | mask local aws text placeholder dummy replacement | network-proxy/src/aws_sigv4.rs | codex_aws_sigv4_signing |
| 331 | plan presigned credential query refusal | network-proxy/src/aws_sigv4.rs | codex_aws_sigv4_signing |
| 332 | plan authorization fields signature date scope | network-proxy/src/aws_sigv4.rs | codex_aws_sigv4_signing |
| 333 | plan signed header list sorted host date token | network-proxy/src/aws_sigv4.rs | codex_aws_sigv4_signing |
| 334 | plan payload hash ambiguity aoss unsigned refusal | network-proxy/src/aws_sigv4.rs | codex_aws_sigv4_signing |
| 335 | canonical request query sort s3 encoded path | network-proxy/src/aws_sigv4_tests.rs | codex_aws_sigv4_signing |
| 336 | iam published signature vector authorization | network-proxy/src/aws_sigv4_tests.rs | codex_aws_sigv4_signing |
| 337 | sign payload hash cookie join sensitive headers | network-proxy/src/aws_sigv4_tests.rs | codex_aws_sigv4_signing |
| 338 | sign transport port streaming body overflow rejects | network-proxy/src/aws_sigv4_tests.rs | codex_aws_sigv4_signing |
| 339 | filename naming scan resident semantic names | occx/lib/sandbox/COVERAGE.md | codex_aws_sigv4_signing |
| 340 | quoting deferred modes bash sh zsh selection | shell-command/src/shell_snapshot_literals.rs | codex_shell_snapshot_literals |
| 341 | bash backed sh header promotion literal words | shell-command/src/shell_snapshot_literals.rs | codex_shell_snapshot_literals |
| 342 | rcquotes setopt unsetopt quoting flip order | shell-command/src/shell_snapshot_literals.rs | codex_shell_snapshot_literals |
| 343 | backtick escape layer removal double quote context | shell-command/src/shell_snapshot_literals.rs | codex_shell_snapshot_literals |
| 344 | heredoc quoted delimiter static segment decode | shell-command/src/shell_snapshot_literals.rs | codex_shell_snapshot_literals |
| 345 | heredoc strip tabs expansion boundary segments | shell-command/src/shell_snapshot_literals.rs | codex_shell_snapshot_literals |
| 346 | declaration name noglob time builtin command prefixes | shell-command/src/shell_snapshot_literals.rs | codex_shell_snapshot_literals |
| 347 | alias body deferred reparse checked once per mode | shell-command/src/shell_snapshot_literals.rs | codex_shell_snapshot_literals |
| 348 | bash array initializer placeholder splice reparse | shell-command/src/shell_snapshot_literals.rs | codex_shell_snapshot_literals |
| 349 | zsh continuation gap command word joining | shell-command/src/shell_snapshot_literals.rs | codex_shell_snapshot_literals |
| 350 | adjacent static pieces never join across expansion | shell-command/src/shell_snapshot_literals.rs | codex_shell_snapshot_literals |
| 351 | literal word bytes node kind dispatch shlex single | shell-command/src/shell_snapshot_literals.rs | codex_shell_snapshot_literals |
| 352 | rcquotes adjacent raw strings apostrophe splice | shell-command/src/shell_snapshot_literals.rs | codex_shell_snapshot_literals |
| 353 | zsh dollar string literal prefix retention | shell-command/src/shell_snapshot_literals.rs | codex_shell_snapshot_literals |
| 354 | ansi c escape table control meta modifiers | shell-command/src/shell_snapshot_literals.rs | codex_shell_snapshot_literals |
| 355 | ansi c octal hex unicode digit bounds | shell-command/src/shell_snapshot_literals.rs | codex_shell_snapshot_literals |
| 356 | bash extended utf8 surrogate five six byte emission | shell-command/src/shell_snapshot_literals.rs | codex_shell_snapshot_literals |
| 357 | legacy bash unicode escape literal retention | shell-command/src/shell_snapshot_literals.rs | codex_shell_snapshot_literals |
| 358 | zsh trailing backslash ansi c refusal | shell-command/src/shell_snapshot_literals.rs | codex_shell_snapshot_literals |
| 359 | filename naming scan resident semantic names | occx/lib/sandbox/COVERAGE.md | codex_shell_snapshot_literals |

## Round 25 (2026-12-23, transcription only, 12h hard rule)
No network/login/dialogue testing, no debugging, no platform
real-run, no dune build this round (parent directive), no
differential check executed (registry extension below is
registration only, verdict not-run). Census of the round-24
remaining list: credential-broker live table / regex engine /
MITM executor bodies and the tree-sitter grammar binding were
the semantic-not-yet-transcribed items; integrator wiring,
platform goldens (seatbelt OCCX-057, windows/MXC OCCX-058) and
apply-patch/file-system crates are wiring/platform-golden/
tools-track, not sandbox semantics. Net +2,841 lines .ml in
this directory (3 new modules 1,784 + 587 + 455, selftest
checks +15; dune modules +3); STUB mentions in sandbox .ml
remain 0. Only occx/lib/sandbox/ touched; no git commit/push.
New files are each <= 2000 lines. Filename naming scan
re-checked (entries 374/389/399): 61 sandbox module filenames,
all true semantic class/module names, no round/serial/index
or non-semantic suffix.

- codex_credential_broker_live_table.ml (new): the registered
  credential-broker live table + regex engine --
  credential_broker.rs live state (configure revision/clear/
  retain arms, register dedup + dummy-collision refusal,
  owners/aliases, observe_host_binding history, virtualize_env
  ACTIVE marker + dummy replacement + sorted/deduped brokered
  marker JSON incl. "@alias:" pairs, restore_child_env alias
  retention, safe_redaction_marker fail-closed empty arm,
  is_dummy_value), registry.rs select_credentials (normalized
  destination host, translated-match dedup, ambiguous-header
  drop with Basic-merge exception) + value_match_ranges,
  matching.rs known-span masking, environment.rs marker
  derivation; configured.rs compile validation order + verbatim
  wordings, candidates bounds, credential_matches longest-match
  discovery + complete-token gate, known-value context ranges,
  check_context_matches budget charging, header translation,
  preserves_usable_auth_methods, dummy selection; and the
  regex/regex-syntax/regex-automata/rand_regex engine those
  consult (HIR-shaped parser: classes/POSIX/perl classes,
  escapes, flags, groups, quantifier bounds, look-around
  refusal; prepare_credential_pattern Discovery/AsciiDummy/
  UnicodeDummy transforms; leftmost search, anchored longest
  PikeVM-All match, full match; bounded dummy generation with
  injected randomness, capacity bound). Reuse:
  Codex_domain_matcher.normalize_host, provider shapes from
  Codex_credential_broker_policy; ococ has no broker/regex
  equivalent. Verbatim copy: env keys, bounds, wordings; no
  secret value.
- codex_mitm_forwarding_engine.ml (new): the registered MITM
  executor body -- mitm.rs MitmState (inspect off, 4096,
  32 review slots, 10s handshake deadline, debug shape),
  mitm_stream extension extraction order + upstream selection
  (review never rerouted) + dial-policy precedence,
  handle_mitm_request hop-by-hop host/authorization marking +
  error mapping (policy block vs 502 "mitm upstream error"),
  evaluate_mitm_policy order (http destination, CONNECT,
  host mismatch, host-blocked recheck, hook + placeholder
  gate, Limited method clamp + opaque upgrade) with blocked
  records/log lines verbatim, placeholders_match JWT and
  placeholder arms, credential_destination OPTIONS-* rule,
  forward_request step order with deny-on-failure arms,
  apply_request_credentials broker/strip/inject order,
  PendingJwt install re-evaluation, InspectStream poll/log-
  once semantics, authority/path/host shapes; certs.rs
  managed-CA constants, external-CA bound + error wordings,
  artifact content-hash naming, prune-active-only decision,
  DER item length, PEM rendering. Reuse: normalize_host,
  Codex_linux_helper_mounts.sha256_hex; ococ has no MITM/CA
  equivalent.
- codex_tree_sitter_cst_binding.ml (new): the registered
  tree-sitter grammar binding contract -- Parser lifecycle
  (set_language panic/error wordings, parse with old_tree
  always None), Node projection (kind/named/byte range/
  children/fields/missing, utf8_text boundary rule, has_error
  ERROR/missing subtree scan, preorder cursor order), bash.rs
  consumers over the CST (word-only sequence allowlists +
  command start-byte re-sort, literal commands with dynamic
  omission), powershell_tree_sitter.rs consumer (unicode-alias
  refusal, --flag=value one-byte masking, #requires comment
  gate, allowed-kind allowlist + first-unrecognized wording,
  iterative command collection, source coverage, using/empty
  refusals, lower order + verbatim reasons). Grammar enters
  as the injected parse function. Reuse: allowlists/literal
  rules from Codex_shell_lowering, CST shape from
  Codex_shell_snapshot_literals; ococ has no tree-sitter
  binding.
- codex_sandbox_selftest.ml: pure round-25 checks appended
  (not compiled or run this round).
- dune: codex_credential_broker_live_table +
  codex_mitm_forwarding_engine + codex_tree_sitter_cst_binding
  added to codex_sandbox modules.

Remaining registered wiring (not sandbox transcription):
executing the differential registry (1-399) post-hard-rule
(Linux probes; seatbelt OCCX-057 and windows/MXC OCCX-058 on
platform), integrator sync of out-of-directory renamed-module
references, bin/main + `codex sandbox` CLI wiring
(integrator), C grammar compile + parser.c table extraction
behind the binding seam above (tools track owns grammar
modules), TLS/CA issuance + listener host execution behind
the MITM engine decisions, apply-patch/file-system crates
(tools track, not sandbox). Semantic long tail for this
track: cleared -- every round-24 semantic item now has an
executable transcription; what remains is host/platform
execution and differential verification, both deferred by
the standing order (copy everything first, then loop).

## Differential-loop scan registry extension (round 25)
Entries 360-399 extend the registry (1-359). Registration
only, verdict not-run; entries 374/389/399 are the resident
filename-naming scan, re-checked every round. Executable
copies: codex_credential_broker_live_table
.differential_surfaces_credential_broker_live (360-374),
codex_mitm_forwarding_engine
.differential_surfaces_mitm_forwarding (375-389),
codex_tree_sitter_cst_binding
.differential_surfaces_tree_sitter_binding (390-399).

| # | surface | upstream | occx module |
|---|---|---|---|
| 360 | regex parse classes escapes flags quantifier bounds | network-proxy/src/credential_broker/configured.rs | codex_credential_broker_live_table |
| 361 | regex leftmost search greedy lazy alternation order | network-proxy/src/credential_broker/configured.rs | codex_credential_broker_live_table |
| 362 | regex anchored longest match pikevm all kind | network-proxy/src/credential_broker/configured.rs | codex_credential_broker_live_table |
| 363 | prepare pattern discovery greedy anchor look stripping | network-proxy/src/credential_broker/configured.rs | codex_credential_broker_live_table |
| 364 | prepare pattern ascii dummy class intersect literal fail | network-proxy/src/credential_broker/configured.rs | codex_credential_broker_live_table |
| 365 | configured provider compile validation order wordings | network-proxy/src/credential_broker/configured.rs | codex_credential_broker_live_table |
| 366 | dummy candidates attempts length nul full match filter | network-proxy/src/credential_broker/configured.rs | codex_credential_broker_live_table |
| 367 | credential matches distinctive prefix complete token gate | network-proxy/src/credential_broker/configured.rs | codex_credential_broker_live_table |
| 368 | known value match ranges context byte boundaries | network-proxy/src/credential_broker/configured.rs | codex_credential_broker_live_table |
| 369 | check context matches budget charge before examine | network-proxy/src/credential_broker/configured.rs | codex_credential_broker_live_table |
| 370 | broker configure revision clear retain provider arms | network-proxy/src/credential_broker.rs | codex_credential_broker_live_table |
| 371 | virtualize env active marker dummy replacement alias pairs | network-proxy/src/credential_broker/environment.rs | codex_credential_broker_live_table |
| 372 | restore child env alias dummy retention | network-proxy/src/credential_broker.rs | codex_credential_broker_live_table |
| 373 | select credentials ambiguous header drop basic merge | network-proxy/src/credential_broker/registry.rs | codex_credential_broker_live_table |
| 374 | filename naming scan resident semantic names | occx/lib/sandbox/COVERAGE.md | codex_credential_broker_live_table |
| 375 | mitm stream extension extraction upstream selection | network-proxy/src/mitm.rs | codex_mitm_forwarding_engine |
| 376 | review handshake semaphore slot deadline cert order | network-proxy/src/mitm.rs | codex_mitm_forwarding_engine |
| 377 | evaluate policy http destination connect host mismatch | network-proxy/src/mitm.rs | codex_mitm_forwarding_engine |
| 378 | evaluate policy host blocked recheck hook placeholder gate | network-proxy/src/mitm.rs | codex_mitm_forwarding_engine |
| 379 | method clamp limited opaque upgrade blocked record | network-proxy/src/mitm.rs | codex_mitm_forwarding_engine |
| 380 | placeholders match jwt origin host single header | network-proxy/src/mitm.rs | codex_mitm_forwarding_engine |
| 381 | credential destination options star authority rewrite | network-proxy/src/mitm.rs | codex_mitm_forwarding_engine |
| 382 | forward request step order jwt sigv4 substitution deny | network-proxy/src/mitm.rs | codex_mitm_forwarding_engine |
| 383 | apply credentials broker strip inject order | network-proxy/src/mitm.rs | codex_mitm_forwarding_engine |
| 384 | pending jwt install reevaluation grant header current | network-proxy/src/mitm.rs | codex_mitm_forwarding_engine |
| 385 | hop by hop connection host authorization marking | network-proxy/src/mitm.rs | codex_mitm_forwarding_engine |
| 386 | inspect stream poll len truncated log once | network-proxy/src/mitm.rs | codex_mitm_forwarding_engine |
| 387 | authority header ipv6 default port path log shapes | network-proxy/src/mitm.rs | codex_mitm_forwarding_engine |
| 388 | managed ca artifact naming prune der length external bound | network-proxy/src/certs.rs | codex_mitm_forwarding_engine |
| 389 | filename naming scan resident semantic names | occx/lib/sandbox/COVERAGE.md | codex_mitm_forwarding_engine |
| 390 | parser lifecycle set language parse no old tree | shell-command/src/bash.rs | codex_tree_sitter_cst_binding |
| 391 | node named children fields byte range utf8 text | shell-command/src/bash.rs | codex_tree_sitter_cst_binding |
| 392 | has error missing node fail closed subtree scan | shell-command/src/bash.rs | codex_tree_sitter_cst_binding |
| 393 | bash word only sequence allowlists command sort order | shell-command/src/bash.rs | codex_tree_sitter_cst_binding |
| 394 | bash literal commands dynamic word omission | shell-command/src/bash.rs | codex_tree_sitter_cst_binding |
| 395 | powershell unicode alias refusal requires directive | shell-command/src/command_safety/powershell_tree_sitter.rs | codex_tree_sitter_cst_binding |
| 396 | powershell allowed named kinds first unrecognized | shell-command/src/command_safety/powershell_tree_sitter.rs | codex_tree_sitter_cst_binding |
| 397 | powershell inline double dash equals masking ranges | shell-command/src/command_safety/powershell_tree_sitter.rs | codex_tree_sitter_cst_binding |
| 398 | powershell source coverage using empty word refusals | shell-command/src/command_safety/powershell_tree_sitter.rs | codex_tree_sitter_cst_binding |
| 399 | filename naming scan resident semantic names | occx/lib/sandbox/COVERAGE.md | codex_tree_sitter_cst_binding |

## Round 26 (2026-12-23, transcription/census only)
No network/login/dialogue testing, no debugging, no platform
real-run, no dune build this round (parent directive), no
differential check executed (registry extension below is
registration only, verdict not-run). Census recheck against
upstream 52baeae over linux-sandbox (57 files/19,793 lines),
sandboxing (38/14,739), execpolicy (9/2,261), execpolicy-rules
(6/1,090), network-proxy (88/42,272), windows-sandbox-rs
(125/31,209), windows-sandbox-service (36/6,700), mxc-sandbox
(8/2,478), bwrap (2/151): 369 files / 120,693 lines, every file
classified exactly once -- semantic-transcribed 95,
platform-golden 108, integrator-wiring 14, live-host 22,
test-golden-not-run 130. Function census (non-test fn names,
exact-name presence in sandbox .ml): linux-sandbox 230 fns/22
misses, sandboxing 157/23, execpolicy 37/8, execpolicy-rules
53/4, network-proxy 588/250, windows-sandbox-rs 522/271,
windows-sandbox-service 94/9, mxc-sandbox 30/5, bwrap 3/2;
exact-name miss is not untranscribed (renamed semantic
transcription, trait/host method, or effect plan; file class
above is the remaining class). Residual exact-name pure
functions from the miss set are transcribed this round (list
in codex_sandbox_surface_census.residual_functions_transcribed).
Net +2,058 lines .ml in this directory (3 new modules 561 +
825 + 660, selftest checks +3; dune modules +3); STUB mentions
in sandbox .ml remain 0. Only occx/lib/sandbox/ touched; no
git commit/push. New files are each <= 2000 lines. Filename
naming scan re-checked (entries 414/429/439): 64 sandbox .ml
filenames, all true semantic class/module names, no
round/serial/index or non-semantic suffix.

- codex_sandbox_surface_census.ml (new): the full 369-file
  census table with upstream line counts and primary class
  (semantic-transcribed / platform-golden / integrator-wiring
  / live-host / test-golden-not-run), per-crate file/line/fn/
  exact-name-miss summaries, uniqueness and class-count
  reconciliation, residual-function list. Zeroing state: no
  unclassified file; remaining classes are platform goldens
  (OCCX-057/058), integrator wiring (bin/main, build, CLI),
  live host execution (listeners/TUN/spawn), and not-run test
  goldens -- no semantic-transcription residue in scope.
- codex_proxy_config_dial_policy.ml (new): residual network-
  proxy pure semantics -- config.rs defaults, credential-
  broker enable/disable MITM restore, ambiguous Windows
  credential environment, domain/unix-socket entry algebra,
  apply_saved_domain_rules malformed-batch rule, trusted
  broker host, NetworkMode.allows_method, clamp_bind_addrs
  with verbatim warnings, parse_host_port/fallback,
  resolve_addr/runtime, managed_proxy_ports, socket_path
  absolute validation; connect_policy.rs DialPolicy target
  matching (root-dot, SOCKS literal), BLOCKED/DIALED attempt
  bits and denied outcome; responses.rs/reasons.rs blocked
  header/message/response shapes. Reuse:
  Codex_domain_matcher.normalize_host + pattern-set compiler;
  ococ has no proxy-config equivalent. Verbatim copy:
  defaults, warnings, reason strings, error wordings.
- codex_windows_setup_diagnostics.ml (new): residual windows/
  sandboxing/execpolicy pure semantics -- setup_error.rs
  report path/clear/write/read contexts, username-segment
  redaction, metric-tag sanitization; logging.rs preview,
  daily log path, setup-log slot release, append target,
  START/SUCCESS/FAILURE/DEBUG/note lines; env.rs prepend_path,
  PATHEXT reorder, denybin plan, no-network env table;
  path_normalization canonical key; wfp/loopback install
  plan; sandboxing bwrap warning arm (WSL1 proc-version,
  probe verdict, warning selection, verbatim warnings);
  execpolicy sandbox_migration marker/strip/clean decisions.
  Reuse: env-list shape from Codex_spawn_exec, setup-error
  taxonomy from Codex_platform_exec; ococ has no windows
  sandbox equivalent. Verbatim copy: paths, wordings, bounds,
  env keys/values, stub bytes.
- codex_sandbox_selftest.ml: pure round-26 checks appended
  (not compiled or run this round).
- dune: codex_sandbox_surface_census +
  codex_proxy_config_dial_policy +
  codex_windows_setup_diagnostics added to codex_sandbox
  modules.

Remaining registered wiring (not sandbox transcription):
executing the differential registry (1-439) post-hard-rule
(Linux probes; seatbelt OCCX-057 and windows/MXC OCCX-058 on
platform), integrator sync of out-of-directory renamed-module
references, bin/main + `codex sandbox` CLI wiring
(integrator), live host execution behind the transcribed
decisions (proxy listeners/TLS, TUN, spawn/PTY, SCM/WFP/ACL),
apply-patch/file-system crates (tools track, not sandbox).
Semantic long tail for this track: cleared and census-zeroed
-- every in-scope upstream file is classified, and the
residual exact-name pure functions are transcribed; what
remains is platform/integrator/live execution and differential
verification, deferred by the standing order.

## Differential-loop scan registry extension (round 26)
Entries 400-439 extend the registry (1-399). Registration
only, verdict not-run; entries 414/429/439 are the resident
filename-naming scan, re-checked every round. Executable
copies: codex_sandbox_surface_census
.differential_surfaces_census (400-414),
codex_proxy_config_dial_policy
.differential_surfaces_proxy_config (415-429),
codex_windows_setup_diagnostics
.differential_surfaces_windows_diagnostics (430-439).

| # | surface | upstream | occx module |
|---|---|---|---|
| 400 | linux sandbox file census classification zeroing | linux-sandbox/src/linux_run_main.rs | codex_sandbox_surface_census |
| 401 | sandboxing file census classification zeroing | sandboxing/src/manager.rs | codex_sandbox_surface_census |
| 402 | execpolicy file census classification zeroing | execpolicy/src/parser.rs | codex_sandbox_surface_census |
| 403 | execpolicy rules census classification zeroing | execpolicy-rules/src/policy.rs | codex_sandbox_surface_census |
| 404 | network proxy file census classification zeroing | network-proxy/src/proxy.rs | codex_sandbox_surface_census |
| 405 | windows sandbox rs census platform golden class | windows-sandbox-rs/src/setup.rs | codex_sandbox_surface_census |
| 406 | windows sandbox service census platform class | windows-sandbox-service/src/service.rs | codex_sandbox_surface_census |
| 407 | mxc sandbox census platform golden class | mxc-sandbox/src/policy.rs | codex_sandbox_surface_census |
| 408 | bwrap crate census integrator wiring class | bwrap/src/main.rs | codex_sandbox_surface_census |
| 409 | function census exact name miss residual list | occx/lib/sandbox/COVERAGE.md | codex_sandbox_surface_census |
| 410 | semantic transcribed class count reconciliation | occx/lib/sandbox/COVERAGE.md | codex_sandbox_surface_census |
| 411 | platform golden integrator live class counts | occx/lib/sandbox/COVERAGE.md | codex_sandbox_surface_census |
| 412 | test golden not run class count reconciliation | occx/lib/sandbox/COVERAGE.md | codex_sandbox_surface_census |
| 413 | census paths unique line totals match crates | occx/lib/sandbox/COVERAGE.md | codex_sandbox_surface_census |
| 414 | filename naming scan resident semantic names | occx/lib/sandbox/COVERAGE.md | codex_sandbox_surface_census |
| 415 | proxy config defaults broker mitm toggle restore | network-proxy/src/config.rs | codex_proxy_config_dial_policy |
| 416 | ambiguous windows credential environment disable | network-proxy/src/config.rs | codex_proxy_config_dial_policy |
| 417 | domain entries allow deny empty none shape | network-proxy/src/config.rs | codex_proxy_config_dial_policy |
| 418 | set domain entries preserve opposite permission | network-proxy/src/config.rs | codex_proxy_config_dial_policy |
| 419 | apply saved domain rules malformed grant denial | network-proxy/src/config.rs | codex_proxy_config_dial_policy |
| 420 | trusted credential broker host https no userinfo | network-proxy/src/config.rs | codex_proxy_config_dial_policy |
| 421 | clamp bind addrs unix socket loopback warnings | network-proxy/src/config.rs | codex_proxy_config_dial_policy |
| 422 | parse host port scheme userinfo ipv6 fallback | network-proxy/src/config.rs | codex_proxy_config_dial_policy |
| 423 | resolve runtime managed proxy ports fixed nonzero | network-proxy/src/config.rs | codex_proxy_config_dial_policy |
| 424 | unix socket allowlist absolute path validation | network-proxy/src/socket_path.rs | codex_proxy_config_dial_policy |
| 425 | dial policy target root dot socks literal match | network-proxy/src/connect_policy.rs | codex_proxy_config_dial_policy |
| 426 | dial attempt blocked dialed bits denied outcome | network-proxy/src/connect_policy.rs | codex_proxy_config_dial_policy |
| 427 | blocked header value message reason table | network-proxy/src/responses.rs | codex_proxy_config_dial_policy |
| 428 | text json blocked response shapes status headers | network-proxy/src/responses.rs | codex_proxy_config_dial_policy |
| 429 | filename naming scan resident semantic names | occx/lib/sandbox/COVERAGE.md | codex_proxy_config_dial_policy |
| 430 | setup error report path clear write read contexts | windows-sandbox-rs/src/setup_error.rs | codex_windows_setup_diagnostics |
| 431 | redact username segments separators case rule | windows-sandbox-rs/src/setup_error.rs | codex_windows_setup_diagnostics |
| 432 | sanitize metric tag unspecified 256 cap | windows-sandbox-rs/src/setup_error.rs | codex_windows_setup_diagnostics |
| 433 | sandbox log preview daily path note formats | windows-sandbox-rs/src/logging.rs | codex_windows_setup_diagnostics |
| 434 | setup log slot release no pathname fallback | windows-sandbox-rs/src/logging.rs | codex_windows_setup_diagnostics |
| 435 | no network env table denybin pathext reorder | windows-sandbox-rs/src/env.rs | codex_windows_setup_diagnostics |
| 436 | wfp loopback install plan ranges provider none | windows-sandbox-rs/src/wfp/loopback.rs | codex_windows_setup_diagnostics |
| 437 | bwrap warning wsl1 probe failure markers | sandboxing/src/bwrap.rs | codex_windows_setup_diagnostics |
| 438 | execpolicy migration marker strip banned allow | execpolicy/src/sandbox_migration.rs | codex_windows_setup_diagnostics |
| 439 | filename naming scan resident semantic names | occx/lib/sandbox/COVERAGE.md | codex_windows_setup_diagnostics |

## Differential fix round 1 (2026-12-24, T6 sandbox line)
Head 3a69fcec; only occx/lib/sandbox/ touched. Verdicts:
true-diff 40 -> 2, consistent 249 -> 279, blocked-live
25 -> 33, blocked-platform 122, drift 3 (VERDICT.md detail).

- codex_linux_sandbox.ml: inner helper identity fixed.
  apply_inner_command_argv0_for_launcher (bwrap >= 0.9:
  --argv0 codex-linux-sandbox spliced before the command
  separator; older bwrap: inner command rewritten to the
  current argv0 alias path), bwrap_supports_argv0 capability
  probe (bundled always true), pin_inner_exe_if_visible
  (/proc/self/fd/<fd> + --inner-exe-fd splice via
  Codex_linux_helper_mounts.inner_exe_pin_args when pinning was
  requested and proc is fresh/inherited), wired into
  run_outer_stage and run_sandboxed's helper path; unwrapped
  plans exec the helper under the alias argv0. Inner stage
  order restored to statm -> fd-mount verify -> capability
  emptiness (CapEff/CapPrm from /proc/self/status, panic 101
  verbatim) -> proxy/seccomp. Panic rendering is the Rust
  shape (thread 'main' (tid) panicked at <52baeae location>
  + RUST_BACKTRACE note) with per-site locations. Real-run
  verified with a driver linking the sandbox library through
  a codex-linux-sandbox alias symlink: workspace-write
  write-ok/.git+/etc read-only/NoNewPrivs=1/Seccomp=2/
  AF_INET EPERM/exit 7, read-only denied, pin flag path,
  caps + missing-profile panic shape vs oracle (line drift).
- codex_execpolicy_check_command.ml (new, 265 lines):
  execpolicycheck.rs body -- load_policies (one parser, anyhow
  context wording), format_matches_json (matchedRules +
  max decision, compact/pretty serde shapes), clap arg parse
  (-r/--rules repeatable, --pretty, --resolve-host-executables,
  trailing command), run : string list -> int. JSON verified
  byte-identical to oracle (allow/forbidden+pretty/no-match).
- codex_debug_sandbox_command.ml (new, 99 lines):
  debug_sandbox.rs linux arm body -- linux_helper_argv
  (prepare_linux argv + codex-linux-sandbox argv0),
  run_command_under_linux_sandbox (fork/exec/wait, 128+signal),
  seatbelt/windows off-platform refusal wording.
- codex_tree_sitter_cst_binding.ml: compiled grammars
  bash_grammar_parse / powershell_grammar_parse (recursive
  descent CST projection for the consumer subset; dynamic
  constructs produce upstream kinds the allowlists reject,
  out-of-subset syntax produces ERROR fail-closed) +
  try_parse_shell_default / lower_with_tree_sitter_default.
  Residuals registered in VERDICT.md (compound keywords ERROR,
  PowerShell unary as parameter, error-recovery tree shapes).
- codex_sandbox_selftest.ml: 11 checks appended (argv0 splice/
  fallback, caps parse, execpolicy JSON/arg parse, debug argv,
  bash word-only/literal/ERROR, PowerShell allowlist/variable);
  all pass. 4 pre-existing FAILs remain (proc failure matcher,
  round17/19/20 goldens; untouched modules, registered N1).
- dune: two new modules added. Build: dune build
  occx/lib/sandbox/codex_sandbox.cma + selftest exe pass
  (TMPDIR under ~/.cache); main.exe sanity see report.

Root/cli wiring list (integrator, not done here):
1. bin/main first line: Codex_sandbox.Codex_linux_sandbox
   .dispatch_arg0 () before CLI parsing/dotenv/threads
   (alias + inner-exe-fd dispatch; never returns for helper).
2. Spawning sandboxed commands: helper exe = codex binary,
   argv0 codex-linux-sandbox (prepare_linux already builds
   both; Codex_debug_sandbox_command.linux_helper_argv is
   the ready pair), or run_sandboxed ~helper_program:<exe>.
   Arg0 PATH alias creation (arg0 janitor) stays root/cli;
   without --argv0-capable bwrap the fallback needs the alias
   path as argv0.
3. `codex execpolicy check ...` dispatch:
   exit (Codex_sandbox.Codex_execpolicy_check_command.run
   args_after_check); cli line splices its global flags
   (-c/--enable/--disable) out before the call and owns the
   long --help text.
4. `codex sandbox ...` dispatch: resolve config/profile in
   cli/core, then Codex_sandbox.Codex_debug_sandbox_command
   .run_command_under_linux_sandbox { sandbox_exe = Some
   <codex exe>; sandbox_policy_cwd; command_cwd;
   permission_profile_json; transparent_tcp;
   use_legacy_landlock; managed_network_json;
   expected_cwd_identity; inherit_pid_namespace; command }
   and exit with its code; seatbelt/windows arms call the
   refusal entries on Linux.
5. Dangerous-command / shell-lowering callers that inject a
   grammar: pass Codex_sandbox.Codex_tree_sitter_cst_binding
   .bash_grammar_parse / .powershell_grammar_parse (or the
   *_default entries) instead of an absent grammar.

## Differential fix round 2 (2026-12-24, T6 sandbox line)
Head 353e9336; only occx/lib/sandbox/ touched. Verdicts:
consistent 279 -> 282, blocked-live 33 -> 29, true-diff
2 -> 3 (108 daemon alias gap newly identified),
blocked-platform 122, drift 3 (VERDICT.md detail).
Selftest 4 FAIL -> 0 (222 checks, all pass).

- codex_managed_proxy_bridge.ml (new, ~560 lines): live
  managed-proxy executor. prepare_host_proxy_route_spec
  (disable dumping, attribution token extract + env removal via
  new unsetenv stub, fail-closed refusals, one socketpair per
  endpoint, route-spec JSON), start_host_proxy_bridges /
  run_host_bridge (supervisor threads, detach stdio with saved
  stderr diagnostics, SCM_RIGHTS listener handoff, ready byte,
  accept EMFILE/ENFILE 100ms retry, 128 connection slots --
  Explicit drops, TransparentTcp waits in accept loop --
  upstream dial + attribution frame before application bytes,
  bidirectional select pump with half-close shutdown), and
  activate_proxy_routes_in_netns (spec parse, claim-once
  CLOEXEC bootstrap descriptors, 30s handoff timeout, loopback
  listener bind with lo-up retry, env rewrite, ALL_PROXY
  socks5/socks5h bridge detection). Residuals: private
  per-thread descriptor table (close_range UNSHARE) not
  reproduced -- OCaml threads share one table, so bridges run
  upstream's documented fallback arm; route-spec serde error
  wording approximated; transparent-TCP relay/TUN drive stays
  registered (socks bridge port is returned for it).
- codex_linux_sandbox.ml: outer stage prepares bridges and
  forks the proxy supervisor (child setpgid + PDEATHSIG via new
  stubs, sandbox bootstrap fds preserved across exec,
  --launcher-statm-fd inserted after the inner program);
  inner stage activates proxy routes before seccomp with
  upstream panic wording/locations. Real-run verified against
  a fake upstream echo on 127.0.0.1:18601: env rewritten to
  the in-netns port, bridge echo, direct host-port connect
  refused, external ENETUNREACH, attribution frame bytes exact
  and token absent from sandbox env, exit 7 passthrough,
  fail-closed panics verbatim; unix-socket allow-all keeps TCP
  isolation.
- codex_bwrap.ml: daemon socket masks live. Every plan
  prepares canonical-/tmp/codex-daemon-<euid> (0700 create,
  owner/mode/symlink validation, verbatim unsafe wording) and
  finish_bind masks any bind exposing it (Tmpfs 0 +
  remount-ro at the projected destination; source at/under
  the daemon directory is fatal verbatim). Real-run: host
  reaches the daemon socket, sandbox with network + tmp write
  grants gets EACCES on list/connect/plant. Residual:
  mountinfo alias discovery (DaemonMasks paths beyond the
  primary spelling) not wired -- bind-mount alias startup
  rejection is verdict 108, now true-diff.
- Selftest N1 fixes: proc-mount failure matcher is the exact
  upstream split_once form in both codex_helper_stage_order
  and live codex_bwrap (upstream positive/negative cases);
  embedded asset bodies lose the spurious leading newline
  (all six byte-identical to upstream, smoketests registry
  bytes 29086 -> 29090); guardian reserved-prefix and
  differential-goldens hold expectations corrected against
  upstream (final-msg-only reserve; 25 linux suite test
  names; metadata ACE test byte).
- codex_execpolicy_check_command.ml:
  evaluate_execpolicy_effect in the cli subcommand-driver
  effect shape (rules as (path, contents) pairs) plus a
  with-options variant threading resolve-host-executables.
- sandbox_stubs.c: unsetenv, kill_on_parent_death
  (PR_SET_PDEATHSIG SIGKILL + getppid race), setpgid_self.
- dune: codex_managed_proxy_bridge added; library links
  threads (bridge/supervisor threads).

Root/cli wiring list (integrator, not done here):
1. execpolicy check effect: replace default_effects
   evaluate_execpolicy stub with
   Codex_sandbox.Codex_execpolicy_check_command
   .evaluate_execpolicy_effect (owner label in the stub says
   tools; the engine is sandbox). Thread the parsed
   --resolve-host-executables flag through the with-options
   variant (cli effect record has no such field yet).
2. `codex sandbox ...` debug dispatch still missing in cli
   driver (only sandbox uninstall); command body is
   Codex_sandbox.Codex_debug_sandbox_command (round 1 list).
3. Managed-network context production (loopback_ports,
   allow_unix_sockets, attribution token env) stays
   network-proxy/core: the helper now consumes it end-to-end
   when --managed-network + proxy env are supplied.
4. main.exe sanity: dune build occx/bin/main.exe passes
   (after a concurrent config-track breakage cleared);
   sandbox selftest 222 checks all pass.

## Differential fix round 3 (2026-12-24, T6 sandbox line)
Head 55f03edb; only occx/lib/sandbox/ touched. Verdicts:
consistent 282 -> 285, true-diff 3 -> 1 (108 daemon alias,
137 execpolicy), blocked-live 29 -> 28 (104 skip probe),
blocked-platform 122, drift 3 (VERDICT.md detail).
Selftest 222 -> 226 checks, all pass.

- codex_daemon_mount_alias.ml (new, 446 lines): daemon_mounts.rs
  live layer. The pure check_mounts walk moved verbatim out of
  codex_linux_helper_mounts (which now re-exports it unchanged)
  so the bwrap planner can call it without a module cycle;
  read_mount_inputs opens the prepared daemon directory and
  reads device/filesystem/mount-id from the descriptor (new
  sandbox_stubs.c fd_mount_identity: fstat major:minor, fstatfs
  fstype for the BTRFS_SUPER_MAGIC check, statx AT_EMPTY_PATH
  MNT_ID; fdinfo mnt_id tried first, upstream order) plus a
  chunked /proc/self/mountinfo snapshot (proc files report
  size 0); inspect_daemon_masks and has_single_mount_path are
  the live entries. Residuals: DaemonMasks previous-inputs
  cache (MountPlanning::Reuse) not threaded, paths recomputed
  per plan with the same result; io error rendering lacks
  Rust's " (os error N)" suffix.
- codex_bwrap.ml: apply_daemon_masks runs inspect on every
  plan (masked_root = WSLG_DISTRO_ROOT when mask_wslg_distro,
  as create_filesystem_plan) and finish_bind iterates the full
  sorted mask set: source at/under any daemon directory
  (primary or alias) is fatal, each exposed directory gets
  Tmpfs 0 + remount-ro at its projected destination. Real-run
  in unshare user+mount namespaces with system bwrap 0.9.0:
  ancestor alias (bind /tmp -> /tmp/build) masks both
  spellings (sandbox EACCES on primary and alias, unrelated
  files reachable); direct alias and nested mounts reject
  plan construction with the upstream unsupported-host-mount
  wording, no command started.
- codex_debug_sandbox_command.ml: run_sandbox_arm (~os
  dispatch, wait_and_exit exit semantics, seatbelt/windows/
  unknown-OS refusal wording verbatim) as the one-line cli
  effect body. Command body real-run via driver
  (dispatch_arg0 + workspace-write profile): hello,
  NoNewPrivs=1, Seccomp=2, workspace write ok, /etc
  read-only, exit 7 passthrough -- matches oracle `codex
  sandbox` behaviour. Verdict 51 stays true-diff: the binary
  still answers `codex sandbox` with the main not-implemented
  stub (cli driver returns Not_cli_owned), wiring is
  integrator-owned.
- 137 execpolicy: root wiring (e68162df) connected
  evaluate_execpolicy_effect; allow/forbidden/no-match/pretty
  JSON, missing-rules anyhow shape and clap required-arg
  errors are byte-identical to oracle 0.164.0-alpha.9
  (stdout/stderr/exit). 104 skip probe: decision table,
  constants and wording verified verbatim against upstream,
  selftest decision checks added, read-only probe real-run
  succeeds.
- Blocked recheck (pass 4): platform 122 all seatbelt/
  windows/MXC surfaces, unchanged. Live 28 rechecked
  individually in VERDICT.md; 105 reaper real-run hits
  upstream's own namespace-proc-unavailable skip on this VM
  (fresh proc mount denied, fallback), 27 needs
  managed-network context production plus the private-fd
  residual, the rest need live endpoints/daemon/model or a
  live executor body that does not exist yet
  (spawn-helper/pidfd/pty decision layer only).

Root/cli wiring list (integrator, not done here):
1. `codex sandbox ...` dispatch (verdict 51, this line's only
   remaining true-diff): cli driver arm for ["codex";"sandbox"]
   (currently Not_cli_owned, main stub answers), resolve
   config/permission profile in cli/core, then
   Codex_sandbox.Codex_debug_sandbox_command.run_sandbox_arm
   ~os cmd with the resolved linux_sandbox_command record
   (sandbox_exe = codex exe); it never returns. Sandbox
   uninstall arm already sequenced in the driver.
2. Managed-network context production (loopback_ports,
   allow_unix_sockets, attribution token env) stays
   network-proxy/core (verdicts 27/105 second probe).
3. main.exe sanity: sandbox library + selftest build in an
   isolated build dir (shared _build locked by concurrent
   tracks); 226 checks pass.

## Differential fix round 4 + pass 5 acceptance (2026-12-24, T6 sandbox line)
Head 721ecc94; only occx/lib/sandbox/ touched. Pass 5 re-scan of
all 439 registered surfaces: consistent 285, version skew 3,
true-diff 1, blocked-live 28, blocked-platform 122 -- unchanged
from pass 4 (no flips, no new registry rows; new findings N7-N9
in VERDICT.md). Selftest 226 -> 228 checks, all pass.

- codex_debug_sandbox_command.ml: supply completed to
  start_command_under_sandbox semantics. linux_sandbox_command
  gains enforcement (Managed/Disabled/External; Disabled and
  External select SandboxBackend::None and spawn directly),
  network_enabled and env (create_env result, [] = inherit).
  child_env sets CODEX_SANDBOX_NETWORK_DISABLED=1 when the
  network policy is disabled (spawn_debug_sandbox_child).
  validate_start transcribes the bail order/wording verbatim:
  --sandbox-state-disable-network on a disabled profile,
  --transparent-tcp requires a managed Linux sandbox, empty
  command ("sandbox command must not be empty"), --transparent-
  tcp requires a managed network proxy. Spawn failures render
  in the parent via a CLOEXEC error pipe as the anyhow io shape
  (Error: Os { code: N, kind: K, message: "..." }, exit 1);
  signal death exits 128+signal (exit_status.rs).
  managed_requirements_include (ManagedRequirementsMode::
  for_profile_invocation) and legacy_readonly_second_pass
  (load_debug_sandbox_config legacy read-only default) are pure
  helpers for the integrator's config resolution.
- Real-run (driver over the sandbox library, read-only
  profile, helper = prebuilt main.exe alias dispatch): hello,
  workspace write denied, CODEX_SANDBOX_NETWORK_DISABLED=1,
  NoNewPrivs=1, Seccomp=2, exit 7 passthrough -- matches oracle
  `codex sandbox` default behaviour. Empty command exits 1 with
  the tree wording (oracle helper panics 101, version skew,
  CONTRACT section 7). Missing inner program panics 101 in the
  helper as oracle (line/suffix residual pre-existing).
- Verdict 51 stays the line's only true-diff: the binary still
  answers `codex sandbox -- echo hello` with the main
  not-implemented stub exit 1; the cli driver has no
  ["codex";"sandbox"] arm (Not_cli_owned). Blocked recheck:
  platform 122 all seatbelt/windows/MXC surfaces, kept honest;
  live 28 composition unchanged (managed proxy/daemon, TUN,
  spawn/approval/exec-server live wiring, crate goldens,
  credential projection, spawn-helper/pidfd/pty decision layer,
  network-proxy/MITM live endpoints; VERDICT.md detail).

Root/cli wiring list (integrator, not done here):
1. `codex sandbox ...` dispatch (verdict 51): add cli driver
   arm ["codex";"sandbox"] (uninstall arm already sequenced;
   root -c/--enable/--disable prepend, --remote rejection,
   strict-config rejection per cli/src/main.rs Sandbox arm),
   resolve config in cli/core (permission profile JSON +
   enforcement + network_enabled, cwd/-C, -P profile with
   managed_requirements_include, legacy read-only second pass
   via legacy_readonly_second_pass, --sandbox-state-json parse
   with "invalid --sandbox-state-json value: {err}" wording and
   readable-root/disable-network profile rewrite, create_env
   shell-environment policy, managed network proxy start +
   managed_network_json, credential-file rules), then call
   Codex_sandbox.Codex_debug_sandbox_command.run_sandbox_arm
   ~os ~sandbox_state_disable_network cmd with
   sandbox_exe = codex exe; it never returns.
2. Managed-network context production (loopback_ports,
   allow_unix_sockets, attribution token env) stays
   network-proxy/core (verdicts 27/105).

## Differential fix round 5 + pass 6 acceptance (2026-12-24, T6 sandbox line)
Head 3bec1ed1; only occx/lib/sandbox/ touched. Pass 6 re-scan
of all 439 registered surfaces (ids 1-439 contiguous, machine
counted): consistent 285, version skew 3 (15/34/79), true-diff
1 (51), blocked-live 28, blocked-platform 122 -- unchanged
from pass 5 (no flips, no new registry rows; new findings
N10-N11 in VERDICT.md). Selftest 228 -> 230 checks, all pass
(isolated build dir).

- codex_debug_sandbox_command.ml: start_command_under_sandbox
  decision layer supplied for the integrator's config
  resolution: invalid_sandbox_state_json /
  sandbox_state_cwd_not_native wordings verbatim,
  includes_managed_requirements (state / ignore-managed /
  mode formula), sandbox_state_enforcement (state External
  becomes locally enforceable read-only, i.e. Managed),
  sandbox_state_profile_rewrite gate (non-Disabled plus
  readable roots or disable-network), transparent_tcp_
  effective (flag OR config network-proxy spec),
  workspace_roots_supplied (only without a sandbox state),
  network_proxy_start_error wording, credential_rules_
  collected (linux, no state, not piped),
  validate_credential_rule_paths (duplicate-path ensure) and
  validate_credential_proxy (managed-requirements /
  bubblewrap+network+no-legacy-landlock+no-transparent-tcp /
  proxy-exists ensure order, wordings verbatim). spawn piped
  variant (?piped on run_command_under_linux_sandbox):
  stdin EOF, stdout/stderr forwarded, exit passthrough;
  real-run exit 7 with out/err forwarded. Denial reporting is
  macOS-seatbelt-only upstream (log_denials), kept platform.
- Verdict 51 stays the line's only true-diff: binary real-run
  `codex sandbox -- echo hello` still exits 1 with the main
  not-implemented stub (oracle: hello, exit 0); the cli driver
  still has no ["codex";"sandbox"] arm. Blocked recheck:
  platform 122 upstream surfaces windows-sandbox-rs 48,
  network-proxy 23, windows-sandbox-service 22, sandboxing
  15, mxc-sandbox 10, uds 2, shell-command 1, utils 1 -- all
  seatbelt/windows/MXC surfaces, kept honest; live 28 id set
  identical to pass 5.

Root supply awaiting flip (integrator, not done here):
1. `codex sandbox ...` dispatch (verdict 51, flips the line's
   last true-diff once wired): cli driver arm
   ["codex";"sandbox"] (uninstall arm already sequenced;
   root -c/--enable/--disable prepend, --remote and
   strict-config rejection per cli/src/main.rs Sandbox arm),
   resolve config in cli/core applying the decision layer
   above (sandbox-state parse/rewrite, managed-requirements
   inclusion, legacy read-only second pass, credential rules
   + proxy admission, create_env, managed network proxy),
   then call
   Codex_sandbox.Codex_debug_sandbox_command.run_sandbox_arm
   ~os ~sandbox_state_disable_network cmd with
   sandbox_exe = codex exe; it never returns.
2. Managed-network context production (loopback_ports,
   allow_unix_sockets, attribution token env) stays
   network-proxy/core (verdicts 27/105).

## Differential fix round 6 + pass 7 acceptance (2026-12-24, T6 sandbox line)
Head a0fd191e; only occx/lib/sandbox/ touched. Pass 7 re-scan
of all 439 registered surfaces (ids 1-439 contiguous, machine
counted): consistent 285, version skew 3 (15/34/79), true-diff
1 (51), blocked-live 28, blocked-platform 122 -- unchanged
from pass 6 (no flips, no new registry rows; new findings
N12-N13 in VERDICT.md). Selftest 230 -> 233 checks, all pass
(isolated build dir under workspace scratch, cleaned after;
the 512M /tmp tmpfs was full).

- codex_debug_sandbox_command.ml: start_command_under_sandbox
  remaining decision layer supplied. select_backend matrix
  (Disabled/External -> Backend_none with the transparent-TCP
  bail first; Managed dispatches seatbelt/linux/windows, the
  Windows arm splitting MXC vs restricted-token and bailing
  off-Windows; seatbelt/windows requests force transparent
  false), sandbox_exe_source (config helper / current exe /
  none), statsig_started / network_proxy_started /
  denial_logger_started lifetime gates, denial_report_lines
  rendering (macOS seatbelt surface, platform-kept),
  credential stderr-match and prepare-None silent exit 1,
  state-exe precedence, legacy-landlock and MXC state-vs-
  config selection, windows session profile source and
  workspace-roots wording, loader decisions
  (default_permissions override append, Ignore forcing
  ignore_managed_requirements, effective-config
  default_permissions check, exact sandbox_mode key), and
  start_first_failure pinning the exact upstream bail order
  across the whole start sequence (state JSON, state cwd,
  credential stderr silent exit, duplicate credential paths,
  disable-network, backend/transparent, windows roots, proxy
  startup, credential admission, empty command, transparent
  without proxy) so integrator assembly cannot reorder bails
  (N12). ococ has no debug-sandbox equivalent; overlap
  registered only, nothing copied.
- Verdict 51 stays the line's only true-diff: binary real-run
  `codex sandbox -- echo hello` still exits 1 with the main
  not-implemented stub; oracle hello exit 0 and default
  read-only run NoNewPrivs=1/Seccomp=2/workspace write
  denied//etc denied/exit 7 passthrough. Blocked recheck:
  platform 122 upstream-surface composition identical to
  pass 6 (windows-sandbox-rs 48, network-proxy 23,
  windows-sandbox-service 22, sandboxing 15, mxc-sandbox
  10, uds 2, shell-command 1, utils 1), kept honest; live
  28 id set identical to pass 6.

Root supply awaiting flip (integrator, not done here):
1. `codex sandbox ...` dispatch (verdict 51, flips the line's
   last true-diff once wired): cli driver arm
   ["codex";"sandbox"] (uninstall arm already sequenced;
   root -c/--enable/--disable prepend, --remote and
   strict-config rejection per cli/src/main.rs Sandbox arm),
   resolve config in cli/core applying the decision layer
   above in start_first_failure order (state parse/rewrite,
   credential rules + silent-exit, managed-requirements
   inclusion, legacy read-only second pass, backend
   selection, managed network proxy + credential admission,
   create_env), then call
   Codex_sandbox.Codex_debug_sandbox_command.run_sandbox_arm
   ~os ~sandbox_state_disable_network cmd with
   sandbox_exe = codex exe; it never returns.
2. Managed-network context production (loopback_ports,
   allow_unix_sockets, attribution token env) stays
   network-proxy/core (verdicts 27/105).

## Differential fix round 7 + pass 8 acceptance (2026-12-24, T6 sandbox line)
Head 02c9c30f; only occx/lib/sandbox/ touched. Pass 8 re-scan
of all 439 registered surfaces (ids 1-439 contiguous, machine
counted): consistent 285, version skew 3 (15/34/79), true-diff
1 (51), blocked-live 28, blocked-platform 122 -- unchanged
from pass 7 (no flips, no new registry rows; new finding N14
in VERDICT.md). Selftest 233 checks, all pass (isolated build
dir under workspace scratch).

- Dispatch supply completeness re-verified: run_sandbox_arm
  plus the round 4-6 decision layer (validate_start bail
  order, select_backend matrix, start_first_failure full
  order, loader/lifetime gates, credential admission) is the
  complete sandbox-side supply for start_command_under_
  sandbox; ococ has no debug-sandbox equivalent (overlap
  registered only, nothing copied). Binary real-run still
  answers `codex sandbox -- echo hello` with the main
  not-implemented stub exit 1 (main.ml notes sandbox run
  falls through to the stub; cli driver has no
  ["codex";"sandbox"] arm).
- Real-run deep dive (driver over the sandbox library,
  dispatch_arg0 + run_sandbox_arm): read-only profile matches
  oracle default item for item (hello,
  CODEX_SANDBOX_NETWORK_DISABLED=1, NoNewPrivs=1, Seccomp=2,
  workspace and /etc write denied, AF_INET errno1, exit 7);
  workspace-write writes through, rest identical; SIGTERM
  exits 143 both sides; missing program panics 101 both
  sides (N9 line/suffix residual); empty command exit 1 tree
  wording (N7 skew). Seccomp battery identical oracle vs
  driver (AF_INET/AF_INET6/AF_NETLINK/AF_PACKET errno1,
  AF_UNIX/socketpair ok, ptrace/keyctl/io_uring errno1,
  mount errno14, bpf errno22). Verdict 105 partial evidence:
  both sides ppid=1 with orphaned descendants reaped (no
  zombies), but /proc is the host proc (fresh-proc fallback)
  and the managed-proxy arm still needs core context
  production, so 105 stays blocked-live.
- Blocked recheck: platform 122 composition identical to
  pass 7; the network-proxy 23 are all windows_* surfaces
  (windows_tcp_attribution, windows_proxy_ingress,
  windows_stable_ingress tests), uds 2 / utils 1 /
  shell-command 1 likewise windows/conpty/windowsapps -- no
  Linux-runnable surface misclassified. Live 28 id set
  identical to pass 7.
- sandbox_stubs.c: sealed_memfd_exec called memfd_create
  undeclared (implicit-declaration warning); switched to the
  syscall(SYS_memfd_create) form used by the other two memfd
  sites. Rebuild warning-free, selftest 233 pass (N14).

Root supply awaiting flip (integrator, not done here):
1. `codex sandbox ...` dispatch (verdict 51, flips the line's
   last true-diff once wired): cli driver arm
   ["codex";"sandbox"] (uninstall arm already sequenced;
   root -c/--enable/--disable prepend, --remote and
   strict-config rejection per cli/src/main.rs Sandbox arm),
   resolve config in cli/core applying the decision layer in
   start_first_failure order (state parse/rewrite, credential
   rules + silent-exit, managed-requirements inclusion,
   legacy read-only second pass, backend selection, managed
   network proxy + credential admission, create_env), then
   call Codex_sandbox.Codex_debug_sandbox_command
   .run_sandbox_arm ~os ~sandbox_state_disable_network cmd
   with sandbox_exe = codex exe; it never returns.
2. Managed-network context production (loopback_ports,
   allow_unix_sockets, attribution token env) stays
   network-proxy/core (verdicts 27/105).

## Differential fix round 8 + pass 9 acceptance (2026-12-24, T6 sandbox line)
Baseline 901db8ff (integrator root wiring landed the sandbox
dispatch arm); only occx/lib/sandbox/ touched. Pass 9 re-scan:
442 registered surfaces (ids 1-442 contiguous, machine
counted): consistent 286, version skew 4 (15/34/79/442),
true-diff 2 (440/441), blocked-live 28, blocked-platform 122.
Verdict 51 flipped consistent; deep scan registered 440-442.
Selftest 233 checks, all pass. Build note: the specified
/tmp/occx-build-sandbox build failed on assembler errors
under concurrent tracks on the 512M tmpfs; acceptance ran
from a clean 901db8ff worktree with a workspace-scratch build
dir. Toolchain vanished once mid-build; restored via
occx-toolchain/restore-toolchain.sh and resumed.

- Dispatch flip evidence (binary real-run vs oracle
  0.164.0-alpha.9, isolated CODEX_HOME): `sandbox -- echo
  hello` hello exit 0; default read-only
  CODEX_SANDBOX_NETWORK_DISABLED=1, NoNewPrivs=1, Seccomp=2,
  workspace write denied (Read-only file system), /etc
  denied, AF_INET errno 1; seccomp battery identical
  (AF_INET/AF_INET6/AF_NETLINK/AF_PACKET errno 1,
  AF_UNIX/socketpair ok); exit 7 passthrough; SIGTERM 143
  both sides; workspace-write via -c sandbox_mode writes
  through with /etc denied; danger-full-access marker empty
  and writes through; env inheritance and stdin pipe
  identical; `sandbox uninstall` Windows-only error exit 1
  both; clap required-argument errors (readable-root /
  disable-network without state-json, -C without -P) and
  unknown-flag error byte-identical exit 2. Known residuals
  unchanged: empty command tree wording exit 1 vs oracle
  panic 101 (N7 skew), missing program panic 101 line/suffix
  residual (N9).
- Deep-scan new findings: 440 `-P <profile>` ignored by the
  root arm (runs hello; oracle errors exit 1 when no
  [permissions] table) and 441 `--sandbox-state-json`
  ignored (invalid JSON runs hello; oracle errors exit 1).
  Sandbox-side decision layer for both was supplied in rounds
  4-6 (loader gates, state parse/rewrite wordings,
  start_first_failure order); consumption is cli/root wiring,
  registered here as the line's remaining true-diffs. 442
  `--transparent-tcp` exists in tree cli/src/lib.rs
  LinuxSandboxCommand and occx follows the tree; oracle
  rejects it -- version skew.
- Blocked recheck: platform 122 composition identical to
  pass 8 (windows-sandbox-rs 48, network-proxy 23,
  windows-sandbox-service 22, sandboxing 15, mxc-sandbox 10,
  uds 2, shell-command 1, utils 1), seatbelt/windows/MXC
  surfaces kept honest; live 28 id set identical. ococ has
  no debug-sandbox equivalent; overlap registered only.

Root supply awaiting flip (integrator, not done here):
1. Consume -P/--permission-profile and --sandbox-state-json
   (+ readable-root/disable-network rewrite) in the sandbox
   arm using the supplied decision layer (verdicts 440/441).
2. Managed-network context production (verdicts 27/105)
   stays network-proxy/core.

## Differential fix round 9 + pass 10 acceptance (2026-12-24, T6 sandbox line)
Baseline 30d23212 (integrator root 84f42475 landed -P /
--sandbox-state-json validation consumption); only
occx/lib/sandbox/ touched. Pass 10 re-scan: 445 registered
surfaces (ids 1-445 contiguous, machine counted): consistent
286, version skew 4 (15/34/79/442), true-diff 5
(440/441/443/444/445), blocked-live 28, blocked-platform
122. Selftest 235 checks, all pass (233 + 2 new supply
checks). Build: workspace scratch build dir, full main.exe +
selftest under concurrent tracks; isolated CODEX_HOME
real-run vs oracle 0.164.0-alpha.9.

- Flip acceptance 440 (-P): name validation flipped
  (nonexistent / :bogus / empty / --permissions-profile
  alias: identical wording exit 1 both sides); profile
  effect NOT flipped (-P :workspace and
  -P :danger-full-access still run the default read-only
  profile: workspace write denied, network marker 1;
  oracle writes through, danger marker empty; -C sub
  cwd applies but write still denied). Root validates the
  name only; mode still comes from config sandbox_mode.
- Flip acceptance 441 (state-json): {} identical exit 1;
  not-json / [] / "x" / 123 / null error wording and
  columns differ from serde; missing sandboxCwd, bogus
  profile type, wrong-typed fields and duplicate fields
  pass validation and run; a valid disabled state still
  runs read-only with marker 1, state cwd is not applied,
  disabled + disable-network does not bail, a managed
  network-enabled state with a deny entry still runs
  read-only with the secret readable, readable-root /
  disable-network rewrite is not applied, and the serde
  sequence form is rejected where the oracle accepts it.
- New sandbox-side supply in codex_debug_sandbox_command
  for the root arm's next consumption round:
  permission_profile_name_error (builtin / unknown builtin
  / missing table / empty-table undefined distinction,
  verbatim), builtin_permission_profile_launch (builtin
  name + cwd -> enforcement, legacy profile JSON the
  helper already accepts, network flag),
  parse_sandbox_state_json (full SandboxState validation
  with serde-shaped errors and columns: untagged
  PermissionProfileDe, duplicate-field key column,
  missing-field closing-brace column, field type errors,
  PathUri scheme / relative / not-native shapes, sequence
  form; resolves enforcement, profile JSON with External
  substituted read-only, native cwd, helper exe,
  useLegacyLandlock / useMxc), apply_sandbox_state_rewrite
  (readable-root read entries + disable-network rewrite,
  no-op on Disabled). ococ has no debug-sandbox
  equivalent; overlap registered only.
- Deep-scan new findings: 443 `-c
  default_permissions=':workspace'` effect ignored;
  444 defined [permissions.<name>] without
  default_permissions fails occx config load before -P
  can supply it (empty table wording also differs); 445
  -C nonexistent cwd error wording (anyhow Display vs
  Os Debug shape).
- Blocked recheck: platform 122 composition identical to
  pass 9 (windows-sandbox-rs 48, network-proxy 23,
  windows-sandbox-service 22, sandboxing 15, mxc-sandbox
  10, uds 2, shell-command 1, utils 1), machine counted;
  live 28 id set identical. Consistent spot checks:
  -P/state conflict and requires-argument clap errors
  byte-identical exit 2, missing -p profile runs hello
  both sides, --help delta unchanged (-c wording +
  --transparent-tcp, verdict 442 skew).

Root supply awaiting flip (integrator, not done here):
1. Consume the profile/state launch supply above in the
   sandbox arm: -P builtin launch (defined profiles via
   cli/core config resolution, incl. the 444 loader gate
   and 443 -c default_permissions), parse_sandbox_state_
   json + apply_sandbox_state_rewrite + state cwd/exe/
   legacy-landlock (verdicts 440/441/443/444).
2. Managed-network context production (verdicts 27/105)
   stays network-proxy/core.

## Differential fix round 10 + pass 11 acceptance (2026-12-24, T6 sandbox line)
Baseline fc540bd5 (integrator root 4eb5cbd9 consumed the round-9
supply); only occx/lib/sandbox/ touched. Pass 11 re-scan: 447
registered surfaces (ids 1-447 contiguous, machine counted):
consistent 289, version skew 4 (15/34/79/442), true-diff 4
(443/444/446/447), blocked-live 28, blocked-platform 122.
Verdicts 440/441/445 flipped consistent; deep scan registered
446/447. Selftest 236 checks, all pass (full main.exe build timed
out under concurrent tracks; 445 rests on the selftest
shape check plus the four oracle shapes, pending root
build re-verification).

- Flip evidence (binary real-run vs oracle 0.164.0-alpha.9,
  isolated CODEX_HOME): -P :workspace writes through with
  marker 1, :danger-full-access marker empty, :read-only
  denied, -P beats a conflicting -c sandbox_mode both ways;
  --sandbox-state-json 19-case serde battery byte-identical
  (wording + columns), disabled state writes with empty
  marker, state cwd applies, disabled + disable-network
  bails, sequence form accepted, managed network-enabled +
  deny entry gives Permission denied with empty marker,
  disable-network rewrite sets marker 1, external runs
  read-only, readable-root under a minimal profile gives the
  same bwrap execvp helper-invisible shape both sides.
- 445 fixed in this partition: anyhow_io_error now renders
  the io::Error Display shape "No such file or directory
  (os error 2)" / "Not a directory (os error 20)" instead of
  the Os Debug shape; oracle uses that shape for -C
  nonexistent, -C <file>, missing program under a disabled
  profile, and nonexistent state cwd.
- Remaining true-diffs, all root/config consumption: 443
  default_permissions effect missing for -c and config-file
  sources, builtin and defined profiles (extends :workspace,
  network enabled, -P defined with a default present), and
  extends :danger-full-access passes occx load where the
  oracle rejects it; 444 defined profile without
  default_permissions still fails occx config load under -P
  (empty [permissions] table now consistent both ways); 446
  ambient config-file sandbox_mode is honored by occx where
  upstream forces read-only unless sandbox_mode arrives as a
  -c override or permission profiles are active; 447 sandbox
  arm config semantic errors carry an extra "failed to load
  configuration / Caused by:" wrapper in occx where the
  oracle prints the bare Error line. Precedence probed:
  -c default_permissions beats -c sandbox_mode in either
  order, -c sandbox_mode beats config-file
  default_permissions, config default_permissions beats
  ambient sandbox_mode, -P beats -c default_permissions.
- New sandbox-side supply in codex_debug_sandbox_command for
  the root arm: select_sandbox_launch_source (state > -P >
  -c default_permissions > -c sandbox_mode > config
  default_permissions > forced read-only),
  permissions_profiles_gate_error over the effective
  selection (empty table and legacy selection do not trip
  it), and permission_profile_launch over
  defined_permission_profile records extracted by root from
  the [permissions] table (extends chain with cycle /
  undefined-parent / unsupported-built-in wording verbatim,
  builtin parent entries, filesystem special/glob/scoped
  entries, none -> deny, workspace_roots materialized as
  cwd + roots, network enabled -> managed profile JSON the
  helper accepts). ococ has no debug-sandbox equivalent;
  overlap registered only.
- Blocked recheck: platform 122 composition identical to
  pass 10 (windows-sandbox-rs 48, network-proxy 23,
  windows-sandbox-service 22, sandboxing 15, mxc-sandbox
  10, uds 2, shell-command 1, utils 1), seatbelt/windows
  OCCX-057/058 kept honest; live 28 id set identical.

Root supply awaiting flip (integrator, not done here):
1. Inject -P as a default_permissions cli override before
   config load, then select the launch via
   select_sandbox_launch_source and resolve the named
   profile via permission_profile_launch with the extracted
   [permissions] table (verdicts 443/444/446); render sandbox
   arm config semantic errors bare (447).
2. Managed-network context production (verdicts 27/105)
   stays network-proxy/core.

## Differential fix round 11 + pass 12 acceptance (2026-12-24, T6 sandbox line)
Baseline 9d95a25a (fix10 record; integrator root has not yet
consumed the round-10 supply); only occx/lib/sandbox/ touched.
Pass 12 re-scan: 448 registered surfaces (ids 1-448
contiguous, machine counted): consistent 289, version skew 4
(15/34/79/442), true-diff 5 (443/444/446/447/448),
blocked-live 28, blocked-platform 122. No flips (443/444/
446/447 remain root/config consumption, binary real-run
identical to pass 11); deep scan registered 448. Selftest
237 checks, all pass (236 + 1 new compiler supply check).
Build: the specified /tmp/occx-build-sandbox failed ENOSPC
on the 512M tmpfs under eight concurrent tracks (own dir
cleaned); sandbox library + selftest built in an independent
workspace-scratch build dir with TMPDIR redirected there.
Full main.exe link timed out repeatedly under concurrent
track edits; occx binary comparison used the prebuilt _build
main (root behavior unchanged since 9d95a25a), pending root
build re-verification of the include re-export. Isolated
CODEX_HOME real-run vs oracle 0.164.0-alpha.9, two probe
batches, 52 cases.

- Pass 12 widening: -p work with default_permissions (builtin
  or defined) in work.config.toml writes through on the
  oracle, occx still read-only (443 via the profile layer);
  [sandbox_workspace_write] network_access/exclude_slash_tmp
  do not affect an explicit -P :workspace on either side
  (explicit builtin ignores legacy settings, consistent);
  defined network.domains with enabled=true gives an empty
  marker on the oracle, ignored by occx; an empty-filesystem
  defined profile gives the bwrap execvp helper-invisible
  exit 1 on the oracle, read-only run on occx. Defined
  profile without default plus -c sandbox_mode=
  workspace-write writes through on both sides (legacy
  selection suppresses the gate, consistent, 444 narrowed);
  a disabled sandbox state plus defined-without-default
  still hits the gate on the oracle (config load precedes
  the state launch), occx gates too but wrapped (447).
  -p work sandbox_mode=workspace-write is denied on both
  sides (oracle forced read-only; occx profile-layer
  sandbox_mode inert). Type-error shapes widened 447:
  oracle config-file errors carry "<path>:<line>:<col>:"
  plus Caused-by, -c override errors are bare with an
  "in `<key>`" line; occx wraps both in failed-to-load-
  bootstrap-configuration without the position prefix.
- New finding 448 (defined-profile filesystem entry
  compilation): oracle rejects a relative path key and a
  relative deny glob with the must-be-absolute wording,
  read/write globs without a trailing /** with the deny-only
  wording, a scoped :root sub-entry with nested-entries, a
  scoped ../ subpath with the descendant wording, a reserved
  ':'-prefixed defined profile name (even when :workspace is
  selected), and glob_scan_max_depth=0, all bare Error
  exit 1; an unknown :bogus entry is ignored; ~/... keys and
  scoped :workspace_roots deny/glob-deny entries take effect.
  occx ignores all of it (read-only run). The round-10 supply
  compiler diverged from upstream compile_filesystem_
  permission here (relative keys cwd-joined, globs at any
  access, unknown specials as paths); fixed this round.
- Supply split + compiler fix: new semantic module
  codex_permission_profile_launch (731 lines) holds
  enforcement/profile_launch/builtin launch/launch-source
  selection/gate/defined-profile resolution, re-exported by
  include from codex_debug_sandbox_command so root
  consumption names and type identity are unchanged (debug
  command 1952 -> 1571 lines). profile_entry_json is now a
  Result compiler following compile_filesystem_permission /
  permission_path.rs: relative-key verbatim error, ~/
  home resolution, unknown :special dropped, read/write
  glob trailing-/** only, scoped non-workspace special
  nested-entries error, scoped subpath descendant
  validation, scoped workspace glob-deny materialized per
  root; profile_scoped_entry_json for absolute/~/ scoped
  bases as (base, subpath, access) triples;
  permissions_reserved_name_error in BTree order, checked
  before builtin selection; defined record gains
  profile_scoped_filesystem and profile_glob_scan_max_depth
  (0 is the verbatim error, nonzero emitted into the managed
  JSON, merged through extends); workspace_roots resolve
  relative against cwd and ~/ against home, deduplicated;
  permission_profile_launch gains ?home_dir. ococ has no
  debug-sandbox/permission-profile equivalent; overlap
  registered only.
- Blocked recheck: platform 122 composition identical to
  pass 11 (windows-sandbox-rs 48, network-proxy 23,
  windows-sandbox-service 22, sandboxing 15, mxc-sandbox
  10, uds 2, shell-command 1, utils 1), machine counted,
  seatbelt/windows OCCX-057/058 kept honest; live 28 id set
  identical.

Root supply awaiting flip (integrator, not done here):
1. Inject -P as a default_permissions cli override before
   config load, evaluate permissions_reserved_name_error +
   permissions_profiles_gate_error at load (gate fires even
   with a sandbox state; legacy -c sandbox_mode suppresses
   it), then select the launch via
   select_sandbox_launch_source and resolve the named
   profile via permission_profile_launch with the extracted
   [permissions] table (filesystem bare entries, scoped
   triples, glob_scan_max_depth, workspace_roots, network)
   (verdicts 443/444/446/448); render sandbox arm config
   errors bare / with oracle position shapes (447).
2. Managed-network context production (verdicts 27/105)
   stays network-proxy/core.

## Differential fix round 12 + pass 13 acceptance (2026-12-24, T6 sandbox line)

Pass 13 re-scan: 448 registered surfaces (ids 1-448
continuous, machine counted): consistent 289, version
drift 4 (15/34/79/442), true differences 5
(443/444/446/447/448), blocked-live 28, blocked-platform
122. No flips and no new registrations: root has not yet
consumed the round 10/11 launch supply (main still resolves
only builtin -P + config sandbox_mode), and every new
probe landed in the existing 443/447/448 root causes or on
consistent surface. Global true differences stay 225.
Selftest 238 checks pass (237 + 1 new merge/scoped-order
supply check), built in a workspace scratch build dir.
Isolated CODEX_HOME real runs vs oracle 0.164.0-alpha.9:
31 paired cases + 8 oracle-only probes.

- Dispatch flip surface re-verified: default read-only
  (marker=1, NoNewPrivs=1, Seccomp=2, writes denied,
  AF_INET/AF_INET6 errno 1, AF_UNIX ok), -P :workspace
  writes, -P :danger-full-access marker empty + sockets
  ok, -c sandbox_mode=workspace-write writes, exit 7
  passthrough, missing program panic 101 both sides
  (line/suffix residue pre-existing), .git/.codex
  protection under managed entries and defined
  :workspace_roots write. Only the /tmp CODEX_HOME
  PATH-aliases warning wording drifts with the tree.
- Oracle semantics probed for the supply: workspace_roots
  inheritance is a per-path union and child false disables
  a parent root; scoped inheritance overrides per subpath;
  a child scoped table replaces a parent bare entry
  (:root nested-entries error) and a child bare entry
  replaces a parent scoped table; extends :workspace with
  scoped "." read denies cwd writes, /tmp still writes;
  network domains alone or with enabled=false keep
  marker=1, enabled=true with deny domains clears the
  marker with no proxy env injected; credentials
  mask_files alone has no observable dispatch effect;
  unknown-special/empty-profile/unbounded-globstar
  warnings are not printed by the debug arm; unknown
  profile/network fields are accepted by both.
- Supply fixes in codex_permission_profile_launch:
  merge_defined_profiles follows merge_toml_values
  (workspace_roots record is now (path, enabled) entries
  merged per path; bare/scoped cross-replacement; the
  builtin :workspace parent carries :workspace_roots as a
  scoped "." entry a child "." overrides); compiled
  entries emit in BTreeMap key order; scoped-entry error
  order is upstream (read/write glob rejection, then
  descendant validation, then nested/unknown; scoped "."
  is the bare base); absolute paths normalize lexically.
  ococ has no debug-sandbox/permission-profile equivalent;
  overlap registered only.
- Blocked recheck: platform 122 composition identical to
  pass 12, machine counted, seatbelt/windows OCCX-057/058
  kept honest; live 28 id set identical.

Root supply awaiting flip (integrator, not done here):
1. Same as pass 12, plus: extract workspace_roots as
   (path, enabled) entries into the defined record.
2. Managed-network context production (verdicts 27/105)
   stays network-proxy/core.

Pass 14 re-scan: 450 registered surfaces (ids 1-450
continuous, machine counted): consistent 289, version
drift 4 (15/34/79/442), true differences 7
(443/444/446/447/448/449/450), blocked-live 28,
blocked-platform 122. No flips; two new registrations
from the dispatch-residual deep scan. Root has not yet
consumed the round 10-12 launch supply. Selftest 239
checks pass (238 + 1 new pass14 supply check, bwrap/
seccomp real runs included), workspace scratch build
dir and TMPDIR. Isolated CODEX_HOME real runs vs oracle
0.164.0-alpha.9: 17 paired/oracle cases.

- Launch selection supply now follows
  resolve_permission_config layer precedence exactly
  (resolve_permission_config_selection: low-to-high layer
  walk, same-layer default wins, higher-layer sandbox_mode
  beats lower-layer default, session-flags default wins
  outright, harness override wins over all), with the
  gate/profiles-active/launch decisions over that
  selection (decide_debug_sandbox_launch). Oracle:
  project sandbox_mode beats user default (writes),
  project default beats user danger sandbox_mode (denied,
  marker=1; occx honors merged danger), same-layer
  default wins, defined + ambient sandbox_mode suppresses
  the gate and forces read-only.
- Profile merge supply carries network domains (both-
  sides normalize_host merge), unix sockets, proxy scalar
  fields, and credential settings; resolve_defined_
  profile exposes the merged record;
  profile_is_credentials_only supports gate counting.
  network.mitm deep tables remain a registered supply
  gap under verdict 443.
- New 449: shell_environment_policy not applied by the
  debug arm (exclude/set/inherit=none and the
  non-inheritable scrub all leak through occx's inherited
  env); create_shell_env supply awaits root filling
  cmd.env.
- New 450: config [features] use_legacy_landlock=true
  ignored by occx (oracle helper panics 101); supply
  use_legacy_landlock_selected awaits root passing the
  config feature value when no state is present.
- Blocked recheck: platform 122 composition identical to
  pass 13, machine counted; live 28 id set identical
  (network_proxy feature + domains probe hung at proxy
  startup, existing blocked-live surface).

Root supply awaiting flip (integrator, not done here):
1. Consume decide_debug_sandbox_launch with per-layer
   selector extraction (low to high, session-flags marked)
   instead of merged sandbox_mode/default_permissions;
   gate via permissions_profiles_gate_error_for_selection
   with credentials-only profiles excluded from the count.
2. Extract defined profiles with the new network/
   credential fields (BTree key order, domains/unix
   sockets None vs empty table distinguished); consume
   resolve_defined_profile's merged record for proxy and
   credential-file rules. network.mitm extraction still
   missing.
3. Fill cmd.env from create_shell_env over the effective
   shell_environment_policy (449); pass config
   features.use_legacy_landlock when no state (450).
4. Render sandbox-arm config errors bare (447).

Pass 15 re-scan: 455 registered surfaces (ids 1-455
continuous, machine counted): consistent 292, version
drift 7 (15/34/79/442/451/452/453), true differences 6
(443/444/446/447/448/455), blocked-live 28,
blocked-platform 122. 449/450 flipped consistent after
root consumption (fix13 root) plus this round's child_env
empty-map fix; new registrations 451-455 from the
dispatch-residual deep scan (three drift, one fixed
consistent, one low true owned by cli/root arg0 naming).
Selftest 240 checks pass (239 + 1 new pass15 supply
check, bwrap/seccomp real runs included), workspace
scratch build dir and TMPDIR. Isolated CODEX_HOME real
runs vs oracle 0.164.0-alpha.9: 48 paired cases.
Failing cases pinned before fixing (lion technique):
ambient sandbox_mode writes (446), default/defined
profile denied (443), inherit=none env leak (449
residual), execvp missing os-error suffix (454).

- Launch supply is now a single root entry:
  resolve_debug_sandbox_launch (layer selection, gate,
  forced read-only, legacy translation, profile compile,
  implicit builtin with legacy workspace-write settings,
  merged-profile return for proxy/credential use), with
  defined_profiles_of_toml / selector_layer_of_toml
  extraction over a generic profile_toml_value root maps
  its TOML onto. Profile records carry description,
  table-presence flags, and the network.mitm deep table
  (merge_toml_values deep merge +
  network_mitm_validation_error verbatim);
  is_credentials_only is upstream-exact; merge keeps the
  child's description/extends declaration.
  legacy_sandbox_mode_launch, network_spec_of_profile,
  and credential_file_rules_of_profile complete the
  consumption surface. ococ overlap registry only.
- Drift split (original changed, occx follows tree):
  451 empty-command panic vs tree context bail, 452
  credentials-only gate counting, 453 mitm.version.
- Blocked recheck: platform 122 composition identical,
  machine counted; live 28 id set identical.

Root supply awaiting flip (integrator, not done here):
1. Replace the merged sandbox_mode/default_permissions
   arm in run_sandbox with one resolve_debug_sandbox_launch
   call: map effective [permissions] TOML via
   defined_profiles_of_toml, per-layer selectors via
   selector_layer_of_toml (low to high; -P and -c
   overrides form the session-flags layer, -P injected as
   default_permissions + selected_profile_id), pass
   requirements force/selected and legacy
   sandbox_workspace_write settings; render
   resolution_error bare "Error: <msg>" exit 1 (447);
   launch resolution_launch via run_sandbox_arm; feed
   resolution_merged_profile to network_spec_of_profile /
   credential_file_rules_of_profile. Flips 443/444/446/
   447/448.
2. Managed-network context production (verdicts 27/105)
   stays network-proxy/core.

Pass 16 re-scan: 456 registered surfaces (ids 1-456
continuous, machine counted): consistent 293, version
drift 7 (15/34/79/442/451/452/453), true differences 6
(443/444/446/447/448/455), blocked-live 28,
blocked-platform 122. No flips: root has not yet consumed
the pass 15 launch supply (main still resolves builtin -P
+ config sandbox_mode + shell env + legacy-landlock
feature only), and 455 is cli/root arg0 naming. One new
registration (456, entry-compiler supply shape under the
448 root) plus the 454 execvp errno-number recurrence,
both fixed sandbox-side. Selftest 241 checks pass
(240 + 1 new pass16 check, bwrap/seccomp real runs
included), workspace scratch build dir and TMPDIR.
Isolated CODEX_HOME real runs vs oracle 0.164.0-alpha.9:
52 paired/oracle cases, probe base under ~/workspace (not
/tmp, so slash_tmp writes cannot mask parent-write
results). Failing cases pinned before fixing (lion
technique): flattened ":workspace_roots/inner" bare key
compiled as scoped write, ":root/**" write rejected as
glob, scoped deny-glob error order under :root/:bogus,
execvp "(os error 20)" for ENOENT.

- Launch supply acceptance re-verified against oracle:
  -P plus -c sandbox_mode and both -c default_permissions /
  sandbox_mode orders resolve to the profile (session
  default wins, as supplied); :project_roots and
  :workspace_roots materialize to cwd only from a git
  subdirectory; profile workspace_roots extra / disabled /
  relative / ~/ entries and a disabled cwd entry (cwd stays
  an implicit root) match the supply; legacy
  [sandbox_workspace_write] alone is ignored by the forced
  read-only second pass while -c sandbox_mode honors its
  extra roots and network_access. Ambient/default/defined/
  gate dispatch shapes unchanged (443/444/446/447/448).
- Entry compiler supply corrected to
  compile_filesystem_access_path / Scoped arm exactly:
  bare keys are Access entries (flattened special keys are
  unknown specials, ignored; trailing "/**" strips before
  special parsing; bare deny globs go through absolute-path
  parsing), scoped deny globs under non-pattern bases hit
  the glob rejection before nested-entry/unknown handling.
  Pass 12 selftest expectations that encoded the flattened
  reading were corrected to the oracle shapes.
- execvp os-error number: four Obj.magic Unix.error sites
  (both helper exec sites, capabilities status, execpolicy
  check read) now render through errno_of_unix_error with
  the exec-relevant errno spellings added; awaiting main
  rebuild to re-run the missing-program probe.
- Blocked recheck: platform 122 composition identical,
  machine counted; live 28 id set identical.
- ococ overlap: no debug-sandbox/permission-profile
  equivalent; registry only.

Root supply awaiting flip (integrator, not done here):
1. Same single-entry contract as pass 15:
   resolve_debug_sandbox_launch with defined_profiles_of_toml
   / selector_layer_of_toml extraction (bare filesystem keys
   verbatim, scoped tables as triples), bare "Error: <msg>"
   rendering; flips 443/444/446/447/448 (456 supply already
   consistent behind it).
2. arg0 directory suffix (455) stays cli/root.
3. Managed-network context production (verdicts 27/105)
   stays network-proxy/core.

## Completeness round (2026-12-24, user redirect: transcription first)

Scope: the nine census crates (linux-sandbox, sandboxing,
execpolicy, execpolicy-rules, network-proxy,
windows-sandbox-rs, windows-sandbox-service, mxc-sandbox,
bwrap): 369 files / 120,693 upstream lines registered
(semantic-transcribed 95, platform-golden 108, live-host 22,
integrator-wiring 14, test-golden 130).
Residual exact-name census at fd59c882: 519 non-test fn
surfaces absent by exact name from sandbox .ml, now all
registered once in codex_sandbox_residual_registry.ml
(pure-residual 32, live-host-residual 226,
platform-residual 261; by crate windows-sandbox-rs 236,
network-proxy 223, linux-sandbox 19, sandboxing 18,
windows-sandbox-service 9, execpolicy 6, mxc-sandbox 5,
execpolicy-rules 3). Most already had renamed semantic
transcriptions; the registry closes accounting so no
surface is unregistered.
New transcription this round (+1,722 lines .ml, each new
file <= 2,000, semantic names): codex_sandbox_residual_
registry.ml (569, full residual registry),
codex_sandbox_core_residual.ml (468, linux-sandbox/
sandboxing/execpolicy/execpolicy-rules/mxc/service exact-
name semantics), codex_proxy_windows_residual.ml (685,
network-proxy runtime/credential/http/socks/mitm-hook/
policy + windows setup/acl/wfp/cap/token decision-state
semantics). Live-host and platform bodies are transcribed
as state/plan/wording; execution on a live host or
Windows/macOS/MXC remains the registered remaining class,
not claimed executed. Build: dune build (separate
build-dir, concurrent lock on default) occx/lib/sandbox/
codex_sandbox.cma passes. No commit/push/relay.
Post-round exact-name recheck (registry file excluded):
remaining 245, all in network-proxy (75) and
windows-sandbox-rs (170) live/platform execution bodies;
linux-sandbox/sandboxing/execpolicy/execpolicy-rules/
mxc-sandbox/windows-sandbox-service/bwrap exact-name
residual is zero. The 245 remain registered in the
residual registry under live-host/platform classes.

## Completeness remaining 245 live/platform bodies (2026-12-24)
Post-round exact-name residual 245 (network-proxy 75 +
windows-sandbox-rs 170) now transcribed semantic 1:1 as
state/plan/execution bodies, completeness before correctness:
codex_live_platform_plan.ml (plan substrate + execute
semantics: ordered steps, Fatal [?] short-circuit vs Guarded
recovery, honestly unverified live/platform label) +
codex_proxy_http_socks_execution.ml (23),
codex_proxy_mitm_jwt_execution.ml (25),
codex_proxy_upstream_dns_execution.ml (27),
codex_windows_acl_desktop_helper_execution.ml (50),
codex_windows_setup_provisioning_execution.ml (61),
codex_windows_runner_firewall_execution.ml (59); each new
file <= 2,000 lines, semantic names. Per body: exact upstream
signature/path, ordered effect-call sequence classified by
effect kind, fatal-vs-guarded failure mode, string literals
(error wordings/keys/paths), numeric constants, control shape
(match/loop/try/early-return), body-line accounting; extern
Win32 decls (load_library_w/free_library) carry call-site
semantics. Exact-name recheck excluding the residual
registry: remaining 0. Live listener/TLS and Win32/registry/
WFP/ACL/token execution remain platform/live effects, NOT
claimed verified on this Linux host (plan_verified=false).

## Completeness deepening: executable semantics (2026-12-24)
Registry re-verified machine-counted against upstream
52baeae: 245 plans (network-proxy 75 +
windows-sandbox-rs 170; groups 23/25/27/50/61/59),
(upstream, fn) unique 245/245, all present in the
519-entry residual registry and in the upstream tree;
remaining unregistered 0.
Deepened 67 of the 245 from state/plan records to
executable 1:1 semantics in
codex_live_platform_executable_semantics.ml (1,583
lines): loopback-addr parse, credential destinations,
MITM block decision, TCP-owner/token-group table
parsers + unique-pid/SID rendering, error-chain caused,
JWT current/invalidate + claim visitors, retained-body
delegation, standalone config strict/normalize gates,
base64 + length-prefixed framing + complete-frame wait
decision, refreshable-cred classification, helper
materialization naming/lookup, panic payload, private
desktop naming/startup-name/user-object validation,
disk-volume/NT-path assembly, sandbox-user/access-
denied predicates, DACL mask scope evaluation, root
capability matching/deny/minting order, runner-alias
receipt authorization, setup-error roundtrip,
provisioning transport classification, firewall
policy-state validation/rule scope/log line.  Host
effects enter as injected inputs at the upstream call
boundary; live listener/Win32/COM execution remains
unverified on this Linux host, as labelled.  The
deepened list is asserted in selftest to be a unique
subset of the 245 plans.  Build: dune build -j2
(separate workspace build dir; /tmp tmpfs full)
codex_sandbox.cma + selftest exe green; selftest 263
checks, all pass (255 + 8 new).

## Completeness deepening round 2: launch/profile/network-proxy (2026-12-24)

Shallow surface deepened semantic 1:1 against upstream
52baeae in codex_launch_profile_proxy_semantics.ml (1,996
lines, semantic name, <= 2,000): 81 bodies registered in
[deepened] (launch 16 + profile 37 + network-proxy 28),
machine-checked unique in selftest; the 28 network-proxy
entries are a subset of the 75 registered plans and disjoint
from round 1's 24, leaving 23 plan-only bodies, all live
listener/TLS/stream-poll execution (http_proxy run/service/
connect/plain/mitm/forward/unix 9, mitm poll_next +
tls_acceptor_data_for_host, socks5 run/service/handle/
connect/inspect_udp/proxy/poll_* 12).
- launch (sandboxing/src/launch.rs): full WrappedSandbox-
  Command surface (native defaults + empty-argv InvalidInput,
  backend, shell_script_index with cwd absolutize gate,
  capture command env_clear/arg0/fds, replay_mut flag/script/
  env, spawn cwd-before-program error order + windows
  session request + fd merge, into_command/direct with
  RestrictedToken-only refusal), HelperPolicyKey eq
  (encoded_path spelling) + hash field sequence + LRU cache
  capacity 64 promote/evict/error-no-insert,
  PreparedLaunchPolicy::resolve whole pipeline in upstream
  order (selection-gated Linux bind, roots-None refusal +
  managed-restricted-only bind, native_path field wording +
  validation order, helper cache expand, bind freeze before
  minimal/runtime grants, non-Linux alias normalization,
  Windows deny-glob binding, helper network forced
  restricted vs enforcement/network preservation),
  bind_windows_cwd_relative_deny_read_globs (tilde patterns
  stay home-relative, oracle test shapes),
  normalize_helper_policy_root_aliases,
  normalize_top_level_alias.
- profile (protocol/src/permissions.rs): missing_path_
  behavior carried (skip_missing_path/skips/remove),
  workspace_write_template upstream entry order with
  protected .git/.agents/.codex/.aws project-root subpaths
  (earlier projection ordered tmpdir/slash_tmp last and
  omitted them), workspace_write/with_workspace_write_cwd
  protected-subpath defaults (gitdir pointer first,
  protect-missing .codex only for cwd), grants_root_write,
  has_workspace_root_rules, convention-gated denied/full-
  disk predicates, preserve_deny_read_restrictions_from,
  resolve/can_read/can_write local path (deepest + most-
  restrictive + deny-glob override), materialize project
  roots (home-relative deny clears grants, unresolvable
  non-write denies root, write drops, scoped-path escape
  rejection), with_additional readable/writable roots,
  readable/configured/unreadable roots + unreadable globs +
  expanded deny globs, legacy full-disk/write-intent/
  configured-writable, semantic signature equivalence.
- network-proxy: JWT from_token (HeaderValue validity +
  sensitive) + resolve_generation loop + visit_map,
  parse_config strict/policy-socket gate order, readiness
  staging status/parent/order, MITM inspect stream
  saturating accounting + log-once, native certs Linux
  platform tables + extend/dedupe/load order (macOS/Windows
  arms as decision tables), remote broker_if_enabled cache
  + with_audit_metadata, SOCKS extensions_mut dispatch,
  execution-scope revoke, system DNS family filter/TXT
  Unsupported/Windows lookup name, upstream from_env +
  protocol selection + serve_with_jwt routing + connector
  steps, Windows TCP attribution IPv4 gate + error
  sequencing.
Host effects enter as injected inputs at the upstream call
boundary; live listener/TLS, Win32, macOS trust-settings and
spawn execution remain platform/live effects, NOT claimed
verified on this Linux host (platform_verified=false).
Build: dune build -j2 (separate workspace build dir,
TMPDIR redirected; /tmp tmpfs full) selftest exe green;
selftest 271 checks, all pass (263 + 8 new).  No commit/
push (integrator).

## Completeness deepening round 3: windows state/provisioning (2026-12-24)

55 more of the 245 registered plan bodies deepened from
plan records to executable 1:1 semantics in
codex_windows_state_provisioning_semantics.ml (1,661
lines, semantic name, <= 2,000), against upstream
52baeae: ssh_config_dependencies 4 (words/directive
lexer, profile-path prefixes, include glob, depth-32 +
visited recursion), deny_read_state 3 + deny_read_acl
apply (plan lexical/canonical dedupe + root refusal,
rollback of this-call ACEs only, sync apply-then-revoke
stale, store sharing-violation 2s/25ms retry + pretty
JSON, validate reparse/multi-link), installation_record
load/save (4096-unit REG_SZ framing, not-found None,
length/NUL/UTF-16/JSON contexts), runtime_ownership 6
(Core-key-first load, legacy-only remove, save key
routing + flush, current_setup_user contexts),
hide_users 6, workspace_acl 3, launch_environment
configure (>24,000 UTF-16 units, transport-key strip),
framed_io read_frame + provisioning_protocol read
(8MiB cap, header-EOF None), dpapi make_blob,
service_diagnostics record_stopped pairing, app_package
9 (requested "1", two-call package-name query 15700/
122, identity gate, staged root, runner verify,
ready/refresh account-disable gate), helper
resolve/copy routing 3, wfp_setup metric 4,
provisioning_client 9 (proxy listeners scheme/port
buckets, settings/listeners from_environment, refresh
gate, send/exchange deadline + group-changed retry
routing, pipe pid, service status/open, start-stopped
with 1056/1060/1072 tolerance).  Host effects enter as
injected inputs at the upstream call boundary;
registry/SCM/pipe/ACL/DPAPI/package execution remains
unverified on this Linux host (platform_verified =
false), not claimed executed.  Deepened total now
67 + 28 + 55 = 150 of 245; remaining plan-only 95
(network-proxy 23 live listener/TLS/stream bodies +
windows-sandbox-rs 72).  [deepened] asserted in
selftest unique, subset of the 245 plans, disjoint from
rounds 1-2.  Build: dune build -j2 (separate workspace
build dir) selftest exe green; selftest 278 checks, all
pass (271 + 7 new).  No commit/push (integrator).

## Completeness deepening round 4: proxy stream + windows live (2026-12-24)

Final 95 plan-only bodies deepened from plan records to
executable 1:1 semantics against upstream 52baeae, in
two semantic-named modules each <= 2,000 lines:
codex_proxy_stream_execution_semantics.ml (973 lines,
23 network-proxy bodies: http run/service/connect/
mitm/forward/plain guard order incl. x-unix-socket
hatch, review-aware upstream client selection and
resolved-target deny mapping, unix-socket macOS arm;
socks5 run/service/handle limited+brokered-http+MITM
mode selection, opaque connect, inert Mitm/Detect poll
sinks, proxy dispatch, UDP inspect; mitm TLS-acceptor
delegation and inspect-stream poll_next saturating
accounting with log-once EOF) and
codex_windows_live_execution_semantics.ml (1,976 lines,
72 windows-sandbox-rs bodies: acl fetch/set-listing/
ensure-allow/grant, desktop shared legacy/private/
logon-SID/window-access, lib wait/capture/preflight,
no-reparse guard/open, proc-thread attr, stdio ensure/
bridge, resolved permissions, setup refresh roots/
payload/helper, spawn prep legacy context/security/ACL
rules, provisioning firewall allowlist/blocks/local-
policy, token caps entry order, uninstall legacy/
packaged/retained-tokens, wfp install/delete/remove/
transaction/user-condition/provider/sublayer/filter,
winutil flags, wrapper args/request, cwd junction,
managed-deny probe externs/load/path, conpty, runner
client send/ready/into-files/connect-timeout/transport,
unified-exec elevated/legacy/common, uninstall
firewall cleanup).  Host effects enter as injected
inputs at the upstream call boundary; live
listener/TLS/stream and Win32/COM/pipe/process
execution remains unverified on this Linux host
(platform_verified = false in both modules), not
claimed executed.  Deepened total now 67 + 28 + 55 +
95 = 245 of 245; remaining plan-only 0.  Selftest
asserts round-4 registries unique, subset of the 245
plans, disjoint from rounds 1-3, and rounds 1-4 cover
all 245 exactly.  Build: dune build -j2 (separate
workspace build dir, TMPDIR redirected) selftest exe
green; selftest 285 checks, all pass (278 + 7 new).

## Completeness deepening round 5: profile residual + proxy/launch (2026-12-24)

Census at 48f98f51 vs upstream 52baeae: 245 plan bodies deepened
(round 4), remaining plan-only 0; every non-test fn name in
network-proxy/src and sandboxing/src/launch.rs already in an
executable module. Exact-name residual was protocol profile:
permissions.rs 44 + permissions/{target,path_access,enforcement,
deny_read_validator,local_aliases,protected_targets} 18 = 62
bodies previously only renamed projections. Deepened 123 bodies
semantic 1:1 in three semantic-named modules each <= 2,000 lines:
codex_permission_profile_resolution_semantics.ml (1,987; resolve/
deny-matcher/glob/legacy/workspace-write/writable+unreadable
roots/local-alias/protected-target bodies, host_probe injected,
local_probe real Linux), codex_permission_profile_target_
semantics.ml (597; target.rs strict matcher/for_approved_command/
materialize/unreadable-with-context, DenyReadValidator,
compatibility/sorted tail; deepened registry = 62 unique),
codex_proxy_launch_decision_semantics.ml (1,486; certs.rs 42
managed-CA artifact lifecycle/trust-bundle/prune/DER/atomic-write
bodies previously census-name only, config.rs 18 settings
mutation bodies, launch.rs integrity_request; registry = 61
unique). Host crypto/lock/fs effects enter via ca_probe at the
upstream call boundary; macOS/Windows arms decision tables,
platform_verified = false. Build: dune build -j2 (separate
workspace build dir, TMPDIR redirected) selftest exe green;
selftest 290 checks, all pass (285 + 5 new). No commit/push
(integrator).

## Completeness deepening round 6: plan-only / network-proxy (2026-12-24)

Census at d4e47f60 vs upstream 52baeae: remaining plan-only 0
(round 4), but a fresh exact-name census of network-proxy/src
(845 non-test fn occurrences, inline #[cfg(test)] stripped)
found 57 occurrences / 56 unique names with no executable body
under the upstream name.  Deepened all 57 semantic 1:1 in
codex_network_proxy_residual_semantics.ml (1,691 lines,
semantic name, <= 2,000): proxy.rs 32 (reserved-listener
take-once/poison recovery, builder observer/standalone flag,
loopback-ephemeral reserve real Linux bind, windows managed
listener candidate order/fallback warnings/clamp, into_sandbox
_inputs CA-source gate, runtime_settings poison-clone,
set_env_keys, prepare_for_client incl. CA-bundle env arm /
attribution / loopback-port sort-dedup / windows ports env,
apply_to_env{,_for_snapshot,_for_environment,_for_optional_
environment}, restore{,_and_disable}_brokered_credentials,
remote_output_policy revision binding, mask/redact scope-
conflict arms, credential_environment_id precedence,
prepare_for_remote_environment TrustedBridge,
environment_proxy_addrs cache/scope/client-type/shared-ingress
arms, validate_config_update frozen-field order, replace_policy
local/non-local branch, stop_runtimes order), credential_
broker.rs 15 (discover_parent_credentials_for_environment
carried-identity gate, virtualize child/snapshot destination
arm, restore_and_disable_child_env marker rules,
child_alias_matches owner-set equality, host_protocols OR,
accepts_executor_output revision gate, mask_process_output,
restore_text longest-dummy-first, inject headers,
request_matches_hooked_host_alias, write_state poison
recovery, virtualize_env_var carried-dummy fallback,
brokerable trim/header gate, provider definitions github/
openai/configured order), windows_proxy_ingress.rs 7
(active_socks_addr, register_route SID collision loop,
is_running, ensure_socks_listener stopped/reserve/convert/
spawn order, spawn/run listener log line, random_restricting
_sid format), policy.rs 2 (parse_for_constraints /
parse_domain_for_constraints incl. bracket/IPv6 canonical/
glob-passthrough/parse-failure-empty), state.rs 1
(into_anyhow Display).  Host effects enter as injected inputs
at the upstream call boundary; windows ingress/managed-
listener and live listener/TLS/stream execution remains
unverified on this Linux host (platform_verified = false),
macOS arms are on_macos decision tables, likewise unverified.
Post-round census: 845/845 exact names present.  Build: dune
build -j2 (separate workspace build dir, TMPDIR redirected)
selftest exe green; selftest 295 checks, all pass (290 + 5
new, incl. real loopback ephemeral bind/take-once).  No
commit/push (integrator).

## Completeness deepening round 7: plan-only / network-proxy (2026-12-24)

Census at d302dd86 vs upstream 52baeae: remaining plan-only 0
(round 4) and exact-name network-proxy census 845/845 (round 6),
but the policy-decision/audit/transaction/lifecycle slice was
only reached through renamed projections (helper_stage_order
evaluate summary, proxy_windows_residual audit stubs) or stage
plans (peek_protocol).  Deepened 52 bodies semantic 1:1 in
codex_network_policy_audit_transaction_semantics.ml (1,515
lines, semantic name, <= 2,000): reasons.rs 9 constants +
network-policy-types as_str tables + HostBlockReason::as_str;
network_policy.rs 19 (audit constants, as_policy_protocol,
request new defaults, deny/ask{,_with_source} empty-reason
policy_denied fold, emit_block/allow/non_domain/policy audit
with ordered tracing field table, conversation-id precedence,
none/unknown fallbacks, observer event, audit_timestamp
RFC3339-millis, decider trait defaults reviews_requests=false
and decide_transaction=request_not_reviewable, Arc forwarding,
closure decider, evaluate_host_policy{,_for_dial} and
evaluate_for_transaction attribution/recheck-demotion/
policy_override/domain-audit/DialPolicy-authorization arms,
map_decider_decision source forcing); body_budget.rs 6
(reserve_in lease reuse + 5s capacity/closed errors,
is_amazon_event_stream, supported_transfer_framing,
content_length_matches, collect_body frame-after-trailers/
limit/geometric-capacity rules, retain); transaction.rs 5
(is_valid 64-lowercase-hex + MAX_BODY, supported_method,
requires_review short-circuit, evaluate ModeGuard
request_not_reviewable gate + non-domain audit, capture
origin/authority/host-header, unsupported-request framing
checks incl. content-length leading-zero, sha256 target/
length-prefixed sorted-header/body fingerprints, body restore
+ lease retain); brokered_tunnel.rs 2 (peek_protocol TLS
fragment loop + HTTP probe request-line rules incl. PRI *
HTTP/2.0, 250ms prefix/probe timeouts, 8192 cap, replay
prefix; forward_http_request upgrade/h2c header rewriting,
101 selection validation error wording, response cleanup)
plus http_proxy remove_hop_by_hop_request_headers with
Connection-token removal (supersedes the simplified
proxy_windows_residual projection); request_cancellation.rs 2
+ request_disconnect.rs 2 (OnceLock first-wins, guard
publish-on-abandon/disarm-on-complete);
connection_lifecycle 8 (scope cancel/shutdown order,
CancelOnShutdown biased select, listeners spawn/cancel/wait
first-error/shutdown order).  Host effects (stream reads,
upstream serve, tracing sink, clock, semaphore wait) enter as
injected inputs at the upstream call boundary; live
listener/TLS/stream execution remains unverified on this
Linux host (platform_verified = false).  ococ overlap
registered only: sha256_hex/normalize_host/
is_safe_for_authorization reused from existing occx modules
(copy-style, no ococ library linking).  Build: dune build -j2
(separate workspace build dir, TMPDIR redirected) selftest
exe green; selftest 300 checks, all pass (295 + 5 new).

## Completeness deepening round 8: plan-only / network-proxy (2026-12-24)

Census at 9834572f vs upstream 52baeae: remaining plan-only 0
(round 4) and exact-name network-proxy census 845/845 (round 6),
but runtime.rs (3,035 lines, the largest network-proxy body) was
only reached through fragments (attribution registry projection,
proxy_windows_residual blocked/domain summary, helper_stage_order
configured_host_decision, round-7 audit types).  Deepened 110
bodies semantic 1:1 in codex_network_proxy_runtime_semantics.ml
(1,870 lines, semantic name, <= 2,000): BlockedRequest::new +
violation log line (serde field order, execution_id skipped,
decision/source/port skip-if-none, serialize-error fallback);
ConfigState::new/with_platform_roots over state.rs
build_policy_state (brokerage default allowlist, transparent/
broker/mitm_ca gates, deny global-wildcard rejection, set compile
order), configured_host_decision (deny > review-demotion > allow,
numeric-host restriction arms), local_aws_signers gate;
StaticConfigReloader/StaticNetworkProxyReloader and
BlockedRequestObserver Arc/closure forwarding;
LocalBindingPolicy resolve/resolved_config; all
NetworkProxyState constructors (executor/remote-launch/static/
standalone/with_reloader family, broker configure on resolved
config, cached-broker swap), Clone cell sharing, Debug shape;
register/unregister/revoke/for_execution_token/
for_environment_id attribution (duplicate-token wording, revoke
on unregister), observer/span-validity/metadata setters;
bind_credential_broker_environment (complete-capture context,
disabled wording), install_config/revoke_file_credentials
unconditional revoke+signer refresh, every credential-broker
delegation in upstream order, prepare_credential_file gates,
inject_mitm_request_credentials original-header arbitration;
plaintext/current_cfg{,_with_brokerage_provenance}/patterns/
enabled reads, force_reload (queue kept, blocked_total NOT
preserved) vs reload_if_needed/replace_config_state (both kept),
failure keeps previous config with warn wording;
host_requires_review local-literal arm, host_blocked{,_with_
local_binding,_with_lookup} decision order (deny, explicit-local
allowlist incl. standalone/expansion arms, DNS-rebinding
fail-closed on error/timeout, Approved arm), record_blocked
200-cap FIFO + observer + telemetry/violation debug lines,
blocked_snapshot/drain_blocked, is_unix_socket_allowed (macOS
gate, absolute-only, allow-all, canonical fallback, invalid-entry
warn), method/upstream/local-binding/mode/mitm reads,
resolved_target_blocked review-IP arms, set_network_mode and
update_domain_list optimistic-retry loops (constraint context
wordings, mitm preservation, no-op when already listed),
evaluate_mitm_hook_request JWT-gate/alias arms,
bind_jwt_bearer_grant gate, host_mitm_requirement protocol OR;
free helpers host_resolves_to_non_public_ip, log_policy_changes/
log_domain_list_changes (case-insensitive dedup, added-then-
removed), domains_match_host_or_unscoped, is_explicit_local_
allowlisted (wildcard/glob refusal), unix_timestamp,
unix_socket_permissions_supported.  Host effects (DNS outcome
incl. timeout, clock, canonicalize, MITM construction, hook
evaluation, JWT binding, broker/cache ops, parent-env capture,
tracing sink) enter as injected inputs at the upstream call
boundary; live listener/TLS/stream execution and the macOS
unix-socket arm remain unverified on this Linux host
(platform_verified = false).  ococ overlap registered only: no
ococ network proxy; normalize_host/pattern sets/IP
classification reused copy-style from existing occx modules, no
ococ library linking.  Build: dune build -j2 (separate workspace
build dir, TMPDIR redirected) selftest exe green; selftest 305
checks, all pass (300 + 5 new).  No commit/push (integrator).

## Completeness deepening round 9: plan-only / network-proxy / launch accept (2026-12-24)

Census at 7e215033 vs upstream 52baeae: remaining plan-only 0
(round 4) and exact-name network-proxy census 845/845
(round 6), but http_proxy.rs (2,318 lines; 1,365 non-test)
was only reached through round-4 stream plans and one-line
residual projections (http_connect_accept =
enforce_https_decision ~allowed, validate_absolute_form_
host_header as normalize_host equality, json_blocked /
blocked_text_with_details / proxy_disabled_response fixed
strings, emit_http_* host-only).  Deepened 44 bodies
semantic 1:1 in codex_http_proxy_accept_semantics.ml
(1,847 lines, semantic name, <= 2,000): http_proxy.rs 24
(ConnectMitmMode, run_http_proxy{,_with_std_listener,_with_
listener}, http_proxy_service HTTP/1-only layer stack +
CONNECT dispatch, http_connect_accept duplicate-Host /
missing state/authority/host / disabled / request-review
vs dial-evaluate+enforce / mode+MITM-state+requirement
reads / brokered-HTTP limited exception / MITM-required
audit+record+warn / extension insertion order / 200 empty,
enforce_https_decision, http_connect_proxy peek dispatch
incl. opaque-in-limited refusal, mitm_connect_tunnel,
forward_connect_tunnel upstream selection + route/dial/
forward logs + error contexts, http_plain_proxy duplicate
Host / method read / x-unix-socket order / absolute-form
Host validation / disabled / review-transaction vs dial /
deny+MITM-Always+method+hooked-host blocks / credential
destinations before hook evaluation / injection /
reviewed-direct rule / hop-by-hop strip after metadata /
ResolvedTargetsDenied policy_denied / 502,
forward_request_credential_destinations OPTIONS "*" +
plaintext bare-host, proxy_via_unix_socket macOS transform
+ non-macOS refusal, client_addr, validate_absolute_form_
host_header scheme/typed-Host/host/port/default-port arms,
remove_hop_by_hop_request_headers Connection-token loop,
json_blocked + BlockedResponse serde order/skip-if-none,
blocked_text_with_details, proxy_disabled_response audit
endpoint override, internal_error, text_response,
emit_http_{block,allow}_decision_audit_event),
responses.rs 8 (PolicyDecisionDetails, text/json response,
blocked header/message/text renderings), socks5.rs 12
(SocksMitmMode, Socks5TcpConnection poll/local/peer/
extensions arms, emit_socks_block_decision_audit_event,
policy_denied_error).  Host effects (bind/serve, state
reads, decider, audit/record/tracing sinks, clock,
injection, upstream/unix serve, tunnel peek/forward/MITM)
enter as injected inputs at the upstream call boundary;
live listener/TLS/stream execution and the macOS
unix-socket arm remain unverified on this Linux host
(platform_verified = false).  ococ overlap registered
only: no ococ network proxy; normalize_host / audit as_str
reused copy-style from existing occx modules.  Verification
this round: new module parse + typecheck against stub
dependencies and the 5 new selftest checks run in an
isolated harness, all pass; full dune -j2 sandbox selftest
(310 checks expected, 305 + 5) NOT run -- an exec result
containing the existing selftest/dune content failed an
execution-risk check, so building/testing that content
needs explicit user approval first.  No commit/push
(integrator).

## Completeness deepening round 10: network-proxy SOCKS5 / launch-profile intersection (2026-12-24)

Census at b16bc685 vs upstream 52baeae: remaining plan-only 0
(round 4), exact-name network-proxy census 845/845 (round 6),
http_proxy.rs deepened round 9, but socks5.rs (1,238 lines;
899 non-test) was only reached through its round-9 tail
(SocksMitmMode, Socks5TcpConnection arms, emit/policy-denied)
and round-4 stream plans; and the launch/profile recheck found
protocol/src/permission_profile_intersection.rs (644 lines)
with no occx body at all (launch.rs and permissions.rs
resolution/target already deepened rounds 2/5, policy_
transforms intersection executable, but
intersect_effective_permission_profiles absent).  Deepened
18 bodies semantic 1:1 in two semantic-named modules each
<= 2,000 lines: codex_socks5_accept_semantics.ml (688;
socks5.rs 8: run_socks5{,_with_std_listener,_with_listener}
bind/convert contexts + limited-mode log + graceful serve,
socks5_proxy_service layer stack incl. UDP associator,
handle_socks5_tcp missing-state/invalid-host/disabled/
mode+MITM-requirement reads/brokered-HTTP limited exception/
evaluate-for-dial/MITM-mode selection/MITM-required block/
DialPolicy carry/opaque dial logs, connect_opaque_tcp
tcp-upstream tunnel vs target-checked direct, proxy_socks5_
tcp forward/MITM/DetectProtocol peek incl. opaque-in-limited
refusal + opaque dial logs, inspect_socks5_udp disabled/
limited/evaluate-host/payload pass-through; reuses round-9
proxy_state_ops/audit/record/policy-details and its emit_
socks/policy_denied bodies copy-style),
codex_permission_profile_intersection_semantics.ml (1,011;
permission_profile_intersection.rs 10:
PermissionIntersectionError Display,
intersect_effective_permission_profiles external/materialized
gates, network AND, Disabled/equal/unrestricted fast paths,
shared :minimal, inherited-metadata boundaries, :tmpdir
common-temp arms, deny matchers, :slash_tmp binding,
metadata-link sources, non-metadata optional refusal, legacy
enforcement grants, sort/dedup, glob-depth merge, per-path
intersection + inherited-read demotion + Linux metadata-link
escape refusal + keep-tmp/retained-write/root-rebind/
skip-missing arms, slash-tmp rebind and tail order;
bind_slash_tmp, is_metadata_name, normalize_policy platform-
defaults/macOS-alias/metadata-symlink/symlinked-restriction/
glob/special arms, entry_path, slash_tmp_root, physical_path,
effective_access, intersect_access; reuses round-5 entry/
policy/host_probe with real Linux local_probe).  Host effects
(listener bind/serve, state/policy reads, dial/forward/peek/
MITM stream, fs probes, resolve_for_enforcement) enter as
injected inputs at the upstream call boundary; live
listener/TLS/stream execution and macOS/Windows arms remain
unverified on this Linux host (platform_verified = false).
ococ overlap registered only: no ococ network proxy or
permission-profile algebra.  Build: TMPDIR=~/workspace/
occx-tmp dune build -j2 selftest exe green; selftest 315
checks, all pass (310 + 5 new; also confirms round 9's 310).
No commit/push (integrator).

## Completeness deepening round 11: MITM hook / connect-policy (2026-12-24)

Census at 02334041 vs upstream 52baeae: remaining plan-only 0
(round 4), exact-name network-proxy census 845/845 (round 6),
http_proxy.rs deepened round 9, socks5.rs round 10, but
mitm_hook.rs (1,581 lines; 929 non-test) was only reached
through renamed projections (proxy_upstream_policy config/
pattern/jwt summaries) and connect_policy.rs (520; 301
non-test) through dial-policy summaries.  Deepened 42 bodies
semantic 1:1 in two semantic-named modules each <= 2,000
lines: codex_mitm_hook_evaluation_semantics.ml (1,392;
mitm_hook.rs 32: config/compiled shapes, JwtHookBinding
Debug/PartialEq/active_grant/matches_guest, CompiledGlobMatcher
Debug/PartialEq/is_match with globset star/question/class/
alternate/backslash semantics and literal_separator for paths,
bind_jwt reclaim/digest/unambiguous-HTTPS-strip-only arms,
validate_mitm_hook_config full order + contexts,
compile_mitm_hooks real env/secret-file 64 KiB+trim,
evaluate_mitm_hooks first-match/environment-binding/alias-
digest guard, compile_with_resolvers, compile_injected_header,
hook/query/headers/path matching incl. single-value and
comma-glob rules, matcher compilation pattern:/literal:,
normalize host/methods/query-name, validate query/header/
strip/injected incl. User-Agent + placeholder denylist,
parse_header_name/parse_secret_file; globset error tail after
the upstream prefix approximated, registered in module header),
codex_connect_policy_dial_semantics.ml (349; connect_policy.rs
10: ResolvedTargetsDenied caused chain, DialPolicy new/
for_target root-dot + SOCKS5 IPv4-literal arms/authorization
fallback, TargetCheckedTcpConnector serve ProxyAddress bypass/
target-read errors/attempts bitmask/BLOCKED-only audit+record+
denied conversion, stream connect gate order + PermissionDenied
wording, allows_non_public_target local-binding/target-match/
host-blocked arms, is_non_public_target,
target_matches_non_public_addr).  Host effects (aws/body
validate+compile, guest placeholders, grant liveness, state
reads, audit/record sinks, TcpConnector/dial/DNS) enter as
injected inputs at the upstream call boundary; live TLS/MITM/
dial execution and macOS/Windows SystemDnsResolver arm remain
unverified on this Linux host (platform_verified = false).
ococ overlap registered only: no ococ network proxy;
normalize_host/is_safe_for_authorization/sha256/is_non_public_ip
reused copy-style from existing occx modules.  Build:
TMPDIR=~/workspace/.tmp-cache dune build -j2 (separate build
dir; shared _build locked by a concurrent track) selftest exe
green; selftest 320 checks, all pass (315 + 5 new).  No
commit/push (integrator).

## Completeness deepening round 12: proxy handle lifecycle (2026-12-24)

Census at e2da5070 vs upstream 52baeae: remaining plan-only 0
(round 4), exact-name network-proxy census 845/845 (round 6),
http_proxy.rs deepened round 9, socks5.rs round 10,
mitm_hook.rs + connect_policy.rs round 11, but proxy.rs
(3,620 lines; 2,161 non-test, largest network-proxy file) was
only reached through round-6 residual 32 bodies and
Codex_network_proxy plan projections (listener_plan_of_builder,
run_plan_of, env tables).  Deepened 95 bodies semantic 1:1 in
codex_proxy_handle_lifecycle_semantics.ml (1,990 lines, semantic
name, <= 2,000): proxy.rs 76 (ManagedProxyLaunch local/from,
builder default + 9 setters, build_for_executor/build_standalone/
build incl. observer install, local-binding resolution, Windows
unix-socket zeroing + shared-ingress selection, managed ephemeral
reservation, standalone override clamp + reserve_listeners bind,
runtime-settings from_config, PreparedNetworkRoute
from_portable_context/into_sandbox_inputs/from,
ManagedNetworkSandboxContext serde shape, ProxyRuntime
restricting-sid/wait/stop, LocalNetworkProxy accessors +
PartialEq, NetworkProxy Debug/PartialEq, builder/start_managed
stage-wrapped errors, local_runtime/require_local_runtime,
restricting-sid, current_cfg, credential-broker bind/revision,
remote_launch_config masking gates + broker-only structural
comparison + brokerage stripping + environment-policy compose +
ensures, remote_policy_decider scope/token/decider gates +
lifetime deny + post-Allow recheck, add_allowed/denied_domain,
prepare_for_client + apply/prepare family, child alias, restore/
virtualize text, remote_output_policy, scoped masking family
conflict arms, handle_unmasked, credential-broker environment
reads, environment_proxy_addrs cache/client-type/Windows route,
validate_config_update five ensures, replace_policy/
replace_config_state order, run refusals/disabled-noop/warning/
Windows route/reserved-convert-before-spawn, handle
noop/windows_shared/proxy/wait/shutdown/stop_runtimes/drop),
proxy/execution_scope.rs 5 (drop unregister,
wait_for_remote_policy_deciders, for_execution scope refusal +
fallback decider + managed-allowlist decider strip,
revoke_credential_files, prepare_credential_file gates),
environment_policy.rs 2, config.rs 10 (allow_local_binding/
allow_unix_sockets/domain entries, set_credential_broker_enabled
MITM restore, set/upsert domain entries, resolve_runtime +
clamp_bind_addrs with verbatim warnings), runtime.rs
LocalBindingPolicy resolve/resolved_config 2.  Host effects
(state delegations, bind/convert/spawn, Windows ingress, CA
bundle, decider, lifetime watch, tracing) enter as injected
inputs at the upstream call boundary; live listener/TLS/stream
execution and Windows/macOS arms remain unverified on this
Linux host (platform_verified = false); biased select modeled
as lifetime check before evaluation, registered in module
header.  ococ overlap registered only: no ococ network proxy;
env tables/apply overrides/socket_addr/CA-env/normalize_host
reused copy-style from existing occx modules.  Build:
TMPDIR=~/workspace/.tmp-cache dune build -j2 selftest exe green;
selftest 325 checks, all pass (320 + 5 new).  No push
(integrator).

## Completeness deepening round 13: MITM request forwarding (2026-12-24)

Census at b5e5c190 vs upstream 52baeae: remaining plan-only 0
(round 4), exact-name network-proxy census 845/845 (round 6),
proxy.rs deepened round 12, but mitm.rs (936 lines; 929
non-test) was only reached through the 587-line
codex_mitm_forwarding_engine summary shared with certs.rs (step
lists / decision fragments, no executable request pipeline).
Deepened 29 bodies semantic 1:1 in
codex_mitm_request_forwarding_semantics.ml (1,172 lines,
semantic name, <= 2,000): MitmState new/Debug/tls-acceptor/
inspect/max-body (external vs load-or-create CA, root store,
32 review-handshake slots, inspect=false, 4096),
MitmUpstreamConfig, MitmPolicyContext deny_hook (record + warn
+ blocked text), placeholders_match (JWT origin arms incl.
explicit :443, single-Host rule, HopByHopAuthority refusal,
guest binding; injected-header placeholder exact-single-value
arm), credential_destination (OPTIONS "*" -> "/"),
RequestReview Debug, MitmDialPolicy/MitmRequestContext,
PendingJwt::install (re-evaluate, Arc::ptr_eq binding, grant
live, header currency, else deny_hook), MitmPolicyDecision,
mitm_stream (extension extraction order + missing wordings,
normalize target host, mode default Full, upstream-proxy only
when allowed and no review, per-request vs tunnel dial policy,
HTTPS response hop-by-hop layer, review slot try-acquire +
10s handshake deadline + verbatim contexts, handshake/serve
error wrapping), handle_mitm_request (per-request review
before stripping, preserve signing/substitution headers,
Connection-nominated host/authorization marking, HTTPS request
hop-by-hop removal, ResolvedTargetsDenied -> policy_denied vs
warn + 502 mitm upstream error), forward_request (destination
before evaluation, JWT grant resolve + guest snapshot, SigV4
plan deny arm, URI authority rebuild, brokered inject -> strip
-> inject, HOST insertion, inspect wrap, substitution ->
signing -> tunnel DialPolicy extension, HTTP brokered forward
vs HTTPS serve_with_jwt, respond_with_inspection),
mitm_blocking_response, evaluate_mitm_policy (HTTP tunnel
destination validation, CONNECT 405, host mismatch 400,
authorization recheck, blocked record/warn, hook placeholder
gate, limited method clamp + opaque HTTP upgrade),
apply_request_credentials, respond_with_inspection,
inspect_body, InspectStream poll_next (saturating length,
error pass-through, log-once on end), request/response log
lines, extract_request_host, authority_header_value,
path_and_query, path_for_log.  Host effects (CA/root-store/TLS
handshake/serve, state record/host-blocked/hook-eval/inject,
transaction review, grant/sign/substitution, upstream serve,
tracing) enter as injected inputs at the upstream call
boundary; live TLS/listener/stream execution remains
unverified on this Linux host (platform_verified = false);
rama HeaderValue::to_str / Authority parsing / hop-by-hop
layer / Arc::ptr_eq approximations registered in module
header.  ococ overlap registered only: no ococ network proxy
or MITM; normalize_host, response/blocked shapes, hook
actions/evaluation, allows_method reused copy-style from
existing occx modules.  Build: TMPDIR=~/workspace/.tmp-cache
dune build -j2 (separate build dir) selftest exe green;
selftest 330 checks, all pass (325 + 5 new).  No push
(integrator).

## Completeness deepening round 14: standalone entry / remote config (2026-12-24)

Census at e700caca vs upstream 52baeae: remaining plan-only 0
(round 4), exact-name network-proxy census 845/845 (round 6),
mitm.rs deepened round 13, but main.rs (461 lines; 458
non-test, the standalone codex-network-proxy binary) was only
reached through round-4 plan records, config/standalone.rs
(245; 113 non-test) through three one-line fragments, and
remote_config.rs (289; 287 non-test) through renamed
projections.  Deepened 35 bodies semantic 1:1 in two
semantic-named modules each <= 2,000 lines:
codex_standalone_proxy_config_semantics.ml (1,923;
standalone.rs 6: Deserialize with metadata extensibility,
deserialize_document first-unknown-path collection, from_slice,
from_slice_strict required-constraints + trailing-data refusal,
normalize limited/hooks force MITM, build_state enabled ensure
+ constraint validation + ConfigState construction;
remote_config.rs 12: broker_if_enabled retained-projection
cache table, RemoteOutputPolicy new/accepts,
deserialize_normalized masking provider discard + Debug,
launch new/with_audit_metadata/for_execution,
from_effective_config MITM/CA/injection/hooks refusal arms,
enable_credential_masking, credential_masking_enabled,
into_network_proxy_config broker re-enable; plus the serde
shapes consulted: NetworkProxyConfig struct defaults +
deny_unknown_fields, constraints options, domain/unix-socket
permission maps with effective-entry precedence, credential
providers, MITM hook match/actions key sets, audit metadata,
camelCase remote/launch documents, real JSON parser/serializer),
codex_standalone_proxy_entry_semantics.ml (992; main.rs 17:
Args clap shape with linux/unix cfg arms as parameters,
parse_loopback_addr, readiness_io detached thread + oneshot,
stage_readiness/publish_readiness real staging file + fsync +
no-clobber hard link + TempPath guard, parse_config strict
switch + policy-socket ensures, connect_policy canonical/
mode/owner/peer-uid checks, SocketPolicy decide/reviews/
decide_transaction/ask with UDP + review-shape refusal,
32-slot semaphore, Destination JSON, 16-byte reply cap,
bool vs "allow_once", timeout classification, build_proxy
CA/ignore-env/readiness/review ensures + builder order,
StaticConfigReloader, main, run 1 MiB cap + contexts + linux
policy-session handshake + stage/run/publish/wait + lease
select).  Host effects (tracing init, ConfigState/MITM-hook
validation, build_standalone, proxy run/wait, local-runtime
addresses, peer credentials, policy/session stream IO, broker
create/configure, executor-output acceptance) enter as
injected inputs at the upstream call boundary; file reading,
readiness staging/publish, connect_policy filesystem checks,
argument parsing, JSON and the cache/semaphore tables execute
for real on this Linux host, live listener/TLS/stream
execution, the policy-session lease against a real controller
and macOS/Windows cfg arms remain unverified
(platform_verified = false); clap/serde error wording,
serde skip-field treatment, tempfile naming and SO_PEERCRED
approximations registered in module headers.  ococ overlap
registered only: no ococ network proxy; constraint validation
and domain-pattern inclusion reused copy-style from existing
occx modules.  Build: TMPDIR=~/workspace/.tmp-cache-sandbox
dune build -j2 --build-dir ~/workspace/.build-sandbox
selftest exe green; selftest 335 checks, all pass (330 + 5
new, incl. real readiness publish/no-clobber, real unix-socket
connect_policy checks and a full run entry over a temp config
file).  No commit/push (integrator).

## Completeness deepening round 15: state/secret/context/file (2026-12-24)

Census at 3a313988 vs upstream 52baeae: remaining plan-only 0
(round 4), exact-name network-proxy census 845/845 (round 6),
proxy.rs/mitm.rs/main.rs deepened rounds 12-14, but the
state/secret/context/file cluster was only reached through
bounds and surface fragments (credential-broker policy bounds,
upstream-policy constraint projections, request-policy header
fragments).  Deepened 33 bodies semantic 1:1 in two
semantic-named modules each <= 2,000 lines:
codex_proxy_state_secret_context_semantics.ml (1,904;
state.rs 6: build_policy_state brokerage-created proxy +
default allowlist + ensure order, validate_policy_against_
constraints full field order incl. allowlist expansion/
exact/subset arms, denylist expansion arms, unix-socket
subset, invalid_mitm_hook_configuration, validate_non_global_
wildcard_domain_patterns, into_anyhow, network_mode_rank, plus
NetworkProxyConstraints/PartialNetworkProxyConfig shapes;
secret_substitution.rs 7: preserve/body_substitution_headers_
supported identity/framing/event-stream/trailer/digest arms,
https_port/default_max_body_bytes, validate port/bindings/
placeholder/overlap, compile secret limit/placeholder
containment, apply HTTPS-port/original-header/reserve/collect
timeout+failure/trailers/content-length/search-work charge/
occurrence cap/overlap/expanded-limit/header rewrite, Debug
withholding secrets; aws_sigv4.rs ProxySecretSource validate/
resolve 2; context_text.rs 8: free_of_registered_values,
mask, redact_blocks block-end rewriting, mask_field,
identities budget/scoped-alias rules, mask_run borrowed/
redaction-marker/output-cap/rescan-expected, scan block-edge
merge + split-token refusal + overlap refusal, scan_field
known-value alias resolution + provider prefix scan +
configured check_context_matches; matching.rs
builtin_credential_candidate + ignored_credential_match 2;
process_output.rs CapturedOutput from_iter + mask 2 with
pipe/display views, alias split across runs, marker-once,
rescan-expected), codex_credential_file_route_semantics.ml
(779; file.rs mask_credential_file whole-file CRLF trim +
capture-group-1 extraction over a capture-tracking matcher on
the live-table regex AST, distinct/placeholder/output caps,
callback-after-validation; file_routes.rs Default/prepare
route count/bytes/bypass/scope/duplicate arms, revoke,
requires_tls, selected_authorization single-header/HTTPS/
safe-path/route-gated lookup/Bearer b64token/Basic field
rules/base64/sensitive flag).  Host effects (MITM-hook
compile/validate, body-budget reserve/collect, secret env/file
resolution, placeholder randomness) enter as injected inputs
at the upstream call boundary; constraint validation,
substitution, masking scans, UTF-8, capture extraction and
route table execute for real on this Linux host, live
listener/TLS/stream execution remains unverified
(platform_verified = false); HashSet Debug order (sorted),
HeaderValue to_str, Url/Uri split and regex leftmost-first
approximations registered in module headers.  ococ overlap
registered only: no ococ network proxy / credential broker;
domain sets, destinations, provider tables, broker state,
regex AST and body-budget header rules reused copy-style from
existing occx modules.  Build: TMPDIR=~/workspace/.tmp-cache
dune build -j2 --build-dir ~/workspace/.build-sandbox
selftest exe green; selftest 340 checks, all pass (335 + 5
new).  No push (integrator).

## Completeness deepening round 16: upstream connector / provider definitions (2026-12-24)

Census at 92726acc vs upstream 52baeae: remaining plan-only 0
(round 4), exact-name network-proxy census 845/845 (round 6),
runtime.rs deepened round 8, proxy.rs round 12, mitm.rs round
13, standalone/main round 14, state/secret/context/file round
15, but upstream.rs (383) + tcp_upstream.rs (133) +
system_dns.rs (62) + authorization_path.rs (64) were only
reached through plan projections / policy summaries, and the
provider-definition cluster (providers.rs 215, providers/
github.rs 171, providers/openai.rs 95, destination.rs 195,
replacement.rs 155) only through provider-shape summaries.
Deepened 73 bodies semantic 1:1 in two semantic-named modules
each <= 2,000 lines: codex_proxy_upstream_connector_
semantics.ml (upstream.rs 17: ToolCallAttribution call_id_for
address+protocol-default-http equality, ProxyConfig from_env
key order + attribution endpoint/call-id gates,
proxy_for_protocol secure https>http>all / plain http>all,
proxy_for_target non-public gate with private-IP upstream
exception, read_proxy_env trim/empty/invalid/non-http warn-
and-fall-through, proxy_for_connect secure selection +
attribution zip, UpstreamClient direct/from_env/tls-store/
macOS-unix constructors + new, serve -> serve_with_jwt None,
serve_with_jwt context/authority <unknown>, route log lines,
tool-call header strip + plain-HTTP attribution insert +
proxy extension, connect/response elapsed logs, JWT denied
response pass-through, OpaqueError vs "HTTP upstream request
failed" context, upstream_proxy_connector optional + custom
CONNECT header, build_http_connector layer stack order,
build_unix_connector; tcp_upstream.rs 2: from_str nonzero
port, connect disabled/self-tunnel/resolved-blocked/non-
public/private-exception/localhost/remote-DNS gates in order,
CONNECT request shape, peer-IP self-tunnel + missing-peer,
non-2xx refusal wording, 10s timeout bound; system_dns.rs 4:
ipv4/ipv6 family filter over OS lookup, TXT Unsupported
wording, lookup_name Windows absolute-name vs macOS verbatim;
authorization_path.rs 3: segment percent/dot/backslash/
semicolon safety), codex_credential_provider_definition_
semantics.ml (providers.rs 16: provider/source shapes,
github-then-openai table, dispatch, host-binding bypass/
matches_host/matches_hostname/requires_mitm/matches_request
incl. ConfiguredHosts delegation + https/default-443 arms,
context/binding/env key iterators, translate_standard =
github, shaped_dummy_value marker+22/alphanumeric;
providers/openai.rs 6 + github.rs 9: static tables verbatim,
dummy prefix/min-len, translate Bearer-contains vs Basic
base64 user/password + bearer/token scheme arms, request/
insert authorization, openai host binding dedup exact/exact-
hosts, github cloud pattern + enterprise hint validation/
cloud exclusion/invalidation arms; destination.rs 11:
scheme as_str/default port, parse_file_route size/HTTPS/
authority/path-safety wording, parse trim/scheme/wildcard/
userinfo-query-fragment/host/loopback-HTTP rules, wildcard
hostname, bypass, matches, requires_mitm/http, matches_
request scheme/port/safe-path/prefix-boundary; replacement.rs
5: replace_child_env_dummies resolution, GeneratedAlias
digest context ranges, Replacements add/masked NUL render
longest-span-wins + alias recording). Host effects (env,
connector/JWT/response serve, peer/upgrade, OS resolver,
dummy randomness, value_match_ranges, alias store) enter as
injected inputs at the upstream call boundary; live listener/
TLS/stream execution, macOS unix connector and Windows
lookup-name/env-case arms remain unverified on this Linux
host (platform_verified = false); rama ProxyAddress/
Protocol::is_http (http|https), url/Authority parsing and
HeaderValue validity approximations registered in module
headers. ococ overlap registered only: no ococ network proxy
or credential broker; normalize_host/IP classification/
trusted-host/base64/sha256 reused copy-style from existing
occx modules. Build: TMPDIR=~/workspace/.tmp-cache dune
build -j2 --build-dir ~/workspace/.build-sandbox selftest
exe green; selftest 345 checks, all pass (340 + 5 new). No
commit/push (integrator).

## Completeness deepening round 17: shell-command summary parsing (2026-12-25)

Census at 8175b317 vs upstream 52baeae: remaining plan-only 0
(round 4); a filename-mention sweep over the sandbox crates
found shell-command/src/parse_command.rs (2,787) named by no
sandbox module except the differential-goldens registry, and
shell-command/src/powershell.rs (291) only through plan
projections, while the credential-broker environment/registry/
configured cluster and brokered-tunnel/transaction bodies were
already deep (live-table / audit-transaction modules).
Deepened 46 bodies semantic 1:1 in two semantic-named modules
each <= 2,000 lines: codex_parse_command_summary_semantics.ml
(782; parse_command.rs 30: shlex_join NUL wording,
tokenize_powershell_command backslash normalization + reader
alias rewrite + shlex-rewrite refusal, extract_shell_command,
single_unknown_for_command, is_valid_sed_n_arg, sed_read_path
in-place/-n/range-script/candidate arms, normalize_tokens
yes/no/bash-zsh prefixes, connector contains/split/trim,
short_display_path build/dist/node_modules/src elision,
skip_flag_values/positional_operands flag-value + --flag=value
+ double-dash arms, first/single non-flag operand,
parse_grep_like -e/-f pattern + context-flag skipping,
awk_data_file_operand, python_walks_files marker table,
is_python_command, cd_target, is_pathish, fd/find query+path,
is_small_formatting_command head/tail/sed/xargs arms,
xargs subcommand/mutating classification, has/sed in-place
flag scans, drop_small_formatting_commands; powershell.rs 8:
UTF8_OUTPUT_PREFIX + prefix idempotence, extract flag table
order, plain-command lowering entries, pwsh $PSHOME-then-PATH
vs powershell.exe PATH-only discovery, availability argv);
codex_parse_command_summarize_semantics.ml (570;
parse_command.rs 8: summarize_main_tokens ls/eza/exa/tree/du/
rg/git/fd/find/grep/ag/cat/Get-Content/bat/less/more/head/
tail/awk/nl/sed/python arms with verbatim flag tables,
parse_shell_script formatting-drop + cd tracking + true/
simplify + single-command cmd attribution incl. pipe+sed-n,
parse_shell_lc_commands, parse_command_impl PowerShell
Get-Content read carve-out + connector parts + cd join,
parse_command consecutive dedupe + any-Unknown collapse,
simplify_once echo/cd/true/nl arms, is_abs_like/join_paths).
Host effects (which::which, $PSHOME cmd probe, Write-Output
availability probe) enter as injected inputs; no process is
spawned. Windows drive/UNC, $PSHOME and PowerShell-wrapper
arms remain unverified on this Linux host
(platform_verified = false; on_windows is a parameter);
shlex split/join, word-only scan, detect_shell_type,
extract_bash_command and PowerShell lowering reused copy-style
from existing occx modules, Get-Content alphanumeric modelled
ASCII + non-ASCII bytes, PathBuf join as string join,
registered in module headers. ococ overlap registered only:
no ococ command-summary parser. Build: TMPDIR=
~/workspace/.tmp-cache dune build -j2 --build-dir
~/workspace/.build-sandbox selftest exe green; selftest 348
checks, all pass (345 + 3 new). No commit/push (integrator).

## Completeness deepening round 18: windows identity / setup residual (2026-12-25)

Census at ffb78668 vs upstream 52baeae: remaining plan-only 0
(round 4); a function-name sweep over the sandbox crates
(linux-sandbox, sandboxing, execpolicy{,-rules}, shell-command,
network-proxy, windows-sandbox-{rs,service}, mxc-sandbox,
guardian-context, network-policy-types) found identity.rs
12/15 bodies absent by name (only a comment/step projection in
codex_platform_exec), setup.rs 7, setup_provisioning.rs 5 and
setup_provisioning/sandbox_users.rs 4 likewise. Deepened 42
bodies semantic 1:1 in codex_windows_identity_setup_semantics.ml
(1,386 lines, semantic name, <= 2,000): identity.rs 15
(sandbox_setup_is_complete{,_with_settings} short-circuit arms,
load_marker/load_users log-and-None, remove_sandbox_users_file,
decode_password base64+DPAPI+UTF-8 contexts,
logon_existing_sandbox_account strict read/parse/version/
username arms + LogonUserW domain/type/provider,
account_logon_error credential-mismatch codes 1326/1330/1907,
select_identity re-load arms, require_logon_sandbox_creds,
require_sandbox_account{,_with_setup} mismatch/repair/
registration/setup-once/re-verify sequencing,
run_automatic_setup listener retention + Unavailable-only
fallback, desired_offline_proxy_settings Preserve arm,
refresh_logon_sandbox_creds delete-first), setup.rs 18
(version_matches, offline_proxy_settings,
request_mismatch_reason wording, from_permissions/
uses_offline_identity, offline_proxy_settings_from_env,
proxy_ports_from_env BTreeSet + internal wire key,
loopback_proxy_port_from_url, profile_read_roots exclusions,
run_elevated_setup_with_proxy_settings registered-service arm,
run_elevated_setup_inner, elevated_provisioning_payload
command_cwd=codex_home empty roots, resolve_profile_roots{,_for},
expand_user_profile_root_for BTreeMap arms, profile_child,
filter_sensitive_write_roots), setup_provisioning.rs 5
(open_setup_log mode arms, configure_offline_sandbox_network
allowlist/blocks/WFP order + firewall error wrapping,
persistent_directory_policy grant/deny masks,
lock_persistent_sandbox_dirs verify-skip + legacy users
removal, lock_sandbox_bin_dir registered skip + protected
masks), sandbox_users.rs 4 (resolve_sandbox_users_group_sid,
ensure_local_group_member error-ignored, sid_bytes_to_psid,
random_password class slots + alphabet fill + shuffle). Host
effects (file/serde, debug/log sinks, DPAPI, LogonUserW, flag
reads, service/elevated provisioning, firewall/WFP, ACL
locking, profile enumeration, canonicalization, OsRng) enter
as injected inputs at the upstream call boundary; Windows
logon/DPAPI/ACL/firewall arms remain unverified on this Linux
host (platform_verified = false). Approximations registered in
module header (PathBuf backslash join, anyhow context model,
serde parse injected, canonical_path_key copy-style). ococ
overlap registered only: no ococ windows identity/setup code.
Build: TMPDIR=~/workspace/.tmp-cache dune build -j2
--build-dir ~/workspace/.build-sandbox selftest exe green;
selftest 351 checks, all pass (348 + 3 new).

## Completeness deepening round 19: shell detection / PowerShell AST parser (2026-12-25)

Census at 2ad1ffd2 vs upstream 52baeae: remaining plan-only 0
(round 4); a function-name sweep over the sandbox crates
(linux-sandbox, sandboxing, execpolicy{,-rules}, shell-command,
network-proxy, windows-sandbox-{rs,service}, mxc-sandbox,
guardian-context, network-policy-types, bwrap) found
shell_detect.rs 12 bodies absent by name (only renamed
detect_shell_type copies / fallback summaries) and
powershell_parser.rs 11 absent (only the embedded .ps1 asset),
plus 5 powershell_tree_sitter.rs helpers inlined under other
names. Deepened 48 bodies semantic 1:1 in two semantic-named
modules each <= 2,000 lines: codex_shell_detection_semantics.ml
(448; shell_detect.rs 27: ShellType/DetectedShell name,
is_powershell_exe, detect_shell_type file-stem recursion,
get_user_shell_path/get_user_home_path/get_user_path
getpwuid_r ERANGE buffer-doubling to 1 MiB + non-unix arm,
file_exists, is_inaccessible_windows_apps_powershell_path
component-after-WindowsApps arms,
targets_inaccessible_windows_apps_powershell canonicalize arm,
is_windows_sandbox_compatible_powershell_path exe gate,
get_windows_sandbox_compatible_powershell_path which_all order
+ fallback existence, get_shell_path user-shell preference,
get_zsh/bash/sh/powershell/cmd with verbatim fallback tables,
fallback_powershell_shell_for_windows_sandbox,
ultimate_fallback_shell, get_shell_by_model_provided_path,
get_shell, default_user_shell CODEX_POWERSHELL_PATH arm,
is_desktop_powershell_path Disk/VerbatimDisk-only prefix,
is_windows_image mapping validation,
default_user_shell_from_path windows desktop arm + macOS
zsh-first vs Linux bash-first order),
codex_powershell_ast_parser_semantics.ml (633;
powershell_parser.rs 14: parse_with_powershell_ast cache +
poison recovery, try_parse_powershell_ast_commands,
parse_with_cached_process spawn-on-miss/drop-retry-once,
encode_powershell_base64 UTF-16LE, encoded_parser_script over
the embedded asset, spawn argv/env-scrub + take stdin/stdout
kill-on-error, parse request-id monotonic + EOF/id-mismatch
wording, Drop kill_child, serialize_request field order,
deserialize_response deny-unknown-fields,
into_outcome ok-filter/unsupported/failed arms, kill_child;
powershell_tree_sitter.rs 7: is_allowed_named_kind verbatim
allowlist, push_inline_parameter_equals,
is_rejected_inline_parameter_character,
is_inline_parameter_token_separator, parse_single_quoted,
parse_bare_word, inline_double_dash_parameter_equals).
Host effects (getuid/sysconf/getpwuid_r, metadata/canonicalize,
which/which_all, env, File::open/CreateFileMappingW, parser
child spawn/stdio/kill) enter as injected inputs at the
upstream call boundary; cfg windows/macos/unix arms execute via
host flags; Windows/macOS/live-parser arms remain unverified on
this Linux host (platform_verified = false). Approximations
registered in module headers (PathBuf as string with Rust
file_stem/extension semantics, to_string_lossy identity,
serde_json error wording modelled, byte-wise char handling,
mutex as poison flag). ococ overlap registered only: no ococ
shell detection or PowerShell parser; base64/backtick tables
reused copy-style. Build: TMPDIR=~/workspace/.tmp-cache dune
build -j2 --build-dir ~/workspace/.build-sandbox selftest exe
green; selftest 354 checks, all pass (351 + 3 new). No push
(integrator).

## Completeness deepening round 20: network-proxy spec / shared launcher (2026-12-25)

Census at f11ebb90 vs upstream 52baeae: remaining plan-only 0
(round 4); every network-proxy/src and sandboxing/src function
name is present, but core/src/config/network_proxy_spec.rs
(698, the launch spec turning config + managed requirements
into a started proxy) had 10 bodies absent by name and
cli/src/shared_sandbox_launcher.rs (461, private stdio
supervisor giving each helper its own sandbox + proxy) was
absent (controller_eof/stdin/stdout, copy_output,
buffered_bytes by name). Deepened 33 bodies semantic 1:1 in
two semantic-named modules each <= 2,000 lines:
codex_network_proxy_spec_launch_semantics.ml (1,210;
network_proxy_spec.rs 25: StartedNetworkProxy proxy/decider,
enabled/credential_broker_enabled/proxy_host_and_port/
transparent_tcp/socks_enabled/configured_proxy_ports/
allow_local_binding/windows_sandbox_proxy_listeners disabled
defaults + HTTP-port reparse + distinct SOCKS port,
from_config_and_constraints hard-deny + SigV4-hook gate +
validate wording, start_proxy active-decider arms
(approval-off/hard-deny none, managed synthetic ask
not_allowed, caller decider retained) + Local/ExecutorOnly
hosting, executor_proxy, recompute_for_permission_profile,
environment_policy, for_environment/compose_environment_policy
disabled-profile/disabled-controller gates, owner ceiling
config, fixed-vs-expandable allowlist, saved grants +
protected-denial restore, routed validate wording,
mcp_network_policy owner/controller/direct arms, can_review,
require_ip_literal filtering, MXC can_route, review+hook
additional denials, with_exec_policy_network_rules stale-grant
fallback, apply_to_started_proxy, build_state_with_audit_
metadata, runtime_config broker-off-when-disabled,
build_config_state_for_spec, apply_requirements full field
order incl. shadowed-spelling deny injection,
allowlist/denylist expansion, managed_allowed_domains_only,
managed_sandbox_active, merge_domain_lists case-insensitive),
codex_shared_sandbox_launcher_semantics.ml (650;
shared_sandbox_launcher.rs 8: run supervisor dispatch/shutdown
state machine, controller_eof read-closed loop,
controller_stdin/stdout fifo/socket/other wording,
start_process validation order + host command shape +
pid/stdio take wording, copy_output credit semaphore +
post-exit buffered drain budget, buffered_bytes FIONREAD
conversion, send; Request/Start deny-unknown-fields decode,
ready protocolVersion 4/outputWindow 64/stdinWindow 1,
16 MiB message + 256-byte id bounds, strict base64 stdin,
stdinConsumed/stdinClosed, exited/error events, writer
JSON+newline). Host effects (ManagedProxyLaunch/start_managed,
executor build, replace_policy, ConfigState::new, MITM-hook
validation, compiled_network_domains, controller fd probe/
readiness, host-sandbox start, child stdio, FIONREAD) enter
as injected inputs; decisions/order/wording/credit and drain
arithmetic execute for real. Windows listener and macOS
seatbelt arms execute via parameters, unverified on this
Linux host (platform_verified = false). Approximations in
module headers (profile/constraints projections, serde error
text, HashMap order). ococ overlap registered only: no ococ
proxy spec or sandbox launcher; config/constraints/validate/
JSON/base64 reused copy-style. Build: TMPDIR=
~/workspace/.tmp-cache dune build -j2 --build-dir
~/workspace/.build-sandbox selftest exe green; selftest 357
checks, all pass (354 + 3 new). No commit/push (integrator).

## Completeness deepening round 21: windows sandbox mode / fs helper (2026-12-25)

Census at 9101c75e vs upstream 52baeae: remaining plan-only 0
(round 4, re-verified); a function-name sweep over the sandbox
crates (linux-sandbox, sandboxing, execpolicy{,-rules},
shell-command, network-proxy, windows-sandbox-{rs,service},
mxc-sandbox, guardian-context, network-policy-types, bwrap)
plus adjacent core/cli/exec-server sandbox files found
core/src/windows_sandbox.rs (509, 20 bodies absent by name
across all of occx), core/src/config/windows_sandbox_
config.rs (191, 6 absent) and exec-server/src/fs_sandbox.rs
(977, 10 absent) named by no sandbox module.  Deepened 46
bodies semantic 1:1 in two semantic-named modules each
<= 2,000 lines: codex_windows_sandbox_mode_setup_semantics.ml
(837; windows_sandbox.rs 21: startup/change/selection logging
with MXC-availability + backend tag order, local-binding
RequireTrue only for MXC on windows, legacy-check level
adaptation, from_config/from_features mode-over-features,
resolve/legacy mode with elevated > experimental/alias keys,
setup-complete cfg arms, prepare_elevated resolve+setup only
when incomplete then always refresh, provisioning_settings
disabled-spec default without touching ports, elevated/
legacy/refresh off-Windows bail wording verbatim,
setup-and-persist spawn_blocking join wording + persist edits
(windows.sandbox set, three legacy feature keys cleared) +
persist-failure wrapping, success/failure metrics names/tags
incl. double extract_setup_failure for the canceled-vs-failure
metric name and legacy preflight-failed counter, mode tag;
windows_sandbox_config.rs 8: require_mxc validation wording +
InvalidInput, configured vs effective-local type with
prefer_mxc override, prepare config MXC can_set gate +
feature-level selected mode + requirement fallback warning +
source-gated reported mode + type/level table, config_allows_
mxc allow_mxc=false / constraint / profile-binding gates,
windows_mxc_allowed_by_config managed-requirements >
feature-table denial > profile binding precedence),
codex_fs_sandbox_helper_semantics.ml (772; fs_sandbox.rs 17:
runner construction manager flags + macOS symlinked-home arm,
run read-only writable-bind downgrade gate order (linux,
read-only kind, non-legacy, can_drop, Managed Restricted),
prepare_command integrity check after transform,
sandbox_command root cwd retaining drive/share, relative
TMPDIR freeze against executor temporary directories with
mismatch/unresolvable wording + restore into helper env,
transform request shape + SandboxUnavailable/InvalidPolicy/
other error mapping, can_drop_writable_binds deny-entry
exceptions (glob/root) + /,/dev,/proc exclusion + closest
existing ancestor canonical identity, helper env allowlist
PATH/TMPDIR/TMP/TEMP + macOS __CF_USER_TEXT_ENCODING +
debug Bazel keys + windows case-insensitive SystemDrive/
SystemRoot/LOCALAPPDATA, run_command windows newline+flush+
stdout-take+drain+read+reap-before-response vs unix shutdown+
wait-with-output, empty-stdout wording, stderr drain 4096
retained cap, reap 2s join/kill timeouts + status/stderr
wording, spawn empty-command invalid vs cwd io error,
non-inheritable env stripping, ReturnError fallback, macOS
Explicit descriptor policy, io/json error codes -32603).
Host effects (dir creation, MXC probe, log append,
spawn_blocking, setup/refresh/provisioning, config-edit
apply, metrics, originator, transform, integrity checks,
helper pool, serde, temporary-directory discovery,
canonicalize, child spawn/stdio/wait/kill) enter as injected
inputs; cfg windows/macos/linux/debug arms execute via
parameters, unverified on this Linux host
(platform_verified = false).  Approximations in module
headers (profile/PathUri/exec-request projections, HashMap
env assoc order, lossy identity, stderr-drain thunk,
ExitStatus Display supplied, byte-wise metric-tag sanitize,
FeaturesToml::entries projection).  ococ overlap registered
only: no ococ windows sandbox mode/setup or fs-helper runner.
Build: TMPDIR=~/workspace/.tmp-cache dune build -j2
--build-dir ~/workspace/.build-sandbox selftest exe green;
selftest 360 checks, all pass (357 + 3 new).  No commit/push
(integrator).

## Completeness deepening round 22: guardian context composition/budget + reviewer metrics/elicitation (2026-12-25)

Census at e0da71f7 vs upstream 52baeae: remaining plan-only 0
(round 4, re-verified); a non-test function-name sweep over the
sandbox-adjacent crates (inline #[cfg(test)] bodies excluded)
found guardian-context/src/composition.rs (891, 13 absent by
name across all of occx), guardian-context/src/budget.rs (670,
12 absent), ext/guardian-reviewer/src/metrics.rs (736 incl.
tests, 13 production absent) and
ext/guardian-reviewer/src/elicitation.rs (211, all 8 absent)
named by no sandbox module.  Deepened 72 bodies semantic 1:1 in
two semantic-named modules each <= 2,000 lines:
codex_guardian_context_composition_budget_semantics.ml (1349;
composition 21: section delivery/content projections,
evidence_bytes/replace_text arms, has_root_conversation/
has_images/transcript_entries/has_native_agent_action,
compose_prepared sync-full/sync-delta/async/async-delta framing
verbatim, compose_sections stable position order 0-12 incl.
retained 2-vs-9 and images 9-vs-12 session arms, native-message
transcript splitting, scheduled-message/root/node-repl/
tool-description unsupported wording, pending-action-intro
forcing SyncFull, permission marker protection, transcript
image truncation observation, planned-action native call at 12
+ enclosing-call capture + encrypted-MCP flag, for_pending_action
function-call gate, into_annotated_user_inputs pending-intro
position gate + audio/output rejection, into_annotated_messages
coalescing + evidence-output append, delivery metadata
retained-start guidance + complete-source gating,
bounded_text_parts 9000-token/36KB UTF-8-safe parts,
user/content message shape; budget 28: metric names/boundaries,
request_token_bucket 20k steps + 256k cutoff inclusive,
effective_input_token_limit synthetic cap + percent clamp,
elastic section names/aliases, synchronous policy table,
selected_exec_tools gate, section_limits fallbacks (5000/1000/
0/900), total_minimum_tokens + validate ceiling wording,
limits new/with_max validation + display verbatim + decode
deny-unknown-fields, section_cost add_content arms +
measurements, section_costs adjacent-id merge,
has_budget_omission, estimate_input_tokens compaction
ciphertext framing + image 10k reservation with payload
subtraction, content/section/framing token arithmetic incl.
extra text-part framing, elastic_sender_text_entry_bytes),
codex_guardian_reviewer_metrics_elicitation_semantics.ml (523;
metrics 15: token_usage_delta clamping + budget-units drop,
tag tables/order, sanitize_metric_tag_value 256/unspecified,
emit order counter/duration/attempt/retry/TTFT/token
histograms, OpenAI-Apps-only MCP tool tag, context_changed/
turn_origin counter-only tags, retried attempt>1, token
histogram order + cached/non-cached clamping; elicitation 8:
form/url/other-mode/openai/user-verification arms, meta
request-type not-requested vs approval-kind/schema/tool_name/
tool_params decline wording verbatim, trimmed owned strings,
empty-params default object, synthetic mcp_elicitation id,
originating call id passthrough, decision accept/decline/
timeout/abort mapping + auto_review meta).
Host effects (prepare_sections, planned-action rendering,
native estimate/evidence-output, developer rendering, retained
omission_state, catalog window, telemetry sinks, timeout
instructions) enter as injected inputs; ordering, framing,
validation, wording and arithmetic execute for real.  No
platform arms; platform_verified = false per convention.
Approximations in module headers (content/response/section/
analytics/elicitation projections, serde_json escaping exact
for content items, omission_state as source texts, assoc-list
section map, byte-wise sanitize for non-ASCII).  ococ overlap
registered only: no ococ guardian composition/budget/metrics/
elicitation.  Build: TMPDIR=~/workspace/.tmp-cache dune build
-j2 --build-dir ~/workspace/.build-sandbox selftest exe green;
selftest 363 checks, all pass (360 + 3 new).

## Completeness deepening round 23: guardian reviewer execution/state + request/evidence (2026-12-25)

Census at 2eede08c vs upstream 52baeae: remaining plan-only 0
(round 4, re-verified); a non-test function-name sweep over the
sandbox-adjacent crates (separate *_tests.rs files excluded)
found ext/guardian-reviewer/src/execution.rs (209),
conversation.rs (103), review_state.rs (213),
approval_request.rs (310), settings.rs (131) and
node_repl_review_evidence.rs (317) production bodies named by
no sandbox module.  Deepened 51 bodies semantic 1:1 in two
semantic-named modules each <= 2,000 lines:
codex_guardian_reviewer_execution_state_semantics.ml (565;
execution 9: ReviewerRuntime submit_turn/next_event/
admit_context/interrupt/retry_at as host thunks,
start_review_turn Started-only + not-started wording,
wait_for_guardian_review timeout/cancel interrupt-drain
dispositions, matching-event admission, TurnComplete TTFT
clamp + last-error SessionFailed/retry_at, Completed response
with deny threshold, TurnAborted rollback, read-error discard,
event_matches_turn id + inner turn_id rules,
interrupt_and_drain_turn ignore-interrupt + skip-non-matching
+ admit + terminal drain + 5s timeout wording;
conversation 11: history, default, from checkpoint,
cursor/completed_review_count, reset_transcript fork
independence, admit_transcript without completion,
complete_review saturating count, checkpoint_with,
commit_snapshot, snapshot, take_history progress-preserving;
review_state 7: transcript_mode reset-on-compaction +
Full/Delta, record_transcript completed/admitted arms,
for_session reuse/fresh filter + compacted-fork default +
ephemeral take vs trunk clone + fresh_parent_checkpoint +
parent-compaction Forked seed, commit_snapshot
version-mismatch cursor reset, fork_snapshot, fork_history,
admit_node_repl_evidence marker/role/turn gate + sequence
max), codex_guardian_reviewer_request_evidence_semantics.ml
(822; approval_request 8: credential-safe Debug kind,
target_environment_id, guardian_scope incl. MCP connector,
command_assessment_action shlex_join,
guardian_assessment_action native-none + per-kind mapping,
guardian_reviewed_action incl. analytics additional-permissions
conversion dropping file_system keeping network.enabled,
guardian_request_target_item_id network-none,
guardian_request_turn_id network/permissions own turn;
settings 5: guardian_cyber_access_program Daybreak->Blue,
reviewer_tool_policy exact tool list + flags,
reviewer_permission_profile intersect-or-external-restricted,
restrict_reviewer_environment Ready-only legacy snapshot,
into_request restrict-all-environments + Never approval +
default collaboration + parent_response_id metadata +
guardian output schema on_start; node_repl evidence 11:
retained_bytes accounting, discard_images reclaim,
enable/image_capture_enabled, images code-mode dedup,
record text-join/bounding 6000-token tail reservation +
closing-tag escape, record_direct_images, record_response
sequence + oversized discard + image-first eviction +
pop-front, snapshot_since omitted arithmetic,
bounded_provenance 128-byte sanitize, text_input, snapshot
context Fixed budgeting).  Production deviation fixed:
Codex_guardian_session.guardian_truncate_text was prefix-only;
now upstream guardian-context truncate_text shape (prefix +
omitted-tokens marker + suffix at UTF-8 boundaries, marker
whole under tiny budgets).  Host effects (runtime submit/event
stream/interrupt, deadline/cancel/drain futures, analytics,
history capture, shlex/scope/intersect/schema transcriptions
reused) enter as injected inputs; no platform arms,
platform_verified = false.  Approximations in module headers
(Event/InitialHistory/PathUri/permission projections,
size_of constants, select-race flag modelling).  ococ overlap
registered only: no ococ guardian reviewer execution, approval
request, settings or node-repl evidence.  Build: TMPDIR=
~/workspace/.tmp-cache dune build -j2 --build-dir
~/workspace/.build-sandbox selftest exe green; selftest 366
checks, all pass (363 + 3 new).  No push (integrator).

## Completeness deepening round 24: guardian reviewer prompt/shadow (2026-12-25)

Census at 0d063003 vs upstream 52baeae: remaining plan-only 0
(round 4, re-verified; platform arms stay labelled unverified,
never fake-green).  A non-test function-name sweep over the
sandbox-adjacent crates found ext/guardian-reviewer/src/
approval_request_json.rs (252, all 4 bodies absent by name),
prompt.rs, instructions.rs, model.rs, planned_action.rs and
shadow_metrics.rs likewise absent, with context_mode.rs,
context_policy.rs, evidence_changes.rs, sender_evidence.rs,
session.rs, review_action.rs and the root-evidence task-local
half of deadline.rs named only by shallow summaries.  Deepened
49 bodies semantic 1:1 in
codex_guardian_reviewer_prompt_shadow_semantics.ml (1,546 lines,
semantic name, <= 2,000): approval JSON 4 (per-kind shape structs
in declaration order, skip-none omission, camelCase trigger keys
with cwd overwritten by the inferred native spelling,
environment_id appended last, action_for_review dropping only
the two MCP descriptions, sort-all-objects pretty rendering over
an exact JSON reader/renderer for the opaque projections),
prompt 5 (compose/compose_with_preparation host-prepare boundary
with Fixed budgeting + empty extras on the sync arm,
select_transcript full/delta + cursor accounting,
TranscriptMode::select generation/bounds fallback,
guardian_truncate_text), instructions 7 (conversation-history
prompt verbatim, followup reminder threshold arm,
reviewer_instructions retrieval-guidance append,
GuardianPolicyInstructions new/role/kind/markers/body with
template-only placeholder substitution and JSON-format
transcript instructions), model 3 (catalog min-priority with
Rust min_by_key last-equal-minimum, low-effort preference,
override/default/parent fallback arms), planned action 2
(per-kind kind selection, MCP tool-descriptions none arm,
elastic PlannedAction entry cap, for_mcp pretty/compact/
arguments-preview admission ladder with EvidenceLimitExceeded
wording), shadow metrics 8 (cohort start v2/v3 shared clock,
preparation_failed abort/timeout/preparation arms, finish
outcome/reason/elapsed mapping, report tags, drop cancellation,
pair record with live/shadow ordering + v3_ready, scope_tag),
context mode/policy 5 (labels, history-snapshot precedence,
checkpoint compatibility, reuse-feature gate, parent-compaction
legacy/independent none + reuse-unusable none + thread-owned
unusable wording), evidence changes 4 (sequence, subscribe
publish-receiver-publish, notify receiver-gated publish,
send-if-modified monotonic publish), sender exchanges 1
(local-only adjacency, assistant take, complete/incomplete
rendering), session 2, review action 1 (WriteStdin approval_id
freshness vs target item id), deadline 7 (root-evidence
task-local scope/restore, from_timeout/is_elapsed/cap/wait,
run_before_review_deadline deadline/work/cancel arms with a
still-pending none).  Host effects (prepare_context,
telemetry, checkpoint lookup, watch channel, task-local, clocks)
enter as injected inputs; no platform arms,
platform_verified = false.  Approximations in module header
(opaque JSON projections, PathUri strings, effort spellings,
explicit watch drop, select fairness, ASCII trim).  ococ
overlap registered only: no ococ guardian reviewer
prompt/shadow code.  Build: TMPDIR=~/workspace/.tmp-cache dune
build -j2 --build-dir ~/workspace/.build-sandbox selftest exe
green; selftest 369 checks, all pass (366 + 3 new).  No push
(integrator).

## Completeness deepening round 25: guardian reviewer pool/reporting/blocking/circuit (2026-12-25)

Census at 360a58cb vs upstream 52baeae: remaining plan-only 0
(round 4, re-verified; platform arms stay labelled unverified,
never fake-green).  A non-test function-name sweep over the
sandbox-adjacent crates found ext/guardian-reviewer/src/pool.rs
(376; requires_fresh_session/trunk/review_ephemeral absent by
name across all of occx), review.rs (391; servicing_turn/
start_shadow/record_evidence/run_with_pending_shadow absent),
reporting.rs (207; for_thread/clear_turn/record_* absent),
blocking.rs (149; start_turn/finish_turn absent) and
circuit_breaker.rs (102; clear_turn/record_denial/
record_non_denial/record_recent_review absent), with routing.rs
decide/cached_approval and retry.rs run_with_retry/
wait_before_guardian_retry named only by shallow summaries.
Deepened 52 bodies semantic 1:1 in
codex_guardian_reviewer_pool_reporting_semantics.ml (1,719 lines,
semantic name, <= 2,000): circuit breaker 5 (cyber-specialty
policy, clear, denial/non-denial recording, 50-review window,
once-only interrupt), blocking 11 (State/Interval turn union
accounting with saturating durations, completed-sample retention
across turn changes, finish metric, guard/turn drop), reporting
8 (turn-origin label mapping, tracking context with timeout
None-as-zero, started event shape, complete stamping
completed_at/decision_source=Agent with cached-approval clearing
it, metrics+analytics track order, denials store
get-or-init/clear-without-init, warning wording verbatim), pool
13 (session/request host records + fresh-session default, trunk
drop, prewarm race, shutdown order, serialized selection with
claim-before-validate, rollback snapshot fork, busy/incompatible
ephemeral fork, spawn/deadline/cancel outcome mapping,
rollback-before-permit-release, discard retirement), retry 2
(attempt/context/truncation accumulation, stale yield-only,
200ms exponential jitter backoff capped by deadline and
retry_at, wait telemetry), review 13 (host record + shadow
default, pending-shadow guard, evaluate prepare/started-event/
retry/async-approval validation with tracked vs inline cleanup,
host-deadline denial preservation, route counter, shadow
preparation-failed/finish, probe fields, warning/evidence/event
order, denial-limit interrupt with TooManyDenials), routing 3
(policy matrix, decide timer/blocking/task guards, full-access/
missing-action wording, contributor matrix, cached approval
validation/v2 fast-decision/non-denial recording).  Production
deviations fixed in codex_guardian_review.ml: blocking interval
durations could go negative (now saturating_duration_since),
circuit-breaker consecutive denials now saturate at u32::MAX,
run_with_retry assert now carries the upstream message
"guardian review must run at least once".  Host effects (spawn/
run/snapshot, task tracker, semaphore, clocks, sleep/yield,
telemetry/analytics, publish/interrupt, registry, shadow cohort)
enter as injected inputs; no platform arms,
platform_verified = false.  Approximations in module header
(synchronous future resolution with upstream select order,
scheduler ready-order flags for the async/shadow races, explicit
_drop for Drop, poison flag, one-slot extension store, opaque
projections).  ococ overlap registered only: no ococ guardian
reviewer pool/reporting/blocking code.  Per task instruction no
dune run this round; ocamlc -stop-after parsing green on the new
module, selftest and codex_guardian_review.ml; selftest gains 3
checks (372 expected, unverified until integrator build).
No commit/push (integrator).

## Completeness deepening round 26: guardian-v3 board/inbox/delivery/tools (2026-12-25)

Census at 2dd2123a vs upstream 52baeae: remaining plan-only 0
(round 4, re-verified; platform arms stay labelled unverified,
never fake-green).  A non-test function-name sweep over the
sandbox-adjacent crates found guardian-context and
ext/guardian-reviewer production names all present in sandbox
modules (rounds 22-25) bar shallow-summary helpers, while
ext/guardian-v3 was named by no sandbox module beyond its shadow
metric names.  Deepened 53 bodies semantic 1:1 in
codex_guardian_v3_board_inbox_semantics.ml (1,867 lines, semantic
name, <= 2,000): lib 5 (board_retrieval/board_instructions
trim-or-default strategy + review rules verbatim,
local_board_options/local_board guardian namespace,
delete_local_boards), sampling 1 (context_input guardian
namespace FunctionCallOutput over to_json_string_bounded),
delivery 6 (post_policy half-window min, evidence_item ordinal
gate + oversized routing, truncated_notification metadata-budget
wording, fit_record largest-text-first trimming with excerpt
fallback, text_fields per payload type, fit_text JSON-escape
aware shrink loop over truncate_middle_with_marker), feedback 4
(RootWorker-over-ActorReviewer selection, warn-and-None,
serialize_evidence pretty originals, Channel::from, render_board
type=board pretty bytes), conversation 2 (read_inbox delivered
gate, start ephemeral/shadow/persistent option mutations +
allowed-tool allowlist incl. guardian_board.submit_verdict +
post_policy wiring), inbox 18 (LiveDelivery new/from_cursor/
cursor/acknowledge/register/subscribers/append with
published-post retry dedup + subscriber snapshot before record +
out-of-order wording, InboxPost::evidence, Drop/close
unsubscribe-all, unsubscribe empty-channel removal, record_post
same-ordinal dedup, subscriptions_and_len/subscribed_channels
ThreadNotFound, set_subscription validate-on-subscribe +
new-channel flag, len, read_posts board/caller/range gates +
page-size 20 paging + window admission with has_more; cfg(test)
queued_posts stays test-registry), retrieval tools 8 (binding
namespace/identity gates + json-search pointer
/original/payload/arguments, for_fork fixed channels,
live-vs-fork subscribed/set subscription, tool_names
guardian_board allowlist, tools extension order, contributor
binding+replies, install capabilities-only), subscription tools
9 (names/table verbatim, template-derived specs retaining
limit/cursor or channel_name with required channel_name,
parallel only for list, handle 128 KiB argument cap +
response_byte_budget direct/code-mode, list_error 512-char cap,
list halving re-page loop, change response shape + budget gate +
description-on-new-subscription sort_all_objects).  Delegates
transcribed where executed: EvidenceCursor pending/acknowledge,
BatchInterruption/check_active, message-board validate_channel
(512-byte/control/edge-whitespace wording) and paginate
(base64url u32 cursor, limit cap 50), Page serialization.
Production deviations: none found in the overlapped surface
(no prior sandbox board/inbox pins existed; shadow inbox wording
and transcript truncation re-verified against upstream); the
only correction was inside the new module (LIVE_READ_TOOLS order
and Replies::name = guardian_board.submit_verdict verified
against upstream before landing).  Host effects (board storage,
thread spawn, registry, model catalog, uuid/clock,
spawn_blocking, tracing) enter as injected inputs; no platform
arms, platform_verified = false.  Approximations in module
header (synchronous async boundary, posting-lock flags, Weak
alive flag, explicit _drop, string identities, RawValue
re-render byte accounting, Display-string errors).  ococ overlap
registered only: no ococ guardian-v3 board/inbox code.  Per task
instruction no dune/git run this round; ocamlc -stop-after
parsing green on the new module and selftest, typing green
against the existing build objects (round-25 module compiled
alongside), and the 3 new selftest checks run green in a stub-
dependency driver (375 expected total, unverified until
integrator build).  No commit/push (integrator).

## Completeness deepening round 27: guardian-v3 actor/evidence/shadow (2026-12-25)

Census at b21ce32b vs upstream 52baeae: remaining plan-only 0
(round 4, re-verified; platform arms stay labelled unverified,
never fake-green).  A non-test function-name sweep over the
sandbox-adjacent crates found guardian-v3's board-facing half
transcribed in round 26, while actor.rs, evidence.rs, shadow.rs
and shadow_metrics.rs were named by no sandbox module beyond the
EvidenceCursor delegate and shadow metric names.  Deepened 55
bodies semantic 1:1 in
codex_guardian_v3_actor_evidence_shadow_semantics.ml (1,658
lines, semantic name, <= 2,000): actor 22 (PreparedReviewer
thread_id/finish with delivered+TrunkReused slot restore and
reservation release, is_persistent, shared_worker_for_feedback
cancelled-child arm, new, shutdown ThreadStop try-lock vs
ShadowRetirement deferred slot take + delivery/binding close,
binding cache + Cancelled/EvidenceUnavailable arms + post-count
OnceLock sharing, schedule_root_prewarm slot-empty gate +
run-until-cancelled debug wording, host_and_worker error mapping,
start TrunkNew, persistent_session biased terminated-vs-share
reuse + replies gate before kind mutation, fork compatible
snapshot/delivered vs fresh replay + DeliveryFailed, reserve
biased cancellation arms + active fork-point clone + main
checkpoint/snapshot-only-when-reused, subscribed_post_count,
retrieval, root_thread self-none, prepare persistent/reserve
dispatch, PreparedAssessment runtime/kind/prior/take/finish),
evidence 18 (request_id gv3 ordinal+sha256 channel key,
snapshot source_advanced/thread_id/cutoff/records, cursor
start/at_thread_ready paginated gate + initialization arms/
from_now/thread_id/position/capture/read_history/snapshot
session-meta header skip + ordinal checked-sub + selection,
pending containment + partition_point, acknowledge prefix/
complete/zero arms, selected inherited/compaction/user-order/
generated-context provenance/developer approved-action arms with
verbatim wording, without_image_attachments labelled-pair
consumption, review_original verified-answer/rollback arms +
image strip with empty-text drop + metadata order-only strip),
shadow 8 (enrollment sha256 bucket split + PendingStart initial,
IntakeGuard drop ptr-eq gate + IntakeStopped + retire, stop
Off+retire, retire cancel/reviewers/remove slots/spawn shutdown
+ worker drain, drain, on_config_changed stop vs Off->Pending
Restart, attach_shadow cancelled/unpublished gates + actor
retain/insert + enrollment counter once + prewarm/wake root arm,
start_shadow_if_needed child join/cancelled-replace arm + root
PendingStart gate + roots retain/insert + startup restart
routes gate + activate/attach/intake event names + failure
PendingStart restore + stopped metric + warn wording),
shadow_metrics 7 (stopped payload-limit stage/reason override,
failure_reason batch/codex-kind/json WriteZero/api status/
transport/rate-limit/stream/overloaded table, PayloadLimit
Display verbatim, BoardSize default 32MiB, check_capacity,
with_batch destination dedup + saturating bytes + preflight,
record histogram names/boundaries verbatim).  Delegates
transcribed where executed: ReviewPreparationError/
SessionDisposition/ShadowVariant/ReviewRetrieval spellings,
media-label tag predicates, EvidenceCursor pending/acknowledge
extended to full records.  Production deviation fixed in the
round-26 module: session_kind collapsed TrunkNew/TrunkReused
into Kind_other and conversation_kind was immutable, making the
finish/persistent TrunkReused transition inexpressible; now
verbatim and mutable.  Host effects (thread manager/thread
lookup, conversation start, fork snapshot, thread store,
extension data, config/settings/activate, metrics, tracing)
enter as injected inputs; no platform arms,
platform_verified = false.  Approximations in module header
(synchronous async boundary with biased ready-flags, TaskTracker
spawn queue run FIFO on wait/drain, Weak alive flags, explicit
_drop, string identities, typed error projections).  ococ
overlap registered only: no ococ guardian-v3 actor/evidence/
shadow code.  Build: TMPDIR=~/workspace/.tmp-cache dune build
-j2 --build-dir ~/workspace/.build-sandbox selftest exe green;
selftest 378 checks, all pass (375 + 3 new).  Remaining
guardian-v3: host, housekeeper family, persistent; next sweep
candidates guardian-v2 async_scorer and core guardian.

## Completeness deepening round 28: guardian-v3 host/housekeeper/persistent (2026-12-25)

Census at d7902028 vs upstream 52baeae: remaining plan-only 0
(round 4, re-verified; platform arms stay labelled unverified,
never fake-green).  Rounds 26-27 left guardian-v3's host.rs,
housekeeper.rs, housekeeper_sampler.rs, housekeeper_transport.rs
and persistent.rs named by no sandbox module beyond type shapes.
Deepened 69 bodies semantic 1:1 in two modules (each <= 2,000
lines, semantic names): codex_guardian_v3_housekeeper_semantics.ml
(1,919 lines, 23 bodies: housekeeper 7 new/cursor/route_next with
catalog paging, batch byte accounting, route/description
validation, shadow-size preflight, append+acknowledge ordering,
routing_schema, BatchInterruption during/Display, check_active;
sampler 10 prompt/fixed-token accounting, account_changed,
telemetry recorders, longest-fitting-prefix sample search,
sample_reply retained-history eviction + retry loop, request
metadata stripping, read_response retain/invalid arms, commit;
transport 6 PendingResponse drop, new owner/auth-scope selection,
start_batch, retry_after_failure 401-recovery/5xx/429/retryable
table with MAX_SAMPLING_RETRIES=2, stream owner checkpoints,
guardian headers/metadata, socket reuse, websocket cooldown and
hard-error arms, HTTP fallback, retry_after) and
codex_guardian_v3_host_persistent_semantics.ml (1,216 lines, 46
bodies: persistent 28 retrieval rules, render budget/prefix,
PreparedAssessment arms, Pending drop, ShadowMail review
encrypted/budget/register-before-send/acceptance arms, Replies
name/new/verdict_spec/register/submit with raw-assessment slicing,
mark_delivered, fail/stopped_outcome, observe_event/observe,
session_failure, transcript latest_for_mail ordering, has_unread/
unread, ToolExecutor arms; host 18 install/install_shadow
contributor registration, enabled shadow gate incl. in-memory
board requirement, message_board_in_memory, BoardSettings live/new
storage+retrieval selection, route_pending_history wake-and-wait,
tree_delivery reuse/replace, reviewer, activate cursor/board/
publication/worker intake loop with flush-live-only, snapshot
skip arms, lazy housekeeper + shadow size, drain, metrics/warn on
failure, thread start/ready/stop and turn start/item/stop/abort
contributors, wake_worker coalescing).  That completes every
production file of ext/guardian-v3.  Production deviations: none
found in the overlapped surface (round-26/27 board/inbox/actor
pins re-verified against these callers; the typed
BatchInterruption is preserved in the new module where round 26's
append delegate kept only the context string).  Host effects
(thread manager/store, board storage, model catalog, provider
auth, websocket/HTTP streaming, telemetry, clocks, uuid, tracing)
enter as injected inputs; no platform arms,
platform_verified = false.  Approximations in module headers
(synchronous async boundary, capacity-1 wake queue drained by
route_pending_history/task wait, account-changed ready flag, Weak
alive flags, explicit _drop, string identities, typed error
projections, host-supplied original JSON text).  ococ overlap
registered only: no ococ guardian-v3 host/housekeeper/persistent
code.  Build: TMPDIR=~/workspace/.tmp-cache dune build -j2
--build-dir ~/workspace/.build-sandbox selftest exe green;
selftest 381 checks, all pass (378 + 3 new).  Remaining
guardian-v3: none; next sweep candidates guardian-v2
async_scorer and core guardian.  No commit/push (integrator).

## Completeness deepening round 29: guardian-v2 async-scorer small files (2026-12-25)

Census at de4f3ea3 vs upstream 52baeae: remaining plan-only 0
(round 4, re-verified; platform arms stay labelled unverified,
never fake-green).  Round 28 completed guardian-v3 production and
named guardian-v2 async_scorer next; a non-test function-name
sweep found its small files absent by name across sandbox modules.
Deepened 50 bodies semantic 1:1 in
codex_guardian_v2_async_scorer_semantics.ml (1,958 lines,
semantic name, <= 2,000): lib install 1 (async scorer before sync
reviewer), coverage 2 (background_scoring_allowed short-circuit,
scores_tool adaptive gate + sandboxed-exec escalated-only arm),
action render 1 (parse-or-string, arguments wrap, tool insert,
recursive sort, pretty + byte-budget reject wording), config 8
(resolve provider arm with reuse-parent-compaction forced off vs
effective-config arm with transcript-mode stamp, elastic carry and
live-flag legacy loader; explicit classifier model; classifier/
model defaults fill-only with basis-points threshold and
transcript source spelling errors; policy_for_model;
from_overrides validation order and wording, legacy 0.8 vs
default 0.5 threshold, bounded tokens, entry-vs-transcript caps;
render_classifier_instructions extra-policy join, placeholder or
Security Policy append, output-contract suffix rule, truncation,
JSON provenance last; bounded_tokens), score 12 (pending expiry
with wrapper discount and subscribe-before-check, observe/
js/invalidate/oversized/finish, publish strictly-newer,
fail_closed invalidate-first and tie-winning action_risk 1.0,
clear, inspect lag/discount/unscored-failure window), trusted
skills 4 (roots, canonical containment + 512-byte + file gates,
16/2048 bounded dedup record, sorted into_paths), truncation 3
(omitted/truncated aggregation, counter + original/retained/
omitted histograms, extend), wrapper_lag 5 (code-mode parent
lookup, direct exec wrapper capture, 256 cap, finish newest,
pending/get/discount), probe_shadow 2 (capture scope spelling,
sanitized tags, counter/histogram then log-only event fields),
parent_compaction 2 (independent none, thread-owned RequiresSync,
legacy unusable omission vs oversized still failing, wire-byte
hard bound), request 2 (prepare_retained admission order with
cursor/snapshot consistency, elastic reserve/enforce accounting,
take-history only after admission; fits_reset_limit oversized
fresh-growth anchor), startup 4 (decisions sampler staging URL +
telemetry-only failure, api-key env/provider/runtime/saved arms,
implicit-key padding/fedramp rejection via injected predicate,
sampler_config provider/catalog arms, cleared parent window,
quote/agent-identity/max-input derivation), trusted_tools 4
(orchestrator fast path, canonical home gate, connector plugin
search vs user-config equality, plugin manifest/declaration
home-ownership, config source).  Production deviations: none
found in the overlapped surface (policy review_mode, JSON
sort/pretty and guardian truncate delegates re-verified; the
truncate delegate returns a truncated flag the fragment body
discards, matching upstream).  Host effects (registry, config
layers, catalog, filesystem, metrics/tracing, watch, auth,
environment, sampler setup/finish, elastic enforcement) enter as
injected inputs; no platform arms, platform_verified = false.
Approximations in module header (max_int saturation, float
sampled_at, opaque authorization/policy/elastic projections,
ASCII trim, JSON lexeme equality, injected fedramp predicate and
bundled instructions).  ococ overlap registered only: no ococ
guardian-v2 async scorer code.  Build: TMPDIR=
~/workspace/.tmp-cache dune build -j2 --build-dir
~/workspace/.build-sandbox selftest exe green (toolchain vanished
mid-round, restored via occx-toolchain/restore-toolchain.sh);
selftest 384 checks, all pass (381 + 3 new).  Remaining
guardian-v2: approval, classification, conversation, decisions,
extension, metrics, observation, sampler family, transcript,
sync_reviewer; next sweep candidates those files, then core
guardian.  No commit/push (integrator).

## Completeness deepening round 30: guardian-v2 lifecycle/decisions (2026-12-25)

Census at b518119a vs upstream 52baeae: remaining plan-only 0
(round 4, re-verified; platform arms stay labelled unverified,
never fake-green).  Round 29 named the remaining guardian-v2
files; deepened 50 bodies semantic 1:1 in
codex_guardian_v2_lifecycle_decisions_semantics.ml (1,593 lines,
semantic name, <= 2,000): metrics 9 (sampler_failure_reason full
Api/Transport taxonomy with HTTP status buckets, never error
messages as tags; record_classification probe-first + failure
warning before metrics-absent return; risk/fast-decision
counters; section costs with ceil(bytes/4) estimated tokens and
shared boundaries; request tokens existing/new/total with
token_bucket only on total; decisions comparison outcome,
failure reason, and comparison with skipped-vs-failure arms,
cancelled-as-superseded, latency only for paired successes,
agree/disagree/unavailable), transcript 9 (default async profile
2000/1000/10000/10000/40, sources tool-calls+outputs, images on;
collect_with_retained profile/elastic selected-exec gating and
image input shape; select full-vs-delta by cursor; compose
presentation + retain-native only without elastic;
SnapshotHistory delegates), extension 9 (thread-start gate
order: guardian-approval feature, explicit-provider model
suppression, resolve warning, scoring/background gate, sampler
setup warning wording, image capture, sampler replace, catalog
only when starting, backend install, decisions replace/insert
gates, config/evidence/enabled inserts, prewarm only when
starting; thread-stop, local skill trust start/discovery/
invocation, tool start/finish, install/install_local_skill_trust
registration order), decisions 11 (credential from/source
generation/resolve with generation pin + implicit-key validity;
task drop abort+unregister and finish; sampler new blank-key
refusal, runtime-auth binding only for OpenAI URL with context,
sensitive-header protection, 16 slots; start comparison setup
shape validation; spawn capacity-16 oldest eviction, permit
failure as transport, 6s deadline as timeout; request auth/
runtime/provider/bind/header/post order, non-2xx HTTP error,
16KiB response bound, parse; request_body reasoning/compaction
omission, role/content/phase preservation, user data-image
8MiB bound with detail cleared, unsupported image/audio/item;
parse_answer single guardian_risk choice low/high),
sync_reviewer 11 (thread start internal skip + config/tasks/
blocking/pool init, pool spawn register-before-cancel-check
with "Guardian is stopping"/manager wording, ephemeral-forked,
internal guardian session/thread source, isolation, tool policy
plus conversation-history tools extension and namespaced
search/read tools; thread-ready prewarm gates in upstream order;
thread stop pool shutdown; turn start/stop/abort blocking +
denial clearing with completed/aborted; install registration;
conversation-history phase, 4000 default output tokens,
parent-absent empty tools, stored-tools read; reviewer config
clone with retries 1, post-turn compaction 0, skills/memories/
history-notes/notify/developer-instructions off, token budget
explicit default, approval never, permission-profile and MCP
clear error wording, feature disable list with Apps-kept-when-
history-tools and async-compaction-kept-without-guardian-
provider exceptions, still-enabled warning, feature keys
verified against features crate: multi_agent/guardianv2/hooks),
mod/authorization wiring 1 (module order, ScoreAuthorization
re-export).  Production deviation fixed:
codex_guardian_v2_async_scorer_semantics decisions_error carried
only the six startup arms from round 29; completed to the full
12-arm taxonomy with verbatim Display wording (incl. Http
status).  Host effects (metrics/tracing, section registry,
stores, sampler/backend, auth, HTTP, task executor, ThreadManager,
pool) enter as injected callbacks invoked in upstream order; no
platform arms, platform_verified = false.  Approximations in
module header (integer-ms durations, opaque credential/auth
projections, synchronous async resolution with explicit
timeout/cancel outcomes, ASCII trim, JSON lexeme equality).
ococ overlap registered only: no ococ guardian-v2 lifecycle,
decisions-comparison or sync-reviewer code.  Build: TMPDIR=
~/workspace/.tmp-cache dune build -j2 --build-dir
~/workspace/.build-sandbox selftest exe green; selftest 387
checks, all pass (384 + 3 new).  Remaining guardian-v2:
approval, classification, conversation, observation, sampler
family; next sweep candidates those files, then core guardian.
No commit/push (integrator).

## Completeness deepening round 31: guardian-v2 approval/classification (2026-12-25)

Census at 5d73a4f3 vs upstream 52baeae: remaining plan-only 0
(round 4, re-verified; platform arms stay labelled unverified,
never fake-green).  Round 30 left approval, classification,
conversation, observation and the sampler family; deepened both
whole files semantic 1:1, 50 bodies in
codex_guardian_v2_approval_classification_semantics.ml (1,356
lines, semantic name, <= 2,000): approval.rs 26 (decide
dead-manager/missing-thread/missing-config deferral arms;
decide_request full-access and user/policy ask gates,
explicit-classifier lookup always awaited, base store-or-resolve,
review-scope model, guardian-config LazyCell forced on deref,
loader-vs-policy_for_model initial policy, explicit-provider
disable_scoring + config-requirements constrain under sampling
slug, live-requirements harden, mode out_of_scope/disabled/
adaptive gates + adaptive counter, reason selection fresh >
policy > serving (false allows) > cached (success allows,
pending kept) > scoring_failure, async-approval
subscribe-before-check wait loop, route metric
serving/async_fallback/required_sync, synchronous dispatch with
async race suppressed for serving assessments; cached_evidence
missing-cache readiness, inspect-current sampling-model gate,
action_for_review MCP description drop + pretty+1 <= tokens*4
fit, history/live-policy/inspect order, readiness, oversized,
non-legacy compaction sampler/compaction gates, initial-CUA
js/browser_js node-repl exactly-one gate with silent Policy
live arm, permissions/authorization arms, second live-policy +
inspect, score-age histogram, second oversized, retained-
completeness Policy arm, lag histogram, verdict arm order
unscored-failure/missing/lag+fallback-counter/unscored/
authorization/tool-ordering/live-adaptive-silent-Policy/
low-risk context zip/elevated/NaN-invalid), classification.rs
24 (pending-score construction, biased metadata race with
post-metadata expiry recheck, superseded record-only early exit,
root-snapshot fail-closed, local-then-root trusted skills,
root authorization rewrite, PlannedAction Command section +
elastic/fixed budgeting, four-coordinate review-fragment filter
+ truncation extend, PreviousReviews-gated retained/answers/
context-input collection, context-build fail-closed + warning
wording, review-model provider/policy-config/parent gate,
model-messages/policy/extra instructions render, uuid sampling
request, conversation request, prepare classifier-turn/
decisions-start-or-skipped/spawn order, biased score race with
closed-channel superseded, responses-duration stop point,
decisions skipped superseded/preparation_failed, high/low/
invalid output parse, SecurityRiskScore build, active/current
currency gate with root-evidence error arm, publish
strictly-newer + info fields + risk metric + persist-unless-
ephemeral warn, fail-closed-on-error final record + duration/
outcome/analytics, tail truncations-on-success, superseded
decisions drop, accepted-only baseline, failure warning,
decisions finish vs unavailable comparison counter).
Production deviation fixed: codex_guardian_review
guardian_review_reason carried only Policy/FreshRequired;
completed to the full 10-arm upstream taxonomy incl. serde-other
Unknown (pool-reporting copy already matched).  Host effects
(thread manager/stores, catalog, policy loader/requirements,
conversation backend/watch, history, sampler presence,
authorization snapshot, metrics/tracing/analytics/warnings,
reservation prepare, spawn, decisions sampler, rollout append,
clocks, uuid) enter as injected callbacks invoked in upstream
order; no platform arms, platform_verified = false.
Approximations in module header (synchronous async boundary
with biased expiry-first select and post-metadata recheck,
pending async approval as thunk returning None, integer-ms
durations, float sampled_at, opaque ModelInfo/Config/
requirements/permissions/evidence projections, authorization
equality by host identity).  ococ overlap registered only: no
ococ guardian-v2 approval/classification code.  Remaining
guardian-v2: conversation, observation, sampler family; next
sweep candidates those files, then core guardian.  Build:
TMPDIR=~/workspace/.tmp-cache/sandbox-r31-134307 dune build -j1
--build-dir ~/workspace/.build-sandbox-r31-134307 selftest exe
green; selftest 390 checks, all pass (387 + 3 new).  No
commit/push (integrator).

## Completeness deepening round 32: guardian-v2 conversation/observation/sampler (2026-12-25)

Census at 15033a94 vs upstream 52baeae: remaining plan-only 0
(round 4, re-verified; platform arms stay labelled unverified,
never fake-green).  Round 31 left conversation, observation and
the sampler family; deepened 50 bodies semantic 1:1 in
codex_guardian_v2_conversation_observation_sampler_semantics.ml
(1,917 lines, semantic name, <= 2,000): conversation.rs 14
(backend new/install/retire/stop/is_current/matches, for_review
read-only matching cache with older-revision retained backend,
for_action yielded-cell sharing action accounting without
installing the thread cache + delayed-tool turn preservation,
for_selection fresh score/history with shared admission capacity
and action state, is_active, reserve atomic observe+admit with
QueueFull at 16, validate_authorization active/generation/
expiry/root-evidence arms, prepare pending-score attach,
reuse-key + strictly-older history fork, fresh-token anchor,
reset-limit fallback to fresh state only with history,
InputTooLarge, section-cost/request-token metrics; prepared run
subscribe, authorization + history-superseded score-contribution
gate, truncations take, usage attach, biased sample select,
commit only on current authorization + active + generation,
strictly-newer history replace, permit released after commit),
observation.rs 12 (score_tool wait-poll gate, sampler/config/
backend store gates, is_js_execution node-repl/codex_apps
resource-uri js rule counted before policy gates, config-missing
clear, serving-assessment observe+invalidate, probe capture,
explicit-provider catalog-recovery early lookup with
background_scoring_allowed + retry-catalog spawn, classifier
model error clear+warn, scoring-config model fallback, policy
constrain under explicit provider, scoring-disabled enabled-flag
clear, scope MCP > multi-agent > tool, wrapper-mode catalog
other_tools, transparent exec wrapper gate, unscored
ignore-current/age/invalidate with with_additional_permissions
invalidation, reserve queue-full fail-closed + sampler failure
reason, thread-context failure invalidate + warning wording,
live-reviewer skip, permitted recheck invalidate+clear, enabled
set, classifier-defaults failure, image capture, compaction
error outcome/reason mapping incl. RequiresSync skipped +
invalidate, action render oversized mark vs serialization warn,
evidence/root/permissions capture order, classification spawn),
sampler.rs 11 (compaction-hash compatibility, new, catalog
ensure, background retry singleflight, max-input/prewarm,
auth-owner only without provider auth, prepare_setup empty
developer tools + instructions + compaction with stable ids,
finish_input id assign + saturating token count, assign_item_ids
once, execution request defaults verbatim incl. tool_choice none,
reasoning all_turns, prompt-cache guardian-v2:<thread>, cyber
program inherit gate, sample_retained remaining-token budget,
metadata unzip, quote-replies replace/restore, encrypted-content
include, telemetry, metadata zip with None tail), telemetry.rs 7
(accept success outcome, drop attempt histogram boundaries +
retry_outcome tags, new, undelivered superseded-vs-cancelled,
record_result first-wins, deliver telemetry carry + failed-send
undelivered, record_retry), response.rs 5 (new, next with
terminal-usage recording, reuse, drop interrupt cancel deadline
+1s vs HTTP close + drain until Completed/error + lease reuse,
record_terminal_usage completed/incomplete attribution spawn),
LunaSamplerError Display 1 (all nine arms verbatim).
Production deviations fixed in the new module's projections:
round-29 prepared_request flattened section_costs to ints, which
cannot feed record_section_costs; this module carries typed
SectionCost and delegates only fits_reset_limit.  Forked
conversation state restores checkpoint cursor +
completed_review_count (not just history), so the fresh-token
anchor is not overwritten on later completions.  Host effects
(stores, catalog, provider/auth, transport, execution
run/finish, token-usage metric, spawn, clocks, tracing) enter
as injected callbacks invoked in upstream order; no platform
arms, platform_verified = false.  Approximations in module
header (synchronous async boundary, explicit watch/semaphore
counters with explicit drop/release, integer-ms durations,
float sampled_at, opaque payloads, Arc identity strings,
generation liveness flag).  ococ overlap registered only: no
ococ guardian-v2 conversation/observation/sampler code.
Remaining guardian-v2: sampler/execution.rs and
sampler/connection_pool.rs only; then core guardian.  Build:
TMPDIR=~/workspace/.tmp-cache/sandbox-r32 dune build -j2
--build-dir ~/workspace/.build-sandbox-r32 selftest exe green;
selftest run with TMPDIR under ~/workspace/.tmp-cache (system
/tmp tmpfs was full from other lines): 393 checks, all pass
(390 + 3 new).  No commit/push (integrator).

## Completeness deepening round 33: guardian-v2 sampler execution/pool (2026-12-25)

Census at 59dc9713 vs upstream 52baeae: remaining plan-only 0
(round 4, re-verified; platform arms stay labelled unverified,
never fake-green).  Round 32 left sampler/execution.rs and
sampler/connection_pool.rs as the last guardian-v2 production
files; deepened 50 bodies semantic 1:1 in
codex_guardian_v2_sampler_execution_pool_semantics.ml (1,356
lines, semantic name, <= 2,000): execution.rs 22
(RetainedCompletion record validity/record/finish-reusable/
finish, retryable classification over the full Api/Transport
taxonomy, retry_after_failure 401 auth-recovery arm without
consuming the ordinary budget + pool clear + http_401 metric,
budget arm max 2 + transport metric, account-changed error +
ensure-owner + biased owner-changed select arm, run attempt
reset with saturating attempts and retention-budget restore,
lease select/owner-mismatch, access-programs omitted-program
no-auth-lookup arm + for_auth provider error, service-tier
classifier suppression, turn-metadata JSON, client-metadata
incl. window-id/lite/root-turn/parent-response arms, stream
select, delta early-score publish + drain-only later output +
8KiB bound, item-done record + assistant output_text concat,
completed reported-tokens from total_tokens filtered >0 +
reuse + missing-output, event-error ready-none no-retry arm,
run loop with PendingResponse drop on every non-completed
exit, record_token_usage seven histograms with cached/
non-cached derivations), connection_pool.rs 28 (new/clear,
replenish try-lock never-wait, prewarm, start_refill
runtime-auth + 5min cooldown gates, refill worker bounded
4 concurrent opens to 8 idle with failure stops spawning but
in-flight drains and timeout sets cooldown, lease admission
semaphore error wording, client_setup resolve + auth-generation
check wording, responses_request_kind six-condition classifier
gate, runtime_connection gates + error taxonomy timeout/
policy/build/401/403/429 vs HTTP fallback, idle-pop LIFO
validity key/runtime/owner/auth-changes/expiry/closed, websocket
arm refill at low watermark 4, HTTP arm retry-max-attempts 0 +
account-routing redirect reject, transport cache
url/redirect/network-policy match, transport once-cell init
build error, final auth-changed-while-leasing + lease duration
histograms admission/setup/total, headers session/thread/
guardian/subagent/window/lite + originator default-noop/invalid
warn + request-id, open_connection, open-with-setup thread id +
openai-beta, TLS connector once-cell join/configure wording +
retry-on-failure, account-binding mismatch wording, connect
timeout + duration histogram success/failure/failure_reason,
auth-changed-while-connecting build error + 55min expiry,
lease stream websocket reused=true, HTTP headers error mapped
to stream + idle-timeout transport timeout, reuse only
non-runtime open websocket).  That completes every production
file of ext/guardian-v2.  Production deviation fixed in
round-32 module: response_item carried no content parts or
encrypted_content, making record() validity (assistant
output_text-only, non-empty encrypted reasoning) inexpressible;
added item_content/item_encrypted_content and updated its two
constructors.  Host effects (provider/auth resolution,
websocket/HTTP transport, TLS, clocks, uuid, metrics, tracing,
spawn) enter as injected callbacks invoked in upstream order;
no platform arms, platform_verified = false.  Approximations in
module header (synchronous async boundary with biased
owner-changed ready flag, refill JoinSet FIFO, explicit
semaphore permit counters, integer-ms durations, opaque
provider/auth/transport projections).  ococ overlap registered
only: no ococ guardian-v2 sampler execution/pool code.  Build:
TMPDIR=~/workspace/.tmp-cache/sandbox33 dune build -j2
--build-dir ~/workspace/.build-sandbox33 selftest exe green;
selftest 396 checks, all pass (393 + 3 new).  Remaining
guardian-v2: none; next sweep candidate core guardian
(core/src/guardian + guardian_review.rs).  No commit/push
(integrator).

## Completeness deepening round 34: core guardian host decision/runtime (2026-12-25)

Census at 16b129d2 vs upstream 52baeae: remaining plan-only 0
(round 4, re-verified; platform arms stay labelled unverified,
never fake-green).  Round 33 completed ext/guardian-v2; deepened
the next cluster, core/src/guardian host-side files named only by
shallow summaries, 50 bodies semantic 1:1 in
codex_guardian_host_decision_runtime_semantics.ml (1,675 lines,
semantic name, <= 2,000): mod.rs 8 (GuardianReviewContext
capture/model_context/from_resolved_settings/turn/environments +
From step/turn/turn-ref, incl. empty-agents-md default and
parent-response/root-turn capture), coverage.rs 1 (guardian_scope
incl. node-repl MCP computer-use arm), feedback.rs 3
(record_failed_review outcome/serialize gates, warn wording,
capture order, into_record fields), score_authorization.rs 3
(is_current/current/for_session root-first capture, local version
+ revisions, settings/environments/model), inference.rs 3
(resolve service-tier none + factory, for_config missing-context
wording, configure_reviewer retry inheritance + provider swap +
policy/transcript/catalog/compaction resets verbatim),
runtime.rs 4 (from_approval_action cwd-convention windows/posix/
legacy-infer arms, category/serialize/convert with error-shaped
ReviewAction, validate request/environment gates with WriteStdin
wording), permissions.rs 7 (256-byte environment-id bound,
for_request MCP-prompt win + escalated stamp, for_mcp_environment
local-host vs executor, for_tool remote-only MCP arm,
for_environment resolve/native-cwd/profile fallbacks,
executor_permissions sorted-deduped globs + error propagation,
host_permissions), response_resampling.rs 4 (new reconsider gate,
next accepted-first, filter buffered/dispatch/delta-swallow/
lifecycle-pass arms, finish_response candidate/record/retry-take/
usage-boundary arms), shadow.rs 6 (cancel_for_turn, start
fresh-only/observer/feature/route/budget/validate gates,
cancellation gates + cohort/deadline setup, shadow clone with
feedback disabled + posts stamp, prepared timed-out/failed arms,
single attempt + cancelled-error drop vs finish, spawn
abort/reset select with drain), decision.rs 11
(spawn_approval_decision thread name/stack/error wording,
decide_approval timing attribution incl. network trigger id,
critical-path blocker, cancellation binding, live+MCP
requirements + require_guardian, full-access/encrypted/attached
selection, serving revalidation with retained/permissions/root-
evidence short-circuit, MCP owner revalidation, actor capture,
ReviewRequest build + decide, post-decision cancellation abort).
approval_request.rs/routing.rs are re-export/type-only; their
vocabulary is carried in the module.  Host effects (session
stores, history, extension registry, telemetry, tracing,
spawn) enter as injected callbacks invoked in upstream order; no
platform arms, platform_verified = false.  Approximations in
module header (synchronous async boundary, shadow select flag
modelling, integer-ms durations, opaque projections, explicit
drop notes).  ococ overlap registered only: no ococ core-guardian
host decision/runtime code.  Build: TMPDIR=
~/workspace/.tmp-cache/sandbox34 dune build -j2 --build-dir
~/workspace/.build-sandbox34 selftest exe green; selftest 399
checks, all pass (396 + 3 new).  Remaining core guardian:
attached_review, input_budget, prompt, recorded_tool_call,
request_budget, review, review_request, review_session family,
reviewer_config, shadow_transcript; next sweep candidates those
files.  No push (integrator).

## Completeness deepening round 35: core guardian prompt/budget/shadow (2026-12-25)

Census at 2b7b6a71 vs upstream 52baeae: remaining plan-only 0
(round 4, re-verified; platform arms stay labelled unverified,
never fake-green).  Round 34 left attached_review, input_budget,
prompt, recorded_tool_call, request_budget, review,
review_request, the review_session family, reviewer_config and
shadow_transcript; deepened the prompt/budget/shadow cluster, 50
bodies semantic 1:1 in
codex_guardian_prompt_budget_shadow_semantics.ml (1,996 lines,
semantic name, <= 2,000): prompt.rs 21
(native_agent_history_enabled, cfg(test) build_guardian_prompt_items,
planned_action plain + encrypted-MCP arms with both bail wordings,
collect_guardian_prompt_items_with_parent_turn factored
history/scope/evidence/config/root + profile (node-repl 6,000 vs
tool 1,000 entry limit, empty namespace -> "functions", transcript
format source) + sections/result (checkpoint vs review history
version, node-repl sequence), collect_guardian_context,
GuardianReviewHistory and FilteredGuardianHistory SectionHistory
impls 7+7 incl. parent-checkpoint source-metadata drop and
guardian-context-message filtering), input_budget.rs 12
(OptionalReviewInputs::select fitting-prefix + shared omission
notice charged first + Preserve-only retry, PreparedReviewContext
prepare/enforce fixed-vs-elastic, should_compact fresh-checkpoint
vs restart-request wording, check_pending feasibility-only with
exhausted marking, existing_review_tokens replay-schema reserve +
max(estimate, usage) + both reminder reserves, finalize
pending/shape/recovery-version gates + framing reserve +
fresh-checkpoint Allow + optional select + section-cost telemetry
+ annotated/unsupported-delivery conversion + truncation
accounting sorted by component/disposition + retained capture +
evidence splice + admitted/pending/exhausted transitions),
request_budget.rs 4 (estimate_request_tokens saturating sum +
tools/text byte budget + failure/negative saturation,
prepare_prompt restore-only-on-version-move + annotation arms
verbatim + total check before recording + retained version
refresh + once-per-step observed metric), shadow_transcript.rs 9
(latest_for_mail mailbox-order/position/revision max with
duplicate-id overwrite and last-maximum ties, position,
recorded_posts, GuardianInput::mail source/unread gates +
saturating mail tokens, finalize posts read-once across retries +
has_more refusal + required charge + record/advance, admit_mail
skip-update delta rule + compose/prepare + Allow-vs-Preserve
budget arms + record + cursor record not-completed),
review_session_prompt.rs 4 (build/collect with selected-exec
predicate only when tools named + spawn transcript-format
override, compose context-window cap/scale/filter + image-only
history-token measurement, ReviewImagePreparer detail
normalization unified-Original/Low-to-High + inline resize
owned/borrowed/warn-drop + file borrowed).  Production deviation
fixed in round-22 module: effective_input_token_limit multiplied
before dividing, wrapping for huge windows where upstream
saturating_mul then /100 with max(0); now divide-first exact,
non-positive arms 0.  Host effects (session/history stores,
attachments, model-client request building, section registry,
telemetry, image resize) enter as injected callbacks invoked in
upstream order; no platform arms, platform_verified = false.
Approximations in module header (synchronous async boundary,
OCaml int for usize/i64 saturation, opaque item/context/config
projections, omission-notice token cost from rendered byte
length).  ococ overlap registered only: no ococ core-guardian
prompt/budget/shadow code.  Build: TMPDIR=
~/workspace/.tmp-cache/sandbox35 dune build -j2 --build-dir
~/workspace/.build-sandbox-r35 selftest exe green; selftest 402
checks, all pass (399 + 3 new).  Remaining core guardian:
attached_review, recorded_tool_call, review, review_request,
review_session + context/setup, reviewer_config; next sweep
candidates those files.  No push (integrator).

## Completeness deepening round 36: core guardian attached/recorded/config (2026-12-25)

Census at 37c220af vs upstream 52baeae: remaining plan-only 0
(round 4, re-verified; platform arms stay labelled unverified,
never fake-green).  Round 35 left attached_review,
recorded_tool_call, review, review_request, the review_session
family and reviewer_config; deepened the attached/recorded/config
cluster plus review_session_context, 52 bodies semantic 1:1 in
codex_guardian_attached_recorded_config_semantics.ml (1,533 lines,
semantic name, <= 2,000): review_session_context.rs 4
(host_guardian_context hosted-non-root gate, guardian_root_snapshot
factored {ambient limits vs config-timeout/history-reset fallback,
biased cancel/deadline/provider race + root-id/runtime-id/
request-candidates validation wording, non-host guardian package},
root_review_version legacy policies read no snapshot),
attached_review.rs 13 (root_history_version host vs reviewer-root
arms, AttachedApproval::prepare factored {PersistentShadow +
encrypted-MCP rejection before reserve, config/reserve
ReviewerUnavailable collapse, biased cancel/deadline select},
reserve uses_root_evidence=false, attempt factored {root_error
Timeout-only TimedOut, prepare stage root-match + first-reservation
take-once + retry re-reserve + analytics + shadow-mail skip of
usage baseline/followup reminder/verdict-session prep, actor stage
ShadowMail capture fall-through vs Actor compose early return with
transcript cursor, planned-action retry-over-approval reason +
permissions + pending-action composition, mail verdict missing
review-id wording + SHADOW_MAIL_TOKENS 9,872 Preserve budget +
Reusable/0 included, sync verdict transcript-start marker +
admitted unwrap_or_default, post-verdict cancel/deadline
recovered-denial/root-move race, finish usage-only-with-baseline +
failed-review record + non-retryable error forces Discard,
attempt analytics context_changed/verdict_validated only on
completed assessment-ok}), recorded_tool_call.rs 21
(is_permission_request namespace set, review_tool_call factored
{supported-builtin classify completed-plaintext/nonempty-call-id
guard verbatim, history request_permissions replay + missing root
user evidence guards, resolve {new turn + step capture + build/
registered/exposed lookup wordings, MCP > native > builtin
preparation classify, environments before pre-tool-use with
Blocked/Failed/Cancelled mapping, MCP/native arms, exec arm
unified-exec lifetime + intercepted-patch replacement + cancelled
interception abort, patch/permissions arms, requirement mapping
Skip/NeedsApproval/NeedsHumanApproval/Forbidden wordings, approval
arm from_approval_action, resolve with retry=None}, transcript
mode resolve+assess before deadline, attached mode reviewer/
pending-history/preparation before deadline with assessment
outside it, outer cancel select}, before_deadline RequestTimeout,
prepare_attached_reviewer reset-version abort + require-guardian/
synchronous/MainTurn options + preparation decision mapping,
assess_with_attached_reviewer cached-approval error,
assessment_error, root_messages scope/incompleteness ordering,
tool_error), reviewer_config.rs 14
(build_guardian_review_session_config factored {model fields +
websocket 5,000 ms get_or_insert, policy template host > managed
tenant-slot > trusted bundled > model messages, retrieval guidance
conversation-history feature gates vs extension/shadow prompt,
output contract shadow tool-assessment vs guardian contract, build
+ Custom provenance + live network only when both live config and
configured network present}, managed_reviewer factored {live
first-party gate verbatim incl. enterprise-managed source, policy
equality, openai provider, no base/catalog URLs, Provider origins,
codex-backend auth; refreshed-catalog assignment verify + min
priority last-tie}, resolve_review_model explicit InitializeIfNeeded
vs inherited missing-default refresh-once gate verbatim + re-resolve,
resolve_review_model_from_catalog parent fallback,
guardian_policy_model UseAvailable + provider-auth invariant,
resolve_explicit_guardian_reviewer advertised-reviewer "none"
effort fallback, resolve_catalog_review_model overridden alias
lookup vs reviewer overrides, with_reviewer_config_overrides,
eligible_review_models backend/supported-in-api + origin retain).
Host effects (session/history stores, provider reservation,
catalog, transport, clocks, tracing) enter as injected callbacks
invoked in upstream order; biased select races enter as explicit
race outcomes; no platform arms, platform_verified = false.
Approximations in module header (synchronous async boundary,
opaque session/config/item projections, foreign Debug strings).
ococ overlap registered only: no ococ core-guardian
attached/recorded/config code.  Build: TMPDIR=
~/workspace/.tmp-cache/sandbox36 dune build -j2 --build-dir
~/workspace/.build-sandbox-r36 selftest exe green; selftest 405
checks, all pass (402 + 3 new).  Remaining core guardian: review,
review_request, review_session + setup; next sweep candidates
those files.  No push (integrator).

## Completeness deepening round 37: core guardian review/session/setup (2026-12-25)

Census at dc8faec1 vs upstream 52baeae: remaining plan-only 0
(round 4, re-verified; platform arms stay labelled unverified,
never fake-green).  Round 36 left review, review_request and
review_session + setup, the last core-guardian production files;
deepened all four, 81 bodies semantic 1:1 in
codex_guardian_review_session_setup_semantics.ml (1,988 lines,
semantic name, <= 2,000): review.rs 14
(plugin_attribution_for_guardian_request exec-only + missing
environment + remote-executor vs local-abs-cwd arms,
new_guardian_review_id, select_synchronous_reviewer thunk,
guardian_review_session_config factored {live-network then
resolve, reviewer-installed wording + inference resets
summary/personality, managed messages + origin-gated deny
threshold, spawn + persistent-shadow node-repl base-instruction
install + RetainClientDeveloperMessages wording, assemble with
context-window/auto-compact clear on model change and
header-model slug filter}, into_params,
assess_with_transcript_reviewer unavailable/prompt-build wording,
run_before_deadline factored {no-pool/config/deadline arms
without session, history cloned only after config}, cfg(test)
retry wrappers), review_request.rs 20 (root_history_key,
root_versions, invalidation factored {timeout-vs-stop error arm,
root/local revision compares with stop/reset winning over
evidence change}, approval_inputs validate-then-capture,
prepare_approval factored {attached root-history-before-reserve
+ probe log spelling + post-prepare cancel override +
Cancelled->Abort / V3 evidence denial wording, non-attached root
snapshot + review-id stamp}, host permissions/servicing-turn/
start-shadow, prepare factored {override > exec attribution
race with 5s cap + timeout warn > direct, metadata root-turn
lineage drop + best-effort formatted action}, attempt factored
{capture root-history move cancels + version attribution,
observer/storeless attached evidence suppression + completed-only
evidence retention}, cached_approval_context four withhold arms,
validate_action, emit, record_evidence formatted-only,
interrupt Strict-only error), review_session.rs 29
(had_prior_review_context delta-only, reuse key from_spawn_config
policy-gated parent history version + omit-personality +
environment sort + node-repl stamps, review_turn_start cyber
inheritance gate + Daybreak->Blue, review_turn Ready selections
+ fallback cwd, has_full_transcript user-marker rule,
run_review_on_session factored {inherited model-info source +
followup reminder before verdict prepare under deadline,
token-budget compaction gate + wait-must-complete + reminder
re-ensure, history-version checkpoint-recovery restart wording +
transcript-source delta survival, node-repl sequence admission +
usage baseline/record}, ensure followup reminder inject-once,
prepare_verdict_session country always + computer-use policy
inject gates, finish_budgeted_verdict discard + detected
context-window rewrite, fork_snapshot, run_sync_verdict factored
{install order, start/pending-node-repl/wait/budget, cleanup
always + shadow telemetry suppression + transcript record on
completed or admitted-reusable}, analytics effort fallback,
usage baseline/record, runtime submit/next/admit/interrupt/
retry-at, session context/snapshot, rollout_path warn-None),
review_session_setup.rs 18 (prepared prepare reset-race cancel +
root-evidence-only root version/compaction + key stamps +
inference last, matches_session_configuration borrowed
root/history versions, can_share_session country + pairwise
workspaces, reuse_key summary-less history-version borrow,
thread_options paginated/internal-parent/inherited-instructions
+ skip-executor-discovery + quote/inference-vs-websocket +
header override, bind_thread encrypted declaration + non-shadow
parent/observer + fresh-checkpoint AND + inherited instruction
replace + guardian subagent emit, prepared-review accessors x5,
run factored {fresh-checkpoint consume + recovery arm only with
compaction, checkpoint capture before validation + recovered
denial timeout keep + stale rollback vs discard, recovery
Discard + reusable-completed-non-ephemeral checkpoint +
failed-review skip arm}, run_guardian_review_session one
fresh-checkpoint restart + analytics OR-merge + context-mode
stamp on failure, prepare_review root-evidence always,
prepare_prewarm conversation-history-only root evidence,
prepare_review_prewarm initial submit id).  That completes
every production file of core/src/guardian.  Production
deviation fixed in round-36 module: review_context_policy
carried Checkpoint_reuse/Other_policy instead of the upstream
ThreadOwned/Independent taxonomy (root_review_version behavior
unchanged; selftest updated), and its RootHistory comment named
the wrong tuple fields.  Host effects (session/history stores,
pool, transport, clocks, uuid, tracing, analytics sink) enter as
injected callbacks invoked in upstream order; no platform arms,
platform_verified = false.  Approximations in module header
(synchronous async boundary, biased select races as explicit
outcomes, opaque projections, integer-ms instants).  ococ
overlap registered only: no ococ core-guardian
review/session/setup code.  Build: TMPDIR=
~/workspace/.tmp-cache/sandbox37 dune build -j2 --build-dir
~/workspace/.build-sandbox-r37 selftest exe green; selftest 408
checks, all pass (405 + 3 new).  Remaining core guardian: none;
next sweep candidates guardian_review.rs + context/guardian_*
fragments, then ext/guardian-reviewer residual.  No push
(integrator).

## Completeness deepening round 38: guardian host adapters + context fragments (2026-12-25)

Census at 7f150ae3 vs upstream 52baeae: remaining plan-only 0
(round 4, re-verified; platform arms stay labelled unverified,
never fake-green).  Round 37 left guardian_review.rs +
context/guardian_* fragments, then ext/guardian-reviewer residual;
deepened guardian_review.rs and all ten context fragments, 78
bodies semantic 1:1 in
codex_guardian_host_fragment_semantics.ml (851 lines, semantic
name, <= 2,000): guardian_review.rs 11 (exec_output_matcher over
the executed-tool-calls registry, record_guardian_usage persist
single item, guardian_usage_item RawResponseCompleted with
attribution+usage present and metadata absent, RecordedReviewMode
root_evidence transcript-only, reviewer_headers provider-selected
model + x-codex-guardian: reviewer, ShadowVariant label,
ReviewPreparationError display x5 verbatim, OptionalReviewInputs
default, review_input_tokens negative-estimate saturates,
PreparedAssessment shadow_mail default None, SHADOW_MAIL_TOKENS
10,000-128=9,872; AttachedReviewer/PreparedAssessment/ShadowMail/
ShadowEvidenceSource trait surfaces as callback records),
context-fragments fragment.rs shared 4 (render empty-marker
passthrough + marked InputText wrap + non-text passthrough,
matches_text, matches_marked_text trim + ASCII case-insensitive,
into_text), guardian_approved_action.rs 6 (manual-approval kind/
prefix reused from transcript module, exact-action body verbatim),
guardian_assistant_context.rs 7 (retained budget gate via
context-preparation module before original rendering, incomplete
renders None), guardian_budget_omission.rs 5 (marked omission
body verbatim), guardian_conversation_history.rs 5 (override >
reused conversation-history prompt), guardian_followup_review_
reminder.rs 5 (reused reminder, threshold arm), guardian_node_
repl_policy.rs 6 (from_messages auto-review policy),
guardian_policy.rs 6, guardian_retained_instructions.rs 6
(Tokens(900) byte budget 3,600, at-limit admitted, over-limit
InvalidRequest wording verbatim), guardian_review_evidence.rs 6
(PreviousReviews markers <guardian_sync_review>), guardian_sender_
messages.rs 11 (fragment impl 5, render_elastic via reused elastic
limits/bytes with empty-stays-empty, sender_text factored {header
source/scope/storage/empty notices, JSON-escaped vs raw measure +
framing charge, newest-first user admission with omission/stop
arms, assistant admission inside remaining + per-exchange
remainder, oldest-first assembly + incomplete-assistant notice};
fixed form 3 exchanges / 900 bytes).  Production deviation fixed
in this round's module before landing: sender exchange order
(prepending during newest-first selection inverted assembly;
selftest caught it, now upstream Vec order).  Host effects
(rollout persistence, provider model selection, token estimation,
trait implementations) enter as injected callbacks; no platform
arms, platform_verified = false.  Approximations in module header
(synchronous async boundary, opaque projections, Weak as option,
OCaml int for usize, byte-wise serde_json escaped length).  ococ
overlap registered only: no ococ guardian host/fragment code.
Build: TMPDIR=~/workspace/.tmp-cache/sandbox38 dune build -j2
--build-dir ~/workspace/.build-sandbox-r38 selftest exe green;
selftest 411 checks, all pass (408 + 3 new).  Remaining: ext/
guardian-reviewer residual next.  No push (integrator).

## Completeness deepening round 39: guardian-reviewer residual (2026-12-25)

Census at 240af40d vs upstream 52baeae: remaining plan-only 0
(round 4, re-verified; platform arms stay labelled unverified,
never fake-green).  Round 38 left the ext/guardian-reviewer
residual: lib.rs, assessment.rs, outcome.rs, completion.rs,
reconsideration.rs, feedback.rs and review_evidence.rs were named
only by the early shallow transcription in codex_guardian_review /
codex_guardian_session.  Deepened all seven, 50 bodies semantic
1:1 in codex_guardian_reviewer_outcome_evidence_semantics.ml
(1,569 lines, semantic name, <= 2,000): lib 2
(MAX_REVIEW_ATTEMPTS 3, REVIEW_TIMEOUT 90s), assessment 6
(parse factored {serde payload decode with field-type and
duplicate-field rejection, extra fields ignored, p_deny any-Value
with as_u64 integer-spelling gate, scored arm threshold/p_deny
wordings verbatim + Unicode-whitespace rationale default,
unscored arm outcome-required + risk/rationale defaults},
guardian_output_schema scored literal vs unscored json! shape,
contract/tool prompts recomposed from the verified literals),
outcome 12 (error constructors + failure_reason matrix, response
parse-once with raw/inference/truncated/recovered_denial mutable
slots, Debug valid-only non-exhaustive, is_recovered_denial,
into_assessment all nine arms, From session outcome), completion
7 (complete_review factored {cached-approval decision_source
clear + rationale, completed analytics risk/authorization/outcome
stamping + warning + rejection rendering, input-budget
optional-ask-user arm, timeout, cancelled keeping prior event
rationale, failed-closed stale vs failure instructions}),
reconsideration 6 (selection state, record_truncation overwrite,
record_completion inference-then-provisional-denial taking its
IDs, finish take/stamp/resolve/truncate+analytics-id order,
resolve telemetry outcome tags + recovered-denial +
reusable-to-rollback, cancellation still aborts), feedback 5
(for_outcome status matrix with allow/stale/disabled/ephemeral
none, record declaration-order JSON with inference ids, raw
decision and TruncatedBytes BTreeMap section order, bounded
4 MiB buffer whole-write failure, history/instructions-clearing
fallback with context_omitted and warn wording), review_evidence
9 (retention selected once from PreviousReviews entry cap,
user_input_snapshot/authorization_version, trusted skills
16-count/2,048-byte/turn-change notify semantics, record
completed_at gate + correlation/decision JSON + elastic
over-bound drop + fits_entry_limit + completed_at partition
insert + fixed pop-one over 8 + elastic oversized-first
eviction, snapshot oldest-first, render/storage_bytes), plus 3
derived defaults.  Production deviations fixed in
codex_guardian_review.ml: parse_guardian_assessment silently
defaulted non-string risk_level/user_authorization/outcome/
rationale and took the first duplicate field where serde decode
fails both; rationale trim was ASCII-only where Rust trim is
Unicode whitespace; feedback_buffer_accepts subtracted without
saturation where BoundedBuffer uses saturating_sub.  Host effects
(rejection instructions, telemetry, clocks, history snapshot,
delivery-id minting, elastic budget) enter as injected callbacks;
no platform arms, platform_verified = false.  Approximations in
module header (anyhow Display strings, serde error wording
without line/column, Instant as host-clock ms, Mutex poison
identity, size_of projection constant, id/item projections).
ococ overlap registered only: no ococ guardian reviewer
outcome/evidence code.  Build: TMPDIR=
~/workspace/.tmp-cache/sandbox39 dune build -j2 --build-dir
~/workspace/.build-sandbox-r39 selftest exe green; selftest 414
checks, all pass (411 + 3 new).  Remaining: ext/guardian-reviewer
production body-deepened across rounds 22-25 + 39; next sweep
sandbox-adjacent crates (guardian-context, network-proxy,
linux/windows sandbox, execpolicy) for shallow-only bodies.
No push (integrator).

## Completeness deepening round 40: guardian-context history/reviews/developer/transcript (2026-12-25)

Census at afe4d7f8 vs upstream 52baeae: remaining plan-only 0
(round 4, re-verified; platform arms stay labelled unverified,
never fake-green).  Round 39 left a sweep of sandbox-adjacent
crates (guardian-context, network-proxy, linux/windows sandbox,
execpolicy) for shallow-only bodies; a non-test function-name
sweep (separate *_tests.rs and inline #[cfg(test)] excluded)
found guardian-context absent-by-name bodies concentrated in
history.rs 7, reviews.rs 5, developer.rs 4, enforcement.rs 4,
retained_instructions.rs 3, transcript.rs 2, transcript_record.rs
2 (network-proxy 5, linux-sandbox 9, sandboxing 5,
execpolicy-rules 6 smaller).  Deepened the five files forming one
evidence pipeline plus the audio collector transcript.rs calls,
57 bodies semantic 1:1 in
codex_guardian_context_history_reviews_semantics.ml (1,527 lines,
semantic name, <= 2,000): history 17 (Debug/Default/new, record
factored {compaction exclusion incl. summary-kind, audio arm,
reasoning ciphertext arm with fields-then-projection measure,
oversized user-image bounded-text fallback, same-kind eviction
fixed-count/elastic-byte with generation bump}, reset,
truncate_before {id-or-item boundary, evicted-boundary discards
all, acceptance-order retain with ambiguous-assistant/function
drop and inherited keep}, checkpoint, reviewable_items,
invalidate_projection, generation, SectionHistory items,
audio_projection {metadata-then-header-copy measure, outer-item
charge, empty-inline-audio slot, image second pass},
BoundedSize copy_field/measure_envelope with reasoning double
charge/copy_fitting_parts comma charging/write budget wording/
flush), developer 6 (new newest-first suffix charging with intro
once and per-suffix token rounding, entry_tokens, retain_suffix
first-selected drain, wire_bytes empty-zero, content,
into_message review-id metadata only when non-empty), reviews 12
(Debug count-only non-exhaustive, fits_body/fits_entry whole
envelope, retain, for_budgeting elastic unvalidated,
try_from_fragments 8/1000-token rejection, into_annotated/
developer message, retain_new_reviews delivered-id dedup dropping
emptied section, async-only scope, contribute empty-absent,
render_review_evidence reused), transcript_record 15 (new author/
label/audio/hook derivation, text/format/is_quoted_line/rendered,
replace_text refresh-on-change, sync_suffix/bytes,
frame_for_sync, into_content_item, refresh rendered cache,
Display, write_quoted_line, FormatWriter write/flush),
transcript 6 (is_inherited_manual_approval, options Default,
shared scope, contribute, collect_transcript,
collect_transcript_for_review {non-conversation scope filter,
audio first, developer hook/approval part gating, compaction
summary as assistant, protected-assistant phase/inter-agent gate,
agent encrypted native vs shadow-mail omission, proposed-call
cursor placeholder, native multi-agent namespace gate, pending
call omission, selected-exec/node-repl/generic output labels,
no-call-id non-text fallback, reasoning/shell/web-search arms,
blank drop, scheduled heartbeat, retained-source proof gating,
single enclosing-call promotion}), audio_transcripts 1
(collect_audio_transcript labels/omission/blank).  Production
deviation fixed in codex_guardian_transcript.ml: render_record
retained-order rendering split on '\n' so empty text emitted one
blank line where Rust str::lines yields none, and trailing '\r'
survived where lines() strips it.  Host effects (serde byte
lengths of opaque items/metadata and projected shapes,
executed-tool-call metadata bytes, retained labels/root render,
audio pairing, node-repl server recognition, heartbeat/origin)
enter as injected fields/callbacks; no platform arms,
platform_verified = false.  Approximations in module header
(envelope/item projections, size_of constant, assoc tool-name
map, Debug quoted-id spelling, OCaml int for usize/u64).  ococ
overlap registered only: no ococ guardian-context
history/review/transcript code.  Build: TMPDIR=
~/workspace/.tmp-cache/sandbox40 dune build -j2 --build-dir
~/workspace/.build-sandbox-r40 selftest exe green; selftest 417
checks, all pass (414 + 3 new).  Remaining absent-by-name:
guardian-context 10 (enforcement 4, retained_instructions 3,
lib register_for, preparation retained_message_view/pool_mut),
network-proxy 5, linux-sandbox 9, sandboxing 5,
execpolicy-rules 6, bwrap build 2, mxc 2; next sweep
enforcement + retained_instructions cluster.  No push
(integrator).

## Completeness deepening round 41: guardian-context enforcement/retained/registry (2026-12-25)

Census at 0bbee3a1 vs upstream 52baeae: remaining plan-only 0
(round 4, re-verified; platform arms stay labelled unverified,
never fake-green).  Round 40 left guardian-context absent-by-name
enforcement 4, retained_instructions 3, lib register_for,
preparation retained_message_view/pool_mut; deepened the whole
enforcement + retained-instructions pipeline plus the lib.rs
registry/trait surface, 55 bodies semantic 1:1 in
codex_guardian_context_enforcement_retained_semantics.ml (1,854
lines, semantic name, <= 2,000): enforcement 13 (Budgeted
constructors/map/Debug with upstream six-priority order and
Historical retention, planned_action_content, admit_enclosing_call
{byte cap, framing + elastic supporting-row charge, insert after
protected approval start, fixed-image prompt recheck removal},
retain_new_native_messages {required/protected-preferring stable
dedup, empty-id agent skip, conflicting payload rejects unchanged,
frame flag take}, retain_images detail mutation, enforce_budget
{checked remaining, notice reservation, candidate framing,
history truncation Allow-only oldest-first with MIN 32 and
observation recording, oversized-candidate pre-eviction, priority
sort eviction, message-section byte recording, final fit recheck},
retain_content), retained_instructions 18 (item Debug, legacy
duplicate-order detection, scoped labels with pre-filter legacy
enumeration and actor/shadow local-assistant filter, render scoped
{stable-order source proof, verified-answer skip, empty complete
assistant skip, incomplete user/assistant omission notices inserted
assistant-first}, retained_assistant_message fit gate, section
scope/contribute with known-empty preservation and legacy START,
retained_instructions filter + Default reset, prepend,
retain_new/selected instructions, prune_omission_notices
{availability-changed insertion, framing-only section drop},
required_transcript_sources, remove_delivered_instructions
{Fixed exact vs Elastic id+revision, capped-copy truncation
supersession}, omission_state/is_omission_notice exact-notice
matching, assistant_fits re-export), lib 15 (scope includes,
SectionHistory defaults, Vec/array items, SectionError Display,
default_registry 13 contributors in registration order with
history/request sources and scopes, register/register_for,
prepare actor intro, collect first-error abort), preparation 3
(ContextBudgeting Default, retained_message_view Fixed view vs
Elastic borrowed, assistant_fits/answer_fits 900-token gates),
native_tool_call 2 (planned_call, frame_native_agent_action
send_message wording + END section), truncation 3
(truncate_content_to_fit binary search with no-save restore,
record_budget via allocation_section mapping, record_item/add_bytes
BTree-order totals), authorization 1 (GuardianRootMessage render
all arms, role line labelling).  Shallow-projection deviation
registered: composition/budget module budget_priority lacks
Tool/SelectedExecResult/AudioTranscript, orders Commentary/Image
before Tool_description, retention has no Historical; this module
carries upstream order/arms enforce_budget depends on.  Host
effects (native content identity/serialized lengths, retained
source lookup, fixed_message_view, non-retained contributor
bodies, image admission, fixed-image estimation) enter as injected
fields/callbacks; no platform arms, platform_verified = false.
Approximations in module header (envelope projections, mutable
delivery fields, assoc-list maps, Cow pair, OCaml int).
ococ overlap registered only: no ococ guardian-context
enforcement/retained code.  Build: TMPDIR=
~/workspace/.tmp-cache/sandbox41 dune build -j2 --build-dir
~/workspace/.build-sandbox-r41 selftest exe green; selftest 420
checks, all pass (417 + 3 new).  Remaining absent-by-name:
guardian-context 1 (preparation/transcript/window pool_mut),
network-proxy 5, linux-sandbox 9, sandboxing 5,
execpolicy-rules 6, bwrap build 2, mxc 2; next sweep
linux-sandbox + sandboxing cluster.  No push (integrator).

## Completeness deepening round 42: guardian policy/evidence/checkpoint (2026-12-25)

Census at 365ba11b vs upstream 52baeae: remaining plan-only 0
(round 4, re-verified; platform arms stay labelled unverified,
never fake-green).  A non-test function-name sweep over every
guardian surface (guardian-context, ext/guardian-reviewer,
ext/guardian-v2, ext/guardian-v3, core/src/guardian,
core/src/context/guardian_*, guardian_review.rs) found only 13
absent-by-name bodies of 826, concentrated in small
guardian-adjacent files earlier rounds named only through injected
callbacks; deepened that whole cluster, 52 bodies semantic 1:1 in
codex_guardian_policy_evidence_checkpoint_semantics.ml (1,357
lines, semantic name, <= 2,000): config guardian 4
(GuardianPolicyLoader new/resolve {legacy scope translation,
catalog precedence over legacy gate, CUA allowance revocation
without node-repl requirement}, disables_all_guardian_scoring,
constrain_guardian_policy {allowlist without model metadata,
model-required preserves computer-use only when initial CUA
allowed}), config guardian_policy 4 (copy_guardian_requirements
four+four fields, snapshot from_requirements, fallback layer
new/project {table keeps only policy, scalar passes, omitted
absent}), core config guardian_policy 5 (requires_trusted_
guardian_template, allows_guardian_threshold, apply_guardian_
policy order, resolve_guardian_policy_text managed-over-fallback,
resolve_guardian_reviewer) + config/mod helpers 2 (normalize
Unicode trim), auto_review_required_for_model provider-alias
rule, FeatureToml enabled, protocol agent_path 11 (root/morpheus/
from_string/name/join/resolve + validators verbatim), root_handoff
7 (handoffs {preceding user order gate, MCP metadata short-circuit,
namespace gate, recorded nested calls raw-only}, boundaries
descendant rule, recipient/native name/exact/argument,
guardian_mcp_handoff opt-in/native-disabled arms) +
code_mode_name_for_tool_name + recipient matches, root evidence 6
(Debug non-exhaustive, project root rejection, capture root-only +
sequence-before-capture + runtime stamp, local snapshot handoff
gate, capture_root skills-after-freeze, RootCapture project
missing-instructions/selection rehash), host AgentGuardianContext
trait surface 1, session checkpoint 3 (trusted-reviewer none,
v2-only root version, fork history order), analytics guardian_v2
serde 4 (untagged kind flattened, null options, declaration
order), codex-api parse_guardian_assessment 1 (malformed/empty
unavailable).  Verified GuardianModelPolicy algebra reused from
codex_guardian_session.  Production deviation fixed in
codex_guardian_attached_recorded_config_semantics.ml: trim_is_empty
used OCaml String.trim (space/tab/CR/LF) where Rust str::trim is
Unicode White_Space, so U+000B/U+00A0/U+3000-only call ids and root
messages passed the nonempty guard; now UTF-8 White_Space decode.
Host effects (constraint validator, requirements conversion,
layer-stack apply/read, history clone/candidates/authorization/
skills, DefaultHasher, rollout payloads) enter as injected
fields/callbacks; no platform arms, platform_verified = false.
Approximations in module header (opaque projections, list sets,
OCaml int, ordered-assoc Value).  ococ overlap registered only:
no ococ guardian policy/evidence code.  Build: TMPDIR=
~/workspace/.tmp-cache/sandbox42 dune build -j2 --build-dir
~/workspace/.build-sandbox-r42 selftest exe green (toolchain
vanished, dpkg lock held by another restore; debs extracted to
sandbox42 cache and used in place); selftest 423 checks, all pass
(420 + 3 new).  Remaining absent-by-name: guardian 2 (both
review_session *_for_test helpers), guardian-context 1
(pool_mut), network-proxy 5, linux-sandbox 9, sandboxing 5,
execpolicy-rules 6, bwrap build 2, mxc 2; next sweep
linux-sandbox + sandboxing cluster.  No push (integrator).

## Completeness deepening round 43: guardian protocol/prompts/otel residual (2026-12-25)

Census at 8ec96f8a vs upstream 52baeae: remaining plan-only 0
(round 4, re-verified; platform arms stay labelled unverified,
never fake-green).  Rounds 22-42 deepened every guardian
production surface; round 42 left absent-by-name guardian 2
(review_session *_for_test) + guardian-context 1 (window
pool_mut).  Deepened those three plus the guardian-adjacent
files earlier rounds named only through injected callbacks /
opaque projections, 63 bodies semantic 1:1 in
codex_guardian_protocol_prompts_residual_semantics.ml (1,265
lines, semantic name, <= 2,000): protocol approvals 21
(risk/authorization/outcome/status/decision-source/command-
source/network-protocol serde pairs incl. https aliases,
review-reason serde + IntoStaticStr with other->Unknown,
assessment-action tagged serde pair all seven variants,
assessment-event serde pair with model_context skip, defaults
and skip_serializing_if order), protocol.rs 15
(guardian_command_start in-progress command/execve gate,
ApproveGuardianDeniedAction Debug + kind, EventMsg guardian
variant spellings, response-attribution and retention-policy
serde pairs, ThreadSource as_str/Display/FromStr/TryFrom/From
with Feature fallback, InternalSessionSource serde + Display),
openai_models guardian/guardian_v2 + guardian_transcript 14
(unscored-action serde with default/other InvalidateScore,
model-policy serde over the verified session algebra with
unknown-mode Unknown and unknown keys ignored, async-classifier
mode + Default, v2 model/transcript config serde pairs with
u16/usize range checks, TranscriptFormat + Default), prompts 10
(classifier-instructions fragment new/role/kind/markers/body
with placeholder-all-replace vs Security-Policy append,
contract-suffix trim_end check, token cap before JSON
provenance; ResolvedAutoReviewMessages::new per-field bundled
fallback, classifier_instructions resolve, AutoReviewMessages
serde pair), otel 6 guardian metric constants, window pool_mut
(+ pool dispatch), review_session cfg(test) helpers 2.
Production deviation fixed in
codex_guardian_reviewer_prompt_shadow_semantics.ml:
GuardianPolicyInstructions::body trims with Rust Unicode
White_Space but the round-24 transcription used OCaml
String.trim + ASCII-only trim_end, keeping U+3000/U+000B
padding upstream strips; now delegates to rust_trim /
rust_trim_end.  Host effects (bundled include_str! templates,
RequestPermissionProfile/ModelInvocationContext payloads,
session lock/snapshot/send, EntryPool storage) enter as
injected fields/callbacks; no platform arms,
platform_verified = false.  Approximations in module header
(ordered-assoc JSON, duplicate-key first-wins, plain-string
cached-str/effort/path, OCaml int with range checks, Debug
escapes).  ococ overlap registered only: no ococ guardian
protocol/prompts code.  Build: TMPDIR=
~/workspace/.tmp-cache/sandbox43 dune build -j2 --build-dir
~/workspace/.build-sandbox-r43 selftest exe green; selftest 426
checks, all pass (423 + 3 new).  Remaining absent-by-name:
guardian 0, guardian-context 0, network-proxy 5,
linux-sandbox 9, sandboxing 5, execpolicy-rules 6, bwrap
build 2, mxc 2; next sweep linux-sandbox + sandboxing
cluster.  No push (integrator).

## Completeness deepening round 44: linux bwrap launcher constraint (2026-12-25)

Census at ad54aa69 vs upstream 52baeae: remaining plan-only 0
(round 4, re-verified; platform arms stay labelled unverified,
never fake-green).  Rounds 22-43 deepened every guardian
production surface; round 43 left linux-sandbox + sandboxing as
the next sweep.  A no-definition sweep (upstream non-test fn
names with no same-name let in occx/lib/sandbox) concentrated in
linux-sandbox/{bundled_bwrap,launcher,inner_exe,mounts,seccomp}
and sandboxing/bwrap.rs; deepened that constraint cluster, 57
bodies semantic 1:1 in
codex_linux_bwrap_launcher_constraint_semantics.ml (1,097 lines,
semantic name, <= 2,000): bundled_bwrap 16 (prepare/seal with
8 MiB cap, same-inode exec check, bounded reads, RLIMIT_FSIZE
authenticate-then-Unsupported, memfd EXEC/INVAL retry and
NOSYS/ACCESS/PERM Unsupported mapping, seal flags, verify,
reopen; launcher/running/find_program/find_for_install_context/
find_legacy/legacy_candidates/is_executable_file;
expected_sha256 null-digest and malformed-panic rules;
verify_digest read/mismatch wording; parse_sha256_hex/
bytes_to_hex; launcher exec exit 8 on mismatch; exec_file fd
path), inner_exe pin_if_visible (Hidden never, Inherited
dev+ino identity), mounts Op::mode/at + render_argv splice after
--die-with-parent, launcher 10 (exec_bwrap native-fd-binds and
--as-pid-1 insertion, insert_mount_verification trusted-stage
gate, initialize selection order with require_system /
sealed-bundle exit 8 / Require_native panics and OnceLock
single-run, preferred panics pre-init, capabilities stdout-or-
stderr with --perms required, exec_system_bwrap), seccomp 7
(apply mode incl. VmSocketRestricted fallback and
no_new_privs-before-filter, should_install fail-closed under
managed network, deny/add_syscall_rules x32 expansion over the
verified Codex_seccomp table), sandboxing/bwrap 20 (warning
selection WSL1 > missing > user-namespace, proc_version WSL1
marker parsing, probe outcome decision, candidate
host_modifiable/host_writable/host_can_replace_entry,
find_candidate rejection core: relative/replaceable/under-cwd/
writable/checkout hits skipped, failed policy resolution
disqualifies the whole lookup, sticky/owner/faccessat2 rules).
Constraint-type surface: selftest carries negative probes
(system-interception assertions) -- digest mismatch/oversized/
non-executable bundle rejected, relative mount destination
rejected, verification flags refused without the trusted stage,
Hidden proc never pins, launcher gates panic/exit 8 instead of
falling back, seccomp Restricted denies connect/ptrace/io_uring
and AF_INET socket while allowing AF_UNIX, VmSocketRestricted
denies AF_VSOCK only, agent-modifiable/checkout candidates
skipped.  Production deviations fixed in codex_bwrap.ml:
bundled_bwrap_candidates duplicated /codex-resources/bwrap for
an exe under / and prefixed ./ for a bare exe name (Rust
Path::parent semantics now), and probe_system_bwrap_capabilities
read only stdout where launcher.rs checks stdout OR stderr, so
help-on-stderr bwrap was rejected as unsupported (both streams
now captured merged).  Host effects (open/metadata, memfd
sealing, execv, spawn/probe, statx, faccessat2, policy
resolution, SHA-256, prctl/seccomp install) enter as injected
fields/callbacks; no platform arms, platform_verified = false.
Approximations in module header (string paths with Rust
parent/join shapes, io error kind/message pairs, OCaml int).
ococ overlap registered only: platform.ml which-shape already
noted in codex_bwrap.ml, no ococ bwrap launcher code.  Build:
TMPDIR=~/workspace/.tmp-cache/sandbox44 dune build -j2
--build-dir ~/workspace/.build-sandbox-r44 selftest exe green;
selftest 429 checks, all pass (426 + 3 new).  Remaining
absent-by-name: network-proxy 5, linux-sandbox bwrap.rs
filesystem-arg helpers + linux_run_main supervisors, sandboxing
manager/policy_transforms/seatbelt residual, execpolicy-rules
6, mxc 2; next sweep linux_run_main + sandboxing manager
cluster.  No push (integrator).

## Completeness deepening round 45: linux run + manager transform (2026-12-25)

Census at 9e4c6333 vs upstream 52baeae: remaining plan-only 0
(round 4, re-verified; platform arms stay labelled unverified,
never fake-green).  Round 44 left linux_run_main supervisors +
sandboxing manager as the next sweep; deepened that cluster, 62
bodies semantic 1:1 in
codex_linux_run_manager_transform_semantics.ml (1,238 lines,
semantic name, <= 2,000): manager 22 (get_platform_sandbox,
with_managed_mitm_ca_readable_root, exec-request hash inputs,
program_and_args, SandboxNetwork new/default, prepare_native_
sandbox cwd-then-policy-cwd order, transform error Display/source,
manager builders incl. filesystem-helper 64-entry cache and
macOS-only inherited-terminal sockets, select_initial with Windows
MXC arm, should_sandbox, transform factored {runtime readable
paths, filesystem-helper managed-network refusal, caller-route
wins over live proxy, Auto-to-Require encoding upgrade, Require
unavailable, inherited-metadata gate, helper None-backend refusal,
elevated Windows managed-network gate, native_program UTF-8
filter, argv assembly, route retention seatbelt/enforced, MXC and
seatbelt-unavailable arms}, windows_proxy_restricting_sid,
wrapper setup env allowlist case-insensitive replace + registered
core), policy_transforms 8 (merge entries dedup, restricted-only
merge, effective fs/network/profile, should_require kind matrix),
linux_run_main 32 factored groups (parse/resolve profile + managed
network wordings, inner-stage mode panic, run_bwrap_with_proc_
fallback step order + preflight gate + fd-mount support +
parent-death gate, inner_route_marker P/R/F, bwrap_network_mode,
build_bwrap_argv, EMFILE hint, argv0 splice/fallback panics,
preflight argv + exact proc-failure matcher, resolve_true_command,
track_launcher statm splice, supervisor layer order,
fork_supervised_child, supervise_child cleanup order, signal mask
block/restore removing forwarded set, kill_on_parent_death,
handler install/restore, forward group-then-pid, pending replay
once, reset defaults, waitpid EINTR-only retry, process_is_active
ESRCH-only inactive, exit_with_wait_status, preflight capture
64KiB + signaled re-raise, close_fd_or_panic, inner seccomp argv,
exec_or_panic).  Production deviations fixed:
codex_sandbox_manager.should_require_platform_sandbox required a
platform sandbox for ExternalSandbox with restricted network
(full-write && full-network test) where upstream returns false;
now kind-based.  codex_bwrap and codex_helper_stage_order
is_proc_mount_failure kept trailing CR where Rust str::lines
strips it, so CRLF diagnostics never matched; both strip CR.
Host effects (proxy prepare, policy resolve, backend prepare,
fork/exec/signal/wait, metadata, JSON) enter as injected
fields/callbacks; no platform arms, platform_verified = false.
ococ overlap registered only: no ococ sandbox manager/helper
code.  Build: TMPDIR=~/workspace/.tmp-cache/sbx45 dune build -j2
--build-dir ~/workspace/.build-sandbox-r45 selftest exe green;
selftest 432 checks, all pass (429 + 3 new).  Remaining
absent-by-name: network-proxy 5, sandboxing seatbelt residual,
execpolicy-rules 6, mxc 2, linux bwrap.rs filesystem-arg helpers;
next sweep seatbelt + execpolicy-rules cluster.  No push
(integrator).

## Completeness deepening round 46: seatbelt + execpolicy-rules (2026-12-25)

Census at 10c0b3d4 vs upstream 52baeae: remaining plan-only 0
(round 4, re-verified; platform arms stay labelled unverified,
never fake-green).  Round 45 left seatbelt + execpolicy-rules as
the next sweep; deepened that cluster, 85 bodies semantic 1:1
split across codex_seatbelt_terminal_semantics.ml (1,448 lines,
30 bodies) and codex_execpolicy_rules_semantics.ml (884 lines,
55 bodies), both semantic names, <= 2,000: seatbelt 21
(prepare/profile selection, preparation-error Display, profile
and unix-socket defaults, from_allowlist with warn-and-drop,
proxy_policy_inputs, normalize_path_for_sandbox with lexical
absolutize, unix_socket_policy sorted/deduped params,
build_seatbelt_network_policy restricted/full/disabled arms with
TLS-trust placement, root_absolute_path, nested_symlink_component
top-level-alias exemption, normalize_top_level_alias_for_sandbox
host-symlink-only rewrite, write_exclusions logical+resolved,
normalize_writable_root_for_sandbox symlink rejection with
CODEX_HOME opt-out wording, build_seatbelt_access_policy anchor
denies, protected-metadata regex, unreadable-glob policy with
ancestor unlink denies except global literal basenames,
canonicalize_glob_static_prefix_for_sandbox, is_literal_basename,
glob regex Exact/Subtree, create_seatbelt_command_args test
wrapper + with_profile assembly projection, nested-grant
restriction inheritance with strip_prefix/join semantics),
daemon protection_policy, scratch paths/read_roots,
protect_credential_files (16 cap, hardlink rule, standard-alias
ancestors, -D window collision check, component-ordered
spellings), terminal_queries process byte machine +
respond_to_terminal_queries factored pump (responses to writer,
pending flushed at stream end), execpolicy-rules 55 (Decision
parse vs serde prompt-user split, Error Display/with_location/
location, executable lookup keys both cfg arms, file_name
semantics, canonical_key, alternatives/tokens_equal/
matches_prefix, RuleMatch decision/with_resolved_program/Debug,
network protocol parse/as_policy_string,
normalize_network_rule_host Unicode trim/whitespace, prefix
program/matches, example validation with Debug renderings,
RequirementsExecPolicy fingerprint/eq, Policy
new/from_parts/empty/accessors/get_allowed_prefixes/add rules/
set host executables/preserves_managed_requirements/
contains_prefix_rule/merge_overlay/compiled_network_domains/
check family/matches family/candidates exact-then-canonical/
host-executable retain filter, can_weaken_fallback,
upsert_domain, render_pattern_token, Evaluation
is_match/from_matches).  Constraint probes in selftest:
relative socket entries dropped with warning, restricted-empty
socket policy empty, writable-root symlink rejection and
opt-out, credential parameter collision only inside the -D
window, terminal queries across chunk splits, candidates order,
host-executable suppression, managed-requirement weakening and
network-denial override rejected.  Production deviations fixed:
protect_credential_files scanned the whole command for -D
collisions (upstream command[3..separator]) and sorted spellings
by string (upstream BTreeSet<Path> component order);
create_seatbelt nested relative/rebase arithmetic broke at
covering root "/"; normalize_path_for_sandbox kept ./.. where
AbsolutePathBuf absolutizes and normalize_top_level_alias
hardcoded /private rewrites where normalize_system_aliases only
rewrites an actual host symlink; executable_path_lookup_key
missed trailing-slash file names and accepted "."/"..";
candidates interleaved canonical rules; validate_not_match and
prefix_rule_debug renderings were invented shapes, now derived
Rust Debug (error Display Debug lists likewise);
preserves_managed_requirements used unfiltered candidates as
host fallbacks; normalize_network_rule_host was ASCII-only
where Rust trim/is_whitespace are Unicode.  Host effects
(canonicalize, symlink/stat metadata, daemon directory, stream
pump) enter as injected fields/callbacks; no platform arms,
platform_verified = false.  Approximations in module headers
(string paths with component semantics, ordered-assoc JSON,
canonical_key and SBPL templates delegated to verified
production).  ococ overlap registered only: no ococ
seatbelt/execpolicy code.  Build: TMPDIR=
~/workspace/.tmp-cache/sbx46 dune build -j2 --build-dir
~/workspace/.build-sandbox-r46 selftest exe green; selftest 435
checks, all pass (432 + 3 new).  Remaining absent-by-name:
network-proxy 5, execpolicy parser/amend residual, mxc 2,
linux bwrap.rs filesystem-arg helpers; next sweep linux bwrap
filesystem-arg + network-proxy residual.  No push (integrator).

## Completeness deepening round 47: guardian reviewer observability/state (2026-12-25)

Census at cf5ff860 vs upstream 52baeae: remaining plan-only 0
(round 4, re-verified; platform arms stay labelled unverified,
never fake-green).  Guardian absent-by-name is 0 since round 43,
so this round deepened the thinnest guardian cluster body-by-body,
52 bodies semantic 1:1 in
codex_guardian_reviewer_observability_state_semantics.ml
(semantic name, <= 2,000): metrics 16 (token_usage_delta,
cached_input, non_cached_input, blended_total,
sanitize_metric_tag_value char-wise, emit_guardian_review_metrics
factored counter/duration/attempt/retry/ttft/token arms,
emit_guardian_token_usage_histograms, guardian_review_metric_tags,
decision/terminal_status/failure_reason/approval_request_source/
reviewed_action/session_kind/optional_bool/bool/risk_level/
user_authorization/outcome tags), elicitation 8
(guardian_elicitation_review_request validation order,
meta_requests_approval_request, metadata_str,
metadata_owned_string, response-from-decision, decline with/
without message, auto meta), execution 9 (runtime record
submit/next/admit/interrupt/retry_at, start_review_turn,
wait_for_guardian_review, event_matches_turn,
interrupt_and_drain_turn), conversation 11 (checkpoint history,
state default/from/cursor/count/reset/admit/complete/commit/
checkpoint_with/snapshot/take_history), review_state 8
(transcript_mode, record_transcript, for_session, commit_snapshot,
fork_snapshot, fork_history, admit_node_repl_evidence, selection/
source shapes).  Production deviations fixed in the round-22
module: metadata_owned_string trimmed ASCII only where Rust
str::trim is Unicode White_Space; sanitize_metric_tag_value
mapped UTF-8 bytes where Rust maps chars (one underscore per
non-ASCII char); metadata lookup took the first assoc entry
where a serde_json Map keeps the last value; NotSubmitted Debug
rendered a raw reason string where upstream renders the
NotSubmittedReason variant (new module carries the enum).
Constraint probes in selftest: Unicode sanitize/trim, last-wins
metadata, elicitation schema/tool_params declines and synthetic
id, wait-loop error retention with negative TTFT clearing,
not-started wording, conversation reset/take_history.  Host
effects (telemetry, runtime futures, deadline/cancel races)
enter as injected fields/callbacks; no platform arms,
platform_verified = false.  ococ overlap registered only: no
ococ guardian reviewer code.  Build: TMPDIR=
~/workspace/.tmp-cache/sand47 dune build -j2 --build-dir
~/workspace/.build-sandbox-r47 selftest exe green; selftest 438
checks, all pass (435 + 3 new).  Remaining absent-by-name:
network-proxy 5, execpolicy parser/amend residual, mxc 2, linux
bwrap.rs filesystem-arg helpers; guardian absent-by-name 0,
plan-only 0.  No push (integrator).

## Completeness deepening round 48: guardian denial enforcement + negative probes (2026-12-25)

Census at 6f530140 vs upstream 52baeae: remaining plan-only 0
(round 4, re-verified; platform arms stay labelled unverified,
never fake-green).  Guardian absent-by-name is 0 since round 43,
so this round embodied the denial-enforcement composition in
codex_guardian_denial_enforcement_semantics.ml (semantic name,
464 lines): is_dangerous_command.rs composition 12 bodies
(dangerous_command_match/_for_platform/_with_depth, exec/env/
trap arms, dangerous_powershell_words_match,
dangerous_powershell_literal_words_match,
powershell_commands_are_independent) with the Windows arm wired
from the mount-policy transcription (Codex_dangerous_command
cannot reference it: approval -> dangerous, mount -> approval
would cycle; wrapper recursion re-enters the composition so
sudo-wrapped Windows-dangerous commands still block, depth > 8
fails closed as Other).  Negative probes 85 executing the
verified bodies: dangerous spellings 45, guardian assessment
fail-closed 26 (duplicate outcome either order, unknown/non-
string fields, scored p_deny float/string/exponent/out-of-range,
threshold boundary denies, >10_000 errors, two-object prose
fails), execpolicy forbidden 7 (forbidden beats allow, host-
executable resolution gate, sudo layering), approval-never 7.
Production deviations fixed in Codex_dangerous_command, all
found by adversarial probes (forbidden rm -f reaching None):
double-quoted and backtick substitutions were unscanned; a
substitution inner head inherited the outer word buffer/literal
flag/redirect target (X=$(rm -rf) and > $(rm -rf) missed);
process substitution and ! negation hid commands; an fd-number
redirect prefix (2>/dev/null rm -rf) became the command name;
&> broke the command so a following arg looked like a head;
heredoc bodies were walked as commands (false positive, now
stripped quote-aware); extract_bash_command used basename
equality where detect_shell_type recurses on file_stem
(bash.exe/bash.sh/sh.exe missed, now reuses
Codex_shell_detection_semantics); Windows executable key
rejected the empty stem (".exe" -> Some "" upstream).
Upstream-missed spellings stay missed (semantic 1:1): env -u,
sudo -u, xargs, $'rm' ansi-c quoting, non-literal heads.
Unterminated substitution still flags where tree-sitter
has_error returns None (fail-closed direction; error recovery
registered).  No platform arms execute;
platform_verified = false.  ococ overlap registered only: no
ococ guardian denial-enforcement code.  Build: TMPDIR=
~/workspace/.tmp-cache/sandbox48 dune build -j2 --build-dir
~/workspace/.build-sandbox-r48 selftest exe green; selftest 441
checks, all pass (438 + 3 new).  Remaining absent-by-name:
network-proxy 5, execpolicy parser/amend residual, mxc 2, linux
bwrap.rs filesystem-arg helpers; guardian absent-by-name 0,
plan-only 0.  No push (integrator).

## Completeness deepening round 49: guardian caps/image budget + sandbox interception probes (2026-12-25)

Census at 9eda94f2 vs upstream 52baeae: remaining plan-only 0
(round 4, re-verified; platform arms stay labelled unverified,
never fake-green).  Guardian-context absent-by-name reached 0:
the last two production bodies, prepare_context_with_caps and
prepare_sync_images (preparation/mod.rs), are embodied in
codex_guardian_context_caps_image_budget_semantics.ml
(semantic name, <= 2,000) together with prepare_context /
prepare_async_context / prepare_sync_context_with_facts
orchestration: presentation target/placeholder mapping,
context_preparation / conversation_transcript /
sync_preparation error sections in upstream order,
enclosing-call search (sync + first nested planned action +
first enclosing text entry within min(tool_tokens, 9_000)*4
bytes), placeholder push at offset == entries, borrowed-path
transcript-section emptying, retain_new_reviews then async
elastic apply then prepare_sections then frame flag, and the
fixed image budget (elastic retain-only; no window drops all;
min(10_000, window - history saturating); overflow with >1
image keeps only the last via the countdown closure and
re-estimates; still over drops all; enclosing
fixed_image_budget always overwritten).  Host effects enter as
injected callbacks; platform_verified = false.

Negative interception probes in
codex_sandbox_negative_interception_probes.ml execute the
production bwrap argv (Codex_bwrap.create_bwrap_command_args
+ --as-pid-1 launcher) with commands attempting forbidden
actions and assert the system blocks them (non-zero exit and
effect absent on host): write outside workspace, delete host
file, write .git, write .codex, read-only-policy write, and
network egress to 1.1.1.1:53 under --unshare-net, plus the
write-inside-workspace positive control -- 7 probes, all
blocked in this VM.  Variant honesty: the full argv cannot
set up here (nested VM refuses the /proc mount), so the suite
ran the labelled proc-omitted variant (only the --proc pair
removed); environment-unavailable is an explicit skip, never
a pass, and platform_verified stays false.  ococ overlap
registered only: no ococ guardian-context or sandbox-probe
code.  Build: TMPDIR=~/workspace/.tmp-cache/sandbox49 dune
build -j2 --build-dir ~/workspace/.build-sandbox-r49 selftest
exe green; selftest 444 checks, all pass (441 + 3 new).
Remaining absent-by-name: network-proxy 5, execpolicy
parser/amend residual, mxc 2, linux bwrap.rs filesystem-arg
helpers; guardian absent-by-name 0, plan-only 0.  No push
(integrator).

## Completeness deepening round 50: guardian section contributors + interception expansion (2026-12-25)

Census at ea85c5db vs upstream 52baeae: remaining plan-only 0
(round 4, re-verified; platform arms stay labelled unverified,
never fake-green).  Guardian absent-by-name stays 0 (since
round 43); this round deepens the round-20 shallow pins of the
guardian-context section contributor cluster into executing
bodies in codex_guardian_context_section_contributors_
semantics.ml (semantic name, 1,574 lines): 65 bodies semantic
1:1 under upstream names across action.rs 10, authorization.rs
6, verified_answers.rs 7, native_tool_call.rs 5,
subagent_reply.rs 4 (with the AgentPath validators it calls),
trusted_skills.rs 9, trusted_tool.rs 9,
guardian_tool_descriptions.rs 6, sender_user_messages.rs 2
and permissions.rs 7 (the last previously absent from the
shallow module).  The JSON value model executes
sort_all_objects and the serde_json compact/pretty renders
for_mcp measures, honouring preserve_order insertion
(arguments_preview appends last, or keeps its slot when
already present); numbers keep their source lexeme (registered;
probes use integers).  Token measurement reuses the round-22
budget bodies, truncation the round-20 truncate_text; host
effects enter as injected inputs.  41 negative probes, all
pass; platform_verified = false.

Production deviations fixed in codex_guardian_context_
preparation, all found by adversarial probes: debug_string
was json_escape, rendering Rust Debug controls as \u000b where
upstream renders \u{b} (and \0 / \u{7f} likewise, copy-style
from this track's execpolicy transcription); json_escape
missed the serde_json \b and \f short escapes;
agent_path_valid accepted any absolute path where AgentPath
requires /root[/segment...] or exactly /morpheus with
lowercase/digit/underscore segments (root/./.. reserved, no
trailing slash); subagent_reply_id dropped the empty-suffix
case where strip_prefix("amsg_") yields Some "" and renders
"fco_".

Negative interception probes expanded 7 to 19 in
codex_sandbox_negative_interception_probes.ml, still executing
the production bwrap argv with forbidden actions asserted
blocked (non-zero exit, effect absent on host): append,
truncate, rename, mkdir and chmod of host territory, symlink
and dotdot escapes, .agents/.aws carve-outs, loopback-only
network namespace (bwrap brings lo up, so loopback itself
works; the interception is that no other interface exists),
UDP egress to 1.1.1.1:53, and read-only-policy delete, on top
of the round-49 seven.  All 19 blocked in this VM under the
labelled proc-omitted variant (nested VM refuses the /proc
mount); environment-unavailable stays an explicit skip, never
a pass, and platform_verified stays false.  ococ overlap
registered only: no ococ guardian-context section-contributor
or sandbox-probe code.  Build: TMPDIR=
~/workspace/.tmp-cache/sandbox50 dune build -j2 --build-dir
~/workspace/.build-sandbox-r50 selftest exe green; selftest
447 checks, all pass (444 + 3 new).  Remaining absent-by-name:
network-proxy 5, execpolicy parser/amend residual, mxc 2,
linux bwrap.rs filesystem-arg helpers; guardian
absent-by-name 0, plan-only 0.  No push (integrator).

## Completeness deepening round 51: linux bwrap filesystem-arg helpers (2026-12-25)

Census at e85d0619 vs upstream 52baeae: remaining plan-only 0
(round 4, re-verified; platform arms stay labelled unverified,
never fake-green).  Guardian absent-by-name stays 0 (since
round 43); this round clears the residual ledger's oldest
entry, the linux-sandbox bwrap.rs filesystem-arg helpers,
embodied semantic 1:1 under upstream names in
codex_linux_bwrap_filesystem_args_semantics.ml (semantic name,
1,879 lines): 58 bodies -- BwrapOptions::default,
should_unshare_network, ProcAccess::mask,
FileIdentity::from_metadata, SyntheticMountTarget surface (8),
create_bwrap_command_args / create_full_filesystem_args /
create_filesystem_args, MountPlanning::check_cancelled,
verify_pin, opened_path, check_restriction_case, MountSources
pin/finish_reads/last_covering/covering/file_type/mask_empty/
bind/record/read_source/read_destination,
validate_mount_source, finish_bind, expand_unreadable_globs /
expand_globs / split_glob_pattern / glob_files, path_to_string,
path_depth, canonical_target_if_symlinked_path,
append_mount_target_parent_dir_args, check_mask_ancestors,
plan_read_only_mount, append_read_only_subpath_args,
mask_denial, validate_unreadable_root,
append_existing_unreadable_path_args,
is_within_allowed_write_paths, transient_empty_metadata_path,
directory_is_empty, first_writable_symlink_component_in_path,
find_first_non_existent_component, plus Rust path algebra
(components/ancestors/starts_with/strip_prefix/component Ord,
absolutize) and the globset matcher.  Host effects enter
through an injected host record; 42 negative/constraint
probes, all pass; platform_verified = false.

Production deviations fixed, all found by adversarial probes:
plan_read_only_mount masked the carveout itself for a missing
chain where upstream masks the first missing component;
validate_mount_source picked the first sorted denial where
upstream finds the deepest denied ancestor; ProcAccess::mask
rejected /proc/+<pid>/fd (Rust u32 parse accepts '+') and
accepted overflowing pids; append_mount_target_parent_dir_args
dropped ancestors when the anchor was not an ancestor
(upstream take_while emits to the root) and emitted parent
--dirs deepest-first where bwrap needs shallowest-first; path
sorting was string order where PathBuf Ord is component order
(/a/b before /a-b); unreadable directory masks used mode
0o555 where upstream seals 0 (0o111 only with a writable
descendant, whose parent --dirs are recreated before the
seal); expand_unreadable_globs matched directories, followed
child symlinks, swallowed search-root/walk errors, and dropped
the search root from the cap wording (upstream: regular files
only, follow_links false, Fatal); the managed-profile
resolver dropped deny roots/globs entirely under a root write
grant and swallowed glob-expansion errors -- fail-open, now
the writable "/" root is synthesized with deny masks under it
and expansion errors propagate.  ococ overlap registered
only: no ococ bwrap mount planner.  Build: TMPDIR=
~/workspace/.tmp-cache/sand51 dune build -j2 --build-dir
~/workspace/.build-sandbox-r51 selftest exe green; selftest
450 checks, all pass (447 + 3 new), interception probes still
blocked.  Remaining absent-by-name: network-proxy 5,
execpolicy parser/amend residual, mxc 2; linux bwrap.rs
filesystem-arg helpers cleared, guardian absent-by-name 0,
plan-only 0.  No push (integrator).

## Completeness deepening round 52: execpolicy parser/amend/error (2026-12-25)

Census at dde84f3b vs upstream 52baeae: remaining plan-only 0
(round 4, re-verified; platform arms stay labelled unverified,
never fake-green).  Guardian absent-by-name stays 0 (since
round 43); this round clears the residual ledger's execpolicy
parser/amend entry, embodied semantic 1:1 under upstream
names in codex_execpolicy_parser_amend_semantics.ml
(semantic name, 705 lines): 54 bodies -- parser.rs
PolicyParser::{default,new,parse,build},
PolicyBuilder::{new,add_rule,add_network_rule,
add_host_executable,add_pending_example_validation,
validate_pending_examples_from,build},
PendingExampleValidation, parse_pattern,
parse_pattern_token, parse_examples,
parse_literal_absolute_path, validate_host_executable_name,
parse_network_rule_decision, attach_validation_location,
parse_example, parse_string_example, parse_list_example,
policy_builder, policy_builtins::{prefix_rule,network_rule,
host_executable}, dialect f-string enable, globals registry,
eval_module wrapper (29); amend.rs AmendError Display (12
arms), blocking_append_allow_prefix_rule,
blocking_append_network_rule, append_rule_line,
append_locked_line (16); error.rs Error Display (2 arms),
Error::location, error_location_from_file_span (4); lib.rs
re-export registry, main.rs Cli parse + dispatch (3); shlex
split/join (2).  54 negative/constraint probes, all pass;
platform_verified = false.

Production deviations fixed in codex_execpolicy, all found
by adversarial probes: host_executable name "." / ".."
accepted where Path components/file_name reject both;
shlex example splitting missed char::is_whitespace
separators beyond ASCII space/tab/newline (VT/FF/NBSP now
split) and accepted a trailing backslash shlex rejects;
builtin calls silently ignored unknown/duplicate keywords,
extra positionals, a non-bool canonical_matching, and a
missing host_executable paths argument; amend created
policy directories recursively where upstream create_dir is
single-level (missing grandparent is CreatePolicyDir, never
mkdir -p -- this supersedes the round-459 unit-scan note,
whose upstream test only ever creates one level under an
existing temp dir), treated a bare file name as
MissingParent and "/" as a directory (Path::parent is ""
and None), deduped without str::lines CR stripping, read
invalid UTF-8 where read_to_string fails, classified open
failures as read failures, swallowed lock failures, and
rendered io errors without "(os error N)"; serde_json \b /
\f short escapes missing from amend rendering;
example-validation locations always claimed column 1.
Registered residual: starlark call-error wording, location
end span, AbsolutePathBuf normalization, shlex double-quote
backslash/comment handling, SerializePrefix/
SerializeNetworkRule/PolicyMetadata arms (unreachable /
dead upstream).

Negative interception probes expanded 19 to 33 in
codex_sandbox_negative_interception_probes.ml, still
executing the production bwrap argv with forbidden actions
asserted blocked (non-zero exit, effect absent on host):
/etc and /usr writes, hardlink and rename-to-host escapes,
cp/dd overwrite of a host file, .git file delete, .codex
subdir creation, .agents file truncate, excluded-/tmp
write, connect to a host loopback listener, IPv6 egress,
hostname change (no uts unshare upstream; capability check
is the interception), and host pid invisibility under
--unshare-pid, on top of the round-49/50 nineteen.  All 33
blocked in this VM under the labelled proc-omitted variant
(nested VM refuses the /proc mount);
environment-unavailable stays an explicit skip, never a
pass, and platform_verified stays false.  Actions upstream
permits inside the private namespaces (tmpfs mount, chroot)
are not asserted blocked; upstream allowances stay
labelled, never tightened.  ococ overlap registered only:
no ococ execpolicy or sandbox-probe code.  Build: TMPDIR=
~/workspace/.tmp-cache/sandbox52 dune build -j2 --build-dir
~/workspace/.build-sandbox-r52 selftest exe green; selftest
453 checks, all pass (450 + 3 new), interception probes
still blocked.  Remaining absent-by-name: network-proxy 5,
mxc 2; execpolicy parser/amend residual cleared, guardian
absent-by-name 0, plan-only 0.  No push (integrator).

## Completeness deepening round 53: credential broker environment + mxc residual (2026-12-25)

Continuing the round-52 ledger vs upstream 52baeae: this round
clears the last absent-by-name entries -- network-proxy 5
(host_bindings, env_entry, matches_value,
brokered_credential_value_env_keys,
brokered_credential_env_keys) and mxc 2 (unicode_paths,
log_launch) -- embodied semantic 1:1 under upstream names in
codex_credential_broker_environment_semantics.ml (semantic
name, 1424 lines): 27 bodies -- credential_broker/environment.rs
CredentialBrokerContext::{from,debug,prepare_child_environment,
capture,with_fallbacks}, CredentialBrokerState::environment,
push_unique_key, update_brokered_credentials_marker,
brokered_credential_{dummy,marker,value,binding}_env_keys,
marked_credential_dummy_env_keys,
credential_broker_provider_context_env_keys,
credential_broker_provider_sources_allowed,
is_credential_broker_provider_env_key,
brokered_credential_env_keys (17); credential_broker.rs
host_bindings, env_entry, env_value, set_env_value,
remove_env_value, env_key_matches (6); configured.rs
matches_value, valid_environment_key (2); mxc policy.rs
unicode_paths, windows.rs log_launch (2).  The broker marker
is untrusted input upstream: malformed JSON, unsupported keys
and user-replaced values are ignored, never repaired -- that
allowance is kept exactly, not tightened.  Env is an
association list; upstream HashMap iteration order is
unspecified where it matters (duplicate spellings under
Windows case-insensitive matching), so order-sensitive results
follow the caller's list order.  on_windows mirrors
cfg!(windows) in env_key_matches: exact match elsewhere.
47 negative/constraint probes, all pass; platform_verified =
false (the MXC bodies are Windows-host semantics transcribed,
not run).

Production deviations fixed: codex_aws_sigv4_signing env
helpers matched keys case-insensitively on every platform,
so a lowercase aws_secret_access_key triggered the snapshot
on Linux where upstream env_key_matches is exact off Windows
(now exact, case-insensitive only under on_windows);
codex_proxy_windows_residual broker key-listing bodies were
shallow suffix-inventing stubs (key ^ "_DUMMY" / "_MARKER")
and now delegate to the embodied environment.rs semantics.

Negative interception probes expanded 33 to 47 in
codex_sandbox_negative_interception_probes.ml, still
executing the production bwrap argv with forbidden actions
asserted blocked (non-zero exit, effect absent on host):
symlink-to-.git write, mv/chmod/dd/delete/append/mkdir
against the .git/.agents/.aws carve-outs, rm through the
outside symlink, unix-socket bind creation in host territory,
/root and /etc creation, read-only-policy mkdir, and symlink
creation in host territory, on top of the round-49/50/52
thirty-three.  All 47 blocked in this VM under the labelled
proc-omitted variant (nested VM refuses the /proc mount);
environment-unavailable stays an explicit skip, never a
pass, and platform_verified stays false.  Two upstream
allowances are labelled, never tightened: mv out of a ro
carve-out degenerates across the mount to copy+delete, where
the copy is a permitted read and only the delete is refused
(the rename probes assert non-zero exit + source intact; a
copy may exist), and connecting to an existing host unix
socket through the ro-bind is permitted upstream (daemon
sockets masked separately), so the socket probe asserts bind
creation in host territory instead.  ococ overlap registered
only: no ococ credential-broker-environment or sandbox-probe
code.  Build: TMPDIR=~/workspace/.tmp-cache/sandbox53 dune
build -j2 --build-dir ~/workspace/.build-sandbox-r53
selftest exe green; selftest 457 checks, all pass (453 + 4
new), interception probes 47/47 blocked.  Remaining
absent-by-name: 0 (network-proxy and mxc cleared); guardian
absent-by-name 0, plan-only 0.  No push (integrator).

## Completeness deepening round 54: violation/spawn/terminal/lib (2026-12-25)

Census at a3ae119a vs upstream 52baeae: remaining plan-only 0
(round 4, re-verified), absent-by-name 0 (round 53); this round
re-embodies the shallow production projections of
sandboxing/src/{violation,terminal_queries,spawn,
linux_pid_namespace,lib}.rs plus the manager.rs transform-error
surface under upstream names in
codex_sandbox_violation_spawn_semantics.ml (semantic name, 1069
lines): 52 bodies -- violation 18 (keyword table, backend
names, filesystem_reason_from_output stream/keyword order,
detect incl. Linux-only SIGSYS, record messages verbatim,
extract_denied_path_from_text per-line/per-marker loop,
executor-managed check, Debug option renderings),
terminal_queries 10 (query table, responder process state
machine, DEC private-mode answer, factored pump ordering,
pending flush, channel capacity 128), spawn 14 (options/
request projections, dispatch tty>stdin_open, Windows arm
error precedence missing-request > codex_home > program UTF-8,
session command/params, overrides field-for-field mapping,
tracing name, terminal size, ChildFds arms),
linux_pid_namespace 4 (default Isolate, exact FromStr),
lib/manager error 6 (non-Linux bwrap warning None, transform
error Display/source/cfg gates, CodexErr mapping, re-export
census 39).  42 negative/constraint probes, all pass;
platform_verified = false (Windows/macOS arms transcribed,
not run).  Upstream allowances kept exactly, never tightened:
denial keywords match as bare substrings (benign "sandbox" in
stderr with non-zero exit classifies policy_denied), success
exits never classify, unknown CSI passes through, DEC mode
over 10 digits unanswered.

Production deviations fixed: (1) codex_sandbox_manager
extract_denied_path_from_text stopped at the first marker type
found on a line, so "/a: permission denied; bar: operation not
permitted" returned None where upstream tries the next marker
and returns /a; now the exact per-line/per-marker loop with
Rust lines() CRLF handling.  (2) manager spawn_options had an
invented stdin/stdout/stderr shape; now upstream tty/
stdin_open/inherited_fds.  (3) manager
windows_sandbox_filesystem_overrides was a read/write-roots
projection and both spawn-plan builders (platform_spawn,
session_spawn) dropped read_roots_include_platform_defaults
and both deny lists and conflated Some [] with None; the type
is now the upstream five fields and both mappings are
field-for-field.  (4) codex_sandbox_core_residual
record_network_sandbox_violation quoted the NetworkMode Debug
(Some("Full")) and did not escape string Debug; mode is now
unquoted Some(Full) and strings escape per Rust Debug.

Negative interception probes expanded 47 to 61 in
codex_sandbox_negative_interception_probes.ml, still executing
the production bwrap argv with forbidden actions asserted
blocked (non-zero exit, effect absent on host): chmod/append
against .git/config, delete/mkdir/truncate against .aws,
rename of a host file into the workspace, write through a
symlink created inside the workspace (creation permitted
upstream, write refused), mkfifo/touch/tee/sed -i/python-write
against host territory, chmod of the workspace parent, and
read-only-policy append, on top of the round-49/50/52/53
forty-seven.  All 61 blocked in this VM under the labelled
proc-omitted variant (nested VM refuses the /proc mount);
environment-unavailable stays an explicit skip, never a pass,
and platform_verified stays false.  The rename-in probe keeps
the labelled cross-mount copy allowance (source intact is
asserted, a copy may exist).  ococ overlap registered only:
no ococ violation/spawn semantics code.  Build:
TMPDIR=~/workspace/.tmp-cache/sandbox54 dune build -j2
--build-dir ~/workspace/.build-sandbox-r54 selftest exe green;
selftest 465 checks, all pass (5 new round-54 checks),
interception probes 61/61 blocked.  Remaining absent-by-name
0, guardian absent-by-name 0, plan-only 0.  No push
(integrator).

## Completeness deepening round 55: guardian/bwrap/execpolicy launch boundary (2026-12-25)

Census at d97d5003 vs upstream 52baeae: remaining plan-only 0
(round 4, re-verified), absent-by-name 0 (round 53), guardian
absent-by-name 0 (round 43); this round re-embodies the shallow
production projections at the guardian/bwrap/execpolicy launch
boundaries under upstream names in
codex_sandbox_launch_boundary_semantics.ml (semantic name, 916
lines): 48 bodies -- linux.rs 16 (register_self_helper once-cell,
seal metric outcome, pinned prepare gate/alias/UTF-8, rewrite
with native_program cleared and insert-at-2 flag order,
attached-fd push order, seal transition with other-error retry,
mode resolve, uses_legacy_landlock, WSL1 gate, ambient_tmpdir
profile JSON with serde_json sorted Map keys, prepare argv
insert order, transparent-tcp route gate, helper arg0 Rust
file_name + UTF-8, command args), linux_policy.rs 13 (binding
for_policy/needs_encoding, linux_helper_permissions root
encoding + legacy check, bind environment ceiling/check-legacy/
returned decisions, bind paths tmpdir/deny-glob arms, implicit
tmpdir filter, home suffix, config-text and glob-directory
validation, bound-path resolve), execpolicy migration/check 12
(should_remove_rule, strip_banned_allow_rules, strict serde
Vec<String> parse, migration/clean/marker decisions, marker
filename/contents, format_matches_json, decision max,
load_policies, check run), guardian boundary 7 (environment-id
byte limit, executor no-id-check allowance, host vs executor
glob sort, feedback status table, bounded buffer exact cap,
score authorization equality).  45 negative/constraint probes,
all pass; platform_verified = false.  Upstream allowances kept
exactly, never tightened: executor guardian permissions skip
the environment-id bound, a non-InvalidData/Unsupported seal
error stays Pending and retries next launch, host denied globs
keep policy order, --transparent-tcp without a managed route
emits nothing, and /dev/shm is writable inside the bwrap argv
(observed this round; not asserted blocked).

Production deviations fixed: (1) linux_helper_encode_entries
computed full_read as any readable :root entry, appending a
:root Read entry even under a denied-read restriction where
has_full_disk_read_access is false, and dropped the legacy
equivalence check entirely when the ceiling was gone (upstream
still errors Unsupported for an unrepresentable original); both
now exact, with the legacy comparison injected.  (2)
bind_linux_paths kept TMPDIR/deny-glob paths un-normalized
(/a/b/../c stayed literal, implicit-root matching missed
normalized explicit grants), accepted NUL in bound paths, and
inserted a home directory containing glob metacharacters or a
backslash into deny globs unvalidated; now lexical absolutize,
config-text validation, and validate_glob_directory, all with
upstream wording.  (3) linux_prepare_argv arg0 used
Filename.basename, so /opt/codex-linux-sandbox/. fell back to
the bare name where Rust file_name returns the component, and
non-UTF-8 exe paths were returned where to_str fails; pinned
prepare modelled neither attached fds nor native_program
clearing nor the seal retry transition.  (4) execpolicy
should_remove_rule scanned pattern JSON loosely: tab whitespace
and \u escapes were missed (banned rules survived), trailing
commas and missing commas were accepted (rules removed that
serde_json keeps); now a strict Vec<String> parser with
surrogate pairs.  prefix_rule_migration swallowed every policy
read error (permission, invalid UTF-8), truncated the policy
file in place via open_out, created codex_home single-level
with errors swallowed, and wrote the marker check-then-create;
now NotFound-only tolerance, read/write seek+set_len rewrite,
create_dir_all, noclobber marker, try_exists errors propagate.
(5) The duplicate check module rendered heuristics matches
under a "heuristics" tag (upstream heuristicsRuleMatch),
pretty-printed only the top level, missed \b/\f escapes, and
load_policies merged per-file overlays with invented error
wording; now serde shape, full pretty indent, one parser across
files, anyhow wording, invalid-UTF-8 read failure.

Negative interception probes expanded 61 to 77 in
codex_sandbox_negative_interception_probes.ml, still executing
the production bwrap argv with forbidden actions asserted
blocked (non-zero exit, effect absent on host):
chmod/append/truncate/mkdir against the .git/.agents/.aws
carve-outs, append through a created symlink to a host file, cp
creation, python rename/unlink and truncate(1) against host
territory, /sys and /run creation, read-only chmod and symlink
creation, write via /proc/self/root, and mknod, on top of the
round-49/50/52/53/54 sixty-one.  All 77 blocked in this VM
under the labelled proc-omitted variant (nested VM refuses the
/proc mount); environment-unavailable stays an explicit skip,
never a pass, and platform_verified stays false.  ococ overlap
registered only: no ococ guardian/bwrap/execpolicy
launch-boundary code.  Build:
TMPDIR=~/workspace/.tmp-cache/sandbox55 dune build -j2
--build-dir ~/workspace/.build-sandbox-r55 selftest exe green;
selftest 470 checks, all pass (465 + 5 new round-55 checks),
interception probes 77/77 blocked.  Remaining absent-by-name 0,
guardian absent-by-name 0, plan-only 0.  No push (integrator).

## Completeness deepening round 56: dangerous-command boundary (2026-12-25)

Census at 117703bb vs upstream 52baeae: remaining plan-only 0
(round 4, re-verified), absent-by-name 0 (round 53), guardian
absent-by-name 0 (round 43); this round re-embodies the shallow
production projections at the dangerous-command / exec-policy
origin boundary under upstream names in
codex_dangerous_command_boundary_semantics.ml (semantic name,
688 lines): 48 bodies -- is_dangerous_command.rs 11 (host
platform, match/for-platform/with-depth with the wrapper-depth
ceiling failing closed as Other, PowerShell words/literal-words
matches, executable lookup key with Windows drive/suffix rules
and empty stem kept, exec/env/trap arms, rm force-option scan),
windows_dangerous_commands.rs 21 (windows entry order,
structured independent PowerShell lowering before opaque words,
independence gate, words/literal-words/classify, CMD body gate
and segment rules, direct GUI launch, embedded operator split,
force-delete segments, CMD flag helpers, URL capture + parse,
basename/executable tables, invocation parsing),
core exec_policy.rs 16 (origin classification, PowerShell
origin, commands-for-exec-policy lowering selection, unmatched
decision with the Windows-managed-without-backend gate,
managed-restrictions shape, prompt rejection, policy-match,
banned-prefix table, prompt/forbidden/rejected reason
derivation with last-of-equal-length tie wins, shlex render,
default policy path, sandbox-override, child policy reuse).
44 negative/constraint probes, all pass; platform_verified =
false.  Upstream allowances kept exactly, never tightened: a
dangerous word in a non-head position of an independently
lowered PowerShell command is not flagged, force-delete
matching is segment-wide (echo Remove-Item -Force matches),
classify names rundll32/mshta without .exe while direct launch
accepts both, rm -force matches via the f in the cluster,
--force=x does not, and an unknown dash flag in a PowerShell
invocation skips only itself so its separate value becomes the
bare-word rest (-ExecutionPolicy Bypass -Command ...).

Production deviations fixed: (1) is_dangerous_powershell never
took the structured path, classifying every script with the
opaque word rules, so echo start <url> was flagged where
upstream's independent literal lowering leaves it unflagged;
now try_parse_powershell_commands + independence gate +
per-command literal classification, opaque otherwise (pipes,
alias rebinding and ShellExecute markers stay opaque).
(2) looks_like_url required an http(s):// substring and
truncated at the first punctuation/space, accepting
https://example.com:99999, https://999.999.999.999 and a space
in the authority while rejecting http:example.com,
http:///example.com and backslash separators; now the upstream
regex capture plus WHATWG special-scheme Url::parse acceptance
(tab/LF/CR stripping, slash/backslash skipping, userinfo,
port <= 65535, bracketed IPv6, numeric-tail IPv4 validation).
(3) parse_powershell_invocation required a non-empty attached
script, dropping -command: where upstream parses the empty
script to empty tokens.  (4) render_shlex_command quoted a
NUL-bearing argument where shlex::try_join fails and upstream
falls back to the plain space join.

Negative interception probes expanded 77 to 93 in
codex_sandbox_negative_interception_probes.ml, still executing
the production bwrap argv with forbidden actions asserted
blocked (non-zero exit, effect absent on host): chmod/rmdir of
the .git/.agents/.aws carve-out directories themselves,
new-file creation inside each carve-out, python chmod/mkdir
and dd/install creation in host territory, /var/tmp creation,
and read-only rename and workspace rmdir, on top of the
round-49/50/52/53/54/55 seventy-seven.  All 93 blocked in this
VM under the labelled proc-omitted variant (nested VM refuses
the /proc mount); environment-unavailable stays an explicit
skip, never a pass, and platform_verified stays false.  ococ
overlap registered only: no ococ dangerous-command
classification code.  Build:
TMPDIR=~/workspace/.tmp-cache/sandbox56 dune build -j2
--build-dir ~/workspace/.build-sandbox-r56 selftest exe green;
selftest 475 checks, all pass (470 + 5 new round-56 checks),
interception probes 93/93 blocked.  Remaining absent-by-name
0, guardian absent-by-name 0, plan-only 0.  No push
(integrator).

## Completeness deepening round 57: approval-request boundary (2026-12-25)

Census at 2ecdeb02 vs upstream 52baeae: remaining plan-only 0
(round 4, re-verified), absent-by-name 0 (round 53), guardian
absent-by-name 0 (round 43); this round re-embodies the shallow
production projections at the approval-request / legacy
SandboxPolicy protocol boundary under upstream names in
codex_approval_request_boundary_semantics.ml (semantic name,
~910 lines): 54 bodies -- protocol approvals.rs 22
(ExecPolicyAmendment new/command/From, NetworkApprovalProtocol
serde + Https aliases, NetworkPolicyRuleAction, the seven
guardian enum serde tables incl. GuardianReviewReason
#[serde(other)] Unknown, ExecApprovalKind default/names,
SANDBOX_RETRY_APPROVAL_PREFIX, ExecApprovalRequestEvent
starts_command/effective_approval_id/effective_available_
decisions/default_available_decisions, ElicitationRequest mode
tags, ElicitationAction, EscalationPermissions arms),
protocol.rs 18 (AskForApproval names + on-failure alias, five
GranularApprovalConfig allows_*, ReviewDecision
default/denied/opaque/serde names, NetworkAccess, SandboxPolicy
constructors + has_full_* + get_writable_roots_with_cwd,
WritableRoot is_path_writable/metadata-name), utils/absolute-path
14 (maybe_expand_home_directory, absolutize/normalize,
from_absolute_path[_checked], resolve_path_against_base,
join/join_literal, parent/ancestors, home_directory,
normalize_windows_device_path, Path components/starts_with/
equality).  44 negative/constraint probes, all pass;
platform_verified = false.  Upstream allowances kept exactly,
never tightened: from_absolute_path does not require an absolute
path, so a relative cwd/TMPDIR becomes a writable root under the
process cwd and ~/... expands through the home guard; ".." above
the absolutize base is silently dropped; has_full_disk_read_
access is unconditionally true; an explicitly empty
available_decisions list is honoured; a Deny-only network
amendment proposal offers no amendment decision; "/a/../b"
starts with "/a" (ParentDir is a literal component).

Production deviations fixed: (1) get_writable_roots_with_cwd
dropped relative cwd/TMPDIR entries and kept ./../trailing-slash
spellings verbatim, and the missing-.codex protection compared
the unnormalized cwd spelling, so "/ws/./" as cwd left the
explicit "/ws" root without the .codex carve-out; now cwd,
TMPDIR and explicit roots go through from_absolute_path
(home expansion, process-cwd resolution, lexical normalization)
exactly as upstream.  (2) path_starts_with was a string-prefix
check, so "/a" did not start with "/a/" or "/a/./" and
protected-entry matching was string equality, letting
"/ws/keep.txt/" and "/ws//keep.txt" past a protected entry;
now Rust component semantics throughout WritableRoot.  (3) The
ExecApprovalRequestEvent bodies were absent (starts_command,
effective_approval_id, effective/default_available_decisions),
as were ExecApprovalKind, SANDBOX_RETRY_APPROVAL_PREFIX, the
NetworkApprovalProtocol https_connect/http-connect aliases and
ReviewDecision serde names; all now in codex_approval.ml.  The
core-logic probe that pinned the old relative-cwd dropping was
rewritten to pin the upstream resolution instead.

Negative interception probes expanded 93 to 111 in
codex_sandbox_negative_interception_probes.ml, still executing
the production bwrap argv with forbidden actions asserted
blocked (non-zero exit, effect absent on host): dotdot through
dot and double-slash spellings, append through the .git
symlink's parent into .agents, rename-syscall/unlink/chmod
against carve-out contents, hardlink and symlink-to-victim
write-through, dd/cp/tee/sed overwrite of a host file, .codex
subdir and new-file creation, chmod of the workspace parent,
creation under /home, and read-only chmod/truncate, on top of
the round-49/50/52/53/54/55/56 ninety-three.  (mv of
.git/config out of the carve-out is the labelled upstream
copy+delete allowance, so that probe uses os.rename.)  All 111
blocked in this VM under the labelled proc-omitted variant
(nested VM refuses the /proc mount); environment-unavailable
stays an explicit skip, never a pass, and platform_verified
stays false.  ococ overlap registered only: no ococ
approval-request or sandbox-policy protocol code.  Build:
TMPDIR=~/workspace/.tmp-cache/sandbox57 dune build -j2
--build-dir ~/workspace/.build-sandbox-r57 selftest exe green;
selftest 480 checks, all pass (475 + 5 new round-57 checks),
interception probes 111/111 blocked.  Remaining absent-by-name
0, guardian absent-by-name 0, plan-only 0.  No push
(integrator).

## Completeness deepening round 58: domain-matcher/policy boundary (2026-12-25)

Census at 32ac38a6 vs upstream 52baeae: remaining plan-only 0
(round 4, re-verified), absent-by-name 0 (round 53), guardian
absent-by-name 0 (round 43); this round re-embodies the shallow
production projections at the network domain allow/deny
boundary under upstream names in
codex_domain_policy_boundary_semantics.ml (semantic name,
~1050 lines): 49 bodies -- domain_matcher.rs 18
(DomainPatternSet new/is_match/may_restrict_ip/restricts_ip,
canonical allow/deny/review patterns, restrictive identity,
canonical/validated pattern, normalize_host/dns/ip-literal,
unscoped_ip_literal, normalize/expand pattern, global-wildcard
check, byte-glob matches), policy.rs 21 (Host parse/as_str,
numeric_host_address, is_loopback_host, is_local_literal,
is_default_proxy_bypass_host, canonical_ip_for_restrictions,
is_non_public ip/ipv4/ipv6, ipv4_in_cidr,
is_private_network_ip, compile allow/deny lists, DomainPattern
parse_for_constraints/allows, parse_domain_for_constraints,
normalize_domain, domain_eq, subdomain-or-equal/strict), std
helpers 10 (Ipv4/Ipv6/IpAddr parse, Ipv6/IpAddr Display,
to_canonical, to_ipv4, to_ipv4_mapped, is_loopback, WHATWG
UrlHost IPv4 arm).  35 negative/constraint probes, all pass,
each cross-checking production against the semantics bodies;
platform_verified = false.  Upstream allowances kept exactly,
never tightened: numeric WHATWG spellings restrict through
numeric_host_address but do not qualify as loopback/local/
NO_PROXY-bypass literals (std parse only there); grant spelling
of an IPv6 literal is kept while deny/review compare by
canonical address; a scoped IP rule never restricts other
interfaces; "*.example.com" never matches the apex and "?" is
one byte, not one character.

Production deviations fixed: (1) is_ipv6_literal was a loose
group check accepting "1:2", "1::2::3" and "::::", so bracketed
patterns upstream rejects compiled; now strict std Ipv6Addr
parse (single "::", embedded dotted tail, no zone).
(2) canonical_ip_for_restrictions only knew dotted
::ffff:/64:ff9b:: spellings and restrictive_pattern_identity
only lowercased, so deny "0:0:0:0:0:0:0:1" did not restrict
::1 and deny/review identity differed from the canonical
address; now full parse + Rust Display compression.
(3) DomainPatternSet restricted literals only took dotted-quad/
IPv6 spellings, so deny "2130706433" / "0x7f000001" / "127.1"
did not restrict 127.0.0.1; now numeric_host_address feeds the
restricted set exactly as upstream, and restricts_ip matches
wildcards on the to_canonical form (NAT64 route still matches
as 64:ff9b::...).  (4) is_local_literal only knew loopback, so
canonical_allow_pattern dropped the wildcard-port
disqualification for private/link-local/ULA/CGNAT literals
("10.0.0.1:*" became a plain grant); now localhost or
non-public IP under std parse, unnormalized.  (5) seccomp
numeric_host_address missed the std IPv6 arm ("::1"/"fe80::1"
not numeric), while is_loopback_host/is_local_literal/
is_default_proxy_bypass_host routed through numeric spellings
upstream deliberately excludes and "::1" missed the NO_PROXY
bypass; all now std-parse-only.  (6) trim/pattern-whitespace
were ASCII-only; now Unicode White_Space as Rust trim /
char::is_whitespace.

Negative interception probes expanded 111 to 127 in
codex_sandbox_negative_interception_probes.ml, still executing
the production bwrap argv with forbidden actions asserted
blocked (non-zero exit, effect absent on host): python
truncate/unlink/chmod of .git/config, python rename of a
workspace file to host territory, hardlink of the host victim
appended through, truncate(1) zeroing the victim, recursive
cp of .git to host territory, touch in .agents, python append
in .aws, rmdir/chmod of the .codex carve-out, read-only
hardlink creation, rename of .agents contents into the
workspace, symlink replacement of .git/config, creation under
/opt, and unix-socket bind inside .git, on top of the
round-49/50/52/53/54/55/56/57 one hundred eleven.  All 127
blocked in this VM under the labelled proc-omitted variant
(nested VM refuses the /proc mount); environment-unavailable
stays an explicit skip, never a pass, and platform_verified
stays false.  ococ overlap registered only: no ococ
domain-matcher or network-policy code.  Build:
TMPDIR=~/workspace/.tmp-cache/sandbox58 dune build -j2
--build-dir ~/workspace/.build-sandbox-r58 selftest exe green;
selftest 485 checks, all pass (480 + 5 new round-58 checks),
interception probes 127/127 blocked.  Remaining absent-by-name
0, guardian absent-by-name 0, plan-only 0.  No push
(integrator).

## Completeness deepening round 59: execpolicy/bwrap/guardian evaluation (2026-12-25)

Census at fbe2e247 vs upstream 52baeae: remaining plan-only 0
(round 4, re-verified), absent-by-name 0 (round 53), guardian
absent-by-name 0 (round 43); this round re-embodies the shallow
production projections at the execpolicy-rules evaluation,
sandboxing bwrap candidate/warning, and guardian
decision-constraint boundaries under upstream names in
codex_execpolicy_bwrap_guardian_evaluation_semantics.ml
(semantic name, 1637 lines): 52 bodies -- execpolicy-rules 30
(Decision parse/Ord/serde, executable lookup keys incl. the
Windows arm, canonical_key, pattern matching, RuleMatch,
network protocol/host normalization, example validation,
keyed Policy from_parts/candidates/host-executable fallback,
check/check_multiple, Evaluation, preserves_managed_
requirements/can_weaken_fallback, RequirementsExecPolicy
fingerprint), sandboxing bwrap.rs 14 (warnings, WSL1 marker,
user-namespace probe outcome, join/split search-path gate,
candidate selection order, host_modifiable aggregation,
host_writable/replace-entry, sticky/owner-modify rules,
both_allow ordering, policy_can_write/read-only, checkout
rejection), guardian decision.rs 8 (spawn, timing attribution,
blocker, MCP requirements gate, require_guardian, full_access/
encrypted review, synchronous-review derivation, cancellation
abort).  43 negative/constraint probes, all pass, each
cross-checking production where a production body exists;
platform_verified = false.  Upstream allowances kept exactly,
never tightened: Decision::parse rejects the serde-only
"prompt-user", an exact match suppresses host fallback, a
Prompt network rule neither grants nor denies and a later
Allow overrides an earlier Forbidden, the namespace probe
reports access on spawn error/timeout/unrelated failure, a
failed policy resolution disqualifies the whole lookup, and
guardian None is never an implicit allow.

Production deviations fixed: (1) executable_path_lookup_key
returned None for "a/." (Rust file_name is "a") and returned
non-UTF-8 names where to_str fails; now trailing "." components
are dropped and invalid UTF-8 yields None.  (2) Example
validation rendered NUL-bearing examples quoted where
shlex::try_join fails; now shlex_try_join/render_example yield
"unable to render example" exactly.  (3) absolutize_path
expanded "~" only from a non-empty HOME env; now
maybe_expand_home_directory (passwd fallback, leading-slash
strip) as AbsolutePathBuf does.  (4) bwrap
current_user_can_modify used Unix.access alone, so an owned
read-only candidate counted unmodifiable and any error counted
as no; now owner-always plus EACCES/EROFS-no/other-error-
conservative-yes (ACL/euid divergence from faccessat2 stays
registered).  (5) Candidate selection canonicalized first, so
a symlink in a policy-writable directory pointing at a
protected target was accepted, the resolved alias was never
checked, sticky protection ignored child ownership and root,
a user-modifiable bwrap inside a checkout was accepted, "~/bin"
search entries and explicit program paths were joined onto
PATH entries, and an unset PATH searched the cwd; now lookup
replaceability, alias cwd/writable/replaceable checks, exact
sticky rule, checkout rejection, tilde/explicit handling, and
unset-PATH None, with read-only carve-out components exempt
from replacement as upstream.

Negative interception probes expanded 127 to 143 in
codex_sandbox_negative_interception_probes.ml, still executing
the production bwrap argv with forbidden actions asserted
blocked (non-zero exit, effect absent on host): python chmod
of .agents contents, utime of the host victim, install/mkdir/
socket creation in host territory, symlink creation in .aws,
makedirs/dd/tee/sed/truncate against the carve-outs, cp into
.codex, rename of the host victim into the workspace, hardlink
of .aws contents, creation under /usr, and read-only python
write, on top of the round-49/50/52/53/54/55/56/57/58 one
hundred twenty-seven.  All 143 blocked in this VM under the
labelled proc-omitted variant (nested VM refuses the /proc
mount); environment-unavailable stays an explicit skip, never
a pass, and platform_verified stays false.  ococ overlap
registered only: no ococ execpolicy-evaluation, bwrap-
candidate, or guardian decision code.  Build:
TMPDIR=~/workspace/.tmp-cache/sandbox59 dune build -j2
--build-dir ~/workspace/.build-sandbox-r59 selftest exe green;
selftest 490 checks, all pass (485 + 5 new round-59 checks),
interception probes 143/143 blocked.  Remaining absent-by-name
0, guardian absent-by-name 0, plan-only 0.  No push
(integrator).

## Completeness deepening round 60: linux helper boundary (2026-12-26)

Census at 8a96b77b vs upstream 52baeae: remaining plan-only 0
(round 4, re-verified), absent-by-name 0 (round 53), guardian
absent-by-name 0 (round 43); this round re-embodies the
linux-sandbox helper boundaries round 44 left shallow
(seccomp/mounts/fd_mount/exec_util/wslg/bazel_bwrap/inner_exe/
lib/main) under upstream names in
codex_linux_helper_boundary_semantics.ml (semantic name, 1374
lines): 55 bodies -- seccomp 14 (should_install fail-closed
under managed network, mode selection incl. VmSocketRestricted
fallback, no_new_privs-before-filter, deny/add x32 expansion
with the seven separate numbers, three mode rule tables,
socket-family matrix, filter actions, target-arch panic, BPF
arch gate/nr dispatch/Dword conditions, recvfrom allowance),
mounts 10 (Op::mode/at, render_argv per-op argv, --perms,
bind-fd vs verify-marker forms, relative-dest/stdio-fd errors,
preserved order, --die-with-parent splice, error
short-circuit), fd_mount 7 (marker split, descriptor parse,
stdio rejection, claim-once, take_attachment cloexec, absolute
dest, dev+ino match + close), exec_util 4, wslg 6
(mount_identity, ambiguity, duplicate-root three arms,
ensure_supported_path), bazel_bwrap 6 (release/package/runfiles
gates, resolve order, manifest), inner_exe 4, lib/main 4.
48 negative/constraint probes, all pass, each cross-checking
production where a production body exists, including a
classic-BPF evaluator executing the production compile_bpf
bytes against synthetic seccomp_data (arch mismatch returns
EPERM, x32 spellings denied, unknown syscall allowed);
platform_verified = false.  Upstream allowances kept exactly,
never tightened: recvfrom stays allowed in Restricted,
VmSocketRestricted denies AF_VSOCK only (request_key allowed),
a missing WSLg path is not a duplicate, and bazel candidate is
None outside debug runfiles.

Production deviations fixed: (1) Path::join invented a leading
slash for an empty root and never replaced on an absolute name;
now Rust join semantics.  (2) compare_path used byte order, so
".." sorted after "-x" and a leading "./" vanished; now
component enum order RootDir < CurDir < ParentDir < Normal.
(3) render_mounts appended the destination of a mount that had
just failed; render_argv returns Err before appending.
(4) fd-mount descriptor parsing accepted 0x/underscore/63-bit
spellings Rust i32 parse rejects; strict sign+digits+i32 range
in both verify paths.  (5) The inner-stage verify_fd_mounts
only checked descriptors were open; now the full fd_mount.rs
authentication (claim-once, stdio, absolute dest, dev+ino,
close).  (6) mount_identity split on spaces only, missing
tab-separated mountinfo; split_ascii_whitespace now.
(7) Bazel manifest values kept a trailing CR BufRead::lines
strips.  (8) inner_exe pin with a trailing separator silently
appended the flag; upstream index panic wording now.
(9) parse_sha256_hex accepted underscore hex pairs.  (10)
legacy_bundled_candidates used Filename.dirname, prefixing ./
for bare/relative exe names and duplicating under /; delegates
to the verified Rust-parent body.  (11) seal_bundled_bwrap
crashed End_of_file on a source that shrank after the size
check; bounded read yields the digest mismatch.  (12) The
linux_sandbox wslg_ensure_supported_path had invented wording
and no canonicalized arm; delegates to the verbatim body.

Negative interception probes expanded 143 to 159 in
codex_sandbox_negative_interception_probes.ml, still executing
the production bwrap argv with forbidden actions asserted
blocked (non-zero exit, effect absent on host): python
chmod/utime against the .aws/.git carve-outs, install/symlink/
mkdir/makedirs/dd/cp/tee/sed/rename/hardlink/truncate against
the carve-outs and host territory, creation under /var,
read-only python append, and unix-socket bind inside .aws, on
top of the round-49/50/52/53/54/55/56/57/58/59 one hundred
forty-three.  All 159 blocked in this VM under the labelled
proc-omitted variant (nested VM refuses the /proc mount);
environment-unavailable stays an explicit skip, never a pass,
and platform_verified stays false.  ococ overlap registered
only: no ococ seccomp/mount/fd-mount code.  Build:
TMPDIR=~/workspace/.tmp-cache/sandbox60 dune build -j2
--build-dir ~/workspace/.build-sandbox-r60 selftest exe green;
selftest 495 checks, all pass (490 + 5 new round-60 checks),
interception probes 159/159 blocked.  Remaining absent-by-name
0, guardian absent-by-name 0, plan-only 0.  No push
(integrator).

## Completeness deepening round 61: manager/policy-transform boundary (2026-12-26)

Census at c875dc84 vs upstream 52baeae: remaining plan-only 0
(round 4, re-verified), absent-by-name 0 (round 53), guardian
absent-by-name 0 (round 43); this round re-embodies the whole
policy-transform algebra plus manager selection/transform gates
round 45/55 left shallow (policy_transforms.rs, manager.rs,
linux.rs prepare) under upstream names in
codex_manager_policy_transform_boundary_semantics.ml (semantic
name, 1657 lines): 56 bodies -- policy_transforms 33
(normalize, normalize-with-context, materialize-additional,
merge, intersect, glob-depth merge/effective, granted-within-
request, retain/constrains deny, glob static prefix, overlap,
access_covers, root entry, materialize cwd/entry list,
resolve path, merge entries, merge/effective fs policy,
merge/effective network, effective profile, should-require
both arms, three is_empty definitions, resolve_access
precedence, read-deny matcher, full-disk write/read),
manager+linux 23 (platform sandbox, MITM CA readable root,
program_and_args, hash inputs, prepare-native order, error
Display/source, manager defaults/builders, select_initial,
should_sandbox, runtime readable paths, helper-network gate,
Auto-to-Require upgrade, backend selection, inherited-metadata
and helper-backend gates, sandbox_exe, route retention, MXC
validation, windows wrapper env allowlist, linux mode/WSL1/
arg0/argv).  50 negative/constraint probes, all pass, each
cross-checking production where a production body exists;
platform_verified = false.  Upstream allowances kept exactly,
never tightened: merge keeps Some({enabled: None}) because
AdditionalPermissionProfile::is_empty tests only the outer
options, a Tmpdir grant over an empty temporary-directory list
materializes to no entries even for Deny, effective network
merges by OR so an Enabled base stays Enabled under disabled
additional permissions, and transform select_initial is fed
the original request permissions, not the effective profile.

Production deviations fixed: (1) additional_permissions_is_empty
tested inner emptiness, so merge dropped Some({enabled: None});
now the protocol outer-options definition.  (2) launch
resolve_access sorted by depth only, so equal-depth Read/Write
order decided the result and deny globs never forced Deny;
now deny-glob-first plus equal-depth most-restrictive,
matching PathAccessMatcher.  (3) Merged glob_scan_max_depth
could land as Some 0 in FileSystemPermissions; NonZeroUsize
landing makes it None in merge and intersect (policy-level
depth stays a plain usize).  (4) Home-relative deny globs were
joined without lexical normalization, so "~/../secret/*.key"
kept its parent component; normalized like PathUri join.
(5) glob_static_prefix_path joined cwd/prefix raw, keeping
".." components; normalized.  (6) manager prepare_linux arg0
used a basename split with no UTF-8 gate, so a non-UTF-8 exe
path ending in the helper basename became arg0; now
exe.to_str() plus Path::file_name semantics, matching linux.rs
and the launch-side helper.

Negative interception probes expanded 159 to 175 in
codex_sandbox_negative_interception_probes.ml, still executing
the production bwrap argv with forbidden actions asserted
blocked (non-zero exit, effect absent on host): python
chmod/utime against the .git/.agents carve-outs, install/
symlink/mkdir/makedirs/dd/cp/tee/sed/rename/hardlink/truncate
against the carve-outs, creation under /etc, read-only python
truncate, and unix-socket bind inside .git, on top of the
round-49/50/52/53/54/55/56/57/58/59/60 one hundred fifty-nine.
All 175 blocked in this VM under the labelled proc-omitted
variant (nested VM refuses the /proc mount);
environment-unavailable stays an explicit skip, never a pass,
and platform_verified stays false.  ococ overlap registered
only: no ococ permission-profile algebra or sandbox manager
code.  Build: TMPDIR=~/workspace/.tmp-cache/sandbox61 dune
build -j2 --build-dir ~/workspace/.build-sandbox-r61 selftest
exe green; selftest 500 checks, all pass (495 + 5 new round-61
checks), interception probes 175/175 blocked.  Remaining
absent-by-name 0, guardian absent-by-name 0, plan-only 0.
No push (integrator).

## Completeness deepening round 62: seccomp/mount-render boundary (2026-12-26)

Census at 82996945 vs upstream 52baeae: remaining plan-only 0
(round 4, re-verified), absent-by-name 0 (round 53), guardian
absent-by-name 0 (round 43); this round re-embodies the seccomp
mode/rule algebra, the ordered mount renderer, descriptor-mount
authentication and the exec/inner-exe/bazel satellites under
upstream names in
codex_seccomp_mount_render_boundary_semantics.ml (semantic name,
737 lines): 54 bodies -- seccomp 20 (should-install, mode
selection, VM-socket fallback, four deny sets, socket/socketpair
conditions per mode, dangerously-allow-unix condition, NETLINK
route carve-out, x32 expansion + separate-number aliases, filter
actions, BPF arch header/condition jumps/errno word, apply
order, recvfrom and request_key allowances, io_uring denial in
every mode), mounts 14 (Op::mode, Op::at, --perms octal,
bind/ro-bind, -fd suffix, verify marker, SharedMemory,
ro-bind-data variants, simple ops, relative/stdio errors,
per-render preserved files, --die-with-parent splice,
insert_mount_verification gates), fd_mount 8 (marker split, i32
parse, stdio/reuse rejection, take_attachment CLOEXEC,
absolute gate, fstat-vs-lstat identity, close on success and
failure), exec_util 4, inner_exe 4, bazel 4.  52
negative/constraint probes, all pass, each cross-checking
production where a production body exists, including live
descriptor authentication; platform_verified = false.  Upstream
allowances kept exactly, never tightened: recvfrom stays allowed
in Restricted, request_key/ptrace/process_vm stay allowed in
VmSocketRestricted, Data/ro-bind-data descriptors are not
stdio-checked, and a relative marker destination still consumes
and closes its descriptor before rejection.

Production deviations fixed: (1) verify_fd_mounts compared
lstat("/proc/self/fd/<fd>") -- the proc symlink itself -- against
the destination, so every matching mount was rejected; now
fstat identity (new sandbox_stubs.c caml_codex_fstat_identity)
against destination lstat, so matching mounts verify, symlink
destinations and swapped inodes stay refused, descriptor closed
in all arms.  (2) render_mounts_preserved returned the global
preserved registry accumulated across renders and omitted fd
sources; now per-render preserved files including descriptor
sources, matching mounts.rs preserved_files.  (3) clear_cloexec
panic, take_attachment and verify io errors lacked the io::Error
Display "(os error N)" suffix; added.  (4) bazel candidate
accepted non-UTF-8 relative CARGO_BIN_EXE_bwrap and
TEST_WORKSPACE values; Path::to_str / into_string rejection now
mirrored with a strict UTF-8 gate (overlong/surrogate/out-of-
range rejected).

Negative interception probes expanded 175 to 191 in
codex_sandbox_negative_interception_probes.ml, still executing
the production bwrap argv with forbidden actions asserted
blocked (non-zero exit, effect absent on host): python
chmod/utime against the .agents/.aws carve-outs,
install/symlink/mkdir/makedirs/dd/cp/tee/sed/rename/hardlink/
truncate against the carve-outs, creation under /var, read-only
python append, and unix-socket bind inside .agents, on top of
the round-49..61 one hundred seventy-five.  All 191 blocked in
this VM under the labelled proc-omitted variant (nested VM
refuses the /proc mount); environment-unavailable stays an
explicit skip, never a pass, and platform_verified stays false.
ococ overlap registered only: no ococ seccomp, mount-render or
fd-mount code.  Build: TMPDIR=~/workspace/.tmp-cache/sandbox62
dune build -j2 --build-dir ~/workspace/.build-sandbox-r62
selftest exe green; selftest 505 checks, all pass (500 + 5 new
round-62 checks), interception probes 191/191 blocked.
Remaining absent-by-name 0, guardian absent-by-name 0, plan-only
0.  No push (integrator).

## Completeness deepening round 63: protected-path spelling / symlink escape (2026-12-26)

Census at 80267de7 vs upstream 52baeae: remaining plan-only 0
(round 4, re-verified), absent-by-name 0 (round 53), guardian
absent-by-name 0 (round 43); this round re-embodies the
protected-metadata spelling algebra and the logical symlink
walk under upstream names in
codex_protected_path_spelling_symlink_boundary_semantics.ml
(semantic name): 54 bodies -- protected names 6, spelling
algebra 12 (components/starts_with/equal/join/absolutize),
writable-root predicate 10, default read-only subpaths 8
(incl. gitdir pointer arms), symlink/missing logical walk 10,
mask-kind/seal-mode/daemon-projection spelling 8.  56
negative/constraint probes, all pass, cross-checking
production incl. a live scratch tree;
platform_verified = false.  Upstream allowances kept exactly,
never tightened: the lexical WritableRoot predicate does not
resolve ".." or symlinks (the bwrap mount is the enforcement),
protected names stay case-sensitive, and a symlink outside
every writable root does not fail the deny-read plan.

Production fail-open deviations fixed in codex_bwrap.ml:
(1) first_writable_symlink and first_missing_component joined
".." literally, so the kernel resolved it physically through a
symlinked sibling and could step over the writable symlink
the logical path crosses (deny-read plan accepted, mask
target wrong); now the upstream logical walk (CurDir skipped,
ParentDir pops, missing component breaks the symlink walk).
(2) Missing protected subpath kind used a string basename, so
a trailing-slash spelling ("/ws/.codex/") got an EmptyFile
mask instead of Tmpfs 0o555 + remount-ro in all three
planners; now Path::file_name semantics.  (3) Daemon mask
finish_bind used string prefix checks, so "//", "/./" and
trailing-slash spellings of the daemon directory slipped a
bind source past the mount-root rejection and the mask
projection; now component starts_with/strip_prefix plus
Path::join for the projected destination.  (4) Unreadable
mask seal mode used string prefix, so a trailing-slash mask
path missed its writable descendants (mode 0 instead of
0o111); missing-mask equality/dedup now component equality
(trailing-slash missing path is EmptyFile, not a directory
mask).

Negative interception probes expanded 191 to 207 in
codex_sandbox_negative_interception_probes.ml, still executing
the production bwrap argv with forbidden actions asserted
blocked (non-zero exit, effect absent on host): dot,
double-slash, dotdot-through-carve-out and relative spellings
of .git/.codex/outside writes, symlink escape
write/append/chmod through pre-existing and freshly created
workspace symlinks, gitlink config append/chmod, read-only
dot-spelling append, and TCP egress to an unroutable address
under --unshare-net, on top of the round-49..62 one hundred
ninety-one.  All 207 blocked in this VM under the labelled
proc-omitted variant (nested VM refuses the /proc mount);
environment-unavailable stays an explicit skip, never a pass,
and platform_verified stays false.  ococ overlap registered
only: no ococ protected-path or symlink-walk code.  Build:
TMPDIR=~/workspace/.tmp-cache/sandbox63 dune build -j2
--build-dir ~/workspace/.build-sandbox-r63 selftest exe
green; selftest 510 checks, all pass (505 + 5 new round-63
checks), interception probes 207/207 blocked.  Remaining
absent-by-name 0, guardian absent-by-name 0, plan-only 0.
No push (integrator).

## Completeness deepening round 64: environment filtering boundary (2026-12-26)

Census at b1125c59 vs upstream 52baeae: remaining plan-only 0
(round 4, re-verified), absent-by-name 0 (round 53), guardian
absent-by-name 0 (round 43); this round re-embodies the
environment-filtering algebra under upstream names in
codex_environment_filtering_boundary_semantics.ml (semantic
name): 56 bodies -- non-inheritable table 8, wildmatch
pattern 12, populate_env 18, child_env/metadata 12,
spawn/debug env 6.  56 negative/constraint probes, all pass,
cross-checking production (debug/local-process/spawn/fs
helper); platform_verified = false.  Upstream allowances
kept exactly, never tightened: SPIFFE_ENDPOINT_SOCKET and
CODEX_SESSION_ID/THREAD_ID stay inheritable, a set KEY
survives default excludes (set runs after excludes),
mixed-case CODEX_THREAD_ID/CODEX_TOOL_CALL_ID spellings
survive metadata rewriting on Unix, and a stale
CODEX_SANDBOX_NETWORK_DISABLED stays when network is enabled.

Production fail-open deviations fixed: (1) env_pattern_matches
matched bytes with ASCII-only folding, so a "?" exclude
missed a one-character multibyte name and Cyrillic/Greek/
Latin-1 uppercase patterns missed lowercase names; now
Unicode-scalar matching with case fold and memoisation
(star-heavy patterns no longer backtrack exponentially).
(2) create_shell_env treated an unrecognised inherit spelling
as inherit-all; upstream inherit is a closed enum, now an
unknown spelling inherits nothing.  (3) debug child_env did
not scrub non-inheritable names from a directly supplied
cmd.env (spawn_child_async retains them out regardless); now
scrubbed before the network-disabled marker.  (4)
local_process child_env conflated absent metadata with a
None thread id (deleting a preserved CODEX_THREAD_ID) and
kept a stale CODEX_TOOL_CALL_ID when no tool-call env was
supplied; now apply_exec_metadata/set_tool_call_id_env_var
mirror upstream (thread touched only with metadata present,
tool-call always rewritten, NUL id dropped, empty id set,
mixed-case spellings kept).

Negative interception probes expanded 207 to 223 in
codex_sandbox_negative_interception_probes.ml, still executing
the production bwrap argv with forbidden actions asserted
blocked (non-zero exit, effect absent on host):
environment/glob expansion bypass attempts -- PWD/HOME/
TMPDIR redirection, cd into .git/.agents then relative
write, glob and question-glob spellings of .git/.codex,
IFS-split and LD_PRELOAD prefixed writes, python environ
PWD and expanduser escapes, symlink/dotdot through
environment variables, read-only PWD write -- on top of the
round-49..63 two hundred seven.  All 223 blocked in this VM
under the labelled proc-omitted variant (nested VM refuses
the /proc mount); environment-unavailable stays an explicit
skip, never a pass, and platform_verified stays false.
ococ overlap registered only: ococ lib/tool_bash.ml has its
own opencode shell_environment construction (different
policy), not reused; the config line's unicode wildmatch
was noted, not linked across the partition.  Build:
TMPDIR=~/workspace/.tmp-cache/sandbox64 dune build -j2
--build-dir ~/workspace/.build-sandbox-r64 selftest exe
green; selftest 515 checks, all pass (510 + 5 new round-64
checks), interception probes 223/223 blocked.  Remaining
absent-by-name 0, guardian absent-by-name 0, plan-only 0.
No push (integrator).

## Completeness deepening round 65: filesystem enforcement boundary (2026-12-26)

Census at 9b1d7d80 vs upstream 52baeae: remaining plan-only 0
(round 4, re-verified), absent-by-name 0 (round 53), guardian
absent-by-name 0 (round 43); this round re-embodies the
filesystem-enforcement precedence algebra under upstream names
in codex_filesystem_enforcement_boundary_semantics.ml
(semantic name): 52 bodies -- access Ord 6, resolved_entries
8, resolve_access 8, metadata/can_write 8, full-disk/narrowing
8, deny matcher/validator 8, enforcement projection 6.
52 negative/constraint probes, all pass, cross-checking
production (sandbox launch, mount projection, launch-profile
proxy, permission-profile resolution);
platform_verified = false.  Upstream allowances kept exactly,
never tightened: equal-depth write beats read, external
sandbox resolves Write, an explicit .git write reopens the
metadata denial, and a same-target read shadowed by write
does not narrow full-disk write.  Production resolve_access
additionally forces Deny on a deny-glob match where upstream
PathAccessMatcher ignores globs (read-deny matcher denies
separately); that fail-closed superset is kept and labelled.

Production fail-open deviations fixed: (1)
has_same_target_write_override compared access with an
inverted rank (Deny < Read < Write) in sandbox_launch,
manager boundary and resolution semantics, so a same-target
write "overrode" a deny and has_full_disk_write_access
reported full disk despite the deny; now upstream Ord
Read < Write < Deny everywhere.  (2)
can_write_local_path_with_cwd never applied
metadata_write_denial, so /ws/.git/config reported writable
under a plain /ws write grant; now upstream can_write_path
(full-disk bypass and explicit deeper writable root reopen
kept).  (3) resolve_access depth was string length in
sandbox_launch, mount projection, manager boundary and
launch-profile proxy, so an unnormalised workspace-root
spelling could outrank a deeper .git carve-out; now lexical
component count.  (4) equal-depth Read beat Write and
external sandbox resolved Deny; both now match upstream.

Negative interception probes expanded 223 to 239 in
codex_sandbox_negative_interception_probes.ml, still executing
the production bwrap argv with forbidden actions asserted
blocked (non-zero exit, effect absent on host):
enforcement-precedence/metadata carve-out tool attempts --
tar/perl/awk/install/dd/hardlink/mv/fd-redirection/heredoc/cp
reflink into .git/.agents/.codex/.aws, python
link/symlink/mknod/r+ into carve-outs, read-only tar and
hardlink -- on top of the round-49..64 two hundred
twenty-three.  All 239 blocked in this VM under the labelled
proc-omitted variant (nested VM refuses the /proc mount);
environment-unavailable stays an explicit skip, never a pass,
and platform_verified stays false.  ococ overlap registered
only: ococ has no permission-profile enforcement algebra to
reuse.  Build: TMPDIR=~/workspace/.tmp-cache/sandbox65 dune
build -j2 --build-dir ~/workspace/.build-sandbox-r65 selftest
exe green; selftest 520 checks, all pass (515 + 5 new
round-65 checks), interception probes 239/239 blocked.
Remaining absent-by-name 0, guardian absent-by-name 0,
plan-only 0.  No push (integrator).

## Completeness deepening round 66: unreadable-glob boundary (2026-12-26)

Census at 705c971f vs upstream 52baeae: remaining plan-only 0
(round 4, re-verified), absent-by-name 0 (round 53), guardian
absent-by-name 0 (round 43); this round re-embodies the
unreadable-glob matcher/expansion algebra under upstream names
in codex_unreadable_glob_boundary_semantics.ml (semantic
name): 52 bodies -- split_glob_pattern 10, star/question 10,
character class 10, doublestar 8, expand assembly 14.
52 negative/constraint probes, all pass, cross-checking
production (bwrap glob_match/split/expand on a real temporary
tree, integrity read-deny matcher); platform_verified = false.
Upstream allowances kept exactly, never tightened: ** inside a
component is component-local (gitignore consecutive-asterisk
rule), an unclosed [ is literal, a trailing-space pattern
stays literal, and missing/file search roots expand to empty.

Production fail-open deviations fixed: (1) the integrity
read-deny glob_match had no character classes or escapes, so
/ws/[ab].secret silently matched nothing; it now delegates to
the one matcher in codex_bwrap (round-51 copy likewise).
(2) glob_match was byte-wise, so ? and classes missed
multibyte names and POSIX classes were absent; now
Unicode-scalar matching with [[:alpha:]]-style classes.
(3) split_glob_pattern kept sub/../ spellings, so a symlinked
sub redirected the scan and masks to its target's parent; now
lexical AbsolutePathBuf resolution (trailing slash preserved).
(4) Invalid patterns (reversed range, dangling backslash,
unknown POSIX class) silently matched nothing; now Fatal with
the upstream "unreadable glob pattern is invalid for <root>"
shape.  (5) Expansion walked once per pattern, double-counting
duplicates against the 8192 cap; now grouped by search root
in component order with patterns deduplicated.  Registered:
[^...] negation stays literal (gitignore specifies [!...]),
globset inner error strings not guessed.

Negative interception probes expanded 239 to 255 in
codex_sandbox_negative_interception_probes.ml, still executing
the production bwrap argv with forbidden actions asserted
blocked (non-zero exit, effect absent on host):
zip/gzip/rsync/cp --parents into .git/.agents/.codex, sed -i
and python truncate against .git/config, shred against .aws,
python rename into .agents, shell glob and bracket-glob
spellings of .git, loop/xargs/env -i wrapped writes,
symlink creation in .agents, read-only zip and makedirs --
on top of the round-49..65 two hundred thirty-nine.  All 255
blocked in this VM under the labelled proc-omitted variant
(nested VM refuses the /proc mount); environment-unavailable
stays an explicit skip, never a pass, and platform_verified
stays false.  ococ overlap registered only: ococ has no
unreadable-glob expansion to reuse.  Build:
TMPDIR=~/workspace/.tmp-cache/sandbox66 dune build -j2
--build-dir ~/workspace/.build-sandbox-r66 selftest exe
green; selftest 525 checks, all pass (520 + 5 new round-66
checks), interception probes 255/255 blocked.  Remaining
absent-by-name 0, guardian absent-by-name 0, plan-only 0.
No push (integrator).

## Completeness deepening round 67: bwrap argv boundary (2026-12-26)

Census at 92991ac6 vs upstream 52baeae: remaining plan-only 0
(round 4, re-verified), absent-by-name 0 (round 53), guardian
absent-by-name 0 (round 43); this round re-embodies the
bubblewrap argv assembly / argument-injection algebra under
upstream names in codex_bwrap_argv_boundary_semantics.ml
(semantic name): 52 bodies -- separator/command injection 10,
namespace flags 10, mount render values 12, chdir/order 8,
launcher insertions 12.  52 negative/constraint probes, all
pass, cross-checking production (create_bwrap_command_args,
render_mounts, insert_as_pid_1, build_inner_seccomp_command,
apply_inner_command_argv0_for_launcher,
insert_mount_verification); platform_verified = false.
Upstream allowances kept exactly, never tightened: command
words after -- are inert however they spell, symlink targets
may be relative/dash spellings other than "--", PreparedProxy
does not unshare net, full-access with no plan returns the
command unwrapped.

Production fail-open deviations fixed: (1) render_mounts
checked only the mount destination, so a relative source
spelling ("--bind", "--") was emitted verbatim and re-parsed
by bubblewrap / separator scans, truncating the mount plan;
relative sources now refuse.  (2) A symlink mount target of
exactly "--" corrupted every downstream separator scan
(argv0/verify/as-pid-1 insertion inside the mount plan); now
refused fail-closed.  (3) Data backing descriptors at or
below stdio were emitted as --ro-bind-data 0/1/2 and the
FileMask/EmptyFile /dev/null open could land on a closed
stdio slot; Data refuses like Fd sources, /dev/null is moved
above stdio.  (4) Negative mount modes rendered bogus
--perms values; now refused.  (5) full_filesystem ignored a
resolved filesystem_plan, so danger-full-access plus a
masking plan skipped the canonical-cwd --chdir although the
plan could hide the cwd alias; a plan now means restricted,
matching upstream's unreadable-glob condition.  (6) A
required command cwd of exactly "--" became the --chdir
value and was mistaken for the separator; refused.

Negative interception probes expanded 255 to 271 in
codex_sandbox_negative_interception_probes.ml, still executing
the production bwrap argv with forbidden actions asserted
blocked (non-zero exit, effect absent on host):
argv-injection shaped tool attempts -- tar/dd/tee/awk/perl/
cp/install option spellings and python os.open into
.git/.agents/.codex/.aws, hardlink/mkdir/touch/chmod/rm/mv/
append against the carve-outs, read-only touch -- on top of
the round-49..66 two hundred fifty-five.  All 271 blocked in
this VM under the labelled proc-omitted variant (nested VM
refuses the /proc mount, re-verified directly);
environment-unavailable stays an explicit skip, never a pass,
and platform_verified stays false.  ococ overlap registered
only: ococ has no bubblewrap argv construction to reuse.
Build: TMPDIR=~/workspace/.tmp-cache/sandbox67 dune build -j2
--build-dir ~/workspace/.build-sandbox-r67 selftest exe
green; selftest 530 checks, all pass (525 + 5 new round-67
checks), interception probes 271/271 blocked.  Remaining
absent-by-name 0, guardian absent-by-name 0, plan-only 0.
No push (integrator).

## Completeness deepening round 68: integrity contents boundary (2026-12-26)

Census at 1a365f3d vs upstream 52baeae: remaining plan-only 0
(round 4, re-verified), absent-by-name 0 (round 53), guardian
absent-by-name 0 (round 43); this round re-embodies the
sandbox-integrity containment-dependency contents algebra
under upstream names in
codex_sandbox_integrity_contents_boundary_semantics.ml
(semantic name): 52 bodies -- write grants/carveouts 12,
glob denials 12, links/resolved 10, protected metadata 8,
missing/non-file/request 10.  52 negative/constraint
probes, all pass, cross-checking production on a real
temporary tree (prepare_policy, file_contents_checker_new/
check, resolve_existing, request projection);
platform_verified = false.  Upstream allowances kept
exactly, never tightened: denying an alias does not protect
the resolved contents, missing target/root is no finding, a
hardlink inside a writable root is a finding, protected
metadata names guard only the first component, and an
explicit metadata-file grant clears the names.

Production deviations fixed (deny-glob resolution in
codex_sandbox_integrity.ml): the spelling-keeping join meant
relative patterns with "." / ".." components and "~/..."
home-relative patterns silently matched nothing; an invalid
glob silently matched nothing instead of the upstream
ReturnError arm; a NUL pattern was kept verbatim instead of
"unable to resolve deny-read glob pattern"; an empty pattern
became "<cwd>/" instead of the cwd itself; a relative cwd
was joined silently instead of "invalid read-deny cwd".
Resolution now follows deny_read_globs + PathUri::join
(lexical normalization capped at the root, "~/..." against
the executor home with the verbatim without-executor-home
error, bare "~" a literal name).  Registered: globset inner
error strings and AbsolutePathBuf inner cwd wording not
guessed (upstream shapes kept).

Negative interception probes expanded 271 to 287 in
codex_sandbox_negative_interception_probes.ml, still
executing the production bwrap argv with forbidden actions
asserted blocked (non-zero exit, effect absent on host):
containment-contents attempts -- python/dd/tee/truncate/
sed/chmod/rm/mkdir/touch/symlink/hardlink/rename against
.git/.agents/.codex/.aws, cp through the .git symlink
alias, write through the outside symlink, read-only append
-- on top of the round-49..67 two hundred seventy-one.  All
287 blocked in this VM under the labelled proc-omitted
variant (nested VM refuses the /proc mount);
environment-unavailable stays an explicit skip, never a
pass, and platform_verified stays false.  ococ overlap
registered only: ococ has no sandbox-integrity contents
checker to reuse.  Build:
TMPDIR=~/workspace/.tmp-cache/sandbox68 dune build -j2
--build-dir ~/workspace/.build-sandbox-r68 selftest exe
green; selftest 535 checks, all pass (530 + 5 new round-68
checks), interception probes 287/287 blocked.  Remaining
absent-by-name 0, guardian absent-by-name 0, plan-only 0.
No push (integrator).

## Completeness deepening round 69: execpolicy canonical prefix boundary (2026-12-26)

Census at 56f7959a vs upstream 52baeae: remaining plan-only 0
(round 4, re-verified), absent-by-name 0 (round 53), guardian
absent-by-name 0 (round 43); this round re-embodies the
execpolicy canonical-matching / prefix-rule spelling and
argv-injection algebra under upstream names in
codex_execpolicy_canonical_prefix_boundary_semantics.ml
(semantic name): 52 bodies -- canonical spelling 16,
prefix argv 8, host-executable resolution 8, network host
normalization 8, managed-requirement preservation 8,
decision surface 4.  52 negative/constraint probes, all
pass, cross-checking production (canonical_key,
matches_prefix via check, match_host_executable_rules,
normalize_network_rule_host, preserves_managed_requirements,
decision_parse); platform_verified = false.  Upstream
allowances kept exactly, never tightened: prefix rules match
extra arguments, fullwidth folds only to fullwidth small,
non-digit single-colon host suffix kept verbatim, relative
program spellings absolutize against the cwd.

Production fail-open deviations fixed: (1) canonical_key
tables covered only Latin/Greek/Cyrillic basics, so a
canonical-matching managed rule could be evaded by
respelling the program or an argument in another script's
case or precomposed form (Armenian, Georgian, Cherokee,
Deseret, Osage, Adlam, Cyrillic Extended, Latin Extended
Additional, Greek Extended, fullwidth, micro/Ohm signs,
capital sharp s); full Unicode decomposition / full case
folding / combining-class tables now live in
codex_unicode_canonical_data.ml (Unicode 15.0.0 data;
codepoints assigned later are a registered skew against
upstream unicode-normalization 0.1.25 / caseless 0.2.2, not
guessed).  (2) utf8_decode accepted overlong sequences, so
an invalid byte spelling could canonicalize onto a valid
token; strict decoding keeps invalid bytes distinct.
(3) preserves_managed_requirements skipped non-absolute
snapshot program keys, but upstream absolutizes every key
through AbsolutePathBuf::try_from, so a relative "bin/git"
allow rule could shadow a managed basename forbidden rule
unchecked; keys and declared host paths now compare after
absolutization in both production copies, closing the
dotdot-spelling declaration bypass too.  (4)
match_host_executable_rules invented "/" when getcwd
failed; upstream matches nothing then, and so does
production.  The execpolicy-rules semantics copy also gated
host-executable matching on absolute spellings; it
absolutizes now.

Negative interception probes expanded 287 to 303 in
codex_sandbox_negative_interception_probes.ml, still
executing the production bwrap argv with forbidden actions
asserted blocked (non-zero exit, effect absent on host):
wrapper/respelling attempts -- env -i, xargs, timeout, awk
redirection, sed -i, dd, cp, install, tar, perl, python
os.open, symlink, mv, rm, chmod against
.git/.agents/.codex/.aws, read-only env touch -- on top of
the round-49..68 two hundred eighty-seven.  All 303 blocked
in this VM under the labelled proc-omitted variant;
environment-unavailable stays an explicit skip, never a
pass, and platform_verified stays false.  ococ overlap
registered only: ococ has no execpolicy canonical matcher
to reuse.  Build: TMPDIR=~/workspace/.tmp-cache/sandbox69
dune build -j2 --build-dir ~/workspace/.build-sandbox-r69
selftest exe green; selftest 540 checks, all pass (535 + 5
new round-69 checks), interception probes 303/303 blocked.
Remaining absent-by-name 0, guardian absent-by-name 0,
plan-only 0.  No push (integrator).

## Completeness deepening round 70: shell snapshot boundary (2026-12-26)

Census at 8d670f7b vs upstream 52baeae: remaining plan-only 0
(round 4, re-verified), absent-by-name 0 (round 53), guardian
absent-by-name 0 (round 43); this round re-embodies the
shell-snapshot capture / credential-preparation / render /
brokered-restore algebra under upstream names in
codex_shell_snapshot_boundary_semantics.ml (semantic name):
52 bodies -- capture parse 12, tied-array literal decoding
12, render/quoting 8, credential preparation 12, brokered
restore 8.  52 negative/constraint probes, all pass,
cross-checking production Codex_shell_snapshot (parse,
decode_literal_word via tied declarations, render_script /
render_value / render_exports, prepare_snapshot_credentials
with injected virtualizer and literal sweep,
build_brokered_credential_exports); platform_verified =
false.  Upstream allowances kept exactly, never tightened:
a short dummy containment without broker confirmation is
not a credential alias and replays natively, glob/tilde/
brace spellings are literal tied-element bytes, and export
key/declaration text enter rendered bindings as captured.

Production fail-open deviations fixed (codex_shell_snapshot.ml):
(1) decode_literal_word rejected dynamic characters only at
the first byte, so tied elements like x$HOME / x$(id) /
x`id` decoded as invented literal bytes instead of
UnparsedArray; bare $ and backtick now reject at any
position, as do bare operators, parentheses and subscript
assignments, while glob/tilde/brace spellings decode as
the literal bytes upstream literal_word_bytes returns.
(2) ANSI-C elements $'...' and dollar-double-quoted
elements were refused instead of decoded through
Codex_shell_snapshot_literals, so a credential
reconstructed through ANSI-C quoting in a tied element
never reached the element checks as its real bytes; both
decode now (zsh dollar prefix inserted).  (3)
is_tied_declaration split on spaces only; upstream
split_whitespace (Unicode Pattern_White_Space) also splits
tabs, so a tab-separated tied declaration was treated as a
plain export and skipped credential virtualization.
(4) decode_tied_array took the first parenthesis anywhere;
upstream requires the array to be the assignment value, so
a missing/spaced equals or a bare operator separator now
yields UnparsedArray.  (5) from_utf8_lossy emitted one
U+FFFD per byte; Rust substitutes one per maximal invalid
subpart, so truncated sequences in captured sources decoded
to different bytes than upstream.  (6) the credential-alias
name filter required a non-empty name; upstream
bytes().all(...) passes vacuously for the empty key.
Double-quoted backslash-newline is now a removed line
continuation, not a literal newline.

Negative interception probes expanded 303 to 319 in
codex_sandbox_negative_interception_probes.ml, still
executing the production bwrap argv with forbidden actions
asserted blocked (non-zero exit, effect absent on host):
shell-snapshot replay shaped attempts -- alias/eval,
function, eval, sourced snapshot file, exported function,
declare -x path, readonly path, set -a export path,
environment path, cd-relative, xtrace, EXIT trap, readonly
function, local path and array-element path writes into
.git/.agents/.codex/.aws, read-only eval -- on top of the
round-49..69 three hundred three.  All 319 blocked in this
VM under the labelled proc-omitted variant;
environment-unavailable stays an explicit skip, never a
pass, and platform_verified stays false.  ococ overlap
registered only: ococ has no shell-snapshot credential
broker to reuse.  Build:
TMPDIR=~/workspace/.tmp-cache/sandbox70 dune build -j2
--build-dir ~/workspace/.build-sandbox-r70 selftest exe
green; selftest 545 checks, all pass (540 + 5 new round-70
checks), interception probes 319/319 blocked.  Remaining
absent-by-name 0, guardian absent-by-name 0, plan-only 0.
No push (integrator).

## Completeness deepening round 71: seatbelt profile boundary (2026-12-26)

Census at 6a82f72e vs upstream 52baeae: remaining plan-only 0
(round 4, re-verified), absent-by-name 0 (round 53), guardian
absent-by-name 0 (round 43); this round re-embodies the
seatbelt profile boundary algebra under upstream names in
codex_seatbelt_profile_boundary_semantics.ml (semantic name):
52 bodies -- socket/proxy/normalize 12, network policy 8,
writable root 8, access policy 8, glob policy 8,
assembly/daemon/scratch/credential 8.  52 negative/constraint
probes, all pass, cross-checking all three production copies
(Codex_seatbelt_windows assembly,
Codex_seatbelt_terminal_semantics, Codex_platform_exec);
platform_verified = false.  Upstream allowances kept exactly,
never tightened: top-level macOS aliases stay compatible, a
missing writable root grants subpath creation, allow-all unix
sockets grant bind/outbound without parameters, and full-disk
write skips the daemon and fcntl denies.

Production fail-open deviations fixed: (1)
Codex_platform_exec.seatbelt_nested_symlink_component measured
symlink depth from the leaf, so a symlink at /a/b under
writable root /a/b/c was missed while the top-level alias /a
was flagged; depth is now the ancestor's own component count
(upstream parent().and_then(parent)).  (2)
Codex_platform_exec.seatbelt_daemon_protection_policy
interpolated the directory into SBPL quotes unescaped, so a
quote or backslash broke out of the string literal; it now
JSON-quotes like serde_json::to_string.  (3) The
Codex_seatbelt_windows assembly silently omitted the daemon
protection section when no directory was supplied; upstream
always resolves the directory or propagates the error, so a
missing directory is now a preparation error.  (4)
strip_prefix_path in both seatbelt copies sliced by string
length, so /a//b under /a stripped to "/b" and /a/b under /a/
stripped to ""; nested-grant exclusions and metadata names
rebased onto those spellings never matched the real paths.
Stripping is component-wise now, and the terminal copy's
starts_with is component-wise too.  (5) ancestors_of kept the
trailing-slash leaf spelling, so lstat on /a/b/ followed a
leaf symlink to its target and the nested-symlink check saw a
directory; ancestors yield the trimmed leaf and parent_of
ignores trailing separators.  (6) join_path invented
dir ^ "/" ^ name for absolute names; Path::join replaces dir
entirely.  (7) Protected ancestor/entry parameters sorted by
raw string instead of BTreeSet<PathBuf> component order, and
platform-exec unreadable-glob variants were not in BTreeSet
order.

Negative interception probes expanded 319 to 335 in
codex_sandbox_negative_interception_probes.ml, still executing
the production bwrap argv with forbidden actions asserted
blocked (non-zero exit, effect absent on host):
seatbelt-profile shaped attempts -- SBPL allow text and -D
parameter spellings in the environment, fallocate, split,
install -D, cp --reflink, hardlink, python os.replace,
os.symlink and os.chmod, mkdir -p, chmod -R, touch -d, tee
append and dd conv=notrunc into .git/.agents/.codex/.aws,
read-only fallocate -- on top of the round-49..70 three
hundred nineteen.  All 335 blocked in this VM under the
labelled proc-omitted variant; environment-unavailable stays
an explicit skip, never a pass, and platform_verified stays
false.  ococ overlap registered only: ococ has no seatbelt
profile builder to reuse.  Build:
TMPDIR=~/workspace/.tmp-cache/sandbox71 dune build -j2
--build-dir ~/workspace/.build-sandbox-r71 selftest exe
green; selftest 550 checks, all pass (545 + 5 new round-71
checks), interception probes 335/335 blocked.  Remaining
absent-by-name 0, guardian absent-by-name 0, plan-only 0.
No push (integrator).

## Completeness deepening round 72: daemon mount-alias boundary (2026-12-26)

Census at 17a72acd vs upstream 52baeae: remaining plan-only 0
(round 4, re-verified), absent-by-name 0 (round 53), guardian
absent-by-name 0 (round 43); this round re-embodies the daemon
mount-alias boundary algebra under upstream names in
codex_daemon_mount_alias_boundary_semantics.ml (semantic name):
52 bodies -- mount_path decode 8, parse/selection 8,
alias/mask 12, covered/hidden/stacked 8, btrfs 8,
fdinfo/single-path 8.  52 negative/constraint probes, all
pass, cross-checking the production walk
(Codex_daemon_mount_alias, re-exported by
Codex_linux_helper_mounts) against the round-13 decision copy
(Codex_daemon_remote_spawn); platform_verified = false.
Upstream allowances kept exactly, never tightened: ancestor
aliases are maskable, a missing parent mount ends the branch
walk, other-device non-path roots are not decoded, and the
btrfs device mismatch needs the verified mount id.

Production fail-open deviations fixed: (1) strip_prefix in
Codex_daemon_mount_alias sliced by string length, so a
directory spelled /tmp//codex-daemon-1000 under destination
/tmp stripped to "/codex-daemon-1000" and join treated it as
an absolute replacement, losing the backing root and the
ancestor-alias mask; stripping is component-wise now.  (2)
Nested-mount detection compared destination and directory as
raw strings, so a spelling-equal destination counted as
nested under the directory it component-equals; equality is
component-wise (PathBuf ==).  (3) No-id location agreement
and the mask set deduped/sorted by raw string instead of
BTreeSet<PathBuf> component equality/order.  (4) A
destination mount_path failure was collapsed into the generic
isolation wording; upstream decodes the destination before
the filesystem-type lookup, so the specific escape /
not-absolute wording wins.  (5) The live fdinfo_mount_id used
int_of_string, accepting hex, underscore and negative
spellings Rust u64::from_str rejects -- inventing a mount id
upstream never selects; parsing is strict u64 now, canonical
decimal out, unparseable lines skipped for later ones.

Negative interception probes expanded 335 to 351 in
codex_sandbox_negative_interception_probes.ml, still executing
the production bwrap argv with forbidden actions asserted
blocked (non-zero exit, effect absent on host): daemon
mount-alias shaped attempts -- mountinfo write, daemon
socket-dir env spelling, symlink alias write-through,
pathlib/shutil/os.link/rename, cp --parents, install -d,
mkdir -m, touch/chmod/truncate --reference, dd oflag=append,
unix socket bind into .git/.agents/.codex/.aws, read-only
pathlib -- on top of the round-49..71 three hundred
thirty-five.  All 351 blocked in this VM under the labelled
proc-omitted variant; environment-unavailable stays an
explicit skip, never a pass, and platform_verified stays
false.  ococ overlap registered only: ococ has no
mountinfo/alias code to reuse.  Build:
TMPDIR=~/workspace/.tmp-cache/sandbox72 dune build -j2
--build-dir ~/workspace/.build-sandbox-r72 selftest exe
green; selftest 555 checks, all pass (550 + 5 new round-72
checks), interception probes 351/351 blocked.  Remaining
absent-by-name 0, guardian absent-by-name 0, plan-only 0.
No push (integrator).

## Completeness deepening round 73: proxy authorization/substitution boundary (2026-12-26)

Census at ccebf61c vs upstream 52baeae: remaining plan-only 0
(round 4, re-verified), absent-by-name 0 (round 53), guardian
absent-by-name 0 (round 43); this round re-embodies the
authorization-path / body-budget / secret-substitution boundary
algebra under upstream names in
codex_proxy_authorization_substitution_boundary_semantics.ml
(semantic name): 52 bodies -- authorization path 12, body
budget 12, substitution headers/preserve 12, validate/compile
8, apply 8.  52 negative/constraint probes, all pass,
cross-checking the production copies
(Codex_network_proxy_request_policy,
Codex_network_policy_audit_transaction_semantics,
Codex_proxy_state_secret_context_semantics,
Codex_proxy_upstream_connector_semantics);
platform_verified = false.  Upstream allowances kept exactly,
never tightened: empty/dotted-name segments and three decoded
dots are safe, absent transfer-encoding/content-length is
supported, a non-data non-trailers frame is skipped,
x-amz-checksum without the trailing dash is supported,
max_body_bytes = 0 validates, and exactly 65,536 occurrences
substitute.

Production fail-open deviations fixed: (1) Substitution
validate in both copies accepted any nonzero int port and any
negative max_body_bytes; upstream port is u16 and
max_body_bytes is usize, so port 70000 validated and apply
matched a uri_port no URI can carry.  Port is 1..65535 and
max_body_bytes non-negative in validate, and apply re-checks
the port domain.  (2) is_amazon_event_stream in the audit copy
had no HeaderValue::to_str guard and the request-policy copy
used is_ascii, so control/DEL/obs-text bytes after the ';'
still read as event-stream, and the state copy read an
identity coding carrying CR as identity (its shared trim
strips CR/LF); to_str succeeds only for visible ASCII plus
tab/space, and all copies reject such values outright.  (3)
The audit collect_body checked trailers before classifying
the frame, so an error frame after trailers read the
unexpected-frame wording; upstream maps the frame error
first.  (4) The substitution occurrence scan measured
List.length matches per hit (quadratic past the 65,536 cap),
kept scanning after the cap, and find_sub_from materialized a
substring per offset, amplifying work past the charged
256 MiB search bound; counting is O(1), the scan stops at the
cap, and window comparison is allocation-free in both copies.

Negative interception probes expanded 351 to 367 in
codex_sandbox_negative_interception_probes.ml, still executing
the production bwrap argv with forbidden actions asserted
blocked (non-zero exit, effect absent on host):
authorization/substitution shaped attempts -- encoded-dot
decode, placeholder/secret-source env spellings, os.open,
mmap, mkfifo, utime/truncate, perl/awk writers, zipfile/
tarfile, ln -f, mv -n, makedirs into .git/.agents/.codex/.aws,
read-only os.open -- on top of the round-49..72 three hundred
fifty-one.  All 367 blocked in this VM under the labelled
proc-omitted variant; environment-unavailable stays an
explicit skip, never a pass, and platform_verified stays
false.  ococ overlap registered only: ococ has no
network-proxy/secret-substitution code to reuse.  Build:
TMPDIR=~/workspace/.tmp-cache/sandbox73 dune build -j2
--build-dir ~/workspace/.build-sandbox-r73 selftest exe
green; selftest 560 checks, all pass (555 + 5 new round-73
checks), interception probes 367/367 blocked.  Remaining
absent-by-name 0, guardian absent-by-name 0, plan-only 0.
No push (integrator).

## Completeness deepening round 74: aws sigv4 signing boundary (2026-12-26)

Census at 8649938f vs upstream 52baeae: remaining plan-only 0
(round 4, re-verified), absent-by-name 0 (round 53), guardian
absent-by-name 0 (round 43); this round re-embodies the AWS
SigV4 trusted re-signing boundary algebra under upstream names
in codex_aws_sigv4_signing_boundary_semantics.ml (semantic
name): 52 bodies -- secret source 8, config 8, authorization
headers 10, guest env 8, plan 10, sign/canonical 8.  52
negative/constraint probes, all pass, cross-checking the
production copy (Codex_aws_sigv4_signing); platform_verified =
false.  Upstream allowances kept exactly, never tightened: an
env source name with spaces validates, '//' is an absolute
file path, a non-textual authorization header is simply not
selected (Ok None), x-amz-signature in the query without a
selected authorization is not an error, an uppercase-hex
signature validates, second 60 parses, and exactly 65,536
credential bytes / 128 placeholder bytes / 16 MiB body limit
validate.

Production fail-open deviations fixed: (1) validate_config
accepted any nonzero int port and any negative max_body_bytes;
upstream port is u16 and max_body_bytes is usize, so port
70000 validated and sign() matched a port no URI can carry.
Port is 1..65535 and max_body_bytes non-negative.  (2)
HeaderValue::to_str guards were is_ascii, so control/DEL
bytes rode through content-encoding (aws-chunked with a
control suffix read as supported), authorization selection,
x-amz-date, cookies and signed header values; to_str succeeds
only for visible ASCII plus tab/space, and a non-textual
first x-amz-date reads as missing upstream, not invalid.
(3) ProxySecretSource::File accepted Windows drive/UNC
spellings on Unix, where Path::is_absolute and
AbsolutePathBuf reject them; only a leading '/' is absolute
here.  (4) valid_signing_date allowed day 31 in every month
(Feb 30, Apr 31, Feb 29 off leap years) that chrono rejects;
real calendar month lengths now apply.  (5) sign() overwrote
an existing host header with the URI authority, re-signing a
host the guest never signed, and rendered an empty
x-amz-content-sha256 canonical value when the guest signed
that header but it was absent off S3; the existing host wins
and the payload-hash header is recreated whenever the guest
signed it.  (6) Canonical URI/query off S3 did not
percent-encode (an encoded %20 stayed %20 instead of
double-encoding to %2520), the canonical query form-decoded
'+' to a space, and canonical URI dropped a trailing slash;
components now encode as they stand, '+' is %2B, and the
slash stays.  (7) signer_debug abbreviated the derived Debug
shape, dropping the secret-source fields; it renders the
full config (sources named, credential values never).

Negative interception probes expanded 367 to 383 in
codex_sandbox_negative_interception_probes.ml, still executing
the production bwrap argv with forbidden actions asserted
blocked (non-zero exit, effect absent on host): aws sigv4
signing shaped attempts -- AWS env spellings, credential-file
env, hmac/openssl/node/curl/ctypes/base64/gzip writers,
python exclusive create, presigned-query and streaming-hash
spellings into .git/.agents/.codex/.aws, read-only node -- on
top of the round-49..73 three hundred sixty-seven.  All 383
blocked in this VM; environment-unavailable stays an explicit
skip, never a pass, and platform_verified stays false.  ococ
overlap registered only: ococ provider_bedrock /
credential_chain sign provider requests, a different surface
from proxy re-signing and guest masking; not substituted.
Build: TMPDIR=~/workspace/.tmp-cache/sandbox74 dune build -j2
--build-dir ~/workspace/.build-sandbox-r74 selftest exe green;
selftest 565 checks, all pass (560 + 5 new round-74 checks),
interception probes 383/383 blocked.  Remaining absent-by-name
0, guardian absent-by-name 0, plan-only 0.  No push
(integrator).

## Completeness deepening round 75: jwt grant/presentation boundary (2026-12-26)

Census at e6ffd85c vs upstream 52baeae: remaining plan-only 0
(round 4, re-verified), absent-by-name 0 (round 53), guardian
absent-by-name 0 (round 43); this round re-embodies the JWT
grant/presentation boundary algebra under upstream names in
codex_jwt_grant_presentation_boundary_semantics.ml (semantic
name): 52 bodies -- compact/base64 6, header 6, validity 6,
stable claims 8, disclosure 8, alias 4, grant lifecycle 14.
52 negative/constraint probes, all pass, cross-checking the
production copy (Codex_credential_broker_policy sections
7-8); platform_verified = false.  Upstream allowances kept
exactly, never tightened: an expired initial token still
establishes identity, a provider-defined alg and b64:true
are accepted, ordinary string content naming a private key
is not a member, sibling objects have separate keys, exactly
16 KiB of source, 8 disclosures and a 256-byte disclosed
text parse, and -0 as a numeric date reads as 0.

Production fail-open deviations fixed: (1) the JSON member
scan accepted trailing garbage after the closing brace, a
trailing comma, a missing member value, invalid string
escapes and raw control bytes, and compared keys without
decoding \u escapes, so an escaped duplicate key, an escaped
private serde key and an escaped "none" alg all slipped
through; members are now strict serde_json shape with
decoded keys.  (2) Stable claims were never Claim-parsed
unless disclosed, so float, -0, exponent and past-u64
numbers and nested duplicate or private keys rode into the
authority digest, and the digest hashed raw spellings, so
reordered nested claims or re-escaped strings projected as
a different authority on refresh; every stable claim now
canonicalizes through the Claim visitor (integer-only
numbers, sorted nested keys, decoded strings).  (3)
Disclosed string bounds measured the raw escape spelling,
so an escaped newline read as two graphic bytes and
disclosed a control byte the graphic-text rule rejects;
bounds now measure the decoded text and its serialization.
(4) jti only had to start with a quote; it must be exactly
one JSON string, and alg is compared decoded.  (5)
numeric_date accepted any machine int, so an exp past every
representable date read as never expiring; the time crate
OffsetDateTime range (years 0000..=9999) applies.  (6)
Base64 decoding ignored nonzero trailing bits, so a
signature segment "YR" decoded like "YQ"; the base64 crate
engines reject those.  (7) resolved_jwt_is_current admitted
generation 0 on both sides; zero is permanently revoked and
never current.

Negative interception probes expanded 383 to 399 in
codex_sandbox_negative_interception_probes.ml, still executing
the production bwrap argv with forbidden actions asserted
blocked (non-zero exit, effect absent on host): jwt
grant/presentation shaped attempts -- bearer/refresh/id-token
env spellings, forged payload and disclosed-claim writers,
base64url segment, crit/exp/ES256 spellings, read-only
python -- on top of the round-49..74 three hundred
eighty-three.  All 399 blocked in this VM;
environment-unavailable stays an explicit skip, never a pass,
and platform_verified stays false.  ococ overlap registered
only: ococ has no credential-broker JWT alias/grant code to
reuse.  Build: TMPDIR=~/workspace/.tmp-cache/sandbox75/tmp
dune build -j2 --build-dir ~/workspace/.build-sandbox-r75
selftest exe green; selftest 570 checks, all pass (565 + 5
new round-75 checks), interception probes 399/399 blocked.
Remaining absent-by-name 0, guardian absent-by-name 0,
plan-only 0.  No push (integrator).

## Completeness deepening round 76: credential destination/replacement boundary (2026-12-26)

New codex_credential_destination_boundary_semantics.ml
(semantic class name): destination.rs (195) +
replacement.rs (155) + authorization_path.rs re-embodied
under upstream names, cross-checking both production copies
(Codex_credential_broker_policy and
Codex_credential_provider_definition_semantics, which now
delegate to one parser in the new
codex_credential_destination_url_semantics.ml):
52 bodies -- parse/scheme 12, host normalization 11, file
route 8, matching 12, authorization path 4, replacement 5.
52 negative/constraint probes, all pass; platform_verified
= false.  Upstream allowances kept exactly, never
tightened: empty userinfo, an at-sign in the path, an empty
port, port 0, leading-zero ports, empty host labels,
underscore hosts, a wildcard matching an empty-label
subdomain, exactly 2048 bytes of file route, and a
generated alias confirming at a shifted offset when the
context bytes are identical.

Production fail-open deviations fixed: (1) an invalid port
spelling (non-numeric, signed, underscored, hex,
multi-colon, past 65535) silently read as the default
port, so a destination upstream rejects became a live
https destination on 443; ports are digit-only up to
65535, empty still the default.  (2) Forbidden host
characters (space, angle brackets, caret, pipe, controls,
DEL) were kept as a never-matching hostname, while
percent-encoded, tab/newline-split, backslash-separated,
alternate-IPv4 (0x7f.1, 127.1, 2130706433) and Unicode
hosts never canonicalized to the host upstream derives;
hosts now percent-decode, domain-to-ASCII with punycode,
ends-in-number IPv4 validation/canonicalization, and
bracketed IPv6 canonicalization (zone ids and junk after
the bracket reject, invalid IPv4-like hosts such as
999.1.1.1 and *.127.0.0.1 reject).  (3) The path prefix
was kept raw, so dot segments and escapes never matched
the normalized request path; prefixes dot-segment-
normalize with the WHATWG path percent-encode set.  (4) An
at-sign anywhere rejected the destination, including in
the path, and empty userinfo was refused.  (5) File routes
only scanned ASCII for whitespace/control, so NBSP, NEL
or an ideographic space rode into a route upstream calls
invalid; the scan is Unicode-wide.  (6) Generated-alias
dummy ranges scanned byte offsets and hashed alias
contexts starting or ending inside a UTF-8 sequence;
upstream char_indices/text.get never counts those.
(7) The local-binding bypass asked a WHATWG numeric-host
question where upstream asks std IpAddr parse.  Registered
subset: exotic UTS46 compatibility mappings punycode
instead of mapping to ASCII and joiner controls reject;
both fail closed.

Negative interception probes expanded 399 to 415 in
codex_sandbox_negative_interception_probes.ml, still
executing the production bwrap argv with forbidden actions
asserted blocked (non-zero exit, effect absent on host):
credential destination/replacement shaped attempts --
destination/wildcard/file-route/path-prefix env spellings,
punycode and percent-host writers, dummy/masked-value and
generated-alias spellings, loopback/port/backslash
spellings, read-only python -- on top of the round-49..75
three hundred ninety-nine.  All 415 blocked in this VM;
environment-unavailable stays an explicit skip, never a
pass, and platform_verified stays false.  ococ overlap
registered only: ococ has no credential-broker destination
code to reuse.  Build: TMPDIR=~/workspace/.tmp-cache/
sandbox76/tmp dune build -j2 --build-dir
~/workspace/.build-sandbox-r76 selftest exe green;
selftest 575 checks, all pass (570 + 5 new round-76
checks), interception probes 415/415 blocked.
Remaining absent-by-name 0, guardian absent-by-name 0,
plan-only 0.  No push (integrator).

## Completeness deepening round 77: proxy transaction/body-budget/socket-path boundary (2026-12-26)

New codex_proxy_transaction_boundary_semantics.ml plus one
canonical parser codex_proxy_authority_parse_semantics.ml
(semantic class names): transaction.rs (181) +
body_budget.rs (195) + socket_path.rs (36) re-embodied
under upstream names, cross-checking both production
copies (Codex_network_proxy_request_policy and
Codex_network_policy_audit_transaction_semantics) and the
two MITM authority copies, which now all delegate to the
one rama Authority parser: 52 bodies -- authority/origin
12, capture supported/framing/fingerprint 10, gate/validity
6, body-budget framing predicates 8, collect_body 6,
buffer lease 4, socket path 6.  52 negative/constraint
probes, all pass; platform_verified = false.  Upstream
allowances kept exactly, never tightened: underscore and
percent hosts, trailing-dot and uppercase hosts, port 0,
long leading-zero ports, an empty MITM port defaulting to
80, Unix-style socket paths on Windows, and either socket
syntax for a legacy executor.  Registered subset: header
names and the uri scheme enter already normalized by rama.

Production fail-open deviations fixed: (1) all four
hand-rolled authority parses admitted spellings rama
rejects and read them as the target -- junk ports
(example.com:443x) and bracket junk ([::1]junk) fell back
to the scheme default port, spaces/tabs were trimmed away
by normalize_host, and int_of_string admitted hex (0x50),
signed (+80) and underscored (8_0) ports; one canonical
parser now serves all four copies, an empty port still
defaults to 80 in the MITM arm exactly as
port_u16().unwrap_or(80) and never default-matches in the
transaction arm.  (2) The request-policy capture never
enforced MAX_BODY, so an over-limit body became a
grantable transaction; it fails with collect_body's limit
wording before the framing ensure.  (3) is_valid admitted
a negative body_bytes in both copies.  (4) The audit
capture always injected an acquired lease, so buffer
exhaustion never failed capture, and a newly acquired
lease was reported unretained; the acquire outcome is an
input and a successful reserve always retains.  (5)
content_length_matches overflowed on long leading-zero
runs Rust parse::<usize> accepts.  (6) The request-policy
collect_body had no frame-error or other-frame arm and
checked trailers before the read error; precedence now
matches upstream.  (7) The handle-lifecycle socket
allowlist validation only knew drive-letter Windows
paths, rejecting UNC/device/verbatim spellings and the
either-syntax legacy executor, and rendered the raw
executor string instead of the Platform Debug name; it
delegates to socket_path.rs semantics.

Negative interception probes expanded 415 to 431 in
codex_sandbox_negative_interception_probes.ml, still
executing the production bwrap argv with forbidden actions
asserted blocked (non-zero exit, effect absent on host):
proxy transaction/body-budget/socket-path shaped attempts
-- authority/host-header/content-length/transfer-encoding/
buffer-lease/socket-path env spellings, fingerprint and
chunked writers, event-stream, UNC, junk-port and trailers
spellings, read-only python -- on top of the round-49..76
four hundred fifteen.  All 431 blocked in this VM;
environment-unavailable stays an explicit skip, never a
pass, and platform_verified stays false.  ococ overlap
registered only: ococ has no network-proxy transaction or
body-budget code to reuse.  Build: TMPDIR=~/workspace/
.tmp-cache/sandbox77/tmp dune build -j2 --build-dir
~/workspace/.build-sandbox-r77 selftest exe green;
selftest 580 checks, all pass (575 + 5 new round-77
checks), interception probes 431/431 blocked.
Remaining absent-by-name 0, guardian absent-by-name 0,
plan-only 0.  No push (integrator).

## Completeness deepening round 78: proxy connection-lifecycle/environment-policy boundary (2026-12-26)

New codex_proxy_connection_lifecycle_boundary_semantics.ml
(semantic class name): connection_lifecycle/{scope,service,
listeners}.rs + request_cancellation.rs + request_disconnect.rs
+ reasons.rs + responses.rs + environment_policy.rs +
system_dns.rs + authorization_path.rs + proxy/execution_scope.rs
+ process_log_metadata.rs re-embodied under upstream names,
cross-checking the request-policy, audit-transaction,
http-accept, attribution, handle-lifecycle, spec-launch,
runtime, launch-decision and launch-profile production copies:
52 bodies -- lifecycle scope 4, cancel-on-shutdown service 2,
listeners 5, request cancellation 3, request disconnect 3,
reason constants 9, blocked responses 7, environment policy
composition 5, system DNS 5, authorization path 3, execution
scope 5, process log metadata 1.  52 negative/constraint
probes, all pass; platform_verified = false.  Upstream
allowances kept exactly, never tightened: no Executor guard
runs inner uncancellable, unscoped decider wait stays pending,
unknown blocked reasons get the generic policy message,
review-domain dedupe is ASCII-case-insensitive only, a
single-sided local-binding grant stands, encoded non-dot path
bytes and three-dot segments are safe, macOS DNS names pass
through unchanged.  Registered subset: rama guard readiness
and JoinSet completion order enter as host inputs.

Production fail-open deviations fixed: (1) launch-decision
effective_entries resolved duplicate patterns later-wins, so
deny-then-allow read as allowed; upstream takes the max
permission.  Request-policy, handle-lifecycle and runtime
domain_entries filtered raw entries, so an allow+deny pattern
appeared in allowed_domains; all now collapse deny-wins.
(2) Request-policy upsert replaced only the first normalized
match and stored the normalized key, leaving later duplicate
allows; it retains no normalized match and appends the raw
host.  (3) All three apply_environment_policy copies kept
duplicate socket paths as list entries where upstream has a
BTreeMap, so allow+deny could read allow-first and
deny-then-allow wrongly defeated permits-all; socket entries
collapse last-wins per exact path before composition, and
allow_unix_sockets collapses too.  (4) Http-accept
json_response and blocked_text_response never modelled their
builder-failure fallbacks (bare "{}" / bare "blocked", default
200); both now do.  (5) Disconnect elapsed published any int;
a Duration cannot be negative, now clamped at zero in both
copies.

Negative interception probes expanded 431 to 447 in
codex_sandbox_negative_interception_probes.ml, still executing
the production bwrap argv with forbidden actions asserted
blocked (non-zero exit, effect absent on host): proxy
connection-lifecycle/environment-policy shaped attempts --
lifecycle/cancellation/disconnect/blocked-reason/environment-
policy/authorization-path/system-dns/execution-scope/review/
unix-socket env spellings, deny-wins and socket-collapse
writers, node and read-only python -- on top of the
round-49..77 four hundred thirty-one.  All 447 blocked in this
VM; environment-unavailable stays an explicit skip, never a
pass, and platform_verified stays false.  ococ overlap
registered only: ococ has no network-proxy lifecycle code to
reuse.  Build: TMPDIR=~/workspace/.tmp-cache/sandbox78/tmp
dune build -j2 --build-dir ~/workspace/.build-sandbox-r78
selftest exe green; selftest 585 checks, all pass (580 + 5 new
round-78 checks), interception probes 447/447 blocked.
Remaining absent-by-name 0, guardian absent-by-name 0,
plan-only 0.  No push (integrator).

## Completeness deepening round 79: proxy brokered-tunnel/tcp-upstream/remote-config/native-certs boundary (2026-12-26)

New codex_proxy_tunnel_upstream_remote_boundary_semantics.ml
(semantic class name): brokered_tunnel.rs + tcp_upstream.rs +
remote_config.rs + native_certs.rs re-embodied under upstream
names, cross-checking the upstream-policy, upstream-connector,
request-policy, standalone-config and launch-profile
production copies: 52 bodies -- brokered peek_protocol 10,
forward_http_request 10, tcp upstream 10, remote config 15,
native certs 7.  52 negative/constraint probes, all pass;
platform_verified = false.  Upstream allowances kept exactly,
never tightened: unconfigured protocols stay opaque, a
fragmented TLS record is not timed out once started, percent
bytes in a request target are not validated, PRI * HTTP/2.0
classifies as HTTP, an empty expected upgrade token matches a
non-ASCII selected protocol, private IPs may use the TCP
upstream when proxy_private_ips_via_upstream is set, a
disabled remote proxy may carry MITM settings (only an
external CA is refused while disabled), macOS/Windows
certificate arms keep their trust filters.  Registered
subset: rama Uri/HeaderValue validity, socket peer addresses,
resolver and certificate-store contents enter as host inputs.

Production fail-open deviations fixed: (1) the upstream-policy
tunnel request-line check admitted any nonempty target, so
Uri-junk spellings classified as brokered HTTP instead of
staying opaque; a Uri-subset validator now gates it and the
TLS match is the exact 5-byte header.  (2) Upgrade scans read
non-ASCII header values as text where to_str fails upstream;
connection/upgrade values are ignored when non-ASCII, a
non-ASCII expected protocol propagates the to_str error, a
non-ASCII selected protocol compares as empty.  (3) The
connector HostWithPort parse trimmed whitespace, let
int_of_string read hex/signed/underscored ports and admitted
empty/bracketed-name/userinfo hosts as the trusted next hop;
decimal ports and admissible hosts only, bracketed hosts must
be IPv6.  Its peer self-tunnel check compared strings, so a
v4-mapped target tunneled back into the v4 proxy peer; both
sides compare to_canonical.  (4) The request-policy
tcp-upstream parse admitted empty hosts and out-of-u16 ports
and rendered the raw numeric spelling as CONNECT authority;
the authority is the canonical IP rendering, bracketed for
v6.  (5) The remote broker cache key omitted the destination
context and keyed providers by name only, and the standalone
retained projection had no context field at all, reusing one
command's broker/mappings for another context or changed
rules; both carry context plus full rules compared as maps,
and disabled masking no longer transports providers.  (6) The
upstream-policy Linux certificate directories listed an extra
ca-trust directory (plus a duplicate) and missed
/etc/security/certificates, widening the platform trust
store; the table matches native_certs.rs exactly.

Negative interception probes expanded 447 to 463 in
codex_sandbox_negative_interception_probes.ml, still executing
the production bwrap argv with forbidden actions asserted
blocked (non-zero exit, effect absent on host): proxy
brokered-tunnel/tcp-upstream/remote-config/native-certs shaped
attempts -- tunnel/upgrade/h2c/tcp-upstream/remote-config/
masking/broker-cache/native-certs/peek/self-tunnel env
spellings, junk-uri and self-tunnel writers, node and
read-only python -- on top of the round-49..78 four hundred
forty-seven.  All 463 blocked in this VM;
environment-unavailable stays an explicit skip, never a pass,
and platform_verified stays false.  ococ overlap registered
only: ococ has no network-proxy tunnel code to reuse.  Build:
TMPDIR=~/workspace/.tmp-cache/sandbox79/tmp dune build -j2
--build-dir ~/workspace/.build-sandbox-r79 selftest exe green;
selftest 590 checks, all pass (585 + 5 new round-79 checks),
interception probes 463/463 blocked.  Remaining absent-by-name
0, guardian absent-by-name 0, plan-only 0.  No push
(integrator).

## Completeness deepening round 80: proxy state-constraints/attribution/secret-substitution boundary (2026-12-26)

New codex_proxy_state_attribution_secret_boundary_semantics.ml
(semantic class name): state.rs + attribution.rs +
secret_substitution.rs (+ policy.rs DomainPattern constraint
algebra, config.rs effective entries) re-embodied under
upstream names, cross-checking the state-secret-context,
attribution, config-dial-policy and seccomp-domain-policy
production copies: 52 bodies -- state build/validate 18,
attribution 14, secret substitution 20.  52 negative/
constraint probes, all pass; platform_verified = false.
Upstream allowances kept exactly, never tightened: a
brokerage-created proxy gets the global allowlist only when
neither config nor constraints name allowed domains, allowlist
expansion tolerates required entries overridden by config
denials, an absent attribution frame binds the environment
state, identity content-encoding supports body substitution,
placeholders may be any opaque ASCII.  Registered subset:
rama Uri/HeaderValue validity, IDNA/punycode, stream timing
and secret-store contents enter as host inputs; HashSet
missing-entry order is sorted here.

Production fail-open deviations fixed: (1) the
seccomp-domain-policy constraint pattern parse only
normalized, so junk subdomains (space, slash, ends-in-number
spellings) read as inside a managed apex allowlist where
UrlHost::parse fails upstream and the domain collapses to
empty; it now mirrors parse_domain_for_constraints (bracket
unwrap, wildcard/percent verbatim, WHATWG IPv4, bracketed
IPv6 display, forbidden host code points fail to empty).
(2) The config-dial-policy domain_entries filtered raw
entries, so an allow+deny duplicate pattern appeared in
allowed_domains and entered the allow set and managed
constraint comparison as allowed; it now reads
effective_entries (deny wins, first-seen order).  (3) Its
allow_unix_sockets filtered the raw list, so an allow+deny
duplicate path still read as allowed where upstream entries
is a BTreeMap; last write wins per exact path, sorted
iteration.  (4) Attribution truncated frames read as
InvalidData where read_exact EOF is UnexpectedEof, and
for_environment_id dropped the base execution id retained
upstream; both fixed.

Negative interception probes expanded 463 to 479 in
codex_sandbox_negative_interception_probes.ml, still executing
the production bwrap argv with forbidden actions asserted
blocked (non-zero exit, effect absent on host): proxy
state-constraints/attribution/secret-substitution shaped
attempts -- constraint/managed-allowlist/deny-wins/socket-
collapse/attribution/placeholder/substitution/secret-source/
brokerage env spellings, junk-subdomain, truncated-frame,
duplicate-deny and placeholder writers, node and read-only
python -- on top of the round-49..79 four hundred sixty-three.
All 479 blocked in this VM; environment-unavailable stays an
explicit skip, never a pass, and platform_verified stays
false.  ococ overlap registered only: ococ has no
network-proxy state/attribution/substitution code to reuse.
Build: TMPDIR=~/workspace/.tmp-cache/sandbox80/tmp dune build
-j2 --build-dir ~/workspace/.build-sandbox-r80 selftest exe
green; selftest 595 checks, all pass (590 + 5 new round-80
checks), interception probes 479/479 blocked.  Remaining
absent-by-name 0, guardian absent-by-name 0, plan-only 0.
No push (integrator).

## Completeness deepening round 81: proxy managed-CA/blocked-response boundary (2026-12-26)

New codex_proxy_managed_ca_blocked_response_boundary_semantics.ml
(semantic class name): certs.rs + reasons.rs + responses.rs +
process_log_metadata.rs re-embodied under upstream names,
cross-checking the launch-decision, mitm-forwarding-engine,
attribution, http-accept and network-proxy production copies:
52 bodies -- certs 36, reasons/responses 12, process-log 4.
52 negative/constraint probes, all pass; platform_verified =
false.  Upstream allowances kept exactly, never tightened: an
unknown reason renders blocked-by-policy, a startup bundle may
mix TRUSTED CERTIFICATE with a private key block (key ignored,
cert kept), child-only CA keys never import as proxy roots,
empty CA env values drop from startup values but stay in
ca_env_from_process, process-log metadata is correlation only.
Registered subset: rcgen/rustls parsing, native root contents,
lock timing and rama builder failure enter as host inputs.

Production fail-open deviations fixed: (1) the mitm-forwarding
blocked_text_response body was the raw reason spelling instead
of blocked_message.  (2) Its read_external_ca_file_decision
accepted a group/other-readable private key, a symlinked file
and a non-unix private file, with wrong regular-file/size
wordings; it now mirrors read_external_ca_file.  (3) Its
artifact name truncated the content hash to 16 hex chars and
generated-name recognition accepted any ca-*.pem, so pruning
would remove a user ca-user.pem upstream preserves; full
sha256 names, exactly-64-hex recognition.  (4) The
launch-decision external-CA read followed symlinks and treated
an unverifiable private-key mode as acceptable; both fail
closed.  (5) Its pem_blocks accepted any PEM block, so a
PRIVATE KEY block became a trust root, and base64_decode
filtered junk bytes into a valid root; CERTIFICATE-only blocks,
junk is a parse error.  (6) Its is_ip_literal called
999.999.999.999 and example.com:443 IP SANs; IpAddr parse now.
(7) Both der_item_length copies wrapped on huge long-form
lengths (engine also rejected >4 length octets); checked
arithmetic.  (8) certificate_pem blank line for empty DER.

Negative interception probes expanded 479 to 495 in
codex_sandbox_negative_interception_probes.ml, still executing
the production bwrap argv with forbidden actions asserted
blocked (non-zero exit, effect absent on host): proxy
managed-CA/blocked-response shaped attempts -- external-ca/
private-key/trust-bundle/artifact/prune/symlink/blocked-reason/
process-log/ssl-cert/deno-cert/mitm-ca/der env spellings,
ca-user and private-key writers, node and read-only python --
on top of the round-49..80 four hundred seventy-nine.  All 495
blocked in this VM; environment-unavailable stays an explicit
skip, never a pass, and platform_verified stays false.  ococ
overlap registered only: ococ has no network-proxy CA code to
reuse.  Build: TMPDIR=~/workspace/.tmp-cache/sandbox81/tmp dune
build -j2 --build-dir ~/workspace/.build-sandbox-r81 selftest
exe green; selftest 600 checks, all pass (595 + 5 new round-81
checks), interception probes 495/495 blocked.  Remaining
absent-by-name 0, guardian absent-by-name 0, plan-only 0.  No
push (integrator).

## Completeness deepening round 82: proxy standalone-entry/execution-scope boundary (2026-12-26)

New
codex_proxy_standalone_entry_execution_scope_boundary_semantics.ml
(semantic class name): main.rs + proxy/execution_scope.rs +
lib.rs re-embodied under upstream names, cross-checking the
standalone-entry, attribution, connection-lifecycle,
network-proxy and residual production copies: 52 bodies --
main 40, execution-scope 10, lib 2.  52 negative/constraint
probes, all pass; platform_verified = false.  Upstream
allowances kept exactly, never tightened: a "+80" port
parses, 127.0.0.2 is loopback, an unscoped
revoke_credential_files is a no-op, a fallback decider fills
only an absent one, and review replies other than the exact
JSON string "allow_once" deny without error.  Registered
subset: clap help rendering, rama/tokio timing, peer
credentials and filesystem races enter as host inputs.

Production fail-open deviations fixed: (1) the entry
parse_socket_addr used int_of_string_opt for the port, so
"127.0.0.1:0x50" and underscore spellings parsed where Rust
u16 parsing rejects them, and any colon-bearing string read
as an IPv6 literal while only two ::1 spellings read as
loopback; strict port parse plus real IPv6 group parsing.
(2) is_loopback_ip in the network-proxy and residual copies
was a "127." prefix, so "127.evil.example" and
"127.999.1.1" read as loopback for bind clamping, Windows
managed-loopback warnings and loopback-port export; both
now parse the address.  (3) stage_readiness ignored the
write count, so a partial write published a truncated
readiness document; write_all loop.  (4) connect_policy
canonicalized before the absolute check, so a relative
callback path reported the filesystem error instead of the
absolute-without-symlinks refusal; absolute check first.

Negative interception probes expanded 495 to 511 in
codex_sandbox_negative_interception_probes.ml, still
executing the production bwrap argv with forbidden actions
asserted blocked (non-zero exit, effect absent on host):
proxy standalone-entry/execution-scope shaped attempts --
standalone-config/policy-session/policy-socket/review-
requests/ready-file/loopback-addr/execution-scope/
attribution-token/controller-pid/allow-once/mitm-ca-
override/reserve-listeners env spellings, ready-file and
policy-sock writers, node and read-only python -- on top of
the round-49..81 four hundred ninety-five.  All 511 blocked
in this VM; environment-unavailable stays an explicit skip,
never a pass, and platform_verified stays false.  ococ
overlap registered only: ococ has no standalone
network-proxy entry.  Build:
TMPDIR=~/workspace/.tmp-cache/sandbox82/tmp dune build -j2
--build-dir ~/workspace/.build-sandbox-r82 selftest exe
green; selftest 605 checks, all pass (600 + 5 new round-82
checks), interception probes 511/511 blocked.  Remaining
absent-by-name 0, guardian absent-by-name 0, plan-only 0.
No push (integrator).

## Completeness deepening round 83: proxy request-lifecycle/system-dns/authorization-path/windows-ingress boundary (2026-12-26)

New
codex_proxy_request_lifecycle_windows_ingress_boundary_semantics.ml
(semantic class name): request_cancellation.rs +
request_disconnect.rs + system_dns.rs + authorization_path.rs +
windows_proxy_ingress.rs + windows_tcp_attribution.rs
re-embodied under upstream names, cross-checking the
connection-lifecycle, request-policy, upstream-connector,
residual, upstream-policy and live-platform production
copies: 52 bodies -- cancellation 6, disconnect 6, system-dns
8, authorization-path 6, windows-ingress 14,
windows-attribution 12.  52 negative/constraint probes, all
pass; platform_verified = false.  Upstream allowances kept
exactly, never tightened: empty and "..." segments are safe
for authorization, "%2e%2efoo" and ".%2Egithub" are safe, a
completed policy request publishes no disconnect, first
cancellation reason / first disconnect elapsed win, an empty
DNS answer is Ok, the Windows lookup name for "" is ".",
duplicate restricting SIDs matching one route are still
multiple-route denial, recording a cancellation reason never
authorizes.  Registered subset: rama/tokio timing, OS
resolver answers, peer credentials, TCP owner table and
token contents enter as host inputs.

Production fail-open deviations fixed: (1)
random_restricting_sid and restricting_sid_shape rendered u32
SID components unmasked, so a signed 32-bit pattern produced
"S-1-5-21--1-..." that can never match the token SID string;
components mask to 32 bits and render unsigned.  (2) The
residual windows ingress had no route/ingress drop, so a
dropped route stayed registered and kept authorizing its
SID; drop_windows_route unregisters only on services
identity (Arc::ptr_eq), drop_windows_ingress aborts both
tasks.  (3) tcp_owner_table_length_admissible had no
overflow arm, so a negative row_count read as an admissible
short table; negative/overflowing counts report the upstream
overflow wording.  (4) aligned_buffer accepted a negative
byte_len as an empty Ok buffer; <= 0 is the empty-length
InvalidData.

Negative interception probes expanded 511 to 527 in
codex_sandbox_negative_interception_probes.ml, still
executing the production bwrap argv with forbidden actions
asserted blocked (non-zero exit, effect absent on host):
proxy request-lifecycle/system-dns/authorization-path/
windows-ingress shaped attempts -- cancellation-reason/
disconnect-elapsed/system-dns-txt/lookup-name/
authorization-path/windows-ingress/route-sid/
tcp-attribution/restricting-sids/owner-table/aligned-buffer/
socks-route env spellings, route-sid and owner-table
writers, node and read-only python -- on top of the
round-49..82 five hundred eleven.  All 527 blocked in this
VM; environment-unavailable stays an explicit skip, never a
pass, and platform_verified stays false.  ococ overlap
registered only: ococ has no network-proxy request lifecycle
or Windows ingress code.  Build:
TMPDIR=~/workspace/.tmp-cache/sandbox83/tmp dune build -j2
--build-dir ~/workspace/.build-sandbox-r83 selftest exe
green; selftest 610 checks, all pass (605 + 5 new round-83
checks), interception probes 527/527 blocked.  Remaining
absent-by-name 0, guardian absent-by-name 0, plan-only 0.
No push (integrator).

Round 84 (2026-12-26, completeness deepening, sandbox line):
New codex_linux_credential_projection_fd_mount_boundary_semantics.ml
(semantic class name): linux_credential_files.rs +
credential_file.rs + credential_file_env.rs + fd_mount.rs +
inner_exe.rs + wslg.rs re-embodied under upstream names,
cross-checking the linux-helper-mounts and mount-projection
production copies: 52 bodies -- linux-credential-files 10,
credential-file 16, credential-file-env 8, fd-mount 8,
inner-exe 4, wslg 6.  52 negative/constraint probes, all
pass; platform_verified = false.  Upstream allowances kept
exactly, never tightened: /procfoo and /mnt/wslg/distro2
spellings are outside the refused trees (component-wise),
"+7"/"007" parse as descriptor 7, an empty command
environment is valid, a duplicate JSON key whose last value
is clean is valid, the same identity at two credential paths
is not refused by prepare shape, an empty fd-mount list
passes, Hidden proc access never pins and never errors on a
missing separator, a missing WSLg path is not a duplicate
root.  Registered subset: openat2 pinning, memfd sealing,
mountinfo contents, policy resolution and bwrap execution
enter as host inputs.

Production fail-open deviations fixed: (1)
credential_stderr_matches lstat'ed /proc/self/fd/2 and the
candidate path, both symlinks of kind 'l', so the
stderr-alias check could never fire and launch diagnostics
could write into the credential file; stderr is now fstat'ed
and the path stat'ed following symlinks (new stat_identity
stub).  (2) credential_stdio_supported and
credential_masked_valid lstat'ed /proc/self/fd/<fd> the same
way, refusing every supported fifo/null/tty and every sealed
replacement; both fstat the descriptor now, and seal/flag
query errors propagate as OS errors, not refusal wording
(credential_env_claim likewise).  (3)
credential_projection_apply masked with Data mode 0o444;
upstream Op::Data(masked, 0o400) is owner-read only.  (4)
credential_env_validate_entries validated duplicates
serde_json collapses into the HashMap (last wins) and
credential_env_exec_env kept duplicate keys where
Command::envs replaces by key; both collapse last-wins.

Negative interception probes expanded 527 to 543 in
codex_sandbox_negative_interception_probes.ml, still
executing the production bwrap argv with forbidden actions
asserted blocked (non-zero exit, effect absent on host):
linux credential-projection/fd-mount/inner-exe/wslg shaped
attempts -- credential-projection/fd-mount/inner-exe/
wslg-alias/command-env/masked-file/stderr-alias/sealed-file/
projection-tree/verify-procfs/take-attachment/duplicate-root
env spellings, credential and fd-mount writers, node and
read-only python -- on top of the round-49..83 five hundred
twenty-seven.  All 543 blocked in this VM;
environment-unavailable stays an explicit skip, never a
pass, and platform_verified stays false.  ococ overlap
registered only: ococ has no credential projection, fd-mount
authentication or WSLg duplicate-root code.  Build:
TMPDIR=~/workspace/.tmp-cache/sandbox84/tmp dune build -j2
--build-dir ~/workspace/.build-sandbox-r84 selftest exe
green; selftest 615 checks, all pass (610 + 5 new round-84
checks), interception probes 543/543 blocked.  Remaining
absent-by-name 0, guardian absent-by-name 0, plan-only 0.
No push (integrator).

Round 85 (2026-12-26, completeness deepening, sandbox line):
New codex_linux_launcher_proxy_lifecycle_tcp_namespace_
boundary_semantics.ml (semantic class name): exec_util.rs +
launcher.rs + proxy_lifecycle.rs + tcp_namespace.rs +
tcp_net_setup.rs + lib.rs/main.rs re-embodied under upstream
names, cross-checking the linux-helper-mounts, bwrap,
managed-proxy-routing and linux-sandbox production copies:
52 bodies -- exec-util 6, launcher 14, proxy-lifecycle 14,
tcp-namespace 8, tcp-net-setup 8, lib/main 2.  52
negative/constraint probes, all pass; platform_verified =
false.  Upstream allowances kept exactly, never tightened: a
system bwrap without --argv0 or fd binds is still selected,
capability flags may sit on stderr alone as substrings,
--unshare-pid after the separator inserts no --as-pid-1, an
already-clear FD_CLOEXEC is a no-op, a descriptor above stdio
moves unmoved, uid 0 keeps exactly CAP_SETFCAP, platform
defaults satisfy the resolver readable check, and dispatch
without the setup argument is a silent no-op.  Registered
subset: unshare/ioctl/capset effects, SCM_RIGHTS transport,
--help capture, OnceLock caching and exec enter as host
inputs.

Production fail-open deviations fixed: (1)
tcp_receive_validate checked all three descriptors before
claiming any; upstream interleaves check and CLOEXEC claim,
so earlier descriptors are claimed even when a later
duplicate/stdio descriptor is rejected.  (2)
resolver_mount_decision never applied the non-UTF-8
resolver-target refusal.  (3) detach_bridge_stdio was its
success shape only; a /dev/null open failure raised instead
of the fallback ladder redirecting bridge output off the
inherited stdio.  (4) system_bwrap_launcher_of_capabilities
kept the program spelling; upstream absolutizes and lexically
normalizes it so it cannot resolve against a later cwd.  (5)
The clear_cloexec stub always issued F_SETFD and
linux_sandbox make_files_inheritable bypassed the
panic-wording transcription.  (6) listener_info swallowed
getsockopt/getsockname failures into the InvalidData wording
where upstream propagates the OS error.

Negative interception probes expanded 543 to 559 in
codex_sandbox_negative_interception_probes.ml, still
executing the production bwrap argv with forbidden actions
asserted blocked (non-zero exit, effect absent on host):
linux launcher/exec-util/proxy-lifecycle/tcp-namespace/
tcp-net-setup shaped attempts -- launcher-exec/exec-util/
proxy-lifecycle/tcp-namespace/tcp-net-setup/
mount-verification/as-pid-1/digest-exit/listener-handoff/
detach-stdio/resolver-mount/dispatch-splice env spellings,
launcher and tcp-namespace writers, node and read-only
python -- on top of the round-49..84 five hundred forty
three.  All 559 blocked in this VM; environment-unavailable
stays an explicit skip, never a pass, and platform_verified
stays false.  ococ overlap registered only: ococ has no
bubblewrap launcher selection, listener handoff or
transparent-TCP namespace code.  Build:
TMPDIR=~/workspace/.tmp-cache/sandbox85/tmp dune build -j2
--build-dir ~/workspace/.build-sandbox-r85 selftest exe
green; selftest 620 checks, all pass (615 + 5 new round-85
checks), interception probes 559/559 blocked.  Remaining
absent-by-name 0, guardian absent-by-name 0, plan-only 0.
No push (integrator).

Round 86 (2026-12-26, completeness deepening, sandbox line):
New codex_linux_bundled_bazel_daemon_mounts_boundary_
semantics.ml (semantic class name): bundled_bwrap.rs +
bazel_bwrap.rs + daemon_mounts.rs + mounts.rs re-embodied
under upstream names, cross-checking the bwrap,
linux-helper-mounts and daemon-mount-alias production
copies: 52 bodies -- bundled-bwrap 16, bazel-bwrap 8,
daemon-mounts 14, mounts 14.  52 negative/constraint
probes, all pass; platform_verified = false.  Upstream
allowances kept exactly, never tightened: a non-executable
bundle candidate is skipped, unset/all-zero digest means no
check and no read, the bazel absolute raw path is returned
unchecked, empty TEST_WORKSPACE adds no logical path, a
manifest line without a space is skipped and the first key
wins, a btrfs device mismatch is authorized only by the
verified mount id, masked/hidden aliases are neither masked
nor errors, modeless Tmpfs/Dir render no --perms.
Registered subset: memfd sealing, accessat EACCESS vs
real-id access, statx/fdinfo/mountinfo contents,
install-context discovery and exec enter as host inputs;
production tightenings kept registered: relative mount
source, Data/stdio backing descriptor and symlink "--"
refusals in render.

Production fail-open deviations fixed: (1)
find_bundled_bwrap_for_exe probed the exe spelling as given;
upstream canonicalizes first (failure None) and normalizes
the winner absolute, so a planted codex-resources/bwrap
beside a relative/symlinked spelling no longer wins.  (2)
bundled_bwrap_candidates parent of "/a/b/" and "/a/b/." was
"/a/b"; Rust Path::parent yields "/a".  (3) bazel candidate
is debug_assertions-only upstream; production pins the
release arm and never consults CARGO_BIN_EXE_bwrap/runfiles
env.  (4) find_legacy_bundled_bwrap/find_bundled_bwrap
returned unnormalized spellings; winners are absolutized.
(5) bundled_source_validate stat'ed the path; prepare opens
O_NONBLOCK, fstats the retained descriptor and moves it
above stdio, closing the symlink-swap window.  (6)
seal_bundled_bwrap returned the reopened sealed descriptor
unmoved (stdio aliasing).  (7) verify_bundled_digest
compared hex spellings; uppercase expected now verifies
(byte comparison upstream).

Negative interception probes expanded 559 to 575 in
codex_sandbox_negative_interception_probes.ml, still
executing the production bwrap argv with forbidden actions
asserted blocked (non-zero exit, effect absent on host):
bundled-bwrap/bazel-bwrap/daemon-mounts/mounts shaped
attempts -- bundled-bwrap/bazel-bwrap/daemon-mounts/
mounts-render/sealed-bundle/digest-verify/legacy-candidate/
runfiles-manifest/mountinfo-alias/bind-try/ro-bind-data/
verify-fd-mount env spellings, bundled and daemon-mounts
writers, node and read-only python -- on top of the
round-49..85 five hundred fifty-nine.  All 575 blocked in
this VM; environment-unavailable stays an explicit skip,
never a pass, and platform_verified stays false.  ococ
overlap registered only: ococ has no bundled-bubblewrap
sealing, bazel runfiles candidate or daemon mount-alias
code.  Build: TMPDIR=~/workspace/.tmp-cache/r86-sandbox
dune build -j2 --build-dir ~/workspace/.build-sandbox-r86
selftest exe green; selftest 625 checks, all pass (620 + 5
new round-86 checks), interception probes 575/575 blocked.
Remaining absent-by-name 0, guardian absent-by-name 0,
plan-only 0.  No push (integrator).

Round 87 (2026-12-26, unit-test surface expansion, sandbox line):
New codex_sandbox_unit_test_surface_semantics.ml (semantic class
name): full per-crate unit-test census registered against the
earlier selected subset of 207 -- linux-sandbox denominator 303
(selected 110, host/live suite exclusion 109, residual 84),
sandboxing denominator 165 (selected 90, platform exclusion 66
seatbelt/windows, residual 9), execpolicy denominator 38
(selected 7, newly pinned basic.rs 31, residual 0).  No
cross-track sum; platform_verified = false.  52 semantic
probes, all pass: census arithmetic, the execpolicy basic
cluster (append dedupe, network domain compile/wildcard,
justification, alias expansion, match/not-match examples,
strictest decision single/multiple, heuristics fallback,
host_executable validation/last-wins/resolution arms, canonical
matching), three sandbox modes, network variants,
writable_roots explicit/exclude arms, protected metadata
spelling variants (double-slash/dot refused by predicate;
dotdot lexical allowance kept exactly, real block pinned by
interception probe), and hook-trust three-state decision
algebra (untrusted observation skip with visible notice,
constraint skip recorded fail-open residual, hash change =
untrusted, same hash executes).  Hook engine wiring and the
marker-file three-state probe remain a registered residual for
the hook-owning line, not claimed here.  First run failures
were probe-side (append parent dir, not-match wording, dotdot
predicate expectation), no production deviation found this
round; ococ overlap registered only (no execpolicy evaluator
or permission-profile algebra in ococ).

Negative interception probes expanded 575 to 591 in
codex_sandbox_negative_interception_probes.ml, executing the
production bwrap argv with forbidden actions asserted blocked:
execpolicy/hook-trust/unit-surface/host-executable env
spellings, protected double-slash/dot/dotdot spellings,
symlink gitlink and outside-link writes, execpolicy/hook
writers, node write, workspace-write loopback and egress
network attempts, read-only shell and python writes.  All 591
blocked in this VM; environment-unavailable stays an explicit
skip, never a pass, and platform_verified stays false.  Build:
TMPDIR=~/workspace/.tmp-cache/sandbox87/tmp dune build -j2
--build-dir ~/workspace/.build-sandbox-r87 selftest exe green;
round-87 selftest checks 5/5 pass (625-check baseline + 5),
interception probes 591/591 blocked.  No push (integrator).

Unit-test transcription, residual sandbox surfaces (2026-12-26,
sandbox line): new
codex_sandbox_residual_unit_transcription_semantics.ml pins 26
upstream tests by name, semantic 1:1, complementing the round-87
execpolicy basic cluster: linux-sandbox proxy_routing pure
planning 8 (key spelling, loopback parse/ignore, permitted-port
plan with ungranted-port PermissionDenied wording, attribution
extraction, rewrite, default ports, spec JSON), seccomp 9
(request_key per mode, install/mode selection, x32 denied
spellings incl. unflagged aliases, x32 allowed calls and
AF_VSOCK socket/socketpair denial), sandbox_integrity contents
5 (write grants/carveouts, deny-glob, symlink-resolved grants,
protected .codex metadata, missing target), terminal_queries 2
(driver chunking and direct cursor query), tcp_net_setup
resolver denial 1, execpolicy sandbox_migration 1 (banned allow
removal once, marker v1, rerun no-op).  Negative pins are
resident in these checks plus the existing bwrap interception
probe suite.  Blocked platform, platform_verified=false, not
fake-transcribed: seatbelt suites 65, sandboxing windows 1,
windows cwd tilde binding 1, mxc 25, windows-sandbox-rs 293,
windows-sandbox-service 66 (451 total); proxy_routing bridge
reset/drain 2 live-excluded.  Build -j2,
TMPDIR=~/workspace/.tmp-cache/utest-sandbox; selftest all green
(see commit).  No push (integrator).

Unit-test third round (2026-12-26, sandbox line): new
codex_sandbox_unit_test_wslg_lifecycle_semantics.ml pins 21
residual-registry cases by name, semantic 1:1, real-run:
bwrap_wslg 10 (mask after grants/denials read+write root,
ancestor-hidden omission, unrestricted preservation, alias
rejection grant/cwd/executable, glob-symlink skip),
proxy_lifecycle 8 (real SCM_RIGHTS handoff: transfer+cloexec,
malformed 1/2/8 closes all, missing/invalid payload, extra
listener 2/8, all-interfaces), credential_file_env 1 (sealed
memfd, offset-0 read, reserved attribution key refused),
helper_mounts 1 (statx mount identity, different bind source
refused), managed_tcp_relay 1 (loopback SOCKS5 denial never
returns or leaks upstream). Remaining residual: linux_run_main
extra 4, bwrap extra 2, proxy_routing live bridge 2, manager
extra 1; windows tilde 1 blocked platform,
platform_verified=false, plan-only 0.
Production fail-open deviations fixed: WSLg mask was plain
tmpfs (now perms 000 + remount-ro, omitted under hidden
ancestor, legacy planner gained the mask), explicit WSLg alias
grant/cwd/executable paths were not rejected (Fatal wording
verbatim), mask_proc without fresh procfs left host /proc
visible (tmpfs mask), credential_env read() was missing
(offset-0 + JSON map + validation), denied SOCKS5 CONNECT
leaked upstream and read only 5 reply bytes (full frame before
reply check, clean close), identity/statx ino was OCaml int
and crashed on overlay root ino (int64).
Negative interception probes expanded 591 to 607 (wslg/
lifecycle/credential/helper/relay env spellings, double-slash/
dotdot/symlink spellings, writers, node, loopback+egress
network, read-only shell/python), all blocked in this VM;
environment-unavailable stays an explicit skip, never a pass.
ococ overlap registered only: ococ has no WSLg mask, listener
handoff, credential env carrier or helper mount verification.
Build: TMPDIR=~/workspace/.tmp-cache/sandbox-ut3/tmp dune
build -j2 --build-dir ~/workspace/.build-sandbox-ut3 selftest
exe green; selftest 718 checks all pass, probes 607/607
blocked. No push (integrator).

Unit-test fourth round (2026-12-26, sandbox line): new
codex_sandbox_unit_test_bridge_mask_semantics.ml pins the 9
residual-registry cases left by round 3 by name, semantic 1:1,
real-run (11 checks; the two linux_run_main base cases were
already counted selected, only their 4 test_case expansions were
residual): linux_run_main extra 4 (detects_proc_mount_failures
second destination, ignores_unrelated_mount_errors expansions
2-4, both production matcher twins), bwrap extra 2
(missing_denials_share_one_visible_mask both arms: one shared
555 tmpfs + remount-ro mask at the missing parent, no child
mask, parent not materialized on the host), proxy_routing live
bridge 2 (real loopback SO_LINGER-zero reset on either side
releases the single bridge permit while the idle peer stays
open and returns an error; upload failure drains the pending
response before erroring), manager extra 1
(self_helper_tracks_gate_changes_after_unlink: gate-off and
external launcher untouched with zero seal attempts, first
EMFILE-class seal stays pending, retry seals, sealed fd still
reads the original bundle after unlink/replace and is not
inherited by a child shell, gate-off again restores the
original command). Remaining residual: sandboxing launch
windows tilde 1 blocked platform, platform_verified=false,
plan-only 0.
Production deviation fixed: the managed-proxy copy pump was a
single select loop that shut both sockets down immediately on
any copy error and swallowed the error, truncating a pending
response on upload failure; it is now upstream's two
copy_and_shutdown threads (destination write shutdown, peer
signal, 1s flush grace on error before both-sides shutdown so
a stalled peer still releases the permit, copy error returned
with the download error winning).
Negative interception probes expanded 607 to 623
(proc-mount/bridge-reset/upload-drain/missing-denial/self-helper
env spellings, double-slash/dotdot/symlink spellings, writers,
node, loopback+egress network, read-only shell/python), all
623 blocked in this VM (proc-omitted variant);
environment-unavailable stays an explicit skip, never a pass.
ococ overlap registered only: ococ has no managed-proxy bridge
copy pump, missing-denial mask planner or self-helper gate.
Build: TMPDIR=~/workspace/.tmp-cache/sandbox-ut4/tmp dune build
-j2 --build-dir ~/workspace/.build-sandbox-ut4 selftest exe
green; selftest 730 checks all pass, probes 623/623 blocked.
No push (integrator).

Unit-test fifth round (2026-12-26, sandbox line): new production
codex_hook_trust_gate.ml plus
codex_sandbox_unit_test_hook_host_semantics.ml.  Approved-hosts
managed network: the 4 upstream network-proxy host_policy_tests
pinned by name, semantic 1:1, real-run against production
Codex_network_proxy_runtime_semantics with counted mock DNS
(never real DNS): exact IP restrictions follow IPv4 across
mapped/NAT64 spellings in deny and review arms for both host
and resolved target, IPv4 and NAT64 require separate explicit
grants, unapproved hosts trigger zero DNS lookups (empty and
non-empty allowlist) while an approved host resolving private
still blocks NotAllowedLocal, and review selectors precede
exact/wildcard allows (review set = upstream decider call set;
ordinary allows and explicit denies skip review) with the
approved recheck still applying the local/private DNS rule.
The decider/remote transport arm stays a registered residual
for its owning line, not claimed.  Hook trust residual
advanced inside this partition: the gate is the single
execution path, computes the current hash from the command
itself, and has no force-execute parameter -- untrusted/unknown
never executes, observation skip returns a visible notice,
constraint skip returns a recorded fail-open residual entry
(upstream behaviour 1:1), changed hash is untrusted.  Marker-
file three-state probe runs for real (6 cases: trusted
observation/constraint write the marker; untrusted/unknown
observation and untrusted/changed-hash constraint write no
marker).  Hook engine wiring to the gate on main/sub paths and
sandbox -P profile wiring remain registered residuals outside
this partition.  No production deviation found this round;
first-run host-policy pins all passed against existing
production code.  Remaining residual: sandboxing launch
windows tilde 1 blocked platform, platform_verified=false,
plan-only 0; execpolicy 38/38 unchanged.
Negative interception probes expanded 623 to 639
(hook-trust/approved-hosts/host-policy/review-domain/nat64
env spellings, double-slash/dotdot/symlink spellings, writers,
node, loopback+egress network, read-only shell/python), all
639 blocked in this VM; environment-unavailable stays an
explicit skip, never a pass.  ococ overlap registered only:
ococ has no managed-network host policy or hook trust gate.
Build: TMPDIR=~/workspace/.tmp-cache/sandbox-ut5/tmp dune
build -j2 --build-dir ~/workspace/.build-sandbox-ut5 selftest
exe green; selftest 742 checks all pass (730 + 12 new),
probes 639/639 blocked.  No push (integrator).

Unit-test sixth round (2026-12-26, sandbox line): new
codex_sandbox_unit_test_globset_amend_semantics.ml pins 35
upstream tests by name, semantic 1:1, real-run: execpolicy
amend 6 (creates directories, duplicate-newline, missing-
newline insertion, network rule normalization, prefix+network,
wildcard host rejected with verbatim wording and no file
created; execpolicy now 38/38 named in code), network-proxy
policy compile_globset 7 (apex/subdomain, bracketed and scoped
IPv6, trailing dots, wildcards, mid-label, question-mark
contract table allow+deny), runtime compile_globset 9 (global
allow, dedupe, apex in/exclusion, case-insensitivity, [*] /
**.[*] / * / "[" denylist rejections), config_state 4 ([*] and
* allowed as allowed_domains, rejected as denied_domains with
upstream invalid-value wording), add_allowed/add_denied_domain
6 (opposite-list removal case-folded, deny forces block under
global allowlist, fixed managed baseline rejects expansion for
both lists, expansion-enabled baseline accepts), clamp_bind_
addrs 3 (non-loopback kept when dangerously allowed, forced
loopback under all-unix-sockets and unix-socket allowlist,
IPv6 loopback untouched).  Hook-trust three-state marker probe
stays resident unchanged.  Remaining residual: sandboxing
launch windows tilde 1 blocked platform, platform_verified=
false, plan-only 0; network-proxy tests absent by name in code
192 of 424 (many covered semantically unnamed; next clusters
apply_proxy_env / mitm_hook evaluate / audit events).
Production fail-open deviations fixed: (1) upstream_policy
is_global_wildcard_domain_pattern spelling list missed
"[*]"/"**.[*]" and wrongly flagged "**"; now delegates to the
domain-matcher expand(normalize) rule.  (2) build_policy_state
denied pre-check had the same list and hard-coded "*" wording;
now same predicate, trimmed pattern rendered.  (3)
runtime_constraints dropped denied_domains/denylist_expansion,
so a fixed managed denylist could not reach update_domain_
list; fields restored plus production validate_against_
constraints bridge to the constraint validator, so expansion
against a fixed baseline is rejected for both lists (no
authorization loosening).  Negative interception probes
expanded 639 to 655 (globset/amend/clamp/baseline/wildcard env
spellings, double-slash/dotdot/symlink spellings, writers,
node, loopback+egress network, read-only shell/python), all
655 blocked in this VM (proc-omitted variant);
environment-unavailable stays an explicit skip, never a pass.
ococ overlap registered only: ococ has no network-proxy
globset, managed domain lists or execpolicy amend.  Build:
TMPDIR=~/workspace/.tmp-cache/ut6-sandbox dune build -j2
--build-dir ~/workspace/.build-sandbox-ut6 selftest exe green;
selftest 778 checks all pass (742 + 35 new + 1 count), probes
655/655 blocked.  No push (integrator).

Unit-test seventh round (2026-12-26, sandbox line): new
codex_sandbox_unit_test_host_blocked_constraints_semantics.ml
pins 43 upstream network-proxy tests by name, semantic 1:1,
real-run: runtime validate_policy_against_constraints 16
(widening allowed/mode rejected, expansion allowed when
enabled, wildcard narrowing allowed / widening rejected,
global wildcard in managed allowlist rejected in *, [*] and
**.[*] spellings, managed denied entries required, fixed
denylist expansion rejected, enabling / allow-local-binding /
allow-all-unix-sockets rejected against managed opt-outs incl.
managed unix allowlist, allow-all-unix allowed with opt-in
and when unmanaged; run against the production full validator
in codex_proxy_upstream_policy), runtime host_blocked/DNS 19
(deny wins, allowlist required incl. brokerage-created default
allowlist arm, subdomain wildcard excludes apex, global
wildcard except denylist, loopback/private/scoped-IPv6
rejection, explicit local grants incl. standalone-subset vs
override localhost arms, exact scoped-IPv6 allow/deny match,
equivalent IP literal spellings denied before local binding,
DNS-failure and all-answers NAT64 checks, timeout/error
fail-closed vs public resolution; B mock DNS only, never real
DNS), blocked queue 3 (snapshot non-consuming, drain window
capped at MAX_BLOCKED_EVENTS dropping oldest, violation log
line exact payload), policy 5 (full/limited method table,
loopback localhost variants and IP literals, non-public
ranges incl. v4-mapped/NAT64).  Hook-trust three-state marker
probe stays resident unchanged.  Remaining residual:
sandboxing launch windows tilde 1 blocked platform,
platform_verified=false, plan-only 0; network-proxy tests
absent by name in code 149 of 424 (192 - 43, machine recount;
next clusters apply_proxy_env / mitm_hook evaluate / audit
events / config parse_host_port).  No production deviation
found this round; first-run pins all passed against existing
production code (one harness type fix only, no assertion
changed).  Negative interception probes expanded 655 to 671
(host-blocked/constraints/allowlist/denylist/local-binding env
spellings, double-slash/dotdot/symlink spellings, writers,
node, loopback+egress network, read-only shell/python), all
671 blocked in this VM (proc-omitted variant);
environment-unavailable stays an explicit skip, never a pass.
ococ overlap registered only: ococ has no network-proxy host
policy, managed constraints or blocked queue.  Build:
TMPDIR=~/workspace/.tmp-cache/ut7-sandbox dune build -j2
--build-dir ~/workspace/.build-sandbox-ut7 selftest exe green;
selftest 822 checks all pass (778 + 43 new + 1 count), probes
671/671 blocked.  No push (integrator).

Unit-test eighth round (2026-12-26, sandbox line): new
codex_sandbox_unit_test_proxy_env_hook_semantics.ml pins 46
upstream network-proxy tests by name, semantic 1:1, real-run:
config parse_host_port/host_and_port/resolve_addr 14 (empty
and whitespace error, scheme+path, userinfo strip, bracketed
and unbracketed IPv6, invalid-port fallback, localhost/IP/
hostname-loopback resolve), proxy env 13 (lowercase and
websocket proxy-url detection, apply_proxy_env_overrides
common vars, local-binding NO_PROXY, only expected keys,
MITM CA bundle vars without NIX_SSL_CERT_FILE, command-scoped
CA override preserved incl. empty DENO_CERT, HTTP ALL_PROXY
without socks, plain HTTP URL, three macOS GIT_SSH_COMMAND
arms through the production on_macos parameter), mitm_hook
19 (secret User-Agent rejection, validate MITM/full-mode/
body/relative-file/dual-source/invalid-wildcard, compile
env-backed and real-temp-file-backed headers, evaluate first
match with scheme/port fallthrough, query/header constraints,
ambiguous credential query/header rejection with method case
rules, wildcard path/query/header, segment boundary,
normalization-unsafe paths, literal glob metacharacters,
literal: reserved prefixes, hooked no-match, no-hooks).
Production addition: mitm_hook_actions_debug renders injected
headers as Sensitive only, so the upstream debug-redaction
assertion runs against production code (no secret in debug
output); no other production deviation found, first-run pins
passed (one harness type annotation fix only). Remaining
residual: sandboxing launch windows tilde 1 blocked platform,
platform_verified=false, plan-only 0; network-proxy tests
absent by name in code 103 of 424 (149 - 46, machine recount;
next clusters http_proxy accept/plain, certs CA bundle,
network_policy audit events, connect_policy, socks5 mode).
Hook engine wiring, -P profile and approved-hosts transport
stay registered residuals, not fake-wired. Negative
interception probes expanded 671 to 687 (proxy-env/mitm-hook/
host-port/ca-bundle/git-ssh env spellings, double-slash/
dotdot/symlink spellings, writers, node, loopback+egress
network, read-only shell/python), all 687 blocked in this VM
(proc-omitted variant); environment-unavailable stays an
explicit skip, never a pass. ococ overlap registered only:
ococ has no network proxy, proxy env writer or MITM hooks.
Build: TMPDIR=~/workspace/.tmp-cache/ut8-sandbox dune build
-j2 --build-dir ~/workspace/.build-sandbox-ut8 selftest exe
green; selftest 869 checks all pass (822 + 46 new + 1 count),
probes 687/687 blocked. No push (integrator).

Unit-test ninth round (2026-12-26, sandbox line): new
codex_sandbox_unit_test_proxy_accept_audit_semantics.ml pins 45
upstream network-proxy tests by name, semantic 1:1, real-run:
network_policy audit 9 (observer domain+non-domain, decider
allow override, baseline allow execution id, baseline deny,
decider ask, metadata fields, non-domain block event,
not_allowed_local deny, ask source), connect_policy 6 (direct
connector non-public reject/allow arms with a real loopback
listener and real dial, policy refresh cannot grant a missing
dial approval incl. mapped/NAT64 blocked spellings and SOCKS
name-literal authorization, non-public resolved addresses for
an allowlisted hostname), http_proxy 22 (CONNECT limited/
allowlisted/environment-id/brokered-defer/hooked-no-MITM/
denylisted, all-resolved-blocked policy denial with audit
allow+deny and one blocked record, plaintext credential
opt-in, configured forward scheme/port/scope matrix, brokered
alias plain block, opaque server-first tunnel with real banner
bytes, inbound CONNECT upstream attribution with a real
captured upstream head carrying only the controller call id,
absolute-form HTTPS hooked block with zero upstream dials,
unix-socket method/allowlist/attempt arms, private-IP
upstream routing, Host-header validation, hop-by-hop removal),
socks5 8 (disabled/limited-non-HTTPS/UDP audit events, limited
MITM, brokered TLS detect, limited without MITM, hooked MITM /
hooked non-HTTPS).  Production accept/plain/socks/connect
bodies run against production runtime state (mock DNS only),
audit emitter, blocked queue, hook compiler/evaluator and
credential-destination matcher.
Production deviations fixed: (1) audit tracing field was
http.request.request_method, upstream is http.request.method.
(2) forward_connect_tunnel dropped connect_call_id, so inbound
CONNECT attribution could never reach the upstream connector;
dial now receives proxy + call id.  Remaining residual:
sandboxing launch windows tilde 1 blocked platform,
platform_verified=false, plan-only 0; network-proxy tests
absent by name in code 58 of 424 in the series count
(103 - 45; raw machine recount 60, next clusters proxy
builder/lifecycle, config, certs CA bundle, main_tests,
runtime unix-socket).  Hook engine wiring, -P profile and
approved-hosts transport stay registered residuals.
Negative interception probes expanded 687 to 703
(proxy-accept/audit/connect/socks env spellings, double-slash/
dotdot/symlink spellings, writers, node, loopback+egress
network, read-only shell/python), all 703 blocked in this VM
(proc-omitted variant); environment-unavailable stays an
explicit skip, never a pass.  ococ overlap registered only:
ococ has no network proxy.  Build: TMPDIR=
~/workspace/.tmp-cache/ut9-sandbox dune build -j2
--build-dir ~/workspace/.build-sandbox-ut9 selftest exe green;
selftest 915 checks all pass (869 + 45 new + 1 count), probes
703/703 blocked.  No push (integrator).

Unit-test tenth round (2026-12-26, sandbox line): new
codex_sandbox_unit_test_proxy_config_certs_semantics.ml pins 47
upstream network-proxy tests by name, semantic 1:1, real-run:
config 11 (default baseline, broker disable restores MITM /
preserves external CA, trusted https OpenAI endpoints, managed
ports reject ephemeral, struct defaults, external MITM CA decode,
set_allowed preserves deny, domain permissions serialize shape,
resolve_runtime unix-socket path validation per executor OS and
unix-style absolute entries), standalone 3 (constraints preserved
and weakened policy rejected, managed socket paths exact,
parsing modes unknown fields), main 7 (MITM enablement, dynamic
keys, strict flag, policy socket grant over a real unix socket
with private-permission refusal and exact destination JSON,
controller EOF before listener startup, listener overrides,
readiness reserved ports with real loopback HTTP 403 + SOCKS
greeting and no-clobber publish), responses 1, runtime 7
(platform roots once per MITM launch, reload broker enablement,
managed-disabled no virtualization, unix allowlist macOS /
symlink / allow-all / non-macOS arms), mitm_hook jwt 2 (reject
tunnels/trace/ambiguous/unsafe, strip rule preserved and owner
released), certs 12 (private key not persisted, external CA
private-key/mismatch/non-unix fail-closed, trust bundle artifact
dir and inherited-bundle skips, artifact pruning with real flock
leases, stale/hash bundle paths, startup file+directory append,
symlink reuse refusal; host crypto at the injected boundary),
proxy windows 4 (loopback clamp, managed listener reservation
fallback/preserve/ephemeral with real binds). Production
deviation fixed: launch-decision default_socks_url was
socks5://127.0.0.1:8081, upstream default is
http://127.0.0.1:8081. Remaining residual: sandboxing launch
windows tilde 1 blocked platform, platform_verified=false,
plan-only 0; network-proxy tests absent by name in code 11 of
424 (58 - 47, machine recount; all proxy.rs builder/lifecycle:
wait, startup windows, remote decider x2, managed/non-codex
builder, prepare x2, private credential context, remote launch,
lazy socks upgrade). Hook engine wiring, -P profile and
approved-hosts transport stay registered residuals. Negative
interception probes expanded 703 to 719 (proxy-config/certs/
standalone/policy-socket/jwt env spellings, double-slash/dotdot/
symlink spellings, writers, node, loopback+egress network,
read-only shell/python), all 719 blocked in this VM
(proc-omitted variant); environment-unavailable stays an
explicit skip, never a pass. ococ overlap registered only: ococ
has no network proxy. Build: TMPDIR=~/workspace/.tmp-cache/
ut10-sandbox dune build -j2 --build-dir
~/workspace/.build-sandbox-ut10 selftest exe green; selftest
963 checks all pass (915 + 47 new + 1 count), probes 719/719
blocked. No push (integrator).

Unit-test eleventh round (2026-12-26, sandbox line): new
codex_sandbox_unit_test_proxy_builder_lifecycle_semantics.ml
pins the last 11 upstream network-proxy tests by name, semantic
1:1, real-run: wait fail-fast (real listener threads, first
error wins over a pending listener in both arms), windows
unix-socket startup (non-windows loopback clamp + warning vs
windows 0.0.0.0 bind, settings zeroed, remote launch keeps the
unix entries), remote policy decider recheck (forged attribution
restored to remote/execution-1, live add_denied_domain denies
BaselinePolicy without re-calling the decider, owner domains in
the launch, managed-allowed-only scope exposes no decider),
remote decider stops with scope (pending decider thread, scope
drop denies not_allowed, never the late Allow), managed builder
loopback (ephemeral real binds; windows shared ingress exact
addrs, second/third builders share addrs with distinct SIDs,
allow-local-binding replace, shutdown clears the SID),
non-codex builder configured ports 43128/48081, prepare
optional unix permissions (both allow-all arms, windows zeroed),
prepare environment port sync (local/remote env ports equal the
sandbox loopback ports, legacy apply equals prepared env,
windows local is the shared addr with a SID and remote is not),
private credential context (GH_HOST restored exactly for
absent/empty/visible previous values, dummy != real, scoped mask
only, sibling withheld, injection only at the private host),
remote launch execution scope (broker-only disabled, BuiltInOnly
plaintext refusal, custom provider equality with masking off and
refusal with configured providers under plaintext, masking on
carries the provider rules, owner policy requires enabled, the
enabled/mode/domain/url matrix, attribution token rewritten),
lazy SOCKS upgrade (non-windows reserved take_socks None with
the occupied addr kept; windows HTTP-only prepare exposes only
the HTTP port, upgrade binds a real managed-range SOCKS port
visible through the first proxy and its cached environment,
remote prepare stays single-port without the ports key).
Production deviations fixed, fail-closed first: (1)
remote_policy_decider checked the execution lifetime only
before evaluation, so a scope drop racing a pending decider
returned its late Allow; lifetime is now re-checked after
evaluation and denies not_allowed, matching the biased select.
(2) parse_host_port treated every colon-bearing string as an
unbracketed IPv6 literal, so scheme URLs silently dropped
configured proxy ports to the 3128/8081 defaults; IPv6 literal
validation is now the IpAddr shape.  (3) The Windows shared
ingress was copied per builder, so a SOCKS upgrade was
invisible to earlier proxies and prepare exposed the configured
(not yet running) SOCKS port; the ingress is now one shared
object with an active-SOCKS flag, and prepare exposes it only
while running.  (4) remote_launch_config retained credential
provider rules in the transported proxy config even with
masking off; they now travel only inside the masking opt-in.
(5) set_allow_unix_sockets was missing from the lifecycle
config surface; transcribed.  (6) environment listener creation
now receives the local SOCKS addr as the disabled-SOCKS
fallback, as upstream.  Remaining residual: sandboxing launch
windows tilde 1 blocked platform, platform_verified=false,
plan-only 0; network-proxy tests absent by name in code 0 of
424 (11 - 11, machine recount; the network-proxy unit-test
surface is now fully pinned by name).  Hook engine wiring, -P
profile and approved-hosts transport stay registered residuals.
Negative interception probes expanded 719 to 735
(proxy-builder/shared-ingress/remote-decider/remote-launch/
lazy-socks env spellings, double-slash/dotdot/symlink
spellings, writers, node, loopback+egress network, read-only
shell/python), all 735 blocked in this VM (proc-omitted
variant); environment-unavailable stays an explicit skip, never
a pass.  ococ overlap registered only: ococ has no network
proxy.  Build: TMPDIR=~/workspace/.tmp-cache/ut11-sandbox dune
build -j2 --build-dir ~/workspace/.build-sandbox-ut11 selftest
exe green; selftest 975 checks all pass (963 + 11 new + 1
count), probes 735/735 blocked.  No push (integrator).

Unit-test twelfth round (2026-12-27, sandbox line): machine
recount first -- network-proxy has 426 unique upstream test
names, the round-11 series count of 424 missed two config.rs
credential-broker environment tests; new
codex_sandbox_unit_test_dangerous_command_semantics.ml pins 50
upstream tests by name, semantic 1:1, real-run: network-proxy
config 2 (ambiguous GH_HOST/gh_host case-conflict disables
brokerage on the windows decision arm, MITM restored off,
remote projection exactly the pre-broker one, non-windows arm
keeps brokerage and remote projection refused; non-unicode
process environment in a real forked child, broker stays
enabled), shell-command command_safety 47
(is_dangerous_command.rs 7: rm -rf/-f, forced variants incl.
sudo/env wrappers, wrapper depth 8 ForcedRm vs 9 fail-closed
Other, complex shell syntax incl. substitution/trap/for-loop,
non-forced/non-literal not dangerous, direct PowerShell words
Other on windows and None on host; windows_dangerous_commands.rs
40: Start-Process URL spellings incl. mixed case and trailing
semicolon, cmd start/del/erase/rd/rmdir force+recursive+quiet
arms, chained/concatenated operators, quoted/title start,
browser/explorer GUI launch, Remove-Item/ri/rm -Force segment
rules incl. block/brackets/comma/no-space chain, benign
separate-command -Force not flagged; every windows case also
asserts the guardian composition agrees), guardian-context
audio_transcripts 1 (budget omission visible with call label,
empty silence ignored; guardian-context absent-by-name now 0).
Production deviation fixed, fail-closed: capture_context
retained a non-UTF-8 process-env GH_HOST byte string as a
trusted destination hint; std::env::var fails on non-unicode,
so the process-env arm now drops non-UTF-8 values (overrides
are unicode by type upstream, untouched).  First full run
froze the failure list at exactly that 1 of 1026 checks.
Remaining residual: sandboxing launch windows tilde 1 blocked
platform, windows-sandbox-rs 128 absent by name blocked
platform (pure subsets not fake-converted), platform_verified
= false, plan-only 0; network-proxy absent by name 0 of 426,
command_safety absent by name 0 of 47; shell-command
bash.rs 23 / parse_command.rs 83 / powershell.rs 9 absent by
name registered as the tools line surface, not claimed.  Hook
engine wiring, -P profile and approved-hosts transport stay
registered residuals.  Negative interception probes expanded
735 to 751 (dangerous-command/forced-rm/powershell-force/
broker-context/audio-transcript env spellings, double-slash/
dotdot/symlink spellings, writers, node, loopback+egress
network, read-only shell/python), all 751 blocked in this VM
(proc-omitted variant); environment-unavailable stays an
explicit skip, never a pass.  ococ overlap registered only:
ococ has no dangerous-command classifier or network proxy.
Build: TMPDIR=~/workspace/.tmp-cache/ut12-sandbox dune build
-j2 --build-dir ~/workspace/.build-sandbox-ut12 selftest exe
green; selftest 1026 checks all pass (975 + 50 new + 1 count),
probes 751/751 blocked.  No push (integrator).

Unit-test thirteenth round (2026-12-27, sandbox line): machine
recount first -- sandboxing 161 / linux-sandbox 223 / execpolicy
38 / network-proxy 426 / guardian-context 88 absent by name 0;
windows-sandbox-rs 290 total with 128 absent by name.  New
codex_sandbox_unit_test_windows_allow_resolved_semantics.ml pins
43 of those 128 by name, semantic 1:1, real-run: allow.rs 9
(compute_allow_paths writable-root allow set, .git dir/file and
.codex/.agents/.aws deny sets, missing protected subdirs skipped,
TEMP/TMP env include/exclude arms, unix /tmp ignored on the
windows arm, runtime workspace roots not command cwd),
resolved_permissions.rs 11 (managed/restricted gates exact
wording, workspace-root materialization incl. deny subpath and
project-roots glob entry-major expansion, workload TEMP/TMP
resolution with slash-tmp dropped, empty/relative/missing temp
never creating write capabilities, explicit empty/missing write
override never falling back to temp, token-mode readonly vs
writable family, full-disk write refusal, elevated root-read
validation incl. deny carveout ok and root deny-glob refused),
lib.rs 4 (network block restricted/read-only vs enabled, legacy
preflight skips non-managed profiles), winutil.rs 2
(argv_to_command_line cmd-script preservation and CRT quoting),
path_normalization.rs 1 (case/separator canonical key), wfp.rs 2
(all twelve filter keys and names unique), setup_error.rs 3
(username segment redaction incl. multiple occurrences, unknown
segments untouched), logging.rs 4 (daily rolling filename/path,
codex-home sandbox dir, utf8-boundary preview, log_note daily
file), deny_read_acl.rs 3 (missing path preserved, existing
lexical+canonical planned, filesystem root refused exact
wording), cap.rs 2 (equivalent cwd spellings share one workspace
SID key in a real cap_sid file, extra write roots get distinct
path-scoped SIDs), sandbox_utils.rs 2 (git safe.directory
injection for .git directory and gitfile worktree, nested root
pair).  Production deviation fixed, fail-closed first:
argv_to_command_line applied CRT quoting to cmd.exe /c scripts
instead of the cmd-script serialization, mangling a quoted
executable inside the script; it now tries cmd_script_command_line
first exactly as winutil.rs.  First full run froze the failure
list at exactly that 1 of 1070 checks.  Remaining residual:
sandboxing launch windows tilde 1 blocked platform,
windows-sandbox-rs 85 absent by name blocked platform
(setup/helper-materialization/identity/runner-client/firewall/
spawn-prep/ipc-framed arms; pure subsets not fake-converted),
platform_verified = false, plan-only 0; shell-command bash.rs 23
/ parse_command.rs 83 / powershell.rs 9 absent by name stay the
tools line surface, registered not claimed.  Hook engine wiring,
-P profile and approved-hosts transport stay registered
residuals.  Negative interception probes expanded 751 to 767
(windows-allow/resolved-permissions/deny-read-acl/cap-sid/
git-safe env spellings, double-slash/dotdot/symlink spellings,
writers, node, loopback+egress network, read-only shell/python),
all 767 blocked in this VM (proc-omitted variant);
environment-unavailable stays an explicit skip, never a pass.
ococ overlap registered only: ococ has no windows sandbox.
Build: TMPDIR=~/workspace/.tmp-cache/ut13-sandbox dune build -j2
--build-dir ~/workspace/.tmp-cache/ut13-sandbox-build selftest
exe green; selftest 1070 checks all pass (1026 + 43 new + 1
count), probes 767/767 blocked.  No push (integrator).

Unit-test fourteenth round (2026-12-27, sandbox line): machine
recount first -- windows-sandbox-rs 290 total, 85 absent by name
(round-13 registry).  New
codex_sandbox_unit_test_windows_setup_semantics.ml pins 36 of
those 85 by name, the whole setup.rs cluster, semantic 1:1,
real-run: lion A pure-semantic (loopback proxy URL common forms
and non-loopback/zero-port rejection, proxy ports dedupe/sort
incl. internal wire key, offline proxy settings online-ignore
vs offline-capture, provisioning settings/listeners preserve
all inherited ports incl. scheme classification, marker
mismatch online-ignore vs offline drift exact wording,
explicit proxy settings preference, elevated payload contains
no caller ACL roots, deny-read payload preserves explicit
spelling), B mockable IO (real temp dirs/files/threads:
setup completion requires ready artifacts exact code/wording,
identical setup requests share one in-flight run incl. shared
error arm, report-helper-failure uses/ignores setup_error.json
by clear outcome, setup refresh skips unmanaged profiles
without invoking the helper, preserves workspace-scoped
deny-read paths incl. glob snapshot, rejects root globs before
expansion and invalid deny-read globs, setup exe lookup in
package resource dir for bin exe, profile read roots
exclusions/fallback, profile roots exclude sensitive children
and ssh-config dependencies incl. symlink alias, expanded
child spelling kept, expanded write roots still drop protected
codex home, gather read roots includes helper bin, helper
roots only create a legacy bin, registered payload preserves
explicit bin read root, workspace write roots remain readable,
build payload roots preserves helper/platform roots with read
override and replaces full-read policy without platform
defaults, effective write roots match payload filtering and
use runtime workspace roots, payload deny-write merges
explicit and protected children, full read keeps platform and
explicit paths without granting the drive; host probes only
for platform-default-root existence, USERPROFILE env arm and
helper launch).  No production deviation found; first full
run froze one transcription bug (ssh config visit read a
directory where upstream read_to_string fails soft), fixed in
the transcription, copied assertions untouched.  Remaining
residual: sandboxing launch windows tilde 1 blocked platform,
windows-sandbox-rs 49 absent by name blocked platform
(ipc-framed 3, runner-client 5, helper-materialization 11,
identity 4, logging 1, setup-provisioning 11, firewall 6,
spawn-prep 8; pure subsets not fake-converted),
platform_verified = false, plan-only 0; shell-command bash.rs
23 / parse_command.rs 83 / powershell.rs 9 absent by name stay
the tools line surface, registered not claimed.  Hook engine
wiring, -P profile and approved-hosts transport stay
registered residuals.  Negative interception probes expanded
767 to 783 (windows-setup/setup-refresh/profile-roots/
proxy-ports/helper-bin env spellings, double-slash/dotdot/
symlink spellings, writers, node, loopback+egress network,
read-only shell/python), all 783 blocked in this VM
(proc-omitted variant); environment-unavailable stays an
explicit skip, never a pass.  ococ overlap registered only:
ococ has no windows sandbox.  Build:
TMPDIR=~/workspace/.tmp-cache/ut14-sandbox dune build -j2
--build-dir ~/workspace/.tmp-cache/ut14-sandbox-build selftest
exe green; selftest 1107 checks all pass (1070 + 36 new + 1
count), probes 783/783 blocked.  No push (integrator).

Unit-test fifteenth round (2026-12-27, sandbox line): machine
recount first -- windows-sandbox-rs 49 absent by name
(round-14 registry; recount over the reference tree finds
295 test fns, the 49 absent set unchanged).  New
codex_sandbox_unit_test_windows_residual_semantics.ml (38)
plus codex_sandbox_unit_test_spawn_prep_semantics.ml (8)
pin 46 of those 49 by name, semantic 1:1, real-run: lion A
pure-semantic (framed IPC round-trip, spawn-request profile
serialization with no legacy keys, error payload exact JSON,
runner logon-policy wording and refreshable/retry decisions
incl. WindowsApps 1312 arm and already-running retry-once /
stop-after-two / child-no-replay, helper bin dir and
materialized name, desired offline proxy settings preserve
vs reconcile incl. guardian empty-ports no-churn, blocked
loopback ranges complement, local-policy modify-state
accept/ineffective/partial-coverage, provisioning payload
otel defaults/modes/otel settings, profile-access
policy/cwd matrix, network-block gate on/off), B mockable
IO (real temp dirs/files: registered request never
materializes missing or present source, legacy materializes,
runner copy into shared bin, helper source lookup resource
dir / package resource dir / bin junction via symlink
fixture / package-over-bin and sibling-over-resource
preference, version suffix dev-build metadata, sandbox-users
file removal present/missing, cap-SID deny-path selection
under/outside/nested active roots, root capability SIDs
active-only, legacy deny nested root, legacy capability
roots runtime workspace root and effective-write-root
filtering, legacy spawn offline env rewrite with denybin
stubs under a temp home, common spawn env unchanged;
in-memory DACL model for write-root refresh: stale
delete-child replaced, each SID checked, inherited
delete-child ignored; host probes only for home_dir,
USERPROFILE, process PATH/PATHEXT, separator spelling).
Production deviations fixed, fail-closed first, found by
reading the upstream bodies against occx before the first
full run: (1) blocked_loopback_tcp_ranges in
codex_proxy_windows_residual returned the proxy ports
themselves as the blocked ranges instead of their
complement within 1..=65535 (fail-open: loopback reachable
except the proxy), and blocked_loopback_tcp_remote_ports
now takes ranges and spells them as upstream; (2)
permission-profile special-path serde in
codex_permission_profile emitted the config token string
(":root") as the special value instead of the kind-tagged
object upstream deserialize requires (decode still accepts
the occx-persisted token spelling).  Remaining residual:
sandboxing launch windows tilde 1 blocked platform,
windows-sandbox-rs 3 absent by name blocked platform (two
firewall-COM remote-address/rule-scope acceptance tests and
the setup-log sharing-violation release test; pure subsets
not fake-converted, skip counted), platform_verified =
false, plan-only 0; shell-command bash.rs 23 /
parse_command.rs 83 / powershell.rs 9 absent by name stay
the tools line surface, registered not claimed.  Hook
engine wiring (trust gate remains the only execution path;
no hook execution added), -P profile and approved-hosts
transport stay registered residuals.  Negative interception
probes expanded 783 to 799 (windows-residual/spawn-prep/
helper-materialization/firewall-ranges/cap-sid env
spellings, double-slash/dotdot/symlink spellings, writers,
node, loopback+egress network, read-only shell/python),
all 799 blocked in this VM (proc-omitted variant);
environment-unavailable stays an explicit skip, never a
pass.  ococ overlap registered only: ococ has no windows
sandbox.  Build: TMPDIR=~/workspace/.tmp-cache/ut15-sandbox
dune build -j2 --build-dir
~/workspace/.tmp-cache/ut15-sandbox-build selftest exe
green; selftest 1154 checks all pass (1107 + 46 new + 1
count), probes 799/799 blocked.  No push (integrator).

Unit-test sixteenth round (2026-12-27, sandbox line, resumed
after restart drain; in-flight work salvaged, not discarded):
machine recount first -- network-proxy absent by name 0 of 426
(round 12), so this round takes the approved-hosts /
hook-trust interception cluster.  New production
codex_network_approval_session.ml (410 lines) transcribes the
synchronous state core of upstream
core/src/tools/network_approval.rs; new
codex_sandbox_unit_test_approved_host_hook_semantics.ml pins
24 of the 28 network_approval_tests.rs cases by name,
semantic 1:1, real-run: lion A pure-semantic (pending dedupe
scope execution/port/environment/turn, session approved-host
scope environment + protocol/port with ASCII-lowercased host,
commit-wait replacing stale grants, owner-drop fail-closed
preserving replacement generation, denial-only execution
cancellation, allow-once/session mapping, Never-only flow
disable, Managed-only profile gate, active-call context and
ambiguity never guessed, blocked-vs-explicit outcome
precedence, disconnect fallback cancelling and yielding to
explicit denial, denial messages bounded to 900 approx
tokens), plus one approved-hosts priority probe (session
denial wins over session approval for the identical key;
approval never leaks across environment/protocol/port).
B mockable IO: 12 hook-trust marker cases with real shell
commands against Codex_hook_trust_gate (trusted same-hash
executes observation and constraint; untrusted/unknown/
changed-hash/whitespace-edit/forged-hash observation skips
with visible notice and no marker; constraint skips as
recorded fail-open residual and no marker; notices carry the
current hash; three-state decision matrix).  No production
deviation found in existing code; the denial-bounding
production function was missing and added (fail-closed:
denial stays an error).  Remaining residual: sandboxing
launch windows tilde 1 blocked platform, windows-sandbox-rs
3 absent by name blocked platform (pure subsets not
fake-converted), network_approval_tests async/deferred
remainder 4 registered (execution-cancellation boundary,
manual prompt wakeups, deferred finish, deferred
registration; async transport stays with owning lines),
hook engine wiring to the trust gate, -P profile wiring and
approved-hosts decider/remote transport registered
residuals, platform_verified = false, plan-only 0.
Negative interception probes expanded 799 to 815
(approved-host/hook-trust/pending-approval/session-denied/
attribution env spellings, double-slash/dotdot/symlink
spellings, writers, node, loopback+egress network, read-only
shell/python), all 815 blocked in this VM (proc-omitted
variant); environment-unavailable stays an explicit skip,
never a pass.  ococ overlap registered only: ococ has no
network approval service or hook trust gate.  Build:
TMPDIR=~/workspace/.tmp-cache/ut16-sandbox dune build -j2
--build-dir ~/workspace/.tmp-cache/ut16-sandbox-build
selftest exe green; selftest 1192 checks all pass (1154 + 37
new + 1 count), probes 815/815 blocked.  No push
(integrator).

Unit-test seventeenth round (2026-12-27, sandbox line): machine
recount first -- round-16 registry left exactly 4
network_approval_tests.rs cases registered; all 4 now pinned
by name (8 expanded cases) in new
codex_sandbox_unit_test_network_approval_async_semantics.ml,
semantic 1:1, real-run: lion A pure-semantic
(execution-cancellation boundary pending/accepted/turn-finished
arms, manual prompt wakeups AllowOnce 1 / Deny 1 /
AllowForSession 3, deferred finish denial reuse, deferred
registration attribution until last clone drops), B mockable
IO (hook-trust three-state marker retention).  Production
codex_network_approval_session extended: manual-prompt queue
(single visible prompt, permit return wakes one waiter,
session grant closes queue waking all into Approved, queued
executions hold elicitation pause until their review
completes, resolved-approval event once per owner), deferred
registration (finish-once outcome reuse, last-drop removal,
cancelled-without-outcome abandoned fail-closed), inline gate
order (attribution, cancelled owner denied before session
grant -- late callback never resurrects, then session cache).
No pre-existing production deviation found; the async state
core was missing and added, assertions untouched.  Remaining
residual: sandboxing launch windows tilde 1 blocked platform,
windows-sandbox-rs 3 absent by name blocked platform (pure
subsets not fake-converted, skip counted), hook engine wiring
to trust gate, -P profile wiring and approved-hosts
decider/remote transport registered residuals,
platform_verified = false, plan-only 0.  Negative interception
probes expanded 815 to 831 (deferred-finish/manual-prompt/
prompt-queue/elicitation-hold/cancellation-boundary env
spellings, double-slash/dotdot/symlink spellings, writers,
node, loopback+egress network, read-only shell/python), all
831 blocked in this VM (proc-omitted variant);
environment-unavailable stays an explicit skip, never a pass.
ococ overlap registered only: ococ has no network approval
service or hook trust gate.  Build:
TMPDIR=~/workspace/.tmp-cache/ut17-sandbox dune build -j2
--build-dir ~/workspace/.tmp-cache/ut17-sandbox-build selftest
exe green; selftest 1203 checks all pass (1192 + 10 new + 1
count), probes 831/831 blocked.  No push (integrator).

Unit-test eighteenth round (2026-12-27, sandbox line): machine
recount first -- network-proxy absent by name 0 of 426 (round
12), hooks crate 201 unique upstream test names with 0 present
by name in occx/lib.  New production codex_hook_discovery_trust.ml
(922 lines) transcribes the synchronous discovery/trust core of
upstream hooks engine/discovery.rs + config_rules.rs; new
codex_sandbox_unit_test_hook_discovery_semantics.ml pins all 21
discovery tests plus all 4 config_rules tests by name (25),
semantic 1:1, real-run: lion A pure-semantic (hook state only
from user/session-flag layers merged field-by-field, malformed
entries/events ignored, composite requirement source primary,
enterprise synthetic path XML escaping, MCP template/target
listing, SessionEnd MCP skip, Interrupt MCP timeout clamp,
failure-policy and workspace-roots normalization + trust-hash
sensitivity, additionalContextLimit retain/hash/clamp/ignore
arms, matcher drop/keep/star rules, SessionEnd/Interrupt
timeout normalization + async arms, trust-bypass admission and
disabled respect, malformed TOML state, windows command
override by parameter, layer-source metadata), B mockable IO
(hook-trust marker retention in selftest).  Negative probes
resident in-module: untrusted/modified handlers listed but
never admitted, project/system layers cannot write hook state,
plugin fingerprint error skips visibly, empty command/prompt/
async-block skipped, required load failures gate startup.  No
pre-existing production deviation found; the discovery core was
missing and added, assertions untouched.  Remaining residual:
sandboxing launch windows tilde 1 blocked platform,
windows-sandbox-rs 3 absent by name blocked platform, hooks
crate 176 absent by name registered (runner/dispatcher/events
clusters; host wiring stays with owning line), -P profile
wiring and approved-hosts decider/remote transport registered
residuals, platform_verified = false, plan-only 0.  Negative
interception probes expanded 831 to 847 (hook-discovery/
trust-status/state-merge/admission/declaration-hash env
spellings, double-slash/dotdot/symlink spellings, writers,
node, loopback+egress network, read-only shell/python), all
847 blocked in this VM (proc-omitted variant);
environment-unavailable stays an explicit skip, never a pass.
ococ overlap registered only: ococ has no hook engine.  Build:
TMPDIR=~/workspace/.tmp-cache/ut18-sandbox dune build -j2
--build-dir ~/workspace/.tmp-cache/ut18-sandbox-build selftest
exe green; selftest 1235 checks all pass (1203 + 31 new + 1
count), probes 847/847 blocked.  No push (integrator).

Unit-test nineteenth round (2026-12-27, sandbox line): machine
recount first -- network-proxy absent by name 0 of 426 (round
12), hooks crate 176 absent by name after round 18.  New
production codex_hook_dispatcher_selection.ml transcribes the
synchronous dispatcher-selection core of upstream
hooks engine/dispatcher.rs + engine/matcher.rs +
events/common.rs (HookMatcher all/exact-pipe/regex with a real
backtracking regex evaluator, alias-once selection,
matcher-ignoring events, scope/labels, timing gate,
executor-handler completion rule, failure policy); new
codex_sandbox_unit_test_hook_dispatcher_semantics.ml pins all
11 dispatcher tests plus all 11 events/common matcher tests by
name (22), semantic 1:1, real-run: lion A pure-semantic
(duplicate stop handlers kept, interrupt/user-prompt matchers
ignored, overlapping session-start matchers, compact trigger,
pre/post tool-name matching, star, alternation, aliases match
once per handler, declaration order; omitted/star/empty
match-all, pipe alternatives, exact-not-prefix, regex
characters, MCP wildcards, anchored regex, invalid regex
rejected, unsupported events ignore matchers, supported
events keep matchers).  Negative probes resident in-module:
invalid/unsupported regex rejected fail-closed never
match-all, exact/regex never match missing input, other-event
handler never selected, classes/counts/case-flag, failure
policy blocks only failed opt-in preserving diagnostics,
scope/labels/timing/executor gate, common text helpers.  No
pre-existing production deviation found; the dispatcher core
was missing and added, assertions untouched.  Remaining
residual: sandboxing launch windows tilde 1 blocked platform,
windows-sandbox-rs 3 absent by name blocked platform, hooks
crate 154 absent by name registered (runner/events/schema
clusters; host execution wiring stays with owning line), -P
profile wiring and approved-hosts decider/remote transport
registered residuals, platform_verified = false, plan-only 0.
Negative interception probes expanded 847 to 863
(hook-dispatcher/matcher/selection/alias/failure-policy env
spellings, double-slash/dotdot/symlink spellings, writers,
node, loopback+egress network, read-only shell/python), all
863 blocked in this VM (proc-omitted variant);
environment-unavailable stays an explicit skip, never a pass.
ococ overlap registered only: ococ has no hook engine.  Build:
TMPDIR=~/workspace/.tmp-cache/sandbox-ut19 dune build -j 2
--build-dir ~/workspace/.tmp-cache/sandbox-ut19-build selftest
exe green; selftest 1266 checks all pass (1235 + 30 new + 1
count), probes 863/863 blocked.  No push (integrator).

Unit-test twentieth round (2026-12-27, sandbox line): machine
recount first -- hooks crate 154 absent by name after round 19.
New production codex_hook_tool_event_decisions.ml transcribes
the synchronous decision core of upstream
hooks engine/output_parser.rs (pre/post-tool-use,
permission-request and user-prompt-submit structured output,
strict deny-unknown-fields wire decoding, unsupported-field
wording) plus events/pre_tool_use.rs, post_tool_use.rs and
permission_request.rs (command-input shapes incl. tool-cwd path
convention and review_only marker, parse_completed
status/entry/data folding, latest-updated-input by completion
order, deny-wins permission resolution, serialization-failure
outcomes); new
codex_sandbox_unit_test_hook_tool_event_semantics.ml pins all
17 pre_tool_use tests, all 11 post_tool_use tests (4 shared
names, both arms asserted), all 4 permission_request tests and
all 4 output_parser tests by name (32 unique), semantic 1:1,
real-run: lion A pure-semantic (deny/block/allow-rewrite,
deprecated decisions, async handlers keep context but cannot
block/rewrite/decide, environment-sourced allow suppressed
while deny stands, exit-2 stderr rule, continue:false stop
synthesis, reserved updatedInput/updatedPermissions/interrupt
rejection, invalid structured shapes rejected).  Negative
probes resident in-module: unsupported universal fields
invalidate decisions, deny/block without reason never applies,
updatedInput without allow and orphan reason invalid, exit 2
without stderr fails not blocks, unknown fields/bad event name
rejected, failure-block policy denies permission.  No
pre-existing production deviation found; the decision core was
missing and added, assertions untouched.  Remaining residual:
sandboxing launch windows tilde 1 blocked platform,
windows-sandbox-rs 3 absent by name blocked platform, hooks
crate 122 absent by name registered (runner/mod/events/schema
clusters; host execution wiring stays with owning line), -P
profile wiring and approved-hosts decider/remote transport
registered residuals, platform_verified = false, plan-only 0.
Negative interception probes expanded 863 to 879
(hook-pre/post-tool/permission/decision/output-parser env
spellings, double-slash/dotdot/symlink spellings, writers,
node, loopback+egress network, read-only shell/python), all
879 blocked in this VM (proc-omitted variant);
environment-unavailable stays an explicit skip, never a pass.
ococ overlap registered only: ococ has no hook engine.  Build:
TMPDIR=~/workspace/.tmp-cache/ut20-sandbox dune build -j 2
--build-dir _build-ut20-sandbox selftest exe green; selftest
1307 checks all pass (1266 + 40 new + 1 count), probes 879/879
blocked.  No push (integrator).

Unit-test twenty-first round (2026-12-27, sandbox line): machine
recount first -- hooks crate 122 absent by name after round 20.
New production codex_hook_lifecycle_event_decisions.ml
transcribes the synchronous decision core of upstream
events/compact.rs, stop.rs, session_start.rs,
user_prompt_submit.rs, interrupt.rs and session_end.rs plus
the matching output_parser arms (stateless universal-only
compact wire, session/subagent-start, stop/subagent-stop,
interrupt systemMessage-only wire); new
codex_sandbox_unit_test_hook_lifecycle_semantics.ml pins all
7 compact tests, all 8 stop tests, all 5 session_start tests
(continue_false_preserves_context_for_later_turns asserted
for both SessionStart and UserPromptSubmit arms), the 3
remaining user_prompt_submit tests, all 4 interrupt tests and
both session_end tests by name (29 unique), semantic 1:1,
real-run: lion A pure-semantic (compact input lifecycle
metadata, decision:block invalid wire never a block,
continue:false stops pre/post compact, plain stdout ignored;
stop block/exit-2 continuation, blank/missing reason fails,
continue:false overrides block, invalid stdout sync-fails
async-ignored, aggregate reasons concatenated in declaration
order and stop suppresses blocks; session-start plain stdout
context with limit, invalid JSON-like stdout fails and drops
encrypted context under both failure policies, subagent-start
context-only continue:false ignored; user-prompt allowed
feedback requires explicit continue:true and nonblank reason,
claude block blocks/requires reason with async context kept;
interrupt empty/systemMessage warning, control fields invalid
wire, non-JSON and exit-2 standard errors; session-end
matcher other, successful block output ignored).  Negative
probes resident in-module: async compact continue:false never
stops, compact unknown field fails and failure policy stops,
subagent-stop wording, async exit 2 never blocks, interrupt
failure policy relabels without resuming, SessionEnd failure
never blocks, encrypted context retained when stopped.  No
pre-existing production deviation found; the lifecycle
decision core was missing and added, assertions untouched,
first full run green.  Remaining residual: sandboxing launch
windows tilde 1 blocked platform, windows-sandbox-rs 3 absent
by name blocked platform, hooks crate 93 absent by name
registered (engine/mod_tests 50, command_runner 16,
failure_policy 5, schema 5, output_spill 4, legacy_notify 7,
mcp_runner 3, declarations/types/schema_loader 3; host
execution wiring stays with owning line), -P profile wiring
and approved-hosts decider/remote transport registered
residuals, platform_verified = false, plan-only 0.  Negative
interception probes expanded 879 to 895 (hook-compact/stop/
session-start/user-prompt/interrupt/session-end env
spellings, double-slash/dotdot/symlink spellings, writers,
node, loopback+egress network, read-only shell/python), all
895 blocked in this VM (proc-omitted variant);
environment-unavailable stays an explicit skip, never a pass.
ococ overlap registered only: ococ has no hook engine.  Build:
TMPDIR=~/workspace/.tmp-cache/ut21-sandbox dune build -j 2
--build-dir ~/workspace/.tmp-cache/ut21-sandbox-build selftest
exe green; selftest 1345 checks all pass (1307 + 37 new + 1
count), probes 895/895 blocked.  No push (integrator).

Unit-test twenty-second round (2026-12-27, sandbox line): machine
recount first -- hooks crate 93 absent by name after round 21.
New production codex_hook_runner_output_semantics.ml transcribes
the synchronous core of upstream engine/mcp_runner.rs (argument
template expansion with JSON-type preservation and missing-field
failure before the executor runs, plugin-trust gate, environment/
metadata resolution, dormant-repl cleanup rule, is_error mapping,
encrypted SessionStart context sync/size/cumulative bounds),
output_spill.rs (thread-scoped spiller, per-handler additional
-context limits with zero = unlimited, footer-budgeted preview,
spill-write failure falls back to truncation) with the
utils/string head/tail token truncation plan, and the
failure-policy engine surface (11 blocking events folded over the
round-20/21 parse_completed cores, opt-in onFailure:block only,
failure block suppresses a later allow/rewrite, interrupt only
relabels); new
codex_sandbox_unit_test_hook_runner_output_semantics.ml pins all
5 failure_policy tests, all 4 output_spill tests and all 3
mcp_runner tests by name (12), semantic 1:1, real-run: lion A
pure-semantic (MCP failure matrix 11 events x 3 policies x 8
outputs, managed rejection of unenforceable failure blocking,
template type preservation), B mockable IO (injected MCP
executor/trust verification, command exit/timeout/invalid-output
results really executed once per command under sh with a 1s
timeout and folded across the matrix, missing-shell start
failure, spill files really written and read back).  Negative
probes resident in-module: missing placeholder and trust
failure/timeout never reach the executor, MCP is_error never
becomes stdout, encrypted context async/empty/oversized/
cumulative-over-bound fails closed, spill write failure never
returns full text, encrypted payload and exact-limit text stay
inline, SessionEnd failure never blocks, successful hook under
block policy does not block, hook-trust three-state retained
(untrusted skipped visibly without executing, changed hash =
untrusted, trusted same-hash runs).  No pre-existing production
deviation found; the runner/output core was missing and added,
assertions untouched, first full run green after one type
annotation fix.  Remaining residual: sandboxing launch windows
tilde 1 blocked platform, windows-sandbox-rs 3 absent by name
blocked platform, hooks crate 81 absent by name registered
(engine/mod_tests 50, command_runner 16, schema 5, legacy_notify
7, declarations/types/schema_loader 3; host execution wiring
stays with owning line), -P profile wiring and approved-hosts
decider/remote transport registered residuals,
platform_verified = false, plan-only 0.  Negative interception
probes expanded 895 to 911 (hook-failure-policy/output-spill/
mcp-runner/placeholder/encrypted-context env spellings,
double-slash/dotdot/symlink spellings, writers, node,
loopback+egress network, read-only shell/python), all 911
blocked in this VM (proc-omitted variant); environment
-unavailable stays an explicit skip, never a pass.  ococ
overlap registered only: ococ has no hook engine.  Build:
TMPDIR=~/workspace/.tmp-cache/ut22-sandbox dune build -j 2
--build-dir ~/workspace/.tmp-cache/ut22-sandbox-build selftest
exe green; selftest 1368 checks all pass (1345 + 22 new + 1
count), probes 911/911 blocked.  No push (integrator).
