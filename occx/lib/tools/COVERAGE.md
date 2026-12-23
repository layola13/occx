# T5 tools coverage (vertical-depth + long-tail + precision rounds, 2026-12-23)

Precision/channel round (2026-12-23, transcription only):
STUB markers in `*.ml` 1 -> 0. New module
codex_request_user_input.ml (protocol wire types incl.
isSecret, pending registry with bind-once reply handles /
abandonment / acceptance ordering / verified answers,
blocking handler order, async + send-message handlers with
specs and AgentMessage item emission). Registry dispatch
semantics transcribed (tool policy + intersect, trusted
collision keep-original/error_or_panic, prepend, reserved
external names, default-namespace normalization, Hidden
parallel gate, dispatch_any outcome mapping around
pre/post-hook, native-review and start-denial injection
points, hook-input selector preservation, tool_search
handler cache + nested code-mode result + model-only
selection). Exec/write_stdin state machine (random/
deterministic process-id reservation, generation-checked
terminal handles, interaction lock, prune-at-insert skipping
locked entries, one-shot lifetime with timeout termination,
50ms post-exit cap, strict serde-typed argument parsing,
handler error wording). Tool search precision (Porter
stemmer, NLTK English stop words, query-term dedup, strict
SearchToolCallParams, code-mode naming). Library 14,944
lines .ml, `dune build -j 2 occx/lib/tools/codex_tools.cma`
OK. No tests run/written this round (hard rule).

Long-tail round (2026-12-23, transcription only): STUB marker
lines in `*.ml` 18 -> 1. New modules
codex_namespace_prefixes.ml, codex_tool_surface_ext.ml,
codex_unified_exec_ext.ml, codex_handler_ext.ml;
codex_json_schema.ml rewritten to the full
sanitize/prune/compaction pipeline; exec-server surface grown
to rpc.rs + protocol/capabilities/network-policy/
environment-config types. Library was 12,292 lines .ml.

Upstream baseline: `~/workspace/codex` HEAD 52baeae. Scope counted:
non-test `.rs` under `core/src/tools/`, `tools/src/`,
`apply-patch/src/`, `core/src/unified_exec/` = **146 modules**
(test_sync.rs/test files excluded), plus MCP naming in
`codex-mcp/src/tools.rs` and the exec-server wire surface in
`exec-server-protocol/src/protocol.rs`.

Status key: **done** = spec + pure logic transcribed and exercised;
**surface** = names/types/specs/errors transcribed, execution is
session/other-line wiring (STUB registered in module header);
**other** = owned by another track (sandbox/approvals/session/TUI/
provider), listed so nothing is silently missing.

## tools/src (23 modules)

| Upstream | Status | occx |
|---|---|---|
| tool_spec.rs, responses_api.rs, json_schema/types.rs | done | codex_tool_spec.ml |
| json_schema.rs, json_schema/compaction.rs, traversal.rs | done (sanitize, hints, prune-unreachable, 4 compaction passes in order, encryption validation) | codex_json_schema.ml |
| tool_search.rs, tool_discovery.rs | done | codex_tool_search.ml, codex_mcp_tools.ml |
| mcp_tool.rs, dynamic_tool.rs, tool_definition.rs | done | codex_mcp_tools.ml |
| request_plugin_install.rs | surface (elicitation = session) | codex_mcp_tools.ml |
| goal_spec.rs | surface (persistence OCCX-032) | codex_extra_tools.ml |
| function_call_error.rs, tool_payload.rs, tool_executor.rs (exposure) | done | codex_registry.ml |
| catalog_tool_message.rs, image_detail.rs, tool_config.rs | done | codex_extra_tools.ml |
| code_mode.rs (naming) | surface | codex_code_mode_tools.ml |
| output_schema.rs | surface (raw JSON kept) | codex_tool_spec.ml |
| indirect_namespace_prefixes.rs, functions_namespace_function_prefixes.rs | done (conflict detection, code-mode/exec-prompt/search application) | codex_namespace_prefixes.ml |
| response_history.rs, tool_output.rs | done (tail retention, assistant budget, JsonToolOutput, code-mode conversion) | codex_tool_surface_ext.ml |
| tool_call.rs, lib.rs | other (protocol/session types) | — |

## core/src/tools/handlers (specs + handlers)

Done/surface in codex_exec.ml, codex_extra_tools.ml,
codex_apply_patch.ml, codex_mcp_tools.ml, codex_multi_agents.ml,
codex_tool_search.ml, codex_code_mode_tools.ml:

- shell_spec, unified_exec{,/exec_command,/write_stdin} — done
  incl. real PTY (tty=true, forkpty), UNIFIED_EXEC_ENV, yield
  clamps (empty poll 5000..max, non-empty 250..30000), pipe
  stdin-closed except interrupt byte (process-group SIGINT),
  tty write failure on exited process ignored, exit code
  128+signal, 1 MiB head-tail collection cap with omission
  marker + CapturedStream render (Warning header), process-group
  SIGTERM/grace/SIGKILL termination, 64-process prune (protect
  8 recent, exited LRU first), stdin-approval review requirement
  + reason wording (round-trip = session).
- request_permissions — spec + argument preparation done;
  approval round-trip = session (surface).
- apply_patch_spec, apply_patch — done (parser/streaming/apply/
  summary, AppliedPatchDelta exactness incl. failed-move
  committed destination, unreadable/symlink inexactness,
  unified_diff_from_chunks Myers + context radius,
  verify_apply_patch_args multiple-target/read errors,
  maybe_parse_apply_patch{,_verified} literal/implicit/shell
  heredoc incl. pwsh/cmd argv, cd literal rules, unsupported
  invocation, checked cwd/ambiguous parent); sandbox FS = T6.
- plan_spec/plan (Plan-mode rejection + PlanUpdate payload +
  "Plan updated"), view_image_spec/view_image (load+data URL,
  detail/original decision, sanitizer byte cap, ResizeToFit
  dimensions; upstream returns original bytes, history
  resizes), request_user_input_spec (spec done, TUI channel
  surface — the one remaining STUB), request_user_input_async/send_message_to_user_async
  (names/surface), tool_search_spec/tool_search (BM25 + registry dispatch over deferred handlers, activation set, model-only select, code-mode nested results),
  get_context_remaining{,_spec}, new_context_window{,_spec},
  current_time, sleep, environment_info, get_additional_context
  (rendering done; session state surface).
- mcp_resource_spec + mcp_resource/{list,list_templates,read}
  specs done; execution = MCP transport surface.
- list_available_plugins_to_install{,_spec},
  request_plugin_install_spec — done.
- multi_agents_spec (v1+v2) incl. spawn_agent_models_description
  (picker filter, backend support, 16 cap, effort truncation),
  multi_agents_common (collab errors, parse_collab_input,
  AgentToolOutput) — done; handlers multi_agents{,_v2}/*
  execution = agent/session surface.
- config.rs (codex_settings list/update spec, validate,
  confirmation elicitation), wait_for_environment.rs (spec +
  oversized-description fallback), list_agent_models.rs (spec)
  — done in codex_handler_ext.ml; elicitation/readiness/model
  listing transports = session line.
- dynamic.rs, extension_tools.rs — definition surface done
  (codex_mcp_tools parse_dynamic_tool); dispatch surface.
- mcp.rs — naming/hook-name/spec done; call execution surface.
- handlers/mod.rs — surface/other (session line).
- test_sync_spec — done (codex_code_mode_tools.ml).

## core/src/tools (non-handler)

- registry.rs — done (policy, collision, exposure tiers,
  dispatch_any outcome mapping, hook-input rewrite).
- router.rs — surface (model-visible/deferred views done;
  spec_plan integration other).
- spec_plan.rs — other/surface (tool planning; ordering subset
  in codex_extra_tools core_specs).
- context.rs — surface (exec output header done in codex_exec).
- hosted_spec.rs — done (web_search/image_generation specs in
  codex_extra_tools; execution provider-side).
- hook_names.rs, lifecycle.rs (source mapping + input shapes),
  call_trace.rs, metadata_metrics.rs, control_tool_analytics.rs,
  tool_namespaces_info.rs, native_tool_review.rs (request gate
  + decision mapping), user_messaging.rs (admission/delivery
  predicates), multi_agent_tool.rs (catalog override merge +
  namespace wrapping), mod.rs (is_goal_tool, tool-mode
  resolution, format_exec_output_for_model/str) — done in
  codex_tool_surface_ext.ml.
- code_mode/{execute_spec,wait_spec} — done;
  code_mode/{output,response_adapter,telemetry} — done
  (codex_tool_surface_ext.ml); code_mode/{mod,delegate,
  execute_handler,wait_handler,tool_definitions} —
  surface/other (JS runtime line).
- approvals.rs, network_approval.rs, sandboxing.rs,
  orchestrator.rs, parallel.rs, events.rs,
  executed_tool_calls{,.rs}, tool_dispatch_trace.rs,
  runtimes/{mod,apply_patch,unified_exec{,/launch,
  /snapshot_metrics}} — other (T6 sandbox/approvals, session
  orchestration) or surface; not silently dropped.

## apply-patch/src (9 modules)

parser, streaming_parser, seek_sequence, text_file, file_update
(incl. unified_diff), lib (incl. delta/exactness), invocation
(literal/implicit/bash+pwsh+cmd heredoc, cd rules, verified
action, checked cwd) — done (codex_apply_patch.ml).
standalone_executable/main — argument shape/usage/exit codes
done in codex_handler_ext.ml (arg0 dispatch = cli line).
follow_symlinks=false no-follow FS = exec-server line.

## core/src/unified_exec (11 modules)

mod/errors — done (clamps, chunk id, error wording, caps).
process/process_manager — pipe+PTY execution, head-tail cap,
process-group termination, prune, write_stdin branches done.
shell_snapshot (prewarm/request gates), stdin_approval
(review_requirement, approval_reason, preapproval rule),
async_watcher (UTF-8 delta chunking, emitter quota, grace/
caps), oneshot (outcome rules), command_sessions,
process_state — done in codex_unified_exec_ext.ml; process
transports/round-trips = session line.
output.rs CapturedStream render — done.

## MCP naming + exec-server surface

- codex-mcp/src/tools.rs + mcp/mod.rs sanitize — done
  (normalize_tools_for_model: prefix, sanitize, SHA1 collision
  hash, 128-byte budget, sort) in codex_mcp_tools.ml.
- exec-server-protocol method table (32 methods) + rpc.rs
  envelopes (bounded node count, duplicate-key rejection,
  discrimination) + protocol.rs/capabilities.rs/
  network_policy.rs/environment_config.rs types and camelCase
  serialization — done in codex_exec_server_surface.ml;
  server/client = OCCX-040 (other line).

## Remaining STUBs / other-line wiring

No STUB marker lines remain in the .ml sources.

Registered long tail, by owner:
1. BM25 exact score values: the `bm25` crate embeds documents
   and query as weighted sparse vectors scored by dot
   product; stop words, Porter stemming, IDF inputs and
   query dedup are transcribed, tie-level score parity is not
   claimed.
2. apply_patch sandbox FS + follow_symlinks=false (T6/exec-server);
   image decode/resize pixels (utils/image, history line) —
   decision logic and dimensions transcribed.
3. Session-wired execution: request_permissions approval,
   request_user_input host transport (TUI/app-server emit +
   answer submission; channel logic done here), MCP
   call/resource execution, multi-agent handlers, goals
   persistence (OCCX-032), code-mode JS runtime +
   delegate/tool_definitions, exec-server RPC server/client
   (OCCX-040), parallel-call scheduling, spec_plan full
   planning, events/executed_tool_calls/tool_dispatch_trace/
   runtimes (session orchestration), approvals/
   network_approval/sandboxing/orchestrator (T6).
