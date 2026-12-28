(* Completeness deepening round 32 (2026-12-25, tools
   line): body-level panic macros [panic!]/
   [unreachable!] (509 occurrences over the 18 owning
   crates; see codex_body_panic_macro_semantics for
   the census definition, the 64,250 primary-lens
   total and the shared semantic core).  This module
   bodies the remaining crates (tools, exec-server-
   protocol, code-mode, code-mode-runtime, code-mode-
   host, execpolicy, ext/goal, git-utils, apply-patch,
   file-search) share: 138 occurrences (panic 124,
   unreachable 14, test-file 107, in 41 files)
   semantic 1:1, each occurrence a record of source,
   line, kind and invocation text verbatim with
   whitespace outside string literals collapsed, in
   source order; nested invocations are separate
   occurrences.  ococ overlap: none (OCaml has no
   Rust panic macro surface); registered only, no
   replacement. *)

open Codex_body_panic_macro_semantics

let bodied_occurrences = 138

let all_occurrences : panic_macro list = [
  { source = "apply-patch/src/file_update_tests.rs"; line = 37; kind = "panic"; text = "panic!(\"Expected a single UpdateFile hunk\")" };
  { source = "apply-patch/src/file_update_tests.rs"; line = 84; kind = "panic"; text = "panic!(\"Expected a single UpdateFile hunk\")" };
  { source = "apply-patch/src/file_update_tests.rs"; line = 130; kind = "panic"; text = "panic!(\"Expected a single UpdateFile hunk\")" };
  { source = "apply-patch/src/file_update_tests.rs"; line = 174; kind = "panic"; text = "panic!(\"Expected a single UpdateFile hunk\")" };
  { source = "apply-patch/src/file_update_tests.rs"; line = 225; kind = "panic"; text = "panic!(\"Expected a single UpdateFile hunk\")" };
  { source = "apply-patch/src/invocation.rs"; line = 563; kind = "panic"; text = "panic!(\"expected MaybeApplyPatch::Body got {result:?}\")" };
  { source = "apply-patch/src/invocation.rs"; line = 656; kind = "panic"; text = "panic!(\"expected MaybeApplyPatch::Body got {result:?}\")" };
  { source = "apply-patch/src/invocation.rs"; line = 684; kind = "panic"; text = "panic!(\"expected MaybeApplyPatch::Body got {result:?}\")" };
  { source = "apply-patch/src/invocation.rs"; line = 727; kind = "panic"; text = "panic!(\"expected MaybeApplyPatch::Body got {result:?}\")" };
  { source = "apply-patch/src/invocation.rs"; line = 933; kind = "panic"; text = "panic!(\"expected verified body, got {other:?}\")" };
  { source = "apply-patch/src/invocation.rs"; line = 955; kind = "panic"; text = "panic!(\"expected update change, got {other:?}\")" };
  { source = "code-mode-host/src/grpc/capacity_tests.rs"; line = 38; kind = "panic"; text = "panic!(\"expected session opening\")" };
  { source = "code-mode-host/src/grpc/capacity_tests.rs"; line = 75; kind = "panic"; text = "panic!(\"zero callback capacity must be rejected\")" };
  { source = "code-mode-host/src/grpc/robustness_tests.rs"; line = 35; kind = "panic"; text = "panic!(\"expected an oversized gRPC field to be rejected\")" };
  { source = "code-mode-host/src/grpc/service_tests.rs"; line = 93; kind = "panic"; text = "panic!(\"expected the first session event to open its lease\")" };
  { source = "code-mode-host/src/grpc/service_tests.rs"; line = 146; kind = "panic"; text = "panic!(\"expected execution admission before its outcome\")" };
  { source = "code-mode-host/src/grpc/service_tests.rs"; line = 158; kind = "panic"; text = "panic!(\"expected one text item, got {items:?}\")" };
  { source = "code-mode-host/src/grpc/service_tests.rs"; line = 203; kind = "panic"; text = "panic!(\"expected cell outcome\")" };
  { source = "code-mode-host/src/grpc/service_tests.rs"; line = 206; kind = "panic"; text = "panic!(\"expected cell completion\")" };
  { source = "code-mode-host/src/grpc/service_tests.rs"; line = 229; kind = "panic"; text = "panic!(\"expected execution outcome\")" };
  { source = "code-mode-host/src/grpc/service_tests.rs"; line = 262; kind = "panic"; text = "panic!(\"expected live-cell wait outcome\")" };
  { source = "code-mode-host/src/grpc/service_tests.rs"; line = 548; kind = "panic"; text = "panic!(\"expected pending notification\")" };
  { source = "code-mode-host/src/grpc/service_tests.rs"; line = 608; kind = "panic"; text = "panic!(\"expected execution outcome\")" };
  { source = "code-mode-host/src/grpc/service_tests.rs"; line = 650; kind = "panic"; text = "panic!(\"expected execution outcome\")" };
  { source = "code-mode-host/src/grpc/service_tests.rs"; line = 692; kind = "panic"; text = "panic!(\"expected final observation from the live cell\")" };
  { source = "code-mode-host/src/grpc/service_tests.rs"; line = 699; kind = "panic"; text = "panic!( \"expected completed failure with a diagnostic, got {:?}\", last.outcome )" };
  { source = "code-mode-host/src/grpc/service_tests.rs"; line = 732; kind = "panic"; text = "panic!(\"unknown truncation mode should be rejected\")" };
  { source = "code-mode-host/tests/capacity.rs"; line = 111; kind = "panic"; text = "panic!(\"admit cell {index}: {error}\")" };
  { source = "code-mode-host/tests/capacity.rs"; line = 176; kind = "panic"; text = "panic!(\"expected completed cell: {result:?}\")" };
  { source = "code-mode-host/tests/grpc.rs"; line = 82; kind = "panic"; text = "panic!(\"synchronous tool delegate panic\")" };
  { source = "code-mode-host/tests/grpc.rs"; line = 92; kind = "panic"; text = "panic!(\"synchronous notification delegate panic\")" };
  { source = "code-mode-host/tests/grpc.rs"; line = 286; kind = "panic"; text = "panic!(\"unexpected response {response:?}\")" };
  { source = "code-mode-host/tests/grpc.rs"; line = 1677; kind = "panic"; text = "panic!(\"catalog execution failed: {actual:?}\")" };
  { source = "code-mode-host/tests/grpc.rs"; line = 1680; kind = "panic"; text = "panic!(\"unexpected catalog output: {content_items:?}\")" };
  { source = "code-mode-host/tests/grpc/admission_tests.rs"; line = 205; kind = "panic"; text = "panic!(\"unexpected routing token\")" };
  { source = "code-mode-host/tests/grpc/session_recovery_tests.rs"; line = 364; kind = "panic"; text = "panic!(\"expected a script failure\")" };
  { source = "code-mode-host/tests/settled.rs"; line = 100; kind = "panic"; text = "panic!(\"cell completed before the slow tool was released: {response:?}\")" };
  { source = "code-mode-host/tests/settled.rs"; line = 104; kind = "panic"; text = "panic!(\"unexpected output: {item:?}\")" };
  { source = "code-mode-host/tests/settled.rs"; line = 123; kind = "panic"; text = "panic!(\"cell disappeared while the slow tool was pending\")" };
  { source = "code-mode-host/tests/stdio.rs"; line = 953; kind = "panic"; text = "panic!(\"expected completed error within the gRPC message limit\")" };
  { source = "code-mode-runtime/src/cell_actor/callbacks_tests.rs"; line = 29; kind = "panic"; text = "panic!(\"tool callback panic probe\")" };
  { source = "code-mode-runtime/src/cell_actor/callbacks_tests.rs"; line = 38; kind = "panic"; text = "panic!(\"notification callback panic probe\")" };
  { source = "code-mode-runtime/src/cell_actor/callbacks_tests.rs"; line = 47; kind = "panic"; text = "panic!(\"unexpected completion commit\")" };
  { source = "code-mode-runtime/src/cell_actor/callbacks_tests.rs"; line = 86; kind = "panic"; text = "panic!(\"expected a tool error command\")" };
  { source = "code-mode-runtime/src/cell_actor/callbacks_tests.rs"; line = 120; kind = "panic"; text = "panic!(\"callback wrapper panic probe\")" };
  { source = "code-mode-runtime/src/cell_actor/mod.rs"; line = 496; kind = "panic"; text = "panic!(\"cell event delivery returned an actor error: {error:?}\")" };
  { source = "code-mode-runtime/src/cell_actor/mod.rs"; line = 507; kind = "unreachable"; text = "unreachable!(\"yield delivery returned a different event\")" };
  { source = "code-mode-runtime/src/cell_actor/mod.rs"; line = 530; kind = "unreachable"; text = "unreachable!(\"pending delivery returned a different event\")" };
  { source = "code-mode-runtime/src/cell_actor/tests.rs"; line = 191; kind = "panic"; text = "panic!(\"server runtime must use a bounded sender\")" };
  { source = "code-mode-runtime/src/cell_actor/tests.rs"; line = 665; kind = "panic"; text = "panic!(\"terminated cell must not construct completion output\")" };
  { source = "code-mode-runtime/src/cell_actor/tests.rs"; line = 745; kind = "panic"; text = "panic!(\"expected a yield\")" };
  { source = "code-mode-runtime/src/cell_actor/tests.rs"; line = 757; kind = "panic"; text = "panic!(\"expected image, omission notice, and subsequent text\")" };
  { source = "code-mode-runtime/src/output/output_collection.rs"; line = 132; kind = "unreachable"; text = "unreachable!(\"a split suffix follows its text prefix\")" };
  { source = "code-mode-runtime/src/output/output_collection.rs"; line = 304; kind = "unreachable"; text = "unreachable!(\"eviction requires a nonempty tail\")" };
  { source = "code-mode-runtime/src/output/output_collection.rs"; line = 319; kind = "unreachable"; text = "unreachable!(\"borrowed bytes require a prefix item\")" };
  { source = "code-mode-runtime/src/output/output_collection.rs"; line = 457; kind = "unreachable"; text = "unreachable!(\"an oversized error must enter head/tail retention\")" };
  { source = "code-mode-runtime/src/output/output_collection.rs"; line = 460; kind = "unreachable"; text = "unreachable!(\"the tail retains the end of the oversized error\")" };
  { source = "code-mode-runtime/src/output/output_collection_tests.rs"; line = 60; kind = "panic"; text = "panic!(\"expected one item-limit gap\")" };
  { source = "code-mode-runtime/src/output/output_collection_tests.rs"; line = 110; kind = "panic"; text = "panic!(\"expected truncated output\")" };
  { source = "code-mode-runtime/src/output/output_collection_tests.rs"; line = 113; kind = "panic"; text = "panic!(\"expected a partial suffix\")" };
  { source = "code-mode-runtime/src/output/output_collection_tests.rs"; line = 125; kind = "panic"; text = "panic!(\"expected one split\")" };
  { source = "code-mode-runtime/src/output/output_collection_tests.rs"; line = 152; kind = "panic"; text = "panic!(\"expected one middle gap\")" };
  { source = "code-mode-runtime/src/output/output_collection_tests.rs"; line = 171; kind = "panic"; text = "panic!(\"expected one rejected image\")" };
  { source = "code-mode-runtime/src/output/output_collection_tests.rs"; line = 215; kind = "panic"; text = "panic!(\"expected one omitted byte\")" };
  { source = "code-mode-runtime/src/output/output_collection_tests.rs"; line = 249; kind = "panic"; text = "panic!(\"expected the original image\")" };
  { source = "code-mode-runtime/src/output/output_collection_tests.rs"; line = 292; kind = "panic"; text = "panic!(\"expected gaps around the image\")" };
  { source = "code-mode-runtime/src/output/output_render.rs"; line = 91; kind = "unreachable"; text = "unreachable!(\"output truncation never adds images\")" };
  { source = "code-mode-runtime/src/output/output_render.rs"; line = 98; kind = "unreachable"; text = "unreachable!(\"output truncation must not introduce new content types\")" };
  { source = "code-mode-runtime/src/output/output_render.rs"; line = 164; kind = "unreachable"; text = "unreachable!(\"only text has an inner byte position\")" };
  { source = "code-mode-runtime/src/output/output_render_tests.rs"; line = 177; kind = "panic"; text = "panic!(\"expected a split\")" };
  { source = "code-mode-runtime/src/output/output_render_tests.rs"; line = 272; kind = "panic"; text = "panic!( \"expected three notices around split text, neighbor={neighbor:?}, budget={budget}\" )" };
  { source = "code-mode-runtime/src/runtime/event_channel_tests.rs"; line = 14; kind = "panic"; text = "panic!(\"expected bounded sender\")" };
  { source = "code-mode-runtime/src/runtime/event_channel_tests.rs"; line = 49; kind = "panic"; text = "panic!(\"expected raw content\")" };
  { source = "code-mode-runtime/src/runtime/event_channel_tests.rs"; line = 90; kind = "panic"; text = "panic!(\"expected bounded sender\")" };
  { source = "code-mode-runtime/src/runtime/mod.rs"; line = 386; kind = "panic"; text = "panic!(\"runtime thread panic probe\")" };
  { source = "code-mode-runtime/src/runtime/mod.rs"; line = 401; kind = "panic"; text = "panic!(\"runtime thread panic probe\")" };
  { source = "code-mode-runtime/src/runtime/mod.rs"; line = 458; kind = "panic"; text = "panic!(\"expected runtime result after termination\")" };
  { source = "code-mode-runtime/src/runtime/mod.rs"; line = 522; kind = "panic"; text = "panic!(\"expected resumed runtime output\")" };
  { source = "code-mode-runtime/src/runtime/mod.rs"; line = 564; kind = "panic"; text = "panic!(\"runtime closed before the timer was pending\")" };
  { source = "code-mode-runtime/src/service_audio_tests.rs"; line = 210; kind = "panic"; text = "panic!(\"expected completed cell\")" };
  { source = "code-mode-runtime/src/service_contract_tests.rs"; line = 412; kind = "panic"; text = "panic!(\"expected stored-value probe to complete\")" };
  { source = "code-mode-runtime/src/service_output_collection_tests.rs"; line = 71; kind = "panic"; text = "panic!(\"expected completed cell\")" };
  { source = "code-mode-runtime/src/service_output_collection_tests.rs"; line = 110; kind = "panic"; text = "panic!(\"expected yielded cell\")" };
  { source = "code-mode-runtime/src/service_output_collection_tests.rs"; line = 146; kind = "panic"; text = "panic!(\"expected completed cell\")" };
  { source = "code-mode-runtime/src/service_output_collection_tests.rs"; line = 173; kind = "panic"; text = "panic!(\"expected completed cell\")" };
  { source = "code-mode-runtime/src/service_output_collection_tests.rs"; line = 214; kind = "panic"; text = "panic!(\"expected yielded cell\")" };
  { source = "code-mode-runtime/src/service_output_collection_tests.rs"; line = 247; kind = "panic"; text = "panic!(\"expected failed cell\")" };
  { source = "code-mode-runtime/src/service_output_collection_tests.rs"; line = 298; kind = "panic"; text = "panic!(\"expected yield before error\")" };
  { source = "code-mode-runtime/src/service_output_collection_tests.rs"; line = 316; kind = "panic"; text = "panic!(\"expected completed cell\")" };
  { source = "code-mode-runtime/src/service_tests.rs"; line = 734; kind = "panic"; text = "panic!(\"exit did not stop {label}\")" };
  { source = "code-mode-runtime/src/service_tests.rs"; line = 1055; kind = "panic"; text = "panic!(\"unexpected response: {response:?}\")" };
  { source = "code-mode-runtime/src/service_tests.rs"; line = 1454; kind = "panic"; text = "panic!(\"catalog lookup failed: {response:?}\")" };
  { source = "code-mode-runtime/src/service_tests.rs"; line = 1507; kind = "panic"; text = "panic!(\"catalog lookup failed: {response:?}\")" };
  { source = "code-mode-runtime/src/service_tests.rs"; line = 1539; kind = "panic"; text = "panic!(\"global scope inspection failed unexpectedly: {response:?}\")" };
  { source = "code-mode-runtime/src/service_tests.rs"; line = 1542; kind = "panic"; text = "panic!(\"global scope inspection returned unexpected output: {content_items:?}\")" };
  { source = "code-mode-runtime/src/service_tests.rs"; line = 1873; kind = "panic"; text = "panic!(\"serialization unexpectedly succeeded: {response:?}\")" };
  { source = "code-mode-runtime/src/session_runtime/tests.rs"; line = 64; kind = "panic"; text = "panic!(\"cell close panic probe\")" };
  { source = "code-mode-runtime/src/session_runtime/tests.rs"; line = 115; kind = "panic"; text = "panic!(\"terminated cell must not construct completion output\")" };
  { source = "code-mode-runtime/src/session_runtime/tests.rs"; line = 218; kind = "panic"; text = "panic!(\"execution completed before the registry lock was released\")" };
  { source = "code-mode-runtime/src/session_runtime/tests.rs"; line = 220; kind = "panic"; text = "panic!(\"execution failed before the registry lock was released: {error}\")" };
  { source = "code-mode-runtime/src/session_runtime/tests.rs"; line = 229; kind = "panic"; text = "panic!(\"shutdown completed before acquiring the registry lock\")" };
  { source = "code-mode-runtime/src/session_runtime/tests.rs"; line = 231; kind = "panic"; text = "panic!(\"shutdown failed before acquiring the registry lock: {error}\")" };
  { source = "code-mode-runtime/tests/settled.rs"; line = 43; kind = "panic"; text = "panic!(\"unexpected cell response: {response:?}\")" };
  { source = "code-mode-runtime/tests/settled.rs"; line = 49; kind = "panic"; text = "panic!(\"unexpected output: {item:?}\")" };
  { source = "code-mode-runtime/tests/settled.rs"; line = 243; kind = "panic"; text = "panic!(\"expected pending helper: {response:?}\")" };
  { source = "code-mode/src/grpc_session/callbacks_tests.rs"; line = 56; kind = "panic"; text = "panic!(\"heartbeat must not send an RPC\")" };
  { source = "code-mode/src/grpc_session/completion_tests.rs"; line = 34; kind = "panic"; text = "panic!(\"expected a failed tool completion\")" };
  { source = "code-mode/src/grpc_session/deadline_tests.rs"; line = 84; kind = "panic"; text = "panic!(\"expected the original gRPC status\")" };
  { source = "code-mode/src/grpc_session/state_tests.rs"; line = 84; kind = "panic"; text = "panic!(\"callback should be admitted before the execute response\")" };
  { source = "code-mode/src/grpc_session/state_tests.rs"; line = 91; kind = "panic"; text = "panic!(\"notification should be admitted before the execute response\")" };
  { source = "code-mode/src/grpc_session/state_tests.rs"; line = 111; kind = "panic"; text = "panic!(\"first callback was not admitted\")" };
  { source = "code-mode/src/grpc_session/state_tests.rs"; line = 117; kind = "panic"; text = "panic!(\"notification was not admitted\")" };
  { source = "code-mode/src/grpc_session/state_tests.rs"; line = 271; kind = "panic"; text = "panic!(\"invocation was not admitted\")" };
  { source = "code-mode/src/grpc_session/state_tests.rs"; line = 316; kind = "panic"; text = "panic!(\"invocation was not admitted\")" };
  { source = "code-mode/src/grpc_session/state_tests.rs"; line = 536; kind = "panic"; text = "panic!(\"notification was not admitted\")" };
  { source = "code-mode/src/grpc_session/state_tests.rs"; line = 558; kind = "panic"; text = "panic!(\"invocation was not admitted\")" };
  { source = "code-mode/src/grpc_session/state_tests.rs"; line = 564; kind = "panic"; text = "panic!(\"notification was not admitted\")" };
  { source = "exec-server-protocol/src/protocol.rs"; line = 2092; kind = "panic"; text = "panic!(\"no sandbox to resolve\")" };
  { source = "execpolicy/tests/basic.rs"; line = 80; kind = "panic"; text = "panic!(\"unexpected rule type in RuleRef: {rule:?}\")" };
  { source = "execpolicy/tests/basic.rs"; line = 292; kind = "panic"; text = "panic!(\"expected InvalidPattern(..), got {other:?}\")" };
  { source = "ext/goal/src/steering.rs"; line = 45; kind = "panic"; text = "panic!(\"embedded template {template_name} is invalid: {err}\")" };
  { source = "ext/goal/src/steering.rs"; line = 102; kind = "panic"; text = "panic!(\"embedded goals/continuation.md template failed to render: {err}\")" };
  { source = "ext/goal/src/steering.rs"; line = 123; kind = "panic"; text = "panic!(\"embedded goals/budget_limit.md template failed to render: {err}\")" };
  { source = "ext/goal/src/steering.rs"; line = 146; kind = "panic"; text = "panic!(\"embedded goals/objective_updated.md template failed to render: {err}\")" };
  { source = "ext/goal/src/tool.rs"; line = 294; kind = "unreachable"; text = "unreachable!(\"status validated above\")" };
  { source = "ext/goal/tests/goal_extension_backend.rs"; line = 124; kind = "panic"; text = "panic!(\"goal budget above the configured maximum should fail\")" };
  { source = "ext/goal/tests/goal_extension_backend.rs"; line = 177; kind = "panic"; text = "panic!(\"ephemeral goal execution should fail\")" };
  { source = "ext/goal/tests/goal_extension_backend.rs"; line = 227; kind = "panic"; text = "panic!(\"duplicate create should fail\")" };
  { source = "ext/goal/tests/goal_extension_backend.rs"; line = 1232; kind = "panic"; text = "panic!(\"agent must not set {status}\")" };
  { source = "ext/goal/tests/goal_extension_backend.rs"; line = 2053; kind = "panic"; text = "panic!(\"goal extension tests do not emit warnings\")" };
  { source = "ext/goal/tests/steering.rs"; line = 48; kind = "panic"; text = "panic!(\"expected goal continuation message\")" };
  { source = "ext/goal/tests/steering.rs"; line = 51; kind = "panic"; text = "panic!(\"expected goal continuation text\")" };
  { source = "file-search/src/lib_tests.rs"; line = 117; kind = "panic"; text = "panic!(\"expected one match for {query}\")" };
  { source = "git-utils/src/apply.rs"; line = 596; kind = "panic"; text = "panic!(\"invalid regex: {e}\")" };
  { source = "git-utils/src/git_process_tests.rs"; line = 138; kind = "panic"; text = "panic!(\"Git wrapper child process {child_pid} survived timeout cleanup\")" };
  { source = "tools/src/indirect_namespace_prefixes_tests.rs"; line = 130; kind = "unreachable"; text = "unreachable!()" };
  { source = "tools/src/tool_search.rs"; line = 30; kind = "unreachable"; text = "unreachable!(\"search entries contain only loadable tools\")" };
  { source = "tools/src/tool_search.rs"; line = 44; kind = "unreachable"; text = "unreachable!(\"search entries contain only loadable tools\")" };
]
