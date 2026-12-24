(* Completeness deepening round 31 (2026-12-25, tools
   line): body-level error-construction macros
   [bail!]/[anyhow!]/[ensure!] (391 occurrences over
   the 18 owning crates; see
   codex_body_error_macro_semantics for the census
   definition, the 64,250 primary-lens total and the
   shared semantic core).  This module bodies the
   remaining crates (core/tools, apply-patch, file-search, code-mode-host, git-utils, ext/goal) share: 54 occurrences
   (bail 23, anyhow 27, ensure 4, qualified 54, test-file 48, in 14 files)
   semantic 1:1, each occurrence a record of source,
   line, kind, path-qualified flag and invocation
   text verbatim with whitespace outside string
   literals collapsed, in source order; nested
   invocations are separate occurrences.  ococ
   overlap: none (OCaml has no Rust anyhow macro
   surface); registered only, no replacement. *)

open Codex_body_error_macro_semantics

let bodied_occurrences = 54

let all_occurrences : error_macro list = [
  { source = "core/src/tools/code_mode/execute_handler_tests.rs"; line = 139; kind = "bail"; qualified = true; text = "anyhow::bail!(\"unexpected catalog response: {response:?}\")" };
  { source = "core/src/tools/runtimes/mod_tests.rs"; line = 50; kind = "anyhow"; qualified = true; text = "anyhow::anyhow!(\"force reload is not supported in tests\")" };
  { source = "core/src/tools/runtimes/mod_tests.rs"; line = 1013; kind = "ensure"; qualified = true; text = "anyhow::ensure!(output.status.success(), \"nested shell failed: {output:?}\")" };
  { source = "core/src/tools/runtimes/mod_tests.rs"; line = 1799; kind = "anyhow"; qualified = true; text = "anyhow::anyhow!(\"PATH should be set\")" };
  { source = "apply-patch/src/lib.rs"; line = 448; kind = "bail"; qualified = true; text = "anyhow::bail!(\"No files were modified.\")" };
  { source = "file-search/src/lib.rs"; line = 195; kind = "bail"; qualified = true; text = "anyhow::bail!(\"at least one search directory is required\")" };
  { source = "code-mode-host/src/main.rs"; line = 106; kind = "anyhow"; qualified = true; text = "anyhow::anyhow!(\"failed to build code-mode host OTEL provider: {error}\")" };
  { source = "code-mode-host/src/transport.rs"; line = 39; kind = "bail"; qualified = true; text = "anyhow::bail!( \"unsupported --listen URL `{listen_url}`; expected `grpc://IP:PORT`, `grpc+stdio://`, `stdio`, or `stdio://`\" )" };
  { source = "code-mode-host/tests/grpc.rs"; line = 581; kind = "bail"; qualified = true; text = "anyhow::bail!(\"unexpected abandoned-cell outcome: {outcome:?}\")" };
  { source = "code-mode-host/tests/grpc.rs"; line = 641; kind = "bail"; qualified = true; text = "anyhow::bail!(\"unexpected execution outcome: {outcome:?}\")" };
  { source = "code-mode-host/tests/grpc.rs"; line = 651; kind = "anyhow"; qualified = true; text = "anyhow::anyhow!(\"dropping a started cell outside Tokio panicked\")" };
  { source = "code-mode-host/tests/grpc.rs"; line = 671; kind = "bail"; qualified = true; text = "anyhow::bail!(\"unexpected abandoned-cell outcome: {outcome:?}\")" };
  { source = "code-mode-host/tests/grpc.rs"; line = 1029; kind = "anyhow"; qualified = true; text = "anyhow::anyhow!(\"dropping a session outside Tokio panicked\")" };
  { source = "code-mode-host/tests/grpc.rs"; line = 1295; kind = "bail"; qualified = true; text = "anyhow::bail!(\"raw gRPC session did not start with an opening event\")" };
  { source = "code-mode-host/tests/grpc.rs"; line = 1331; kind = "bail"; qualified = true; text = "anyhow::bail!(\"unexpected session status after lease drop: {status}\")" };
  { source = "code-mode-host/tests/grpc.rs"; line = 1494; kind = "bail"; qualified = true; text = "anyhow::bail!(\"reconnected tool call did not complete\")" };
  { source = "code-mode-host/tests/grpc.rs"; line = 1511; kind = "bail"; qualified = true; text = "anyhow::bail!(\"concurrent reconnected cell did not complete\")" };
  { source = "code-mode-host/tests/grpc/admission_tests.rs"; line = 91; kind = "bail"; qualified = true; text = "anyhow::bail!(\"unexpected session open error: {error}\")" };
  { source = "code-mode-host/tests/grpc/admission_tests.rs"; line = 246; kind = "bail"; qualified = true; text = "anyhow::bail!(\"session did not finish\")" };
  { source = "code-mode-host/tests/grpc/admission_tests.rs"; line = 346; kind = "bail"; qualified = true; text = "anyhow::bail!(\"execution did not finish\")" };
  { source = "code-mode-host/tests/grpc/network_policy_tests.rs"; line = 28; kind = "bail"; qualified = true; text = "anyhow::bail!(\"restricted endpoint created a session\")" };
  { source = "code-mode-host/tests/grpc/process_metrics_tests.rs"; line = 224; kind = "ensure"; qualified = true; text = "anyhow::ensure!( shutdown_deadline.is_some(), \"metrics subprocess startup timed out\" )" };
  { source = "code-mode-host/tests/grpc/process_metrics_tests.rs"; line = 228; kind = "bail"; qualified = true; text = "anyhow::bail!(\"a stuck metrics collector blocked runtime shutdown\")" };
  { source = "code-mode-host/tests/grpc_timing.rs"; line = 54; kind = "bail"; qualified = true; text = "anyhow::bail!(\"expected session opening event\")" };
  { source = "code-mode-host/tests/grpc_timing.rs"; line = 81; kind = "bail"; qualified = true; text = "anyhow::bail!(\"expected execution admission\")" };
  { source = "code-mode-host/tests/grpc_timing.rs"; line = 97; kind = "bail"; qualified = true; text = "anyhow::bail!(\"expected execution outcome\")" };
  { source = "code-mode-host/tests/grpc_timing.rs"; line = 103; kind = "bail"; qualified = true; text = "anyhow::bail!(\"expected completed execution\")" };
  { source = "code-mode-host/tests/grpc_timing.rs"; line = 169; kind = "bail"; qualified = true; text = "anyhow::bail!(\"expected completed execution\")" };
  { source = "code-mode-host/tests/grpc_timing.rs"; line = 175; kind = "bail"; qualified = true; text = "anyhow::bail!(\"expected JS failure\")" };
  { source = "code-mode-host/tests/support/host.rs"; line = 45; kind = "bail"; qualified = true; text = "anyhow::bail!(\"unexpected code-mode host endpoint `{endpoint}`\")" };
  { source = "git-utils/src/baseline.rs"; line = 141; kind = "ensure"; qualified = true; text = "anyhow::ensure!( !control.join(\"HEAD\").try_exists()?, \"baseline control directory contains a repository\" )" };
  { source = "git-utils/src/baseline.rs"; line = 546; kind = "ensure"; qualified = true; text = "anyhow::ensure!( repo.find_header(entry.oid)?.size() <= MAX_BASELINE_FILE_BYTES, \"baseline blob exceeds the snapshot file limit\" )" };
  { source = "ext/goal/tests/goal_extension_backend.rs"; line = 94; kind = "anyhow"; qualified = true; text = "anyhow::anyhow!(\"seeded thread metadata should exist\")" };
  { source = "ext/goal/tests/goal_extension_backend.rs"; line = 329; kind = "anyhow"; qualified = true; text = "anyhow::anyhow!(\"goal should exist\")" };
  { source = "ext/goal/tests/goal_extension_backend.rs"; line = 371; kind = "anyhow"; qualified = true; text = "anyhow::anyhow!(\"goal should exist\")" };
  { source = "ext/goal/tests/goal_extension_backend.rs"; line = 434; kind = "anyhow"; qualified = true; text = "anyhow::anyhow!(\"goal should exist\")" };
  { source = "ext/goal/tests/goal_extension_backend.rs"; line = 506; kind = "anyhow"; qualified = true; text = "anyhow::anyhow!(\"goal should exist\")" };
  { source = "ext/goal/tests/goal_extension_backend.rs"; line = 547; kind = "anyhow"; qualified = true; text = "anyhow::anyhow!(\"goal should exist\")" };
  { source = "ext/goal/tests/goal_extension_backend.rs"; line = 623; kind = "anyhow"; qualified = true; text = "anyhow::anyhow!(\"replacement goal should exist\")" };
  { source = "ext/goal/tests/goal_extension_backend.rs"; line = 680; kind = "anyhow"; qualified = true; text = "anyhow::anyhow!(\"goal should exist\")" };
  { source = "ext/goal/tests/goal_extension_backend.rs"; line = 757; kind = "anyhow"; qualified = true; text = "anyhow::anyhow!(\"goal should exist\")" };
  { source = "ext/goal/tests/goal_extension_backend.rs"; line = 799; kind = "anyhow"; qualified = true; text = "anyhow::anyhow!(\"goal should exist\")" };
  { source = "ext/goal/tests/goal_extension_backend.rs"; line = 839; kind = "anyhow"; qualified = true; text = "anyhow::anyhow!(\"goal should exist\")" };
  { source = "ext/goal/tests/goal_extension_backend.rs"; line = 870; kind = "anyhow"; qualified = true; text = "anyhow::anyhow!(\"goal should exist\")" };
  { source = "ext/goal/tests/goal_extension_backend.rs"; line = 923; kind = "anyhow"; qualified = true; text = "anyhow::anyhow!(\"goal should exist\")" };
  { source = "ext/goal/tests/goal_extension_backend.rs"; line = 992; kind = "anyhow"; qualified = true; text = "anyhow::anyhow!(\"goal should exist\")" };
  { source = "ext/goal/tests/goal_extension_backend.rs"; line = 1046; kind = "anyhow"; qualified = true; text = "anyhow::anyhow!(\"goal should exist\")" };
  { source = "ext/goal/tests/goal_extension_backend.rs"; line = 1083; kind = "anyhow"; qualified = true; text = "anyhow::anyhow!(\"goal should exist\")" };
  { source = "ext/goal/tests/goal_extension_backend.rs"; line = 1169; kind = "anyhow"; qualified = true; text = "anyhow::anyhow!(\"goal should exist\")" };
  { source = "ext/goal/tests/goal_extension_backend.rs"; line = 1283; kind = "anyhow"; qualified = true; text = "anyhow::anyhow!(\"goal should exist\")" };
  { source = "ext/goal/tests/goal_extension_backend.rs"; line = 1385; kind = "anyhow"; qualified = true; text = "anyhow::anyhow!(\"goal should exist\")" };
  { source = "ext/goal/tests/goal_extension_backend.rs"; line = 1464; kind = "anyhow"; qualified = true; text = "anyhow::anyhow!(\"goal should exist\")" };
  { source = "ext/goal/tests/goal_extension_backend.rs"; line = 1516; kind = "anyhow"; qualified = true; text = "anyhow::anyhow!(\"goal should exist\")" };
  { source = "ext/goal/tests/goal_extension_backend.rs"; line = 1520; kind = "anyhow"; qualified = true; text = "anyhow::anyhow!(\"seeded thread metadata should exist\")" };
]
