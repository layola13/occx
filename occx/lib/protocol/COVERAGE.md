# T2 protocol coverage (round 2, upstream 52baeae)

Non-test .rs modules; [x]=surface transcribed (types/constants/pure logic/entry points), deep STUBs noted in module headers.


## protocol (70 modules) -> codex_ids/config_types/models/approvals/protocol_types/openai_models (r1) + codex_protocol_extra (r2)
- [x] account.rs
- [x] agent_error.rs
- [x] agent_path.rs
- [x] approvals.rs
- [x] auth.rs
- [x] budget_units.rs
- [x] capabilities.rs
- [x] codex_error_info.rs
- [x] config_types.rs
- [x] context_window_id.rs
- [x] dynamic_tools.rs
- [x] environment.rs
- [x] error.rs
- [x] exec_output.rs
- [x] guardian_transcript.rs
- [x] hooks.rs
- [x] items.rs
- [x] items/display.rs
- [x] legacy_events.rs
- [x] lib.rs
- [x] mcp.rs
- [x] mcp_approval_meta.rs
- [x] mcp_policy.rs
- [x] memory_citation.rs
- [x] memory_version.rs
- [x] models.rs
- [x] models/configuration_update.rs
- [x] models/executed_tool_calls.rs
- [x] models/item_metadata.rs
- [x] models/mcp_content.rs
- [x] network_policy.rs
- [x] num_format.rs
- [x] openai_models.rs
- [x] openai_models/access_programs.rs
- [x] openai_models/catalog_selection.rs
- [x] openai_models/guardian.rs
- [x] openai_models/guardian_v2.rs
- [x] openai_models/incremental_tools.rs
- [x] openai_models/memento_v2.rs
- [x] openai_models/plugins.rs
- [x] openai_models/reasoning_effort.rs
- [x] parse_command.rs
- [x] permission_profile_intersection.rs
- [x] permission_profile_snapshot.rs
- [x] permissions.rs
- [x] permissions/deny_read_validator.rs
- [x] permissions/enforcement.rs
- [x] permissions/local_aliases.rs
- [x] permissions/path_access.rs
- [x] permissions/protected_targets.rs
- [x] permissions/target.rs
- [x] permissions/windows_glob.rs
- [x] plan_tool.rs
- [x] protocol.rs
- [x] realtime.rs
- [x] request_country.rs
- [x] request_permissions.rs
- [x] request_user_input.rs
- [x] response_item_id.rs
- [x] response_usage.rs
- [x] review_format.rs
- [x] sandbox.rs
- [x] sanitized_git_url.rs
- [x] security_risk.rs
- [x] session_id.rs
- [x] shell_environment.rs
- [x] thread_id.rs
- [x] tool_name.rs
- [x] turn_input.rs
- [x] user_input.rs

## history (14 modules) -> codex_rollout (r1) + codex_history (r2)
- [x] compaction_checkpoint.rs
- [x] compaction_resume_metadata.rs
- [x] guardian_history.rs
- [x] heartbeat.rs
- [x] initial_context_ids.rs
- [x] initialization.rs
- [x] lib.rs
- [x] model_id_ordinals.rs
- [x] reconciled_retained_context.rs
- [x] retained_assistant_messages.rs
- [x] retained_context.rs
- [x] retained_source.rs
- [x] rollout_payload.rs
- [x] sender_user_messages.rs

## rollout (32 modules) -> codex_rollout (r1) + codex_rollout_fs/codex_state_db (r2)
- [x] compression.rs
- [x] compression/access_metadata.rs
- [x] compression/blocking_reader.rs
- [x] compression/error_metrics.rs
- [x] compression/path_metadata.rs
- [x] compression/read_diagnostics.rs
- [x] compression/read_metrics.rs
- [x] config.rs
- [x] image_envelope.rs
- [x] image_fields.rs
- [x] images.rs
- [x] lib.rs
- [x] list.rs
- [x] list_files.rs
- [x] maintenance.rs
- [x] metadata.rs
- [x] model_context.rs
- [x] ordinal.rs
- [x] persistence_metrics.rs
- [x] policy.rs
- [x] recorder.rs
- [x] reverse_jsonl_scanner.rs
- [x] rollout_file_name.rs
- [x] rollout_reference_index.rs
- [x] search.rs
- [x] search/compressed.rs
- [x] search/snippet_matcher.rs
- [x] seekable_reader.rs
- [x] session_index.rs
- [x] sqlite_metrics.rs
- [x] state_db.rs
- [x] writer_lock.rs

## state (53 modules) -> codex_state_migrations + codex_state_db (r2)
- [x] audit.rs
- [x] delivered_prompt.rs
- [x] extract.rs
- [x] lib.rs
- [x] log_db.rs
- [x] migrations.rs
- [x] model/backfill_state.rs
- [x] model/graph.rs
- [x] model/log.rs
- [x] model/memories.rs
- [x] model/mod.rs
- [x] model/project.rs
- [x] model/queued_item.rs
- [x] model/rollout_migration_state.rs
- [x] model/thread_attachment.rs
- [x] model/thread_goal.rs
- [x] model/thread_metadata.rs
- [x] model/thread_metadata_builder.rs
- [x] nfs_migration.rs
- [x] nfs_migration/replacement.rs
- [x] paths.rs
- [x] runtime.rs
- [x] runtime/backfill.rs
- [x] runtime/external_agent_config_imports.rs
- [x] runtime/goals.rs
- [x] runtime/guardian_feedback.rs
- [x] runtime/logs.rs
- [x] runtime/logs_maintenance.rs
- [x] runtime/memories.rs
- [x] runtime/memory_readiness.rs
- [x] runtime/memory_versions.rs
- [x] runtime/model_ids.rs
- [x] runtime/projects.rs
- [x] runtime/queued_items.rs
- [x] runtime/reclamation.rs
- [x] runtime/recovery.rs
- [x] runtime/remote_control.rs
- [x] runtime/rollout_migration.rs
- [x] runtime/test_support.rs
- [x] runtime/thread_attachments.rs
- [x] runtime/thread_metadata.rs
- [x] runtime/thread_read_state.rs
- [x] runtime/thread_section_order.rs
- [x] runtime/thread_sections.rs
- [x] runtime/threads.rs
- [x] sqlite.rs
- [x] sqlite/busy_retry.rs
- [x] sqlite/connection.rs
- [x] sqlite/nfs.rs
- [x] sqlite/private.rs
- [x] sqlite/rollout_images.rs
- [x] sqlite/validation.rs
- [x] telemetry.rs

Total upstream non-test modules: 169. Migration SQL files embedded verbatim: 84 (state 64, thread_history 11, logs/goals/memories/queue 2 each, rollout_images 1).

## Depth round (T2, 2026-12-23; transcription only, verification deferred per user hard rule)

- SQLite projection wired: extract.rs apply_rollout_item fold (session_meta
  id-guard/fork-embedded ignore, turn_context model/effort/sandbox/approval,
  token_count, user_message strip-prefix + [Image]/[Audio] preview,
  guardian skip, thread_goal_updated preview, thread_settings_applied,
  item_completed user/function_call_output incl. delivered_prompt
  delegation/automation previews), ThreadMetadataBuilder defaults
  (read-only sandbox JSON, on-request, guardian title/preview),
  source column = serde JSON (not Display), created from session_meta
  timestamp / filename fallback, updated+recency from file mtime on
  reconcile, existing-row rollout-path steal guard, upsert preserve
  explicit name/title/preview/git, incremental apply_rollout_items onto
  existing row, append_and_project write-after path (materializes .zst),
  get_thread/list_threads read paths (stale-rollout skip, .zst resolve),
  old-schema column-filtered upsert/list.
- Migrations: 84 embedded SQL + SHA-384 checksums verified byte-identical
  to upstream files at 52baeae (state 64, thread_history 11, logs/goals/
  memories/queue 2 each, rollout_images 1) by transcription-time script;
  runtime checksum validation incl. CRLF-opposite acceptance
  (matches_checksum, SHA-384 carried from ococ media_lowering),
  VersionMismatch wording, dirty (success=0) refusal, ignore_missing
  newer-DB tolerance, 38->39 recency renumber with checksum match.
- Rollout zstd: system zstd CLI 1.5.5 present (libzstd.so.1, no headers;
  ococ has no zstd code to reuse, CLI-child pattern from sqlite_store);
  level 3, atomic temp+rename compress/materialize with decode-verify
  and mtime preservation, corrupt .zst explicit error (never clobbered),
  append-through-materialize, subprocess capture via temp files
  (pipe deadlock on multi-MB rollouts fixed).
- Legacy compat: no-ordinal lines, unknown item preserved (Item_unknown),
  ghost_snapshot strip (response_item + compacted replacement_history
  with metadata lockstep), unknown history_mode hard error on first
  session_meta, per-line parse-error counting (load_stored_items),
  empty-file error, old DB upgrade via migrations, missing DB read = None.
- Images: BLAKE3 (spec transcription, no ococ equivalent) digest,
  rollout_images store/owner/hydrate, reference token parse/validate,
  has_thread_images fixed to image_owners table.
- Remaining STUBs (17 lines): typed long-tail payloads (EventMsg variants,
  PlanType, capability roots, TurnAttribution, ModelMessages, passthrough,
  ManagedFileSystemPermissions, AdditionalPermissionProfile/ParsedCommand),
  permissions path-policy engine + intersection, retained_context full
  reconciliation, compression worker/metrics, state runtime
  memories/logs/goals full surface + backfill/reclamation workers.
- Not verified this round (user hard rule): no test runs beyond
  `dune build -j 2` compile sanity of the protocol selfcheck target;
  projection/migration/zstd/blake3 behaviour, sqlx Dirty wording, and
  image envelope typed-slot traversal await the deferred verification pass.
